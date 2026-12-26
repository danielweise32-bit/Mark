-- Block-built scenery shared by the opening and the flight zones.
local Kit = require(script.Parent.Kit)
local hex = Color3.fromHex
local V = Vector3.new
local Props = {}

local function b(parent: any, base: Vector3, x: number, y: number, z: number, w: number, h: number, d: number, color: Color3, material: any?, transparency: number?): any
	return Kit.block(parent, base + V(x, y + h / 2, z), V(w, h, d), color, material, transparency)
end
Props.at = b

-- The oak in throw-hud.png: thick trunk, crown of offset slabs, one loose leaf cube.
function Props.oak(parent: any, base: Vector3, s: number, leaf: Color3, trunk: Color3?)
	local bark = Kit.side(trunk or hex("8E4530"))
	local l1, l2 = Kit.side(leaf), Kit.side(Kit.scale(leaf, 0.9))
	local function q(x, y, z, w, h, d, c)
		b(parent, base, x * s, y * s, z * s, w * s, h * s, d * s, c)
	end
	q(0, 0, 0, 4.2, 15, 4.2, bark)
	q(0, 0, 0, 5.2, 1.6, 5.2, bark)
	Kit.wedge(parent, CFrame.new(base + V(-3.4 * s, 0.8 * s, 0)) * CFrame.Angles(0, -math.pi / 2, 0) * CFrame.Angles(0, math.pi, 0), V(2.4 * s, 1.6 * s, 2 * s), bark)
	Kit.wedge(parent, CFrame.new(base + V(3.2 * s, 0.6 * s, 0)) * CFrame.Angles(0, -math.pi / 2, 0), V(2.4 * s, 1.2 * s, 1.6 * s), bark)
	q(-1.6, 13, 0, 1.6, 4, 1.6, bark)
	q(-4.8, 14.2, 0.4, 7.2, 5.8, 8, l2)
	q(5, 13.4, 0.4, 9, 6.4, 8.4, l1)
	q(0, 18, 0, 11, 6, 10, l1)
	q(-0.6, 23.6, 0, 6.6, 3.4, 7, l2)
	q(-3.6, 8.2, 2, 3, 3.2, 3, l1)
	q(1.8, 0.6, 2.2, 1.4, 1.6, 0.3, Kit.side(hex("C97A5C")))
end
-- Squat two-block tree on the ledge, with dark studs on the faces the camera sees.
function Props.bushTree(parent: any, base: Vector3, s: number, leaf: Color3, trunk: Color3?, dots: boolean?)
	local bark, bark2 = Kit.side(trunk or hex("9A4A28")), Kit.side(hex("7E3A22"))
	b(parent, base, 0, 0, 0, 3.4 * s, 6 * s, 3 * s, bark)
	b(parent, base, 0, 0, 0, 4.6 * s, 1.4 * s, 4 * s, bark2)
	b(parent, base, 1.9 * s, 4 * s, 0, 1.6 * s, 2.8 * s, 1.6 * s, bark)
	b(parent, base, -1.9 * s, 4 * s, 0, 1.6 * s, 2.4 * s, 1.6 * s, bark2)
	local function mass(x: number, y: number, w: number, h: number, d: number, c: Color3)
		b(parent, base, x * s, y * s, 0, w * s, h * s, d * s, Kit.side(c))
		if dots then
			local n = Kit.side(Kit.scale(c, 0.66))
			for i = 0, math.floor(w) - 1 do
				for j = 0, math.floor(h) - 1 do
					if (i + j) % 2 == 0 then
						b(parent, base, (x - w / 2 + i + 0.6) * s, (y + j + 0.4) * s, d / 2 * s, 0.4 * s, 0.4 * s, 0.08, n)
					end
				end
			end
			for i = 0, math.floor(d) - 1 do
				for j = 0, math.floor(h) - 1 do
					if (i + j) % 2 == 0 then
						b(parent, base, (x + w / 2) * s, (y + j + 0.4) * s, (-d / 2 + i + 0.6) * s, 0.08, 0.4 * s, 0.4 * s, n)
					end
				end
			end
		end
	end
	mass(-0.4, 5.4, 11, 4.6, 9, leaf)
	mass(0.2, 9.8, 7.6, 4.6, 7.6, Kit.scale(leaf, 1.05))
end
function Props.stump(parent: any, base: Vector3, s: number)
	local bark, cut = Kit.side(hex("93492A")), Kit.top(hex("A85A36"))
	b(parent, base, 0, 0, 0, 6.6 * s, 3.4 * s, 6.2 * s, bark)
	b(parent, base, 0, 3.4 * s, 0, 5.4 * s, 0.1, 5 * s, cut)
	for i, x in { -2.8, -1.1, 0.9, 2.7 } do
		b(parent, base, x * s, 3.2 * s, 2.6 * s, 1.2 * s, (if i % 2 == 0 then 1.4 else 0.9) * s, 0.9 * s, bark)
		b(parent, base, x * s, 3.2 * s, -2.6 * s, 1.2 * s, (if i % 2 == 0 then 0.8 else 1.5) * s, 0.9 * s, bark)
	end
	for _, x in { -1.9, 1.7 } do
		b(parent, base, x * s, 3.4 * s, 2.7 * s, 0.7 * s, 1.1 * s, 0.9 * s, Kit.side(hex("E6CFA4")))
	end
	Kit.wedge(parent, CFrame.new(base + V(-4.3 * s, 0.9 * s, 0.6)) * CFrame.Angles(0, math.pi / 2, 0), V(3 * s, 1.8 * s, 2.2 * s), bark)
	Kit.wedge(parent, CFrame.new(base + V(4.3 * s, 0.9 * s, 0.6)) * CFrame.Angles(0, -math.pi / 2, 0), V(3 * s, 1.8 * s, 2.2 * s), bark)
	Kit.block(parent, CFrame.new(base + V(1.6 * s, 0.5 * s, 3.6 * s)) * CFrame.Angles(0, 0.4, 0), V(1.8 * s, 1 * s, 1.4 * s), Kit.side(hex("C97A5C")))
	-- sprout
	Kit.block(parent, CFrame.new(base + V(0.9 * s, 4.7 * s, 0)) * CFrame.Angles(0, 0, 0.5), V(2.2 * s, 0.5 * s, 0.8 * s), Kit.side(hex("6BD01C")))
	Kit.block(parent, CFrame.new(base + V(-0.4 * s, 4.5 * s, 0)) * CFrame.Angles(0, 0, -0.6), V(1.4 * s, 0.5 * s, 0.8 * s), Kit.side(hex("55B818")))
end
function Props.rock(parent: any, base: Vector3, s: number, color: Color3)
	local a, c = Kit.side(color), Kit.side(Kit.scale(color, 0.86))
	Kit.wedge(parent, CFrame.new(base + V(-1.2 * s, 2.7 * s, -0.6 * s)) * CFrame.Angles(0, 0.35, 0), V(3.8 * s, 5.4 * s, 3.2 * s), a)
	Kit.block(parent, CFrame.new(base + V(1.4 * s, 1.1 * s, 1 * s)) * CFrame.Angles(0, 0.3, 0.05), V(3.6 * s, 2.2 * s, 2.8 * s), c)
end
-- Grass block with a darker side.
function Props.mound(parent: any, x0: number, z0: number, x1: number, z1: number, y0: number, h: number, light: Color3, dark: Color3, studs: boolean?)
	Kit.box(parent, x0, y0, z0, x1, y0 + h, z1, Kit.side(dark))
	Kit.box(parent, x0, y0 + h, z0, x1, y0 + h + 0.05, z1, Kit.top(light))
	if studs then
		local n = Kit.side(Kit.scale(dark, 0.72))
		local front = math.max(z0, z1)
		for i = 0, math.floor(math.abs(x1 - x0)) - 1 do
			for j = 0, math.floor(h) - 1 do
				if (i + j) % 2 == 0 then
					Kit.box(parent, math.min(x0, x1) + i + 0.3, y0 + j + 0.3, front, math.min(x0, x1) + i + 0.75, y0 + j + 0.72, front + 0.04, n)
				end
			end
		end
		for i = 0, math.floor(math.abs(z1 - z0)) - 1 do
			for j = 0, math.floor(h) - 1 do
				if (i + j) % 2 == 0 then
					local z = front - i - 0.5
					Kit.box(parent, math.min(x0, x1) - 0.04, y0 + j + 0.3, z + 0.22, math.min(x0, x1), y0 + j + 0.72, z - 0.22, n)
				end
			end
		end
	end
end
function Props.grassTuft(parent: any, base: Vector3, s: number, color: Color3)
	b(parent, base, -0.5 * s, 0, 0, 0.35 * s, 1.6 * s, 0.3 * s, Kit.side(color))
	b(parent, base, 0.4 * s, 0, 0.2 * s, 0.35 * s, 2.2 * s, 0.3 * s, Kit.side(color))
end

return Props
