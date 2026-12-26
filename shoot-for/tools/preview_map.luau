--!nocheck
local roblox, fs, serde, process = require("@lune/roblox"), require("@lune/fs"), require("@lune/serde"), require("@lune/process")
local Map, dump = require("../art/map"), require("./dump")
local root = roblox.Instance.new("Model")
local marks = Map.build(root)
for k, v in marks do print(k, v) end
local tex = 0
for _, d in root:GetDescendants() do if d.ClassName == "Texture" then tex += 1 end end
print("textures", tex)
fs.writeFile(process.args[1], serde.encode("json", dump.parts(root)))
