-- The three big leaderboards in the lobby: best throw, strength, animals, over all servers.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local shared = ReplicatedStorage:WaitForChild("ThrowGame")
local Rules = require(shared:WaitForChild("Rules"))
local Profile = require(script.Parent:WaitForChild("Profile"))

local Boards = {}
Boards.EVERY = 60
Boards.ROWS = 8
Boards.LIST = { { id = "best", store = "ThrowBest_v1" }, { id = "strength", store = "ThrowStrength_v1" }, { id = "animals", store = "ThrowAnimals_v1" } }

local folder = Instance.new("Folder")
folder.Name = "ThrowBoards"
folder.Parent = ReplicatedStorage
local stores: any = {}
local written: any = {}
local names: any = {}

local function nameOf(id: number): string
	if not names[id] then
		local p = Players:GetPlayerByUserId(id)
		local ok, got = true, p and p.Name
		if not p then
			ok, got = pcall(function()
				return Players:GetNameFromUserIdAsync(id)
			end)
		end
		if not ok or not got then
			return "Player"
		end
		names[id] = got
	end
	return names[id]
end

-- Without a DataStore the boards rank whoever is on this server.
local function here(id: string): any
	local rows = {}
	for player, rec in Profile.records do
		if rec.ready then
			table.insert(rows, { name = player.Name, value = Rules.statOf(rec.s, id) })
		end
	end
	table.sort(rows, function(a, b)
		return a.value > b.value
	end)
	return rows
end

function Boards.refresh()
	for _, q in Boards.LIST do
		if stores[q.id] == nil then
			local ok, s = pcall(function()
				return DataStoreService:GetOrderedDataStore(q.store)
			end)
			stores[q.id] = if ok then s else false
		end
		local store = stores[q.id]
		local rows
		if store then
			for player, rec in Profile.records do
				local v = math.floor(Rules.statOf(rec.s, q.id))
				local key = q.id .. player.UserId
				if rec.ready and rec.saving and v > 0 and written[key] ~= v then
					local ok = pcall(function()
						store:SetAsync("p" .. player.UserId, v)
					end)
					if ok then
						written[key] = v
					end
				end
			end
			local ok, page = pcall(function()
				return store:GetSortedAsync(false, Boards.ROWS):GetCurrentPage()
			end)
			if ok then
				rows = {}
				for i, e in page do
					local id = tonumber(string.match(e.key, "%-?%d+"))
					rows[i] = { name = if id then nameOf(id) else "Player", value = e.value }
				end
			end
		end
		rows = if rows and #rows > 0 then rows else here(q.id)
		local lines = {}
		for i = 1, math.min(Boards.ROWS, #rows) do
			lines[i] = rows[i].name .. "\t" .. (if q.id == "best" then Rules.metres(rows[i].value) else Rules.short(rows[i].value))
		end
		folder:SetAttribute(q.id, table.concat(lines, "\n"))
	end
end

return Boards
