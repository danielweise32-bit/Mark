-- Screen effects: clovers, confetti, rings, ray bursts, vignette, flashes and bars. All
-- pools are created once and reused, so a second throw adds no instances.
local Workspace = game:GetService("Workspace")
local Config = require(script.Parent.Config)
local Ui = require(script.Parent.Ui)
local Icons = require(script.Parent.Icons)
local hex = Color3.fromHex
local W, H = Config.DESIGN.X, Config.DESIGN.Y
local Fx = {}
Fx.__index = Fx

local PAPER = { hex("FFFFFF"), hex("FFE24A"), hex("FF5CB8"), hex("5CD0FF"), hex("86F05A"), hex("C88CFF") }

local function plain(parent: any, z: number, color: Color3?): any
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.BorderSizePixel = 0
	f.BackgroundColor3 = color or Color3.new(1, 1, 1)
	f.ZIndex = z
	f.Visible = false
	f.Parent = parent
	return f
end

function Fx.new(playerGui: any)
	local self = setmetatable({ t = 0, rng = Random.new(4242) }, Fx)
	-- behind the HUD
	local under = Ui.layer(playerGui, "ThrowFxUnder", 5, true)
	-- in front of it
	local over = Ui.layer(playerGui, "ThrowFxOver", 20, true)
	self.under, self.over = under, over

	------------------------------------------------ vignette
	-- six large sheets, each clear across its middle and turned 30 degrees from the last;
	-- together they fade in smoothly from an oval
	self.vignette = {}
	local vg = Instance.new("Frame")
	vg.Name = "Vignette"
	vg.BackgroundTransparency = 1
	vg.Size = UDim2.fromScale(1, 1)
	vg.Visible = false
	vg.Parent = under.gui
	self.vignetteRoot = vg
	for i = 1, 6 do
		local f = plain(vg, 1)
		f.Position = UDim2.fromScale(0.5, 0.5)
		f.Rotation = (i - 1) * 30
		f.Visible = true
		self.vignette[i] = { frame = f, gradient = Ui.gradient(f, 90, { Color3.new(1, 1, 1), Color3.new(1, 1, 1) }) }
	end

	------------------------------------------------ ray burst behind the counter
	self.rayGroup = under:group(0.5, 0, 2)
	self.rays = {}
	for i = 1, 40 do
		local f = plain(self.rayGroup.inst, 2)
		f.Rotation = (i - 1) * 9
		local g = Ui.gradient(f, 90, { Color3.new(1, 1, 1), Color3.new(1, 1, 1) }, { { 0, 1 }, { 0.16, 0.86 }, { 0.36, 0.42 }, { 0.5, 0.2 }, { 0.64, 0.42 }, { 0.84, 0.86 }, { 1, 1 } })
		self.rays[i] = { frame = f, gradient = g, k = if i % 2 == 0 then 1 else 0.8 }
	end

	------------------------------------------------ clovers and gems
	self.clovers = {}
	local cg = over:group(0.5, 0.5, 3)
	self.cloverGroup = cg
	self.cloverUnder = under:group(0.5, 0.5, 3)
	for i = 1, 46 do
		local f = plain(cg.inst, i)
		f.BackgroundTransparency = 1
		Icons.clover(f, 1, true)
		self.clovers[i] = { frame = f, alive = false }
	end
	self.big = plain(self.cloverUnder.inst, 60)
	self.big.BackgroundTransparency = 1
	Icons.clover(self.big, 1, true)
	self.gems = {}
	for i = 1, 16 do
		local f = plain(cg.inst, 50 + i)
		f.BackgroundTransparency = 1
		Icons.gem(f, 1)
		self.gems[i] = { frame = f, alive = false }
	end

	------------------------------------------------ confetti and round sparks
	self.paper = {}
	local pg = over:group(0.5, 0.5, 4)
	self.paperGroup = pg
	for i = 1, 150 do
		local f = plain(pg.inst, 1, PAPER[(i - 1) % #PAPER + 1])
		self.paper[i] = { frame = f, alive = false }
	end
	self.sparks = {}
	for i = 1, 60 do
		local f = plain(pg.inst, 1)
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.5, 0)
		c.Parent = f
		self.sparks[i] = { frame = f, alive = false }
	end

	------------------------------------------------ rings
	self.rings = {}
	local rg = under:group(0.5, 0.5, 4)
	self.ringGroup = rg
	for i = 1, 8 do
		local f = plain(rg.inst, 1)
		f.BackgroundTransparency = 1
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.5, 0)
		c.Parent = f
		local s = Instance.new("UIStroke")
		s.Parent = f
		self.rings[i] = { frame = f, stroke = s, alive = false }
	end

	------------------------------------------------ flash, fade, bars
	local function sheet(layer: any, z: number, color: Color3): any
		local f = Instance.new("Frame")
		f.Size = UDim2.fromScale(1, 1)
		f.BorderSizePixel = 0
		f.BackgroundColor3 = color
		f.ZIndex = z
		f.Visible = false
		f.Parent = layer.gui
		return f
	end
	self.flashSheet = sheet(under, 5, Color3.new(1, 1, 1))
	self.fadeSheet = sheet(under, 6, Color3.new(0, 0, 0))
	self.bars = {}
	for i = 1, 2 do
		local f = sheet(over, 10, hex("0B0B0C"))
		f.AnchorPoint = Vector2.new(0, i - 1)
		f.Position = UDim2.fromScale(0, i - 1)
		self.bars[i] = f
	end
	return self
end

local function setAlpha(f: any, a: number)
	if a <= 0.004 then
		if f.Visible then
			f.Visible = false
		end
	else
		f.Visible = true
		f.BackgroundTransparency = 1 - a
	end
end
function Fx:flash(color: Color3, alpha: number)
	self.flashSheet.BackgroundColor3 = color
	setAlpha(self.flashSheet, alpha)
end
function Fx:fade(alpha: number, color: Color3?)
	self.fadeSheet.BackgroundColor3 = color or Color3.new(0, 0, 0)
	setAlpha(self.fadeSheet, alpha)
end
-- 0 = away, 1 = cinematic bars fully in (80 px of the 714).
function Fx:setBars(v: number)
	local h = 80 / H * v
	for _, b in self.bars do
		b.Visible = v > 0.002
		b.BackgroundTransparency = 0
		b.Size = UDim2.fromScale(1, h)
	end
end

-- Coloured edges. `inner` is the clear radius as a share of the half-diagonal.
function Fx:setVignette(color: Color3?, alpha: number, inner: number?)
	local root = self.vignetteRoot
	if not color or alpha <= 0.004 then
		if root.Visible then
			root.Visible = false
		end
		return
	end
	root.Visible = true
	local vp = Workspace.CurrentCamera.ViewportSize
	local a = inner or 0.42
	local each = 1 - (1 - math.min(alpha, 0.98)) ^ 0.5
	local fresh = self.vignetteInner ~= a or self.vignetteEach == nil or math.abs(self.vignetteEach - each) > 0.004
	for i, q in self.vignette do
		if fresh then
			local keys = {}
			for n = 0, 5 do
				local u = a + (1 - a) * n / 5
				local v = n / 5
				keys[n + 1] = { u, 1 - each * v * v * (3 - 2 * v) }
			end
			local ks = {}
			for n = 6, 1, -1 do
				table.insert(ks, NumberSequenceKeypoint.new(0.5 - keys[n][1] / 2, keys[n][2]))
			end
			for n = 1, 6 do
				table.insert(ks, NumberSequenceKeypoint.new(0.5 + keys[n][1] / 2, keys[n][2]))
			end
			q.gradient.Transparency = NumberSequence.new(ks)
		end
		-- each sheet reaches just as far as the oval does in its own direction
		local t = math.rad(q.frame.Rotation)
		local reach = math.sqrt((vp.X * 0.5 * 1.36 * math.sin(t)) ^ 2 + (vp.Y * 0.5 * 1.62 * math.cos(t)) ^ 2)
		q.frame.Size = UDim2.fromOffset(vp.X + vp.Y * 1.4, reach * 2)
		q.frame.BackgroundColor3 = color
	end
	self.vignetteInner, self.vignetteEach = a, each
end

-- Soft star behind the counter, centred on (640, y).
function Fx:setRays(color: Color3?, alpha: number, radius: number?, y: number?)
	local on = color ~= nil and alpha > 0.004
	for i, q in self.rays do
		if not on then
			if q.frame.Visible then
				q.frame.Visible = false
			end
		else
			local k = self.under.scale
			local r = (radius or 220) * q.k * (1 + 0.05 * math.sin(self.t * 5 + i * 2.1))
			q.frame.Visible = true
			q.frame.BackgroundColor3 = color
			q.frame.BackgroundTransparency = 1 - alpha
			q.frame.Position = UDim2.fromOffset(640 * k, (y or 118) * k)
			q.frame.Size = UDim2.fromOffset(20 * k * r / 220, 2 * r * k)
		end
	end
end

local function free(pool: any, limit: number?): any
	for i = 1, limit or #pool do
		if not pool[i].alive then
			return pool[i]
		end
	end
	return nil
end
local function launch(p: any, o: any)
	p.alive, p.age = true, 0
	p.x, p.y, p.vx, p.vy = o.x, o.y, o.vx or 0, o.vy or 0
	p.g, p.drag = o.g or 0, o.drag or 0
	p.rot, p.spin = o.rot or 0, o.spin or 0
	p.size, p.life = o.size, o.life
	p.grow, p.out = o.grow or 0.12, o.out or 0.25
	p.aspect, p.alpha = o.aspect or 1, o.alpha or 1
	p.flutter = o.flutter or 0
end

-- Clovers behind (under = true) or in front of the HUD.
function Fx:clover(o: any, under: boolean?)
	local p = free(self.clovers)
	if p then
		launch(p, o)
		p.frame.Parent = if under then self.cloverUnder.inst else self.cloverGroup.inst
	end
end
-- The one clover that comes straight at the camera; size 0 hides it.
function Fx:giant(size: number, x: number, y: number, turn: number)
	local k = self.under.scale
	self.big.Visible = size > 0
	if size > 0 then
		self.big.Position = UDim2.fromOffset(x * k, y * k)
		self.big.Size = UDim2.fromOffset(size * k, size * k)
		self.big.Rotation = turn
	end
end
function Fx:gem(o: any)
	local p = free(self.gems)
	if p then
		launch(p, o)
	end
end
function Fx:confetti(n: number, make: any)
	for i = 1, n do
		local p = free(self.paper)
		if p then
			launch(p, make(i, self.rng))
		end
	end
end
function Fx:spark(color: Color3, o: any)
	local p = free(self.sparks)
	if p then
		launch(p, o)
		p.frame.BackgroundColor3 = color
	end
end
-- from, to are radii in reference pixels.
function Fx:ring(color: Color3, from: number, to: number, life: number, width: number, y: number?, alpha: number?)
	local p = free(self.rings)
	if p then
		p.alive, p.age, p.life = true, 0, life
		p.from, p.to, p.width, p.y, p.alpha = from, to, width, y or 357, alpha or 0.9
		p.stroke.Color = color
	end
end

local function move(p: any, dt: number)
	local d = math.exp(-p.drag * dt)
	p.vx *= d
	p.vy = p.vy * d + p.g * dt
	p.x += p.vx * dt
	p.y += p.vy * dt
	p.rot += p.spin * dt
end

function Fx:step(dt: number)
	self.t += dt
	local k = self.under.scale
	for _, pool in { self.clovers, self.gems } do
		for _, p in pool do
			if p.alive then
				p.age += dt
				if p.age >= p.life or p.y > H + 140 then
					p.alive = false
					p.frame.Visible = false
				else
					move(p, dt)
					local s = p.size * math.min(1, 0.25 + 0.75 * p.age / p.grow) * math.min(1, (p.life - p.age) / p.out)
					p.frame.Visible = true
					p.frame.Position = UDim2.fromOffset(p.x * k, p.y * k)
					p.frame.Size = UDim2.fromOffset(s * k, s * k)
					p.frame.Rotation = p.rot
				end
			end
		end
	end
	for _, pool in { self.paper, self.sparks } do
		for _, p in pool do
			if p.alive then
				p.age += dt
				if p.age >= p.life then
					p.alive = false
					p.frame.Visible = false
				else
					move(p, dt)
					local flat = if p.flutter > 0 then 0.35 + 0.65 * math.abs(math.cos(p.age * p.flutter + p.rot)) else 1
					p.frame.Visible = true
					p.frame.Position = UDim2.fromOffset(p.x * k, p.y * k)
					p.frame.Size = UDim2.fromOffset(p.size * k, p.size * p.aspect * flat * k)
					p.frame.Rotation = p.rot
					p.frame.BackgroundTransparency = 1 - p.alpha * math.min(1, (p.life - p.age) / p.out)
				end
			end
		end
	end
	for _, p in self.rings do
		if p.alive then
			p.age += dt
			if p.age >= p.life then
				p.alive = false
				p.frame.Visible = false
			else
				local u = p.age / p.life
				local r = p.from + (p.to - p.from) * (1 - (1 - u) ^ 1.6)
				p.frame.Visible = true
				p.frame.Position = UDim2.fromOffset(640 * k, p.y * k)
				p.frame.Size = UDim2.fromOffset(2 * r * k, 2 * r * k)
				p.stroke.Thickness = p.width * k
				p.stroke.Transparency = 1 - p.alpha * math.min(1, (1 - u) * 2.2)
			end
		end
	end
end

-- Everything off, ready for the next throw.
function Fx:clear()
	for _, pool in { self.clovers, self.gems, self.paper, self.sparks, self.rings } do
		for _, p in pool do
			p.alive = false
			p.frame.Visible = false
		end
	end
	self.big.Visible = false
	self:flash(Color3.new(1, 1, 1), 0)
	self:fade(0)
	self:setBars(0)
	self:setVignette(nil, 0)
	self:setRays(nil, 0)
end

return Fx
