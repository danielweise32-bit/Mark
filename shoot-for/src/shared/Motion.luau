--!strict
-- Deterministic creature movement. The server decides *segments* ("hop from A to B starting at
-- T"); everyone samples the same function with the shared server clock. The server never has to
-- simulate models, and a shot can be validated against exactly what the shooter saw.
local World = require(script.Parent.World)
local Creatures = require(script.Parent.Creatures)

export type Segment = { k: string, t: number, d: number, a: Vector3, b: Vector3, c: number, v: number }
-- k kind, t start, d duration, a from, b to, c curve (sideways bow in studs), v speed

local Motion = {}
local STILL = { eat = true, look = true, hover = true }
local AIR = { fly = true, glide = true, hover = true }
Motion.Still = STILL

local function flat(v: Vector3): Vector3 return Vector3.new(v.X, 0, v.Z) end

-- Fraction of the path covered at time u. Ground animals accelerate and brake; swimmers and
-- flyers keep constant speed so consecutive segments flow into each other.
local RAMP = 0.12
local function progress(k: string, medium: string, u: number): number
	if medium ~= "ground" or k == "hop" then return u end
	local e = if u < RAMP then u * u / (2 * RAMP) elseif u > 1 - RAMP then (1 - RAMP) - (1 - u) ^ 2 / (2 * RAMP) else u - RAMP / 2
	return e / (1 - RAMP)
end

local function track(sp: Creatures.Species, seg: Segment, u: number): (Vector3, number)
	local e = progress(seg.k, sp.medium, u)
	local p = seg.a:Lerp(seg.b, e)
	local dir = flat(seg.b - seg.a)
	if dir.Magnitude > 0.1 and seg.c ~= 0 then
		local side = Vector3.new(-dir.Z, 0, dir.X).Unit
		p += side * math.sin(math.pi * e) ^ 2 * seg.c
	end
	return p, e
end

local function height(sp: Creatures.Species, seg: Segment, u: number, p: Vector3, e: number): number
	local k = seg.k
	if AIR[k] then
		local bob = if k == "glide" then -math.sin(math.pi * u) * 9 else math.sin((seg.t + u * seg.d) * 2.6) * 1.3
		return p.Y + bob
	elseif sp.medium == "water" then
		local surface = World.biomeAt(p.Z).swimY or 0
		if k == "breach" then
			-- dive, burst out, arc over, splash back in
			local s = math.sin(math.pi * math.clamp((u - 0.28) / 0.5, 0, 1))
			local dip = math.sin(math.pi * math.clamp(u / 0.28, 0, 1)) + math.sin(math.pi * math.clamp((u - 0.78) / 0.22, 0, 1))
			return surface - sp.length * 0.05 + s * (10 + sp.length * 0.42) - dip * sp.length * 0.12
		end
		return surface - sp.length * 0.05 + math.sin((seg.t + u * seg.d) * 1.5) * 0.5
	end
	local y = World.groundY(p.X, p.Z)
	if k == "hop" then
		local dist = (seg.b - seg.a).Magnitude * e
		local len = sp.hopLength or 9
		y += math.sin(math.pi * ((dist / len) % 1)) * (sp.hopHeight or 4)
	elseif k == "leap" then
		y += math.sin(math.pi * math.clamp((u - 0.2) / 0.6, 0, 1)) * (sp.hopHeight or 4) * 2
	elseif k == "run" and sp.hopHeight then
		local dist = (seg.b - seg.a).Magnitude * e
		y += math.sin(math.pi * ((dist / (sp.hopLength or 20)) % 1)) * sp.hopHeight * 0.22
	end
	return y
end

function Motion.position(sp: Creatures.Species, seg: Segment, now: number): Vector3
	local u = math.clamp((now - seg.t) / seg.d, 0, 1)
	local p, e = track(sp, seg, u)
	return Vector3.new(p.X, height(sp, seg, u, p, e), p.Z)
end

-- World CFrame of the creature's root, its ground speed, and whether it is off the ground.
function Motion.sample(sp: Creatures.Species, seg: Segment, now: number): (CFrame, number, boolean)
	local p = Motion.position(sp, seg, now)
	local dir = flat(seg.b - seg.a)
	if STILL[seg.k] then
		-- For stationary segments `b` is only a facing hint.
		local look = if dir.Magnitude > 0.05 then dir.Unit else Vector3.new(0, 0, 1)
		return CFrame.lookAt(p, p + look), 0, seg.k == "hover"
	end
	local eps = math.min(0.05, seg.d * 0.02)
	local t0 = math.clamp(now, seg.t + eps, seg.t + seg.d - eps)
	local q0, q1 = Motion.position(sp, seg, t0 - eps), Motion.position(sp, seg, t0 + eps)
	local step = q1 - q0
	local h = flat(step)
	local look = if h.Magnitude > 1e-4 then h.Unit else dir.Unit
	local cf = CFrame.lookAt(p, p + look)
	if seg.k == "breach" then
		cf *= CFrame.Angles(math.clamp(math.atan2(step.Y, h.Magnitude), -1.15, 1.15), 0, 0)
	elseif seg.k == "glide" or seg.k == "fly" then
		cf *= CFrame.Angles(math.clamp(math.atan2(step.Y, h.Magnitude), -0.5, 0.5), 0, 0)
	elseif seg.k == "scuttle" then
		cf *= CFrame.Angles(0, math.rad(80), 0) -- crabs travel sideways
	end
	local u = math.clamp((now - seg.t) / seg.d, 0, 1)
	local air = AIR[seg.k] or (seg.k == "leap" and u > 0.22 and u < 0.78) or (seg.k == "breach" and u > 0.32 and u < 0.74) or false
	if seg.k == "hop" then air = p.Y - World.groundY(p.X, p.Z) > 2 end
	return cf, seg.v, air
end

-- Ray against an oriented box, in the box's space. Returns distance along the ray or nil.
function Motion.rayBox(cf: CFrame, center: Vector3, half: Vector3, origin: Vector3, dir: Vector3, grow: number): number?
	local o = cf:PointToObjectSpace(origin) - center
	local d = cf:VectorToObjectSpace(dir)
	local h = half + Vector3.new(grow, grow, grow)
	local tmin, tmax = 0, math.huge
	for _, axis in { "X", "Y", "Z" } do
		local oa, da, ha = (o :: any)[axis] :: number, (d :: any)[axis] :: number, (h :: any)[axis] :: number
		if math.abs(da) < 1e-8 then
			if math.abs(oa) > ha then return nil end
		else
			local t1, t2 = (-ha - oa) / da, (ha - oa) / da
			if t1 > t2 then t1, t2 = t2, t1 end
			tmin, tmax = math.max(tmin, t1), math.min(tmax, t2)
			if tmin > tmax then return nil end
		end
	end
	return tmin
end

-- Nearest of body/head along the ray, plus whether it was the head. A little forgiveness is
-- added with distance so long shots reward aim rather than pixel luck.
function Motion.hitTest(sp: Creatures.Species, cf: CFrame, origin: Vector3, dir: Vector3): (number?, boolean)
	local dist = (cf.Position - origin).Magnitude
	local grow = 0.35 + dist * 0.0011
	local head = Motion.rayBox(cf, sp.head[1], sp.head[2], origin, dir, grow * 0.6)
	local body = Motion.rayBox(cf, sp.hit[1], sp.hit[2], origin, dir, grow)
	if head and (not body or head <= body + sp.head[2].Z) then return head, true end
	return body, false
end

return Motion
