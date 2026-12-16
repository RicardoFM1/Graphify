--!strict
-- The only place Cash changes (CLAUDE.md §9). Amounts always come from server config,
-- never from the client. Balances are clamped to [0, MaxCash].

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EconomyConfig = require(ReplicatedStorage.Shared.Config.EconomyConfig)
local StoreConfig = require(ReplicatedStorage.Shared.Config.StoreConfig)
local PlayerDataService = require(script.Parent.PlayerDataService)

local EconomyService = {}

local function validAmount(amount: number): boolean
	return amount == amount and amount >= 0 and amount < math.huge and amount == math.floor(amount)
end

function EconomyService.getCash(player: Player): number
	local profile = PlayerDataService.get(player)
	return if profile then profile.Data.Cash else 0
end

-- Adds a reward. Returns the amount actually added (0 if no profile).
-- Catch and battle rewards are multiplied by the 2x Coins game pass (attribute set by StoreService).
function EconomyService.reward(player: Player, amount: number, reason: string): number
	assert(validAmount(amount), `bad reward amount {amount} ({reason})`)
	if (reason == "catch" or reason == "battle") and player:GetAttribute("Pass_DoubleCoins") then
		amount *= StoreConfig.Passes.DoubleCoins.Multiplier
	end
	local profile = PlayerDataService.get(player)
	if not profile then
		return 0
	end
	local d = profile.Data
	local before = d.Cash
	d.Cash = math.min(EconomyConfig.MaxCash, d.Cash + amount)
	d.Stats.TotalCashEarned += d.Cash - before
	return d.Cash - before
end

-- Spends if the balance covers it. Check-and-subtract happens without yielding, so two
-- simultaneous purchases can't both pass the check.
function EconomyService.trySpend(player: Player, amount: number, reason: string): boolean
	assert(validAmount(amount), `bad spend amount {amount} ({reason})`)
	local profile = PlayerDataService.get(player)
	if not profile or profile.Data.Cash < amount then
		return false
	end
	profile.Data.Cash -= amount
	return true
end

return EconomyService
