--!strict
-- Overlays for the flight camera and reveals: speed lines, letterbox, slammed type, multipliers.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Skill = require(Shared.Skill)
local Util = require(Shared.Util)
local Creatures = require(Shared.Creatures)
local State = require(script.Parent.Parent.State)
local Audio = require(script.Parent.Parent.Audio)
local Kit = require(script.Parent.Kit)
local make = Kit.make
local Cinema = { onSkip = nil :: (() -> ())? }
local root: Frame
local bars: { Frame } = {}
local lines: { { f: Frame, a: number, s: number, l: number, w: number } } = {}
local lineHost: Frame
local lineLevel = 0
local flash: Frame
local dist: TextLabel
local mults: Frame
local total: TextLabel
local tierText: TextLabel
local skip: TextButton

function Cinema.start()
	local gui, r = Kit.screen("Cinema", 20)
	root = r
	flash = make("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, ZIndex = 9, Parent = root })
	for i = 1, 2 do bars[i] = make("Frame", { BackgroundColor3 = Color3.fromRGB(10, 9, 18), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, i - 1), Position = UDim2.fromScale(0, i - 1), Size = UDim2.new(1, 0, 0, 0), Parent = root }) end
	-- anime speed lines: tapered white wedges radiating outside a clear centre
	lineHost = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Visible = false, Parent = root })
	for i = 1, 44 do
		local f = make("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Parent = lineHost })
		make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.45), NumberSequenceKeypoint.new(1, 0) }), Parent = f })
		lines[i] = { f = f, a = 0, s = math.random(), l = 0, w = 0 }
	end
	dist = Kit.label(root, "", UDim2.new(0.5, -200, 1, -150), UDim2.fromOffset(400, 60), { size = 50, stroke = 5, grad = { Color3.new(1, 1, 1), Color3.fromRGB(180, 226, 255) } })
	mults = make("Frame", { BackgroundTransparency = 1, Position = UDim2.new(1, -330, 0.24, 0), Size = UDim2.fromOffset(300, 300), Parent = root }, { make("UIListLayout", { Padding = UDim.new(0, 6), HorizontalAlignment = Enum.HorizontalAlignment.Right, SortOrder = Enum.SortOrder.LayoutOrder }) })
	total = Kit.label(root, "", UDim2.new(0.5, -300, 0, 66), UDim2.fromOffset(600, 80), { size = 60, stroke = 6, grad = Kit.YELLOW })
	tierText = Kit.label(root, "", UDim2.new(0.5, -400, 1, -128), UDim2.fromOffset(800, 80), { size = 66, stroke = 7 })
	skip = Kit.button(root, UDim2.new(1, -24, 1, -24), UDim2.fromOffset(130, 50), { colors = Kit.GREY, text = "SKIP", size = 22, anchor = Vector2.new(1, 1), zindex = 10 }, function() if Cinema.onSkip then Cinema.onSkip() end end)
	skip.Visible = false
	total.Text, dist.Text, tierText.Text = "", "", ""
	RunService.RenderStepped:Connect(function(dt)
		if lineLevel <= 0.02 then
			if lineHost.Visible then lineHost.Visible = false end
			return
		end
		lineHost.Visible = true
		local size = root.AbsoluteSize / math.max(0.01, (root:FindFirstChildOfClass("UIScale") :: UIScale).Scale)
		local R = size.Magnitude / 2
		for i, l in lines do
			l.s += dt * (5 + i % 5)
			if l.s >= 1 then
				l.s = 0
				l.a = math.random() * math.pi * 2
				l.l = R * (0.3 + math.random() * 0.4)
				l.w = 2 + math.random() * 7
			end
			local near = R * (1.02 - 0.42 * lineLevel) + l.s * R * 0.35
			local c = near + l.l / 2
			l.f.Position = UDim2.new(0.5, math.cos(l.a) * c, 0.5, math.sin(l.a) * c)
			l.f.Size = UDim2.fromOffset(l.l, l.w * (0.4 + lineLevel))
			l.f.Rotation = math.deg(l.a)
			l.f.BackgroundTransparency = 1 - math.min(1, lineLevel * 1.2) * (1 - l.s * 0.7) * 0.9
		end
	end)
	gui.Enabled = true
end

function Cinema.speed(level: number) lineLevel = if State.setting("reduced") then level * 0.25 else level end
function Cinema.bars(on: boolean) for _, b in bars do Kit.tween(b, 0.3, { Size = UDim2.new(1, 0, 0, if on then 54 else 0) }) end end
function Cinema.flash(alpha: number, time: number, color: Color3?)
	if State.setting("reduced") then alpha *= 0.35 end
	flash.BackgroundColor3 = color or Color3.new(1, 1, 1)
	flash.BackgroundTransparency = 1 - alpha
	Kit.tween(flash, time, { BackgroundTransparency = 1 })
end
function Cinema.skippable(on: boolean, fn: (() -> ())?)
	skip.Visible = on
	Cinema.onSkip = fn
end
function Cinema.distance(n: number?)
	dist.Text = if n then Util.comma(n) .. " studs" else ""
end

-- Type that arrives too big, lands with a thud, and tilts slightly out of true.
function Cinema.slam(text: string, colors: { Color3 }, size: number, y: number, hold: number, tilt: number?)
	local l = Kit.label(root, text, UDim2.new(0.5, -600, y, -80), UDim2.fromOffset(1200, 160), { size = math.min(100, size), stroke = math.min(100, size) * 0.11, grad = colors, rot = if #colors > 2 then 0 else 90 })
	l.Rotation = (tilt or 0) * 2.4
	local s = make("UIScale", { Scale = 2.6, Parent = l })
	l.TextTransparency = 0.6
	Kit.tween(s, 0.16, { Scale = 0.94 }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
	Kit.tween(l, 0.12, { TextTransparency = 0 })
	Kit.tween(l, 0.4, { Rotation = tilt or 0 }, Enum.EasingStyle.Back)
	task.delay(0.16, function() Kit.tween(s, 0.34, { Scale = 1 }, Enum.EasingStyle.Elastic) end)
	task.delay(hold, function()
		Kit.tween(s, 0.18, { Scale = 0.6 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		local st = l:FindFirstChildOfClass("UIStroke")
		if st then Kit.tween(st, 0.16, { Transparency = 1 }) end
		Kit.tween(l, 0.16, { TextTransparency = 1 })
		task.delay(0.2, function() l:Destroy() end)
	end)
end

function Cinema.multiplier(line: Skill.Line, running: number, i: number)
	local f = make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(300, 40), LayoutOrder = i, Parent = mults })
	local l = Kit.label(f, line.label .. "  x" .. string.format("%.2f", line.mult):gsub("0$", ""), UDim2.fromOffset(120, 0), UDim2.fromOffset(300, 40), { size = 27, stroke = 3.5, align = Enum.TextXAlignment.Right, color = ({ Color3.fromRGB(150, 226, 255), Color3.fromRGB(255, 214, 92), Color3.fromRGB(255, 142, 190), Color3.fromRGB(168, 255, 130), Color3.fromRGB(214, 166, 255) })[(i - 1) % 5 + 1] })
	Kit.tween(l, 0.22, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Back)
	total.Text = "SKILL x" .. string.format("%.2f", running)
	local s = total:FindFirstChildOfClass("UIScale") or make("UIScale", { Parent = total })
	s.Scale = 1.35
	Kit.tween(s, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
	Audio.play("mult", 1 + i * 0.14)
end
function Cinema.clearMultipliers()
	for _, c in mults:GetChildren() do if c:IsA("Frame") then c:Destroy() end end
	total.Text = ""
end

function Cinema.tier(tier: number?)
	local old = tierText:FindFirstChildOfClass("UIGradient")
	if old then old:Destroy() end
	if not tier then tierText.Text = ""; return end
	local t = Skill.Tiers[tier]
	tierText.Text = t.name:upper()
	Kit.gradient(t.colors, if #t.colors > 2 then 0 else 90).Parent = tierText
	local s = tierText:FindFirstChildOfClass("UIScale") or make("UIScale", { Parent = tierText })
	s.Scale = 1.5
	Kit.tween(s, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
end

-- Final result card. Compact at the side for quick shots, centred low after a reveal.
local card: Frame? = nil
function Cinema.card(cap: any, big: boolean)
	if card then card:Destroy() end
	local sp = Creatures.ById[cap.species]
	local tier = Skill.Tiers[cap.tier]
	local w, h = 400, 128
	local target = if big then UDim2.new(0.5, 0, 1, -76) else UDim2.new(1, -24, 0.3, 0)
	local anchor = if big then Vector2.new(0.5, 1) else Vector2.new(1, 0)
	local c = Kit.panel(root, target + (if big then UDim2.fromOffset(0, 240) else UDim2.fromOffset(440, 0)), UDim2.fromOffset(w, h), Kit.PANEL, 20, 4)
	c.AnchorPoint = anchor
	card = c
	local pic = Kit.panel(c, UDim2.fromOffset(12, 12), UDim2.fromOffset(104, 104), Creatures.RarityColor[sp.rarity]:Lerp(Kit.PANEL2, 0.45), 14, 3)
	Kit.portrait(pic, "Creatures", sp.id, UDim2.fromScale(0.03, 0.03), UDim2.fromScale(0.94, 0.94))
	Kit.label(c, tier.name .. " " .. sp.name, UDim2.fromOffset(128, 10), UDim2.fromOffset(260, 32), { size = if #tier.name + #sp.name > 19 then 20 else 24, stroke = 3, align = Enum.TextXAlignment.Left, grad = tier.colors, rot = if #tier.colors > 2 then 0 else 90 })
	Kit.label(c, sp.rarity .. "  |  " .. string.format("%.1f studs long", cap.len), UDim2.fromOffset(128, 42), UDim2.fromOffset(260, 22), { size = 16, stroke = 2, align = Enum.TextXAlignment.Left, color = Creatures.RarityColor[sp.rarity] })
	local parts = {}
	for _, l in cap.lines do table.insert(parts, l.label:sub(1, 1) .. l.label:sub(2):lower() .. " x" .. l.mult) end
	Kit.label(c, table.concat(parts, "   "), UDim2.fromOffset(128, 64), UDim2.fromOffset(264, 20), { size = 12, stroke = 1.6, align = Enum.TextXAlignment.Left, color = Color3.fromRGB(206, 220, 246) })
	Kit.label(c, "+" .. Kit.short(cap.bounty) .. " coins", UDim2.fromOffset(128, 88), UDim2.fromOffset(170, 28), { size = 22, stroke = 3, align = Enum.TextXAlignment.Left, grad = Kit.YELLOW })
	local badge = if cap.full then { "BAG FULL: SOLD", Kit.RED } elseif cap.isNew then { "NEW!", Kit.RED } elseif cap.isBest then { "RECORD!", Kit.PURPLE } else nil
	if badge then
		local b = Kit.label(c, badge[1] :: string, UDim2.new(1, -118, 0, -20), UDim2.fromOffset(130, 34), { size = 25, stroke = 3.5, grad = badge[2] :: any })
		b.Rotation = 8
	end
	Kit.tween(c, 0.4, { Position = target }, Enum.EasingStyle.Back)
	task.delay(if big then 3.4 else 2.8, function()
		if card == c then card = nil end
		if c.Parent then
			Kit.tween(c, 0.25, { Position = c.Position + (if big then UDim2.fromOffset(0, 260) else UDim2.fromOffset(460, 0)) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.delay(0.3, function() c:Destroy() end)
		end
	end)
end
function Cinema.note(text: string, color: Color3)
	local l = Kit.label(root, text, UDim2.new(0.5, -300, 0.62, 0), UDim2.fromOffset(600, 40), { size = 28, stroke = 3.5, color = color })
	Kit.tween(l, 0.9, { Position = UDim2.new(0.5, -300, 0.57, 0) })
	task.delay(0.7, function()
		local st = l:FindFirstChildOfClass("UIStroke")
		if st then Kit.tween(st, 0.3, { Transparency = 1 }) end
		Kit.tween(l, 0.3, { TextTransparency = 1 })
		task.delay(0.35, function() l:Destroy() end)
	end)
end
return Cinema
