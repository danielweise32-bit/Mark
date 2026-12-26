--!strict
-- Voxel effects. One heartbeat drives every live effect; parts come from a pool and are moved in
-- bulk, so a Colossal reveal costs a few hundred CFrames rather than hundreds of new Instances.
local RunService = game:GetService("RunService")
local State = require(script.Parent.State)
local Vfx = {}
local folder: Folder
local rng = Random.new()
local AWAY = CFrame.new(0, 9000, 0)

type Bit = { p: Part, pos: Vector3, vel: Vector3, rot: Vector3, spin: Vector3, size: number, life: number, max: number, grav: number, drag: number, floor: number?, home: Vector3?, stretch: number }
local free: { Part } = {}
local bits: { Bit } = {}
local movers: { (number) -> boolean } = {} -- return true to finish
local LIMIT = { 140, 320, 560 }

local function quality(): number return State.setting("quality") end
local function newPart(): Part
	local p = table.remove(free)
	if p then return p end
	local n = Instance.new("Part")
	n.Anchored = true
	n.CanCollide, n.CanTouch, n.CanQuery = false, false, false
	n.CastShadow = false
	n.Material = Enum.Material.SmoothPlastic
	n.TopSurface, n.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	n.Parent = folder
	return n
end
Vfx.takePart = newPart
function Vfx.givePart(p: Part)
	p.CFrame = AWAY
	p.Transparency = 0
	p.Material = Enum.Material.SmoothPlastic
	p.Shape = Enum.PartType.Block
	table.insert(free, p)
end

function Vfx.each(fn: (number) -> boolean) table.insert(movers, fn) end

-- tween helper for effects: fn(0..1)
function Vfx.over(time: number, fn: (number) -> (), done: (() -> ())?)
	local t = 0
	Vfx.each(function(dt)
		t += dt
		fn(math.min(1, t / time))
		if t >= time then
			if done then done() end
			return true
		end
		return false
	end)
end

export type Burst = { n: number, colors: { Color3 }, speed: number, size: number, life: number?, dir: Vector3?, spread: number?, grav: number?, drag: number?, floor: number?, neon: boolean?, radius: number?, home: Vector3?, stretch: number? }
function Vfx.burst(pos: Vector3, b: Burst)
	local n = math.ceil(b.n * (({ 0.45, 0.8, 1.15 })[quality()]))
	local room = LIMIT[quality()] - #bits
	for _ = 1, math.min(n, room) do
		local d = rng:NextUnitVector()
		if b.dir then d = (b.dir + d * (b.spread or 0.4)).Unit end
		local p = newPart()
		p.Color = b.colors[rng:NextInteger(1, #b.colors)]
		p.Material = if b.neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
		local life = (b.life or 0.8) * rng:NextNumber(0.65, 1.2)
		table.insert(bits, { p = p, pos = pos + (if b.radius then rng:NextUnitVector() * b.radius * rng:NextNumber() else Vector3.zero), vel = d * b.speed * rng:NextNumber(0.45, 1.15), rot = Vector3.new(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0), spin = rng:NextUnitVector() * 7, size = b.size * rng:NextNumber(0.55, 1.25), life = life, max = life, grav = b.grav or 0, drag = b.drag or 1.5, floor = b.floor, home = b.home, stretch = b.stretch or 1 })
	end
end

-- Expanding ring made of four curved beams, so it stays a crisp line at any size.
type Ring = { host: Part, at: { Attachment }, beams: { Beam } }
local ringPool: { Ring } = {}
local K = 0.5523
local function newRing(): Ring
	local r = table.remove(ringPool)
	if r then return r end
	local host = Instance.new("Part")
	host.Size = Vector3.new(0.2, 0.2, 0.2)
	host.Transparency = 1
	host.Anchored = true
	host.CanCollide, host.CanQuery, host.CanTouch = false, false, false
	host.Parent = folder
	local ring: Ring = { host = host, at = {}, beams = {} }
	for i = 1, 4 do
		local a = Instance.new("Attachment")
		a.Parent = host
		ring.at[i] = a
	end
	for i = 1, 4 do
		local bm = Instance.new("Beam")
		bm.Attachment0, bm.Attachment1 = ring.at[i], ring.at[i % 4 + 1]
		bm.Segments = 14
		bm.FaceCamera = true
		bm.LightInfluence = 0
		bm.LightEmission = 0.6
		bm.Enabled = false
		bm.Parent = host
		ring.beams[i] = bm
	end
	return ring
end
function Vfx.ring(cf: CFrame, r0: number, r1: number, time: number, color: Color3, width: number, ease: ((number) -> number)?)
	local ring = newRing()
	ring.host.CFrame = cf
	for _, bm in ring.beams do bm.Color = ColorSequence.new(color); bm.Enabled = true end
	Vfx.over(time, function(u)
		local e = if ease then ease(u) else 1 - (1 - u) ^ 3
		local r = r0 + (r1 - r0) * e
		for i, a in ring.at do
			-- X axis of each attachment is the circle's tangent, which is what bends the beam
			a.CFrame = CFrame.Angles(0, 0, (i - 1) * math.pi / 2) * CFrame.new(r, 0, 0) * CFrame.Angles(0, 0, math.pi / 2)
		end
		local w = width * (1 - u) + 0.02
		for _, bm in ring.beams do
			bm.CurveSize0, bm.CurveSize1 = r * K, r * K
			bm.Width0, bm.Width1 = w, w
			bm.Transparency = NumberSequence.new(0.25 + 0.75 * u * u)
		end
	end, function()
		for _, bm in ring.beams do bm.Enabled = false end
		table.insert(ringPool, ring)
	end)
end

function Vfx.flash(pos: Vector3, color: Color3, size: number, time: number)
	local p = newPart()
	p.Shape = Enum.PartType.Ball
	p.Material = Enum.Material.Neon
	p.Color = color
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = math.min(60, size * 4)
	light.Shadows = false
	light.Parent = p
	Vfx.over(time, function(u)
		local s = size * (0.35 + 0.65 * (1 - (1 - math.min(1, u * 2.4)) ^ 3)) * (1 - u ^ 3)
		p.Size = Vector3.one * math.max(0.05, s)
		p.CFrame = CFrame.new(pos)
		p.Transparency = u ^ 1.6
		light.Brightness = 5 * (1 - u)
	end, function()
		light:Destroy()
		Vfx.givePart(p)
	end)
end

-- Voxel smoke: a few big soft-coloured cubes that drift, swell, then shrink away.
function Vfx.smoke(pos: Vector3, dir: Vector3, n: number, size: number, color: Color3)
	Vfx.burst(pos, { n = n, colors = { color, color:Lerp(Color3.new(1, 1, 1), 0.35) }, speed = 14, size = size, life = 0.9, dir = dir, spread = 0.5, drag = 4, grav = -6 })
end

-- Ground shockwave: ring + skirt of dust cubes hugging the floor.
function Vfx.dustRing(pos: Vector3, radius: number, color: Color3)
	Vfx.ring(CFrame.new(pos + Vector3.new(0, 0.6, 0)) * CFrame.Angles(math.pi / 2, 0, 0), radius * 0.2, radius * 1.7, 0.75, Color3.new(1, 1, 1), radius * 0.16)
	local n = math.ceil((14 + math.min(26, radius * 0.5)) * (({ 0.5, 0.8, 1.1 })[quality()]))
	for i = 1, n do
		if #bits >= LIMIT[quality()] then break end
		local a = i / n * math.pi * 2 + rng:NextNumber(-0.1, 0.1)
		local d = Vector3.new(math.cos(a), 0.1, math.sin(a))
		local p = newPart()
		p.Color = color:Lerp(Color3.new(1, 1, 1), rng:NextNumber(0.1, 0.6))
		local life = rng:NextNumber(0.6, 1)
		table.insert(bits, { p = p, pos = pos + d * radius * 0.45, vel = d * radius * rng:NextNumber(1.6, 2.4), rot = Vector3.zero, spin = rng:NextUnitVector() * 4, size = radius * rng:NextNumber(0.07, 0.15), life = life, max = life, grav = -3, drag = 3.4, floor = nil, home = nil, stretch = 1 })
	end
end

-- Sunburst that always sits behind its subject. Returns a handle.
export type Rays = { set: (Vector3, number, number) -> (), destroy: () -> () }
function Vfx.rays(c1: Color3, c2: Color3): Rays
	local host = Instance.new("Part")
	host.Size = Vector3.new(0.2, 0.2, 0.2)
	host.Transparency = 1
	host.Anchored = true
	host.CanCollide, host.CanQuery, host.CanTouch = false, false, false
	host.Parent = folder
	local center = Instance.new("Attachment")
	center.Parent = host
	local n = ({ 8, 12, 14 })[quality()]
	local outer, beams = {}, {}
	for i = 1, n do
		local a = Instance.new("Attachment")
		a.Parent = host
		outer[i] = a
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = center, a
		b.FaceCamera = true
		b.Segments = 1
		b.LightInfluence = 0
		b.LightEmission = 0.35
		b.Color = ColorSequence.new(if i % 2 == 0 then c1 else c2)
		b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(0.55, 0.6), NumberSequenceKeypoint.new(1, 1) })
		b.Parent = host
		beams[i] = b
	end
	local spin = 0
	return {
		set = function(pos, radius, dt)
			spin += dt * 0.35
			local cam = workspace.CurrentCamera.CFrame.Position
			local away = (pos - cam).Unit
			host.CFrame = CFrame.lookAt(pos + away * radius * 0.55, pos + away * radius * 2)
			for i, a in outer do
				local ang = spin + i / n * math.pi * 2
				local r = radius * (if i % 2 == 0 then 2.1 else 1.65)
				a.Position = Vector3.new(math.cos(ang) * r, math.sin(ang) * r, 0)
				beams[i].Width0 = radius * 0.05
				beams[i].Width1 = radius * 0.62
			end
		end,
		destroy = function() host:Destroy() end,
	}
end

-- Projectile with a weapon-specific core, spinning shell and dual spiral trails.
export type Projectile = { move: (CFrame, number) -> (), destroy: () -> () }
function Vfx.projectile(weapon: any, scale: number): Projectile
	local core = newPart()
	core.Material = Enum.Material.Neon
	core.Color = weapon.core
	core.Size = Vector3.new(0.5, 0.5, 1.5) * scale
	local shell = {}
	for i = 1, 4 do
		local s = newPart()
		s.Material = Enum.Material.Neon
		s.Color = weapon.glow
		s.Size = Vector3.new(0.26, 0.26, 0.95) * scale
		shell[i] = s
	end
	local extra: { Instance } = {}
	for i = 1, 2 do
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = shell[i * 2 - 1], shell[i * 2 - 1]
		a0.Position, a1.Position = Vector3.new(0, 0.16 * scale, 0), Vector3.new(0, -0.16 * scale, 0)
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1 = a0, a1
		t.Lifetime = 0.42
		t.MinLength = 0.05
		t.LightEmission = 0.7
		t.LightInfluence = 0
		t.FaceCamera = true
		t.Color = ColorSequence.new(weapon.core, weapon.glow)
		t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.4, 0.65), NumberSequenceKeypoint.new(1, 1) })
		t.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.1) })
		t.Parent = core
		table.insert(extra, a0); table.insert(extra, a1); table.insert(extra, t)
	end
	local light = Instance.new("PointLight")
	light.Color = weapon.glow
	light.Range = 26
	light.Brightness = 2.5
	light.Parent = core
	table.insert(extra, light)
	local spin, acc = 0, 0
	local style = weapon.trail
	return {
		move = function(cf, dt)
			spin += dt * 24
			core.CFrame = cf * CFrame.Angles(0, 0, -spin * 0.6)
			for i, s in shell do
				local a = spin + i * math.pi / 2
				local r = (0.62 + math.sin(spin * 0.5) * 0.1) * scale
				s.CFrame = cf * CFrame.Angles(0, 0, a) * CFrame.new(r, 0, 0.25 * scale) * CFrame.Angles(0, 0.24, 0)
			end
			acc += dt
			if acc > 0.03 then
				acc = 0
				local pos = cf.Position
				local back = -cf.LookVector
				if style == "leaves" then Vfx.burst(pos, { n = 2, colors = { weapon.glow, Color3.fromRGB(60, 170, 60) }, speed = 8, size = 0.5 * scale, life = 0.9, grav = 6, drag = 2, stretch = 0.25 })
				elseif style == "bubbles" then Vfx.burst(pos, { n = 2, colors = { Color3.fromRGB(200, 250, 255), weapon.glow }, speed = 7, size = 0.42 * scale, life = 0.8, grav = -12 })
				elseif style == "shards" then Vfx.burst(pos, { n = 2, colors = { Color3.new(1, 1, 1), weapon.glow }, speed = 9, size = 0.36 * scale, life = 0.7, dir = back, spread = 0.8, stretch = 2.6 })
				elseif style == "embers" then Vfx.burst(pos, { n = 3, colors = { Color3.fromRGB(255, 220, 90), weapon.glow, Color3.fromRGB(70, 50, 55) }, speed = 9, size = 0.5 * scale, life = 0.8, grav = -8 })
				elseif style == "bolts" then Vfx.burst(pos, { n = 2, colors = { weapon.core, weapon.glow }, speed = 30, size = 0.24 * scale, life = 0.22, neon = true, stretch = 5 })
				elseif style == "rift" then Vfx.burst(pos, { n = 2, colors = { Color3.fromRGB(30, 18, 60), weapon.glow }, speed = 4, size = 0.7 * scale, life = 0.6, drag = 0.4 })
				elseif style == "halo" then Vfx.ring(cf, 0.6 * scale, 2.6 * scale, 0.45, weapon.glow, 0.3 * scale)
				else Vfx.burst(pos, { n = 1, colors = { weapon.glow }, speed = 4, size = 0.3 * scale, life = 0.5, neon = true }) end
			end
		end,
		destroy = function()
			for _, e in extra do e:Destroy() end
			Vfx.givePart(core)
			for _, s in shell do Vfx.givePart(s) end
		end,
	}
end

function Vfx.muzzle(cf: CFrame, weapon: any)
	local dir = cf.LookVector
	local s = if weapon.id == "MagmaCannon" then 1.7 else 1
	Vfx.flash(cf.Position + dir * 0.6, weapon.core, 3.4 * s, 0.12)
	Vfx.flash(cf.Position + dir * 1.6, weapon.glow, 2.2 * s, 0.17)
	Vfx.ring(cf + dir * 0.8, 0.4 * s, 4.2 * s, 0.32, Color3.new(1, 1, 1), 0.7 * s)
	Vfx.ring(cf + dir * 2.4, 0.2 * s, 2.4 * s, 0.24, weapon.glow, 0.4 * s)
	Vfx.burst(cf.Position, { n = 10, colors = { weapon.core, weapon.glow }, speed = 46 * s, size = 0.3, life = 0.24, dir = dir, spread = 0.35, neon = true, stretch = 4 })
	Vfx.smoke(cf.Position, (dir + cf.RightVector * 0.8).Unit, 4, 0.9 * s, Color3.fromRGB(214, 224, 238))
	Vfx.smoke(cf.Position, (dir - cf.RightVector * 0.8).Unit, 4, 0.9 * s, Color3.fromRGB(214, 224, 238))
end

function Vfx.count(): number return #bits end
function Vfx.root(): Folder return folder end

function Vfx.start()
	folder = Instance.new("Folder")
	folder.Name = "Effects"
	folder.Parent = workspace
	RunService.Heartbeat:Connect(function(dt)
		dt = math.min(dt, 0.1)
		for i = #movers, 1, -1 do
			local m = movers[i]
			if m(dt) then
				movers[i] = movers[#movers]
				movers[#movers] = nil
			end
		end
		if #bits == 0 then return end
		local parts, cfs = {} :: { BasePart }, {} :: { CFrame }
		for i = #bits, 1, -1 do
			local b = bits[i]
			b.life -= dt
			if b.life <= 0 then
				Vfx.givePart(b.p)
				bits[i] = bits[#bits]
				bits[#bits] = nil
			else
				local u = 1 - b.life / b.max
				if b.home then
					-- energy returning to its owner accelerates along a curve
					b.vel = b.vel * (1 - dt * 3) + (b.home - b.pos) * dt * (6 + u * 46)
				else
					b.vel = b.vel * math.max(0, 1 - b.drag * dt) - Vector3.new(0, b.grav * dt, 0)
				end
				b.pos += b.vel * dt
				if b.floor and b.pos.Y < b.floor and b.vel.Y < 0 then
					b.pos = Vector3.new(b.pos.X, b.floor, b.pos.Z)
					b.vel = Vector3.new(b.vel.X * 0.6, -b.vel.Y * 0.35, b.vel.Z * 0.6)
				end
				b.rot += b.spin * dt
				local s = b.size * (if u < 0.15 then u / 0.15 else 1 - ((u - 0.15) / 0.85) ^ 2)
				b.p.Size = Vector3.new(math.max(0.05, s), math.max(0.05, s), math.max(0.05, s * b.stretch))
				local cf
				if b.stretch > 1.5 and b.vel.Magnitude > 0.1 then cf = CFrame.lookAt(b.pos, b.pos + b.vel) else cf = CFrame.new(b.pos) * CFrame.Angles(b.rot.X, b.rot.Y, b.rot.Z) end
				table.insert(parts, b.p)
				table.insert(cfs, cf)
			end
		end
		if #parts > 0 then workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged) end
	end)
end
return Vfx
