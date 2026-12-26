-- Aiming screen: power meter, prompt, luck plaque, counters. Positions are the measured
-- pixels of throw-hud.png.
local Ui = require(script.Parent.Ui)
local Icons = require(script.Parent.Icons)
local hex = Color3.fromHex
local INK = Ui.INK

local Hud = {}
Hud.__index = Hud

Hud.TOP_Y, Hud.ZERO_Y = 124, 518 -- pill centre at +20 and at 0

function Hud.new(playerGui: any)
	local self = setmetatable({}, Hud)
	local L = Ui.layer(playerGui, "ThrowHud", 10)
	self.layer = L

	------------------------------------------------------------ meter
	local mid = L:group(0.5, 0.5, 2)
	self.mid = mid
	self.meterGlow = {}
	for i = 1, 4 do
		self.meterGlow[i] = L:frame(mid, { x = 594 - i * 2.5, y = 115 - i * 2.5, w = 92 + i * 5, h = 412 + i * 5, r = 28 + i * 2.5, color = hex("FFE27A"), transparency = 1, z = 1 })
	end
	L:frame(mid, { name = "MeterBorder", x = 594, y = 115, w = 92, h = 412, r = 26, color = INK, z = 2 })
	self.fill = L:frame(mid, {
		name = "MeterFill", x = 600, y = 121, w = 80, h = 400, r = 20, z = 3,
		gradient = { { 0, hex("70E257") }, { 0.2, hex("86DF48") }, { 0.42, hex("A4DB3F") }, { 0.61, hex("E3CB41") }, { 0.77, hex("E59F32") }, { 0.9, hex("E66C34") }, { 1, hex("E65A3B") } },
	})
	L:frame(mid, { name = "Gloss", x = 608, y = 130, w = 17, h = 385, r = 8.5, color = Color3.new(1, 1, 1), transparency = 0.76, z = 4 })
	for _, y in { 188, 254.5, 321, 388, 454.5 } do
		L:frame(mid, { name = "Divider", x = 598, y = y - 1.5, w = 84, h = 3, color = INK, z = 5 })
	end
	self.marker = L:frame(mid, { name = "Marker", cx = 640, cy = 223, w = 109, h = 18, r = 9, color = hex("F1F2F3"), stroke = 4.5, strokeColor = hex("2A2A2C"), z = 8 })
	self.value = L:title(mid, { name = "Value", text = "+15", width = 71.5, cx = 722, cy = 223, align = "left", stroke = 3.6, drop = 0.6, z = 8 })
	self.prompt = L:title(mid, { name = "Prompt", text = "TAP TO THROW!", width = 391, cx = 640.5, cy = 573, stroke = 4.3, drop = 1, z = 9 })
	self.power = L:title(mid, { name = "Power", text = "+20 POWER", width = 232, cx = 795, cy = 322, stroke = 4.5, drop = 2.5, z = 9, gradient = { hex("A8F0A0"), hex("7FE07A") } })
	self.power:show(false)

	------------------------------------------------------------ luck plaque
	local tr = L:group(1, 0, 3)
	self.tr = tr
	self.plaque = L:frame(tr, { name = "Plaque", x = 0, y = 0, w = 1, h = 1, clear = true })
	local pl = self.plaque
	for i = 1, 6 do
		L:frame(pl, { name = "Warmth", x = 916 - i * 2.3, y = 45 - i * 2.3, w = 328 + i * 4.6, h = 105 + i * 4.6, r = 15 + i * 2.3, color = hex("F6B62A"), transparency = 0.89, z = 1 })
	end
	L:frame(pl, { name = "PlaqueEdge", x = 914, y = 46, w = 332, h = 108, r = 17, color = hex("2A0F22"), z = 2 })
	L:frame(pl, {
		name = "PlaqueRim", x = 915, y = 44, w = 330, h = 106, r = 16, z = 3, gradientRotation = 20,
		gradient = { { 0, hex("E89AD6") }, { 0.16, hex("E8A8A0") }, { 0.26, hex("F0C04A") }, { 0.45, hex("FFD25A") }, { 0.7, hex("FF9A32") }, { 0.86, hex("FF6A3C") }, { 1, hex("FF7A8A") } },
	})
	L:frame(pl, {
		name = "PlaqueFace", x = 918, y = 47, w = 324, h = 100, r = 13, z = 4, gradientRotation = 72,
		gradient = { { 0, hex("CF62C6") }, { 0.28, hex("D277E2") }, { 0.5, hex("B95CE4") }, { 0.72, hex("9440DC") }, { 1, hex("7A2ACE") } },
	})
	L:frame(pl, { name = "PlaqueSheen", x = 921, y = 50, w = 318, h = 4, r = 2, color = Color3.new(1, 1, 1), transparency = 0.86, z = 5 })
	self.shade = L:frame(pl, { name = "PlaqueShade", x = 918, y = 47, w = 324, h = 100, r = 13, color = hex("2A0A3C"), transparency = 1, z = 5 })
	self.luckText = L:title(pl, { name = "Luck", text = "100x LUCK", width = 188, cx = 1126.5, cy = 95, stroke = 4, drop = 1, z = 6, gradient = { { 0, hex("F0E6BE") }, { 0.3, hex("EBDD9C") }, { 0.6, hex("E2C980") }, { 1, hex("D2AE56") } } })
	local clover = L:frame(pl, { name = "Clover", cx = 975, cy = 91, w = 119, h = 119, clear = true, z = 9 })
	Icons.clover(clover.inst, 1)
	Icons.glint(clover.inst, 0.52, 0.605, 0.085, 9, hex("DDF6DC"))
	self.clover = clover

	L:frame(pl, { name = "TicketEdge", x = 1022, y = 131, w = 115, h = 52, r = 26, color = hex("15131F"), z = 10 })
	local ticket = L:frame(pl, { name = "Ticket", x = 1025, y = 134, w = 109, h = 46, r = 23, z = 11, gradient = { hex("363A50"), hex("26283C") } })
	local c1 = L:frame(ticket, { name = "Carrot", x = 5, y = 7, w = 49, h = 36, clear = true })
	Icons.carrot(c1.inst, 1)
	self.count = L:text(ticket, { name = "Count", text = "1", width = 10.5, cx = 88, cy = 24.5, stroke = 4, z = 3, gradient = { { 0, hex("FFF23A") }, { 0.35, hex("F4F04A") }, { 0.55, hex("6FE0B0") }, { 0.8, hex("3FA8F0") }, { 1, hex("5A6CF0") } } })

	L:frame(pl, { name = "DetailsEdge", x = 1014, y = 191, w = 133, h = 43.5, r = 12, color = hex("10131F"), z = 10 })
	L:frame(pl, { name = "DetailsBase", x = 1018, y = 195, w = 125, h = 35, r = 8, color = hex("2558B4"), z = 11 })
	L:frame(pl, { name = "Details", x = 1018, y = 195, w = 125, h = 31.5, r = 8, z = 12, gradient = { { 0, hex("78CBF6") }, { 0.22, hex("5CB2F0") }, { 0.55, hex("4796E8") }, { 1, hex("3A7EDC") } } })
	L:text(pl, { name = "DetailsText", text = "DETAILS", width = 73, cx = 1080, cy = 211, stroke = 3, z = 13 })

	-- the plaque switches the carrot on and off, DETAILS opens the list of odds
	local function press(name: string): any
		return function()
			if self.onPress then
				self.onPress(name)
			end
		end
	end
	L:button(pl, { name = "PlaqueHit", x = 914, y = 44, w = 332, h = 140, on = press("plaque") })
	L:button(pl, { name = "DetailsHit", x = 1008, y = 186, w = 145, h = 52, z = 21, on = press("details") })

	-- gold pill that replaces the plaque once the luck is spent
	self.spent = L:frame(tr, { name = "Spent", x = 0, y = 0, w = 1, h = 1, clear = true, z = 2 })
	local sp = self.spent
	L:frame(sp, { x = 1000, y = 49, w = 244, h = 60, r = 26, color = INK, z = 1 })
	L:frame(sp, { x = 1003, y = 52, w = 238, h = 53, r = 24, z = 2, gradientRotation = 0, gradient = { hex("F6DC8A"), hex("F0C85A"), hex("F4D27A") } })
	L:title(sp, { text = "100x LUCK", width = 189, cx = 1129, cy = 79, stroke = 4.5, drop = 2, z = 4 })
	local c2 = L:frame(sp, { cx = 1002, cy = 76, w = 82, h = 82, clear = true, z = 6 })
	Icons.clover(c2.inst, 1)
	self.spent:show(false)

	------------------------------------------------------------ counters
	local bl = L:group(0, 1, 2)
	self.corner = bl
	local carrot = L:frame(bl, { name = "Carrot", x = 69, y = 552.5, w = 47, h = 35, clear = true })
	Icons.carrot(carrot.inst, 1)
	local arm = L:frame(bl, { name = "Arm", x = 69.5, y = 593.5, w = 36, h = 40, clear = true })
	Icons.arm(arm.inst, 1)
	local cyan = { { 0, hex("2E7CE0") }, { 0.25, hex("2F92E2") }, { 0.55, hex("26AEE2") }, { 0.8, hex("2CCCDC") }, { 1, hex("30D4DA") } }
	self.carrots = L:text(bl, { name = "Carrots", text = "1", width = 10.5, cx = 125, cy = 568, align = "left", stroke = 4, gradient = cyan })
	self.strength = L:text(bl, { name = "Strength", text = "11433", width = 79, cx = 124, cy = 613, align = "left", stroke = 4, gradient = cyan })
	self.stats = { carrots = "1", strength = "11433", lit = true }
	return self
end
-- What the counters read, and whether the next throw spends a carrot.
function Hud:setStats(carrots: string, strength: string, lit: boolean)
	self.stats = { carrots = carrots, strength = strength, lit = lit }
	self.carrots:setText(carrots)
	self.count:setText(carrots)
	self.strength:setText(strength)
	self:setPlaqueDim(if lit then 0 else 1)
end

-- p is the pill centre in reference pixels.
function Hud:setMarker(y: number, label: string)
	self.marker:move(640, y)
	self.value:move(722, y)
	if self.label ~= label then
		self.label = label
		self.value:setText(label)
	end
end
function Hud.valueAt(y: number): number
	return math.clamp(math.floor(20 - (y - Hud.TOP_Y) / (Hud.ZERO_Y - Hud.TOP_Y) * 20 + 0.5), 0, 20)
end

local PLAIN = Color3.fromRGB(242, 243, 245)

-- Everything back to the aiming look.
function Hud:reset()
	self.layer.gui.Enabled = true
	self.mid:show(true)
	self.mid:setZoom(1, 646, 357)
	self.corner:setZoom(1, 60, 640)
	self.tr:setZoom(1, 1240, 30)
	self.prompt:setText("TAP TO THROW!")
	self.prompt.face.inst.TextColor3 = PLAIN
	self.prompt:setSize(self.prompt.size)
	self.marker.inst.BackgroundColor3 = hex("F1F2F3")
	self.power:show(false)
	self.plaque:show(true)
	self.spent:show(false)
	self:setStats(self.stats.carrots, self.stats.strength, self.stats.lit)
	self:setGlow(0)
	self:setPlaquePop(1)
end
function Hud:hideAll()
	self.layer.gui.Enabled = false
end
function Hud:setGlow(a: number, color: Color3?)
	for i, g in self.meterGlow do
		g.inst.BackgroundTransparency = 1 - a * (0.62 - i * 0.12)
		if color then
			g.inst.BackgroundColor3 = color
		end
	end
end
function Hud:setPromptTint(a: number)
	self.prompt.face.inst.TextColor3 = PLAIN:Lerp(hex("DDB94E"), a)
end
function Hud:setPromptPop(k: number)
	self.prompt:setSize(self.prompt.size * k)
end
function Hud:setPlaquePop(k: number)
	self.tr:setZoom(k, 1240, 60)
end
-- The plaque falls into shadow once its luck is being spent.
function Hud:setPlaqueDim(a: number)
	self.shade.inst.BackgroundTransparency = 1 - 0.62 * a
	self.luckText.face.inst.TextColor3 = Color3.new(1, 1, 1):Lerp(hex("8A7A62"), a)
end
local GRADES = { ["PERFECT!"] = "8FEE86", ["GREAT!"] = "D2F06E", ["GOOD!"] = "FFE27A", ["WEAK!"] = "F5A56E" }
-- The verdict on the throw, e.g. "PERFECT!" and "+20 POWER".
function Hud:verdict(grade: string, gain: string)
	self.prompt:setText(grade)
	self.prompt.face.inst.TextColor3 = hex(GRADES[grade])
	self.marker.inst.BackgroundColor3 = if grade == "PERFECT!" then hex("9CF08C") else hex(GRADES[grade])
	self.power:setText(gain)
	self.power:show(true)
end
function Hud:setPower(size: number, alpha: number, f: number)
	self.power:setSize(self.power.size * size)
	self.power:setTransparency(1 - alpha)
	self.power:move(795 + 12 * (1 - size), 372 - 38 * math.clamp((f - 60) / 24, 0, 1) - 12 * size)
end
function Hud:destroy()
	self.layer:destroy()
end

return Hud
