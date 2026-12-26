--!strict
-- Trees that come between a cinematic camera and its star fade away, then grow back.
local Foliage = {}
local KINDS = { Tree = true, Pine = true, Palm = true, SnowGolem = true, Cloud = true, Lamp = true }

type Plant = { at: Vector3, r: number, a: number, shown: number, model: Model, parts: { any }? }
local plants: { Plant }? = nil

local function gather(): { Plant }
	local list: { Plant } = {}
	for _, m in workspace:WaitForChild("Map"):GetDescendants() do
		if m:IsA("Model") and KINDS[m.Name] then
			local cf, size = m:GetBoundingBox()
			table.insert(list, { at = cf.Position, r = size.Magnitude * 0.42, a = 0, shown = 0, model = m, parts = nil })
		end
	end
	return list
end

local function show(p: Plant)
	if math.abs(p.a - p.shown) < 0.04 and p.a ~= 0 and p.a ~= 1 or p.a == p.shown then return end
	p.shown = p.a
	if not p.parts then
		-- collected late because stud textures are added at runtime
		local parts: { any } = {}
		for _, d in p.model:GetDescendants() do if d:IsA("BasePart") or d:IsA("Decal") then table.insert(parts, d) end end
		p.parts = parts
	end
	for _, d in p.parts :: { any } do d.LocalTransparencyModifier = p.a end
end

-- Call every frame while a cinematic camera is live. `room` widens the cleared lane near the subject.
function Foliage.clear(eye: Vector3, subject: Vector3, room: number, dt: number)
	local list = plants or gather()
	plants = list
	local line = subject - eye
	local len2 = math.max(1, line:Dot(line))
	for _, p in list do
		local u = math.clamp((p.at - eye):Dot(line) / len2, 0, 1)
		local hide = u < 0.97 and (eye + line * u - p.at).Magnitude < p.r + 3 + room * u * 0.6
		if hide or p.a > 0 then
			p.a = if hide then math.min(1, p.a + dt * 7) else math.max(0, p.a - dt * 3)
			show(p)
		end
	end
end

function Foliage.restore()
	for _, p in plants or {} do
		if p.a > 0 then p.a = 0; show(p) end
	end
end
return Foliage
