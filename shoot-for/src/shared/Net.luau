--!strict
-- Remote registry. The server creates every remote once at boot; clients only ever wait for them.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Net = {}
-- client -> server requests (all rate limited and validated in server/Guard)
Net.Requests = { "Ready", "Fire", "Reload", "Buy", "Equip", "Upgrade", "Unlock", "Place", "Store", "Sell", "BuySlot", "PlaceBest", "Setting", "Aim" }
-- server -> client facts
Net.Events = { "State", "Creatures", "ShotResult", "ShotFx", "Toast", "Sanctuary" }

local folder: Folder
if RunService:IsServer() then
	folder = Instance.new("Folder")
	folder.Name = "Remotes"
	for _, list in { Net.Requests, Net.Events } do
		for _, name in list do
			local r = Instance.new("RemoteEvent")
			r.Name = name
			r.Parent = folder
		end
	end
	folder.Parent = ReplicatedStorage
else
	folder = ReplicatedStorage:WaitForChild("Remotes") :: Folder
end
function Net.get(name: string): RemoteEvent
	return folder:WaitForChild(name) :: RemoteEvent
end
return Net
