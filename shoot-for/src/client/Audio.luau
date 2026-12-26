--!strict
-- Layered sound design. Each cue stacks several of the sounds that ship with every Roblox client
-- at different pitches, offsets and filters. To use your own recordings, put an uploaded id in
-- CUSTOM and that cue plays it instead (files to upload are listed in assets/upload/README.md).
local SoundService = game:GetService("SoundService")
local State = require(script.Parent.State)

local CUSTOM: { [string]: string } = {
	-- fire = "rbxassetid://YOUR_ID",
}

local F = {
	boom = "rbxasset://sounds/impact_explosion_03.mp3", splash = "rbxasset://sounds/impact_water.mp3", tick = "rbxasset://sounds/volume_slider.ogg", step = "rbxasset://sounds/action_footsteps_plastic.mp3",
	land = "rbxasset://sounds/action_jump_land.mp3", jump = "rbxasset://sounds/action_jump.mp3", up = "rbxasset://sounds/action_get_up.mp3", wind = "rbxasset://sounds/action_falling.ogg", swim = "rbxasset://sounds/action_swim.mp3",
}
type Layer = { f: string, p: number, v: number, at: number?, cut: number?, low: number?, high: number?, dist: number?, echo: number? }
local CUES: { [string]: { Layer } } = {
	fire = { { f = F.boom, p = 2.1, v = 0.75, cut = 0.9 }, { f = F.land, p = 0.62, v = 0.9, low = 6 }, { f = F.jump, p = 2.6, v = 0.35 }, { f = F.tick, p = 0.5, v = 0.5, echo = 0.12 } },
	bolt_back = { { f = F.step, p = 1.7, v = 0.55, cut = 0.09 }, { f = F.land, p = 2.3, v = 0.3, at = 0.03 } },
	bolt_slam = { { f = F.land, p = 1.55, v = 0.8 }, { f = F.step, p = 1.25, v = 0.6, cut = 0.09 }, { f = F.tick, p = 1.9, v = 0.18 } },
	eject = { { f = F.tick, p = 2.5, v = 0.24 }, { f = F.tick, p = 3.1, v = 0.18, at = 0.09 }, { f = F.tick, p = 2.8, v = 0.1, at = 0.22 } },
	mag_out = { { f = F.step, p = 1.3, v = 0.4, cut = 0.1 } },
	mag_in = { { f = F.land, p = 1.95, v = 0.55 }, { f = F.tick, p = 1.3, v = 0.25 } },
	toss = { { f = F.jump, p = 1.35, v = 0.4 }, { f = F.up, p = 1.7, v = 0.25 } },
	catch = { { f = F.land, p = 1.3, v = 0.7 }, { f = F.step, p = 1.5, v = 0.4, cut = 0.1 } },
	scope_in = { { f = F.up, p = 2, v = 0.3 }, { f = F.tick, p = 1.4, v = 0.2, at = 0.12 } }, scope_out = { { f = F.up, p = 1.6, v = 0.24 } },
	zoom = { { f = F.tick, p = 2.2, v = 0.12 } }, lock = { { f = F.tick, p = 1.7, v = 0.16 } }, empty = { { f = F.tick, p = 0.7, v = 0.35 } },
	impact = { { f = F.boom, p = 1.25, v = 0.9 }, { f = F.land, p = 0.5, v = 0.9, low = 9 }, { f = F.splash, p = 1.8, v = 0.25 } },
	thud = { { f = F.land, p = 0.8, v = 0.45 }, { f = F.step, p = 0.7, v = 0.3, cut = 0.2 } },
	bubble = { { f = F.splash, p = 2.3, v = 0.4 }, { f = F.tick, p = 1.2, v = 0.25 }, { f = F.tick, p = 1.6, v = 0.25, at = 0.07 }, { f = F.tick, p = 2.1, v = 0.25, at = 0.14 } },
	slowmo = { { f = F.wind, p = 0.35, v = 0.6, cut = 0.8 }, { f = F.boom, p = 0.35, v = 0.3, low = 6 } },
	grow = { { f = F.boom, p = 0.95, v = 0.8 }, { f = F.land, p = 0.42, v = 1, low = 10 }, { f = F.jump, p = 0.7, v = 0.4 } },
	grow_big = { { f = F.boom, p = 0.6, v = 1 }, { f = F.boom, p = 1.1, v = 0.6, at = 0.04 }, { f = F.land, p = 0.3, v = 1, low = 10 }, { f = F.wind, p = 0.6, v = 0.35, cut = 0.7 } },
	splash = { { f = F.splash, p = 0.6, v = 0.9 }, { f = F.splash, p = 0.9, v = 0.6, at = 0.1 } },
	slam = { { f = F.land, p = 0.7, v = 0.9, low = 6 }, { f = F.tick, p = 0.8, v = 0.35 } },
	roar = { { f = F.wind, p = 0.42, v = 0.7, cut = 1.3, dist = 0.4 }, { f = F.boom, p = 0.45, v = 0.35 } },
	collect = { { f = F.tick, p = 1.5, v = 0.35 }, { f = F.tick, p = 1.9, v = 0.35, at = 0.06 }, { f = F.tick, p = 2.25, v = 0.35, at = 0.12 }, { f = F.tick, p = 3, v = 0.4, at = 0.18, echo = 0.2 } },
	coin = { { f = F.tick, p = 2.4, v = 0.2 }, { f = F.tick, p = 3.2, v = 0.2, at = 0.05 } },
	hover = { { f = F.tick, p = 2, v = 0.07 } }, click = { { f = F.tick, p = 1.5, v = 0.22 }, { f = F.step, p = 2, v = 0.14, cut = 0.06 } }, open = { { f = F.up, p = 1.8, v = 0.24 } }, close = { { f = F.up, p = 1.4, v = 0.2 } }, deny = { { f = F.tick, p = 0.6, v = 0.3 }, { f = F.tick, p = 0.5, v = 0.3, at = 0.09 } },
	fanfare = { { f = F.tick, p = 1, v = 0.4 }, { f = F.tick, p = 1.26, v = 0.4, at = 0.09 }, { f = F.tick, p = 1.5, v = 0.4, at = 0.18 }, { f = F.tick, p = 2, v = 0.5, at = 0.27, echo = 0.25 }, { f = F.boom, p = 1.7, v = 0.3, at = 0.27 } },
	mult = { { f = F.tick, p = 1.2, v = 0.4 }, { f = F.land, p = 1.4, v = 0.4 } },
}

local Audio = {}
local group: SoundGroup
local amb: SoundGroup
local pool: { [string]: { Sound } } = {}
local MAX_VOICES = 28
local voices = 0

local function fetch(file: string): Sound
	local list = pool[file]
	if list and #list > 0 then return table.remove(list) :: Sound end
	local s = Instance.new("Sound")
	s.SoundId = file
	s.SoundGroup = group
	s.Parent = SoundService
	return s
end

local function layer(l: Layer, pitch: number, vol: number)
	if voices >= MAX_VOICES then return end
	voices += 1
	local s = fetch(l.f)
	s.PlaybackSpeed = l.p * pitch
	s.Volume = l.v * vol
	s.TimePosition = 0
	local fx: { Instance } = {}
	if l.low or l.high then
		local e = Instance.new("EqualizerSoundEffect")
		e.LowGain, e.MidGain, e.HighGain = l.low or 0, 0, l.high or -4
		table.insert(fx, e)
	end
	if l.dist then local d = Instance.new("DistortionSoundEffect"); d.Level = l.dist; table.insert(fx, d) end
	if l.echo then local e = Instance.new("EchoSoundEffect"); e.Delay = l.echo; e.Feedback = 0.3; e.WetLevel = -9; table.insert(fx, e) end
	for _, e in fx do e.Parent = s end
	s:Play()
	task.delay(l.cut or 2.2, function()
		s:Stop()
		for _, e in fx do e:Destroy() end
		voices -= 1
		local list = pool[l.f] or {}
		table.insert(list, s)
		pool[l.f] = list
	end)
end

function Audio.play(cue: string, pitch: number?, volume: number?)
	if not group then return end
	local p, v = pitch or 1, volume or 1
	if CUSTOM[cue] then return layer({ f = CUSTOM[cue], p = 1, v = 1, cut = 6 }, p, v) end
	for _, l in CUES[cue] or {} do
		if l.at then task.delay(l.at, layer, l, p, v) else layer(l, p, v) end
	end
end

-- Continuous beds, faded by Ambience according to where the player is looking.
local beds: { [string]: Sound } = {}
function Audio.bed(name: string, level: number)
	local s = beds[name]
	if s then s.Volume = level end
end
local BEDS: { [string]: { f: string, p: number, high: number } } = {
	Meadow = { f = F.wind, p = 0.28, high = -20 }, Reef = { f = F.swim, p = 0.5, high = -12 }, Frostfall = { f = F.wind, p = 0.5, high = 2 }, Volcano = { f = F.boom, p = 0.12, high = -30 }, Celestial = { f = F.wind, p = 0.75, high = -6 }, Flight = { f = F.wind, p = 1.5, high = 4 },
}
function Audio.start()
	group = Instance.new("SoundGroup"); group.Name = "Effects"; group.Parent = SoundService
	amb = Instance.new("SoundGroup"); amb.Name = "Ambience"; amb.Parent = SoundService
	for name, b in BEDS do
		local s = Instance.new("Sound")
		s.Name = "Bed_" .. name
		s.SoundId = CUSTOM["bed_" .. name] or b.f
		s.PlaybackSpeed = if CUSTOM["bed_" .. name] then 1 else b.p
		s.Looped = true
		s.Volume = 0
		s.SoundGroup = amb
		local e = Instance.new("EqualizerSoundEffect")
		e.HighGain, e.MidGain, e.LowGain = b.high, -2, 0
		e.Parent = s
		s.Parent = SoundService
		s:Play()
		beds[name] = s
	end
	State.on("settings", function()
		group.Volume = State.setting("sfx")
		amb.Volume = State.setting("ambience")
	end)
end
return Audio
