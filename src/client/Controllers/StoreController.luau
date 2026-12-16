--!strict
-- Robux store window (references/UI/Shop_Robux.jpg): big title over the frame, red X, a tab
-- rail on the left (Coins, Passes) and a scrolling grid of cards. Buying only opens Roblox's
-- purchase prompt; StoreService grants products and passes on the server.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage.Shared.Config
local StoreConfig = require(Config.StoreConfig)
local UIConfig = require(Config.UIConfig)
local UI = require(script.Parent.Parent.UI)
local HudController = require(script.Parent.HudController)

local C, F = UI.Colors, UI.Fonts
local player = Players.LocalPlayer

local StoreController = {}
local panel: Frame
local content: ScrollingFrame
local tabButtons: { [string]: TextButton } = {}
local tab = "Coins"
local prices: { [number]: number } = {} -- id -> real Robux price, fetched once

-- Real price once the product/pass exists; the config value until then.
local function price(id: number, fallback: number, kind: Enum.InfoType): number
	if id == 0 then
		return fallback
	end
	if prices[id] == nil then
		local ok, info = pcall(MarketplaceService.GetProductInfo, MarketplaceService, id, kind)
		prices[id] = if ok and info and info.PriceInRobux then info.PriceInRobux else fallback
	end
	return prices[id]
end

local function card(order: number, parent: Instance): Frame
	return UI.new("Frame", { LayoutOrder = order, BackgroundColor3 = C.StoreCard, Parent = parent }, {
		UI.corner(16),
		UI.stroke(C.StoreEdge, 3),
		UI.new("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 215, 240)) }),
	})
end

local function buyButton(parent: Instance, text: string, color: Color3, onClick: () -> ()): TextButton
	return UI.button({
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -10),
		Size = UDim2.new(1, -20, 0, 44),
		BackgroundColor3 = color,
		Text = text,
		TextSize = 20,
		Parent = parent,
	}, onClick)
end

local function section(order: number, title: string, cell: Vector2): Frame
	local s = UI.new("Frame", { LayoutOrder = order, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = content })
	UI.label({ Size = UDim2.new(1, 0, 0, 40), Text = title, Font = F.Title, TextSize = 28, Parent = s })
	local grid = UI.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 46), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = s }, {
		UI.new("UIGridLayout", { CellSize = UDim2.fromOffset(cell.X, cell.Y), CellPadding = UDim2.fromOffset(14, 14), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	return grid
end

local function soon()
	HudController.toast("Coming soon!", "Info")
end

local function renderCoins()
	local grid = section(1, "Coin Packs", Vector2.new(170, 214))
	for i, pack in StoreConfig.CoinPacks do
		local c = card(i, grid)
		-- more coins stacked for bigger packs
		for k = 1, i do
			UI.coin({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, (k - (i + 1) / 2) * 22, 0, 62 - k * 3), Size = UDim2.fromOffset(70, 70), ZIndex = 1 + k, Parent = c })
		end
		UI.label({ Position = UDim2.fromOffset(0, 106), Size = UDim2.new(1, 0, 0, 30), Text = "+" .. UI.formatNumber(pack.Coins), Font = F.Title, TextSize = 26, TextColor3 = C.Coin, TextXAlignment = Enum.TextXAlignment.Center, Parent = c })
		UI.label({ Position = UDim2.fromOffset(0, 136), Size = UDim2.new(1, 0, 0, 20), Text = pack.Name, Font = F.Bold, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Center, Parent = c })
		local text = if pack.Id == 0 then "SOON" else `R$ {price(pack.Id, pack.Robux, Enum.InfoType.Product)}`
		buyButton(c, text, if pack.Id == 0 then C.Stroke else C.Success, function()
			if pack.Id == 0 then
				return soon()
			end
			MarketplaceService:PromptProductPurchase(player, pack.Id)
		end)
	end
end

local function renderPasses()
	local grid = section(1, "Game Passes", Vector2.new(260, 250))
	local order = 0
	for key, pass in StoreConfig.Passes do
		order += 1
		local c = card(order, grid)
		local owned = player:GetAttribute("Pass_" .. key) == true
		local badge = UI.new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(84, 84), Parent = c })
		UI.coin({ Size = UDim2.fromScale(1, 1), Parent = badge })
		UI.label({ AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, 10, 1, 4), Size = UDim2.fromOffset(56, 34), Text = `{pass.Multiplier}x`, Font = F.Title, TextSize = 30, TextXAlignment = Enum.TextXAlignment.Right, Parent = badge })
		UI.label({ Position = UDim2.fromOffset(0, 100), Size = UDim2.new(1, 0, 0, 30), Text = pass.Name, Font = F.Title, TextSize = 26, TextXAlignment = Enum.TextXAlignment.Center, Parent = c })
		UI.label({ Position = UDim2.fromOffset(14, 132), Size = UDim2.new(1, -28, 0, 48), Text = pass.Description, Font = F.Bold, TextSize = 15, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Top, Parent = c })
		local text = if owned then "OWNED" elseif pass.Id == 0 then "SOON" else `R$ {price(pass.Id, pass.Robux, Enum.InfoType.GamePass)}`
		buyButton(c, text, if owned then C.Secondary elseif pass.Id == 0 then C.Stroke else C.Success, function()
			if owned then
				return
			elseif pass.Id == 0 then
				return soon()
			end
			MarketplaceService:PromptGamePassPurchase(player, pass.Id)
		end)
	end
end

local function render()
	for _, c in content:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	for name, b in tabButtons do
		UI.setButtonColor(b, if name == tab then C.StoreCard else C.StoreRail)
	end
	if tab == "Coins" then
		renderCoins()
	else
		renderPasses()
	end
end

function StoreController.close()
	UI.popClose(panel)
end

function StoreController.open(which: string?)
	tab = which or tab
	render()
	UI.popOpen(panel, 90) -- the title and X stick out of the frame
end

function StoreController.Init()
	local _, root = UI.screen("StoreUI", 8)

	-- HUD button, fourth in the left column (Inventory, Bestiary, Top, Store)
	local b = UI.button({
		Name = "StoreButton",
		Position = UDim2.fromOffset(24, 90 + 3 * 92),
		Size = UDim2.fromOffset(76, 76),
		BackgroundColor3 = C.Success,
		Text = "",
		Parent = root,
	}, function()
		if panel.Visible then
			StoreController.close()
		else
			StoreController.open()
		end
	end)
	UI.coin({ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.78, 0.78), Parent = b })
	UI.label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 10), Size = UDim2.new(1, 28, 0, 20), Text = "STORE", Font = F.Title, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Center, Parent = b })

	panel, content, tabButtons = UI.window({
		Name = "Store",
		Title = "Store",
		Icon = UIConfig.Icons.Coin,
		Size = Vector2.new(780, 500),
		Parent = root,
		Tabs = { { Name = "Coins", Icon = UIConfig.Icons.Coin }, { Name = "Passes", Icon = UIConfig.Icons.Coin, Badge = "2x" } },
		OnTab = function(name)
			tab = name
			render()
		end,
		OnClose = StoreController.close,
	})
end

function StoreController.Start()
	-- a pass bought (or detected on join) flips its card to OWNED
	player.AttributeChanged:Connect(function(name)
		if name:sub(1, 5) == "Pass_" and panel.Visible then
			render()
		end
	end)
end

return StoreController
