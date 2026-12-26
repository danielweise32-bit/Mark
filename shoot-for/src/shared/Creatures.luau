--!strict
-- Species data. Art lives in ReplicatedStorage.Assets.Creatures under the same id.
-- `hit` / `head` are oriented boxes in the creature's root space: { centre, halfSize }.
export type Behaviour = { kind: string, weight: number, speed: number, dist: { number }, time: { number }? }
export type Species = {
	id: string, name: string, biome: string, rarity: string, weight: number, income: number, length: number,
	rig: string, medium: string, hit: { Vector3 }, head: { Vector3 }, hopHeight: number?, hopLength: number?, altitude: { number }?,
	flee: string, fleeSpeed: number, gait: number, blurb: string, behaviours: { Behaviour },
}
local V = Vector3.new
local function b(kind: string, weight: number, speed: number, d0: number, d1: number, t0: number?, t1: number?): Behaviour
	return { kind = kind, weight = weight, speed = speed, dist = { d0, d1 }, time = if t0 and t1 then { t0, t1 } else nil }
end

local list: { Species } = {
	{ id = "Clovertail", name = "Clovertail", biome = "Meadow", rarity = "Common", weight = 55, income = 1, length = 9.4, rig = "hopper", medium = "ground",
		hit = { V(0, 2.6, 0.6), V(2.6, 2.8, 4.4) }, head = { V(0, 5.6, -2.9), V(2.2, 3.6, 2.2) }, hopHeight = 5, hopLength = 9, flee = "hop", fleeSpeed = 34, gait = 9,
		blurb = "Wears a clover for luck. It has not worked so far.", behaviours = { b("hop", 46, 17, 26, 60), b("eat", 24, 0, 0, 0, 2.2, 4), b("look", 18, 0, 0, 0, 1.4, 2.6), b("leap", 12, 20, 18, 26) } },
	{ id = "Emberfox", name = "Emberfox", biome = "Meadow", rarity = "Uncommon", weight = 32, income = 3, length = 18.4, rig = "quad", medium = "ground",
		hit = { V(0, 3.4, 0), V(2.1, 3.2, 5) }, head = { V(0, 6.6, -4.8), V(2.4, 2.6, 2.6) }, hopHeight = 6, hopLength = 22, flee = "run", fleeSpeed = 46, gait = 10,
		blurb = "Sneaks everywhere. Nobody has ever caught it doing anything wrong.", behaviours = { b("sneak", 34, 9, 24, 46), b("walk", 22, 15, 30, 60), b("run", 16, 38, 60, 110), b("look", 16, 0, 0, 0, 1.5, 3), b("leap", 12, 24, 20, 26) } },
	{ id = "Thornstag", name = "Thornstag", biome = "Meadow", rarity = "Rare", weight = 13, income = 8, length = 16.3, rig = "quad", medium = "ground",
		hit = { V(0, 7.4, 0), V(2.7, 4, 5.4) }, head = { V(0, 14, -6.4), V(3.6, 5, 3.4) }, hopHeight = 9, hopLength = 30, flee = "run", fleeSpeed = 54, gait = 14,
		blurb = "Its antlers flower in spring. And summer. It is quite proud of this.", behaviours = { b("walk", 38, 13, 30, 60), b("eat", 24, 0, 0, 0, 2.6, 4.6), b("look", 22, 0, 0, 0, 1.8, 3.4), b("run", 16, 44, 70, 120) } },

	{ id = "Coralback", name = "Coralback", biome = "Reef", rarity = "Uncommon", weight = 50, income = 14, length = 16.8, rig = "turtle", medium = "water",
		hit = { V(0, 2.6, 0), V(5, 3, 5.6) }, head = { V(0, 3, -6.6), V(2.2, 2.2, 2.4) }, flee = "swim", fleeSpeed = 26, gait = 12,
		blurb = "Carries its own neighbourhood.", behaviours = { b("swim", 70, 10, 40, 80), b("look", 30, 0, 0, 0, 2, 4) } },
	{ id = "Razorfin", name = "Razorfin", biome = "Reef", rarity = "Rare", weight = 36, income = 30, length = 29.3, rig = "fish", medium = "water",
		hit = { V(0, 0.4, 0), V(3.6, 4.2, 9) }, head = { V(0, 0.4, -9.6), V(3, 2.8, 3.4) }, flee = "swim", fleeSpeed = 64, gait = 16,
		blurb = "All teeth, terrible depth perception.", behaviours = { b("swim", 74, 30, 60, 120), b("breach", 26, 34, 60, 80) } },
	{ id = "Tidemother", name = "Tidemother", biome = "Reef", rarity = "Legendary", weight = 6, income = 90, length = 72, rig = "whale", medium = "water",
		hit = { V(0, 0, 4), V(11, 9.6, 20) }, head = { V(0, -0.6, -21), V(10.4, 9, 11) }, flee = "swim", fleeSpeed = 30, gait = 40,
		blurb = "Older than the valley. She hums it to sleep.", behaviours = { b("swim", 66, 15, 70, 110), b("breach", 34, 24, 80, 100) } },

	{ id = "Pebblewaddle", name = "Pebblewaddle", biome = "Frostfall", rarity = "Rare", weight = 66, income = 60, length = 9.9, rig = "penguin", medium = "ground",
		hit = { V(0, 3.2, 0), V(2.9, 3.4, 2.6) }, head = { V(0, 7.2, -0.4), V(2.4, 2.4, 2.6) }, hopHeight = 3, hopLength = 12, flee = "slide", fleeSpeed = 60, gait = 4,
		blurb = "Collects pebbles. Has opinions about yours.", behaviours = { b("walk", 34, 7, 14, 30), b("slide", 32, 46, 70, 120), b("look", 20, 0, 0, 0, 1.6, 3), b("eat", 14, 0, 0, 0, 1.6, 2.6) } },
	{ id = "Glaciermane", name = "Glaciermane", biome = "Frostfall", rarity = "Epic", weight = 34, income = 190, length = 38, rig = "mammoth", medium = "ground",
		hit = { V(0, 12, 1), V(7.6, 10.4, 10.4) }, head = { V(0, 16.6, -13.6), V(7, 8.6, 6.4) }, flee = "run", fleeSpeed = 34, gait = 17,
		blurb = "The snow on its back has never melted. It has a name.", behaviours = { b("walk", 50, 10, 30, 60), b("eat", 22, 0, 0, 0, 3, 5), b("look", 28, 0, 0, 0, 2.4, 4.4) } },

	{ id = "Cinderclaw", name = "Cinderclaw", biome = "Volcano", rarity = "Epic", weight = 68, income = 260, length = 19.5, rig = "crab", medium = "ground",
		hit = { V(0, 4.4, 0), V(6.4, 4.2, 5.4) }, head = { V(0, 8, -4.2), V(3, 2.4, 1.8) }, flee = "scuttle", fleeSpeed = 48, gait = 7,
		blurb = "A very small volcano with very large hands.", behaviours = { b("scuttle", 58, 22, 30, 70), b("look", 26, 0, 0, 0, 1.4, 3), b("eat", 16, 0, 0, 0, 2, 3) } },
	{ id = "Ashwyrm", name = "Ashwyrm", biome = "Volcano", rarity = "Legendary", weight = 32, income = 900, length = 48.6, rig = "dragon", medium = "air", altitude = { 28, 66 },
		hit = { V(0, 9.6, 0), V(5.4, 6.4, 9.6) }, head = { V(0, 20.6, -13.4), V(4.2, 5, 6) }, flee = "fly", fleeSpeed = 80, gait = 1,
		blurb = "Breathes fire. Mostly by accident. Mostly.", behaviours = { b("fly", 56, 40, 90, 150), b("glide", 44, 56, 110, 170) } },

	{ id = "Dawnstrider", name = "Dawnstrider", biome = "Celestial", rarity = "Legendary", weight = 58, income = 1800, length = 32.2, rig = "pegasus", medium = "air", altitude = { 48, 84 },
		hit = { V(0, 9.6, 0), V(3.8, 5.6, 7.4) }, head = { V(0, 18, -8.6), V(2.8, 4.4, 5) }, flee = "fly", fleeSpeed = 90, gait = 1,
		blurb = "Pulls the sunrise. Will accept apples.", behaviours = { b("fly", 50, 44, 80, 130), b("glide", 34, 60, 90, 140), b("hover", 16, 0, 0, 0, 1.6, 2.6) } },
	{ id = "Nebulray", name = "Nebulray", biome = "Celestial", rarity = "Mythic", weight = 14, income = 3000, length = 48.4, rig = "manta", medium = "air", altitude = { 60, 110 },
		hit = { V(0, 0, 0), V(12, 3, 10) }, head = { V(0, 0, -9), V(5, 3, 4) }, flee = "glide", fleeSpeed = 96, gait = 1,
		blurb = "Its spots are a map of somewhere else.", behaviours = { b("glide", 60, 46, 110, 170), b("fly", 40, 36, 90, 140) } },
}

local Creatures = { List = list, ById = {} :: { [string]: Species }, ByBiome = {} :: { [string]: { Species } } }
for _, s in list do
	Creatures.ById[s.id] = s
	local t = Creatures.ByBiome[s.biome] or {}
	table.insert(t, s)
	Creatures.ByBiome[s.biome] = t
end

Creatures.RarityColor = {
	Common = Color3.fromRGB(226, 234, 246), Uncommon = Color3.fromRGB(120, 230, 110), Rare = Color3.fromRGB(92, 178, 255),
	Epic = Color3.fromRGB(190, 110, 255), Legendary = Color3.fromRGB(255, 186, 48), Mythic = Color3.fromRGB(255, 92, 160),
} :: { [string]: Color3 }

return Creatures
