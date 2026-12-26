--!nocheck
-- Nine hand-built snipers. Barrel points -Z, grip sits at the origin, units are studs.
-- Every weapon is a Motor6D rig: Root > Frame plus moving groups (Bolt, Mag, Barrel, Gadget).
-- Attachments: Muzzle, Eject, Eye, GripR, GripL, BoltGrip.
local roblox = require("@lune/roblox")
local Rig = require("./rig")
local Instance, CFrame, Vector3, Color3 = roblox.Instance, roblox.CFrame, roblox.Vector3, roblox.Color3

local function new(id)
	local W = { groups = {}, model = Instance.new("Model"), n = 0 }
	W.model.Name = id
	local root = Rig.part({ name = "Root", size = Vector3.new(0.4, 0.4, 0.4), cf = CFrame.new(), color = Color3.new(1, 1, 1), t = 1, anchored = true, shadow = false, parent = W.model })
	W.model.PrimaryPart = root
	W.groups.Root = root
	function W:group(name, parent, x, y, z)
		local core = Rig.part({ name = name, size = Vector3.new(0.2, 0.2, 0.2), cf = CFrame.new(x, y, z), color = Color3.new(1, 1, 1), t = 1, shadow = false, parent = self.model })
		local m = Instance.new("Motor6D")
		m.Name, m.Part0, m.Part1 = name, self.groups[parent], core
		m.C0 = self.groups[parent].CFrame:Inverse() * core.CFrame
		m.Parent = core
		self.groups[name] = core
	end
	-- block: centre, size, colour, {r = rotation, m = material, s = shape, t = transparency}
	function W:p(g, x, y, z, sx, sy, sz, color, o)
		o = o or {}
		local r = o.r or { 0, 0, 0 }
		local cf = CFrame.new(x, y, z) * CFrame.Angles(math.rad(r[1]), math.rad(r[2]), math.rad(r[3]))
		if o.s == "Cylinder" and not o.raw then cf = cf * CFrame.Angles(0, math.rad(90), 0); sx, sy, sz = sz, sy, sx end
		local part = Rig.part({ name = o.n or "Piece", size = Vector3.new(sx, sy, sz), cf = cf, color = Rig.color(color), material = o.m, shape = o.s, t = o.t, refl = o.refl, shadow = sx * sy * sz > 0.1, parent = self.groups[g] })
		Rig.weld(self.groups[g], part)
		self.n += 1
		return part
	end
	function W:cyl(g, x, y, z, d, len, color, o) o = o or {}; o.s = "Cylinder"; return self:p(g, x, y, z, d, d, len, color, o) end
	function W:sym(g, x, y, z, sx, sy, sz, color, o)
		self:p(g, x, y, z, sx, sy, sz, color, o)
		local r = o and o.r
		local o2 = o and table.clone(o) or {}
		if r then o2.r = { r[1], -r[2], -r[3] } end
		self:p(g, -x, y, z, sx, sy, sz, color, o2)
	end
	function W:att(name, x, y, z, g)
		local a = Instance.new("Attachment")
		a.Name = name
		local core = self.groups[g or "Frame"]
		a.CFrame = core.CFrame:Inverse() * CFrame.new(x, y, z)
		a.Parent = core
	end
	W:group("Frame", "Root", 0, 0, 0)
	return W
end

-- Shared scope construction with per-weapon proportions: tube, stepped bells, rings, turrets, lens.
local function scope(W, y, z, len, d, body, trim, lens, o)
	o = o or {}
	W:cyl("Frame", 0, y, z, d, len, body)
	W:cyl("Frame", 0, y, z - len / 2 - 0.12, d * 1.45, 0.42, body); W:cyl("Frame", 0, y, z - len / 2 - 0.36, d * 1.6, 0.12, trim)
	W:cyl("Frame", 0, y, z + len / 2 + 0.1, d * 1.3, 0.34, body); W:cyl("Frame", 0, y, z + len / 2 + 0.3, d * 1.4, 0.1, trim)
	W:cyl("Frame", 0, y, z - len / 2 - 0.4, d * 1.3, 0.1, lens, { m = o.glow and "Neon" or "Glass", refl = 0.2 }); W:cyl("Frame", 0, y, z + len / 2 + 0.34, d * 1.1, 0.06, "10151F")
	W:p("Frame", 0, y + d * 0.62, z, d * 0.5, d * 0.36, d * 0.5, trim); W:p("Frame", d * 0.62, y, z, d * 0.36, d * 0.5, d * 0.5, trim)
	for _, dz in { -len * 0.3, len * 0.3 } do W:p("Frame", 0, y - d * 0.55, z + dz, d * 0.7, d * 0.7, 0.22, trim) end
	W:att("Eye", 0, y, z + len / 2 + 1.1)
end

local function points(W, muzzleY, muzzleZ, o)
	W:att("Muzzle", 0, muzzleY, muzzleZ, o.muzzleGroup)
	W:att("GripR", 0, -0.45, 0.12)
	W:att("GripL", 0, o.ly or 0, o.lz or -1.9)
	W:att("Eject", 0.3, o.ey or 0.45, o.ez or -0.4)
	W:att("BoltGrip", 0.55, o.by or 0.5, o.bz or 0.25, "Bolt")
end

local B = {}

-- 1. ROOKIE RIFLE: honest wood and brass. Friendly, stubby, a bit oversized.
function B.RookieRifle()
	local W = new("RookieRifle")
	W:group("Bolt", "Frame", 0.2, 0.42, 0.1); W:group("Mag", "Frame", 0, -0.1, -0.8); W:group("Barrel", "Frame", 0, 0.42, -2)
	local wood, dark, grain, metal, steel, brass = "B8743C", "8A5228", "CF8D50", "4A5162", "6E778C", "F2B63D"
	W:p("Frame", 0, 0.05, -1.5, 0.52, 0.46, 2.6, wood); W:p("Frame", 0, -0.2, -1.6, 0.4, 0.14, 2.1, dark); W:sym("Frame", 0.265, 0.1, -1.6, 0.03, 0.12, 1.8, grain)
	W:p("Frame", 0, -0.42, 0.18, 0.4, 0.95, 0.46, wood, { r = { 18, 0, 0 } }); W:p("Frame", 0, -0.86, 0.33, 0.44, 0.14, 0.52, dark, { r = { 18, 0, 0 } })
	W:p("Frame", 0, 0.02, 1, 0.46, 0.5, 1.3, wood, { r = { 6, 0, 0 } }); W:p("Frame", 0, -0.12, 1.85, 0.5, 0.86, 0.7, wood); W:p("Frame", 0, -0.12, 2.25, 0.54, 0.92, 0.14, "D8433B"); W:p("Frame", 0, 0.36, 1.55, 0.42, 0.2, 0.9, grain)
	W:p("Frame", 0, 0.42, -0.4, 0.5, 0.44, 1.7, metal); W:p("Frame", 0, 0.66, -0.4, 0.34, 0.08, 1.6, steel); W:p("Frame", 0.26, 0.45, -0.4, 0.04, 0.2, 0.6, "1E222C")
	W:p("Frame", 0, -0.36, -0.32, 0.12, 0.08, 0.7, metal); W:p("Frame", 0, -0.2, -0.64, 0.12, 0.36, 0.08, metal); W:p("Frame", 0, -0.18, -0.26, 0.08, 0.26, 0.08, brass, { r = { -14, 0, 0 } })
	W:cyl("Barrel", 0, 0.42, -3, 0.28, 2.6, steel); W:cyl("Barrel", 0, 0.42, -4.35, 0.44, 0.5, metal); W:cyl("Barrel", 0, 0.42, -4.62, 0.36, 0.08, brass); W:cyl("Barrel", 0, 0.42, -1.75, 0.4, 0.3, brass); W:cyl("Barrel", 0, 0.42, -2.75, 0.36, 0.14, brass); W:p("Barrel", 0, 0.64, -4.3, 0.07, 0.18, 0.12, brass)
	W:cyl("Bolt", 0, 0.45, 0.3, 0.26, 0.7, steel); W:p("Bolt", 0.35, 0.45, 0.3, 0.5, 0.12, 0.12, steel); W:p("Bolt", 0.62, 0.45, 0.3, 0.22, 0.22, 0.22, "D8433B")
	W:p("Mag", 0, -0.38, -0.92, 0.34, 0.5, 0.5, brass); W:p("Mag", 0, -0.66, -0.92, 0.38, 0.1, 0.54, "C98E22"); W:sym("Mag", 0.175, -0.38, -0.92, 0.03, 0.3, 0.12, "7FF2FF", { m = "Neon" })
	scope(W, 1.02, -0.45, 1.4, 0.36, metal, brass, "9BE8FF")
	points(W, 0.42, -4.7, { ly = -0.15 })
	return W
end

-- 2. FOREST HUNTER: a living branch. Leaves flare open when it charges.
function B.ForestHunter()
	local W = new("ForestHunter")
	W:group("Bolt", "Frame", 0.2, 0.42, 0.1); W:group("Mag", "Frame", 0, -0.1, -0.8); W:group("Barrel", "Frame", 0, 0.42, -2); W:group("Gadget", "Barrel", 0, 0.42, -3.7)
	local bark, deep, moss, leaf, lime, cream, gold = "7A4E2D", "54331C", "3F9C3A", "5FCB45", "A6EE5A", "F0E3C0", "FFCB47"
	W:p("Frame", 0, 0.04, -1.5, 0.56, 0.5, 2.7, bark); W:p("Frame", 0.12, 0.2, -1.9, 0.5, 0.3, 1.2, deep); W:p("Frame", -0.1, -0.22, -1.2, 0.46, 0.2, 1.6, deep); W:sym("Frame", 0.29, 0.18, -1.2, 0.08, 0.2, 0.9, moss); W:p("Frame", 0, 0.3, -2.4, 0.6, 0.12, 0.5, moss)
	W:p("Frame", 0, -0.45, 0.2, 0.4, 1, 0.44, bark, { r = { 20, 0, 0 } }); W:p("Frame", 0, -0.35, 0.02, 0.44, 0.16, 0.5, leaf, { r = { 20, 0, 0 } }); W:p("Frame", 0, -0.65, 0.1, 0.44, 0.12, 0.5, leaf, { r = { 20, 0, 0 } })
	W:p("Frame", 0, 0.12, 1, 0.42, 0.36, 1.4, bark, { r = { 5, 0, 0 } }); W:p("Frame", 0, -0.42, 1.25, 0.34, 0.3, 1.2, deep, { r = { -14, 0, 0 } }); W:p("Frame", 0, -0.12, 1.95, 0.5, 1.05, 0.44, bark); W:p("Frame", 0, 0.44, 1.95, 0.56, 0.16, 0.5, moss); W:p("Frame", 0, -0.12, 2.2, 0.5, 0.9, 0.1, cream)
	W:p("Frame", 0, 0.42, -0.4, 0.5, 0.46, 1.6, deep); W:p("Frame", 0, 0.68, -0.4, 0.36, 0.1, 1.5, moss); W:p("Frame", 0.27, 0.45, -0.4, 0.04, 0.2, 0.6, gold)
	W:p("Frame", 0, -0.36, -0.32, 0.12, 0.08, 0.7, gold); W:p("Frame", 0, -0.2, -0.64, 0.12, 0.36, 0.08, gold); W:p("Frame", 0, -0.18, -0.26, 0.08, 0.26, 0.08, cream)
	W:cyl("Barrel", 0, 0.42, -2.9, 0.34, 2.4, bark); for i = 0, 3 do W:p("Barrel", 0, 0.42, -2.1 - i * 0.5, 0.42, 0.42, 0.12, i % 2 == 0 and leaf or lime, { r = { 0, 0, 22 * i } }) end
	W:cyl("Barrel", 0, 0.42, -4.3, 0.24, 0.7, gold)
	for i = 0, 3 do local a = math.rad(45 + i * 90); W:p("Gadget", math.cos(a) * 0.36, 0.42 + math.sin(a) * 0.36, -4.1, 0.1, 0.36, 0.95, i % 2 == 0 and leaf or lime, { r = { 0, 0, 45 + i * 90 - 90 } }); W:p("Gadget", math.cos(a) * 0.48, 0.42 + math.sin(a) * 0.48, -4.7, 0.08, 0.2, 0.4, moss, { r = { 0, 0, 45 + i * 90 - 90 } }) end
	W:cyl("Bolt", 0, 0.45, 0.3, 0.26, 0.7, cream); W:p("Bolt", 0.38, 0.48, 0.3, 0.5, 0.14, 0.14, bark, { r = { 0, 0, 14 } }); W:p("Bolt", 0.66, 0.56, 0.3, 0.24, 0.26, 0.24, "FF7BA8")
	W:p("Mag", 0, -0.42, -0.95, 0.36, 0.52, 0.46, deep); W:p("Mag", 0, -0.42, -0.95, 0.4, 0.3, 0.24, lime, { m = "Neon" }); W:p("Mag", 0, -0.72, -0.95, 0.3, 0.12, 0.38, moss)
	scope(W, 1.06, -0.4, 1.5, 0.36, deep, leaf, "C6FF8F"); W:p("Frame", 0.2, 1.42, 0.05, 0.36, 0.08, 0.3, leaf, { r = { 0, 20, 20 } }); W:p("Frame", -0.16, 1.44, 0.12, 0.3, 0.08, 0.26, lime, { r = { 0, -20, -20 } })
	points(W, 0.42, -4.9, { ly = -0.22 })
	return W
end

-- 3. SHARKBITE: the whole front end is a jaw that snaps when it fires.
function B.Sharkbite()
	local W = new("Sharkbite")
	W:group("Bolt", "Frame", 0.2, 0.42, 0.1); W:group("Mag", "Frame", 0, -0.1, -0.8); W:group("Barrel", "Frame", 0, 0.42, -2); W:group("Gadget", "Barrel", 0, 0.24, -2.9)
	local blue, navy, sky, belly, gum, white, teal = "2F6FC4", "1B3F7D", "66B4F2", "EAF6FF", "D94862", "FFFFFF", "3CF0E0"
	W:p("Frame", 0, 0.1, -1.1, 0.62, 0.6, 2, blue); W:p("Frame", 0, -0.24, -1.1, 0.54, 0.14, 1.9, belly); for i = 0, 2 do W:sym("Frame", 0.32, 0.12, -1.5 + i * 0.26, 0.04, 0.36, 0.1, navy, { r = { 14, 0, 0 } }) end
	W:p("Frame", 0, -0.45, 0.2, 0.4, 1, 0.46, navy, { r = { 20, 0, 0 } }); for i = 0, 2 do W:p("Frame", 0, -0.25 - i * 0.24, 0.12 + i * 0.08, 0.44, 0.08, 0.5, teal, { r = { 20, 0, 0 } }) end
	W:p("Frame", 0, 0.12, 0.95, 0.44, 0.44, 1.3, blue); W:p("Frame", 0, 0.2, 1.75, 0.34, 0.5, 0.5, blue); W:p("Frame", 0, 0.62, 2, 0.26, 0.6, 0.5, navy, { r = { -24, 0, 0 } }); W:p("Frame", 0, -0.36, 2, 0.26, 0.8, 0.46, navy, { r = { 24, 0, 0 } }); W:p("Frame", 0, 0.12, 2.12, 0.42, 0.6, 0.2, sky)
	W:p("Frame", 0, 0.44, -0.4, 0.54, 0.44, 1.5, navy); W:p("Frame", 0.28, 0.46, -0.4, 0.04, 0.2, 0.6, teal, { m = "Neon" })
	W:p("Frame", 0, -0.36, -0.32, 0.12, 0.08, 0.7, navy); W:p("Frame", 0, -0.2, -0.64, 0.12, 0.36, 0.08, navy); W:p("Frame", 0, -0.18, -0.26, 0.08, 0.26, 0.08, gum)
	W:sym("Frame", 0.52, -0.05, -1.1, 0.5, 0.1, 0.5, navy, { r = { 0, -30, -14 } })
	-- upper skull: snout, brow, eyes, tooth row
	W:p("Barrel", 0, 0.62, -3, 0.72, 0.46, 2, blue); W:p("Barrel", 0, 0.66, -4.2, 0.6, 0.34, 0.6, blue); W:p("Barrel", 0, 0.7, -4.6, 0.44, 0.22, 0.3, navy); W:p("Barrel", 0, 0.88, -3, 0.4, 0.1, 1.9, navy); W:p("Barrel", 0, 1.08, -2.6, 0.14, 0.4, 0.6, navy, { r = { -24, 0, 0 } }); W:p("Barrel", 0, 0.4, -3.3, 0.62, 0.06, 2, gum)
	W:sym("Barrel", 0.37, 0.7, -3.4, 0.06, 0.24, 0.26, "0F1626"); W:sym("Barrel", 0.41, 0.76, -3.46, 0.03, 0.09, 0.09, white); W:sym("Barrel", 0.38, 0.86, -3.4, 0.1, 0.08, 0.44, navy, { r = { 14, 0, 0 } })
	for i = 0, 5 do W:sym("Barrel", 0.28 - math.max(0, i - 3) * 0.05, 0.3, -2.9 - i * 0.3, 0.07, 0.2, 0.16, white) end
	W:cyl("Barrel", 0, 0.3, -3, 0.26, 2.4, "8996AD"); W:cyl("Barrel", 0, 0.3, -4.25, 0.36, 0.3, teal, { m = "Neon" })
	-- hinged lower jaw
	W:p("Gadget", 0, 0.02, -3.4, 0.62, 0.22, 1.5, belly); W:p("Gadget", 0, 0.04, -4.25, 0.46, 0.2, 0.4, belly); W:p("Gadget", 0, 0.14, -3.5, 0.5, 0.05, 1.4, gum); for i = 0, 4 do W:sym("Gadget", 0.25 - math.max(0, i - 3) * 0.06, 0.2, -3.05 - i * 0.3, 0.07, 0.16, 0.14, white) end
	W:cyl("Bolt", 0, 0.47, 0.3, 0.26, 0.7, "8996AD"); W:p("Bolt", 0.36, 0.47, 0.3, 0.48, 0.12, 0.12, "8996AD"); W:p("Bolt", 0.64, 0.5, 0.3, 0.16, 0.34, 0.3, white, { r = { 0, 0, -16 } })
	W:p("Mag", 0, -0.42, -0.9, 0.36, 0.5, 0.5, navy); W:cyl("Mag", 0, -0.42, -0.9, 0.3, 0.56, teal, { m = "Neon" }); W:p("Mag", 0, -0.7, -0.9, 0.4, 0.1, 0.54, sky)
	scope(W, 1.12, -0.5, 1.4, 0.38, navy, sky, "7FFFF0")
	points(W, 0.3, -4.7, { ly = -0.25 })
	return W
end

-- 4. FROSTBREAKER: crystal lance, long and thin with splayed ice prongs.
function B.Frostbreaker()
	local W = new("Frostbreaker")
	W:group("Bolt", "Frame", 0.2, 0.42, 0.1); W:group("Mag", "Frame", 0, 0.4, -1); W:group("Barrel", "Frame", 0, 0.42, -2); W:group("Gadget", "Barrel", 0, 0.42, -4.2)
	local steel, white, ice, pale, deep, blue = "56698C", "EDF7FF", "7FDFFF", "C8F4FF", "2B3B5E", "3FA0E8"
	W:p("Frame", 0, 0.08, -1.7, 0.42, 0.38, 3, steel); W:p("Frame", 0, 0.3, -1.7, 0.34, 0.1, 3, white); W:sym("Frame", 0.225, 0.08, -1.9, 0.04, 0.1, 2.4, ice, { m = "Neon" }); W:p("Frame", 0, -0.16, -2.2, 0.34, 0.14, 1.6, deep)
	W:p("Frame", 0, -0.45, 0.2, 0.36, 1, 0.42, deep, { r = { 20, 0, 0 } }); W:p("Frame", 0, -0.9, 0.37, 0.4, 0.14, 0.48, white, { r = { 20, 0, 0 } })
	W:p("Frame", 0, 0.24, 1.1, 0.34, 0.24, 1.7, steel); W:p("Frame", 0, -0.34, 1.5, 0.3, 0.2, 1, steel, { r = { -20, 0, 0 } }); W:p("Frame", 0, -0.04, 2.1, 0.44, 0.98, 0.3, white); W:p("Frame", 0, 0.42, 1.4, 0.4, 0.16, 0.8, white); W:p("Frame", 0, -0.04, 2.3, 0.4, 0.8, 0.12, blue)
	W:p("Frame", 0, 0.44, -0.3, 0.48, 0.46, 1.3, steel); W:p("Frame", 0.25, 0.46, -0.3, 0.04, 0.2, 0.5, deep)
	W:p("Frame", 0, -0.36, -0.32, 0.12, 0.08, 0.7, white); W:p("Frame", 0, -0.2, -0.64, 0.12, 0.36, 0.08, white); W:p("Frame", 0, -0.18, -0.26, 0.08, 0.26, 0.08, ice)
	W:cyl("Barrel", 0, 0.42, -3.6, 0.22, 3.4, steel); for i = 0, 4 do W:cyl("Barrel", 0, 0.42, -2.5 - i * 0.5, 0.38 - i * 0.03, 0.14, i % 2 == 0 and white or blue) end
	W:p("Barrel", 0, 0.42, -5.35, 0.32, 0.32, 0.3, white, { r = { 0, 0, 45 } })
	-- three ice prongs that spread when it charges
	for i = 0, 2 do local a = math.rad(90 + i * 120); local cx, cy = math.cos(a), math.sin(a); W:p("Gadget", cx * 0.34, 0.42 + cy * 0.34, -4.9, 0.16, 0.24, 1.5, ice, { r = { 0, 0, i * 120 }, m = "Glass", t = 0.15 }); W:p("Gadget", cx * 0.46, 0.42 + cy * 0.46, -5.8, 0.1, 0.16, 0.6, pale, { r = { 0, 0, i * 120 } }); W:p("Gadget", cx * 0.5, 0.42 + cy * 0.5, -4.5, 0.12, 0.2, 0.5, pale, { r = { 0, 0, i * 120 } }) end
	W:cyl("Bolt", 0, 0.47, 0.35, 0.24, 0.6, white); W:p("Bolt", 0.35, 0.47, 0.35, 0.46, 0.1, 0.12, white); W:p("Bolt", 0.62, 0.47, 0.35, 0.2, 0.26, 0.2, ice, { r = { 0, 0, 45 } })
	W:p("Mag", 0, -0.36, -1, 0.3, 0.66, 0.42, ice, { m = "Glass", t = 0.2 }); W:p("Mag", 0, -0.34, -1, 0.16, 0.5, 0.22, pale, { m = "Neon" }); W:p("Mag", 0, -0.72, -1, 0.36, 0.12, 0.48, white)
	scope(W, 1.04, -0.3, 1.8, 0.3, white, blue, "A8F0FF"); W:p("Frame", 0.06, 1.34, -0.8, 0.1, 0.4, 0.14, ice, { r = { -12, 0, -14 } }); W:p("Frame", -0.08, 1.28, -0.62, 0.1, 0.26, 0.12, pale, { r = { 14, 0, 16 } })
	points(W, 0.42, -5.7, { ly = -0.2, lz = -2.2, bz = 0.35 })
	return W
end

-- 5. MAGMA CANNON: shoulder furnace. Huge bore, vented barrel, grate of glowing coals.
function B.MagmaCannon()
	local W = new("MagmaCannon")
	W:group("Bolt", "Frame", 0.3, 0.5, 0.1); W:group("Mag", "Frame", 0, -0.1, -0.9); W:group("Barrel", "Frame", 0, 0.42, -1.6); W:group("Gadget", "Frame", 0, 0.9, 0.9)
	local rock, dark, iron, lava, hot, rust = "4A3B42", "2A2127", "6C5A60", "FF6A1A", "FFC23A", "A8432A"
	W:p("Frame", 0, 0.12, -0.9, 0.82, 0.8, 1.9, rock); W:p("Frame", 0, 0.56, -0.7, 0.68, 0.18, 1.6, dark); W:sym("Frame", 0.42, 0.16, -0.9, 0.06, 0.42, 1.1, lava, { m = "Neon" }); for i = 0, 3 do W:sym("Frame", 0.44, 0.16, -1.35 + i * 0.3, 0.08, 0.56, 0.1, dark) end
	W:p("Frame", 0, -0.32, -1.3, 0.6, 0.18, 1.1, iron)
	W:p("Frame", 0, -0.45, 0.2, 0.46, 0.95, 0.5, dark, { r = { 18, 0, 0 } }); W:p("Frame", 0, -0.45, 0.42, 0.3, 0.8, 0.1, rust, { r = { 18, 0, 0 } })
	W:p("Frame", 0, 0.14, 0.9, 0.62, 0.62, 1.6, rock); W:p("Frame", 0, -0.08, 1.85, 0.7, 1.05, 0.5, dark); W:p("Frame", 0, -0.08, 2.15, 0.76, 1.1, 0.16, rust); W:p("Frame", 0, -0.34, 1.1, 0.4, 0.3, 0.9, iron, { r = { -12, 0, 0 } })
	W:p("Frame", 0, -0.42, -0.32, 0.14, 0.08, 0.7, iron); W:p("Frame", 0, -0.26, -0.64, 0.14, 0.36, 0.08, iron); W:p("Frame", 0, -0.22, -0.26, 0.1, 0.26, 0.08, hot)
	W:cyl("Barrel", 0, 0.32, -2.9, 0.78, 2.4, dark); for i = 0, 3 do W:cyl("Barrel", 0, 0.32, -2.1 - i * 0.48, 0.96, 0.2, i == 0 and rust or iron) end
	for i = 0, 5 do local a = math.rad(i * 60); W:p("Barrel", math.cos(a) * 0.4, 0.32 + math.sin(a) * 0.4, -2.85, 0.1, 0.1, 1.7, lava, { m = "Neon", r = { 0, 0, i * 60 } }) end
	W:cyl("Barrel", 0, 0.32, -4.1, 1.16, 0.44, rock); W:cyl("Barrel", 0, 0.32, -4.36, 1.24, 0.14, rust); W:cyl("Barrel", 0, 0.32, -4.4, 0.8, 0.1, hot, { m = "Neon" }); for i = 0, 5 do local a = math.rad(30 + i * 60); W:p("Barrel", math.cos(a) * 0.55, 0.32 + math.sin(a) * 0.55, -4.45, 0.2, 0.2, 0.36, iron, { r = { 0, 0, 30 + i * 60 } }) end
	-- twin exhaust stacks pump on firing
	W:sym("Gadget", 0.2, 0.75, 0.75, 0.24, 0.7, 0.24, iron, { r = { -28, 0, 0 } }); W:sym("Gadget", 0.2, 1.06, 0.92, 0.32, 0.16, 0.32, dark, { r = { -28, 0, 0 } }); W:sym("Gadget", 0.2, 1.12, 0.95, 0.18, 0.1, 0.18, lava, { r = { -28, 0, 0 }, m = "Neon" })
	W:p("Bolt", 0.46, 0.5, 0.2, 0.18, 0.3, 0.8, iron); W:p("Bolt", 0.7, 0.5, 0.35, 0.4, 0.16, 0.16, iron); W:p("Bolt", 0.94, 0.5, 0.35, 0.22, 0.3, 0.3, rust)
	W:p("Mag", 0, -0.62, -1, 0.56, 0.6, 0.7, dark); W:p("Mag", 0, -0.62, -1, 0.62, 0.34, 0.4, hot, { m = "Neon" }); W:p("Mag", 0, -0.94, -1, 0.62, 0.12, 0.76, rust)
	scope(W, 1.16, -0.6, 1.1, 0.42, dark, rust, "FFB05A")
	points(W, 0.32, -4.6, { ly = -0.42, lz = -1.7, ey = 0.5, muzzleGroup = "Barrel", by = 0.5 })
	return W
end

-- 6. THUNDERSTRIKE: twin rails with a coil that spins up between them.
function B.Thunderstrike()
	local W = new("Thunderstrike")
	W:group("Bolt", "Frame", 0.2, 0.42, 0.1); W:group("Mag", "Frame", 0, -0.1, -0.8); W:group("Barrel", "Frame", 0, 0.42, -2); W:group("Gadget", "Frame", 0, 0.42, -2.5)
	local yel, amber, dark, grey, white, arc = "FFD02E", "E89B1C", "2C2F3E", "5B6178", "F6F8FF", "8FE6FF"
	W:p("Frame", 0, 0.08, -1, 0.56, 0.5, 2, dark); W:sym("Frame", 0.29, 0.1, -0.9, 0.06, 0.34, 1.6, yel); W:sym("Frame", 0.33, 0.24, -1.1, 0.04, 0.12, 0.6, dark, { r = { 40, 0, 0 } }); W:sym("Frame", 0.33, 0.04, -0.85, 0.04, 0.12, 0.6, dark, { r = { 40, 0, 0 } })
	W:p("Frame", 0, -0.45, 0.2, 0.38, 1, 0.44, dark, { r = { 20, 0, 0 } }); W:p("Frame", 0, -0.5, 0.0, 0.42, 0.5, 0.1, yel, { r = { 20, 0, 0 } })
	W:p("Frame", 0, 0.3, 1.1, 0.32, 0.22, 1.6, grey); W:p("Frame", 0, -0.2, 1.15, 0.32, 0.22, 1.3, grey, { r = { 14, 0, 0 } }); W:p("Frame", 0, 0, 2, 0.46, 0.96, 0.32, dark); W:p("Frame", 0, 0, 2.2, 0.5, 1, 0.12, yel); W:p("Frame", 0, 0.05, 1.3, 0.14, 0.34, 0.3, arc, { m = "Neon" })
	W:p("Frame", 0, 0.42, -0.3, 0.5, 0.44, 1.4, grey); W:p("Frame", 0.26, 0.45, -0.3, 0.04, 0.2, 0.5, arc, { m = "Neon" })
	W:p("Frame", 0, -0.36, -0.32, 0.12, 0.08, 0.7, yel); W:p("Frame", 0, -0.2, -0.64, 0.12, 0.36, 0.08, yel); W:p("Frame", 0, -0.18, -0.26, 0.08, 0.26, 0.08, white)
	-- upper and lower rails with lightning-bolt notches
	W:p("Barrel", 0, 0.78, -3.3, 0.34, 0.2, 3.2, dark); W:p("Barrel", 0, 0.9, -3.1, 0.24, 0.08, 2.7, yel); W:p("Barrel", 0, 0.06, -3.3, 0.34, 0.2, 3.2, dark); W:p("Barrel", 0, -0.06, -3.1, 0.24, 0.08, 2.7, yel)
	for i = 0, 2 do W:sym("Barrel", 0.2, 0.78, -2.6 - i * 0.7, 0.08, 0.3, 0.2, amber, { r = { 35, 0, 0 } }); W:sym("Barrel", 0.2, 0.06, -2.6 - i * 0.7, 0.08, 0.3, 0.2, amber, { r = { 35, 0, 0 } }) end
	W:p("Barrel", 0, 0.72, -5.05, 0.26, 0.34, 0.5, yel, { r = { -22, 0, 0 } }); W:p("Barrel", 0, 0.12, -5.05, 0.26, 0.34, 0.5, yel, { r = { 22, 0, 0 } }); W:p("Barrel", 0, 0.6, -5.35, 0.12, 0.16, 0.24, arc, { m = "Neon" }); W:p("Barrel", 0, 0.24, -5.35, 0.12, 0.16, 0.24, arc, { m = "Neon" })
	W:cyl("Gadget", 0, 0.42, -3, 0.14, 2.2, white); for i = 0, 4 do W:cyl("Gadget", 0, 0.42, -2.2 - i * 0.42, 0.42, 0.16, i % 2 == 0 and amber or grey); W:p("Gadget", 0, 0.42, -2.2 - i * 0.42, 0.5, 0.1, 0.1, arc, { m = "Neon", r = { 0, 0, i * 36 } }) end
	W:cyl("Bolt", 0, 0.45, 0.3, 0.24, 0.7, white); W:p("Bolt", 0.35, 0.45, 0.3, 0.48, 0.12, 0.14, white); W:p("Bolt", 0.62, 0.5, 0.3, 0.16, 0.32, 0.26, yel, { r = { 0, 0, 25 } })
	W:p("Mag", 0, -0.42, -0.92, 0.4, 0.56, 0.5, grey); for i = 0, 2 do W:p("Mag", 0, -0.28 - i * 0.16, -0.92, 0.44, 0.07, 0.4, arc, { m = "Neon" }) end; W:p("Mag", 0, -0.74, -0.92, 0.44, 0.1, 0.54, yel)
	scope(W, 1.24, -0.6, 1.5, 0.36, dark, yel, "BFF3FF")
	points(W, 0.42, -5.5, { ly = -0.22 })
	return W
end

-- 7. DRAGON'S BREATH: a sleeping wyrm; the jaw opens and its wings kick up on every shot.
function B.DragonsBreath()
	local W = new("DragonsBreath")
	W:group("Bolt", "Frame", 0.2, 0.42, 0.1); W:group("Mag", "Frame", 0, -0.1, -0.8); W:group("Barrel", "Frame", 0, 0.42, -2); W:group("Gadget", "Barrel", 0, 0.28, -3.6); W:group("Wings", "Frame", 0, 0.6, -1.6)
	local red, dark, light, horn, belly, fire, claw = "B8232F", "6B1220", "E2503E", "F7E6C2", "FFBE63", "FF8A1F", "2B1C1E"
	W:p("Frame", 0, 0.1, -1.2, 0.6, 0.58, 2.4, red); W:p("Frame", 0, -0.22, -1.2, 0.5, 0.14, 2.3, belly); W:p("Frame", 0, 0.42, -1.6, 0.46, 0.2, 1.8, dark); for i = 0, 4 do W:sym("Frame", 0.31, 0.12 + (i % 2) * 0.1, -2.1 + i * 0.36, 0.05, 0.24, 0.24, light, { r = { 45, 0, 0 } }) end
	W:p("Frame", 0, -0.45, 0.2, 0.4, 1, 0.46, dark, { r = { 20, 0, 0 } }); for i = 0, 2 do W:p("Frame", 0, -0.24 - i * 0.24, 0.12 + i * 0.08, 0.45, 0.1, 0.5, horn, { r = { 20, 0, 0 } }) end
	-- tail curls into the stock
	W:p("Frame", 0, 0.16, 0.9, 0.46, 0.46, 1.1, red); W:p("Frame", 0, 0.04, 1.6, 0.4, 0.42, 0.7, red, { r = { 16, 0, 0 } }); W:p("Frame", 0, -0.32, 1.95, 0.36, 0.72, 0.36, dark); W:p("Frame", 0, 0.14, 2.05, 0.44, 0.7, 0.2, belly); W:p("Frame", 0, -0.74, 1.8, 0.3, 0.24, 0.6, light); for i = 0, 3 do W:p("Frame", 0, 0.5 - i * 0.05, 0.6 + i * 0.4, 0.12, 0.26, 0.22, horn, { r = { -26, 0, 0 } }) end
	W:p("Frame", 0, 0.46, -0.35, 0.5, 0.42, 1.3, dark); W:p("Frame", 0.26, 0.47, -0.35, 0.04, 0.2, 0.5, fire, { m = "Neon" })
	W:p("Frame", 0, -0.36, -0.32, 0.12, 0.08, 0.7, horn); W:p("Frame", 0, -0.2, -0.64, 0.12, 0.36, 0.08, horn); W:p("Frame", 0, -0.18, -0.26, 0.08, 0.26, 0.08, claw)
	W:cyl("Barrel", 0, 0.36, -3, 0.34, 1.8, claw); for i = 0, 2 do W:cyl("Barrel", 0, 0.36, -2.5 - i * 0.4, 0.52, 0.2, i % 2 == 0 and red or dark) end
	-- head
	W:p("Barrel", 0, 0.62, -4.1, 0.7, 0.44, 0.9, red); W:p("Barrel", 0, 0.56, -4.8, 0.54, 0.3, 0.7, red); W:p("Barrel", 0, 0.76, -5.02, 0.44, 0.14, 0.24, light); W:p("Barrel", 0, 0.88, -4, 0.5, 0.12, 0.8, dark); W:sym("Barrel", 0.36, 0.66, -4.3, 0.05, 0.18, 0.28, "FFE45C", { m = "Neon" }); W:sym("Barrel", 0.385, 0.66, -4.36, 0.03, 0.18, 0.08, claw); W:sym("Barrel", 0.36, 0.82, -4.3, 0.1, 0.1, 0.5, dark, { r = { 16, 0, 0 } })
	W:sym("Barrel", 0.24, 0.98, -3.6, 0.14, 0.16, 0.6, horn, { r = { -26, 0, 0 } }); W:sym("Barrel", 0.24, 1.22, -3.14, 0.1, 0.12, 0.5, horn, { r = { -40, 0, 0 } }); for i = 0, 2 do W:sym("Barrel", 0.22, 0.36, -4.5 - i * 0.24, 0.07, 0.16, 0.1, "FFFFFF") end
	W:cyl("Barrel", 0, 0.36, -4.3, 0.3, 0.8, fire, { m = "Neon" })
	W:p("Gadget", 0, 0.12, -4.35, 0.54, 0.2, 1.3, light); W:p("Gadget", 0, 0.2, -4.4, 0.4, 0.05, 1.1, belly); for i = 0, 2 do W:sym("Gadget", 0.22, 0.27, -4.4 - i * 0.24, 0.07, 0.14, 0.1, "FFFFFF") end
	for _, s in { 1, -1 } do W:p("Wings", s * 0.5, 0.66, -1.5, 0.6, 0.1, 0.12, dark, { r = { 0, 0, s * 34 } }); for i = 0, 3 do W:p("Wings", s * (0.36 + i * 0.16), 0.56 + i * 0.1, -1.1 + i * 0.02, 0.15, 0.05, 0.8 - i * 0.12, i % 2 == 0 and fire or "D9481F", { r = { 0, 0, s * 34 } }) end end
	W:cyl("Bolt", 0, 0.47, 0.3, 0.26, 0.7, claw); W:p("Bolt", 0.36, 0.47, 0.3, 0.48, 0.12, 0.12, claw); W:p("Bolt", 0.64, 0.52, 0.26, 0.16, 0.18, 0.44, horn, { r = { 24, 0, 0 } })
	W:p("Mag", 0, -0.42, -0.92, 0.4, 0.54, 0.5, dark); W:p("Mag", 0, -0.42, -0.92, 0.44, 0.34, 0.3, fire, { m = "Neon" }); W:p("Mag", 0, -0.72, -0.92, 0.44, 0.1, 0.54, horn)
	scope(W, 1.14, -0.4, 1.4, 0.38, dark, horn, "FFD27A")
	points(W, 0.36, -5.2, { ly = -0.24 })
	return W
end

-- 8. VOID PIERCER: an impossible silhouette. The barrel is a gap held open by floating shards.
function B.VoidPiercer()
	local W = new("VoidPiercer")
	W:group("Bolt", "Frame", 0.2, 0.42, 0.1); W:group("Mag", "Frame", 0, -0.1, -0.8); W:group("Barrel", "Frame", 0, 0.42, -2); W:group("Gadget", "Barrel", 0, 0.42, -4)
	local void, night, purple, lilac, pink, white = "17122B", "2E2453", "6B3FD4", "B79BFF", "FF5FD2", "F3EDFF"
	W:p("Frame", 0, 0.1, -1.1, 0.5, 0.52, 2.1, void); W:sym("Frame", 0.26, 0.2, -1, 0.05, 0.08, 1.9, lilac, { m = "Neon" }); W:sym("Frame", 0.28, -0.04, -1.1, 0.06, 0.26, 1.5, night, { r = { 0, 0, 8 } }); W:p("Frame", 0, -0.24, -1.4, 0.34, 0.2, 1.4, purple)
	W:p("Frame", 0, -0.45, 0.2, 0.36, 1, 0.42, void, { r = { 20, 0, 0 } }); W:p("Frame", 0, -0.44, 0.44, 0.2, 0.8, 0.1, purple, { r = { 20, 0, 0 } })
	W:p("Frame", 0, 0.3, 1.05, 0.34, 0.26, 1.5, night); W:p("Frame", 0, 0.44, 1.9, 0.3, 0.3, 0.8, void, { r = { -18, 0, 0 } }); W:p("Frame", 0, -0.3, 1.8, 0.3, 0.3, 1.1, void, { r = { 24, 0, 0 } }); W:p("Frame", 0, 0.05, 2.1, 0.36, 0.9, 0.2, purple); W:p("Frame", 0, 0.05, 1.5, 0.2, 0.2, 0.2, pink, { m = "Neon", r = { 45, 0, 45 } })
	W:p("Frame", 0, 0.44, -0.35, 0.46, 0.44, 1.4, night); W:p("Frame", 0.24, 0.46, -0.35, 0.04, 0.2, 0.5, pink, { m = "Neon" })
	W:p("Frame", 0, -0.36, -0.32, 0.1, 0.08, 0.7, lilac); W:p("Frame", 0, -0.2, -0.64, 0.1, 0.36, 0.08, lilac); W:p("Frame", 0, -0.18, -0.26, 0.08, 0.26, 0.08, pink)
	-- two scythe-like prongs frame an open core
	for _, s in { 1, -1 } do W:p("Barrel", 0, 0.42 + s * 0.28, -2.7, 0.3, 0.22, 1.4, void); W:p("Barrel", 0, 0.42 + s * 0.42, -3.8, 0.26, 0.24, 1.2, night, { r = { s * -6, 0, 0 } }); W:p("Barrel", 0, 0.42 + s * 0.42, -4.8, 0.2, 0.2, 1, purple, { r = { s * 10, 0, 0 } }); W:p("Barrel", 0, 0.42 + s * 0.28, -5.5, 0.14, 0.14, 0.6, lilac, { r = { s * 16, 0, 0 } }); W:p("Barrel", 0, 0.42 + s * 0.6, -3.4, 0.16, 0.36, 0.5, purple, { r = { s * 32, 0, 0 } }) end
	W:cyl("Barrel", 0, 0.42, -2.4, 0.3, 1, pink, { m = "Neon" })
	for i = 0, 3 do local a = math.rad(i * 90 + 45); W:p("Gadget", math.cos(a) * 0.44, 0.42 + math.sin(a) * 0.44, -3.5 - (i % 2) * 0.7, 0.16, 0.16, 0.5, i % 2 == 0 and lilac or purple, { r = { 0, 0, i * 90 + 45 } }) end; W:p("Gadget", 0, 0.42, -4, 0.26, 0.26, 0.26, white, { m = "Neon", r = { 45, 0, 45 } }); W:p("Gadget", 0, 0.42, -4.7, 0.18, 0.18, 0.18, pink, { m = "Neon", r = { 45, 0, 45 } })
	W:cyl("Bolt", 0, 0.47, 0.3, 0.22, 0.7, lilac); W:p("Bolt", 0.35, 0.47, 0.3, 0.46, 0.1, 0.12, void); W:p("Bolt", 0.64, 0.47, 0.3, 0.22, 0.22, 0.22, pink, { r = { 45, 0, 45 }, m = "Neon" })
	W:p("Mag", 0, -0.46, -0.92, 0.36, 0.52, 0.42, night, { r = { -8, 0, 0 } }); W:p("Mag", 0, -0.46, -0.92, 0.4, 0.2, 0.2, pink, { m = "Neon", r = { 45, 0, 0 } }); W:p("Mag", 0, -0.76, -0.88, 0.3, 0.14, 0.34, purple)
	scope(W, 1.1, -0.45, 1.6, 0.34, void, purple, "E3A8FF")
	points(W, 0.42, -5.6, { ly = -0.3 })
	return W
end

-- 9. CELESTIAL JUDGMENT: ivory and gold, a winged halo turns around the muzzle.
function B.CelestialJudgment()
	local W = new("CelestialJudgment")
	W:group("Bolt", "Frame", 0.2, 0.42, 0.1); W:group("Mag", "Frame", 0, -0.1, -0.8); W:group("Barrel", "Frame", 0, 0.42, -2); W:group("Gadget", "Barrel", 0, 0.42, -4.4); W:group("Wings", "Frame", 0, 0.5, -1.7)
	local ivory, pearl, gold, deep, sky, sun = "FFFBF0", "E3DDF2", "FFC33D", "D18E1E", "7FD4FF", "FFF1B0"
	W:p("Frame", 0, 0.08, -1.3, 0.56, 0.54, 2.6, ivory); W:p("Frame", 0, -0.22, -1.3, 0.44, 0.12, 2.5, gold); W:p("Frame", 0, 0.37, -1.5, 0.42, 0.08, 2.4, gold); W:sym("Frame", 0.29, 0.1, -1.3, 0.05, 0.1, 2.2, gold); W:sym("Frame", 0.3, 0.1, -2.1, 0.08, 0.32, 0.32, sky, { r = { 45, 0, 0 }, m = "Neon" }); W:sym("Frame", 0.3, 0.1, -0.5, 0.08, 0.24, 0.24, gold, { r = { 45, 0, 0 } })
	W:p("Frame", 0, -0.45, 0.2, 0.4, 1, 0.44, ivory, { r = { 20, 0, 0 } }); W:p("Frame", 0, -0.9, 0.37, 0.46, 0.16, 0.5, gold, { r = { 20, 0, 0 } }); W:p("Frame", 0, -0.3, 0.12, 0.44, 0.1, 0.48, gold, { r = { 20, 0, 0 } })
	W:p("Frame", 0, 0.16, 1, 0.42, 0.42, 1.3, ivory); W:p("Frame", 0, 0.4, 1.1, 0.3, 0.1, 1.2, gold); W:p("Frame", 0, 0, 1.9, 0.5, 0.96, 0.5, pearl); W:p("Frame", 0, 0, 2.2, 0.56, 1.04, 0.14, gold); W:p("Frame", 0, -0.62, 1.9, 0.36, 0.24, 0.36, gold, { r = { 45, 0, 0 } }); W:sym("Frame", 0.26, 0.02, 1.9, 0.05, 0.3, 0.3, sky, { r = { 45, 0, 0 }, m = "Neon" })
	W:p("Frame", 0, 0.46, -0.35, 0.5, 0.42, 1.4, pearl); W:p("Frame", 0.26, 0.47, -0.35, 0.04, 0.2, 0.5, sun, { m = "Neon" })
	W:p("Frame", 0, -0.36, -0.32, 0.12, 0.08, 0.7, gold); W:p("Frame", 0, -0.2, -0.64, 0.12, 0.36, 0.08, gold); W:p("Frame", 0, -0.18, -0.26, 0.08, 0.26, 0.08, sky)
	W:cyl("Barrel", 0, 0.42, -3.9, 0.3, 3, ivory); for i, z in { -2.7, -3.3, -3.9, -5.1 } do W:cyl("Barrel", 0, 0.42, z, 0.44, 0.16, i % 2 == 0 and deep or gold) end; W:cyl("Barrel", 0, 0.42, -5.5, 0.52, 0.32, gold); W:cyl("Barrel", 0, 0.42, -5.68, 0.3, 0.1, sun, { m = "Neon" })
	for _, s in { 1, -1 } do W:p("Barrel", s * 0.3, 0.42, -5.6, 0.12, 0.3, 0.7, ivory, { r = { 0, s * -12, 0 } }); W:p("Barrel", 0, 0.42 + s * 0.3, -5.6, 0.3, 0.12, 0.7, ivory, { r = { s * 12, 0, 0 } }) end
	-- halo: twelve chords make a ring, with four sun points
	for i = 0, 11 do local a = math.rad(i * 30); W:p("Gadget", math.cos(a) * 0.86, 0.42 + math.sin(a) * 0.86, -4.5, 0.12, 0.47, 0.14, i % 3 == 0 and deep or gold, { r = { 0, 0, i * 30 } }) end; for i = 0, 3 do local a = math.rad(i * 90); W:p("Gadget", math.cos(a) * 1.08, 0.42 + math.sin(a) * 1.08, -4.5, 0.24, 0.24, 0.12, sun, { r = { 0, 0, i * 90 + 45 }, m = "Neon" }) end
	for _, s in { 1, -1 } do for i = 0, 4 do W:p("Wings", s * (0.42 + i * 0.13), 0.42 + i * 0.17, -1.55 + i * 0.1, 0.07, 0.24, 1.35 - i * 0.16, i % 2 == 0 and ivory or pearl, { r = { 10 + i * 5, 0, s * -36 } }) end; W:p("Wings", s * 0.4, 0.4, -2.1, 0.14, 0.34, 0.34, gold, { r = { 45, 0, 0 } }) end
	W:cyl("Bolt", 0, 0.47, 0.3, 0.26, 0.7, gold); W:p("Bolt", 0.36, 0.47, 0.3, 0.48, 0.12, 0.12, gold); W:p("Bolt", 0.64, 0.47, 0.3, 0.24, 0.24, 0.24, sky, { r = { 45, 0, 45 }, m = "Neon" })
	W:p("Mag", 0, -0.42, -0.92, 0.4, 0.54, 0.5, ivory); W:p("Mag", 0, -0.42, -0.92, 0.45, 0.26, 0.26, sky, { m = "Neon", r = { 45, 0, 0 } }); W:p("Mag", 0, -0.72, -0.92, 0.46, 0.1, 0.56, gold)
	scope(W, 1.16, -0.4, 1.6, 0.38, ivory, gold, "BFEFFF")
	points(W, 0.42, -5.9, { ly = -0.24 })
	return W
end

return { build = B, order = { "RookieRifle", "ForestHunter", "Sharkbite", "Frostbreaker", "MagmaCannon", "Thunderstrike", "DragonsBreath", "VoidPiercer", "CelestialJudgment" } }
