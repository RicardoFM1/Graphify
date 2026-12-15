--!strict
-- Server-only catch roll: rarity by weighted chance (shifted by Luck), then a uniform pick
-- among that rarity's vehicles in the region. Pure functions, so tests and the balance
-- simulation can call them with their own Random.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = ReplicatedStorage.Shared.Config
local RarityConfig = require(Config.RarityConfig)
local VehicleCatalog = require(script.Parent.Parent.Config.VehicleCatalog)
local FishingConfig = require(Config.FishingConfig)

local CatchRoll = {}

-- Normalized probability per rarity for a given Luck.
function CatchRoll.odds(luck: number): { [string]: number }
	local w, total = {}, 0
	for _, r in RarityConfig.List do
		local x = r.Chance * (1 + luck * FishingConfig.LuckRarityStep) ^ (r.Order - 1)
		w[r.Id] = x
		total += x
	end
	for id, x in w do
		w[id] = x / total
	end
	return w
end

local function pool(regionId: string, rarityId: string): { VehicleCatalog.VehicleDef }
	local out = {}
	for _, v in VehicleCatalog.List do
		if v.Region == regionId and v.Rarity == rarityId then
			table.insert(out, v)
		end
	end
	return out
end

-- Returns the vehicle and the probability of its rarity (for "1 in N" display).
function CatchRoll.roll(luck: number, regionId: string, rng: Random): (VehicleCatalog.VehicleDef, number)
	local odds = CatchRoll.odds(luck)
	local x = rng:NextNumber()
	local picked = RarityConfig.List[1]
	for _, r in RarityConfig.List do
		x -= odds[r.Id]
		if x <= 0 then
			picked = r
			break
		end
	end
	local candidates = pool(regionId, picked.Id)
	assert(#candidates > 0, `No vehicle of rarity {picked.Id} in {regionId}`) -- Validate guarantees this
	return candidates[rng:NextInteger(1, #candidates)], odds[picked.Id]
end

-- Balance helper (CLAUDE.md §7.2): returns observed share per rarity over n rolls.
function CatchRoll.simulate(n: number, luck: number, regionId: string, seed: number?): { [string]: number }
	local rng = Random.new(seed or 1)
	local counts = {}
	for _ = 1, n do
		local v = CatchRoll.roll(luck, regionId, rng)
		counts[v.Rarity] = (counts[v.Rarity] or 0) + 1
	end
	for id, c in counts do
		counts[id] = c / n
	end
	return counts
end

return CatchRoll
