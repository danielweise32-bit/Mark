--!strict
-- Assigns decks, returns wanderers to them, and publishes each plot's sanctuary to everyone.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local World = require(Shared.World)
local Net = require(Shared.Net)
local Creatures = require(Shared.Creatures)
local Skill = require(Shared.Skill)
local Util = require(Shared.Util)
local Data = require(script.Parent.Data)

local Service = {}
local owners: { [number]: Player } = {}

local function plotModel(i: number): Instance?
	local map = workspace:FindFirstChild("Map")
	return map and map:FindFirstChild("Plot" .. i)
end

local function sign(part: Instance?, name: string, text: string, color: Color3, face: Enum.NormalId)
	if not part then return end
	local gui = part:FindFirstChild(name) :: SurfaceGui?
	if not gui then
		local g = Instance.new("SurfaceGui")
		g.Name = name
		g.Face = face
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 40
		g.LightInfluence = 0.4
		local label = Instance.new("TextLabel")
		label.Name = "Text"
		label.Size = UDim2.fromScale(0.94, 0.8)
		label.Position = UDim2.fromScale(0.03, 0.1)
		label.BackgroundTransparency = 1
		label.TextScaled = true
		label.Font = Enum.Font.FredokaOne
		label.Parent = g
		g.Parent = part
		gui = g
	end
	local label = (gui :: SurfaceGui):FindFirstChild("Text") :: TextLabel
	label.Text = text
	label.TextColor3 = color
end

function Service.income(p: Data.Profile): number
	local total = 0
	for uid in p.placed do
		local c = p.inv[uid]
		local sp = c and Creatures.ById[c.s]
		if sp then total += Skill.income(sp.income, c.t) end
	end
	return total
end

local function pack(player: Player): any
	local p = Data.get(player)
	local list = {}
	if p then
		for uid in p.placed do
			local c = p.inv[uid]
			if c then table.insert(list, { uid, c.s, c.t }) end
		end
	end
	return { plot = player:GetAttribute("Plot"), owner = player.UserId, list = list }
end

function Service.publish(player: Player)
	local index = player:GetAttribute("Plot") :: number?
	local p = Data.get(player)
	if not index or not p or owners[index] ~= player then return end
	Net.get("Sanctuary"):FireAllClients({ pack(player) })
	local m = plotModel(index)
	local s = m and m:FindFirstChild("Sanctuary")
	if s then
		sign(s:FindFirstChild("NamePlate"), "Name", player.DisplayName .. "'s Sanctuary", Color3.fromRGB(70, 44, 28), Enum.NormalId.Back)
		sign(s:FindFirstChild("IncomeSign"), "Income", Util.short(Service.income(p)) .. " / sec", Color3.fromRGB(255, 214, 80), Enum.NormalId.Back)
	end
end

function Service.sendAll(player: Player)
	local list = {}
	for _, owner in owners do table.insert(list, pack(owner)) end
	Net.get("Sanctuary"):FireClient(player, list)
end

function Service.assign(player: Player)
	for i = 1, World.PLOTS do
		if not owners[i] then
			owners[i] = player
			player:SetAttribute("Plot", i)
			return
		end
	end
	-- Server is over-full (max players set above six): share a deck, keep every other feature.
	player:SetAttribute("Plot", (player.UserId % World.PLOTS) + 1)
	player:SetAttribute("SharedPlot", true)
end

function Service.release(player: Player)
	for i, owner in owners do
		if owner == player then
			owners[i] = nil
			Net.get("Sanctuary"):FireAllClients({ { plot = i, owner = 0, list = {} } })
			local m = plotModel(i)
			local s = m and m:FindFirstChild("Sanctuary")
			if s then
				sign(s:FindFirstChild("NamePlate"), "Name", "Open Plot", Color3.fromRGB(150, 130, 110), Enum.NormalId.Back)
				sign(s:FindFirstChild("IncomeSign"), "Income", "", Color3.fromRGB(255, 214, 80), Enum.NormalId.Back)
			end
		end
	end
end

function Service.toDeck(player: Player)
	local char = player.Character
	local index = player:GetAttribute("Plot") :: number?
	if char and index then
		local root = char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			root.AssemblyLinearVelocity = Vector3.zero
			char:PivotTo(World.deckCFrame(index))
		end
	end
end

function Service.onCharacter(player: Player, char: Model)
	char:WaitForChild("HumanoidRootPart", 10)
	task.wait() -- let the engine finish its own spawn placement first
	if char.Parent then Service.toDeck(player) end
end

function Service.start()
	for i = 1, World.PLOTS do
		local m = plotModel(i)
		local s = m and m:FindFirstChild("Sanctuary")
		if s then sign(s:FindFirstChild("NamePlate"), "Name", "Open Plot", Color3.fromRGB(150, 130, 110), Enum.NormalId.Back) end
	end
	task.spawn(function()
		while true do
			task.wait(0.5)
			for _, player in Players:GetPlayers() do
				local char = player.Character
				local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
				-- the valley belongs to the animals: fall in and you are set back on your deck
				if root and (root.Position.Y < World.KILL_Y or root.Position.Z < -34) then Service.toDeck(player) end
			end
		end
	end)
end
return Service
