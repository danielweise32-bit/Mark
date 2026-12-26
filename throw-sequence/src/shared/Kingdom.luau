-- Eclipse Kingdom: palace fronts on both sides of the lane, the castle island past the end
-- of the lane and, for the reveal shots, the roofs and outer walls as a scale model.
-- Local coordinates: lane centre x = 0, lane floor y = 0, end of the lane z = 0, and the
-- trench runs towards +z. One local unit is Kingdom.UNIT studs.
-- Cross-section, from the lane outwards: palace front, terrace at DECK, a second row of
-- buildings at STEP, and the upper town at UPPER out to WIDTH.
local Kit = require(script.Parent.Kit)
local Stage = require(script.Parent.Stage)
local hex = Color3.fromHex
local V = Vector3.new
local NEON = Enum.Material.Neon
local top, side = Kit.top, Kit.side
local Kingdom = {}

local WARM = hex("FBF6CC")
local NAVY, CREAM, GOLD = hex("2A1AB4"), hex("CDCDC2"), hex("E0C440")
local INKY = hex("14122E")
local ROOF, ROOF2 = hex("3628A6"), hex("32249A")
Kingdom.UNIT = 1.3056
Kingdom.HALF = 36
Kingdom.DECK = 46
Kingdom.STEP = 64
Kingdom.UPPER = 80
Kingdom.WIDTH = 166
Kingdom.TILE = 12 / Kingdom.UNIT -- checks of twelve studs
Kingdom.COURT = 7 * Kingdom.TILE -- wider, carpet-free floor at the end of the lane

local STYLES = {
	tan = { brick = "A98F68", brick2 = "9A825D", frieze = "ABA284", panel = "9F956F", trim = "C6C8BC", line = "C6C8BC" },
	purple = { brick = "8078D0", brick2 = "736AC0", frieze = "A8A48E", panel = "9C967C", trim = "C0C3C0", line = "CFC244" },
	gold = { brick = "B3A966", brick2 = "A29958", frieze = "A9A690", panel = "9E9A84", trim = "BEC4B8", line = "D2C23E" },
}

-- A pennant with a disc or a sun, facing the lane.
local function pennant(S: any, x: number, d: number, y: number, z: number, w: number, h: number, sun: boolean)
	local X = function(o) return x + d * o end
	S:box(X(0), y - h, z - w / 2, X(0.4), y, z + w / 2, side(NAVY))
	S:tri(V(X(0.2), y - h, z - w / 2), V(X(0.2), y - h, z + w / 2), V(X(0.2), y - h - w * 0.45, z), 0.4, side(NAVY))
	S:box(X(0), y - 0.2, z - w / 2 - 0.5, X(0.8), y + 0.8, z + w / 2 + 0.5, side(GOLD))
	S:disc(CFrame.new(X(0.5), y - h * 0.52, z), 0.3, w * 0.66, side(if sun then GOLD else CREAM))
	S:disc(CFrame.new(X(0.7), y - h * (if sun then 0.52 else 0.47), z + (if sun then 0 else 0.5)), 0.3, w * (if sun then 0.3 else 0.44), side(if sun then NAVY else INKY))
end
Kingdom.pennant = pennant

-- One palace front. s = -1 is the left wall, 1 the right. lod 1 = seen from the lane.
function Kingdom.facade(S: any, style: string, z0: number, z1: number, s: number, lod: number)
	local st = STYLES[style]
	local x, d = s * Kingdom.HALF, -s
	local X = function(o) return x + d * o end
	local trim = side(hex(st.trim))
	local b1, b2, fr, pn = side(hex(st.brick)), side(hex(st.brick2)), side(hex(st.frieze)), side(hex(st.panel))
	local dark = side(hex("7A6458"))
	S:box(X(-6), -3, z0, X(0), 31, z1, b1)
	S:box(X(0), 0, z0, X(3), 3, z1, dark)
	S:box(X(0), 3, z0, X(2.2), 4, z1, trim)
	S:box(X(0), 20, z0, X(0.9), 21.2, z1, trim)
	S:box(X(-6), 31, z0, X(1.8), 33, z1, trim)
	S:box(X(-6), 33, z0, X(0), 44.4, z1, fr)
	S:box(X(-8), 44.4, z0, X(1.6), 46, z1, trim)
	S:box(X(0), 30.5, z0, X(1.9), 31.1, z1, side(hex(st.line)))
	if lod == 1 then
		-- brick courses and the row of studs along each
		for y = 6, 29, 2.4 do
			S:box(X(0), y, z0, X(0.07), y + 0.4, z1, b2)
		end
		for y = 34.6, 43.6, 2.4 do
			S:box(X(0), y, z0, X(0.07), y + 0.4, z1, pn)
		end
		S:box(X(0), 1.2, z0, X(3.06), 1.6, z1, side(hex("665248")))
	end
	local n = math.floor((z1 - z0) / 30)
	local w = (z1 - z0) / n
	for i = 0, n - 1 do
		local a = z0 + i * w
		local c = a + w / 2
		local k = if s > 0 then i else i + 1
		S:box(X(0), 3, a - 2.2, X(1.7), 31, a + 2.2, trim)
		S:box(X(0), 33, a - 1.8, X(1.2), 44.4, a + 1.8, trim)
		if lod == 1 then
			for y = 5, 29, 3.4 do
				S:box(X(1.7), y, a - 2.4, X(2), y + 1.6, a + 2.4, trim)
			end
			S:block(V(X(2.6), 17, a), V(1.4, 1.8, 1.4), WARM, NEON) -- wall lamp
		end
		local function arched(y: number, ww: number, h: number, z: number, lit: boolean)
			local col = if lit then WARM else side(NAVY)
			local m = if lit then NEON else nil
			S:box(X(0), y - 0.9, z - ww / 2 - 1, X(0.5), y + h, z + ww / 2 + 1, trim)
			S:box(X(0.4), y, z - ww / 2, X(0.8), y + h, z + ww / 2, col, m)
			if lod == 1 then
				S:disc(CFrame.new(X(0.25), y + h, z), 0.5, ww + 2, trim)
				S:disc(CFrame.new(X(0.6), y + h, z), 0.44, ww, col, m)
				S:box(X(0), y + h + ww / 2, z - 1.4, X(1.2), y + h + ww / 2 + 1.5, z + 1.4, side(GOLD))
				if not lit then
					S:box(X(0.8), y, z - 0.2, X(1), y + h + ww / 2, z + 0.2, trim)
					S:box(X(0.8), y + h * 0.55, z - ww / 2, X(1), y + h * 0.55 + 0.4, z + ww / 2, trim)
				end
			end
		end
		local function square(y: number, ww: number, h: number, z: number, lit: boolean)
			S:box(X(0), y - 0.9, z - ww / 2 - 0.9, X(0.6), y + h + 0.9, z + ww / 2 + 0.9, trim)
			S:box(X(0.4), y, z - ww / 2, X(0.8), y + h, z + ww / 2, if lit then WARM else side(NAVY), if lit then NEON else nil)
			if lod == 1 then
				if not lit then
					S:box(X(0.8), y, z - 0.2, X(1), y + h, z + 0.2, trim)
					S:box(X(0.8), y + h * 0.5, z - ww / 2, X(1), y + h * 0.5 + 0.4, z + ww / 2, trim)
				end
				if style == "tan" then
					for q = -1, 1, 2 do
						S:box(X(0), y - 0.4, z + q * (ww / 2 + 1), X(0.7), y + h + 0.4, z + q * (ww / 2 + 3.4), side(NAVY))
					end
				end
			end
		end
		local kind = k % 4
		if kind == 0 then
			arched(6, 7.4, 6, c, true)
			square(22.6, 5, 5.4, c, false)
		elseif kind == 1 then
			arched(4.4, 7.6, 8, c, false)
			square(22.6, 5.6, 5.6, c, true)
		elseif kind == 2 then
			arched(6, 7.4, 6, c, true)
			if lod == 1 and style ~= "gold" then
				pennant(S, X(0.2), d, 29.6, c, 6.4, 8, false)
			else
				square(22.6, 5.6, 5.6, c, true)
			end
		else
			arched(6, 6.4, 6, c, false)
			square(22.6, 5.6, 5.6, c, true)
		end
		-- frieze: a round window and a framed panel in every bay
		local r = c - w * 0.22
		local face = CFrame.new(X(0.2), 38.8, r)
		if style == "gold" then
			S:disc(face, 0.6, 7.6, trim)
			S:disc(CFrame.new(X(0.5), 38.8, r), 0.5, 6.6, side(NAVY))
			if lod == 1 then
				S:box(X(0.6), 37.2, r - 1.9, X(1), 38.4, r + 1.9, side(GOLD))
				for q = -1, 1 do
					S:box(X(0.6), 38.4, r + q * 1.5 - 0.5, X(1), 40.4 + (1 - math.abs(q)) * 0.6, r + q * 1.5 + 0.5, side(GOLD))
				end
			end
		else
			local ringc = if style == "tan" then GOLD else hex("CFE2F4")
			S:disc(face, 0.6, 7.2, side(ringc))
			S:disc(CFrame.new(X(0.5), 38.8, r), 0.5, 5, side(INKY))
			if lod == 1 and style == "tan" then
				for q = 0, 7 do
					local a2 = q * math.pi / 4
					S:block(CFrame.new(X(0.2), 38.8 + math.sin(a2) * 4, r + math.cos(a2) * 4) * CFrame.Angles(a2, 0, 0), V(0.4, 1.5, 1.5), side(GOLD))
				end
			end
		end
		if lod == 1 then
			local p = c + w * 0.22
			S:box(X(0), 35, p - 4.6, X(0.4), 42.6, p + 4.6, trim)
			S:box(X(0.3), 35.8, p - 3.8, X(0.6), 41.8, p + 3.8, pn)
			S:block(CFrame.new(X(0.6), 38.8, p) * CFrame.Angles(math.pi / 4, 0, 0), V(0.4, 1.5, 1.5), side(GOLD))
		end
	end
end

-- Alternating squares over [-half, half], one of them centred on the lane.
local function checks(S: any, half: number, z0: number, z1: number, t: number, color: Color3)
	local rows = math.floor((z1 - z0) / t + 0.5)
	local cols = math.ceil(half / t - 0.5)
	for i = 0, rows - 1 do
		for k = -cols, cols do
			if (i + k) % 2 ~= 0 then
				local a, b = math.max(-half, (k - 0.5) * t), math.min(half, (k + 0.5) * t)
				S:box(a, 0, z0 + i * t, b, 0.06, math.min(z1, z0 + (i + 1) * t), color)
			end
		end
	end
end

-- Brass posts and a sagging red rope along x.
local function ropes(S: any, x: number, z0: number, z1: number)
	local red = side(hex("9A2444"))
	local n = math.floor((z1 - z0) / 15.4)
	local w = (z1 - z0) / n
	for i = 0, n - 1 do
		local z = z0 + (i + 0.5) * w
		S:post(V(x, 0, z), 0.5, 2, side(GOLD))
		S:post(V(x, 0, z), 4.2, 0.8, side(GOLD))
		S:post(V(x, 4.2, z), 0.8, 1.6, side(GOLD))
		S:limb(V(x, 3.9, z), V(x, 2.5, z + w * 0.5), 0.42, red)
		S:limb(V(x, 2.5, z + w * 0.5), V(x, 3.9, z + w), 0.42, red)
	end
end

-- The lane floor and the strips at the foot of the fronts.
function Kingdom.lane(S: any, style: string, z0: number, z1: number, lod: number)
	local H = Kingdom.HALF
	if style == "court" then
		S:box(-30.4, -5, z0, 30.4, 0, z1, top(hex("D2B69E")))
		checks(S, 30.4, z0, z1, Kingdom.TILE, top(hex("E4E6C4")))
		for s = -1, 1, 2 do
			S:box(s * 30.4, -5, z0, s * 31.6, 0.7, z1, top(GOLD))
			S:box(s * 31.6, -5, 3, s * (H + 6), -0.1, z1, top(hex("7A6458")))
			if lod == 1 then
				ropes(S, s * 33.4, 3, z1)
			end
		end
	elseif style == "gold" then
		-- the carpet is wider further up the street
		local E = if z0 >= 40 * Kingdom.TILE then 27.6 else 30
		S:box(-H - 6, -5, z0, H + 6, 0, z1, top(hex("D2B69E")))
		if lod < 3 then
			checks(S, E, z0, z1, Kingdom.TILE, top(hex("E4E6C4")))
		end
		for s = -1, 1, 2 do
			S:box(s * 34, 0, z0, s * E, 0.2, z1, top(NAVY))
			for _, e in { E, 33.4 } do
				S:box(s * e, 0, z0, s * (e + 0.7), 0.5, z1, top(GOLD))
			end
			if lod == 1 then
				ropes(S, s * 34.6, z0, z1)
				for z = z0 + 8, z1 - 8, 20 do
					-- small gold beast on the carpet
					S:box(s * (E + 1.6), 0.2, z, s * (E + 3), 0.34, z + 3.4, top(GOLD))
					S:box(s * (E + 1.2), 0.2, z - 0.8, s * (E + 2.2), 0.34, z + 0.6, top(GOLD))
				end
			end
		end
	elseif style == "purple" then
		S:box(-H - 6, -5, z0, H + 6, 0, z1, top(hex("AE8CC8")))
		if lod == 1 then
			checks(S, 22.6, z0, z1, 6, top(hex("C8AEDA")))
		end
		for s = -1, 1, 2 do
			S:box(s * 33, 0, z0, s * 24.2, 0.7, z1, top(hex("C4E6E2")))
			S:box(s * 24.2, 0, z0, s * 22.6, 1.3, z1, top(hex("4CAEA4")))
			if lod == 1 then
				for z = z0 + 26, z1, 62 do
					for q = 0, 3 do
						S:ring(V(s * 24.4, 1 + q * 1.5, z), 6, 1.9 - q * 0.42, 0, (1.9 - q * 0.42) * 0.42, 2.1, 0.4, side(Kit.scale(hex("4CB8A8"), 0.92 + (q % 2) * 0.14)))
					end
				end
				for z = z0 + 8, z1, 17 do
					S:box(s * 30.6, 0.7, z - 1, s * 28.6, 1.1, z + 1.3, top(hex("8CD8CC")))
				end
			end
		end
	else
		S:box(-H - 6, -5, z0, H + 6, 0, z1, top(hex("C29A7E")))
		if lod == 1 then
			local b = top(hex("DDB48E"))
			for z = z0, z1 - 4, 8 do
				S:box(-18.4, 0, z, 18.4, 0.06, z + 4, b)
			end
		end
		for s = -1, 1, 2 do
			S:box(s * 33.6, 0, z0, s * 19, 1.6, z1, top(hex("3E9484")))
			S:box(s * 19.2, 0, z0, s * 18.2, 2, z1, top(GOLD))
			if lod == 1 then
				for z = z0 + 6, z1 - 24, 44 do
					S:box(s * 30.6, 1.6, z, s * 21, 1.8, z + 32, top(hex("9A8488")))
					S:box(s * 33.6, 0, z - 6, s * 18.2, 2.2, z - 5, top(GOLD))
					for q = 0, 26 do
						local c = ({ "E06A8C", "ECE6EA", "ECE6EA", "D8506C", "F0C8D4" })[q % 5 + 1]
						S:block(V(s * (22.2 + (q % 4) * 2.4 + (math.floor(q / 4) % 2) * 0.8), 2.2, z + 1.4 + math.floor(q / 4) * 4.4 + (q % 4) * 0.8), V(1.3, 0.9, 1.3), top(hex(c)))
					end
					S:post(V(s * 16.8, 0, z - 4), 7, 0.6, side(hex("2A2A52")))
					S:post(V(s * 16.8, 0, z - 4), 1, 2.2, side(hex("C8C0B4")))
					S:at(V(s * 16.8, 7, z - 4), 1.4, 1.8, 1.4, WARM, NEON)
				end
			end
		end
	end
end

-- Second row of buildings, set back on the terrace.
function Kingdom.upper(S: any, style: string, z0: number, z1: number, s: number, lod: number)
	local D, U = Kingdom.DECK, Kingdom.UPPER
	local X = function(o) return s * (Kingdom.STEP - o) end
	local wall = side(hex(if style == "purple" then "8E86CC" elseif style == "gold" then "A9A488" else "A8987A"))
	local trim = side(hex("BEC0B4"))
	S:box(X(0), D, z0, X(-5), U, z1, wall)
	S:box(X(1), D + 15.6, z0, X(0), D + 17, z1, trim)
	S:box(X(1.4), U - 1.8, z0, X(-5), U, z1, trim)
	S:box(X(0.6), D, z0, X(0), D + 1.6, z1, side(hex("A08C80")))
	local n = math.max(1, math.floor((z1 - z0) / 14 + 0.5))
	local w = (z1 - z0) / n
	for i = 0, n - 1 do
		local c = z0 + (i + 0.5) * w
		if lod == 1 then
			S:box(X(0.8), D, c - w / 2 - 0.9, X(0), U - 1.8, c - w / 2 + 0.9, trim)
		end
		local lit = (i * 7 + (if s > 0 then 1 else 0)) % 3 ~= 0
		local door = i % 3 == 1
		S:box(X(0.5), D + 1.6, c - 3, X(0), D + 11.4, c + 3, trim)
		S:box(X(0.8), D + (if door then 1 else 3.4), c - 2.2, X(0.3), D + 10.6, c + 2.2, if door then side(NAVY) else WARM, if door then nil else NEON)
		S:box(X(0.5), D + 19.6, c - 2.9, X(0), D + 28.4, c + 2.9, trim)
		S:box(X(0.8), D + 20.4, c - 2.1, X(0.3), D + 27.6, c + 2.1, if lit then WARM else side(NAVY), if lit then NEON else nil)
		if lod == 1 and style == "gold" and i % 4 == 3 then
			S:box(X(1.4), D + 14, c + w / 2 - 2, X(1), D + 26, c + w / 2 + 2, side(NAVY))
			S:disc(CFrame.new(X(1.5), D + 20.4, c + w / 2), 0.3, 2.8, side(GOLD))
		end
	end
end

-- Round tower with a pointed blue roof.
local function tower(S: any, b: Vector3, r: number, h: number, roof: number, n: number, windows: boolean)
	local wall = side(hex("B4AE9E"))
	S:post(b, h, r * 2, wall)
	S:post(b + V(0, h - 1.5, 0), 3, r * 2.3, side(CREAM))
	S:cone(b + V(0, h + 1.4, 0), r * 1.32, roof, n, function(i) return side(if i % 2 == 0 then ROOF else ROOF2) end)
	S:post(b + V(0, h + roof, 0), 4, 0.6, side(GOLD))
	if windows then
		for i = 0, 3 do
			local a = i * math.pi / 2 + 0.5
			local p = b + V(math.cos(a) * r, h * (0.45 + 0.2 * (i % 2)), math.sin(a) * r)
			S:block(CFrame.lookAt(p, p + V(math.cos(a), 0, math.sin(a))), V(2.2, 5, 0.6), WARM, NEON)
		end
	end
end
Kingdom.tower = tower

-- Cloud-like tree, blue or lavender.
local function cloudTree(S: any, b: Vector3, s: number, c: Color3, lod: number)
	local trunk = side(hex("3C3A9C"))
	S:limb(b, b + V(0, 13 * s, 0), 2.6 * s, trunk)
	if lod == 1 then
		for q = -1, 1, 2 do
			S:limb(b + V(0, 9 * s, 0), b + V(q * 5 * s, 15 * s, 0), 1.5 * s, trunk)
			S:limb(b + V(0, 9 * s, 0), b + V(0, 15 * s, q * 4 * s), 1.4 * s, trunk)
		end
	end
	for i, p in { { 0, 18.5, 0, 13 }, { -5.6, 16.6, 1, 9 }, { 5.6, 17, -1, 9.6 }, { 0.6, 15.6, 5.4, 8.6 }, { -1, 22.6, -1, 9 }, { 2.4, 16, -5.4, 8.4 }, { -5, 20.4, -3, 7.6 }, { 5, 21, 2.6, 7.4 } } do
		if lod == 1 or i < 5 then
			S:ball(b + V(p[1], p[2], p[3]) * s, p[4] * s, side(Kit.scale(c, 0.9 + (i % 3) * 0.08)))
		end
	end
end
Kingdom.cloudTree = cloudTree

-- The castle island. Its gate looks down the lane.
function Kingdom.island(S: any, lod: number)
	local wall, wall2, trim = side(hex("A6A190")), side(hex("9C9786")), side(hex("C2C2B6"))
	local ground, ground2 = top(hex("DAB79C")), top(hex("E8DCC4"))
	local brick = side(hex("8C7278"))
	local XI, Z0, Z1 = 166, -4.5, -315
	local KZ = -115
	S:box(-XI, -0.6, Z0, XI, 0.8, Z1, side(hex("8A7C78")))
	S:box(-XI, -10, Z0 - 7, XI, -0.6, Z1, side(hex("4C5AC4")))
	S:box(-XI, 0.8, Z0, XI, 1.1, Z1, ground)
	-- pale path from the edge to the steps
	S:box(-13.4, 1.1, Z0, 13.4, 1.3, KZ, ground2)
	-- enclosing wall: open towards the lane, with flank walls beside the keep
	local function rampart(x0: number, z0: number, x1: number, z1: number)
		local h = 25
		S:box(x0, 2, z0, x1, 2 + h, z1, wall)
		S:box(x0, 2, z0, x1, 5, z1, brick)
		local alongX = math.abs(x1 - x0) > math.abs(z1 - z0)
		local len = if alongX then math.abs(x1 - x0) else math.abs(z1 - z0)
		for i = 0, math.floor(len / 9) - 1 do
			local u = (i + 0.5) * 9
			if alongX then
				S:box(math.min(x0, x1) + u - 2.6, 2 + h, z0, math.min(x0, x1) + u + 2.6, 5 + h, z1, trim)
			else
				S:box(x0, 2 + h, math.min(z0, z1) + u - 2.6, x1, 5 + h, math.min(z0, z1) + u + 2.6, trim)
			end
		end
	end
	for s = -1, 1, 2 do
		rampart(s * 50, -48, s * 150, -54)
		-- gate tower on a flared foot
		S:post(V(s * 47, 1, -52), 6, 18, brick)
		S:post(V(s * 47, 6, -52), 1.4, 16.8, wall2)
		S:post(V(s * 47, 7, -52), 38, 14.8, wall)
		S:post(V(s * 47, 29, -52), 1.6, 15.8, trim)
		S:box(s * 47 - 1.6, 31, -44.8, s * 47 + 1.6, 39, -44.1, side(NAVY))
		S:post(V(s * 47, 44, -52), 7, 17.6, trim)
		S:post(V(s * 47, 68, -52), 6, 0.5, side(GOLD))
		S:post(V(s * 47, 67.6, -52), 1.6, 1.6, side(GOLD))
		S:cone(V(s * 47, 51, -52), 8.7, 17.4, if lod == 1 then 14 else 10, function(i) return side(if i % 2 == 0 then ROOF else ROOF2) end)
		-- flank wall banner and slit windows
		local px = s * 77
		S:box(px - 5, 11, -47.9, px + 5, 24, -47.2, side(NAVY))
		S:tri(V(px - 5, 11, -47.5), V(px, 11, -47.5), V(px - 5, 6.6, -47.5), 0.6, side(NAVY))
		S:tri(V(px + 5, 11, -47.5), V(px, 11, -47.5), V(px + 5, 6.6, -47.5), 0.6, side(NAVY))
		S:box(px - 5.6, 23.6, -48, px + 6, 25, -46.8, side(GOLD))
		S:disc(CFrame.new(px, 17.6, -47.1) * CFrame.Angles(0, math.pi / 2, 0), 0.4, 6.4, side(GOLD))
		S:disc(CFrame.new(px, 17.6, -46.9) * CFrame.Angles(0, math.pi / 2, 0), 0.4, 3, side(NAVY))
		for _, o in { -18, 16 } do
			S:box(px + o - 1, 11, -48, px + o + 1, 18, -47.4, side(NAVY))
		end
		-- outer ramparts and corner towers
		rampart(s * 150, -54, s * 144, Z1)
		tower(S, V(s * 75, 1, -226), 13, 46, 24, 14, true)
		tower(S, V(s * 147, 1, -51), 10, 34, 20, 14, true)
		tower(S, V(s * 118, 1, -200), 10, 40, 22, 14, true)
		cloudTree(S, V(s * 44, 1, -82), 1.5, hex("4E7CB8"), lod)
		cloudTree(S, V(s * 88, 1, -92), 1.6, if s < 0 then hex("8AB8F0") else hex("B4A4F0"), lod)
		cloudTree(S, V(s * 104, 1, -84), 1.5, if s < 0 then hex("B4A4F0") else hex("8AB8F0"), lod)
		cloudTree(S, V(s * 116, 1, -98), 1.3, hex("8CB4DC"), 2)
	end
	rampart(-XI, Z1, XI, Z1 + 6)
	-- keep: pillared front with a tall blue door between lit windows
	S:box(-54, 1, KZ, 54, 57, KZ - 60, wall)
	S:box(-56, 1, KZ + 1, 56, 6, KZ - 62, brick)
	S:box(-57, 57, KZ + 3, 57, 60, KZ - 63, trim)
	S:box(-56, 29, KZ + 1.6, 56, 30.6, KZ, trim)
	for i = 0, 5 do
		S:box(-13 - 1.2 * (3 - i), 1 + i * 0.5, KZ + 14 - i * 2, 13 + 1.2 * (3 - i), 1.5 + i * 0.5, KZ, trim)
	end
	S:box(-8, 4, KZ + 1.4, 8, 16.4, KZ, trim)
	S:disc(CFrame.new(0, 16.4, KZ + 0.7) * CFrame.Angles(0, math.pi / 2, 0), 1.4, 16, trim)
	S:box(-6, 4, KZ + 2, 6, 16.4, KZ, side(NAVY))
	S:disc(CFrame.new(0, 16.4, KZ + 1) * CFrame.Angles(0, math.pi / 2, 0), 2, 12, side(NAVY))
	S:box(-0.25, 4, KZ + 2.3, 0.25, 22, KZ + 2, side(hex("6E62E8")))
	for s = -1, 1, 2 do
		-- lamp columns either side of the steps
		for _, q in { { 13, -55 }, { 12, -64 }, { 11, -73 } } do
			local b = V(s * q[1], 1, q[2])
			S:post(b, 19, 0.9, side(hex("2C2850")))
			S:post(b, 1.6, 3.6, side(hex("B8AFA0")))
			for k = 0, 1 do
				S:at(b + V(0, 7 + k * 5, 0), 1.6, 1, 1.6, side(GOLD))
			end
			S:box(b.X - 2.4, 14.4, b.Z - 0.3, b.X + 2.4, 15, b.Z + 0.3, side(hex("2C2850")))
			for k = -1, 1 do
				S:at(b + V(k * 2.1, 14 + (1 - math.abs(k)) * 4, 0), 1.5, 2.4, 1.5, WARM, NEON)
			end
		end
		for i, x in { 45, 30 } do
			S:box(s * x - 6, 6, KZ + 0.8, s * x + 6, 26, KZ, trim)
			S:box(s * x - 4.6, 7, KZ + 1.2, s * x + 4.6, 25, KZ + 0.6, WARM, NEON)
			local dark = i == 1 and s > 0
			S:box(s * x - 4.4, 32, KZ + 0.8, s * x + 4.4, 50, KZ, trim)
			S:box(s * x - 3.2, 33, KZ + 1.2, s * x + 3.2, 49, KZ + 0.6, if dark then side(NAVY) else WARM, if dark then nil else NEON)
		end
		for _, x in { 12.6, 22, 37, 52.5 } do
			S:box(s * x - 1.7, 4, KZ + 2.6, s * x + 1.7, 57, KZ, trim)
		end
	end
	-- black sun over the door
	S:disc(CFrame.new(0, 41, KZ + 1.4) * CFrame.Angles(0, math.pi / 2, 0), 1, 13.4, hex("F2D93A"), NEON)
	S:disc(CFrame.new(0, 41, KZ + 2) * CFrame.Angles(0, math.pi / 2, 0), 1, 10.4, side(INKY))
	-- balustrade and the blue hipped roof behind it
	S:box(-54, 64, KZ + 1, 54, 65.4, KZ - 1, trim)
	S:box(-54, 60, KZ - 0.4, 54, 64, KZ - 0.8, side(NAVY))
	for x = -53, 53, 3 do
		S:box(x - 0.6, 60, KZ + 0.6, x + 0.6, 64, KZ - 0.2, trim)
	end
	for i = 0, 5 do
		S:box(-50 + i * 4, 60 + i * 4, KZ - 6 - i * 3, 50 - i * 4, 64 + i * 4, KZ - 56 + i * 3, side(if i % 2 == 0 then ROOF else ROOF2))
	end
	-- crowned central tower and four big round ones
	S:box(-16, 66, KZ - 18, 16, 104, KZ - 46, wall)
	S:box(-18, 104, KZ - 16, 18, 108, KZ - 48, trim)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local c = V(0, 108, KZ - 32)
		local d = V(math.cos(a), 0, math.sin(a))
		S:limb(c + d * 12, c + d * 13 + V(0, 13, 0), 3, side(GOLD))
		S:limb(c + d * 13 + V(0, 12, 0), c + V(0, 21, 0), 1.8, side(GOLD))
	end
	S:post(V(0, 108, KZ - 32), 4, 26, side(GOLD))
	S:post(V(0, 112, KZ - 32), 8, 18, side(hex("2C50D8")))
	S:ball(V(0, 129, KZ - 32), 7, side(GOLD))
	for s = -1, 1, 2 do
		-- from the lane the front pair would hide the keep, so they belong to the model
		for _, z in if lod == 1 then { KZ - 58 } else { KZ + 4, KZ - 60 } do
			tower(S, V(s * 52, 1, z), 15, 74, 42, 16, true)
		end
		-- low annexe with a gable roof beside the court
		S:box(s * 96, 1, -100, s * 140, 26, -136, wall)
		for i = 0, 4 do
			S:box(s * 94, 26 + i * 4, -98 - i * 4, s * 142, 30 + i * 4, -138 + i * 4, side(if i % 2 == 0 then ROOF else ROOF2))
		end
		for q = 0, 3 do
			S:box(s * 140.4, 9, -104 - q * 8, s * 140, 19, -108 - q * 8, WARM, NEON)
		end
	end
	for i = 0, 6 do
		cloudTree(S, V(-90 + i * 30, 2, -270 + (i % 2) * 8), 1, if i % 2 == 0 then hex("8AB8F0") else hex("C0A8F0"), 2)
	end
end

-- Terraces, upper town, trees and outer walls along the trench, for the model only.
function Kingdom.city(S: any, length: number, yield: any)
	local rng = Random.new(77)
	local W, D, U, H, T = Kingdom.WIDTH, Kingdom.DECK, Kingdom.UPPER, Kingdom.HALF, Kingdom.STEP
	local E = 2.3 -- the blocks stop just short of the end of the lane
	local wall, trim = side(hex("A6A190")), side(hex("C2C2B6"))
	local d1, d2 = top(hex("A8A0EC")), top(hex("C8BCF0"))
	local w1, w2 = side(hex("9A8E88")), side(hex("B8B0A2"))
	local band = side(hex("6E68D8"))
	-- checked masonry on a face at z = E or x = +-W
	local function masonry(put: any, u0: number, u1: number, y1: number, t: number)
		for i = 0, math.ceil((u1 - u0) / t) - 1 do
			for k = 0, math.ceil((y1 + 18) / t) - 1 do
				if (i + k) % 2 == 0 then
					local y = y1 - k * t
					put(u0 + i * t, math.max(-18, y - t), math.min(u1, u0 + (i + 1) * t), y, if k == 0 then band else w2)
				end
			end
		end
	end
	for s = -1, 1, 2 do
		S:box(s * (H + 5), -18, E, s * T, D, length, w1)
		S:box(s * T, -18, E, s * W, U, length, w1)
		S:box(s * T, U, E, s * W, U + 0.3, length, d1)
		S:box(s * (H - 1), D, E, s * T, D + 0.3, length, top(hex("E9D4CE")))
		masonry(function(a, y0, b, y1, c) S:box(s * a, y0, E - 0.3, s * b, y1, E, c) end, H, T, D, 4.67)
		masonry(function(a, y0, b, y1, c) S:box(s * a, y0, E - 0.3, s * b, y1, E, c) end, T, W, U, 5.1)
		masonry(function(a, y0, b, y1, c) S:box(s * W, y0, a, s * (W + 0.3), y1, b, c) end, E, E + 420, U, 10)
		S:box(s * W, U - 10, E + 420, s * (W + 0.3), U, length, band)
		yield()
		-- the terrace: striped walk, standards and planters
		for i = 0, 24 do
			S:box(s * (H + 1), D + 0.3, 6 + i * 12, s * (T - 1), D + 0.5, 12 + i * 12, top(hex("D9B4B8")))
		end
		for i = 0, 9 do
			local b = V(s * 41, D, 14 + i * 46)
			S:post(b, 22, 0.8, side(hex("2A2456")))
			S:box(b.X - 0.2, D + 8, b.Z + 0.4, b.X + 0.2, D + 21, b.Z + 5.4, side(NAVY))
			S:at(b + V(s * 8, 0, 22), 5, 2, 5, side(hex("9CC8DC")))
		end
		-- upper deck checks
		for i = 0, 41 do
			for k = 0, 8 do
				if (i + k) % 2 == 0 then
					S:box(s * (T + k * 11.4), U + 0.3, E + i * 11.4, s * math.min(W, T + (k + 1) * 11.4), U + 0.5, E + (i + 1) * 11.4, d2)
				end
			end
		end
		for _, q in { { "gold", E, 654, 2 }, { "purple", 654, length, 3 } } do
			Kingdom.upper(S, q[1], q[2], q[3], s, q[4])
		end
		yield()
		-- chapel by the edge
		S:box(s * 78, U, 14, s * 102, U + 17, 62, wall)
		for i = 0, 5 do
			S:box(s * (76.6 + i * 2.2), U + 17 + i * 2.4, 12, s * (103.4 - i * 2.2), U + 19.4 + i * 2.4, 64, side(if i % 2 == 0 then ROOF else ROOF2))
		end
		S:box(s * 77, U + 16, 13, s * 103, U + 17.4, 63, trim)
		for i = 0, 3 do
			S:box(s * 102.4, U + 4, 19 + i * 11, s * 102, U + 13, 24 + i * 11, WARM, NEON)
			S:box(s * (80 + i * 5.6), U + 3, 13.6, s * (83.4 + i * 5.6), U + 13, 14, WARM, NEON)
		end
		tower(S, V(s * 161, U, 36), 6, 20, 14, 8, false)
		tower(S, V(s * 134, U, 56), 9, 32, 22, 8, true)
		tower(S, V(s * 136, U, 110), 12, 40, 26, 8, true)
	end
	yield()
	local z = 22
	local n = 0
	while z < length - 40 do
		for s = -1, 1, 2 do
			local far = z > 760
			-- outer parapet with turrets
			S:box(s * 159, U, z, s * 164, U + 13, z + 40, wall)
			S:box(s * 158, U + 13, z, s * 165, U + 15, z + 40, trim)
			if n % 2 == 1 then
				tower(S, V(s * 161, U, z + 38), 6, 22, 16, 8, false)
			end
			for i = 1, if far then 2 else 5 do
				cloudTree(S, V(s * rng:NextNumber(108, 152), U, z + rng:NextNumber(if n == 0 then 30 else 0, 40)), rng:NextNumber(0.62, 0.95), if i % 4 == 0 then hex("C0B0F4") else hex("7CB4EE"), 2)
			end
			if z > 62 then
				-- houses along the inner edge
				local h = 16 + rng:NextInteger(0, 2) * 5
				S:box(s * 66, U, z, s * 88, U + h, z + 36, wall)
				S:box(s * 65, U + h, z - 1, s * 89, U + h + 1.6, z + 37, trim)
				for i = 0, 2 do
					S:box(s * (66 + i * 3), U + h + 1.6 + i * 3.4, z + 1, s * (88 - i * 3), U + h + 5 + i * 3.4, z + 35, side(if i % 2 == 0 then ROOF else ROOF2))
				end
				if not far then
					for q = 0, 2 do
						local lit = (n + q) % 3 ~= 0
						S:box(s * 65.8, U + 5, z + 4 + q * 11, s * 66.2, U + 12, z + 9 + q * 11, if lit then WARM else side(NAVY), if lit then NEON else nil)
						S:box(s * 88.2, U + 5, z + 4 + q * 11, s * 87.8, U + 12, z + 9 + q * 11, if lit then WARM else side(NAVY), if lit then NEON else nil)
					end
				end
			end
			if n % 2 == 0 and z > 120 then
				tower(S, V(s * rng:NextNumber(100, 128), U, z + 18), rng:NextNumber(8, 12), rng:NextNumber(28, 42), rng:NextNumber(20, 28), 8, not far)
			elseif n % 4 == 3 then
				-- hall with a gable roof
				S:box(s * 98, U, z + 4, s * 126, U + 16, z + 30, wall)
				for i = 0, 3 do
					S:box(s * (96 + i * 4), U + 16 + i * 4, z + 2, s * (128 - i * 4), U + 20 + i * 4, z + 32, side(if i % 2 == 0 then ROOF else ROOF2))
				end
			end
			if z > 654 then
				cloudTree(S, V(s * 50, D, z + 10), 0.9, hex("C6A8F4"), 2)
			end
		end
		z += 40
		n += 1
		if n % 4 == 0 then
			yield()
		end
	end
	-- the round fountain on the right-hand deck
	S:post(V(112, U, 840), 3, 46, side(hex("BCD8EC")))
	S:post(V(112, U + 3, 840), 10, 18, side(hex("F0D8B8")))
	S:ball(V(112, U + 17, 840), 14, WARM, NEON)
end

-- What rises above the fronts along the real street.
function Kingdom.rim(S: any, style: string, z0: number, z1: number, rng: any)
	local D, U = Kingdom.DECK, Kingdom.UPPER
	for s = -1, 1, 2 do
		Kingdom.upper(S, style, z0, z1, s, 1)
		if style == "purple" then
			for z = z0 + 14, z1 - 6, 30 do
				cloudTree(S, V(s * (50 + rng:NextNumber(-4, 4)), D, z), rng:NextNumber(0.8, 1.1), if rng:NextNumber() < 0.7 then hex("C6A8F4") else hex("8AB8F0"), 1)
			end
		end
		for z = z0 + 10, z1 - 30, 74 do
			if rng:NextNumber() < 0.6 then
				tower(S, V(s * 78, U, z + 20), 8, 26, 24, 10, true)
			else
				for i = 0, 3 do
					S:box(s * (64 + i * 3), U + i * 4, z, s * (90 - i * 3), U + 4 + i * 4, z + 44, side(if i % 2 == 0 then ROOF else ROOF2))
				end
			end
		end
	end
	if style == "gold" then
		-- standards on poles along the carpet
		for z = 89.5, z1, 118.5 do
			if z >= z0 then
				for s = -1, 1, 2 do
					local b = V(s * 29.6, 0, z)
					S:at(b, 3.4, 1, 3.4, side(GOLD))
					S:post(b, 18, 0.7, side(hex("2A2456")))
					S:box(b.X - 3.2, 17.4, z + 0.3, b.X + 3.2, 18.2, z + 0.9, side(GOLD))
					S:box(b.X - 2.5, 8.6, z + 0.5, b.X + 2.5, 17.4, z + 0.9, side(NAVY))
					S:tri(V(b.X - 2.5, 8.6, z + 0.7), V(b.X, 8.6, z + 0.7), V(b.X - 2.5, 6, z + 0.7), 0.4, side(NAVY))
					S:tri(V(b.X + 2.5, 8.6, z + 0.7), V(b.X, 8.6, z + 0.7), V(b.X + 2.5, 6, z + 0.7), 0.4, side(NAVY))
					S:disc(CFrame.new(b.X, 13, z + 1) * CFrame.Angles(0, math.pi / 2, 0), 0.3, 3.6, side(GOLD))
					S:disc(CFrame.new(b.X, 13, z + 1.2) * CFrame.Angles(0, math.pi / 2, 0), 0.3, 1.6, side(NAVY))
				end
			end
		end
	else
		for _, z in { 867, 1334, 1723 } do
			if z >= z0 and z < z1 then
				local prev = V(-36, 40, z)
				for i = 1, 20 do
					local t = i / 20
					local p = V(-36 + 72 * t, 40 - 7 * 4 * t * (1 - t), z)
					S:limb(prev, p, 0.3, side(hex("8E1E3E")))
					S:tri(p + V(-1.3, 0, 0.3), p + V(1.3, 0, 0.3), p + V(0, -3.2, 0.3), 0.2, side(if i % 4 == 0 then hex("E8CC3C") elseif i % 2 == 0 then hex("6C8CE8") else NAVY))
					prev = p
				end
			end
		end
	end
end

-- Large square studs, six to a check, around the landing spot.
function Kingdom.studs(S: any, rows: number)
	local e1, f1 = top(hex("B0937F")), top(hex("D4B8A0"))
	local e2, f2 = top(hex("DADBBB")), top(hex("E6E8C6"))
	local t = Kingdom.TILE
	local u = t / 6
	for i = 0, rows - 1 do
		for k = -3, 3 do
			local pale = (i + k) % 2 ~= 0
			for a = 0, 5 do
				local x = (k - 0.5) * t + (a + 0.5) * u
				if math.abs(x) < 30 then
					for b = 0, 5 do
						local z = i * t + (b + 0.5) * u
						S:box(x - 0.36, 0.06, z - 0.36, x + 0.36, 0.1, z + 0.36, if pale then e2 else e1)
						S:box(x - 0.29, 0.1, z - 0.31, x + 0.29, 0.12, z + 0.29, if pale then f2 else f1)
					end
				end
			end
		end
	end
end

-- The stretches of the kingdom, measured from the end of the lane.
Kingdom.SECTIONS = { { "court", 0, Kingdom.COURT }, { "gold", Kingdom.COURT, 654 }, { "purple", 654, 1274 }, { "tan", 1274, 1918 } }

-- `scale` is studs of model per stud of the real thing.
function Kingdom.model(parent: any, origin: CFrame, scale: number, yield: any)
	local S = Stage.new(parent, origin, scale * Kingdom.UNIT)
	Kingdom.island(S, 2)
	yield()
	-- the first stretch is seen from the ground in the close-up, so it gets full detail
	for _, q in { { "court", 0, Kingdom.COURT, 1 }, { "gold", Kingdom.COURT, 24 * Kingdom.TILE, 1 }, { "gold", 24 * Kingdom.TILE, 654, 3 }, { "purple", 654, 1700, 3 } } do
		Kingdom.lane(S, q[1], q[2], q[3], q[4])
		for s = -1, 1, 2 do
			Kingdom.facade(S, if q[1] == "court" then "gold" else q[1], math.max(2.3, q[2]), q[3], s, if q[4] == 1 and q[2] > 0 then 2 else q[4])
		end
		yield()
	end
	Kingdom.studs(S, 6)
	Kingdom.city(S, 1700, yield)
	return S
end

return Kingdom
