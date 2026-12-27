-- Scenery of each area. Everything is blocks and wedges; layout is seeded, so every visit
-- shows the same trench.
local Config = require(script.Parent.Config)
local Kit = require(script.Parent.Kit)
local Props = require(script.Parent.Props)
local Layout = require(script.Parent.Layout)
local hex = Color3.fromHex
local V = Vector3.new
local L, R, FY, LY, RY, LEDGE = Config.LEFT_X, Config.RIGHT_X, Config.FLOOR_Y, Config.LIP_Y, Config.RIM_Y, Config.LEDGE

local ZoneProps = { custom = {}, planked = { ["Nuclear Wasteland"] = true, ["Cursed Carnival"] = true } }
-- 1 = everything; World lowers it on touch devices, which skips a share of the props.
ZoneProps.detail = 1
local at = Props.at
local side, top = Kit.side, Kit.top
local NEON = Enum.Material.Neon

---------------------------------------------------------------- placement
-- Calls one of `fns` every `step` studs along each side of the lane, ledge or rim.
local function along(rng: any, z0: number, z1: number, step: number, where: string, fns: any)
	for s = -1, 1, 2 do
		local z = z0 - step * rng:NextNumber(0.2, 0.7)
		local i = rng:NextInteger(1, #fns)
		while z > z1 + step * 0.2 do
			local x, y
			if where == "lane" then
				x = if s < 0 then L + rng:NextNumber(3.5, 14) else R - rng:NextNumber(3.5, 14)
				y = FY
			elseif where == "ledge" then
				x = if s < 0 then L - rng:NextNumber(6, 27) else R + rng:NextNumber(6, 27)
				y = LY
			else
				x = if s < 0 then L - LEDGE - rng:NextNumber(7, 34) else R + LEDGE + rng:NextNumber(7, 34)
				y = RY
			end
			local clear = where == "rim" or Layout.free(x, z, 5)
			if clear and (ZoneProps.detail >= 1 or rng:NextNumber() < ZoneProps.detail) then
				fns[i](V(x, y, z), rng)
			end
			i = i % #fns + 1
			z -= step * rng:NextNumber(0.75, 1.25)
		end
	end
end

---------------------------------------------------------------- pieces
-- Flat crown of overlapping slabs.
local function crown(f: any, c: Vector3, w: number, h: number, color: Color3, rng: any, n: number?)
	at(f, c, 0, 0, 0, w, h, w * 0.9, side(color))
	at(f, c, 0, h * 0.8, 0, w * 0.66, h * 0.7, w * 0.6, side(Kit.scale(color, 1.08)))
	for i = 1, n or 3 do
		local a = rng:NextNumber(0, 6.28)
		at(f, c, math.cos(a) * w * 0.55, -h * rng:NextNumber(0, 0.5), math.sin(a) * w * 0.5, w * 0.5, h * 0.7, w * 0.45, side(Kit.scale(color, rng:NextNumber(0.84, 1.02))))
	end
end
local function limb(f: any, a: Vector3, b: Vector3, w: number, color: Color3, material: any?)
	local d = (b - a).Magnitude
	Kit.block(f, CFrame.lookAt((a + b) / 2, b, if math.abs((b - a).Unit.Y) > 0.98 then V(1, 0, 0) else V(0, 1, 0)), V(w, w, d), color, material)
end
local function deadTree(f: any, b: Vector3, s: number, color: Color3, rng: any)
	local c = side(color)
	local t = b + V(0, 6 * s, 0)
	limb(f, b, t, 1.3 * s, c)
	for i = 1, 4 do
		local a = i * 1.6 + rng:NextNumber(0, 0.8)
		local d = V(math.cos(a), 0, math.sin(a) * 0.6)
		local m = t + d * 3 * s + V(0, (1.5 + i * 0.7) * s, 0) - V(0, 2 * s, 0)
		limb(f, t - V(0, (i % 3) * 1.2 * s, 0), m, 0.8 * s, c)
		limb(f, m, m + d * 0.6 * s + V(0, 3 * s, 0), 0.5 * s, c)
	end
end
local function rocks(f: any, b: Vector3, s: number, color: Color3, rng: any)
	local a = rng:NextNumber(-0.5, 0.5)
	Kit.block(f, CFrame.new(b + V(0, 0.8 * s, 0)) * CFrame.Angles(0, a, 0.05), V(6 * s, 1.6 * s, 4.4 * s), side(color))
	Kit.block(f, CFrame.new(b + V(0.3 * s, 2 * s, 0.2 * s)) * CFrame.Angles(0, a + 0.2, -0.04), V(4.6 * s, 1.2 * s, 3.4 * s), side(Kit.scale(color, 1.12)))
	Kit.block(f, CFrame.new(b + V(3.4 * s, 0.6 * s, 1.6 * s)) * CFrame.Angles(0, a - 0.5, 0), V(2.2 * s, 1.2 * s, 2 * s), side(Kit.scale(color, 0.9)))
end
-- Drooping fronds around a point, two segments each.
local function fronds(f: any, c: Vector3, n: number, r: number, color: Color3, phase: number, droop: number?)
	local dr = droop or 0.5
	for i = 0, n - 1 do
		local a = i / n * math.pi * 2 + phase
		local d = V(math.cos(a), 0, math.sin(a))
		local m = c + d * r * 0.55 + V(0, r * 0.18, 0)
		local e = c + d * r - V(0, r * dr, 0)
		local col = side(if i % 2 == 0 then color else Kit.scale(color, 0.84))
		Kit.block(f, CFrame.lookAt((c + m) / 2, m), V(r * 0.2, r * 0.06, (m - c).Magnitude), col)
		Kit.block(f, CFrame.lookAt((m + e) / 2, e), V(r * 0.16, r * 0.06, (e - m).Magnitude), col)
	end
end
local function palm(f: any, b: Vector3, h: number, trunk: Color3, leaf: Color3, rng: any, r: number?)
	local lean = V(rng:NextNumber(-0.12, 0.12), 1, rng:NextNumber(-0.1, 0.1))
	local n = math.max(3, math.floor(h / 5))
	for i = 0, n - 1 do
		local w = (if i == 0 then 2.8 else 2.2) - i * 0.12
		Kit.block(f, b + lean * (h * (i + 0.5) / n), V(w, h / n + 0.1, w), side(if i % 2 == 0 then trunk else Kit.scale(trunk, 0.86)))
	end
	fronds(f, b + lean * h, 7, r or 7, leaf, rng:NextNumber(0, 1))
end
local function cactus(f: any, b: Vector3, s: number)
	local g, g2 = side(hex("3FAE5A")), side(hex("349A4E"))
	at(f, b, 0, 0, 0, 2.4 * s, 11 * s, 2.4 * s, g)
	at(f, b, -2.4 * s, 4 * s, 0, 2.6 * s, 1.6 * s, 1.6 * s, g2)
	at(f, b, -3.2 * s, 4.6 * s, 0, 1.6 * s, 4 * s, 1.6 * s, g2)
	at(f, b, 2.4 * s, 5.6 * s, 0, 2.6 * s, 1.6 * s, 1.6 * s, g2)
	at(f, b, 3.2 * s, 6.2 * s, 0, 1.6 * s, 3.4 * s, 1.6 * s, g2)
end
-- Tapering stack: termite mounds, mesas, stone spires.
local function stack(f: any, b: Vector3, n: number, w: number, h: number, color: Color3, rng: any, taper: number?)
	local y = 0
	for i = 0, n - 1 do
		local k = 1 - (i / n) * (taper or 0.7)
		local hh = h / n
		Kit.block(f, CFrame.new(b + V(rng:NextNumber(-0.06, 0.06) * w, y + hh / 2, 0)) * CFrame.Angles(0, rng:NextNumber(-0.25, 0.25), 0), V(w * k, hh, w * k * 0.86), side(Kit.scale(color, 0.9 + (i % 2) * 0.14)))
		y += hh
	end
end
local function kelp(f: any, b: Vector3, h: number, color: Color3)
	local n = math.floor(h / 3)
	for i = 0, n - 1 do
		local s = if i % 2 == 0 then 1 else -1
		Kit.block(f, CFrame.new(b + V(s * 0.5, i * 3 + 1.5, 0)) * CFrame.Angles(0, 0, s * 0.38), V(0.9, 3.4, 0.9), side(color))
		Kit.block(f, CFrame.new(b + V(s * 1.7, i * 3 + 2.2, 0)) * CFrame.Angles(0, 0, s * -0.7), V(2.2, 1, 0.5), side(Kit.scale(color, 1.12)))
	end
end
local function coral(f: any, b: Vector3, s: number, color: Color3, material: any?)
	local c = if material then color else side(color)
	for i = -2, 2 do
		Kit.block(f, CFrame.new(b + V(i * 0.8 * s, 1.6 * s, (i % 2) * 0.7 * s)) * CFrame.Angles(0, 0, -i * 0.32), V(0.7 * s, (3.6 - math.abs(i) * 0.5) * s, 0.7 * s), c, material)
	end
end
-- Tiered conifer; `snow` caps every tier in white.
local function pine(f: any, b: Vector3, h: number, w: number, color: Color3, rng: any, snow: boolean?, tiers: number?)
	local n = tiers or 6
	local trunk = h * 0.12
	at(f, b, 0, 0, 0, w * 0.16, trunk + 1, w * 0.16, side(hex("3A2A34")))
	at(f, b, 0, 0, 0, w * 0.34, h * 0.03, w * 0.34, side(hex("3A2A34")))
	local th = (h - trunk) / n
	for i = 0, n - 1 do
		local k = 1 - i / n
		local ww = w * (0.14 + 0.86 * k)
		local cf = CFrame.new(b + V(0, trunk + th * (i + 0.5), 0)) * CFrame.Angles(0, rng:NextNumber(-0.3, 0.3) + i * 0.78, 0)
		Kit.block(f, cf, V(ww, th * 0.72, ww), side(Kit.scale(color, 0.86 + (i % 2) * 0.16)))
		Kit.block(f, cf * CFrame.new(0, th * 0.4, 0), V(ww * 0.72, th * 0.4, ww * 0.72), side(Kit.scale(color, 0.94)))
		if snow then
			Kit.block(f, cf * CFrame.new(0, th * 0.38, 0), V(ww * 1.02, th * 0.12, ww * 1.02), side(hex("EEF4F8")))
		end
	end
	if snow then
		at(f, b, 0, h, 0, w * 0.13, h * 0.06, w * 0.13, side(hex("F4F8FB")))
	end
end
local function spikes(f: any, b: Vector3, s: number, color: Color3, rng: any, material: any?)
	for i = 1, 5 do
		local a = i * 1.3
		local h = rng:NextNumber(5, 12) * s
		local w = rng:NextNumber(1.2, 2.2) * s
		local cf = CFrame.new(b + V(math.cos(a) * 1.7 * s, h / 2, math.sin(a) * 1.4 * s)) * CFrame.Angles(math.sin(a) * 0.16, a, -math.cos(a) * 0.16)
		Kit.block(f, cf, V(w, h, w), if material then color else side(Kit.scale(color, 0.9 + 0.05 * i)), material)
		Kit.block(f, cf * CFrame.new(0, h * 0.58, 0), V(w * 0.55, h * 0.2, w * 0.55), if material then color else side(Kit.scale(color, 1.1)), material)
	end
end
ZoneProps.kit = { along = along, crown = crown, limb = limb, deadTree = deadTree, rocks = rocks, fronds = fronds, palm = palm, stack = stack, kelp = kelp, coral = coral, pine = pine, spikes = spikes }

---------------------------------------------------------------- areas
-- The wood past the opening stretch, in the same shapes and greens.
local GREENS = { "35B41E", "3DBE1E", "4CC822", "2FA81E" }
local function mushroom(f: any, b: Vector3, s: number, cap: string)
	at(f, b, 0, 0, 0, 1.1 * s, 2.4 * s, 1.1 * s, side(hex("F4E8D0")))
	at(f, b, 0, 2.2 * s, 0, 4 * s, 1.3 * s, 4 * s, side(hex(cap)))
	at(f, b, 0, 3.4 * s, 0, 2.6 * s, 0.8 * s, 2.6 * s, side(hex(cap)))
	for i, q in { { -1, 2.02, 0.4 }, { 1, 2.02, -0.6 }, { 0.2, 2.02, 1.1 } } do
		at(f, b, q[1] * s, (2.5 + (i % 2) * 0.3) * s, 2.02 * s, 0.7 * s, 0.6 * s, 0.1, side(hex("FFF8EC")))
	end
end
local function flowers(f: any, b: Vector3, rng: any)
	for i = 1, 5 do
		local x, z = rng:NextNumber(-3, 3), rng:NextNumber(-3, 3)
		at(f, b, x, 0, z, 0.24, 1.3, 0.24, side(hex("2FA81E")))
		at(f, b, x, 1.3, z, 1, 0.5, 1, side(hex(({ "FF6A8C", "FFD83A", "FFFFFF", "B47CF8", "FF9A3C" })[i])))
	end
end
local function log(f: any, b: Vector3, rng: any)
	local a = rng:NextNumber(0, 3)
	Kit.cylinder(f, CFrame.new(b + V(0, 1.5, 0)) * CFrame.Angles(0, a, 0), 10, 3, side(hex("8E4530")))
	for q = -1, 1, 2 do
		Kit.cylinder(f, CFrame.new(b + V(0, 1.5, 0)) * CFrame.Angles(0, a, 0) * CFrame.new(q * 5, 0, 0), 0.2, 2.4, side(hex("D89A6A")))
	end
	Kit.block(f, CFrame.new(b + V(0, 2.9, 0)) * CFrame.Angles(0, a, 0), V(4, 0.5, 2), side(hex("5CC81C")))
end
function ZoneProps.Forest(f: any, z: any, yield: any)
	local rng = Random.new(101)
	local g1, g2 = hex("7FE31F"), hex("53D010")
	local n = 0
	local function oak(b: Vector3)
		n += 1
		Props.oak(f, b, 0.9 + (n % 3) * 0.08, hex(GREENS[n % 4 + 1]), if n % 2 == 0 then hex("A0542E") else nil)
	end
	along(rng, z.from, z.to, 26, "lane", {
		oak,
		function(b) Props.mound(f, b.X - 5, b.Z + 3.6, b.X + 5, b.Z - 3.6, FY, 4, g1, g2, true) Props.mound(f, b.X - 7, b.Z + 2, b.X - 5, b.Z - 2.6, FY, 2.4, g1, g2, true) end,
		function(b) Props.stump(f, b, 0.74) end,
		oak,
		function(b) mushroom(f, b, 1.1, "E8302A") mushroom(f, b + V(3.4, 0, 1.4), 0.7, "F08A2C") end,
		function(b) Props.rock(f, b, 0.9, hex("8AA6CF")) end,
		function(b) log(f, b, rng) end,
	})
	along(rng, z.from, z.to, 23, "lane", { function(b) flowers(f, b, rng) end, function(b) Props.grassTuft(f, b, 1.1, hex("5FD322")) Props.grassTuft(f, b + V(1.4, 0, 1), 0.8, hex("3CB81E")) end })
	yield()
end
function ZoneProps.ForestLedges(f: any, z: any, yield: any)
	local rng = Random.new(102)
	local n = 0
	along(rng, z.from, z.to, 24, "ledge", {
		function(b) Props.bushTree(f, b, 1, hex("7CDC1E"), nil, true) end,
		function(b) n += 1 Props.oak(f, b, 1, hex(GREENS[n % 4 + 1]), hex("A34D33")) end,
		function(b) Props.mound(f, b.X - 6, b.Z + 5, b.X + 6, b.Z - 5, LY, 5, hex("8CDC26"), hex("5CC81C"), true) end,
		function(b) mushroom(f, b, 1.8, "E8302A") end,
		function(b) Props.bushTree(f, b, 1.1, hex("9ED82A")) end,
		function(b) Props.stump(f, b, 0.9) flowers(f, b + V(7, 0, 2), rng) end,
	})
	yield()
	along(rng, z.from + 40, z.to, 30, "rim", {
		function(b) Props.oak(f, b, 1.15, hex("8FDB1E"), hex("A34D33")) end,
		function(b) Props.bushTree(f, b, 1.4, hex("7CDC1E")) end,
		function(b) Props.oak(f, b, 1.3, hex("B8C83A"), hex("A34D33")) end,
	})
end
function ZoneProps.Savanna(f: any, z: any, yield: any)
	local rng = Random.new(202)
	local function acacia(b: Vector3, s: number)
		local bark = hex("9A7468")
		at(f, b, 0, 0, 0, 5 * s, 2 * s, 4.6 * s, side(bark))
		at(f, b, 0, 0, 0, 3.8 * s, 9 * s, 3.6 * s, side(bark))
		at(f, b, 0, 9 * s, 0, 3 * s, 7 * s, 3 * s, side(Kit.scale(bark, 1.1)))
		limb(f, b + V(0, 13 * s, 0), b + V(-6 * s, 18 * s, 0), 1.2 * s, side(bark))
		limb(f, b + V(0, 13 * s, 0), b + V(6 * s, 19 * s, 1), 1.2 * s, side(bark))
		crown(f, b + V(0, 18 * s, 0), 14 * s, 2 * s, hex("6CCB34"), rng, 4)
	end
	local function flat(b: Vector3, s: number)
		-- dark forked trunk under a green parasol: the silhouettes along the ledge
		local d = side(hex("3A2C52"))
		limb(f, b, b + V(0.3 * s, 4.5 * s, 0), 1.5 * s, d)
		for _, q in { { -4.2, 8.4, 0 }, { -1.4, 9, 1 }, { 1.8, 9, -1 }, { 4.6, 8.6, 0 } } do
			limb(f, b + V(0.3 * s, 3.8 * s, 0), b + V(q[1] * s, q[2] * s, q[3] * s), 0.75 * s, d)
		end
		local g = hex("3FA44A")
		at(f, b, 0, 8.6 * s, 0, 14 * s, 1.5 * s, 9 * s, side(g))
		at(f, b, 0.6 * s, 10 * s, 0, 9.4 * s, 1.2 * s, 7 * s, side(Kit.scale(g, 1.12)))
		at(f, b, -5.4 * s, 7.8 * s, 1.4 * s, 5 * s, 1.1 * s, 5 * s, side(Kit.scale(g, 0.86)))
	end
	local function baobab(b: Vector3, s: number)
		local bark = side(hex("94708A"))
		at(f, b, 0, 0, 0, 3.6 * s, 7 * s, 3.4 * s, bark)
		at(f, b, 0, 0, 0, 5 * s, 1.6 * s, 4.6 * s, bark)
		for _, q in { { -5, 11 }, { 0.3, 13.5 }, { 5.4, 11.5 } } do
			limb(f, b + V(0, 6 * s, 0), b + V(q[1] * s, q[2] * s, 0), 1.7 * s, bark)
			at(f, b, q[1] * s, (q[2] - 0.4) * s, 0, 4.6 * s, 1.7 * s, 4.4 * s, side(hex("4CA84C")))
			at(f, b, q[1] * s, (q[2] + 1.2) * s, 0, 3 * s, 1 * s, 3 * s, side(hex("5CBC54")))
		end
	end
	acacia(V(-27, FY, -205), 1.1)
	acacia(V(22, FY, -226), 1.05)
	Props.mound(f, 21, -148, 29, -155, FY, 3.4, hex("5FC43A"), hex("4CB02C"))
	Props.mound(f, 23, -149, 27, -154, FY + 3.4, 1.8, hex("5FC43A"), hex("4CB02C"))
	stack(f, V(28, FY, -184), 7, 6, 13, hex("9C5A46"), rng, 0.75)
	stack(f, V(-29, FY, -164), 6, 6, 11, hex("9C5A46"), rng, 0.75)
	rocks(f, V(24, FY, -196), 1.5, hex("B07A5C"), rng)
	rocks(f, V(-22, FY, -232), 1.4, hex("8C7C94"), rng)
	Kit.box(f, 18, FY, -214, 26, FY + 0.18, -221, hex("4FC8E4"))
	deadTree(f, V(17, FY, -168), 1.2, hex("33284A"), rng)
	deadTree(f, V(-24, FY, -186), 1.3, hex("33284A"), rng)
	for i, q in { { 42, -156, 1.1 }, { 45, -182, 1.25 }, { 40, -205, 1.1 }, { 44, -230, 1.2 }, { -46, -152, 1.25 }, { -44, -178, 1.2 }, { -47, -204, 1.1 }, { -43, -230, 1.2 } } do
		flat(V(q[1], LY, q[2]), q[3])
	end
	yield()
	along(rng, z.from, z.to, 30, "rim", { function(b) baobab(V(if b.X < 0 then L - LEDGE - 5 else R + LEDGE + 5, b.Y, b.Z), 1.15) end, function(b) flat(b, 1.3) end })
	along(rng, z.from, z.to, 16, "lane", { function(b)
		fronds(f, b + V(0, 0.8, 0), 6, 3, hex("B89A5C"), 0, -0.4)
	end, function(b) Props.grassTuft(f, b, 1.2, hex("D9C04A")) end })
end
function ZoneProps.Desert(f: any, z: any, yield: any)
	local rng = Random.new(303)
	along(rng, z.from, z.to, 15, "lane", {
		function(b) palm(f, b, 11, hex("8E6A4C"), hex("B4B85A"), rng, 6) end,
		function(b) stack(f, b, 4, 8, 9, hex("B07850"), rng, 0.4) end,
		function(b) cactus(f, b, 0.9) end,
	})
	along(rng, z.from, z.to, 15, "ledge", {
		function(b) cactus(f, b, 1.1) end,
		function(b) palm(f, b, 15, hex("7C5E4C"), hex("9CB85A"), rng) end,
		function(b) rocks(f, b, 1.5, hex("C08C62"), rng) end,
	})
	along(rng, z.from, z.to, 34, "rim", { function(b) palm(f, b, 20, hex("6E564C"), hex("8CB45C"), rng, 8) end, function(b) stack(f, b, 5, 10, 13, hex("B88A66"), rng, 0.5) end })
end
function ZoneProps.Jungle(f: any, z: any, yield: any)
	local rng = Random.new(404)
	local function giant(b: Vector3, s: number)
		at(f, b, 0, 0, 0, 5 * s, 3 * s, 5 * s, side(hex("4A3030")))
		at(f, b, 0, 0, 0, 3.6 * s, 17 * s, 3.6 * s, side(hex("543838")))
		crown(f, b + V(0, 15 * s, 0), 14 * s, 3.6 * s, hex("22AE34"), rng, 4)
		for i = -1, 1 do
			at(f, b, i * 6 * s, 9 * s, 2 * i, 0.5 * s, 7 * s, 0.5 * s, side(hex("2C9A3C")))
		end
	end
	along(rng, z.from, z.to, 17, "lane", { function(b) giant(b, 0.95) end, function(b) fronds(f, b + V(0, 1, 0), 8, 5, hex("38C44C"), 0, -0.2) end })
	along(rng, z.from, z.to, 20, "ledge", { function(b) giant(b, 1.1) end, function(b) palm(f, b, 17, hex("5A4440"), hex("2FB848"), rng, 8) end, function(b) fronds(f, b + V(0, 1, 0), 8, 6, hex("38C44C"), 0, -0.3) end })
	yield()
	along(rng, z.from, z.to, 30, "rim", { function(b) palm(f, b, 22, hex("54403E"), hex("2CB04A"), rng, 9) end, function(b) giant(b, 1.35) end })
	along(rng, z.from, z.to, 18, "lane", { function(b)
		at(f, b, 0, 0, 0, 0.4, 2.4, 0.4, side(hex("2C9A3C")))
		fronds(f, b + V(0, 2.4, 0), 5, 1.8, hex("E83A3A"), 0, -0.3)
	end, function(b) rocks(f, b, 0.7, hex("5E6E8A"), rng) end })
end
function ZoneProps.Ocean(f: any, z: any, yield: any)
	local rng = Random.new(505)
	local g = hex("7CBC2E")
	local function whiteCoral(b: Vector3, s: number)
		local w = side(hex("DCE4F4"))
		limb(f, b, b + V(0, 7 * s, 0), 1.2 * s, w)
		for _, q in { { -3.4, 9 }, { 3.2, 10 }, { -1.4, 11 }, { 1.6, 8 } } do
			local t = b + V(q[1] * s, q[2] * s, 0)
			limb(f, b + V(0, 4 * s, 0), t, 0.9 * s, w)
			Kit.block(f, t, V(1.1 * s, 1.1 * s, 1.1 * s), hex("5CF2F0"), NEON)
		end
	end
	local function orangeCoral(b: Vector3, s: number)
		local c, c2 = side(hex("C88A5C")), side(hex("E0A468"))
		for i = -1, 1 do
			at(f, b, i * 2 * s, 0, 0, 0.9 * s, (6 + i) * s, 0.9 * s, c)
			at(f, b, i * 2.6 * s, (6 + i) * s, 0, 4 * s, 0.9 * s, 2.6 * s, c2)
		end
		at(f, b, 0, 9 * s, 0, 5 * s, 0.9 * s, 3 * s, c2)
	end
	along(rng, z.from, z.to, 21, "lane", { function(b) kelp(f, b, 19, g) end, function(b) rocks(f, b, 1.2, hex("5478B8"), rng) end, function(b) coral(f, b, 1.3, hex("F07838")) end, function(b) whiteCoral(b, 0.8) end, function(b) kelp(f, b, 13, hex("4CB04C")) end, function(b) coral(f, b, 1.1, hex("8A4AE0")) end })
	along(rng, z.from, z.to, 27, "ledge", { function(b) kelp(f, b, 24, g) end, function(b) orangeCoral(b, 1.2) end, function(b) rocks(f, b, 1.4, hex("4868B4"), rng) end, function(b) coral(f, b, 1.8, hex("E84A8C")) end, function(b) whiteCoral(b, 1.3) end })
	along(rng, z.from, z.to, 55, "rim", { function(b) kelp(f, b, 27, hex("5CA83C")) end, function(b) rocks(f, b, 1.8, hex("4868B4"), rng) end })
end
function ZoneProps.Winter(f: any, z: any, yield: any)
	local rng = Random.new(808)
	local teal = hex("1F4C52")
	local ice = hex("6CCAEC")
	along(rng, z.from, z.to, 24, "lane", { function(b) pine(f, b, 14, 7, teal, rng, true, 5) end, function(b) rocks(f, b, 1.1, hex("C4D0E0"), rng) end, function(b) spikes(f, b, 0.7, ice, rng) end, function(b) deadTree(f, b, 0.8, hex("3A4458"), rng) end })
	along(rng, z.from, z.to, 32, "ledge", { function(b) pine(f, b, 26, 13, teal, rng, true, 7) end, function(b) spikes(f, b, 1.1, ice, rng) end, function(b) pine(f, b, 17, 9, teal, rng, true, 5) end, function(b) deadTree(f, b, 1.3, hex("3A4458"), rng) end })
	yield()
	along(rng, z.from, z.to, 40, "rim", { function(b) pine(f, b, 33, 15, teal, rng, true, 7) end, function(b) spikes(f, b, 1.6, ice, rng) end })
end


local YELLOW = hex("FFF08A")
local function box(f: any, x0: number, y0: number, z0: number, x1: number, y1: number, z1: number, c: Color3, m: any?, t: number?): any
	return Kit.box(f, x0, y0, z0, x1, y1, z1, if m then c else side(c), m, t)
end
-- A hanging line between two points: n straight pieces following a sag.
local function rope(f: any, a: Vector3, b: Vector3, sag: number, n: number, w: number, c: Color3, each: any?)
	local prev = a
	for i = 1, n do
		local t = i / n
		local p = a:Lerp(b, t) - V(0, sag * 4 * t * (1 - t), 0)
		limb(f, prev, p, w, side(c))
		if each then
			each(p, i)
		end
		prev = p
	end
end

function ZoneProps.Volcano(f: any, z: any, yield: any)
	local rng = Random.new(1111)
	local dark = hex("1E2050")
	local lava, hot = hex("FF7A1C"), hex("FFC23A")
	local function pool(b: Vector3)
		at(f, b, 0, 0, 0, 13, 0.8, 9, side(hex("8E2A30")))
		at(f, b, 0, 0.5, 0, 10, 0.6, 6.4, hot, NEON)
		at(f, b, 5, 0, 3, 4, 1.6, 3, side(hex("6A2230")))
	end
	local function cracked(b: Vector3)
		at(f, b, 0, 0, 0, 4, 9, 3.4, side(dark))
		at(f, b, 0, 1, 1.75, 1, 6.6, 0.2, lava, NEON)
		at(f, b, 2.4, 0, 0.6, 2.4, 5, 2.4, side(Kit.scale(dark, 1.2)))
	end
	along(rng, z.from, z.to, 24, "lane", { cracked, function(b) spikes(f, b, 0.75, dark, rng) end, function(b)
		at(f, b, 0, 0, 0, 7, 0.3, 4, lava, NEON)
	end, function(b) rocks(f, b, 1, hex("34305E"), rng) end })
	along(rng, z.from, z.to, 36, "ledge", { pool, function(b) spikes(f, b, 1.1, hex("5A1C34"), rng) end, function(b) spikes(f, b, 1.4, dark, rng) end })
	yield()
	along(rng, z.from, z.to, 34, "rim", { function(b) spikes(f, b, 2.1, dark, rng) end, function(b) spikes(f, b, 2.6, hex("171A44"), rng) end, function(b)
		stack(f, b, 7, 9, 30, dark, rng, 0.75)
		at(f, b, 0, 6, 4.2, 1.6, 12, 0.4, lava, NEON)
	end })
end
ZoneProps["Ancient Ruins"] = function(f: any, z: any, yield: any)
	local rng = Random.new(1212)
	local white, grey = hex("EEF2F4"), hex("D4DCE2")
	local function column(b: Vector3, h: number, w: number)
		at(f, b, 0, 0, 0, w * 1.7, h * 0.07, w * 1.7, side(grey))
		Kit.post(f, b + V(0, h * 0.07, 0), h * 0.86, w, side(white))
		at(f, b, 0, h * 0.93, 0, w * 1.6, h * 0.07, w * 1.6, side(grey))
	end
	local function temple(b: Vector3, s: number)
		at(f, b, 0, 0, 0, 16 * s, 1.4 * s, 8 * s, side(grey))
		for i = -1.5, 1.5 do
			Kit.post(f, b + V(i * 4 * s, 1.4 * s, 0), 13 * s, 2.4 * s, side(white))
		end
		at(f, b, 0, 14.4 * s, 0, 17 * s, 2.6 * s, 8 * s, side(white))
		at(f, b, 0, 17 * s, 0, 18.4 * s, 1 * s, 9 * s, side(grey))
	end
	local function cypress(b: Vector3, s: number)
		at(f, b, 0, 0, 0, 1.2 * s, 3 * s, 1.2 * s, side(hex("5A3E34")))
		for i, q in { { 3.6, 4 }, { 4.6, 4.4 }, { 4.2, 4.2 }, { 3, 3.6 }, { 1.6, 2.6 } } do
			Kit.block(f, CFrame.new(b + V(0, (0.6 + i * 3.4) * s, 0)) * CFrame.Angles(0, i * 0.5, 0), V(q[1] * s, 3.9 * s, q[1] * s), side(Kit.scale(hex("1E8A3C"), 0.86 + (i % 2) * 0.16)))
		end
	end
	local function bonsai(b: Vector3, s: number)
		Kit.frustum(f, CFrame.new(b), 6, 4.4 * s, 0, 2.6 * s, 5 * s, 0.6, function(i) return side(if i % 2 == 0 then white else hex("5C6070")) end)
		at(f, b, 0, 0.4 * s, 0, 5 * s, 4 * s, 5 * s, side(grey))
		at(f, b, 0, 4 * s, 0, 2.4 * s, 7 * s, 2.4 * s, side(hex("8C8890")))
		crown(f, b + V(0, 10.4 * s, 0), 11 * s, 2 * s, hex("2FA84C"), rng, 3)
	end
	local function pagoda(b: Vector3, s: number)
		for i = 0, 4 do
			local w = (13 - i * 2.4) * s
			at(f, b, 0, i * 3.4 * s, 0, w, 2.6 * s, w, side(white))
			at(f, b, 0, (i * 3.4 + 2.6) * s, 0, w * 0.84, 0.8 * s, w * 0.84, side(hex("B8C4CC")))
		end
	end
	along(rng, z.from, z.to, 26, "lane", { function(b) column(b, 11, 2.4) end, function(b) cypress(b, 0.8) end, function(b) at(f, b, 0, 0, 0, 7, 4, 5, side(white)) at(f, b, 1, 4, 0, 4, 2, 4, side(grey)) end, function(b) bonsai(b, 0.7) end, function(b) pagoda(b, 0.6) end })
	along(rng, z.from, z.to, 42, "ledge", { function(b) cypress(b, 1.1) end, function(b) bonsai(b, 1.1) end, function(b) column(b, 17, 3) end, function(b) temple(b, 0.75) end, function(b) pagoda(b, 0.9) end })
	yield()
	along(rng, z.from, z.to, 56, "rim", { function(b) temple(b, 1.2) end, function(b) cypress(b, 1.6) end, function(b) bonsai(b, 1.7) end, function(b) pagoda(b, 1.3) end })
end
ZoneProps["Mythical Paradise"] = function(f: any, z: any, yield: any)
	local rng = Random.new(1313)
	local bark = hex("1A1440")
	local function pink(b: Vector3, s: number)
		limb(f, b, b + V(1 * s, 9 * s, 0), 2.4 * s, side(bark))
		at(f, b, 0, 0, 0, 5 * s, 1 * s, 5 * s, side(bark))
		local c = hex("F03CC8")
		at(f, b, 0, 8.6 * s, 0, 13 * s, 2.4 * s, 11 * s, c)
		at(f, b, 1 * s, 10.8 * s, 0, 9 * s, 2.2 * s, 8 * s, Kit.scale(c, 1.15))
		at(f, b, -4 * s, 7.4 * s, 1 * s, 6 * s, 1.6 * s, 6 * s, Kit.scale(c, 0.88))
		for i = -2, 2 do
			at(f, b, i * 2.8 * s, (5.4 + (i % 2)) * s, 4.4 * s, 0.7 * s, 3 * s, 0.3 * s, hex("FF4FD0"), NEON)
		end
	end
	local function teal(b: Vector3, s: number)
		limb(f, b, b + V(-0.6 * s, 11 * s, 0), 2.6 * s, side(bark))
		at(f, b, 0, 0, 0, 5.4 * s, 1 * s, 5 * s, side(bark))
		local c = hex("52C4CC")
		at(f, b, 0, 10.6 * s, 0, 13 * s, 2.6 * s, 11 * s, side(c))
		at(f, b, 0.6 * s, 13 * s, 0, 8.6 * s, 2.4 * s, 8 * s, side(Kit.scale(c, 1.14)))
		at(f, b, 4.4 * s, 9.6 * s, 1, 6 * s, 1.8 * s, 6 * s, side(Kit.scale(c, 0.86)))
		for i = -2, 2 do
			for k = 0, 1 do
				at(f, b, i * 2.6 * s, (8.4 - k * 2 - (i % 2)) * s, 4.6 * s, 0.6 * s, 0.6 * s, 0.6 * s, hex("6CF4FF"), NEON)
			end
		end
	end
	local function crystal(b: Vector3, s: number)
		for i = 0, 2 do
			Kit.block(f, CFrame.new(b + V((i - 1) * 1.6 * s, (2.4 + (i % 2) * 1.4) * s, 0)) * CFrame.Angles(0, 0.7, (i - 1) * -0.3), V(1.3 * s, (4.6 + (i % 2) * 2) * s, 1.3 * s), hex("58E8FF"), NEON)
		end
	end
	local function rose(b: Vector3)
		for i = 0, 4 do
			local a = i * 1.257
			at(f, b, math.cos(a) * 2.4, 0.5, math.sin(a) * 2.4, 3, 2, 3, side(hex("F07AC0")))
		end
		at(f, b, 0, 1, 0, 2.6, 2.4, 2.6, side(hex("FF9AD4")))
	end
	along(rng, z.from, z.to, 24, "lane", { function(b) teal(b, 0.75) end, function(b) crystal(b, 0.8) end, function(b) pink(b, 0.75) end, rose })
	along(rng, z.from, z.to, 38, "ledge", { function(b) pink(b, 1.1) end, function(b) teal(b, 1.15) end, function(b) crystal(b, 1.2) end })
	yield()
	along(rng, z.from, z.to, 52, "rim", { function(b) pink(b, 1.5) end, function(b) teal(b, 1.6) end, function(b) stack(f, b, 4, 9, 13, hex("201C5A"), rng, 0.3) end })
end

-- Three-bladed warning sign on a face pointing at the approaching camera (+Z).
local function radiation(f: any, p: Vector3, s: number)
	Kit.cylinder(f, CFrame.new(p) * CFrame.Angles(0, math.pi / 2, 0), 0.3, 4 * s, side(hex("1A1A22")))
	Kit.cylinder(f, CFrame.new(p + V(0, 0, 0.12)) * CFrame.Angles(0, math.pi / 2, 0), 0.3, 3.6 * s, side(hex("F2D21E")))
	for i = 0, 2 do
		local a = i * math.pi * 2 / 3 + math.pi / 2
		local z = 0.34
		Kit.triangle(f, p + V(0, 0, z), p + V(math.cos(a - 0.5) * 1.6 * s, math.sin(a - 0.5) * 1.6 * s, z), p + V(math.cos(a + 0.5) * 1.6 * s, math.sin(a + 0.5) * 1.6 * s, z), 0.1, side(hex("1A1A22")))
	end
end
ZoneProps["Nuclear Wasteland"] = function(f: any, z: any, yield: any)
	local rng = Random.new(1717)
	local toxic, toxic2 = hex("3CF05A"), hex("4CF028")
	-- slime channels and pipes along the lane
	for s = -1, 1, 2 do
		local x = if s < 0 then L else R
		box(f, x, FY, z.from, x - s * 9, FY + 0.24, z.to, toxic2, NEON)
		box(f, x - s * 9, FY, z.from, x - s * 10, FY + 1.2, z.to, hex("B4582C"))
		for k = 0, 1 do
			Kit.cylinder(f, CFrame.new(x - s * (1.4 + k * 2.6), FY + 3.4 + k * 2.4, (z.from + z.to) / 2) * CFrame.Angles(0, math.pi / 2, 0), z.from - z.to, 2, side(hex("7C88A8")))
		end
	end
	local function windows(b: Vector3, w: number, h: number, d: number, nx: number, ny: number)
		-- lit faces: towards the camera and towards the lane
		local lane = if b.X < 0 then 1 else -1
		for i = 0, nx - 1 do
			for k = 0, ny - 1 do
				if (i * 3 + k * 5) % 4 ~= 0 then
					local y = h * (k + 0.55) / ny
					local u = (i + 0.5) / nx - 0.5
					Kit.block(f, b + V(u * w * 0.86, y, d / 2 + 0.1), V(w / nx * 0.56, h / ny * 0.5, 0.3), toxic, NEON)
					Kit.block(f, b + V(lane * (w / 2 + 0.1), y, u * d * 0.86), V(0.3, h / ny * 0.5, d / nx * 0.56), toxic, NEON)
				end
			end
		end
	end
	local function block(b: Vector3, s: number)
		local w, h, d = 22 * s, 20 * s, 18 * s
		at(f, b, 0, 0, 0, w, h, d, side(hex("46587E")))
		at(f, b, 0, h, 0, w * 1.05, 1.2 * s, d * 1.05, side(hex("2C3A60")))
		at(f, b, w * 0.2, h, 0, 5 * s, 4 * s, 5 * s, side(hex("5A6C92")))
		windows(b, w, h, d, 4, 3)
	end
	local function highrise(b: Vector3, s: number)
		local w, h, d = 15 * s, 40 * s, 14 * s
		at(f, b, 0, 0, 0, w, h, d, side(hex("2C335C")))
		windows(b, w, h, d, 3, 5)
		-- floors left bare where the walls have gone
		for k = 1, 4 do
			at(f, b, 0, k * h / 5, 0, w * 1.08, 0.9 * s, d * 1.08, side(hex("7482A8")))
		end
		for q = -1, 1, 2 do
			at(f, b, q * w * 0.46, h, 0, 0.9 * s, (5 + q * 2) * s, 0.9 * s, side(hex("2C3A60")))
		end
	end
	local function cooling(b: Vector3, s: number)
		local c, c2 = side(hex("C4CEE0")), side(hex("B4C0D6"))
		local shade = function(i) return if i % 2 == 0 then c else c2 end
		Kit.ring(f, CFrame.new(b), 14, 19 * s, 0, 13.4 * s, 20 * s, 0.8, shade)
		Kit.ring(f, CFrame.new(b), 14, 13.4 * s, 20 * s, 13 * s, 30 * s, 0.8, shade)
		Kit.ring(f, CFrame.new(b), 14, 13 * s, 30 * s, 15 * s, 36 * s, 0.8, function() return side(hex("C81E7C")) end)
		Kit.ring(f, CFrame.new(b), 14, 15 * s, 36 * s, 15.6 * s, 40 * s, 0.8, shade)
	end
	local function dome(b: Vector3, s: number)
		at(f, b, 0, 0, 0, 20 * s, 9 * s, 16 * s, side(hex("6E80A4")))
		at(f, b, 0, 9 * s, 0, 21 * s, 1 * s, 17 * s, side(hex("93A4C4")))
		for i = 0, 3 do
			Kit.post(f, b + V(0, (10 + i * 1.6) * s, 0), 1.7 * s, (13 - i * 3) * s, side(Kit.scale(hex("93A4C4"), 1 + (i % 2) * 0.1)))
		end
		windows(b, 20 * s, 9 * s, 16 * s, 5, 1)
		radiation(f, b + V(-6 * s, 3 * s, 8.3 * s), 0.8 * s)
	end
	local function container(b: Vector3, s: number, c: Color3)
		Kit.block(f, CFrame.new(b + V(0, 3.6 * s, 0)) * CFrame.Angles(0, rng:NextNumber(-0.3, 0.3), 0), V(8 * s, 7.2 * s, 20 * s), side(c))
		radiation(f, b + V(0, 4 * s, 10.7 * s), 0.8 * s)
	end
	local function barrels(b: Vector3)
		for i = -1, 1 do
			Kit.post(f, b + V(i * 2.6, 0, (i % 2) * 1.4), 3.6, 2.2, side(hex("E8C022")))
			Kit.post(f, b + V(i * 2.6, 1.3, (i % 2) * 1.4), 0.8, 2.3, side(hex("22222C")))
		end
	end
	local function slime(b: Vector3, s: number)
		spikes(f, b, s * 0.7, hex("78FF5A"), rng, NEON)
	end
	local function waterTower(b: Vector3, s: number)
		for qx = -1, 1, 2 do
			for qz = -1, 1, 2 do
				limb(f, b + V(qx * 6 * s, 0, qz * 6 * s), b + V(qx * 4 * s, 14 * s, qz * 4 * s), 0.9 * s, side(hex("3A4668")))
			end
		end
		Kit.post(f, b + V(0, 14 * s, 0), 8 * s, 13 * s, side(hex("A84E40")))
		Kit.steppedCone(f, b + V(0, 22 * s, 0), 3 * s, 13 * s, 3, side(hex("8C4038")))
	end
	local function pylon(b: Vector3, s: number)
		local c = side(hex("2C3A60"))
		for q = -1, 1, 2 do
			limb(f, b + V(q * 4 * s, 0, 0), b + V(q * 1 * s, 30 * s, 0), 0.7 * s, c)
			limb(f, b + V(q * 4 * s, 0, 0), b + V(-q * 2.6 * s, 12 * s, 0), 0.5 * s, c)
		end
		at(f, b, 0, 22 * s, 0, 16 * s, 0.8 * s, 0.8 * s, c)
		at(f, b, 0, 28 * s, 0, 12 * s, 0.8 * s, 0.8 * s, c)
	end
	-- warning gantry standing on both ledges
	local function gantry(zz: number)
		local x0, x1 = L - 9, R + 9
		local y = LY + 19
		box(f, x0 - 1, y, zz + 1.4, x1 + 1, y + 4, zz - 1.4, hex("1C1C26"))
		local n = 26
		for i = 0, n - 1 do
			local x = x0 + (x1 - x0) * (i + 0.5) / n
			Kit.block(f, CFrame.new(x, y + 2, zz + 1.6) * CFrame.Angles(0, 0, -0.6), V(1.7, 4, 0.3), side(hex("F0D21C")))
		end
		for q = -1, 1, 2 do
			local x = if q < 0 then x0 else x1
			for k = -1, 1, 2 do
				at(f, V(x + k * 2.6, LY, zz), 0, 0, 0, 0.9, 19, 0.9, side(hex("3A4870")))
				limb(f, V(x + k * 2.6, LY, zz), V(x - k * 2.6, LY + 9, zz), 0.6, side(hex("3A4870")))
				limb(f, V(x + k * 2.6, LY + 9, zz), V(x - k * 2.6, LY + 18, zz), 0.6, side(hex("3A4870")))
			end
			at(f, V(x, LY, zz), 0, 0, 0, 8, 0.8, 4, side(hex("7C88A8")))
			at(f, V(x, y + 4, zz), 0, 0, 0, 4, 2, 2, hex("FFC83C"), NEON)
		end
		local c = V(Config.LANE_X, y - 5, zz + 1)
		Kit.block(f, c, V(27, 9.4, 0.8), side(hex("1C1C26")))
		Kit.block(f, c + V(0, 0, 0.2), V(25.6, 8, 0.8), side(hex("F0D21C")))
		radiation(f, c + V(-7, 0, 0.7), 1.7)
		for i = -1, 1 do
			Kit.block(f, c + V(6.6 - i * i * 1.2, i * 2.3, 0.7), V(9.6 - i * i * 2.4, 1.3, 0.3), side(hex("1C1C26")))
		end
	end
	local function flames(b: Vector3, s: number)
		for i = 1, 7 do
			local r = rng:NextNumber(1.6, 3.6) * s
			Kit.ball(f, b + V(rng:NextNumber(-3, 3) * s, (1 + i * 1.7) * s, rng:NextNumber(-2, 2) * s), r * (1.5 - i * 0.12), if i % 2 == 0 then hex("5CFF6A") else hex("2EE85A"), NEON, 0.12 + i * 0.05)
		end
		for i = 0, 3 do
			Kit.block(f, CFrame.new(b + V(0, 0.5, (i - 1.5) * 2.4 * s)) * CFrame.Angles(0, 0.1 * i, 0), V(11 * s, 0.7, 1.4 * s), side(hex("D8C83A")))
		end
	end
	local function bigBarrel(b: Vector3, s: number)
		for i = 0, 4 do
			Kit.cylinder(f, CFrame.new(b + V((i - 2) * 2.8 * s, 3.4 * s, 0)), 2.8 * s, 6.8 * s, side(if i % 2 == 0 then hex("E8D02A") else hex("22222C")))
		end
	end
	local function bridge(zz: number)
		local x0, x1 = L - 3, R + 3
		box(f, x0, LY + 2, zz + 5, x1, LY + 4.4, zz - 5, hex("3A4668"))
		for i = 0, 17 do
			local x = x0 + (x1 - x0) * i / 18
			Kit.block(f, CFrame.new(x + 2.1, LY + 5.4, zz + 5.2) * CFrame.Angles(0, 0, 0.5), V(2.4, 3.2, 0.3), side(if i % 2 == 0 then hex("F0D21C") else hex("1C1C26")))
		end
		box(f, x0, LY + 4, zz + 5.1, x1, LY + 4.4, zz + 4.9, hex("E8C022"))
		box(f, x0, LY + 6.6, zz + 5.1, x1, LY + 7, zz + 4.9, hex("E8C022"))
		for q = -1, 1, 2 do
			local x = if q < 0 then L + 1.4 else R - 1.4
			box(f, x - 1.4, FY, zz + 2, x + 1.4, LY + 2, zz - 2, hex("2C3A60"))
		end
		radiation(f, V(Config.LANE_X, LY + 10, zz + 5.4), 1.3)
	end
	along(rng, z.from, z.to, 25, "lane", { function(b) slime(b, 0.8) end, barrels, function(b) rocks(f, b, 0.9, hex("4C5C84"), rng) end, function(b) flames(b, 0.55) end, function(b) at(f, b, 0, 0, 0, 5, 3, 4, side(hex("6C7CA0"))) at(f, b, 0, 3, 0, 3, 1, 3, toxic, NEON) end })
	gantry(z.from - 26)
	bridge(z.from - 336)
	yield()
	along(rng, z.from - 30, z.to, 40, "ledge", { function(b) block(b, 0.7) end, function(b) container(b, 1, hex("9C3A34")) end, function(b) highrise(b, 0.7) end, function(b) bigBarrel(b, 1) end, function(b) highrise(b, 0.8) end, function(b) flames(b, 1.2) end, function(b) container(b, 1.1, hex("A8432E")) end })
	yield()
	along(rng, z.from, z.to, 46, "rim", { function(b) highrise(b, 1.5) end, function(b) cooling(V(if b.X < 0 then L - LEDGE - 26 else R + LEDGE + 26, b.Y, b.Z), 1.15) end, function(b) block(b, 1.4) end, function(b) waterTower(b, 1) end, function(b) highrise(b, 1.15) end, function(b) dome(b, 1.6) end, function(b) pylon(b, 1.4) end })
end

local RED, WHITE, GOLD = hex("C2185A"), hex("D8D6F4"), hex("DDB23A")
ZoneProps["Cursed Carnival"] = function(f: any, z: any, yield: any)
	local rng = Random.new(1818)
	local violet = hex("6A34C8")
	local function tent(b: Vector3, s: number, c: Color3)
		local n = 10
		local stripe = function(i) return side(if i % 2 == 0 then c else WHITE) end
		Kit.ring(f, CFrame.new(b), n, 7 * s, 0, 7 * s, 6 * s, 0.4, stripe)
		Kit.frustum(f, CFrame.new(b), n, 9.4 * s, 5.6 * s, 0, 14.6 * s, 0.4, stripe)
		Kit.ring(f, CFrame.new(b), n, 8.9 * s, 4.6 * s, 8.9 * s, 5.7 * s, 0.4, side(GOLD))
		at(f, b, 0, 0, 7 * s, 3.4 * s, 4.6 * s, 0.4, side(hex("1C1440")))
		at(f, b, 0, 15 * s, 0, 0.4 * s, 3.4 * s, 0.4 * s, side(GOLD))
		at(f, b, 1.4 * s, 17 * s, 0, 2.6 * s, 1.5 * s, 0.3, side(hex("38A8D8")))
	end
	local function booth(b: Vector3, s: number, c: Color3)
		at(f, b, 0, 0, 0, 11 * s, 4 * s, 7 * s, side(c))
		at(f, b, 0, 4 * s, -2.6 * s, 11 * s, 5 * s, 1 * s, side(Kit.scale(c, 0.8)))
		for i = 0, 5 do
			Kit.block(f, CFrame.new(b + V((i - 2.5) * 2 * s, 9.6 * s, 1.4 * s)) * CFrame.Angles(0.42, 0, 0), V(2 * s, 0.6 * s, 9 * s), side(if i % 2 == 0 then c else WHITE))
		end
		at(f, b, 0, 11 * s, -1.6 * s, 10 * s, 3 * s, 0.6 * s, side(GOLD))
		for i = -2, 2 do
			at(f, b, i * 1.8 * s, 12.2 * s, -1.2 * s, 0.6 * s, 0.6 * s, 0.3, YELLOW, NEON)
		end
	end
	local function pole(b: Vector3, h: number, w: number, a: Color3?, c: Color3?)
		local n = math.floor(h / 3)
		for i = 0, n - 1 do
			Kit.post(f, b + V(0, i * h / n, 0), h / n, w, side(if i % 2 == 0 then (a or RED) else (c or WHITE)))
		end
	end
	local function ferris(b: Vector3, r: number, spin: number)
		local hub = b + V(0, r + 4, 0)
		local n = 14
		for i = 0, n - 1 do
			local a, a2 = (i / n) * math.pi * 2 + spin, ((i + 1) / n) * math.pi * 2 + spin
			local p, q = V(math.cos(a), math.sin(a), 0), V(math.cos(a2), math.sin(a2), 0)
			for k = -1, 1, 2 do
				limb(f, hub + p * r + V(0, 0, k * 1.6), hub + q * r + V(0, 0, k * 1.6), 0.7, side(GOLD))
			end
			limb(f, hub, hub + p * r, 0.45, side(hex("C8D0F0")))
			if i % 2 == 0 then
				Kit.block(f, hub + p * r - V(0, 2, 0), V(3.4, 3, 3.4), side(if i % 4 == 0 then RED else hex("3850D8")))
			end
		end
		Kit.cylinder(f, CFrame.new(hub) * CFrame.Angles(0, math.pi / 2, 0), 5, 4, side(RED))
		for k = -1, 1, 2 do
			limb(f, b + V(k * r * 0.5, 0, 3), hub + V(0, 0, 3), 1.3, side(hex("D8DCF4")))
		end
	end
	local function bench(b: Vector3)
		at(f, b, 0, 1.6, 0, 8, 0.7, 3, side(hex("B8703C")))
		at(f, b, -2.6, 0, 0, 0.8, 1.6, 2.4, side(hex("6E4028")))
		at(f, b, 2.6, 0, 0, 0.8, 1.6, 2.4, side(hex("6E4028")))
	end
	local function lampPost(x: number, zz: number)
		local b = V(x, FY, zz)
		pole(b, 9, 1)
		for i = -1, 1 do
			at(f, b, i * 1.5, 9 + (1 - math.abs(i)), 0, 1, 1, 1, hex("FFF2C0"), NEON)
		end
	end
	local function bunting(zz: number, y: number)
		local a, b = V(L - 6, LY + y, zz), V(R + 6, LY + y, zz)
		pole(V(a.X, LY, zz), y + 1, 1.6)
		pole(V(b.X, LY, zz), y + 1, 1.6)
		rope(f, a, b, 8, 10, 0.3, hex("2A2250"), function(p, i)
			local c = side(if i % 2 == 0 then GOLD else violet)
			Kit.triangle(f, p + V(-1.7, 0, 0.2), p + V(1.7, 0, 0.2), p + V(0, -3.6, 0.2), 0.2, c)
		end)
	end
	-- striped gateway across the start of the carnival
	local function gateway(zz: number)
		for q = -1, 1, 2 do
			pole(V(if q < 0 then L - 14 else R + 14, LY, zz), 34, 7)
			at(f, V(if q < 0 then L - 14 else R + 14, LY + 34, zz), 0, 0, 0, 9, 2.4, 9, side(GOLD))
		end
		local n = 16
		for i = 0, n - 1 do
			local a0, a1 = i / n, (i + 1) / n
			local x0, x1 = L - 11 + (R - L + 22) * a0, L - 11 + (R - L + 22) * a1
			local mid = (a0 + a1) / 2 * 2 - 1
			at(f, V((x0 + x1) / 2, LY + 27 + (1 - mid * mid) * 7, zz), 0, 0, 0, x1 - x0, 6, 3, side(if i % 2 == 0 then RED else WHITE))
		end
		at(f, V(Config.LANE_X, LY + 24, zz), 0, 0, 2, 32, 11, 1.4, side(hex("4A2AA0")))
		at(f, V(Config.LANE_X, LY + 25.4, zz), 0, 0, 2.6, 28, 8, 1.2, side(RED))
		for i = -2, 2 do
			at(f, V(Config.LANE_X + i * 5, LY + 27.4, zz), 0, 0, 3.4, 3, 4, 0.4, side(WHITE))
		end
		for i = 0, 4 do
			local a = i / 5 * math.pi * 2 + math.pi / 2
			local c = V(Config.LANE_X, LY + 48, zz)
			Kit.triangle(f, c + V(math.cos(a) * 7, math.sin(a) * 7, 0), c + V(math.cos(a + 1.9) * 3, math.sin(a + 1.9) * 3, 0), c + V(math.cos(a - 1.9) * 3, math.sin(a - 1.9) * 3, 0), 0.8, side(hex("4A6AE0")))
		end
	end
	-- the clown's mouth spans the trench
	local function clown(zz: number)
		local cx, y0 = Config.LANE_X, LY
		local face = side(hex("A9B8F0"))
		for i = 0, 27 do
			local y = -2 + i * 2.5
			local v = (y + 1.25 - 28) / 38
			local half = 51 * (1 - math.abs(v) ^ 3) ^ (1 / 3)
			if y < 17 then
				for q = -1, 1, 2 do
					box(f, cx + q * 35, y0 + y, zz, cx + q * half, y0 + y + 2.5, zz - 5, hex("A9B8F0"))
				end
			else
				box(f, cx - half, y0 + y, zz, cx + half, y0 + y + 2.5, zz - 5, hex("A9B8F0"))
			end
		end
		local c = V(cx, y0, zz)
		local frame = side(hex("4326C4"))
		Kit.block(f, c + V(0, 18.6, 1), V(74, 3, 3), frame)
		Kit.block(f, c + V(0, 21, 1), V(66, 1.4, 3), side(hex("2A2070")))
		for q = -1, 1, 2 do
			limb(f, c + V(q * 40, 24, 1), c + V(q * 35, 17, 1), 3, frame)
			limb(f, c + V(q * 35.5, 18, 1), c + V(q * 35.5, 0, 1), 3, frame)
			-- eyes: a tall dark diamond with a lit disc over it
			local e = c + V(q * 19.5, 34, 0.4)
			local ink = side(hex("20205A"))
			Kit.triangle(f, e + V(-5, 0, 0), e + V(5, 0, 0), e + V(0, 13, 0), 0.4, ink)
			Kit.triangle(f, e + V(-5, 0, 0), e + V(5, 0, 0), e + V(0, -10, 0), 0.4, ink)
			Kit.cylinder(f, CFrame.new(e + V(0, 1, 0.6)) * CFrame.Angles(0, math.pi / 2, 0), 0.6, 9, hex("DDF6D8"), NEON)
			Kit.cylinder(f, CFrame.new(e + V(0, 1, 1)) * CFrame.Angles(0, math.pi / 2, 0), 0.6, 3.4, side(hex("6FC49A")))
			Kit.cylinder(f, CFrame.new(c + V(q * 31.5, 28, 0.6)) * CFrame.Angles(0, math.pi / 2, 0), 0.6, 6.8, side(hex("A81C54")))
			for i = 0, 3 do
				Kit.ball(f, c + V(q * (52 - (i // 2) * 3), 26 + i * 8, -4), 13, side(hex("3F8EE0")))
			end
		end
		Kit.cylinder(f, CFrame.new(c + V(0, 26, 1)) * CFrame.Angles(0, math.pi / 2, 0), 2, 10, side(hex("B01448")))
		for i = 0, 10 do
			local x = cx - 30 + i * 6
			Kit.triangle(f, V(x - 2.7, y0 + 17, zz + 1.6), V(x + 2.7, y0 + 17, zz + 1.6), V(x, y0 + 12, zz + 1.6), 0.5, side(WHITE))
		end
		for i = 0, 14 do
			at(f, c, -32 + i * 4.6, 18.4, 2.7, 0.9, 0.9, 0.4, YELLOW, NEON)
		end
		Kit.steppedCone(f, c + V(0, 64, -3), 20, 22, 6, side(GOLD))
	end
	for s = -1, 1, 2 do
		local x = if s < 0 then L else R
		box(f, x, FY, z.from, x - s * 5, FY + 0.2, z.to, hex("7A5274"))
	end
	for zz = z.from - 30, z.to + 20, -48 do
		for _, x in { L + 9, R - 9 } do
			if Layout.free(x, zz, 1) then
				lampPost(x, zz)
			end
		end
	end
	along(rng, z.from - 20, z.to, 40, "ledge", { function(b) tent(b, 0.75, RED) end, function(b) booth(b, 0.9, RED) end, function(b) tent(b, 0.85, violet) end, bench, function(b) booth(b, 0.9, violet) end, function(b) tent(b, 0.8, RED) end })
	along(rng, z.from - 20, z.to, 44, "lane", { bench, function(b) booth(b, 0.6, RED) end, function(b) pole(b, 12, 2.4) end, function(b) booth(b, 0.6, violet) end })
	yield()
	along(rng, z.from, z.to, 40, "rim", { function(b) tent(b, 1.5, RED) end, function(b) tent(b, 1.9, RED) end, function(b) booth(b, 1.7, RED) end, function(b) tent(b, 1.7, violet) end })
	yield()
	for i = 0, 1 do
		local s = if i % 2 == 0 then 1 else -1
		ferris(V(if s > 0 then R + LEDGE + 44 else L - LEDGE - 44, RY, z.from - 110 - i * 170), 27, i * 0.3)
	end
	for _, d in { 70, 190, 310 } do
		bunting(z.from - d, 15)
	end
	gateway(z.from - 12)
	clown(z.to + 14)
	-- boardwalk with tan kerbs down the middle
	for zz = z.from - 24, z.to + 24, -12 do
		box(f, L + 14, FY, zz, R - 14, FY + 0.34, zz - 6, hex("9A6E7C"))
	end
end

---------------------------------------------------------------- the palace
ZoneProps.custom["Eclipse Kingdom"] = function(f: any, z: any, yield: any)
	local Kingdom = require(script.Parent.Kingdom)
	local Stage = require(script.Parent.Stage)
	local S = Stage.new(f, CFrame.new(Config.LANE_X, FY, z.to), Kingdom.UNIT)
	local rng = Random.new(1919)
	local T = Kingdom.TILE
	-- local z runs from the castle (0) back towards the lobby
	for _, sec in { { "court", 0, 7 * T }, { "gold", 7 * T, 19 * T }, { "purple", 19 * T, (z.from - z.to) / Kingdom.UNIT } } do
		local style, z0, z1 = sec[1], sec[2], sec[3]
		local step = 4 * T
		for a = z0, z1 - 1, step do
			local b = math.min(z1, a + step)
			Kingdom.lane(S, style, a, b, 1)
			local front = if style == "court" then "gold" else style
			for s = -1, 1, 2 do
				Kingdom.facade(S, front, math.max(9.2, a), b, s, 1)
				-- the terrace on top of the fronts: striped walk and planters
				S:box(s * (Kingdom.HALF - 1), Kingdom.DECK, a, s * Kingdom.STEP, Kingdom.DECK + 0.3, b, top(hex("E9D4CE")))
				for q = a, b - T / 2, T do
					S:box(s * (Kingdom.HALF + 1), Kingdom.DECK + 0.3, q, s * (Kingdom.STEP - 1), Kingdom.DECK + 0.42, q + T / 2, top(hex("D9B4B8")))
				end
			end
			Kingdom.rim(S, front, math.max(9.2, a), b, rng)
			yield()
		end
	end
	Kingdom.studs(S, 7)
	yield()
	Kingdom.island(S, 1)
end

return ZoneProps
