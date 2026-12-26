-- Timing measured from the recording. Everything is in its frames (30 per second), with
-- the click at frame 30, so any number here can be checked against the original clip.
local Timeline = {}

Timeline.FPS = 30
Timeline.CLICK = 30
Timeline.END = 754 -- aiming screen is back

-- Piecewise curve through { x, y } pairs. Smooth, and never overshoots its keys.
function Timeline.curve(keys: any): any
	local n = #keys
	local slope = {}
	for i = 1, n - 1 do
		slope[i] = (keys[i + 1][2] - keys[i][2]) / (keys[i + 1][1] - keys[i][1])
	end
	local m = {}
	m[1], m[n] = slope[1] or 0, slope[n - 1] or 0
	for i = 2, n - 1 do
		local a, b = slope[i - 1], slope[i]
		m[i] = if a * b <= 0 then 0 else 2 * a * b / (a + b)
	end
	local last = 1
	return function(x: number): number
		if x <= keys[1][1] then
			return keys[1][2]
		elseif x >= keys[n][1] then
			return keys[n][2]
		end
		if x < keys[last][1] then
			last = 1
		end
		while x > keys[last + 1][1] do
			last += 1
		end
		local a, b = keys[last], keys[last + 1]
		local h = b[1] - a[1]
		local t = (x - a[1]) / h
		local t2, t3 = t * t, t * t * t
		return (2 * t3 - 3 * t2 + 1) * a[2] + (t3 - 2 * t2 + t) * h * m[last] + (3 * t2 - 2 * t3) * b[2] + (t3 - t2) * h * m[last + 1]
	end
end
function Timeline.linear(keys: any): any
	return function(x: number): number
		if x <= keys[1][1] then
			return keys[1][2]
		end
		for i = 2, #keys do
			if x <= keys[i][1] then
				local a, b = keys[i - 1], keys[i]
				return a[2] + (b[2] - a[2]) * (x - a[1]) / (b[1] - a[1])
			end
		end
		return keys[#keys][2]
	end
end
local curve, linear = Timeline.curve, Timeline.linear

---------------------------------------------------------------- power marker
-- Pill height on the meter t seconds after the sweep starts: a parabola from the top to
-- the bottom and its mirror image back up, 70.4 frames for the round trip.
local HALF = 35.2
function Timeline.sweep(t: number): number
	local tau = (t * 30 + 2 * HALF - 6.14) % (2 * HALF)
	if tau > HALF then
		tau = 2 * HALF - tau
	end
	return 124 + 18.6 * tau - 0.2127 * tau * tau
end

---------------------------------------------------------------- flight
Timeline.LUCK = linear({ { 113, 1 }, { 115, 5.1 }, { 117, 9.4 }, { 119, 12.04 }, { 120, 13.19 }, { 121, 14.32 }, { 122, 15.44 }, { 123, 16.48 }, { 124, 17.43 }, { 125, 18.43 }, { 126, 19.4 }, { 127, 20.24 }, { 128, 21.17 }, { 129, 22 }, { 130, 22.79 }, { 131, 23.57 }, { 132, 24.35 }, { 133, 25.12 }, { 134, 25.84 }, { 135, 26.51 }, { 136, 27.27 }, { 137, 27.93 }, { 138, 28.62 }, { 139, 29.27 }, { 140, 29.9 }, { 141, 30.54 }, { 142, 31.13 }, { 143, 31.91 }, { 144, 32.48 }, { 145, 33.02 }, { 146, 33.6 }, { 147, 34.12 }, { 148, 34.6 }, { 149, 35.06 }, { 150, 35.56 }, { 151, 36.03 }, { 152, 36.54 }, { 153, 37.07 }, { 154, 37.48 }, { 155, 37.92 }, { 156, 38.15 }, { 157, 38.9 }, { 158, 39.16 }, { 160, 39.86 }, { 162, 40.43 }, { 164, 40.96 }, { 166, 41.46 }, { 168, 41.94 }, { 170, 42.38 }, { 172, 42.81 }, { 174, 42.92 }, { 176, 43.35 }, { 180, 44.1 }, { 184, 44.74 }, { 188, 45.45 }, { 192, 46.13 }, { 196, 46.83 }, { 200, 47.57 }, { 204, 48.27 }, { 208, 48.91 }, { 212, 49.48 }, { 216, 49.91 }, { 220, 50.34 }, { 224, 50.8 }, { 228, 51.26 }, { 232, 51.7 }, { 236, 52.13 }, { 240, 52.57 }, { 244, 53 }, { 248, 53.46 }, { 252, 53.9 }, { 256, 54.34 }, { 260, 54.79 }, { 264, 55.2 }, { 268, 55.67 }, { 270, 55.87 }, { 272, 56.01 }, { 272.5, 56.11 }, { 273, 56.21 }, { 275, 56.45 }, { 278, 56.77 }, { 282, 57.21 }, { 286, 57.66 }, { 288, 57.89 }, { 288.9, 57.98 } })
-- first frame of each area's label, in Zones order
Timeline.LABELS = { 108.5, 111.5, 114.5, 116.5, 119.5, 122.5, 125.5, 128.5, 132.5, 136.5, 141.5, 146.5, 152.5, 159.5, 173.5, 191.5, 209.5, 234.5, 261.5 }

Timeline.CAMERA_Z = curve({ { 110, -2 }, { 111, -8 }, { 112, -18 }, { 113, -38 }, { 114, -92 }, { 115, -145 }, { 116, -208 }, { 117, -264 }, { 118, -328 }, { 119, -412 }, { 120, -508 }, { 121, -618 }, { 123, -793 }, { 126, -1032 }, { 128, -1202 }, { 130, -1402 }, { 133, -1645 }, { 136, -1914 }, { 140, -2302 }, { 143, -2568 }, { 145, -2741 }, { 149, -3085 }, { 151, -3269 }, { 157, -3833 }, { 174, -5276 }, { 192, -6896 }, { 206, -8353 }, { 234, -10785 }, { 260, -13086 }, { 268, -13819 }, { 270, -13993 }, { 278, -14600 }, { 280, -14875 }, { 282, -15090 }, { 284, -15270 }, { 286, -15424 }, { 287, -15525 }, { 288, -15630 }, { 289, -15721 }, { 290, -15729 }, { 291, -15733 }, { 292, -15728 }, { 294, -15723 }, { 296, -15717.5 }, { 300, -15713 }, { 304, -15709 }, { 312, -15708 } })
Timeline.CAMERA_Y = curve({ { 111, 7 }, { 114, 6 }, { 115, 8 }, { 116, 14 }, { 117, 24 }, { 118, 31 }, { 121, 31 }, { 125, 36 }, { 129, 41 }, { 133, 50 }, { 137, 57 }, { 141, 62 }, { 149, 67 }, { 158, 71 }, { 198, 71 }, { 206, 68 }, { 214, 65 }, { 222, 61 }, { 230, 57 }, { 236, 53 }, { 243, 47 }, { 250, 40 }, { 257, 33 }, { 264, 28 }, { 270, 21.5 }, { 274, 16.5 }, { 278, 11 }, { 282, 8 }, { 286, 2.9 }, { 288, 1 }, { 290, -1.5 } })
-- pixel row of the horizon, from which the camera's pitch follows
Timeline.HORIZON = curve({ { 112, 338 }, { 118, 336 }, { 125, 331 }, { 133, 326 }, { 141, 322 }, { 158, 321 }, { 183, 317 }, { 198, 313 }, { 206, 310 }, { 222, 308 }, { 230, 303 }, { 250, 298 }, { 262, 302 }, { 270, 296 }, { 278, 288 }, { 282, 280 }, { 286, 271 }, { 288, 264 }, { 289, 221 }, { 290, 186 }, { 292, 177 }, { 294, 183 }, { 295, 203 }, { 298, 210 }, { 304, 229 }, { 312, 234 } })

---------------------------------------------------------------- reveal
local ODDS = { { 342, 1 }, { 377, 1 }, { 384, 2 }, { 391, 2 }, { 398, 3 }, { 405, 3 }, { 412, 4 }, { 419, 6 }, { 426, 9 }, { 433, 12 }, { 440, 17 }, { 443, 19 }, { 444, 20 }, { 446, 23 }, { 447, 24 }, { 449, 26 }, { 454, 34 }, { 456, 38 }, { 457, 40 }, { 458, 42 }, { 459, 45 }, { 460, 47 }, { 461, 50 }, { 462, 52 }, { 468, 74 }, { 472, 93 }, { 473, 98 }, { 474, 104 }, { 475, 110 }, { 476, 118 }, { 477, 124 }, { 478, 133 }, { 482, 168 }, { 486, 218 }, { 489, 255 }, { 524, 255 }, { 528, 271 }, { 529, 276 }, { 531, 291 }, { 534, 314 }, { 536, 333 }, { 540, 379 }, { 542, 408 }, { 544, 440 }, { 545, 457 }, { 546, 478 }, { 547, 498 }, { 548, 518 }, { 549, 537 }, { 550, 564 }, { 553, 640 }, { 558, 807 }, { 560, 900 }, { 562, 997 }, { 567, 1290 }, { 574, 1917 }, { 576, 2146 }, { 580, 2705 }, { 584, 3494 }, { 585, 3712 }, { 588, 4501 }, { 589, 4804 }, { 590, 5036 }, { 591, 5501 }, { 592, 5783 }, { 594, 6661 }, { 597, 8427 }, { 598, 8780 }, { 603, 12233 }, { 612, 23520 }, { 616, 34764 }, { 621, 46877 }, { 625, 62465 }, { 630, 93607 }, { 631, 101058 }, { 632, 111248 }, { 633, 121906 }, { 634, 133835 }, { 639, 209340 }, { 645, 330111 }, { 648, 415117 }, { 655, 842555 }, { 657, 1022740 }, { 660, 1238401 }, { 666, 2236658 }, { 670, 3144901 }, { 674, 4677567 }, { 675, 5155559 }, { 676, 5685829 }, { 677, 6284337 }, { 678, 6947434 }, { 679.4, 6947434 }, { 680, 7750496 } }
function Timeline.odds(f: number): number
	if f <= ODDS[1][1] then
		return 1
	end
	for i = 2, #ODDS do
		if f < ODDS[i][1] then
			local a, b = ODDS[i - 1], ODDS[i]
			return math.floor(math.exp(math.log(a[2]) + (math.log(b[2]) - math.log(a[2])) * (f - a[1]) / (b[1] - a[1])) + 0.01)
		end
	end
	return ODDS[#ODDS][2]
end
-- Frame at which the counter first reaches `n`.
function Timeline.oddsFrame(n: number): number
	for i = 2, #ODDS do
		local a, b = ODDS[i - 1], ODDS[i]
		if n <= b[2] and b[2] > a[2] then
			return a[1] + (b[1] - a[1]) * math.clamp((math.log(n) - math.log(a[2])) / (math.log(b[2]) - math.log(a[2])), 0, 1)
		end
	end
	return ODDS[#ODDS][1]
end
function Timeline.commas(n: number): string
	local s = tostring(math.floor(n))
	while true do
		local r, k = string.gsub(s, "^(%d+)(%d%d%d)", "%1,%2")
		s = r
		if k == 0 then
			return s
		end
	end
end

-- { frame, letter positions in "CROWNBREAKER AUROCHS" that appear on it }
Timeline.NAME = "CROWNBREAKER AUROCHS"
Timeline.LETTERS = { { 534, 19 }, { 540, 5 }, { 547.5, 4 }, { 556, 2 }, { 565, 9 }, { 572, 17 }, { 580, 6 }, { 588, 18 }, { 597, 16 }, { 606, 14 }, { 615, 11 }, { 624, 20 }, { 630.5, 7 }, { 638, 3 }, { 647, 1 }, { 655, 10 }, { 664, 12 }, { 670, 15 }, { 679, 8 } }

-- colour wheel position of the counter's glow
Timeline.HUE = linear({ { 447, 0.08 }, { 460, 0.06 }, { 461, -0.05 }, { 473, -0.05 }, { 473.5, 0.37 }, { 531, 0.4 }, { 547, 0.25 }, { 567, 0.48 }, { 580, 0.68 }, { 598, 0.98 }, { 612, 1.15 }, { 625, 1.33 }, { 639, 1.66 }, { 645, 1.68 }, { 660, 1.96 }, { 675, 2.17 }, { 690, 2.36 }, { 700, 2.5 }, { 720, 2.85 }, { 745, 3.2 }, { 760, 3.4 } })

-- Reveal camera in studs of the real kingdom (lane centre, lane floor, end of the lane = 0):
-- x, y, z, yaw from +x towards +z, pitch.
local PULL = {
	{ 489, -4.40, 2.34, 9.90, 28.2, -16.9 },
	{ 522, -4.46, 2.37, 9.82, 28.5, -16.9 },
	{ 524, -4.64, 2.62, 9.55, 28.6, -17.4 },
	{ 526, -7.55, 4.65, 7.64, 28.4, -17.8 },
	{ 528, -11.85, 7.07, 5.82, 27.1, -17.0 },
	{ 531, -24.3, 15.2, -0.4, 26.0, -17.4 },
	{ 534, -41.5, 30.4, -11.4, 27.2, -20.0 },
	{ 538, -78, 50, -30.5, 27.4, -18.1 },
	{ 542, -110, 72, -46, 26.9, -18.1 },
	{ 546, -160, 103, -67, 26.4, -18.4 },
	{ 549, -224, 131, -97, 26.0, -18.2 },
	{ 553, -286, 158, -121, 25.6, -16.8 },
	{ 560, -399, 225, -170, 26.1, -17.3 },
	{ 567, -559, 326, -236, 27.0, -18.2 },
	{ 574, -730, 409, -306, 27.6, -17.6 },
	{ 584, -1016, 568, -408, 28.6, -17.7 },
	{ 594, -1553, 855, -640, 29.6, -18.1 },
	{ 612, -2028, 1132, -717, 31.0, -18.8 },
	{ 639, -3255, 1811, -1072, 33.0, -20.5 },
	{ 684, -3400, 1892, -1140, 33.2, -20.5 },
	{ 754, -3440, 1915, -1160, 33.3, -20.5 },
}
local tracks = {}
for c = 2, 6 do
	local ks = {}
	for i, k in PULL do
		ks[i] = { k[1], k[c] }
	end
	tracks[c - 1] = curve(ks)
end
function Timeline.pull(f: number): CFrame
	local yaw, pitch = math.rad(tracks[4](f)), math.rad(tracks[5](f))
	local pos = Vector3.new(tracks[1](f), tracks[2](f), tracks[3](f))
	return CFrame.lookAt(pos, pos + Vector3.new(math.cos(pitch) * math.cos(yaw), math.sin(pitch), math.cos(pitch) * math.sin(yaw)))
end
-- where the container stands on the courtyard
Timeline.POT = Vector3.new(1.28, 0.1, 12.32)
-- Looking down the length of the kingdom from high above the lane.
Timeline.AERIAL = CFrame.new(0, 965, 1961) * CFrame.Angles(math.rad(-26), 0, 0)

return Timeline
