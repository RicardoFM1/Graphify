--!strict
-- Robux purchases (StoreConfig). Coin packs are developer products granted in ProcessReceipt,
-- which records the receipt in the profile and returns PurchaseGranted only after that save
-- succeeds: Roblox retries anything else, so a purchase is never lost nor granted twice.
-- Game passes become a player attribute "Pass_<Key>" (server-set, read by EconomyService and UI).

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local StoreConfig = require(ReplicatedStorage.Shared.Config.StoreConfig)
local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)

local RECEIPT_TTL = 30 * 24 * 3600 -- Roblox stops retrying long before this; older ids are pruned

local StoreService = {}

local function packFor(productId: number): any?
	for _, pack in StoreConfig.CoinPacks do
		if pack.Id ~= 0 and pack.Id == productId then
			return pack
		end
	end
	return nil
end

local function processReceipt(info: any): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(info.PlayerId)
	local profile = player and PlayerDataService.get(player)
	local pack = packFor(info.ProductId)
	if not player or not profile or not pack then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- retried when they're back / config fixed
	end
	local receipts = profile.Data.Receipts
	if receipts[info.PurchaseId] then
		return Enum.ProductPurchaseDecision.PurchaseGranted -- already granted (a retry)
	end
	EconomyService.reward(player, pack.Coins, "robux")
	receipts[info.PurchaseId] = os.time()
	local now = os.time()
	for id, t in receipts do
		if now - t > RECEIPT_TTL then
			receipts[id] = nil
		end
	end
	-- If this save fails the coins stay in memory with the receipt marked, so a retry in this
	-- session grants nothing twice; if the server dies, neither was saved and the retry grants.
	if not PlayerDataService.save(player) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	PlayerDataService.push(player)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

local function refreshPasses(player: Player)
	for key, pass in StoreConfig.Passes do
		if pass.Id ~= 0 and not player:GetAttribute("Pass_" .. key) then
			local ok, owns = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, pass.Id)
			if ok and owns then
				player:SetAttribute("Pass_" .. key, true)
			end
		end
	end
end

function StoreService.Start()
	MarketplaceService.ProcessReceipt = processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if purchased then
			for key, pass in StoreConfig.Passes do
				if pass.Id ~= 0 and pass.Id == passId then
					player:SetAttribute("Pass_" .. key, true)
				end
			end
		end
	end)
	Players.PlayerAdded:Connect(refreshPasses)
	for _, p in Players:GetPlayers() do
		task.spawn(refreshPasses, p)
	end
end

return StoreService
