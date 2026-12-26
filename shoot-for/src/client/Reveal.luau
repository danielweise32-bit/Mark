--!strict
-- Big reveals. The bubble pops, then the creature climbs the size ladder one slam at a time with
-- the camera falling back to keep up, performs, and leaves as light for the player's sanctuary.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Util = require(Shared.Util)
local Skill = require(Shared.Skill)
local Config = require(Shared.Config)
local World = require(Shared.World)
local Aim = require(script.Parent.Aim)
local Audio = require(script.Parent.Audio)
local Vfx = require(script.Parent.Vfx)
local Poses = require(script.Parent.Poses)
local State = require(script.Parent.State)
local CreatureView = require(script.Parent.CreatureView)
local Ambience = require(script.Parent.Ambience)
local Foliage = require(script.Parent.Foliage)
local Cinema = require(script.Parent.ui.Cinema)
local Reveal = {}

-- `v` is the claimed creature, `cap` the server's verdict, `home` where the light should land.
function Reveal.play(v: CreatureView.View, cap: any, home: () -> Vector3)
	local sp, rig = v.sp, v.rig
	local reduced = State.setting("reduced")
	local top = Skill.Tiers[cap.tier]
	local start = v.cf.Position
	local biome = World.biomeAt(start.Z)
	Poses.setScale(rig, 1)
	local size: Vector3 = rig.model:GetExtentsSize()
	local function scaleAt(tier: number): number return Skill.visualLength(sp.length, tier, Config.MaxVisualLength) / sp.length end

	local scale = Util.spring(1, 2.7, 0.34) -- under-damped: every stage overshoots and settles
	local cam = Util.spring(1, 1.15, 1) -- the camera chases the size a beat behind
	local t, stage, kind, kindAt = 0, 0, "captured", 0
	local done, skipped, dissolve = false, false, 0
	local rays = Vfx.rays(top.colors[1], top.colors[#top.colors])
	local shell = Vfx.takePart()
	shell.Shape, shell.Material, shell.Transparency, shell.Color = Enum.PartType.Ball, Enum.Material.Neon, 0.7, top.colors[1]
	local fromCF, fromFov = workspace.CurrentCamera.CFrame, workspace.CurrentCamera.FieldOfView
	local ground = if sp.medium == "ground" then start.Y else 0
	local pos = start
	local sparkle, lift = 0, 0

	local function frame(dt: number): (CFrame, number)
		t += dt
		local s = math.max(0.04, scale:step(dt) * (1 - Util.inCubic(dissolve)))
		local c = cam:step(dt)
		local len = sp.length * s
		-- giants slide to the middle of the valley and turn along it, so they always fit
		local big = math.clamp((sp.length * c - 34) / 90, 0, 1)
		local y = start.Y
		if sp.medium == "air" then y = start.Y + size.Y * (c - 1) * 0.18 elseif sp.medium == "water" then y = start.Y + math.max(0, c - 1) * sp.length * 0.05 + 62 * Util.inOut(big) elseif big > 0 then y = ground end
		pos = Vector3.new(start.X * (1 - big), y, start.Z)
		local face = math.rad(180 - 48 + 26 * big) -- three-quarter view toward the hunter
		if stage == 0 then face += (1 - math.min(1, t / 0.6)) * 5 end
		local bob = if stage == 0 then math.sin(t * 9) * 0.5 + 1.5 else 0
		rig.root.CFrame = CFrame.new(pos + Vector3.new(0, bob, 0)) * CFrame.Angles(0, face, 0)
		Poses.setScale(rig, s)
		Poses.update(rig, dt, sp.rig, { kind = kind, t = t, w = t * (if s > 6 then 0.7 else 1.5), air = false, vy = 0, look = 0, u = math.clamp((t - kindAt) / 1.8, 0, 1) })
		local centre = pos + Vector3.new(0, sp.hit[1].Y * math.min(s, c * 1.1), 0)
		if stage == 0 then
			local r = math.max(size.X, size.Y, size.Z) * (0.75 + 0.35 * Util.outBack(math.min(1, t / 0.3)))
			shell.Size, shell.CFrame = Vector3.one * r, CFrame.new(centre)
		end
		rays.set(centre, math.max(size.Y, size.Z * 0.6) * c * 0.8, dt)
		sparkle -= dt
		if stage > 0 and sparkle <= 0 and dissolve == 0 then
			sparkle = 0.09
			Vfx.burst(centre, { n = 2, colors = { top.colors[1], Color3.new(1, 1, 1) }, speed = len * 0.12, size = 0.4 + len * 0.012, life = 1.3, grav = -len * 0.06, radius = len * 0.55, neon = true })
		end
		-- frame it: subject rides high so the type underneath never covers it
		local fov = 50
		local aspect = workspace.CurrentCamera.ViewportSize.X / math.max(1, workspace.CurrentCamera.ViewportSize.Y)
		local wide = (size.Z * 0.75 + size.X * 0.5) * c / aspect
		local tall = size.Y * c
		local d = math.max(wide * 1.15, tall * 1.95) * 0.5 / math.tan(math.rad(fov / 2)) + size.Z * c * 0.42 + 4
		local az = 0.24 * math.sin(t * 0.32) + 0.12
		local el = 0.2 + 0.05 * big
		local mid = pos + Vector3.new(0, size.Y * c * 0.42, 0)
		if sp.medium ~= "ground" then mid = pos + Vector3.new(0, sp.hit[1].Y * c, 0) end
		local eye = mid + Vector3.new(math.sin(az) * math.cos(el), math.sin(el), math.cos(az) * math.cos(el)) * d
		-- never sink into terraces, never pass through the plateau
		local floor = if eye.Z > -16 then World.PLATEAU_Y + 32 else World.groundY(math.clamp(eye.X, -80, 80), eye.Z) + 5
		if biome.swimY then floor = math.max(floor, biome.swimY + 4) end
		eye = Vector3.new(eye.X, math.max(eye.Y, floor), eye.Z)
		-- a hill or tree in the way: rise until the whole animal is in view
		local need = 0
		while need < 7 do
			local try = eye + Vector3.new(0, d * 0.12 * need, 0)
			local low = pos + Vector3.new(0, size.Y * c * 0.2, 0)
			if not workspace:Raycast(try, (mid - try) * 0.94, Aim.rayParams) and not workspace:Raycast(try, (low - try) * 0.9, Aim.rayParams) then break end
			need += 1
		end
		if need == 7 then need = 3 end
		local goal = d * 0.12 * need
		lift = if goal > lift then lift + (goal - lift) * (1 - math.exp(-dt * 9)) else lift + (goal - lift) * (1 - math.exp(-dt * 1.2))
		eye += Vector3.new(0, lift, 0)
		local shot = CFrame.lookAt(eye, mid - Vector3.new(0, d * 0.015, 0))
		Foliage.clear(eye, mid, math.max(size.Y, size.Z) * c * 0.5, dt)
		CreatureView.clearStage(mid, eye, sp.length * c * 0.95 + 5)
		return fromCF:Lerp(shot, Util.inOut(math.min(1, t / 0.55))), fromFov + (fov - fromFov) * math.min(1, t / 0.4)
	end
	Aim.take(frame)
	Cinema.bars(true)
	Cinema.skippable(true, function() skipped = true end)
	local function hold(sec: number)
		local e = os.clock() + sec
		while os.clock() < e and not skipped do task.wait() end
	end

	Audio.play("bubble")
	hold(if reduced then 0.35 else 0.62)
	Vfx.givePart(shell)
	Vfx.burst(start + Vector3.new(0, sp.hit[1].Y, 0), { n = 30, colors = { Color3.new(1, 1, 1), top.colors[1] }, speed = 26 + sp.length * 0.4, size = 0.8, life = 0.7, neon = true })

	local dust = ({ Meadow = Color3.fromRGB(196, 226, 130), Reef = Color3.fromRGB(210, 246, 255), Frostfall = Color3.new(1, 1, 1), Volcano = Color3.fromRGB(110, 92, 96), Celestial = Color3.fromRGB(255, 244, 214) })[biome.id] or Color3.new(1, 1, 1)
	local first = if reduced or skipped then cap.tier else 1
	for i = first, cap.tier do
		if skipped then i = cap.tier end
		stage = i
		kind, kindAt = "celebrate", t
		local goal = scaleAt(i)
		scale.target, cam.target = goal, goal
		if i > 1 then
			scale:kick(-goal * 1.5) -- squash before the stretch
			if first == i then scale.p, cam.p = goal, goal end
		end
		local len = sp.length * goal
		local foot = Vector3.new(pos.X, if sp.medium == "ground" then ground + 0.5 else if sp.medium == "water" then (biome.swimY or 0) else pos.Y, pos.Z)
		Vfx.dustRing(foot, len * 0.42, dust)
		if i > 2 then Vfx.ring(CFrame.new(pos + Vector3.new(0, sp.hit[1].Y * goal, 0)) * CFrame.Angles(math.pi / 2, 0, 0), len * 0.3, len * 1.3, 0.7, Skill.Tiers[i].colors[1], len * 0.05) end
		if sp.medium == "water" then CreatureView.splash(foot, len * 0.32); Audio.play("splash", 1 - i * 0.05) end
		Ambience.gust(foot, len * 1.6, 0.35 + i * 0.16)
		if len > 60 then Ambience.part(pos + Vector3.new(0, size.Y * goal, 0), len) end
		Audio.play(if i >= 5 then "grow_big" else "grow", 1.12 - i * 0.045)
		Audio.play("slam", 1 + i * 0.04)
		Aim.shake(0.35 + i * 0.22)
		if i >= 4 then Cinema.flash(0.16 + i * 0.03, 0.2, Skill.Tiers[i].colors[1]) end
		Cinema.tier(i)
		if i == cap.tier then break end
		hold(0.62 - i * 0.028)
	end

	-- final wide shot: signature move, name card
	hold(if skipped then 0 else 0.55)
	kind, kindAt = "signature", t
	if cap.tier >= 3 then Audio.play("roar", 1.25 - cap.tier * 0.07) end
	if sp.rig == "dragon" then
		-- actual fire, from the actual mouth
		local begin = t
		Vfx.each(function()
			if done or dissolve > 0 or t - begin > 1.5 then return true end
			local head = rig.model:FindFirstChild("Head", true) :: BasePart?
			if head and t - begin > 0.3 then Vfx.burst(head.Position + head.CFrame.LookVector * scale.p * 3, { n = 4, colors = { Color3.fromRGB(255, 230, 110), Color3.fromRGB(255, 130, 40), Color3.fromRGB(230, 50, 40) }, speed = 34 * scale.p, size = 1.8 * scale.p, life = 0.6, dir = head.CFrame.LookVector, spread = 0.25, neon = true }) end
			return false
		end)
	end
	Cinema.clearMultipliers()
	Cinema.tier(nil)
	Cinema.slam(top.name:upper() .. " " .. sp.name:upper() .. "!", top.colors, 74, 0.13, 2.3, -2)
	Cinema.card(cap, true)
	Audio.play("fanfare", if cap.isNew then 1.12 else 1)
	if skipped then task.wait(0.9) else hold(2.4 + cap.tier * 0.1); if skipped then skipped = true end end

	-- dissolve into light
	local len = sp.length * scale.p
	local centre = pos + Vector3.new(0, sp.hit[1].Y * scale.p, 0)
	Audio.play("collect")
	Vfx.over(0.45, function(u) dissolve = u end, function() done = true end)
	Vfx.burst(centre, { n = 60, colors = { top.colors[1], top.colors[#top.colors], Color3.new(1, 1, 1) }, speed = len * 0.5, size = 0.8 + len * 0.018, life = 1, radius = len * 0.3, neon = true, home = home() })
	while not done do task.wait() end
	rays.destroy()
	CreatureView.clearStage()
	Foliage.restore()
	CreatureView.giveRig(sp.id, rig)
	CreatureView.energy(centre, home(), top.colors[1], 2.6 + cap.tier * 0.4, function() Audio.play("coin") end)
	Cinema.skippable(false)
	task.wait(0.25)
	Cinema.bars(false)
end
return Reveal
