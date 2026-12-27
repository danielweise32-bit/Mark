-- The parts every screen is put together from: raised buttons, pictures of models, bars.
local shared = game:GetService("ReplicatedStorage"):WaitForChild("ThrowGame")
local Ui = require(shared:WaitForChild("Ui"))
local Icons = require(shared:WaitForChild("Icons"))
local Foods = require(shared:WaitForChild("Foods"))
local Beasts = require(shared:WaitForChild("Beasts"))
local Sounds = require(shared:WaitForChild("Sounds"))
local hex = Color3.fromHex
local V = Vector3.new

local Pieces = {}
-- light, middle and dark side of a button
Pieces.GREEN = { "A8F06A", "5CCB3C", "3A9A26" }
Pieces.BLUE = { "78CBF6", "4796E8", "2558B4" }
Pieces.GREY = { "B4BCC8", "8A93A4", "5C6474" }
Pieces.RED = { "FF8A84", "E8404C", "A82438" }
Pieces.PURPLE = { "D277E2", "9440DC", "5E22A8" }
Pieces.GOLD = { "FFE27A", "F0A428", "B4700C" }
Pieces.PINK = { "FF9AD4", "E84CA8", "A42474" }
local INK = Ui.INK

local function seq(a: string, b: string): any
	return ColorSequence.new(hex(a), hex(b))
end
Pieces.seq = seq
-- The size at which `text` stays within `width`.
function Pieces.fit(text: string, size: number, width: number): number
	return math.min(size, width / math.max(0.01, Ui.unitWidth(text)))
end
function Pieces.multiple(n: number): string
	return "x" .. string.format("%.4g", math.floor(n * 100 + 0.5) / 100)
end
function Pieces.percent(n: number): string
	return "+" .. string.format("%.4g", math.floor(n * 1000 + 0.5) / 10) .. "%"
end

-- Raised button like DETAILS on the plaque: dark edge, darker foot, glossy face that goes down
-- when pressed. o: x, y, w, h, z, pal, name, text, size, icon, on
function Pieces.button(L: any, parent: any, o: any): any
	local w, h, z = o.w, o.h, o.z or 1
	local r = math.min(16, h * 0.28)
	local b: any = { w = w, text = nil, dead = false }
	b.root = L:frame(parent, { name = o.name .. "Button", x = o.x, y = o.y, w = w, h = h, clear = true, z = z })
	L:frame(b.root, { name = "Edge", x = 0, y = 0, w = w, h = h, r = r + 3, color = INK, z = 1 })
	b.foot = L:frame(b.root, { name = "Foot", x = 4, y = 4, w = w - 8, h = h - 8, r = r, color = hex(o.pal[3]), z = 2 })
	b.top = L:frame(b.root, { name = "Top", x = 4, y = 4, w = w - 8, h = h - 13, clear = true, z = 3 })
	b.face = L:frame(b.top, { name = "Face", x = 0, y = 0, w = w - 8, h = h - 13, r = r, gradient = { hex(o.pal[1]), hex(o.pal[2]) }, z = 1 })
	L:frame(b.top, { name = "Shine", x = r * 0.55, y = 3, w = w - 8 - r * 1.1, h = math.min(5, h * 0.08), r = 3, color = Color3.new(1, 1, 1), transparency = 0.55, z = 2 })
	if o.icon then
		local s = o.icon.size
		local art = L:frame(b.top, { name = "Art", cx = (o.icon.x or w / 2) - 4, cy = (o.icon.y or h / 2) - 4, w = s * (o.icon.wide or 1), h = s, clear = true, z = 3 })
		Icons[o.icon.name](art.inst, 1)
		b.art = art
	end
	if o.text then
		b.size, b.room = o.size or h * 0.42, o.room or w - 22
		b.text = L:title(b.top, { name = o.name .. "Text", text = o.text, size = Pieces.fit(o.text, b.size, b.room), w = w + 60, cx = (o.tx or w / 2) - 4, cy = (o.ty or (h - 5) / 2) - 4, stroke = math.clamp(h * 0.065, 2.6, 4.4), drop = 1, z = 5 })
	end
	b.hit = L:button(b.root, { name = o.name, x = 0, y = 0, w = w, h = h, z = 20, on = function()
		if not b.dead then
			o.on()
		end
	end })
	local function down(v: boolean)
		b.top:move(4, if v then 9 else 4)
	end
	b.hit.inst.MouseButton1Down:Connect(function()
		down(true)
	end)
	b.hit.inst.MouseButton1Up:Connect(function()
		down(false)
	end)
	b.hit.inst.MouseLeave:Connect(function()
		down(false)
	end)
	function b:paint(p: any)
		if self.pal ~= p then
			self.pal = p
			self.foot.inst.BackgroundColor3 = hex(p[3])
			self.face.gradient.Color = seq(p[1], p[2])
		end
	end
	function b:label(t: string)
		if self.now ~= t then
			self.now = t
			self.text:setText(t)
			self.text:setSize(Pieces.fit(t, self.size, self.room))
		end
	end
	function b:show(v: boolean)
		self.root:show(v)
	end
	return b
end

-- Bar with a dark edge. o: x, y, w, h, z, colors
function Pieces.bar(L: any, parent: any, o: any): any
	local r = o.h / 2
	L:frame(parent, { name = "BarEdge", x = o.x, y = o.y, w = o.w, h = o.h, r = r, color = INK, z = o.z })
	L:frame(parent, { name = "BarBack", x = o.x + 3, y = o.y + 3, w = o.w - 6, h = o.h - 6, r = r - 3, color = hex("4A5070"), z = o.z + 1 })
	local fill = L:frame(parent, { name = "BarFill", x = o.x + 3, y = o.y + 3, w = o.h - 6, h = o.h - 6, r = r - 3, z = o.z + 2, gradient = o.colors or { hex("B8F47A"), hex("5CCB3C") } })
	local b: any = { fill = fill }
	function b:set(u: number)
		u = math.clamp(u, 0, 1)
		fill:show(u > 0)
		fill:resize(math.max(o.h - 6, (o.w - 6) * u), o.h - 6)
	end
	b:set(0)
	return b
end

-- Dark plate like the one behind the carrot count.
function Pieces.plate(L: any, parent: any, x: number, y: number, w: number, h: number, r: number, z: number, colors: any?): any
	L:frame(parent, { name = "PlateEdge", x = x, y = y, w = w, h = h, r = r, color = INK, z = z })
	return L:frame(parent, { name = "Plate", x = x + 3.5, y = y + 3.5, w = w - 7, h = h - 7, r = r - 3.5, z = z + 1, gradient = colors or { hex("363A50"), hex("26283C") } })
end

---------------------------------------------------------------- pictures
-- A model of its own behind glass, framed so that all of it is in view.
-- `make(inst)` returns a Puppet inside the given parent.
function Pieces.picture(L: any, parent: any, o: any, make: any): any
	local item = L:viewport(parent, { name = "Picture", x = o.x, y = o.y, w = o.w, h = o.h, z = o.z or 1 })
	local model = make(item.inst)
	model:place(CFrame.Angles(0, math.rad(o.yaw or 148), 0), 1)
	local pitch = math.rad(-(o.pitch or 11))
	local tilt = CFrame.Angles(pitch, 0, 0)
	-- every corner of every part as the camera sees it, then just far enough back for all
	local corners = {}
	local lo, hi = Vector2.new(1e9, 1e9), Vector2.new(-1e9, -1e9)
	for _, p in model.list do
		if o.dark then
			p.Color = o.dark
			p.Material = Enum.Material.SmoothPlastic
		end
		local half = p.Size / 2
		for i = 0, 7 do
			local at = tilt:PointToObjectSpace(p.CFrame * V(if i % 2 == 0 then half.X else -half.X, if i % 4 < 2 then half.Y else -half.Y, if i < 4 then half.Z else -half.Z))
			table.insert(corners, at)
			lo = Vector2.new(math.min(lo.X, at.X), math.min(lo.Y, at.Y))
			hi = Vector2.new(math.max(hi.X, at.X), math.max(hi.Y, at.Y))
		end
	end
	local mid = (lo + hi) / 2
	local slope = math.tan(math.rad(12))
	local reach = 0
	for _, at in corners do
		reach = math.max(reach, at.Z + math.abs(at.Y - mid.Y) / slope, at.Z + math.abs(at.X - mid.X) / (slope * o.w / o.h))
	end
	local cam = Instance.new("Camera")
	cam.FieldOfView = 24
	cam.CFrame = tilt * CFrame.new(mid.X, mid.Y, reach * 1.04)
	cam.Parent = item.inst
	item.inst.CurrentCamera = cam
	item.model = model
	return item
end
function Pieces.food(L: any, parent: any, id: string, o: any): any
	o.yaw, o.pitch = o.yaw or 28, o.pitch or 16
	return Pieces.picture(L, parent, o, function(inst)
		return Foods.new(id, inst)
	end)
end
function Pieces.weight(L: any, parent: any, i: number, o: any): any
	o.yaw, o.pitch = o.yaw or 24, o.pitch or 14
	return Pieces.picture(L, parent, o, function(inst)
		return Foods.weight(i, inst)
	end)
end
function Pieces.animal(L: any, parent: any, id: string, coat: string, o: any): any
	return Pieces.picture(L, parent, o, function(inst)
		return Beasts.new(id, coat, inst)
	end)
end
function Pieces.icon(L: any, parent: any, name: string, x: number, y: number, s: number, z: number): any
	local wide = if name == "carrot" then 47 / 35 elseif name == "arm" then 0.9 else 1
	local art = L:frame(parent, { name = "Icon", cx = x, cy = y, w = s * wide, h = s, clear = true, z = z })
	Icons[name](art.inst, 1)
	return art
end
function Pieces.click()
	Sounds.play("click")
end

return Pieces
