--!nocheck
local Pebblewaddle = {
	id = "Pebblewaddle", unit = 0.45,
	palette = { navy = "2B3A67", dark = "1D2747", white = "FFFFFF", snow = "E6F1FB", beak = "FFA52B", foot = "FF8A1F", eye = "10131F", scarf = "E8434F", knit = "FF7B7B", blush = "FFB7C2" },
	joints = {
		{ "Body", "Root", { 0, 2, 0 } }, { "Head", "Body", { 0, 12, 0 } }, { "Beak", "Head", { 0, 14, -4 } },
		{ "WingL", "Body", { -5, 10, 0 } }, { "WingR", "Body", { 5, 10, 0 } }, { "FootL", "Body", { -2.5, 1, 0 } }, { "FootR", "Body", { 2.5, 1, 0 } },
		{ "Tail", "Body", { 0, 3, 4 } }, { "Scarf", "Body", { 3, 11, 3 } },
	},
	build = function(S)
		S.Body:e(0, 6.5, 0, 5.4, 6.6, 5, "navy", 2.7):pe(0, 5.5, -5, 4.2, 5.6, 3.6, "white", 2.7):b(-4, 11, -4, 3, 12, 3, "scarf"):pb(-4, 12, -4, 3, 12, 3, "knit")
		S.Head:e(0, 15.5, 0, 4.6, 4, 4.4, "navy", 3):pb(-4, 12, -5, -2, 16, -4, "white"):pb(1, 12, -5, 3, 16, -4, "white"):pb(-4, 12, -5, 3, 13, -3, "white"):b(-1, 19, -1, 0, 20, 0, "dark"):b(-1, 20, 1, 0, 21, 1, "dark")
		S.Head:d2(2.5, 15.6, -4.6, 1.5, 2.2, 0.9, "eye"):d2(2.2, 16.3, -5.05, 0.6, 0.7, 0.3, "white"):d2(2.5, 15.6, -4.65, 1.7, 2.4, 1.1, "navy", "lid"):d2(3.4, 13.9, -4.4, 1.2, 0.8, 0.8, "blush")
		S.Beak:b(-1, 14, -7, 0, 14, -5, "beak"):b(-2, 13, -5, 1, 13, -5, "foot"):d(0, 13.6, -6, 1.6, 0.6, 2, "foot")
		for _, s in { { "WingL", -7 }, { "WingR", 5 } } do S[s[1]]:b(s[2], 3, -2, s[2] + 1, 10, 1, "navy"):pb(s[2], 3, -2, s[2] + 1, 4, 1, "dark") end
		for _, s in { { "FootL", -4 }, { "FootR", 1 } } do S[s[1]]:b(s[2], 0, -5, s[2] + 2, 0, 0, "foot"):cut(s[2] + 1, 0, -5, s[2] + 1, 0, -5) end
		S.Tail:b(-2, 2, 4, 1, 3, 6, "dark"):b(-1, 2, 7, 0, 2, 7, "dark")
		S.Scarf:b(2, 7, 4, 3, 11, 4, "scarf"):pb(2, 7, 4, 3, 7, 4, "knit"):pb(2, 9, 4, 3, 9, 4, "knit")
	end,
}

local Glaciermane = {
	id = "Glaciermane", unit = 0.95,
	palette = { fur = "7B5A4A", shag = "5E4236", light = "9A7461", snow = "F4FBFF", tusk = "FFF6DE", ice = "8FE3FF", skin = "A98472", toe = "E9DCC8", eye = "1A1210", white = "FFFFFF", pink = "D79C92" },
	joints = {
		{ "Body", "Root", { 0, 11, 0 } }, { "Head", "Body", { 0, 15, -9 } }, { "Trunk1", "Head", { 0, 13, -15 } }, { "Trunk2", "Trunk1", { 0, 8, -17 } }, { "Trunk3", "Trunk2", { 0, 4, -17 } },
		{ "EarL", "Head", { -6, 17, -10 } }, { "EarR", "Head", { 6, 17, -10 } }, { "Tail", "Body", { 0, 14, 11 } },
		{ "FL", "Body", { -4, 8, -6 } }, { "FR", "Body", { 4, 8, -6 } }, { "BL", "Body", { -4, 8, 7 } }, { "BR", "Body", { 4, 8, 7 } },
	},
	build = function(S)
		S.Body:e(0, 14, -1, 8, 7.5, 10, "fur", 2.8):e(0, 12.5, 6, 7.2, 6.5, 6.5, "fur", 2.8):pe(0, 21, -2, 6, 3, 9, "light")
		-- ragged skirt of shaggy fur, stepped lengths so the hem reads as hair
		for i, z in { -9, -6, -3, 0, 3, 6, 9 } do
			local drop = ({ 6, 4, 5, 3, 5, 4, 6 })[i]
			for _, x in { -8, 7 } do S.Body:b(x, drop, z, x, 13 - i % 2, z + 2, i % 2 == 0 and "fur" or "shag"):pb(x, drop, z, x, drop + 1, z + 2, "light") end
		end
		for i, x in { -7, -4, -1, 2, 5 } do S.Body:b(x, ({ 6, 4, 5, 3, 6 })[i], -11, x + 2, 12, -10, "shag") end
		S.Body:b(-4, 21, -7, 3, 22, 3, "snow"):b(-2, 23, -5, 1, 23, 0, "snow"):b(-5, 20, 2, 4, 20, 7, "snow")
		S.Head:e(0, 18, -12, 6, 6, 5.5, "fur", 3):b(-3, 23, -14, 2, 25, -10, "light"):b(-2, 26, -13, 1, 26, -11, "snow"):b(-4, 24, -13, 3, 24, -11, "snow"):b(-3, 12, -17, 2, 17, -16, "light")
		S.Head:d2(4.6, 18.6, -16.6, 1.6, 1.9, 1.2, "eye"):d2(4.3, 19.2, -17.2, 0.6, 0.6, 0.3, "white"):d2(4.6, 18.6, -16.6, 1.8, 2.1, 1.4, "fur", "lid"):d2(4.6, 20.2, -16.8, 2.6, 0.8, 1, "snow", nil, { 0, 0, -10 })
		for _, s in { -1, 1 } do
			local function a(x, y, z, y2, z2, c) local X = s > 0 and x or -x - 2; S.Head:b(X, y, z, X + 1, y2, z2, c) end
			a(4, 10, -17, 13, -16, "tusk"); a(4, 8, -20, 10, -17, "tusk"); a(5, 7, -23, 8, -20, "tusk"); a(5, 8, -25, 10, -24, "tusk"); a(4, 11, -26, 13, -25, "ice")
		end
		S.Trunk1:b(-2, 8, -19, 1, 15, -17, "fur"):pb(-2, 10, -19, 1, 10, -19, "shag"):pb(-2, 13, -19, 1, 13, -19, "shag")
		S.Trunk2:b(-2, 4, -18, 1, 8, -16, "light"):pb(-2, 6, -18, 1, 6, -18, "fur")
		S.Trunk3:b(-1, 1, -18, 0, 4, -16, "light"):b(-1, 1, -20, 0, 2, -19, "skin"):d(0, 2, -20.1, 1.1, 1.1, 0.5, "pink")
		for _, s in { { "EarL", -9 }, { "EarR", 6 } } do S[s[1]]:b(s[2], 14, -10, s[2] + 2, 20, -9, "shag"):b(s[2] + (s[2] < 0 and 0 or 2), 13, -10, s[2] + (s[2] < 0 and 0 or 2), 13, -9, "shag"):pb(s[2] + 1, 15, -10, s[2] + 1, 18, -10, "pink") end
		S.Tail:b(-1, 9, 12, 0, 15, 12, "fur"):b(-1, 6, 12, 0, 8, 13, "shag")
		for _, s in { { "FL", -7, -8 }, { "FR", 2, -8 }, { "BL", -7, 5 }, { "BR", 2, 5 } } do
			local x, z = s[2], s[3]
			S[s[1]]:b(x, 0, z, x + 4, 9, z + 4, "fur"):pb(x, 0, z, x + 4, 1, z + 4, "shag"):pb(x, 6, z, x + 4, 9, z + 4, "shag")
			for i = 0, 2 do S[s[1]]:d(x + 0.9 + i * 1.6, 0.7, z - 0.1, 1.2, 1.3, 0.6, "toe") end
		end
	end,
}
return { Pebblewaddle, Glaciermane }
