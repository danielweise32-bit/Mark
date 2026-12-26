-- The player's side of the game: aims and throws, asks the server what came out, and moves
-- between the throwing platform and the plaza.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local StarterGui = game:GetService("StarterGui")
local Workspace = game:GetService("Workspace")

local S = script.Parent
local Config = require(S.Config)
local Rules = require(S.Rules)
local Director = require(S.Director)
local GameHud = require(S.GameHud)
local Hub = require(S.Hub)
local Sounds = require(S.Sounds)
local hex = Color3.fromHex

local Game = {}
local WALK_SPEED, JUMP_HEIGHT = 24, 7.2

function Game.start()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")
	local touch = UserInputService.TouchEnabled
	local show = Director.new(playerGui, touch)
	local camera = Workspace.CurrentCamera

	local mode = "throw" -- or "hub"
	local state: any = nil -- the server's last word on this player
	local useCarrot = true
	local preview, wantPreview = false, false
	local queued = false
	local hub: any = nil
	local hud: any = nil
	local onPad: any = nil

	---------------------------------------------------------------- what the aiming screen says
	local function count(n: number): string
		return if n < 1e6 then tostring(math.floor(n)) else Rules.short(n)
	end
	local function aimingStats()
		if preview then
			show.hud:setStats("1", tostring(Rules.FULL_STRENGTH), true)
		else
			local s = state or Rules.clean(nil)
			show.hud:setStats(count(s.carrots), count(s.strength), useCarrot and s.carrots > 0)
		end
	end
	local function screens()
		if mode == "hub" then
			hud:setMode("hub")
		else
			hud:setMode(if show.mode == "aim" and not preview and state then "throw" else "off")
		end
	end

	---------------------------------------------------------------- the character waits on the plaza during throws
	local function settleCharacter()
		local walking = mode == "hub"
		GuiService.TouchControlsEnabled = walking
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, walking)
		StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.UseJumpPower = false
			humanoid.WalkSpeed = if walking then WALK_SPEED else 0
			humanoid.JumpHeight = if walking then JUMP_HEIGHT else 0
			if walking then
				camera.CameraSubject = humanoid
			end
		end
	end
	local function rootPart(): any
		local character = player.Character
		return character and character:FindFirstChild("HumanoidRootPart")
	end
	player.CharacterAdded:Connect(function(character: any)
		character:WaitForChild("Humanoid")
		settleCharacter()
	end)

	local function enterHub()
		if mode == "hub" or show.mode ~= "aim" or preview or not state then
			return
		end
		mode = "hub"
		if not hub then
			hub = Hub.new(show.root)
		end
		hub:refresh()
		hub:show(true)
		show:rest(true)
		camera.CameraType = Enum.CameraType.Custom
		camera.FieldOfView = 70
		settleCharacter()
		local root = rootPart()
		onPad = root and Hub.padAt(root.Position)
		screens()
		Sounds.play("click")
	end
	local function leaveHub()
		if mode ~= "hub" then
			return
		end
		mode = "throw"
		hud:close()
		hub:show(false)
		camera.CameraType = Enum.CameraType.Scriptable
		show:rest(false)
		aimingStats()
		settleCharacter()
		screens()
	end

	---------------------------------------------------------------- talking to the server
	local remotes = ReplicatedStorage:WaitForChild("ThrowRemotes")
	local throwRemote, actRemote, stateRemote = remotes:WaitForChild("Throw"), remotes:WaitForChild("Act"), remotes:WaitForChild("State")

	local function act(what: string)
		task.spawn(function()
			local ok, done, message = pcall(function()
				return actRemote:InvokeServer(what)
			end)
			if ok and done then
				Sounds.play(if what == "rebirth" then "win" else "buy")
				if message then
					hud:toast(message, hex("A8F06A"))
				end
				if what == "rebirth" then
					hud:close()
				end
			elseif ok and message then
				Sounds.play("no")
				hud:toast(message, hex("FF9A94"))
			end
		end)
	end
	hud = GameHud.new(playerGui, touch, {
		act = act,
		menu = function(name: string)
			Sounds.play("click")
			if name == "place" then
				if mode == "hub" then
					leaveHub()
				else
					enterHub()
				end
			elseif hud.openName == name then
				hud:close()
			else
				hud:open(name)
			end
		end,
	})
	show.hud.onPress = function(name: string)
		if show.mode ~= "aim" or preview or not state or hud.openName then
			return
		end
		Sounds.play("click")
		if name == "details" then
			hud:open("creatures")
		elseif state.carrots == 0 then
			hud:open("shop")
		else
			useCarrot = not useCarrot
			aimingStats()
			hud:toast(if useCarrot then "Carrot ready: 100x luck" else "Carrot saved for later")
		end
	end

	local function receive(s: any)
		if state and s.carrots > state.carrots and state.carrots == 0 then
			useCarrot = true
		end
		state = s
		hud:setState(s)
		if show.mode == "aim" then
			aimingStats()
			screens()
		end
	end
	stateRemote.OnClientEvent:Connect(function(s: any)
		if state then -- anything before the greeting is answered is old news
			receive(s)
		end
	end)

	---------------------------------------------------------------- throwing
	local function throw()
		if mode ~= "throw" or preview or show.mode ~= "aim" or not state or hud.openName then
			return
		end
		if not show.world.ready then
			show:hold() -- the marker stays where it was clicked until the lane is finished
			queued = true
			return
		end
		queued = false
		local power = Rules.snap(show:value())
		local boost = useCarrot and state.carrots > 0
		local plan: any = {
			power = power,
			grade = Rules.grade(power),
			gain = "+" .. Rules.short(Rules.gain(state, power)) .. " POWER",
			boost = boost,
			after = count(state.carrots - (if boost then 1 else 0)),
			stop = Rules.reach(state.strength, power),
		}
		show:throw(plan)
		screens()
		Sounds.play("throw")
		task.spawn(function()
			local ok, got = pcall(function()
				return throwRemote:InvokeServer(power, boost)
			end)
			if ok and got and Rules.byId[got.id] then
				plan.got = got
				plan.result = Rules.result(got.id, got.variant)
			else
				plan.failed = true
			end
		end)
		task.delay(20, function()
			if not plan.result then
				plan.failed = true
			end
		end)
		show.current = plan
	end
	local function finished(plan: any)
		aimingStats()
		screens()
		if not plan then
			return
		end
		if plan.got then
			if plan.got.fresh then
				hud:toast("New creature: " .. plan.result.name, hex("FFE27A"))
			end
			if plan.got.carrot then
				hud:toast("You earned a lucky carrot!", hex("FFB46E"))
			end
			if state.throws == 1 then
				hud:toast("Creatures earn cash. Spend it in the SHOP!", hex("A8F06A"))
			end
		else
			hud:toast("No answer from the server. Try again.", hex("FF9A94"))
		end
	end

	---------------------------------------------------------------- the fixed run of the reference
	local function startPreview()
		if not show.world.ready then
			wantPreview = true
		elseif mode == "throw" and show.mode == "aim" and not queued then
			hud:close()
			show:aim()
			preview = true
			aimingStats()
			screens()
		end
	end

	UserInputService.InputBegan:Connect(function(input: any, processed: boolean)
		local key = input.KeyCode
		if key == Enum.KeyCode.P and not processed and RunService:IsStudio() then
			startPreview()
		elseif input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 or key == Enum.KeyCode.Space or key == Enum.KeyCode.ButtonA then
			-- presses on buttons and in the chat arrive with processed = true
			if processed then
				return
			end
			if show.mode == "aim" then
				throw()
			else
				show:skip()
			end
		end
	end)

	---------------------------------------------------------------- every frame
	local sinceHub = 0
	RunService.RenderStepped:Connect(function(dt: number)
		hud:step(dt)
		if mode == "hub" then
			show.sky:update(camera.CFrame, camera.FieldOfView)
			hub:step(math.min(dt, 0.1))
			sinceHub += dt
			if sinceHub > 0.15 then
				sinceHub = 0
				hub:refresh()
				local root = rootPart()
				local pad = root and Hub.padAt(root.Position)
				if pad ~= onPad then
					onPad = pad
					if pad and pad.id == "throw" then
						leaveHub()
					elseif pad then
						hud:open(pad.id)
						Sounds.play("click")
					else
						hud:close()
					end
				end
			end
			return
		end
		-- a character that spawns takes the camera with it
		if camera.CameraType ~= Enum.CameraType.Scriptable then
			camera.CameraType = Enum.CameraType.Scriptable
		end
		local looping = Workspace:GetAttribute(Config.PREVIEW_ATTRIBUTE) == true
		if show.world.ready and show.mode == "aim" and not preview and (looping or wantPreview) then
			wantPreview = false
			startPreview()
		end
		if queued and show.world.ready then
			throw()
		end
		show:step(math.min(dt, 0.1))
		if preview and show.mode == "aim" then
			if show.returned then
				preview = false
				finished(nil)
			elseif show.clock >= Config.PREVIEW_CLICK_AT then
				show:throw(table.clone(Director.REFERENCE))
			end
		elseif show.returned then
			finished(show.current)
		end
		show.returned = false
	end)

	settleCharacter()
	aimingStats()
	screens()
	task.spawn(function()
		show.world:build()
	end)
	Game.show, Game.hud = show, hud

	-- the greeting: comes back once the save has been loaded
	local first, away = actRemote:InvokeServer("hello")
	if first then
		receive(first)
		if away then
			hud:toast("While you were away: +" .. Rules.money(away), hex("A8F06A"))
		end
		if first.throws == 0 then
			hud:toast("Tap when the marker is near the top!", hex("FFE27A"))
		end
		if not first.saving then
			hud:toast("Progress is not being saved in this session", hex("FF9A94"))
		end
	end
end

return Game
