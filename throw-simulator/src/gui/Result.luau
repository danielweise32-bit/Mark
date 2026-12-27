-- How a throw ended: metres and coins, and the animal that came, with its odds counting up as in
-- the recording. Also shows animals won in challenges while you keep walking.
local shared = game:GetService("ReplicatedStorage"):WaitForChild("ThrowGame")
local Ui = require(shared:WaitForChild("Ui"))
local Icons = require(shared:WaitForChild("Icons"))
local Bus = require(shared:WaitForChild("Bus"))
local Data = require(shared:WaitForChild("Data"))
local Rules = require(shared:WaitForChild("Rules"))
local Sounds = require(shared:WaitForChild("Sounds"))
local Pieces = require(script.Parent:WaitForChild("Pieces"))
local hex = Color3.fromHex

local Result: any = {}
local PAPER = { "FFFFFF", "FFE24A", "FF5CB8", "5CD0FF", "86F05A", "C88CFF" }

function Result.start(playerGui: any)
	local L = Ui.layer(playerGui, "ThrowResult", 14)
	Result.layer = L
	local top, low, all = L:group(0.5, 0, 2), L:group(0.5, 1, 3), L:group(0.5, 0.5, 1)
	-- three nested translucent pills behind the counter
	Result.pills = {}
	for i, q in { { 690, 134 }, { 524, 118 }, { 350, 100 } } do
		local p = L:frame(top, { name = "Pulse" .. i, cx = 640, cy = 115, w = q[1], h = q[2], r = q[2] / 2, transparency = 1, z = 1 })
		p.base = q
		Result.pills[i] = p
	end
	Result.heading = L:title(top, { name = "Heading", text = "LUCKY!", size = 46, cx = 640, cy = 46, stroke = 5, drop = 2, z = 8, w = 900, gradient = { hex("FFF2C4"), hex("E8C77A") } })
	Result.counter = L:title(top, { name = "Counter", text = "0 m", size = 74, w = 900, cx = 640, cy = 115, stroke = 5.4, drop = 2, z = 5, gradient = { hex("FFFFF2"), hex("ECE6C0") } })
	Result.coin = L:frame(top, { name = "CoinIcon", cx = 600, cy = 190, w = 40, h = 40, clear = true, z = 5 })
	Icons.coin(Result.coin.inst, 1)
	Result.coins = L:title(top, { name = "Earned", text = "", size = 40, w = 300, cx = 630, cy = 190, align = "left", stroke = 4.4, drop = 1.4, z = 6, gradient = { hex("FFF08A"), hex("FFC02A") } })
	Result.lines = {}
	for i, q in { { "New", 499, 30, { "FF8A84", "D83A5E" } }, { "Name", 552, 84, { "F8DC6C", "C87E2A" } }, { "Rarity", 609, 34, { "D4FBF4", "9CECEC" } }, { "Bonus", 654, 32, { "C8F46C", "7ED83A" } } } do
		Result.lines[i] = L:title(low, { name = q[1], text = "", size = q[3], cx = 640, cy = q[2], w = 1200, stroke = if i == 2 then 5 else 4, drop = if i == 2 then 2 else 1.4, z = 6, gradient = { hex(q[4][1]), hex(q[4][2]) } })
	end
	-- the picture stands in when there is no animal in the world to look at
	Result.frame = L:frame(low, { name = "Portrait", x = 540, y = 290, w = 200, h = 190, clear = true, z = 4 })
	Result.pictures = {}
	Result.paper = {}
	for i = 1, 30 do
		local lucky = i > 22
		local f = L:frame(all, { name = "Paper", cx = 0, cy = 0, w = if lucky then 60 else 15, h = if lucky then 60 else 10, r = if lucky then nil else 2, clear = lucky, color = hex(PAPER[i % 6 + 1]), z = 1 })
		if lucky then
			Icons.clover(f.inst, 1, true)
		end
		f:show(false)
		Result.paper[i] = { item = f, lucky = lucky, t = 9, life = 0 }
	end
	L.gui.Enabled = false

	Bus.on("result", function(r: any, walking: boolean)
		if walking then
			Bus.say(Rules.metres(r.distance) .. "   +" .. Rules.short(r.coins) .. " coins", "good")
			local a = r.won or r.animal
			if a then
				Result.show({ animal = a, heading = if r.won then "CHALLENGE WON!" else "LUCKY!", odds = if r.won then nil else r.odds, portrait = true })
			end
		else
			Result.show({ distance = r.distance, coins = r.coins, record = r.record, animal = r.won or r.animal, heading = if r.won then "CHALLENGE WON!" else "LUCKY!", odds = if r.won then nil else r.odds })
		end
		if r.opens then
			local w = Data.WORLDS[r.opens]
			Bus.say(w.name .. " can be opened for " .. Rules.short(w.price) .. " coins!", "good")
		end
	end)
	Bus.on("throwOver", function()
		if Result.now and Result.now.distance then
			Result.hide()
		end
	end)
	-- from a challenge on foot
	Bus.on("animal", function(a: any, title: string)
		Result.show({ animal = a, heading = title .. " WON!", portrait = true, coins = a.coins })
	end)
end

local function party(n: number, clovers: boolean)
	for i, q in Result.paper do
		if q.lucky == false and i <= n or q.lucky and clovers then
			local side = if i % 2 == 0 then 1 else -1
			q.x, q.y = 640 + side * math.random(120, 330), 150 + math.random(-40, 60)
			q.vx, q.vy = side * math.random(40, 420), -math.random(80, 420)
			q.turn, q.spin = math.random(0, 360), math.random(-260, 260)
			q.t, q.life = 0, 1.5 + math.random() * 0.9
			q.item:show(true)
		end
	end
end
local function bonusLine(a: any): string
	local d = Data.animal[a.id]
	return Pieces.percent(Rules.bonusOf(a.id, a.level)) .. " " .. Data.BONUS[d.bonus][1]
end
function Result.show(o: any)
	Result.now = o
	o.t = 0
	Result.layer.gui.Enabled = true
	Result.counter:show(o.distance ~= nil)
	Result.coin:show(false)
	Result.coins:show(false)
	Result.heading:show(false)
	Result.revealed, Result.paid = false, false
	for _, l in Result.lines do
		l:show(false)
	end
	for _, p in Result.pictures do
		p:show(false)
	end
	for _, p in Result.pills do
		p.inst.BackgroundTransparency = 1
	end
	if o.record then
		o.said = "NEW RECORD!"
	elseif o.distance == nil then
		o.said = o.heading
	end
	if o.record or not o.distance then
		party(22, false)
	end
end
function Result.hide()
	Result.now = nil
	Result.layer.gui.Enabled = false
	for _, q in Result.paper do
		q.t = q.life
		q.item:show(false)
	end
end

local function reveal(o: any)
	Result.revealed = true
	local a = o.animal
	local d = Data.animal[a.id]
	local tone = Data.RARITY[d.rarity]
	local n1, name, rarity, bonus = table.unpack(Result.lines)
	n1:setText(if a.coins and a.coins > 0 then "ALREADY YOURS  +" .. Rules.short(a.coins) .. " COINS" elseif a.new then "NEW ANIMAL!" else "LEVEL " .. a.level .. "!")
	name:setText(d.name)
	name.sized = Pieces.fit(d.name, 84, 700)
	rarity:setText(d.rarity)
	rarity:setColors(Pieces.seq(tone[1], tone[2]))
	bonus:setText(bonusLine(a))
	for _, l in Result.lines do
		l:show(true)
	end
	if o.portrait then
		local pic = Result.pictures[a.id]
		if not pic then
			pic = Pieces.animal(Result.layer, Result.frame, a.id, "normal", { x = 0, y = 0, w = 200, h = 190 })
			Result.pictures[a.id] = pic
		end
		pic:show(true)
	end
	o.revealedAt = o.t
	party(22, true)
	Sounds.play("win", 1.1)
end

function Result.step(dt: number)
	for _, q in Result.paper do
		if q.t < q.life then
			q.t += dt
			if q.t >= q.life then
				q.item:show(false)
			else
				q.vy += 620 * dt
				q.vx *= 1 - 0.9 * dt
				q.x += q.vx * dt
				q.y += q.vy * dt
				q.turn += q.spin * dt
				q.item:move(q.x, q.y)
				q.item.inst.Rotation = q.turn
				local s = math.min(1, q.t / 0.12, (q.life - q.t) / 0.25)
				q.item:resize((if q.lucky then 60 else 15) * s, (if q.lucky then 60 else 10) * s)
			end
		end
	end
	local o = Result.now
	if not o then
		return
	end
	o.t += dt
	local t = o.t
	local a = o.animal
	local at = if o.distance then 0.9 else 0.05 -- when the animal takes over from the metres
	if o.distance and (not a or t < at) then
		local u = math.min(1, t / 0.55)
		Result.counter:setText(Rules.metres(o.distance * (1 - (1 - u) ^ 3)))
		Result.counter:setSize(Result.counter.size * (0.6 + 0.4 * math.min(1, t / 0.12)) * (1 + 0.1 * math.max(0, 1 - math.abs(t - 0.6) / 0.12)))
		if t > 0.55 and not Result.paid then
			Result.paid = true
			local text = "+" .. Rules.short(o.coins)
			local w = Ui.unitWidth(text) * 40 + 50
			Result.coin:move(640 - w / 2 + 20, 190)
			Result.coins:setText(text)
			Result.coins:move(640 - w / 2 + 50, 190)
			Result.coin:show(true)
			Result.coins:show(true)
		end
	end
	local heading = o.said
	local pulse = 0
	if a and t >= at then
		heading = o.heading
		-- the odds run up as in the recording
		local u = math.min(1, (t - at) / 0.6)
		if o.odds then
			Result.counter:show(true)
			Result.counter:setText("1 in " .. Rules.commas(math.max(1, o.odds ^ u)))
		else
			Result.counter:show(false)
		end
		pulse = 1
		Result.coin:show(false)
		Result.coins:show(false)
		if u >= 1 and not Result.revealed then
			reveal(o)
		end
		local color = hex(Data.RARITY[Data.animal[a.id].rarity][2])
		for i, p in Result.pills do
			local breathe = 0.5 + 0.5 * math.sin(t * 9 - i * 0.7)
			p.inst.BackgroundColor3 = color
			p.inst.BackgroundTransparency = if o.odds then 1 - ({ 0.2, 0.3, 0.42 })[i] * (0.6 + 0.4 * breathe) else 1
			p:resize(p.base[1] * (0.78 + 0.05 * breathe), p.base[2] * (0.96 + 0.05 * breathe))
			p.corner.CornerRadius = UDim.new(0.5, 0)
		end
	end
	if heading and (heading ~= Result.said or Result.saidFor ~= o) then
		Result.said, Result.saidFor, Result.saidAt = heading, o, t
		Result.heading:setText(heading)
		Result.heading:setRotation(if pulse > 0 then -3 else 2)
	end
	Result.heading:show(heading ~= nil)
	if heading then
		local u = math.clamp((t - Result.saidAt) / 0.16, 0, 1)
		Result.heading:setSize(Result.heading.size * (1 + 0.6 * (1 - u) ^ 2))
	end
	if Result.revealed then
		local u = math.clamp((t - o.revealedAt) / 0.18, 0, 1)
		local name = Result.lines[2]
		name:setSize(name.sized * (1 + 0.25 * (1 - u) ^ 2))
	end
	if not o.distance and t > 4.2 then
		Result.hide()
	end
end

return Result
