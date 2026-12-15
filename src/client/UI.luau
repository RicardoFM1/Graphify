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

function UI.label(props: { [string]: any }): TextLabel
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Font = props.Font or F.Body
	props.TextColor3 = props.TextColor3 or C.Text
	props.TextSize = (props.TextSize or 16) * UIConfig.TextScale
	props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
	return UI.new("TextLabel", props)
end

-- Button with hover / press feedback. `color` is the fill; text is dark on light fills.
function UI.button(props: { [string]: any }, onClick: (() -> ())?): TextButton
	local fill = props.BackgroundColor3 or C.Primary
	props.BackgroundColor3 = fill
	props.AutoButtonColor = false
	props.BorderSizePixel = 0
	props.Font = props.Font or F.Title
	props.TextSize = (props.TextSize or 20) * UIConfig.TextScale
	props.TextColor3 = props.TextColor3 or C.Background
	local radius = props.Radius -- our option, not a TextButton property
	props.Radius = nil
	local b = UI.new("TextButton", props)
	UI.corner(radius).Parent = b
	-- highlight: glossy top-to-bottom shading + darker outline of the fill
	UI.new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 190)),
		Parent = b,
	})
	local h0, s0, v0 = fill:ToHSV()
	UI.stroke(Color3.fromHSV(h0, s0, v0 * 0.6), 3).Parent = b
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

-- Recolours a button made by UI.button (state swaps like Buy -> Owned); hover follows it.
function UI.setButtonColor(b: TextButton, color: Color3)
	b:SetAttribute("Fill", color)
	b.BackgroundColor3 = color
	local h, s, v = color:ToHSV()
	;(b:FindFirstChildOfClass("UIStroke") :: UIStroke).Color = Color3.fromHSV(h, s, v * 0.6)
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

function UI.formatNumber(n: number): string
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

return UI
