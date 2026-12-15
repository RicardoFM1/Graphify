--!strict
-- Inventory (owned vehicles only) and Bestiary (whole catalog, undiscovered as "???"), CLAUDE.md §8 / §8.1 / §16.
-- Opened from the HUD buttons or the garage turntable prompt (garage = inventory until the 3D view, TASKS V-05).
-- Vehicle display data comes from the server's GetCatalog view; this controller decides nothing.

local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage.Shared.Config
local RarityConfig = require(Config.RarityConfig)
local RegionConfig = require(Config.RegionConfig)
local UIConfig = require(Config.UIConfig)
local UI = require(script.Parent.Parent.UI)
local State = require(script.Parent.Parent.State)

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local C, F = UI.Colors, UI.Fonts

local STAT_ORDER = { "Health", "Damage", "Speed", "Handling" }
local STAT_COLORS = { Health = C.Success, Damage = C.Danger, Speed = C.Secondary, Handling = C.Special }

local InventoryController = {}

local panel: Frame
local titleLabel: TextLabel
local tabButtons: { [string]: TextButton } = {}
local filterButton: TextButton
local grid: ScrollingFrame
local detail: Frame

local tab = "Inventory" -- or "Bestiary"
local rarityFilter = 0 -- 0 = all, else RarityConfig order
local selected: string? = nil -- VehicleId (inventory) or "#<Order>" (bestiary)
local catalog: { any }? = nil
local catalogKey = -1 -- Stats.TotalCatches the catalog was fetched at
local fetching = false

-- Data -------------------------------------------------------------------------

local function rarityOf(id: string)
	return RarityConfig.ById[id] or RarityConfig.List[1]
end

local function entryById(id: string): any
	for _, e in catalog or {} do
		if e.Id == id then
			return e
		end
	end
	return nil
end

local render: () -> ()

-- Refetch when a catch happened since the last fetch (new discoveries / counts).
local function refreshCatalog()
	local s = State.get()
	if not s or fetching or s.Stats.TotalCatches == catalogKey then
		return
	end
	fetching = true
	task.spawn(function()
		local ok, view = pcall(function()
			return Remotes:WaitForChild("GetCatalog"):InvokeServer()
		end)
		fetching = false
		if ok and view then
			catalog = view
			catalogKey = s.Stats.TotalCatches
			if panel.Visible then
				render()
			end
		end
	end)
end

-- Owned vehicles grouped by VehicleId: { def, count, uids, equippedUid }
local function ownedGroups(s: any): { any }
	local groups: { [string]: any } = {}
	for uid, inst in s.Vehicles do
		local def = entryById(inst.VehicleId)
		if def then
			local g = groups[inst.VehicleId]
			if not g then
				g = { def = def, count = 0, uids = {}, equippedUid = nil }
				groups[inst.VehicleId] = g
			end
			g.count += 1
			table.insert(g.uids, uid)
			if s.EquippedVehicle == uid then
				g.equippedUid = uid
			end
		end
	end
	local list = {}
	for _, g in groups do
		if rarityFilter == 0 or rarityOf(g.def.Rarity).Order == rarityFilter then
			table.insert(list, g)
		end
	end
	table.sort(list, function(a, b)
		local ra, rb = rarityOf(a.def.Rarity).Order, rarityOf(b.def.Rarity).Order
		if ra ~= rb then
			return ra > rb
		end
		return a.def.Name < b.def.Name
	end)
	return list
end

-- Widgets ------------------------------------------------------------------------

local function clear(f: Instance)
	for _, c in f:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end

-- Card art: vehicle icon (an rbxassetid emblem) or a text emblem; "?" = dark silhouette for undiscovered.
local function card(parent: Instance, order: number, rarityId: string, title: string, emblem: string, badge: string?, tag: string?, isSel: boolean, onClick: () -> ())
	local rc = rarityOf(rarityId).Color
	local b = UI.new("TextButton", {
		LayoutOrder = order,
		AutoButtonColor = false,
		Text = "",
		BackgroundColor3 = if isSel then C.Panel else C.PanelDark,
		Parent = parent,
	}, { UI.corner(12), UI.stroke(rc, if isSel then 4 else 2) })
	b.Activated:Connect(onClick)
	local unknown = emblem == "?" -- dark silhouette; only the rarity colour hints at it
	local art = UI.new("Frame", { BackgroundColor3 = if unknown then C.Background else rc, Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -20, 0, 92), Parent = b }, { UI.corner(10) })
	if emblem:match("^rbxassetid://") then
		UI.new("ImageLabel", { BackgroundTransparency = 1, Image = emblem, ScaleType = Enum.ScaleType.Fit, Size = UDim2.fromScale(1, 1), Parent = art })
	else
		UI.label({ Size = UDim2.fromScale(1, 1), Text = emblem, Font = F.Title, TextSize = if unknown then 48 else 20, TextColor3 = if unknown then rc else C.Background, TextXAlignment = Enum.TextXAlignment.Center, Parent = art })
	end
	if badge then
		UI.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 4), Size = UDim2.fromOffset(60, 22), Text = badge, Font = F.Title, TextSize = 18, TextColor3 = C.Text, TextXAlignment = Enum.TextXAlignment.Right, TextStrokeTransparency = 0.4, Parent = art })
	end
	if tag then
		UI.label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -4), Size = UDim2.fromOffset(110, 18), BackgroundTransparency = 0, BackgroundColor3 = C.Success, Text = tag, Font = F.Bold, TextSize = 11, TextColor3 = C.Background, TextXAlignment = Enum.TextXAlignment.Center, Parent = art })
	end
	UI.label({ Position = UDim2.fromOffset(10, 108), Size = UDim2.new(1, -20, 0, 22), Text = title, Font = F.Title, TextSize = 16, TextTruncate = Enum.TextTruncate.AtEnd, Parent = b })
	UI.label({ Position = UDim2.fromOffset(10, 132), Size = UDim2.new(1, -20, 0, 16), Text = rarityOf(rarityId).DisplayName:upper(), Font = F.Bold, TextSize = 11, TextColor3 = rc, Parent = b })
	return b
end

local function gridSection(order: number, header: string?): Frame
	if header then
		UI.label({ LayoutOrder = order, Size = UDim2.new(1, 0, 0, 28), Text = header, Font = F.Title, TextSize = 18, TextColor3 = C.Primary, RichText = true, Parent = grid })
	end
	return UI.new("Frame", {
		LayoutOrder = order + 1,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -8, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = grid,
	}, { UI.new("UIGridLayout", { CellSize = UDim2.fromOffset(138, 156), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }) })
end

local function progressBar(parent: Instance, y: number, label: string, have: number, total: number)
	UI.label({ Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 18), Text = `{label}  <b>{have}/{total}</b>`, RichText = true, TextSize = 13, Parent = parent })
	local track = UI.new("Frame", { BackgroundColor3 = C.Stroke, Position = UDim2.fromOffset(0, y + 22), Size = UDim2.new(1, 0, 0, 8), Parent = parent }, { UI.corner(4) })
	UI.new("Frame", { BackgroundColor3 = C.Primary, Size = UDim2.fromScale(if total > 0 then have / total else 0, 1), Parent = track }, { UI.corner(4) })
end

local function detailStats(y: number, stats: any): number
	for _, name in STAT_ORDER do
		local v = stats[name]
		UI.label({ Position = UDim2.fromOffset(0, y), Size = UDim2.fromOffset(90, 20), Text = name, TextSize = 13, TextColor3 = C.Muted, Parent = detail })
		UI.label({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, y), Size = UDim2.fromOffset(60, 20), Text = UI.formatNumber(v), Font = F.Bold, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right, Parent = detail })
		local track = UI.new("Frame", { BackgroundColor3 = C.Stroke, Position = UDim2.fromOffset(90, y + 7), Size = UDim2.new(1, -160, 0, 6), Parent = detail }, { UI.corner(3) })
		UI.new("Frame", { BackgroundColor3 = STAT_COLORS[name], Size = UDim2.fromScale(math.clamp(v / UIConfig.StatBarMax[name], 0.04, 1), 1), Parent = track }, { UI.corner(3) })
		y += 26
	end
	return y
end

local function detailHeader(name: string, rarityId: string, sub: string): number
	local r = rarityOf(rarityId)
	UI.label({ Size = UDim2.new(1, 0, 0, 32), Text = name, Font = F.Title, TextSize = 26, TextTruncate = Enum.TextTruncate.AtEnd, Parent = detail })
	UI.label({ Position = UDim2.fromOffset(0, 36), Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X, BackgroundTransparency = 0, BackgroundColor3 = r.Color, Text = `  {r.DisplayName:upper()}  `, Font = F.Bold, TextSize = 12, TextColor3 = C.Background, Parent = detail })
	UI.label({ Position = UDim2.fromOffset(0, 64), Size = UDim2.new(1, 0, 0, 18), Text = sub, TextSize = 13, TextColor3 = C.Muted, Parent = detail })
	return 92
end

local function actionButton(y: number, text: string, color: Color3, enabled: boolean, onClick: () -> ())
	local b = UI.button({ Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = if enabled then color else C.Stroke, Text = text, TextSize = 17, Parent = detail }, onClick)
	b.Active = enabled
end

-- Views ------------------------------------------------------------------------

local function renderInventoryDetail(s: any, g: any?)
	clear(detail)
	if not g then
		UI.label({ Size = UDim2.fromScale(1, 1), Text = "Select a vehicle", TextColor3 = C.Muted, TextXAlignment = Enum.TextXAlignment.Center, Parent = detail })
		return
	end
	local def = g.def
	local y = detailHeader(def.Name, def.Rarity, `{def.Category} · {def.Region}`)
	UI.label({ Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 40), Text = def.Description, TextSize = 13, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Parent = detail })
	y = detailStats(y + 48, def.Stats)
	UI.label({ Position = UDim2.fromOffset(0, y + 4), Size = UDim2.new(1, 0, 0, 20), Text = `Owned <b>x{g.count}</b>   ·   Sells for <b>{UI.formatNumber(def.SellValue)}</b> coins`, RichText = true, TextSize = 14, Parent = detail })
	y += 34
	if g.equippedUid then
		actionButton(y, "Unequip", C.Secondary, true, function()
			Remotes.EquipVehicle:FireServer("")
		end)
	else
		actionButton(y, "Equip", C.Success, true, function()
			Remotes.EquipVehicle:FireServer(g.uids[1])
		end)
	end
	-- sell a copy that isn't equipped; the server re-checks ownership and equip state
	local sellUid: string? = nil
	for _, uid in g.uids do
		if uid ~= g.equippedUid then
			sellUid = uid
			break
		end
	end
	actionButton(y + 52, if sellUid then `Sell one · 💰 {UI.formatNumber(def.SellValue)}` else "Equipped (can't sell)", C.Danger, sellUid ~= nil, function()
		if sellUid then
			Remotes.SellVehicle:FireServer(sellUid)
		end
	end)
end

local function renderInventory(s: any)
	local groups = ownedGroups(s)
	local section = gridSection(0, nil)
	local sel: any = nil
	for i, g in groups do
		if g.def.Id == selected then
			sel = g
		end
		card(section, i, g.def.Rarity, g.def.Name, if g.def.Icon and g.def.Icon ~= "" then g.def.Icon else g.def.Category:upper(), `x{g.count}`, if g.equippedUid then "EQUIPPED" else nil, g.def.Id == selected, function()
			selected = g.def.Id
			render()
		end)
	end
	if #groups == 0 then
		UI.label({ LayoutOrder = 5, Size = UDim2.new(1, 0, 0, 60), Text = if next(s.Vehicles) then "No vehicles of this rarity." else "No vehicles yet. Go fish one out of the oil lake!", TextColor3 = C.Muted, TextXAlignment = Enum.TextXAlignment.Center, Parent = grid })
	end
	renderInventoryDetail(s, sel)
end

local function renderBestiaryDetail(e: any?)
	clear(detail)
	local list = catalog or {}
	local total, have = #list, 0
	for _, x in list do
		if x.Discovered then
			have += 1
		end
	end
	if not e then
		UI.label({ Size = UDim2.new(1, 0, 0, 32), Text = "Collection", Font = F.Title, TextSize = 26, Parent = detail })
		progressBar(detail, 44, "All regions", have, total)
		local y = 92
		for _, region in RegionConfig.List do
			local rt, rh = 0, 0
			for _, x in list do
				if x.RegionId == region.Id then
					rt += 1
					rh += if x.Discovered then 1 else 0
				end
			end
			progressBar(detail, y, region.DisplayName, rh, rt)
			y += 44
		end
		UI.label({ Position = UDim2.fromOffset(0, y + 8), Size = UDim2.new(1, 0, 0, 40), Text = "Select a card to see its details.", TextSize = 13, TextColor3 = C.Muted, TextWrapped = true, Parent = detail })
		return
	end
	if not e.Discovered then
		detailHeader("???", e.Rarity, `Found in {e.Region}`)
		UI.label({ Position = UDim2.fromOffset(0, 100), Size = UDim2.new(1, 0, 0, 60), Text = "Not discovered yet. Keep fishing to find it!", TextSize = 14, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Parent = detail })
		return
	end
	local y = detailHeader(e.Name, e.Rarity, `{e.Category} · {e.Region}`)
	UI.label({ Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, 0, 0, 40), Text = e.Description, TextSize = 13, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Parent = detail })
	y = detailStats(y + 48, e.Stats)
	UI.label({
		Position = UDim2.fromOffset(0, y + 6),
		Size = UDim2.new(1, 0, 0, 44),
		Text = `First caught <b>{os.date("%Y-%m-%d", e.FirstCaught)}</b><br/>Total caught <b>{UI.formatNumber(e.Count)}</b>`,
		RichText = true,
		TextSize = 14,
		TextYAlignment = Enum.TextYAlignment.Top,
		Parent = detail,
	})
end

local function renderBestiary()
	local list = catalog or {}
	local sel: any = nil
	local order = 0
	for _, region in RegionConfig.List do
		local rt, rh = 0, 0
		for _, e in list do
			if e.RegionId == region.Id then
				rt += 1
				rh += if e.Discovered then 1 else 0
			end
		end
		local section = gridSection(order, `{region.DisplayName}  <font color="#9AA4B2" size="15">{rh}/{rt}</font>`)
		for _, e in list do
			if e.RegionId == region.Id and (rarityFilter == 0 or rarityOf(e.Rarity).Order == rarityFilter) then
				local key = `#{e.Order}`
				if key == selected then
					sel = e
				end
				card(section, rarityOf(e.Rarity).Order * 100 + e.Order, e.Rarity, if e.Discovered then e.Name else "???", if not e.Discovered then "?" elseif e.Icon and e.Icon ~= "" then e.Icon else e.Category:upper(), if e.Discovered then `x{e.Count}` else nil, nil, key == selected, function()
					selected = if selected == key then nil else key
					render()
				end)
			end
		end
		order += 2
	end
	renderBestiaryDetail(sel)
end

function render()
	clear(grid)
	local s = State.get()
	titleLabel.Text = tab
	for name, b in tabButtons do
		UI.setButtonColor(b, if name == tab then C.Background else C.PrimaryDark)
		b.TextColor3 = if name == tab then C.Primary else C.ButtonText
	end
	filterButton.Text = if rarityFilter == 0 then "All rarities" else RarityConfig.List[rarityFilter].DisplayName
	if not s or not catalog then
		clear(detail)
		UI.label({ Size = UDim2.new(1, 0, 0, 40), Text = "Loading…", TextColor3 = C.Muted, Parent = grid })
		refreshCatalog()
		return
	end
	if tab == "Inventory" then
		renderInventory(s)
	else
		renderBestiary()
	end
end

-- Open / close -------------------------------------------------------------------

function InventoryController.close()
	if panel.Visible then
		local scale = panel:FindFirstChild("Pop") :: UIScale
		UI.tween(scale, UIConfig.Tween.Fast, { Scale = 0.01 })
		task.delay(UIConfig.Tween.Fast, function()
			panel.Visible = false
		end)
	end
end

function InventoryController.open(which: string)
	if panel.Visible and tab == which then
		InventoryController.close()
		return
	end
	if tab ~= which then
		selected = nil
	end
	tab = which
	refreshCatalog()
	render()
	if not panel.Visible then
		panel.Visible = true
		local scale = panel:FindFirstChild("Pop") :: UIScale
		local fit = UI.fit(panel)
		scale.Scale = 0.6 * fit
		UI.tween(scale, UIConfig.Tween.Normal, { Scale = fit }, Enum.EasingStyle.Back)
	end
end

function InventoryController.Init()
	local _, root = UI.screen("InventoryUI", 7)

	-- HUD side buttons (left edge, below the cash pill)
	for i, spec in { { "Inventory", C.Secondary }, { "Bestiary", C.Special } } do
		local b = UI.button({
			Name = spec[1] .. "Button",
			Position = UDim2.fromOffset(24, 90 + (i - 1) * 92),
			Size = UDim2.fromOffset(76, 76),
			BackgroundColor3 = spec[2],
			Text = "",
			Parent = root,
		}, function()
			InventoryController.open(spec[1])
		end)
		UI.new("ImageLabel", { BackgroundTransparency = 1, Image = UIConfig.Icons[spec[1]], ScaleType = Enum.ScaleType.Fit, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.82, 0.82), Parent = b })
		UI.label({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 8), Size = UDim2.new(1, 12, 0, 18), Text = spec[1]:upper(), Font = F.Title, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Center, Parent = b })
	end

	panel = UI.panel({
		Name = "Collection",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(940, 580),
		Visible = false,
		Parent = root,
	})
	UI.new("UIScale", { Name = "Pop", Parent = panel })
	local header = UI.new("Frame", { BackgroundColor3 = C.Primary, Size = UDim2.new(1, 0, 0, 64), Parent = panel }, { UI.corner() })
	UI.new("Frame", { BackgroundColor3 = C.Primary, BorderSizePixel = 0, Position = UDim2.new(0, 0, 1, -14), Size = UDim2.new(1, 0, 0, 14), Parent = header })
	titleLabel = UI.label({ Position = UDim2.fromOffset(24, 0), Size = UDim2.fromOffset(220, 64), Font = F.Title, TextSize = 30, TextColor3 = C.Background, Parent = header })
	for i, name in { "Inventory", "Bestiary" } do
		tabButtons[name] = UI.button({
			Position = UDim2.fromOffset(250 + (i - 1) * 140, 12),
			Size = UDim2.fromOffset(130, 40),
			BackgroundColor3 = C.PrimaryDark,
			Text = name,
			TextSize = 17,
			Parent = header,
		}, function()
			InventoryController.open(name)
		end)
	end
	filterButton = UI.button({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -70, 0.5, 0),
		Size = UDim2.fromOffset(150, 40),
		BackgroundColor3 = C.Background,
		TextColor3 = C.Text,
		TextSize = 15,
		Parent = header,
	}, function()
		rarityFilter = (rarityFilter + 1) % (#RarityConfig.List + 1)
		render()
	end)
	UI.button({
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(44, 44),
		Radius = 999,
		BackgroundColor3 = C.Danger,
		TextColor3 = C.Text,
		Text = "X",
		TextSize = 22,
		Parent = header,
	}, InventoryController.close)

	grid = UI.new("ScrollingFrame", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(18, 78),
		Size = UDim2.new(1, -360, 1, -92),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 6,
		ScrollBarImageColor3 = C.Stroke,
		Parent = panel,
	}, { UI.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }), UI.new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4) }) })

	local side = UI.new("Frame", { BackgroundColor3 = C.PanelDark, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 78), Size = UDim2.new(0, 320, 1, -94), Parent = panel }, { UI.corner(12) })
	detail = UI.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 16), Size = UDim2.new(1, -32, 1, -32), Parent = side })
end

function InventoryController.Start()
	ProximityPromptService.PromptTriggered:Connect(function(prompt)
		if prompt:GetAttribute("Action") == "OpenGarage" then
			InventoryController.open("Inventory")
		end
	end)
	State.changed:Connect(function()
		refreshCatalog()
		if panel.Visible then
			render()
		end
	end)
	refreshCatalog()
end

return InventoryController
