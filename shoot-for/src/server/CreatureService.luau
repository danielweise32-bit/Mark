--!strict
-- Owns every wild creature as pure data: a species plus the movement segment it is playing.
-- Clients render the same segments, so no models or physics exist on the server.
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local World = require(Shared.World)
local Creatures = require(Shared.Creatures)
local Motion = require(Shared.Motion)
local Net = require(Shared.Net)

export type Creature = { id: number, sp: Creatures.Species, vigor: number, seg: Motion.Segment, prev: Motion.Segment?, biome: World.Biome, scaredUntil: number }

local Service = {}
local live: { [number]: Creature } = {}
local queue: { [string]: { number } } = {} -- biome id -> respawn times
local nextId = 1
local rng = Random.new()
local out = { add = {} :: { any }, seg = {} :: { any }, del = {} :: { any } }

local function now(): number return workspace:GetServerTimeNow() end
local function flat(v: Vector3): Vector3 return Vector3.new(v.X, 0, v.Z) end

local function blocked(b: World.Biome, a: Vector3, c: Vector3): boolean
	local d = flat(c - a)
	local len = d.Magnitude
	for _, o in b.blockers do
		local p = Vector3.new(o.x, 0, o.z)
		local t = if len > 0.1 then math.clamp((p - flat(a)):Dot(d) / (len * len), 0, 1) else 0
		if (flat(a) + d * t - p).Magnitude < o.r then return true end
	end
	return false
end

local function bounds(b: World.Biome, sp: Creatures.Species): (number, number, number)
	local margin = 14 + sp.length * 0.45
	if b.id == "Celestial" and sp.medium == "ground" then return World.Island.rx - margin, World.Island.z - World.Island.rz + margin, World.Island.z + World.Island.rz - margin end
	return World.WALK_HALF - (if sp.length > 40 then 14 else 0), b.z1 + margin, b.z0 - margin
end

local function pickBehaviour(sp: Creatures.Species, last: string?): Creatures.Behaviour
	local total = 0
	for _, bh in sp.behaviours do
		if bh.kind ~= last or not Motion.Still[bh.kind] then total += bh.weight end
	end
	local r = rng:NextNumber() * total
	for _, bh in sp.behaviours do
		if bh.kind ~= last or not Motion.Still[bh.kind] then
			r -= bh.weight
			if r <= 0 then return bh end
		end
	end
	return sp.behaviours[1]
end

local function target(c: { sp: Creatures.Species, biome: World.Biome }, from: Vector3, heading: Vector3, dmin: number, dmax: number, away: Vector3?): Vector3?
	local hx, zmin, zmax = bounds(c.biome, c.sp)
	for attempt = 1, 14 do
		local spread = 0.5 + attempt * 0.2
		local base = if away then away else heading
		local ang = math.atan2(base.X, base.Z) + rng:NextNumber(-spread, spread)
		local d = rng:NextNumber(dmin, dmax) * (if attempt > 8 then 0.5 else 1)
		local p = flat(from) + Vector3.new(math.sin(ang), 0, math.cos(ang)) * d
		if math.abs(p.X) < hx and p.Z > zmin and p.Z < zmax and not (c.sp.medium ~= "air" and blocked(c.biome, from, p)) then return p end
	end
	-- fall back to heading home through the lane centre
	local home = Vector3.new(rng:NextNumber(-hx * 0.4, hx * 0.4), 0, rng:NextNumber(zmin + (zmax - zmin) * 0.3, zmin + (zmax - zmin) * 0.7))
	local d = home - flat(from)
	if d.Magnitude < 1 then return nil end
	return flat(from) + d.Unit * math.min(d.Magnitude, dmax)
end

local function nextSegment(c: Creature, t0: number, scareFrom: Vector3?): Motion.Segment
	local sp = c.sp
	local endPos = Motion.position(sp, c.seg, t0)
	local heading = flat(c.seg.b - c.seg.a)
	heading = if heading.Magnitude > 0.1 then heading.Unit else Vector3.new(0, 0, 1)
	local bh: Creatures.Behaviour
	local away: Vector3? = nil
	if scareFrom then
		local d = flat(endPos - scareFrom)
		away = if d.Magnitude > 0.5 then d.Unit else heading
		bh = { kind = sp.flee, weight = 1, speed = sp.fleeSpeed, dist = { 60, 100 }, time = nil }
	else
		bh = pickBehaviour(sp, c.seg.k)
	end
	local y = endPos.Y
	if sp.altitude then y = rng:NextNumber(sp.altitude[1], sp.altitude[2]) end
	local pause = bh.time
	if pause then
		local a = Vector3.new(endPos.X, if sp.altitude then c.seg.b.Y else 0, endPos.Z)
		return { k = bh.kind, t = t0, d = rng:NextNumber(pause[1], pause[2]), a = a, b = a + heading, c = 0, v = 0 }
	end
	local p = target(c, endPos, heading, bh.dist[1], bh.dist[2], away)
	if not p then return { k = "look", t = t0, d = 1, a = Vector3.new(endPos.X, c.seg.b.Y, endPos.Z), b = Vector3.new(endPos.X, c.seg.b.Y, endPos.Z) + heading, c = 0, v = 0 } end
	local startY = if sp.altitude then c.seg.b.Y else 0
	local a, b = Vector3.new(endPos.X, startY, endPos.Z), Vector3.new(p.X, if sp.altitude then y else 0, p.Z)
	local len = flat(b - a).Magnitude
	if bh.kind == "hop" and sp.hopLength then
		-- whole number of hops, so every hop lands before the next segment begins
		local hops = math.max(1, math.round(len / sp.hopLength))
		b = a + flat(b - a).Unit * hops * sp.hopLength
		len = hops * sp.hopLength
	end
	local curve = if sp.medium == "ground" and bh.kind ~= "walk" and bh.kind ~= "sneak" then 0 else rng:NextNumber(-0.16, 0.16) * len
	if math.abs((a.X + b.X) / 2 + curve) > World.WALK_HALF then curve = 0 end
	return { k = bh.kind, t = t0, d = math.max(0.4, len / bh.speed), a = a, b = b, c = curve, v = bh.speed }
end

local function rollSpecies(b: World.Biome): Creatures.Species
	local list = Creatures.ByBiome[b.id]
	local total = 0
	for _, s in list do total += s.weight end
	local r = rng:NextNumber() * total
	for _, s in list do
		r -= s.weight
		if r <= 0 then return s end
	end
	return list[1]
end

function Service.spawn(b: World.Biome, scatter: boolean): Creature
	local sp = rollSpecies(b)
	local hx, zmin, zmax = bounds(b, sp)
	local t = now()
	local seg: Motion.Segment
	if scatter or #b.caves == 0 or sp.length > 24 or sp.medium == "water" then
		local pos: Vector3
		for _ = 1, 20 do
			local edge = if scatter then rng:NextNumber(-hx, hx) else hx * (if rng:NextNumber() < 0.5 then -1 else 1) * 0.96
			pos = Vector3.new(edge, 0, rng:NextNumber(zmin, zmax))
			if not blocked(b, pos, pos) then break end
		end
		if sp.altitude then pos += Vector3.new(0, rng:NextNumber(sp.altitude[1], sp.altitude[2]), 0) end
		seg = { k = if sp.medium == "water" or sp.medium == "air" then sp.behaviours[1].kind else "look", t = t, d = rng:NextNumber(0.5, 2.5), a = pos, b = pos + Vector3.new(-math.sign(pos.X) * 2, 0, rng:NextNumber(-1, 1)), c = 0, v = 0 }
	else
		-- trot out of a cave mouth
		local cave = b.caves[rng:NextInteger(1, #b.caves)]
		local a = Vector3.new(cave.side * (World.HALF_WIDTH - 1), 0, cave.z)
		local e = Vector3.new(cave.side * rng:NextNumber(44, 58), 0, cave.z + rng:NextNumber(-6, 6))
		local speed = math.max(10, sp.behaviours[1].speed)
		seg = { k = sp.behaviours[1].kind, t = t, d = (e - a).Magnitude / speed, a = a, b = e, c = 0, v = speed }
	end
	local roll = rng:NextNumber()
	local c: Creature = { id = nextId, sp = sp, vigor = if roll < 0.7 then 1 elseif roll < 0.94 then 2 else 3, seg = seg, biome = b, scaredUntil = 0 }
	nextId += 1
	live[c.id] = c
	table.insert(out.add, { c.id, sp.id, c.vigor, seg })
	return c
end

function Service.remove(id: number, by: Player?)
	local c = live[id]
	if not c then return end
	live[id] = nil
	table.insert(out.del, { id, by and by.UserId or 0 })
	local q = queue[c.biome.id] or {}
	table.insert(q, now() + rng:NextNumber(Config.RespawnDelay.Min, Config.RespawnDelay.Max))
	queue[c.biome.id] = q
end

-- CFrame as it was at time t. Keeps one previous segment for lag compensation.
function Service.sample(c: Creature, t: number): (CFrame, number, boolean)
	local seg = if t < c.seg.t and c.prev then c.prev else c.seg
	return Motion.sample(c.sp, seg, t)
end

-- Near misses startle animals into running away.
function Service.scare(pos: Vector3, radius: number)
	local t = now()
	for _, c in live do
		if t > c.scaredUntil and (Motion.position(c.sp, c.seg, t) - pos).Magnitude < radius + c.sp.length * 0.4 then
			c.scaredUntil = t + 4
			c.prev = c.seg
			c.seg = nextSegment(c, t, pos)
			table.insert(out.seg, { c.id, c.seg, true })
		end
	end
end

function Service.all(): { [number]: Creature } return live end

function Service.snapshot(): { any }
	local list = {}
	for _, c in live do table.insert(list, { c.id, c.sp.id, c.vigor, c.seg }) end
	return list
end

function Service.start()
	for _, b in World.Biomes do
		for _ = 1, Config.PopulationPerBiome do Service.spawn(b, true) end
	end
	table.clear(out.add)
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.1 then return end
		acc = 0
		local t = now()
		for _, c in live do
			local fin = c.seg.t + c.seg.d
			if t >= fin then
				local new = nextSegment(c, fin, nil)
				c.prev = c.seg
				c.seg = new
				table.insert(out.seg, { c.id, new })
			end
		end
		for id, q in queue do
			for i = #q, 1, -1 do
				if t >= q[i] then
					table.remove(q, i)
					Service.spawn(World.ById[id], false)
				end
			end
		end
		if #out.add + #out.seg + #out.del > 0 then
			Net.get("Creatures"):FireAllClients(out)
			out = { add = {}, seg = {}, del = {} }
		end
	end)
end

return Service
