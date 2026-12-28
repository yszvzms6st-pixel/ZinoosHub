-- Zinoos hub for Snipe For Animals.
-- Same WindUI window as the other Zinoos games. It hunts the best animal in your
-- range from the shooting line, trains your scope on your dummy in turns, puts
-- your best pets in your pen, sells spare ones, buys dummies, farm levels and
-- guns, finishes the tutorial and claims the free rewards.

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

if game.GameId ~= 10776692342 then
	warn("[Zinoos hub] This only runs in Snipe For Animals")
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
if typeof(genv.ZinoosSnipeStop) == "function" then
	pcall(genv.ZinoosSnipeStop)
	elevate()
end
genv.ZinoosSnipeGen = (typeof(genv.ZinoosSnipeGen) == "number" and genv.ZinoosSnipeGen or 0) + 1
local token = genv.ZinoosSnipeGen
local function running()
	return genv.ZinoosSnipeGen == token
end

local STATE = {
	_gen = token,
	autoHunt = true,
	freeMouse = true,
	boardMode = "Balanced (Money)",
	autoTrain = true,
	trainBoost = true,
	huntMinutes = 4,
	trainMinutes = 4,
	autoTutorial = true,
	shotAnimation = true,
	autoQuests = true,
	passTrain = true,
	passShop = true,
	passBuy = "Best (Pass XP, then eggs)",
	completeIndex = true,
	autoTrails = true,
	bestTrail = true,
	autoHatch = true,
	skipPopups = true,
	huntWeather = true,
	snowGlobe = true,
	gunGame = true,
	gunGameGoal = "Highest Wave",
	goldMine = true,
	luckySnipe = true,
	frostEvent = true,
	adminAbuse = true,
	autoEquip = true,
	autoSell = true,
	sellAt = 45,
	sellKeep = "Never sell Legendary+",
	keepMutated = true,
	autoDummy = true,
	autoFarm = true,
	autoGuns = true,
	autoClaim = true,
	showFps = true,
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
genv.ZinoosSnipeState = STATE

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
	if genv.ZinoosSnipeGen == token then
		genv.ZinoosSnipeGen = token + 1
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
genv.ZinoosSnipeStop = shutdownHub
local function unloadHub()
	shutdownHub()
end

local CONFIG_PATH = "Rayfield/Configurations/ZinoosHub/SnipeForAnimals_" .. tostring(LocalPlayer.UserId) .. ".rfld"

local FLAG_KEYS = {
	AutoHunt = "autoHunt",
	FreeMouse = "freeMouse",
	AutoTrain = "autoTrain",
	TrainBoost = "trainBoost",
	AutoTutorial = "autoTutorial",
	ShotAnimation = "shotAnimation",
	AutoQuests = "autoQuests",
	PassTrain = "passTrain",
	PassShop = "passShop",
	CompleteIndex = "completeIndex",
	AutoTrails = "autoTrails",
	BestTrail = "bestTrail",
	AutoHatch = "autoHatch",
	SkipPopups = "skipPopups",
	HuntWeather = "huntWeather",
	SnowGlobe = "snowGlobe",
	GunGame = "gunGame",
	GoldMine = "goldMine",
	LuckySnipe = "luckySnipe",
	FrostEvent = "frostEvent",
	AdminAbuse = "adminAbuse",
	AutoEquip = "autoEquip",
	AutoSell = "autoSell",
	KeepMutated = "keepMutated",
	AutoDummy = "autoDummy",
	AutoFarm = "autoFarm",
	AutoGuns = "autoGuns",
	AutoClaim = "autoClaim",
	ShowFps = "showFps",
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

local MINUTE_OPTIONS = { "2", "4", "6", "10", "15" }
local SELL_AT_OPTIONS = { "30", "45", "55" }
local SELL_KEEP_OPTIONS = { "Never sell Epic+", "Never sell Legendary+", "Never sell Mythic+", "Sell anything spare" }
local SPEED_OPTIONS = { "16", "24", "32", "50", "75", "100" }
local BOARD_OPTIONS = { "Balanced (Money)", "Range", "Animals Caught", "Luck" }
local PASS_OPTIONS = { "Best (Pass XP, then eggs)", "Aurora Eggs", "x2 Training", "x2 Money" }
local GUN_GOAL_OPTIONS = { "Highest Wave", "Candy Canes" }
local KEY_OPTIONS = { "RightControl", "RightShift", "LeftAlt", "Insert", "End", "Home" }
local CHOICES = {
	HuntMinutes = { key = "huntMinutes", options = MINUTE_OPTIONS, number = true },
	TrainMinutes = { key = "trainMinutes", options = MINUTE_OPTIONS, number = true },
	SellAt = { key = "sellAt", options = SELL_AT_OPTIONS, number = true },
	SellKeep = { key = "sellKeep", options = SELL_KEEP_OPTIONS },
	BoardMode = { key = "boardMode", options = BOARD_OPTIONS },
	PassBuy = { key = "passBuy", options = PASS_OPTIONS },
	GunGameGoal = { key = "gunGameGoal", options = GUN_GOAL_OPTIONS },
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
	for flag, choice in pairs(CHOICES) do
		local value = saved[flag]
		if type(value) == "string" and (not choice.options or table.find(choice.options, value)) then
			STATE[choice.key] = choice.number and tonumber(value) or value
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
	local payload = { Speed = STATE.speed }
	for flag, key in pairs(FLAG_KEYS) do
		payload[flag] = STATE[key] == true
	end
	for flag, choice in pairs(CHOICES) do
		payload[flag] = choice.number and tostring(STATE[choice.key]) or STATE[choice.key]
	end
	local ok, encoded = pcall(function()
		return HttpService:JSONEncode(payload)
	end)
	if ok then
		pcall(writefile, CONFIG_PATH, encoded)
	end
end
STATE.writeConfig = saveConfig

local stats = { shots = 0, kills = 0, mutated = 0, sold = 0, bought = 0, claimed = 0, quests = 0, indexed = 0, trails = 0, hatched = 0 }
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

local SUFFIXES = { "K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No", "Dc" }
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
	return sign .. string.format(value >= 100 and "%.0f%s" or "%.2f%s", value, SUFFIXES[index])
end
STATE.shortNumber = shortNumber

local function attr(name)
	return LocalPlayer:GetAttribute(name)
end

-- Several of the game's player attributes are JSON strings.
local function jsonAttr(name)
	local raw = attr(name)
	if type(raw) ~= "string" or raw == "" then
		return {}
	end
	local ok, decoded = pcall(HttpService.JSONDecode, HttpService, raw)
	return ok and type(decoded) == "table" and decoded or {}
end

local function cash()
	return tonumber(attr("Money")) or 0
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


-- Game modules.
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local function gameModule(parent, name)
	local ok, result = pcall(function()
		return require(parent:WaitForChild(name, 20))
	end)
	elevate()
	return ok and result or nil
end
local Herd = gameModule(Shared, "Herd")
local Eggs = gameModule(Shared, "Eggs")
local ScopeReach = gameModule(Shared, "ScopeReach")
local GunShop = gameModule(Shared, "GunShop")
local AfkConfig = gameModule(Shared, "AfkStation")
local Farm = gameModule(Shared, "Farm")
local TutorialConfig = gameModule(Shared, "Tutorial")
local ClientScripts = LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Client", 30)
local ScopeCtl = ClientScripts and gameModule(ClientScripts, "Scope")
local LuckySnipeSwitch = ClientScripts and gameModule(ClientScripts, "LuckySnipeSwitch")
local Inventory = ClientScripts and gameModule(ClientScripts, "Inventory")
local ShotCutscene = ClientScripts and gameModule(ClientScripts, "ShotCutscene")
local Weather = gameModule(Shared, "Weather")
local AdminBoosts = gameModule(Shared, "AdminBoosts")
local Clock = gameModule(Shared, "Clock")
local mutationsModule = Shared:FindFirstChild("Mutations")
local Mutations = mutationsModule and gameModule(Shared, "Mutations")
local AnimalIndex = gameModule(Shared, "AnimalIndex")
local GunVisuals = gameModule(Shared, "GunVisuals")
local Takeover = ClientScripts and gameModule(ClientScripts, "Takeover")
local Travel = ClientScripts and gameModule(ClientScripts, "Travel")
local ScreenFade = ClientScripts and gameModule(ClientScripts, "ScreenFade")
elevate()

local function fire(name, ...)
	local remote = Remotes:FindFirstChild(name)
	if remote and (remote:IsA("RemoteEvent") or remote:IsA("UnreliableRemoteEvent")) then
		pcall(remote.FireServer, remote, ...)
		return true
	end
	return false
end
-- The game now takes a second argument: whether Lucky Snipe is on. A shot
-- with only the herd id is ignored, so nothing is caught.
-- Since the Dec 15 update every shot (and training boost) also carries a number
-- that goes up by one each time, the way the game counts its own.
local counters = { shot = 0, boost = 0 }
function counters.nextShot()
	counters.shot += 1
	return counters.shot
end
local function luckySnipeOn()
	if type(LuckySnipeSwitch) == "table" and type(LuckySnipeSwitch.isOn) == "function" then
		local ok, on = pcall(LuckySnipeSwitch.isOn)
		if ok then
			return on == true
		end
	end
	return false
end

-- Auto Lucky Snipe: a Lucky Snipe (bought with Robux) gives the catch a
-- guaranteed Rainbow, Ruby or Gold mutation and a big size. Instead of letting
-- them go on whatever animal comes next, the hub keeps the switch off and saves
-- each one for the most valuable animal it has seen in the last 10 minutes.
do
	-- Kept in genv so a re-execute remembers what it has seen.
	local lucky = type(genv.ZinoosSnipeLucky) == "table" and genv.ZinoosSnipeLucky or { seen = {}, used = 0 }
	genv.ZinoosSnipeLucky = lucky
	lucky.askedAt = 0
	lucky.seen = type(lucky.seen) == "table" and lucky.seen or {}
	lucky.used = tonumber(lucky.used) or 0
	STATE.lucky = lucky
	local function luckyCharges()
		return tonumber(attr("LuckySnipes")) or 0
	end
	local function luckySwitch(on)
		if luckySnipeOn() == on then
			return true
		end
		if os.clock() - lucky.askedAt > 1.5 then
			lucky.askedAt = os.clock()
			if type(LuckySnipeSwitch) == "table" and type(LuckySnipeSwitch.set) == "function" then
				pcall(LuckySnipeSwitch.set, on)
			else
				fire("LuckySnipeSwitch", on)
			end
		end
		return false
	end
	-- Hunting time only (a gap over 20 s = you were in the Gold Mine, the Gun
	-- Game or training), so 10 minutes means 10 minutes of hunting.
	lucky.hunted = tonumber(lucky.hunted) or 0
	local function luckyNote(value)
		local now = os.clock()
		if lucky.lastNote and now - lucky.lastNote < 20 then
			lucky.hunted += now - lucky.lastNote
		end
		lucky.lastNote = now
		value = tonumber(value) or 0
		if value <= 0 then
			return
		end
		table.insert(lucky.seen, { h = lucky.hunted, v = value })
		while lucky.seen[1] and (lucky.hunted - (tonumber(lucky.seen[1].h) or -1e9) > 600 or #lucky.seen > 400) do
			table.remove(lucky.seen, 1)
		end
	end
	local function luckyTop()
		local top = 0
		for _, entry in ipairs(lucky.seen) do
			top = math.max(top, entry.v)
		end
		return top
	end
	lucky.charges = luckyCharges()
	trackConnection(LocalPlayer:GetAttributeChangedSignal("LuckySnipes"):Connect(function()
		local now = luckyCharges()
		if now < (lucky.charges or now) and STATE.luckySnipe == true then
			lucky.used += 1
			notify("Lucky Snipe used", string.format("On the %s  ·  %d left", tostring(lucky.target or "best animal"), now))
			if now <= 0 then
				luckySwitch(false)
			end
		end
		lucky.charges = now
	end))
	-- What to send with a shot: true/false, or nil = wait a moment (the switch is
	-- still turning on for the best animal).
	function STATE.luckyFor(value)
		luckyNote(value)
		if STATE.luckySnipe ~= true then
			return luckySnipeOn()
		end
		if luckyCharges() <= 0 then
			luckySwitch(false)
			return false
		end
		value = tonumber(value)
		-- Only after 3 minutes of hunting, so a fresh start doesn't make the
		-- first animal look like the best.
		local warm = lucky.hunted >= 180
		if value and value > 0 and warm and value >= luckyTop() * 0.98 then
			if luckySwitch(true) then
				lucky.pending = os.clock()
				return true
			end
			return nil
		end
		luckySwitch(false)
		return false
	end
end
local function invoke(name, ...)
	local remote = Remotes:FindFirstChild(name)
	if not remote or not remote:IsA("RemoteFunction") then
		return false, "missing " .. name
	end
	local packed = table.pack(...)
	local ok, result = pcall(function()
		return remote:InvokeServer(table.unpack(packed, 1, packed.n))
	end)
	elevate()
	return ok, result
end

local function flat(a, b)
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

-- The Snow Globe minigame teleports you into its arena. Hunting from in there
-- walks you back to the shooting line and off the yetis.
local function inSnowGlobe()
	if STATE.snowGlobe ~= true or ReplicatedStorage:GetAttribute("SnowGlobeOn") ~= true then
		return false
	end
	local state = ReplicatedStorage:GetAttribute("SnowGlobeState")
	if state == nil or state == "" or state == "Done" or state == "Back" or state == "Reveal" then
		return false
	end
	local _, root = character()
	local arena = Workspace:FindFirstChild("SnowGlobeArena")
	if not root or not arena then
		return false
	end
	local ok, pivot = pcall(arena.GetPivot, arena)
	return ok and (root.Position - pivot.Position).Magnitude < 180
end

-- Walks (no teleports) at your normal speed with PathfindingService, straight
-- at the goal when the path can't be planned. It aims a few path points ahead
-- and skips any point it can already walk straight to, so it never stops at
-- each point (that made it walk step by step). Stops early when done() says so
-- or after `timeout`.
local walkParams = RaycastParams.new()
walkParams.FilterType = Enum.RaycastFilterType.Exclude
local function walkTo(goal, timeout, done)
	local char, root, hum = character()
	if not root then
		return false
	end
	local points = {}
	pcall(function()
		local path = game:GetService("PathfindingService"):CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 6 })
		path:ComputeAsync(root.Position, goal)
		if path.Status == Enum.PathStatus.Success then
			for _, point in ipairs(path:GetWaypoints()) do
				points[#points + 1] = point
			end
		end
	end)
	walkParams.FilterDescendantsInstances = { char, Workspace:FindFirstChild("HerdView") }
	local function clear(from, to)
		local delta = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
		if delta.Magnitude < 0.5 then
			return true
		end
		local hit = Workspace:Raycast(from, delta, walkParams)
		return hit == nil
	end
	local started = os.clock()
	local index = 1
	local lastAim, lastAimAt = nil, 0
	while running() and os.clock() - started < timeout do
		if inSnowGlobe() then
			return false
		end
		char, root, hum = character()
		if not root then
			return false
		end
		if done(root) then
			return true
		end
		local aim = goal
		if #points > 0 then
			-- Drop the points already reached.
			while points[index] and flat(root.Position, points[index].Position) < 4 do
				index += 1
			end
			-- Look ahead: the furthest of the next few points with nothing in the way.
			local pick = index
			for ahead = index + 1, math.min(index + 4, #points) do
				local point = points[ahead]
				if point.Action == Enum.PathWaypointAction.Jump then
					break
				end
				if clear(root.Position, point.Position) then
					pick = ahead
				else
					break
				end
			end
			local point = points[pick]
			if point then
				aim = point.Position
				if points[index] and points[index].Action == Enum.PathWaypointAction.Jump and flat(root.Position, points[index].Position) < 6 then
					hum.Jump = true
				end
			end
		end
		-- Only re-issue the move when the aim really changed (or every second, as
		-- MoveTo gives up after 8s), so the walk stays smooth.
		if not lastAim or (lastAim - aim).Magnitude > 1 or os.clock() - lastAimAt > 1 then
			hum:MoveTo(aim)
			lastAim, lastAimAt = aim, os.clock()
		end
		task.wait()
	end
	local _, rootNow = character()
	return rootNow ~= nil and done(rootNow)
end
STATE.walkTo = walkTo

-- Scope -------------------------------------------------------------------------
-- Shooting happens from the scope: walk into the shooting line (the ScopeZone
-- strip in front of spawn) and the game scopes you in by itself.
local function scoped()
	if not ScopeCtl or type(ScopeCtl.isActive) ~= "function" then
		return false
	end
	local ok, active = pcall(ScopeCtl.isActive)
	elevate()
	return ok and active == true
end
local function training()
	return attr("AfkTraining") == true
end
local function shootingLine()
	for _, part in ipairs(game:GetService("CollectionService"):GetTagged("ScopeZone")) do
		if part:IsA("BasePart") and part:IsDescendantOf(Workspace) then
			return part
		end
	end
	return nil
end
local function leaveScope()
	if scoped() and ScopeCtl and type(ScopeCtl.exit) == "function" then
		pcall(ScopeCtl.exit)
		elevate()
		task.wait(1)
	end
end
local function leaveTraining()
	if training() then
		fire("AfkLeave")
		local started = os.clock()
		while training() and os.clock() - started < 4 and running() do
			task.wait(0.1)
		end
		task.wait(0.5)
	end
end
local function enterScope()
	if scoped() then
		return true
	end
	leaveTraining()
	local line = shootingLine()
	local _, root = character()
	if not line or not root then
		return false
	end
	-- The game only scopes you in when you step onto the line. After a shot
	-- animation you're still standing on it, so scope back in the same way the
	-- game does when you step on (same fade, same intro, same angle).
	if attr("OnScopeLine") == true and Takeover and Travel and ScopeCtl and ShotCutscene and ScreenFade then
		STATE.status = "Scoping back in"
		local zone = GunVisuals and GunVisuals.Scope and GunVisuals.Scope.Zone or {}
		local offset = line.CFrame:PointToObjectSpace(root.Position)
		local pos = (line.CFrame * CFrame.new(math.clamp(offset.X, -line.Size.X / 2 + 3, line.Size.X / 2 - 3), line.Size.Y / 2, 0)).Position
		local facing = line:GetAttribute("ScopeFacing")
		if typeof(facing) ~= "Vector3" then
			facing = line.CFrame.LookVector
		end
		local flatFacing = Vector3.new(facing.X, 0, facing.Z)
		local unit = flatFacing.Magnitude > 0.001 and flatFacing.Unit or Vector3.new(0, 0, 1)
		pcall(Takeover.run, "ScopeLine", { byPlayer = true, timeout = 60 }, function()
			pcall(ScreenFade.toBlack, tonumber(zone.FadeIn) or 0.25)
			if Travel.stand(CFrame.lookAt(pos, pos + unit)) then
				pcall(ShotCutscene.intro, unit)
				pcall(ScopeCtl.enter, {
					yaw = math.atan2(-unit.X, -unit.Z),
					pitch = math.rad(tonumber(zone.PitchDegrees) or 0),
					introDelay = (tonumber(zone.Hold) or 0.5) + (tonumber(zone.FadeOut) or 0.3),
				})
			end
			task.wait(tonumber(zone.Hold) or 0.5)
		end)
		pcall(ScreenFade.clear, tonumber(zone.FadeOut) or 0.3)
		elevate()
		local started = os.clock()
		while not scoped() and os.clock() - started < 4 and running() do
			task.wait(0.2)
		end
		if scoped() then
			return true
		end
		_, root = character()
		if not root then
			return false
		end
	end
	-- Stand on the line, a little off its middle (other players use it too).
	local spot = line.Position + Vector3.new(math.random(-20, 20), 0, 0)
	STATE.status = "Walking to the shooting line"
	walkTo(Vector3.new(spot.X, root.Position.Y, spot.Z), 20, function()
		return scoped() or attr("OnScopeLine") == true
	end)
	local started = os.clock()
	while not scoped() and os.clock() - started < 12 and running() do
		task.wait(0.2)
	end
	return scoped()
end

-- Your range: the further your scope reaches, the later the stage and the far
-- more an animal earns (Stage 2 x6.4, Stage 3 x41 ... Stage 18 x51T). Max zoom
-- comes from your scope points (training); the hub always uses all of it.
local function maxZoom()
	local ok, value = pcall(ScopeReach.maxZoomOf, LocalPlayer)
	return ok and tonumber(value) or 1
end
local function stepZoom()
	if not ScopeReach then
		return
	end
	local best = maxZoom()
	local now = tonumber(attr("ScopeZoom")) or 1
	if best > now + 0.01 then
		fire("ScopeUse", best)
	end
end
local function reachStage()
	local ok, _, number = pcall(ScopeReach.stage, tonumber(attr("ScopeZoom")) or 1)
	return ok and number or tonumber(attr("ReachStage")) or 1
end
STATE.reachStage = reachStage
local lastStage = nil
STATE.atMaxStage = function()
	if not lastStage then
		lastStage = 0
		for number in pairs(Eggs and type(Eggs.StageCash) == "table" and Eggs.StageCash or {}) do
			if tonumber(number) and number > lastStage then
				lastStage = number
			end
		end
	end
	return lastStage > 0 and (tonumber(reachStage()) or 0) >= lastStage
end

-- Free mouse while scoped in ----------------------------------------------------
do
	local name = "ZinoosSnipeFreeMouse"
	local bound = false
	local function unbind()
		if bound then
			bound = false
			pcall(RunService.UnbindFromRenderStep, RunService, name)
		end
	end
	local function frame()
		-- Also in the Gun Game while the hub plays it: it aims the camera itself,
		-- so your mouse stays yours (moving it doesn't fight the aim).
		local autoGun = STATE.gunGame == true and type(STATE.inGunGame) == "function" and STATE.inGunGame()
		if STATE.freeMouse == true and running() and (scoped() or autoGun) then
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			UserInputService.MouseIconEnabled = true
		end
	end
	pcall(RunService.BindToRenderStep, RunService, name, Enum.RenderPriority.Last.Value + 10, frame)
	bound = true
	hubCleanup(unbind)
end

-- Hunting -----------------------------------------------------------------------
local hunt = { lastShot = 0, lockUntil = 0, shots = {}, gone = {}, refusedAt = 0, refusedRun = 0 }
local far = { cache = {}, next = 1, misses = {}, skip = {}, watched = "", activeStage = nil }
-- The server only lists and spawns animals for the stages you're watching
-- (HerdWatch, max Herd.MaxStagesDrawn). Keep the stages your scope looks at,
-- then add the far stages the hub needs.
local function viewStages()
	local list, seen = {}, {}
	local function add(stage)
		if stage and not seen[stage] then
			seen[stage] = true
			list[#list + 1] = stage
		end
	end
	local stages = workspace:FindFirstChild("Stages")
	local camera = workspace.CurrentCamera
	local ahead = (Herd and tonumber(Herd.ViewAhead)) or 450
	local behind = (Herd and tonumber(Herd.ViewBehind)) or 120
	local found = {}
	if stages and camera then
		local z = camera.CFrame.Position.Z
		for i = 1, 20 do
			local part = stages:FindFirstChild("Stage" .. i)
			local lane = part and part:GetAttribute("LaneZ")
			if typeof(lane) == "number" then
				local gap = lane - z
				if gap > -behind and gap < ahead then
					found[#found + 1] = { i, math.abs(gap) }
				end
			end
		end
	end
	table.sort(found, function(a, b)
		return a[2] < b[2]
	end)
	add(tonumber(attr("ReachStage")))
	for _, entry in ipairs(found) do
		add(entry[1])
	end
	return list
end
local function watchStages(...)
	local remote = Remotes:FindFirstChild("HerdWatch")
	if not remote then
		return false
	end
	local cap = (Herd and tonumber(Herd.MaxStagesDrawn)) or 6
	local list, seen = {}, {}
	local extras = {}
	local extra = table.pack(...)
	for i = 1, extra.n do
		local stage = tonumber(extra[i])
		if stage and not seen[stage] then
			seen[stage] = true
			extras[#extras + 1] = stage
		end
	end
	for _, stage in ipairs(viewStages()) do
		if #list + #extras >= cap then
			break
		end
		if not seen[stage] then
			seen[stage] = true
			list[#list + 1] = stage
		end
	end
	for _, stage in ipairs(extras) do
		if #list < cap then
			list[#list + 1] = stage
		end
	end
	local key = table.concat(list, ",")
	if key ~= far.watched then
		far.watched = key
		pcall(remote.FireServer, remote, list)
		return true
	end
	return false
end
local function watching(stage)
	return table.find(string.split(far.watched, ","), tostring(stage)) ~= nil
end
STATE.hunt = hunt
local function cutscenePlaying()
	if not ShotCutscene or type(ShotCutscene.isPlaying) ~= "function" then
		return false
	end
	local ok, playing = pcall(ShotCutscene.isPlaying)
	elevate()
	return ok and playing == true
end
STATE.cutscenePlaying = cutscenePlaying
-- The game's own kill animation (the bullet flying in and the catch), the same
-- one you get when you shoot by hand.
local function playShot(id, name, scale, mutation, extra)
	local shot = hunt.shots[id]
	hunt.shots[id] = nil
	if not shot or STATE.shotAnimation ~= true or not ShotCutscene or cutscenePlaying() then
		if shot and shot.model then
			shot.model:Destroy()
		end
		return
	end
	local info = {
		tiers = 1,
		part = "shot",
		model = shot.model,
		hit = shot.hit,
		animal = name,
		mutation = type(mutation) == "string" and mutation or nil,
		mystery = extra[1] == true,
		faces = type(extra[3]) == "table" and extra[3] or nil,
		snipe = extra[4] == true,
		seen = extra[5] == true,
	}
	for index, tier in pairs(type(ShotCutscene.TIERS) == "table" and ShotCutscene.TIERS or {}) do
		if type(tier) == "table" and tonumber(tier.scale) and tier.scale <= (tonumber(scale) or 1) + 0.001 then
			info.tiers = index
		end
	end
	task.spawn(function()
		elevate()
		if scoped() and ScopeCtl and type(ScopeCtl.exit) == "function" then
			pcall(ScopeCtl.exit)
		end
		local ok, err = pcall(ShotCutscene.play, info)
		if not ok then
			warn("[Zinoos hub] shot animation: " .. tostring(err))
		end
	end)
end
local function animalValue(name)
	if Eggs and type(Eggs.petCash) == "function" then
		local ok, value = pcall(Eggs.petCash, name)
		if ok and tonumber(value) then
			return tonumber(value)
		end
	end
	return 0
end
-- Christmas Pass: hourly and daily quests give pass XP and Candy Canes, and
-- every 500 XP is a tier with a free reward (it replaced the old Bounty Hunter
-- quests). Everything here works from anywhere: claiming, tiers and the shop.
local animalStage, questWants, stepQuests
do
local PassModule = Shared:FindFirstChild("ChristmasPass") and gameModule(Shared, "ChristmasPass")
local QuestWords = Shared:FindFirstChild("Quests") and gameModule(Shared, "Quests")
local quests = { claimAt = 0, buyAt = 0, tries = {} }
-- The pass's own pets can't be caught again, so selling never touches them.
STATE.passPets = { EvergreenSpirit = true, Krampus = true, SnowLion = true, PeppermintCobra = true }
local function passNow()
	local ok, now = pcall(function()
		return Clock and Clock.now()
	end)
	return ok and tonumber(now) or Workspace:GetServerTimeNow()
end
local function questData()
	local raw = attr("ChristmasPass")
	if type(raw) ~= "string" or raw == "" or type(PassModule) ~= "table" then
		return nil
	end
	if raw ~= quests.raw then
		local ok, data = pcall(HttpService.JSONDecode, HttpService, raw)
		quests.raw, quests.data = raw, ok and type(data) == "table" and data or nil
	end
	return quests.data
end
-- "earning" = quests still count, "open" = rewards can still be claimed.
local function passOn(kind)
	if type(PassModule) ~= "table" or type(PassModule[kind]) ~= "function" then
		return false
	end
	local ok, on = pcall(PassModule[kind], passNow())
	elevate()
	return ok and on == true
end
-- Every quest you have: { mode = "Quest" (hourly) or "Daily", slot = n, quest = {...} }
local function passQuests(data)
	local list = {}
	local function add(mode, slots)
		for index, quest in ipairs(type(slots) == "table" and slots or {}) do
			if type(quest) == "table" then
				list[#list + 1] = {
					mode = mode,
					slot = index,
					quest = quest,
					done = (tonumber(quest.Got) or 0) >= (tonumber(quest.Goal) or 1),
				}
			end
		end
	end
	add("Quest", data and data.Slots)
	add("Daily", data and type(data.Daily) == "table" and data.Daily.Slots)
	return list
end
local function stageNumber(name)
	if AnimalIndex and type(AnimalIndex.stages) == "function" then
		local ok, list = pcall(AnimalIndex.stages)
		if ok and type(list) == "table" then
			for index, stage in ipairs(list) do
				if stage.Name == name then
					return tonumber(stage.Order) or index
				end
			end
		end
	end
	return nil
end
function animalStage(name)
	if Eggs and type(Eggs.stageOf) == "function" then
		local ok, number = pcall(Eggs.stageOf, name)
		if ok then
			return tonumber(number)
		end
	end
	return nil
end
local function animalTier(name)
	if Eggs and type(Eggs.tierOf) == "function" and type(Eggs.TierRank) == "table" then
		local ok, tier = pcall(Eggs.tierOf, name)
		return ok and tonumber(Eggs.TierRank[tier]) or 0
	end
	return 0
end
-- What the quests want right now: wants = name -> true, and a check that says
-- if an animal helps any "different animals" or "this rarity or better" quest.
function questWants()
	local wants, checks = {}, {}
	if STATE.autoQuests == true and passOn("earning") then
		for _, entry in ipairs(passQuests(questData())) do
			local quest = entry.quest
			if not entry.done and not quest.Claimed then
				if quest.Id == "Target" and quest.Animal then
					wants[quest.Animal] = true
				elseif quest.Id == "Kinds" then
					local seen, from = {}, stageNumber(quest.Stage) or 1
					for _, name in ipairs(type(quest.Seen) == "table" and quest.Seen or {}) do
						seen[name] = true
					end
					checks[#checks + 1] = function(name)
						return not seen[name] and (animalStage(name) or 0) >= from
					end
				elseif quest.Id == "Tier" and quest.Tier then
					local need = Eggs and type(Eggs.TierRank) == "table" and tonumber(Eggs.TierRank[quest.Tier]) or math.huge
					checks[#checks + 1] = function(name)
						return animalTier(name) >= need
					end
				end
			end
		end
	end
	return wants, function(name)
		for _, check in ipairs(checks) do
			if check(name) then
				return true
			end
		end
		return false
	end
end
-- A "train for X minutes" quest that can still be finished before it resets.
STATE.passTrainLeft = function()
	if STATE.autoQuests ~= true or STATE.passTrain ~= true or not passOn("earning") then
		return nil
	end
	local rate = 1 / ((AfkConfig and tonumber(AfkConfig.ShotSeconds)) or 0.5) * (STATE.trainBoost == true and 1.2 or 1)
	for _, entry in ipairs(passQuests(questData())) do
		local quest = entry.quest
		if quest.Id == "Train" and not entry.done and not quest.Claimed then
			local left = (tonumber(quest.Goal) or 0) - (tonumber(quest.Got) or 0)
			local now = passNow()
			local time = entry.mode == "Quest" and 3600 - now % 3600 or math.huge
			if quest.Unit ~= "Shots" or left / rate < time - 20 then
				return left
			end
		end
	end
	return nil
end

-- Fires one claim and waits for the server to mark it. Three misses in a row
-- and that one rests for two minutes.
local function passSend(key, check, ...)
	local try = quests.tries[key]
	if try and os.clock() < try.rest then
		return false
	end
	if not fire("ChristmasPass", ...) then
		return false
	end
	local started = os.clock()
	while os.clock() - started < 3 and running() do
		task.wait(0.15)
		local data = questData()
		if data and check(data) then
			quests.tries[key] = nil
			task.wait(0.4)
			return true
		end
	end
	try = try or { count = 0, rest = 0 }
	try.count += 1
	if try.count >= 3 then
		try.count = 0
		try.rest = os.clock() + 120
	end
	quests.tries[key] = try
	return false
end
local function rewardName(reward)
	local ok, name = pcall(PassModule.name, reward, LocalPlayer)
	elevate()
	return ok and type(name) == "string" and name or "a reward"
end
local function questName(quest)
	if type(QuestWords) == "table" and type(QuestWords.words) == "function" then
		local ok, words = pcall(QuestWords.words, quest, shortNumber)
		elevate()
		if ok and type(words) == "table" then
			local text = {}
			for _, piece in ipairs(words) do
				text[#text + 1] = tostring(type(piece) == "table" and piece[1] or piece)
			end
			if #text > 0 then
				return (table.concat(text, " "):gsub("<[^>]->", ""):gsub("%s+", " "))
			end
		end
	end
	return tostring(quest.Id)
end
local function passTier(data)
	local ok, tier = pcall(PassModule.tier, tonumber(data.XP) or 0)
	return ok and tonumber(tier) or 0
end
local function claimPass()
	local data = questData()
	if not data or not passOn("open") then
		return 0
	end
	local count = 0
	for _, entry in ipairs(passQuests(data)) do
		if entry.done and not entry.quest.Claimed and running() then
			local stamp = entry.mode == "Quest" and data.Hour or (type(data.Daily) == "table" and data.Daily.Day)
			local key = entry.mode .. tostring(stamp) .. ":" .. entry.slot
			local ok = passSend(key, function(now)
				local slots = entry.mode == "Quest" and now.Slots or (type(now.Daily) == "table" and now.Daily.Slots)
				local slot = type(slots) == "table" and slots[entry.slot]
				return type(slot) == "table" and slot.Claimed and true or false
			end, entry.mode, entry.slot)
			if ok then
				count += 1
				stats.quests += 1
				notify("Pass quest done", questName(entry.quest))
			end
		end
	end
	data = questData() or data
	local okPremium, premium = pcall(PassModule.hasPremium, data)
	for tier = 1, passTier(data) do
		for column, row in ipairs({ "Free", "Premium" }) do
			local field = column == 1 and "Free" or "Prem"
			local wait = false
			if type(PassModule.waits) == "function" then
				local okWait, value = pcall(PassModule.waits, tier, column, LocalPlayer)
				wait = okWait and value == true
			end
			if (column == 1 or (okPremium and premium == true)) and not wait and not PassModule.claimed(data[field], tier) and running() then
				local okReward, reward = pcall(PassModule.reward, tier, column, LocalPlayer)
				if passSend(row .. tier, function(now)
					return PassModule.claimed(now[field], tier)
				end, "Tier", row, tier) then
					count += 1
					stats.quests += 1
					notify("Christmas Pass tier " .. tier, okReward and type(reward) == "table" and rewardName(reward) or "")
				end
			end
		end
	end
	elevate()
	return count
end

-- Candy Cane shop. Only ever spends Candy Canes, never Robux.
local PASS_BUY = {
	["Best (Pass XP, then eggs)"] = { "PassXP", "MysteryEgg", "AuroraEgg" },
	["Aurora Eggs"] = { "AuroraEgg" },
	["x2 Training"] = { "TrainBoost" },
	["x2 Money"] = { "CashBoost" },
}
-- The first thing on your list that isn't sold out today; the hub saves for it.
local function passWish(data)
	local today = type(data.Daily) == "table" and tonumber(data.Daily.Day) or nil
	if type(QuestWords) == "table" and type(QuestWords.day) == "function" then
		local ok, day = pcall(QuestWords.day, passNow())
		today = ok and tonumber(day) or today
	end
	local bought = type(data.Bought) == "table" and tonumber(data.Bought.Day) == today and data.Bought or {}
	for _, id in ipairs(PASS_BUY[STATE.passBuy] or PASS_BUY["Best (Pass XP, then eggs)"]) do
		local item = type(PassModule.ShopById) == "table" and PassModule.ShopById[id]
		local soldOut = item and tonumber(item.Daily) and (tonumber(bought[id]) or 0) >= item.Daily
		local useless = id == "PassXP" and (passTier(data) >= (tonumber(PassModule.Tiers) or 50) or not passOn("earning"))
		if item and tonumber(item.Price) and not soldOut and not useless then
			return item
		end
	end
	return nil
end
local function buyPass()
	local data = questData()
	if STATE.passShop ~= true or not data or not passOn("open") or os.clock() < quests.buyAt then
		return
	end
	local item = passWish(data)
	local have = tonumber(attr("CandyCanes")) or 0
	if not item or have < item.Price then
		return
	end
	fire("ChristmasPass", "Buy", item.Id)
	local started = os.clock()
	while os.clock() - started < 3 and (tonumber(attr("CandyCanes")) or 0) >= have and running() do
		task.wait(0.15)
	end
	if (tonumber(attr("CandyCanes")) or 0) < have then
		quests.buyAt = os.clock() + 2
		stats.bought += 1
		notify("Bought " .. tostring(item.Name), shortNumber(item.Price) .. " Candy Canes")
	else
		quests.buyAt = os.clock() + 60
	end
end
function stepQuests()
	if os.clock() - quests.claimAt < 3 then
		return
	end
	if STATE.autoQuests == true then
		claimPass()
	end
	buyPass()
	quests.claimAt = os.clock()
end
STATE.questText = function()
	local data = questData()
	if not data then
		return "Christmas Pass: nothing to show yet"
	end
	if not passOn("open") then
		return "The Christmas Pass has ended"
	end
	local tiers = tonumber(PassModule.Tiers) or 50
	local need = tonumber(PassModule.TierXP) or 500
	local xp = tonumber(data.XP) or 0
	local tier = passTier(data)
	local lines = {
		string.format("Christmas Pass tier %d/%d%s  ·  %s Candy Canes", tier, tiers, tier < tiers and string.format(" (%d/%d XP)", xp % need, need) or " (finished)", shortNumber(attr("CandyCanes") or 0)),
	}
	for _, entry in ipairs(passQuests(data)) do
		local quest = entry.quest
		local state = quest.Claimed and "claimed" or entry.done and "ready to claim" or string.format("%s/%s", shortNumber(quest.Got or 0), shortNumber(quest.Goal or 0))
		lines[#lines + 1] = string.format("%s: %s · %s", entry.mode == "Quest" and "Hourly" or "Daily", questName(quest), state)
	end
	local wish = STATE.passShop == true and passWish(data)
	if wish then
		lines[#lines + 1] = string.format("Saving for: %s (%s canes)", tostring(wish.Name), shortNumber(wish.Price))
	end
	local left = math.floor((tonumber(PassModule.Ends) or 0) - passNow())
	if left > 0 then
		lines[#lines + 1] = left >= 86400 and string.format("Ends in %d days", left // 86400) or string.format("Ends in %dh %dm", left // 3600, left % 3600 // 60)
	else
		lines[#lines + 1] = "Quests are over, but you can still claim rewards"
	end
	return table.concat(lines, "\n")
end
end

-- Animal Index: catching every animal in a stage unlocks its trail, a
-- permanent +2% to +10% cash or scope boost (they all stack).
local index = { at = 0, missing = {} }
local function refreshIndex()
	if os.clock() - index.at < 5 then
		return index.missing
	end
	index.at = os.clock()
	local have = {}
	for name in string.gmatch(tostring(attr("UnlockedAnimals") or ""), "[^,]+") do
		have[name] = true
	end
	local missing = {}
	local ok, list = pcall(AnimalIndex and AnimalIndex.stages or function() return {} end)
	for _, stage in ipairs(ok and type(list) == "table" and list or {}) do
		for _, animal in ipairs(type(stage.Animals) == "table" and stage.Animals or {}) do
			if type(animal) == "table" and animal.name and not have[animal.name] then
				missing[animal.name] = stage.Name
			end
		end
	end
	index.missing = missing
	return missing
end
STATE.indexMissing = function()
	local count = 0
	for _ in pairs(refreshIndex()) do
		count += 1
	end
	return count
end
local trails = { at = 0 }
local function stepTrails()
	if (STATE.autoTrails ~= true and STATE.bestTrail ~= true) or not AnimalIndex or os.clock() - trails.at < 10 then
		return
	end
	trails.at = os.clock()
	local ok, claimable = pcall(AnimalIndex.claimable, LocalPlayer)
	elevate()
	for stage, can in pairs(ok and type(claimable) == "table" and claimable or {}) do
		if can and STATE.autoTrails == true then
			fire("ClaimTrail", stage)
			stats.trails += 1
			notify("New trail", tostring(AnimalIndex.Trails and AnimalIndex.Trails[stage] or stage) .. " (" .. tostring(stage) .. " Index complete)")
			task.wait(0.5)
		end
	end
	-- Always wear your best trail: the biggest boost, cash first on a tie.
	if STATE.bestTrail ~= true then
		return
	end
	local okClaimed, claimed = pcall(AnimalIndex.claimed, LocalPlayer)
	local best, bestScore, bestName = nil, -1, nil
	local okStages, list = pcall(AnimalIndex.stages)
	for _, stage in ipairs(okStages and list or {}) do
		if okClaimed and type(claimed) == "table" and claimed[stage.Name] then
			local okReward, reward = pcall(AnimalIndex.reward, stage)
			local percent = okReward and type(reward) == "table" and tonumber(reward.Percent) or 0
			local score = percent * 2 + (okReward and type(reward) == "table" and reward.Stat == "Cash" and 1 or 0)
			if score > bestScore then
				best, bestScore, bestName = stage.Name, score, okReward and type(reward) == "table" and reward.Name or stage.Name
			end
		end
	end
	elevate()
	if best and tostring(attr("EquippedTrail") or "") ~= best then
		fire("EquipTrail", best)
		notify("Wearing your best trail", tostring(bestName))
	end
end

-- Target order: a quest animal, then one that helps another pass quest, then an
-- animal your Index is missing (one catch each), then the most valuable.
local function bestTarget()
	local view = Workspace:FindFirstChild("HerdView")
	local wants, helps = questWants()
	local missing = STATE.completeIndex == true and refreshIndex() or {}
	local best, bestScore, bestValue, bestWhy = nil, -1, 0, nil
	for _, model in ipairs(view and view:GetChildren() or {}) do
		local id = model:GetAttribute("HerdId")
		if id and model:IsA("Model") and (hunt.gone[id] or 0) < os.clock() then
			local okPivot, pivot = pcall(model.GetPivot, model)
			if okPivot then
				local okShoot, can = pcall(ScopeReach.canShoot, LocalPlayer, pivot.Position.Z)
				if okShoot and can then
					local name = model.Name
					local value = animalValue(name)
					if STATE.boardMode == "Luck" and Herd and type(Herd.catchOdds) == "function" then
						local okOdds, odds = pcall(Herd.catchOdds, name, 1, 1)
						if okOdds and tonumber(odds) then
							value = tonumber(odds)
						end
					end
					local rank, why = 0, nil
					if wants[name] then
						rank, why = 3, "quest"
					elseif helps(name) then
						rank, why = 2, "quest"
					elseif missing[name] then
						rank, why = 1, "index"
					end
					local score = rank * 1e300 + value
					if rank == 0 then
						score = value
					end
					if score > bestScore then
						best, bestScore, bestValue, bestWhy = model, score, value, why
					end
				end
			end
		end
	end
	elevate()
	hunt.why = bestWhy
	return best, bestValue
end
do
	-- "It got away!": that animal is gone on the server, so stop shooting it.
	local refused = Remotes:FindFirstChild("HerdRefused")
	if refused then
		trackConnection(refused.OnClientEvent:Connect(function(id, reason)
			if reason == "Gone" and id ~= nil then
				hunt.gone[id] = os.clock() + 30
				hunt.refusedRun += 1
				hunt.refusedAt = os.clock()
			end
		end))
	end
	local kill = Remotes:FindFirstChild("HerdKill")
	if kill then
		trackConnection(kill.OnClientEvent:Connect(function(id, userId, name, scale, mutation, ...)
			if userId ~= LocalPlayer.UserId then
				local other = hunt.shots[id]
				hunt.shots[id] = nil
				if other and other.model then
					other.model:Destroy()
				end
				return
			end
			hunt.refusedRun = 0
			playShot(id, name, scale, mutation, { ... })
			for _, entry in pairs(far.cache) do
				for index2 = #entry.list, 1, -1 do
					if type(entry.list[index2]) == "table" and entry.list[index2].Id == id then
						table.remove(entry.list, index2)
					end
				end
			end
			if index.missing[name] then
				stats.indexed += 1
				notify("New in your Index", tostring(name) .. " (" .. tostring(index.missing[name]) .. ")")
				index.missing[name] = nil
			end
			stats.kills += 1
			-- The game locks your gun after a catch for as long as its catch
			-- reveal lasts: 4s for a plain one, up to 12s for big, mutated or
			-- rare ones. Shots in that time are ignored, so wait it out.
			local extra = { ... }
			local lock = (Herd and tonumber(Herd.KillLock)) or 4
			if Herd and type(Herd.killLockFor) == "function" then
				local okLock, value = pcall(Herd.killLockFor, false, type(extra[3]) == "table" and #extra[3] or 0, extra[1] == true, tonumber(scale) or 1, type(mutation) == "string" and mutation or nil, extra[4] == true)
				if okLock and tonumber(value) then
					lock = math.clamp(tonumber(value) - 0.4, lock, 12)
				end
			end
			hunt.lockUntil = os.clock() + lock
			local text = tostring(name)
			if mutation then
				text = tostring(mutation) .. " " .. text
				stats.mutated += 1
			end
			if tonumber(scale) and tonumber(scale) > 1 then
				text = text .. " x" .. tostring(scale)
			end
			local rank = 0
			if Eggs and type(Eggs.tierOf) == "function" and type(Eggs.TierRank) == "table" then
				local okTier, tier = pcall(Eggs.tierOf, name)
				rank = okTier and tonumber(Eggs.TierRank[tier]) or 0
			end
			if mutation or (tonumber(scale) or 1) >= 10 or (rank >= 8 and reachStage() <= 8) then
				notify("Caught " .. text, "")
			else
				noteActivity("Caught " .. text)
			end
		end))
	end
end
-- Far targets: the game only loads the stages around where your camera looks
-- (Stages 13-18 at full zoom), so Index and quest animals from earlier stages
-- (Desert, Snow, Spooky...) never show up. The server still lists every stage's
-- animals, so the hub asks for the stages it needs and shoots them by id.
local function farWanted()
	local names = {}
	local wants = questWants()
	for name in pairs(wants) do
		names[name] = "quest"
	end
	if STATE.completeIndex == true then
		for name in pairs(refreshIndex()) do
			names[name] = names[name] or "index"
		end
	end
	return names
end
local function farStages(names)
	local list, seen = {}, {}
	for name in pairs(names) do
		local stage = animalStage(name)
		if stage and stage > 0 and not seen[stage] then
			seen[stage] = true
			list[#list + 1] = stage
		end
	end
	table.sort(list)
	return list
end
STATE.farWanted = farWanted
task.spawn(function()
	elevate()
	local remote = Remotes:WaitForChild("HerdList", 30)
	while running() do
		if remote and STATE.autoHunt == true and (STATE.completeIndex == true or STATE.autoQuests == true) then
			local stages = farStages(farWanted())
			if #stages > 0 then
				far.next = far.next > #stages and 1 or far.next
				local stage = stages[far.next]
				far.next += 1
				if watchStages(far.activeStage, stage) then
					task.wait(0.4)
				end
				local ok, list = pcall(remote.InvokeServer, remote, stage)
				elevate()
				if ok and type(list) == "table" then
					far.cache[stage] = { at = os.clock(), list = list }
				end
			end
		end
		task.wait(1.5)
	end
end)
local function farTarget()
	if STATE.completeIndex ~= true and STATE.autoQuests ~= true then
		return nil
	end
	local names = farWanted()
	local best, bestWhy = nil, nil
	for _, entry in pairs(far.cache) do
		if os.clock() - entry.at < 20 then
			for _, herd in ipairs(entry.list) do
				local why = type(herd) == "table" and names[herd.Name]
				if why and not far.skip[herd.Id] and (not best or (why == "quest" and bestWhy ~= "quest")) then
					best, bestWhy = herd, why
				end
			end
		end
	end
	return best, bestWhy
end
STATE.farTarget = farTarget

local nearestMoth
local function stepHunt()
	if not enterScope() then
		STATE.status = "Couldn't get onto the shooting line"
		return
	end
	stepZoom()
	if cutscenePlaying() then
		STATE.status = "Hunting · watching the shot"
		return
	end
	if os.clock() < hunt.lockUntil then
		STATE.status = "Hunting · catching the " .. tostring(hunt.target or "animal")
		return
	end
	local cooldown = ((Herd and tonumber(Herd.ShotCooldown)) or 0.3) + 0.05
	if os.clock() - hunt.lastShot < cooldown then
		return
	end
	local moth = nearestMoth()
	if moth then
		hunt.lastShot = os.clock()
		fire("ShotFx", moth.Position)
		fire("ShotTarget", moth, moth.Position)
		stats.shots += 1
		hunt.target = "frost moth"
		STATE.status = string.format("Hunting · frost moth · %s shards", shortNumber(attr("FrostShards") or 0))
		return
	end
	local farHerd, farWhy = farTarget()
	if farHerd then
		local farStage = tonumber(farHerd.Stage)
		far.activeStage = farStage
		if farStage and not watching(farStage) then
			watchStages(farStage)
			STATE.status = string.format("Hunting · looking at Stage %s for the %s", tostring(farStage), farHerd.Name)
			return
		end
		hunt.lastShot = os.clock()
		fire("ShotFx", Vector3.new(0, tonumber(farHerd.Y) or 0, tonumber(farHerd.Z) or 0))
		fire("HerdShoot", farHerd.Id, STATE.luckyFor(nil) == true, counters.nextShot())
		stats.shots += 1
		hunt.target = farHerd.Name
		-- An animal that won't go down after a few shots gets skipped for a bit.
		far.misses[farHerd.Id] = (far.misses[farHerd.Id] or 0) + 1
		if far.misses[farHerd.Id] >= 4 then
			far.skip[farHerd.Id] = true
		end
		STATE.status = string.format("Hunting · %s · %s (Stage %s)", farHerd.Name, farWhy == "quest" and "for your quest" or "new for your Index", tostring(farHerd.Stage))
		return
	end
	if far.activeStage then
		-- Done with the far stage: hand the view back to the stages in front of you.
		far.activeStage = nil
		watchStages()
	end
	local target, value = bestTarget()
	if not target then
		STATE.status = string.format("Hunting · waiting for animals in range (Stage %s)", tostring(reachStage()))
		return
	end
	local useLucky = STATE.luckyFor(value)
	if useLucky == nil then
		STATE.status = string.format("Hunting · turning Lucky Snipe on for the %s ($%s/s)", target.Name, shortNumber(value))
		return
	end
	hunt.lastShot = os.clock()
	local id = target:GetAttribute("HerdId")
	local okPivot, pivot = pcall(target.GetPivot, target)
	if okPivot then
		fire("ShotFx", pivot.Position)
	end
	-- Keep a copy of the animal for the shot animation (like the game does).
	for oldId, old in pairs(hunt.shots) do
		if os.clock() - old.time > 3 then
			if old.model then
				old.model:Destroy()
			end
			hunt.shots[oldId] = nil
		end
	end
	if STATE.shotAnimation == true and okPivot then
		local okClone, copy = pcall(target.Clone, target)
		if okClone and copy then
			if hunt.shots[id] and hunt.shots[id].model then
				hunt.shots[id].model:Destroy()
			end
			hunt.shots[id] = { model = copy, hit = pivot.Position, time = os.clock() }
		end
	end
	fire("HerdShoot", id, useLucky, counters.nextShot())
	stats.shots += 1
	hunt.target = target.Name
	if useLucky and STATE.luckySnipe == true then
		STATE.lucky.target = target.Name
	end
	local reason = hunt.why == "quest" and " · for your quest" or hunt.why == "index" and " · new for your Index" or ""
	STATE.status = string.format("Hunting · %s ($%s/s)%s · Stage %s", target.Name, shortNumber(value), reason, tostring(reachStage()))
	if hunt.refusedRun >= 40 and os.clock() - hunt.refusedAt < 10 then
		-- Every shot comes back "It got away!" (the game's own shots too): the
		-- server isn't letting this account catch right now.
		STATE.status = "Hunting · the game keeps saying \"It got away!\" on every shot. Try rejoining another server"
	end
end

-- Training (AFK station) ----------------------------------------------------------
-- Standing on your station's circle shoots your training dummy by itself; every
-- shot is scope points (= range). The boost button doubles the speed for a bit.
local function myStation()
	local stations = Workspace:FindFirstChild("AfkStations")
	return stations and stations:FindFirstChild(tostring(LocalPlayer.UserId)) or nil
end
local trainState = { boostAt = 0 }
local function stepTrain()
	local station = myStation()
	local level = tonumber(attr("AfkTargetLevel")) or 0
	if level <= 0 then
		-- No dummy yet: the first one costs $1.
		fire("AfkUpgrade")
		task.wait(1)
		level = tonumber(attr("AfkTargetLevel")) or 0
		if level <= 0 then
			STATE.status = "Training · no dummy yet"
			return
		end
	end
	if not training() then
		leaveScope()
		local origin = station and station:GetAttribute("Origin")
		local spot = typeof(origin) == "CFrame" and origin.Position or (station and station:GetPivot().Position)
		local _, root = character()
		if not spot or not root then
			return
		end
		STATE.status = "Walking to your training dummy"
		walkTo(Vector3.new(spot.X, root.Position.Y, spot.Z), 20, function()
			return training()
		end)
		local started = os.clock()
		while not training() and os.clock() - started < 5 and running() do
			task.wait(0.2)
		end
		if not training() then
			return
		end
		noteActivity("Training on your " .. tostring(station and station:GetAttribute("DisplayName") or "dummy"))
	end
	if STATE.trainBoost == true and os.clock() - trainState.boostAt > ((AfkConfig and AfkConfig.Boost and tonumber(AfkConfig.Boost.Cooldown)) or 2.5) + 0.1 then
		trainState.boostAt = os.clock()
		counters.boost += 1
		fire("AfkBoost", counters.boost)
	end
	local passLeft = STATE.passTrainLeft()
	STATE.status = passLeft and string.format("Training · for your Christmas Pass · %s shots to go", shortNumber(passLeft))
		or string.format("Training · %s scope points · range Stage %s", shortNumber(attr("ScopePoints") or 0), tostring(reachStage()))
end

-- Pets ------------------------------------------------------------------------------
local function petState()
	local state = Inventory and Inventory.state
	return type(state) == "table" and state or { Pets = {}, MaxEquipped = 8 }
end
local petCache = { at = -1, list = {} }
local function petList()
	if os.clock() - petCache.at < 1 then
		return petCache.list
	end
	local list = {}
	for id, pet in pairs(petState().Pets or {}) do
		if type(pet) == "table" then
			pet.Id = pet.Id or id
			list[#list + 1] = pet
		end
	end
	petCache.at, petCache.list = os.clock(), list
	return list
end
STATE.petList = petList
local TIER_KEEP = { Legendary = 5, Mythic = 6, Humanoid = 7, Secret = 8, Ancient = 9, Divine = 10 }
local function tierRank(name)
	if Eggs and type(Eggs.tierOf) == "function" and type(Eggs.TierRank) == "table" then
		local ok, tier = pcall(Eggs.tierOf, name)
		if ok and tier then
			return tonumber(Eggs.TierRank[tier]) or 0, tier
		end
	end
	return 0, nil
end
local pets = { equipAt = 0, sellAt = 0 }
local function stepPets()
	if not Inventory then
		return
	end
	local list = petList()
	-- Equip best: the game puts your best earners in your pen.
	if STATE.autoEquip == true and os.clock() - pets.equipAt > 10 then
		-- Only when it changes something: a free pen slot, or a backpack pet
		-- that earns more than your worst one out.
		local equipped, worstOut, bestIn = 0, math.huge, -1
		for _, pet in ipairs(list) do
			local cash = tonumber(pet.Cash) or 0
			if pet.Equipped then
				equipped += 1
				worstOut = math.min(worstOut, cash)
			else
				bestIn = math.max(bestIn, cash)
			end
		end
		local slots = tonumber(petState().MaxEquipped) or 8
		if bestIn >= 0 and (equipped < slots or bestIn > worstOut) then
			pets.equipAt = os.clock()
			pcall(Inventory.send, "EquipBest")
			elevate()
		end
	end
	-- Sell: the backpack holds 60. Keeps mutated pets, the rarity you pick and
	-- above, and anything earning as much as your worst equipped pet.
	if STATE.autoSell == true and os.clock() - pets.sellAt > 15 then
		local limit = tonumber(STATE.sellAt) or 45
		if #list >= limit then
			pets.sellAt = os.clock()
			local worstEquipped = math.huge
			for _, pet in ipairs(list) do
				if pet.Equipped then
					worstEquipped = math.min(worstEquipped, tonumber(pet.Cash) or 0)
				end
			end
			local keepRank = ({ ["Never sell Legendary+"] = 5, ["Never sell Mythic+"] = 6, ["Never sell Epic+"] = 4, ["Sell anything spare"] = 99 })[STATE.sellKeep] or 5
			local sold, earned = 0, 0
			-- Keeping nothing spare: put your best in the pen, then sell the whole
			-- backpack in one go (one by one takes minutes with big backpacks).
			local passPet = false
			for _, pet in ipairs(list) do
				passPet = passPet or (not pet.Equipped and STATE.passPets[pet.Animal or ""] == true)
			end
			if keepRank == 99 and STATE.keepMutated ~= true and not passPet then
				local better = false
				for _, pet in ipairs(list) do
					if not pet.Equipped and (tonumber(pet.Cash) or 0) > worstEquipped then
						better = true
						break
					end
				end
				if better then
					pcall(Inventory.send, "EquipBest")
					elevate()
					task.wait(1.5)
				end
				for _, pet in ipairs(list) do
					if not pet.Equipped then
						sold += 1
						earned += tonumber(pet.Sell) or 0
					end
				end
				if sold > 0 then
					pcall(Inventory.send, "SellAll")
					elevate()
					stats.sold += sold
					noteActivity(string.format("Sold %d spare pets for $%s", sold, shortNumber(earned)))
				end
				return
			end
			for _, pet in ipairs(list) do
				local rank = tierRank(pet.Animal or "")
				local keep = pet.Equipped or pet.Locked or STATE.passPets[pet.Animal or ""] or (pet.Mutation and STATE.keepMutated == true)
					or rank >= keepRank or (tonumber(pet.Cash) or 0) >= worstEquipped
				if not keep and running() then
					pcall(Inventory.send, "Sell", pet.Id)
					elevate()
					sold += 1
					earned += tonumber(pet.Sell) or 0
					task.wait(0.15)
				end
			end
			if sold > 0 then
				stats.sold += sold
				noteActivity(string.format("Sold %d spare pets for $%s", sold, shortNumber(earned)))
			end
		end
	end
end

-- Upgrades --------------------------------------------------------------------------
-- Everything worth buying, cheapest first: the next training dummy (more scope
-- points a shot), the next farm level (more pets out earning) and the next gun
-- (more luck dice slots).
local function money()
	return tonumber(attr("Money")) or 0
end
local function nextDummy()
	local level = tonumber(attr("AfkTargetLevel")) or 0
	local info = AfkConfig and AfkConfig.Levels and AfkConfig.Levels[level + 1]
	return info and tonumber(info.Price) or nil, info and info.Name
end
local function myFarm()
	local farms = Workspace:FindFirstChild("Farms")
	for _, farm in ipairs(farms and farms:GetChildren() or {}) do
		if farm:GetAttribute("Owner") == LocalPlayer.UserId then
			return farm
		end
	end
	return nil
end
local function nextFarm()
	local farm = myFarm()
	local level = farm and tonumber(farm:GetAttribute("Level")) or 1
	local price = Farm and Farm.Prices and Farm.Prices[level + 1]
	return tonumber(price), level + 1, farm
end
local function ownedGuns()
	local owned = {}
	for id in string.gmatch(tostring(attr("OwnedGuns") or ""), "%d+") do
		owned[tonumber(id)] = true
	end
	return owned
end
local function nextGun()
	local owned = ownedGuns()
	local best = nil
	for _, gun in ipairs(GunShop and GunShop.Guns or {}) do
		local id, name, _, price = gun[1], gun[2], gun[3], gun[4]
		if id and not owned[id] and tonumber(price) and (not best or price < best.price) then
			best = { id = id, name = name, price = tonumber(price) }
		end
	end
	return best
end
local function bestOwnedGun()
	local owned = ownedGuns()
	local best, bestPrice = nil, -1
	for _, gun in ipairs(GunShop and GunShop.Guns or {}) do
		if owned[gun[1]] and (tonumber(gun[4]) or 0) > bestPrice then
			best, bestPrice = gun[1], tonumber(gun[4]) or 0
		end
	end
	return best
end
local function gunPad()
	for _, pad in ipairs(game:GetService("CollectionService"):GetTagged(GunShop and GunShop.PadTag or "GunShopPad")) do
		if pad:IsA("BasePart") then
			return pad
		end
	end
	local spawn = Workspace:FindFirstChild("Spawn")
	local shop = spawn and spawn:FindFirstChild("GunShop")
	local pad = shop and shop:FindFirstChild("GunShopPad")
	return pad and pad:IsA("BasePart") and pad or nil
end
local function buyGun(gun)
	if STATE.buying == true or attr("GunGame") == true then
		return false
	end
	local gmStep = attr("GMStep")
	if type(gmStep) == "string" and gmStep ~= "None" then
		return false
	end
	local pad = gunPad()
	local _, root = character()
	if not pad or not root then
		return false
	end
	-- Training and hunting run on another thread and will walk the character
	-- back if this flag is not set first. The server only accepts the buy
	-- inside GunShop.ServerReach (20 studs), so a shot from the dummy or the
	-- scope line is ignored.
	STATE.buying = true
	local bought = false
	local ok, err = pcall(function()
		leaveScope()
		leaveTraining()
		local _, rootNow = character()
		if not rootNow then
			return
		end
		STATE.status = "Buying the " .. tostring(gun.name)
		local reach = (GunShop and tonumber(GunShop.ServerReach) or 20)
		-- Stop well inside the pad. Firing at the edge fails: the server still
		-- has you back on the path, rejects the buy, then hunting walks you off.
		local limit = math.max(6, reach - 8)
		local arrived = walkTo(Vector3.new(pad.Position.X, rootNow.Position.Y, pad.Position.Z), 25, function(r)
			return flat(r.Position, pad.Position) <= limit
		end)
		local function currentRoot()
			local _, current = character()
			return current
		end
		local here = currentRoot()
		if not arrived or not here or flat(here.Position, pad.Position) > reach - 2 then
			STATE.status = "Couldn't reach the gun shop"
			return
		end
		local hum = here.Parent and here.Parent:FindFirstChildOfClass("Humanoid")
		if hum then
			hum:MoveTo(here.Position)
		end
		local settled = os.clock()
		while running() and os.clock() - settled < 0.8 do
			task.wait(0.1)
			here = currentRoot()
			if not here or flat(here.Position, pad.Position) > reach - 2 then
				STATE.status = "Couldn't reach the gun shop"
				return
			end
		end
		local function owned()
			return ownedGuns()[gun.id] == true
		end
		for _ = 1, 2 do
			if owned() then
				break
			end
			here = currentRoot()
			if not here or flat(here.Position, pad.Position) > reach - 2 then
				break
			end
			fire("GunShopBuy", gun.id)
			local started = os.clock()
			while running() and os.clock() - started < 2 do
				if owned() then
					break
				end
				task.wait(0.2)
			end
		end
		if owned() then
			fire("GunShopEquip", gun.id)
			task.wait(0.4)
			notify("New gun", tostring(gun.name))
			bought = true
		end
	end)
	STATE.buying = false
	if not ok then
		STATE.detail = tostring(err)
		return false
	end
	return bought
end
local shop = { at = 0, blocked = {} }
-- Fire an upgrade and only call it bought once the level really went up.
-- The game refuses quietly (in Gun Game, for one), and the hub used to say
-- "Bought dummy ..." every 4 seconds while nothing was bought.
local function upgraded(remote, levelAttr)
	local before = tonumber(attr(levelAttr)) or 0
	fire(remote)
	for _ = 1, 15 do
		task.wait(0.1)
		if (tonumber(attr(levelAttr)) or 0) > before then
			return true
		end
	end
	return false
end
local function stepShop()
	if os.clock() - shop.at < 4 then
		return
	end
	shop.at = os.clock()
	local options = {}
	if STATE.autoDummy == true and (shop.blocked.dummy or 0) < os.clock() then
		local price, name = nextDummy()
		if price then
			options[#options + 1] = { price = price, weight = STATE.boardMode == "Range" and 0.25 or STATE.boardMode == "Luck" and 1 or 0.5, label = "dummy " .. tostring(name), kind = "dummy", buy = function()
				return upgraded("AfkUpgrade", "AfkTargetLevel")
			end }
		end
	end
	if STATE.autoFarm == true and (shop.blocked.farm or 0) < os.clock() then
		local price, level = nextFarm()
		if price then
			options[#options + 1] = { price = price, label = "farm level " .. level, kind = "farm", buy = function()
				return upgraded("FarmUpgrade", "FarmLevel")
			end }
		end
	end
	if STATE.autoGuns == true then
		local gun = nextGun()
		if gun then
			options[#options + 1] = { price = gun.price, weight = STATE.boardMode == "Luck" and 0.5 or STATE.boardMode == "Range" and 2 or 1, label = "gun " .. tostring(gun.name), buy = function()
				return buyGun(gun)
			end }
		end
	end
	-- Cheapest first, except a dummy counts as half price: each dummy roughly
	-- doubles your training (range), and range is what unlocks the better stages.
	table.sort(options, function(a, b)
		return a.price * (a.weight or 1) < b.price * (b.weight or 1)
	end)
	local cheapest = options[1]
	shop.lastText = cheapest and string.format("Next: %s for $%s", cheapest.label, shortNumber(cheapest.price)) or "Everything bought"
	if cheapest and money() >= cheapest.price then
		if cheapest.buy() then
			stats.bought += 1
			notify("Bought " .. cheapest.label, "$" .. shortNumber(cheapest.price))
		else
			-- A failed gun walk used to retry the instant it finished, so hunting
			-- pulled you away and the next walk started in the same second.
			shop.at = os.clock()
			if cheapest.kind then
				shop.blocked[cheapest.kind] = os.clock() + 60
			end
		end
	end
	-- Always hold your best gun.
	local best = bestOwnedGun()
	if STATE.autoGuns == true and best and tonumber(attr("GunId")) ~= best then
		fire("GunShopEquip", best)
	end
end

-- Free rewards ----------------------------------------------------------------------
local claims = { at = 0, chestTried = false }
local function stepClaims()
	if STATE.autoClaim ~= true or os.clock() - claims.at < 60 then
		return 0
	end
	claims.at = os.clock()
	local count = 0
	-- The event bonus (2x training) when you're signed up for the game's event.
	local okEvent, result = invoke("EventClaim")
	if okEvent and result then
		count += 1
	end
	if attr("FreeChestClaimed") ~= true and not claims.chestTried then
		claims.chestTried = true
		fire("FreeChestClaim")
	end
	stats.claimed += count
	return count
end
STATE.claimNow = function()
	claims.at = 0
	return stepClaims()
end

-- Tutorial --------------------------------------------------------------------------
-- New accounts: the game's 7-step tutorial (hunt, place, buy a dummy, train,
-- leave, buy a gun, hunt again). The normal loops already do every step; this
-- only makes sure each one happens in order.
local function tutorialStep()
	local step = tonumber(attr("Tutorial")) or 0
	local done = TutorialConfig and TutorialConfig.Done or 8
	if step <= 0 or step >= done then
		return nil
	end
	return TutorialConfig and TutorialConfig.Steps and TutorialConfig.Steps[step] or tostring(step)
end
STATE.tutorialStep = tutorialStep
local function stepTutorial()
	local step = tutorialStep()
	if not step or STATE.autoTutorial ~= true then
		return false
	end
	STATE.detail = "Tutorial: " .. tostring(step)
	if step == "Shoot" or step == "ShootAgain" then
		stepHunt()
	elseif step == "Place" then
		leaveScope()
		local farm = myFarm()
		local area = farm and farm:GetAttribute("Area")
		local _, root = character()
		if typeof(area) == "CFrame" and root then
			walkTo(Vector3.new(area.Position.X, root.Position.Y, area.Position.Z + 8), 15, function(r)
				return flat(r.Position, area.Position) < 18
			end)
			pcall(Inventory.send, "EquipBest")
			for _, pet in ipairs(petList()) do
				pcall(Inventory.holdPet, pet.Id)
				elevate()
				task.wait(0.4)
				pcall(Inventory.send, "PlacePet", area.Position)
				elevate()
				break
			end
			task.wait(1)
		end
	elseif step == "Dummy" then
		fire("AfkUpgrade")
		task.wait(1)
	elseif step == "Train" then
		stepTrain()
	elseif step == "Leave" then
		leaveTraining()
	elseif step == "Gun" then
		local gun = nextGun()
		if gun and money() >= gun.price then
			buyGun(gun)
		else
			stepHunt()
		end
	end
	return true
end

-- Main loop: hunt and train in turns (both need you standing somewhere).
local cycle = { mode = "hunt", since = os.clock() }
STATE.cycle = cycle
-- Weather: every 30 minutes the game runs a weather for 5 minutes (Golden Sun:
-- half of all catches are at least Gold). Hunting nonstop through it is worth
-- far more than training then.
local weather = { last = nil }
local function weatherNow()
	if not Weather or type(Weather.current) ~= "function" then
		return nil
	end
	local ok, current = pcall(Weather.current)
	elevate()
	if ok and type(current) == "table" and current.Name then
		local untilAt = tonumber(current.Until)
		if not untilAt or untilAt > Workspace:GetServerTimeNow() then
			return current
		end
	end
	return nil
end
local function weatherText()
	local current = weatherNow()
	local now = Workspace:GetServerTimeNow()
	if current then
		local left = math.max(0, math.floor((tonumber(current.Until) or now) - now))
		return string.format("%s now (%s) · %d:%02d left", tostring(current.Name), tostring(current.Says or current.Tip or ""), left // 60, left % 60)
	end
	if Weather and type(Weather.nextStart) == "function" then
		local okNext, nextAt = pcall(Weather.nextStart)
		if okNext and tonumber(nextAt) then
			local wait = math.max(0, math.floor(nextAt - now))
			return string.format("Next weather in %d:%02d", wait // 60, wait % 60)
		end
	end
	return "No weather right now"
end
STATE.weatherNow = weatherNow
STATE.weatherText = weatherText

-- The game's global leaderboards (top 50): Money (all you've ever earned),
-- Animals (how many you've caught) and Luck (your rarest catch).
local BOARDS = {
	{ key = "money", label = "Money", attr = "Earned", money = true },
	{ key = "animals", label = "Animals", attr = "Caught" },
	{ key = "luck", label = "Luck", attr = "BestCatch", odds = true },
}
STATE.boardText = function()
	local folder = ReplicatedStorage:FindFirstChild("Leaderboards")
	local lines = {}
	for _, board in ipairs(BOARDS) do
		local holder = folder and folder:FindFirstChild(board.key)
		local ok, rows = pcall(function()
			return HttpService:JSONDecode(holder.Value)
		end)
		local mine = tonumber(attr(board.attr)) or 0
		local function show(value)
			if board.money then
				return "$" .. shortNumber(value)
			elseif board.odds then
				return "1 in " .. shortNumber(value)
			end
			return shortNumber(value)
		end
		if ok and type(rows) == "table" and #rows > 0 then
			local rank = nil
			for index, row in ipairs(rows) do
				if type(row) == "table" and tonumber(row.id) == LocalPlayer.UserId then
					rank = index
					break
				end
			end
			if rank then
				lines[#lines + 1] = string.format("%s: #%d (%s)", board.label, rank, show(mine))
			else
				local last = rows[#rows]
				local need = type(last) == "table" and tonumber(last.value) or 0
				lines[#lines + 1] = string.format("%s: %s · top 50 needs %s", board.label, show(mine), show(need))
			end
		else
			lines[#lines + 1] = string.format("%s: %s", board.label, show(mine))
		end
	end
	return table.concat(lines, "\n")
end

local cutscene = { since = nil, promptAt = nil }
local function stepCutscene()
	if not cutscenePlaying() then
		cutscene.since, cutscene.promptAt = nil, nil
		return false
	end
	cutscene.since = cutscene.since or os.clock()
	STATE.status = "Hunting · watching the shot"
	-- The game waits for a click on "TO CONTINUE" at the end; the hub gives you
	-- a moment to see the catch, then continues for you.
	local gui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local holder = gui and gui:FindFirstChild("ShotCutscene")
	local prompt = holder and holder:FindFirstChild("PressLine", true)
	if prompt and not cutscene.promptAt then
		cutscene.promptAt = os.clock()
	end
	if cutscene.promptAt and os.clock() - cutscene.promptAt > 1.2 and prompt then
		pcall(prompt.Destroy, prompt)
		elevate()
	elseif os.clock() - cutscene.since > 30 then
		pcall(ShotCutscene.cancel)
		elevate()
		cutscene.since, cutscene.promptAt = nil, nil
		task.wait(0.5)
	end
	return true
end

-- Eggs (Christmas Pass eggs, shop eggs): hold the egg and put it in your pen
-- to hatch it. A full pen refuses eggs, so the hub lifts your worst pet out
-- first and puts your best pets back after the hatch.
local eggs = { at = 0 }
local function eggList()
	local list = {}
	local state = Inventory and Inventory.state
	for id, count in pairs(type(state) == "table" and type(state.Eggs) == "table" and state.Eggs or {}) do
		if (tonumber(count) or 0) > 0 then
			list[#list + 1] = id
		end
	end
	return list
end
STATE.eggCount = function()
	return #eggList()
end
local function stepEggs()
	if STATE.autoHatch ~= true or not Inventory or os.clock() - eggs.at < 20 then
		return false
	end
	local list = eggList()
	if #list == 0 then
		return false
	end
	eggs.at = os.clock()
	local farm = myFarm()
	local area = farm and farm:GetAttribute("Area")
	local _, root = character()
	if typeof(area) ~= "CFrame" or not root then
		return false
	end
	leaveScope()
	leaveTraining()
	STATE.status = "Hatching your egg"
	walkTo(Vector3.new(area.Position.X, root.Position.Y, area.Position.Z + 8), 20, function(r)
		return flat(r.Position, area.Position) < 14
	end)
	local result = nil
	local remote = Remotes:FindFirstChild("EggResult")
	local conn = remote and remote.OnClientEvent:Connect(function(info)
		if type(info) == "table" then
			result = info
		end
	end)
	local function place(id)
		result = nil
		if LocalPlayer:GetAttribute("HeldEgg") ~= id then
			pcall(Inventory.holdEgg, id)
			elevate()
			task.wait(0.8)
		end
		pcall(Inventory.send, "PlaceEgg", area.Position)
		elevate()
		local started = os.clock()
		while not result and os.clock() - started < 3 do
			task.wait(0.1)
		end
		return result
	end
	local placed = 0
	for _, id in ipairs(list) do
		local answer = place(id)
		if answer and answer.Ok == false and tostring(answer.Text):lower():find("full") then
			-- Lift the worst pet out of the pen to make room.
			local worst, worstCash = nil, math.huge
			for _, pet in ipairs(petList()) do
				if pet.Equipped and (tonumber(pet.Cash) or 0) < worstCash then
					worst, worstCash = pet, tonumber(pet.Cash) or 0
				end
			end
			if worst then
				pcall(Inventory.send, "Unequip", worst.Id)
				elevate()
				task.wait(1)
				answer = place(id)
			end
		end
		if not answer or answer.Ok ~= false then
			placed += 1
			stats.hatched += 1
		else
			noteActivity("Couldn't hatch the egg: " .. tostring(answer.Text))
			break
		end
		task.wait(0.5)
	end
	if conn then
		conn:Disconnect()
	end
	if placed > 0 then
		notify(string.format("Hatched %d egg%s", placed, placed == 1 and "" or "s"), "Your best pets are back in your pen")
		task.wait(6)
		pcall(Inventory.send, "EquipBest")
		elevate()
	end
	pcall(Inventory.putAway)
	elevate()
	return true
end

-- Pop-ups that wait for you: "CLICK TO CONTINUE" after a hatch and the
-- "AWESOME!" reward card. The hub gives you a moment to see them, then
-- presses on for you.
local popups = { seen = {} }
local function stepPopups()
	if STATE.skipPopups ~= true then
		return
	end
	local gui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	if not gui then
		return
	end
	local now = os.clock()
	local hatch = gui:FindFirstChild("ShopHatch")
	local line = hatch and hatch:FindFirstChild("PressLine", true)
	if line then
		popups.seen[line] = popups.seen[line] or now
		if now - popups.seen[line] > 1.5 then
			pcall(line.Destroy, line)
			popups.seen[line] = nil
		end
	end
	local done = gui:FindFirstChild("PurchaseDone")
	local awesome = done and done:IsA("ScreenGui") and done.Enabled and done:FindFirstChild("Awesome", true)
	if awesome and awesome:IsA("GuiButton") and awesome.Visible then
		popups.seen[awesome] = popups.seen[awesome] or now
		if now - popups.seen[awesome] > 1.5 then
			popups.seen[awesome] = nil
			if typeof(firesignal) == "function" then
				pcall(firesignal, awesome.Activated)
			end
		end
	end
	for key in pairs(popups.seen) do
		if typeof(key) ~= "Instance" or not key.Parent then
			popups.seen[key] = nil
		end
	end
end

local globe = { shotAt = 0, hits = 0, kills = 0, told = false }
do
	local hit = Remotes:FindFirstChild("SnowGlobeHit")
	if hit then
		trackConnection(hit.OnClientEvent:Connect(function(kind, _, userId)
			if userId ~= LocalPlayer.UserId then
				return
			end
			if kind == "Hit" or kind == "Boss" then
				globe.hits += 1
			elseif kind == "Kill" then
				globe.kills += 1
			end
		end))
	end
end
local function globeHp()
	local left = {}
	for wave = 1, 6 do
		local raw = ReplicatedStorage:GetAttribute("SnowGlobeWave" .. wave)
		if type(raw) == "string" and raw ~= "" then
			local ok, list = pcall(HttpService.JSONDecode, HttpService, raw)
			if ok and type(list) == "table" then
				for _, row in ipairs(list) do
					if type(row) == "table" and row[1] ~= nil then
						left[row[1]] = tonumber(row[5]) or 0
					end
				end
			end
		end
	end
	return left
end
local function nearestYeti(root)
	local folder = Workspace:FindFirstChild("SnowGlobeLocal")
	if not folder then
		return nil
	end
	local left = globeHp()
	local best, bestDist = nil, math.huge
	for _, model in ipairs(folder:GetChildren()) do
		if model:IsA("Model") then
			local id = model:GetAttribute("YetiId")
			if id ~= nil and left[id] ~= 0 then
				local ok, pivot = pcall(model.GetPivot, model)
				if ok then
					local dist = (pivot.Position - root.Position).Magnitude
					if dist < bestDist then
						best, bestDist = id, dist
					end
				end
			end
		end
	end
	return best
end
local function dodgeCharge(root, hum)
	local raw = ReplicatedStorage:GetAttribute("SnowGlobeYetiAct")
	if type(raw) ~= "string" or raw == "" then
		return false
	end
	local ok, act = pcall(HttpService.JSONDecode, HttpService, raw)
	if not ok or type(act) ~= "table" or act.Kind ~= "charge" or type(act.Lane) ~= "table" then
		return false
	end
	local now = tonumber(ReplicatedStorage:GetAttribute("ServerClock")) or 0
	if tonumber(act.End) and now > tonumber(act.End) then
		return false
	end
	local lane = act.Lane
	local width = tonumber(lane[5]) or 16
	local start = Vector3.new(tonumber(lane[1]) or 0, root.Position.Y, tonumber(lane[2]) or 0)
	local finish = Vector3.new(tonumber(lane[3]) or 0, root.Position.Y, tonumber(lane[4]) or 0)
	local span = finish - start
	if span.Magnitude < 1 then
		return false
	end
	local dir = span.Unit
	local along = math.clamp((root.Position - start):Dot(dir), 0, span.Magnitude)
	local closest = start + dir * along
	local off = Vector3.new(root.Position.X - closest.X, 0, root.Position.Z - closest.Z)
	if off.Magnitude > width / 2 + 4 then
		return false
	end
	local side = Vector3.new(-dir.Z, 0, dir.X)
	if off.Magnitude > 0.2 and off.Unit:Dot(side) < 0 then
		side = -side
	end
	local goal = closest + side * (width / 2 + 8)
	hum:MoveTo(Vector3.new(goal.X, root.Position.Y, goal.Z))
	return true
end
local function stepSnowGlobe()
	if not inSnowGlobe() then
		globe.told = false
		return false
	end
	local _, root, hum = character()
	if not root or not hum then
		return true
	end
	if not globe.told then
		globe.told = true
		notify("Snow Globe", "Shooting the yetis. Hunting waits until you're back")
	end
	local dodging = dodgeCharge(root, hum)
	if not dodging then
		hum:MoveTo(root.Position)
	end
	local phase = tostring(ReplicatedStorage:GetAttribute("SnowGlobeState") or "Snow Globe")
	local state = phase
	if ReplicatedStorage:GetAttribute("SnowGlobeCore") == true then
		state = "Boss core"
	elseif ReplicatedStorage:GetAttribute("SnowGlobeDown") == true then
		state = "Boss down"
	end
	if os.clock() - globe.shotAt >= 0.2 then
		local yeti = nearestYeti(root)
		if yeti then
			globe.shotAt = os.clock()
			fire("SnowGlobeHit", "Yeti", yeti)
		else
			local folder = Workspace:FindFirstChild("SnowGlobeLocal")
			local corePart = folder and folder:FindFirstChild("CoreAim", true)
			if corePart or phase == "Boss" then
				globe.shotAt = os.clock()
				fire("SnowGlobeHit", "Boss", ReplicatedStorage:GetAttribute("SnowGlobeCore") == true)
			end
		end
	end
	STATE.status = string.format("Snow Globe · %s · %d hits · %d down%s", state, globe.hits, globe.kills, dodging and " · dodging" or "")
	return true
end

-- Frost event: moths only exist during a blizzard, and their parts are tagged
-- ShotTarget under FrostFlyers. A hit pays Frost Shards.
function nearestMoth()
	if STATE.frostEvent ~= true then
		return nil
	end
	local folder = Workspace:FindFirstChild("FrostFlyers")
	if not folder then
		return nil
	end
	local _, root = character()
	if not root then
		return nil
	end
	local best, bestDist = nil, math.huge
	for _, inst in ipairs(game:GetService("CollectionService"):GetTagged("ShotTarget")) do
		if typeof(inst) == "Instance" and inst:IsA("BasePart") and inst:IsDescendantOf(folder) then
			local dist = (inst.Position - root.Position).Magnitude
			if dist < bestDist then
				best, bestDist = inst, dist
			end
		end
	end
	return best
end
local FROST_COST = { 1000, 2000, 5000 }
local FROST_TRACK = { 1, 3, 5, 10, 20, 30 }
local frost = { rollAt = 0, moths = 0, skip = {} }
do
	local caught = Remotes:FindFirstChild("FrostFlyerCaught")
	if caught then
		trackConnection(caught.OnClientEvent:Connect(function()
			frost.moths += 1
		end))
	end
end
local function frostAfford()
	local shards = tonumber(attr("FrostShards")) or 0
	local step = 0
	for index, cost in ipairs(FROST_COST) do
		if shards >= cost then
			step = index
		end
	end
	return step
end
-- The machine only takes animals you caught (not Boost ones from passes or
-- eggs) whose mutation has a chance. Pick the one that gains the most on
-- average: chance x (Frost cash - cash now).
local frostMods = {}
local function frostModule(name, path)
	if frostMods[name] == nil then
		local ok, mod = pcall(function()
			local node = Shared
			for _, part in ipairs(path) do
				node = node:FindFirstChild(part)
			end
			return require(node)
		end)
		frostMods[name] = ok and type(mod) == "table" and mod or false
	end
	return frostMods[name] or nil
end
local function frostPet()
	local config = frostModule("config", { "Events", "FrostWeather", "Config" })
	local pets = frostModule("pets", { "Pets" })
	local best, bestGain = nil, -math.huge
	for _, pet in ipairs(STATE.petList and STATE.petList() or {}) do
		if type(pet) == "table" and pet.Id and not pet.Boost and pet.Mutation ~= "Frost" and (frost.skip[pet.Id] or 0) < os.clock() then
			local cash = tonumber(pet.Cash) or 0
			local chance, gain = 1, cash
			if config and type(config.chance) == "function" then
				local ok, value = pcall(config.chance, pet.Animal, pet.Mutation)
				chance = ok and tonumber(value) or 0
			end
			if chance > 0 then
				if pets and type(pets.cash) == "function" then
					local ok, frostCash = pcall(pets.cash, { animal = pet.Animal, scale = pet.Scale, mutation = "Frost" })
					if ok and tonumber(frostCash) then
						gain = chance * (tonumber(frostCash) - cash)
					end
				end
				if gain > 0 and gain > bestGain then
					best, bestGain = pet, gain
				end
			end
		end
	end
	return best
end
local function frostSpot()
	local machine = Workspace:FindFirstChild("FrostWeatherMachine")
	if not machine then
		return nil
	end
	local prompt = machine:FindFirstChild("FrostMachinePrompt", true)
	local part = prompt and prompt.Parent
	if part and part:IsA("BasePart") then
		return part.Position
	end
	local ok, pivot = pcall(machine.GetPivot, machine)
	return ok and pivot.Position or nil
end
local function atFrost(root, spot)
	return root and spot and flat(root.Position, spot) <= 10
end
local function frostInvoke(name, ...)
	local folder = ReplicatedStorage:FindFirstChild("FrostWeatherRemotes")
	local remote = folder and folder:FindFirstChild(name)
	if not remote or not remote:IsA("RemoteFunction") then
		return false, "missing " .. name
	end
	local packed = table.pack(...)
	local ok, result = pcall(function()
		return remote:InvokeServer(table.unpack(packed, 1, packed.n))
	end)
	elevate()
	if not ok then
		return false, result
	end
	return true, result
end
local function stepFrost()
	if STATE.frostEvent ~= true or ReplicatedStorage:GetAttribute("Released_FrostMachine") == false then
		return false
	end
	local step = frostAfford()
	local pet = step > 0 and frostPet() or nil
	local claimed = tonumber(attr("FrostClaimed")) or 0
	local tries = tonumber(attr("FrostTries")) or 0
	local gate = FROST_TRACK[claimed + 1]
	local needClaim = gate ~= nil and tries >= gate
	if not pet and not needClaim then
		return false
	end
	if os.clock() < frost.rollAt then
		return false
	end
	local spot = frostSpot()
	if not spot then
		return false
	end
	local _, root = character()
	if not atFrost(root, spot) then
		STATE.status = "Walking to the Frost Machine"
		leaveScope()
		local _, _, hum = character()
		if hum and hum.WalkSpeed < 1 then
			hum.WalkSpeed = 16
		end
		local reached = walkTo(spot, 25, function(now)
			return atFrost(now, spot)
		end)
		if not reached then
			frost.rollAt = os.clock() + 15
		end
		return true
	end
	if pet then
		frost.rollAt = os.clock() + 4
		STATE.status = string.format("Frost Machine · freezing %s", tostring(pet.Animal))
		local ok, result = frostInvoke("Try", pet.Id, step)
		if ok and type(result) == "table" and result.Ok == true then
			if result.Frost == true then
				notify("Frost", tostring(pet.Animal) .. " froze")
			else
				notify("Frost", string.format("%s didn't freeze (%s%%)", tostring(pet.Animal), tostring(result.Chance or "?")))
			end
		else
			local text = type(result) == "table" and tostring(result.Text or result.Error or "The roll didn't go through") or tostring(result)
			notify("Frost Machine", text)
			frost.skip[pet.Id] = os.clock() + 600
			frost.rollAt = os.clock() + 20
		end
		return true
	end
	frost.rollAt = os.clock() + 4
	local ok, result = frostInvoke("Claim", claimed + 1)
	if ok and type(result) == "table" and result.Ok == true then
		notify("Frost reward", "Claimed freeze reward " .. tostring(claimed + 1))
	else
		frost.rollAt = os.clock() + 20
	end
	return true
end

local ADMIN_ORDER = { "Luck", "Money", "Training", "Mystery", "Rare", "Size", "Mutation", "AfkStation" }
local ADMIN_HUNT = { Luck = true, Money = true, Mystery = true, Rare = true, Size = true, Mutation = true }
local ADMIN_TRAIN = { Training = true, AfkStation = true }
local adminSeen = ""
local function adminClock(data)
	local now = Workspace:GetServerTimeNow()
	if Clock and type(Clock.now) == "function" then
		local ok, value = pcall(Clock.now)
		if ok and tonumber(value) then
			now = value
		end
	end
	local left = math.max(0, math.floor((tonumber(data.Until) or now) - now))
	return string.format("%d:%02d", left // 60, left % 60)
end
local function adminLabel(kind, data)
	if kind == "Rare" then
		return "Rare spawns"
	end
	if kind == "Size" or kind == "Mutation" then
		local parts = {}
		for _, row in ipairs(type(data.Mix) == "table" and data.Mix or {}) do
			local name = tostring(row[1])
			if kind == "Size" and Mutations and type(Mutations.sizeName) == "function" then
				local ok, word = pcall(Mutations.sizeName, row[1])
				if ok and type(word) == "string" and word ~= "" then
					name = word
				end
			end
			parts[#parts + 1] = string.format("%s %d%%", name, math.floor((tonumber(row[2]) or 0) + 0.5))
		end
		return #parts > 0 and table.concat(parts, ", ") or kind
	end
	local title = kind == "AfkStation" and "Admin AFK" or kind
	return string.format("%sx %s", tostring(data.Mult or 1), title)
end
local function adminSummary()
	local active = {}
	if AdminBoosts and type(AdminBoosts.active) == "function" then
		local ok, list = pcall(AdminBoosts.active)
		elevate()
		if ok and type(list) == "table" then
			active = list
		end
	end
	local lines, keys = {}, {}
	local hunt, train = false, false
	for _, kind in ipairs(ADMIN_ORDER) do
		local data = active[kind]
		if type(data) == "table" then
			keys[#keys + 1] = kind
			hunt = hunt or ADMIN_HUNT[kind] == true
			train = train or ADMIN_TRAIN[kind] == true
			local who = type(data.By) == "string" and data.By ~= "" and (" · " .. data.By) or ""
			lines[#lines + 1] = string.format("%s · %s left%s", adminLabel(kind, data), adminClock(data), who)
		end
	end
	local key = table.concat(keys, ",")
	if key ~= adminSeen then
		local started = adminSeen == ""
		adminSeen = key
		if not started or key ~= "" then
			notify("Admin abuse", key == "" and "The boosts ended" or (lines[1] or "Boosts are up"))
		end
	end
	local text = #lines > 0 and table.concat(lines, "\n") or "Nothing up right now"
	if STATE.adminAbuse ~= true then
		text = text .. "\nPlaying them is off"
	end
	STATE.adminText = text
	if hunt then
		return "hunt"
	end
	if train then
		return "train"
	end
	return nil
end

-- Gun Game (Christmas Portal) ----------------------------------------------------
-- Every half hour a portal opens for 5 minutes. Inside you shoot waves of mobs
-- for Candy Canes. The hub walks in, aims, keeps its distance and lets the
-- game's own trigger do the shooting, so it fires at the gun's normal speed and
-- only hits what it can really see.
local stepGunGame
do
	local AIM_BIND = "ZinoosGunGameAim"
	local Flow
	pcall(function()
		local events = Shared:FindFirstChild("Events")
		local sleigh = events and events:FindFirstChild("SleighRun")
		if sleigh and sleigh:FindFirstChild("Flow") then
			Flow = gameModule(sleigh, "Flow")
		end
	end)
	local gg = {
		joinAt = 0, pickAt = 0, offsets = setmetatable({}, { __mode = "k" }), tracks = setmetatable({}, { __mode = "k" }),
		jumpLead = 0.34, rings = {}, throws = {}, held = false, playing = false, lastDir = Vector3.zero, stuck = 0, banned = nil, bannedUntil = 0,
	}
	local function now()
		if Clock and type(Clock.now) == "function" then
			local ok, value = pcall(Clock.now)
			if ok and tonumber(value) then
				return value
			end
		end
		return Workspace:GetServerTimeNow()
	end
	-- open?, and the time that changes (nil when the event is over).
	local function portal()
		if not Flow or type(Flow.portal) ~= "function" then
			return false, nil
		end
		local ok, open, untilAt = pcall(function()
			return Flow.portal(now(), Flow.state())
		end)
		elevate()
		if not ok then
			return false, nil
		end
		return open == true, tonumber(untilAt)
	end
	local function inside()
		return attr("GunGame") == true
	end
	STATE.inGunGame = inside
	STATE.gunGamePortal = portal
	-- Highest Wave: survive first, kills second.
	function gg.pushing()
		return STATE.gunGameGoal ~= "Candy Canes"
	end
	STATE.gunGamePushing = gg.pushing

	-- The game's plan: every gun with its damage, speed and kills needed.
	local planRaw, plan
	local function readPlan()
		local raw = ReplicatedStorage:GetAttribute("GunGamePlan")
		if raw ~= planRaw then
			planRaw = raw
			local ok, data = pcall(HttpService.JSONDecode, HttpService, raw)
			plan = ok and type(data) == "table" and data or nil
		end
		return plan
	end
	local function currentGun()
		local data = readPlan()
		local guns = data and data.Guns
		return guns and guns[tonumber(attr("GunGameGun")) or 1] or nil
	end
	-- Damage a second, counting groups hit and how easy the gun is to land.
	local function gunWorth(gun, single)
		local worth = (tonumber(gun.Damage) or 0) * (tonumber(gun.Rate) or 1) * (tonumber(gun.Pellets) or 1)
		if gun.Pellets then
			worth *= 0.7
		end
		if type(gun.Projectile) == "table" then
			worth *= 0.6
		end
		if gun.Blast and not single then
			worth *= 1.8
		end
		if gun.Pierce and not single then
			worth *= 1.1
		end
		if gun.Chain and not single then
			worth *= 1 + 0.5 * (tonumber(gun.Chain) or 0)
		end
		if type(gun.Spray) == "table" then
			worth *= 0.7
		end
		return worth
	end
	local function pickGun()
		if os.clock() - gg.pickAt < 1.5 then
			return
		end
		gg.pickAt = os.clock()
		local data = readPlan()
		local guns = data and data.Guns
		if type(guns) ~= "table" then
			return
		end
		local held = tonumber(attr("GunGameGun")) or 1
		local last = attr("GunGameAllGuns") == true and #guns or math.clamp(math.max(tonumber(attr("GunGameUnlocked")) or 1, held), 1, #guns)
		-- Kills only count towards the next gun while you hold your newest one,
		-- so hold that until every gun is unlocked. A boss gets the hardest hitter.
		-- While a boss is alive, keep the hardest hitter out the whole time:
		-- swapping guns back and forth loses the spin-up.
		local boss = gg.boss == true or (gg.target ~= nil and gg.target.Name == "Nutcracker")
		local best, bestWorth = held, -1
		if last < #guns and not boss and not gg.pushing() then
			best = last
		else
			for index = 1, last do
				local worth = gunWorth(guns[index], boss)
				if worth > bestWorth then
					best, bestWorth = index, worth
				end
			end
		end
		if best ~= held then
			fire("GunGamePick", best)
		end
	end

	-- The trigger. The game's own function comes first, then a normal click.
	local trigger
	local function findTrigger()
		if trigger ~= nil then
			return trigger
		end
		trigger = false
		pcall(function()
			if typeof(filtergc) == "function" then
				-- Since the game update the trigger lives in a shared
				-- FirstPersonShooting module, one copy per mode (Gold Mine,
				-- Goblin King, Gun Game): take the copy whose fire() is Gun Game's.
				local function isGunGame(fn)
					if string.find(tostring(debug.info(fn, "s")), "GunGame.GunGame", 1, true) then
						return true
					end
					local okUps, ups = pcall(debug.getupvalues, fn)
					for _, value in pairs(okUps and ups or {}) do
						local fire = type(value) == "table" and rawget(value, "fire")
						if type(fire) == "function" and string.find(tostring(debug.info(fire, "s")), "GunGame.GunGame", 1, true) then
							return true
						end
					end
					return false
				end
				for _, fn in ipairs(filtergc("function", { Name = "press" }, false)) do
					if isGunGame(fn) then
						trigger = function(down)
							fn("pad", down)
						end
						return
					end
				end
			end
		end)
		if trigger == false then
			pcall(function()
				if typeof(getconnections) ~= "function" then
					return
				end
				local input = game:GetService("UserInputService")
				local function handler(signal)
					for _, connection in ipairs(getconnections(signal)) do
						local ok, fn = pcall(function()
							return connection.Function
						end)
						if ok and type(fn) == "function" and string.find(tostring(debug.info(fn, "s")), "GunGame.GunGame", 1, true) then
							return fn
						end
					end
					return nil
				end
				local began, ended = handler(input.InputBegan), handler(input.InputEnded)
				if began and ended then
					local fake = { KeyCode = Enum.KeyCode.ButtonR2, UserInputType = Enum.UserInputType.Gamepad1 }
					trigger = function(down)
						(down and began or ended)(fake, false)
					end
				end
			end)
		end
		if trigger == false then
			trigger = function(down)
				if down == gg.clicked then
					return
				end
				gg.clicked = down
				local view = Workspace.CurrentCamera.ViewportSize / 2
				game:GetService("VirtualInputManager"):SendMouseButtonEvent(view.X, view.Y, 0, down, game, 0)
			end
		end
		return trigger
	end
	local function hold(down)
		if not down and not gg.held then
			return
		end
		gg.held = down
		local pull = findTrigger()
		pcall(pull, down)
		elevate()
	end

	-- Mobs.
	local function mobFolder()
		local folder = Workspace:FindFirstChild("GunGameMobs")
		local id = attr("GunGameRun")
		return folder and id ~= nil and folder:FindFirstChild(tostring(id)) or nil
	end
	local function runInfo(name)
		local runs = ReplicatedStorage:FindFirstChild("GunGameRuns")
		local run = runs and attr("GunGameRun") ~= nil and runs:FindFirstChild(tostring(attr("GunGameRun")))
		return run and run:GetAttribute(name)
	end
	local function middle(mob)
		local pivot = mob:GetPivot()
		local known = gg.offsets[mob]
		if not known or os.clock() - known.at > 0.5 then
			local ok, box = pcall(mob.GetBoundingBox, mob)
			known = { at = os.clock(), offset = ok and pivot:PointToObjectSpace(box.Position) or Vector3.zero }
			gg.offsets[mob] = known
		end
		return pivot:PointToWorldSpace(known.offset)
	end
	local function scan()
		local folder = mobFolder()
		local list = {}
		local clock = os.clock()
		for _, mob in ipairs(folder and folder:GetChildren() or {}) do
			if mob:IsA("Model") and mob:GetAttribute("Dead") ~= true and (tonumber(mob:GetAttribute("HP")) or 1) > 0 then
				local pos = middle(mob)
				local track = gg.tracks[mob]
				if not track then
					track = { pos = pos, at = clock, vel = Vector3.zero }
					gg.tracks[mob] = track
				elseif clock - track.at >= 0.08 then
					local vel = (pos - track.pos) / (clock - track.at)
					if vel.Magnitude < 90 then
						track.vel = track.vel:Lerp(vel, 0.5)
					end
					track.pos, track.at = pos, clock
				end
				list[#list + 1] = { mob = mob, pos = pos, vel = track.vel, shut = mob:GetAttribute("Shut") == true }
			end
		end
		return list
	end
	local sight = RaycastParams.new()
	sight.FilterType = Enum.RaycastFilterType.Exclude
	local function refreshSight()
		local ignore = { Workspace:FindFirstChild("GunGameMobs"), Workspace:FindFirstChild("GunGameGone"), Workspace.CurrentCamera }
		for _, player in ipairs(Players:GetPlayers()) do
			if player.Character then
				ignore[#ignore + 1] = player.Character
			end
		end
		sight.FilterDescendantsInstances = ignore
	end
	local function chooseTarget(list, from)
		local range = tonumber(plan and plan.Range) or 250
		local gun = currentGun()
		if gun and type(gun.Spray) == "table" then
			range = tonumber(gun.Spray.Reach) or 35
		end
		for _, entry in ipairs(list) do
			local distance = (entry.pos - from).Magnitude
			entry.distance = distance
			local score = distance
			if entry.mob == gg.target then
				score *= 0.7
			end
			if entry.mob.Name == "Nutcracker" then
				score += 30
			end
			local damage = gun and (tonumber(gun.Damage) or 50) * (tonumber(gun.Pellets) or 1) or 50
			if gg.pushing() then
				-- Whatever is about to reach you dies first: fast goblins and
				-- anything running straight at you.
				local toward = (from - entry.pos) * Vector3.new(1, 0, 1)
				local closing = toward.Magnitude > 0.1 and Vector3.new(entry.vel.X, 0, entry.vel.Z):Dot(toward.Unit) or 0
				score -= math.clamp(closing, 0, 40) * 0.6
				if (entry.mob.Name == "FrostGoblin" or entry.mob.Name == "PresentMimic") and distance < 40 then
					score -= 12
				end
				if distance < 18 then
					score -= 15
				end
				score += math.min((tonumber(entry.mob:GetAttribute("HP")) or damage) / damage, 12) * 0.5
			else
				-- Nearly dead ones first: kills unlock the better guns.
				score += math.min((tonumber(entry.mob:GetAttribute("HP")) or damage) / damage, 12) * 1.5
			end
			entry.score = (entry.shut or distance > range) and math.huge or score
		end
		table.sort(list, function(a, b)
			return a.score < b.score
		end)
		for index = 1, math.min(#list, 10) do
			local entry = list[index]
			if entry.score < math.huge and Workspace:Raycast(from, entry.pos - from, sight) == nil then
				return entry
			end
		end
		return nil
	end

	-- Where to aim: ahead of a moving mob for slow shots, higher for arcing ones.
	local function aimPoint(from)
		local mob = gg.target
		if not mob or not mob.Parent then
			return nil
		end
		local pos = middle(mob)
		local gun = currentGun()
		local shot = gun and type(gun.Projectile) == "table" and gun.Projectile or nil
		local speed = shot and tonumber(shot.Speed)
		if speed and speed > 0 then
			local track = gg.tracks[mob]
			local flight = (pos - from).Magnitude / speed
			if track then
				local vel = track.vel
				pos += Vector3.new(vel.X, 0, vel.Z) * math.min(flight, 1.2)
			end
			flight = (pos - from).Magnitude / speed
			if tonumber(shot.Gravity) then
				pos += Vector3.yAxis * (0.5 * shot.Gravity * flight * flight)
			end
		end
		return pos
	end
	local function canPlay()
		return inside() and attr("GunGameDead") ~= true and (tonumber(attr("GunGameStunUntil")) or 0) <= now()
	end
	-- A grown snowman's stomp sends out a ring: jump as it gets to you.
	local function jumpRings(root, hum)
		local clock = now()
		for index = #gg.rings, 1, -1 do
			local ring = gg.rings[index]
			local size = (clock - ring.start) * ring.speed
			if size > ring.reach then
				table.remove(gg.rings, index)
			else
				-- The server sees you a moment late, so be in the middle of the
				-- jump by the time the ring reaches where it thinks you are.
				local distance = flat(root.Position, ring.pos)
				local away = (distance - size) / ring.speed
				if distance < ring.reach + 6 and away < gg.jumpLead and away > 0.05 then
					hum.Jump = true
				end
			end
		end
	end
	local function aimStep(dt)
		local camera = Workspace.CurrentCamera
		if not running() or not gg.playing or not camera or camera.CameraType ~= Enum.CameraType.Custom or not canPlay() then
			return
		end
		if #gg.rings > 0 then
			local _, root, hum = character()
			if root and hum then
				jumpRings(root, hum)
			end
		end
		local from = camera.CFrame.Position
		local goal = aimPoint(from)
		if not goal or (goal - from).Magnitude < 1 then
			gg.aligned = false
			return
		end
		local look = camera.CFrame.LookVector
		local want = (goal - from).Unit
		-- Turns at a steady speed, then stays right on it (easing in would
		-- trail behind the mob while you run).
		local angle = math.acos(math.clamp(look:Dot(want), -1, 1))
		local turned = angle < 0.01 and want or look:Lerp(want, math.clamp(8 * dt / angle, 0, 1))
		if turned.Magnitude < 0.2 then
			turned = want
		end
		turned = turned.Unit
		camera.CFrame = CFrame.lookAt(from, from + turned)
		gg.aligned = turned:Dot(want) > 0.996
	end

	-- Moving: look at 16 ways to go, take the one that stays furthest from the
	-- mobs, the thrown gingerbread and the walls.
	local function floorUnder(root)
		local hit = Workspace:Raycast(root.Position, Vector3.new(0, -30, 0), sight)
		local part = hit and hit.Instance
		if part and part:IsA("BasePart") and part.Size.X > 60 and part.Size.Z > 60 then
			gg.floor = part
		end
		return gg.floor
	end
	local function danger(spot, list, floor)
		local total = 0
		for _, entry in ipairs(list) do
			local ahead = entry.pos + Vector3.new(entry.vel.X, 0, entry.vel.Z) * 0.4
			local distance = math.max(flat(spot, ahead), 1)
			if entry.shut then
				-- A closed present is a mimic waiting to jump out: in Highest Wave
				-- mode give it room so it doesn't wake up right next to you.
				total += gg.waking and 0 or distance < (gg.safe and 20 or 14) and (gg.safe and 10 or 4) or 0
			elseif distance < 70 then
				local big = entry.mob.Name == "Nutcracker" or entry.mob:GetAttribute("Grown") ~= nil
				local near = big and 26 or 12
				local weight = big and 150 or 60
				if gg.safe then
					near += 6
					weight *= (entry.mob.Name == "FrostGoblin" or entry.mob.Name == "PresentMimic") and 1.6 or 1.2
				end
				total += (distance < near and 12 or 0) + weight / distance
			end
		end
		local clock = os.clock()
		for index = #gg.throws, 1, -1 do
			local throw = gg.throws[index]
			if clock > throw.land + 0.2 then
				table.remove(gg.throws, index)
			else
				-- Incoming throws: get well clear of where they land.
				local d = flat(spot, throw.pos)
				if d < throw.radius + 4 then
					total += 80
				elseif d < throw.radius + 9 then
					total += 15
				end
			end
		end
		if floor and floor.Parent then
			local rel = floor.CFrame:PointToObjectSpace(spot)
			local margin = (tonumber(plan and plan.Edge) or 13.5) + 4
			local edgeX = math.abs(rel.X) - (floor.Size.X / 2 - margin)
			local edgeZ = math.abs(rel.Z) - (floor.Size.Z / 2 - margin)
			total += math.max(edgeX, 0) * 1.5 + math.max(edgeZ, 0) * 1.5
			total += (math.abs(rel.X) / floor.Size.X + math.abs(rel.Z) / floor.Size.Z) * 4
		end
		return total
	end
	local function move(root, hum, list, entry)
		local floor = floorUnder(root)
		local here = root.Position
		-- Stay in good shooting distance of the target, with a clear view of it.
		local gun = currentGun()
		local ideal = gun and (type(gun.Spray) == "table" and 24 or (gun.Pellets or gun.Projectile) and 30) or 45
		if (tonumber(attr("GunGameHP")) or 100) < 50 then
			ideal += 15
		end
		if gg.safe then
			ideal += 10
		end
		local focus = entry or list[1]
		if gg.boss or (focus and (focus.mob.Name == "Nutcracker" or focus.mob:GetAttribute("Grown") ~= nil)) then
			ideal = math.max(ideal, 45)
		end
		-- Only closed presents left: walk up to one so it wakes up and can be shot.
		gg.waking = entry == nil and #list > 0
		for _, other in ipairs(list) do
			gg.waking = gg.waking and other.shut
		end
		if gg.waking then
			table.sort(list, function(a, b)
				return a.distance < b.distance
			end)
			focus, ideal = list[1], 0
		end
		-- Boxed in (3+ close, or low HP with any close): stop lining up shots and
		-- just get out through the widest gap.
		local close, hp = 0, tonumber(attr("GunGameHP")) or 100
		local reach = gg.safe and 22 or 16
		for _, other in ipairs(list) do
			if not other.shut and flat(here, other.pos) < reach then
				close += (gg.safe and (other.mob.Name == "FrostGoblin" or other.mob.Name == "PresentMimic")) and 1.5 or 1
			end
		end
		local incoming = false
		for _, throw in ipairs(gg.throws) do
			if os.clock() <= throw.land + 0.2 and flat(here, throw.pos) < throw.radius + 4 then
				incoming = true
			end
		end
		local crowded = not gg.waking and (incoming or close >= (gg.safe and 2 or 3) or (hp < (gg.safe and 60 or 40) and close >= 1))
		gg.crowded = crowded
		local function gap(spot)
			local nearest = math.huge
			for _, other in ipairs(list) do
				if not other.shut then
					local ahead = other.pos + Vector3.new(other.vel.X, 0, other.vel.Z) * 0.5
					nearest = math.min(nearest, flat(spot, ahead))
				end
			end
			return math.min(nearest, gg.safe and 40 or 30)
		end
		local function engage(spot)
			if not focus or crowded then
				return crowded and -gap(spot) * 0.6 or 0
			end
			local off = math.abs(flat(spot, focus.pos) - ideal)
			local blocked = Workspace:Raycast(spot + Vector3.yAxis * 1.5, focus.pos - spot - Vector3.yAxis * 1.5, sight) ~= nil
			return math.max(off - 6, 0) * 0.12 + (blocked and 3 or 0)
		end
		local best, bestScore, bestSpot = Vector3.zero, danger(here, list, floor) + engage(here), nil
		for index = 0, 15 do
			local angle = index / 16 * math.pi * 2
			local dir = Vector3.new(math.cos(angle), 0, math.sin(angle))
			local hit = Workspace:Raycast(here - Vector3.yAxis, dir * 16, sight)
			local room = hit and hit.Distance or 16
			if room > 5 then
				local step = math.min(room - 3, crowded and 14 or 12)
				local spot = here + dir * step
				local score = danger(spot, list, floor) * 0.65 + danger(here + dir * step * 0.5, list, floor) * 0.35 + engage(spot)
				score += (16 - room) * 0.35 - dir:Dot(gg.lastDir) * 1.2
				if gg.banned and os.clock() < gg.bannedUntil and dir:Dot(gg.banned) > 0.6 then
					score += 20
				end
				if score < bestScore then
					best, bestScore, bestSpot = dir, score, spot
				end
			end
		end
		gg.lastDir = best
		if bestSpot then
			hum:MoveTo(bestSpot)
			local speed = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z).Magnitude
			if speed < 3 then
				gg.stuck += 1
				if gg.stuck == 4 then
					hum.Jump = true
				elseif gg.stuck > 9 then
					gg.banned, gg.bannedUntil, gg.stuck = best, os.clock() + 1.5, 0
				end
			else
				gg.stuck = 0
			end
		else
			gg.stuck = 0
			hum:MoveTo(here)
		end
	end
	local function listen(name, fn)
		local remote = Remotes:FindFirstChild(name)
		if remote and remote:IsA("RemoteEvent") then
			trackConnection(remote.OnClientEvent:Connect(fn))
		end
	end
	listen("GunGameStomp", function(pos, start, speed, reach)
		if typeof(pos) == "Vector3" and type(start) == "number" and type(speed) == "number" and type(reach) == "number" and speed > 0 then
			gg.rings[#gg.rings + 1] = { pos = pos, start = start, speed = speed, reach = reach }
		end
	end)
	listen("GunGameThrow", function(_, _, _, pos, flight, _, radius)
		if typeof(pos) == "Vector3" and type(flight) == "number" then
			gg.throws[#gg.throws + 1] = { pos = pos, land = os.clock() + flight, radius = type(radius) == "number" and radius or 4 }
		end
	end)
	listen("GunGameOver", function(kind, wave, kills, respawns, _, paid)
		if kind == "down" then
			gg.respawns = respawns == true
			gg.downAt = os.clock()
			if tonumber(paid) then
				gg.paid = tonumber(paid)
			end
		end
	end)

	local function stopPlaying()
		if gg.playing then
			gg.playing = false
			hold(false)
			pcall(function()
				RunService:UnbindFromRenderStep(AIM_BIND)
			end)
			gg.target = nil
			local _, root, hum = character()
			if root and hum then
				hum:MoveTo(root.Position)
			end
		end
	end
	hubCleanup(stopPlaying)
	function gg.caneCount()
		return tonumber(attr("CandyCanes")) or 0
	end
	local function play()
		if not gg.playing then
			gg.playing = true
			gg.floor, gg.target, gg.stuck = nil, nil, 0
			table.clear(gg.rings)
			table.clear(gg.throws)
			RunService:BindToRenderStep(AIM_BIND, Enum.RenderPriority.Camera.Value + 5, aimStep)
		end
		if not canPlay() then
			hold(false)
			-- Out for this round: go home for free (never the Robux respawn).
			if attr("GunGameDead") == true and gg.respawns == false and os.clock() - (gg.downAt or 0) > 2 and os.clock() - (gg.homeAt or 0) > 3 then
				gg.homeAt = os.clock()
				fire("GunGameRespawn", "home")
			end
			return
		end
		local _, root, hum = character()
		local camera = Workspace.CurrentCamera
		if not root or not hum or not camera then
			return
		end
		refreshSight()
		gg.safe = gg.pushing()
		pickGun()
		local list = scan()
		gg.boss = false
		for _, other in ipairs(list) do
			if other.mob.Name == "Nutcracker" and not other.shut then
				gg.boss = true
			end
		end
		local entry = chooseTarget(list, camera.CFrame.Position)
		gg.target = entry and entry.mob or nil
		if entry then
			gg.seenAt = os.clock()
			if gg.aligned or gg.held then
				hold(true)
			end
		elseif os.clock() - (gg.seenAt or 0) > 0.3 then
			hold(false)
		end
		local okPing, ping = pcall(LocalPlayer.GetNetworkPing, LocalPlayer)
		gg.jumpLead = math.clamp(0.24 + (okPing and ping or 0.1), 0.28, 0.45)
		move(root, hum, list, entry)
	end

	task.spawn(function()
		elevate()
		while running() do
			local wait = 0.4
			local ok, err = pcall(function()
				if inside() and not gg.was then
					gg.was = true
					gg.canes, gg.kills, gg.wave = gg.caneCount(), 0, 0
					gg.earned, gg.paid = 0, nil
					gg.bestBefore = tonumber(attr("GunGameDayWave")) or 0
				end
				-- Count only canes coming in, so Pass buys mid-run don't hide them.
				local nowCanes = gg.caneCount()
				if inside() and nowCanes > (gg.canes or nowCanes) then
					gg.earned = (gg.earned or 0) + nowCanes - gg.canes
				end
				gg.canes = nowCanes
				if inside() then
					gg.kills = math.max(gg.kills or 0, tonumber(attr("GunGameKills")) or 0)
					gg.wave = math.max(gg.wave or 0, tonumber(runInfo("Wave")) or 0)
				elseif gg.was then
					gg.was = false
					if STATE.gunGame == true then
						local won = math.max(gg.paid or 0, gg.earned or 0)
						local record = (gg.wave or 0) > (gg.bestBefore or 0) and "  ·  New best today!" or ""
						notify("Gun Game finished", string.format("Wave %d  ·  %d kills  ·  +%s Candy Canes%s", gg.wave or 0, gg.kills or 0, shortNumber(math.max(won, 0)), record))
					end
				end
				if STATE.gunGame == true and inside() then
					play()
					wait = 0.08
				else
					stopPlaying()
				end
			end)
			elevate()
			if not ok then
				warn("[Zinoos hub] Gun Game: " .. tostring(err))
				wait = 1
			end
			task.wait(wait)
		end
	end)

	function gg.zone()
		for _, part in ipairs(game:GetService("CollectionService"):GetTagged("SleighRunPortalZone")) do
			if part:IsA("BasePart") and part:IsDescendantOf(Workspace) then
				return part
			end
		end
		return nil
	end
	-- True while the Gun Game has the character (hunting and shopping wait).
	function stepGunGame()
		if inside() then
			STATE.status = STATE.gunGame == true and string.format("Gun Game  ·  wave %d  ·  %d kills", tonumber(runInfo("Wave")) or 0, tonumber(attr("GunGameKills")) or 0) or "In the Gun Game (Auto Gun Game is off)"
			return true
		end
		if STATE.gunGame ~= true or STATE.buying == true or os.clock() < gg.joinAt or inSnowGlobe() then
			return false
		end
		local open, untilAt = portal()
		if not open or not untilAt or untilAt - now() < 8 then
			return false
		end
		local door = gg.zone()
		if not door then
			return false
		end
		STATE.status = "Going to the Christmas Portal"
		leaveScope()
		leaveTraining()
		local _, root, hum = character()
		if not root then
			return true
		end
		if hum.WalkSpeed < 1 then
			hum.WalkSpeed = 16
		end
		local function there(part)
			local rel = door.CFrame:PointToObjectSpace(part.Position)
			return math.abs(rel.X) < door.Size.X / 2 - 2 and math.abs(rel.Z) < door.Size.Z / 2 - 2
		end
		if not there(root) and not walkTo(Vector3.new(door.Position.X, root.Position.Y, door.Position.Z), 35, there) then
			gg.joinAt = os.clock() + 15
			return true
		end
		-- The server sees you arrive a moment later and makes you wait between
		-- tries, so stand in the doorway and ask again instead of walking off.
		for _ = 1, 6 do
			task.wait(0.4)
			if not running() or STATE.gunGame ~= true or inside() then
				break
			end
			local joined, reply = false, nil
			local answered = false
			task.spawn(function()
				pcall(function()
					joined, reply = Remotes.SleighRunJoin:InvokeServer()
				end)
				answered = true
			end)
			local asked = os.clock()
			while not answered and not inside() and os.clock() - asked < 6 do
				task.wait(0.1)
			end
			elevate()
			STATE.gunGameReply = reply
			if joined == true then
				notify("Gun Game", "Joined. Shooting the waves for Candy Canes")
				local started = os.clock()
				while running() and not inside() and os.clock() - started < 10 do
					task.wait(0.2)
				end
				gg.joinAt = os.clock() + 3
				return true
			end
			task.wait(2.6)
		end
		gg.joinAt = os.clock() + 20
		return true
	end
	STATE.gunGameText = function()
		if inside() then
			local won = gg.earned or 0
			return string.format("Wave %d  ·  %d enemies left  ·  %d kills\n%d HP  ·  +%s Candy Canes this run\nBest today: wave %d", tonumber(runInfo("Wave")) or 0, tonumber(runInfo("Left")) or 0, tonumber(attr("GunGameKills")) or 0, math.ceil(tonumber(attr("GunGameHP")) or 0), shortNumber(math.max(won, 0)), tonumber(attr("GunGameDayWave")) or 0)
		end
		local best = tonumber(attr("GunGameDayWave")) or 0
		local bestText = best > 0 and string.format("\nBest today: wave %d", best) or ""
		local open, untilAt = portal()
		if not untilAt then
			return "The Christmas Portal isn't running right now" .. bestText
		end
		local left = math.max(0, math.floor(untilAt - now()))
		return string.format(open and "The portal is open  ·  closes in %d:%02d" or "The portal opens in %d:%02d", left // 60, left % 60) .. bestText
	end
end

-- Gold Mine (the Goblin Mine rift). Every half hour (:00 and :30) a rift opens
-- for 5 minutes on the shooting line. One shot takes you in. Then the game's
-- steps, in order: go to the campfire, shoot goblins for coal (it feeds the fire
-- by itself), grab the flamethrower, light it on the pad, melt the ice gate,
-- walk the caves, then melt the ice shards in the mine. Every 30 shards fill the
-- candy press, and a pull of its lever makes 600 Candy Canes into your sack. The
-- shards grow back, so it keeps melting and pressing for the whole visit, then
-- slides home with the sack (paid out at the bottom) and goes back through the
-- rift in time for the next one.
local stepGoldMine
do
	local folder = Shared:FindFirstChild("GoldMine")
	local GMConfig = folder and gameModule(folder, "Config")
	local GMSchedule = folder and gameModule(folder, "Schedule")
	local gm = {
		joinAt = 0, enteredAt = nil, stepName = "None", stepSince = os.clock(), presses = 0, made = 0, paid = 0,
		canesBefore = nil, lastSync = 0, slideFrom = nil, leaving = false, homeAt = 0, sellAt = 0,
	}
	local function gmNow()
		if GMSchedule and type(GMSchedule.now) == "function" then
			local ok, value = pcall(GMSchedule.now)
			if ok and tonumber(value) then
				return value
			end
		end
		return Workspace:GetServerTimeNow()
	end
	-- open?, and the time that changes (closing time when open, next opening when shut).
	local function riftOpen(at)
		if not GMSchedule or type(GMSchedule.open) ~= "function" then
			return false, nil
		end
		local ok, open, untilAt = pcall(GMSchedule.open, at)
		if not ok then
			return false, nil
		end
		return open == true, tonumber(untilAt)
	end
	local function step()
		local value = attr("GMStep")
		return type(value) == "string" and value or "None"
	end
	local function inside()
		return step() ~= "None"
	end
	STATE.inGoldMine = inside
	local function cfg(group, key, default)
		local t = GMConfig and GMConfig[group]
		local v = type(t) == "table" and t[key] or nil
		return v ~= nil and v or default
	end
	local function marker(name)
		local mine = Workspace:FindFirstChild("GoldMine")
		local markers = mine and mine:FindFirstChild("Markers")
		return markers and markers:FindFirstChild(name)
	end
	local function where(inst)
		if not inst then
			return nil
		end
		if inst:IsA("BasePart") then
			return inst.Position
		end
		if inst:IsA("Model") then
			local ok, pivot = pcall(inst.GetPivot, inst)
			return ok and pivot.Position or nil
		end
		return nil
	end
	local function remote(name)
		local r = Remotes:FindFirstChild(name)
		return r and r:IsA("RemoteEvent") and r or nil
	end
	-- Inside the mine the camp, the gate, the shards and the slide are hundreds
	-- of studs apart, so the hub glides you there: quick, smooth start and stop,
	-- always upright and facing what you're going to (no snapping, no spinning).
	local mv = {}
	function mv.upright(pos, look)
		if look and Vector3.new(look.X - pos.X, 0, look.Z - pos.Z).Magnitude > 0.05 then
			return CFrame.lookAt(pos, Vector3.new(look.X, pos.Y, look.Z))
		end
		local _, root = character()
		local face = root and root.CFrame.LookVector or Vector3.new(0, 0, -1)
		face = Vector3.new(face.X, 0, face.Z)
		if face.Magnitude < 0.05 then
			face = Vector3.new(0, 0, -1)
		end
		return CFrame.lookAt(pos, pos + face.Unit)
	end
	function mv.still(root, cf)
		mv.target = cf
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		root.CFrame = cf
	end
	-- While you're in the camp, the caves and the mine the hub holds your
	-- character every frame, with no bumping into rocks and no tripping, so
	-- nothing can knock you over or fling you. The slide is left to the game.
	mv.noTrip = { Enum.HumanoidStateType.FallingDown, Enum.HumanoidStateType.Ragdoll, Enum.HumanoidStateType.Flying }
	function mv.setKeep(on)
		if mv.keep == on then
			return
		end
		mv.keep = on
		if not on then
			mv.target = nil
		end
		local _, _, hum = character()
		if hum then
			for _, state in ipairs(mv.noTrip) do
				pcall(hum.SetStateEnabled, hum, state, not on)
			end
		end
	end
	trackConnection(RunService.Stepped:Connect(function()
		if not mv.keep or not mv.target then
			return
		end
		local st = attr("GMStep")
		if st ~= "Camp" and st ~= "Torch" and st ~= "Caves" and st ~= "Mine" then
			-- The slide (or home) started: hand the character back right away.
			mv.setKeep(false)
			return
		end
		local char, root = character()
		if not root then
			return
		end
		for _, part in ipairs(char:GetChildren()) do
			if part:IsA("BasePart") and part.CanCollide then
				part.CanCollide = false
			end
		end
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		root.CFrame = mv.target
	end))
	hubCleanup(function()
		mv.setKeep(false)
	end)
	-- The slide home: steers you around the crates with the game's own
	-- left/right steering (A/D), like a good player would. Every crate sits on
	-- one side, so it keeps you just over the middle on the other side.
	mv.slide = { keys = {} }
	function mv.press(key, down)
		if mv.slide.keys[key] == down then
			return
		end
		mv.slide.keys[key] = down
		local ok, vim = pcall(game.GetService, game, "VirtualInputManager")
		if ok and vim then
			pcall(vim.SendKeyEvent, vim, down, key, false, game)
		end
	end
	function mv.slideCourse()
		local sl = mv.slide
		if sl.course == nil then
			sl.course = false
			local scripts = LocalPlayer:FindFirstChild("PlayerScripts")
			local client = scripts and scripts:FindFirstChild("Client")
			local folder = client and client:FindFirstChild("GoldMine")
			local module = folder and folder:FindFirstChild("Course")
			if module and module:IsA("ModuleScript") then
				local ok, course = pcall(require, module)
				if ok and type(course) == "table" and type(course.path) == "function" then
					sl.course = course
				end
			end
		end
		return sl.course or nil
	end
	-- Where something is along the slide (d) and how far right of the middle (x).
	function mv.slideSpot(pos, guess, window)
		local sl = mv.slide
		local frames = sl.frames
		local from, to = 1, #frames
		if guess then
			from = math.max(1, guess - window)
			to = math.min(#frames, guess + window)
		end
		local best, bestDist = from, math.huge
		for i = from, to do
			local dist = (frames[i].Position - pos).Magnitude
			if dist < bestDist then
				best, bestDist = i, dist
			end
		end
		local frame = frames[best]
		return best, (pos - frame.Position):Dot(frame.RightVector)
	end
	function mv.slideStep()
		local sl = mv.slide
		if STATE.goldMine ~= true or attr("GMStep") ~= "Slide" then
			sl.frames, sl.crates, sl.at = nil, nil, nil
			mv.press(Enum.KeyCode.A, false)
			mv.press(Enum.KeyCode.D, false)
			return
		end
		local course = mv.slideCourse()
		local folder = Workspace:FindFirstChild("GoldMineSlide")
		local _, root = character()
		if not course or not folder or not root then
			return
		end
		if not sl.frames then
			local ok, path = pcall(course.path, 10)
			if not ok or type(path) ~= "table" or type(path.length) ~= "number" then
				return
			end
			sl.frames = {}
			for d = 0, path.length do
				local okFrame, frame = pcall(path.frame, path, d)
				if not okFrame or typeof(frame) ~= "CFrame" then
					sl.frames = nil
					return
				end
				sl.frames[#sl.frames + 1] = frame
			end
			sl.crates = {}
		end
		for _, piece in ipairs(folder:GetChildren()) do
			if piece:IsA("Model") and not sl.crates[piece] and type(course.Kinds) == "table" and course.Kinds[piece.Name] then
				local d, x = mv.slideSpot(piece:GetPivot().Position)
				sl.crates[piece] = { d = d, side = x >= 0 and 1 or -1 }
			end
		end
		local at, x = mv.slideSpot(root.Position, sl.at, 40)
		sl.at = at
		local next
		for _, crate in pairs(sl.crates) do
			if crate.d + 4 > at and (not next or crate.d < next.d) then
				next = crate
			end
		end
		local want = next and -next.side * 3.5 or x
		local left = want - x < -0.6
		local right = want - x > 0.6
		mv.press(Enum.KeyCode.A, left)
		mv.press(Enum.KeyCode.D, right)
	end
	trackConnection(RunService.Heartbeat:Connect(function()
		pcall(mv.slideStep)
	end))
	hubCleanup(function()
		mv.press(Enum.KeyCode.A, false)
		mv.press(Enum.KeyCode.D, false)
	end)
	function mv.place(pos, look)
		local _, root = character()
		if not root or not pos then
			return false
		end
		local start = root.Position
		local dist = (pos - start).Magnitude
		local travel = Vector3.new(pos.X - start.X, 0, pos.Z - start.Z)
		if dist > 700 or dist < 0.5 then
			mv.still(root, mv.upright(pos, look))
			return true
		end
		local seconds = math.max(dist / 150, 0.15)
		local began = os.clock()
		while running() do
			local _, r = character()
			if not r then
				return false
			end
			local t = math.clamp((os.clock() - began) / seconds, 0, 1)
			local eased = t * t * (3 - 2 * t)
			local at = start:Lerp(pos, eased)
			-- Faces the way it's going, then turns to the target on arrival.
			local face = (t < 0.85 and travel.Magnitude > 2) and (at + travel) or look
			mv.still(r, mv.upright(at, face))
			if t >= 1 then
				break
			end
			RunService.Heartbeat:Wait()
		end
		return true
	end
	-- Keeps you still on one spot while the flame works (some shards sit on
	-- rocks and roofs with nothing to stand on, so you hover there upright).
	function mv.hold(cf, seconds, every)
		local stop = os.clock() + seconds
		local nextBeat = 0
		while os.clock() < stop and running() and STATE.goldMine == true do
			local _, root = character()
			if root then
				mv.still(root, cf)
			end
			if every and os.clock() >= nextBeat then
				nextBeat = os.clock() + 0.4
				every()
			end
			RunService.Heartbeat:Wait()
		end
	end
	-- Where to stand for a shard: on the floor when the shard is at floor
	-- height, else hovering level with it.
	mv.ground = RaycastParams.new()
	mv.ground.FilterType = Enum.RaycastFilterType.Exclude
	function mv.standSpot(from, target, skip)
		local char, root, hum = character()
		if not root then
			return from
		end
		mv.ground.FilterDescendantsInstances = { char, skip, Workspace:FindFirstChild("GoldMineMineFx") }
		local hit = Workspace:Raycast(from + Vector3.new(0, 4, 0), Vector3.new(0, -30, 0), mv.ground)
		if hit then
			local stand = hit.Position + Vector3.new(0, (hum and hum.HipHeight or 2) + root.Size.Y / 2, 0)
			if math.abs(stand.Y - target.Y) <= 5 then
				return stand
			end
		end
		return from
	end
	local function flamer()
		local char = LocalPlayer.Character
		local tool = char and char:FindFirstChild("Flamethrower")
		if tool and tool:IsA("Tool") then
			return tool, true
		end
		local pack = LocalPlayer:FindFirstChildOfClass("Backpack")
		tool = pack and pack:FindFirstChild("Flamethrower")
		return tool and tool:IsA("Tool") and tool or nil, false
	end
	local function holdFlamer()
		local tool, held = flamer()
		local _, _, hum = character()
		if tool and not held and hum then
			pcall(hum.EquipTool, hum, tool)
		end
		return tool ~= nil
	end
	local function flame(on, dir)
		local torch = remote("GoldMineTorch")
		if not torch then
			return
		end
		if dir then
			pcall(torch.FireServer, torch, "aim", dir)
		end
		if on ~= nil then
			pcall(torch.FireServer, torch, "fire", on)
		end
	end
	-- Melts one thing (the gate or a shard): stand next to it, flame on, hold
	-- the flame on it a little past the game's melt time, then tell it done.
	local melted = {}
	local function melt(name, target, seconds, standOff)
		local heat = remote("GoldMineMelt")
		local _, root = character()
		if not heat or not root or not target then
			return false
		end
		local centre = where(marker("MineZone")) or target
		local away = Vector3.new(centre.X - target.X, 0, centre.Z - target.Z)
		away = away.Magnitude > 0.1 and away.Unit or Vector3.new(0, 0, -1)
		local from = mv.standSpot(target + away * standOff, target, name ~= "Gate" and marker(name) or marker("IceGate"))
		local cf = mv.upright(from, target)
		local dir = (target - from).Unit
		melted[name] = nil
		local _, here = character()
		local far = here and (here.Position - from).Magnitude or 0
		mv.place(from, target)
		-- The server sees you arrive a moment later: after a long glide, wait
		-- for it before starting the flame or it says no.
		mv.hold(cf, far > 15 and 0.45 or 0.15)
		flame(true, dir)
		pcall(heat.FireServer, heat, "heat", name, true)
		mv.hold(cf, seconds, function()
			flame(nil, dir)
		end)
		pcall(heat.FireServer, heat, "done", name)
		local waited = os.clock()
		while melted[name] == nil and os.clock() - waited < 0.6 do
			mv.hold(cf, 0.05)
		end
		return melted[name] == true
	end
	local listening = false
	local function listen()
		if listening then
			return
		end
		local heat = remote("GoldMineMelt")
		local sell = remote("GoldMineSell")
		if not heat then
			return
		end
		listening = true
		trackConnection(heat.OnClientEvent:Connect(function(kind, name, ok)
			if kind == "spike" and type(name) == "string" then
				melted[name] = ok == true
			elseif kind == "gate" then
				melted.Gate = name == true
			end
		end))
		if sell then
			trackConnection(sell.OnClientEvent:Connect(function(kind, amount)
				if kind == "Sold" and tonumber(amount) then
					gm.paid += tonumber(amount)
				end
			end))
		end
	end
	-- The slide home takes 5% of the sack for every block you hit (up to 40%).
	-- The game's own slide runs the ride; this keeps its hits from counting.
	local guard = genv.ZinoosGoldMineGuard
	if type(guard) ~= "table" then
		guard = { on = false }
		genv.ZinoosGoldMineGuard = guard
	end
	guard.on = false
	local function guardSlide(on)
		guard.on = on
		if not on or guard.hooked then
			return
		end
		if typeof(hookmetamethod) ~= "function" or typeof(getnamecallmethod) ~= "function" then
			return
		end
		local slide = remote("GoldMineSlide")
		if not slide then
			return
		end
		guard.remote = slide
		local wrap = typeof(newcclosure) == "function" and newcclosure or function(f)
			return f
		end
		local ok = pcall(function()
			local old
			old = hookmetamethod(game, "__namecall", wrap(function(self, ...)
				if guard.on and self == guard.remote and getnamecallmethod() == "FireServer" then
					local what = ...
					if what == "Hit" then
						return nil
					elseif what == "Finish" then
						return old(self, "Finish", 0)
					end
				end
				return old(self, ...)
			end))
		end)
		guard.hooked = ok
	end
	hubCleanup(function()
		guard.on = false
		pcall(flame, false)
	end)

	-- When to slide out: in time to catch the next rift (or the Christmas
	-- Portal when the Gun Game is going for the best wave), and always before
	-- the game's own time limit on a visit.
	local function leaveAt()
		local limit = (gm.enteredAt or gmNow()) + (tonumber(cfg("Run", "MaxSeconds", 2700)) or 2700) - 100
		local open, at = riftOpen()
		local nextOpen = at
		if open and at then
			local _, after = riftOpen(at + 1)
			nextOpen = after
		end
		local by = limit
		if nextOpen then
			by = math.min(by, nextOpen - 25)
		end
		if STATE.gunGame == true and type(STATE.gunGamePortal) == "function" and type(STATE.gunGamePushing) == "function" and STATE.gunGamePushing() then
			local portalOpen, portalAt = STATE.gunGamePortal()
			if not portalOpen and portalAt and portalAt > gmNow() then
				by = math.min(by, portalAt - 25)
			end
		end
		return by
	end
	STATE.goldMineLeaveAt = leaveAt

	local function enter()
		local rift = Workspace:FindFirstChild("GoldMineRift")
		if not rift or not rift:IsA("BasePart") or rift:GetAttribute("Open") ~= true then
			return false
		end
		STATE.status = "Gold Mine  ·  shooting the rift"
		leaveScope()
		leaveTraining()
		gm.canesBefore = tonumber(attr("CandyCanes")) or 0
		local hits = tonumber(GMConfig and GMConfig.RiftHits) or 1
		for _ = 1, math.max(hits, 1) + 1 do
			fire("ShotTarget", rift, rift.Position)
			local asked = os.clock()
			while running() and not inside() and os.clock() - asked < 0.5 do
				task.wait(0.1)
			end
			if inside() then
				break
			end
		end
		local asked = os.clock()
		while running() and not inside() and os.clock() - asked < 6 do
			task.wait(0.2)
		end
		if not inside() then
			gm.joinAt = os.clock() + 15
			return false
		end
		gm.enteredAt = gmNow()
		gm.leaving = false
		gm.presses, gm.made, gm.paid = 0, 0, 0
		notify("Gold Mine", "In the rift. Making Candy Canes")
		-- The game plays its tunnel and drops you at the hub.
		local arrived = os.clock()
		while running() and os.clock() - arrived < 6 do
			local _, root = character()
			local hub = where(marker("HubArrive"))
			if root and hub and (root.Position - hub).Magnitude < 80 then
				break
			end
			task.wait(0.2)
		end
		task.wait(0.5)
		return true
	end

	local function shootGoblins()
		local coal = remote("GoldMineCoal")
		local camp = Workspace:FindFirstChild("GoldMineCamp")
		if not coal then
			return
		end
		local shot = false
		if camp then
			for _, part in ipairs(camp:GetChildren()) do
				if step() ~= "Camp" or (tonumber(attr("GMFire")) or 0) >= (tonumber(cfg("Fire", "Sizes", 5)) or 5) or STATE.goldMine ~= true then
					break
				end
				local id = part.Name == "Hit" and part:IsA("BasePart") and part:GetAttribute("Target")
				if id then
					shot = true
					local stamp = Clock and type(Clock.now) == "function" and Clock.now() or gmNow()
					pcall(coal.FireServer, coal, "hit", id, stamp, part.Position)
					task.wait(math.max(tonumber(cfg("Coal", "ShotGap", 0.35)) or 0.35, 0.35) + 0.02)
				end
			end
		end
		if not shot and os.clock() - gm.lastSync > 3 then
			gm.lastSync = os.clock()
			pcall(coal.FireServer, coal, "sync")
			task.wait(0.5)
		end
	end

	local function pad()
		for _, part in ipairs(game:GetService("CollectionService"):GetTagged("GoldMineLightPad")) do
			if part:IsA("BasePart") then
				return part
			end
		end
		return nil
	end

	local function spikeCount()
		local s = tostring(attr("GMSpikes") or "")
		local n = 0
		for i = 1, #s do
			if s:sub(i, i) == "1" then
				n += 1
			end
		end
		return n, s
	end

	local function pull()
		local cart = remote("GoldMineCart")
		local press = marker("Press")
		local at = where(press)
		if not cart or not at then
			return false
		end
		local before = tonumber(attr("GMCoins")) or 0
		mv.place(at + Vector3.new(0, 0, -6), at)
		task.wait(0.4)
		pcall(cart.FireServer, cart, "press")
		local asked = os.clock()
		while running() and os.clock() - asked < 6 do
			task.wait(0.25)
			if (tonumber(attr("GMReady")) or 0) <= 0 and (tonumber(attr("GMCoins")) or 0) > before then
				break
			end
		end
		local got = (tonumber(attr("GMCoins")) or 0) - before
		if got > 0 then
			gm.presses += 1
			gm.made += got
			return true
		end
		return false
	end

	local function mine()
		local pressFull = (tonumber(attr("GMPress")) or 0) >= 0.999
		if gmNow() >= leaveAt() then
			-- Press what's in it, then slide out.
			if (tonumber(attr("GMPress")) or 0) > 0 and not gm.leaving then
				gm.leaving = true
				STATE.status = "Gold Mine  ·  last pull of the press"
				pull()
			end
			gm.leaving = true
			local start = marker("SlideStart")
			local pos = where(start)
			if pos then
				STATE.status = "Gold Mine  ·  sliding home with the sack"
				flame(false)
				guardSlide(true)
				gm.slideFrom = tonumber(attr("GMCoins")) or 0
				mv.place(pos + Vector3.new(0, 2, 0))
				local asked = os.clock()
				while running() and step() == "Mine" and os.clock() - asked < 4 do
					task.wait(0.2)
				end
			end
			return
		end
		if pressFull then
			STATE.status = "Gold Mine  ·  pulling the press lever"
			flame(false)
			pull()
			return
		end
		local count, spikes = spikeCount()
		if count == 0 then
			STATE.status = string.format("Gold Mine  ·  waiting for the shards to grow back  ·  press %d%%", math.floor((tonumber(attr("GMPress")) or 0) * 100))
			flame(false)
			task.wait(1)
			return
		end
		holdFlamer()
		local seconds = (tonumber(cfg("Mine", "MeltSeconds", 1.5)) or 1.5) + 0.15
		for i = 1, #spikes do
			if not running() or STATE.goldMine ~= true or step() ~= "Mine" then
				break
			end
			if (tonumber(attr("GMPress")) or 0) >= 0.999 or gmNow() >= leaveAt() then
				break
			end
			if tostring(attr("GMSpikes") or ""):sub(i, i) == "1" then
				local name = string.format("Spike_%02d", i)
				local shard = marker(name)
				local target = where(shard)
				-- Roof shards hang under a rock: aim at the ice itself, not the rock.
				if shard and shard:IsA("Model") and shard:GetAttribute("Piece") ~= nil then
					local ok, box = pcall(shard.GetBoundingBox, shard)
					if ok and box then
						target = box.Position
					end
				end
				if target then
					STATE.status = string.format("Gold Mine  ·  melting shards  ·  press %d%%  ·  %s canes in the sack", math.floor((tonumber(attr("GMPress")) or 0) * 100), shortNumber(attr("GMCoins") or 0))
					melt(name, target, seconds, 7)
				end
			end
		end
	end

	function stepGoldMine()
		local now = step()
		mv.setKeep(STATE.goldMine == true and (now == "Camp" or now == "Torch" or now == "Caves" or now == "Mine"))
		if now ~= gm.stepName then
			gm.stepName = now
			gm.stepSince = os.clock()
		end
		if now == "None" then
			guardSlide(false)
			if STATE.goldMine ~= true or STATE.buying == true or os.clock() < gm.joinAt or inSnowGlobe() then
				return false
			end
			if type(STATE.inGunGame) == "function" and STATE.inGunGame() then
				return false
			end
			local open, closesAt = riftOpen()
			if not open or not closesAt or closesAt - gmNow() < 15 then
				return false
			end
			if not character() then
				return false
			end
			listen()
			enter()
			return true
		end
		if STATE.goldMine ~= true then
			STATE.status = "In the Gold Mine (Auto Gold Mine is off)"
			return true
		end
		listen()
		gm.enteredAt = gm.enteredAt or gmNow()
		if not character() then
			task.wait(0.5)
			return true
		end
		local since = os.clock() - gm.stepSince
		if now == "Hub" then
			flame(false)
			guardSlide(false)
			if gm.leaving or gmNow() >= leaveAt() then
				-- Sold: back through the rift to the shooting line.
				STATE.status = "Gold Mine  ·  going home"
				local warp = remote("GoldMineWarp")
				local prompt = Workspace:FindFirstChild("GoldMineHomeRiftPrompt")
				local at = where(prompt) or where(marker("HubRiftHome"))
				if warp and at and os.clock() >= gm.homeAt then
					gm.homeAt = os.clock() + 8
					mv.place(at + Vector3.new(0, -1, 4), at)
					task.wait(0.4)
					pcall(warp.FireServer, warp, "Home")
					local asked = os.clock()
					while running() and inside() and os.clock() - asked < 8 do
						task.wait(0.25)
					end
					if not inside() then
						local won = (tonumber(attr("CandyCanes")) or 0) - (gm.canesBefore or 0)
						notify("Gold Mine", string.format("Back home  ·  +%s Candy Canes", shortNumber(math.max(won, gm.paid))))
						gm.enteredAt, gm.leaving = nil, false
						gm.joinAt = os.clock() + 20
					end
				end
				task.wait(0.5)
				return true
			end
			STATE.status = "Gold Mine  ·  going to the campfire"
			local fireAt = where(pad()) or where(marker("CampFire"))
			if fireAt then
				mv.place(fireAt + Vector3.new(0, 4, 0))
			end
			task.wait(0.6)
			return true
		elseif now == "Camp" then
			local fireAt = where(pad()) or where(marker("CampFire"))
			local _, root = character()
			if fireAt and root and (root.Position - fireAt).Magnitude > 9 then
				mv.place(fireAt + Vector3.new(0, 4, 0))
			end
			local sizes = tonumber(cfg("Fire", "Sizes", 5)) or 5
			if (tonumber(attr("GMFire")) or 0) < sizes then
				STATE.status = string.format("Gold Mine  ·  shooting goblins for coal  ·  fire %d/%d", tonumber(attr("GMFire")) or 0, sizes)
				shootGoblins()
				return true
			end
			STATE.status = "Gold Mine  ·  lighting the flamethrower"
			local torch = remote("GoldMineTorch")
			if not flamer() and torch then
				pcall(torch.FireServer, torch, "take")
				task.wait(0.8)
			end
			holdFlamer()
			if torch and attr("GMTorch") ~= true then
				pcall(torch.FireServer, torch, "fuel")
				task.wait(1.2)
			end
			return true
		elseif now == "Torch" then
			STATE.status = "Gold Mine  ·  melting the ice gate"
			holdFlamer()
			local gate = where(marker("IceGate"))
			if since < 4 then
				task.wait(math.max(0, 4 - since))
			end
			if gate then
				melt("Gate", gate, (tonumber(cfg("Gate", "Seconds", 3)) or 3) + 0.4, 12)
				flame(false)
			end
			task.wait(0.5)
			return true
		elseif now == "Caves" then
			local need = tonumber(GMConfig and GMConfig.MinTime and GMConfig.MinTime.Caves) or 15
			STATE.status = string.format("Gold Mine  ·  through the caves  ·  %ds", math.max(0, math.ceil(need + 0.5 - since)))
			if since >= need + 0.5 then
				local spawn = where(marker("MineRespawn"))
				if spawn then
					mv.place(spawn + Vector3.new(0, 3, 0))
				end
				task.wait(1)
			else
				task.wait(0.5)
			end
			return true
		elseif now == "Mine" then
			mine()
			return true
		elseif now == "Slide" then
			STATE.status = "Gold Mine  ·  sliding home with the sack"
			guardSlide(true)
			task.wait(0.5)
			return true
		elseif now == "Sell" then
			STATE.status = "Gold Mine  ·  selling the sack"
			if since > 3 then
				for _, part in ipairs(game:GetService("CollectionService"):GetTagged("SellPad")) do
					if part:IsA("BasePart") and part:IsDescendantOf(Workspace) then
						mv.place(part.Position + Vector3.new(0, 3, 0))
						break
					end
				end
			end
			task.wait(0.5)
			return true
		end
		task.wait(0.5)
		return true
	end

	STATE.goldMineText = function()
		local open, at = riftOpen()
		if inside() then
			local leave = math.max(0, math.floor(leaveAt() - gmNow()))
			return string.format("In the mine  ·  %s\n%s canes in the sack  ·  %d presses\nSlides home in %d:%02d", step(), shortNumber(attr("GMCoins") or 0), gm.presses, leave // 60, leave % 60)
		end
		if not at then
			return "The rift isn't running right now"
		end
		local left = math.max(0, math.floor(at - gmNow()))
		return string.format(open and "The rift is open  ·  closes in %d:%02d" or "The rift opens in %d:%02d", left // 60, left % 60)
	end
end

local function stepMain()
	if stepGoldMine() then
		return
	end
	if stepGunGame() then
		return
	end
	if stepSnowGlobe() then
		return
	end
	if stepFrost() then
		return
	end
	if stepCutscene() then
		return
	end
	if stepEggs() then
		return
	end
	if stepTutorial() then
		return
	end
	STATE.detail = ""
	local huntMinutes = tonumber(STATE.huntMinutes) or 4
	local trainMinutes = tonumber(STATE.trainMinutes) or 4
	local wantHunt = STATE.autoHunt == true
	local wantTrain = STATE.autoTrain == true
	local current = weatherNow()
	local name = current and tostring(current.Name) or nil
	if name ~= weather.last then
		weather.last = name
		if name then
			notify("Weather: " .. name, tostring(current.Says or current.Tip or ""))
		end
	end
	local board = STATE.boardMode
	local abuse = adminSummary()
	local forPass = STATE.passTrainLeft() ~= nil
	if cycle.forPass and not forPass then
		-- The quest is done: back to hunting, or off the dummy if nothing else is on.
		cycle.mode = "hunt"
		cycle.since = os.clock()
		if not wantHunt and not wantTrain then
			leaveTraining()
		end
	end
	cycle.forPass = forPass
	if STATE.adminAbuse == true and abuse == "hunt" and wantHunt then
		-- Luck, money, size and the other catch boosts: stay on the line.
		cycle.mode = "hunt"
		cycle.since = os.clock()
	elseif STATE.adminAbuse == true and abuse == "train" and wantTrain then
		cycle.mode = "train"
		cycle.since = os.clock()
	elseif current and wantHunt and STATE.huntWeather == true then
		cycle.mode = "hunt"
		cycle.since = os.clock()
	elseif forPass then
		-- A Christmas Pass "train for X minutes" quest: do it, then go back.
		cycle.mode = "train"
		cycle.since = os.clock()
	elseif (board == "Animals Caught" or board == "Luck") and wantHunt then
		-- Leaderboard mode: hunt nonstop.
		cycle.mode = "hunt"
		cycle.since = os.clock()
	elseif board == "Range" and wantTrain then
		-- Leaderboard mode: train nonstop.
		cycle.mode = "train"
		cycle.since = os.clock()
	elseif wantHunt and STATE.atMaxStage() then
		-- You're on the last stage: more range unlocks nothing, so hunt nonstop.
		cycle.mode = "hunt"
		cycle.since = os.clock()
	elseif wantHunt and wantTrain then
		local limit = (cycle.mode == "hunt" and huntMinutes or trainMinutes) * 60
		if os.clock() - cycle.since > limit then
			cycle.mode = cycle.mode == "hunt" and "train" or "hunt"
			cycle.since = os.clock()
		end
	elseif wantHunt then
		cycle.mode = "hunt"
	elseif wantTrain then
		cycle.mode = "train"
	else
		cycle.mode = "idle"
	end
	if STATE.buying == true then
		-- Gun purchase owns the walk until it is standing on the pad.
	elseif cycle.mode == "hunt" then
		stepHunt()
	elseif cycle.mode == "train" then
		stepTrain()
	else
		STATE.status = "Idle"
		if scoped() and os.clock() - (hunt.leftScope or 0) > 2 then
			hunt.leftScope = os.clock()
			leaveScope()
			local _, _, hum = character()
			if hum and hum.WalkSpeed < 1 then
				hum.WalkSpeed = 16
			end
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
	if hum and STATE.walkSpeed == true and hum.WalkSpeed > 0 then
		if walkSpeedsBefore[hum] == nil then
			walkSpeedsBefore[hum] = hum.WalkSpeed
		end
		hum.WalkSpeed = STATE.speed
	end
end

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
		-- Some games run their own AFK timer that only counts real input. F15 is
		-- on no normal keyboard, so nothing in a game reacts to it.
		local keys = game:GetService("VirtualInputManager") :: any
		keys:SendKeyEvent(true, Enum.KeyCode.F15, false, game)
		keys:SendKeyEvent(false, Enum.KeyCode.F15, false, game)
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

-- This session's cash and catches. Snapshot only after the save is in, then
-- add money when the wallet goes up (a purchase does not wipe it) and add
-- catches when the Caught attribute goes up. Runs while the menu is closed,
-- so opening it shows the real totals instead of the first empty paint.
local function trackSession()
	if attr("DataLoaded") ~= true then
		return
	end
	local wallet = money()
	local caught = tonumber(attr("Caught")) or 0
	local session = STATE.session
	if type(session) ~= "table" or session.ready ~= true then
		STATE.session = {
			ready = true,
			at = os.clock(),
			wallet = wallet,
			caughtAt = caught,
			earned = 0,
			caught = 0,
		}
		return
	end
	local gain = wallet - (tonumber(session.wallet) or wallet)
	if gain > 0.5 then
		session.earned += gain
	end
	session.wallet = wallet
	local more = caught - (tonumber(session.caughtAt) or caught)
	if more > 0 then
		session.caught += more
	end
	session.caughtAt = caught
end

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
		Author = "Snipe For Animals",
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

	-- Recording mode (shared by every Zinoos game hub): one key hides the whole
	-- hub (menu, Zinoos button, notifications, dropdowns) and brings it back.
	-- Phones: tap the top-right corner 3 times fast. The setting is shared by
	-- every game (ZinoosHub/recording.json).
	if not STATE.recording then
		local recording = { hidden = false, taps = {}, file = "ZinoosHub/recording.json", key = "End", startHidden = false }
		STATE.recording = recording
		do
			local okRead, raw = pcall(function()
				return isfile(recording.file) and readfile(recording.file) or nil
			end)
			local okJson, saved = pcall(function()
				return raw and HttpService:JSONDecode(raw) or nil
			end)
			if okRead and okJson and type(saved) == "table" then
				if type(saved.key) == "string" and pcall(function()
					return Enum.KeyCode[saved.key]
				end) then
					recording.key = saved.key
				end
				recording.startHidden = saved.startHidden == true
			end
		end
		function recording.save()
			pcall(function()
				if not isfolder("ZinoosHub") then
					makefolder("ZinoosHub")
				end
				writefile(recording.file, HttpService:JSONEncode({ key = recording.key, startHidden = recording.startHidden }))
			end)
		end
		function recording.apply()
			elevate()
			for _, name in ipairs({ "ScreenGui", "NotificationGui", "DropdownGui", "TooltipGui" }) do
				local layer = WindUI[name]
				if typeof(layer) == "Instance" and layer:IsA("ScreenGui") and layer.Enabled == recording.hidden then
					pcall(function()
						layer.Enabled = not recording.hidden
					end)
				end
			end
		end
		function recording.set(hidden)
			recording.hidden = hidden == true
			recording.apply()
		end
		trackConnection(UserInputService.InputBegan:Connect(function(input, processed)
			if processed or not running() then
				return
			end
			local okKey, keyCode = pcall(function()
				return Enum.KeyCode[recording.key]
			end)
			if okKey and input.KeyCode == keyCode then
				recording.set(not recording.hidden)
			end
		end))
		if UserInputService.TouchEnabled then
			local okTap, tapGui = pcall(function()
				local gui = Instance.new("ScreenGui")
				gui.Name = "ZinoosHideTap"
				gui.ResetOnSpawn = false
				gui.DisplayOrder = 2147483000
				local zone = Instance.new("TextButton")
				zone.Name = "Zone"
				zone.BackgroundTransparency = 1
				zone.Text = ""
				zone.AutoButtonColor = false
				zone.AnchorPoint = Vector2.new(1, 0)
				zone.Position = UDim2.new(1, 0, 0, 0)
				zone.Size = UDim2.fromOffset(56, 56)
				zone.Parent = gui
				zone.Activated:Connect(function()
					local now = os.clock()
					table.insert(recording.taps, now)
					while #recording.taps > 0 and now - recording.taps[1] > 1.2 do
						table.remove(recording.taps, 1)
					end
					if #recording.taps >= 3 then
						table.clear(recording.taps)
						recording.set(not recording.hidden)
					end
				end)
				gui.Parent = typeof(WindUI.ScreenGui) == "Instance" and WindUI.ScreenGui.Parent or game:GetService("CoreGui")
				return gui
			end)
			if okTap and tapGui then
				hubCleanup(function()
					pcall(tapGui.Destroy, tapGui)
				end)
			end
		end
		-- Layers made later (the first notification) are caught here too.
		task.spawn(function()
			while running() do
				task.wait(0.5)
				if recording.hidden then
					pcall(recording.apply)
				end
			end
		end)
		if recording.startHidden then
			recording.set(true)
		end
	else
		pcall(STATE.recording.apply)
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
		elseif key == "autoClaim" and on then
			task.spawn(STATE.claimNow)
		elseif key == "autoHunt" and not on then
			-- The switch stops the shots, but the game keeps you inside the
			-- scope with no walk speed until something exits it.
			task.spawn(function()
				leaveScope()
				local _, _, hum = character()
				if hum and hum.WalkSpeed < 1 then
					hum.WalkSpeed = 16
				end
			end)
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
	local huntTab = Window:Tab({ Title = "Hunting", Icon = "crosshair" })
	local eventTab = Window:Tab({ Title = "Events", Icon = "party-popper" })
	local passTab = Window:Tab({ Title = "Christmas Pass", Icon = "gift" })
	local petTab = Window:Tab({ Title = "Pets", Icon = "paw-print" })
	local shopTab = Window:Tab({ Title = "Shop", Icon = "store" })
	local playerTab = Window:Tab({ Title = "Player", Icon = "user" })
	local settingsTab = Window:Tab({ Title = "Settings", Icon = "settings" })
	elevate()

	-- Home dashboard: a status card with the main buttons, then live stat cards.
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

	-- One click to the fastest setup (your sell settings are left as they are).
	local BEST = {
		autoHunt = true, autoTrain = true, trainBoost = true, huntWeather = true, snowGlobe = true, gunGame = true, frostEvent = true, adminAbuse = true,
		autoQuests = true, passTrain = true, passShop = true, completeIndex = true, autoTrails = true, bestTrail = true,
		autoHatch = true, skipPopups = true, autoTutorial = true, autoEquip = true,
		autoDummy = true, autoFarm = true, autoGuns = true, autoClaim = true,
		antiAfk = true, autoReconnect = true, noPausePopup = true,
		shotAnimation = false,
	}
	local function applyBest()
		for key, value in pairs(BEST) do
			STATE[key] = value
		end
		STATE.boardMode = "Balanced (Money)"
		STATE.cycle.since = os.clock()
		saveConfig()
		notify("Best settings on", "Everything set for the fastest progress. Your sell settings were left alone")
		rebuildMenu()
	end

	local statusCard = card(homeTab, "Starting", "Loading your stats...", "activity", Color3.fromHex("#8268FF"), {
		{
			Title = "Start / Stop",
			Icon = "power",
			Callback = function()
				elevate()
				local on = STATE.autoHunt ~= true
				onToggle("autoHunt", on)
				syncToggle("autoHunt")
				notify(on and "Hunting started" or "Hunting stopped", "")
			end,
		},
		{
			Title = "Best Settings",
			Icon = "sparkles",
			Callback = function()
				elevate()
				confirm("Use the best settings?", "Turns on everything for the fastest progress (hunting, training, Christmas Pass, Index, eggs, upgrades, anti AFK) and turns the shot animation off. Your sell settings stay as they are.", applyBest)
			end,
		},
		{
			Title = "Claim",
			Icon = "gift",
			Callback = function()
				task.spawn(function()
					elevate()
					local count = STATE.claimNow()
					notify(count > 0 and ("Claimed " .. count) or "Nothing ready", "")
				end)
			end,
		},
	})
	local moneyCard = card(homeTab, "Money", "Loading...", "wallet", Color3.fromHex("#3BCB6B"))
	local catchCard = card(homeTab, "Catches", "Loading...", "crosshair", Color3.fromHex("#F2994A"))
	local rangeCard = card(homeTab, "Range", "Loading...", "target", Color3.fromHex("#4AA8F2"))
	local boardCard = card(homeTab, "Leaderboards", "Loading...", "trophy", Color3.fromHex("#F6BE3A"))
	local sessionCard = card(homeTab, "This Session", "Loading...", "clock", Color3.fromHex("#6B7280"))
	local activityInfo = card(homeTab, "Activity", "Waiting for the next thing the hub does.", "list")

	local goldMineInfo
	local huntInfo, questInfo, gunGameInfo, indexInfo, boardInfo, adminInfo
	do
		local huntBox = section(huntTab, "Hunting", "crosshair")
		toggle(huntBox, "Auto Hunt", "autoHunt", "Walks onto the shooting line and shoots the most valuable animal in your range, using all the zoom you've got")
		toggle(huntBox, "Auto Lucky Snipe", "luckySnipe", "Uses your Lucky Snipes for you, but only on the most valuable animal it has seen in your last 10 minutes of hunting (a Lucky Snipe = guaranteed Rainbow, Ruby or Gold and a big size). Keeps the switch off for everything else so none get wasted. Never buys any")
		toggle(huntBox, "Show Shot Animation", "shotAnimation", "Plays the game's kill animation on every catch, like shooting by hand. Off = no animation and quicker catches")
		toggle(huntBox, "Hunt During Weather", "huntWeather", "Hunts nonstop while a weather is on (Golden Sun = half of all catches at least Gold) instead of training")
		toggle(huntBox, "Skip Continue Screens", "skipPopups", "Presses on for you on \"CLICK TO CONTINUE\" after a hatch and the \"AWESOME!\" reward card (you still get a second to see them)")
		toggle(huntBox, "Auto Tutorial", "autoTutorial", "New account? Does the game's tutorial for you (hunt, place, dummy, train, gun)")
		huntInfo = info(huntBox, "Status", "Starting")

		local indexBox = section(huntTab, "Index & Trails", "book-open")
		toggle(indexBox, "Complete Index", "completeIndex", "Catches each animal your Index is missing once when it's in range. A full stage gives a permanent trail boost")
		toggle(indexBox, "Auto Claim Trails", "autoTrails", "Claims the trail of every Index stage you complete (+2% to +22% cash or scope each, they all stack)")
		toggle(indexBox, "Auto Equip Best Trail", "bestTrail", "Always wears your best trail from the Index (biggest boost, cash first on a tie)")
		indexInfo = info(indexBox, "Index", "Loading")

		local boardBox = section(huntTab, "Leaderboard Mode", "trophy")
		choice(boardBox, "Leaderboard Mode", "Balanced: hunt and train in turns (best for the Money board). Range: train nonstop, dummies first. Animals Caught: hunt nonstop. Luck: hunt nonstop, shoot the rarest animal, guns first", BOARD_OPTIONS, function()
			return STATE.boardMode
		end, function(option)
			STATE.boardMode = option
			STATE.cycle.since = os.clock()
		end)
		boardInfo = info(boardBox, "Your Leaderboards", "Loading")

		local trainBox = section(huntTab, "Training", "target")
		toggle(trainBox, "Auto Train", "autoTrain", "Stands on your training dummy's circle so it shoots for you. Every shot is scope points = more range = way more money an animal")
		toggle(trainBox, "Boost Training", "trainBoost", "Presses the boost button for you so training goes faster")
		choice(trainBox, "Hunt For (minutes)", "With both on, the hub hunts this long, then trains", MINUTE_OPTIONS, function()
			return tostring(STATE.huntMinutes)
		end, function(option)
			STATE.huntMinutes = tonumber(option) or 4
		end)
		choice(trainBox, "Train For (minutes)", "Then trains this long, then goes back to hunting", MINUTE_OPTIONS, function()
			return tostring(STATE.trainMinutes)
		end, function(option)
			STATE.trainMinutes = tonumber(option) or 4
		end)
	end

	do
		-- Events: every timed or special mode in one place.
		local mineBox = section(eventTab, "Gold Mine", "pickaxe")
		toggle(mineBox, "Auto Gold Mine", "goldMine", "Every half hour (:00 and :30) a rift opens on the shooting line. Shoots it, feeds the campfire with goblin coal, lights the flamethrower, melts the gate, then melts ice shards and pulls the candy press for Candy Canes (600 a pull) the whole visit. Slides home without losing any of the sack and goes back in at the next rift. With the Gun Game on Highest Wave it comes out in time for the portal")
		goldMineInfo = info(mineBox, "Goblin Mine", "Loading")

		local gunBox = section(eventTab, "Gun Game", "swords")
		toggle(gunBox, "Auto Gun Game", "gunGame", "Every half hour the Christmas Portal opens. Goes in, shoots the waves, dodges and unlocks the next guns, for Candy Canes. Goes back to hunting after. Never buys the Robux respawn")
		choice(gunBox, "Gun Game Goal", "Highest Wave: plays it safe to last as long as it can, for the daily best-wave board. Shoots whatever is rushing you first, keeps its distance, runs from crowds early and always uses your best gun. Candy Canes: goes for kills and holds your newest gun until every gun is unlocked", GUN_GOAL_OPTIONS, function()
			return STATE.gunGameGoal
		end, function(option)
			STATE.gunGameGoal = option
		end)
		gunGameInfo = info(gunBox, "Christmas Portal", "Loading")

		local globeBox = section(eventTab, "Snow Globe", "snowflake")
		toggle(globeBox, "Auto Snow Globe", "snowGlobe", "Plays the Snow Globe for you: shoots the yetis, steps off the red charge path, and shoots the boss. Hunting waits until you're back")

		local frostBox = section(eventTab, "Frost Event", "wind")
		toggle(frostBox, "Auto Frost Event", "frostEvent", "Shoots frost moths in a blizzard for shards, then freezes your best animal at the Frost Machine. Frost pays more than Rainbow. A roll costs 1,000 shards and it uses the biggest roll you can pay for")

		local adminBox = section(eventTab, "Admin Abuse", "zap")
		toggle(adminBox, "Play Admin Abuse", "adminAbuse", "While an admin boost is up, it hunts for luck, money, mystery, rare spawns, size and mutation, and trains when the only boost is training. Auto Hunt and Auto Train still have to be on")
		adminInfo = info(adminBox, "Live boosts", "Nothing up right now")
	end

	do
		local passBox = section(passTab, "Christmas Pass", "gift")
		toggle(passBox, "Auto Christmas Pass", "autoQuests", "Hunts the animals your pass quests ask for first, then claims every finished quest and every free tier (Premium tiers too if you own it)")
		toggle(passBox, "Train For Pass Quests", "passTrain", "When a quest says to train, goes to your dummy until it's done, then back to hunting. Only if there's time before it resets")
		toggle(passBox, "Spend Candy Canes", "passShop", "Buys from the pass shop with the Candy Canes you earn. Never spends Robux")
		choice(passBox, "Spend Canes On", "Best: Pass XP every day (one more tier), then a Mystery Egg, then Aurora Eggs. Turn on Auto Hatch Eggs to open them", PASS_OPTIONS, function()
			return STATE.passBuy
		end, function(option)
			STATE.passBuy = option
		end)
		questInfo = info(passBox, "Your Pass", "Loading")
	end

	local petInfo
	do
		local petBox = section(petTab, "Your Pen", "paw-print")
		toggle(petBox, "Auto Hatch Eggs", "autoHatch", "Walks to your pen and hatches your eggs (like the ones from the Christmas Pass). Makes room in a full pen and puts your best pets back after")
		toggle(petBox, "Auto Equip Best", "autoEquip", "Puts your best earners in your pen whenever you catch a better one")
		petInfo = info(petBox, "Pets", "Loading")

		local sellBox = section(petTab, "Selling", "coins")
		toggle(sellBox, "Auto Sell Spares", "autoSell", "Sells backpack pets that earn less than your worst one in the pen, so the backpack (60) never fills up")
		choice(sellBox, "Sell When Backpack Has", nil, SELL_AT_OPTIONS, function()
			return tostring(STATE.sellAt)
		end, function(option)
			STATE.sellAt = tonumber(option) or 45
		end)
		choice(sellBox, "Keep", "Rarity it never sells", SELL_KEEP_OPTIONS, function()
			return STATE.sellKeep
		end, function(option)
			STATE.sellKeep = option
		end)
		toggle(sellBox, "Keep Mutated", "keepMutated", "Never sells Gold, Rainbow and other mutated pets")
	end

	local shopInfo
	do
		local buyBox = section(shopTab, "Upgrades", "trending-up")
		toggle(buyBox, "Auto Upgrade Dummy", "autoDummy", "Buys the next training dummy: more scope points a shot")
		toggle(buyBox, "Auto Upgrade Farm", "autoFarm", "Buys the next farm level: 2 more pets out earning each level")
		toggle(buyBox, "Auto Buy Guns", "autoGuns", "Walks to the gun shop, buys the next gun and holds your best one")
		shopInfo = info(buyBox, "Spending", "The hub buys the cheapest upgrade it can afford first.")

		local claimBox = section(shopTab, "Free Rewards", "gift")
		toggle(claimBox, "Auto Claim", "autoClaim", "Free chest and the event bonus when they're ready")
	end

	do
		local moveBox = section(playerTab, "Movement", "footprints")
		toggle(moveBox, "Custom Walk Speed", "walkSpeed")
		choice(moveBox, "Walk Speed", "16 is the normal speed", SPEED_OPTIONS, function()
			return tostring(STATE.speed)
		end, function(option)
			STATE.speed = tonumber(option) or STATE.speed
		end)

		toggle(moveBox, "Free Mouse While Sniping", "freeMouse", "The scope and the Gun Game lock your mouse to the middle of the screen. This keeps it free so you can click the hub, other windows and so on while it snipes or plays the Gun Game")

		local clientBox = section(playerTab, "Performance & AFK", "cpu")
		toggle(clientBox, "Anti AFK", "antiAfk")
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
		toggle(lookBox, "Start Hidden", "hideOnStart", "Starts closed: open it with the key or the Zinoos button at the top")
		toggle(lookBox, "Show FPS", "showFps", "A small FPS and ping counter at the top of your screen")
		toggle(lookBox, "Streamer Mode", "streamerMode", "Hides your username and display name on the hub, the player list and your nametag")
		do
			local recording = STATE.recording
			if recording and type(lookBox) == "table" then
				local keyOptions = { "End", "Home", "Insert", "Delete", "PageDown", "F8", "F9" }
				elevate()
				pcall(function()
					lookBox:Dropdown({
						Title = "Hide Everything Key (PC)",
						Desc = "For recording: hides the whole hub (menu, Zinoos button, notifications). Press again to bring it back. Phone: tap the top-right corner 3 times fast",
						Values = keyOptions,
						Value = recording.key,
						Callback = function(value)
							if type(value) == "table" then
								value = value.Title or value.Name
							end
							if type(value) == "string" and table.find(keyOptions, value) then
								recording.key = value
								recording.save()
							end
						end,
					})
				end)
				elevate()
				pcall(function()
					lookBox:Toggle({
						Title = "Start Fully Hidden",
						Desc = "For recording: every Zinoos hub loads with nothing on screen until you press the Hide Everything key (or tap the corner 3 times). Applies to all games",
						Value = recording.startHidden == true,
						Callback = function(value)
							recording.startHidden = value == true
							recording.save()
						end,
					})
				end)
			end
		end
		toggle(lookBox, "Hub Notifications", "notifications")

		local configBox = section(settingsTab, "Config", "save")
		info(configBox, "Saving", "Changes save automatically for this Roblox account. To use the same settings on another account, copy your config and import it there.")
		button(configBox, "Save Now", nil, "save", function()
			saveConfig()
			notify("Saved", "Settings saved for " .. LocalPlayer.DisplayName)
		end)
		do
			-- Share your settings with another account: copy a code here, paste it there.
			local shareTag = "ZINOOS-SnipeForAnimals:"
			local function shareSay(title, text)
				notify(title, text)
			end
			button(configBox, "Copy My Config", "Copies a code with all your settings. On your other account, paste it into Import Config", "copy", function()
				saveConfig()
				local ok, raw = pcall(readfile, CONFIG_PATH)
				if not ok or type(raw) ~= "string" or raw == "" then
					shareSay("Copy My Config", "Couldn't read your settings on this executor")
					return
				end
				if typeof(setclipboard) == "function" and pcall(setclipboard, shareTag .. raw) then
					shareSay("Config copied", "Paste it into Import Config on your other account")
				else
					shareSay("Copy My Config", "Your executor can't copy to the clipboard")
				end
			end)
			pcall(function()
				configBox:Input({
					Title = "Import Config",
					Desc = "Paste a code from Copy My Config and press Enter. Your settings change to it and the hub reloads",
					Placeholder = "Paste a config code here",
					Callback = function(value)
						value = type(value) == "string" and value:match("^%s*(.-)%s*$") or ""
						if value == "" then
							return
						end
						if value:sub(1, #shareTag) ~= shareTag then
							shareSay("Import Config", value:match("^ZINOOS%-") and "That code is for a different game" or "That isn't a Zinoos config code")
							return
						end
						local raw = value:sub(#shareTag + 1)
						local ok, data = pcall(HttpService.JSONDecode, HttpService, raw)
						if not ok or type(data) ~= "table" or #raw > 200000 then
							shareSay("Import Config", "That code is broken. Copy it again")
							return
						end
						if typeof(writefile) ~= "function" or not pcall(writefile, CONFIG_PATH, raw) then
							shareSay("Import Config", "Your executor can't save files")
							return
						end
						shareSay("Config imported", "Reloading the hub with the new settings")
						task.delay(1, function()
							pcall(writefile, CONFIG_PATH, raw)
							local loader = game:HttpGet("https://raw.githubusercontent.com/yszvzms6st-pixel/ZinoosHub/main/ZinoosHub.luau")
							local run = loadstring(loader)
							if run then
								run()
							end
						end)
					end,
				})
			end)
		end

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
		local clock = elapsed >= 3600
			and string.format("%d:%02d:%02d", elapsed // 3600, elapsed % 3600 // 60, elapsed % 60)
			or string.format("%d:%02d", elapsed // 60, elapsed % 60)
		elevate()
		local list = STATE.petList()
		local out, income = 0, 0
		for _, pet in ipairs(list) do
			if pet.Equipped then
				out += 1
				income += tonumber(pet.Cash) or 0
			end
		end
		trackSession()
		local session = STATE.session or {}
		local hours = math.max((os.clock() - (tonumber(session.at) or os.clock())) / 3600, 1 / 60)
		local earnedNow = tonumber(session.earned) or 0
		local caughtNow = tonumber(session.caught) or 0
		setCardTitle(statusCard, tostring(STATE.status or "Waiting"))
		setInfo(statusCard, string.format("v%s  ·  %s mode  ·  %s\n%s",
			tostring(STATE.version),
			tostring(STATE.boardMode),
			STATE.autoHunt == true and "running" or "paused",
			STATE.weatherText()))
		setInfo(moneyCard, string.format("$%s cash\n$%s/s from %d pets in your pen", shortNumber(cash()), shortNumber(income), out))
		setInfo(catchCard, string.format("%s caught in total\nRarest catch: 1 in %s", shortNumber(attr("Caught") or 0), shortNumber(attr("BestCatch") or 0)))
		local stage = tonumber(STATE.reachStage()) or 0
		setInfo(rangeCard, string.format("Stage %d%s  ·  Zoom x%.1f\n%s scope points",
			stage,
			STATE.atMaxStage() and " (last stage, maxed)" or "",
			tonumber(attr("ScopeZoom")) or 1,
			shortNumber(attr("ScopePoints") or 0)))
		setInfo(boardCard, STATE.boardText())
		if os.clock() - session.at < 120 then
			setInfo(sessionCard, string.format("Running %s\n+$%s earned  ·  %d caught\nHourly rates show after 2 minutes", clock, shortNumber(earnedNow), caughtNow))
		else
			setInfo(sessionCard, string.format("Running %s\n+$%s earned  ·  $%s an hour\n%d caught  ·  %d an hour",
				clock,
				shortNumber(earnedNow),
				shortNumber(earnedNow / hours),
				caughtNow,
				math.floor(caughtNow / hours + 0.5)))
		end
		local lines = {
			string.format("Shots %d  ·  Caught %d (%d mutated)", stats.shots, stats.kills, stats.mutated),
			string.format("Sold %d  ·  Bought %d  ·  Claimed %d", stats.sold, stats.bought, stats.claimed),
			string.format("Pass rewards %d  ·  New Index animals %d  ·  Trails %d  ·  Eggs hatched %d", stats.quests, stats.indexed, stats.trails, stats.hatched),
		}
		local step = STATE.tutorialStep()
		if step then
			lines[#lines + 1] = "Tutorial step: " .. tostring(step)
		end
		if STATE.antiAfk == true then
			lines[#lines + 1] = STATE.antiAfkOperational == true and "Anti AFK active" or "Anti AFK waiting for idle"
		end
		for _, item in ipairs(STATE.activity) do
			lines[#lines + 1] = tostring(item)
		end
		setInfo(activityInfo, table.concat(lines, "\n"))
		local mode = STATE.cycle.mode
		local left = ""
		if STATE.autoHunt == true and STATE.autoTrain == true and STATE.boardMode == "Balanced (Money)" and not STATE.weatherNow() and not STATE.atMaxStage() then
			local limit = (mode == "hunt" and STATE.huntMinutes or STATE.trainMinutes) * 60
			local remain = math.max(0, math.floor(limit - (os.clock() - STATE.cycle.since)))
			left = string.format("\n%s for %d:%02d more", mode == "hunt" and "Hunting" or "Training", remain // 60, remain % 60)
		end
		setInfo(huntInfo, tostring(STATE.status or "Waiting") .. left)
		setInfo(boardInfo, "Mode: " .. tostring(STATE.boardMode) .. "\n" .. STATE.boardText())
		setInfo(questInfo, STATE.questText())
		setInfo(gunGameInfo, STATE.gunGameText())
		if goldMineInfo and type(STATE.goldMineText) == "function" then
			setInfo(goldMineInfo, STATE.goldMineText())
		end
		setInfo(indexInfo, string.format("%d animals still to catch", STATE.indexMissing()))
		setInfo(petInfo, string.format("%d pets  ·  %d in your pen  ·  %d eggs\nPen earns $%s/s", #list, out, STATE.eggCount(), shortNumber(income)))
		setInfo(shopInfo, "The hub buys the cheapest upgrade it can afford first.\n" .. tostring(STATE.shopText or ""))
		setInfo(adminInfo, STATE.adminText or "Nothing up right now")
	end

	task.spawn(function()
		while running() and not windowGone do
			local frame = Window.UIElements and Window.UIElements.Main
			if typeof(frame) ~= "Instance" or not frame:IsA("GuiObject") or frame.Visible then
				pcall(refresh)
			end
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
STATE.version = "1.12.1"

if running() then
	elevate()
	local ok, err = xpcall(installHub, debug.traceback)
	if not ok then
		warn("[Zinoos hub] " .. tostring(err))
	end
end

-- Hunting, training, tutorial and pets.
task.spawn(function()
	elevate()
	while running() do
		local ok, err = pcall(function()
			stepMain()
			if os.clock() - (STATE.petsAt or 0) > 1 then
				STATE.petsAt = os.clock()
				stepPets()
			end
		end)
		elevate()
		if not ok then
			STATE.detail = tostring(err)
			warn("[Zinoos hub] " .. tostring(err))
			task.wait(2)
		else
			task.wait(0.1)
		end
	end
end)

-- Shop and rewards.
task.spawn(function()
	elevate()
	task.wait(3)
	while running() do
		pcall(trackSession)
		pcall(stepShop)
		STATE.shopText = shop.lastText
		pcall(stepClaims)
		pcall(stepQuests)
		pcall(stepTrails)
		pcall(stepPopups)
		elevate()
		task.wait(1)
	end
end)

task.spawn(function()
	elevate()
	while running() do
		pcall(stepSpeed)
		pcall(hidePausePopup)
		task.wait(0.25)
	end
end)

pcall(STATE.apply3d)
pcall(STATE.applyFpsBoost)

-- Offline cash: the game pays it when its window closes; this claims it for you.
task.delay(8, function()
	if running() and STATE.autoClaim == true then
		fire("OfflineEarnings", "claim")
	end
end)

-- The game kicks you after 17 minutes idle; this stops that.
task.spawn(function()
	while running() do
		task.wait(4 * 60)
		pulseAntiAfk()
	end
end)

-- Stop hunting/training cleanly when the hub is unloaded.
hubCleanup(function()
	task.spawn(function()
		elevate()
		if STATE.cutscenePlaying() then
			pcall(ShotCutscene.cancel)
		end
		pcall(leaveTraining)
	end)
end)

-- FPS counter: a small "60 FPS · 45 ms" label at the top of the screen,
-- next to the Zinoos button (Settings > Show FPS).
task.spawn(function()
	elevate()
	local RunService_ = game:GetService("RunService")
	local Stats = game:GetService("Stats")
	local gui, label = nil, nil
	local frames = 0
	trackConnection(RunService_.RenderStepped:Connect(function()
		frames += 1
	end))
	local function build()
		local ok, parent = pcall(function()
			return typeof(gethui) == "function" and gethui() or game:GetService("CoreGui")
		end)
		if not ok or not parent then
			return
		end
		gui = Instance.new("ScreenGui")
		gui.Name = "ZinoosFps"
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = true
		gui.DisplayOrder = 50
		label = Instance.new("TextLabel")
		label.AnchorPoint = Vector2.new(0, 0)
		label.Position = UDim2.new(0.5, 78, 0, 10)
		label.Size = UDim2.fromOffset(118, 26)
		label.BackgroundColor3 = Color3.fromRGB(13, 11, 20)
		label.BackgroundTransparency = 0.25
		label.TextColor3 = Color3.fromRGB(245, 247, 251)
		label.Font = Enum.Font.GothamBold
		label.TextSize = 13
		label.Text = "-- FPS"
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = label
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromHex("8268FF")
		stroke.Thickness = 1.5
		stroke.Parent = label
		label.Parent = gui
		gui.Parent = parent
		hubCleanup(function()
			pcall(function()
				gui:Destroy()
			end)
		end)
	end
	local last = os.clock()
	while running() do
		task.wait(0.5)
		elevate()
		if STATE.showFps == true then
			if not gui or not gui.Parent then
				pcall(build)
			end
			local now = os.clock()
			local fps = frames / math.max(now - last, 0.001)
			frames, last = 0, now
			local ping = 0
			pcall(function()
				ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue())
			end)
			if label then
				label.Text = string.format("%d FPS · %d ms", math.floor(fps + 0.5), ping)
				label.TextColor3 = fps >= 45 and Color3.fromRGB(140, 255, 170) or (fps >= 25 and Color3.fromRGB(255, 214, 102) or Color3.fromRGB(255, 110, 110))
			end
			if gui then
				gui.Enabled = true
			end
		else
			frames, last = 0, os.clock()
			if gui then
				gui.Enabled = false
			end
		end
	end
end)

