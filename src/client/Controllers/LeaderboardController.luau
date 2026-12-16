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
	local r = UI.new("Frame", { LayoutOrder = rank, BackgroundColor3 = C.StoreCard, Size = UDim2.new(1, -6, 0, 56), Parent = list }, {
		UI.corner(14),
		UI.stroke(if e.IsYou then C.Coin else C.StoreEdge, if e.IsYou then 4 else 3),
		UI.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 215, 240)) }),
	})
	local badge = UI.new("Frame", { BackgroundColor3 = MEDAL[rank] or C.StoreRail, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 10, 0.5, 0), Size = UDim2.fromOffset(36, 36), Parent = r }, { UI.corner(999), UI.stroke(C.StoreEdge, 3) })
	UI.label({ Size = UDim2.fromScale(1, 1), Text = tostring(rank), Font = F.Title, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Center, Parent = badge })
	UI.label({ Position = UDim2.fromOffset(58, 0), Size = UDim2.new(1, -170, 1, 0), Text = e.Name .. (if e.IsYou then "  (you)" else ""), Font = F.Title, TextSize = 21, TextTruncate = Enum.TextTruncate.AtEnd, Parent = r })
	UI.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 0), Size = UDim2.fromOffset(100, 56), Text = tostring(e.Catches), Font = F.Title, TextSize = 26, TextColor3 = C.Coin, TextXAlignment = Enum.TextXAlignment.Right, Parent = r })
end

local function render(entries: { any }?)
	for _, c in list:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	UI.label({ LayoutOrder = 0, Size = UDim2.new(1, -6, 0, 30), Text = "Most vehicles caught", Font = F.Title, TextSize = 22, Parent = list })
	if not entries then
		UI.label({ Size = UDim2.new(1, 0, 0, 40), Text = "Couldn't load. Try again.", Font = F.Title, TextSize = 20, TextXAlignment = Enum.TextXAlignment.Center, Parent = list })
		return
	end
	for i, e in entries do
		row(i, e)
	end
end

function LeaderboardController.close()
	UI.popClose(panel)
end

function LeaderboardController.open()
	local ok, entries = pcall(function()
		return Remotes:WaitForChild("GetLeaderboard"):InvokeServer()
	end)
	render(if ok then entries else nil)
	UI.popOpen(panel, 90)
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
	UI.label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 10), Size = UDim2.new(1, 28, 0, 20), Text = "TOP", Font = F.Title, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Center, Parent = b })

	panel, list = UI.window({
		Name = "Leaderboard",
		Title = "Top Catches",
		Icon = UIConfig.Icons.Trophy,
		Size = Vector2.new(560, 520),
		Parent = root,
		Tabs = { { Name = "Server", Icon = UIConfig.Icons.Trophy } },
		OnTab = function() end,
		OnClose = LeaderboardController.close,
	})
	UI.setButtonColor(panel:FindFirstChild("ServerTab", true) :: TextButton, C.StoreCard)
	local layout = list:FindFirstChildOfClass("UIListLayout") :: UIListLayout
	layout.Padding = UDim.new(0, 10)
end

return LeaderboardController
