--!nocheck
local fs, serde, process = require("@lune/fs"), require("@lune/serde"), require("@lune/process")
local W, dump = require("../art/weapons"), require("./dump")
local out = {}
for _, id in W.order do
	local w = W.build[id]()
	print(id, w.n)
	table.insert(out, { name = id, parts = dump.parts(w.model) })
end
fs.writeFile(process.args[1], serde.encode("json", out))
