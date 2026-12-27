-- Throwing. The player's screen times the meter and flies the food through the map; the server
-- decides how hard the throw is, what flies past, how far it can have gone and what it brings.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage:WaitForChild("ThrowGame")
local Data = require(shared:WaitForChild("Data"))
local Rules = require(shared:WaitForChild("Rules"))
local Layout = require(shared:WaitForChild("Layout"))
local Flight = require(shared:WaitForChild("Flight"))
local Profile = require(script.Parent:WaitForChild("Profile"))
local Remotes = require(script.Parent:WaitForChild("Remotes"))
local Trials = require(script.Parent:WaitForChild("Trials"))

local Throws = {}
local rng = Random.new()

local function number(v: any): boolean
	return type(v) == "number" and v == v and math.abs(v) < 1e6
end

Remotes.Throw.OnServerInvoke = function(player: any, value: any, yaw: any, lucky: any): any
	local rec = Profile.get(player)
	if not rec or not number(value) or not number(yaw) then
		return nil
	end
	local root = Profile.root(player)
	if not root or not Layout.onPlatform(root.Position) then
		return nil
	end
	local now = os.clock()
	if rec.throw and now - rec.throw.at < 1.5 or now - (rec.landed or -9) < 0.4 then
		return nil
	end
	local s = rec.s
	local id = s.food
	if id ~= "carrot" and (s.foods[id] or 0) < 1 then
		return nil
	end
	value = math.clamp(math.floor(value + 0.5), 0, 20)
	local q = Rules.flight(s, id, value)
	local speed = Flight.speedFor(q.reach)
	if id ~= "carrot" then
		s.foods[id] -= 1
		if s.foods[id] <= 0 then
			s.foods[id] = nil
			s.food = "carrot"
		end
	end
	local charm = lucky == true and s.lucky > 0
	if charm then
		s.lucky -= 1
	end
	local throw = { at = now, seed = rng:NextInteger(1, 2 ^ 30), speed = speed, q = q, value = value, food = id, lucky = charm, yaw = math.clamp(yaw, -0.32, 0.32) }
	rec.throw = throw
	rec.hold = "food"
	Profile.count(rec, "throws")
	if value >= 19 then
		Profile.count(rec, "perfects")
	end
	Profile.act(rec, "throw")
	Profile.changed(rec)
	return { seed = throw.seed, speed = speed, q = q, value = value, food = id, lucky = charm, yaw = throw.yaw }
end

-- What everybody else sees of it.
Remotes.Fly.OnServerEvent:Connect(function(player: any, x: any, y: any, z: any)
	local rec = Profile.get(player)
	if rec and rec.throw and number(x) and number(y) and number(z) then
		for other in Profile.records do
			if other ~= player then
				Remotes.Fly:FireClient(other, player, rec.throw.food, x, y, z)
			end
		end
	end
end)

Remotes.Land.OnServerInvoke = function(player: any, x: any, z: any, taken: any): any
	local rec = Profile.get(player)
	local throw = rec and rec.throw
	if not throw or not number(x) or not number(z) or type(taken) ~= "table" then
		return nil
	end
	rec.throw = nil
	rec.landed = os.clock()
	for other in Profile.records do
		if other ~= player then
			Remotes.Fly:FireClient(other, player, throw.food)
		end
	end

	-- the things on the way are the ones this seed hangs up, each taken once
	local things = Flight.things(throw.seed, throw.speed, throw.q.reach)
	local got, seen = {}, {}
	local count = { ring = 0, spring = 0, coin = 0, clover = 0 }
	for i, k in taken do
		if i > 200 then
			break
		end
		local t = number(k) and things[k]
		if t and not seen[k] and t.z >= z - 12 then
			seen[k] = true
			table.insert(got, t)
			count[t.kind] += 1
		end
	end
	local most = math.min(Rules.FAR, Flight.furthest(throw.speed, throw.q, got))
	-- it also cannot have been faster than its own speed allows
	local fastest = throw.speed * (1 + 0.09 * throw.q.boost) ^ count.ring * 1.15
	most = math.min(most, (os.clock() - throw.at + 0.6) * fastest + 20)
	local distance = math.clamp(-z, 0, most)
	x = math.clamp(x, -74, 70)

	local s = rec.s
	local b = Rules.bonus(s)
	local base = Rules.coins(distance) * b.coins
	local air = base * Rules.AIR_COIN * count.coin
	local coins = math.floor(base + air + 0.5)
	Profile.earn(rec, coins)
	local record = distance > s.best + 0.5
	if record then
		s.best = distance
	end
	Profile.count(rec, "metres", distance)
	Profile.count(rec, "rings", count.ring)
	Profile.count(rec, "aircoins", count.coin)

	-- does the wild animal of this world come to the food?
	local world = Rules.worldAt(distance)
	local luck = throw.q.luck * (1 + 0.5 * count.clover) * (if throw.lucky then 100 else 1)
	local chance = Rules.chance(world, distance, luck)
	local animal
	if rng:NextNumber() < chance then
		animal = Profile.animal(rec, Data.wild[world].id)
	end
	local won = Trials.landed(rec, Vector3.new(x, 0, -distance), throw.value)
	Profile.changed(rec)
	return {
		distance = distance,
		coins = coins,
		record = record,
		world = world,
		animal = animal,
		won = won,
		odds = Data.wild[world].odds,
		luck = Rules.flightLuck(distance) * luck,
		opens = if record and s.worlds < #Data.WORLDS and distance >= Data.WORLDS[s.worlds + 1].reach then s.worlds + 1 else nil,
	}
end

return Throws
