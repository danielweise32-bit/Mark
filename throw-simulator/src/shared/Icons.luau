-- The illustrated HUD icons, built from live rounded frames (no image assets).
-- Children use scale units, so moving or resizing the root is all it takes to animate one.
local Ui = require(script.Parent.Ui)
local hex = Color3.fromHex
local Icons = {}

local function piece(parent: any, x: number, y: number, w: number, h: number, rot: number, color: Color3, round: number, z: number, transparency: number?): any
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(w, h)
	f.Rotation = rot
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.ZIndex = z
	if transparency then
		f.BackgroundTransparency = transparency
	end
	if round > 0 then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(round, 0)
		c.Parent = f
	end
	f.Parent = parent
	return f
end
-- Capsule between two points given in a 0..1 square.
local function capsule(parent: any, x0: number, y0: number, x1: number, y1: number, w: number, color: Color3, z: number, aspect: number?): any
	local k = aspect or 1 -- height / width of the parent
	local dx, dy = x1 - x0, (y1 - y0) * k
	local len = math.sqrt(dx * dx + dy * dy)
	return piece(parent, (x0 + x1) / 2, (y0 + y1) / 2, len + w, w / k, math.deg(math.atan2(dy, dx)), color, 0.5, z)
end
Icons.capsule = capsule

local INK = hex("0C2A08")
-- global light on the leaves: position along the light axis -> colour
local function leafColor(t: number): Color3
	local stops = { { 0, hex("62E02C") }, { 0.35, hex("3CD012") }, { 0.62, hex("2FBE0A") }, { 0.82, hex("179608") }, { 1, hex("0B7206") } }
	t = math.clamp(t, 0, 1)
	for i = 2, #stops do
		if t <= stops[i][1] then
			local a, b = stops[i - 1], stops[i]
			return a[2]:Lerp(b[2], (t - a[1]) / (b[1] - a[1]))
		end
	end
	return stops[#stops][2]
end

-- Fills a square parent. `lite` drops the shading for the many particles in a burst.
-- Each heart is a diamond plus two circles, in units of 1/118 of the icon.
function Icons.clover(parent: any, z: number, lite: boolean?, tilt: number?)
	local U = 1 / 118
	local cx, cy = 59, 55
	-- the many small ones have a softer, green outline and light tips
	local line = if lite then hex("145A12") else INK
	for pass = 1, 2 do
		local col = if pass == 1 then line else hex("3FBF1C")
		local w = (if pass == 1 then 13.5 else 6.5) * U
		capsule(parent, 55.5 * U, 97 * U, 53.5 * U, 106 * U, w, col, z + pass - 1)
		capsule(parent, 53.5 * U, 106 * U, 47 * U, 113 * U, w, col, z + pass - 1)
	end
	local sizes = { 1, 0.93, 0.82, 0.93 }
	for pass = 1, 2 do
		for leaf = 0, 3 do
			local deg = leaf * 90 + (tilt or 6)
			local a = math.rad(deg)
			local ux, uy = math.sin(a), -math.cos(a) -- outward
			local vx, vy = math.cos(a), math.sin(a) -- sideways
			local k = sizes[leaf + 1]
			local gap = 2.2
			local s, r, e, h = 29.5 * k, 14.2 * k, 14 * k, 34 * k
			local grow = if pass == 1 then (if lite then 6 else 8.4) else 0
			local mid = gap + s * 0.7071
			local bits = {
				{ cx + ux * mid, cy + uy * mid, s, deg + 45, 0.04 },
				{ cx + ux * (gap + h) + vx * e, cy + uy * (gap + h) + vy * e, r * 2, deg, 0.5 },
				{ cx + ux * (gap + h) - vx * e, cy + uy * (gap + h) - vy * e, r * 2, deg, 0.5 },
			}
			local lcx, lcy = cx + ux * (gap + 26 * k), cy + uy * (gap + 26 * k)
			local half = 29 * k
			local lx, ly = 0.6, 0.8
			for n, bit in bits do
				local f = piece(parent, bit[1] * U, bit[2] * U, (bit[3] + grow) * U, (bit[3] + grow) * U, bit[4], if pass == 1 then line else hex("2FC414"), bit[5] * (if pass == 1 and n == 1 then 4 else 1), z + (pass - 1) * 2)
				if pass == 2 and lite and n > 1 then
					f.BackgroundColor3 = Color3.new(1, 1, 1)
					Ui.gradient(f, 90, { hex("5CF02E"), hex("2BB414") })
				end
				if pass == 2 and not lite then
					f.BackgroundColor3 = Color3.new(1, 1, 1)
					-- one light axis for the whole leaf, resolved per piece so the joins vanish
					local along = ((bit[1] - lcx) * lx + (bit[2] - lcy) * ly) / (2 * half) + 0.5
					local rel = math.deg(math.atan2(ly, lx)) - bit[4]
					local ext = bit[3] * (math.abs(math.cos(math.rad(rel))) + math.abs(math.sin(math.rad(rel)))) / (2 * half)
					local ks = {}
					for i = 0, 5 do
						ks[i + 1] = leafColor(along + (i / 5 - 0.5) * ext)
					end
					Ui.gradient(f, rel, ks)
				end
			end
			if pass == 2 and not lite then
				-- soft light on the upper-left lobe
				local side = if -vx - vy > 0 then 1 else -1
				local hx = cx + ux * (gap + h) + vx * e * side - 3 * k
				local hy = cy + uy * (gap + h) + vy * e * side - 4.5 * k
				for q = 1, 3 do
					piece(parent, hx * U, hy * U, (19 - q * 3.5) * k * U, (12 - q * 2.2) * k * U, -32, hex("B8F05A"), 0.5, z + 4, 0.74)
				end
			end
		end
	end
end

-- Four-point white glint.
function Icons.glint(parent: any, x: number, y: number, s: number, z: number, color: Color3?)
	for _, r in { 45, 45 + 90 } do
		piece(parent, x, y, s, s * 0.16, r, color or Color3.new(1, 1, 1), 0.5, z)
	end
	piece(parent, x, y, s * 0.34, s * 0.34, 0, color or Color3.new(1, 1, 1), 0.5, z)
end

-- Rainbow carrot. Parent should be 47 x 35.
function Icons.carrot(parent: any, z: number)
	local W, H = 47, 35
	local ink = hex("1C120C")
	local function P(u: number, v: number): (number, number)
		return (u / 9 - 7) / W, (v / 9 - 4.5) / H
	end
	-- leaves
	for pass = 1, 3 do
		local w = if pass == 1 then 8.8 elseif pass == 2 then 5.2 else 1.7
		local col = if pass == 1 then ink elseif pass == 2 then hex("4FAE56") else hex("9ADCA0")
		for _, l in { { 98, 166, 160, 196 }, { 96, 268, 170, 226 }, { 152, 318, 188, 258 } } do
			local x0, y0 = P(l[1], l[2])
			local x1, y1 = P(l[3], l[4])
			capsule(parent, x0, y0, x1, y1, w / W, col, z + pass - 1, H / W)
		end
	end
	-- body: short slices across the axis, narrow enough to read as one tapered shape
	local bx, by = P(196, 222)
	local tx, ty = P(468, 66)
	local ang = math.deg(math.atan2((ty - by) * H, (tx - bx) * W))
	local bar = Instance.new("Frame")
	bar.AnchorPoint = Vector2.new(0.5, 0.5)
	bar.Position = UDim2.fromScale((bx + tx) / 2, (by + ty) / 2)
	local len = math.sqrt(((tx - bx) * W) ^ 2 + ((ty - by) * H) ^ 2)
	bar.Size = UDim2.fromScale(len / W, 20 / H)
	bar.BackgroundTransparency = 1
	bar.Rotation = ang
	bar.ZIndex = z + 3
	bar.Parent = parent
	local N = 17
	local function profile(t: number): number
		return math.max(0.2, 1 - 0.80 * t ^ 1.75) * (if t < 0.05 then 0.9 else 1)
	end
	local rainbow = { hex("DC1C1A"), hex("E83C1C"), hex("F08A24"), hex("F0CC24"), hex("B4DC24"), hex("34CC1E"), hex("2CAE8C"), hex("2A66DC"), hex("2C2ED0"), hex("5C1EB4") }
	local function hue(t: number): Color3
		local p = math.clamp(t, 0, 1) * (#rainbow - 1)
		local i = math.min(math.floor(p), #rainbow - 2)
		return rainbow[i + 1]:Lerp(rainbow[i + 2], p - i)
	end
	for i = 0, N - 1 do
		local t = (i + 0.5) / N
		local h = profile(t)
		piece(bar, t, 0.5, 1 / N + 0.055, h + 0.23, 0, ink, if i == 0 or i == N - 1 then 0.45 else 0, 1)
		piece(bar, t, 0.5, 1 / N + 0.012, h, 0, hue(t), if i == 0 then 0.3 else 0, 2)
	end
	for _, m in { { 0.17, 0.80, 0.30 }, { 0.36, 0.17, 0.24 }, { 0.52, 0.68, 0.22 }, { 0.66, 0.20, 0.16 } } do
		piece(bar, m[1], m[2], 0.032, m[3], 0, ink, 0.5, 3)
	end
end

-- Flexed arm in gold. Parent should be 36 x 40.
function Icons.arm(parent: any, z: number)
	local W, H = 36, 40
	local ink = hex("22100A")
	local function P(u: number, v: number): (number, number)
		return (u / 9 - 7.5) / W, (v / 9 - 45.5) / H
	end
	local fill = hex("E4BB36")
	for pass = 1, 2 do
		local g = if pass == 1 then 4.8 else 0
		local function cap(a: number, b: number, c: number, d: number, w: number)
			local x0, y0 = P(a, b)
			local x1, y1 = P(c, d)
			capsule(parent, x0, y0, x1, y1, (w + g) / W, if pass == 1 then ink else fill, z + pass - 1, H / W)
		end
		cap(228, 462, 238, 480, 8.4) -- fist
		cap(208, 468, 140, 600, 8.8) -- forearm
		cap(138, 600, 134, 694, 8.6) -- elbow
		cap(134, 696, 296, 698, 8.6)
		cap(272, 652, 280, 654, 17.6) -- biceps
	end
	local function line(a: number, b: number, c: number, d: number, w: number, color: Color3)
		local x0, y0 = P(a, b)
		local x1, y1 = P(c, d)
		capsule(parent, x0, y0, x1, y1, w / W, color, z + 3, H / W)
	end
	line(200, 542, 192, 622, 2.1, ink) -- crease
	line(182, 474, 112, 604, 1.7, hex("F2D684")) -- light along the forearm
	line(112, 604, 110, 680, 1.7, hex("F2D684"))
end

-- Icons for the menu buttons and windows. All fill a square parent.
local LINE = hex("17131C")
-- draws every shape twice: a dark, slightly larger copy, then the colour
local function outlined(parent: any, z: number, grow: number, draw: any)
	draw(z, grow, true)
	draw(z + 1, 0, false)
end
function Icons.coin(parent: any, z: number)
	piece(parent, 0.5, 0.5, 0.96, 0.96, 0, LINE, 0.5, z)
	piece(parent, 0.5, 0.5, 0.82, 0.82, 0, hex("E8951C"), 0.5, z + 1)
	piece(parent, 0.5, 0.47, 0.8, 0.78, 0, hex("FFD23A"), 0.5, z + 2)
	piece(parent, 0.5, 0.47, 0.58, 0.56, 0, hex("F2B02A"), 0.5, z + 3)
	capsule(parent, 0.5, 0.3, 0.5, 0.64, 0.1, hex("FFF0A0"), z + 4)
	piece(parent, 0.33, 0.25, 0.2, 0.09, -38, Color3.new(1, 1, 1), 0.5, z + 5, 0.25)
end
function Icons.paw(parent: any, z: number)
	outlined(parent, z, 0.1, function(layer: number, g: number, dark: boolean)
		local col = if dark then LINE else hex("FFF4E4")
		for _, q in { { 0.17, 0.42, 0.2, 0.27, -24 }, { 0.38, 0.22, 0.21, 0.29, -8 }, { 0.62, 0.22, 0.21, 0.29, 8 }, { 0.83, 0.42, 0.2, 0.27, 24 } } do
			piece(parent, q[1], q[2], q[3] + g, q[4] + g, q[5], col, 0.5, layer)
		end
		piece(parent, 0.5, 0.65, 0.42 + g, 0.36 + g, 0, col, 0.5, layer)
		piece(parent, 0.35, 0.76, 0.26 + g, 0.24 + g, 0, col, 0.5, layer)
		piece(parent, 0.65, 0.76, 0.26 + g, 0.24 + g, 0, col, 0.5, layer)
	end)
end
function Icons.basket(parent: any, z: number)
	outlined(parent, z, 0.09, function(layer: number, g: number, dark: boolean)
		capsule(parent, 0.27, 0.42, 0.42, 0.14, 0.08 + g, if dark then LINE else hex("E8EEF6"), layer)
		capsule(parent, 0.73, 0.42, 0.58, 0.14, 0.08 + g, if dark then LINE else hex("E8EEF6"), layer)
		piece(parent, 0.5, 0.68, 0.72 + g, 0.4 + g, 0, if dark then LINE else hex("F0503C"), 0.22, layer)
		piece(parent, 0.5, 0.47, 0.9 + g, 0.15 + g, 0, if dark then LINE else hex("FF7A5C"), 0.5, layer)
	end)
	for i = -1, 1 do
		piece(parent, 0.5 + i * 0.2, 0.72, 0.07, 0.22, 0, hex("B42C24"), 0.5, z + 3)
	end
end
-- A flag on a green hill: the worlds.
function Icons.flag(parent: any, z: number)
	outlined(parent, z, 0.09, function(layer: number, g: number, dark: boolean)
		piece(parent, 0.5, 0.84, 0.74 + g, 0.22 + g, 0, if dark then LINE else hex("5CD02C"), 0.5, layer)
		capsule(parent, 0.34, 0.14, 0.34, 0.78, 0.08 + g, if dark then LINE else hex("F4F0E4"), layer)
		piece(parent, 0.59, 0.28, 0.42 + g, 0.3 + g, 0, if dark then LINE else hex("3FA0F0"), 0.16, layer)
	end)
	piece(parent, 0.59, 0.22, 0.34, 0.07, 0, hex("9AD4FF"), 0.5, z + 3)
end
-- White wing with three feathers.
function Icons.wing(parent: any, z: number)
	outlined(parent, z, 0.1, function(layer: number, g: number, dark: boolean)
		for i, q in { { 0.16, 0.3, 0.9, 0.2, 0.24 }, { 0.18, 0.5, 0.82, 0.46, 0.22 }, { 0.24, 0.68, 0.66, 0.7, 0.2 } } do
			capsule(parent, q[1] + 0.08, q[2], q[3] - 0.08, q[4], q[5] + g, if dark then LINE elseif i == 1 then hex("FFFFFF") elseif i == 2 then hex("D8ECFF") else hex("A8D0F8"), layer)
		end
	end)
	capsule(parent, 0.28, 0.27, 0.74, 0.18, 0.05, hex("CFE6FF"), z + 3)
end
-- Rainbow ring with a rocket's tail.
function Icons.ring(parent: any, z: number)
	piece(parent, 0.5, 0.5, 0.98, 0.98, 0, LINE, 0.5, z)
	for i, c in { "FF4E6A", "FF9A3C", "FFE45C", "5CD84A", "4CA8FF" } do
		piece(parent, 0.5, 0.5, 0.96 - i * 0.085, 0.96 - i * 0.085, 0, hex(c), 0.5, z + i)
	end
	piece(parent, 0.5, 0.5, 0.46, 0.46, 0, LINE, 0.5, z + 6)
	piece(parent, 0.5, 0.5, 0.36, 0.36, 0, hex("BFE8FF"), 0.5, z + 7)
end
-- The power meter in small.
function Icons.meter(parent: any, z: number)
	piece(parent, 0.45, 0.5, 0.5, 0.98, 0, LINE, 0.26, z)
	local cols = { "6CE05A", "A8DC3C", "F0CC3C", "F0943C", "E85A3C" }
	for i, c in cols do
		piece(parent, 0.45, 0.1 + i * 0.133, 0.36, 0.13, 0, hex(c), 0.1, z + 1)
	end
	piece(parent, 0.5, 0.33, 0.86, 0.17, 0, LINE, 0.5, z + 2)
	piece(parent, 0.5, 0.33, 0.76, 0.09, 0, hex("F4F6F8"), 0.5, z + 3)
end
-- Backpack.
function Icons.bag(parent: any, z: number)
	outlined(parent, z, 0.09, function(layer: number, g: number, dark: boolean)
		piece(parent, 0.5, 0.17, 0.3 + g, 0.22 + g, 0, if dark then LINE else hex("B4541C"), 0.4, layer)
		piece(parent, 0.5, 0.56, 0.72 + g, 0.74 + g, 0, if dark then LINE else hex("F0843C"), 0.24, layer)
		piece(parent, 0.5, 0.7, 0.5 + g * 0.6, 0.32 + g * 0.6, 0, if dark then LINE else hex("FFB45C"), 0.2, layer + 2)
	end)
	piece(parent, 0.5, 0.36, 0.72, 0.07, 0, LINE, 0, z + 2)
	piece(parent, 0.5, 0.4, 0.14, 0.14, 0, hex("FFE45C"), 0.3, z + 4)
end
-- Horseshoe magnet.
function Icons.magnet(parent: any, z: number)
	outlined(parent, z, 0.1, function(layer: number, g: number, dark: boolean)
		local red = if dark then LINE else hex("F0404C")
		piece(parent, 0.5, 0.36, 0.76 + g, 0.62 + g, 0, red, 0.5, layer)
		for q = -1, 1, 2 do
			piece(parent, 0.5 + q * 0.26, 0.56, 0.24 + g, 0.4 + g, 0, red, 0.06, layer)
			piece(parent, 0.5 + q * 0.26, 0.82, 0.24 + g, 0.18 + g, 0, if dark then LINE else hex("F0F4F8"), 0.1, layer)
		end
	end)
	piece(parent, 0.5, 0.42, 0.34, 0.32, 0, LINE, 0.5, z + 2)
	piece(parent, 0.5, 0.66, 0.2, 0.6, 0, LINE, 0, z + 2)
	piece(parent, 0.33, 0.2, 0.2, 0.07, -34, hex("FFB4B8"), 0.5, z + 3)
end
-- Running shoe.
function Icons.shoe(parent: any, z: number)
	outlined(parent, z, 0.1, function(layer: number, g: number, dark: boolean)
		local blue = if dark then LINE else hex("3C9CF4")
		piece(parent, 0.3, 0.42, 0.38 + g, 0.44 + g, 0, blue, 0.16, layer)
		piece(parent, 0.56, 0.58, 0.72 + g, 0.28 + g, 8, blue, 0.4, layer)
		piece(parent, 0.52, 0.77, 0.86 + g, 0.15 + g, 0, if dark then LINE else hex("FFFFFF"), 0.5, layer)
	end)
	piece(parent, 0.3, 0.25, 0.36, 0.09, 0, hex("BFE2FF"), 0.4, z + 2)
	for i = 0, 2 do
		piece(parent, 0.46 + i * 0.12, 0.46 + i * 0.03, 0.05, 0.2, 28, hex("FFFFFF"), 0.5, z + 3)
	end
end
-- Barbell.
function Icons.dumbbell(parent: any, z: number)
	local bar = Instance.new("Frame")
	bar.BackgroundTransparency = 1
	bar.AnchorPoint = Vector2.new(0.5, 0.5)
	bar.Position = UDim2.fromScale(0.5, 0.5)
	bar.Size = UDim2.fromScale(1, 1)
	bar.Rotation = -28
	bar.ZIndex = z
	bar.Parent = parent
	outlined(bar, 1, 0.09, function(layer: number, g: number, dark: boolean)
		piece(bar, 0.5, 0.5, 0.6 + g, 0.1 + g, 0, if dark then LINE else hex("DCE4EE"), 0.4, layer)
		for q = -1, 1, 2 do
			piece(bar, 0.5 + q * 0.27, 0.5, 0.15 + g, 0.62 + g, 0, if dark then LINE else hex("F0504C"), 0.3, layer)
			piece(bar, 0.5 + q * 0.41, 0.5, 0.12 + g, 0.4 + g, 0, if dark then LINE else hex("FFB43C"), 0.3, layer)
		end
	end)
end
function Icons.lock(parent: any, z: number)
	piece(parent, 0.5, 0.34, 0.62, 0.62, 0, LINE, 0.5, z)
	piece(parent, 0.5, 0.34, 0.48, 0.48, 0, hex("DCE4EE"), 0.5, z + 1)
	piece(parent, 0.5, 0.36, 0.26, 0.28, 0, LINE, 0.5, z + 2)
	piece(parent, 0.5, 0.68, 0.86, 0.62, 0, LINE, 0.2, z + 3)
	piece(parent, 0.5, 0.68, 0.72, 0.48, 0, hex("FFC93A"), 0.16, z + 4)
	piece(parent, 0.5, 0.65, 0.16, 0.16, 0, LINE, 0.5, z + 5)
	piece(parent, 0.5, 0.76, 0.08, 0.16, 0, LINE, 0.4, z + 5)
end
-- Scroll with three lines ticked off.
function Icons.scroll(parent: any, z: number)
	outlined(parent, z, 0.09, function(layer: number, g: number, dark: boolean)
		piece(parent, 0.5, 0.52, 0.66 + g, 0.76 + g, 0, if dark then LINE else hex("FFF0C8"), 0.06, layer)
		for _, y in { 0.14, 0.88 } do
			piece(parent, 0.5, y, 0.86 + g, 0.15 + g, 0, if dark then LINE else hex("E8B46C"), 0.5, layer + 1)
		end
	end)
	for i, c in { "5CCB3C", "5CCB3C", "C8A478" } do
		piece(parent, 0.31, 0.18 + i * 0.17, 0.1, 0.1, 0, hex(c), 0.5, z + 3)
		piece(parent, 0.57, 0.18 + i * 0.17, 0.32, 0.06, 0, hex("A07850"), 0.5, z + 3)
	end
end
-- Gold cup.
function Icons.cup(parent: any, z: number)
	outlined(parent, z, 0.09, function(layer: number, g: number, dark: boolean)
		local gold = if dark then LINE else hex("FFC93A")
		piece(parent, 0.5, 0.3, 0.9 + g, 0.3 + g, 0, if dark then LINE else hex("E89A1C"), 0.5, layer)
		piece(parent, 0.5, 0.3, 0.6 + g, 0.44 + g, 0, gold, 0.12, layer + 1)
		piece(parent, 0.5, 0.46, 0.6 + g, 0.34 + g, 0, gold, 0.5, layer + 1)
		piece(parent, 0.5, 0.7, 0.14 + g, 0.24 + g, 0, gold, 0, layer)
		piece(parent, 0.5, 0.88, 0.5 + g, 0.14 + g, 0, if dark then LINE else hex("B8642C"), 0.2, layer + 1)
	end)
	piece(parent, 0.33, 0.3, 0.08, 0.3, 0, hex("FFF4B8"), 0.5, z + 4)
end
function Icons.tick(parent: any, z: number)
	outlined(parent, z, 0.13, function(layer: number, g: number, dark: boolean)
		local col = if dark then LINE else hex("8CF05A")
		capsule(parent, 0.18, 0.54, 0.42, 0.78, 0.2 + g, col, layer)
		capsule(parent, 0.42, 0.78, 0.84, 0.26, 0.2 + g, col, layer)
	end)
end

return Icons
