--!strict
-- Design tokens (UI_UX_VFX_GUIDE.md §3, references/ui_concept/05_Tokens.png).
-- UI code reads colours, fonts and timings from here only.

local hex = Color3.fromHex

return table.freeze({
	Colors = table.freeze({
		Background = hex("#171D25"),
		Panel = hex("#2E86F5"), -- blue cartoon frames, same family as the store (references/UI/Shop_Robux.jpg)
		PanelDark = hex("#1F63CF"),
		Stroke = hex("#0E2F6B"),
		Primary = hex("#F2A541"),
		PrimaryDark = hex("#C9832A"),
		Secondary = hex("#40C5D8"),
		Text = hex("#F4F6F8"),
		Muted = hex("#BAC3CF"), -- secondary text; kept bright enough for small sizes on dark panels
		Outline = hex("#000000"), -- black text stroke (references/UI/Text_with_stroke_reference.jpg)
		ButtonText = hex("#FFFFFF"),
		Success = hex("#55C98B"),
		Danger = hex("#E65C58"),
		Special = hex("#A77BEB"),
		Coin = hex("#F5B83D"),
		-- Robux store window (references/UI/Shop_Robux.jpg)
		StoreFrame = hex("#2E86F5"),
		StoreRail = hex("#1F63CF"),
		StoreInner = hex("#7CC4FF"),
		StoreCard = hex("#3C95FF"),
		StoreEdge = hex("#0E2F6B"),
	}),
	-- FontFace values (UI.new maps `Font = <Font>` to FontFace); built-in Roblox font families
	Fonts = table.freeze({
		Title = Font.new("rbxasset://fonts/families/LuckiestGuy.json"),
		Body = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.Bold),
		Bold = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.Heavy),
	}),
	-- HUD icons drawn by tools/draw_ui_icons.py (exports/icons/ui), uploaded as image assets
	-- Sound effects: only Roblox-licensed libraries (ProSoundEffects, APM Music) or sounds bundled
	-- with the engine (rbxasset://). Catch* keys are picked by rarity Id, falling back to Catch.
	Sounds = table.freeze({
		Coin = table.freeze({ Id = "rbxassetid://9113849492", Volume = 0.5 }), -- PSE "Coins Or Keys Jingle 6"
		Catch = table.freeze({ Id = "rbxassetid://1839881844", Volume = 0.5 }), -- APM "Spinning Around (b)"
		CatchEpic = table.freeze({ Id = "rbxassetid://94590027038118", Volume = 0.6 }), -- APM "Victorious Journey Sting"
		CatchLegendary = table.freeze({ Id = "rbxassetid://1848016523", Volume = 0.6 }), -- APM "Global Success StingA"
		CatchMythical = table.freeze({ Id = "rbxassetid://1836860398", Volume = 0.7 }), -- APM "Winning Spirit"
	}),

	Icons = table.freeze({
		Inventory = "rbxassetid://86744001877953",
		Bestiary = "rbxassetid://111734296795650",
		Coin = "rbxassetid://135937132553673",
		Rod = "rbxassetid://102439220634014",
		Trophy = "rbxassetid://96568910881743",
	}),
	-- Fishing Shop product icons (same tool), keyed by rod/bait Id and upgrade Stat
	ShopIcons = table.freeze({
		basic_rod = "rbxassetid://100471367204785",
		intermediate_rod = "rbxassetid://135893832182504",
		advanced_rod = "rbxassetid://126106971125796",
		oil_worm = "rbxassetid://85394865949357",
		gear_bait = "rbxassetid://72528511515833",
		spark_lure = "rbxassetid://77435626982045",
		golden_bolt = "rbxassetid://135086660828536",
		FishingSpeed = "rbxassetid://99095124323812",
		Luck = "rbxassetid://127340127702079",
		ReelStrength = "rbxassetid://127270935752430",
		FishingPower = "rbxassetid://108097450293707",
	}),
	TextScale = 1.2, -- global multiplier on label/button TextSize
	Radius = 14,
	StrokeThickness = 3,
	DesignSize = Vector2.new(1280, 720), -- layouts are authored at this size and scaled by UIScale
	MinScale = 0.6, -- 0.6 so the left button column fits short phones (Galaxy A06: 280 px of safe height)
	MaxScale = 1.35,
	Tween = table.freeze({ Fast = 0.12, Normal = 0.25, Slow = 0.45 }),
	-- bar maxima for vehicle stat tiles (display only)
	StatBarMax = table.freeze({ Health = 2000, Damage = 150, Speed = 45, Handling = 120 }),
})
