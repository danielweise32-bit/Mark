-- Blocky people for the shops: classic proportions, a painted face, their own clothes.
local Kit = require(script.Parent.Kit)
local hex = Color3.fromHex
local V = Vector3.new
local Folk = {}
local function c(h: string): Color3
	return Kit.side(hex(h))
end

-- S is a Stage standing at the person's feet, looking along +z.
function Folk.draw(S: any, o: any)
	local skin, shirt, trousers = c(o.skin or "F5CD30"), c(o.shirt), c(o.trousers)
	for s = -1, 1, 2 do
		S:at(V(s * 0.52, 0, 0), 0.96, 2, 1, trousers)
		S:at(V(s * 0.52, 0, 0.1), 1, 0.4, 1.24, c("2A2A34"))
		S:block(CFrame.new(s * 1.52, 3, 0.1) * CFrame.Angles(if s > 0 and o.wave then -2.6 else -0.16, 0, s * 0.06) * CFrame.new(0, if s > 0 and o.wave then 0.9 else 0, 0), V(0.96, 2, 0.96), skin)
		S:block(CFrame.new(s * 1.52, 3.62, 0.04), V(1, 0.8, 1), shirt)
	end
	S:at(V(0, 2, 0), 2, 2, 1, shirt)
	if o.apron then
		S:box(-0.8, 1.5, 0.5, 0.8, 3.6, 0.62, c(o.apron))
	end
	if o.stripe then
		S:box(-1.02, 2.8, -0.52, 1.02, 3.2, 0.54, c(o.stripe))
	end
	S:at(V(0, 4, 0), 1.25, 1.2, 1.2, skin)
	for s = -1, 1, 2 do
		S:block(V(s * 0.28, 4.72, 0.61), V(0.16, 0.3, 0.06), c("17131C"))
		S:block(V(s * 0.3, 4.3, 0.61), V(0.12, 0.14, 0.06), c("17131C"))
	end
	S:block(V(0, 4.22, 0.61), V(0.5, 0.12, 0.06), c("17131C"))
	if o.hat == "chef" then
		S:at(V(0, 5.2, 0), 1.4, 0.4, 1.4, c("FFFFFF"))
		S:at(V(0, 5.6, 0), 1.7, 0.9, 1.7, c("F4F6FA"))
	elseif o.hat == "hard" then
		S:at(V(0, 5.1, 0.14), 1.7, 0.16, 1.9, c("F0A81C"))
		S:at(V(0, 5.2, 0), 1.4, 0.6, 1.4, c("FFC428"))
		S:box(-0.14, 5.3, -0.74, 0.14, 5.94, 0.74, c("FFE07A"))
	elseif o.hat == "straw" then
		S:at(V(0, 5.1, 0), 2.6, 0.16, 2.6, c("E8C45C"))
		S:at(V(0, 5.2, 0), 1.4, 0.6, 1.4, c("F0D27A"))
		S:at(V(0, 5.2, 0), 1.46, 0.2, 1.46, c("D83C3C"))
	elseif o.hat == "band" then
		S:at(V(0, 4.8, 0), 1.32, 0.24, 1.28, c("E8302A"))
		S:at(V(0, 5.2, -0.1), 1.2, 0.3, 1.1, c("3A2418"))
	elseif o.hat == "wizard" then
		S:at(V(0, 5.1, 0), 2.4, 0.16, 2.4, c("5A2AC8"))
		for i = 0, 3 do
			S:at(V(0, 5.2 + i * 0.5, -0.06 * i), 1.4 - i * 0.32, 0.5, 1.4 - i * 0.32, c(if i == 0 then "F4C430" else "6A3AE0"))
		end
	end
end

return Folk
