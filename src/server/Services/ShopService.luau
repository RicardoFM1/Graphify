--!strict
-- Fishing Shop: buy rods, bait packs and rod upgrades at the shop counter. Prices come from config only.
-- A Rod Seller NPC behind the counter carries the ProximityPrompt; the client opens the shop UI when it is triggered.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage.Shared.Config
local RodConfig = require(Config.RodConfig)
local BaitConfig = require(Config.BaitConfig)
local UpgradeConfig = require(Config.UpgradeConfig)
local Remotes = require(script.Parent.Parent.Systems.Remotes)
local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)

local SHOP_RANGE = 16 -- studs from the counter; a little over the prompt distance for latency

local ShopService = {}
local counter: BasePart? = nil

local function notify(player: Player, text: string, kind: string)
	Remotes.fire("Notify", player, text, kind)
end

local function atCounter(player: Player): boolean
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	return root ~= nil and counter ~= nil and (root.Position - counter.Position).Magnitude <= SHOP_RANGE
end

local function onBuy(player: Player, kind: string, id: string)
	local profile = PlayerDataService.get(player)
	if not profile or not atCounter(player) then
		return
	end
	local d = profile.Data
	if kind == "Rod" then
		local rod = RodConfig.ById[id]
		if not rod or d.Rods[id] then
			return
		end
		if not EconomyService.trySpend(player, rod.Price, "rod") then
			return notify(player, "Not enough cash!", "Error")
		end
		d.Rods[id] = true
		notify(player, `Bought {rod.Name}!`, "Success")
	elseif kind == "Bait" then
		local bait = BaitConfig.ById[id]
		if not bait then
			return
		end
		local have = d.Baits[id] or 0
		if have + bait.PackSize > BaitConfig.MaxStack then
			return notify(player, "Your bait box is full!", "Error")
		end
		if not EconomyService.trySpend(player, bait.Price, "bait") then
			return notify(player, "Not enough cash!", "Error")
		end
		d.Baits[id] = have + bait.PackSize
		if d.EquippedBait == "" then
			d.EquippedBait = id
		end
		notify(player, `Bought {bait.PackSize}x {bait.Name}!`, "Success")
	elseif kind == "Upgrade" then
		local up = UpgradeConfig.ByStat[id]
		if not up then
			return
		end
		local level = d.Upgrades[id] or 0
		if level >= #up.Costs then
			return notify(player, `{up.Name} is maxed!`, "Error")
		end
		if UpgradeConfig.bestRodOrder(d.Rods) < up.RequiredRodOrder[level + 1] then
			return notify(player, "Buy a better rod to unlock this level!", "Error")
		end
		if not EconomyService.trySpend(player, up.Costs[level + 1], "upgrade") then
			return notify(player, "Not enough cash!", "Error")
		end
		d.Upgrades[id] = level + 1
		notify(player, `{up.Name} upgraded to level {level + 1}!`, "Success")
	else
		return
	end
	PlayerDataService.push(player)
end

-- Rod seller NPC standing behind the counter, facing into the shop. Returns its root part
-- (the shop prompt goes there) or nil if it could not be placed.
local function spawnShopkeeper(at: BasePart): BasePart?
	local shop = workspace:FindFirstChild("Map") and workspace.Map:FindFirstChild("Buildings") and workspace.Map.Buildings:FindFirstChild("Fishing_Shop")
	if not shop then
		return nil
	end
	local center = (shop :: Model):GetBoundingBox().Position
	local away = Vector3.new(at.Position.X - center.X, 0, at.Position.Z - center.Z)
	away = if away.Magnitude > 0.1 then away.Unit else Vector3.xAxis
	-- behind the counter: its collider is 3.8 deep, centred 4 studs past the prompt part
	local spot = at.Position + away * 8.5
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { at }
	params.FilterType = Enum.RaycastFilterType.Exclude
	local hit = workspace:Raycast(spot + Vector3.new(0, 8, 0), Vector3.new(0, -30, 0), params)
	if not hit then
		return nil
	end

	local desc = Instance.new("HumanoidDescription")
	desc.HeadColor = Color3.fromRGB(234, 184, 146)
	desc.LeftArmColor, desc.RightArmColor = desc.HeadColor, desc.HeadColor
	desc.TorsoColor = Color3.fromHex("#2E86F5") -- store blue: stands out against the orange walls
	desc.LeftLegColor, desc.RightLegColor = Color3.fromHex("#2B3A55"), Color3.fromHex("#2B3A55")
	local npc = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	npc.Name = "Shopkeeper"
	local hum = npc:FindFirstChildOfClass("Humanoid") :: Humanoid
	hum.DisplayName = "Rod Seller"
	hum.NameDisplayDistance = 40
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	local root = npc:FindFirstChild("HumanoidRootPart") :: BasePart
	root.Anchored = true
	local y = hit.Position.Y + hum.HipHeight + root.Size.Y / 2
	-- the counter is chest-high: stand him on an (invisible) step so its top meets his waist
	local counterTop = workspace:Raycast(at.Position + away * 4 + Vector3.new(0, 8, 0), Vector3.new(0, -12, 0), params)
	if counterTop then
		y = math.max(y, counterTop.Position.Y + 0.4)
	end
	local pos = Vector3.new(spot.X, y, spot.Z)
	npc:PivotTo(CFrame.lookAt(pos, pos - away))
	npc.Parent = workspace:FindFirstChild("Runtime") or workspace
	local idle = Instance.new("Animation")
	idle.AnimationId = "rbxassetid://507766388" -- Roblox default R15 idle
	local ok, track = pcall(function()
		return (hum:WaitForChild("Animator") :: Animator):LoadAnimation(idle)
	end)
	if ok and track then
		track.Looped = true
		track:Play()
	end
	return root
end

function ShopService.Init()
	Remotes.onEvent("ShopBuy", { args = { "string", "string" }, rate = 3, burst = 5 }, onBuy)
end

function ShopService.Start()
	counter = workspace:WaitForChild("InteractiveLocations"):FindFirstChild("Shop_Counter") :: BasePart?
	if not counter then
		warn("[Shop] InteractiveLocations.Shop_Counter missing")
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "ShopPrompt"
	prompt.ActionText = "Shop"
	prompt.ObjectText = "Rod Seller"
	prompt.MaxActivationDistance = 15 -- the seller stands behind the counter, a few studs back
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("Action", "OpenShop")
	prompt.Parent = spawnShopkeeper(counter) or counter
end

return ShopService
