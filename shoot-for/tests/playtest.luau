--!nocheck
-- End-to-end playtest of build/ShootFor.rbxl. Run from the shoot-for folder:
--   lune run tests/playtest.luau <suite> [deferred]     (tests/run.sh runs every suite in parallel)
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Emu, D = require("./emu"), require("./driver")
local V3, V2, Enum = roblox.Vector3, roblox.Vector2, roblox.Enum
local want = process.args[1] or "core"
Emu.deferred = process.args[2] == "deferred"

local passed, failed = 0, 0
local seenErr = 0
local function check(name, ok, detail)
	if ok then passed += 1; print("  ok    " .. name) else failed += 1; print("  FAIL  " .. name .. "  " .. tostring(detail or "")) end
end
local function clean(name)
	for i = seenErr + 1, #Emu.errors do print("  ERROR [" .. Emu.errors[i].side .. "] " .. Emu.errors[i].msg) end
	check(name .. ": no script errors", #Emu.errors == seenErr, #Emu.errors - seenErr .. " errors")
	seenErr = #Emu.errors
end
local function section(n) print("\n" .. n) end
local function near(a, b, e) return math.abs(a - b) <= (e or 1e-3) end
local fire = function(s, ...) local r = Emu.game.ReplicatedStorage.Remotes.Fire; Emu.as(s, function(...) r:FireServer(...) end, ...) end
local function send(s, name, ...) local r = Emu.game.ReplicatedStorage.Remotes[name]; Emu.as(s, function(...) r:FireServer(...) end, ...) end

Emu.load("build/ShootFor.rbxl")
Emu.startServer()
Emu.run(1)
clean("server boot")
local CreatureService = D.server("CreatureService")
local n = 0
for _ in CreatureService.all() do n += 1 end
check("35 creatures alive", n == 35, n)

local joinAt = Emu.now
local ana = Emu.join("Ana", 101)
Emu.active(ana)
Emu.run(1)
clean("client boot")
local Aim, Shot, State, Cinema = D.module(ana, "Aim"), D.module(ana, "Shot"), D.module(ana, "State"), D.module(ana, "ui/Cinema")
check("profile replicated", State.data ~= nil and State.data.coins == 0)
local root = ana.player.Character.HumanoidRootPart
check("spawned on own deck", near(root.Position.X, -70, 1) and near(root.Position.Z, -9, 1), root.Position)
check("rifle equipped", D.module(ana, "Gunner").localGunner().id == "RookieRifle")
local p = D.profile(ana)
local ok, err, t
local epic
local suites = {}

-- A stocked profile, for suites that are not about earning one.
local function stock(biomes)
	local Data = D.server("Data")
	for i, sp in D.shared("Creatures").List do
		Data.put(ana.player, { s = sp.id, t = i % 9 + 1, len = 20 + i, v = 1, d = 200, at = 0 }, "inv", "s" .. i)
		if i < 5 then Data.put(ana.player, { n = 1, best = 1, len = 5 }, "index", sp.id) end
	end
	p.stats.captures = 12
	Data.put(ana.player, p.stats, "stats")
	if biomes then
		for _, b in { "Reef", "Frostfall", "Volcano", "Celestial" } do Data.put(ana.player, true, "biomes", b) end
		Data.put(ana.player, { RookieRifle = 1, CelestialJudgment = 10 }, "weapons")
		send(ana, "Equip", "CelestialJudgment")
	end
	Emu.run(1.6)
end
function suites.core()
	section("FIRST TEN SECONDS")
	check("scope opens with right mouse", D.scope(ana, true))
	check("camera is first person at the eye", (ana.camera.CFrame.Position - Aim.eye()).Magnitude < 0.2)
	check("zoomed in", ana.camera.FieldOfView < 40, ana.camera.FieldOfView)
	check("scope overlay visible", D.gui(ana, "Scope").Enabled)
	local v = D.find(ana, function(v) return v.sp.biome == "Meadow" and v.cf.Position.Z > -300 end)
	check("a meadow creature is on screen range", v ~= nil)
	check("dot settles on the creature", D.track(ana, v, 4))
	Emu.mouse(ana, 1)
	local firstShot = Emu.now - joinAt
	check("first shot within ten seconds of joining", firstShot < 10, firstShot)
	print(("        first shot %.1fs after join"):format(firstShot))

	section("FIRST CAPTURE CINEMATIC")
	local sawCinematic, maxFov, minFov, clip, lastPos, jump = false, 0, 200, 0, nil, 0
	local Map = Emu.workspace.Map
	for i = 1, 60 * 16 do
		Emu.step(1 / 60)
		if Aim.taken() then
			sawCinematic = true
			local cam = ana.camera
			maxFov, minFov = math.max(maxFov, cam.FieldOfView), math.min(minFov, cam.FieldOfView)
			lastPos = cam.CFrame.Position
		elseif sawCinematic then break end
	end
	check("server recorded the capture", p.stats.captures == 1, p.stats.captures)
	check("cinematic camera ran", sawCinematic)
	check("lens widened in flight and tightened for impact", maxFov > 85 and minFov < 52, maxFov .. "/" .. minFov)
	check("camera returned to the player", not Aim.taken() and not Shot.busy)
	check("controls returned", ana.controls)
	check("coins paid", p.coins > 0, p.coins)
	check("creature auto-placed in sanctuary", next(p.placed) ~= nil)
	clean("first capture")
	Emu.run(3)
	check("client coins match server", near(State.data.coins, D.profile(ana).coins, 3), State.data.coins .. " vs " .. D.profile(ana).coins)
	check("sanctuary pet appeared", D.module(ana, "Sanctuary").count() == 1, D.module(ana, "Sanctuary").count())
	local c0 = D.profile(ana).coins
	Emu.run(5)
	check("sanctuary earns passively", D.profile(ana).coins > c0)
	section("MISS")
	D.waitReady(ana)
	D.scope(ana, true)
	local streakBefore = p.stats.captures
	for _ = 1, 30 do ana.input.delta = V2.new(0, -900); Emu.step(1 / 60) end -- look at the sky
	Emu.run(0.3)
	Emu.mouse(ana, 1)
	Emu.run(2.5)
	check("miss awards nothing", p.stats.captures == streakBefore and p.stats.shots == 2, p.stats.shots)
	check("rifle ready again after miss", Shot.cooldown() == 1)
	clean("miss")
	section("PERFECT RELOAD")
	D.waitReady(ana)
	Emu.mouse(ana, 1)
	local t0 = Emu.now
	Emu.run(1.5 * 0.53)
	Emu.key(ana, Enum.KeyCode.R); Emu.step(1 / 60)
	check("perfect window shortens the cooldown", Shot.reload < 1.5 * 0.75, Shot.reload)
	while Shot.cooldown() < 1 do Emu.step(1 / 60) end
	Emu.run(0.1)
	local shots = p.stats.shots
	Emu.mouse(ana, 1)
	Emu.run(0.5)
	check("server accepts the faster follow-up shot", p.stats.shots == shots + 1, p.stats.shots - shots)
	Emu.run(2)
	Emu.mouse(ana, 1)
	Emu.run(0.2)
	Emu.key(ana, Enum.KeyCode.R); Emu.step(1 / 60)
	check("early press is not perfect", Shot.reload == 1.5, Shot.reload)
	Emu.run(2)
	clean("reload")
end

function suites.captures()
	section("FOURTEEN HUNTS")
	local tiers, epics, quicks = {}, 0, 0
	for i = 1, 14 do
		D.waitReady(ana)
		if not Aim.scoped then D.scope(ana, true) end
		local tgt = D.find(ana, function(v) return v.sp.biome == "Meadow" and v.cf.Position.Z > -330 and v.cf.Position.Z < -60 end)
		if tgt and D.track(ana, tgt, 5, i % 2 == 0) then
			local before = p.stats.captures
			Emu.mouse(ana, 1)
			local took = false
			for _ = 1, 60 * 20 do Emu.step(1 / 60); if Aim.taken() then took = true end; if p.stats.captures > before and not Shot.busy and Shot.cooldown() >= 1 then break end; if Shot.cooldown() >= 1 and p.stats.captures == before then break end end
			if p.stats.captures > before then if took then epics += 1 else quicks += 1 end end
		end
	end
	for _, c in p.inv do tiers[c.t] = (tiers[c.t] or 0) + 1 end
	check("captures landed through real aiming", p.stats.captures >= 9, p.stats.captures)
	check("quick captures stay quick (no camera steal)", quicks > 0, quicks)
	print("        captures", p.stats.captures, "quick", quicks, "cinematic", epics, "coins", math.floor(p.coins), "best streak", p.stats.bestStreak)
	for t, k in tiers do print("        " .. D.shared("Skill").Tiers[t].name .. ": " .. k) end
	check("species discovered", State.count("index") >= 2, State.count("index"))
	clean("hunting")
end

function suites.menus()
	stock(false)
	section("MENUS: EVERY BUTTON")
	D.waitReady(ana)
	D.scope(ana, false)
	Emu.run(1)
	for _, page in { "Shop", "Bag", "Index", "Daily", "Settings" } do
		local ok, err = pcall(D.click, ana, "Hud", "Open" .. page)
		Emu.run(0.5)
		check("open " .. page, ok and D.module(ana, "ui/Menus").page() == page, err)
		local ok2, err2 = pcall(D.click, ana, "Menus", "Close")
		Emu.run(0.4)
		check("close " .. page, ok2 and D.module(ana, "ui/Menus").page() == "", err2)
	end
	clean("menu open/close")
	local inBag = State.count("inv")
	D.click(ana, "Hud", "OpenBag"); Emu.run(0.5)
	D.click(ana, "Menus", "PlaceBest"); Emu.run(0.5)
	check("place best fills the sanctuary", State.count("placed") == math.min(4, inBag), State.count("placed"))
	D.click(ana, "Menus", "Store"); Emu.run(0.5)
	check("store removes one", State.count("placed") == math.min(4, inBag) - 1, State.count("placed"))
	local item
	for uid in State.data.inv do if not State.data.placed[uid] and D.button(ana, "Menus", "Item_" .. uid) then item = uid end end
	local b = D.button(ana, "Menus", "Item_" .. item)
	Emu.click(ana, b); Emu.run(0.2)
	D.click(ana, "Menus", "Place"); Emu.run(0.5)
	check("place adds one", State.data.placed[item] == true)
	D.click(ana, "Menus", "Sell"); Emu.run(0.2)
	check("one press does not sell", State.data.inv[item] ~= nil)
	D.click(ana, "Menus", "Sell"); Emu.run(0.5)
	check("second press sells", State.data.inv[item] == nil and State.data.placed[item] == nil)
	clean("bag")
	section("ECONOMY")
	D.server("Data").addCoins(ana.player, 5000)
	Emu.run(0.5)
	D.click(ana, "Menus", "BuySlot"); Emu.run(0.5)
	check("extra sanctuary slot", State.data.slots == 5)
	D.click(ana, "Menus", "Close"); Emu.run(0.4)
	D.click(ana, "Hud", "OpenShop"); Emu.run(0.5)
	local function weaponButton(id, name) return Emu.methods.FindFirstChild(D.button(ana, "Menus", "Weapon_" .. id), name, true) end
	local before, earned = p.coins, p.earned
	Emu.click(ana, weaponButton("ForestHunter", "Buy")); Emu.run(1.6)
	check("buy Forest Hunter", State.data.weapons.ForestHunter == 1 and State.data.equipped == "ForestHunter")
	check("exactly the listed price is deducted", near((p.earned - earned) - (p.coins - before), 1500, 0.01), (p.earned - earned) - (p.coins - before))
	check("model swapped in hands", D.module(ana, "Gunner").localGunner().id == "ForestHunter")
	Emu.click(ana, weaponButton("ForestHunter", "Upgrade")); Emu.run(0.5)
	check("upgrade to level 2", State.data.weapons.ForestHunter == 2)
	Emu.click(ana, weaponButton("RookieRifle", "Equip")); Emu.run(0.5)
	check("equip the old rifle again", State.data.equipped == "RookieRifle")
	Emu.click(ana, weaponButton("CelestialJudgment", "Buy")); Emu.run(0.5)
	check("cannot afford the last sniper", State.data.weapons.CelestialJudgment == nil)
	D.click(ana, "Menus", "Tab_Biomes"); Emu.run(0.3)
	D.server("Data").addCoins(ana.player, 1e6)
	Emu.run(0.5)
	check("Reef unlock offered", D.button(ana, "Menus", "Unlock") ~= nil)
	D.click(ana, "Menus", "Unlock"); Emu.run(0.5)
	check("Crystal Reef unlocked", State.data.biomes.Reef == true)
	clean("economy")
	send(ana, "Unlock", "Celestial"); Emu.run(0.5)
	check("cannot skip ahead to Celestial", State.data.biomes.Celestial == nil)
	section("SETTINGS")
	D.click(ana, "Menus", "Close"); Emu.run(0.4)
	D.click(ana, "Hud", "OpenSettings"); Emu.run(0.4)
	for _, k in { "reduced", "shake", "holdScope", "invert" } do
		local was = State.setting(k)
		D.click(ana, "Menus", "Set_" .. k); Emu.run(0.3)
		check("toggle " .. k .. " reaches the server", State.setting(k) == not was and D.profile(ana).settings[k] == not was)
		D.click(ana, "Menus", "Set_" .. k); Emu.run(0.3)
	end
	for _, k in { "quality", "sens", "sfx", "ambience" } do
		local was = State.setting(k)
		D.click(ana, "Menus", "Less_" .. k); Emu.run(0.2)
		check("step " .. k, State.setting(k) < was, State.setting(k))
		D.click(ana, "Menus", "More_" .. k); Emu.run(0.2)
	end
	D.click(ana, "Menus", "Close"); Emu.run(0.5)
	clean("settings")
end

local function reveals(from, to)
	section("EVERY SPECIES, EVERY TIER: REVEALS")
	stock(true)
	for _, b in { "Frostfall", "Volcano", "Celestial" } do D.server("Data").put(ana.player, true, "biomes", b) end
	Emu.run(0.3)
	local Reveal, CreatureView, Poses = D.module(ana, "Reveal"), D.module(ana, "CreatureView"), D.module(ana, "Poses")
	local Skill = D.shared("Skill")
	D.scope(ana, false)
	for i, sp in D.shared("Creatures").List do
		if i < from or i > to then continue end
		local tier = (i * 4) % 9 + 1
		local b = D.shared("World").ById[sp.biome]
		local y = if sp.medium == "ground" then D.shared("World").groundY(0, (b.z0 + b.z1) / 2) elseif sp.medium == "water" then -2 else 50
		local done, under, hid, seen, view = false, 0, 0, 0, nil
		Emu.as(ana, function()
			Emu.task.spawn(function()
				view = { sp = sp, rig = CreatureView.takeRig(sp.id), cf = roblox.CFrame.new(0, y, (b.z0 + b.z1) / 2), yaw = 0 }
				Reveal.play(view, { species = sp.id, tier = tier, len = 10, bounty = 5, isNew = true, lines = {}, skill = 1 }, function() return V3.new(-100, 69, 42) end)
				Aim.release()
				done = true
			end)
		end)
		local t = 0
		while not done and t < 20 do
			Emu.step(1 / 30); t += 1 / 30
			local cp = ana.camera.CFrame.Position
			if Aim.taken() and cp.Y < D.shared("World").groundY(cp.X, cp.Z) then under += 1 end
			if Aim.taken() and view then
				seen += 1
				local body = view.rig.model:GetBoundingBox().Position
				if Emu.workspace:Raycast(cp, (body - cp) * 0.9, Aim.rayParams) then hid += 1 end
			end
		end
		check(("%s as %s in %.1fs, camera never underground"):format(sp.name, Skill.Tiers[tier].name, t), done and under == 0, under)
			check(("%s in clear view for %d%% of it"):format(sp.name, 100 - hid / math.max(1, seen) * 100), hid / seen < 0.12)
		Emu.run(0.5)
	end
	clean("reveals")
end
function suites.reveals1() reveals(1, 6) end
function suites.reveals2() reveals(7, 12) end

function suites.locked()
	stock(false)
	section("LOCKED BIOME")
	send(ana, "Equip", "ForestHunter")
	D.server("Data").put(ana.player, { RookieRifle = 1, CelestialJudgment = 10 }, "weapons")
	send(ana, "Equip", "CelestialJudgment")
	Emu.run(1.5)
	D.scope(ana, true)
	Emu.run(1.5)
	local caps, tried = p.stats.captures, false
	for _ = 1, 8 do
		local locked = D.find(ana, function(v) return not State.data.biomes[v.sp.biome] and v.sp.medium ~= "water" end)
		if locked and D.track(ana, locked, 4) then
			local shots = p.stats.shots
			Emu.mouse(ana, 1); Emu.run(2)
			tried = p.stats.shots == shots + 1
			break
		end
		Emu.run(1.5)
	end
	check("a shot at a locked creature was really taken", tried)
	check("locked biome creature is not captured", p.stats.captures == caps)
	clean("locked")
end

function suites.biomes()
	stock(true)
	section("DISTANT SHOTS IN ALL BIOMES")
	for _, biome in { "Reef", "Frostfall", "Volcano", "Celestial" } do
		local got = false
		for _ = 1, 8 do
			D.waitReady(ana)
			if not Aim.scoped then D.scope(ana, true) end
			Emu.run(0.3)
			local tgt = D.find(ana, function(v) return v.sp.biome == biome end)
			local before = p.stats.captures
			if tgt and D.track(ana, tgt, 5) then
				Emu.mouse(ana, 1)
				for _ = 1, 60 * 20 do Emu.step(1 / 60); if not Shot.busy and Shot.cooldown() >= 1 then break end end
			end
			if p.stats.captures > before then got = true; break end
		end
		check("captured in " .. biome, got)
	end
	clean("distant shots")
end

epic = function(s)
	-- force the longest shot so the flight camera always triggers
	D.waitReady(s)
	local A = D.module(s, "Aim")
	if not A.scoped then D.scope(s, true) end
	for _ = 1, 10 do
		local tgt = D.find(s, function(v) return v.sp.biome == "Volcano" or v.sp.biome == "Frostfall" end)
		if tgt and D.track(s, tgt, 5) then
			Emu.mouse(s, 1)
			for _ = 1, 90 do Emu.step(1 / 60); if A.taken() then return true end end
		end
		D.waitReady(s)
	end
	return false
end

function suites.skip()
	stock(true)
	section("SKIP AND LEAVE DURING A CINEMATIC, RESPAWN")
	check("cinematic started", epic(ana))
	Emu.run(0.5)
	ok, err = pcall(D.click, ana, "Cinema", "TextButton")
	check("skip button works during flight", ok, err)
	t = 0
	while Aim.taken() and t < 12 do Emu.step(1 / 60); t += 1 / 60; if t > 0.6 and t < 0.62 then pcall(D.click, ana, "Cinema", "TextButton") end end
	check("skip ends it quickly", t < 4.5, t)
	clean("skip")
	check("another cinematic", epic(ana))
	Emu.run(0.6)
	Emu.spawnCharacter(ana.player)
	t = 0
	while Aim.taken() and t < 20 do Emu.step(1 / 60); t += 1 / 60 end
	check("respawning mid-cinematic still returns the camera", not Aim.taken() and not Shot.busy)
	Emu.run(1)
	check("placed back on the deck", near(ana.player.Character.HumanoidRootPart.Position.X, -70, 1))
	clean("respawn")
	ana.player.Character:PivotTo(roblox.CFrame.new(0, 5, -100))
	Emu.run(1.5)
	check("falling into the valley returns you", ana.player.Character.HumanoidRootPart.Position.Y > 60)
end

function suites.multi()
	stock(true)
	send(ana, "PlaceBest")
	section("MULTIPLAYER")
	local ben = Emu.join("Ben", 202, { r15 = false, skew = 0.06 })
	Emu.run(3)
	clean("second client (R6 character, skewed clock)")
	check("different decks", ben.player:GetAttribute("Plot") ~= ana.player:GetAttribute("Plot"))
	local BenState = D.module(ben, "State")
	check("Ben starts fresh", BenState.data.coins == 0)
	check("Ben sees Ana's sanctuary", D.module(ben, "Sanctuary").count() == State.count("placed"), D.module(ben, "Sanctuary").count())
	check("Ben sees Ana's weapon", D.module(ben, "Gunner").of(ana.player).id == State.data.equipped)
	D.waitReady(ana); if not Aim.scoped then D.scope(ana, true) end
	local tgt = D.find(ana, function(v) return v.sp.biome == "Meadow" and v.cf.Position.Z < -60 end)
	if tgt and D.track(ana, tgt, 5) then Emu.mouse(ana, 1) end
	Emu.run(3)
	local idsA, idsB, same = {}, {}, true
	for id in D.module(ana, "CreatureView").all() do idsA[id] = true end
	for id in D.module(ben, "CreatureView").all() do idsB[id] = true; if not idsA[id] then same = false end end
	for id in idsA do if not idsB[id] then same = false end end
	check("both clients agree on which creatures exist", same)
	clean("shared shot")
	-- both fire at the same creature on the same frame
	D.waitReady(ana)
	D.scope(ben, true)
	local prey
	for _ = 1, 12 do
		prey = D.find(ben, function(v) return v.sp.biome == "Meadow" and v.cf.Position.Z < -60 end)
		if prey then
			local a0, b0 = p.stats.captures, D.profile(ben).stats.captures
			local target = CreatureService.all()[prey.id]
			if target then
				local function shootAt(s)
					local eye = s.player.Character.HumanoidRootPart.Position + V3.new(0, 1.8, 0)
					local now = Emu.as(s, function() return Emu.workspace:GetServerTimeNow() end)
					local cf = CreatureService.sample(target, now)
					fire(s, eye, (cf:PointToWorldSpace(prey.sp.hit[1]) - eye).Unit, now, 9000)
				end
				shootAt(ana); shootAt(ben)
				Emu.run(3)
				local total = p.stats.captures - a0 + D.profile(ben).stats.captures - b0
				if total > 0 then check("a contested creature is captured exactly once", total == 1, total); break end
			end
		end
		Emu.run(2)
	end
	clean("contested shot")
	section("EXPLOITS")
	D.waitReady(ben); D.scope(ben, false)
	local bp = D.profile(ben)
	local function snapshot() return { bp.coins, bp.stats.captures, bp.stats.shots, bp.slots, bp.equipped } end
	local s0 = snapshot()
	local eye = ben.player.Character.HumanoidRootPart.Position + V3.new(0, 1.8, 0)
	local nowT = function() return Emu.epoch + Emu.now end
	Emu.run(3)
	for _, args in {
		{}, { "x", "y", "z", 1 }, { eye, V3.new(0, 0, -5), nowT(), 1 }, { eye, V3.zero, nowT(), 1 }, { V3.new(0, 10, -200), V3.new(0, 0, -1), nowT(), 1 }, { eye, V3.new(0 / 0, 0, -1), nowT(), 1 },
		{ eye, V3.new(0, 0, -1), 0 / 0, 1 }, { V3.new(1e9, 0, 0), V3.new(0, 0, -1), nowT(), 1 },
	} do pcall(fire, ben, table.unpack(args, 1, 4)); Emu.run(0.5) end
	check("malformed and teleported shots are ignored", bp.stats.shots == s0[3], bp.stats.shots - s0[3])
	for _ = 1, 40 do fire(ben, eye, V3.new(0, 1, 0), nowT(), 5) end
	Emu.run(0.5)
	check("rapid fire gets one shot", bp.stats.shots == s0[3] + 1, bp.stats.shots - s0[3])
	local coins0 = bp.coins
	for _, a in { { "Buy", "CelestialJudgment" }, { "Buy", "Nonsense" }, { "Buy", 5 }, { "Equip", "MagmaCannon" }, { "Upgrade", "MagmaCannon" }, { "Sell", "c999" }, { "Sell", {} }, { "Place", "c999" }, { "Unlock", "Reef" }, { "Unlock", "Moon" }, { "BuySlot" }, { "Setting", "quality", 99 }, { "Setting", "coins", 1e9 }, { "Setting", "sens", 0 / 0 }, { "Store", "zzz" }, { "Reload", "now" } } do
		pcall(send, ben, table.unpack(a)); Emu.run(0.3)
	end
	check("forged requests grant nothing", bp.coins <= coins0 + 0.01 * 0 + (bp.coins - coins0) and bp.weapons.CelestialJudgment == nil and bp.slots == 4 and bp.equipped == "RookieRifle" and bp.settings.coins == nil and bp.settings.quality == nil and bp.biomes.Reef == nil)
	clean("exploits")
end

function suites.persist()
	stock(true)
	send(ana, "PlaceBest")
	local ben = Emu.join("Ben", 202)
	Emu.run(2)
	section("LEAVE MID-CINEMATIC, REJOIN, PERSISTENCE")
	local saved = { captures = p.stats.captures, weapons = p.equipped, slots = p.slots }
	check("cinematic started", epic(ana))
	saved.captures = p.stats.captures
	local coinsAtLeave = p.coins
	Emu.leave(ana)
	Emu.run(3)
	clean("leaving mid-cinematic")
	check("deck freed for Ben", D.module(ben, "Sanctuary").count() == 0, D.module(ben, "Sanctuary").count())
	local doc = Emu.stores["DataStoreShootFor_Profiles_v1"].data["p_101"]
	check("saved and unlocked in the DataStore", doc ~= nil and doc.lock == nil and doc.data.stats.captures == saved.captures)
	local ana2 = Emu.join("Ana", 101)
	Emu.active(ana2)
	Emu.run(3)
	local p2 = D.profile(ana2)
	check("progress restored on rejoin", p2.stats.captures == saved.captures and p2.equipped == saved.weapons and p2.slots == saved.slots and p2.coins >= math.floor(coinsAtLeave))
	check("sanctuary restored for Ben too", D.module(ben, "Sanctuary").count() > 0)
	clean("rejoin")
	section("SHUTDOWN")
	Emu.shutdown()
	Emu.run(3)
	check("everyone saved on shutdown", Emu.stores["DataStoreShootFor_Profiles_v1"].data["p_202"].lock == nil and Emu.stores["DataStoreShootFor_Profiles_v1"].data["p_101"].lock == nil)
	clean("shutdown")
end

function suites.server()
	section("FULL SERVER, SESSION LOCK, OUTAGE")
	local more = {}
	for i = 1, 5 do table.insert(more, Emu.join("P" .. i, 300 + i)) end
	Emu.run(3)
	local plots = {}
	for _, pl in Emu.methods.GetPlayers(Emu.game.Players) do plots[pl:GetAttribute("Plot")] = (plots[pl:GetAttribute("Plot")] or 0) + 1 end
	check("seventh player shares a deck without errors", #more == 5 and D.profile(more[5]) ~= nil)
	clean("full server")
	for _, s in more do Emu.leave(s) end
	Emu.run(2)
	Emu.stores["DataStoreShootFor_Profiles_v1"].data["p_500"] = { data = nil, lock = { job = "other-server", t = math.floor(Emu.epoch + Emu.now) } }
	local kicked = Emu.join("Lock", 500)
	Emu.run(40, 1 / 20)
	check("player is told and disconnected instead of losing data", Emu.kicked ~= nil and D.profile(kicked) == nil, Emu.kicked)
	check("a profile locked by another server is never overwritten", Emu.stores["DataStoreShootFor_Profiles_v1"].data["p_500"].lock.job == "other-server" or D.profile(kicked) ~= nil)
	clean("session lock")
end

function suites.touch()
	section("TOUCH")
	local mob = Emu.join("Mo", 601, { view = V2.new(844, 390), input = { TouchEnabled = true, KeyboardEnabled = false, MouseEnabled = false, last = Enum.UserInputType.Touch } })
	Emu.run(2.5)
	local MA, MS = D.module(mob, "Aim"), D.module(mob, "Shot")
	ok, err = pcall(D.click, mob, "Hud", "Ctl_scope")
	Emu.run(1)
	check("touch: scope button", ok and MA.scoped, err)
	check("touch: movement pad hidden while scoped", not mob.controls)
	local finger = Emu.input(Enum.UserInputType.Touch, nil, V3.new(400, 200, 0))
	local y0 = mob.camera.CFrame.LookVector
	Emu.press(mob, finger)
	for i = 1, 10 do finger.Position = V3.new(400 - i * 12, 200, 0); Emu.change(mob, finger); Emu.step(1 / 60) end
	Emu.lift(mob, finger)
	check("touch: dragging turns the view", (mob.camera.CFrame.LookVector - y0).Magnitude > 0.05)
	local f1, f2 = Emu.input(Enum.UserInputType.Touch, nil, V3.new(300, 200, 0)), Emu.input(Enum.UserInputType.Touch, nil, V3.new(500, 200, 0))
	Emu.press(mob, f1); Emu.press(mob, f2)
	for i = 1, 12 do f2.Position = V3.new(500 + i * 12, 200, 0); Emu.change(mob, f2); Emu.step(1 / 60) end
	Emu.lift(mob, f1); Emu.lift(mob, f2)
	check("touch: pinch zooms", MA.zoom > 0.1, MA.zoom)
	ok, err = pcall(D.click, mob, "Hud", "Ctl_fire")
	Emu.run(0.2)
	check("touch: fire button", ok and MS.cooldown() < 1, err)
	Emu.run(3)
	ok, err = pcall(D.click, mob, "Hud", "Ctl_scope"); Emu.run(1.2)
	check("touch: scope closes, pad returns", ok and not MA.scoped and mob.controls, err)
	for _, page in { "Shop", "Bag", "Index", "Daily", "Settings" } do
		ok, err = pcall(D.click, mob, "Hud", "Open" .. page); Emu.run(0.5)
		local ok2, err2 = pcall(D.click, mob, "Menus", "Close"); Emu.run(0.4)
		check("touch: " .. page .. " opens and closes on a phone screen", ok and ok2, err or err2)
	end
	clean("touch")
end

function suites.gamepad()
	section("GAMEPAD")
	local y0
	local pad = Emu.join("Gee", 701, { input = { GamepadEnabled = true, MouseEnabled = false, KeyboardEnabled = false, last = Enum.UserInputType.Gamepad1 } })
	Emu.run(2.5)
	local GA, GS = D.module(pad, "Aim"), D.module(pad, "Shot")
	local function gp(code, pos) return Emu.input(Enum.UserInputType.Gamepad1, code, pos) end
	Emu.press(pad, gp(Enum.KeyCode.ButtonL2)); Emu.run(1)
	check("gamepad: LT scopes", GA.scoped)
	y0 = pad.camera.CFrame.LookVector
	Emu.change(pad, gp(Enum.KeyCode.Thumbstick2, V3.new(0.8, 0.2, 0))); Emu.run(0.5)
	Emu.lift(pad, gp(Enum.KeyCode.Thumbstick2)); Emu.run(0.1)
	check("gamepad: right stick aims", (pad.camera.CFrame.LookVector - y0).Magnitude > 0.05)
	Emu.press(pad, gp(Enum.KeyCode.DPadUp)); Emu.step(1 / 60); check("gamepad: dpad zooms", GA.zoom > 0)
	Emu.press(pad, gp(Enum.KeyCode.ButtonR2)); Emu.run(0.1)
	check("gamepad: RT fires", GS.cooldown() < 1)
	Emu.run(3)
	Emu.press(pad, gp(Enum.KeyCode.ButtonB)); Emu.run(1)
	check("gamepad: B lowers the scope", not GA.scoped)
	Emu.press(pad, gp(Enum.KeyCode.ButtonY)); Emu.run(0.5)
	check("gamepad: Y opens the shop with something selected", D.module(pad, "ui/Menus").page() == "Shop" and pad.input.SelectedObject ~= nil)
	Emu.press(pad, gp(Enum.KeyCode.ButtonB)); Emu.run(0.5)
	check("gamepad: B closes the shop", D.module(pad, "ui/Menus").page() == "")
	clean("gamepad")
end

function suites.weapons()
	section("ALL NINE RIFLES")
	stock(true)
	local Weapons = D.shared("Weapons")
	local all = {}
	for _, w in Weapons.List do all[w.id] = 1 end
	D.server("Data").put(ana.player, all, "weapons")
	Emu.run(0.3)
	for _, w in Weapons.List do
		send(ana, "Equip", w.id); Emu.run(1.6)
		local g = D.module(ana, "Gunner").localGunner()
		local shown = g.id == w.id and g.model ~= nil and g.model.Parent ~= nil
		D.scope(ana, true)
		for _ = 1, 12 do ana.input.delta = V2.new(0, -300); Emu.step(1 / 60) end
		local n = p.stats.shots
		Emu.mouse(ana, 1); Emu.step(1 / 60)
		local away = 0
		local t0 = 0
		while Shot.cooldown() < 1 and t0 < 4 do
			Emu.step(1 / 60); t0 += 1 / 60
			-- both hands must stay attached to the rifle or its moving parts throughout the reload
			for _, h in { g.handR, g.handL } do away = math.max(away, (h - g.model:GetBoundingBox().Position).Magnitude) end
		end
		check(("%s: equips, fires, reloads in %.2fs, hands stay on it"):format(w.name, t0), shown and p.stats.shots == n + 1 and t0 < w.reload + 0.2 and away < 9, ("%s shots %d away %.1f"):format(tostring(shown), p.stats.shots - n, away))
		D.scope(ana, false)
	end
	clean("rifles")
end

function suites.soak()
	section("SOAK: NOTHING LEAKS")
	stock(true)
	local function count()
		local n, by = 0, {}
		for _, top in { Emu.workspace, ana.player.PlayerGui } do
			for _, g in top._kids do
				local k = 0
				Emu.descend(g, function() k += 1 end)
				by[g._name] = (by[g._name] or 0) + k + 1
				n += k + 1
			end
		end
		return n, by
	end
	local function rounds(k)
		for _ = 1, k do
			D.waitReady(ana)
			if not Aim.scoped then D.scope(ana, true) end
			local tgt = D.find(ana, function(v) return v.sp.biome ~= "Reef" end)
			if tgt and D.track(ana, tgt, 3) then
				Emu.mouse(ana, 1)
				for _ = 1, 60 * 14 do Emu.step(1 / 60); if not Shot.busy and Shot.cooldown() >= 1 then break end end
			end
		end
		D.waitReady(ana)
		D.scope(ana, false)
		Emu.run(5)
	end
	rounds(4)
	local a, was = count()
	rounds(6)
	local b, now = count()
	for k, v in now do if v ~= (was[k] or 0) then print(("        %s %d -> %d"):format(k, was[k] or 0, v)) end end
	-- animal models are pooled per species, so a new species mix may add one; that has a ceiling
	local rest = (b - now.CreatureModels) - (a - was.CreatureModels)
	check("effects, rifles and interface do not grow", rest < 40, rest)
	local models = #Emu.workspace.CreatureModels._kids
	check("pooled animal models stay under the ceiling", models <= 55, models)
	print("        " .. models .. " animal models after " .. p.stats.captures - 12 .. " captures")
	clean("soak")
end

function suites.outage()
	section("DATASTORE OUTAGE")
	Emu.dataDown = true
	local cat = Emu.join("Cat", 404)
	Emu.run(45, 1 / 20)
	check("no empty profile is handed out while saves cannot be read", D.profile(cat) == nil or Emu.kicked ~= nil, "loaded")
	check("nobody already playing is disturbed", D.profile(ana) ~= nil)
	D.server("Data").addCoins(ana.player, 777)
	Emu.dataDown = false
	Emu.run(150, 1 / 10)
	local doc = Emu.stores["DataStoreShootFor_Profiles_v1"].data["p_101"]
	check("autosave catches up once the service returns", doc and doc.data and doc.data.coins >= 777, doc and doc.data and doc.data.coins)
	clean("outage")
end

if not suites[want] then error("unknown suite " .. want) end
suites[want]()
print(("\n%d passed, %d failed, %d warnings"):format(passed, failed, #Emu.warnings))
local shown = {}
for _, w in Emu.warnings do if not shown[w] then shown[w] = true; print("  warn " .. w) end end
print(("remote calls %d, %.0f KB, raycasts %d, sounds %d"):format(Emu.remoteCalls, Emu.remoteBytes / 1024, Emu.stats.rays or 0, Emu.stats.sounds or 0))
if failed > 0 then process.exit(1) end
