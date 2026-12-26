--!nocheck
-- Writes one emulated frame (world, beams, trails, GUI, camera) as JSON for an offline renderer.
local fs, serde = require("@lune/fs"), require("@lune/serde")
local Emu = require("./emu")
local X = {}
local function r(n) return math.round(n * 1000) / 1000 end
local function rgb(c) return { math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255) } end
local function parts(root, out)
	Emu.descend(root, function(p)
		if p._def.is.BasePart then
			local t = 1 - (1 - p.Transparency) * (1 - (p._p.LocalTransparencyModifier or 0))
			if t < 0.98 then
				local cf = Emu.partCF(p)
				if math.abs(cf.Y) < 4000 then
					local c = { cf:GetComponents() }
					for i = 1, 12 do c[i] = r(c[i]) end
					local st
					for _, k in p._kids do if k._class == "Texture" and k._name == "Stud" and k.Transparency < 1 then st = k.StudsPerTileU end end
					local s = p.Size
					table.insert(out, { s = { r(s.X), r(s.Y), r(s.Z) }, c = c, k = rgb(p.Color), t = r(t), m = p.Material.Name, sh = if p._class == "WedgePart" then "Wedge" elseif p._class == "Part" then p.Shape.Name else "Block", st = st })
				end
			end
		end
	end)
	return out
end
local history = {}
function X.tick() -- remember trail edges
	Emu.descend(Emu.workspace, function(o)
		if o._class == "Trail" and o.Enabled and o.Attachment0 and o.Attachment1 then
			local h = history[o] or {}
			history[o] = h
			table.insert(h, 1, { Emu.now, o.Attachment0.WorldPosition, o.Attachment1.WorldPosition })
			while #h > 0 and Emu.now - h[#h][1] > o.Lifetime do table.remove(h) end
		end
	end)
end
local function at(seq, u)
	local k = seq.Keypoints
	for i = 2, #k do if u <= k[i].Time then local a, b = k[i - 1], k[i]; local f = (u - a.Time) / math.max(1e-6, b.Time - a.Time); return if typeof(a.Value) == "number" then a.Value + (b.Value - a.Value) * f else a.Value:Lerp(b.Value, f) end end
	return k[#k].Value
end
local function ribbons()
	local out = {}
	Emu.descend(Emu.workspace, function(o)
		if o._class == "Beam" and o.Enabled and o.Attachment0 and o.Attachment1 then
			local a, b = o.Attachment0.WorldCFrame, o.Attachment1.WorldCFrame
			local p0, p3 = a.Position, b.Position
			local p1, p2 = p0 + a.RightVector * o.CurveSize0, p3 - b.RightVector * o.CurveSize1
			local pts = {}
			local n = math.max(o.Segments, 4)
			for i = 0, n do
				local u = i / n
				local q = p0 * (1 - u) ^ 3 + p1 * (3 * u * (1 - u) ^ 2) + p2 * (3 * u * u * (1 - u)) + p3 * u ^ 3
				table.insert(pts, { r(q.X), r(q.Y), r(q.Z), r(o.Width0 + (o.Width1 - o.Width0) * u), r(1 - at(o.Transparency, u)) })
			end
			table.insert(out, { p = pts, k = rgb(at(o.Color, 0.5)) })
		elseif o._class == "Trail" and history[o] and #history[o] > 1 then
			local pts = {}
			for _, h in history[o] do
				local u = math.min(1, (Emu.now - h[1]) / o.Lifetime)
				local m = (h[2] + h[3]) / 2
				table.insert(pts, { r(m.X), r(m.Y), r(m.Z), r((h[2] - h[3]).Magnitude * at(o.WidthScale, u)), r(1 - at(o.Transparency, u)) })
			end
			table.insert(out, { p = pts, k = rgb(at(o.Color, 0.6)) })
		end
	end)
	return out
end
local function gradient(o)
	for _, g in o._kids do
		if g._class == "UIGradient" then
			local keys = {}
			for i = 0, 8 do local u = i / 8; local c = at(g.Color, u); table.insert(keys, { u, rgb(c), r(1 - at(g.Transparency, u)) }) end
			return { keys = keys, rot = g.Rotation }
		end
	end
	return nil
end
local function gui(o, px, py)
	if not o._def.is.GuiObject or not o.Visible then return nil end
	local b = Emu.rect(o)
	local n = { x = r(b.x - px), y = r(b.y - py), w = r(b.w), h = r(b.h), rot = o.Rotation, z = o.ZIndex, bg = rgb(o.BackgroundColor3), a = r(1 - o.BackgroundTransparency), g = gradient(o), clip = o.ClipsDescendants, kids = {} }
	for _, c in o._kids do
		if c._class == "UICorner" then n.rad = r(math.min(math.min(b.w, b.h) / 2, c.CornerRadius.Scale * math.min(b.w, b.h) + c.CornerRadius.Offset * b.s))
		elseif c._class == "UIStroke" and c.Transparency < 1 then n.st = { r(c.Thickness * b.s), rgb(c.Color), r(1 - c.Transparency) }
		elseif c._def.is.GuiObject then local k = gui(c, b.x, b.y); if k then table.insert(n.kids, k) end end
	end
	n.label = o._class == "TextLabel"
	if n.label and o.Text ~= "" then
		n.text, n.ts, n.tc, n.ta, n.al, n.wrap = o.Text, r(o.TextSize * b.s), rgb(o.TextColor3), r(1 - o.TextTransparency), o.TextXAlignment.Name, o.TextWrapped
		if o.TextScaled then n.fit = true end
	elseif o._class == "ViewportFrame" then
		local cam = o.CurrentCamera
		n.vp = { parts = parts(o, {}), cam = { cam.CFrame:GetComponents() }, fov = cam.FieldOfView, tint = rgb(o.ImageColor3) }
	end
	return n
end
function X.gui(s)
	local list = {}
	for _, g in s.player.PlayerGui._kids do
		if g._class == "ScreenGui" and g.Enabled then
			local kids = {}
			for _, c in g._kids do local k = gui(c, 0, 0); if k then table.insert(kids, k) end end
			table.insert(list, { z = g.DisplayOrder, kids = kids })
		end
	end
	table.sort(list, function(a, b) return a.z < b.z end)
	return list
end
function X.frame(s, path)
	local v = s.camera.ViewportSize
	local atm = Emu.game.Lighting:FindFirstChildOfClass("Atmosphere")
	fs.writeFile(path, serde.encode("json", { parts = parts(Emu.workspace, {}), ribbons = ribbons(), gui = X.gui(s), cam = { s.camera.CFrame:GetComponents() }, fov = s.camera.FieldOfView, w = v.X, h = v.Y, fog = rgb(atm.Color), dens = atm.Density }))
end
return X
