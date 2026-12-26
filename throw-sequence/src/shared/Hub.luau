-- The plaza players walk around on, as each client sees it: ground, walls, pads, and a plot
-- for every player with their best creatures standing in the pens.
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local Kit = require(script.Parent.Kit)
local Stage = require(script.Parent.Stage)
local Props = require(script.Parent.Props)
local Layout = require(script.Parent.HubLayout)
local Rules = require(script.Parent.Rules)
local Beasts = require(script.Parent.Beasts)
local hex = Color3.fromHex
local V = Vector3.new
local NEON = Enum.Material.Neon
local side, top = Kit.side, Kit.top

local Hub = {}
Hub.__index = Hub

-- Lettering that always faces the camera.
local signs = {}
local function sign(parent: any, at: Vector3, w: number, h: number, lines: any, reach: number?): any
	local anchor = Kit.block(parent, CFrame.new(at), V(0.2, 0.2, 0.2), Color3.new(), nil, 1)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Sign"
	gui.Size = UDim2.fromScale(w, h)
	gui.LightInfluence = 0
	gui.MaxDistance = reach or 260
	gui.Adornee = anchor
	local out, strokes = {}, {}
	local y = 0
	for i, q in lines do
		local t = Instance.new("TextLabel")
		t.Name = "Line" .. i
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, q.h)
		t.Position = UDim2.fromScale(0, y)
		t.Font = Enum.Font.FredokaOne
		t.TextScaled = true
		t.Text = q.text
		t.TextColor3 = q.color
		local s = Instance.new("UIStroke")
		s.Color = hex("17131C")
		s.Parent = t
		t.Parent = gui
		out[i] = t
		strokes[i] = { s = s, h = h * q.h }
		y += q.h
	end
	gui.Parent = anchor
	table.insert(signs, { at = at, gui = gui, strokes = strokes })
	return out
end

function Hub.new(parent: any): any
	local root = Kit.folder("Plaza", nil)
	local self = setmetatable({ parent = parent, root = root, plots = {}, clock = 0, rings = {} }, Hub)
	local O = CFrame.new(Layout.ORIGIN)
	local S = Stage.new(Kit.folder("Ground", root), O, 1)
	local X, Z = Layout.HALF_X, Layout.HALF_Z

	------------------------------------------------------------ ground
	local g1, g2 = top(hex("74DC23")), top(hex("8FE32B"))
	S:box(-X - 14, -2, -Z - 14, X + 14, 0, Z + 14, g1)
	local n = 0
	for i = 0, math.ceil(X * 2 / 8) - 1 do
		for k = 0, math.ceil(Z * 2 / 8) - 1 do
			if (i + k) % 2 == 0 then
				S:box(-X + i * 8, 0, -Z + k * 8, math.min(X, -X + i * 8 + 8), 0.05, math.min(Z, -Z + k * 8 + 8), g2)
				n += 1
			end
		end
	end
	-- studded path in the platform's yellow and orange
	local y1, o1 = top(hex("E0B816")), top(hex("E07E1C"))
	for k = 0, 17 do
		for i = 0, 2 do
			local c = if (i + k) % 2 == 0 then y1 else o1
			local x, z = -12 + i * 8, -66 + k * 8
			S:box(x, 0.05, z, x + 8, 0.14, z + 8, c)
			for q = 0, 3 do
				S:box(x + 1 + (q % 2) * 4, 0.14, z + 1 + math.floor(q / 2) * 4, x + 3 + (q % 2) * 4, 0.4, z + 3 + math.floor(q / 2) * 4, c:Lerp(Color3.new(1, 1, 1), 0.12))
			end
		end
	end
	for s = -1, 1, 2 do
		S:box(s * 12, 0, -66, s * 12.7, 0.3, 78, hex("F4F8EA"))
	end

	------------------------------------------------------------ walls: check of browns under a grass lip
	local b1, b2 = side(hex("653A24")), side(hex("7A4928"))
	local l1, l2 = side(hex("33C70A")), side(hex("49D90E"))
	local function wall(len: number, at: (number, number, number, number, Color3) -> ())
		for i = 0, math.ceil(len / 8) - 1 do
			local a, b = i * 8, math.min(len, i * 8 + 8)
			for k = 0, 2 do
				at(a, b, k * 8, k * 8 + 8, if (i + k) % 2 == 0 then b1 else b2)
			end
			-- the lip hangs down unevenly
			at(a, b, 22 - (i * 5 % 3) * 2, 28, if i % 2 == 0 then l1 else l2)
		end
	end
	for s = -1, 1, 2 do
		wall(Z * 2, function(a, b, y0, y3, c)
			local d = if y3 == 28 then 0.7 else 0
			S:box(s * (X - d), y0, -Z + a, s * (X + 12), y3, -Z + b, c)
		end)
		wall(X * 2, function(a, b, y0, y3, c)
			local d = if y3 == 28 then 0.7 else 0
			S:box(-X + a, y0, s * (Z - d), -X + b, y3, s * (Z + 12), c)
		end)
	end
	local far = Kit.folder("Trees", root)
	local function at(x: number, y: number, z: number): Vector3
		return Layout.ORIGIN + V(x, y, z)
	end
	for i, q in { { -70, -94 }, { -34, -96 }, { 30, -95 }, { 66, -94 }, { -97, -50 }, { -98, 0 }, { -96, 46 }, { 97, -40 }, { 98, 12 }, { 96, 60 }, { -50, 95 }, { 0, 96 }, { 52, 95 } } do
		if i % 2 == 0 then
			Props.bushTree(far, at(q[1], 28, q[2]), 1, hex(if i % 4 == 0 then "7CDC1E" else "9ED82A"))
		else
			Props.oak(far, at(q[1], 28, q[2]), 1.05, hex(if i % 3 == 0 then "3DBE1E" else "8FDB1E"), hex("A34D33"))
		end
	end
	for _, q in { { -31, -74 }, { 31, -74 }, { -82, 80 }, { 82, 80 }, { -82, -78 }, { 82, -78 } } do
		Props.oak(far, at(q[1], 0, q[2]), 0.8, hex("35B41E"))
	end
	Props.rock(far, at(-26, 0, -40), 0.7, hex("8AA6CF"))
	Props.stump(far, at(27, 0, -34), 0.7)

	------------------------------------------------------------ the gate to the throwing platform
	local T = S:sub(Kit.folder("Gate", root))
	local cream, violet, gold = side(hex("F2EAD2")), side(hex("4A34C8")), side(hex("F4C430"))
	for s = -1, 1, 2 do
		T:box(s * 13, 0, -80, s * 21, 26, -72, cream)
		for k = 0, 3 do
			T:box(s * 12.8, 4 + k * 6, -80.2, s * 21.2, 5 + k * 6, -71.8, side(hex("D6C89C")))
		end
		T:box(s * 12.4, 26, -80.6, s * 21.6, 28.4, -71.4, gold)
		T:cone(V(s * 17, 28.4, -76), 6.4, 13, 8, function(i) return if i % 2 == 0 then violet else side(hex("5C46DC")) end)
		T:box(s * 14.6, 8, -71.9, s * 19.4, 19, -71.6, violet)
		T:tri(V(s * 14.6, 8, -71.75), V(s * 19.4, 8, -71.75), V(s * 17, 5, -71.75), 0.3, violet)
		T:disc(CFrame.new(s * 17, 14, -71.5) * CFrame.Angles(0, math.pi / 2, 0), 0.3, 3, gold)
	end
	T:box(-13, 19, -79, 13, 25, -73, cream)
	T:box(-13.4, 25, -79.4, 13.4, 26.6, -72.6, gold)
	-- bright way out
	T:box(-13, 0, -78, 13, 19, -77, hex("FFF6C8"), NEON)
	for i = 0, 4 do
		T:box(-13 + i * 0.01, 0.1, -77 + i * 1.4, 13, 0.2 + i * 0.01, -75.6 + i * 1.4, hex("FFE27A"), NEON, 0.3 + i * 0.14)
	end
	-- it turns to the camera, so it hangs far enough in front to stay clear of the stone
	sign(T.parent, at(0, 21.4, -63), 22, 6.4, { { text = "THROW!", h = 1, color = hex("FFE27A") } })

	------------------------------------------------------------ pads
	local P = S:sub(Kit.folder("Pads", root))
	for _, pad in Layout.PADS do
		local c = hex(pad.color)
		P:disc(CFrame.new(pad.at + V(0, 0.28, 0)) * CFrame.Angles(0, 0, math.pi / 2), 0.36, pad.r * 2 + 1.6, hex("17131C"))
		P:disc(CFrame.new(pad.at + V(0, 0.36, 0)) * CFrame.Angles(0, 0, math.pi / 2), 0.36, pad.r * 2 + 0.6, side(Color3.new(1, 1, 1)))
		P:disc(CFrame.new(pad.at + V(0, 0.44, 0)) * CFrame.Angles(0, 0, math.pi / 2), 0.36, pad.r * 2 - 1, c, NEON)
		local ring = P:disc(CFrame.new(pad.at + V(0, 1, 0)) * CFrame.Angles(0, 0, math.pi / 2), 0.1, pad.r * 2, c, NEON)
		ring.Transparency = 0.7
		table.insert(self.rings, { part = ring, at = pad.at, r = pad.r })
		if pad.id ~= "throw" then
			sign(P.parent, at(pad.at.X, 7.5, pad.at.Z), 13, 3, { { text = pad.label, h = 1, color = Color3.new(1, 1, 1) } })
		end
	end

	------------------------------------------------------------ plots
	for i, plot in Layout.PLOTS do
		local f = Kit.folder("Plot" .. i, root)
		local Q = S:sub(f, CFrame.new(plot.at))
		local w, d = Layout.PLOT_X / 2, Layout.PLOT_Z / 2
		local c1, c2 = hex(({ "58B8F0", "FF7A5C", "B45CF0", "FFC23A", "FF6CB4", "3CD8A8" })[i]), hex("F4F6FA")
		Q:box(-w - 0.8, 0, -d - 0.8, w + 0.8, 0.5, d + 0.8, side(c1:Lerp(Color3.new(), 0.45)))
		Q:box(-w, 0.5, -d, w, 0.7, d, top(c1))
		for k = 1, 8 do
			local cf = Layout.pen(plot, k)
			local p = cf.Position - Layout.ORIGIN - plot.at
			Q:box(p.X - 3.7, 0.7, p.Z - 3.7, p.X + 3.7, 1.1, p.Z + 3.7, hex("17131C"))
			Q:box(p.X - 3.4, 0.7, p.Z - 3.4, p.X + 3.4, 1.3, p.Z + 3.4, top(c2))
		end
		-- fence along the back and sides
		for _, e in { { -w, -d, w, -d }, { -w, d, w, d }, { -plot.side * w, -d, -plot.side * w, d } } do
			local a, b = V(e[1], 0.7, e[2]), V(e[3], 0.7, e[4])
			local len = (b - a).Magnitude
			for k = 0, math.floor(len / 5.6) do
				Q:at(a:Lerp(b, math.min(1, k * 5.6 / len)), 0.9, 3.2, 0.9, side(c2))
			end
			for _, y in { 1.2, 2.3 } do
				Q:block(CFrame.lookAt((a + b) / 2 + V(0, y, 0), b + V(0, y, 0)), V(0.45, 0.55, len), side(c1))
			end
		end
		local name = sign(f, Layout.ORIGIN + plot.at + V(-plot.side * (w + 1), 13.5, 0), 19, 5.6, {
			{ text = "EMPTY PLOT", h = 0.58, color = Color3.new(1, 1, 1) },
			{ text = "", h = 0.42, color = hex("A8F06A") },
		})
		self.plots[i] = { folder = f, plot = plot, name = name, beasts = {} }
	end
	return self
end

-- Creatures change now and then; only then is a plot rebuilt.
function Hub:refresh()
	local owner = {}
	for _, p in Players:GetPlayers() do
		local i = p:GetAttribute("Plot")
		if i then
			owner[i] = p
		end
	end
	for i, q in self.plots do
		local p = owner[i]
		local pens = if p then p:GetAttribute("Pens") or "" else ""
		local rate = if p then p:GetAttribute("Income") or 0 else 0
		q.name[1].Text = if p then p.DisplayName else "EMPTY PLOT"
		q.name[2].Text = if p and rate > 0 then "+" .. Rules.money(rate) .. "/s" else ""
		q.mine = p ~= nil and p == Players.LocalPlayer
		if pens ~= q.pens then
			q.pens = pens
			for _, b in q.beasts do
				b.beast:destroy()
				b.tag:Destroy()
			end
			table.clear(q.beasts)
			for k, key in string.split(pens, ",") do
				local c, v = Rules.parse(key)
				if c and v and k <= 8 then
					local beast = Beasts.new(c.id, v.id, q.folder)
					local home = Layout.pen(q.plot, k) + V(0, 1.3, 0)
					beast:place(home, 0.98)
					local tone = Rules.RARITY[c.rarity]
					local tag = Kit.folder("Tag", q.folder)
					sign(tag, home.Position + V(0, beast.height + 1.3, 0), 8.4, 2.1, {
						{ text = (if v.name ~= "" then v.name .. " " else "") .. c.name, h = 0.5, color = hex(tone[1]) },
						{ text = Rules.money(c.income * v.mult) .. "/s", h = 0.5, color = hex("A8F06A") },
					}, 75)
					q.beasts[k] = { beast = beast, home = home, tag = tag }
				end
			end
		end
	end
end
function Hub:show(v: boolean)
	self.visible = v
	self.root.Parent = if v then self.parent else nil
end

-- The pad somebody is standing on, if any.
function Hub.padAt(p: Vector3): any
	local q = p - Layout.ORIGIN
	if q.Z < -66 and math.abs(q.X) < 13 then
		return Layout.PADS[1] -- anywhere in the gateway
	end
	for _, pad in Layout.PADS do
		if (V(q.X, 0, q.Z) - pad.at).Magnitude < pad.r and math.abs(q.Y) < 12 then
			return pad
		end
	end
	return nil
end

-- Outlines are measured in screen pixels, so they have to thin out with distance like the
-- lettering does.
local function outlines()
	local camera = Workspace.CurrentCamera
	local eye, focal = camera.CFrame.Position, camera.ViewportSize.Y / 2 / math.tan(math.rad(camera.FieldOfView) / 2)
	for i = #signs, 1, -1 do
		local q = signs[i]
		if not q.gui.Parent then
			table.remove(signs, i)
			continue
		end
		local d = (q.at - eye).Magnitude
		if d < q.gui.MaxDistance then
			for _, k in q.strokes do
				local t = math.clamp(0.075 * math.min(100, k.h * focal / d), 0.6, 7)
				if math.abs(k.s.Thickness - t) > 0.12 then
					k.s.Thickness = t
				end
			end
		end
	end
end

function Hub:step(dt: number)
	self.clock += dt
	outlines()
	local parts, cfs = {}, {}
	for i, r in self.rings do
		local u = (self.clock * 0.5 + i * 0.25) % 1
		r.part.Transparency = 0.55 + 0.45 * u
		table.insert(parts, r.part)
		table.insert(cfs, CFrame.new(Layout.ORIGIN + r.at + V(0, 0.7 + u * 3, 0)) * CFrame.Angles(0, 0, math.pi / 2))
	end
	Workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	for _, q in self.plots do
		if q.mine then
			for k, b in q.beasts do
				local t = self.clock * 2.1 + k * 1.7
				b.beast:place(b.home * CFrame.new(0, 0.35 * math.max(0, math.sin(t)), 0) * CFrame.Angles(0, 0.16 * math.sin(t * 0.37), 0), 0.98)
			end
		end
	end
end

return Hub
