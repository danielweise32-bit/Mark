-- What you can hold: the weight and the food in your bag. Number keys or a tap.
local UserInputService = game:GetService("UserInputService")
local shared = game:GetService("ReplicatedStorage"):WaitForChild("ThrowGame")
local Ui = require(shared:WaitForChild("Ui"))
local Bus = require(shared:WaitForChild("Bus"))
local Data = require(shared:WaitForChild("Data"))
local Rules = require(shared:WaitForChild("Rules"))
local Sounds = require(shared:WaitForChild("Sounds"))
local Pieces = require(script.Parent:WaitForChild("Pieces"))
local hex = Color3.fromHex

local Hotbar: any = {}
local KEYS = { Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four, Enum.KeyCode.Five, Enum.KeyCode.Six, Enum.KeyCode.Seven, Enum.KeyCode.Eight, Enum.KeyCode.Nine }
local PLAIN = { hex("5C6694"), hex("343A5C") }
local CHOSEN = { hex("FFE27A"), hex("F0A428") }

function Hotbar.start(playerGui: any, touch: boolean)
	Hotbar.touch = touch
	Hotbar.size, Hotbar.gap, Hotbar.most = if touch then 80 else 66, 7, if touch then 6 else 9
	local L = Ui.layer(playerGui, "ThrowHotbar", 11)
	Hotbar.layer = L
	Hotbar.group = L:group(0.5, 1, 1)
	Hotbar.name = L:title(Hotbar.group, { name = "Held", text = "", size = 20, w = 500, cx = 640, cy = 714 - Hotbar.size - 24, stroke = 3, drop = 0.6, z = 5 })
	Hotbar.slots = {}
	for i = 1, Hotbar.most do
		local root = L:frame(Hotbar.group, { name = "Slot" .. i, x = 0, y = 0, w = Hotbar.size, h = Hotbar.size, clear = true, z = 1 })
		local n = Hotbar.size
		L:frame(root, { name = "Edge", x = 0, y = 0, w = n, h = n, r = 16, color = Ui.INK, z = 1 })
		local face = L:frame(root, { name = "Face", x = 3.5, y = 3.5, w = n - 7, h = n - 7, r = 13, gradient = PLAIN, z = 2 })
		local slot: any = { root = root, face = face, pictures = {} }
		slot.count = L:text(root, { name = "Count", text = "", size = 21, w = n, cx = n - 7, cy = n - 14, align = "right", stroke = 3, z = 6 })
		if not touch then
			L:text(root, { name = "Key", text = tostring(i), size = 16, w = 30, cx = 9, cy = 14, align = "left", stroke = 2.6, z = 6, color = hex("DCE4FF") })
		end
		L:button(root, { name = "Hold" .. i, x = 0, y = 0, w = n, h = n, on = function()
			Hotbar.pick(i)
		end })
		root:show(false)
		Hotbar.slots[i] = slot
	end
	UserInputService.InputBegan:Connect(function(input: any, used: boolean)
		local i = table.find(KEYS, input.KeyCode)
		if i and not used then
			Hotbar.pick(i)
		elseif input.KeyCode == Enum.KeyCode.ButtonR1 or input.KeyCode == Enum.KeyCode.ButtonL1 then
			-- a gamepad goes along the row
			local now = 1
			for k, what in Hotbar.list or {} do
				if what == Hotbar.held() then
					now = k
				end
			end
			local n = #(Hotbar.list or {})
			if n > 0 then
				Hotbar.pick((now - 1 + (if input.KeyCode == Enum.KeyCode.ButtonR1 then 1 else -1)) % n + 1)
			end
		end
	end)
	Bus.on("hold", Hotbar.refresh)
	Bus.on("state", Hotbar.refresh)
end
function Hotbar.held(): string?
	return if Bus.hold == "weight" then "weight" else Bus.food
end
function Hotbar.pick(i: number)
	local what = Hotbar.list and Hotbar.list[i]
	if what and what ~= Hotbar.held() and (Bus.mode == "walk") then
		Sounds.play("click", 1.2)
		Bus.equip(what)
	end
end

-- The weight, the carrot, then the strongest food in the bag.
local function wanted(s: any): any
	local list = { "weight", "carrot" }
	local foods = {}
	for id in s.foods do
		table.insert(foods, id)
	end
	table.sort(foods, function(a, b)
		return Data.food[a].index > Data.food[b].index
	end)
	local n = Hotbar.most - 2
	local at = table.find(foods, Bus.food or "")
	if at and at > n then
		foods[n] = foods[at]
	end
	for i = 1, math.min(n, #foods) do
		table.insert(list, foods[i])
	end
	return list
end
function Hotbar.refresh()
	local s = Bus.s
	if not s then
		return
	end
	local L = Hotbar.layer
	local list = wanted(s)
	Hotbar.list = list
	local n = Hotbar.size
	local x0 = 640 - (#list * (n + Hotbar.gap) - Hotbar.gap) / 2
	for i, slot in Hotbar.slots do
		local what = list[i]
		slot.root:show(what ~= nil)
		if what then
			slot.root:move(x0 + (i - 1) * (n + Hotbar.gap), 714 - n - 8)
			local key = if what == "weight" then "weight" .. s.weight else what
			if slot.key ~= key then
				if slot.picture then
					slot.picture:show(false)
				end
				slot.key = key
				-- a picture once made is kept, so switching costs nothing
				local pic = slot.pictures[key]
				if not pic then
					local o = { x = 7, y = 6, w = n - 14, h = n - 16, z = 4 }
					pic = if what == "weight" then Pieces.weight(L, slot.root, s.weight, o) else Pieces.food(L, slot.root, what, o)
					slot.pictures[key] = pic
				end
				pic:show(true)
				slot.picture = pic
			end
			slot.count:setText(if what == "weight" or what == "carrot" then "" else tostring(s.foods[what] or 0))
			local on = what == Hotbar.held()
			if slot.on ~= on then
				slot.on = on
				slot.face.gradient.Color = ColorSequence.new(if on then CHOSEN[1] else PLAIN[1], if on then CHOSEN[2] else PLAIN[2])
			end
		end
	end
	local held = Hotbar.held()
	if held == "weight" then
		local w = Data.WEIGHTS[s.weight]
		Hotbar.name:setText(w.name .. "  +" .. Rules.short(Rules.gain(s, 1)) .. " STRENGTH")
	elseif held then
		Hotbar.name:setText(Data.food[held].name .. "  " .. Pieces.multiple(Rules.foodPower(s, held)) .. " POWER")
	end
end

return Hotbar
