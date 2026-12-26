--!nocheck
local roblox = require("@lune/roblox")
local K = require("./kit")
local World = require("./loadshared")("World")
local Instance, CFrame, Vector3 = roblox.Instance, roblox.CFrame, roblox.Vector3
local b, plus, rnd, pick = K.b, K.plus, K.rnd, K.pick
local HW = World.HALF_WIDTH
local M = {}

local PAL = {
	Meadow = { a = "5FCB3C", b = "50B832", lip = "6FDB47", wall = "8A5B3C", wall2 = "77492E", stone = "9FB8CC", stone2 = "85A0B8", hill = { "57BF38", "66CF43", "78DE50" }, dirt = "8A5B3C" },
	Reef = { a = "2A6FD0", b = "2462BE", lip = "F2DC9A", wall = "3E86C8", wall2 = "3374B4", stone = "7FE3E8", stone2 = "5CC7DA", hill = { "E9CE86", "F2DC9A", "F9E9B4" }, dirt = "D9B974" },
	Frostfall = { a = "E3F2FC", b = "CFE6F7", lip = "F7FCFF", wall = "8FB4D6", wall2 = "7BA2C8", stone = "BFEFFF", stone2 = "92DBF7", hill = { "D6EAF8", "E6F3FC", "F7FCFF" }, dirt = "9DBEDB" },
	Volcano = { a = "4A3F48", b = "3F353E", lip = "5B4C55", wall = "3B3139", wall2 = "31282F", stone = "8C3B2B", stone2 = "6E2C22", hill = { "463A43", "53454F", "62525C" }, dirt = "332A31" },
	Celestial = { a = "8FE3B0", b = "7DD6A2", lip = "A8F0C2", wall = "F3E7D3", wall2 = "E2CFB4", stone = "FFF6E2", stone2 = "FFCF5E", hill = { "86DCA8", "9AEABA", "B4F7CE" }, dirt = "E8D4B8" },
}

-- Greedy-merge a boolean cell grid into rectangles.
local function rects(cells, i0, i1, j0, j1)
	local out, used = {}, {}
	for i = i0, i1 do
		for j = j0, j1 do
			local k = i * 10000 + j
			if cells[k] and not used[k] then
				local w, h = 1, 1
				while cells[(i + w) * 10000 + j] and not used[(i + w) * 10000 + j] do w += 1 end
				local ok = true
				while ok do
					for a = 0, w - 1 do local q = (i + a) * 10000 + j + h; if not cells[q] or used[q] then ok = false; break end end
					if ok then h += 1 end
				end
				for a = 0, w - 1 do for c = 0, h - 1 do used[(i + a) * 10000 + j + c] = true end end
				table.insert(out, { i, j, w, h })
			end
		end
	end
	return out
end

-- Terraced hills built from exactly the same cell heights the creatures walk on.
local function terraces(parent, biome, P, inside)
	local C, S = World.CELL, World.STEP
	local i0, i1 = -HW // C, HW // C - 1
	local j0, j1 = biome.z1 // C, biome.z0 // C - 1
	local maxL, lv = 0, {}
	for i = i0, i1 do
		for j = j0, j1 do
			local x, z = (i + 0.5) * C, (j + 0.5) * C
			local l = World.level(biome, x, z)
			if inside and not inside(x, z) then l = 0 end
			lv[i * 10000 + j] = l
			maxL = math.max(maxL, l)
		end
	end
	for L = 1, maxL do
		local cells = {}
		for k, l in lv do if l >= L then cells[k] = true end end
		local col = P.hill[(L - 1) % #P.hill + 1]
		for _, r in rects(cells, i0, i1, j0, j1) do
			local w, d = r[3] * C, r[4] * C
			local x, z = r[1] * C + w / 2, r[2] * C + d / 2
			b(parent, x, biome.floorY + (L - 0.5) * S, z, w, S, d, col, { q = true, st = 5 })
		end
	end
end

local function checker(parent, z0, z1, y, P, skip)
	local T = 15
	for ix = 0, HW * 2 // T - 1 do
		for iz = 0, (z0 - z1) // T do
			if (ix + iz) % 2 == 0 then
				local d = math.min(T, (z0 - iz * T) - z1)
				local x, z = -HW + (ix + 0.5) * T, z0 - iz * T - d / 2
				if d > 2 and not (skip and skip(x, z)) then b(parent, x, y + 0.02, z, T, 0.2, d, P.b, { st = 5, sh = false }) end
			end
		end
	end
end

-- Corridor walls: two setback tiers, strata band, stepped lip with hand-cut drips.
local function walls(parent, biome, P, opt)
	opt = opt or {}
	local z0, z1 = opt.z0 or biome.z0, biome.z1
	local len, zm = z0 - z1, (z0 + z1) / 2
	local base = opt.base or -40
	local top = World.WALL_TOP
	for _, s in { -1, 1 } do
		b(parent, s * (HW + 30), (base + top) / 2, zm, 60, top - base, len, P.wall, { m = opt.mat or "Brick", q = true })
		b(parent, s * (HW + 29.6), top * 0.34, zm, 60, 3, len, P.wall2, { m = opt.mat or "Brick" }); b(parent, s * (HW + 29.4), top * 0.7, zm, 60, 2, len, P.wall2, { m = opt.mat or "Brick" })
		b(parent, s * (HW + 28), top + 2, zm, 64, 4, len, P.lip, { st = 5, q = true, faces = { "Top", s > 0 and "Left" or "Right" } })
		b(parent, s * (HW + 60), top + 11, zm, 44, 18, len, P.wall, { m = opt.mat or "Brick" }); b(parent, s * (HW + 58), top + 21.5, zm, 48, 4, len, P.lip, { st = 5 })
		-- drips, clustered in threes with uneven lengths
		local z = z0 - 4
		while z > z1 + 6 do
			local w = pick({ 5, 6, 8 })
			local h = pick({ 3, 5, 8, 6 })
			b(parent, s * (HW - 3), top - h / 2 + 0.4, z - w / 2, 3, h, w, P.lip, { sh = false }); if h > 5 then b(parent, s * (HW - 3), top - h - 1, z - w / 2, 2.6, 2.4, w * 0.5, P.hill[1], { sh = false }) end
			z -= w + pick({ 0, 0, 5, 9 })
		end
		-- upper tier drips
		z = z0 - 10
		while z > z1 + 10 do local h = pick({ 3, 5 }); b(parent, s * (HW + 35), top + 20 - h / 2, z, 2.4, h, 8, P.lip, { sh = false }); z -= pick({ 13, 20, 27 }) end
		-- buttresses give the wall depth
		z = z0 - 34
		while z > z1 + 30 do
			local clear = true
			for _, c in biome.caves do if c.side == s and math.abs(c.z - z) < 17 then clear = false end end
			if clear then b(parent, s * (HW - 2), 20, z, 5, 40, 13, P.wall2, { m = opt.mat or "Brick", q = true }); b(parent, s * (HW - 2.5), 41, z, 7, 2.4, 15, P.lip); b(parent, s * (HW - 4.4), 6, z, 5, 12, 9, P.wall, { m = opt.mat or "Brick" }) end
			z -= pick({ 48, 62, 75 })
		end
	end
	for _, c in biome.caves do K.cave(parent, c.side, c.z, HW, opt.caveY or biome.floorY, P.stone, P.stone2) end
end

local function rim(parent, biome, fn, step)
	for _, s in { -1, 1 } do
		local z = biome.z0 - 14
		while z > biome.z1 + 10 do
			fn(s * (HW + rnd(12, 26)), World.WALL_TOP + 4, z, s)
			if rnd() < 0.75 then fn(s * (HW + rnd(48, 72)), World.WALL_TOP + 23.5, z - rnd(4, 12), s, true) end
			z -= step + rnd(0, step * 0.5)
		end
	end
end

local function meadow(root)
	local B, P = World.ById.Meadow, PAL.Meadow
	local m = K.model("SunnyMeadow", root)
	b(m, 0, -20, -170, HW * 2, 40, 340, P.a, { q = true, st = 5 })
	checker(m, 0, -340, 0, P); terraces(m, B, P)
	walls(m, B, P, { z0 = -14 })
	rim(m, B, function(x, y, z, s, far) if rnd() < 0.62 then K.tree(m, x, y, z, rnd(1.1, 1.5), pick({ "green", "green", "lime", "blossom" }), rnd() < 0.3 and "E5353F" or nil) elseif not far then K.bush(m, x, y, z, 1.6, "green", rnd() < 0.5 and "FF6B9B") end end, 24)
	-- orchard trees in the lane double as cover for creatures
	for _, q in B.blockers do K.tree(m, q.x, World.groundY(q.x, q.z), q.z, 1.55, "green", "E5353F") end
	for _, t in { { -68, -42, "lime" }, { 72, -60, "blossom" }, { -76, -200, "blossom" }, { 74, -262, "lime" }, { 58, -36, "green" }, { -72, -330, "green" } } do K.tree(m, t[1], World.groundY(t[1], t[2]), t[2], 1.3, t[3], t[3] == "green" and "E5353F" or nil) end
	-- waterfall into a stone-ringed pool with a stream
	local wz = -150
	K.fall(m, -HW + 6, 58, 1, wz, 20, "x", { "6FD0FF", "BDEBFF", "FFFFFF" })
	plus(m, -HW + 22, 0.35, wz, 36, 0.5, 34, "4CB8F5", { t = 0.1, sh = false }); plus(m, -HW + 22, 0.62, wz, 26, 0.1, 24, "8FDcff", { t = 0.35, sh = false })
	for i = 0, 8 do local a = math.rad(-100 + i * 25); K.rock(m, -HW + 22 + math.cos(a) * 19, -0.6, wz + math.sin(a) * 18, 0.7 + (i % 3) * 0.22) end
	b(m, -HW + 7, 60.6, wz, 14, 1, 20, "6FD0FF", { sh = false })
	for i = 0, 4 do b(m, -HW + 12 + (i % 2) * 3, 1.2, wz - 8 + i * 4, 3, 1.4, 2.6, "FFFFFF", { sh = false, tag = "Bob", attrs = { Amp = 0.5, Speed = 3 + i * 0.4 } }) end
	-- windmill landmark on the right terrace
	local wx, wmz = 72, -214
	local wy = World.groundY(wx, wmz)
	local W = K.model("Windmill", m)
	for i = 0, 4 do plus(W, wx, wy + 3 + i * 6, wmz, 16 - i * 1.7, 6, 16 - i * 1.7, i % 2 == 0 and "F8EBD2" or "EBD8B5", { q = true }) end
	plus(W, wx, wy + 1, wmz, 18.5, 2, 18.5, "9AA3B2"); plus(W, wx, wy + 34, wmz, 12, 3, 12, "D8433B"); plus(W, wx, wy + 36.6, wmz, 9, 2.6, 9, "E8574A"); b(W, wx, wy + 39, wmz, 5, 2.4, 5, "D8433B"); b(W, wx - 7.6, wy + 4, wmz, 1.6, 7, 4.6, "7A4A2A"); b(W, wx - 7.7, wy + 8, wmz, 1.8, 1, 5.8, "5C361E"); b(W, wx - 6.4, wy + 18, wmz, 1.4, 4, 3.6, "78C7F2"); b(W, wx - 6.6, wy + 18, wmz, 1.4, 0.5, 4.2, "7A4A2A")
	local sails = K.model("Sails", W)
	local hub = b(sails, wx - 9.6, wy + 29, wmz, 3.4, 2.8, 2.8, "5C361E")
	for i = 0, 3 do
		local a = math.rad(i * 90)
		local cy, cz = math.cos(a), math.sin(a)
		b(sails, wx - 10.4, wy + 29 + cy * 9, wmz + cz * 9, 0.8, 17, 1.1, "7A4A2A", { r = { i * 90, 0, 0 } })
		for k = 0, 3 do local d = 5 + k * 3.4; b(sails, wx - 10.7, wy + 29 + cy * d - cz * 2, wmz + cz * d + cy * 2, 0.5, 2.9, 3.4, k % 2 == 0 and "FFF7E6" or "F2C14E", { r = { i * 90, 0, 0 }, sh = false }) end
	end
	sails.PrimaryPart = hub; sails:AddTag("Spin"); sails:SetAttribute("Axis", Vector3.new(1, 0, 0)); sails:SetAttribute("Speed", 0.7)
	-- fenced hay paddock
	K.fence(m, -14, -60, 34, -60, 0); K.fence(m, 34, -60, 34, -84, 0); K.fence(m, -14, -60, -14, -76, 0)
	for _, h in { { 22, -70, 0 }, { 28, -74, 30 }, { 24.6, -72, 12, 4.2 } } do b(m, h[1], (h[4] or 0) + 2.1, h[2], 6, 4.2, 4.4, "EFC65A", { r = { 0, h[3], 0 }, q = true }); b(m, h[1], (h[4] or 0) + 2.1, h[2], 1, 4.35, 4.55, "C9922E", { r = { 0, h[3], 0 } }) end
	-- flowers grow in drifts, not dots
	for _, d in { { -30, -40, "FF6FA3" }, { 52, -86, "FFFFFF" }, { -44, -150, "FFD23F" }, { 12, -140, "8E7BFF" }, { 44, -232, "FF6FA3" }, { -26, -238, "FFFFFF" }, { -40, -312, "8E7BFF" }, { 56, -330, "FFD23F" }, { -58, -66, "8E7BFF" }, { 4, -100, "FF6FA3" } } do
		for i = 0, 5 do local x, z = d[1] + rnd(-7, 7), d[2] + rnd(-6, 6); K.flower(m, x, World.groundY(x, z), z, rnd(0.9, 1.4), d[3], d[3] == "FFD23F" and "F28C28" or nil) end
	end
	for _, q in { { -52, -186, 1.3 }, { -47, -190, 0.9 }, { 50, -286, 1.4 }, { -70, -254, 1.1, "9B5DE5" }, { 18, -322, 1.2 }, { 60, -128, 1 } } do K.mushroom(m, q[1], World.groundY(q[1], q[2]), q[2], q[3], q[4]) end
	for _, q in { { -58, -20 }, { 48, -52 }, { -20, -126 }, { 62, -236 }, { -52, -272 }, { 4, -302 }, { 78, -130 } } do K.bush(m, q[1], World.groundY(q[1], q[2]), q[2], 1.2, pick({ "green", "lime" }), pick({ "FF6B9B", "FFD23F" })) end
	for _, q in { { 66, -100, 1.6 }, { -74, -76, 1.8 }, { 78, -286, 1.5 }, { -12, -286, 1 }, { 26, -190, 0.9 } } do K.rock(m, q[1], World.groundY(q[1], q[2]) - 0.4, q[2], q[3]) end
end

local function reef(root)
	local B, P = World.ById.Reef, PAL.Reef
	local m = K.model("CrystalReef", root)
	b(m, 0, -35, -510, HW * 2, 10, 340, P.a, { q = true, st = 5 }); checker(m, -340, -680, -30, P); terraces(m, B, P)
	walls(m, B, P, { caveY = -8 })
	-- water: one clear sheet, with whitecap voxels riding it
	b(m, 0, -2.4, -510, HW * 2, 1.2, 340, "34C6F4", { t = 0.42, sh = false, n = "Water" })
	for i = 1, 44 do local x, z = rnd(-84, 84), rnd(-670, -350); b(m, x, -1.5, z, rnd(5, 12), 0.5, 1.2, i % 3 == 0 and "FFFFFF" or "A6EEFF", { t = 0.15, sh = false, tag = "Wave", attrs = { Phase = rnd(0, 6) } }) end
	b(m, 0, 0.3, -343, HW * 2, 1.4, 8, "F2DC9A", { st = 5, q = true }); b(m, 0, 0.3, -677, HW * 2, 1.4, 8, "F2DC9A", { st = 5, q = true })
	rim(m, B, function(x, y, z, s, far) if rnd() < 0.6 then K.palm(m, x, y, z, rnd(1.2, 1.6)) else K.crystal(m, x, y, z, rnd(1.4, 2.2), { "5CE1E6", "39B8E0", "B4F6FF" }) end end, 26)
	for _, t in { { -70, -430, 1.3 }, { -62, -420, 1 }, { 76, -520, 1.4 }, { 70, -506, 1 }, { -78, -610, 1.2 } } do K.palm(m, t[1], World.groundY(t[1], t[2]), t[2], t[3]) end
	-- coral gardens in colour families
	local fam = { { "FF5F9E", "FFB3D1" }, { "FF8A3D", "FFD08A" }, { "A66BFF", "DCC2FF" }, { "2FE0C4", "B6FFF0" }, { "FFD23F", "FFF0A8" } }
	local kinds = { "branch", "fan", "tube", "brain" }
	for i, c in { { -40, -380 }, { 58, -372 }, { 20, -440 }, { -58, -470 }, { 62, -468 }, { -10, -520 }, { 44, -560 }, { -50, -560 }, { 12, -590 }, { 64, -640 }, { -56, -655 }, { 0, -640 } } do
		local f = fam[(i - 1) % #fam + 1]
		for k = 0, 3 do local x, z = c[1] + rnd(-9, 9), c[2] + rnd(-9, 9); K.coral(m, x, World.groundY(x, z) - 0.3, z, rnd(2.2, 3.8), kinds[(i + k) % 4 + 1], f[1], f[2]) end
	end
	-- tall reef spires break the surface near the walls
	for i, c in { { -80, -374 }, { 80, -400 }, { -80, -532 }, { 80, -580 }, { 78, -662 } } do local f = fam[(i % #fam) + 1]; K.coral(m, c[1], -30, c[2], 7.5, "branch", f[1], f[2]) end
	-- lighthouse landmark
	local L = K.model("Lighthouse", m)
	local x, z = 80, -534
	local y = World.groundY(x, z)
	plus(L, x, y + 1.4, z, 17, 3, 17, "8D929F", { q = true }); for i = 0, 6 do plus(L, x, y + 6 + i * 6, z, 12 - i * 0.7, 6, 12 - i * 0.7, i % 2 == 0 and "FFFFFF" or "FF5A5F", { q = true }) end
	plus(L, x, y + 45.6, z, 11, 1.4, 11, "3D4A66"); b(L, x, y + 49, z, 5, 6, 5, "FFE27A", { m = "Neon" }); for _, c in { { 3.4, 3.4 }, { -3.4, 3.4 }, { 3.4, -3.4 }, { -3.4, -3.4 } } do b(L, x + c[1], y + 49, z + c[2], 0.7, 6, 0.7, "3D4A66") end; plus(L, x, y + 53, z, 10, 2, 10, "FF5A5F"); plus(L, x, y + 55, z, 6, 2, 6, "E8474C"); b(L, x, y + 57.4, z, 1, 3, 1, "FFD23F")
	local beam = K.model("Lamp", L); local hub = b(beam, x, y + 49, z, 1, 1, 1, "FFE27A"); for _, s in { 1, -1 } do b(beam, x + s * 17, y + 49, z, 30, 2.4, 3.4, "FFF3B8", { t = 0.72, m = "Neon", sh = false }) end; beam.PrimaryPart = hub; beam:AddTag("Spin"); beam:SetAttribute("Axis", Vector3.new(0, 1, 0)); beam:SetAttribute("Speed", 0.8)
	-- sunken galleon
	local G = K.model("Galleon", m)
	local gx, gz = -20, -480
	local gy = World.groundY(gx, gz) + 1
	for i = 0, 4 do b(G, gx, gy + 1.4 + i * 2.6, gz, 9 + i * 1.6, 2.7, 34 + i * 2.4, i % 2 == 0 and "7A5236" or "8C6242", { r = { 0, 24, 0 } }) end; b(G, gx + 2, gy + 22, gz - 4, 2, 26, 2, "6A4530", { r = { 9, 0, -8 } }); b(G, gx + 3, gy + 26, gz - 4, 18, 1.2, 1.2, "6A4530", { r = { 0, 24, -8 } }); for i = 0, 2 do b(G, gx + 3 - i, gy + 24 - i * 3.4, gz - 4.4, 15 - i * 3, 3.2, 0.5, i % 2 == 0 and "F3E3C2" or "E5CFA4", { r = { 0, 24, -8 }, sh = false }) end
	K.fall(m, HW - 4, 58, -2, -640, 16, "x", { "5FE3F7", "C6F8FF", "FFFFFF" })
end

local function frost(root)
	local B, P = World.ById.Frostfall, PAL.Frostfall
	local m = K.model("Frostfall", root)
	b(m, 0, -20, -850, HW * 2, 40, 340, P.a, { q = true, st = 5 }); checker(m, -680, -1020, 0, P, function(x, z) return math.abs(x + 5) < 40 and z < -780 and z > -910 end); terraces(m, B, P)
	walls(m, B, P, { mat = "Slate" })
	-- frozen lake: layered ice with cracks and a snow bank edge
	plus(m, -5, 0.05, -845, 84, 0.5, 118, "8EDCF8", { q = true, sh = false, refl = 0.12 }); plus(m, -5, 0.22, -845, 70, 0.4, 100, "B6ECFF", { sh = false, refl = 0.15 })
	for _, c in { { -20, -820, 34, 28 }, { 8, -832, 22, -40 }, { -2, -866, 40, 12 }, { 14, -880, 18, 62 }, { -26, -858, 16, -66 } } do b(m, c[1], 0.45, c[2], c[3], 0.12, 0.7, "FFFFFF", { r = { 0, c[4], 0 }, sh = false }); b(m, c[1] + 4, 0.45, c[2] + 3, c[3] * 0.4, 0.12, 0.5, "FFFFFF", { r = { 0, c[4] + 48, 0 }, sh = false }) end
	for i = 0, 13 do local a = i / 14 * 6.283; plus(m, -5 + math.cos(a) * 44, 0.8, -845 + math.sin(a) * 61, rnd(9, 14), 1.8, rnd(7, 11), "F7FCFF") end
	rim(m, B, function(x, y, z, s, far) if rnd() < 0.78 then K.pine(m, x, y, z, rnd(1.3, 1.9), { "2E6E74", "3B8489", "4C9C9E" }, true) else K.crystal(m, x, y, z, rnd(1.6, 2.6), { "8FE3FF", "5CC3F5", "D6F7FF" }) end end, 22)
	for _, q in B.blockers do K.pine(m, q.x, World.groundY(q.x, q.z), q.z, 1.7, { "2E6E74", "3B8489", "4C9C9E" }, true) end
	for _, t in { { -74, -706, 1.4 }, { 70, -700, 1.6 }, { -80, -800, 1.5 }, { 76, -880, 1.7 }, { -72, -968, 1.6 }, { 78, -990, 1.4 }, { 62, -756, 1.2 } } do K.pine(m, t[1], World.groundY(t[1], t[2]), t[2], t[3], { "2E6E74", "3B8489", "4C9C9E" }, true) end
	for _, c in { { 60, -820, 2.2 }, { -58, -900, 2.6 }, { 26, -1000, 2 }, { -60, -730, 1.8 }, { 52, -930, 2.4 }, { -30, -1006, 1.7 } } do K.crystal(m, c[1], World.groundY(c[1], c[2]) - 0.5, c[2], c[3], { "8FE3FF", "4FB4F2", "D6F7FF" }) end
	for _, q in { { -44, -772, 1.6 }, { 66, -960, 1.7 }, { 14, -714, 1.1 } } do K.rock(m, q[1], World.groundY(q[1], q[2]) - 0.3, q[2], q[3], { "8AA6C2", "F7FCFF", "7690AE" }) end
	-- snow peaks standing behind both walls
	for _, p in { { -190, -760, 74, 120 }, { -205, -900, 90, 160 }, { 195, -820, 84, 140 }, { 185, -970, 70, 112 } } do for i = 0, 6 do local w = p[3] * (1 - i / 7.6); plus(m, p[1], 60 + (i + 0.5) * p[4] / 7, p[2], w * 1.2, p[4] / 7 + 0.4, w * 1.4, i >= 4 and "F7FCFF" or (i % 2 == 0 and "7FA4C9" or "8FB4D6"), { sh = false }) end end
	-- snow golem with a carrot nose, because someone was here
	local g = K.model("SnowGolem", m); local x, z = 50, -712; local y = World.groundY(x, z)
	plus(g, x, y + 3, z, 8, 6, 8, "F7FCFF"); plus(g, x, y + 8.4, z, 6, 5, 6, "EAF5FD"); plus(g, x, y + 12.8, z, 4.6, 4, 4.6, "F7FCFF"); b(g, x, y + 12.8, z + 3, 0.8, 0.8, 2.4, "FF8A1F"); b(g, x - 1.1, y + 13.8, z + 2.4, 0.7, 0.9, 0.3, "1A2030"); b(g, x + 1.1, y + 13.8, z + 2.4, 0.7, 0.9, 0.3, "1A2030"); plus(g, x, y + 10.9, z, 5.4, 1, 5.4, "E8434F"); b(g, x + 4.4, y + 9.4, z, 5, 0.6, 0.6, "6A4530", { r = { 0, 0, 24 } }); b(g, x - 4.4, y + 9.4, z, 5, 0.6, 0.6, "6A4530", { r = { 0, 0, -24 } })
	K.fall(m, -HW + 4, 58, 0, -1000, 14, "x", { "C6F1FF", "FFFFFF", "9FE2FA", t = 0.05 })
end

local function volcano(root)
	local B, P = World.ById.Volcano, PAL.Volcano
	local m = K.model("VolcanicKingdom", root)
	b(m, 0, -20, -1190, HW * 2, 40, 340, P.a, { q = true, st = 5 }); checker(m, -1020, -1360, 0, P); terraces(m, B, P)
	walls(m, B, P, { mat = "Basalt" })
	-- winding lava river: crust banks, bright core, drifting plates
	for i = 0, 12 do
		local z = -1034 - i * 26
		local x = math.sin(i * 0.85) * 17
		b(m, x, 0.25, z, 25, 0.5, 27, "2A2127", { sh = false }); b(m, x, 0.4, z, 20, 0.5, 27, "E8481C", { sh = false, m = "Neon", tag = "Lava", attrs = { Phase = i * 0.7 } }); b(m, x + math.cos(i) * 2, 0.55, z, 10, 0.5, 27, "FF9A2E", { sh = false, m = "Neon", tag = "Lava", attrs = { Phase = i * 0.7 + 2 } })
		if i % 2 == 0 then plus(m, x + rnd(-6, 6), 0.8, z + rnd(-8, 8), rnd(3, 5), 0.6, rnd(3, 5), "3A2F37", { tag = "Bob", attrs = { Amp = 0.25, Speed = 1.4 } }) end
	end
	-- glowing cracks branch off the river
	for i = 0, 15 do local x, z = pick({ -1, 1 }) * rnd(26, 60), rnd(-1345, -1035); local r = rnd(-60, 60); local y = World.groundY(x, z) + 0.14; if World.level(B, x, z) == 0 then b(m, x, y, z, rnd(7, 13), 0.12, 0.8, "FF7A2A", { r = { 0, r, 0 }, m = "Neon", sh = false }); b(m, x + 3, y, z + 2, 5, 0.12, 0.6, "FF7A2A", { r = { 0, r + 52, 0 }, m = "Neon", sh = false }) end end
	local function columns(x, z, s, y)
		y = y or World.groundY(x, z)
		for i, c in { { 0, 0, 13 }, { 3.2, 0.6, 9 }, { -3, 1, 10 }, { 1.4, 3.2, 7 }, { -1.6, -3, 6 }, { 4.4, -2.6, 4.4 } } do b(m, x + c[1] * s, y + c[3] / 2 * s - 0.4, z + c[2] * s, 3 * s, c[3] * s, 3 * s, i % 2 == 0 and "4B3F49" or "3A3038", { r = { 0, i * 15, 0 }, q = i == 1 }); b(m, x + c[1] * s, y + c[3] * s, z + c[2] * s, 3.1 * s, 0.7 * s, 3.1 * s, "6A5964", { r = { 0, i * 15, 0 } }) end
	end
	local function charred(x, z, s, y)
		y = y or World.groundY(x, z)
		b(m, x, y + 5 * s, z, 2 * s, 10 * s, 2 * s, "2A2025", { q = true }); b(m, x + 2.4 * s, y + 8.6 * s, z, 5 * s, 1.2 * s, 1.2 * s, "352830", { r = { 0, 0, 38 } }); b(m, x - 2 * s, y + 6.6 * s, z, 4 * s, 1.1 * s, 1.1 * s, "352830", { r = { 0, 0, -34 } }); b(m, x + 0.3 * s, y + 11 * s, z + 1.2 * s, 1 * s, 4 * s, 1 * s, "352830", { r = { 28, 0, 0 } }); b(m, x + 1.02 * s, y + 3 * s, z, 0.2 * s, 3 * s, 0.6 * s, "FF7A2A", { m = "Neon", sh = false }); b(m, x + 4.6 * s, y + 10.8 * s, z, 1.6 * s, 1.6 * s, 1.6 * s, "FF9A2E"); b(m, x - 3.6 * s, y + 8 * s, z, 1.4 * s, 1.4 * s, 1.4 * s, "E8481C")
	end
	for _, q in B.blockers do columns(q.x, q.z, 1.5) end
	for _, q in { { 70, -1060, 1.6 }, { -76, -1180, 1.8 }, { 78, -1240, 1.7 }, { -30, -1340, 1.3 }, { 34, -1330, 1.5 } } do columns(q[1], q[2], q[3]) end
	for _, q in { { -56, -1056, 1.4 }, { 54, -1112, 1.3 }, { -52, -1256, 1.5 }, { 52, -1210, 1.2 }, { 66, -1330, 1.4 } } do charred(q[1], q[2], q[3]) end
	rim(m, B, function(x, y, z) if rnd() < 0.5 then columns(x, z, rnd(1.4, 2.2), y) else charred(x, z, rnd(1.4, 1.9), y) end end, 30)
	-- THE volcano: seven tiers, a glowing crater, lava falls down its face into the valley
	local V = K.model("MountAsh", m)
	local vx, vz = 215, -1205
	for i = 0, 7 do local w = 190 - i * 20; plus(V, vx, 60 + i * 20 + 10, vz, w, 20.4, w, ({ "3A3038", "44383F", "4F414A" })[i % 3 + 1], { sh = false }) end
	plus(V, vx, 221, vz, 44, 3, 44, "FF7A1F", { m = "Neon", sh = false }); for i = 0, 7 do local a = i / 8 * 6.283; b(V, vx + math.cos(a) * 24, 224, vz + math.sin(a) * 24, 12, 12 + i % 3 * 5, 12, "5B4A55", { r = { 0, i * 45, 0 }, sh = false }) end
	for i = 0, 7 do local y = 60 + i * 20; local edge = vx - (190 - i * 20) / 2; b(V, edge - 0.6, y + 10, vz + 4, 2, 20.6, 15 - i * 0.7, "F0591C", { m = "Neon", sh = false, tag = "Lava", attrs = { Phase = i } }); b(V, edge + 9.6, y + 20.4, vz + 4, 21, 0.8, 14 - i * 0.7, "FF8A2A", { m = "Neon", sh = false }) end
	K.fall(m, HW - 4, 58, 0, vz + 4, 14, "x", { "F0591C", "FFB03A", "FF8A2A", t = 0 })
	local smoke = b(V, vx, 236, vz, 30, 1, 30, "FFFFFF", { t = 1, sh = false, n = "SmokeSource", tag = "VolcanoSmoke" })
	-- throne gate ruins
	for _, s in { -1, 1 } do for i = 0, 3 do plus(m, s * 34, 5 + i * 10, -1352, 9 - i * 0.8, 10.2, 9 - i * 0.8, i % 2 == 0 and "5B4A55" or "6E2C22", { q = true }) end; plus(m, s * 34, 42, -1352, 11, 3, 11, "8C3B2B"); b(m, s * 34, 45.6, -1352, 4, 5, 4, "FF9A2E", { m = "Neon" }) end
end

local function island(m, x, y, z, rx, rz, P, depth)
	-- upside-down stepped rock with a gold vein and a grassy cap
	local I = K.model("Island", m)
	plus(I, x, y - 1.5, z, rx * 2, 3, rz * 2, P.a, { q = true, st = 5 }); plus(I, x, y - 3.8, z, rx * 2.05, 2, rz * 2.05, P.lip)
	local n = depth or 5
	for i = 1, n do local k = 1 - i / (n + 1.2); plus(I, x + rnd(-1, 1) * rx * 0.05, y - 2 - i * rx * 0.24, z, rx * 2 * k, rx * 0.25, rz * 2 * k, i % 2 == 0 and P.wall2 or P.wall, { sh = false }) end
	plus(I, x, y - 2 - 1.6 * rx * 0.24, z, rx * 1.52, rx * 0.05, rz * 1.52, "FFC94D", { sh = false })
	return I
end

local function column(m, x, y, z, s, broken)
	b(m, x, y + 0.8 * s, z, 6 * s, 1.6 * s, 6 * s, "F3E7D3"); b(m, x, y + 2 * s, z, 5 * s, 0.8 * s, 5 * s, "FFC94D")
	local n = broken and 2 or 4
	for i = 0, n do plus(m, x, y + (4 + i * 3.6) * s, z, 3.8 * s, 3.6 * s, 3.8 * s, i % 2 == 0 and "FFFBF2" or "F1E8DA", { q = true }) end
	if broken then b(m, x + 0.5 * s, y + (n * 3.6 + 6.4) * s, z, 2.4 * s, 1.6 * s, 2.8 * s, "F1E8DA", { r = { 0, 20, 14 } }) else b(m, x, y + 20.8 * s, z, 5 * s, 1 * s, 5 * s, "FFC94D"); b(m, x, y + 22 * s, z, 6 * s, 1.4 * s, 6 * s, "F3E7D3") end
end

local function celestial(root)
	local B, P = World.ById.Celestial, PAL.Celestial
	local m = K.model("CelestialIslands", root)
	local I = World.Island
	local Y = B.floorY
	island(m, I.x, Y, I.z, I.rx, I.rz, P, 6)
	for ix = -4, 4 do for iz = -5, 5 do local x, z = I.x + ix * 15, I.z + iz * 15; if (ix + iz) % 2 == 0 and math.abs(ix * 15 / I.rx) ^ 3 + math.abs(iz * 15 / I.rz) ^ 3 < 0.75 then b(m, x, Y + 0.02, z, 15, 0.2, 15, P.b, { sh = false, st = 5 }) end end end
	terraces(m, B, P)
	-- sun temple on the high terrace
	local T = K.model("SunTemple", m)
	local ty = World.groundY(0, -1612) + 0
	plus(T, 0, ty + 1, -1612, 60, 2, 26, "F3E7D3", { q = true }); plus(T, 0, ty + 2.8, -1612, 54, 1.8, 22, "FFFBF2", { q = true })
	for _, x in { -22, -8, 8, 22 } do column(T, x, ty + 3.6, -1603, 1.05) end; for _, x in { -22, 22 } do column(T, x, ty + 3.6, -1619, 1.05) end
	b(T, 0, ty + 29, -1611, 58, 3.4, 26, "FFC94D"); b(T, 0, ty + 32, -1611, 54, 3, 23, "FFFBF2"); b(T, 0, ty + 35, -1611, 38, 3, 20, "F3E7D3"); b(T, 0, ty + 38, -1611, 22, 3, 17, "FFFBF2"); b(T, 0, ty + 40.4, -1611, 9, 2, 13, "FFC94D")
	b(T, 0, ty + 13, -1616, 9, 9, 3, "FFE9A6", { r = { 0, 0, 45 }, m = "Neon" })
	-- great ring gate turning behind the temple
	local ring = K.model("SunRing", m); local ry, rz = Y + 92, -1690
	local hub = b(ring, 0, ry, rz, 10, 10, 6, "FFE27A", { r = { 0, 0, 45 }, m = "Neon", sh = false })
	for i = 0, 23 do local a = i * 15; local c, s = math.cos(math.rad(a)), math.sin(math.rad(a)); b(ring, c * 62, ry + s * 62, rz, 8, 17, 8, i % 3 == 0 and "FFFBF2" or "FFC94D", { r = { 0, 0, a }, sh = false }); if i % 3 == 0 then b(ring, c * 74, ry + s * 74, rz, 11, 11, 5, i % 2 == 0 and "FFE27A" or "BBA8FF", { r = { 0, 0, a + 45 }, sh = false }) end end
	for i = 0, 7 do local a = i * 45; local c, s = math.cos(math.rad(a)), math.sin(math.rad(a)); b(ring, c * 33, ry + s * 33, rz, 48, 2.2, 2.2, "FFF1B0", { r = { 0, 0, a }, sh = false }) end
	ring.PrimaryPart = hub; ring:AddTag("Spin"); ring:SetAttribute("Axis", Vector3.new(0, 0, 1)); ring:SetAttribute("Speed", 0.12)
	-- satellite islands climb away on both sides
	for i, q in { { -128, 40, -1430, 26, 24 }, { 132, 58, -1470, 30, 26 }, { -140, 82, -1560, 32, 30 }, { 138, 30, -1590, 24, 26 }, { -112, 118, -1680, 26, 22 }, { 118, 108, -1690, 28, 24 }, { -58, 6, -1398, 15, 13 }, { 62, 10, -1392, 14, 12 }, { -205, 130, -1500, 30, 30 }, { 210, 124, -1560, 34, 30 } } do
		island(m, q[1], q[2], q[3], q[4], q[5], P, 4)
		if i % 2 == 1 then K.tree(m, q[1] - 4, q[2], q[3] + 2, 1.3, pick({ "gold", "blossom", "teal" })) else column(m, q[1] - 6, q[2], q[3], 0.9, i % 4 == 0); column(m, q[1] + 8, q[2], q[3] + 3, 0.9, i % 4 ~= 0); K.bush(m, q[1] + 2, q[2], q[3] - 6, 1.2, "gold") end
		if i <= 6 then K.fall(m, q[1], q[2] - 1, q[2] - 62, q[3] + q[5] + 1, 9, "z", { "FFD25E", "FFF1B0", "FFFFFF", t = 0.1 }) end
	end
	for _, s in { -1, 1 } do K.fall(m, s * 34, Y - 1, Y - 90, I.z + I.rz + 1, 14, "z", { "FFD25E", "FFF1B0", "FFFFFF", t = 0.1 }) end
	for _, t in { { -56, -1470, "gold" }, { 58, -1500, "blossom" }, { -60, -1560, "blossom" }, { 62, -1590, "gold" }, { -36, -1590, "teal" }, { 22, -1470, "gold" } } do K.tree(m, t[1], World.groundY(t[1], t[2]), t[2], 1.4, t[3]) end
	for _, c in { { -24, -1530, true }, { 26, -1530, false }, { -58, -1514, false }, { 60, -1540, true } } do column(m, c[1], World.groundY(c[1], c[2]), c[2], 0.9, c[3]) end
	for _, c in { { 40, -1480, 1.5 }, { -46, -1536, 1.8 }, { 12, -1500, 1.2 } } do K.crystal(m, c[1], World.groundY(c[1], c[2]), c[2], c[3], { "BBA8FF", "8BE8FF", "FFE27A" }) end
	-- sea of clouds underneath
	for i = 0, 15 do K.cloud(m, -190 + (i % 6) * 76 + rnd(-14, 14), -26 + rnd(-8, 8), -1405 - (i // 6) * 120 + rnd(-24, 24), rnd(3, 4.4), i % 3 == 0 and "FFF3DC" or nil) end
end

local function plateau(root)
	local P = PAL.Meadow
	local m = K.model("Plateau", root)
	local Y = World.PLATEAU_Y
	local W = World.PLOTS * World.PLOT_WIDTH + 40
	b(m, 0, Y / 2 - 21, 72, W, Y + 40, 146, P.wall, { m = "Brick", c = true, q = true }); b(m, 0, Y - 1.5, 71, W, 3, 148, P.a, { c = true, q = true, st = 5, faces = { "Top" } })
	b(m, 0, Y * 0.34, 71.6, W + 0.4, 3, 146, P.wall2, { m = "Brick" }); b(m, 0, Y - 4, -2, W, 5, 3, P.lip)
	local x = -W / 2 + 4
	while x < W / 2 - 4 do local w, h = pick({ 5, 7, 9 }), pick({ 4, 7, 10 }); b(m, x + w / 2, Y - 3 - h / 2, -3, w, h, 2.6, P.lip, { sh = false }); x += w + pick({ 0, 0, 6 }) end
	-- side and back treeline frames the hub
	for _, s in { -1, 1 } do b(m, s * (W / 2 + 26), Y / 2 - 9, 62, 60, Y + 64, 176, P.wall, { m = "Brick", c = true, q = true }); b(m, s * (W / 2 + 25), Y + 25, 62, 64, 4, 178, P.lip, { st = 5 }); for i = 0, 5 do K.tree(m, s * (W / 2 + rnd(6, 20)), Y + 27, 138 - i * 28, rnd(1.2, 1.6), pick({ "green", "lime", "blossom" })) end; for i = 0, 16 do local h = pick({ 4, 7, 5 }); b(m, s * (W / 2 - 6.6), Y + 24 - h / 2, 146 - i * 9.6, 2.4, h, 7, P.lip, { sh = false }) end end
	b(m, 0, Y / 2 - 9, 168, W + 120, Y + 64, 50, P.wall, { m = "Brick", c = true, q = true }); b(m, 0, Y + 25, 167, W + 120, 4, 54, P.lip, { st = 5 }); for i = 0, 8 do K.tree(m, -W / 2 + i * W / 8, Y + 27, 158 + rnd(0, 10), rnd(1.2, 1.7), pick({ "green", "lime", "blossom" })) end
	for i = 0, 27 do local h = pick({ 4, 7, 5, 9 }); b(m, -W / 2 + 6 + i * 10, Y + 24 - h / 2, 140.6, 7.6, h, 2.4, P.lip, { sh = false }) end
	-- orange brick promenade with chunky studs
	b(m, 0, Y + 0.1, 86, W - 14, 0.6, 14, "F2A33A", { c = true, q = true }); b(m, 0, Y + 0.12, 78.4, W - 14, 0.8, 1.4, "D9822B"); b(m, 0, Y + 0.12, 93.6, W - 14, 0.8, 1.4, "D9822B")
	for i = 0, 43 do for k = 0, 1 do b(m, -W / 2 + 15 + i * 5.8, Y + 0.5, 83 + k * 6, 2.8, 0.36, 2.8, "FFB84F", { sh = false }) end end
	-- plaza with a golden bullseye fountain
	local F = K.model("Fountain", m)
	plus(F, 0, Y + 0.3, 116, 40, 0.8, 34, "F6E3B4", { c = true }); plus(F, 0, Y + 1.4, 116, 22, 2.8, 22, "9AA3B2", { c = true }); plus(F, 0, Y + 2.5, 116, 18, 1.2, 18, "4CB8F5"); plus(F, 0, Y + 5, 116, 5, 6, 5, "B9C1CE"); plus(F, 0, Y + 8.4, 116, 10, 1.4, 10, "9AA3B2"); plus(F, 0, Y + 9, 116, 8, 0.8, 8, "6FD0FF")
	local t = K.model("Target", F); local hub = b(t, 0, Y + 16, 116, 2, 2, 2.6, "FFFFFF", { sh = false }); for i, c in { "E5353F", "FFFFFF", "E5353F" } do local r = 6.6 - (i - 1) * 2.1; plus(t, 0, Y + 16, 116, r * 2, r * 2, 1.4 + i * 0.4, c) end; b(t, 0, Y + 16, 116, 2, 2, 3.4, "FFD23F"); t.PrimaryPart = hub; t:AddTag("Spin"); t:SetAttribute("Axis", Vector3.new(0, 1, 0)); t:SetAttribute("Speed", 0.6)
	for _, c in { { -30, 108 }, { 30, 108 }, { -52, 126 }, { 52, 126 } } do K.bush(m, c[1], Y, c[2], 1.4, "lime", "FF6B9B") end
	-- leaderboards: framed boards, filled in by the server
	for i, d in { { "Coins", -92 }, { "Longest", -64 }, { "Biggest", 64 }, { "Captures", 92 } } do
		local g = K.model("Board_" .. d[1], m)
		b(g, d[2], Y + 9, 136, 22, 16, 1.6, "3B2A1E", { c = true }); b(g, d[2], Y + 9, 135.4, 20, 14, 1, "1F2740", { n = "Screen" }); b(g, d[2], Y + 17.8, 135.6, 24, 2.4, 3, "F2A33A"); b(g, d[2], Y + 19.4, 135.6, 18, 1.2, 2.4, "FFB84F"); for _, s in { -1, 1 } do b(g, d[2] + s * 11.6, Y + 8, 135.6, 2.2, 18, 2.6, "7A4A2A", { c = true }); b(g, d[2] + s * 11.6, Y + 1, 135.6, 3.6, 2, 4, "9AA3B2", { c = true }) end
	end
end

local function plot(root, i)
	local P = PAL.Meadow
	local X, Y, DX = World.plotX(i), World.PLATEAU_Y, World.deckX(i)
	local m = K.model("Plot" .. i, root); m:SetAttribute("Index", i)
	local acc = ({ "E8434F", "FF9A2E", "FFD23F", "4CC95A", "3FA0E8", "A66BFF" })[i]
	-- shooting deck: raised planks on braced posts, rope-bound rails with team colour
	local D = K.model("Deck", m)
	b(D, DX, Y + 1, -3, 26, 2, 22, "8A5A35", { c = true, q = true }); for k = 0, 6 do b(D, DX - 11.1 + k * 3.7, Y + 2.2, -3, 3.4, 0.6, 22.4, k % 2 == 0 and "C98D50" or "BB7F45", { c = true, q = true }) end
	for kx = 0, 5 do for kz = 0, 4 do b(D, DX - 10 + kx * 4, Y + 2.64, -11 + kz * 4, 2, 0.34, 2, kx % 2 == kz % 2 and "DDA465" or "D0955A", { sh = false }) end end
	for _, s in { -1, 1 } do b(D, DX + s * 11, Y - 12, -12, 2.4, 26, 2.4, "7A4A2A"); b(D, DX + s * 11, Y - 4, -7, 1.6, 15, 1.6, "8A5A35", { r = { -42, 0, 0 } }); b(D, DX + s * 12.4, Y + 4.4, -13.4, 1.6, 4.6, 1.6, "7A4A2A", { c = true }); b(D, DX + s * 12.4, Y + 7, -13.4, 2.2, 0.8, 2.2, acc); b(D, DX + s * 12.4, Y + 4.4, 3, 1.6, 4.6, 1.6, "7A4A2A", { c = true }); b(D, DX + s * 12.4, Y + 7, 3, 2.2, 0.8, 2.2, acc); b(D, DX + s * 12.4, Y + 5.6, -5, 0.8, 0.8, 16, "C98D50", { c = true }); b(D, DX + s * 12.4, Y + 3.9, -5, 0.6, 0.6, 16, "A8713F") end
	b(D, DX, Y + 5, -13.4, 24, 0.9, 0.9, "C98D50", { c = true }); b(D, DX, Y + 3.6, -13.4, 24, 0.6, 0.6, "A8713F", { c = true }); for k = -1, 1 do b(D, DX + k * 6, Y + 3.9, -13.4, 1, 3, 1, "7A4A2A") end
	b(D, DX, Y + 7, -13.6, 26, 9, 0.6, "FFFFFF", { t = 1, c = true, sh = false, n = "Guard" })
	for k = 0, 2 do b(D, DX, Y + 0.4 + k * 0.7, 10.6 - k * 1.2, 12, 0.8, 1.6, "A8713F", { c = true }) end
	-- sandbag rest, target flag and an ammo crate
	b(D, DX - 8, Y + 3.4, -10.6, 4, 1.4, 2, "D9C08A"); b(D, DX - 6.8, Y + 4.7, -10.6, 3, 1.2, 1.8, "E8D3A2"); b(D, DX + 8.6, Y + 3.8, -9.8, 3.4, 2.4, 2.6, "7A4A2A"); b(D, DX + 8.6, Y + 5.1, -9.8, 3.7, 0.5, 2.9, acc); b(D, DX + 8.6, Y + 3.8, -11.2, 1.2, 1.2, 0.3, "FFD23F")
	b(D, DX - 12.4, Y + 12, 3, 0.6, 10, 0.6, "7A4A2A"); b(D, DX - 12.4, Y + 17.2, 3, 1.1, 0.8, 1.1, "FFD23F"); for k = 0, 2 do b(D, DX - 10.9 + k * 1.9, Y + 14.8, 3, 2, 3.6 - k * 0.8, 0.3, k % 2 == 0 and acc or "FFFFFF", { sh = false, tag = "Flag", attrs = { Phase = k * 0.8 } }) end
	-- sanctuary: picket fence, gate arch, pond, feeding trough, shade tree
	local S = K.model("Sanctuary", m)
	b(S, X, Y + 0.12, 44, 35, 0.5, 58, "6FDB47", { c = true, q = true, st = 5 })
	for _, s in { -1, 1 } do K.fence(S, X + s * 17.5, 16, X + s * 17.5, 72, Y + 0.3, "F6F1E4", "FFFFFF") end
	K.fence(S, X - 17.5, 16, X - 7, 16, Y + 0.3, "F6F1E4", "FFFFFF"); K.fence(S, X + 7, 16, X + 17.5, 16, Y + 0.3, "F6F1E4", "FFFFFF"); K.fence(S, X - 17.5, 72, X - 7, 72, Y + 0.3, "F6F1E4", "FFFFFF"); K.fence(S, X + 7, 72, X + 17.5, 72, Y + 0.3, "F6F1E4", "FFFFFF")
	for _, s in { -1, 1 } do b(S, X + s * 7, Y + 5.5, 72, 1.8, 11, 1.8, "7A4A2A", { c = true }); b(S, X + s * 7, Y + 11.4, 72, 2.4, 0.8, 2.4, acc) end; b(S, X, Y + 10, 72, 17, 2.8, 1.2, acc); b(S, X, Y + 10, 72.7, 14.6, 2, 0.3, "FFF7E6", { n = "NamePlate" }); b(S, X, Y + 11.8, 72, 13, 0.9, 1.5, "FFFFFF")
	plus(S, X + 10, Y + 0.45, 26, 11, 0.4, 13, "E8D3A2"); plus(S, X + 10, Y + 0.6, 26, 9, 0.4, 11, "4CB8F5"); K.tree(S, X - 13.4, Y + 0.3, 66, 0.72, "green", "E5353F")
	b(S, X - 12.6, Y + 1.4, 24, 3, 1.6, 7, "8A5A35"); b(S, X - 12.6, Y + 2.1, 24, 2.2, 0.6, 6.2, "EFC65A")
	b(S, X, Y + 0.42, 14, 10, 0.3, 6, "F2A33A"); b(S, X, Y + 0.42, 75.6, 10, 0.3, 6, "F2A33A")
	-- income kiosk: live coins-per-second sign sits here
	b(S, X + 13.6, Y + 2.6, 68.6, 5, 5, 2.4, "7A4A2A", { c = true }); b(S, X + 13.6, Y + 5.5, 68.6, 6, 1, 3.4, acc); b(S, X + 13.6, Y + 2.8, 69.9, 4.4, 3.4, 0.3, "1F2740", { n = "IncomeSign" })
	local sp = b(m, DX, Y + 2.6, -4, 6, 0.3, 6, "FFFFFF", { t = 1, sh = false, n = "SpawnPad" })
end

-- Land beyond the cliffs, seen only from the high reveal cameras: stepped foothills running into a sea.
local function outlands(root)
	local m = K.model("Outlands", root)
	for _, biome in World.Biomes do
		local P = PAL[biome.id]
		for _, s in { -1, 1 } do
			if biome.id == "Celestial" then continue end
			local x = HW + 80
			for tier, top in { 58, 36, 14, -14 } do
				local z = biome.z0
				local deep = 0
				while z > biome.z1 do
					local len = math.min(z - biome.z1, pick({ 46, 68, 85 }))
					local w = pick({ 44, 58, 74 })
					local h = top + rnd(-5, 5)
					b(m, s * (x + w / 2 - 10), (h - 50) / 2, z - len / 2, w + 20, h + 50, len, P.wall, { m = "Brick", sh = false })
					b(m, s * (x + w / 2 - 9), h + 2, z - len / 2, w + 24, 4, len + 1, tier == 4 and "F2DC9A" or P.lip, { sh = false, st = 5, faces = { "Top" } })
					if tier < 4 and biome.id == "Meadow" and rnd() < 0.6 then K.tree(m, s * (x + w * 0.6), h + 4, z - len / 2, rnd(1.5, 2.2), pick({ "green", "lime", "blossom" })) end
					deep = math.max(deep, w)
					z -= len
				end
				x += 44
			end
		end
	end
	for _, s in { -1, 1 } do for i = 0, 1 do b(m, s * 1000, -48, 400 - i * 2000, 2000, 6, 2000, "2F8FD8", { sh = false }) end end
end

function M.build(root)
	K.seed(20260)
	K.count = 0
	local marks = {}
	for _, f in { { "plateau", plateau }, { "meadow", meadow }, { "reef", reef }, { "frost", frost }, { "volcano", volcano }, { "celestial", celestial } } do local n = K.count; f[2](root); marks[f[1]] = K.count - n end
	local n = K.count
	for i = 1, World.PLOTS do plot(root, i) end
	marks.plots = K.count - n
	local sky = K.model("Sky", root)
	for i = 0, 21 do K.cloud(sky, (i % 2 == 0 and -1 or 1) * rnd(70, 330), rnd(170, 290), 120 - i * 88, rnd(1.6, 3.2)) end
	n = K.count
	outlands(root)
	marks.outlands = K.count - n
	marks.total = K.count
	return marks
end
return M
