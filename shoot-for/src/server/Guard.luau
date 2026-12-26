--!strict
-- Every client request passes through here: argument types, finite numbers, and a token bucket
-- per player per remote. Bad or excessive calls are dropped silently.
local Players = game:GetService("Players")
local Net = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Net)
local Guard = {}
local buckets: { [Player]: { [string]: { n: number, t: number } } } = {}

local function finite(n: number): boolean return n == n and math.abs(n) < 1e7 end
Guard.is = {
	string = function(v: any) return typeof(v) == "string" and #v <= 40 end,
	number = function(v: any) return typeof(v) == "number" and finite(v) end,
	time = function(v: any) return typeof(v) == "number" and v == v and math.abs(v) < 1e11 end,
	boolean = function(v: any) return typeof(v) == "boolean" end,
	vector = function(v: any) return typeof(v) == "Vector3" and finite(v.X) and finite(v.Y) and finite(v.Z) end,
	unit = function(v: any) return typeof(v) == "Vector3" and v.Magnitude == v.Magnitude and math.abs(v.Magnitude - 1) < 0.01 end,
	any = function(v: any) return true end,
}

function Guard.on(name: string, perSecond: number, burst: number, checks: { (any) -> boolean }, fn: (Player, ...any) -> ())
	Net.get(name).OnServerEvent:Connect(function(player: Player, ...: any)
		local mine = buckets[player]
		if not mine then mine = {}; buckets[player] = mine end
		local now = os.clock()
		local b = mine[name] or { n = burst, t = now }
		b.n = math.min(burst, b.n + (now - b.t) * perSecond)
		b.t = now
		mine[name] = b
		if b.n < 1 then return end
		b.n -= 1
		local args = { ... }
		for i, check in checks do
			if not check(args[i]) then return end
		end
		fn(player, table.unpack(args, 1, #checks))
	end)
end
Players.PlayerRemoving:Connect(function(p) task.defer(function() buckets[p] = nil end) end)
return Guard
