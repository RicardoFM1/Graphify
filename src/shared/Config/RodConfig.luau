--!strict
-- Fishing rods. Stat meaning (formulas live in FishingService, TASKS P-03/P-04):
--   FishingSpeed  multiplier on bite wait time divisor (higher = faster bites)
--   Luck          shifts catch odds toward rarer tiers
--   ReelStrength  widens the minigame catch zone
--   FishingPower  how fast the reel bar fills
-- Upgrades (TASKS E-04) add to these and are clamped to StatLimits.

export type RodStats = {
	FishingSpeed: number,
	Luck: number,
	ReelStrength: number,
	FishingPower: number,
}

export type RodDef = {
	Id: string,
	Name: string,
	Order: number,
	Price: number, -- 0 = starter rod
	Stats: RodStats,
}

local list: { RodDef } = {
	{
		Id = "basic_rod", Name = "Basic Rod", Order = 1, Price = 0,
		Stats = { FishingSpeed = 1.0, Luck = 0, ReelStrength = 1.0, FishingPower = 1.0 },
	},
	{
		Id = "intermediate_rod", Name = "Intermediate Rod", Order = 2, Price = 750,
		Stats = { FishingSpeed = 1.25, Luck = 0.15, ReelStrength = 1.2, FishingPower = 1.25 },
	},
	{
		Id = "advanced_rod", Name = "Advanced Rod", Order = 3, Price = 5000,
		Stats = { FishingSpeed = 1.6, Luck = 0.35, ReelStrength = 1.45, FishingPower = 1.6 },
	},
}

local byId: { [string]: RodDef } = {}
for _, r in list do
	byId[r.Id] = r
end

return table.freeze({
	List = table.freeze(list),
	ById = table.freeze(byId),
	StarterRod = "basic_rod",
	StatLimits = table.freeze({
		FishingSpeed = { 0.5, 3 },
		Luck = { 0, 1 },
		ReelStrength = { 0.5, 3 },
		FishingPower = { 0.5, 3 },
	}),
})
