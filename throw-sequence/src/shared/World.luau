-- Assembles the static scene.
local Config = require(script.Parent.Config)
local Kit = require(script.Parent.Kit)
local Trench = require(script.Parent.Trench)
local Props = require(script.Parent.Props)
local Zones = require(script.Parent.Zones)
local hex = Color3.fromHex
local V = Vector3.new

local World = {}
World.__index = World

local function forest(root: any, touch: boolean)
	local f = Kit.folder("Forest", root)
	local pal = Zones[1].pal
	-- the walls end with the platform, just behind the camera
	Trench.section(f, 12, 0, pal, 4, { plain = true })
	Trench.section(f, 0, -52, pal, 4, { plain = true })
	local pal2 = table.clone(pal)
	pal2.floor = { hex("48DA2D"), hex("5CDF38") }
	Trench.section(f, -52, -100, pal2, 4, { plain = true })
	local pal3 = table.clone(pal)
	pal3.floor = { hex("26D84C"), hex("30E05A") }
	Trench.section(f, -100, -144, pal3, 4, { plain = true })
	-- white lane lines
	for _, z in { -49.9, -98 } do
		Kit.box(f, Config.LEFT_X, Config.FLOOR_Y, z + 0.35, Config.RIGHT_X, Config.FLOOR_Y + 0.14, z - 0.35, hex("F4F8EA"))
	end
	Trench.platform(f)
	if touch then
		Trench.relief(f, pal, 12, Config.RELIEF_TOUCH, Config.RELIEF_TOUCH)
	else
		Trench.relief(f, pal, 12, Config.RELIEF_LEFT, Config.RELIEF_RIGHT)
	end

	-- props, placed where the reference shows them
	Props.oak(f, V(17, -15, -133), 1.0, hex("35B41E"))
	Props.stump(f, V(27.4, -15, -66), 0.74)
	Props.rock(f, V(27.4, -15, -127), 0.98, hex("8AA6CF"))
	local g1, g2 = hex("7FE31F"), hex("53D010")
	Props.mound(f, 17.2, -84, 27.4, -92, -15, 4.8, g1, g2, true)
	Props.mound(f, 15.2, -86, 17.2, -91, -15, 3, g1, g2, true)
	Props.mound(f, 27.4, -86, 31, -93, -15, 2.8, g1, g2, true)
	Props.mound(f, 24.4, -27, 34, -33.6, -15, 4, hex("A6DE2A"), hex("55D80C"), true)
	Props.mound(f, 21.3, -25.6, 24.4, -31.2, -15, 4, hex("A6DE2A"), hex("55D80C"), true)
	Props.grassTuft(f, V(13.8, -15, -40), 1.1, hex("5FD322"))
	Props.oak(f, V(-27, -15, -108), 1.0, hex("3DBE1E"), hex("A0542E"))
	Props.mound(f, -36, -72, -24, -82, -15, 6, hex("6FE024"), hex("35BE12"), true)
	Props.mound(f, -38, -92, -28, -104, -15, 10, hex("6FE024"), hex("2FB80E"), true)
	-- ledge
	Props.bushTree(f, V(-39.6, 25, -87), 0.88, hex("7CDC1E"), nil, true)
	Props.bushTree(f, V(48, 25, -96), 1.0, hex("9ED82A"))
	Props.mound(f, 44, -60, 58, -72, 25, 8, hex("8CDC26"), hex("7CCB1E"), false)
	Props.oak(f, V(-70, 65, -78), 1.0, hex("8FDB1E"), hex("A34D33"))
	Props.oak(f, V(70, 65, -58), 1.1, hex("B8C83A"), hex("A34D33"))
	return f
end

-- Builds the opening at once; World:build() adds the rest over later frames.
function World.new(parent: any, touch: boolean)
	local self = setmetatable({ root = Kit.folder("ThrowWorld", parent), ready = false, touch = touch }, World)
	forest(self.root, touch)
	return self
end

function World:build()
	-- hand the frame back whenever this one has had its share of work
	local started = os.clock()
	local function yield()
		if os.clock() - started > (if self.hurry then Config.BUILD_HURRY else Config.BUILD_BUDGET) then
			task.wait()
			started = os.clock()
		end
	end
	local touch = self.touch
	local ZoneProps = require(script.Parent.ZoneProps)
	ZoneProps.detail = if touch then 0.5 else 1
	for i = 2, #Zones do
		local z = Zones[i]
		local f = Kit.folder(z.name, self.root)
		if ZoneProps.custom[z.name] then
			ZoneProps.custom[z.name](f, z, yield)
		else
			-- long areas go up in stretches; each keeps the check pattern in step
			local c = if touch then math.max(12, z.check) else z.check
			Trench.section(f, z.from, z.to, z.pal, c, { bands = z.bands, glow = z.name == "Hell", planks = ZoneProps.planked[z.name] })
			yield()
			if ZoneProps[z.name] then
				ZoneProps[z.name](f, z, yield)
			end
		end
		yield()
	end
	require(script.Parent.Plaza)(self.root, yield)
	yield()
	local Kingdom = require(script.Parent.Kingdom)
	self.kingdom = Kit.folder("KingdomModel", self.root)
	Kingdom.model(self.kingdom, Config.MODEL_ORIGIN, Config.MODEL_SCALE, yield)
	yield()
	self.aurochs = require(script.Parent.Aurochs).new(self.root, Config.MODEL_ORIGIN, Config.MODEL_SCALE)
	-- far parts first, so the fade rolls in from the distance
	local eye = (Config.MODEL_ORIGIN * CFrame.new(V(-3255, 1811, -1072) * Config.MODEL_SCALE)).Position
	self.fadeParts = {}
	for i, p in self.kingdom:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(self.fadeParts, { part = p, color = p.Color, d = (p.Position - eye).Magnitude })
		end
		if i % 400 == 0 then
			yield()
		end
	end
	table.sort(self.fadeParts, function(a, b)
		return a.d > b.d
	end)
	self.fadeStep, self.fadeAt = 0, 0
	self.ready = true
end

function World:eclipseCFrame(): CFrame
	local k = Config.MODEL_SCALE
	return Config.MODEL_ORIGIN * CFrame.new(0, 370 * k, -399 * k)
end
function World:showAurochs(v: boolean)
	if self.aurochs then
		self.aurochs:show(v)
	end
end

-- Recolours the model towards the sky in four passes, a slice of the parts per frame.
local PASSES = 4
local MIST = Color3.fromHex("2F76CE")
function World:fadeKingdom(amount: number)
	local n = #self.fadeParts
	local goal = math.floor(amount * PASSES * n)
	while self.fadeAt < goal do
		local q = self.fadeParts[self.fadeAt % n + 1]
		local pass = math.floor(self.fadeAt / n) + 1
		q.part.Color = q.color:Lerp(MIST, 0.86 * pass / PASSES)
		self.fadeAt += 1
	end
end
function World:resetFade()
	if self.fadeAt and self.fadeAt > 0 then
		self.fadeAt = 0
		for _, q in self.fadeParts do
			q.part.Color = q.color
		end
	end
end

return World
