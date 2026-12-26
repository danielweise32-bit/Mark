--!strict
-- Three skill challenges per UTC day, identical for everyone. Finishing one pays coins and adds
-- a permanent +2% growth bonus (up to +50%), so skill makes your future creatures bigger.
export type Challenge = { id: string, text: string, goal: number, stat: string, min: number?, species: string?, reward: number }
local Challenges = {}
Challenges.GrowthPer = 0.02
Challenges.GrowthMax = 0.5

local pool = {
	{ id = "far", text = "Capture %d creatures from %d+ studs", stat = "distance", goals = { 3, 5 }, mins = { 200, 250, 300 }, pay = 1.2 },
	{ id = "head", text = "Land %d headshot captures", stat = "headshot", goals = { 3, 4, 6 }, pay = 1.3 },
	{ id = "moving", text = "Capture %d moving creatures", stat = "moving", goals = { 5, 8 }, pay = 1 },
	{ id = "streak", text = "Reach a capture streak of %d", stat = "streak", goals = { 3, 4, 5 }, pay = 1.4 },
	{ id = "air", text = "Capture %d creatures in mid-air", stat = "airborne", goals = { 2, 3 }, pay = 1.4 },
	{ id = "skill", text = "Land %d shots worth x%d skill or more", stat = "skill", goals = { 2, 3 }, mins = { 3, 4 }, pay = 1.5 },
	{ id = "size", text = "Capture %d creatures of size Large or bigger", stat = "tier", goals = { 2, 3 }, mins = { 3 }, pay = 1.4 },
	{ id = "total", text = "Capture %d creatures", stat = "any", goals = { 10, 14 }, pay = 1 },
}

function Challenges.day(now: number): number return math.floor(now / 86400) end

function Challenges.forDay(day: number): { Challenge }
	local rng = Random.new(day * 7919 + 13)
	local bag, out = table.clone(pool), {} :: { Challenge }
	for i = 1, 3 do
		local p: any = table.remove(bag, rng:NextInteger(1, #bag))
		local goal = p.goals[rng:NextInteger(1, #p.goals)]
		local min = p.mins and p.mins[rng:NextInteger(1, #p.mins)]
		table.insert(out, { id = p.id, stat = p.stat, goal = goal, min = min, text = if p.id == "size" then string.format(p.text, goal) elseif min then string.format(p.text, goal, min) else string.format(p.text, goal), reward = math.floor(goal * 60 * p.pay) * 5 })
	end
	return out
end

-- Pays more to established players without letting a new one break the economy.
function Challenges.payout(c: Challenge, incomePerSecond: number): number
	return math.floor(c.reward + incomePerSecond * 120)
end
return Challenges
