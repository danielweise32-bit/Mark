--!nocheck
-- Plays the game through real inputs: looks with mouse deltas, clicks real buttons.
local Emu = require("./emu")
local roblox = require("@lune/roblox")
local V3, V2, Enum = roblox.Vector3, roblox.Vector2, roblox.Enum
local D = {}
function D.module(s, path)
	local o = s.player.PlayerScripts.Client
	for part in path:gmatch("[^/]+") do o = Emu.methods.FindFirstChild(o, part) end
	return s.modules[o] and s.modules[o].value
end
function D.server(name) return Emu.server.modules[Emu.game.ServerScriptService.Server[name]].value end
function D.shared(name) return Emu.server.modules[Emu.game.ReplicatedStorage.Shared[name]].value end
function D.profile(s) return D.server("Data").get(s.player) end
function D.gui(s, name) return Emu.methods.FindFirstChild(s.player.PlayerGui, name, true) end
function D.button(s, screen, name)
	local g = Emu.methods.FindFirstChild(s.player.PlayerGui, screen)
	return g and Emu.methods.FindFirstChild(g, name, true)
end
function D.click(s, screen, name)
	local b = D.button(s, screen, name)
	if not b then error("no button " .. name .. " in " .. screen) end
	Emu.click(s, b)
end
-- Pick a creature from the client's own view list.
function D.find(s, want)
	local best, score
	local eye = s.camera.CFrame.Position
	for id, v in D.module(s, "CreatureView").all() do
		if want(v) then
			local d = (v.cf.Position - eye).Magnitude
			if not best or d < score then best, score = v, d end
		end
	end
	return best
end
function D.point(v, head)
	local box = if head then v.sp.head else v.sp.hit
	return v.cf:PointToWorldSpace(box[1])
end
-- Steer the scope onto a creature with mouse movement. Returns true once the dot is on it.
function D.track(s, v, seconds, head, onFrame)
	local Aim, State = D.module(s, "Aim"), D.module(s, "State")
	local t = 0
	while t < seconds do
		local cam = s.camera
		local to = (D.point(v, head) - cam.CFrame.Position)
		local rel = cam.CFrame:VectorToObjectSpace(to.Unit)
		local ex, ey = math.atan2(rel.X, -rel.Z), math.asin(math.clamp(rel.Y, -1, 1))
		local gain = cam.FieldOfView / 70 * State.setting("sens") * 0.0042
		s.input.delta = V2.new(ex / gain, -ey / gain) * 0.55
		Emu.step(1 / 60)
		t += 1 / 60
		if onFrame then onFrame() end
		if Aim.target and Aim.target.id == v.id and t > 0.5 and math.abs(ex) + math.abs(ey) < 0.01 then return true end
	end
	return false
end
function D.scope(s, on)
	local Aim = D.module(s, "Aim")
	if Aim.scoped ~= on then Emu.mouse(s, 2) end
	Emu.run(1)
	return Aim.scoped == on
end
function D.waitReady(s)
	local Shot, Aim = D.module(s, "Shot"), D.module(s, "Aim")
	local t = 0
	while (Shot.busy or Shot.cooldown() < 1 or Aim.taken() or Aim.reloadPeek > 0) and t < 40 do Emu.step(1 / 60); t += 1 / 60 end
	Emu.run(0.7)
	return t < 40
end
return D
