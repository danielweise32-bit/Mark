--!strict
export type Weapon = {
	id: string, name: string, order: number, price: number, range: number, reload: number, zoom: { number }, sway: number, power: number, kick: number,
	core: Color3, glow: Color3, trail: string, equip: { spin: Vector3, turns: number, toss: number, time: number, flourish: string }, pitch: number, blurb: string,
}
local C = Color3.fromRGB
local V = Vector3.new
local list: { Weapon } = {
	{ id = "RookieRifle", name = "Rookie Rifle", order = 1, price = 0, range = 360, reload = 1.5, zoom = { 34, 18 }, sway = 1, power = 1, kick = 1, core = C(255, 255, 255), glow = C(120, 225, 255), trail = "ribbon", equip = { spin = V(1, 0, 0), turns = 1, toss = 1.9, time = 0.85, flourish = "bolt" }, pitch = 1, blurb = "Honest wood, honest brass." },
	{ id = "ForestHunter", name = "Forest Hunter", order = 2, price = 1500, range = 520, reload = 1.35, zoom = { 32, 14 }, sway = 0.85, power = 1.08, kick = 0.95, core = C(240, 255, 200), glow = C(130, 236, 80), trail = "leaves", equip = { spin = V(0, 1, 0), turns = 1, toss = 1.4, time = 0.9, flourish = "bloom" }, pitch = 1.12, blurb = "Grown, not built." },
	{ id = "Sharkbite", name = "Sharkbite", order = 3, price = 6000, range = 720, reload = 1.4, zoom = { 30, 11 }, sway = 0.8, power = 1.18, kick = 1.15, core = C(220, 255, 255), glow = C(60, 220, 240), trail = "bubbles", equip = { spin = V(0, 0, 1), turns = 1, toss = 1.6, time = 0.85, flourish = "chomp" }, pitch = 0.92, blurb = "Bites first. Aims later." },
	{ id = "Frostbreaker", name = "Frostbreaker", order = 4, price = 22000, range = 940, reload = 1.5, zoom = { 28, 9 }, sway = 0.55, power = 1.26, kick = 0.9, core = C(255, 255, 255), glow = C(150, 230, 255), trail = "shards", equip = { spin = V(1, 0, 0), turns = 2, toss = 2.4, time = 1, flourish = "splay" }, pitch = 1.3, blurb = "Steady as a glacier." },
	{ id = "MagmaCannon", name = "Magma Cannon", order = 5, price = 70000, range = 1120, reload = 2.1, zoom = { 28, 8 }, sway = 1.1, power = 1.6, kick = 1.9, core = C(255, 240, 170), glow = C(255, 120, 30), trail = "embers", equip = { spin = V(1, 0, 0), turns = 1, toss = 1.2, time = 1.1, flourish = "pump" }, pitch = 0.7, blurb = "Slow. Loud. Enormous." },
	{ id = "Thunderstrike", name = "Thunderstrike", order = 6, price = 200000, range = 1320, reload = 0.95, zoom = { 28, 7 }, sway = 0.7, power = 1.38, kick = 1.05, core = C(255, 255, 230), glow = C(255, 220, 60), trail = "bolts", equip = { spin = V(0, 1, 0), turns = 2, toss = 1.8, time = 0.8, flourish = "coil" }, pitch = 1.45, blurb = "The report arrives before you pull the trigger." },
	{ id = "DragonsBreath", name = "Dragon's Breath", order = 7, price = 600000, range = 1520, reload = 1.6, zoom = { 26, 6 }, sway = 0.65, power = 1.75, kick = 1.5, core = C(255, 235, 150), glow = C(255, 80, 40), trail = "embers", equip = { spin = V(0, 0, 1), turns = 2, toss = 2, time = 1.05, flourish = "chomp" }, pitch = 0.8, blurb = "It is asleep. Do not pet it." },
	{ id = "VoidPiercer", name = "Void Piercer", order = 8, price = 2000000, range = 1740, reload = 1.35, zoom = { 26, 5 }, sway = 0.4, power = 1.95, kick = 1.2, core = C(255, 230, 255), glow = C(190, 90, 255), trail = "rift", equip = { spin = V(1, 1, 0).Unit, turns = 2, toss = 2.2, time = 1.05, flourish = "splay" }, pitch = 0.86, blurb = "There is no barrel. There never was." },
	{ id = "CelestialJudgment", name = "Celestial Judgment", order = 9, price = 7500000, range = 2050, reload = 1.25, zoom = { 26, 4 }, sway = 0.25, power = 2.3, kick = 1.35, core = C(255, 255, 255), glow = C(255, 214, 100), trail = "halo", equip = { spin = V(0, 1, 0), turns = 3, toss = 2.8, time = 1.2, flourish = "coil" }, pitch = 1.05, blurb = "The sky signed off on this one." },
}
local Weapons = { List = list, ById = {} :: { [string]: Weapon } }
for _, w in list do Weapons.ById[w.id] = w end

function Weapons.range(w: Weapon, level: number): number return math.floor(w.range * (1 + 0.03 * (level - 1))) end
-- Perfect reload: tap reload while the bolt is being pulled home. Verified on the server.
Weapons.PerfectFrom, Weapons.PerfectTo, Weapons.PerfectScale = 0.44, 0.62, 0.72
function Weapons.reload(w: Weapon, level: number): number return w.reload * (1 - 0.03 * (level - 1)) end
function Weapons.power(w: Weapon, level: number): number return w.power * (1 + 0.05 * (level - 1)) end
function Weapons.upgradeCost(w: Weapon, level: number): number
	return math.floor(math.max(250, w.price * 0.22) * 1.55 ^ (level - 1) / 10) * 10
end
return Weapons
