--!strict
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Challenges = require(Shared.Challenges)
local Net = require(Shared.Net)
local Data = require(script.Parent.Data)
local Service = {}

function Service.refresh(player: Player)
	local p = Data.get(player)
	if not p then return end
	local day = Challenges.day(os.time())
	if p.daily.day ~= day then Data.put(player, { day = day, p = {}, done = {} }, "daily") end
end

function Service.growth(p: Data.Profile): number
	return 1 + math.min(Challenges.GrowthMax, p.growth * Challenges.GrowthPer)
end

export type Record = { distance: number, headshot: boolean, moving: boolean, airborne: boolean, streak: number, skill: number, tier: number }
function Service.record(player: Player, r: Record, incomePerSecond: number)
	Service.refresh(player)
	local p = Data.get(player)
	if not p then return end
	local changed = false
	local daily = p.daily
	for _, c in Challenges.forDay(daily.day) do
		if not daily.done[c.id] then
			local have = daily.p[c.id] or 0
			local new = have
			if c.stat == "streak" then
				new = math.max(have, r.streak)
			else
				local hit = c.stat == "any" or (c.stat == "distance" and r.distance >= (c.min or 0)) or (c.stat == "headshot" and r.headshot) or (c.stat == "moving" and r.moving)
					or (c.stat == "airborne" and r.airborne) or (c.stat == "skill" and r.skill >= (c.min or 0)) or (c.stat == "tier" and r.tier >= (c.min or 0))
				if hit then new = have + 1 end
			end
			if new ~= have then
				changed = true
				daily.p[c.id] = math.min(new, c.goal)
				if new >= c.goal then
					daily.done[c.id] = true
					local pay = Challenges.payout(c, incomePerSecond)
					Data.addCoins(player, pay)
					Data.put(player, p.growth + 1, "growth")
					Net.get("Toast"):FireClient(player, "challenge", { text = string.format(c.text, c.goal), coins = pay })
				end
			end
		end
	end
	if changed then Data.put(player, daily, "daily") end
end
return Service
