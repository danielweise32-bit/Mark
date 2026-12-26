--!strict
-- Scope overlay: a true circular window with darkened glass edge, fine reticle and range data.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Creatures = require(Shared.Creatures)
local State = require(script.Parent.Parent.State)
local Kit = require(script.Parent.Kit)
local make = Kit.make
local ScopeUi = {}
local gui: ScreenGui
local lens: Frame
local parts: { [string]: any } = {}
local RINGS, RING = 12, 0.0095 -- count, and thickness as a share of the lens

function ScopeUi.start()
	gui = make("ScreenGui", { Name = "Scope", DisplayOrder = 5, IgnoreGuiInset = true, ResetOnSpawn = false, Enabled = false })
	-- square that always matches the screen height; the circle lives inside it
	local sq = make("Frame", { Name = "Lens", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.94, 0.94), SizeConstraint = Enum.SizeConstraint.RelativeYY, Parent = gui })
	lens = sq
	local INKY = Color3.fromRGB(8, 8, 16)
	-- the ring stroke covers the corners of the square; four slabs cover the rest of the screen
	local mask = make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = sq }, { Kit.round() })
	parts.mask = make("UIStroke", { Color = INKY, Thickness = 200, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = mask })
	for _, d in { { -4, -0.5, 4, 2 }, { 1, -0.5, 4, 2 }, { -0.5, -1, 2, 1 }, { -0.5, 1, 2, 1 } } do
		make("Frame", { BackgroundColor3 = INKY, BorderSizePixel = 0, Position = UDim2.fromScale(d[1], d[2]), Size = UDim2.fromScale(d[3], d[4]), Parent = sq })
	end
	-- darkened glass edge: touching rings that fade towards the middle, then a coloured rim
	for i = 1, RINGS do
		local d = 1 - 2 * RING * i
		local f = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(d, d), Parent = sq }, { Kit.round() })
		parts["edge" .. i] = make("UIStroke", { Color = INKY, Transparency = 1 - 0.8 * (1 - (i - 0.5) / RINGS) ^ 1.7, Thickness = 8, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = f })
	end
	local rim = make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = sq }, { Kit.round() })
	parts.rim = make("UIStroke", { Color = Color3.fromRGB(120, 225, 255), Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = rim })
	-- reticle: heavy posts, hairlines, mil ticks, centre dot
	local function line(x: number, y: number, w: UDim, h: UDim, c: Color3): Frame
		return make("Frame", { BorderSizePixel = 0, BackgroundColor3 = c, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.new(w, h), Parent = sq })
	end
	local ink = Color3.fromRGB(12, 12, 20)
	line(0.125, 0.5, UDim.new(0.25, 0), UDim.new(0, 7), ink); line(0.875, 0.5, UDim.new(0.25, 0), UDim.new(0, 7), ink); line(0.5, 0.125, UDim.new(0, 7), UDim.new(0.25, 0), ink); line(0.5, 0.875, UDim.new(0, 7), UDim.new(0.25, 0), ink)
	line(0.35, 0.5, UDim.new(0.22, 0), UDim.new(0, 2), ink); line(0.65, 0.5, UDim.new(0.22, 0), UDim.new(0, 2), ink); line(0.5, 0.35, UDim.new(0, 2), UDim.new(0.22, 0), ink); line(0.5, 0.65, UDim.new(0, 2), UDim.new(0.22, 0), ink)
	for i = 1, 4 do
		local o = 0.035 + i * 0.04
		line(0.5 - o, 0.5, UDim.new(0, 2), UDim.new(0.014, 0), ink); line(0.5 + o, 0.5, UDim.new(0, 2), UDim.new(0.014, 0), ink); line(0.5, 0.5 + o, UDim.new(0.014 + (i % 2) * 0.01, 0), UDim.new(0, 2), ink)
	end
	parts.dot = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(6, 6), BackgroundColor3 = Color3.fromRGB(255, 58, 62), BorderSizePixel = 0, Parent = sq }, { Kit.round(), Kit.stroke(1, Kit.INK, true) })
	-- four brackets close in on a valid target
	parts.brackets = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.16, 0.16), Visible = false, Parent = sq })
	for _, c in { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } } do
		for _, wh in { { 16, 4 }, { 4, 16 } } do make("Frame", { AnchorPoint = Vector2.new(c[1], c[2]), Position = UDim2.fromScale(c[1], c[2]), Size = UDim2.fromOffset(wh[1], wh[2]), BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1), Parent = parts.brackets }, { Kit.stroke(1.5, Kit.INK, true) }) end
	end
	parts.name = Kit.label(sq, "", UDim2.fromScale(0.1, 0.33), UDim2.fromScale(0.8, 0.06), { size = 30, stroke = 3.5 })
	parts.rarity = Kit.label(sq, "", UDim2.fromScale(0.1, 0.385), UDim2.fromScale(0.8, 0.035), { size = 18, stroke = 2.5 })
	parts.dist = Kit.label(sq, "", UDim2.fromScale(0.56, 0.53), UDim2.fromScale(0.3, 0.045), { size = 24, stroke = 3, align = Enum.TextXAlignment.Left })
	parts.state = Kit.label(sq, "", UDim2.fromScale(0.56, 0.572), UDim2.fromScale(0.35, 0.03), { size = 15, stroke = 2, align = Enum.TextXAlignment.Left })
	-- range strip along the bottom of the glass
	local strip, fill = Kit.bar(sq, UDim2.fromScale(0.32, 0.875), UDim2.new(0.36, 0, 0, 12), Kit.GREEN)
	parts.fill, parts.strip = fill, strip
	parts.range = Kit.label(sq, "", UDim2.fromScale(0.32, 0.895), UDim2.fromScale(0.36, 0.04), { size = 15, stroke = 2 })
	parts.zoom = Kit.label(sq, "", UDim2.fromScale(0.4, 0.83), UDim2.fromScale(0.2, 0.035), { size = 17, stroke = 2 })
	parts.breath = Kit.label(sq, "", UDim2.fromScale(0.3, 0.79), UDim2.fromScale(0.4, 0.035), { size = 14, stroke = 2 })
	local texts = {}
	for _, l in sq:GetChildren() do
		if l:IsA("TextLabel") then table.insert(texts, { l = l, size = l.TextSize, stroke = l:FindFirstChildOfClass("UIStroke"), thick = (l:FindFirstChildOfClass("UIStroke") :: UIStroke).Thickness }) end
	end
	local function fit()
		local h = workspace.CurrentCamera.ViewportSize.Y * 0.94
		-- positions are shares of the lens, so the type has to follow it down to phone size
		local k = math.clamp(h / 677, 0.56, 1.6)
		for _, t in texts do t.l.TextSize = math.max(10, t.size * k); t.stroke.Thickness = math.max(1.4, t.thick * k) end
		strip.Size = UDim2.new(0.36, 0, 0, 12 * k)
		parts.mask.Thickness = math.ceil(h * 0.24)
		for i = 1, RINGS do parts["edge" .. i].Thickness = h * RING end
	end
	fit()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	gui.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
end

function ScopeUi.show(on: boolean, rim: Color3?)
	gui.Enabled = on
	if rim then parts.rim.Color = rim end
end
-- a = 0..1 iris opening while the scope comes up
function ScopeUi.iris(a: number)
	local s = 0.94 * (1.5 - 0.5 * a)
	lens.Size = UDim2.fromScale(s, s)
end

local lastTarget: number? = nil
function ScopeUi.target(view: any, dist: number?, range: number, zoom: number, biome: string): boolean
	local locked = State.data and not State.data.biomes[biome]
	local inRange = dist ~= nil and dist <= range
	parts.zoom.Text = string.format("%.1fx", zoom)
	parts.range.Text = "MAX RANGE " .. range
	local f = math.clamp((dist or range * 1.2) / range, 0, 1)
	parts.fill.Size = UDim2.fromScale(math.max(0.04, f), 1)
	local newLock = false
	if dist then
		parts.dist.Text = math.floor(dist) .. " studs"
		parts.dist.TextColor3 = if inRange then Color3.new(1, 1, 1) else Color3.fromRGB(255, 96, 92)
	else
		parts.dist.Text = ""
	end
	parts.state.TextColor3 = Color3.fromRGB(255, 120, 110)
	parts.state.Text = if dist and not inRange then "OUT OF RANGE" elseif view and locked then "LOCKED BIOME" else ""
	if view then
		local c = Creatures.RarityColor[view.sp.rarity]
		parts.name.Text = view.sp.name
		parts.name.TextColor3 = c
		parts.rarity.Text = view.sp.rarity:upper() .. (if view.vigor > 1 then "  +" .. (if view.vigor == 3 then "RADIANT" else "ENERGETIC") else "")
		parts.rarity.TextColor3 = if view.vigor == 3 then Color3.fromRGB(255, 226, 110) else Color3.new(1, 1, 1)
		local ok = inRange and not locked
		parts.dot.BackgroundColor3 = if ok then Color3.fromRGB(110, 255, 120) else Color3.fromRGB(255, 58, 62)
		if lastTarget ~= view.id then
			newLock = ok
			parts.brackets.Visible = ok
			parts.brackets.Size = UDim2.fromScale(0.26, 0.26)
			Kit.tween(parts.brackets, 0.18, { Size = UDim2.fromScale(0.15, 0.15) }, Enum.EasingStyle.Back)
		end
		lastTarget = view.id
	else
		parts.name.Text, parts.rarity.Text = "", ""
		parts.dot.BackgroundColor3 = Color3.fromRGB(255, 58, 62)
		parts.brackets.Visible = false
		lastTarget = nil
	end
	return newLock
end
function ScopeUi.breath(left: number, holding: boolean)
	parts.breath.Text = if holding then "STEADY " .. string.rep("|", math.ceil(left * 12)) elseif left < 0.99 then string.rep("|", math.ceil(left * 12)) else ""
end
return ScopeUi
