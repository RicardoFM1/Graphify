--!strict
-- The only module that talks to DataStoreService (CLAUDE.md §14).
-- Other services read and change `PlayerDataService.get(player).Data` in memory;
-- this service persists it on an autosave timer, on leave and on shutdown.
--
-- Stored record: { Version: number, Data: ProfileData, Lock: { JobId: string, Time: number }? }
-- Session lock: a server writes its JobId into Lock when it loads a profile and only
-- saves while it still owns the lock, so two servers never overwrite each other.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = ReplicatedStorage.Shared.Config
local EconomyConfig = require(Config.EconomyConfig)
local RodConfig = require(Config.RodConfig)
local RegionConfig = require(Config.RegionConfig)
local BaitConfig = require(Config.BaitConfig)
local Remotes = require(script.Parent.Parent.Systems.Remotes)

local STORE_NAME = "PlayerData"
local SCHEMA_VERSION = 1
local AUTOSAVE_INTERVAL = 60
local LOCK_TTL = 5 * 60 -- a lock older than this was left by a crashed server (autosave refreshes it)
local LOCK_WAIT_ATTEMPTS = 5 -- waits for another server to release before taking the lock over
local LOCK_WAIT_DELAY = 3
local RETRIES = 4
local JOB_ID = if game.JobId ~= "" then game.JobId else "studio"

-- Dictionary keys must be strings (vehicle uids too): DataStores reject mixed tables.
export type ProfileData = {
	Cash: number,
	Vehicles: { [string]: { VehicleId: string, ObtainedAt: number } },
	NextVehicleUid: number,
	EquippedVehicle: string?, -- vehicle uid
	Rods: { [string]: boolean },
	EquippedRod: string,
	Baits: { [string]: number }, -- counts; a used-up bait stays at 0 (never nil) so reconcile can't refill StarterBaits
	EquippedBait: string, -- "" = fishing without bait
	Upgrades: { [string]: number },
	UnlockedRegions: { [string]: boolean },
	Discoveries: { [string]: { FirstCaught: number, Count: number } }, -- VehicleId -> bestiary entry
	Stats: { TotalCatches: number, TotalCashEarned: number, BattlesWon: number },
	Receipts: { [string]: number }, -- Robux PurchaseId -> os.time() granted (StoreService)
}

export type Profile = {
	Data: ProfileData,
	Unsaved: boolean, -- true when DataStores are unreachable in Studio: play continues, nothing is written
	LockLost: boolean,
	Saving: boolean,
}

local function defaults(): ProfileData
	return {
		Cash = EconomyConfig.StartingCash,
		Vehicles = {},
		NextVehicleUid = 1,
		EquippedVehicle = nil,
		Rods = { [RodConfig.StarterRod] = true },
		EquippedRod = RodConfig.StarterRod,
		Baits = table.clone(BaitConfig.StarterBaits),
		EquippedBait = next(BaitConfig.StarterBaits) or "",
		Upgrades = {},
		UnlockedRegions = { [RegionConfig.StartingRegion] = true },
		Discoveries = {},
		Stats = { TotalCatches = 0, TotalCashEarned = 0, BattlesWon = 0 },
		Receipts = {},
	}
end

-- MIGRATIONS[n] turns version n data into version n + 1. Never edit an old entry.
local MIGRATIONS: { [number]: (any) -> any } = {}

local function reconcile(data: any, template: any)
	for k, v in template do
		if data[k] == nil then
			data[k] = if type(v) == "table" then table.clone(v) else v
		elseif type(v) == "table" and type(data[k]) == "table" then
			reconcile(data[k], v)
		end
	end
end

local PlayerDataService = {}

local store: DataStore? = nil
local profiles: { [Player]: Profile } = {}
local loadedCallbacks: { (Player, Profile) -> () } = {}
local inFlight = 0 -- saves in progress, including PlayerRemoving releases BindToClose must wait for

local function key(player: Player): string
	return "u_" .. player.UserId -- UserId keys let Roblox handle right-to-be-forgotten requests
end

local function retry<T>(label: string, fn: () -> T): (boolean, T | string)
	local lastErr = ""
	for attempt = 1, RETRIES do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		lastErr = tostring(result)
		warn(`[PlayerData] {label} failed (attempt {attempt}/{RETRIES}): {lastErr}`)
		if attempt < RETRIES then
			task.wait(2 ^ (attempt - 1))
		end
	end
	return false, lastErr
end

-- "ok" + record, "locked", "newer" (data from a newer schema: refuse rather than downgrade) or "error".
local function acquire(player: Player, force: boolean): (string, any)
	local status, record = "error", nil
	local ok = retry(`load {player.UserId}`, function()
		return (store :: DataStore):UpdateAsync(key(player), function(old)
			if old and old.Version and old.Version > SCHEMA_VERSION then
				status = "newer"
				return nil
			end
			local lock = old and old.Lock
			if lock and lock.JobId ~= JOB_ID and os.time() - lock.Time < LOCK_TTL and not force then
				status = "locked"
				return nil
			end
			local rec = old or { Version = SCHEMA_VERSION, Data = defaults() }
			rec.Lock = { JobId = JOB_ID, Time = os.time() }
			status, record = "ok", rec
			return rec
		end)
	end)
	if not ok then
		return "error", nil
	end
	return status, record
end

local function migrate(record: any): ProfileData
	local data = record.Data
	for v = record.Version or 1, SCHEMA_VERSION - 1 do
		data = MIGRATIONS[v](data)
	end
	reconcile(data, defaults())
	return data
end

local function save(player: Player, profile: Profile, release: boolean): boolean
	if profile.Unsaved or profile.LockLost or not store then
		return false
	end
	inFlight += 1 -- counted while queued too, so BindToClose never sees 0 between two saves
	while profile.Saving do -- one write at a time per profile, so a release is never followed by a stale lock refresh
		task.wait()
	end
	profile.Saving = true
	local owned = true
	local ok = retry(`save {player.UserId}`, function()
		return (store :: DataStore):UpdateAsync(key(player), function(old)
			if old and old.Lock and old.Lock.JobId ~= JOB_ID then
				owned = false
				return nil
			end
			return {
				Version = SCHEMA_VERSION,
				Data = profile.Data,
				Lock = if release then nil else { JobId = JOB_ID, Time = os.time() },
			}
		end)
	end)
	profile.Saving = false
	inFlight -= 1
	if not owned then
		profile.LockLost = true
		warn(`[PlayerData] {player.UserId}: session lock taken by another server; this server stops saving`)
		return false
	end
	return ok
end

local function onPlayerAdded(player: Player)
	local data: ProfileData?, unsaved = nil, false

	if store then
		local status, record
		for attempt = 1, LOCK_WAIT_ATTEMPTS + 1 do
			status, record = acquire(player, attempt > LOCK_WAIT_ATTEMPTS)
			if status ~= "locked" or not player.Parent then
				break
			end
			task.wait(LOCK_WAIT_DELAY)
		end
		if status == "ok" then
			data = migrate(record)
		elseif status == "newer" then
			player:Kick("Your data was saved by a newer game version. Please rejoin in a moment.")
			return
		end
	end

	if not data then
		if RunService:IsStudio() then
			warn(`[PlayerData] DataStore unavailable in Studio: {player.Name} gets a temporary profile that will NOT be saved`)
			data, unsaved = defaults(), true
		else
			player:Kick("Could not load your data. Please rejoin; your progress is safe.")
			return
		end
	end

	local profile: Profile = { Data = data :: ProfileData, Unsaved = unsaved, LockLost = false, Saving = false }
	if not player.Parent then -- left while loading: hand the lock back
		save(player, profile, true)
		return
	end
	profiles[player] = profile
	print(`[PlayerData] Loaded {player.Name} (cash {profile.Data.Cash}{if unsaved then ", unsaved" else ""})`)
	for _, cb in loadedCallbacks do
		task.spawn(cb, player, profile)
	end
end

local function onPlayerRemoving(player: Player)
	local profile = profiles[player]
	if profile then
		profiles[player] = nil
		save(player, profile, true)
	end
end

-- Client-safe copy of a player's own profile (the remote layer serializes it).
local function snapshot(player: Player): any
	local profile = profiles[player]
	if not profile then
		return nil
	end
	local d = profile.Data
	return {
		Cash = d.Cash,
		Vehicles = d.Vehicles,
		EquippedVehicle = d.EquippedVehicle,
		Rods = d.Rods,
		EquippedRod = d.EquippedRod,
		Baits = d.Baits,
		EquippedBait = d.EquippedBait,
		Upgrades = d.Upgrades,
		UnlockedRegions = d.UnlockedRegions,
		Discoveries = d.Discoveries,
		Stats = d.Stats,
	}
end

-- Public API ---------------------------------------------------------------

-- Call after changing profile data the client displays.
function PlayerDataService.push(player: Player)
	local s = snapshot(player)
	if s then
		Remotes.fire("ProfileChanged", player, s)
	end
end

function PlayerDataService.get(player: Player): Profile?
	return profiles[player]
end

-- Runs now for already-loaded players, and later for every new load.
function PlayerDataService.onLoaded(callback: (Player, Profile) -> ())
	table.insert(loadedCallbacks, callback)
	for player, profile in profiles do
		task.spawn(callback, player, profile)
	end
end

function PlayerDataService.save(player: Player): boolean
	local profile = profiles[player]
	return profile ~= nil and save(player, profile, false)
end

-- Lifecycle ----------------------------------------------------------------

function PlayerDataService.Init()
	local ok, result = pcall(DataStoreService.GetDataStore, DataStoreService, STORE_NAME)
	if ok then
		store = result
	else
		warn(`[PlayerData] GetDataStore failed: {result}`)
	end

	game:BindToClose(function()
		for player, profile in profiles do
			profiles[player] = nil
			task.spawn(save, player, profile, true)
		end
		task.wait() -- let every spawned save (and any PlayerRemoving save) register in inFlight
		local deadline = os.clock() + 25
		while inFlight > 0 and os.clock() < deadline do
			task.wait()
		end
	end)

	Remotes.onInvoke("GetProfile", { args = {}, rate = 2, burst = 5 }, snapshot)
end

function PlayerDataService.Start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	task.spawn(function()
		while true do
			task.wait(AUTOSAVE_INTERVAL)
			for player, profile in profiles do
				task.spawn(save, player, profile, false)
			end
		end
	end)
end

return PlayerDataService
