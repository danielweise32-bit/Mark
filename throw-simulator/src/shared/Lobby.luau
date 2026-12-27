-- The lobby: shops, gym, barn, quest board, portal hall, leaderboards and the players' plots,
-- in a bowl of grass and dirt behind the throwing platform.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = require(script.Parent.Kit)
local Stage = require(script.Parent.Stage)
local Props = require(script.Parent.Props)
local Sign = require(script.Parent.Sign)
local Foods = require(script.Parent.Foods)
local Folk = require(script.Parent.Folk)
local Landmarks = require(script.Parent.Landmarks)
local Data = require(script.Parent.Data)
local Rules = require(script.Parent.Rules)
local Layout = require(script.Parent.Layout)
local Config = require(script.Parent.Config)
local hex = Color3.fromHex
local V = Vector3.new
local NEON = Enum.Material.Neon
local side, top = Kit.side, Kit.top
local L, R, LEDGE = Config.LEFT_X, Config.RIGHT_X, Config.LEDGE

local Lobby = {}
local function c(h: string): Color3
	return side(hex(h))
end
local function pick(i: number, a: any, b: any): any
	return if i % 2 == 0 then a else b
end
Lobby.ROWS = 8
Lobby.PLOT_COLORS = { "58B8F0", "FF7A5C", "B45CF0", "FFC23A", "FF6CB4", "3CD8A8", "F0503C", "8AD83C" }

-- Blocky earth with a grass edge that hangs down unevenly. `put(a, b, y0, y1, out, colour)`
-- places one piece: a..b along the wall, `out` studs proud of it.
local function cliff(len: number, height: number, seed: number, put: any)
	local b1, b2 = side(hex("653A24")), side(hex("7A4928"))
	local d1, d2 = side(hex("522D13")), side(hex("8A5530"))
	local l1, l2 = side(hex("33C70A")), side(hex("52E214"))
	local rng = Random.new(seed)
	local t = 8
	for i = 0, math.ceil(len / t) - 1 do
		local a, b = i * t, math.min(len, i * t + t)
		for k = 0, math.ceil(height / t) - 1 do
			put(a, b, k * t, math.min(height, k * t + t), 0, pick(i + k, b1, b2))
			-- a few square stones and pits
			if rng:NextNumber() < 0.55 and b - a > 5 then
				local x, y = a + rng:NextNumber(0.4, 4.6), k * t + rng:NextNumber(0.6, 4.6)
				local dark = rng:NextNumber() < 0.5
				if y + 2.6 < height then
					put(x, x + 2.6, y, y + 2.6, 0.24, if dark then d1 else d2)
				end
			end
		end
		for q = 0, 1 do
			local x0, x1 = a + q * 4, math.min(len, a + q * 4 + 4)
			if x1 > x0 then
				put(x0, x1, height - 3 - rng:NextInteger(0, 2) * 2, height + 0.1, 0.8, pick(i + q, l1, l2))
			end
		end
	end
end

local function lawn(F: any, x0: number, z0: number, x1: number, z1: number, y: number, a: Color3, b: Color3)
	Kit.box(F, x0, y - 3, z0, x1, y, z1, a)
	for i = 0, math.ceil((x1 - x0) / 8) - 1 do
		for k = 0, math.ceil((z1 - z0) / 8) - 1 do
			if (i + k) % 2 == 0 then
				Kit.box(F, x0 + i * 8, y, z0 + k * 8, math.min(x1, x0 + i * 8 + 8), y + 0.05, math.min(z1, z0 + k * 8 + 8), b)
			end
		end
	end
end

-- Steps on a slope: from (z0, y0) to (z1, y1).
function Lobby.steps(F: any, x0: number, x1: number, z0: number, y0: number, z1: number, y1: number, a: Color3, b: Color3)
	local n = math.max(2, math.floor(math.abs(y1 - y0) / 1.25 + 0.5))
	for i = 0, n - 1 do
		local za, zb = z0 + (z1 - z0) * i / n, z0 + (z1 - z0) * (i + 1) / n
		local y = y0 + (y1 - y0) * (i + 0.5) / n
		Kit.box(F, x0, math.min(y0, y1) - 0.2, za, x1, y, zb, pick(i, a, b))
	end
	-- kerbs that follow the slope
	local len = V(0, y1 - y0, z1 - z0).Magnitude
	local pitch = math.atan2(y1 - y0, math.abs(z1 - z0))
	for _, x in { x0 + 0.4, x1 - 0.4 } do
		local cf = CFrame.lookAt(V(x, (y0 + y1) / 2 + 0.5, (z0 + z1) / 2), V(x, y1 + 0.5, z1))
		Kit.block(F, cf, V(0.8, 1.6, len * math.min(1.02, 1 + math.abs(pitch) * 0.01)), Kit.scale(b, 0.8))
	end
end

function Lobby.build(chunks: any, yield: any): any
	local self: any = { boards = {}, plots = {} }
	local H, F, P = chunks:into("hard"), chunks:into("look"), chunks:into("props")
	local B = Layout.LOBBY

	------------------------------------------------------------ ground and the bowl round it
	local g1, g2 = top(hex("74DC23")), top(hex("8FE32B"))
	lawn(F, B.x0, B.z0, B.x1, B.z1, 0, g1, g2)
	yield()
	local wall = 22
	for s = -1, 1, 2 do
		local x = if s < 0 then B.x0 else B.x1
		cliff(B.z1 - B.z0, wall, 40 + s, function(a, b, y0, y1, out, col)
			Kit.box(F, x - s * out, y0, B.z0 + a, x + s * 6, y1, B.z0 + b, col)
		end)
		Kit.box(F, x, wall - 2, B.z0, x + s * 260, wall, B.z1 + 260, top(hex("8CDC26")))
		-- a second, higher step behind
		cliff(B.z1 - B.z0 + 40, 16, 50 + s, function(a, b, y0, y1, out, col)
			Kit.box(F, x + s * (34 - out), wall + y0, B.z0 + a, x + s * 40, wall + y1, B.z0 + b, col)
		end)
		Kit.box(F, x + s * 34, wall + 14, B.z0, x + s * 260, wall + 16, B.z1 + 260, top(hex("9EE62E")))
	end
	cliff(B.x1 - B.x0, wall, 44, function(a, b, y0, y1, out, col)
		Kit.box(F, B.x0 + a, y0, B.z1 - out, B.x0 + b, y1, B.z1 + 6, col)
	end)
	Kit.box(F, B.x0, wall - 2, B.z1, B.x1, wall, B.z1 + 260, top(hex("8CDC26")))
	yield()
	-- the end of the valley walls, seen from the lobby
	for s = -1, 1, 2 do
		local x = if s < 0 then L else R
		cliff(LEDGE, 25, 60 + s, function(a, b, y0, y1, out, col)
			Kit.box(F, x + s * a, y0, 11, x + s * b, y1, 12.2 + out, col)
		end)
		local far = if s < 0 then B.x0 else B.x1
		cliff(math.abs(far - x) - LEDGE + 40, 65, 62 + s, function(a, b, y0, y1, out, col)
			Kit.box(F, x + s * (LEDGE + a), y0, 11, x + s * (LEDGE + b), y1, 12.2 + out, col)
		end)
		yield()
		local sx = if s < 0 then -56 else 52
		Lobby.steps(H, sx - 6, sx + 6, 52, 0, 12, 25, top(hex("E8B920")), top(hex("E58A1C")))
	end
	-- trees on the terraces and between the buildings
	for i, q in { { -150, 22, 40 }, { -156, 22, 84 }, { -148, 22, 126 }, { -158, 22, 172 }, { 146, 22, 34 }, { 152, 22, 78 }, { 148, 22, 122 }, { 156, 22, 166 }, { -100, 22, 232 }, { -56, 22, 240 }, { -10, 22, 230 }, { 38, 22, 242 }, { 84, 22, 232 }, { -184, 38, 60 }, { -190, 38, 130 }, { 182, 38, 56 }, { 188, 38, 140 } } do
		if i % 3 == 0 then
			Props.bushTree(F, V(q[1], q[2], q[3]), 1.2, hex(pick(i, "7CDC1E", "9ED82A")))
		else
			Props.oak(F, V(q[1], q[2], q[3]), 1 + (i % 4) * 0.08, hex(({ "3DBE1E", "8FDB1E", "5CCC20" })[i % 3 + 1]), hex("A34D33"))
		end
	end
	yield()
	for i, q in { { -84, 28 }, { 82, 30 }, { -24, 30 }, { 21, 32 }, { -80, 150 }, { 78, 158 }, { -26, 204 }, { 22, 204 }, { -84, 206 }, { 74, 206 }, { -26, 146 }, { 74, 74 } } do
		if i % 3 == 2 then
			Props.bushTree(P, V(q[1], 0, q[2]), 0.8, hex("7CDC1E"))
		else
			Props.oak(P, V(q[1], 0, q[2]), 0.72 + (i % 3) * 0.08, hex(pick(i, "35B41E", "4CC822")))
		end
	end
	for _, q in { { -30, 40, 0.7 }, { 34, 38, 0.6 }, { 70, 142, 0.8 }, { -78, 82, 0.8 }, { 12, 134, 0.5 } } do
		Props.rock(P, V(q[1], 0, q[2]), q[3], hex("8AA6CF"))
	end
	Props.stump(P, V(-20, 0, 192), 0.8)
	Props.stump(P, V(72, 0, 104), 0.7)
	-- flower beds
	local petals = { "FF6A8C", "FFD83A", "FFFFFF", "B47CF8", "FF9A3C" }
	local rng = Random.new(8)
	for i, q in { { -17, 42 }, { 13, 46 }, { -18, 118 }, { 14, 124 }, { -16, 170 }, { 12, 178 }, { -28, 22 }, { 26, 22 }, { -76, 60 }, { 72, 46 }, { -78, 180 }, { 76, 180 } } do
		for k = 0, 6 do
			local p = V(q[1] + rng:NextNumber(-3.4, 3.4), 0, q[2] + rng:NextNumber(-3.4, 3.4))
			local h = rng:NextNumber(1, 1.9)
			Props.at(F, p, 0, 0, 0, 0.24, h, 0.24, c("2FA81E"))
			Props.at(F, p, 0, h, 0, 1, 0.5, 1, c(petals[(i + k) % 5 + 1]))
			Props.at(F, p, 0, h + 0.4, 0, 0.44, 0.24, 0.44, c("FFC428"))
		end
	end
	yield()

	------------------------------------------------------------ path in the platform's colours
	local y1, o1 = top(hex("E0B816")), top(hex("E07E1C"))
	local T = chunks:into("bare")
	local function paved(x0: number, z0: number, nx: number, nz: number)
		for k = 0, nz - 1 do
			for i = 0, nx - 1 do
				local col = pick(i + k, y1, o1)
				local x, z = x0 + i * 8, z0 + k * 8
				Kit.box(T, x, 0.05, z, x + 8, 0.14, z + 8, col)
				for q = 0, 3 do
					Kit.box(T, x + 1 + (q % 2) * 4, 0.14, z + 1 + math.floor(q / 2) * 4, x + 3 + (q % 2) * 4, 0.36, z + 3 + math.floor(q / 2) * 4, col:Lerp(Color3.new(1, 1, 1), 0.14))
				end
			end
		end
	end
	paved(-10, 13, 2, 22)
	paved(-26, 61, 2, 1)
	paved(6, 61, 2, 1)
	paved(6, 109, 2, 1)
	paved(6, 165, 3, 1)
	paved(-26, 165, 2, 1)
	paved(-26, 101, 2, 1)
	-- the bright line between lawn and platform
	Kit.box(F, L, -0.4, 12, R, 0.12, 12.6, hex("FFFFF4"), NEON)
	yield()

	------------------------------------------------------------ fountain with the golden carrot
	local O = CFrame.new(-2, 0, 196)
	local S, G = Stage.new(H, O, 1), Stage.new(F, O, 1)
	S:ring(V(0, 0, 0), 10, 8, 0, 8, 1.8, 1.4, function(i) return pick(i, c("D4DCE6"), c("BCC8D8")) end)
	G:post(V(0, 0, 0), 1.2, 14.6, top(hex("3CB8F0")))
	S:post(V(0, 0, 0), 3.4, 4, c("D4DCE6"))
	S:at(V(0, 3.4, 0), 5, 0.8, 5, c("F4C430"))
	Foods.draw(Stage.new(H, O * CFrame.new(0, 4.2, 0), 2.6), "carrot")
	for i = 0, 5 do
		local a = i * 1.047
		G:block(CFrame.Angles(0, a, 0) * CFrame.new(0, 2.6, 4.4) * CFrame.Angles(0.5, 0, 0), V(0.8, 3.4, 0.6), hex("9CE4FF"), NEON, 0.2)
	end

	------------------------------------------------------------ shops
	-- drawn with the counter towards +z
	local function shop(O: CFrame, wallA: string, wallB: string, stripe: string, name: string, person: any, goods: any, roof: any)
		local S, G = Stage.new(H, O, 1), Stage.new(F, O, 1)
		S:box(-14, 0, -11, 14, 0.5, 8, c("C8B48C"))
		for i = 0, 6 do
			for k = 0, 4 do
				if (i + k) % 2 == 0 then
					G:box(-14 + i * 4, 0.5, -11 + k * 4, -10 + i * 4, 0.56, math.min(8, -7 + k * 4), top(hex("E4D4AC")))
				end
			end
		end
		for k = 0, 3 do
			S:box(-14, 0.5 + k * 3.4, -11, 14, 3.9 + k * 3.4, -9.6, pick(k, c(wallA), c(wallB)))
			for s = -1, 1, 2 do
				S:box(s * 14, 0.5 + k * 3.4, -9.6, s * 12.6, 3.9 + k * 3.4, 0, pick(k, c(wallA), c(wallB)))
			end
		end
		for s = -1, 1, 2 do
			S:box(s * 14.4, 0, 3.6, s * 13, 12, 5, c("8E4530"))
		end
		S:box(-15, 14.1, -12, 15, 15.4, 1, c(wallB))
		-- striped awning
		for i = 0, 9 do
			local x = -15 + i * 3
			G:block(CFrame.new(x + 1.5, 12.7, 4) * CFrame.Angles(0.42, 0, 0), V(3, 0.5, 8), pick(i, c(stripe), c("F8F8FC")))
			G:block(V(x + 1.5, 10.4, 7.6), V(3, 1.8, 0.5), pick(i, c(stripe), c("F8F8FC")))
			G:block(V(x + 1.5, 9.4, 7.6), V(1.8, 0.8, 0.5), pick(i, c(stripe), c("F8F8FC")))
		end
		-- counter with goods on it
		S:box(-11, 0.5, 2, 11, 3.6, 4.6, c("A8632C"))
		S:box(-11.6, 3.6, 1.6, 11.6, 4.2, 5, c("C98044"))
		for i = 0, 5 do
			G:box(-10.6 + i * 3.6, 0.9, 4.6, -7.4 + i * 3.6, 3.2, 4.8, c("8E4F24"))
		end
		for i, q in goods do
			Foods.draw(Stage.new(F, O * CFrame.new(-9 + (i - 1) * 18 / math.max(1, #goods - 1), 4.2, 3.2) * CFrame.Angles(0, 0.3, 0), 0.72), q)
		end
		Folk.draw(Stage.new(H, O * CFrame.new(0, 0.5, -1.4), 1.06), person)
		Sign.board(F, O * CFrame.new(0, 18, 1.2) * CFrame.Angles(0, math.pi, 0), 22, 4.6, hex(stripe), { { name, 3.2 } })
		roof(O)
	end
	local foodAt = CFrame.new(-34, 0, 64) * CFrame.Angles(0, math.pi / 2, 0)
	shop(foodAt, "F4E0B4", "E8CC94", "E8402C", "FOOD SHOP", { shirt = "FFFFFF", trousers = "3A4A7C", apron = "E8402C", hat = "chef", wave = true }, { "apple", "mango", "coconut", "grapes", "donut" }, function(O2)
		Foods.draw(Stage.new(H, O2 * CFrame.new(0, 21, -4), 3.2), "burger")
	end)
	for i = 0, 2 do
		-- shelves behind the cook
		local O2 = foodAt * CFrame.new(-8 + i * 8, 0, -9)
		Stage.new(H, O2, 1):box(-3.4, 5.4, 0, 3.4, 5.9, 2, c("8E4F24"))
		Foods.draw(Stage.new(F, O2 * CFrame.new(-1.6, 5.9, 1), 0.6), ({ "banana", "snowcone", "stew" })[i + 1])
		Foods.draw(Stage.new(F, O2 * CFrame.new(1.6, 5.9, 1), 0.6), ({ "chili", "candyapple", "cactus" })[i + 1])
	end
	yield()
	local workAt = CFrame.new(30, 0, 64) * CFrame.Angles(0, -math.pi / 2, 0)
	shop(workAt, "8CA4C8", "7890B8", "2A7CE8", "WORKSHOP", { shirt = "F0A81C", trousers = "3C4C70", stripe = "FFE45C", hat = "hard" }, {}, function(O2)
		-- a rocket carrot on its ramp
		local Q = Stage.new(H, O2 * CFrame.new(-7, 15.4, -5) * CFrame.Angles(0, 0, -1.15), 2.3)
		Foods.draw(Q, "carrot")
		local E = Stage.new(H, O2, 1)
		for i = 0, 3 do
			E:block(CFrame.new(-10 - i * 0.2, 17.4, -5) * CFrame.Angles(i * math.pi / 2, 0, 0) * CFrame.new(0, 2.6, 0), V(3, 2.6, 0.6), c("E8402C"))
		end
		E:block(V(-12.6, 16.6, -5), V(2, 2, 2), hex("FFB03A"), NEON)
	end)
	do
		local S = Stage.new(H, workAt, 1)
		-- gears, a toolbox and a spring on the counter
		for i = 0, 5 do
			local a = i * 1.047
			S:block(CFrame.new(-7, 5.7, 3.2) * CFrame.Angles(0, 0, a) * CFrame.new(0, 1.1, 0), V(0.7, 0.8, 0.6), c("C8D4E0"))
		end
		S:block(CFrame.new(-7, 5.7, 3.2) * CFrame.Angles(0, 0, 0.4), V(1.7, 1.7, 0.6), c("AAB8C8"))
		S:at(V(0.4, 4.2, 3.4), 3.4, 1.6, 1.6, c("E8402C"))
		S:at(V(0.4, 5.8, 3.4), 1.6, 0.6, 0.4, c("3A3A48"))
		for i = 0, 3 do
			S:at(V(7, 4.2 + i * 0.6, 3.2), 1.6 - (i % 2) * 0.5, 0.4, 1.6 - (i % 2) * 0.5, c("5CE0A0"))
		end
		for i = 0, 4 do
			S:block(V(-10 + i * 5, 8, -9.2), V(0.6, 3.6, 0.4), c("8E5A34"))
			S:block(V(-10 + i * 5, 9.8, -9.1), V(2, 1, 0.6), c(pick(i, "AAB8C8", "E8402C")))
		end
	end
	yield()

	------------------------------------------------------------ gym
	local Y = Layout.GYM
	Kit.box(F, Y.x0 - 1, 0, Y.z0 - 1, Y.x1 + 1, 0.24, Y.z1 + 1, c("2A3048"))
	for i = 0, math.ceil((Y.x1 - Y.x0) / 6) - 1 do
		for k = 0, math.ceil((Y.z1 - Y.z0) / 6) - 1 do
			local x, z = Y.x0 + i * 6, Y.z0 + k * 6
			Kit.box(F, x + 0.12, 0.24, z + 0.12, math.min(Y.x1, x + 5.88), 0.4, math.min(Y.z1, z + 5.88), top(hex(if (i + k) % 2 == 0 then "3C4870" else "4A588A")))
		end
	end
	local colors = { "5CD83C", "3CB0F0", "F0503C", "9CA8B8", "B45CF0" }
	for i, st in Data.STATIONS do
		local at = Layout.STATIONS[i]
		for k = 0, 11 do
			local a = k / 12 * math.pi * 2
			Kit.block(F, CFrame.new(at + V(0, 0.46, 0)) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, Layout.STATION_R - 0.6), V(3.3, 0.2, 0.9), top(hex(pick(k, colors[i], "FFFFFF"))))
		end
	end
	local function put(i: number): (any, any)
		local O = CFrame.new(Layout.STATIONS[i])
		return Stage.new(H, O, 1), Stage.new(F, O, 1)
	end
	do
		local S, G = put(1)
		G:box(-3, 0.4, -2, 3, 0.7, 2, c("5CD83C"))
		G:box(-3, 0.7, -0.3, 3, 0.74, 0.3, c("B4F08A"))
		S:box(-5.4, 0.4, 4, -4, 2, 5.4, c("9AA4B4"))
		S, G = put(2)
		S:box(-1.2, 1.6, -3, 1.2, 2.4, 3, c("3CB0F0"))
		for z = -2, 2, 4 do
			S:box(-0.9, 0.4, z - 0.4, 0.9, 1.6, z + 0.4, c("2A3048"))
		end
		for s = -1, 1, 2 do
			S:box(s * 2.4, 0.4, -3.6, s * 3.2, 5, -2.8, c("2A3048"))
		end
		Foods.drawWeight(Stage.new(H, CFrame.new(Layout.STATIONS[2] + V(0, 3.4, -3.2)), 1), 3)
		S, G = put(3)
		S:box(-5.2, 0.4, -5.2, -4, 13, -4, c("2A3048"))
		S:box(-5.2, 12, -5.2, 1, 13, -4, c("2A3048"))
		G:box(-0.1, 10, -4.7, 0.3, 12, -4.4, c("C8D0DC"))
		S:post(V(0.1, 4, -4.6), 6, 2.8, c("E8302A"))
		G:post(V(0.1, 5, -4.6), 0.7, 2.9, c("FFFFFF"))
		G:post(V(0.1, 8, -4.6), 0.7, 2.9, c("FFFFFF"))
		S, G = put(4)
		S:block(CFrame.new(-2.6, 2.8, -3) * CFrame.Angles(0.2, 0.4, 0.1), V(5.6, 5, 5), c("8894A8"))
		S:block(CFrame.new(-0.6, 1.6, -4) * CFrame.Angles(0, 0.9, 0.2), V(3.6, 3, 3.4), c("748098"))
		S, G = put(5)
		S:block(CFrame.new(0, 3, -3.4) * CFrame.Angles(0.5, 0.4, 0.3), V(5, 5, 5), c("3A2A5C"))
		S:block(CFrame.new(1.4, 2.4, -3) * CFrame.Angles(0.1, 0.9, 0.6), V(3.8, 3.8, 3.8), c("4A3870"))
		for k = 0, 4 do
			G:block(CFrame.new(-2 + k, 2 + (k * 2 % 4), -1 - (k % 2) * 0.6) * CFrame.Angles(0.4 * k, 0.6 * k, 0.3), V(1, 1, 1), hex("C05CFF"), NEON)
		end
	end
	for i, st in Data.STATIONS do
		-- the name of the station on a low board behind it
		local at = Layout.STATIONS[i]
		local mid = V(-51, 0, 112)
		local away = V(at.X - mid.X, 0, at.Z - mid.Z).Unit
		local cf = CFrame.lookAt(at + away * 7.4, V(mid.X, 0, mid.Z))
		Sign.post(H, cf, 9.4, 3.6, 2.4, hex(colors[i]), {
			{ st.name, if #st.name > 9 then 1.1 else 1.4 },
			{ "x" .. st.times .. (if st.need > 0 then "  AT " .. Rules.short(st.need) else ""), 1.3, hex("FFE45C") },
		})
	end
	-- the trainer and his rack of weights
	Folk.draw(Stage.new(H, CFrame.new(-31, 0.3, 94) * CFrame.Angles(0, 0.9, 0), 1.15), { shirt = "E8302A", trousers = "2A2A34", stripe = "FFFFFF", hat = "band" })
	do
		local O = CFrame.new(-40, 0.3, 91.6)
		local S = Stage.new(H, O, 1)
		for k = 0, 1 do
			S:box(-7, 1 + k * 3, -1, 7, 1.4 + k * 3, 1, c("5C6474"))
		end
		for s = -1, 1, 2 do
			S:box(s * 7, 0, -1, s * 7.6, 6, 1, c("2A3048"))
		end
		for k = 0, 1 do
			for i = 0, 1 do
				Foods.drawWeight(Stage.new(F, O * CFrame.new(-3.4 + i * 6.8, 1.2 + k * 3, 0), 0.9), 2 + k * 2 + i)
			end
		end
	end
	Sign.post(H, CFrame.new(-51, 0, 136) * CFrame.Angles(0, 0, 0), 18, 4.2, 8, hex("E8302A"), { { "GYM", 3.2 } })
	yield()

	------------------------------------------------------------ the keeper's barn
	do
		local O = CFrame.new(46, 0, 112) * CFrame.Angles(0, -math.pi / 2, 0)
		local S, G = Stage.new(H, O, 1), Stage.new(F, O, 1)
		local red, red2, white = c("D83A2A"), c("C02E22"), c("F8F4EC")
		for i = 0, 6 do
			local x = -14 + i * 4
			S:box(x, 0, -13, x + 4, 15, -12, pick(i, red, red2))
			if i < 2 or i > 4 then
				S:box(x, 0, 11, x + 4, 15, 12, pick(i, red, red2))
			else
				S:box(x, 11, 11, x + 4, 15, 12, pick(i, red, red2))
			end
		end
		for i = 0, 5 do
			for s = -1, 1, 2 do
				S:box(s * 14, 0, -12 + i * 3.9, s * 13, 15, -8.1 + i * 3.9, pick(i, red, red2))
			end
		end
		for s = -1, 1, 2 do
			S:block(CFrame.new(s * 10.4, 18.4, -0.5) * CFrame.Angles(0, 0, -s * 0.62), V(11.4, 1, 27), c("5A3A2A"))
			S:block(CFrame.new(s * 3, 22.6, -0.5) * CFrame.Angles(0, 0, -s * 0.26), V(6.8, 1, 27), c("6A4632"))
			S:box(s * 6, 0, 11.8, s * 7, 11.6, 12.6, white)
			G:box(s * 13, 0, 11.8, s * 14.2, 15, 12.6, white)
		end
		S:box(-7, 11, 11.8, 7, 12, 12.6, white)
		for i = 0, 3 do
			local w = 13 - i * 3.2
			S:box(-w, 15 + i * 2, 11, w, 17 + i * 2, 12, pick(i, red2, red))
		end
		-- hay, stalls and a paw over the door
		for i, q in { { -9, -8 }, { -5, -9 }, { -7, -8.4 }, { 9, -8 } } do
			S:at(V(q[1], if i == 3 then 3 else 0, q[2]), 4, 3, 3, c("F0C84C"))
			G:at(V(q[1], (if i == 3 then 3 else 0) + 1.2, q[2]), 4.1, 0.5, 3.1, c("C88A2C"))
		end
		G:box(-13, 0, -12, 13, 0.3, 11, c("D8A860"))
		G:block(V(0, 17.6, 12.2), V(3, 2.4, 0.5), c("FFF4E4"))
		for i = -1, 2 do
			G:block(V((i - 0.5) * 1.3, 19.6 - math.abs(i - 0.5) * 0.4, 12.2), V(0.95, 1.2, 0.5), c("FFF4E4"))
		end
		Folk.draw(Stage.new(H, O * CFrame.new(-10, 0.2, 15), 1.06), { shirt = "3C8AE0", trousers = "7A4A2A", hat = "straw", wave = true })
		Sign.board(F, O * CFrame.new(0, 13.4, 13.2) * CFrame.Angles(0, math.pi, 0), 12, 2.8, hex("35A828"), { { "ANIMALS", 2.1 } })
	end
	yield()

	------------------------------------------------------------ quest board
	do
		local O = CFrame.new(20, 0, 90) * CFrame.Angles(0, -math.pi / 2, 0)
		local S, G = Stage.new(H, O, 1), Stage.new(F, O, 1)
		for s = -1, 1, 2 do
			S:box(s * 6.4, 0, -0.7, s * 7.6, 12, 0.7, c("8E4530"))
		end
		S:box(-7, 3, -0.4, 7, 10.6, 0.3, c("B0703C"))
		for i = 0, 3 do
			S:block(CFrame.new(0, 11.8 + i * 0.9, 0), V(17 - i * 3, 0.9, 4 - i * 0.6), pick(i, c("3C8AE0"), c("2A74CC")))
		end
		for i, q in { { -4.6, 7.4, 0.06, "FFF4D8" }, { -1, 6.6, -0.05, "FFE9A8" }, { 2.4, 7.8, 0.04, "FFF4D8" }, { 5, 6, -0.08, "D8F4FF" }, { -3.6, 4.6, -0.04, "FFD8D8" }, { 1.8, 4.4, 0.07, "FFF4D8" } } do
			G:block(CFrame.new(q[1], q[2], 0.4) * CFrame.Angles(0, 0, q[3]), V(2.6, 2.4, 0.16), c(q[4]))
			G:block(V(q[1], q[2] + 0.9, 0.56), V(0.4, 0.4, 0.2), c("E8302A"))
			for k = 0, 1 do
				G:block(CFrame.new(q[1], q[2], 0.5) * CFrame.Angles(0, 0, q[3]) * CFrame.new(0, -0.1 - k * 0.6, 0), V(1.8, 0.2, 0.04), c("6A5A4A"))
			end
		end
		Folk.draw(Stage.new(H, O * CFrame.new(-9.6, 0, 1.4), 1.06), { shirt = "6A3AE0", trousers = "3A2470", hat = "wizard" })
		Sign.board(F, O * CFrame.new(0, 17, 0.4) * CFrame.Angles(0, math.pi, 0), 10, 2.6, hex("2A74CC"), { { "QUESTS", 1.9 } })
	end

	------------------------------------------------------------ hall of the portals
	do
		local O = CFrame.new(48, 0, 168) * CFrame.Angles(0, -math.pi / 2, 0)
		local S, G = Stage.new(H, O, 1), Stage.new(F, O, 1)
		local navy, pink, pink2 = c("2C1E5A"), c("F03CC8"), c("E02EB4")
		S:post(V(0, 0, 0), 0.4, 34, navy)
		G:post(V(0, 0.4, 0), 0.1, 31, top(hex("5A2A8C")))
		for i = 0, 11 do
			local a = i / 12 * math.pi * 2
			local cf = CFrame.Angles(0, a, 0)
			if i ~= 0 and i ~= 1 and i ~= 11 then
				S:block(cf * CFrame.new(0, 7, 15), V(8.2, 14, 1.4), navy)
				G:block(cf * CFrame.new(0, 7, 14.2), V(4, 8, 0.3), if i % 2 == 0 then hex("FF8AE4") else hex("A05CFF"), NEON)
			else
				S:block(cf * CFrame.new(-4, 7, 15), V(1.6, 14, 1.8), c("F2B62C"))
			end
			S:block(cf * CFrame.new(0, 16.4, 15.4), V(8.6, 5, 2), pick(i, pink, pink2))
			-- the roof drips over the dark wall
			for q = -1, 1 do
				G:block(cf * CFrame.new(q * 2.7, 13.4 - ((i * 2 + q) % 3) * 0.7, 16.2), V(2.3, 3, 0.7), pick(i + q, c("FF66DE"), pink))
			end
			G:block(cf * CFrame.new(0, 19.4, 15.6), V(8.8, 1.2, 1.4), c("F2B62C"))
		end
		for k = 0, 4 do
			S:ring(V(0, 19 + k * 3.4, 0), 12, 15.4 - k * 2.9, 0, 12.6 - k * 2.9, 3.4, 1, function(i) return pick(i + k, pink, pink2) end)
		end
		G:cone(V(0, 35, 0), 2, 7, 6, function(i) return pick(i, c("F2B62C"), c("FFD24C")) end)
		Landmarks.portal(H, F, O * CFrame.new(0, 0.4, -5), 6, hex("7A4AD8"), hex("F2B62C"), hex("E05CFF"))
		Sign.board(F, O * CFrame.new(0, 16.6, 17.8) * CFrame.Angles(0, math.pi, 0), 13, 3.4, hex("6A2AC8"), { { "WORLDS", 2.5 } })
	end
	yield()

	------------------------------------------------------------ leaderboards
	for i, q in { { "LONGEST THROW", "best", "E8402C", 154 }, { "STRONGEST", "strength", "2A7CE8", 172 }, { "MOST ANIMALS", "animals", "35A828", 190 } } do
		local O = CFrame.new(-46, 0, q[4]) * CFrame.Angles(0, -math.pi / 2, 0)
		local lines = { { q[1], 1.6, hex("FFE45C") } }
		for k = 1, Lobby.ROWS do
			lines[k + 1] = { if k == 1 then "NOBODY YET" else "", 1.1 }
		end
		local labels = Sign.post(H, O, 15, 13, 2.6, hex(q[3]), lines)
		self.boards[q[2]] = labels
		local S = Stage.new(H, O, 1)
		S:box(-9, 0, -1.4, 9, 0.8, 3, c("5C6474"))
		-- a gold cup on top
		S:at(V(0, 16.1, 0.6), 2.4, 0.6, 1.6, c("8E4530"))
		S:at(V(0, 16.7, 0.6), 0.8, 1, 0.8, c("F4C430"))
		S:at(V(0, 17.7, 0.6), 2.6, 2.2, 1.8, c("FFD23A"))
		for s = -1, 1, 2 do
			S:at(V(s * 1.7, 18.1, 0.6), 0.8, 1.2, 0.5, c("F4C430"))
		end
	end
	yield()

	------------------------------------------------------------ plots
	for i, plot in Layout.PLOTS do
		local O = CFrame.new(plot.at)
		local S, G = Stage.new(H, O, 1), Stage.new(F, O, 1)
		local w, d = Layout.PLOT_X / 2, Layout.PLOT_Z / 2
		local c1, c2 = hex(Lobby.PLOT_COLORS[i]), hex("F4F6FA")
		S:box(-w - 0.8, 0, -d - 0.8, w + 0.8, 0.5, d + 0.8, side(c1:Lerp(Color3.new(), 0.45)))
		G:box(-w, 0.5, -d, w, 0.62, d, top(c1))
		for a = 0, 7 do
			for b = 0, 6 do
				if (a + b) % 2 == 0 then
					G:box(-w + a * w / 4, 0.62, -d + b * d / 3.5, -w + (a + 1) * w / 4, 0.68, -d + (b + 1) * d / 3.5, top(c1:Lerp(Color3.new(1, 1, 1), 0.16)))
				end
			end
		end
		for k = 1, Data.PENS do
			local p = Layout.pen(plot, k).Position - plot.at
			G:box(p.X - 4.4, 0.6, p.Z - 4.4, p.X + 4.4, 1, p.Z + 4.4, hex("17131C"))
			S:box(p.X - 4, 0.6, p.Z - 4, p.X + 4, 1.2, p.Z + 4, top(c2))
		end
		-- fence along the back and sides
		for _, e in { { -w, -d, w, -d }, { -w, d, w, d }, { -plot.side * w, -d, -plot.side * w, d } } do
			local a, b = V(e[1], 0.5, e[2]), V(e[3], 0.5, e[4])
			local len = (b - a).Magnitude
			for k = 0, math.floor(len / 5.6) do
				S:at(a:Lerp(b, math.min(1, k * 5.6 / len)), 0.9, 3.2, 0.9, side(c2))
			end
			for _, y in { 1.2, 2.3 } do
				S:block(CFrame.lookAt((a + b) / 2 + V(0, y, 0), b + V(0, y, 0)), V(0.45, 0.55, len), side(c1))
			end
		end
		-- owner's name over the back fence, facing the open side
		local back = O * CFrame.new(-plot.side * (w + 0.4), 0, 0) * CFrame.Angles(0, -plot.side * math.pi / 2, 0)
		self.plots[i] = Sign.post(H, back, 20, 5, 7, c1:Lerp(Color3.new(), 0.3), { { "EMPTY PLOT", 2 }, { "", 1.5, hex("A8F06A") } })
		if i % 2 == 0 then
			yield()
		end
	end
	return self
end

-- Fills the boards from what the server publishes.
function Lobby.leaders(self: any)
	local f = ReplicatedStorage:FindFirstChild("ThrowBoards")
	for key, labels in self.boards do
		local text = f and f:GetAttribute(key) or ""
		local rows = if text == "" then {} else string.split(text, "\n")
		for k = 1, Lobby.ROWS do
			local q = rows[k] and string.split(rows[k], "\t")
			local line = ""
			if q and q[2] then
				line = k .. ".  " .. q[1] .. "   " .. q[2]
			elseif k == 1 then
				line = "NOBODY YET"
			end
			labels[k + 1].Text = line
		end
	end
end

return Lobby
