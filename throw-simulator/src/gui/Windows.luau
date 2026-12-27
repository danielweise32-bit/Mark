-- The windows: food shop, workshop, weights, bag, animals, worlds, quests. Each is built the
-- first time it opens and only rewrites what changed. Everything fits without scrolling.
local Players = game:GetService("Players")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("ThrowGame")
local Ui = require(shared:WaitForChild("Ui"))
local Bus = require(shared:WaitForChild("Bus"))
local Data = require(shared:WaitForChild("Data"))
local Rules = require(shared:WaitForChild("Rules"))
local Layout = require(shared:WaitForChild("Layout"))
local Zones = require(shared:WaitForChild("Zones"))
local Sounds = require(shared:WaitForChild("Sounds"))
local Pieces = require(script.Parent:WaitForChild("Pieces"))
local hex = Color3.fromHex
local GREEN, BLUE, GREY, RED, PURPLE, GOLD, PINK = Pieces.GREEN, Pieces.BLUE, Pieces.GREY, Pieces.RED, Pieces.PURPLE, Pieces.GOLD, Pieces.PINK
local CARD = { hex("5C6694"), hex("3C4266") }
local LOCKED = { hex("3A4058"), hex("2A2E44") }

local Windows: any = { all = {} }

---------------------------------------------------------------- frame
local function frame(name: string, title: string, w: number, h: number, pal: any): any
	local L, x, y = Windows.layer, 640 - w / 2, 357 - h / 2
	local root = L:frame(Windows.mid, { name = "Window_" .. name, x = 0, y = 0, w = 1, h = 1, clear = true })
	L:frame(root, { name = "Edge", x = x - 7, y = y - 7, w = w + 14, h = h + 18, r = 31, color = Ui.INK, z = 1 })
	L:frame(root, { name = "Rim", x = x, y = y, w = w, h = h, r = 25, z = 2, gradientRotation = 20, gradient = { hex("FFE27A"), hex("FFD25A"), hex("FF9A32") } })
	L:frame(root, { name = "Face", x = x + 5, y = y + 5, w = w - 10, h = h - 10, r = 21, z = 3, gradientRotation = 72, gradient = { hex(pal[1]), hex(pal[2]) } })
	L:frame(root, { name = "Body", x = x + 16, y = y + 66, w = w - 32, h = h - 82, r = 16, color = hex("26283C"), stroke = 4, z = 4 })
	local head = L:title(root, { name = "Title", text = title, size = 46, w = 700, cx = 640, cy = y + 37, stroke = 5, drop = 2, z = 6 })
	-- the whole window swallows clicks, so nothing behind it reacts
	L:button(root, { name = "Shield", x = x - 7, y = y - 7, w = w + 14, h = h + 18, z = 5, on = function() end })
	Pieces.button(L, root, { x = x + w - 64, y = y + 9, w = 54, h = 52, z = 8, pal = RED, name = "Close_" .. name, text = "X", size = 34, on = function()
		Pieces.click()
		Windows.close()
	end })
	-- your coins, top left
	L:frame(root, { name = "PurseEdge", x = x + 14, y = y + 14, w = 176, h = 42, r = 21, color = Ui.INK, z = 6 })
	L:frame(root, { name = "Purse", x = x + 17, y = y + 17, w = 170, h = 36, r = 18, z = 7, gradient = { hex("363A50"), hex("26283C") } })
	Pieces.icon(L, root, "coin", x + 36, y + 35, 34, 8)
	local purse = L:text(root, { name = "PurseText", text = "0", size = 27, w = 130, cx = x + 60, cy = y + 35, align = "left", stroke = 3, z = 9, gradient = { hex("FFF08A"), hex("FFC93A") } })
	return { root = root, L = L, x = x + 16, y = y + 66, w = w - 32, h = h - 82, purse = purse, title = head, cards = {} }
end
local function card(win: any, x: number, y: number, w: number, h: number): any
	local root = win.L:frame(win.root, { name = "Card", x = x, y = y, w = w, h = h, clear = true, z = 7 })
	win.L:frame(root, { name = "CardEdge", x = 0, y = 0, w = w, h = h, r = 17, color = Ui.INK, z = 1 })
	local face = win.L:frame(root, { name = "CardFace", x = 3.5, y = 3.5, w = w - 7, h = h - 7, r = 13.5, z = 2, gradient = CARD })
	return { root = root, face = face, w = w, h = h }
end
local function tint(c: any, colors: any)
	if c.colors ~= colors then
		c.colors = colors
		c.face.gradient.Color = ColorSequence.new(colors[1], colors[2])
	end
end
local function line(win: any, c: any, text: string, size: number, x: number, y: number, o: any?): any
	o = o or {}
	return win.L:text(c.root, { name = o.name or "Line", text = text, size = size, w = o.w or c.w + 40, cx = x, cy = y, align = o.align, stroke = o.stroke or 2.8, z = 6, color = o.color })
end
local function put(item: any, text: string, size: number, width: number)
	if item.was ~= text then
		item.was = text
		item:setText(text)
		item:setTextSize(Pieces.fit(text, size, width))
	end
end
-- Asks the server for something and says why it did not work.
local busy = false
local function buy(what: string, ...: any)
	if busy then
		return
	end
	busy = true
	local got = Bus.ask(what, ...)
	busy = false
	if got == true then
		Sounds.play("buy")
	else
		Sounds.play("no")
		if type(got) == "string" then
			Bus.say(got, "plain")
		end
	end
	return got
end
local function price(b: any, n: number?, can: boolean, word: string?)
	b:label(if n then (word or "") .. Rules.short(n) else "MAX")
	b:paint(if n and can then GREEN else GREY)
end

local PERK = { steer = "STEERING", bounce = "BOUNCE", glide = "GLIDE", boost = "RING SPEED", luck = "LUCK" }
local function perk(f: any): string
	return if f.amount > 0 then Pieces.percent(f.amount) .. " " .. PERK[f.perk] else "NEVER RUNS OUT"
end

---------------------------------------------------------------- food shop
local W: any = Windows.all
W.foods = { title = "FOOD SHOP", w = 1160, h = 642, pal = BLUE, spot = "foodshop" }
function W.foods.build(win: any)
	local w, h, gap = 218, 178, 8
	for i, f in Data.FOODS do
		-- the last row has three wider places
		local row = (i - 1) // 5
		local n = if row == 2 then 3 else 5
		local cw = if row == 2 then (w * 5 + gap * 2) / 3 else w
		local x = win.x + 10 + ((i - 1) % 5) * (cw + gap)
		local c = card(win, x, win.y + 6 + row * (h + gap), cw, h)
		local L = win.L
		c.picture = Pieces.food(L, c.root, f.id, { x = 8, y = 26, w = 84, h = 82, z = 5 })
		put(line(win, c, f.name, 21, cw / 2, 18, { color = hex("FFF0A0") }), f.name, 21, cw - 18)
		c.power = line(win, c, "", 21, 98, 48, { align = "left", color = hex("FF9A6C") })
		c.perk = line(win, c, perk(f), 15, 98, 72, { align = "left", color = hex("9CE8FF") })
		put(c.perk, perk(f), 15, cw - 106)
		c.have = line(win, c, "", 17, 98, 95, { align = "left" })
		local half = (cw - 22) / 2
		if i > 1 then
			c.pack = Pieces.button(L, c.root, { x = 8, y = 114, w = half, h = 55, z = 7, pal = GREEN, name = "Pack_" .. f.id, text = "0", size = 23, ty = 35, on = function()
				buy("Shop", "pack", f.id)
			end })
			L:text(c.pack.top, { name = "PackWord", text = "BUY " .. Data.PACK, size = 14, w = half, cx = half / 2 - 4, cy = 11, stroke = 2.4, z = 8 })
		end
		c.level = Pieces.button(L, c.root, { x = if i > 1 then 14 + half else 8, y = 114, w = if i > 1 then half else cw - 16, h = 55, z = 7, pal = BLUE, name = "Level_" .. f.id, text = "0", size = 23, ty = 35, on = function()
			buy("Shop", "level", f.id)
		end })
		c.word = L:text(c.level.top, { name = "LevelWord", text = "LEVEL UP", size = 14, w = half * 2, cx = (if i > 1 then half else cw - 16) / 2 - 4, cy = 11, stroke = 2.4, z = 8 })
		-- not grown yet: the world it comes from is still closed
		c.lock = L:frame(c.root, { name = "Lock", x = 0, y = 0, w = cw, h = h, clear = true, z = 9 })
		Pieces.icon(L, c.lock, "lock", cw / 2, 118, 36, 1)
		local text = if f.world > 0 then "OPEN " .. Data.WORLDS[f.world].name else ""
		c.need = L:text(c.lock, { name = "Need", text = text, size = Pieces.fit(text, 19, cw - 20), w = cw + 20, cx = cw / 2, cy = 154, stroke = 2.8, z = 2, color = hex("C8D0E4") })
		win.cards[i] = c
	end
end
function W.foods.refresh(win: any, s: any)
	local room = Rules.bag(s) - Rules.carried(s)
	for i, c in win.cards do
		local f = Data.FOODS[i]
		local open = f.world <= s.worlds
		tint(c, if open then CARD else LOCKED)
		c.lock:show(not open)
		c.level:show(open)
		c.have:show(open)
		local level = s.levels[f.id] or 0
		c.power:setText(Pieces.multiple(Rules.foodPower(s, f.id)) .. " POWER")
		c.have:setText(if i == 1 then "LEVEL " .. level else "LV " .. level .. "   YOU HAVE " .. (s.foods[f.id] or 0))
		put(c.have, c.have.inst.Text, 17, c.w - 106)
		if c.pack then
			c.pack:show(open)
			local n = math.max(1, math.min(Data.PACK, room))
			c.pack:label(if room < 1 then "BAG FULL" else Rules.short(f.price * n))
			c.pack:paint(if room > 0 and s.coins >= f.price * n then GREEN else GREY)
		end
		local p = Rules.foodPrice(s, f.id)
		c.level:label(if p then Rules.short(p) else "MAX")
		c.level:paint(if p and s.coins >= p then BLUE else GREY)
	end
end

---------------------------------------------------------------- workshop
W.workshop = { title = "WORKSHOP", w = 1080, h = 640, pal = GOLD, spot = "workshop" }
function W.workshop.build(win: any)
	local w, h, gap = 338, 176, 9
	for i, u in Data.UPGRADES do
		local c = card(win, win.x + 8 + ((i - 1) % 3) * (w + gap), win.y + 6 + ((i - 1) // 3) * (h + gap), w, h)
		Pieces.icon(win.L, c.root, u.icon, 58, 62, 76, 5)
		put(line(win, c, u.name, 25, 112, 25, { align = "left", color = hex("FFF0A0") }), u.name, 25, w - 122)
		c.now = line(win, c, "", 20, 112, 54, { align = "left" })
		c.next = line(win, c, "", 20, 112, 80, { align = "left", color = hex("A8F06A") })
		c.level = line(win, c, "", 18, 58, 118, { w = 110 })
		c.buy = Pieces.button(win.L, c.root, { x = 112, y = 104, w = w - 124, h = 60, z = 7, pal = GREEN, name = "Upgrade_" .. u.id, text = "0", size = 30, on = function()
			buy("Shop", "upgrade", u.id)
		end })
		win.cards[i] = c
	end
end
local function amount(u: any, n: number): string
	if u.id == "bag" then
		return (Data.BAG + u.step * n) .. " " .. u.says
	elseif u.id == "team" then
		return (Data.TEAM + n) .. " " .. u.says
	end
	return Pieces.percent(u.step * n) .. " " .. u.says
end
function W.workshop.refresh(win: any, s: any)
	for i, c in win.cards do
		local u = Data.UPGRADES[i]
		local n = s.ups[u.id]
		local p = Rules.upgradePrice(s, u.id)
		put(c.now, amount(u, n), 20, 214)
		put(c.next, if p then "NEXT: " .. amount(u, n + 1) else "FINISHED", 20, 214)
		put(c.level, n .. " / " .. u.top, 20, 100)
		price(c.buy, p, p ~= nil and s.coins >= p)
	end
end

---------------------------------------------------------------- weights
W.gym = { title = "WEIGHTS", w = 1010, h = 544, pal = RED, spot = "trainer" }
function W.gym.build(win: any)
	local w, h, gap = 236, 196, 8
	for i, q in Data.WEIGHTS do
		local c = card(win, win.x + 5 + ((i - 1) % 4) * (w + gap), win.y + 6 + ((i - 1) // 4) * (h + gap), w, h)
		put(line(win, c, q.name, 22, w / 2, 20, { color = hex("FFF0A0") }), q.name, 22, w - 20)
		Pieces.weight(win.L, c.root, i, { x = 20, y = 32, w = w - 40, h = 78, z = 5 })
		c.gain = line(win, c, "", 20, w / 2, 120, { color = hex("8CF0F4") })
		c.buy = Pieces.button(win.L, c.root, { x = 14, y = 136, w = w - 28, h = 51, z = 7, pal = GREEN, name = "Weight_" .. i, text = "0", size = 25, on = function()
			local s = Bus.s
			if i == s.weight + 1 then
				buy("Shop", "weight")
			elseif i > s.weight then
				Sounds.play("no")
				Bus.say("Buy the " .. Data.WEIGHTS[s.weight + 1].name .. " first", "plain")
			else
				Pieces.click()
				Bus.equip("weight")
			end
		end })
		win.cards[i] = c
	end
	win.note = win.L:text(win.root, { name = "Note", text = "", size = 21, w = 980, cx = 640, cy = win.y + win.h - 32, stroke = 3, z = 7 })
end
function W.gym.refresh(win: any, s: any)
	local k = Rules.bonus(s).gain
	for i, c in win.cards do
		local q = Data.WEIGHTS[i]
		put(c.gain, "+" .. Rules.short(q.gain * k) .. " EACH LIFT", 20, 210)
		tint(c, if i <= s.weight + 1 then CARD else LOCKED)
		if i < s.weight then
			c.buy:label("OWNED")
			c.buy:paint(GREY)
		elseif i == s.weight then
			c.buy:label(if Bus.hold == "weight" then "IN HAND" else "LIFT IT")
			c.buy:paint(BLUE)
		else
			c.buy:label(Rules.short(q.price))
			c.buy:paint(if i == s.weight + 1 and s.coins >= q.price then GREEN else GREY)
		end
	end
	local best, next = Data.STATIONS[1], nil
	for _, st in Data.STATIONS do
		if s.strength >= st.need then
			best = st
		else
			next = next or st
		end
	end
	put(win.note, "BEST PLACE TO LIFT: " .. best.name .. " x" .. best.times .. (if next then "     NEXT: " .. next.name .. " x" .. next.times .. " AT " .. Rules.short(next.need) .. " STRENGTH" else ""), 21, 940)
end

---------------------------------------------------------------- bag
W.bag = { title = "BAG", w = 1000, h = 600, pal = BLUE }
function W.bag.build(win: any)
	local w, h, gap = 186, 160, 8
	for i, f in Data.FOODS do
		local c = card(win, win.x + 3 + ((i - 1) % 5) * (w + gap), win.y + 6 + ((i - 1) // 5) * (h + gap), w, h)
		put(line(win, c, f.name, 18, w / 2, 17, { color = hex("FFF0A0") }), f.name, 18, w - 16)
		Pieces.food(win.L, c.root, f.id, { x = 8, y = 28, w = 76, h = 72, z = 5 })
		c.count = line(win, c, "", 26, 92, 45, { align = "left" })
		c.power = line(win, c, "", 15, 92, 71, { align = "left", color = hex("FF9A6C") })
		put(line(win, c, perk(f), 13, 92, 90, { align = "left", color = hex("9CE8FF") }), if f.amount > 0 then perk(f) else "", 13, w - 98)
		c.hold = Pieces.button(win.L, c.root, { x = 8, y = 106, w = if i > 1 then 98 else w - 16, h = 46, z = 7, pal = GREEN, name = "Hold_" .. f.id, text = "HOLD", size = 20, on = function()
			Pieces.click()
			Bus.equip(f.id)
			Windows.refresh()
		end })
		if i > 1 then
			c.sell = Pieces.button(win.L, c.root, { x = 110, y = 106, w = w - 118, h = 46, z = 7, pal = GOLD, name = "Sell_" .. f.id, text = "SELL", size = 17, room = 54, on = function()
				buy("Shop", "sell", f.id)
			end })
		end
		win.cards[i] = c
	end
	-- the rest of the last row says how full the bag is
	local x = win.x + 3 + 3 * (w + gap)
	local c = card(win, x, win.y + 6 + 2 * (h + gap), w * 2 + gap, h)
	Pieces.icon(win.L, c.root, "bag", 60, 60, 84, 5)
	line(win, c, "FOOD IN THE BAG", 20, 116, 30, { align = "left", color = hex("FFF0A0") })
	c.have = line(win, c, "", 34, 116, 66, { align = "left" })
	c.bar = Pieces.bar(win.L, c.root, { x = 16, y = 112, w = w * 2 + gap - 32, h = 32, z = 5, colors = { hex("8CE0FF"), hex("3C94F0") } })
	win.full = c
end
function W.bag.refresh(win: any, s: any)
	for i, c in win.cards do
		local f = Data.FOODS[i]
		local n = if i == 1 then 1 else s.foods[f.id] or 0
		tint(c, if n > 0 then CARD else LOCKED)
		put(c.count, if i == 1 then "ANY" else "x" .. n, 26, 86)
		put(c.power, Pieces.multiple(Rules.foodPower(s, f.id)) .. " POWER", 15, 88)
		c.hold:show(n > 0)
		local held = Bus.hold == "food" and Bus.food == f.id
		c.hold:label(if held then "HELD" else "HOLD")
		c.hold:paint(if held then BLUE else GREEN)
		if c.sell then
			c.sell:show(n > 0)
			c.sell:label("+" .. Rules.short(f.sell * n))
		end
	end
	local have, most = Rules.carried(s), Rules.bag(s)
	put(win.full.have, have .. " / " .. most, 34, 200)
	win.full.bar:set(have / most)
end

---------------------------------------------------------------- animals
W.animals = { title = "ANIMALS", w = 1200, h = 656, pal = GREEN }
function W.animals.build(win: any)
	local w, h, gap = 138, 109, 5
	win.chosen = win.chosen or Data.ANIMALS[1].id
	for i, a in Data.ANIMALS do
		local tone = Data.RARITY[a.rarity]
		local c = card(win, win.x + 6 + ((i - 1) % 5) * (w + gap), win.y + 5 + ((i - 1) // 5) * (h + gap), w, h)
		c.lit = { hex(tone[1]):Lerp(hex(tone[2]), 0.35), hex(tone[2]):Lerp(Color3.new(), 0.3) }
		c.off = { hex(tone[2]):Lerp(hex("3A4060"), 0.45), hex(tone[2]):Lerp(hex("2A2E44"), 0.72) }
		c.view = { x = 16, y = 5, w = w - 32, h = 74, z = 4 }
		c.name = line(win, c, "???", 14, w / 2, h - 18, { stroke = 2.4 })
		c.level = line(win, c, "", 17, w - 9, 17, { align = "right", w = 60 })
		c.ring = win.L:frame(c.root, { name = "Chosen", x = 2, y = 2, w = w - 4, h = h - 4, r = 15, clear = true, stroke = 4.5, strokeColor = hex("FFE45C"), z = 8 })
		c.team = Pieces.icon(win.L, c.root, "paw", 19, 19, 27, 7)
		c.pen = Pieces.icon(win.L, c.root, "tick", 19, 47, 22, 7)
		win.L:button(c.root, { name = "Animal_" .. a.id, x = 0, y = 0, w = w, h = h, on = function()
			Pieces.click()
			win.chosen = a.id
			Windows.refresh()
		end })
		win.cards[i] = c
	end
	-- the chosen one in large
	local x = win.x + 6 + 5 * (w + gap) + 4
	local d = card(win, x, win.y + 5, win.w - (x - win.x) - 8, win.h - 12)
	win.detail = d
	local m = d.w / 2
	d.view = { x = 60, y = 78, w = d.w - 120, h = 184, z = 4 }
	d.pictures = {}
	d.name = line(win, d, "", 34, m, 30, { stroke = 4 })
	d.rarity = line(win, d, "", 22, m, 62, { stroke = 3 })
	d.bonus = line(win, d, "", 25, m, 284, { color = hex("A8F06A"), stroke = 3.2 })
	d.a = line(win, d, "", 20, m, 316, { stroke = 3 })
	d.b = line(win, d, "", 20, m, 343, { stroke = 3 })
	d.c = line(win, d, "", 20, m, 370, { stroke = 3, color = hex("9CE8FF") })
	local half = (d.w - 40) / 2
	d.follow = Pieces.button(win.L, d.root, { x = 14, y = 402, w = half, h = 68, z = 7, pal = GREEN, name = "Follow", text = "FOLLOW ME", size = 25, on = function()
		buy("Animals", "team", win.chosen)
	end })
	d.show = Pieces.button(win.L, d.root, { x = 26 + half, y = 402, w = half, h = 68, z = 7, pal = BLUE, name = "ShowPen", text = "PUT IN PEN", size = 25, on = function()
		buy("Animals", "show", win.chosen)
	end })
	d.up = Pieces.button(win.L, d.root, { x = 14, y = 478, w = d.w - 28, h = 74, z = 7, pal = PURPLE, name = "LevelUp", text = "LEVEL UP", size = 25, on = function()
		buy("Animals", "level", win.chosen)
	end })
	d.go = Pieces.button(win.L, d.root, { x = 60, y = 440, w = d.w - 120, h = 76, z = 7, pal = GOLD, name = "GoThere", text = "GO THERE", size = 30, on = function()
		Windows.travel(Data.animal[win.chosen].world)
	end })
end
local TRIAL_TEXT = {
	collect = "Find %d %s in %d seconds",
	lift = "Lift %d times in %d seconds",
	climb = "Reach the top in %d seconds",
}
function W.animals.refresh(win: any, s: any)
	local owned = 0
	for i, c in win.cards do
		local a = Data.ANIMALS[i]
		local level = s.animals[a.id]
		if level then
			owned += 1
		end
		-- found animals in colour, the others as shadows
		local key = if level then Rules.coat(level) else "dark"
		if c.key ~= key then
			c.key = key
			win.queue = win.queue or {}
			win.queue[i] = key
		end
		tint(c, if level then c.lit else c.off)
		put(c.name, if level then a.name else "???", 14, 126)
		put(c.level, if level then "Lv " .. level else "", 17, 50)
		c.team:show(level ~= nil and table.find(s.team, a.id) ~= nil)
		c.pen:show(level ~= nil and table.find(s.show, a.id) ~= nil)
		c.ring:show(a.id == win.chosen)
	end
	win.title:setText("ANIMALS  " .. owned .. "/" .. #Data.ANIMALS)

	local d = win.detail
	local a = Data.animal[win.chosen]
	local level = s.animals[a.id]
	local tone = Data.RARITY[a.rarity]
	local world = Data.WORLDS[a.world]
	tint(d, if level then CARD else LOCKED)
	local key = a.id .. (if level then Rules.coat(level) else "dark")
	if d.key ~= key then
		d.key = key
		if d.picture then
			d.picture:show(false)
		end
		if not d.pictures[key] then
			local o = table.clone(d.view)
			if not level then
				o.dark = hex("14121C")
			end
			d.pictures[key] = Pieces.animal(win.L, d.root, a.id, if level then Rules.coat(level) else "normal", o)
		end
		d.picture = d.pictures[key]
		d.picture:show(true)
	end
	put(d.name, if level then a.name else "???", 34, d.w - 30)
	d.rarity:setText(a.rarity .. (if level then "   LEVEL " .. level else ""))
	d.rarity.inst.TextColor3 = hex(tone[1]):Lerp(hex(tone[2]), 0.4)
	put(d.bonus, Pieces.percent(Rules.bonusOf(a.id, level or 1)) .. " " .. Data.BONUS[a.bonus][1], 25, d.w - 30)
	d.follow:show(level ~= nil)
	d.show:show(level ~= nil)
	d.up:show(level ~= nil)
	d.go:show(level == nil and a.world <= s.worlds)
	if level then
		local inTeam, inPen = table.find(s.team, a.id) ~= nil, table.find(s.show, a.id) ~= nil
		put(d.a, "While it follows you: " .. Pieces.percent(Rules.bonusOf(a.id, level)), 20, d.w - 30)
		put(d.b, "In your pen: +" .. Rules.short(Rules.income(a.id, level)) .. " coins each second", 20, d.w - 30)
		put(d.c, #s.team .. "/" .. (Data.TEAM + s.ups.team) .. " following    " .. #s.show .. "/" .. Data.PENS .. " in pens", 20, d.w - 30)
		d.follow:label(if inTeam then "STAY HOME" else "FOLLOW ME")
		d.follow:paint(if inTeam then GREY else GREEN)
		d.show:label(if inPen then "TAKE OUT" else "PUT IN PEN")
		d.show:paint(if inPen then GREY else BLUE)
		local p, n, food = Rules.animalPrice(s, a.id)
		local have = s.foods[food] or 0
		d.up:label(if p then "LEVEL UP  " .. Rules.short(p) .. " + " .. n .. " " .. Data.food[food].name else "HIGHEST LEVEL")
		d.up:paint(if p and s.coins >= p and have >= n then PURPLE else GREY)
	elseif a.trial then
		local t = Data.TRIALS[a.world]
		put(d.a, "Win " .. t.title .. " in the " .. world.name, 20, d.w - 30)
		local how
		if t.kind == "target" then
			how = "Land a " .. Rules.grade(t.grade) .. " throw on the target"
		elseif t.kind == "collect" then
			how = string.format(TRIAL_TEXT.collect, t.count, t.what, t.time)
		elseif t.kind == "lift" then
			how = string.format(TRIAL_TEXT.lift, t.count, t.time)
		else
			how = string.format(TRIAL_TEXT.climb, t.time)
		end
		put(d.b, how, 20, d.w - 30)
		put(d.c, if t.strength then "You need " .. Rules.short(t.strength) .. " strength" elseif t.animals then "Own " .. t.animals .. " animals first" else "", 20, d.w - 30)
	elseif a.gift then
		put(d.a, "A present for your first steps:", 20, d.w - 30)
		put(d.b, "pick 5 apples in the Forest", 20, d.w - 30)
		put(d.c, "", 20, 100)
	else
		put(d.a, "Comes to food that lands in the " .. world.name, 20, d.w - 30)
		put(d.b, "1 in " .. a.odds .. ", more often with luck", 20, d.w - 30)
		local far = math.clamp(s.best, world.reach, world.reach + Data.LENGTH)
		put(d.c, "Your chance: " .. string.format("%.3g", 100 * Rules.chance(a.world, far, Rules.bonus(s).luck)) .. "% each throw", 20, d.w - 30)
	end
end
-- Pictures are drawn one by one, so the window opens at once.
function W.animals.step(win: any)
	for i, c in win.cards do
		local key = win.queue and win.queue[i]
		if key then
			win.queue[i] = nil
			if c.picture then
				c.picture:show(false)
			end
			local o = table.clone(c.view)
			if key == "dark" then
				o.dark = hex("14121C")
			end
			c.picture = Pieces.animal(win.L, c.root, Data.ANIMALS[i].id, if key == "dark" then "normal" else key, o)
			return
		end
	end
end

---------------------------------------------------------------- worlds
W.worlds = { title = "WORLDS", w = 1120, h = 642, pal = PURPLE }
function W.worlds.build(win: any)
	local w, h, gap = 264, 152, 8
	for i, q in Data.WORLDS do
		local zone = Zones[i]
		local c = card(win, win.x + 8 + ((i - 1) % 4) * (w + gap), win.y + 6 + ((i - 1) // 4) * (h + gap), w, h)
		c.lit = { zone.pal.floor[2]:Lerp(Color3.new(1, 1, 1), 0.12), zone.pal.floor[1]:Lerp(zone.pal.wall[1], 0.55) }
		c.off = { c.lit[1]:Lerp(hex("2A2E44"), 0.75), hex("2A2E44") }
		-- a strip of the valley's floor and wall
		for k = 0, 7 do
			win.L:frame(c.root, { name = "Floor", x = 8 + k * (w - 16) / 8, y = 62, w = (w - 16) / 8 + 0.5, h = 13, z = 3, color = zone.pal.floor[k % 2 + 1] })
			win.L:frame(c.root, { name = "Lip", x = 8 + k * (w - 16) / 8, y = 52 + (k * 5 % 3) * 2, w = (w - 16) / 8 + 0.5, h = 10, z = 3, color = zone.pal.lip[(k + 1) % 2 + 1] })
		end
		put(line(win, c, q.name, 25, w / 2, 28, { stroke = 3.4 }), q.name, 25, w - 70)
		local sign = win.L:text(c.root, { name = "Symbol", text = zone.symbol, size = 40, w = 70, cx = w - 30, cy = 62, z = 7 })
		sign.inst.TextColor3 = Color3.new(1, 1, 1)
		c.go = Pieces.button(win.L, c.root, { x = 12, y = 86, w = w - 24, h = 56, z = 7, pal = GREEN, name = "World_" .. i, text = "GO", size = 27, on = function()
			local s = Bus.s
			if i <= s.worlds then
				Windows.travel(i)
			elseif buy("Use", "gate" .. i) == true then
				Sounds.play("win")
				Bus.say(q.name .. " is open!", "good")
			end
		end })
		win.cards[i] = c
	end
	win.home = Pieces.button(win.L, win.root, { x = 500, y = win.y + win.h - 70, w = 280, h = 62, z = 8, pal = GOLD, name = "World_0", text = "LOBBY", size = 32, on = function()
		Windows.travel(0)
	end })
	win.note = win.L:text(win.root, { name = "BestLine", text = "", size = 21, w = 320, cx = win.x + 14, cy = win.y + win.h - 38, align = "left", stroke = 3, z = 8 })
end
function W.worlds.refresh(win: any, s: any)
	for i, c in win.cards do
		local w = Data.WORLDS[i]
		tint(c, if i <= s.worlds then c.lit else c.off)
		if i <= s.worlds then
			c.go:label("GO")
			c.go:paint(GREEN)
		elseif s.best < w.reach then
			c.go:label("THROW " .. Rules.metres(w.reach))
			c.go:paint(GREY)
		else
			c.go:label("OPEN  " .. Rules.short(w.price))
			c.go:paint(if i == s.worlds + 1 and s.coins >= w.price then GOLD else GREY)
		end
	end
	win.note:setText("LONGEST THROW: " .. Rules.metres(s.best))
end
function Windows.travel(world: number)
	if Bus.trial then
		Bus.say("Finish your challenge first", "bad")
		return
	end
	Pieces.click()
	Windows.close()
	if Bus.ask("Travel", world) ~= true then
		Bus.say("You can't travel right now", "bad")
	end
end

---------------------------------------------------------------- quests and awards
W.quests = { title = "QUESTS", w = 1000, h = 596, pal = GOLD }
function W.quests.build(win: any)
	local L = win.L
	win.pages = { quests = L:frame(win.root, { name = "Quests", x = 0, y = 0, w = 1, h = 1, clear = true, z = 7 }), awards = L:frame(win.root, { name = "Awards", x = 0, y = 0, w = 1, h = 1, clear = true, z = 7 }) }
	win.page = "quests"
	win.tabs = {}
	for i, q in { { "quests", "QUESTS", "scroll" }, { "awards", "AWARDS", "cup" } } do
		win.tabs[q[1]] = Pieces.button(L, win.root, { x = 640 + (i - 2) * 236 + 6, y = win.y + 8, w = 224, h = 56, z = 8, pal = BLUE, name = "Tab_" .. q[1], text = q[2], size = 26, tx = 128, room = 150, icon = { name = q[3], size = 38, x = 38, y = 26 }, on = function()
			Pieces.click()
			win.page = q[1]
			Windows.refresh()
		end })
	end
	local function row(page: any, x: number, y: number, w: number, h: number, kind: string, name: string): any
		local c = card({ L = L, root = page }, x, y, w, h)
		c.text = L:text(c.root, { name = "Text", text = "", size = 21, w = w, cx = 18, cy = h * 0.27, align = "left", stroke = 3, z = 6 })
		c.bar = Pieces.bar(L, c.root, { x = 14, y = h * 0.52, w = w - 188, h = 32, z = 5 })
		c.count = L:text(c.root, { name = "Count", text = "", size = 18, w = w - 188, cx = 14 + (w - 188) / 2, cy = h * 0.52 + 16, stroke = 2.8, z = 9 })
		c.claim = Pieces.button(L, c.root, { x = w - 164, y = h * 0.5 - 30, w = 152, h = 60, z = 7, pal = GREEN, name = name, text = "CLAIM", size = 25, on = function()
			if c.id and c.done then
				Bus.fire("claim", kind, c.id)
			else
				Sounds.play("no")
			end
		end })
		return c
	end
	win.rows, win.feats = {}, {}
	for i = 1, 3 do
		win.rows[i] = row(win.pages.quests, win.x + 12, win.y + 76 + (i - 1) * 124, win.w - 24, 116, "quest", "ClaimQuest" .. i)
	end
	win.hint = L:text(win.pages.quests, { name = "Hint", text = "", size = 20, w = 900, cx = 640, cy = win.y + win.h - 26, stroke = 3, z = 6, color = hex("FFE45C") })
	for i, f in Data.FEATS do
		win.feats[i] = row(win.pages.awards, win.x + 8 + ((i - 1) % 2) * (win.w / 2 - 4), win.y + 74 + ((i - 1) // 2) * 110, win.w / 2 - 12, 104, "feat", "ClaimFeat_" .. f.id)
	end
end
local function fill(c: any, text: string, have: number, goal: number, coins: number, width: number)
	put(c.text, text, 21, width)
	c.bar:set(have / goal)
	c.count:setText(Rules.short(math.min(have, goal)) .. " / " .. Rules.short(goal))
	c.done = have >= goal
	c.claim:label((if c.done then "CLAIM " else "+") .. Rules.short(coins))
	c.claim:paint(if c.done then GREEN else GREY)
end
function W.quests.refresh(win: any, s: any)
	for name, page in win.pages do
		page:show(name == win.page)
		win.tabs[name]:paint(if name == win.page then BLUE else GREY)
	end
	local first = Data.STEPS[s.step]
	for i, c in win.rows do
		local r = s.quests[i]
		local q = Data.STEPS[s.step + i - 1]
		c.id = nil
		if first then
			-- the step you are at, and the ones after it
			c.root:show(q ~= nil)
			if q then
				fill(c, "STEP " .. (s.step + i - 1) .. ":  " .. q.text, if i == 1 then Rules.stepProgress(s) else 0, q.n, q.coins, win.w - 200)
				c.done = false
				tint(c, if i == 1 then CARD else LOCKED)
			end
		else
			c.root:show(r ~= nil)
			tint(c, CARD)
			if r then
				c.id = r.id
				fill(c, string.format(Data.quest[r.id].text, Rules.short(r.goal)), Rules.questProgress(s, r), r.goal, r.coins, win.w - 200)
			end
		end
	end
	win.hint:setText(if first then "Steps pay by themselves. Quests start after the last one." else "Every third quest also gives a rainbow carrot - " .. s.done .. " done")
	for i, c in win.feats do
		local f = Data.FEATS[i]
		local tier = s.feats[f.id] + 1
		local goal = f.tiers[tier]
		c.id = f.id
		if goal then
			fill(c, f.name .. " " .. tier .. ":  " .. string.format(f.text, Rules.short(goal)), Rules.statOf(s, f.stat), goal, Rules.featCoins(s, tier), 290)
		else
			local top = f.tiers[#f.tiers]
			fill(c, f.name .. ":  " .. string.format(f.text, Rules.short(top)), top, top, 0, 290)
			c.done = false
			c.claim:label("DONE")
			c.claim:paint(GOLD)
		end
	end
end

---------------------------------------------------------------- opening and closing
function Windows.start(playerGui: any, touch: boolean)
	local L = Ui.layer(playerGui, "ThrowWindows", 30)
	Windows.layer = L
	Windows.mid = L:group(0.5, 0.5, 1)
	Windows.touch = touch
	L.gui.Enabled = false
	Bus.on("window", function(name: string)
		if Bus.window == name then
			Windows.close()
		else
			Windows.open(name)
		end
	end)
	Bus.on("state", Windows.refresh)
	Bus.on("hold", Windows.refresh)
	L.onLayout = Windows.zoom
end
-- On a small screen a window takes all the room there is.
function Windows.zoom()
	local win = Bus.window and Windows.all[Bus.window]
	if win then
		local L = Windows.layer
		local k = math.min((L.vh - 8) / (win.h + 26), (L.vw - 8) / (win.w + 22)) / L.scale
		Windows.mid:setZoom(if L.vh < 560 then math.clamp(k, 0.8, 1.6) else 1, 640, 359)
	end
end
function Windows.open(name: string)
	local win = Windows.all[name]
	if not win or not Bus.s or Bus.mode ~= "walk" then
		return
	end
	Windows.close()
	if not win.root then
		win.inner = frame(name, win.title, win.w, win.h, win.pal)
		win.root = win.inner.root
		win.build(win.inner)
	end
	Bus.window = name
	win.root:show(true)
	Windows.layer.gui.Enabled = true
	Windows.zoom()
	Windows.refresh()
end
function Windows.close()
	if Bus.window then
		Windows.all[Bus.window].root:show(false)
		Bus.window = nil
		Windows.layer.gui.Enabled = false
	end
end
function Windows.refresh()
	local win = Bus.window and Windows.all[Bus.window]
	if win and Bus.s then
		win.refresh(win.inner, Bus.s)
	end
end
function Windows.step()
	local win = Bus.window and Windows.all[Bus.window]
	if not win then
		return
	end
	local coins = Rules.short(Bus.s.coins)
	if win.coins ~= coins then
		win.coins = coins
		win.inner.purse:setText(coins)
	end
	if win.step then
		win.step(win.inner)
	end
	-- a shop closes when you walk away from it, any window when the food flies
	local c = Players.LocalPlayer.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	if Bus.mode ~= "walk" or not root or win.spot and (Layout.spot[win.spot].at - root.Position).Magnitude > 26 then
		Windows.close()
	end
end

return Windows
