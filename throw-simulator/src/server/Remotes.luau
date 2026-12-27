-- Creates everything the server and the clients talk through.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local folder = Instance.new("Folder")
folder.Name = "ThrowRemotes"
local Remotes = { folder = folder }

-- the client asks, the server answers
for _, name in { "Throw", "Land", "Shop", "Animals", "Travel", "Use", "Claim", "Hello" } do
	local r = Instance.new("RemoteFunction")
	r.Name = name
	r.Parent = folder
	Remotes[name] = r
end
-- one-way messages
for _, name in { "State", "Notice", "Rep", "Pick", "Hold", "Trial" } do
	local r = Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = folder
	Remotes[name] = r
end
-- where somebody's food is, many times a second; losing one does not matter
local fly = Instance.new("UnreliableRemoteEvent")
fly.Name = "Fly"
fly.Parent = folder
Remotes.Fly = fly
folder.Parent = ReplicatedStorage

return Remotes
