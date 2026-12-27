-- How the numbers work together. Server, client and tests all use these functions; the server's
-- answer is the one that counts, the client uses them to show what will happen.
local Data = require(script.Parent.Data)
local Rules = {}

---------------------------------------------------------------- numbers on screen
local SUFFIX = { "K", "M", "B", "T", "Qa", "Qi", "Sx" }
function Rules.short(n: number): string
	if n < 1000 then
		local v = math.floor(n * 10 + 0.5) / 10
		return if v % 1 == 0 then tostring(math.floor(v)) else string.format("%.1f", v)
	end
	local e = math.floor(math.log10(n) / 3 + 1e-9)
	local v = n / 10 ^ (e * 3)
	if v >= 999.5 then
		e += 1
		v /= 1000
	end
	if e > #SUFFIX then
		return (string.gsub(string.format("%.2e", n), "%+", ""))
	end
	local t = if v >= 99.95 then string.format("%.0f", v) elseif v >= 9.995 then string.format("%.1f", v) else string.format("%.2f", v)
	if string.find(t, ".", 1, true) then
		t = string.gsub(string.gsub(t, "0+$", ""), "%.$", "")
	end
	return t .. SUFFIX[e]
end
function Rules.commas(n: number): string
	local s = tostring(math.floor(n))
	local out = string.gsub(string.reverse(s), "(%d%d%d)", "%1,")
	out = string.reverse(out)
	return if string.sub(out, 1, 1) == "," then string.sub(out, 2) else out
end
function Rules.metres(n: number): string
	return Rules.commas(math.floor(n + 0.5)) .. " m"
end

-- Curves given as points; in between they rise by an even percentage.
local function curve(points: any): any
	return function(x: number): number
		local a, b = points[1], points[2]
		for i = 2, #points do
			a, b = points[i - 1], points[i]
			if x <= b[1] then
				break
			end
		end
		return a[2] * (b[2] / a[2]) ^ ((x - a[1]) / (b[1] - a[1]))
	end
end

---------------------------------------------------------------- distance
-- The power a throw needs to come down this far out, with PERFECT timing and no rings.
Rules.NEED = { { 100, 10 }, { 400, 900 }, { 800, 6500 }, { 1200, 36000 }, { 1600, 1.8e5 }, { 2000, 8.5e5 }, { 2400, 3.6e6 }, { 2800, 1.4e7 }, { 3200, 5.2e7 }, { 3600, 1.9e8 }, { 4000, 6.5e8 }, { 4400, 2.2e9 }, { 4800, 1.2e10 } }
Rules.FAR = 4790 -- where the palace stands
function Rules.reach(power: number): number
	local t = Rules.NEED
	if power <= t[1][2] then
		return t[1][1] * math.sqrt(math.max(0.04, power / t[1][2]))
	end
	for i = 2, #t do
		local a, b = t[i - 1], t[i]
		if power <= b[2] or i == #t then
			return math.min(Rules.FAR, a[1] + (b[1] - a[1]) * math.log(power / a[2]) / math.log(b[2] / a[2]))
		end
	end
	return Rules.FAR
end
-- How much of that a reading of the meter (0 to 20) is worth.
function Rules.timing(value: number): number
	return if value >= 19 then 1 else 0.4 + 0.55 * value / 19
end
function Rules.grade(value: number): string
	return if value >= 19 then "PERFECT!" elseif value >= 14 then "GREAT!" elseif value >= 7 then "GOOD!" else "WEAK!"
end
function Rules.worldAt(distance: number): number
	return math.clamp(math.floor(distance / Data.LENGTH) + 1, 1, #Data.WORLDS)
end
-- The number over the flight: every animal is this many times as likely.
function Rules.flightLuck(distance: number): number
	return 1 + math.max(0, distance) / 85
end
-- Coins for a throw of this length, before bonuses.
Rules.coins = curve({ { 0, 6 }, { 100, 15 }, { 400, 60 }, { 800, 240 }, { 1200, 800 }, { 1600, 2200 }, { 2000, 5500 }, { 2400, 12500 }, { 2800, 27000 }, { 3200, 55000 }, { 3600, 1.1e5 }, { 4000, 2e5 }, { 4400, 3.7e5 }, { 4800, 6.5e5 } })
Rules.AIR_COIN = 0.05 -- share of the throw's coins that each coin caught on the way adds

---------------------------------------------------------------- a player's save
local function num(v: any, default: number, low: number, high: number, whole: boolean?): number
	if type(v) ~= "number" or v ~= v then
		return default
	end
	v = math.clamp(v, low, high)
	return if whole then math.floor(v) else v
end
local function list(v: any): any
	return if type(v) == "table" then v else {}
end
Rules.STATS = { "throws", "perfects", "reps", "forage", "rings", "aircoins", "metres", "levels", "chests", "trials", "platform" }

-- Turns whatever came out of the DataStore into a save the game can rely on.
function Rules.clean(d: any): any
	d = list(d)
	local s: any = {
		coins = num(d.coins, 0, 0, 1e15),
		strength = num(d.strength, 10, 10, 1e15),
		best = num(d.best, 0, 0, Rules.FAR),
		worlds = num(d.worlds, 1, 1, #Data.WORLDS, true),
		weight = num(d.weight, 1, 1, #Data.WEIGHTS, true),
		lucky = num(d.lucky, 1, 0, 1e6, true),
		step = num(d.step, 1, 1, #Data.STEPS + 1, true),
		done = num(d.done, 0, 0, 1e9, true),
		foods = {},
		levels = {},
		ups = {},
		animals = {},
		team = {},
		show = {},
		stats = {},
		feats = {},
		chests = {},
		quests = {},
	}
	for id, n in list(d.foods) do
		if Data.food[id] and id ~= "carrot" then
			s.foods[id] = num(n, 0, 0, 1e4, true)
		end
	end
	for id, n in list(d.levels) do
		if Data.food[id] then
			s.levels[id] = num(n, 0, 0, Data.FOOD_LEVELS, true)
		end
	end
	for _, u in Data.UPGRADES do
		s.ups[u.id] = num(list(d.ups)[u.id], 0, 0, u.top, true)
	end
	for id, n in list(d.animals) do
		if Data.animal[id] then
			s.animals[id] = num(n, 1, 1, Data.ANIMAL_LEVELS, true)
		end
	end
	local function pick(from: any, max: number): any
		local out, seen = {}, {}
		for _, id in list(from) do
			if s.animals[id] and not seen[id] and #out < max then
				seen[id] = true
				table.insert(out, id)
			end
		end
		return out
	end
	s.team = pick(d.team, Data.TEAM + s.ups.team)
	s.show = pick(d.show, Data.PENS)
	for _, k in Rules.STATS do
		s.stats[k] = num(list(d.stats)[k], 0, 0, 1e15)
	end
	for _, f in Data.FEATS do
		s.feats[f.id] = num(list(d.feats)[f.id], 0, 0, #f.tiers, true)
	end
	for i = 1, #Data.WORLDS do
		s.chests[i] = num(list(d.chests)[i], 0, 0, 1e12)
	end
	for _, q in list(d.quests) do
		if type(q) == "table" and Data.quest[q.id] and #s.quests < 3 then
			table.insert(s.quests, { id = q.id, goal = num(q.goal, 1, 1, 1e12), from = num(q.from, 0, 0, 1e15), coins = num(q.coins, 1, 0, 1e15) })
		end
	end
	s.food = if Data.food[d.food] and (d.food == "carrot" or (s.foods[d.food] or 0) > 0) then d.food else "carrot"
	return s
end

---------------------------------------------------------------- bonuses
function Rules.bonusOf(id: string, level: number): number
	return Data.animal[id].amount * (1 + 0.1 * (level - 1))
end
-- All bonuses together, each as a factor on 1.
function Rules.bonus(s: any): any
	local b = {}
	for k in Data.BONUS do
		b[k] = 1
	end
	for _, id in s.team do
		local a = Data.animal[id]
		b[a.bonus] += Rules.bonusOf(id, s.animals[id])
	end
	local function up(id: string): number
		return 1 + Data.upgrade[id].step * s.ups[id]
	end
	b.power *= up("grip")
	b.steer *= up("wings")
	b.glide *= 1 + 0.03 * s.ups.wings
	b.boost *= up("rings")
	b.luck *= up("charm")
	b.meter *= up("steady")
	b.magnet *= up("magnet")
	b.walk *= up("shoes")
	return b
end
function Rules.bag(s: any): number
	return Data.BAG + Data.upgrade.bag.step * s.ups.bag
end
function Rules.carried(s: any): number
	local n = 0
	for _, k in s.foods do
		n += k
	end
	return n
end
function Rules.foodPower(s: any, id: string): number
	return Data.food[id].power * (1 + 0.1 * (s.levels[id] or 0))
end
-- Power behind a throw, before the meter has its say.
function Rules.power(s: any, id: string, b: any?): number
	return s.strength * Rules.foodPower(s, id) * (b or Rules.bonus(s)).power
end
-- The qualities of one flight: what the food, the upgrades and the animals make of it.
function Rules.flight(s: any, id: string, value: number): any
	local b = Rules.bonus(s)
	local f = Data.food[id]
	local q = { steer = b.steer, bounce = b.bounce, glide = b.glide, boost = b.boost, luck = b.luck, magnet = b.magnet }
	q[f.perk] += f.amount
	q.reach = math.min(Rules.FAR, Rules.reach(Rules.power(s, id, b)) * Rules.timing(value))
	return q
end
function Rules.gain(s: any, times: number?): number
	return Data.WEIGHTS[s.weight].gain * (times or 1) * Rules.bonus(s).gain
end
function Rules.walkSpeed(b: any): number
	return 22 * math.min(2.4, b.walk)
end
function Rules.jumpHeight(b: any): number
	return 7.2 * math.min(2.5, b.jump)
end
-- Chance that the wild animal of a world comes to food landing there.
function Rules.chance(world: number, distance: number, luck: number): number
	return math.min(1, Rules.flightLuck(distance) * luck / Data.wild[world].odds)
end
-- Coins per second that an animal earns while it stands in a pen.
function Rules.income(id: string, level: number): number
	local a = Data.animal[id]
	return Rules.coins(a.world * Data.LENGTH - 200) * 0.004 * (1 + 0.15 * (level - 1)) * (if a.trial then 1.5 else 1)
end
function Rules.totalIncome(s: any): number
	local n = 0
	for _, id in s.show do
		n += Rules.income(id, s.animals[id])
	end
	return n
end

---------------------------------------------------------------- prices
local function round(n: number): number
	if n < 100 then
		return math.floor(n + 0.5)
	end
	local e = 10 ^ (math.floor(math.log10(n)) - 1)
	return math.floor(n / e + 0.5) * e
end
function Rules.upgradePrice(s: any, id: string): number?
	local u = Data.upgrade[id]
	local n = s.ups[id]
	return if n >= u.top then nil else round(u.price * u.grow ^ n)
end
function Rules.foodPrice(s: any, id: string): number?
	local n = s.levels[id] or 0
	return if n >= Data.FOOD_LEVELS then nil else round(Data.food[id].up * 1.32 ^ n)
end
-- An animal goes up a level for coins and some of the food of its world.
function Rules.animalPrice(s: any, id: string): (number?, number, string)
	local n = s.animals[id]
	local a = Data.animal[id]
	local food = Data.FOODS[a.world + 1].id
	if n >= Data.ANIMAL_LEVELS then
		return nil, 0, food
	end
	return round(Rules.coins(a.world * Data.LENGTH - 100) * 1.5 * 1.3 ^ (n - 1)), 1 + n, food
end
function Rules.coat(level: number): string
	return if level >= Data.RAINBOW_LEVEL then "rainbow" elseif level >= Data.GOLD_LEVEL then "gold" else "normal"
end

---------------------------------------------------------------- quests
function Rules.statOf(s: any, stat: string): number
	if stat == "strength" or stat == "best" or stat == "worlds" then
		return s[stat]
	elseif stat == "animals" then
		local n = 0
		for _ in s.animals do
			n += 1
		end
		return n
	end
	return s.stats[stat] or 0
end
-- A fresh quest that is not running already. `roll` is 0 to 1.
function Rules.newQuest(s: any, roll: number): any
	local free = {}
	for _, q in Data.QUESTS do
		local used = false
		for _, r in s.quests do
			used = used or r.id == q.id
		end
		if not used then
			table.insert(free, q)
		end
	end
	local q = free[math.min(#free, math.floor(roll * #free) + 1)]
	local k = 1 + math.min(8, s.done // 6) * 0.35
	local goal = math.floor(q.n * k * (if q.far then math.max(1, s.best / 200) else 1) + 0.5)
	if q.far then
		goal = round(goal)
	end
	return { id = q.id, goal = goal, from = Rules.statOf(s, q.stat), coins = round(Rules.coins(math.max(150, s.best)) * 3) }
end
function Rules.questProgress(s: any, q: any): number
	return math.min(q.goal, math.floor(Rules.statOf(s, Data.quest[q.id].stat) - q.from))
end
function Rules.stepProgress(s: any): number
	local q = Data.STEPS[s.step]
	return if q then math.min(q.n, math.floor(Rules.statOf(s, q.stat))) else 0
end
function Rules.featCoins(s: any, tier: number): number
	return round(Rules.coins(math.max(150, s.best)) * 4 * tier)
end

return Rules
