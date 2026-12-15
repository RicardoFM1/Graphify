--!strict
-- Progression estimate (CLAUDE.md §7.2, TASKS E-05). Not loaded by the game; run from the
-- Studio command bar: require(game.ServerScriptService.Server.Systems.BalanceSim).report()
-- Model: a player catches, sells every catch, and buys the next rod, then upgrades in cost order.
-- Assumptions are the two parameters below; everything else comes from the real configs.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = ReplicatedStorage.Shared.Config
local RarityConfig = require(Config.RarityConfig)
local RodConfig = require(Config.RodConfig)
local FishingConfig = require(Config.FishingConfig)
local UpgradeConfig = require(Config.UpgradeConfig)
local EconomyConfig = require(Config.EconomyConfig)
local CatchRoll = require(script.Parent.CatchRoll)
local VehicleCatalog = require(script.Parent.Parent.Config.VehicleCatalog)

local SUCCESS_RATE = 0.8 -- share of hooked fish the player lands
local IN_ZONE = 0.75 -- share of reel time the marker is inside the zone

local BalanceSim = {}

local function avgSell(rarity: string): number
	local sum, n = 0, 0
	for _, v in VehicleCatalog.List do
		if v.Rarity == rarity then
			sum += v.SellValue
			n += 1
		end
	end
	return if n > 0 then sum / n else 0
end

-- Seconds per cast and expected cash per cast for given rod stats (no bait).
function BalanceSim.perCast(stats: RodConfig.RodStats): (number, number, { [string]: number })
	local wait = (FishingConfig.BiteWaitMin + FishingConfig.BiteWaitMax) / 2 / stats.FishingSpeed
	local net = FishingConfig.ReelFillRate * stats.FishingPower * IN_ZONE - FishingConfig.ReelDrainRate * (1 - IN_ZONE)
	local reel = (1 - FishingConfig.ReelStart) / math.max(net, 1e-3)
	local seconds = FishingConfig.CastTime + wait + 1 + math.min(reel, FishingConfig.ReelMaxTime) + FishingConfig.Cooldown
	local odds = CatchRoll.odds(stats.Luck)
	local cash = 0
	for _, r in RarityConfig.List do
		cash += odds[r.Id] * (FishingConfig.CatchCash[r.Id] + avgSell(r.Id))
	end
	return seconds, cash * SUCCESS_RATE, odds
end

-- Returns report lines; also prints them.
function BalanceSim.report(): { string }
	local lines = {}
	local function out(s: string)
		table.insert(lines, s)
	end
	local cash, t = EconomyConfig.StartingCash, 0
	local rods = { [RodConfig.StarterRod] = true }
	local rodId = RodConfig.StarterRod
	local levels: { [string]: number } = {}

	local function grind(target: number)
		local sec, perCast = BalanceSim.perCast(UpgradeConfig.apply(rodId, levels))
		if cash < target then
			local casts = math.ceil((target - cash) / perCast)
			t += casts * sec
			cash += casts * perCast
		end
		cash -= target
	end

	for _, rod in RodConfig.List do
		if rod.Price > 0 then
			grind(rod.Price)
			rods[rod.Id] = true
			rodId = rod.Id
			out(string.format("%-18s at %6.1f min", rod.Name, t / 60))
		end
	end
	-- upgrades, cheapest available first
	while true do
		local best, bestCost = nil, math.huge
		for _, up in UpgradeConfig.List do
			local lv = levels[up.Stat] or 0
			if lv < #up.Costs and UpgradeConfig.bestRodOrder(rods) >= up.RequiredRodOrder[lv + 1] and up.Costs[lv + 1] < bestCost then
				best, bestCost = up, up.Costs[lv + 1]
			end
		end
		if not best then
			break
		end
		grind(bestCost)
		levels[best.Stat] = (levels[best.Stat] or 0) + 1
	end
	out(string.format("%-18s at %6.1f min", "All upgrades maxed", t / 60))

	for _, label in { "start", "maxed" } do
		local stats = if label == "start" then RodConfig.ById[RodConfig.StarterRod].Stats else UpgradeConfig.apply(rodId, levels)
		local sec, perCast, odds = BalanceSim.perCast(stats)
		out(string.format("[%s] %.1fs/cast, %.1f cash/cast, %.0f cash/hour", label, sec, perCast, perCast * 3600 / sec))
		for _, r in RarityConfig.List do
			local minutes = sec / (odds[r.Id] * SUCCESS_RATE) / 60
			out(string.format("  %-10s %6.3f%%  first catch ~%8.1f min", r.Id, odds[r.Id] * 100, minutes))
		end
	end
	for _, l in lines do
		print("[BalanceSim] " .. l)
	end
	return lines
end

return BalanceSim
