--!strict
-- Central rarity table. Chances are base probabilities per catch and must sum to 1
-- (checked at boot by Config/Validate). Luck modifiers are applied later by the
-- catch roll, never by editing these numbers at runtime.

export type Rarity = {
	Id: string,
	DisplayName: string,
	Order: number, -- 1 = most common
	Chance: number,
	Color: Color3,
}

local list: { Rarity } = {
	{ Id = "Common", DisplayName = "Common", Order = 1, Chance = 0.55, Color = Color3.fromRGB(176, 186, 197) },
	{ Id = "Uncommon", DisplayName = "Uncommon", Order = 2, Chance = 0.25, Color = Color3.fromRGB(88, 204, 92) },
	{ Id = "Rare", DisplayName = "Rare", Order = 3, Chance = 0.12, Color = Color3.fromRGB(64, 150, 255) },
	{ Id = "Epic", DisplayName = "Epic", Order = 4, Chance = 0.055, Color = Color3.fromRGB(178, 92, 255) },
	{ Id = "Legendary", DisplayName = "Legendary", Order = 5, Chance = 0.02, Color = Color3.fromRGB(255, 176, 32) },
	{ Id = "Mythical", DisplayName = "Mythical", Order = 6, Chance = 0.005, Color = Color3.fromRGB(255, 64, 112) },
}

local byId: { [string]: Rarity } = {}
for _, r in list do
	byId[r.Id] = r
end

return table.freeze({
	List = table.freeze(list),
	ById = table.freeze(byId),
})
