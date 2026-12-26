--!strict
-- Single source of truth for the valley's layout.
-- The map bake, server hit-validation and creature movement all read this file, so the
-- ground a creature walks on is always the ground you can see.
export type Mound = { x: number, z: number, rx: number, rz: number, steps: number }
export type Biome = {
	id: string, name: string, order: number, z0: number, z1: number, floorY: number, swimY: number?,
	price: number, needSpecies: number, color: Color3, objective: string,
	mounds: { Mound }, caves: { { side: number, z: number } }, blockers: { { x: number, z: number, r: number } },
}

local World = {}
World.HALF_WIDTH = 90
World.WALK_HALF = 66
World.CELL = 5
World.STEP = 3
World.PLATEAU_Y = 64
World.WALL_TOP = 60
World.PLOTS = 6
World.PLOT_WIDTH = 40
World.KILL_Y = 30

local function m(x: number, z: number, rx: number, rz: number, steps: number): Mound
	return { x = x, z = z, rx = rx, rz = rz, steps = steps }
end
local function cave(side: number, z: number) return { side = side, z = z } end
local function block(x: number, z: number, r: number) return { x = x, z = z, r = r } end

World.Biomes = {
	{
		id = "Meadow", name = "Sunny Meadow", order = 1, z0 = 0, z1 = -340, floorY = 0, price = 0, needSpecies = 0,
		color = Color3.fromRGB(110, 214, 74), objective = "Scope in and capture a creature!",
		mounds = { m(-72, -120, 30, 46, 5), m(-60, -98, 20, 22, 7), m(74, -190, 32, 52, 6), m(66, -160, 16, 18, 8), m(8, -262, 34, 22, 3), m(-84, -286, 26, 40, 5), m(84, -310, 22, 24, 4), m(-18, -168, 15, 12, 1) },
		caves = { cave(-1, -196), cave(-1, -238), cave(1, -100), cave(1, -262) },
		blockers = { block(-34, -205, 9), block(38, -112, 9), block(30, -300, 9) },
	},
	{
		id = "Reef", name = "Crystal Reef", order = 2, z0 = -340, z1 = -680, floorY = -30, swimY = -2, price = 2500, needSpecies = 2,
		color = Color3.fromRGB(56, 200, 255), objective = "Razorfins never stop. Track, then fire!",
		mounds = { m(-70, -430, 26, 30, 11), m(76, -520, 24, 36, 11), m(-78, -610, 20, 26, 11), m(20, -590, 22, 16, 4), m(-20, -480, 26, 20, 3), m(40, -410, 18, 18, 4) },
		caves = { cave(-1, -500), cave(1, -440), cave(-1, -560), cave(1, -610) },
		blockers = { block(-66, -430, 26), block(74, -520, 26), block(-74, -610, 24) },
	},
	{
		id = "Frostfall", name = "Frostfall", order = 3, z0 = -680, z1 = -1020, floorY = 0, price = 15000, needSpecies = 4,
		color = Color3.fromRGB(176, 226, 255), objective = "Penguins slide in straight lines. Use it.",
		mounds = { m(-78, -760, 30, 44, 7), m(78, -830, 30, 56, 8), m(-66, -930, 34, 40, 6), m(40, -960, 26, 24, 3), m(-20, -730, 22, 14, 2), m(80, -740, 20, 22, 5) },
		caves = { cave(-1, -840), cave(1, -770), cave(1, -930), cave(-1, -985) },
		blockers = { block(-34, -880, 9), block(44, -790, 9) },
	},
	{
		id = "Volcano", name = "Volcanic Kingdom", order = 4, z0 = -1020, z1 = -1360, floorY = 0, price = 75000, needSpecies = 6,
		color = Color3.fromRGB(255, 112, 42), objective = "Track the wyrm's glide, then fire.",
		mounds = { m(-70, -1100, 32, 46, 8), m(-80, -1220, 28, 40, 10), m(76, -1160, 30, 50, 9), m(70, -1290, 32, 40, 7), m(-46, -1310, 28, 26, 5) },
		caves = { cave(-1, -1160), cave(1, -1090), cave(1, -1230), cave(-1, -1290) },
		blockers = { block(-30, -1180, 9), block(36, -1120, 9) },
	},
	{
		id = "Celestial", name = "Celestial Islands", order = 5, z0 = -1360, z1 = -1760, floorY = 24, price = 350000, needSpecies = 8,
		color = Color3.fromRGB(255, 214, 110), objective = "The longest shot in the valley.",
		mounds = { m(-40, -1500, 24, 40, 4), m(44, -1560, 26, 40, 5), m(0, -1610, 40, 20, 7) },
		caves = {}, blockers = { block(0, -1604, 26) },
	},
} :: { Biome }

World.ById = {} :: { [string]: Biome }
for _, b in World.Biomes do World.ById[b.id] = b end

-- Main celestial island footprint (everything else up there is scenery).
World.Island = { x = 0, z = -1545, rx = 78, rz = 92 }

function World.biomeAt(z: number): Biome
	for _, b in World.Biomes do
		if z > b.z1 then return b end
	end
	return World.Biomes[#World.Biomes]
end

-- Terrace level of one 5-stud cell.
function World.level(b: Biome, cx: number, cz: number): number
	local best = 0
	for _, md in b.mounds do
		local d = math.abs((cx - md.x) / md.rx) ^ 3 + math.abs((cz - md.z) / md.rz) ^ 3
		if d < 1 then
			local l = math.ceil(md.steps * (1 - d ^ 0.55))
			if l > best then best = l end
		end
	end
	return best
end

local function cellHeight(b: Biome, i: number, j: number): number
	return b.floorY + World.level(b, (i + 0.5) * World.CELL, (j + 0.5) * World.CELL) * World.STEP
end

-- Continuous ground height for feet: bilinear across terrace cells.
function World.groundY(x: number, z: number): number
	local b = World.biomeAt(z)
	local gx, gz = x / World.CELL - 0.5, z / World.CELL - 0.5
	local i, j = math.floor(gx), math.floor(gz)
	local fx, fz = gx - i, gz - j
	local a = cellHeight(b, i, j) * (1 - fx) + cellHeight(b, i + 1, j) * fx
	local c = cellHeight(b, i, j + 1) * (1 - fx) + cellHeight(b, i + 1, j + 1) * fx
	return a * (1 - fz) + c * fz
end

function World.plotX(index: number): number
	return (index - (World.PLOTS + 1) / 2) * World.PLOT_WIDTH
end

-- Decks sit closer together than the lawns behind them, so all six look between the cliffs.
function World.deckX(index: number): number
	return (index - (World.PLOTS + 1) / 2) * 28
end

-- Where a player stands to shoot, facing down the valley.
function World.deckCFrame(index: number): CFrame
	return CFrame.new(World.deckX(index), World.PLATEAU_Y + 5.4, -9)
end

-- Centre of the plot's sanctuary lawn.
function World.sanctuaryCenter(index: number): Vector3
	return Vector3.new(World.plotX(index), World.PLATEAU_Y, 42)
end

return World
