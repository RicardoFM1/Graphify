--!strict
-- Garage 3D view (TASKS V-05): the server puts a copy of the equipped vehicle in this player's PlayerGui
-- ("GarageVehicle"); this shows a local clone slowly spinning on the garage turntable. Other players
-- see their own vehicle there, never this one.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local SPIN = math.rad(18) -- radians per second

local GarageController = {}
local shown: Model? = nil
local base: CFrame? = nil
local angle = 0

local function turntableBase(): CFrame?
	local anchor = workspace:WaitForChild("InteractiveLocations"):WaitForChild("Garage_Turntable", 30)
	if not anchor or not anchor:IsA("BasePart") then
		return nil
	end
	-- the anchor's top sits 0.1 above the turntable disc (build_garage.py); the disc mesh itself isn't queryable
	return CFrame.new(anchor.Position.X, anchor.Position.Y + anchor.Size.Y / 2 - 0.1, anchor.Position.Z)
end

local function show(source: Instance?)
	if shown then
		shown:Destroy()
		shown = nil
	end
	if not source or not source:IsA("Model") then
		return
	end
	base = base or turntableBase()
	if not base then
		return
	end
	local m = source:Clone()
	m.Name = "GarageDisplay"
	m:PivotTo((base :: CFrame) * CFrame.Angles(0, angle, 0))
	m.Parent = workspace
	shown = m
end

function GarageController.Start()
	local gui = Players.LocalPlayer:WaitForChild("PlayerGui")
	gui.ChildAdded:Connect(function(c)
		if c.Name == "GarageVehicle" then
			show(c)
		end
	end)
	gui.ChildRemoved:Connect(function(c)
		if c.Name == "GarageVehicle" and not gui:FindFirstChild("GarageVehicle") then
			show(nil)
		end
	end)
	task.spawn(show, gui:FindFirstChild("GarageVehicle"))
	RunService.RenderStepped:Connect(function(dt)
		local m = shown
		if m and base then
			angle = (angle + SPIN * dt) % math.tau
			m:PivotTo(base * CFrame.Angles(0, angle, 0))
		end
	end)
end

return GarageController
