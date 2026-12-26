-- R6-proportioned avatar: black outfit, square white hands, shaggy hair, two horns.
-- The back view was traced from throw-hud.png; P(u, v) takes coordinates of that tracing.
local Workspace = game:GetService("Workspace")
local Config = require(script.Parent.Config)
local Kit = require(script.Parent.Kit)
local Vessel = require(script.Parent.Vessel)
local hex = Color3.fromHex
local V = Vector3.new

local Avatar = {}
Avatar.__index = Avatar
Avatar.HOME = CFrame.new(-3.05, 0, 4.88)
local HAND = hex("C3E6FD")

-- The point at depth z (in avatar space) that the opening camera sees at that pixel, so
-- every layer keeps the traced outline no matter how far back it sits.
local FOCAL = Config.DESIGN.Y / 2 / math.tan(math.rad(Config.OPENING_FOV) / 2)
local function P(u: number, v: number, z: number): Vector3
	local cam = Config.OPENING_CAMERA
	local d = cam:VectorToWorldSpace(V((395 + u / 6 - Config.DESIGN.X / 2) / FOCAL, (Config.DESIGN.Y / 2 - 240 - v / 6) / FOCAL, -1))
	local w = cam.Position + d * ((Avatar.HOME.Position.Z + z - cam.Position.Z) / d.Z)
	return w - Avatar.HOME.Position
end

-- limb -> pivot in body space
local PIVOT = {
	root = V(0, 0, 0),
	torso = V(0, 2, 0),
	head = V(0, 4, 0),
	armL = V(-1.5, 3.6, 0),
	armR = V(1.5, 3.6, 0),
	legL = V(-0.5, 2, 0),
	legR = V(0.5, 2, 0),
}

function Avatar.new(parent: any)
	local self = setmetatable({}, Avatar)
	local m = Kit.model("Avatar", parent)
	self.model = m
	self.parts = {}
	local function limb(name: string, build: any)
		local n0 = #m:GetChildren()
		build()
		local all = m:GetChildren()
		for i = n0 + 1, #all do
			table.insert(self.parts, { part = all[i], limb = name, offset = CFrame.new(-PIVOT[name]) * all[i].CFrame, base = all[i].Color, isHand = all[i].Color == HAND })
		end
	end
	local black, black2 = hex("18080F"), hex("120509")
	local hand, sole = HAND, hex("BCD8EE")
	local mark = hex("CFE4FA")
	local function star(x: number, y: number, z: number, k: number, c: Color3)
		for _, q in { { 0, 1 }, { 0, -1 }, { 1, 0 }, { -1, 0 } } do
			local a = V(x + q[1] * k, y + q[2] * k, z)
			local n = V(-q[2], q[1], 0) * (k * 0.17)
			Kit.triangle(m, a, V(x, y, z) + n, V(x, y, z) - n, 0.02, c)
		end
	end
	local function stroke(x0: number, y0: number, x1: number, y1: number, z: number, w: number)
		local a, b = V(x0, y0, z), V(x1, y1, z)
		Kit.block(m, CFrame.new((a + b) / 2) * CFrame.Angles(0, 0, math.atan2(y1 - y0, x1 - x0)), V((b - a).Magnitude, w, 0.02), mark)
	end
	local function script(pts: any)
		for i = 1, #pts - 1 do
			stroke(pts[i][1], pts[i][2], pts[i + 1][1], pts[i + 1][2], 0.5, 0.032 - math.abs(i / #pts - 0.5) * 0.02)
		end
	end
	limb("torso", function()
		Kit.block(m, V(0, 3, 0), V(1.98, 2, 1), black)
		Kit.block(m, V(0, 2.02, 0), V(2, 0.05, 1.02), hex("2A2030"))
		-- teal scarf hanging down the front
		Kit.block(m, V(0.02, 3.86, -0.53), V(0.62, 0.2, 0.08), hex("35C6D6"))
		Kit.block(m, CFrame.new(0.06, 3.32, -0.54) * CFrame.Angles(0, 0, 0.06), V(0.4, 1, 0.05), hex("35C6D6"))
		Kit.block(m, CFrame.new(0.05, 3.46, -0.57) * CFrame.Angles(0, 0, 0.5), V(0.4, 0.07, 0.02), hex("241A4A"))
		Kit.block(m, CFrame.new(0.05, 3.3, -0.57) * CFrame.Angles(0, 0, -0.5), V(0.38, 0.06, 0.02), hex("241A4A"))
	end)
	for _, s in { { "legL", -0.5 }, { "legR", 0.5 } } do
		limb(s[1], function()
			Kit.block(m, V(s[2], 1.07, 0), V(0.985, 1.86, 0.99), black2)
			Kit.block(m, V(s[2], 0.07, 0), V(0.955, 0.14, 0.99), sole)
			if s[2] < 0 then
				star(-0.68, 1.62, 0.5, 0.14, mark)
				script({ { -0.81, 1.59 }, { -0.68, 1.64 }, { -0.54, 1.62 }, { -0.48, 1.56 }, { -0.50, 1.47 }, { -0.56, 1.40 }, { -0.60, 1.36 } })
				script({ { -0.48, 1.64 }, { -0.52, 1.51 }, { -0.55, 1.39 }, { -0.54, 1.31 } })
				script({ { -0.32, 1.61 }, { -0.42, 1.51 }, { -0.50, 1.47 }, { -0.42, 1.39 }, { -0.32, 1.31 }, { -0.25, 1.30 } })
			else
				star(0.60, 1.30, 0.5, 0.16, mark)
				script({ { 0.27, 1.57 }, { 0.36, 1.50 }, { 0.48, 1.41 }, { 0.62, 1.32 }, { 0.72, 1.29 } })
				script({ { 0.50, 1.59 }, { 0.43, 1.48 }, { 0.36, 1.37 }, { 0.28, 1.30 } })
				script({ { 0.56, 1.62 }, { 0.58, 1.48 }, { 0.60, 1.30 }, { 0.61, 1.17 } })
				script({ { 0.50, 1.57 }, { 0.62, 1.62 }, { 0.71, 1.57 }, { 0.68, 1.49 }, { 0.58, 1.46 } })
			end
		end)
	end
	for _, s in { { "armL", -1.5 }, { "armR", 1.5 } } do
		limb(s[1], function()
			Kit.block(m, V(s[2], 3.45, 0), V(0.99, 1.1, 0.99), black)
			Kit.block(m, V(s[2], 4, 0), V(0.985, 0.012, 0.985), Kit.top(hex("1B1C26")))
			Kit.block(m, V(s[2], 2.43, 0), V(0.97, 0.94, 0.97), hand)
		end)
	end
	limb("head", function()
		local hair, hair2, blue = hex("12060D"), hex("10050B"), hex("101F40")
		Kit.block(m, V(0, 4.62, -0.05), V(1.15, 1.15, 1.1), hair)
		Kit.ball(m, V(-0.12, 4.66, 0.02), 1.5, hair)
		-- the fringe hides the face
		Kit.ball(m, V(-0.06, 4.62, -0.26), 1.3, hair2)
		for i = 0, 6 do
			local u = -0.62 + i * 0.18
			Kit.triangle(m, V(u - 0.2, 4.9, -0.8 + math.abs(u) * 0.2), V(u + 0.2, 4.9, -0.8 + math.abs(u) * 0.2), V(u * 1.12 + (i % 2) * 0.06, 3.9 - (i % 3) * 0.12, -0.78 + math.abs(u) * 0.2), 0.06, if i % 2 == 0 then hair else hex("1A0E18"))
		end
		local function fan(z: number, c: Vector3, pts: any, color: Color3, t: number)
			for i = 1, #pts do
				local a, b = pts[i], pts[i % #pts + 1]
				Kit.triangle(m, c, P(a[1], a[2], z), P(b[1], b[2], z), t, color)
			end
		end
		local body = { { 250, 360 }, { 300, 320 }, { 360, 285 }, { 430, 256 }, { 500, 245 }, { 560, 243 }, { 630, 250 }, { 700, 268 }, { 765, 300 }, { 830, 350 }, { 880, 410 }, { 920, 480 }, { 950, 560 }, { 985, 660 }, { 1005, 760 }, { 985, 870 }, { 905, 960 }, { 850, 1045 }, { 700, 1075 }, { 560, 1050 }, { 420, 1020 }, { 240, 1040 }, { 165, 1010 }, { 165, 850 }, { 160, 700 }, { 175, 560 }, { 205, 450 } }
		fan(0.60, P(560, 650, 0.72), body, hair, 0.1)
		local mid = {}
		for i, q in body do
			mid[i] = { 585 + (q[1] - 585) * 0.93, 640 + (math.min(q[2], 980) - 640) * 0.95 }
		end
		fan(0.28, P(560, 650, 0.3), mid, hair2, 0.3)
		fan(-0.2, P(560, 650, -0.2), mid, hair2, 0.3)
		-- lower tier falling over the back
		fan(0.62, P(520, 1180, 0.66), { { 190, 1000 }, { 860, 1000 }, { 838, 1140 }, { 800, 1080 }, { 740, 1210 }, { 700, 1240 }, { 750, 1330 }, { 760, 1500 }, { 660, 1330 }, { 600, 1420 }, { 540, 1340 }, { 470, 1450 }, { 400, 1350 }, { 320, 1400 }, { 280, 1290 }, { 210, 1320 }, { 215, 1150 } }, hair2, 0.08)
		-- Loose strands laid over the mass. Q uses a finer tracing of the reference; each strand
		-- fades from the hair colour into navy and back, which reads as the soft sheen.
		local dark, navy = hex("11060D"), hex("0F2348")
		local function strand(pts: any, z: number)
			for i = 1, #pts - 1 do
				local p0, p1 = pts[i], pts[i + 1]
				local dx, dy = p1[1] - p0[1], p1[2] - p0[2]
				local len = math.sqrt(dx * dx + dy * dy)
				local nx, ny = -dy / len, dx / len
				local steps = if math.abs(p0[4] - p1[4]) > 0.4 then 5 elseif p0[4] ~= p1[4] then 2 else 1
				for k = 0, steps - 1 do
					local t0, t1 = k / steps, (k + 1) / steps
					local function at(t: number, sgn: number): Vector3
						local w = (p0[3] + (p1[3] - p0[3]) * t) / 2 * sgn
						return P((p0[1] + dx * t + nx * w) * 1.2, (p0[2] + dy * t + ny * w) * 1.2, z)
					end
					local mix = p0[4] + (p1[4] - p0[4]) * (t0 + t1) / 2
					local col = dark:Lerp(navy, mix)
					if p0[5] then
						col = dark:Lerp(hex("343848"), mix)
					end
					if p1[3] < 1 and k == steps - 1 then
						Kit.triangle(m, at(t0, -1), at(t0, 1), at(1, 0), 0.03, col)
					else
						Kit.quad(m, at(t0, -1), at(t0, 1), at(t1, 1), at(t1, -1), 0.03, col)
					end
				end
			end
		end
		local jr = Random.new(5)
		-- { u, v, width, how blue }
		local function curtain(u0: number, u1: number, n: number, lean: number, v0: number, v1: number, tip: number, z: number, peak: number)
			for i = 0, n - 1 do
				local t = (i + 0.5) / n
				local u = u0 + (u1 - u0) * t
				local w = (u1 - u0) / n * 1.25
				local pk = peak * jr:NextNumber(0.62, 1)
				local top = v0 + jr:NextNumber(-18, 26)
				strand({
					{ u, top, w * 0.9, 0 },
					{ u + lean * 0.35, v0 + (v1 - v0) * jr:NextNumber(0.42, 0.62), w, pk },
					{ u + lean * 0.8, v1, w * 0.85, pk * 0.9 },
					{ u + lean + jr:NextNumber(-6, 6), v1 + tip * jr:NextNumber(0.6, 1.1), 0.5, pk * 0.35 },
				}, z + (i % 3) * 0.008)
			end
		end
		curtain(208, 326, 6, -4, 590, 770, 60, 0.735, 0.9)
		curtain(330, 455, 6, 26, 590, 745, 60, 0.735, 0.85)
		curtain(500, 568, 4, 4, 660, 860, 70, 0.73, 0.8)
		curtain(572, 752, 9, 2, 640, 800, 45, 0.72, 0.85)
		curtain(132, 192, 4, -10, 640, 820, 60, 0.70, 0.7)
		curtain(702, 738, 2, 8, 500, 610, 50, 0.72, 0.6)
		curtain(168, 330, 7, -4, 995, 1110, 80, 0.715, 0.85)
		curtain(345, 470, 6, 6, 995, 1130, 110, 0.715, 0.85)
		curtain(470, 540, 3, 30, 1000, 1090, 60, 0.71, 0.75)
		strand({ { 440, 1100, 26, 0.8 }, { 455, 1230, 14, 0.5 }, { 482, 1345, 0.5, 0.1 } }, 0.74)
		strand({ { 520, 1080, 26, 0.8 }, { 566, 1180, 18, 0.5 }, { 626, 1272, 0.5, 0.9, true } }, 0.735)
		strand({ { 590, 960, 14, 0.2, true }, { 640, 1040, 10, 0.7, true }, { 682, 1100, 0.5, 0.8 } }, 0.73)
		strand({ { 610, 1060, 16, 0.3, true }, { 650, 1110, 12, 0.6, true }, { 702, 1182, 0.5, 0.8 } }, 0.725)
		strand({ { 676, 840, 44, 0.7, true }, { 684, 890, 26, 0.9, true }, { 697, 946, 0.5, 0.8 } }, 0.735)
		-- grey sheen fanning out from the crown
		for i, q in { { 235, 335, 46, 0.55 }, { 300, 350, 52, 0.8 }, { 372, 352, 46, 0.95 }, { 432, 362, 50, 1 }, { 520, 352, 46, 0.8 }, { 578, 356, 40, 0.6 }, { 622, 372, 34, 0.4 } } do
			local mu, mv = 470 + (q[1] - 470) * 0.55, 205 + (q[2] - 205) * 0.34
			strand({ { 470 + (q[1] - 470) * 0.12, 207, 8, 0.5 * q[4], true }, { mu, mv, q[3] * 0.62, q[4], true }, { q[1] + (470 - q[1]) * 0.06, q[2] * 0.93, q[3], 0.45 * q[4], true }, { q[1], q[2] + 50, q[3] * 0.8, 0, true } }, 0.70 + (i % 2) * 0.012)
		end
		-- flicks and side strands
		local function spike(a: any, b: any, c: any, z: number, color: Color3?)
			Kit.triangle(m, P(a[1], a[2], z), P(b[1], b[2], z), P(c[1], c[2], z), 0.07, color or hair)
		end
		spike({ 160, 560 }, { 95, 603 }, { 170, 612 }, 0.5)
		spike({ 150, 590 }, { 64, 704 }, { 180, 690 }, 0.52)
		spike({ 132, 670 }, { 178, 740 }, { 85, 905 }, 0.55)
		spike({ 132, 740 }, { 108, 860 }, { 0, 972 }, 0.55)
		spike({ 170, 780 }, { 172, 880 }, { 80, 948 }, 0.5)
		spike({ 740, 292 }, { 925, 303 }, { 850, 350 }, 0.5)
		spike({ 840, 340 }, { 880, 330 }, { 925, 303 }, 0.48)
		spike({ 850, 370 }, { 905, 455 }, { 1020, 476 }, 0.52)
		spike({ 880, 410 }, { 915, 470 }, { 1020, 476 }, 0.5)
		spike({ 950, 600 }, { 1068, 845 }, { 985, 760 }, 0.5)
		spike({ 930, 700 }, { 1010, 975 }, { 945, 850 }, 0.55)
		spike({ 745, 290 }, { 830, 330 }, { 925, 303 }, 0.5, hex("1C1C28"))
		spike({ 985, 740 }, { 1090, 890 }, { 1000, 830 }, 0.48)
		-- shag around the whole head so it holds up from other angles
		local rng = Random.new(11)
		for i = 0, 19 do
			local a = math.pi * (0.62 + 1.76 * i / 19) + math.pi / 2
			local d = V(math.cos(a), 0, math.sin(a) * 0.86)
			local n = V(-d.Z, 0, d.X)
			local y = 4.95 + rng:NextNumber(-0.1, 0.2)
			local base = V(-0.1, y, 0) + d * 0.6
			local low = if d.Z < -0.3 then 4.05 else 3.75
			local tip = V(-0.1, low + rng:NextNumber(-0.15, 0.2), 0) + d * rng:NextNumber(0.72, 0.84)
			Kit.triangle(m, base + n * 0.24, base - n * 0.24, tip, 0.1, if i % 3 == 0 then blue else hair)
		end
		Kit.triangle(m, V(-0.75, 5.1, -0.55), V(0.2, 5.25, -0.6), V(-0.35, 4.5, -0.68), 0.08, hair)
		Kit.triangle(m, V(0.75, 5.1, -0.55), V(-0.1, 5.25, -0.6), V(0.42, 4.5, -0.68), 0.08, hair)
		-- horns
		local function horn(outer: any, inner: any)
			for i = 1, #outer - 1 do
				local t = 0.30 * (1 - (i - 1) / (#outer - 1)) + 0.04
				local a, b, c, d = outer[i], outer[i + 1], inner[i + 1], inner[i]
				Kit.quad(m, P(a[1], a[2], 0), P(b[1], b[2], 0), P(c[1], c[2], 0), P(d[1], d[2], 0), t, hex("14070C"))
			end
		end
		horn({ { 410, 270 }, { 388, 215 }, { 340, 165 }, { 280, 122 }, { 200, 90 }, { 110, 73 }, { 36, 71 } }, { { 335, 310 }, { 312, 255 }, { 275, 212 }, { 228, 165 }, { 168, 116 }, { 100, 86 }, { 36, 74 } })
		horn({ { 745, 300 }, { 735, 230 }, { 735, 170 }, { 755, 115 }, { 800, 76 }, { 860, 58 }, { 955, 55 } }, { { 838, 305 }, { 815, 230 }, { 800, 170 }, { 808, 125 }, { 835, 95 }, { 880, 73 }, { 955, 58 } })
	end)
	-- the two gold glints beside the hand
	self.glints = {}
	for i, q in { { 552, 500, 0.12 }, { 592, 494, 0.10 } } do
		local n0 = #m:GetChildren()
		star(0, 0, 0, q[3], hex("FFF0A8"))
		local all = m:GetChildren()
		local g = { parts = {}, offsets = {}, at = P((q[1] - 395) * 6, (q[2] - 240) * 6, 0.56), phase = i * 0.7 }
		for k = n0 + 1, #all do
			all[k].Material = Enum.Material.Neon
			table.insert(g.parts, all[k])
			table.insert(g.offsets, all[k].CFrame)
		end
		self.glints[i] = g
	end
	self.item = Vessel.new(parent, 0.9, "HeldItem")
	self.pose = {}
	return self
end

-- Pose angles in radians: { torso, head, armL, armR, legL, legR } each { x, y, z }.
function Avatar:set(root: CFrame, pose: any?, itemInHand: boolean?)
	pose = pose or {}
	local function rot(n: string): CFrame
		local a = pose[n]
		return if a then CFrame.Angles(a[1], a[2] or 0, a[3] or 0) else CFrame.new()
	end
	local cf = {}
	cf.root = root
	cf.torso = root * CFrame.new(PIVOT.torso) * rot("torso")
	local onTorso = cf.torso * CFrame.new(-PIVOT.torso)
	cf.head = onTorso * CFrame.new(PIVOT.head) * rot("head")
	cf.armL = onTorso * CFrame.new(PIVOT.armL) * rot("armL")
	cf.armR = onTorso * CFrame.new(PIVOT.armR) * rot("armR")
	cf.legL = root * CFrame.new(PIVOT.legL) * rot("legL")
	cf.legR = root * CFrame.new(PIVOT.legR) * rot("legR")
	self.limbs = cf
	local parts, cfs = {}, {}
	for _, p in self.parts do
		table.insert(parts, p.part)
		table.insert(cfs, cf[p.limb] * p.offset)
	end
	if itemInHand ~= false then
		-- hangs just under the right hand, as in the reference
		self.item:place(cf.armR * CFrame.new(0.06, -2.27, 0.22), parts, cfs)
	end
	for _, g in self.glints do
		for i, p in g.parts do
			table.insert(parts, p)
			table.insert(cfs, root * CFrame.new(g.at) * g.offsets[i])
		end
	end
	Workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end
-- Glints wink in and out while the item is held.
function Avatar:twinkle(t: number, on: boolean)
	for _, g in self.glints do
		local a = if on and self.shown ~= false and (t + g.phase) % 2.2 < 1.5 then 0 else 1
		if g.alpha ~= a then
			g.alpha = a
			for _, p in g.parts do
				p.Transparency = a
			end
		end
	end
end
-- 0 = plain hands, 1 = white-hot. Only touches the parts when the level changes.
function Avatar:setGlow(a: number)
	a = math.floor(a * 6 + 0.5) / 6
	if self.glow == a then
		return
	end
	self.glow = a
	for _, p in self.parts do
		if p.isHand then
			p.part.Material = if a > 0.4 then Enum.Material.Neon else Enum.Material.SmoothPlastic
			p.part.Color = p.base:Lerp(Color3.new(1, 1, 1), a)
		else
			-- the rest picks up some of the light, so the dark clothes keep their shape
			p.part.Color = p.base:Lerp(hex("5E6A5C"), a * 0.34)
		end
	end
end
function Avatar:setVisible(v: boolean)
	if self.shown == v then
		return
	end
	self.shown = v
	for _, p in self.parts do
		p.part.Transparency = if v then 0 else 1
	end
	if not v then
		self.item:setVisible(false)
	end
end

return Avatar
