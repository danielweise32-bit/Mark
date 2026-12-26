--!strict
-- Client boot. Every listener is connected before Ready is sent, so the first world snapshot
-- can never arrive early. Nothing here waits on content: the rifle is usable as soon as data is.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local StarterGui = game:GetService("StarterGui")
local Net = require(Shared.Net)
local Client = script.Parent
local State = require(Client.State)
local Audio = require(Client.Audio)
local Vfx = require(Client.Vfx)
local CreatureView = require(Client.CreatureView)
local Gunner = require(Client.Gunner)
local Aim = require(Client.Aim)
local Shot = require(Client.Shot)
local Ambience = require(Client.Ambience)
local Sanctuary = require(Client.Sanctuary)
local Ui = Client.ui
local ScopeUi = require(Ui.ScopeUi)
local Cinema = require(Ui.Cinema)
local Hud = require(Ui.Hud)
local Menus = require(Ui.Menus)

Audio.start()
Vfx.start()
CreatureView.start()
Gunner.start()
ScopeUi.start()
Cinema.start()
Aim.start()
Shot.start()
Ambience.start()
Sanctuary.start()
Hud.open = Menus.open
Hud.start()
Menus.start()
State.start()
Net.get("Ready"):FireServer()

-- built-in backpack and health bar have no job here; chat and player list stay
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
end)
