--!strict
-- Server entry point: validates config, then loads every ModuleScript in Services,
-- calls Init() on all of them, then Start() on all of them.
-- Init: create state, register remotes (no yielding). Start: connect events, begin loops.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Validate = require(ReplicatedStorage.Shared.Config.Validate)

local errors = Validate.checkAll(require(script.Parent.Config.VehicleCatalog))
if #errors > 0 then
	error("[Bootstrap] Invalid config, server not started:\n  " .. table.concat(errors, "\n  "))
end

local services = {}
for _, module in script.Parent.Services:GetChildren() do
	if module:IsA("ModuleScript") then
		table.insert(services, { name = module.Name, mod = (require :: any)(module) })
	end
end

for _, s in services do
	if s.mod.Init then
		s.mod.Init()
	end
end
for _, s in services do
	if s.mod.Start then
		s.mod.Start()
	end
	print(`[Bootstrap] {s.name} started`)
end
print(`[Bootstrap] Server ready ({#services} services)`)
