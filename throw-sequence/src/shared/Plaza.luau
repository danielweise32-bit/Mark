-- The lobby behind the platform. It is only on screen for the half second in which the
-- camera whips round during the throw, so it is built as big, simple, bright shapes.
local Kit = require(script.Parent.Kit)
local Stage = require(script.Parent.Stage)
local hex = Color3.fromHex
local V = Vector3.new
local NEON = Enum.Material.Neon
local side, top = Kit.side, Kit.top

return function(parent: any, yield: any)
	local f = Kit.folder("Plaza", parent)
	local S = Stage.new(f, CFrame.new(), 1)
	-- lawn, and the glowing white line between it and the platform
	S:box(-170, -4, 12.4, 170, 0, 190, top(hex("3CE22C")))
	for i = 0, 28 do
		for k = 0, 14 do
			if (i + k) % 2 == 0 then
				S:box(-170 + i * 12, 0, 12.4 + k * 12, -158 + i * 12, 0.04, 24.4 + k * 12, top(hex("50EE3C")))
			end
		end
	end
	S:box(-60, -4, 11.9, 34, 0.1, 12.3, hex("FFFFF4"), NEON)
	for i = 1, 3 do
		S:box(-60, 0.05 + i * 0.02, 11.9 - i * 0.28, 34, 0.06 + i * 0.02, 12.3 + i * 0.28, hex("FFFFF0"), NEON, 0.62)
	end
	-- far terrace with a grassy top
	S:box(-170, 0, 95, 170, 12.5, 104, side(hex("8E4A2C")))
	for i = 0, 28 do
		S:box(-170 + i * 12, 12.5 - (i * 7 % 3) * 1.8, 94, -158 + i * 12, 18, 104, side(if i % 2 == 0 then hex("5CE02A") else hex("35C414")))
	end
	yield()

	-- magenta hall on a dark base
	S = Stage.new(f, CFrame.new(30, 0, 32), 0.41)
	local m = V(0, 0, 0)
	local pink, navy = side(hex("F03CC8")), side(hex("2C1E5A"))
	S:ring(m, 10, 24, 0, 31, 24, 2, navy)
	S:ring(m, 10, 31, 24, 27, 58, 2, function(i) return if i % 2 == 0 then pink else side(hex("E02EB4")) end)
	S:ring(m, 10, 31.6, 22.6, 31.6, 26, 1.4, function(i) return hex("FF5CDC") end)
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2
		local d = V(math.sin(a), 0, math.cos(a))
		S:limb(m + d * 30 + V(0, 33 + (i % 2) * 4, 0), m + V(math.sin(a + 0.63), 0, math.cos(a + 0.63)) * 30 + V(0, 33 + ((i + 1) % 2) * 4, 0), 4, side(hex("F2B62C")))
		if i % 2 == 1 then
			local p = m + d * 29.6 + V(0, 14, 0)
			S:block(CFrame.lookAt(p, p + d) * CFrame.Angles(-0.28, 0, 0), V(9, 19, 1), side(hex("9A86B4")))
			for k = 0, 11 do
				S:block(CFrame.lookAt(p, p + d) * CFrame.Angles(-0.28, 0, 0) * CFrame.new(-3 + (k % 3) * 3, -7.4 + math.floor(k / 3) * 5, -0.7), V(1.6, 1.6, 0.6), side(hex("C4B4D6")))
			end
		end
	end
	-- drips of the pink roof over the dark base
	for i = 0, 19 do
		local a, b = i / 20 * math.pi * 2, (i + 1) / 20 * math.pi * 2
		local p, q = m + V(math.sin(a) * 32, 26, math.cos(a) * 32), m + V(math.sin(b) * 32, 26, math.cos(b) * 32)
		S:tri(p, q, (p + q) / 2 * V(0.95, 1, 0.95) - V(0, 5 + (i * 7 % 3) * 2.4, 0), 0.8, side(hex("FF66DE")))
	end
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		S:tri(m + V(math.sin(a) * 27, 56, math.cos(a) * 27), m + V(math.sin(a + 0.8) * 27, 56, math.cos(a + 0.8) * 27), m + V(math.sin(a + 0.4) * 30, 76, math.cos(a + 0.4) * 30), 3, pink)
	end

	-- purple gate
	S = Stage.new(f, CFrame.new(19.4 - 33 * 0.46, 0, 33 - 80 * 0.46), 0.46)
	local g = V(33, 0, 80)
	for q = -1, 1, 2 do
		S:post(g + V(q * 4.4, 0, 0), 14, 3.6, side(hex("6C48A8")))
		S:post(g + V(q * 4.4, 0, 0), 2.6, 4.6, side(hex("E84CC4")))
		S:post(g + V(q * 4.4, 13, 0), 1.6, 4.4, side(hex("4C2E88")))
	end
	S:box(26.6, 14, 81.6, 39.4, 18, 78.4, side(hex("6C48A8")))
	S:box(29.4, 0.4, 80.6, 36.6, 13.4, 80, hex("FFB8F4"), NEON)
	for q = -2, 2 do
		S:tri(g + V(q * 2.4 - 1.2, 18, 0), g + V(q * 2.4 + 1.2, 18, 0), g + V(q * 2.4, 20.6, 0), 1, side(hex("F2B62C")))
	end
	S:post(V(45, 0, 70), 0.6, 8, side(hex("C89A3C")))

	-- crystals, tables
	S = Stage.new(f, CFrame.new(10, 0, -14), 0.9)
	S:cone(V(12, 0, 84), 5, 13, 6, function(i) return side(if i % 2 == 0 then hex("F0288C") else hex("C41C74")) end)
	S:cone(V(20, 0, 90), 7, 17, 6, function(i) return side(if i % 2 == 0 then hex("F0288C") else hex("C41C74")) end)
	S:box(20, 6.4, 74, 8, 8.6, 66, side(hex("F2C22C")))
	S:post(V(14, 0, 70), 6.4, 5, side(hex("4CA8E8")))
	yield()

	-- lime tower with a gold band, teal spire, blue block tower
	S = Stage.new(f, CFrame.new(5.6, 0, 60), 0.8)
	local l = V(0, 0, 0)
	S:ring(l, 12, 13, 0, 11, 26, 1.6, function(i) return side(if i % 2 == 0 then hex("A8F020") else hex("8CDC14")) end)
	S:ring(l, 12, 13.4, 24, 13.4, 28.6, 1.6, side(hex("E8B02A")))
	S:ring(l, 12, 11, 28, 15, 52, 1.6, function(i) return side(if i % 2 == 0 then hex("B8F42C") else hex("98E41C")) end)
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2
		S:tri(l + V(math.sin(a) * 15, 50, math.cos(a) * 15), l + V(math.sin(a + 1) * 15, 50, math.cos(a + 1) * 15), l + V(math.sin(a + 0.5) * 17, 64, math.cos(a + 0.5) * 17), 2, side(hex("A8F020")))
	end
	S = Stage.new(f, CFrame.new(8.4, 0, 4.2), 0.55)
	S:cone(V(-28, 0, 136), 9, 72, 6, function(i) return side(if i % 2 == 0 then hex("2CE8A0") else hex("1CCC88")) end)
	S:post(V(-28, 34, 136), 4, 13, side(hex("F2C22C")))
	S = Stage.new(f, CFrame.new(13.7, 0, -33), 0.75)
	S:box(10, 0, 140, 44, 62, 149, side(hex("58B8F0")))
	for i = 0, 5 do
		for k = 0, 9 do
			S:box(12 + i * 5.4, 4 + k * 6, 139.4, 15 + i * 5.4, 7 + k * 6, 140, side(hex("7CCCF8")))
		end
	end
	-- red and yellow draped tents on the right
	S = Stage.new(f, CFrame.new(), 0.34)
	for i, q in { { -68, 118, "F2C81E", "E0AE12" }, { -104, 124, "E8283C", "C81C30" }, { -108, 88, "F6D22A", "E4B418" } } do
		local b = V(q[1], 0, q[2])
		local c1, c2 = side(hex(q[3])), side(hex(q[4]))
		S:ring(b, 10, 17, 0, 14, 24, 1.6, function(k) return if k % 2 == 0 then c1 else c2 end)
		S:cone(b + V(0, 23, 0), 21, 30, 10, function(k) return if k % 2 == 0 then c1 else c2 end)
		S:ring(b, 10, 18.6, 20, 18.6, 24, 1.6, side(hex("4C78E8")))
	end
	yield()

	-- blue dragons behind the fence
	S = Stage.new(f, CFrame.new(), 1)
	for i, q in { { -3.4, 44, 0.46 }, { -8.8, 45, 0.62 }, { -14.6, 43, 0.44 } } do
		local b = V(q[1], 0, q[2])
		local k = q[3]
		local blue, blue2, sky = side(hex("2450D8")), side(hex("1C3CB4")), side(hex("7CC8F4"))
		S:at(b, 7 * k, 7 * k, 10 * k, blue)
		S:limb(b + V(0, 6 * k, -3 * k), b + V(1 * k, 12 * k, -7 * k), 3.6 * k, blue)
		S:at(b + V(1 * k, 11 * k, -9 * k), 5 * k, 4 * k, 6 * k, blue2)
		S:at(b + V(1 * k, 11.6 * k, -12.2 * k), 3 * k, 1 * k, 0.5 * k, side(hex("F6E04A")))
		for s = -1, 1, 2 do
			S:tri(b + V(s * 3 * k, 6 * k, 0), b + V(s * 13 * k, 15 * k, 2 * k), b + V(s * 11 * k, 5 * k, 3 * k), 0.7, sky)
			S:tri(b + V(s * 3 * k, 6 * k, 0), b + V(s * 8 * k, 14 * k, 1 * k), b + V(s * 13 * k, 15 * k, 2 * k), 0.7, blue)
			S:at(b + V(s * 3 * k, 0, -4 * k), 2.4 * k, 4 * k, 3 * k, blue2)
		end
	end
	-- fence
	for x = -70, 15, 4 do
		S:at(V(x, 0, 39), 0.8, 3.2, 0.8, side(hex("8C98AC")))
		S:box(x, 2.1, 39.25, x + 4, 2.7, 38.75, side(hex("B4BECC")))
		S:box(x, 0.9, 39.25, x + 4, 1.5, 38.75, side(hex("A4AEBE")))
	end
	-- white arch with a rainbow ribbon
	S = Stage.new(f, CFrame.new(-14.7 + 36 * 0.43, 0, 26.8 - 52 * 0.43), 0.43)
	for q = -1, 1, 2 do
		S:at(V(-36 + q * 5.4, 0, 52), 2, 12, 2, side(hex("E4F4F8")))
		S:at(V(-36 + q * 5.4, 0, 52), 3, 1.4, 3, side(hex("F4FCFF")))
	end
	S:box(-43, 12, 53, -29, 13.4, 51, side(hex("5CE4E8")))
	for i, c in { "FF7ACC", "FFE45C", "7CF48C", "6CD0FF" } do
		S:box(-42 + i * 0.4, 13.4 + i * 0.8, 52.6, -30 + i * 0.5, 14.2 + i * 0.8, 51.6, hex(c), NEON)
	end
	S:at(V(-36, 0, 54), 3.4, 9, 1.8, side(hex("20304A")))

	-- stall by the wall with its sign
	S = Stage.new(f, CFrame.new(38 - 36 * 0.68, 0, 17.5 - 46 * 0.68), 0.68)
	S:box(30, 0, 40, 42, 7, 52, side(hex("B4682C")))
	S:box(29, 3, 39, 30, 4, 53, side(hex("E0A04C")))
	for i = 0, 3 do
		S:block(CFrame.new(35 - i * 0.2, 13 + i * 0.05, 38 + i * 4) * CFrame.Angles(0.2, 0, 0.18), V(16, 0.8, 4), side(if i % 2 == 0 then hex("E0243C") else hex("F4F0F0")))
	end
	for _, q in { { 29.6, 39 }, { 29.6, 53 }, { 42, 39 } } do
		S:at(V(q[1], 0, q[2]), 1, 13, 1, side(hex("8A4A22")))
	end
	local board = S:block(CFrame.new(30, 15.6, 44) * CFrame.Angles(0, math.rad(78), 0), V(8.6, 4, 0.1), Color3.new(1, 1, 1), nil, 1)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Sell"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(330, 150)
	gui.LightInfluence = 0
	gui.Adornee = board
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.Text = "SELL"
	t.TextSize = 100
	t.TextColor3 = hex("E8486A")
	local st = Instance.new("UIStroke")
	st.Thickness = 7
	st.Color = hex("1A0A12")
	st.Parent = t
	t.Parent = gui
	gui.Parent = board
	return f
end
