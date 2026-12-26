-- What is on screen during the flight: the luck multiplier and the area strip.
local Ui = require(script.Parent.Ui)
local Zones = require(script.Parent.Zones)
local Timeline = require(script.Parent.Timeline)
local hex = Color3.fromHex
local FlightHud = {}
FlightHud.__index = FlightHud

local function seq(a: Color3, b: Color3): any
	return ColorSequence.new(a, b)
end

-- frames on which the counter ticks over once it has slowed down
local TICKS = { 160, 165, 169, 174, 179, 186, 192, 198, 203, 209, 215, 222, 228, 236, 245, 254, 263, 272, 281 }

function FlightHud.new(playerGui: any)
	local self = setmetatable({}, FlightHud)
	local L = Ui.layer(playerGui, "ThrowFlight", 12)
	self.layer = L
	local g = L:group(0.5, 0, 1)
	self.group = g
	self.panel = L:frame(g, { name = "Tint", x = 392, y = -50, w = 498, h = 175, r = 42, gradient = { hex("FFFFFF"), hex("FFFFFF") }, transparency = 0.6, z = 1 })
	self.strip = L:frame(g, { name = "Strip", x = 256, y = 129, w = 768, h = 52, color = Color3.new(1, 1, 1), z = 2, gradientRotation = 0, gradient = { hex("14283C"), hex("14283C") }, gradientAlpha = { { 0, 1 }, { 0.1, 0.72 }, { 0.26, 0.5 }, { 0.74, 0.5 }, { 0.9, 0.72 }, { 1, 1 } } })
	self.number = L:title(g, { name = "Multiplier", text = "1.00X", fit = "42.38X", width = 192, cx = 640, cy = 50, stroke = 5, drop = 2, z = 4, gradient = { hex("FFFFF4"), hex("EDE39E") } })
	L:title(g, { name = "Luck", text = "LUCK", width = 61, cx = 640, cy = 94, stroke = 3.4, drop = 1, z = 4 })
	self.name = L:title(g, { name = "Area", text = "Forest", fit = "Shadow Realm", width = 270, cx = 640, cy = 154, align = "left", stroke = 3, strokeColor = hex("1B2430"), drop = 0.6, z = 4, w = 600 })
	self.symbol = L:text(g, { name = "Symbol", text = "🌱", size = 50, w = 90, cx = 800, cy = 154, z = 5 })
	self.symbol.inst.TextColor3 = Color3.new(1, 1, 1)
	L.gui.Enabled = false
	self.panelSize, self.panelPos = self.panel.inst.Size, self.panel.inst.Position
	return self
end
function FlightHud:reset()
	self:show(false)
	self.idx, self.since = nil, nil
end
function FlightHud:show(v: boolean)
	if self.layer.gui.Enabled ~= v then
		self.layer.gui.Enabled = v
	end
end

-- A shorter throw leaves the recorded flight early. From then on `eq` is the frame of the
-- full flight that has come just as far, and `area` the area the item is over.
function FlightHud:update(f: number, eq: number?, area: number?)
	-- area
	local idx = 1
	for i, start in Timeline.LABELS do
		if f >= start then
			idx = i
		end
	end
	local started = Timeline.LABELS[idx]
	if area then
		idx = math.max(area, self.idx or 1)
		if idx ~= self.idx then
			self.since = f
		end
		started = self.since or f - 12
	end
	local zone = Zones[idx]
	local size = self.name.size
	if self.idx ~= idx then
		self.idx = idx
		self.name:setText(zone.name)
		self.name.face.inst.TextColor3 = zone.labelColor
		self.name.edge.inst.TextColor3 = zone.labelColor:Lerp(Color3.new(0, 0, 0), 0.62)
		self.name.face.stroke.Color = zone.labelColor:Lerp(Color3.new(0, 0, 0), 0.72)
		self.name.edge.stroke.Color = zone.labelColor:Lerp(Color3.new(0, 0, 0), 0.72)
		self.symbol:setText(zone.symbol)
		self.nameWidth = Ui.unitWidth(zone.name) * size
	end
	local w = self.nameWidth
	local total = w + 14 + 48
	local x0 = 640 - total / 2
	self.name:move(x0, 154)
	local long = if area then 12 else (Timeline.LABELS[idx + 1] or 290) - started
	local grow = math.clamp((f - started) / math.min(12, long), 0, 1)
	self.symbol:setTextSize(50 * (0.62 + 0.38 * grow))
	self.symbol:move(x0 + w + 14 + 24, 154)
	local a = math.clamp((f - 108.5) / 3, 0, 1)
	self.name:setTransparency(1 - a)

	-- number
	self.number:setText(string.format("%.2fX", Timeline.LUCK(eq or f)))
	local early = math.clamp((168 - (eq or f)) / 14, 0, 1)
	local hue = (f * 0.083) % 1
	local cream1, cream2 = hex("FFFFF6"), hex("ECE29A")
	if early > 0 then
		local h1, h2 = Color3.fromHSV(hue, 0.55, 0.95), Color3.fromHSV((hue + 0.16) % 1, 0.6, 0.92)
		self.number:setColors(seq(cream1:Lerp(h1, early), cream2:Lerp(h2, early)))
	elseif self.wasEarly ~= false then
		self.number:setColors(seq(cream1, cream2))
	end
	self.wasEarly = early > 0
	local pop = math.clamp(1 - (f - started) / 5, 0, 1)
	local settle = math.clamp((290 - f) / 4, 0, 1)
	self.number:setSize(self.number.size * (1 + 0.1 * pop * pop))
	self.number:setRotation((if idx % 2 == 0 then 1 else -1) * 3 * pop * settle)

	-- tint behind it
	local p1 = Color3.fromHSV((hue + 0.35) % 1, 0.62, 1)
	local p2 = Color3.fromHSV((hue + 0.52) % 1, 0.66, 1)
	local late1, late2 = hex("BFE2F6"), hex("DCE6C4")
	self.panel.gradient.Color = seq(late1:Lerp(p1, early), late2:Lerp(p2, early))
	self.panel.inst.BackgroundTransparency = 0.7 - 0.24 * early
	-- it jumps wider on every tick of the counter and creeps back in, and jumps
	-- further, slightly tilted, when the area changes
	local tick = 160
	for _, t in TICKS do
		if f >= t then
			tick = t
		end
	end
	local k = 1.03 - 0.16 * math.clamp((f - tick) / 9, 0, 1) * (1 - early)
	if idx > 8 then
		k += 0.36 * pop * pop * settle
	end
	local size, pos = self.panelSize, self.panelPos
	local grown = size.X.Offset * (k - 1)
	self.panel.inst.Size = UDim2.new(size.X.Scale, size.X.Offset + grown, size.Y.Scale, size.Y.Offset)
	self.panel.inst.Position = UDim2.new(pos.X.Scale, pos.X.Offset + grown * (self.panel.inst.AnchorPoint.X - 0.5), pos.Y.Scale, pos.Y.Offset)
	self.panel.inst.Rotation = if idx > 8 then (if idx % 2 == 0 then 1 else -1) * 2.6 * pop * settle else 0
end

return FlightHud
