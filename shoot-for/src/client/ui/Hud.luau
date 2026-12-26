--!strict
-- Heads-up display. Edges only: coins and collection top-left, menus left, biome top-centre,
-- rifle bottom-centre, trigger controls right. The middle of the screen stays empty.
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Net = require(Shared.Net)
local World = require(Shared.World)
local Weapons = require(Shared.Weapons)
local Creatures = require(Shared.Creatures)
local Challenges = require(Shared.Challenges)
local Skill = require(Shared.Skill)
local Client = script.Parent.Parent
local State = require(Client.State)
local Audio = require(Client.Audio)
local Aim = require(Client.Aim)
local Shot = require(Client.Shot)
local Kit = require(script.Parent.Kit)
local Icons = require(script.Parent.Icons)
local Cinema = require(script.Parent.Cinema)
local make = Kit.make
local Hud = { open = nil :: ((string) -> ())?, toast = nil :: any }

function Hud.income(): number
	local d = State.data
	local total = 0
	if d then
		for uid in d.placed do
			local c = d.inv[uid]
			local sp = c and Creatures.ById[c.s]
			if sp then total += Skill.income(sp.income, c.t) end
		end
	end
	return total
end

-- What to do next, worked out from real progress.
local function objective(biome: World.Biome): string
	local d = State.data
	if not d then return "Loading your sanctuary..." end
	local touch, pad = UIS.TouchEnabled and not UIS.KeyboardEnabled, UIS.GamepadEnabled and not UIS.MouseEnabled
	if d.stats.captures == 0 then
		if not Aim.scoped then return if touch then "Tap the scope button!" elseif pad then "Press LT to look through the scope!" else "Right-click to look through the scope!" end
		return if touch then "Drag to aim, then tap fire!" elseif pad then "Put the dot on an animal, press RT!" else "Put the dot on an animal and click!"
	end
	if Aim.scoped and not d.biomes[biome.id] then return "Unlock for " .. Kit.short(biome.price) .. " coins" end
	if Aim.scoped then return biome.objective end
	local found = State.count("index")
	for _, b in World.Biomes do
		if not d.biomes[b.id] then
			if found < b.needSpecies then return "Discover " .. (b.needSpecies - found) .. " more species for " .. b.name end
			if d.coins >= b.price then return b.name .. " is ready to unlock!" end
			return b.name .. ": " .. Kit.short(d.coins) .. " / " .. Kit.short(b.price)
		end
	end
	if found < #Creatures.List then return "Complete the Creature Index: " .. found .. " / " .. #Creatures.List end
	return "Chase a Planetary capture!"
end

function Hud.start()
	local gui, root = Kit.screen("Hud", 10)
	local left = make("Frame", { Name = "Left", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = root })

	-- coins
	local coins = Kit.panel(left, UDim2.fromOffset(18, 62), UDim2.fromOffset(212, 52), Kit.PANEL, 18, 3.5)
	Icons.new("coin", coins, UDim2.fromOffset(46, 46), UDim2.fromOffset(28, 26))
	local coinText = Kit.label(coins, "0", UDim2.fromOffset(58, 0), UDim2.new(1, -66, 0, 34), { size = 29, stroke = 3, align = Enum.TextXAlignment.Left, grad = Kit.YELLOW })
	local rateText = Kit.label(coins, "+0 / sec", UDim2.fromOffset(58, 30), UDim2.new(1, -66, 0, 18), { size = 14, stroke = 2, align = Enum.TextXAlignment.Left, color = Color3.fromRGB(176, 240, 140) })
	local coinCount = Kit.counter(coinText, Kit.short)
	-- collection
	local back, fill = Kit.bar(left, UDim2.fromOffset(46, 128), UDim2.fromOffset(184, 20), Kit.GREEN)
	Icons.new("paw", left, UDim2.fromOffset(34, 34), UDim2.fromOffset(36, 137))
	local indexText = Kit.label(back, "0 / 12 species", UDim2.new(), UDim2.fromScale(1, 1), { size = 14, stroke = 2 })

	-- menu buttons
	local function menuButton(i: number, icon: string, caption: string, colors: { Color3 }, page: string): Frame
		local b, face = Kit.button(left, UDim2.new(0, 18, 0.5, -122 + (i - 1) * 88), UDim2.fromOffset(74, 74), { colors = colors, corner = 18 }, function() if Hud.open then Hud.open(page) end end)
		b.Name = "Open" .. page
		Icons.new(icon, face, UDim2.fromScale(0.66, 0.66), UDim2.fromScale(0.5, 0.42))
		Kit.label(face, caption, UDim2.new(0, 0, 1, -21), UDim2.new(1, 0, 0, 20), { size = 17, stroke = 2.6 })
		local badge = make("Frame", { BackgroundColor3 = Color3.fromRGB(255, 60, 66), Size = UDim2.fromOffset(20, 20), Position = UDim2.new(1, -13, 0, -7), Visible = false, Parent = b }, { Kit.round(), Kit.stroke(2.5, Kit.INK, true) })
		Kit.label(badge, "!", UDim2.new(), UDim2.fromScale(1, 1), { size = 15, stroke = 0 })
		return badge
	end
	local shopBadge = menuButton(1, "shop", "Shop", Kit.RED, "Shop")
	menuButton(2, "bag", "Bag", Kit.YELLOW, "Bag")
	menuButton(3, "book", "Index", Kit.BLUE, "Index")
	-- small pair beneath: dailies and settings
	local function small(x: number, icon: string, colors: { Color3 }, page: string)
		local b, face = Kit.button(left, UDim2.new(0, x, 0.5, 144), UDim2.fromOffset(35, 38), { colors = colors, corner = 11 }, function() if Hud.open then Hud.open(page) end end)
		b.Name = "Open" .. page
		Icons.new(icon, face, UDim2.fromScale(0.74, 0.74))
	end
	small(18, "star", Kit.PURPLE, "Daily")
	small(57, "gear", Kit.GREY, "Settings")

	-- biome + objective
	local head = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(460, 74), Parent = root })
	local biomeText = Kit.label(head, "Sunny Meadow", UDim2.new(), UDim2.new(1, 0, 0, 40), { size = 34, stroke = 4 })
	local goalText = Kit.label(head, "", UDim2.fromOffset(0, 40), UDim2.new(1, 0, 0, 24), { size = 18, stroke = 2.6, color = Color3.fromRGB(255, 240, 190) })

	-- rifle card
	local card, cardFace = Kit.button(root, UDim2.new(0.5, 0, 1, -16), UDim2.fromOffset(286, 74), { colors = { Color3.fromRGB(74, 92, 148), Color3.fromRGB(46, 58, 98) }, corner = 18, anchor = Vector2.new(0.5, 1) }, function() if Hud.open then Hud.open("Shop") end end)
	card.Name = "WeaponCard"
	local pic = make("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(6, 0), Size = UDim2.fromOffset(120, 62), Parent = cardFace })
	local wName = Kit.label(cardFace, "", UDim2.fromOffset(128, 5), UDim2.fromOffset(150, 24), { size = 19, stroke = 2.8, align = Enum.TextXAlignment.Left })
	local wInfo = Kit.label(cardFace, "", UDim2.fromOffset(128, 27), UDim2.fromOffset(150, 18), { size = 13, stroke = 1.8, align = Enum.TextXAlignment.Left, color = Color3.fromRGB(196, 214, 250) })
	local rBack, rFill = Kit.bar(cardFace, UDim2.fromOffset(130, 49), UDim2.fromOffset(142, 12), Kit.BLUE)
	local zone = make("Frame", { BackgroundColor3 = Color3.fromRGB(255, 226, 90), BorderSizePixel = 0, Position = UDim2.fromScale(Weapons.PerfectFrom, 0), Size = UDim2.fromScale(Weapons.PerfectTo - Weapons.PerfectFrom, 1), Visible = false, ZIndex = 0, Parent = rBack })

	-- trigger controls
	local right = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -20, 1, -20), Size = UDim2.fromOffset(250, 250), Parent = root })
	local keys: { TextLabel } = {}
	local function round(x: number, y: number, size: number, icon: string, colors: { Color3 }, key: string, fn: () -> ()): (TextButton, Frame)
		local b, face = Kit.button(right, UDim2.new(1, -x, 1, -y), UDim2.fromOffset(size, size), { colors = colors, circle = true, anchor = Vector2.new(0.5, 0.5) }, fn)
		b.Selectable = false
		b.Name = "Ctl_" .. icon
		Icons.new(icon, face, UDim2.fromScale(0.58, 0.58))
		local l = Kit.label(b, key, UDim2.new(0.5, -40, 1, -14), UDim2.fromOffset(80, 20), { size = 14, stroke = 2.4 })
		table.insert(keys, l)
		return b, face
	end
	local function reload()
		local r = Shot.reloadPress()
		if r == "perfect" then Cinema.note("PERFECT RELOAD!", Color3.fromRGB(255, 226, 90)) end
	end
	Aim.onReload = reload
	round(62, 66, 108, "fire", Kit.RED, "LMB", Shot.fire)
	round(164, 44, 74, "scope", Kit.BLUE, "RMB", function() Aim.setScoped(not Aim.scoped) end)
	local reloadBtn = round(48, 170, 66, "reload", Kit.GREEN, "R", reload)
	-- magnification for touch players, only while scoped
	local zoomIn = Kit.button(right, UDim2.new(1, -196, 1, -118), UDim2.fromOffset(46, 46), { colors = Kit.GREY, circle = true, text = "+", size = 28, anchor = Vector2.new(0.5, 0.5) }, function() Aim.addZoom(0.25) end)
	local zoomOut = Kit.button(right, UDim2.new(1, -140, 1, -146), UDim2.fromOffset(46, 46), { colors = Kit.GREY, circle = true, text = "-", size = 28, anchor = Vector2.new(0.5, 0.5) }, function() Aim.addZoom(-0.25) end)
	zoomIn.Selectable, zoomOut.Selectable = false, false
	local reloadScale = reloadBtn:FindFirstChildOfClass("UIScale") :: UIScale

	local function labels()
		local last = UIS:GetLastInputType()
		local touch = last == Enum.UserInputType.Touch or (UIS.TouchEnabled and not UIS.KeyboardEnabled)
		local pad = last.Name:sub(1, 7) == "Gamepad"
		for i, l in keys do l.Text = if touch then "" elseif pad then ({ "RT", "LT", "X" })[i] else ({ "LMB", "RMB", "R" })[i] end
		-- thumbs need the full size; mouse and pad only need the reminder
		local s = right:FindFirstChildOfClass("UIScale") or make("UIScale", { Parent = right })
		s.Scale = if touch then 1.12 else 0.74
		zoomIn.Visible, zoomOut.Visible = touch and Aim.scoped, touch and Aim.scoped
	end
	labels()
	UIS.LastInputTypeChanged:Connect(labels)

	local function scopeChanged(on: boolean)
		-- slide the menus away; the glass owns the screen
		Kit.tween(left, 0.25, { Position = UDim2.fromScale(if on then -0.3 else 0, 0) })
		Kit.tween(card, 0.25, if on then { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -16) } else { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16) })
		labels()
	end
	Aim.onScope = scopeChanged

	local current = ""
	local function weapon()
		local d = State.data
		if not d then return end
		local w, level = Aim.weapon()
		wName.Text = w.name
		wInfo.Text = "Lv " .. level .. "   Range " .. Weapons.range(w, level)
		if current ~= w.id then
			current = w.id
			pic:ClearAllChildren()
			Kit.portrait(pic, "Weapons", w.id, UDim2.new(), UDim2.fromScale(1, 1), nil, 1.9)
		end
	end
	State.on("equipped", weapon)
	State.on("weapons", weapon)
	local first = true
	State.on("coins", function(d)
		coinCount.set(d.coins, first)
		first = false
		-- the shop badge lights only when something in there is really affordable
		local can = false
		for _, w in Weapons.List do if not d.weapons[w.id] and d.coins >= w.price then can = true end end
		for _, b in World.Biomes do if not d.biomes[b.id] and d.coins >= b.price and State.count("index") >= b.needSpecies then can = true end end
		shopBadge.Visible = can
	end)
	local function income() rateText.Text = "+" .. Kit.short(Hud.income()) .. " / sec" end
	State.on("placed", income)
	State.on("inv", income)
	State.on("index", function()
		local n = State.count("index")
		indexText.Text = n .. " / " .. #Creatures.List .. " species"
		Kit.tween(fill, 0.5, { Size = UDim2.fromScale(math.max(0.08, n / #Creatures.List), 1) }, Enum.EasingStyle.Back)
	end)

	local shownBiome, acc, wasReady = "", 0, true
	RunService.RenderStepped:Connect(function(dt)
		local cinematic = Aim.taken()
		if gui.Enabled == cinematic then gui.Enabled = not cinematic end
		if cinematic then return end
		-- an open window gets the stage: only the coin panel and page buttons stay
		if head.Visible == Aim.menuOpen then
			local clear = not Aim.menuOpen
			head.Visible, card.Visible, right.Visible = clear, clear, clear
		end
		local u = Shot.cooldown()
		rFill.Size = UDim2.fromScale(math.max(0.06, u), 1)
		zone.Visible = u < 1 and not Shot.tried
		-- the reload button swells through the perfect window
		local inZone = zone.Visible and u > Weapons.PerfectFrom and u < Weapons.PerfectTo
		if zone.Visible then reloadScale.Scale = if inZone then 1.18 else 1 elseif not wasReady and u >= 1 then reloadScale.Scale = 1 end
		wasReady = u >= 1
		acc += dt
		if acc < 0.15 then return end
		acc = 0
		local biome = if Aim.scoped then Aim.biome else World.Biomes[1]
		if biome.id ~= shownBiome then
			shownBiome = biome.id
			biomeText.Text = biome.name
			biomeText.TextColor3 = biome.color:Lerp(Color3.new(1, 1, 1), 0.35)
			local s = biomeText:FindFirstChildOfClass("UIScale") or make("UIScale", { Parent = biomeText })
			s.Scale = 1.2
			Kit.tween(s, 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
		end
		goalText.Text = objective(biome)
	end)

	-- toasts
	local tray = make("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 96), Size = UDim2.fromOffset(460, 200), Parent = root }, { make("UIListLayout", { Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center }) })
	local function toast(icon: string, text: string, colors: { Color3 }, cue: string)
		Audio.play(cue)
		local holder = make("Frame", { BackgroundTransparency = 1, Size = UDim2.fromOffset(440, 44), Parent = tray })
		local p = Kit.panel(holder, UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(math.clamp(74 + #text * 10, 180, 440), 44), colors[2], 14, 3)
		p.AnchorPoint = Vector2.new(0.5, 0.5)
		Icons.new(icon, p, UDim2.fromOffset(30, 30), UDim2.fromOffset(26, 22))
		Kit.label(p, text, UDim2.fromOffset(48, 0), UDim2.new(1, -58, 1, 0), { size = if #text > 34 then 15 else 19, stroke = 2.6, align = Enum.TextXAlignment.Left })
		local s = make("UIScale", { Scale = 0.4, Parent = p })
		Kit.tween(s, 0.28, { Scale = 1 }, Enum.EasingStyle.Back)
		task.delay(2.6, function()
			Kit.tween(s, 0.16, { Scale = 0 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.delay(0.18, function() holder:Destroy() end)
		end)
	end
	Hud.toast = toast
	Net.get("Toast").OnClientEvent:Connect(function(kind: string, info: any)
		if kind == "error" then toast("cross", info.text, Kit.RED, "deny")
		elseif kind == "weapon" then toast("scope", Weapons.ById[info.id].name .. " acquired!", Kit.BLUE, "fanfare")
		elseif kind == "upgrade" then toast("up", Weapons.ById[info.id].name .. " is now level " .. info.level, Kit.GREEN, "mult")
		elseif kind == "biome" then toast("mountain", World.ById[info.id].name .. " unlocked!", Kit.PURPLE, "fanfare")
		elseif kind == "sold" then toast("coin", "Sold for " .. Kit.short(info.coins), Kit.YELLOW, "coin")
		elseif kind == "slot" then toast("fence", "Sanctuary now holds " .. info.n, Kit.GREEN, "fanfare")
		elseif kind == "challenge" then
			toast("star", "Challenge complete! +" .. Kit.short(info.coins), Kit.PURPLE, "fanfare")
			toast("up", "Creatures grow +" .. math.floor(Challenges.GrowthPer * 100) .. "% bigger forever", Kit.GREEN, "mult")
		end
	end)
end
return Hud
