--!strict
-- Short cinematic for rare catches (FishingConfig.CutsceneMinOrder and up), played before the
-- catch card: the player stands still with both arms raised, the vehicle's icon floats above the
-- head, the camera swings to the front, letterbox bars + rarity title and vehicle name, a light
-- beam and shockwave in the rarity colour, sparks and screen shake.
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

-- Walking off mid-pose would look broken: the player's controls pause for the shot.
local function setControls(on: boolean)
	local module = player:FindFirstChild("PlayerScripts") and (player :: any).PlayerScripts:FindFirstChild("PlayerModule")
	if not module then
		return
	end
	local ok, controls = pcall(function()
		return (require(module) :: any):GetControls()
	end)
	if ok and controls then
		if on then
			controls:Enable()
		else
			controls:Disable()
		end
	end
end

-- p: the Success payload (Rarity, Name). icon: anchor part of the icon already above the head
-- (it follows the head on its own). done: called when finished.
function CatchCutsceneController.play(p: any, icon: BasePart, done: () -> ())
	local rarity = RarityConfig.ById[p.Rarity]
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if playing or not rarity or not char or not hrp then
		return done()
	end
	playing = true
	local order, color = rarity.Order, rarity.Color
	local power = order - 2 -- 1 for Rare .. 4 for Mythical
	local length = 2.0 + 0.35 * power

	local cam = workspace.CurrentCamera
	local fx = UI.new("Folder", { Name = "CatchCutscene", Parent = workspace })
	setControls(false)

	-- pose: both arms up in a V, legs left alone. Shoulder X 170 = up; Z spreads them outward.
	local L = char:FindFirstChild("LeftUpperArm") and (char :: any).LeftUpperArm:FindFirstChild("LeftShoulder") :: Motor6D?
	local R = char:FindFirstChild("RightUpperArm") and (char :: any).RightUpperArm:FindFirstChild("RightShoulder") :: Motor6D?
	local t0 = os.clock()
	local poseConn = RunService.Stepped:Connect(function()
		local k = math.min(1, (os.clock() - t0) / 0.25)
		if R then
			R.Transform = CFrame.Angles(math.rad(90 + 80 * k), 0, math.rad(20 * k))
		end
		if L then
			L.Transform = CFrame.Angles(math.rad(170 * k), 0, math.rad(-20 * k))
		end
	end)

	-- camera: in front of the player, a little low, looking up at the raised arms and the icon
	local shot = hrp.CFrame * CFrame.new(3, 1.5, -12)
	local prevType = cam.CameraType
	cam.CameraType = Enum.CameraType.Scriptable
	local base = cam.CFrame
	local shake = 0
	local hidden = {}
	for _, name in HIDE do
		local g = player.PlayerGui:FindFirstChild(name)
		if g and g:IsA("ScreenGui") and g.Enabled then
			g.Enabled = false
			table.insert(hidden, g)
		end
	end

	-- letterbox + title (rarity) + subtitle (vehicle name)
	local gui = UI.new("ScreenGui", { Name = "CatchCutsceneUI", IgnoreGuiInset = true, DisplayOrder = 20, ResetOnSpawn = false, Parent = player:WaitForChild("PlayerGui") })
	local bars = {}
	for i, y in { 0, 1 } do
		bars[i] = UI.new("Frame", { BackgroundColor3 = Color3.new(0, 0, 0), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, y), Position = UDim2.fromScale(0, y), Size = UDim2.fromScale(1, 0), Parent = gui })
		UI.tween(bars[i], 0.35, { Size = UDim2.fromScale(1, 0.11) })
	end
	local flash = UI.new("Frame", { BackgroundColor3 = color, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = gui })
	local function title(text: string, y: number, h: number, c: Color3, stroke: number): (TextLabel, UIScale)
		local l = UI.new("TextLabel", {
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, y),
			Size = UDim2.fromScale(0.8, h),
			Font = F.Title,
			Text = text,
			TextColor3 = c,
			TextScaled = true,
			TextTransparency = 1,
			Parent = gui,
		}, { UI.new("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = stroke, Transparency = 1 }) })
		return l, UI.new("UIScale", { Scale = 2.2, Parent = l })
	end
	local rTitle, rScale = title(rarity.DisplayName:upper() .. "!", 0.2, 0.12, color, 5)
	local nTitle, nScale = title(p.Name or "", 0.82, 0.07, Color3.new(1, 1, 1), 3)

	-- the camera orbits around the player (a straight line from behind to the front would pass
	-- through them); leaving = when the swing back started
	local focus = hrp.Position + Vector3.new(0, 3, 0)
	local leaving: number? = nil
	local function orbit(from: Vector3, to: Vector3, e: number): Vector3
		local a, b = from - focus, to - focus
		local a0, a1 = math.atan2(a.X, a.Z), math.atan2(b.X, b.Z)
		local d = (a1 - a0 + math.pi) % (2 * math.pi) - math.pi
		local ang = a0 + d * e
		local ra, rb = Vector2.new(a.X, a.Z).Magnitude, Vector2.new(b.X, b.Z).Magnitude
		local r = ra + (rb - ra) * e
		return focus + Vector3.new(math.sin(ang) * r, a.Y + (b.Y - a.Y) * e, math.cos(ang) * r)
	end
	local conn = RunService.RenderStepped:Connect(function()
		local cf
		if leaving then
			local k = math.clamp((os.clock() - leaving) / 0.35, 0, 1)
			cf = CFrame.lookAt(orbit(shot.Position, base.Position, k * k * (3 - 2 * k)), focus)
		else
			local k = math.clamp((os.clock() - t0) / 0.55, 0, 1)
			cf = CFrame.lookAt(orbit(base.Position, shot.Position, 1 - (1 - k) ^ 3), focus)
		end
		if shake > 0 then
			cf *= CFrame.new((math.random() - 0.5) * shake, (math.random() - 0.5) * shake, 0)
			shake = math.max(0, shake - 0.02)
		end
		cam.CFrame = cf
	end)

	task.delay(0.45, function()
		shake = 0.2 + 0.1 * power
		flash.BackgroundTransparency = 0.35
		UI.tween(flash, 0.5, { BackgroundTransparency = 1 })
		for i, l in { rTitle, nTitle } do
			task.delay((i - 1) * 0.2, function()
				UI.tween(l, 0.3, { TextTransparency = 0 })
				UI.tween(l:FindFirstChildOfClass("UIStroke") :: UIStroke, 0.3, { Transparency = 0 })
				UI.tween(if i == 1 then rScale else nScale, 0.35, { Scale = 1 }, Enum.EasingStyle.Back)
			end)
		end

		local feet = hrp.Position - Vector3.new(0, 3, 0)
		local w = 1.6 + 0.4 * power
		local behind = feet - hrp.CFrame.LookVector * 3 -- behind the player, so it frames them instead of covering them
		local beam = part({ Shape = Enum.PartType.Cylinder, Color = color, Transparency = 0.75, Size = Vector3.new(0.5, w, w), CFrame = CFrame.new(behind) * CFrame.Angles(0, 0, math.rad(90)), Parent = fx })
		UI.tween(beam, 0.4, { Size = Vector3.new(60, w, w), CFrame = CFrame.new(behind + Vector3.new(0, 30, 0)) * CFrame.Angles(0, 0, math.rad(90)) })
		UI.new("PointLight", { Color = color, Brightness = 3 + power, Range = 24, Parent = beam })
		local ring = part({ Shape = Enum.PartType.Cylinder, Color = color, Transparency = 0.2, Size = Vector3.new(0.1, 2, 2), CFrame = CFrame.new(feet + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, 0, math.rad(90)), Parent = fx })
		UI.tween(ring, 0.9, { Size = Vector3.new(0.1, 22 + 5 * power, 22 + 5 * power), Transparency = 1 })

		local sparks = UI.new("ParticleEmitter", {
			Color = ColorSequence.new(color),
			LightEmission = 1,
			Size = NumberSequence.new(0.5, 0),
			Speed = NumberRange.new(8, 18),
			SpreadAngle = Vector2.new(180, 180),
			Lifetime = NumberRange.new(0.6, 1.2),
			Rate = 0,
			Parent = icon,
		})
		sparks:Emit(30 + 20 * power)

		-- the icon pops bigger and spins once
		local bb = icon:FindFirstChildOfClass("BillboardGui")
		local img = bb and bb:FindFirstChildOfClass("ImageLabel")
		if bb and img then
			UI.tween(bb, 0.35, { Size = UDim2.fromScale(5.5, 5.5) }, Enum.EasingStyle.Back)
			UI.tween(img, length, { Rotation = 360 }, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut)
		end
	end)

	task.delay(0.45 + length, function()
		leaving = os.clock()
		for _, b in bars do
			UI.tween(b, 0.25, { Size = UDim2.fromScale(1, 0) })
		end
		UI.tween(rTitle, 0.25, { TextTransparency = 1 })
		UI.tween(nTitle, 0.25, { TextTransparency = 1 })
		task.delay(0.35, function()
			conn:Disconnect()
			cam.CFrame = base
			poseConn:Disconnect()
			for _, m in { L, R } do
				if m then
					m.Transform = CFrame.identity
				end
			end
			setControls(true)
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
