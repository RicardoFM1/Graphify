--!strict
-- Fishing Shop panel: opens from the counter's ProximityPrompt, lists rods, bait packs and rod upgrades.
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

local ShopController = {}
local panel: Frame
local list: ScrollingFrame
local openPrompt: ProximityPrompt? = nil

local function section(order: number, title: string)
	UI.label({ LayoutOrder = order, Size = UDim2.new(1, 0, 0, 30), Text = title, Font = F.Title, TextSize = 20, TextColor3 = C.Primary, Parent = list })
end

local function row(order: number, color: Color3, title: string, sub: string, btnText: string, btnColor: Color3, enabled: boolean, onClick: () -> ())
	local r = UI.new("Frame", { LayoutOrder = order, BackgroundColor3 = C.PanelDark, Size = UDim2.new(1, -6, 0, 74), Parent = list }, { UI.corner(12) })
	UI.new("Frame", { BackgroundColor3 = color, Position = UDim2.fromOffset(14, 17), Size = UDim2.fromOffset(40, 40), Parent = r }, { UI.corner(10), UI.stroke(Color3.new(1, 1, 1), 2, 0.7) })
	UI.label({ Position = UDim2.fromOffset(68, 12), Size = UDim2.new(1, -230, 0, 24), Text = title, Font = F.Title, TextSize = 19, RichText = true, Parent = r })
	UI.label({ Position = UDim2.fromOffset(68, 38), Size = UDim2.new(1, -230, 0, 28), Text = sub, TextSize = 13, TextColor3 = C.Muted, TextWrapped = true, RichText = true, TextYAlignment = Enum.TextYAlignment.Top, Parent = r })
	local b = UI.button({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(140, 44),
		BackgroundColor3 = btnColor,
		Text = btnText,
		TextSize = 17,
		Parent = r,
	}, onClick)
	b.Active = enabled
	b.TextWrapped = true
	b.AutoButtonColor = false
end

local function render()
	for _, c in list:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local s = State.get()
	if not s then
		return
	end
	section(0, "Rods")
	for _, rod in RodConfig.List do
		local st = rod.Stats
		local sub = string.format("Speed x%.2g · Luck +%d%% · Reel x%.2g · Power x%.2g", st.FishingSpeed, math.floor(st.Luck * 100 + 0.5), st.ReelStrength, st.FishingPower)
		local color = ({ C.Danger, Color3.fromRGB(36, 104, 214), C.Coin })[rod.Order] or C.Stroke
		if s.EquippedRod == rod.Id then
			row(rod.Order, color, rod.Name, sub, "Equipped", C.Stroke, false, function() end)
		elseif s.Rods[rod.Id] then
			row(rod.Order, color, rod.Name, sub, "Equip", C.Secondary, true, function()
				Remotes.EquipRod:FireServer(rod.Id)
			end)
		else
			local afford = s.Cash >= rod.Price
			row(rod.Order, color, rod.Name, sub, `💰 {UI.formatNumber(rod.Price)}`, if afford then C.Success else C.Stroke, afford, function()
				Remotes.ShopBuy:FireServer("Rod", rod.Id)
			end)
		end
	end
	section(10, "Baits")
	for _, bait in BaitConfig.List do
		local have = s.Baits[bait.Id] or 0
		local title = `{bait.Name}  <font color="#9AA4B2" size="14">owned {have}</font>`
		local sub = string.format("%s<br/>+%d%% luck · bites x%.2g", bait.Description, math.floor(bait.Luck * 100 + 0.5), bait.BiteSpeed)
		local afford = s.Cash >= bait.Price
		row(10 + bait.Order, bait.Color, title, sub, `x{bait.PackSize} · 💰 {UI.formatNumber(bait.Price)}`, if afford then C.Success else C.Stroke, afford, function()
			Remotes.ShopBuy:FireServer("Bait", bait.Id)
		end)
	end
	section(20, "Upgrades")
	local now = UpgradeConfig.apply(s.EquippedRod, s.Upgrades)
	local bestOrder = UpgradeConfig.bestRodOrder(s.Rods)
	for _, up in UpgradeConfig.List do
		local level = s.Upgrades[up.Stat] or 0
		local max = #up.Costs
		local title = `{up.Name}  <font color="#9AA4B2" size="14">Lv {level}/{max}</font>`
		local sub = string.format("%s<br/>+%.3g per level · now %.3g", up.Description, up.PerLevel, (now :: any)[up.Stat])
		if level >= max then
			row(20 + up.Order, C.Secondary, title, sub, "MAX", C.Stroke, false, function() end)
		elseif bestOrder < up.RequiredRodOrder[level + 1] then
			local need = RodConfig.List[up.RequiredRodOrder[level + 1]]
			row(20 + up.Order, C.Secondary, title, sub, `Needs {need and need.Name or "better rod"}`, C.Stroke, false, function() end)
		else
			local cost = up.Costs[level + 1]
			local afford = s.Cash >= cost
			row(20 + up.Order, C.Secondary, title, sub, `💰 {UI.formatNumber(cost)}`, if afford then C.Success else C.Stroke, afford, function()
				Remotes.ShopBuy:FireServer("Upgrade", up.Stat)
			end)
		end
	end
end

function ShopController.close()
	if panel.Visible then
		local scale = panel:FindFirstChild("Pop") :: UIScale
		UI.tween(scale, UIConfig.Tween.Fast, { Scale = 0.01 })
		task.delay(UIConfig.Tween.Fast, function()
			panel.Visible = false
		end)
	end
	openPrompt = nil
end

function ShopController.open(prompt: ProximityPrompt)
	openPrompt = prompt
	render()
	panel.Visible = true
	local scale = panel:FindFirstChild("Pop") :: UIScale
	local fit = UI.fit(panel)
	scale.Scale = 0.6 * fit
	UI.tween(scale, UIConfig.Tween.Normal, { Scale = fit }, Enum.EasingStyle.Back)
end

function ShopController.Init()
	local _, root = UI.screen("ShopUI", 8)
	panel = UI.panel({
		Name = "Shop",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(620, 560),
		Visible = false,
		Parent = root,
	})
	UI.new("UIScale", { Name = "Pop", Parent = panel })
	local header = UI.new("Frame", { BackgroundColor3 = C.Primary, Size = UDim2.new(1, 0, 0, 64), Parent = panel }, { UI.corner() })
	UI.new("Frame", { BackgroundColor3 = C.Primary, BorderSizePixel = 0, Position = UDim2.new(0, 0, 1, -14), Size = UDim2.new(1, 0, 0, 14), Parent = header }) -- squares the header's bottom corners
	UI.label({ Position = UDim2.fromOffset(24, 0), Size = UDim2.new(1, -100, 1, 0), Text = "Fishing Shop", Font = F.Title, TextSize = 30, TextColor3 = C.Background, Parent = header })
	local close = UI.button({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(44, 44),
		Radius = 999,
		BackgroundColor3 = C.Danger,
		TextColor3 = C.Text,
		Text = "X",
		TextSize = 22,
		Parent = header,
	}, ShopController.close)

	list = UI.new("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(18, 76),
		Size = UDim2.new(1, -30, 1, -90),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = C.Stroke,
		Parent = panel,
	}, { UI.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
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
