-- Starts the server side: the solid map, the players and their saves, and the regular jobs.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local shared = ReplicatedStorage:WaitForChild("ThrowGame")
local Layout = require(shared:WaitForChild("Layout"))
Layout.solids(Workspace)

local Remotes = require(script.Parent:WaitForChild("Remotes"))
local Profile = require(script.Parent:WaitForChild("Profile"))
local Trials = require(script.Parent:WaitForChild("Trials"))
local Quests = require(script.Parent:WaitForChild("Quests"))
local Shops = require(script.Parent:WaitForChild("Shops"))
local Boards = require(script.Parent:WaitForChild("Boards"))
require(script.Parent:WaitForChild("Throws"))

-- A client says hello once its screen is ready, so no state gets lost on the way.
Remotes.Hello.OnServerInvoke = function(player: any): any
	local t = os.clock()
	while not Profile.get(player) and player.Parent and os.clock() - t < 40 do
		task.wait(0.1)
	end
	local rec = Profile.get(player)
	if rec then
		Profile.push(rec)
	end
	return rec ~= nil
end

Players.PlayerAdded:Connect(Profile.join)
Players.PlayerRemoving:Connect(Profile.leave)
for _, p in Players:GetPlayers() do
	task.spawn(Profile.join, p)
end
game:BindToClose(Profile.closing)

task.spawn(function()
	while true do
		task.wait(Boards.EVERY)
		Boards.refresh()
	end
end)
task.delay(4, Boards.refresh)

while true do
	task.wait(1)
	Profile.tick()
	Trials.tick()
	Quests.tick()
	Shops.tick()
end
