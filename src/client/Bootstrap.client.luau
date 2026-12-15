--!strict
-- Client entry point: same Init/Start pattern as the server, over Controllers.
-- Controllers only request actions and show results; the server decides everything.

local controllers = {}
for _, module in script.Parent.Controllers:GetChildren() do
	if module:IsA("ModuleScript") then
		table.insert(controllers, { name = module.Name, mod = (require :: any)(module) })
	end
end

for _, c in controllers do
	if c.mod.Init then
		c.mod.Init()
	end
end
for _, c in controllers do
	if c.mod.Start then
		c.mod.Start()
	end
end
print(`[Bootstrap] Client ready ({#controllers} controllers)`)
