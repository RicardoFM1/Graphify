--!strict
-- Battle HUD (CLAUDE.md §16 "Batalha"): health bars, timer, Fire and Leave buttons, result panel.
-- Driving uses Roblox's own VehicleSeat controls (WASD / thumbstick / gamepad). Fire only asks the
-- server, which checks cooldown, aim and line of sight; health always comes from the server.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = ReplicatedStorage.Shared.Config
local RarityConfig = require(Config.RarityConfig)
local UIConfig = require(Config.UIConfig)
local UI = require(script.Parent.Parent.UI)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local C, F = UI.Colors, UI.Fonts
local HIDDEN_GUIS = { "HUD", "FishingUI", "InventoryUI", "ShopUI", "LeaderboardUI" } -- fishing/menus make no sense in the arena

local BattleController = {}
local root: Frame
local hud: Frame
local result: Frame
local bars: { [string]: { fill: Frame, text: TextLabel, max: number } } = {}
local timerLabel: TextLabel
local fireButton: TextButton
local cooldownShade: Frame
local cooldown = 1
local lastFire = -math.huge
local endsAt = 0
local active = false

local function rarityColor(id: string): Color3
	for _, r in RarityConfig.List do
		if r.Id == id then
			return r.Color
		end
	end
	return C.Stroke
end

local function bar(key: string, x: number, anchorX: number, color: Color3)
	local frame = UI.panel({ AnchorPoint = Vector2.new(anchorX, 0), Position = UDim2.new(0.5, x, 0, 12), Size = UDim2.fromOffset(300, 64), Parent = hud })
	local name = UI.label({ Name = "Name", Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -28, 0, 22), Font = F.Title, TextSize = 17, Parent = frame })
	local track = UI.new("Frame", { BackgroundColor3 = C.PanelDark, Position = UDim2.fromOffset(14, 34), Size = UDim2.new(1, -28, 0, 18), Parent = frame }, { UI.corner(9) })
	local fill = UI.new("Frame", { BackgroundColor3 = color, Size = UDim2.fromScale(1, 1), Parent = track }, { UI.corner(9) })
	local text = UI.label({ Size = UDim2.fromScale(1, 1), Text = "", Font = F.Bold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Center, Parent = track })
	bars[key] = { fill = fill, text = text, max = 1 }
	return name
end

local function setHealth(key: string, hp: number)
	local b = bars[key]
	local k = math.clamp(hp / b.max, 0, 1)
	UI.tween(b.fill, UIConfig.Tween.Fast, { Size = UDim2.fromScale(k, 1) })
	b.text.Text = `{UI.formatNumber(math.ceil(hp))} / {UI.formatNumber(b.max)}`
end

local function setOtherGuis(enabled: boolean)
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui")
	for _, n in HIDDEN_GUIS do
		local g = gui:FindFirstChild(n)
		if g and g:IsA("ScreenGui") then
			g.Enabled = enabled
		end
	end
end

local function fire()
	if not active or os.clock() - lastFire < cooldown then
		return
	end
	lastFire = os.clock()
	Remotes.BattleFire:FireServer()
end

local function onStarted(p: any)
	active = true
	cooldown = p.You.Cooldown
	lastFire = -math.huge
	endsAt = os.clock() + p.TimeLimit
	local youName = hud:FindFirstChild("YouName", true) :: TextLabel
	local enemyName = hud:FindFirstChild("EnemyName", true) :: TextLabel
	youName.Text = p.You.Name
	youName.TextColor3 = rarityColor(p.You.Rarity)
	enemyName.Text = "Enemy " .. p.Enemy.Name
	enemyName.TextColor3 = rarityColor(p.Enemy.Rarity)
	bars.You.max, bars.Enemy.max = p.You.MaxHealth, p.Enemy.MaxHealth
	setHealth("You", p.You.MaxHealth)
	setHealth("Enemy", p.Enemy.MaxHealth)
	result.Visible = false
	hud.Visible = true
	setOtherGuis(false)
	ContextActionService:BindAction("BattleFire", function(_, state)
		if state == Enum.UserInputState.Begin then
			fire()
		end
		return Enum.ContextActionResult.Sink
	end, false, Enum.KeyCode.F, Enum.KeyCode.Space, Enum.KeyCode.ButtonR2)
end

local function onEnded(p: any)
	active = false
	ContextActionService:UnbindAction("BattleFire")
	hud.Visible = false
	local win = p.Result == "Victory"
	;(result:FindFirstChild("Title") :: TextLabel).Text = if win then "VICTORY!" else "DEFEAT"
	;(result:FindFirstChild("Title") :: TextLabel).TextColor3 = if win then C.Primary else C.Danger
	;(result:FindFirstChild("Reason") :: TextLabel).Text = p.Reason
	;(result:FindFirstChild("Reward") :: TextLabel).Text = if p.Reward > 0 then `+{UI.formatNumber(p.Reward)} coins` else ""
	result.Visible = true
	local scale = result:FindFirstChildOfClass("UIScale") :: UIScale
	local fit = UI.fit(result)
	scale.Scale = 0.6 * fit
	UI.tween(scale, UIConfig.Tween.Normal, { Scale = fit }, Enum.EasingStyle.Back)
end

function BattleController.Init()
	local _, r = UI.screen("BattleUI", 6)
	root = r
	hud = UI.new("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false, Parent = root })
	bar("You", -60, 1, C.Success).Name = "YouName"
	bar("Enemy", 60, 0, C.Danger).Name = "EnemyName"
	local timerBox = UI.panel({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 16), Size = UDim2.fromOffset(100, 56), Parent = hud })
	timerLabel = UI.label({ Size = UDim2.fromScale(1, 1), Text = "", Font = F.Title, TextSize = 24, TextXAlignment = Enum.TextXAlignment.Center, Parent = timerBox })

	-- on touch screens the jump button owns the bottom-right corner, so FIRE sits higher up
	local touch = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
	fireButton = UI.button({
		AnchorPoint = Vector2.new(1, if touch then 0.5 else 1),
		Position = if touch then UDim2.new(1, -40, 0.5, 0) else UDim2.new(1, -40, 1, -50),
		Size = UDim2.fromOffset(130, 130),
		Radius = 999,
		BackgroundColor3 = C.Danger,
		TextColor3 = C.Text,
		Text = "FIRE",
		TextSize = 28,
		Parent = hud,
	}, fire)
	cooldownShade = UI.new("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), ZIndex = 2, Parent = fireButton }, { UI.corner(999) })
	UI.label({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -30, 1, -186), Size = UDim2.fromOffset(150, 20), Text = "F / Space / R2", TextSize = 12, TextColor3 = C.Muted, TextXAlignment = Enum.TextXAlignment.Center, Visible = not touch, Parent = hud })
	UI.button({
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -20, 0, 20),
		Size = UDim2.fromOffset(110, 44),
		BackgroundColor3 = C.Stroke,
		TextColor3 = C.Text,
		Text = "Leave",
		TextSize = 17,
		Parent = hud,
	}, function()
		Remotes.BattleLeave:FireServer()
	end)

	result = UI.panel({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(380, 240), Visible = false, Parent = root })
	UI.new("UIScale", { Parent = result })
	UI.label({ Name = "Title", Position = UDim2.fromOffset(0, 22), Size = UDim2.new(1, 0, 0, 48), Font = F.Title, TextSize = 40, TextXAlignment = Enum.TextXAlignment.Center, Parent = result })
	UI.label({ Name = "Reason", Position = UDim2.fromOffset(20, 78), Size = UDim2.new(1, -40, 0, 22), TextSize = 15, TextColor3 = C.Muted, TextXAlignment = Enum.TextXAlignment.Center, Parent = result })
	UI.label({ Name = "Reward", Position = UDim2.fromOffset(0, 108), Size = UDim2.new(1, 0, 0, 34), Font = F.Title, TextSize = 26, TextColor3 = C.Coin, TextXAlignment = Enum.TextXAlignment.Center, Parent = result })
	UI.button({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -20), Size = UDim2.fromOffset(160, 48), BackgroundColor3 = C.Success, Text = "OK", Parent = result }, function()
		result.Visible = false
		setOtherGuis(true)
	end)
end

function BattleController.Start()
	Remotes:WaitForChild("BattleState").OnClientEvent:Connect(function(p: any)
		if p.State == "Started" then
			onStarted(p)
		elseif p.State == "Health" then
			setHealth("You", p.You)
			setHealth("Enemy", p.Enemy)
		elseif p.State == "Ended" then
			onEnded(p)
		end
	end)
	RunService.RenderStepped:Connect(function()
		if not active then
			return
		end
		local left = math.max(0, endsAt - os.clock())
		timerLabel.Text = string.format("%d:%02d", left // 60, left % 60)
		local cd = math.clamp(1 - (os.clock() - lastFire) / cooldown, 0, 1)
		cooldownShade.Size = UDim2.fromScale(1, cd)
	end)
end

return BattleController
