--!nocheck
-- Plays a scripted scene and writes frames. lune run tests/film.luau <scene> <outdir>
local process, roblox = require("@lune/process"), require("@lune/roblox")
local Emu, D, X = require("./emu"), require("./driver"), require("./export")
local V3, V2, Enum = roblox.Vector3, roblox.Vector2, roblox.Enum
local scene, out = process.args[1], process.args[2]
local function snap(s, name) X.frame(s, out .. "/" .. scene .. "_" .. name .. ".json") end
Emu.load("build/ShootFor.rbxl")
Emu.startServer()
Emu.run(1)
local phone = scene == "phone"
local ana = Emu.join("Ana", 101, phone and { view = V2.new(844, 390), input = { TouchEnabled = true, KeyboardEnabled = false, MouseEnabled = false, last = Enum.UserInputType.Touch } } or nil)
Emu.active(ana)
local send = function(name, ...) Emu.as(ana, function(...) Emu.game.ReplicatedStorage.Remotes[name]:FireServer(...) end, ...) end
local function run(t) Emu.run(t, 1 / 60, X.tick) end
local function stock()
	local Data = D.server("Data")
	for i, sp in D.shared("Creatures").List do
		Data.put(ana.player, { s = sp.id, t = i % 9 + 1, len = 20 + i, v = 1, d = 200, at = 0 }, "inv", "s" .. i)
		if i < 8 then Data.put(ana.player, { n = i, best = i, len = 5 * i }, "index", sp.id) end
	end
	Data.profile = Data.get(ana.player)
	Data.profile.stats.captures = 12
	Data.put(ana.player, Data.profile.stats, "stats")
	Data.addCoins(ana.player, 48250)
	send("PlaceBest")
	run(0.4)
end
local function deckSide()
	-- watch the hunter from the side
	local r = ana.player.Character.HumanoidRootPart
	ana.camera._p.CFrame = Emu.CFrame.lookAt(r.Position + V3.new(4.2, 1.6, -5), r.Position + V3.new(0, 0.6, 0))
	ana.camera._p.FieldOfView = 50
end
if scene == "equip" then
	run(1.3)
	local Gunner, WA = D.module(ana, "Gunner"), D.module(ana, "WeaponAnim")
	local g = Gunner.localGunner()
	for i, u in { 0.1, 0.25, 0.38, 0.5, 0.62, 0.8 } do
		Gunner.play(g, "equip", 0.85, WA.EquipEvents)
		run(0.85 * u)
		local keep = ana.camera._p.CFrame
		deckSide(); snap(ana, tostring(i)); ana.camera._p.CFrame = keep; ana.camera._p.FieldOfView = 70
		run(1)
	end
elseif scene == "shot" then
	run(1.4); snap(ana, "01hub")
	Emu.mouse(ana, 2); run(0.14); snap(ana, "02raise"); run(0.12); snap(ana, "03raise"); run(1)
	local v = D.find(ana, function(v) return v.sp.biome == "Meadow" and v.cf.Position.Z < -90 and v.cf.Position.Z > -300 end)
	D.track(ana, v, 4); snap(ana, "04scope")
	Emu.mouse(ana, 1)
	local Aim = D.module(ana, "Aim")
	local t = 0
	while not Aim.taken() and t < 2 do Emu.step(1 / 60); X.tick(); t += 1 / 60 end
	for i = 1, 60 do run(if i < 9 then 0.2 else 0.5); snap(ana, ("1%02d"):format(i)); if not Aim.taken() then break end end
elseif scene == "miss" then
	run(1.4); Emu.mouse(ana, 2); run(1.2)
	for _ = 1, 20 do ana.input.delta = V2.new(3, 12); Emu.step(1 / 60) end
	Emu.mouse(ana, 1)
	for i = 1, 11 do run(0.13); snap(ana, ("%02d"):format(i)) end
elseif scene == "menus" or phone then
	run(1); stock(); run(0.8); snap(ana, "0hud")
	for i, page in (if phone then { "Shop" } else { "Shop", "Bag", "Index", "Daily", "Settings" }) do
		D.click(ana, "Hud", "Open" .. page); run(0.7); snap(ana, i .. page)
		if page == "Shop" then D.click(ana, "Menus", "Tab_Biomes"); run(0.4); snap(ana, "1biomes") end
		D.click(ana, "Menus", "Close"); run(0.4)
	end
	if phone then D.click(ana, "Hud", "Ctl_scope"); run(1.2); snap(ana, "6scope") end
elseif scene == "lawn" then
	run(1); stock(); run(6)
	ana.camera._p.CameraType = Enum.CameraType.Scriptable
	for i, c in { { V3.new(-100, 82, 92), V3.new(-100, 66, 46) }, { V3.new(-86, 70, 20), V3.new(-104, 67, 48) } } do
		ana.camera._p.CFrame = Emu.CFrame.lookAt(c[1], c[2]); snap(ana, tostring(i))
	end
else -- a reveal: species:tier
	local id, tier = scene:match("(%a+)(%d)")
	tier = tonumber(tier)
	run(1.3)
	local sp = D.shared("Creatures").ById[id]
	local b = D.shared("World").ById[sp.biome]
	local z = (b.z0 + b.z1) / 2
	local y = if sp.medium == "ground" then D.shared("World").groundY(20, z) elseif sp.medium == "water" then -2 else 50
	local Aim, done = D.module(ana, "Aim"), false
	Emu.task.spawn(function()
		D.module(ana, "Reveal").play({ sp = sp, rig = D.module(ana, "CreatureView").takeRig(sp.id), cf = Emu.CFrame.new(20, y, z), yaw = 0 }, { species = id, tier = tier, len = sp.length * D.shared("Skill").Tiers[tier].scale, bounty = 4321, isNew = true, lines = { { label = "DISTANCE", mult = 2.1 }, { label = "HEADSHOT", mult = 1.5 } }, skill = 3 }, function() return V3.new(-100, 69, 42) end)
		done = true
	end)
	run(0.45); snap(ana, "00")
	for i = 1, 8 do run(0.95); if done then break end; snap(ana, ("%02d"):format(i)) end
end
for _, e in Emu.errors do print("ERR", e.side, e.msg) end
print(scene, "done")
