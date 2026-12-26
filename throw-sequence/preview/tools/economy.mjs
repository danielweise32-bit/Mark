// Plays the rules without any graphics, as a sensible player would, to see how the pace feels.
//   node tools/economy.mjs [players] [hours]
import { boot, errors } from './run.mjs';
const [, , players = '40', hours = '12'] = process.argv;
const LUAU = `
return function(players, hours)
	local Rules = R.requirerFor("client")(game:GetService("ReplicatedStorage").ThrowSequence.Rules)
	local marks = {}
	local function mark(name, t) marks[name] = marks[name] or {} table.insert(marks[name], t) end
	local final = { throws = 0, strength = 0, rebirths = 0 }
	for p = 1, players do
		local rng = Random.new(p * 77)
		local s = Rules.clean(nil)
		local t, seen = 0, {}
		while t < hours * 3600 do
			-- a throw: some luck with the meter, fewer misses than hits
			local u = rng:NextNumber()
			local power = if u < 0.45 then 20 elseif u < 0.8 then rng:NextInteger(12, 17) else rng:NextInteger(3, 11)
			local boost = s.carrots > 0
			if boost then s.carrots -= 1 end
			local c = Rules.roll(Rules.luck(s, power, boost), rng:NextNumber())
			local v = Rules.rollVariant(rng:NextNumber())
			local key = Rules.key(c.id, v.id)
			s.counts[key] = (s.counts[key] or 0) + 1
			if not s.found[c.id] then s.found[c.id] = true mark("creature " .. string.format("%02d ", c.index) .. c.id, t) end
			s.strength += Rules.gain(s, power)
			if s.strength >= Rules.FULL_STRENGTH and not seen.far then seen.far = true mark("reaches the end of the lane", t) end
			s.throws += 1
			if s.throws % Rules.CARROT_EVERY == 0 then s.carrots += 1 end
			local dt = 13 + 3 * rng:NextNumber()
			t += dt
			Rules.addCash(s, Rules.income(s) * dt)
			if s.throws % 10 == 0 then
				local left, n, cash = Rules.spares(s)
				for k, q in left do s.counts[k] -= q if s.counts[k] <= 0 then s.counts[k] = nil end end
				Rules.addCash(s, cash)
			end
			-- spend: rebirth first, then whatever is cheapest
			if s.rebirths < Rules.REBIRTH_MAX and s.cash >= Rules.rebirthPrice(s) then
				s.rebirths += 1
				mark("rebirth " .. string.format("%02d", s.rebirths), t)
				s.cash, s.strength, s.arm, s.luck, s.bought = 0, Rules.START_STRENGTH, 0, 0, 0
				s.carrots += 1
			end
			for _ = 1, 50 do
				local pick, low
				for _, what in { "arm", "luck", "pens", "carrot" } do
					if not Rules.maxed(s, what) then
						local cost = Rules.price(s, what)
						if cost <= s.cash and cost < (low or math.huge) and (what ~= "carrot" or cost < s.cash * 0.3) then pick, low = what, cost end
					end
				end
				if not pick then break end
				s.cash -= low
				if pick == "carrot" then s.carrots += 1 s.bought += 1 else s[pick] += 1 end
				if s[pick] == 5 and not seen[pick] then seen[pick] = true mark(pick .. " level 5", t) end
			end
		end
		final.throws += s.throws / players
		final.rebirths += s.rebirths / players
	end
	local rows = {}
	for name, list in marks do
		table.sort(list)
		table.insert(rows, { list[math.ceil(#list / 2)], string.format("%8.1f min (fastest %6.1f)  %3d%%  %s", list[math.ceil(#list / 2)] / 60, list[1] / 60, #list / players * 100, name) })
	end
	table.sort(rows, function(a, b) return a[1] < b[1] end)
	local out = {}
	for _, r in rows do table.insert(out, r[2]) end
	table.insert(out, string.format("average after %g h: %.0f throws, %.1f rebirths", hours, final.throws, final.rebirths))
	return table.concat(out, "\\n")
end`;
const api = await boot({}, LUAU);
const r = await api.test(+players, +hours); console.log(Array.isArray(r) ? r[0] : r); process.exit(errors() ? 1 : 0);
