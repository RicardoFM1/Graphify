--!strict
-- Creates every remote from Shared.RemoteList and wraps handlers with
-- argument type checks and a per-player rate limit. Services never touch
-- RemoteEvent/RemoteFunction instances directly.
--
--   Remotes.onEvent("Name", { args = {"string", "number"}, rate = 4 }, function(player, a, b) end)
--   Remotes.onInvoke("Name", { args = {}, rate = 2 }, function(player) return value end)
--   Remotes.fire("Name", player, ...)  /  Remotes.fireAll("Name", ...)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteList = require(ReplicatedStorage.Shared.RemoteList)
local RateLimiter = require(script.Parent.RateLimiter)

type Options = { args: { string }, rate: number, burst: number? }

local Remotes = {}

local folder = Instance.new("Folder")
folder.Name = "Remotes"

local events: { [string]: RemoteEvent } = {}
local functions: { [string]: RemoteFunction } = {}
local limiters: { RateLimiter.RateLimiter } = {}
local invokeBound: { [string]: boolean } = {}

for _, name in RemoteList.Events do
	local r = Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = folder
	r.OnServerEvent:Connect(function() end) -- server->client-only events would otherwise queue whatever exploiters send
	events[name] = r
end
for _, name in RemoteList.Functions do
	local r = Instance.new("RemoteFunction")
	r.Name = name
	r.Parent = folder
	functions[name] = r
end
folder.Parent = ReplicatedStorage

Players.PlayerRemoving:Connect(function(player)
	for _, limiter in limiters do
		limiter:forget(player)
	end
end)

-- Exact arity and typeof() match; numbers must be finite (NaN/inf are common exploit payloads).
local function argsValid(expected: { string }, ...: any): boolean
	if select("#", ...) ~= #expected then
		return false
	end
	for i, t in expected do
		local v = select(i, ...)
		if typeof(v) ~= t then
			return false
		end
		if t == "number" and (v ~= v or v == math.huge or v == -math.huge) then
			return false
		end
	end
	return true
end

local function guard(name: string, opts: Options, player: Player, ...: any): boolean
	if not argsValid(opts.args, ...) then
		warn(`[Remotes] {player.Name} sent invalid args to {name}`)
		return false
	end
	return true
end

function Remotes.onEvent(name: string, opts: Options, handler: (Player, ...any) -> ())
	local remote = events[name]
	assert(remote, `Remote event '{name}' is not in RemoteList`)
	local limiter = RateLimiter.new(opts.rate, opts.burst)
	table.insert(limiters, limiter)
	remote.OnServerEvent:Connect(function(player, ...)
		if not limiter:allow(player) then
			return -- silently drop spam; logging every dropped packet would itself be spam
		end
		if guard(name, opts, player, ...) then
			handler(player, ...)
		end
	end)
end

-- Rejected calls return nil, so client code must handle a nil result.
function Remotes.onInvoke(name: string, opts: Options, handler: (Player, ...any) -> any)
	local remote = functions[name]
	assert(remote, `Remote function '{name}' is not in RemoteList`)
	assert(not invokeBound[name], `Remote function '{name}' already has a handler`) -- OnServerInvoke can't be read back
	invokeBound[name] = true
	local limiter = RateLimiter.new(opts.rate, opts.burst)
	table.insert(limiters, limiter)
	remote.OnServerInvoke = function(player, ...)
		if not limiter:allow(player) or not guard(name, opts, player, ...) then
			return nil
		end
		return handler(player, ...)
	end
end

function Remotes.fire(name: string, player: Player, ...: any)
	local remote = events[name]
	assert(remote, `Remote event '{name}' is not in RemoteList`)
	remote:FireClient(player, ...)
end

function Remotes.fireAll(name: string, ...: any)
	local remote = events[name]
	assert(remote, `Remote event '{name}' is not in RemoteList`)
	remote:FireAllClients(...)
end

Remotes._argsValid = argsValid -- exposed for tests

return Remotes
