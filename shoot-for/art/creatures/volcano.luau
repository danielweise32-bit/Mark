--!nocheck
local Cinderclaw = {
	id = "Cinderclaw", unit = 0.75,
	palette = { rock = "3B3138", dark = "241D24", edge = "564650", lava = "FF7A1A", hot = "FFC83D", red = "D43A2A", eye = "120A0A", white = "FFFFFF", claw = "E8522E" },
	glow = { lava = true, hot = true },
	joints = {
		{ "Body", "Root", { 0, 5, 0 } }, { "EyeL", "Body", { -2, 8, -5 } }, { "EyeR", "Body", { 2, 8, -5 } },
		{ "ArmL", "Body", { -7, 5, -4 } }, { "ArmR", "Body", { 7, 5, -4 } }, { "ClawL", "ArmL", { -10, 6, -9 } }, { "ClawR", "ArmR", { 10, 6, -9 } }, { "PinchL", "ClawL", { -9, 8, -11 } }, { "PinchR", "ClawR", { 9, 8, -11 } },
		{ "L1", "Body", { -7, 4, -1 } }, { "L2", "Body", { -7, 4, 2 } }, { "L3", "Body", { -6, 4, 5 } }, { "R1", "Body", { 7, 4, -1 } }, { "R2", "Body", { 7, 4, 2 } }, { "R3", "Body", { 6, 4, 5 } },
	},
	build = function(S)
		S.Body:e(0, 5.5, 0, 8, 4, 6.5, "rock", 2.6):pb(-9, 1, -8, 8, 3, 8, "red"):b(-4, 9, -2, 3, 9, 4, "dark"):b(-3, 10, -1, 2, 11, 3, "dark"):b(-2, 12, 0, 1, 12, 2, "edge"):d(0, 13.05, 1.5, 2.6, 0.5, 1.6, "hot")
		-- a tiny volcano for a shell, with magma veins running off it
		S.Body:d(0, 11, -1.15, 1.2, 3.4, 0.5, "lava"):d(1.6, 9.6, -2.2, 2.4, 0.8, 0.6, "lava"):d(-2, 9.3, -3.6, 0.8, 0.5, 3, "lava"):d2(4.4, 8.9, 1.5, 3, 0.6, 0.8, "lava"):d2(6.2, 7.8, 2.6, 0.8, 1.4, 0.8, "lava")
		S.Body:d2(1.4, 3.6, -6.4, 1.6, 0.8, 0.6, "dark"):d(0, 5, -6.5, 3, 0.6, 0.6, "dark")
		for _, s in { { "EyeL", -3 }, { "EyeR", 1 } } do
			local x = s[2]
			S[s[1]]:b(x, 8, -6, x + 1, 10, -5, "red"):b(x, 11, -7, x + 1, 12, -5, "white"):d(x + 1 + (x < 0 and 0.2 or -0.2), 12, -7.1, 1.1, 1.6, 0.5, "eye"):d(x + 1, 12, -6, 2.2, 2.3, 3.3, "red", "lid"):d(x + 1, 13.3, -6.2, 2.4, 0.6, 3.2, "rock", nil, { 0, 0, x < 0 and -10 or 10 })
		end
		for _, s in { { "L", -1 }, { "R", 1 } } do
			local function X(a, b) if s[2] > 0 then return a, b end return -b - 1, -a - 1 end
			local a, b = X(7, 10); S["Arm" .. s[1]]:b(a, 4, -6, b, 6, -4, "red"); a, b = X(9, 11); S["Arm" .. s[1]]:b(a, 4, -9, b, 6, -6, "red")
			a, b = X(7, 12); S["Claw" .. s[1]]:b(a, 4, -14, b, 7, -9, "claw"):pb(a, 4, -14, b, 4, -9, "red"); a, b = X(11, 12); S["Claw" .. s[1]]:b(a, 5, -18, b, 7, -15, "claw"):b(a, 5, -19, b, 6, -19, "dark")
			a, b = X(7, 8); S["Pinch" .. s[1]]:b(a, 6, -17, b, 9, -11, "claw"):b(a, 6, -18, b, 7, -18, "dark")
			for i, z in { -2, 1, 4 } do
				a, b = X(6, 10); S[s[1] .. i]:b(a, 4, z, b, 5, z + 1, "rock"); a, b = X(10, 11); S[s[1] .. i]:b(a, 1, z, b, 4, z + 1, "edge"); a, b = X(11, 11); S[s[1] .. i]:b(a, 0, z, b, 0, z + 1, "lava")
			end
		end
	end,
}

local Ashwyrm = {
	id = "Ashwyrm", unit = 0.9,
	palette = { scale = "B3262E", dark = "7A1622", light = "DE4B3C", belly = "FFC56B", horn = "F5E3C0", wing = "F0702E", vein = "8E1B26", claw = "2B1C1E", eye = "FFE45C", pupil = "1A0E0E", white = "FFFFFF", fire = "FFB02E" },
	glow = { fire = true },
	joints = {
		{ "Body", "Root", { 0, 9, 0 } }, { "Neck", "Body", { 0, 12, -6 } }, { "Neck2", "Neck", { 0, 17, -9 } }, { "Head", "Neck2", { 0, 21, -11 } }, { "Jaw", "Head", { 0, 21, -13 } },
		{ "Tail", "Body", { 0, 9, 7 } }, { "Tail2", "Tail", { 0, 8, 13 } }, { "Tail3", "Tail2", { 0, 7, 19 } },
		{ "WingL", "Body", { -4, 14, -3 } }, { "WingR", "Body", { 4, 14, -3 } }, { "WingL2", "WingL", { -14, 15, -4 } }, { "WingR2", "WingR", { 14, 15, -4 } },
		{ "FL", "Body", { -4, 8, -4 } }, { "FR", "Body", { 4, 8, -4 } }, { "BL", "Body", { -4.5, 8, 4 } }, { "BR", "Body", { 4.5, 8, 4 } },
	},
	build = function(S)
		S.Body:e(0, 11, -1, 5.4, 5.4, 8, "scale", 2.7):pe(0, 6.5, -2, 4, 3, 9, "belly"):pb(-2, 14, -8, 1, 17, 8, "dark")
		for z = -6, 4, 3 do S.Body:b(-1, 16, z, 0, 17, z + 1, "horn") end
		S.Neck:b(-3, 11, -10, 2, 17, -6, "scale"):b(-2, 10, -11, 1, 17, -11, "belly"):b(-1, 16, -6, 0, 17, -5, "horn")
		S.Neck2:b(-2, 16, -13, 1, 23, -9, "scale"):b(-1, 16, -14, 0, 21, -14, "belly"):b(-1, 20, -8, 0, 21, -8, "horn")
		S.Head:b(-4, 21, -16, 3, 25, -10, "scale"):b(-3, 21, -21, 2, 23, -17, "scale"):b(-3, 24, -21, -2, 24, -20, "light"):b(1, 24, -21, 2, 24, -20, "light"):pb(-2, 25, -16, 1, 25, -10, "dark"):b(-3, 26, -13, 2, 26, -10, "dark")
		S.Head:d2(1.8, 24, -21.3, 0.8, 0.7, 0.5, "pupil"):d2(4, 23.8, -14.4, 0.8, 1.9, 2.2, "eye"):d2(4.3, 23.8, -14.9, 0.5, 1.7, 0.7, "pupil"):d2(4.1, 23.8, -14.4, 0.9, 2.1, 2.4, "scale", "lid"):d2(4, 25.3, -14.6, 1.1, 0.9, 3.4, "dark", nil, { 14, 0, 0 })
		for _, x in { -4, 3 } do S.Head:b(x, 25, -10, x, 27, -8, "horn"):b(x, 27, -8, x, 29, -6, "horn"):b(x, 29, -6, x, 30, -5, "horn") end
		for _, x in { -5, 4 } do S.Head:b(x, 21, -11, x, 22, -8, "light"):b(x, 21, -7, x, 21, -6, "horn") end
		S.Head:d2(2.6, 20.8, -20.6, 0.6, 1, 0.6, "white"):d2(2.6, 20.8, -18.2, 0.6, 0.8, 0.6, "white")
		S.Jaw:b(-3, 19, -20, 2, 20, -11, "light"):pb(-2, 20, -19, 1, 20, -13, "fire")
		S.Tail:e(0, 9.5, 10, 4, 4, 5.5, "scale", 2.8):pb(-4, 5, 5, 3, 7, 16, "belly"):b(-1, 13, 7, 0, 14, 8, "horn"):b(-1, 13, 11, 0, 14, 12, "horn")
		S.Tail2:b(-2, 6, 14, 1, 9, 20, "scale"):pb(-2, 6, 14, 1, 6, 20, "belly"):b(-1, 10, 15, 0, 11, 16, "horn"):b(-1, 10, 18, 0, 10, 19, "horn")
		S.Tail3:b(-1, 6, 20, 0, 8, 25, "scale"):b(-3, 7, 26, 2, 7, 28, "dark"):b(-2, 7, 29, 1, 7, 29, "dark"):b(-1, 7, 30, 0, 7, 31, "fire")
		-- wings: bone leading edge, stepped membrane, dark finger struts
		for _, s in { { "WingL", -1 }, { "WingR", 1 } } do
			local function X(a, b) if s[2] > 0 then return a, b end return -b - 1, -a - 1 end
			local W, W2 = S[s[1]], S[s[1] .. "2"]
			local a, b = X(4, 13); W:b(a, 14, -5, b, 15, -4, "dark")
			for i, len in { 5, 7, 8, 9, 9 } do a, b = X(2 + i * 2, 3 + i * 2); W:b(a, 14, -3, b, 14, -3 + len, i % 2 == 0 and "vein" or "wing") end
			a, b = X(14, 24); W2:b(a, 14, -5, b, 15, -4, "dark"); a, b = X(14, 14); W2:b(a, 16, -5, b, 17, -4, "horn")
			for i, len in { 10, 9, 10, 7, 4 } do a, b = X(12 + i * 2, 13 + i * 2); W2:b(a, 14, -3, b, 14, -3 + len, i % 2 == 0 and "vein" or "wing") end
			a, b = X(25, 26); W2:b(a, 14, -4, b, 14, -2, "horn")
		end
		for _, s in { { "FL", -6, -6 }, { "FR", 3, -6 }, { "BL", -7, 2 }, { "BR", 3, 2 } } do
			local x, z = s[2], s[3]
			local w = z > 0 and 3 or 2
			S[s[1]]:b(x, 4, z, x + w, 9, z + w, "scale"):b(x, 0, z, x + 2, 4, z + 2, "light"):b(x, 0, z - 2, x + 2, 1, z - 1, "scale")
			for i = 0, 2 do S[s[1]]:d(x + 0.5 + i, 0.5, z - 2.4, 0.6, 0.8, 1, "claw") end
		end
	end,
}
return { Cinderclaw, Ashwyrm }
