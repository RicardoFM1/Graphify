--!strict
-- Leaderboard (TASKS A-01): top players in this server by Stats.TotalCatches, served to the
-- client's leaderboard panel through GetLeaderboard.
-- shortcut: session-only (players in this server), per A-01's MVP scope; move to an OrderedDataStore for a global board.

local Players = game:GetService("Players")

local Remotes = require(script.Parent.Parent.Systems.Remotes)
local PlayerDataService = require(script.Parent.PlayerDataService)

local TOP = 10

local LeaderboardService = {}

local function top(caller: Player): { { Name: string, Catches: number, IsYou: boolean } }
	local list = {}
	for _, p in Players:GetPlayers() do
		local profile = PlayerDataService.get(p)
		if profile then
			table.insert(list, { Name = p.DisplayName, Catches = profile.Data.Stats.TotalCatches, IsYou = p == caller })
		end
	end
	table.sort(list, function(a, b)
		if a.Catches ~= b.Catches then
			return a.Catches > b.Catches
		end
		return a.Name < b.Name
	end)
	while #list > TOP do
		table.remove(list)
	end
	return list
end

function LeaderboardService.Init()
	Remotes.onInvoke("GetLeaderboard", { args = {}, rate = 1, burst = 3 }, top)
end

return LeaderboardService
