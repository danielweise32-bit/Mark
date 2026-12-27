-- Puts the whole map up on this client, a little every frame, nearest parts first, and keeps
-- only what is near the camera on show.
local Workspace = game:GetService("Workspace")
local Config = require(script.Parent.Config)
local Kit = require(script.Parent.Kit)
local Trench = require(script.Parent.Trench)
local Props = require(script.Parent.Props)
local Zones = require(script.Parent.Zones)
local ZoneProps = require(script.Parent.ZoneProps)
local Layout = require(script.Parent.Layout)
local Data = require(script.Parent.Data)
local Rules = require(script.Parent.Rules)
local Chunks = require(script.Parent.Chunks)
local Landmarks = require(script.Parent.Landmarks)
local Lobby = require(script.Parent.Lobby)
local Sign = require(script.Parent.Sign)
local hex = Color3.fromHex
local V = Vector3.new
local L, R, FY, LEDGE = Config.LEFT_X, Config.RIGHT_X, Config.FLOOR_Y, Config.LEDGE

local World = {}
World.__index = World
World.STEPS = 32 -- pauses while the lobby and the first world go up; drives the loading bar

-- Steps over the slope that leads from the lane up to a ledge.
local function stairs(H: any, i: number, a: Color3, b: Color3)
	for _, s in Layout.STAIRS do
		local y, z = Layout.ledgeY(i), Layout.z(i, s.d1)
		Lobby.steps(H, s.x0, s.x1, Layout.z(i, s.d0), FY, z, y, a, b)
		-- the landing on two posts, with a rail at its open end
		local dark = Kit.side(Kit.scale(Zones[i].pal.floor[1], 0.72))
		Kit.box(H, s.x0, y - 1.5, z, s.x1, y, z - Layout.LANDING, a)
		Kit.box(H, s.x0, y, z - Layout.LANDING + 0.8, s.x1, y + 2.6, z - Layout.LANDING, dark)
		local x = if s.x0 < 0 then s.x1 else s.x0 + 0.8
		Kit.box(H, x - 0.8, y, z, x, y + 2.6, z - Layout.LANDING, dark)
		for _, q in { z - 0.4, z - Layout.LANDING + 1.6 } do
			Kit.box(H, x - 1.4, FY, q, x - 0.2, y - 1.5, q - 1.2, dark)
		end
	end
end

-- The first stretch is the one in the reference screenshot; pieces stand where it shows them.
local function forest(self: any, yield: any)
	local F, P = self.chunks:into("look"), self.chunks:into("props")
	local z = Zones[1]
	local pal = z.pal
	local pal2, pal3, pal4 = table.clone(pal), table.clone(pal), table.clone(pal)
	pal2.floor = { hex("48DA2D"), hex("5CDF38") }
	pal3.floor = { hex("26D84C"), hex("30E05A") }
	pal4.floor = { hex("4CD62C"), hex("62E23A") }
	-- a clearing full of autumn leaves and a sandy bank: the warm bands of the screenshot
	local leaves, bank = table.clone(pal), table.clone(pal)
	leaves.floor = { hex("E8923A"), hex("F0A848") }
	bank.floor = { hex("E6CC8C"), hex("F0DCA4") }
	for _, q in { { 12, 0, pal }, { 0, -52, pal }, { -52, -100, pal2 }, { -100, -144, pal3 }, { -144, -168, pal4 }, { -168, -196, leaves }, { -196, -216, bank }, { -216, -300, pal }, { -300, -400, pal2 } } do
		Trench.section(F, q[1], q[2], q[3], 4, { plain = true })
		yield()
	end
	-- white lane lines
	for _, at in { -49.9, -98, -216, -300 } do
		Kit.box(F, L, FY, at + 0.35, R, FY + 0.14, at - 0.35, hex("F4F8EA"))
	end
	Trench.platform(self.chunks:into("bare"))
	Trench.relief(F, pal, 12, if self.touch then Config.RELIEF_TOUCH else Config.RELIEF_LEFT, if self.touch then Config.RELIEF_TOUCH else Config.RELIEF_RIGHT)
	yield()
	Lobby.steps(self.chunks:into("hard"), L, L + 10, -28, FY, 0, 0, Kit.top(hex("DDB912")), Kit.top(hex("E38314")))

	Props.oak(P, V(17, -15, -133), 1.0, hex("35B41E"))
	Props.stump(P, V(27.4, -15, -66), 0.74)
	Props.rock(P, V(27.4, -15, -127), 0.98, hex("8AA6CF"))
	local g1, g2 = hex("7FE31F"), hex("53D010")
	Props.mound(P, 17.2, -84, 27.4, -92, -15, 4.8, g1, g2, true)
	Props.mound(P, 15.2, -86, 17.2, -91, -15, 3, g1, g2, true)
	Props.mound(P, 27.4, -86, 31, -93, -15, 2.8, g1, g2, true)
	Props.mound(P, 24.4, -27, 34, -33.6, -15, 4, hex("A6DE2A"), hex("55D80C"), true)
	Props.mound(P, 21.3, -25.6, 24.4, -31.2, -15, 4, hex("A6DE2A"), hex("55D80C"), true)
	Props.grassTuft(P, V(13.8, -15, -40), 1.1, hex("5FD322"))
	Props.oak(P, V(-27, -15, -108), 1.0, hex("3DBE1E"), hex("A0542E"))
	Props.mound(P, -36, -72, -24, -82, -15, 6, hex("6FE024"), hex("35BE12"), true)
	Props.mound(P, -38, -92, -28, -104, -15, 10, hex("6FE024"), hex("2FB80E"), true)
	Props.bushTree(P, V(-39.6, 25, -87), 0.88, hex("7CDC1E"), nil, true)
	Props.bushTree(P, V(48, 25, -96), 1.0, hex("9ED82A"))
	Props.mound(P, 44, -60, 58, -72, 25, 8, hex("8CDC26"), hex("7CCB1E"), false)
	Props.oak(P, V(-70, 65, -78), 1.0, hex("8FDB1E"), hex("A34D33"))
	Props.oak(P, V(70, 65, -58), 1.1, hex("B8C83A"), hex("A34D33"))
	yield()
	-- from there on the wood goes on in the same way
	ZoneProps.Forest(P, { from = -150, to = -400 }, yield)
	ZoneProps.ForestLedges(P, { from = -104, to = -400 }, yield)
	stairs(self.chunks:into("hard"), 1, Kit.top(hex("8FE32B")), Kit.top(hex("5CC81C")))
	Landmarks.build(self.chunks, 1, yield)
end

local function world(self: any, i: number, yield: any)
	local z = Zones[i]
	local F, P = self.chunks:into("look"), self.chunks:into("props")
	local custom = ZoneProps.custom[z.name]
	if custom then
		custom(F, z, yield)
		stairs(self.chunks:into("hard"), i, Kit.top(hex("E8DCC4")), Kit.top(hex("C8B49C")))
	else
		local c = if self.touch then 12 else z.check
		for a = z.from, z.to + 1, -100 do
			Trench.section(F, a, a - 100, z.pal, c, { bands = z.bands, glow = z.name == "Volcano", planks = ZoneProps.planked[z.name] })
			yield()
		end
		ZoneProps[z.name](P, z, yield)
		stairs(self.chunks:into("hard"), i, Kit.top(z.pal.ledge[2]), Kit.top(z.pal.ledge[1]:Lerp(Color3.new(), 0.14)))
	end
	yield()
	Landmarks.build(self.chunks, i, yield)
end

function World.new(parent: any, touch: boolean): any
	local self = setmetatable({ chunks = Chunks.new(parent, touch), touch = touch, focus = 100, built = {}, gates = {}, open = 1, progress = 0, ready = false }, World)
	ZoneProps.detail = if touch then 0.6 else 1
	self.gateRoot = Kit.folder("ThrowGates", parent)
	return self
end

-- Runs until everything stands.
function World:build()
	local started = os.clock()
	local pauses = 0
	local function yield()
		pauses += 1
		if not self.ready then
			self.progress = math.min(1, pauses / World.STEPS)
		end
		if os.clock() - started > (if self.ready then Config.BUILD_BUDGET else Config.BUILD_HURRY) then
			task.wait()
			started = os.clock()
		end
	end
	forest(self, yield)
	self.built[1] = true
	self.lobby = Lobby.build(self.chunks, yield)
	yield()
	self.progress = 1
	self.steps = pauses
	self.ready = true
	-- then the world nearest to wherever you are
	for _ = 2, #Zones do
		local best, near
		for i = 2, #Zones do
			local d = math.max(0, self.focus - Zones[i].from, Zones[i].to - self.focus)
			if not self.built[i] and (not near or d < near) then
				best, near = i, d
			end
		end
		self.busy = best
		world(self, best, yield)
		self.built[best] = true
		self:setOpen(self.open)
		yield()
	end
	self.busy = nil
	self.done = true
end

---------------------------------------------------------------- gates that are still shut
local function barrier(i: number): any
	local f = Kit.folder("Gate" .. i, nil)
	local z = Layout.z(i, 0)
	local w = Data.WORLDS[i]
	local red, white = Kit.side(hex("E8302A")), Kit.side(hex("F8F8FC"))
	local function rail(x0: number, x1: number, y: number)
		local n = math.max(2, math.floor((x1 - x0) / 4 + 0.5))
		for k = 0, n - 1 do
			Kit.box(f, x0 + (x1 - x0) * k / n, y, z + 0.6, x0 + (x1 - x0) * (k + 1) / n, y + 1.8, z - 0.6, if k % 2 == 0 then red else white)
		end
	end
	for _, y in { 2.4, 6 } do
		rail(L + 5, R - 5, FY + y)
		rail(L - Layout.ledgeDepth(i), L, Layout.ledgeY(i) + y - 1)
		rail(R, R + Layout.ledgeDepth(i), Layout.ledgeY(i) + y - 1)
	end
	for x = L + 8, R - 7, 15 do
		Kit.box(f, x, FY, z + 0.4, x + 1.2, FY + 8, z - 0.4, Kit.side(hex("3A3A48")))
	end
	local cf = CFrame.new(-2, FY + 13.4, z + 1.2) * CFrame.Angles(0, math.pi, 0)
	Sign.board(f, cf, 27, 9.4, hex("2A3048"), {
		{ w.name, if #w.name > 14 then 2.5 else 3.2, Zones[i].labelColor },
		{ "THROW " .. Rules.metres(w.reach), 2.1 },
		{ Rules.short(w.price) .. " COINS", 2.1, hex("FFD83A") },
	})
	-- keeps you out; food flies over and through
	local stop = Kit.box(f, L - LEDGE, FY, z + 1.5, R + LEDGE, 200, z - 1.5, Color3.new(), nil, 1)
	stop.Name = "Stop"
	stop.CanCollide = true
	return f
end
-- `n` worlds are open: their gates disappear.
function World:setOpen(n: number)
	self.open = n
	for i = 2, #Zones do
		if i > n and not self.gates[i] then
			self.gates[i] = barrier(i)
			self.gates[i].Parent = self.gateRoot
		elseif i <= n and self.gates[i] then
			self.gates[i]:Destroy()
			self.gates[i] = nil
		end
	end
end

---------------------------------------------------------------- every frame
function World:update(z: number, all: boolean?)
	self.focus = z
	self.chunks:update(z, if all then 1000 else 2)
end
-- Whether the place around z stands and is on show.
function World:standing(z: number): boolean
	return if z > 0 then self.ready else self.built[Layout.worldOf(V(0, 0, z))] == true
end

return World
