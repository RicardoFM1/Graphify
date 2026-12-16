--!strict
-- Big "You caught <Name>" title at the top of the screen, the name in its rarity colour, with
-- "RARITY - 1/N" under it; N counts up like a roll. Shows only what the server sent in the
-- Success payload, and fades by itself so the player can cast again right away.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = ReplicatedStorage.Shared.Config
local RarityConfig = require(Config.RarityConfig)
local UIConfig = require(Config.UIConfig)
local UI = require(script.Parent.Parent.UI)
local Sfx = require(script.Parent.Parent.Sfx)

local C, F = UI.Colors, UI.Fonts

local CatchRevealController = {}

local HOLD = 3.5 -- seconds on screen
local COUNT_TIME = 0.9 -- odds counter roll-up

local root: Frame
local current: Frame? = nil
local spin: RBXScriptConnection? = nil

function CatchRevealController.hide()
	if spin then
		spin:Disconnect()
		spin = nil
	end
	local frame = current
	current = nil
	if frame then
		UI.tween(frame:FindFirstChild("Pop") :: UIScale, UIConfig.Tween.Fast, { Scale = 0.01 })
		task.delay(UIConfig.Tween.Fast, function()
			frame:Destroy()
		end)
	end
end

-- Returns the screen position of the "+coins" line, where the earned coins fly from.
function CatchRevealController.show(p: any): Vector2
	CatchRevealController.hide()
	local rarity = RarityConfig.ById[p.Rarity] or RarityConfig.List[1]
	Sfx.play(if UIConfig.Sounds["Catch" .. rarity.Id] then "Catch" .. rarity.Id else "Catch")
	local hex = rarity.Color:ToHex()

	local frame = UI.new("Frame", {
		Name = "CatchTitle",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.14),
		Size = UDim2.fromOffset(900, 150),
		BackgroundTransparency = 1,
		Parent = root,
	})
	current = frame
	local fit = UI.fit(frame)
	local pop = UI.new("UIScale", { Name = "Pop", Scale = 0.3 * fit, Parent = frame })
	UI.tween(pop, UIConfig.Tween.Slow, { Scale = fit }, Enum.EasingStyle.Back)

	local caught = UI.label({
		Name = "Caught",
		Size = UDim2.new(1, 0, 0, 72),
		RichText = true,
		Text = `You caught <font color="#{hex}">{p.Name}</font>{if p.IsNew then ' <font color="#FF5A5A">NEW!</font>' else ""}`,
		Font = F.Title,
		TextScaled = true, -- long names shrink to the frame instead of running into the side buttons
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = frame,
	})
	UI.new("UITextSizeConstraint", { MaxTextSize = 64, Parent = caught })
	local odds = UI.label({
		Name = "Odds",
		Position = UDim2.fromOffset(0, 74),
		Size = UDim2.new(1, 0, 0, 44),
		Text = `{rarity.DisplayName:upper()} - 1/1`,
		Font = F.Title,
		TextSize = 38,
		TextColor3 = rarity.Color,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = frame,
	})
	UI.label({
		Position = UDim2.fromOffset(0, 120),
		Size = UDim2.new(1, 0, 0, 26),
		Text = `+{UI.formatNumber(p.Cash)} coins`,
		Font = F.Title,
		TextSize = 22,
		TextColor3 = C.Success,
		TextXAlignment = Enum.TextXAlignment.Center,
		Parent = frame,
	})

	-- the roll: 1 -> N on a log curve, so the big digits arrive last
	local target = math.max(1, p.OneIn or 1)
	local t0 = os.clock()
	spin = RunService.RenderStepped:Connect(function()
		local k = math.min((os.clock() - t0) / COUNT_TIME, 1)
		odds.Text = `{rarity.DisplayName:upper()} - 1/{UI.formatNumber(math.floor(target ^ k + 0.5))}`
		if k >= 1 and spin then
			spin:Disconnect()
			spin = nil
		end
	end)

	task.delay(HOLD, function()
		if current == frame then
			CatchRevealController.hide()
		end
	end)
	-- the pop scale is still growing, so compute where the coin line settles instead of reading it:
	-- frame top at 14% of the root, line centre 133 design px below, times the frame's and root's scale
	local kr = (root:FindFirstChildOfClass("UIScale") :: UIScale).Scale
	return Vector2.new(root.AbsolutePosition.X + root.AbsoluteSize.X / 2, root.AbsolutePosition.Y + 0.14 * root.AbsoluteSize.Y + 133 * fit * kr)
end

function CatchRevealController.Init()
	local _, r = UI.screen("CatchReveal", 10)
	root = r
end

return CatchRevealController
