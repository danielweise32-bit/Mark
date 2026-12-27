-- Everything in the game that is a list: worlds, foods, animals, upgrades, weights, quests.
-- No Instances and no services, so the server, the client and the tests read the same tables.
local Data = {}

---------------------------------------------------------------- worlds
-- Each world is 400 studs of the valley. A world opens once you have thrown as far as its gate
-- and paid its price. `champion` is the challenge that wins the second animal of the world.
Data.LENGTH = 400
Data.WORLDS = {
	{ id = "forest", name = "FOREST", price = 0 },
	{ id = "savanna", name = "SAVANNA", price = 250 },
	{ id = "desert", name = "DESERT", price = 2000 },
	{ id = "jungle", name = "JUNGLE", price = 10000 },
	{ id = "ocean", name = "OCEAN", price = 40000 },
	{ id = "winter", name = "WINTER", price = 1.4e5 },
	{ id = "volcano", name = "VOLCANO", price = 4.5e5 },
	{ id = "ruins", name = "ANCIENT RUINS", price = 1.3e6 },
	{ id = "paradise", name = "MYTHICAL PARADISE", price = 3.5e6 },
	{ id = "nuclear", name = "NUCLEAR WASTELAND", price = 9e6 },
	{ id = "carnival", name = "CURSED CARNIVAL", price = 2.2e7 },
	{ id = "eclipse", name = "ECLIPSE KINGDOM", price = 5e7 },
}
for i, w in Data.WORLDS do
	w.index = i
	w.reach = (i - 1) * Data.LENGTH -- metres you must have thrown
end

---------------------------------------------------------------- foods
-- `power` multiplies the strength behind a throw. `perk` is one of the flight qualities.
-- The carrot never runs out; every other food is spent when thrown. Each world grows its own.
Data.FOODS = {
	{ id = "carrot", name = "CARROT", world = 0, power = 1, perk = "steer", amount = 0, price = 0, sell = 0, up = 40 },
	{ id = "apple", name = "APPLE", world = 1, power = 1.4, perk = "bounce", amount = 0.15, price = 12, sell = 3, up = 60 },
	{ id = "mango", name = "MANGO", world = 2, power = 1.9, perk = "glide", amount = 0.12, price = 50, sell = 12, up = 250 },
	{ id = "cactus", name = "CACTUS PEAR", world = 3, power = 2.6, perk = "boost", amount = 0.2, price = 170, sell = 42, up = 900 },
	{ id = "banana", name = "BANANA", world = 4, power = 3.5, perk = "steer", amount = 0.35, price = 500, sell = 120, up = 3000 },
	{ id = "coconut", name = "COCONUT", world = 5, power = 4.7, perk = "bounce", amount = 0.35, price = 1300, sell = 320, up = 8000 },
	{ id = "snowcone", name = "SNOW CONE", world = 6, power = 6.3, perk = "glide", amount = 0.25, price = 3000, sell = 750, up = 20000 },
	{ id = "chili", name = "LAVA CHILI", world = 7, power = 8.5, perk = "boost", amount = 0.4, price = 7000, sell = 1700, up = 50000 },
	{ id = "grapes", name = "GOLDEN GRAPES", world = 8, power = 11.5, perk = "luck", amount = 0.5, price = 15000, sell = 3700, up = 1.1e5 },
	{ id = "donut", name = "RAINBOW DONUT", world = 9, power = 15.5, perk = "glide", amount = 0.35, price = 30000, sell = 7500, up = 2.4e5 },
	{ id = "burger", name = "ATOMIC BURGER", world = 10, power = 21, perk = "boost", amount = 0.6, price = 60000, sell = 15000, up = 5e5 },
	{ id = "candyapple", name = "CANDY APPLE", world = 11, power = 28, perk = "luck", amount = 1, price = 1.2e5, sell = 30000, up = 1e6 },
	{ id = "stew", name = "STARLIGHT STEW", world = 12, power = 38, perk = "steer", amount = 0.6, price = 2.5e5, sell = 60000, up = 2e6 },
}
Data.food = {}
for i, f in Data.FOODS do
	f.index = i
	Data.food[f.id] = f
end
Data.FOOD_LEVELS = 20
Data.PACK = 5 -- a shop pack

---------------------------------------------------------------- animals
Data.RARITY = {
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
-- `odds`: 1 in N, divided by your luck, that it comes to food landing in its world.
-- `trial`: won at the challenge in its world instead. `amount` is the bonus at level 1.
Data.ANIMALS = {
	{ id = "snail", name = "PEBBLE SNAIL", world = 1, rarity = "COMMON", bonus = "meter", amount = 0.15, gift = true },
	{ id = "bunny", name = "MEADOW BUNNY", world = 1, rarity = "COMMON", bonus = "jump", amount = 0.35, odds = 8 },
	{ id = "fox", name = "EMBERTAIL FOX", world = 1, rarity = "UNCOMMON", bonus = "coins", amount = 0.25, trial = true },
	{ id = "piglet", name = "MUDHOOF PIGLET", world = 2, rarity = "COMMON", bonus = "food", amount = 0.25, odds = 25 },
	{ id = "lion", name = "SUNMANE LION", world = 2, rarity = "RARE", bonus = "power", amount = 0.35, trial = true },
	{ id = "tortoise", name = "CACTUS TORTOISE", world = 3, rarity = "UNCOMMON", bonus = "bounce", amount = 0.25, odds = 50 },
	{ id = "camel", name = "DUNE CAMEL", world = 3, rarity = "RARE", bonus = "gain", amount = 0.4, trial = true },
	{ id = "panda", name = "BAMBOO PANDA", world = 4, rarity = "UNCOMMON", bonus = "gain", amount = 0.3, odds = 80 },
	{ id = "monkey", name = "VINE MONKEY", world = 4, rarity = "RARE", bonus = "steer", amount = 0.6, trial = true },
	{ id = "crab", name = "CORAL CRAB", world = 5, rarity = "RARE", bonus = "magnet", amount = 0.5, odds = 120 },
	{ id = "octopus", name = "INKWELL OCTOPUS", world = 5, rarity = "EPIC", bonus = "boost", amount = 0.6, trial = true },
	{ id = "penguin", name = "FROSTBEAK PENGUIN", world = 6, rarity = "RARE", bonus = "walk", amount = 0.25, odds = 170 },
	{ id = "bear", name = "GLACIER BEAR", world = 6, rarity = "EPIC", bonus = "power", amount = 0.8, trial = true },
	{ id = "rhino", name = "MAGMA RHINO", world = 7, rarity = "EPIC", bonus = "gain", amount = 0.9, odds = 230 },
	{ id = "dragon", name = "GALAXY DRAGON", world = 7, rarity = "LEGENDARY", bonus = "glide", amount = 0.5, trial = true },
	{ id = "owl", name = "STORMWING OWL", world = 8, rarity = "EPIC", bonus = "luck", amount = 0.8, odds = 300 },
	{ id = "golem", name = "MOSSGUARD GOLEM", world = 8, rarity = "LEGENDARY", bonus = "coins", amount = 1, trial = true },
	{ id = "bee", name = "HONEYCROWN BEE", world = 9, rarity = "LEGENDARY", bonus = "food", amount = 1, odds = 380 },
	{ id = "unicorn", name = "CANDY UNICORN", world = 9, rarity = "MYTHIC", bonus = "luck", amount = 2, trial = true },
	{ id = "toad", name = "TOXIC TOAD", world = 10, rarity = "LEGENDARY", bonus = "bounce", amount = 0.6, odds = 480 },
	{ id = "raccoon", name = "REACTOR RACCOON", world = 10, rarity = "MYTHIC", bonus = "gain", amount = 2, trial = true },
	{ id = "lamb", name = "CLOVER LAMB", world = 11, rarity = "MYTHIC", bonus = "luck", amount = 3, odds = 600 },
	{ id = "wolf", name = "SHADOW WOLF", world = 11, rarity = "GODLY", bonus = "power", amount = 1.6, trial = true },
	{ id = "stag", name = "CELESTIAL STAG", world = 12, rarity = "SECRET", bonus = "coins", amount = 2, odds = 800 },
	{ id = "aurochs", name = "CROWNBREAKER AUROCHS", world = 12, rarity = "INFINITE", bonus = "power", amount = 3, trial = true },
}
Data.animal = {}
Data.wild, Data.champion = {}, {} -- by world
for i, a in Data.ANIMALS do
	a.index = i
	Data.animal[a.id] = a
	if a.odds then
		Data.wild[a.world] = a
	elseif a.trial then
		Data.champion[a.world] = a
	end
end
Data.ANIMAL_LEVELS = 20
Data.GOLD_LEVEL, Data.RAINBOW_LEVEL = 10, 20 -- the coat an animal wears from that level on
Data.TEAM = 3 -- animals that can follow you at first
Data.PENS = 6 -- animals your plot can show

-- What a bonus is called, and how its number is written.
Data.BONUS = {
	meter = { "SLOWER METER", "%" },
	jump = { "JUMP", "%" },
	coins = { "COINS", "%" },
	food = { "DOUBLE FOOD", "%" },
	power = { "THROW POWER", "%" },
	bounce = { "BOUNCE", "%" },
	gain = { "TRAINING", "%" },
	steer = { "STEERING", "%" },
	magnet = { "PICKUP REACH", "%" },
	boost = { "RING SPEED", "%" },
	walk = { "RUNNING", "%" },
	glide = { "GLIDE", "%" },
	luck = { "LUCK", "%" },
}

---------------------------------------------------------------- challenges, one per world
-- collect: pick up `count` things scattered round the world within `time` seconds; `up` is the
--          share that lies on the ledges, `left` how much of that on the left one
-- climb:   reach the top of the course within `time` seconds
-- lift:    `count` lifts within `time` seconds, strong enough for `strength`
-- target:  land a throw within `radius` studs of the bullseye, at least `grade` on the meter
Data.TRIALS = {
	{ kind = "collect", title = "ACORN HUNT", what = "acorns", count = 8, time = 60, up = 0, left = 1 },
	{ kind = "lift", title = "PRIDE STONE", count = 24, time = 12, strength = 600 },
	{ kind = "climb", title = "PYRAMID RUSH", time = 30 },
	{ kind = "climb", title = "CANOPY CLIMB", time = 50 },
	{ kind = "target", title = "WHIRLPOOL SHOT", radius = 26, grade = 10 },
	{ kind = "lift", title = "FROZEN BOULDER", count = 34, time = 14, strength = 25000 },
	{ kind = "climb", title = "LAVA LEAP", time = 45 },
	{ kind = "collect", title = "LOST TABLETS", what = "tablets", count = 12, time = 100, up = 0.5, left = 1 },
	{ kind = "climb", title = "RAINBOW STAIRS", time = 60 },
	{ kind = "collect", title = "FUEL ROD SWEEP", what = "fuel rods", count = 14, time = 130, up = 0.5, left = 0 },
	{ kind = "target", title = "RINGMASTER'S TARGET", radius = 16, grade = 17 },
	{ kind = "target", title = "THE ROYAL COURT", radius = 40, grade = 19, animals = 18 },
}

---------------------------------------------------------------- workshop
-- `step` is what one level adds; `price` grows by `grow` each level.
Data.UPGRADES = {
	{ id = "grip", name = "STRONG GRIP", icon = "arm", top = 40, price = 60, grow = 1.42, step = 0.12, says = "throw power" },
	{ id = "wings", name = "FOOD WINGS", icon = "wing", top = 15, price = 120, grow = 1.85, step = 0.1, says = "steering" },
	{ id = "rings", name = "ROCKET RINGS", icon = "ring", top = 15, price = 150, grow = 1.85, step = 0.12, says = "ring speed" },
	{ id = "charm", name = "LUCKY CHARM", icon = "clover", top = 20, price = 200, grow = 1.7, step = 0.25, says = "luck" },
	{ id = "steady", name = "STEADY HAND", icon = "meter", top = 10, price = 200, grow = 2.4, step = 0.06, says = "slower meter" },
	{ id = "bag", name = "BIGGER BAG", icon = "bag", top = 15, price = 80, grow = 1.9, step = 10, says = "food spaces" },
	{ id = "magnet", name = "SNACK MAGNET", icon = "magnet", top = 10, price = 150, grow = 2.2, step = 0.2, says = "pickup reach" },
	{ id = "shoes", name = "SPEED SHOES", icon = "shoe", top = 10, price = 100, grow = 2.2, step = 0.07, says = "running" },
	{ id = "team", name = "ANIMAL TEAM", icon = "paw", top = 3, price = 5000, grow = 25, step = 1, says = "followers" },
}
Data.upgrade = {}
for _, u in Data.UPGRADES do
	Data.upgrade[u.id] = u
end
Data.BAG = 20

---------------------------------------------------------------- gym
Data.WEIGHTS = {
	{ name = "PEBBLE", gain = 1, price = 0, color = "9AA4B4" },
	{ name = "WOODEN BAR", gain = 3, price = 150, color = "B87A44" },
	{ name = "IRON BAR", gain = 8, price = 1500, color = "5C6474" },
	{ name = "BRONZE BAR", gain = 20, price = 15000, color = "D08040" },
	{ name = "SILVER BAR", gain = 50, price = 1.2e5, color = "C8D4E0" },
	{ name = "GOLD BAR", gain = 130, price = 8e5, color = "FFC428" },
	{ name = "RUBY BAR", gain = 340, price = 5e6, color = "F03C5C" },
	{ name = "ECLIPSE BAR", gain = 900, price = 3e7, color = "8A4CF0" },
}
-- Stations stand in the gym. Better ones need more strength before they will budge.
Data.STATIONS = {
	{ name = "MAT", times = 1.5, need = 0 },
	{ name = "BENCH", times = 2, need = 250 },
	{ name = "PUNCHING BAG", times = 3, need = 3000 },
	{ name = "BOULDER", times = 4.5, need = 30000 },
	{ name = "METEOR", times = 7, need = 300000 },
}
Data.REP = 0.5 -- seconds between two lifts

---------------------------------------------------------------- quests
-- Three run at a time. `n` is the goal at the first go; it grows with how far you have come.
Data.QUESTS = {
	{ id = "throws", text = "Throw food %s times", stat = "throws", n = 5 },
	{ id = "perfect", text = "Hit PERFECT %s times", stat = "perfects", n = 2 },
	{ id = "reps", text = "Lift weights %s times", stat = "reps", n = 40 },
	{ id = "forage", text = "Collect %s food on foot", stat = "forage", n = 8 },
	{ id = "rings", text = "Fly through %s rings", stat = "rings", n = 6 },
	{ id = "coins", text = "Catch %s coins in the air", stat = "aircoins", n = 15 },
	{ id = "metres", text = "Throw %s m in total", stat = "metres", n = 800, far = true },
	{ id = "levels", text = "Buy %s upgrades", stat = "levels", n = 3 },
	{ id = "chests", text = "Open %s treasure chests", stat = "chests", n = 1 },
	{ id = "trials", text = "Try %s animal challenges", stat = "trials", n = 1 },
}
Data.quest = {}
for _, q in Data.QUESTS do
	Data.quest[q.id] = q
end
-- The first steps, one after another, before the quests above start.
Data.STEPS = {
	{ id = "walk", text = "Walk onto the throwing platform", stat = "platform", n = 1, coins = 20 },
	{ id = "first", text = "Throw your carrot", stat = "throws", n = 1, coins = 40 },
	{ id = "lift", text = "Lift weights in the gym 20 times", stat = "reps", n = 20, coins = 60 },
	{ id = "grip", text = "Buy an upgrade in the workshop", stat = "levels", n = 1, coins = 80 },
	{ id = "pick", text = "Pick 5 apples in the Forest", stat = "forage", n = 5, coins = 100, animal = "snail" },
	{ id = "snack", text = "Throw an apple 200 m", stat = "best", n = 200, coins = 150, lucky = 1 },
}

---------------------------------------------------------------- achievements
Data.FEATS = {
	{ id = "best", name = "LONG ARM", text = "Throw %s m", stat = "best", tiers = { 200, 800, 1600, 2800, 4000, 4700 } },
	{ id = "strong", name = "POWERHOUSE", text = "Reach %s strength", stat = "strength", tiers = { 500, 5000, 50000, 5e5, 5e6, 1e8 } },
	{ id = "zoo", name = "ZOOKEEPER", text = "Own %s animals", stat = "animals", tiers = { 3, 8, 14, 20, 25 } },
	{ id = "perfect", name = "BULLSEYE", text = "Hit PERFECT %s times", stat = "perfects", tiers = { 10, 50, 200, 1000 } },
	{ id = "chef", name = "FOOD FIGHTER", text = "Throw %s times", stat = "throws", tiers = { 25, 150, 600, 2500 } },
	{ id = "forager", name = "FORAGER", text = "Collect %s food on foot", stat = "forage", tiers = { 50, 300, 1200, 5000 } },
	{ id = "worlds", name = "EXPLORER", text = "Open %s worlds", stat = "worlds", tiers = { 3, 6, 9, 12 } },
	{ id = "loop", name = "RING RACER", text = "Fly through %s rings", stat = "rings", tiers = { 50, 300, 1500 } },
}
Data.feat = {}
for _, f in Data.FEATS do
	Data.feat[f.id] = f
end

return Data
