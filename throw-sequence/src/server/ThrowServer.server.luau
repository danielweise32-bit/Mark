-- Everything that must not be left to the player's own computer: what a throw brings, cash,
-- upgrades, rebirths, saving, and who has which plot on the plaza.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local shared = ReplicatedStorage:WaitForChild("ThrowSequence")
local Rules = require(shared:WaitForChild("Rules"))
local HubLayout = require(shared:WaitForChild("HubLayout"))
local Store = require(script.Parent:WaitForChild("Store"))

local AUTOSAVE = 60
local rng = Random.new()

---------------------------------------------------------------- remotes and the plaza floor
local remotes = Instance.new("Folder")
remotes.Name = "ThrowRemotes"
local throwRemote = Instance.new("RemoteFunction")
throwRemote.Name = "Throw"
throwRemote.Parent = remotes
local actRemote = Instance.new("RemoteFunction")
actRemote.Name = "Act"
actRemote.Parent = remotes
local stateRemote = Instance.new("RemoteEvent")
stateRemote.Name = "State"
stateRemote.Parent = remotes

HubLayout.solids(Workspace)

---------------------------------------------------------------- live players
local records: { [any]: any } = {}
local plots: { [number]: any } = {}

local function settle(rec: any)
	local now = os.clock()
	Rules.addCash(rec.s, rec.rate * (now - rec.at))
	rec.at = now
end
local function view(rec: any): any
	local s = rec.s
	return {
		cash = s.cash,
		rate = rec.rate,
		strength = s.strength,
		carrots = s.carrots,
		bought = s.bought,
		rebirths = s.rebirths,
		arm = s.arm,
		luck = s.luck,
		pens = s.pens,
		throws = s.throws,
		counts = s.counts,
		found = s.found,
		saving = rec.saving,
	}
end
local function rarest(s: any): string
	local top = 0
	for id in s.found do
		top = math.max(top, Rules.byId[id].odds)
	end
	return if top > 0 then "1 in " .. Rules.short(top) else "-"
end
-- After any change to creatures or multipliers.
local function refresh(player: any, rec: any)
	rec.rate = Rules.income(rec.s)
	player:SetAttribute("Pens", table.concat(Rules.best(rec.s), ","))
	player:SetAttribute("Income", rec.rate)
	rec.board.Rarest.Value = rarest(rec.s)
	rec.board.Rebirths.Value = rec.s.rebirths
end
local function push(player: any, rec: any)
	rec.board.Cash.Value = Rules.money(rec.s.cash)
	stateRemote:FireClient(player, view(rec))
end

local function board(player: any): any
	local folder = Instance.new("Folder")
	folder.Name = "leaderstats"
	local cash = Instance.new("StringValue")
	cash.Name = "Cash"
	cash.Value = "$0"
	cash.Parent = folder
	local rare = Instance.new("StringValue")
	rare.Name = "Rarest"
	rare.Value = "-"
	rare.Parent = folder
	local re = Instance.new("IntValue")
	re.Name = "Rebirths"
	re.Parent = folder
	folder.Parent = player
	return { Cash = cash, Rarest = rare, Rebirths = re }
end

local function snapshot(rec: any): any
	settle(rec)
	local copy = table.clone(rec.s)
	copy.counts = table.clone(rec.s.counts)
	copy.found = table.clone(rec.s.found)
	copy.last = os.time()
	return copy
end

local function join(player: any)
	if records[player] then
		return
	end
	local rec: any = { ready = false, saving = false, rate = 0, at = os.clock(), lastThrow = -100, lastAct = -100, s = Rules.clean(nil), board = board(player) }
	records[player] = rec
	for i = 1, #HubLayout.PLOTS do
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
	rec.at = os.clock()
	rec.savedAt = os.clock()
	refresh(player, rec)
	-- half of what the pens would have earned while away
	if rec.s.last > 0 then
		local away = math.clamp(os.time() - rec.s.last, 0, Rules.OFFLINE_HOURS * 3600)
		local earned = rec.rate * away * Rules.OFFLINE_SHARE
		if away >= 60 and earned >= 1 then
			Rules.addCash(rec.s, earned)
			rec.away = earned
		end
	end
	rec.board.Cash.Value = Rules.money(rec.s.cash)
	rec.ready = true
end

local writing = 0 -- final saves under way
local function leave(player: any)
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
		local ok = pcall(Store.save, player.UserId, snapshot(rec), true)
		writing -= 1
		if not ok then
			warn("[Throw] The last save of " .. player.Name .. " failed")
		end
	end
end

---------------------------------------------------------------- a throw
throwRemote.OnServerInvoke = function(player: any, power: any, boost: any): any
	local rec = records[player]
	if not rec or not rec.ready then
		return nil
	end
	-- the meter is read on the player's screen, so all that can be checked is its range
	if type(power) ~= "number" or power ~= power then
		return nil
	end
	local now = os.clock()
	if now - rec.lastThrow < Rules.THROW_GAP then
		return nil
	end
	rec.lastThrow = now
	settle(rec)
	local s = rec.s
	power = Rules.snap(math.clamp(math.floor(power), 0, 20))
	local boosted = boost == true and s.carrots > 0
	if boosted then
		s.carrots -= 1
	end
	local luck = Rules.luck(s, power, boosted)
	local reach = Rules.reach(s.strength, power)
	local creature = Rules.roll(luck, rng:NextNumber())
	local variant = Rules.rollVariant(rng:NextNumber())
	local key = Rules.key(creature.id, variant.id)
	local fresh = not s.found[creature.id]
	s.counts[key] = (s.counts[key] or 0) + 1
	s.found[creature.id] = true
	local gain = Rules.gain(s, power)
	s.strength += gain
	s.throws += 1
	local carrot = s.throws % Rules.CARROT_EVERY == 0 and s.carrots < Rules.CARROT_MAX
	if carrot then
		s.carrots += 1
	end
	refresh(player, rec)
	push(player, rec)
	return { id = creature.id, variant = variant.id, luck = luck, reach = reach, gain = gain, boosted = boosted, fresh = fresh, carrot = carrot }
end

---------------------------------------------------------------- everything else a player can ask for
local ACTIONS: { [string]: any } = {}
function ACTIONS.sell(s: any): (boolean, any)
	local left, n, cash = Rules.spares(s)
	if n == 0 then
		return false, "Nothing to sell"
	end
	for key, k in left do
		s.counts[key] -= k
		if s.counts[key] <= 0 then
			s.counts[key] = nil
		end
	end
	Rules.addCash(s, cash)
	return true, "Sold " .. n .. " for " .. Rules.money(cash)
end
function ACTIONS.rebirth(s: any): (boolean, any)
	local price = Rules.rebirthPrice(s)
	if s.rebirths >= Rules.REBIRTH_MAX then
		return false, "Highest rebirth reached"
	end
	if s.cash < price then
		return false, "Not enough cash"
	end
	s.rebirths += 1
	s.cash, s.strength, s.arm, s.luck, s.bought = 0, Rules.START_STRENGTH, 0, 0, 0
	s.carrots = math.min(Rules.CARROT_MAX, s.carrots + 1)
	return true, "Rebirth " .. s.rebirths .. "!"
end
for _, what in { "arm", "luck", "pens", "carrot" } do
	ACTIONS[what] = function(s: any): (boolean, any)
		if Rules.maxed(s, what) then
			return false, "Already at maximum"
		end
		local price = Rules.price(s, what)
		if s.cash < price then
			return false, "Not enough cash"
		end
		s.cash -= price
		if what == "carrot" then
			s.carrots += 1
			s.bought += 1
		else
			s[what] += 1
		end
		return true, nil
	end
end

actRemote.OnServerInvoke = function(player: any, what: any): (any, any)
	local rec = records[player]
	if what == "hello" then
		-- the first call: wait until the save has arrived
		while player.Parent and not (rec and rec.ready) do
			task.wait(0.1)
			rec = records[player]
		end
		if not rec then
			return nil
		end
		settle(rec)
		local away = rec.away
		rec.away = nil
		return view(rec), away
	end
	local act = if type(what) == "string" then ACTIONS[what] else nil
	if not act or not rec or not rec.ready then
		return false, nil
	end
	local now = os.clock()
	if now - rec.lastAct < 0.1 then
		return false, nil
	end
	rec.lastAct = now
	settle(rec)
	local ok, message = act(rec.s)
	if ok then
		refresh(player, rec)
		push(player, rec)
	end
	return ok, message
end

remotes.Parent = ReplicatedStorage

---------------------------------------------------------------- coming, going and saving
Players.PlayerAdded:Connect(join)
Players.PlayerRemoving:Connect(leave)
for _, player in Players:GetPlayers() do
	task.spawn(join, player)
end

task.spawn(function()
	while true do
		task.wait(5)
		for player, rec in table.clone(records) do
			if rec.ready then
				settle(rec)
				rec.board.Cash.Value = Rules.money(rec.s.cash)
				if rec.saving and os.clock() - rec.savedAt > AUTOSAVE then
					rec.savedAt = os.clock()
					task.spawn(function()
						if Store.save(player.UserId, snapshot(rec), false) == "lost" then
							rec.saving = false -- another server owns this save now; leave it alone
						end
					end)
				end
			end
		end
	end
end)

game:BindToClose(function()
	for player in table.clone(records) do
		task.spawn(leave, player)
	end
	local start = os.clock()
	while writing > 0 and os.clock() - start < 25 do
		task.wait(0.1)
	end
end)
