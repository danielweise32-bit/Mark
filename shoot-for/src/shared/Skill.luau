--!strict
-- Turns a shot into a score. Pure function: the server uses it to decide, the client to explain.
-- Nothing here is random. Size comes from how you shot, what you shot and the growth bonus
-- earned through daily challenges.
export type Shot = { distance: number, headshot: boolean, speed: number, airborne: boolean, streak: number, vigor: number, growth: number, power: number }
export type Line = { label: string, mult: number }
export type Result = { lines: { Line }, skill: number, energy: number, tier: number }
export type Tier = { name: string, at: number, scale: number, value: number, colors: { Color3 } }

local C = Color3.fromRGB
local Skill = {}
Skill.Tiers = {
	{ name = "Normal", at = 0, scale = 1, value = 1, colors = { C(255, 255, 255), C(206, 220, 238) } },
	{ name = "Big", at = 1.9, scale = 1.4, value = 1.6, colors = { C(170, 255, 140), C(62, 205, 78) } },
	{ name = "Large", at = 2.9, scale = 2, value = 2.4, colors = { C(150, 220, 255), C(46, 140, 255) } },
	{ name = "Huge", at = 4.4, scale = 3, value = 4, colors = { C(218, 160, 255), C(140, 64, 240) } },
	{ name = "Massive", at = 6.8, scale = 4.6, value = 7, colors = { C(255, 232, 130), C(255, 138, 30) } },
	{ name = "Gigantic", at = 10.5, scale = 7, value = 12, colors = { C(255, 176, 160), C(226, 38, 52) } },
	{ name = "Colossal", at = 16, scale = 10.5, value = 20, colors = { C(110, 255, 180), C(20, 190, 255), C(180, 80, 255) } },
	{ name = "Titanic", at = 24, scale = 16, value = 35, colors = { C(255, 240, 150), C(255, 90, 150), C(120, 70, 255) } },
	{ name = "Planetary", at = 36, scale = 24, value = 60, colors = { C(255, 120, 120), C(255, 220, 90), C(110, 255, 150), C(90, 190, 255), C(210, 120, 255) } },
} :: { Tier }
Skill.VigorPower = { 1, 1.35, 1.9 }

function Skill.tierFor(energy: number): number
	local tier = 1
	for i, t in Skill.Tiers do
		if energy >= t.at then tier = i end
	end
	return tier
end

function Skill.score(s: Shot): Result
	local lines: { Line } = {}
	local skill = 1
	local function add(label: string, mult: number)
		if mult > 1.001 then
			mult = math.round(mult * 100) / 100
			table.insert(lines, { label = label, mult = mult })
			skill *= mult
		end
	end
	add("DISTANCE", 1 + math.max(0, s.distance - 100) / 420)
	if s.headshot then add("HEADSHOT", 1.5) end
	if s.speed >= 40 then add("FAST TARGET", 1.6) elseif s.speed >= 6 then add("MOVING TARGET", 1.25) end
	if s.airborne then add("MID-AIR", 1.35) end
	if s.streak > 1 then add("STREAK", 1 + math.min(s.streak - 1, 10) * 0.05) end
	local energy = skill * Skill.VigorPower[math.clamp(s.vigor, 1, 3)] * s.growth * s.power
	return { lines = lines, skill = skill, energy = energy, tier = Skill.tierFor(energy) }
end

function Skill.income(base: number, tier: number): number return base * Skill.Tiers[tier].value end
function Skill.bounty(base: number, tier: number): number return math.floor(base * Skill.Tiers[tier].value * 12) end
function Skill.sell(base: number, tier: number): number return math.floor(base * Skill.Tiers[tier].value * 45) end
-- Displayed length in studs. Large results compress so a Planetary whale still fits the sky.
function Skill.visualLength(length: number, tier: number, cap: number): number
	return cap * (1 - math.exp(-length * Skill.Tiers[tier].scale / cap))
end
return Skill
