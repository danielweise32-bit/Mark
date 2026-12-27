-- Painted boards: lettering on a real surface in the world.
local Kit = require(script.Parent.Kit)
local hex = Color3.fromHex
local V = Vector3.new
local INK = hex("17131C")
local Sign = {}

-- Text on the front (-Z) of a thin panel. `lines` are { text, size in studs, colour }, centred
-- and stacked. Returns the labels.
function Sign.panel(parent: any, cf: CFrame, w: number, h: number, color: Color3, lines: any): any
	local p = Kit.block(parent, cf, V(w, h, 0.2), Kit.side(color))
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Lettering"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	local k = 24
	gui.PixelsPerStud = k
	gui.LightInfluence = 0
	gui.MaxDistance = 220
	local total = 0
	for _, q in lines do
		total += q[2] * 1.12
	end
	local y = (h - total) / 2
	local out = {}
	for i, q in lines do
		local t = Instance.new("TextLabel")
		t.Name = "Line" .. i
		t.BackgroundTransparency = 1
		t.Position = UDim2.fromOffset(0, y * k)
		t.Size = UDim2.new(1, 0, 0, q[2] * 1.12 * k)
		t.Font = Enum.Font.FredokaOne
		t.TextSize = math.min(100, q[2] * k)
		t.Text = q[1]
		t.TextColor3 = q[3] or Color3.new(1, 1, 1)
		if q[4] ~= false then
			local s = Instance.new("UIStroke")
			s.Color = INK
			s.Thickness = q[2] * k * 0.09
			s.LineJoinMode = Enum.LineJoinMode.Round
			s.Parent = t
		end
		t.Parent = gui
		out[i] = t
		y += q[2] * 1.12
	end
	gui.Adornee = p
	gui.Parent = p
	return out
end

-- A board with a dark frame. `cf` is the middle of the board, front towards -Z.
function Sign.board(parent: any, cf: CFrame, w: number, h: number, color: Color3, lines: any): any
	Kit.block(parent, cf * CFrame.new(0, 0, 0.3), V(w + 0.9, h + 0.9, 0.5), Kit.side(INK))
	Kit.block(parent, cf * CFrame.new(0, 0, 0.16), V(w + 0.45, h + 0.45, 0.5), Kit.side(Kit.scale(color, 0.72)))
	return Sign.panel(parent, cf * CFrame.new(0, 0, -0.1), w, h, color, lines)
end

-- The same on two wooden posts standing on `base`.
function Sign.post(parent: any, base: CFrame, w: number, h: number, up: number, color: Color3, lines: any): any
	local wood = Kit.side(hex("8E4530"))
	for s = -1, 1, 2 do
		Kit.block(parent, base * CFrame.new(s * w * 0.36, (up + h) / 2, 0.75), V(0.9, up + h, 0.9), wood)
	end
	return Sign.board(parent, base * CFrame.new(0, up + h / 2, 0), w, h, color, lines)
end

return Sign
