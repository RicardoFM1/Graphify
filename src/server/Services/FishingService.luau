--!strict
-- Server-authoritative fishing (CLAUDE.md §6). The client only asks to cast / hook / report
-- the reel minigame and draws what this service tells it.
--
-- States: Idle -> Casting -> Waiting -> Bite -> Reeling -> (Success | Failed) -> Cooldown -> Idle
-- Every transition bumps `token`, which invalidates timers scheduled for older states.
-- Also owns the rod Tool in the player's Backpack and bait/rod equipping.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Config = ReplicatedStorage.Shared.Config
local FishingConfig = require(Config.FishingConfig)
local RodConfig = require(Config.RodConfig)
local UpgradeConfig = require(Config.UpgradeConfig)
local BaitConfig = require(Config.BaitConfig)
local RegionConfig = require(Config.RegionConfig)
local VehicleCatalog = require(script.Parent.Parent.Config.VehicleCatalog)
local Systems = script.Parent.Parent.Systems
local Remotes = require(Systems.Remotes)
local CatchRoll = require(Systems.CatchRoll)
local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)
local InventoryService = require(script.Parent.InventoryService)

type Session = {
	state: string,
	token: number,
	castAt: Vector3, -- where the player stood when casting; walking away cancels
	bait: string, -- bait used for this cast ("" = none)
	biteAt: number,
	reelStart: number,
	minReel: number,
	vehicleId: string?,
	odds: number,
}

local SPOT_TAG = "FishingSpot"
local ACTIVE = { Casting = true, Waiting = true, Bite = true, Reeling = true }

local FishingService = {}
local sessions: { [Player]: Session } = {}
local rng = Random.new()

-- Helpers ------------------------------------------------------------------

local function notify(player: Player, text: string, kind: string)
	Remotes.fire("Notify", player, text, kind)
end

local function rodTemplate(rodId: string): Tool?
	for _, tool in (ServerStorage :: any).Rods:GetChildren() do
		if tool:IsA("Tool") and tool:GetAttribute("RodId") == rodId then
			return tool
		end
	end
	return nil
end

local function equippedRod(player: Player): Tool?
	local profile = PlayerDataService.get(player)
	local char = player.Character
	local tool = char and char:FindFirstChildOfClass("Tool")
	if profile and tool and tool:GetAttribute("RodId") == profile.Data.EquippedRod then
		return tool
	end
	return nil
end

local function rootOf(player: Player): BasePart?
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return nil
	end
	return (char :: Model):FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Point in front of the player at the charged distance, else the first fallback distance that
-- lands on lake water, or nil. power is already clamped to 0..1.
local function castPoint(player: Player, root: BasePart, power: number): Vector3?
	local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	if look.Magnitude < 0.1 then
		return nil
	end
	look = look.Unit
	local params = RaycastParams.new()
	params.IgnoreWater = false
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character :: Model }
	local charged = FishingConfig.CastMinDist + (FishingConfig.CastMaxDist - FishingConfig.CastMinDist) * power
	for i = 0, #FishingConfig.CastDistances do
		local dist = if i == 0 then charged else FishingConfig.CastDistances[i]
		local p = root.Position + look * dist
		local hit = workspace:Raycast(Vector3.new(p.X, root.Position.Y + 20, p.Z), Vector3.new(0, -80, 0), params)
		if hit and hit.Material == Enum.Material.Water then
			return hit.Position
		end
	end
	return nil
end

local function session(player: Player): Session
	local s = sessions[player]
	if not s then
		s = { state = "Idle", token = 0, castAt = Vector3.zero, bait = "", biteAt = 0, reelStart = 0, minReel = 0, vehicleId = nil, odds = 0 }
		sessions[player] = s
	end
	return s
end

local function setState(player: Player, s: Session, state: string, payload: { [string]: any }?): number
	s.state = state
	s.token += 1
	local msg = payload or {}
	msg.State = state
	Remotes.fire("FishingState", player, msg)
	return s.token
end

-- Runs fn after t seconds unless the session moved on.
local function after(s: Session, t: number, fn: () -> ())
	local token = s.token
	task.delay(t, function()
		if s.token == token then
			fn()
		end
	end)
end

local function toIdleAfterCooldown(player: Player, s: Session)
	after(s, FishingConfig.Cooldown, function()
		setState(player, s, "Idle")
	end)
end

local function fail(player: Player, s: Session, reason: string)
	setState(player, s, "Failed", { Reason = reason })
	s.vehicleId = nil
	toIdleAfterCooldown(player, s)
end

local function cancel(player: Player, s: Session, reason: string)
	if ACTIVE[s.state] then
		s.vehicleId = nil
		setState(player, s, "Cancelled", { Reason = reason })
		toIdleAfterCooldown(player, s)
	end
end

local function rodStats(player: Player): RodConfig.RodStats
	local profile = PlayerDataService.get(player)
	if not profile then
		return RodConfig.ById[RodConfig.StarterRod].Stats
	end
	return UpgradeConfig.apply(profile.Data.EquippedRod, profile.Data.Upgrades)
end

-- Rod tool ------------------------------------------------------------------

local function giveRod(player: Player)
	local profile = PlayerDataService.get(player)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if not profile or not backpack or not player.Character then
		return
	end
	for _, container in { backpack, player.Character } do
		for _, t in container:GetChildren() do
			if t:IsA("Tool") and t:GetAttribute("RodId") then
				t:Destroy()
			end
		end
	end
	local template = rodTemplate(profile.Data.EquippedRod)
	if template then
		-- straight into the character = equipped (no Roblox hotbar; the HUD rod button holsters it)
		template:Clone().Parent = player.Character
	else
		warn(`[Fishing] No rod tool for '{profile.Data.EquippedRod}' in ServerStorage.Rods`)
	end
end

-- Remote handlers -----------------------------------------------------------

local function onCast(player: Player, power: number)
	power = math.clamp(power, 0, 1) -- only the distance; it never affects the catch
	local s = session(player)
	local profile = PlayerDataService.get(player)
	if s.state ~= "Idle" or not profile then
		return
	end
	local root = rootOf(player)
	if not root or not equippedRod(player) then
		return notify(player, "Equip your rod first!", "Error")
	end
	-- anywhere around the lake: the cast is valid when the line lands on the oil (lake water)
	local bobber = castPoint(player, root, power)
	if not bobber then
		return notify(player, "Face the oil to cast!", "Error")
	end

	-- consume one bait (kept at 0, never nil: see PlayerDataService.ProfileData)
	local d = profile.Data
	local bait = d.EquippedBait
	if bait ~= "" and (d.Baits[bait] or 0) > 0 then
		d.Baits[bait] -= 1
		if d.Baits[bait] == 0 then
			d.EquippedBait = ""
			notify(player, `Out of {BaitConfig.ById[bait].Name}!`, "Info")
		end
	else
		bait = ""
		d.EquippedBait = ""
	end
	PlayerDataService.push(player)

	s.castAt, s.bait = root.Position, bait
	setState(player, s, "Casting", { Bobber = bobber })
	after(s, FishingConfig.CastTime, function()
		local baitDef = BaitConfig.ById[s.bait]
		local speed = rodStats(player).FishingSpeed * (if baitDef then baitDef.BiteSpeed else 1)
		local wait = rng:NextNumber(FishingConfig.BiteWaitMin, FishingConfig.BiteWaitMax) / speed
		setState(player, s, "Waiting", { Bobber = bobber })
		after(s, wait, function()
			s.biteAt = os.clock()
			setState(player, s, "Bite", { Window = FishingConfig.HookWindow })
			after(s, FishingConfig.HookWindow + 0.3, function() -- small grace for the hook request in flight
				fail(player, s, "Too slow! It got away.")
			end)
		end)
	end)
end

local function onHook(player: Player)
	local s = session(player)
	if s.state ~= "Bite" or os.clock() - s.biteAt < FishingConfig.MinReaction then
		return -- a hook before any human could react to the bite is ignored
	end
	local baitDef = BaitConfig.ById[s.bait]
	local luck = rodStats(player).Luck + (if baitDef then baitDef.Luck else 0)
	local regionId = RegionConfig.StartingRegion -- one region in the MVP; spots will carry their region later
	local vehicle, odds = CatchRoll.roll(luck, regionId, rng)
	s.vehicleId, s.odds = vehicle.Id, odds

	local stats = rodStats(player)
	local fill = FishingConfig.ReelFillRate * stats.FishingPower
	s.reelStart = os.clock()
	-- fastest possible honest finish: marker always in the zone from the first frame
	s.minReel = (1 - FishingConfig.ReelStart) / fill * 0.9
	setState(player, s, "Reeling", {
		Seed = rng:NextInteger(1, 2 ^ 30),
		FishSpeed = FishingConfig.FishSpeed[vehicle.Rarity],
		FishJitter = FishingConfig.FishJitter[vehicle.Rarity],
		ZoneWidth = math.min(FishingConfig.ZoneMaxWidth, FishingConfig.ZoneWidth * stats.ReelStrength),
		FillRate = fill,
		DrainRate = FishingConfig.ReelDrainRate * FishingConfig.ReelDrain[vehicle.Rarity],
		Start = FishingConfig.ReelStart,
		Icon = vehicle.Icon, -- drawn as a black silhouette over the bobber; name and rarity stay secret
	})
	after(s, FishingConfig.ReelMaxTime, function()
		fail(player, s, "The line went slack.")
	end)
end

-- shortcut: the minigame runs on the client and the server only checks timing plausibility
-- (no success faster than physically possible, none after ReelMaxTime). Upgrade to a
-- server-simulated minigame from streamed inputs if reel exploits show up.
local function onReelResult(player: Player, success: boolean)
	local s = session(player)
	if s.state ~= "Reeling" or not s.vehicleId then
		return
	end
	local elapsed = os.clock() - s.reelStart
	if not success then
		return fail(player, s, "The line snapped!")
	end
	if elapsed < s.minReel then
		warn(`[Fishing] {player.Name} reported a reel in {elapsed}s (min {s.minReel}s): rejected`)
		return fail(player, s, "The line snapped!")
	end

	local vehicleId = s.vehicleId :: string
	local def = VehicleCatalog.ById[vehicleId]
	local uid, isNew = InventoryService.addVehicle(player, vehicleId)
	if not uid then
		return fail(player, s, "Something went wrong. Try again.")
	end
	local cash = EconomyService.reward(player, FishingConfig.CatchCash[def.Rarity], "catch")
	PlayerDataService.push(player)
	s.vehicleId = nil
	setState(player, s, "Success", {
		VehicleId = vehicleId,
		Uid = uid,
		IsNew = isNew,
		Cash = cash,
		-- display data travels with the catch so clients never need the full catalog (CLAUDE.md §8.1)
		Name = def.Name,
		Rarity = def.Rarity,
		Category = def.Category,
		Icon = def.Icon,
		Region = RegionConfig.ById[def.Region].DisplayName,
		Description = def.Description,
		SellValue = def.SellValue,
		Stats = { Health = def.MaxHealth, Damage = def.Damage, Speed = def.Speed, Handling = def.Handling },
		OneIn = math.max(1, math.floor(1 / s.odds + 0.5)),
	})
	toIdleAfterCooldown(player, s)
end

local function onEquipBait(player: Player, baitId: string)
	local profile = PlayerDataService.get(player)
	if not profile then
		return
	end
	if baitId ~= "" and (not BaitConfig.ById[baitId] or (profile.Data.Baits[baitId] or 0) <= 0) then
		return
	end
	profile.Data.EquippedBait = baitId
	PlayerDataService.push(player)
end

local function onEquipRod(player: Player, rodId: string)
	local profile = PlayerDataService.get(player)
	if not profile or not RodConfig.ById[rodId] or not profile.Data.Rods[rodId] then
		return
	end
	cancel(player, session(player), "Switched rod")
	profile.Data.EquippedRod = rodId
	giveRod(player)
	PlayerDataService.push(player)
end

-- Public API -----------------------------------------------------------------

FishingService.giveRod = giveRod

-- Lifecycle ------------------------------------------------------------------

function FishingService.Init()
	Remotes.onEvent("FishingCast", { args = { "number" }, rate = 2, burst = 3 }, onCast)
	Remotes.onEvent("FishingHook", { args = {}, rate = 5, burst = 5 }, onHook)
	Remotes.onEvent("FishingReelResult", { args = { "boolean" }, rate = 2, burst = 3 }, onReelResult)
	Remotes.onEvent("FishingCancel", { args = {}, rate = 2, burst = 3 }, function(player)
		cancel(player, session(player), "Cancelled")
	end)
	Remotes.onEvent("EquipBait", { args = { "string" }, rate = 4, burst = 6 }, onEquipBait)
	Remotes.onEvent("EquipRod", { args = { "string" }, rate = 2, burst = 3 }, onEquipRod)
end

function FishingService.Start()
	for _, anchor in workspace:WaitForChild("InteractiveLocations"):GetChildren() do
		if anchor:IsA("BasePart") and anchor:GetAttribute("Kind") == "FishingSpot" then
			local side = anchor.Name:match("^FishingSpot_(%w+)$") or anchor.Name
			anchor:SetAttribute("DisplayName", `{RegionConfig.ById[RegionConfig.StartingRegion].DisplayName} · {side} Dock`)
			CollectionService:AddTag(anchor, SPOT_TAG)
		end
	end
	print(`[Fishing] {#CollectionService:GetTagged(SPOT_TAG)} fishing spots`)

	local function onCharacter(player: Player)
		cancel(player, session(player), "Respawned")
		-- the Backpack is recreated on spawn; wait for the profile on first join
		while player.Parent and not PlayerDataService.get(player) do
			task.wait(0.5)
		end
		giveRod(player)
	end
	local function onPlayer(player: Player)
		player.CharacterAdded:Connect(function()
			onCharacter(player)
		end)
		if player.Character then
			task.spawn(onCharacter, player)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, p in Players:GetPlayers() do
		onPlayer(p)
	end
	Players.PlayerRemoving:Connect(function(player)
		local s = sessions[player]
		if s then
			s.token += 1 -- kills pending timers
			sessions[player] = nil
		end
	end)

	-- Cancel fishing on death, unequipping or walking away from the cast (checked twice a second).
	task.spawn(function()
		while true do
			task.wait(0.5)
			for player, s in sessions do
				if ACTIVE[s.state] then
					local root = rootOf(player)
					if not root then
						cancel(player, s, "You were knocked out.")
					elseif not equippedRod(player) then
						cancel(player, s, "Rod put away.")
					elseif (root.Position - s.castAt).Magnitude > FishingConfig.LeaveRadius then
						cancel(player, s, "You walked away from the line.")
					end
				end
			end
		end
	end)
end

return FishingService
