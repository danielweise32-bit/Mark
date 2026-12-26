--!strict
-- Pixel-art icons as text bitmaps. Runs of one colour merge into single Frames, so an icon is
-- 15-40 frames and stays razor sharp at every resolution without an image upload.
local PAL: { [string]: Color3 } = {
	k = Color3.fromRGB(34, 28, 46), w = Color3.fromRGB(255, 255, 255), l = Color3.fromRGB(214, 226, 242), g = Color3.fromRGB(132, 146, 172), y = Color3.fromRGB(255, 208, 62), o = Color3.fromRGB(240, 146, 38), r = Color3.fromRGB(236, 66, 74), R = Color3.fromRGB(176, 34, 52),
	b = Color3.fromRGB(72, 170, 255), B = Color3.fromRGB(38, 104, 214), n = Color3.fromRGB(110, 216, 82), N = Color3.fromRGB(56, 158, 58), t = Color3.fromRGB(178, 118, 68), T = Color3.fromRGB(122, 76, 44), p = Color3.fromRGB(190, 110, 255), P = Color3.fromRGB(118, 58, 206), i = Color3.fromRGB(255, 226, 190), c = Color3.fromRGB(110, 232, 255),
}
local MAPS: { [string]: { string } } = {
	coin = { "...kkkkkk...", "..kyyyyyyk..", ".kyywwyyyok.", "kyywyyyyyyok", "kyywykkyyyok", "kyyyykkyyyok", "kyyyykkyyyok", "kyyyykkyyyok", "kyyyyyyyyook", ".kyyyyyyook.", "..koooooook.", "...kkkkkkk.." },
	paw = { "............", "..kk....kk..", ".kiik..kiik.", ".kiik..kiik.", "kkkkkkkkkkkk", "kiikiiiikiik", "kiikiiiiikik", ".kkiiiiiiikk", "..kiiiiiiik.", "..kiikkiiik.", "...kk..kkk..", "............" },
	shop = { ".kkkkkkkkkk.", "krrwwrrwwrrk", "krrwwrrwwrrk", "krrwwrrwwrrk", "kRRllRRllRRk", ".kkkkkkkkkk.", ".kiiiiiiiik.", ".kiTTiibbik.", ".kiTTiibbik.", ".kiTTiiiiik.", ".kiTTiiiiik.", ".kkkkkkkkkk." },
	bag = { "....kkkk....", "...k....k...", "..kkkkkkkk..", ".kttttttttk.", "kttttttttttk", "kTTTTyyTTTTk", "kttttyyttttk", "kttttkkttttk", "kttttttttttk", "kttttttttttk", ".kTTTTTTTTk.", "..kkkkkkkk.." },
	book = { ".kkkkkkkkkk.", "kbbbbbbbbbBk", "kbbwwwwwbbBk", "kbbwkwkwbbBk", "kbbwwwwwbbBk", "kbbwwkwwbbBk", "kbbbwwwbbbBk", "kbbbbbbbbbBk", "kbbyyyyybbBk", "kbbbbbbbbbBk", "kwwwwwwwwwwk", ".kkkkkkkkkk." },
	star = { ".....kk.....", "....kyyk....", "....kyyk....", "kkkkyyyykkkk", "kyyyyywyyyyk", ".kyyyyyyyyk.", "..kyyyyyyk..", "..kyyyyyyk..", ".kyyyyyyyok.", ".kyyokkoyok.", "kyok....kook", "kkk......kkk" },
	gear = { "....kkkk....", ".kk.kllk.kk.", "kllkkllkkllk", "klllllllllgk", ".klllkklllk.", "kkllk..kllkk", "kllgk..kllgk", ".klllkkllgk.", "klllllllllgk", "kllkkggkkggk", ".kk.kggk.kk.", "....kkkk...." },
	scope = { "...kkkkkk...", "..kccrrcck..", ".kcccrrccck.", "kccccrrcccck", "kccccrrcccck", "krrrrkkrrrrk", "krrrrkkrrrrk", "kccccrrcccck", "kccccrrcccck", ".kcccrrccck.", "..kccrrcck..", "...kkkkkk..." },
	fire = { "......k.....", ".....kyk....", "k...kyyk..k.", "yk.kyyyykky.", ".kyyywwyyyk.", "..kywwwwyyk.", "kkyywwwwyykk", ".kyywwwwyok.", "..kyywwyook.", ".kyoyyyoyok.", "kok.kook.kok", "k....kk....k" },
	reload = { "...kkkkkk.k.", "..knnnnnnkkk", ".knnkkkknnnk", "knnk...knnnk", "knk...knnnnk", "kk....kkkkkk", "kkkkkk....kk", "kNNNNk...knk", "kNNNk...kNNk", "kNNNkkkkNNk.", "kkkNNNNNNk..", ".k.kkkkkk..." },
	lock = { "...kkkkkk...", "..kllllllk..", ".klkkkkkklk.", ".klk....klk.", ".kkkkkkkkkk.", "kyyyyyyyyyyk", "kyyyykkyyyyk", "kyyyykkyyyyk", "kyyyyokyyyyk", "kyyyyokyyyyk", "koooooooookk", ".kkkkkkkkkk." },
	check = { "............", "..........kk", ".........knk", "........knnk", ".......knnk.", "kk....knnk..", "knk..knnk...", "knnkknnk....", ".knnnnk.....", "..knnk......", "...kk.......", "............" },
	cross = { "kk........kk", "krk......krk", "krrk....krrk", ".krrk..krrk.", "..krrkkrrk..", "...krrrrk...", "...krrrrk...", "..krrkkrrk..", ".krrk..krrk.", "krrk....krrk", "krk......krk", "kk........kk" },
	fence = { ".kk..kk..kk.", "kwwkkwwkkwwk", "kwwkkwwkkwwk", "kwwkkwwkkwwk", "kwwwwwwwwwwk", "kllllllllllk", "kwwkkwwkkwwk", "kwwkkwwkkwwk", "kwwwwwwwwwwk", "kllllllllllk", "kwwkkwwkkwwk", "kkkkkkkkkkkk" },
	up = { ".....kk.....", "....knnk....", "...knnnnk...", "..knnnnnnk..", ".knnnnnnnnk.", "kkkknnnnkkkk", "...knnnnk...", "...knnnnk...", "...kNNNNk...", "...kNNNNk...", "...kkkkkk...", "............" },
	mountain = { "............", ".....kk.....", "....kwwk....", "...kwwwwk...", "...kwlwlk.k.", "..kbblbbkkwk", ".kbbbbbbkwwk", ".kbbbbBBkbbk", "kbbbbBBBBbbk", "kbbbBBBBBBBk", "kBBBBBBBBBBk", "kkkkkkkkkkkk" },
}
local Icons = {}
function Icons.new(name: string, parent: Instance, size: UDim2, pos: UDim2?, anchor: Vector2?, tint: Color3?): Frame
	local root = Instance.new("Frame")
	root.Name = "Icon_" .. name
	root.BackgroundTransparency = 1
	root.Size = size
	root.Position = pos or UDim2.fromScale(0.5, 0.5)
	root.AnchorPoint = anchor or Vector2.new(0.5, 0.5)
	local ar = Instance.new("UIAspectRatioConstraint")
	ar.Parent = root
	local map = MAPS[name]
	local used: { [number]: boolean } = {}
	for y = 1, 12 do
		for x = 1, 12 do
			local c = map[y]:sub(x, x)
			if c ~= "." and not used[y * 100 + x] then
				local w, h = 1, 1
				while x + w <= 12 and map[y]:sub(x + w, x + w) == c and not used[y * 100 + x + w] do w += 1 end
				while y + h <= 12 do
					local ok = true
					for i = x, x + w - 1 do if map[y + h]:sub(i, i) ~= c or used[(y + h) * 100 + i] then ok = false; break end end
					if not ok then break end
					h += 1
				end
				for a = y, y + h - 1 do for i = x, x + w - 1 do used[a * 100 + i] = true end end
				local f = Instance.new("Frame")
				f.BorderSizePixel = 0
				f.BackgroundColor3 = tint or PAL[c]
				f.Position = UDim2.fromScale((x - 1) / 12, (y - 1) / 12)
				f.Size = UDim2.new(w / 12, 1, h / 12, 1) -- +1px closes rounding seams
				f.Parent = root
			end
		end
	end
	root.Parent = parent
	return root
end
Icons.MAPS = MAPS
return Icons
