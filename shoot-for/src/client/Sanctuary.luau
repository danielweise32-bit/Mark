--!strict
-- Captured creatures living on everyone's lawns, toy-sized. Purely local: the server only says
-- which creatures are placed; where they wander is each client's own little theatre.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared.Net)
local World = require(Shared.World)
local Creatures = require(Shared.Creatures)
local Poses = require(script.Parent.Poses)
local State = require(script.Parent.State)
local CreatureView = require(script.Parent.CreatureView)
local Vfx = require(script.Parent.Vfx)
local Sanctuary = {}

type Pet = { uid: string, sp: Creatures.Species, tier: number, plot: number, rig: any, scale: number, grow: number, pos: Vector3, goal: Vector3, yaw: number, kind: string, till: number, from: number, walked: number, acc: number, height: number, speed: number, mine: boolean, coin: number }
local pets: { [string]: Pet } = {}
local rng = Random.new()
local HX, Z0, Z1 = 12.5, 21, 67

local function spot(plot: number, r: number): Vector3
	local x = World.plotX(plot)
	return Vector3.new(x + rng:NextNumber(-HX, HX) * (1 - r * 0.03), 0, rng:NextNumber(Z0 + r * 0.4, Z1 - r * 0.4))
end
-- Best of a few random spots: the one furthest from where the neighbours are and are heading.
local function roomy(plot: number, r: number, me: Pet?): Vector3
	local best, score = spot(plot, r), -1
	for i = 1, 8 do
		local at = if i == 1 then best else spot(plot, r)
		local gap = math.huge
		for _, o in pets do
			if o.plot == plot and o ~= me then
				local reach = (r + o.sp.length * o.scale) * 0.5
				gap = math.min(gap, (o.pos - at).Magnitude - reach, (o.goal - at).Magnitude - reach)
			end
		end
		if gap > score then best, score = at, gap end
	end
	return best
end
local function toy(sp: Creatures.Species, tier: number): number
	-- 5 to 13 studs long; rarer and larger captures stand visibly taller than their neighbours
	return math.clamp(4.6 + math.sqrt(sp.length) * 0.42 + (tier - 1) * 0.75, 5, 13.5) / sp.length
end

local function choose(p: Pet, now: number)
	p.from = now
	if p.sp.medium ~= "ground" or rng:NextNumber() < 0.56 then
		p.goal = roomy(p.plot, p.sp.length * p.scale, p)
		p.speed = if p.sp.medium == "ground" then rng:NextNumber(3.4, 5.5) else rng:NextNumber(4, 7)
		p.kind = if p.sp.medium == "air" then (if rng:NextNumber() < 0.5 then "glide" else "fly") elseif p.sp.medium == "water" then "swim" elseif p.sp.rig == "hopper" then "hop" elseif p.sp.rig == "crab" then "scuttle" else "walk"
		p.till = now + (p.goal - p.pos).Magnitude / p.speed
	else
		p.kind = if rng:NextNumber() < 0.5 then "eat" elseif rng:NextNumber() < 0.75 then "look" else "celebrate"
		p.till = now + rng:NextNumber(1.6, 4)
	end
end

local function step(p: Pet, dt: number, now: number)
	if now >= p.till then choose(p, now) end
	local y, air, vy = 0, false, 0
	local d = p.goal - p.pos
	local moving = p.kind == "hop" or p.kind == "walk" or p.kind == "scuttle" or p.kind == "swim" or p.kind == "fly" or p.kind == "glide"
	if moving and d.Magnitude > 0.2 then
		local want = math.atan2(-d.X, -d.Z) + (if p.kind == "scuttle" then math.rad(80) else 0)
		local diff = (want - p.yaw + math.pi) % (2 * math.pi) - math.pi
		p.yaw += diff * (1 - math.exp(-dt * 3.2))
		-- flyers and swimmers follow their nose, which draws gentle curves
		local dir = if p.sp.medium == "ground" then d.Unit else Vector3.new(-math.sin(p.yaw), 0, -math.cos(p.yaw)):Lerp(d.Unit, 0.35).Unit
		p.pos += dir * math.min(d.Magnitude, p.speed * dt)
		p.walked += p.speed * dt
		if p.kind == "hop" then
			local u = (p.walked / 3) % 1
			y = math.sin(math.pi * u) * 1.5
			air = y > 0.5
			vy = math.cos(math.pi * u) * 9
		end
	end
	-- shoulder past each other instead of walking through
	for _, o in pets do
		if o ~= p and o.plot == p.plot and (o.sp.medium == "air") == (p.sp.medium == "air") then
			local away = p.pos - o.pos
			local reach = (p.sp.length * p.scale + o.sp.length * o.scale) * 0.48
			local m = away.Magnitude
			if m < reach and m > 0.01 then p.pos += away / m * math.min(reach - m, dt * 6) end
		end
	end
	local mid, room = World.plotX(p.plot), p.sp.length * p.scale * 0.4
	p.pos = Vector3.new(math.clamp(p.pos.X, mid - HX, mid + HX), 0, math.clamp(p.pos.Z, Z0 + room, Z1 - room))
	if p.sp.medium ~= "ground" then y = p.height + math.sin(now * 0.9 + p.coin) * 1.1 end
	p.grow = math.min(1, p.grow + dt * 1.6)
	local s = p.scale * (if p.grow < 1 then 1 - (1 - p.grow) ^ 3 + math.sin(p.grow * math.pi) * 0.25 else 1)
	Poses.setScale(p.rig, math.max(0.02, s))
	p.rig.root.CFrame = CFrame.new(p.pos.X, World.PLATEAU_Y + 0.4 + y, p.pos.Z) * CFrame.Angles(0, p.yaw, 0)
	Poses.update(p.rig, dt, p.sp.rig, { kind = p.kind, t = now + p.coin, w = if p.kind == "hop" then p.walked / 3 else p.walked / math.max(1.5, p.sp.gait * p.scale), air = air, vy = vy, look = math.sin(now * 0.8 + p.coin) * 30, u = math.clamp((now - p.from) / math.max(0.1, p.till - p.from), 0, 1) })
end

local function apply(msg: { any })
	for _, plot in msg do
		local keep: { [string]: boolean } = {}
		for _, raw in plot.list do
			local id = plot.plot .. "/" .. raw[1] .. "/" .. plot.owner
			keep[id] = true
			local sp = Creatures.ById[raw[2]]
			if sp and not pets[id] then
				local scale = toy(sp, raw[3])
				local at = roomy(plot.plot, sp.length * scale)
				pets[id] = { uid = id, sp = sp, tier = raw[3], plot = plot.plot, rig = CreatureView.takeRig(sp.id), scale = scale, grow = 0, pos = at, goal = at, yaw = rng:NextNumber(0, 6), kind = "look", till = 0, from = 0, walked = 0, acc = rng:NextNumber(0, 0.1), height = rng:NextNumber(6, 12), speed = 4, mine = plot.owner == Players.LocalPlayer.UserId, coin = rng:NextNumber(0, 6) }
			end
		end
		for id, p in pets do
			if p.plot == plot.plot and not keep[id] and id:match("/(%-?%d+)$") == tostring(plot.owner) or (p.plot == plot.plot and plot.owner == 0) then
				pets[id] = nil
				CreatureView.giveRig(p.sp.id, p.rig)
			end
		end
	end
end

function Sanctuary.start()
	Net.get("Sanctuary").OnClientEvent:Connect(apply)
	local coinAt = 0
	RunService.RenderStepped:Connect(function(dt)
		local cam = workspace.CurrentCamera
		local eye, look = cam.CFrame.Position, cam.CFrame.LookVector
		local now = os.clock()
		local q = ({ 0.6, 1, 1.5 })[State.setting("quality")]
		for _, p in pets do
			p.acc += dt
			local to = Vector3.new(p.pos.X, World.PLATEAU_Y + 3, p.pos.Z) - eye
			local d = to.Magnitude / q
			local rate = if to:Dot(look) < -12 then 1 elseif d < 60 then 0 elseif d < 130 then 1 / 24 elseif d < 260 then 1 / 10 else 1
			if p.acc >= rate then
				step(p, math.min(p.acc, 0.2), now)
				p.acc = 0
			end
		end
		-- every so often one of your creatures pops a coin
		if now > coinAt then
			coinAt = now + 0.8
			for _, p in pets do
				if p.mine and rng:NextNumber() < 0.3 and (p.pos - eye).Magnitude < 160 then
					Vfx.burst(p.rig.root.Position + Vector3.new(0, 3 + p.sp.hit[1].Y * p.scale, 0), { n = 2, colors = { Color3.fromRGB(255, 212, 70), Color3.fromRGB(255, 176, 40) }, speed = 9, size = 0.6, life = 0.9, dir = Vector3.yAxis, spread = 0.4, grav = 26, floor = World.PLATEAU_Y + 0.7 })
				end
			end
		end
	end)
end
function Sanctuary.count(): number
	local n = 0
	for _ in pets do n += 1 end
	return n
end
return Sanctuary
