--!strict
-- Design tokens (UI_UX_VFX_GUIDE.md §3, references/ui_concept/05_Tokens.png).
-- UI code reads colours, fonts and timings from here only.

local hex = Color3.fromHex

return table.freeze({
	Colors = table.freeze({
		Background = hex("#171D25"),
		Panel = hex("#252F3B"),
		PanelDark = hex("#1B222C"),
		Stroke = hex("#3A4656"),
		Primary = hex("#F2A541"),
		PrimaryDark = hex("#C9832A"),
		Secondary = hex("#40C5D8"),
		Text = hex("#E7E9ED"),
		Muted = hex("#9AA4B2"),
		Success = hex("#55C98B"),
		Danger = hex("#E65C58"),
		Special = hex("#A77BEB"),
		Coin = hex("#F5B83D"),
	}),
	-- FontFace values (UI.new maps `Font = <Font>` to FontFace); built-in Roblox font families
	Fonts = table.freeze({
		Title = Font.new("rbxasset://fonts/families/LuckiestGuy.json"),
		Body = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.Bold),
		Bold = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.Heavy),
	}),
	TextScale = 1.2, -- global multiplier on label/button TextSize
	Radius = 14,
	StrokeThickness = 2,
	DesignSize = Vector2.new(1280, 720), -- layouts are authored at this size and scaled by UIScale
	MinScale = 0.55,
	MaxScale = 1.35,
	Tween = table.freeze({ Fast = 0.12, Normal = 0.25, Slow = 0.45 }),
	-- bar maxima for vehicle stat tiles (display only)
	StatBarMax = table.freeze({ Health = 2000, Damage = 150, Speed = 45, Handling = 120 }),
})
