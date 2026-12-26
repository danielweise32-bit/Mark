--!strict
-- The flight camera. Rides behind the projectile from muzzle to target: whip start, banking arc,
-- widening lens, then the world slows for the last few studs.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Util = require(Shared.Util)
local Skill = require(Shared.Skill)
local Aim = require(script.Parent.Aim)
local Audio = require(script.Parent.Audio)
local Foliage = require(script.Parent.Foliage)
local Vfx = require(script.Parent.Vfx)
local Cinema = require(script.Parent.ui.Cinema)

local Cinematic = {}
export type Flight = { weapon: any, from: Vector3, target: () -> Vector3, dist: number, lines: { Skill.Line }, color: Color3 }

-- Keep the lens on this side of the scenery: pull toward the subject when something is between.
function Cinematic.clear(subject: Vector3, want: Vector3): Vector3
	local d = want - subject
	local hit = workspace:Raycast(subject, d, Aim.rayParams)
	if not hit then return want end
	return subject + d.Unit * math.max(1.5, hit.Distance - 1.2)
end

local function pathClear(a: Vector3, b: Vector3, side: Vector3, amp: number, rise: number): boolean
	local prev = a
	for i = 1, 12 do
		local u = i / 12
		local s = math.sin(math.pi * u)
		local p = a:Lerp(b, u) + side * s * amp + Vector3.new(0, s * rise, 0)
		if i < 12 and workspace:Raycast(prev, p - prev, Aim.rayParams) then return false end
		prev = p
	end
	return true
end

-- Runs the flight and yields until impact. Returns false when the player skipped.
function Cinematic.fly(f: Flight): boolean
	local cam = workspace.CurrentCamera
	local startCF, startFov = cam.CFrame, cam.FieldOfView
	local dir = (f.target() - f.from).Unit
	local side = dir:Cross(Vector3.yAxis).Unit
	local curve = if math.random() < 0.5 then -1 else 1
	local amp, rise = 0, 0
	for _, k in { 1, 0.6, 0.3 } do
		local a, r = math.min(30, f.dist * 0.07) * k, math.min(22, f.dist * 0.05) * k
		if pathClear(f.from, f.target(), side * curve, a, r) then amp, rise = a, r; break end
	end
	local cruise = math.clamp(0.95 + f.dist / 620, 1.25, 3.2) -- seconds before the slow-mo
	local slow = 0.85
	local slowFrom = 1 - math.clamp(26 / f.dist, 0.06, 0.3) -- fraction of the path flown at speed
	local proj = Vfx.projectile(f.weapon, 1.15)
	local t, last, ringAt, shown, running = 0, f.from, 0.12, 0, 1
	local roll = 0
	local done, skipped, slowed = false, false, false
	local lens = Util.spring(startFov, 2.2, 1)
	local heading = dir
	Cinema.bars(true)
	Cinema.skippable(true, function() skipped = true; done = true end)
	Audio.bed("Flight", 0.15)

	Aim.take(function(dt)
		t += dt
		local s: number
		if t < cruise then
			local u = t / cruise
			s = slowFrom * (0.35 * u + 0.65 * u * u)
		else
			local u = math.min(1, (t - cruise) / slow)
			s = slowFrom + (1 - slowFrom) * (u * 0.35 + 0.65 * u ^ 3)
		end
		if t >= cruise + slow then done = true end
		local goal = f.target()
		local bow = math.sin(math.pi * s)
		local pos = f.from:Lerp(goal, s) + side * curve * bow * amp + Vector3.new(0, bow * rise, 0)
		local vel = (pos - last) / math.max(dt, 1e-3)
		if vel.Magnitude > 1 then heading = heading:Lerp(vel.Unit, 1 - math.exp(-dt * 14)).Unit end
		last = pos
		proj.move(CFrame.lookAt(pos, pos + heading), dt)

		-- camera: starts tight at the side of the round, swings behind, then slides out wide for impact
		local u = math.min(1, t / cruise)
		local w = math.clamp((t - cruise) / slow, 0, 1)
		local az = curve * (1.25 * (1 - Util.outCubic(math.min(1, u * 2.2))) - 0.22 * math.sin(u * math.pi) - 0.8 * Util.inOut(w))
		local far = 5.5 + 7 * u * u - 2 * w
		local flatRight = heading:Cross(Vector3.yAxis).Unit
		local up = flatRight:Cross(heading)
		local want = pos - heading * math.cos(az) * far + flatRight * math.sin(az) * far + up * (1.7 + 0.9 * u)
		want = Cinematic.clear(pos, want)
		Foliage.clear(want, pos, 0, dt)
		local bank = math.clamp(-curve * math.cos(math.pi * s) * 13 * (1 - w), -13, 13)
		roll += (bank - roll) * (1 - math.exp(-dt * 6))
		local focus = pos + heading * (7 + 16 * u) * (1 - w * 0.6)
		local shot = CFrame.lookAt(want, focus) * CFrame.Angles(0, 0, math.rad(roll))
		local blend = Util.outCubic(math.min(1, t / 0.16))
		lens.target = if t > cruise then 46 else 62 + 40 * u * u
		lens.freq = if t > cruise then 3 else 2.2

		-- atmosphere of speed
		Cinema.speed(if t > cruise then 0.12 * (1 - w) else math.clamp((u - 0.12) * 1.25, 0, 1))
		Audio.bed("Flight", if t > cruise then 0.12 else 0.2 + 0.9 * u)
		Cinema.distance(f.dist * s)
		if t < cruise and t > ringAt then
			ringAt = t + 0.13 - 0.05 * u
			Vfx.ring(CFrame.lookAt(pos, pos + heading), 0.4, 2.6 + 2.6 * u, 0.4, Color3.new(1, 1, 1), 0.2)
		end
		local due = math.floor(math.clamp((u - 0.22) / 0.62, 0, 1) * #f.lines + 1e-6)
		while shown < due do
			shown += 1
			running *= f.lines[shown].mult
			Cinema.multiplier(f.lines[shown], running, shown)
		end
		if t > cruise and not slowed then
			slowed = true
			Audio.play("slowmo")
			Vfx.ring(CFrame.lookAt(pos, pos + heading), 1, 13, 0.7, f.color, 0.55)
		end
		return startCF:Lerp(shot, blend), lens:step(dt)
	end)
	while not done do task.wait() end
	-- a skip still shows the full score
	while shown < #f.lines do
		shown += 1
		running *= f.lines[shown].mult
		Cinema.multiplier(f.lines[shown], running, shown)
	end
	proj.destroy()
	Foliage.restore()
	Cinema.speed(0)
	Audio.bed("Flight", 0)
	Cinema.distance(nil)
	Cinema.skippable(false)
	return not skipped
end

function Cinematic.impact(pos: Vector3, w: any, dir: Vector3)
	Audio.play("impact")
	Cinema.flash(0.75, 0.3)
	Aim.shake(1.6)
	Vfx.flash(pos, w.core, 13, 0.28)
	for i = 0, 2 do task.delay(i * 0.07, function() Vfx.ring(CFrame.lookAt(pos, pos + dir), 1, 18 + i * 11, 0.55, if i == 1 then w.glow else Color3.new(1, 1, 1), 2.4 - i * 0.5) end) end
	Vfx.burst(pos, { n = 34, colors = { w.core, w.glow, Color3.new(1, 1, 1) }, speed = 52, size = 0.9, life = 0.7, neon = true, stretch = 3 })
end
return Cinematic
