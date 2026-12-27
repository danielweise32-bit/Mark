-- What the automatic player can see: the client's own state, read from its modules.
local out = {}
local shared = game:GetService("ReplicatedStorage"):WaitForChild("ThrowGame")
local Bus: any
local Rules = require(shared:WaitForChild("Rules"))
local Layout = require(shared:WaitForChild("Layout"))
local Data = require(shared:WaitForChild("Data"))
local ME = game:GetService("Players").LocalPlayer

local function json(v: any): string
	local t = typeof(v)
	if t == "table" then
		if #v > 0 then
			local o = {}
			for i, x in v do o[i] = json(x) end
			return "[" .. table.concat(o, ",") .. "]"
		end
		local o = {}
		for k, x in v do table.insert(o, string.format("%q:%s", tostring(k), json(x))) end
		return "{" .. table.concat(o, ",") .. "}"
	elseif t == "Vector3" then
		return string.format("[%.3f,%.3f,%.3f]", v.X, v.Y, v.Z)
	elseif t == "number" then
		return if v ~= v or math.abs(v) == math.huge then "null" else string.format("%.10g", v)
	elseif t == "string" then
		return string.format("%q", v)
	elseif t == "boolean" then
		return tostring(v)
	end
	return "null"
end
function out.snap(): string
	if not Bus then
		-- the module waits for the server's remotes, so it is not touched before they exist
		if not game:GetService("ReplicatedStorage"):FindFirstChild("ThrowRemotes") then
			return "{}"
		end
		Bus = require(shared.Bus)
	end
	local s = Bus.s
	local c = ME.Character
	local root = c and c:FindFirstChild("HumanoidRootPart")
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	local F = Bus.flight
	return json({
		ready = Bus.ready == true, mode = Bus.mode, aiming = Bus.aiming, window = Bus.window or false, spot = Bus.spot and Bus.spot.id or false,
		hold = Bus.hold or false, food = Bus.food or false, meter = Bus.meter or 0, lucky = Bus.lucky, save = s or false,
		trial = Bus.trial and Bus.trial.world or false, trialN = Bus.trial and Bus.trial.n or 0,
		at = root and root.Position or Vector3.new(0, 0, 0), speed = hum and hum.WalkSpeed or 0, camera = workspace.CurrentCamera.CameraType.Name,
		food_at = F and F.body and F.body.p or Vector3.new(0, 0, 0), fov = workspace.CurrentCamera.FieldOfView,
	})
end
function out.place(kind: string, i: number, k: number?): string
	local at = if kind == "spot" then Layout.spot[i].at elseif kind == "plant" then Layout.PLANTS[i][k] elseif kind == "thing" then Layout.THINGS[i][k] elseif kind == "station" then Layout.STATIONS[i] else Layout.SITES[i][kind]
	return json(at)
end
function out.power(value: number): number
	return Rules.flight(Bus.s, Bus.food, value).reach
end
-- Gives the save on the server some values, for tests that start later in the game.
function out.give(what: string, n: number)
	local Profile = R.requirerFor("server")(game:GetService("ServerScriptService").ThrowServer.Profile)
	local rec = Profile.get(ME)
	if what == "all" then
		for _, a in Data.ANIMALS do rec.s.animals[a.id] = 1 end
	elseif Data.food[what] then
		rec.s.foods[what] = n
	elseif Data.animal[what] then
		rec.s.animals[what] = n
	elseif rec.s.ups[what] then
		rec.s.ups[what] = n
	else
		rec.s[what] = n
	end
	Profile.changed(rec)
end
-- Asks the server something directly, past the interface.
function out.ask(name: string, ...: any)
	task.spawn(R.invokeAs, ME, game:GetService("ReplicatedStorage").ThrowRemotes[name], ...)
end
-- Where the food in the air would come to rest from here: held in a glide, let be, or dived.
function out.rests(y: number): number
	local F = Bus.flight
	if not F or not F.body then
		return 0
	end
	local Flight = require(shared.Flight)
	local b = table.clone(F.body)
	while not b.rest do
		Flight.step(b, 1 / 60, F.q, { x = 0, y = y }, Flight.flat)
	end
	return b.p.Z
end
function out.followers(): string
	local o = {}
	for _, f in require(ME.PlayerScripts.ThrowClient.Bodies).all[ME].pets do
		table.insert(o, f.pos or Vector3.new(0, 0, 0))
	end
	return if #o > 0 then json(o) else "[]"
end
-- The stones of a climb with how near you have to get to each.
function out.course(world: number): string
	local S = Layout.SITES[world]
	local o = {}
	if S.pyramid then
		o[1] = { S.pyramid.X, S.pyramid.Y + 25, S.pyramid.Z, 5 }
	end
	for i, q in S.course or {} do
		o[i] = { q.at.X, q.at.Y, q.at.Z, 1.6 }
	end
	return json(o)
end
return out
