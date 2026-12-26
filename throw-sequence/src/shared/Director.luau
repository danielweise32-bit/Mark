-- Runs the sequence: waits on the aiming screen, then plays one throw from start to finish
-- on a frame clock that begins at the click, and goes back to aiming.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local S = script.Parent
local Config = require(S.Config)
local Kit = require(S.Kit)
local Sky = require(S.Sky)
local World = require(S.World)
local Avatar = require(S.Avatar)
local Vessel = require(S.Vessel)
local Trail = require(S.Trail)
local Eclipse = require(S.Eclipse)
local OpeningHud = require(S.OpeningHud)
local FlightHud = require(S.FlightHud)
local RevealHud = require(S.RevealHud)
local Fx = require(S.Fx)
local Timeline = require(S.Timeline)

local hex = Color3.fromHex
local V = Vector3.new
local curve = Timeline.curve
local Director = {}

local HIDDEN = CFrame.new(0, -5000, 0)
local FOCAL = Config.DESIGN.Y / 2 / math.tan(math.rad(Config.OPENING_FOV) / 2)
local MID = V(Config.LANE_X, 0, 0)
local LAND = V(Config.LANE_X + 0.3, Config.FLOOR_Y + 0.1, Config.LANE_END + 12)
local THROW_RANGE = 82 -- studs between camera and projectile in flight

---------------------------------------------------------------- throw choreography
-- limb angles over the wind-up, spin and release; frame, then torso / arms / legs
local POSES = {
	{ 73, torso = { 0, 0, 0 }, armL = { 0, 0, 0 }, armR = { 0, 0, 0 }, legL = { 0, 0, 0 }, legR = { 0, 0, 0 }, head = { 0, 0, 0 } },
	{ 78.3, torso = { 0, 0, 0 }, armL = { 0, 0, 0 }, armR = { 0, 0, 0 }, legL = { 0, 0, 0 }, legR = { 0, 0, 0 }, head = { 0, 0, 0 } },
	{ 80, torso = { 0.04, 0.03, 0.56 }, armL = { -0, -0, -0.2 }, armR = { 1.2, -0.08, 0.06 }, legL = { 0.5, 0, -0.2 }, legR = { -0.3, 0, 0.2 }, head = { 0.05, 0, 0.02 } },
	{ 82, torso = { -0.73, -0.08, -0.16 }, armL = { 0.6, 0, -0.2 }, armR = { 1.7, -0, 0.22 }, legL = { 0.3, 0, -0.1 }, legR = { -0.35, 0, 0.1 }, head = { -0.39, 0.03, 0.14 } },
	{ 84, torso = { -0.72, 0.06, -0.35 }, armL = { 0.6, 0, -0.2 }, armR = { 1, 0, 0 }, legL = { 0.3, 0, -0.1 }, legR = { -0.4, 0, 0.1 }, head = { -0.37, 0.19, -0.01 } },
	{ 86, torso = { -0.26, 0.03, -0.29 }, armL = { 0.6, 0, -0.2 }, armR = { 0.6, 0, 0 }, legL = { 0.35, 0, -0.15 }, legR = { -0.45, 0, 0.15 }, head = { -0.2, 0.18, -0.1 } },
	{ 88, torso = { -0.35, -0.05, 0.09 }, armL = { 0.6, 0, -0.2 }, armR = { 0.2, 0, 0.1 }, legL = { 0.4, 0, -0.15 }, legR = { -0.5, 0, 0.15 }, head = { -0.78, -0.07, -0.1 } },
	{ 90, torso = { -0.69, 0.18, 0.05 }, armL = { 0.5, 0.02, 0.46 }, armR = { 0.91, 0.02, 0.33 }, legL = { 0.4, 0, -0.15 }, legR = { -0.5, 0, 0.15 }, head = { -0.36, 0.02, 0.81 } },
	{ 92, torso = { -0.65, 0.11, 0.22 }, armL = { 1.34, 0.05, 0.31 }, armR = { 1.18, -0.01, 0.51 }, legL = { 0.35, 0, -0.15 }, legR = { -0.45, 0, 0.15 }, head = { -0.19, 0.29, 0.1 } },
	{ 94, torso = { -0.67, -0.02, 0.01 }, armL = { 1.35, 0.05, 0.29 }, armR = { -0.09, 0.29, 1.31 }, legL = { 0.3, 0, -0.15 }, legR = { -0.4, 0, 0.15 }, head = { -0.24, 0.44, 0.25 } },
	{ 96, torso = { 0.07, 0.01, -0.09 }, armL = { -1.35, 0.06, -1.18 }, armR = { 1.36, 0.08, 0.63 }, legL = { 0.9, 0, -0.1 }, legR = { -0.25, 0, 0.15 }, head = { 0.03, 0.04, -0.26 } },
	{ 99, torso = { -0.34, -0.21, -0.13 }, armL = { 0.54, -0.02, -2.73 }, armR = { -0.35, 0.03, 0.18 }, legL = { 0.1, 0, -0.2 }, legR = { -0.2, 0, 0.2 }, head = { 0.01, -0.34, -0.29 } },
	{ 102, torso = { -0.26, -0.09, -0.17 }, armL = { 0.57, 0.07, -2.06 }, armR = { 0.37, 0.01, 0.07 }, legL = { 0.1, 0, -0.2 }, legR = { -0.25, 0, 0.3 }, head = { 0.08, -0.09, -0.06 } },
	{ 105, torso = { -0.14, 0.01, 0.34 }, armL = { 0.4, 0, -0.6 }, armR = { -0.62, -0.01, 0.36 }, legL = { 0.1, 0, -0.2 }, legR = { -0.3, 0, 0.35 }, head = { -0.03, -0.1, -0.59 } },
	{ 107, torso = { -0.09, -0.08, 0.62 }, armL = { 0.44, -0.01, -0.34 }, armR = { -0.96, 0, 0.35 }, legL = { 0.2, 0, -0.2 }, legR = { -0.35, 0, 0.4 }, head = { -0.04, 0.02, -0.66 } },
	{ 108, torso = { -0.2, 0, 0.38 }, armL = { 0.1, 0, -0.5 }, armR = { 0.5, 0, 1.45 }, legL = { 0.2, 0, -0.2 }, legR = { -0.4, 0, 0.4 }, head = { 0, 0, -0.1 } },
	{ 109, torso = { -0.2, 0, -0.1 }, armL = { -0.3, 0, -0.3 }, armR = { 2.7, 0, -0.7 }, legL = { 0.4, 0, 0 }, legR = { -0.6, 0, 0.1 }, head = { 0, 0, 0 } },
	{ 111, torso = { -0.6, -0.25, 0 }, armL = { -0.6, 0, -0.5 }, armR = { 1, 0, 0 }, legL = { 0.5, 0, 0 }, legR = { -0.7, 0, 0 }, head = { 0.1, 0, 0 } },
	{ 116, torso = { -0.2, 0, 0 }, armL = { 0, 0, -0.1 }, armR = { 0.2, 0, 0 }, legL = { 0.2, 0, 0 }, legR = { -0.2, 0, 0 }, head = { 0, 0, 0 } },
}
local LIMBS = { "torso", "head", "armL", "armR", "legL", "legR" }
local function poseAt(f: number): any
	local a, b = POSES[1], POSES[#POSES]
	if f <= a[1] then
		b = a
	else
		for i = 2, #POSES do
			if f <= POSES[i][1] then
				a, b = POSES[i - 1], POSES[i]
				break
			end
			a = POSES[i]
		end
		if f >= POSES[#POSES][1] then
			a, b = POSES[#POSES], POSES[#POSES]
		end
	end
	local t = if a == b then 0 else (f - a[1]) / (b[1] - a[1])
	local out = {}
	for _, n in LIMBS do
		local p, q = a[n], b[n]
		out[n] = { p[1] + (q[1] - p[1]) * t, p[2] + (q[2] - p[2]) * t, p[3] + (q[3] - p[3]) * t }
	end
	return out
end
local SPIN = curve({ { 78.3, 0 }, { 80, -2.16 }, { 82, -1.51 }, { 84, -1.35 }, { 86, -1.3 }, { 88, -0.67 }, { 90, -0.63 }, { 92, -0.71 }, { 94, -0.52 }, { 96, 1.03 }, { 99, 2.47 }, { 102, 3.27 }, { 105, 4.35 }, { 107, 4.69 }, { 108, 5.149 }, { 109, 5.934 }, { 111, 6.283 }, { 116, 6.283 } })
-- where along the lane the item is while the camera is still turning
local LAUNCH = curve({ { 108.4, 4 }, { 109, -12 }, { 110, -45 }, { 111, -95 }, { 112, -124 } })
local OPENING_HAZE = 0.11
-- a little behind the held item, so that the glow falls on the grass and not on the hand
local ITEM_GLOW = V(-2.22, 0.45, 0.06)
local POOL_COLOR = Timeline.linear({ { 500, 0.2 }, { 508, 0.32 }, { 513, 0.42 }, { 521, 0.8 }, { 530, 0.94 }, { 566, 0.95 } })
-- one clover flies right past the camera
local GIANT_X = curve({ { 40, 509 }, { 42, 515 }, { 44, 500 }, { 45, 440 }, { 47, 340 }, { 48, 250 } })
local GIANT_Y = curve({ { 40, 520 }, { 42, 560 }, { 44, 594 }, { 45, 618 }, { 47, 660 }, { 48, 700 } })
local GIANT_TURN = curve({ { 40, 10 }, { 43, 0 }, { 45, -10 }, { 46, -34 }, { 47, -45 } })
local SPLASH = curve({ { 289.4, 0 }, { 290, 4 }, { 291, 8 }, { 292, 16 }, { 293, 34 }, { 294, 62 }, { 300, 70 } })
local CROUCH = curve({ { 78.3, 0 }, { 80, 0.26 }, { 82, -0.27 }, { 84, -0.39 }, { 86, -0.3 }, { 88, 0.09 }, { 90, -0.27 }, { 92, -0.6 }, { 94, -0.68 }, { 96, -0.69 }, { 99, -0.15 }, { 102, -0.01 }, { 105, 0.27 }, { 107, -0.19 }, { 109, -0.1 }, { 112, -0.2 }, { 116, 0 } })
-- steps to the side and back, in studs
local STEP_X = curve({ { 78.3, 0 }, { 80, 0.07 }, { 82, -0.23 }, { 84, -0.34 }, { 86, -0.4 }, { 88, -0.5 }, { 90, 0.18 }, { 92, 0.52 }, { 94, 0.22 }, { 96, 0.18 }, { 99, 0.8 }, { 102, 0.6 }, { 105, 0.03 }, { 107, 0.03 }, { 109, 0 } })
local STEP_Z = curve({ { 78.3, 0 }, { 80, -0 }, { 82, 0.21 }, { 84, 0.22 }, { 86, 0.08 }, { 88, 0.6 }, { 90, 0.9 }, { 92, 1.6 }, { 94, 1.62 }, { 96, 0.17 }, { 99, 0.03 }, { 102, 0.55 }, { 105, 0.21 }, { 107, 0.19 }, { 109, 0 } })

-- the camera's heading while it circles the avatar: 180 looks down the lane, 0 at the plaza
local WHIP = curve({ { 86, 170.3 }, { 87, 138 }, { 88, 65 }, { 89, 36 }, { 90, 21 }, { 92, 13 }, { 95, 12.5 }, { 99, 15 }, { 101, 15.5 }, { 103, 25.5 }, { 104, 52 }, { 105, 67 }, { 107, 96 }, { 108, 104 }, { 109, 112.6 }, { 110, 124 }, { 111, 141.5 }, { 112, 153 }, { 113, 164 }, { 114, 172 }, { 115, 177 }, { 117, 180 } })
local WHIP_TILT = curve({ { 86, -8 }, { 88, -6 }, { 90, -5.8 }, { 99, -5.6 }, { 101, -7 }, { 103, -7.8 }, { 105, -10 }, { 107, -10.9 }, { 109, -11.3 }, { 110, -10.5 }, { 111, -9.3 }, { 112, -7.9 }, { 113, -6.1 }, { 114, -4.6 }, { 115, -3.5 }, { 118, -2 } })
local WHIP_DIST = curve({ { 86, 5.4 }, { 87, 3.6 }, { 88, 2.3 }, { 90, 4.2 }, { 92, 4.9 }, { 95, 5.7 }, { 99, 5.5 }, { 101, 5.2 }, { 103, 4.9 }, { 104, 5.8 }, { 105, 6.3 }, { 107, 8.2 }, { 108, 8.9 }, { 109, 10.1 }, { 110, 10.4 }, { 111, 9.1 } })
local WHIP_LIFT = curve({ { 86, 5.7 }, { 88, 5 }, { 90, 4.3 }, { 99, 4.5 }, { 101, 4.9 }, { 103, 4.7 }, { 105, 5.5 }, { 111, 5.6 } })
-- where the avatar stands across the picture, 0 to 1
local WHIP_X = curve({ { 86, 0.34 }, { 87, 0.02 }, { 88, 0.6 }, { 90, 0.54 }, { 92, 0.49 }, { 99, 0.5 }, { 103, 0.5 }, { 104, 0.43 }, { 105, 0.41 }, { 107, 0.44 }, { 108, 0.4 }, { 109, 0.45 }, { 110, 0.525 }, { 111, 0.475 } })

local function heading(a: number, p: number): CFrame
	return CFrame.lookAt(Vector3.zero, V(math.sin(a) * math.cos(p), math.sin(p), math.cos(a) * math.cos(p)))
end
-- picture row of the trail's far end once it has let go of the item
local TRAIL_TOP = curve({ { 287, 380 }, { 288.4, 400 }, { 289, 484 }, { 290, 572 }, { 291, 558 }, { 292, 501 }, { 293, 463 }, { 294, 434 }, { 296, 434 } })
-- now and then a thin bright thread runs down the trail
local function CORES(f: number): Color3?
	local beat = f % 23
	if beat > 2.4 then
		return nil
	end
	return ({ hex("9A5CFF"), hex("6CB4FF"), hex("F0A04C"), hex("C8F06C") })[math.floor(f / 23) % 4 + 1]
end
local function whipCamera(f: number): CFrame
	local a = math.rad(WHIP(f))
	local flat = V(math.sin(a), 0, math.cos(a))
	local right = V(-flat.Z, 0, flat.X)
	local d = WHIP_DIST(f)
	local pos = V(Avatar.HOME.X, WHIP_LIFT(f), Avatar.HOME.Z) - flat * d + right * ((0.5 - WHIP_X(f)) * 1280 / FOCAL * d)
	return heading(a, math.rad(WHIP_TILT(f))) + pos
end
local function flightCamera(f: number): CFrame
	local pitch = math.atan((357 - Timeline.HORIZON(f)) / FOCAL)
	return CFrame.new(Config.LANE_X, Timeline.CAMERA_Y(f), Timeline.CAMERA_Z(f)) * CFrame.Angles(-pitch, 0, 0)
end

local function smooth(f: number, a: number, b: number): number
	local t = math.clamp((f - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
-- rises to 1 at `at`, then falls away over `out` frames
local function pulse(f: number, at: number, out: number, rise: number?): number
	if f < at then
		return math.clamp(1 - (at - f) / (rise or 1), 0, 1)
	end
	return math.clamp(1 - (f - at) / out, 0, 1)
end

---------------------------------------------------------------- set-up
local Show = {}
Show.__index = Show

function Show.new(playerGui: any, touch: boolean)
	local self = setmetatable({ mode = "aim", clock = 0, touch = touch }, Show)
	local cam = Workspace.CurrentCamera
	self.camera = cam
	cam.CameraType = Enum.CameraType.Scriptable
	Lighting.Ambient = Config.LIGHT.Ambient
	Lighting.OutdoorAmbient = Config.LIGHT.Ambient
	Lighting.Brightness = Config.LIGHT.Brightness
	Lighting.ClockTime = Config.LIGHT.ClockTime
	Lighting.GeographicLatitude = 0
	Lighting.GlobalShadows = false
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "ThrowGrade"
	grade.Parent = Lighting
	self.grade = grade

	self.root = Kit.folder("ThrowSequence", Workspace)
	self.sky = Sky.new(self.root)
	self.sky:addCloud(V(-0.318, 0.452, -1), 12.5, 3)
	self.sky:addCloud(V(0.205, 0.180, -1), 23, 8)
	self.avatar = Avatar.new(self.root)
	self.hud = OpeningHud.new(playerGui)
	self.flightHud = FlightHud.new(playerGui)
	self.reveal = RevealHud.new(playerGui)
	self.fx = Fx.new(playerGui)
	self.projectile = Vessel.new(self.root, 1.9, "Projectile")
	self.projectile:setRainbow(0)
	self.closeup = Vessel.newCloseUp(self.root, 3 * Config.MODEL_SCALE, "RevealItem")
	self.trail = Trail.new(self.root)
	self.trail:hide()
	self.eclipse = Eclipse.new(self.root)
	-- soft golden light on the platform while the throw is charged
	self.glow = Kit.block(self.root, CFrame.new(-4, 0.12, 6), V(76, 0.02, 12), hex("F4EC2A"), Enum.Material.Neon, 1)
	-- nested balls read as a soft glow round the item
	self.halo = {}
	for i, d in { 2.8, 3.3, 4, 5 } do
		self.halo[i] = Kit.ball(self.root, V(0, -5000, 0), d, hex("FFC23A"), Enum.Material.Neon, 1)
	end
	-- light spreading over the court where the item lands: a yellow front, then cream
	self.splash = {}
	for i, c in { "EEF23C", "F4F2A0", "FAF8DC", "FFFFF2" } do
		self.splash[i] = Kit.cylinder(self.root, HIDDEN, 0.1, 1, hex(c), Enum.Material.Neon, 1)
	end
	-- the coloured light the open container throws on the floor round it
	self.pool = {}
	for i = 1, 3 do
		self.pool[i] = Kit.cylinder(self.root, HIDDEN, 0.02, 1, hex("FFFFFF"), Enum.Material.Neon, 1)
	end
	self.world = World.new(self.root, touch)
	self:aim()
	return self
end

-- Back to the first screen.
function Show:aim()
	self.mode, self.clock = "aim", 0
	Workspace:SetAttribute("ThrowState", "aim")
	self.hud:reset()
	self.flightHud:show(false)
	self.reveal:reset()
	self.fx:clear()
	self.avatar:setVisible(true)
	self.avatar:setGlow(0)
	self.avatar.item:setRainbow(nil)
	self.avatar.item:setVisible(true)
	self.avatar:set(Avatar.HOME)
	self.projectile:setVisible(false)
	self.closeup:setVisible(false)
	self.trail:hide()
	self.eclipse:hide()
	self.eclipse:setWarm(false)
	self.world:showAurochs(false)
	self.world:resetFade()
	self.glow.Transparency = 1
	self:light(0.3, hex("FFE23A"), ITEM_GLOW)
	self:splashAt(0, 0)
	self.sky:setHaze(OPENING_HAZE)
	self.sky:setClouds(true)
	self.stage = nil
	self.last = 0
	self:tone(0, 0, Color3.new(1, 1, 1))
	self.camera.FieldOfView = Config.OPENING_FOV
	self.camera.CFrame = Config.OPENING_CAMERA
end
-- Soft glow of the item, 0 to 1.
function Show:light(a: number, color: Color3?, p: Vector3?)
	for i, b in self.halo do
		b.Transparency = 1 - a * (0.24 - 0.045 * i)
		if color then
			b.Color = color
		end
		if p then
			b.CFrame = CFrame.new(p)
		end
	end
end
function Show:splashAt(radius: number, a: number)
	for i, d in self.splash do
		local r = math.max(0.1, radius * (1.12 - 0.12 * i))
		d.Transparency = 1 - a * ({ 0.1, 0.07, 0.06, 0.06 })[i]
		d.Size = V(0.06, r * 2, r * 2)
		d.CFrame = CFrame.new(LAND + V(0, 0.08 + i * 0.03, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	end
end
function Show:tone(saturation: number, contrast: number, tint: Color3)
	self.grade.Saturation = saturation
	self.grade.Contrast = contrast
	self.grade.TintColor = tint
end

function Show:throw()
	if self.mode ~= "aim" then
		return
	end
	if not self.world.ready then
		self.world.hurry = true
		self.queued = true -- still building the far end of the trench; go as soon as it stands
		return
	end
	self.queued = false
	self.mode = "throw"
	Workspace:SetAttribute("ThrowState", "throw")
	self.markerFrom = Timeline.sweep(self.clock)
	self.clock = 0
	self.last = Timeline.CLICK - 0.001
	self.fx.rng = Random.new(4242)
	self.trail.rng = Random.new(7)
end

---------------------------------------------------------------- aiming
function Show:stepAim(dt: number)
	self.clock += dt
	local y = Timeline.sweep(self.clock)
	self.hud:setMarker(y, "+" .. OpeningHud.valueAt(y))
	self.avatar:twinkle(self.clock, true)
	if self.queued and self.world.ready then
		self:throw()
	end
end

---------------------------------------------------------------- one-off cues
-- Runs `fn` once, on the first update at or past frame `at`.
function Show:cue(f: number, at: number, fn: any)
	if self.last < at and f >= at then
		fn()
	end
end
-- Runs `fn` for every whole step of `every` frames crossed inside [from, to].
function Show:during(f: number, from: number, to: number, every: number, fn: any)
	if f < from or self.last > to then
		return
	end
	local n0 = math.floor((math.max(self.last, from - every) - from) / every)
	local n1 = math.floor((math.min(f, to) - from) / every)
	for i = n0 + 1, n1 do
		if i >= 0 then
			fn(i)
		end
	end
end

local GOLD, LIME = hex("FFD23A"), hex("8CF04A")

---------------------------------------------------------------- frames 30-121: the throw
function Show:throwPart(f: number)
	local hud, fx, avatar = self.hud, self.fx, self.avatar
	-- the pill snaps up to a perfect +20 however the click was timed
	local u = math.clamp((f - 30) / 13.5, 0, 1)
	local y = self.markerFrom + (121 - self.markerFrom) * (1 - (1 - u) ^ 5)
	hud:setMarker(y, "+20")

	self:cue(f, 30.5, function()
		hud.carrots:setText("0")
		avatar.item:setRainbow(0)
	end)
	local rng = fx.rng
	-- clovers boil up round the avatar and drift apart
	self:during(f, 31, 40, 0.32, function(i)
		local a = rng:NextNumber(-math.pi, 0) * 0.98 - 0.03
		local speed = rng:NextNumber(800, 3300)
		fx:clover({ x = 580 + rng:NextNumber(-150, 210), y = 640 + rng:NextNumber(-90, 60), vx = math.cos(a) * speed * 1.15, vy = math.sin(a) * speed * 0.8, drag = 4.4, g = 40, rot = rng:NextNumber(-40, 40), spin = rng:NextNumber(-50, 50), size = rng:NextNumber(48, 84) + 76 * rng:NextNumber(0, 1) ^ 2, life = rng:NextNumber(0.6, 1.25), grow = 0.08, out = 0.3 }, true)
	end)
	fx:giant(if f > 40 and f < 47.9 then 1750 / (48.3 - f) else 0, GIANT_X(f), GIANT_Y(f), GIANT_TURN(f))
	self:cue(f, 38.7, function()
		fx:ring(hex("F2B04A"), 40, 690, 0.22, 6, 364, 0.95)
	end)
	self:during(f, 42, 84, 0.62, function(i)
		local side = if i % 3 == 0 then 0 elseif i % 3 == 1 then -1 else 1
		fx:confetti(1, function()
			return { x = 640 + side * rng:NextNumber(330, 520) + (if side == 0 then rng:NextNumber(-230, -120) else 0), y = rng:NextNumber(150, 430), vx = rng:NextNumber(-30, 30), vy = rng:NextNumber(10, 70), g = 40, rot = rng:NextNumber(0, 180), spin = rng:NextNumber(-260, 260), size = rng:NextNumber(5, 9), aspect = rng:NextNumber(0.6, 1), flutter = 9, life = rng:NextNumber(0.6, 1.1), out = 0.25 }
		end)
	end)
	self:during(f, 44, 108, 2.1, function()
		fx:spark(hex("FFF3B0"), { x = 540 + rng:NextNumber(-90, 160), y = 640 + rng:NextNumber(-170, 50), vy = -rng:NextNumber(20, 90), size = rng:NextNumber(6, 13), life = rng:NextNumber(0.35, 0.7), alpha = 0.7, out = 0.3 })
	end)

	-- light: a warm swell, then a green flash on PERFECT!
	local surge = if f < 42 then pulse(f, 39, 99, 0.7) else 1 - smooth(f, 42, 53)
	self.glow.Transparency = 1 - 0.62 * smooth(f, 30.2, 31.6) * (1 - 0.6 * smooth(f, 54, 80)) * (1 - smooth(f, 114, 118))
	self:tone(0, 0, Color3.new(1, 1, 1))
	fx:flash(if f < 58 then hex("FFC53C") else hex("4CF06A"), if f < 58 then 0.3 * surge else 0.4 * pulse(f, 60, 9, 1.4))
	hud:setGlow(0.5 * smooth(f, 30.5, 34) * (1 - smooth(f, 86, 89)), if f < 61 then hex("FFE27A") else hex("C8F48A"))
	if f < 59.5 then
		hud:setPromptTint(smooth(f, 30.5, 33))
	end
	hud:setPlaqueDim(smooth(f, 30, 31.5))
	self:cue(f, 39.6, function()
		hud.plaque:show(false)
	end)
	self:cue(f, 45.4, function()
		hud.spent:show(true)
	end)
	if f < 39.6 then
		hud:setPlaquePop(1 + 0.24 * pulse(f, 32, 4, 2) - 0.07 * smooth(f, 35, 38))
	elseif f < 60 then
		hud:setPlaquePop(0.5 + 0.52 * smooth(f, 45.6, 49.6) - 0.02 * smooth(f, 51, 55))
	end

	self:cue(f, 59.5, function()
		hud:perfect()
	end)
	if f >= 59.5 then
		local t = math.clamp((f - 59.8) / 5.5, 0, 1)
		local back = 1 + 2.2 * (t - 1) ^ 3 + 1.2 * (t - 1) ^ 2
		hud:setPower(0.5 + 0.5 * back, 1 - smooth(f, 78, 86), f)
		hud:setPromptPop(1 + 0.2 * pulse(f, 61, 5))
	end
	fx:setBars(smooth(f, 69.5, 77) * (1 - smooth(f, 113, 123)))

	-- aiming HUD shrinks away as the camera leaves
	local zoom = 1 - 0.3 * smooth(f, 86, 88.4) - 0.45 * smooth(f, 88.4, 90)
	hud.mid:setZoom(math.max(0.1, zoom), 646, 357)
	self:cue(f, 89.4, function()
		hud.mid:show(false)
	end)
	local corner = smooth(f, 111, 116)
	hud.corner:setZoom(1 - 0.6 * corner, 60, 640)
	if f > 60 then
		hud.tr:setZoom(1 - 0.6 * corner, 1240, 30)
	end
	self:cue(f, 115.5, function()
		hud:hideAll()
	end)

	-- avatar
	if f < 110.7 then
		local root = Avatar.HOME * CFrame.new(STEP_X(f), CROUCH(f), STEP_Z(f)) * CFrame.Angles(0, SPIN(f), 0)
		avatar:set(root, poseAt(f))
		avatar:twinkle(f / 30, f < 73)
		avatar:setGlow(smooth(f, 58, 64))
		avatar.item:setRainbow(f * 0.021)
	else
		self:cue(f, 110.7, function()
			avatar:setVisible(false)
		end)
	end
	self:cue(f, 106.5, function()
		avatar.item:setVisible(false)
		self.projectile:setVisible(true)
	end)

	-- camera
	local cf
	if f < 86 then
		cf = Config.OPENING_CAMERA:Lerp(whipCamera(86), smooth(f, 84.6, 86))
	else
		cf = whipCamera(math.min(f, 112))
		if f > 110.5 then
			-- it leaves the platform while still turning towards the lane
			local at = cf.Position:Lerp(flightCamera(f).Position, smooth(f, 111, 114.5))
			local look = heading(math.rad(WHIP(f)), math.rad(WHIP_TILT(f)))
			cf = look:Lerp(flightCamera(f).Rotation, smooth(f, 115, 119)) + at
		end
	end
	self.camera.CFrame = cf

	-- projectile leaves the hand
	if f >= 106.5 then
		local hand = avatar.limbs.armR * V(0.05, -2.9, 0.1)
		local p
		if f < 108.4 then
			p = hand
		else
			local lane = V(Config.LANE_X, 5 + 7 * smooth(f, 110, 113), LAUNCH(f))
			p = lane:Lerp(self:flightPoint(math.max(f, 112)), smooth(f, 111, 114))
		end
		self:showProjectile(p, f, 1 - smooth(f, 109, 113), if f < 108.4 then cf.Position else nil)
		if f >= 108.6 then
			local origin = V(Config.LANE_X, 5, 7.4 + 5.6 * smooth(f, 110, 111))
			local under = cf * CFrame.new(0, -5.4, -8.5)
			local tail = origin:Lerp(under.Position, smooth(f, 113, 116.2))
			local up = cf.Position - (p + tail) / 2
			local blue = f < 109.6
			self.trail:lay(p, tail, up, 1 + smooth(f, 112.5, 116), f, if blue then hex("4AA4EC") else nil, 0.42)
		end
	end
end

---------------------------------------------------------------- flight
-- Where the projectile sits: dead centre of the picture, THROW_RANGE ahead.
function Show:flightPoint(f: number): Vector3
	local cf = flightCamera(f)
	return (cf * CFrame.new(0.65, -0.55, -THROW_RANGE)).Position
end
-- `facing`: turn the open end towards this point, as when it swings round in the hand.
function Show:showProjectile(p: Vector3, f: number, glow: number, facing: Vector3?)
	local parts, cfs = {}, {}
	local turn = if facing then CFrame.lookAt(Vector3.zero, facing - p) * CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.Angles(0, f * 0.3, 0) else CFrame.Angles(f * 0.23, f * 0.31, 0)
	self.projectile:place(CFrame.new(p) * turn * CFrame.new(0, -0.76, 0), parts, cfs)
	Workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	if facing then
		self.projectile:setBands(f * 0.05)
	else
		self.projectile:setRainbow(f * 0.031)
	end
	self:light(0.45 + 0.55 * glow, hex("FF9AF0"):Lerp(GOLD, glow), p)
end

function Show:flightPart(f: number)
	local cf = flightCamera(f)
	if f >= 114 then
		self.camera.CFrame = cf
		-- the picture warms and flattens for a moment as the item comes down
		local warm = smooth(f, 288, 289.2) * (1 - smooth(f, 293, 300))
		self:tone(-0.1 * warm, -0.14 * warm, Color3.new(1, 1 - 0.03 * warm, 1 - 0.2 * warm))
	end
	self.flightHud:show(f >= 108.6 and f < 339)
	if f >= 108.6 and f < 339 then
		self.flightHud:update(math.min(f, 320))
	end
	-- the eclipse hangs over the end of the lane, always drawn in front of the haze
	if f >= 236 then
		local at = V(Config.LANE_X, Config.FLOOR_Y + 253, Config.LANE_END - 20)
		local eye = self.camera.CFrame.Position
		local d = at - eye
		local k = math.min(1, 205 / d.Magnitude)
		local p = eye + d * k
		self.eclipse:place(CFrame.lookAt(p, p + d) * CFrame.Angles(0, 0, f * 0.004), 135 * k)
	end
	if f >= 114 and f < 290 then
		local p = self:flightPoint(f):Lerp(LAND + V(0, 1.3, 0), smooth(f, 285.5, 290))
		self:showProjectile(p, f, 0)
	end
	if f >= 114.5 and f < 296 then
		local head = self:flightPoint(f)
		local width = 2
		local tail = (cf * CFrame.new(0.05, -5.4, -8.5)).Position
		if f > 287.5 then
			-- it falls behind the item and what is left of it blows away
			local ray = cf:VectorToWorldSpace(V(0, (357 - TRAIL_TOP(f)) / FOCAL, -1))
			local floor = LAND.Y + 1.2
			head = head:Lerp(cf.Position + ray * ((floor - cf.Y) / ray.Y), smooth(f, 287.5, 289))
			width = 2 * (1 - 0.85 * smooth(f, 292, 295))
			tail = tail:Lerp(head, 0.55 * smooth(f, 294, 296))
		end
		local core = if f > 287.6 then hex("F0A040") elseif f > 272.4 and f < 274.6 then hex("E028D8") else CORES(f)
		self.trail:lay(head, tail, cf.Position - head, width, f, core, if f > 272.4 and f < 274.6 then 0.16 else 0.05)
	end
	self:cue(f, 297, function()
		self.trail:hide()
	end)

	if f > 292 then
		-- take the far-off model of the kingdom part of the way into the haze before it is seen
		self.world:fadeKingdom(0.5 * smooth(f, 292, 332))
	end

	------------------------------------------------ landing
	local fx = self.fx
	local rng = fx.rng
	if f >= 290 then
		local parts, cfs = {}, {}
		local hop = 1.6 * math.max(0, math.sin(math.clamp((f - 290) / 7, 0, 1) * math.pi))
		local at = LAND + V(0, hop, 0)
		self.projectile:place(CFrame.new(at) * CFrame.Angles(0, 0.4 + 2.4 * (1 - smooth(f, 290, 300)), 0), parts, cfs)
		Workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		self.projectile:setRainbow(f * 0.03)
		self:light(1 - 0.5 * smooth(f, 300, 326), hex("FFF2C4"), at + V(0, 0.8, 0))
		self:splashAt(SPLASH(f), 1 - smooth(f, 295, 315))
		fx:flash(hex("FFF8C8"), 0.2 * pulse(f, 294, 12, 3))
		if f >= 328 then
			fx:fade(smooth(f, 329.5, 338.5))
		end
	end
	self:during(f, 290.5, 296, 0.16, function()
		local a = rng:NextNumber(-math.pi, 0)
		local s = rng:NextNumber(60, 460)
		fx:clover({ x = 646 + rng:NextNumber(-20, 20), y = 352 + rng:NextNumber(-14, 8), vx = math.cos(a) * s * 1.35, vy = math.sin(a) * s * 0.95, drag = 2.2, g = 150, rot = rng:NextNumber(-60, 60), spin = rng:NextNumber(-140, 140), size = rng:NextNumber(18, 37), life = rng:NextNumber(0.7, 1.35), out = 0.35 })
	end)
	self:during(f, 291, 304, 0.5, function()
		fx:spark(hex("FFE07A"), { x = 646 + rng:NextNumber(-120, 120), y = 350 + rng:NextNumber(-60, 10), vx = rng:NextNumber(-60, 60), vy = -rng:NextNumber(20, 130), g = 90, size = rng:NextNumber(4, 8), life = rng:NextNumber(0.4, 0.9), alpha = 0.8 })
	end)
end

---------------------------------------------------------------- frames 339-754: the reveal
function Show:revealPart(f: number)
	local fx, reveal, world = self.fx, self.reveal, self.world
	local rng = fx.rng
	reveal:show(true)
	reveal:update(f)
	self:cue(f, 339, function()
		self.projectile:setVisible(false)
		self:light(0)
		self:splashAt(0, 0)
		self.trail:hide()
		self.sky:setClouds(false)
		self.eclipse:setWarm(true)
		self.eclipse:place(world:eclipseCFrame(), 232 * Config.MODEL_SCALE)
	end)
	self:cue(f, 489, function()
		world:resetFade()
		self.closeup:setVisible(true)
		fx.under:relayout()
	end)
	self:cue(f, 552, function()
		world:showAurochs(true)
	end)
	self:cue(f, 582, function()
		self.closeup:setVisible(false) -- far too small to see by now
	end)

	-- camera and air
	local model = Config.MODEL_ORIGIN
	local k = Config.MODEL_SCALE
	local cf = if f < 489 then Timeline.AERIAL else Timeline.pull(f)
	self.camera.CFrame = model * (cf.Rotation + cf.Position * k)
	self.sky:setHaze(if f < 489 then 3.2 else 0.25 + 0.75 * smooth(f, 555, 600))
	if f >= 489 and f < 584 then
		local parts, cfs = {}, {}
		self.closeup:placeCloseUp(model * CFrame.new(Timeline.POT * k) * CFrame.Angles(0, 0.46, 0), 0.79 + (f - 497) * 0.018, parts, cfs)
		Workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	do
		local a = 0.055 * smooth(f, 495, 504) * (1 - smooth(f, 552, 566))
		local c = POOL_COLOR(f)
		for i, d in self.pool do
			d.Transparency = 1 - a
			if a > 0 then
				d.Color = Color3.fromHSV(c % 1, 0.5, 0.78)
				d.Size = V(0.02 * k, (8 + i * 9) * k, (8 + i * 9) * k)
				d.CFrame = model * CFrame.new((Timeline.POT + V(0, 0.06 + i * 0.02, 0)) * k) * CFrame.Angles(0, 0, math.pi / 2)
			end
		end
	end
	-- distance swallows the kingdom while the giant stays readable
	if f < 489 then
		world:fadeKingdom(0.5)
	else
		world:fadeKingdom(smooth(f, 560, 626))
	end
	self:tone(0.05, 0, Color3.new(1, 1, 1))

	------------------------------------------------ screen colour
	local dark = 0
	if f < 340 then
		dark = 1
	elseif f < 352 then
		dark = 1 - smooth(f, 340, 350.5)
	elseif f > 486 and f < 500 then
		dark = if f < 489.6 then smooth(f, 486.8, 488.6) else 1 - smooth(f, 489.2, 495)
	end
	fx:fade(dark, hex("08070A"))
	local tint, amount, inner = hex("B43A76"), 0.82 + 0.08 * math.sin(f * 0.11), 0.3
	local flash, strength = hex("FFB27A"), 0.36 * pulse(f, 443, 7)
	if f >= 461 then
		amount = 0.9 * (1 - 0.45 * smooth(f, 464, 472))
		tint = hex("D8285E"):Lerp(hex("B43A76"), smooth(f, 464, 471))
		flash, strength = hex("E0286A"), 0.5 * pulse(f, 461, 8)
	end
	if f >= 473 then
		tint, amount, inner = hex("35F03E"), 0.95, 0.4
		flash, strength = hex("48E890"), 0.55 * pulse(f, 473, 7)
	end
	if f >= 489 then
		tint, amount, inner = hex("4E3C2A"), 0.34, 0.55
		strength = 0
	end
	if f >= 547 then
		tint = hex("C038D8"):Lerp(hex("6440F0"), smooth(f, 553, 568))
		amount, inner = 0.92 - 0.3 * smooth(f, 550, 562) - 0.4 * smooth(f, 562, 590), 0.3
		flash, strength = hex("B43CE8"), 0.44 * pulse(f, 547, 7)
	end
	if f >= 590 then
		tint, amount, inner = hex("D0523C"), 0.58 - 0.32 * smooth(f, 594, 610), 0.3
		flash, strength = hex("C8505A"), 0.5 * pulse(f, 590, 7)
	end
	if f >= 631 then
		tint, amount, inner = hex("BFE0F4"), 0.6 - 0.35 * smooth(f, 636, 652), 0.36
		flash, strength = hex("D8ECF6"), 0.5 * pulse(f, 631, 8)
	end
	if f >= 680 then
		local a, b = hex("F0EFC0"), hex("38B8C8")
		tint = if f < 712 then a:Lerp(b, smooth(f, 690, 712)) else b:Lerp(hex("7A4CE4"), smooth(f, 722, 745))
		amount, inner = 0.75 - 0.3 * smooth(f, 690, 702), 0.42
		flash, strength = hex("F2ECCC"), 0.84 * pulse(f, 680, 17)
	end
	fx:setVignette(tint, amount, inner)
	fx:flash(flash, math.max(strength, 0))

	local hue = Timeline.HUE(f)
	if f >= 473 then
		local base = if f < 547 then 0.42 else hue - 0.15
		local rise = pulse(f, 473, 4000, 1)
		fx:setRays(Color3.fromHSV(base % 1, 0.5, 1), (if f < 547 then 0.62 else 0.8) * rise, if f < 547 then 170 elseif f < 680 then 250 + 22 * math.sin(f * 0.1) else 330 + 20 * math.sin(f * 0.1), 120)
	end

	------------------------------------------------ bursts
	local function rainPaper(n: number)
		fx:confetti(n, function()
			return { x = 640 + rng:NextNumber(-90, 90), y = 120 + rng:NextNumber(-30, 30), vx = rng:NextNumber(-170, 170), vy = rng:NextNumber(-160, 60), g = 420, drag = 0.5, rot = rng:NextNumber(0, 180), spin = rng:NextNumber(-420, 420), size = rng:NextNumber(6, 10), aspect = rng:NextNumber(0.6, 1), flutter = 10, life = rng:NextNumber(0.8, 1.7), out = 0.3 }
		end)
	end
	local function dots(n: number, c1: Color3, c2: Color3)
		for i = 1, n do
			local a = rng:NextNumber(0, math.pi * 2)
			local s = rng:NextNumber(120, 620)
			fx:spark(if i % 2 == 0 then c1 else c2, { x = 640 + math.cos(a) * 60, y = 112 + math.sin(a) * 24, vx = math.cos(a) * s, vy = math.sin(a) * s * 0.45, drag = 2.4, g = 60, size = rng:NextNumber(6, 16), life = rng:NextNumber(0.6, 1.4), alpha = 0.72, out = 0.5 })
		end
	end
	-- every heading lands with a ring in the outgoing colour, then one in its own
	for _, q in { { 443, "F2E8CC" }, { 461, "D8125C" }, { 464, "D8125C" }, { 473, "3CD8A8" }, { 476, "34F03A" }, { 547, "E0304C" }, { 550, "9A2CF0" }, { 590, "8A2488" }, { 593, "E8502C" }, { 631, "70809C" }, { 634, "E4F4FF" } } do
		self:cue(f, q[1], function()
			fx:ring(hex(q[2]), 26, 660, 0.24, 6, 357, 0.95)
		end)
	end
	self:cue(f, 443, function()
		dots(16, hex("F2A03C"), hex("E8B84A"))
	end)
	self:cue(f, 461, function()
		dots(26, hex("E0302C"), hex("E8284C"))
		rainPaper(20)
	end)
	self:cue(f, 473, function()
		rainPaper(44)
	end)
	self:cue(f, 476, function()
		dots(18, hex("3CE06A"), hex("5CF08A"))
	end)
	self:cue(f, 547, function()
		dots(34, hex("8A24C8"), hex("B02CC8"))
		rainPaper(40)
	end)
	self:cue(f, 590, function()
		rainPaper(40)
	end)
	self:cue(f, 592, function()
		dots(26, hex("D8482C"), hex("E86A3C"))
	end)
	self:cue(f, 612, function()
		rainPaper(38)
	end)
	self:cue(f, 631, function()
		rainPaper(46)
	end)
	self:cue(f, 633, function()
		dots(40, hex("FFFFFF"), hex("DCF0FF"))
	end)
	self:cue(f, 660, function()
		rainPaper(40)
	end)
	-- the result sends out a slower train of them
	for i, at in { 679.6, 682, 685.5, 689 } do
		self:cue(f, at, function()
			fx:ring(hex(if i % 2 == 0 then "3E5468" else "FFFFF4"), 40, 760, 1.15, 5, 357, 0.8)
		end)
	end
	self:cue(f, 680, function()
		dots(34, hex("FFFFFF"), hex("FFF0A0"))
		rainPaper(46)
	end)
	-- paper cannons from both lower corners
	for _, at in { 680, 698, 716 } do
		self:cue(f, at, function()
			for s = -1, 1, 2 do
				fx:confetti(16, function()
					return { x = 640 + s * 560, y = 660, vx = -s * rng:NextNumber(20, 260), vy = -rng:NextNumber(200, 760), g = 560, drag = 0.6, rot = rng:NextNumber(0, 180), spin = rng:NextNumber(-420, 420), size = rng:NextNumber(6, 10), aspect = rng:NextNumber(0.6, 1), flutter = 10, life = rng:NextNumber(1.1, 2.1), out = 0.4 }
				end)
			end
		end)
	end
	self:during(f, 561, 742, 3.4, function()
		fx:clover({ x = rng:NextNumber(-10, 1290), y = -50, vx = rng:NextNumber(-25, 25), vy = rng:NextNumber(150, 330), rot = rng:NextNumber(-60, 60), spin = rng:NextNumber(-55, 55), size = rng:NextNumber(34, 66), life = 5, grow = 0.01 })
	end)
	self:during(f, 698, 742, 3.1, function()
		fx:gem({ x = rng:NextNumber(20, 1260), y = -50, vx = rng:NextNumber(-20, 20), vy = rng:NextNumber(150, 300), rot = rng:NextNumber(-40, 40), spin = rng:NextNumber(-90, 90), size = rng:NextNumber(38, 62), life = 5, grow = 0.01 })
	end)
end

---------------------------------------------------------------- the frame clock
function Show:stepThrow(dt: number)
	self.clock += dt
	local f = Timeline.CLICK + self.clock * Timeline.FPS
	if f >= Timeline.END then
		self:aim()
		self.returned = true
		return
	end
	if f < 124.5 or self.last < 124.5 then
		self:throwPart(f)
	end
	if f < 124.5 then
		self.sky:setHaze(OPENING_HAZE + (1 - OPENING_HAZE) * smooth(f, 88, 110))
	end
	if f >= 108.6 and self.last < 339 then
		self:flightPart(math.min(f, 339))
	end
	if f >= 339 then
		self:revealPart(f)
	end
	self.last = f
end

function Show:step(dt: number)
	if self.mode == "aim" then
		self:stepAim(dt)
	else
		self:stepThrow(dt)
	end
	self.fx:step(dt)
	self.sky:update(self.camera.CFrame, self.camera.FieldOfView)
end

---------------------------------------------------------------- entry point
function Director.start()
	local player = Players.LocalPlayer
	local show = Show.new(player:WaitForChild("PlayerGui"), UserInputService.TouchEnabled)

	-- fixed run: the same sweep, the same click, the same result
	local preview = false
	local function startPreview()
		if show.world.ready then
			show:aim()
			preview = true
		else
			show.wantPreview = true
		end
	end

	UserInputService.InputBegan:Connect(function(input: any, processed: boolean)
		if input.KeyCode == Enum.KeyCode.P and not processed then
			startPreview()
		elseif input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.Space or input.KeyCode == Enum.KeyCode.ButtonA then
			-- taps on Roblox's own buttons arrive with processed = true
			if not processed or input.KeyCode == Enum.KeyCode.Space then
				if not preview then
					show:throw()
				end
			end
		end
	end)

	RunService.RenderStepped:Connect(function(dt: number)
		local looping = Workspace:GetAttribute(Config.PREVIEW_ATTRIBUTE) == true
		if show.world.ready and show.mode == "aim" and not preview and (looping or show.wantPreview) then
			show.wantPreview = false
			startPreview()
		end
		show:step(math.min(dt, 0.1))
		if preview and show.mode == "aim" then
			if show.returned then
				preview = false
			elseif show.clock >= Config.PREVIEW_CLICK_AT then
				show:throw()
			end
		end
		show.returned = false
	end)
	task.spawn(function()
		show.world:build()
	end)
	Director.show = show
	return show
end

return Director
