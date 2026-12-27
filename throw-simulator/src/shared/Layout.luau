-- Where everything stands. The server builds invisible floors and walls from this and checks
-- distances against it; every client builds what is seen in the same places.
--
-- The lobby is at z > 12. The throwing platform is z 0 to 12. From there the valley runs towards
-- -z: a lane at y -15 between two walls, a ledge on either side at y 25, and a rim at y 65.
-- "d" below is the distance down a world from its own start.
local Data = require(script.Parent.Data)
local Config = require(script.Parent.Config)
local V = Vector3.new
local L, R, FY, LY, LEDGE = Config.LEFT_X, Config.RIGHT_X, Config.FLOOR_Y, Config.LIP_Y, Config.LEDGE
local LEN = Data.LENGTH

local Layout = {}
Layout.END = -LEN * #Data.WORLDS -- the castle stands here
Layout.BACK = Layout.END - 108 -- and the court in front of it ends here

function Layout.z(world: number, d: number): number
	return -(world - 1) * LEN - d
end
-- In the kingdom the ledges are the terraces on top of the palace fronts: higher and narrower.
local COUNT = #Data.WORLDS
function Layout.ledgeY(world: number): number
	return if world == COUNT then 30.4 else LY
end
function Layout.ledgeDepth(world: number): number
	return if world == COUNT then 27 else LEDGE
end
local function at(world: number, x: number, d: number, y: number?): Vector3
	return V(x, y or (if x < L or x > R then Layout.ledgeY(world) else FY), Layout.z(world, d))
end
Layout.at = at

---------------------------------------------------------------- lobby
Layout.LOBBY = { x0 = -134, x1 = 130, z0 = 12, z1 = 214 }
Layout.SPAWN = V(-2, 0, 150)
-- you are "at the platform" anywhere on the studded floor
function Layout.onPlatform(p: Vector3): boolean
	return p.X > L and p.X < R and p.Z > -1 and p.Z < 13 and p.Y > -2 and p.Y < 30
end
Layout.THROW_FROM = V(-2, 5, 0)

Layout.GYM = { x0 = -74, x1 = -28, z0 = 90, z1 = 134 }
Layout.STATIONS = { V(-38, 0, 124), V(-53, 0, 124), V(-66, 0, 121), V(-66, 0, 106), V(-51, 0, 101) }
Layout.STATION_R = 6.5
function Layout.stationAt(p: Vector3): number?
	for i, s in Layout.STATIONS do
		if (V(p.X, 0, p.Z) - s).Magnitude < Layout.STATION_R and p.Y < 12 then
			return i
		end
	end
	return nil
end

-- eight plots along the sides; `side` is the direction their open front faces
Layout.PLOTS = {}
for i, z in { 48, 92, 136, 180 } do
	Layout.PLOTS[i * 2 - 1] = { at = V(-110, 0, z), side = 1 }
	Layout.PLOTS[i * 2] = { at = V(106, 0, z), side = -1 }
end
Layout.PLOT_X, Layout.PLOT_Z = 38, 34
function Layout.pen(plot: any, i: number): CFrame
	local row, col = math.floor((i - 1) / 3), (i - 1) % 3
	return CFrame.new(plot.at + V(plot.side * (7 - row * 15), 0, (col - 1) * 10.4)) * CFrame.Angles(0, -plot.side * math.pi / 2, 0)
end

---------------------------------------------------------------- worlds
-- stairs up to the ledges, with a landing of this depth at the top
Layout.LANDING = 9
Layout.STAIRS = { { x0 = L, x1 = L + 8, d0 = 150, d1 = 214 }, { x0 = R - 8, x1 = R, d0 = 230, d1 = 294 } }

-- Stepping stones from a to b with a jump between each; they swing from side to side.
local function course(a: Vector3, b: Vector3, n: number, zig: number, size: number): any
	local out = {}
	local flat = V(b.X - a.X, 0, b.Z - a.Z).Unit
	local across = V(-flat.Z, 0, flat.X)
	for i = 0, n - 1 do
		local p = a:Lerp(b, i / (n - 1))
		local s = if i == 0 or i == n - 1 then 0 else (if i % 2 == 0 then 1 else -1)
		out[i + 1] = { at = p + across * zig * s, size = if i == n - 1 then size + 5 else size }
	end
	return out
end

Layout.SITES = {}
for i = 1, #Data.WORLDS do
	local land = if i == 1 then 340 else 104 -- middle of the big building on the right ledge
	local s: any = {
		portal = at(i, -24, if i == 1 then 346 else 40),
		landmark = at(i, 52, land),
		chest = at(i, 52, land + 24),
		start = at(i, -50, 262),
		stand = at(i, -62, 262),
	}
	Layout.SITES[i] = s
end
local S = Layout.SITES
S[1].chest = at(1, 58, 306) -- on the near side of the treehouse, where the stairs come up
-- the four climbs: stones, and the animal waits at the top
S[3].start, S[3].pyramid = at(3, -44, 240), at(3, -56, 280)
S[3].stand = S[3].pyramid + V(0, 25.6, 0)
S[4].start = at(4, -50, 226)
S[4].course = course(at(4, -56, 238, 28), at(4, -56, 334, 73), 13, 4.4, 6.4)
-- out of the lava along the left wall, then over the ledge; the middle stays free for food
S[7].start = at(7, -24, 226)
S[7].course = course(at(7, -23, 240, -11.5), at(7, -25, 300, 28), 12, 4.4, 5)
table.remove(S[7].course)
for _, q in course(at(7, -29, 303, 31), at(7, -56, 336, 48), 6, 3.4, 6) do
	table.insert(S[7].course, q)
end
Layout.LAVA = { x0 = L, x1 = -8, d0 = 233, d1 = 318 }
S[9].start = at(9, -46, 226)
S[9].course = course(at(9, -46, 238, 28.5), at(9, 54, 306, 72), 13, 3.6, 7)
for _, i in { 4, 7, 9 } do
	S[i].stand = S[i].course[#S[i].course].at
end
-- bullseyes for the throwing challenges
S[5].target = at(5, -2, 210)
S[5].start, S[5].stand = at(5, -26, 250), at(5, -31, 258)
S[11].target = at(11, -2, 210)
S[11].start, S[11].stand = at(11, -26, 250), at(11, -31, 258)
S[12].target = at(12, -2, 340)
S[12].start, S[12].stand = at(12, -22, 330), V(-2, FY + 1.1, Layout.END - 88)
S[12].landmark, S[12].chest = V(-2, FY + 1.1, Layout.END - 50), V(24, FY + 1.1, Layout.END - 46)
Layout.TRIAL_R = 7

-- Ground that scenery has to keep off, as { x0, x1, d0, d1 }.
Layout.KEEP = {}
for i = 1, #Data.WORLDS do
	local k = { { L - 9, L + 11, 144, 225 }, { R - 11, R + 9, 224, 305 } }
	local function round(p: Vector3, r: number)
		local d = Layout.z(i, 0) - p.Z
		table.insert(k, { p.X - r, p.X + r, d - r, d + r })
	end
	round(S[i].portal, 10)
	round(S[i].start, 9)
	round(S[i].stand, 9)
	round(S[i].landmark, 25)
	round(S[i].chest, 7)
	if S[i].target then
		round(S[i].target, if i == 12 then 40 else 30)
	end
	if S[i].pyramid then
		round(S[i].pyramid, 25)
	end
	for _, q in S[i].course or {} do
		round(q.at, 8)
	end
	if i == 7 then
		table.insert(k, { L, -6, 230, 321 }) -- the lava lake
	end
	if i > 1 then
		table.insert(k, { -200, 200, -6, 7 }) -- the gate
	end
	Layout.KEEP[i] = k
end
function Layout.free(x: number, z: number, r: number): boolean
	local i = math.clamp(math.floor(-z / LEN) + 1, 1, #Data.WORLDS)
	local d = -z - (i - 1) * LEN
	for _, b in Layout.KEEP[i] do
		if x + r > b[1] and x - r < b[2] and d + r > b[3] and d - r < b[4] then
			return false
		end
	end
	return true
end

-- Spots spread over a world: seeded, clear of everything above and of each other.
local function scatter(world: number, seed: number, n: number, apart: number, ledges: number, left: number): any
	local rng = Random.new(seed)
	local out: any = {}
	local tries = 0
	while #out < n and tries < 4000 do
		tries += 1
		local up = rng:NextNumber() < ledges
		local x = if not up then rng:NextNumber(L + 7, R - 7) elseif rng:NextNumber() < left then rng:NextNumber(L - 26, L - 7) else rng:NextNumber(R + 7, R + 26)
		local d = rng:NextNumber(if world == 1 then 30 else 18, 384)
		local p = at(world, x, d)
		-- the big building fills the ledge on the right: nothing lies behind it
		local ok = Layout.free(x, p.Z, 3) and (x < R or (if world == 1 then d < 310 else d > 140))
		for _, q in out do
			ok = ok and (q - p).Magnitude > apart * (1 - tries / 5000)
		end
		if ok then
			table.insert(out, p)
		end
	end
	return out
end
Layout.PLANTS, Layout.THINGS = {}, {}
for i, t in Data.TRIALS do
	Layout.PLANTS[i] = scatter(i, 5000 + i, 14, 26, 0.45, 0.5)
	if t.kind == "collect" then
		Layout.THINGS[i] = scatter(i, 7000 + i, t.count, 34, t.up, t.left)
	end
end
-- and scenery stays off them
for i = 1, #Data.WORLDS do
	for _, list in { Layout.PLANTS[i], Layout.THINGS[i] or {} } do
		for _, p in list do
			local d = Layout.z(i, 0) - p.Z
			table.insert(Layout.KEEP[i], { p.X - 2.6, p.X + 2.6, d - 2.6, d + 2.6 })
		end
	end
end

---------------------------------------------------------------- places you can use
-- Walk up to one and its button appears. `r` is how close you have to be.
Layout.SPOTS = {
	{ id = "foodshop", kind = "window", window = "foods", at = V(-19, 0, 64), r = 9, label = "FOOD SHOP" },
	{ id = "workshop", kind = "window", window = "workshop", at = V(15, 0, 64), r = 9, label = "WORKSHOP" },
	{ id = "trainer", kind = "window", window = "gym", at = V(-24, 0, 96), r = 7, label = "BUY WEIGHTS" },
	{ id = "keeper", kind = "window", window = "animals", at = V(22, 0, 112), r = 9, label = "ANIMALS" },
	{ id = "quests", kind = "window", window = "quests", at = V(13, 0, 90), r = 7, label = "QUESTS" },
	{ id = "portal", kind = "window", window = "worlds", at = V(28, 0, 168), r = 9, label = "TRAVEL" },
}
for i, w in Data.WORLDS do
	table.insert(Layout.SPOTS, { id = "portal" .. i, kind = "window", window = "worlds", at = S[i].portal, r = 8, label = "TRAVEL", world = i })
	table.insert(Layout.SPOTS, { id = "trial" .. i, kind = "trial", at = S[i].start, r = Layout.TRIAL_R, label = Data.TRIALS[i].title, world = i })
	table.insert(Layout.SPOTS, { id = "chest" .. i, kind = "chest", at = S[i].chest, r = 8, label = "OPEN CHEST", world = i })
	if i > 1 then
		table.insert(Layout.SPOTS, { id = "gate" .. i, kind = "gate", at = at(i, -2, -8), r = 30, label = "OPEN " .. w.name, world = i })
	end
end
Layout.spot = {}
for _, q in Layout.SPOTS do
	Layout.spot[q.id] = q
end
Layout.CHEST_WAIT = 600 -- seconds until a chest fills up again

-- Which world somebody stands in; 0 is the lobby.
function Layout.worldOf(p: Vector3): number
	return if p.Z > 0 then 0 else math.clamp(math.floor(-p.Z / LEN) + 1, 1, #Data.WORLDS)
end
-- Where travelling puts you down.
function Layout.arrival(world: number): CFrame
	if world == 0 then
		return CFrame.new(Layout.SPAWN + V(0, 3.5, 0))
	end
	return CFrame.new(S[world].portal + V(7, 3.5, 0)) * CFrame.Angles(0, 0, 0)
end

---------------------------------------------------------------- invisible solids
function Layout.solids(parent: any): any
	local f = Instance.new("Folder")
	f.Name = "MapSolids"
	local bounds = Instance.new("Folder")
	bounds.Name = "MapBounds" -- they stop players but not food
	local function solid(into: any, name: string, class: string, cf: CFrame, size: Vector3): any
		local b: any = Instance.new(class)
		b.Name = name
		b.Anchored = true
		b.Transparency = 1
		b.CastShadow = false
		b.TopSurface = Enum.SurfaceType.Smooth
		b.BottomSurface = Enum.SurfaceType.Smooth
		b.Size = size
		b.CFrame = cf
		b.Parent = into
		return b
	end
	local function box(into: any, name: string, x0: number, y0: number, z0: number, x1: number, y1: number, z1: number)
		return solid(into, name, "Part", CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), V(x1 - x0, y1 - y0, math.abs(z1 - z0)))
	end
	-- lobby and platform
	local B = Layout.LOBBY
	box(f, "Floor", B.x0 - 20, -8, B.z0, B.x1 + 20, 0, B.z1 + 20)
	box(f, "Floor", L, -24, 0, R, 0, 12)
	box(bounds, "Wall", B.x0 - 8, 0, B.z0, B.x0, 120, B.z1)
	box(bounds, "Wall", B.x1, 0, B.z0, B.x1 + 8, 120, B.z1)
	box(bounds, "Wall", B.x0 - 8, 0, B.z1, B.x1 + 8, 120, B.z1 + 8)
	box(bounds, "Wall", B.x0 - 8, 0, 4, L - LEDGE, 160, 12)
	box(bounds, "Wall", R + LEDGE, 0, 4, B.x1 + 8, 160, 12)
	-- the valley, a world at a time
	for i = 1, COUNT do
		local z0, z1 = if i == 1 then 0 else Layout.z(i, 0), Layout.z(i, LEN)
		local zz = if i == 1 then 12 else z0
		local y, deep = Layout.ledgeY(i), Layout.ledgeDepth(i)
		box(f, "Lane", L - 2, FY - 10, z0, R + 2, FY, z1)
		box(f, "Ledge", L - LEDGE - 2, -26, zz, L, y, z1)
		box(f, "Ledge", R, -26, zz, R + LEDGE + 2, y, z1)
		box(f, "Cliff", L - LEDGE - 12, y, zz, L - deep, 65, z1)
		box(f, "Cliff", R + deep, y, zz, R + LEDGE + 12, 65, z1)
		box(bounds, "Wall", L - LEDGE - 12, 65, zz, L - deep, 260, z1)
		box(bounds, "Wall", R + deep, 65, zz, R + LEDGE + 12, 260, z1)
		for _, s in Layout.STAIRS do
			-- a wedge rises towards its own +Z, so it is turned to rise down the valley
			local a, b = Layout.z(i, s.d0), Layout.z(i, s.d1)
			solid(f, "Ramp", "WedgePart", CFrame.new((s.x0 + s.x1) / 2, (FY + y) / 2, (a + b) / 2) * CFrame.Angles(0, math.pi, 0), V(s.x1 - s.x0, y - FY, a - b))
			box(f, "Ledge", s.x0, y - 1.5, b, s.x1, y, b - Layout.LANDING)
		end
	end
	-- the court in front of the castle
	box(f, "Lane", L - 2, FY - 10, Layout.END, R + 2, FY + 1.1, Layout.BACK)
	box(f, "Cliff", L - LEDGE - 12, FY - 10, Layout.BACK - 10, R + LEDGE + 12, 260, Layout.BACK)
	box(f, "Cliff", L - 12, FY - 10, Layout.END, L - 2, 200, Layout.BACK)
	box(f, "Cliff", R + 2, FY - 10, Layout.END, R + 12, 200, Layout.BACK)
	box(bounds, "Wall", L - LEDGE - 12, 20, Layout.END - 2, L, 200, Layout.END)
	box(bounds, "Wall", R, 20, Layout.END - 2, R + LEDGE + 12, 200, Layout.END)
	-- steps from the platform down into the valley
	solid(f, "Ramp", "WedgePart", CFrame.new(L + 5, FY / 2, -14), V(10, -FY, 28))
	-- and from the lobby up to the ledges
	for _, x in { -56, 52 } do
		solid(f, "Ramp", "WedgePart", CFrame.new(x, LY / 2, 12 + 20) * CFrame.Angles(0, math.pi, 0), V(12, LY, 40))
	end
	local spawn = solid(f, "Spawn", "SpawnLocation", CFrame.new(Layout.SPAWN + V(0, 0.1, 0)), V(16, 0.4, 16))
	spawn.Neutral = true
	spawn.Duration = 0
	f.Parent = parent
	bounds.Parent = parent
	return f
end

return Layout
