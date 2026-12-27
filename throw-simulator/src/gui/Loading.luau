-- First screen: the sky, the name of the game, and how far the map has been built.
local shared = game:GetService("ReplicatedStorage"):WaitForChild("ThrowGame")
local Ui = require(shared:WaitForChild("Ui"))
local Bus = require(shared:WaitForChild("Bus"))
local Pieces = require(script.Parent:WaitForChild("Pieces"))
local hex = Color3.fromHex
local Loading: any = {}

function Loading.start(playerGui: any)
	local L = Ui.layer(playerGui, "ThrowLoading", 60, true)
	Loading.layer = L
	-- the platform's studs run along the bottom under a plain sky
	local back = Instance.new("Frame")
	back.Name = "Sky"
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = hex("2483E4")
	back.BorderSizePixel = 0
	back.ZIndex = 0
	back.Parent = L.gui
	local low, mid = L:group(0.5, 1, 1), L:group(0.5, 0.5, 2)
	for i = -14, 29 do
		for k = 0, 1 do
			local x, y = i * 64, 586 + k * 64
			local yellow = (i + k) % 2 == 0
			L:frame(low, { name = "Tile", x = x, y = y, w = 65, h = 65, color = hex(if yellow then "E9B920" else "E38314"), z = 1 })
			for q = 0, 3 do
				L:frame(low, { name = "Stud", x = x + 7 + (q % 2) * 32, y = y + 7 + (q // 2) * 32, w = 18, h = 18, r = 3, color = hex(if yellow then "F4D43A" else "F09A34"), z = 2 })
			end
		end
	end
	L:frame(low, { name = "Edge", x = -960, y = 580, w = 3200, h = 7, color = Ui.INK, z = 3 })
	L:title(mid, { name = "GameName", text = "FOOD THROW", size = 128, w = 1200, cx = 640, cy = 196, stroke = 8, drop = 4, z = 5, gradient = { hex("FFF08A"), hex("FFC93A"), hex("FF8A2A") } })
	L:title(mid, { name = "GameKind", text = "SIMULATOR", size = 78, w = 1200, cx = 640, cy = 290, stroke = 7, drop = 3, z = 5 })
	for i, id in { "apple", "carrot", "burger", "donut", "banana" } do
		Pieces.food(L, mid, id, { x = 640 - 300 + (i - 1) * 124, y = 340, w = 104, h = 96, z = 5, yaw = 20 + i * 9 })
	end
	Loading.bar = Pieces.bar(L, mid, { x = 380, y = 468, w = 520, h = 42, z = 5, colors = { hex("8CF07A"), hex("5CCB3C") } })
	Loading.text = L:text(mid, { name = "Loading", text = "BUILDING THE WORLD 0%", size = 25, w = 600, cx = 640, cy = 489, stroke = 3.4, z = 12 })
end
function Loading.step(dt: number)
	if Loading.gone then
		return
	end
	local u = Bus.progress or 0
	Loading.u = (Loading.u or 0) + (u - (Loading.u or 0)) * math.min(1, dt * 10)
	Loading.bar:set(Loading.u)
	Loading.text:setText(if Bus.ready and not Bus.s then "LOADING YOUR SAVE" else "BUILDING THE WORLD " .. math.floor(Loading.u * 100 + 0.5) .. "%")
	if Bus.ready and Bus.s then
		Loading.gone = true
		Loading.layer:destroy()
		if not Bus.info.saving then
			Bus.say("Saving is off here: this visit will not be kept", "plain")
		end
	end
end

return Loading
