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
local Poses = require(script.Parent.Poses)
local State = require(script.Parent.State)
local Vfx = require(script.Parent.Vfx)

export type View = { id: number, sp: Creatures.Species, vigor: number, seg: Motion.Segment, prev: Motion.Segment?, rig: any, cf: CFrame, yaw: number, acc: number, walked: number, startle: number, born: number, sparkle: number }
local CreatureView = {}
local views: { [number]: View } = {}
local pool: { [string]: { any } } = {}
local folder: Folder
local FAR = CFrame.new(0, 9000, 0)
local gone: { [number]: { rig: any, sp: Creatures.Species, cf: CFrame, at: number } } = {} -- just captured, waiting for the cinematic to claim them

function CreatureView.takeRig(id: string): any
	local list = pool[id]
	local rig = list and table.remove(list)
	if rig then return rig end
	local model = Assets.Creatures:WaitForChild(id):Clone()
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
	if keep then gone[id] = { rig = v.rig, sp = v.sp, cf = v.cf, at = os.clock() } else CreatureView.giveRig(v.sp.id, v.rig) end
end

-- The cinematic takes over the exact model the player was aiming at.
function CreatureView.claim(id: number): (any, CFrame?)
	local g = gone[id]
	if g then gone[id] = nil; return g.rig, g.cf end
	local v = views[id]
	if v then views[id] = nil; return v.rig, v.cf end
	return nil, nil
end

function CreatureView.pick(origin: Vector3, dir: Vector3, range: number): (View?, number)
	local best, bestD: (View?, number) = nil, range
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
	v.rig.root.CFrame = v.cf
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
	if v.sp.medium == "water" and seg.k == "breach" and old.Y > -2 ~= (cf.Y > -2) then
		CreatureView.splash(Vector3.new(cf.X, World.Biomes[2].swimY or 0, cf.Z), v.sp.length * 0.25)
	end
end

function CreatureView.splash(pos: Vector3, r: number)
	Vfx.burst(pos, { n = 16, colors = { Color3.new(1, 1, 1), Color3.fromRGB(150, 230, 255), Color3.fromRGB(70, 190, 245) }, speed = 12 + r * 3.4, size = 0.6 + r * 0.16, life = 1, dir = Vector3.yAxis, spread = 0.6, grav = 46, drag = 0.4, radius = r * 0.5 })
	Vfx.ring(CFrame.new(pos + Vector3.new(0, 0.5, 0)) * CFrame.Angles(math.pi / 2, 0, 0), r * 0.4, r * 2.4, 1, Color3.new(1, 1, 1), r * 0.24)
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
			if clock - g.at > 2 then
				gone[id] = nil
				CreatureView.giveRig(g.sp.id, g.rig)
			end
		end
	end)
end
return CreatureView
