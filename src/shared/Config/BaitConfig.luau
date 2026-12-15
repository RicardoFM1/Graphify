--!strict
-- Baits: consumables, one is used per cast (even if the catch then escapes).
-- Fishing without bait is allowed, just without bonuses.
--   Luck          added to the rod's Luck for the catch roll
--   BiteSpeed     multiplies the rod's FishingSpeed (higher = shorter wait for a bite)
-- Bought in packs at the Fishing Shop (Price is for the whole pack).

export type BaitDef = {
	Id: string,
	Name: string,
	Order: number,
	Price: number,
	PackSize: number,
	Luck: number,
	BiteSpeed: number,
	Color: Color3,
	Description: string,
}

local list: { BaitDef } = {
	{
		Id = "oil_worm", Name = "Oil Worm", Order = 1, Price = 15, PackSize = 5,
		Luck = 0.05, BiteSpeed = 1.15, Color = Color3.fromRGB(176, 120, 92),
		Description = "A slimy classic. Bites come a little faster.",
	},
	{
		Id = "gear_bait", Name = "Gear Bait", Order = 2, Price = 60, PackSize = 5,
		Luck = 0.05, BiteSpeed = 1.5, Color = Color3.fromRGB(150, 156, 170),
		Description = "Clanky and shiny. Vehicles can't resist a quick nibble.",
	},
	{
		Id = "spark_lure", Name = "Spark Plug Lure", Order = 3, Price = 90, PackSize = 5,
		Luck = 0.2, BiteSpeed = 1.0, Color = Color3.fromRGB(64, 197, 216),
		Description = "Draws in rarer machines from the deep.",
	},
	{
		Id = "golden_bolt", Name = "Golden Bolt", Order = 4, Price = 450, PackSize = 3,
		Luck = 0.45, BiteSpeed = 1.2, Color = Color3.fromRGB(255, 190, 40),
		Description = "Legends say Mythical tanks love gold.",
	},
}

local byId: { [string]: BaitDef } = {}
for _, b in list do
	byId[b.Id] = b
end

return table.freeze({
	List = table.freeze(list),
	ById = table.freeze(byId),
	StarterBaits = table.freeze({ oil_worm = 10 }), -- given to new profiles
	MaxStack = 999,
	StatLimits = table.freeze({ Luck = { 0, 1 }, BiteSpeed = { 0.5, 3 } }),
})
