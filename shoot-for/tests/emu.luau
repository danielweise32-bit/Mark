--!nocheck
-- A strict, headless stand-in for the Roblox engine, used to run the real place file.
-- It is NOT Roblox: no physics, no rendering, no real networking. What it does do is fail loudly
-- when a script touches a member that does not exist, assigns the wrong type, sends something a
-- RemoteEvent cannot carry, or errors in any thread, and it runs server and clients together on
-- one virtual clock.
local roblox, fs, serde, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/serde"), require("@lune/luau")
local API = serde.decode("json", fs.readFile("tests/api.json"))
local V3, CF, V2, UD2, Enum = roblox.Vector3, roblox.CFrame, roblox.Vector2, roblox.UDim2, roblox.Enum

local Emu = { now = 1000, epoch = 1790000000, latency = 0.05, deferred = false, errors = {}, warnings = {}, remoteCalls = 0, remoteBytes = 0, stats = {}, sides = {}, studio = false }
local side = nil -- side whose code is running
local ALL = {} -- classes with inheritance flattened
local function class(name)
	if ALL[name] then return ALL[name] end
	local raw = API[name]
	if not raw then return nil end
	local c = { name = name, m = {}, is = { [name] = true }, tags = {} }
	local up = class(raw.s)
	if up then
		for k, v in up.m do c.m[k] = v end
		for k in up.is do c.is[k] = true end
	end
	for k, v in raw.m do c.m[k] = v end
	for _, t in raw.t do c.tags[t] = true end
	ALL[name] = c
	return c
end

----------------------------------------------------------------------------------- threads
local threadSide = setmetatable({}, { __mode = "k" })
local waiting, deferredQ = {}, {}
local function report(err, th)
	local key = tostring(err):match("[^\n]+")
	Emu.seen = Emu.seen or {}
	Emu.seen[key] = (Emu.seen[key] or 0) + 1
	if Emu.seen[key] > 1 then return end -- one report per distinct fault
	table.insert(Emu.errors, { side = side and side.name or "?", msg = tostring(err) .. "\n" .. debug.traceback(th) })
end
local cancelled = setmetatable({}, { __mode = "k" })
local function resume(th, ...)
	if cancelled[th] then return end
	local s = threadSide[th]
	if s and s.dead then return end
	local old = side
	side = s
	local ok, err = coroutine.resume(th, ...)
	if not ok then report(err, th) end
	side = old
end
local function thread(f)
	local th = if type(f) == "thread" then f else coroutine.create(f)
	threadSide[th] = threadSide[th] or side
	return th
end
local task = {}
function task.spawn(f, ...) local th = thread(f); resume(th, ...); return th end
function task.defer(f, ...) local th = thread(f); table.insert(deferredQ, { th, ... }); return th end
function task.delay(t, f, ...) local th = thread(f); table.insert(waiting, { at = Emu.now + (t or 0), th = th, args = { ... }, from = Emu.now }); return th end
function task.wait(t)
	local th = coroutine.running()
	table.insert(waiting, { at = Emu.now + (t or 0), th = th, from = Emu.now, isWait = true })
	return coroutine.yield()
end
function task.cancel(th) cancelled[th] = true end

----------------------------------------------------------------------------------- signals
local Signal = {}
Signal.__index = Signal
local function newSignal(name) return setmetatable({ _type = "RBXScriptSignal", name = name, list = {} }, Signal) end
function Signal:Connect(fn)
	assert(type(fn) == "function", "Connect expects a function")
	local c = { _type = "RBXScriptConnection", fn = fn, side = side, Connected = true }
	c.Disconnect = function(self) self.Connected = false; local i = table.find(self.sig.list, self); if i then table.remove(self.sig.list, i) end end
	c.sig = self
	table.insert(self.list, c)
	return c
end
function Signal:Once(fn) local c; c = self:Connect(function(...) c:Disconnect(); fn(...) end); return c end
function Signal:Wait() local th = coroutine.running(); self:Once(function(...) resume(th, ...) end); return coroutine.yield() end
-- only = deliver to this side alone
function Signal:fire(only, ...)
	for _, c in table.clone(self.list) do
		if c.Connected and not (c.side and c.side.dead) and (only == nil or c.side == only) then
			local th = coroutine.create(c.fn)
			threadSide[th] = c.side
			if Emu.deferred and not self.frame then table.insert(deferredQ, { th, ... }) else resume(th, ...) end
		end
	end
end

----------------------------------------------------------------------------------- instances
local MT = {}
local methods, getters, setters, defaults = {}, {}, {}, {}
local function isInst(v) return type(v) == "table" and getmetatable(v) == MT end
local function robloxTypeof(v)
	if type(v) == "table" then
		if getmetatable(v) == MT then return "Instance" end
		return rawget(v, "_type") or "table"
	end
	return typeof(v)
end
Emu.typeof = robloxTypeof
Emu.isInst = isInst
local tagged = {}
local function rawNew(className)
	return setmetatable({ _class = className, _def = class(className), _p = {}, _kids = {}, _parent = nil, _name = className, _sig = {}, _attr = {}, _tags = {} }, MT)
end
Emu.rawNew = rawNew
local FALLBACK = {
	Humanoid = { Health = 100, MaxHealth = 100, WalkSpeed = 18, AutoRotate = true }, Player = { UserId = 0, DisplayName = "" }, UserInputService = { TouchEnabled = false, KeyboardEnabled = true, MouseEnabled = true, GamepadEnabled = false, MouseBehavior = Enum.MouseBehavior.Default, MouseIconEnabled = true },
	Camera = { ViewportSize = V2.new(1280, 720) },
	ViewportFrame = { ImageColor3 = roblox.Color3.new(1, 1, 1), ImageTransparency = 0 },
}
local function default(className, k, def)
	local c = defaults[className]
	if not c then c = {}; defaults[className] = c end
	if c[k] ~= nil then return c[k].v end
	local v
	if FALLBACK[className] and FALLBACK[className][k] ~= nil then v = FALLBACK[className][k]
	else
		local ok, r = pcall(function() return roblox.Instance.new(className)[k] end)
		if ok and typeof(r) ~= "Instance" then v = r
		elseif def[2] == "P" then v = if def[3] == "bool" then false elseif def[3] == "string" then "" else 0
		elseif def[3] == "Vector3" then v = V3.zero
		elseif def[3] == "Color3" then v = roblox.Color3.new(1, 1, 1) end
	end
	c[k] = { v = v }
	return v
end
Emu.default = default

local NUM = { int = true, float = true, double = true, int64 = true }
local function typeOk(def, v)
	local cat, ty = def[2], def[3]
	if cat == "P" then
		if ty == "bool" then return type(v) == "boolean" elseif ty == "string" then return type(v) == "string" elseif NUM[ty] then return type(v) == "number" and v == v end
		return true
	elseif cat == "E" then return typeof(v) == "EnumItem" and tostring(v):sub(1, 6 + #ty) == "Enum." .. ty .. "."
	elseif cat == "C" then return v == nil or (isInst(v) and v._def.is[ty] == true)
	end
	if ty == "ContentId" then return type(v) == "string" end
	if ty == "Content" then return robloxTypeof(v) == "Content" end
	if ty:sub(1, 9) == "Optional" then return true end
	return robloxTypeof(v) == ty
end
local function badNumber(v)
	local t = typeof(v)
	if t == "Vector3" then return v.X ~= v.X or v.Y ~= v.Y or v.Z ~= v.Z or math.abs(v.X) == math.huge or math.abs(v.Y) == math.huge end
	if t == "CFrame" then for _, n in { v:GetComponents() } do if n ~= n or math.abs(n) == math.huge then return true end end end
	return false
end

local function sig(o, k) local s = o._sig[k]; if not s then s = newSignal(k); o._sig[k] = s end; return s end
local function inGame(o) while o do if o == Emu.game then return true end; o = o._parent end; return false end
Emu.inGame = inGame

function MT.__index(o, k)
	if type(k) ~= "string" then error(("invalid index %s on %s"):format(tostring(k), o._name), 2) end
	if string.byte(k) == 95 then return nil end -- emulator's own fields
	if k == "Name" then return o._name elseif k == "Parent" then return o._parent elseif k == "ClassName" then return o._class end
	local d = o._def.m[k]
	if d then
		local kind = d[1]
		if kind == "P" then
			local g = getters[k]
			if g then local v, handled = g(o); if handled then return v end end
			local v = o._p[k]
			if v ~= nil then return v end
			return default(o._class, k, d)
		elseif kind == "F" then
			local f = methods[k]
			if not f then error(("emulator: method %s:%s not implemented"):format(o._class, k), 2) end
			return f
		elseif kind == "E" then return sig(o, k) end
		error("callback member " .. k .. " is write-only", 2)
	end
	for _, c in o._kids do if c._name == k then return c end end
	error(("%s is not a valid member of %s \"%s\""):format(k, o._class, o._name), 2)
end
function MT.__newindex(o, k, v)
	if type(k) == "string" and string.byte(k) == 95 then rawset(o, k, v); return end
	if k == "Name" then assert(type(v) == "string", "Name must be a string"); o._name = v; return end
	if k == "Parent" then return Emu.setParent(o, v) end
	local d = o._def.m[k]
	if not d or (d[1] ~= "P" and d[1] ~= "C") then error(("%s is not a valid member of %s \"%s\""):format(tostring(k), o._class, o._name), 2) end
	if d[1] == "P" then
		if d[4] == 1 then error(("Unable to assign property %s of %s. Property is read only"):format(k, o._class), 2) end
		if not typeOk(d, v) then error(("invalid value for %s.%s: expected %s, got %s (%s)"):format(o._class, k, d[3], robloxTypeof(v), tostring(v)), 2) end
		if badNumber(v) then error(("NaN or infinite value assigned to %s.%s on %s"):format(o._class, k, o._name), 2) end
		if k == "CFrame" and o._def.is.BasePart and v.Y < -290 then error("part parked below FallenPartsDestroyHeight: " .. o._name, 2) end
	end
	local s = setters[k]
	if s and s(o, v) then return end
	local old = o._p[k]
	o._p[k] = v
	local ps = o._sig["changed:" .. k]
	if ps and old ~= v then ps:fire(nil) end
end
MT.__tostring = function(o) return o._name end

function Emu.setParent(o, p)
	if o._dead and p ~= nil then error(("The Parent property of %s is locked, current parent: NULL"):format(o._name), 3) end
	if p ~= nil and not isInst(p) then error("invalid Parent for " .. o._name .. ": " .. robloxTypeof(p), 3) end
	local q = p
	while q do if q == o then error("Attempt to set " .. o._name .. " as an ancestor of itself", 3) end; q = q._parent end
	local old = o._parent
	if old == p then return end
	if old then
		local i = table.find(old._kids, o)
		if i then table.remove(old._kids, i) end
	end
	o._parent = p
	if p then
		table.insert(p._kids, o)
		if p._sig.ChildAdded then p._sig.ChildAdded:fire(nil, o) end
	end
	if o._joint ~= nil or o._class == "Motor6D" or o._class == "Weld" then Emu.rejoin(o) end
end

local function newInstance(name, parent)
	local c = class(name)
	if not c or c.tags.NotCreatable then error("Unable to create an Instance of type \"" .. tostring(name) .. "\"", 2) end
	local o = rawNew(name)
	Emu.stats[name] = (Emu.stats[name] or 0) + 1
	if parent then o.Parent = parent end
	return o
end
Emu.new = newInstance

------------------------------------------------------------------------- tree methods
local function descend(o, fn) for _, c in o._kids do fn(c); descend(c, fn) end end
Emu.descend = descend
function methods.IsA(o, n) return o._def.is[n] == true end
function methods.GetChildren(o) return table.clone(o._kids) end
function methods.GetDescendants(o) local t = {}; descend(o, function(c) table.insert(t, c) end); return t end
function methods.FindFirstChild(o, n, rec)
	assert(type(n) == "string", "FindFirstChild expects a string")
	for _, c in o._kids do if c._name == n then return c end end
	if rec then for _, c in o._kids do local r = methods.FindFirstChild(c, n, true); if r then return r end end end
	return nil
end
function methods.FindFirstChildOfClass(o, n) for _, c in o._kids do if c._class == n then return c end end; return nil end
function methods.FindFirstChildWhichIsA(o, n, rec)
	for _, c in o._kids do if c._def.is[n] then return c end; if rec then local r = methods.FindFirstChildWhichIsA(c, n, true); if r then return r end end end
	return nil
end
function methods.WaitForChild(o, n, timeout)
	local c = methods.FindFirstChild(o, n)
	local t0 = Emu.now
	while not c do
		if Emu.now - t0 > (timeout or 6) then
			if timeout then return nil end
			error("Infinite yield possible on " .. o._name .. ":WaitForChild(\"" .. n .. "\")", 2)
		end
		task.wait()
		c = methods.FindFirstChild(o, n)
	end
	return c
end
function methods.Destroy(o)
	if o._dead then return end
	if o._sig.Destroying then o._sig.Destroying:fire(nil) end
	Emu.setParent(o, nil)
	o._dead = true
	for _, c in table.clone(o._kids) do methods.Destroy(c) end
	for _, s in o._sig do for _, c in table.clone(s.list) do c:Disconnect() end end
end
function methods.ClearAllChildren(o) for _, c in table.clone(o._kids) do methods.Destroy(c) end end
function methods.IsDescendantOf(o, p) local q = o._parent; while q do if q == p then return true end; q = q._parent end; return false end
function methods.GetFullName(o) local s = o._name; local q = o._parent; while q and q ~= Emu.game do s = q._name .. "." .. s; q = q._parent end; return s end
local ATTR = { string = true, boolean = true, number = true, Vector3 = true, Vector2 = true, Color3 = true, UDim2 = true, CFrame = true, NumberRange = true, NumberSequence = true, ColorSequence = true, BrickColor = true, UDim = true, EnumItem = true }
function methods.GetAttribute(o, k) return o._attr[k] end
function methods.GetAttributes(o) return table.clone(o._attr) end
function methods.SetAttribute(o, k, v)
	if v ~= nil and not ATTR[robloxTypeof(v)] then error("Attribute " .. k .. " cannot hold " .. robloxTypeof(v), 2) end
	if o._attr[k] == v then return end
	o._attr[k] = v
	local s = o._sig["attr:" .. k]
	if s then s:fire(nil) end
end
function methods.GetAttributeChangedSignal(o, k) return sig(o, "attr:" .. k) end
function methods.GetPropertyChangedSignal(o, k)
	local d = o._def.m[k]
	if not d or d[1] ~= "P" then error(k .. " is not a valid property of " .. o._class, 2) end
	if k == "ViewportSize" then return sig(o, "changed:" .. k) end
	return sig(o, "changed:" .. k)
end
function methods.AddTag(o, t) if not o._tags[t] then o._tags[t] = true; tagged[t] = tagged[t] or {}; table.insert(tagged[t], o) end end
function methods.HasTag(o, t) return o._tags[t] == true end
function methods.GetTags(o) local l = {}; for t in o._tags do table.insert(l, t) end; return l end
function methods.GetTagged(_, t) local l = {}; for _, o in tagged[t] or {} do if inGame(o) then table.insert(l, o) end end; return l end
function methods.Clone(o)
	local map, list = {}, {}
	local function copy(s)
		local n = rawNew(s._class)
		n._name = s._name
		for k, v in s._p do n._p[k] = v end
		n._cf, n._scale = s._cf, s._scale
		n._attr = table.clone(s._attr)
		for t in s._tags do methods.AddTag(n, t) end
		map[s] = n
		table.insert(list, n)
		for _, c in s._kids do local k = copy(c); k._parent = n; table.insert(n._kids, k) end
		return n
	end
	local n = copy(o)
	for _, i in list do
		for k, v in i._p do if isInst(v) and map[v] then i._p[k] = map[v] end end
	end
	for _, i in list do if i._class == "Motor6D" or i._class == "Weld" then Emu.rejoin(i) end end
	Emu.stats.cloned = (Emu.stats.cloned or 0) + #list
	return n
end

------------------------------------------------------------------------- parts and joints
function Emu.rejoin(j)
	local p1 = j._p.Part1
	if j._bound and j._bound ~= p1 then j._bound._joint = nil; j._bound = nil end
	if p1 then
		if j._parent then p1._joint = j; j._bound = p1 elseif p1._joint == j then p1._joint = nil end
	end
end
setters.Part0 = function(j, v) j._p.Part0 = v; Emu.rejoin(j); return true end
setters.Part1 = function(j, v) j._p.Part1 = v; Emu.rejoin(j); return true end
local ID = CF.new()
local function partCF(p)
	local j = p._joint
	if j then
		local a = j._p.Part0
		if a then
			local cf = partCF(a) * (j._p.C0 or ID)
			local tr = j._tr
			if tr then cf *= tr end
			local c1 = j._p.C1
			if c1 then cf *= c1:Inverse() end
			return cf
		end
	end
	return p._cf or ID
end
Emu.partCF = partCF
getters.Transform = function(j) return j._tr or ID, true end
setters.Transform = function(j, v) j._tr = v; return true end
getters.CFrame = function(o)
	if o._def.is.BasePart then return partCF(o), true end
	if o._class == "Camera" then return o._p.CFrame or ID, true end
	if o._class == "Attachment" then return o._p.CFrame or ID, true end
end
setters.CFrame = function(o, v)
	if not o._def.is.BasePart then return false end
	local root = o
	if o._joint then
		while root._joint and root._joint._p.Part0 do root = root._joint._p.Part0 end
		root._cf = v * partCF(o):Inverse() * partCF(root)
	else
		o._cf = v
	end
	return true
end
getters.Position = function(o)
	if o._def.is.BasePart then return partCF(o).Position, true end
	if o._class == "Attachment" then return (o._p.CFrame or ID).Position, true end
end
setters.Position = function(o, v)
	if o._def.is.BasePart then setters.CFrame(o, partCF(o).Rotation + v); return true end
	if o._class == "Attachment" then o._p.CFrame = (o._p.CFrame or ID).Rotation + v; return true end
	return false
end
getters.WorldCFrame = function(o) if o._parent and o._parent._def.is.BasePart then return partCF(o._parent) * (o._p.CFrame or ID), true end; return o._p.CFrame or ID, true end
getters.WorldPosition = function(o) return (getters.WorldCFrame(o)).Position, true end
getters.AssemblyLinearVelocity = function(o) return o._p.AssemblyLinearVelocity or V3.zero, true end
setters.Size = function(o, v)
	if o._def.is.BasePart then o._p.Size = V3.new(math.clamp(v.X, 0.001, 2048), math.clamp(v.Y, 0.001, 2048), math.clamp(v.Z, 0.001, 2048)); return true end
	return false
end

local function modelParts(m) local l = {}; descend(m, function(c) if c._def.is.BasePart then table.insert(l, c) end end); return l end
local function bounds(m, base)
	local lo, hi = V3.one * 1e9, V3.one * -1e9
	for _, p in modelParts(m) do
		local cf = base:ToObjectSpace(partCF(p))
		local s = p.Size / 2
		local _, _, _, a, b, c, d, e, f, g, h, i = cf:GetComponents()
		local ex = V3.new(math.abs(a) * s.X + math.abs(b) * s.Y + math.abs(c) * s.Z, math.abs(d) * s.X + math.abs(e) * s.Y + math.abs(f) * s.Z, math.abs(g) * s.X + math.abs(h) * s.Y + math.abs(i) * s.Z)
		lo, hi = lo:Min(cf.Position - ex), hi:Max(cf.Position + ex)
	end
	return lo, hi
end
local function pivot(m) if m._def.is.BasePart then return partCF(m) end; local r = m._p.PrimaryPart; if r then return partCF(r) end; local lo, hi = bounds(m, ID); return CF.new((lo + hi) / 2) end
function methods.GetPivot(m) return pivot(m) end
function methods.GetExtentsSize(m) local lo, hi = bounds(m, pivot(m).Rotation); return hi - lo end
function methods.GetBoundingBox(m) local b = pivot(m); local lo, hi = bounds(m, b); return b * CF.new((lo + hi) / 2), hi - lo end
function methods.PivotTo(m, cf)
	assert(typeof(cf) == "CFrame", "PivotTo expects a CFrame")
	local d = cf * pivot(m):Inverse()
	for _, p in modelParts(m) do if not p._joint then p._cf = d * (p._cf or ID) end end
end
function methods.GetScale(m) return m._scale or 1 end
function methods.ScaleTo(m, s)
	if type(s) ~= "number" or s ~= s or s <= 0 then error("ScaleTo needs a positive number, got " .. tostring(s), 2) end
	local k = s / (m._scale or 1)
	m._scale = s
	Emu.stats.scaleTo = (Emu.stats.scaleTo or 0) + 1
	local base = pivot(m)
	local function sc(cf) return CF.new(cf.Position * k) * cf.Rotation end
	descend(m, function(c)
		if c._def.is.BasePart then
			c._p.Size = c.Size * k
			if not c._joint then c._cf = base * sc(base:ToObjectSpace(c._cf or ID)) end
		elseif c._class == "Motor6D" or c._class == "Weld" then
			if c._p.C0 then c._p.C0 = sc(c._p.C0) end
			if c._p.C1 then c._p.C1 = sc(c._p.C1) end
		elseif c._class == "Attachment" and c._p.CFrame then c._p.CFrame = sc(c._p.CFrame) end
	end)
end
function methods.BulkMoveTo(_, ps, cfs, mode)
	assert(#ps == #cfs, "BulkMoveTo: list lengths differ")
	Emu.stats.bulk = (Emu.stats.bulk or 0) + #ps
	for i, p in ps do
		if not isInst(p) or not p._def.is.BasePart then error("BulkMoveTo: not a part", 2) end
		if badNumber(cfs[i]) then error("BulkMoveTo: NaN CFrame for " .. p._name, 2) end
		p._cf = cfs[i]
	end
end

------------------------------------------------------------------------- raycast (static map only)
local grid, CELL = nil, 20
local function buildGrid(root)
	grid = { cells = {}, n = 0 }
	descend(root, function(p)
		if p._def.is.BasePart and p.CanQuery then
			local cf, s = partCF(p), p.Size / 2
			local x, y, z, a, b, c, d, e, f, g, h, i = cf:GetComponents()
			local ex, ez = math.abs(a) * s.X + math.abs(b) * s.Y + math.abs(c) * s.Z, math.abs(g) * s.X + math.abs(h) * s.Y + math.abs(i) * s.Z
			local rec = { p = p, x = x, y = y, z = z, a = a, b = b, c = c, d = d, e = e, f = f, g = g, h = h, i = i, sx = s.X, sy = s.Y, sz = s.Z }
			grid.n += 1
			for cx = math.floor((x - ex) / CELL), math.floor((x + ex) / CELL) do
				for cz = math.floor((z - ez) / CELL), math.floor((z + ez) / CELL) do
					local key = cx * 10000 + cz
					local l = grid.cells[key]
					if not l then l = {}; grid.cells[key] = l end
					table.insert(l, rec)
				end
			end
		end
	end)
end
function methods.Raycast(ws, o, d, params)
	assert(typeof(o) == "Vector3" and typeof(d) == "Vector3", "Raycast expects Vector3s")
	Emu.stats.rays = (Emu.stats.rays or 0) + 1
	if params and params.FilterType == Enum.RaycastFilterType.Include and #params.FilterDescendantsInstances == 0 then return nil end
	if not grid then buildGrid(ws:FindFirstChild("Map")) end
	local ox, oy, oz, dx, dy, dz = o.X, o.Y, o.Z, d.X, d.Y, d.Z
	local best, bp = 1, nil
	local seen = {}
	local steps = math.max(1, math.ceil(math.sqrt(dx * dx + dz * dz) / (CELL * 0.5)))
	local last
	for s = 0, steps do
		local u = s / steps
		if bp and u > best + 2 / steps then break end
		for off = -1, 1 do
			local key = (math.floor((ox + dx * u) / CELL) + off) * 10000 + math.floor((oz + dz * u) / CELL)
			local l = grid.cells[key]
			if l and key ~= last then
				for _, r in l do
					if not seen[r] then
						seen[r] = true
						local rx, ry, rz = ox - r.x, oy - r.y, oz - r.z
						local lx, ly, lz = rx * r.a + ry * r.d + rz * r.g, rx * r.b + ry * r.e + rz * r.h, rx * r.c + ry * r.f + rz * r.i
						local vx, vy, vz = dx * r.a + dy * r.d + dz * r.g, dx * r.b + dy * r.e + dz * r.h, dx * r.c + dy * r.f + dz * r.i
						local t0, t1 = -math.huge, math.huge
						local inside = true
						for _, ax in { { lx, vx, r.sx }, { ly, vy, r.sy }, { lz, vz, r.sz } } do
							if math.abs(ax[2]) < 1e-9 then if math.abs(ax[1]) > ax[3] then inside = false end
							else
								local a, b = (-ax[3] - ax[1]) / ax[2], (ax[3] - ax[1]) / ax[2]
								if a > b then a, b = b, a end
								t0, t1 = math.max(t0, a), math.min(t1, b)
							end
						end
						if inside and t0 <= t1 and t0 >= 0 and t0 < best then best, bp = t0, r.p end
					end
				end
			end
		end
	end
	if not bp then return nil end
	return { _type = "RaycastResult", Distance = d.Magnitude * best, Position = o + d * best, Instance = bp, Normal = V3.yAxis, Material = bp.Material }
end
function methods.GetServerTimeNow() return Emu.epoch + Emu.now + (side and side.skew or 0) end

------------------------------------------------------------------------- remotes
local function pack(v, depth)
	local t = robloxTypeof(v)
	if depth > 12 then error("remote payload nested too deeply") end
	if t == "table" then
		if getmetatable(v) then error("cannot send a table with a metatable") end
		local out, hasNum, hasStr = {}, false, false
		local maxn = 0
		for k, x in v do
			if type(k) == "number" then hasNum = true; maxn = math.max(maxn, k) elseif type(k) == "string" then hasStr = true else error("cannot send table key of type " .. robloxTypeof(k)) end
			out[k] = pack(x, depth + 1)
		end
		if hasNum and hasStr then error("mixed table sent through a remote (string keys would be dropped)") end
		if hasNum and maxn ~= #v then error("sparse array sent through a remote (entries after the hole would be dropped)") end
		Emu.remoteBytes += 2
		return out
	elseif t == "function" or t == "thread" then error("cannot send a " .. t .. " through a remote") end
	Emu.remoteBytes += if t == "string" then #v + 2 elseif t == "Vector3" then 13 elseif t == "CFrame" then 20 elseif t == "boolean" then 2 else 9
	return v
end
local function packArgs(...) local a = table.pack(...); for i = 1, a.n do a[i] = pack(a[i], 0) end; return a end
local net = {}
local function post(remote, only, ...)
	Emu.remoteCalls += 1
	table.insert(net, { at = Emu.now + Emu.latency, r = remote, only = only, args = packArgs(...) })
end
function methods.FireServer(r, ...) assert(side.player, "FireServer called from the server"); post(r, Emu.server, side.player, ...) end
function methods.FireClient(r, player, ...)
	assert(side == Emu.server, "FireClient called from a client")
	assert(isInst(player) and player._class == "Player", "FireClient: player expected")
	if player._side then post(r, player._side, ...) end
end
function methods.FireAllClients(r, ...) assert(side == Emu.server); for _, s in Emu.sides do if s.player and not s.dead then post(r, s, ...) end end end
local realPack = pack
pack = function(v, depth) if isInst(v) then return v end; return realPack(v, depth) end

------------------------------------------------------------------------- services
local bound = {}
function methods.BindToRenderStep(_, name, prio, fn) table.insert(bound, { name = name, prio = prio, fn = fn, side = side }); table.sort(bound, function(a, b) return a.prio < b.prio end) end
function methods.UnbindFromRenderStep(_, name) for i, b in bound do if b.name == name and b.side == side then table.remove(bound, i); return end end end
function methods.IsServer() return side == Emu.server end
function methods.IsClient() return side ~= Emu.server end
function methods.IsStudio() return Emu.studio end
function methods.GetPlayers(p) local l = {}; for _, c in p._kids do if c._class == "Player" then table.insert(l, c) end end; return l end
function methods.GetPlayerByUserId(p, id) for _, c in p._kids do if c._class == "Player" and c.UserId == id then return c end end; return nil end
function methods.GetNameFromUserIdAsync(_, id) task.wait(0.1); return "User" .. id end
getters.LocalPlayer = function() return side and side.player, true end
getters.CurrentCamera = function(o) if o._class == "Workspace" then return side and side.camera, true end end
local perSide = { UserInputService = true, GuiService = true, StarterGui = true }
for _, k in { "MouseBehavior", "MouseIconEnabled", "TouchEnabled", "KeyboardEnabled", "MouseEnabled", "GamepadEnabled", "SelectedObject" } do
	getters[k] = function(o) if perSide[o._class] and side then local v = side.input[k]; if v == nil and k ~= "SelectedObject" then v = FALLBACK.UserInputService[k] end; return v, true end end
	setters[k] = function(o, v) if perSide[o._class] and side then side.input[k] = v; return true end end
end
function methods.GetMouseDelta() local d = side.input.delta; return if side.input.MouseBehavior == Enum.MouseBehavior.LockCenter then d else V2.zero end
function methods.GetLastInputType() return side.input.last end
function methods.SetCoreGuiEnabled(_, a, b) assert(typeof(a) == "EnumItem" and type(b) == "boolean") end
function methods.GetService(_, n) local s = methods.FindFirstChildOfClass(Emu.game, n); if s then return s end; if not class(n) or not class(n).tags.Service then error(n .. " is not a valid Service name", 2) end; s = rawNew(n); s._parent = Emu.game; table.insert(Emu.game._kids, s); return s end
local closers = {}
function methods.BindToClose(_, fn) table.insert(closers, { fn = fn, side = side }) end
function methods.Play(o) if o._class == "Sound" then Emu.stats.sounds = (Emu.stats.sounds or 0) + 1; if o.SoundId == "" then error("Sound played without an id") end; o._playing = true else Emu.startTween(o) end end
function methods.Stop(o) o._playing = false end
function methods.Cancel(t) t._live = false end
function methods.CreateEditableImage(_, opt)
	if Emu.noImages then error("CreateEditableImage is not available: enable Allow Mesh / Image APIs") end
	local o = rawNew("EditableImage"); o._size = opt.Size; return o
end
function methods.WritePixelsBuffer(o, pos, size, buf) assert(buffer.len(buf) == size.X * size.Y * 4, "pixel buffer has the wrong length"); o._pixels = buf end
function methods.Kick(p, msg) Emu.kicked = msg or ""; Emu.leave(p._side) end

-- DataStores: JSON-safe values only, optional outage
local stores = {}
Emu.stores = stores
local function storeCheck(v, path)
	local t = robloxTypeof(v)
	if t == "table" then
		local n, s = false, false
		for k, x in v do if type(k) == "number" then n = true elseif type(k) == "string" then s = true else error("DataStore key type " .. type(k)) end; storeCheck(x, path .. "." .. tostring(k)) end
		if n and s then error("DataStore: mixed table at " .. path) end
	elseif t ~= "string" and t ~= "number" and t ~= "boolean" and t ~= "nil" then error("DataStore cannot store " .. t .. " at " .. path)
	elseif t == "number" and v ~= v then error("DataStore: NaN at " .. path) end
end
local function deep(v) if type(v) ~= "table" then return v end; local o = {}; for k, x in v do o[k] = deep(x) end; return o end
Emu.deep = deep
local function getStore(name, cls) if Emu.dataDown == "all" then error("502: API Services rejected request") end; local k = cls .. name; if not stores[k] then stores[k] = { data = {} } end; local o = rawNew(cls); o._store = stores[k]; return o end
function methods.GetDataStore(_, n) return getStore(n, "DataStore") end
function methods.GetOrderedDataStore(_, n) return getStore(n, "OrderedDataStore") end
local function dsWait() task.wait(0.08); if Emu.dataDown then error("502: API Services rejected request") end end
function methods.UpdateAsync(o, k, fn) dsWait(); local new = fn(deep(o._store.data[k])); if new == nil then return nil end; storeCheck(new, k); o._store.data[k] = deep(new); Emu.stats.dsWrites = (Emu.stats.dsWrites or 0) + 1; return deep(new) end
function methods.GetAsync(o, k) dsWait(); return deep(o._store.data[k]) end
function methods.SetAsync(o, k, v) dsWait(); storeCheck(v, k); if o._class == "OrderedDataStore" then assert(type(v) == "number" and v % 1 == 0 and v >= 0, "OrderedDataStore needs a non-negative integer, got " .. tostring(v)) end; o._store.data[k] = v end
function methods.GetSortedAsync(o, asc, n) dsWait(); local l = {}; for k, v in o._store.data do table.insert(l, { key = k, value = v }) end; table.sort(l, function(a, b) return a.value > b.value end); local pg = rawNew("DataStorePages"); pg._list = { table.unpack(l, 1, math.min(n, #l)) }; return pg end
function methods.GetCurrentPage(o) return o._list end

------------------------------------------------------------------------- tweens
local tweens = {}
local ES = Enum.EasingStyle
local function bounceless(style, t)
	if style == ES.Linear then return t elseif style == ES.Quad then return t * t elseif style == ES.Quint then return t ^ 5 elseif style == ES.Back then return t * t * (2.70158 * t - 1.70158)
	elseif style == ES.Elastic then return if t <= 0 then 0 elseif t >= 1 then 1 else -(2 ^ (10 * t - 10)) * math.sin((t * 10 - 10.75) * 2 * math.pi / 3) end
	return t ^ 3
end
local function ease(info, t) if info.EasingDirection == Enum.EasingDirection.In then return bounceless(info.EasingStyle, t) end; return 1 - bounceless(info.EasingStyle, 1 - t) end
local function mix(a, b, u)
	if type(a) == "number" then return a + (b - a) * u end
	if typeof(a) == "UDim2" then return UD2.new(mix(a.X.Scale, b.X.Scale, u), mix(a.X.Offset, b.X.Offset, u), mix(a.Y.Scale, b.Y.Scale, u), mix(a.Y.Offset, b.Y.Offset, u)) end
	return a:Lerp(b, u)
end
function methods.Create(_, o, info, goal)
	assert(isInst(o), "TweenService:Create needs an Instance")
	for k, v in goal do
		local d = o._def.m[k]
		if not d or d[1] ~= "P" then error("TweenService:Create no property named '" .. k .. "' for object '" .. o._name .. "'", 2) end
		if not typeOk(d, v) then error("TweenService: wrong type for " .. k, 2) end
	end
	local t = rawNew("Tween")
	t._o, t._info, t._goal = o, info, goal
	return t
end
function Emu.startTween(t) t._t, t._from, t._live = 0, {}, true; for k in t._goal do t._from[k] = t._o[k] end
	for _, x in tweens do if x._o == t._o then for k in t._goal do if x._goal[k] ~= nil then x._skip = x._skip or {}; x._skip[k] = true end end end end
	table.insert(tweens, t) end
local function stepTweens(dt)
	for i = #tweens, 1, -1 do
		local t = tweens[i]
		if not t._live or t._o._dead then table.remove(tweens, i) else
			t._t += dt
			local u = math.min(1, t._t / math.max(1e-3, t._info.Time))
			local e = ease(t._info, u)
			for k, v in t._goal do if not (t._skip and t._skip[k]) then t._o[k] = if u >= 1 then v else mix(t._from[k], v, e) end end
			if u >= 1 then table.remove(tweens, i); sig(t, "Completed"):fire(nil) end
		end
	end
end

------------------------------------------------------------------------- GUI layout
local function find(o, cls) for _, c in o._kids do if c._class == cls then return c end end; return nil end
local function rect(o)
	local par = o._parent
	if not par then return { x = 0, y = 0, w = 0, h = 0, s = 1 } end
	if o._def.is.LayerCollector then
		local v = if o._class == "SurfaceGui" then { X = o._parent.Size.X * o.PixelsPerStud, Y = o._parent.Size.Y * o.PixelsPerStud } else (Emu.viewOf(o) or V2.new(1280, 720))
		return { x = 0, y = 0, w = v.X, h = v.Y, s = 1 }
	end
	local p = rect(par)
	local own = find(o, "UIScale")
	local k = if own then own.Scale else 1
	local size, pos, anchor = o.Size, o.Position, o.AnchorPoint
	local bw, bh = p.w, p.h
	if o.SizeConstraint == Enum.SizeConstraint.RelativeYY then bw = p.h elseif o.SizeConstraint == Enum.SizeConstraint.RelativeXX then bh = p.w end
	local w, h = (bw * size.X.Scale + size.X.Offset * p.s) * k, (bh * size.Y.Scale + size.Y.Offset * p.s) * k
	local ar = find(o, "UIAspectRatioConstraint")
	if ar then local a = ar.AspectRatio; if w / math.max(h, 1e-6) > a then w = h * a else h = w / a end end
	local x, y = p.x + p.w * pos.X.Scale + pos.X.Offset * p.s - anchor.X * w, p.y + p.h * pos.Y.Scale + pos.Y.Offset * p.s - anchor.Y * h
	local list = find(par, "UIListLayout")
	if list then
		y = p.y
		local pad = list.Padding.Offset * p.s
		local sibs = {}
		for i, c in par._kids do if c._def.is.GuiObject and c.Visible then table.insert(sibs, { c, i }) end end
		if list.SortOrder == Enum.SortOrder.LayoutOrder then table.sort(sibs, function(a, b) return if a[1].LayoutOrder == b[1].LayoutOrder then a[2] < b[2] else a[1].LayoutOrder < b[1].LayoutOrder end) end
		for _, c in sibs do if c[1] == o then break end; y += c[1].Size.Y.Offset * p.s + p.h * c[1].Size.Y.Scale + pad end
		x = if list.HorizontalAlignment == Enum.HorizontalAlignment.Center then p.x + (p.w - w) / 2 elseif list.HorizontalAlignment == Enum.HorizontalAlignment.Right then p.x + p.w - w else p.x
	end
	return { x = x, y = y, w = w, h = h, s = p.s * k }
end
Emu.rect = rect
getters.AbsoluteSize = function(o) local r = rect(o); return V2.new(r.w, r.h), true end
getters.AbsolutePosition = function(o) local r = rect(o); return V2.new(r.x, r.y), true end
function Emu.viewOf(gui) for _, s in Emu.sides do if s.player and methods.IsDescendantOf(gui, s.player) then return s.camera._p.ViewportSize end end; return nil end

------------------------------------------------------------------------- environment
local Rng = {}
Rng.__index = Rng
local function newRandom(seed)
	local s = seed or math.random(1, 2 ^ 30)
	return setmetatable({ _type = "Random", s = (math.floor(s) * 2654435 + 12345) % 2147483647 }, Rng)
end
function Rng:raw() self.s = (self.s * 48271 + 11) % 2147483647; return self.s / 2147483647 end
function Rng:NextNumber(a, b) local r = self:raw(); if a then return a + (b - a) * r end; return r end
function Rng:NextInteger(a, b) assert(b >= a, "NextInteger: max below min"); return a + math.min(b - a, math.floor(self:raw() * (b - a + 1))) end
function Rng:NextUnitVector() local z, a = self:raw() * 2 - 1, self:raw() * math.pi * 2; local r = math.sqrt(1 - z * z); return V3.new(r * math.cos(a), r * math.sin(a), z) end

local function strict(kind, fields) return function() return setmetatable({ _type = kind }, { __newindex = function(t, k, v) if not fields[k] then error(k .. " is not a member of " .. kind, 2) end; rawset(t, k, v) end }) end end
local rp = strict("RaycastParams", { FilterType = true, FilterDescendantsInstances = true, IgnoreWater = true, CollisionGroup = true, RespectCanCollide = true })

local function makeEnv(scriptInst, s)
	local env = {
		game = Emu.game, workspace = Emu.workspace, script = scriptInst, Enum = Enum, task = task, typeof = robloxTypeof, shared = {}, _G = {},
		Instance = { new = newInstance }, Random = { new = newRandom }, RaycastParams = { new = rp }, TweenInfo = { new = function(t, style, dir, r, rev, d) return { _type = "TweenInfo", Time = t or 1, EasingStyle = style or ES.Quad, EasingDirection = dir or Enum.EasingDirection.Out, RepeatCount = r or 0 } end },
		Content = { fromObject = function(o) assert(isInst(o)); return { _type = "Content", Object = o } end, fromUri = function(u) return { _type = "Content", Uri = u } end },
		os = { clock = function() return Emu.now end, time = function() return math.floor(Emu.epoch + Emu.now) end, date = os.date }, tick = function() return Emu.epoch + Emu.now end,
		print = function(...) if Emu.verbose then print("[" .. s.name .. "]", ...) end end,
		warn = function(...) local t = { ... }; for i, v in t do t[i] = tostring(v) end; table.insert(Emu.warnings, "[" .. s.name .. "] " .. table.concat(t, " ")) end,
		math = math, string = string, table = table, coroutine = coroutine, buffer = buffer, bit32 = bit32, utf8 = utf8, debug = debug, vector = vector,
		assert = assert, error = error, pcall = pcall, xpcall = xpcall, select = select, next = next, pairs = pairs, ipairs = ipairs, type = type, tostring = tostring, tonumber = tonumber, setmetatable = setmetatable, getmetatable = getmetatable, rawget = rawget, rawset = rawset, rawequal = rawequal, rawlen = rawlen, unpack = table.unpack,
	}
	for _, k in { "Vector3", "CFrame", "Vector2", "UDim2", "UDim", "Color3", "ColorSequence", "ColorSequenceKeypoint", "NumberSequence", "NumberSequenceKeypoint", "NumberRange", "BrickColor", "Rect", "Ray", "Font", "PhysicalProperties", "Region3" } do env[k] = roblox[k] end
	env.CFrame = Emu.CFrame
	env.require = function(m)
		if not isInst(m) or m._class ~= "ModuleScript" then error("require expects a ModuleScript", 2) end
		if s.modules[m] then if s.modules[m].loading then error("cyclic require of " .. m._name, 2) end; return s.modules[m].value end
		s.modules[m] = { loading = true }
		if s.stub and s.stub[m._name] then s.modules[m] = { value = s.stub[m._name] }; return s.modules[m].value end
		local f = Emu.compile(m, s)
		local v = f()
		if v == nil then error("module " .. m._name .. " returned nothing", 2) end
		s.modules[m] = { value = v }
		return v
	end
	-- anything else a script reaches for is a mistake
	return setmetatable(env, { __index = function(_, k) error("unknown global '" .. tostring(k) .. "'", 2) end })
end
function Emu.compile(m, s)
	return luau.load(m._p.Source, { debugName = methods.GetFullName(m), environment = makeEnv(m, s), injectGlobals = false })
end

------------------------------------------------------------------------- loading the place file
local PROPS = {
	BasePart = { "Size", "Color", "Material", "Transparency", "Anchored", "CanCollide", "CanQuery", "CanTouch", "CastShadow", "Massless" }, Part = { "Shape" }, Motor6D = { "C0", "C1" }, Weld = { "C0", "C1" }, Attachment = { "CFrame" }, Texture = { "Face", "StudsPerTileU", "StudsPerTileV", "Transparency", "Texture", "Color3" }, LuaSourceContainer = { "Source" }, Script = { "RunContext" },
	Lighting = { "Ambient", "OutdoorAmbient", "Brightness", "ClockTime", "GlobalShadows" }, Atmosphere = { "Density", "Color", "Decay", "Haze" }, ColorCorrectionEffect = { "Saturation", "Contrast", "TintColor" }, SpawnLocation = { "Duration", "Neutral" },
}
function Emu.load(path)
	local src = roblox.deserializePlace(fs.readFile(path))
	local refs = {}
	local count = 0
	local function id(i) return (i:GetFullName()) end
	local pending = {}
	local byKey = {}
	local function conv(i, parent, key)
		local o = rawNew(i.ClassName)
		count += 1
		o._name = i.Name
		o._parent = parent
		if parent then table.insert(parent._kids, o) end
		for cls, list in PROPS do
			if o._def.is[cls] then for _, k in list do local ok, v = pcall(function() return i[k] end); if ok and v ~= nil then o._p[k] = v end end end
		end
		if o._def.is.BasePart then o._cf = i.CFrame end
		for k, v in i:GetAttributes() do o._attr[k] = v end
		for _, t in i:GetTags() do methods.AddTag(o, t) end
		if i.ClassName == "Motor6D" or i.ClassName == "Weld" then table.insert(pending, { o, i }) end
		if i.ClassName == "Model" then table.insert(pending, { o, i }) end
		-- index parts by a private attribute so references can be resolved afterwards
		if o._def.is.BasePart then i:SetAttribute("__k", count); byKey[count] = o end
		for _, c in i:GetChildren() do conv(c, o) end
		return o
	end
	local g = rawNew("DataModel")
	g._name = "Game"
	Emu.game = g
	g._p.JobId = "job-1"
	for _, c in src:GetChildren() do conv(c, g) end
	for _, x in pending do
		local o, i = x[1], x[2]
		if i.ClassName == "Model" then local pp = i.PrimaryPart; if pp then o._p.PrimaryPart = byKey[pp:GetAttribute("__k")] end
		else
			local a, b = i.Part0, i.Part1
			o._p.Part0, o._p.Part1 = a and byKey[a:GetAttribute("__k")], b and byKey[b:GetAttribute("__k")]
			Emu.rejoin(o)
		end
	end
	for _, o in byKey do o._attr.__k = nil end
	Emu.workspace = methods.GetService(g, "Workspace")
	for _, n in { "Players", "ReplicatedStorage", "RunService", "SoundService", "UserInputService", "Lighting", "TweenService", "StarterGui" } do methods.GetService(g, n) end
	for _, n in { "RenderStepped", "Stepped", "Heartbeat" } do sig(methods.GetService(g, "RunService"), n).frame = true end
	return count
end

------------------------------------------------------------------------- sessions
function Emu.startServer()
	local s = { name = "server", modules = {}, input = {}, skew = 0 }
	Emu.server = s
	table.insert(Emu.sides, s)
	Emu.as(s, function()
		for _, x in methods.GetDescendants(methods.GetService(Emu.game, "ServerScriptService")) do
			if x._class == "Script" then task.spawn(Emu.compile(x, s)) end
		end
	end)
	return s
end
function Emu.as(s, fn, ...) local old = side; side = s; local r = table.pack(pcall(fn, ...)); side = old; if not r[1] then error(r[2], 0) end; return table.unpack(r, 2, r.n) end

-- Side that test code itself runs as (for calling into a client's modules directly).
function Emu.active(s) side = s end

-- The library's own CFrame.lookAt returns a wrong rotation, so it is replaced everywhere.
Emu.CFrame = setmetatable({ lookAt = function(a, b, up)
	local d = b - a
	if d.Magnitude == 0 then return CF.new(0 / 0, 0 / 0, 0 / 0) end
	local back = -d.Unit
	up = up or V3.yAxis
	if back:Cross(up).Magnitude < 1e-4 then up = if math.abs(back.X) < 0.9 then V3.xAxis else V3.zAxis end
	local right = up:Cross(back).Unit
	return CF.fromMatrix(a, right, back:Cross(right), back)
end }, { __index = CF })

local function rig(name, r15)
	local m = rawNew("Model")
	m._name = name
	local function part(n, size, pos, color) local p = rawNew("Part"); p._name = n; p._p.Size = size; p._cf = CF.new(pos); p._p.Color = roblox.Color3.fromRGB(color[1], color[2], color[3]); p._p.Anchored = false; p._parent = m; table.insert(m._kids, p); return p end
	local skin, shirt, pants = { 245, 205, 160 }, { 232, 84, 74 }, { 58, 84, 150 }
	local function joint(host, n, a, b, c0, c1) local j = rawNew("Motor6D"); j._name = n; j._p.C0, j._p.C1, j._p.Part0, j._p.Part1 = CF.new(c0), CF.new(c1), a, b; j._parent = host; table.insert(host._kids, j); Emu.rejoin(j) end
	local root = part("HumanoidRootPart", V3.new(2, 2, 1), V3.new(0, 5, 0), skin); root._p.Transparency = 1
	if r15 then
		local lt, ut, hd = part("LowerTorso", V3.new(2, 0.4, 1), V3.zero, pants), part("UpperTorso", V3.new(2, 1.6, 1), V3.zero, shirt), part("Head", V3.new(1.2, 1.2, 1.2), V3.zero, skin)
		joint(lt, "Root", root, lt, V3.new(0, -1, 0), V3.new(0, -0.2, 0)); joint(ut, "Waist", lt, ut, V3.new(0, 0.2, 0), V3.new(0, -0.8, 0)); joint(hd, "Neck", ut, hd, V3.new(0, 0.8, 0), V3.new(0, -0.6, 0))
		for _, s in { { "Right", 1 }, { "Left", -1 } } do
			local ua, la, h = part(s[1] .. "UpperArm", V3.new(1, 1.17, 1), V3.zero, shirt), part(s[1] .. "LowerArm", V3.new(1, 1.05, 1), V3.zero, skin), part(s[1] .. "Hand", V3.new(1, 0.3, 1), V3.zero, skin)
			joint(ua, s[1] .. "Shoulder", ut, ua, V3.new(s[2], 0.56, 0), V3.new(-0.5 * s[2], 0.39, 0)); joint(la, s[1] .. "Elbow", ua, la, V3.new(0, -0.33, 0), V3.new(0, 0.26, 0)); joint(h, s[1] .. "Wrist", la, h, V3.new(0, -0.5, 0), V3.new(0, 0.125, 0))
			local ul, ll, f = part(s[1] .. "UpperLeg", V3.new(1, 1.2, 1), V3.zero, pants), part(s[1] .. "LowerLeg", V3.new(1, 1.19, 1), V3.zero, pants), part(s[1] .. "Foot", V3.new(1, 0.3, 1), V3.zero, { 60, 50, 60 })
			joint(ul, s[1] .. "Hip", lt, ul, V3.new(0.5 * s[2], -0.2, 0), V3.new(0, 0.42, 0)); joint(ll, s[1] .. "Knee", ul, ll, V3.new(0, -0.4, 0), V3.new(0, 0.38, 0)); joint(f, s[1] .. "Ankle", ll, f, V3.new(0, -0.55, 0), V3.new(0, 0.1, 0))
		end
	else
		local t, hd = part("Torso", V3.new(2, 2, 1), V3.zero, shirt), part("Head", V3.new(1.2, 1.2, 1.2), V3.zero, skin)
		joint(root, "RootJoint", root, t, V3.zero, V3.zero); joint(t, "Neck", t, hd, V3.new(0, 1, 0), V3.new(0, -0.6, 0))
		for _, s in { { "Right", 1 }, { "Left", -1 } } do
			local a, l = part(s[1] .. " Arm", V3.new(1, 2, 1), V3.zero, skin), part(s[1] .. " Leg", V3.new(1, 2, 1), V3.zero, pants)
			joint(t, s[1] .. " Shoulder", t, a, V3.new(s[2], 0.5, 0), V3.new(-0.5 * s[2], 0.5, 0)); joint(t, s[1] .. " Hip", t, l, V3.new(s[2], -1, 0), V3.new(0.5 * s[2], 1, 0))
		end
	end
	m._p.PrimaryPart = root
	local h = rawNew("Humanoid"); h._parent = m; table.insert(m._kids, h)
	local bc = rawNew("BodyColors"); bc._parent = m; table.insert(m._kids, bc)
	bc._p.RightArmColor3 = roblox.Color3.fromRGB(245, 205, 160)
	return m
end
function Emu.spawnCharacter(player, r15)
	local old = player._p.Character
	if old then sig(player, "CharacterRemoving"):fire(nil, old); methods.Destroy(old) end
	local m = rig(player._name, r15 ~= false)
	Emu.setParent(m, Emu.workspace)
	player._p.Character = m
	sig(player, "CharacterAdded"):fire(nil, m)
	return m
end

function Emu.join(name, id, opt)
	opt = opt or {}
	local players = methods.GetService(Emu.game, "Players")
	local p = rawNew("Player")
	p._name = name
	p._p.UserId, p._p.DisplayName = id, name
	local s = { name = name, modules = {}, player = p, skew = opt.skew or 0, input = { last = Enum.UserInputType.MouseMovement, delta = V2.zero } }
	for k, v in opt.input or {} do s.input[k] = v end
	s.camera = rawNew("Camera")
	s.camera._p.ViewportSize = opt.view or V2.new(1280, 720)
	s.camera._p.FieldOfView = 70
	p._side = s
	for _, n in { "PlayerGui", "PlayerScripts", "Backpack" } do local f = rawNew(n); f._name = n; f._parent = p; table.insert(p._kids, f) end
	-- PlayerModule stand-in: records whether movement controls are enabled
	s.controls = true
	local pm = rawNew("ModuleScript"); pm._name = "PlayerModule"; Emu.setParent(pm, p.PlayerScripts)
	s.stub = { PlayerModule = { GetControls = function() return { Enable = function() s.controls = true end, Disable = function() s.controls = false end } end } }
	table.insert(Emu.sides, s)
	Emu.setParent(p, players)
	sig(players, "PlayerAdded"):fire(nil, p)
	Emu.as(nil, task.delay, opt.spawn or 0.2, function() if p._parent then Emu.spawnCharacter(p, opt.r15) end end)
	local starter = methods.GetService(Emu.game, "StarterPlayer").StarterPlayerScripts
	local copy = methods.Clone(starter.Client)
	Emu.setParent(copy, p.PlayerScripts)
	Emu.as(s, function() for _, x in methods.GetDescendants(copy) do if x._class == "LocalScript" then task.spawn(Emu.compile(x, s)) end end end)
	return s
end
function Emu.leave(s)
	s.dead = true
	local p = s.player
	sig(methods.GetService(Emu.game, "Players"), "PlayerRemoving"):fire(nil, p)
	if p._p.Character then methods.Destroy(p._p.Character); p._p.Character = nil end
	Emu.setParent(p, nil)
end
function Emu.shutdown() for _, c in closers do Emu.as(c.side, function() task.spawn(c.fn) end) end end

------------------------------------------------------------------------- frame loop
local function drain()
	local guard = 0
	while #deferredQ > 0 do
		guard += 1
		assert(guard < 100, "deferred event loop never settled")
		local q = deferredQ
		deferredQ = {}
		for _, d in q do resume(d[1], table.unpack(d, 2)) end
	end
end
-- default third-person camera, enough of PlayerModule for our purposes
local function followCam(s)
	local c = s.camera
	if c._p.CameraType == Enum.CameraType.Scriptable then return end
	local ch = s.player._p.Character
	local r = ch and methods.FindFirstChild(ch, "HumanoidRootPart")
	if r then
		local rot = (c._p.CFrame or CF.new()).Rotation
		if not s.camInit then rot = CF.Angles(-0.2, 0, 0); s.camInit = true end
		c._p.CFrame = CF.new(partCF(r).Position + V3.new(0, 1.5, 0)) * rot * CF.new(0, 0, 12)
	end
end
function Emu.step(dt)
	Emu.now += dt
	local rs = methods.GetService(Emu.game, "RunService")
	for i = 1, #net do
		local m = net[1]
		if not m or m.at > Emu.now then break end
		table.remove(net, 1)
		if m.only == Emu.server then sig(m.r, "OnServerEvent"):fire(m.only, table.unpack(m.args, 1, m.args.n)) elseif not m.only.dead then sig(m.r, "OnClientEvent"):fire(m.only, table.unpack(m.args, 1, m.args.n)) end
	end
	drain()
	for _, s in Emu.sides do if s.player and not s.dead then followCam(s) end end
	for _, b in table.clone(bound) do if not b.side.dead then local th = coroutine.create(b.fn); threadSide[th] = b.side; resume(th, dt) end end
	sig(rs, "RenderStepped"):fire(nil, dt)
	sig(rs, "Stepped"):fire(nil, Emu.now, dt)
	stepTweens(dt)
	sig(rs, "Heartbeat"):fire(nil, dt)
	local due, keep = {}, {}
	for _, w in waiting do if w.at <= Emu.now then table.insert(due, w) else table.insert(keep, w) end end
	waiting = keep
	table.sort(due, function(a, b) return a.at < b.at end)
	for _, w in due do if w.isWait then resume(w.th, Emu.now - w.from) else resume(w.th, table.unpack(w.args)) end end
	drain()
	for _, s in Emu.sides do if s.input.delta then s.input.delta = V2.zero end end
end
function Emu.run(sec, dt, each)
	dt = dt or 1 / 60
	local n = math.ceil(sec / dt)
	for i = 1, n do Emu.step(dt); if each then each(i * dt) end end
end

------------------------------------------------------------------------- input
local function input(ty, key, pos) return { _type = "InputObject", UserInputType = ty, KeyCode = key or Enum.KeyCode.Unknown, Position = pos or V3.zero, Delta = V3.zero } end
Emu.input = input
function Emu.press(s, i, processed) s.input.last = i.UserInputType; sig(methods.GetService(Emu.game, "UserInputService"), "InputBegan"):fire(s, i, processed == true) end
function Emu.lift(s, i) sig(methods.GetService(Emu.game, "UserInputService"), "InputEnded"):fire(s, i, false) end
function Emu.change(s, i, processed) sig(methods.GetService(Emu.game, "UserInputService"), "InputChanged"):fire(s, i, processed == true) end
function Emu.key(s, code) local i = input(Enum.UserInputType.Keyboard, code); Emu.press(s, i); Emu.lift(s, i) end
function Emu.mouse(s, n) local i = input(Enum.UserInputType["MouseButton" .. n]); Emu.press(s, i); Emu.lift(s, i) end
-- Click a GUI button the way a finger would: it must be visible, on screen and not covered.
function Emu.click(s, b)
	assert(b and b._def.is.GuiButton, "not a button")
	local r = rect(b)
	local cx, cy = r.x + r.w / 2, r.y + r.h / 2
	local v = s.camera._p.ViewportSize
	if cx < 0 or cy < 0 or cx > v.X or cy > v.Y then error("button " .. b._name .. " is off screen at " .. cx .. "," .. cy) end
	local q = b
	while q and not q._def.is.LayerCollector do if not q.Visible then error("button " .. b._name .. " is hidden") end; q = q._parent end
	if not q or not q.Enabled then error("button " .. b._name .. " is on a disabled screen") end
	-- topmost clickable at that point
	local top, topOrder
	for _, g in s.player.PlayerGui._kids do
		if g.Enabled then
			local order = g.DisplayOrder * 1e6
			local function walk(o, z)
				for _, c in o._kids do
					if c._def.is.GuiObject and c.Visible then
						local zz = z + 1
						if c._def.is.GuiButton or c.Active then
							local cr = rect(c)
							if cx >= cr.x and cx <= cr.x + cr.w and cy >= cr.y and cy <= cr.y + cr.h then top = c; topOrder = zz end
						end
						walk(c, zz)
					end
				end
			end
			if not topOrder or order >= topOrder - 1e5 then walk(g, order) end
		end
	end
	if top ~= b then error("button " .. b._name .. " is covered by " .. tostring(top and top._name)) end
	sig(b, "MouseEnter"):fire(nil)
	local i = input(Enum.UserInputType.MouseButton1)
	sig(b, "InputBegan"):fire(nil, i); sig(b, "InputEnded"):fire(nil, i)
	sig(b, "Activated"):fire(nil, i, 1)
	sig(b, "MouseLeave"):fire(nil)
end
Emu.methods, Emu.sig, Emu.task = methods, sig, task
return Emu
