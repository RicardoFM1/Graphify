--!strict
-- Config self-check, run by the server Bootstrap before any service starts.
-- check() takes the config tables as arguments so tests can feed broken copies.

local Validate = {}

local EPSILON = 1e-6

local function inRange(v: any, limits: { number }): boolean
	return type(v) == "number" and v == v and v >= limits[1] and v <= limits[2]
end

function Validate.check(c: { Rarity: any, Region: any, Vehicle: any, Rod: any, Economy: any, Bait: any, Fishing: any, Upgrade: any, Battle: any }): { string }
	local errors = {}
	local function err(msg: string)
		table.insert(errors, msg)
	end

	-- Rarities: unique ids, valid chances, sum to 1
	local rarityIds, sum = {}, 0
	for i, r in c.Rarity.List do
		if type(r.Id) ~= "string" or rarityIds[r.Id] then
			err(`Rarity #{i}: missing or duplicate Id '{r.Id}'`)
		end
		rarityIds[r.Id] = true
		if not inRange(r.Chance, { 0, 1 }) then
			err(`Rarity '{r.Id}': Chance {r.Chance} must be within [0, 1]`)
		else
			sum += r.Chance
		end
		if typeof(r.Color) ~= "Color3" then
			err(`Rarity '{r.Id}': Color must be a Color3`)
		end
	end
	if math.abs(sum - 1) > EPSILON then
		err(`Rarity chances sum to {sum}, expected 1`)
	end

	local regionIds = {}
	for i, r in c.Region.List do
		if type(r.Id) ~= "string" or regionIds[r.Id] then
			err(`Region #{i}: missing or duplicate Id '{r.Id}'`)
		end
		regionIds[r.Id] = true
	end

	-- Vehicles: unique ids, known rarity/region/category, stats in limits
	local categories = {}
	for _, cat in c.Vehicle.Categories do
		categories[cat] = true
	end
	local vehicleIds = {}
	local covered: { [string]: { [string]: boolean } } = {} -- region -> rarity -> has vehicle
	for i, v in c.Vehicle.List do
		local tag = `Vehicle '{v.Id}'`
		if type(v.Id) ~= "string" or vehicleIds[v.Id] then
			err(`Vehicle #{i}: missing or duplicate Id '{v.Id}'`)
		end
		vehicleIds[v.Id] = true
		if type(v.Name) ~= "string" or v.Name == "" then err(`{tag}: missing Name`) end
		if not rarityIds[v.Rarity] then err(`{tag}: unknown Rarity '{v.Rarity}'`) end
		if not regionIds[v.Region] then err(`{tag}: unknown Region '{v.Region}'`) end
		if not categories[v.Category] then err(`{tag}: unknown Category '{v.Category}'`) end
		for stat, limits in c.Vehicle.StatLimits do
			if not inRange(v[stat], limits) then
				err(`{tag}: {stat}={v[stat]} outside [{limits[1]}, {limits[2]}]`)
			end
		end
		covered[v.Region] = covered[v.Region] or {}
		covered[v.Region][v.Rarity] = true
	end
	-- Every rarity that can be rolled must have a vehicle in every region, or the roll has nothing to give
	for regionId in regionIds do
		for _, r in c.Rarity.List do
			if r.Chance > 0 and not (covered[regionId] and covered[regionId][r.Id]) then
				err(`Region '{regionId}' has no vehicle of rarity '{r.Id}'`)
			end
		end
	end

	-- Rods
	local rodIds = {}
	for i, rod in c.Rod.List do
		local tag = `Rod '{rod.Id}'`
		if type(rod.Id) ~= "string" or rodIds[rod.Id] then
			err(`Rod #{i}: missing or duplicate Id '{rod.Id}'`)
		end
		rodIds[rod.Id] = true
		if not inRange(rod.Price, { 0, math.huge }) then err(`{tag}: invalid Price`) end
		for stat, limits in c.Rod.StatLimits do
			if not inRange(rod.Stats[stat], limits) then
				err(`{tag}: {stat}={rod.Stats[stat]} outside [{limits[1]}, {limits[2]}]`)
			end
		end
	end
	if not rodIds[c.Rod.StarterRod] then err(`StarterRod '{c.Rod.StarterRod}' does not exist`) end
	if not regionIds[c.Region.StartingRegion] then err(`StartingRegion '{c.Region.StartingRegion}' does not exist`) end

	if not inRange(c.Economy.StartingCash, { 0, c.Economy.MaxCash }) then
		err("Economy: StartingCash must be within [0, MaxCash]")
	end

	-- Baits
	local baitIds = {}
	for i, bait in c.Bait.List do
		local tag = `Bait '{bait.Id}'`
		if type(bait.Id) ~= "string" or baitIds[bait.Id] then
			err(`Bait #{i}: missing or duplicate Id '{bait.Id}'`)
		end
		baitIds[bait.Id] = true
		if not inRange(bait.Price, { 0, math.huge }) then err(`{tag}: invalid Price`) end
		if not inRange(bait.PackSize, { 1, c.Bait.MaxStack }) then err(`{tag}: invalid PackSize`) end
		for stat, limits in c.Bait.StatLimits do
			if not inRange(bait[stat], limits) then
				err(`{tag}: {stat}={bait[stat]} outside [{limits[1]}, {limits[2]}]`)
			end
		end
	end
	for id in c.Bait.StarterBaits do
		if not baitIds[id] then err(`StarterBaits: unknown bait '{id}'`) end
	end

	-- Fishing: every rarity needs a reward and minigame tuning
	for _, r in c.Rarity.List do
		for _, field in { "CatchCash", "FishSpeed", "FishJitter", "ReelDrain" } do
			if not inRange(c.Fishing[field][r.Id], { 0, math.huge }) then
				err(`Fishing.{field} missing or invalid for rarity '{r.Id}'`)
			end
		end
	end
	if not (c.Fishing.BiteWaitMin > 0 and c.Fishing.BiteWaitMax >= c.Fishing.BiteWaitMin) then
		err("Fishing: BiteWaitMin/Max invalid")
	end

	-- Upgrades: known stat, matching cost/requirement lengths, increasing costs
	if c.Upgrade then
		for _, u in c.Upgrade.List do
			local tag = `Upgrade '{u.Stat}'`
			if not c.Rod.StatLimits[u.Stat] then err(`{tag}: unknown rod stat`) end
			if not inRange(u.PerLevel, { 0, 1 }) or u.PerLevel <= 0 then err(`{tag}: invalid PerLevel`) end
			if #u.Costs == 0 or #u.Costs ~= #u.RequiredRodOrder then err(`{tag}: Costs and RequiredRodOrder lengths differ`) end
			for i, cost in u.Costs do
				if not inRange(cost, { 1, math.huge }) or cost ~= math.floor(cost) or (i > 1 and cost <= u.Costs[i - 1]) then
					err(`{tag}: Costs[{i}] invalid or not increasing`)
				end
			end
		end
	end

	-- Battle: a reward for every rarity an NPC can have
	if c.Battle then
		for _, r in c.Rarity.List do
			if not inRange(c.Battle.Reward[r.Id], { 0, math.huge }) then
				err(`Battle.Reward missing or invalid for rarity '{r.Id}'`)
			end
		end
	end

	return errors
end

-- Checks the real config modules next to this one; the vehicle catalog is server-only, so the server passes it.
function Validate.checkAll(vehicleCatalog: any): { string }
	local folder = script.Parent
	return Validate.check({
		Rarity = require(folder.RarityConfig),
		Region = require(folder.RegionConfig),
		Vehicle = vehicleCatalog,
		Rod = require(folder.RodConfig),
		Economy = require(folder.EconomyConfig),
		Bait = require(folder.BaitConfig),
		Fishing = require(folder.FishingConfig),
		Upgrade = require(folder.UpgradeConfig),
		Battle = require(folder.BattleConfig),
	})
end

return Validate
