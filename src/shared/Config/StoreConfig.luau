--!strict
-- Robux store. Id = the Roblox developer product / game pass id from the Creator Dashboard;
-- 0 = not created yet: the card shows "SOON" and nothing can be bought. Robux is the display
-- price until the id is set; after that the real price comes from MarketplaceService.
-- Nothing random or luck-based is sold for Robux: those are regulated paid random items.

return table.freeze({
	CoinPacks = table.freeze({
		table.freeze({ Id = 3746566010, Coins = 1000, Robux = 25, Name = "Pocket Change" }),
		table.freeze({ Id = 3746566063, Coins = 5000, Robux = 99, Name = "Coin Bag" }),
		table.freeze({ Id = 3746566067, Coins = 15000, Robux = 249, Name = "Coin Chest" }),
		table.freeze({ Id = 3746566071, Coins = 50000, Robux = 699, Name = "Oil Baron" }),
	}),
	Passes = table.freeze({
		DoubleCoins = table.freeze({
			Id = 2124995444,
			Robux = 149,
			Name = "2x Coins",
			Description = "Double coins from every catch and battle win, forever.",
			Multiplier = 2, -- applied by EconomyService to "catch" and "battle" rewards
		}),
	}),
})
