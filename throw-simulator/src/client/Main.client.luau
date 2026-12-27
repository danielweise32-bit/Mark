-- Starts everything on this client and runs it in a fixed order each frame. Walking, jumping,
-- the camera and the touch controls are Roblox's own.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("ThrowGame")
local Bus = require(shared:WaitForChild("Bus"))
local Rules = require(shared:WaitForChild("Rules"))
local Scene = require(script.Parent:WaitForChild("Scene"))
local Bodies = require(script.Parent:WaitForChild("Bodies"))
local Zoo = require(script.Parent:WaitForChild("Zoo"))
local Field = require(script.Parent:WaitForChild("Field"))
local Thrower = require(script.Parent:WaitForChild("Thrower"))
local ME = Players.LocalPlayer

-- the food in your hand has its own bar at the bottom, and the boards in the lobby rank everybody
task.spawn(function()
	for _ = 1, 20 do
		local ok = pcall(function()
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
			StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
		end)
		if ok then
			break
		end
		task.wait(0.5)
	end
end)

-- What is in the hand. The own screen shows it at once; the server follows.
function Bus.equip(what: string)
	if what == "weight" then
		Bus.hold = "weight"
	else
		Bus.hold, Bus.food = "food", what
	end
	Bus.equipped = os.clock()
	Bus.tell("Hold", what)
	Bus.fire("hold")
end
Bus.on("state", function(s: any, info: any, old: any)
	-- keep what the server says, unless the player has just picked something else
	if not Bus.equipped or os.clock() - Bus.equipped > 0.6 or not old then
		if Bus.hold ~= info.hold or Bus.food ~= s.food then
			Bus.hold, Bus.food = info.hold, s.food
			Bus.fire("hold")
		end
	end
end)

-- Running and jumping get better with shoes and some animals; steering a throw stops the feet.
local function legs()
	local c = ME.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if hum and Bus.s then
		local b = Rules.bonus(Bus.s)
		local still = Bus.mode == "fly" or Bus.mode == "throw" or Bus.mode == "result"
		local speed, jump = if still then 0 else Rules.walkSpeed(b), if still then 0 else Rules.jumpHeight(b)
		if hum.UseJumpPower then
			hum.UseJumpPower = false
		end
		if math.abs(hum.WalkSpeed - speed) > 0.01 then
			hum.WalkSpeed = speed
		end
		if math.abs(hum.JumpHeight - jump) > 0.01 then
			hum.JumpHeight = jump
		end
	end
end

Scene.start()
task.spawn(Zoo.start)
RunService.Stepped:Connect(function(_: number, dt: number)
	Bodies.joints(dt)
end)
RunService:BindToRenderStep("ThrowGame", Enum.RenderPriority.Camera.Value + 5, function(dt: number)
	legs()
	Bodies.step(dt)
	Thrower.step(dt) -- moves the camera while food is in the air
	Scene.step(dt)
	Field.step(dt)
	Zoo.step(dt)
end)
task.spawn(function()
	while not Bus.ask("Hello") do
		task.wait(2)
	end
end)
