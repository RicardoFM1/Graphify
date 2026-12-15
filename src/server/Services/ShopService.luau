--!strict
-- Fishing Shop: buy rods and bait packs at the shop counter. Prices come from config only.
-- The counter gets a ProximityPrompt; the client opens the shop UI when it is triggered.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage.Shared.Config
local RodConfig = require(Config.RodConfig)
local BaitConfig = require(Config.BaitConfig)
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
	else
		return
	end
	PlayerDataService.push(player)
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
	prompt.ActionText = "Open Shop"
	prompt.ObjectText = "Fishing Shop"
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("Action", "OpenShop")
	prompt.Parent = counter
end

return ShopService
