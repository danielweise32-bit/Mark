--!strict
-- Boot order: remotes (created by requiring Net) > data > world > players.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared.Net)
local Server = script.Parent
local Data = require(Server.Data)
local Guard = require(Server.Guard)
local CreatureService = require(Server.CreatureService)
local ChallengeService = require(Server.ChallengeService)
local PlotService = require(Server.PlotService)
local ShotService = require(Server.ShotService)
local EconomyService = require(Server.EconomyService)
local LeaderboardService = require(Server.LeaderboardService)

local ready: { [Player]: boolean } = {}
local function sendWorld(player: Player)
	if not (ready[player] and Data.get(player)) then return end
	Data.sendAll(player)
	Net.get("Creatures"):FireClient(player, { reset = true, add = CreatureService.snapshot(), seg = {}, del = {} })
	PlotService.sendAll(player)
end

local function join(player: Player)
	PlotService.assign(player)
	-- characters spawn immediately; nobody waits on a DataStore to start walking
	player.CharacterAdded:Connect(function(char) PlotService.onCharacter(player, char) end)
	if player.Character then task.spawn(PlotService.onCharacter, player, player.Character) end
	if not Data.load(player) then return end
	ChallengeService.refresh(player)
	EconomyService.syncWeapon(player)
	PlotService.publish(player)
	sendWorld(player)
end

Guard.on("Ready", 1, 2, {}, function(player)
	ready[player] = true
	sendWorld(player)
end)

Data.init()
PlotService.start()
CreatureService.start()
ShotService.start()
EconomyService.start()
LeaderboardService.start()

Players.PlayerAdded:Connect(join)
for _, p in Players:GetPlayers() do task.spawn(join, p) end
Players.PlayerRemoving:Connect(function(player)
	ready[player] = nil
	PlotService.release(player)
end)
