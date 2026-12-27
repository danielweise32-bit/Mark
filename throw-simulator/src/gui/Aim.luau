-- Aiming screen: power meter, prompt, luck plaque, counters. Positions are the measured
-- pixels of the screenshot. Meter and plaque show on the platform, the counters everywhere.
local shared = game:GetService("ReplicatedStorage"):WaitForChild("ThrowGame")
local Ui = require(shared:WaitForChild("Ui"))
local Icons = require(shared:WaitForChild("Icons"))
local Bus = require(shared:WaitForChild("Bus"))
local Rules = require(shared:WaitForChild("Rules"))
local Sounds = require(shared:WaitForChild("Sounds"))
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

	self.ticked = L:frame(pl, { name = "InPlay", cx = 1231, cy = 60, w = 46, h = 46, clear = true, z = 14 })
	Icons.tick(self.ticked.inst, 1)
	self.ticked:show(false)
	-- the plaque switches the rainbow carrot on and off for the next throw; DETAILS opens the
	-- animals with their odds
	local function lucky()
		if Bus.s and Bus.s.lucky > 0 then
			Bus.lucky = not Bus.lucky
			Sounds.play(if Bus.lucky then "count" else "click")
			self:refresh()
			Bus.say(if Bus.lucky then "Rainbow carrot goes with your next throw: 100x luck" else "Rainbow carrot saved for later", "plain")
		else
			Sounds.play("no")
			Bus.say("Rainbow carrots come from quests, awards and chests", "plain")
		end
	end
	local function details()
		Sounds.play("click")
		Bus.fire("window", "animals")
	end
	L:button(pl, { name = "PlaqueHit", x = 914, y = 44, w = 332, h = 140, on = lucky })
	L:button(pl, { name = "DetailsHit", x = 1008, y = 186, w = 145, h = 52, z = 21, on = details })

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
	------------------------------------------------------------ coins, above the other two
	local gold = { hex("FFF08A"), hex("FFC93A"), hex("F0A428") }
	local coin = L:frame(bl, { name = "Coin", x = 71, y = 506, w = 35, h = 35, clear = true })
	Icons.coin(coin.inst, 1)
	self.size = 79 / Ui.unitWidth("11433")
	self.coins = L:text(bl, { name = "Coins", text = "0", size = self.size, cx = 124, cy = 523, w = 400, align = "left", stroke = 4, gradient = gold })
	self.income = L:text(bl, { name = "Income", text = "", size = 19, cx = 200, cy = 524, w = 300, align = "left", stroke = 3, color = hex("C8F46C") })
	-- what was just earned pops up beside its counter
	self.pops = {}
	for i, q in { { "coins", 523, "FFE45C" }, { "strength", 613, "8CF0F4" } } do
		self.pops[q[1]] = { t = 9, sum = 0, y = q[2], item = L:text(bl, { name = "Plus" .. q[1], text = "", size = 25, cx = 220, cy = q[2], w = 260, align = "left", stroke = 3.4, color = hex(q[3]) }) }
	end
	self.shown = 0
	self.mid:show(false)
	self.tr:show(false)
	self:setMarker(Hud.ZERO_Y, "+0")
	return self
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
local PLAIN = Color3.fromRGB(242, 243, 245)
function Hud:setGlow(a: number, color: Color3?)
	for i, g in self.meterGlow do
		g.inst.BackgroundTransparency = 1 - a * (0.62 - i * 0.12)
		if color then
			g.inst.BackgroundColor3 = color
		end
	end
end
-- The meter comes up when you step onto the platform with food in your hand.
function Hud:aim(on: boolean)
	self.mid:show(on)
	self.tr:show(on)
	if on then
		self.verdictAt = nil
		self.prompt:setText("TAP TO THROW!")
		self.prompt.face.inst.TextColor3 = PLAIN
		self.marker.inst.BackgroundColor3 = hex("F1F2F3")
		self.power:show(false)
		self:setGlow(0)
		self:refresh()
	end
end
local GRADES = { ["PERFECT!"] = "8FEE86", ["GREAT!"] = "D2F06E", ["GOOD!"] = "FFE27A", ["WEAK!"] = "F5A56E" }
-- What the reading was worth: "PERFECT!" and "+20 POWER".
function Hud:verdict(value: number)
	local grade = Rules.grade(value)
	local color = hex(GRADES[grade])
	self.prompt:setText(grade)
	self.prompt.face.inst.TextColor3 = color
	self.marker.inst.BackgroundColor3 = if value >= 19 then hex("9CF08C") else color
	self.power:setText("+" .. value .. " POWER")
	self.power:show(true)
	self.verdictAt = os.clock()
	self.glows = value >= 19
end

function Hud:refresh()
	local s, info = Bus.s, Bus.info
	if not s then
		return
	end
	self.strength:setText(Rules.short(s.strength))
	self.carrots:setText(Rules.short(s.lucky))
	self.count:setText(Rules.short(s.lucky))
	self.income:setText(if info.income > 0 then "+" .. Rules.short(info.income) .. "/s" else "")
	-- without a carrot the plaque lies in shadow; with one in play it is ticked and glows
	local dim = if s.lucky > 0 then 0 else 1
	self.ticked:show(Bus.lucky)
	self.shade.inst.BackgroundTransparency = 1 - 0.62 * dim
	self.luckText.face.inst.TextColor3 = Color3.new(1, 1, 1):Lerp(hex("8A7A62"), dim)
end
function Hud:earned(what: string, n: number)
	local q = self.pops[what]
	if n > 0 then
		q.sum = if q.t < 0.7 then q.sum + n else n
		q.t = 0
		q.item:setText("+" .. Rules.short(q.sum))
	end
end

function Hud:step(dt: number)
	local s = Bus.s
	if s then
		-- the number runs up to what is really there
		local gap = s.coins - self.shown
		self.shown = if math.abs(gap) < 1 then s.coins else self.shown + gap * math.min(1, dt * 9)
		local text = Rules.short(math.floor(self.shown))
		if text ~= self.coinText then
			self.coinText = text
			self.coins:setText(text)
		end
		local right = 124 + Ui.unitWidth(text) * self.size + 12
		self.income:move(right, 524 - 9.5)
		for what, q in self.pops do
			q.t += dt
			local a = math.clamp((1.2 - q.t) / 0.3, 0, 1)
			q.item:show(a > 0)
			if a > 0 then
				local x = if what == "coins" then right + (if Bus.info.income > 0 then Ui.unitWidth(self.income.inst.Text) * 19 + 14 else 0) else 124 + Ui.unitWidth(self.strength.inst.Text) * self.size + 12
				q.item:move(x, q.y - 12.5 - 5 * math.max(0, 1 - q.t / 0.12))
				q.item.inst.TextTransparency = 1 - a
				q.item.stroke.Transparency = 1 - a
			end
		end
	end
	if Bus.aiming then
		local beat = if Bus.lucky then 1 + 0.03 * math.sin(os.clock() * 9) else 1
		self.tr:setZoom(beat, 1090, 100)
		local v = Bus.meter or 0
		self:setMarker(Hud.ZERO_Y - (Hud.ZERO_Y - Hud.TOP_Y) * v / 20, "+" .. math.floor(v + 0.5))
		if self.verdictAt then
			local t = os.clock() - self.verdictAt
			local pop = math.max(0, 1 - t / 0.16)
			self.prompt:setSize(self.prompt.size * (1 + 0.28 * pop * pop))
			self.power:setSize(self.power.size * (0.6 + 0.4 * math.min(1, t / 0.12)))
			self.power:move(795, 340 - 24 * math.min(1, t / 0.4))
			self:setGlow(if self.glows then 0.9 * math.max(0, 1 - t / 0.5) else 0)
		else
			self.prompt:setSize(self.prompt.size * (1 + 0.025 * math.sin(os.clock() * 6)))
		end
	end
end

return Hud
