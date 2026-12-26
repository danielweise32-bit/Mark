-- The nineteen areas, in flight order. `to` is the world Z where the area ends. The camera
-- covers 2700 studs per second and the label changes as it crosses each boundary; both were
-- measured from the recording, frame by frame.
local hex = Color3.fromHex
local Zones = {}

local function zone(name: string, symbol: string, labelColor: string, to: number, check: number, pal: any)
	local p = {}
	for k, v in pal do
		p[k] = { hex(v[1]), hex(v[2]) }
	end
	table.insert(Zones, { name = name, symbol = symbol, labelColor = hex(labelColor), from = 0, to = to, check = check, pal = p })
end

-- pal: floor / wall / lip / ledge / upper / rim, each a pair of close shades
zone("Forest", "🌱", "7BE04B", -144, 4, { floor = { "74DC23", "8FE32B" }, wall = { "653A24", "7A4928" }, lip = { "33C70A", "49D90E" }, ledge = { "3FCB18", "55DB25" }, upper = { "5F3727", "6C4230" }, rim = { "36C312", "49D61C" } })
zone("Savanna", "☀️", "F0A63A", -241, 4, { floor = { "D6BE36", "DCC842" }, wall = { "743844", "84434F" }, lip = { "7E8620", "9AA02C" }, ledge = { "9AB02A", "AABE38" }, upper = { "7A3B48", "8A4654" }, rim = { "8A9226", "A2AA30" } })
zone("Desert", "🌵", "F0C040", -308, 4, { floor = { "E2CF94", "EBDCA8" }, wall = { "A6C28A", "B8D29C" }, lip = { "BFD68A", "D2E49E" }, ledge = { "DCD69A", "E6E0AA" }, upper = { "A9C58E", "BBD5A0" }, rim = { "C6DA90", "D6E6A4" } })
zone("Jungle", "🌴", "4CD04A", -480, 8, { floor = { "2FC13C", "3FD24A" }, wall = { "35262B", "443036" }, lip = { "25B73E", "36CF52" }, ledge = { "2BBA3C", "3ACB4A" }, upper = { "3A2A30", "48343A" }, rim = { "25B73E", "36CF52" } })
zone("Ocean", "🌊", "5CB8F0", -768, 8, { floor = { "E6D898", "EFE4AE" }, wall = { "1C78D8", "2486E4" }, lip = { "CFD484", "E2E49E" }, ledge = { "DED890", "E9E4A4" }, upper = { "2484DA", "3096EA" }, rim = { "CFD484", "E2E49E" } })
zone("Mountains", "⛰️", "B4B6C6", -1040, 8, { floor = { "BFE2D0", "CEECDC" }, wall = { "52649E", "6277B0" }, lip = { "56B48A", "88DCB4" }, ledge = { "AEDCC0", "BEE6CE" }, upper = { "566AA2", "667BB4" }, rim = { "57B98A", "86D9AC" } })
zone("Taiga", "🌲", "4FC268", -1312, 8, { floor = { "2ED83C", "3EE24A" }, wall = { "555E6A", "636C7A" }, lip = { "26BE1E", "3BE02A" }, ledge = { "36D424", "46E034" }, upper = { "59626E", "68717E" }, rim = { "26BE1E", "3BE02A" } })
zone("Winter", "❄️", "E6EEF8", -1672, 8, { floor = { "DCE6EE", "EAF1F6" }, wall = { "56616E", "66717E" }, lip = { "8ACBE6", "C4E6F4" }, ledge = { "DCE8F0", "EAF2F7" }, upper = { "5B6673", "6E7A88" }, rim = { "8ACBE6", "C4E6F4" } })
zone("Prehistoric Forest", "🦕", "C78A4A", -2032, 8, { floor = { "8CE01E", "9CEC2E" }, wall = { "7E4236", "8E4E40" }, lip = { "3CC81E", "5AE434" }, ledge = { "56DC24", "68E834" }, upper = { "834638", "965444" }, rim = { "45CF22", "66E63A" } })
zone("Deep Waters", "🐙", "3C46B4", -2480, 12, { floor = { "36406C", "424E7C" }, wall = { "1E36A6", "2542B8" }, lip = { "222C58", "2C386A" }, ledge = { "2E3A68", "384676" }, upper = { "203AAC", "2846BE" }, rim = { "232C58", "2E3A6C" } })
zone("Hell", "🔥", "F0322C", -2928, 12, { floor = { "4E3458", "5C4066" }, wall = { "1C2450", "242E5E" }, lip = { "F0701C", "FFA83A" }, ledge = { "F28A22", "FFB040" }, upper = { "1E2856", "283264" }, rim = { "F0701C", "FFA83A" } })
zone("Ancient Ruins", "🏛️", "D8C27A", -3472, 12, { floor = { "62E22A", "74EE3C" }, wall = { "B4C4A4", "C6D4B6" }, lip = { "6CD81A", "92F234" }, ledge = { "78E81E", "8CF430" }, upper = { "B8C8A8", "CAD8BA" }, rim = { "6CD81A", "92F234" } })
zone("Mythical Paradise", "🌈", "F070E8", -4096, 12, { floor = { "5420C0", "6A2EDC" }, wall = { "1C1866", "241E78" }, lip = { "2E10C8", "3C1AE4" }, ledge = { "4418D0", "5A2AE8" }, upper = { "1E1A6A", "26207C" }, rim = { "2E10C8", "3C1AE4" } })
zone("Shadow Realm", "🌑", "A85CE0", -5356, 12, { floor = { "3E4566", "484F72" }, wall = { "242550", "2E2D5A" }, lip = { "2B2A50", "36335C" }, ledge = { "4B455E", "564E68" }, upper = { "28284F", "322F58" }, rim = { "453E5A", "4F4664" } })
zone("Harvest Fields", "🌾", "F0963A", -6976, 12, { floor = { "474566", "525072" }, wall = { "1B1A4E", "221F58" }, lip = { "463648", "523F50" }, ledge = { "70494A", "7C5452" }, upper = { "1D1B50", "25215A" }, rim = { "6E494C", "7A5454" } })
zone("Phantom Harbor", "⚓", "4FD8B4", -8596, 12, { floor = { "38507E", "425B8A" }, wall = { "1C2C5A", "223566" }, lip = { "2E3454", "384060" }, ledge = { "4A4458", "565064" }, upper = { "1E3064", "263A70" }, rim = { "243C80", "2A4690" } })
zone("Nuclear Wasteland", "☢️", "8EF03C", -10900, 12, { floor = { "5C6058", "6A6C60" }, wall = { "191E4C", "20265A" }, lip = { "30403E", "3E4E46" }, ledge = { "44503A", "5C662E" }, upper = { "1B2152", "232A60" }, rim = { "35466E", "3E507A" } })
zone("Cursed Carnival", "🎪", "E02C84", -13276, 12, { floor = { "74485C", "825468" }, wall = { "19155E", "1F1A6A" }, lip = { "38284E", "4C3450" }, ledge = { "744452", "83525C" }, upper = { "1A1662", "201B70" }, rim = { "643A72", "70447E" } })
zone("Eclipse Kingdom", "👑", "F4C430", -15780, 12, { floor = { "C99C72", "E0BC90" }, wall = { "7A68E0", "8C7AEE" }, lip = { "E6DCC0", "F2EAD2" }, ledge = { "E6DCC0", "F2EAD2" }, upper = { "B8A46C", "C8B47C" }, rim = { "C4A8E8", "D6BCF4" } })

-- Lane floors change shade inside an area, with a white line at every step:
-- { distance into the area, dark, light }
local BANDS = {
	Savanna = { { 0, "D6BE36", "DCC842" }, { 22, "DDAC38", "E2B644" }, { 55, "D88E48", "E09C56" } },
	Desert = { { 0, "E2CF94", "EBDCA8" }, { 33, "E6D49E", "F0E2B4" } },
	Jungle = { { 0, "2FD83C", "42E64C" }, { 80, "2BD07A", "3BDC8A" } },
	Taiga = { { 0, "2ED83C", "3EE24A" }, { 136, "2FD08C", "40DC9C" } },
	["Prehistoric Forest"] = { { 0, "84E01E", "96EC2E" }, { 180, "B4E626", "C4F03A" } },
	["Deep Waters"] = { { 0, "3A4A7C", "46588A" }, { 144, "44507E", "4F5C8C" }, { 288, "4A4E7C", "565A88" } },
	Hell = { { 0, "5C3E6A", "6A4A78" }, { 224, "644062", "724C70" } },
	["Ancient Ruins"] = { { 0, "78EE28", "8AF83C" }, { 180, "4CEE62", "5EF872" }, { 360, "30E8A0", "44F4B0" } },
	["Mythical Paradise"] = { { 0, "4A20D8", "6236EE" }, { 208, "5624D4", "7032E8" }, { 416, "8A22E0", "A836F0" } },
	["Shadow Realm"] = { { 0, "3E4566", "484F72" }, { 312, "3C4A70", "46557C" }, { 624, "44486C", "4E5278" }, { 936, "4A4668", "545072" } },
	["Harvest Fields"] = { { 0, "5E4C60", "6A566A" }, { 400, "524A66", "5E5472" }, { 800, "3C4C74", "465880" }, { 1200, "5E4C60", "6A566A" } },
	["Phantom Harbor"] = { { 0, "384E78", "425A84" }, { 540, "3E5C90", "4A6A9C" }, { 1080, "4A5E86", "566A92" } },
	["Nuclear Wasteland"] = { { 0, "666A5E", "747666" }, { 420, "384A7C", "425688" }, { 1000, "3A5478", "446084" }, { 1600, "40506C", "4A5C78" } },
	["Cursed Carnival"] = { { 0, "74485C", "825468" }, { 660, "4A3E88", "564A96" }, { 1500, "7C5060", "8C5E68" } },
}

local z = 0
for _, d in Zones do
	d.from = z
	z = d.to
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
