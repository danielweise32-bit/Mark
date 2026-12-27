-- A strict, headless stand-in for the parts of the Roblox engine this project touches.
-- Every class, property, enum item and property type is checked against Roblox's own
-- reflection data (reflection.luau), so a typo that would throw in Studio throws here too.
-- It does not try to be Roblox: rendering is handed to preview/render.js as a change list.

local FONT = FONT_METRICS -- injected by compose.js
local R = {}

local function newType(name)
	local mt = { __type = name }
	return mt
end
local rawtypeof = typeof
local function typeOf(v)
	if type(v) == "table" then
		local mt = getmetatable(v)
		if mt and mt.__type then
			return mt.__type
		end
	end
	return rawtypeof(v)
end
R.typeof = typeOf

---------------------------------------------------------------- Vector2 / Vector3
local V2 = newType("Vector2")
local Vector2 = {}
function Vector2.new(x, y)
	return setmetatable({ X = x or 0, Y = y or 0 }, V2)
end
V2.__index = function(s, k)
	if k == "Magnitude" then
		return math.sqrt(s.X * s.X + s.Y * s.Y)
	elseif k == "Unit" then
		local m = math.sqrt(s.X * s.X + s.Y * s.Y)
		return Vector2.new(s.X / m, s.Y / m)
	elseif k == "Lerp" then
		return function(a, b, t)
			return Vector2.new(a.X + (b.X - a.X) * t, a.Y + (b.Y - a.Y) * t)
		end
	end
	error(tostring(k) .. " is not a valid member of Vector2", 2)
end
V2.__add = function(a, b) return Vector2.new(a.X + b.X, a.Y + b.Y) end
V2.__sub = function(a, b) return Vector2.new(a.X - b.X, a.Y - b.Y) end
V2.__mul = function(a, b)
	if type(a) == "number" then return Vector2.new(a * b.X, a * b.Y) end
	if type(b) == "number" then return Vector2.new(a.X * b, a.Y * b) end
	return Vector2.new(a.X * b.X, a.Y * b.Y)
end
V2.__div = function(a, b)
	if type(b) == "number" then return Vector2.new(a.X / b, a.Y / b) end
	return Vector2.new(a.X / b.X, a.Y / b.Y)
end
V2.__unm = function(a) return Vector2.new(-a.X, -a.Y) end
V2.__eq = function(a, b) return a.X == b.X and a.Y == b.Y end
Vector2.zero = Vector2.new(0, 0)
Vector2.one = Vector2.new(1, 1)
R.Vector2 = Vector2

local V3 = newType("Vector3")
local Vector3 = {}
local function v3(x, y, z)
	return setmetatable({ X = x, Y = y, Z = z }, V3)
end
function Vector3.new(x, y, z)
	return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, V3)
end
local V3m = {
	Dot = function(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end,
	Cross = function(a, b)
		return v3(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X)
	end,
	Lerp = function(a, b, t)
		return v3(a.X + (b.X - a.X) * t, a.Y + (b.Y - a.Y) * t, a.Z + (b.Z - a.Z) * t)
	end,
}
V3.__index = function(s, k)
	local m = V3m[k]
	if m then return m end
	if k == "Magnitude" then
		return math.sqrt(s.X * s.X + s.Y * s.Y + s.Z * s.Z)
	elseif k == "Unit" then
		local l = math.sqrt(s.X * s.X + s.Y * s.Y + s.Z * s.Z)
		return v3(s.X / l, s.Y / l, s.Z / l)
	end
	error(tostring(k) .. " is not a valid member of Vector3", 2)
end
V3.__add = function(a, b) return v3(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V3.__sub = function(a, b) return v3(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V3.__mul = function(a, b)
	if type(a) == "number" then return v3(a * b.X, a * b.Y, a * b.Z) end
	if type(b) == "number" then return v3(a.X * b, a.Y * b, a.Z * b) end
	return v3(a.X * b.X, a.Y * b.Y, a.Z * b.Z)
end
V3.__div = function(a, b)
	if type(b) == "number" then return v3(a.X / b, a.Y / b, a.Z / b) end
	return v3(a.X / b.X, a.Y / b.Y, a.Z / b.Z)
end
V3.__unm = function(a) return v3(-a.X, -a.Y, -a.Z) end
V3.__eq = function(a, b) return a.X == b.X and a.Y == b.Y and a.Z == b.Z end
V3.__tostring = function(a) return string.format("%g, %g, %g", a.X, a.Y, a.Z) end
Vector3.zero = v3(0, 0, 0)
Vector3.one = v3(1, 1, 1)
Vector3.xAxis = v3(1, 0, 0)
Vector3.yAxis = v3(0, 1, 0)
Vector3.zAxis = v3(0, 0, 1)
R.Vector3 = Vector3

---------------------------------------------------------------- CFrame
local CF = newType("CFrame")
local CFrame = {}
-- fields: x y z, r00 r01 r02 r10 r11 r12 r20 r21 r22
local function cf(x, y, z, a, b, c, d, e, f, g, h, i)
	return setmetatable({ x, y, z, a, b, c, d, e, f, g, h, i }, CF)
end
local function fromLook(px, py, pz, lx, ly, lz, up)
	-- LookVector is -Z
	local m = math.sqrt(lx * lx + ly * ly + lz * lz)
	if m < 1e-9 then return cf(px, py, pz, 1, 0, 0, 0, 1, 0, 0, 0, 1) end
	local bx, by, bz = -lx / m, -ly / m, -lz / m
	local ux, uy, uz = 0, 1, 0
	if up then ux, uy, uz = up.X, up.Y, up.Z end
	local rx, ry, rz = uy * bz - uz * by, uz * bx - ux * bz, ux * by - uy * bx
	local rm = math.sqrt(rx * rx + ry * ry + rz * rz)
	if rm < 1e-6 then
		rx, ry, rz = 1, 0, 0
		rm = 1
	end
	rx, ry, rz = rx / rm, ry / rm, rz / rm
	local yx, yy, yz = by * rz - bz * ry, bz * rx - bx * rz, bx * ry - by * rx
	return cf(px, py, pz, rx, yx, bx, ry, yy, by, rz, yz, bz)
end
function CFrame.new(a, b, c, ...)
	if a == nil then return cf(0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) end
	if typeOf(a) == "Vector3" then
		if b ~= nil then return fromLook(a.X, a.Y, a.Z, b.X - a.X, b.Y - a.Y, b.Z - a.Z) end
		return cf(a.X, a.Y, a.Z, 1, 0, 0, 0, 1, 0, 0, 0, 1)
	end
	local n = select("#", ...)
	if n == 9 then return cf(a, b, c, ...) end
	assert(n == 0, "bad CFrame.new arguments")
	return cf(a, b, c, 1, 0, 0, 0, 1, 0, 0, 0, 1)
end
CFrame.identity = CFrame.new()
local function mul(p, q)
	return cf(
		p[1] + p[4] * q[1] + p[5] * q[2] + p[6] * q[3],
		p[2] + p[7] * q[1] + p[8] * q[2] + p[9] * q[3],
		p[3] + p[10] * q[1] + p[11] * q[2] + p[12] * q[3],
		p[4] * q[4] + p[5] * q[7] + p[6] * q[10], p[4] * q[5] + p[5] * q[8] + p[6] * q[11], p[4] * q[6] + p[5] * q[9] + p[6] * q[12],
		p[7] * q[4] + p[8] * q[7] + p[9] * q[10], p[7] * q[5] + p[8] * q[8] + p[9] * q[11], p[7] * q[6] + p[8] * q[9] + p[9] * q[12],
		p[10] * q[4] + p[11] * q[7] + p[12] * q[10], p[10] * q[5] + p[11] * q[8] + p[12] * q[11], p[10] * q[6] + p[11] * q[9] + p[12] * q[12]
	)
end
local function rotX(t) local c, s = math.cos(t), math.sin(t) return cf(0, 0, 0, 1, 0, 0, 0, c, -s, 0, s, c) end
local function rotY(t) local c, s = math.cos(t), math.sin(t) return cf(0, 0, 0, c, 0, s, 0, 1, 0, -s, 0, c) end
local function rotZ(t) local c, s = math.cos(t), math.sin(t) return cf(0, 0, 0, c, -s, 0, s, c, 0, 0, 0, 1) end
function CFrame.Angles(x, y, z) return mul(mul(rotX(x), rotY(y)), rotZ(z)) end
CFrame.fromEulerAnglesXYZ = CFrame.Angles
function CFrame.fromEulerAnglesYXZ(x, y, z) return mul(mul(rotY(y), rotX(x)), rotZ(z)) end
CFrame.fromOrientation = CFrame.fromEulerAnglesYXZ
function CFrame.lookAt(a, b, up) return fromLook(a.X, a.Y, a.Z, b.X - a.X, b.Y - a.Y, b.Z - a.Z, up) end
function CFrame.lookAlong(a, d, up) return fromLook(a.X, a.Y, a.Z, d.X, d.Y, d.Z, up) end
function CFrame.fromAxisAngle(ax, t)
	local u = ax.Unit
	local c, s, o = math.cos(t), math.sin(t), 1 - math.cos(t)
	local x, y, z = u.X, u.Y, u.Z
	return cf(0, 0, 0, c + x * x * o, x * y * o - z * s, x * z * o + y * s, y * x * o + z * s, c + y * y * o, y * z * o - x * s, z * x * o - y * s, z * y * o + x * s, c + z * z * o)
end
function CFrame.fromMatrix(p, a, b, c)
	c = c or a:Cross(b).Unit
	return cf(p.X, p.Y, p.Z, a.X, b.X, c.X, a.Y, b.Y, c.Y, a.Z, b.Z, c.Z)
end
local function toQuat(m)
	local t = m[4] + m[8] + m[12]
	if t > 0 then
		local s = math.sqrt(t + 1) * 2
		return s / 4, (m[11] - m[9]) / s, (m[6] - m[10]) / s, (m[7] - m[5]) / s
	elseif m[4] > m[8] and m[4] > m[12] then
		local s = math.sqrt(1 + m[4] - m[8] - m[12]) * 2
		return (m[11] - m[9]) / s, s / 4, (m[5] + m[7]) / s, (m[6] + m[10]) / s
	elseif m[8] > m[12] then
		local s = math.sqrt(1 + m[8] - m[4] - m[12]) * 2
		return (m[6] - m[10]) / s, (m[5] + m[7]) / s, s / 4, (m[9] + m[11]) / s
	end
	local s = math.sqrt(1 + m[12] - m[4] - m[8]) * 2
	return (m[7] - m[5]) / s, (m[6] + m[10]) / s, (m[9] + m[11]) / s, s / 4
end
local function fromQuat(x, y, z, w, i, j, k)
	return cf(x, y, z, 1 - 2 * (j * j + k * k), 2 * (i * j - k * w), 2 * (i * k + j * w), 2 * (i * j + k * w), 1 - 2 * (i * i + k * k), 2 * (j * k - i * w), 2 * (i * k - j * w), 2 * (j * k + i * w), 1 - 2 * (i * i + j * j))
end
local CFm = {}
function CFm.Inverse(m)
	local x, y, z = m[1], m[2], m[3]
	return cf(-(m[4] * x + m[7] * y + m[10] * z), -(m[5] * x + m[8] * y + m[11] * z), -(m[6] * x + m[9] * y + m[12] * z), m[4], m[7], m[10], m[5], m[8], m[11], m[6], m[9], m[12])
end
function CFm.ToWorldSpace(a, b) return mul(a, b) end
function CFm.ToObjectSpace(a, b) return mul(CFm.Inverse(a), b) end
function CFm.PointToWorldSpace(a, v) return a * v end
function CFm.PointToObjectSpace(a, v) return CFm.Inverse(a) * v end
function CFm.VectorToWorldSpace(m, v)
	return v3(m[4] * v.X + m[5] * v.Y + m[6] * v.Z, m[7] * v.X + m[8] * v.Y + m[9] * v.Z, m[10] * v.X + m[11] * v.Y + m[12] * v.Z)
end
function CFm.VectorToObjectSpace(m, v) return CFm.VectorToWorldSpace(CFm.Inverse(m), v) end
function CFm.GetComponents(m) return table.unpack(m, 1, 12) end
function CFm.Lerp(a, b, t)
	local w1, x1, y1, z1 = toQuat(a)
	local w2, x2, y2, z2 = toQuat(b)
	local d = w1 * w2 + x1 * x2 + y1 * y2 + z1 * z2
	if d < 0 then w2, x2, y2, z2, d = -w2, -x2, -y2, -z2, -d end
	local s1, s2 = 1 - t, t
	if d < 0.9995 then
		local th = math.acos(d)
		local s = math.sin(th)
		s1, s2 = math.sin((1 - t) * th) / s, math.sin(t * th) / s
	end
	local w, x, y, z = w1 * s1 + w2 * s2, x1 * s1 + x2 * s2, y1 * s1 + y2 * s2, z1 * s1 + z2 * s2
	local n = math.sqrt(w * w + x * x + y * y + z * z)
	return fromQuat(a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t, w / n, x / n, y / n, z / n)
end
CF.__index = function(m, k)
	local f = CFm[k]
	if f then return f end
	if k == "Position" then return v3(m[1], m[2], m[3])
	elseif k == "X" then return m[1]
	elseif k == "Y" then return m[2]
	elseif k == "Z" then return m[3]
	elseif k == "LookVector" then return v3(-m[6], -m[9], -m[12])
	elseif k == "RightVector" or k == "XVector" then return v3(m[4], m[7], m[10])
	elseif k == "UpVector" or k == "YVector" then return v3(m[5], m[8], m[11])
	elseif k == "ZVector" then return v3(m[6], m[9], m[12])
	elseif k == "Rotation" then return cf(0, 0, 0, table.unpack(m, 4, 12)) end
	error(tostring(k) .. " is not a valid member of CFrame", 2)
end
CF.__mul = function(a, b)
	if getmetatable(b) == V3 then
		return v3(a[1] + a[4] * b.X + a[5] * b.Y + a[6] * b.Z, a[2] + a[7] * b.X + a[8] * b.Y + a[9] * b.Z, a[3] + a[10] * b.X + a[11] * b.Y + a[12] * b.Z)
	end
	return mul(a, b)
end
CF.__add = function(a, b) return cf(a[1] + b.X, a[2] + b.Y, a[3] + b.Z, table.unpack(a, 4, 12)) end
CF.__sub = function(a, b) return cf(a[1] - b.X, a[2] - b.Y, a[3] - b.Z, table.unpack(a, 4, 12)) end
CF.__eq = function(a, b)
	for i = 1, 12 do if a[i] ~= b[i] then return false end end
	return true
end
R.CFrame = CFrame

---------------------------------------------------------------- Color, UDim, sequences
local C3 = newType("Color3")
local Color3 = {}
function Color3.new(r, g, b) return setmetatable({ R = r or 0, G = g or 0, B = b or 0 }, C3) end
function Color3.fromRGB(r, g, b) return Color3.new((r or 0) / 255, (g or 0) / 255, (b or 0) / 255) end
function Color3.fromHex(h)
	h = string.gsub(h, "#", "")
	return Color3.fromRGB(tonumber(string.sub(h, 1, 2), 16), tonumber(string.sub(h, 3, 4), 16), tonumber(string.sub(h, 5, 6), 16))
end
function Color3.fromHSV(h, s, v)
	local i = math.floor(h * 6)
	local f = h * 6 - i
	local p, q, t = v * (1 - s), v * (1 - f * s), v * (1 - (1 - f) * s)
	i = i % 6
	if i == 0 then return Color3.new(v, t, p) elseif i == 1 then return Color3.new(q, v, p) elseif i == 2 then return Color3.new(p, v, t)
	elseif i == 3 then return Color3.new(p, q, v) elseif i == 4 then return Color3.new(t, p, v) end
	return Color3.new(v, p, q)
end
local C3m = {
	Lerp = function(a, b, t) return Color3.new(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t) end,
	ToHSV = function(c)
		local mx, mn = math.max(c.R, c.G, c.B), math.min(c.R, c.G, c.B)
		local d, h = mx - mn, 0
		if d > 0 then
			if mx == c.R then h = ((c.G - c.B) / d) % 6 elseif mx == c.G then h = (c.B - c.R) / d + 2 else h = (c.R - c.G) / d + 4 end
		end
		return h / 6, if mx == 0 then 0 else d / mx, mx
	end,
}
C3.__index = function(_, k)
	return C3m[k] or error(tostring(k) .. " is not a valid member of Color3", 2)
end
C3.__eq = function(a, b) return a.R == b.R and a.G == b.G and a.B == b.B end
R.Color3 = Color3

local UDm = newType("UDim")
local UDim = { new = function(s, o) return setmetatable({ Scale = s or 0, Offset = o or 0 }, UDm) end }
UDm.__eq = function(a, b) return a.Scale == b.Scale and a.Offset == b.Offset end
R.UDim = UDim
local UD2 = newType("UDim2")
local UDim2 = {}
function UDim2.new(a, b, c, d)
	if typeOf(a) == "UDim" then return setmetatable({ X = a, Y = b }, UD2) end
	return setmetatable({ X = UDim.new(a, b), Y = UDim.new(c, d) }, UD2)
end
function UDim2.fromScale(x, y) return UDim2.new(x, 0, y, 0) end
function UDim2.fromOffset(x, y) return UDim2.new(0, x, 0, y) end
UD2.__index = function(_, k)
	if k == "Lerp" then
		return function(a, b, t)
			local function l(p, q) return p + (q - p) * t end
			return UDim2.new(l(a.X.Scale, b.X.Scale), l(a.X.Offset, b.X.Offset), l(a.Y.Scale, b.Y.Scale), l(a.Y.Offset, b.Y.Offset))
		end
	end
	error(tostring(k) .. " is not a valid member of UDim2", 2)
end
UD2.__add = function(a, b) return UDim2.new(a.X.Scale + b.X.Scale, a.X.Offset + b.X.Offset, a.Y.Scale + b.Y.Scale, a.Y.Offset + b.Y.Offset) end
UD2.__eq = function(a, b) return a.X == b.X and a.Y == b.Y end
R.UDim2 = UDim2

local CSK, NSK, CSm, NSm, NRm = newType("ColorSequenceKeypoint"), newType("NumberSequenceKeypoint"), newType("ColorSequence"), newType("NumberSequence"), newType("NumberRange")
local ColorSequenceKeypoint = { new = function(t, c) assert(typeOf(c) == "Color3") return setmetatable({ Time = t, Value = c }, CSK) end }
local NumberSequenceKeypoint = { new = function(t, v, e) return setmetatable({ Time = t, Value = v, Envelope = e or 0 }, NSK) end }
local function checkKeys(ks)
	assert(#ks >= 2 and #ks <= 20, "sequence needs 2-20 keypoints")
	assert(ks[1].Time == 0, "sequence must start at time 0")
	assert(math.abs(ks[#ks].Time - 1) < 1e-4, "sequence must end at time 1")
	for i = 2, #ks do assert(ks[i].Time >= ks[i - 1].Time, "sequence keypoints must be ordered") end
	return ks
end
local ColorSequence = {
	new = function(a, b)
		if typeOf(a) == "Color3" then
			return setmetatable({ Keypoints = { ColorSequenceKeypoint.new(0, a), ColorSequenceKeypoint.new(1, b or a) } }, CSm)
		end
		return setmetatable({ Keypoints = checkKeys(a) }, CSm)
	end,
}
local NumberSequence = {
	new = function(a, b)
		if type(a) == "number" then
			return setmetatable({ Keypoints = { NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(1, b or a) } }, NSm)
		end
		return setmetatable({ Keypoints = checkKeys(a) }, NSm)
	end,
}
local NumberRange = { new = function(a, b) return setmetatable({ Min = a, Max = b or a }, NRm) end }
R.ColorSequenceKeypoint, R.NumberSequenceKeypoint, R.ColorSequence, R.NumberSequence, R.NumberRange = ColorSequenceKeypoint, NumberSequenceKeypoint, ColorSequence, NumberSequence, NumberRange

---------------------------------------------------------------- Enums and reflection
local EI, ET = newType("EnumItem"), newType("Enum")
EI.__tostring = function(e) return "Enum." .. e.EnumType .. "." .. e.Name end
ET.__index = function(t, k) error(tostring(k) .. " is not a valid member of Enum." .. rawget(t, "__n"), 2) end
local Enum = setmetatable({}, { __index = function(_, k) error(tostring(k) .. " is not a valid member of Enums", 2) end })
local byValue = {}
local classes, enumData = REFLECTION(function(en, v) return { __lazy = true, en, v } end, Color3, Vector3, Vector2, UDim, UDim2, CFrame, ColorSequence, NumberSequence, NumberRange)
classes.BasePart.defaults.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
for en, items in enumData do
	local t = setmetatable({ __n = en }, ET)
	byValue[en] = {}
	for n, v in items do
		local item = setmetatable({ Name = n, Value = v, EnumType = en }, EI)
		t[n] = item
		byValue[en][v] = item
	end
	Enum[en] = t
end
R.Enum = Enum

local FontM = newType("Font")
local Font = {}
function Font.new(family, weight, style)
	return setmetatable({ Family = family, Weight = weight or Enum.FontWeight.Regular, Style = style or Enum.FontStyle.Normal }, FontM)
end
function Font.fromEnum(e) return Font.new("rbxasset://fonts/families/" .. e.Name .. ".json") end
R.Font = Font

local infoCache = {}
local function infoOf(class)
	local i = infoCache[class]
	if i then return i end
	local c = classes[class]
	if not c then return nil end
	i = { props = {}, defaults = {}, isa = {}, tags = c.tags }
	local k = class
	while k do
		local d = classes[k]
		i.isa[k] = true
		for n, p in d.props do i.props[n] = i.props[n] or p end
		for n, v in d.defaults do
			if i.defaults[n] == nil then
				if type(v) == "table" and rawget(v, "__lazy") then assert(byValue[v[1]], class .. "." .. n .. ": unknown enum " .. v[1]) v = byValue[v[1]][v[2]] end
				i.defaults[n] = v
			end
		end
		k = d.super
	end
	infoCache[class] = i
	return i
end

---------------------------------------------------------------- Signals and scheduler
local now, stepStart = 0, os.clock()
local errors = {}
local function report(err) table.insert(errors, tostring(err)) HOST_ERROR(tostring(err)) end
local function resume(co, ...)
	local ok, err = coroutine.resume(co, ...)
	if not ok then report(debug.traceback(co, tostring(err))) end
end
local waiting, deferred = {}, {}
local task = {}
function task.spawn(f, ...)
	local co = if type(f) == "thread" then f else coroutine.create(f)
	resume(co, ...)
	return co
end
function task.defer(f, ...)
	local co = if type(f) == "thread" then f else coroutine.create(f)
	table.insert(deferred, { co, table.pack(...) })
	return co
end
function task.delay(t, f, ...)
	local co = coroutine.create(f)
	table.insert(waiting, { at = now + math.max(t, 0), co = co, args = table.pack(...) })
	return co
end
function task.wait(t)
	local co = coroutine.running()
	table.insert(waiting, { at = now + math.max(t or 0, 0), co = co, from = now, args = table.pack() })
	return coroutine.yield()
end
function task.cancel(co)
	for i = #waiting, 1, -1 do if waiting[i].co == co then table.remove(waiting, i) end end
	for i = #deferred, 1, -1 do if deferred[i][1] == co then table.remove(deferred, i) end end
	pcall(coroutine.close, co)
end
R.task = task

local Sig = newType("RBXScriptSignal")
local Con = newType("RBXScriptConnection")
local function signal() return setmetatable({ list = {} }, Sig) end
local connections = 0
Con.__index = { Disconnect = function(c)
	if c.Connected then
		c.Connected = false
		connections -= 1
		local i = table.find(c.sig.list, c)
		if i then table.remove(c.sig.list, i) end
	end
end }
Sig.__index = {
	Connect = function(s, f)
		assert(type(f) == "function", "Attempt to connect failed: Passed value is not a function")
		local c = setmetatable({ sig = s, f = f, Connected = true }, Con)
		table.insert(s.list, c)
		connections += 1
		return c
	end,
	Once = function(s, f)
		local c
		c = s:Connect(function(...) c:Disconnect() f(...) end)
		return c
	end,
	Wait = function(s)
		local co = coroutine.running()
		s:Once(function(...) task.spawn(co, ...) end)
		return coroutine.yield()
	end,
}
local function fire(s, ...)
	if not s then return end
	for _, c in table.clone(s.list) do if c.Connected then task.spawn(c.f, ...) end end
end

---------------------------------------------------------------- Instances
local Inst = newType("Instance")
local Instance = {}
local nextId = 0
local dirty, moved, removed = {}, {}, {}
local gridDirty = {} -- parts whose place among the solid ones has to be looked at again
local objects = {} -- id -> live instance
local NUMBER = { Float32 = true, Float64 = true, Int32 = true, Int64 = true }
local TYPEMAP = { Bool = "boolean", String = "string", Color3 = "Color3", Color3uint8 = "Color3", Vector3 = "Vector3", Vector2 = "Vector2", UDim = "UDim", UDim2 = "UDim2", CFrame = "CFrame", ColorSequence = "ColorSequence", NumberSequence = "NumberSequence", NumberRange = "NumberRange", Font = "Font", Ref = "Instance", ContentId = "string" }
local EVENTS = {
	RemoteEvent = { "OnClientEvent", "OnServerEvent" },
	UnreliableRemoteEvent = { "OnClientEvent", "OnServerEvent" },
	RunService = { "PreRender", "RenderStepped", "Heartbeat", "Stepped", "PreSimulation", "PostSimulation", "PreAnimation" },
	UserInputService = { "InputBegan", "InputChanged", "InputEnded", "TouchTap", "WindowFocused" },
	GuiButton = { "Activated", "MouseButton1Click", "MouseButton1Down", "MouseButton1Up" },
	GuiObject = { "InputBegan", "InputEnded", "MouseEnter", "MouseLeave" },
	Tween = { "Completed" },
	BindableEvent = { "Event" },
	Player = { "CharacterAdded", "CharacterRemoving" },
	Humanoid = { "Died", "StateChanged" },
	Sound = { "Ended" },
	Players = { "PlayerAdded", "PlayerRemoving" },
	Instance = { "ChildAdded", "ChildRemoved", "DescendantAdded", "DescendantRemoving", "Destroying", "Changed", "AncestryChanged", "AttributeChanged" },
}
local METHODS = {} -- class -> name -> fn
local methodCache, eventCache = {}, {}
local function lookup(cache, src, class)
	local m = cache[class]
	if not m then
		m = {}
		local info = infoOf(class)
		for c in info.isa do
			local t = src[c]
			if t then
				if src == EVENTS then for _, e in t do m[e] = true end else for k, f in t do m[k] = f end end
			end
		end
		cache[class] = m
	end
	return m
end

local CALLBACKS = { OnServerInvoke = "RemoteFunction", OnClientInvoke = "RemoteFunction" }
-- the ViewportFrame a part is shown in, if any
local function viewportOf(o)
	o = o._par
	while o do
		if o._c == "ViewportFrame" then return o end
		o = o._par
	end
	return nil
end
local function kindOf(class)
	local i = infoOf(class)
	return if i.isa.BasePart then "part" elseif i.isa.GuiBase or i.isa.UIBase then "gui" elseif i.isa.Highlight then "hl" elseif i.isa.PostEffect or i.isa.PointLight then "fx" elseif class == "Lighting" then "light" elseif class == "Camera" then "cam" else "none"
end
local kinds = {}
local function markDirty(self) if self._live and self._kind ~= "none" then dirty[self] = true end end
local function setLive(self, live)
	if self._live == live then return end
	self._live = live
	if self._kind == "part" and (self._cells or self._p.CanCollide ~= false or self._p.CanQuery ~= false) then gridDirty[self] = true end
	if live then objects[self._id] = self markDirty(self)
	else
		objects[self._id] = nil
		dirty[self] = nil
		moved[self] = nil
		if self._kind ~= "none" then table.insert(removed, self._id) end
	end
	for _, c in self._ch do setLive(c, live) end
end

local function checkValue(self, k, p, v)
	local t = p[1]
	if NUMBER[t] then
		if type(v) ~= "number" then error(`{self._c}.{k}: number expected, got {typeOf(v)}`, 4) end
		if v ~= v then error(`{self._c}.{k}: NaN`, 4) end
		if t == "Int32" or t == "Int64" then return math.floor(v + 0.5) end
		return v
	elseif string.sub(t, 1, 5) == "Enum:" then
		local en = string.sub(t, 6)
		if typeOf(v) ~= "EnumItem" or v.EnumType ~= en then error(`{self._c}.{k}: Enum.{en} expected, got {tostring(v)}`, 4) end
		return v
	elseif t == "Ref" then
		if v ~= nil and typeOf(v) ~= "Instance" then error(`{self._c}.{k}: Instance expected, got {typeOf(v)}`, 4) end
		return v
	end
	local want = TYPEMAP[t]
	if not want then error(`{self._c}.{k}: shim does not support type {t}`, 4) end
	if t == "String" and type(v) == "number" then return tostring(v) end
	if typeOf(v) ~= want then error(`{self._c}.{k}: {want} expected, got {typeOf(v)}`, 4) end
	return v
end

local function create(class)
	local info = infoOf(class)
	if not info then error(`Unable to create an Instance of type "{class}"`, 3) end
	nextId += 1
	local kind = kinds[class]
	if not kind then
		kind = kindOf(class)
		kinds[class] = kind
	end
	return setmetatable({ _c = class, _id = nextId, _p = {}, _ch = {}, _kind = kind, _live = false, _props = info.props, _defaults = info.defaults, _isa = info.isa }, Inst)
end
function Instance.new(class, parent)
	local info = infoOf(class)
	if not info or info.tags.NotCreatable or info.tags.Service then error(`Unable to create an Instance of type "{class}"`, 2) end
	local o = create(class)
	if parent then o.Parent = parent end
	return o
end
R.Instance = Instance

-- pixels on a SurfaceGui: given, or so many for each stud of the face it is on
function R.canvas(g)
	local on = g.Adornee or g._par
	if g.SizingMode.Name ~= "PixelsPerStud" or not on or on._kind ~= "part" then return g.CanvasSize end
	local s, f, k = on.Size, g.Face.Name, g.PixelsPerStud
	return if f == "Front" or f == "Back" then Vector2.new(s.X * k, s.Y * k) elseif f == "Left" or f == "Right" then Vector2.new(s.Z * k, s.Y * k) else Vector2.new(s.X * k, s.Z * k)
end
local function absRect(self) -- AbsolutePosition / AbsoluteSize, ignoring rotation as Roblox does
	local par = self._par
	if self._isa.LayerCollector then
		local vp = R.camera._p.ViewportSize
		if self._c == "SurfaceGui" then local c = R.canvas(self) return 0, 0, c.X, c.Y end
		local s = R.safe -- left, top, right, bottom
		if s and self._c == "ScreenGui" and self.ScreenInsets ~= Enum.ScreenInsets.None then return s[1], s[2], vp.X - s[1] - s[3], vp.Y - s[2] - s[4] end
		return 0, 0, vp.X, vp.Y
	end
	local px, py, pw, ph = 0, 0, 0, 0
	if par and (par._isa.GuiBase2d) then px, py, pw, ph = absRect(par) end
	local s, p, a = self.Size, self.Position, self.AnchorPoint
	local w, h = s.X.Scale * pw + s.X.Offset, s.Y.Scale * ph + s.Y.Offset
	return px + p.X.Scale * pw + p.X.Offset - a.X * w, py + p.Y.Scale * ph + p.Y.Offset - a.Y * h, w, h
end

local function textWidth(text, size, fontName)
	local f = FONT[fontName] or FONT.FredokaOne
	local w = 0
	for _, cp in utf8.codes(text) do w += f.adv[cp] or f.default end
	return w * size / f.line
end
R.textWidth = textWidth

Inst.__tostring = function(s) return s.Name end
Inst.__index = function(self, k)
	local class = rawget(self, "_c")
	if k == "Parent" then return rawget(self, "_par") end
	if k == "ClassName" then return class end
	if k == "Name" then return self._p.Name or class end
	local p = self._props[k]
	if p then
		if k == "Position" and self._kind == "part" then return self.CFrame.Position end
		if k == "AbsoluteSize" then local _, _, w, h = absRect(self) return Vector2.new(w, h) end
		if k == "AbsolutePosition" then local x, y = absRect(self) return Vector2.new(x, y) end
		if k == "TextBounds" then return Vector2.new(textWidth(self.Text, self.TextSize, self.Font.Name), self.TextSize) end
		local v = self._p[k]
		if v == nil then v = self._defaults[k] end
		return v
	end
	local m = lookup(methodCache, METHODS, class)[k]
	if m then return m end
	if lookup(eventCache, EVENTS, class)[k] then
		local sigs = rawget(self, "_sigs")
		if not sigs then sigs = {} rawset(self, "_sigs", sigs) end
		sigs[k] = sigs[k] or signal()
		return sigs[k]
	end
	for _, c in self._ch do if c.Name == k then return c end end
	if type(k) == "string" and string.sub(k, 1, 1) == "_" then return nil end
	error(`{tostring(k)} is not a valid member of {class} "{self.Name}"`, 2)
end
local function detach(self)
	local old = rawget(self, "_par")
	if old then
		local i = table.find(old._ch, self)
		if i then table.remove(old._ch, i) end
	end
end
local function propChanged(self, k)
	local ps = rawget(self, "_psig")
	if ps and ps[k] then fire(ps[k]) end
end
Inst.__newindex = function(self, k, v)
	if k == "Parent" then
		if rawget(self, "_dead") and v ~= nil then error(`The Parent property of {self.Name} is locked, current parent: NULL, new parent {v.Name}`, 2) end
		if v ~= nil and typeOf(v) ~= "Instance" then error(`Parent: Instance expected, got {typeOf(v)}`, 2) end
		if v == self._par then return end
		detach(self)
		rawset(self, "_par", v)
		if v then
			table.insert(v._ch, self)
			if self._live and v._live then markDirty(self) end
			setLive(self, v._live)
			local s = rawget(v, "_sigs")
			if s and s.ChildAdded then fire(s.ChildAdded, self) end
		else
			setLive(self, false)
		end
		return
	end
	local p = self._props[k]
	if CALLBACKS[k] == self._c then
		assert(v == nil or type(v) == "function", k .. ": function expected")
		rawset(self, "_" .. k, v)
		return
	end
	if not p then
		if string.sub(k, 1, 1) == "_" then rawset(self, k, v) return end
		error(`{tostring(k)} is not a valid member of {self._c} "{self.Name}"`, 2)
	end
	if not p[2] then error(`Unable to assign property {k}. Property is read only`, 2) end
	if rawget(self, "_dead") then return end
	v = checkValue(self, k, p, v)
	if self._kind == "part" then
		if k == "Position" then
			local c = self.CFrame
			k, v = "CFrame", cf(v.X, v.Y, v.Z, table.unpack(c, 4, 12))
		elseif k == "Size" then
			v = v3(math.max(v.X, 0.001), math.max(v.Y, 0.001), math.max(v.Z, 0.001))
		end
	end
	local cur = self._p[k]
	if cur == v and v ~= nil then return end
	self._p[k] = v
	if self._live and self._kind == "part" and (k == "CFrame" or k == "Size" or k == "CanCollide" or k == "CanQuery") and (self._cells or self._p.CanCollide ~= false or self._p.CanQuery ~= false) then gridDirty[self] = true end
	if self._live and self._kind ~= "none" then
		if k == "CFrame" and self._kind == "part" then moved[self] = true else dirty[self] = true end
	end
	propChanged(self, k)
end

METHODS.Instance = {
	Destroy = function(self)
		fire(self._sigs and self._sigs.Destroying)
		for _, c in table.clone(self._ch) do c:Destroy() end
		self.Parent = nil
		rawset(self, "_dead", true)
		if self._sigs then for _, s in self._sigs do for _, c in table.clone(s.list) do c:Disconnect() end end end
	end,
	ClearAllChildren = function(self) for _, c in table.clone(self._ch) do c:Destroy() end end,
	GetChildren = function(self) return table.clone(self._ch) end,
	GetDescendants = function(self)
		local out = {}
		local function walk(o) for _, c in o._ch do table.insert(out, c) walk(c) end end
		walk(self)
		return out
	end,
	FindFirstChild = function(self, n, rec)
		for _, c in self._ch do if c.Name == n then return c end end
		if rec then for _, c in self._ch do local r = c:FindFirstChild(n, true) if r then return r end end end
		return nil
	end,
	FindFirstChildOfClass = function(self, n) for _, c in self._ch do if c._c == n then return c end end return nil end,
	FindFirstChildWhichIsA = function(self, n) for _, c in self._ch do if c._isa[n] then return c end end return nil end,
	WaitForChild = function(self, n)
		local c = self:FindFirstChild(n)
		local tries = 0
		while not c do
			tries += 1
			if tries > 300 then error(`Infinite yield possible on {self.Name}:WaitForChild("{n}")`, 2) end
			task.wait()
			c = self:FindFirstChild(n)
		end
		return c
	end,
	IsA = function(self, n) return self._isa[n] == true end,
	IsDescendantOf = function(self, a) local p = self._par while p do if p == a then return true end p = p._par end return false end,
	GetFullName = function(self) return if self._par and self._par._c ~= "DataModel" then self._par:GetFullName() .. "." .. self.Name else self.Name end,
	GetAttribute = function(self, n) return self._attr and self._attr[n] end,
	SetAttribute = function(self, n, v)
		assert(v == nil or type(v) == "string" or type(v) == "number" or type(v) == "boolean", "SetAttribute: unsupported type " .. typeOf(v))
		if not self._attr then rawset(self, "_attr", {}) end
		if self._attr[n] ~= v then
			self._attr[n] = v
			if self._asig and self._asig[n] then fire(self._asig[n]) end
		end
	end,
	GetAttributeChangedSignal = function(self, n)
		if not self._asig then rawset(self, "_asig", {}) end
		self._asig[n] = self._asig[n] or signal()
		return self._asig[n]
	end,
	GetPropertyChangedSignal = function(self, n)
		if not self._props[n] then error(n .. " is not a valid property name.", 2) end
		if not rawget(self, "_psig") then rawset(self, "_psig", {}) end
		self._psig[n] = self._psig[n] or signal()
		return self._psig[n]
	end,
	Clone = function(self)
		local c = create(self._c)
		for k, v in self._p do c._p[k] = v end
		for _, ch in self._ch do ch:Clone().Parent = c end
		return c
	end,
}
METHODS.PVInstance = {
	GetPivot = function(self)
		if self._isa.BasePart then return self.CFrame end
		if self._p.PrimaryPart then return self._p.PrimaryPart.CFrame end
		return self._pivot or CFrame.new()
	end,
	PivotTo = function(self, target)
		if self._isa.BasePart then self.CFrame = target return end
		local delta = target * self:GetPivot():Inverse()
		for _, d in self:GetDescendants() do if d._isa.BasePart then d.CFrame = delta * d.CFrame end end
		if not self._p.PrimaryPart then rawset(self, "_pivot", target) end
	end,
}
METHODS.Workspace = {
	BulkMoveTo = function(_, parts, cfs)
		assert(#parts == #cfs, "BulkMoveTo: lists must be the same length")
		for i, p in parts do p.CFrame = cfs[i] end
	end,
	GetServerTimeNow = function() return now end,
}
METHODS.Camera = {
	WorldToViewportPoint = function(self, p)
		local o = self.CFrame:PointToObjectSpace(p)
		local vp = self.ViewportSize
		local f = vp.Y / 2 / math.tan(math.rad(self.FieldOfView) / 2)
		return v3(vp.X / 2 + f * o.X / -o.Z, vp.Y / 2 - f * o.Y / -o.Z, -o.Z), o.Z < 0
	end,
}
METHODS.DataModel = {
	GetService = function(self, n)
		for _, c in self._ch do if c._c == n then return c end end
		local info = infoOf(n)
		if not info or not info.tags.Service then error(`'{n}' is not a valid Service name`, 2) end
		local s = create(n)
		s.Parent = self
		if n == "Lighting" then setLive(s, true) end
		return s
	end,
	IsLoaded = function() return true end,
	BindToClose = function(self, f)
		if not rawget(self, "_closers") then rawset(self, "_closers", {}) end
		table.insert(self._closers, f)
	end,
}
R.studio = true
local steps = {}
METHODS.RunService = {
	IsClient = function() return true end, IsServer = function() return false end, IsStudio = function() return R.studio end, IsRunning = function() return true end,
	BindToRenderStep = function(_, name, prio, f) assert(type(prio) == "number") table.insert(steps, { name = name, prio = prio, f = f }) table.sort(steps, function(a, b) return a.prio < b.prio end) end,
	UnbindFromRenderStep = function(_, name) for i = #steps, 1, -1 do if steps[i].name == name then table.remove(steps, i) end end end,
}
METHODS.StarterGui = { SetCoreGuiEnabled = function(_, e) assert(e.EnumType == "CoreGuiType") end, SetCore = function() end }
METHODS.UserInputService = {
	GetPlatform = function() return nil end,
	IsKeyDown = function(_, k) return R.held[k.Name] == true end,
	GetFocusedTextBox = function() return nil end,
}
METHODS.GuiService = { GetGuiInset = function() return Vector2.new(0, 58), Vector2.new(0, 0) end }
METHODS.ContentProvider = { PreloadAsync = function() end }
METHODS.Players = {
	GetPlayers = function(self)
		local out = {}
		for _, c in self._ch do if c._c == "Player" then table.insert(out, c) end end
		return out
	end,
	GetPlayerByUserId = function(self, id) for _, c in self:GetPlayers() do if c.UserId == id then return c end end return nil end,
	GetNameFromUserIdAsync = function(_, id) task.wait(0.05) if id < 0 then error("Players:GetNameFromUserIdAsync() failed: Unknown user", 0) end return "User" .. id end,
}
METHODS.Player = { Kick = function(self, why) rawset(self, "_kicked", why or "") task.defer(R.api.leave, self.Name) end }
METHODS.Sound = { Play = function(self) R.played = (R.played or 0) + 1 R.lastSound = self.Name end, Stop = function() end }
METHODS.SoundService = { PlayLocalSound = function(_, s) s:Play() end }

---------------------------------------------------------------- remotes: arguments are copied, as over a network
local LATENCY = 0.04
local function wire(v, seen)
	local t = typeOf(v)
	if t == "function" or t == "thread" or t == "userdata" then error("a " .. t .. " cannot be sent through a remote", 0) end
	if t ~= "table" then return v end
	seen = seen or {}
	if seen[v] then error("tables cannot be cyclic", 0) end
	seen[v] = true
	assert(getmetatable(v) == nil, "metatables are not sent through remotes")
	local out, n, list = {}, #v, 0
	for k in v do if type(k) == "number" then list += 1 elseif type(k) ~= "string" then error("remote tables take string keys", 0) end end
	for k, x in v do
		if n > 0 and type(k) ~= "number" then error("mixed tables lose their string keys in a remote", 0) end
		out[k] = wire(x, seen)
	end
	assert(list == n, "arrays with holes are cut off by a remote")
	seen[v] = nil
	return out
end
local function wireAll(...)
	local p = table.pack(...)
	for i = 1, p.n do p[i] = wire(p[i]) end
	return p
end
local function invokeAs(who, remote, ...)
	local args = wireAll(...)
	if R.serverDown then task.wait(1) error("HTTP 504", 2) end
	local co = coroutine.running()
	task.delay(LATENCY, function()
		while not remote._OnServerInvoke do task.wait() end
		local got = table.pack(xpcall(remote._OnServerInvoke, function(e) return debug.traceback(tostring(e)) end, who, table.unpack(args, 1, args.n)))
		if not got[1] then report("server callback: " .. tostring(got[2])) end
		task.wait(LATENCY)
		resume(co, got)
	end)
	local got = coroutine.yield()
	if not got[1] then error("the server callback failed", 2) end
	local back = wireAll(table.unpack(got, 2, got.n))
	return table.unpack(back, 1, back.n)
end
R.invokeAs = invokeAs
-- what the server gets when somebody fires a RemoteEvent
function R.tellAs(who, remote, ...)
	local args = wireAll(...)
	fire(remote.OnServerEvent, who, table.unpack(args, 1, args.n))
end
METHODS.RemoteFunction = { InvokeServer = function(self, ...) return invokeAs(R.player, self, ...) end }
METHODS.RemoteEvent = {
	FireClient = function(self, who, ...)
		assert(typeOf(who) == "Instance" and who._c == "Player", "FireClient: player argument must be a Player object")
		local args = wireAll(...)
		local all = rawget(who, "_heard") or {}
		all[self.Name] = args
		rawset(who, "_heard", all)
		if who ~= R.player then return end
		task.delay(LATENCY, function() fire(self.OnClientEvent, table.unpack(args, 1, args.n)) end)
	end,
	FireServer = function(self, ...)
		local args = wireAll(...)
		task.delay(LATENCY, function() fire(self.OnServerEvent, R.player, table.unpack(args, 1, args.n)) end)
	end,
}

---------------------------------------------------------------- DataStores, kept in memory for as long as the session
local stores = {}
R.stores = stores
R.storeMode = "ok" -- "unpublished": no stores at all; "denied": every request fails; "flaky": two of three fail
local requests = 0
local function plain(v, path)
	local t = typeOf(v)
	if t == "table" then
		local out = {}
		local n = #v
		for k, x in v do
			if n > 0 then assert(type(k) == "number", "DataStore: mixed table at " .. path) else assert(type(k) == "string", "DataStore: key " .. tostring(k) .. " at " .. path) end
			out[k] = plain(x, path .. "." .. tostring(k))
		end
		return out
	end
	assert(v == nil or t == "string" or t == "boolean" or t == "number", "DataStore: cannot store " .. t .. " at " .. path)
	if t == "number" then assert(v == v and math.abs(v) < math.huge, "DataStore: " .. tostring(v) .. " at " .. path) end
	return v
end
local function request()
	task.wait(0.08)
	requests += 1
	if R.storeMode == "denied" then error("403: Cannot write to DataStore from studio if API access is not enabled.", 0) end
	if R.storeMode == "flaky" and requests % 3 ~= 0 then error("502: API Services rejected request with error. HTTP 500 (Internal Server Error)", 0) end
end
METHODS.DataStoreService = {
	GetDataStore = function(_, name)
		if R.storeMode == "unpublished" then error("You must publish this place to the web to access DataStore.", 0) end
		stores[name] = stores[name] or {}
		local d = create("DataStore")
		rawset(d, "_rows", stores[name])
		return d
	end,
}
METHODS.GlobalDataStore = {
	GetAsync = function(self, key) request() return plain(self._rows[key], key) end,
	UpdateAsync = function(self, key, f)
		assert(type(key) == "string" and #key <= 50, "DataStore: bad key")
		request()
		local co = coroutine.create(f)
		local ok, new = coroutine.resume(co, plain(self._rows[key], key))
		if not ok then error(new, 0) end
		assert(coroutine.status(co) == "dead", "UpdateAsync: the callback cannot yield")
		if new == nil then return nil end
		self._rows[key] = plain(new, key)
		return plain(new, key)
	end,
}
-- ordered stores keep whole numbers and hand them out sorted, a page at a time
METHODS.DataStoreService.GetOrderedDataStore = function(_, name)
	if R.storeMode == "unpublished" then error("You must publish this place to the web to access DataStore.", 0) end
	stores[name] = stores[name] or {}
	local d = create("OrderedDataStore")
	rawset(d, "_rows", stores[name])
	return d
end
METHODS.OrderedDataStore = {
	SetAsync = function(self, key, v)
		assert(type(v) == "number" and v % 1 == 0, "OrderedDataStore: value must be an integer")
		request()
		self._rows[key] = v
	end,
	GetSortedAsync = function(self, ascending, size)
		assert(type(ascending) == "boolean" and size >= 1 and size <= 100, "GetSortedAsync: bad arguments")
		request()
		local rows = {}
		for k, v in self._rows do table.insert(rows, { key = k, value = v }) end
		table.sort(rows, function(a, b) return if ascending then a.value < b.value else a.value > b.value end)
		local page = create("DataStorePages")
		rawset(page, "_page", { table.unpack(rows, 1, math.min(size, #rows)) })
		return page
	end,
}
METHODS.Pages = { GetCurrentPage = function(self) return self._page end }
METHODS.TextService = {
	GetTextSize = function(_, text, size, font, frame)
		assert(type(text) == "string" and type(size) == "number" and font.EnumType == "Font" and typeOf(frame) == "Vector2", "GetTextSize: bad arguments")
		return Vector2.new(math.ceil(textWidth(text, size, font.Name)), math.ceil(size))
	end,
}
-- TweenService
local EASE = {}
local function styleFn(style)
	local pi = math.pi
	local t = {
		Linear = function(x) return x end, Sine = function(x) return 1 - math.cos(x * pi / 2) end, Quad = function(x) return x * x end, Cubic = function(x) return x ^ 3 end,
		Quart = function(x) return x ^ 4 end, Quint = function(x) return x ^ 5 end, Exponential = function(x) return if x == 0 then 0 else 2 ^ (10 * x - 10) end,
		Circular = function(x) return 1 - math.sqrt(1 - x * x) end, Back = function(x) return 2.70158 * x ^ 3 - 1.70158 * x * x end,
		Elastic = function(x) return if x == 0 or x == 1 then x else -(2 ^ (10 * x - 10)) * math.sin((x * 10 - 10.75) * 2 * pi / 3) end,
		Bounce = function(x)
			x = 1 - x
			local n, d = 7.5625, 2.75
			local r
			if x < 1 / d then r = n * x * x elseif x < 2 / d then x -= 1.5 / d r = n * x * x + 0.75 elseif x < 2.5 / d then x -= 2.25 / d r = n * x * x + 0.9375 else x -= 2.625 / d r = n * x * x + 0.984375 end
			return 1 - r
		end,
	}
	return t[style] or error("unsupported easing " .. style)
end
METHODS.TweenService = {
	GetValue = function(_, a, style, dir)
		local f = EASE[style.Name] or styleFn(style.Name)
		EASE[style.Name] = f
		a = math.clamp(a, 0, 1)
		if dir.Name == "In" then return f(a) elseif dir.Name == "Out" then return 1 - f(1 - a) end
		return if a < 0.5 then f(a * 2) / 2 else 1 - f(2 - a * 2) / 2
	end,
}
METHODS.UnreliableRemoteEvent = METHODS.RemoteEvent
METHODS.BindableEvent = { Fire = function(self, ...) fire(self.Event, ...) end }

---------------------------------------------------------------- Random
local Rm = newType("Random")
local Random = {}
R.seed = 1
function Random.new(seed)
	if seed == nil then
		R.seed += 7919
		seed = R.seed
	end
	return setmetatable({ s = bit32.band((seed or 1) * 2654435761 + 12345, 0xffffffff) }, Rm)
end
local function nextU(r)
	local x = r.s
	x = bit32.bxor(x, bit32.lshift(x, 13))
	x = bit32.bxor(x, bit32.rshift(x, 17))
	x = bit32.bxor(x, bit32.lshift(x, 5))
	if x == 0 then x = 88172645 end
	r.s = x
	return x / 4294967296
end
Rm.__index = {
	NextNumber = function(r, a, b) local u = nextU(r) return if a then a + (b - a) * u else u end,
	NextInteger = function(r, a, b) return a + math.floor(nextU(r) * (b - a + 1)) end,
	Clone = function(r) return setmetatable({ s = r.s }, Rm) end,
}
R.Random = Random

---------------------------------------------------------------- DataModel
local game = create("DataModel")
game._p.Name = "Game"
R.game = game
local workspace = create("Workspace")
workspace.Parent = game
setLive(workspace, true)
R.workspace = workspace
local camera = create("Camera")
camera._p.ViewportSize = Vector2.new(1280, 714)
camera._p.Name = "Camera"
camera.Parent = workspace
workspace._p.CurrentCamera = camera
R.camera = camera
game._p.JobId = "server-a"
local players = game:GetService("Players")
local function newPlayer(name, userId)
	local p = create("Player")
	p._p.Name, p._p.DisplayName, p._p.UserId = name, name, userId
	p._p.CameraMinZoomDistance, p._p.CameraMaxZoomDistance = 0.5, 128
	create("PlayerGui").Parent = p
	create("PlayerScripts").Parent = p
	return p
end
local player = newPlayer("Player1", 1001)
player.Parent = players
players._p.LocalPlayer = player
R.player = player
local playerGui = player.PlayerGui
setLive(playerGui, true)
local playerScripts = player.PlayerScripts

-- Server and client each get their own copy of every module, as in the real thing.
local requirers = {}
local function requirerFor(side)
if requirers[side] then return requirers[side] end
local loaded = {}
local requireModule
function requireModule(m)
	assert(typeOf(m) == "Instance" and m._c == "ModuleScript", "require expects a ModuleScript")
	local rec = loaded[m]
	if rec then
		if rec.busy and rec.co == coroutine.running() then error("Requested module was required recursively: " .. m.Name, 2) end
		while rec.busy do task.wait() end -- another script is still loading it
		return rec.value
	end
	rec = { busy = true, co = coroutine.running() }
	loaded[m] = rec
	rec.value = MODULES[m._source](m, requireModule)
	assert(rec.value ~= nil, m.Name .. ": Module code did not return exactly one value")
	rec.busy = false
	return rec.value
end
requirers[side] = requireModule
return requireModule
end
R.require = requirerFor("client")
R.requirerFor = requirerFor

---------------------------------------------------------------- solid parts: a grid that rays and characters look things up in
local CELL = 24
local cells = {}
local function eachCell(x0, z0, x1, z1, f)
	for cx = math.floor(x0 / CELL), math.floor(x1 / CELL) do
		for cz = math.floor(z0 / CELL), math.floor(z1 / CELL) do f(cx * 100003 + cz) end
	end
end
local function settle()
	for o in gridDirty do
		if o._cells then
			for _, k in o._cells do if cells[k] then cells[k][o] = nil end end
			rawset(o, "_cells", nil)
		end
		if o._live and (o.CanCollide or o.CanQuery) then
			local c, s = o.CFrame, o.Size / 2
			local hx = math.abs(c[4]) * s.X + math.abs(c[5]) * s.Y + math.abs(c[6]) * s.Z
			local hz = math.abs(c[10]) * s.X + math.abs(c[11]) * s.Y + math.abs(c[12]) * s.Z
			local list = {}
			eachCell(c[1] - hx, c[3] - hz, c[1] + hx, c[3] + hz, function(k)
				cells[k] = cells[k] or {}
				cells[k][o] = true
				table.insert(list, k)
			end)
			rawset(o, "_cells", list)
		end
	end
	table.clear(gridDirty)
end
local function near(x0, z0, x1, z1)
	settle()
	local out = {}
	eachCell(x0, z0, x1, z1, function(k) for o in cells[k] or {} do out[o] = true end end)
	return out
end
-- faces of a block or wedge in its own space: normal x, y, z and distance from the middle
local function faces(o)
	local s = o.Size / 2
	if o._c == "WedgePart" then
		local n = math.sqrt(s.Y * s.Y + s.Z * s.Z)
		return { { 1, 0, 0, s.X }, { -1, 0, 0, s.X }, { 0, -1, 0, s.Y }, { 0, 0, 1, s.Z }, { 0, s.Z / n, -s.Y / n, 0 } }
	end
	return { { 1, 0, 0, s.X }, { -1, 0, 0, s.X }, { 0, 1, 0, s.Y }, { 0, -1, 0, s.Y }, { 0, 0, 1, s.Z }, { 0, 0, -1, s.Z } }
end
-- how far along `d` (0 to 1) a ray from p enters the part; nothing if it starts inside
local function enter(o, p, d)
	local c = o.CFrame
	local a, b = c:PointToObjectSpace(p), c:VectorToObjectSpace(d)
	local t0, t1, n = -1, 1, nil
	for _, f in faces(o) do
		local dist = f[1] * a.X + f[2] * a.Y + f[3] * a.Z - f[4]
		local den = f[1] * b.X + f[2] * b.Y + f[3] * b.Z
		if math.abs(den) < 1e-12 then
			if dist > 0 then return nil end
		else
			local t = -dist / den
			if den < 0 then if t > t0 then t0, n = t, f end elseif t < t1 then t1 = t end
			if t0 > t1 then return nil end
		end
	end
	if not n or t0 < 0 then return nil end
	return t0, c:VectorToWorldSpace(v3(n[1], n[2], n[3]))
end
local function cast(p, d, want)
	local q = p + d
	local best, bn, bo = 2, nil, nil
	for o in near(math.min(p.X, q.X), math.min(p.Z, q.Z), math.max(p.X, q.X), math.max(p.Z, q.Z)) do
		if want(o) then
			local t, n = enter(o, p, d)
			if t and t < best then best, bn, bo = t, n, o end
		end
	end
	if bo then return best, bn, bo end
	return nil
end
local RPm, RRm = newType("RaycastParams"), newType("RaycastResult")
RPm.__newindex = function(_, k) error(tostring(k) .. " is not a valid member of RaycastParams", 2) end
R.RaycastParams = { new = function() return setmetatable({ FilterDescendantsInstances = {}, FilterType = Enum.RaycastFilterType.Exclude, IgnoreWater = false, RespectCanCollide = false, CollisionGroup = "Default", BruteForceAllSlow = false }, RPm) end }
METHODS.WorldRoot = {
	Raycast = function(_, p, d, params)
		assert(typeOf(p) == "Vector3" and typeOf(d) == "Vector3" and (params == nil or typeOf(params) == "RaycastParams"), "Raycast: bad arguments")
		local list = if params then params.FilterDescendantsInstances else {}
		local include = params ~= nil and params.FilterType.Name == "Include"
		local collide = params ~= nil and params.RespectCanCollide
		R.rays = (R.rays or 0) + 1
		local t, n, o = cast(p, d, function(o)
			if not (if collide then o.CanCollide else o.CanQuery) then return false end
			local inside = false
			for _, r in list do inside = inside or o == r or o:IsDescendantOf(r) end
			return inside == include
		end)
		if not t then return nil end
		return setmetatable({ Instance = o, Position = p + d * t, Normal = n, Distance = d.Magnitude * t, Material = o.Material }, RRm)
	end,
}
methodCache = {}

---------------------------------------------------------------- characters: walk, jump, fall, climb slopes and bump into things
local QUARTER = math.pi / 2
local function yaw(a) return CFrame.Angles(0, a, 0) end
-- name, size, colour, parent, joint, where the joint is kept, C0, C1
local RIGS = {
	R6 = {
		{ "Torso", v3(2, 2, 1), "3C8CE0", "HumanoidRootPart", "RootJoint", "HumanoidRootPart", CFrame.new(), CFrame.new() },
		{ "Head", v3(1.2, 1.2, 1.2), "F0C8A0", "Torso", "Neck", "Torso", CFrame.new(0, 1, 0), CFrame.new(0, -0.6, 0) },
		{ "Left Arm", v3(1, 2, 1), "F0C8A0", "Torso", "Left Shoulder", "Torso", CFrame.new(-1, 0.5, 0) * yaw(-QUARTER), CFrame.new(0.5, 0.5, 0) * yaw(-QUARTER) },
		{ "Right Arm", v3(1, 2, 1), "F0C8A0", "Torso", "Right Shoulder", "Torso", CFrame.new(1, 0.5, 0) * yaw(QUARTER), CFrame.new(-0.5, 0.5, 0) * yaw(QUARTER) },
		{ "Left Leg", v3(1, 2, 1), "344058", "Torso", "Left Hip", "Torso", CFrame.new(-1, -1, 0) * yaw(-QUARTER), CFrame.new(-0.5, 1, 0) * yaw(-QUARTER) },
		{ "Right Leg", v3(1, 2, 1), "344058", "Torso", "Right Hip", "Torso", CFrame.new(1, -1, 0) * yaw(QUARTER), CFrame.new(0.5, 1, 0) * yaw(QUARTER) },
	},
	R15 = {
		{ "LowerTorso", v3(2, 0.4, 1), "344058", "HumanoidRootPart", "Root", "LowerTorso", CFrame.new(0, -0.8, 0), CFrame.new() },
		{ "UpperTorso", v3(2, 1.6, 1), "3C8CE0", "LowerTorso", "Waist", "UpperTorso", CFrame.new(0, 0.2, 0), CFrame.new(0, -0.8, 0) },
		{ "Head", v3(1.2, 1.2, 1.2), "F0C8A0", "UpperTorso", "Neck", "Head", CFrame.new(0, 0.8, 0), CFrame.new(0, -0.6, 0) },
	},
}
for s, side in { [-1] = "Left", [1] = "Right" } do
	local a, b = RIGS.R15, side
	table.insert(a, { b .. "UpperArm", v3(1, 1, 1), "F0C8A0", "UpperTorso", b .. "Shoulder", b .. "UpperArm", CFrame.new(s, 0.4, 0), CFrame.new(-s * 0.5, 0.4, 0) })
	table.insert(a, { b .. "LowerArm", v3(1, 0.8, 1), "F0C8A0", b .. "UpperArm", b .. "Elbow", b .. "LowerArm", CFrame.new(0, -0.5, 0), CFrame.new(0, 0.3, 0) })
	table.insert(a, { b .. "Hand", v3(1, 0.3, 1), "F0C8A0", b .. "LowerArm", b .. "Wrist", b .. "Hand", CFrame.new(0, -0.4, 0), CFrame.new(0, 0.15, 0) })
	table.insert(a, { b .. "UpperLeg", v3(1, 1, 1), "344058", "LowerTorso", b .. "Hip", b .. "UpperLeg", CFrame.new(s * 0.5, -0.2, 0), CFrame.new(0, 0.5, 0) })
	table.insert(a, { b .. "LowerLeg", v3(1, 0.8, 1), "344058", b .. "UpperLeg", b .. "Knee", b .. "LowerLeg", CFrame.new(0, -0.5, 0), CFrame.new(0, 0.4, 0) })
	table.insert(a, { b .. "Foot", v3(1, 0.2, 1), "344058", b .. "LowerLeg", b .. "Ankle", b .. "Foot", CFrame.new(0, -0.4, 0), CFrame.new(0, 0.1, 0) })
end
R.rig = "R6"
local walkers = {}
local GRAVITY = 196.2
local move = { x = 0, z = 0, yaw = 0, pitch = 0.3, zoom = 12.5, stick = false }
local held = {} -- keys that are down
R.held = held
local function spawnCharacter(p)
	if not p._par then return end
	local at = workspace:FindFirstChild("Spawn", true)
	local home = if at then at.CFrame.Position + v3(0, at.Size.Y / 2 + 3, 0) else v3(0, 3, 0)
	if p._p.Character then
		fire(p.CharacterRemoving, p._p.Character)
		p._p.Character:Destroy()
	end
	local m = create("Model")
	m.Name = p.Name
	local root = create("Part")
	root.Name = "HumanoidRootPart"
	root.Size, root.Transparency = v3(2, 2, 1), 1
	root.CFrame = CFrame.new(home)
	root.Parent = m
	m._p.PrimaryPart = root
	local limbs = {}
	for i, q in RIGS[R.rig] do
		local b = create("Part")
		b.Name, b.Size, b.Color = q[1], q[2], Color3.fromHex(q[3])
		b.Parent = m
		limbs[i] = b
	end
	for i, q in RIGS[R.rig] do
		local j = create("Motor6D")
		j.Name, j.C0, j.C1, j.Transform = q[5], q[7], q[8], CFrame.new()
		j.Part0, j.Part1 = m:FindFirstChild(q[4]), limbs[i]
		j.Parent = m:FindFirstChild(q[6])
		limbs[i] = { part = limbs[i], joint = j }
	end
	local h = create("Humanoid")
	h._p.CameraOffset = v3(0, 0, 0)
	h._p.RigType = Enum.HumanoidRigType[R.rig]
	h._p.UseJumpPower = false -- as a new place has it
	h._p.RootPart = root
	h._p.MoveDirection = v3(0, 0, 0)
	h._p.Health = 100
	h._p.FloorMaterial = Enum.Material.Air
	h.Parent = m
	create("Animator").Parent = h
	m.Parent = workspace
	p._p.Character = m
	walkers[p] = { model = m, root = root, limbs = limbs, h = h, vy = 0, swing = 0, stride = 0, ground = false }
	if p == player then
		camera.CameraSubject = h
		camera.CameraType = Enum.CameraType.Custom
		move.yaw = 0
	end
	fire(p.CharacterAdded, m)
end
R.spawnCharacter = spawnCharacter

local function wishOf(p, w)
	if p ~= player then return w.wish or v3(0, 0, 0) end
	local x, z = move.x, move.z
	if not move.stick then
		x = (if held.D then 1 else 0) - (if held.A then 1 else 0)
		z = (if held.S or held.Down then 1 else 0) - (if held.W or held.Up then 1 else 0)
	end
	local n = math.sqrt(x * x + z * z)
	if n < 1e-3 then return v3(0, 0, 0) end
	if n > 1 then x, z = x / n, z / n end
	-- relative to where the camera looks, whoever is steering it
	local l = camera.CFrame.LookVector
	local a = math.atan2(-l.X, -l.Z)
	local s, c = math.sin(a), math.cos(a)
	return v3(x * c + z * s, 0, -x * s + z * c)
end
local function standable(o) return o.CanCollide end
local function physics(dt)
	for p, w in walkers do
		if w.root._dead or not p._par then walkers[p] = nil continue end
		local h = w.h
		local wish = wishOf(p, w)
		h._p.MoveDirection = wish
		local jump = h.Jump or p == player and (held.Space or move.jump) or false
		h._p.Jump = false
		local pos = w.root.CFrame.Position
		local look = w.root.CFrame.LookVector
		local face = math.atan2(-look.X, -look.Z)
		if wish.Magnitude > 0.05 and h.AutoRotate and h.WalkSpeed > 0 then
			local to = math.atan2(-wish.X, -wish.Z)
			face += math.clamp((to - face + math.pi) % (2 * math.pi) - math.pi, -dt * 14, dt * 14)
		end
		local x, feet, z = pos.X, pos.Y - 3, pos.Z
		local n = math.max(1, math.ceil(dt * 60 - 0.01))
		local d = dt / n
		for _ = 1, n do
			if w.root.Anchored then break end
			x += wish.X * h.WalkSpeed * d
			z += wish.Z * h.WalkSpeed * d
			local around = near(x - 3, z - 3, x + 3, z + 3)
			for _ = 1, 2 do
				for o in around do
					if not o.CanCollide or o:IsDescendantOf(w.model) then continue end
					local c = o.CFrame
					for _, up in { 2.3, 4 } do
						local q = c:PointToObjectSpace(v3(x, feet + up, z))
						local far, best = -1e9, nil
						for _, f in faces(o) do
							local s = f[1] * q.X + f[2] * q.Y + f[3] * q.Z - f[4]
							if s > far then far, best = s, f end
						end
						if far < 1 then
							local nn = c:VectorToWorldSpace(v3(best[1], best[2], best[3]))
							local flat = math.sqrt(nn.X ^ 2 + nn.Z ^ 2)
							if flat > 0.35 then
								local push = math.min(1.5, (1 - far) / flat)
								x += nn.X / flat * push
								z += nn.Z / flat * push
							elseif nn.Y < -0.5 and w.vy > 0 then
								w.vy = 0
							end
						end
					end
				end
			end
			-- the ground: the highest thing under the feet
			local drop = if w.ground then 1.3 else math.max(0, -w.vy * d) + 0.05
			local floor
			for _, o in { { 0, 0 }, { 0.7, 0 }, { -0.7, 0 }, { 0, 0.7 }, { 0, -0.7 } } do
				local t, nn, hit = cast(v3(x + o[1], feet + 1.6, z + o[2]), v3(0, -1.6 - drop, 0), function(q) return q.CanCollide and not q:IsDescendantOf(w.model) end)
				if t and nn.Y > 0.3 then
					local y = feet + 1.6 - t * (1.6 + drop)
					if not floor or y > floor then floor = y w.on = hit end
				end
			end
			if floor and w.vy <= 0 then
				feet, w.vy, w.ground = floor, 0, true
				if jump then
					w.vy = if h.UseJumpPower then h.JumpPower else math.sqrt(2 * GRAVITY * h.JumpHeight)
					w.ground = false
					jump = false
				end
			else
				w.ground = false
				w.vy = math.max(-400, w.vy - GRAVITY * d)
				feet += w.vy * d
			end
		end
		h._p.FloorMaterial = if w.ground then w.on.Material else Enum.Material.Air
		w.root.CFrame = CFrame.new(x, feet + 3, z) * CFrame.Angles(0, face, 0)
		w.root._p.AssemblyLinearVelocity = v3(wish.X * h.WalkSpeed, w.vy, wish.Z * h.WalkSpeed)
		w.stride = if wish.Magnitude > 0.05 and h.WalkSpeed > 0 then math.min(1, w.stride + dt * 8) else math.max(0, w.stride - dt * 8)
		w.swing += dt * h.WalkSpeed * 0.55
	end
end
-- the engine's walk cycle; scripts may override joints afterwards, as with a real Animator
local function animate()
	for _, w in walkers do
		for _, l in w.limbs do
			local j = l.joint
			local name = string.gsub(j.Name, " ", "")
			local a = 0.75 * w.stride * math.sin(w.swing)
			if name == "RightShoulder" or name == "LeftHip" then a = -a elseif name ~= "LeftShoulder" and name ~= "RightHip" then continue end
			if not w.ground and string.find(name, "Shoulder") then a = 2.6 end
			j._p.Transform = if R.rig == "R6" then CFrame.Angles(0, 0, if string.find(name, "Right") then a else -a) else CFrame.Angles(a, 0, 0)
		end
	end
end
local function pose()
	for _, w in walkers do
		for _, l in w.limbs do
			local j = l.joint
			if not j._dead then l.part.CFrame = j.Part0.CFrame * j.C0 * j.Transform * j.C1:Inverse() end
		end
	end
end
-- the engine's own follow camera, which keeps out of walls
local lastType
local function follow()
	if camera.CameraType ~= Enum.CameraType.Custom then lastType = camera.CameraType return end
	if lastType and lastType ~= Enum.CameraType.Custom then
		local l = camera.CFrame.LookVector
		move.yaw, move.pitch = math.atan2(-l.X, -l.Z), -math.asin(math.clamp(l.Y, -1, 1))
	end
	lastType = Enum.CameraType.Custom
	local w = walkers[player]
	if w then
		move.zoom = math.clamp(move.zoom, player.CameraMinZoomDistance, player.CameraMaxZoomDistance)
		local from = w.root.CFrame * w.h.CameraOffset + v3(0, 1.5, 0)
		camera.Focus = CFrame.new(from)
		local look = CFrame.Angles(0, move.yaw, 0) * CFrame.Angles(-move.pitch, 0, 0)
		local back = look:VectorToWorldSpace(v3(0, 0, move.zoom))
		local t = cast(from, back, function(o) return o.CanCollide and o.Transparency < 0.25 and not o:IsDescendantOf(w.model) end)
		local k = if t then math.max(0.5 / move.zoom, t - 0.4 / move.zoom) else 1
		camera.CFrame = CFrame.new(from) * look * CFrame.new(0, 0, move.zoom * k)
	end
end

local function ensurePath(path)
	local at = game
	for i, seg in path do
		if at == game then at = if seg == "StarterPlayerScripts" then playerScripts elseif seg == "StarterGui" then playerGui else game:GetService(seg)
		else
			local c = at:FindFirstChild(seg)
			if not c then
				c = create(if at == playerGui then "ScreenGui" else "Folder")
				c.Name = seg
				c.Parent = at
			end
			at = c
		end
	end
	return at
end

---------------------------------------------------------------- Host interface
local api = {}
function api.move(x, z) move.x, move.z, move.stick = x, z, x ~= 0 or z ~= 0 end
function api.jump(v) move.jump = v end
function api.rig(name) R.rig = name end
function api.wish(name, x, z) walkers[players:FindFirstChild(name)].wish = v3(x, 0, z) end
function R.place(who, p) walkers[who].root.CFrame = CFrame.new(p) end
function api.respawn() spawnCharacter(player) end
function api.put(x, y, z, yaw) walkers[player].root.CFrame = CFrame.new(x, y, z) * CFrame.Angles(0, yaw or 0, 0) end
function api.look(yaw, pitch, zoom) move.yaw, move.pitch, move.zoom = yaw or move.yaw, math.clamp(pitch or move.pitch, -0.2, 1.3), zoom or move.zoom end
function api.turn(dx, dy) api.look(move.yaw - dx, move.pitch + dy) end
function api.seed(n) R.seed = n end
function api.join(name, userId)
	local p = newPlayer(name, userId)
	p.Parent = players
	fire(players.PlayerAdded, p)
	task.delay(0.2, spawnCharacter, p)
	return p
end
function api.leave(name)
	local p = players:FindFirstChild(name)
	fire(players.PlayerRemoving, p)
	if p._p.Character then p._p.Character:Destroy() end
	p.Parent = nil
end
-- Writes a save as if the player had been here before:
-- "coins=1e6;worlds=3;foods.apple=5;animals.fox=2;team=fox,lion"
function api.putSave(spec, user)
	local d = { last = R.os.time() }
	for _, part in string.split(spec, ";") do
		local k, v = table.unpack(string.split(part, "="))
		local at, path = d, string.split(k, ".")
		for i = 1, #path - 1 do
			at[path[i]] = at[path[i]] or {}
			at = at[path[i]]
		end
		at[path[#path]] = tonumber(v) or (if #string.split(v, ",") > 1 or k == "team" or k == "show" then string.split(v, ",") else v)
	end
	stores.ThrowSimulator_v1 = stores.ThrowSimulator_v1 or {}
	stores.ThrowSimulator_v1["p" .. (user or player.UserId)] = { data = d }
end
function api.down(v) R.serverDown = v end
function api.where() local w = walkers[player] local p = w.root.CFrame.Position return string.format("%.1f %.1f %.1f %s", p.X, p.Z, p.Y - 3, if w.ground then "ground" else "air") end
function api.attr(name, key) local p = players:FindFirstChild(name) return tostring(p and p:GetAttribute(key)) end
function api.setting(what) return tostring(if what == "touch" then game:GetService("GuiService").TouchControlsEnabled elseif what == "camera" then camera.CameraType.Name elseif what == "speed" then player._p.Character:FindFirstChild("Humanoid").WalkSpeed else R.lastSound) end
function api.close()
	for _, f in game._closers or {} do task.spawn(f) end
end
R.newPlayer = newPlayer
function api.addScript(source, class, pathStr, name)
	local s = create(class)
	s._p.Name = name
	rawset(s, "_source", source)
	s.Parent = ensurePath(string.split(pathStr, "/"))
	if class == "Script" then
		task.defer(function() MODULES[source](s, requirerFor("server")) end)
		task.delay(0.25, spawnCharacter, player)
	elseif class == "LocalScript" then
		task.delay(0.02, function() if not workspace:GetAttribute("ServerOnly") then MODULES[source](s, requirerFor("client")) end end)
	end
end
function api.resize(w, h)
	camera._p.ViewportSize = Vector2.new(w, h)
	dirty[camera] = true
	propChanged(camera, "ViewportSize")
	for _, g in playerGui._ch do if g._c == "ScreenGui" then propChanged(g, "AbsoluteSize") end end
end
-- A notch or rounded corners: the engine keeps ScreenGuis out of them.
function api.insets(l, t, r, b)
	R.safe = { l, t, r, b }
	api.resize(camera.ViewportSize.X, camera.ViewportSize.Y)
end
function api.touch(v) game:GetService("UserInputService")._p.TouchEnabled = v end
-- The button on top at a point of the screen.
local function buttonAt(x, y)
	local best
	local screens = {}
	for _, g in playerGui._ch do if g._isa.ScreenGui and g.Enabled then table.insert(screens, g) end end
	table.sort(screens, function(a, b) return if a.DisplayOrder == b.DisplayOrder then a._id < b._id else a.DisplayOrder < b.DisplayOrder end)
	local function visit(o)
		if o._isa.GuiObject then
			if not o.Visible then return end
			if o._isa.GuiButton then
				local l, t, w, h = absRect(o)
				if x >= l and x < l + w and y >= t and y < t + h then best = o end
			end
		end
		local kids = {}
		for _, c in o._ch do if c._isa.GuiObject then table.insert(kids, c) end end
		table.sort(kids, function(a, b) return if a.ZIndex == b.ZIndex then a._id < b._id else a.ZIndex < b.ZIndex end)
		for _, c in kids do visit(c) end
	end
	for _, g in screens do visit(g) end
	return best
end
function api.buttonAt(x, y) local b = buttonAt(x, y) return b and b.Name or "" end
-- Where a button is, by name: "x y", or "" when it cannot be seen.
function api.find(name)
	local got = ""
	local function visit(o)
		if o._isa.ScreenGui and not o.Enabled or o._isa.GuiObject and not o.Visible then return end
		if o.Name == name then
			local l, t, w, h = absRect(o)
			got = string.format("%.1f %.1f", l + w / 2, t + h / 2)
		end
		for _, c in o._ch do visit(c) end
	end
	visit(playerGui)
	return got
end
-- A finger, mouse button or key goes down (true) or up (false). `id` tells fingers apart. The
-- engine's own touch stick and jump button swallow what starts on them, as in the real thing.
local pressed = {}
function api.press(kind, key, x, y, id)
	local uis = game:GetService("UserInputService")
	local obj = { KeyCode = if key ~= "" then Enum.KeyCode[key] else Enum.KeyCode.Unknown, UserInputType = Enum.UserInputType[kind], Position = v3(x, y, 0), UserInputState = Enum.UserInputState.Begin }
	local slot = if kind == "Keyboard" then key else kind .. tostring(id or 0)
	if kind == "Keyboard" then held[key] = true end
	uis._p.LastInputType = obj.UserInputType
	local b = if kind == "Keyboard" then nil else buttonAt(x, y)
	pressed[slot] = { obj = obj, button = b }
	if b then
		fire(b.InputBegan, obj)
		fire(b.MouseButton1Down, x, y)
	end
	fire(uis.InputBegan, obj, b ~= nil or id == "stick")
end
function api.drag(kind, x, y, id)
	local q = pressed[kind .. tostring(id or 0)]
	if q then
		q.obj.Position, q.obj.UserInputState = v3(x, y, 0), Enum.UserInputState.Change
		fire(game:GetService("UserInputService").InputChanged, q.obj, q.button ~= nil)
	end
end
function api.release(kind, key, x, y, id)
	local slot = if kind == "Keyboard" then key else kind .. tostring(id or 0)
	if kind == "Keyboard" then held[key] = nil end
	local q = pressed[slot]
	pressed[slot] = nil
	if not q then return end
	q.obj.UserInputState = Enum.UserInputState.End
	if kind ~= "Keyboard" then q.obj.Position = v3(x, y, 0) end
	if q.button and not q.button._dead then
		fire(q.button.InputEnded, q.obj)
		if buttonAt(x, y) == q.button then
			fire(q.button.MouseButton1Up, x, y)
			fire(q.button.MouseButton1Click)
			fire(q.button.Activated, q.obj, 1)
		end
	end
	fire(game:GetService("UserInputService").InputEnded, q.obj, q.button ~= nil)
end
-- Down and up again at once.
function api.input(kind, key, x, y)
	api.press(kind, key, x, y, "quick")
	api.release(kind, key, x, y, "quick")
end
function api.attribute(name, value) workspace:SetAttribute(name, value) end

local function flushDeferred()
	local n = 0
	while #deferred > 0 do
		local d = deferred
		deferred = {}
		for _, e in d do resume(e[1], table.unpack(e[2], 1, e[2].n)) end
		n += 1
		assert(n < 100, "task.defer re-entrancy limit")
	end
end
-- One frame: simulation first, then what is drawn from it.
function api.advance(dt)
	now += dt
	stepStart = os.clock()
	local rs = game:GetService("RunService")
	fire(rs.PreAnimation, dt)
	animate()
	fire(rs.Stepped, now, dt)
	fire(rs.PreSimulation, dt)
	physics(dt)
	pose()
	fire(rs.PostSimulation, dt)
	local due = {}
	for i = #waiting, 1, -1 do if waiting[i].at <= now + 1e-9 then table.insert(due, table.remove(waiting, i)) end end
	table.sort(due, function(a, b) return a.at < b.at end)
	for _, w in due do
		if w.from then resume(w.co, now - w.from) else resume(w.co, table.unpack(w.args, 1, w.args.n)) end
	end
	fire(rs.Heartbeat, dt)
	flushDeferred()
	local moved = false -- the engine's camera runs at priority 200
	for _, s in table.clone(steps) do
		if s.prio > 200 and not moved then
			moved = true
			follow()
		end
		task.spawn(s.f, dt)
	end
	if not moved then follow() end
	fire(rs.RenderStepped, dt)
	fire(rs.PreRender, dt)
	flushDeferred()
end

local GUIPROPS = {
	"AnchorPoint", "Position", "Size", "Rotation", "BackgroundColor3", "BackgroundTransparency", "BorderSizePixel", "Visible", "ZIndex", "ClipsDescendants", "LayoutOrder",
	"Text", "TextColor3", "TextTransparency", "TextSize", "Font", "TextXAlignment", "TextYAlignment", "TextStrokeTransparency", "GroupTransparency", "GroupColor3",
	"CornerRadius", "Color", "Thickness", "Transparency", "ApplyStrokeMode", "LineJoinMode", "BorderStrokePosition", "Enabled", "Offset", "DisplayOrder", "CanvasSize", "Face", "Adornee", "AlwaysOnTop", "LightInfluence", "StudsOffset", "StudsOffsetWorldSpace", "TextScaled", "MaxDistance", "ScreenInsets", "Ambient", "LightColor", "LightDirection",
}
local function enc(v)
	local t = typeOf(v)
	if t == "number" then return string.format("%.5g", v)
	elseif t == "boolean" then return if v then "1" else "0"
	elseif t == "string" then return (string.gsub(string.gsub(v, "\t", " "), "\n", "\1"))
	elseif t == "Color3" then return string.format("%.4f,%.4f,%.4f", v.R, v.G, v.B)
	elseif t == "Vector2" then return string.format("%g,%g", v.X, v.Y)
	elseif t == "Vector3" then return string.format("%g,%g,%g", v.X, v.Y, v.Z)
	elseif t == "UDim" then return string.format("%g,%g", v.Scale, v.Offset)
	elseif t == "UDim2" then return string.format("%.6g,%.6g,%.6g,%.6g", v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset)
	elseif t == "EnumItem" then return v.Name
	elseif t == "Instance" then return tostring(v._id)
	elseif t == "ColorSequence" then
		local o = {}
		for _, k in v.Keypoints do table.insert(o, string.format("%.4f:%.4f:%.4f:%.4f", k.Time, k.Value.R, k.Value.G, k.Value.B)) end
		return table.concat(o, ";")
	elseif t == "NumberSequence" then
		local o = {}
		for _, k in v.Keypoints do table.insert(o, string.format("%.4f:%.4f", k.Time, k.Value)) end
		return table.concat(o, ";")
	end
	error("cannot encode " .. t)
end
local MATS = { Neon = "N", ForceField = "F", Glass = "G" }
local SHAPE = { Block = "B", Ball = "S", Cylinder = "C", Wedge = "W", CornerWedge = "K" }
function api.flush()
	local out = {}
	for _, id in removed do if not objects[id] then table.insert(out, "D\t" .. id) end end
	table.clear(removed)
	for o in dirty do
		moved[o] = nil
		local k = o._kind
		if k == "part" then
			local shape = if o._c == "WedgePart" then "W" elseif o._c == "CornerWedgePart" then "K" else SHAPE[o.Shape.Name]
			local c, s, col = o.CFrame, o.Size, o.Color
			local vf = viewportOf(o)
			local hl = vf or o._par
			table.insert(out, string.format((if vf then "V" else "P") .. "\t%d\t%s\t%s\t%.4f\t%.4f\t%.4f\t%.4f\t%.4g\t%.4g\t%.4g\t%.3f\t%.3f\t%.3f\t%.5f\t%.5f\t%.5f\t%.5f\t%.5f\t%.5f\t%.5f\t%.5f\t%.5f\t%d",
				o._id, shape, MATS[o.Material.Name] or "P", o.Transparency, col.R, col.G, col.B, s.X, s.Y, s.Z,
				c[1], c[2], c[3], c[4], c[5], c[6], c[7], c[8], c[9], c[10], c[11], c[12], hl and hl._id or 0))
		elseif k == "gui" or k == "fx" or k == "hl" then
			local row = { "G", tostring(o._id), o._c, tostring(o._par._id) }
			if k == "gui" then
				for _, n in GUIPROPS do
					if o._props[n] then
						local v = if n == "CanvasSize" then R.canvas(o) else o[n]
						if v ~= nil then table.insert(row, n .. "=" .. enc(v)) end
					end
				end
			else
				for n, v in o._p do if n ~= "Name" and v ~= nil then table.insert(row, n .. "=" .. enc(v)) end end
			end
			table.insert(out, table.concat(row, "\t"))
		elseif k == "light" then
			table.insert(out, table.concat({ "L", enc(o.OutdoorAmbient), enc(o.Ambient), enc(o.Brightness), enc(o.ClockTime), enc(o.GeographicLatitude), enc(o.FogColor), enc(o.FogStart), enc(o.FogEnd), enc(o.ExposureCompensation), enc(o.ColorShift_Top) }, "\t"))
		elseif k == "cam" then
			local c = o.CFrame
			local vf = viewportOf(o)
			if vf or o == camera then
				table.insert(out, string.format("%s\t%.5f\t%.4f\t%.4f\t%.4f\t%s", if vf then "W\t" .. vf._id else "K", o.FieldOfView, c[1], c[2], c[3], table.concat(c, "\t", 4, 12)))
			end
		end
	end
	table.clear(dirty)
	for o in moved do
		local c = o.CFrame
		table.insert(out, string.format("M\t%d\t%.3f\t%.3f\t%.3f\t%.5f\t%.5f\t%.5f\t%.5f\t%.5f\t%.5f\t%.5f\t%.5f\t%.5f", o._id, c[1], c[2], c[3], c[4], c[5], c[6], c[7], c[8], c[9], c[10], c[11], c[12]))
	end
	table.clear(moved)
	return table.concat(out, "\n")
end
function api.stats()
	local n, byClass = 0, {}
	for _, o in objects do n += 1 byClass[o._c] = (byClass[o._c] or 0) + 1 end
	local s = {}
	for c, k in byClass do table.insert(s, c .. "=" .. k) end
	table.sort(s)
	return string.format("live=%d connections=%d waiting=%d errors=%d | %s", n, connections, #waiting, #errors, table.concat(s, " "))
end
function api.read(name) local v = workspace:GetAttribute(name) return if v == nil then "" else tostring(v) end
-- Parts under each folder, for keeping an eye on the budget.
function api.census()
	local out = {}
	local function count(o) local n = if o:IsA("BasePart") then 1 else 0 for _, c in o:GetChildren() do n += count(c) end return n end
	local function walk(o, depth, path)
		for _, c in o:GetChildren() do
			if c:IsA("Folder") or c:IsA("Model") then
				local n = count(c)
				if n > 300 then table.insert(out, path .. c.Name .. " " .. n) if depth < 3 then walk(c, depth + 1, path .. "  ") end end
			end
		end
	end
	walk(workspace, 0, "")
	return table.concat(out, "\n")
end
-- Every label a player could read right now, and where the camera is.
function api.texts()
	local out = {}
	local function walk(o)
		if o:IsA("ScreenGui") and not o.Enabled then return end
		if o:IsA("GuiObject") and not o.Visible then return end
		if (o:IsA("TextLabel") or o:IsA("TextButton")) and o.TextTransparency < 0.95 and o.Text ~= "" then table.insert(out, o.Name .. "=" .. o.Text) end
		for _, c in o:GetChildren() do walk(c) end
	end
	walk(game:GetService("Players").LocalPlayer:FindFirstChild("PlayerGui"))
	return table.concat(out, "\n")
end
function api.camera()
	local p, l = camera.CFrame.Position, camera.CFrame.LookVector
	return string.format("%.3f %.3f %.3f %.4f %.4f %.4f", p.X, p.Y, p.Z, l.X, l.Y, l.Z)
end
function api.time() return now end
R.api = api
R.time = function() return now end
local EPOCH = 1790000000
-- game time plus whatever the current step has really taken, so code that watches its own budget works
R.os = { clock = function() return now + (os.clock() - stepStart) end, time = function(t) return if t then os.time(t) else math.floor(EPOCH + (R.skipped or 0) + now) end, date = os.date }
return R
