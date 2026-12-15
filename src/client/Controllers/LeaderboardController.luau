--!strict
-- Leaderboard panel (TASKS A-01): HUD trophy button under Inventory/Bestiary opens a list of the
-- top catchers in this server, fetched from GetLeaderboard each time it opens.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIConfig = require(ReplicatedStorage.Shared.Config.UIConfig)
local UI = require(script.Parent.Parent.UI)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local C, F = UI.Colors, UI.Fonts
local MEDAL = { C.Coin, Color3.fromHex("#C9D1DB"), Color3.fromHex("#D98A4E") } -- gold, silver, bronze

local LeaderboardController = {}
local panel: Frame
local list: ScrollingFrame

local function row(rank: number, e: any)
	local r = UI.new("Frame", { LayoutOrder = rank, BackgroundColor3 = if e.IsYou then C.Stroke else C.PanelDark, Size = UDim2.new(1, -6, 0, 52), Parent = list }, { UI.corner(12) })
	local badge = UI.new("Frame", { BackgroundColor3 = MEDAL[rank] or C.Panel, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(36, 36), Parent = r }, { UI.corner(999) })
	UI.label({ Size = UDim2.fromScale(1, 1), Text = tostring(rank), Font = F.Title, TextSize = 18, TextColor3 = if MEDAL[rank] then C.Background else C.Text, TextXAlignment = Enum.TextXAlignment.Center, Parent = badge })
	UI.label({ Position = UDim2.fromOffset(58, 0), Size = UDim2.new(1, -170, 1, 0), Text = e.Name .. (if e.IsYou then "  (you)" else ""), Font = F.Title, TextSize = 19, TextTruncate = Enum.TextTruncate.AtEnd, Parent = r })
	UI.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 0), Size = UDim2.fromOffset(100, 52), Text = tostring(e.Catches), Font = F.Title, TextSize = 22, TextColor3 = C.Coin, TextXAlignment = Enum.TextXAlignment.Right, Parent = r })
end

local function render(entries: { any }?)
	for _, c in list:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	if not entries then
		UI.label({ Size = UDim2.new(1, 0, 0, 40), Text = "Couldn't load. Try again.", TextColor3 = C.Muted, TextXAlignment = Enum.TextXAlignment.Center, Parent = list })
		return
	end
	for i, e in entries do
		row(i, e)
	end
end

function LeaderboardController.close()
	if panel.Visible then
		local scale = panel:FindFirstChild("Pop") :: UIScale
		UI.tween(scale, UIConfig.Tween.Fast, { Scale = 0.01 })
		task.delay(UIConfig.Tween.Fast, function()
			panel.Visible = false
		end)
	end
end

function LeaderboardController.open()
	local ok, entries = pcall(function()
		return Remotes:WaitForChild("GetLeaderboard"):InvokeServer()
	end)
	render(if ok then entries else nil)
	panel.Visible = true
	local scale = panel:FindFirstChild("Pop") :: UIScale
	local fit = UI.fit(panel)
	scale.Scale = 0.6 * fit
	UI.tween(scale, UIConfig.Tween.Normal, { Scale = fit }, Enum.EasingStyle.Back)
end

function LeaderboardController.Init()
	local _, root = UI.screen("LeaderboardUI", 7)

	-- HUD button, third in the left column (Inventory, Bestiary, Leaderboard)
	local b = UI.button({
		Name = "LeaderboardButton",
		Position = UDim2.fromOffset(24, 90 + 2 * 92),
		Size = UDim2.fromOffset(76, 76),
		BackgroundColor3 = C.Primary,
		Text = "",
		Parent = root,
	}, function()
		if panel.Visible then
			LeaderboardController.close()
		else
			LeaderboardController.open()
		end
	end)
	UI.new("ImageLabel", { BackgroundTransparency = 1, Image = UIConfig.Icons.Trophy, ScaleType = Enum.ScaleType.Fit, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.82, 0.82), Parent = b })
	UI.label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 8), Size = UDim2.new(1, 12, 0, 18), Text = "TOP", Font = F.Title, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Center, Parent = b })

	panel = UI.panel({
		Name = "Leaderboard",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(480, 540),
		Visible = false,
		Parent = root,
	})
	UI.new("UIScale", { Name = "Pop", Parent = panel })
	local header = UI.new("Frame", { BackgroundColor3 = C.Primary, Size = UDim2.new(1, 0, 0, 64), Parent = panel }, { UI.corner() })
	UI.new("Frame", { BackgroundColor3 = C.Primary, BorderSizePixel = 0, Position = UDim2.new(0, 0, 1, -14), Size = UDim2.new(1, 0, 0, 14), Parent = header }) -- squares the header's bottom corners
	UI.new("ImageLabel", { BackgroundTransparency = 1, Image = UIConfig.Icons.Trophy, ScaleType = Enum.ScaleType.Fit, Position = UDim2.fromOffset(14, 8), Size = UDim2.fromOffset(48, 48), Parent = header })
	UI.label({ Position = UDim2.fromOffset(70, 0), Size = UDim2.new(1, -140, 1, 0), Text = "Top Catches", Font = F.Title, TextSize = 30, TextColor3 = C.Background, Parent = header })
	UI.button({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(44, 44),
		Radius = 999,
		BackgroundColor3 = C.Danger,
		Text = "X",
		TextSize = 22,
		Parent = header,
	}, LeaderboardController.close)
	UI.label({ Position = UDim2.fromOffset(24, 70), Size = UDim2.new(1, -48, 0, 22), Text = "Vehicles caught · players in this server", TextSize = 14, TextColor3 = C.Muted, Parent = panel })

	list = UI.new("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(18, 100),
		Size = UDim2.new(1, -30, 1, -114),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = C.Stroke,
		Parent = panel,
	}, { UI.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
end

return LeaderboardController
