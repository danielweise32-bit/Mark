-- The twelve worlds as the valley shows them: colours, symbol, and how the lane floor changes.
-- The order is that of Data.WORLDS; each is Data.LENGTH studs long.
local Data = require(script.Parent.Data)
local hex = Color3.fromHex
local Zones = {}

local function zone(name: string, symbol: string, labelColor: string, check: number, pal: any)
	local p = {}
	for k, v in pal do
		p[k] = { hex(v[1]), hex(v[2]) }
	end
	local i = #Zones
	table.insert(Zones, { name = name, symbol = symbol, labelColor = hex(labelColor), from = -i * Data.LENGTH, to = -(i + 1) * Data.LENGTH, check = check, pal = p })
end

-- pal: floor / wall / lip / ledge / upper / rim, each a pair of close shades
zone("Forest", "🌱", "7BE04B", 4, { floor = { "74DC23", "8FE32B" }, wall = { "653A24", "7A4928" }, lip = { "33C70A", "49D90E" }, ledge = { "3FCB18", "55DB25" }, upper = { "5F3727", "6C4230" }, rim = { "36C312", "49D61C" } })
zone("Savanna", "☀️", "F0A63A", 8, { floor = { "D6BE36", "DCC842" }, wall = { "743844", "84434F" }, lip = { "7E8620", "9AA02C" }, ledge = { "9AB02A", "AABE38" }, upper = { "7A3B48", "8A4654" }, rim = { "8A9226", "A2AA30" } })
zone("Desert", "🌵", "F0C040", 8, { floor = { "E2CF94", "EBDCA8" }, wall = { "A6C28A", "B8D29C" }, lip = { "BFD68A", "D2E49E" }, ledge = { "DCD69A", "E6E0AA" }, upper = { "A9C58E", "BBD5A0" }, rim = { "C6DA90", "D6E6A4" } })
zone("Jungle", "🌴", "4CD04A", 8, { floor = { "2FC13C", "3FD24A" }, wall = { "35262B", "443036" }, lip = { "25B73E", "36CF52" }, ledge = { "2BBA3C", "3ACB4A" }, upper = { "3A2A30", "48343A" }, rim = { "25B73E", "36CF52" } })
zone("Ocean", "🌊", "5CB8F0", 8, { floor = { "E6D898", "EFE4AE" }, wall = { "1C78D8", "2486E4" }, lip = { "CFD484", "E2E49E" }, ledge = { "DED890", "E9E4A4" }, upper = { "2484DA", "3096EA" }, rim = { "CFD484", "E2E49E" } })
zone("Winter", "❄️", "E6EEF8", 8, { floor = { "DCE6EE", "EAF1F6" }, wall = { "56616E", "66717E" }, lip = { "8ACBE6", "C4E6F4" }, ledge = { "DCE8F0", "EAF2F7" }, upper = { "5B6673", "6E7A88" }, rim = { "8ACBE6", "C4E6F4" } })
zone("Volcano", "🔥", "F0322C", 8, { floor = { "4E3458", "5C4066" }, wall = { "2A2458", "30295E" }, lip = { "EE5236", "FF8A4E" }, ledge = { "F2743A", "FF9E50" }, upper = { "2A2458", "30295E" }, rim = { "E85A34", "FA8A48" } })
zone("Ancient Ruins", "🏛️", "D8C27A", 8, { floor = { "62E22A", "74EE3C" }, wall = { "B4C4A4", "C6D4B6" }, lip = { "6CD81A", "92F234" }, ledge = { "78E81E", "8CF430" }, upper = { "B8C8A8", "CAD8BA" }, rim = { "6CD81A", "92F234" } })
zone("Mythical Paradise", "🌈", "F070E8", 8, { floor = { "5420C0", "6A2EDC" }, wall = { "1C1866", "241E78" }, lip = { "2E10C8", "3C1AE4" }, ledge = { "4418D0", "5A2AE8" }, upper = { "1E1A6A", "26207C" }, rim = { "2E10C8", "3C1AE4" } })
zone("Nuclear Wasteland", "☢️", "8EF03C", 8, { floor = { "5C6058", "6A6C60" }, wall = { "1E2450", "242A5A" }, lip = { "24324C", "2E3E54" }, ledge = { "34464C", "48584A" }, upper = { "20275A", "272E64" }, rim = { "2C3C68", "344674" } })
zone("Cursed Carnival", "🎪", "E02C84", 8, { floor = { "74485C", "825468" }, wall = { "1C1870", "211D78" }, lip = { "2A2160", "362B6A" }, ledge = { "5C3C6A", "6A4672" }, upper = { "1D1A74", "231F7E" }, rim = { "4A3478", "543C82" } })
zone("Eclipse Kingdom", "👑", "F4C430", 8, { floor = { "C99C72", "E0BC90" }, wall = { "7A68E0", "8C7AEE" }, lip = { "E6DCC0", "F2EAD2" }, ledge = { "E6DCC0", "F2EAD2" }, upper = { "B8A46C", "C8B47C" }, rim = { "C4A8E8", "D6BCF4" } })

-- Lane floors change shade inside a world, with a white line at every step:
-- { distance into the world, dark, light }
local BANDS = {
	Savanna = { { 0, "D6BE36", "DCC842" }, { 96, "DDAC38", "E2B644" }, { 232, "D88E48", "E09C56" } },
	Desert = { { 0, "E2CF94", "EBDCA8" }, { 200, "E6D49E", "F0E2B4" } },
	Jungle = { { 0, "2FD83C", "42E64C" }, { 200, "2BD07A", "3BDC8A" } },
	Volcano = { { 0, "5C3E6A", "6A4A78" }, { 224, "644062", "724C70" } },
	["Ancient Ruins"] = { { 0, "78EE28", "8AF83C" }, { 136, "4CEE62", "5EF872" }, { 272, "30E8A0", "44F4B0" } },
	["Mythical Paradise"] = { { 0, "4A20D8", "6236EE" }, { 136, "5624D4", "7032E8" }, { 272, "8A22E0", "A836F0" } },
	["Nuclear Wasteland"] = { { 0, "666A5E", "747666" }, { 136, "384A7C", "425688" }, { 272, "3A5478", "446084" } },
	["Cursed Carnival"] = { { 0, "74485C", "825468" }, { 136, "4A3E88", "564A96" }, { 272, "7C5468", "8A6072" } },
}
for _, d in Zones do
	local b = BANDS[d.name]
	if b then
		d.bands = {}
		for i, v in b do
			local stop = if b[i + 1] then d.from - b[i + 1][1] else d.to
			d.bands[i] = { from = d.from - v[1], to = stop, floor = { hex(v[2]), hex(v[3]) } }
		end
	end
end
return Zones
