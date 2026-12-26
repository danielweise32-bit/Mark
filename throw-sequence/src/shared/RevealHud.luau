-- Rarity counter, luck headings, the name that fills in letter by letter, and the result.
local Ui = require(script.Parent.Ui)
local Timeline = require(script.Parent.Timeline)
local hex = Color3.fromHex
local RevealHud = {}
RevealHud.__index = RevealHud

local HEADINGS = {
	{ 442.8, "LUCKY!", 138, -3, 1.5, { hex("FFF2C4"), hex("E8C77A") } },
	{ 461, "SUPER LUCKY!", 262, 3.5, 1.55, { hex("FF3E62"), hex("C81440") } },
	{ 473.5, "INSANE LUCK!", 277, -3.5, 1.12, { hex("5CF07A"), hex("3CD8C4") } },
	{ 547.5, "LEGENDARY LUCK!!", 374, 2.6, 1.4, { hex("F4FBE0"), hex("C6E8A0") } },
	{ 590, "GODLY LUCK!!!", 258, -2.6, 1.5, { hex("FFD2D8"), hex("F2A0B4") } },
	{ 630.8, "IMPOSSIBLE!!!", 277, 3, 1.5, { hex("E8DCFF"), hex("B9B4F4") } },
}

local function seq(a: Color3, b: Color3): any
	return ColorSequence.new(a, b)
end

function RevealHud.new(playerGui: any)
	local self = setmetatable({}, RevealHud)
	local L = Ui.layer(playerGui, "ThrowReveal", 12)
	self.layer = L
	local topGroup = L:group(0.5, 0, 1)
	local low = L:group(0.5, 1, 2)
	self.topGroup = topGroup

	-- three nested translucent pills behind the counter
	self.pills = {}
	for i, q in { { 690, 134 }, { 524, 118 }, { 350, 100 } } do
		self.pills[i] = L:frame(topGroup, { name = "Pulse" .. i, cx = 640, cy = 115, w = q[1], h = q[2], r = q[2] / 2, transparency = 1, z = 1 })
		self.pills[i].base = q
	end
	self.counter = L:title(topGroup, { name = "Odds", text = "1 in 1", width = 128, cx = 640, cy = 115, stroke = 5.4, drop = 2, z = 5, w = 700, gradient = { hex("FFFFF2"), hex("ECE6C0") } })
	self.headings = {}
	for i, h in HEADINGS do
		local t = L:title(topGroup, { name = "Heading" .. i, text = h[2], width = h[3], cx = 640, cy = 46, stroke = 5, drop = 2, z = 8, w = 760, gradient = h[6] })
		t:setRotation(h[4])
		t:show(false)
		self.headings[i] = t
	end

	-- name slots, spaced by the finished name so nothing moves as letters arrive
	local name = Timeline.NAME
	local unit = 639 / Ui.unitWidth(name)
	self.slots = {}
	local x = 640 - 639 / 2
	for i = 1, #name do
		local ch = string.sub(name, i, i)
		local w = Ui.unitWidth(string.sub(name, 1, i)) * unit - Ui.unitWidth(string.sub(name, 1, i - 1)) * unit
		if ch ~= " " then
			local slot = {}
			slot.back = L:frame(low, { name = "SlotEdge", x = x - 3.4, y = 567.6, w = w + 6.8, h = 13.4, r = 5, color = Ui.INK, z = 1 })
			slot.bar = L:frame(low, { name = "Slot", x = x + 0.9, y = 571.2, w = w - 1.8, h = 6.2, r = 2, color = hex("F6F6F4"), z = 2 })
			slot.letter = L:title(low, { name = "Letter", text = ch, size = unit, cx = x + w / 2, cy = 553, stroke = 4.4, drop = 1.6, z = 4, w = 120 })
			self.slots[i] = slot
		end
		x += w
	end

	-- result
	self.result = {
		L:title(low, { name = "Variant", text = "RUBY", width = 81, cx = 640, cy = 499, stroke = 4, drop = 1.4, z = 6, gradient = { hex("FF8A84"), hex("D83A5E") } }),
		L:title(low, { name = "Name", text = name, width = 639, cx = 640, cy = 552, stroke = 5, drop = 2, z = 6, gradient = { { 0, hex("F8DC6C") }, { 0.5, hex("EDB54A") }, { 1, hex("C87E2A") } } }),
		L:title(low, { name = "Rarity", text = "INFINITE", width = 154, cx = 640, cy = 609, stroke = 4, drop = 1.4, z = 6, gradient = { hex("D4FBF4"), hex("9CECEC") } }),
	}
	local income = 261
	local rate, bonus = "$15.5Ocd/s", " (x2)"
	local u = income / Ui.unitWidth(rate .. bonus)
	local left = 640 - income / 2
	table.insert(self.result, L:title(low, { name = "Income", text = rate, size = u, cx = left, cy = 654, align = "left", stroke = 4, drop = 1.4, z = 6, gradient = { hex("C8F46C"), hex("7ED83A") } }))
	table.insert(self.result, L:title(low, { name = "Bonus", text = "(x2)", size = u, cx = left + Ui.unitWidth(rate .. " ") * u, cy = 654, align = "left", stroke = 4, drop = 1.4, z = 6, gradient = { hex("FFE86A"), hex("EFBE34") } }))
	self:reset()
	return self
end
function RevealHud:show(v: boolean)
	if self.layer.gui.Enabled ~= v then
		self.layer.gui.Enabled = v
	end
end
function RevealHud:reset()
	self:show(false)
	self.heading = 0
	self.text = nil
	self.slotState = nil
	for _, h in self.headings do
		h:show(false)
	end
	for _, s in self.slots do
		s.back:show(false)
		s.bar:show(false)
		s.letter:show(false)
		s.filled = nil
	end
	for _, r in self.result do
		r:show(false)
	end
	for _, p in self.pills do
		p.inst.BackgroundTransparency = 1
	end
	self.counter:setColors(seq(hex("FFFFF2"), hex("ECE6C0")))
	self.finished = false
end

function RevealHud:update(f: number)
	local text = "1 in " .. Timeline.commas(Timeline.odds(f))
	if text ~= self.text then
		self.text = text
		self.counter:setText(text)
	end
	local enter = math.clamp((f - 336.5) / 7, 0, 1)
	-- the counter thumps once per second while it climbs, harder on each heading
	local current = 0
	for i, h in HEADINGS do
		if f >= h[1] then
			current = i
		end
	end
	local beat = 0
	if current > 0 then
		beat = math.max(0, 1 - (f - HEADINGS[current][1]) / 9)
	end
	if f >= 680 then
		beat = math.max(beat, 1 - (f - 680) / 10)
	end
	self.counter:setSize(self.counter.size * (0.6 + 0.4 * enter) * (1 + 0.12 * beat * beat))
	self.counter:setTransparency(1 - enter)

	if current ~= self.heading then
		if self.heading > 0 then
			self.headings[self.heading]:show(false)
		end
		self.heading = current
		if current > 0 then
			self.headings[current]:show(true)
		end
	end
	if current > 0 then
		local h = HEADINGS[current]
		local t = self.headings[current]
		local u = math.clamp((f - h[1]) / 8, 0, 1)
		t:setSize(t.size * (1 + (h[5] - 1) * (1 - u) ^ 2))
		t:setRotation(h[4] * (1 + 0.5 * (1 - u)))
		local hue = Timeline.HUE(f)
		if current >= 4 then
			t:setColors(seq(Color3.fromHSV((hue - 0.1) % 1, 0.18, 1), Color3.fromHSV((hue + 0.05) % 1, 0.34, 0.92)))
		end
		local c = Color3.fromHSV(hue % 1, 0.8, 0.95)
		for i, p in self.pills do
			local breathe = 0.5 + 0.5 * math.sin(f * 0.42 - i * 0.7)
			local a = ({ 0.2, 0.3, 0.42 })[i] * (0.55 + 0.45 * breathe) + 0.2 * beat
			p.inst.BackgroundColor3 = c
			p.inst.BackgroundTransparency = 1 - math.min(0.75, a)
			local k = 1 + 0.05 * breathe + 0.12 * beat
			local narrow = if f < 547 then 0.72 else 1
			p:resize(p.base[1] * k * narrow, p.base[2] * k * (if f < 547 then 0.92 else 1))
			p.corner.CornerRadius = UDim.new(0.5, 0)
		end
		if current >= 2 then
			local soft = if f < 547 then 0.12 else 0.3
			self.counter:setColors(seq(Color3.fromHSV(hue % 1, soft * 0.6, 1), Color3.fromHSV((hue + 0.12) % 1, soft * 1.3, 0.93)))
		end
	end

	-- name
	local slotsOn = f >= 498 and f < 680
	if slotsOn or self.slotState then
		for i, s in self.slots do
			if s.filled == nil and slotsOn then
				s.back:show(true)
				s.bar:show(true)
				s.filled = false
			end
		end
		self.slotState = slotsOn
	end
	if slotsOn then
		for _, q in Timeline.LETTERS do
			local s = self.slots[q[2]]
			if f >= q[1] and s.filled == false then
				s.filled = true
				s.at = f
				s.back:show(false)
				s.bar:show(false)
				s.letter:show(true)
			end
		end
		for _, s in self.slots do
			if s.filled and s.at then
				local u = math.clamp((f - s.at) / 5, 0, 1)
				s.letter:setSize(s.letter.size * (1 + 0.2 * (1 - u) ^ 2))
				if u >= 1 then
					s.at = nil
				end
			end
		end
	elseif f >= 680 and not self.finished then
		self.finished = true
		for _, s in self.slots do
			s.back:show(false)
			s.bar:show(false)
			s.letter:show(false)
		end
		for _, r in self.result do
			r:show(true)
		end
	end
	if self.finished then
		local a = math.clamp((f - 680) / 12, 0, 1)
		for i, r in self.result do
			-- the lettering is there first and its outline darkens in behind it
			local face = if i == 2 then math.max(0.8, a) else math.clamp(0.35 + a, 0, 1)
			r:setTransparency(1 - face * a, 1 - face)
			if i == 2 then
				r:setSize(r.size * (1 + 0.05 * (1 - a) ^ 2))
			end
		end
	end
end

return RevealHud
