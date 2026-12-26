--!nocheck
-- Dump Lune Instances to JSON for the offline three.js previewer.
local M = {}
local function r(n) return math.round(n * 1000) / 1000 end
function M.parts(root, out)
	out = out or {}
	for _, p in root:GetDescendants() do
		if p.ClassName == "Part" or p.ClassName == "WedgePart" then
			if p.Transparency < 0.99 then
				local c = { p.CFrame:GetComponents() }
				for i = 1, 12 do c[i] = r(c[i]) end
				local stud
				for _, t in p:GetChildren() do if t.ClassName == "Texture" and t.Name == "Stud" then stud = t.StudsPerTileU end end
				table.insert(out, { s = { r(p.Size.X), r(p.Size.Y), r(p.Size.Z) }, c = c, k = { math.round(p.Color.R * 255), math.round(p.Color.G * 255), math.round(p.Color.B * 255) },
					t = r(p.Transparency), m = p.Material.Name, sh = p.ClassName == "WedgePart" and "Wedge" or p.Shape.Name, st = stud })
			end
		end
	end
	return out
end
return M
