--!strict
-- Client copy of the player's own profile snapshot (display only; the server is the authority).
-- State.get() returns the latest snapshot or nil; State.changed fires with each new one.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local State = {}
local snapshot: any = nil
local event = Instance.new("BindableEvent")
State.changed = event.Event

function State.get(): any
	return snapshot
end

local function set(s: any)
	if s then
		snapshot = s
		event:Fire(s)
	end
end

Remotes:WaitForChild("ProfileChanged").OnClientEvent:Connect(set)
task.spawn(function()
	-- the profile may still be loading on the server: retry until it answers
	while not snapshot do
		local ok, s = pcall(function()
			return Remotes:WaitForChild("GetProfile"):InvokeServer()
		end)
		if ok and s and not snapshot then
			set(s)
		end
		if not snapshot then
			task.wait(1)
		end
	end
end)

return State
