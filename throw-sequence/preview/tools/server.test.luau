-- Server tests. They run inside the preview's copy of the Roblox API, next to the real server
-- script, and talk to it only the way a client could: through its remotes.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local req = R.requirerFor("server")
local bad = 0
local lines = {}
local function ok(cond, what, got)
	if not cond then bad += 1 end
	table.insert(lines, (if cond then "  ok   " else "  FAIL ") .. what .. (if cond or got == nil then "" else " -> " .. tostring(got)))
end
local function call(p, name, ...)
	return R.invokeAs(p, RS.ThrowRemotes[name], ...)
end
local function saveOf(p) local rows = R.stores.ThrowSequence_v1 return rows and rows["p" .. p.UserId] end
local function heard(p) return p._heard and p._heard[1] end
local function near(a, b, tol) return math.abs(a - b) <= (tol or 1e-6) * math.max(1, math.abs(b)) end
local nextUser = 5000
local function newcomer(data)
	nextUser += 1
	if data then
		R.stores.ThrowSequence_v1 = R.stores.ThrowSequence_v1 or {}
		R.stores.ThrowSequence_v1["p" .. nextUser] = data
	end
	return R.api.join("Guest" .. nextUser, nextUser)
end

local T = {}

function T.rules()
	local Rules = req(RS.ThrowSequence.Rules)
	-- the odds on the label are the odds of the roll
	local rng = Random.new(11)
	for _, luck in { 1, 12, 58 } do
		local n, hits = 200000, {}
		for _ = 1, n do local c = Rules.roll(luck, rng:NextNumber()) hits[c.id] = (hits[c.id] or 0) + 1 end
		local worst, name = 0, ""
		for _, c in Rules.CREATURES do
			local want = Rules.chance(c, luck) * n
			if want > 40 then
				local z = math.abs((hits[c.id] or 0) - want) / math.sqrt(want)
				if z > worst then worst, name = z, c.id end
			end
		end
		ok(worst < 4.2, "luck " .. luck .. ": 200,000 rolls match the stated odds", name .. " off by " .. worst .. " sigma")
	end
	local sum = 0
	for _, c in Rules.CREATURES do sum += Rules.chance(c, 58) end
	ok(near(sum, 1), "chances add up to one", sum)
	ok(Rules.chance(Rules.byId.aurochs, 1) * 7750496 > 0.999, "the Aurochs is 1 in 7,750,496 at luck 1")
	local v, n = {}, 100000
	for _ = 1, n do local q = Rules.rollVariant(rng:NextNumber()) v[q.id] = (v[q.id] or 0) + 1 end
	for _, q in Rules.VARIANTS do ok(math.abs((v[q.id] or 0) - q.chance * n / 1000) < 4.5 * math.sqrt(q.chance * n / 1000), "variant " .. q.id .. " " .. q.chance / 10 .. "%", v[q.id]) end
	ok(Rules.short(7750496) == "7.75M" and Rules.money(1.55e58) == "$15.5Ocd" and Rules.short(999) == "999" and Rules.short(999999) ~= "1000K", "numbers are written like the reference", Rules.short(7750496) .. " " .. Rules.money(1.55e58) .. " " .. Rules.short(999999))
	-- garbage in a save never gets through
	local s = Rules.clean({ cash = 0 / 0, strength = -5, carrots = "x", arm = 1e9, counts = { ["fox:gold"] = 2.9, ["fox:pink"] = 1, nope = 3, ["bee:normal"] = -1 }, found = { owl = true, ghost = true } })
	ok(s.cash == 0 and s.strength == 0 and s.carrots == 1 and s.arm == Rules.UPGRADES.arm.max, "a damaged save is repaired")
	ok(s.counts["fox:gold"] == 2 and s.counts["fox:pink"] == nil and s.counts.nope == nil and s.counts["bee:normal"] == nil and s.found.owl and not s.found.ghost, "unknown creatures are dropped")
	ok(Rules.reach(1, 20) > Rules.reach(11433, 20) and near(Rules.reach(11433, 20), Rules.FAR), "11,433 strength reaches the end of the lane")
	ok(Rules.clean(nil).carrots == 1, "a new player starts with one carrot")
end

function T.throwing()
	local Rules = req(RS.ThrowSequence.Rules)
	local p = newcomer()
	local first = call(p, "Act", "hello")
	ok(first and first.carrots == 1 and first.throws == 0 and first.saving, "a new player gets a fresh, saved start")
	for _, junk in { { "20" }, { 0 / 0 }, { nil }, { {} }, { true } } do ok(call(p, "Throw", junk[1], true) == nil, "power " .. tostring(junk[1]) .. " is refused") end
	ok(heard(p) == nil, "and none of them changed anything")
	local a = call(p, "Throw", 1e9, true)
	ok(a and a.gain == 20 and a.boosted, "power above 20 counts as 20, and the carrot is used", a and a.gain)
	ok(a.luck == Rules.luck({ strength = 100, luck = 0, rebirths = 0 }, 20, true), "luck is worked out by the server", a.luck)
	ok(heard(p).carrots == 0 and heard(p).strength == 120 and heard(p).counts[a.id .. ":" .. a.variant] == 1, "the creature, strength and carrot are booked")
	ok(call(p, "Throw", 20, true) == nil, "a second throw straight away is refused")
	task.wait(Rules.THROW_GAP)
	local b = call(p, "Throw", -50, true)
	ok(b and not b.boosted and b.gain == 0, "no carrot, no boost; power below 0 counts as 0")
	for _ = 3, Rules.CARROT_EVERY do task.wait(Rules.THROW_GAP) call(p, "Throw", 10, false) end
	ok(heard(p).carrots == 1 and heard(p).throws == Rules.CARROT_EVERY, "every " .. Rules.CARROT_EVERY .. "th throw brings a carrot", heard(p).throws)
	ok(#string.split(p:GetAttribute("Pens"), ",") <= 3 and p:GetAttribute("Plot") ~= nil, "best creatures stand in three pens on a plot", p:GetAttribute("Pens"))
	ok(p.leaderstats.Cash.Value ~= "$0" and p.leaderstats.Rarest.Value ~= "-", "the player list shows cash and the rarest find", p.leaderstats.Cash.Value)
end

function T.spending()
	local Rules = req(RS.ThrowSequence.Rules)
	local p = newcomer({ data = { cash = 6000, throws = 3, counts = { ["fox:normal"] = 5, ["bee:gold"] = 1 }, last = os.time() } })
	call(p, "Act", "hello")
	local done, why = call(p, "Act", "luck")
	ok(done == false and why == "Not enough cash", "too expensive is refused", why)
	task.wait(0.2)
	ok(call(p, "Act", "arm") == true and heard(p).arm == 1 and heard(p).cash < 6000 - Rules.UPGRADES.arm.base + 1600, "Strong Arm costs its price", heard(p) and heard(p).cash)
	for _, junk in { "nope", "__index", 5, {}, "cash" } do task.wait(0.2) ok(call(p, "Act", junk) == false, "action " .. tostring(if type(junk) == "table" then "{}" else junk) .. " is refused") end
	task.wait(0.2)
	local cash, rate = heard(p).cash, heard(p).rate
	ok(rate == 1500, "three foxes earn $1,500 a second", rate)
	local sold = call(p, "Act", "sell")
	local after = heard(p)
	ok(sold and after.counts["fox:normal"] == 3 and after.counts["bee:gold"] == nil and after.rate == 1500, "selling keeps the ones in the pens")
	ok(after.cash > cash + 60 * (2 * 500 + 330) and after.cash < cash + 60 * (2 * 500 + 330) + 1500 * 4, "and pays a minute of income for each spare", after.cash - cash)
	task.wait(0.2)
	ok(call(p, "Act", "sell") == false, "nothing left to sell")
	local x = heard(p).cash
	task.wait(10)
	task.wait(0.2)
	call(p, "Act", "arm")
	ok(near(heard(p).cash + Rules.price({ arm = 1 }, "arm"), x + 1500 * 10.6, 0.02), "cash comes in with time", heard(p).cash)
	-- rebirth
	local q = newcomer({ data = { cash = 6e8, throws = 90, strength = 5000, arm = 4, luck = 3, pens = 2, bought = 3, carrots = 2, counts = { ["owl:ruby"] = 1 }, last = os.time() } })
	call(q, "Act", "hello")
	local before = q:GetAttribute("Income")
	local yes, text = call(q, "Act", "rebirth")
	local s = heard(q)
	ok(yes and text == "Rebirth 1!" and s.rebirths == 1 and s.cash == 0 and s.strength == 100 and s.arm == 0 and s.luck == 0 and s.bought == 0, "rebirth starts over")
	ok(s.pens == 2 and s.carrots == 3 and s.counts["owl:ruby"] == 1 and q:GetAttribute("Income") == before * 2, "but keeps creatures, pens and carrots, and doubles income")
	task.wait(0.2)
	ok(call(q, "Act", "rebirth") == false, "and has to be earned again")
end

function T.saving()
	local Rules = req(RS.ThrowSequence.Rules)
	local p = newcomer()
	call(p, "Act", "hello")
	ok(saveOf(p).lock ~= nil and saveOf(p).lock.id == game.JobId, "the save is locked while playing")
	call(p, "Throw", 20, true)
	local key = next(heard(p).counts)
	R.api.leave(p.Name)
	task.wait(1)
	ok(saveOf(p).lock == nil and saveOf(p).data.counts[key] == 1 and saveOf(p).data.throws == 1, "leaving saves and lets go of the lock")
	-- back after two hours
	R.skipped = (R.skipped or 0) + 7200
	local again = R.api.join(p.Name, p.UserId)
	local state, away = call(again, "Act", "hello")
	ok(state.throws == 1 and state.counts[key] == 1, "everything is there again")
	ok(near(away, state.rate * 7200 * Rules.OFFLINE_SHARE, 0.01), "two hours away pay half income", tostring(away))
	local _, twice = call(again, "Act", "hello")
	ok(twice == nil, "but only once")
	task.wait(70)
	ok(near(saveOf(again).data.cash, state.cash + state.rate * 65, 0.2), "it saves by itself every minute", saveOf(again).data.cash)
	-- a server that still holds the save
	local held = newcomer({ data = { cash = 777, throws = 9 }, lock = { id = "server-b", t = os.time() } })
	local t0 = os.clock()
	task.delay(6, function() saveOf(held).lock = nil end)
	local got = call(held, "Act", "hello")
	ok(got.cash >= 777 and got.throws == 9 and os.clock() - t0 > 6 and os.clock() - t0 < 12, "waits for the other server to finish saving", os.clock() - t0)
	-- a server that crashed and never lets go
	local stuck = newcomer({ data = { cash = 42, throws = 5 }, lock = { id = "server-c", t = os.time() } })
	t0 = os.clock()
	got = call(stuck, "Act", "hello")
	ok(got.throws == 5 and got.saving and os.clock() - t0 < 30, "a dead lock is taken over", os.clock() - t0)
	-- another server takes the save over: stop writing to it
	saveOf(stuck).lock = { id = "server-d", t = os.time() }
	saveOf(stuck).data.cash = 123456
	R.api.leave(stuck.Name)
	task.wait(1)
	ok(saveOf(stuck).data.cash == 123456 and saveOf(stuck).lock.id == "server-d", "a save that belongs to another server is left alone")
end

function T.trouble()
	-- a DataStore that fails two times out of three still loads and saves
	R.studio = false
	R.storeMode = "flaky"
	local p = newcomer({ data = { cash = 10, throws = 4 } })
	local s = call(p, "Act", "hello")
	ok(s.throws == 4 and s.saving, "loads through failing requests")
	call(p, "Throw", 20, false)
	R.api.leave(p.Name)
	task.wait(12)
	ok(saveOf(p).data.throws == 5 and saveOf(p).lock == nil, "saves through failing requests", saveOf(p).data.throws)
	-- one that never answers: play on, and never overwrite what is stored
	R.storeMode = "denied"
	local q = newcomer({ data = { cash = 99, throws = 50 } })
	s = call(q, "Act", "hello")
	ok(s and not s.saving and s.throws == 0, "without a DataStore the game still runs, and says it is not saving")
	ok(call(q, "Throw", 20, true) ~= nil, "and can be played")
	R.storeMode = "ok"
	R.api.leave(q.Name)
	task.wait(5)
	ok(saveOf(q).data.throws == 50, "the old save is not overwritten")
	-- gone before the save arrives
	local r = newcomer({ data = { cash = 5, throws = 7 } })
	R.api.leave(r.Name)
	task.wait(3)
	ok(saveOf(r).data.throws == 7 and saveOf(r).lock == nil, "leaving while loading leaves the save intact and unlocked", saveOf(r).lock)
	-- the server shuts down with people on it
	local a, b = newcomer(), newcomer()
	call(a, "Act", "hello") call(b, "Act", "hello")
	call(a, "Throw", 20, true)
	R.api.close()
	task.wait(2)
	ok(saveOf(a).data.throws == 1 and saveOf(a).lock == nil and saveOf(b).lock == nil, "shutting down saves everybody")
end

function T.crowd()
	local seen, all = {}, {}
	for i = 1, 8 do all[i] = newcomer() end
	for i, p in all do
		call(p, "Act", "hello")
		local plot = p:GetAttribute("Plot")
		if plot then ok(not seen[plot], p.Name .. " has a plot of their own", plot) seen[plot] = true end
	end
	local n = 0
	for _ in seen do n += 1 end
	ok(n == 5, "five plots besides the first player's; anyone beyond that still plays", n)
	R.api.leave(all[1].Name)
	local late = newcomer()
	call(late, "Act", "hello")
	ok(late:GetAttribute("Plot") ~= nil, "a plot that comes free is given out again")
	ok(call(all[8], "Throw", 20, true) ~= nil, "no plot, but throwing works")
end

return {
	names = function() local n = {} for k in T do table.insert(n, k) end table.sort(n) return table.concat(n, " ") end,
	start = function(name)
		bad, lines = 0, {}
		R.done = nil
		task.spawn(function()
			local fine, err = xpcall(T[name], function(e) return debug.traceback(tostring(e)) end)
			if not fine then ok(false, name .. " stopped", err) end
			R.done = (if bad > 0 then "FAILED" else "passed") .. "\n" .. table.concat(lines, "\n")
		end)
	end,
	result = function() return R.done or "" end,
}
