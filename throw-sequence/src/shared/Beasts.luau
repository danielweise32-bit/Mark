-- The creatures a throw can bring, built from blocks. Each stands on y = 0 and looks along -Z.
local Kit = require(script.Parent.Kit)
local Stage = require(script.Parent.Stage)
local hex = Color3.fromHex
local V = Vector3.new
local NEON = Enum.Material.Neon

local Beasts = {}
Beasts.__index = Beasts

local INK, WHITE = hex("17131C"), hex("FFFFFF")
local function c(h: string): Color3
	return Kit.side(hex(h))
end

-- A pair of eyes on a face whose surface is at z, looking along -Z.
local function eyes(S: any, x: number, y: number, z: number, s: number, glow: Color3?)
	for q = -1, 1, 2 do
		if glow then
			S:block(V(q * x, y, z - 0.04), V(s * 1.15, s * 0.8, 0.14), glow, NEON)
		else
			S:block(V(q * x, y, z - 0.03), V(s, s * 1.25, 0.14), INK)
			S:block(V(q * x - s * 0.16, y + s * 0.3, z - 0.1), V(s * 0.38, s * 0.38, 0.1), WHITE)
		end
	end
end
-- Body, four legs and a head. Returns the middle of the head, its half depth and the back.
local function quad(S: any, o: any): (Vector3, number, number)
	local w, h, l, leg, lw = o.w, o.h, o.l, o.leg, o.lw
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			local b = V(sx * (w / 2 - lw / 2), 0, sz * (l / 2 - lw / 2 - 0.1))
			S:at(b, lw, leg + 0.1, lw, o.c2)
			S:at(b, lw + 0.12, leg * 0.34, lw + 0.12, o.foot or o.c2)
		end
	end
	S:box(-w / 2, leg, -l / 2, w / 2, leg + h, l / 2, o.c)
	S:box(-w / 2 + 0.2, leg - 0.14, -l / 2 + 0.2, w / 2 - 0.2, leg, l / 2 - 0.2, o.c3 or o.c)
	local hw, hh, hl = o.hw, o.hh, o.hl
	local head = V(0, leg + h + (o.up or 0), -l / 2 - hl * 0.28)
	S:block(head, V(hw, hh, hl), o.head or o.c)
	return head, hl / 2, l / 2
end
local function wing(S: any, s: number, root: Vector3, tip: Vector3, low: Vector3, t: number, a: Color3, b: Color3, mat: any?)
	local function m(p: Vector3): Vector3
		return V(p.X * s, p.Y, p.Z)
	end
	S:tri(m(root), m(tip), m(low), t, a, mat)
	S:tri(m(root), m(low), m(V(low.X * 0.45, low.Y - 0.5, low.Z + 0.35)), t, b, mat)
end
local function antler(S: any, s: number, b: Vector3, k: number, col: Color3)
	local function p(x: number, y: number, z: number): Vector3
		return b + V(s * x, y, z) * k
	end
	S:limb(p(0, 0, 0), p(0.5, 0.9, 0.2), 0.2, col, NEON)
	S:limb(p(0.5, 0.9, 0.2), p(0.9, 2, 0.1), 0.17, col, NEON)
	S:limb(p(0.9, 2, 0.1), p(0.7, 2.9, -0.2), 0.14, col, NEON)
	S:limb(p(0.5, 0.9, 0.2), p(0.2, 1.7, -0.5), 0.14, col, NEON)
	S:limb(p(0.9, 2, 0.1), p(1.6, 2.6, 0.2), 0.13, col, NEON)
	S:limb(p(0.7, 1.45, 0.15), p(1.5, 1.7, 0), 0.13, col, NEON)
end

local BUILD: { [string]: any } = {}

function BUILD.snail(S: any)
	local skin, dark = c("E8C49A"), c("D0A878")
	S:box(-0.9, 0, -2.6, 0.9, 0.7, 2.3, skin)
	S:box(-0.7, 0, 2.3, 0.7, 0.4, 3, dark)
	S:box(-0.75, 0.5, -3, 0.75, 1.9, -1.7, skin)
	eyes(S, 0.4, 1.3, -3, 0.3)
	for q = -1, 1, 2 do
		S:limb(V(q * 0.4, 1.8, -2.5), V(q * 0.6, 3, -2.8), 0.22, dark)
		S:ball(V(q * 0.6, 3.1, -2.8), 0.5, c("F4DCB8"))
	end
	-- shell: rings of pebble grey stepping in to the middle on both sides
	for i, q in { { 3.7, 1.7, "8C9CB4" }, { 2.9, 2, "A9B8CC" }, { 2, 2.3, "7486A2" }, { 1.1, 2.6, "C6D2E0" } } do
		S:disc(CFrame.new(0, 2.3, 0.4 + (i - 1) * 0.08), q[2], q[1], c(q[3]))
	end
	S:block(V(0, 4.05, 0.5), V(1.2, 0.5, 1.2), c("A9B8CC"))
end

function BUILD.bunny(S: any)
	local fur, dark, light = c("C89A6A"), c("A87848"), c("FFF2DE")
	local head, d, back = quad(S, { w = 1.9, h = 1.6, l = 2.6, leg = 0.6, lw = 0.65, hw = 1.8, hh = 1.7, hl = 1.6, up = 0.4, c = fur, c2 = dark, c3 = light, foot = light })
	eyes(S, 0.5, head.Y + 0.15, head.Z - d, 0.34)
	S:block(head + V(0, -0.42, -d), V(0.8, 0.55, 0.35), light)
	S:block(head + V(0, -0.22, -d - 0.2), V(0.28, 0.2, 0.12), c("F07A9A"))
	for q = -1, 1, 2 do
		S:block(CFrame.new(head + V(q * 0.5, 1.7, 0.15)) * CFrame.Angles(0.12, 0, -q * 0.14), V(0.55, 2.2, 0.36), fur)
		S:block(CFrame.new(head + V(q * 0.5, 1.7, 0.02)) * CFrame.Angles(0.12, 0, -q * 0.14), V(0.28, 1.7, 0.3), c("F6A8B8"))
	end
	S:ball(V(0, 1.7, back + 0.25), 1, light)
end

function BUILD.lamb(S: any)
	local wool, wool2, face = c("FFFFFF"), c("E6EEF4"), c("4A4252")
	local head, d, back = quad(S, { w = 2.4, h = 1.9, l = 3, leg = 0.95, lw = 0.6, hw = 1.35, hh = 1.4, hl = 1.4, up = -0.1, c = wool, c2 = face, c3 = wool2, head = face })
	for i = 0, 11 do
		local x, z = (i % 3 - 1) * 0.85, (math.floor(i / 3) - 1.5) * 0.85
		S:ball(V(x, 2.95 + (i % 2) * 0.1, z), 1.2, if i % 2 == 0 then wool else wool2)
	end
	for q = -1, 1, 2 do
		for i = 0, 2 do
			S:ball(V(q * 1.2, 1.7 + (i % 2) * 0.55, (i - 1) * 0.95), 1.1, if i % 2 == 0 then wool2 else wool)
		end
		S:block(CFrame.new(head + V(q * 0.95, 0.15, 0.2)) * CFrame.Angles(0, 0, q * 0.5), V(0.8, 0.3, 0.5), face)
	end
	S:ball(head + V(0, 0.8, 0.15), 1.1, wool)
	eyes(S, 0.36, head.Y, head.Z - d, 0.26)
	S:ball(V(0, 2.3, back + 0.2), 0.8, wool)
	-- four-leaf clover on its brow
	local at = head + V(0, 1.55, -0.1)
	for i = 0, 3 do
		local a = i * math.pi / 2 + math.pi / 4
		S:ball(at + V(math.cos(a) * 0.36, math.sin(a) * 0.36, 0), 0.62, c("4CD028"))
	end
	S:block(at - V(0, 0.6, 0), V(0.14, 0.5, 0.14), c("2F9E1C"))
end

function BUILD.piglet(S: any)
	local pink, dark, mud = c("FF9EB4"), c("F2809C"), c("6E4428")
	local head, d, back = quad(S, { w = 2.3, h = 1.8, l = 3, leg = 0.85, lw = 0.75, hw = 1.9, hh = 1.7, hl = 1.5, up = 0, c = pink, c2 = dark, c3 = dark, foot = mud })
	eyes(S, 0.6, head.Y + 0.3, head.Z - d, 0.3)
	S:block(head + V(0, -0.2, -d - 0.15), V(1, 0.7, 0.4), dark)
	for q = -1, 1, 2 do
		S:block(head + V(q * 0.22, -0.2, -d - 0.36), V(0.18, 0.3, 0.08), c("A83A5C"))
		S:tri(head + V(q * 0.4, 0.8, -0.2), head + V(q * 1, 0.75, -0.1), head + V(q * 0.95, 1.5, -0.45), 0.3, dark)
		-- mud splashed up its sides
		for i = 0, 2 do
			S:block(V(q * 1.16, 1.15 + (i % 2) * 0.3, (i - 1) * 0.9), V(0.1, 0.7, 0.55), mud)
		end
	end
	for i = 0, 4 do
		local a = i * 1.5
		S:block(V(math.sin(a) * 0.25, 2 + math.cos(a) * 0.25, back + 0.12 + i * 0.12), V(0.22, 0.22, 0.2), dark)
	end
end

function BUILD.tortoise(S: any)
	local skin, dark = c("D8C070"), c("B89A4C")
	local head, d = quad(S, { w = 2.7, h = 0.6, l = 3.3, leg = 0.7, lw = 0.95, hw = 1.2, hh = 1.2, hl = 1.6, up = 0.2, c = dark, c2 = skin, c3 = skin, head = skin })
	S:block(head + V(0, 0, 0.1), V(1, 1, 1.8), skin)
	eyes(S, 0.36, head.Y + 0.2, head.Z - d, 0.28)
	-- domed cactus shell in ribs
	for i, q in { { 3.3, 3.7, 0.7, "3E9E3A" }, { 2.8, 3.1, 0.6, "52B848" }, { 2, 2.2, 0.5, "66CC54" } } do
		S:at(V(0, 1.2 + (i - 1) * 0.62, 0.1), q[1], q[3], q[2], c(q[4]))
	end
	for i = 0, 8 do
		local x, z = (i % 3 - 1) * 1.05, (math.floor(i / 3) - 1) * 1.15
		local y = 3.15 - (math.abs(x) + math.abs(z)) * 0.42
		S:tri(V(x - 0.13, y, z + 0.1), V(x + 0.13, y, z + 0.1), V(x, y + 0.6, z + 0.1), 0.18, c("FFF4C0"))
	end
	-- arms and a flower
	S:at(V(0, 2.9, 0.2), 0.8, 1.9, 0.8, c("5CC24C"))
	for q = -1, 1, 2 do
		S:block(V(q * 0.75, 3.7 - q * 0.2, 0.2), V(0.9, 0.5, 0.5), c("52B848"))
		S:at(V(q * 1.1, 3.6 - q * 0.2, 0.2), 0.5, 0.9, 0.5, c("5CC24C"))
	end
	S:ball(V(0, 4.95, 0.2), 0.75, c("FF6CA8"))
	S:ball(V(0, 5.15, 0.2), 0.4, c("FFE45C"))
end

function BUILD.penguin(S: any)
	local coat, coat2, ice = c("2C4C8C"), c("223C74"), hex("8CE8FF")
	S:box(-1.4, 0.35, -1.1, 1.4, 2.7, 1.1, coat)
	S:box(-1.2, 2.7, -1, 1.2, 4.3, 0.95, coat)
	S:box(-1, 0.4, -1.22, 1, 2.6, -1.08, c("FFFFFF"))
	S:box(-0.95, 2.75, -1.1, 0.95, 3.75, -0.98, c("FFFFFF"))
	eyes(S, 0.5, 3.4, -1.1, 0.32)
	S:block(CFrame.new(0, 3, -1.5) * CFrame.Angles(math.rad(-6), 0, 0), V(0.62, 0.36, 1), ice, NEON)
	for q = -1, 1, 2 do
		S:box(q * 0.25, 0, -1.6, q * 1.15, 0.38, 0.2, c("5CB8E8"))
		S:block(CFrame.new(q * 1.65, 1.75, 0) * CFrame.Angles(0, 0, q * 0.32), V(0.32, 2, 1.1), coat2)
		S:tri(V(q * 0.5, 4.3, -0.2), V(q * 0.95, 4.3, 0.3), V(q * 1.05, 5.1, 0.1), 0.3, ice, NEON)
	end
	S:tri(V(-0.3, 4.3, 0), V(0.3, 4.3, 0), V(0, 5.5, 0.1), 0.34, ice, NEON)
	S:box(-0.4, 0.4, 1.1, 0.4, 0.8, 1.6, coat2)
end

function BUILD.panda(S: any)
	local white, black = c("FAFAF6"), c("2C2832")
	local head, d, back = quad(S, { w = 2.7, h = 2.1, l = 3.1, leg = 0.95, lw = 1, hw = 2.3, hh = 2, hl = 1.7, up = 0.25, c = white, c2 = black, c3 = black, head = white })
	S:box(-1.4, 1, -1.3, 1.4, 3.1, -0.5, black)
	for q = -1, 1, 2 do
		S:block(head + V(q * 0.55, 0.12, -d - 0.02), V(0.68, 0.76, 0.14), black)
		S:block(head + V(q * 0.5, 0.2, -d - 0.1), V(0.24, 0.3, 0.1), WHITE)
		S:block(head + V(q * 0.95, 1.15, 0.2), V(0.75, 0.75, 0.45), black)
	end
	S:block(head + V(0, -0.45, -d - 0.12), V(0.9, 0.6, 0.35), c("ECE8E0"))
	S:block(head + V(0, -0.28, -d - 0.32), V(0.36, 0.24, 0.12), black)
	S:ball(V(0, 2.2, back + 0.15), 0.8, black)
	-- bamboo across its mouth
	for i = -3, 3 do
		S:disc(CFrame.new(i * 0.62, head.Y - 0.72, head.Z - d - 0.4), 0.56, 0.36, c(if i % 2 == 0 then "7ED03C" else "62B62C"))
	end
	for q = -1, 1, 2 do
		local b = V(q * 2, head.Y - 0.6, head.Z - d - 0.4)
		S:tri(b, b + V(q * 1.2, 0.8, 0), b + V(q * 0.5, 0.05, 0), 0.12, c("4CC42C"))
		S:tri(b, b + V(q * 0.5, 1.2, 0), b + V(q * 0.1, 0.5, 0), 0.12, c("38AC1E"))
	end
end

function BUILD.bee(S: any)
	local gold, black = c("FFC928"), c("33260F")
	for i = 0, 5 do
		local w = ({ 1.9, 2.4, 2.6, 2.5, 2.1, 1.4 })[i + 1]
		S:box(-w / 2, 2.3 - w / 2, -1.6 + i * 0.62, w / 2, 2.3 + w / 2, -0.98 + i * 0.62, if i % 2 == 0 then gold else black)
	end
	S:tri(V(0, 2.55, 2.1), V(0, 2.05, 2.1), V(0, 2.2, 3.1), 0.4, black)
	S:block(V(0, 2.5, -2.15), V(1.9, 1.8, 1.2), gold)
	eyes(S, 0.52, 2.6, -2.75, 0.42)
	S:block(V(0, 2, -2.78), V(0.5, 0.14, 0.1), black)
	for q = -1, 1, 2 do
		S:limb(V(q * 0.4, 3.3, -2.3), V(q * 0.8, 4.1, -2.9), 0.16, black)
		S:ball(V(q * 0.8, 4.15, -2.9), 0.4, black)
		wing(S, q, V(0.4, 3.4, -0.3), V(3, 4.9, 0.4), V(2.7, 3.3, 1.4), 0.12, c("D6F4FF"), c("B4E4FA"))
		for i = 0, 2 do
			S:limb(V(q * 0.8, 1.4, -0.9 + i * 0.8), V(q * 1.2, 0.3, -1 + i * 0.9), 0.24, black)
		end
	end
	-- crown dripping with honey
	S:block(V(0, 3.6, -2.1), V(1.2, 0.4, 1), hex("FFE45C"), NEON)
	for i = -1, 1 do
		S:tri(V(i * 0.42 - 0.2, 3.8, -2.4), V(i * 0.42 + 0.2, 3.8, -2.4), V(i * 0.46, 4.4, -2.4), 0.3, hex("FFE45C"), NEON)
	end
	for i, y in { 0.5, 0.3, 0.6 } do
		S:block(V((i - 2) * 0.8, 1.15 - y / 2, 0.3 + (i % 2) * 0.5), V(0.36, y + 0.3, 0.36), c("F59A14"))
	end
end

function BUILD.fox(S: any)
	local fur, dark, light = c("F4701E"), c("4A2418"), c("FFF0DC")
	local head, d, back = quad(S, { w = 1.7, h = 1.5, l = 3, leg = 1.35, lw = 0.55, hw = 1.8, hh = 1.5, hl = 1.4, up = 0.35, c = fur, c2 = dark, c3 = light })
	S:block(head + V(0, -0.35, -d - 0.35), V(0.8, 0.6, 0.9), light)
	S:block(head + V(0, -0.15, -d - 0.82), V(0.34, 0.26, 0.14), INK)
	eyes(S, 0.52, head.Y + 0.18, head.Z - d, 0.32)
	for q = -1, 1, 2 do
		S:block(head + V(q * 0.75, -0.35, -d + 0.1), V(0.4, 0.7, 0.5), light)
		S:tri(head + V(q * 0.2, 0.7, 0), head + V(q * 0.95, 0.7, 0), head + V(q * 0.75, 1.75, 0), 0.4, fur)
		S:tri(head + V(q * 0.38, 0.72, -0.18), head + V(q * 0.8, 0.72, -0.18), head + V(q * 0.7, 1.4, -0.18), 0.14, dark)
	end
	S:block(V(0, 2, -1.52), V(1.1, 1, 0.2), light)
	-- burning tail
	local pts = { V(0, 2.4, back), V(0, 2.9, back + 1), V(0, 3.8, back + 1.6), V(0, 4.8, back + 1.5) }
	S:limb(pts[1], pts[2], 0.7, fur)
	S:limb(pts[2], pts[3], 1, hex("FF8A1E"), NEON)
	S:limb(pts[3], pts[4], 0.8, hex("FFC23A"), NEON)
	for i, q in { { 0.5, 3.4, 1.3 }, { -0.55, 3.9, 1.7 }, { 0.35, 4.6, 1.8 }, { 0, 5.1, 1.4 } } do
		local b = V(q[1], q[2], back + q[3])
		S:tri(b - V(0.3, 0, 0), b + V(0.3, 0, 0), b + V(q[1] * 0.4, 1, 0.2), 0.36, hex(if i % 2 == 0 then "FFE45C" else "FF6A1E"), NEON)
	end
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			S:at(V(sx * 0.58, 0, sz * 1.13), 0.75, 0.24, 0.75, hex("FF8A1E"), NEON)
		end
	end
end

function BUILD.owl(S: any)
	local coat, dark, light, bolt = c("4C6AB8"), c("34488C"), c("C4D8F8"), hex("FFF05C")
	S:box(-1.5, 0.5, -1.1, 1.5, 3.1, 1.1, coat)
	S:box(-1.65, 3.1, -1.2, 1.65, 4.9, 1.1, coat)
	for i = 0, 2 do
		for k = -1, 1 do
			S:block(V(k * 0.7 + (i % 2) * 0.2 - 0.1, 0.95 + i * 0.7, -1.16), V(0.6, 0.5, 0.14), if (i + k) % 2 == 0 then light else c("9CB8EC"))
		end
	end
	for q = -1, 1, 2 do
		S:disc(CFrame.new(q * 0.72, 4.05, -1.24) * CFrame.Angles(0, math.pi / 2, 0), 0.16, 1.35, light)
		S:disc(CFrame.new(q * 0.72, 4.05, -1.32) * CFrame.Angles(0, math.pi / 2, 0), 0.16, 0.95, bolt, NEON)
		S:disc(CFrame.new(q * 0.72, 4.05, -1.4) * CFrame.Angles(0, math.pi / 2, 0), 0.16, 0.5, INK)
		S:tri(V(q * 0.5, 4.8, -0.6), V(q * 1.6, 4.8, -0.4), V(q * 1.7, 6, -0.5), 0.4, dark)
		wing(S, q, V(1.4, 3.2, 0), V(4.4, 5.2, 0.5), V(3.7, 2.7, 0.7), 0.34, coat, dark)
		S:tri(V(q * 2.6, 2.95, 0.6), V(q * 3.7, 2.7, 0.7), V(q * 3.1, 1.6, 0.7), 0.3, light)
		-- a bolt down each wing
		S:block(CFrame.new(q * 2.5, 3.85, 0.05) * CFrame.Angles(0, 0, q * 0.9), V(0.24, 1, 0.3), bolt, NEON)
		S:block(CFrame.new(q * 2.95, 3.6, 0.05) * CFrame.Angles(0, 0, -q * 0.5), V(0.24, 0.8, 0.3), bolt, NEON)
		S:block(CFrame.new(q * 3.35, 3.7, 0.1) * CFrame.Angles(0, 0, q * 0.9), V(0.24, 0.9, 0.3), bolt, NEON)
		S:box(q * 0.3, 0, -1.3, q * 1.1, 0.5, 0.1, c("F2A02A"))
	end
	S:tri(V(-0.3, 3.75, -1.35), V(0.3, 3.75, -1.35), V(0, 3.1, -1.55), 0.4, c("F2A02A"))
	S:box(-0.9, 0.7, 1.1, 0.9, 1.4, 2, dark)
end

function BUILD.crab(S: any)
	local red, dark, light = c("F24A3A"), c("C42E28"), c("FF9A7C")
	S:box(-2, 1.1, -1.3, 2, 2.4, 1.2, red)
	S:box(-1.6, 2.4, -1, 1.6, 2.9, 0.9, light)
	S:box(-1.7, 0.8, -1.1, 1.7, 1.1, 1, dark)
	for q = -1, 1, 2 do
		S:limb(V(q * 0.6, 2.7, -0.9), V(q * 0.7, 3.8, -1.1), 0.3, red)
		S:ball(V(q * 0.7, 4.1, -1.1), 0.9, WHITE)
		S:ball(V(q * 0.7, 4.15, -1.38), 0.5, INK)
		for i = 0, 2 do
			S:limb(V(q * 1.8, 1.5, -0.6 + i * 0.8), V(q * 3, 1.8, -0.8 + i * 1), 0.36, dark)
			S:limb(V(q * 3, 1.8, -0.8 + i * 1), V(q * 3.3, 0, -0.9 + i * 1.1), 0.3, red)
		end
		-- claws
		S:limb(V(q * 1.8, 1.8, -1), V(q * 2.6, 2.1, -2.1), 0.6, dark)
		S:block(CFrame.new(q * 2.5, 2.5, -2.8) * CFrame.Angles(0.2, q * 0.25, 0), V(1.3, 1.5, 1.4), red)
		S:tri(V(q * 1.95, 2.9, -3.3), V(q * 1.95, 2.2, -3.3), V(q * 2, 2.9, -4.6), 0.7, light)
		S:tri(V(q * 2.9, 2.9, -3.3), V(q * 2.9, 2.2, -3.3), V(q * 2.5, 2.6, -4.5), 0.6, light)
	end
	S:block(V(0, 1.6, -1.34), V(1, 0.16, 0.1), INK)
	-- coral growing on its back
	for i, q in { { -1, 0.2, "FF7AC8" }, { 0.1, 0.4, "FFB03C" }, { 1.1, 0.1, "B45CF0" } } do
		local b, k = V(q[1], 2.8, q[2]), c(q[3])
		S:limb(b, b + V(0.1, 1.2 + i % 2 * 0.4, 0), 0.36, k)
		S:limb(b + V(0, 0.6, 0), b + V(0.5, 1.4, 0.1), 0.28, k)
		S:limb(b + V(0, 0.5, 0), b + V(-0.5, 1.1, -0.1), 0.26, k)
	end
end

function BUILD.toad(S: any)
	local skin, dark, light, slime = c("5AC832"), c("3C9A24"), c("DCF08C"), hex("C8FF3C")
	S:box(-1.8, 0.5, -1.6, 1.8, 2.5, 1.7, skin)
	S:box(-1.6, 0.4, -1.75, 1.6, 1.5, -1.5, light)
	S:box(-2, 1.9, -2.1, 2, 2.9, 0.2, skin)
	S:box(-1.85, 1.6, -2, 1.85, 1.9, -0.4, INK)
	S:box(-1.85, 1.2, -2.05, 1.85, 1.6, -0.4, light)
	for q = -1, 1, 2 do
		S:ball(V(q * 1.15, 3.1, -1.2), 1.4, skin)
		S:block(V(q * 1.15, 3.2, -1.86), V(0.75, 0.5, 0.2), slime, NEON)
		S:block(V(q * 1.15, 3.2, -1.95), V(0.2, 0.5, 0.14), INK)
		S:box(q * 1.5, 0, 0, q * 2.7, 1.8, 1.8, dark)
		S:box(q * 1.6, 0, -0.9, q * 3, 0.36, 0.9, dark)
		S:limb(V(q * 1.4, 1.3, -1.4), V(q * 1.9, 0.1, -2), 0.6, dark)
		S:box(q * 1.4, 0, -2.6, q * 2.4, 0.3, -1.7, dark)
	end
	for _, q in { { -0.9, 2.55, 0.9, 0.9 }, { 0.8, 2.6, 1.1, 0.75 }, { 0, 2.95, -0.4, 0.8 }, { -1.1, 2.9, -0.4, 0.5 }, { 1.85, 1.9, 0.8, 0.7 }, { -1.85, 1.6, 1, 0.8 } } do
		S:ball(V(q[1], q[2], q[3]), q[4], slime, NEON)
	end
	S:block(V(0.5, 1, -2.1), V(0.7, 0.16, 0.5), c("F0508C"))
	S:block(V(0.5, 0.6, -2.3), V(0.6, 0.9, 0.16), c("F0508C"))
end

function BUILD.unicorn(S: any)
	local coat, coat2 = c("FFE4F4"), c("F8C4E4")
	local mane = { "FF6CB4", "FFB03C", "FFF05C", "6CE88C", "5CC8FF", "B47CFF" }
	local head, d, back = quad(S, { w = 1.8, h = 1.7, l = 3.3, leg = 1.9, lw = 0.65, hw = 1.25, hh = 1.3, hl = 2, up = 1.5, c = coat, c2 = coat2, c3 = coat2, foot = c("FF6CB4") })
	S:limb(V(0, 3.2, -1.3), head + V(0, -0.2, 0.4), 1.15, coat)
	S:block(head + V(0, -0.2, -d - 0.05), V(1, 0.85, 0.4), coat2)
	eyes(S, 0.4, head.Y + 0.2, head.Z - d + 0.02, 0.28)
	for q = -1, 1, 2 do
		S:block(head + V(q * 0.68, 0.15, -0.3), V(0.1, 0.45, 0.4), INK)
		S:tri(head + V(q * 0.25, 0.6, 0.5), head + V(q * 0.6, 0.6, 0.5), head + V(q * 0.55, 1.2, 0.5), 0.3, coat2)
	end
	-- striped horn
	for i = 0, 5 do
		local w = 0.52 - i * 0.075
		S:block(CFrame.new(head + V(0, 0.75 + i * 0.32, -0.45 - i * 0.12)) * CFrame.Angles(0.36, i * 0.5, 0), V(w, 0.36, w), hex(if i % 2 == 0 then "FF5CA8" else "FFFFFF"), NEON)
	end
	for i, h in mane do
		local u = (i - 1) / 5
		S:block(V(0, head.Y + 0.75 - u * 2.1, head.Z + 0.55 + u * 1.1), V(0.6, 0.75, 0.9), c(h))
		S:block(CFrame.new(0, 3.2 - u * 1.9, back + 0.35 + math.sin(u * 2.6) * 0.6) * CFrame.Angles(0.3, 0, 0), V(0.62 - u * 0.1, 0.6, 0.55), c(h))
	end
end

function BUILD.rhino(S: any)
	local rock, dark, hot, hot2 = c("4C404C"), c("352C38"), hex("FF6A14"), hex("FFC83A")
	local head, d, back = quad(S, { w = 3, h = 2.5, l = 4, leg = 1.1, lw = 1.15, hw = 2.1, hh = 1.9, hl = 2.2, up = -0.7, c = rock, c2 = dark, c3 = hot, foot = c("6A5A64") })
	S:box(-1.65, 2.2, -2.2, 1.65, 3.9, -1, dark)
	S:box(-1.6, 2.6, 0.4, 1.6, 3.8, 1.7, c("5C4E5A"))
	eyes(S, 0.7, head.Y + 0.35, head.Z - d, 0.4, hot2)
	S:block(head + V(0, -0.55, -d - 0.1), V(1.7, 0.8, 0.5), dark)
	local n = head + V(0, 0.2, -d + 0.1)
	S:limb(n, n + V(0, 1.1, -0.7), 0.7, hot, NEON)
	S:limb(n + V(0, 1, -0.65), n + V(0, 2, -0.8), 0.44, hot2, NEON)
	S:limb(head + V(0, 0.8, -0.2), head + V(0, 1.7, -0.4), 0.46, hot, NEON)
	for q = -1, 1, 2 do
		S:block(head + V(q * 0.85, 1.1, 0.7), V(0.5, 0.7, 0.3), dark)
		-- cracks with the fire showing through
		for _, k in { { 3.1, -0.4, 0.5, 1.5 }, { 2.4, 0.2, -0.6, 1.2 }, { 1.9, -0.7, 0.7, 0.9 }, { 2.9, 1.15, -0.5, 1.4 }, { 2, 1.2, 0.4, 0.9 } } do
			S:block(CFrame.new(q * 1.52, k[1], k[2]) * CFrame.Angles(k[3], 0, 0), V(0.24, k[4], 0.2), if k[4] > 1.3 then hot2 else hot, NEON)
		end
	end
	for i = 0, 3 do
		local z = -1 + i * 0.85
		S:tri(V(-0.45, 3.6, z), V(0.45, 3.6, z), V(0, 4.8 - i * 0.15, z + 0.2), 0.5, if i % 2 == 0 then hot else dark, if i % 2 == 0 then NEON else nil)
	end
	S:limb(V(0, 3, back), V(0, 2, back + 0.7), 0.3, dark)
	S:ball(V(0, 1.9, back + 0.75), 0.6, hot, NEON)
end

function BUILD.wolf(S: any)
	local fur, dark, light, glow = c("3A2C5C"), c("261C42"), c("5A4888"), hex("C05CFF")
	local head, d, back = quad(S, { w = 2, h = 1.8, l = 3.6, leg = 1.8, lw = 0.7, hw = 1.8, hh = 1.6, hl = 1.6, up = 0.5, c = fur, c2 = dark, c3 = dark })
	S:box(-1.3, 2.2, -2.1, 1.3, 4.1, -0.7, light)
	for i = 0, 5 do
		local a = (i - 2.5) * 0.55
		local b = V(math.sin(a) * 1.2, 3.3 + math.cos(a) * 0.8, -1)
		S:tri(b - V(0.35, 0, 0), b + V(0.35, 0, 0), b + V(math.sin(a) * 0.9, math.cos(a) * 1, 0.8), 0.4, if i % 2 == 0 then fur else light)
	end
	S:block(head + V(0, -0.35, -d - 0.5), V(1, 0.75, 1.2), fur)
	S:block(head + V(0, -0.72, -d - 0.45), V(0.85, 0.16, 1.05), WHITE)
	S:block(head + V(0, -0.1, -d - 1.1), V(0.4, 0.3, 0.14), INK)
	eyes(S, 0.5, head.Y + 0.25, head.Z - d, 0.46, glow)
	for q = -1, 1, 2 do
		S:tri(head + V(q * 0.2, 0.75, 0.1), head + V(q * 0.9, 0.75, 0.1), head + V(q * 0.75, 1.8, 0.1), 0.42, dark)
		S:tri(head + V(q * 0.36, 0.78, -0.12), head + V(q * 0.76, 0.78, -0.12), head + V(q * 0.7, 1.45, -0.12), 0.12, glow, NEON)
		for i = 0, 2 do
			S:block(CFrame.new(q * 1.02, 2.9 - i * 0.35, 0.2 + i * 0.6) * CFrame.Angles(0.5, 0, 0), V(0.12, 0.7, 0.18), glow, NEON)
		end
		for sz = -1, 1, 2 do
			S:at(V(q * 0.65, 0, sz * 1.35), 0.9, 0.2, 0.9, glow, NEON)
		end
	end
	-- a tail that comes apart into smoke
	S:limb(V(0, 3.3, back), V(0, 3.6, back + 1.3), 0.9, fur)
	S:limb(V(0, 3.6, back + 1.2), V(0, 4.5, back + 2), 0.75, light)
	for i = 0, 3 do
		S:block(CFrame.new((i % 2 - 0.5) * 0.7, 4.6 + i * 0.4, back + 2 + (i % 3) * 0.25) * CFrame.Angles(i, i * 0.7, 0), V(0.55, 0.55, 0.55) * (1 - i * 0.16), glow, NEON)
	end
end

function BUILD.stag(S: any)
	local coat, dark, light, star = c("A8C4F8"), c("7490D8"), c("F4F8FF"), hex("FFF6B0")
	local head, d, back = quad(S, { w = 1.8, h = 1.8, l = 3.4, leg = 2.2, lw = 0.55, hw = 1.2, hh = 1.3, hl = 1.7, up = 1.6, c = coat, c2 = dark, c3 = light, foot = c("FFE07A") })
	S:limb(V(0, 3.7, -1.3), head + V(0, -0.2, 0.3), 1.1, coat)
	S:box(-0.6, 2.9, -2, 0.6, 4.4, -1.5, light)
	S:block(head + V(0, -0.25, -d - 0.1), V(0.85, 0.75, 0.5), light)
	S:block(head + V(0, 0, -d - 0.36), V(0.32, 0.24, 0.12), INK)
	eyes(S, 0.38, head.Y + 0.25, head.Z - d, 0.28)
	for q = -1, 1, 2 do
		S:block(CFrame.new(head + V(q * 0.85, 0.45, 0.4)) * CFrame.Angles(0, 0, q * 0.4), V(0.7, 0.34, 0.25), dark)
		antler(S, q, head + V(q * 0.3, 0.6, 0.2), 0.95, star)
		-- stars along its flank
		for i, p in { { 3.5, -0.9 }, { 2.9, -0.1 }, { 3.6, 0.5 }, { 3, 1.2 } } do
			S:block(CFrame.new(q * 0.92, p[1], p[2]) * CFrame.Angles(math.pi / 4, 0, 0), V(0.1, 0.4 - i % 2 * 0.12, 0.4 - i % 2 * 0.12), star, NEON)
		end
	end
	S:ball(head + V(0, 0.75, -0.55), 0.5, star, NEON)
	S:ball(V(0, 4, back + 0.2), 0.9, light)
	-- a small moon behind its shoulders
	for i = 0, 8 do
		local a = math.rad(-70 + i * 35 * 0.8)
		S:block(CFrame.new(math.cos(a) * 1.1, 6.6 + math.sin(a) * 1.1, 1.1) * CFrame.Angles(0, 0, a), V(0.16 + 0.3 * math.sin(i / 8 * math.pi), 0.62, 0.3), star, NEON)
	end
end

function BUILD.dragon(S: any)
	local skin, dark, belly, glow, blue = c("5A2CB8"), c("3C1C88"), c("F08CE8"), hex("FF6CF0"), hex("5CE0FF")
	local head, d, back = quad(S, { w = 2.6, h = 2.3, l = 3.7, leg = 1.3, lw = 1, hw = 2, hh = 1.6, hl = 2.1, up = 1.7, c = skin, c2 = dark, c3 = belly, foot = belly })
	S:limb(V(0, 3, -1.4), head + V(0, -0.2, 0.5), 1.4, skin)
	S:box(-0.95, 1.3, -2, 0.95, 3.5, -1.8, belly)
	S:block(head + V(0, -0.25, -d - 0.4), V(1.5, 0.9, 1), skin)
	S:block(head + V(0, -0.75, -d - 0.3), V(1.3, 0.2, 1), belly)
	eyes(S, 0.6, head.Y + 0.3, head.Z - d, 0.44, blue)
	for q = -1, 1, 2 do
		S:block(head + V(q * 0.4, -0.05, -d - 0.92), V(0.24, 0.2, 0.1), glow, NEON)
		S:limb(head + V(q * 0.6, 0.6, 0.4), head + V(q * 1.1, 1.5, 1), 0.42, belly)
		S:limb(head + V(q * 1.1, 1.5, 1), head + V(q * 1, 2.3, 1.2), 0.26, glow, NEON)
		wing(S, q, V(1.1, 3.5, -0.4), V(4.6, 6.6, 0.8), V(4.4, 3.4, 1.4), 0.22, dark, skin)
		S:tri(V(q * 1.1, 3.6, -0.6), V(q * 4.7, 6.8, 0.7), V(q * 4.4, 6.3, 0.7), 0.4, glow, NEON)
		for i, p in { { 2.4, 4.6 }, { 3.2, 5.2 }, { 3.6, 4.2 }, { 2.6, 3.7 }, { 4, 5.5 } } do
			local s = 0.34 - i % 3 * 0.07
			S:block(CFrame.new(q * p[1], p[2], 0.62) * CFrame.Angles(0, 0, math.pi / 4), V(s, s, 0.6), if i % 2 == 0 then blue else WHITE, NEON)
		end
		for i, p in { { 3, -0.6 }, { 2.3, 0.2 }, { 3.1, 0.9 }, { 2, 1.2 } } do
			local s = 0.36 - i % 2 * 0.12
			S:block(CFrame.new(q * 1.32, p[1], p[2]) * CFrame.Angles(math.pi / 4, 0, 0), V(0.1, s, s), if i % 2 == 0 then glow else WHITE, NEON)
		end
	end
	for i = 0, 4 do
		local z = -1.2 + i * 0.75
		S:tri(V(0, 3.6, z - 0.32), V(0, 3.6, z + 0.32), V(0, 4.6 - i * 0.1, z + 0.3), 0.3, blue, NEON)
	end
	S:limb(V(0, 2.7, back - 0.2), V(0, 1.8, back + 1.5), 1.1, skin)
	S:limb(V(0, 1.8, back + 1.4), V(0.7, 1.7, back + 2.8), 0.75, dark)
	S:tri(V(0.3, 1.7, back + 2.8), V(1.3, 1.9, back + 2.7), V(1.1, 2.2, back + 4), 0.4, glow, NEON)
end

function BUILD.aurochs(_: any, model: any)
	-- the giant itself, small enough for a pen
	local giant = require(script.Parent.Aurochs).new(model, CFrame.new(), 0.003)
	for _, p in giant.model:GetChildren() do
		if p:IsA("BasePart") then
			p.CFrame = CFrame.new(-0.15, 0.16, -4.4) * p.CFrame
			p.Parent = model
		end
	end
	giant.model:Destroy()
end

---------------------------------------------------------------- variants
local function dye(variant: string, color: Color3, i: number): Color3
	local l = color.R * 0.3 + color.G * 0.59 + color.B * 0.11
	if variant == "gold" then
		return hex("8A5206"):Lerp(hex("FFE25A"), math.clamp(l * 0.9 + 0.25, 0, 1))
	elseif variant == "ruby" then
		return hex("5C0420"):Lerp(hex("FF6A80"), math.clamp(l * 0.9 + 0.2, 0, 1))
	elseif variant == "diamond" then
		return hex("2C7CC8"):Lerp(hex("E4FCFF"), math.clamp(l * 0.8 + 0.3, 0, 1))
	elseif variant == "rainbow" then
		return Color3.fromHSV((i * 0.083) % 1, 0.7, 0.55 + 0.45 * l)
	end
	return color
end

function Beasts.new(id: string, variant: string, parent: any): any
	local m = Kit.model("Creature", nil)
	BUILD[id](Stage.new(m, CFrame.new(), 1), m)
	local self = setmetatable({ id = id, model = m, parts = {}, list = {}, k = 1 }, Beasts)
	local top, wide = 0, 0
	for i, p in m:GetChildren() do
		if variant ~= "normal" and not (id == "aurochs" and variant == "ruby") then
			p.Color = dye(variant, p.Color, i)
		end
		self.parts[i] = { cf = p.CFrame, size = p.Size }
		self.list[i] = p
		local half = p.Size / 2
		local r, u, l = p.CFrame.RightVector, p.CFrame.UpVector, p.CFrame.LookVector
		top = math.max(top, p.CFrame.Y + math.abs(r.Y) * half.X + math.abs(u.Y) * half.Y + math.abs(l.Y) * half.Z)
		wide = math.max(wide, math.abs(p.CFrame.X) + math.abs(r.X) * half.X + math.abs(u.X) * half.Y + math.abs(l.X) * half.Z)
	end
	self.height, self.width = top, wide * 2
	m.Parent = parent
	return self
end
-- Stands the creature on `cf`; `k` scales it (used while it pops up).
function Beasts:place(cf: CFrame, k: number)
	local cfs = table.create(#self.list)
	local resize = k ~= self.k
	for i, q in self.parts do
		cfs[i] = cf * (q.cf.Rotation + q.cf.Position * k)
		if resize then
			self.list[i].Size = q.size * k
		end
	end
	self.k = k
	workspace:BulkMoveTo(self.list, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end
function Beasts:destroy()
	self.model:Destroy()
end

return Beasts
