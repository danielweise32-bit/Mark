-- The numbers behind the game: creatures and their odds, luck, prices, rebirths. No
-- Instances and no services, so server, client and tests all run exactly the same rules.
-- The server is the only one whose answer counts; the client uses these to predict.
local Timeline = require(script.Parent.Timeline)
local Config = require(script.Parent.Config)

local Rules = {}

---------------------------------------------------------------- creatures
-- `odds` is the N in "1 in N". Multiply your luck by k and everything is k times as likely.
-- `income` is cash per second for each one standing in your pens.
Rules.CREATURES = {
	{ id = "snail", name = "PEBBLE SNAIL", odds = 2, income = 1, rarity = "COMMON" },
	{ id = "bunny", name = "MEADOW BUNNY", odds = 5, income = 2, rarity = "COMMON" },
	{ id = "lamb", name = "CLOVER LAMB", odds = 10, income = 4, rarity = "COMMON" },
	{ id = "piglet", name = "MUDHOOF PIGLET", odds = 20, income = 9, rarity = "UNCOMMON" },
	{ id = "tortoise", name = "CACTUS TORTOISE", odds = 45, income = 20, rarity = "UNCOMMON" },
	{ id = "penguin", name = "FROSTBEAK PENGUIN", odds = 100, income = 45, rarity = "RARE" },
	{ id = "panda", name = "BAMBOO PANDA", odds = 200, income = 100, rarity = "RARE" },
	{ id = "bee", name = "HONEYCROWN BEE", odds = 400, income = 220, rarity = "EPIC" },
	{ id = "fox", name = "EMBERTAIL FOX", odds = 800, income = 500, rarity = "EPIC" },
	{ id = "owl", name = "STORMWING OWL", odds = 1500, income = 1100, rarity = "LEGENDARY" },
	{ id = "crab", name = "CORAL CRAB", odds = 3500, income = 3000, rarity = "LEGENDARY" },
	{ id = "toad", name = "TOXIC TOAD", odds = 8000, income = 8500, rarity = "MYTHIC" },
	{ id = "unicorn", name = "CANDY UNICORN", odds = 20000, income = 25000, rarity = "MYTHIC" },
	{ id = "rhino", name = "MAGMA RHINO", odds = 50000, income = 80000, rarity = "GODLY" },
	{ id = "wolf", name = "SHADOW WOLF", odds = 125000, income = 260000, rarity = "GODLY" },
	{ id = "stag", name = "CELESTIAL STAG", odds = 400000, income = 1.2e6, rarity = "SECRET" },
	{ id = "dragon", name = "GALAXY DRAGON", odds = 1500000, income = 7e6, rarity = "SECRET" },
	{ id = "aurochs", name = "CROWNBREAKER AUROCHS", odds = 7750496, income = 7.75e57, rarity = "INFINITE" },
}
-- light and dark end of the lettering
Rules.RARITY = {
	COMMON = { "F4F6F8", "C4CCD6" },
	UNCOMMON = { "B8F48A", "5CCB3C" },
	RARE = { "A4DCFF", "3C94F0" },
	EPIC = { "E4B4FF", "A04CF0" },
	LEGENDARY = { "FFE68A", "F0A428" },
	MYTHIC = { "FFB0D0", "F03C7C" },
	GODLY = { "FFB48A", "E8401C" },
	SECRET = { "C8C4FF", "5A48E8" },
	INFINITE = { "D4FBF4", "9CECEC" },
}
-- Rolled on its own after the creature. `chance` is out of 1000.
Rules.VARIANTS = {
	{ id = "normal", name = "", mult = 1, chance = 850, colors = { "FFFFFF", "FFFFFF" } },
	{ id = "gold", name = "GOLD", mult = 1.5, chance = 90, colors = { "FFF0A0", "F0B428" } },
	{ id = "ruby", name = "RUBY", mult = 2, chance = 40, colors = { "FF8A84", "D83A5E" } },
	{ id = "diamond", name = "DIAMOND", mult = 3, chance = 16, colors = { "D8FAFF", "6CD0F4" } },
	{ id = "rainbow", name = "RAINBOW", mult = 5, chance = 4, colors = { "FF9AE0", "8AF0C0" } },
}
Rules.byId, Rules.variantById = {}, {}
for i, c in Rules.CREATURES do
	c.index = i
	Rules.byId[c.id] = c
end
for _, v in Rules.VARIANTS do
	Rules.variantById[v.id] = v
end

-- One stack of creatures is stored under "id:variant".
function Rules.key(id: string, variant: string): string
	return id .. ":" .. variant
end
function Rules.parse(key: string): (any, any)
	local at = string.find(key, ":", 1, true)
	if not at then
		return nil, nil
	end
	return Rules.byId[string.sub(key, 1, at - 1)], Rules.variantById[string.sub(key, at + 1)]
end
function Rules.worth(key: string): number
	local c, v = Rules.parse(key)
	return if c and v then c.income * v.mult else 0
end

---------------------------------------------------------------- the throw
Rules.FULL_STRENGTH = 11433 -- enough to reach the end of the lane, as in the reference
Rules.START_STRENGTH = 100
Rules.PERFECT_AT = 18 -- the meter snaps to a perfect 20 from here on
Rules.NEAR = -260 -- where the camera stops for the weakest possible throw
Rules.FAR = Timeline.CAMERA_Z(289)
Rules.THROW_GAP = 5 -- seconds the server insists on between two throws

function Rules.snap(value: number): number
	return if value >= Rules.PERFECT_AT then 20 else value
end
function Rules.grade(power: number): string
	return if power >= 20 then "PERFECT!" elseif power >= 13 then "GREAT!" elseif power >= 7 then "GOOD!" else "WEAK!"
end
-- World Z at which the camera comes to rest behind the landed item.
function Rules.reach(strength: number, power: number): number
	local t = math.clamp(strength / Rules.FULL_STRENGTH, 0, 1) * (0.4 + 0.6 * math.clamp(power, 0, 20) / 20)
	return Rules.NEAR + (Rules.FAR - Rules.NEAR) * t
end
-- Frame of the reference flight at which its camera passes `z`; the counter is read off there.
function Rules.frameAt(z: number): number
	local a, b = 110, 289
	if z <= Rules.FAR then
		return b
	end
	for _ = 1, 24 do
		local m = (a + b) / 2
		if Timeline.CAMERA_Z(m) > z then
			a = m
		else
			b = m
		end
	end
	return (a + b) / 2
end
function Rules.distanceLuck(z: number): number
	return Timeline.LUCK(Rules.frameAt(z))
end

Rules.BOOST = 100 -- what a carrot is worth
function Rules.charm(level: number): number
	return 1 + 0.1 * level
end
function Rules.rebirthLuck(rebirths: number): number
	return 1 + 0.5 * rebirths
end
function Rules.rebirthIncome(rebirths: number): number
	return 1 + rebirths
end
-- s needs: rebirths, luck
function Rules.steadyLuck(s: any): number
	return Rules.charm(s.luck) * Rules.rebirthLuck(s.rebirths)
end
function Rules.luck(s: any, power: number, boost: boolean): number
	return Rules.distanceLuck(Rules.reach(s.strength, power)) * Rules.steadyLuck(s) * (if boost then Rules.BOOST else 1)
end
-- `u` is uniform in [0, 1). The chance of rolling at least "1 in N" is luck / N.
function Rules.roll(luck: number, u: number): any
	local x = luck / (1 - u)
	local got = Rules.CREATURES[1]
	for _, c in Rules.CREATURES do
		if c.odds <= x then
			got = c
		end
	end
	return got
end
function Rules.rollVariant(u: number): any
	local x = u * 1000
	for i = #Rules.VARIANTS, 2, -1 do
		local v = Rules.VARIANTS[i]
		if x < v.chance then
			return v
		end
		x -= v.chance
	end
	return Rules.VARIANTS[1]
end
-- Chance of getting exactly this creature at the given luck.
function Rules.chance(c: any, luck: number): number
	local function atLeast(i: number): number
		local q = Rules.CREATURES[i]
		return if not q then 0 elseif i == 1 then 1 else math.min(1, luck / q.odds)
	end
	return atLeast(c.index) - atLeast(c.index + 1)
end

---------------------------------------------------------------- upgrades
Rules.UPGRADES = {
	arm = { base = 5e3, growth = 2.6, max = 30 },
	luck = { base = 2e4, growth = 4, max = 20 },
	pens = { base = 1e5, growth = 20, max = 5 },
}
Rules.CARROT_EVERY = 25 -- a free carrot every so many throws
Rules.CARROT_MAX = 99
Rules.START_PENS = 3

function Rules.price(s: any, what: string): number
	if what == "carrot" then
		return 2.5e5 * 6 ^ s.bought
	end
	local u = Rules.UPGRADES[what]
	return math.floor(u.base * u.growth ^ s[what])
end
function Rules.maxed(s: any, what: string): boolean
	if what == "carrot" then
		return s.carrots >= Rules.CARROT_MAX
	end
	return s[what] >= Rules.UPGRADES[what].max
end
function Rules.gain(s: any, power: number): number
	return math.floor(power * (1 + 0.5 * s.arm))
end
function Rules.pens(s: any): number
	return Rules.START_PENS + s.pens
end

Rules.REBIRTH_MAX = 25
function Rules.rebirthPrice(s: any): number
	return 5e8 * 40 ^ s.rebirths
end
function Rules.incomeBoost(s: any): number
	return Rules.rebirthIncome(s.rebirths)
end

---------------------------------------------------------------- creatures in the pens
-- The best earners stand in the pens by themselves; nobody has to manage them.
function Rules.best(s: any): { string }
	local all = {}
	for key, n in s.counts do
		if Rules.worth(key) > 0 then
			for _ = 1, math.min(n, Rules.pens(s)) do
				table.insert(all, key)
			end
		end
	end
	table.sort(all, function(a, b)
		local x, y = Rules.worth(a), Rules.worth(b)
		if x ~= y then
			return x > y
		end
		return a < b
	end)
	local out = {}
	for i = 1, math.min(#all, Rules.pens(s)) do
		out[i] = all[i]
	end
	return out
end
function Rules.income(s: any): number
	local sum = 0
	for _, key in Rules.best(s) do
		sum += Rules.worth(key)
	end
	return sum * Rules.incomeBoost(s)
end
-- Everything that is not standing in a pen, and what it would fetch.
Rules.SELL_SECONDS = 60
function Rules.spares(s: any): (any, number, number)
	local left = table.clone(s.counts)
	for _, key in Rules.best(s) do
		left[key] -= 1
	end
	local n, cash = 0, 0
	for key, k in left do
		n += k
		cash += k * Rules.worth(key) * Rules.SELL_SECONDS
	end
	return left, n, cash * Rules.incomeBoost(s)
end

---------------------------------------------------------------- saves
Rules.OFFLINE_HOURS = 8
Rules.OFFLINE_SHARE = 0.5
local CEILING = 1e300

local function number(v: any, default: number, low: number, high: number): number
	if type(v) ~= "number" or v ~= v then
		return default
	end
	return math.clamp(v, low, high)
end
local function whole(v: any, default: number, low: number, high: number): number
	return math.floor(number(v, default, low, high))
end
-- A complete, valid save from whatever was stored: missing or damaged fields get defaults.
function Rules.clean(d: any): any
	d = if type(d) == "table" then d else {}
	local s = {
		cash = number(d.cash, 0, 0, CEILING),
		strength = whole(d.strength, Rules.START_STRENGTH, 0, 1e15),
		carrots = whole(d.carrots, 1, 0, Rules.CARROT_MAX), -- the first throw comes with 100x luck
		bought = whole(d.bought, 0, 0, 400),
		rebirths = whole(d.rebirths, 0, 0, Rules.REBIRTH_MAX),
		throws = whole(d.throws, 0, 0, 1e12),
		last = number(d.last, 0, 0, 1e12),
		counts = {},
		found = {},
	}
	for name, u in Rules.UPGRADES do
		s[name] = whole(d[name], 0, 0, u.max)
	end
	if type(d.counts) == "table" then
		for key, n in d.counts do
			local c, v = nil, nil
			if type(key) == "string" then
				c, v = Rules.parse(key)
			end
			local k = whole(n, 0, 0, 1e9)
			if c and v and k > 0 then
				s.counts[key] = k
				s.found[c.id] = true
			end
		end
	end
	if type(d.found) == "table" then
		for id, yes in d.found do
			if yes == true and Rules.byId[id] then
				s.found[id] = true
			end
		end
	end
	return s
end
function Rules.addCash(s: any, n: number)
	if n == n then
		s.cash = math.clamp(s.cash + n, 0, CEILING)
	end
end

---------------------------------------------------------------- writing numbers
local SUFFIX = { "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc", "Udc", "Ddc", "Tdc", "Qad", "Qid", "Sxd", "Spd", "Ocd", "Nod", "Vg" }
-- 1234 -> "1.23K", 1.55e58 -> "15.5Ocd"
function Rules.short(n: number): string
	if n < 1000 then
		local whole10 = math.floor(n * 10 + 0.5) / 10
		return if whole10 % 1 == 0 then tostring(math.floor(whole10)) else string.format("%.1f", whole10)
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
	local s = if v >= 99.95 then string.format("%.0f", v) elseif v >= 9.995 then string.format("%.1f", v) else string.format("%.2f", v)
	if string.find(s, ".", 1, true) then
		s = string.gsub(string.gsub(s, "0+$", ""), "%.$", "")
	end
	return s .. SUFFIX[e]
end
function Rules.money(n: number): string
	return "$" .. Rules.short(n)
end

-- What the reveal has to show for a creature.
function Rules.result(id: string, variant: string): any
	local c, v = Rules.byId[id], Rules.variantById[variant]
	return {
		id = id,
		variant = variant,
		name = c.name,
		odds = c.odds,
		rarity = c.rarity,
		variantName = v.name,
		income = Rules.money(c.income * v.mult) .. "/s",
		bonus = if v.mult > 1 then "(x" .. v.mult .. ")" else "",
	}
end
-- The throw in the reference recording.
Rules.REFERENCE = Rules.result("aurochs", "ruby")
assert(Rules.REFERENCE.income == "$15.5Ocd/s" and Config.LANE_END < Rules.FAR)

return Rules
