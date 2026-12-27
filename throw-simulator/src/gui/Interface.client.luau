-- Puts the screens together and keeps them moving. The game itself runs in StarterPlayerScripts;
-- both sides share what is going on through the Bus module.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("ThrowGame")
local Bus = require(shared:WaitForChild("Bus"))
local Loading = require(script.Parent:WaitForChild("Loading"))
local Aim = require(script.Parent:WaitForChild("Aim"))
local Hotbar = require(script.Parent:WaitForChild("Hotbar"))
local Around = require(script.Parent:WaitForChild("Around"))
local Flight = require(script.Parent:WaitForChild("Flight"))
local Result = require(script.Parent:WaitForChild("Result"))
local Windows = require(script.Parent:WaitForChild("Windows"))

local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local touch = UserInputService.TouchEnabled and not UserInputService.MouseEnabled

Loading.start(playerGui)
local hud = Aim.new(playerGui)
Hotbar.start(playerGui, touch)
Around.start(playerGui, touch)
Flight.start(playerGui, touch)
Result.start(playerGui)
Windows.start(playerGui, touch)

Bus.on("state", function(s: any, _: any, old: any)
	hud:refresh()
	if old and Bus.mode ~= "fly" then
		hud:earned("coins", if s.coins - old.coins > Bus.info.income * 2 + 0.5 then s.coins - old.coins else 0)
	end
end)
Bus.on("rep", function(gain: number)
	hud:earned("strength", gain)
end)
Bus.on("aim", function(on: boolean)
	hud:aim(on)
end)
Bus.on("verdict", function(value: number)
	hud:verdict(value)
end)
-- the state may have come before this script was ready to listen
if Bus.s then
	Bus.fire("state", Bus.s, Bus.info, nil, nil)
	Bus.fire("hold")
end

RunService.RenderStepped:Connect(function(dt: number)
	-- in flight only the food matters
	local flying = Bus.mode == "fly"
	hud.layer.gui.Enabled = Bus.ready == true and Bus.s ~= nil and not flying
	Hotbar.layer.gui.Enabled = Bus.ready == true and Bus.s ~= nil and (Bus.mode == "walk" or Bus.mode == "throw") and Bus.window == nil
	hud:step(dt)
	Around.step(dt)
	Flight.step(dt)
	Result.step(dt)
	Windows.step()
	Loading.step(dt)
end)
