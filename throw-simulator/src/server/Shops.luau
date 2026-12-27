-- Buying, selling, lifting, picking food, animals, chests and opening worlds.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage:WaitForChild("ThrowGame")
local Data = require(shared:WaitForChild("Data"))
local Rules = require(shared:WaitForChild("Rules"))
local Layout = require(shared:WaitForChild("Layout"))
local Profile = require(script.Parent:WaitForChild("Profile"))
local Remotes = require(script.Parent:WaitForChild("Remotes"))
local Trials = require(script.Parent:WaitForChild("Trials"))

local Shops = {}
local rng = Random.new()
Shops.REGROW = 40 -- seconds until a plant has food again

local function at(player: any, spot: string): boolean
	return Profile.near(player, Layout.spot[spot].at, 45)
end

---------------------------------------------------------------- shops and the bag
local BUY: any = {}
function BUY.pack(rec: any, id: any): any
	local f = Data.food[id]
	local s = rec.s
	if not f or f.world == 0 or f.world > s.worlds or not at(rec.player, "foodshop") then
		return nil
	end
	local n = math.min(Data.PACK, Rules.bag(s) - Rules.carried(s))
	if n < 1 then
		return "Your bag is full"
	elseif not Profile.pay(rec, f.price * n) then
		return "Not enough coins"
	end
	s.foods[id] = (s.foods[id] or 0) + n
	return true
end
function BUY.level(rec: any, id: any): any
	local f = Data.food[id]
	if not f or f.world > rec.s.worlds or not at(rec.player, "foodshop") then
		return nil
	elseif not Profile.pay(rec, Rules.foodPrice(rec.s, id)) then
		return "Not enough coins"
	end
	rec.s.levels[id] = (rec.s.levels[id] or 0) + 1
	Profile.count(rec, "levels")
	return true
end
function BUY.upgrade(rec: any, id: any): any
	if not Data.upgrade[id] or not at(rec.player, "workshop") then
		return nil
	elseif not Profile.pay(rec, Rules.upgradePrice(rec.s, id)) then
		return "Not enough coins"
	end
	rec.s.ups[id] += 1
	Profile.count(rec, "levels")
	return true
end
function BUY.weight(rec: any, _: any): any
	local w = Data.WEIGHTS[rec.s.weight + 1]
	if not w or not at(rec.player, "trainer") then
		return nil
	elseif not Profile.pay(rec, w.price) then
		return "Not enough coins"
	end
	rec.s.weight += 1
	rec.hold = "weight"
	Profile.count(rec, "levels")
	return true
end
function BUY.sell(rec: any, id: any): any
	local f = Data.food[id]
	local n = rec.s.foods[id]
	if not f or not n then
		return nil
	end
	rec.s.foods[id] = nil
	if rec.s.food == id then
		rec.s.food = "carrot"
	end
	Profile.earn(rec, f.sell * n)
	return true
end
Remotes.Shop.OnServerInvoke = function(player: any, what: any, id: any): any
	local rec = Profile.get(player)
	local f = type(what) == "string" and BUY[what]
	if not rec or not f or (id ~= nil and type(id) ~= "string") then
		return nil
	end
	local done = f(rec, id)
	if done == true then
		Profile.changed(rec)
	end
	return done
end

-- What is in the player's hand: a weight, or one of the foods they carry.
Remotes.Hold.OnServerEvent:Connect(function(player: any, what: any)
	local rec = Profile.get(player)
	if not rec or type(what) ~= "string" then
		return
	end
	if what == "weight" then
		rec.hold = "weight"
	elseif what == "carrot" or (Data.food[what] and (rec.s.foods[what] or 0) > 0) then
		rec.s.food = what
		rec.hold = "food"
	end
	Profile.changed(rec)
end)

---------------------------------------------------------------- training
Remotes.Rep.OnServerEvent:Connect(function(player: any)
	local rec = Profile.get(player)
	local root = rec and Profile.root(player)
	if not root or rec.hold ~= "weight" and not Trials.lifting(rec) then
		return
	end
	local now = os.clock()
	if now - (rec.lastRep or -9) < Data.REP * 0.8 and not Trials.lifting(rec) or now - (rec.lastRep or -9) < 0.1 then
		return
	end
	rec.lastRep = now
	if Trials.lifting(rec) then
		Trials.lifted(rec)
	else
		local k = Layout.stationAt(root.Position)
		local st = k and Data.STATIONS[k]
		local times = if st and rec.s.strength >= st.need then st.times else 1
		rec.s.strength = math.min(1e15, rec.s.strength + Rules.gain(rec.s, times))
		Profile.count(rec, "reps")
	end
	Profile.act(rec, "lift")
	Profile.changed(rec)
end)

---------------------------------------------------------------- food that grows in the worlds
Remotes.Pick.OnServerEvent:Connect(function(player: any, world: any, k: any)
	local rec = Profile.get(player)
	local at0 = rec and type(world) == "number" and Layout.PLANTS[world] and Layout.PLANTS[world][k]
	if not at0 or world > rec.s.worlds then
		return
	end
	local s = rec.s
	local b = Rules.bonus(s)
	if not Profile.near(player, at0, 12 + 8 * b.magnet) then
		return
	end
	local key = world * 100 + k
	local now = os.clock()
	if rec.picked[key] and now - rec.picked[key] < Shops.REGROW - 1 then
		return
	end
	local room = Rules.bag(s) - Rules.carried(s)
	if room < 1 then
		return
	end
	rec.picked[key] = now
	local id = Data.FOODS[world + 1].id
	local n = 1 + (if rng:NextNumber() < b.food - 1 then 1 else 0) + (if rng:NextNumber() < b.food - 2 then 1 else 0)
	s.foods[id] = (s.foods[id] or 0) + math.min(room, n)
	if s.food == "carrot" and s.stats.forage == 0 then
		s.food = id -- the first one goes straight into the hand
	end
	Profile.count(rec, "forage", math.min(room, n))
	Profile.changed(rec)
end)

---------------------------------------------------------------- animals
Remotes.Animals.OnServerInvoke = function(player: any, what: any, id: any): any
	local rec = Profile.get(player)
	local s = rec and rec.s
	if not s or type(id) ~= "string" or not s.animals[id] then
		return nil
	end
	local function toggle(from: any, max: number, full: string): any
		local i = table.find(from, id)
		if i then
			table.remove(from, i)
		elseif #from >= max then
			return full
		else
			table.insert(from, id)
		end
		Profile.changed(rec)
		return true
	end
	if what == "team" then
		return toggle(s.team, Data.TEAM + s.ups.team, "Your team is full")
	elseif what == "show" then
		return toggle(s.show, Data.PENS, "Your pens are full")
	elseif what == "level" then
		local price, n, food = Rules.animalPrice(s, id)
		if not price then
			return nil
		elseif (s.foods[food] or 0) < n then
			return "Bring " .. n .. " x " .. Data.food[food].name
		elseif not Profile.pay(rec, price) then
			return "Not enough coins"
		end
		s.foods[food] -= n
		if s.foods[food] <= 0 then
			s.foods[food] = nil
			if s.food == food then
				s.food = "carrot"
			end
		end
		s.animals[id] += 1
		Profile.count(rec, "levels")
		Profile.changed(rec)
		return true
	end
	return nil
end

---------------------------------------------------------------- worlds, chests, challenges
local function put(player: any, cf: CFrame)
	local c = player.Character
	if c and c:FindFirstChild("HumanoidRootPart") then
		c:PivotTo(cf)
	end
end
Remotes.Travel.OnServerInvoke = function(player: any, world: any): any
	local rec = Profile.get(player)
	if not rec or type(world) ~= "number" or world ~= world or world % 1 ~= 0 or world < 0 or world > rec.s.worlds then
		return nil
	end
	if os.clock() - (rec.travelled or -9) < 1 or rec.throw then
		return nil
	end
	rec.travelled = os.clock()
	if rec.trial then
		Remotes.Trial:FireClient(player, "lost", rec.trial.world)
		rec.trial = nil
	end
	put(player, Layout.arrival(world))
	return true
end

function Shops.open(rec: any, world: number): any
	local w = Data.WORLDS[world]
	local s = rec.s
	if not w or world ~= s.worlds + 1 then
		return if w and world > s.worlds then "Open the world before it first" else nil
	elseif s.best < w.reach then
		return "Throw " .. Rules.metres(w.reach) .. " first"
	elseif not Profile.pay(rec, w.price) then
		return "You need " .. Rules.short(w.price) .. " coins"
	end
	s.worlds = world
	Profile.changed(rec)
	return true
end
Remotes.Use.OnServerInvoke = function(player: any, id: any): any
	local rec = Profile.get(player)
	local spot = type(id) == "string" and Layout.spot[id]
	if not rec or not spot or not spot.world then
		return nil
	end
	-- a world can also be opened from the travel window
	if spot.kind == "gate" then
		return Shops.open(rec, spot.world)
	end
	if spot.world > rec.s.worlds or not Profile.near(player, spot.at, spot.r + 14) then
		return nil
	end
	if spot.kind == "trial" then
		if rec.trial or rec.throw then
			return nil
		end
		return Trials.start(rec, spot.world) or true
	elseif spot.kind == "chest" then
		local left = rec.s.chests[spot.world] + Layout.CHEST_WAIT - os.time()
		if left > 0 then
			return "Full again in " .. math.ceil(left / 60) .. " min"
		end
		rec.s.chests[spot.world] = os.time()
		local coins = math.floor(Rules.coins(math.max(spot.world * Data.LENGTH - 200, rec.s.best * 0.7)) * 5 * Rules.bonus(rec.s).coins)
		local lucky = if rng:NextNumber() < 0.4 then 1 else 0
		Profile.earn(rec, coins)
		rec.s.lucky += lucky
		Profile.count(rec, "chests")
		Profile.changed(rec)
		return { coins = coins, lucky = lucky }
	end
	return nil
end

-- Nobody walks past a gate they have not opened.
function Shops.tick()
	for player, rec in Profile.records do
		local root = rec.ready and Profile.root(player)
		if root then
			local world = Layout.worldOf(root.Position)
			if world > rec.s.worlds and root.Position.Z < Layout.z(rec.s.worlds + 1, 6) then
				put(player, CFrame.new(-2, Layout.at(1, -2, 0).Y + 4, Layout.z(rec.s.worlds + 1, -14)))
			elseif root.Position.Y < -60 then
				put(player, Layout.arrival(0))
			end
		end
	end
end

return Shops
