--!strict
-- Single list of every remote. The server creates them under ReplicatedStorage.Remotes;
-- clients only look them up. Add a name here before using it anywhere.

return table.freeze({
	Events = table.freeze({} :: { string }),
	Functions = table.freeze({
		"GetProfile", -- client-safe snapshot of the caller's own profile
	}),
})
