-- What the scripts of one client share: the latest save, what the player is doing, messages
-- between the scripts, and calls to the server. Modules are loaded once per client, so the
-- scripts in StarterPlayerScripts and those in StarterGui see the same table.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local remotes = ReplicatedStorage:WaitForChild("ThrowRemotes")

local Bus: any = {
	progress = 0, -- how much of the map stands
	ready = false, -- the lobby and the first world stand
	s = nil, -- the save as the server last sent it
	info = nil, -- { saving, income, now, hold }
	mode = "walk", -- "walk", "throw" (winding up), "fly" or "result"
	aiming = false, -- the power meter is on screen
	window = nil, -- name of the open window
	spot = nil, -- the place whose button is showing
	lucky = false, -- the next throw spends a rainbow carrot
	trial = nil, -- the running challenge: { world, ends, n }
}
local listeners: { [string]: any } = {}

function Bus.on(name: string, f: any)
	listeners[name] = listeners[name] or {}
	table.insert(listeners[name], f)
end
function Bus.fire(name: string, ...: any)
	for _, f in listeners[name] or {} do
		task.spawn(f, ...)
	end
end
-- A question to the server; nil when it did not get through.
function Bus.ask(name: string, ...: any): any
	local args = table.pack(...)
	local ok, got = pcall(function()
		return remotes:WaitForChild(name):InvokeServer(table.unpack(args, 1, args.n))
	end)
	return if ok then got else nil
end
function Bus.tell(name: string, ...: any)
	remotes:WaitForChild(name):FireServer(...)
end
function Bus.hear(name: string, f: any)
	remotes:WaitForChild(name).OnClientEvent:Connect(f)
end
-- A short message on screen: "good", "bad", "plain".
function Bus.say(text: string, tone: string?)
	Bus.fire("say", text, tone or "plain")
end
-- The server's clock, for chests.
function Bus.now(): number
	return if Bus.info then Bus.info.now + (os.clock() - Bus.heard) else os.time()
end

Bus.hear("State", function(s: any, info: any)
	local old, before = Bus.s, Bus.info
	Bus.s, Bus.info, Bus.heard = s, info, os.clock()
	if s.lucky < 1 then
		Bus.lucky = false
	end
	Bus.fire("state", s, info, old, before)
end)
Bus.hear("Notice", function(text: string, tone: string)
	Bus.say(text, tone)
end)

return Bus
