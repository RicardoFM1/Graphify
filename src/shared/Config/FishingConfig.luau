--!strict
-- Fishing timings and formulas. All times in seconds. Server and client both read this
-- (the client only for visuals and the minigame feel; the server re-checks everything).

return table.freeze({
	-- Fishing works anywhere the cast lands on lake water; the FishingSpot anchors only name the
	-- area in the HUD (within SpotRadius).
	SpotRadius = 14,
	LeaveRadius = 8, -- walking this far from where you cast cancels the line
	-- Hold to charge, release to cast: power 0..1 maps to CastMinDist..CastMaxDist in front of the player.
	CastMinDist = 7,
	CastMaxDist = 20,
	ChargeCycle = 1.1, -- seconds for the power meter to fill; it then bounces back down
	CastDistances = table.freeze({ 14, 10, 18, 7 }), -- fallbacks when the charged distance misses the water
	CastTime = 0.9, -- line in the air

	BiteWaitMin = 5, -- base wait before a bite, divided by FishingSpeed * bait BiteSpeed
	BiteWaitMax = 12,
	HookWindow = 2.5, -- time to react to a bite
	MinReaction = 0.12, -- faster than this after the bite = not a human reaction

	-- Reel minigame: keep the fish marker inside your zone; progress fills in the zone, drains outside.
	-- No visible timer: the round ends only at 100% (caught) or 0% (escaped).
	ReelStart = 0.35, -- starting progress (0..1)
	ReelFillRate = 0.2, -- progress/s while in zone, times FishingPower
	ReelDrainRate = 0.1, -- progress/s while out of zone, times ReelDrain[rarity]
	ReelMaxTime = 180, -- server-only safety net for a client that never reports; never shown
	ZoneWidth = 0.3, -- fraction of the bar, times ReelStrength (clamped below)
	ZoneMaxWidth = 0.5,
	ZoneRise = 1.1, -- bar fractions/s the zone accelerates while holding
	ZoneGravity = 1.3, -- and falls while released
	-- Difficulty per rarity: fish marker speed (bar fractions/s), seconds between target changes
	-- and drain multiplier. Gentle curve: Mythical is roughly twice as twitchy as Common.
	FishSpeed = table.freeze({ Common = 0.16, Uncommon = 0.2, Rare = 0.25, Epic = 0.31, Legendary = 0.37, Mythical = 0.44 }),
	FishJitter = table.freeze({ Common = 1.9, Uncommon = 1.7, Rare = 1.5, Epic = 1.3, Legendary = 1.15, Mythical = 1.0 }),
	ReelDrain = table.freeze({ Common = 0.8, Uncommon = 0.9, Rare = 1.0, Epic = 1.15, Legendary = 1.3, Mythical = 1.45 }),

	-- Character animations (R15, generated with Studio's generate_animation and published).
	-- The cast and the rare-catch pose are procedural (FishingController / CatchCutsceneController).
	-- Length = seconds each is squeezed into when played (nil = natural speed, looped).
	Anims = table.freeze({
		Hook = table.freeze({ Id = "rbxassetid://92595338467782", Length = 0.5 }),
		Reel = table.freeze({ Id = "rbxassetid://70435837941907" }),
	}),
	CutsceneMinOrder = 3, -- rarity Order from which a catch plays the cutscene (3 = Rare)

	Cooldown = 1.2, -- after success/failure before the next cast
	LuckRarityStep = 0.5, -- rarity weight *= (1 + Luck * step) ^ (order - 1)

	CatchCash = table.freeze({ Common = 5, Uncommon = 12, Rare = 30, Epic = 80, Legendary = 250, Mythical = 1000 }),
})
