-- The world around the player: builds the map, keeps the sky, clouds and haze with the camera,
-- opens the gates, lays small studs under your feet, and hands you back out of the lava.
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("ThrowGame")
local Config = require(shared:WaitForChild("Config"))
local Bus = require(shared:WaitForChild("Bus"))
local Sky = require(shared:WaitForChild("Sky"))
local World = require(shared:WaitForChild("World"))
local Eclipse = require(shared:WaitForChild("Eclipse"))
local Layout = require(shared:WaitForChild("Layout"))
local Studs = require(script.Parent:WaitForChild("Studs"))
local V = Vector3.new

local Scene: any = { touch = UserInputService.TouchEnabled and not UserInputService.MouseEnabled }

function Scene.start()
	Lighting.Ambient = Config.LIGHT.Ambient
	Lighting.OutdoorAmbient = Config.LIGHT.Ambient
	Lighting.Brightness = Config.LIGHT.Brightness
	Lighting.ClockTime = Config.LIGHT.ClockTime
	Lighting.GeographicLatitude = 0
	Lighting.GlobalShadows = false
	local root = Instance.new("Folder")
	root.Name = "ThrowScene"
	root.Parent = Workspace
	Scene.root = root
	Scene.sky = Sky.new(root)
	-- the first two are the ones in the screenshot, the rest go round the horizon
	for i, q in { { -0.318, 0.452, -1, 12.5 }, { 0.205, 0.180, -1, 23 }, { -1, 0.3, -0.35, 26 }, { 1, 0.36, -0.2, 22 }, { -0.7, 0.24, 1, 28 }, { 0.5, 0.42, 1, 20 }, { 1, 0.2, 0.8, 24 } } do
		Scene.sky:addCloud(V(q[1], q[2], q[3]), q[4], 2 + i * 3)
	end
	Scene.eclipse = Eclipse.new(root)
	Scene.eclipse:hide()
	Scene.world = World.new(root, Scene.touch)
	Scene.studs = Studs.new(root, Scene.touch)
	Scene.haze = 0.3
	Bus.on("state", function(s: any)
		if Scene.open ~= s.worlds then
			Scene.open = s.worlds
			Scene.world:setOpen(s.worlds)
		end
	end)
	task.spawn(function()
		Scene.world:build()
	end)
end

local function smooth(x: number, a: number, b: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

-- The lava lake of the Volcano burns; you are put back where you last stood safely.
local safe: any = nil
local function lava(dt: number)
	local c = Players.LocalPlayer.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if not root or not hum then
		return
	end
	local p = root.Position
	local d = -p.Z - 6 * 400
	local q = Layout.LAVA
	local over = p.X > q.x0 and p.X < q.x1 and d > q.d0 + 1 and d < q.d1 - 1
	if not over then
		if hum.FloorMaterial ~= Enum.Material.Air then
			safe = root.CFrame
		end
	elseif p.Y < Config.FLOOR_Y + 4.4 and safe then
		root.CFrame = safe
		Bus.say("Too hot! Jump from stone to stone", "bad")
	end
end

-- Runs after the camera has moved.
function Scene.step(dt: number)
	local cam = Workspace.CurrentCamera
	local p = cam.CFrame.Position
	Scene.world:update(p.Z)
	Bus.progress, Bus.ready = Scene.world.progress, Scene.world.ready
	-- clear air over the platform as in the screenshot, thicker down in the valley
	local want = 0.14 + 0.5 * smooth(-p.Z, 20, 260)
	Scene.haze += (want - Scene.haze) * math.min(1, dt * 3)
	Scene.sky:setHaze(math.floor(Scene.haze * 50 + 0.5) / 50)
	Scene.sky:update(cam.CFrame, cam.FieldOfView)
	-- the eclipse hangs over the end of the valley
	local near = smooth(-p.Z, 3900, 4300)
	if near > 0 then
		Scene.eclipse:place(CFrame.new(V(-2, 150, p.Z - 420)), 150 * near)
		Scene.eclipsed = true
	elseif Scene.eclipsed then
		Scene.eclipsed = false
		Scene.eclipse:hide()
	end
	local c = Players.LocalPlayer.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	-- under your feet, or round the food once it has landed
	local F = Bus.flight
	Scene.studs:update(if not Bus.ready then nil elseif Bus.mode == "result" and F and F.spot then F.spot + V(0, 2, 0) elseif Bus.mode == "walk" and root then root.Position else nil)
	lava(dt)
end

-- What can be hit: the solid map and the scenery, but no players and no loose things.
function Scene.solid(): any
	if not Scene.params then
		local q = RaycastParams.new()
		q.FilterType = Enum.RaycastFilterType.Include
		q.FilterDescendantsInstances = { Workspace:WaitForChild("MapSolids"), Scene.world.chunks.root }
		q.RespectCanCollide = true
		Scene.params = q
	end
	return Scene.params
end
-- Height of the ground under a point, or nil.
function Scene.ground(p: Vector3, up: number?): number?
	local r = Workspace:Raycast(p + V(0, up or 6, 0), V(0, -40, 0), Scene.solid())
	return r and r.Position.Y
end
function Scene.near(p: Vector3, reach: number): boolean
	return (Workspace.CurrentCamera.CFrame.Position - p).Magnitude < reach
end
Scene.Layout = Layout

return Scene
