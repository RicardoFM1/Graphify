--!strict
-- PvE arena tuning (CLAUDE.md §10). Vehicle stats come from the server VehicleCatalog;
-- this holds only arena rules, AI scaling and rewards.

return table.freeze({
	TimeLimit = 150, -- seconds; running out counts as a loss
	EntryRange = 16, -- studs from the gate prompt
	MaxBattles = 4, -- concurrent battles sharing the arena (each with its own spawn pair)

	FireRange = 140, -- studs
	AimTolerance = 6, -- degrees: turret must point this close to the target for a shot to count
	TurretTurnFactor = 0.8, -- turret deg/s = Handling * factor
	Acceleration = 1.5, -- reaches top speed in 1/1.5 s
	ReverseFactor = 0.5, -- reverse speed = Speed * factor

	EnemyStatScale = 0.75, -- NPC Health and Damage multiplier
	EnemyCooldownScale = 1.6, -- NPC AttackCooldown multiplier (it never misses an aligned shot, players do)
	EnemyPreferredRange = { 30, 55 }, -- AI keeps its distance within this band

	-- Cash for beating an NPC, by the NPC vehicle's rarity (NPC tier = player vehicle tier)
	Reward = table.freeze({ Common = 40, Uncommon = 70, Rare = 120, Epic = 220, Legendary = 400, Mythical = 800 }),
})
