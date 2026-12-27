-- The flight of a piece of food: a plain ballistic body with gravity, air drag, bounces and
-- friction. It is stepped in small slices; the caller supplies what it hits (rays into the real
-- map on the client, a flat valley floor on the server) and what the player is steering.
local Config = require(script.Parent.Config)
local Data = require(script.Parent.Data)
local V = Vector3.new
local FY = Config.FLOOR_Y

local Flight = {}
Flight.GRAVITY = 62
Flight.DRAG = 0.05 -- share of the forward speed lost each second
Flight.RADIUS = 1.1
Flight.SIDE = 46 -- studs per second sideways at full steering
Flight.LATE = 22 -- seconds after which food gets heavier and heavier
Flight.LIMIT = 45 -- and after which a flight is over whatever happens
Flight.FROM = V(-2, 6, 0) -- where the reference throw leaves the hand

-- Launch velocity for a given forward speed: weak throws go up in an arc, strong ones flat and fast.
local function lift(speed: number): number
	return math.clamp(26 + 0.16 * speed, 26, 112)
end

export type Body = { p: Vector3, v: Vector3, t: number, bounces: number, rest: boolean, still: number, peak: number }

function Flight.new(from: Vector3, speed: number, yaw: number): any
	return { p = from, v = V(-math.sin(yaw) * speed, lift(speed), -math.cos(yaw) * speed), t = 0, bounces = 0, rest = false, still = 0, peak = from.Y }
end

-- One slice. `steer` is { x = -1..1 sideways, y = -1..1 dive or glide }. `hit(p, move)` returns
-- the point, normal of the first surface in the way, or nil. `q` holds the qualities.
function Flight.step(b: any, dt: number, q: any, steer: any, hit: any): any
	b.t += dt
	local v = b.v
	-- sideways: heads for the wanted speed, quicker with better steering
	local want = steer.x * Flight.SIDE * q.steer
	local vx = v.X + (want - v.X) * math.min(1, dt * 3.4 * math.sqrt(q.steer))
	-- pulling back glides: on the way down it falls slower and gets farther. Pushing forward
	-- dives: it comes down sooner, which is how you hit a target.
	local g, drag = Flight.GRAVITY, Flight.DRAG
	if v.Y < 0 then
		g /= q.glide
	end
	b.peak = math.max(b.peak, b.p.Y)
	if steer.y > 0 and v.Y < 0 then
		g *= 1 - 0.42 * steer.y
	elseif steer.y < 0 then
		g *= 1 - 2.2 * steer.y
	end
	if b.t > Flight.LATE then
		g *= 1 + (b.t - Flight.LATE) * 0.4 -- everything comes down in the end
	end
	v = V(vx, v.Y - g * dt, v.Z * (1 - drag * dt))
	local move = v * dt
	local at, n, soft = hit(b.p, move)
	local struck
	if at then
		struck = n
		local into = v:Dot(n)
		if n.Y > 0.6 then
			-- the ground: spring back up, or roll once there is not enough left
			-- (as high as a plain fall from its highest point would, whether it dived or glided)
			local fell = math.sqrt(2 * Flight.GRAVITY / q.glide * math.max(0, b.peak - at.Y))
			local up = fell * math.min(0.82, 0.5 * q.bounce)
			b.peak = at.Y
			local keep = math.min(0.93, 0.76 + 0.06 * q.bounce)
			b.bounces += 1
			if up < 9 or b.bounces > 9 then
				up = 0
				local slow = math.max(0, 1 - dt * 3.2) * (if v.Magnitude < 14 then 0.86 else 1)
				keep = slow
			end
			v = V(v.X * keep, up, v.Z * keep)
			if soft then
				v *= 0.25
			end
		else
			-- a wall, a trunk: off it with some of the speed gone
			local out = v - n * (into * 1.45)
			v = out * 0.72
			b.bounces += 1
		end
		b.p = at + n * (Flight.RADIUS + 0.05)
	else
		b.p += move
	end
	b.v = v
	-- at rest when it has hardly moved for a moment
	if v.Magnitude < 7 then
		b.still += dt
	else
		b.still = 0
	end
	b.rest = b.still > 0.18 or b.t > Flight.LIMIT
	return struck
end

-- A valley floor without anything on it.
function Flight.flat(p: Vector3, move: Vector3): (Vector3?, Vector3?)
	local low = FY + Flight.RADIUS
	if p.Y + move.Y <= low and move.Y < 0 then
		local k = math.clamp((p.Y - low) / -move.Y, 0, 1)
		return p + move * k - V(0, Flight.RADIUS, 0), V(0, 1, 0)
	end
	return nil, nil
end

local NONE = { x = 0, y = 0 }
local PLAIN = { steer = 1, bounce = 1, glide = 1, boost = 1 }

-- Plays a throw over the flat floor. `onStep` sees the body after every slice.
function Flight.run(from: Vector3, speed: number, q: any, steer: any?, onStep: any?): any
	local b = Flight.new(from, speed, 0)
	while not b.rest do
		Flight.step(b, 1 / 60, q, steer or NONE, Flight.flat)
		if onStep then
			onStep(b)
		end
	end
	return b
end

-- Forward speed whose plain, unsteered throw ends `reach` studs out. Found by halving.
local cache: any = {}
function Flight.speedFor(reach: number): number
	local key = math.floor(reach / 5 + 0.5) * 5
	if cache[key] then
		return cache[key]
	end
	local low, high = 4, 1100
	for _ = 1, 16 do
		local mid = (low + high) / 2
		if -Flight.run(Flight.FROM, mid, PLAIN).p.Z < key then
			low = mid
		else
			high = mid
		end
	end
	cache[key] = (low + high) / 2
	return cache[key]
end

---------------------------------------------------------------- things to fly through
-- ring: speed · spring: up again · coin · clover: luck
Flight.THINGS = { ring = { r = 8.5 }, spring = { r = 8 }, coin = { r = 6.5 }, clover = { r = 6.5 } }
-- The same seed gives the server and the client the same list. Each has a place down the valley
-- (z) and across it (x); the client hangs it at the height the food is going to pass at.
function Flight.things(seed: number, speed: number, reach: number): any
	local rng = Random.new(seed)
	local out: any = {}
	local x = Config.LANE_X
	local marks: any = {}
	local next = 0.55
	local over = 1 + 1.4 * (Data.LENGTH / (Data.LENGTH + reach)) -- room for a throw that goes further
	local b = Flight.run(Flight.FROM, speed, PLAIN, nil, function(q)
		if q.t >= next and math.abs(q.v.Z) > 24 then
			table.insert(marks, -q.p.Z)
			next += 0.36
		end
	end)
	-- beyond the plain landing they carry on at the last spacing
	local last = marks[#marks] or 40
	local gap = if #marks > 1 then math.max(26, marks[#marks] - marks[#marks - 1]) else 30
	while last < -b.p.Z * over + 60 do
		last += gap
		table.insert(marks, last)
	end
	local row = 0
	for i, d in marks do
		if d > 4760 then
			break
		end
		if row <= 0 then
			x = math.clamp(x + rng:NextNumber(-17, 17), -27, 23)
		end
		local kind
		if row > 0 then
			kind, row = "coin", row - 1
			x = math.clamp(x + rng:NextNumber(-4, 4), -27, 23)
		else
			local u = rng:NextNumber()
			if u < 0.4 then
				kind, row = "coin", 2
			elseif u < 0.68 then
				kind = "ring"
			elseif u < 0.84 then
				kind = "spring"
			else
				kind = "clover"
			end
		end
		out[i] = { kind = kind, x = x, z = -d, high = rng:NextNumber(-7, 7) }
	end
	return out
end
-- What passing through one does to the body.
function Flight.take(b: any, kind: string, q: any)
	if kind == "ring" then
		b.v = V(b.v.X, math.max(b.v.Y, 0) * 0.6 + 20, b.v.Z * (1 + 0.09 * q.boost))
	elseif kind == "spring" then
		b.v = V(b.v.X, 40 + 26 * math.sqrt(q.boost), b.v.Z)
	end
end

-- The furthest this throw can possibly have gone with the things the player says they took:
-- best gliding all the way. The server never pays for more than this.
function Flight.furthest(speed: number, q: any, taken: any): number
	local list = {}
	for _, k in taken do
		if k.kind == "ring" or k.kind == "spring" then
			table.insert(list, k)
		end
	end
	table.sort(list, function(a, b)
		return a.z > b.z
	end)
	local i = 1
	local b = Flight.run(Flight.FROM, speed, q, { x = 0, y = 1 }, function(body)
		while list[i] and body.p.Z <= list[i].z do
			Flight.take(body, list[i].kind, q)
			i += 1
		end
	end)
	return -b.p.Z * 1.06 + 45
end

return Flight
