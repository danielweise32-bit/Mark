-- Animals that are not following anybody: those in the players' pens, the champions that wait at
-- the challenges, and the wild ones that roam each world. Also fills the boards in the lobby.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local shared = ReplicatedStorage:WaitForChild("ThrowGame")
local Bus = require(shared:WaitForChild("Bus"))
local Data = require(shared:WaitForChild("Data"))
local Rules = require(shared:WaitForChild("Rules"))
local Layout = require(shared:WaitForChild("Layout"))
local Lobby = require(shared:WaitForChild("Lobby"))
local Beasts = require(shared:WaitForChild("Beasts"))
local Scene = require(script.Parent:WaitForChild("Scene"))
local Bodies = require(script.Parent:WaitForChild("Bodies"))
local V = Vector3.new

local Zoo: any = { pens = {}, champions = {}, wild = {}, clock = 0 }
local ROAM = 3 -- wild animals in a world

---------------------------------------------------------------- lobby: pens and boards
local function plots()
	local owner = {}
	for _, p in Players:GetPlayers() do
		local n = p:GetAttribute("Plot")
		if n then
			owner[n] = p
		end
	end
	for i, plot in Layout.PLOTS do
		local pen = Zoo.pens[i]
		if not pen then
			pen = { list = {} }
			Zoo.pens[i] = pen
		end
		local p = owner[i]
		local key = if p then p.Name .. "/" .. (p:GetAttribute("Pens") or "") .. "/" .. tostring(p:GetAttribute("Income")) else ""
		if pen.key ~= key then
			pen.key = key
			local labels = Scene.world.lobby.plots[i]
			labels[1].Text = if p then string.upper(p.DisplayName) .. "'S ANIMALS" else "EMPTY PLOT"
			labels[1].TextSize = math.min(48, 1100 / math.max(1, #labels[1].Text) * 0.72)
			local income = p and p:GetAttribute("Income") or 0
			labels[2].Text = if income > 0 then "+" .. Rules.short(income) .. " COINS EACH SECOND" else ""
			for _, q in pen.list do
				q.puppet:destroy()
			end
			table.clear(pen.list)
			if p then
				for n, q in Bodies.parse(p:GetAttribute("Pens") or "") do
					local puppet = Beasts.new(q.id, Rules.coat(q.level), nil)
					pen.list[n] = { id = q.id, puppet = puppet, k = Bodies.size(puppet, 6), at = Layout.pen(plot, n), phase = n * 1.3 }
				end
			end
		end
	end
end

---------------------------------------------------------------- out in the worlds
local function champion(i: number): any
	local id = Data.champion[i].id
	local puppet = Beasts.new(id, "normal", nil)
	local at = Layout.SITES[i].stand
	local face = CFrame.lookAt(at, V(-2, at.Y, at.Z + 30))
	return { id = id, puppet = puppet, k = Bodies.size(puppet, if i == 12 then 13 else 7.5), at = face, phase = i }
end
local function roamer(world: number, k: number): any
	local id = Data.wild[world].id
	local puppet = Beasts.new(id, "normal", nil)
	local rng = Random.new(world * 31 + k)
	local a = { id = id, world = world, puppet = puppet, k = Bodies.size(puppet, 4.6), rng = rng, phase = k * 2, yaw = 0, rest = k, up = k == ROAM }
	return a
end
local function spot(a: any): Vector3
	for _ = 1, 20 do
		local d = a.rng:NextNumber(30, 370)
		local x = if a.up then -a.rng:NextNumber(44, 62) else a.rng:NextNumber(-28, 24)
		local p = Layout.at(a.world, x, d)
		if Layout.free(p.X, p.Z, 5) then
			return p
		end
	end
	return Layout.at(a.world, -2, 200)
end
local function roam(a: any, dt: number): (CFrame, number)
	if not a.pos then
		a.pos = spot(a)
		a.goal = a.pos
	end
	local flat = V(a.goal.X - a.pos.X, 0, a.goal.Z - a.pos.Z)
	local moving = false
	if flat.Magnitude < 1 then
		a.rest -= dt
		if a.rest <= 0 then
			a.rest = a.rng:NextNumber(1.5, 5)
			local far = spot(a)
			-- a short stroll in that direction
			local way = far - a.pos
			local to = a.pos + way * math.min(1, a.rng:NextNumber(14, 34) / math.max(1, way.Magnitude))
			if Layout.free(to.X, to.Z, 5) and Layout.free((to.X + a.pos.X) / 2, (to.Z + a.pos.Z) / 2, 5) then
				a.goal = to
			end
		end
	else
		moving = true
		a.pos += flat.Unit * math.min(flat.Magnitude, 9 * dt)
		local want = math.atan2(-flat.X, -flat.Z)
		a.yaw += ((want - a.yaw + math.pi) % (2 * math.pi) - math.pi) * math.min(1, dt * 6)
	end
	return CFrame.new(a.pos) * CFrame.Angles(0, a.yaw, 0), if moving then 1 else 0
end

local function idle(q: any, cf: CFrame, moving: number, parts: any, cfs: any)
	local t = Zoo.clock + q.phase
	local float = Bodies.FLIES[q.id]
	local hop = if float then float * 0.7 + 0.5 * math.sin(t * 2) elseif moving > 0 then math.abs(math.sin(t * 7)) * 1 else math.max(0, math.sin(t * 1.1) - 0.9) * 8 * math.abs(math.sin(t * 9))
	q.puppet:place(cf * CFrame.new(0, hop, 0) * CFrame.Angles(0, if moving > 0 then 0 else 0.22 * math.sin(t * 0.8), 0), q.k, parts, cfs)
end
local function visible(q: any, p: Vector3, reach: number): boolean
	local on = Scene.near(p, reach)
	q.puppet:show(if on then Scene.root else nil)
	return on
end

function Zoo.step(dt: number)
	if not Bus.ready then
		return
	end
	Zoo.clock += dt
	plots()
	local parts, cfs = {}, {}
	for _, pen in Zoo.pens do
		for _, q in pen.list do
			if visible(q, q.at.Position, 230) then
				idle(q, q.at, 0, parts, cfs)
			end
		end
	end
	local z = Workspace.CurrentCamera.CFrame.Z
	for i = 1, #Data.WORLDS do
		local mid = Layout.z(i, 200)
		if math.abs(z - mid) < 460 then
			if not Zoo.champions[i] then
				Zoo.champions[i] = champion(i)
			elseif not Zoo.wild[i] then
				Zoo.wild[i] = {}
				for k = 1, ROAM do
					Zoo.wild[i][k] = roamer(i, k)
				end
			end
		end
		local c = Zoo.champions[i]
		if c and visible(c, c.at.Position, 330) then
			idle(c, c.at, 0, parts, cfs)
		end
		for _, a in Zoo.wild[i] or {} do
			if not a.pos or visible(a, a.pos, 240) then
				local cf, moving = roam(a, dt)
				idle(a, cf, moving, parts, cfs)
			end
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function Zoo.start()
	local boards = ReplicatedStorage:WaitForChild("ThrowBoards")
	local function fill()
		if Scene.world.lobby then
			Lobby.leaders(Scene.world.lobby)
		end
	end
	for _, key in { "best", "strength", "animals" } do
		boards:GetAttributeChangedSignal(key):Connect(fill)
	end
	while not Bus.ready do
		task.wait(0.1)
	end
	fill()
end

return Zoo
