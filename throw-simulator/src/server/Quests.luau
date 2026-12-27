-- First steps, quests and achievements.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage:WaitForChild("ThrowGame")
local Data = require(shared:WaitForChild("Data"))
local Rules = require(shared:WaitForChild("Rules"))
local Layout = require(shared:WaitForChild("Layout"))
local Profile = require(script.Parent:WaitForChild("Profile"))
local Remotes = require(script.Parent:WaitForChild("Remotes"))

local Quests = {}
local rng = Random.new()

local function fill(rec: any)
	while rec.s.step > #Data.STEPS and #rec.s.quests < 3 do
		table.insert(rec.s.quests, Rules.newQuest(rec.s, rng:NextNumber()))
	end
end
-- The first steps pay out by themselves, so nobody has to find a menu to go on.
local function steps(rec: any)
	local s = rec.s
	while s.step <= #Data.STEPS and Rules.stepProgress(s) >= Data.STEPS[s.step].n do
		local q = Data.STEPS[s.step]
		s.step += 1
		Profile.earn(rec, q.coins)
		s.lucky += q.lucky or 0
		if q.animal then
			Profile.animal(rec, q.animal)
			Profile.notice(rec.player, Data.animal[q.animal].name .. " follows you now!", "good")
		else
			Profile.notice(rec.player, "Done! +" .. Rules.short(q.coins) .. " coins", "good")
		end
	end
	fill(rec)
end
Profile.onCount = steps
Profile.onReady = steps

Remotes.Claim.OnServerInvoke = function(player: any, kind: any, id: any): any
	local rec = Profile.get(player)
	if not rec then
		return nil
	end
	local s = rec.s
	if kind == "quest" then
		for i, q in s.quests do
			if q.id == id and Rules.questProgress(s, q) >= q.goal then
				table.remove(s.quests, i)
				s.done += 1
				Profile.earn(rec, q.coins)
				local lucky = if s.done % 3 == 0 then 1 else 0
				s.lucky += lucky
				table.insert(s.quests, i, Rules.newQuest(s, rng:NextNumber()))
				Profile.changed(rec)
				return { coins = q.coins, lucky = lucky }
			end
		end
	elseif kind == "feat" and type(id) == "string" and Data.feat[id] then
		local f = Data.feat[id]
		local tier = s.feats[id] + 1
		if f.tiers[tier] and Rules.statOf(s, f.stat) >= f.tiers[tier] then
			s.feats[id] = tier
			local coins = Rules.featCoins(s, tier)
			Profile.earn(rec, coins)
			s.lucky += 1
			Profile.changed(rec)
			return { coins = coins, lucky = 1 }
		end
	end
	return nil
end

-- Standing on the platform is the very first step.
function Quests.tick()
	for player, rec in Profile.records do
		if rec.ready and rec.s.stats.platform == 0 then
			local root = Profile.root(player)
			if root and Layout.onPlatform(root.Position) then
				Profile.count(rec, "platform")
				Profile.changed(rec)
			end
		end
	end
end

return Quests
