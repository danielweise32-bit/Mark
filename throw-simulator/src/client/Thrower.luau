-- Throwing. Stand on the platform with food in your hand: the meter runs until you stop it.
-- The food then flies through the real map as a body with gravity, drag and bounces. You steer
-- it, the camera goes along, and afterwards everything is back behind your avatar.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("ThrowGame")
local Bus = require(shared:WaitForChild("Bus"))
local Config = require(shared:WaitForChild("Config"))
local Data = require(shared:WaitForChild("Data"))
local Rules = require(shared:WaitForChild("Rules"))
local Layout = require(shared:WaitForChild("Layout"))
local Flight = require(shared:WaitForChild("Flight"))
local Foods = require(shared:WaitForChild("Foods"))
local Beasts = require(shared:WaitForChild("Beasts"))
local Puppet = require(shared:WaitForChild("Puppet"))
local Stage = require(shared:WaitForChild("Stage"))
local Kit = require(shared:WaitForChild("Kit"))
local Trail = require(shared:WaitForChild("Trail"))
local Sounds = require(shared:WaitForChild("Sounds"))
local Scene = require(script.Parent:WaitForChild("Scene"))
local Bodies = require(script.Parent:WaitForChild("Bodies"))
local Sparks = require(script.Parent:WaitForChild("Sparks"))
local hex = Color3.fromHex
local V = Vector3.new
local ME = Players.LocalPlayer
local NEON = Enum.Material.Neon
local L, R, FY = Config.LEFT_X, Config.RIGHT_X, Config.FLOOR_Y

local Thrower: any = { phase = 0 }
Thrower.SWEEP = 1.55 -- seconds for the marker to go up and down once
Thrower.FOV = 70 -- everywhere but on the platform
local FAR = 460 -- things to fly through appear this far ahead
local SLICE = 1 / 60

local function body(): any
	local rec = Bodies.all[ME]
	return if rec and rec.root and rec.root.Parent then rec else nil
end

---------------------------------------------------------------- things in the air
local MAKE: any = {}
function MAKE.ring(S: any)
	local cols = { hex("FF4E9A"), hex("FF9A3C"), hex("FFE45C"), hex("5CF07A"), hex("4CC8FF"), hex("B47CFF") }
	for i = 0, 11 do
		local a = i / 12 * math.pi * 2
		S:block(CFrame.Angles(0, 0, a) * CFrame.new(7, 0, 0), V(1.5, 3.9, 1.6), cols[i % 6 + 1], NEON)
		S:block(CFrame.Angles(0, 0, a) * CFrame.new(8.1, 0, 0), V(0.8, 4.5, 2.2), Kit.side(hex("FFFFFF")))
	end
end
function MAKE.spring(S: any)
	local g = hex("7CFF4A")
	for i = 0, 1 do
		for q = -1, 1, 2 do
			S:block(CFrame.new(q * 2.1, i * 3.4 - 2, 0) * CFrame.Angles(0, 0, -q * 0.8), V(6.4, 1.7, 1.6), g, NEON)
			S:block(CFrame.new(q * 2.1, i * 3.4 - 2, -0.5) * CFrame.Angles(0, 0, -q * 0.8), V(7.2, 2.6, 1), Kit.side(hex("1C7A1E")))
		end
	end
end
function MAKE.coin(S: any)
	S:disc(CFrame.Angles(0, math.pi / 2, 0), 1, 5.4, Kit.side(hex("F0A428")))
	S:disc(CFrame.Angles(0, math.pi / 2, 0), 1.2, 4.4, Kit.side(hex("FFD83A")))
	S:block(V(0, 0, 0), V(0.9, 2.6, 1.5), Kit.side(hex("FFF0A0")))
end
function MAKE.clover(S: any)
	for i = 0, 3 do
		local a = i * math.pi / 2 + math.pi / 4
		local x, y = math.cos(a) * 1.7, math.sin(a) * 1.7
		S:block(CFrame.new(x, y, 0) * CFrame.Angles(0, 0, a), V(2.6, 2.9, 1), Kit.side(hex("3CD012")))
		S:block(CFrame.new(x * 1.25, y * 1.25, 0) * CFrame.Angles(0, 0, a), V(1.3, 1.5, 1.3), Kit.side(hex("8CF04A")))
	end
	S:block(CFrame.new(0.4, -3.4, 0) * CFrame.Angles(0, 0, 0.3), V(0.7, 3, 0.8), Kit.side(hex("179608")))
end
local COLORS = {
	ring = { hex("FF4E9A"), hex("FFE45C"), hex("4CC8FF"), hex("FFFFFF") },
	spring = { hex("7CFF4A"), hex("D8FFB0") },
	coin = { hex("FFD83A"), hex("FFF0A0") },
	clover = { hex("3CD012"), hex("B8F05A") },
}
-- Where the flight goes from here if nobody steers: height for every stretch ahead.
local function foresee(b: any, q: any): any
	local g = table.clone(b)
	local path = {}
	local none = { x = 0, y = 0 }
	for i = 1, 1700 do
		Flight.step(g, SLICE, q, none, Flight.flat)
		if i % 3 == 0 then
			table.insert(path, g.p)
		end
		if g.rest then
			break
		end
	end
	return path
end
local function hang(F: any)
	local path = foresee(F.body, F.q)
	local i = 1
	for _, t in F.things do
		while path[i] and path[i].Z > t.z do
			i += 1
		end
		local y = if path[i] then path[i].Y else FY + 12
		t.want = math.clamp(y + t.high, FY + 7.5, 170)
		t.y = t.y or t.want
	end
end

---------------------------------------------------------------- camera
local cam = { on = false }
local function take()
	local c = Workspace.CurrentCamera
	if not cam.on then
		cam.on = true
		cam.from, cam.t = c.CFrame, 0
		c.CameraType = Enum.CameraType.Scriptable
	end
end
-- Back behind the avatar; Roblox's own camera carries on from there.
local function home()
	if not cam.on then
		return
	end
	cam.on = false
	local c = Workspace.CurrentCamera
	local rec = body()
	c.FieldOfView = Thrower.FOV
	if rec then
		local look = rec.root.CFrame.LookVector
		c.CFrame = CFrame.new(rec.root.Position + V(0, 1.5, 0)) * CFrame.Angles(0, math.atan2(-look.X, -look.Z), 0) * CFrame.Angles(-0.12, 0, 0) * CFrame.new(0, 0, 12.5)
	end
	c.CameraType = Enum.CameraType.Custom
	Scene.world:update(c.CFrame.Z, true)
	Bus.fire("cut")
end
local function place(cf: CFrame, fov: number, dt: number)
	local c = Workspace.CurrentCamera
	cam.t += dt
	local u = math.clamp(cam.t / 0.45, 0, 1)
	u = u * u * (3 - 2 * u)
	c.CFrame = if u < 1 then cam.from:Lerp(cf, u) else cf
	c.FieldOfView += (fov - c.FieldOfView) * math.min(1, dt * 5)
end

---------------------------------------------------------------- the throw
local function finish(F: any)
	if Thrower.now == F then
		Thrower.now = nil
	end
	F.puppet:destroy()
	if F.trail then
		F.trail.model:Destroy()
	end
	if F.beast then
		F.beast:destroy()
	end
	for _, t in F.things do
		if t.puppet then
			t.puppet:destroy()
			t.puppet = nil
		end
	end
	if not F.detached then
		home()
		Bus.mode = "walk"
		Thrower.rested = os.clock() + 0.5 -- so a click meant for the result is not the next throw
	end
	Bus.fire("throwOver")
end

local function launch(got: any)
	local rec = body()
	local root = rec and rec.root
	local from = if root then root.Position + V(0, 3.2, -1.5) else Flight.FROM
	local F: any = {
		got = got, q = got.q, body = Flight.new(from, got.speed, got.yaw), acc = 0, spin = 0, taken = {}, clovers = 0, coins = 0, rings = 0,
		puppet = Foods.new(got.food, Scene.root), trail = Trail.new(Scene.root), clock = 0, told = 0, look = 0, dist = 16,
		things = Flight.things(got.seed, got.speed, got.q.reach), at = 1, top = 0,
	}
	hang(F)
	F.cam = from + V(0, 7, 18)
	Thrower.now = F
	Bus.mode = "fly"
	Bus.flight = F
	take()
	Sounds.play("throw")
	Sparks.burst(from, 10, { hex("FFFFFF"), hex("FFE45C") }, 16, 0.8)
	Bus.fire("fly", F)
end

function Thrower.throw(value: number)
	if not Bus.aiming or Thrower.now or Bus.mode ~= "walk" then
		return
	end
	local rec = body()
	if not rec then
		return
	end
	value = math.clamp(math.floor(value + 0.5), 0, 20)
	Bus.meter = value
	Bus.mode = "throw"
	local l = Workspace.CurrentCamera.CFrame.LookVector
	local yaw = if l.Z > 0.2 then 0 else math.clamp(math.atan2(-l.X, -l.Z), -0.32, 0.32)
	rec.root.CFrame = CFrame.new(rec.root.Position) * CFrame.Angles(0, yaw, 0)
	Bodies.act(ME, "throw")
	Sounds.play(if value >= 19 then "count" else "click")
	Bus.fire("verdict", value)
	local began = os.clock()
	local got = Bus.ask("Throw", value, yaw, Bus.lucky)
	while os.clock() - began < Bodies.WINDUP do
		task.wait()
	end
	if got then
		launch(got)
	else
		Bus.mode = "walk"
		Bus.fire("throwOver")
	end
end

-- Leaves the food to itself and goes back to the avatar.
function Thrower.back()
	local F = Thrower.now
	if F and Bus.mode == "fly" then
		F.detached = true
		Bus.mode = "walk"
		home()
		Bus.fire("throwOver")
	elseif Bus.mode == "result" then
		Thrower.skip = true
	end
end
Bus.on("back", Thrower.back)

local function land(F: any)
	F.landed = 0
	local p = F.body.p
	F.spot = p
	Sounds.play("land")
	Sparks.burst(p, 26, { hex("FFFFFF"), hex("FFE45C"), hex(Data.WEIGHTS[6].color) }, 24, 1.2)
	task.spawn(function()
		local r = Bus.ask("Land", p.X, p.Z, F.taken)
		if not r then
			Bus.say("That throw did not reach the server", "bad")
			finish(F)
			return
		end
		F.result = r
		F.shown = 0
		if not F.detached then
			Bus.mode = "result"
			Thrower.skip = false
			local a = r.animal or r.won
			if a then
				local puppet = Beasts.new(a.id, Rules.coat(a.level), Scene.root)
				F.beast, F.beastId, F.beastSize = puppet, a.id, Bodies.size(puppet, 6.5)
				F.beastFrom = V(math.clamp(p.X + (if p.X > -2 then -26 else 26), L + 4, R - 4), p.Y - Flight.RADIUS, p.Z - 12)
			end
		end
		Sounds.play(if r.animal or r.won or r.record then "win" else "buy")
		Bus.fire("result", r, F.detached == true)
		if F.detached then
			finish(F)
		end
	end)
end

local function steering(): any
	local rec = body()
	local x, y = 0, 0
	if rec then
		local m = rec.hum.MoveDirection
		x, y = m.X, m.Z -- forward dives, back glides
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.Left) then
		x -= 1
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.Right) then
		x += 1
	end
	return { x = math.clamp(x, -1, 1), y = math.clamp(y, -1, 1) }
end

local function touched(F: any, a: Vector3, b: Vector3)
	-- the ones between the last slice and this one
	while F.things[F.at] and F.things[F.at].z >= b.Z do
		local t = F.things[F.at]
		local i = F.at
		F.at += 1
		local k = if a.Z - b.Z > 1e-6 then math.clamp((a.Z - t.z) / (a.Z - b.Z), 0, 1) else 1
		local p = a:Lerp(b, k)
		local r = Flight.THINGS[t.kind].r * math.min(2, math.sqrt(F.q.magnet)) + 1
		if V(p.X - t.x, p.Y - (t.y or p.Y), 0).Magnitude <= r and not F.detached then
			table.insert(F.taken, i)
			t.got = 0
			Flight.take(F.body, t.kind, F.q)
			if t.kind == "clover" then
				F.clovers += 1
			elseif t.kind == "coin" then
				F.coins += 1
			else
				F.rings += if t.kind == "ring" then 1 else 0
				F.stale = true
			end
			Sounds.play("count", if t.kind == "coin" then 1.1 + 0.05 * (F.coins % 8) else 0.8)
			Sparks.burst(p, 9, COLORS[t.kind], 18, 1, V(0, 0, F.body.v.Z * 0.8))
			Bus.fire("took", t.kind)
		end
	end
end

local function hits(p: Vector3, move: Vector3): (Vector3?, Vector3?, boolean?)
	local q = Scene.solid()
	local n = move.Magnitude
	if n > 1e-4 then
		local r = Workspace:Raycast(p, move * ((n + Flight.RADIUS) / n), q)
		if r then
			return r.Position, r.Normal, false
		end
	end
	-- the underside, for food that rolls or comes in flat
	if move.Y <= 0 then
		local r = Workspace:Raycast(p + move, V(0, -Flight.RADIUS, 0), q)
		if r then
			return r.Position, r.Normal, false
		end
	end
	return nil, nil, nil
end

local function fly(F: any, dt: number)
	F.clock += dt
	local b = F.body
	local steer = if F.detached then { x = 0, y = 0 } else steering()
	F.steer = steer
	F.acc = math.min(F.acc + dt, 0.12)
	while F.acc >= SLICE and not b.rest do
		F.acc -= SLICE
		local before = b.p
		local struck = Flight.step(b, SLICE, F.q, steer, hits)
		if struck and b.v.Magnitude > 18 then
			F.stale = true
			Sounds.play("land", 1.3)
			Sparks.burst(b.p, 7, { hex("FFFFFF"), hex("FFE9A0") }, 14, 0.8, b.v * 0.5)
		end
		-- never out of the valley
		if b.p.X < -72 or b.p.X > 68 then
			b.p = V(math.clamp(b.p.X, -72, 68), b.p.Y, b.p.Z)
			b.v = V(-b.v.X * 0.4, b.v.Y, b.v.Z)
		end
		if b.p.Z < Layout.BACK + 6 then
			b.p = V(b.p.X, b.p.Y, Layout.BACK + 6)
			b.v = V(b.v.X, b.v.Y, math.abs(b.v.Z) * 0.3)
		end
		touched(F, before, b.p)
	end
	F.top = math.max(F.top, b.p.Y - FY)
	F.look += dt
	if F.stale or F.look > 0.6 then
		F.stale, F.look = false, 0
		hang(F)
	end
	F.told += dt
	if F.told > 0.09 then
		F.told = 0
		Bus.tell("Fly", b.p.X, b.p.Y, b.p.Z)
	end
	if b.rest then
		land(F)
	end
end

-- Puts the food, its ribbon and the things ahead where they belong this frame.
local function show(F: any, dt: number)
	local b = F.body
	local p = b.p + b.v * F.acc
	local lean = 0
	if F.landed then
		p = F.spot
		-- it tips over the last bit of its turn and comes to stand a little askew
		local whole = math.ceil(F.spin / (2 * math.pi)) * 2 * math.pi
		F.spin += (whole - F.spin) * math.min(1, dt * 14)
		lean = math.min(1, F.landed / 0.25)
	else
		F.spin += dt * math.clamp(b.v.Magnitude * 0.12, 0, 11)
	end
	F.seen = p
	F.puppet:place(CFrame.new(p) * CFrame.Angles(0, 0.5 * lean, 0) * CFrame.Angles(-F.spin, 0, 0.22 * lean) * CFrame.new(0, -1.3, 0), 1.05)
	local speed = b.v.Magnitude
	if not F.landed and speed > 20 and not F.detached then
		local far = math.min(34, F.clock * speed, (F.cam - p).Magnitude * 0.92)
		F.trail:lay(p, p - b.v.Unit * math.max(1, far), V(0, 1, 0.25).Unit, 2.7, F.clock * 60)
	else
		F.trail:hide()
	end
	local parts, cfs = {}, {}
	for i = F.at - 6, #F.things do
		local t = F.things[i]
		if t then
			if t.z < p.Z - FAR then
				break
			end
			if t.y < t.want - 0.01 or t.y > t.want + 0.01 then
				if p.Z - t.z > 26 then
					t.y += (t.want - t.y) * math.min(1, dt * 4)
				end
			end
			if t.got then
				t.got += dt
			end
			if t.z > p.Z + 30 or F.landed or t.got and t.got > 0.2 then
				if t.puppet then
					t.puppet:destroy()
					t.puppet = nil
				end
			elseif not F.detached and not F.landed and not (t.got and t.got > 0.2) then
				if not t.puppet then
					t.puppet = Puppet.new("Thing", function(m)
						MAKE[t.kind](Stage.new(m, CFrame.new(), 1))
					end)
					t.puppet:show(Scene.root)
				end
				local turn = if t.kind == "ring" then CFrame.Angles(0, 0, F.clock * 1.4) elseif t.kind == "spring" then CFrame.new(0, math.sin(F.clock * 6) * 0.8, 0) else CFrame.Angles(0, F.clock * 3 + i, 0)
				t.puppet:place(CFrame.new(t.x, t.y, t.z) * turn, if t.got then 1 + t.got * 2 elseif t.kind == "clover" then 1.1 else 1, parts, cfs)
			end
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

local function follow(F: any, dt: number)
	local p, v = F.seen, F.body.v
	if F.landed then
		F.landed += dt
		local r = F.result
		local target = p
		local back, up = 21, 8
		if F.beast then
			-- the animal hops up to the food and the camera comes closer
			F.shown += dt
			local u = math.clamp(F.shown / 0.7, 0, 1)
			local to = p + V(if p.X > -2 then -4.4 else 4.4, -Flight.RADIUS, -3)
			local at = F.beastFrom:Lerp(to, u)
			local hop = if u < 1 then math.abs(math.sin(u * math.pi * 3)) * 3 else math.abs(math.sin(F.shown * 5)) * 0.7
			local eye = F.cam
			local face = math.atan2(-(eye.X - at.X), -(eye.Z - at.Z))
			F.beast:place(CFrame.new(at + V(0, hop, 0)) * CFrame.Angles(0, face + 0.3 * math.sin(F.shown * 1.6), 0), F.beastSize)
			target = p:Lerp(at + V(0, 3.2, 0), 0.85 * u)
			back, up = 15, 5
		elseif r then
			F.shown += dt
		end
		F.dist += (back - F.dist) * math.min(1, dt * 4)
		local want = V(math.clamp(target.X * 0.8 - 0.4, L + 5, R - 5), target.Y + up, target.Z + F.dist)
		if p.Y > Config.LIP_Y - 4 then
			want = V(target.X * 0.86, target.Y + up, target.Z + F.dist)
		end
		F.cam = F.cam:Lerp(want, math.min(1, dt * 5))
		F.aim = (F.aim or target):Lerp(target, math.min(1, dt * 7))
		place(CFrame.lookAt(F.cam, F.aim + V(0, 1, 0)), 62, dt)
		if r and (Thrower.skip or F.shown > (if F.beast then 3.6 elseif r.record or r.opens then 2.8 else 2)) then
			finish(F)
		end
		return
	end
	local speed = v.Magnitude
	F.dist += (20 + math.min(9, speed * 0.02) - F.dist) * math.min(1, dt * 3)
	local want = V(p.X - v.X * 0.06, p.Y + 6.4 - math.clamp(v.Y * 0.03, -3, 2), p.Z + F.dist)
	if want.Y < Config.LIP_Y + 1 and p.X > L and p.X < R then
		want = V(math.clamp(want.X, L + 3, R - 3), want.Y, want.Z)
	end
	want = V(want.X, math.max(want.Y, FY + 6), want.Z)
	-- sideways and up it trails a little; forward it keeps up at any speed
	local k = math.min(1, dt * 9)
	F.cam = V(F.cam.X + (want.X - F.cam.X) * k, F.cam.Y + (want.Y - F.cam.Y) * k, want.Z)
	F.aim = V(p.X + v.X * 0.12, p.Y + 1.5, p.Z - 24)
	place(CFrame.lookAt(F.cam, F.aim) * CFrame.Angles(0, 0, -math.clamp(v.X, -60, 60) * 0.0016), 70 + math.min(16, speed * 0.03), dt)
end

-- On the platform the camera comes closer and looks past the right shoulder, as in the
-- screenshot. It is still the player's own camera and turns freely.
local NEAREST, FARTHEST = ME.CameraMinZoomDistance, ME.CameraMaxZoomDistance -- as set for the game
local function shoulder(on: boolean, dt: number)
	local rec = body()
	if not rec then
		return
	end
	local c = Workspace.CurrentCamera
	local side = if on then c.CFrame.RightVector * 1.94 else V(0, 0, 0)
	local want = rec.root.CFrame:VectorToObjectSpace(V(side.X, 0, side.Z))
	local gap = want - rec.hum.CameraOffset
	if gap.Magnitude > 0.002 then
		rec.hum.CameraOffset += gap * math.min(1, dt * (if on then 14 else 8))
	end
	-- the limit pulls the camera in; afterwards it is let out to where it was
	if on then
		if not cam.far then
			cam.far = math.max(8, (c.CFrame.Position - c.Focus.Position).Magnitude)
			cam.limit = cam.far
		end
		cam.limit = math.max(8, cam.limit - dt * 16)
		ME.CameraMaxZoomDistance = cam.limit
	elseif cam.far then
		cam.limit += dt * 16
		ME.CameraMinZoomDistance = math.min(cam.limit, cam.far)
		ME.CameraMaxZoomDistance = math.max(cam.limit, 8)
		if cam.limit >= cam.far then
			cam.far = nil
			ME.CameraMinZoomDistance = NEAREST
			ME.CameraMaxZoomDistance = FARTHEST
		end
	end
end

---------------------------------------------------------------- stopping the meter
-- On a screen a finger may also be turning the camera, so a throw is a short tap; what counts
-- is where the marker was when the finger came down.
local fingers: { [any]: any } = {}
local function outside(): boolean
	return Bus.aiming and Bus.mode == "walk" and not Bus.window
end
UserInputService.InputBegan:Connect(function(input: any, used: boolean)
	if used then
		return
	end
	local kind, key = input.UserInputType, input.KeyCode
	if Bus.mode == "result" then
		if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.Touch or key == Enum.KeyCode.E or key == Enum.KeyCode.Space or key == Enum.KeyCode.ButtonA then
			Thrower.skip = true
		end
		return
	elseif Bus.mode == "fly" then
		if key == Enum.KeyCode.Backspace or key == Enum.KeyCode.Q or key == Enum.KeyCode.ButtonB then
			Thrower.back()
		end
		return
	elseif not outside() then
		return
	end
	if kind == Enum.UserInputType.Touch then
		fingers[input] = { value = Bus.meter, at = os.clock(), p = input.Position }
	elseif kind == Enum.UserInputType.MouseButton1 or key == Enum.KeyCode.E or key == Enum.KeyCode.ButtonR2 or key == Enum.KeyCode.ButtonX then
		Thrower.throw(Bus.meter)
	end
end)
UserInputService.InputEnded:Connect(function(input: any)
	local q = fingers[input]
	fingers[input] = nil
	if q and outside() and os.clock() - q.at < 0.3 and (input.Position - q.p).Magnitude < 24 then
		Thrower.throw(q.value)
	end
end)

---------------------------------------------------------------- every frame
function Thrower.step(dt: number)
	if not Sparks.ready and Scene.root then
		Sparks.ready = true
		Sparks.start(Scene.root, Scene.touch)
	end
	Sparks.step(dt)
	local rec = body()
	-- whoever steps onto the platform with a weight takes the food out for it
	local on = rec ~= nil and Layout.onPlatform(rec.root.Position)
	if on ~= Thrower.on then
		Thrower.on = on
		if on and Bus.s and Bus.hold == "weight" and Bus.mode == "walk" then
			Bus.equip(Bus.s.food)
		end
	end
	local aiming = Bus.ready and Bus.s ~= nil and rec ~= nil and Bus.hold == "food" and Thrower.now == nil and not Bus.window and (Bus.mode == "walk" or Bus.mode == "throw") and on and os.clock() > (Thrower.rested or 0)
	if Bus.aiming ~= aiming then
		Bus.aiming = aiming
		if aiming then
			Thrower.phase = 0
		end
		Bus.fire("aim", aiming)
	end
	if aiming and Bus.mode == "walk" then
		Thrower.phase += dt / (Thrower.SWEEP * Rules.bonus(Bus.s).meter)
		Bus.meter = 10 - 10 * math.cos(Thrower.phase * math.pi * 2)
	end
	local F = Thrower.now
	if F then
		if not F.landed then
			fly(F, dt)
		end
		show(F, dt)
		if not F.detached and Thrower.now == F then
			follow(F, dt)
		end
	elseif not cam.on then
		shoulder(aiming, dt)
		-- the platform is seen through the lens of the screenshot
		local c = Workspace.CurrentCamera
		local want = if aiming then Config.OPENING_FOV else Thrower.FOV
		if math.abs(c.FieldOfView - want) > 0.05 then
			c.FieldOfView += (want - c.FieldOfView) * math.min(1, dt * 6)
		end
	end
end

return Thrower
