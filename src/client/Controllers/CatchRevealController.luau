--!strict
-- "YOU CAUGHT" card (references/ui_concept/02_Catch.png). Shows only what the server sent
-- in the Success payload. Vehicle art is the icon from the payload (category text as fallback).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = ReplicatedStorage.Shared.Config
local RarityConfig = require(Config.RarityConfig)
local UIConfig = require(Config.UIConfig)
local UI = require(script.Parent.Parent.UI)

local C, F = UI.Colors, UI.Fonts

local CatchRevealController = {}

local root: Frame
local current: Frame? = nil
local spin: RBXScriptConnection? = nil

local STAT_COLORS = { Health = C.Success, Damage = C.Danger, Speed = C.Secondary, Handling = C.Special }
local STAT_ORDER = { "Health", "Damage", "Speed", "Handling" }

function CatchRevealController.hide()
	if spin then
		spin:Disconnect()
		spin = nil
	end
	local card = current
	current = nil
	if card then
		local scale = card:FindFirstChild("Pop") :: UIScale
		UI.tween(scale, UIConfig.Tween.Fast, { Scale = 0.01 })
		task.delay(UIConfig.Tween.Fast, function()
			(card.Parent :: Instance):Destroy() -- the dim backdrop that holds the card
		end)
	end
end

local function statTile(parent: Instance, order: number, name: string, value: number)
	local tile = UI.new("Frame", { LayoutOrder = order, BackgroundColor3 = C.PanelDark, Size = UDim2.fromOffset(102, 70), Parent = parent }, { UI.corner(10) })
	UI.label({ Position = UDim2.fromOffset(10, 6), Size = UDim2.fromOffset(90, 14), Text = name:upper(), Font = F.Bold, TextSize = 11, TextColor3 = C.Muted, Parent = tile })
	UI.label({ Position = UDim2.fromOffset(10, 22), Size = UDim2.fromOffset(90, 24), Text = UI.formatNumber(value), Font = F.Title, TextSize = 22, Parent = tile })
	local track = UI.new("Frame", { BackgroundColor3 = C.Stroke, Position = UDim2.fromOffset(10, 54), Size = UDim2.new(1, -20, 0, 5), Parent = tile }, { UI.corner(3) })
	local fill = UI.new("Frame", { BackgroundColor3 = STAT_COLORS[name], Size = UDim2.fromScale(0, 1), Parent = track }, { UI.corner(3) })
	local k = math.clamp(value / UIConfig.StatBarMax[name], 0.04, 1)
	task.delay(0.25 + order * 0.08, function()
		UI.tween(fill, UIConfig.Tween.Slow, { Size = UDim2.fromScale(k, 1) })
	end)
end

function CatchRevealController.show(p: any)
	CatchRevealController.hide()
	local rarity = RarityConfig.ById[p.Rarity] or RarityConfig.List[1]
	local rc = rarity.Color

	local dim = UI.new("Frame", {
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Parent = root,
	})
	UI.tween(dim, UIConfig.Tween.Normal, { BackgroundTransparency = 0.45 })

	local card = UI.panel({
		Name = "Card",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(470, 540),
		Parent = dim,
	})
	current = card
	local stroke = card:FindFirstChildOfClass("UIStroke") :: UIStroke
	stroke.Color, stroke.Thickness = rc, 4
	local fit = UI.fit(card)
	local pop = UI.new("UIScale", { Name = "Pop", Scale = 0.4 * fit, Parent = card })
	UI.tween(pop, UIConfig.Tween.Slow, { Scale = fit }, Enum.EasingStyle.Back)

	-- header
	local header = UI.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 26), Parent = card },
		{ UI.new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 10) }) })
	UI.label({ LayoutOrder = 1, Size = UDim2.fromOffset(0, 26), AutomaticSize = Enum.AutomaticSize.X, Text = "Y O U   C A U G H T", Font = F.Bold, TextSize = 15, TextColor3 = C.Muted, Parent = header })
	if p.IsNew then
		local badge = UI.new("Frame", { LayoutOrder = 2, BackgroundColor3 = C.Danger, Size = UDim2.fromOffset(52, 22), Parent = header }, { UI.corner(999) })
		UI.label({ Size = UDim2.fromScale(1, 1), Text = "NEW!", Font = F.Bold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Center, Parent = badge })
	end

	-- emblem: rarity disc behind the vehicle icon
	local emblem = UI.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 62),
		Size = UDim2.fromOffset(150, 150),
		BackgroundColor3 = rc,
		Parent = card,
	}, { UI.corner(999), UI.stroke(Color3.new(1, 1, 1), 4, 0.6) })
	UI.new("UIGradient", {
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 150)),
		Rotation = 90,
		Parent = emblem,
	})
	if p.Icon and p.Icon ~= "" then
		UI.new("ImageLabel", { BackgroundTransparency = 1, Image = p.Icon, ScaleType = Enum.ScaleType.Fit, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1.35, 1.35), ZIndex = 2, Parent = emblem })
	else
		UI.label({ Size = UDim2.fromScale(1, 1), Text = string.upper(p.Category or ""), Font = F.Title, TextSize = 30, TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = C.Background, Parent = emblem })
	end
	local rays = UI.new("Frame", { -- rotating sparkle ring for Epic and above
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(230, 230),
		BackgroundTransparency = 1,
		ZIndex = 0,
		Parent = emblem,
	})
	if rarity.Order >= 4 then
		for i = 0, 5 do
			local a = math.rad(i * 60)
			UI.new("Frame", { -- diamond sparkle (glyph fonts lack star characters)
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5 + math.cos(a) * 0.5, 0.5 + math.sin(a) * 0.5),
				Size = UDim2.fromOffset(if i % 2 == 0 then 16 else 10, if i % 2 == 0 then 16 else 10),
				Rotation = 45,
				BackgroundColor3 = rc,
				Parent = rays,
			}, { UI.corner(3) })
		end
		spin = RunService.RenderStepped:Connect(function(dt)
			rays.Rotation += dt * 25
			stroke.Transparency = 0.25 + 0.25 * math.sin(os.clock() * 4)
		end)
	end

	-- rarity badge, name, subline
	local badge = UI.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 226), Size = UDim2.fromOffset(0, 30), AutomaticSize = Enum.AutomaticSize.X, BackgroundColor3 = rc, Parent = card },
		{ UI.corner(999), UI.new("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }) })
	UI.label({ Size = UDim2.fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X, Text = "★ " .. rarity.DisplayName:upper(), Font = F.Bold, TextSize = 14, TextColor3 = C.Background, Parent = badge })
	UI.label({ Position = UDim2.fromOffset(0, 262), Size = UDim2.new(1, 0, 0, 48), Text = p.Name, Font = F.Title, TextSize = 42, TextXAlignment = Enum.TextXAlignment.Center, Parent = card })
	UI.label({ Position = UDim2.fromOffset(0, 310), Size = UDim2.new(1, 0, 0, 20), Text = `{p.Category} · {p.Region} · 1 in {UI.formatNumber(p.OneIn)}`, TextSize = 15, TextColor3 = C.Muted, TextXAlignment = Enum.TextXAlignment.Center, Parent = card })

	local stats = UI.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 342), Size = UDim2.fromOffset(432, 70), BackgroundTransparency = 1, Parent = card },
		{ UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
	for i, name in STAT_ORDER do
		statTile(stats, i, name, p.Stats[name])
	end

	UI.label({ Position = UDim2.fromOffset(0, 422), Size = UDim2.new(1, 0, 0, 24), RichText = true, Text = `<font color="#55C98B"><b>+{UI.formatNumber(p.Cash)}</b></font>  catch reward`, TextSize = 17, TextColor3 = C.Muted, TextXAlignment = Enum.TextXAlignment.Center, Parent = card })

	UI.button({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -22),
		Size = UDim2.fromOffset(240, 56),
		Text = "Keep",
		TextSize = 24,
		Parent = card,
	}, CatchRevealController.hide)
end

function CatchRevealController.Init()
	local gui, r = UI.screen("CatchReveal", 10)
	-- the dim overlay covers the whole screen, top bar included
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.IgnoreGuiInset = true
	root = r
end

return CatchRevealController
