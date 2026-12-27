-- The buildings, climbs and markers of the twelve worlds. One big place to walk into per world,
-- the course or stage of its challenge, a portal, and the gate you come in by.
local Kit = require(script.Parent.Kit)
local Stage = require(script.Parent.Stage)
local Props = require(script.Parent.Props)
local Sign = require(script.Parent.Sign)
local Foods = require(script.Parent.Foods)
local Data = require(script.Parent.Data)
local Rules = require(script.Parent.Rules)
local Layout = require(script.Parent.Layout)
local Zones = require(script.Parent.Zones)
local Config = require(script.Parent.Config)
local hex = Color3.fromHex
local V = Vector3.new
local NEON = Enum.Material.Neon
local L, R, FY, LEDGE = Config.LEFT_X, Config.RIGHT_X, Config.FLOOR_Y, Config.LEDGE

local Landmarks = {}
local function c(h: string): Color3
	return Kit.side(hex(h))
end
local function pick(i: number, a: Color3, b: Color3): Color3
	return if i % 2 == 0 then a else b
end

-- Every building is drawn with +z towards the lane and x along the valley; there is room for
-- x -24 to 24 and z -16 to 16. S is solid, F is leaves, light and paint.
local BUILD: { [number]: any } = {}

BUILD[1] = function(S: any, F: any) -- a hollow oak with a tree house
	local b1, b2 = c("8E4530"), c("7A3826")
	-- the trunk is a ring of eight slabs with a doorway towards the lane
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local cf = CFrame.Angles(0, a, 0)
		if i == 0 then
			S:block(cf * CFrame.new(0, 15.5, 7), V(5.9, 17, 1.6), b1)
		else
			S:block(cf * CFrame.new(0, 12, 7), V(5.9, 24, 1.6), pick(i, b1, b2))
			S:block(cf * CFrame.new(0, 0.8, 8.4), V(3, 1.6, 2.4), b2)
		end
	end
	S:box(-5.4, 0, -5.4, 5.4, 0.3, 5.4, Kit.top(hex("A85A36")))
	for s = -1, 1, 2 do
		S:box(s * 3, 0, 6.2, s * 3.7, 7.4, 8.2, c("C97A5C"))
	end
	S:box(-3.7, 6.6, 6.2, 3.7, 7.4, 8.2, c("C97A5C"))
	F:block(V(-3, 4, -5.6), V(1.2, 1.6, 0.6), hex("FFE45C"), NEON)
	F:block(V(3, 4, -5.6), V(1.2, 1.6, 0.6), hex("FFE45C"), NEON)
	-- plank stairs wind up to the deck
	for i = 0, 13 do
		local a = 0.75 + i * 0.36
		S:block(CFrame.new(0, 1 + i * 1.22, 0) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, 10.4), V(4.6, 0.5, 5), pick(i, c("C88A4C"), c("B87A40")))
		F:block(CFrame.new(0, 3 + i * 1.22, 0) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, 12.7), V(0.5, 4, 0.5), b2)
	end
	local deck, deck2 = Kit.top(hex("C88A4C")), Kit.top(hex("B87A40"))
	for i = 0, 7 do
		local x = -12 + i * 3
		S:box(x, 17, -12, x + 3, 17.8, if i >= 5 then 2 else 12, pick(i, deck, deck2))
	end
	for i = 0, 6 do
		S:box(-12, 17.8, -12 + i * 4, -11.4, 20.6, -11.4 + i * 4, b2)
		if i < 5 then
			S:box(11.4, 17.8, -12 + i * 3, 12, 20.6, -11.4 + i * 3, b2)
		end
		S:box(-12 + i * 3.9, 17.8, -12, -11.4 + i * 3.9, 20.6, -11.4, b2)
	end
	S:box(-12, 20.4, -12, -11.4, 21, 12.6, c("C97A5C"))
	S:box(-12, 20.4, -12, 12, 21, -11.4, c("C97A5C"))
	S:box(11.4, 20.4, -12, 12, 21, 1, c("C97A5C"))
	-- the crown
	local leaf, leaf2 = c("35B41E"), c("45C828")
	for _, q in { { 0, 26, 0, 22, 8, 18 }, { -9, 28, 3, 14, 8, 14 }, { 10, 29, -2, 14, 8, 15 }, { 0, 34, 0, 20, 7, 16 }, { 3, 40, 1, 12, 5, 11 }, { -13, 23, -5, 7, 5, 8 }, { 14, 24, -8, 7, 5, 7 } } do
		F:at(V(q[1], q[2], q[3]), q[4], q[5], q[6], if q[1] >= 0 then leaf else leaf2)
	end
	for i = -1, 1 do
		F:block(V(i * 8, 25, 9.6), V(1.6, 1.6, 1.6), c("E8302A"))
	end
end

BUILD[2] = function(S: any, F: any) -- pride rock and a baobab village
	local r1, r2 = c("C88A4C"), c("B4763C")
	for i, q in { { -22, -15, -2, 13, 4 }, { -20, -14, -4, 10, 9 }, { -19, -13, -5, 6, 14 }, { -18, -12, -7, 2, 19 } } do
		S:box(q[1], 0, q[2], q[3], q[5], q[4], pick(i, r1, r2))
		F:box(q[1] + 0.4, q[5], q[2] + 0.4, q[3] - 0.4, q[5] + 0.1, q[4] - 0.4, Kit.top(hex("E0A458")))
	end
	-- the overhang, and the steps round the side
	S:block(CFrame.new(-12.5, 20, 6) * CFrame.Angles(-0.18, 0, 0), V(8, 2.4, 18), r1)
	S:block(CFrame.new(-12.5, 22.3, 13.4) * CFrame.Angles(-0.18, 0, 0), V(5, 1.4, 4), r2)
	for i = 0, 12 do
		S:box(-2, 0, -14 + i * 1.7, 1.6, 1.4 * (i + 1), -12.3 + i * 1.7, pick(i, r1, r2))
	end
	S:box(-6, 17, 6, 1.6, 18.2, 10.6, r2)
	-- the baobab
	local bark = c("A87858")
	for i = 0, 3 do
		S:block(CFrame.new(13, 3 + i * 4.6, -6) * CFrame.Angles(0, i * 0.5, 0), V(8 - i * 1.1, 4.7, 8 - i * 1.1), pick(i, bark, c("98694C")))
	end
	for i, a in { 0.3, 1.6, 2.9, 4.2, 5.4 } do
		local tip = V(13 + math.cos(a) * 8, 23 + (i % 2) * 1.6, -6 + math.sin(a) * 6)
		F:limb(V(13, 17, -6), tip, 1.4, bark)
		F:at(tip, 9, 2.4, 8, pick(i, c("8CB83C"), c("A4C848")))
	end
	-- two round huts
	for _, q in { { 8, 8 }, { 20, 9 } } do
		S:ring(V(q[1], 0, q[2]), 8, 4.2, 0, 4.2, 5, 0.7, function(i) return if i == 0 then hex("4A2A18") else pick(i, c("E0A868"), c("D09858")) end)
		for i = 0, 3 do
			S:at(V(q[1], 5 + i * 1.5, q[2]), 10.6 - i * 2.6, 1.5, 10.6 - i * 2.6, pick(i, c("D8B04C"), c("C49A3C")))
		end
	end
end

local function obelisk(S: any, b: Vector3, h: number, a: Color3, d: Color3)
	S:at(b, 4.4, 1.6, 4.4, d)
	S:at(b, 2.8, h, 2.8, a)
	S:at(b + V(0, h, 0), 2, 1.4, 2, d)
	S:block(b + V(0, h + 1.9, 0), V(1.1, 1.1, 1.1), hex("FFD23A"), NEON)
end
BUILD[3] = function(S: any, F: any) -- a sunken tomb and an oasis
	local s1, s2 = c("E2B878"), c("D0A060")
	S:box(-23, 0, -14, 1, 1.4, 10, s1)
	-- tomb: thick walls, a doorway to the lane, a dark hall with a gold coffin
	S:box(-22, 1.4, -13, -20, 13, 7, s2)
	S:box(-2, 1.4, -13, 0, 13, 7, s2)
	S:box(-22, 1.4, -13, 0, 13, -11, s1)
	S:box(-22, 1.4, 5, -14, 13, 7, s1)
	S:box(-8, 1.4, 5, 0, 13, 7, s1)
	S:box(-14, 9, 5, -8, 13, 7, s2)
	S:box(-23, 13, -14, 1, 15, 8, s1)
	S:box(-20, 15, -11, -2, 17, 5, s2)
	S:box(-17, 17, -8, -5, 19, 2, s1)
	S:box(-13.4, 1.4, -8, -8.6, 3.4, -1, c("F4C430"))
	S:box(-13, 3.4, -7.6, -9, 4.2, -1.4, c("2A6AC8"))
	S:block(V(-11, 4.4, -2.6), V(2, 0.8, 2), c("F4C430"))
	for _, x in { -18.4, -3.6 } do
		F:block(V(x, 6, -10.8), V(1, 1.6, 0.5), hex("FFB03A"), NEON)
		F:block(V(x, 6, 7.2), V(1, 1.6, 0.5), hex("FFB03A"), NEON)
	end
	for i, col in { "2A9AC8", "C8402C", "F4C430", "2A9AC8", "C8402C" } do
		F:block(V(-20 + i * 3, 11, 7.1), V(1.6, 1.6, 0.2), c(col))
	end
	for i = 0, 1 do
		S:box(-14.6 - i, 0, 10, -7.4 + i, 1.4 - i * 0.7, 11.4 + i * 1.4, s2)
	end
	obelisk(S, V(-22, 0, 13), 15, s1, s2)
	obelisk(S, V(-1, 0, 13), 15, s1, s2)
	-- oasis
	F:box(6, 0, -10, 23, 0.3, 6, c("C8A05C"))
	F:box(8, 0.3, -8, 21, 0.44, 4, hex("3CB8F0"))
	F:box(10, 0.44, -6, 19, 0.5, 2, hex("6CD4FF"))
	for i, q in { { 6, -9 }, { 22, 5 }, { 21, -10 }, { 7, 6 } } do
		S:at(V(q[1], 0, q[2]), 2.4, 1.4, 2, s2)
		if i <= 2 then
			S:at(V(q[1], 0, q[2]), 1.4, 13, 1.4, c("8E6A4C"))
			for k = 0, 5 do
				local a = k * 1.047
				F:block(CFrame.new(q[1], 13, q[2]) * CFrame.Angles(0, a, 0) * CFrame.Angles(-0.35, 0, 0) * CFrame.new(0, 0, -3), V(1.8, 0.4, 6.4), pick(k, c("4CB83C"), c("6CC848")))
			end
			F:block(V(q[1] + 0.8, 12.2, q[2]), V(1.1, 1.1, 1.1), c("7A4A2A"))
		end
	end
end

BUILD[4] = function(S: any, F: any) -- a stepped temple with a way through
	local s1, s2, moss = c("7C8C78"), c("6A7A68"), c("3C9A3C")
	for i = 0, 3 do
		local w, h = 23 - i * 4.6, 6
		for s = -1, 1, 2 do
			S:box(s * 3.4, i * h, -15 + i * 2.6, s * w, i * h + h, 13 - i * 3.6, pick(i, s1, s2))
			F:box(s * 3.4, i * h + h, -15 + i * 2.6, s * w, i * h + h + 0.16, 13 - i * 3.6, moss)
		end
		if i > 0 then
			S:box(-3.4, i * h + 1.6, -15 + i * 2.6, 3.4, i * h + h, 13 - i * 3.6, pick(i, s1, s2))
		end
	end
	S:box(-3.4, 6.6, -15, 3.4, 7.6, 13, s2)
	-- steps up both shoulders
	for s = -1, 1, 2 do
		for i = 0, 11 do
			S:box(s * 9, 0, 14 - i * 1, s * 14, 1.5 * (i + 1), 13 - i * 1, pick(i, s2, s1))
		end
	end
	-- the shrine on top, with a face over the passage
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			S:box(sx * 4, 24, -1 + sz * 3.4, sx * 5.6, 31, -1 + sz * 5, s2)
		end
	end
	S:box(-7, 31, -7.4, 7, 33, 5.4, s1)
	S:box(-5, 33, -5.4, 5, 35, 3.4, s2)
	F:block(V(0, 27, -1), V(2.4, 2.4, 2.4), hex("5CF28A"), NEON)
	S:box(-5, 7.8, 9.6, 5, 15.6, 11.4, s1)
	for s = -1, 1, 2 do
		F:block(V(s * 2.2, 12.6, 11.5), V(2, 1.4, 0.3), hex("FFE45C"), NEON)
		F:block(V(s * 2.2, 12.6, 11.7), V(0.7, 1.2, 0.2), c("1C2A1C"))
	end
	F:box(-3, 9, 11.4, 3, 10.4, 11.6, c("1C2A1C"))
	for i = -2, 2 do
		F:block(V(i * 1.2, 9.9, 11.7), V(0.7, 0.9, 0.2), c("F4F0E0"))
	end
	-- vines
	for i = 0, 9 do
		local x = -21 + i * 4.6
		local tier = math.clamp(math.floor((23 - math.abs(x)) / 4.6), 0, 3)
		local h = 3 + (i * 7 % 4)
		F:box(x - 0.6, tier * 6 + 6 - h, 13 - tier * 3.6, x + 0.6, tier * 6 + 6.2, 13.4 - tier * 3.6, pick(i, moss, c("52B84A")))
	end
end

BUILD[5] = function(S: any, F: any) -- a wreck and a lighthouse
	local w1, w2, dark = c("8E5A38"), c("7A4A2E"), c("4A2C1C")
	local H = S:sub(nil, CFrame.new(-9, 1.4, -1) * CFrame.Angles(0, 0.12, 0.1))
	local G = F:sub(nil, CFrame.new(-9, 1.4, -1) * CFrame.Angles(0, 0.12, 0.1))
	-- hull: planks rising to bow and stern, with a hole to climb in by
	for k = 0, 4 do
		local len = 12 + k * 1.2
		local w = 5 + k * 0.7
		for s = -1, 1, 2 do
			if s == 1 and k < 4 then
				H:box(-len, k * 1.9, w - 0.8, -3, k * 1.9 + 1.9, w, pick(k, w1, w2))
				H:box(3, k * 1.9, w - 0.8, len, k * 1.9 + 1.9, w, pick(k, w1, w2))
			else
				H:box(-len, k * 1.9, s * (w - 0.8), len, k * 1.9 + 1.9, s * w, pick(k, w1, w2))
			end
		end
		H:box(-len - 0.8, k * 1.9, -w, -len, k * 1.9 + 1.9, w, pick(k, w2, w1))
		H:box(len, k * 1.9, -w * 0.6, len + 2.4, k * 1.9 + 1.9, w * 0.6, pick(k, w2, w1))
	end
	H:box(-13, -0.4, -5.4, 13, 0.5, 5.4, dark)
	H:box(-17, 8.4, -7.8, -4, 9.4, 7.8, Kit.top(hex("B07848")))
	H:box(4, 8.4, -7.8, 16, 9.4, 7.8, Kit.top(hex("A06C40")))
	H:box(-17, 9.4, -7.8, -9, 14, -7, w1)
	H:box(-17, 9.4, 7, -9, 14, 7.8, w1)
	H:box(-17, 9.4, -7, -16.2, 14, 7, w1)
	H:box(-17.6, 14, -8.4, -8.6, 15, 8.4, Kit.top(hex("B07848")))
	-- steps inside, from the hold to the deck
	for i = 0, 5 do
		H:box(-3.6 + i * 1.4, 0.4, -5, -2.2 + i * 1.4, 1.8 + i * 1.5, -1, pick(i, w1, w2))
	end
	H:box(-1, 8, -0.9, 1, 28, 0.9, dark)
	G:box(-8, 22, -0.5, 8, 22.8, 0.5, dark)
	for i = 0, 3 do
		G:box(-7, 21.8 - i * 2.8, 0.6, 7 - i * 2, 19.2 - i * 2.8, 0.9, pick(i, c("E8E0CC"), c("C83C3C")))
	end
	G:box(-3, 27, -0.2, 0, 29.4, 0.2, c("20202C"))
	-- lighthouse
	for i = 0, 5 do
		S:ring(V(16, i * 5, 2), 8, 5.2 - i * 0.42, 0, 4.8 - i * 0.42, 5, 1, function() return pick(i, c("F4F6FA"), c("E0402C")) end)
	end
	S:at(V(16, 30, 2), 9, 1, 9, c("2A3048"))
	F:at(V(16, 31, 2), 3.6, 4, 3.6, hex("FFF08A"), NEON)
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			S:at(V(16 + sx * 3, 31, 2 + sz * 3), 0.5, 4, 0.5, c("2A3048"))
		end
	end
	S:cone(V(16, 35, 2), 5.6, 4.6, 8, c("E0402C"))
	S:box(14.6, 0, 6.6, 17.4, 4.6, 7.4, dark)
	for i, q in { { 6, 12 }, { 22, 12 }, { 22, -9 } } do
		S:at(V(q[1], 0, q[2]), 3, 2.6, 3, pick(i, c("C88A4C"), c("A86C38")))
		S:at(V(q[1], 1, q[2]), 3.2, 0.5, 3.2, dark)
	end
end

BUILD[6] = function(S: any, F: any) -- an ice castle you can walk through
	local i1, i2, snow, glow = c("9CD8F4"), c("7CC4EC"), c("F4FAFF"), hex("9CECFF")
	for _, q in { { -19, -11 }, { 5, -11 }, { -19, 9 }, { 5, 9 } } do
		S:at(V(q[1], 0, q[2]), 7, 20, 7, i1)
		for k = 0, 2 do
			S:at(V(q[1], 5 + k * 5.4, q[2]), 7.4, 1, 7.4, i2)
		end
		S:at(V(q[1], 20, q[2]), 8.4, 1.4, 8.4, snow)
		S:cone(V(q[1], 21.4, q[2]), 4.8, 10, 6, function(i) return pick(i, c("4C9CE8"), c("3C84D4")) end)
		F:block(V(q[1], 32, q[2]), V(1, 1, 1), glow, NEON)
	end
	S:box(-19, 0, -14, 5, 13, -10, i2)
	S:box(-22, 0, -11, -18, 13, 9, i2)
	S:box(4, 0, -11, 8, 13, 9, i2)
	S:box(-19, 0, 7, -11, 13, 11, i2)
	S:box(-3, 0, 7, 5, 13, 11, i2)
	S:box(-11, 9, 7, -3, 13, 11, i1)
	for i = 0, 5 do
		S:box(-17.6 + i * 4, 13, 9.6, -15.6 + i * 4, 15, 11, snow)
	end
	S:box(-18, 0, -10, 4, 0.4, 7, Kit.top(hex("C8ECFF")))
	-- throne
	S:box(-10, 0.4, -9.6, -4, 1.8, -4, snow)
	S:box(-9, 1.8, -9.4, -5, 4, -6, i1)
	S:box(-9, 4, -9.8, -5, 11, -8.6, i2)
	F:block(CFrame.new(-7, 12, -9.2) * CFrame.Angles(0, 0, 0.785), V(2, 2, 1), glow, NEON)
	for s = -1, 1, 2 do
		F:block(V(-7 + s * 7, 6, -9.8), V(1, 2, 0.6), glow, NEON)
	end
	-- igloo and a snowman
	for k = 0, 3 do
		S:ring(V(17, 0, -6), 10, 6.4 - k * k * 0.5, k * 1.8, 6.4 - (k + 1) ^ 2 * 0.5, k * 1.8 + 1.8, 0.9, function(i) return if i == 0 and k < 2 then hex("2A4A6A") else pick(i + k, snow, c("D8E8F4")) end)
	end
	S:at(V(17, 6.6, -6), 4, 0.8, 4, snow)
	S:at(V(18, 0, 9), 5, 4, 5, snow)
	S:at(V(18, 4, 9), 3.8, 3.2, 3.8, snow)
	S:at(V(18, 7.2, 9), 2.8, 2.6, 2.8, snow)
	F:block(V(18, 8.4, 10.8), V(0.5, 0.5, 1.4), c("F88A24"))
	for s = -1, 1, 2 do
		F:block(V(18 + s * 0.6, 9, 10.5), V(0.4, 0.5, 0.2), c("17131C"))
	end
	F:at(V(18, 9.8, 9), 3.6, 0.5, 3.6, c("20202C"))
	F:at(V(18, 10.3, 9), 2.2, 2, 2.2, c("20202C"))
end

BUILD[7] = function(S: any, F: any) -- a volcano with a cave under it
	local d1, d2 = c("3A2A4E"), c("4A3460")
	local lava = hex("FF7A1C")
	-- cave: two flanks, a back and a lintel
	for i = 0, 8 do
		local w = 23 - i * 2.05
		local y0, y1 = i * 4, i * 4 + 4
		local z0, z1 = -15 + i * 1.1, 14 - i * 1.5
		if i < 2 then
			S:box(-w, y0, z0, -5, y1, z1, pick(i, d1, d2))
			S:box(5, y0, z0, w, y1, z1, pick(i, d1, d2))
			S:box(-5, y0, z0, 5, y1, -8, pick(i, d1, d2))
		else
			S:box(-w, y0, z0, w, y1, z1, pick(i, d1, d2))
		end
	end
	F:box(-5, 34.6, -5, 5, 36.4, 1, lava, NEON)
	F:box(-3, 36.2, -4, 3, 37, 0, hex("FFC23A"), NEON)
	-- lava runs down the steps
	for _, q in { { -9, 2.4 }, { 11, 2 }, { 2, 1.6 } } do
		for i = 2, 8 do
			local z1 = 14 - i * 1.5
			if math.abs(q[1]) < 22 - i * 2.05 then
				F:box(q[1] - q[2], i * 4, z1, q[1] + q[2], i * 4 + 4.1, z1 + 0.3, pick(i, lava, hex("FF9A2C")), NEON)
				F:box(q[1] - q[2], i * 4 + 4, z1 - 1.5, q[1] + q[2], i * 4 + 4.3, z1 + 0.3, hex("FFB03A"), NEON)
			end
		end
	end
	F:box(-4.4, 0, -7.9, 4.4, 7.6, -7.4, hex("FF5A1C"), NEON)
	F:box(-5, 0, -8, 5, 0.3, 12, c("2A1E3A"))
	for s = -1, 1, 2 do
		S:at(V(s * 7, 0, 15), 2.4, 6, 2.4, d1)
		F:at(V(s * 7, 6, 15), 1.6, 2, 1.6, hex("FFC23A"), NEON)
	end
end

BUILD[8] = function(S: any, F: any) -- a colonnaded temple with a statue
	local w, g, gold = c("F0F4F6"), c("D4DCE2"), c("F4C430")
	for i = 0, 2 do
		S:box(-22 + i * 1.4, i * 1.2, -15 + i * 1.2, 22 - i * 1.4, i * 1.2 + 1.2, 15 - i * 1.4, pick(i, g, w))
	end
	local function column(x: number, z: number)
		S:at(V(x, 3.6, z), 3.4, 1.2, 3.4, g)
		S:post(V(x, 4.8, z), 14, 2.4, w)
		for k = 0, 3 do
			F:post(V(x, 6.6 + k * 3.4, z), 0.5, 2.7, g)
		end
		S:at(V(x, 18.8, z), 3.4, 1.2, 3.4, g)
	end
	for i = 0, 5 do
		column(-17 + i * 6.8, 9.4)
		column(-17 + i * 6.8, -11)
	end
	S:box(-20, 20, -13.4, 20, 23, 11.8, w)
	S:box(-20.8, 23, -14.2, 20.8, 24, 12.6, gold)
	for i = 0, 4 do
		S:box(-19 + i * 3.8, 24 + i * 1.8, -13, 19 - i * 3.8, 25.8 + i * 1.8, 11.4, pick(i, w, g))
	end
	F:block(CFrame.new(0, 27, 11.7) * CFrame.Angles(0, 0, 0.785), V(3, 3, 0.4), hex("5CF2F0"), NEON)
	-- a golden discus thrower, with a carrot
	S:at(V(0, 3.6, -3), 6, 2.4, 6, g)
	for s = -1, 1, 2 do
		S:at(V(s * 0.8, 6, -3), 1.2, 3, 1.4, gold)
	end
	S:at(V(0, 9, -3), 3, 3.4, 1.8, gold)
	S:at(V(0, 12.6, -3), 1.8, 1.8, 1.8, gold)
	S:block(CFrame.new(2.2, 13, -3) * CFrame.Angles(0, 0, -0.4), V(1.1, 4, 1.2), gold)
	S:block(CFrame.new(-2.2, 10, -2.4) * CFrame.Angles(-0.6, 0, -0.3), V(1.1, 3.6, 1.2), gold)
	Foods.draw(F:sub(nil, CFrame.new(3, 14.4, -3)), "carrot")
end

local RAINBOW = { "F03A5A", "FF8A2C", "FFD83A", "5CE84C", "3CC8F8", "6A6CF8", "C45CF8" }
BUILD[9] = function(S: any, F: any) -- a cloud palace under a rainbow
	local w, w2, pink, gold = c("F6E8FF"), c("DCC4F8"), c("FF8AD8"), c("FFD23A")
	for _, q in { { 0, 0, 44, 1.6, 26 }, { -12, -8, 16, 2.6, 10 }, { 12, -9, 18, 2.6, 10 } } do
		S:at(V(q[1], 0, q[2]), q[3], q[4], q[5], w)
	end
	S:at(V(0, 0, 13.6), 14, 0.8, 2.4, w)
	S:box(-14, 1.6, -11, 14, 15, -8, w2)
	S:box(-14, 1.6, -8, -11, 15, 6, w2)
	S:box(11, 1.6, -8, 14, 15, 6, w2)
	S:box(-14, 1.6, 4, -4, 15, 7, w2)
	S:box(4, 1.6, 4, 14, 15, 7, w2)
	S:box(-4, 10, 4, 4, 15, 7, w)
	S:box(-15, 15, -12, 15, 16.4, 8, pink)
	for _, q in { { -14, -10 }, { 14, -10 }, { -14, 6 }, { 14, 6 } } do
		S:post(V(q[1], 1.6, q[2]), 20, 6, w)
		F:post(V(q[1], 12, q[2]), 1, 6.4, gold)
		S:cone(V(q[1], 21.6, q[2]), 4.6, 9, 8, function(i) return pick(i, pink, c("F06CC4")) end)
		F:block(V(q[1], 31, q[2]), V(1, 1, 1), hex("FFE45C"), NEON)
	end
	S:at(V(0, 16.4, -2), 12, 7, 10, w2)
	S:cone(V(0, 23.4, -2), 8, 9, 4, function(i) return pick(i, c("8A6CF8"), c("7A5CE8")) end)
	F:box(-1.6, 18, 3, 1.6, 21.6, 3.3, hex("FFF08A"), NEON)
	-- the rainbow, end to end over the palace
	for k, h in RAINBOW do
		local r = 24 - k * 0.9
		for i = 0, 15 do
			local a = (i + 0.5) / 16 * math.pi
			F:block(CFrame.new(math.cos(a) * r, 6 + math.sin(a) * r * 1.15, -13.5) * CFrame.Angles(0, 0, a), V(0.96, r * 0.215, 1.2), hex(h), NEON)
		end
	end
	for _, q in { { -8, -4 }, { 8, -4 } } do
		F:block(V(q[1], 8, q[2]), V(1.2, 2, 1.2), hex("FF9AE4"), NEON)
	end
end

BUILD[10] = function(S: any, F: any) -- reactor hall and a cooling tower
	local d1, d2, yellow, toxic = c("4A5C84"), c("3C4C70"), c("F0D21C"), hex("5CF03C")
	S:box(-23, 0, -14, 3, 0.8, 11, c("6C7CA0"))
	S:box(-22, 0.8, -13, -20, 14, 9, d1)
	S:box(0, 0.8, -13, 2, 14, 9, d1)
	S:box(-22, 0.8, -13, 2, 14, -11, d2)
	S:box(-22, 0.8, 7, -14.5, 14, 9, d1)
	S:box(-5.5, 0.8, 7, 2, 14, 9, d1)
	S:box(-14.5, 10, 7, -5.5, 14, 9, d2)
	S:box(-23, 14, -14, 3, 15.6, 10, c("2C3A60"))
	for i = 0, 8 do
		F:block(CFrame.new(-14 + i, 9.4, 9.1) * CFrame.Angles(0, 0, 0.5), V(0.6, 1.4, 0.2), pick(i, yellow, c("1C1C26")))
	end
	-- the core
	S:post(V(-10, 0.8, -4), 1.4, 9, c("2C3A60"))
	F:post(V(-10, 2.2, -4), 7.6, 6, toxic, NEON)
	S:post(V(-10, 9.8, -4), 1.6, 8, c("2C3A60"))
	for i = 0, 5 do
		local a = i * 1.047
		S:at(V(-10 + math.cos(a) * 3.8, 2.2, -4 + math.sin(a) * 3.8), 0.8, 7.6, 0.8, yellow)
	end
	for i = 0, 2 do
		S:at(V(-19, 0.8, -8 + i * 5), 1.6, 5, 3, c("C4CEE0"))
		F:block(V(-18.1, 4.4, -8 + i * 5), V(0.2, 1.2, 2.2), pick(i, toxic, hex("FFC83C")), NEON)
	end
	-- cooling tower with a gap to walk in by
	local shade = function(i) return pick(i, c("C4CEE0"), c("B4C0D6")) end
	for i = 0, 11 do
		local a = (i + 0.5) / 12 * math.pi * 2
		if i ~= 11 and i ~= 0 then
			S:block(CFrame.new(14, 5, -3) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, 8.6) * CFrame.Angles(-0.12, 0, 0), V(4.8, 10.4, 0.9), shade(i))
		end
	end
	S:ring(V(14, 0, -3), 12, 8, 10, 6.4, 20, 0.9, shade)
	S:ring(V(14, 0, -3), 12, 6.4, 20, 6.8, 26, 0.9, function() return c("C81E7C") end)
	S:ring(V(14, 0, -3), 12, 6.8, 26, 7.6, 32, 0.9, shade)
	F:at(V(14, 0, -3), 9, 0.4, 9, toxic, NEON)
	for i, q in { { 6, 13 }, { 10, 12 }, { 20, 13 }, { 22, 10 } } do
		S:post(V(q[1], 0, q[2]), 3.6, 2.4, pick(i, c("E8C022"), c("5CB83C")))
		F:post(V(q[1], 1.3, q[2]), 0.8, 2.5, c("22222C"))
	end
end

BUILD[11] = function(S: any, F: any) -- the big top, with a ring and a cage inside
	local red, white, gold = c("C2185A"), c("E4E0F8"), c("DDB23A")
	local C = V(-7, 0, -1)
	for i = 0, 13 do
		local a = i / 14 * math.pi * 2
		if i ~= 0 and i ~= 1 and i ~= 13 then
			S:block(CFrame.new(C) * CFrame.Angles(0, a, 0) * CFrame.new(0, 6, 14), V(6.4, 12, 0.7), pick(i, red, white))
		end
	end
	F:cone(C + V(0, 11.6, 0), 16.4, 13, 14, function(i) return pick(i, red, white) end)
	for i = 0, 13 do
		local a = (i + 0.5) / 14 * math.pi * 2
		F:block(CFrame.new(C) * CFrame.Angles(0, a, 0) * CFrame.new(0, 11.4, 14.6), V(4, 1.8, 0.4), pick(i, gold, c("6A34C8")))
	end
	F:at(C + V(0, 24, 0), 0.5, 5, 0.5, gold)
	F:block(C + V(1.6, 28, 0), V(3, 1.8, 0.3), c("38A8D8"))
	S:ring(C, 12, 8.4, 0, 8.4, 1.6, 1.2, function(i) return pick(i, gold, red) end)
	F:post(C, 0.3, 16, c("E0B878"))
	S:post(C, 2.4, 5, c("4A2AA0"))
	F:post(C + V(0, 1.9, 0), 0.5, 5.2, gold)
	-- a small carousel next door
	local K = V(17, 0, -4)
	S:post(K, 1, 12, c("4A2AA0"))
	S:post(K, 11, 1.6, gold)
	for i = 0, 5 do
		local a = i * 1.047
		local p = K + V(math.cos(a) * 4.4, 0, math.sin(a) * 4.4)
		F:at(p + V(0, 1, 0), 0.4, 9, 0.4, gold)
		S:block(CFrame.new(p + V(0, 3.4 + (i % 2), 0)) * CFrame.Angles(0, -a, 0), V(1.2, 1.4, 2.8), pick(i, white, c("F07AC0")))
		F:block(CFrame.new(p + V(0, 4.4 + (i % 2), 0)) * CFrame.Angles(0, -a, 0) * CFrame.new(0, 0.4, -1.4), V(0.9, 1.6, 0.9), pick(i, white, c("F07AC0")))
	end
	F:cone(K + V(0, 10, 0), 7, 4.6, 12, function(i) return pick(i, white, red) end)
	for i = 0, 7 do
		F:block(V(-18 + i * 5.6, 13 + (i % 2), 15), V(0.8, 0.8, 0.8), pick(i, hex("FFF08A"), hex("FF7AD0")), NEON)
	end
end

BUILD[12] = function(S: any, F: any) end -- the castle itself stands here

---------------------------------------------------------------- challenges
-- The ground where a challenge starts: a gold pad and its board.
local RULE = {
	collect = function(t) return "FIND " .. t.count .. " " .. string.upper(t.what) end,
	climb = function() return "REACH THE TOP" end,
	lift = function(t) return "NEEDS " .. Rules.short(t.strength) .. " STRENGTH" end,
	target = function(t) return "HIT THE TARGET" end,
}
local function trial(H: any, F: any, i: number)
	local t = Data.TRIALS[i]
	local site = Layout.SITES[i]
	local b = site.start
	for k = 0, 11 do
		local a = k / 12 * math.pi * 2
		Kit.block(F, CFrame.new(b + V(0, 0.16, 0)) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, 4.6), V(2.5, 0.32, 1), Kit.top(hex(if k % 2 == 0 then "F8D028" else "F09A1C")))
	end
	-- the board faces up the valley and towards the middle, where you come from
	local cf = CFrame.new(b + V(0, 0, -6.4)) * CFrame.Angles(0, math.pi, 0)
	if site.course then
		-- beside the way to the first stone, turned towards the pad
		local side = if i == 9 then -1 else 1
		cf = CFrame.new(b + V(side * 8.6, 0, -3.6)) * CFrame.Angles(0, math.pi - side * 0.7, 0)
	end
	Sign.post(H, cf, 13, 6.4, 3, hex("4A34C8"), {
		{ t.title, if #t.title > 15 then 1.3 else 1.7, hex("FFE45C") },
		{ RULE[t.kind](t), 1.05 },
		{ if t.time then "IN " .. t.time .. " SECONDS" else (if t.grade >= 19 then "PERFECT THROW" elseif t.grade >= 14 then "GREAT THROW" else "GOOD THROW"), 1.05, hex("8AF05C") },
	})
	if t.kind == "lift" then
		-- the stone
		local col = hex(if i == 2 then "B4763C" else "9CD8F4")
		Kit.block(H, CFrame.new(site.stand + V(-4, 3, -7)) * CFrame.Angles(0.1, 0.5, 0.06), V(8, 6, 7), Kit.side(col))
		Kit.block(H, CFrame.new(site.stand + V(-1, 1.6, -4)) * CFrame.Angles(0, 0.2, 0.1), V(4, 3.4, 4), Kit.side(Kit.scale(col, 0.84)))
	end
end

-- The three climbs over stones and the pyramid.
local function climb(H: any, F: any, i: number)
	local site = Layout.SITES[i]
	if site.pyramid then
		local s1, s2 = hex("E8C07C"), hex("D4A45C")
		for k = 0, 7 do
			local w = 33 - k * 3.7
			local y = site.pyramid.Y + k * 3.2
			Kit.block(H, V(site.pyramid.X, y + 1.6, site.pyramid.Z), V(w, 3.2, w * 1.3), Kit.side(if k % 2 == 0 then s1 else s2))
			Kit.block(F, V(site.pyramid.X, y + 3.24, site.pyramid.Z), V(w - 0.5, 0.1, w * 1.3 - 0.5), Kit.top(Kit.scale(s1, 1.06)))
			-- courses of single stones on the faces you climb
			for q = 0, math.floor(w / 4) - 1 do
				if (q + k) % 2 == 0 then
					local x = site.pyramid.X - w / 2 + 0.4 + q * 4
					Kit.box(F, x, y + 0.4, site.pyramid.Z + w * 0.65 + 0.06, x + 3.2, y + 2.7, site.pyramid.Z + w * 0.65, Kit.side(Kit.scale(s2, 0.9)))
				end
			end
		end
	end
	for k, q in site.course or {} do
		local s, p = q.size, q.at
		if i == 4 then
			-- giant leaves on bamboo
			Kit.block(H, p - V(0, 0.5, 0), V(s, 1, s), Kit.top(hex(if k % 2 == 0 then "38C44C" else "52D85A")))
			Kit.block(F, p + V(0, 0.03, 0), V(s, 0.1, 0.6), Kit.top(hex("2C9A3C")))
			for r = 1, math.floor((p.Y - 26) / 6) do
				Kit.post(F, V(p.X, p.Y - 1 - r * 6, p.Z), 5.8, 1.3, Kit.side(hex(if r % 2 == 0 then "7CB83C" else "6CA834")))
			end
		elseif i == 7 then
			-- basalt columns out of the lava
			local low = if p.X - s / 2 > L then FY else 25
			Kit.post(H, V(p.X, low, p.Z), p.Y - low, s, Kit.side(hex(if k % 2 == 0 then "4A3460" else "3A2A4E")))
			Kit.post(F, V(p.X, p.Y, p.Z), 0.12, s * 0.8, Kit.top(hex("6A5480")))
			Kit.post(F, V(p.X, p.Y - 1.2, p.Z), 0.5, s + 0.3, hex("FF8A2C"), NEON)
		else
			-- clouds with a stripe of the rainbow each
			Kit.block(H, p - V(0, 0.8, 0), V(s, 1.6, s), Kit.top(hex("F6F0FF")))
			Kit.block(F, p - V(s * 0.36, 1.3, 0), V(s * 0.6, 1.8, s * 0.8), Kit.side(hex("E0D0F8")))
			Kit.block(F, p + V(0, 0.04, 0), V(s * 0.9, 0.12, s * 0.9), Kit.top(hex(RAINBOW[k % 7 + 1])))
		end
	end
	if i == 7 then
		-- the lava lake under it
		local q = Layout.LAVA
		Kit.box(F, q.x0, FY, Layout.z(7, q.d0), q.x1, FY + 0.5, Layout.z(7, q.d1), hex("FF6A1C"), NEON)
		for k = 0, 15 do
			local x, z = q.x0 + 1 + (k * 11 % 24), Layout.z(7, q.d0 + 3 + (k * 29 % 76))
			Kit.box(F, x, FY + 0.5, z, x + 4, FY + 0.6, z - 5, hex(if k % 2 == 0 then "FFA03A" else "FF8424"), NEON)
		end
		-- a kerb of dark rock round it
		for k = 0, 10 do
			local z = Layout.z(7, q.d0 + 4 + k * 7.7)
			Kit.box(F, q.x1 - 0.6, FY, z - 3.4, q.x1 + 2 + (k % 2) * 0.8, FY + 1.2 + (k * 7 % 3) * 0.4, z + 3.4, Kit.side(hex(if k % 2 == 0 then "4A3460" else "3A2A4E")))
		end
	end
end

local function target(F: any, i: number)
	local site, t = Layout.SITES[i], Data.TRIALS[i]
	if not site.target then
		return
	end
	local b = site.target + V(0, 0.1, 0)
	local colors = if i == 5 then { "2A6CE0", "4CB0F8", "2A6CE0", "8AE0FF", "FFFFFF" } elseif i == 11 then { "E8EAF8", "E02C4C", "E8EAF8", "E02C4C", "FFD23A" } else { "3A24C0", "F4C430", "3A24C0", "F4C430", "FFF4C0" }
	local r = if i == 12 then 30 else t.radius
	for k, h in colors do
		Kit.post(F, b + V(0, (k - 1) * 0.08, 0), 0.14 + k * 0.02, r * 2 * (1 - (k - 1) / 5), Kit.top(hex(h)))
	end
	if i == 5 then
		-- arms of the whirlpool
		for arm = 0, 2 do
			for k = 0, 8 do
				local a = arm * 2.094 + k * 0.42
				local d = r * (0.95 - k * 0.095)
				Kit.block(F, CFrame.new(b + V(math.cos(a) * d, 0.62, math.sin(a) * d)) * CFrame.Angles(0, -a + 0.4, 0), V(1.4, 0.16, d * 0.42), Kit.top(hex("D8F4FF")))
			end
		end
	end
end

---------------------------------------------------------------- gates and portals
-- Pillars where one world meets the next.
local function gate(H: any, F: any, i: number)
	local z = Layout.z(i, 0)
	local pal = Zones[i].pal
	local a, b = pal.upper[1], pal.lip[2]
	if i == #Data.WORLDS then
		a, b = hex("8078D0"), hex("F4C430")
	end
	for s = -1, 1, 2 do
		local x = if s < 0 then L else R
		Kit.box(H, x, FY, z + 2.4, x - s * 5, FY + 26, z - 2.4, Kit.side(a))
		for k = 0, 2 do
			Kit.box(F, x, FY + 5 + k * 7, z + 2.8, x - s * 5.4, FY + 6.6 + k * 7, z - 2.8, Kit.side(b))
		end
		Kit.box(H, x, FY + 26, z + 3.2, x - s * 5.8, FY + 28, z - 3.2, Kit.side(b))
		Kit.block(F, V(x - s * 2.6, FY + 29.6, z), V(3, 3, 3), Zones[i].labelColor, NEON)
	end
end
-- A ring of stone with light in it. The front is +z.
local function portal(H: any, F: any, cf: CFrame, r: number, stone: Color3, trim: Color3, light: Color3)
	for k = 0, 1 do
		Kit.block(H, cf * CFrame.new(0, 0.4 + k * 0.8, 0), V(r * 2 + 5 - k * 2, 0.8, 7 - k * 2), Kit.side(if k == 0 then stone else trim))
	end
	local up = r + 1.8
	for i = 0, 11 do
		local a = (i + 0.5) / 12 * math.pi * 2
		Kit.block(H, cf * CFrame.new(math.cos(a) * r, up + math.sin(a) * r, 0) * CFrame.Angles(0, 0, a), V(1.8, r * 0.56, 2.4), Kit.side(if i % 2 == 0 then stone else Kit.scale(stone, 0.84)))
		if i % 3 == 1 then
			Kit.block(F, cf * CFrame.new(math.cos(a) * r, up + math.sin(a) * r, 0) * CFrame.Angles(0, 0, a), V(1, 1, 2.8), light, NEON)
		end
	end
	Kit.cylinder(F, cf * CFrame.new(0, up, 0) * CFrame.Angles(0, math.pi / 2, 0), 0.5, r * 1.9, light, NEON, 0.15)
	for i = 0, 2 do
		for k = 0, 4 do
			local a = i * 2.094 + k * 0.5
			local d = r * (0.84 - k * 0.15)
			Kit.block(F, cf * CFrame.new(math.cos(a) * d, up + math.sin(a) * d, 0) * CFrame.Angles(0, 0, a + 0.5), V(0.5, r * 0.3, 0.8), Color3.new(1, 1, 1), NEON)
		end
	end
end
Landmarks.portal = portal

-- Everything special about world i. H takes solid pieces, F the rest.
function Landmarks.build(chunks: any, i: number, yield: any)
	local H, F = chunks:into("hard"), chunks:into("look")
	local site = Layout.SITES[i]
	local cf = CFrame.new(site.landmark) * CFrame.Angles(0, -math.pi / 2, 0)
	BUILD[i](Stage.new(H, cf, 1), Stage.new(F, cf, 1))
	yield()
	trial(H, F, i)
	climb(H, F, i)
	target(F, i)
	yield()
	if i > 1 then
		gate(H, F, i)
	end
	local pal = Zones[i].pal
	portal(H, F, CFrame.new(site.portal) * CFrame.Angles(0, 0, 0), 4.6, if i == #Data.WORLDS then hex("B3A966") else pal.upper[2], pal.lip[1], hex("E05CFF"))
	yield()
end

return Landmarks
