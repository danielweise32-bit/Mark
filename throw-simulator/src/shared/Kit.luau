-- Part-building helpers. Everything in the scene is a plain Part or WedgePart: there are
-- no meshes or images to upload.
local Config = require(script.Parent.Config)
local Kit = {}

local function prepare(p: any)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end
-- A parent is an Instance, or a table with a `put` method that decides where a part goes and
-- whether you can bump into it (see Chunks).
local function put(parent: any, p: any, cf: CFrame, size: Vector3, material: any?)
	if typeof(parent) == "table" then
		parent:put(p, cf, size, material)
	else
		p.Parent = parent
	end
end
local blockTemplate = prepare(Instance.new("Part"))
local wedgeTemplate = prepare(Instance.new("WedgePart"))
Kit.wedgeTemplate = wedgeTemplate

local function scaleColor(c: Color3, k: number): Color3
	return Color3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1))
end
Kit.scale = scaleColor
-- "This is the colour I want to see on an upward / sideways face."
function Kit.top(c: Color3): Color3
	return scaleColor(c, 1 / Config.LIGHT.TopFactor)
end
function Kit.side(c: Color3): Color3
	return scaleColor(c, 1 / Config.LIGHT.SideFactor)
end
function Kit.hex(h: string): Color3
	return Color3.fromHex(h)
end

function Kit.block(parent: any, cf: any, size: Vector3, color: Color3, material: any?, transparency: number?): any
	local p = blockTemplate:Clone()
	cf = if typeof(cf) == "Vector3" then CFrame.new(cf) else cf
	p.Size = size
	p.CFrame = cf
	p.Color = color
	if material then
		p.Material = material
	end
	if transparency then
		p.Transparency = transparency
	end
	put(parent, p, cf, size, material)
	return p
end
-- Axis-aligned box from its low corner to its high corner.
function Kit.box(parent: any, x0: number, y0: number, z0: number, x1: number, y1: number, z1: number, color: Color3, material: any?, transparency: number?): any
	return Kit.block(parent, CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), Vector3.new(math.abs(x1 - x0), math.abs(y1 - y0), math.abs(z1 - z0)), color, material, transparency)
end
function Kit.neon(parent: any, cf: any, size: Vector3, color: Color3, transparency: number?): any
	return Kit.block(parent, cf, size, color, Enum.Material.Neon, transparency)
end
function Kit.ball(parent: any, pos: Vector3, diameter: number, color: Color3, material: any?, transparency: number?): any
	local p = Kit.block(parent, CFrame.new(pos), Vector3.new(diameter, diameter, diameter), color, material, transparency)
	p.Shape = Enum.PartType.Ball
	return p
end
-- Cylinder along the local X axis, as in Roblox.
function Kit.cylinder(parent: any, cf: CFrame, length: number, diameter: number, color: Color3, material: any?, transparency: number?): any
	local p = Kit.block(parent, cf, Vector3.new(length, diameter, diameter), color, material, transparency)
	p.Shape = Enum.PartType.Cylinder
	return p
end
-- Upright cylinder standing on `base`.
function Kit.post(parent: any, base: Vector3, height: number, diameter: number, color: Color3, material: any?): any
	return Kit.cylinder(parent, CFrame.new(base + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2), height, diameter, color, material)
end
function Kit.wedge(parent: any, cf: CFrame, size: Vector3, color: Color3, material: any?, transparency: number?): any
	local p = wedgeTemplate:Clone()
	p.Size = size
	p.CFrame = cf
	p.Color = color
	if material then
		p.Material = material
	end
	if transparency then
		p.Transparency = transparency
	end
	put(parent, p, cf, size, material)
	return p
end

-- A triangle of the given thickness, made from the usual pair of wedges.
function Kit.triangle(parent: any, a: Vector3, b: Vector3, c: Vector3, thickness: number, color: Color3, material: any?, transparency: number?)
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then
		c, a = a, c
	elseif acd > bcd and acd > abd then
		a, b = b, a
	end
	ab, ac, bc = b - a, c - a, c - b
	local cross = ac:Cross(ab)
	if cross.Magnitude < 1e-5 then
		return
	end
	local right = cross.Unit
	local up = bc:Cross(right).Unit
	local back = bc.Unit
	local height = math.abs(ab:Dot(up))
	local d1, d2 = math.abs(ab:Dot(back)), math.abs(ac:Dot(back))
	if d1 > 1e-3 then
		Kit.wedge(parent, CFrame.fromMatrix((a + b) / 2, right, up, back), Vector3.new(thickness, height, d1), color, material, transparency)
	end
	if d2 > 1e-3 then
		Kit.wedge(parent, CFrame.fromMatrix((a + c) / 2, -right, up, -back), Vector3.new(thickness, height, d2), color, material, transparency)
	end
end
-- Flat quad from four corners in order.
function Kit.quad(parent: any, a: Vector3, b: Vector3, c: Vector3, d: Vector3, thickness: number, color: Color3, material: any?, transparency: number?)
	Kit.triangle(parent, a, b, c, thickness, color, material, transparency)
	Kit.triangle(parent, a, c, d, thickness, color, material, transparency)
end
-- Faceted cone or frustum: n sides, radius r0 at y0 and r1 at y1, optionally capped.
function Kit.frustum(parent: any, cf: CFrame, n: number, r0: number, y0: number, r1: number, y1: number, thickness: number, colorAt: any, material: any?, twist: number?)
	local function pt(i: number, r: number, y: number): Vector3
		local a = (i / n) * math.pi * 2 + (twist or 0)
		return cf * Vector3.new(math.cos(a) * r, y, math.sin(a) * r)
	end
	for i = 0, n - 1 do
		local color = if type(colorAt) == "function" then colorAt(i) else colorAt
		local a, b, c, d = pt(i, r0, y0), pt(i + 1, r0, y0), pt(i + 1, r1, y1), pt(i, r1, y1)
		if r1 < 1e-3 then
			Kit.triangle(parent, a, b, c, thickness, color, material)
		elseif r0 < 1e-3 then
			Kit.triangle(parent, a, c, d, thickness, color, material)
		else
			Kit.quad(parent, a, b, c, d, thickness, color, material)
		end
	end
end
-- Cheaper ring for steep sides: one tilted block per facet instead of four wedges.
function Kit.ring(parent: any, cf: CFrame, n: number, r0: number, y0: number, r1: number, y1: number, thickness: number, colorAt: any, material: any?)
	local w = 2 * math.max(r0, r1) * math.tan(math.pi / n)
	local h = math.sqrt((r1 - r0) ^ 2 + (y1 - y0) ^ 2)
	local tilt = math.atan2(r1 - r0, y1 - y0)
	for i = 0, n - 1 do
		local a = (i + 0.5) / n * math.pi * 2
		Kit.block(parent, cf * CFrame.Angles(0, a, 0) * CFrame.new(0, (y0 + y1) / 2, (r0 + r1) / 2 - thickness / 2) * CFrame.Angles(tilt, 0, 0), Vector3.new(w, h, thickness), if type(colorAt) == "function" then colorAt(i) else colorAt, material)
	end
end
-- Cone solid enough to read from any side: stacked square or round slabs.
function Kit.steppedCone(parent: any, base: Vector3, height: number, width: number, steps: number, color: Color3, topColor: Color3?)
	for i = 0, steps - 1 do
		local k = 1 - i / steps
		local w = math.max(width * k, width * 0.12)
		Kit.block(parent, base + Vector3.new(0, height * (i + 0.5) / steps, 0), Vector3.new(w, height / steps, w), if topColor then color:Lerp(topColor, i / steps) else color)
	end
end

function Kit.model(name: string, parent: any?): any
	local m = Instance.new("Model")
	m.Name = name
	if parent then
		m.Parent = parent
	end
	return m
end
function Kit.folder(name: string, parent: any?): any
	local f = Instance.new("Folder")
	f.Name = name
	if parent then
		f.Parent = parent
	end
	return f
end

return Kit
