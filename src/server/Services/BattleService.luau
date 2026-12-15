--!strict
-- PvE arena flow (CLAUDE.md §10): enter at the gate with the equipped vehicle, fight an NPC of the same
-- rarity tier, win once for cash, then return to the gate. Rules for moving and shooting live in
-- Systems/BattleVehicle, the NPC in Systems/BattleAI; this service owns arena slots, input and rewards.
--
-- Input: the player sits in a VehicleSeat on their vehicle; Roblox fills ThrottleFloat/SteerFloat from
-- keyboard, gamepad or the touch thumbstick. Fire/Leave come through remotes. The turret aims itself.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = ReplicatedStorage.Shared.Config
local BattleConfig = require(Config.BattleConfig)
local VehicleCatalog = require(script.Parent.Parent.Config.VehicleCatalog)
local Remotes = require(script.Parent.Parent.Systems.Remotes)
local BattleVehicle = require(script.Parent.Parent.Systems.BattleVehicle)
local BattleAI = require(script.Parent.Parent.Systems.BattleAI)
local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)
local VehicleService = require(script.Parent.VehicleService)

-- Arena layout (Workspace.Map.BattleArena): floor y=10, walls on x 239..361, z -336..-214, gate on the south wall.
local FLOOR_Y = 10
local BOUNDS = { min = Vector3.new(243, 0, -332), max = Vector3.new(357, 0, -218) }
local GATE = Vector3.new(262, 12, -208)
local EXIT = CFrame.new(262, 14, -202)
local SLOTS = { -- player spawn, NPC spawn (opposite corners)
	{ Vector3.new(258, FLOOR_Y, -232), Vector3.new(342, FLOOR_Y, -318) },
	{ Vector3.new(342, FLOOR_Y, -232), Vector3.new(258, FLOOR_Y, -318) },
	{ Vector3.new(258, FLOOR_Y, -318), Vector3.new(342, FLOOR_Y, -232) },
	{ Vector3.new(342, FLOOR_Y, -318), Vector3.new(258, FLOOR_Y, -232) },
}
assert(#SLOTS >= BattleConfig.MaxBattles, "BattleConfig.MaxBattles exceeds arena spawn slots")

type Battle = {
	player: Player,
	slot: number,
	me: BattleVehicle.BattleVehicle,
	enemy: BattleVehicle.BattleVehicle,
	brain: BattleAI.Brain,
	seat: VehicleSeat,
	started: number,
	ended: boolean,
	unseatedFor: number,
	conns: { RBXScriptConnection },
}

local BattleService = {}
local battles: { [Player]: Battle } = {}
local slotsUsed: { [number]: boolean } = {}
local obstacles: { Instance } = {}

local function notify(player: Player, text: string, kind: string)
	Remotes.fire("Notify", player, text, kind)
end

local function statsFor(def: VehicleCatalog.VehicleDef, scale: number, cooldownScale: number): BattleVehicle.Stats
	return {
		Name = def.Name,
		Rarity = def.Rarity,
		MaxHealth = math.max(1, math.floor(def.MaxHealth * scale + 0.5)),
		Damage = math.floor(def.Damage * scale + 0.5),
		Speed = def.Speed,
		Handling = def.Handling,
		AttackCooldown = def.AttackCooldown * cooldownScale,
	}
end

-- NPC: a random vehicle of the same rarity as the player's (falls back to any vehicle).
local function pickEnemy(def: VehicleCatalog.VehicleDef): VehicleCatalog.VehicleDef
	local pool = {}
	for _, v in VehicleCatalog.List do
		if v.Rarity == def.Rarity then
			table.insert(pool, v)
		end
	end
	return pool[math.random(1, #pool)]
end

local function facing(from: Vector3, to: Vector3): CFrame
	return CFrame.lookAt(from, Vector3.new(to.X, from.Y, to.Z))
end

local function setJump(player: Player, enabled: boolean)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.UseJumpPower = false
		hum.JumpHeight = if enabled then 7.2 else 0
	end
end

local function finish(b: Battle, result: string, reason: string)
	if b.ended then
		return
	end
	b.ended = true -- before any reward: no second payout whatever happens next
	battles[b.player] = nil
	slotsUsed[b.slot] = nil
	for _, c in b.conns do
		c:Disconnect()
	end
	local reward = 0
	if result == "Victory" then
		local profile = PlayerDataService.get(b.player)
		if profile then
			reward = EconomyService.reward(b.player, BattleConfig.Reward[b.enemy.stats.Rarity] or 0, "battle")
			profile.Data.Stats.BattlesWon += 1
			PlayerDataService.push(b.player)
		end
	end
	local hum = b.player.Character and b.player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.Sit = false
	end
	b.seat:Destroy()
	setJump(b.player, true)
	task.delay(if result == "Victory" then 1.2 else 0.6, function()
		b.me:destroy()
		b.enemy:destroy()
		local char = b.player.Parent and b.player.Character
		if char then
			char:PivotTo(EXIT)
		end
	end)
	if b.player.Parent then
		Remotes.fire("BattleState", b.player, { State = "Ended", Result = result, Reason = reason, Reward = reward })
	end
end

local function start(player: Player)
	if battles[player] then
		return
	end
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hum or hum.Health <= 0 or not hrp then
		return
	end
	if (hrp.Position - GATE).Magnitude > BattleConfig.EntryRange then
		return
	end
	local vehicleId = VehicleService.equippedId(player)
	local def = vehicleId and VehicleCatalog.ById[vehicleId]
	if not def then
		return notify(player, "Equip a vehicle in the Garage first!", "Error")
	end
	local slot
	for i = 1, BattleConfig.MaxBattles do
		if not slotsUsed[i] then
			slot = i
			break
		end
	end
	if not slot then
		return notify(player, "The arena is full, try again soon!", "Error")
	end
	local enemyDef = pickEnemy(def)
	local myModel, enemyModel = VehicleService.clone(def.Id), VehicleService.clone(enemyDef.Id)
	if not myModel or not enemyModel then
		return notify(player, "Vehicle model missing", "Error")
	end
	slotsUsed[slot] = true
	local pA, pB = SLOTS[slot][1], SLOTS[slot][2]
	local me = BattleVehicle.new(myModel, statsFor(def, 1, 1), facing(pA, pB), obstacles, BOUNDS, Color3.fromRGB(88, 214, 96))
	local enemyStats = statsFor(enemyDef, BattleConfig.EnemyStatScale, BattleConfig.EnemyCooldownScale)
	enemyStats.Name = "Enemy " .. enemyDef.Name
	local enemy = BattleVehicle.new(enemyModel, enemyStats, facing(pB, pA), obstacles, BOUNDS, Color3.fromRGB(232, 64, 52))

	-- driver seat on top of the vehicle, welded to the hull so it doesn't spin with the turret
	local size = myModel:GetExtentsSize()
	local seat = Instance.new("VehicleSeat")
	seat.Name = "DriverSeat"
	seat.Size = Vector3.new(2, 0.4, 2)
	seat.Transparency = 1
	seat.CanCollide, seat.CanTouch, seat.Massless = false, false, true
	seat.HeadsUpDisplay = false
	seat.CFrame = me.root.CFrame.Rotation + (me.root.Position * Vector3.new(1, 0, 1) + Vector3.new(0, FLOOR_Y + size.Y - 0.6, 0)) + me.root.CFrame.LookVector * -1.5
	local weld = Instance.new("WeldConstraint")
	weld.Part0, weld.Part1 = me.root, seat
	weld.Parent = seat
	seat.Parent = myModel
	hum:UnequipTools()
	char:PivotTo(seat.CFrame + Vector3.new(0, 3, 0))
	seat:Sit(hum)
	setJump(player, false)

	local b: Battle = {
		player = player,
		slot = slot,
		me = me,
		enemy = enemy,
		brain = BattleAI.new(),
		seat = seat,
		started = os.clock(),
		ended = false,
		unseatedFor = 0,
		conns = {},
	}
	battles[player] = b
	table.insert(b.conns, hum.Died:Connect(function()
		finish(b, "Defeat", "You were knocked out")
	end))
	Remotes.fire("BattleState", player, {
		State = "Started",
		You = { Name = def.Name, Rarity = def.Rarity, Icon = def.Icon, MaxHealth = me.stats.MaxHealth, Cooldown = def.AttackCooldown },
		Enemy = { Name = enemyDef.Name, Rarity = enemyDef.Rarity, MaxHealth = enemy.stats.MaxHealth },
		TimeLimit = BattleConfig.TimeLimit,
	})
end

local function sendHealth(b: Battle)
	Remotes.fire("BattleState", b.player, { State = "Health", You = b.me.health, Enemy = b.enemy.health })
end

local function step(dt: number)
	for _, b in battles do
		-- keep the player seated; leaving the seat for more than a moment forfeits
		local hum = b.player.Character and b.player.Character:FindFirstChildOfClass("Humanoid")
		if b.seat.Occupant == nil or b.seat.Occupant ~= hum then
			b.unseatedFor += dt
			if hum and b.unseatedFor < 0.5 then
				b.seat:Sit(hum)
			elseif b.unseatedFor > 1.5 then
				finish(b, "Defeat", "You left your vehicle")
				continue
			end
		else
			b.unseatedFor = 0
		end
		b.me:drive(dt, b.seat.ThrottleFloat, b.seat.SteerFloat)
		b.me:aim(dt, b.enemy:position())
		local dealt = BattleAI.step(b.brain, b.enemy, b.me, dt)
		if dealt and dealt > 0 then
			sendHealth(b)
		end
		if not b.me:alive() then
			finish(b, "Defeat", "Your vehicle was destroyed")
		elseif os.clock() - b.started > BattleConfig.TimeLimit then
			finish(b, "Defeat", "Time's up")
		end
	end
end

local function onFire(player: Player)
	local b = battles[player]
	if not b or b.ended then
		return
	end
	local dealt = b.me:fire(b.enemy)
	if dealt and dealt > 0 then
		sendHealth(b)
		if not b.enemy:alive() then
			finish(b, "Victory", "Enemy destroyed")
		end
	end
end

function BattleService.inBattle(player: Player): boolean
	return battles[player] ~= nil
end

function BattleService.Init()
	-- rate above every vehicle's fire rate; the real limit is the cooldown in BattleVehicle.fire
	Remotes.onEvent("BattleFire", { args = {}, rate = 8, burst = 8 }, onFire)
	Remotes.onEvent("BattleLeave", { args = {}, rate = 1, burst = 2 }, function(player)
		local b = battles[player]
		if b then
			finish(b, "Defeat", "You left the battle")
		end
	end)
end

function BattleService.Start()
	local arena = workspace:WaitForChild("Map"):WaitForChild("BattleArena")
	for _, folder in { arena:FindFirstChild("Walls"), arena:FindFirstChild("Cover") } do
		for _, p in (folder :: Instance):GetDescendants() do
			if p:IsA("BasePart") and p.CanCollide and p.CanQuery then
				table.insert(obstacles, p)
			end
		end
	end

	local gate = Instance.new("Part")
	gate.Name = "ArenaGatePrompt"
	gate.Anchored, gate.CanCollide, gate.CanQuery, gate.CanTouch = true, false, false, false
	gate.Transparency = 1
	gate.Size = Vector3.new(2, 2, 2)
	gate.Position = GATE
	gate.Parent = workspace:FindFirstChild("Runtime") or workspace
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Battle!"
	prompt.ObjectText = "Battle Arena"
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("Action", "EnterBattle")
	prompt.Parent = gate
	prompt.Triggered:Connect(start)

	RunService.Heartbeat:Connect(step)
	Players.PlayerRemoving:Connect(function(player)
		local b = battles[player]
		if b then
			finish(b, "Defeat", "Left the game")
		end
	end)
end

return BattleService
