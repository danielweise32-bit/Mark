--!nocheck
-- lune run tools/bake.luau  ->  assets/baked/{Map,Assets}.rbxm
local roblox, fs = require("@lune/roblox"), require("@lune/fs")
local Instance = roblox.Instance
local Rig = require("../art/rig")
fs.writeDir("assets/baked")
local map = Instance.new("Folder"); map.Name = "Map"
local marks = require("../art/map").build(map)
local spawn = Instance.new("SpawnLocation"); spawn.Name = "PlazaSpawn"; spawn.Anchored = true; spawn.Size = roblox.Vector3.new(10, 1, 10); spawn.CFrame = roblox.CFrame.new(0, 64.4, 86); spawn.Transparency = 1; spawn.CanCollide = false; spawn.CanQuery = false; spawn.Duration = 0; spawn.Parent = map
fs.writeFile("assets/baked/Map.rbxm", roblox.serializeModel({ map }))
local assets = Instance.new("Folder"); assets.Name = "Assets"
local cr = Instance.new("Folder"); cr.Name = "Creatures"; cr.Parent = assets
for _, f in { "meadow", "reef", "frost", "volcano", "celestial" } do
	for _, def in require("../art/creatures/" .. f) do local m = Rig.creature(def); m.Parent = cr end
end
local we = Instance.new("Folder"); we.Name = "Weapons"; we.Parent = assets
local W = require("../art/weapons")
for _, id in W.order do W.build[id]().model.Parent = we end
fs.writeFile("assets/baked/Assets.rbxm", roblox.serializeModel({ assets }))
print("baked map parts:", marks.total, " creatures:", #cr:GetChildren(), " weapons:", #we:GetChildren())
