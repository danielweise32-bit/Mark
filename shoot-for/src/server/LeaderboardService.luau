--!strict
-- Four world boards on the plaza. Global when DataStores work, this-server otherwise.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local Util = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Util)
local Data = require(script.Parent.Data)
local Service = {}

type Board = { key: string, title: string, get: (Data.Profile) -> number, show: (number) -> string }
local boards: { Board } = {
	{ key = "Coins", title = "TOP EARNERS", get = function(p) return math.floor(p.earned) end, show = Util.short },
	{ key = "Longest", title = "LONGEST SHOT", get = function(p) return p.stats.longest end, show = function(n) return n .. " studs" end },
	{ key = "Biggest", title = "BIGGEST CATCH", get = function(p) return math.floor(p.stats.biggest * 10) end, show = function(n) return string.format("%.1f studs", n / 10) end },
	{ key = "Captures", title = "MOST CAPTURES", get = function(p) return p.stats.captures end, show = Util.comma },
}
type Row = { id: number, v: number }
local names: { [number]: string } = {}
local function nameOf(id: number): string
	if names[id] then return names[id] end
	local ok, name = pcall(function() return Players:GetNameFromUserIdAsync(id) end)
	names[id] = if ok then name else "Player"
	return names[id]
end

local function label(parent: Instance, text: string, x: number, y: number, w: number, h: number, color: Color3, align: Enum.TextXAlignment): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = UDim2.fromScale(x, y)
	l.Size = UDim2.fromScale(w, h)
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextXAlignment = align
	l.TextColor3 = color
	l.Text = text
	l.Parent = parent
	return l
end

local MEDAL = { Color3.fromRGB(255, 210, 70), Color3.fromRGB(214, 226, 240), Color3.fromRGB(235, 150, 90) }
local function render(b: Board, rows: { { id: number, v: number } })
	local map = workspace:FindFirstChild("Map")
	local model = map and map:FindFirstChild("Board_" .. b.key, true)
	local screen = model and model:FindFirstChild("Screen")
	if not screen then return end
	local gui = screen:FindFirstChild("Gui")
	if gui then gui:Destroy() end
	local g = Instance.new("SurfaceGui")
	g.Name = "Gui"
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 36
	label(g, b.title, 0.05, 0.03, 0.9, 0.13, Color3.fromRGB(255, 184, 70), Enum.TextXAlignment.Center)
	for i = 1, 8 do
		local row = rows[i]
		local color = MEDAL[i] or Color3.fromRGB(190, 204, 230)
		local y = 0.19 + (i - 1) * 0.097
		label(g, tostring(i), 0.05, y, 0.08, 0.08, color, Enum.TextXAlignment.Left)
		label(g, if row then nameOf(row.id) else "-", 0.15, y, 0.47, 0.08, Color3.new(1, 1, 1), Enum.TextXAlignment.Left)
		label(g, if row then b.show(row.v) else "", 0.63, y, 0.32, 0.08, color, Enum.TextXAlignment.Right)
	end
	g.Parent = screen
end

local function refresh(b: Board)
	local rows: { Row } = {}
	local seen: { [number]: boolean } = {}
	for player, p in Data.each() do
		names[player.UserId] = player.DisplayName
		local v = b.get(p)
		if v > 0 then table.insert(rows, { id = player.UserId, v = v }); seen[player.UserId] = true end
	end
	if Data.persistent then
		local ok, err = pcall(function()
			local store = DataStoreService:GetOrderedDataStore("ShootFor_LB_" .. b.key .. "_v1")
			for _, r in table.clone(rows) :: { Row } do
				if r.id > 0 then store:SetAsync(tostring(r.id), r.v) end
			end
			for _, e: any in store:GetSortedAsync(false, 10):GetCurrentPage() :: { any } do
				local id = tonumber(e.key) :: number
				if id and not seen[id] then table.insert(rows, { id = id, v = e.value }) end
			end
		end)
		if not ok then warn("[Leaderboards]", err) end
	end
	table.sort(rows, function(a: Row, c: Row) return a.v > c.v end)
	render(b, rows)
end

function Service.start()
	task.spawn(function()
		task.wait(3)
		while true do
			for _, b in boards do refresh(b); task.wait(2) end
			task.wait(75)
		end
	end)
end
return Service
