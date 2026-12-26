--!nocheck
local Dawnstrider = {
	id = "Dawnstrider", unit = 0.7,
	palette = { coat = "FBF6FF", shade = "DCD3F2", mane = "FFC94D", mane2 = "FF9DBB", hoof = "F0B13A", eye = "4A2E7F", white = "FFFFFF", wing = "FFFFFF", tip = "BBA8FF", tip2 = "FFD98A", gem = "8BE8FF", nose = "E9C7DE" },
	glow = { gem = true },
	joints = {
		{ "Body", "Root", { 0, 13, 0 } }, { "Neck", "Body", { 0, 16, -7 } }, { "Head", "Neck", { 0, 24, -11 } }, { "Jaw", "Head", { 0, 23, -13 } }, { "EarL", "Head", { -2, 28, -10 } }, { "EarR", "Head", { 2, 28, -10 } },
		{ "Tail", "Body", { 0, 17, 9 } }, { "Tail2", "Tail", { 0, 13, 12 } },
		{ "FL", "Body", { -3, 12, -5 } }, { "FR", "Body", { 3, 12, -5 } }, { "BL", "Body", { -3, 12, 6 } }, { "BR", "Body", { 3, 12, 6 } },
		{ "FL2", "FL", { -3, 6, -5 } }, { "FR2", "FR", { 3, 6, -5 } }, { "BL2", "BL", { -3, 6, 7 } }, { "BR2", "BR", { 3, 6, 7 } },
		{ "WingL", "Body", { -4, 18, -3 } }, { "WingR", "Body", { 4, 18, -3 } }, { "WingL2", "WingL", { -12, 19, -3 } }, { "WingR2", "WingR", { 12, 19, -3 } },
	},
	build = function(S)
		S.Body:e(0, 15, -4, 4.8, 5, 6, "coat", 3):e(0, 15, 4, 4.8, 4.8, 6, "coat", 3):pb(-4, 9, -10, 3, 11, 10, "shade"):d2(4.7, 15.5, 6, 0.5, 2.4, 0.8, "mane"):d2(4.7, 15.5, 6, 0.5, 0.8, 2.4, "mane")
		S.Neck:b(-3, 14, -10, 2, 19, -6, "coat"):b(-2, 18, -12, 1, 26, -8, "coat")
		for i, c in { "mane", "mane2", "mane", "mane2", "mane" } do S.Neck:b(-1, 14 + i * 2, -8 + ({ 3, 2, 1, 1, 0 })[i], 0, 16 + i * 2, -5 + ({ 3, 2, 1, 1, 0 })[i], c) end
		S.Head:b(-3, 23, -15, 2, 27, -9, "coat"):b(-2, 22, -19, 1, 25, -16, "coat"):b(-2, 22, -20, 1, 24, -20, "nose"):b(-1, 28, -13, 0, 29, -9, "mane"):b(-1, 26, -16, 0, 27, -16, "mane2")
		S.Head:d2(1.3, 24, -20.6, 0.6, 0.6, 0.4, "eye"):d2(3, 25.6, -13.2, 0.7, 2.2, 1.8, "eye"):d2(3.3, 26.2, -13.6, 0.3, 0.8, 0.7, "white"):d2(3.1, 25.6, -13.2, 0.8, 2.4, 2, "coat", "lid"):d(0, 26.4, -15.3, 1.3, 1.3, 0.6, "gem", nil, { 0, 0, 45 })
		S.Jaw:b(-2, 21, -19, 1, 21, -13, "shade")
		S.EarL:b(-3, 28, -11, -2, 30, -10, "coat"):pb(-3, 28, -11, -2, 29, -11, "nose"); S.EarR:b(1, 28, -11, 2, 30, -10, "coat"):pb(1, 28, -11, 2, 29, -11, "nose")
		S.Tail:b(-1, 14, 10, 0, 18, 12, "mane"):b(-2, 13, 11, 1, 15, 13, "mane2"); S.Tail2:b(-2, 7, 12, 1, 13, 14, "mane"):b(-1, 4, 13, 0, 7, 15, "mane2")
		for _, s in { { "FL", -4, -6 }, { "FR", 1, -6 }, { "BL", -4, 5 }, { "BR", 1, 5 } } do
			local x, z = s[2], s[3]
			local back = z > 0
			S[s[1]]:b(x, 6, z, x + 2, 14, z + 2, "coat")
			if back then S[s[1]]:b(x, 9, z - 1, x + 2, 15, z + 3, "coat") end
			local lz = back and z + 1 or z
			S[s[1] .. "2"]:b(x, 2, lz, x + 1, 6, lz + 1, "shade"):b(x, 2, lz - 1, x + 2, 3, lz + 2, "mane2"):b(x, 0, lz - 1, x + 2, 1, lz + 1, "hoof")
		end
		-- feathers fan out in three rows: coat, gold, lilac
		for _, s in { { "WingL", -1 }, { "WingR", 1 } } do
			local function X(a, b) if s[2] > 0 then return a, b end return -b - 1, -a - 1 end
			local W, W2 = S[s[1]], S[s[1] .. "2"]
			local a, b = X(4, 11); W:b(a, 18, -5, b, 19, -3, "wing")
			for i, len in { 5, 6, 7, 8 } do a, b = X(2 + i * 2, 3 + i * 2); W:b(a, 18, -2, b, 18, -2 + len - 3, "wing"):b(a, 18, len - 4, b, 18, len - 3, "tip2"):b(a, 18, len - 2, b, 18, len - 1, "tip") end
			a, b = X(12, 20); W2:b(a, 18, -5, b, 19, -3, "wing"); a, b = X(21, 22); W2:b(a, 18, -4, b, 18, -3, "tip2")
			for i, len in { 9, 10, 9, 7, 5 } do a, b = X(10 + i * 2, 11 + i * 2); W2:b(a, 18, -2, b, 18, -2 + len - 4, "wing"):b(a, 18, len - 5, b, 18, len - 4, "tip2"):b(a, 18, len - 3, b, 18, len - 2, "tip") end
		end
	end,
}

local Nebulray = {
	id = "Nebulray", unit = 1.1,
	palette = { night = "2A2468", deep = "1C1748", violet = "5A3FC0", rose = "D65CC8", belly = "C9BBFF", star = "FFF2A8", eye = "9BF6FF", pupil = "141034", white = "FFFFFF", gold = "FFC94D" },
	glow = { star = true, eye = true },
	joints = {
		{ "Body", "Root", { 0, 0, 0 } }, { "WingL", "Body", { -5, 0, 0 } }, { "WingR", "Body", { 5, 0, 0 } }, { "WingL2", "WingL", { -11, 0, 1 } }, { "WingR2", "WingR", { 11, 0, 1 } },
		{ "HornL", "Body", { -3, 0, -8 } }, { "HornR", "Body", { 3, 0, -8 } }, { "Tail", "Body", { 0, 0, 8 } }, { "Tail2", "Tail", { 0, 0, 14 } }, { "Tail3", "Tail2", { 0, 0, 20 } },
	},
	build = function(S)
		S.Body:e(0, 0, 0, 5.8, 2.8, 9, "night", 2.6):pb(-6, -3, -9, 5, -2, 9, "belly"):pe(0, 2, 0, 2.6, 2, 7, "violet"):d2(4.9, 0.8, -5.6, 1, 1.4, 1.8, "eye"):d2(5.25, 0.8, -5.9, 0.6, 1.1, 0.9, "pupil"):d2(5, 0.8, -5.6, 1.2, 1.6, 2, "night", "lid"):d2(1.6, -0.8, -8.8, 2.4, 0.5, 0.6, "deep")
		for _, p in { { 0, 3.0, -4, 1 }, { 1.6, 2.9, -1.5, 0.7 }, { -1.2, 3, 0.5, 0.8 }, { 0.9, 3, 3, 1.1 }, { -1.4, 2.8, 4.6, 0.6 } } do S.Body:d(p[1], p[2], p[3], p[4], 0.35, p[4], "star") end
		for i = 0, 2 do S.Body:d2(1.5 + i * 0.9, -3.05, -4 + i * 1.4, 0.5, 0.4, 2.2, "violet") end
		for _, s in { { "L", -1 }, { "R", 1 } } do
			local function X(a, b) if s[2] > 0 then return a, b end return -b - 1, -a - 1 end
			local W, W2 = S["Wing" .. s[1]], S["Wing" .. s[1] .. "2"]
			for i, r in { { -6, 6 }, { -5, 6 }, { -4, 6 } } do local a, b = X(3 + i * 2, 4 + i * 2); W:b(a, 0, r[1], b, 0, r[2], "night"):b(a, -1, r[1] + 1, b, -1, r[2] - 1, "belly"):b(a, 0, r[1], b, 0, r[1] + 1, "violet") end
			for i, r in { { -3, 6 }, { -1, 6 }, { 1, 6 }, { 3, 7 }, { 5, 8 } } do local a, b = X(9 + i * 2, 10 + i * 2); W2:b(a, 0, r[1], b, 0, r[2], i > 3 and "rose" or "violet"):b(a, 0, r[1], b, 0, r[1], "gold") end
			local sg = s[2]
			W:d(sg * 7, 1.05, 0, 0.9, 0.3, 0.9, "star"):d(sg * 9.4, 1.05, 3, 0.6, 0.3, 0.6, "star"):d(sg * 8.6, 1.05, -3, 0.5, 0.3, 0.5, "star"); W2:d(sg * 13, 1.05, 2, 0.8, 0.3, 0.8, "star"):d(sg * 16.4, 1.05, 4.4, 0.6, 0.3, 0.6, "star")
			local a, b = X(2, 3); S["Horn" .. s[1]]:b(a, -1, -11, b, 0, -8, "violet"):b(a, -1, -13, b, -1, -12, "rose")
		end
		S.Tail:b(-1, 0, 8, 0, 1, 14, "night"); S.Tail2:b(-1, 0, 14, 0, 0, 20, "violet"); S.Tail3:b(-1, 0, 20, 0, 0, 25, "rose"):b(-2, 0, 26, 1, 0, 28, "gold"):b(-1, 0, 29, 0, 0, 30, "gold"):d(0, 0.6, 27.5, 1.4, 1.4, 1.4, "star")
	end,
}
return { Dawnstrider, Nebulray }
