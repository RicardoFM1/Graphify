--!strict
-- Single list of every remote. The server creates them under ReplicatedStorage.Remotes;
-- clients only look them up. Add a name here before using it anywhere.

return table.freeze({
	Events = table.freeze({
		-- client -> server
		"FishingCast", -- ()
		"FishingHook", -- ()
		"FishingReelResult", -- (success: boolean)
		"FishingCancel", -- ()
		"EquipBait", -- (baitId: string, "" = none)
		"EquipRod", -- (rodId: string)
		"ShopBuy", -- (kind: "Rod" | "Bait", id: string)
		-- server -> client
		"FishingState", -- ({ State: string, ... })
		"ProfileChanged", -- (snapshot)
		"Notify", -- (text: string, kind: string)
	}),
	Functions = table.freeze({
		"GetProfile", -- client-safe snapshot of the caller's own profile
	}),
})
