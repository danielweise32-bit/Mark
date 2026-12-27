-- Sounds that come with every Roblox client, so nothing has to be uploaded. To use your own,
-- replace an id with "rbxassetid://<number>".
local SoundService = game:GetService("SoundService")

local Sounds = {}
Sounds.LIST = {
	click = { id = "rbxasset://sounds/clickfast.wav", volume = 0.5, speed = 1 },
	throw = { id = "rbxasset://sounds/swordslash.wav", volume = 0.5, speed = 0.8 },
	land = { id = "rbxasset://sounds/snap.mp3", volume = 0.6, speed = 0.7 },
	count = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.35, speed = 1 },
	win = { id = "rbxasset://sounds/victory.wav", volume = 0.5, speed = 1 },
	buy = { id = "rbxasset://sounds/electronicpingshort.wav", volume = 0.5, speed = 1.3 },
	no = { id = "rbxasset://sounds/clickfast.wav", volume = 0.6, speed = 0.5 },
}
local made: { [string]: any } = {}

function Sounds.play(name: string, pitch: number?)
	local q = Sounds.LIST[name]
	local s = made[name]
	if not s then
		s = Instance.new("Sound")
		s.Name = "Throw_" .. name
		s.SoundId = q.id
		s.Volume = q.volume
		s.Parent = SoundService
		made[name] = s
	end
	s.PlaybackSpeed = q.speed * (pitch or 1)
	s:Play()
end

return Sounds
