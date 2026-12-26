--!strict
-- Procedural creature animation.
-- Each species rig has a pose function that writes *target* joint angles for the current action.
-- Every joint then chases its target through its own damped spring, which is where anticipation,
-- overshoot and follow-through come from: torsos are stiff, tails and ears are loose.
local Rig = {}
Rig.__index = Rig

export type Input = {
	kind: string, -- movement kind, or "captured" / "celebrate" / "signature"
	t: number, -- running clock
	w: number, -- gait phase in cycles (distance travelled / stride)
	air: boolean, vy: number, -- airborne and vertical speed, for tuck and stretch
	look: number, -- desired head yaw in degrees
	u: number?, -- 0..1 progress for one-shot actions
}
type Joint = { motor: Motor6D, base: CFrame, r: Vector3, rv: Vector3, p: Vector3, pv: Vector3, tr: Vector3, tp: Vector3, w: number, d: number }

local LOOSE: { [string]: { number } } = { Ear = { 3.4, 0.35 }, Tail = { 3, 0.42 }, Scarf = { 2.4, 0.3 }, Trunk = { 2.6, 0.5 }, Fluke = { 4, 0.5 }, Eye = { 5, 0.4 }, Horn = { 5, 0.5 }, Dorsal = { 4, 0.5 }, Jaw = { 7, 0.6 }, Wing = { 6, 0.7 }, Head = { 5, 0.62 }, Neck = { 4.6, 0.65 } }
local sin, cos, abs, pi, max, min, clamp = math.sin, math.cos, math.abs, math.pi, math.max, math.min, math.clamp
local V0 = Vector3.zero

function Rig.new(model: Model)
	local joints: { [string]: Joint } = {}
	local lids: { BasePart } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("Motor6D") then
			local w, damp = 9, 0.85
			for prefix, v in LOOSE do
				if d.Name:sub(1, #prefix) == prefix then w, damp = v[1], v[2] end
			end
			joints[d.Name] = { motor = d, base = d.C0, r = V0, rv = V0, p = V0, pv = V0, tr = V0, tp = V0, w = w * 2 * pi, d = damp }
		elseif d.Name == "Lid" and d:IsA("BasePart") then
			table.insert(lids, d)
		end
	end
	return setmetatable({ model = model, root = model.PrimaryPart :: BasePart, joints = joints, lids = lids, scale = 1, blink = math.random() * 4, blinking = false }, Rig)
end
export type RigT = typeof(Rig.new(nil :: any))

local J: { [string]: Joint } -- joints of the rig being posed
local function set(name: string, rx: number, ry: number?, rz: number?, px: number?, py: number?, pz: number?)
	local j = J[name]
	if j then
		j.tr = Vector3.new(rx, ry or 0, rz or 0)
		if px then j.tp = Vector3.new(px, py or 0, pz or 0) end
	end
end
local function legs4(w: number, amp: number, lift: number, pace: { number })
	-- lower legs fold while the upper leg swings forward, so feet clear the ground
	for i, n in { "FL", "FR", "BL", "BR" } do
		local a = (w + pace[i]) * 2 * pi
		set(n, sin(a) * amp)
		set(n .. "2", -max(0, cos(a)) * lift * (if i > 2 then -1 else 1))
	end
end
local TROT, GALLOP = { 0, 0.5, 0.5, 0 }, { 0, 0.12, 0.5, 0.62 }

local pose: { [string]: (Input) -> () } = {}

function pose.hopper(i: Input)
	local k, t, w = i.kind, i.t, i.w
	local breathe = sin(t * 3.4)
	set("Body", 0, 0, 0, 0, breathe * 0.05, 0)
	set("Head", breathe * 1.5, i.look, 0, 0, 0, 0)
	set("EarL", 4 + sin(t * 1.7) * 3, 0, 4)
	set("EarR", 4 + sin(t * 1.7 + 1.2) * 3, 0, -4 - max(0, sin(t * 0.9)) ^ 12 * 34) -- one ear flicks
	set("Tail", 0, 0, sin(t * 9) * (if sin(t * 0.7) > 0.7 then 14 else 0))
	set("FL", 0); set("FR", 0); set("BL", 0); set("BR", 0)
	if k == "hop" or k == "leap" then
		local u = if k == "hop" then w % 1 else clamp(((i.u or 0) - 0.2) / 0.6, 0, 1)
		local push = clamp(1 - u * 5, 0, 1) + clamp((u - 0.86) / 0.14, 0, 1)
		local stretch = sin(pi * u)
		set("Body", if u < 0.5 then 14 * stretch else -16 * stretch, 0, 0, 0, -push * 0.5, 0)
		set("Head", if u < 0.5 then -10 * stretch else 12 * stretch, 0, 0)
		set("EarL", -46 * stretch + push * 22, 0, 6); set("EarR", -46 * stretch + push * 22, 0, -6)
		local reach = if u < 0.5 then 52 * stretch else 30 * stretch
		set("FL", reach); set("FR", reach); set("BL", -58 * stretch + push * 18); set("BR", -58 * stretch + push * 18)
		set("Tail", -20 * stretch)
	elseif k == "eat" then
		set("Body", -8, 0, 0, 0, -0.15, 0); set("Head", -34 + sin(t * 16) * 5, 0, 0, 0, -0.5, 0)
		set("EarL", -12, 0, 10); set("EarR", -12, 0, -10); set("FL", 18); set("FR", 18)
	elseif k == "look" and sin(t * 0.8) > 0 then
		-- periscope: up on the haunches, paws tucked
		set("Body", 30, 0, 0, 0, 0.5, 0); set("Head", -20, i.look, 0); set("FL", 40 + sin(t * 11) * 8); set("FR", 40 - sin(t * 11) * 8); set("BL", -30); set("BR", -30)
	elseif k == "celebrate" or k == "signature" then
		local b = abs(sin(t * 7))
		set("Body", 24, sin(t * 3.5) * 18, sin(t * 7) * 8, 0, b * 1.6, 0); set("EarL", -40 * b, 0, 12); set("EarR", -40 * b, 0, -12); set("FL", 100 + sin(t * 14) * 24); set("FR", 100 - sin(t * 14) * 24); set("BL", -22 - b * 20); set("BR", -22 - b * 20); set("Head", -8, 0, sin(t * 7) * 10)
	end
end

function pose.quad(i: Input)
	local k, t, w = i.kind, i.t, i.w
	local breathe = sin(t * 2.4)
	set("Body", 0, 0, 0, 0, breathe * 0.04, 0); set("Neck", breathe * 1.2); set("Head", 0, i.look, 0); set("Jaw", 0)
	set("EarL", 0, 0, sin(t * 1.3) ^ 9 * 24); set("EarR", 0, 0, -sin(t * 1.1 + 2) ^ 9 * 24)
	-- the tail is three joints in a travelling wave
	set("Tail", 6 + sin(t * 1.6) * 5, sin(t * 2) * 14); set("Tail2", 4, sin(t * 2 - 0.8) * 18); set("Tail3", 6, sin(t * 2 - 1.6) * 22)
	for _, n in { "FL", "FR", "BL", "BR", "FL2", "FR2", "BL2", "BR2" } do set(n, 0) end
	if k == "walk" then
		legs4(w, 26, 30, TROT)
		set("Body", sin(w * 4 * pi) * 1.4, sin(w * 2 * pi) * 2, 0, 0, abs(sin(w * 2 * pi)) * 0.18, 0); set("Neck", sin(w * 4 * pi) * 4); set("Head", -sin(w * 4 * pi) * 3, i.look * 0.4)
	elseif k == "sneak" then
		-- belly low, head level, slow deliberate paws and a flicking tail tip
		legs4(w * 1.4, 32, 40, TROT)
		set("Body", -3, sin(w * 2.8 * pi) * 4, 0, 0, -0.75, 0); set("Neck", -22); set("Head", 20, sin(t * 1.2) * 16); set("Tail", -12, sin(t * 2.6) * 10); set("Tail2", -4, sin(t * 2.6 - 1) * 16); set("Tail3", 10 + max(0, sin(t * 5)) * 26, sin(t * 5) * 34); set("EarL", -16, 0, 8); set("EarR", -16, 0, -8)
	elseif k == "run" then
		legs4(w, 52, 46, GALLOP)
		local g = sin(w * 2 * pi)
		set("Body", g * 8, 0, 0, 0, abs(g) * 0.4, 0); set("Neck", -14 - g * 9); set("Head", 10 + g * 5); set("EarL", -34, 0, 8); set("EarR", -34, 0, -8); set("Tail", 12 - g * 12, 0); set("Tail2", -g * 14); set("Tail3", -g * 18)
	elseif k == "leap" then
		local u = clamp(((i.u or 0) - 0.2) / 0.6, 0, 1)
		local crouch = clamp((i.u or 0) / 0.2, 0, 1) * (if u > 0 then 0 else 1)
		set("Body", (0.5 - u) * 62 * sin(pi * min(1, u * 1.2 + 0.01)) - crouch * 5, 0, 0, 0, -crouch * 0.9, 0); set("FL", 60 * (1 - u) + crouch * 10); set("FR", 46 * (1 - u) + crouch * 10); set("BL", -58 * (1 - u) + 40 * u); set("BR", -50 * (1 - u) + 46 * u); set("Head", -20 * u); set("Tail", 30 * (1 - u) - 10); set("Tail2", 20); set("EarL", -26); set("EarR", -26)
	elseif k == "eat" then
		set("Body", -7, 0, 0, 0, -0.2, 0); set("Neck", -62); set("Head", -8 + sin(t * 3) * 4, sin(t * 0.9) * 10); set("Jaw", -8 - max(0, sin(t * 9)) * 12); set("FL", 14); set("FR", -10)
	elseif k == "look" then
		set("Neck", 10); set("Head", 4 + sin(t * 1.1) * 5, i.look); set("EarL", 6); set("EarR", 6)
	elseif k == "celebrate" then
		local b = abs(sin(t * 6))
		set("Body", 14 * b, 0, sin(t * 6) * 7, 0, b * 1.3, 0); set("FL", 34 * b); set("FR", 20 * b); set("BL", -26 * b); set("BR", -26 * b); set("Tail", 26, sin(t * 14) * 32); set("Tail2", 12, sin(t * 14 - 1) * 26); set("Head", 12, 0, sin(t * 6) * 12)
	elseif k == "signature" then
		-- rear up, hold, throw the head back
		local h = min(1, (i.u or 0) * 4)
		set("Body", 40 * h, 0, 0, 0, 2.2 * h, 0); set("FL", 40 + sin(t * 9) * 26); set("FR", 40 - sin(t * 9) * 26); set("FL2", -50); set("FR2", -50); set("BL", -40 * h); set("BR", -40 * h); set("Neck", 6); set("Head", 12 + sin(t * 4) * 8); set("Jaw", -24 * h); set("Tail", -24, sin(t * 5) * 26)
	end
end

function pose.pegasus(i: Input)
	pose.quad(i)
	local k, t = i.kind, i.t
	local f, amp, bias = 2.1, 44, 10
	if k == "glide" then f, amp, bias = 0.7, 7, 12 elseif k == "hover" then f, amp, bias = 2.8, 50, 8 elseif k == "look" or k == "eat" or k == "walk" then f, amp, bias = 0.5, 3, 62 end
	if k == "signature" or k == "celebrate" then f, amp, bias = 1.7, 46, 24 end
	local a = sin(t * f * 2 * pi)
	local lag = sin(t * f * 2 * pi - 0.9)
	set("WingL", 0, 0, -(a * amp + bias)); set("WingR", 0, 0, a * amp + bias); set("WingL2", 0, 0, -(lag * amp * 0.8)); set("WingR2", 0, 0, lag * amp * 0.8)
	if k == "fly" or k == "glide" or k == "hover" then
		-- gallops on air
		local w = t * (if k == "glide" then 0.4 else 1.3)
		for n, v in { FL = 0, FR = 0.18, BL = 0.5, BR = 0.68 } :: { [string]: number } do local s = sin((w + v) * 2 * pi); set(n, s * 34 + (if n:sub(1, 1) == "F" then 16 else -16)); set(n .. "2", if n:sub(1, 1) == "F" then -34 + s * 20 else 30 - s * 16) end
		set("Body", if k == "glide" then -4 else 4 + a * 3, 0, 0, 0, -a * 0.8, 0); set("Neck", -6 - a * 4); set("Head", 4, i.look * 0.4); set("Tail", 34 + a * 10, sin(t * 3) * 10); set("Tail2", 18 - a * 12, sin(t * 3 - 1) * 16)
	end
end

function pose.fish(i: Input)
	local k, t = i.kind, i.t
	local f, amp = 1.5, 13
	if k == "breach" then f, amp = 2.4, 20 elseif k == "look" then f, amp = 0.8, 7 end
	if k == "signature" or k == "celebrate" then f, amp = 2, 18 end
	-- S-wave from nose to tail, amplitude rising toward the fluke
	local p = t * f * 2 * pi
	set("Head", 0, sin(p + 0.8) * amp * 0.28 + i.look * 0.2); set("Body", 0, sin(p) * amp * 0.25, sin(p) * 3); set("Mid", 0, sin(p - 0.9) * amp * 0.9); set("Tail", 0, sin(p - 1.8) * amp * 1.3); set("Fluke", 0, sin(p - 2.7) * amp * 1.6)
	set("FinL", sin(t * 1.4) * 6, 0, 16 + sin(t * 2) * 7); set("FinR", sin(t * 1.4) * 6, 0, -16 - sin(t * 2) * 7); set("Dorsal", 0, 0, sin(p - 0.5) * 4); set("Jaw", -4 - max(0, sin(t * 0.8)) ^ 6 * 14)
	if k == "breach" then set("Jaw", -26); set("FinL", 0, 0, -20); set("FinR", 0, 0, 20)
	elseif k == "signature" or k == "celebrate" then set("Head", 14, sin(t * 4) * 12); set("Jaw", -20 - max(0, sin(t * 10)) * 26); set("Body", 10, sin(p) * 6, sin(t * 3) * 10) end
end

function pose.whale(i: Input)
	local k, t = i.kind, i.t
	local f, amp = 0.42, 13
	if k == "breach" then f, amp = 0.8, 22 elseif k == "signature" or k == "celebrate" then f, amp = 0.5, 20 end
	-- whales undulate vertically; the wave reaches the fluke last
	local p = t * f * 2 * pi
	set("Body", sin(p) * amp * 0.2, 0, sin(t * 0.5) * 2); set("Head", -sin(p + 0.5) * amp * 0.25, i.look * 0.15); set("Mid", sin(p - 0.8) * amp * 0.7); set("Tail", sin(p - 1.6) * amp * 1.1); set("Fluke", sin(p - 2.4) * amp * 1.7)
	set("FinL", sin(t * 0.9) * 8, -8, 14 + sin(t * 1.1) * 12); set("FinR", sin(t * 0.9 + 0.4) * 8, 8, -14 - sin(t * 1.1 + 0.4) * 12); set("FinL2", 0, 0, 8 + sin(t * 1.1 - 0.9) * 14); set("FinR2", 0, 0, -8 - sin(t * 1.1 - 0.5) * 14); set("Jaw", -2)
	if k == "breach" then set("FinL", 0, 0, -34); set("FinR", 0, 0, 34); set("FinL2", 0, 0, -26); set("FinR2", 0, 0, 26); set("Jaw", -10)
	elseif k == "signature" or k == "celebrate" then
		-- tail swings high, flippers spread one after the other, long song
		local h = min(1, (i.u or 1) * 3)
		set("Body", 12 * h + sin(p) * 3, 0, sin(t * 1.2) * 6); set("Mid", 12 * h); set("Tail", 24 * h + sin(p - 1) * 10); set("Fluke", 30 * h + sin(p - 1.8) * 22); set("FinL", 0, -10, -30 * h + sin(t * 2) * 18); set("FinR", 0, 10, 30 * h + sin(t * 2 + 1.4) * 18); set("FinL2", 0, 0, -20 * h + sin(t * 2 - 0.8) * 20); set("FinR2", 0, 0, 20 * h + sin(t * 2 + 0.6) * 20); set("Jaw", -14 * h - max(0, sin(t * 2.4)) * 10)
	end
end

function pose.turtle(i: Input)
	local k, t = i.kind, i.t
	local p = t * (if k == "swim" then 1 else 0.45) * 2 * pi
	local a = if k == "swim" then 1 else 0.45
	local s = sin(p)
	set("Body", s * 4 * a, 0, sin(t * 0.8) * 3, 0, s * 0.25, 0); set("Head", 8 + sin(p - 0.7) * 7, i.look * 0.6, 0, 0, 0, sin(t * 0.7) * 0.3)
	-- power stroke is quick, recovery feathers the flipper
	set("FL", cos(p) * 24 * a, 18 * a * s, -s * 38 * a); set("FR", cos(p) * 24 * a, -18 * a * s, s * 38 * a); set("BL", 0, -sin(p - 1) * 20 * a, -10); set("BR", 0, sin(p - 1) * 20 * a, 10); set("Tail", 0, sin(p) * 14)
	if k == "signature" or k == "celebrate" then set("Body", 18, sin(t * 3) * 30, sin(t * 6) * 8, 0, abs(sin(t * 5)) * 1.4, 0); set("FL", 0, 0, -50 + sin(t * 14) * 24); set("FR", 0, 0, 50 - sin(t * 14) * 24); set("Head", 24, 0, sin(t * 6) * 14) end
end

function pose.penguin(i: Input)
	local k, t, w = i.kind, i.t, i.w
	set("Body", 0, 0, sin(t * 1.6) * 1.5, 0, 0, 0); set("Head", sin(t * 2.2) * 2, i.look, 0); set("Beak", 0); set("WingL", 0, 0, -8 + sin(t * 2.2) * 2); set("WingR", 0, 0, 8 - sin(t * 2.2) * 2); set("FootL", 0); set("FootR", 0); set("Scarf", 4 + sin(t * 2) * 6, 0, sin(t * 1.5) * 8); set("Tail", 0, sin(t * 3) * 6)
	if k == "walk" then
		local a = w * 2 * pi
		set("Body", 3, sin(a) * 10, sin(a) * 13, 0, abs(cos(a)) * 0.12, 0); set("Head", -3, -sin(a) * 9, -sin(a) * 9); set("FootL", 0, 0, 0, 0, max(0, sin(a)) * 0.55, -cos(a) * 0.4); set("FootR", 0, 0, 0, 0, max(0, -sin(a)) * 0.55, cos(a) * 0.4); set("WingL", 0, 0, -26 - sin(a) * 10); set("WingR", 0, 0, 26 - sin(a) * 10); set("Scarf", 24, 0, sin(a) * 16)
	elseif k == "slide" then
		-- belly flop: runs, commits, rides it with wings swept back
		local g = min(1, (i.u or 1) * 7) * min(1, (1 - (i.u or 0)) * 7)
		set("Body", -84 * g, 0, sin(t * 5) * 6 * g, 0, 1.0 * g, 0); set("Head", 62 * g, sin(t * 3) * 8); set("WingL", -40 * g, 0, -48 * g); set("WingR", -40 * g, 0, 48 * g); set("FootL", -70 * g); set("FootR", -70 * g); set("Scarf", 80 * g + sin(t * 18) * 10, 0, sin(t * 15) * 14); set("Tail", 30 * g)
	elseif k == "eat" then
		set("Body", -30, 0, 0, 0, 0.1, 0); set("Head", -34 + max(0, sin(t * 6)) * 30); set("Beak", -max(0, sin(t * 12)) * 20); set("WingL", 0, 0, -34); set("WingR", 0, 0, 34)
	elseif k == "look" then
		set("Head", 8, i.look, sin(t * 1.4) * 14)
	elseif k == "signature" or k == "celebrate" then
		local b = abs(sin(t * 7)); set("Body", 0, sin(t * 3.5) * 24, sin(t * 7) * 14, 0, b * 1.5, 0); set("WingL", 0, 0, -90 - sin(t * 22) * 34); set("WingR", 0, 0, 90 + sin(t * 22) * 34); set("Head", 18, 0, -sin(t * 7) * 12); set("Beak", -18); set("FootL", 0, 0, 0, 0, -b * 0.4, 0); set("FootR", 0, 0, 0, 0, -b * 0.4, 0); set("Scarf", -40 * b, 0, 0)
	end
end

function pose.mammoth(i: Input)
	local k, t, w = i.kind, i.t, i.w
	local br = sin(t * 1.5)
	set("Body", br * 0.6, 0, 0, 0, br * 0.1, 0); set("Head", br * 1.4, i.look * 0.6, 0); set("EarL", 0, 10 + sin(t * 1.8) * 14); set("EarR", 0, -10 - sin(t * 1.8 + 0.6) * 14); set("Tail", 6, 0, sin(t * 2.3) * 22)
	set("Trunk1", 4 + sin(t * 1.1) * 6, 0, sin(t * 0.8) * 6); set("Trunk2", 6 + sin(t * 1.1 - 0.8) * 9, 0, sin(t * 0.8 - 0.7) * 9); set("Trunk3", 10 + sin(t * 1.1 - 1.6) * 14)
	set("FL", 0); set("FR", 0); set("BL", 0); set("BR", 0)
	if k == "walk" or k == "run" then
		-- heavy: body drops as each foot plants
		local amp = if k == "run" then 34 else 21
		legs4(w, amp, 0, { 0, 0.5, 0.25, 0.75 })
		set("Body", sin(w * 4 * pi) * 1.6, 0, sin(w * 2 * pi) * 3.4, 0, -abs(sin(w * 2 * pi)) * 0.5, 0); set("Head", sin(w * 4 * pi + 0.6) * 5, sin(w * 2 * pi) * 4); set("Trunk1", 8 + sin(w * 4 * pi) * 8, 0, sin(w * 2 * pi) * 12); set("Trunk2", 8, 0, sin(w * 2 * pi - 0.8) * 18)
	elseif k == "eat" then
		local c = (sin(t * 1.4) + 1) / 2
		set("Head", -8 + c * 6); set("Trunk1", -4 + c * 14); set("Trunk2", -10 - c * 64); set("Trunk3", -20 - c * 84)
	elseif k == "signature" or k == "celebrate" then
		-- trumpet: rear, trunk high, ears flared
		local h = min(1, (i.u or 1) * 3)
		set("Body", 17 * h, 0, sin(t * 3) * 2, 0, 1.6 * h, 0); set("FL", 34 * h + sin(t * 6) * 14); set("FR", 22 * h - sin(t * 6) * 14); set("BL", -17 * h); set("BR", -17 * h); set("Head", 16 * h + sin(t * 8) * 3); set("Trunk1", 66 * h + sin(t * 12) * 4); set("Trunk2", 44 * h); set("Trunk3", 34 * h + sin(t * 14) * 10); set("EarL", 0, 62 * h + sin(t * 10) * 8); set("EarR", 0, -62 * h - sin(t * 10) * 8)
	end
end

function pose.crab(i: Input)
	local k, t, w = i.kind, i.t, i.w
	set("Body", 0, 0, 0, 0, sin(t * 2) * 0.08 - 0.1, 0); set("EyeL", sin(t * 1.3) * 8, i.look * 0.4, sin(t * 0.9) * 8); set("EyeR", sin(t * 1.7 + 1) * 8, i.look * 0.4, -sin(t * 1.1) * 8)
	set("ArmL", 0, sin(t * 1.2) * 6); set("ArmR", 0, -sin(t * 1.2 + 0.7) * 6); set("ClawL", sin(t * 1.5) * 5); set("ClawR", sin(t * 1.5 + 1) * 5); set("PinchL", 12 + max(0, sin(t * 2)) ^ 4 * 24); set("PinchR", 12 + max(0, sin(t * 2 + 2)) ^ 4 * 24)
	for n = 1, 3 do set("L" .. n, 0); set("R" .. n, 0) end
	if k == "scuttle" then
		for n = 1, 3 do
			local a, b = (w * 2 + n / 3) * 2 * pi, (w * 2 + n / 3 + 0.5) * 2 * pi
			set("L" .. n, 0, 0, sin(a) * 26, 0, max(0, cos(a)) * 0.6, 0); set("R" .. n, 0, 0, sin(b) * 26, 0, max(0, cos(b)) * 0.6, 0)
		end
		set("Body", 0, 0, sin(w * 8 * pi) * 3, 0, abs(sin(w * 4 * pi)) * 0.25, 0); set("ArmL", 22, 0, 0); set("ArmR", 22, 0, 0)
	elseif k == "eat" then
		local a = sin(t * 7); set("ArmL", -6 + a * 14, -36); set("ArmR", -6 - a * 14, 36); set("PinchL", 20 - a * 14); set("PinchR", 20 + a * 14)
	elseif k == "signature" or k == "celebrate" then
		local s = sin(t * 9); set("Body", 10, 0, sin(t * 4.5) * 9, 0, abs(s) * 0.7, 0); set("ArmL", 64 + s * 14, 14); set("ArmR", 64 - s * 14, -14); set("ClawL", 20); set("ClawR", 20); set("PinchL", 34 * max(0, s)); set("PinchR", 34 * max(0, -s)); set("EyeL", 0, 0, 14); set("EyeR", 0, 0, -14)
	end
end

function pose.dragon(i: Input)
	local k, t = i.kind, i.t
	local f, amp, bias = 1.15, 42, 6
	if k == "glide" then f, amp, bias = 0.35, 6, 10 elseif k == "look" then f, amp, bias = 0.4, 3, 38 elseif k == "signature" or k == "celebrate" then f, amp, bias = 0.9, 46, 18 end
	local p = t * f * 2 * pi
	-- downstroke snaps, upstroke folds the outer wing
	local a = sin(p + 0.35 * sin(p))
	local fold = max(0, cos(p))
	set("WingL", 0, 0, -(a * amp + bias)); set("WingR", 0, 0, a * amp + bias); set("WingL2", 0, fold * 16, -(sin(p - 1) * amp * 0.75 - fold * 14)); set("WingR2", 0, -fold * 16, sin(p - 1) * amp * 0.75 - fold * 14)
	set("Body", if k == "glide" then -5 else 5 - a * 5, 0, 0, 0, -a * 1.5, 0); set("Neck", -34 + a * 5); set("Neck2", -12 - a * 4); set("Head", 40 - a * 4, i.look * 0.4 + sin(t * 0.9) * 8); set("Jaw", -4 - max(0, sin(t * 1.1)) ^ 8 * 22)
	set("Tail", 6 + a * 7, sin(t * 1.4) * 10); set("Tail2", 4 + sin(p - 1) * 9, sin(t * 1.4 - 0.8) * 14); set("Tail3", sin(p - 2) * 12, sin(t * 1.4 - 1.6) * 20)
	set("FL", -52); set("FR", -52); set("BL", -62); set("BR", -62)
	if k == "look" then set("FL", 0); set("FR", 0); set("BL", 0); set("BR", 0); set("Neck", 0); set("Neck2", 0); set("Head", 0, i.look)
	elseif k == "signature" or k == "celebrate" then local h = min(1, (i.u or 1) * 3); set("Body", 22 * h, 0, 0, 0, -a * 2, 0); set("Neck", 14 * h); set("Neck2", 12 * h); set("Head", 10 * h + sin(t * 16) * 3); set("Jaw", -44 * h); set("FL", -10); set("FR", -10); set("BL", -34); set("BR", -34) end
end

function pose.manta(i: Input)
	local k, t = i.kind, i.t
	local f, amp = 0.55, 30
	if k == "glide" then f, amp = 0.3, 13 elseif k == "signature" or k == "celebrate" then f, amp = 0.6, 42 end
	local p = t * f * 2 * pi
	set("Body", sin(p + 0.6) * 5, 0, sin(t * 0.6) * 5, 0, -sin(p) * 0.9, 0); set("WingL", 0, 0, -sin(p) * amp); set("WingR", 0, 0, sin(p) * amp); set("WingL2", 0, 0, -sin(p - 1.1) * amp * 1.15); set("WingR2", 0, 0, sin(p - 1.1) * amp * 1.15)
	set("HornL", 0, sin(t * 1.4) * 10); set("HornR", 0, -sin(t * 1.4) * 10); set("Tail", sin(p - 1) * 9, sin(t) * 7); set("Tail2", sin(p - 1.8) * 13, sin(t - 0.7) * 11); set("Tail3", sin(p - 2.6) * 18, sin(t - 1.4) * 15)
	if k == "signature" or k == "celebrate" then set("Body", 16, 0, sin(t * 1.6) * 24, 0, 0, 0) end
end

-- Curl up in the capture bubble; shared by every body plan.
local function captured(rig: any, i: Input)
	for name, j in rig.joints do
		local s = sin(i.t * 6 + #name)
		j.tr = Vector3.new(24 + s * 10, s * 8, if name:sub(-1) == "L" or name:sub(1, 1) == "L" then -16 else 16)
	end
	set("Body", -14, 0, sin(i.t * 5) * 12, 0, sin(i.t * 4) * 0.4, 0)
end

function Rig.update(self: any, dt: number, kindOfRig: string, input: Input)
	J = self.joints
	for _, j in J do j.tp = V0 end
	if input.kind == "captured" then captured(self, input) else pose[kindOfRig](input) end
	local steps = max(1, math.ceil(min(dt, 0.12) * 90))
	local h = min(dt, 0.12) / steps
	local s = self.scale
	for _, j in J do
		local w2, c = j.w * j.w, 2 * j.d * j.w
		for _ = 1, steps do
			j.rv += ((j.tr - j.r) * w2 - j.rv * c) * h
			j.r += j.rv * h
			j.pv += ((j.tp - j.p) * w2 - j.pv * c) * h
			j.p += j.pv * h
		end
		local b, r, p = j.base, j.r, j.p
		j.motor.C0 = CFrame.new((b.Position + p) * s) * b.Rotation * CFrame.Angles(r.X * 0.0174533, r.Y * 0.0174533, r.Z * 0.0174533)
	end
	self.blink -= dt
	if self.blink <= 0 then
		self.blinking = not self.blinking
		self.blink = if self.blinking then 0.11 else 1.6 + math.random() * 4
		for _, lid in self.lids do lid.Transparency = if self.blinking then 0 else 1 end
	end
end

function Rig.setScale(self: any, scale: number)
	if abs(scale - self.scale) > self.scale * 0.002 then
		self.scale = scale
		self.model:ScaleTo(scale)
	end
end

return Rig
