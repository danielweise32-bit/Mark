-- On screen while the food flies: the luck it has gathered, the world it is over, how far it is.
local shared = game:GetService("ReplicatedStorage"):WaitForChild("ThrowGame")
local Ui = require(shared:WaitForChild("Ui"))
local Bus = require(shared:WaitForChild("Bus"))
local Zones = require(shared:WaitForChild("Zones"))
local Rules = require(shared:WaitForChild("Rules"))
local Pieces = require(script.Parent:WaitForChild("Pieces"))
local hex = Color3.fromHex

local Flight: any = {}

function Flight.start(playerGui: any, touch: boolean)
	local L = Ui.layer(playerGui, "ThrowFlight", 13)
	Flight.layer = L
	local g = L:group(0.5, 0, 1)
	Flight.panel = L:frame(g, { name = "Tint", x = 392, y = -50, w = 498, h = 175, r = 42, gradient = { hex("BFE2F6"), hex("DCE6C4") }, transparency = 0.66, z = 1 })
	L:frame(g, { name = "Strip", x = 256, y = 129, w = 768, h = 52, color = Color3.new(1, 1, 1), z = 2, gradientRotation = 0, gradient = { hex("14283C"), hex("14283C") }, gradientAlpha = { { 0, 1 }, { 0.1, 0.72 }, { 0.26, 0.5 }, { 0.74, 0.5 }, { 0.9, 0.72 }, { 1, 1 } } })
	Flight.number = L:title(g, { name = "Multiplier", text = "1.00X", fit = "42.38X", width = 192, cx = 640, cy = 50, stroke = 5, drop = 2, z = 4, gradient = { hex("FFFFF4"), hex("EDE39E") } })
	L:title(g, { name = "Luck", text = "LUCK", width = 61, cx = 640, cy = 94, stroke = 3.4, drop = 1, z = 4 })
	Flight.area = L:title(g, { name = "Area", text = "Forest", fit = "Shadow Realm", width = 270, cx = 640, cy = 154, align = "left", stroke = 3, strokeColor = hex("1B2430"), drop = 0.6, z = 4, w = 600 })
	Flight.symbol = L:text(g, { name = "Symbol", text = "🌱", size = 50, w = 90, cx = 800, cy = 154, z = 5 })
	Flight.symbol.inst.TextColor3 = Color3.new(1, 1, 1)
	Flight.metres = L:title(g, { name = "Metres", text = "0 m", size = 34, w = 400, cx = 640, cy = 205, stroke = 4, drop = 1, z = 4 })
	-- the way back is always open
	Flight.back = Pieces.button(L, L:group(0, 0.5, 2), { x = 40, y = 330, w = 132, h = 58, pal = Pieces.RED, name = "Back", text = "BACK", size = 28, on = function()
		Pieces.click()
		Bus.fire("back")
	end })
	L.gui.Enabled = false
	Flight.panelSize, Flight.panelPos = Flight.panel.inst.Size, Flight.panel.inst.Position
	L.onLayout = function()
		Flight.panelSize, Flight.panelPos = Flight.panel.inst.Size, Flight.panel.inst.Position
	end
	Bus.on("fly", function(F: any)
		Flight.now, Flight.idx, Flight.since, Flight.jump = F, nil, 9, 9
	end)
	Bus.on("took", function(kind: string)
		if kind ~= "coin" then
			Flight.jump = 0
		end
	end)
end

function Flight.step(dt: number)
	local F = Flight.now
	local on = F ~= nil and Bus.mode == "fly"
	if Flight.layer.gui.Enabled ~= on then
		Flight.layer.gui.Enabled = on
	end
	if not on then
		return
	end
	Flight.since += dt
	Flight.jump += dt
	local p = F.body.p
	local far = math.max(0, -p.Z)
	local idx = math.max(Rules.worldAt(far), Flight.idx or 1)
	if idx ~= Flight.idx then
		Flight.idx, Flight.since = idx, 0
		local zone = Zones[idx]
		Flight.area:setText(zone.name)
		Flight.area.face.inst.TextColor3 = zone.labelColor
		local dark, edge = zone.labelColor:Lerp(Color3.new(), 0.62), zone.labelColor:Lerp(Color3.new(), 0.72)
		Flight.area.edge.inst.TextColor3 = dark
		Flight.area.face.stroke.Color = edge
		Flight.area.edge.stroke.Color = edge
		Flight.symbol:setText(zone.symbol)
		Flight.width = Ui.unitWidth(zone.name) * Flight.area.size
		local x = 640 - (Flight.width + 62) / 2
		Flight.area:move(x, 154)
		Flight.symbol:move(x + Flight.width + 38, 154)
	end
	Flight.symbol:setTextSize(50 * (0.62 + 0.38 * math.min(1, Flight.since / 0.2)))
	local luck = Rules.flightLuck(far) * F.q.luck * (1 + 0.5 * F.clovers) * (if F.got.lucky then 100 else 1)
	Flight.number:setText(if luck < 1000 then string.format("%.2fX", luck) else Rules.short(luck) .. "X")
	Flight.metres:setText(Rules.metres(far))
	-- it jumps wider when a new world begins or something is caught, slightly tilted
	local pop = math.max(0, 1 - Flight.since / 0.18, 0.7 * (1 - Flight.jump / 0.2))
	pop *= pop
	local side = if idx % 2 == 0 then 1 else -1
	Flight.number:setSize(Flight.number.size * (1 + 0.12 * pop) * (if luck >= 1000 then 0.9 else 1))
	Flight.number:setRotation(side * 3 * pop)
	local size, pos = Flight.panelSize, Flight.panelPos
	local grown = size.X.Offset * 0.24 * pop
	Flight.panel.inst.Size = UDim2.new(0, size.X.Offset + grown, 0, size.Y.Offset)
	Flight.panel.inst.Position = UDim2.new(0, pos.X.Offset - grown / 2, 0, pos.Y.Offset)
	Flight.panel.inst.Rotation = side * 2.4 * pop
	-- fresh from the hand it shines in every colour, then it calms down
	local early = math.max(0, 1 - F.clock / 1.2)
	local hue = (F.clock * 1.6) % 1
	Flight.panel.gradient.Color = ColorSequence.new(hex("BFE2F6"):Lerp(Color3.fromHSV(hue, 0.62, 1), early), hex("DCE6C4"):Lerp(Color3.fromHSV((hue + 0.17) % 1, 0.66, 1), early))
	Flight.panel.inst.BackgroundTransparency = 0.68 - 0.24 * early
end

return Flight
