--!strict
-- Renders the server's creature segments: pooled models, spring poses, distance-based update rate.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Assets = ReplicatedStorage:WaitForChild("Assets")
local Creatures = require(Shared.Creatures)
local Motion = require(Shared.Motion)
local World = require(Shared.World)
local Net = require(Shared.Net)
local Skill = require(Shared.Skill)
local Util = require(Shared.Util)
local Config = require(Shared.Config)
local Poses = require(script.Parent.Poses)
local State = require(script.Parent.State)
local Vfx = require(script.Parent.Vfx)
local Audio = require(script.Parent.Audio)

export type View = { id: number, sp: Creatures.Species, vigor: number, seg: Motion.Segment, prev: Motion.Segment?, rig: any, cf: CFrame, yaw: number, acc: number, walked: number, startle: number, born: number, sparkle: number }
local CreatureView = {}
local views: { [number]: View } = {}
local pool: { [string]: { any } } = {}
local folder: Folder
local FAR = CFrame.new(0, 9000, 0)
-- Captured on the server, but the projectile is still on its way: the animal keeps living, on a
-- private clock the flight camera can slow down, until someone claims its model.
local gone: { [number]: { v: View, clock: number, rate: number, till: number } } = {}

function CreatureView.takeRig(id: string): any
	local list = pool[id]
	local rig = list and table.remove(list)
	if rig then return rig end
	local model = (Assets:WaitForChild("Creatures"):WaitForChild(id) :: Model):Clone()
	model.Parent = folder
	return Poses.new(model)
end
function CreatureView.giveRig(id: string, rig: any)
	Poses.setScale(rig, 1)
	rig.root.CFrame = FAR
	local list = pool[id] or {}
	table.insert(list, rig)
	pool[id] = list
end

local function add(raw: any)
	local id, spId, vigor, seg = raw[1], raw[2], raw[3], raw[4]
	local sp = Creatures.ById[spId]
	if not sp or views[id] then return end
	local cf = Motion.sample(sp, seg, workspace:GetServerTimeNow())
	local _, yaw = cf:ToOrientation()
	views[id] = { id = id, sp = sp, vigor = vigor, seg = seg, prev = nil, rig = CreatureView.takeRig(spId), cf = cf, yaw = yaw, acc = 0, walked = 0, startle = 0, born = os.clock(), sparkle = 0 }
end

local function drop(id: number, keep: boolean)
	local v = views[id]
	if not v then return end
	views[id] = nil
	if keep then gone[id] = { v = v, clock = workspace:GetServerTimeNow(), rate = 1, till = os.clock() + 1.2 } else CreatureView.giveRig(v.sp.id, v.rig) end
end

-- Keep a captured animal around for `time` seconds with its clock running at `rate`.
function CreatureView.hold(id: number, rate: number, time: number): View?
	if views[id] then drop(id, true) end
	local g = gone[id]
	if not g then return nil end
	g.rate, g.till = rate, os.clock() + time
	return g.v
end
-- Take over the exact model the player was aiming at.
function CreatureView.claim(id: number): View?
	local g = gone[id]
	if g then gone[id] = nil; return g.v end
	local v = views[id]
	views[id] = nil
	return v
end

function CreatureView.pick(origin: Vector3, dir: Vector3, range: number): (View?, number)
	local best: View? = nil
	local bestD = range
	for _, v in views do
		local to = v.cf.Position - origin
		local along = to:Dot(dir)
		if along > 0 and along < range + 60 and (to - dir * along).Magnitude < v.sp.length + 6 then
			local d = Motion.hitTest(v.sp, v.cf, origin, dir)
			if d and d < bestD then best, bestD = v, d end
		end
	end
	return best, bestD
end

-- While a giant is on stage, everyone standing between it and the camera (or inside it) steps out.
local stage: { pos: Vector3, eye: Vector3, r: number }? = nil
function CreatureView.clearStage(pos: Vector3?, eye: Vector3?, r: number?)
	stage = if pos and eye and r then { pos = pos, eye = eye, r = r } else nil
end
local function inTheWay(p: Vector3): boolean
	local s = stage
	if not s then return false end
	local line = s.eye - s.pos
	local u = math.clamp((p - s.pos):Dot(line) / math.max(1, line:Dot(line)), 0, 1)
	return (s.pos + line * u - p).Magnitude < s.r * (1 - 0.5 * u)
end

function CreatureView.all(): { [number]: View } return views end

local lookKinds = { look = true, hover = true, eat = true }
local function update(v: View, dt: number, now: number, clock: number, camPos: Vector3)
	local seg = if now < v.seg.t and v.prev then v.prev else v.seg
	local cf, speed, air = Motion.sample(v.sp, seg, now)
	-- turn smoothly even though segments change direction instantly
	local rx, ry, rz = cf:ToOrientation()
	local diff = (ry - v.yaw + math.pi) % (2 * math.pi) - math.pi
	v.yaw += diff * (1 - math.exp(-dt * (if v.startle > 0 then 14 else 6)))
	local old = v.cf
	v.cf = CFrame.new(cf.Position) * CFrame.fromOrientation(rx, v.yaw, rz)
	v.rig.root.CFrame = if inTheWay(v.cf.Position) then v.cf + Vector3.new(0, -5000, 0) else v.cf
	v.walked += speed * dt
	v.startle = math.max(0, v.startle - dt)
	local look = 0
	if lookKinds[seg.k] then
		-- idle animals glance at the hunters' decks
		local rel = v.cf:PointToObjectSpace(camPos)
		look = math.clamp(math.deg(math.atan2(-rel.X, -rel.Z)), -58, 58) * (if math.sin(clock * 0.5 + v.id) > -0.2 then 1 else 0)
	end
	local u = math.clamp((now - seg.t) / seg.d, 0, 1)
	local phase = if seg.k == "hop" then (seg.b - seg.a).Magnitude * u / (v.sp.hopLength or 9) else v.walked / v.sp.gait
	Poses.update(v.rig, dt, v.sp.rig, { kind = seg.k, t = clock + v.id * 1.7, w = phase, air = air, vy = (cf.Y - old.Y) / math.max(dt, 1e-3), look = look, u = u })
	-- energetic individuals shed sparkles you can spot from the deck
	if v.vigor > 1 then
		v.sparkle -= dt
		if v.sparkle <= 0 then
			v.sparkle = if v.vigor == 3 then 0.12 else 0.4
			local c = if v.vigor == 3 then Color3.fromRGB(255, 220, 90) else Color3.fromRGB(160, 235, 255)
			Vfx.burst(v.cf.Position + Vector3.new(0, v.sp.hit[1].Y, 0), { n = 1, colors = { c, Color3.new(1, 1, 1) }, speed = 3, size = 0.5 + v.sp.length * 0.02, life = 0.9, grav = -7, radius = v.sp.length * 0.4, neon = true })
		end
	end
	-- wakes, landings and hoof dust
	if v.sp.medium == "water" and seg.k == "breach" and (old.Y > -2) ~= (cf.Y > -2) then
		CreatureView.splash(Vector3.new(cf.X, World.Biomes[2].swimY or 0, cf.Z), v.sp.length * 0.25)
	end
end

function CreatureView.splash(pos: Vector3, r: number)
	Vfx.burst(pos, { n = 16, colors = { Color3.new(1, 1, 1), Color3.fromRGB(150, 230, 255), Color3.fromRGB(70, 190, 245) }, speed = 12 + r * 3.4, size = 0.6 + r * 0.16, life = 1, dir = Vector3.yAxis, spread = 0.6, grav = 46, drag = 0.4, radius = r * 0.5 })
	Vfx.ring(CFrame.new(pos + Vector3.new(0, 0.5, 0)) * CFrame.Angles(math.pi / 2, 0, 0), r * 0.4, r * 2.4, 1, Color3.new(1, 1, 1), r * 0.24)
end

-- Captured light flies home along an arc and bursts where it lands.
function CreatureView.energy(from: Vector3, home: Vector3, color: Color3, size: number, done: (() -> ())?)
	local orb, glow = Vfx.takePart(), Vfx.takePart()
	orb.Material, glow.Material = Enum.Material.Neon, Enum.Material.Neon
	orb.Color, glow.Color = Color3.new(1, 1, 1), color
	glow.Transparency = 0.45
	local d = (home - from).Magnitude
	local mid = from:Lerp(home, 0.4) + Vector3.new(0, 14 + d * 0.16, 0)
	local acc = 0
	Vfx.over(math.clamp(0.35 + d / 900, 0.45, 1.1), function(u)
		local e = u * u * (2 - u)
		local p = from:Lerp(mid, e):Lerp(mid:Lerp(home, e), e)
		local s = size * (1 - 0.6 * u)
		orb.Size, glow.Size = Vector3.one * s, Vector3.one * s * 1.8
		orb.CFrame, glow.CFrame = CFrame.new(p) * CFrame.Angles(u * 14, u * 9, 0), CFrame.new(p) * CFrame.Angles(u * -8, u * 11, 1)
		acc += 1
		if acc % 2 == 0 then Vfx.burst(p, { n = 1, colors = { color, Color3.new(1, 1, 1) }, speed = 3, size = s * 0.6, life = 0.5, neon = true }) end
	end, function()
		Vfx.givePart(orb); Vfx.givePart(glow)
		Vfx.ring(CFrame.new(home) * CFrame.Angles(math.pi / 2, 0, 0), 0.5, 5, 0.4, color, 0.7)
		if done then done() end
	end)
end

-- Quick capture: bubble, one elastic growth spurt to its real size, then off to the sanctuary.
function CreatureView.pop(v: View, tier: number, home: Vector3, done: (() -> ())?)
	local rig, sp = v.rig, v.sp
	local cf = CFrame.new(v.cf.Position) * CFrame.fromOrientation(0, v.yaw, 0)
	local goal = Skill.visualLength(sp.length, tier, Config.MaxVisualLength) / sp.length
	local colors = Skill.Tiers[tier].colors
	local mid = Vector3.new(0, sp.hit[1].Y, 0)
	local shell = Vfx.takePart()
	shell.Shape = Enum.PartType.Ball
	shell.Material = Enum.Material.Neon
	shell.Color = colors[1]
	shell.Transparency = 0.72
	Audio.play("bubble")
	local t, grown = 0, false
	Vfx.each(function(dt)
		t += dt
		local kind = "captured"
		local scale = 1 - 0.12 * math.sin(math.min(1, t / 0.28) * math.pi)
		if t < 0.28 then
			shell.Size = Vector3.one * sp.length * (0.5 + 0.8 * Util.outBack(math.min(1, t / 0.2)))
			shell.CFrame = CFrame.new(cf.Position + mid)
		else
			if not grown then
				grown = true
				Vfx.givePart(shell)
				Vfx.dustRing(cf.Position, sp.length * goal * 0.45, colors[#colors])
				Audio.play("grow", 1.25 - tier * 0.05, 0.7)
			end
			kind = "celebrate"
			scale = 1 + (goal - 1) * Util.outElastic(math.clamp((t - 0.28) / 0.55, 0, 1))
		end
		local out = math.clamp((t - 1.05) / 0.25, 0, 1)
		if out > 0 then scale *= 1 - 0.94 * Util.inCubic(out) end
		Poses.setScale(rig, math.max(0.05, scale))
		rig.root.CFrame = cf * CFrame.new(mid * (1 - math.min(1, scale)))
		Poses.update(rig, dt, sp.rig, { kind = kind, t = t, w = t * 2, air = false, vy = 0, look = 0, u = math.clamp((t - 0.28) / 0.8, 0, 1) })
		if out < 1 then return false end
		CreatureView.giveRig(sp.id, rig)
		Vfx.burst(cf.Position + mid, { n = 18, colors = colors, speed = 18, size = 0.8, life = 0.6, neon = true })
		CreatureView.energy(cf.Position + mid, home, colors[1], 1.6 + tier * 0.3, done)
		return true
	end)
end

function CreatureView.start()
	folder = Instance.new("Folder")
	folder.Name = "CreatureModels"
	folder.Parent = workspace
	Net.get("Creatures").OnClientEvent:Connect(function(msg)
		if msg.reset then for id in views do drop(id, false) end end
		for _, raw in msg.add do add(raw) end
		for _, s in msg.seg do
			local v = views[s[1]]
			if v then
				v.prev = v.seg
				v.seg = s[2]
				if s[3] then v.startle = 1 end
			end
		end
		for _, d in msg.del do drop(d[1], true) end
	end)
	RunService.RenderStepped:Connect(function(dt)
		local cam = workspace.CurrentCamera
		local camPos, look = cam.CFrame.Position, cam.CFrame.LookVector
		local now, clock = workspace:GetServerTimeNow(), os.clock()
		local zoom = 70 / math.max(1, cam.FieldOfView)
		local q = ({ 0.6, 1, 1.6 })[State.setting("quality")]
		for _, v in views do
			-- effective distance: how big the animal is on screen decides how often it is posed
			local to = v.cf.Position - camPos
			local eff = to.Magnitude / zoom / (0.5 + v.sp.length / 16) / q
			local behind = to:Dot(look) < -v.sp.length
			local rate = if behind then 0.5 elseif eff < 130 then 0 elseif eff < 300 then 1 / 30 elseif eff < 600 then 1 / 15 else 1 / 8
			v.acc += dt
			if v.acc >= rate then
				update(v, v.acc, now, clock, camPos)
				v.acc = 0
			end
		end
		for id, g in gone do
			g.clock += dt * g.rate
			update(g.v, dt * math.max(0.15, g.rate), g.clock, clock, camPos)
			if clock > g.till then
				gone[id] = nil
				CreatureView.giveRig(g.v.sp.id, g.v.rig)
			end
		end
	end)
end
return CreatureView
