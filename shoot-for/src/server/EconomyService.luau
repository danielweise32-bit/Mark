--!strict
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local World = require(Shared.World)
local Creatures = require(Shared.Creatures)
local Weapons = require(Shared.Weapons)
local Skill = require(Shared.Skill)
local Net = require(Shared.Net)
local Data = require(script.Parent.Data)
local Guard = require(script.Parent.Guard)
local PlotService = require(script.Parent.PlotService)

local Service = {}
local function toast(player: Player, kind: string, info: any) Net.get("Toast"):FireClient(player, kind, info) end
local function count(t: { [any]: any }): number local n = 0; for _ in t do n += 1 end; return n end
local function poor(player: Player) toast(player, "error", { text = "Not enough coins" }) end

function Service.syncWeapon(player: Player)
	local p = Data.get(player)
	if p then
		player:SetAttribute("Weapon", p.equipped)
		player:SetAttribute("WeaponLevel", p.weapons[p.equipped] or 1)
	end
end

local SETTINGS: { [string]: (any) -> boolean } = {
	quality = function(v) return v == 1 or v == 2 or v == 3 end,
	reduced = Guard.is.boolean, shake = Guard.is.boolean, invert = Guard.is.boolean, holdScope = Guard.is.boolean,
	sfx = function(v) return Guard.is.number(v) and v >= 0 and v <= 1 end,
	ambience = function(v) return Guard.is.number(v) and v >= 0 and v <= 1 end,
	sens = function(v) return Guard.is.number(v) and v >= 0.2 and v <= 3 end,
}

function Service.start()
	local is = Guard.is
	Guard.on("Buy", 4, 4, { is.string }, function(player, id)
		local p, w = Data.get(player), Weapons.ById[id]
		if not p or not w or p.weapons[id] then return end
		if not Data.spend(player, w.price) then return poor(player) end
		Data.put(player, 1, "weapons", id)
		Data.put(player, id, "equipped")
		Service.syncWeapon(player)
		toast(player, "weapon", { id = id })
	end)
	Guard.on("Equip", 5, 5, { is.string }, function(player, id)
		local p = Data.get(player)
		if not p or not p.weapons[id] or p.equipped == id then return end
		Data.put(player, id, "equipped")
		Service.syncWeapon(player)
	end)
	Guard.on("Upgrade", 6, 6, { is.string }, function(player, id)
		local p, w = Data.get(player), Weapons.ById[id]
		local level = p and p.weapons[id]
		if not p or not w or not level or level >= Config.MaxWeaponLevel then return end
		if not Data.spend(player, Weapons.upgradeCost(w, level)) then return poor(player) end
		Data.put(player, level + 1, "weapons", id)
		Service.syncWeapon(player)
		toast(player, "upgrade", { id = id, level = level + 1 })
	end)
	Guard.on("Unlock", 3, 3, { is.string }, function(player, id)
		local p, b = Data.get(player), World.ById[id]
		if not p or not b or p.biomes[id] then return end
		local prev = World.Biomes[b.order - 1]
		if prev and not p.biomes[prev.id] then return toast(player, "error", { text = "Unlock " .. prev.name .. " first" }) end
		if count(p.index) < b.needSpecies then return toast(player, "error", { text = "Discover " .. b.needSpecies .. " species first" }) end
		if not Data.spend(player, b.price) then return poor(player) end
		Data.put(player, true, "biomes", id)
		toast(player, "biome", { id = id })
	end)
	Guard.on("Place", 6, 6, { is.string }, function(player, uid)
		local p = Data.get(player)
		if not p or not p.inv[uid] or p.placed[uid] then return end
		if count(p.placed) >= p.slots then return toast(player, "error", { text = "Sanctuary is full" }) end
		Data.put(player, true, "placed", uid)
		PlotService.publish(player)
	end)
	Guard.on("Store", 6, 6, { is.string }, function(player, uid)
		local p = Data.get(player)
		if not p or not p.placed[uid] then return end
		Data.put(player, nil, "placed", uid)
		PlotService.publish(player)
	end)
	Guard.on("PlaceBest", 2, 2, {}, function(player)
		local p = Data.get(player)
		if not p then return end
		local all: { { uid: string, v: number } } = {}
		for uid, c in p.inv do
			local sp = Creatures.ById[c.s]
			if sp then table.insert(all, { uid = uid, v = Skill.income(sp.income, c.t) }) end
		end
		table.sort(all, function(a: { uid: string, v: number }, b: { uid: string, v: number }) return if a.v == b.v then a.uid < b.uid else a.v > b.v end)
		local want = {}
		for i = 1, math.min(p.slots, #all) do want[all[i].uid] = true end
		Data.put(player, want, "placed")
		PlotService.publish(player)
	end)
	Guard.on("Sell", 8, 10, { is.string }, function(player, uid)
		local p = Data.get(player)
		local c = p and p.inv[uid]
		local sp = c and Creatures.ById[c.s]
		if not p or not c or not sp then return end
		if p.placed[uid] then
			Data.put(player, nil, "placed", uid)
			PlotService.publish(player)
		end
		Data.put(player, nil, "inv", uid)
		local value = Skill.sell(sp.income, c.t)
		Data.addCoins(player, value)
		toast(player, "sold", { coins = value })
	end)
	Guard.on("BuySlot", 3, 3, {}, function(player)
		local p = Data.get(player)
		if not p or p.slots >= Config.MaxSlots then return end
		if not Data.spend(player, Config.SlotPrices[p.slots + 1]) then return poor(player) end
		Data.put(player, p.slots + 1, "slots")
		toast(player, "slot", { n = p.slots })
	end)
	Guard.on("Setting", 10, 20, { is.string, is.any }, function(player, key, value)
		local check = SETTINGS[key]
		if check and check(value) then Data.put(player, value, "settings", key) end
	end)

	task.spawn(function()
		while true do
			local dt = task.wait(1)
			for player, p in Data.each() do
				local rate = PlotService.income(p)
				if rate > 0 then Data.addCoins(player, rate * dt) end
			end
		end
	end)
end
return Service
