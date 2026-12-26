--!strict
-- Client mirror of the profile the server owns. Read-only: nothing here can change progress.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared.Net)
local State = { data = nil :: any, persistent = true }
local listeners: { [string]: { (any) -> () } } = {}
local DEFAULTS: { [string]: any } = { quality = 2, reduced = false, shake = true, invert = false, holdScope = false, sfx = 0.8, ambience = 0.6, sens = 1 }

local function emit(key: string)
	for _, fn in listeners[key] or {} do task.spawn(fn, State.data) end
end
function State.on(key: string, fn: (any) -> ())
	local l = listeners[key] or {}
	table.insert(l, fn)
	listeners[key] = l
	if State.data then task.spawn(fn, State.data) end
end
function State.setting(key: string): any
	local v = State.data and State.data.settings[key]
	if v == nil then return DEFAULTS[key] end
	return v
end
function State.setSetting(key: string, value: any)
	if State.data then State.data.settings[key] = value end
	Net.get("Setting"):FireServer(key, value)
	emit("settings")
end
function State.count(key: string): number
	local n = 0
	if State.data then for _ in State.data[key] do n += 1 end end
	return n
end
function State.start()
	Net.get("State").OnClientEvent:Connect(function(msg)
		if msg.full then
			State.data = msg.full
			State.persistent = msg.persistent
			for key in listeners do emit(key) end
			return
		end
		if not State.data then return end
		local touched = {}
		for _, p in msg.patch do
			if p.k2 then State.data[p.k1][p.k2] = p.v else State.data[p.k1] = p.v end
			touched[p.k1] = true
		end
		for key in touched do emit(key) end
	end)
end
return State
