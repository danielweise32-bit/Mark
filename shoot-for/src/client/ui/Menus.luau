--!strict
-- One window at a time: Shop (snipers, biomes), Bag (captures and sanctuary), Index, Daily,
-- Settings. Pages rebuild from State, so they always show what the server says.
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared.Net)
local World = require(Shared.World)
local Weapons = require(Shared.Weapons)
local Creatures = require(Shared.Creatures)
local Challenges = require(Shared.Challenges)
local Config = require(Shared.Config)
local Skill = require(Shared.Skill)
local Client = script.Parent.Parent
local State = require(Client.State)
local Audio = require(Client.Audio)
local Aim = require(Client.Aim)
local Kit = require(script.Parent.Kit)
local Icons = require(script.Parent.Icons)
local make = Kit.make

local Menus = {}
local root: Frame
local window: Frame? = nil
local page = ""
local tab = "Snipers"
local bagPage = 1
local selected: string? = nil -- uid in the bag
local W, H = 880, 540
local L = Enum.TextXAlignment.Left
local WHITE = Color3.new(1, 1, 1)
local SOFT = Color3.fromRGB(198, 214, 248)
local render: () -> ()

local TITLES: { [string]: { any } } = { Shop = { "Shop", Kit.RED, "shop" }, Bag = { "Bag", Kit.YELLOW, "bag" }, Index = { "Creature Index", Kit.BLUE, "book" }, Daily = { "Daily Challenges", Kit.PURPLE, "star" }, Settings = { "Settings", Kit.GREY, "gear" } }

function Menus.close()
	local w = window
	if not w then return end
	window = nil
	page = ""
	Aim.menuOpen = false
	GuiService.SelectedObject = nil
	Audio.play("close")
	local s = w:FindFirstChildOfClass("UIScale")
	if s then Kit.tween(s, 0.14, { Scale = 0.7 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end
	task.delay(0.14, function() w:Destroy() end)
end

local function card(parent: Instance, x: number, y: number, w: number, h: number, color: Color3?): Frame
	return Kit.panel(parent, UDim2.fromOffset(x, y), UDim2.fromOffset(w, h), color or Kit.CELL, 16, 3)
end
local function price(parent: Instance, x: number, y: number, w: number, h: number, cost: number, prefix: string, fn: () -> ()): TextButton
	local can = State.data.coins >= cost
	local b, face = Kit.button(parent, UDim2.fromOffset(x, y), UDim2.fromOffset(w, h), { colors = if can then Kit.GREEN else Kit.GREY, corner = 12 }, fn)
	Icons.new("coin", face, UDim2.fromOffset(h * 0.56, h * 0.56), UDim2.new(0, h * 0.42, 0.5, 0))
	Kit.label(face, prefix .. Kit.short(cost), UDim2.fromOffset(h * 0.72, 0), UDim2.new(1, -h * 0.72 - 6, 1, 0), { size = math.min(20, h * 0.48), stroke = 2.6 })
	return b
end
local function send(name: string, ...: any) Net.get(name):FireServer(...) end

local function snipers(body: Frame)
	local d = State.data
	local cw, ch = 274, 126
	for i, w in Weapons.List do
		local x, y = ((i - 1) % 3) * (cw + 12), math.floor((i - 1) / 3) * (ch + 10)
		local level = d.weapons[w.id]
		local equipped = d.equipped == w.id
		local c = card(body, x, y, cw, ch, if equipped then Color3.fromRGB(58, 122, 96) else nil)
		c.Name = "Weapon_" .. w.id
		-- rifle floats over a splash of its own colour
		local glow = make("Frame", { BackgroundColor3 = w.glow, BackgroundTransparency = 0.72, BorderSizePixel = 0, Position = UDim2.fromOffset(8, 30), Size = UDim2.fromOffset(148, 54), Parent = c }, { Kit.corner(12) })
		Kit.portrait(glow, "Weapons", w.id, UDim2.fromScale(0.02, -0.1), UDim2.fromScale(0.96, 1.2), false, 2.2)
		Kit.label(c, w.name, UDim2.fromOffset(12, 4), UDim2.fromOffset(cw - 24, 24), { size = 19, stroke = 2.8, align = L, color = w.glow:Lerp(WHITE, 0.45) })
		local lv = level or 1
		for k, s in { "Range " .. Weapons.range(w, lv), string.format("Reload %.2fs", Weapons.reload(w, lv)), string.format("Power x%.2f", Weapons.power(w, lv)) } do
			Kit.label(c, s, UDim2.fromOffset(164, 12 + k * 18), UDim2.fromOffset(106, 18), { size = 13, stroke = 1.8, align = L, color = SOFT })
		end
		if not level then
			price(c, 8, 90, 116, 30, w.price, "", function() send("Buy", w.id) end).Name = "Buy"
			Kit.label(c, w.blurb, UDim2.fromOffset(130, 88), UDim2.fromOffset(138, 34), { size = 11, stroke = 1.2, align = L, wrap = true, color = SOFT })
		else
			if equipped then Kit.label(c, "Equipped", UDim2.fromOffset(8, 90), UDim2.fromOffset(110, 30), { size = 16, stroke = 2.4, color = Color3.fromRGB(170, 255, 150) })
			else Kit.button(c, UDim2.fromOffset(8, 90), UDim2.fromOffset(110, 30), { colors = Kit.BLUE, text = "Equip", size = 16, corner = 12 }, function() send("Equip", w.id) end).Name = "Equip" end
			if level < Config.MaxWeaponLevel then price(c, 126, 90, 140, 30, Weapons.upgradeCost(w, level), "Lv" .. (level + 1) .. "  ", function() send("Upgrade", w.id) end).Name = "Upgrade"
			else Kit.label(c, "Max level", UDim2.fromOffset(126, 90), UDim2.fromOffset(140, 30), { size = 16, stroke = 2.4, grad = Kit.YELLOW }) end
		end
	end
end

local function biomes(body: Frame)
	local d = State.data
	local found = State.count("index")
	for i, b in World.Biomes do
		local own = d.biomes[b.id]
		local c = card(body, 0, (i - 1) * 80, 846, 72, b.color:Lerp(Kit.PANEL, if own then 0.55 else 0.8))
		c.Name = "Biome_" .. b.id
		for k, sp in Creatures.ByBiome[b.id] do
			Kit.portrait(c, "Creatures", sp.id, UDim2.fromOffset(8 + (k - 1) * 66, 4), UDim2.fromOffset(64, 64), not d.index[sp.id])
		end
		Kit.label(c, b.name, UDim2.fromOffset(222, 8), UDim2.fromOffset(280, 32), { size = 25, stroke = 3.2, align = L, color = b.color:Lerp(WHITE, 0.5) })
		local prev = World.Biomes[i - 1]
		local note = if own then b.objective elseif prev and not d.biomes[prev.id] then "Unlock " .. prev.name .. " first" elseif found < b.needSpecies then "Needs " .. b.needSpecies .. " discovered species (you have " .. found .. ")" else "Ready to explore!"
		Kit.label(c, note, UDim2.fromOffset(222, 40), UDim2.fromOffset(400, 22), { size = 15, stroke = 2, align = L, color = SOFT })
		if own then Icons.new("check", c, UDim2.fromOffset(44, 44), UDim2.fromOffset(790, 36))
		elseif found >= b.needSpecies and (not prev or d.biomes[prev.id]) then price(c, 686, 14, 146, 44, b.price, "", function() send("Unlock", b.id) end).Name = "Unlock"
		else Icons.new("lock", c, UDim2.fromOffset(44, 44), UDim2.fromOffset(790, 36)); Kit.label(c, Kit.short(b.price), UDim2.fromOffset(660, 22), UDim2.fromOffset(100, 28), { size = 20, stroke = 2.6, grad = Kit.YELLOW }) end
	end
end

local function bag(body: Frame)
	local d = State.data
	local list = {} :: { any }
	for uid, c in d.inv do
		local sp = Creatures.ById[c.s]
		if sp then table.insert(list, { uid = uid, c = c, sp = sp, v = Skill.income(sp.income, c.t), placed = d.placed[uid] == true }) end
	end
	table.sort(list, function(a: any, b: any)
		if a.placed ~= b.placed then return a.placed end
		if a.v ~= b.v then return a.v > b.v end
		return a.uid < b.uid
	end)
	local placed = State.count("placed")
	-- header: sanctuary capacity
	Icons.new("fence", body, UDim2.fromOffset(34, 34), UDim2.fromOffset(18, 18))
	Kit.label(body, "Sanctuary " .. placed .. " / " .. d.slots, UDim2.fromOffset(44, 0), UDim2.fromOffset(190, 36), { size = 21, stroke = 2.8, align = L })
	Kit.button(body, UDim2.fromOffset(244, 0), UDim2.fromOffset(130, 36), { colors = Kit.BLUE, text = "Place best", size = 17, corner = 12 }, function() send("PlaceBest") end).Name = "PlaceBest"
	if d.slots < Config.MaxSlots then price(body, 384, 0, 170, 36, Config.SlotPrices[d.slots + 1], "+1 slot  ", function() send("BuySlot") end).Name = "BuySlot" end
	local pages = math.max(1, math.ceil(#list / 10))
	bagPage = math.clamp(bagPage, 1, pages)
	Kit.label(body, #list .. " / " .. Config.InventoryMax .. " creatures", UDim2.fromOffset(640, 0), UDim2.fromOffset(206, 36), { size = 16, stroke = 2.2, align = Enum.TextXAlignment.Right, color = SOFT })
	if #list == 0 then
		Icons.new("paw", body, UDim2.fromOffset(90, 90), UDim2.fromOffset(423, 190))
		Kit.label(body, "No creatures yet. Scope in and capture one!", UDim2.fromOffset(123, 250), UDim2.fromOffset(600, 40), { size = 22, stroke = 3 })
		return
	end
	local sel: any = nil
	for i = 1, 10 do
		local e = list[(bagPage - 1) * 10 + i]
		if e then
			local x, y = ((i - 1) % 5) * 121, 46 + math.floor((i - 1) / 5) * 176
			if not selected or not d.inv[selected] then selected = e.uid end
			if selected == e.uid then sel = e end
			local tier = Skill.Tiers[e.c.t]
			local b, face = Kit.button(body, UDim2.fromOffset(x, y), UDim2.fromOffset(113, 168), { colors = if selected == e.uid then { Color3.fromRGB(150, 180, 250), Color3.fromRGB(92, 122, 206) } else { Color3.fromRGB(84, 104, 164), Color3.fromRGB(58, 72, 122) }, corner = 14 }, function() selected = e.uid; render() end)
			b.Name = "Item_" .. e.uid
			Kit.portrait(face, "Creatures", e.sp.id, UDim2.fromOffset(6, 20), UDim2.fromOffset(100, 96))
			Kit.label(face, tier.name, UDim2.fromOffset(4, 3), UDim2.fromOffset(105, 20), { size = 15, stroke = 2.4, grad = tier.colors, rot = if #tier.colors > 2 then 0 else 90 })
			Kit.label(face, e.sp.name, UDim2.fromOffset(2, 114), UDim2.fromOffset(109, 20), { size = 15, stroke = 2.2, color = Creatures.RarityColor[e.sp.rarity] })
			Kit.label(face, Kit.short(e.v) .. "/s", UDim2.fromOffset(2, 134), UDim2.fromOffset(109, 20), { size = 15, stroke = 2.2, grad = Kit.YELLOW })
			if e.placed then Icons.new("fence", face, UDim2.fromOffset(24, 24), UDim2.fromOffset(97, 32)) end
		end
	end
	if pages > 1 then
		Kit.button(body, UDim2.fromOffset(200, 404), UDim2.fromOffset(44, 34), { colors = Kit.BLUE, text = "<", size = 20, corner = 10 }, function() bagPage = (bagPage - 2) % pages + 1; selected = nil; render() end)
		Kit.label(body, bagPage .. " / " .. pages, UDim2.fromOffset(252, 404), UDim2.fromOffset(100, 34), { size = 18, stroke = 2.4 })
		Kit.button(body, UDim2.fromOffset(360, 404), UDim2.fromOffset(44, 34), { colors = Kit.BLUE, text = ">", size = 20, corner = 10 }, function() bagPage = bagPage % pages + 1; selected = nil; render() end)
	end
	if sel then
		local c = card(body, 616, 46, 230, 392, Creatures.RarityColor[sel.sp.rarity]:Lerp(Kit.PANEL, 0.72))
		Kit.portrait(c, "Creatures", sel.sp.id, UDim2.fromOffset(20, 6), UDim2.fromOffset(190, 158))
		Kit.label(c, sel.sp.name, UDim2.fromOffset(8, 160), UDim2.fromOffset(214, 28), { size = 23, stroke = 3, color = Creatures.RarityColor[sel.sp.rarity] })
		local tier = Skill.Tiers[sel.c.t]
		Kit.label(c, tier.name, UDim2.fromOffset(8, 186), UDim2.fromOffset(214, 24), { size = 19, stroke = 2.6, grad = tier.colors, rot = if #tier.colors > 2 then 0 else 90 })
		for k, row in { { "Length", string.format("%.1f studs", sel.c.len) }, { "Shot from", sel.c.d .. " studs" }, { "Earns", Kit.short(sel.v) .. " / sec" } } do
			Kit.label(c, row[1], UDim2.fromOffset(18, 192 + k * 22), UDim2.fromOffset(90, 22), { size = 15, stroke = 2, align = L, color = SOFT })
			Kit.label(c, row[2], UDim2.fromOffset(102, 192 + k * 22), UDim2.fromOffset(112, 22), { size = 15, stroke = 2, align = Enum.TextXAlignment.Right })
		end
		if sel.placed then Kit.button(c, UDim2.fromOffset(16, 292), UDim2.fromOffset(198, 42), { colors = Kit.YELLOW, text = "Store", size = 20 }, function() send("Store", sel.uid) end).Name = "Store"
		else Kit.button(c, UDim2.fromOffset(16, 292), UDim2.fromOffset(198, 42), { colors = Kit.GREEN, text = "Place in sanctuary", size = 18 }, function() send("Place", sel.uid) end).Name = "Place" end
		-- selling asks twice; the second press is the confirmation
		local armed = false
		local sell: TextButton, face: Frame
		sell, face = Kit.button(c, UDim2.fromOffset(16, 340), UDim2.fromOffset(198, 38), { colors = Kit.RED, text = "Sell  +" .. Kit.short(Skill.sell(sel.sp.income, sel.c.t)), size = 17 }, function()
			if armed then
				selected = nil
				send("Sell", sel.uid)
			else
				armed = true
				local cap = face:FindFirstChild("Caption") :: TextLabel
				local old = cap.Text
				cap.Text = "Press again to sell"
				task.delay(2, function() armed = false; if cap.Parent then cap.Text = old end end)
			end
		end)
		sell.Name = "Sell"
	end
end

local function index(body: Frame)
	local d = State.data
	for i, sp in Creatures.List do
		local x, y = ((i - 1) % 6) * 142, math.floor((i - 1) / 6) * 222
		local e = d.index[sp.id]
		local c = card(body, x, y, 134, 212, if e then Creatures.RarityColor[sp.rarity]:Lerp(Kit.PANEL, 0.6) else Kit.PANEL2)
		c.Name = "Index_" .. sp.id
		Kit.portrait(c, "Creatures", sp.id, UDim2.fromOffset(8, 6), UDim2.fromOffset(118, 104), not e)
		Kit.label(c, if e then sp.name else "???", UDim2.fromOffset(2, 108), UDim2.fromOffset(130, 24), { size = 18, stroke = 2.6, color = Creatures.RarityColor[sp.rarity] })
		if e then
			local tier = Skill.Tiers[e.best]
			Kit.label(c, tier.name, UDim2.fromOffset(4, 130), UDim2.fromOffset(126, 20), { size = 15, stroke = 2.2, grad = tier.colors, rot = if #tier.colors > 2 then 0 else 90 })
			Kit.label(c, string.format("%.1f studs  x%d", e.len, e.n), UDim2.fromOffset(4, 149), UDim2.fromOffset(126, 18), { size = 13, stroke = 1.8, color = SOFT })
			Kit.label(c, sp.blurb, UDim2.fromOffset(7, 166), UDim2.fromOffset(120, 42), { size = 10, stroke = 1, wrap = true, color = SOFT })
		else
			Kit.label(c, sp.rarity, UDim2.fromOffset(4, 132), UDim2.fromOffset(126, 20), { size = 15, stroke = 2 })
			Kit.label(c, World.ById[sp.biome].name, UDim2.fromOffset(4, 156), UDim2.fromOffset(126, 20), { size = 13, stroke = 1.8, color = SOFT })
		end
	end
end

local function daily(body: Frame)
	local d = State.data
	local day = Challenges.day(os.time())
	local live = d.daily.day == day
	for i, c in Challenges.forDay(day) do
		local have = if live then d.daily.p[c.id] or 0 else 0
		local done = live and d.daily.done[c.id]
		local f = card(body, 0, (i - 1) * 104, 846, 94, if done then Color3.fromRGB(58, 128, 92) else nil)
		Icons.new(if done then "check" else "star", f, UDim2.fromOffset(54, 54), UDim2.fromOffset(46, 46))
		Kit.label(f, c.text, UDim2.fromOffset(92, 10), UDim2.fromOffset(560, 32), { size = 23, stroke = 3, align = L })
		local back, fill = Kit.bar(f, UDim2.fromOffset(94, 52), UDim2.fromOffset(500, 24), Kit.PURPLE)
		fill.Size = UDim2.fromScale(math.clamp(have / c.goal, 0.05, 1), 1)
		Kit.label(back, math.min(have, c.goal) .. " / " .. c.goal, UDim2.new(), UDim2.fromScale(1, 1), { size = 16, stroke = 2.2 })
		Icons.new("coin", f, UDim2.fromOffset(34, 34), UDim2.fromOffset(690, 34))
		Kit.label(f, Kit.short(Challenges.payout(c, 0)) .. "+", UDim2.fromOffset(712, 18), UDim2.fromOffset(120, 32), { size = 23, stroke = 3, align = L, grad = Kit.YELLOW })
		Kit.label(f, "and +2% size forever", UDim2.fromOffset(660, 54), UDim2.fromOffset(176, 22), { size = 14, stroke = 2, color = Color3.fromRGB(180, 246, 150) })
	end
	local left = (day + 1) * 86400 - os.time()
	Kit.label(body, string.format("New challenges in %dh %dm", left // 3600, left % 3600 // 60), UDim2.fromOffset(0, 324), UDim2.fromOffset(846, 30), { size = 18, stroke = 2.4, color = SOFT })
	Kit.label(body, if d.growth == 0 then "Finish a challenge: every capture grows bigger, forever" else "Growth bonus: creatures are " .. math.floor(math.min(Challenges.GrowthMax, d.growth * Challenges.GrowthPer) * 100 + 0.5) .. "% more powerful", UDim2.fromOffset(0, 358), UDim2.fromOffset(846, 34), { size = 22, stroke = 3, grad = Kit.GREEN })
end

local function settings(body: Frame)
	local function row(i: number, name: string, hint: string): Frame
		local f = card(body, ((i - 1) % 2) * 428, math.floor((i - 1) / 2) * 86, 418, 78)
		Kit.label(f, name, UDim2.fromOffset(16, 10), UDim2.fromOffset(210, 28), { size = 20, stroke = 2.8, align = L })
		Kit.label(f, hint, UDim2.fromOffset(16, 40), UDim2.fromOffset(214, 26), { size = 12, stroke = 1.6, align = L, wrap = true, color = SOFT })
		return f
	end
	local function toggle(i: number, key: string, name: string, hint: string)
		local on = State.setting(key)
		Kit.button(row(i, name, hint), UDim2.fromOffset(296, 18), UDim2.fromOffset(104, 42), { colors = if on then Kit.GREEN else Kit.GREY, text = if on then "On" else "Off", size = 20 }, function() State.setSetting(key, not on); render() end).Name = "Set_" .. key
	end
	local function stepper(i: number, key: string, name: string, hint: string, lo: number, hi: number, by: number, show: (number) -> string)
		local f = row(i, name, hint)
		local v = State.setting(key)
		local function bump(d: number) return function() State.setSetting(key, math.clamp(math.round((v + d) / by) * by, lo, hi)); render() end end
		Kit.button(f, UDim2.fromOffset(238, 20), UDim2.fromOffset(40, 38), { colors = Kit.BLUE, text = "-", size = 22, corner = 11 }, bump(-by)).Name = "Less_" .. key
		Kit.label(f, show(v), UDim2.fromOffset(278, 20), UDim2.fromOffset(84, 36), { size = 18, stroke = 2.6 })
		Kit.button(f, UDim2.fromOffset(362, 20), UDim2.fromOffset(40, 38), { colors = Kit.BLUE, text = "+", size = 22, corner = 11 }, bump(by)).Name = "More_" .. key
	end
	local pct = function(v: number): string return math.floor(v * 100 + 0.5) .. "%" end
	stepper(1, "quality", "Graphics", "Effects, shadows and animation distance", 1, 3, 1, function(v) return ({ "Low", "Medium", "High" })[v] end)
	stepper(2, "sens", "Scope speed", "Aim sensitivity while scoped", 0.2, 3, 0.1, function(v) return string.format("%.1fx", v) end)
	stepper(3, "sfx", "Sound effects", "Rifles, creatures, interface", 0, 1, 0.1, pct)
	stepper(4, "ambience", "Ambience", "Wind, water, volcano", 0, 1, 0.1, pct)
	toggle(5, "reduced", "Reduced motion", "Skips flight and growth cameras")
	toggle(6, "shake", "Camera shake", "Impacts and growth stages")
	toggle(7, "holdScope", "Hold to scope", "Release the button to lower the rifle")
	toggle(8, "invert", "Invert vertical", "Flip up and down while aiming")
	Kit.label(body, if State.persistent then "Progress saves automatically" else "Progress is not being saved in this session (DataStores are unavailable)", UDim2.fromOffset(0, 356), UDim2.fromOffset(846, 28), { size = 16, stroke = 2.2, color = if State.persistent then Color3.fromRGB(180, 246, 150) else Color3.fromRGB(255, 170, 120) })
	Kit.label(body, "Q scope   E / Z zoom   Shift steady   R perfect reload   F bag   G shop", UDim2.fromOffset(0, 388), UDim2.fromOffset(846, 26), { size = 15, stroke = 2, color = SOFT })
end

render = function()
	local w = window
	if not w or not State.data then return end
	local old = w:FindFirstChild("Body")
	local focus = GuiService.SelectedObject
	local focusName = focus and focus.Name
	if old then old:Destroy() end
	local body = make("Frame", { Name = "Body", BackgroundTransparency = 1, Position = UDim2.fromOffset(17, 84), Size = UDim2.fromOffset(846, 440), Parent = w })
	if page == "Shop" then
		for _, n in { "Snipers", "Biomes" } do
			local b = w:FindFirstChild("Tab_" .. n)
			if b then b:Destroy() end
			Kit.button(w, UDim2.fromOffset(if n == "Snipers" then 260 else 400, 22), UDim2.fromOffset(130, 42), { colors = if tab == n then Kit.YELLOW else Kit.GREY, text = n, size = 20 }, function() tab = n; render() end).Name = "Tab_" .. n
		end
		if tab == "Snipers" then snipers(body) else biomes(body) end
	elseif page == "Bag" then bag(body)
	elseif page == "Index" then index(body)
	elseif page == "Daily" then daily(body)
	else settings(body) end
	-- controller players keep their place after a purchase
	if UIS:GetLastInputType().Name:sub(1, 7) == "Gamepad" then
		local target = focusName and w:FindFirstChild(focusName, true)
		if not target or not target:IsA("GuiButton") then target = body:FindFirstChildWhichIsA("GuiButton", true) or w:FindFirstChild("Close") end
		GuiService.SelectedObject = target :: GuiObject?
	end
end

function Menus.open(name: string)
	if page == name then return Menus.close() end
	if not State.data or Aim.taken() then return end
	if window then window:Destroy(); window = nil end
	if Aim.scoped then Aim.setScoped(false) end
	page = name
	Aim.menuOpen = true
	Audio.play("open")
	local t = TITLES[name]
	local w = Kit.panel(root, UDim2.new(0.5, 46, 0.5, 14), UDim2.fromOffset(W, H), Kit.PANEL, 26, 5)
	w.Name = "Window"
	w.AnchorPoint = Vector2.new(0.5, 0.5)
	w.Active = true -- swallow clicks so the rifle does not fire behind the window
	window = w
	local band = make("Frame", { BackgroundColor3 = WHITE, BorderSizePixel = 0, Position = UDim2.fromOffset(17, -14), Size = UDim2.fromOffset(#t[1] * 15 + 92, 56), Rotation = -1.5, Parent = w }, { Kit.corner(16), Kit.stroke(4, Kit.INK, true), Kit.gradient(t[2]) })
	Icons.new(t[3], band, UDim2.fromOffset(44, 44), UDim2.fromOffset(34, 28))
	Kit.label(band, t[1], UDim2.fromOffset(62, 0), UDim2.new(1, -70, 1, 0), { size = 30, stroke = 3.6, align = L })
	local x, face = Kit.button(w, UDim2.new(1, -8, 0, 8), UDim2.fromOffset(50, 50), { colors = Kit.RED, corner = 14, anchor = Vector2.new(0.75, 0.25) }, Menus.close)
	x.Name = "Close"
	Icons.new("cross", face, UDim2.fromScale(0.6, 0.6))
	local s = make("UIScale", { Scale = 0.7, Parent = w })
	Kit.tween(s, 0.26, { Scale = 1 }, Enum.EasingStyle.Back)
	render()
end

function Menus.page(): string return page end
function Menus.start()
	local _, r = Kit.screen("Menus", 15)
	root = r
	-- redraw at most once per change burst; coin ticks alone only matter in the shop and bag
	local queued = false
	local function refresh()
		if queued or not window then return end
		queued = true
		task.delay(0.05, function() queued = false; render() end)
	end
	for _, k in { "weapons", "equipped", "biomes", "inv", "placed", "slots", "index", "daily" } do State.on(k, refresh) end
	local tierSeen = 0
	State.on("coins", function(d)
		if page ~= "Shop" and page ~= "Bag" then return end
		-- how many prices are affordable; redraw only when that changes
		local n = 0
		for _, w in Weapons.List do
			local lv = d.weapons[w.id]
			if d.coins >= (if lv then Weapons.upgradeCost(w, lv) else w.price) then n += 1 end
		end
		for _, b in World.Biomes do if d.coins >= b.price then n += 1 end end
		local slot = Config.SlotPrices[d.slots + 1]
		if slot and d.coins >= slot then n += 1 end
		if n ~= tierSeen then tierSeen = n; refresh() end
	end)
	UIS.InputBegan:Connect(function(input, processed)
		local k = input.KeyCode
		if k == Enum.KeyCode.ButtonB and window then return Menus.close() end
		if processed then return end
		if k == Enum.KeyCode.G or k == Enum.KeyCode.ButtonY then Menus.open("Shop")
		elseif k == Enum.KeyCode.F or k == Enum.KeyCode.DPadLeft then if not (window and k == Enum.KeyCode.DPadLeft) then Menus.open("Bag") end
		elseif k == Enum.KeyCode.C or k == Enum.KeyCode.DPadRight then if not (window and k == Enum.KeyCode.DPadRight) then Menus.open("Index") end end
	end)
end
return Menus
