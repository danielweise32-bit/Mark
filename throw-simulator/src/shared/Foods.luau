-- The foods and weights you can hold, throw, pick and buy, built from blocks. Every model stands
-- on y = 0; `Foods.new` returns a Puppet.
local Kit = require(script.Parent.Kit)
local Stage = require(script.Parent.Stage)
local Puppet = require(script.Parent.Puppet)
local Data = require(script.Parent.Data)
local hex = Color3.fromHex
local V = Vector3.new
local NEON = Enum.Material.Neon
local Foods = {}

local function c(h: string): Color3
	return Kit.side(hex(h))
end
local STEM, LEAF, LEAF2, WHITE = c("6E4326"), c("35B41E"), c("6BD01C"), c("FFFFFF")
local BUILD: { [string]: any } = {}

local RAINBOW = { "F03A32", "F88A24", "FFD83A", "4CD83C", "36B8F0", "5A5CF0", "B44CF0" }
function BUILD.carrot(S: any)
	-- the rainbow carrot of the counters: square slices, thinner towards the tip
	for i = 0, 6 do
		local w = 1.5 - i * 0.18
		S:at(V(0, 2.8 - i * 0.44, 0), w, 0.46, w, c(RAINBOW[i + 1]))
	end
	for i, q in { { 0, 0 }, { 0.35, 0.3 }, { -0.36, 0.2 }, { 0.1, -0.36 } } do
		S:block(CFrame.new(q[1], 3.9, q[2]) * CFrame.Angles(q[2] * 0.9, 0, -q[1] * 0.9), V(0.34, 1.5 + (i % 2) * 0.3, 0.34), if i % 2 == 0 then LEAF else LEAF2)
	end
end
function BUILD.apple(S: any)
	S:box(-1.05, 0.2, -1.05, 1.05, 2.1, 1.05, c("E8302A"))
	S:box(-0.8, 0, -0.8, 0.8, 0.2, 0.8, c("C02020"))
	S:box(-1.25, 0.6, -0.8, 1.25, 1.8, 0.8, c("E8302A"))
	S:box(-0.8, 0.6, -1.25, 0.8, 1.8, 1.25, c("E8302A"))
	S:box(-0.8, 2.1, -0.8, -0.2, 2.3, 0.8, c("F0483C"))
	S:box(0.2, 2.1, -0.8, 0.8, 2.3, 0.8, c("F0483C"))
	S:at(V(0, 2, 0), 0.26, 0.8, 0.26, STEM)
	S:block(CFrame.new(0.5, 2.7, 0) * CFrame.Angles(0, 0, 0.4), V(0.9, 0.2, 0.5), LEAF)
	S:block(V(-0.7, 1.6, -1.1), V(0.4, 0.5, 0.36), c("FF9A90"))
end
function BUILD.mango(S: any)
	S:block(CFrame.new(0, 1.3, 0) * CFrame.Angles(0, 0, 0.35), V(2, 2.4, 1.7), c("FFB422"))
	S:block(CFrame.new(-0.25, 1.1, 0) * CFrame.Angles(0, 0, 0.35), V(2, 1.5, 2), c("FF8A1E"))
	S:block(CFrame.new(0.3, 1.7, 0) * CFrame.Angles(0, 0, 0.35), V(1.6, 1.2, 1.9), c("FFD23A"))
	S:block(CFrame.new(-0.7, 0.9, 0) * CFrame.Angles(0, 0, 0.35), V(0.7, 1, 1.7), c("F0482C"))
	S:at(V(-0.6, 2.4, 0), 0.24, 0.6, 0.24, STEM)
	S:block(CFrame.new(-0.1, 3, 0) * CFrame.Angles(0, 0, -0.3), V(1.1, 0.2, 0.5), LEAF)
end
function BUILD.cactus(S: any)
	S:box(-0.9, 0, -0.9, 0.9, 2.2, 0.9, c("D82C7C"))
	S:box(-1.1, 0.4, -0.7, 1.1, 1.8, 0.7, c("E83C8C"))
	S:box(-0.7, 0.4, -1.1, 0.7, 1.8, 1.1, c("E83C8C"))
	S:box(-0.6, 2.2, -0.6, 0.6, 2.5, 0.6, c("4CB83C"))
	for i = 0, 7 do
		local a = i * 0.785
		S:block(V(math.cos(a) * 1.1, 0.7 + (i % 3) * 0.5, math.sin(a) * 1.1), V(0.24, 0.24, 0.24), c("FFE9A0"))
	end
	S:at(V(0, 2.5, 0), 0.5, 0.3, 0.5, c("FFD23A"))
end
function BUILD.banana(S: any)
	local y, y2 = c("FFDC2E"), c("F0C01E")
	for i, q in { { -1.5, 1.9, 0.9 }, { -1.1, 1, 0.5 }, { -0.3, 0.5, 0.12 }, { 0.6, 0.55, -0.35 }, { 1.3, 1.1, -0.85 } } do
		S:block(CFrame.new(q[1], q[2] + 0.2, 0) * CFrame.Angles(0, 0, -q[3]), V(1.1, 0.9, 0.9), if i % 2 == 0 then y2 else y)
	end
	S:block(V(-1.75, 2.6, 0), V(0.4, 0.6, 0.4), STEM)
	S:block(V(1.75, 1.75, 0), V(0.4, 0.4, 0.4), STEM)
end
function BUILD.coconut(S: any)
	S:box(-1.1, 0.2, -1.1, 1.1, 2.2, 1.1, c("7A4A2A"))
	S:box(-1.3, 0.5, -0.85, 1.3, 1.9, 0.85, c("8E5A34"))
	S:box(-0.85, 0.5, -1.3, 0.85, 1.9, 1.3, c("8E5A34"))
	S:box(-0.85, 2.2, -0.85, 0.85, 2.36, 0.85, WHITE)
	S:box(-0.6, 2.36, -0.6, 0.6, 2.42, 0.6, c("BFE8F0"))
	for _, q in { { -0.35, 1.5 }, { 0.35, 1.5 }, { 0, 0.95 } } do
		S:block(V(q[1], q[2], -1.31), V(0.34, 0.34, 0.1), c("3A2014"))
	end
	S:at(V(0.5, 2.3, 0.2), 0.16, 1.4, 0.16, c("F03C5C"))
end
function BUILD.snowcone(S: any)
	for i = 0, 3 do
		local w = 0.5 + i * 0.4
		S:at(V(0, i * 0.5, 0), w, 0.5, w, c(if i % 2 == 0 then "F4C77A" else "E8AE58"))
	end
	S:box(-1.1, 2, -1.1, 1.1, 2.9, 1.1, c("4CB8FF"))
	S:box(-0.8, 2.9, -0.8, 0.8, 3.5, 0.8, c("8AD8FF"))
	S:box(-0.45, 3.5, -0.45, 0.45, 3.9, 0.45, WHITE)
	S:block(V(-0.7, 2.5, -1.12), V(0.4, 0.5, 0.1), c("FF6AA8"))
	S:block(V(0.4, 3.1, -0.84), V(0.4, 0.4, 0.1), c("FFE45C"))
end
function BUILD.chili(S: any)
	for i, q in { { 0, 2.5, 0.05 }, { 0.05, 1.8, 0.1 }, { 0.2, 1.1, 0.35 }, { 0.55, 0.5, 0.7 } } do
		local w = 1.5 - i * 0.24
		S:block(CFrame.new(q[1], q[2], 0) * CFrame.Angles(0, 0, q[3]), V(w, 0.95, w), c(if i % 2 == 0 then "F0341E" else "D8241A"))
	end
	S:block(CFrame.new(1, 0.14, 0) * CFrame.Angles(0, 0, 1), V(0.36, 0.7, 0.36), hex("FFB03A"), NEON)
	S:box(-0.6, 2.9, -0.6, 0.6, 3.2, 0.6, LEAF)
	S:at(V(0, 3.2, 0), 0.3, 0.8, 0.3, LEAF2)
	for _, q in { { -0.3, 2.4 }, { 0.36, 1.7 } } do
		S:block(V(q[1], q[2], -0.68), V(0.24, 0.7, 0.14), hex("FFC23A"), NEON)
	end
end
function BUILD.grapes(S: any)
	local n = 0
	for row, k in { 1, 2, 3, 2 } do
		for i = 0, k - 1 do
			for z = 0, 1 do
				n += 1
				S:block(V((i - (k - 1) / 2) * 0.8, 0.45 + (row - 1) * 0.7, (z - 0.5) * 0.8), V(0.84, 0.84, 0.84), if n % 3 == 0 then c("FFF0A0") else c(if n % 2 == 0 then "FFC828" else "F0AC1C"))
			end
		end
	end
	S:at(V(0, 2.9, 0), 0.24, 0.8, 0.24, STEM)
	S:block(CFrame.new(0.6, 3.1, 0) * CFrame.Angles(0, 0, -0.3), V(1.2, 0.2, 1), LEAF)
end
function BUILD.donut(S: any)
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2
		local at = CFrame.new(math.cos(a) * 1, 1.4 + math.sin(a) * 1, 0) * CFrame.Angles(0, 0, a)
		S:block(at, V(0.9, 0.74, 1), c("E0A05A"))
		S:block(at * CFrame.new(0, 0, -0.24), V(0.94, 0.76, 0.7), c(RAINBOW[i % 7 + 1]))
		S:block(at * CFrame.new(0.1, 0, -0.62), V(0.3, 0.12, 0.08), WHITE)
	end
end
function BUILD.burger(S: any)
	S:box(-1.4, 0, -1.4, 1.4, 0.6, 1.4, c("D8923C"))
	S:box(-1.55, 0.6, -1.55, 1.55, 0.8, 1.55, hex("5CF03C"), NEON)
	S:box(-1.4, 0.8, -1.4, 1.4, 1.35, 1.4, c("6A3820"))
	S:box(-1.6, 1.35, -1.6, 1.6, 1.5, 1.6, c("FFCF2E"))
	S:box(-1.4, 1.5, -1.4, 1.4, 1.75, 1.4, c("F0402C"))
	S:box(-1.45, 1.75, -1.45, 1.45, 2.4, 1.45, c("E8A44A"))
	S:box(-1.05, 2.4, -1.05, 1.05, 2.8, 1.05, c("F0B45C"))
	for i, q in { { -0.6, -0.4 }, { 0.3, 0.5 }, { 0.6, -0.5 }, { -0.3, 0.6 } } do
		S:block(V(q[1], 2.84, q[2]), V(0.3, 0.12, 0.2), c("FFF4D8"))
	end
	for q = -1, 1, 2 do
		S:block(V(q * 0.7, 0.4, -1.46), V(0.3, 0.7, 0.14), hex("5CF03C"), NEON)
	end
end
function BUILD.candyapple(S: any)
	S:box(-1.05, 0.2, -1.05, 1.05, 2, 1.05, c("C81E5A"))
	S:box(-1.25, 0.5, -0.8, 1.25, 1.7, 0.8, c("E02C6C"))
	S:box(-0.8, 0.5, -1.25, 0.8, 1.7, 1.25, c("E02C6C"))
	S:box(-1.1, 0.1, -1.1, 1.1, 0.7, 1.1, c("FFE0A0"))
	for i = 0, 7 do
		local a = i * 0.785
		S:block(V(math.cos(a) * 1.12, 0.4 + (i % 2) * 0.3, math.sin(a) * 1.12), V(0.26, 0.26, 0.26), c(RAINBOW[i % 7 + 1]))
	end
	S:at(V(0, 2, 0), 0.24, 1.9, 0.24, c("F4E8D0"))
	S:block(V(-0.6, 1.5, -1.2), V(0.4, 0.4, 0.16), c("FF9AC0"))
end
function BUILD.stew(S: any)
	S:box(-1.1, 0, -1.1, 1.1, 0.4, 1.1, c("3A2A9A"))
	S:box(-1.5, 0.4, -1.5, 1.5, 1.5, 1.5, c("4A34C8"))
	S:box(-1.7, 1.5, -1.7, 1.7, 1.8, 1.7, c("F4C430"))
	S:box(-1.4, 1.8, -1.4, 1.4, 1.9, 1.4, hex("8A5CFF"), NEON)
	for i, q in { { -0.7, 0.4, "FFE45C" }, { 0.6, -0.5, "5CF2F0" }, { 0.2, 0.8, "FF7AD0" }, { -0.3, -0.7, "FFFFFF" } } do
		S:block(CFrame.new(q[1], 2.1 + (i % 2) * 0.3, q[2]) * CFrame.Angles(0.6, 0.6 * i, 0.5), V(0.5, 0.5, 0.5), hex(q[3]), NEON)
	end
	S:block(V(0, 0.95, -1.54), V(0.8, 0.8, 0.1), c("F4C430"))
	S:block(V(0.16, 1.02, -1.6), V(0.56, 0.56, 0.1), c("4A34C8"))
end

-- A weight: the pebble is held in one hand, all others are bars. Middle of the bar at y = 1.4.
local function weight(S: any, i: number)
	local w = Data.WEIGHTS[i]
	local col, dark = c(w.color), Kit.side(Kit.scale(hex(w.color), 0.76))
	if i == 1 then
		S:block(CFrame.new(0, 1.2, 0) * CFrame.Angles(0.2, 0.4, 0.1), V(2, 1.7, 1.7), col)
		S:block(CFrame.new(0.5, 0.9, -0.3) * CFrame.Angles(-0.2, 0.2, 0.3), V(1.5, 1.2, 1.4), dark)
		return
	end
	local r = 1.3 + i * 0.14
	S:block(V(0, 1.4, 0), V(5.6 + i * 0.2, 0.36, 0.36), if i == 2 then c("8E5A34") else c("C8D0DC"))
	for s = -1, 1, 2 do
		S:block(V(s * 2.2, 1.4, 0), V(0.6, r * 1.6, r * 1.6), col, if i == 8 then NEON else nil)
		S:block(V(s * 2.75, 1.4, 0), V(0.5, r * 1.25, r * 1.25), dark)
		S:block(V(s * 2.2, 1.4, 0), V(0.64, r * 0.6, r * 0.6), c("F4F6F8"))
	end
end

function Foods.new(id: string, parent: any?): any
	local p = Puppet.new("Food", function(m)
		BUILD[id](Stage.new(m, CFrame.new(), 1))
	end)
	p.model.Parent = parent
	return p
end
function Foods.weight(i: number, parent: any?): any
	local p = Puppet.new("Weight", function(m)
		weight(Stage.new(m, CFrame.new(), 1), i)
	end)
	p.model.Parent = parent
	return p
end
-- Straight into the scenery, for shop shelves and signs. `S` is a Stage.
function Foods.draw(S: any, id: string)
	BUILD[id](S)
end
function Foods.drawWeight(S: any, i: number)
	weight(S, i)
end

return Foods
