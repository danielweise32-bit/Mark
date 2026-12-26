-- Everything on screen that belongs to the game around the throw: cash, the menu buttons,
-- the shop, creature and rebirth windows, and short messages.
local Workspace = game:GetService("Workspace")
local Ui = require(script.Parent.Ui)
local Icons = require(script.Parent.Icons)
local Rules = require(script.Parent.Rules)
local Beasts = require(script.Parent.Beasts)
local hex = Color3.fromHex
local INK = Ui.INK

local Hud = {}
Hud.__index = Hud

local GREEN = { "A8F06A", "5CCB3C", "3A9A26" }
local BLUE = { "78CBF6", "4796E8", "2558B4" }
local GREY = { "B4BCC8", "8A93A4", "5C6474" }
local RED = { "FF8A84", "E8404C", "A82438" }
local PURPLE = { "D277E2", "9440DC", "5E22A8" }
local GOLD = { "FFE27A", "F0A428", "B4700C" }

local function seq(a: string, b: string): any
	return ColorSequence.new(hex(a), hex(b))
end

-- Raised button like DETAILS on the plaque: dark edge, darker foot, lit face.
local function chunky(L: any, parent: any, x: number, y: number, w: number, h: number, pal: any, z: number, name: string, on: any): any
	local r = math.min(18, h * 0.28)
	local b: any = { x = x, y = y, w = w, h = h }
	L:frame(parent, { name = "Edge", x = x, y = y, w = w, h = h, r = r + 3, color = INK, z = z })
	b.foot = L:frame(parent, { name = "Foot", x = x + 4, y = y + 4, w = w - 8, h = h - 8, r = r, color = hex(pal[3]), z = z + 1 })
	b.face = L:frame(parent, { name = "Face", x = x + 4, y = y + 4, w = w - 8, h = h - 13, r = r, gradient = { hex(pal[1]), hex(pal[2]) }, z = z + 2 })
	b.hit = L:button(parent, { name = name, x = x, y = y, w = w, h = h, z = z + 9, on = on })
	function b:paint(p: any)
		self.foot.inst.BackgroundColor3 = hex(p[3])
		self.face.gradient.Color = seq(p[1], p[2])
	end
	return b
end

function Hud.new(playerGui: any, touch: boolean, on: any)
	local self = setmetatable({ on = on, touch = touch, cash = 0, rate = 0, windows = {}, toasts = {} }, Hud)
	local L = Ui.layer(playerGui, "ThrowGame", 11)
	self.layer = L

	------------------------------------------------------------ cash, above the other counters
	local bl = L:group(0, 1, 1)
	local coin = L:frame(bl, { name = "Coin", x = 72, y = 505, w = 35, h = 35, clear = true })
	Icons.coin(coin.inst, 1)
	self.strengthSize = 79 / Ui.unitWidth("11433")
	self.cashText = L:text(bl, { name = "Cash", text = "$0", size = self.strengthSize, cx = 125, cy = 523, align = "left", w = 400, stroke = 4, gradient = { hex("C8F46C"), hex("5CCB3C") } })
	self.rateText = L:text(bl, { name = "Rate", text = "", size = self.strengthSize * 0.7, cx = 200, cy = 524, align = "left", w = 300, stroke = 3, gradient = { hex("FFFFFF"), hex("D4E4C8") } })

	------------------------------------------------------------ menu
	local mr = L:group(1, 0.5, 2)
	self.side = mr
	self.menu = {}
	for i, q in { { "shop", "SHOP", "basket", BLUE }, { "creatures", "CREATURES", "paw", GREEN }, { "rebirth", "REBIRTH", "rebirth", PURPLE }, { "place", "PLAZA", "flag", GOLD } } do
		local x, y = 1160, 262 + (i - 1) * 94
		local b: any = chunky(L, mr, x, y, 84, 80, q[4], 1, "Open_" .. q[1], function()
			on.menu(q[1])
		end)
		local art = L:frame(mr, { name = "Art", x = x + 18, y = y + 6, w = 48, h = 48, clear = true, z = 5 })
		Icons[q[3]](art.inst, 1)
		b.label = L:title(mr, { name = "Menu" .. q[1], text = q[2], size = math.min(21, 78 / Ui.unitWidth(q[2])), w = 120, cx = x + 42, cy = y + 60, stroke = 3, drop = 1, z = 7 })
		b.art = art
		self.menu[q[1]] = b
	end
	-- the last button changes sides with the player
	local back = L:frame(mr, { name = "ArtThrow", x = 1178, y = 262 + 3 * 94 + 6, w = 48, h = 48, clear = true, z = 5 })
	Icons.throw(back.inst, 1)
	back:show(false)
	self.artThrow = back
	-- red dot: something in the shop is affordable
	self.dot = L:frame(mr, { name = "Dot", cx = 1240, cy = 268, w = 24, h = 24, r = 12, color = hex("F03C3C"), stroke = 3.5, z = 12 })
	self.dot:show(false)

	------------------------------------------------------------ windows
	local P = Ui.layer(playerGui, "ThrowWindows", 20)
	self.panels = P
	P.gui.Enabled = false
	local mid = P:group(0.5, 0.5, 1)
	self.mid = mid
	self:buildShop(P, mid)
	self:buildCreatures(P, mid)
	self:buildRebirth(P, mid)

	------------------------------------------------------------ messages
	local T = Ui.layer(playerGui, "ThrowToasts", 21)
	local top = T:group(0.5, 0, 1)
	self.toastEdge = T:frame(top, { name = "ToastEdge", cx = 640, cy = 74, w = 300, h = 50, r = 25, color = INK, z = 1 })
	self.toastFace = T:frame(top, { name = "ToastFace", cx = 640, cy = 74, w = 292, h = 42, r = 21, gradient = { hex("363A50"), hex("26283C") }, z = 2 })
	self.toastText = T:text(top, { name = "Toast", text = "", size = 27, w = 900, cx = 640, cy = 74, stroke = 3, z = 3 })
	self.toastLayer = T
	T.gui.Enabled = false
	self:setMode("throw")
	return self
end

---------------------------------------------------------------- windows
function Hud:window(name: string, title: string, w: number, h: number, pal: any): any
	local L, x, y = self.panels, 640 - w / 2, 357 - h / 2
	local root = L:frame(self.mid, { name = "Window_" .. name, x = 0, y = 0, w = 1, h = 1, clear = true })
	L:frame(root, { name = "Edge", x = x - 7, y = y - 7, w = w + 14, h = h + 18, r = 31, color = INK, z = 1 })
	L:frame(root, { name = "Rim", x = x, y = y, w = w, h = h, r = 25, z = 2, gradientRotation = 20, gradient = { hex("FFE27A"), hex("FFD25A"), hex("FF9A32") } })
	L:frame(root, { name = "Face", x = x + 5, y = y + 5, w = w - 10, h = h - 10, r = 21, z = 3, gradientRotation = 72, gradient = { hex(pal[1]), hex(pal[2]) } })
	local body = L:frame(root, { name = "Body", x = x + 16, y = y + 74, w = w - 32, h = h - 92, r = 16, color = hex("26283C"), stroke = 4, z = 4 })
	L:title(root, { name = "Title", text = title, size = 52, w = 500, cx = 640, cy = y + 41, stroke = 5, drop = 2, z = 6 })
	-- the whole window swallows clicks, so nothing behind it reacts
	L:button(root, { name = "Shield", x = x - 7, y = y - 7, w = w + 14, h = h + 18, z = 5, on = function() end })
	chunky(L, root, x + w - 66, y + 12, 54, 52, RED, 8, "Close_" .. name, function()
		self:close()
	end)
	L:title(root, { name = "Close", text = "X", size = 38, w = 60, cx = x + w - 39, cy = y + 36, stroke = 3.5, drop = 1, z = 12 })
	root:show(false)
	self.windows[name] = root
	return { root = root, body = body, x = x + 16, y = y + 74, w = w - 32, h = h - 92 }
end
function Hud:open(name: string)
	if self.openName == name then
		return
	end
	if self.openName then
		self.windows[self.openName]:show(false)
	end
	self.openName = name
	self.windows[name]:show(true)
	self.panels.gui.Enabled = true
	self:refresh()
end
function Hud:close()
	if self.openName then
		self.windows[self.openName]:show(false)
		self.openName = nil
		self.panels.gui.Enabled = false
	end
end

function Hud:buildShop(L: any, _: any)
	local win = self:window("shop", "SHOP", 850, 474, BLUE)
	self.cards = {}
	local w, gap = 190, 13
	local x0 = 640 - (w * 4 + gap * 3) / 2
	for i, q in { { "arm", "STRONG ARM", "arm" }, { "luck", "LUCKY CHARM", "clover" }, { "pens", "MORE PENS", "pen" }, { "carrot", "LUCKY CARROT", "carrot" } } do
		local x, y = x0 + (i - 1) * (w + gap), win.y + 14
		L:frame(win.root, { name = "CardEdge", x = x, y = y, w = w, h = 354, r = 20, color = INK, z = 6 })
		L:frame(win.root, { name = "Card", x = x + 4, y = y + 4, w = w - 8, h = 346, r = 17, z = 7, gradient = { hex("5C6694"), hex("3C4266") } })
		local size = if q[3] == "carrot" then { 113, 84 } elseif q[3] == "arm" then { 86, 95 } elseif q[3] == "clover" then { 124, 124 } else { 100, 100 }
		local art = L:frame(win.root, { name = "Art", cx = x + w / 2, cy = y + 72, w = size[1], h = size[2], clear = true, z = 8 })
		Icons[q[3]](art.inst, 1)
		local card: any = {}
		L:title(win.root, { name = "CardName", text = q[2], size = math.min(29, 168 / Ui.unitWidth(q[2])), w = 220, cx = x + w / 2, cy = y + 150, stroke = 3.6, drop = 1, z = 9 })
		card.level = L:text(win.root, { name = "CardLevel", text = "", size = 24, w = 200, cx = x + w / 2, cy = y + 184, stroke = 3, z = 9, color = hex("FFE27A") })
		card.a = L:text(win.root, { name = "CardNow", text = "", size = 23, w = 200, cx = x + w / 2, cy = y + 220, stroke = 3, z = 9 })
		card.b = L:text(win.root, { name = "CardNext", text = "", size = 23, w = 200, cx = x + w / 2, cy = y + 247, stroke = 3, z = 9, color = hex("A8F06A") })
		card.button = chunky(L, win.root, x + 14, y + 278, w - 28, 62, GREEN, 9, "Buy_" .. q[1], function()
			self.on.act(q[1])
		end)
		card.price = L:title(win.root, { name = "Buy" .. q[1], text = "", size = 31, w = 200, cx = x + w / 2, cy = y + 306, stroke = 3.6, drop = 1, z = 13 })
		self.cards[q[1]] = card
	end
end

local COLS = 6
function Hud:buildCreatures(L: any, _: any)
	local win = self:window("creatures", "CREATURES", 1000, 590, GREEN)
	self.cells = {}
	self.creatureWin = win
	local w, h, gap = 152, 133, 7
	local x0 = 640 - (w * COLS + gap * (COLS - 1)) / 2
	for i, c in Rules.CREATURES do
		local x, y = x0 + ((i - 1) % COLS) * (w + gap), win.y + 9 + math.floor((i - 1) / COLS) * (h + gap)
		local tone = Rules.RARITY[c.rarity]
		L:frame(win.root, { name = "CellEdge", x = x, y = y, w = w, h = h, r = 15, color = INK, z = 6 })
		local cell: any = { creature = c }
		cell.face = L:frame(win.root, { name = "Cell", x = x + 3.5, y = y + 3.5, w = w - 7, h = h - 7, r = 12, z = 7, gradient = { hex(tone[1]):Lerp(hex(tone[2]), 0.35), hex(tone[2]):Lerp(Color3.new(0, 0, 0), 0.3) } })
		cell.view = { x = x + 14, y = y + 4, w = w - 28, h = 84 }
		cell.unknown = L:title(win.root, { name = "Unknown", text = "?", size = 76, w = 100, cx = x + w / 2, cy = y + 48, stroke = 5, drop = 2, z = 9 })
		cell.name = L:text(win.root, { name = "CellName", text = "???", size = 18, w = 200, cx = x + w / 2, cy = y + 95, stroke = 2.6, z = 9 })
		cell.odds = L:text(win.root, { name = "CellOdds", text = "1 in " .. Rules.short(c.odds), size = 21, w = 200, cx = x + w / 2, cy = y + 115, stroke = 2.8, z = 9, color = hex("FFF0A0") })
		cell.count = L:text(win.root, { name = "CellCount", text = "", size = 23, w = 90, cx = x + w - 12, cy = y + 19, align = "right", stroke = 3, z = 10 })
		self.cells[i] = cell
	end
	local y = win.y + 9 + 3 * (h + gap) + 4
	self.luckLine = L:text(win.root, { name = "LuckLine", text = "", size = 27, w = 600, cx = x0 + 4, cy = y + 29, align = "left", stroke = 3.4, z = 9 })
	self.sell = chunky(L, win.root, x0 + COLS * (w + gap) - gap - 300, y, 300, 58, GREY, 8, "SellSpares", function()
		self.on.act("sell")
	end)
	self.sellText = L:title(win.root, { name = "Sell", text = "", size = 27, w = 320, cx = x0 + COLS * (w + gap) - gap - 150, cy = y + 26, stroke = 3.4, drop = 1, z = 12 })
end
-- A creature found for the first time gets its picture.
function Hud:picture(cell: any)
	local v = cell.view
	local item = self.panels:viewport(self.creatureWin.root, { name = "Picture", x = v.x, y = v.y, w = v.w, h = v.h, z = 8 })
	local beast = Beasts.new(cell.creature.id, "normal", item.inst)
	beast:place(CFrame.Angles(0, math.rad(148), 0), 1)
	-- every corner of every part as the camera sees it, then just far enough back for all of them
	local tilt = CFrame.Angles(math.rad(-11), 0, 0)
	local corners = {}
	local lo, hi = Vector2.new(1e9, 1e9), Vector2.new(-1e9, -1e9)
	for _, p in beast.list do
		local half = p.Size / 2
		for i = 0, 7 do
			local at = tilt:PointToObjectSpace(p.CFrame * Vector3.new(if i % 2 == 0 then half.X else -half.X, if i % 4 < 2 then half.Y else -half.Y, if i < 4 then half.Z else -half.Z))
			table.insert(corners, at)
			lo = Vector2.new(math.min(lo.X, at.X), math.min(lo.Y, at.Y))
			hi = Vector2.new(math.max(hi.X, at.X), math.max(hi.Y, at.Y))
		end
	end
	local mid = (lo + hi) / 2
	local slope = math.tan(math.rad(12))
	local reach = 0
	for _, at in corners do
		reach = math.max(reach, at.Z + math.abs(at.Y - mid.Y) / slope, at.Z + math.abs(at.X - mid.X) / (slope * v.w / v.h))
	end
	local cam = Instance.new("Camera")
	cam.FieldOfView = 24
	cam.CFrame = tilt * CFrame.new(mid.X, mid.Y, reach * 1.03)
	cam.Parent = item.inst
	item.inst.CurrentCamera = cam
	cell.picture = item
end

function Hud:buildRebirth(L: any, _: any)
	local win = self:window("rebirth", "REBIRTH", 640, 440, PURPLE)
	local art = L:frame(win.root, { name = "Art", x = win.x + 26, y = win.y + 24, w = 130, h = 130, clear = true, z = 6 })
	Icons.rebirth(art.inst, 1)
	self.rebirth = {}
	for i, q in { { "level", 34, "FFE27A" }, { "income", 30, "A8F06A" }, { "luck", 30, "8CE8FF" } } do
		self.rebirth[q[1]] = L:text(win.root, { name = "Rebirth" .. q[1], text = "", size = q[2], w = 420, cx = win.x + 186, cy = win.y + 44 + (i - 1) * 45, align = "left", stroke = 3.4, z = 7, color = hex(q[3]) })
	end
	L:text(win.root, { name = "RebirthLoses", text = "Starts over: cash, strength, strong arm, lucky charm", size = 23, w = 600, cx = 640, cy = win.y + 184, stroke = 3, z = 7, color = hex("FF9A94") })
	L:text(win.root, { name = "RebirthKeeps", text = "You keep: creatures, pens, carrots", size = 23, w = 600, cx = 640, cy = win.y + 214, stroke = 3, z = 7 })
	self.rebirth.button = chunky(L, win.root, 640 - 160, win.y + 250, 320, 78, GREEN, 8, "DoRebirth", function()
		self.on.act("rebirth")
	end)
	self.rebirth.price = L:title(win.root, { name = "RebirthPrice", text = "", size = 42, w = 340, cx = 640, cy = win.y + 285, stroke = 4.4, drop = 2, z = 13 })
end

---------------------------------------------------------------- contents
function Hud:setState(s: any)
	self.state = s
	self.cash, self.rate = s.cash, s.rate
	self:refresh()
end
local function multiple(n: number): string
	return "x" .. (if n < 100 then string.format("%.4g", math.floor(n * 100 + 0.5) / 100) else Rules.short(n))
end
function Hud:refresh()
	local s = self.state
	if not s then
		return
	end
	self.shown = nil
	self.rateText:setText(if s.rate > 0 then "+" .. Rules.money(s.rate) .. "/s" else "")
	local open = self.openName
	if open == "shop" then
		for what, card in self.cards do
			if what == "carrot" then
				card.level:setText("You have " .. s.carrots)
				card.a:setText("100x luck")
				card.b:setText("for one throw")
			else
				card.level:setText("Level " .. s[what])
				local up = table.clone(s)
				up[what] += 1
				local top = Rules.maxed(s, what)
				if what == "arm" then
					card.a:setText("+" .. Rules.short(Rules.gain(s, 20)) .. " power")
					card.b:setText(if top then "" else "next: +" .. Rules.short(Rules.gain(up, 20)))
				elseif what == "luck" then
					card.a:setText(multiple(Rules.charm(s.luck)) .. " luck")
					card.b:setText(if top then "" else "next: " .. multiple(Rules.charm(up.luck)))
				else
					card.a:setText(Rules.pens(s) .. " pens")
					card.b:setText(if top then "" else "next: " .. Rules.pens(up))
				end
			end
		end
	elseif open == "creatures" then
		for _, cell in self.cells do
			local c = cell.creature
			if s.found[c.id] and not cell.picture then
				self:picture(cell)
				cell.unknown:show(false)
				cell.name:setText(c.name)
				cell.name:setTextSize(math.min(18, 138 / Ui.unitWidth(c.name)))
			end
			local n = 0
			for _, v in Rules.VARIANTS do
				n += s.counts[Rules.key(c.id, v.id)] or 0
			end
			cell.count:setText(if n > 0 then "x" .. Rules.short(n) else "")
		end
		self.luckLine:setText("Your luck: " .. multiple(Rules.luck(s, 20, false)) .. "   with a carrot: " .. multiple(Rules.luck(s, 20, true)))
		local _, n, cash = Rules.spares(s)
		self.sellText:setText(if n > 0 then "SELL " .. Rules.short(n) .. " SPARE" .. (if n == 1 then "" else "S") .. "  " .. Rules.money(cash) else "NO SPARES")
		self.sellText:setSize(math.min(27, 280 / Ui.unitWidth(self.sellText.face.inst.Text)))
		self.sell:paint(if n > 0 then GREEN else GREY)
	elseif open == "rebirth" then
		local r = self.rebirth
		r.level:setText("Rebirths: " .. s.rebirths)
		r.income:setText("Income " .. multiple(Rules.rebirthIncome(s.rebirths)) .. "  >  " .. multiple(Rules.rebirthIncome(s.rebirths + 1)))
		r.luck:setText("Luck " .. multiple(Rules.rebirthLuck(s.rebirths)) .. "  >  " .. multiple(Rules.rebirthLuck(s.rebirths + 1)))
	end
	self:prices()
end
-- Prices and what is affordable; also runs while cash ticks up.
function Hud:prices()
	local s = self.state
	local any = false
	for what, card in self.cards do
		local top = Rules.maxed(s, what)
		local price = if top then 0 else Rules.price(s, what)
		local can = not top and self.cash >= price
		any = any or can
		if self.openName == "shop" and (card.can ~= can or card.cost ~= price) then
			card.can, card.cost = can, price
			card.price:setText(if top then "MAX" else Rules.money(price))
			card.button:paint(if can then GREEN else GREY)
		end
	end
	self.dot:show(any)
	if self.openName == "rebirth" then
		local r = self.rebirth
		local top = s.rebirths >= Rules.REBIRTH_MAX
		local price = Rules.rebirthPrice(s)
		r.price:setText(if top then "MAX" else Rules.money(price))
		r.button:paint(if not top and self.cash >= price then GREEN else GREY)
	end
end

---------------------------------------------------------------- where the player is
-- "throw": aiming; "hub": on the plaza; "off": nothing, as while a throw is playing
function Hud:setMode(mode: string)
	if self.mode == mode then
		return
	end
	self.mode = mode
	self.layer.gui.Enabled = mode ~= "off"
	if mode == "off" then
		self:close()
		return
	end
	local hub = mode == "hub"
	self.side:shift(if hub and self.touch then -130 else 0) -- clear of the jump button
	self.menu.place.label:setText(if hub then "THROW" else "PLAZA")
	self.menu.place.art:show(not hub)
	self.artThrow:show(hub)
end
function Hud:toast(text: string, color: Color3?)
	table.insert(self.toasts, { text = text, color = color or Color3.fromRGB(242, 243, 245) })
end

function Hud:step(dt: number)
	-- cash runs on between messages from the server
	if self.state then
		self.cash += self.rate * dt
		local text = Rules.money(self.cash)
		if text ~= self.shown and self.mode ~= "off" then
			self.shown = text
			self.cashText:setText(text)
			self.rateText:move(125 + Ui.unitWidth(text) * self.strengthSize + 13, 524 - self.strengthSize * 0.35)
			self:prices()
		end
	end
	-- one message at a time, never over a throw
	local t = self.toast1
	if t then
		t.age += dt
		local a = math.min(1, t.age / 0.16, (t.life - t.age) / 0.2)
		if t.age >= t.life then
			self.toast1 = nil
			self.toastLayer.gui.Enabled = false
		else
			local k = 0.7 + 0.3 * a
			local y = if self.openName then 27 else 74 -- clear of an open window's title
			self.toastEdge:move(640, y)
			self.toastFace:move(640, y)
			self.toastText:move(640, y)
			self.toastEdge:resize((t.w + 8) * k, 50 * k)
			self.toastFace:resize(t.w * k, 42 * k)
			self.toastText:setTextSize(27 * k)
		end
	elseif #self.toasts > 0 and self.mode ~= "off" then
		local q = table.remove(self.toasts, 1)
		self.toastText:setText(q.text)
		self.toastText.inst.TextColor3 = q.color
		self.toast1 = { age = 0, life = 1.6 + #q.text * 0.035, w = Ui.unitWidth(q.text) * 27 + 46 }
		self.toastLayer.gui.Enabled = true
	end
	if self.toast1 then
		self.toastLayer.gui.Enabled = self.mode ~= "off"
	end
end

return Hud
