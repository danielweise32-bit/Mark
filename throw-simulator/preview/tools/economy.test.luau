-- Plays the numbers of the game for hours: somebody who trains, throws, gathers food and spends
-- sensibly. Uses the real rules; only the time each thing takes is assumed.
local RS = game:GetService("ReplicatedStorage")
local req = R.requirerFor("server")
local Rules, Data, Flight = req(RS.ThrowGame.Rules), req(RS.ThrowGame.Data), req(RS.ThrowGame.Flight)

local function best(s)
	local id, top = "carrot", Rules.foodPower(s, "carrot")
	for f, n in s.foods do
		if n > 0 and Rules.foodPower(s, f) > top then id, top = f, Rules.foodPower(s, f) end
	end
	return id
end
local function run(seed, skill, hours)
	local rng = Random.new(seed)
	local s = Rules.clean({ step = 7, coins = 450, strength = 40, best = 200, animals = { snail = 1 }, team = { "snail" } })
	local t, opened, first = 150, { [1] = 0 }, {}
	local log, throws, trained, spent = {}, 0, 0, {}
	local chest, quest = 0, 0
	local function animal(id)
		if not s.animals[id] then s.animals[id] = 1 first[id] = t elseif s.animals[id] < 20 then s.animals[id] += 1 end
		-- the strongest three for throwing and training walk along, the best earners stand in the pens
		local list = {}
		for a in s.animals do table.insert(list, a) end
		table.sort(list, function(a, b)
			local function w(x) local d = Data.animal[x] return Rules.bonusOf(x, s.animals[x]) * (if d.bonus == "power" then 3 elseif d.bonus == "gain" then 2.4 elseif d.bonus == "coins" then 2 elseif d.bonus == "luck" then 1 else 0.5) end
			return w(a) > w(b)
		end)
		s.team = {}
		for i = 1, math.min(#list, Data.TEAM + s.ups.team) do s.team[i] = list[i] end
		table.sort(list, function(a, b) return Rules.income(a, s.animals[a]) > Rules.income(b, s.animals[b]) end)
		s.show = {}
		for i = 1, math.min(#list, Data.PENS) do s.show[i] = list[i] end
	end
	local function pass(dt) t += dt s.coins += Rules.totalIncome(s) * dt end
	local function buy()
		-- a world first, once it is within sight
		for _ = 1, 40 do
			local w = Data.WORLDS[s.worlds + 1]
			if w and s.best >= w.reach then
				if s.coins >= w.price then s.coins -= w.price s.worlds += 1 opened[s.worlds] = t table.insert(log, string.format("%s %.0f min (%s strength, %s coins)", w.name, t / 60, Rules.short(s.strength), Rules.short(s.coins))) continue end
				if w.price < s.coins * 3 then return end -- saving up
			end
			local pick, worth = nil, 0
			local function offer(what, price, value) if price and price <= s.coins and value / price > worth then pick, worth = { what, price }, value / price end end
			local w2 = Data.WEIGHTS[s.weight + 1]
			if w2 then offer("weight", w2.price, 1.1) end
			local b = Rules.bonus(s)
			offer("grip", Rules.upgradePrice(s, "grip"), 0.12 / (1 + 0.12 * s.ups.grip))
			offer("charm", Rules.upgradePrice(s, "charm"), 0.03)
			offer("rings", Rules.upgradePrice(s, "rings"), 0.04)
			offer("wings", Rules.upgradePrice(s, "wings"), 0.03)
			offer("bag", Rules.upgradePrice(s, "bag"), 0.02)
			offer("magnet", Rules.upgradePrice(s, "magnet"), 0.02)
			offer("shoes", Rules.upgradePrice(s, "shoes"), 0.02)
			offer("steady", Rules.upgradePrice(s, "steady"), 0.03)
			offer("team", Rules.upgradePrice(s, "team"), 0.35)
			local f = Data.FOODS[s.worlds + 1]
			offer("level", Rules.foodPrice(s, f.id), 0.1 / (1 + 0.1 * (s.levels[f.id] or 0)))
			if not pick then return end
			s.coins -= pick[2]
			spent[pick[1]] = (spent[pick[1]] or 0) + pick[2]
			if pick[1] == "weight" then s.weight += 1 elseif pick[1] == "level" then s.levels[f.id] = (s.levels[f.id] or 0) + 1 else s.ups[pick[1]] += 1 end
			if pick[1] == "team" then animal("snail") end
		end
	end
	local function train(seconds)
		local st = 1
		for i, q in Data.STATIONS do if s.strength >= q.need then st = i end end
		local reps = seconds / (Data.REP * 1.1)
		s.strength += Rules.gain(s, Data.STATIONS[st].times) * reps
		trained += seconds
		pass(seconds)
	end
	local function throw()
		local id = best(s)
		if id ~= "carrot" then s.foods[id] -= 1 end
		local value = if rng:NextNumber() < 0.25 + 0.45 * skill then 20 else rng:NextInteger(9, 18)
		local q = Rules.flight(s, id, value)
		local d = math.min(Rules.FAR, q.reach * (1 + 0.1 * skill * rng:NextNumber() * q.glide + 0.05 * rng:NextNumber() * q.boost))
		local b = Rules.bonus(s)
		s.coins += math.floor(Rules.coins(d) * b.coins * (1 + Rules.AIR_COIN * (2 + 3 * skill)))
		s.best = math.max(s.best, d)
		throws += 1
		pass(5.5 + Flight.run(Flight.FROM, Flight.speedFor(q.reach), { steer = 1, bounce = q.bounce, glide = q.glide, boost = 1 }).t)
		local w = Rules.worldAt(d)
		if rng:NextNumber() < Rules.chance(w, d, q.luck * 1.15) then animal(Data.wild[w].id) end
	end
	local function gather(n)
		-- on foot: a plant every 2.6 seconds
		local f = Data.FOODS[s.worlds + 1]
		pass(14)
		for _ = 1, n do
			if Rules.carried(s) >= Rules.bag(s) then
				local sold = false
				for id, k in s.foods do if id ~= f.id and k > 0 then s.coins += Data.food[id].sell * k s.foods[id] = nil sold = true break end end
				if not sold then break end
			end
			s.foods[f.id] = (s.foods[f.id] or 0) + 1
			pass(2.6)
		end
	end
	local NEED = { lift = true }
	while t < hours * 3600 do
		gather(8)
		buy()
		train(60)
		buy()
		for _ = 1, 8 do throw() buy() end
		if t > chest + 600 then
			chest = t
			s.coins += math.floor(Rules.coins(math.max(s.worlds * 400 - 200, s.best * 0.7)) * 5 * Rules.bonus(s).coins)
			pass(25)
		end
		if t > quest + 240 then quest = t s.coins += Rules.coins(math.max(150, s.best)) * 3 s.lucky += 1 / 3 end
		-- the challenge of the newest world
		for w = 1, s.worlds do
			local c, tr = Data.champion[w], Data.TRIALS[w]
			if not s.animals[c.id] and rng:NextNumber() < 0.35 + 0.4 * skill and (not tr.strength or s.strength >= tr.strength) and Rules.statOf(s, "animals") >= (tr.animals or 0) and s.best > w * 400 - 200 then pass(tr.time or 60) animal(c.id) end
		end
		local n = 0
		for _ in s.animals do n += 1 end
		if n == 25 and not first.all then first.all = t end
	end
	local n = 0
	for _ in s.animals do n += 1 end
	return log, { hours = t / 3600, strength = s.strength, coins = s.coins, best = s.best, animals = n, all = first.all, throws = throws, trained = trained / t, opened = opened, spent = spent, weight = s.weight, grip = s.ups.grip }
end
return {
	go = function(seed, skill, hours)
		local log, r = run(seed, skill, hours)
		local o = {}
		for i = 2, 12 do table.insert(o, if r.opened[i] then string.format("%.0f", r.opened[i] / 60) else "-") end
		local sp = {}
		for k, v in r.spent do table.insert(sp, k .. " " .. Rules.short(v)) end
		return string.format("skill %.1f: worlds 2-12 after %s min | all 25 animals: %s | after %.0f h: best %.0f m, strength %s, %s coins, %d animals, %d throws, weight %d, grip %d, spent %s", skill, table.concat(o, " "), if r.all then string.format("%.1f h", r.all / 3600) else "not yet (" .. r.animals .. ")", r.hours, r.best, Rules.short(r.strength), Rules.short(r.coins), r.animals, r.throws, r.weight, r.grip, table.concat(sp, ", "))
	end,
}
