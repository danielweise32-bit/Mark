-- The eclipse: a thin glowing ring with rays. During the flight it is kept at a fixed
-- distance in front of the haze and scaled, so it reads as a far-off body.
local Workspace = game:GetService("Workspace")
local Kit = require(script.Parent.Kit)
local hex = Color3.fromHex
local V = Vector3.new
local Eclipse = {}
Eclipse.__index = Eclipse

-- diameter 1, lying in the local XY plane
function Eclipse.new(parent: any)
	local m = Kit.model("Eclipse", parent)
	local self = setmetatable({ model = m, parts = {} }, Eclipse)
	local function add(p: any)
		table.insert(self.parts, { part = p, cf = p.CFrame, size = p.Size, color = p.Color })
	end
	local N = 28
	for _, q in { { 0.5, 0.075, hex("F05AD0"), 0.55, 0.012 }, { 0.5, 0.03, hex("FFE6FA"), 0, 0.03 } } do
		for i = 0, N - 1 do
			local a = i / N * math.pi * 2
			add(Kit.block(m, CFrame.Angles(0, 0, a) * CFrame.new(q[1], 0, 0), V(q[2], 2 * q[1] * math.tan(math.pi / N) * 1.08, q[5]), q[3], Enum.Material.Neon, q[4]))
		end
	end
	for i = 0, 15 do
		local a = (i + 0.5) / 16 * math.pi * 2
		local l = if i % 2 == 0 then 0.16 else 0.1
		add(Kit.block(m, CFrame.Angles(0, 0, a) * CFrame.new(0.5 + l / 2, 0, 0), V(l, 0.022, 0.022), hex("FFD2F2"), Enum.Material.Neon))
	end
	local disc = Kit.cylinder(m, CFrame.Angles(0, math.pi / 2, 0), 0.01, 0.98, hex("3A2CA8"), nil, 0.55)
	add(disc)
	return self
end
-- From high above it burns pink and gold with nothing inside the ring; down the lane it
-- is violet round a dark disc.
function Eclipse:setWarm(warm: boolean)
	if self.warm == warm then
		return
	end
	self.warm = warm
	for i, p in self.parts do
		if i == #self.parts then
			p.part.Transparency = if warm then 1 else 0.55
		elseif warm then
			p.part.Color = if i <= 28 then hex("FF4E70") elseif i <= 56 then hex("FFC2B4") else hex("FF8C94")
		else
			p.part.Color = p.color
		end
	end
end
function Eclipse:place(cf: CFrame, diameter: number)
	local parts, cfs = {}, {}
	local resize = self.diameter == nil or math.abs(diameter / self.diameter - 1) > 0.004
	for i, p in self.parts do
		parts[i] = p.part
		cfs[i] = cf * (p.cf.Rotation + p.cf.Position * diameter)
		if resize then
			p.part.Size = p.size * diameter
		end
	end
	if resize then
		self.diameter = diameter
	end
	Workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
end
function Eclipse:hide()
	self:place(CFrame.new(0, -4000, 0), self.diameter or 1)
end
return Eclipse
