--!strict
-- Fishing timings and formulas. All times in seconds. Server and client both read this
-- (the client only for visuals and the minigame feel; the server re-checks everything).

return table.freeze({
	SpotRadius = 14, -- studs from a FishingSpot anchor where fishing is allowed
	CastDistances = table.freeze({ 14, 10, 18, 7 }), -- tried in order in front of the player until one lands on water
	CastTime = 0.9, -- line in the air

	BiteWaitMin = 5, -- base wait before a bite, divided by FishingSpeed * bait BiteSpeed
	BiteWaitMax = 12,
	HookWindow = 1.6, -- time to react to a bite
	MinReaction = 0.12, -- faster than this after the bite = not a human reaction

	-- Reel minigame: keep the fish marker inside your zone; progress fills in the zone, drains outside.
	ReelStart = 0.3, -- starting progress (0..1)
	ReelFillRate = 0.16, -- progress/s while in zone, times FishingPower
	ReelDrainRate = 0.11, -- progress/s while out of zone
	ReelTimeout = 30,
	ZoneWidth = 0.22, -- fraction of the bar, times ReelStrength (clamped below)
	ZoneMaxWidth = 0.45,
	ZoneRise = 1.1, -- bar fractions/s the zone accelerates while holding
	ZoneGravity = 1.3, -- and falls while released
	-- Fish marker speed (bar fractions/s) and how often it changes target, per rarity
	FishSpeed = table.freeze({ Common = 0.25, Uncommon = 0.32, Rare = 0.4, Epic = 0.5, Legendary = 0.6, Mythical = 0.72 }),
	FishJitter = table.freeze({ Common = 1.4, Uncommon = 1.2, Rare = 1.0, Epic = 0.85, Legendary = 0.7, Mythical = 0.55 }),

	Cooldown = 1.2, -- after success/failure before the next cast
	LuckRarityStep = 0.5, -- rarity weight *= (1 + Luck * step) ^ (order - 1)

	CatchCash = table.freeze({ Common = 5, Uncommon = 12, Rare = 30, Epic = 80, Legendary = 250, Mythical = 1000 }),
})
