-- What every player looks like beyond their avatar: the food or weight in their hands, the
-- arms that lift and throw, the animals that walk behind them, and the food others have in the air.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("ThrowGame")
local Bus = require(shared:WaitForChild("Bus"))
local Data = require(shared:WaitForChild("Data"))
local Rules = require(shared:WaitForChild("Rules"))
local Layout = require(shared:WaitForChild("Layout"))
local Foods = require(shared:WaitForChild("Foods"))
local Beasts = require(shared:WaitForChild("Beasts"))
local Scene = require(script.Parent:WaitForChild("Scene"))
local V = Vector3.new
local ME = Players.LocalPlayer

local Bodies: any = { all = {} }
Bodies.WINDUP = 0.5 -- seconds from the click to the food leaving the hand
local FLIES = { dragon = 3, owl = 4, bee = 3.2, octopus = 1.4 } -- how high they float
Bodies.FLIES = FLIES

-- How big an animal is drawn: small ones are easy to see, large ones do not block the view.
function Bodies.size(puppet: any, tall: number): number
	return tall / math.max(puppet.height, puppet.width * 0.9, puppet.length * 0.8)
end

---------------------------------------------------------------- one player
local function find(player: any): any
	local rec = Bodies.all[player]
	if not rec then
		rec = { player = player, pets = {}, act = player:GetAttribute("Act"), clock = 0, seed = player.UserId % 97 }
		Bodies.all[player] = rec
	end
	local c = player.Character
	if rec.char ~= c then
		rec.char = c
		rec.root = nil
	end
	if c and not rec.root then
		local root, hum = c:FindFirstChild("HumanoidRootPart"), c:FindFirstChildOfClass("Humanoid")
		local torso = c:FindFirstChild("Torso")
		if root and hum then
			rec.r6 = torso ~= nil
			local ra, la = c:FindFirstChild("RightUpperArm"), c:FindFirstChild("LeftUpperArm")
			rec.right = if torso then torso:FindFirstChild("Right Shoulder") else ra and ra:FindFirstChild("RightShoulder")
			rec.left = if torso then torso:FindFirstChild("Left Shoulder") else la and la:FindFirstChild("LeftShoulder")
			rec.rightHand = c:FindFirstChild(if torso then "Right Arm" else "RightHand")
			rec.leftHand = c:FindFirstChild(if torso then "Left Arm" else "LeftHand")
			if rec.right and rec.left and rec.rightHand and rec.leftHand then
				rec.root, rec.hum = root, hum
			end
		end
	end
	return if rec.root and rec.root.Parent then rec else nil
end
Bodies.find = find

-- "throw" or "lift": plays the movement of the arms.
function Bodies.act(player: any, what: string)
	local rec = Bodies.all[player]
	if rec then
		rec.move, rec.moved = what, 0
		rec.side = not rec.side
	end
end
local function smooth(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
-- Shoulder angles, raised forward from hanging down: right, left (nil leaves it to the walk).
local function arms(rec: any): (number?, number?)
	local t = rec.moved or 9
	if rec.move == "throw" and t < Bodies.WINDUP + 0.5 then
		if t < Bodies.WINDUP * 0.7 then
			local u = smooth(t / (Bodies.WINDUP * 0.7))
			return 0.55 - 1.5 * u, 0.2 + 1.5 * u -- back and down, the other arm points ahead
		end
		local u = smooth((t - Bodies.WINDUP * 0.7) / (Bodies.WINDUP * 0.42))
		local back = smooth((t - Bodies.WINDUP - 0.2) / 0.3)
		return (-0.95 + 3.55 * u) * (1 - back), 1.7 * (1 - u)
	end
	if rec.holding == "weight" then
		local lift = 0
		if rec.move == "lift" and t < Data.REP then
			lift = math.sin(math.clamp(t / Data.REP, 0, 1) * math.pi)
		end
		return 1.25 + 1.75 * lift, if rec.what == 1 then nil else 1.25 + 1.75 * lift
	elseif rec.holding then
		return 0.62, nil
	end
	return nil, nil
end

-- Joints are set between the walk animation and the physics, or the animation would win.
function Bodies.joints(dt: number)
	for _, rec in Bodies.all do
		if rec.root and rec.root.Parent then
			rec.moved = (rec.moved or 9) + dt
			local r, l = arms(rec)
			if r then
				rec.right.Transform = if rec.r6 then CFrame.Angles(0, 0, r) else CFrame.Angles(r, 0, 0)
			end
			if l then
				rec.left.Transform = if rec.r6 then CFrame.Angles(0, 0, -l) else CFrame.Angles(l, 0, 0)
			end
		end
	end
end

local function hand(rec: any, part: any): Vector3
	return part.CFrame * V(0, if rec.r6 then -0.9 else -0.1, 0)
end
function Bodies.hand(rec: any): Vector3
	return hand(rec, rec.rightHand)
end
local function held(rec: any, parts: any, cfs: any)
	local player = rec.player
	local hold = player:GetAttribute("Hold")
	local what = if hold == "weight" then player:GetAttribute("Weight") elseif hold then player:GetAttribute("Food") else nil
	if player == ME then
		-- the own hand does not wait for the server
		hold = Bus.hold or hold
		what = if hold == "weight" then player:GetAttribute("Weight") elseif hold then Bus.food or player:GetAttribute("Food") else nil
		if hold == "food" and Bus.mode ~= "walk" and Bus.mode ~= "throw" then
			hold = nil
		end
	elseif rec.air then
		hold = nil
	end
	if not Scene.near(rec.root.Position, 260) then
		hold = nil
	end
	rec.holding = hold
	rec.what = what
	local key = if hold then hold .. tostring(what) else nil
	if rec.key ~= key then
		rec.key = key
		if rec.held then
			rec.held:destroy()
			rec.held = nil
		end
		if hold and what then
			rec.held = if hold == "weight" then Foods.weight(what, Scene.root) else Foods.new(what, Scene.root)
		end
	end
	if rec.held then
		local turn = rec.root.CFrame.Rotation
		if hold == "weight" and what ~= 1 then
			local mid = (hand(rec, rec.rightHand) + hand(rec, rec.leftHand)) / 2
			rec.held:place(CFrame.new(mid) * turn * CFrame.new(0, -1.4 * 0.72, -0.2), 0.72, parts, cfs)
		else
			rec.held:place(CFrame.new(hand(rec, rec.rightHand)) * turn * CFrame.new(0.05, -0.35, -0.75), if hold == "weight" then 0.7 else 0.6, parts, cfs)
		end
	end
end

---------------------------------------------------------------- animals that follow
local function parse(text: string): any
	local out = {}
	for _, q in string.split(text, ",") do
		local id, level = string.match(q, "^(%w+):(%d+)$")
		if id and Data.animal[id] then
			table.insert(out, { id = id, level = tonumber(level) })
		end
	end
	return out
end
Bodies.parse = parse

-- places beside and behind the player, all in sight of the camera
local PLACE = { { 4.4, 2.6 }, { -4.4, 2.6 }, { 8.4, 3.8 }, { -8.4, 3.8 }, { 12.2, 5.4 }, { -12.2, 5.4 } }
local function pets(rec: any, dt: number, parts: any, cfs: any)
	local text = rec.player:GetAttribute("Team") or ""
	if rec.team ~= text then
		rec.team = text
		local old, new = rec.pets, {}
		for i, q in parse(text) do
			local coat = Rules.coat(q.level)
			local keep
			for k, p in old do
				if p.id == q.id and p.coat == coat then
					keep = table.remove(old, k)
					break
				end
			end
			if not keep then
				keep = { id = q.id, coat = coat, puppet = Beasts.new(q.id, coat, nil), yaw = 0, walk = 0, phase = i * 1.7 }
				keep.k = Bodies.size(keep.puppet, 3.1 + Data.animal[q.id].world * 0.12)
			end
			new[i] = keep
		end
		for _, p in old do
			p.puppet:destroy()
		end
		rec.pets = new
	end
	local root = rec.root.CFrame
	local far = not Scene.near(root.Position, 230)
	local drive = rec.root.AssemblyLinearVelocity
	drive = V(drive.X, 0, drive.Z)
	-- on the throwing platform they wait behind the camera, out of the way
	local wait = if Layout.onPlatform(root.Position) then 13 else 0
	if wait > 0 then
		root = CFrame.new(root.Position)
	end
	for i, p in rec.pets do
		p.puppet:show(if far then nil else Scene.root)
		if far then
			p.pos = nil
			continue
		end
		local q = PLACE[i] or PLACE[1]
		local goal = root * V(q[1], 0, q[2] + wait)
		local at = p.pos
		if not at or (at - goal).Magnitude > 70 then
			at = V(goal.X, rec.root.Position.Y - 3, goal.Z)
			p.yaw = math.atan2(-root.LookVector.X, -root.LookVector.Z)
			p.pos, p.y = at, at.Y
		end
		local flat = V(goal.X - at.X, 0, goal.Z - at.Z)
		local gap = flat.Magnitude
		local speed = 0
		if gap > 0.8 then
			-- as fast as the player, and faster the farther behind
			speed = math.min(math.max(0, drive:Dot(flat / gap)) + gap * 3.4, 70)
			at += flat / gap * math.min(gap, speed * dt)
			local want = math.atan2(-flat.X, -flat.Z)
			p.yaw += ((want - p.yaw + math.pi) % (2 * math.pi) - math.pi) * math.min(1, dt * 10)
		else
			local want = math.atan2(-root.LookVector.X, -root.LookVector.Z)
			p.yaw += ((want - p.yaw + math.pi) % (2 * math.pi) - math.pi) * math.min(1, dt * 3)
		end
		-- the ground is felt for a few times a second, in turn
		p.feel = (p.feel or 0) - dt
		if p.feel <= 0 then
			p.feel = if speed > 4 then 0.06 else 0.4
			local g = Scene.ground(V(at.X, math.max(at.Y, rec.root.Position.Y - 3), at.Z), 6)
			p.floor = if g and math.abs(g - rec.root.Position.Y) < 34 then g else rec.root.Position.Y - 3
		end
		p.y += (p.floor - p.y) * math.min(1, dt * 14)
		p.walk += dt * (3 + speed * 0.42)
		local float = FLIES[p.id]
		local hop = if float then float + 0.5 * math.sin(rec.clock * 2.2 + p.phase) elseif speed > 2 then math.abs(math.sin(p.walk + p.phase)) * 0.9 else 0
		p.pos = V(at.X, p.y, at.Z)
		p.puppet:place(CFrame.new(at.X, p.y + hop, at.Z) * CFrame.Angles(0, p.yaw, 0) * CFrame.Angles(if float or speed < 2 then 0 else 0.1 * math.cos(p.walk + p.phase), 0, 0), p.k, parts, cfs)
	end
end

---------------------------------------------------------------- food that others threw
Bus.hear("Fly", function(player: any, food: string, x: number?, y: number?, z: number?)
	local rec = Bodies.all[player]
	if not rec then
		return
	end
	if not x or not y or not z then
		if rec.air then
			rec.air.puppet:destroy()
			rec.air = nil
		end
		return
	end
	if not rec.air then
		rec.air = { puppet = Foods.new(food, Scene.root), at = V(x, y, z), spin = 0 }
	end
	rec.air.to, rec.air.quiet = V(x, y, z), 0
end)
local function air(rec: any, dt: number, parts: any, cfs: any)
	local a = rec.air
	if a then
		a.quiet += dt
		a.spin += dt * 9
		a.at = a.at:Lerp(a.to, math.min(1, dt * 11))
		a.puppet:place(CFrame.new(a.at) * CFrame.Angles(a.spin, 0, 0), 0.9, parts, cfs)
		if a.quiet > 3 then -- the last message got lost
			a.puppet:destroy()
			rec.air = nil
		end
	end
end

---------------------------------------------------------------- every frame
function Bodies.step(dt: number)
	local parts, cfs = {}, {}
	for _, player in Players:GetPlayers() do
		local rec = find(player)
		if rec then
			rec.clock += dt
			local act = player:GetAttribute("Act")
			if rec.act ~= act then
				rec.act = act
				if player ~= ME and act then
					Bodies.act(player, string.match(act, "^%a+") or "")
				end
			end
			held(rec, parts, cfs)
			pets(rec, dt, parts, cfs)
			air(rec, dt, parts, cfs)
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end
Players.PlayerRemoving:Connect(function(player: any)
	local rec = Bodies.all[player]
	if rec then
		Bodies.all[player] = nil
		if rec.held then
			rec.held:destroy()
		end
		if rec.air then
			rec.air.puppet:destroy()
		end
		for _, p in rec.pets do
			p.puppet:destroy()
		end
	end
end)

return Bodies
