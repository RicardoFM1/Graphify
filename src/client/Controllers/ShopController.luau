--!strict
-- Fishing Shop (references/UI/Normal_shop_Rods.jpg): opens from the counter's ProximityPrompt.
-- Tabs Rods / Bait / Upgrades, a grid of product cards and a detail panel for the selected one.
-- Buying only sends a request; prices, ownership and cash are checked by ShopService.

local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage.Shared.Config
local RodConfig = require(Config.RodConfig)
local BaitConfig = require(Config.BaitConfig)
local UpgradeConfig = require(Config.UpgradeConfig)
local UIConfig = require(Config.UIConfig)
local UI = require(script.Parent.Parent.UI)
local State = require(script.Parent.Parent.State)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local C, F = UI.Colors, UI.Fonts
local Icons = UIConfig.ShopIcons

local DETAIL_W = 270
local ROD_TINT = { C.Danger, Color3.fromRGB(48, 120, 230), C.Coin }
local STAT_NAMES = { FishingSpeed = "Bite speed", Luck = "Luck", ReelStrength = "Catch zone", FishingPower = "Reel power" }
local STAT_ORDER = { "FishingSpeed", "Luck", "ReelStrength", "FishingPower" }

local ShopController = {}
local panel: Frame
local content: ScrollingFrame
local detail: Frame
local tabButtons: { [string]: TextButton } = {}
local tab = "Rods"
local selected: { [string]: string } = { Rods = RodConfig.List[1].Id, Bait = BaitConfig.List[1].Id, Upgrades = UpgradeConfig.List[1].Stat }
local openPrompt: ProximityPrompt? = nil

-- What a product shows and does right now: card/detail texts and the action button.
type Offer = {
	key: string,
	icon: string,
	tint: Color3,
	name: string,
	description: string,
	tag: string, -- small line on the card ("Owned 3", "Level 2/5")
	stats: { { string } }, -- detail rows { label, value }
	button: string,
	buttonColor: Color3,
	action: (() -> ())?, -- nil = button disabled
}

local function pct(x: number): string
	return `+{math.floor(x * 100 + 0.5)}%`
end

local function mult(x: number): string
	return string.format("x%.2g", x)
end

local function statText(stat: string, v: number): string
	return if stat == "Luck" then pct(v) else mult(v)
end

local function offers(s: any): { Offer }
	local out = {}
	if tab == "Rods" then
		for _, rod in RodConfig.List do
			local o: Offer = {
				key = rod.Id,
				icon = Icons[rod.Id],
				tint = ROD_TINT[rod.Order] or C.Stroke,
				name = rod.Name,
				description = if rod.Price == 0 then "The rod every angler starts with." else "Better stats on every cast.",
				tag = "",
				stats = {},
				button = "",
				buttonColor = C.Stroke,
			}
			for _, stat in STAT_ORDER do
				table.insert(o.stats, { STAT_NAMES[stat], statText(stat, (rod.Stats :: any)[stat]) })
			end
			if s.EquippedRod == rod.Id then
				o.tag, o.button = "Equipped", "Equipped"
			elseif s.Rods[rod.Id] then
				o.tag, o.button, o.buttonColor = "Owned", "Equip", C.Secondary
				o.action = function()
					Remotes.EquipRod:FireServer(rod.Id)
				end
			else
				local afford = s.Cash >= rod.Price
				o.tag, o.button = `💰 {UI.formatNumber(rod.Price)}`, `💰 {UI.formatNumber(rod.Price)}`
				o.buttonColor = if afford then C.Success else C.Stroke
				o.action = if afford
					then function()
						Remotes.ShopBuy:FireServer("Rod", rod.Id)
					end
					else nil
			end
			table.insert(out, o)
		end
	elseif tab == "Bait" then
		for _, bait in BaitConfig.List do
			local afford = s.Cash >= bait.Price
			table.insert(out, {
				key = bait.Id,
				icon = Icons[bait.Id],
				tint = bait.Color,
				name = bait.Name,
				description = bait.Description,
				tag = `Owned {s.Baits[bait.Id] or 0}`,
				stats = { { "Luck", pct(bait.Luck) }, { "Bite speed", mult(bait.BiteSpeed) }, { "Pack", `{bait.PackSize} baits` } },
				button = `💰 {UI.formatNumber(bait.Price)}`,
				buttonColor = if afford then C.Success else C.Stroke,
				action = if afford
					then function()
						Remotes.ShopBuy:FireServer("Bait", bait.Id)
					end
					else nil,
			})
		end
	else
		local now = UpgradeConfig.apply(s.EquippedRod, s.Upgrades)
		local bestOrder = UpgradeConfig.bestRodOrder(s.Rods)
		for _, up in UpgradeConfig.List do
			local level = s.Upgrades[up.Stat] or 0
			local max = #up.Costs
			local cur = (now :: any)[up.Stat]
			local o: Offer = {
				key = up.Stat,
				icon = Icons[up.Stat],
				tint = C.Secondary,
				name = up.Name,
				description = up.Description,
				tag = `Level {level}/{max}`,
				stats = { { "Level", `{level} / {max}` }, { STAT_NAMES[up.Stat], statText(up.Stat, cur) } },
				button = "MAX",
				buttonColor = C.Stroke,
			}
			if level < max then
				table.insert(o.stats, { "Next level", statText(up.Stat, cur + up.PerLevel) })
				local need = up.RequiredRodOrder[level + 1]
				if bestOrder < need then
					local rod = RodConfig.List[need]
					o.button = `Needs {rod and rod.Name or "a better rod"}`
				else
					local cost = up.Costs[level + 1]
					local afford = s.Cash >= cost
					o.button, o.buttonColor = `💰 {UI.formatNumber(cost)}`, if afford then C.Success else C.Stroke
					o.action = if afford
						then function()
							Remotes.ShopBuy:FireServer("Upgrade", up.Stat)
						end
						else nil
				end
			end
			table.insert(out, o)
		end
	end
	return out
end

local function iconTile(parent: Instance, o: Offer, size: number, y: number)
	local tile = UI.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, y), Size = UDim2.fromOffset(size, size), BackgroundColor3 = o.tint, Parent = parent }, {
		UI.corner(14),
		UI.stroke(C.StoreEdge, 3),
		UI.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 170)) }),
	})
	UI.new("ImageLabel", { BackgroundTransparency = 1, Image = o.icon, ScaleType = Enum.ScaleType.Fit, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.86, 0.86), Parent = tile })
end

local render: () -> ()

local function renderDetail(o: Offer?)
	for _, c in detail:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	if not o then
		return
	end
	iconTile(detail, o, 130, 16)
	UI.label({ Position = UDim2.fromOffset(12, 154), Size = UDim2.new(1, -24, 0, 32), Text = o.name, Font = F.Title, TextSize = 26, TextXAlignment = Enum.TextXAlignment.Center, TextScaled = false, Parent = detail })
	UI.label({ Position = UDim2.fromOffset(16, 188), Size = UDim2.new(1, -32, 0, 40), Text = o.description, Font = F.Bold, TextSize = 15, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Top, Parent = detail })
	for i, row in o.stats do
		local r = UI.new("Frame", { Position = UDim2.fromOffset(14, 230 + (i - 1) * 34), Size = UDim2.new(1, -28, 0, 30), BackgroundColor3 = C.StoreRail, Parent = detail }, { UI.corner(10) })
		UI.label({ Position = UDim2.fromOffset(10, 0), Size = UDim2.new(0.6, -10, 1, 0), Text = row[1], Font = F.Bold, TextSize = 15, Parent = r })
		UI.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 0), Size = UDim2.new(0.4, 0, 1, 0), Text = row[2], Font = F.Title, TextSize = 18, TextColor3 = C.Coin, TextXAlignment = Enum.TextXAlignment.Right, Parent = r })
	end
	-- pinned to the bottom of the panel, or right under the stats when the window is short (phones)
	local statsEnd = 230 + #o.stats * 34 + 8
	local b = UI.button({
		Name = "Action",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, math.max(statsEnd, panel.Size.Y.Offset - 86 - 66)),
		Size = UDim2.new(1, -28, 0, 52),
		BackgroundColor3 = o.buttonColor,
		Text = o.button,
		TextSize = 22,
		TextWrapped = true,
		Parent = detail,
	}, function()
		if o.action then
			o.action()
		end
	end)
	b.Active = o.action ~= nil
end

render = function()
	for _, c in content:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	for name, b in tabButtons do
		UI.setButtonColor(b, if name == tab then C.StoreCard else C.StoreRail)
	end
	local s = State.get()
	if not s then
		return
	end
	local grid = UI.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = content }, {
		UI.new("UIGridLayout", { CellSize = UDim2.fromOffset(142, 196), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local pick: Offer? = nil
	for i, o in offers(s) do
		local isSel = selected[tab] == o.key
		if isSel then
			pick = o
		end
		local card = UI.new("TextButton", {
			Name = o.key,
			LayoutOrder = i,
			Text = "",
			AutoButtonColor = false,
			BackgroundColor3 = C.StoreCard,
			Parent = grid,
		}, {
			UI.corner(16),
			UI.stroke(if isSel then C.Coin else C.StoreEdge, if isSel then 4 else 3),
			UI.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 215, 240)) }),
		})
		card.Activated:Connect(function()
			selected[tab] = o.key
			render()
		end)
		UI.label({ Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 0, 26), Text = o.name, Font = F.Title, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Center, Parent = card })
		UI.new("UITextSizeConstraint", { MaxTextSize = 20, Parent = card:FindFirstChildOfClass("TextLabel") })
		iconTile(card, o, 104, 36)
		local tag = UI.button({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), Size = UDim2.new(1, -16, 0, 36), BackgroundColor3 = if o.action then o.buttonColor else C.StoreRail, Text = o.tag, TextSize = 17, Parent = card })
		tag.Interactable = false -- display only: clicks fall through to the card, which selects
	end
	renderDetail(pick)
end

function ShopController.close()
	UI.popClose(panel)
	openPrompt = nil
end

function ShopController.open(prompt: ProximityPrompt)
	openPrompt = prompt
	UI.popOpen(panel, 90) -- first: it sets the window height the detail layout reads
	render()
end

function ShopController.Init()
	local _, root = UI.screen("ShopUI", 8)
	panel, content, tabButtons = UI.window({
		Name = "Shop",
		Title = "Fishing Shop",
		Icon = Icons.basic_rod,
		Size = Vector2.new(940, 540),
		Top = 70,
		Parent = root,
		Tabs = {
			{ Name = "Rods", Icon = Icons.intermediate_rod },
			{ Name = "Bait", Icon = Icons.oil_worm },
			{ Name = "Upgrades", Icon = Icons.FishingPower },
		},
		OnTab = function(name)
			tab = name
			render()
		end,
		OnClose = ShopController.close,
	})
	content.Size -= UDim2.fromOffset(DETAIL_W + 14, 0)

	-- striped awning across the top of the frame
	local awning = UI.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 6), Size = UDim2.new(1, -32, 0, 56), ZIndex = 2, ClipsDescendants = false, Parent = panel }, {
		UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalFlex = Enum.UIFlexAlignment.Fill, SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local stripes = { C.Danger, C.Coin, C.Primary }
	for i = 1, 14 do
		local col = stripes[(i - 1) % #stripes + 1]
		local s = UI.new("Frame", { LayoutOrder = i, BackgroundTransparency = 1, Size = UDim2.new(0, 10, 1, 0), Parent = awning })
		UI.new("Frame", { BackgroundColor3 = col, Size = UDim2.new(1, 0, 1, 0), ZIndex = 2, Parent = s }, { UI.corner(999), UI.stroke(C.StoreEdge, 2) })
		UI.new("Frame", { BackgroundColor3 = col, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0.5, 0), ZIndex = 3, Parent = s })
	end

	detail = UI.new("ScrollingFrame", {
		Name = "Detail",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -16, 0, 70),
		Size = UDim2.new(0, DETAIL_W, 1, -86),
		BackgroundColor3 = C.StoreCard,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = C.StoreEdge,
		VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
		Parent = panel,
	}, { UI.corner(18), UI.stroke(C.StoreEdge, 3) }) :: any
end

function ShopController.Start()
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		if prompt:GetAttribute("Action") == "OpenShop" then
			ShopController.open(prompt)
		end
	end)
	State.changed:Connect(function()
		if panel.Visible then
			render()
		end
	end)
	-- close when walking away from the counter
	local player = Players.LocalPlayer
	task.spawn(function()
		while true do
			task.wait(0.5)
			local prompt = openPrompt
			local char = player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
			local at = prompt and prompt.Parent
			if prompt and (not hrp or not at or not at:IsA("BasePart") or (hrp.Position - at.Position).Magnitude > prompt.MaxActivationDistance + 6) then
				ShopController.close()
			end
		end
	end)
end

return ShopController
