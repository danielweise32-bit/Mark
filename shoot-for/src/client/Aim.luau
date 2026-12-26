--!strict
-- The hunter's eyes: scope state, look input for mouse / touch / gamepad, breathing, recoil, and
-- the one place in the client that writes to the camera.
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared.Net)
local Util = require(Shared.Util)
local Weapons = require(Shared.Weapons)
local World = require(Shared.World)
local State = require(script.Parent.State)
local Audio = require(script.Parent.Audio)
local Gunner = require(script.Parent.Gunner)
local CreatureView = require(script.Parent.CreatureView)
local ScopeUi = require(script.Parent.ui.ScopeUi)

local player = Players.LocalPlayer
local HUB_FOV = 70
local Aim = {
	scoped = false, -- player wants the scope up
	zoom = 0, -- 0..1 between the weapon's widest and tightest view
	target = nil :: CreatureView.View?, targetDist = nil :: number?, ground = nil :: Vector3?,
	biome = World.Biomes[1], menuOpen = false, tapped = false,
	onFire = nil :: (() -> ())?, onReload = nil :: (() -> ())?, onScope = nil :: ((boolean) -> ())?,
	reloadPeek = 0, -- 0..1 lowers the scope so the bolt work is visible
	steady = 1, -- remaining held breath
}
local yaw, pitch = 0, 0
local alpha = Util.spring(0, 1.9, 0.92)
local fov = Util.spring(HUB_FOV, 3.2, 1)
local kick = Util.spring(Vector3.zero, 2.6, 0.5)
local shake = Util.spring(Vector3.zero, 9, 0.22)
local fromCF = CFrame.identity
local holding = false -- breath
local stick = Vector3.zero
local touches: { [InputObject]: Vector3 } = {}
local pinch: number? = nil
local look = Vector2.zero -- pending look input in radians
local override: ((number) -> (CFrame, number))? = nil
local owned = false -- we are driving the camera
local controls: any = nil
local savedSpeed: number? = nil
local rayParams = RaycastParams.new()

local function rootPart(): BasePart?
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end
local function humanoid(): Humanoid?
	local c = player.Character
	return c and c:FindFirstChildOfClass("Humanoid")
end
function Aim.weapon(): (any, number)
	local d = State.data
	if not d then return Weapons.List[1], 1 end
	return Weapons.ById[d.equipped], d.weapons[d.equipped] or 1
end
function Aim.range(): number
	local w, l = Aim.weapon()
	return Weapons.range(w, l)
end
local function zoomFov(): number
	local w = Aim.weapon()
	return w.zoom[1] * (w.zoom[2] / w.zoom[1]) ^ Aim.zoom
end
function Aim.magnification(): number return HUB_FOV / zoomFov() end

function Aim.eye(): Vector3
	local r = rootPart()
	if not r then return workspace.CurrentCamera.CFrame.Position end
	local p = r.Position
	-- on a deck the hunter leans out over the rail, so animals close to the cliff are in view too
	local lean = if p.Z < 2 and p.Z > -16 and p.Y > World.PLATEAU_Y then math.clamp(p.Z + 14.4, 0, 9) else 0
	return p + Vector3.new(0, 1.8, -lean)
end

-- True line of fire: exactly where the centre dot points, breathing and recoil included.
function Aim.ray(): (Vector3, Vector3)
	local eye = Aim.eye()
	local cam = workspace.CurrentCamera.CFrame
	if Aim.scoped and alpha.p > 0.6 then return eye, cam.LookVector end
	-- hip fire: from the eye toward whatever is under the middle of the screen
	local range = Aim.range()
	local hit = workspace:Raycast(cam.Position, cam.LookVector * (range + 40), rayParams)
	local _, d = CreatureView.pick(cam.Position, cam.LookVector, range)
	local far = math.min(d, if hit then hit.Distance else math.huge, range)
	return eye, (cam.Position + cam.LookVector * math.max(30, far) - eye).Unit
end

function Aim.kick(amount: number)
	local f = workspace.CurrentCamera.FieldOfView / HUB_FOV
	kick:kick(Vector3.new(52, (math.random() - 0.5) * 26, (math.random() - 0.5) * 60) * amount * (0.35 + 0.65 * f))
end
function Aim.shake(amount: number)
	if State.setting("reduced") or not State.setting("shake") then return end
	shake:kick(Vector3.new(math.random() - 0.5, math.random() - 0.5, (math.random() - 0.5) * 0.6).Unit * amount * 60)
end

function Aim.setControls(on: boolean)
	if not controls then
		-- PlayerModule is Roblox's own; if a place removes it there is simply nothing to pause
		pcall(function() controls = (require :: any)(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 5)):GetControls() end)
	end
	if controls then if on then controls:Enable() else controls:Disable() end end
end

-- Cinematics borrow the camera: fn(dt) returns the frame and field of view to show.
function Aim.take(fn: (number) -> (CFrame, number))
	if not override then Aim.setControls(false) end
	override = fn
end
function Aim.release()
	if not override then return end
	override = nil
	fromCF = workspace.CurrentCamera.CFrame
	fov.p, fov.v = HUB_FOV, 0
	if Aim.scoped then alpha.p, alpha.v = 0.35, 0 else alpha.p, alpha.v = 0, 0 end
	if not (Aim.scoped and UIS.TouchEnabled) then Aim.setControls(true) end
end
function Aim.taken(): boolean return override ~= nil end

local function startScope()
	local r = rootPart()
	local cam = workspace.CurrentCamera
	-- keep looking where the player was already looking
	local x, y = cam.CFrame:ToOrientation()
	pitch, yaw = math.clamp(x + 0.1, -1.2, 0.9), y
	fromCF = cam.CFrame
	if r then
		local hum = humanoid()
		if hum then
			savedSpeed = savedSpeed or hum.WalkSpeed
			hum.WalkSpeed = 7
			hum.AutoRotate = false
		end
	end
end

function Aim.setScoped(on: boolean)
	if on == Aim.scoped then return end
	if on and (Aim.menuOpen or not rootPart() or override) then return end
	Aim.scoped = on
	if on then startScope() end
	Audio.play(if on then "scope_in" else "scope_out")
	Net.get("Aim"):FireServer(on)
	if not on then
		local hum = humanoid()
		if hum then
			hum.WalkSpeed = savedSpeed or 18
			hum.AutoRotate = true
		end
		savedSpeed = nil
	end
	if UIS.TouchEnabled then Aim.setControls(not on) end -- the whole screen becomes the look pad
	if Aim.onScope then Aim.onScope(on) end
end
function Aim.addZoom(d: number)
	if not Aim.scoped then return end
	local new = math.clamp(Aim.zoom + d, 0, 1)
	if new ~= Aim.zoom then Audio.play("zoom", 1 + new * 0.5) end
	Aim.zoom = new
end

local function release()
	-- hand the camera back behind the character, facing the same way
	owned = false
	local cam = workspace.CurrentCamera
	local r = rootPart()
	if r then
		local f = CFrame.new(r.Position + Vector3.new(0, 1.5, 0)) * CFrame.fromOrientation(math.clamp(pitch, -0.7, 0.3), yaw, 0)
		cam.CFrame = f * CFrame.new(0, 0, 12)
	end
	cam.CameraType = Enum.CameraType.Custom
	cam.FieldOfView = HUB_FOV
	UIS.MouseBehavior = Enum.MouseBehavior.Default
	UIS.MouseIconEnabled = true
end

local function step(dt: number)
	local cam = workspace.CurrentCamera
	local g = Gunner.localGunner()
	local root = rootPart()
	kick:step(dt); shake:step(dt)
	local shakeCF = CFrame.Angles(math.rad(shake.p.X), math.rad(shake.p.Y), math.rad(shake.p.Z))

	if override then
		owned = true
		cam.CameraType = Enum.CameraType.Scriptable
		ScopeUi.show(false)
		local cf, f = override(dt)
		cam.CFrame = cf * shakeCF
		cam.FieldOfView = f
		if g then
			Gunner.setHidden(g, false)
			Gunner.update(g, dt, if root then root.CFrame else cf, Aim.scoped, 0, cf)
		end
		return
	end
	if Aim.scoped and not root then Aim.setScoped(false) end

	alpha.target = if Aim.scoped then 1 - 0.46 * Aim.reloadPeek else 0
	local a = math.clamp(alpha:step(dt), 0, 1)
	local w = Aim.weapon()
	if not Aim.scoped and a < 0.03 then
		if owned then ScopeUi.show(false); release() end
		Aim.target, Aim.targetDist = nil, nil
		if g then
			Gunner.setHidden(g, false)
			Gunner.update(g, dt, if root then root.CFrame else cam.CFrame, false, 0, cam.CFrame)
		end
		if kick.p.Magnitude > 0.01 or shake.p.Magnitude > 0.01 then cam.CFrame *= CFrame.Angles(math.rad(kick.p.X * 0.4), math.rad(kick.p.Y * 0.4), 0) * shakeCF end
		return
	end
	if not root then return end
	owned = true
	cam.CameraType = Enum.CameraType.Scriptable
	if Aim.scoped and not Aim.menuOpen then
		UIS.MouseBehavior = Enum.MouseBehavior.LockCenter
		UIS.MouseIconEnabled = false
	end

	-- look input
	local f = cam.FieldOfView
	local gain = f / HUB_FOV * State.setting("sens")
	local flip = if State.setting("invert") then -1 else 1
	if Aim.scoped then
		if UIS.MouseBehavior == Enum.MouseBehavior.LockCenter then
			local d = UIS:GetMouseDelta()
			look += Vector2.new(d.X, d.Y) * 0.0042
		end
		-- thumbs get a little friction while the dot is on an animal
		local assist = if Aim.target then 0.55 else 1
		if stick.Magnitude > 0.14 then
			local m = (stick.Magnitude - 0.14) / 0.86
			look += Vector2.new(stick.X, -stick.Y) / stick.Magnitude * m ^ 1.8 * 3.4 * dt * assist
		end
		yaw -= look.X * gain
		pitch = math.clamp(pitch - look.Y * gain * flip, -1.25, 1.1)
	end
	look = Vector2.zero

	-- breathing: a slow figure of eight, stilled while holding breath
	local t = os.clock()
	if holding and Aim.steady > 0 then
		Aim.steady = math.max(0, Aim.steady - dt / 3.2)
		if Aim.steady == 0 then holding = false end
	elseif not holding then
		Aim.steady = math.min(1, Aim.steady + dt / 4)
	end
	local calm = if holding then 0.12 else 1
	local amp = math.rad(0.3) * w.sway * calm * math.sqrt(f / 34)
	local bx, by = math.sin(t * 1.15) * amp + math.sin(t * 2.7) * amp * 0.25, math.sin(t * 2.3 + 0.6) * amp * 0.62
	local dir = CFrame.fromOrientation(pitch + by + math.rad(kick.p.X * 0.12), yaw + bx + math.rad(kick.p.Y * 0.1), math.rad(kick.p.Z * 0.05))
	local eye = CFrame.new(Aim.eye()) * dir

	local e = Util.inOut(math.clamp(a * 1.9, 0, 1))
	if Aim.scoped then
		cam.CFrame = fromCF:Lerp(eye, e) * shakeCF
	else
		local back = CFrame.new(root.Position + Vector3.new(0, 1.5, 0)) * CFrame.fromOrientation(math.clamp(pitch, -0.7, 0.3), yaw, 0) * CFrame.new(0, 0, 12)
		cam.CFrame = back:Lerp(eye, e) * shakeCF
	end
	local glass = math.clamp((a - 0.72) / 0.2, 0, 1)
	fov.target = if glass > 0 then zoomFov() else HUB_FOV - 10 * e
	cam.FieldOfView = math.clamp(fov:step(dt), 1, 120)

	-- body follows the aim so others see where you point
	root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, yaw, 0)

	if g then
		Gunner.setHidden(g, glass > 0.35)
		Gunner.update(g, dt, dir + eye.Position, true, if glass > 0.35 then 1 else a, cam.CFrame)
	end
	ScopeUi.show(glass > 0, w.glow)
	if glass > 0 then ScopeUi.iris(glass) end

	-- what is under the dot
	local range = Aim.range()
	local ray = cam.CFrame.LookVector
	local hit = workspace:Raycast(eye.Position, ray * 2400, rayParams)
	local v, d = CreatureView.pick(eye.Position, ray, 2200)
	local wall = if hit then hit.Distance else math.huge
	if v and d > wall + 5 then v = nil end
	Aim.target = v
	Aim.targetDist = if v then d elseif hit then wall else nil
	Aim.ground = if hit then hit.Position else nil
	local z = if v then v.cf.Position.Z elseif hit then hit.Position.Z else (eye.Position + ray * range).Z
	Aim.biome = World.biomeAt(math.min(z, -1))
	if glass > 0 and ScopeUi.target(v, Aim.targetDist, range, Aim.magnification(), Aim.biome.id) then Audio.play("lock") end
	ScopeUi.breath(Aim.steady, holding)
end

function Aim.start()
	rayParams.FilterType = Enum.RaycastFilterType.Include
	rayParams.FilterDescendantsInstances = { workspace:WaitForChild("Map") }
	Aim.rayParams = rayParams
	RunService:BindToRenderStep("ShootForAim", Enum.RenderPriority.Camera.Value + 1, step)

	local rmbAt = 0
	UIS.InputBegan:Connect(function(input, processed)
		local kc, ty = input.KeyCode, input.UserInputType
		if ty == Enum.UserInputType.Touch then
			if not processed then touches[input] = input.Position end
			return
		end
		if processed or Aim.menuOpen then return end
		if ty == Enum.UserInputType.MouseButton2 then
			local r = rootPart()
			-- on the deck RMB is the scope; back on the plaza it stays Roblox's camera drag
			if Aim.scoped or (r and r.Position.Z < 14) then
				rmbAt = os.clock()
				Aim.setScoped(not Aim.scoped or State.setting("holdScope"))
			end
		elseif kc == Enum.KeyCode.Q then Aim.setScoped(not Aim.scoped)
		elseif kc == Enum.KeyCode.ButtonL2 then Aim.setScoped(not Aim.scoped or State.setting("holdScope"))
		elseif kc == Enum.KeyCode.ButtonB and Aim.scoped then Aim.setScoped(false)
		elseif ty == Enum.UserInputType.MouseButton1 or kc == Enum.KeyCode.ButtonR2 then if Aim.onFire then Aim.onFire() end
		elseif kc == Enum.KeyCode.R or kc == Enum.KeyCode.ButtonX then if Aim.onReload then Aim.onReload() end
		elseif kc == Enum.KeyCode.LeftShift or kc == Enum.KeyCode.ButtonL3 then holding = Aim.scoped
		elseif kc == Enum.KeyCode.DPadUp or kc == Enum.KeyCode.E then Aim.addZoom(0.25)
		elseif kc == Enum.KeyCode.DPadDown or kc == Enum.KeyCode.Z then Aim.addZoom(-0.25) end
	end)
	UIS.InputEnded:Connect(function(input)
		touches[input] = nil
		pinch = nil
		local kc = input.KeyCode
		if kc == Enum.KeyCode.LeftShift or kc == Enum.KeyCode.ButtonL3 then holding = false
		elseif kc == Enum.KeyCode.Thumbstick2 then stick = Vector3.zero
		elseif State.setting("holdScope") and Aim.scoped and (input.UserInputType == Enum.UserInputType.MouseButton2 or kc == Enum.KeyCode.ButtonL2) and os.clock() - rmbAt > 0.05 then Aim.setScoped(false) end
	end)
	UIS.InputChanged:Connect(function(input, processed)
		if input.UserInputType == Enum.UserInputType.MouseWheel and not processed then Aim.addZoom(input.Position.Z * 0.14)
		elseif input.KeyCode == Enum.KeyCode.Thumbstick2 then stick = input.Position
		elseif input.UserInputType == Enum.UserInputType.Touch and touches[input] and Aim.scoped then
			local n, other = 0, nil :: InputObject?
			for t in touches do
				n += 1
				if t ~= input then other = t end
			end
			if n >= 2 and other then
				local gap = (input.Position - other.Position).Magnitude
				if pinch then Aim.addZoom((gap - pinch) * 0.004) end
				pinch = gap
			else
				local d = input.Position - touches[input]
				look += Vector2.new(d.X, d.Y) * 0.0062 * (if Aim.target then 0.6 else 1)
			end
			touches[input] = input.Position
		end
	end)
	UIS.WindowFocusReleased:Connect(function() holding = false; stick = Vector3.zero end)
	player.CharacterRemoving:Connect(function()
		savedSpeed = nil
		Aim.setScoped(false)
	end)
end
Aim.rayParams = rayParams
return Aim
