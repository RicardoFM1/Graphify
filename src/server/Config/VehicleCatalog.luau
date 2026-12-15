--!strict
-- Vehicle definitions (server-only, read-only: clients must not see undiscovered vehicles, CLAUDE.md §8.1).
-- Player-owned vehicles are instances that reference these by Id; they live in the profile, never here.
-- Numbers are first-pass placeholders until the balance simulation (TASKS E-05).

export type VehicleDef = {
	Id: string,
	Name: string,
	Category: string, -- "Tank" | "Armored" | "Truck"
	Rarity: string, -- RarityConfig Id
	Region: string, -- RegionConfig Id where it can be caught
	ModelName: string, -- model in ServerStorage.VehicleModels (tools/assemble_vehicles.luau)
	Icon: string, -- rbxassetid (blender/render_icons.py)
	SellValue: number,
	MaxHealth: number,
	Damage: number,
	Speed: number, -- studs/s
	Handling: number, -- turn rate, degrees/s
	AttackCooldown: number, -- seconds
	Description: string,
}

local list: { VehicleDef } = {
	{
		Id = "humvee", Name = "Humvee", Category = "Armored", Rarity = "Common", Region = "OilLake",
		ModelName = "Humvee", Icon = "rbxassetid://135937650017402", SellValue = 15,
		MaxHealth = 300, Damage = 20, Speed = 40, Handling = 110, AttackCooldown = 0.8,
		Description = "Light utility vehicle. Fast and nimble, but thin armor.",
	},
	{
		Id = "military_truck", Name = "Military Truck", Category = "Truck", Rarity = "Uncommon", Region = "OilLake",
		ModelName = "MilitaryTruck", Icon = "rbxassetid://112579611550368", SellValue = 40,
		MaxHealth = 450, Damage = 25, Speed = 32, Handling = 80, AttackCooldown = 1.0,
		Description = "Heavy cargo hauler with a mounted gun.",
	},
	{
		Id = "apc", Name = "APC", Category = "Armored", Rarity = "Rare", Region = "OilLake",
		ModelName = "APC", Icon = "rbxassetid://81087350990667", SellValue = 120,
		MaxHealth = 700, Damage = 35, Speed = 30, Handling = 75, AttackCooldown = 1.0,
		Description = "Wheeled armored carrier. Tough and steady.",
	},
	{
		Id = "ifv", Name = "IFV", Category = "Armored", Rarity = "Epic", Region = "OilLake",
		ModelName = "IFV", Icon = "rbxassetid://76009603798630", SellValue = 350,
		MaxHealth = 850, Damage = 55, Speed = 28, Handling = 70, AttackCooldown = 1.4,
		Description = "Tracked fighting vehicle with an autocannon turret.",
	},
	{
		Id = "light_tank", Name = "Light Tank", Category = "Tank", Rarity = "Legendary", Region = "OilLake",
		ModelName = "LightTank", Icon = "rbxassetid://74758264142057", SellValue = 1000,
		MaxHealth = 1000, Damage = 90, Speed = 26, Handling = 65, AttackCooldown = 2.0,
		Description = "Agile tank with a punchy main gun.",
	},
	{
		Id = "heavy_tank", Name = "Heavy Tank", Category = "Tank", Rarity = "Mythical", Region = "OilLake",
		ModelName = "HeavyTank", Icon = "rbxassetid://120489701655396", SellValue = 4000,
		MaxHealth = 1600, Damage = 140, Speed = 18, Handling = 45, AttackCooldown = 2.8,
		Description = "A rolling fortress dredged from the deepest oil.",
	},
}

local byId: { [string]: VehicleDef } = {}
for _, v in list do
	byId[v.Id] = v
end

return table.freeze({
	List = table.freeze(list),
	ById = table.freeze(byId),
	Categories = table.freeze({ "Tank", "Armored", "Truck" }),
	StatLimits = table.freeze({
		SellValue = { 1, 1_000_000 },
		MaxHealth = { 1, 100_000 },
		Damage = { 0, 10_000 },
		Speed = { 1, 200 },
		Handling = { 1, 720 },
		AttackCooldown = { 0.1, 30 },
	}),
})
