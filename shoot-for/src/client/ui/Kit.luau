--!strict
-- Shared look: Fredoka type with thick ink outlines, chunky two-tone panels, springy buttons.
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Audio = require(script.Parent.Parent.Audio)
local Util = require(ReplicatedStorage:WaitForChild("Shared").Util)
local Assets = ReplicatedStorage:WaitForChild("Assets")

local Kit = {}
Kit.INK = Color3.fromRGB(30, 24, 44)
Kit.PANEL = Color3.fromRGB(46, 58, 98)
Kit.PANEL2 = Color3.fromRGB(36, 45, 80)
Kit.CELL = Color3.fromRGB(66, 82, 134)
Kit.GREEN = { Color3.fromRGB(150, 240, 96), Color3.fromRGB(70, 188, 66) }
Kit.YELLOW = { Color3.fromRGB(255, 228, 96), Color3.fromRGB(255, 166, 40) }
Kit.BLUE = { Color3.fromRGB(120, 212, 255), Color3.fromRGB(48, 134, 240) }
Kit.RED = { Color3.fromRGB(255, 128, 118), Color3.fromRGB(226, 48, 66) }
Kit.PURPLE = { Color3.fromRGB(214, 150, 255), Color3.fromRGB(134, 74, 236) }
Kit.GREY = { Color3.fromRGB(150, 162, 190), Color3.fromRGB(96, 106, 138) }

function Kit.make(class: string, props: { [string]: any }, children: { Instance }?): any
	local o = Instance.new(class)
	for k, v in props do if k ~= "Parent" then (o :: any)[k] = v end end
	for _, c in children or {} do c.Parent = o end
	if props.Parent then o.Parent = props.Parent end
	return o
end
local make = Kit.make

function Kit.corner(px: number): UICorner return make("UICorner", { CornerRadius = UDim.new(0, px) }) end
function Kit.round(): UICorner return make("UICorner", { CornerRadius = UDim.new(1, 0) }) end
function Kit.stroke(th: number, color: Color3?, border: boolean?): UIStroke
	return make("UIStroke", { Thickness = th, Color = color or Kit.INK, ApplyStrokeMode = if border then Enum.ApplyStrokeMode.Border else Enum.ApplyStrokeMode.Contextual, LineJoinMode = Enum.LineJoinMode.Round })
end
function Kit.gradient(colors: { Color3 }, rot: number?): UIGradient
	local keys = {}
	if #colors == 1 then colors = { colors[1], colors[1] } end
	for i, c in colors do keys[i] = ColorSequenceKeypoint.new((i - 1) / (#colors - 1), c) end
	return make("UIGradient", { Color = ColorSequence.new(keys :: { ColorSequenceKeypoint }), Rotation = rot or 90 })
end

export type LabelOpts = { size: number?, color: Color3?, stroke: number?, align: Enum.TextXAlignment?, wrap: boolean?, grad: { Color3 }?, rot: number?, scaled: boolean? }
function Kit.label(parent: Instance?, text: string, pos: UDim2, size: UDim2, o: LabelOpts?): TextLabel
	local opt: LabelOpts = o or {}
	local l = make("TextLabel", {
		BackgroundTransparency = 1, Font = Enum.Font.FredokaOne, Text = text, Position = pos, Size = size, TextColor3 = opt.color or Color3.new(1, 1, 1), TextSize = opt.size or 20, TextWrapped = opt.wrap == true, TextScaled = opt.scaled == true,
		TextXAlignment = opt.align or Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center,
	}, { Kit.stroke(opt.stroke or 2.5) })
	if opt.grad then Kit.gradient(opt.grad, opt.rot).Parent = l end
	l.Parent = parent
	return l
end

function Kit.tween(o: Instance, time: number, props: any, style: Enum.EasingStyle?, dir: Enum.EasingDirection?): Tween
	local t = TweenService:Create(o, TweenInfo.new(time, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

-- Chunky button: ink outline, two-tone face, darker lip underneath that it presses down into.
export type ButtonOpts = { colors: { Color3 }?, text: string?, size: number?, corner: number?, anchor: Vector2?, circle: boolean?, zindex: number? }
function Kit.button(parent: Instance?, pos: UDim2, size: UDim2, o: ButtonOpts, onClick: () -> ()): (TextButton, Frame)
	local colors = o.colors or Kit.BLUE
	local radius = if o.circle then Kit.round else function() return Kit.corner(o.corner or 14) end
	local b = make("TextButton", { AutoButtonColor = false, Text = "", BackgroundColor3 = colors[2]:Lerp(Kit.INK, 0.45), Position = pos, Size = size, AnchorPoint = o.anchor or Vector2.zero, ZIndex = o.zindex or 1, Selectable = true }, { radius(), Kit.stroke(3, Kit.INK, true) })
	local scale = make("UIScale", { Parent = b })
	local face = make("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.new(1, 0, 1, -5), BorderSizePixel = 0, ZIndex = o.zindex or 1 }, { radius(), Kit.gradient(colors) })
	face.Parent = b
	if o.text then
		local l = Kit.label(face, o.text, UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), { size = o.size or 20 })
		l.Name = "Caption"
		l.ZIndex = o.zindex or 1
	end
	local hover = false
	b.MouseEnter:Connect(function() hover = true; Audio.play("hover"); Kit.tween(scale, 0.14, { Scale = 1.05 }, Enum.EasingStyle.Back) end)
	b.MouseLeave:Connect(function() hover = false; Kit.tween(scale, 0.14, { Scale = 1 }); face.Position = UDim2.new() end)
	b.SelectionGained:Connect(function() Kit.tween(scale, 0.14, { Scale = 1.06 }, Enum.EasingStyle.Back) end)
	b.SelectionLost:Connect(function() Kit.tween(scale, 0.14, { Scale = 1 }) end)
	b.InputBegan:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then face.Position = UDim2.fromOffset(0, 4); Kit.tween(scale, 0.06, { Scale = 0.95 }) end end)
	b.InputEnded:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then face.Position = UDim2.new(); Kit.tween(scale, 0.22, { Scale = if hover then 1.05 else 1 }, Enum.EasingStyle.Back) end end)
	b.Activated:Connect(function() Audio.play("click"); onClick() end)
	b.Parent = parent
	return b, face
end

function Kit.panel(parent: Instance?, pos: UDim2, size: UDim2, color: Color3?, corner: number?, stroke: number?): Frame
	local f = make("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), Position = pos, Size = size, BorderSizePixel = 0 }, { Kit.corner(corner or 16), Kit.stroke(stroke or 3, Kit.INK, true) })
	local c = color or Kit.PANEL
	Kit.gradient({ c:Lerp(Color3.new(1, 1, 1), 0.08), c:Lerp(Kit.INK, 0.14) }).Parent = f
	f.Parent = parent
	return f
end

function Kit.bar(parent: Instance?, pos: UDim2, size: UDim2, colors: { Color3 }): (Frame, Frame)
	local back = make("Frame", { BackgroundColor3 = Color3.fromRGB(24, 28, 52), Position = pos, Size = size, BorderSizePixel = 0 }, { Kit.round(), Kit.stroke(2.5, Kit.INK, true) })
	local fill = make("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromScale(0, 1), BorderSizePixel = 0, Parent = back }, { Kit.round(), Kit.gradient(colors) })
	back.Parent = parent
	return back, fill
end

-- Live 3D portrait of a real in-game model.
function Kit.portrait(parent: Instance?, kind: "Creatures" | "Weapons", id: string, pos: UDim2, size: UDim2, silhouette: boolean?, aspect: number?): ViewportFrame
	local v = make("ViewportFrame", { BackgroundTransparency = 1, Position = pos, Size = size, Ambient = Color3.fromRGB(190, 196, 214), LightColor = Color3.fromRGB(255, 246, 226), LightDirection = Vector3.new(0.5, -1, 0.7) })
	local model = (Assets:WaitForChild(kind) :: Instance):WaitForChild(id):Clone() :: any
	model.Parent = v
	local cf, ext = model:GetBoundingBox()
	local cam = Instance.new("Camera")
	cam.FieldOfView = 24
	local dir = if kind == "Weapons" then Vector3.new(1, 0.12, 0.12).Unit else Vector3.new(-0.72, 0.34, -1).Unit
	-- back off just far enough for the turned bounding box to touch the frame's nearest edge
	local view = CFrame.lookAt(cf.Position + dir, cf.Position)
	local half = Vector2.zero
	local deep = 0
	for _, c in { Vector3.new(1, 1, 1), Vector3.new(1, 1, -1), Vector3.new(1, -1, 1), Vector3.new(-1, 1, 1) } do
		local p = view:VectorToObjectSpace(cf:VectorToWorldSpace(ext * 0.5 * c))
		half = half:Max(Vector2.new(math.abs(p.X), math.abs(p.Y)))
		deep = math.max(deep, math.abs(p.Z))
	end
	cam.CFrame = CFrame.lookAt(cf.Position + dir * (math.max(half.Y, half.X / (aspect or 1)) * 0.94 / math.tan(math.rad(12)) + deep * 0.6), cf.Position)
	cam.Parent = v
	v.CurrentCamera = cam
	if silhouette then v.ImageColor3 = Color3.fromRGB(18, 22, 44); v.Ambient = Color3.new(1, 1, 1) end
	v.Parent = parent
	return v
end

-- Number label that counts toward its value and pops when it rises.
export type Counter = { set: (number, boolean?) -> (), value: number }
function Kit.counter(label: TextLabel, format: (number) -> string): Counter
	local scale = make("UIScale", { Parent = label })
	local shown, goal = 0, 0
	local running = false
	local self: Counter
	self = {
		value = 0,
		set = function(v: number, instant: boolean?)
			local rise = v > goal * 1.02 + 2
			goal = v
			self.value = v
			if instant then shown = v; label.Text = format(v); return end
			if rise then scale.Scale = 1.14; Kit.tween(scale, 0.3, { Scale = 1 }, Enum.EasingStyle.Back) end
			if running then return end
			running = true
			task.spawn(function()
				while math.abs(goal - shown) > 0.5 do
					local dt = task.wait()
					shown += (goal - shown) * math.min(1, dt * 9)
					label.Text = format(shown)
				end
				shown = goal
				label.Text = format(goal)
				running = false
			end)
		end,
	}
	return self
end

function Kit.screen(name: string, order: number): (ScreenGui, Frame)
	local gui = make("ScreenGui", { Name = name, DisplayOrder = order, IgnoreGuiInset = true, ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
	-- Everything is authored at 1280x720 and scaled as one; phones get a floor so touch targets stay thumb-sized.
	local root = make("Frame", { Name = "Root", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = gui })
	local scale = make("UIScale", { Parent = root })
	local function fit()
		local v = workspace.CurrentCamera.ViewportSize
		local s = math.clamp(math.min(v.X / 1280, v.Y / 720), 0.66, 1.9)
		scale.Scale = s
		root.Size = UDim2.fromScale(1 / s, 1 / s)
	end
	fit()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return gui, root
end
Kit.short = Util.short
return Kit
