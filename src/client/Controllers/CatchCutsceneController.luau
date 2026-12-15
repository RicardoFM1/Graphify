--!strict
-- Short cinematic for rare catches (FishingConfig.CutsceneMinOrder and up), played before the
-- catch card: camera cuts to the bobber, letterbox bars + rarity title, oil eruption with a light
-- beam and shockwave in the rarity colour, the vehicle's icon rising out of the oil, screen shake.
-- Purely visual and local: the catch itself was already confirmed by the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = ReplicatedStorage.Shared.Config
local RarityConfig = require(Config.RarityConfig)
local UI = require(script.Parent.Parent.UI)

local F = UI.Fonts
local player = Players.LocalPlayer
local HIDE = { "HUD", "FishingUI", "InventoryUI", "LeaderboardUI", "ShopUI" } -- HUD off for the shot

local CatchCutsceneController = {}
local playing = false

function CatchCutsceneController.isPlaying(): boolean
	return playing
end

local function part(props: { [string]: any }): Part
	props.Anchored = true
	props.CanCollide = false
	props.CanQuery = false
	props.CanTouch = false
	props.CastShadow = false
	props.Material = props.Material or Enum.Material.Neon
	return UI.new("Part", props)
end

-- p: the Success payload (Rarity, Icon, Name). at: where the bobber was. done: called when finished.
function CatchCutsceneController.play(p: any, at: Vector3, done: () -> ())
	local rarity = RarityConfig.ById[p.Rarity]
	if playing or not rarity then
		return done()
	end
	playing = true
	local order, color = rarity.Order, rarity.Color
	local power = order - 2 -- 1 for Rare .. 4 for Mythical
	local length = 1.9 + 0.35 * power

	local cam = workspace.CurrentCamera
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local fx = UI.new("Folder", { Name = "CatchCutscene", Parent = workspace })

	-- camera: beside the bobber, low, looking at the eruption with the player in the background
	local from = if hrp then hrp.Position else at + Vector3.new(0, 4, 12)
	local flat = (at - from) * Vector3.new(1, 0, 1)
	local dir = if flat.Magnitude > 0.1 then flat.Unit else Vector3.new(0, 0, -1)
	local side = dir:Cross(Vector3.yAxis)
	local shot = CFrame.lookAt(at - dir * 14 + side * 11 + Vector3.new(0, 5, 0), at + Vector3.new(0, 4, 0))
	local prevType = cam.CameraType
	cam.CameraType = Enum.CameraType.Scriptable
	local base = cam.CFrame
	local t0 = os.clock()
	local shake = 0
	local hidden = {}
	for _, name in HIDE do
		local g = player.PlayerGui:FindFirstChild(name)
		if g and g:IsA("ScreenGui") and g.Enabled then
			g.Enabled = false
			table.insert(hidden, g)
		end
	end

	-- letterbox + title
	local gui = UI.new("ScreenGui", { Name = "CatchCutsceneUI", IgnoreGuiInset = true, DisplayOrder = 20, ResetOnSpawn = false, Parent = player:WaitForChild("PlayerGui") })
	local bars = {}
	for i, y in { 0, 1 } do
		bars[i] = UI.new("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, y), Position = UDim2.fromScale(0, y), Size = UDim2.fromScale(1, 0), Parent = gui })
		UI.tween(bars[i], 0.35, { Size = UDim2.fromScale(1, 0.11) })
	end
	local flash = UI.new("Frame", { BackgroundColor3 = color, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = gui })
	local title = UI.new("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.2),
		Size = UDim2.fromScale(0.8, 0.12),
		Font = F.Title,
		Text = rarity.DisplayName:upper() .. "!",
		TextColor3 = color,
		TextScaled = true,
		TextTransparency = 1,
		Parent = gui,
	}, { UI.new("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 4, Transparency = 1 }) })
	local titleScale = UI.new("UIScale", { Scale = 2.2, Parent = title })

	-- per-frame camera: ease into the shot, then hold with shake
	local conn = RunService.RenderStepped:Connect(function()
		local k = math.clamp((os.clock() - t0) / 0.55, 0, 1)
		local eased = 1 - (1 - k) ^ 3
		local cf = base:Lerp(shot, eased)
		if shake > 0 then
			cf *= CFrame.new((math.random() - 0.5) * shake, (math.random() - 0.5) * shake, 0)
			shake = math.max(0, shake - 0.02)
		end
		cam.CFrame = cf
	end)

	task.delay(0.55, function()
		-- eruption
		shake = 0.25 + 0.12 * power
		flash.BackgroundTransparency = 0.35
		UI.tween(flash, 0.5, { BackgroundTransparency = 1 })
		UI.tween(title, 0.3, { TextTransparency = 0 })
		UI.tween(title:FindFirstChildOfClass("UIStroke") :: UIStroke, 0.3, { Transparency = 0 })
		UI.tween(titleScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)

		local w = 0.8 + 0.3 * power
		local beam = part({ Shape = Enum.PartType.Cylinder, Color = color, Transparency = 0.45, Size = Vector3.new(0.5, w, w), CFrame = CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90)), Parent = fx })
		UI.tween(beam, 0.4, { Size = Vector3.new(70, w, w), CFrame = CFrame.new(at + Vector3.new(0, 35, 0)) * CFrame.Angles(0, 0, math.rad(90)) })
		UI.new("PointLight", { Color = color, Brightness = 4 + power, Range = 30, Parent = beam })
		local ring = part({ Shape = Enum.PartType.Cylinder, Color = color, Transparency = 0.2, Size = Vector3.new(0.1, 2, 2), CFrame = CFrame.new(at + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)), Parent = fx })
		UI.tween(ring, 0.9, { Size = Vector3.new(0.1, 26 + 6 * power, 26 + 6 * power), Transparency = 1 })

		local holder = part({ Transparency = 1, Size = Vector3.one, CFrame = CFrame.new(at), Parent = fx })
		local oil = UI.new("ParticleEmitter", {
			Color = ColorSequence.new(Color3.fromRGB(30, 26, 38), Color3.fromRGB(80, 70, 95)),
			Size = NumberSequence.new(0.8, 0.1),
			Speed = NumberRange.new(18, 30 + 6 * power),
			SpreadAngle = Vector2.new(25, 25),
			EmissionDirection = Enum.NormalId.Top,
			Acceleration = Vector3.new(0, -45, 0),
			Lifetime = NumberRange.new(0.8, 1.4),
			Rate = 0,
			Parent = holder,
		})
		oil:Emit(40 + 15 * power)
		local sparks = UI.new("ParticleEmitter", {
			Color = ColorSequence.new(color),
			LightEmission = 1,
			Size = NumberSequence.new(0.6, 0),
			Speed = NumberRange.new(10, 22),
			SpreadAngle = Vector2.new(180, 180),
			Lifetime = NumberRange.new(0.6, 1.2),
			Rate = 0,
			Parent = holder,
		})
		sparks:Emit(30 + 20 * power)

		-- the vehicle's icon rises out of the oil and spins
		if p.Icon and p.Icon ~= "" then
			local anchor = part({ Transparency = 1, Size = Vector3.one, CFrame = CFrame.new(at - Vector3.new(0, 3, 0)), Parent = fx })
			local bb = UI.new("BillboardGui", { Size = UDim2.fromScale(7, 7), LightInfluence = 0, AlwaysOnTop = false, Parent = anchor })
			local img = UI.new("ImageLabel", { BackgroundTransparency = 1, Image = p.Icon, Size = UDim2.fromScale(1, 1), ImageTransparency = 1, Parent = bb })
			UI.tween(anchor, 0.7, { CFrame = CFrame.new(at + Vector3.new(0, 4.5, 0)) }, Enum.EasingStyle.Back)
			UI.tween(img, 0.3, { ImageTransparency = 0 })
			UI.tween(img, length, { Rotation = 360 }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
		end
	end)

	task.delay(0.55 + length, function()
		conn:Disconnect()
		for _, b in bars do
			UI.tween(b, 0.25, { Size = UDim2.fromScale(1, 0) })
		end
		UI.tween(title, 0.25, { TextTransparency = 1 })
		UI.tween(cam, 0.35, { CFrame = base }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
		task.delay(0.35, function()
			cam.CameraType = prevType
			for _, g in hidden do
				g.Enabled = true
			end
			gui:Destroy()
			fx:Destroy()
			playing = false
			done()
		end)
	end)
end

return CatchCutsceneController
