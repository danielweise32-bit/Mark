-- Small blocks that burst out of something and fall: one pool for every effect.
local Workspace = game:GetService("Workspace")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("ThrowGame")
local Kit = require(shared:WaitForChild("Kit"))
local V = Vector3.new
local AWAY = CFrame.new(0, -3000, 0)
local Sparks: any = { list = {}, next = 1 }

function Sparks.start(parent: any, touch: boolean)
	local f = Kit.folder("Sparks", parent)
	for i = 1, if touch then 36 else 72 do
		Sparks.list[i] = { part = Kit.block(f, AWAY, V(0.6, 0.6, 0.6), Color3.new(1, 1, 1)), t = 9, life = 0 }
	end
end
-- `n` blocks in `colors` from `at`; `speed` outwards, `drift` added to all of them.
function Sparks.burst(at: Vector3, n: number, colors: any, speed: number, size: number, drift: Vector3?)
	for i = 1, math.min(n, #Sparks.list) do
		local q = Sparks.list[Sparks.next]
		Sparks.next = Sparks.next % #Sparks.list + 1
		local a, up = math.random() * math.pi * 2, math.random()
		q.p = at
		q.v = V(math.cos(a), 0.5 + up * 1.1, math.sin(a)) * speed * (0.6 + 0.5 * math.random()) + (drift or V(0, 0, 0))
		q.t, q.life = 0, 0.5 + 0.35 * math.random()
		q.size = size * (0.6 + 0.8 * math.random())
		q.part.Color = colors[(i - 1) % #colors + 1]
		q.turn = math.random() * 6
	end
end
function Sparks.step(dt: number)
	local parts, cfs = {}, {}
	for _, q in Sparks.list do
		if q.t < q.life then
			q.t += dt
			if q.t >= q.life then
				table.insert(parts, q.part)
				table.insert(cfs, AWAY)
			else
				q.v -= V(0, 60 * dt, 0)
				q.p += q.v * dt
				local s = q.size * (1 - q.t / q.life)
				q.part.Size = V(s, s, s)
				table.insert(parts, q.part)
				table.insert(cfs, CFrame.new(q.p) * CFrame.Angles(q.turn + q.t * 7, q.turn, 0))
			end
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

return Sparks
