-- Run in Studio (Edit, command bar or MCP) after tools/build_for_studio.sh:
-- replaces the code containers with the freshly built ones. Never touches Workspace.
local root = game:GetObjects("rbxasset://fav_code.rbxm")[1]
assert(root, "fav_code.rbxm not found: run tools/build_for_studio.sh first")
local targets = {
	Shared = game:GetService("ReplicatedStorage"),
	Server = game:GetService("ServerScriptService"),
	Client = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts"),
}
for name, parent in targets do
	local old = parent:FindFirstChild(name)
	if old then old:Destroy() end
	root[name].Parent = parent
end
print("[load_in_studio] code updated")
