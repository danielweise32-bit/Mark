--!strict
-- Keyframed weapon performance. A track is sampled every frame and returns the gun's offset, the
-- state of its moving parts and where each hand should be; springs add recoil on top.
local Util = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Util)
local Anim = {}

export type Pose = {
	pos: Vector3, rot: Vector3, -- degrees
	bolt: number, mag: Vector3, barrel: number, gadget: number, -- 0..1 style channels
	right: string, left: string, -- "grip" | "bolt" | "mag" | "guard" | "air"
	magHidden: boolean,
}
type Key = { t: number, pos: { number }?, rot: { number }?, bolt: number?, mag: { number }?, gadget: number?, ease: string? }

local EASE: { [string]: (number) -> number } = {
	linear = function(t) return t end, out = Util.outCubic, ["in"] = Util.inCubic, inout = Util.inOut, back = Util.outBack, snap = function(t) return 1 - (1 - t) ^ 5 end, elastic = Util.outElastic,
}

local function channel(keys: { Key }, name: string, u: number, zero: { number }): (number, number, number)
	local a: any = nil
	local b: any = nil
	for _, k in keys do
		if (k :: any)[name] ~= nil then
			if k.t <= u then a = k else b = k; break end
		end
	end
	if not a then a = b end
	if not b then b = a end
	if not a then return zero[1], zero[2], zero[3] end
	local va, vb = a[name], b[name]
	local f = if a == b then 0 else EASE[b.ease or "inout"]((u - a.t) / (b.t - a.t))
	if typeof(va) == "number" then return va + (vb - va) * f, 0, 0 end
	return va[1] + (vb[1] - va[1]) * f, va[2] + (vb[2] - va[2]) * f, va[3] + (vb[3] - va[3]) * f
end
local Z = { 0, 0, 0 }

-- RELOAD: tilt > bolt back > eject > swap cartridge > slam forward > settle
local RELOAD: { Key } = {
	{ t = 0, pos = Z, rot = Z, bolt = 0, mag = Z },
	{ t = 0.07, pos = { 0, -0.06, 0.04 }, rot = { -5, 0, -4 }, ease = "out" }, -- anticipation dips the other way
	{ t = 0.19, pos = { -0.14, -0.16, 0.22 }, rot = { 13, 9, 34 }, bolt = 0, ease = "back" },
	{ t = 0.29, pos = { -0.12, -0.2, 0.32 }, rot = { 16, 9, 37 }, bolt = 1.08, ease = "snap" }, -- hand yanks, gun is dragged with it
	{ t = 0.35, pos = { -0.14, -0.16, 0.24 }, rot = { 13, 9, 35 }, bolt = 1, mag = Z, ease = "out" },
	{ t = 0.45, pos = { -0.14, -0.1, 0.24 }, rot = { 18, 5, 28 }, mag = { 0, -1.5, 0.3 }, ease = "in" },
	{ t = 0.52, pos = { -0.14, -0.1, 0.24 }, rot = { 19, 5, 27 }, mag = { -0.4, -1.9, 0.7 }, ease = "linear" },
	{ t = 0.63, pos = { -0.14, 0.02, 0.2 }, rot = { 23, 5, 26 }, mag = { 0, 0.06, 0 }, ease = "in" }, -- cartridge punches home and pushes the gun up
	{ t = 0.68, pos = { -0.13, -0.12, 0.22 }, rot = { 15, 7, 32 }, bolt = 1, mag = Z, ease = "back" },
	{ t = 0.77, pos = { -0.1, -0.14, -0.06 }, rot = { 7, 6, 27 }, bolt = -0.06, ease = "in" }, -- slam
	{ t = 0.81, bolt = 0, ease = "out" },
	{ t = 0.91, pos = { 0.02, 0.05, -0.04 }, rot = { -4, -1, -5 }, ease = "inout" }, -- overshoot past rest
	{ t = 1, pos = Z, rot = Z, bolt = 0, mag = Z, ease = "inout" },
}
Anim.ReloadEvents = { { 0.17, "tilt" }, { 0.27, "bolt_back" }, { 0.31, "eject" }, { 0.41, "mag_out" }, { 0.62, "mag_in" }, { 0.765, "bolt_slam" } }

function Anim.reload(u: number): Pose
	local px, py, pz = channel(RELOAD, "pos", u, Z)
	local rx, ry, rz = channel(RELOAD, "rot", u, Z)
	local mx, my, mz = channel(RELOAD, "mag", u, Z)
	local bolt = channel(RELOAD, "bolt", u, Z)
	return {
		pos = Vector3.new(px, py, pz), rot = Vector3.new(rx, ry, rz), bolt = bolt, mag = Vector3.new(mx, my, mz), barrel = 0, gadget = 0,
		right = if (u > 0.15 and u < 0.36) or (u > 0.66 and u < 0.82) then "bolt" else "grip", left = if u > 0.36 and u < 0.655 then "mag" else "guard", magHidden = u > 0.5 and u < 0.525,
	}
end

-- EQUIP: crouch-load > toss > controlled spin > two-handed catch > settle > flourish
function Anim.equip(u: number, w: any): Pose
	local e = w.equip
	local px, py, pz, rx, ry, rz = 0, 0, 0, 0, 0, 0
	local right, left = "grip", "guard"
	local gadget, bolt = 0, 0
	if u < 0.16 then
		-- anticipation: sink before the throw
		local f = Util.outCubic(u / 0.16)
		py, pz, rx = -1.9 + 0.9 * f - 0.3 * math.sin(f * math.pi), 0.2, -52 + 12 * f
		left = "air"
	elseif u < 0.6 then
		local f = (u - 0.16) / 0.44
		py = -1 + f * 1 + math.sin(math.pi * f) * e.toss * 0.62
		pz = -math.sin(math.pi * f) * 0.35
		-- rotation is fastest at the apex and arrives slightly early so the catch reads
		local s = Util.inOut(math.min(1, f * 1.08)) * 360 * e.turns
		rx, ry, rz = (-40 * (1 - f)) + e.spin.X * s, e.spin.Y * s, e.spin.Z * s
		right, left = if f > 0.08 and f < 0.9 then "air" else "grip", if f < 0.9 then "air" else "guard"
	else
		-- catch: weight drives the arms down, then up past rest, then still
		local f = (u - 0.6) / 0.4
		local settle = math.exp(-5.2 * f) * math.cos(f * 11)
		py, pz, rx, rz = -0.42 * settle * (1 - f), 0.16 * settle, -13 * settle, 5 * settle
		local k = math.clamp((u - 0.74) / 0.2, 0, 1)
		gadget = math.sin(math.pi * k)
		bolt = math.sin(math.pi * math.clamp((u - 0.76) / 0.14, 0, 1)) * 0.8
		if k > 0 and k < 0.9 then right = "bolt" end
	end
	return { pos = Vector3.new(px, py, pz), rot = Vector3.new(rx, ry, rz), bolt = bolt, mag = Vector3.zero, barrel = 0, gadget = gadget, right = right, left = left, magHidden = false }
end
Anim.EquipEvents = { { 0.17, "toss" }, { 0.6, "catch" }, { 0.79, "bolt_back" }, { 0.88, "bolt_slam" } }

function Anim.rest(): Pose
	return { pos = Vector3.zero, rot = Vector3.zero, bolt = 0, mag = Vector3.zero, barrel = 0, gadget = 0, right = "grip", left = "guard", magHidden = false }
end

-- Moving parts. `g` is the flourish/firing amount 0..1+, `t` the clock.
function Anim.gadget(id: string, group: string, g: number, t: number): CFrame
	local A = CFrame.Angles
	if group == "Wings" then
		return A(0, 0, 0) * CFrame.new(0, g * 0.16, 0) * A(-g * 0.5 + math.sin(t * 2) * 0.03, 0, 0)
	elseif id == "ForestHunter" then
		return CFrame.new(0, 0, -g * 0.22) * A(0, 0, g * 1.57)
	elseif id == "Sharkbite" or id == "DragonsBreath" then
		return A(-g * 0.62 - math.max(0, math.sin(t * 1.3)) ^ 10 * 0.05, 0, 0)
	elseif id == "Frostbreaker" then
		return CFrame.new(0, 0, g * 0.5) * A(0, 0, g * 2.1)
	elseif id == "MagmaCannon" then
		return CFrame.new(0, -math.abs(math.sin(g * math.pi)) * 0.24 + math.sin(t * 9) * 0.008, 0)
	elseif id == "Thunderstrike" then
		return A(0, 0, t * 2.2 + g * 9)
	elseif id == "VoidPiercer" then
		return CFrame.new(0, math.sin(t * 2) * 0.03, -g * 0.35) * A(0, 0, t * 0.9 + g * 5)
	elseif id == "CelestialJudgment" then
		return A(0, 0, t * 0.7 + g * 6)
	end
	return CFrame.identity
end
return Anim
