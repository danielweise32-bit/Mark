--!strict
-- One trigger pull, start to finish. The shot leaves instantly; the server's verdict decides
-- whether it ends as a miss, a quick capture, or the full cinematic.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared.Net)
local Config = require(Shared.Config)
local Weapons = require(Shared.Weapons)
local World = require(Shared.World)
local Aim = require(script.Parent.Aim)
local Audio = require(script.Parent.Audio)
local Vfx = require(script.Parent.Vfx)
local State = require(script.Parent.State)
local Gunner = require(script.Parent.Gunner)
local CreatureView = require(script.Parent.CreatureView)
local Cinematic = require(script.Parent.Cinematic)
local Reveal = require(script.Parent.Reveal)
local Cinema = require(script.Parent.ui.Cinema)

local player = Players.LocalPlayer
local Shot = { firedAt = 0, reload = 0, tried = true, busy = false, hits = 0 }
local seq = 0
local results: { [number]: any } = {}

function Shot.cooldown(): number -- 0 = just fired, 1 = ready
	if Shot.reload <= 0 then return 1 end
	return math.clamp((os.clock() - Shot.firedAt) / Shot.reload, 0, 1)
end

-- Where captured light goes: the player's own sanctuary lawn.
local function home(): Vector3
	return World.sanctuaryCenter((player:GetAttribute("Plot") :: number?) or 1) + Vector3.new(0, 5, 0)
end

local function finish(shot: any, flight: Vfx.Projectile, w: any, from: Vector3, dir: Vector3, guess: number)
	-- phase 1: fly toward where the shot is heading while the server decides
	local t, travelled, speed = 0, 0, 1500
	local result: any = nil
	local pos = from
	local epic = false
	while true do
		local dt = task.wait()
		t += dt
		result = result or results[shot]
		if result and result.hit and result.cap then
			local cap = result.cap
			local first = State.data and State.data.stats.captures <= 1
			if not State.setting("reduced") and (cap.tier >= 4 or cap.skill >= Config.CinematicSkill or first) and player.Character and not Shot.busy and not Aim.menuOpen then
				epic = true
				break
			end
		end
		local far = if result then result.dist else guess
		travelled = math.min(far, travelled + speed * dt)
		pos = from:Lerp(from + dir * far, if far > 0 then travelled / far else 1)
		flight.move(CFrame.lookAt(pos, pos + dir), dt)
		if travelled >= far and (result or t > 1.5) then break end
	end
	results[shot] = nil

	if not result or not result.hit then
		flight.destroy()
		Vfx.flash(pos, w.glow, 3, 0.2)
		Vfx.burst(pos, { n = 14, colors = { w.glow, Color3.fromRGB(230, 232, 220) }, speed = 20, size = 0.7, life = 0.6, dir = -dir + Vector3.yAxis, spread = 0.7, grav = 40 })
		Audio.play("thud", 1, 0.7)
		if not result then return end
		if result.locked then
			Audio.play("deny")
			Cinema.note(World.ById[result.locked].name .. " is locked", Color3.fromRGB(255, 130, 116))
		elseif result.lost then
			Cinema.note("Streak of " .. result.lost .. " lost", Color3.fromRGB(255, 190, 120))
		end
		return
	end

	local cap = result.cap
	Shot.hits += 1
	-- phase 2a: quick capture. The player keeps control the whole time.
	if not epic then
		flight.destroy()
		Audio.play("impact", 1.15, 0.6)
		Vfx.flash(pos, w.core, 7, 0.2)
		Vfx.ring(CFrame.lookAt(pos, pos + dir), 0.6, 13, 0.4, Color3.new(1, 1, 1), 1.4)
		local v = CreatureView.claim(result.id)
		if v then CreatureView.pop(v, cap.tier, home(), function() Audio.play("coin") end) end
		if result.head then Cinema.note("HEADSHOT!", Color3.fromRGB(255, 214, 92)) end
		task.wait(0.35)
		Cinema.card(cap, false)
		Audio.play("collect", 1, 0.7)
		return
	end

	-- phase 2b: the exceptional shot
	Shot.busy = true
	flight.destroy()
	local held = CreatureView.hold(result.id, 0.16, 8)
	local offset = if held then held.cf:PointToObjectSpace(result.pos) else Vector3.zero
	local function aimPoint(): Vector3 return if held then held.cf:PointToWorldSpace(offset) else result.pos end
	local ok, err = pcall(function()
		Cinematic.fly({ weapon = w, from = from, target = aimPoint, dist = math.max(1, result.dist), lines = cap.lines, color = w.glow })
		local at = aimPoint()
		Cinematic.impact(at, w, dir)
		local v = CreatureView.claim(result.id)
		if v then Reveal.play(v, cap, home) else Cinema.card(cap, true) end
	end)
	-- whatever happened, the player always gets their camera and controls back
	Cinema.speed(0)
	Cinema.bars(false)
	Cinema.tier(nil)
	Cinema.distance(nil)
	Cinema.clearMultipliers()
	Cinema.skippable(false)
	Audio.bed("Flight", 0)
	Aim.release()
	Shot.busy = false
	if not ok then warn("[Shot] cinematic ended early:", err) end
end

function Shot.fire()
	local d = State.data
	local g = Gunner.localGunner()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if Shot.busy or Aim.taken() or not d or not g or not g.model or not hum or hum.Health <= 0 then return end
	if Shot.cooldown() < 1 or Gunner.busy(g) then Audio.play("empty"); return end
	local w, level = Aim.weapon()
	local origin, dir = Aim.ray()
	seq += 1
	Net.get("Fire"):FireServer(origin, dir, workspace:GetServerTimeNow(), seq)
	local reload = Weapons.reload(w, level)
	Shot.firedAt, Shot.reload, Shot.tried = os.clock(), reload, false
	local scoped = Aim.scoped
	local muzzle = Gunner.muzzle(g).Position
	Gunner.fire(g, reload, scoped)
	Aim.kick(w.kick)
	if scoped then Cinema.flash(0.18, 0.12, w.core) end
	local range = Aim.range()
	local _, dist = CreatureView.pick(origin, dir, range)
	local wall = workspace:Raycast(origin, dir * range, Aim.rayParams)
	if wall then dist = math.min(dist, wall.Distance) end
	-- the tracer leaves the barrel and converges on the true line of fire
	local aimAt = origin + dir * dist
	local path = aimAt - muzzle
	local mySeq = seq
	local hitsBefore = Shot.hits
	task.spawn(finish, mySeq, Vfx.projectile(w, 0.8), w, muzzle, path.Unit, path.Magnitude)
	if scoped then
		-- lower the scope to work the bolt, a little later when there is a capture to watch
		task.spawn(function()
			task.wait(0.3)
			if Shot.hits > hitsBefore or Aim.target then task.wait(math.min(0.5, reload * 0.3)) end
			if Aim.scoped and not Shot.busy then Aim.reloadPeek = 1 end
			while Shot.cooldown() < 0.9 do task.wait() end
			Aim.reloadPeek = 0
		end)
	end
end

-- Active reload: one press per shot, inside the marked window. Idle presses inspect the rifle.
function Shot.reloadPress(): string?
	local g = Gunner.localGunner()
	if not g or not g.model or Shot.busy then return nil end
	local u = Shot.cooldown()
	if u >= 1 then
		if g.track == "rest" or g.trackT >= g.trackD then Gunner.play(g, "equip", g.weapon.equip.time, require(script.Parent.WeaponAnim).EquipEvents) end
		return "inspect"
	end
	if Shot.tried then return nil end
	Shot.tried = true
	Net.get("Reload"):FireServer()
	if u > Weapons.PerfectFrom and u < Weapons.PerfectTo then
		local elapsed = os.clock() - Shot.firedAt
		Shot.reload *= Weapons.PerfectScale
		Gunner.hurry(g, Shot.reload - elapsed)
		Audio.play("lock", 1.5, 3)
		return "perfect"
	end
	Audio.play("empty")
	return "miss"
end

function Shot.start()
	Net.get("ShotResult").OnClientEvent:Connect(function(r) results[r.seq] = r end)
	Aim.onFire = Shot.fire
end
return Shot
