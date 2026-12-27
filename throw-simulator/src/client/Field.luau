-- Things to walk up to: food that grows in the worlds, treasure chests, the animal challenges,
-- and the places whose button appears when you are close. Also lifting weights.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local UserInputService = game:GetService("UserInputService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("ThrowGame")
local Bus = require(shared:WaitForChild("Bus"))
local Data = require(shared:WaitForChild("Data"))
local Rules = require(shared:WaitForChild("Rules"))
local Layout = require(shared:WaitForChild("Layout"))
local Kit = require(shared:WaitForChild("Kit"))
local Foods = require(shared:WaitForChild("Foods"))
local Puppet = require(shared:WaitForChild("Puppet"))
local Stage = require(shared:WaitForChild("Stage"))
local Sounds = require(shared:WaitForChild("Sounds"))
local Scene = require(script.Parent:WaitForChild("Scene"))
local Bodies = require(script.Parent:WaitForChild("Bodies"))
local hex = Color3.fromHex
local V = Vector3.new
local ME = Players.LocalPlayer
local NEON = Enum.Material.Neon

local Field: any = { plants = {}, chests = {}, things = {}, flying = {}, clock = 0 }
local REGROW = 40

local function c(h: string): Color3
	return Kit.side(hex(h))
end
local function root(): any
	local rec = Bodies.all[ME]
	return rec and rec.root
end

---------------------------------------------------------------- food in the wild
local LEAVES = { "4CC822", "B8B43A", "5CB86A", "2FB84A", "3CA8D0", "A8DCF0", "5A3E78", "7CCB3C", "5A3CE0", "3E5A50", "6A3E86", "B8A4E8" }
local function plant(world: number, k: number): any
	local col = hex(LEAVES[world])
	local bush = Puppet.new("Plant", function(m)
		local S = Stage.new(m, CFrame.new(), 1)
		S:box(-2, 0, -2, 2, 0.8, 2, Kit.side(Kit.scale(col, 0.8)))
		S:box(-1.5, 0.8, -1.5, 1.5, 1.5, 1.5, Kit.side(col))
		for q = -1, 1, 2 do
			S:block(CFrame.new(q * 1.7, 1.2, q * 0.6) * CFrame.Angles(0, 0, -q * 0.5), V(1.3, 0.3, 0.9), Kit.side(Kit.scale(col, 1.12)))
			S:block(CFrame.new(-q * 0.6, 1.2, q * 1.7) * CFrame.Angles(q * 0.5, 0, 0), V(0.9, 0.3, 1.3), Kit.side(Kit.scale(col, 1.12)))
		end
	end)
	local at = Layout.PLANTS[world][k]
	bush:place(CFrame.new(at) * CFrame.Angles(0, k, 0))
	return { bush = bush, food = Foods.new(Data.FOODS[world + 1].id, nil), at = at, world = world, k = k, back = 0 }
end
-- Food picked up flies to you before it disappears.
local function gather(food: string, from: Vector3)
	table.insert(Field.flying, { puppet = Foods.new(food, Scene.root), from = from, t = 0 })
end
local function growing(dt: number, parts: any, cfs: any, me: Vector3?)
	local s = Bus.s
	local z = Workspace.CurrentCamera.CFrame.Z
	for i = 1, #Data.WORLDS do
		if math.abs(z - Layout.z(i, 200)) < 420 and not Field.plants[i] then
			Field.plants[i] = {}
			for k = 1, #Layout.PLANTS[i] do
				Field.plants[i][k] = plant(i, k)
			end
			return -- one world's plants in a frame are enough
		end
		for _, p in Field.plants[i] or {} do
			local on = Scene.near(p.at, 240)
			p.bush:show(if on then Scene.root else nil)
			local ripe = os.clock() >= p.back
			p.food:show(if on and ripe then Scene.root else nil)
			if on and ripe then
				local t = Field.clock + p.k
				p.food:place(CFrame.new(p.at + V(0, 1.7 + 0.3 * math.sin(t * 2.4), 0)) * CFrame.Angles(0, t * 1.2, 0), 1, parts, cfs)
				if me and s and i <= s.worlds and Bus.mode == "walk" then
					local reach = 4.6 * math.min(3.4, Rules.bonus(s).magnet)
					local off = p.at - V(me.X, me.Y - 3, me.Z)
					if off.Magnitude < reach and math.abs(off.Y) < 7 then
						if Rules.carried(s) >= Rules.bag(s) then
							if os.clock() - (Field.full or -9) > 5 then
								Field.full = os.clock()
								Bus.say("Your bag is full - sell or throw some food", "bad")
							end
						else
							p.back = os.clock() + REGROW
							Bus.tell("Pick", p.world, p.k)
							gather(Data.FOODS[p.world + 1].id, p.at + V(0, 2, 0))
							Sounds.play("count", 1.2)
						end
					end
				end
			end
		end
	end
end
local function flying(dt: number, parts: any, cfs: any, me: Vector3?)
	for i = #Field.flying, 1, -1 do
		local q = Field.flying[i]
		q.t += dt * 2.6
		if q.t >= 1 or not me then
			q.puppet:destroy()
			table.remove(Field.flying, i)
		else
			local p = q.from:Lerp(me, q.t * q.t) + V(0, math.sin(q.t * math.pi) * 3, 0)
			q.puppet:place(CFrame.new(p) * CFrame.Angles(0, q.t * 9, 0), 1 - 0.6 * q.t, parts, cfs)
		end
	end
end

---------------------------------------------------------------- treasure chests
local function chest(world: number): any
	local at = Layout.SITES[world].chest
	local gold, wood, dark = c("FFC428"), c("A85A2C"), c("7C3E1C")
	local cf = CFrame.lookAt(at, V(-2, at.Y, at.Z + 12))
	local base = Puppet.new("Chest", function(m)
		local S = Stage.new(m, CFrame.new(), 1)
		S:box(-3, 0, -2, 3, 2.4, 2, wood)
		for q = -1, 1, 2 do
			S:box(q * 2.7 - 0.4, -0.05, -2.15, q * 2.7 + 0.4, 2.45, 2.15, gold)
			S:box(q * 1.2 - 0.12, 0.1, -2.08, q * 1.2 + 0.12, 2.3, 2.08, dark)
		end
		S:box(-2.4, 2.1, -1.6, 2.4, 2.42, 1.6, hex("FFE45C"), NEON)
	end)
	-- the lid turns about its back edge, which is the model's origin
	local lid = Puppet.new("Lid", function(m)
		local S = Stage.new(m, CFrame.new(), 1)
		S:box(-3, 0, -4, 3, 1, 0, wood)
		S:box(-2.8, 1, -3.5, 2.8, 1.6, -0.5, wood)
		for q = -1, 1, 2 do
			S:box(q * 2.7 - 0.4, -0.05, -4.15, q * 2.7 + 0.4, 1.1, 0.15, gold)
			S:box(q * 2.6 - 0.36, 1, -3.6, q * 2.6 + 0.36, 1.75, -0.4, gold)
		end
		S:box(-0.6, -0.8, -4.35, 0.6, 0.7, -3.95, gold)
		S:box(-0.2, -0.4, -4.45, 0.2, 0.2, -4.2, dark)
	end)
	base:place(cf)
	return { base = base, lid = lid, cf = cf * CFrame.new(0, 2.4, 2), at = at, world = world, a = 0 }
end
function Field.chestReady(world: number): boolean
	return Bus.s ~= nil and Bus.s.chests[world] + Layout.CHEST_WAIT <= Bus.now()
end
local function chests(dt: number, parts: any, cfs: any)
	for i = 1, #Data.WORLDS do
		local at = Layout.SITES[i].chest
		local on = Scene.near(at, 260)
		local q = Field.chests[i]
		if on and not q then
			q = chest(i)
			Field.chests[i] = q
		end
		if q then
			q.base:show(if on then Scene.root else nil)
			q.lid:show(if on then Scene.root else nil)
			if on then
				local want = if Field.chestReady(i) then 0 else 1
				q.a += (want - q.a) * math.min(1, dt * 7)
				q.lid:place(q.cf * CFrame.Angles(q.a * 1.7, 0, 0), 1, parts, cfs)
			end
		end
	end
end

---------------------------------------------------------------- challenges
local THING: { [number]: any } = {}
THING[1] = function(S: any) -- acorn
	S:at(V(0, 0, 0), 1.2, 1.7, 1.2, c("C8803A"))
	S:at(V(0, 0.3, 0), 1.5, 1, 1.5, c("B8702E"))
	S:at(V(0, 1.6, 0), 1.9, 0.7, 1.9, c("7C4A22"))
	S:at(V(0, 2.3, 0), 0.3, 0.6, 0.3, c("5C3418"))
end
THING[8] = function(S: any) -- stone tablet
	S:box(-1, 0, -0.3, 1, 2.4, 0.3, c("C8C0A4"))
	S:box(-0.7, 2.4, -0.3, 0.7, 2.8, 0.3, c("C8C0A4"))
	for i = 0, 3 do
		S:box(-0.6 + (i % 2) * 0.2, 0.4 + i * 0.5, -0.38, 0.5 - (i % 3) * 0.2, 0.62 + i * 0.5, 0.38, hex("5CE8F0"), NEON)
	end
end
THING[10] = function(S: any) -- fuel rod
	S:post(V(0, 0, 0), 0.5, 1.5, c("5C6474"))
	S:post(V(0, 0.5, 0), 1.9, 1, hex("6CFF3A"), NEON)
	S:post(V(0, 2.4, 0), 0.5, 1.5, c("5C6474"))
	S:post(V(0, 1.2, 0), 0.4, 1.2, c("E8C022"))
end
local function clearThings()
	for _, q in Field.things do
		q.puppet:destroy()
	end
	table.clear(Field.things)
end
Bus.hear("Trial", function(what: string, world: number, value: any)
	local t = Data.TRIALS[world]
	if what == "start" then
		clearThings()
		Bus.trial = { world = world, ends = os.clock() + value, n = 0 }
		if t.kind == "collect" then
			for k, at in Layout.THINGS[world] do
				Field.things[k] = { puppet = Puppet.new("Thing", function(m) THING[world](Stage.new(m, CFrame.new(), 1)) end), at = at }
			end
		end
		Sounds.play("win", 1.3)
	elseif what == "count" and Bus.trial then
		Bus.trial.n = value
	elseif what == "won" or what == "lost" then
		clearThings()
		Bus.trial = nil
		if what == "won" then
			Sounds.play("win")
			Bus.fire("animal", value, t.title)
		else
			Sounds.play("no")
			Bus.say(t.title .. ": time is up, try again", "bad")
		end
	end
end)
local function trial(parts: any, cfs: any, me: Vector3?)
	local q = Bus.trial
	if not q or not me then
		return
	end
	local kind = Data.TRIALS[q.world].kind
	if kind == "collect" then
		for k, a in Field.things do
			local on = Scene.near(a.at, 300)
			a.puppet:show(if on and not a.got then Scene.root else nil)
			if on and not a.got then
				local t = Field.clock + k
				a.puppet:place(CFrame.new(a.at + V(0, 1.2 + 0.5 * math.sin(t * 3), 0)) * CFrame.Angles(0, t * 2.4, 0), 1.5, parts, cfs)
				if (a.at - V(me.X, me.Y - 3, me.Z)).Magnitude < 6.5 then
					a.got = true
					a.puppet:show(nil)
					Sounds.play("count", 1 + 0.06 * q.n)
					Bus.tell("Trial", "thing", k)
				end
			end
		end
	elseif kind == "climb" then
		local top = Layout.SITES[q.world].stand
		if (top + V(0, 3, 0) - me).Magnitude < 8 and os.clock() - (q.told or -9) > 0.7 then
			q.told = os.clock()
			Bus.tell("Trial", "top")
		end
	end
end

---------------------------------------------------------------- the first steps
-- A bouncing arrow over the place where the next of them is done.
local arrow: any = nil
local function goal(me: Vector3): Vector3?
	local q = Bus.s and Data.STEPS[Bus.s.step]
	if not q then
		return nil
	elseif q.id == "lift" then
		return if Layout.stationAt(me) == 1 then nil else Layout.STATIONS[1]
	elseif q.id == "grip" then
		return Layout.spot.workshop.at
	elseif q.id == "pick" then
		local best, near = nil, 1e9
		for _, p in Field.plants[1] or {} do
			local d = (p.at - me).Magnitude
			if os.clock() >= p.back and p.at.Y < 0 and d < near then
				best, near = p.at, d
			end
		end
		return best and best + V(0, 1.5, 0)
	end
	return if Layout.onPlatform(me) then nil else V(-2, 0, 5)
end
local function guide(parts: any, cfs: any, me: Vector3?)
	local at = me and Bus.mode == "walk" and not Bus.window and goal(me)
	if at and not arrow then
		arrow = Puppet.new("Arrow", function(m)
			local S = Stage.new(m, CFrame.new(), 1)
			local dark, gold = c("5A2E08"), hex("FFD226")
			for i, w in { 0.8, 2.2, 3.6, 5 } do
				S:box(-w / 2, (i - 1) * 0.8, -0.5, w / 2, i * 0.8, 0.5, c("FFC81E"))
				S:box(-w / 2 - 0.3, (i - 1) * 0.8 - 0.3, -0.4, w / 2 + 0.3, i * 0.8 + 0.3, 0.4, dark)
			end
			S:box(-1.1, 3.2, -0.5, 1.1, 5.6, 0.5, gold)
			S:box(-1.4, 3.2, -0.4, 1.4, 5.9, 0.4, dark)
		end)
	end
	if arrow then
		arrow:show(if at then Scene.root else nil)
		if at then
			local eye = Workspace.CurrentCamera.CFrame.Position
			-- higher and larger from afar, so nothing on the way hides it
			local far = (eye - at).Magnitude
			local p = at + V(0, 5.5 + far * 0.13 + (1 + far / 90) * math.abs(math.sin(Field.clock * 3.2)), 0)
			arrow:place(CFrame.lookAt(p, V(eye.X, p.Y, eye.Z)), 1 + math.min(far / 55, 3.4), parts, cfs)
		end
	end
end

---------------------------------------------------------------- places with a button
local function spots(me: Vector3?)
	local best, near = nil, 1e9
	if me and Bus.s and Bus.mode == "walk" and not Bus.aiming then
		for _, q in Layout.SPOTS do
			local d = (q.at - V(me.X, me.Y - 3, me.Z)).Magnitude
			if d < q.r and d < near then
				local show = true
				if q.kind == "gate" then
					show = q.world == Bus.s.worlds + 1
				elseif q.kind == "chest" then
					show = Field.chestReady(q.world)
				elseif q.kind == "trial" then
					show = Bus.trial == nil
				end
				if show and (not q.world or q.kind == "gate" or q.world <= Bus.s.worlds) then
					best, near = q, d
				end
			end
		end
	end
	if Bus.spot ~= best then
		Bus.spot = best
		Bus.fire("spot", best)
	end
end
function Field.use()
	local q = Bus.spot
	if not q or Field.using then
		return
	end
	Sounds.play("click")
	if q.kind == "window" then
		Bus.fire("window", q.window)
		return
	end
	Field.using = true
	local got = Bus.ask("Use", q.id)
	Field.using = false
	if type(got) == "string" then
		Bus.say(got, "plain")
	elseif type(got) == "table" then
		Bus.fire("coins", got.coins, got.lucky)
		Sounds.play("win", 1.2)
	elseif got == true and q.kind == "gate" then
		Sounds.play("win")
		Bus.say(Data.WORLDS[q.world].name .. " is open!", "good")
	end
end
Bus.on("use", Field.use)

---------------------------------------------------------------- lifting
function Field.canLift(): boolean
	local lifting = Bus.trial ~= nil and Data.TRIALS[Bus.trial.world].kind == "lift"
	return Bus.mode == "walk" and Bus.s ~= nil and (Bus.hold == "weight" or lifting) and not Bus.window
end
function Field.lift()
	local fast = Bus.trial ~= nil and Data.TRIALS[Bus.trial.world].kind == "lift"
	local now = os.clock()
	if not Field.canLift() or now - (Field.lifted or -9) < (if fast then 0.12 else Data.REP) then
		return
	end
	Field.lifted = now
	Bus.tell("Rep")
	Bodies.act(ME, "lift")
	Sounds.play("click", 0.7)
	if not fast then
		local me = root()
		local k = me and Layout.stationAt(me.Position)
		local st = k and Data.STATIONS[k]
		Bus.fire("rep", Rules.gain(Bus.s, if st and Bus.s.strength >= st.need then st.times else 1), k)
	else
		Bus.fire("rep", 0)
	end
end
-- pressing lifts once; holding keeps on lifting, except in a challenge, where every lift counts
local pressing: { [any]: boolean } = {}
UserInputService.InputBegan:Connect(function(input: any, used: boolean)
	local kind = input.UserInputType
	if used or Bus.window then
		return
	end
	if input.KeyCode == Enum.KeyCode.E or input.KeyCode == Enum.KeyCode.ButtonX then
		if Bus.spot then
			Field.use()
			return
		end
	elseif kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch and input.KeyCode ~= Enum.KeyCode.ButtonR2 then
		return
	end
	if Field.canLift() then
		pressing[input] = true
		Field.lift()
	end
end)
UserInputService.InputEnded:Connect(function(input: any)
	pressing[input] = nil
end)

---------------------------------------------------------------- every frame
function Field.step(dt: number)
	if not Bus.ready then
		return
	end
	Field.clock += dt
	local r = root()
	local me = if r then r.Position else nil
	local parts, cfs = {}, {}
	growing(dt, parts, cfs, me)
	flying(dt, parts, cfs, me)
	chests(dt, parts, cfs)
	trial(parts, cfs, me)
	guide(parts, cfs, me)
	spots(me)
	if next(pressing) and Bus.trial == nil then
		Field.lift()
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

return Field
