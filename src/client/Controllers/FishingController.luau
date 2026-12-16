--!strict
-- Client side of fishing: asks the server to cast / hook, plays the reel minigame and draws
-- the bobber, line and splashes. Everything that matters is decided by FishingService.
--
-- Input: click/tap the world with the rod out (Tool.Activated) to cast and hook; hold the mouse,
-- a screen touch or gamepad R2 to reel. No on-screen cast button: only Cancel is shown.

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
local CatchCutsceneController = require(script.Parent.CatchCutsceneController)
local RarityConfig = require(Config.RarityConfig)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local player = Players.LocalPlayer
local C, F = UI.Colors, UI.Fonts

local FishingController = {}

local state = "Idle"
local rodTool: Tool? = nil
local holding = { mouse = false, pad = false }
local touches: { [InputObject]: Vector3 } = {} -- screen touches held (not thumbstick/jump/GUI) -> start position
local DRAG_PX = 30 -- a touch that moves this far is a camera drag, not a cast

-- World FX -------------------------------------------------------------------------

local fx: Folder? = nil -- everything visual for the current cast; destroyed on cleanup
local bobber: Model? = nil
local bobberAt: Vector3 = Vector3.zero -- resting point on the oil
local beam: Beam? = nil
local bobberMode = "none" -- "air" | "float" | "bite" | "reel"
local castT0 = 0
local castFrom = Vector3.zero
local reelProgress = 0
local reelTension = 0 -- 0 = fish in the zone, 1 = out of it; drives the rod bend

-- hold-to-charge cast
local charging = false
local chargeT0 = 0
local meter: BillboardGui
local meterFill: Frame

-- release -> whip (rod swings forward) -> the bobber leaves the tip -> settle back to the hold pose
local CAST_WHIP, CAST_SETTLE = 0.22, 0.35
local releaseT = -math.huge
local releasePower = 0
local silhouette: ImageLabel? = nil -- the hooked vehicle's black icon over the bobber

-- 0 -> 1 -> 0 ping-pong so holding too long overshoots
local function chargePower(): number
	local k = ((os.clock() - chargeT0) / FishingConfig.ChargeCycle) % 2
	return if k > 1 then 2 - k else k
end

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
	fx, bobber, beam, silhouette = nil, nil, nil, nil
end

local function startFx(landing: Vector3)
	cleanupFx()
	local tip = rodTool and rodTool:FindFirstChild("Handle") and (rodTool :: any).Handle:FindFirstChild("RodTip") :: Attachment?
	fx = UI.new("Folder", { Name = "FishingFX", Parent = workspace })
	bobber = makeBobber(fx :: Folder)
	bobberAt = landing
	castFrom = if tip then tip.WorldPosition else landing + Vector3.new(0, 5, 0)
	-- the bobber hangs at the rod tip until the whip has swung forward, then flies
	castT0 = math.max(os.clock(), releaseT + CAST_WHIP)
	bobberMode = "air"
	;(bobber :: Model):PivotTo(CFrame.new(castFrom)) -- not at the world origin for its first frame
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

-- Rod pose: the rod meshes are rigid, so "bending" is the whole rod pitched around the hand
-- (back while charging, dipped toward the oil and trembling on a bite / while reeling). Done on
-- the hand's RightGrip weld: changing Tool.Grip on the client does not move an equipped tool.
-- A rotation about the weld's X axis in C1 pitches the tip; positive = down (checked in Studio).
-- shortcut: set locally, so only the fisher sees it; replicate if other players should.
local rodPitch = 0

local function updateRod(dt: number, now: number)
	local hand = rodTool and rodTool.Parent == player.Character and (player.Character :: Model):FindFirstChild("RightHand")
	local grip = hand and hand:FindFirstChild("RightGrip")
	if not grip or not grip:IsA("Weld") then
		rodPitch = 0
		return
	end
	local target, shake = 0, 0
	local sinceRelease = now - releaseT
	if charging then
		local p = chargePower()
		target, shake = -20 * p, if p > 0.85 then 1.5 else 0 -- pulled back over the shoulder
	elseif sinceRelease < CAST_WHIP then
		target, rodPitch = 15, -20 * releasePower + (15 + 20 * releasePower) * (sinceRelease / CAST_WHIP) -- snaps with the arm
	elseif sinceRelease < CAST_WHIP + CAST_SETTLE then
		target = 0
	elseif bobberMode == "bite" then
		target, shake = 12, 5
	elseif bobberMode == "reel" then
		target, shake = 18 + 14 * reelTension, 1.5 + 3 * reelTension
	end
	rodPitch += (target - rodPitch) * math.min(1, dt * 14)
	local deg = rodPitch + math.sin(now * 38) * shake
	-- the weld's resting C1 is the tool's Grip; read it every frame instead of caching the weld's
	-- first C1, which can predate the server's Grip and would leave the rod stuck at a wrong angle
	local base = (rodTool :: Tool).Grip
	if math.abs(deg) < 0.05 and shake == 0 then
		if grip.C1 ~= base then
			grip.C1 = base
		end
		return
	end
	grip.C1 = base * CFrame.Angles(math.rad(deg), 0, 0)
end

-- per-frame bobber, rod and charge-meter motion
RunService.RenderStepped:Connect(function(dt)
	local now = os.clock()
	updateRod(dt, now)
	if charging and meterFill then
		local p = chargePower()
		meterFill.Size = UDim2.fromScale(1, p)
		meterFill.BackgroundColor3 = if p < 0.5 then C.Danger:Lerp(C.Primary, p * 2) else C.Primary:Lerp(C.Success, (p - 0.5) * 2)
	end
	if not bobber or not bobber.PrimaryPart then
		return
	end
	local pos: Vector3
	if bobberMode == "air" then
		local tipAtt = beam and beam.Attachment0
		if now < castT0 and tipAtt then
			castFrom = tipAtt.WorldPosition -- still on the rod during the whip
		end
		local k = math.clamp((now - castT0) / (FishingConfig.CastTime - CAST_WHIP), 0, 1)
		local arc = 2 + (bobberAt - castFrom).Magnitude * 0.3 -- longer casts fly higher
		pos = castFrom:Lerp(bobberAt, k) + Vector3.new(0, math.sin(k * math.pi) * arc, 0)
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

-- Character animations --------------------------------------------------------------

local tracks: { [string]: AnimationTrack } = {} -- per character; cleared on respawn

local function track(name: string): AnimationTrack?
	local t = tracks[name]
	if t then
		return t
	end
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	local def = FishingConfig.Anims[name]
	if not animator or not def then
		return nil
	end
	t = animator:LoadAnimation(UI.new("Animation", { AnimationId = def.Id }))
	t.Priority = Enum.AnimationPriority.Action -- over the tool-hold pose
	tracks[name] = t
	return t
end

local function stopAnims(except: string?)
	for name, t in tracks do
		if name ~= except then
			t:Stop(0.2)
		end
	end
end

-- Plays one animation; with a Length it plays once squeezed into that time, otherwise it loops.
local function playAnim(name: string)
	stopAnims(name)
	local t = track(name)
	if not t then
		return
	end
	local len = FishingConfig.Anims[name].Length
	t.Looped = len == nil
	t:Play(0.15)
	if len then
		t:AdjustSpeed(t.Length > 0 and t.Length / len or 1)
	end
end

-- Cast pose: arm raised back over the shoulder while charging, whipped forward on release.
-- Written to Motor6D.Transform in Stepped, after the Animator, so it overrides the hold pose.
-- Shoulder X: 90 = arm forward, 180 = straight up, more = behind the head. Waist X: + leans back.
-- shortcut: Transform is not replicated, so only the fisher sees it; publish an animation if
-- other players should.
local posed = false

local function castPose(): (number?, number?)
	if charging then
		local p = chargePower()
		return 90 + 110 * p, 10 * p
	end
	local t = os.clock() - releaseT
	if t < CAST_WHIP then
		local k = (t / CAST_WHIP) ^ 2 -- accelerating swing
		return 90 + 110 * releasePower + (70 - 90 - 110 * releasePower) * k, 10 * releasePower + (-10 - 10 * releasePower) * k
	elseif t < CAST_WHIP + CAST_SETTLE then
		local k = (t - CAST_WHIP) / CAST_SETTLE
		return 70 + 20 * k, -10 + 10 * k
	end
	return nil, nil
end

RunService.Stepped:Connect(function()
	local char = player.Character
	local arm = char and char:FindFirstChild("RightUpperArm")
	local torso = char and char:FindFirstChild("UpperTorso")
	local shoulder = arm and arm:FindFirstChild("RightShoulder") :: Motor6D?
	local waist = torso and torso:FindFirstChild("Waist") :: Motor6D?
	if not shoulder or not waist then
		return
	end
	local a, lean = castPose()
	if a and lean then
		shoulder.Transform = CFrame.Angles(math.rad(a), 0, 0)
		waist.Transform = CFrame.Angles(math.rad(lean), 0, 0)
		posed = true
	elseif posed then
		posed = false -- hand the joints back to the Animator
		shoulder.Transform = CFrame.identity
		waist.Transform = CFrame.identity
	end
end)

-- Mirrors the server's cast check: lake water in front of the player within cast range.
local function facingWater(): boolean
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not hrp then
		return false
	end
	local look = hrp.CFrame.LookVector * Vector3.new(1, 0, 1)
	if look.Magnitude < 0.1 then
		return false
	end
	local params = RaycastParams.new()
	params.IgnoreWater = false
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char :: Model }
	for _, d in FishingConfig.CastDistances do
		local p = hrp.Position + look.Unit * d
		local hit = workspace:Raycast(Vector3.new(p.X, hrp.Position.Y + 20, p.Z), Vector3.new(0, -80, 0), params)
		if hit and hit.Material == Enum.Material.Water then
			return true
		end
	end
	return false
end

-- HUD widgets ---------------------------------------------------------------------

local root: Frame
local cancelBtn: TextButton
local hint: TextLabel
local statusPanel: Frame
local statusText: TextLabel
local game_: Frame -- minigame panel
local mg = {} :: { [string]: any }

local TAP = if UserInputService.TouchEnabled and not UserInputService.MouseEnabled then "Tap" else "Click"

local function setStatus(text: string?)
	statusPanel.Visible = text ~= nil
	statusText.Text = text or ""
end

local function refreshButtons()
	local hasRod = rodTool ~= nil and rodTool.Parent == player.Character
	cancelBtn.Visible = hasRod and (state == "Casting" or state == "Waiting" or state == "Bite" or state == "Reeling")
	hint.Visible = hasRod and state == "Idle" and not charging and facingWater()
	if not hasRod and state == "Idle" then
		setStatus(nil)
	end
end

local function buildHud()
	local _, r = UI.screen("FishingUI", 5)
	root = r

	-- bottom centre, above the rod card: clear of the mobile jump button (bottom right)
	cancelBtn = UI.button({
		Name = "Cancel",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -116),
		Size = UDim2.fromOffset(190, 56),
		BackgroundColor3 = C.Danger,
		TextSize = 24,
		Text = "CANCEL",
		Visible = false,
		Parent = root,
	}, function()
		Remotes.FishingCancel:FireServer()
	end)

	hint = UI.label({
		Name = "CastHint",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -116),
		Size = UDim2.fromOffset(480, 34),
		Text = `Hold and release to cast`,
		Font = F.Title,
		TextSize = 26,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		Parent = root,
	})

	statusPanel = UI.panel({
		Name = "Status",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 96),
		Size = UDim2.fromOffset(0, 58),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = C.PanelDark,
		Visible = false,
		Parent = root,
	}, { UI.new("UIPadding", { PaddingLeft = UDim.new(0, 22), PaddingRight = UDim.new(0, 22) }) })
	statusText = UI.label({ Size = UDim2.fromScale(0, 1), AutomaticSize = Enum.AutomaticSize.X, Font = F.Title, TextSize = 28, Parent = statusPanel })

	-- cast power meter: a vertical bar floating beside the character while charging
	meter = UI.new("BillboardGui", {
		Name = "CastMeter",
		Size = UDim2.fromOffset(30, 150),
		StudsOffset = Vector3.new(2.6, 0.6, 0),
		AlwaysOnTop = true,
		LightInfluence = 0,
		ResetOnSpawn = false,
		Enabled = false,
		Parent = player:WaitForChild("PlayerGui"),
	})
	local well = UI.new("Frame", { BackgroundColor3 = C.PanelDark, Size = UDim2.fromScale(1, 1), Parent = meter }, { UI.corner(10), UI.stroke(Color3.new(0, 0, 0), 3) })
	local inner = UI.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), Parent = well })
	meterFill = UI.new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), BorderSizePixel = 0, Parent = inner }, { UI.corner(6) })

	-- reel minigame panel (references/ui_concept/01_Main.png)
	game_ = UI.panel({
		Name = "Minigame",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 92),
		Size = UDim2.fromOffset(520, 176),
		Visible = false,
		Parent = root,
	})

	UI.label({ Position = UDim2.fromOffset(22, 20), Size = UDim2.fromOffset(200, 16), Text = "TENSION", Font = F.Bold, TextSize = 16, TextColor3 = C.Muted, Parent = game_ })
	mg.zoneState = UI.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -22, 0, 20), Size = UDim2.fromOffset(200, 16), Font = F.Bold, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Right, Parent = game_ })
	local track = UI.new("Frame", { BackgroundColor3 = C.PanelDark, Position = UDim2.fromOffset(22, 42), Size = UDim2.new(1, -44, 0, 40), ClipsDescendants = true, Parent = game_ }, { UI.corner(12), UI.stroke(C.Stroke, 2) })
	for _, side in { 0, 1 } do -- danger edges
		UI.new("Frame", { BackgroundColor3 = C.Danger, BackgroundTransparency = 0.6, AnchorPoint = Vector2.new(side, 0), Position = UDim2.fromScale(side, 0), Size = UDim2.fromScale(0.12, 1), BorderSizePixel = 0, Parent = track })
	end
	mg.zone = UI.new("Frame", { BackgroundColor3 = C.Secondary, BackgroundTransparency = 0.6, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.22, 0, 1, -6), Parent = track }, { UI.corner(8), UI.stroke(C.Secondary, 2) })
	mg.marker = UI.new("Frame", { BackgroundColor3 = C.Primary, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0, 8, 1, 4), Parent = track }, { UI.corner(4) })

	UI.label({ Position = UDim2.fromOffset(22, 94), Size = UDim2.fromOffset(200, 16), Text = "REEL", Font = F.Bold, TextSize = 16, TextColor3 = C.Muted, Parent = game_ })
	mg.pct = UI.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -22, 0, 94), Size = UDim2.fromOffset(80, 16), Font = F.Bold, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Right, Parent = game_ })
	local reelTrack = UI.new("Frame", { BackgroundColor3 = C.PanelDark, Position = UDim2.fromOffset(22, 114), Size = UDim2.new(1, -44, 0, 14), Parent = game_ }, { UI.corner(999) })
	mg.reel = UI.new("Frame", { BackgroundColor3 = C.Success, Size = UDim2.fromScale(0.3, 1), Parent = reelTrack }, { UI.corner(999) })
	UI.label({ Position = UDim2.fromOffset(22, 142), Size = UDim2.new(1, -44, 0, 22), RichText = true, Text = `<b>Hold</b> {if TAP == "Tap" then "the screen" else "click"} to reel. Keep the marker in the zone`, TextSize = 19, Parent = game_ })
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
	local rng = Random.new(p.Seed)
	local w = p.ZoneWidth
	mg.zone.Size = UDim2.new(w, 0, 1, -6)
	local zone, vel = 0.5, 0.0
	local fish, target, retarget = 0.5, 0.5, 0.0
	local progress = p.Start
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
		local hold = holding.mouse or holding.pad or next(touches) ~= nil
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
		reelTension = if inZone then 0 else 1

		mg.zone.Position = UDim2.fromScale(zone, 0.5)
		mg.marker.Position = UDim2.fromScale(fish, 0.5)
		mg.zoneState.Text = if inZone then "IN THE ZONE" else "KEEP IT IN!"
		mg.zoneState.TextColor3 = if inZone then C.Secondary else C.Danger
		mg.reel.Size = UDim2.fromScale(progress, 1)
		mg.pct.Text = `{math.floor(progress * 100)}%`

		if progress >= 1 then
			finish(true)
		elseif progress <= 0 then
			finish(false)
		end
	end)
end

-- Cast charging -----------------------------------------------------------------------

local function stopCharge()
	charging = false
	meter.Enabled = false
end

local function startCharge()
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	charging = true
	chargeT0 = os.clock()
	meter.Adornee = hrp :: BasePart
	meter.Enabled = true
	hint.Visible = false
	stopAnims()
end

-- release: the server decides where the bobber lands from this power (clamped there too)
local function releaseCharge()
	if not charging then
		return
	end
	local p = chargePower()
	stopCharge()
	if state == "Idle" and rodTool and rodTool.Parent == player.Character then
		releaseT, releasePower = os.clock(), p
		Remotes.FishingCast:FireServer(p)
	end
end

-- The hooked vehicle's icon, turning from silhouette to colour, flies from the bobber to above
-- the player's head. done(anchor) runs on arrival; the anchor follows the head until destroyed.
local function flyIcon(image: string, from: Vector3, done: (BasePart) -> ())
	local char = player.Character
	local head = char and char:FindFirstChild("Head") :: BasePart?
	local anchor = part({ Name = "CatchIcon", Transparency = 1, Size = Vector3.one, CFrame = CFrame.new(from), Parent = workspace })
	local bb = UI.new("BillboardGui", { Size = UDim2.fromScale(4, 4), LightInfluence = 0, AlwaysOnTop = true, Parent = anchor })
	local img = UI.new("ImageLabel", { BackgroundTransparency = 1, Image = image, ImageColor3 = Color3.new(0, 0, 0), Size = UDim2.fromScale(1, 1), Parent = bb })
	UI.tween(img, 0.35, { ImageColor3 = Color3.new(1, 1, 1) })
	local t0, arrived = os.clock(), false
	local conn: RBXScriptConnection
	conn = RunService.RenderStepped:Connect(function()
		if not anchor.Parent then
			conn:Disconnect()
			return
		end
		local target = if head and head.Parent then head.Position + Vector3.new(0, 3.2, 0) else from
		local k = math.min(1, (os.clock() - t0) / 0.55)
		local e = 1 - (1 - k) ^ 2
		anchor.CFrame = CFrame.new(from:Lerp(target, e) + Vector3.new(0, math.sin(k * math.pi) * 5, 0))
		if k >= 1 and not arrived then
			arrived = true
			task.spawn(done, anchor)
		end
	end)
end

-- Server state -> visuals -----------------------------------------------------------

local function onState(msg: any)
	state = msg.State
	if state ~= "Idle" then
		stopCharge()
	end
	if state == "Casting" then
		CatchRevealController.hide()
		startFx(msg.Bobber)
		setStatus("Casting...")
	elseif state == "Waiting" then
		setStatus("Waiting for a bite...")
	elseif state == "Bite" then
		bobberMode = "bite"
		splash(bobberAt, true)
		setStatus(`HOOK IT! {TAP} now!`)
		statusPanel.BackgroundColor3 = C.Danger
	elseif state == "Reeling" then
		statusPanel.BackgroundColor3 = C.PanelDark
		bobberMode = "reel"
		reelProgress = msg.Start
		startMinigame(msg)
		local top = bobber and bobber.PrimaryPart
		if top and msg.Icon then
			local bb = UI.new("BillboardGui", { Size = UDim2.fromScale(4, 4), StudsOffset = Vector3.new(0, 3, 0), LightInfluence = 0, Parent = top })
			silhouette = UI.new("ImageLabel", { BackgroundTransparency = 1, Image = msg.Icon, ImageColor3 = Color3.new(0, 0, 0), ImageTransparency = 0.1, Size = UDim2.fromScale(1, 1), Parent = bb })
		end
		playAnim("Hook")
		task.delay(FishingConfig.Anims.Hook.Length, function()
			if state == "Reeling" then
				playAnim("Reel")
			end
		end)
	elseif state == "Success" then
		HudController.holdCoins()
		stopMinigame()
		local top = bobber and bobber.PrimaryPart
		local from = (if top then top.Position else bobberAt) + Vector3.new(0, 3, 0)
		if bobber then
			splash(bobberAt, true)
		end
		cleanupFx()
		setStatus(nil)
		stopAnims()
		local rarity = RarityConfig.ById[msg.Rarity]
		flyIcon(msg.Icon or "", from, function(icon)
			if rarity and rarity.Order >= FishingConfig.CutsceneMinOrder then
				CatchCutsceneController.play(msg, icon, function()
					icon:Destroy()
					HudController.releaseCoins(CatchRevealController.show(msg))
				end)
			else
				local bb = icon:FindFirstChildOfClass("BillboardGui")
				if bb then
					UI.tween(bb, 0.2, { Size = UDim2.fromScale(0, 0) })
				end
				task.delay(0.2, function()
					icon:Destroy()
				end)
				HudController.releaseCoins(CatchRevealController.show(msg))
			end
		end)
	elseif state == "Failed" or state == "Cancelled" then
		stopMinigame()
		cleanupFx()
		setStatus(nil)
		statusPanel.BackgroundColor3 = C.PanelDark
		stopAnims()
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
	if not rodTool or rodTool.Parent ~= player.Character or CatchCutsceneController.isPlaying() then
		return
	end
	if state == "Idle" then
		if not facingWater() then
			HudController.toast("Face the oil to cast!", "Error")
			return
		end
		if not charging then
			startCharge()
		end
	elseif state == "Bite" then
		Remotes.FishingHook:FireServer()
	end
end

local wired: { [Instance]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function watchCharacter(char: Model)
	rodTool = nil
	tracks = {} -- tracks belong to the old character's Animator
	local function check()
		local t = char:FindFirstChildOfClass("Tool")
		rodTool = if t and t:GetAttribute("RodId") then t else nil
		if not rodTool then
			stopAnims()
		end
		-- wire here, not only in ChildAdded: the server can parent the rod before this script runs
		if rodTool and not wired[rodTool] then
			wired[rodTool] = true -- tools move between Backpack and character on every equip; wire once
			-- on touch Roblox fires Activated only when the finger lifts (Deactivated right after), so a
			-- hold could never charge: touch is handled by InputBegan/InputEnded below instead
			rodTool.Activated:Connect(function()
				if UserInputService:GetLastInputType() ~= Enum.UserInputType.Touch then
					FishingController.action()
				end
			end)
			rodTool.Deactivated:Connect(function()
				if UserInputService:GetLastInputType() ~= Enum.UserInputType.Touch then
					releaseCharge()
				end
			end)
		end
		if not rodTool then
			stopCharge()
		end
		refreshButtons()
	end
	char.ChildAdded:Connect(function(c)
		if c:IsA("Tool") then
			check()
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
		elseif input.UserInputType == Enum.UserInputType.Touch and not processed then
			touches[input] = input.Position
			-- finger down starts the charge / hooks on a bite; facing the wrong way is told on lift
			if state ~= "Reeling" and not (state == "Idle" and not facingWater()) then
				FishingController.action()
			end
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		local from = touches[input]
		if from and (input.Position - from).Magnitude > DRAG_PX then
			touches[input] = nil -- camera drag: cancel without casting
			stopCharge()
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.ButtonR2 then
			holding.pad = false
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
			holding.mouse = false
		elseif input.UserInputType == Enum.UserInputType.Touch then
			if not touches[input] then
				return -- thumbstick / jump / GUI touch / camera drag: not the finger holding the cast
			end
			touches[input] = nil
			if state == "Idle" and not charging and not facingWater() then
				FishingController.action() -- a still tap facing away: shows "Face the oil to cast!"
			end
		else
			return
		end
		releaseCharge() -- also covers a release over a GUI, where Tool.Deactivated may not fire
	end)

	-- the cast hint follows walking on/off a fishing spot
	task.spawn(function()
		while true do
			task.wait(0.3)
			refreshButtons()
		end
	end)

	player.CharacterAdded:Connect(watchCharacter)
	if player.Character then
		watchCharacter(player.Character)
	end
end

return FishingController
