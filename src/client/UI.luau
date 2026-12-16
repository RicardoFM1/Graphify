--!strict
-- Small UI toolkit shared by controllers: instance builder, themed panel/label/button,
-- auto-scaling ScreenGui and tween helper. Visual values come from UIConfig only.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local UIConfig = require(ReplicatedStorage.Shared.Config.UIConfig)
local C, F = UIConfig.Colors, UIConfig.Fonts

local UI = {}
UI.Colors, UI.Fonts = C, F

-- UI.new("Frame", { Size = ..., Parent = ... }, { child1, child2 })
function UI.new(class: string, props: { [string]: any }?, children: { Instance }?): any
	local inst = Instance.new(class)
	local parent = nil
	for k, v in props or {} do
		if k == "Parent" then
			parent = v
		elseif k == "Font" and typeof(v) == "Font" then
			(inst :: any).FontFace = v
		else
			(inst :: any)[k] = v
		end
	end
	for _, child in children or {} do
		child.Parent = inst
	end
	inst.Parent = parent
	return inst
end

function UI.corner(r: number?): UICorner
	return UI.new("UICorner", { CornerRadius = UDim.new(0, r or UIConfig.Radius) })
end

function UI.stroke(color: Color3?, thickness: number?, transparency: number?): UIStroke
	return UI.new("UIStroke", {
		Color = color or C.Stroke,
		Thickness = thickness or UIConfig.StrokeThickness,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

function UI.padding(px: number): UIPadding
	local u = UDim.new(0, px)
	return UI.new("UIPadding", { PaddingLeft = u, PaddingRight = u, PaddingTop = u, PaddingBottom = u })
end

function UI.tween(inst: Instance, t: number, props: { [string]: any }, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween
	local tw = TweenService:Create(inst, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

-- Rounded dark panel with the standard border.
function UI.panel(props: { [string]: any }, children: { Instance }?): Frame
	props.BackgroundColor3 = props.BackgroundColor3 or C.Panel
	props.BorderSizePixel = 0
	local f = UI.new("Frame", props, children)
	UI.corner().Parent = f
	UI.stroke().Parent = f
	return f
end

-- Black outline behind light and coloured text (cartoon style, references/UI). Dark text (on
-- light badges) gets none. Named so panel/button border lookups never see it.
local function outlineText(t: TextLabel | TextButton, thickness: number)
	local _, _, v = t.TextColor3:ToHSV()
	if v > 0.35 then
		UI.new("UIStroke", { Name = "TextOutline", ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual, Color = C.Outline, Thickness = thickness, LineJoinMode = Enum.LineJoinMode.Round, Parent = t })
	end
end

function UI.label(props: { [string]: any }): TextLabel
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Font = props.Font or F.Body
	props.TextColor3 = props.TextColor3 or C.Text
	props.TextSize = (props.TextSize or 16) * UIConfig.TextScale
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	local l = UI.new("TextLabel", props)
	outlineText(l, if props.Font == F.Title then 3 else 2)
	return l
end

-- Button with hover / press feedback. `color` is the fill; white text outlined in a dark shade of it.
function UI.button(props: { [string]: any }, onClick: (() -> ())?): TextButton
	local fill = props.BackgroundColor3 or C.Primary
	props.BackgroundColor3 = fill
	props.AutoButtonColor = false
	props.BorderSizePixel = 0
	props.Font = props.Font or F.Title
	props.TextSize = (props.TextSize or 20) * UIConfig.TextScale
	props.TextColor3 = props.TextColor3 or C.ButtonText
	local radius = props.Radius -- our option, not a TextButton property
	props.Radius = nil
	-- "💰 120" -> coin icon + "120", centred together (emoji coins render inconsistently per device)
	local before, after = nil, nil
	if type(props.Text) == "string" then
		before, after = props.Text:match("^(.-)%s*💰%s*(.*)$")
	end
	if after then
		props.Text = ""
	end
	local b = UI.new("TextButton", props)
	if after then
		local row = UI.new("Frame", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0, 1),
			AutomaticSize = Enum.AutomaticSize.X,
			Parent = b,
		}, { UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }) })
		UI.coin({ LayoutOrder = 2, Size = UDim2.fromOffset(props.TextSize * 1.1, props.TextSize * 1.1), Parent = row })
		for order, text in { [1] = before, [3] = after } do
			if text ~= "" then
				local l = UI.label({ LayoutOrder = order, Size = UDim2.fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X, Text = text, Font = props.Font, TextColor3 = props.TextColor3, Parent = row })
				l.TextSize = props.TextSize -- already scaled above
				local o = l:FindFirstChild("TextOutline") :: UIStroke?
				if o then
					o.Thickness = 3
				end
			end
		end
	end
	UI.corner(radius).Parent = b
	-- highlight: glossy top-to-bottom shading + darker outline of the fill
	UI.new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(215, 215, 215)),
		Parent = b,
	})
	local h0, s0, v0 = fill:ToHSV()
	local border = UI.stroke(Color3.fromHSV(h0, s0, v0 * 0.6), 3)
	border.Name = "Border"
	border.Parent = b
	outlineText(b, 3)
	local scale = UI.new("UIScale", { Parent = b })
	b:SetAttribute("Fill", fill)
	local function shade(k: number)
		local h, s, v = (b:GetAttribute("Fill") :: Color3):ToHSV()
		return Color3.fromHSV(h, s, math.clamp(v * k, 0, 1))
	end
	b.MouseEnter:Connect(function()
		if b.Active then
			UI.tween(b, UIConfig.Tween.Fast, { BackgroundColor3 = shade(1.12) })
		end
	end)
	b.MouseLeave:Connect(function()
		UI.tween(b, UIConfig.Tween.Fast, { BackgroundColor3 = b:GetAttribute("Fill") })
		UI.tween(scale, UIConfig.Tween.Fast, { Scale = 1 })
	end)
	b.MouseButton1Down:Connect(function()
		if b.Active then
			UI.tween(scale, UIConfig.Tween.Fast, { Scale = 0.94 })
		end
	end)
	b.MouseButton1Up:Connect(function()
		UI.tween(scale, UIConfig.Tween.Fast, { Scale = 1 }, Enum.EasingStyle.Back)
	end)
	if onClick then
		b.Activated:Connect(function()
			if b.Active then
				onClick()
			end
		end)
	end
	return b
end

-- Coin icon image (UIConfig.Icons.Coin).
function UI.coin(props: { [string]: any }): ImageLabel
	props.BackgroundTransparency = 1
	props.Image = UIConfig.Icons.Coin
	props.ScaleType = Enum.ScaleType.Fit
	return UI.new("ImageLabel", props)
end

-- Recolours a button made by UI.button (state swaps like Buy -> Owned); hover follows it.
function UI.setButtonColor(b: TextButton, color: Color3)
	b:SetAttribute("Fill", color)
	b.BackgroundColor3 = color
	local h, s, v = color:ToHSV()
	;(b:FindFirstChild("Border") :: UIStroke).Color = Color3.fromHSV(h, s, v * 0.6)
end

-- ScreenGui whose content is authored at UIConfig.DesignSize and scaled to the viewport.
function UI.screen(name: string, displayOrder: number?): (ScreenGui, Frame)
	local gui = UI.new("ScreenGui", {
		Name = name,
		ResetOnSpawn = false,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, -- keep clear of Roblox's top bar (menu/chat)
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = displayOrder or 0,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	})
	-- root keeps the design aspect ratio inside the safe area; children lay out in design pixels
	local root = UI.new("Frame", {
		Name = "Root",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(UIConfig.DesignSize.X, UIConfig.DesignSize.Y),
		Parent = gui,
	})
	local scale = UI.new("UIScale", { Parent = root })
	local function fit()
		local vp = gui.AbsoluteSize
		if vp.X <= 0 then
			return
		end
		local k = math.clamp(math.min(vp.X / UIConfig.DesignSize.X, vp.Y / UIConfig.DesignSize.Y), UIConfig.MinScale, UIConfig.MaxScale)
		scale.Scale = k
		-- stretch the root to fill the whole screen in design pixels, so corner anchors hug the edges
		root.Size = UDim2.fromOffset(vp.X / k, vp.Y / k)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	return gui, root
end

-- Scale (<= 1) at which an offset-sized panel fits its UI.screen root (design pixels) with a
-- margin, so big modals still fit short phone screens. Use as the target of the panel's pop UIScale.
function UI.fit(panel: GuiObject, margin: number?): number
	local root = panel:FindFirstAncestor("Root") :: Frame?
	if not root or panel.Size.X.Offset <= 0 or panel.Size.Y.Offset <= 0 then
		return 1
	end
	local m = margin or 24
	return math.min(1, (root.Size.X.Offset - m) / panel.Size.X.Offset, (root.Size.Y.Offset - m) / panel.Size.Y.Offset)
end

-- Shop-style window (references/UI/Shop_Robux.jpg, Normal_shop_Rods.jpg): blue frame, big title
-- breaking out of the top-left corner, red X, tab rail on the left and a scrolling content area.
-- opts: Name, Title, Icon (image), Size (Vector2), Parent, Top (content y, default 40),
-- Tabs { { Name, Icon, Badge? } }, OnTab(name), OnClose. Returns panel, content, tab buttons.
function UI.window(opts: { [string]: any }): (Frame, ScrollingFrame, { [string]: TextButton })
	local top = opts.Top or 40
	local panel = UI.new("Frame", {
		Name = opts.Name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 20),
		Size = UDim2.fromOffset(opts.Size.X, opts.Size.Y),
		BackgroundColor3 = C.StoreFrame,
		Visible = false,
		Parent = opts.Parent,
	}, { UI.corner(24), UI.stroke(C.StoreEdge, 5), UI.new("UIScale", { Name = "Pop" }) })

	UI.new("ImageLabel", { BackgroundTransparency = 1, Image = opts.Icon, ScaleType = Enum.ScaleType.Fit, Position = UDim2.fromOffset(-22, -52), Size = UDim2.fromOffset(84, 84), ZIndex = 4, Parent = panel })
	local title = UI.label({ Name = "Title", Position = UDim2.fromOffset(66, -50), Size = UDim2.fromOffset(600, 76), Text = opts.Title, Font = F.Title, TextSize = 54, ZIndex = 4, Parent = panel })
	local outline = title:FindFirstChild("TextOutline") :: UIStroke?
	if outline then
		outline.Thickness = 5
	end
	UI.button({
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -10, 0, 10),
		Size = UDim2.fromOffset(64, 64),
		BackgroundColor3 = C.Danger,
		Text = "X",
		TextSize = 34,
		ZIndex = 4,
		Parent = panel,
	}, opts.OnClose)

	local rail = UI.new("Frame", { BackgroundColor3 = C.StoreRail, Position = UDim2.fromOffset(16, top), Size = UDim2.fromOffset(104, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = panel }, {
		UI.corner(18),
		UI.stroke(C.StoreEdge, 3),
		UI.padding(8),
		UI.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	local tabs: { [string]: TextButton } = {}
	for i, spec in opts.Tabs do
		local t = UI.button({ Name = spec.Name .. "Tab", LayoutOrder = i, Size = UDim2.fromOffset(88, 88), BackgroundColor3 = C.StoreRail, Text = "", Parent = rail }, function()
			opts.OnTab(spec.Name)
		end)
		UI.new("ImageLabel", { BackgroundTransparency = 1, Image = spec.Icon, ScaleType = Enum.ScaleType.Fit, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 6), Size = UDim2.fromOffset(52, 52), Parent = t })
		if spec.Badge then
			UI.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 28), Size = UDim2.fromOffset(40, 28), Text = spec.Badge, Font = F.Title, TextSize = 22, TextXAlignment = Enum.TextXAlignment.Right, Parent = t })
		end
		UI.label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.new(1, 0, 0, 22), Text = spec.Name, Font = F.Title, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Center, Parent = t })
		tabs[spec.Name] = t
	end

	local content = UI.new("ScrollingFrame", {
		Name = "Content",
		BackgroundColor3 = C.StoreInner,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(136, top),
		Size = UDim2.new(1, -152, 1, -top - 16),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = C.StoreEdge,
		Parent = panel,
	}, {
		UI.corner(18),
		UI.stroke(C.StoreEdge, 3),
		UI.padding(18),
		UI.new("UIListLayout", { Padding = UDim.new(0, 18), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	return panel, content, tabs
end

-- Pop-in / pop-out for panels with a "Pop" UIScale (margin: room for parts sticking out).
-- Short screens (phones in landscape) take height off the window instead of shrinking it whole,
-- so text keeps its size; window contents scroll. Never taller than designed, never under 340.
local function fitWindowHeight(panel: GuiObject, margin: number)
	local root = panel:FindFirstAncestor("Root") :: Frame?
	if not root or panel.Size.Y.Scale ~= 0 then
		return
	end
	local designH = panel:GetAttribute("DesignH") or panel.Size.Y.Offset
	panel:SetAttribute("DesignH", designH)
	local h = math.clamp(root.Size.Y.Offset - margin, 340, designH)
	panel.Size = UDim2.fromOffset(panel.Size.X.Offset, h)
end

function UI.popOpen(panel: GuiObject, margin: number?)
	fitWindowHeight(panel, margin or 24)
	panel.Visible = true
	local scale = panel:FindFirstChild("Pop") :: UIScale
	local fit = UI.fit(panel, margin)
	scale.Scale = 0.6 * fit
	UI.tween(scale, UIConfig.Tween.Normal, { Scale = fit }, Enum.EasingStyle.Back)
end

function UI.popClose(panel: GuiObject)
	if panel.Visible then
		UI.tween(panel:FindFirstChild("Pop") :: UIScale, UIConfig.Tween.Fast, { Scale = 0.01 })
		task.delay(UIConfig.Tween.Fast, function()
			panel.Visible = false
		end)
	end
end

function UI.formatNumber(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

return UI
