--!strict
-- One-shot UI sounds from UIConfig.Sounds, played locally (no 3D position, never replicated).

local ContentProvider = game:GetService("ContentProvider")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local UIConfig = require(ReplicatedStorage.Shared.Config.UIConfig)

local Sfx = {}
local sounds: { [string]: Sound } = {}

for name, def in UIConfig.Sounds do
	local s = Instance.new("Sound")
	s.Name = "Sfx_" .. name
	s.SoundId = def.Id
	s.Volume = def.Volume
	s.Parent = SoundService
	sounds[name] = s
end
task.spawn(function()
	local list = {}
	for _, s in sounds do
		table.insert(list, s)
	end
	ContentProvider:PreloadAsync(list)
end)

function Sfx.play(name: string)
	local s = sounds[name]
	if s then
		SoundService:PlayLocalSound(s)
	end
end

return Sfx
