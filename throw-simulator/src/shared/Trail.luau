-- The ragged black-violet ribbon behind the projectile: a fixed set of blocks re-laid every
-- frame between two points, denser and wider towards the viewer.
local Workspace = game:GetService("Workspace")
local Kit = require(script.Parent.Kit)
local hex = Color3.fromHex
local V = Vector3.new
local Trail = {}
Trail.__index = Trail

local STEPS = 30
local DARK = { hex("120822"), hex("1A0C30"), hex("0D0519"), hex("160A2A") }
local EDGE = { hex("2C1450"), hex("3E1C6E"), hex("1E0D3A"), hex("54268E"), hex("2C1450"), hex("6A34A8") }
local SLIVERS = 8

function Trail.new(parent: any)
	local m = Kit.model("Trail", parent)
	local self = setmetatable({ model = m, parts = {}, core = {}, rng = Random.new(7), shown = true }, Trail)
	for i = 1, STEPS do
		for k = 1, 2 + SLIVERS do
			local dark = k <= 2
			local p = Kit.block(m, CFrame.new(0, -5000, 0), V(1, 0.05, 1), if dark then DARK[(i + k) % 4 + 1] else EDGE[(i * 5 + k) % 6 + 1], nil, if dark then 0 else 0.15)
			table.insert(self.parts, { part = p, i = i, k = k })
		end
	end
	for i = 1, 10 do
		self.core[i] = Kit.block(m, CFrame.new(0, -5000, 0), V(0.2, 0.05, 1), Color3.new(1, 1, 1), Enum.Material.Neon, 0.15)
	end
	return self
end

-- head = the projectile, tail = nearest visible point. `up` is the side facing the viewer.
-- `core` is the colour of the bright thread down the middle, when there is one.
function Trail:lay(head: Vector3, tail: Vector3, up: Vector3, width: number, f: number, core: Color3?, coreWidth: number?)
	local axis = tail - head
	local len = axis.Magnitude
	if len < 0.5 then
		return
	end
	local d = axis / len
	local right = d:Cross(up).Unit
	local n = right:Cross(d).Unit
	local parts, cfs = {}, {}
	local rng = self.rng
	-- steps shrink towards the tail so they look even on screen
	local function at(u: number): number
		return len * (1 - (1 - u) ^ 2.1)
	end
	for _, q in self.parts do
		local a, b = at((q.i - 1) / STEPS), at(q.i / STEPS)
		local s = (a + b) / 2
		local taper = math.clamp(0.42 + s / len * 1.1, 0, 1)
		local w = width * taper
		local wave = math.sin(s * 0.55 + f * 1.9 + q.k * 1.7)
		local twist = math.sin(s * 0.3 + f * 1.3 + q.k) * 0.5
		local off, size, lift
		local l = (b - a) * 1.12
		if q.k == 1 then
			off, size, lift = wave * w * 0.05, w * rng:NextNumber(0.5, 0.62), 0
		elseif q.k == 2 then
			off, size, lift = -wave * w * 0.1, w * rng:NextNumber(0.34, 0.5), 0.03
		else
			-- long hairs along both edges
			local edge = if q.k % 2 == 0 then 1 else -1
			local out = rng:NextNumber(0, 1)
			off = edge * w * (0.2 + 0.3 * out * out)
			size = w * rng:NextNumber(0.012, 0.05)
			lift = 0.05 + 0.01 * q.k
			l = (b - a) * rng:NextNumber(1.2, 3)
		end
		q.part.Size = V(size, 0.04, l)
		local pos = head + d * s + right * off + n * (lift + math.abs(twist) * 0.1)
		table.insert(parts, q.part)
		table.insert(cfs, CFrame.fromMatrix(pos, right, n, right:Cross(n)) * CFrame.Angles(0, rng:NextNumber(-0.05, 0.05) * math.min(1, size / l * 6), twist * 0.5))
	end
	for i, p in self.core do
		table.insert(parts, p)
		if core then
			local a, b = at((i - 1) / 10), at(i / 10)
			p.Color = core
			p.Size = V(width * (coreWidth or 0.07), 0.05, (b - a) * 1.02)
			table.insert(cfs, CFrame.fromMatrix(head + d * (a + b) / 2 + n * 0.16, right, n, right:Cross(n)))
		else
			table.insert(cfs, CFrame.new(0, -5000, 0))
		end
	end
	Workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	self.shown = true
end
function Trail:hide()
	if not self.shown then
		return
	end
	self.shown = false
	local parts, cfs = {}, {}
	for _, p in self.model:GetChildren() do
		table.insert(parts, p)
		table.insert(cfs, CFrame.new(0, -5000, 0))
	end
	Workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

return Trail
