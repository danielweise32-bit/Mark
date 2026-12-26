--!nocheck
-- Map-building kit: every prop is assembled from deliberate, layered pieces.
local roblox = require("@lune/roblox")
local Rig = require("./rig")
local Instance, CFrame, Vector3, Enum, Color3 = roblox.Instance, roblox.CFrame, roblox.Vector3, roblox.Enum, roblox.Color3
local K = { count = 0 }

-- Deterministic random so every bake is identical.
local seed = 7
function K.seed(n) seed = n end
function K.rnd(a, b)
	seed = (seed * 16807) % 2147483647
	local f = seed / 2147483647
	return a and a + (b - a) * f or f
end
function K.pick(t) return t[math.floor(K.rnd() * #t) + 1] end

function K.model(name, parent)
	local m = Instance.new("Model"); m.Name = name; m.Parent = parent
	return m
end
function K.folder(name, parent)
	local m = Instance.new("Folder"); m.Name = name; m.Parent = parent
	return m
end

-- o: m material, t transparency, s shape, r rotation, c collide, q query, sh shadow, st stud tile, n name, tag, attrs
function K.b(parent, x, y, z, sx, sy, sz, color, o)
	o = o or {}
	local r = o.r or { 0, 0, 0 }
	local p = Rig.part({
		name = o.n or "Block", size = Vector3.new(sx, sy, sz), cf = CFrame.new(x, y, z) * CFrame.Angles(math.rad(r[1]), math.rad(r[2]), math.rad(r[3])),
		color = typeof(color) == "string" and Rig.color(color) or color, material = o.m, t = o.t, shape = o.s, anchored = true, collide = o.c, query = o.q, shadow = o.sh ~= false, refl = o.refl, parent = parent,
	})
	if o.st then K.stud(p, o.st, o.faces) end
	if o.tag then p:AddTag(o.tag) end
	if o.attrs then for k, v in o.attrs do p:SetAttribute(k, v) end end
	K.count += 1
	return p
end

function K.stud(p, tile, faces)
	for _, f in faces or { "Top" } do
		local t = Instance.new("Texture")
		t.Name = "Stud"
		t.Face = Enum.NormalId[f]
		t.StudsPerTileU, t.StudsPerTileV = tile, tile
		t.Transparency = 0
		t:AddTag("StudTexture")
		t.Parent = p
	end
end

-- A slab with its corners notched: two crossed boxes, the kit's basic organic shape.
function K.plus(parent, x, y, z, w, h, d, color, o)
	local n = math.min(w, d) * 0.18
	o = o or {}
	K.b(parent, x, y, z, w, h, d - n * 2, color, o)
	K.b(parent, x, y, z, w - n * 2, h * 0.985, d, color, o)
end

local LEAF = {
	green = { "3FA535", "57C443", "74DD55" }, lime = { "5DB52F", "7FD43F", "A2EB58" }, teal = { "24896B", "36AE82", "55CD9B" },
	blossom = { "D65C93", "F07FB0", "FFA9CB" }, autumn = { "D9731F", "F2963A", "FFB95A" }, gold = { "D99A2B", "F5BE46", "FFDD7E" },
}
K.LEAF = LEAF

-- Broadleaf tree: flared roots, forked trunk, five offset canopy layers, optional fruit.
function K.tree(parent, x, y, z, s, kind, fruit)
	local m = K.model("Tree", parent)
	local L = LEAF[kind or "green"]
	local tr, dk = "8A5A35", "6E4427"
	if kind == "blossom" then tr, dk = "7B4B44", "5E3734" end
	K.b(m, x, y + 5 * s, z, 2.2 * s, 10 * s, 2.2 * s, tr, { q = true })
	K.b(m, x + 1.3 * s, y + 0.9 * s, z, 1.4 * s, 1.8 * s, 1.2 * s, dk); K.b(m, x - 1.2 * s, y + 0.6 * s, z + 0.4 * s, 1.2 * s, 1.2 * s, 1.2 * s, dk); K.b(m, x + 0.2 * s, y + 0.7 * s, z - 1.3 * s, 1.2 * s, 1.4 * s, 1.2 * s, dk)
	K.b(m, x + 2.2 * s, y + 7.4 * s, z, 3 * s, 1.1 * s, 1.1 * s, dk, { r = { 0, 0, 32 } })
	local c = K.model("Crown", m)
	local a, b = K.rnd(-0.6, 0.6) * s, K.rnd(-0.6, 0.6) * s
	K.plus(c, x, y + 9.4 * s, z, 9 * s, 2 * s, 9 * s, L[1]); K.plus(c, x + a, y + 11.4 * s, z + b, 11.4 * s, 2.2 * s, 11 * s, L[2]); K.plus(c, x - a, y + 13.5 * s, z, 9.4 * s, 2.1 * s, 9.6 * s, L[2]); K.plus(c, x + b, y + 15.4 * s, z - a, 6.4 * s, 1.9 * s, 6.4 * s, L[3])
	K.b(c, x + b, y + 16.8 * s, z - a, 3 * s, 1 * s, 3 * s, L[3]); K.plus(c, x + 4.6 * s, y + 9.3 * s, z + 0.6 * s, 4.4 * s, 2.6 * s, 4.4 * s, L[1])
	if fruit then
		for i = 0, 4 do
			local an = i * 1.256 + a
			local fx, fz = x + math.cos(an) * 5.5 * s, z + math.sin(an) * 5.4 * s
			K.b(c, fx, y + (9.6 + (i % 2) * 2) * s, fz, 1.2 * s, 1.2 * s, 1.2 * s, fruit); K.b(c, fx, y + (10.4 + (i % 2) * 2) * s, fz, 0.3 * s, 0.5 * s, 0.3 * s, dk)
		end
	end
	c:AddTag("Sway")
	return m
end

-- Conifer: tiers with drooping corner tips; snow caps when asked.
function K.pine(parent, x, y, z, s, col, snow)
	local m = K.model("Pine", parent)
	local L = col or { "1F6E4E", "2C8C60", "3FAE76" }
	K.b(m, x, y + 2.5 * s, z, 1.8 * s, 5 * s, 1.8 * s, "6A4530", { q = true }); K.b(m, x + 0.9 * s, y + 0.5 * s, z + 0.5 * s, 1 * s, 1 * s, 1 * s, "543522")
	local c = K.model("Crown", m)
	for i, w in { 9.4, 7.6, 5.8, 3.8 } do
		local ty = y + (4.4 + (i - 1) * 3) * s
		K.plus(c, x, ty, z, w * s, 1.7 * s, w * s, L[math.min(i, 3)]); K.b(c, x, ty + 1.45 * s, z, w * 0.62 * s, 1.4 * s, w * 0.62 * s, L[math.min(i, 3)])
		if snow then K.plus(c, x, ty + 1.02 * s, z, w * 0.93 * s, 0.5 * s, w * 0.93 * s, "F6FCFF") end
	end
	K.b(c, x, y + 16.2 * s, z, 1.6 * s, 2.6 * s, 1.6 * s, snow and "F6FCFF" or L[3])
	c:AddTag("Sway")
end

function K.palm(parent, x, y, z, s)
	local m = K.model("Palm", parent)
	for i = 0, 4 do K.b(m, x + i * i * 0.22 * s, y + (1.4 + i * 2.5) * s, z, (1.9 - i * 0.16) * s, 2.7 * s, (1.9 - i * 0.16) * s, i % 2 == 0 and "B98350" or "9F6C3E", { q = true, r = { 0, 0, -i * 4 } }) end
	local tx, ty = x + 4.2 * s, y + 13.4 * s
	local c = K.model("Crown", m)
	for i = 0, 5 do
		local a = i * 60
		local ca, sa = math.cos(math.rad(a)), -math.sin(math.rad(a))
		K.b(c, tx + ca * 2.2 * s, ty + 0.5 * s, z + sa * 2.2 * s, 4.4 * s, 0.6 * s, 2 * s, "58C93F", { r = { 0, a, 0 } }); K.b(c, tx + ca * 5 * s, ty - 0.4 * s, z + sa * 5 * s, 2.6 * s, 0.6 * s, 1.6 * s, "46AE35", { r = { 0, a, -28 } }); K.b(c, tx + ca * 6.4 * s, ty - 1.8 * s, z + sa * 6.4 * s, 1.8 * s, 0.5 * s, 1 * s, "7BE056", { r = { 0, a, -58 } })
	end
	K.b(c, tx + 1 * s, ty - 0.9 * s, z + 0.7 * s, 1.4 * s, 1.4 * s, 1.4 * s, "6E4427"); K.b(c, tx - 0.8 * s, ty - 0.9 * s, z - 0.9 * s, 1.4 * s, 1.4 * s, 1.4 * s, "7F5230")
	c:AddTag("Sway")
end

function K.bush(parent, x, y, z, s, L, berry)
	L = LEAF[L or "green"]
	K.plus(parent, x, y + 1 * s, z, 5 * s, 2 * s, 4.4 * s, L[1], { sh = false }); K.plus(parent, x - 0.4 * s, y + 2.5 * s, z, 3.4 * s, 1.4 * s, 3 * s, L[2], { sh = false }); K.b(parent, x + 2.4 * s, y + 0.8 * s, z + 0.8 * s, 2 * s, 1.6 * s, 2 * s, L[3], { sh = false })
	if berry then for i = 0, 2 do K.b(parent, x - 1.5 * s + i * 1.5 * s, y + (1.4 + i % 2) * s, z - 2.3 * s, 0.6 * s, 0.6 * s, 0.6 * s, berry, { sh = false }) end end
end

function K.rock(parent, x, y, z, s, cols)
	cols = cols or { "8D929F", "A9AEBB", "747987" }
	local r = K.rnd(0, 90)
	K.b(parent, x, y + 1.3 * s, z, 5 * s, 2.8 * s, 4 * s, cols[1], { r = { 0, r, 0 }, q = true }); K.b(parent, x + 0.5 * s, y + 3 * s, z - 0.3 * s, 3.2 * s, 1.4 * s, 2.6 * s, cols[2], { r = { 0, r, 0 } }); K.b(parent, x - 2.2 * s, y + 0.8 * s, z + 1.6 * s, 2.2 * s, 1.6 * s, 2.2 * s, cols[3], { r = { 0, r + 30, 0 } })
end

function K.flower(parent, x, y, z, s, petal, heart)
	K.b(parent, x, y + 0.9 * s, z, 0.3 * s, 1.8 * s, 0.3 * s, "3C9A35", { sh = false }); K.b(parent, x, y + 2 * s, z, 1.8 * s, 0.5 * s, 0.7 * s, petal, { sh = false }); K.b(parent, x, y + 2 * s, z, 0.7 * s, 0.49 * s, 1.8 * s, petal, { sh = false }); K.b(parent, x, y + 2.15 * s, z, 0.7 * s, 0.5 * s, 0.7 * s, heart or "FFD23F", { sh = false })
end

function K.mushroom(parent, x, y, z, s, cap)
	K.b(parent, x, y + 1.2 * s, z, 1.2 * s, 2.4 * s, 1.2 * s, "F6E9D0"); K.plus(parent, x, y + 2.9 * s, z, 4 * s, 1.3 * s, 4 * s, cap or "E5484D"); K.plus(parent, x, y + 3.9 * s, z, 2.6 * s, 0.9 * s, 2.6 * s, cap or "E5484D")
	K.b(parent, x + 1.2 * s, y + 3.62 * s, z - 0.9 * s, 0.8 * s, 0.3 * s, 0.8 * s, "FFFFFF", { sh = false }); K.b(parent, x - 1 * s, y + 3.62 * s, z + 1.1 * s, 0.7 * s, 0.3 * s, 0.7 * s, "FFFFFF", { sh = false }); K.b(parent, x - 0.1 * s, y + 4.4 * s, z - 0.2 * s, 0.7 * s, 0.24 * s, 0.7 * s, "FFFFFF", { sh = false })
end

function K.fence(parent, x0, z0, x1, z1, y, c, c2)
	local dx, dz = x1 - x0, z1 - z0
	local len = math.sqrt(dx * dx + dz * dz)
	local n = math.max(1, math.floor(len / 5))
	local along = math.abs(dx) > math.abs(dz)
	for i = 0, n do local t = i / n; K.b(parent, x0 + dx * t, y + 1.7, z0 + dz * t, 0.9, 3.4, 0.9, c or "9B6A3C", { c = true }); K.b(parent, x0 + dx * t, y + 3.55, z0 + dz * t, 1.2, 0.4, 1.2, c2 or "C08A52") end
	for _, h in { 1.3, 2.6 } do K.b(parent, (x0 + x1) / 2, y + h, (z0 + z1) / 2, along and len or 0.4, 0.6, along and 0.4 or len, c2 or "C08A52", { c = true }) end
	return n
end

-- Crystal cluster: tall core, leaning satellites, bright tips.
function K.crystal(parent, x, y, z, s, cols)
	for i, d in { { 0, 0, 7, 1.8, 0, 0 }, { 1.7, 0.5, 4.6, 1.3, 0, -20 }, { -1.6, -0.4, 5, 1.4, 6, 18 }, { 0.3, 1.8, 3.4, 1.1, 24, 0 }, { -0.4, -1.8, 3, 1, -24, 4 } } do
		K.b(parent, x + d[1] * s, y + d[3] * 0.42 * s, z + d[2] * s, d[4] * s, d[3] * s, d[4] * s, cols[(i % #cols) + 1], { r = { d[5], i * 21, d[6] }, m = i % 2 == 1 and "Glass" or nil, t = i % 2 == 1 and 0.12 or 0, sh = i == 1 })
	end
	K.b(parent, x, y + 6.7 * s, z, 1 * s, 1.2 * s, 1 * s, "FFFFFF", { r = { 0, 45, 0 }, sh = false })
end

function K.coral(parent, x, y, z, s, kind, c, tip)
	if kind == "branch" then
		K.b(parent, x, y + 2 * s, z, 1.4 * s, 4 * s, 1.4 * s, c)
		for i, d in { { 1.6, 3, 0 }, { -1.6, 2.2, 0.4 }, { 0.3, 3.6, 1.7 } } do K.b(parent, x + d[1] * 0.6 * s, y + d[2] * s, z + d[3] * 0.6 * s, (d[1] ~= 0.3 and 2.4 or 1) * s, 0.9 * s, (d[1] == 0.3 and 2.2 or 1) * s, c); K.b(parent, x + d[1] * s, y + (d[2] + 1.6) * s, z + d[3] * s, 1 * s, 2.8 * s, 1 * s, c); K.b(parent, x + d[1] * s, y + (d[2] + 3.2) * s, z + d[3] * s, 1.2 * s, 0.6 * s, 1.2 * s, tip) end
		K.b(parent, x, y + 4.4 * s, z, 1.6 * s, 0.9 * s, 1.6 * s, tip)
	elseif kind == "fan" then
		for i = -2, 2 do K.b(parent, x + i * 1.3 * s, y + (3.2 - math.abs(i) * 0.5) * s, z, 1 * s, (6.4 - math.abs(i)) * s, 0.8 * s, i % 2 == 0 and c or tip, { r = { 0, 0, -i * 13 } }) end
		K.b(parent, x, y + 0.6 * s, z, 2.6 * s, 1.2 * s, 1.6 * s, c)
	elseif kind == "tube" then
		for i, d in { { 0, 0, 5 }, { 1.7, 0.6, 3.6 }, { -1.5, 0.8, 4.2 }, { 0.4, -1.6, 2.8 } } do K.b(parent, x + d[1] * s, y + d[3] / 2 * s, z + d[2] * s, 1.5 * s, d[3] * s, 1.5 * s, c); K.b(parent, x + d[1] * s, y + d[3] * s, z + d[2] * s, 1.9 * s, 0.6 * s, 1.9 * s, tip); K.b(parent, x + d[1] * s, y + (d[3] + 0.28) * s, z + d[2] * s, 1 * s, 0.1 * s, 1 * s, "2A1B4A", { sh = false }) end
	else
		K.plus(parent, x, y + 1 * s, z, 5 * s, 2 * s, 5 * s, c); K.plus(parent, x, y + 2.5 * s, z, 3.6 * s, 1.2 * s, 3.6 * s, tip); for i = -1, 1 do K.b(parent, x + i * 1.2 * s, y + 3.2 * s, z, 0.4 * s, 0.4 * s, 3 * s, c, { sh = false }) end
	end
end

function K.cloud(parent, x, y, z, s, tint)
	local m = K.model("Cloud", parent)
	local w, g = tint or "FFFFFF", "E6F2FF"
	K.plus(m, x, y, z, 26 * s, 4 * s, 13 * s, g, { sh = false }); K.plus(m, x - 2 * s, y + 3.6 * s, z, 19 * s, 4 * s, 11 * s, w, { sh = false }); K.plus(m, x + 3 * s, y + 7 * s, z, 10 * s, 3.4 * s, 8 * s, w, { sh = false }); K.b(m, x - 11 * s, y + 1 * s, z + 2 * s, 9 * s, 4 * s, 8 * s, w, { sh = false }); K.b(m, x + 12 * s, y + 0.6 * s, z - 1 * s, 9 * s, 3.4 * s, 9 * s, w, { sh = false })
	m:AddTag("Cloud")
	return m
end

-- Cave mouth: stepped arch of dressed stone around a dark recess that fades in two layers.
function K.cave(parent, side, z, wallX, y, stone, stone2)
	local m = K.model("Cave", parent)
	local X = side * wallX
	local function f(depth) return X - side * depth end
	for i, row in { { 0, 6 }, { 6, 5.4 }, { 11, 4 }, { 14, 2.2 } } do
		local h = ({ 6, 5, 3, 2 })[i]
		K.b(m, f(0.1), y + row[1] + h / 2, z, 1.2, h, row[2] * 2, "0E1018", { sh = false })
	end
	for i, d in { { 1, 7.2, 2.4 }, { 3.4, 7, 2.4 }, { 5.8, 6.8, 2.4 }, { 8.2, 6.2, 2.4 }, { 10.6, 5.4, 2.4 }, { 12.8, 4.3, 2.2 }, { 14.8, 2.9, 2 } } do
		for _, s in { -1, 1 } do K.b(m, f(1.2 + (i % 2) * 0.35), y + d[1], z + s * d[2], 3, d[3], 2.6, i % 2 == 0 and stone or stone2) end
	end
	K.b(m, f(1.7), y + 16.6, z, 3.6, 2.2, 5.4, stone); K.b(m, f(2), y + 16.9, z, 3.8, 2.8, 2, stone2)
	K.b(m, f(2.4), y + 0.3, z, 5, 0.6, 12, stone)
end

-- Drop: rows of drifting bands sold as falling water (scrolled client side).
function K.fall(parent, x, yTop, yBot, z, w, axis, cols, tag)
	local m = K.model("Waterfall", parent)
	local h = yTop - yBot
	local dx, dz = axis == "x" and 1.2 or w, axis == "x" and w or 1.2
	K.b(m, x, (yTop + yBot) / 2, z, dx, h, dz, cols[1], { t = cols.t or 0.15, sh = false })
	local n = math.max(3, math.floor(h / 9))
	for i = 0, n - 1 do
		local off = K.rnd(-0.3, 0.3) * w
		local bw = w * K.rnd(0.16, 0.34)
		K.b(m, x + (axis == "x" and 0 or off), yBot + (i + 0.5) * h / n, z + (axis == "x" and off or 0), axis == "x" and 1.8 or bw, h / n * 0.62, axis == "x" and bw or 1.8, cols[2 + i % 2], { t = 0.1, sh = false, n = "Band", tag = "FallBand", attrs = { Top = yTop, Bottom = yBot, Speed = 26 + i % 3 * 6 } })
	end
	return m
end

return K
