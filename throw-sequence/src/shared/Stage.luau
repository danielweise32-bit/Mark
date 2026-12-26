-- Part builder working in its own coordinates: the same drawing code is used for the
-- full-size palace at the end of the trench and for the scale model in the reveal shots.
local Kit = require(script.Parent.Kit)
local V = Vector3.new
local Stage = {}
Stage.__index = Stage

function Stage.new(parent: any, origin: CFrame, scale: number)
	return setmetatable({ parent = parent, origin = origin, scale = scale }, Stage)
end
-- Same scale, another folder and/or a local offset.
function Stage:sub(parent: any?, cf: CFrame?)
	return setmetatable({ parent = parent or self.parent, origin = if cf then self:cf(cf) else self.origin, scale = self.scale }, Stage)
end
function Stage:cf(cf: CFrame): CFrame
	return self.origin * (cf.Rotation + cf.Position * self.scale)
end
function Stage:point(p: Vector3): Vector3
	return self.origin * (p * self.scale)
end
function Stage:block(cf: any, size: Vector3, color: Color3, material: any?, transparency: number?): any
	return Kit.block(self.parent, self:cf(if typeof(cf) == "Vector3" then CFrame.new(cf) else cf), size * self.scale, color, material, transparency)
end
function Stage:box(x0: number, y0: number, z0: number, x1: number, y1: number, z1: number, color: Color3, material: any?, transparency: number?): any
	return self:block(V((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), V(math.abs(x1 - x0), math.abs(y1 - y0), math.abs(z1 - z0)), color, material, transparency)
end
-- Standing box: base centre, width, height, depth.
function Stage:at(b: Vector3, w: number, h: number, d: number, color: Color3, material: any?): any
	return self:block(b + V(0, h / 2, 0), V(w, h, d), color, material)
end
function Stage:post(b: Vector3, h: number, d: number, color: Color3, material: any?): any
	return Kit.post(self.parent, self:point(b), h * self.scale, d * self.scale, color, material)
end
-- Disc whose flat faces look along local X.
function Stage:disc(cf: CFrame, length: number, diameter: number, color: Color3, material: any?): any
	return Kit.cylinder(self.parent, self:cf(cf), length * self.scale, diameter * self.scale, color, material)
end
function Stage:ball(p: Vector3, d: number, color: Color3, material: any?): any
	return Kit.ball(self.parent, self:point(p), d * self.scale, color, material)
end
function Stage:limb(a: Vector3, b: Vector3, w: number, color: Color3, material: any?): any
	local pa, pb = self:point(a), self:point(b)
	local d = pb - pa
	local up = if math.abs(d.Unit.Y) > 0.95 then V(1, 0, 0) else V(0, 1, 0)
	return Kit.block(self.parent, CFrame.lookAt((pa + pb) / 2, pb, up), V(w * self.scale, w * self.scale, d.Magnitude), color, material)
end
function Stage:tri(a: Vector3, b: Vector3, c: Vector3, t: number, color: Color3, material: any?)
	Kit.triangle(self.parent, self:point(a), self:point(b), self:point(c), t * self.scale, color, material)
end
-- Pointed roof with n faces.
function Stage:cone(b: Vector3, r: number, h: number, n: number, colorAt: any)
	Kit.frustum(self.parent, self.origin * CFrame.new(b * self.scale), n, r * self.scale, 0, 0, h * self.scale, 0.3 * self.scale, colorAt)
end
function Stage:ring(b: Vector3, n: number, r0: number, y0: number, r1: number, y1: number, t: number, colorAt: any)
	local k = self.scale
	Kit.ring(self.parent, self.origin * CFrame.new(b * k), n, r0 * k, y0 * k, r1 * k, y1 * k, t * k, colorAt)
end
return Stage
