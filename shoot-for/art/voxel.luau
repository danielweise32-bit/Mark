--!strict
-- Voxel sculpting toolkit (bake-time only).
-- A Sculpt is a sparse voxel grid you shape with chunky super-ellipsoids, boxes and paint
-- strokes. `cover` turns it into the smallest practical set of boxes: hidden interior voxels
-- are wildcards, so a rounded body bakes to a few dozen Parts instead of thousands.

export type Box = { x0: number, y0: number, z0: number, x1: number, y1: number, z1: number, color: string }
export type Detail = { pos: Vector3, size: Vector3, color: string, kind: string?, rot: Vector3?, name: string? }

local Sculpt = {}
Sculpt.__index = Sculpt

local OFF = 512
local function key(x: number, y: number, z: number): number
	return (x + OFF) * 1048576 + (y + OFF) * 1024 + (z + OFF)
end

function Sculpt.new()
	return setmetatable({ cells = {} :: { [number]: string }, details = {} :: { any }, lo = { 999, 999, 999 }, hi = { -999, -999, -999 } }, Sculpt)
end

function Sculpt:set(x, y, z, c)
	self.cells[key(x, y, z)] = c
	local lo, hi = self.lo, self.hi
	if x < lo[1] then lo[1] = x end
	if y < lo[2] then lo[2] = y end
	if z < lo[3] then lo[3] = z end
	if x > hi[1] then hi[1] = x end
	if y > hi[2] then hi[2] = y end
	if z > hi[3] then hi[3] = z end
end

local function inside(x, y, z, cx, cy, cz, rx, ry, rz, n)
	local dx, dy, dz = math.abs(x + 0.5 - cx) / rx, math.abs(y + 0.5 - cy) / ry, math.abs(z + 0.5 - cz) / rz
	return dx ^ n + dy ^ n + dz ^ n <= 1
end

-- Chunky ellipsoid. n = 2 is round, 3-4 is boxier.
function Sculpt:e(cx, cy, cz, rx, ry, rz, c, n)
	n = n or 2.5
	for x = math.floor(cx - rx), math.ceil(cx + rx) do
		for y = math.floor(cy - ry), math.ceil(cy + ry) do
			for z = math.floor(cz - rz), math.ceil(cz + rz) do
				if inside(x, y, z, cx, cy, cz, rx, ry, rz, n) then self:set(x, y, z, c) end
			end
		end
	end
	return self
end

-- Solid box, inclusive voxel bounds.
function Sculpt:b(x0, y0, z0, x1, y1, z1, c)
	for x = x0, x1 do
		for y = y0, y1 do
			for z = z0, z1 do self:set(x, y, z, c) end
		end
	end
	return self
end

-- Repaint only what already exists.
function Sculpt:pb(x0, y0, z0, x1, y1, z1, c)
	for x = x0, x1 do
		for y = y0, y1 do
			for z = z0, z1 do
				local k = key(x, y, z)
				if self.cells[k] then self.cells[k] = c end
			end
		end
	end
	return self
end

function Sculpt:pe(cx, cy, cz, rx, ry, rz, c, n)
	n = n or 2.5
	for x = math.floor(cx - rx), math.ceil(cx + rx) do
		for y = math.floor(cy - ry), math.ceil(cy + ry) do
			for z = math.floor(cz - rz), math.ceil(cz + rz) do
				local k = key(x, y, z)
				if self.cells[k] and inside(x, y, z, cx, cy, cz, rx, ry, rz, n) then self.cells[k] = c end
			end
		end
	end
	return self
end

function Sculpt:cut(x0, y0, z0, x1, y1, z1)
	for x = x0, x1 do
		for y = y0, y1 do
			for z = z0, z1 do self.cells[key(x, y, z)] = nil end
		end
	end
	return self
end

-- Sub-voxel accent (eyes, nostrils, whiskers). Centre + size in voxel units.
function Sculpt:d(x, y, z, sx, sy, sz, color, kind, rot)
	table.insert(self.details, { pos = { x, y, z }, size = { sx, sy, sz }, color = color, kind = kind, rot = rot })
	return self
end

-- Same accent on both sides of the body.
function Sculpt:d2(x, y, z, sx, sy, sz, color, kind, rot)
	self:d(x, y, z, sx, sy, sz, color, kind, rot)
	return self:d(-x, y, z, sx, sy, sz, color, kind, rot and { rot[1], -rot[2], -rot[3] })
end

function Sculpt:cover(): { Box }
	local cells, lo, hi = self.cells, self.lo, self.hi
	local open, count = {}, 0 -- surface voxels still to be covered
	local interior = {}
	for x = lo[1], hi[1] do
		for y = lo[2], hi[2] do
			for z = lo[3], hi[3] do
				local k = key(x, y, z)
				if cells[k] then
					if cells[k + 1048576] and cells[k - 1048576] and cells[k + 1024] and cells[k - 1024] and cells[k + 1] and cells[k - 1] then
						interior[k] = true
					else
						open[k] = { x, y, z }
						count += 1
					end
				end
			end
		end
	end

	local function slabOk(b, c)
		for x = b[1], b[4] do
			for y = b[2], b[5] do
				for z = b[3], b[6] do
					local k = key(x, y, z)
					local v = cells[k]
					if not v or (v ~= c and not interior[k]) then return false end
				end
			end
		end
		return true
	end
	local orders = { { 1, 2, 3 }, { 1, 3, 2 }, { 2, 1, 3 }, { 2, 3, 1 }, { 3, 1, 2 }, { 3, 2, 1 } }
	local function grow(seed, c, order)
		local b = { seed[1], seed[2], seed[3], seed[1], seed[2], seed[3] }
		for _, axis in order do
			for _, dir in { 1, -1 } do
				while true do
					local s = table.clone(b)
					if dir == 1 then
						s[axis] = b[axis + 3] + 1
						s[axis + 3] = s[axis]
					else
						s[axis] = b[axis] - 1
						s[axis + 3] = s[axis]
					end
					if not slabOk(s, c) then break end
					if dir == 1 then b[axis + 3] += 1 else b[axis] -= 1 end
				end
			end
		end
		return b
	end
	local function gain(b)
		local g = 0
		for x = b[1], b[4] do
			for y = b[2], b[5] do
				for z = b[3], b[6] do
					if open[key(x, y, z)] then g += 1 end
				end
			end
		end
		return g
	end

	local out = {}
	while count > 0 do
		local seeds = {}
		for k, v in open do table.insert(seeds, { k, v }) end
		table.sort(seeds, function(a, b) return a[1] < b[1] end)
		local step = math.max(1, #seeds // 36)
		local best, bestGain, bestColor = nil, 0, ""
		for i = 1, #seeds, step do
			local c = cells[seeds[i][1]]
			for _, o in orders do
				local b = grow(seeds[i][2], c, o)
				local g = gain(b)
				if g > bestGain then best, bestGain, bestColor = b, g, c end
			end
		end
		for x = best[1], best[4] do
			for y = best[2], best[5] do
				for z = best[3], best[6] do
					local k = key(x, y, z)
					if open[k] then open[k] = nil; count -= 1 end
				end
			end
		end
		table.insert(out, { x0 = best[1], y0 = best[2], z0 = best[3], x1 = best[4] + 1, y1 = best[5] + 1, z1 = best[6] + 1, color = bestColor })
	end
	return out
end

return Sculpt
