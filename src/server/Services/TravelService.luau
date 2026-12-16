--!strict
-- Quick travel to the main places (WaypointConfig.Travel). The client only names a destination;
-- the server checks it exists, the player is alive and not in a battle, then moves them.
-- Walking away from a cast line already cancels fishing (FishingService), so no extra hook here.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local WaypointConfig = require(ReplicatedStorage.Shared.Config.WaypointConfig)
local Remotes = require(script.Parent.Parent.Systems.Remotes)
local BattleService = require(script.Parent.BattleService)

local COOLDOWN = 3

local TravelService = {}
local byKey: { [string]: any } = {}
local last: { [Player]: number } = {}

local function travel(player: Player, key: string)
	local dest = byKey[key]
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not dest or not char or not hum or hum.Health <= 0 then
		return
	end
	if BattleService.inBattle(player) then
		return Remotes.fire("Notify", player, "Finish the battle first!", "Error")
	end
	local now = os.clock()
	if now - (last[player] or 0) < COOLDOWN then
		return
	end
	last[player] = now
	-- stand on the floor under the destination; the ray starts just above it so roofs and
	-- awnings over the spot (the shop front) are not mistaken for the ground
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { char }
	local hit = workspace:Raycast(dest.At + Vector3.new(0, 4, 0), Vector3.new(0, -20, 0), params)
	local ground = if hit then hit.Position else dest.At
	local pos = ground + Vector3.new(0, hum.HipHeight + 2, 0)
	char:PivotTo(CFrame.lookAt(pos, Vector3.new(dest.Face.X, pos.Y, dest.Face.Z)))
end

function TravelService.Init()
	for _, d in WaypointConfig.Travel do
		byKey[d.Key] = d
	end
	Remotes.onEvent("Travel", { args = { "string" }, rate = 1, burst = 2 }, travel)
	Players.PlayerRemoving:Connect(function(p)
		last[p] = nil
	end)
end

return TravelService
