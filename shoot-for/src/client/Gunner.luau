--!strict
-- One Gunner per player: owns the weapon model, plays its animation, and poses the arms with
-- two-bone IK (R15) or single-bone aim (R6). The local gunner doubles as the scope viewmodel.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Weapons = require(Shared.Weapons)
local Util = require(Shared.Util)
local Net = require(Shared.Net)
local Anim = require(script.Parent.WeaponAnim)
local Vfx = require(script.Parent.Vfx)
local Audio = require(script.Parent.Audio)
local CreatureView = require(script.Parent.CreatureView)
local Assets = ReplicatedStorage:WaitForChild("Assets")

local Gunner = {}
Gunner.__index = Gunner
local all: { [Player]: any } = {}
local folder: Folder
local rad = math.rad

local function partArm(parent: Instance): { Part }
	-- viewmodel arm: sleeve, cuff, hand, thumb
	local list = {}
	for i, size in { Vector3.new(0.62, 0.62, 2.6), Vector3.new(0.7, 0.7, 0.3), Vector3.new(0.52, 0.5, 0.62), Vector3.new(0.2, 0.22, 0.4) } do
		local p = Instance.new("Part")
		p.Size = size
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		p.CastShadow = false
		p.Material = Enum.Material.SmoothPlastic
		p.Transparency = 1
		p.Parent = parent
		list[i] = p
	end
	return list
end

function Gunner.new(player: Player)
	local self = setmetatable({
		player = player, isLocal = player == Players.LocalPlayer, weapon = nil :: any, id = "", model = nil :: any, joints = {} :: { [string]: { m: Motor6D, base: CFrame } }, atts = {} :: { [string]: Attachment }, magParts = {} :: { BasePart },
		track = "rest", trackT = 0, trackD = 1, events = {} :: { any }, eventAt = 1,
		kickPos = Util.spring(Vector3.zero, 3.4, 0.42), kickRot = Util.spring(Vector3.zero, 3.1, 0.38), barrel = Util.spring(0, 5, 0.5), gadget = Util.spring(0, 3.2, 0.4), aim = Util.spring(0, 3.2, 0.95),
		swayRot = Util.spring(Vector3.zero, 3.6, 0.5), rh = Util.spring(Vector3.zero, 7, 0.8), lh = Util.spring(Vector3.zero, 7, 0.8), cf = CFrame.identity, lastLook = nil :: CFrame?,
		view = 0, arms = nil :: any, char = nil :: Model?, shoulders = nil :: any, hidden = false, handR = nil :: Vector3?, handL = nil :: Vector3?,
	}, Gunner)
	return self
end

function Gunner.setWeapon(self: any, id: string, silent: boolean?)
	if self.id == id or not Weapons.ById[id] then return end
	if self.model then self.model:Destroy() end
	self.id = id
	self.hidden = false
	self.weapon = Weapons.ById[id]
	local m = (Assets:WaitForChild("Weapons"):WaitForChild(id) :: Model):Clone() :: any
	self.model = m
	self.joints, self.atts, self.magParts = {}, {}, {}
	for _, d in m:GetDescendants() do
		if d:IsA("Motor6D") then self.joints[d.Name] = { m = d, base = d.C0 } elseif d:IsA("Attachment") then self.atts[d.Name] = d end
	end
	for _, d in m.Mag:GetChildren() do if d:IsA("BasePart") then table.insert(self.magParts, d) end end
	m.Parent = folder
	Gunner.play(self, "equip", self.weapon.equip.time, if silent then {} else Anim.EquipEvents)
end

function Gunner.play(self: any, track: string, time: number, events: { any }?)
	self.track, self.trackT, self.trackD, self.events, self.eventAt = track, 0, time, events or {}, 1
end

local function sound(self: any, cue: string)
	local p = if self.weapon then self.weapon.pitch ^ 0.5 else 1
	if self.isLocal then
		Audio.play(cue, p)
	else
		local d = (self.cf.Position - workspace.CurrentCamera.CFrame.Position).Magnitude
		if d < 120 then Audio.play(cue, p, 0.45 * (1 - d / 120)) end
	end
end

function Gunner.eject(self: any)
	local a = self.atts.Eject
	if not a then return end
	local cf = a.WorldCFrame
	Vfx.burst(cf.Position, { n = 1, colors = { self.weapon.glow }, speed = 13, size = 0.34, life = 1.1, dir = (cf.RightVector + cf.UpVector * 0.9).Unit, spread = 0.12, grav = 44, drag = 0.3, stretch = 1.7, neon = true, floor = cf.Position.Y - 3.4 })
	Vfx.smoke(cf.Position, cf.RightVector, 2, 0.3, Color3.fromRGB(225, 232, 244))
end

function Gunner.fire(self: any, reload: number, scoped: boolean?)
	local w = self.weapon
	if not w then return end
	local k = w.kick
	-- instantaneous impulse; springs bring it home with one overshoot
	self.kickPos:kick(Vector3.new((math.random() - 0.5) * 1.6, 2.2, 15) * k)
	self.kickRot:kick(Vector3.new(330, (math.random() - 0.5) * 120, (math.random() - 0.5) * 170) * k)
	self.barrel:kick(17 * k)
	self.gadget:kick(20)
	sound(self, "fire")
	-- through the scope only a wisp of smoke is visible; the full blast would fill the glass
	if scoped then Vfx.smoke(Gunner.muzzle(self).Position, Vector3.yAxis, 4, 0.2, Color3.fromRGB(230, 236, 246)) else Vfx.muzzle(Gunner.muzzle(self), w) end
	task.delay(0.16, function()
		if self.id == w.id and self.model then Gunner.play(self, "reload", math.max(0.4, reload - 0.16), Anim.ReloadEvents) end
	end)
end

-- Perfect reload: keep the pose where it is and run the rest of the motion faster.
function Gunner.hurry(self: any, remaining: number)
	if self.track ~= "reload" or self.trackT >= self.trackD then return end
	local u = self.trackT / self.trackD
	self.trackD = math.max(0.12, remaining) / (1 - u)
	self.trackT = u * self.trackD
	self.gadget:kick(9)
end

function Gunner.busy(self: any): boolean return self.track == "equip" and self.trackT < self.trackD * 0.8 end

function Gunner.muzzle(self: any): CFrame
	local a = self.atts.Muzzle
	return if a then CFrame.new(a.WorldPosition) * self.cf.Rotation else self.cf
end

local function findArms(char: Model): any
	local function motor(limb: string, name: string): Motor6D?
		local l = char:FindFirstChild(limb)
		local m = l and l:FindFirstChild(name)
		return if m and m:IsA("Motor6D") then m else nil
	end
	local r, l = motor("RightUpperArm", "RightShoulder"), motor("LeftUpperArm", "LeftShoulder")
	if r and l then
		return { r15 = true, R = { r, motor("RightLowerArm", "RightElbow"), motor("RightHand", "RightWrist") }, L = { l, motor("LeftLowerArm", "LeftElbow"), motor("LeftHand", "LeftWrist") } }
	end
	local torso = char:FindFirstChild("Torso")
	if torso then
		local a, b = torso:FindFirstChild("Right Shoulder"), torso:FindFirstChild("Left Shoulder")
		if a and b and a:IsA("Motor6D") and b:IsA("Motor6D") then return { r15 = false, R = { a }, L = { b } } end
	end
	return nil
end

-- Frame whose -Y axis runs along `dir`, elbow hinge kept toward `pole`.
local function boneFrame(pos: Vector3, dir: Vector3, pole: Vector3): CFrame
	local up = -dir.Unit
	local right = up:Cross(pole)
	right = if right.Magnitude > 1e-3 then right.Unit else Vector3.xAxis
	return CFrame.fromMatrix(pos, right, up)
end

local function solveArm(arm: { Motor6D? }, r15: boolean, target: Vector3, pole: Vector3)
	local sh = arm[1]
	if not sh or not sh.Part0 or not sh.Part1 then return end
	local j0 = sh.Part0.CFrame * sh.C0
	local S = j0.Position
	if not r15 then
		local cf = boneFrame(S, target - S, pole) * CFrame.new(-sh.C1.Position)
		sh.Transform = j0:Inverse() * cf * sh.C1
		return
	end
	local el, wr = arm[2], arm[3]
	if not el or not wr then return end
	local a = (el.C0.Position - sh.C1.Position).Magnitude
	local b = (wr.C0.Position - el.C1.Position).Magnitude + 0.25
	local d = target - S
	local len = math.clamp(d.Magnitude, math.abs(a - b) + 0.05, a + b - 0.02)
	local dir = d.Unit
	local cosA = math.clamp((a * a + len * len - b * b) / (2 * a * len), -1, 1)
	local out = pole - dir * pole:Dot(dir)
	out = if out.Magnitude > 1e-3 then out.Unit else -Vector3.yAxis
	local elbow = S + dir * a * cosA + out * a * math.sqrt(1 - cosA * cosA)
	local upper = boneFrame(S, elbow - S, out) * CFrame.new(-sh.C1.Position)
	sh.Transform = j0:Inverse() * upper * sh.C1
	local e0 = upper * el.C0
	local lower = boneFrame(e0.Position, target - e0.Position, out) * CFrame.new(-el.C1.Position)
	el.Transform = e0:Inverse() * lower * el.C1
	wr.Transform = CFrame.identity
end

local function placeArm(parts: { Part }, hand: Vector3, shoulder: Vector3, up: Vector3, side: number)
	local cf = CFrame.lookAt(hand, hand + (hand - shoulder), up)
	parts[1].CFrame = cf * CFrame.new(0, 0, 1.75)
	parts[2].CFrame = cf * CFrame.new(0, 0, 0.42)
	parts[3].CFrame = cf
	parts[4].CFrame = cf * CFrame.new(-0.3 * side, 0.12, -0.1) * CFrame.Angles(0, 0.3 * side, 0)
end

-- `eye` is the first-person camera frame, `view` how far into first person we are (0..1).
function Gunner.update(self: any, dt: number, look: CFrame, aiming: boolean, view: number, eye: CFrame)
	local char = self.player.Character
	if char ~= self.char then
		self.char = char
		self.shoulders = nil
	end
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not self.model then return end
	if not root then self.model:PivotTo(CFrame.new(0, 9000, 0)); return end
	if not self.shoulders and char then self.shoulders = findArms(char) end

	-- advance the track and fire its sound/eject events
	self.trackT += dt
	local u = math.min(1, self.trackT / self.trackD)
	while self.events[self.eventAt] and u >= self.events[self.eventAt][1] do
		local name = self.events[self.eventAt][2]
		self.eventAt += 1
		if name == "eject" then Gunner.eject(self) end
		if name ~= "tilt" then sound(self, name) end
		if name == "bolt_slam" then self.kickPos:kick(Vector3.new(0, 0.6, -4)); self.kickRot:kick(Vector3.new(-46, 0, 0)); self.gadget:kick(5) end
		if name == "catch" then self.kickPos:kick(Vector3.new(0, -5, 0)) end
	end
	local pose = if self.track == "reload" and u < 1 then Anim.reload(u) elseif self.track == "equip" and u < 1 then Anim.equip(u, self.weapon) else Anim.rest()

	-- secondary motion: gun lags behind the turn of the view
	if self.lastLook then
		local d = self.lastLook:ToObjectSpace(look)
		local rx, ry = d:ToOrientation()
		self.swayRot.target = Vector3.new(math.clamp(-rx * 130, -7, 7), math.clamp(-ry * 130, -9, 9), math.clamp(ry * 100, -8, 8))
	end
	self.lastLook = look
	self.aim.target = if aiming then 1 else 0
	local aim = math.clamp(self.aim:step(dt), 0, 1.05)
	local kp, kr, sway, barrel, gad = self.kickPos:step(dt), self.kickRot:step(dt), self.swayRot:step(dt), self.barrel:step(dt), self.gadget:step(dt)
	local t = os.clock()
	local speed = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude
	local bob = math.clamp(speed / 18, 0, 1)

	-- third person: held across the chest, raised to the shoulder when aiming
	local flatLook = Vector3.new(look.LookVector.X, 0, look.LookVector.Z)
	local base: any = root.CFrame
	local ready = base * CFrame.new(0.5, 0.25 + math.sin(t * 2) * 0.03 + math.abs(math.sin(t * 9)) * 0.12 * bob, -1.15) * CFrame.Angles(rad(16), rad(26), rad(6 + math.sin(t * 9) * 3 * bob))
	local shoulder = base:PointToWorldSpace(Vector3.new(0.55, 1.02, -0.5))
	local dir = if flatLook.Magnitude > 0.01 then look.LookVector else base.LookVector
	local raised = CFrame.lookAt(shoulder, shoulder + dir) * CFrame.new(0, 0, -0.75)
	local hold = ready:Lerp(raised, aim)
	if view > 0.001 then
		-- first person: hip offset slides until the scope tube lines up with the eye
		local eyeAtt = self.atts.Eye
		local eyeOff = if eyeAtt then eyeAtt.CFrame.Position else Vector3.new(0, 1, 1)
		local hip = eye * CFrame.new(1.05, -1.15, -2.1) * CFrame.Angles(rad(3), rad(5), 0)
		local ads = eye * CFrame.new(-eyeOff) * CFrame.new(0, 0, -0.35)
		hold = hold:Lerp(hip:Lerp(ads, Util.inOut(math.clamp(view * 1.5 - 0.5, 0, 1))), Util.inOut(math.clamp(view * 2, 0, 1)))
	end
	local r = pose.rot
	local cf = hold * CFrame.new(pose.pos + kp * 0.055)
		* CFrame.Angles(rad(kr.X * 0.055 + sway.X), rad(kr.Y * 0.05 + sway.Y), rad(kr.Z * 0.05 + sway.Z))
		* CFrame.new(0, 0, -1) * CFrame.Angles(rad(r.X), rad(r.Y), rad(r.Z)) * CFrame.new(0, 0, 1)
	self.cf = cf
	self.model.PrimaryPart.CFrame = cf
	for name, j in self.joints do
		if name == "Bolt" then j.m.C0 = j.base * CFrame.new(0, 0, pose.bolt * 0.62) * CFrame.Angles(0, 0, math.clamp(pose.bolt * 4, 0, 1) * 0.7)
		elseif name == "Mag" then j.m.C0 = j.base * CFrame.new(pose.mag) * CFrame.Angles(pose.mag.Y * 0.35, 0, 0)
		elseif name == "Barrel" then j.m.C0 = j.base * CFrame.new(0, 0, math.clamp(barrel * 0.045, -0.12, 0.8))
		elseif name ~= "Frame" then j.m.C0 = j.base * Anim.gadget(self.id, name, math.clamp(gad * 0.11, -0.25, 1.6) + pose.gadget, t) end
	end
	if not self.hidden then for _, p in self.magParts do p.LocalTransparencyModifier = if pose.magHidden then 1 else 0 end end

	-- hands chase their contact points through springs, so grabs have weight
	local function contact(which: string, isRight: boolean): Vector3
		if which == "bolt" and self.atts.BoltGrip then return self.atts.BoltGrip.WorldPosition end
		if which == "mag" then return (self.model.Mag :: BasePart).Position + cf.UpVector * -0.5 end
		if which == "air" then return base:PointToWorldSpace(Vector3.new(if isRight then 0.75 else -0.55, 0.3, -1.35)) end
		local a = if isRight then self.atts.GripR else self.atts.GripL
		return if a then a.WorldPosition else cf.Position
	end
	local wantR, wantL = base:PointToObjectSpace(contact(pose.right, true)), base:PointToObjectSpace(contact(pose.left, false))
	self.rh.target, self.lh.target = wantR, wantL
	if (self.rh.p - wantR).Magnitude > 6 then self.rh.p, self.lh.p = wantR, wantL end
	self.handR, self.handL = base:PointToWorldSpace(self.rh:step(dt)), base:PointToWorldSpace(self.lh:step(dt))
	self.view = view

	if self.isLocal then
		if not self.arms then self.arms = { R = partArm(folder), L = partArm(folder) } end
		local show = view > 0.45 and not self.hidden
		if char then
			local skin = char:FindFirstChildOfClass("BodyColors")
			local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
			for _, s in { "R", "L" } do
				for i, p in self.arms[s] do
					p.Transparency = if show then 0 else 1
					if show then p.Color = if i >= 3 then (if skin then skin.RightArmColor3 else Color3.fromRGB(245, 205, 160)) elseif i == 2 then Color3.fromRGB(255, 255, 255) else (if torso and torso:IsA("BasePart") then torso.Color else Color3.fromRGB(230, 80, 70)) end
				end
			end
		end
		if show then
			local gr = contact(pose.right, true)
			local gl = contact(pose.left, false)
			placeArm(self.arms.R, gr, eye:PointToWorldSpace(Vector3.new(1.5, -2.4, 1.2)), cf.UpVector, 1)
			placeArm(self.arms.L, gl, eye:PointToWorldSpace(Vector3.new(-1.6, -2.6, 0.6)), cf.UpVector, -1)
		end
	end
end

-- Runs after the Animator so it wins over the walk/idle arm swing.
function Gunner.poseArms(self: any)
	local s = self.shoulders
	if not s or not self.char or not self.handR or self.view > 0.6 then return end
	local root = self.char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then return end
	local down = -root.CFrame.UpVector
	solveArm(s.R, s.r15, self.handR, (down + root.CFrame.RightVector * 0.7 - root.CFrame.LookVector * 0.2).Unit)
	solveArm(s.L, s.r15, self.handL, (down - root.CFrame.RightVector * 0.5).Unit)
end

function Gunner.setHidden(self: any, hidden: boolean)
	if not self.model or self.hidden == hidden then return end
	self.hidden = hidden
	for _, d in self.model:GetDescendants() do if d:IsA("BasePart") then d.LocalTransparencyModifier = if hidden then 1 else 0 end end
	if self.arms and hidden then for _, s in { "R", "L" } do for _, p in self.arms[s] do p.Transparency = 1 end end end
end

function Gunner.of(player: Player): any return all[player] end
function Gunner.localGunner(): any return all[Players.LocalPlayer] end

local function track(player: Player)
	local g = Gunner.new(player)
	all[player] = g
	local function sync()
		local id = player:GetAttribute("Weapon")
		if id then Gunner.setWeapon(g, id :: string) end
	end
	player:GetAttributeChangedSignal("Weapon"):Connect(sync)
	sync()
end

function Gunner.start()
	folder = Instance.new("Folder")
	folder.Name = "Weapons"
	folder.Parent = workspace
	for _, p in Players:GetPlayers() do track(p) end
	Players.PlayerAdded:Connect(track)
	Players.PlayerRemoving:Connect(function(p)
		local g = all[p]
		all[p] = nil
		if g and g.model then g.model:Destroy() end
	end)
	-- other players' weapons
	RunService.RenderStepped:Connect(function(dt)
		local cam = workspace.CurrentCamera.CFrame.Position
		for player, g in all do
			if not g.isLocal then
				local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if root and (root.Position - cam).Magnitude < 260 then Gunner.update(g, dt, root.CFrame, player:GetAttribute("Aiming") == true, 0, root.CFrame) end
			end
		end
	end)
	RunService.Stepped:Connect(function()
		for _, g in all do Gunner.poseArms(g) end
	end)
	-- other players' shots: tracer, muzzle, and a capture pop
	Net.get("ShotFx").OnClientEvent:Connect(function(fx)
		local player = Players:GetPlayerByUserId(fx.who)
		local g = player and all[player]
		local w = Weapons.ById[fx.weapon]
		if not w then return end
		if g and g.model then Gunner.fire(g, w.reload) end
		local proj = Vfx.projectile(w, 1.2)
		local d = fx.to - fx.from
		Vfx.over(0.18 + d.Magnitude / 2600, function(u)
			local pos = fx.from + d * u
			proj.move(CFrame.lookAt(pos, pos + d), 1 / 60)
		end, function()
			proj.destroy()
			Vfx.flash(fx.to, w.glow, if fx.hit then 9 else 4, 0.3)
			local v = fx.id and CreatureView.claim(fx.id)
			if v then CreatureView.pop(v, fx.tier or 1, g and g.cf.Position or fx.from) end
			if fx.hit then
				Vfx.ring(CFrame.lookAt(fx.to, fx.from), 1, 14 + (fx.tier or 1) * 4, 0.6, Color3.new(1, 1, 1), 2)
				Vfx.burst(fx.to, { n = 16, colors = { w.core, w.glow }, speed = 30, size = 0.9, life = 0.8 })
			end
		end)
	end)
end
return Gunner
