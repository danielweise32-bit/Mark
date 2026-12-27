-- The players on this server: their saves, what other players may see of them, and the
-- messages that keep their screens up to date.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage:WaitForChild("ThrowGame")
local Data = require(shared:WaitForChild("Data"))
local Rules = require(shared:WaitForChild("Rules"))
local Layout = require(shared:WaitForChild("Layout"))
local Store = require(script.Parent:WaitForChild("Store"))
local Remotes = require(script.Parent:WaitForChild("Remotes"))

local Profile = {}
Profile.records = {}
local records = Profile.records
local plots: { [number]: any } = {}

-- The record of a player whose save has arrived, or nil.
function Profile.get(player: any): any
	local rec = records[player]
	return if rec and rec.ready then rec else nil
end
function Profile.root(player: any): any
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart")
end
function Profile.near(player: any, p: Vector3, r: number): boolean
	local root = Profile.root(player)
	return root ~= nil and (root.Position - p).Magnitude <= r
end
function Profile.notice(player: any, text: string, tone: string?)
	Remotes.Notice:FireClient(player, text, tone or "plain")
end

---------------------------------------------------------------- what others can see
local function leaderstats(player: any): any
	local folder = Instance.new("Folder")
	folder.Name = "leaderstats"
	local out = {}
	for _, name in { "Best", "Strength", "Animals" } do
		local v = Instance.new(if name == "Strength" then "StringValue" else "IntValue")
		v.Name = name
		v.Parent = folder
		out[name] = v
	end
	folder.Parent = player
	return out
end
local function names(s: any, from: any): string
	local out = {}
	for i, id in from do
		out[i] = id .. ":" .. s.animals[id]
	end
	return table.concat(out, ",")
end

-- Call after changing a save. The player hears about it once, at the end of the frame.
function Profile.changed(rec: any)
	if rec.dirty then
		return
	end
	rec.dirty = true
	task.defer(function()
		rec.dirty = false
		Profile.push(rec)
	end)
end
function Profile.push(rec: any)
	local player, s = rec.player, rec.s
	if records[player] ~= rec or not rec.ready then
		return
	end
	rec.income = Rules.totalIncome(s)
	player:SetAttribute("Team", names(s, s.team))
	player:SetAttribute("Pens", names(s, s.show))
	player:SetAttribute("Income", rec.income)
	player:SetAttribute("Food", s.food)
	player:SetAttribute("Weight", s.weight)
	player:SetAttribute("Hold", rec.hold)
	rec.board.Best.Value = math.floor(s.best + 0.5)
	rec.board.Strength.Value = Rules.short(s.strength)
	rec.board.Animals.Value = Rules.statOf(s, "animals")
	Remotes.State:FireClient(player, s, { saving = rec.saving, income = rec.income, now = os.time(), hold = rec.hold })
end
-- Others see the arm swing when this changes.
function Profile.act(rec: any, what: string)
	rec.acts += 1
	rec.player:SetAttribute("Act", what .. ":" .. rec.acts)
end

---------------------------------------------------------------- changing a save
function Profile.earn(rec: any, coins: number)
	rec.s.coins = math.min(1e15, rec.s.coins + coins)
end
function Profile.pay(rec: any, coins: number?): boolean
	if not coins or rec.s.coins < coins then
		return false
	end
	rec.s.coins -= coins
	return true
end
-- Adds to a counter that quests and achievements look at.
function Profile.count(rec: any, stat: string, n: number?)
	rec.s.stats[stat] = math.min(1e15, rec.s.stats[stat] + (n or 1))
	if Profile.onCount then
		Profile.onCount(rec)
	end
end
-- A new animal joins, or one you have goes up a level. Returns what happened.
function Profile.animal(rec: any, id: string): any
	local s = rec.s
	local have = s.animals[id]
	if not have then
		s.animals[id] = 1
		if #s.team < Data.TEAM + s.ups.team then
			table.insert(s.team, id)
		end
		if #s.show < Data.PENS then
			table.insert(s.show, id)
		end
		return { id = id, level = 1, new = true }
	elseif have < Data.ANIMAL_LEVELS then
		s.animals[id] = have + 1
		return { id = id, level = have + 1 }
	end
	local coins = Rules.coins(Data.animal[id].world * Data.LENGTH) * 2
	Profile.earn(rec, coins)
	return { id = id, level = have, coins = coins }
end

---------------------------------------------------------------- coming and going
local function copy(rec: any): any
	local function deep(t: any): any
		local out = {}
		for k, v in t do
			out[k] = if type(v) == "table" then deep(v) else v
		end
		return out
	end
	local d = deep(rec.s)
	d.last = os.time()
	return d
end

function Profile.join(player: any)
	if records[player] then
		return
	end
	local rec: any = { player = player, ready = false, saving = false, s = Rules.clean(nil), hold = "food", acts = 0, income = 0, picked = {}, board = leaderstats(player) }
	records[player] = rec
	for i = 1, #Layout.PLOTS do
		if not plots[i] then
			plots[i] = player
			player:SetAttribute("Plot", i)
			break
		end
	end
	local data, saving = Store.load(player.UserId, function()
		return player.Parent ~= nil
	end)
	if player.Parent == nil or records[player] ~= rec then
		if saving then
			Store.save(player.UserId, data, true) -- gone again before it arrived: hand it back unchanged
		end
		return
	end
	rec.s = Rules.clean(data)
	rec.saving = saving
	rec.savedAt = os.clock()
	rec.ready = true
	if Profile.onReady then
		Profile.onReady(rec)
	end
	Profile.push(rec)
end

local writing = 0 -- final saves under way
function Profile.leave(player: any)
	local rec = records[player]
	if not rec then
		return
	end
	records[player] = nil
	for i, p in plots do
		if p == player then
			plots[i] = nil
		end
	end
	if rec.ready and rec.saving then
		writing += 1
		local ok = pcall(Store.save, player.UserId, copy(rec), true)
		writing -= 1
		if not ok then
			warn("[Throw] The last save of " .. player.Name .. " failed")
		end
	end
end

Profile.AUTOSAVE = 60
-- Runs once a second for everybody: income, and the regular save.
function Profile.tick()
	for player, rec in records do
		if rec.ready then
			if rec.income > 0 then
				Profile.earn(rec, rec.income)
				rec.quiet = (rec.quiet or 0) + 1
				if rec.quiet >= 4 then
					rec.quiet = 0
					Profile.changed(rec)
				end
			end
			if rec.saving and os.clock() - rec.savedAt > Profile.AUTOSAVE then
				rec.savedAt = os.clock()
				task.spawn(function()
					if Store.save(player.UserId, copy(rec), false) == "lost" then
						-- the same player is being played on another server
						rec.saving = false
						Profile.push(rec)
						player:Kick("Your game was opened somewhere else.")
					end
				end)
			end
		end
	end
end
function Profile.closing()
	for _, p in Players:GetPlayers() do
		task.spawn(Profile.leave, p)
	end
	local t = os.clock()
	while writing > 0 and os.clock() - t < 25 do
		task.wait(0.1)
	end
end

return Profile
