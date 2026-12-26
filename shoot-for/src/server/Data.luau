--!strict
-- Player profiles: session-locked DataStore saves, plus patch replication to the owning client.
-- Rules that keep progress safe:
--   * a profile that failed to load is never saved over
--   * only one server can hold a profile (lock expires if a server crashes)
--   * leaving, shutdown and autosave all go through the same UpdateAsync path
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)

local STORE = "ShootFor_Profiles_v1"
local LOCK_EXPIRY = 240
local VERSION = 1

export type Captured = { s: string, t: number, len: number, v: number, d: number, at: number }
export type Profile = {
	version: number, coins: number, earned: number, weapons: { [string]: number }, equipped: string, biomes: { [string]: boolean }, slots: number,
	inv: { [string]: Captured }, placed: { [string]: boolean }, index: { [string]: { n: number, best: number, len: number } }, nextId: number, growth: number,
	stats: { captures: number, shots: number, longest: number, biggest: number, bestStreak: number },
	daily: { day: number, p: { [string]: number }, done: { [string]: boolean } }, settings: { [string]: any },
}

local Data = {}
local profiles: { [Player]: Profile } = {}
local pending: { [Player]: { any } } = {}
local saving: { [Player]: boolean } = {}
local store: DataStore? = nil
local memory: { [string]: any } = {} -- used only when DataStores are unavailable (unpublished Studio place)
Data.persistent = false

local function template(): Profile
	return {
		version = VERSION, coins = 0, earned = 0, weapons = { RookieRifle = 1 }, equipped = "RookieRifle", biomes = { Meadow = true }, slots = Config.StartSlots,
		inv = {}, placed = {}, index = {}, nextId = 1, growth = 0,
		stats = { captures = 0, shots = 0, longest = 0, biggest = 0, bestStreak = 0 },
		daily = { day = 0, p = {}, done = {} }, settings = {},
	}
end

local function reconcile(target: any, base: any)
	for k, v in base do
		if target[k] == nil then
			target[k] = if typeof(v) == "table" then table.clone(v) else v
		elseif typeof(v) == "table" and typeof(target[k]) == "table" then
			reconcile(target[k], v)
		end
	end
end

local function key(player: Player): string return "p_" .. player.UserId end

local function transact(k: string, fn: (any) -> any): (boolean, any)
	if not store then
		local new = fn(memory[k])
		if new ~= nil then memory[k] = new end
		return true, new
	end
	local ok, result
	for attempt = 1, 4 do
		ok, result = pcall(function() return (store :: DataStore):UpdateAsync(k, fn) end)
		if ok then return true, result end
		task.wait(attempt * 1.5)
	end
	warn("[Data] DataStore request failed for", k, result)
	return false, result
end

function Data.init()
	local ok, result = pcall(function() return DataStoreService:GetDataStore(STORE) end)
	if ok then
		if RunService:IsStudio() then
			-- Studio without "Enable Studio Access to API Services" throws on first use.
			local reachable, why = pcall(function() return result:GetAsync("probe") end)
			if reachable then store = result else warn("[Data] DataStores are off in this Studio session. Progress lasts until you stop. (" .. tostring(why) .. ")") end
		else
			store = result
		end
	end
	Data.persistent = store ~= nil

	RunService.Heartbeat:Connect(function()
		for player, list in pending do
			pending[player] = nil
			if player.Parent then Net.get("State"):FireClient(player, { patch = list }) end
		end
	end)

	task.spawn(function()
		while true do
			task.wait(Config.AutosaveInterval)
			for player in profiles do task.spawn(Data.save, player, false) end
		end
	end)
	game:BindToClose(function()
		local waiting = 0
		for player in profiles do
			waiting += 1
			task.spawn(function() Data.save(player, true); waiting -= 1 end)
		end
		local t = os.clock()
		while waiting > 0 and os.clock() - t < 25 do task.wait(0.1) end
	end)
end

function Data.load(player: Player): Profile?
	local loaded: Profile? = nil
	for attempt = 1, 6 do
		local busy = false
		local ok, doc = transact(key(player), function(old)
			busy = false
			old = old or {}
			local lock = old.lock
			if lock and lock.job ~= game.JobId and os.time() - lock.t < LOCK_EXPIRY then
				busy = true
				return nil -- another server still owns this profile; change nothing
			end
			old.data = old.data or template()
			old.lock = { job = game.JobId, t = os.time() }
			return old
		end)
		if not player.Parent then
			return nil
		end
		if ok and not busy and doc then
			loaded = doc.data
			break
		end
		if not ok then break end
		task.wait(3 + attempt)
	end
	if not loaded then
		player:Kick("Your progress could not be loaded safely. Please rejoin in a minute. Nothing was lost.")
		return nil
	end
	reconcile(loaded, template())
	-- placed entries must always point at owned creatures
	for uid in loaded.placed do if not loaded.inv[uid] then loaded.placed[uid] = nil end end
	profiles[player] = loaded
	return loaded
end

function Data.save(player: Player, release: boolean): boolean
	local profile = profiles[player]
	if not profile then return false end
	while saving[player] do task.wait(0.1) end
	if release and profiles[player] == nil then return true end
	saving[player] = true
	local ok = transact(key(player), function(old)
		old = old or {}
		if old.lock and old.lock.job ~= game.JobId then return nil end -- lost the lock: never overwrite newer data
		old.data = profile
		old.lock = if release then nil else { job = game.JobId, t = os.time() }
		return old
	end)
	saving[player] = nil
	if release then profiles[player] = nil; pending[player] = nil end
	return ok
end

function Data.get(player: Player): Profile? return profiles[player] end

-- Set a value at a path (at most two keys deep) and queue it for the owner's client.
function Data.put(player: Player, value: any, k1: string, k2: string?)
	local p = profiles[player] :: any
	if not p then return end
	if k2 then p[k1][k2] = value else p[k1] = value end
	local list = pending[player]
	if not list then list = {}; pending[player] = list end
	table.insert(list, { k1 = k1, k2 = k2, v = value })
end

function Data.addCoins(player: Player, amount: number)
	local p = profiles[player]
	if not p or amount ~= amount then return end
	if amount > 0 then p.earned += amount end
	Data.put(player, math.max(0, p.coins + amount), "coins")
end

function Data.spend(player: Player, cost: number): boolean
	local p = profiles[player]
	if not p or cost < 0 or p.coins < cost then return false end
	Data.addCoins(player, -cost)
	return true
end

function Data.sendAll(player: Player)
	pending[player] = nil
	Net.get("State"):FireClient(player, { full = profiles[player], persistent = Data.persistent })
end

function Data.each(): { [Player]: Profile } return profiles end

Players.PlayerRemoving:Connect(function(player)
	task.defer(function() Data.save(player, true) end)
end)

return Data
