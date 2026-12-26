--!nocheck
-- SUNNY MEADOW. Front of every creature is -Z, feet rest on y = 0. Units are voxels.
local Clovertail = {
	id = "Clovertail", unit = 0.4,
	palette = { fur = "C98B52", light = "E3AE74", dark = "9C6334", cream = "FFF1DA", pink = "F7A3A8", nose = "D9596B", eye = "2A1A16", white = "FFFFFF", leaf = "5CC94A" },
	joints = {
		{ "Body", "Root", { 0, 5, 1 } }, { "Head", "Body", { 0, 9, -5 } },
		{ "EarL", "Head", { -2.5, 14, -6 } }, { "EarR", "Head", { 2.5, 14, -6 } },
		{ "Tail", "Body", { 0, 6, 8 } },
		{ "FL", "Body", { -2.5, 4, -4 } }, { "FR", "Body", { 2.5, 4, -4 } },
		{ "BL", "Body", { -4, 4, 4 } }, { "BR", "Body", { 4, 4, 4 } },
	},
	build = function(S)
		-- pear-shaped body: low chest, high round haunches
		S.Body:e(0, 6, 3, 5, 5, 5.5, "fur"):e(0, 5.5, -2, 4, 4, 5, "fur")
		S.Body:pe(0, 10.5, 3.5, 3, 2, 4, "light"):pe(0, 3.5, -5, 3.2, 4, 3.5, "cream"):pb(-3, 1, -5, 2, 2, 6, "cream")
		-- big soft head with cheeks and a stubby muzzle
		S.Head:e(0, 11, -7, 4.6, 4, 4, "fur", 3):b(-3, 8, -11, 2, 10, -11, "cream"):b(-2, 8, -12, 1, 9, -12, "cream")
		S.Head:pb(-5, 8, -11, 4, 8, -8, "cream"):pb(-2, 14, -9, 1, 15, -5, "light")
		S.Head:d(0, 10.2, -12.2, 1.6, 1, 0.7, "nose"):d(0, 8.6, -12.15, 0.3, 1.2, 0.4, "dark")
		S.Head:d2(4.1, 11.6, -9.2, 1.2, 2.6, 2.2, "eye"):d2(4.6, 12.3, -9.7, 0.5, 0.9, 0.8, "white"):d2(4.25, 11.6, -9.2, 1.4, 2.9, 2.5, "fur", "lid")
		S.Head:d2(4, 9.4, -9.6, 1.3, 1, 1.4, "pink")
		S.Head:d(-0.55, 7.6, -11.8, 0.9, 1.3, 0.5, "white"):d(0.55, 7.6, -11.8, 0.9, 1.3, 0.5, "white")
		-- clover sprig tucked behind one ear
		S.Head:d(3.7, 15.2, -6.6, 0.5, 1.4, 0.5, "leaf"):d(3.0, 16.2, -6.6, 1.3, 1.1, 1.1, "leaf"):d(4.6, 16.2, -6.6, 1.3, 1.1, 1.1, "leaf"):d(3.8, 17.1, -6.6, 1.2, 1.1, 1.1, "leaf")
		for _, s in { { "EarL", -4 }, { "EarR", 1 } } do
			local e, x = S[s[1]], s[2]
			e:b(x, 14, -7, x + 2, 21, -6, "fur"):b(x + 1, 22, -7, x + 1, 22, -6, "dark"):pb(x, 21, -7, x + 2, 21, -6, "dark"):pb(x + 1, 15, -7, x + 1, 20, -7, "pink")
		end
		S.Tail:e(0, 7, 9.5, 2.3, 2.3, 2, "cream", 3)
		for _, s in { { "FL", -4 }, { "FR", 1 } } do
			S[s[1]]:b(s[2], 0, -6, s[2] + 2, 4, -4, "fur"):pb(s[2], 0, -6, s[2] + 2, 1, -4, "cream"):b(s[2], 0, -7, s[2] + 2, 0, -7, "cream")
		end
		for _, s in { { "BL", -6, -5.2 }, { "BR", 3, 5.2 } } do
			S[s[1]]:e(s[3] * 0.92, 4.4, 4, 1.8, 3.4, 3.4, "fur", 3):b(s[2], 0, -1, s[2] + 2, 1, 5, "cream"):pb(s[2], 1, 1, s[2] + 2, 1, 5, "fur")
		end
	end,
}

local Emberfox = {
	id = "Emberfox", unit = 0.42,
	palette = { fur = "F07A2B", light = "FFA04D", dark = "B94E17", cream = "FFF3E2", sock = "3A2620", nose = "20140F", eye = "20140F", white = "FFFFFF", amber = "FFC93C" },
	joints = {
		{ "Body", "Root", { 0, 8, 0 } }, { "Neck", "Body", { 0, 11, -7 } }, { "Head", "Neck", { 0, 14, -9 } }, { "Jaw", "Head", { 0, 12, -11 } },
		{ "EarL", "Head", { -3, 18, -9 } }, { "EarR", "Head", { 3, 18, -9 } },
		{ "Tail", "Body", { 0, 10, 8 } }, { "Tail2", "Tail", { 0, 11, 13 } }, { "Tail3", "Tail2", { 0, 12, 18 } },
		{ "FL", "Body", { -2.5, 7, -5 } }, { "FR", "Body", { 2.5, 7, -5 } }, { "BL", "Body", { -2.5, 7, 6 } }, { "BR", "Body", { 2.5, 7, 6 } },
	},
	build = function(S)
		S.Body:e(0, 9.5, -3, 4, 4, 5.5, "fur", 3):e(0, 9.5, 4, 3.7, 3.7, 5, "fur", 3):pb(-2, 12, -8, 1, 13, 8, "dark"):pb(-3, 6, -8, 2, 6, 6, "cream"):pe(0, 8, -8, 3, 4, 2, "cream")
		S.Neck:e(0, 12, -8, 3, 3.6, 3, "fur", 3):e(0, 10, -9, 2.6, 3, 2.2, "cream", 3)
		-- wedge face: wide cheeks tapering to a fine snout
		S.Head:b(-5, 13, -12, 4, 17, -8, "fur"):b(-4, 18, -11, 3, 18, -8, "fur"):b(-4, 12, -11, 3, 12, -8, "cream")
		S.Head:b(-6, 13, -10, -6, 15, -8, "cream"):b(5, 13, -10, 5, 15, -8, "cream"):pb(-5, 13, -12, -3, 14, -11, "cream"):pb(2, 13, -12, 4, 14, -11, "cream")
		S.Head:b(-2, 13, -15, 1, 15, -13, "fur"):b(-1, 13, -17, 0, 14, -16, "light"):pb(-2, 13, -15, 1, 13, -13, "cream"):pb(-1, 18, -11, 0, 18, -8, "light")
		S.Head:d(0, 14.7, -17.2, 1.5, 1.2, 0.9, "nose")
		S.Head:d2(3, 15.6, -12.2, 1.6, 1.9, 0.6, "white"):d2(2.7, 15.5, -12.35, 1, 1.9, 0.6, "eye"):d2(3.0, 16.1, -12.6, 0.45, 0.5, 0.3, "white"):d2(3, 15.7, -12.4, 1.9, 2.2, 0.8, "fur", "lid")
		S.Head:d2(3.1, 17.1, -12.2, 2, 0.5, 0.6, "dark", nil, { 0, 0, -14 })
		S.Jaw:b(-1, 12, -16, 0, 12, -11, "cream")
		for _, s in { { "EarL", -5, -4 }, { "EarR", 2, 3 } } do
			S[s[1]]:b(s[2], 18, -10, s[2] + 2, 20, -9, "fur"):b(s[3], 21, -10, s[3], 22, -9, "sock"):pb(s[2], 20, -10, s[2] + 2, 20, -9, "sock"):pb(s[3], 18, -10, s[3], 20, -10, "cream")
		end
		S.Tail:e(0, 10.8, 10.5, 2.2, 2.2, 3.6, "fur", 3)
		S.Tail2:e(0, 11.6, 16, 3.4, 3.4, 4, "fur", 3):pb(-1, 14, 12, 0, 15, 20, "dark")
		S.Tail3:e(0, 12.4, 20.5, 3, 3, 4, "light", 3):pb(-4, 8, 21, 3, 16, 25, "cream"):b(-1, 12, 24, 0, 13, 25, "cream")
		for _, s in { { "FL", -4, -6 }, { "FR", 1, -6 }, { "BL", -4, 5 }, { "BR", 1, 5 } } do
			local x, z = s[2], s[3]
			S[s[1]]:b(x, 0, z, x + 2, 8, z + 2, "fur"):pb(x, 0, z, x + 2, 4, z + 2, "sock"):b(x, 0, z - 1, x + 2, 0, z - 1, "sock")
			if z > 0 then S[s[1]]:b(x, 5, z - 1, x + 2, 9, z + 3, "fur") end
		end
	end,
}

local Thornstag = {
	id = "Thornstag", unit = 0.5,
	palette = { fur = "A9683A", light = "C98A55", dark = "6F3F22", cream = "F3DFC1", hoof = "2E211C", antler = "EAD9B0", tip = "FFF7E0", eye = "1C1310", white = "FFFFFF", leaf = "66C23A", bloom = "FF8FB3", nose = "2E1C18" },
	joints = {
		{ "Body", "Root", { 0, 14, 0 } }, { "Neck", "Body", { 0, 17, -7 } }, { "Head", "Neck", { 0, 25, -11 } }, { "Jaw", "Head", { 0, 24, -13 } },
		{ "EarL", "Head", { -3, 27, -10 } }, { "EarR", "Head", { 3, 27, -10 } }, { "Tail", "Body", { 0, 18, 9 } },
		{ "FL", "Body", { -3, 13, -5 } }, { "FR", "Body", { 3, 13, -5 } }, { "BL", "Body", { -3, 13, 6 } }, { "BR", "Body", { 3, 13, 6 } },
		{ "FL2", "FL", { -3, 7, -5 } }, { "FR2", "FR", { 3, 7, -5 } }, { "BL2", "BL", { -3, 7, 7 } }, { "BR2", "BR", { 3, 7, 7 } },
	},
	build = function(S)
		S.Body:e(0, 16, -4, 5, 5.5, 6, "fur", 3):e(0, 16, 4, 4.6, 5, 6, "fur", 3):pb(-3, 20, -9, 2, 21, 9, "dark"):pb(-3, 10, -8, 2, 11, 8, "cream"):pe(0, 16, 10, 3, 4, 2, "cream")
		-- fawn dapples stay on as an adult: one clean row each side
		for _, z in { -3, 1, 5 } do S.Body:d2(4.95, 18, z, 0.5, 1.2, 1.2, "cream"):d2(4.95, 16, z + 2, 0.5, 1, 1, "cream") end
		S.Neck:b(-2, 17, -11, 1, 26, -7, "fur"):b(-3, 15, -10, 2, 20, -6, "fur"):b(-3, 14, -11, 2, 21, -11, "cream"):b(-2, 13, -12, 1, 18, -12, "cream"):pb(-1, 22, -7, 0, 26, -7, "dark")
		S.Head:b(-3, 24, -14, 2, 29, -9, "fur"):b(-2, 24, -18, 1, 26, -15, "light"):b(-2, 25, -20, 1, 26, -19, "cream"):pb(-1, 27, -14, 0, 29, -14, "light"):b(-2, 30, -13, 1, 30, -10, "dark")
		S.Head:d(0, 26.4, -20.2, 2.6, 1.3, 0.8, "nose")
		S.Head:d2(3.05, 27.2, -12.6, 0.6, 2, 1.8, "eye"):d2(3.3, 27.8, -13, 0.3, 0.7, 0.7, "white"):d2(3.15, 27.2, -12.6, 0.7, 2.3, 2.1, "fur", "lid")
		-- branching antlers grown over with blossom
		for _, s in { -1, 1 } do
			local h = S.Head
			local function a(x, y, z, x2, y2, z2, c) h:b(math.min(s * x, s * x2) - (s < 0 and 1 or 0), y, z, math.max(s * x, s * x2) - (s < 0 and 1 or 0), y2, z2, c) end
			a(2, 30, -11, 2, 33, -11, "antler"); a(3, 33, -11, 5, 33, -11, "antler"); a(5, 34, -11, 5, 39, -11, "antler"); a(6, 37, -11, 8, 37, -11, "antler"); a(8, 38, -11, 8, 41, -11, "antler")
			a(3, 34, -12, 3, 36, -12, "antler"); a(3, 37, -12, 3, 37, -12, "tip"); a(5, 40, -11, 5, 41, -11, "tip"); a(8, 42, -11, 8, 42, -11, "tip")
			h:d(s * 6.8, 38.3, -10.5, 2, 1, 1.8, "leaf"):d(s * 4.4, 34.3, -10.4, 1.8, 1, 1.8, "leaf"):d(s * 8.5, 39.8, -9.8, 1.4, 1.4, 0.8, "bloom"):d(s * 5.5, 36, -9.8, 1.4, 1.4, 0.8, "bloom")
		end
		S.Jaw:b(-1, 24, -19, 0, 24, -14, "cream")
		S.EarL:b(-7, 27, -10, -4, 28, -9, "fur"):pb(-6, 27, -10, -4, 27, -10, "cream")
		S.EarR:b(3, 27, -10, 6, 28, -9, "fur"):pb(3, 27, -10, 5, 27, -10, "cream")
		S.Tail:b(-1, 16, 9, 0, 19, 11, "cream"):pb(-1, 19, 9, 0, 19, 11, "dark")
		for _, s in { { "FL", -4, -6 }, { "FR", 1, -6 }, { "BL", -4, 5 }, { "BR", 1, 5 } } do
			local x, z = s[2], s[3]
			local back = z > 0
			S[s[1]]:b(x, 7, z, x + 2, 15, z + 2, "fur")
			if back then S[s[1]]:b(x, 10, z - 1, x + 2, 17, z + 3, "fur"):b(x, 7, z + 1, x + 2, 9, z + 3, "fur") end
			local lz = back and z + 1 or z
			S[s[1] .. "2"]:b(x, 2, lz, x + 1 + (x > 0 and 1 or 0), 7, lz + 1, "light"):b(x, 0, lz - 1, x + 2, 1, lz + 1, "hoof"):pb(x, 5, lz, x + 2, 7, lz + 1, "fur")
		end
	end,
}

return { Clovertail, Emberfox, Thornstag }
