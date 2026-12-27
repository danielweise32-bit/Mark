-- Server tests. They run inside the preview's copy of the Roblox API, next to the real server
-- scripts, and talk to them only the way a client could: through the remotes.
local RS = game:GetService("ReplicatedStorage")
local req = R.requirerFor("server")
local bad = 0
local lines = {}
local V = Vector3.new
local function ok(cond, what, got)
	if not cond then bad += 1 end
	table.insert(lines, (if cond then "  ok   " else "  FAIL ") .. what .. (if cond or got == nil then "" else " -> " .. tostring(got)))
end
local function call(p, name, ...) return R.invokeAs(p, RS.ThrowRemotes[name], ...) end
local function tell(p, name, ...) R.tellAs(p, RS.ThrowRemotes[name], ...) end
local STORE = "ThrowSimulator_v1"
local function saveOf(p) local rows = R.stores[STORE] return rows and rows["p" .. p.UserId] end
-- the last message a player got through a remote
local function heard(p, name) local h = rawget(p, "_heard") return h and h[name or "State"] end
local function state(p) task.wait(0.1) return heard(p)[1] end
local function near(a, b, tol) return math.abs(a - b) <= (tol or 1e-6) * math.max(1, math.abs(b)) end
local nextUser = 5000
local function newcomer(data, lock)
	nextUser += 1
	if data then
		R.stores[STORE] = R.stores[STORE] or {}
		R.stores[STORE]["p" .. nextUser] = { data = data, lock = lock }
	end
	local p = R.api.join("Guest" .. nextUser, nextUser)
	return p
end
local function ready(data)
	local p = newcomer(data)
	call(p, "Hello")
	task.wait(0.3)
	return p
end
local function put(p, at) R.place(p, at) end
local function onPlatform(p) put(p, V(-2, 3, 5)) end
local JUNK = { "20", 0 / 0, math.huge, {}, true, "__index", -1e12 }

local T = {}

function T.rules()
	local Rules, Data, Flight, Layout = req(RS.ThrowGame.Rules), req(RS.ThrowGame.Data), req(RS.ThrowGame.Flight), req(RS.ThrowGame.Layout)
	-- strength, food and timing all count
	local a, last, rising = 10, 0, true
	while a < 1e13 do local r = Rules.reach(a) rising = rising and r >= last last = r a *= 1.3 end
	ok(rising and last == Rules.FAR, "more power never throws shorter, and the end can be reached", last)
	ok(Rules.timing(20) == 1 and Rules.timing(19) == 1 and Rules.timing(10) < Rules.timing(15) and Rules.timing(0) == 0.4, "timing counts")
	-- the speed worked out for a distance really lands there
	local q = { steer = 1, bounce = 1, glide = 1, boost = 1 }
	for _, reach in { 100, 400, 1500, 3000, 4790 } do
		local d = -Flight.run(Flight.FROM, Flight.speedFor(reach), q).p.Z
		ok(math.abs(d - reach) < reach * 0.02 + 4, "a throw for " .. reach .. " m comes down there", d)
	end
	local far = -Flight.run(Flight.FROM, Flight.speedFor(1500), q, { x = 0, y = 1 }).p.Z
	local short = -Flight.run(Flight.FROM, Flight.speedFor(1500), q, { x = 0, y = -1 }).p.Z
	ok(far > 1600 and short < 1000, "gliding goes farther, diving shorter", far .. " " .. short)
	-- the things in the air are the same for server and player, and lie on the way
	local x, y = Flight.things(77, 300, 1200), Flight.things(77, 300, 1200)
	local same = #x == #y and #x > 5
	for i, t in x do same = same and t.z == y[i].z and t.x == y[i].x and t.kind == y[i].kind and t.x > -30 and t.x < 26 end
	ok(same, "one seed hangs up one set of things", #x)
	-- everything can be found: a wild animal and a champion in every world, a food, a quest list
	for i = 1, #Data.WORLDS do ok(Data.wild[i] and Data.champion[i] and Data.FOODS[i + 1].world == i and #Layout.PLANTS[i] == 14 and Data.TRIALS[i] ~= nil, "world " .. i .. " has animals, food and a challenge", #Layout.PLANTS[i]) end
	for i, t in Data.TRIALS do if t.kind == "collect" then ok(#Layout.THINGS[i] == t.count, t.title .. " has its " .. t.count .. " things", #Layout.THINGS[i]) end end
	-- luck really is what the odds say
	local rng, hits, n = Random.new(3), 0, 60000
	local c = Rules.chance(3, 1100, 2)
	for _ = 1, n do if rng:NextNumber() < c then hits += 1 end end
	ok(math.abs(hits - c * n) < 4.5 * math.sqrt(c * n), "chances are kept", hits .. " of " .. c * n)
	-- garbage in a save never gets through
	local s = Rules.clean({ coins = 0 / 0, strength = -5, best = 1e9, worlds = 99, weight = 0, lucky = "x", step = 2.7, food = "gun", foods = { apple = 3.9, carrot = 5, gun = 1 }, ups = { grip = 1e9, gun = 2 }, animals = { fox = 99, ghost = 1 }, team = { "fox", "fox", "ghost", "lion" }, show = "fox", stats = { throws = -4 }, chests = { 5 }, quests = { { id = "nope" }, 7, { id = "throws", goal = 5 } }, feats = { best = 99 } })
	ok(s.coins == 0 and s.strength == 10 and s.best == Rules.FAR and s.worlds == 12 and s.weight == 1 and s.lucky == 1 and s.step == 2 and s.food == "carrot", "a damaged save is repaired")
	ok(s.foods.apple == 3 and s.foods.carrot == nil and s.foods.gun == nil and s.ups.grip == 40 and s.animals.fox == 20 and s.animals.ghost == nil and #s.team == 1 and #s.show == 0 and s.stats.throws == 0 and #s.quests == 1 and s.feats.best == 6, "unknown things are dropped")
	ok(Rules.short(999) == "999" and Rules.short(1000) == "1K" and Rules.short(1234) == "1.23K" and Rules.short(999950) == "1M" and Rules.short(7.75e6) == "7.75M" and Rules.short(1e15) == "1Qa" and Rules.commas(1234567) == "1,234,567" and Rules.commas(12) == "12", "numbers are written properly", Rules.short(999950))
	-- a team member's bonus shows up in the thing it promises
	local plain = Rules.clean({ animals = {} })
	for _, an in Data.ANIMALS do
		local with = Rules.clean({ animals = { [an.id] = 1 }, team = { an.id } })
		ok(near(Rules.bonus(with)[an.bonus], Rules.bonus(plain)[an.bonus] * (1 + an.amount)), an.name .. ": " .. Data.BONUS[an.bonus][1])
	end
end

function T.throwing()
	local Rules, Flight = req(RS.ThrowGame.Rules), req(RS.ThrowGame.Flight)
	local p = ready()
	local s = state(p)
	ok(s.coins == 0 and s.strength == 10 and s.lucky == 1 and heard(p)[2].saving, "a new player gets a fresh, saved start")
	put(p, V(-2, 3, 100))
	ok(call(p, "Throw", 20, 0, false) == nil, "nobody throws from the lobby")
	onPlatform(p)
	for i, junk in JUNK do ok(call(p, "Throw", junk, 0, false) == nil and call(p, "Throw", 20, junk, false) == nil, "junk " .. i .. " is refused") end
	ok(call(p, "Land", 0, -500, {}) == nil, "nothing lands that was not thrown")
	local a = call(p, "Throw", 1e5, 9, true)
	ok(a and a.value == 20 and a.yaw <= 0.32 and a.lucky, "a reading above 20 counts as 20", a and a.value)
	ok(call(p, "Throw", 20, 0, false) == nil, "no second throw while one flies")
	task.wait(3.6)
	local r = call(p, "Land", 1e5, -4790, { 1, 2, 3, 1, 1, "x", 9999, 0.5 })
	ok(r and r.distance < 420 and r.distance > 100, "a claim of 4,790 m is cut to what the throw can do", r and r.distance)
	s = state(p)
	ok(s.coins >= r.coins and near(s.best, r.distance) and s.stats.throws == 1 and s.lucky == 0, "coins and the record are booked")
	ok(call(p, "Land", 0, -300, {}) == nil, "it lands once")
	-- too fast
	task.wait(1)
	onPlatform(p)
	call(p, "Throw", 20, 0, false)
	r = call(p, "Land", 0, -300, {})
	ok(r.distance < 90, "food that lands at once has not gone far", r.distance)
	local x = ready({ strength = 1000, foods = { apple = 1 }, food = "apple", stats = { platform = 1 } })
	onPlatform(x)
	a = call(x, "Throw", 20, 0, true)
	ok(a.food == "apple" and near(a.q.bounce, 1.15), "the apple brings its bounce", a.q.bounce)
	s = state(x)
	ok(s.foods.apple == nil and s.food == "carrot", "and is gone, the carrot is back in hand")
	task.wait(4)
	r = call(x, "Land", -2, -a.q.reach, {})
	ok(near(r.distance, a.q.reach) and r.world == Rules.worldAt(r.distance), "an honest landing is taken as it is", r.distance)
	ok(r.luck > 100 and state(x).animals.bunny == 1 or r.world > 1, "100x luck brings the bunny", r.luck)
	-- a landing on the wrong place wins no challenge
	ok(r.won == nil, "no target, no prize")
end

function T.shops()
	local Rules, Layout, Data = req(RS.ThrowGame.Rules), req(RS.ThrowGame.Layout), req(RS.ThrowGame.Data)
	local p = ready({ coins = 100, step = 7, stats = { platform = 1 } })
	local shop, work, gym = Layout.spot.foodshop.at + V(4, 3, 0), Layout.spot.workshop.at + V(0, 3, 0), Layout.spot.trainer.at + V(0, 3, 0)
	put(p, V(0, 3, 190))
	ok(call(p, "Shop", "upgrade", "grip") == nil and state(p).coins == 100, "nothing is sold from across the lobby")
	put(p, work)
	ok(call(p, "Shop", "upgrade", "grip") == true and state(p).ups.grip == 1 and state(p).coins == 40, "Strong Grip costs 60", state(p).coins)
	ok(call(p, "Shop", "upgrade", "grip") == "Not enough coins" and state(p).ups.grip == 1, "and the second one more than 40")
	for i, junk in JUNK do ok(call(p, "Shop", junk, "grip") == nil and call(p, "Shop", "upgrade", junk) == nil and call(p, "Shop", "level", junk) == nil, "junk " .. i .. " buys nothing") end
	put(p, shop)
	ok(call(p, "Shop", "pack", "stew") == nil and call(p, "Shop", "level", "stew") == nil, "food of closed worlds is not sold")
	ok(call(p, "Shop", "pack", "carrot") == nil, "carrots are not for sale: they never run out")
	ok(call(p, "Shop", "sell", "apple") == nil, "nothing to sell")
	local q = ready({ coins = 1e6, foods = { apple = 18 }, step = 7, stats = { platform = 1 } })
	put(q, shop)
	ok(call(q, "Shop", "pack", "apple") == true and state(q).foods.apple == 20 and state(q).coins == 1e6 - 24, "only what fits is sold and paid", state(q).coins)
	ok(call(q, "Shop", "pack", "apple") == "Your bag is full", "a full bag says so")
	ok(call(q, "Shop", "sell", "apple") == true and state(q).foods.apple == nil and state(q).coins == 1e6 - 24 + 60, "twenty apples bring 60")
	put(q, gym)
	ok(call(q, "Shop", "weight") == true and state(q).weight == 2, "weights come one after another")
	for _ = 1, 8 do call(q, "Shop", "weight") end
	ok(state(q).weight == 6 and state(q).coins < 1e6, "as far as the coins go", state(q).weight)
	-- upgrades end somewhere
	local r = ready({ coins = 1e15, step = 7, stats = { platform = 1 } })
	put(r, work)
	for _ = 1, 5 do call(r, "Shop", "upgrade", "team") end
	ok(state(r).ups.team == 3, "three team places and no more", state(r).ups.team)
	-- a price list nobody can pay less than
	local s = Rules.clean(nil)
	local down = true
	for _, u in Data.UPGRADES do local was = 0 for n = 0, u.top - 1 do s.ups[u.id] = n local c = Rules.upgradePrice(s, u.id) down = down and c > was was = c end s.ups[u.id] = u.top down = down and Rules.upgradePrice(s, u.id) == nil end
	ok(down, "every level costs more than the one before")
end

function T.world()
	local Rules, Layout, Data = req(RS.ThrowGame.Rules), req(RS.ThrowGame.Layout), req(RS.ThrowGame.Data)
	local p = ready({ coins = 300, best = 450, step = 7, stats = { platform = 1 } })
	-- gates
	ok(type(call(p, "Use", "gate3")) == "string" and state(p).worlds == 1, "worlds open one after another")
	put(p, V(-2, -11, Layout.z(3, 100)))
	task.wait(2.2)
	ok(Layout.worldOf(p.Character.HumanoidRootPart.Position) == 1, "whoever slips past a closed gate is brought back", p.Character.HumanoidRootPart.Position.Z)
	ok(call(p, "Use", "gate2") == true and state(p).worlds == 2 and state(p).coins == 50, "the Savanna opens for 250 coins")
	ok(type(call(p, "Use", "gate3")) == "string" and state(p).worlds == 2, "the Desert wants 800 m first")
	for i, junk in JUNK do ok(call(p, "Use", junk) == nil and call(p, "Travel", junk) == nil, "junk " .. i .. " opens nothing") end
	ok(call(p, "Travel", 3) == nil and call(p, "Travel", 2) == true and Layout.worldOf(p.Character.HumanoidRootPart.Position) == 2, "travel goes to open worlds only")
	-- plants
	local at = Layout.PLANTS[1][1]
	tell(p, "Pick", 1, 1)
	ok(state(p).foods.apple == nil, "food cannot be picked from afar")
	put(p, at + V(0, 3, 0))
	tell(p, "Pick", 1, 1) tell(p, "Pick", 1, 1) tell(p, "Pick", 1, 1)
	ok(state(p).foods.apple == 1, "a plant gives once", state(p).foods.apple)
	for _, junk in JUNK do tell(p, "Pick", junk, 1) tell(p, "Pick", 1, junk) end
	ok(state(p).foods.apple == 1, "junk picks nothing")
	put(p, Layout.PLANTS[1][1] + V(0, 3, 0))
	task.wait(41)
	tell(p, "Pick", 1, 1)
	ok(state(p).foods.apple == 2, "after 40 seconds it has grown again", state(p).foods.apple)
	-- chests
	ok(call(p, "Use", "chest1") == nil, "a chest does not open from afar")
	put(p, Layout.SITES[1].chest + V(4, 3, 0))
	local c = state(p).coins
	local got = call(p, "Use", "chest1")
	ok(type(got) == "table" and got.coins > 100 and state(p).coins >= c + got.coins, "it opens up close", got)
	ok(type(call(p, "Use", "chest1")) == "string", "and is empty for ten minutes")
	-- training
	local s = state(p)
	tell(p, "Rep")
	ok(state(p).strength == s.strength, "no lifting without the weight in hand")
	tell(p, "Hold", "weight")
	put(p, Layout.STATIONS[1] + V(0, 3, 0))
	for _ = 1, 40 do tell(p, "Rep") end
	ok(near(state(p).strength, s.strength + 1.5), "forty lifts at once count as one, 1.5x on the mat", state(p).strength)
	put(p, Layout.STATIONS[5] + V(0, 3, 0))
	task.wait(0.6)
	tell(p, "Rep")
	ok(near(state(p).strength, s.strength + 2.5), "the meteor does not help the weak", state(p).strength)
	for _, junk in JUNK do tell(p, "Hold", junk) end
	tell(p, "Hold", "stew")
	ok(state(p).food ~= "stew" and heard(p)[2].hold == "weight", "nobody holds what they do not have")
end

function T.trials()
	local Layout, Data = req(RS.ThrowGame.Layout), req(RS.ThrowGame.Data)
	local p = ready({ coins = 300, strength = 1000, worlds = 12, best = 4500, step = 7, stats = { platform = 1 } })
	local function start(i) put(p, Layout.SITES[i].start + V(0, 3, 0)) return call(p, "Use", "trial" .. i) end
	ok(start(1) == true and heard(p, "Trial")[1] == "start", "the acorn hunt starts at its sign")
	tell(p, "Trial", "thing", 1) tell(p, "Trial", "thing", 2)
	for _, junk in JUNK do tell(p, "Trial", "thing", junk) tell(p, "Trial", junk, 1) end
	task.wait(0.1)
	ok(heard(p, "Trial")[1] == "start", "acorns are not picked up from afar", heard(p, "Trial")[1])
	for k, at in Layout.THINGS[1] do put(p, at + V(0, 3, 0)) tell(p, "Trial", "thing", k) tell(p, "Trial", "thing", k) end
	ok(state(p).animals.fox == 1 and heard(p, "Trial")[1] == "won", "eight acorns win the fox")
	ok(start(1) == true, "it can be played again")
	for k, at in Layout.THINGS[1] do put(p, at + V(0, 3, 0)) tell(p, "Trial", "thing", k) end
	ok(state(p).animals.fox == 1 and heard(p, "Trial")[3].coins ~= nil, "a second win straight away pays coins, not levels")
	-- time runs out
	ok(start(2) == true, "the pride stone starts with 1,000 strength")
	for _ = 1, 100 do tell(p, "Rep") end
	ok(state(p).animals.lion == nil, "a hundred lifts at once are not a hundred lifts")
	task.wait(16)
	ok(heard(p, "Trial")[1] == "lost" and state(p).animals.lion == nil, "time runs out")
	ok(start(2) == true, "and it can be tried again")
	for _ = 1, 26 do tell(p, "Rep") task.wait(0.11) end
	ok(state(p).animals.lion == 1, "24 quick lifts win the lion")
	ok(type(start(6)) == "string", "the frozen boulder wants more strength")
	-- a climb
	ok(start(3) == true, "the pyramid starts")
	tell(p, "Trial", "top")
	ok(state(p).animals.camel == nil, "the top counts only at the top")
	put(p, Layout.SITES[3].stand + V(0, 3, 0))
	tell(p, "Trial", "top")
	ok(state(p).animals.camel == nil, "and not a second after the start")
	task.wait(5.2)
	put(p, Layout.SITES[3].stand + V(0, 3, 0)) -- the pyramid itself exists only on the players' side
	tell(p, "Trial", "top")
	ok(state(p).animals.camel == 1, "reaching it wins the camel")
	ok(type(start(12)) == "string" and state(p).animals.aurochs == nil, "the royal court wants 18 animals first")
	-- leaving by the portal ends it
	start(4)
	ok(call(p, "Travel", 0) == true and heard(p, "Trial")[1] == "lost", "travelling away ends a challenge")
end

function T.animals()
	local p = ready({ coins = 1e5, animals = { fox = 1, bunny = 1, snail = 1, lion = 1, panda = 1 }, team = { "fox" }, foods = { apple = 5 }, step = 7, stats = { platform = 1 } })
	ok(p:GetAttribute("Team") == "fox:1", "others can see who follows", p:GetAttribute("Team"))
	ok(call(p, "Animals", "team", "ghost") == nil and call(p, "Animals", "team", "aurochs") == nil, "only animals you have")
	for i, junk in JUNK do ok(call(p, "Animals", junk, "fox") == nil and call(p, "Animals", "team", junk) == nil, "junk " .. i .. " changes nothing") end
	call(p, "Animals", "team", "bunny") call(p, "Animals", "team", "lion")
	ok(type(call(p, "Animals", "team", "panda")) == "string" and #state(p).team == 3, "three follow at most")
	call(p, "Animals", "team", "fox")
	ok(#state(p).team == 2 and call(p, "Animals", "team", "panda") == true, "one leaves, another can come")
	call(p, "Animals", "show", "fox")
	local c = state(p).coins
	local rate = p:GetAttribute("Income")
	task.wait(20)
	ok(rate > 0 and near(state(p).coins, c + rate * 20, 0.03), "the fox in the pen earns " .. rate .. " a second", state(p).coins - c)
	local s = state(p)
	ok(call(p, "Animals", "level", "fox") == true and state(p).animals.fox == 2 and state(p).foods.apple == 3 and state(p).coins < s.coins, "two apples and coins raise the fox")
	ok(call(p, "Animals", "level", "fox") == true and state(p).foods.apple == nil, "three apples raise it again")
	ok(type(call(p, "Animals", "level", "fox")) == "string" and state(p).animals.fox == 3, "without apples it stays there")
end

function T.quests()
	local Data = req(RS.ThrowGame.Data)
	local p = ready({ coins = 0, step = 7, best = 300, stats = { platform = 1, throws = 200, perfects = 60 } })
	local s = state(p)
	ok(#s.quests == 3 and s.quests[1].id ~= s.quests[2].id and s.quests[2].id ~= s.quests[3].id, "three different quests run")
	ok(call(p, "Claim", "quest", s.quests[1].id) == nil and state(p).coins == 0, "an unfinished quest pays nothing")
	for i, junk in JUNK do ok(call(p, "Claim", junk, "best") == nil and call(p, "Claim", "quest", junk) == nil and call(p, "Claim", "feat", junk) == nil, "junk " .. i .. " claims nothing") end
	local got = call(p, "Claim", "feat", "chef")
	ok(got and got.coins > 0 and state(p).feats.chef == 1 and state(p).lucky == 2, "25 throws pay and bring a rainbow carrot")
	ok(call(p, "Claim", "feat", "chef") ~= nil and call(p, "Claim", "feat", "chef") == nil and state(p).feats.chef == 2, "each step once: 150 yes, 600 no")
	-- finish a quest by lifting
	local q = ready({ coins = 0, step = 7, best = 300, stats = { platform = 1 }, quests = { { id = "reps", goal = 3, from = 0, coins = 77 } } })
	tell(q, "Hold", "weight")
	for _ = 1, 3 do tell(q, "Rep") task.wait(0.55) end
	got = call(q, "Claim", "quest", "reps")
	s = state(q)
	ok(got and got.coins == 77 and s.coins == 77 and s.done == 1 and #s.quests == 3, "a finished quest pays and a new one comes", s.coins)
	ok(call(q, "Claim", "quest", "reps") == nil or s.quests[1].id == "reps", "and not twice")
	-- the first steps pay by themselves, in order
	local r = ready()
	onPlatform(r)
	task.wait(1.4)
	ok(state(r).step == 2 and state(r).coins == Data.STEPS[1].coins, "stepping onto the platform is the first step", state(r).step)
end

function T.saving()
	local p = ready()
	ok(saveOf(p).lock ~= nil and saveOf(p).lock.id == game.JobId, "the save is locked while playing")
	onPlatform(p)
	call(p, "Throw", 20, 0, false)
	task.wait(3.5)
	call(p, "Land", 0, -120, {})
	local coins = state(p).coins
	R.api.leave(p.Name)
	task.wait(1)
	ok(saveOf(p).lock == nil and saveOf(p).data.coins == coins and saveOf(p).data.stats.throws == 1, "leaving saves and lets go of the lock")
	local again = R.api.join(p.Name, p.UserId)
	call(again, "Hello")
	local s = state(again)
	ok(s.coins == coins and s.stats.throws == 1 and s.best > 100, "everything is there again")
	tell(again, "Hold", "weight")
	tell(again, "Rep")
	task.wait(63)
	ok(saveOf(again).data.strength > 10 and saveOf(again).lock ~= nil, "it saves by itself every minute", saveOf(again).data.strength)
	-- a server that still holds the save
	local held = newcomer({ coins = 777 }, { id = "server-b", t = os.time() })
	local t0 = os.clock()
	task.delay(6, function() saveOf(held).lock = nil end)
	call(held, "Hello")
	ok(state(held).coins == 777 and os.clock() - t0 > 6 and os.clock() - t0 < 12, "waits for the other server to finish saving", os.clock() - t0)
	-- a server that crashed and never lets go
	local stuck = newcomer({ coins = 42 }, { id = "server-c", t = os.time() })
	t0 = os.clock()
	call(stuck, "Hello")
	ok(state(stuck).coins == 42 and heard(stuck)[2].saving and os.clock() - t0 < 30, "a dead lock is taken over", os.clock() - t0)
	-- another server takes the save over: stop writing to it
	saveOf(stuck).lock = { id = "server-d", t = os.time() }
	saveOf(stuck).data.coins = 123456
	R.api.leave(stuck.Name)
	task.wait(1)
	ok(saveOf(stuck).data.coins == 123456 and saveOf(stuck).lock.id == "server-d", "a save that belongs to another server is left alone")
end

function T.trouble()
	-- a DataStore that fails two times out of three still loads and saves
	R.studio = false
	R.storeMode = "flaky"
	local p = newcomer({ coins = 10, strength = 55 })
	call(p, "Hello")
	ok(state(p).strength == 55 and heard(p)[2].saving, "loads through failing requests")
	tell(p, "Hold", "weight")
	tell(p, "Rep")
	R.api.leave(p.Name)
	task.wait(12)
	ok(saveOf(p).data.strength == 56 and saveOf(p).lock == nil, "saves through failing requests", saveOf(p).data.strength)
	-- one that never answers: play on, and never overwrite what is stored
	R.storeMode = "denied"
	local q = newcomer({ coins = 99, strength = 5000 })
	call(q, "Hello")
	ok(state(q).strength == 10 and not heard(q)[2].saving, "without a DataStore the game still runs, and says it is not saving")
	onPlatform(q)
	ok(call(q, "Throw", 20, 0, false) ~= nil, "and can be played")
	R.storeMode = "ok"
	R.api.leave(q.Name)
	task.wait(5)
	ok(saveOf(q).data.strength == 5000, "the old save is not overwritten")
	-- gone before the save arrives
	local r = newcomer({ coins = 5, strength = 70 })
	R.api.leave(r.Name)
	task.wait(3)
	ok(saveOf(r).data.strength == 70 and saveOf(r).lock == nil, "leaving while loading leaves the save intact and unlocked", saveOf(r).lock)
	-- the server shuts down with people on it
	local a, b = ready({ strength = 300 }), ready()
	tell(a, "Hold", "weight")
	tell(a, "Rep")
	R.api.close()
	task.wait(2)
	ok(saveOf(a).data.strength == 301 and saveOf(a).lock == nil and saveOf(b).lock == nil, "shutting down saves everybody")
end

function T.crowd()
	local seen, all = {}, {}
	for i = 1, 9 do all[i] = newcomer({ strength = 100 * i, best = 100 * i, animals = { fox = 1 } }) end
	local n = 0
	for _, p in all do
		call(p, "Hello")
		local plot = p:GetAttribute("Plot")
		if plot then
			if not seen[plot] then n += 1 end
			seen[plot] = p
		end
	end
	ok(n == 7, "seven plots besides the first player's; anyone beyond that still plays", n)
	-- one throws, the others hear where the food is
	onPlatform(all[9])
	ok(call(all[9], "Throw", 20, 0, false) ~= nil, "no plot, but throwing works")
	tell(all[9], "Fly", 1, 2, -30)
	local h = heard(all[1], "Fly")
	ok(h and h[1] == all[9] and h[2] == "carrot" and h[5] == -30 and heard(all[9], "Fly") == nil, "the others see the food fly")
	for _, junk in JUNK do tell(all[9], "Fly", junk, 0, 0) end
	ok(heard(all[1], "Fly")[3] == 1 or type(heard(all[1], "Fly")[3]) == "number" and math.abs(heard(all[1], "Fly")[3]) < 1e6, "but no junk")
	-- the boards, over all servers
	req(game:GetService("ServerScriptService").ThrowServer.Boards).refresh()
	local text = RS.ThrowBoards:GetAttribute("strength")
	local first = string.split(string.split(text, "\n")[1], "\t")
	ok(first[1] == all[9].Name and first[2] == "900" and #string.split(text, "\n") == 8, "the strongest leads the board, eight are listed", text)
	ok(all[3].leaderstats.Best.Value == 300 and all[3].leaderstats.Strength.Value == "300" and all[3].leaderstats.Animals.Value == 1, "the player list shows records", all[3].leaderstats.Best.Value)
	R.api.leave(all[1].Name)
	local late = ready()
	ok(late:GetAttribute("Plot") ~= nil, "a plot that comes free is given out again")
end

return {
	names = function() local n = {} for k in T do table.insert(n, k) end table.sort(n) return table.concat(n, " ") end,
	start = function(name)
		bad, lines = 0, {}
		R.done = nil
		task.spawn(function()
			local fine, err = xpcall(T[name], function(e) return debug.traceback(tostring(e)) end)
			if not fine then ok(false, name .. " stopped", err) end
			R.done = (if bad > 0 then "FAILED" else "passed") .. " " .. #lines .. " checks\n" .. table.concat(lines, "\n")
		end)
	end,
	result = function() return R.done or "" end,
}
