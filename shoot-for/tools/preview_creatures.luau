--!nocheck
local roblox, fs, serde, process = require("@lune/roblox"), require("@lune/fs"), require("@lune/serde"), require("@lune/process")
local Rig, dump = require("../art/rig"), require("./dump")
local out = {}
for _, file in process.args[2]:split(",") do
	for _, def in require("../art/creatures/" .. file) do
		local m, n = Rig.creature(def)
		print(def.id, n)
		table.insert(out, { name = def.id .. " (" .. n .. ")", parts = dump.parts(m) })
	end
end
fs.writeFile(process.args[1], serde.encode("json", out))
