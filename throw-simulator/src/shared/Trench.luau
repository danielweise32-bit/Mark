-- The trench itself: checkered floor, walls, ledges and the stair-step lip, plus the
-- square stud relief that is close enough to the opening camera to be seen.
local Config = require(script.Parent.Config)
local Kit = require(script.Parent.Kit)

local Trench = {}
local L, R, FY, LY, RY, LEDGE = Config.LEFT_X, Config.RIGHT_X, Config.FLOOR_Y, Config.LIP_Y, Config.RIM_Y, Config.LEDGE

-- How many checks the lip hangs down in each column, read off the reference.
local FRINGE = { 2, 3, 2, 1, 2, 1 }
-- Past the first areas the lip is one short course with a ragged edge under it.
local RAGGED = { 1, 2, 0, 1, 0, 2, 1, 0 }
local function fringe(col: number, offset: number): number
	return FRINGE[(col + offset) % #FRINGE + 1]
end
Trench.fringe = fringe

-- Checker tiles over a base slab. `place(u, v)` maps tile space to a CFrame.
function Trench.section(parent: any, z0: number, z1: number, pal: any, c: number, opts: any?)
	opts = opts or {}
	local len = z0 - z1
	local mid = (z0 + z1) / 2
	local rows = math.floor(len / c + 0.5)
	local dz = len / rows
	-- keeps the pattern continuous across sections
	local r0 = if c > 4 then math.floor(-z0 / len + 0.5) * rows else math.floor(-z0 / c + 0.5)
	local top, side = Kit.top, Kit.side
	local E = 0.06
	-- base slabs carry the darker shade
	Kit.box(parent, L, FY - 2, z0, R, FY, z1, top(pal.floor[1]))
	if not opts.noWalls then
		Kit.box(parent, L - 3, FY - 2, z0, L, LY - 0.1, z1, side(pal.wall[1]))
		Kit.box(parent, R, FY - 2, z0, R + 3, LY - 0.1, z1, side(pal.wall[1]))
		Kit.box(parent, L - LEDGE, LY - 2, z0, L, LY, z1, top(pal.ledge[1]))
		Kit.box(parent, R, LY - 2, z0, R + LEDGE, LY, z1, top(pal.ledge[1]))
		Kit.box(parent, L - LEDGE - 3, LY - 2, z0, L - LEDGE, RY - 0.1, z1, side(pal.upper[1]))
		Kit.box(parent, R + LEDGE, LY - 2, z0, R + LEDGE + 3, RY - 0.1, z1, side(pal.upper[1]))
		Kit.box(parent, L - LEDGE - 420, RY - 2, z0, L - LEDGE, RY, z1, top(pal.rim[1]))
		Kit.box(parent, R + LEDGE, RY - 2, z0, R + LEDGE + 420, RY, z1, top(pal.rim[1]))
	end
	local function tiles(n: number, build: any)
		for r = 0, rows - 1 do
			for k = 0, n - 1 do
				if (r + r0 + k) % 2 == 0 then
					build(k, z0 - r * dz, z0 - (r + 1) * dz)
				end
			end
		end
	end
	local nf = math.floor((R - L) / c + 0.5)
	local fw = (R - L) / nf
	local bands = opts.bands
	local function floorOf(zm: number): any
		if bands then
			for _, b in bands do
				if zm >= b.to then
					return b.floor
				end
			end
		end
		return pal.floor
	end
	if bands then
		for i, b in bands do
			local a, e = math.min(z0, b.from), math.max(z1, b.to)
			if a > e then
				Kit.box(parent, L, FY, a, R, FY + 0.03, e, top(b.floor[1]))
			end
			if i > 1 and b.from <= z0 and b.from > z1 then
				Kit.box(parent, L, FY, b.from + 0.4, R, FY + 0.14, b.from - 0.4, Color3.fromHex("F4F8EA"))
			end
		end
	end
	tiles(nf, function(k, a, b)
		Kit.box(parent, L + k * fw, FY, a, L + (k + 1) * fw, FY + E, b, top(floorOf((a + b) / 2)[2]))
	end)
	if opts.noWalls then
		return
	end
	local nw = math.floor((LY - FY) / c + 0.5)
	local wh = (LY - FY) / nw
	if c > 8 then
		wh = 40 / nw
	end
	local soft = if c > 8 then 0.55 else 0
	local wcol, ucol = side(pal.wall[2]:Lerp(pal.wall[1], soft)), side(pal.upper[2]:Lerp(pal.upper[1], soft))
	tiles(nw, function(k, a, b)
		local y0, y1 = FY + k * wh, FY + (k + 1) * wh
		Kit.box(parent, L, y0, a, L + E, y1 - 0.12, b, wcol)
		Kit.box(parent, R - E, y0, a, R, y1 - 0.12, b, wcol)
	end)
	local nu = math.floor((RY - LY) / c + 0.5)
	local uh = (RY - LY) / nu
	tiles(nu, function(k, a, b)
		local y0, y1 = LY + k * uh, LY + (k + 1) * uh
		Kit.box(parent, L - LEDGE, y0, a, L - LEDGE + E, y1 - 0.12, b, ucol)
		Kit.box(parent, R + LEDGE - E, y0, a, R + LEDGE, y1 - 0.12, b, ucol)
	end)
	local nl = math.floor(LEDGE / c + 0.5)
	local lw = LEDGE / nl
	local lcol = top(pal.ledge[2])
	local lglow = if opts.glow then Enum.Material.Neon else nil
	if lglow then
		lcol = pal.ledge[2]
		Kit.box(parent, L - LEDGE, LY, z0, L, LY + E / 2, z1, pal.ledge[1], lglow)
		Kit.box(parent, R, LY, z0, R + LEDGE, LY + E / 2, z1, pal.ledge[1], lglow)
	end
	if opts.planks then
		for r = 0, rows - 1, 2 do
			local a, b = z0 - r * dz, z0 - (r + 1) * dz
			Kit.box(parent, L - LEDGE, LY, a, L, LY + E, b, lcol)
			Kit.box(parent, R, LY, a, R + LEDGE, LY + E, b, lcol)
		end
		nl = 0
	end
	tiles(nl, function(k, a, b)
		Kit.box(parent, L - LEDGE + k * lw, LY, a, L - LEDGE + (k + 1) * lw, LY + E, b, lcol, lglow)
		Kit.box(parent, R + k * lw, LY, a, R + (k + 1) * lw, LY + E, b, lcol, lglow)
	end)
	-- studded courses: full-length rows, which is all that survives at flight speed
	if not opts.plain then
		local g1, g2 = side(Kit.scale(pal.wall[1], 0.86)), side(Kit.scale(pal.upper[1], 0.86))
		for y = 1, 39 do
			if y % (if c > 8 then 4 else 2) == 1 then
				Kit.box(parent, L, FY + y, z0, L + E + 0.03, FY + y + 0.34, z1, g1)
				Kit.box(parent, R - E - 0.03, FY + y, z0, R, FY + y + 0.34, z1, g1)
				Kit.box(parent, L - LEDGE, LY + y, z0, L - LEDGE + E + 0.03, LY + y + 0.34, z1, g2)
				Kit.box(parent, R + LEDGE - E - 0.03, LY + y, z0, R + LEDGE, LY + y + 0.34, z1, g2)
			end
		end
	end
	-- lips
	local glow = if opts.glow then Enum.Material.Neon else nil
	-- one full-length course, light tiles on it, then whatever hangs below
	local function lip(x: number, dir: number, yTop: number, offset: number)
		local colors = { side(pal.lip[1]), side(pal.lip[2]) }
		if glow then
			colors = { pal.lip[1], pal.lip[2] }
		end
		Kit.box(parent, x, yTop - wh, z0, x + dir * 0.96, yTop + 0.1, z1, colors[1], glow)
		for r = 0, rows - 1 do
			local a, b = z0 - r * dz, z0 - (r + 1) * dz
			for k = 0, fringe(r + r0, offset) - 1 do
				local col = (r + r0 + k) % 2 + 1
				if k > 0 or col == 2 then
					Kit.box(parent, x, yTop - (k + 1) * wh, a, x + dir * 1, yTop - k * wh + (if k == 0 then 0.12 else 0), b, colors[col], glow)
				end
			end
		end
	end
	if c >= 8 then
		local n = math.floor(len / (if c > 8 then 6 else 5.5) / 2 + 0.5) * 2
		local w, n0, h = len / n, math.floor(-z0 / len + 0.5) * n, 4.6
		lip = function(x: number, dir: number, yTop: number, offset: number)
			local colors = { side(pal.lip[1]), side(pal.lip[2]) }
			if glow then
				colors = { pal.lip[1], pal.lip[2] }
			end
			Kit.box(parent, x, yTop - h, z0, x + dir * 0.96, yTop + 0.1, z1, colors[1], glow)
			for i = 0, n - 1 do
				local a, b = z0 - i * w, z0 - (i + 1) * w
				local light = (i + n0) % 2 == 0
				if light then
					Kit.box(parent, x, yTop - h, a, x + dir * 1, yTop + 0.12, b, colors[2], glow)
				end
				local hang = RAGGED[(i + n0 + offset) % #RAGGED + 1]
				if hang > 0 then
					Kit.box(parent, x, yTop - h - hang * 3.6, a, x + dir * 1, yTop - h, b, colors[if light then 1 else 2], glow)
				end
			end
		end
	end
	lip(L, 1, LY, 0)
	lip(R, -1, LY, 2)
	lip(L - LEDGE, 1, RY, 3)
	lip(R + LEDGE, -1, RY, 5)
end

-- Small square pits and raised studs on the near walls and lips.
function Trench.relief(parent: any, pal: any, zNear: number, zFarLeft: number, zFarRight: number)
	local side = Kit.side
	local pitL, pitD = side(Color3.fromHex("522D13")), side(Color3.fromHex("3E2015"))
	local edge = side(Color3.fromHex("A9735A"))
	local edgeD = side(Color3.fromHex("8F5A48"))
	local function wall(x: number, dir: number, zA: number, zB: number, offset: number)
		for col = 0, math.floor((zA - zB) / 4) - 1 do
			local worldCol = math.floor((0 - zA) / 4 + 0.5) + col
			local za = zA - col * 4
			-- the bright edges sink into the wall with distance
			local fade = math.clamp((-za - 14) / 50, 0, 1) * 0.75
			local edge = edge:Lerp(side(Color3.fromHex("7A4928")), fade)
			local edgeD = edgeD:Lerp(side(Color3.fromHex("653A24")), fade)
			local pitL = pitL:Lerp(side(Color3.fromHex("7A4928")), fade * 0.45)
			local pitD = pitD:Lerp(side(Color3.fromHex("653A24")), fade * 0.45)
			local d = fringe(worldCol % 36, offset)
			for row = 0, 9 do
				if row <= 9 - d then
					local lightTile = (worldCol + row) % 2 == 0
					for i = 0, 3 do
						for j = 0, 3 do
							local z = za - i - 0.5
							local y = FY + row * 4 + j + 0.5
							if (i + j) % 2 == 0 then
								Kit.box(parent, x, y - 0.24, z + 0.24, x + dir * 0.09, y + 0.24, z - 0.24, if lightTile then pitL else pitD)
								if za > -60 then
									Kit.box(parent, x, y - 0.32, z + 0.27, x + dir * 0.10, y - 0.24, z - 0.24, if lightTile then edge else edgeD)
								end
							else
								Kit.box(parent, x, y + 0.14, z + 0.25, x + dir * 0.10, y + 0.24, z - 0.22, if lightTile then edge else edgeD)
							end
						end
					end
				elseif za > -100 then
					-- studs on the grass lip
					local k = 9 - row
					local lightTile = (worldCol + k) % 2 == 1
					local face = side(if lightTile then Color3.fromHex("5CE82A") else Color3.fromHex("27B106"))
					for i = 0, 3 do
						for j = 0, 3 do
							if (i + j) % 2 == 0 then
								local z = za - i - 0.5
								local y = FY + row * 4 + j + 0.5
								Kit.box(parent, x + dir * 1, y - 0.24, z + 0.24, x + dir * 1.08, y + 0.24, z - 0.24, face)
							end
						end
					end
				end
			end
		end
	end
	wall(L, 1, zNear, zFarLeft, 0)
	wall(R, -1, -24, zFarRight, 2)
	-- the left upper wall is in plain view too, far enough away for the pits alone
	if zFarLeft < -60 then
		local uL, uD = side(Color3.fromHex("4A2A1C")), side(Color3.fromHex("402419"))
		for z = -36, -142, -1 do
			for y = 0, 27 do
				if (z + y) % 2 == 0 then
					local lightTile = (math.floor(-z / 4) + math.floor(y / 4)) % 2 == 0
					Kit.box(parent, L - LEDGE, LY + 10 + y + 0.26, z - 0.26, L - LEDGE + 0.09, LY + 10 + y + 0.74, z - 0.74, if lightTile then uL else uD)
				end
			end
		end
	end
end

-- The raised yellow-orange throwing platform with its 4 x 4 studs per check.
function Trench.platform(parent: any)
	local top = Kit.top
	local X0, X1, Z0, Z1 = -42, 34, 0, 12
	local yellow, orange = top(Color3.fromHex("DDB912")), top(Color3.fromHex("E38314"))
	Kit.box(parent, X0, -13, Z0, X1, 0, Z1, orange)
	for i = 0, (X1 - X0) / 4 - 1 do
		for k = 0, math.ceil((Z1 - Z0) / 4) - 1 do
			if (i + k) % 2 == 1 then
				Kit.box(parent, X0 + i * 4, 0, Z0 + k * 4, X0 + i * 4 + 4, 0.03, math.min(Z1, Z0 + k * 4 + 4), yellow)
			end
		end
	end
	local edgeY, edgeO = top(Color3.fromHex("BE8A0A")), top(Color3.fromHex("BC4E08"))
	local yA, yB = top(Color3.fromHex("E8D220")), top(Color3.fromHex("E0A41C"))
	local oA, oB = top(Color3.fromHex("E7912A")), top(Color3.fromHex("D65A1E"))
	local H = 0.205
	for i = 0, X1 - X0 - 1 do
		local x = X0 + i + 0.5
		if x > -24 and x < 16 then
			for k = 0, Z1 - Z0 - 1 do
				local z = Z0 + k + 0.5
				local isYellow = (math.floor(i / 4) + math.floor(k / 4)) % 2 == 1
				local alt = (i + k) % 2 == 0
				Kit.box(parent, x - H - 0.045, 0.03, z - H - 0.045, x + H + 0.045, 0.05, z + H + 0.045, if isYellow then edgeY else edgeO)
				Kit.box(parent, x - H, 0.05, z - H + 0.03, x + H, 0.07, z + H, if isYellow then (if alt then yA else yB) else (if alt then oB else oA))
			end
		end
	end
end

return Trench
