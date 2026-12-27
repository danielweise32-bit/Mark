-- A model made of parts that is moved as one piece: animals, food, shopkeepers. Nothing is
-- welded or simulated; every part is put in its place in a single call.
local Workspace = game:GetService("Workspace")
local Kit = require(script.Parent.Kit)
local Puppet = {}
Puppet.__index = Puppet

-- `build(model)` fills the model around the origin, standing on y = 0 and facing -z.
function Puppet.new(name: string, build: any): any
	local m = Kit.model(name, nil)
	build(m)
	local self = setmetatable({ model = m, parts = {}, list = {}, k = 1 }, Puppet)
	local top, wide, long = 0, 0, 0
	for i, p in m:GetChildren() do
		self.parts[i] = { cf = p.CFrame, size = p.Size }
		self.list[i] = p
		local half = p.Size / 2
		local r, u, l = p.CFrame.RightVector, p.CFrame.UpVector, p.CFrame.LookVector
		top = math.max(top, p.CFrame.Y + math.abs(r.Y) * half.X + math.abs(u.Y) * half.Y + math.abs(l.Y) * half.Z)
		wide = math.max(wide, math.abs(p.CFrame.X) + math.abs(r.X) * half.X + math.abs(u.X) * half.Y + math.abs(l.X) * half.Z)
		long = math.max(long, math.abs(p.CFrame.Z) + math.abs(r.Z) * half.X + math.abs(u.Z) * half.Y + math.abs(l.Z) * half.Z)
	end
	self.height, self.width, self.length = top, wide * 2, long * 2
	return self
end
-- Stands it on `cf`, `k` times its built size. With `parts` and `cfs` it only adds itself to
-- those lists, so a caller can move many at once.
function Puppet:place(cf: CFrame, k: number?, parts: any?, cfs: any?)
	local s = k or 1
	local resize = s ~= self.k
	local own = parts == nil
	local ps, cs = parts or self.list, cfs or table.create(#self.list)
	for i, q in self.parts do
		table.insert(cs, cf * (q.cf.Rotation + q.cf.Position * s))
		if not own then
			table.insert(ps, self.list[i])
		end
		if resize then
			self.list[i].Size = q.size * s
		end
	end
	self.k = s
	if own then
		Workspace:BulkMoveTo(ps, cs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end
function Puppet:show(parent: any?)
	if self.model.Parent ~= parent then
		self.model.Parent = parent
	end
end
function Puppet:destroy()
	self.model:Destroy()
end

return Puppet
