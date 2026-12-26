-- Backdrop, distance haze and clouds. The backdrop is one large sheet facing the camera
-- that carries the sky gradient; the haze sheets in front of it repeat the same gradient
-- at low opacity, so scenery fades into whatever sky is behind it.
local Workspace = game:GetService("Workspace")
local Config = require(script.Parent.Config)
local Kit = require(script.Parent.Kit)

local Sky = {}
Sky.__index = Sky

-- elevation in degrees -> colour, sampled from throw-hud.png
local DAY = {
	{ -40, Color3.fromHex("2272C8") },
	{ -6, Color3.fromHex("2A86C8") },
	{ -1.2, Color3.fromHex("2A8ACA") },
	{ 0.6, Color3.fromHex("309CD4") },
	{ 2.5, Color3.fromHex("3CAADB") },
	{ 8, Color3.fromHex("35A3DF") },
	{ 13, Color3.fromHex("2590E0") },
	{ 18, Color3.fromHex("228BE4") },
	{ 24, Color3.fromHex("1C84E4") },
	{ 32, Color3.fromHex("177AE2") },
	{ 60, Color3.fromHex("1467CF") },
}
Sky.DAY = DAY
local FRACTIONS = { 0.22, 0.29, 0.355, 0.42, 0.49, 0.56, 0.64, 0.74, 0.86 }

local function colorAt(keys: any, el: number): Color3
	if el <= keys[1][1] then
		return keys[1][2]
	end
	for i = 2, #keys do
		if el <= keys[i][1] then
			local a, b = keys[i - 1], keys[i]
			return a[2]:Lerp(b[2], (el - a[1]) / (b[1] - a[1]))
		end
	end
	return keys[#keys][2]
end

local function sheet(parent: any, name: string): any
	local part = Kit.block(parent, CFrame.new(), Vector3.new(1, 1, 0.05), Color3.new(0.2, 0.5, 0.8), nil, 1)
	part.Name = name
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Gradient"
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(64, 256)
	gui.LightInfluence = 0
	gui.Brightness = 1
	gui.Adornee = part
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromScale(1, 1)
	frame.BorderSizePixel = 0
	frame.BackgroundColor3 = Color3.new(1, 1, 1)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Parent = frame
	frame.Parent = gui
	gui.Parent = part
	return { part = part, frame = frame, gradient = gradient }
end

function Sky.new(parent: any)
	local self = setmetatable({}, Sky)
	self.folder = Kit.folder("Sky", parent)
	self.keys = DAY
	self.back = sheet(self.folder, "Backdrop")
	self.haze = {}
	if Config.HAZE then
		for i = 1, #FRACTIONS do
			self.haze[i] = sheet(self.folder, "Haze" .. i)
		end
	end
	self.hazeAmount = 1
	self.clouds = {}
	return self
end

function Sky:setGradient(keys: any)
	self.keys = keys
	self.lastPitch = nil
end
-- 1 is the opening's haze; the aerial and reveal shots use less.
function Sky:setHaze(amount: number)
	if amount ~= self.hazeAmount then
		self.hazeAmount = amount
		self.lastFar = nil
	end
end

-- A soft cloud: overlapping translucent ellipses on one sheet, placed by view direction.
function Sky:addCloud(dir: Vector3, width: number, seed: number)
	local rng = Random.new(seed)
	local part = Kit.block(self.folder, CFrame.new(), Vector3.new(width, width * 0.5, 0.05), Color3.new(1, 1, 1), nil, 1)
	part.Name = "Cloud"
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(256, 128)
	gui.LightInfluence = 0
	gui.Adornee = part
	local function puff(x: number, y: number, w: number, h: number, c: Color3, a: number)
		for k = 0, 3 do
			local f = Instance.new("Frame")
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			f.Position = UDim2.fromScale(x, y)
			f.Size = UDim2.fromScale(w * (1 - k * 0.12), h * (1 - k * 0.14))
			f.BackgroundColor3 = c
			f.BackgroundTransparency = 1 - a * 0.36
			f.BorderSizePixel = 0
			local u = Instance.new("UICorner")
			u.CornerRadius = UDim.new(0.5, 0)
			u.Parent = f
			f.Parent = gui
		end
	end
	local shade, light = Color3.fromHex("9DB9E4"), Color3.fromHex("F4F4FA")
	puff(0.5, 0.78, 0.92, 0.26, shade, 0.7)
	puff(0.30, 0.66, 0.36, 0.36, light, 0.75)
	puff(0.70, 0.70, 0.34, 0.30, light, 0.7)
	puff(0.52, 0.50, 0.40, 0.66, light, 0.95)
	puff(0.40 + rng:NextNumber(0, 0.25), 0.40, 0.24, 0.42, light, 0.85)
	puff(0.18, 0.80, 0.26, 0.18, light, 0.5)
	gui.Parent = part
	table.insert(self.clouds, { part = part, dir = dir.Unit, distance = 200 })
end
function Sky:setClouds(visible: boolean)
	self.cloudsHidden = not visible
end

-- Called every frame after the camera moves.
function Sky:update(cameraCF: CFrame, fov: number)
	local vp = Workspace.CurrentCamera.ViewportSize
	local tanV = math.tan(math.rad(fov) / 2)
	local tanH = tanV * vp.X / vp.Y
	local far = math.min(960, 2040 / (2 * math.max(tanH, tanV) * 1.06))
	self.far = far
	local parts, cfs = {}, {}
	local function place(s: any, d: number)
		s.part.Size = Vector3.new(2 * d * tanH * 1.05, 2 * d * tanV * 1.05, 0.05)
	end
	local resize = self.lastFar ~= far or self.lastFov ~= fov or self.lastTanH ~= tanH
	if resize then
		place(self.back, far)
	end
	table.insert(parts, self.back.part)
	table.insert(cfs, cameraCF * CFrame.new(0, 0, -far))
	local prev = 0
	for i, h in self.haze do
		local d = FRACTIONS[i] * far
		if resize then
			place(h, d)
			h.frame.BackgroundTransparency = math.exp(((prev / Config.HAZE_LENGTH) ^ 3 - (d / Config.HAZE_LENGTH) ^ 3) * self.hazeAmount)
		end
		prev = d
		table.insert(parts, h.part)
		table.insert(cfs, cameraCF * CFrame.new(0, 0, -d))
	end
	self.lastFar, self.lastFov, self.lastTanH = far, fov, tanH

	local look = cameraCF.LookVector
	local pitch = math.deg(math.asin(math.clamp(look.Y, -1, 1)))
	if not self.lastPitch or math.abs(pitch - self.lastPitch) > 0.15 or resize then
		self.lastPitch = pitch
		local ks = {}
		for i = 0, 14 do
			local t = i / 14
			local el = pitch + math.deg(math.atan((1 - 2 * t) * tanV * 1.05))
			ks[i + 1] = ColorSequenceKeypoint.new(t, colorAt(self.keys, el))
		end
		local seq = ColorSequence.new(ks)
		self.back.gradient.Color = seq
		for _, h in self.haze do
			h.gradient.Color = seq
		end
	end
	local pos = cameraCF.Position
	for _, c in self.clouds do
		local at = pos + c.dir * c.distance
		if self.cloudsHidden then
			at = at + Vector3.new(0, -5000, 0)
		end
		table.insert(parts, c.part)
		table.insert(cfs, CFrame.lookAt(at, at + c.dir))
	end
	Workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

return Sky
