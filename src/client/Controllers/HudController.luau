--!strict
-- HUD: cash, current fishing spot, equipped rod card with the bait picker, and toasts.
-- Other controllers use HudController.toast() and HudController.spot().

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = ReplicatedStorage.Shared.Config
local RodConfig = require(Config.RodConfig)
local BaitConfig = require(Config.BaitConfig)
local FishingConfig = require(Config.FishingConfig)
local UIConfig = require(Config.UIConfig)
local UI = require(script.Parent.Parent.UI)
local State = require(script.Parent.Parent.State)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local C, F = UI.Colors, UI.Fonts

local HudController = {}
local root: Frame
local toastStack: Frame
local currentSpot: BasePart? = nil
local player = Players.LocalPlayer

-- Toasts ---------------------------------------------------------------------

local KIND_COLOR = { Error = C.Danger, Success = C.Success, Info = C.Secondary }

function HudController.toast(text: string, kind: string?)
	local color = KIND_COLOR[kind or "Info"] or C.Secondary
	local t = UI.panel({
		Size = UDim2.fromOffset(0, 40),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = C.PanelDark,
		Parent = toastStack,
	}, {
		UI.new("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }),
		UI.label({ Size = UDim2.fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X, Text = text, Font = F.Bold, TextSize = 17 }),
	})
	local stroke = t:FindFirstChildOfClass("UIStroke") :: UIStroke
	stroke.Color = color
	local scale = UI.new("UIScale", { Scale = 0.7, Parent = t })
	UI.tween(scale, UIConfig.Tween.Normal, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(2.6, function()
		UI.tween(scale, UIConfig.Tween.Fast, { Scale = 0.01 })
		task.wait(UIConfig.Tween.Fast)
		t:Destroy()
	end)
end

function HudController.spot(): BasePart?
	return currentSpot
end

-- Builders ---------------------------------------------------------------------

local function pill(props: { [string]: any }): Frame
	props.BackgroundColor3 = C.PanelDark
	local p = UI.panel(props);
	(p:FindFirstChildOfClass("UICorner") :: UICorner).CornerRadius = UDim.new(0, 999)
	return p
end

local function buildCash(): TextLabel
	local p = pill({ Name = "Cash", Position = UDim2.fromOffset(24, 22), Size = UDim2.fromOffset(230, 52), Parent = root })
	UI.coin({ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0), Size = UDim2.fromOffset(42, 42), Parent = p })
	return UI.label({
		Name = "Amount",
		Position = UDim2.fromOffset(54, 0),
		Size = UDim2.new(1, -66, 1, 0),
		Font = F.Title,
		TextSize = 28,
		Text = "…",
		Parent = p,
	})
end

local function buildLocation(): TextLabel
	local p = pill({
		Name = "Location",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -24, 0, 22),
		Size = UDim2.fromOffset(0, 44),
		AutomaticSize = Enum.AutomaticSize.X,
		Parent = root,
	})
	UI.new("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18), Parent = p })
	return UI.label({ Size = UDim2.fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X, Font = F.Bold, TextSize = 16, Parent = p })
end

-- Rod card + bait chip + bait picker -----------------------------------------------

local rodName: TextLabel
local baitDot: Frame
local baitText: TextLabel
local picker: Frame

local function baitLine(b: BaitConfig.BaitDef): string
	return string.format("+%d%% luck · bites x%.2g", math.floor(b.Luck * 100 + 0.5), b.BiteSpeed)
end

local function refreshPicker()
	for _, c in picker:GetChildren() do
		if c:IsA("GuiButton") then
			c:Destroy()
		end
	end
	local s = State.get()
	if not s then
		return
	end
	local function row(order: number, title: string, sub: string, color: Color3, id: string)
		local selected = s.EquippedBait == id
		local b = UI.button({
			LayoutOrder = order,
			Size = UDim2.new(1, 0, 0, 48),
			BackgroundColor3 = if selected then C.Stroke else C.PanelDark,
			Text = "",
			Parent = picker,
		}, function()
			Remotes.EquipBait:FireServer(id)
			picker.Visible = false
		end)
		UI.new("Frame", { BackgroundColor3 = color, Position = UDim2.fromOffset(12, 14), Size = UDim2.fromOffset(20, 20), Parent = b }, { UI.corner(999) })
		UI.label({ Position = UDim2.fromOffset(42, 5), Size = UDim2.new(1, -50, 0, 20), Text = title, Font = F.Bold, TextSize = 16, RichText = true, Parent = b })
		UI.label({ Position = UDim2.fromOffset(42, 25), Size = UDim2.new(1, -50, 0, 16), Text = sub, TextSize = 13, TextColor3 = C.Muted, Parent = b })
	end
	row(0, "No bait", "No bonus", C.Stroke, "")
	for _, b in BaitConfig.List do
		local n = s.Baits[b.Id] or 0
		if n > 0 then
			row(b.Order, `{b.Name}  <font color="#9AA4B2">x{n}</font>`, baitLine(b), b.Color, b.Id)
		end
	end
end

local rodButton: TextButton
local rodState: TextLabel

-- The Roblox backpack is disabled, so the rod button (or key 1 / gamepad Y) equips / holsters the rod.
-- The server only lets you cast with the rod in hand (FishingService.equippedRod).
local function toggleRod()
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local backpack = player:FindFirstChildOfClass("Backpack")
	local held = player.Character and player.Character:FindFirstChildOfClass("Tool")
	if hum and held then
		hum:UnequipTools()
	elseif hum and backpack then
		local t = backpack:FindFirstChildOfClass("Tool")
		if t then
			hum:EquipTool(t)
		end
	end
end

local function refreshRodState()
	local held = player.Character ~= nil and player.Character:FindFirstChildOfClass("Tool") ~= nil
	UI.setButtonColor(rodButton, if held then C.Success else C.Stroke)
	local key = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then "Tap" else "Press 1"
	rodState.Text = if held then `In hand · {key} to put away` else `Put away · {key} to equip`
end

local function buildRodCard()
	local card = UI.panel({
		Name = "RodCard",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -22),
		Size = UDim2.fromOffset(480, 78),
		BackgroundColor3 = C.PanelDark,
		Parent = root,
	})
	rodButton = UI.button({
		Name = "RodButton",
		Position = UDim2.fromOffset(12, 11),
		Size = UDim2.fromOffset(56, 56),
		BackgroundColor3 = C.Success,
		Text = "",
		Parent = card,
	}, toggleRod)
	UI.new("ImageLabel", { BackgroundTransparency = 1, Image = UIConfig.Icons.Rod, ScaleType = Enum.ScaleType.Fit, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.86, 0.86), Parent = rodButton })
	-- the name wraps to two lines so long rod names stay clear of the bait chip on the right
	rodName = UI.label({ Position = UDim2.fromOffset(82, 4), Size = UDim2.fromOffset(212, 50), Font = F.Title, TextSize = 19, TextWrapped = true, Parent = card })
	rodState = UI.label({ Position = UDim2.fromOffset(82, 54), Size = UDim2.fromOffset(212, 16), TextSize = 12, TextColor3 = C.Muted, TextTruncate = Enum.TextTruncate.AtEnd, Parent = card })

	local chip = UI.button({
		Name = "BaitChip",
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(160, 52),
		BackgroundColor3 = C.Secondary,
		Text = "",
		Parent = card,
	}, function()
		picker.Visible = not picker.Visible
		if picker.Visible then
			refreshPicker()
		end
	end)
	baitDot = UI.new("Frame", { Position = UDim2.fromOffset(12, 18), Size = UDim2.fromOffset(18, 18), Parent = chip }, { UI.corner(999), UI.stroke(Color3.new(1, 1, 1), 2) })
	baitText = UI.label({ Position = UDim2.fromOffset(38, 0), Size = UDim2.new(1, -44, 1, 0), Font = F.Bold, TextSize = 15, TextColor3 = C.Background, RichText = true, TextTruncate = Enum.TextTruncate.AtEnd, Parent = chip })

	picker = UI.panel({
		Name = "BaitPicker",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, 0, 0, -10),
		Size = UDim2.fromOffset(300, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Visible = false,
		Parent = card,
	}, { UI.padding(8), UI.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })
end

local function render(s: any)
	local rod = RodConfig.ById[s.EquippedRod]
	if rod then
		rodName.Text = rod.Name
	end
	local bait = BaitConfig.ById[s.EquippedBait]
	if bait then
		baitDot.BackgroundColor3 = bait.Color
		baitText.Text = `{bait.Name} x{s.Baits[bait.Id] or 0}`
	else
		baitDot.BackgroundColor3 = C.Stroke
		baitText.Text = "No bait"
	end
	if picker.Visible then
		refreshPicker()
	end
end

-- Lifecycle ---------------------------------------------------------------------

local cashLabel: TextLabel
local locationLabel: TextLabel

function HudController.Init()
	local _, r = UI.screen("HUD", 1)
	root = r
	toastStack = UI.new("Frame", {
		Name = "Toasts",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 86),
		Size = UDim2.fromOffset(600, 200),
		Parent = root,
	}, { UI.new("UIListLayout", { Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center }) })
	cashLabel = buildCash()
	locationLabel = buildLocation()
	buildRodCard()
end

function HudController.Start()
	local shownCash: number? = nil
	State.changed:Connect(function(s)
		if shownCash and s.Cash ~= shownCash then
			-- count up/down so earnings are felt
			local from, to = shownCash, s.Cash
			task.spawn(function()
				local t0 = os.clock()
				while os.clock() - t0 < 0.5 do
					local k = (os.clock() - t0) / 0.5
					cashLabel.Text = UI.formatNumber(from + (to - from) * k)
					task.wait()
				end
				cashLabel.Text = UI.formatNumber(to)
			end)
		else
			cashLabel.Text = UI.formatNumber(s.Cash)
		end
		shownCash = s.Cash
		render(s)
	end)
	if State.get() then
		cashLabel.Text = UI.formatNumber(State.get().Cash)
		render(State.get())
	end

	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and (input.KeyCode == Enum.KeyCode.One or input.KeyCode == Enum.KeyCode.ButtonY) then
			toggleRod()
		end
	end)

	Remotes:WaitForChild("Notify").OnClientEvent:Connect(function(text: string, kind: string)
		HudController.toast(text, kind)
	end)

	-- nearest fishing spot (tags replicate, and only streamed-in spots matter)
	task.spawn(function()
		while true do
			local char = player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
			local best: BasePart? = nil
			if hrp then
				local bestD = FishingConfig.SpotRadius
				for _, spot in CollectionService:GetTagged("FishingSpot") do
					if spot:IsA("BasePart") then
						local d = (Vector3.new(hrp.Position.X, spot.Position.Y, hrp.Position.Z) - spot.Position).Magnitude
						if d <= bestD then
							best, bestD = spot, d
						end
					end
				end
			end
			currentSpot = best
			refreshRodState()
			locationLabel.Text = if best then `📍 {best:GetAttribute("DisplayName")}` else ""
			locationLabel.Parent.Visible = best ~= nil
			task.wait(0.3)
		end
	end)
end

return HudController
