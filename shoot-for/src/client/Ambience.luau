--!strict
-- The valley breathes: trees, clouds, water, lava, flags, machines and weather, plus per-biome
-- light and sound. All moving scenery shares one BulkMoveTo per frame and slows with distance.
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local AssetService = game:GetService("AssetService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local World = require(Shared.World)
local Config = require(Shared.Config)
local State = require(script.Parent.State)
local Audio = require(script.Parent.Audio)
local Vfx = require(script.Parent.Vfx)
local Aim = require(script.Parent.Aim)
local Ambience = {}

type Group = { parts: { BasePart }, rel: { CFrame }, base: CFrame, pos: Vector3, phase: number, acc: number, size: number, tilt: Vector3, vel: Vector3, off: Vector3, axis: Vector3?, speed: number }
local crowns: { Group }, clouds: { Group }, spinners: { Group } = {}, {}, {}
type Mover = { p: BasePart, base: CFrame, kind: string, a: number, b: number, c: number }
local movers: { Mover } = {}
local parts: { BasePart } = {}
local cfs: { CFrame } = {}
local V = Vector3.new
local sin = math.sin

local function group(m: Instance, base: CFrame?): Group
	local list = {} :: { BasePart }
	local lo: any = V(1e6, 1e6, 1e6)
	local hi: any = -lo
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(list, d)
			lo, hi = lo:Min(d.Position), hi:Max(d.Position)
		end
	end
	local pivot = base or CFrame.new((lo.X + hi.X) / 2, lo.Y - 2, (lo.Z + hi.Z) / 2)
	local rel = {}
	for i, p in list do rel[i] = pivot:ToObjectSpace(p.CFrame) end
	return { parts = list, rel = rel, base = pivot, pos = (lo + hi) / 2, phase = (lo.X * 0.7 + lo.Z * 0.31) % 6.28, acc = math.random() * 0.1, size = (hi - lo).Magnitude, tilt = Vector3.zero, vel = Vector3.zero, off = Vector3.zero, axis = m:GetAttribute("Axis") :: Vector3?, speed = (m:GetAttribute("Speed") :: number?) or 0 }
end
local function emit(g: Group, cf: CFrame)
	for i, p in g.parts do
		table.insert(parts, p)
		table.insert(cfs, cf * g.rel[i])
	end
end

-- Push every tree within `radius` away from `pos`; they rock back on springs.
function Ambience.gust(pos: Vector3, radius: number, strength: number)
	for _, g in crowns do
		local d = V(g.pos.X - pos.X, 0, g.pos.Z - pos.Z)
		if d.Magnitude < radius then
			local push = d.Unit * strength * (1.2 - d.Magnitude / radius) * 4.5
			if d.Magnitude > 0.1 then g.vel += V(push.Z, 0, -push.X) end
		end
	end
end
-- Open a hole in the clouds around a rising giant.
function Ambience.part(pos: Vector3, radius: number)
	for _, g in clouds do
		local d = V(g.pos.X - pos.X, (g.pos.Y - pos.Y) * 0.4, g.pos.Z - pos.Z)
		if d.Magnitude < radius * 1.6 then g.vel += (if d.Magnitude > 1 then d.Unit else V(1, 0, 0)) * radius * 1.1 end
	end
end

type Mood = { color: Color3, decay: Color3, density: number, haze: number, tint: Color3, sat: number, bright: number }
local C = Color3.fromRGB
-- Density falls with distance on purpose: looking through the glass at a far biome clears the air.
local MOOD: { [string]: Mood } = {
	Meadow = { color = C(184, 222, 255), decay = C(116, 170, 240), density = 0.2, haze = 0.6, tint = C(255, 253, 246), sat = 0.16, bright = 2.6 },
	Reef = { color = C(170, 236, 255), decay = C(70, 170, 235), density = 0.17, haze = 0.4, tint = C(240, 254, 255), sat = 0.22, bright = 2.7 },
	Frostfall = { color = C(222, 238, 255), decay = C(150, 190, 240), density = 0.17, haze = 0.9, tint = C(238, 246, 255), sat = 0.06, bright = 2.5 },
	Volcano = { color = C(255, 176, 136), decay = C(150, 70, 84), density = 0.15, haze = 1, tint = C(255, 238, 226), sat = 0.16, bright = 2.2 },
	Celestial = { color = C(255, 226, 214), decay = C(170, 140, 240), density = 0.1, haze = 0.3, tint = C(255, 248, 242), sat = 0.18, bright = 2.7 },
}

local emitters: { [string]: { ParticleEmitter } } = {}
local function weather(map: Instance)
	local function box(id: string, y: number, h: number, build: (ParticleEmitter) -> ())
		local b = World.ById[id]
		-- four slabs per biome keep density even along its length
		for i = 0, 3 do
			local p = Instance.new("Part")
			p.Name = "Weather"
			p.Anchored = true
			p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
			p.Transparency = 1
			p.Size = V(180, h, (b.z0 - b.z1) / 4)
			p.CFrame = CFrame.new(0, y, b.z0 + (b.z1 - b.z0) * (i + 0.5) / 4)
			local e = Instance.new("ParticleEmitter")
			e.LightInfluence = 0.4
			e.Rate = 0
			build(e)
			e:SetAttribute("Full", e.Rate)
			e.Parent = p
			p.Parent = map
			local l = emitters[id] or {}
			table.insert(l, e)
			emitters[id] = l
		end
	end
	local dot, spark = "rbxasset://textures/whiteCircle.png", "rbxasset://textures/particles/sparkles_main.dds"
	local fade = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.1), NumberSequenceKeypoint.new(0.8, 0.2), NumberSequenceKeypoint.new(1, 1) })
	box("Meadow", 14, 26, function(e) e.Texture = dot; e.Color = ColorSequence.new(C(255, 246, 170)); e.Size = NumberSequence.new(0.35); e.Transparency = fade; e.Lifetime = NumberRange.new(6, 9); e.Speed = NumberRange.new(0.6, 2); e.SpreadAngle = Vector2.new(180, 180); e.Rate = 9 end)
	box("Reef", 1, 3, function(e) e.Texture = spark; e.Color = ColorSequence.new(C(230, 255, 255)); e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.5, 2.2), NumberSequenceKeypoint.new(1, 0) }); e.Lifetime = NumberRange.new(0.8, 1.6); e.Speed = NumberRange.new(0.2, 0.8); e.LightEmission = 0.8; e.Rate = 16 end)
	box("Frostfall", 88, 4, function(e) e.Texture = dot; e.Color = ColorSequence.new(C(255, 255, 255)); e.Size = NumberSequence.new(0.75); e.Transparency = fade; e.Lifetime = NumberRange.new(8, 11); e.Speed = NumberRange.new(7, 11); e.EmissionDirection = Enum.NormalId.Bottom; e.Acceleration = V(1.2, 0, 0); e.SpreadAngle = Vector2.new(14, 14); e.Rate = 42 end)
	box("Volcano", 4, 6, function(e) e.Texture = dot; e.Color = ColorSequence.new(C(255, 190, 70), C(255, 70, 30)); e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(1, 0.1) }); e.LightEmission = 0.8; e.LightInfluence = 0; e.Lifetime = NumberRange.new(4, 7); e.Speed = NumberRange.new(6, 14); e.SpreadAngle = Vector2.new(24, 24); e.Rate = 20 end)
	box("Celestial", 60, 60, function(e) e.Texture = spark; e.Color = ColorSequence.new(C(255, 240, 190), C(220, 190, 255)); e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.4, 2), NumberSequenceKeypoint.new(1, 0) }); e.LightEmission = 0.8; e.Lifetime = NumberRange.new(2, 4); e.Speed = NumberRange.new(0.4, 1.4); e.Rate = 12 end)
end

-- Stud relief. Uses an uploaded texture when configured, otherwise paints one at runtime.
local floor, abs = math.floor, math.abs
local function studs()
	local id = Config.Assets.StudTexture
	local content: any = nil
	if id == "" then
		local ok, result = pcall(function()
			local n = 64
			local img = (AssetService :: any):CreateEditableImage({ Size = Vector2.new(n, n) })
			local buf = buffer.create(n * n * 4)
			for y = 0, n - 1 do
				for x = 0, n - 1 do
					local dx, dy = (x + 0.5) / n - 0.5, (y + 0.5) / n - 0.5
					local r = math.sqrt(dx * dx + dy * dy)
					-- lit top-left rim, shaded lower-right rim and drop shadow
					local lean = (-dx - dy) / math.max(r, 0.001) * 0.7071
					local v: number, a: number = 255, 0
					if r < 0.27 then a = 22
					elseif r < 0.33 then
						v = if lean > 0 then 255 else 0
						a = floor(abs(lean) * 96)
					elseif r < 0.42 and lean < 0 then
						v = 0
						a = floor(-lean * 62 * (1 - (r - 0.33) / 0.09))
					end
					local o = (y * n + x) * 4
					buffer.writeu8(buf, o, v); buffer.writeu8(buf, o + 1, v); buffer.writeu8(buf, o + 2, v); buffer.writeu8(buf, o + 3, a)
				end
			end
			img:WritePixelsBuffer(Vector2.zero, Vector2.new(n, n), buf)
			return (Content :: any).fromObject(img)
		end)
		-- without the Mesh / Image API permission the map simply stays smooth between modelled studs
		if not ok then return end
		content = result
	end
	for _, t in CollectionService:GetTagged("StudTexture") do
		if t:IsA("Texture") then
			if content then (t :: any).TextureContent = content else t.Texture = id end
		end
	end
end

function Ambience.focus(): World.Biome
	if Aim.taken() then return World.biomeAt(math.min(-1, workspace.CurrentCamera.CFrame.Position.Z)) end
	return if Aim.scoped then Aim.biome else World.Biomes[1]
end

function Ambience.start()
	local map = workspace:WaitForChild("Map")
	for _, m in CollectionService:GetTagged("Sway") do table.insert(crowns, group(m)) end
	for _, m in CollectionService:GetTagged("Cloud") do table.insert(clouds, group(m)) end
	for _, m in CollectionService:GetTagged("Spin") do
		local hub = (m :: Model).PrimaryPart
		if hub then table.insert(spinners, group(m, hub.CFrame)) end
	end
	local function each(tag: string, a: string, da: number, b: string?, c: string?)
		for _, p in CollectionService:GetTagged(tag) do
			if p:IsA("BasePart") then table.insert(movers, { p = p, base = p.CFrame, kind = tag, a = (p:GetAttribute(a) :: number?) or da, b = (b and p:GetAttribute(b) :: number?) or 0, c = (c and p:GetAttribute(c) :: number?) or 0 }) end
		end
	end
	each("FallBand", "Speed", 26, "Top", "Bottom")
	each("Bob", "Amp", 0.5, "Speed")
	each("Wave", "Phase", 0)
	each("Lava", "Phase", 0)
	each("Flag", "Phase", 0)
	weather(map)
	task.spawn(studs)

	-- volcano plume: fourteen soft cubes on an endless conveyor
	local plume: { Part } = {}
	local source = CollectionService:GetTagged("VolcanoSmoke")[1]
	local vent = if source and source:IsA("BasePart") then source.Position else nil
	if vent then
		for i = 1, 14 do
			local p = Vfx.takePart()
			p.Color = C(92, 80, 92):Lerp(C(190, 176, 186), i / 14)
			plume[i] = p
		end
	end

	local function applyQuality()
		local q = State.setting("quality")
		Lighting.GlobalShadows = q > 1
		for _, list in emitters do for _, e in list do e.Rate = (e:GetAttribute("Full") :: number) * (({ 0.25, 1, 1.5 })[q]) end end
		for _, t in CollectionService:GetTagged("StudTexture") do if t:IsA("Texture") then t.Transparency = if q == 1 then 1 else 0 end end
	end
	State.on("settings", applyQuality)

	local atm = Lighting:FindFirstChildOfClass("Atmosphere")
	local grade = Lighting:FindFirstChildOfClass("ColorCorrectionEffect")
	local slowAcc, cloudAcc, t = 0, 0, 0
	local levels: { [string]: number } = {}
	RunService.RenderStepped:Connect(function(dt)
		dt = math.min(dt, 0.1)
		t += dt
		table.clear(parts); table.clear(cfs)
		local cam = workspace.CurrentCamera
		local eye, look = cam.CFrame.Position, cam.CFrame.LookVector
		local zoom = 70 / math.max(1, cam.FieldOfView)
		local q = ({ 0.5, 1, 1.6 })[State.setting("quality")]
		local budget = 700 * q
		for _, g in crowns do
			local moving = g.vel.Magnitude + g.tilt.Magnitude > 0.02
			g.acc += dt
			local to = g.pos - eye
			local eff = to.Magnitude / zoom / q
			if to:Dot(look) > 0 and eff < 420 and #parts < budget and g.acc > (if eff < 120 or moving then 0 elseif eff < 240 then 1 / 24 else 1 / 12) then
				local h = math.min(g.acc, 0.1)
				g.vel += (g.tilt * -60 - g.vel * 3.4) * h
				g.tilt += g.vel * h
				g.acc = 0
				local w = sin(t * 1.1 + g.phase) * 0.02 + sin(t * 2.3 + g.phase * 2) * 0.008
				emit(g, g.base * CFrame.Angles(w + g.tilt.X * 0.3, sin(t * 0.7 + g.phase) * 0.014, w * 0.7 + g.tilt.Z * 0.3))
			end
		end
		for _, g in spinners do
			g.phase += g.speed * dt
			local a = g.axis or Vector3.zAxis
			emit(g, g.base * CFrame.fromAxisAngle(a, g.phase))
		end
		cloudAcc += dt
		if cloudAcc > 0.05 then
			for _, g in clouds do
				g.vel += (g.off * -0.35 - g.vel * 0.9) * cloudAcc
				g.off += g.vel * cloudAcc
				emit(g, g.base + g.off + V(sin(t * 0.045 + g.phase) * 26, sin(t * 0.2 + g.phase) * 1.6, 0))
			end
			for i, p in plume do
				local u = (t * 0.045 + i / 14) % 1
				local s = 9 + u * 34
				p.Size = V(s, s * 0.8, s) * math.min(1, (1 - u) * 5)
				p.CFrame = CFrame.new((vent :: Vector3) + V(sin(i * 2.4) * 8 * u + u * u * 70, u * 170, math.cos(i * 1.7) * 9 * u)) * CFrame.Angles(0, i + t * 0.05, 0)
			end
			cloudAcc = 0
		end
		for _, m in movers do
			local b, k = m.base, m.kind
			local cf: CFrame
			if k == "FallBand" then
				local h = m.b - m.c
				cf = b + V(0, m.c + (b.Y - m.c - t * m.a) % h - b.Y, 0)
			elseif k == "Bob" then cf = b * CFrame.Angles(sin(t * m.b * 0.7) * 0.04, 0, sin(t * m.b) * 0.05) + V(0, sin(t * m.b) * m.a, 0)
			elseif k == "Wave" then cf = b + V(sin(t * 0.7 + m.a) * 2.2, sin(t * 1.4 + m.a) * 0.22, 0)
			elseif k == "Lava" then cf = b + V(0, sin(t * 1.2 + m.a) * 0.2, 0)
			else cf = b * CFrame.Angles(0, sin(t * 3 - m.a) * 0.22, 0) * CFrame.new(0, 0, sin(t * 3 - m.a) * 0.3) end
			table.insert(parts, m.p)
			table.insert(cfs, cf)
		end
		if #parts > 0 then workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged) end

		slowAcc += dt
		if slowAcc > 0.1 then
			local a = 1 - math.exp(-slowAcc * 3.2)
			slowAcc = 0
			local biome = Ambience.focus()
			local m = MOOD[biome.id]
			if atm then
				atm.Color = atm.Color:Lerp(m.color, a)
				atm.Decay = atm.Decay:Lerp(m.decay, a)
				atm.Density += (m.density - atm.Density) * a
				atm.Haze += (m.haze - atm.Haze) * a
			end
			if grade then
				grade.TintColor = grade.TintColor:Lerp(m.tint, a)
				grade.Saturation += (m.sat - grade.Saturation) * a
			end
			Lighting.Brightness += (m.bright - Lighting.Brightness) * a
			for id in MOOD do
				local l = (levels[id] or 0) + ((if id == biome.id then 0.32 else 0) - (levels[id] or 0)) * a
				levels[id] = l
				Audio.bed(id, l)
			end
			for id, list in emitters do for _, e in list do e.Enabled = id == biome.id or math.abs(World.ById[id].order - biome.order) <= 1 end end
		end
	end)
end
return Ambience
