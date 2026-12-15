--!strict
-- Rod upgrades (CLAUDE.md §9): one level per rod stat, kept across rod changes.
-- Each level: cost, benefit (PerLevel added to the stat), limit (#Costs), requirement
-- (own a rod of at least RequiredRodOrder[level]). Final stats are clamped to RodConfig.StatLimits.

local RodConfig = require(script.Parent.RodConfig)

export type UpgradeDef = {
	Stat: string, -- RodStats field
	Name: string,
	Order: number,
	PerLevel: number,
	Costs: { number }, -- Costs[n] = price of reaching level n
	RequiredRodOrder: { number }, -- per level
	Description: string,
}

local REQ = { 1, 1, 2, 2, 3 }

local list: { UpgradeDef } = {
	{ Stat = "FishingSpeed", Name = "Quick Line", Order = 1, PerLevel = 0.08, Costs = { 100, 250, 600, 1500, 4000 }, RequiredRodOrder = REQ, Description = "Vehicles bite sooner." },
	{ Stat = "Luck", Name = "Lucky Hook", Order = 2, PerLevel = 0.04, Costs = { 150, 400, 900, 2200, 6000 }, RequiredRodOrder = REQ, Description = "Better odds of rare catches." },
	{ Stat = "ReelStrength", Name = "Wide Reel", Order = 3, PerLevel = 0.06, Costs = { 100, 250, 600, 1500, 4000 }, RequiredRodOrder = REQ, Description = "Bigger catch zone in the minigame." },
	{ Stat = "FishingPower", Name = "Power Crank", Order = 4, PerLevel = 0.08, Costs = { 100, 250, 600, 1500, 4000 }, RequiredRodOrder = REQ, Description = "Reel progress fills faster." },
}

local byStat: { [string]: UpgradeDef } = {}
for _, u in list do
	byStat[u.Stat] = u
end

-- Rod stats with the player's upgrade levels applied. Used by the server (authoritative) and the shop UI (display).
local function apply(rodId: string, levels: { [string]: number }): RodConfig.RodStats
	local base = (RodConfig.ById[rodId] or RodConfig.ById[RodConfig.StarterRod]).Stats
	local out = table.clone(base) :: any
	for _, u in list do
		local lim = RodConfig.StatLimits[u.Stat]
		out[u.Stat] = math.clamp(base[u.Stat] + (levels[u.Stat] or 0) * u.PerLevel, lim[1], lim[2])
	end
	return out
end

-- Highest rod Order the player owns.
local function bestRodOrder(rods: { [string]: boolean }): number
	local best = 0
	for id in rods do
		local r = RodConfig.ById[id]
		if r and r.Order > best then
			best = r.Order
		end
	end
	return best
end

return table.freeze({
	List = table.freeze(list),
	ByStat = table.freeze(byStat),
	apply = apply,
	bestRodOrder = bestRodOrder,
})
