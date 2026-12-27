-- The giant that turns out to be standing over the kingdom: a dark, blocky horned aurochs
-- with hot pink armour. Same coordinates as Kingdom, so its legs straddle the city.
local Kit = require(script.Parent.Kit)
local Stage = require(script.Parent.Stage)
local hex = Color3.fromHex
local V = Vector3.new
local NEON = Enum.Material.Neon
local side = Kit.side

local Aurochs = {}
Aurochs.__index = Aurochs

function Aurochs.new(parent: any, origin: CFrame, scale: number)
	local m = Kit.model("CrownbreakerAurochs", parent)
	-- placed so that the legs, the nose ring and the flank disc land where the recording has them
	local S = Stage.new(m, origin * CFrame.new(V(302, -53, -52) * scale), scale * 1.61)
	local hide, hide2, hide3 = side(hex("22429E")), side(hex("1C388C")), side(hex("2C50B0"))
	local iron, iron2 = side(hex("6E84C0")), side(hex("8C9ED0"))
	local pink, pale = hex("F23CC4"), hex("FFC4EC")
	local CX = -156

	-- jagged ring of flame-shaped plates
	local function crown(b: Vector3, r: number, h: number, spike: number)
		local n = 14
		for i = 0, n - 1 do
			local a = i / n * math.pi * 2
			local d = V(math.cos(a), 0, math.sin(a))
			local t = V(-math.sin(a), 0, math.cos(a))
			local w = r * math.tan(math.pi / n)
			S:block(CFrame.lookAt(b + d * r + V(0, h / 2, 0), b + d * r * 2 + V(0, h / 2, 0)), V(w * 2.05, h, 14), pink, NEON)
			local p = b + d * (r + 3) + V(0, h, 0)
			local up = spike * (0.55 + 0.45 * ((i * 5) % 3) / 2)
			S:tri(p - t * w, p + t * w * 0.4, p + V(0, up, 0) - t * w * 0.5 + d * 10, 14, pink, NEON)
		end
	end
	local function leg(x: number, z: number, armoured: boolean)
		local b = V(x, 0, z)
		S:post(b, 66, 268, hide2)
		S:at(b + V(0, 0, -96), 150, 54, 120, hide2)
		crown(b + V(0, 60, 0), 140, 66, 46)
		S:post(b + V(0, 60, 0), 330, 240, hide)
		for i, y in { 290, 340 } do
			S:post(b + V(0, y, 0), 38, 318 - i * 8, if i == 1 then iron else iron2)
			S:post(b + V(0, y + 38, 0), 8, 300, hide2)
		end
		-- upper leg
		S:at(b + V(0, 384, 0), 250, 210, 270, if armoured then pink else hide, if armoured then NEON else nil)
		if not armoured then
			for i = -2, 2 do
				S:tri(b + V(-127, 384, i * 50 - 25), b + V(-127, 384, i * 50 + 25), b + V(-127, 430 + (i % 2) * 40, i * 50), 10, pink, NEON)
			end
		end
	end
	leg(CX - 242, 800, true)
	leg(CX + 212, 800, false)
	leg(CX - 242, 1565, false)
	leg(CX + 212, 1565, false)

	-- trunk
	S:box(CX - 345, 540, 660, CX + 345, 930, 1720, hide)
	S:box(CX - 260, 470, 760, CX + 260, 540, 1640, hide2)
	S:box(CX - 290, 900, 600, CX + 290, 1030, 1180, hide3)
	S:box(CX - 260, 900, 1180, CX + 260, 990, 1690, hide3)
	S:box(CX - 300, 560, 1680, CX + 300, 860, 1760, hide2)
	S:limb(V(CX, 840, 1740), V(CX, 420, 1850), 50, hide2)
	S:at(V(CX, 330, 1855), 90, 110, 90, pink, NEON)
	-- ridge of spines
	for i = 0, 8 do
		local z = 660 + i * 118
		local h = 110 + (i % 3) * 34
		for q = -1, 1 do
			local x = CX + q * 150
			local y = if z < 1180 then 1030 else 990
			S:tri(V(x, y, z - 34), V(x, y, z + 34), V(x + q * 20, y + h - math.abs(q) * 24, z + 46), 30, hide2)
		end
	end

	-- flowing armour over the near shoulder and flank
	for _, s in { -1, 1 } do
		local X = CX + s * 351
		local function slab(z0: number, y0: number, z1: number, y1: number, c: Color3, neon: boolean, t: number)
			S:box(X, y0, z0, X + s * t, y1, z1, c, if neon then NEON else nil)
		end
		slab(690, 520, 910, 700, pink, true, 20)
		slab(720, 700, 860, 790, pink, true, 18)
		slab(640, 770, 800, 820, pink, true, 16)
		S:tri(V(X, 700, 690), V(X, 700, 730), V(X, 790, 720), 30, pink, NEON)
		S:tri(V(X, 700, 910), V(X, 700, 850), V(X, 800, 860), 30, pink, NEON)
		-- bands of darker plating round it
		for i = 0, 3 do
			S:block(CFrame.new(X + s * 6, 850 - i * 62, 1070 + i * 30) * CFrame.Angles(0.22 + i * 0.05, 0, 0), V(24, 16, 360 - i * 30), iron)
		end
		S:disc(CFrame.new(X + s * 8, 826, 1387), 24, 176, pink, NEON)
		S:disc(CFrame.new(X + s * 18, 826, 1387), 24, 104, pale, NEON)
		S:disc(CFrame.new(X + s * 4, 826, 1387), 24, 210, iron)
		for i = 0, 2 do
			S:disc(CFrame.new(X + s * 6, 640, 1080 + i * 130), 22, 44, pink, NEON)
		end
	end

	-- neck and head
	S:box(CX - 250, 560, 420, CX + 250, 980, 690, hide3)
	S:box(CX - 206, 540, 80, CX + 206, 850, 470, hide)
	S:box(CX - 176, 850, 110, CX + 176, 896, 440, hide2)
	S:box(CX - 190, 700, 44, CX + 190, 850, 90, hide3)
	-- muzzle
	S:box(CX - 214, 500, 48, CX + 214, 690, 250, pink, NEON)
	S:box(CX - 212, 540, 250, CX + 212, 640, 300, pink, NEON)
	S:box(CX - 170, 464, 70, CX + 170, 502, 240, pink, NEON)
	S:box(CX - 218, 676, 42, CX + 218, 712, 230, hide2)
	for s = -1, 1, 2 do
		S:box(CX + s * 50, 590, 40, CX + s * 112, 640, 50, hide2)
		S:box(CX + s * 150, 740, 36, CX + s * 194, 780, 46, pale, NEON)
		-- cheek plate: white frame, pink field, white bar
		local X = CX + s * 212
		local cf = CFrame.new(X, 768, 196) * CFrame.Angles(0.14, 0, 0)
		S:block(cf, V(16, 150, 236), pale, NEON)
		S:block(cf * CFrame.new(s * 6, 0, 8), V(16, 108, 176), pink, NEON)
		S:block(cf * CFrame.new(s * 10, 14, -24), V(16, 80, 26), pale, NEON)
		S:block(CFrame.new(CX + s * 270, 820, 420) * CFrame.Angles(0, 0, s * -0.4), V(150, 44, 80), hide2)
		-- horns: out, forward and up
		local pts = { V(180, 850, 260), V(320, 880, 210), V(396, 950, 120), V(420, 1060, 40), V(392, 1180, 6), V(340, 1280, 0) }
		for i = 1, #pts - 1 do
			local a, b = pts[i], pts[i + 1]
			S:limb(V(CX + s * a.X, a.Y, a.Z), V(CX + s * b.X, b.Y, b.Z), 108 - i * 17, if i % 2 == 0 then iron else hide2)
			if i <= 3 then
				S:block(CFrame.lookAt(V(CX + s * b.X, b.Y, b.Z), V(CX + s * a.X, a.Y, a.Z)), V(112 - i * 17, 112 - i * 17, 18), pink, NEON)
			end
		end
	end
	-- nose ring
	for i = 0, 11 do
		local a, b = i / 12 * math.pi * 2, (i + 1) / 12 * math.pi * 2
		S:limb(V(CX + math.sin(a) * 66, 496 + math.cos(a) * 66, 26), V(CX + math.sin(b) * 66, 496 + math.cos(b) * 66, 26), 24, iron2)
	end

	local h = Instance.new("Highlight")
	h.Name = "Outline"
	h.FillTransparency = 1
	h.OutlineColor = Color3.new(0, 0, 0)
	h.OutlineTransparency = 0
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = m
	h.Enabled = false
	h.Parent = m
	m.Parent = nil -- it only walks on once the camera has pulled back
	return setmetatable({ model = m, outline = h, parent = parent }, Aurochs)
end
function Aurochs:show(v: boolean)
	self.outline.Enabled = v
	self.model.Parent = if v then self.parent else nil
end

return Aurochs
