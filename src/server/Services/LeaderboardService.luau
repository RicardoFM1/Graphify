--!strict
-- TOP CATCHES board at spawn (TASKS A-01): top 5 players in this server by Stats.TotalCatches.
-- Writes names/counts onto the 5 planks already modelled on Map.Decoration.Spawn.Leaderboard_Board.
-- shortcut: session-only (players in this server), per A-01's MVP scope; move to an OrderedDataStore for a global board.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIConfig = require(ReplicatedStorage.Shared.Config.UIConfig)
local PlayerDataService = require(script.Parent.PlayerDataService)

local ROWS = 5
local REFRESH = 5 -- seconds
-- text area over the planks, relative to the board's pivot (measured in Studio against the model)
local OFFSET = CFrame.new(1.35, 7.63, 1.4) * CFrame.Angles(0, math.pi, 0)
local SIZE = Vector2.new(10.5, 9.55)

local LeaderboardService = {}
local rows: { { name: TextLabel, count: TextLabel } } = {}

local function label(props: { [string]: any }): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.FontFace = UIConfig.Fonts.Title
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextSize = 38
	l.TextTruncate = Enum.TextTruncate.AtEnd
	for k, v in props do
		(l :: any)[k] = v
	end
	local stroke = Instance.new("UIStroke")
	stroke.Color = UIConfig.Colors.Outline
	stroke.Thickness = 3
	stroke.Parent = l
	return l
end

local function build(board: Model)
	local surface = Instance.new("Part")
	surface.Name = "LeaderboardSurface"
	surface.Anchored, surface.CanCollide, surface.CanQuery, surface.CanTouch, surface.CastShadow = true, false, false, false, false
	surface.Transparency = 1
	surface.Size = Vector3.new(SIZE.X, SIZE.Y, 0.05)
	surface.CFrame = board:GetPivot() * OFFSET
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = surface
	for i = 1, ROWS do
		local row = Instance.new("Frame")
		row.BackgroundTransparency = 1
		row.Position = UDim2.fromScale(0, (i - 1) / ROWS)
		row.Size = UDim2.fromScale(1, 1 / ROWS)
		row.Parent = gui
		rows[i] = {
			name = label({ Position = UDim2.fromScale(0.04, 0), Size = UDim2.fromScale(0.7, 1), TextXAlignment = Enum.TextXAlignment.Left, Parent = row }),
			count = label({ Position = UDim2.fromScale(0.74, 0), Size = UDim2.fromScale(0.22, 1), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = UIConfig.Colors.Coin, Parent = row }),
		}
	end
	surface.Parent = board
end

local function refresh()
	local list = {}
	for _, p in Players:GetPlayers() do
		local profile = PlayerDataService.get(p)
		if profile then
			table.insert(list, { name = p.DisplayName, catches = profile.Data.Stats.TotalCatches })
		end
	end
	table.sort(list, function(a, b)
		if a.catches ~= b.catches then
			return a.catches > b.catches
		end
		return a.name < b.name
	end)
	for i, row in rows do
		local e = list[i]
		row.name.Text = if e then e.name else "---"
		row.count.Text = if e then tostring(e.catches) else ""
	end
end

function LeaderboardService.Start()
	local board = workspace:FindFirstChild("Map")
		and workspace.Map:FindFirstChild("Decoration")
		and workspace.Map.Decoration:FindFirstChild("Spawn")
		and workspace.Map.Decoration.Spawn:FindFirstChild("Leaderboard_Board")
	if not board or not board:IsA("Model") then
		warn("[Leaderboard] Leaderboard_Board not found; board disabled")
		return
	end
	build(board)
	task.spawn(function()
		while true do
			refresh()
			task.wait(REFRESH)
		end
	end)
end

return LeaderboardService
