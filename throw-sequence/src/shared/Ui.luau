-- Thin layer over GuiObjects: everything is authored in the 1280 x 714 pixels of the
-- reference and scaled by one factor, with groups pinned to screen edges or the centre.
local Workspace = game:GetService("Workspace")
local TextService = game:GetService("TextService")
local Config = require(script.Parent.Config)

local Ui = {}
local INK = Color3.fromHex("120F15")
Ui.INK = INK
Ui.FONT = Enum.Font.FredokaOne

local measured: { [string]: number } = {}
-- Width in pixels of `text` at TextSize 1 in the UI font.
function Ui.unitWidth(text: string): number
	local w = measured[text]
	if not w then
		w = TextService:GetTextSize(text, 100, Ui.FONT, Vector2.new(100000, 1000)).X / 100
		measured[text] = w
	end
	return w
end

local Item = {}
Item.__index = Item

-- Pixels per reference pixel, including any zoom on the group the item belongs to.
function Item:factor(): number
	return self.layer.scale * (if self.group then self.group.zoom else 1)
end
function Item:apply()
	local k = self:factor()
	local i = self.inst
	if self.kind ~= "group" then
		i.Size = UDim2.fromOffset(self.w * k, self.h * k)
		i.Position = UDim2.fromOffset(self.x * k, self.y * k)
	end
	if self.corner then
		self.corner.CornerRadius = UDim.new(0, self.r * k)
	end
	if self.stroke then
		self.stroke.Thickness = self.strokeWidth * k
	end
	if self.textSize then
		-- TextSize stops at 100, so very large screens borrow the rest from a UIScale
		local ts = self.textSize * k
		if ts > 100 then
			local over = ts / 100
			if not self.over then
				self.over = Instance.new("UIScale")
				self.over.Parent = i
			end
			self.over.Scale = over
			i.TextSize = 100
			i.Size = UDim2.fromOffset(self.w * k / over, self.h * k / over)
			if self.stroke then
				self.stroke.Thickness = self.strokeWidth * k / over
			end
		else
			if self.over then
				self.over.Scale = 1
			end
			i.TextSize = ts
		end
	end
end
function Item:move(x: number, y: number)
	self.x, self.y = x, y
	local k = self:factor()
	self.inst.Position = UDim2.fromOffset(x * k, y * k)
end
function Item:resize(w: number, h: number)
	self.w, self.h = w, h
	self:apply()
end
function Item:setText(t: string)
	self.inst.Text = t
end
function Item:setTextSize(n: number)
	if self.textSize ~= n then
		self.textSize = n
		self:apply()
	end
end
function Item:show(v: boolean)
	self.inst.Visible = v
end

-- Groups only: slide everything up or down by reference pixels.
function Item:shift(dy: number)
	self.dy = dy
	self.layer:placeGroup(self)
end
-- Groups only: zoom everything inside about a point given in reference pixels.
function Item:setZoom(zoom: number, cx: number, cy: number)
	if self.zoom == zoom then
		return
	end
	self.zoom, self.zx, self.zy = zoom, cx, cy
	self.layer:placeGroup(self)
	for _, i in self.layer.items do
		if i.group == self then
			i:apply()
		end
	end
end

local Layer = {}
Layer.__index = Layer

-- `bleed`: cover the whole screen. Every other layer keeps clear of notches and rounded corners.
function Ui.layer(parent: any, name: string, order: number, bleed: boolean?)
	local gui = Instance.new("ScreenGui")
	gui.Name = name
	gui.IgnoreGuiInset = true
	gui.ScreenInsets = if bleed then Enum.ScreenInsets.None else Enum.ScreenInsets.DeviceSafeInsets
	gui.ResetOnSpawn = false
	gui.DisplayOrder = order
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = parent
	local self = setmetatable({ gui = gui, items = {}, groups = {}, scale = 1 }, Layer)
	self:relayout()
	self.conn = Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
		self:relayout()
	end)
	self.conn2 = gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		self:relayout()
	end)
	return self
end
function Layer:relayout()
	local vp = self.gui.AbsoluteSize -- what is left of the screen inside the safe area
	if vp.X < 1 or vp.Y < 1 then
		vp = Workspace.CurrentCamera.ViewportSize
	end
	self.vw, self.vh = vp.X, vp.Y
	self.scale = math.min(vp.X / Config.DESIGN.X, vp.Y / Config.DESIGN.Y)
	for _, g in self.groups do
		self:placeGroup(g)
	end
	for _, i in self.items do
		i:apply()
	end
	if self.onLayout then
		self.onLayout()
	end
end
function Layer:placeGroup(g: any)
	local k = self.scale
	local off = 1 - g.zoom
	g.inst.Position = UDim2.fromOffset(g.ax * (self.vw - Config.DESIGN.X * k) + off * g.zx * k, g.ay * (self.vh - Config.DESIGN.Y * k) + (off * g.zy + g.dy) * k)
end
-- Children of a group use reference pixels; ax, ay choose which screen edge it sticks to.
function Layer:group(ax: number, ay: number, z: number?): any
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.Size = UDim2.fromOffset(0, 0)
	f.ZIndex = z or 1
	f.Parent = self.gui
	local g = setmetatable({ inst = f, layer = self, kind = "group", ax = ax, ay = ay, zoom = 1, zx = 0, zy = 0, dy = 0 }, Item)
	table.insert(self.groups, g)
	self:relayout()
	return g
end
function Layer:destroy()
	self.conn:Disconnect()
	self.conn2:Disconnect()
	self.gui:Destroy()
	table.clear(self.items)
	table.clear(self.groups)
end

function Ui.gradient(parent: any, rotation: number, stops: any, alpha: any?): any
	local g = Instance.new("UIGradient")
	g.Rotation = rotation
	local ks = {}
	if typeof(stops[1]) == "Color3" then
		for i, c in stops do
			ks[i] = ColorSequenceKeypoint.new((i - 1) / (#stops - 1), c)
		end
	else
		for i, s in stops do
			ks[i] = ColorSequenceKeypoint.new(s[1], s[2])
		end
	end
	g.Color = ColorSequence.new(ks)
	if alpha then
		local as = {}
		for i, s in alpha do
			as[i] = NumberSequenceKeypoint.new(s[1], s[2])
		end
		g.Transparency = NumberSequence.new(as)
	end
	g.Parent = parent
	return g
end

local function finish(layer: any, parent: any, item: any, o: any): any
	local i = item.inst
	i.Name = o.name or i.ClassName
	i.BorderSizePixel = 0
	i.ZIndex = o.z or 1
	if o.rotation then
		i.Rotation = o.rotation
	end
	if o.cx then
		i.AnchorPoint = Vector2.new(0.5, 0.5)
		item.x, item.y = o.cx, o.cy
	else
		item.x, item.y = o.x or 0, o.y or 0
	end
	item.w, item.h = o.w or 0, o.h or 0
	item.group = if parent.kind == "group" then parent else parent.group
	if o.r then
		item.r = o.r
		item.corner = Instance.new("UICorner")
		item.corner.Parent = i
	end
	if o.stroke then
		local s = Instance.new("UIStroke")
		s.Color = o.strokeColor or INK
		s.LineJoinMode = Enum.LineJoinMode.Round
		s.ApplyStrokeMode = if item.textSize then Enum.ApplyStrokeMode.Contextual else Enum.ApplyStrokeMode.Border
		if o.strokeTransparency then
			s.Transparency = o.strokeTransparency
		end
		s.Parent = i
		item.stroke = s
		item.strokeWidth = o.stroke
	end
	if o.gradient then
		item.gradient = Ui.gradient(i, o.gradientRotation or 90, o.gradient, o.gradientAlpha)
	end
	item:apply()
	i.Parent = parent.inst
	table.insert(layer.items, item)
	return item
end

function Layer:frame(parent: any, o: any): any
	local f = Instance.new(if o.group then "CanvasGroup" else "Frame")
	f.BackgroundColor3 = o.color or Color3.new(1, 1, 1)
	f.BackgroundTransparency = if o.clear then 1 else (o.transparency or 0)
	if o.clip then
		f.ClipsDescendants = true
	end
	return finish(self, parent, setmetatable({ inst = f, layer = self, kind = "frame" }, Item), o)
end

-- Text sized so the glyph run is `width` reference pixels wide (or `size` line height).
-- cx, cy is the centre of the run; align = "left" makes cx the left end.
function Layer:text(parent: any, o: any): any
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Ui.FONT
	l.Text = o.text
	l.TextColor3 = o.color or Color3.fromRGB(242, 243, 245)
	l.TextYAlignment = Enum.TextYAlignment.Center
	l.TextXAlignment = if o.align == "left" then Enum.TextXAlignment.Left elseif o.align == "right" then Enum.TextXAlignment.Right else Enum.TextXAlignment.Center
	if o.transparency then
		l.TextTransparency = o.transparency
	end
	local size = o.size or o.width / Ui.unitWidth(o.fit or o.text)
	local item = setmetatable({ inst = l, layer = self, kind = "text", textSize = size }, Item)
	local w = o.w or math.max(80, Ui.unitWidth(o.text) * size + 60)
	if o.align == "left" then
		return finish(self, parent, item, { name = o.name, x = o.cx, y = o.cy - size / 2, w = w, h = size, z = o.z, stroke = o.stroke, strokeColor = o.strokeColor, gradient = o.gradient, gradientRotation = o.gradientRotation, rotation = o.rotation })
	end
	if o.align == "right" then
		return finish(self, parent, item, { name = o.name, x = o.cx - w, y = o.cy - size / 2, w = w, h = size, z = o.z, stroke = o.stroke, strokeColor = o.strokeColor, gradient = o.gradient, gradientRotation = o.gradientRotation, rotation = o.rotation })
	end
	return finish(self, parent, item, { name = o.name, cx = o.cx, cy = o.cy, w = w, h = size, z = o.z, stroke = o.stroke, strokeColor = o.strokeColor, gradient = o.gradient, gradientRotation = o.gradientRotation, rotation = o.rotation })
end

-- Window onto a few parts of its own.
function Layer:viewport(parent: any, o: any): any
	local v = Instance.new("ViewportFrame")
	v.BackgroundTransparency = 1
	v.Ambient = Color3.new(0.78, 0.78, 0.78)
	v.LightColor = Color3.new(0.5, 0.5, 0.5)
	v.LightDirection = Vector3.new(-0.4, -1, -0.7)
	return finish(self, parent, setmetatable({ inst = v, layer = self, kind = "frame" }, Item), o)
end

-- Invisible area that can be clicked, tapped or picked with a gamepad.
function Layer:button(parent: any, o: any): any
	local b = Instance.new("TextButton")
	b.Text = ""
	b.AutoButtonColor = false
	b.BackgroundTransparency = 1
	b.Activated:Connect(o.on)
	return finish(self, parent, setmetatable({ inst = b, layer = self, kind = "frame" }, Item), { name = o.name, x = o.x, y = o.y, w = o.w, h = o.h, z = o.z or 20 })
end

-- Heavy outlined lettering with the short dark lower edge.
function Layer:title(parent: any, o: any): any
	local group = { }
	local shadow = table.clone(o)
	shadow.cy = o.cy + (o.drop or 2.5)
	shadow.color = o.strokeColor or INK
	shadow.gradient = nil
	shadow.name = (o.name or "Text") .. "Edge"
	group.edge = self:text(parent, shadow)
	local front = table.clone(o)
	front.z = (o.z or 1) + 1
	group.face = self:text(parent, front)
	group.y, group.x, group.drop = o.cy, o.cx, o.drop or 2.5
	function group:setText(t: string)
		self.edge.inst.Text = t
		self.face.inst.Text = t
	end
	function group:move(x: number, y: number)
		self.x, self.y = x, y
		local dy = if o.align == "left" then -self.face.textSize / 2 else 0
		self.edge:move(x, y + self.drop + dy)
		self.face:move(x, y + dy)
	end
	function group:setSize(n: number)
		self.edge.h, self.face.h = n, n
		self.edge:setTextSize(n)
		self.face:setTextSize(n)
	end
	-- `face` lets the lettering itself run ahead of its outline
	function group:setTransparency(a: number, face: number?)
		self.edge.inst.TextTransparency = a
		self.edge.stroke.Transparency = a
		self.face.inst.TextTransparency = face or a
		self.face.stroke.Transparency = a
	end
	function group:setRotation(r: number)
		self.edge.inst.Rotation = r
		self.face.inst.Rotation = r
	end
	function group:setColors(seq: any)
		if self.face.gradient then
			self.face.gradient.Color = seq
		end
	end
	function group:show(v: boolean)
		self.edge.inst.Visible = v
		self.face.inst.Visible = v
	end
	group.size = group.face.textSize
	return group
end

return Ui
