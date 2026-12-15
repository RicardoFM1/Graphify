--!strict
-- Owned vehicle instances and bestiary discoveries (CLAUDE.md §8, §8.1).
-- Definition (VehicleCatalog) × instance (profile.Vehicles[uid]) × equipped (profile.EquippedVehicle).
-- The client only names a uid; ownership, equip state and sell price are checked here.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RegionConfig = require(ReplicatedStorage.Shared.Config.RegionConfig)
local VehicleCatalog = require(script.Parent.Parent.Config.VehicleCatalog)
local Remotes = require(script.Parent.Parent.Systems.Remotes)
local PlayerDataService = require(script.Parent.PlayerDataService)
local EconomyService = require(script.Parent.EconomyService)
local VehicleService = require(script.Parent.VehicleService)

local InventoryService = {}

local function notify(player: Player, text: string, kind: string)
	Remotes.fire("Notify", player, text, kind)
end

-- Adds a new instance of vehicleId and records the discovery.
-- Returns the instance uid and whether this was the player's first of that vehicle.
function InventoryService.addVehicle(player: Player, vehicleId: string): (string?, boolean)
	assert(VehicleCatalog.ById[vehicleId], `unknown vehicle {vehicleId}`)
	local profile = PlayerDataService.get(player)
	if not profile then
		return nil, false
	end
	local d = profile.Data
	local uid = tostring(d.NextVehicleUid)
	d.NextVehicleUid += 1
	d.Vehicles[uid] = { VehicleId = vehicleId, ObtainedAt = os.time() }

	local entry = d.Discoveries[vehicleId]
	local isNew = entry == nil
	if isNew then
		d.Discoveries[vehicleId] = { FirstCaught = os.time(), Count = 1 }
	else
		entry.Count += 1
	end
	d.Stats.TotalCatches += 1
	return uid, isNew
end

-- uid = "" unequips. Returns whether anything changed.
function InventoryService.equip(player: Player, uid: string): boolean
	local profile = PlayerDataService.get(player)
	if not profile then
		return false
	end
	local d = profile.Data
	if uid == "" then
		d.EquippedVehicle = nil
		return true
	end
	if not d.Vehicles[uid] then
		return false
	end
	d.EquippedVehicle = uid
	return true
end

-- Sells one owned, unequipped instance for its catalog SellValue. Returns the cash paid (nil = refused).
-- The discovery stays (§8.1). No yield between the checks and the removal, so a double send can't pay twice.
function InventoryService.sell(player: Player, uid: string): (number?, string?)
	local profile = PlayerDataService.get(player)
	if not profile then
		return nil, "Profile not loaded"
	end
	local d = profile.Data
	local inst = d.Vehicles[uid]
	if not inst then
		return nil, "You don't own that vehicle"
	end
	if d.EquippedVehicle == uid then
		return nil, "Unequip it before selling"
	end
	local def = VehicleCatalog.ById[inst.VehicleId]
	if not def then
		return nil, "Unknown vehicle"
	end
	d.Vehicles[uid] = nil
	return EconomyService.reward(player, def.SellValue, "sell"), def.Name
end

-- Client view of the catalog: full display data only for discovered vehicles;
-- undiscovered ones carry nothing but rarity and region (§8.1).
local function catalogView(player: Player): any
	local profile = PlayerDataService.get(player)
	if not profile then
		return nil
	end
	local out = {}
	for i, def in VehicleCatalog.List do
		local found = profile.Data.Discoveries[def.Id]
		local region = RegionConfig.ById[def.Region]
		local e: any = { Order = i, Rarity = def.Rarity, RegionId = def.Region, Region = region.DisplayName, Discovered = found ~= nil }
		if found then
			e.Id = def.Id
			e.Name = def.Name
			e.Category = def.Category
			e.Icon = def.Icon
			e.Description = def.Description
			e.SellValue = def.SellValue
			e.Stats = { Health = def.MaxHealth, Damage = def.Damage, Speed = def.Speed, Handling = def.Handling, AttackCooldown = def.AttackCooldown }
			e.FirstCaught = found.FirstCaught
			e.Count = found.Count
		end
		table.insert(out, e)
	end
	return out
end

function InventoryService.Init()
	Remotes.onInvoke("GetCatalog", { args = {}, rate = 2, burst = 4 }, catalogView)

	Remotes.onEvent("EquipVehicle", { args = { "string" }, rate = 4, burst = 6 }, function(player, uid)
		if InventoryService.equip(player, uid) then
			PlayerDataService.push(player)
			VehicleService.refreshGarage(player)
		end
	end)

	Remotes.onEvent("SellVehicle", { args = { "string" }, rate = 4, burst = 6 }, function(player, uid)
		local cash, info = InventoryService.sell(player, uid)
		if cash then
			notify(player, `Sold {info} for {cash} coins`, "Success")
			PlayerDataService.push(player)
		else
			notify(player, info or "Can't sell that", "Error")
		end
	end)
end

-- Garage turntable prompt: opens the inventory/garage panel on the client (3D view: VehicleService + GarageController).
function InventoryService.Start()
	local spot = workspace:WaitForChild("InteractiveLocations"):FindFirstChild("Garage_Turntable")
	if not spot or not spot:IsA("BasePart") then
		warn("[Inventory] InteractiveLocations.Garage_Turntable missing")
		return
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "GaragePrompt"
	prompt.ActionText = "Open Garage"
	prompt.ObjectText = "Vehicle Garage"
	prompt.MaxActivationDistance = 14
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("Action", "OpenGarage")
	prompt.Parent = spot
end

return InventoryService
