--!strict
-- Big floating landmark signs over the map (name + bobbing arrow) and the tutorial:
-- large stroked text at the top of the screen (references/UI/Tutorial_signs.jpg) plus a
-- scrolling arrow trail from the player's feet to the current step's place.
-- Everything here is local decoration; tutorial progress is read from the profile snapshot.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local WaypointConfig = require(ReplicatedStorage.Shared.Config.WaypointConfig)
local UI = require(script.Parent.Parent.UI)
local State = require(script.Parent.Parent.State)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local C, F = UI.Colors, UI.Fonts
local player = Players.LocalPlayer
local BOB = TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true)

local WaypointController = {}
local folder: Folder
local anchors: { [string]: BasePart } = {} -- landmark key -> part at its Target (guide end)
local banner: TextLabel
local hint: TextLabel
local CLICK = if game:GetService("UserInputService").TouchEnabled and not game:GetService("UserInputService").MouseEnabled then "Tap" else "Click"
local beam: Beam
local feet: Attachment? = nil
local step: any = nil

local function anchorPart(name: string, pos: Vector3): BasePart
	return UI.new("Part", {
		Name = name,
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Transparency = 1,
		Size = Vector3.one,
		Position = pos,
		Parent = folder,
	})
end

-- World-sized billboard: grows with distance like a real sign, so it reads from across the map.
local function landmarkSign(key: string, lm: any)
	local part = anchorPart(key .. "_Sign", lm.Position)
	local gui = UI.new("BillboardGui", {
		Name = "Sign",
		Size = UDim2.fromScale(26, 16), -- studs
		AlwaysOnTop = true,
		LightInfluence = 0,
		MaxDistance = 2000,
		Parent = part,
	})
	local title = UI.new("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 0.42),
		Text = lm.Name,
		TextScaled = true,
		FontFace = F.Title,
		TextColor3 = C.Text,
		Parent = gui,
	}, { UI.new("UIStroke", { Color = C.Outline, Thickness = 4, LineJoinMode = Enum.LineJoinMode.Round }) })
	UI.new("ImageLabel", {
		BackgroundTransparency = 1,
		Image = WaypointConfig.Arrow,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.44),
		Size = UDim2.fromScale(0.5, 0.56),
		Parent = gui,
	})
	-- stroke thickness is in pixels: keep it proportional to how big the sign is on screen
	title:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		(title:FindFirstChildOfClass("UIStroke") :: UIStroke).Thickness = math.clamp(title.AbsoluteSize.Y / 14, 1.5, 6)
	end)
	TweenService:Create(gui, BOB, { StudsOffsetWorldSpace = Vector3.new(0, 3, 0) }):Play()
	anchors[key] = anchorPart(key .. "_Target", lm.Target)
end

local function attachFeet(char: Model)
	local hrp = char:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if not hrp then
		return
	end
	feet = UI.new("Attachment", { Name = "GuideFeet", Position = Vector3.new(0, -2.3, 0), Parent = hrp })
	beam.Attachment0 = feet
end

-- A window (any panel with a "Pop" scale: shop, store, inventory...) is open: the banner would cover its title.
local function windowOpen(): boolean
	for _, gui in player.PlayerGui:GetChildren() do
		local root = gui:FindFirstChild("Root")
		if root and gui ~= banner:FindFirstAncestorOfClass("ScreenGui") then
			for _, f in root:GetChildren() do
				if f:IsA("GuiObject") and f.Visible and f:FindFirstChild("Pop") then
					return true
				end
			end
		end
	end
	return false
end

local function refresh()
	local s = State.get()
	step = nil
	if s then
		for _, st in WaypointConfig.Tutorial do
			if not st.Done(s) then
				step = st
				break
			end
		end
	end
	banner.Visible = step ~= nil and not windowOpen()
	beam.Enabled = step ~= nil
	if step then
		banner.Text = step.Text
		hint.Text = (step.Hint or ""):gsub("{Click}", CLICK):gsub("{hold}", if CLICK == "Tap" then "hold the screen" else "hold click")
		local target = anchors[step.Landmark]
		beam.Attachment1 = target:FindFirstChildOfClass("Attachment") or UI.new("Attachment", { Parent = target })
	end
end

function WaypointController.Init()
	folder = UI.new("Folder", { Name = "Waypoints", Parent = workspace })
	for key, lm in WaypointConfig.Landmarks do
		landmarkSign(key, lm)
	end

	beam = UI.new("Beam", {
		Name = "TutorialGuide",
		Texture = WaypointConfig.GuideTexture,
		TextureMode = Enum.TextureMode.Static,
		TextureLength = 5, -- studs per chevron pair
		TextureSpeed = 1.2,
		Width0 = 4,
		Width1 = 4,
		FaceCamera = true,
		LightInfluence = 0,
		Brightness = 2,
		Segments = 1,
		Transparency = NumberSequence.new(0.05),
		Enabled = false,
		Parent = folder,
	})

	local _, root = UI.screen("TutorialUI", 4)
	banner = UI.label({
		Name = "Banner",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 12),
		Size = UDim2.fromOffset(900, 80),
		Text = "",
		Font = F.Title,
		TextSize = 56,
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		Parent = root,
	})
	-- the "how" line; a child of the banner so it shows, hides and bobs with it
	hint = UI.label({
		Name = "Hint",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, 2),
		Size = UDim2.fromOffset(760, 92), -- up to three lines at 24 (touch wording is longer)
		Text = "",
		Font = F.Title,
		TextSize = 24,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = banner,
	})
	local outline = banner:FindFirstChild("TextOutline") :: UIStroke?
	if outline then
		outline.Thickness = 6
	end
	-- quick-travel column on the right edge; the server validates and moves the player
	-- touch screens: pinned to the top and a bit smaller, clear of the jump button bottom-right
	local touch = CLICK == "Tap"
	local travel = UI.new("Frame", {
		Name = "Travel",
		AnchorPoint = Vector2.new(1, if touch then 0 else 0.5),
		Position = if touch then UDim2.new(1, -12, 0, 10) else UDim2.new(1, -20, 0.5, 0),
		Size = UDim2.fromOffset(76, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		Parent = root,
	}, {
		UI.new("UIListLayout", { Padding = UDim.new(0, if touch then 12 else 22), SortOrder = Enum.SortOrder.LayoutOrder }),
		UI.new("UIScale", { Scale = if touch then 0.8 else 1 }),
	})
	for i, d in WaypointConfig.Travel do
		local b = UI.button({ Name = d.Key .. "Travel", LayoutOrder = i, Size = UDim2.fromOffset(76, 76), BackgroundColor3 = C.Secondary, Text = "", Parent = travel }, function()
			Remotes.Travel:FireServer(d.Key)
		end)
		UI.new("ImageLabel", { BackgroundTransparency = 1, Image = d.Icon, ScaleType = Enum.ScaleType.Fit, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.8, 0.8), Parent = b })
		UI.label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 12), Size = UDim2.new(1, 24, 0, 22), Text = d.Label:upper(), Font = F.Title, TextSize = 18, TextXAlignment = Enum.TextXAlignment.Center, Parent = b })
	end

	local bob = UI.new("UIScale", { Parent = banner })
	TweenService:Create(bob, TweenInfo.new(0.9, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.06 }):Play()
end

function WaypointController.Start()
	player.CharacterAdded:Connect(attachFeet)
	if player.Character then
		task.spawn(attachFeet, player.Character)
	end
	State.changed:Connect(refresh)
	refresh()
	task.spawn(function()
		while true do
			task.wait(0.25)
			banner.Visible = step ~= nil and not windowOpen()
		end
	end)
end

return WaypointController
