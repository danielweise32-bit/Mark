--!strict
-- The only code in the game that can create a captured creature.
-- The client sends where it stood, where it aimed and when. The server checks each claim,
-- rewinds the creatures to that instant, and does the hit test itself.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Weapons = require(Shared.Weapons)
local Motion = require(Shared.Motion)
local Skill = require(Shared.Skill)
local Net = require(Shared.Net)
local Data = require(script.Parent.Data)
local Guard = require(script.Parent.Guard)
local CreatureService = require(script.Parent.CreatureService)
local ChallengeService = require(script.Parent.ChallengeService)
local PlotService = require(script.Parent.PlotService)
local Players = game:GetService("Players")

local Service = {}
type Session = { last: number, reload: number, tried: boolean, streak: number, streakAt: number }
local sessions: { [Player]: Session } = {}

local rayParams: RaycastParams
local function terrainRay(origin: Vector3, dir: Vector3): RaycastResult?
	if not rayParams then
		rayParams = RaycastParams.new()
		rayParams.FilterType = Enum.RaycastFilterType.Include
		rayParams.FilterDescendantsInstances = { workspace:WaitForChild("Map") }
	end
	return workspace:Raycast(origin, dir, rayParams)
end

local function count(t: { [any]: any }): number
	local n = 0
	for _ in t do n += 1 end
	return n
end
Service.count = count

local function capture(player: Player, p: Data.Profile, c: CreatureService.Creature, shot: { dist: number, head: boolean, speed: number, air: boolean }, session: Session, now: number)
	session.streak = if now - session.streakAt < Config.StreakTimeout then session.streak + 1 else 1
	session.streakAt = now
	local weapon = Weapons.ById[p.equipped]
	local level = p.weapons[p.equipped]
	local result = Skill.score({
		distance = shot.dist, headshot = shot.head, speed = shot.speed, airborne = shot.air, streak = session.streak, vigor = c.vigor,
		growth = ChallengeService.growth(p), power = Weapons.power(weapon, level),
	})
	local sp = c.sp
	local tier = result.tier
	local full = count(p.inv) >= Config.InventoryMax
	local len = math.round(sp.length * Skill.Tiers[tier].scale * (0.94 + (c.id % 13) * 0.01) * 10) / 10
	local bounty = Skill.bounty(sp.income, tier)
	local uid: string? = nil
	if full then
		bounty += Skill.sell(sp.income, tier) -- bag is full: the creature is released for its sale value
	else
		uid = "c" .. p.nextId
		Data.put(player, p.nextId + 1, "nextId")
		Data.put(player, { s = sp.id, t = tier, len = len, v = c.vigor, d = math.round(shot.dist), at = os.time() }, "inv", uid)
		-- the first creatures go straight to the sanctuary, so income starts by itself
		if count(p.placed) < math.min(p.slots, 2) and p.stats.captures < 2 then
			Data.put(player, true, "placed", uid :: string)
			PlotService.publish(player)
		end
	end
	Data.addCoins(player, bounty)
	local idx = p.index[sp.id]
	local isNew = idx == nil
	local isBest = idx == nil or len > idx.len
	Data.put(player, { n = (idx and idx.n or 0) + 1, best = math.max(idx and idx.best or 0, tier), len = math.max(idx and idx.len or 0, len) }, "index", sp.id)
	local st = p.stats
	st.captures += 1
	st.longest = math.max(st.longest, math.floor(shot.dist))
	st.biggest = math.max(st.biggest, len)
	st.bestStreak = math.max(st.bestStreak, session.streak)
	Data.put(player, st, "stats")
	ChallengeService.record(player, { distance = shot.dist, headshot = shot.head, moving = shot.speed >= 6, airborne = shot.air, streak = session.streak, skill = result.skill, tier = tier }, PlotService.income(p))
	return { species = sp.id, tier = tier, len = len, vigor = c.vigor, bounty = bounty, uid = uid, isNew = isNew, isBest = isBest and not isNew, full = full, streak = session.streak, lines = result.lines, skill = result.skill, energy = result.energy }
end

function Service.fire(player: Player, origin: Vector3, dir: Vector3, t: number, seq: number)
	local p = Data.get(player)
	if not p then return end
	local now = workspace:GetServerTimeNow()
	local weapon = Weapons.ById[p.equipped]
	local level = p.weapons[p.equipped]
	if not weapon or not level then return end
	local session = sessions[player]
	if not session then
		session = { last = 0, reload = 0, tried = true, streak = 0, streakAt = 0 }
		sessions[player] = session
	end
	-- claims, checked one at a time
	if now - session.last < session.reload * Config.CooldownSlack then return end
	if t < now - Config.ShotRewind or t > now + Config.ShotLead then t = math.clamp(t, now - Config.ShotRewind, now) end
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not root or not hum or hum.Health <= 0 then return end
	if (origin - (root.Position + Vector3.new(0, 1.8, 0))).Magnitude > Config.OriginSlack then return end
	session.last, session.reload, session.tried = now, Weapons.reload(weapon, level), false
	p.stats.shots += 1

	local range = Weapons.range(weapon, level)
	local best: CreatureService.Creature?, bestDist, bestHead, bestSpeed, bestAir = nil, range, false, 0, false
	for _, c in CreatureService.all() do
		local cf, speed, air = CreatureService.sample(c, t)
		local to = cf.Position - origin
		local along = to:Dot(dir)
		-- cheap reject before the box test
		if along > -40 and along < range + 80 and (to - dir * along).Magnitude < c.sp.length + 8 then
			local d, head = Motion.hitTest(c.sp, cf, origin, dir)
			if d and d < bestDist then best, bestDist, bestHead, bestSpeed, bestAir = c, d, head, speed, air end
		end
	end
	local wall = terrainRay(origin, dir * range)
	if best and wall and wall.Distance < bestDist - 5 then best = nil end

	local endPos = origin + dir * (if best then bestDist elseif wall then wall.Distance else range)
	local payload: any = { seq = seq, hit = false, pos = endPos, dist = (endPos - origin).Magnitude }
	if best then
		if not p.biomes[best.biome.id] then
			payload.locked = best.biome.id
			session.streak = 0
			CreatureService.scare(endPos, 6)
		else
			local cf = CreatureService.sample(best, t)
			CreatureService.remove(best.id, player)
			payload.hit = true
			payload.id = best.id
			payload.cf = cf
			payload.head = bestHead
			payload.cap = capture(player, p, best, { dist = bestDist, head = bestHead, speed = bestSpeed, air = bestAir }, session, now)
		end
	else
		payload.lost = session.streak > 1 and session.streak or nil
		session.streak = 0
		CreatureService.scare(endPos, 26)
	end
	Net.get("ShotResult"):FireClient(player, payload)
	local fx = { id = best and payload.hit and best.id or nil, who = player.UserId, weapon = weapon.id, from = origin, to = endPos, hit = payload.hit, species = payload.cap and payload.cap.species, tier = payload.cap and payload.cap.tier }
	for _, other in Players:GetPlayers() do
		if other ~= player then Net.get("ShotFx"):FireClient(other, fx) end
	end
end

function Service.start()
	local is = Guard.is
	Guard.on("Fire", 3, 3, { is.vector, is.unit, is.time, is.number }, Service.fire)
	-- one attempt per shot; the timing window is judged by the server's own clock
	Guard.on("Reload", 4, 4, {}, function(player)
		local s = sessions[player]
		if not s or s.tried then return end
		s.tried = true
		local u = (workspace:GetServerTimeNow() - s.last) / s.reload
		local slack = 0.05 / s.reload
		if u > Weapons.PerfectFrom - slack and u < Weapons.PerfectTo + slack then s.reload *= Weapons.PerfectScale end
	end)
	Guard.on("Aim", 8, 8, { is.boolean }, function(player, aiming) player:SetAttribute("Aiming", aiming) end)
	Players.PlayerRemoving:Connect(function(player) sessions[player] = nil end)
end
return Service
