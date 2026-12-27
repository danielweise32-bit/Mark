-- The twelve animal challenges: gather, climb, lift, and hit the target.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage:WaitForChild("ThrowGame")
local Data = require(shared:WaitForChild("Data"))
local Rules = require(shared:WaitForChild("Rules"))
local Layout = require(shared:WaitForChild("Layout"))
local Profile = require(script.Parent:WaitForChild("Profile"))
local Remotes = require(script.Parent:WaitForChild("Remotes"))

local Trials = {}
Trials.AGAIN = 300 -- seconds before the same challenge pays out again

local function win(rec: any, world: number): any
	local first = rec.s.animals[Data.champion[world].id] == nil
	rec.won = rec.won or {}
	if not first and os.clock() - (rec.won[world] or -1e9) < Trials.AGAIN then
		local coins = math.floor(Rules.coins(world * Data.LENGTH - 200) * 2)
		Profile.earn(rec, coins)
		Profile.changed(rec)
		return { id = Data.champion[world].id, coins = coins, level = rec.s.animals[Data.champion[world].id] }
	end
	rec.won[world] = os.clock()
	local got = Profile.animal(rec, Data.champion[world].id)
	Profile.changed(rec)
	return got
end
local function finish(rec: any)
	local world = rec.trial.world
	rec.trial = nil
	Remotes.Trial:FireClient(rec.player, "won", world, win(rec, world))
end

-- Starts the challenge of a world; the answer is what to tell the player when it cannot start.
function Trials.start(rec: any, world: number): string?
	local t = Data.TRIALS[world]
	local s = rec.s
	if t.kind == "target" then
		local need = t.animals or 0
		if Rules.statOf(s, "animals") < need then
			return "Own " .. need .. " animals first"
		end
		return "Land a throw on the target" .. (if t.grade >= 19 then ", with PERFECT timing" elseif t.grade >= 14 then ", with GREAT timing" else "")
	end
	if t.strength and s.strength < t.strength then
		return "You need " .. Rules.short(t.strength) .. " strength"
	end
	rec.trial = { world = world, at = os.clock(), ends = os.clock() + t.time + 1, got = {}, n = 0 }
	Profile.count(rec, "trials")
	Profile.changed(rec)
	Remotes.Trial:FireClient(rec.player, "start", world, t.time)
	return nil
end

-- Something was picked up, or the player says they are at the top.
Remotes.Trial.OnServerEvent:Connect(function(player: any, what: any, k: any)
	local rec = Profile.get(player)
	local trial = rec and rec.trial
	if not trial then
		return
	end
	local t = Data.TRIALS[trial.world]
	if what == "thing" and t.kind == "collect" then
		local at = Layout.THINGS[trial.world][k]
		if at and not trial.got[k] and Profile.near(player, at, 16) then
			trial.got[k] = true
			trial.n += 1
			Remotes.Trial:FireClient(player, "count", trial.world, trial.n)
			if trial.n >= t.count then
				finish(rec)
			end
		end
	elseif what == "top" and t.kind == "climb" then
		local site = Layout.SITES[trial.world]
		-- nobody can climb that in under five seconds
		if Profile.near(player, site.stand + Vector3.new(0, 3, 0), 15) and os.clock() - trial.at > 5 then
			finish(rec)
		end
	elseif what == "stop" then
		rec.trial = nil
		Remotes.Trial:FireClient(player, "lost", trial.world)
	end
end)

-- A lift counts for a lifting challenge while you stand at its stone.
function Trials.lifted(rec: any)
	local trial = rec.trial
	if trial and Data.TRIALS[trial.world].kind == "lift" and Profile.near(rec.player, Layout.SITES[trial.world].start, 20) then
		trial.n += 1
		Remotes.Trial:FireClient(rec.player, "count", trial.world, trial.n)
		if trial.n >= Data.TRIALS[trial.world].count then
			finish(rec)
		end
	end
end
function Trials.lifting(rec: any): boolean
	return rec.trial ~= nil and Data.TRIALS[rec.trial.world].kind == "lift"
end

-- A throw came down; is it on a bullseye that this player may win?
function Trials.landed(rec: any, p: Vector3, value: number): any
	local world = Rules.worldAt(-p.Z)
	local t = Data.TRIALS[world]
	local target = Layout.SITES[world].target
	if not target or rec.s.worlds < world or value < t.grade or Rules.statOf(rec.s, "animals") < (t.animals or 0) then
		return nil
	end
	if (Vector3.new(p.X, 0, p.Z) - Vector3.new(target.X, 0, target.Z)).Magnitude > t.radius then
		return nil
	end
	Profile.count(rec, "trials")
	return win(rec, world)
end

function Trials.tick()
	for player, rec in Profile.records do
		if rec.trial and os.clock() > rec.trial.ends then
			local world = rec.trial.world
			rec.trial = nil
			Remotes.Trial:FireClient(player, "lost", world)
		end
	end
end

return Trials
