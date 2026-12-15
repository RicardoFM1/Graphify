--!strict
-- Owned vehicle instances and bestiary discoveries. MVP scope so far: adding caught
-- vehicles. Equip / sell / filters come with TASKS V-04.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local VehicleCatalog = require(ReplicatedStorage.Shared.Config.VehicleCatalog)
local PlayerDataService = require(script.Parent.PlayerDataService)

local InventoryService = {}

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

return InventoryService
