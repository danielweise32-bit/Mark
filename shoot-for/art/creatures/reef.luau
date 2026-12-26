--!nocheck
-- CRYSTAL REEF. Swimmers are modelled around y = 0 = body centre line, except the turtle's low shell.
local Razorfin = {
	id = "Razorfin", unit = 0.75,
	palette = { back = "2F6FC4", mid = "4E9BE8", light = "7CC0F7", belly = "F2FAFF", gill = "1E3F7A", eye = "111A2E", white = "FFFFFF", mouth = "B8324A", stripe = "24569E" },
	joints = {
		{ "Body", "Root", { 0, 0, -2 } }, { "Head", "Body", { 0, 0, -8 } }, { "Jaw", "Head", { 0, -2, -9 } },
		{ "Mid", "Body", { 0, 0, 4 } }, { "Tail", "Mid", { 0, 0, 9 } }, { "Fluke", "Tail", { 0, 0, 14 } },
		{ "FinL", "Body", { -4, -2, -4 } }, { "FinR", "Body", { 4, -2, -4 } }, { "Dorsal", "Body", { 0, 5, 0 } },
	},
	build = function(S)
		S.Body:e(0, 0, -2, 5, 5.2, 9, "mid", 2.6):pe(0, 4.5, -2, 5, 2.6, 9, "back"):pe(0, -4.4, -2, 5, 2.8, 9, "belly")
		for _, z in { -7, -5, -3 } do S.Body:d2(4.75, 0.4, z + 0.5, 0.7, 3.6 - (z + 7) * 0.3, 0.8, "gill", nil, { 14, 0, 0 }) end
		S.Body:d2(4.9, 1.8, 2, 0.4, 0.7, 3.2, "light"):d2(4.6, 0.4, 4, 0.5, 0.7, 2.4, "light")
		-- blunt wedge snout
		S.Head:e(0, 0.5, -10, 4.2, 3.6, 4.5, "mid", 2.8):b(-2, 0, -16, 1, 2, -13, "mid"):b(-1, 1, -17, 0, 2, -17, "back"):pe(0, 4, -11, 4.5, 2.4, 6, "back"):pb(-5, -4, -17, 4, -1, -5, "belly")
		S.Head:d2(3.6, 1.3, -12, 1, 1.7, 1.7, "eye"):d2(4.05, 1.8, -12.4, 0.3, 0.6, 0.6, "white"):d2(3.75, 1.3, -12, 1.1, 1.9, 1.9, "mid", "lid"):d2(3.5, 2.7, -12.2, 1.4, 0.6, 2.4, "gill", nil, { -12, 0, 0 })
		S.Head:d2(1.3, 1.6, -16.2, 0.5, 0.5, 0.6, "gill")
		for i = -2, 2 do S.Head:d(i * 1.1, -1.4, -14.6 + math.abs(i) * 0.7, 0.7, 1.1, 0.6, "white") end
		S.Jaw:b(-3, -4, -12, 2, -3, -8, "belly"):b(-2, -3, -14, 1, -3, -13, "belly"):pb(-2, -3, -13, 1, -3, -9, "mouth")
		for i = -1, 1 do S.Jaw:d(i * 1.2, -1.7, -13.6 + math.abs(i) * 0.6, 0.7, 0.9, 0.6, "white") end
		S.Mid:e(0, 0, 6, 3.8, 4, 6, "mid", 2.6):pe(0, 3.6, 6, 4, 2.2, 7, "back"):pe(0, -3.4, 5, 4, 2.2, 6, "belly")
		S.Tail:e(0, 0.3, 11, 2.2, 2.6, 4.5, "mid", 3):pb(-3, 2, 6, 2, 3, 16, "back"):b(-1, 3, 9, 0, 4, 10, "back")
		-- crescent tail
		S.Fluke:b(-1, 0, 14, 0, 2, 17, "back"):b(-1, 3, 15, 0, 5, 18, "back"):b(-1, 6, 17, 0, 8, 20, "back"):b(-1, 9, 19, 0, 9, 21, "stripe"):b(-1, -2, 15, 0, -1, 18, "mid"):b(-1, -4, 17, 0, -3, 19, "mid"):b(-1, -5, 18, 0, -5, 20, "stripe")
		S.Dorsal:b(-1, 4, -3, 0, 6, 3, "back"):b(-1, 7, -1, 0, 8, 4, "back"):b(-1, 9, 1, 0, 10, 5, "back"):b(-1, 11, 3, 0, 11, 5, "stripe")
		for _, s in { { "FinL", -1 }, { "FinR", 1 } } do
			for i = 0, 3 do
				local x = s[2] > 0 and 4 + i * 2 or -6 - i * 2
				S[s[1]]:b(x, -3, -6 + i * 2, x + 1, -3, -1 + i, i == 3 and "stripe" or "back")
			end
		end
	end,
}

local Tidemother = {
	id = "Tidemother", unit = 1.5,
	palette = { back = "2B4FA8", mid = "3F74D6", light = "8CC4FF", belly = "DDF1FF", groove = "A9CFEF", eye = "0E1730", white = "FFFFFF", barn = "C9F0E4", coral = "FF7FA6", gold = "FFD25E" },
	joints = {
		{ "Body", "Root", { 0, 0, -2 } }, { "Head", "Body", { 0, 0, -9 } }, { "Jaw", "Head", { 0, -2, -9 } },
		{ "Mid", "Body", { 0, 0, 6 } }, { "Tail", "Mid", { 0, 1, 12 } }, { "Fluke", "Tail", { 0, 2, 18 } },
		{ "FinL", "Body", { -7, -3, -5 } }, { "FinR", "Body", { 7, -3, -5 } }, { "FinL2", "FinL", { -11, -4, -4 } }, { "FinR2", "FinR", { 11, -4, -4 } },
	},
	build = function(S)
		S.Body:e(0, 0, -2, 8, 7, 11, "mid", 2.7):pe(0, 5.5, -2, 9, 4, 13, "back"):pe(0, -5.5, -2, 9, 4.2, 13, "belly")
		-- a constellation of pale spots down the flank: her signature
		for _, p in { { 7.6, 1.5, -6, 1.2 }, { 7.9, 0.2, -3, 0.8 }, { 7.8, 2, -1, 1 }, { 7.5, 0.6, 2, 1.3 }, { 7.0, 2.6, 4, 0.8 } } do S.Body:d2(p[1], p[2], p[3], 0.8, p[4], p[4], "light") end
		S.Head:e(0, 0.5, -13, 7, 5.6, 7, "mid", 3):pe(0, 5.5, -13, 8, 4, 9, "back"):pb(-8, -6, -20, 7, -2, -6, "belly"):b(-3, 0, -21, 2, 2, -20, "mid"):b(-2, 6, -13, 1, 6, -10, "back"):d(0, 7.1, -11, 1.6, 0.4, 1.6, "eye")
		S.Head:d2(7, -0.4, -14, 0.9, 1.5, 1.7, "eye"):d2(7.35, 0, -14.4, 0.4, 0.6, 0.6, "white"):d2(7.1, -0.4, -14, 1, 1.8, 2, "mid", "lid"):d2(7, 0.9, -14, 0.7, 0.5, 2.6, "back", nil, { -8, 0, 0 })
		S.Head:d(-3.4, 6.2, -16, 1.4, 0.8, 1.4, "barn"):d(-4.6, 5.8, -14.6, 1, 0.9, 1, "barn"):d(3.8, 6.1, -14.8, 1.2, 0.8, 1.2, "coral")
		S.Jaw:e(0, -4, -12.5, 6.2, 3, 6.8, "belly", 3)
		for x = -4, 4, 2 do S.Jaw:d(x, -6.6, -12.5, 0.45, 0.8, 9, "groove"); S.Body:d(x, -7.0, -5, 0.45, 0.6, 7, "groove") end
		S.Mid:e(0, 0.4, 9, 6, 5.4, 7, "mid", 2.7):pe(0, 5, 8, 7, 3.4, 9, "back"):pe(0, -4.4, 7, 6, 2.8, 7, "belly")
		S.Tail:e(0, 1.4, 15, 3.6, 3.4, 6, "mid", 2.8):pb(-4, 3, 9, 3, 5, 21, "back"):b(-1, 5, 12, 0, 6, 14, "back")
		for _, s in { 1, -1 } do
			for i = 0, 4 do
				local x = s > 0 and i * 2 or -2 - i * 2
				S.Fluke:b(x, 2, 19 + i, x + 1, 2, 23 + i - (i == 4 and 1 or 0), i >= 3 and "light" or "back")
			end
		end
		S.Fluke:b(-2, 1, 18, 1, 2, 20, "back")
		for _, s in { { "FinL", -1 }, { "FinR", 1 } } do
			for i = 0, 5 do
				local x = s[2] > 0 and 7 + i * 2 or -9 - i * 2
				S[i < 3 and s[1] or s[1] .. "2"]:b(x, -4, -8 + i, x + 1, -4, -2 + i - (i > 3 and i - 3 or 0), i >= 4 and "light" or "back"):b(x, -5, -7 + i, x + 1, -5, -3 + i - (i > 3 and i - 3 or 0), "belly")
			end
		end
	end,
}

local Coralback = {
	id = "Coralback", unit = 0.6,
	palette = { shell = "2E9C8A", plate = "49C7A8", rim = "1F6E68", skin = "8FE07C", spot = "5FB85A", belly = "F6EBC0", eye = "17322E", white = "FFFFFF", c1 = "FF6F9C", c2 = "FF9E4A", c3 = "B77BFF" },
	joints = {
		{ "Body", "Root", { 0, 3, 0 } }, { "Head", "Body", { 0, 4, -8 } },
		{ "FL", "Body", { -6, 3, -5 } }, { "FR", "Body", { 6, 3, -5 } }, { "BL", "Body", { -5, 3, 6 } }, { "BR", "Body", { 5, 3, 6 } }, { "Tail", "Body", { 0, 3, 8 } },
	},
	build = function(S)
		S.Body:e(0, 4, 0, 8, 6, 9, "shell", 2.4):cut(-9, -3, -10, 8, 1, 9):b(-6, 1, -7, 5, 2, 6, "belly"):pb(-9, 2, -10, 8, 3, 9, "rim")
		for _, p in { { 0, 10, 0, 5, 0.9, 4.4 }, { 0, 9.3, -4.6, 4, 1, 2.8 }, { 0, 9.3, 4.6, 4, 1, 2.8 } } do S.Body:d(p[1], p[2], p[3], p[4], p[5], p[6], "plate") end
		S.Body:d2(4.8, 9.2, 0, 2.6, 1, 4, "plate"):d2(7, 6.4, 0, 1.6, 2.4, 3.4, "plate"):d2(6, 6.6, -4.4, 1.8, 2.2, 2.4, "plate"):d2(6, 6.6, 4.4, 1.8, 2.2, 2.4, "plate")
		-- living reef on her back
		S.Body:b(-2, 10, 1, -2, 13, 1, "c1"):b(-4, 12, 1, -3, 12, 1, "c1"):b(-4, 13, 1, -4, 14, 1, "c1"):b(-1, 13, 1, -1, 14, 1, "c1"):b(2, 10, -2, 3, 11, -1, "c2"):b(2, 12, -2, 2, 13, -2, "c2"):b(1, 9, 5, 2, 11, 6, "c3"):b(3, 10, 5, 3, 12, 5, "c3")
		S.Head:e(0, 5, -11, 3.2, 3, 3.6, "skin", 3):b(-2, 3, -9, 1, 5, -7, "skin"):pb(-2, 7, -13, 1, 7, -9, "spot"):d2(1.2, 3.1, -14.2, 2, 0.5, 0.6, "spot")
		S.Head:d2(3, 5.8, -12.2, 0.9, 1.9, 1.7, "eye"):d2(3.35, 6.4, -12.6, 0.4, 0.7, 0.7, "white"):d2(3.1, 5.8, -12.2, 1, 2.1, 2, "skin", "lid")
		for _, s in { { "FL", -1 }, { "FR", 1 } } do
			for i = 0, 3 do local x = s[2] > 0 and 6 + i * 2 or -8 - i * 2; S[s[1]]:b(x, 2, -8 + i * 2, x + 1, 2, -4 + i, i % 2 == 0 and "skin" or "spot") end
		end
		for _, s in { { "BL", -8 }, { "BR", 5 } } do S[s[1]]:b(s[2], 2, 5, s[2] + 2, 2, 9, "skin"):pb(s[2], 2, 8, s[2] + 2, 2, 9, "spot") end
		S.Tail:b(-1, 2, 8, 0, 2, 11, "spot")
	end,
}
return { Coralback, Razorfin, Tidemother }
