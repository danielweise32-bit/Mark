-- The thrown pot. Same faceted shape for the small item in the hand and the close-up.
local Kit = require(script.Parent.Kit)
local hex = Color3.fromHex
local V = Vector3.new

local Vessel = {}
Vessel.__index = Vessel

-- scale 1 = the item in the hand (about 1.1 studs across)
function Vessel.new(parent: any, scale: number, name: string)
	local self = setmetatable({}, Vessel)
	local m = Kit.model(name, parent)
	self.model = m
	self.scale = scale
	self.parts = {}
	local s = scale
	local groups = {}
	local function group(kind: string, build: any)
		local before = #m:GetChildren()
		build()
		local all = m:GetChildren()
		for i = before + 1, #all do
			table.insert(self.parts, { part = all[i], offset = all[i].CFrame, kind = kind, base = all[i].Color, facet = groups[all[i]] or 0 })
		end
	end
	local gold, goldD, purple, purple2 = hex("E8B62A"), hex("C8901C"), hex("4310D8"), hex("360CB4")
	local N = 12
	local T = 0.05 * s
	local at = CFrame.new()
	group("rim", function()
		Kit.frustum(m, at, N, 0.47 * s, 0, 0.50 * s, 0.11 * s, T, function(i) return gold:Lerp(goldD, 0.5 - 0.5 * math.sin(i / N * math.pi * 2 + 1.2)) end, nil, math.pi / 8)
	end)
	group("body", function()
		Kit.frustum(m, at, N, 0.49 * s, 0.11 * s, 0.56 * s, 0.56 * s, T, function(i) return purple:Lerp(purple2, 0.5 - 0.5 * math.sin(i / N * math.pi * 2 + 1.2)) end, nil, math.pi / 8)
	end)
	group("rim", function()
		Kit.frustum(m, at, N, 0.60 * s, 0.54 * s, 0.63 * s, 0.68 * s, T, function(i) return gold:Lerp(goldD, 0.5 - 0.5 * math.sin(i / N * math.pi * 2 + 1.2)) end, nil, math.pi / 8)
		Kit.frustum(m, at, N, 0.55 * s, 0.54 * s, 0.60 * s, 0.54 * s, T, goldD, nil, math.pi / 8)
	end)
	group("fill", function()
		-- crumpled crystal filling
		Kit.frustum(m, at, 6, 0.56 * s, 0.62 * s, 0.34 * s, 0.76 * s, T, function(i) return if i % 2 == 0 then hex("F2F4FF") else hex("D8DCF4") end)
		Kit.frustum(m, at, 6, 0.36 * s, 0.74 * s, 0, 0.80 * s, T, hex("FFFFFF"))
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2 + 0.3
			local c = V(math.cos(a) * 0.40 * s, 0.66 * s, math.sin(a) * 0.40 * s)
			local d = V(math.cos(a), 0, math.sin(a))
			local side = V(-math.sin(a), 0, math.cos(a))
			Kit.triangle(m, c + side * (0.17 * s), c - side * (0.17 * s), c + d * (0.12 * s) + V(0, (0.09 + 0.05 * (i % 2)) * s, 0), T, hex("E6E9FF"))
		end
	end)
	group("star", function()
		for i = 0, N - 1 do
			local a = (i + 0.5) / N * math.pi * 2 + math.pi / 8
			local y = (0.27 + 0.10 * (i % 2)) * s
			local r = 0.535 * s
			local cf = CFrame.lookAt(V(math.cos(a) * r, y, math.sin(a) * r), V(math.cos(a) * 3 * s, y, math.sin(a) * 3 * s))
			local k = 0.075 * s
			for _, q in { { V(0, k, 0), V(k * 0.3, 0, 0), V(-k * 0.3, 0, 0) }, { V(0, -k, 0), V(k * 0.3, 0, 0), V(-k * 0.3, 0, 0) }, { V(k, 0, 0), V(0, k * 0.3, 0), V(0, -k * 0.3, 0) }, { V(-k, 0, 0), V(0, k * 0.3, 0), V(0, -k * 0.3, 0) } } do
				Kit.triangle(m, cf * q[1], cf * q[2], cf * q[3], 0.02 * s, hex("FBE58A"))
			end
		end
	end)
	-- the thin black outline seen around the item in the recording
	local h = Instance.new("Highlight")
	h.Name = "Outline"
	h.FillTransparency = 1
	h.OutlineColor = Color3.new(0, 0, 0)
	h.OutlineTransparency = 0
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = m
	h.Parent = m
	self.outline = h
	return self
end

-- The large container of the reveal: an eight-sided pot whose colours run round it in
-- smooth vertical bands, heaped with crumpled crystal. `size` is the width of the rim.
function Vessel.newCloseUp(parent: any, size: number, name: string)
	local self = setmetatable({ scale = size, parts = {}, bands = true, orbit = {} }, Vessel)
	local m = Kit.model(name, parent)
	self.model = m
	local r = size / 2 / math.cos(math.pi / 8)
	local BANDS = 6 -- strips to a facet
	local function corner(i: number, radius: number, y: number): Vector3
		local a = i / 8 * math.pi * 2 + math.pi / 8
		return V(math.cos(a) * radius, y, math.sin(a) * radius)
	end
	local function take(kind: string, turn: number, before: number)
		local all = m:GetChildren()
		for i = before + 1, #all do
			table.insert(self.parts, { part = all[i], offset = all[i].CFrame, kind = kind, turn = turn, base = all[i].Color })
		end
	end
	-- radii are shares of the rim's, heights shares of its width
	local function wall(r0: number, y0: number, r1: number, y1: number)
		for f = 0, 7 do
			local a0, a1 = corner(f, r * r0, y0 * size), corner(f + 1, r * r0, y0 * size)
			local b0, b1 = corner(f, r * r1, y1 * size), corner(f + 1, r * r1, y1 * size)
			for q = 0, BANDS - 1 do
				local u0, u1 = q / BANDS, (q + 1) / BANDS
				local before = #m:GetChildren()
				Kit.quad(m, a0:Lerp(a1, u0), a0:Lerp(a1, u1), b0:Lerp(b1, u1), b0:Lerp(b1, u0), 0.02 * size, Color3.new(1, 1, 1))
				take("body", (f + (q + 0.5) / BANDS) / 8, before)
			end
		end
	end
	wall(0.66, 0, 0.68, 0.07)
	wall(0.66, 0.07, 0.9, 0.44)
	wall(0.97, 0.42, 1, 0.55)
	local before = #m:GetChildren()
	Kit.frustum(m, CFrame.new(), 8, r * 0.88, 0.545 * size, r * 0.99, 0.55 * size, 0.02 * size, Color3.new(1, 1, 1), nil, math.pi / 8)
	take("lip", 0, before)
	-- the heap: three uneven rings of shards and a tip
	local rng = Random.new(31)
	local levels = { { 0.9, 0.5 }, { 0.84, 0.66 }, { 0.56, 0.78 }, { 0.3, 0.86 } }
	local N = 9
	local pts = {}
	for l, q in levels do
		pts[l] = {}
		for i = 0, N - 1 do
			local a = (i + (l % 2) * 0.5) / N * math.pi * 2
			local rr = r * q[1] * (if l == 1 then 1 else rng:NextNumber(0.84, 1.1))
			pts[l][i] = V(math.cos(a) * rr, (q[2] + (if l == 1 then 0 else rng:NextNumber(-0.05, 0.05))) * size, math.sin(a) * rr)
		end
	end
	local tip = V(0.03, 0.9, 0) * size
	for i = 0, N - 1 do
		local j = (i + 1) % N
		for l = 1, 4 do
			before = #m:GetChildren()
			local a, b = pts[l][i], pts[l][j]
			if l == 4 then
				Kit.triangle(m, a, b, tip, 0.012 * size, Color3.new(1, 1, 1), nil, 0.12)
			else
				local up = if l % 2 == 1 then i else j
				Kit.triangle(m, a, b, pts[l + 1][up], 0.012 * size, Color3.new(1, 1, 1), nil, 0.12)
				Kit.triangle(m, pts[l + 1][i], pts[l + 1][j], if l % 2 == 1 then b else a, 0.012 * size, Color3.new(1, 1, 1), nil, 0.12)
			end
			take("fill", (i + l * 0.35) / N, before)
		end
	end
	-- small four-point stars on the facets
	for f = 0, 7 do
		local y = (0.2 + 0.05 * (f % 2)) * size
		local c = (corner(f, r * 0.79, y) + corner(f + 1, r * 0.79, y)) / 2
		local cf = CFrame.lookAt(c * V(1.02, 1, 1.02), c * V(3, 1, 3)) * CFrame.Angles(0, 0, 0.3 * (f % 3 - 1))
		local k = 0.034 * size
		before = #m:GetChildren()
		for s = -1, 1, 2 do
			Kit.triangle(m, cf * V(0, k * s, 0), cf * V(k * 0.32, 0, 0), cf * V(-k * 0.32, 0, 0), 0.006 * size, Color3.new(1, 1, 1))
			Kit.triangle(m, cf * V(k * s, 0, 0), cf * V(0, k * 0.32, 0), cf * V(0, -k * 0.32, 0), 0.006 * size, Color3.new(1, 1, 1))
		end
		take("star", f / 8, before)
	end
	-- a crescent and two chips circling the heap
	before = #m:GetChildren()
	for i = 0, 7 do
		local a = math.rad(50 + i * 37)
		Kit.block(m, CFrame.Angles(0, 0, a) * CFrame.new(0.052 * size, 0, 0), V((0.012 + 0.026 * math.sin((i + 0.5) / 8 * math.pi)) * size, 0.04 * size, 0.014 * size), Color3.new(1, 1, 1))
	end
	take("moon", 0, before)
	for n = 1, 2 do
		before = #m:GetChildren()
		Kit.block(m, CFrame.Angles(0, 0, 0.2 * n), V(0.045, 0.062, 0.012) * size, Color3.new(1, 1, 1))
		take("chip" .. n, 0, before)
	end
	local h = Instance.new("Highlight")
	h.Name = "Outline"
	h.FillTransparency = 1
	h.OutlineColor = Color3.new(0, 0, 0)
	h.OutlineTransparency = 0
	h.DepthMode = Enum.HighlightDepthMode.Occluded
	h.Adornee = m
	h.Parent = m
	self.outline = h
	return self
end

-- broad fields of yellow, cyan and magenta round the pot; red and blue pass quickly
local WHEEL = { { 0, 62 }, { 0.2, 64 }, { 0.29, 118 }, { 0.36, 126 }, { 0.44, 178 }, { 0.58, 182 }, { 0.67, 240 }, { 0.71, 246 }, { 0.78, 298 }, { 0.92, 302 }, { 0.965, 356 }, { 1, 422 } }
local function band(x: number): number
	x %= 1
	for i = 2, #WHEEL do
		if x <= WHEEL[i][1] then
			local a, b = WHEEL[i - 1], WHEEL[i]
			return (a[2] + (b[2] - a[2]) * (x - a[1]) / (b[1] - a[1])) / 360 % 1
		end
	end
	return 60 / 360
end
function Vessel:placeCloseUp(cf: CFrame, phase: number, parts: any, cfs: any)
	local s = self.scale
	local spin = phase * 2.1
	local at = {
		moon = CFrame.Angles(0, spin, 0) * CFrame.new(0.47 * s, 0.86 * s, 0) * CFrame.Angles(0, -spin * 2.3, 0.5),
		chip1 = CFrame.Angles(0, spin + 2.6, 0) * CFrame.new(0.56 * s, 0.64 * s, 0) * CFrame.Angles(0, spin * 2, 0.3),
		chip2 = CFrame.Angles(0, spin + 4.3, 0) * CFrame.new(0.5 * s, 0.76 * s, 0) * CFrame.Angles(0.4, spin * 1.7, 0),
	}
	for _, p in self.parts do
		table.insert(parts, p.part)
		table.insert(cfs, if at[p.kind] then cf * at[p.kind] * p.offset else cf * p.offset)
		local c
		if p.kind == "body" then
			-- two runs of colour round the pot, so it jumps at two of the edges
			c = Color3.fromHSV(band((p.turn * 2 % 1) * 0.55 + phase), 0.8, 0.97)
		elseif p.kind == "fill" then
			c = Color3.fromHSV(band((p.turn * 2 % 1) * 0.55 + phase + 0.03), 0.6, 1)
		elseif p.kind == "star" then
			c = Color3.fromHSV(band(p.turn + phase + 0.5), 0.35, 1)
		else
			c = Color3.fromHSV(band(phase + 0.3), 0.85, 0.95)
		end
		p.part.Color = c
	end
end

-- Appends to a BulkMoveTo batch.
function Vessel:place(cf: CFrame, parts: any, cfs: any)
	for _, p in self.parts do
		table.insert(parts, p.part)
		table.insert(cfs, cf * p.offset)
	end
end
function Vessel:setVisible(v: boolean)
	if self.visible ~= v then
		self.visible = v
		for _, p in self.parts do
			p.part.Transparency = if not v then 1 elseif self.bands and p.kind == "fill" then 0.12 else 0
		end
		self.outline.Enabled = v
	end
end
-- Straight diagonal bands, for the moment it swings round open end first.
function Vessel:setBands(phase: number)
	for _, p in self.parts do
		local o = p.offset.Position / self.scale
		p.part.Color = Color3.fromHSV((o.X * 0.55 + o.Z * 0.5 + phase) % 1, if p.kind == "fill" then 0.75 else 0.85, 1)
	end
end
-- nil restores the purple and gold; a number is the phase of the rainbow.
function Vessel:setRainbow(phase: number?)
	for _, p in self.parts do
		if phase == nil then
			p.part.Color = p.base
			p.part.Material = Enum.Material.SmoothPlastic
		else
			local o = p.offset.Position
			local a = math.atan2(o.Z, o.X) / (math.pi * 2)
			local hue = (a * 1.6 + phase + o.Y / self.scale * 0.18) % 1
			local sat = if p.kind == "fill" then 0.55 elseif p.kind == "star" then 0.1 else 0.94
			p.part.Color = Color3.fromHSV(hue, sat, 1)
		end
	end
end

return Vessel
