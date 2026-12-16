--!strict
-- Single list of every remote. The server creates them under ReplicatedStorage.Remotes;
-- clients only look them up. Add a name here before using it anywhere.

return table.freeze({
	Events = table.freeze({
		-- client -> server
		"FishingCast", -- (power: number 0..1)
		"FishingHook", -- ()
		"FishingReelResult", -- (success: boolean)
		"FishingCancel", -- ()
		"EquipBait", -- (baitId: string, "" = none)
		"EquipRod", -- (rodId: string)
		"ShopBuy", -- (kind: "Rod" | "Bait", id: string)
		"EquipVehicle", -- (uid: string, "" = unequip)
		"SellVehicle", -- (uid: string)
		"BattleFire", -- ()
		"BattleLeave", -- ()
		"Travel", -- (key: string, WaypointConfig.Travel)
		-- server -> client
		"FishingState", -- ({ State: string, ... })
		"ProfileChanged", -- (snapshot)
		"Notify", -- (text: string, kind: string)
		"BattleState", -- ({ State = "Started" | "Health" | "Ended", ... })
	}),
	Functions = table.freeze({
		"GetProfile", -- client-safe snapshot of the caller's own profile
		"GetCatalog", -- bestiary view: full data only for vehicles the caller discovered
		"GetLeaderboard", -- top players in this server: { { Name, Catches, IsYou } }
	}),
})
