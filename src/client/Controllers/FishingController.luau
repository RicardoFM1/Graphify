--!strict
-- Client side of fishing: asks the server to cast / hook, plays the reel minigame and draws
-- the bobber, line and splashes. Everything that matters is decided by FishingService.
--
-- Input: click/tap with the rod (Tool.Activated) or the big action button; hold the button,
-- the mouse or gamepad R2 to reel. Works with mouse, touch and gamepad.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Config = ReplicatedStorage.Shared.Config
local FishingConfig = require(Config.FishingConfig)
local UIConfig = require(Config.UIConfig)
local UI = require(script.Parent.Parent.UI)
local HudController = require(script.Parent.HudController)
local CatchRevealController = require(script.Parent.CatchRevealController)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local player = Players.LocalPlayer
local C, F = UI.Colors, UI.Fonts

local FishingController = {}

local state = "Idle"
local rodTool: Tool? = nil
local holding = { button = false, mouse = false, pad = false }

-- World FX -------------------------------------------------------------------------

local fx: Folder? = nil -- everything visual for the current cast; destroyed on cleanup
local bobber: Model? = nil
local bobberAt: Vector3 = Vector3.zero -- resting point on the oil
local beam: Beam? = nil
local bobberMode = "none" -- "air" | "float" | "bite" | "reel"
local castT0 = 0
local castFrom = Vector3.zero
local reelProgress = 0

local function part(props: { [string]: any }): Part
	props.Anchored = true
	props.CanCollide = false
	props.CanQuery = false
	props.CanTouch = false
	props.CastShadow = false
	props.Material = props.Material or Enum.Material.SmoothPlastic
	return UI.new("Part", props)
end

local function makeBobber(parent: Instance): Model
	local m = UI.new("Model", { Name = "Bobber", Parent = parent })
	local top = part({ Name = "Top", Shape = Enum.PartType.Ball, Size = Vector3.new(0.8, 0.8, 0.8), Color = C.Danger, Parent = m })
	part({ Name = "Band", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.18, 0.86, 0.86), Color = Color3.new(1, 1, 1), CFrame = CFrame.Angles(0, 0, math.rad(90)), Parent = m })
	part({ Name = "Stick", Size = Vector3.new(0.08, 0.5, 0.08), Color = C.Background, CFrame = CFrame.new(0, 0.55, 0), Parent = m })
	m.PrimaryPart = top
	UI.new("Attachment", { Name = "LineEnd", Position = Vector3.new(0, 0.75, 0), Parent = top })
	return m
end

local function splash(at: Vector3, big: boolean)
	if not fx then
		return
	end
	local ring = part({ Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.05, 1, 1), Color = Color3.new(1, 1, 1), Transparency = 0.2, CFrame = CFrame.new(at + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, 0, math.rad(90)), Parent = fx })
	local r = if big then 7 else 4
	UI.tween(ring, 0.7, { Size = Vector3.new(0.05, r, r), Transparency = 1 })
	task.delay(0.75, function()
		ring:Destroy()
	end)
	local holder = part({ Transparency = 1, Size = Vector3.one, CFrame = CFrame.new(at), Parent = fx })
	local drops = UI.new("ParticleEmitter", {
		Color = ColorSequence.new(Color3.fromRGB(40, 34, 48), Color3.fromRGB(90, 80, 100)),
		Size = NumberSequence.new(0.35, 0.05),
		Speed = NumberRange.new(6, if big then 14 else 9),
		SpreadAngle = Vector2.new(35, 35),
		EmissionDirection = Enum.NormalId.Top,
		Acceleration = Vector3.new(0, -35, 0),
		Lifetime = NumberRange.new(0.4, 0.8),
		Rate = 0,
		Parent = holder,
	})
	drops:Emit(if big then 28 else 12)
	task.delay(1, function()
		holder:Destroy()
	end)
end

local function cleanupFx()
	bobberMode = "none"
	if fx then
		fx:Destroy()
	end
	fx, bobber, beam = nil, nil, nil
end

local function startFx(landing: Vector3)
	cleanupFx()
	local tip = rodTool and rodTool:FindFirstChild("Handle") and (rodTool :: any).Handle:FindFirstChild("RodTip") :: Attachment?
	fx = UI.new("Folder", { Name = "FishingFX", Parent = workspace })
	bobber = makeBobber(fx :: Folder)
	bobberAt = landing
	castFrom = if tip then tip.WorldPosition else landing + Vector3.new(0, 5, 0)
	castT0 = os.clock()
	bobberMode = "air"
	if tip then
		beam = UI.new("Beam", {
			Attachment0 = tip,
			Attachment1 = ((bobber :: Model).PrimaryPart :: BasePart).LineEnd,
			Width0 = 0.05,
			Width1 = 0.05,
			Color = ColorSequence.new(Color3.fromRGB(245, 245, 240)),
			LightEmission = 0.2,
			FaceCamera = true,
			Segments = 12,
			Parent = fx,
		})
	end
end

-- per-frame bobber motion
RunService.RenderStepped:Connect(function()
	if not bobber or not bobber.PrimaryPart then
		return
	end
	local now = os.clock()
	local pos: Vector3
	if bobberMode == "air" then
		local k = math.clamp((now - castT0) / FishingConfig.CastTime, 0, 1)
		pos = castFrom:Lerp(bobberAt, k) + Vector3.new(0, math.sin(k * math.pi) * 4, 0)
		if k >= 1 then
			bobberMode = "float"
			splash(bobberAt, false)
		end
		if beam then
			beam.CurveSize0 = 0
		end
	elseif bobberMode == "float" then
		pos = bobberAt + Vector3.new(0, math.sin(now * 2.2) * 0.08, 0)
		if beam then
			beam.CurveSize0 = -1.2 -- slack line sags
		end
	elseif bobberMode == "bite" then
		pos = bobberAt + Vector3.new(math.sin(now * 40) * 0.08, -0.45 + math.sin(now * 9) * 0.15, 0)
		if beam then
			beam.CurveSize0 = 0
		end
	else -- reel: shakes and is dragged toward the rod as progress rises
		local tip = beam and beam.Attachment0
		local toward = if tip then (tip.WorldPosition - bobberAt) * Vector3.new(1, 0, 1) else Vector3.zero
		pos = bobberAt + toward * (reelProgress * 0.55) + Vector3.new(math.sin(now * 30) * 0.12, -0.3 + math.sin(now * 13) * 0.1, math.cos(now * 27) * 0.12)
	end
	bobber:PivotTo(CFrame.new(pos))
end)

-- HUD widgets ---------------------------------------------------------------------

local root: Frame
local actionBtn: TextButton
local actionPulse: UIScale
local cancelBtn: TextButton
local statusPanel: Frame
local statusText: TextLabel
local game_: Frame -- minigame panel
local mg = {} :: { [string]: any }

local ACTION_TEXT = { Idle = "CAST", Casting = "...", Waiting = "WAIT", Bite = "HOOK!", Reeling = "REEL" }

local function setStatus(text: string?)
	statusPanel.Visible = text ~= nil
	statusText.Text = text or ""
end

local function refreshButtons()
	local hasRod = rodTool ~= nil and rodTool.Parent == player.Character
	actionBtn.Visible = hasRod and ACTION_TEXT[state] ~= nil
	actionBtn.Text = ACTION_TEXT[state] or ""
	local usable = state == "Idle" or state == "Bite" or state == "Reeling"
	actionBtn.Active = usable
	UI.setButtonColor(actionBtn, if state == "Bite" then C.Danger elseif usable then C.Primary else C.Stroke)
	cancelBtn.Visible = hasRod and (state == "Casting" or state == "Waiting" or state == "Bite" or state == "Reeling")
	if not hasRod and state == "Idle" then
		setStatus(nil)
	end
end

local function buildHud()
	local _, r = UI.screen("FishingUI", 5)
	root = r

	actionBtn = UI.button({
		Name = "Action",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -36, 1, -86),
		Size = UDim2.fromOffset(132, 132),
		Radius = 999,
		Text = "CAST",
		TextSize = 34,
		Visible = false,
		Parent = root,
	})
	UI.stroke(C.PrimaryDark, 5).Parent = actionBtn
	actionPulse = actionBtn:FindFirstChildOfClass("UIScale") :: UIScale -- UI.button's press scale, reused for the bite pulse
	actionBtn.MouseButton1Down:Connect(function()
		holding.button = true
	end)
	actionBtn.MouseButton1Up:Connect(function()
		holding.button = false
	end)
	actionBtn.MouseLeave:Connect(function()
		holding.button = false
	end)
	actionBtn.Activated:Connect(function()
		FishingController.action()
	end)

	cancelBtn = UI.button({
		Name = "Cancel",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(1, -102, 1, -74),
		Size = UDim2.fromOffset(110, 36),
		BackgroundColor3 = C.PanelDark,
		TextColor3 = C.Text,
		Font = F.Bold,
		TextSize = 15,
		Text = "Cancel",
		Visible = false,
		Parent = root,
	}, function()
		Remotes.FishingCancel:FireServer()
	end)
	UI.stroke(C.Stroke, 2).Parent = cancelBtn

	statusPanel = UI.panel({
		Name = "Status",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 96),
		Size = UDim2.fromOffset(0, 48),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = C.PanelDark,
		Visible = false,
		Parent = root,
	}, { UI.new("UIPadding", { PaddingLeft = UDim.new(0, 22), PaddingRight = UDim.new(0, 22) }) })
	statusText = UI.label({ Size = UDim2.fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X, Font = F.Title, TextSize = 22, Parent = statusPanel })

	-- reel minigame panel (references/ui_concept/01_Main.png)
	game_ = UI.panel({
		Name = "Minigame",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 92),
		Size = UDim2.fromOffset(520, 232),
		Visible = false,
		Parent = root,
	})
	local badge = UI.new("Frame", { BackgroundColor3 = C.Primary, Position = UDim2.fromOffset(22, 20), Size = UDim2.fromOffset(116, 36), Parent = game_ }, { UI.corner(999) })
	UI.label({ Size = UDim2.fromScale(1, 1), Text = "HOOKED!", Font = F.Title, TextSize = 20, TextColor3 = C.Background, TextXAlignment = Enum.TextXAlignment.Center, Parent = badge })
	mg.flavour = UI.label({ Position = UDim2.fromOffset(152, 20), Size = UDim2.fromOffset(260, 36), TextSize = 15, TextColor3 = C.Muted, Parent = game_ })
	mg.timer = UI.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -22, 0, 20), Size = UDim2.fromOffset(80, 36), Font = F.Title, TextSize = 22, TextXAlignment = Enum.TextXAlignment.Right, Parent = game_ })

	UI.label({ Position = UDim2.fromOffset(22, 70), Size = UDim2.fromOffset(200, 16), Text = "TENSION", Font = F.Bold, TextSize = 12, TextColor3 = C.Muted, Parent = game_ })
	mg.zoneState = UI.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -22, 0, 70), Size = UDim2.fromOffset(200, 16), Font = F.Bold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Right, Parent = game_ })
	local track = UI.new("Frame", { BackgroundColor3 = C.PanelDark, Position = UDim2.fromOffset(22, 92), Size = UDim2.new(1, -44, 0, 40), ClipsDescendants = true, Parent = game_ }, { UI.corner(12), UI.stroke(C.Stroke, 2) })
	for _, side in { 0, 1 } do -- danger edges
		UI.new("Frame", { BackgroundColor3 = C.Danger, BackgroundTransparency = 0.6, AnchorPoint = Vector2.new(side, 0), Position = UDim2.fromScale(side, 0), Size = UDim2.fromScale(0.12, 1), BorderSizePixel = 0, Parent = track })
	end
	mg.zone = UI.new("Frame", { BackgroundColor3 = C.Secondary, BackgroundTransparency = 0.6, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.22, 0, 1, -6), Parent = track }, { UI.corner(8), UI.stroke(C.Secondary, 2) })
	mg.marker = UI.new("Frame", { BackgroundColor3 = C.Primary, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 8, 1, 4), Parent = track }, { UI.corner(4) })

	UI.label({ Position = UDim2.fromOffset(22, 144), Size = UDim2.fromOffset(200, 16), Text = "REEL", Font = F.Bold, TextSize = 12, TextColor3 = C.Muted, Parent = game_ })
	mg.pct = UI.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -22, 0, 144), Size = UDim2.fromOffset(80, 16), Font = F.Bold, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right, Parent = game_ })
	local reelTrack = UI.new("Frame", { BackgroundColor3 = C.PanelDark, Position = UDim2.fromOffset(22, 164), Size = UDim2.new(1, -44, 0, 14), Parent = game_ }, { UI.corner(999) })
	mg.reel = UI.new("Frame", { BackgroundColor3 = C.Success, Size = UDim2.fromScale(0.3, 1), Parent = reelTrack }, { UI.corner(999) })
	UI.label({ Position = UDim2.fromOffset(22, 192), Size = UDim2.new(1, -44, 0, 22), RichText = true, Text = "<b>Hold</b> click, <b>REEL</b> or R2 to push the zone right — keep the marker inside it", TextSize = 14, TextColor3 = C.Muted, Parent = game_ })
end

-- Reel minigame (client simulation; the server checks its timing) -----------------------

local mgConn: RBXScriptConnection? = nil

local function stopMinigame()
	if mgConn then
		mgConn:Disconnect()
		mgConn = nil
	end
	game_.Visible = false
end

local function startMinigame(p: any)
	stopMinigame()
	setStatus(nil)
	game_.Visible = true
	mg.flavour.Text = if p.Heavy then "Something heavy is pulling..." else "Something is biting!"
	local rng = Random.new(p.Seed)
	local w = p.ZoneWidth
	mg.zone.Size = UDim2.new(w, 0, 1, -6)
	local zone, vel = 0.5, 0.0
	local fish, target, retarget = 0.5, 0.5, 0.0
	local progress = p.Start
	local t0 = os.clock()
	local sent = false
	local pop = UI.new("UIScale", { Scale = 0.6, Parent = game_ })
	UI.tween(pop, UIConfig.Tween.Normal, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(UIConfig.Tween.Normal + 0.05, function()
		pop:Destroy()
	end)

	local function finish(ok: boolean)
		if not sent then
			sent = true
			Remotes.FishingReelResult:FireServer(ok)
		end
	end

	mgConn = RunService.RenderStepped:Connect(function(dt)
		dt = math.min(dt, 0.1)
		local hold = holding.button or holding.mouse or holding.pad
		vel += (if hold then FishingConfig.ZoneRise else -FishingConfig.ZoneGravity) * dt
		zone += vel * dt
		local lo, hi = w / 2, 1 - w / 2
		if zone < lo then
			zone, vel = lo, 0
		elseif zone > hi then
			zone, vel = hi, 0
		end
		retarget -= dt
		if retarget <= 0 then
			target = rng:NextNumber(0.08, 0.92)
			retarget = p.FishJitter * rng:NextNumber(0.5, 1.5)
		end
		local step = p.FishSpeed * dt
		fish += math.clamp(target - fish, -step, step)

		local inZone = math.abs(fish - zone) <= w / 2
		progress = math.clamp(progress + (if inZone then p.FillRate else -p.DrainRate) * dt, 0, 1)
		reelProgress = progress

		mg.zone.Position = UDim2.fromScale(zone, 0.5)
		mg.marker.Position = UDim2.fromScale(fish, 0.5)
		mg.zoneState.Text = if inZone then "IN THE ZONE" else "KEEP IT IN!"
		mg.zoneState.TextColor3 = if inZone then C.Secondary else C.Danger
		mg.reel.Size = UDim2.fromScale(progress, 1)
		mg.pct.Text = `{math.floor(progress * 100)}%`
		local left = math.max(0, p.Timeout - (os.clock() - t0))
		mg.timer.Text = string.format("0:%02d", math.ceil(left))

		if progress >= 1 then
			finish(true)
		elseif progress <= 0 or left <= 0 then
			finish(false)
		end
	end)
end

-- Server state -> visuals -----------------------------------------------------------

local function onState(msg: any)
	state = msg.State
	if state == "Casting" then
		CatchRevealController.hide()
		startFx(msg.Bobber)
		setStatus("Casting...")
	elseif state == "Waiting" then
		setStatus("Waiting for a bite...")
	elseif state == "Bite" then
		bobberMode = "bite"
		splash(bobberAt, true)
		setStatus("❗ HOOK IT! Click or tap")
		actionPulse.Scale = 1
		task.spawn(function()
			while state == "Bite" do
				UI.tween(actionPulse, 0.18, { Scale = 1.12 })
				task.wait(0.18)
				UI.tween(actionPulse, 0.18, { Scale = 1 })
				task.wait(0.18)
			end
			actionPulse.Scale = 1
		end)
	elseif state == "Reeling" then
		bobberMode = "reel"
		reelProgress = msg.Start
		startMinigame(msg)
	elseif state == "Success" then
		stopMinigame()
		if bobber then
			splash(bobberAt, true)
		end
		cleanupFx()
		setStatus(nil)
		CatchRevealController.show(msg)
	elseif state == "Failed" or state == "Cancelled" then
		stopMinigame()
		cleanupFx()
		setStatus(nil)
		HudController.toast(msg.Reason or "It got away.", if state == "Failed" then "Error" else "Info")
	elseif state == "Idle" then
		stopMinigame()
		cleanupFx()
		setStatus(nil)
	end
	refreshButtons()
end

-- Input ------------------------------------------------------------------------------

function FishingController.action()
	if not rodTool or rodTool.Parent ~= player.Character then
		return
	end
	if state == "Idle" then
		if not HudController.spot() then
			HudController.toast("Walk to a fishing spot on the docks.", "Error")
			return
		end
		Remotes.FishingCast:FireServer()
	elseif state == "Bite" then
		Remotes.FishingHook:FireServer()
	end
end

local wired: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function watchCharacter(char: Model)
	rodTool = nil
	local function check()
		local t = char:FindFirstChildOfClass("Tool")
		rodTool = if t and t:GetAttribute("RodId") then t else nil
		refreshButtons()
	end
	char.ChildAdded:Connect(function(c)
		if c:IsA("Tool") then
			check()
			if c:GetAttribute("RodId") and not wired[c] then
				wired[c] = true -- tools move between Backpack and character on every equip; wire once
				(c :: Tool).Activated:Connect(FishingController.action)
			end
		end
	end)
	char.ChildRemoved:Connect(function(c)
		if c:IsA("Tool") then
			check()
		end
	end)
	check()
end

function FishingController.Init()
	buildHud()
end

function FishingController.Start()
	Remotes:WaitForChild("FishingState").OnClientEvent:Connect(onState)

	UserInputService.InputBegan:Connect(function(input, processed)
		if input.KeyCode == Enum.KeyCode.ButtonR2 then
			holding.pad = true
			if state ~= "Reeling" then
				FishingController.action()
			end
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 and not processed then
			holding.mouse = true
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.ButtonR2 then
			holding.pad = false
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
			holding.mouse = false
		end
	end)

	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		watchCharacter(player.Character)
	end
end

return FishingController
