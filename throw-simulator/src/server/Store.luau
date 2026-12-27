-- Player saves in a DataStore. A save carries the id of the server that is using it, so
-- somebody who hops servers never has an old copy written over a newer one.
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")

local Store = {}
Store.NAME = "ThrowSimulator_v1"
Store.STALE = 180 -- seconds after which a lock nobody refreshes is ignored
Store.TRIES = 6
Store.WAIT = 4 -- seconds between tries

local ME = if game.JobId ~= "" then game.JobId else "studio"
local store: any = nil
local opened = false

-- nil when there is no DataStore to use: an unpublished place, or Studio without API access.
local function open(): any
	if not opened then
		opened = true
		local ok, got = pcall(function()
			return DataStoreService:GetDataStore(Store.NAME)
		end)
		if ok then
			store = got
		else
			warn("[Throw] Progress is not saved: " .. tostring(got))
		end
	end
	return store
end
local function keyOf(userId: number): string
	return "p" .. userId
end

-- Returns the stored table (nil for a new player) and whether this server may save it.
function Store.load(userId: number, stillHere: () -> boolean): (any, boolean)
	local s = open()
	if not s then
		return nil, false
	end
	for try = 1, Store.TRIES do
		local free, found = false, nil
		local ok, err = pcall(function()
			s:UpdateAsync(keyOf(userId), function(old: any)
				old = if type(old) == "table" then old else {}
				local lock = old.lock
				-- on the last try the lock is taken over; the server that held it will notice
				if lock and lock.id ~= ME and os.time() - lock.t < Store.STALE and try < Store.TRIES then
					free = false
					return nil
				end
				free = true
				found = old.data
				old.lock = { id = ME, t = os.time() }
				return old
			end)
		end)
		if ok and free then
			return found, true
		end
		if not ok then
			warn("[Throw] Loading a save failed: " .. tostring(err))
			if RunService:IsStudio() then
				break -- API access is switched off; trying again will not help
			end
		end
		if not stillHere() then
			break
		end
		if try < Store.TRIES then
			task.wait(Store.WAIT)
		end
	end
	return nil, false
end

-- Writes a save. `leaving` lets go of the lock. Returns "saved", "lost" when another server has
-- taken the save over, or "failed" when the DataStore did not answer.
function Store.save(userId: number, data: any, leaving: boolean): string
	local s = open()
	if not s then
		return "failed"
	end
	for try = 1, 3 do
		local mine = false
		local ok, err = pcall(function()
			s:UpdateAsync(keyOf(userId), function(old: any)
				if type(old) == "table" and old.lock and old.lock.id ~= ME then
					mine = false
					return nil
				end
				mine = true
				return { data = data, lock = if leaving then nil else { id = ME, t = os.time() } }
			end)
		end)
		if ok then
			return if mine then "saved" else "lost"
		end
		warn("[Throw] Saving failed: " .. tostring(err))
		if try < 3 then
			task.wait(try * 2)
		end
	end
	return "failed"
end

return Store
