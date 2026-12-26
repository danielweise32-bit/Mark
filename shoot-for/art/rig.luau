--!nocheck
-- Turns joint definitions + sculpts into a Motor6D-rigged Model.
-- Root (anchored, invisible) --Motor6D--> limb core --Weld--> limb voxels
local roblox = require("@lune/roblox")
local Sculpt = require("./voxel")
local Instance, CFrame, Vector3, Color3, Enum = roblox.Instance, roblox.CFrame, roblox.Vector3, roblox.Color3, roblox.Enum

local Rig = {}

function Rig.color(hex)
	return Color3.fromRGB(tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5, 6), 16))
end

function Rig.part(props)
	local p = Instance.new(props.shape == "Wedge" and "WedgePart" or "Part")
	p.Name = props.name or "Voxel"
	if props.shape == "Cylinder" then p.Shape = Enum.PartType.Cylinder end
	if props.shape == "Ball" then p.Shape = Enum.PartType.Ball end
	p.Size = props.size
	p.CFrame = props.cf
	p.Color = props.color
	p.Material = Enum.Material[props.material or "SmoothPlastic"]
	p.Transparency = props.t or 0
	p.Reflectance = props.refl or 0
	p.Anchored = props.anchored == true
	p.CanCollide = props.collide == true
	p.CanTouch = false
	p.CanQuery = props.query == true
	p.CastShadow = props.shadow ~= false
	p.Massless = not p.Anchored
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = props.parent
	return p
end

local function weld(a, b)
	local w = Instance.new("Weld")
	w.Name = "W"
	w.Part0, w.Part1 = a, b
	w.C0 = a.CFrame:Inverse() * b.CFrame
	w.Parent = b
end
Rig.weld = weld

-- def = { name, unit, palette, joints = { {name, parent, pivot={x,y,z}} ... }, build = fn(S) }
function Rig.creature(def)
	local model = Instance.new("Model")
	model.Name = def.id
	local u = def.unit
	local root = Rig.part({ name = "Root", size = Vector3.new(1, 1, 1), cf = CFrame.new(), color = Color3.new(1, 1, 1), t = 1, anchored = true, shadow = false, parent = model })
	model.PrimaryPart = root

	local S, cores, pivots = {}, { Root = root }, {}
	for _, j in def.joints do S[j[1]] = Sculpt.new() end
	def.build(S)
	local function col(c) return Rig.color(def.palette[c] or c) end

	local total = 1
	for i, j in def.joints do
		local name, parent, pv = j[1], j[2], j[3]
		local pivot = CFrame.new(pv[1] * u, pv[2] * u, pv[3] * u)
		pivots[name] = pivot
		local core = Rig.part({ name = name, size = Vector3.new(0.2, 0.2, 0.2), cf = pivot, color = Color3.new(1, 1, 1), t = 1, shadow = false, parent = model })
		cores[name] = core
		local m = Instance.new("Motor6D")
		m.Name = name
		m.Part0, m.Part1 = cores[parent], core
		m.C0 = cores[parent].CFrame:Inverse() * pivot
		m.Parent = core
		total += 1
		local grow = (i % 5) * 0.012 -- limbs never share an exact plane, so nothing z-fights
		for _, b in S[name]:cover() do
			local size = Vector3.new((b.x1 - b.x0) * u + grow, (b.y1 - b.y0) * u + grow, (b.z1 - b.z0) * u + grow)
			local mid = CFrame.new((b.x0 + b.x1) / 2 * u, (b.y0 + b.y1) / 2 * u, (b.z0 + b.z1) / 2 * u)
			local glow = def.glow and def.glow[b.color]
			weld(core, Rig.part({ size = size, cf = mid, color = col(b.color), material = glow and "Neon" or nil, parent = core }))
			total += 1
		end
		for _, d in S[name].details do
			local r = d.rot or { 0, 0, 0 }
			local cf = CFrame.new(d.pos[1] * u, d.pos[2] * u, d.pos[3] * u) * CFrame.Angles(math.rad(r[1]), math.rad(r[2]), math.rad(r[3]))
			local lid = d.kind == "lid"
			weld(core, Rig.part({
				name = lid and "Lid" or (d.kind == "wedge" and "Wedge" or "Detail"),
				shape = d.kind == "wedge" and "Wedge" or nil,
				size = Vector3.new(d.size[1] * u, d.size[2] * u, d.size[3] * u),
				cf = cf, color = col(d.color), t = lid and 1 or (d.kind == "glass" and 0.35 or 0),
				material = (d.kind == "neon" or (def.glow and def.glow[d.color])) and "Neon" or nil,
				shadow = false, parent = core,
			}))
			total += 1
		end
	end
	model:SetAttribute("PartCount", total)
	return model, total
end

return Rig
