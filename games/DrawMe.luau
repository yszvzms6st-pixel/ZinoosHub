-- Zinoos hub for Draw Me!
-- Same WindUI window as the other Zinoos games. It votes for you in every
-- round, keeps you in rounds (AFK mode back off), shows the round and your
-- stats, plus the usual anti AFK, black screen and potato mode.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TeleportService = game:GetService("TeleportService")
local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

if game.GameId ~= 7628118889 then
	warn("[Zinoos hub] This only runs in Draw Me!")
	return
end

local function elevate()
	if typeof(setthreadidentity) == "function" then
		pcall(setthreadidentity, 8)
	end
end
elevate()

local LocalPlayer = Players.LocalPlayer
local genv = getgenv()

-- One copy at a time: a new run stops the old one first.
if typeof(genv.ZinoosDrawStop) == "function" then
	pcall(genv.ZinoosDrawStop)
	elevate()
end
genv.ZinoosDrawGen = (typeof(genv.ZinoosDrawGen) == "number" and genv.ZinoosDrawGen or 0) + 1
local token = genv.ZinoosDrawGen
local function running()
	return genv.ZinoosDrawGen == token
end

local STATE = {
	_gen = token,
	autoVote = true,
	voteHearts = 5,
	stayIn = true,
	walkSpeed = false,
	speed = 32,
	antiAfk = true,
	autoReconnect = false,
	noPausePopup = true,
	fpsBoost = false,
	disable3d = false,
	hideOnStart = true,
	streamerMode = false,
	notifications = true,
	toggleKey = "RightControl",
	hubSize = "Compact",
	windTheme = "Zinoos",
	toggleControls = {},
	status = "Starting",
	detail = "",
}
genv.ZinoosDrawState = STATE

-- This account is the hub owner; the menu shows an Admin tag only for them.
STATE.adminIds = {
	[9346336323] = true,
}
STATE.admin = STATE.adminIds[LocalPlayer.UserId] == true

local runtime = { connections = {}, cleanups = {} }
local function trackConnection(connection)
	table.insert(runtime.connections, connection)
	return connection
end
local function hubCleanup(fn)
	table.insert(runtime.cleanups, fn)
end

local function shutdownHub()
	if genv.ZinoosDrawGen == token then
		genv.ZinoosDrawGen = token + 1
	end
	STATE._unloaded = true
	STATE.walkSpeed = false
	STATE.noPausePopup = false
	for _, connection in ipairs(runtime.connections) do
		pcall(function()
			connection:Disconnect()
		end)
	end
	table.clear(runtime.connections)
	for index = #runtime.cleanups, 1, -1 do
		pcall(runtime.cleanups[index])
		runtime.cleanups[index] = nil
	end
end
genv.ZinoosDrawStop = shutdownHub
local function unloadHub()
	shutdownHub()
end

local CONFIG_PATH = "Rayfield/Configurations/ZinoosHub/DrawMe_" .. tostring(LocalPlayer.UserId) .. ".rfld"

local FLAG_KEYS = {
	AutoVote = "autoVote",
	StayIn = "stayIn",
	WalkSpeed = "walkSpeed",
	AntiAfk = "antiAfk",
	AutoReconnect = "autoReconnect",
	NoPausePopup = "noPausePopup",
	FpsBoost = "fpsBoost",
	Disable3d = "disable3d",
	HideOnStart = "hideOnStart",
	StreamerMode = "streamerMode",
	Notifications = "notifications",
}

local HEART_OPTIONS = { "1", "2", "3", "4", "5" }
local SPEED_OPTIONS = { "16", "24", "32", "50", "75", "100" }
local KEY_OPTIONS = { "RightControl", "RightShift", "LeftAlt", "Insert", "End", "Home" }
local CHOICES = {
	ToggleKey = { key = "toggleKey", options = KEY_OPTIONS },
	WindTheme = { key = "windTheme" },
	HubSize = { key = "hubSize", options = { "Compact", "Normal", "Large" } },
}

local function loadSaved()
	if typeof(readfile) ~= "function" or typeof(isfile) ~= "function" or not isfile(CONFIG_PATH) then
		return
	end
	local ok, saved = pcall(function()
		return HttpService:JSONDecode(readfile(CONFIG_PATH))
	end)
	if not ok or type(saved) ~= "table" then
		return
	end
	for flag, key in pairs(FLAG_KEYS) do
		if type(saved[flag]) == "boolean" then
			STATE[key] = saved[flag]
		end
	end
	if type(saved.Speed) == "number" then
		STATE.speed = math.clamp(saved.Speed, 16, 100)
	end
	if type(saved.VoteHearts) == "number" then
		STATE.voteHearts = math.clamp(math.floor(saved.VoteHearts), 1, 5)
	end
	for flag, choice in pairs(CHOICES) do
		local value = saved[flag]
		if type(value) == "string" and (not choice.options or table.find(choice.options, value)) then
			STATE[choice.key] = value
		end
	end
end

local function saveConfig()
	if typeof(writefile) ~= "function" then
		return
	end
	if typeof(makefolder) == "function" then
		pcall(makefolder, "Rayfield")
		pcall(makefolder, "Rayfield/Configurations")
		pcall(makefolder, "Rayfield/Configurations/ZinoosHub")
	end
	local payload = {
		Speed = STATE.speed,
		VoteHearts = STATE.voteHearts,
	}
	for flag, key in pairs(FLAG_KEYS) do
		payload[flag] = STATE[key] == true
	end
	for flag, choice in pairs(CHOICES) do
		payload[flag] = STATE[choice.key]
	end
	local ok, encoded = pcall(function()
		return HttpService:JSONEncode(payload)
	end)
	if ok then
		pcall(writefile, CONFIG_PATH, encoded)
	end
end
STATE.writeConfig = saveConfig

local stats = { votes = 0, unAfk = 0 }
STATE.stats = stats
STATE.activity = {}

local function noteActivity(text)
	if STATE.activity[#STATE.activity] == text then
		return
	end
	table.insert(STATE.activity, text)
	while #STATE.activity > 8 do
		table.remove(STATE.activity, 1)
	end
end

local function notify(title, message)
	noteActivity(tostring(title) .. (message and message ~= "" and (" · " .. tostring(message)) or ""))
	if STATE.notifications == false then
		return
	end
	if typeof(STATE.toast) == "function" then
		pcall(STATE.toast, { title = tostring(title), message = tostring(message or "") })
	end
end

local SUFFIXES = { "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc", "Ud", "Dd", "Td", "Qad", "Qid", "Sxd", "Spd", "Ocd", "Nod", "Vg" }
local function shortNumber(value)
	value = tonumber(value) or 0
	local sign = value < 0 and "-" or ""
	value = math.abs(value)
	if value < 1000 then
		return sign .. tostring(math.floor(value))
	end
	local index = 0
	while value >= 1000 and index < #SUFFIXES do
		value /= 1000
		index += 1
	end
	if value >= 1000 then
		return sign .. string.format("%.2e", value * 1000 ^ index)
	end
	return sign .. string.format(value >= 100 and "%.0f%s" or "%.2f%s", value, SUFFIXES[index])
end
STATE.shortNumber = shortNumber

local function clockText(seconds)
	seconds = math.max(0, math.floor(tonumber(seconds) or 0))
	if seconds >= 3600 then
		return string.format("%d:%02d:%02d", seconds // 3600, seconds % 3600 // 60, seconds % 60)
	end
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

local function attr(name)
	return LocalPlayer:GetAttribute(name)
end

local function character()
	local char = LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if root and hum and hum.Health > 0 then
		return char, root, hum
	end
	return nil
end

-- Game state. Draw Me runs on the "Gold" framework: ClientContext (a Mana value)
-- holds the round (Phase), your settings (LocalUser.Settings) and your stats
-- (LocalUser.Stats). Settings like Afk replicate to the server when set.
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local Gold = nil
local ctx = nil
local function context()
	if ctx then
		return ctx
	end
	local ok, result = pcall(function()
		Gold = Gold or require(ReplicatedFirst:WaitForChild("Gold", 30))
		local Mana = Gold.Shared.Mana()
		local holder = Mana.get("ClientContext")
		return holder and holder:Get()
	end)
	elevate()
	if ok and type(result) == "table" and type(rawget(result, "LocalUser")) == "table" then
		ctx = result
	end
	return ctx
end

local function manaValue(mana)
	if type(mana) ~= "table" or type(mana.Get) ~= "function" then
		return nil
	end
	local ok, value = pcall(mana.Get, mana)
	return ok and value or nil
end

local function setting(name)
	local c = context()
	local user = c and rawget(c, "LocalUser")
	local settingsTable = type(user) == "table" and rawget(user, "Settings") or nil
	return type(settingsTable) == "table" and rawget(settingsTable, name) or nil
end

local function stat(name)
	local c = context()
	local user = c and rawget(c, "LocalUser")
	local statsTable = type(user) == "table" and rawget(user, "Stats") or nil
	local mana = type(statsTable) == "table" and rawget(statsTable, name) or nil
	return tonumber(manaValue(mana)) or 0
end

-- Phase.Action: DrawingStart, DrawingEnd, VotingPrepare, VotingStart, Results
-- (nil between rounds). PlayerToDraw is the player everyone draws.
local function phase()
	-- rawget: between rounds Phase is missing and a plain read makes the game
	-- print a warning every time.
	local c = context()
	local value = c and manaValue(rawget(c, "Phase"))
	return type(value) == "table" and value or nil
end

local PHASE_NAMES = {
	DrawingStart = "Drawing",
	DrawingEnd = "Uploading drawings",
	VotingPrepare = "Voting",
	VotingStart = "Voting",
	Results = "Results",
}

local lastDrawn = nil
local function roundText()
	local p = phase()
	if not p or not p.Action then
		lastDrawn = nil
		return "Intermission", "Waiting for the next round"
	end
	local name = PHASE_NAMES[p.Action] or tostring(p.Action)
	-- Only DrawingStart carries PlayerToDraw: remember it for the later phases.
	if typeof(p.PlayerToDraw) == "Instance" then
		lastDrawn = p.PlayerToDraw
	end
	local target = lastDrawn
	local line = target and ("Drawing " .. (target == LocalPlayer and "you!" or target.DisplayName)) or "Round in progress"
	if p.Action == "DrawingStart" then
		local timer = tonumber(manaValue(setting("DrawingTimer")))
		if timer then
			line ..= "  ·  " .. clockText(timer) .. " left"
		end
	end
	return name, line
end

local function beingDrawn()
	local p = phase()
	return p ~= nil and p.PlayerToDraw == LocalPlayer and p.Action == "DrawingStart"
end

-- Auto Vote. While a drawing is up for votes the game keeps your rating in the
-- local VotingHearts value (1 when the drawing shows up, 0 while voting is
-- closed, e.g. on your own drawing). About a second after each drawing it
-- reads that value as your vote and sends them all at the end of voting.
local votes = { mana = nil, lastSet = 0 }
local function heartsMana()
	if votes.mana then
		return votes.mana
	end
	local c = context()
	local group = c and rawget(c, "GameManaGroup")
	if type(group) ~= "table" then
		return nil
	end
	local ok, mana = pcall(function()
		return group.get("VotingHearts")
	end)
	if ok and type(mana) == "table" and type(mana.Set) == "function" then
		votes.mana = mana
	end
	return votes.mana
end

local function stepVote()
	if STATE.autoVote ~= true then
		return
	end
	local mana = heartsMana()
	if not mana then
		return
	end
	local now = tonumber(manaValue(mana)) or 0
	local target = math.clamp(tonumber(STATE.voteHearts) or 5, 1, 5)
	if now >= 1 and now ~= target then
		local ok = pcall(mana.Set, mana, target, true)
		if ok and os.clock() - votes.lastSet > 3 then
			votes.lastSet = os.clock()
			stats.votes += 1
			noteActivity("Voted " .. target .. " heart" .. (target == 1 and "" or "s"))
		end
	end
end

-- Stay In Rounds: the game skips AFK players when it picks who plays and who
-- gets drawn. Afk replicates from the client, so switching it back off counts.
local function stepStayIn()
	if STATE.stayIn ~= true then
		return
	end
	local afk = setting("Afk")
	if manaValue(afk) == true then
		local ok = pcall(afk.Set, afk, false)
		if ok then
			stats.unAfk += 1
			noteActivity("Turned AFK off so you stay in rounds")
		end
	end
end

-- Player helpers.
local walkSpeedsBefore = setmetatable({}, { __mode = "k" })
local function restoreWalkSpeed()
	for hum, speed in pairs(walkSpeedsBefore) do
		if hum.Parent then
			hum.WalkSpeed = speed
		end
	end
	table.clear(walkSpeedsBefore)
end
hubCleanup(restoreWalkSpeed)

local function stepSpeed()
	local _, _, hum = character()
	if hum and STATE.walkSpeed == true and not beingDrawn() and hum.WalkSpeed > 1 then
		if walkSpeedsBefore[hum] == nil then
			walkSpeedsBefore[hum] = hum.WalkSpeed
		end
		hum.WalkSpeed = STATE.speed
	end
end

-- Anti AFK. Roblox kicks after 20 idle minutes. A VirtualUser click covers
-- Roblox; a tiny mouse move through VirtualInputManager covers idle checks
-- that watch the mouse.
local pulseAntiAfk = function()
	if not running() or STATE.antiAfk ~= true then
		return false
	end
	local ok = pcall(function()
		local virtual = game:GetService("VirtualUser") :: any
		virtual:CaptureController()
		virtual:ClickButton2(Vector2.new(-1, -1))
	end)
	pcall(function()
		local vim = game:GetService("VirtualInputManager") :: any
		local at = UserInputService:GetMouseLocation()
		vim:SendMouseMoveEvent(at.X + 1, at.Y, game)
		task.wait(0.05)
		vim:SendMouseMoveEvent(at.X, at.Y, game)
	end)
	STATE.antiAfkOperational = ok
	return ok
end
trackConnection(LocalPlayer.Idled:Connect(function()
	pulseAntiAfk()
end))

local pauseGuisBefore = setmetatable({}, { __mode = "k" })
local function restorePausePopup()
	elevate()
	for gui, enabled in pairs(pauseGuisBefore) do
		if gui.Parent then
			gui.Enabled = enabled
		end
	end
	table.clear(pauseGuisBefore)
end
hubCleanup(restorePausePopup)
local function hidePausePopup()
	if STATE.noPausePopup ~= true then
		restorePausePopup()
		return
	end
	elevate()
	local pause = CoreGui:FindFirstChild("RobloxNetworkPauseNotification")
	if pause and pause:IsA("ScreenGui") then
		if pauseGuisBefore[pause] == nil then
			pauseGuisBefore[pause] = pause.Enabled
		end
		pause.Enabled = false
	end
end

local reconnectPending = false
pcall(function()
	trackConnection(GuiService.ErrorMessageChanged:Connect(function(message)
		if STATE.autoReconnect == true and reconnectPending ~= true and type(message) == "string" and message ~= "" then
			reconnectPending = true
			task.delay(2, function()
				if not running() or STATE.autoReconnect ~= true then
					reconnectPending = false
					return
				end
				local ok = pcall(function()
					TeleportService:Teleport(game.PlaceId, LocalPlayer)
				end)
				task.delay(ok and 15 or 0, function()
					reconnectPending = false
				end)
			end)
		end
	end))
end)

-- AFK Black Screen + Potato Mode (shared Zinoos version).
-- Black screen: stops drawing the world (GPU rests, PC runs cool) and covers
-- the game with black and a live summary. It sits just under the hub menu, so
-- the menu still opens on top. Potato: lowest graphics, plain materials, no
-- decals, flat water, no shadows, fog, glow, particles or lights; all of it is
-- remembered and put back when turned off.
do
	local perfRun = game:GetService("RunService")
	local perfLighting = game:GetService("Lighting")
	local perfWorkspace = game:GetService("Workspace")
	local perfPlayers = game:GetService("Players")
	local perfCore = game:GetService("CoreGui")
	local perfStarted = os.clock()
	local afkScreen = nil

	local function perfShort(value)
		if type(value) ~= "number" then
			return tostring(value)
		end
		local suffixes = { "", "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc", "Ud", "Dd", "Td" }
		local index = 1
		local number = math.abs(value)
		while number >= 1000 and index < #suffixes do
			number /= 1000
			index += 1
		end
		if index == #suffixes and number >= 1000 then
			return string.format("%.2e", value)
		end
		local text = number >= 100 and string.format("%.0f", number) or string.format("%.2f", number):gsub("%.?0+$", "")
		return (value < 0 and "-" or "") .. text .. suffixes[index]
	end

	local function perfLines()
		local status = tostring(STATE.status or "Running")
		if STATE.detail and tostring(STATE.detail) ~= "" then
			status ..= "  ·  " .. tostring(STATE.detail)
		end
		local stats = {}
		local board = perfPlayers.LocalPlayer and perfPlayers.LocalPlayer:FindFirstChild("leaderstats")
		if board then
			for _, value in ipairs(board:GetChildren()) do
				if value:IsA("ValueBase") and #stats < 3 then
					local ok, raw = pcall(function()
						return value.Value
					end)
					if ok then
						table.insert(stats, value.Name .. " " .. perfShort(tonumber(raw) or raw))
					end
				end
			end
		end
		local seconds = math.floor(os.clock() - perfStarted)
		local uptime = string.format("Running %d:%02d:%02d", seconds // 3600, (seconds % 3600) // 60, seconds % 60)
		return { status, table.concat(stats, "   ·   "), uptime }
	end

	local function perfParent()
		local ok, hidden = pcall(function()
			return typeof(gethui) == "function" and gethui() or nil
		end)
		return ok and hidden or perfCore
	end

	-- Just under the hub's menu (WindUI), wherever it lives.
	local function perfOrder(parent)
		local wind = parent:FindFirstChild("WindUI") or perfCore:FindFirstChild("WindUI", true)
		if wind and wind:IsA("ScreenGui") then
			return wind.DisplayOrder - 1
		end
		return 0
	end

	local function destroyScreen()
		if afkScreen then
			local gui = afkScreen
			afkScreen = nil
			pcall(function()
				gui:Destroy()
			end)
		end
	end

	local function buildScreen()
		local parent = perfParent()
		local gui = Instance.new("ScreenGui")
		gui.Name = "ZinoosAfkScreen"
		gui.IgnoreGuiInset = true
		gui.ResetOnSpawn = false
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		gui.DisplayOrder = perfOrder(parent)
		local back = Instance.new("Frame")
		back.Size = UDim2.fromScale(1, 1)
		back.BackgroundColor3 = Color3.new(0, 0, 0)
		back.BorderSizePixel = 0
		back.Active = true
		back.Parent = gui
		local function label(y, size, color, bold)
			local text = Instance.new("TextLabel")
			text.BackgroundTransparency = 1
			text.AnchorPoint = Vector2.new(0.5, 0.5)
			text.Position = UDim2.fromScale(0.5, y)
			text.Size = UDim2.new(0.9, 0, 0, size + 8)
			text.Font = bold and Enum.Font.GothamBold or Enum.Font.GothamMedium
			text.TextSize = size
			text.TextColor3 = color
			text.TextWrapped = true
			text.Text = ""
			text.Parent = back
			return text
		end
		label(0.38, 30, Color3.fromRGB(162, 75, 255), true).Text = "ZINOOS HUB"
		label(0.43, 13, Color3.fromRGB(150, 150, 160), true).Text = "AFK MODE  ·  THE HUB IS STILL RUNNING"
		local rows = {
			label(0.50, 18, Color3.fromRGB(235, 235, 245)),
			label(0.55, 17, Color3.fromRGB(195, 195, 210)),
			label(0.60, 15, Color3.fromRGB(150, 150, 165)),
		}
		label(0.68, 13, Color3.fromRGB(115, 115, 130)).Text = "Open the hub to turn off AFK Black Screen."
		gui.Parent = parent
		afkScreen = gui
		task.spawn(function()
			while afkScreen == gui and gui.Parent and running() do
				local ok, lines = pcall(perfLines)
				if ok then
					for index, row in ipairs(rows) do
						row.Text = lines[index] or ""
					end
				end
				-- The menu may be built after the black screen: stay under it.
				pcall(function()
					local order = perfOrder(gui.Parent)
					if gui.DisplayOrder ~= order then
						gui.DisplayOrder = order
					end
				end)
				task.wait(1)
			end
		end)
	end

	function STATE.apply3d()
		local on = STATE.disable3d == true and running()
		pcall(function()
			perfRun:Set3dRenderingEnabled(not on)
		end)
		if on and not (afkScreen and afkScreen.Parent) then
			pcall(buildScreen)
		elseif not on then
			destroyScreen()
		end
	end

	local POTATO_EFFECTS = {
		ParticleEmitter = true, Trail = true, Beam = true, Smoke = true, Fire = true, Sparkles = true,
		PointLight = true, SpotLight = true, SurfaceLight = true,
		BloomEffect = true, BlurEffect = true, SunRaysEffect = true, DepthOfFieldEffect = true, ColorCorrectionEffect = true,
	}
	local potato = nil

	local function potatoOne(profile, instance)
		if potato ~= profile then
			return
		end
		local class = instance.ClassName
		if POTATO_EFFECTS[class] then
			local ok, enabled = pcall(function()
				return instance.Enabled
			end)
			if ok and enabled then
				profile.enabled[instance] = true
				pcall(function()
					instance.Enabled = false
				end)
			end
		elseif instance:IsA("BasePart") then
			if profile.parts[instance] == nil then
				local ok, saved = pcall(function()
					return { instance.Material, instance.Reflectance, instance.CastShadow }
				end)
				if ok then
					profile.parts[instance] = saved
					pcall(function()
						instance.Material = Enum.Material.SmoothPlastic
						instance.Reflectance = 0
						instance.CastShadow = false
					end)
				end
			end
		elseif class == "Decal" or class == "Texture" then
			if profile.decals[instance] == nil then
				profile.decals[instance] = instance.Transparency
				pcall(function()
					instance.Transparency = 1
				end)
			end
		elseif class == "Atmosphere" then
			if profile.atmosphere[instance] == nil then
				profile.atmosphere[instance] = { instance.Density, instance.Haze, instance.Glare }
				pcall(function()
					instance.Density = 0
					instance.Haze = 0
					instance.Glare = 0
				end)
			end
		end
	end

	function STATE.applyFpsBoost()
		if STATE.fpsBoost == true and running() then
			if potato then
				return
			end
			local weak = { __mode = "k" }
			local profile = {
				enabled = setmetatable({}, weak),
				parts = setmetatable({}, weak),
				decals = setmetatable({}, weak),
				atmosphere = setmetatable({}, weak),
				connections = {},
			}
			potato = profile
			pcall(function()
				profile.quality = settings().Rendering.QualityLevel
				settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
			end)
			pcall(function()
				profile.shadows = perfLighting.GlobalShadows
				perfLighting.GlobalShadows = false
			end)
			pcall(function()
				local terrain = perfWorkspace.Terrain
				profile.water = { terrain.WaterWaveSize, terrain.WaterWaveSpeed, terrain.WaterReflectance }
				terrain.WaterWaveSize = 0
				terrain.WaterWaveSpeed = 0
				terrain.WaterReflectance = 0
			end)
			for _, root in ipairs({ perfWorkspace, perfLighting }) do
				table.insert(profile.connections, root.DescendantAdded:Connect(function(instance)
					task.defer(potatoOne, profile, instance)
				end))
			end
			task.spawn(function()
				local stack = { perfWorkspace, perfLighting }
				local done = 0
				while #stack > 0 and potato == profile do
					local current = table.remove(stack)
					local ok, children = pcall(current.GetChildren, current)
					if ok then
						for _, child in ipairs(children) do
							stack[#stack + 1] = child
							potatoOne(profile, child)
							done += 1
							if done % 400 == 0 then
								perfRun.Heartbeat:Wait()
							end
						end
					end
				end
			end)
		elseif potato then
			local profile = potato
			potato = nil
			for _, connection in ipairs(profile.connections) do
				pcall(function()
					connection:Disconnect()
				end)
			end
			pcall(function()
				if profile.quality then
					settings().Rendering.QualityLevel = profile.quality
				end
				if profile.shadows ~= nil then
					perfLighting.GlobalShadows = profile.shadows
				end
				if profile.water then
					local terrain = perfWorkspace.Terrain
					terrain.WaterWaveSize = profile.water[1]
					terrain.WaterWaveSpeed = profile.water[2]
					terrain.WaterReflectance = profile.water[3]
				end
			end)
			task.spawn(function()
				local done = 0
				local function step()
					done += 1
					if done % 400 == 0 then
						perfRun.Heartbeat:Wait()
					end
				end
				for instance in pairs(profile.enabled) do
					pcall(function()
						instance.Enabled = true
					end)
					step()
				end
				for part, saved in pairs(profile.parts) do
					pcall(function()
						part.Material = saved[1]
						part.Reflectance = saved[2]
						part.CastShadow = saved[3]
					end)
					step()
				end
				for decal, transparency in pairs(profile.decals) do
					pcall(function()
						decal.Transparency = transparency
					end)
					step()
				end
				for atmosphere, saved in pairs(profile.atmosphere) do
					pcall(function()
						atmosphere.Density = saved[1]
						atmosphere.Haze = saved[2]
						atmosphere.Glare = saved[3]
					end)
				end
			end)
		end
	end

	hubCleanup(function()
		pcall(function()
			perfRun:Set3dRenderingEnabled(true)
		end)
		destroyScreen()
		STATE.fpsBoost = false
		STATE.applyFpsBoost()
	end)
end

function STATE.rejoin()
	pcall(function()
		TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
	end)
end

local function publicServers()
	local ok, body = pcall(function()
		return game:HttpGet("https://games.roblox.com/v1/games/" .. tostring(game.PlaceId) .. "/servers/Public?sortOrder=Asc&limit=100")
	end)
	local decoded = ok and select(2, pcall(HttpService.JSONDecode, HttpService, body))
	local list = {}
	for _, server in ipairs(type(decoded) == "table" and decoded.data or {}) do
		if server.id ~= game.JobId and (tonumber(server.playing) or 0) < (tonumber(server.maxPlayers) or 0) then
			list[#list + 1] = server
		end
	end
	return list
end

function STATE.hop(lowest)
	local list = publicServers()
	if #list == 0 then
		return false
	end
	local pick = list[math.random(1, #list)]
	if lowest then
		table.sort(list, function(a, b)
			return (tonumber(a.playing) or 0) < (tonumber(b.playing) or 0)
		end)
		pick = list[1]
	end
	pcall(function()
		TeleportService:TeleportToPlaceInstance(game.PlaceId, pick.id, LocalPlayer)
	end)
	return true
end

-- The dashboard is the same WindUI window the other Zinoos games use.
local WINDUI_URL = "https://github.com/Footagesus/WindUI/releases/download/1.6.66/main.lua"

local function loadWindUI()
	local caches = type(genv.ZinoosWindUISources) == "table" and genv.ZinoosWindUISources or {}
	genv.ZinoosWindUISources = caches
	local source = caches[WINDUI_URL]
	if type(source) ~= "string" or #source < 1000 then
		local ok, body = pcall(function()
			return game:HttpGet(WINDUI_URL)
		end)
		elevate()
		if not ok or type(body) ~= "string" or #body < 1000 then
			return nil, "download failed"
		end
		source = body
		caches[WINDUI_URL] = source
	end
	local chunk, compileError = loadstring(source, "=WindUI")
	if not chunk then
		caches[WINDUI_URL] = nil
		return nil, compileError
	end
	local ok, library = pcall(chunk)
	elevate()
	if not ok or type(library) ~= "table" then
		caches[WINDUI_URL] = nil
		return nil, tostring(library)
	end
	return library
end

local ZINOOS_THEME = {
	Name = "Zinoos",
	Accent = Color3.fromHex("#1c1733"),
	Dialog = Color3.fromHex("#15111f"),
	Outline = Color3.fromHex("#FFFFFF"),
	Text = Color3.fromHex("#F5F7FB"),
	Placeholder = Color3.fromHex("#9BA8BA"),
	Background = Color3.fromHex("#0d0b14"),
	Button = Color3.fromHex("#5b4bb5"),
	Icon = Color3.fromHex("#b4a7ff"),
	Toggle = Color3.fromHex("#8268FF"),
	Slider = Color3.fromHex("#8268FF"),
	Checkbox = Color3.fromHex("#8268FF"),
	PanelBackground = Color3.fromHex("#FFFFFF"),
	PanelBackgroundTransparency = 0.96,
	SliderIcon = Color3.fromHex("#908F95"),
	Primary = Color3.fromHex("#8268FF"),
	LabelBackground = Color3.fromHex("#000000"),
	LabelBackgroundTransparency = 0.83,
	ElementBackground = Color3.fromHex("#1a1628"),
	ElementBackgroundTransparency = 0,
}

local function installHub()
	elevate()

	local WindUI, loadError = loadWindUI()
	if not WindUI then
		warn("[Zinoos hub] Menu could not load (" .. tostring(loadError) .. "). Automation is still running with your saved settings.")
		return
	end
	pcall(WindUI.AddTheme, WindUI, ZINOOS_THEME)
	pcall(WindUI.SetNotificationLower, WindUI, true)
	elevate()

	local camera = Workspace.CurrentCamera
	local view = camera and camera.ViewportSize or Vector2.new(1280, 720)
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local small = touch or view.X < 900 or view.Y < 560
	local themeName = type(STATE.windTheme) == "string" and STATE.windTheme ~= "" and STATE.windTheme or "Zinoos"
	if type(WindUI.Themes) == "table" and WindUI.Themes[themeName] == nil then
		themeName = "Zinoos"
	end

	local Window = WindUI:CreateWindow({
		Title = "Zinoos Hub",
		Icon = "sparkles",
		Author = "Draw Me!",
		Folder = "ZinoosHub",
		Size = small and UDim2.fromOffset(520, 330) or UDim2.fromOffset(720, 520),
		MinSize = small and Vector2.new(420, 260) or Vector2.new(560, 360),
		MaxSize = Vector2.new(900, 620),
		Theme = themeName,
		Resizable = true,
		SideBarWidth = small and 150 or 190,
		HideSearchBar = false,
		ScrollBarEnabled = not small,
		AutoScale = true,
		ToggleKey = Enum.KeyCode[STATE.toggleKey] or Enum.KeyCode.RightControl,
		User = { Enabled = true, Anonymous = false },
		OpenButton = {
			Title = "Zinoos Hub",
			Icon = "sparkles",
			CornerRadius = UDim.new(1, 0),
			StrokeThickness = 2,
			Color = ColorSequence.new(Color3.fromHex("8268FF"), Color3.fromHex("C084FC")),
			OnlyMobile = false,
			Enabled = true,
			Draggable = true,
			Position = UDim2.new(0.5, 0, 0, 6),
		},
	})
	elevate()
	if not Window then
		warn("[Zinoos hub] Menu window could not be created.")
		return
	end

	local okFit, fitScale = pcall(Window.GetUIScale, Window)
	fitScale = okFit and tonumber(fitScale) or 1
	local SIZE_FACTORS = { Compact = 0.94, Normal = 1, Large = 1.08 }
	do
		local scale = fitScale * (SIZE_FACTORS[STATE.hubSize] or 1)
		if small then
			scale = math.min(scale, fitScale)
		end
		if math.abs(scale - fitScale) > 0.001 then
			pcall(Window.SetUIScale, Window, scale)
		end
		elevate()
	end
	pcall(Window.Tag, Window, { Title = "v" .. tostring(STATE.version or "1.0.0"), Color = Color3.fromHex("#8268FF") })
	if STATE.admin then
		pcall(Window.Tag, Window, { Title = "Admin", Color = Color3.fromHex("#F6BE3A") })
	end

	local windowGone = false
	hubCleanup(function()
		if not windowGone then
			windowGone = true
			elevate()
			pcall(Window.Destroy, Window)
		end
		for _, name in ipairs({ "ScreenGui", "NotificationGui", "DropdownGui", "TooltipGui" }) do
			local layer = WindUI[name]
			if typeof(layer) == "Instance" then
				pcall(layer.Destroy, layer)
			end
		end
		STATE.toast = nil
	end)

	local function rebuildMenu()
		if windowGone then
			return
		end
		windowGone = true
		elevate()
		pcall(Window.Destroy, Window)
		task.delay(0.35, function()
			if running() then
				elevate()
				local ok, err = pcall(installHub)
				if not ok then
					warn("[Zinoos hub] Menu rebuild failed: " .. tostring(err))
				end
			end
		end)
	end
	pcall(Window.OnDestroy, Window, function()
		if not windowGone then
			windowGone = true
			if running() then
				task.defer(unloadHub)
			end
		end
	end)

	STATE.toast = function(entry)
		task.spawn(function()
			elevate()
			pcall(WindUI.Notify, WindUI, {
				Title = tostring(entry.title),
				Content = tostring(entry.message),
				Icon = "bell",
				Duration = 4.5,
			})
		end)
		return true
	end

	local streamer = { names = {}, boards = {}, images = {}, watched = {}, conns = {} }
	local function maskNames(hide)
		local aliases = {}
		if type(LocalPlayer.Name) == "string" and #LocalPlayer.Name >= 4 then
			table.insert(aliases, LocalPlayer.Name)
		end
		if type(LocalPlayer.DisplayName) == "string" and #LocalPlayer.DisplayName >= 4 and LocalPlayer.DisplayName ~= LocalPlayer.Name then
			table.insert(aliases, LocalPlayer.DisplayName)
		end
		local userId = tostring(LocalPlayer.UserId)
		local function isPlayerThumb(image)
			local at = string.find(image, userId, 1, true)
			if not at then
				return false
			end
			local after = string.sub(image, at + #userId, at + #userId)
			return after == "" or string.match(after, "%d") == nil
		end
		local function hideInText(text)
			local changed = false
			for _, name in ipairs(aliases) do
				if string.find(text, name, 1, true) then
					local parts = {}
					local startAt = 1
					while true do
						local found = string.find(text, name, startAt, true)
						if not found then
							table.insert(parts, string.sub(text, startAt))
							break
						end
						table.insert(parts, string.sub(text, startAt, found - 1))
						table.insert(parts, "Anonymous")
						startAt = found + #name
						changed = true
					end
					text = table.concat(parts)
				end
			end
			return text, changed
		end
		local function cover(inst)
			if inst:IsA("TextLabel") or inst:IsA("TextButton") or inst:IsA("TextBox") then
				local text, changed = hideInText(inst.Text)
				if changed then
					if streamer.names[inst] == nil then
						streamer.names[inst] = inst.Text
					end
					inst.Text = text
				end
			elseif (inst:IsA("ImageLabel") or inst:IsA("ImageButton")) and type(inst.Image) == "string" and isPlayerThumb(inst.Image) then
				if streamer.images[inst] == nil then
					streamer.images[inst] = inst.Image
				end
				inst.Image = "rbxthumb://type=AvatarHeadShot&id=1&w=420&h=420"
			end
		end
		local function scan(root)
			if typeof(root) ~= "Instance" then
				return
			end
			for _, inst in root:GetDescendants() do
				cover(inst)
			end
		end
		local function scanHubs(root)
			if typeof(root) ~= "Instance" then
				return
			end
			for _, child in root:GetChildren() do
				if child:IsA("ScreenGui") and string.sub(child.Name, 1, 6) == "Zinoos" then
					scan(child)
				end
			end
		end
		local function watch(root)
			if typeof(root) ~= "Instance" or streamer.watched[root] then
				return
			end
			streamer.watched[root] = true
			local conn = root.DescendantAdded:Connect(function(inst)
				if STATE.streamerMode == true then
					cover(inst)
				end
			end)
			table.insert(streamer.conns, conn)
		end
		local function hold()
			for inst in pairs(streamer.names) do
				if typeof(inst) ~= "Instance" or inst.Parent == nil then
					streamer.names[inst] = nil
				else
					local text, changed = hideInText(inst.Text)
					if changed and inst.Text ~= text then
						inst.Text = text
					end
				end
			end
			for inst in pairs(streamer.images) do
				if typeof(inst) ~= "Instance" or inst.Parent == nil then
					streamer.images[inst] = nil
				elseif type(inst.Image) == "string" and isPlayerThumb(inst.Image) then
					inst.Image = "rbxthumb://type=AvatarHeadShot&id=1&w=420&h=420"
				end
			end
			for board in pairs(streamer.boards) do
				if typeof(board) ~= "Instance" or board.Parent == nil then
					streamer.boards[board] = nil
				elseif board.Enabled then
					board.Enabled = false
				end
			end
			local character = LocalPlayer.Character
			local hum = character and character:FindFirstChildOfClass("Humanoid")
			if hum and hum.DisplayDistanceType ~= Enum.HumanoidDisplayDistanceType.None then
				hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			end
		end
		local function bindHold()
			if streamer.step then
				return
			end
			local runService = game:GetService("RunService")
			local stepName = "ZinoosStreamer" .. tostring(os.clock())
			streamer.step = stepName
			runService:BindToRenderStep(stepName, Enum.RenderPriority.Last.Value, function()
				if not running() or STATE.streamerMode ~= true then
					pcall(function()
						runService:UnbindFromRenderStep(stepName)
					end)
					if streamer.step == stepName then
						streamer.step = nil
					end
					return
				end
				hold()
			end)
		end
		local function unbindHold()
			if not streamer.step then
				return
			end
			local stepName = streamer.step
			streamer.step = nil
			pcall(function()
				game:GetService("RunService"):UnbindFromRenderStep(stepName)
			end)
		end
		if hide then
			for inst in pairs(streamer.names) do
				if typeof(inst) ~= "Instance" or inst.Parent == nil then
					streamer.names[inst] = nil
				end
			end
			for inst in pairs(streamer.images) do
				if typeof(inst) ~= "Instance" or inst.Parent == nil then
					streamer.images[inst] = nil
				end
			end
			if type(Window) == "table" and streamer.anon ~= true then
				local user = Window.User
				if type(user) == "table" and type(user.SetAnonymous) == "function" then
					pcall(user.SetAnonymous, user, true)
					streamer.anon = true
				end
			end
			local core = game:GetService("CoreGui")
			local playerGui = LocalPlayer:FindFirstChild("PlayerGui")
			scan(playerGui)
			scan(core:FindFirstChild("PlayerList"))
			scan(core:FindFirstChild("ExperienceChat"))
			local robloxGui = core:FindFirstChild("RobloxGui")
			scan(robloxGui and robloxGui:FindFirstChild("WindUI"))
			scanHubs(core)
			if typeof(gethui) == "function" then
				pcall(function()
					scanHubs(gethui())
				end)
			end
			watch(playerGui)
			watch(core:FindFirstChild("PlayerList"))
			watch(robloxGui and robloxGui:FindFirstChild("WindUI"))
			watch(LocalPlayer.Character)
			local function pin(label, original)
				if typeof(label) ~= "Instance" or not (label:IsA("TextLabel") or label:IsA("TextButton") or label:IsA("TextBox")) then
					return
				end
				if streamer.names[label] == nil then
					streamer.names[label] = original or label.Text
				end
				local text, changed = hideInText(label.Text)
				if changed then
					label.Text = text
				end
			end
			if robloxGui then
				local wind = robloxGui:FindFirstChild("WindUI")
				if wind then
					pin(wind:FindFirstChild("DisplayName", true), LocalPlayer.DisplayName)
					pin(wind:FindFirstChild("UserName", true), LocalPlayer.Name)
				end
			end
			local list = core:FindFirstChild("PlayerList")
			if list then
				local id = tostring(LocalPlayer.UserId)
				for _, inst in list:GetDescendants() do
					if inst:IsA("TextLabel") and string.find(inst:GetFullName(), id, 1, true) then
						pin(inst, LocalPlayer.DisplayName)
					end
				end
			end
			if not streamer.charHook then
				streamer.charHook = LocalPlayer.CharacterAdded:Connect(function(character)
					if STATE.streamerMode == true then
						watch(character)
					end
				end)
			end
			bindHold()
			local character = LocalPlayer.Character
			local hum = character and character:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			end
			if character then
				for _, board in character:GetDescendants() do
					if board:IsA("BillboardGui") and board.Enabled then
						board.Enabled = false
						streamer.boards[board] = true
					end
				end
			end
		else
			unbindHold()
			for _, conn in ipairs(streamer.conns) do
				pcall(function()
					conn:Disconnect()
				end)
			end
			table.clear(streamer.conns)
			table.clear(streamer.watched)
			if streamer.charHook then
				pcall(function()
					streamer.charHook:Disconnect()
				end)
				streamer.charHook = nil
			end
			streamer.anon = false
			if type(Window) == "table" then
				local user = Window.User
				if type(user) == "table" and type(user.SetAnonymous) == "function" then
					pcall(user.SetAnonymous, user, false)
				end
			end
			for inst, text in pairs(streamer.names) do
				if typeof(inst) == "Instance" and inst.Parent then
					inst.Text = text
				end
			end
			table.clear(streamer.names)
			for inst, image in pairs(streamer.images) do
				if typeof(inst) == "Instance" and inst.Parent then
					inst.Image = image
				end
			end
			table.clear(streamer.images)
			for board in pairs(streamer.boards) do
				if typeof(board) == "Instance" and board.Parent then
					board.Enabled = true
				end
			end
			table.clear(streamer.boards)
			local character = LocalPlayer.Character
			local hum = character and character:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
			end
		end
	end
	local function applyStreamer(on)
		maskNames(on == true)
	end
	STATE.applyStreamer = applyStreamer
	task.spawn(function()
		while running() do
			if STATE.streamerMode == true then
				maskNames(true)
			end
			task.wait(1)
		end
	end)

	local function onToggle(key, on)
		STATE[key] = on
		if key == "streamerMode" and STATE.applyStreamer then
			STATE.applyStreamer(on)
		end
		if key == "antiAfk" and on then
			task.defer(pulseAntiAfk)
		elseif key == "disable3d" then
			STATE.apply3d()
		elseif key == "fpsBoost" then
			STATE.applyFpsBoost()
		elseif key == "noPausePopup" then
			hidePausePopup()
		elseif key == "walkSpeed" and not on then
			restoreWalkSpeed()
		elseif key == "stayIn" and on then
			task.spawn(stepStayIn)
		end
		elevate()
		saveConfig()
	end

	local function toggle(parent, title, key, desc)
		if type(parent) ~= "table" or type(parent.Toggle) ~= "function" then
			return nil
		end
		elevate()
		local ok, element = pcall(function()
			return parent:Toggle({
				Title = title,
				Desc = desc,
				Value = STATE[key] == true,
				Callback = function(value)
					value = value == true
					if (STATE[key] == true) == value then
						return
					end
					elevate()
					onToggle(key, value)
				end,
			})
		end)
		if not ok or type(element) ~= "table" then
			warn("[Zinoos hub] " .. title .. " failed: " .. tostring(element))
			return nil
		end
		STATE.toggleControls[key] = element
		return element
	end

	local function syncToggle(key)
		local element = STATE.toggleControls[key]
		if type(element) == "table" and element.Value ~= (STATE[key] == true) then
			elevate()
			pcall(element.Set, element, STATE[key] == true, false)
		end
	end

	local function choice(parent, title, desc, options, getValue, setValue)
		if type(parent) ~= "table" or type(parent.Dropdown) ~= "function" then
			return nil
		end
		elevate()
		local ok, element = pcall(function()
			return parent:Dropdown({
				Title = title,
				Desc = desc,
				Values = options,
				Value = getValue(),
				Callback = function(value)
					if type(value) == "table" then
						value = value.Title or value.Name
					end
					if type(value) ~= "string" or value == getValue() then
						return
					end
					elevate()
					setValue(value)
					saveConfig()
				end,
			})
		end)
		if not ok or type(element) ~= "table" then
			warn("[Zinoos hub] " .. title .. " failed: " .. tostring(element))
			return nil
		end
		return element
	end

	local sections = {}
	local paragraphSection = {}
	local pendingReflow = {}
	local function isShown(box)
		local frame = typeof(box.ElementFrame) == "Instance" and box.ElementFrame or nil
		if not frame or not frame.Parent then
			return false
		end
		local node = frame
		while node and not node:IsA("ScreenGui") do
			if node:IsA("GuiObject") and not node.Visible then
				return false
			end
			node = node.Parent
		end
		return node ~= nil and node.Enabled
	end
	local function reflow(box)
		elevate()
		if not box or windowGone or box.Opened ~= true or not isShown(box) then
			return
		end
		pcall(box.Open, box, true)
	end
	local function reflowShown()
		for _, box in ipairs(sections) do
			reflow(box)
		end
	end
	local function queueReflow(box)
		if not box or pendingReflow[box] then
			return
		end
		pendingReflow[box] = true
		task.delay(0.1, function()
			pendingReflow[box] = nil
			reflow(box)
		end)
	end

	local liveText = {}
	local function info(parent, title, text)
		if type(parent) ~= "table" or type(parent.Paragraph) ~= "function" then
			return nil
		end
		elevate()
		local ok, paragraph = pcall(function()
			return parent:Paragraph({ Title = title, Desc = text })
		end)
		if not ok or type(paragraph) ~= "table" then
			warn("[Zinoos hub] " .. title .. " failed: " .. tostring(paragraph))
			return nil
		end
		liveText[paragraph] = text
		if parent.__type == "Section" then
			paragraphSection[paragraph] = parent
		end
		return paragraph
	end
	local function setInfo(paragraph, text)
		if paragraph and liveText[paragraph] ~= text then
			liveText[paragraph] = text
			elevate()
			pcall(paragraph.SetDesc, paragraph, text)
			queueReflow(paragraphSection[paragraph])
		end
	end

	local function button(parent, title, desc, icon, callback)
		if type(parent) ~= "table" or type(parent.Button) ~= "function" then
			return nil
		end
		elevate()
		local ok, element = pcall(function()
			return parent:Button({
				Title = title,
				Desc = desc,
				Icon = icon,
				Callback = function()
					elevate()
					local ran, err = pcall(callback)
					if not ran then
						notify(title .. " failed", tostring(err))
					end
				end,
			})
		end)
		if not ok or type(element) ~= "table" then
			warn("[Zinoos hub] " .. title .. " failed: " .. tostring(element))
			return nil
		end
		return element
	end

	local function section(tab, title, icon)
		if type(tab) ~= "table" or type(tab.Section) ~= "function" then
			return nil
		end
		elevate()
		local ok, box = pcall(function()
			return tab:Section({ Title = title, Icon = icon, Box = true, Opened = true })
		end)
		if not ok or type(box) ~= "table" then
			warn("[Zinoos hub] " .. title .. " failed: " .. tostring(box))
			return nil
		end
		table.insert(sections, box)
		return box
	end

	local function confirm(title, content, onYes)
		local ok = pcall(Window.Dialog, Window, {
			Title = title,
			Content = content,
			Buttons = {
				{ Title = "Cancel", Variant = "Secondary", Callback = function() end },
				{ Title = "Confirm", Variant = "Primary", Callback = function()
					elevate()
					onYes()
				end },
			},
		})
		if not ok then
			onYes()
		end
	end

	local homeTab = Window:Tab({ Title = "Home", Icon = "house" })
	local playTab = Window:Tab({ Title = "Rounds", Icon = "palette" })
	local playerTab = Window:Tab({ Title = "Player", Icon = "user" })
	local settingsTab = Window:Tab({ Title = "Settings", Icon = "settings" })
	elevate()

	local function card(parent, title, text, icon, color, buttons)
		if type(parent) ~= "table" or type(parent.Paragraph) ~= "function" then
			return nil
		end
		elevate()
		local ok, paragraph = pcall(function()
			return parent:Paragraph({
				Title = title,
				Desc = text,
				Image = icon,
				ImageSize = 22,
				Color = color,
				Buttons = buttons,
			})
		end)
		if not ok or type(paragraph) ~= "table" then
			return info(parent, title, text)
		end
		liveText[paragraph] = text
		return paragraph
	end
	local function setCardTitle(paragraph, title)
		if paragraph and paragraph.__zTitle ~= title then
			paragraph.__zTitle = title
			elevate()
			pcall(paragraph.SetTitle, paragraph, title)
		end
	end
	local overview = card(homeTab, "Starting", "Loading your stats...", "activity", Color3.fromHex("#8268FF"), {
		{
			Title = "Recommended Settings",
			Icon = "sparkles",
			Callback = function()
				elevate()
				confirm("Use the recommended settings?", "Puts every feature back to the hub's recommended setup. Your walk speed and look settings stay as they are.", function()
					for key, value in pairs(STATE.recommended or {}) do
						STATE[key] = value
					end
					saveConfig()
					notify("Recommended settings on", "")
					rebuildMenu()
				end)
			end,
		},
	})
	local roundCard = card(homeTab, "Round", "Checking...", "palette", Color3.fromHex("#F472B6"))
	local activityInfo = card(homeTab, "Activity", "Waiting for the next thing the hub does.", "list")

	local voteInfo
	do
		local voteBox = section(playTab, "Voting", "heart")
		toggle(voteBox, "Auto Vote", "autoVote", "Rates every drawing for you while voting is open, so you never sit a vote out. Your own drawing is skipped by the game")
		choice(voteBox, "Hearts To Give", "1 to 5 hearts for each drawing", HEART_OPTIONS, function()
			return tostring(STATE.voteHearts)
		end, function(option)
			STATE.voteHearts = tonumber(option) or STATE.voteHearts
		end)
		voteInfo = info(voteBox, "Votes", "Checking...")

		local roundBox = section(playTab, "Staying In", "users")
		toggle(roundBox, "Stay In Rounds", "stayIn", "Turns the game's AFK mode back off if it comes on, so you keep playing rounds and can still get drawn")
		info(roundBox, "Good to know", "When time runs out the game submits whatever is on your canvas by itself, so you never miss a round.")
	end

	do
		local moveBox = section(playerTab, "Movement", "footprints")
		toggle(moveBox, "Custom Walk Speed", "walkSpeed", "Off while you are the one being drawn (the game holds you still)")
		choice(moveBox, "Walk Speed", "16 is the normal speed", SPEED_OPTIONS, function()
			return tostring(STATE.speed)
		end, function(option)
			STATE.speed = tonumber(option) or STATE.speed
		end)

		local clientBox = section(playerTab, "Performance & AFK", "cpu")
		toggle(clientBox, "Anti AFK", "antiAfk", "Stops Roblox's 20 minute kick")
		toggle(clientBox, "Auto Reconnect on Kick", "autoReconnect")
		toggle(clientBox, "Hide Roblox Pause Popup", "noPausePopup")
		toggle(clientBox, "Potato Mode", "fpsBoost", "Lowest graphics: plain materials, no decals, flat water, no shadows, fog, glow, particles or lights. Turn off to get it all back")
		toggle(clientBox, "AFK Black Screen", "disable3d", "Black screen with your stats while you AFK: stops drawing the world so your PC runs cool. The hub still opens on top")

		local serverBox = section(playerTab, "Server", "server")
		info(serverBox, "This Server", "Job " .. string.sub(game.JobId, 1, 8) .. "... · Place " .. tostring(game.PlaceId))
		button(serverBox, "Rejoin", nil, "rotate-ccw", function()
			STATE.rejoin()
		end)
		button(serverBox, "Server Hop", nil, "shuffle", function()
			if not STATE.hop(false) then
				notify("No other server found", "Try again in a moment")
			end
		end)
		button(serverBox, "Lowest Player Server", nil, "users", function()
			if not STATE.hop(true) then
				notify("No other server found", "Try again in a moment")
			end
		end)
		button(serverBox, "Copy Job ID", nil, "copy", function()
			if typeof(setclipboard) == "function" and pcall(setclipboard, game.JobId) then
				notify("Job ID copied", game.JobId)
			else
				notify("Copy is not available", game.JobId)
			end
		end)
	end

	do
		local lookBox = section(settingsTab, "Look", "palette")
		local themes = { "Zinoos" }
		local okThemes, list = pcall(WindUI.GetThemes, WindUI)
		if okThemes and type(list) == "table" then
			for key, value in pairs(list) do
				local name = type(key) == "string" and key or value
				if type(name) == "string" and name ~= "Zinoos" and not table.find(themes, name) then
					table.insert(themes, name)
				end
			end
			table.sort(themes, function(a, b)
				if a == "Zinoos" then
					return true
				end
				if b == "Zinoos" then
					return false
				end
				return a < b
			end)
		end
		choice(lookBox, "Theme", nil, themes, function()
			return themeName
		end, function(option)
			themeName = option
			STATE.windTheme = option
			pcall(WindUI.SetTheme, WindUI, option)
		end)
		choice(lookBox, "Menu Size", nil, { "Compact", "Normal", "Large" }, function()
			return STATE.hubSize or "Compact"
		end, function(option)
			STATE.hubSize = option
			saveConfig()
			rebuildMenu()
		end)
		choice(lookBox, "Open / Close Key (PC)", nil, KEY_OPTIONS, function()
			return STATE.toggleKey
		end, function(option)
			STATE.toggleKey = option
			pcall(Window.SetToggleKey, Window, Enum.KeyCode[option])
		end)
		toggle(lookBox, "Start Hidden", "hideOnStart", "Opens with the key or the Zinoos button")
		toggle(lookBox, "Streamer Mode", "streamerMode", "Hides your username and display name on the hub, the player list and your nametag")
		toggle(lookBox, "Hub Notifications", "notifications")

		local configBox = section(settingsTab, "Config", "save")
		info(configBox, "Saving", "Changes save automatically for this Roblox account.")
		button(configBox, "Save Now", nil, "save", function()
			saveConfig()
			notify("Saved", "Settings saved for " .. LocalPlayer.DisplayName)
		end)

		local communityBox = section(settingsTab, "Community", "message-circle")
		button(communityBox, "Copy Discord Invite", "discord.gg/94pC3T6NZG", "copy", function()
			local invite = "https://discord.gg/94pC3T6NZG"
			if typeof(setclipboard) == "function" and pcall(setclipboard, invite) then
				notify("Invite copied", "Paste it in your browser")
			else
				notify("Discord invite", invite)
			end
		end)
		button(communityBox, "Unload Hub", "Stops everything and removes the menu", "log-out", function()
			confirm("Unload Zinoos Hub?", "All automation stops until you run the loader again.", function()
				task.defer(unloadHub)
			end)
		end)
	end

	pcall(Window.SelectTab, Window, 1)
	for _, delay in ipairs({ 0.2, 0.6, 1.5 }) do
		task.delay(delay, reflowShown)
	end
	local tabModule = Window.TabModule
	if type(tabModule) == "table" and type(tabModule.OnChange) == "function" then
		local previous = tabModule.OnChangeFunc
		pcall(tabModule.OnChange, tabModule, function(...)
			if type(previous) == "function" then
				pcall(previous, ...)
			end
			task.delay(0.15, reflowShown)
			task.delay(0.5, reflowShown)
		end)
	end

	local sessionStarted = os.time()
	local function refresh()
		local elapsed = math.max(0, os.time() - sessionStarted)
		elevate()
		local chance = tonumber(manaValue(setting("DrawnChance"))) or 0
		local afk = manaValue(setting("Afk")) == true
		local dont = manaValue(setting("DontGetDrawn")) == true
		STATE.status = context() and "Running" or "Waiting for the game"
		setInfo(overview, string.format(
			"Likes %s  ·  Coins %s  ·  Wins %s\nRounds %s  ·  Drawings %s\nChance to be drawn %s%s  ·  Session %s",
			shortNumber(stat("Likes")),
			shortNumber(stat("Coins")),
			shortNumber(stat("Wins")),
			shortNumber(stat("Rounds")),
			shortNumber(stat("Played_Total")),
			string.format("%.1f%%", chance * 100),
			dont and " (Don't Get Drawn is on)" or (afk and " (you are AFK)" or ""),
			clockText(elapsed)
		))
		local name, line = roundText()
		setCardTitle(roundCard, "Round: " .. name)
		setInfo(roundCard, line)
		local lines = {
			string.format("Votes given %d  ·  AFK turned off %d", stats.votes, stats.unAfk),
		}
		if STATE.antiAfk == true then
			lines[#lines + 1] = STATE.antiAfkOperational == true and "Anti AFK active" or "Anti AFK waiting for idle"
		end
		for _, item in ipairs(STATE.activity) do
			lines[#lines + 1] = tostring(item)
		end
		setInfo(activityInfo, table.concat(lines, "\n"))
		local hearts = tonumber(manaValue(heartsMana())) or 0
		setInfo(voteInfo, (STATE.autoVote and ("Giving " .. tostring(STATE.voteHearts) .. " hearts") or "Auto Vote is off") .. "\nVotes given this session: " .. stats.votes .. (hearts > 0 and ("\nVoting now: " .. hearts .. " hearts") or ""))
	end
	task.spawn(function()
		while running() and not windowGone do
			pcall(refresh)
			setCardTitle(overview, tostring(STATE.status or "Running"))
			task.wait(1)
		end
	end)


	if STATE.hideOnStart == true then
		-- WindUI opens itself again just after it is made (with an animation),
		-- so an immediate Close left the menu open. Close it once it settles,
		-- and only while it is showing, so a close can never flip it open.
		for _, delay in ipairs({ 0.8, 1.6, 3 }) do
			task.delay(delay, function()
				if windowGone or not running() then
					return
				end
				elevate()
				local frame = Window.UIElements and Window.UIElements.Main
				if typeof(frame) == "Instance" and frame.Parent and frame:IsA("GuiObject") and frame.Visible then
					pcall(Window.Close, Window)
				end
			end)
		end
	end
end

-- Recommended settings = this hub's own defaults, saved before your settings
-- load. Your walk speed and look settings are never part of it.
do
	local personal = { walkSpeed = true, streamerMode = true, hideOnStart = true, notifications = true, fpsBoost = true, disable3d = true, showFps = true, admin = true }
	local snapshot = {}
	for key, value in pairs(STATE) do
		if type(key) == "string" and type(value) == "boolean" and not personal[key] and string.sub(key, 1, 1) ~= "_" then
			local lower = string.lower(key)
			if not string.find(lower, "sell", 1, true) and not string.find(lower, "keep", 1, true) then
				snapshot[key] = value
			end
		end
	end
	STATE.recommended = snapshot
end
-- New players start with everything off and turn on what they want. Only
-- toggles you turned on yourself come back the next time you execute.
local FRESH_KEEP_ON = { notifications = true, notifyNew = true, notifyMutations = true, notifyCatches = true, notifySales = true, notifyProgress = true, hideOnStart = true }
local FRESH_DEFAULTS = {}
for flag, key in pairs(FLAG_KEYS) do
	if type(STATE[key]) == "boolean" and FRESH_DEFAULTS[key] == nil then
		FRESH_DEFAULTS[key] = STATE[key]
	end
end
local function freshOff()
	for key in pairs(FRESH_DEFAULTS) do
		if not FRESH_KEEP_ON[key] then
			STATE[key] = false
		end
	end
end
freshOff()
STATE.recommendedDefaults = FRESH_DEFAULTS
local function freshIsFile(path)
	if typeof(isfile) ~= "function" then
		return false
	end
	local ok, exists = pcall(isfile, path)
	return ok and exists == true
end
local freshPath = CONFIG_PATH
local freshMark = CONFIG_PATH .. ".chosen"
local freshHadMark = freshIsFile(freshMark)
loadSaved()
if not freshHadMark then
	-- Settings saved before this update hold every toggle the old defaults
	-- had on, picked or not. A file that still matches them all starts off.
	local saved
	if typeof(readfile) == "function" and freshIsFile(freshPath) then
		local ok, data = pcall(function()
			return game:GetService("HttpService"):JSONDecode(readfile(freshPath))
		end)
		saved = ok and type(data) == "table" and data or nil
	end
	local picked = false
	if saved then
		for flag, key in pairs(FLAG_KEYS) do
			if type(saved[flag]) == "boolean" and FRESH_DEFAULTS[key] ~= nil and saved[flag] ~= FRESH_DEFAULTS[key] then
				picked = true
			end
		end
	end
	if not picked then
		freshOff()
	end
	pcall(saveConfig)
	if typeof(writefile) == "function" then
		pcall(writefile, freshMark, "1")
	end
end
STATE.version = "1.0.0"

if running() then
	elevate()
	local ok, err = xpcall(installHub, debug.traceback)
	if not ok then
		warn("[Zinoos hub] " .. tostring(err))
	end
end

-- Voting and staying in rounds.
task.spawn(function()
	elevate()
	while running() do
		pcall(stepVote)
		elevate()
		task.wait(0.25)
	end
end)

task.spawn(function()
	elevate()
	while running() do
		pcall(stepStayIn)
		pcall(stepSpeed)
		pcall(hidePausePopup)
		elevate()
		task.wait(1)
	end
end)

pcall(STATE.apply3d)
pcall(STATE.applyFpsBoost)

task.spawn(function()
	while running() do
		task.wait(2 * 60)
		pulseAntiAfk()
	end
end)
