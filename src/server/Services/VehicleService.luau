--!strict
-- Vehicle models (ServerStorage.VehicleModels, built by tools/assemble_vehicles.luau) and the garage display.
-- Models never sit in ReplicatedStorage: undiscovered vehicles must not reach clients (CLAUDE.md §8.1).
-- Garage: the player's equipped vehicle is copied into their own PlayerGui (replicates to them only);
-- GarageController shows it locally on the turntable.

local ServerStorage = game:GetService("ServerStorage")

local VehicleCatalog = require(script.Parent.Parent.Config.VehicleCatalog)
local PlayerDataService = require(script.Parent.PlayerDataService)

local VehicleService = {}

-- A fresh copy of the vehicle's model, or nil if the model is missing.
function VehicleService.clone(vehicleId: string): Model?
	local def = VehicleCatalog.ById[vehicleId]
	local folder = ServerStorage:FindFirstChild("VehicleModels")
	local template = def and folder and folder:FindFirstChild(def.ModelName)
	if not template then
		warn(`[Vehicle] model missing for {vehicleId}`)
		return nil
	end
	local m = (template :: Model):Clone()
	m:SetAttribute("VehicleId", vehicleId)
	return m
end

-- The vehicle id of the player's equipped instance, or nil.
function VehicleService.equippedId(player: Player): string?
	local profile = PlayerDataService.get(player)
	local d = profile and profile.Data
	local inst = d and d.EquippedVehicle and d.Vehicles[d.EquippedVehicle]
	return inst and inst.VehicleId or nil
end

function VehicleService.refreshGarage(player: Player)
	local gui = player:FindFirstChildOfClass("PlayerGui")
	if not gui then
		return
	end
	local id = VehicleService.equippedId(player)
	local old = gui:FindFirstChild("GarageVehicle")
	if old and old:GetAttribute("VehicleId") == id then
		return
	end
	if old then
		old:Destroy()
	end
	local m = id and VehicleService.clone(id)
	if m then
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.Anchored = true
			end
		end
		m.Name = "GarageVehicle"
		m.Parent = gui
	end
end

function VehicleService.Start()
	PlayerDataService.onLoaded(function(player)
		VehicleService.refreshGarage(player)
		player.CharacterAdded:Connect(function()
			task.defer(VehicleService.refreshGarage, player) -- respawning clears PlayerGui (verified in Play)
		end)
	end)
end

return VehicleService
