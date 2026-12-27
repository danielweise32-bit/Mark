-- Everything on screen while you walk about: the four menu buttons, the goals you are working
-- on, the button at shops, gates and chests, the running challenge, and short messages.
local shared = game:GetService("ReplicatedStorage"):WaitForChild("ThrowGame")
local Ui = require(shared:WaitForChild("Ui"))
local Bus = require(shared:WaitForChild("Bus"))
local Data = require(shared:WaitForChild("Data"))
local Rules = require(shared:WaitForChild("Rules"))
local Sounds = require(shared:WaitForChild("Sounds"))
local Pieces = require(script.Parent:WaitForChild("Pieces"))
local hex = Color3.fromHex

local Around: any = { toasts = {} }
local GREEN, GREY, GOLD = Pieces.GREEN, Pieces.GREY, Pieces.GOLD

function Around.start(playerGui: any, touch: boolean)
	Around.touch = touch
	local L = Ui.layer(playerGui, "ThrowAround", 12)
	Around.layer = L

	------------------------------------------------------------ menu
	local left = L:group(0, 0.5, 1)
	Around.left = left
	Around.menu = {}
	for i, q in { { "bag", "BAG", "bag", Pieces.BLUE }, { "animals", "ANIMALS", "paw", GREEN }, { "worlds", "WORLDS", "flag", Pieces.PURPLE }, { "quests", "QUESTS", "scroll", GOLD } } do
		local x, y = 40 + ((i - 1) % 2) * 94, 236 + ((i - 1) // 2) * 94
		local b = Pieces.button(L, left, { x = x, y = y, w = 86, h = 86, pal = q[4], name = "Open_" .. q[1], text = q[2], size = 21, room = 74, ty = 64, icon = { name = q[3], size = 48, x = 43, y = 32 }, on = function()
			Pieces.click()
			Bus.fire("window", q[1])
		end })
		-- red dot: something is waiting in there
		b.dot = L:frame(b.root, { name = "Dot", cx = 80, cy = 8, w = 24, h = 24, r = 12, color = hex("F03C3C"), stroke = 3.5, z = 30 })
		b.dot:show(false)
		Around.menu[q[1]] = b
	end

	------------------------------------------------------------ goals
	local right = L:group(1, 0, 1)
	Around.right = right
	Around.goalTitle = L:title(right, { name = "GoalTitle", text = "QUESTS", size = 25, w = 260, cx = 1115, cy = 58, stroke = 3.4, drop = 1, z = 4, gradient = { hex("FFF08A"), hex("FFC93A") } })
	Around.goals = {}
	for i = 1, 3 do
		local g: any = {}
		g.root = L:frame(right, { name = "Goal" .. i, x = 986, y = 78 + (i - 1) * 70, w = 258, h = 62, clear = true })
		Pieces.plate(L, g.root, 0, 0, 258, 62, 16, 1)
		g.text = L:text(g.root, { name = "GoalText", text = "", size = 18, w = 300, cx = 129, cy = 18, stroke = 2.8, z = 5 })
		g.bar = Pieces.bar(L, g.root, { x = 12, y = 32, w = 234, h = 21, z = 4 })
		g.count = L:text(g.root, { name = "GoalCount", text = "", size = 16, w = 220, cx = 129, cy = 42.5, stroke = 2.6, z = 9 })
		g.claim = Pieces.button(L, g.root, { x = 0, y = 0, w = 258, h = 62, z = 12, pal = GREEN, name = "Claim" .. i, text = "CLAIM", size = 25, room = 226, on = function()
			if g.quest then
				Around.claim("quest", g.quest)
			end
		end })
		g.root:show(false)
		Around.goals[i] = g
	end

	------------------------------------------------------------ button at a place
	local low = L:group(0.5, 1, 2)
	Around.low = low
	Around.use = Pieces.button(L, low, { x = 500, y = 512, w = 280, h = 76, pal = GREEN, name = "Use", text = "SHOP", size = 34, room = if touch then 250 else 190, tx = if touch then 140 else 162, on = function()
		Bus.fire("use")
	end })
	if not touch then
		local key = L:frame(Around.use.top, { name = "Key", x = 12, y = 13, w = 38, h = 36, r = 9, color = hex("F4F6F8"), stroke = 3.5, z = 6 })
		L:text(key, { name = "KeyText", text = "E", size = 26, w = 40, cx = 19, cy = 18, z = 2, color = Ui.INK })
	end
	Around.use:show(false)

	------------------------------------------------------------ challenge
	local top = L:group(0.5, 0, 3)
	local t: any = { root = L:frame(top, { name = "Trial", x = 440, y = 36, w = 400, h = 122, clear = true }) }
	Pieces.plate(L, t.root, 0, 0, 400, 122, 24, 1, { hex("5A2A8C"), hex("34185C") })
	t.title = L:title(t.root, { name = "TrialTitle", text = "ACORN HUNT", size = 32, w = 420, cx = 200, cy = 27, stroke = 4, drop = 1, z = 5, gradient = { hex("FFF08A"), hex("FFC93A") } })
	t.time = L:title(t.root, { name = "TrialTime", text = "0:60", size = 40, w = 200, cx = 200, cy = 64, stroke = 4.4, drop = 1.4, z = 5 })
	t.bar = Pieces.bar(L, t.root, { x = 26, y = 89, w = 348, h = 22, z = 4, colors = { hex("FFF08A"), hex("FFB43A") } })
	t.count = L:text(t.root, { name = "TrialCount", text = "", size = 17, w = 340, cx = 200, cy = 100, stroke = 2.8, z = 9 })
	t.stop = Pieces.button(L, t.root, { x = 350, y = 8, w = 42, h = 40, z = 12, pal = Pieces.RED, name = "StopTrial", text = "X", size = 26, on = function()
		Bus.tell("Trial", "stop")
	end })
	t.root:show(false)
	Around.trial = t
	Around.fast = L:title(low, { name = "Fast", text = "TAP FAST!", size = 60, w = 600, cx = 640, cy = 548, stroke = 5, drop = 2, z = 6, gradient = { hex("FFF08A"), hex("FF9A32") } })
	Around.fast:show(false)

	------------------------------------------------------------ messages
	local T = Ui.layer(playerGui, "ThrowToasts", 31)
	local g = T:group(0.5, 0, 1)
	Around.toastEdge = T:frame(g, { name = "ToastEdge", cx = 640, cy = 74, w = 300, h = 50, r = 25, color = Ui.INK, z = 1 })
	Around.toastFace = T:frame(g, { name = "ToastFace", cx = 640, cy = 74, w = 292, h = 42, r = 21, gradient = { hex("363A50"), hex("26283C") }, z = 2 })
	Around.toastText = T:text(g, { name = "Toast", text = "", size = 27, w = 1200, cx = 640, cy = 74, stroke = 3, z = 3 })
	Around.toastLayer = T
	T.gui.Enabled = false

	Bus.on("say", function(text: string, tone: string)
		if #Around.toasts < 4 then
			table.insert(Around.toasts, { text = text, tone = tone })
			if tone == "bad" then
				Sounds.play("no")
			end
		end
	end)
	Bus.on("state", Around.refresh)
	Bus.on("spot", Around.spot)
	Bus.on("claim", Around.claim)
	Bus.on("coins", function(coins: number, lucky: number)
		Bus.say("+" .. Rules.short(coins) .. " coins" .. (if lucky > 0 then " and a rainbow carrot!" else ""), "good")
	end)
end

function Around.claim(kind: string, id: string)
	if Around.claiming then
		return
	end
	Around.claiming = true
	local got = Bus.ask("Claim", kind, id)
	Around.claiming = false
	if type(got) == "table" then
		Sounds.play("win", 1.2)
		Bus.fire("coins", got.coins, got.lucky)
	else
		Sounds.play("no")
	end
end

---------------------------------------------------------------- goals and dots
function Around.claimable(s: any): (boolean, boolean)
	local quest, feat = false, false
	if s.step > #Data.STEPS then
		for _, q in s.quests do
			quest = quest or Rules.questProgress(s, q) >= q.goal
		end
	end
	for _, f in Data.FEATS do
		local goal = f.tiers[s.feats[f.id] + 1]
		feat = feat or (goal ~= nil and Rules.statOf(s, f.stat) >= goal)
	end
	return quest, feat
end
function Around.refresh()
	local s = Bus.s
	if not s then
		return
	end
	local rows = {}
	local q = Data.STEPS[s.step]
	if q then
		Around.goalTitle:setText("FIRST STEPS " .. s.step .. "/" .. #Data.STEPS)
		rows[1] = { text = q.text, have = Rules.stepProgress(s), goal = q.n }
	else
		Around.goalTitle:setText("QUESTS")
		for i, r in s.quests do
			local have = Rules.questProgress(s, r)
			rows[i] = { text = string.format(Data.quest[r.id].text, Rules.short(r.goal)), have = have, goal = r.goal, id = r.id, coins = r.coins }
		end
	end
	for i, g in Around.goals do
		local r = rows[i]
		g.root:show(r ~= nil)
		if r then
			g.text:setText(r.text)
			g.text:setTextSize(Pieces.fit(r.text, 19, 236))
			g.bar:set(r.have / r.goal)
			g.count:setText(Rules.short(r.have) .. " / " .. Rules.short(r.goal))
			local done = r.id ~= nil and r.have >= r.goal
			g.quest = r.id
			g.claim:show(done)
			if done then
				g.claim:label("CLAIM +" .. Rules.short(r.coins))
			end
		end
	end
	local quest, feat = Around.claimable(s)
	Around.menu.quests.dot:show(quest or feat)
	local w = Data.WORLDS[s.worlds + 1]
	Around.menu.worlds.dot:show(w ~= nil and s.best >= w.reach and s.coins >= w.price)
	Around.spot(Bus.spot)
end

function Around.spot(q: any)
	local b = Around.use
	b.wanted = q ~= nil
	if not q then
		return
	end
	local text, pal = q.label, GREEN
	if q.kind == "gate" and Bus.s then
		local w = Data.WORLDS[q.world]
		if Bus.s.best < w.reach then
			text, pal = "THROW " .. Rules.metres(w.reach), GREY
		else
			text, pal = "OPEN  " .. Rules.short(w.price), if Bus.s.coins >= w.price then GREEN else GREY
		end
	elseif q.kind == "chest" or q.kind == "trial" then
		pal = GOLD
	end
	b:label(text)
	b:paint(pal)
end

---------------------------------------------------------------- every frame
local TONES = { good = hex("B8F47A"), bad = hex("FFA49C"), plain = Color3.fromRGB(242, 243, 245) }
function Around.step(dt: number)
	local walking = Bus.ready == true and Bus.s ~= nil and (Bus.mode == "walk") and not Bus.aiming and not Bus.window
	if Around.walking ~= walking then
		Around.walking = walking
		Around.left:show(walking)
		Around.right:show(walking)
	end
	Around.use:show(walking and Around.use.wanted == true)

	local q = Bus.trial
	local t = Around.trial
	if q then
		local data = Data.TRIALS[q.world]
		if Around.running ~= q then
			Around.running = q
			t.title:setText(data.title)
			t.root:show(true)
			q.left = nil
		end
		local left = math.max(0, math.ceil(q.ends - os.clock()))
		if q.left ~= left then
			q.left = left
			t.time:setText(string.format("%d:%02d", left // 60, left % 60))
			t.time.face.inst.TextColor3 = if left <= 10 then hex("FF8A7A") else Color3.fromRGB(242, 243, 245)
			if left <= 5 and left > 0 then
				Sounds.play("click", 1.4)
			end
		end
		local text = if data.count then q.n .. " / " .. data.count .. (if data.what then " " .. data.what else " lifts") else "Reach the animal at the top!"
		if q.text ~= text then
			q.text = text
			t.count:setText(text)
		end
		t.bar:set(if data.count then q.n / data.count else (q.ends - os.clock()) / data.time)
		local fast = data.kind == "lift"
		Around.fast:show(fast)
		if fast then
			Around.fast:setSize(Around.fast.size * (1 + 0.05 * math.sin(os.clock() * 14)))
		end
	elseif Around.running then
		Around.running = nil
		t.root:show(false)
		Around.fast:show(false)
	end

	-- one message at a time, never over a throw
	local m = Around.toast
	local quiet = Bus.mode == "fly" or Bus.mode == "result"
	if m then
		m.age += dt
		if m.age >= m.life then
			Around.toast = nil
			Around.toastLayer.gui.Enabled = false
		else
			local k = 0.7 + 0.3 * math.min(1, m.age / 0.16, (m.life - m.age) / 0.2)
			local y = if Bus.window then 27 elseif q then 186 elseif Bus.aiming then 34 else 60
			Around.toastEdge:move(640, y)
			Around.toastFace:move(640, y)
			Around.toastText:move(640, y)
			Around.toastEdge:resize((m.w + 8) * k, 50 * k)
			Around.toastFace:resize(m.w * k, 42 * k)
			Around.toastText:setTextSize(27 * k)
			Around.toastLayer.gui.Enabled = not quiet
		end
	elseif #Around.toasts > 0 and not quiet and Bus.ready then
		local n = table.remove(Around.toasts, 1)
		Around.toastText:setText(n.text)
		Around.toastText.inst.TextColor3 = TONES[n.tone] or TONES.plain
		Around.toast = { age = 0, life = 1.7 + #n.text * 0.03, w = Ui.unitWidth(n.text) * 27 + 46 }
	end
end

return Around
