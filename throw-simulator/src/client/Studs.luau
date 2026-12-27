-- Classic studs on every surface around the player: a square of small raised blocks that walks
-- along on the ground, and a patch of pits on the wall beside you. Each one takes the colour of
-- the tile it sits on. Only the row that falls behind is laid out again.
local Workspace = game:GetService("Workspace")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("ThrowGame")
local Kit = require(shared:WaitForChild("Kit"))
local Config = require(shared:WaitForChild("Config"))
local V = Vector3.new
local GAP = 2
local L, R, FY = Config.LEFT_X, Config.RIGHT_X, Config.FLOOR_Y
local AWAY = CFrame.new(0, -3000, 0)

local Studs = {}
Studs.__index = Studs

local function patch(parent: any, name: string, n: number, m: number, size: Vector3): any
	local f = Kit.folder(name, parent)
	local cells = {}
	for i = 0, n - 1 do
		cells[i] = {}
		for j = 0, m - 1 do
			cells[i][j] = { part = Kit.block(f, AWAY, size, Color3.new()) }
		end
	end
	return { n = n, m = m, cells = cells }
end

function Studs.new(parent: any, touch: boolean): any
	local n = if touch then 13 else 23
	local root = Kit.folder("Studs", parent)
	local self = setmetatable({ root = root, params = RaycastParams.new() }, Studs)
	self.params.FilterType = Enum.RaycastFilterType.Include
	self.params.FilterDescendantsInstances = { parent:FindFirstChild("ThrowMap") }
	self.ground = patch(root, "Ground", n, n, V(0.94, 0.16, 0.94))
	self.wall = patch(root, "Wall", if touch then 9 else 17, if touch then 7 else 11, V(0.12, 0.8, 0.8))
	return self
end

-- Puts the patch around cell (a, b); `lay` places one stud and says whether it found ground.
local function walk(p: any, a: number, b: number, key: any, lay: any)
	local again = false
	if not p.a or p.key ~= key or math.abs(p.a - a) + math.abs(p.b - b) > 4 then
		p.tries, p.at = 5, os.clock() -- a new place: parts of the map may still be on their way
	elseif p.tries > 0 and os.clock() - p.at > 0.4 then
		p.tries, p.at = p.tries - 1, os.clock()
		again = true
	end
	if p.a == a and p.b == b and p.key == key and not again then
		return
	end
	p.a, p.b, p.key = a, b, key
	local parts, cfs = {}, {}
	for i = a - p.n // 2, a + p.n // 2 do
		for j = b - p.m // 2, b + p.m // 2 do
			local c = p.cells[i % p.n][j % p.m]
			if c.i ~= i or c.j ~= j or c.key ~= key or again and c.empty then
				c.i, c.j, c.key = i, j, key
				local cf = lay(c.part, i, j)
				c.empty = cf == nil
				table.insert(parts, c.part)
				table.insert(cfs, cf or AWAY)
			end
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end
local function lighter(c: Color3, k: number): Color3
	return c:Lerp(Color3.new(1, 1, 1), k)
end

function Studs:update(p: Vector3?)
	if not p then
		if self.shown then
			self.shown = false
			self.root.Parent = nil
		end
		return
	elseif not self.shown then
		self.shown = true
		self.root.Parent = Workspace:FindFirstChild("ThrowScene")
	end
	-- a jump does not lift the studs along; a new floor, a few studs up or down, lays them again
	local level = if self.level and math.abs(p.Y - self.level) < 9 then self.level else p.Y
	self.level = level
	walk(self.ground, math.floor(p.X / GAP), math.floor(p.Z / GAP), level, function(part, i, j)
		local x, z = (i + 0.5) * GAP, (j + 0.5) * GAP
		local r = Workspace:Raycast(V(x, level + 6, z), V(0, -22, 0), self.params)
		if not r or r.Normal.Y < 0.98 or r.Instance.Material == Enum.Material.Neon or r.Instance:GetAttribute("Bare") then
			return nil
		end
		part.Color = lighter(r.Instance.Color, if (i + j) % 2 == 0 then 0.16 else 0.1)
		return CFrame.new(x, r.Position.Y + 0.02, z)
	end)
	local side = if p.Z > -146 or p.Y > 20 then nil elseif p.X < L + 26 then -1 elseif p.X > R - 26 then 1 else nil
	if side then
		local face = if side < 0 then L else R
		walk(self.wall, math.floor(p.Z / GAP), math.floor((FY + 9) / GAP), side, function(part, i, j)
			local z, y = (i + 0.5) * GAP, (j + 0.5) * GAP
			local r = if y > FY + 0.5 then Workspace:Raycast(V(face - side * 7, y, z), V(side * 9, 0, 0), self.params) else nil
			if not r or math.abs(r.Normal.X) < 0.98 or r.Instance.Material == Enum.Material.Neon then
				return nil
			end
			part.Color = r.Instance.Color:Lerp(Color3.new(), if (i + j) % 3 == 0 then 0.42 else 0.26)
			return CFrame.new(r.Position.X, y, z)
		end)
	end
end

return Studs
