-- Zinoos hub for Build an AI.
-- Same WindUI window as the other Zinoos games. It starts your next training
-- run as soon as the last one ships, fixes the glitches near the end of a run
-- (plugs loose cords back in, flips tripped breakers on), upgrades your PC
-- (better card, RAM, power supply), builds more PCs, moves to the apartment
-- when the garage is full, opens the free
-- daily crate and redeems codes.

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

if game.GameId ~= 10776505075 then
	warn("[Zinoos hub] This only runs in Build an AI")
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
if typeof(genv.ZinoosAIStop) == "function" then
	pcall(genv.ZinoosAIStop)
	elevate()
end
genv.ZinoosAIGen = (typeof(genv.ZinoosAIGen) == "number" and genv.ZinoosAIGen or 0) + 1
local token = genv.ZinoosAIGen
local function running()
	return genv.ZinoosAIGen == token
end

local STATE = {
	_gen = token,
	autoTrain = true,
	autoFixGlitches = true,
	autoDaily = true,
	autoCodes = true,
	autoContracts = true,
	autoSeason = true,
	autoRocket = true,
	autoRig = true,
	autoBuild = true,
	autoMove = true,
	autoDecor = false,
	autoWorkshop = false,
	autoStocking = false,
	autoSantaShop = false,
	lightStyle = "Rainbow LED strips",
	fastMoves = true,
	noclipWork = true,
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
genv.ZinoosAIState = STATE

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
	if genv.ZinoosAIGen == token then
		genv.ZinoosAIGen = token + 1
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
genv.ZinoosAIStop = shutdownHub
local function unloadHub()
	shutdownHub()
end

local CONFIG_PATH = "Rayfield/Configurations/ZinoosHub/BuildAnAI_" .. tostring(LocalPlayer.UserId) .. ".rfld"

local FLAG_KEYS = {
	AutoTrain = "autoTrain",
	AutoFixGlitches = "autoFixGlitches",
	AutoDaily = "autoDaily",
	AutoCodes = "autoCodes",
	AutoContracts = "autoContracts",
	AutoSeason = "autoSeason",
	AutoRocket = "autoRocket",
	AutoRig = "autoRig",
	AutoBuild = "autoBuild",
	AutoMove = "autoMove",
	AutoDecor = "autoDecor",
	AutoWorkshop = "autoWorkshop",
	AutoStocking = "autoStocking",
	AutoSantaShop = "autoSantaShop",
	FastMoves = "fastMoves",
	NoclipWork = "noclipWork",
	AntiAfk = "antiAfk",
	AutoReconnect = "autoReconnect",
	NoPausePopup = "noPausePopup",
	FpsBoost = "fpsBoost",
	Disable3d = "disable3d",
	HideOnStart = "hideOnStart",
	StreamerMode = "streamerMode",
	Notifications = "notifications",
}

local KEY_OPTIONS = { "RightControl", "RightShift", "LeftAlt", "Insert", "End", "Home" }
local CHOICES = {
	ToggleKey = { key = "toggleKey", options = KEY_OPTIONS },
	WindTheme = { key = "windTheme" },
	LightStyle = { key = "lightStyle", options = { "Rainbow LED strips", "White LED strips", "Rainbow racks, white walls", "Rainbow string lights", "Warm string lights" } },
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
	local payload = {}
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

local stats = {}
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

-- Game data and remotes.
-- Your save is the game's own replica (DataController.GetLocalData().Data):
-- Training (gen, run, grade), Economy (cash), Lot (parts, cords), Shop (daily).
local Net = ReplicatedStorage:WaitForChild("Shared", 30) and ReplicatedStorage.Shared:WaitForChild("RBXUtil", 30) and ReplicatedStorage.Shared.RBXUtil:WaitForChild("Net", 30)

-- Reads one of the game's own scripts. Executors differ (phones most of all):
-- some refuse it at the hub's level but allow it at the game's, so try each way.
function STATE.load(module, liveOnly)
	local ways = {
		function()
			return require(module)
		end,
		function()
			if typeof(setthreadidentity) == "function" then
				setthreadidentity(2)
			end
			return require(module)
		end,
		function()
			return getrenv().require(module)
		end,
		-- Runs the script again, which is fine for a price list but not for live data.
		not liveOnly and function()
			return getscriptclosure(module)()
		end or nil,
	}
	for _, way in ipairs(ways) do
		local ok, result = pcall(way)
		elevate()
		if ok and type(result) == "table" then
			return result
		end
		STATE.loadError = not ok and tostring(result) or STATE.loadError
	end
	return nil
end

local DataController = nil
local function dataController()
	if DataController then
		return DataController
	end
	local ok, mod = pcall(function()
		local scripts = LocalPlayer:WaitForChild("PlayerScripts", 10)
		return STATE.load(scripts.Client.Init.Data.DataController, true)
	end)
	elevate()
	if ok and type(mod) == "table" and type(mod.GetLocalData) == "function" then
		DataController = mod
	end
	return DataController
end

-- When the game's script can't be read (or the executor hands back an empty
-- copy of it), find your live save in memory instead. Looked for at most every 10 s.
local saveHunt = { nextAt = 0, found = nil }
local function huntSave()
	if saveHunt.found or os.clock() < saveHunt.nextAt then
		return saveHunt.found
	end
	saveHunt.nextAt = os.clock() + 10
	local function fits(item)
		return type(item) == "table" and type(rawget(item, "Training")) == "table" and type(rawget(item, "Economy")) == "table" and type(rawget(item, "Lot")) == "table" and type(rawget(item, "Premises")) == "table" and rawget(item.Economy, "Cash") ~= nil
	end
	pcall(function()
		local list
		if typeof(filtergc) == "function" then
			local ok, hits = pcall(filtergc, "table", { Keys = { "Training", "Economy", "Lot", "Premises" } })
			list = ok and type(hits) == "table" and hits or nil
		end
		if not list and typeof(getgc) == "function" then
			list = getgc(true)
		end
		local count = 0
		for _, item in pairs(list or {}) do
			count += 1
			if count % 20000 == 0 then
				task.wait()
			end
			if fits(item) then
				saveHunt.found = item
				break
			end
		end
	end)
	elevate()
	return saveHunt.found
end

local function data()
	if saveHunt.found then
		return saveHunt.found
	end
	local controller = dataController()
	if controller then
		local ok, replica = pcall(controller.GetLocalData, controller)
		elevate()
		if ok and type(replica) == "table" and type(replica.Data) == "table" then
			return replica.Data
		end
	end
	return huntSave()
end
STATE.data = data

-- Now and then the game never answers a request. Waiting on it forever would
-- freeze whatever asked, so give up after 20 s.
function STATE.ask(remote, ...)
	local args = table.pack(...)
	local result
	local waiting
	local gaveUp = false
	task.spawn(function()
		elevate()
		local reply = table.pack(pcall(remote.InvokeServer, remote, table.unpack(args, 1, args.n)))
		if gaveUp then
			return
		end
		result = reply
		if waiting then
			local thread = waiting
			waiting = nil
			task.spawn(thread)
		end
	end)
	if not result then
		waiting = coroutine.running()
		local thread = waiting
		task.delay(20, function()
			if waiting == thread then
				waiting = nil
				gaveUp = true
				task.spawn(thread)
			end
		end)
		coroutine.yield()
	end
	return result or table.pack(true, false, "NoAnswer", "The game didn't answer")
end

local function invoke(name, ...)
	local remote = Net and Net:FindFirstChild("RF/" .. name)
	if not remote then
		return false, "NoRemote"
	end
	local result = STATE.ask(remote, ...)
	elevate()
	-- After a short teleport the server can keep seeing you at the old spot until
	-- you take a real step: step to one side, then the other.
	for try = 1, 2 do
		if result[1] and result[3] == "TooFar" and STATE.fastMoves == true then
			local character = LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			if root and humanoid then
				humanoid:MoveTo(root.Position + Vector3.new(try == 1 and 1.2 or -1.5, 0, 0))
			end
			task.wait(0.35)
			result = STATE.ask(remote, ...)
			elevate()
		end
	end
	if not result[1] then
		return false, tostring(result[2])
	end
	return result[2], result[3], result[4]
end

-- Waits until something has happened, instead of a fixed pause every time.
function STATE.settle(done, seconds)
	local started = os.clock()
	while not done() and os.clock() - started < seconds do
		task.wait()
	end
end

local Balancing = {}
do
	local ok, training = pcall(function()
		return STATE.load(ReplicatedStorage.Balancing.Core.Training)
	end)
	elevate()
	Balancing.Training = ok and type(training) == "table" and training or nil
end

local function genDef(gen)
	local defs = Balancing.Training and Balancing.Training.Generations
	if type(defs) ~= "table" then
		return nil
	end
	for _, def in ipairs(defs) do
		if def.Gen == gen then
			return def
		end
	end
	return nil
end

local function genName(gen)
	local def = genDef(gen)
	return def and def.Name or ("Gen " .. tostring(gen))
end

local function myLot()
	-- The one you're at: your street place, or your desert hall.
	local site = Workspace:FindFirstChild(LocalPlayer:GetAttribute("SiteLive") == "Desert" and "Desert" or "Street")
	local lots = site and site:FindFirstChild("Lots")
	if not lots then
		return nil
	end
	for _, lot in ipairs(lots:GetChildren()) do
		if lot:GetAttribute("OwnerUserId") == LocalPlayer.UserId then
			return lot
		end
	end
	return nil
end
STATE.myLot = myLot
-- The marked rack bays. The desert hall also has a floor mesh with the same name.
function STATE.floorPaint(lot)
	local shell = lot.Building:FindFirstChild("Shell")
	return shell and shell:FindFirstChild("FloorPaint") or lot.Building:FindFirstChild("FloorPaint", true)
end

-- The last few minutes of a run, when the glitches come. Big runs take hours, so
-- the last tenth alone would stop the building for far too long.
function STATE.runEnding(run)
	local done, size = tonumber(run.Done) or 0, tonumber(run.Size) or math.huge
	if run.Active ~= true or done < size * 0.9 then
		return false
	end
	local rate = tonumber(LocalPlayer:GetAttribute("RunRate")) or 0
	return rate <= 0 or (size - done) / rate <= 240
end

local function cash()
	local d = data()
	return d and type(d.Economy) == "table" and tonumber(d.Economy.Cash) or 0
end

-- Training --------------------------------------------------------------------
-- A run trains the next generation of your AI. It finishes with a test and
-- "ships", which raises your pay per TF of compute. With no run going your
-- compute only serves the model you have. The hub starts the next run as soon
-- as the last one is done, and resumes a paused one.
local train = { started = 0, nextAt = 0, lastText = "", shipped = 0 }
-- The second a run starts decides which glitch it gets near the end (the game's own
-- PickGlitch). A tripped breaker is one press at the panel, a loose cord has to be
-- found, picked up and plugged back in, so runs start on a second that gives a breaker.
-- About half of them do. Two in a row, so a slow connection doesn't matter. Nil when it
-- makes no difference (the first runs always get a fixed one) or can't be worked out.
function STATE.breakerSecond(training, gen)
	if STATE.trainRules == nil then
		STATE.trainRules = STATE.load(ReplicatedStorage.Shared.Core.Training) or false
	end
	local rules = STATE.trainRules
	if not rules or type(rules.PickGlitch) ~= "function" then
		return nil
	end
	local function breaker(second)
		local ok, kind = pcall(rules.PickGlitch, { Run = { Gen = gen, StartedAt = second }, Seen = type(training.Seen) == "table" and training.Seen or {} }, 1)
		return ok and kind == "PowerBlip"
	end
	local now = math.floor(Workspace:GetServerTimeNow())
	for second = now + 1, now + 40 do
		if breaker(second) and breaker(second + 1) then
			return second
		end
	end
	return nil
end
-- What happened in each run: which glitch came, how fast it was fixed, the grade. Shown
-- on the status page and kept in a small file, so a missed A can be explained later.
STATE.runLog = { lastText = "" }
STATE.runLog.signal = LocalPlayer:GetAttributeChangedSignal("Glitch"):Connect(function()
	local log = STATE.runLog
	if not running() then
		log.signal:Disconnect()
		return
	end
	local kind = LocalPlayer:GetAttribute("Glitch")
	if type(kind) == "string" and kind ~= "" then
		log.kind, log.at, log.took = kind, os.clock(), nil
	elseif log.at and not log.took then
		log.took = os.clock() - log.at
	end
end)
function STATE.watchRun()
	local log = STATE.runLog
	local d = data()
	local t = d and d.Training
	if type(t) ~= "table" or type(t.Run) ~= "table" then
		return
	end
	local run = t.Run
	if log.gen and (run.Active ~= true or run.StartedAt ~= log.startedAt) then
		if t.Gen == log.gen then
			local what = "no glitch came"
			if log.kind then
				local name = log.kind == "PowerBlip" and "breaker tripped" or log.kind == "LooseCord" and "cord came loose" or log.kind
				what = name .. (log.took and string.format(", over in %.1f s", log.took) or "")
			end
			log.lastText = string.format("Gen %d: grade %s (%s)", log.gen, tostring(t.Grade), what)
			noteActivity(log.lastText)
			if typeof(writefile) == "function" and typeof(readfile) == "function" and typeof(isfile) == "function" then
				pcall(function()
					local path = CONFIG_PATH .. ".runs.txt"
					local old = isfile(path) and readfile(path) or ""
					writefile(path, string.sub(old, -4000) .. string.format("%s v%s %s fixed=%s shaky=%s trouble=%s glitches=%s startedAt=%s\n", os.date("!%Y-%m-%d %H:%M"), tostring(STATE.version), log.lastText, tostring(log.fixed), tostring(log.shaky), tostring(log.trouble), tostring(log.glitches), tostring(log.startedAt)))
				end)
			end
		end
		log.gen, log.kind, log.at, log.took = nil, nil, nil, nil
	end
	if run.Active == true then
		log.gen, log.startedAt = run.Gen, run.StartedAt
		log.fixed, log.shaky, log.trouble, log.glitches = run.Fixed, run.Shaky, run.Trouble, run.Glitches
	end
end
-- The gameplay functions live in here so the script stays under the 200-local
-- limit. Some executors refuse to run it at all once that limit is crossed.
local function boot()
local function stepTrain()
	if STATE.autoTrain ~= true or os.clock() < train.nextAt then
		return
	end
	local d = data()
	local t = d and d.Training
	if type(t) ~= "table" or type(t.Run) ~= "table" then
		return
	end
	local run = t.Run
	if run.Active == true then
		if run.Paused == true then
			train.nextAt = os.clock() + 10
			local ok, reply, why = invoke("TrainingIntent", "PauseRun", false)
			train.lastText = ok and reply ~= false and "Resumed the paused run" or ("Resume failed: " .. tostring(why or reply))
			noteActivity(train.lastText)
		end
		return
	end
	local nextGen = (tonumber(t.Gen) or -1) + 1
	local def = genDef(nextGen)
	if not def then
		train.lastText = "Every generation is trained"
		train.nextAt = os.clock() + 60
		return
	end
	local second = STATE.breakerSecond(t, nextGen)
	while second and running() and STATE.autoTrain == true and Workspace:GetServerTimeNow() < second + 0.4 do
		train.lastText = string.format("Starting Gen %d in a moment, on a second that makes an A easy", nextGen)
		task.wait()
	end
	if STATE.autoTrain ~= true or not running() then
		return
	end
	train.nextAt = os.clock() + 15
	local ok, reply, why = invoke("TrainingIntent", "StartRun")
	if ok and reply ~= false then
		train.started += 1
		train.lastText = string.format("Started training Gen %d: %s", nextGen, def.Name)
		notify("Training started", string.format("Gen %d: %s", nextGen, def.Name))
	else
		local text = type(why) == "string" and why or tostring(reply)
		train.lastText = "Can't start Gen " .. nextGen .. ": " .. text
		-- "That model needs a bigger building": no point asking every 15 s.
		if def.NeedsPremises then
			train.nextAt = os.clock() + 120
		end
	end
end

-- Glitches --------------------------------------------------------------------
-- Near the end of a run the game throws a glitch at you: a network cord pops
-- out (LOOSE CORD) or a breaker flips off (POWER BLIP). Training stops until
-- it's fixed, and a fix within 25 s keeps the grade (an A or S pays more). The
-- hub remembers where every cord was plugged in, picks the loose end up and
-- plugs it back, and flips tripped breakers back on (only when the circuit
-- isn't overloaded, or it would trip again straight away).
local glitch = { ports = {}, spots = {}, fixed = 0, breakers = 0, lastText = "", busy = false, flipAt = {} }
local function cordEnds(lot)
	local list = {}
	local cables = lot and lot:FindFirstChild("Cables")
	if not cables then
		return list
	end
	for _, cable in ipairs(cables:GetChildren()) do
		for _, item in ipairs(cable:GetChildren()) do
			if item:IsA("Model") and item:GetAttribute("Kind") == "Plug" and type(item:GetAttribute("Uid")) == "string" then
				table.insert(list, item)
			end
		end
	end
	return list
end

local function rememberPorts()
	for _, plug in ipairs(cordEnds(myLot())) do
		local port = plug:GetAttribute("Port")
		if plug:GetAttribute("State") == "Plugged" and type(port) == "string" and port ~= "" then
			glitch.ports[plug:GetAttribute("Uid")] = port
			glitch.spots[plug:GetAttribute("Uid")] = plug:GetPivot().Position
		end
	end
end

-- A port is "host/port": the host is a machine in Objects (its Uid) or a
-- fixture in the building (Router, Outlet1). The game wants the host itself.
local function hostOf(lot, name)
	local objects = lot:FindFirstChild("Objects")
	local found = objects and objects:FindFirstChild(name)
	if found then
		return found
	end
	local building = lot:FindFirstChild("Building")
	found = building and building:FindFirstChild(name, true)
	if found then
		return found
	end
	for _, item in ipairs(lot:GetDescendants()) do
		if item:GetAttribute("Uid") == name then
			return item
		end
	end
	return nil
end

local function fixCords()
	local fixedAny = false
	local lot = myLot()
	for _, plug in ipairs(cordEnds(lot)) do
		local uid = plug:GetAttribute("Uid")
		local port = glitch.ports[uid]
		if plug:GetAttribute("State") == "Loose" and plug:GetAttribute("Glitch") == true and port then
			local hostName, name = string.match(port, "^([^/]+)/(.+)$")
			local host = hostName and hostOf(lot, hostName)
			if host and name then
				-- A rack's port reads "Switch/Net2", but the game wants "Net2".
				local short = string.match(name, "([^/]+)$")
				if short and short ~= name and host:FindFirstChild("Port_" .. short, true) then
					name = short
				end
				local intent = plug:GetAttribute("Intent")
				intent = type(intent) == "string" and intent ~= "" and intent or "PowerIntent"
				-- Your hands only reach a few studs, and in a warehouse the cord
				-- can be right across the room: go to it, then to its port.
				local ok, reply, why
				for try = 1, 3 do
					if STATE.goNear then
						pcall(STATE.goNear, plug, try + 1)
					end
					ok, reply, why = invoke(intent, "Take", uid)
					task.wait(0.2)
					if plug:GetAttribute("State") == "Held" then
						if STATE.goNear then
							pcall(STATE.goNear, glitch.spots[uid] or host, try + 1)
						end
						ok, reply, why = invoke(intent, "Plug", uid, host, name)
						task.wait(0.3)
					end
					if plug:GetAttribute("State") == "Plugged" or plug.Parent == nil then
						break
					end
				end
				if plug:GetAttribute("State") == "Plugged" then
					glitch.fixed += 1
					fixedAny = true
					glitch.lastText = "Plugged the " .. tostring(plug:GetAttribute("Title") or "cord") .. " back in"
					notify("Glitch fixed", glitch.lastText)
					-- A server that went off with its cord needs its button.
					if STATE.wakeServers then
						pcall(STATE.wakeServers, lot)
					end
				else
					glitch.lastText = "Couldn't replug the cord: " .. tostring(why or reply or ok)
					-- Don't leave it in your hands.
					invoke(intent, "PutBack", uid)
					if plug:GetAttribute("State") == "Held" then
						invoke(intent, "Drop", uid)
					end
				end
			end
		end
	end
	return fixedAny
end

local function fixBreakers()
	local lot = myLot()
	local building = lot and lot:FindFirstChild("Building")
	local panel = building and building:FindFirstChild("Panel")
	if not panel then
		return false
	end
	local fixedAny = false
	-- The panel's Circuits count stops at 9, but the bench and dock
	-- breakers are 10 and up. Scan every numbered breaker.
	for i = 1, 40 do
		local kind = panel:GetAttribute("Breaker" .. i .. "Type")
		local on = panel:GetAttribute("Breaker" .. i .. "On")
		if kind and on == false and os.clock() >= (glitch.flipAt[i] or 0) then
			local watts = tonumber(panel:GetAttribute("Breaker" .. i .. "Watts")) or 0
			local capacity = tonumber(panel:GetAttribute("Breaker" .. i .. "Capacity")) or math.huge
			-- 25 s is all you get for the better grade: retry sooner while it counts.
			glitch.flipAt[i] = os.clock() + (LocalPlayer:GetAttribute("Glitch") == "PowerBlip" and 3 or 20)
			if watts <= capacity then
				-- The switch only works when you're at the panel.
				if STATE.goToPanel then
					pcall(STATE.goToPanel, panel)
				end
				local ok, reply, why = invoke("BreakerIntent", i, true)
				task.wait(0.4)
				if panel:GetAttribute("Breaker" .. i .. "On") == true then
					glitch.breakers += 1
					fixedAny = true
					glitch.lastText = "Flipped breaker " .. i .. " back on"
					notify("Glitch fixed", glitch.lastText)
				else
					glitch.lastText = "Breaker " .. i .. " didn't flip: " .. tostring(why or reply or ok)
				end
			else
				glitch.lastText = string.format("Breaker %d is overloaded (%dW of %dW): unplug something from it", i, watts, capacity)
			end
		end
	end
	return fixedAny
end

local function stepGlitches()
	-- Hundreds of cords at the desert hall: twice a second only when a glitch can be
	-- on, else every 3 seconds.
	local lot = myLot()
	local cables = lot and lot:FindFirstChild("Cables")
	local look = true
	if cables and #cables:GetChildren() > 300 then
		local d = data()
		local run = d and type(d.Training) == "table" and type(d.Training.Run) == "table" and d.Training.Run or {}
		local on = LocalPlayer:GetAttribute("Glitch")
		look = (type(on) == "string" and on ~= "") or STATE.runEnding(run) or os.clock() - (glitch.lookedAt or 0) >= 3
	end
	if look then
		glitch.lookedAt = os.clock()
		rememberPorts()
	end
	if STATE.autoFixGlitches ~= true or glitch.busy then
		return
	end
	glitch.busy = true
	if look then
		pcall(fixCords)
	end
	pcall(fixBreakers)
	glitch.busy = false
end
STATE.fixNow = function()
	glitch.flipAt = {}
	local was = STATE.autoFixGlitches
	STATE.autoFixGlitches = true
	glitch.busy = false
	local cords = select(2, pcall(fixCords))
	local breakers = select(2, pcall(fixBreakers))
	STATE.autoFixGlitches = was
	return cords == true or breakers == true
end

-- The screen showing what a crate gave you -------------------------------------
-- It waits for a press on Done, and covers everything until then. A press while the
-- animation is still playing only skips ahead, so this waits for the button to really
-- show and keeps pressing until the screen is gone. Crates the hub opened close after
-- 2.5 seconds, ones you opened yourself only after 30.
local prize = { till = 0, since = nil, pressedAt = 0, presses = 0 }
function STATE.prizeDone()
	local gui = LocalPlayer:FindFirstChild("PlayerGui") and LocalPlayer.PlayerGui:FindFirstChild("CrateReveal")
	if not gui or not gui:FindFirstChild("RevealShow", true) then
		return nil
	end
	for _, button in ipairs(gui:GetDescendants()) do
		if button.Name == "Done" and button:IsA("GuiButton") then
			local shown, at = true, button
			while at and at ~= gui do
				if at:IsA("GuiObject") and not at.Visible then
					shown = false
				end
				at = at.Parent
			end
			if shown then
				return button
			end
		end
	end
	return nil
end
function STATE.stepPrize()
	if STATE.autoDaily ~= true and STATE.autoCodes ~= true then
		return
	end
	local done = STATE.prizeDone()
	if not done then
		prize.since, prize.presses = nil, 0
		return
	end
	prize.since = prize.since or os.clock()
	local hold = os.clock() < prize.till and 2.5 or 30
	if os.clock() - prize.since < hold or os.clock() - prize.pressedAt < 1 then
		return
	end
	prize.pressedAt = os.clock()
	prize.presses += 1
	if prize.presses % 4 ~= 0 and typeof(getconnections) == "function" then
		for _, connection in ipairs(getconnections(done.Activated)) do
			connection:Fire()
		end
	elseif game:GetService("UserInputService"):GetFocusedTextBox() == nil then
		-- No way to press the button here: Enter closes it too.
		local keys = game:GetService("VirtualInputManager")
		keys:SendKeyEvent(true, Enum.KeyCode.Return, false, game)
		task.wait(0.05)
		keys:SendKeyEvent(false, Enum.KeyCode.Return, false, game)
	end
end

-- Daily crate -----------------------------------------------------------------
local daily = { nextAt = 0, claimed = 0, lastText = "" }
local function stepDaily()
	if STATE.autoDaily ~= true or os.clock() < daily.nextAt then
		return
	end
	-- The game says when the next one is ready: ask then, not every 5 minutes.
	local readyAt = LocalPlayer:GetAttribute("DailyCrateAt")
	local left = type(readyAt) == "number" and readyAt - workspace:GetServerTimeNow() or 0
	if left > 0 then
		daily.nextAt = os.clock() + math.min(left + 1, 60)
		return
	end
	daily.nextAt = os.clock() + 60
	local ok, reply = invoke("CrateIntent", "Daily", "Daily")
	if ok and type(reply) == "table" and reply.Ok == true then
		daily.claimed += 1
		daily.lastText = "Claimed the free daily crate"
		prize.till = os.clock() + 90
		notify("Daily crate", "Claimed")
	elseif type(reply) == "table" and reply.Code then
		daily.lastText = "Daily crate: " .. tostring(reply.Code)
	end
end

-- Codes -----------------------------------------------------------------------
-- The game ships its code list (Balancing.Core.Codes): 10-minute income and
-- training boosts, and crates. The hub redeems every enabled code you haven't
-- used. A training boost is only used while a run is going, so it isn't wasted.
local codes = { nextAt = 0, redeemed = 0, lastText = "" }
local function codeList()
	local ok, mod = pcall(function()
		return STATE.load(ReplicatedStorage.Balancing.Core.Codes)
	end)
	elevate()
	return ok and type(mod) == "table" and type(mod.Definitions) == "table" and mod.Definitions or {}
end
local function redeemCode(code)
	local remote = Net and Net:FindFirstChild("RF/RedeemCodeRF")
	if not remote then
		return false, "Not loaded yet"
	end
	local ok, reply = pcall(remote.InvokeServer, remote, code)
	elevate()
	if not ok then
		return false, tostring(reply)
	end
	local good = reply == true or type(reply) == "table" and reply.Success == true
	if good then
		-- Some codes give a crate.
		prize.till = os.clock() + 90
	end
	if type(reply) == "table" then
		return good, tostring(reply.Message or "")
	end
	return good, tostring(reply)
end
STATE.redeemCode = redeemCode
local function stepCodes()
	if STATE.autoCodes ~= true or os.clock() < codes.nextAt then
		return
	end
	codes.nextAt = os.clock() + 30
	local d = data()
	if not d then
		return
	end
	local used = type(d.RedeemedCodes) == "table" and d.RedeemedCodes or {}
	local training = type(d.Training) == "table" and type(d.Training.Run) == "table" and d.Training.Run.Active == true
	for code, def in pairs(codeList()) do
		if type(def) == "table" and def.Enabled ~= false and not used[code] then
			local trainOnly = false
			for _, reward in ipairs(type(def.Rewards) == "table" and def.Rewards or {}) do
				if type(reward) == "table" and reward.Type == "Boost" and reward.Boost == "Train" then
					trainOnly = true
				end
			end
			if not trainOnly or training then
				local ok, message = redeemCode(code)
				if ok then
					codes.redeemed += 1
					codes.lastText = "Redeemed " .. code .. (message ~= "" and (": " .. message) or "")
					notify("Code redeemed", code)
				else
					codes.lastText = "Code " .. code .. ": " .. message
				end
				task.wait(1)
			elseif codes.lastText == "" then
				codes.lastText = "Saving " .. code .. " (training boost) for the next run"
			end
		end
	end
end

-- Contracts -------------------------------------------------------------------
-- From Gen 2 the computer offers paid contracts. Each one takes a share of your
-- compute and pays more than serving does on that share. Two can run at once,
-- three with the slot pass. The hub collects a finished one, then signs the
-- best offer the game will actually accept. The game switches contracts on per
-- save (DealsOn). Until that switch is on, the mail app itself says there is
-- no mail and the server refuses Sign, so the hub waits instead of retrying.
local contracts = { nextAt = 0, signed = 0, collected = 0, lastText = "", pass = nil }
local function thirdContractSlot()
	if contracts.pass == true then
		return true
	end
	local ok, owns = pcall(function()
		local Passes = STATE.load(ReplicatedStorage.Shared.Passes)
		return type(Passes) == "table" and type(Passes.Owns) == "function" and Passes.Owns(LocalPlayer, "Third Contract Slot") == true
	end)
	elevate()
	contracts.pass = ok and owns == true
	return contracts.pass == true
end
local function stepContracts()
	if STATE.autoContracts ~= true or os.clock() < contracts.nextAt then
		return
	end
	local d = data()
	local training = d and d.Training
	if type(training) ~= "table" then
		return
	end
	local Deals = STATE.load(ReplicatedStorage.Shared.Core.Deals)
	local Rates = STATE.load(ReplicatedStorage.Shared.Core.Training)
	if type(Deals) ~= "table" or type(Deals.Read) ~= "function" or type(Rates) ~= "table" or type(Rates.Rates) ~= "function" then
		contracts.nextAt = os.clock() + 30
		return
	end
	local gen = tonumber(training.Gen) or -1
	if Deals.Unlocked(gen) ~= true then
		contracts.lastText = "Contracts open when Gen 2 ships"
		contracts.nextAt = os.clock() + 60
		return
	end
	local state = Deals.Read(d.Deals)
	if type(state) ~= "table" or type(state.Active) ~= "table" or type(state.Offers) ~= "table" then
		contracts.nextAt = os.clock() + 30
		return
	end
	local compute = tonumber(LocalPlayer:GetAttribute("SiteCompute")) or 0
	local rates = Rates.Rates(training, { Compute = compute })
	rates = type(rates) == "table" and rates or {}
	local now = Workspace:GetServerTimeNow()
	local ctx = {
		Now = now,
		Gen = gen,
		Grade = training.Grade,
		Compute = compute,
		BasePay = tonumber(rates.BasePay) or 0,
		Cap = tonumber(rates.Cap) or tonumber(LocalPlayer:GetAttribute("DemandCap")),
		HasPass = thirdContractSlot(),
		Active = #state.Active,
	}
	for _, deal in ipairs(state.Active) do
		if type(deal) == "table" and Deals.Done(deal) == true and deal.Id ~= nil then
			local ok, reply, why = invoke("DealIntent", "Collect", deal.Id)
			if ok and reply ~= false then
				contracts.collected += 1
				contracts.lastText = "Collected " .. tostring(deal.Client or "a contract")
				noteActivity(contracts.lastText)
				notify("Contract paid", tostring(deal.Client or ""))
				contracts.nextAt = os.clock() + 2
			else
				contracts.lastText = reply == "BadRequest" and "Contracts aren't open on this save yet" or ("Collect: " .. tostring(why or reply))
				contracts.nextAt = os.clock() + (reply == "BadRequest" and 60 or 20)
			end
			return
		end
	end
	if LocalPlayer:GetAttribute("DealsOn") ~= true then
		contracts.lastText = "Contracts aren't open on this save yet"
		contracts.nextAt = os.clock() + 30
		return
	end
	local best, blocked
	for _, offer in pairs(state.Offers) do
		if type(offer) == "table" and offer.N ~= nil and type(offer.Client) == "string" and Deals.Showing(offer, now) == true then
			local okSign, code = Deals.CanSign(offer, ctx)
			if okSign == true then
				local quote = Deals.Quote(offer, ctx)
				local factor = type(quote) == "table" and tonumber(quote.Factor) or 0
				local pays = type(quote) == "table" and tonumber(quote.Pays) or 0
				if factor > 0 and (not best or factor > best.factor or (factor == best.factor and pays > best.pays)) then
					best = { n = offer.N, factor = factor, pays = pays, client = offer.Client, length = offer.Length }
				end
			else
				blocked = tostring(code)
			end
		end
	end
	if not best then
		if compute <= 0 then
			contracts.lastText = "Contracts: switch a computer on first"
		elseif #state.Active > 0 then
			contracts.lastText = string.format("Contracts: %d working", #state.Active)
		elseif blocked then
			contracts.lastText = "Contracts: " .. blocked
		end
		contracts.nextAt = os.clock() + 20
		return
	end
	local ok, reply, why = invoke("DealIntent", "Sign", best.n)
	if ok and reply ~= false then
		contracts.signed += 1
		contracts.lastText = string.format("Signed %s (%s)", best.client, tostring(best.length or "contract"))
		noteActivity(contracts.lastText)
		notify("Contract signed", best.client .. " · " .. tostring(best.length or ""))
		contracts.nextAt = os.clock() + 2
	elseif reply == "BadRequest" then
		contracts.lastText = "Contracts aren't open on this save yet"
		contracts.nextAt = os.clock() + 60
	else
		contracts.lastText = "Sign: " .. tostring(why or reply)
		contracts.nextAt = os.clock() + 20
	end
end

-- Rig upgrades ----------------------------------------------------------------
-- Your compute (TF) is what trains the next gen and what you get paid for. The
-- hub works out the biggest compute jump your cash can buy for each PC: a
-- better graphics card plus the RAM it needs and a power supply big enough for
-- it. It buys them, walks over, opens the boxes, swaps the parts in (old ones
-- are set down and sold back for half), switches the PC on and recycles the
-- empty boxes. Parts you already own (crates, codes) are used for free.
-- Robux-only (Halo) parts are never picked.
local Hardware = {}
do
	local ok, mod = pcall(function()
		return STATE.load(ReplicatedStorage.Balancing.Core.Hardware)
	end)
	elevate()
	Hardware = ok and type(mod) == "table" and mod or {}
end
local partById = {}
for _, part in ipairs(type(Hardware.Parts) == "table" and Hardware.Parts or {}) do
	if type(part) == "table" and part.Id then
		partById[part.Id] = part
	end
end
local PREMISES_RANK = { Garage = 1, Apartment = 2, SmallWarehouse = 3, BigWarehouse = 4 }
local rig = { busy = false, nextAt = 0, upgrades = 0, spent = 0, sold = 0, lastText = "", planText = "" }

local function premisesRank(d)
	return PREMISES_RANK[type(d.Premises) == "table" and d.Premises.Tier or "Garage"] or 1
end
local function canUse(part, d)
	if type(part) ~= "table" or part.Exclusive or string.find(tostring(part.Id), "Halo", 1, true) then
		return false
	end
	local unlock = type(part.Unlock) == "table" and part.Unlock or {}
	if unlock.Gen and (tonumber(d.Training and d.Training.Gen) or -1) < unlock.Gen then
		return false
	end
	if unlock.Premises and (PREMISES_RANK[unlock.Premises] or 99) > premisesRank(d) then
		return false
	end
	if unlock.HandBuilt then
		return false
	end
	return true
end
local function canBuy(part, d)
	return canUse(part, d) and (tonumber(part.Price) or 0) > 0 and part.Sold ~= false
end

-- Loose parts and unopened boxes you own, by part id.
local function inventory(lot)
	local have = {}
	for _, item in ipairs(lot.Objects:GetChildren()) do
		local id
		if item:GetAttribute("Kind") == "Box" then
			if item:GetAttribute("Open") ~= true then
				id = item:GetAttribute("Contains")
			end
		elseif item:GetAttribute("State") == "Loose" and item:GetAttribute("HostKind") ~= "Machine" then
			id = item:GetAttribute("PartId")
		end
		if type(id) == "string" then
			have[id] = (have[id] or 0) + 1
		end
	end
	return have
end

-- A full hall has 400+ servers, and reading every one from scratch each time made the
-- game stutter. Each is read once and kept until something in it changes. The trees
-- and part lists are shared, so never write to them.
STATE.trees, STATE.partLists = {}, setmetatable({}, { __mode = "k" })
function STATE.treeOf(item)
	local raw = item:GetAttribute("MachineJson")
	if type(raw) ~= "string" then
		return nil
	end
	local seen = STATE.trees[item]
	if not seen or seen.raw ~= raw then
		local ok, tree = pcall(HttpService.JSONDecode, HttpService, raw)
		seen = { raw = raw, tree = ok and type(tree) == "table" and type(tree.Case) == "table" and tree or nil }
		STATE.trees[item] = seen
	end
	return seen.tree
end
local function machines(lot)
	local list, keep = {}, {}
	for _, item in ipairs(lot.Objects:GetChildren()) do
		local tree = item:GetAttribute("HostKind") == "Machine" and STATE.treeOf(item)
		if tree then
			table.insert(list, { model = item, tree = tree })
			keep[item] = STATE.trees[item]
		end
	end
	-- Sold ones are forgotten.
	STATE.trees = keep
	return list
end

-- Every part in a machine: { path = "Board/Gpu1", id, uid }.
local function machineParts(tree)
	if STATE.partLists[tree] then
		return STATE.partLists[tree]
	end
	local parts = {}
	local function walk(node, prefix)
		for socket, child in pairs(type(node.Sockets) == "table" and node.Sockets or {}) do
			if type(child) == "table" and child.Id then
				local path = prefix and (prefix .. "/" .. socket) or socket
				table.insert(parts, { path = path, id = child.Id, uid = child.Uid })
				walk(child, path)
			end
		end
	end
	walk(tree.Case, nil)
	STATE.partLists[tree] = parts
	return parts
end

-- The game halves a PC's compute when its RAM is short of what the cards
-- need, and halves it again when its fans can't cool what it draws.
local machineRules = { LowRamFactor = 0.5, LowAirflowFactor = 0.5 }
pcall(function()
	local rules = STATE.load(ReplicatedStorage.Balancing.Core.Machines).Rules
	if type(rules) == "table" then
		machineRules.LowRamFactor = tonumber(rules.LowRamFactor) or 0.5
		machineRules.LowAirflowFactor = tonumber(rules.LowAirflowFactor) or 0.5
	end
end)

-- Compute, draw, fan cooling and RAM of a machine's parts.
local function machineSums(tree)
	local sums = { tf = 0, draw = 0, air = 0, ram = 0, ramNeed = 0 }
	local caseDef = tree.Case and partById[tree.Case.Id]
	if caseDef then
		sums.draw += tonumber(caseDef.Watts) or 0
		-- Liquid servers have no fans: the coolant loop does it.
		sums.fanless = caseDef.Fanless == true or caseDef.Liquid == true
	end
	for _, slot in ipairs(machineParts(tree)) do
		local def = partById[slot.id]
		if def then
			if def.Kind == "Gpu" then
				sums.tf += tonumber(def.Compute) or 0
			end
			sums.draw += tonumber(def.Watts) or 0
			sums.air += tonumber(def.Airflow) or 0
			sums.ram += tonumber(def.RamGB) or 0
			sums.ramNeed += tonumber(def.RamNeedGB) or 0
		end
	end
	return sums
end

local function factorFor(draw, air, ram, ramNeed, fanless)
	local factor = 1
	if ramNeed > ram then
		factor *= machineRules.LowRamFactor
	end
	if not fanless and draw > air then
		factor *= machineRules.LowAirflowFactor
	end
	return factor
end

local function machineTF(tree)
	local sums = machineSums(tree)
	return sums.tf * factorFor(sums.draw, sums.air, sums.ram, sums.ramNeed, sums.fanless)
end

-- The best affordable upgrade for one machine, or nil.
-- maxExtra: how many more watts this PC may draw (room heat and its breaker).
local function planFor(machine, d, cash, have, maxExtra)
	local parts = machineParts(machine.tree)
	local bySlot = {}
	local watts = 0
	for _, slot in ipairs(parts) do
		bySlot[slot.path] = slot
		watts += tonumber(partById[slot.id] and partById[slot.id].Watts) or 0
	end
	local board = bySlot.Board and partById[bySlot.Board.id]
	local psu = bySlot.Psu and partById[bySlot.Psu.id]
	if not board or type(board.Sockets) ~= "table" or not psu then
		return nil
	end
	local gpuSlots, ramSlots = {}, {}
	for _, socket in ipairs(board.Sockets) do
		local path = "Board/" .. socket.Id
		local current = bySlot[path] and partById[bySlot[path].id]
		if socket.Kind == "Gpu" then
			table.insert(gpuSlots, { path = path, def = current })
		elseif socket.Kind == "Ram" then
			table.insert(ramSlots, { path = path, def = current })
		end
	end
	if #gpuSlots == 0 then
		return nil
	end
	-- The weakest card (an empty socket first) is the one to replace.
	table.sort(gpuSlots, function(a, b)
		return (a.def and tonumber(a.def.Compute) or 0) < (b.def and tonumber(b.def.Compute) or 0)
	end)
	local target = gpuSlots[1]
	local oldTF = target.def and tonumber(target.def.Compute) or 0
	local otherNeed = 0
	for index = 2, #gpuSlots do
		otherNeed += gpuSlots[index].def and tonumber(gpuSlots[index].def.RamNeedGB) or 0
	end
	table.sort(ramSlots, function(a, b)
		return (a.def and tonumber(a.def.RamGB) or 0) < (b.def and tonumber(b.def.RamGB) or 0)
	end)

	local function price(id)
		if (have[id] or 0) > 0 then
			return 0
		end
		return tonumber(partById[id] and partById[id].Price) or math.huge
	end

	-- Fans: swap the weakest for one fan type until they cool `needAir`.
	local sums = machineSums(machine.tree)
	local nowTF = sums.tf * factorFor(sums.draw, sums.air, sums.ram, sums.ramNeed, sums.fanless)
	local fanSlots = {}
	local caseDef = partById[machine.tree.Case.Id]
	for _, socket in ipairs(caseDef and type(caseDef.Sockets) == "table" and caseDef.Sockets or {}) do
		if socket.Kind == "Fan" then
			local current = bySlot[socket.Id] and partById[bySlot[socket.Id].id]
			table.insert(fanSlots, { path = socket.Id, def = current })
		end
	end
	table.sort(fanSlots, function(a, b)
		return (a.def and tonumber(a.def.Airflow) or 0) < (b.def and tonumber(b.def.Airflow) or 0)
	end)
	local function fanPlanFor(needAir)
		if sums.fanless or sums.air >= needAir then
			return {}, 0, 0
		end
		local found
		for _, fan in pairs(partById) do
			if fan.Kind == "Fan" and fan.Form == nil and canUse(fan, d) and (canBuy(fan, d) or (have[fan.Id] or 0) > 0) then
				local total, list, cost, wattDelta = sums.air, {}, 0, 0
				for _, slot in ipairs(fanSlots) do
					if total >= needAir then
						break
					end
					local old = slot.def and tonumber(slot.def.Airflow) or 0
					if (tonumber(fan.Airflow) or 0) > old then
						total += (tonumber(fan.Airflow) or 0) - old
						cost += price(fan.Id)
						wattDelta += (tonumber(fan.Watts) or 0) - (slot.def and tonumber(slot.def.Watts) or 0)
						table.insert(list, { path = slot.path, id = fan.Id, old = slot.def and slot.def.Id })
					end
				end
				if total >= needAir + wattDelta and (not found or cost < found.cost) then
					found = { list = list, cost = cost, watts = wattDelta }
				end
			end
		end
		if not found then
			return nil
		end
		return found.list, found.cost, found.watts
	end

	local best
	-- A PC losing half its compute to weak fans: bigger fans first.
	if not sums.fanless and sums.draw > sums.air and sums.ram >= sums.ramNeed then
		local list, cost, wattDelta = fanPlanFor(sums.draw)
		if list and #list > 0 and cost <= cash and wattDelta <= (maxExtra or math.huge) then
			best = { machine = machine, steps = list, cost = cost, gain = sums.tf - nowTF, card = partById[list[1].id], newWatts = watts + wattDelta, fansOnly = true }
		end
	end
	for _, card in pairs(partById) do
		if card.Kind == "Gpu" and card.Form == nil and (tonumber(card.Compute) or 0) > oldTF and canUse(card, d) and (canBuy(card, d) or (have[card.Id] or 0) > 0) then
			local cost = price(card.Id)
			local newWatts = watts - (target.def and tonumber(target.def.Watts) or 0) + (tonumber(card.Watts) or 0)
			local need = otherNeed + (tonumber(card.RamNeedGB) or 0)
			-- RAM: swap the smallest sticks for one stick type until there is enough.
			local ramPlan, ramCost, ramWatts = {}, 0, 0
			local current = 0
			for _, slot in ipairs(ramSlots) do
				current += slot.def and tonumber(slot.def.RamGB) or 0
			end
			if current < need then
				local found
				for _, stick in pairs(partById) do
					if stick.Kind == "Ram" and stick.Form == nil and canUse(stick, d) and (canBuy(stick, d) or (have[stick.Id] or 0) > 0) then
						local total = current
						local list, cost2, wattDelta = {}, 0, 0
						for _, slot in ipairs(ramSlots) do
							if total >= need then
								break
							end
							local old = slot.def and tonumber(slot.def.RamGB) or 0
							if (tonumber(stick.RamGB) or 0) > old then
								total += (tonumber(stick.RamGB) or 0) - old
								cost2 += price(stick.Id)
								wattDelta += (tonumber(stick.Watts) or 0) - (slot.def and tonumber(slot.def.Watts) or 0)
								table.insert(list, { path = slot.path, id = stick.Id, old = slot.def and slot.def.Id })
							end
						end
						if total >= need and (not found or cost2 < found.cost) then
							found = { list = list, cost = cost2, watts = wattDelta }
						end
					end
				end
				if not found then
					ramPlan = nil
				else
					ramPlan, ramCost, ramWatts = found.list, found.cost, found.watts
				end
			end
			if ramPlan then
				newWatts += ramWatts
				local psuPlan
				if newWatts > (tonumber(psu.CapacityWatts) or 0) then
					local cheapest
					for _, supply in pairs(partById) do
						if supply.Kind == "Psu" and supply.Form == nil and (tonumber(supply.CapacityWatts) or 0) >= newWatts and canUse(supply, d) and (canBuy(supply, d) or (have[supply.Id] or 0) > 0) then
							if not cheapest or price(supply.Id) < price(cheapest.Id) then
								cheapest = supply
							end
						end
					end
					psuPlan = cheapest and { path = "Psu", id = cheapest.Id, old = psu.Id } or false
				end
				-- Fans to cool the new draw (or the card only gives half).
				local fanPlan, fanCost, fanWatts = fanPlanFor(newWatts)
				local rawAfter = sums.tf - oldTF + (tonumber(card.Compute) or 0)
				local factor = 1
				if fanPlan then
					newWatts += fanWatts
				else
					fanPlan, fanCost = {}, 0
					factor = machineRules.LowAirflowFactor
				end
				if psuPlan ~= false then
					local total = cost + ramCost + fanCost + (psuPlan and price(psuPlan.id) or 0)
					local gain = rawAfter * factor - nowTF
					if gain > 0 and total <= cash and newWatts - watts <= (maxExtra or math.huge) and (not best or gain > best.gain or (gain == best.gain and total < best.cost)) then
						local steps = {}
						for _, step in ipairs(fanPlan) do
							table.insert(steps, step)
						end
						if psuPlan then
							table.insert(steps, psuPlan)
						end
						for _, step in ipairs(ramPlan) do
							table.insert(steps, step)
						end
						table.insert(steps, { path = target.path, id = card.Id, old = target.def and target.def.Id })
						best = { machine = machine, steps = steps, cost = total, gain = gain, card = card, newWatts = newWatts }
					end
				end
			end
		end
	end
	return best
end

local function partName(id)
	return partById[id] and partById[id].Name or tostring(id)
end

local function describePlan(plan)
	local names = {}
	for _, step in ipairs(plan.steps) do
		table.insert(names, partName(step.id))
	end
	return string.format("%s for $%s: +%d TF", table.concat(names, " + "), shortNumber(plan.cost), plan.gain)
end

-- Moving and hands ----------------------------------------------------------
local function rootPart()
	local character = LocalPlayer.Character
	return character and character:FindFirstChild("HumanoidRootPart"), character and character:FindFirstChildOfClass("Humanoid"), character
end
-- Doors the hub opened to get through (shut again when it's done).
local openedDoors = {}
-- A shut door of yours close by (the delivery pad can be outside the front
-- door): open it, the same as pressing Use on it.
local function openDoorNear(position)
	local lot = myLot()
	local remote = Net and Net:FindFirstChild("RE/DoorIntent")
	if not lot or not remote or not lot:FindFirstChild("Building") then
		return false
	end
	for _, door in ipairs(lot.Building:GetDescendants()) do
		if door:IsA("Model") and door:GetAttribute("Kind") == "Door" and door:GetAttribute("Open") ~= true then
			local at = door:GetPivot().Position
			if (Vector3.new(at.X, 0, at.Z) - Vector3.new(position.X, 0, position.Z)).Magnitude < 10 then
				pcall(remote.FireServer, remote, door)
				task.wait(1)
				if door:GetAttribute("Open") == true then
					openedDoors[door] = true
					return true
				end
			end
		end
	end
	return false
end

-- Walks a path around walls (through the doorway) to `target`.
local PathfindingService = game:GetService("PathfindingService")
local function followPath(target, gap)
	local root, humanoid = rootPart()
	if not root or not humanoid then
		return false
	end
	local function away(a, b)
		return (Vector3.new(a.X, 0, a.Z) - Vector3.new(b.X, 0, b.Z)).Magnitude
	end
	local path = PathfindingService:CreatePath({ AgentRadius = 1.5, AgentHeight = 5, AgentCanJump = true, WaypointSpacing = 4 })
	local ok = pcall(path.ComputeAsync, path, root.Position, target)
	if not ok or path.Status ~= Enum.PathStatus.Success then
		return false
	end
	for _, waypoint in ipairs(path:GetWaypoints()) do
		if not running() then
			return false
		end
		if waypoint.Action == Enum.PathWaypointAction.Jump then
			humanoid.Jump = true
		end
		humanoid:MoveTo(waypoint.Position)
		local started = os.clock()
		while os.clock() - started < 3 and away(root.Position, waypoint.Position) > 2 do
			if away(root.Position, target) <= gap + 1 then
				return true
			end
			task.wait(0.1)
		end
	end
	return true
end

-- (STATE.goToPanel is set below, once walkNear exists.)

-- Teleport: stand `gap` studs from `target` on the floor, on the same side of
-- any wall as it, with nothing in the way. Spots on your side are tried first.
-- `ignore`: what the target sits in or on (the rocket, a console), so the
-- floor search looks past it to the ground and the target itself doesn't
-- count as a wall.
local function teleportNear(target, gap, facing, ignore)
	local root, humanoid, character = rootPart()
	local lot = myLot()
	if not root or not humanoid or not lot then
		return false
	end
	local skip = { character, lot:FindFirstChild("Objects"), lot:FindFirstChild("Cables") }
	for _, item in ipairs(ignore or {}) do
		table.insert(skip, item)
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = skip
	params.RespectCanCollide = true
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	-- Never inside a rack: the game throws you up onto its roof, out of reach.
	local skipBody = { character, lot:FindFirstChild("Cables") }
	for _, item in ipairs(lot.Objects:GetChildren()) do
		if not (item:GetAttribute("Kind") == "Rack" and item:GetAttribute("Bolted") == true) then
			table.insert(skipBody, item)
		end
	end
	overlap.FilterDescendantsInstances = skipBody
	overlap.RespectCanCollide = true
	-- Stand where your hands can actually reach it. The pod roof is only a
	-- few studs above a rack, so "any floor within 8 studs" puts you on the
	-- roof and every plug says too far away. Pick the surface where your
	-- feet leave you closest to the target.
	local hip = humanoid.HipHeight + root.Size.Y / 2
	local under
	local bestGap = 9
	local originY = math.max(target.Y, root.Position.Y) + 30
	for _ = 1, 6 do
		local hit = Workspace:Raycast(Vector3.new(target.X, originY, target.Z), Vector3.new(0, -50, 0), params)
		if not hit or hit.Normal.Y < 0.7 then
			break
		end
		local gap = math.abs(hit.Position.Y + hip - target.Y)
		if gap < bestGap then
			under = hit
			bestGap = gap
		end
		originY = hit.Position.Y - 0.5
		if originY < target.Y - 20 then
			break
		end
	end
	if not under then
		return false
	end
	local floorY = under.Position.Y
	local flatTarget = Vector3.new(target.X, 0, target.Z)
	local me = Vector3.new(root.Position.X, 0, root.Position.Z)
	local toMe = (me - flatTarget).Magnitude > 0.1 and (me - flatTarget).Unit or Vector3.new(1, 0, 0)
	if facing and Vector3.new(facing.X, 0, facing.Z).Magnitude > 0.5 then
		-- A wall socket: stand on the side it faces, not behind the wall.
		toMe = Vector3.new(facing.X, 0, facing.Z).Unit
	end
	for turn = 0, 15 do
		local angle = math.rad(math.ceil(turn / 2) * 22.5 * (turn % 2 == 0 and 1 or -1))
		local dir = Vector3.new(toMe.X * math.cos(angle) - toMe.Z * math.sin(angle), 0, toMe.X * math.sin(angle) + toMe.Z * math.cos(angle))
		for _, dist in ipairs({ math.max(1.5, gap - 1), gap }) do
			local point = flatTarget + dir * dist
			local hit = Workspace:Raycast(Vector3.new(point.X, floorY + 5, point.Z), Vector3.new(0, -8, 0), params)
			if hit and hit.Normal.Y > 0.7 and math.abs(hit.Position.Y - floorY) < 1 then
				local stand = hit.Position + Vector3.new(0, hip, 0)
				local body = Workspace:GetPartBoundsInBox(CFrame.new(hit.Position + Vector3.new(0, 2.7, 0)), Vector3.new(2, 4.6, 2), overlap)
				local from = Vector3.new(target.X, floorY + 2, target.Z)
				local wall = Workspace:Raycast(from, Vector3.new(point.X, floorY + 2, point.Z) - from, params)
				if #body == 0 and not wall then
					-- Keep the way you're looking. This game is first person, so
					-- turning the body to face the target yanks the camera.
					local standFrame = CFrame.new(stand) * (root.CFrame - root.CFrame.Position)
					character:PivotTo(standFrame)
					if (root.Position - stand).Magnitude > 2 then
						root.CFrame = standFrame
					end
					root.AssemblyLinearVelocity = Vector3.zero
					humanoid:MoveTo(stand)
					-- Give the server a moment to see you there (it checks reach).
					task.wait(0.3)
					return true
				end
			end
		end
	end
	return false
end

-- The extra mouse-look was writing over the game's camera and making
-- movement glitch. Leave look and walking entirely to the game.
local function freeLook()
	pcall(function()
		RunService:UnbindFromRenderStep("ZinoosFreeLook")
	end)
	local scripts = LocalPlayer:FindFirstChild("PlayerScripts")
	local mod = scripts and scripts:FindFirstChild("MouseUnlockController", true)
	if mod and mod:IsA("ModuleScript") then
		local ok, mouse = pcall(require, mod)
		if ok and type(mouse) == "table" and type(mouse.SetUnlocked) == "function" then
			mouse.SetUnlocked(false)
		end
	end
	pcall(function()
		game:GetService("ContextActionService"):UnbindAction("MouseUnlockSinkLook")
	end)
end

-- Gets you `gap` studs from a model or a point: a teleport when Teleport
-- Instead of Walking is on (and there's a clear spot), else a normal walk. A
-- wall in the way: opens a shut door by you or the target and walks a path
-- through the doorway.
local function walkNear(model, gap, ignore)
	local root, humanoid = rootPart()
	if not root or not humanoid then
		return false
	end
	if STATE.fastMoves == true and (typeof(model) == "Vector3" or model.Parent) then
		local target = typeof(model) == "Vector3" and model or model:GetPivot().Position
		local away = (Vector3.new(target.X, 0, target.Z) - Vector3.new(root.Position.X, 0, root.Position.Z)).Magnitude
		local up = math.abs(root.Position.Y - target.Y)
		local kind = typeof(model) == "Instance" and (model:GetAttribute("HostKind") or model:GetAttribute("Kind")) or nil
		-- A wall socket, a rack or a server in a rack: stand on the side it faces.
		local racked = typeof(model) == "Instance" and (kind == "Rack" and model:GetAttribute("Bolted") == true or model:GetAttribute("Rail") ~= nil)
		local facing = (kind == "Outlet" or racked) and model:GetPivot().LookVector or nil
		-- Standing on the pod roof is close on the flat but too far to pick a lead up.
		if away <= gap + 1 and up <= 8 then
			return true
		end
		if teleportNear(target, gap, facing, ignore) then
			local now = typeof(model) == "Vector3" and model or model:GetPivot().Position
			local upNow = math.abs(root.Position.Y - now.Y)
			local awayNow = (Vector3.new(now.X, 0, now.Z) - Vector3.new(root.Position.X, 0, root.Position.Z)).Magnitude
			if awayNow <= gap + 1 and upNow <= 8 then
				return true
			end
		end
	end
	do
		-- A wall between you and it: go round through the doorway from the start.
		local _, _, character = rootPart()
		local target = typeof(model) == "Vector3" and model or model:GetPivot().Position
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { character, myLot() and myLot():FindFirstChild("Objects") }
		params.RespectCanCollide = true
		local from = root.Position
		local to = Vector3.new(target.X, from.Y, target.Z)
		if (to - from).Magnitude > gap + 1 and Workspace:Raycast(from, to - from, params) then
			openDoorNear(from)
			openDoorNear(target)
			local flatTo, flatFrom = Vector3.new(to.X, 0, to.Z), Vector3.new(from.X, 0, from.Z)
			followPath(flatTo + (flatFrom - flatTo).Unit * gap + Vector3.new(0, from.Y, 0), gap)
		end
	end
	local started = os.clock()
	local best, bestAt = math.huge, os.clock()
	while os.clock() - started < 20 and running() do
		if typeof(model) ~= "Vector3" and not model.Parent then
			return false
		end
		local target = typeof(model) == "Vector3" and model or model:GetPivot().Position
		local me = Vector3.new(root.Position.X, 0, root.Position.Z)
		local there = Vector3.new(target.X, 0, target.Z)
		local dist = (there - me).Magnitude
		local up = math.abs(root.Position.Y - target.Y)
		if dist <= gap + 1 and up <= 8 then
			humanoid:MoveTo(root.Position)
			return true
		end
		if dist <= gap + 1 then
			return false
		end
		if dist < best - 0.5 then
			best, bestAt = dist, os.clock()
		elseif os.clock() - bestAt > 1.5 then
			-- Not getting closer: a wall or a shut door is in the way.
			openDoorNear(root.Position)
			openDoorNear(target)
			local was = root.Position
			followPath(there + (me - there).Unit * gap + Vector3.new(0, root.Position.Y, 0), gap)
			if (root.Position - was).Magnitude < 1 then
				-- Wedged on something: hop off it.
				humanoid.Jump = true
				humanoid:MoveTo(root.Position + (me - there).Unit * -3)
				task.wait(0.5)
			end
			bestAt = os.clock()
			best = math.huge
		end
		local stop = there + (me - there).Unit * gap
		humanoid:MoveTo(Vector3.new(stop.X, root.Position.Y, stop.Z))
		task.wait(0.2)
	end
	return false
end

STATE.walkNear = walkNear

-- Shuts the doors the hub opened on the way (not the cooling doors), once
-- you're clear of the doorway.
local function shutDoors(keep)
	local remote = Net and Net:FindFirstChild("RE/DoorIntent")
	local root = rootPart()
	for door in pairs(table.clone(openedDoors)) do
		openedDoors[door] = nil
		if remote and root and door.Parent and door:GetAttribute("Open") == true and not (keep and keep[door]) then
			walkNear(door, 6)
			pcall(remote.FireServer, remote, door)
			task.wait(0.6)
		end
	end
end
-- Floor spots inside your building around `anchor` (between rMin and rMax
-- studs), within `reach` of every point in `alsoNear`, nearest first and clear
-- ones (nothing standing there) before the rest. Boxes and parts are ignored
-- when finding the floor, so a pile of boxes is never mistaken for it.
local function floorSpots(lot, anchor, size, alsoNear, reach, ignore, rMin, rMax, avoidDoors)
	local root, _, character = rootPart()
	if not root or not lot:FindFirstChild("Building") then
		return {}
	end
	local function flatDist(a, b)
		return (Vector3.new(a.X, 0, a.Z) - Vector3.new(b.X, 0, b.Z)).Magnitude
	end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character, lot:FindFirstChild("Objects"), ignore }
	params.FilterType = Enum.RaycastFilterType.Exclude
	-- The real floor: look straight down past desks, shelves and rugs until a
	-- part called *Floor turns up (Shell.Floor, Shell.UnitFloor).
	local skip = { character, lot:FindFirstChild("Objects"), ignore }
	local groundY
	for _ = 1, 8 do
		params.FilterDescendantsInstances = skip
		local hit = Workspace:Raycast(root.Position + Vector3.new(0, 2, 0), Vector3.new(0, -30, 0), params)
		if not hit then
			break
		end
		if string.find(hit.Instance.Name, "Floor", 1, true) then
			groundY = hit.Position.Y
			break
		end
		table.insert(skip, hit.Instance)
	end
	params.FilterDescendantsInstances = { character, lot:FindFirstChild("Objects"), ignore }
	if not groundY then
		local hit = Workspace:Raycast(root.Position + Vector3.new(0, 2, 0), Vector3.new(0, -30, 0), params)
		if not hit then
			return {}
		end
		groundY = hit.Position.Y
	end
	local doors = {}
	if avoidDoors then
		for _, item in ipairs(lot.Building:GetDescendants()) do
			if item:IsA("Model") and item:GetAttribute("Kind") == "Door" then
				table.insert(doors, item:GetPivot().Position)
			end
		end
	end
	local overlap = OverlapParams.new()
	overlap.FilterType = Enum.RaycastFilterType.Exclude
	local spots = {}
	for radius = rMin or 3, rMax or 9, 1.5 do
		for angle = 0, 345, 15 do
			local point = anchor + Vector3.new(math.cos(math.rad(angle)) * radius, 0, math.sin(math.rad(angle)) * radius)
			local hit = Workspace:Raycast(Vector3.new(point.X, groundY + 4, point.Z), Vector3.new(0, -6, 0), params)
			if hit and hit.Instance:IsDescendantOf(lot.Building) and hit.Normal.Y > 0.9 and math.abs(hit.Position.Y - groundY) < 0.6 then
				local ok = true
				for _, door in ipairs(doors) do
					if flatDist(door, hit.Position) < 7 then
						ok = false
					end
				end
				for _, other in ipairs(alsoNear or {}) do
					if flatDist(other, hit.Position) > reach then
						ok = false
					end
				end
				if ok then
					local cf = CFrame.new(hit.Position + Vector3.new(0, size.Y / 2 + 0.05, 0))
					overlap.FilterDescendantsInstances = { character, ignore, hit.Instance }
					local touching = Workspace:GetPartBoundsInBox(cf, size + Vector3.new(1, -0.2, 1), overlap)
					table.insert(spots, { cf = cf, clear = #touching == 0, dist = flatDist(anchor, hit.Position) })
				end
			end
		end
	end
	table.sort(spots, function(a, b)
		if a.clear ~= b.clear then
			return a.clear
		end
		return a.dist < b.dist
	end)
	return spots
end
-- A clear bit of floor near you for something you're holding.
local function floorSpot(model, wantInside)
	local root = rootPart()
	local lot = myLot()
	if not root or not lot then
		return nil
	end
	local size = model:GetExtentsSize()
	local spots = floorSpots(lot, root.Position, size, nil, nil, model, 2, 8, false)
	if not spots[1] or wantInside then
		-- Out on the delivery pad (not the flat's floor) or the spot by you
		-- wouldn't take it: set it down inside, by the router.
		local inside
		for _, item in ipairs(lot:GetDescendants()) do
			if item:GetAttribute("HostKind") == "Router" then
				inside = item:GetPivot().Position
				break
			end
		end
		inside = inside or lot.Building:GetPivot().Position
		spots = floorSpots(lot, inside, size, nil, nil, model, 3, 16, true)
	end
	return spots[1] and spots[1].cf
end
local function findPart(lot, uid)
	-- Whole items first: that's nearly always it.
	for _, item in ipairs(lot.Objects:GetChildren()) do
		if item:GetAttribute("Uid") == uid then
			return item
		end
	end
	for _, item in ipairs(lot:GetDescendants()) do
		if item:GetAttribute("Uid") == uid then
			return item
		end
	end
	return nil
end
local function loosePart(lot, id)
	for _, item in ipairs(lot.Objects:GetChildren()) do
		if item:GetAttribute("PartId") == id and item:GetAttribute("State") == "Loose" and item:GetAttribute("Kind") ~= "Box" and item:GetAttribute("HostKind") ~= "Machine" then
			return item
		end
	end
	return nil
end
local function closedBox(lot, id)
	for _, item in ipairs(lot.Objects:GetChildren()) do
		if item:GetAttribute("Kind") == "Box" and item:GetAttribute("Contains") == id and item:GetAttribute("Open") ~= true then
			return item
		end
	end
	return nil
end
-- Everything that could be in your hands. A full desert hall has over 50,000 pieces,
-- and going through all of them each time made the game stutter: what you hold is
-- always a whole item or a cable end, never a piece inside a server.
function STATE.holdable(lot)
	local objects, cables = lot:FindFirstChild("Objects"), lot:FindFirstChild("Cables")
	if not objects or not cables or #objects:GetChildren() < 150 then
		return lot:GetDescendants()
	end
	local list = objects:GetChildren()
	for _, cable in ipairs(cables:GetChildren()) do
		table.insert(list, cable)
		table.move(cable:GetChildren(), 1, #cable:GetChildren(), #list + 1, list)
	end
	for _, child in ipairs(lot:GetChildren()) do
		if child ~= objects and child ~= cables then
			table.insert(list, child)
			local inside = child:GetDescendants()
			table.move(inside, 1, #inside, #list + 1, list)
		end
	end
	return list
end
-- Anything still in your hands goes down on the floor.
local function emptyHands(lot)
	for _, item in ipairs(STATE.holdable(lot)) do
		if item:GetAttribute("State") == "Held" and type(item:GetAttribute("Uid")) == "string" then
			local uid = item:GetAttribute("Uid")
			local spot = floorSpot(item)
			if item:GetAttribute("Kind") == "Plug" or item:GetAttribute("Kind") == "Mug" then
				-- A cord end or a mug: stand on the floor, then let go of it.
				local intent = item:GetAttribute("Intent")
				intent = type(intent) == "string" and intent ~= "" and intent or "PowerIntent"
				if spot then
					walkNear(spot.Position, 3)
				end
				invoke(intent, "PutDown", uid, spot)
				task.wait(0.3)
				if item:GetAttribute("State") == "Held" then
					invoke(intent, "Drop", uid)
					task.wait(0.3)
				end
			elseif spot then
				-- The game can still say "Not steady there": try the next spot,
				-- then spots further inside.
				local tries = 0
				for _, inside in ipairs({ false, true }) do
					local options = inside and { floorSpot(item, true) } or { spot }
					for _, cf in ipairs(options) do
						if cf and item:GetAttribute("State") == "Held" and tries < 4 then
							tries += 1
							walkNear(cf.Position, 0.5)
							invoke("PartIntent", "PutDown", uid, cf)
							task.wait(0.5)
						end
					end
				end
			end
		end
	end
end

-- The shop allows a handful of orders in a row, then says "Slow down".
local lastBuy = 0
local function buy(id, amount)
	for _ = 1, 6 do
		local gap = 0.7 - (os.clock() - lastBuy)
		if gap > 0 then
			task.wait(gap)
		end
		lastBuy = os.clock()
		local ok, reply, why = invoke("ShopIntent", "Buy", id, amount or 1, LocalPlayer.UserId)
		if ok == true then
			return true
		end
		-- The warehouse shop caps orders in flight: wait for some to land.
		local full = string.find(tostring(why), "Too many orders", 1, true) ~= nil
		if reply ~= "Busy" and not full then
			return false, tostring(why or reply)
		end
		task.wait(full and 10 or 2.5)
	end
	return false, "The shop is busy"
end

-- Takes the old part out (and sells it) and seats the new one.
local function installStep(lot, machine, step)
	local case = machine.model
	local caseUid = case:GetAttribute("Uid")
	local ok, tree = pcall(HttpService.JSONDecode, HttpService, case:GetAttribute("MachineJson") or "")
	local current
	if ok and type(tree) == "table" then
		for _, slot in ipairs(machineParts(tree)) do
			if slot.path == step.path then
				current = slot
			end
		end
	end
	if current and current.id == step.id then
		return true
	end
	local new = loosePart(lot, step.id)
	if not new then
		return false, "No " .. partName(step.id) .. " to fit"
	end
	if current and current.uid then
		walkNear(case, 4)
		local old = findPart(lot, current.uid)
		local took = invoke("PartIntent", "Take", current.uid)
		task.wait(0.4)
		if not took or not old or old:GetAttribute("State") ~= "Held" then
			return false, "Couldn't take the old " .. partName(current.id) .. " out"
		end
		local spot = floorSpot(old)
		if spot then
			walkNear(spot.Position, 0.5)
		end
		invoke("PartIntent", "PutDown", current.uid, spot)
		task.wait(0.5)
		local sold, value = invoke("ShopIntent", "Sell", current.uid)
		if sold and value ~= false then
			rig.sold += tonumber(value) or 0
		end
		task.wait(0.3)
	end
	local uid = new:GetAttribute("Uid")
	walkNear(new, 3)
	invoke("PartIntent", "Take", uid)
	task.wait(0.4)
	walkNear(case, 4)
	local seated, code, why = invoke("PartIntent", "Seat", uid, caseUid, step.path)
	task.wait(0.8)
	if new:GetAttribute("State") ~= "Seated" then
		emptyHands(lot)
		return false, "Couldn't fit the " .. partName(step.id) .. ": " .. tostring(why or code or seated)
	end
	return true
end

local function recycleBoxes(lot)
	local bin = lot:FindFirstChild("Building") and lot.Building:FindFirstChild("RecycleBin")
	if not bin then
		return
	end
	-- They get stacked: each round takes the top ones.
	for _ = 1, 4 do
		local covered = {}
		for _, item in ipairs(lot.Objects:GetChildren()) do
			local on = item:GetAttribute("On")
			if on then
				covered[on] = true
			end
		end
		local rest, binned = false, 0
		for _, item in ipairs(lot.Objects:GetChildren()) do
			local uid = item:GetAttribute("Uid")
			local leads = item:GetAttribute("PartId") == "Box_LeadBox" and (tonumber(item:GetAttribute("Count")) or 0) > 0
			if item:GetAttribute("Kind") == "Box" and item:GetAttribute("Open") == true and not leads and running() then
				if covered[uid] then
					rest = true
				else
					walkNear(item, 3)
					-- A pallet is too heavy to carry until it's broken into boards.
					if item:GetAttribute("PartId") == "Box_Pallet" then
						local boards
						local watch = lot.Objects.ChildAdded:Connect(function(new)
							boards = boards or new
						end)
						invoke("PartIntent", "Flatten", uid)
						STATE.settle(function()
							return boards ~= nil and boards:GetAttribute("PartId") == "Box_PalletFlat"
						end, 1)
						watch:Disconnect()
						item = boards and boards:GetAttribute("PartId") == "Box_PalletFlat" and boards or nil
						uid = item and item:GetAttribute("Uid")
					end
					if item then
						invoke("PartIntent", "Take", uid)
						STATE.settle(function()
							return item:GetAttribute("State") == "Held"
						end, 0.4)
						-- Not too close: walking right up to the bin climbs onto it.
						walkNear(bin, 5)
						invoke("PartIntent", "Recycle", uid)
						STATE.settle(function()
							return item.Parent == nil
						end, 0.5)
						if item.Parent then
							emptyHands(lot)
						else
							binned += 1
						end
					end
				end
			end
		end
		if not rest or binned == 0 or not running() then
			break
		end
	end
end

local function powerOn(machine)
	local case = machine.model
	if case:GetAttribute("Running") ~= true then
		-- The button only works from close up ("Too far away").
		walkNear(case, 4)
		invoke("PartIntent", "Power", case:GetAttribute("Uid"))
		STATE.settle(function()
			return case:GetAttribute("Running") == true
		end, 1.2)
	end
end

-- How many of a part you have loose, and its unopened boxes. An empty case
-- counts as loose (the game already calls it a machine).
local function countPart(lot, id)
	local loose, boxed = 0, {}
	for _, item in ipairs(lot.Objects:GetChildren()) do
		if item:GetAttribute("Kind") == "Box" then
			if item:GetAttribute("Contains") == id and item:GetAttribute("Open") ~= true then
				table.insert(boxed, item)
			end
		elseif item:GetAttribute("PartId") == id and item:GetAttribute("State") == "Loose" and (item:GetAttribute("HostKind") ~= "Machine" or item:GetAttribute("Need") == "NoBoard") then
			loose += 1
		end
	end
	return loose, boxed
end

-- Buys what you don't own yet. wanted = { [partId] = how many }.
local function buyMissing(lot, wanted, counter)
	for id, need in pairs(wanted) do
		local loose, boxed = countPart(lot, id)
		for _ = 1, need - loose - #boxed do
			local ok, why = buy(id)
			if not ok then
				return false, "Couldn't buy the " .. partName(id) .. ": " .. tostring(why)
			end
			counter.spent = (counter.spent or 0) + (tonumber(partById[id] and partById[id].Price) or 0)
		end
	end
	return true
end

-- Clears what's stacked on something (top first). It can't be picked up or
-- opened with anything on it.
function STATE.clearTop(lot, item, depth)
	depth = depth or 0
	local uid = item:GetAttribute("Uid")
	for _, other in ipairs(lot.Objects:GetChildren()) do
		if depth < 5 and other:GetAttribute("On") == uid and other:GetAttribute("State") == "Loose" and running() then
			STATE.clearTop(lot, other, depth + 1)
			emptyHands(lot)
			walkNear(other, 3)
			invoke("PartIntent", "Take", other:GetAttribute("Uid"))
			STATE.settle(function()
				return other:GetAttribute("State") == "Held"
			end, 0.5)
			-- Away from it, so it isn't put straight back on top.
			local spot = floorSpot(other)
			if spot and other:GetAttribute("State") == "Held" then
				walkNear(spot.Position, 1)
				invoke("PartIntent", "PutDown", other:GetAttribute("Uid"), spot)
				STATE.settle(function()
					return other:GetAttribute("State") ~= "Held"
				end, 0.6)
			end
			emptyHands(lot)
		end
	end
end

-- Waits for the van, then opens as many boxes as each part is needed. A box
-- with something stacked on it gets that moved off first.
local function unpackParts(lot, wanted, counter)
	-- A box in your hands can't be opened: set it down first.
	emptyHands(lot)
	local started = os.clock()
	while os.clock() - started < 150 and running() do
		local waiting = false
		for id, need in pairs(wanted) do
			local loose, boxed = countPart(lot, id)
			if loose + #boxed < need then
				waiting = true
			end
		end
		if not waiting then
			break
		end
		counter.lastText = "Waiting for the delivery"
		task.wait(1)
	end
	for id, need in pairs(wanted) do
		local loose, boxed = countPart(lot, id)
		for index = 1, math.max(0, need - loose) do
			local box = boxed[index]
			if box and running() then
				STATE.clearTop(lot, box)
				walkNear(box, 3)
				invoke("PartIntent", "OpenBox", box:GetAttribute("Uid"))
				task.wait(0.8)
			end
		end
	end
end

local function doUpgrade(plan)
	local lot = myLot()
	-- 1. Buy what you don't own yet, then open what's needed.
	local wanted = {}
	for _, step in ipairs(plan.steps) do
		wanted[step.id] = (wanted[step.id] or 0) + 1
	end
	emptyHands(lot)
	recycleBoxes(lot)
	local bought, why = buyMissing(lot, wanted, rig)
	if not bought then
		return false, why
	end
	unpackParts(lot, wanted, rig)
	-- 3. Swap the parts in: power supply first, then RAM, then the card.
	for _, step in ipairs(plan.steps) do
		rig.lastText = "Fitting the " .. partName(step.id)
		local ok, why = installStep(lot, plan.machine, step)
		if not ok then
			powerOn(plan.machine)
			return false, why
		end
		task.wait(0.5)
	end
	powerOn(plan.machine)
	recycleBoxes(lot)
	return true
end

-- Room, power and sockets -------------------------------------------------------
-- Every watt a PC draws turns into heat. The room sheds some on its own and an
-- open garage or balcony door sheds more; past that the room heats up and the
-- PCs slow down, then shut off. Each wall socket sits on a breaker that trips
-- when its circuit draws too much. So the hub only adds a PC or a part when
-- the room can stay cool and a socket's breaker has the watts to spare.
local Core = {}
for _, name in ipairs({ "Heat", "Premises", "Moving", "Power", "Contractor", "Build", "Architect", "Machines", "Shop" }) do
	local ok, mod = pcall(function()
		return STATE.load(ReplicatedStorage.Balancing.Core[name])
	end)
	elevate()
	Core[name] = ok and type(mod) == "table" and mod or {}
end

local function tierName(d, lot)
	local tier = lot and lot:GetAttribute("Premises")
	if type(tier) ~= "string" and type(d) == "table" and type(d.Premises) == "table" then
		tier = d.Premises.Tier
	end
	return type(tier) == "string" and tier or "Garage"
end
local function tierDef(d, lot)
	local tiers = Core.Premises.Tiers
	return type(tiers) == "table" and type(tiers[tierName(d, lot)]) == "table" and tiers[tierName(d, lot)] or {}
end

local function machineWatts(tree)
	local watts = 0
	for _, slot in ipairs(machineParts(tree)) do
		watts += tonumber(partById[slot.id] and partById[slot.id].Watts) or 0
	end
	return watts
end
local function caseTree(case)
	return STATE.treeOf(case)
end
local function flat(a, b)
	return (Vector3.new(a.X, 0, a.Z) - Vector3.new(b.X, 0, b.Z)).Magnitude
end

local function roomInfo(lot, d)
	local def = tierDef(d, lot)
	local rooms = type(Core.Heat.Rooms) == "table" and Core.Heat.Rooms or {}
	local room = rooms[def.Room or tierName(d, lot)] or {}
	local info = { shed = tonumber(room.Shed) or 0, open = 0, all = 0, doors = {}, watts = 0 }
	for _, entry in ipairs(type(def.Cooling) == "table" and def.Cooling or {}) do
		local cooling = type(Core.Heat.Cooling) == "table" and Core.Heat.Cooling[entry.Cooling]
		local removes = cooling and tonumber(cooling.Removes) or 0
		local door = entry.Door and lot.Building:FindFirstChild(entry.Door, true)
		if door then
			info.all += removes
			table.insert(info.doors, door)
			if door:GetAttribute("Open") == true then
				info.open += removes
			end
		end
	end
	-- Every PC counts, on or off: a PC that's off now will be on later.
	-- A liquid server sends most of its heat down the coolant loop, not into the room.
	local loopShare = type(Core.Heat.Loop) == "table" and tonumber(Core.Heat.Loop.Share) or 0.9
	for _, machine in ipairs(machines(lot)) do
		local caseDef = partById[machine.tree.Case.Id]
		info.watts += machineWatts(machine.tree) * (caseDef and caseDef.Liquid == true and 1 - loopShare or 1)
	end
	-- A room AC plugged in on its pad cools the room, and its own draw heats it.
	local ac = type(Core.Heat.Cooling) == "table" and Core.Heat.Cooling.RoomAC or {}
	for _, folder in ipairs({ lot:FindFirstChild("Cables"), lot:FindFirstChild("Objects") }) do
		for _, item in ipairs(folder and folder:GetChildren() or {}) do
			local plug = item:GetAttribute("Kind") == "RoomAC" and item:FindFirstChild("EndA", true)
			if plug and plug:GetAttribute("State") == "Plugged" then
				info.all += tonumber(ac.Removes) or 30000
				info.watts += tonumber(ac.Draws) or 9000
			end
		end
	end
	info.cap = info.shed + info.all
	-- A roof chiller raises the live cooling. The parts list does not, so trust
	-- the thermometer when the building is ahead of it. Same for the heat it
	-- is actually holding, so a new server is not added into an overheat.
	local thermo = lot.Building:FindFirstChild("Thermometer", true)
	if thermo then
		local cool = tonumber(thermo:GetAttribute("CoolWatts"))
		local heat = tonumber(thermo:GetAttribute("HeatWatts"))
		if cool and cool > info.cap then
			info.cap = cool
		end
		if heat and heat > info.watts then
			info.watts = heat
		end
	end
	return info
end

-- The building's main feed. Room heat is a different number: liquid servers
-- send most of their heat down the coolant loops, so the room can sit at a
-- few hundred kW while the feed is pulling several MW.
local function siteFeed(lot)
	local panel = lot.Building and lot.Building:FindFirstChild("Panel")
	if not panel then
		return nil
	end
	local best
	for index = 1, 40 do
		local kind = panel:GetAttribute("Breaker" .. index .. "Type")
		local label = tostring(panel:GetAttribute("Breaker" .. index .. "Label") or "")
		local cap = tonumber(panel:GetAttribute("Breaker" .. index .. "Capacity"))
		local isFeed = type(kind) == "string" and string.sub(kind, 1, 8) == "SiteFeed"
		if cap and cap > 0 and (isFeed or string.sub(label, 1, 4) == "Main") then
			local watts = tonumber(panel:GetAttribute("Breaker" .. index .. "Watts")) or 0
			if not best or cap > best.cap then
				best = { watts = watts, cap = cap }
			end
		end
	end
	return best
end

-- Ports in use, as "Host/port" ("Outlet1/2", "Router/8", "p123/Power").
local function usedPorts(lot)
	local used = {}
	for _, plug in ipairs(cordEnds(lot)) do
		local port = plug:GetAttribute("Port")
		if plug:GetAttribute("State") == "Plugged" and type(port) == "string" then
			used[port] = true
		end
	end
	return used
end

local function outletsOf(lot)
	local list = {}
	local folder = lot.Building:FindFirstChild("Outlets")
	for _, outlet in ipairs(folder and folder:GetChildren() or {}) do
		if outlet:GetAttribute("HostKind") == "Outlet" then
			table.insert(list, outlet)
		end
	end
	return list
end

local function routerOf(lot, d)
	local def = tierDef(d, lot)
	local router = lot.Building:FindFirstChild(def.Router or "Router")
	if router and router:GetAttribute("HostKind") == "Router" then
		return router
	end
	for _, item in ipairs(lot.Building:GetDescendants()) do
		if item:GetAttribute("HostKind") == "Router" then
			return item
		end
	end
	return nil
end

-- Which circuit each socket is on. A drop splitter plugged into a rack drop
-- counts as that drop's circuit.
local function outletCircuitMap(lot)
	local map = {}
	for _, outlet in ipairs(outletsOf(lot)) do
		map[outlet.Name] = tonumber(outlet:GetAttribute("Circuit"))
	end
	for _, cable in ipairs(lot.Cables:GetChildren()) do
		if cable:GetAttribute("HostKind") == "DropSplitter" then
			local plug = cable:FindFirstChild("EndA", true)
			local port = plug and plug:GetAttribute("State") == "Plugged" and plug:GetAttribute("Port")
			local host = type(port) == "string" and string.match(port, "^([^/]+)/")
			if host and map[host] then
				map[cable.Name] = map[host]
			end
		end
	end
	return map
end

-- What plug a socket takes: "Power" for a normal wall socket.
local function outletType(lot, name)
	local tiers = Core.Premises and type(Core.Premises.Tiers) == "table" and Core.Premises.Tiers or {}
	local def = tiers[lot:GetAttribute("Premises") or ""]
	local entry = def and type(def.OutletTypes) == "table" and def.OutletTypes[name]
	return type(entry) == "table" and entry.Type or "Power"
end

-- Watts on each circuit: the panel's own reading, or the PCs plugged into it
-- (on or off), whichever is more.
local function circuitLoads(lot)
	local outletCircuit = outletCircuitMap(lot)
	local byUid = {}
	for _, machine in ipairs(machines(lot)) do
		byUid[machine.model:GetAttribute("Uid")] = machineWatts(machine.tree)
	end
	local loads = {}
	for _, cable in ipairs(lot.Cables:GetChildren()) do
		local a, b = cable:FindFirstChild("EndA"), cable:FindFirstChild("EndB")
		local pa, pb = a and a:GetAttribute("Port"), b and b:GetAttribute("Port")
		if type(pa) == "string" and type(pb) == "string" and a:GetAttribute("State") == "Plugged" and b:GetAttribute("State") == "Plugged" then
			for _, pair in ipairs({ { pa, pb }, { pb, pa } }) do
				local host = string.match(pair[1], "^([^/]+)/")
				local uid = string.match(pair[2], "^([^/]+)/Power$")
				local circuit = host and outletCircuit[host]
				if circuit and uid and byUid[uid] then
					loads[circuit] = (loads[circuit] or 0) + byUid[uid]
				end
			end
		end
	end
	local panel = lot.Building:FindFirstChild("Panel")
	for circuit = 1, 12 do
		local watts = panel and tonumber(panel:GetAttribute("Breaker" .. circuit .. "Watts"))
		if watts and watts > (loads[circuit] or 0) then
			loads[circuit] = watts
		end
	end
	return loads
end

-- What a breaker can carry for good: running over 80% of it for five
-- minutes trips it as well, so the hub stays under that.
local function breakerCapacity(lot, circuit)
	local panel = lot.Building:FindFirstChild("Panel")
	local capacity = panel and tonumber(panel:GetAttribute("Breaker" .. circuit .. "Capacity")) or 1800
	local breaker = Core.Power and type(Core.Power.Breaker) == "table" and Core.Power.Breaker or {}
	return capacity * (tonumber(breaker.WarnFraction) or 0.8) - 10
end

-- The circuit a PC's power lead goes to, or nil.
local function circuitOf(lot, uid)
	local outletCircuit = outletCircuitMap(lot)
	for _, cable in ipairs(lot.Cables:GetChildren()) do
		local a, b = cable:FindFirstChild("EndA"), cable:FindFirstChild("EndB")
		local pa, pb = a and a:GetAttribute("Port"), b and b:GetAttribute("Port")
		if pa == uid .. "/Power" and type(pb) == "string" then
			return outletCircuit[string.match(pb, "^([^/]+)/") or ""]
		elseif pb == uid .. "/Power" and type(pa) == "string" then
			return outletCircuit[string.match(pa, "^([^/]+)/") or ""]
		end
	end
	return nil
end

-- A free wall socket whose breaker can take `watts` more, nearest to `near`
-- (or with the most watts to spare).
local function freeOutlet(lot, d, watts, near, avoidCircuit)
	local def = tierDef(d, lot)
	local router = routerOf(lot, d)
	local routerAt = router and router:GetPivot().Position
	local used = usedPorts(lot)
	local loads = circuitLoads(lot)
	local panel = lot.Building:FindFirstChild("Panel")
	local circuitType = {}
	for _, circuit in ipairs(type(def.Circuits) == "table" and def.Circuits or {}) do
		circuitType[circuit.Id] = circuit.Type
	end
	local best
	local sockets = outletsOf(lot)
	local circuits = outletCircuitMap(lot)
	-- A drop splitter plugged into a rack drop is four normal sockets on that drop.
	for _, cable in ipairs(lot.Cables:GetChildren()) do
		if cable:GetAttribute("HostKind") == "DropSplitter" then
			local plug = cable:FindFirstChild("EndA", true)
			if plug and plug:GetAttribute("State") == "Plugged" and circuits[cable.Name] then
				table.insert(sockets, cable)
			end
		end
	end
	for _, outlet in ipairs(sockets) do
		local circuit = tonumber(outlet:GetAttribute("Circuit")) or circuits[outlet.Name]
		local title = tostring(outlet:GetAttribute("Title") or "") .. outlet.Name
		local ports = outlet:GetAttribute("HostKind") == "DropSplitter" and 4 or tonumber(def.OutletPorts) or 2
		if circuit and circuit ~= avoidCircuit and circuitType[circuit] ~= "Dryer" and not string.find(title, "Dryer", 1, true) and outletType(lot, outlet.Name) == "Power" and panel and panel:GetAttribute("Breaker" .. circuit .. "On") ~= false then
			local left = breakerCapacity(lot, circuit) - (loads[circuit] or 0)
			if left >= watts then
				for port = 1, ports do
					if not used[outlet.Name .. "/" .. port] then
						local at = outlet:GetPivot().Position
						local toRouter = routerAt and (at - routerAt).Magnitude or 0
						-- Two 24-stud leads have to meet. Farther than that, the PC cannot be plugged into both.
						if toRouter > 45 then
							break
						end
						local score = near and -(flat(at, near) + toRouter) or (left - toRouter * 10)
						if not best or score > best.score then
							best = { outlet = outlet, port = tostring(port), circuit = circuit, left = left, score = score }
						end
						break
					end
				end
			end
		end
	end
	return best
end
local function freeRouterPort(lot, d)
	local router = routerOf(lot, d)
	if not router then
		return nil
	end
	local used = usedPorts(lot)
	for port = 1, tonumber(tierDef(d, lot).RouterPorts) or 8 do
		if not used[router.Name .. "/" .. port] then
			return router, tostring(port)
		end
	end
	return nil
end

-- The garage door (balcony door, dock door) is how the room sheds the extra
-- heat, and it's how you see out of the place. Open it whenever it's shut,
-- not only after the room is already overheating.
local function coolRoom(lot, room)
	local remote = Net and Net:FindFirstChild("RE/DoorIntent")
	for _, door in ipairs(room.doors) do
		if door:GetAttribute("Open") ~= true and remote then
			walkNear(door, 6)
			pcall(remote.FireServer, remote, door)
			task.wait(2)
			if door:GetAttribute("Open") == true then
				noteActivity("Opened the " .. tostring(door:GetAttribute("Title") or door.Name))
			end
		end
	end
end

-- The building's own PC spots (Apartment RigShelves.Spots, and the same
-- idea anywhere else). Lower shelf first, then along the row.
function STATE.shelfSpots(lot)
	local list = {}
	local building = lot and lot:FindFirstChild("Building")
	if not building then
		return list
	end
	for _, item in ipairs(building:GetDescendants()) do
		if item:IsA("Attachment") and string.match(item.Name, "^Spot%d+$") then
			table.insert(list, item)
		end
	end
	table.sort(list, function(a, b)
		local ap, bp = a.WorldPosition, b.WorldPosition
		if math.abs(ap.Y - bp.Y) > 0.5 then
			return ap.Y < bp.Y
		end
		if math.abs(ap.Z - bp.Z) > 0.2 then
			return ap.Z < bp.Z
		end
		return ap.X < bp.X
	end)
	return list
end
function STATE.spotFree(lot, spot, ignore)
	local at = spot.WorldPosition
	for _, item in ipairs(lot.Objects:GetChildren()) do
		if item ~= ignore and item:GetAttribute("HostKind") == "Machine" and item:GetAttribute("State") == "Loose" then
			local p = item:GetPivot().Position
			if flat(p, at) < 1.8 and math.abs(p.Y - at.Y) < 4 then
				return false
			end
		end
	end
	return true
end
function STATE.onShelf(lot, case)
	local p = case:GetPivot().Position
	for _, spot in ipairs(STATE.shelfSpots(lot)) do
		local at = spot.WorldPosition
		if flat(p, at) < 1.8 and math.abs(p.Y - at.Y) < 4 then
			return true
		end
	end
	return false
end

-- Placing a PC --------------------------------------------------------------
-- On the shelves when the building has marked spots, in reach of the socket
-- and the router. Otherwise a clear bit of floor by the socket.
local function carryCase(lot, case, outlet, router)
	local uid = case:GetAttribute("Uid")
	walkNear(outlet, 3)
	local size = case:GetExtentsSize()
	local reach = 22.5
	local outletAt = outlet:GetPivot().Position
	local routerAt = router and router:GetPivot().Position or outletAt
	local function inReach(at)
		return (at - outletAt).Magnitude <= reach and (at - routerAt).Magnitude <= reach
	end
	local shelf = {}
	for _, spot in ipairs(STATE.shelfSpots(lot)) do
		local at = spot.WorldPosition
		if inReach(at) and STATE.spotFree(lot, spot, case) then
			table.insert(shelf, spot.WorldCFrame + Vector3.new(0, size.Y / 2, 0))
		end
	end
	local spots = {}
	for _, spot in ipairs(floorSpots(lot, outletAt, size, { outletAt, routerAt }, reach, case, 3, 22, true)) do
		if inReach(spot.cf.Position) then
			table.insert(spots, spot)
		end
	end
	if #shelf == 0 and #spots == 0 then
		return false, "No room on the floor by the socket"
	end
	STATE.clearTop(lot, case)
	walkNear(case, 3)
	invoke("PartIntent", "Take", uid)
	task.wait(0.5)
	if case:GetAttribute("State") ~= "Held" then
		return false, "Couldn't pick the case up"
	end
	local function setDown(cf)
		walkNear(cf.Position, 2.5)
		invoke("PartIntent", "PutDown", uid, cf)
		task.wait(0.6)
		return case:GetAttribute("State") ~= "Held"
	end
	for _, cf in ipairs(shelf) do
		if setDown(cf) then
			return true
		end
	end
	for index = 1, math.min(#spots, 10) do
		if setDown(spots[index].cf) then
			return true
		end
	end
	emptyHands(lot)
	return false, "Couldn't find a clear spot by the socket"
end

-- Cables ----------------------------------------------------------------------
local function looseLead(lot, portType, length)
	local best
	-- A lead that fell out of the flat (off the balcony) can't be reached.
	local router
	for _, item in ipairs(lot.Building:GetDescendants()) do
		if item:GetAttribute("HostKind") == "Router" then
			router = item
			break
		end
	end
	local lowest = router and router:GetPivot().Position.Y - 8 or -math.huge
	for _, cable in ipairs(lot.Cables:GetChildren()) do
		local a, b = cable:FindFirstChild("EndA"), cable:FindFirstChild("EndB")
		local size = tonumber(cable:GetAttribute("Length")) or 0
		if cable:GetAttribute("PortType") == portType and cable:GetAttribute("Fixed") ~= true and size >= length and a and b and a:GetAttribute("State") == "Loose" and b:GetAttribute("State") == "Loose" and a:GetPivot().Position.Y > lowest and b:GetPivot().Position.Y > lowest then
			if not best or size < best.size then
				best = { cable = cable, size = size }
			end
		end
	end
	return best and best.cable
end

local function getLead(lot, portType, length, counter)
	local cable = looseLead(lot, portType, length)
	if cable then
		return cable
	end
	local id = portType == "Power" and "PowerLeadLong" or "NetLeadLong"
	local ok, why = buy(id)
	if not ok then
		return nil, "Couldn't buy a lead: " .. tostring(why)
	end
	counter.spent = (counter.spent or 0) + (portType == "Power" and 18 or 14)
	local started = os.clock()
	while os.clock() - started < 120 and running() do
		cable = looseLead(lot, portType, length)
		if cable then
			return cable
		end
		counter.lastText = "Waiting for the lead to arrive"
		task.wait(1)
	end
	return nil, "The lead didn't arrive"
end

-- Plugs end A into the wall/router and end B into the PC.
local function plugLead(lot, cable, host, port, case, casePort)
	local a, b = cable:FindFirstChild("EndA"), cable:FindFirstChild("EndB")
	local intent = a:GetAttribute("Intent")
	intent = type(intent) == "string" and intent ~= "" and intent or "PowerIntent"
	emptyHands(lot)
	walkNear(a, 3)
	invoke(intent, "Take", a:GetAttribute("Uid"))
	task.wait(0.4)
	walkNear(host, 3)
	local _, code, why = invoke(intent, "Plug", a:GetAttribute("Uid"), host, port)
	task.wait(0.5)
	if a:GetAttribute("State") ~= "Plugged" then
		emptyHands(lot)
		return false, tostring(why or code)
	end
	-- Plugging one end hands you the other.
	if b:GetAttribute("State") ~= "Held" then
		walkNear(b, 3)
		invoke(intent, "Take", b:GetAttribute("Uid"))
		task.wait(0.4)
	end
	walkNear(case, 3)
	_, code, why = invoke(intent, "Plug", b:GetAttribute("Uid"), case, casePort)
	task.wait(0.5)
	if b:GetAttribute("State") ~= "Plugged" then
		emptyHands(lot)
		walkNear(a, 3)
		invoke(intent, "Unplug", a:GetAttribute("Uid"))
		task.wait(0.4)
		emptyHands(lot)
		return false, tostring(why or code)
	end
	return true
end

-- A lead left in the wall or router with nothing on its other end (moving a
-- PC pulls it out of the PC only) still takes up that port: pull it out.
local function tidyLeads(lot)
	for _, cable in ipairs(lot.Cables:GetChildren()) do
		local a, b = cable:FindFirstChild("EndA"), cable:FindFirstChild("EndB")
		if a and b then
			for _, pair in ipairs({ { a, b }, { b, a } }) do
				local plugged, other = pair[1], pair[2]
				if plugged:GetAttribute("State") == "Plugged" and other:GetAttribute("State") == "Loose" then
					local intent = plugged:GetAttribute("Intent")
					intent = type(intent) == "string" and intent ~= "" and intent or "PowerIntent"
					walkNear(plugged, 3)
					invoke(intent, "Unplug", plugged:GetAttribute("Uid"))
					task.wait(0.5)
					emptyHands(lot)
				end
			end
		end
	end
end

-- Plugs a PC into power (a socket with watts to spare) and the router.
local function wirePC(lot, d, case, counter, avoidCircuit)
	tidyLeads(lot)
	local uid = case:GetAttribute("Uid")
	local tree = caseTree(case)
	local watts = tree and machineWatts(tree) or 600
	local used = usedPorts(lot)
	local function leadLength(dist)
		local want = dist + 4
		if want > 24 then
			want = 24
		end
		return want
	end
	if not used[uid .. "/Power"] then
		local slot = freeOutlet(lot, d, watts, case:GetPivot().Position, avoidCircuit)
		if not slot then
			return false, "No wall socket with power to spare"
		end
		local router = routerOf(lot, d)
		if (case:GetPivot().Position - slot.outlet:GetPivot().Position).Magnitude > 22.5 or (router and (case:GetPivot().Position - router:GetPivot().Position).Magnitude > 22.5) then
			counter.lastText = "Moving the PC next to a socket"
			local moved, why = carryCase(lot, case, slot.outlet, router)
			if not moved then
				return false, why
			end
		end
		local lead, why = getLead(lot, "Power", leadLength((case:GetPivot().Position - slot.outlet:GetPivot().Position).Magnitude), counter)
		if not lead then
			return false, why
		end
		counter.lastText = "Plugging the PC into the wall"
		local ok, err = plugLead(lot, lead, slot.outlet, slot.port, case, "Power")
		if not ok then
			tidyLeads(lot)
			counter.lastText = "Moving the PC to a clearer spot by the socket"
			local moved = carryCase(lot, case, slot.outlet, router)
			if moved then
				local again
				again, err = getLead(lot, "Power", leadLength((case:GetPivot().Position - slot.outlet:GetPivot().Position).Magnitude), counter)
				if again then
					ok, err = plugLead(lot, again, slot.outlet, slot.port, case, "Power")
				end
			end
		end
		if not ok then
			return false, "Couldn't plug it into the wall: " .. tostring(err)
		end
	end
	if not usedPorts(lot)[uid .. "/Net"] then
		local host, port = freeRouterPort(lot, d)
		if not host and STATE.rackNet then
			host, port = STATE.rackNet(lot)
		end
		if not host then
			return false, "The router is full"
		end
		local lead, why = getLead(lot, "Net", leadLength((case:GetPivot().Position - host:GetPivot().Position).Magnitude), counter)
		if not lead then
			return false, why
		end
		counter.lastText = "Plugging the PC into " .. host.Name
		local ok, err = plugLead(lot, lead, host, port, case, "Net")
		if not ok then
			return false, "Couldn't plug it into the network: " .. err
		end
	end
	return true
end

-- New PCs ---------------------------------------------------------------------
-- The hub builds the strongest PC you can use here: the best card, enough RAM
-- for it, a board with room for a second card later (Auto Upgrade Rig fills
-- it when the room and breaker allow), and the cheapest of everything else.
local build = { busy = false, built = 0, spent = 0, lastText = "", planText = "", full = false }
-- How many of something the van is bringing.
-- A lead of this kind lying about with both ends free.
function build.spareLead(lot, id)
	for _, cable in ipairs(lot.Cables:GetChildren()) do
		local a, b = cable:FindFirstChild("EndA"), cable:FindFirstChild("EndB")
		if cable:GetAttribute("CableId") == id and a and b and a:GetAttribute("State") ~= "Plugged" and b:GetAttribute("State") ~= "Plugged" then
			return cable
		end
	end
	return nil
end
function build.pending(id)
	local d = data()
	local count = 0
	for _, order in pairs(d and d.Economy and type(d.Economy.Orders) == "table" and d.Economy.Orders or {}) do
		-- Orders wait at the place you bought them for, so only count the ones coming here.
		local here = type(order) ~= "table" or order.Site == nil or order.Site == (LocalPlayer:GetAttribute("SiteLive") or "Street")
		if type(order) == "table" and order.Id == id and here then
			count += tonumber(order.Count) or 1
		end
	end
	return count
end

-- A box of leads with some left in it, and how many there are in all the boxes.
function build.leadBox(lot, id)
	local best, count = nil, 0
	for _, item in ipairs(lot.Objects:GetChildren()) do
		local left = tonumber(item:GetAttribute("Count")) or 0
		if item:GetAttribute("PartId") == "Box_LeadBox" and item:GetAttribute("Contains") == id and left > 0 then
			best = best or item
			count += left
		end
	end
	return best, count
end

-- A server chassis (air or liquid cooled), not a floor PC.
function build.isServer(model)
	local def = partById[model:GetAttribute("PartId")]
	return def ~= nil and def.Kind == "Case" and def.Form == "Server"
end

local function cheapest(kind, d, have, filter)
	local best
	for _, part in pairs(partById) do
		if part.Kind == kind and part.Form == nil and canUse(part, d) and (canBuy(part, d) or (have[part.Id] or 0) > 0) and (not filter or filter(part)) then
			local cost = (have[part.Id] or 0) > 0 and 0 or (tonumber(part.Price) or math.huge)
			if not best or cost < best.cost then
				best = { part = part, cost = cost }
			end
		end
	end
	return best and best.part
end

local function socketsOf(part, kind)
	local list = {}
	for _, socket in ipairs(type(part.Sockets) == "table" and part.Sockets or {}) do
		if socket.Kind == kind and socket.Form == nil then
			table.insert(list, socket.Id)
		end
	end
	return list
end

local function designPC(d, have, budget)
	local function one(gpu, cheapBoard)
	local pool = table.clone(have)
	local function pick(kind)
		local part = cheapest(kind, d, pool)
		if part and (pool[part.Id] or 0) > 0 then
			pool[part.Id] -= 1
		end
		return part
	end
	local case = cheapest("Case", d, have, function(part)
		return #socketsOf(part, "Motherboard") > 0
	end)
	local board
	for _, part in pairs(partById) do
		if part.Kind == "Motherboard" and part.Form == nil and canUse(part, d) and (canBuy(part, d) or (have[part.Id] or 0) > 0) and #socketsOf(part, "Gpu") > 0 and #socketsOf(part, "Ram") > 0 then
			local owned = (have[part.Id] or 0) > 0
			local price = owned and 0 or (tonumber(part.Price) or math.huge)
			local oldPrice = board and ((have[board.Id] or 0) > 0 and 0 or (tonumber(board.Price) or math.huge)) or math.huge
			if cheapBoard then
				if not board or price < oldPrice then
					board = part
				end
			else
				local gpus, oldGpus = #socketsOf(part, "Gpu"), board and #socketsOf(board, "Gpu") or 0
				if not board or gpus > oldGpus or (gpus == oldGpus and price < oldPrice) then
					board = part
				end
			end
		end
	end
	if not gpu or not case or not board then
		return nil
	end
	local steps = { { path = "Board", id = board.Id } }
	local watts = (tonumber(board.Watts) or 0) + (tonumber(gpu.Watts) or 0)
	for _, kind in ipairs({ "Cpu", "Cooler" }) do
		for _, socket in ipairs(socketsOf(board, kind)) do
			local part = pick(kind)
			if not part then
				return nil
			end
			table.insert(steps, { path = "Board/" .. socket, id = part.Id })
			watts += tonumber(part.Watts) or 0
		end
	end
	-- RAM: one stick type that covers the card.
	local ramSockets = socketsOf(board, "Ram")
	local need = tonumber(gpu.RamNeedGB) or 0
	-- Sticks you own are free; each slot used is worth ~$30 (it's room
	-- for a second card's RAM later).
	local ram
	for _, stick in pairs(partById) do
		if stick.Kind == "Ram" and stick.Form == nil and canUse(stick, d) and (canBuy(stick, d) or (pool[stick.Id] or 0) > 0) and (tonumber(stick.RamGB) or 0) > 0 then
			local count = math.max(1, math.ceil(need / stick.RamGB))
			local cost = math.max(0, count - (pool[stick.Id] or 0)) * (tonumber(stick.Price) or math.huge) + count * 30
			if count <= #ramSockets and (not ram or cost < ram.cost) then
				ram = { stick = stick, count = count, cost = cost }
			end
		end
	end
	if not ram then
		return nil
	end
	for index = 1, ram.count do
		table.insert(steps, { path = "Board/" .. ramSockets[index], id = ram.stick.Id })
		watts += tonumber(ram.stick.Watts) or 0
	end
	table.insert(steps, { path = "Board/" .. socketsOf(board, "Gpu")[1], id = gpu.Id })
	local drive = socketsOf(case, "Storage")[1]
	if drive then
		local part = pick("Storage")
		if part then
			table.insert(steps, { path = drive, id = part.Id })
			watts += tonumber(part.Watts) or 0
		end
	end
	-- Fans that cool what it draws, else the game halves its compute.
	local fanSockets = socketsOf(case, "Fan")
	if #fanSockets > 0 then
		local fanType
		for _, fan in pairs(partById) do
			if fan.Kind == "Fan" and fan.Form == nil and canUse(fan, d) and (canBuy(fan, d) or (pool[fan.Id] or 0) > 0) then
				local air = #fanSockets * (tonumber(fan.Airflow) or 0)
				local draw = watts + #fanSockets * (tonumber(fan.Watts) or 0)
				if air >= draw then
					local cost = math.max(0, #fanSockets - (pool[fan.Id] or 0)) * (tonumber(fan.Price) or math.huge)
					if not fanType or cost < fanType.cost then
						fanType = { part = fan, cost = cost }
					end
				end
			end
		end
		for _, socket in ipairs(fanSockets) do
			local part = fanType and fanType.part or pick("Fan")
			if fanType and part and (pool[part.Id] or 0) > 0 then
				pool[part.Id] -= 1
			end
			if part then
				table.insert(steps, { path = socket, id = part.Id })
				watts += tonumber(part.Watts) or 0
			end
		end
	end
	local psu = cheapest("Psu", d, have, function(part)
		return (tonumber(part.CapacityWatts) or 0) >= watts
	end)
	if not psu then
		return nil
	end
	table.insert(steps, { path = socketsOf(case, "Psu")[1] or "Psu", id = psu.Id })
	-- What it costs (parts you own are free) plus two long leads.
	local spare = table.clone(have)
	local cost = 32
	for _, step in ipairs(steps) do
		if (spare[step.id] or 0) > 0 then
			spare[step.id] -= 1
		else
			cost += tonumber(partById[step.id].Price) or 0
		end
	end
	if (spare[case.Id] or 0) <= 0 then
		cost += tonumber(case.Price) or 0
	end
	return { case = case, gpu = gpu, steps = steps, watts = watts, cost = cost, tf = tonumber(gpu.Compute) or 0 }
	end
	local cards = {}
	for _, part in pairs(partById) do
		if part.Kind == "Gpu" and part.Form == nil and (tonumber(part.Compute) or 0) > 1 and canUse(part, d) and (canBuy(part, d) or (have[part.Id] or 0) > 0) then
			table.insert(cards, part)
		end
	end
	table.sort(cards, function(a, b)
		return (tonumber(a.Compute) or 0) > (tonumber(b.Compute) or 0)
	end)
	if budget == nil then
		return cards[1] and one(cards[1], false) or nil
	end
	local dream = cards[1] and one(cards[1], false) or nil
	if dream and dream.cost <= budget then
		return dream
	end
	local fit, cheap
	for _, card in ipairs(cards) do
		local spec = one(card, true)
		if spec then
			if not cheap or spec.cost < cheap.cost then
				cheap = spec
			end
			if spec.cost <= budget and (not fit or spec.tf > fit.tf or (spec.tf == fit.tf and spec.cost < fit.cost)) then
				fit = spec
			end
		end
	end
	return fit or cheap
end

local function describePC(spec)
	return string.format("%s PC (%d TF, %d W) for $%s", partName(spec.gpu.Id), spec.tf, spec.watts, shortNumber(spec.cost))
end

-- A case on your lot that's missing parts or cables (a build that got cut off).
local function unfinishedCase(lot)
	-- One with parts in first, then an empty case.
	local empty
	for _, item in ipairs(lot.Objects:GetChildren()) do
		local need = item:GetAttribute("Need")
		local tree = caseTree(item)
		local built = tree and machineTF(tree) > 0 and (need == "NoPower" or need == "NoNetwork")
		local server = partById[item:GetAttribute("PartId")] and partById[item:GetAttribute("PartId")].Form == "Server"
		if item:GetAttribute("HostKind") == "Machine" and item:GetAttribute("State") == "Loose" and type(need) == "string" and need ~= "" and not built and not server then
			if need ~= "NoBoard" then
				return item
			end
			empty = empty or item
		end
	end
	return empty
end

local function buildPC(lot, d, spec, slot)
	build.mine = build.mine or {}
	-- 1. The parts (and the case) you don't have yet.
	local case = unfinishedCase(lot)
	local filled = {}
	if case then
		for _, part in ipairs(machineParts(caseTree(case) or { Case = {} })) do
			filled[part.path] = true
		end
	end
	local wanted = {}
	for _, step in ipairs(spec.steps) do
		if not filled[step.path] then
			wanted[step.id] = (wanted[step.id] or 0) + 1
		end
	end
	if not case then
		wanted[spec.case.Id] = (wanted[spec.case.Id] or 0) + 1
	end
	build.lastText = "Tidying up the empty boxes"
	emptyHands(lot)
	recycleBoxes(lot)
	build.lastText = "Buying the parts: " .. describePC(spec)
	local bought, why = buyMissing(lot, wanted, build)
	if not bought then
		return false, why
	end
	unpackParts(lot, wanted, build)
	case = case or unfinishedCase(lot)
	if not case then
		return false, "The case didn't arrive"
	end
	local uid = case:GetAttribute("Uid")
	build.mine[uid] = true
	-- 2. Set the case down by the socket.
	local router = routerOf(lot, d)
	if flat(case:GetPivot().Position, slot.outlet:GetPivot().Position) > 8 then
		build.lastText = "Carrying the case over to the socket"
		local placed, err = carryCase(lot, case, slot.outlet, router)
		if not placed then
			return false, err
		end
	end
	-- 3. Board first, then everything that goes on it, then the rest.
	local machine = { model = case }
	-- The game wants the board in, then the CPU before its cooler.
	local order = { Motherboard = 1, Cpu = 2, Cooler = 3, Ram = 4, Gpu = 5, Psu = 6, Storage = 7, Fan = 8 }
	local steps = table.clone(spec.steps)
	for index, step in ipairs(steps) do
		step.rank = (order[partById[step.id] and partById[step.id].Kind or ""] or 9) * 100 + index
	end
	table.sort(steps, function(a, b)
		return a.rank < b.rank
	end)
	for _, step in ipairs(steps) do
		local tree = caseTree(case)
		local done = false
		for _, part in ipairs(tree and machineParts(tree) or {}) do
			if part.path == step.path then
				done = true
			end
		end
		if not done then
			build.lastText = "Fitting the " .. partName(step.id)
			local ok, err = installStep(lot, machine, step)
			if not ok then
				return false, err
			end
		end
	end
	-- 4. Power and network, then switch it on.
	local wired, err = wirePC(lot, d, case, build)
	if not wired then
		return false, err
	end
	powerOn(machine)
	recycleBoxes(lot)
	return case:GetAttribute("Running") == true, "It didn't switch on"
end

-- Moving ------------------------------------------------------------------------
-- The apartment ($25K) sheds 2.5x the garage's heat (5,000 W with the balcony
-- door open), has five circuits, and unlocks the Workstation card: 110 TF on
-- 300 W, against the Flagship's 40 TF on 450 W. Once the garage can't fit
-- another PC or part, the hub saves up and moves. Moving day keeps every PC
-- built but unplugs every cable, so the hub plugs them all back in.
local move = { lastText = "", planText = "", rewire = false, moved = false, spent = 0 }

-- Pulls a PC's power lead out of the wall and the PC.
local function unplugPower(lot, uid)
	for _, cable in ipairs(lot.Cables:GetChildren()) do
		local a, b = cable:FindFirstChild("EndA"), cable:FindFirstChild("EndB")
		local atPC = (a and a:GetAttribute("Port") == uid .. "/Power" and a) or (b and b:GetAttribute("Port") == uid .. "/Power" and b)
		if atPC then
			local atWall = atPC == a and b or a
			for _, plug in ipairs({ atWall, atPC }) do
				if plug and plug:GetAttribute("State") == "Plugged" then
					local intent = plug:GetAttribute("Intent")
					intent = type(intent) == "string" and intent ~= "" and intent or "PowerIntent"
					walkNear(plug, 3)
					invoke(intent, "Unplug", plug:GetAttribute("Uid"))
					task.wait(0.5)
					emptyHands(lot)
				end
			end
		end
	end
end

-- No breaker has `watts` to spare, but shuffling one smaller PC onto
-- another breaker would free enough on its own: do that.
local function makeRoom(lot, d, watts)
	local loads = circuitLoads(lot)
	local panel = lot.Building:FindFirstChild("Panel")
	local best
	for _, machine in ipairs(machines(lot)) do
		local uid = machine.model:GetAttribute("Uid")
		local circuit = circuitOf(lot, uid)
		if circuit and panel and panel:GetAttribute("Breaker" .. circuit .. "On") ~= false then
			local mine = machineWatts(machine.tree)
			local leftAfter = breakerCapacity(lot, circuit) - (loads[circuit] or 0) + mine
			if leftAfter >= watts and freeOutlet(lot, d, mine, machine.model:GetPivot().Position, circuit) and (not best or mine < best.watts) then
				best = { machine = machine, uid = uid, watts = mine, circuit = circuit }
			end
		end
	end
	if not best then
		return false
	end
	move.lastText = string.format("Making room: moving a %d W PC off breaker %d", best.watts, best.circuit)
	noteActivity(move.lastText)
	unplugPower(lot, best.uid)
	local ok, why = wirePC(lot, d, best.machine.model, move, best.circuit)
	if not ok then
		move.lastText = "Making room: " .. tostring(why)
		return false
	end
	powerOn(best.machine)
	return true
end

-- A PC whose network lead is only plugged in at the PC. The router is full
-- once a rack takes a port, so the spare end goes into the rack's switch.
local function danglingNet(lot, uid)
	for _, cable in ipairs(lot.Cables:GetChildren()) do
		if cable:GetAttribute("PortType") == "Net" then
			local a, b = cable:FindFirstChild("EndA"), cable:FindFirstChild("EndB")
			for _, pair in ipairs({ { a, b }, { b, a } }) do
				local atPc, other = pair[1], pair[2]
				local port = atPc and atPc:GetAttribute("Port")
				if type(port) == "string" and string.find(port, uid .. "/Net", 1, true) and other and other:GetAttribute("State") ~= "Plugged" then
					return other
				end
			end
		end
	end
	return nil
end

local function freeRackNet(lot)
	local used = usedPorts(lot)
	for _, item in ipairs(lot.Objects:GetChildren()) do
		if item:GetAttribute("Kind") == "Rack" and item:GetAttribute("Bolted") == true then
			for _, child in ipairs(item:GetDescendants()) do
				if string.sub(child.Name, 1, 8) == "Port_Net" and child:GetAttribute("PortRole") == "Source" then
					local key = string.sub(child.Name, 6)
					local uid = tostring(item:GetAttribute("Uid") or item.Name)
					local taken = false
					for port in pairs(used) do
						if string.find(port, uid, 1, true) and string.sub(port, -#key) == key then
							taken = true
						end
					end
					if not taken then
						return item, key
					end
				end
			end
		end
	end
	return nil
end
STATE.rackNet = freeRackNet

-- The small warehouse leaves a drop splitter. Plugged into a rack drop by the
-- router, its four sockets feed floor PCs the wall sockets cannot reach.
function STATE.readySplitter(lot)
	local splitter
	for _, cable in ipairs(lot.Cables:GetChildren()) do
		if cable:GetAttribute("HostKind") == "DropSplitter" then
			splitter = cable
			break
		end
	end
	if not splitter then
		return false
	end
	local plug = splitter:FindFirstChild("EndA", true)
	if not plug then
		return false
	end
	if plug:GetAttribute("State") == "Plugged" then
		return true
	end
	if os.clock() - (move.splitterAt or -99) < 45 then
		return false
	end
	local routerAt
	for _, item in ipairs(lot.Building:GetDescendants()) do
		if item:GetAttribute("HostKind") == "Router" then
			routerAt = item:GetPivot().Position
			break
		end
	end
	local used = usedPorts(lot)
	local best, bestDist
	for _, outlet in ipairs(outletsOf(lot)) do
		local title = tostring(outlet:GetAttribute("Title") or "")
		if (string.find(title, "Rack drop", 1, true) or string.sub(outlet.Name, 1, 4) == "Drop") and not used[outlet.Name .. "/1"] then
			local dist = routerAt and (outlet:GetPivot().Position - routerAt).Magnitude or 0
			if dist <= 14 and (not best or dist < bestDist) then
				best, bestDist = outlet, dist
			end
		end
	end
	if not best then
		move.splitterAt = os.clock()
		return false
	end
	local spots = floorSpots(lot, best:GetPivot().Position, splitter:GetExtentsSize(), { best:GetPivot().Position }, 8, splitter, 2, 8, true)
	local spot = spots[1]
	if not spot then
		move.splitterAt = os.clock()
		return false
	end
	local uid = splitter:GetAttribute("Uid")
	emptyHands(lot)
	walkNear(splitter, 4)
	invoke("PowerIntent", "Take", uid)
	task.wait(0.4)
	if splitter:GetAttribute("State") ~= "Held" then
		move.splitterAt = os.clock()
		return false
	end
	walkNear(spot.cf.Position, 3)
	invoke("PowerIntent", "PutDown", uid, spot.cf)
	task.wait(0.5)
	if splitter:GetAttribute("State") == "Held" then
		emptyHands(lot)
		move.splitterAt = os.clock()
		return false
	end
	walkNear(plug, 3)
	invoke("PowerIntent", "Take", plug:GetAttribute("Uid"))
	task.wait(0.4)
	walkNear(best, 3)
	local _, code, why = invoke("PowerIntent", "Plug", plug:GetAttribute("Uid"), best, "1")
	task.wait(0.5)
	if plug:GetAttribute("State") ~= "Plugged" then
		emptyHands(lot)
		move.splitterAt = os.clock()
		move.lastText = "Drop splitter: " .. tostring(why or code)
		return false
	end
	emptyHands(lot)
	noteActivity("Plugged the drop splitter into " .. best.Name)
	return true
end

local function plugInAll(lot, d)
	STATE.readySplitter(lot)
	local done, failed = 0, nil
	for _, machine in ipairs(machines(lot)) do
		local loose = danglingNet(lot, machine.model:GetAttribute("Uid"))
		if loose then
			local router, routerPort = freeRouterPort(lot, d)
			local host, port = router, routerPort
			if not host then
				host, port = freeRackNet(lot)
			end
			if host and port then
				walkNear(loose, 4)
				invoke("PowerIntent", "Take", loose:GetAttribute("Uid"))
				task.wait(0.4)
				walkNear(host, 4)
				local _, code, why = invoke("PowerIntent", "Plug", loose:GetAttribute("Uid"), host, port)
				task.wait(0.5)
				if loose:GetAttribute("State") == "Plugged" then
					powerOn(machine)
					done += 1
					move.lastText = "Plugged a PC into " .. host.Name .. " " .. port
					noteActivity(move.lastText)
				else
					failed = "Couldn't plug the network lead in: " .. tostring(why or code)
					emptyHands(lot)
				end
			end
		end
	end
	for _, machine in ipairs(machines(lot)) do
		local case = machine.model
		local used = usedPorts(lot)
		local uid = case:GetAttribute("Uid")
		if case:GetAttribute("State") == "Loose" and not build.isServer(case) and (not used[uid .. "/Power"] or not used[uid .. "/Net"]) and machineTF(machine.tree) > 0 then
			local ok, why = wirePC(lot, d, case, move)
			if not ok and why == "No wall socket with power to spare" and makeRoom(lot, d, machineWatts(machine.tree)) then
				ok, why = wirePC(lot, d, case, move)
			end
			if ok then
				done += 1
				powerOn(machine)
			else
				failed = why
			end
		end
	end
	return done, failed
end
STATE.plugInAll = function()
	if build.busy or rig.busy then
		return false, "The hub is busy with a PC right now"
	end
	local lot, d = myLot(), data()
	if not lot or not d then
		return false, "Your lot isn't loaded"
	end
	build.busy = true
	local ok, done, failed = pcall(plugInAll, lot, d)
	build.busy = false
	if not ok then
		return false, tostring(done)
	end
	if failed then
		return false, failed
	end
	return true, done == 0 and "Everything is plugged in" or string.format("Plugged in %d PC%s", done, done == 1 and "" or "s")
end

local function doMove(lot, d, target)
	move.lastText = "Moving to the " .. target
	local ok, reply, why = invoke("PremisesIntent", "Buy", target)
	local started = os.clock()
	while os.clock() - started < 60 and running() do
		local now = myLot()
		if now and tierName(data(), now) == target then
			break
		end
		task.wait(1)
	end
	local now = myLot()
	if not now or tierName(data(), now) ~= target then
		local text = type(why) == "string" and why or type(reply) == "string" and reply or tostring(ok)
		return false, "The move didn't go through: " .. text
	end
	-- Let the new place load in.
	task.wait(8)
	move.moved = true
	move.rewire = true
	notify("Moved in", "Welcome to the " .. target .. ". Plugging your PCs back in")
	return true
end

STATE.goToPanel = function(panel)
	walkNear(panel, 3)
end
STATE.goNear = function(target, gap)
	return walkNear(target, gap)
end
-- Servers in a rack that are off: give them 2 s to come back by themselves,
-- then press their buttons.
STATE.wakeServers = function(lot)
	local function off()
		local list = {}
		for _, item in ipairs(lot.Objects:GetChildren()) do
			if item:GetAttribute("Rail") ~= nil and item:GetAttribute("Running") == false then
				table.insert(list, item)
			end
		end
		return list
	end
	STATE.settle(function()
		return #off() == 0
	end, 2)
	for i, item in ipairs(off()) do
		if i > 4 then
			break
		end
		powerOn({ model = item })
	end
end

-- A breaker carrying more than it safely can (or tripped by it): move the
-- smallest PC on it to a socket on another breaker, then switch it back on.
local function balanceCircuits(lot, d)
	local panel = lot.Building:FindFirstChild("Panel")
	if not panel then
		return false
	end
	local loads = circuitLoads(lot)
	for circuit, watts in pairs(loads) do
		local safe = breakerCapacity(lot, circuit)
		if watts > safe then
			local pick
			for _, machine in ipairs(machines(lot)) do
				local uid = machine.model:GetAttribute("Uid")
				if circuitOf(lot, uid) == circuit then
					local w = machineWatts(machine.tree)
					if not pick or w < pick.watts then
						pick = { machine = machine, watts = w, uid = uid }
					end
				end
			end
			if pick then
				if not freeOutlet(lot, d, pick.watts, pick.machine.model:GetPivot().Position) then
					move.lastText = string.format("Breaker %d is overloaded (%d W) and no other socket can take a %d W PC", circuit, watts, pick.watts)
					return false
				end
				move.lastText = string.format("Breaker %d was overloaded (%d W, safe is %d W): moving a PC to another socket", circuit, watts, safe)
				noteActivity(move.lastText)
				unplugPower(lot, pick.uid)
				local ok, why = wirePC(lot, d, pick.machine.model, move, circuit)
				if not ok then
					move.lastText = "Moving a PC off breaker " .. circuit .. ": " .. tostring(why)
					return true
				end
				powerOn(pick.machine)
			end
		end
	end
	-- Switch tripped breakers back on once what's left on them is safe, then
	-- the PCs on them.
	local fixed = false
	loads = circuitLoads(lot)
	for circuit = 1, tonumber(panel:GetAttribute("Circuits")) or 8 do
		if panel:GetAttribute("Breaker" .. circuit .. "On") == false and (loads[circuit] or 0) <= breakerCapacity(lot, circuit) then
			walkNear(panel, 3)
			invoke("BreakerIntent", circuit, true)
			task.wait(0.6)
			if panel:GetAttribute("Breaker" .. circuit .. "On") == true then
				fixed = true
				move.lastText = "Switched breaker " .. circuit .. " back on"
				noteActivity(move.lastText)
				for _, machine in ipairs(machines(lot)) do
					if circuitOf(lot, machine.model:GetAttribute("Uid")) == circuit then
						powerOn(machine)
					end
				end
			end
		end
	end
	return fixed
end

-- No clip while working ------------------------------------------------------------
-- While the hub is busy with your PCs you pass through desks, PCs, boxes and
-- walls instead of snagging on them. Your feet still stand on the floor (the
-- game holds you up by itself, not by your body touching it), and if you
-- ever end up below the floor you're put straight back where you last stood.
do
	local changed = {}
	local lastSafe
	local function working()
		return STATE.noclipWork == true and (rig.busy or build.busy)
	end
	local function restore()
		for part in pairs(changed) do
			if part.Parent then
				part.CanCollide = true
			end
		end
		table.clear(changed)
	end
	local connection
	connection = trackConnection(RunService.Stepped:Connect(function()
		if not running() then
			restore()
			connection:Disconnect()
			return
		end
		local character = LocalPlayer.Character
		if not working() or not character then
			if next(changed) then
				restore()
			end
			return
		end
		for _, part in ipairs(character:GetDescendants()) do
			if part:IsA("BasePart") and part.CanCollide then
				changed[part] = true
				part.CanCollide = false
			end
		end
	end))
	hubCleanup(restore)
	-- The safety net.
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide = true
	trackConnection(RunService.Heartbeat:Connect(function()
		if not running() or not working() then
			lastSafe = nil
			return
		end
		local root, _, character = rootPart()
		local lot = myLot()
		if not root or not lot or not lot:FindFirstChild("Building") then
			return
		end
		params.FilterDescendantsInstances = { character }
		local ground = Workspace:Raycast(root.Position, Vector3.new(0, -8, 0), params)
		if ground and ground.Normal.Y > 0.7 and root.AssemblyLinearVelocity.Y > -20 then
			lastSafe = root.CFrame
		end
		local floorY = lot.Building:GetPivot().Position.Y
		for _, item in ipairs(lot.Building:GetChildren()) do
			if item:GetAttribute("HostKind") == "Router" then
				floorY = item:GetPivot().Position.Y - 6
				break
			end
		end
		local falling = root.AssemblyLinearVelocity.Y < -60
		if lastSafe and (root.Position.Y < floorY - 6 or falling) then
			character:PivotTo(lastSafe)
			root.AssemblyLinearVelocity = Vector3.zero
		end
	end))
end

-- The guide says "ServerMotherboard", not the shop id. The shop id is the
-- cheapest part of that kind that fits a server (a rack card for the GPUs).
local function goalBuyId(arg)
	if type(arg) ~= "string" or arg == "" then
		return nil
	end
	if partById[arg] then
		return arg
	end
	local kind
	for _, name in ipairs({ "Motherboard", "Storage", "Cpu", "Ram", "Gpu", "Psu", "Fan" }) do
		if string.sub(arg, -#name) == name then
			kind = name
			break
		end
	end
	if not kind then
		return nil
	end
	local prefix = string.sub(arg, 1, #arg - #kind)
	local form = prefix == "Liquid" and "Liquid" or prefix == "Server" and "Server" or nil
	if prefix == "Server" and kind == "Gpu" then
		form = "Rack"
	end
	local saved = data()
	local best, price
	for _, part in pairs(partById) do
		if part.Kind == kind and part.Form == form and (not saved or canBuy(part, saved)) then
			local cost = tonumber(part.Price) or math.huge
			if not price or cost < price then
				best, price = part.Id, cost
			end
		end
	end
	return best
end

-- First empty socket on the chassis (or on a part already fitted in it)
-- that this kind of part can sit in. Paths look like "Board" or "Board/Cpu1".
local function firstSocket(host, kind, form)
	local taken = {}
	local tree
	local ok, decoded = pcall(HttpService.JSONDecode, HttpService, host:GetAttribute("MachineJson") or "")
	if ok and type(decoded) == "table" then
		tree = decoded
		for _, slot in ipairs(machineParts(tree)) do
			taken[slot.path] = true
		end
	end
	local function scan(sockets, prefix)
		for _, socket in ipairs(type(sockets) == "table" and sockets or {}) do
			local path = prefix and (prefix .. "/" .. socket.Id) or socket.Id
			local formOk = socket.Form == nil or socket.Form == form
			if not taken[path] and socket.Kind == kind and formOk then
				return path
			end
		end
		return nil
	end
	local hostDef = partById[host:GetAttribute("PartId")]
	local path = scan(hostDef and hostDef.Sockets, nil)
	if path then
		return path
	end
	if tree then
		for _, slot in ipairs(machineParts(tree)) do
			local child = partById[slot.id]
			path = scan(child and child.Sockets, slot.path)
			if path then
				return path
			end
		end
	end
	return nil
end

-- The on-screen next goal. Right now that is "Order a rack in the Browser",
-- and the hub was standing still because the floor PCs were already full.
local function alreadyHave(lot, id)
	for _, item in ipairs(lot:GetDescendants()) do
		if item:GetAttribute("PartId") == id or item:GetAttribute("Contains") == id then
			return true
		end
	end
	return false
end

local function goalModel(lot)
	local target = LocalPlayer:GetAttribute("GuideTarget")
	if type(target) ~= "string" or target == "" then
		return nil
	end
	for _, item in ipairs(lot:GetDescendants()) do
		if item.Name == target or item:GetAttribute("Uid") == target then
			return item
		end
	end
	return nil
end

local goalOrderedAt = {}
local function followGoal(lot, cash)
	local step = LocalPlayer:GetAttribute("GuideStep")
	local arg = LocalPlayer:GetAttribute("GuideArg")
	-- Racks and servers: Auto Build does the whole job itself, start to finish.
	if STATE.autoBuild == true and type(step) == "string" and tierName(data(), lot) == "SmallWarehouse" then
		local part = type(arg) == "string" and partById[arg]
		local server = part and (part.Kind == "Rack" or part.Form == "Server" or part.Form == "Rack") or arg == "RackCord" or arg == "PatchPower" or arg == "PatchNet"
		if string.sub(step, 1, 8) == "GoalRack" or step == "GoalBoxPick" or step == "GoalBoxPlug" or (step == "GoalOrder" and server) or (step == "GoalWait" and server) then
			return false
		end
	end
	-- "Open Browser, then Electrician" is a Brightwire job (the liquid loop,
	-- a roof chiller, a pod). The browser is only the menu. The remote is
	-- ContractorIntent Order.
	local jobs = Core.Contractor and Core.Contractor.Jobs
	local job = type(arg) == "string" and type(jobs) == "table" and jobs[arg] or nil
	if job and step ~= "GoalOrder" and step ~= "GoalRackBuild" and step ~= "Order" and step ~= "OrderGpu" then
		local function crewDone(id)
			local raw = LocalPlayer:GetAttribute("ContractorOwned")
			if type(raw) == "string" then
				for piece in string.gmatch(raw, "[^,]+") do
					if piece == id then
						return true
					end
				end
			end
			local saved = data()
			local owned = saved and saved.Premises and saved.Premises.Upgrades
			if type(owned) == "table" then
				for _, item in pairs(owned) do
					if item == id then
						return true
					end
				end
			end
			return false
		end
		local active = LocalPlayer:GetAttribute("ContractorJob")
		local needs
		for _, earlier in ipairs(type(job.Requires) == "table" and job.Requires or {}) do
			if not crewDone(earlier) then
				needs = earlier
			end
		end
		local price = tonumber(job.Price) or 0
		local name = job.Name or arg
		if type(active) == "string" and active ~= "" then
			if active == arg then
				move.planText = "Next goal: Brightwire is on the " .. name
				build.planText = move.planText
			end
		elseif crewDone(arg) or (job.Premises and tierName(data(), lot) ~= job.Premises) then
			-- Already in, or this building can't take it.
		elseif needs then
			local earlier = jobs[needs]
			move.planText = "Next goal: " .. name .. " needs " .. (earlier and earlier.Name or needs) .. " first"
			build.planText = move.planText
		elseif cash < price then
			move.planText = string.format("Next goal: %s, saving ($%s of $%s)", name, shortNumber(cash), shortNumber(price))
			build.planText = move.planText
		elseif os.clock() - (goalOrderedAt[arg] or -math.huge) > 45 then
			move.planText = "Next goal: hiring " .. name
			build.planText = move.planText
			local ok, reply, why = invoke("ContractorIntent", "Order", arg)
			goalOrderedAt[arg] = os.clock()
			if ok == true then
				move.lastText = "Hired Brightwire: " .. name
				noteActivity(move.lastText)
				notify("Electrician", name .. " is on the way")
			else
				move.lastText = "Electrician: " .. tostring(why or reply)
			end
		end
	end
	if step == "GoalRackUplink" then
		move.planText = "Next goal: linking the rack to the router"
		build.planText = move.planText
		local plug = goalModel(lot)
		local cable = plug and (plug:FindFirstChild("EndA") and plug or plug.Parent)
		local a = cable and cable:FindFirstChild("EndA")
		local b = cable and cable:FindFirstChild("EndB")
		local rack
		for _, item in ipairs(lot.Objects:GetChildren()) do
			if item:GetAttribute("Kind") == "Rack" and item:GetAttribute("Bolted") == true then
				rack = item
			end
		end
		local router
		for _, item in ipairs(lot.Building:GetDescendants()) do
			if item:GetAttribute("HostKind") == "Router" then
				router = item
				break
			end
		end
		if not a or not b or not rack or not router then
			move.lastText = "Waiting for the network lead"
			return true
		end
		local used = usedPorts(lot)
		local port
		for _, child in ipairs(router:GetDescendants()) do
			if string.sub(child.Name, 1, 5) == "Port_" and child:GetAttribute("PortType") == "Net" and child:GetAttribute("PortRole") ~= "Sink" then
				local key = string.sub(child.Name, 6)
				if not used[router.Name .. "/" .. key] and not used[router.Name .. "/" .. child.Name] then
					port = key
					break
				end
			end
		end
		if not port then
			local weakest, weakTf
			for _, machine in ipairs(machines(lot)) do
				local tf = tonumber(machine.model:GetAttribute("ComputeTF")) or 0
				if tf > 0 and (not weakTf or tf < weakTf) then
					weakest, weakTf = machine, tf
				end
			end
			local uid = weakest and weakest.model:GetAttribute("Uid")
			if uid then
				for _, item in ipairs(lot.Cables:GetChildren()) do
					local ea, eb = item:FindFirstChild("EndA"), item:FindFirstChild("EndB")
					for _, pair in ipairs({ { ea, eb }, { eb, ea } }) do
						local atPc, atRouter = pair[1], pair[2]
						local pcPort = atPc and atPc:GetAttribute("Port")
						local routerPort = atRouter and atRouter:GetAttribute("Port")
						if type(pcPort) == "string" and string.find(pcPort, uid .. "/Net", 1, true) and type(routerPort) == "string" and atRouter:GetAttribute("State") == "Plugged" then
							port = string.match(routerPort, "/Port_(.+)$") or string.match(routerPort, "/(.+)$")
							walkNear(atRouter, 4)
							invoke("PowerIntent", "Unplug", atRouter:GetAttribute("Uid"))
							task.wait(0.5)
							emptyHands(lot)
							break
						end
					end
					if port then
						break
					end
				end
			end
		end
		if not port then
			move.lastText = "The router is full"
			return true
		end
		local function stick(endPlug, host, portName)
			if not endPlug or endPlug:GetAttribute("State") == "Plugged" then
				return true
			end
			walkNear(endPlug, 4)
			if not running() then
				return false
			end
			invoke("PowerIntent", "Take", endPlug:GetAttribute("Uid"))
			task.wait(0.4)
			walkNear(host, 4)
			local _, code, why = invoke("PowerIntent", "Plug", endPlug:GetAttribute("Uid"), host, portName)
			task.wait(0.5)
			if endPlug:GetAttribute("State") ~= "Plugged" then
				move.lastText = "Couldn't link the rack: " .. tostring(why or code)
				return false
			end
			return true
		end
		if stick(a, rack, "Up1") and stick(b, router, port) then
			move.lastText = "Linked the rack to the router"
			noteActivity(move.lastText)
		end
		return true
	end
	if step == "GoalRackCord" then
		move.planText = "Next goal: plugging the rack cord in"
		build.planText = move.planText
		local cable
		for _, item in ipairs(lot.Cables:GetChildren()) do
			if item:GetAttribute("CableId") == "RackCord" or item:GetAttribute("PartId") == "RackCord" then
				cable = item
			end
		end
		local rack
		for _, item in ipairs(lot.Objects:GetChildren()) do
			if item:GetAttribute("Kind") == "Rack" and item:GetAttribute("Bolted") == true then
				rack = item
			end
		end
		if not cable or not rack then
			move.lastText = "Waiting for the rack cord"
			return true
		end
		local drop, best = nil, math.huge
		for _, outlet in ipairs(outletsOf(lot)) do
			if outletType(lot, outlet.Name) == "Power208" then
				local dist = flat(outlet:GetPivot().Position, rack:GetPivot().Position)
				if dist < best then
					best, drop = dist, outlet
				end
			end
		end
		if not drop then
			move.lastText = "No rack drop over the bay"
			return true
		end
		local a, b = cable:FindFirstChild("EndA"), cable:FindFirstChild("EndB")
		local sourceEnd = (a and a:GetAttribute("Fits") == "Source") and a or b
		local sinkEnd = sourceEnd == a and b or a
		local function stick(plug, host, port)
			if not plug or plug:GetAttribute("State") == "Plugged" then
				return true
			end
			walkNear(plug, 4)
			if not running() then
				return false
			end
			invoke("PowerIntent", "Take", plug:GetAttribute("Uid"))
			task.wait(0.4)
			walkNear(host, 4)
			local _, code, why = invoke("PowerIntent", "Plug", plug:GetAttribute("Uid"), host, port)
			task.wait(0.5)
			if plug:GetAttribute("State") ~= "Plugged" then
				move.lastText = "Rack cord didn't fit: " .. tostring(why or code)
				return false
			end
			return true
		end
		if stick(sourceEnd, drop, "1") and stick(sinkEnd, rack, "PduIn") then
			move.lastText = "Plugged the rack cord into " .. drop.Name
			noteActivity(move.lastText)
		end
		return true
	end
	if step == "GoalRackRoll" or step == "GoalRackBolt" then
		local rack = goalModel(lot)
		move.planText = "Next goal: rolling the rack into a bay"
		build.planText = move.planText
		if not rack then
			move.lastText = "Can't see the rack yet"
			return true
		end
		local paint = STATE.floorPaint(lot)
		local bay
		for _, mark in ipairs(paint and paint:GetChildren() or {}) do
			if string.sub(mark.Name, 1, 5) == "Bay_A" then
				local taken = false
				for _, other in ipairs(lot.Objects:GetChildren()) do
					if other ~= rack and other:GetAttribute("Kind") == "Rack" and other:GetAttribute("Bolted") == true and flat(other:GetPivot().Position, mark:GetPivot().Position) < 3 then
						taken = true
					end
				end
				-- Bay_A1 and Bay_A2 sit under drops that aren't already feeding a splitter.
				if not taken and (mark.Name == "Bay_A1" or mark.Name == "Bay_A2" or not bay) then
					bay = mark
					if mark.Name == "Bay_A1" or mark.Name == "Bay_A2" then
						break
					end
				end
			end
		end
		if not bay then
			move.lastText = "No free bay in row A"
			return true
		end
		local uid = rack:GetAttribute("Uid")
		if rack:GetAttribute("State") ~= "Held" then
			walkNear(rack, 5)
			if not running() then
				return true
			end
			invoke("PartIntent", "Take", uid)
			task.wait(0.5)
		end
		if rack:GetAttribute("State") ~= "Held" then
			move.lastText = "Couldn't take hold of the rack"
			return true
		end
		-- Its back to the drop, half a stud in: straight over the mark the game says "Not steady there".
		local cf = bay:GetPivot() * CFrame.new(0, 3.19, 0.5) * CFrame.Angles(0, math.pi, 0)
		walkNear(bay:GetPivot().Position, 4)
		local _, code, why = invoke("PartIntent", "PutDown", uid, cf)
		task.wait(0.7)
		if rack:GetAttribute("Bolted") == true then
			move.lastText = "Bolted the rack into " .. bay.Name
			noteActivity(move.lastText)
		else
			move.lastText = "Rack didn't bolt into " .. bay.Name .. ": " .. tostring(why or code)
		end
		return true
	end
	if step == "GoalRackCrate" or step == "OpenBox" or step == "OpenPack" or step == "OpenPallet" then
		local box = goalModel(lot)
		local line = LocalPlayer:GetAttribute("GuideLine")
		move.planText = "Next goal: " .. (type(line) == "string" and line ~= "" and line or "opening the box")
		build.planText = move.planText
		if not box then
			move.lastText = "Can't see the box yet"
			return true
		end
		walkNear(box, 4)
		if not running() then
			return true
		end
		invoke("PartIntent", "OpenBox", box:GetAttribute("Uid"))
		task.wait(0.8)
		move.lastText = "Opened " .. tostring(box:GetAttribute("Title") or "the box")
		noteActivity(move.lastText)
		return true
	end
	if step == "BoxPick" or step == "GoalBoxPick" or step == "PickUp" or step == "PickUpCable" then
		local item = goalModel(lot)
		local line = LocalPlayer:GetAttribute("GuideLine")
		move.planText = "Next goal: " .. (type(line) == "string" and line ~= "" and line or "picking it up")
		build.planText = move.planText
		if not item then
			move.lastText = "Can't see it yet"
			return true
		end
		if item:GetAttribute("State") ~= "Held" then
			walkNear(item, 4)
			if not running() then
				return true
			end
			local intent = item:GetAttribute("Intent")
			intent = type(intent) == "string" and intent ~= "" and intent or "PartIntent"
			invoke(intent, "Take", item:GetAttribute("Uid"))
			task.wait(0.5)
		end
		move.lastText = item:GetAttribute("State") == "Held" and "Picked it up" or "Couldn't pick it up"
		return true
	end
	if step == "HandsFull" or step == "PutDownBox" or step == "PutDownTower" or step == "SetAside" then
		local line = LocalPlayer:GetAttribute("GuideLine")
		move.planText = "Next goal: " .. (type(line) == "string" and line ~= "" and line or "putting it down")
		build.planText = move.planText
		emptyHands(lot)
		local still
		for _, item in ipairs(lot:GetDescendants()) do
			if item:GetAttribute("State") == "Held" then
				still = item
			end
		end
		if still then
			move.lastText = "Couldn't put it down"
			rig.nextAt = os.clock() + 5
			return true
		end
		move.lastText = "Put it down"
		return false
	end
	if step == "Seat" then
		local host = goalModel(lot)
		local line = LocalPlayer:GetAttribute("GuideLine")
		move.planText = "Next goal: " .. (type(line) == "string" and line ~= "" and line or "fitting the part")
		build.planText = move.planText
		local held
		for _, item in ipairs(lot.Objects:GetChildren()) do
			if item:GetAttribute("State") == "Held" then
				held = item
				break
			end
		end
		local socket = LocalPlayer:GetAttribute("GuideSocket")
		if not host or not held or type(socket) ~= "string" or socket == "" then
			move.lastText = "Waiting to fit it"
			return true
		end
		walkNear(host, 4)
		if not running() then
			return true
		end
		local _, code, why = invoke("PartIntent", "Seat", held:GetAttribute("Uid"), host:GetAttribute("Uid"), socket)
		task.wait(0.8)
		if held:GetAttribute("State") == "Seated" then
			move.lastText = "Fitted the " .. tostring(held:GetAttribute("Title") or "part")
			noteActivity(move.lastText)
		else
			move.lastText = "Couldn't fit it: " .. tostring(why or code)
			rig.nextAt = os.clock() + 8
		end
		return true
	end
	if step == "GoalRackSlide" then
		-- Cards only fit while the node is out. Don't slide it back in
		-- while the memory, fans and cards are still on the floor.
		local waitingParts = false
		for _, item in ipairs(lot.Objects:GetChildren()) do
			local id = item:GetAttribute("PartId") or item:GetAttribute("Contains")
			local loose = item:GetAttribute("State") == "Loose" and item:GetAttribute("HostKind") ~= "Machine"
			local boxed = item:GetAttribute("Kind") == "Box" and item:GetAttribute("Open") ~= true
			if (id == "GpuDatacenter" or id == "Ram128" or id == "FanModule") and (loose or boxed) then
				waitingParts = true
			end
		end
		if waitingParts then
			move.planText = "Next goal: fitting the server cards before it goes back in"
			build.planText = move.planText
			return false
		end
		local line = LocalPlayer:GetAttribute("GuideLine")
		move.planText = "Next goal: " .. (type(line) == "string" and line ~= "" and line or "sliding the node into the rack")
		build.planText = move.planText
		local target = goalModel(lot)
		local node, rack
		for _, item in ipairs(lot.Objects:GetChildren()) do
			if item:GetAttribute("Kind") == "Rack" and item:GetAttribute("Bolted") == true then
				rack = item
			elseif item:GetAttribute("Kind") == "Case" and item:GetAttribute("Form") == "Server" then
				node = item
			end
		end
		if target and target:GetAttribute("Kind") == "Case" then
			node = target
		elseif target and target:GetAttribute("Kind") == "Rack" then
			rack = target
		end
		if not node or not rack then
			move.lastText = "Waiting for the node and the rack"
			return true
		end
		if node:GetAttribute("State") ~= "Held" then
			walkNear(node, 4)
			if not running() then
				return true
			end
			invoke("PartIntent", "Take", node:GetAttribute("Uid"))
			task.wait(0.5)
		end
		if node:GetAttribute("State") ~= "Held" then
			move.lastText = "Couldn't pick the node up"
			return true
		end
		walkNear(rack, 4)
		local _, code, why = invoke("PartIntent", "Rack", node:GetAttribute("Uid"), rack:GetAttribute("Uid"), 1)
		task.wait(0.8)
		if node:GetAttribute("State") ~= "Held" then
			move.lastText = "Slid the node into the rack"
			noteActivity(move.lastText)
		else
			move.lastText = "Couldn't slide it in: " .. tostring(why or code)
			rig.nextAt = os.clock() + 8
		end
		return true
	end
	if step == "GoalRackPatch" or step == "GoalRackPatchNode" then
		local line = LocalPlayer:GetAttribute("GuideLine")
		move.planText = "Next goal: " .. (type(line) == "string" and line ~= "" and line or "plugging the patch lead in")
		build.planText = move.planText
		local cable
		local plug = goalModel(lot)
		if plug and plug.Parent and plug.Parent:FindFirstChild("EndA") then
			cable = plug.Parent
		end
		if not cable then
			for _, item in ipairs(lot.Cables:GetChildren()) do
				if item:GetAttribute("CableId") == arg or item:GetAttribute("PartId") == arg then
					cable = item
				end
			end
		end
		local a, b = cable and cable:FindFirstChild("EndA"), cable and cable:FindFirstChild("EndB")
		if not a or not b then
			move.lastText = "Waiting for the patch lead"
			return true
		end
		local portType = cable:GetAttribute("PortType")
		local used = usedPorts(lot)
		local pluggedPort = (a:GetAttribute("State") == "Plugged" and a:GetAttribute("Port")) or (b:GetAttribute("State") == "Plugged" and b:GetAttribute("Port"))
		local rackUid = type(pluggedPort) == "string" and string.match(pluggedPort, "^([^/]+)/")
		local need = portType == "Power" and "Power" or "Net"
		local rack, node
		for _, item in ipairs(lot.Objects:GetChildren()) do
			if item:GetAttribute("Rail") ~= nil and not used[tostring(item:GetAttribute("Uid")) .. "/" .. need] then
				local hostUid = item:GetAttribute("On")
				for _, host in ipairs(lot.Objects:GetChildren()) do
					if host:GetAttribute("Kind") == "Rack" and (host:GetAttribute("Uid") == hostUid or host.Name == hostUid) then
						if not rackUid or host:GetAttribute("Uid") == rackUid or host.Name == rackUid then
							rack, node = host, item
						end
					end
				end
				if node then
					break
				end
			end
		end
		if a:GetAttribute("State") == "Plugged" and b:GetAttribute("State") == "Plugged" then
			move.lastText = "The patch lead is already in"
			return false
		end
		if not rack or not node then
			for _, plug in ipairs({ a, b }) do
				if plug:GetAttribute("State") == "Plugged" and plug:GetAttribute("State") ~= "Held" then
					local port = plug:GetAttribute("Port")
					local feedsNode = type(port) == "string" and string.find(port, "/Net", 1, true) == nil and string.find(port, "Switch", 1, true) == nil
					if not feedsNode then
						invoke("PowerIntent", "Unplug", plug:GetAttribute("Uid"))
						task.wait(0.3)
					end
				end
			end
			emptyHands(lot)
			move.lastText = "Nothing needed that lead"
			return false
		end
		local function freePort(host, role)
			for _, child in ipairs(host:GetDescendants()) do
				if string.sub(child.Name, 1, 5) == "Port_" and child:GetAttribute("PortType") == portType and (not role or child:GetAttribute("PortRole") == role) then
					local key = string.sub(child.Name, 6)
					local uid = tostring(host:GetAttribute("Uid") or host.Name)
					local taken = false
					for port in pairs(used) do
						if string.find(port, uid, 1, true) and string.find(port, key, 1, true) then
							taken = true
						end
					end
					if not taken then
						return key
					end
				end
			end
			return nil
		end
		local function stick(endPlug, host, role)
			if not endPlug or endPlug:GetAttribute("State") == "Plugged" then
				return true
			end
			local want = endPlug:GetAttribute("Fits")
			local port = freePort(host, (want == "Source" or want == "Sink") and want or role)
			if not port then
				move.lastText = "No free " .. tostring(portType) .. " port"
				return false
			end
			walkNear(endPlug, 4)
			if not running() then
				return false
			end
			invoke("PowerIntent", "Take", endPlug:GetAttribute("Uid"))
			task.wait(0.4)
			walkNear(host, 4)
			local _, code, why = invoke("PowerIntent", "Plug", endPlug:GetAttribute("Uid"), host, port)
			task.wait(0.5)
			if endPlug:GetAttribute("State") ~= "Plugged" then
				move.lastText = "Patch lead didn't fit: " .. tostring(why or code)
				return false
			end
			used[tostring(host:GetAttribute("Uid") or host.Name) .. "/" .. port] = true
			return true
		end
		if stick(a, a:GetAttribute("Fits") == "Sink" and node or rack, "Source") and stick(b, b:GetAttribute("Fits") == "Source" and rack or node, "Sink") then
			move.lastText = "Plugged the patch lead into the rack"
			noteActivity(move.lastText)
		end
		return true
	end
	if step == "GoalRackPower" or step == "PowerOn" then
		local node = goalModel(lot)
		local line = LocalPlayer:GetAttribute("GuideLine")
		move.planText = "Next goal: " .. (type(line) == "string" and line ~= "" and line or "pressing the power button")
		build.planText = move.planText
		if node then
			walkNear(node, 4)
			invoke("PartIntent", "Power", node:GetAttribute("Uid"))
			task.wait(0.6)
			move.lastText = "Pressed the power button"
			noteActivity(move.lastText)
		end
		return true
	end
	if step == "GoalWait" or step == "WaitOrder" or step == "GoalWaitDock" then
		local line = LocalPlayer:GetAttribute("GuideLine")
		move.planText = "Next goal: " .. (type(line) == "string" and line ~= "" and line or "waiting on the delivery")
		build.planText = move.planText
		move.lastText = move.planText
		return true
	end
	local buyId = goalBuyId(arg)
	if step == "GoalRackBuild" and buyId then
		local held
		for _, item in ipairs(lot.Objects:GetChildren()) do
			if item:GetAttribute("PartId") == buyId and item:GetAttribute("State") == "Held" then
				held = item
				break
			end
		end
		local host = goalModel(lot)
		if held and host then
			local def = partById[buyId]
			local socket = LocalPlayer:GetAttribute("GuideSocket")
			if type(socket) ~= "string" or socket == "" then
				socket = firstSocket(host, def.Kind, def.Form)
			end
			move.planText = "Next goal: fitting the " .. partName(buyId)
			build.planText = move.planText
			if not socket then
				move.lastText = "No free socket for the " .. partName(buyId)
				return true
			end
			walkNear(host, 4)
			if not running() then
				return true
			end
			local _, code, why = invoke("PartIntent", "Seat", held:GetAttribute("Uid"), host:GetAttribute("Uid"), socket)
			task.wait(0.8)
			if held:GetAttribute("State") == "Seated" then
				move.lastText = "Fitted the " .. partName(buyId)
				noteActivity(move.lastText)
			else
				move.lastText = "Couldn't fit the " .. partName(buyId) .. ": " .. tostring(why or code)
				rig.nextAt = os.clock() + 8
			end
			return true
		end
	end
	if (step == "GoalRackBuild" or step == "Order" or step == "OrderGpu") and buyId then
		arg = buyId
		step = "GoalOrder"
	end
	if step ~= "GoalOrder" or type(arg) ~= "string" or arg == "" then
		-- Electrician jobs are hired above. Anything left has no remote, and
		-- standing on that line was freezing the racks.
		return false
	end
	local name = partName(arg)
	local loose, boxed = countPart(lot, arg)
	-- Warehouse deliveries take a while to land on the dock. Count boxes
	-- anywhere on the lot, and never order the same part again until the
	-- last one has had time to arrive (it ordered 12 boards this way).
	for _, item in ipairs(lot:GetDescendants()) do
		if item:GetAttribute("Kind") == "Box" and item:GetAttribute("Contains") == arg and item:GetAttribute("Open") ~= true and not table.find(boxed, item) then
			table.insert(boxed, item)
		end
	end
	local orderedAt = goalOrderedAt[arg]
	if orderedAt and os.clock() - orderedAt < 180 then
		move.planText = "Next goal: " .. name .. " is already on the way"
		build.planText = move.planText
		return true
	end
	local holding = false
	for _, item in ipairs(lot.Objects:GetChildren()) do
		if item:GetAttribute("PartId") == arg and item:GetAttribute("State") == "Held" then
			holding = true
		end
	end
	if loose + #boxed > 0 or holding then
		move.planText = "Next goal: " .. name .. " is already on the way"
		build.planText = move.planText
		return true
	end
	local price = tonumber(partById[arg] and partById[arg].Price)
	if price and cash < price then
		move.planText = string.format("Next goal: saving for %s ($%s of $%s)", name, shortNumber(cash), shortNumber(price))
		build.planText = move.planText
		return true
	end
	move.planText = "Next goal: ordering " .. name
	build.planText = move.planText
	local bought, why = buy(arg)
	if bought then
		goalOrderedAt[arg] = os.clock()
		move.lastText = "Ordered " .. name
		noteActivity("Ordered " .. name .. " (next goal)")
		notify("Ordered", name)
	else
		move.lastText = "Couldn't order " .. name .. ": " .. tostring(why)
		rig.nextAt = os.clock() + 30
	end
	return true
end

-- One goal that goes nowhere for a while (it can't be reached, or there's nothing
-- to pick up) must not stop everything else: leave it for 3 minutes.
local goalWatch = { key = "", since = 0, skipUntil = 0 }
function STATE.tryGoal(lot, cash)
	local key = table.concat({ tostring(LocalPlayer:GetAttribute("GuideStep")), tostring(LocalPlayer:GetAttribute("GuideArg")), tostring(LocalPlayer:GetAttribute("GuideTarget")) }, "|")
	if key ~= goalWatch.key then
		goalWatch.key, goalWatch.since, goalWatch.skipUntil = key, os.clock(), 0
	end
	if os.clock() < goalWatch.skipUntil then
		return false
	end
	local busy = followGoal(lot, cash)
	if not busy then
		goalWatch.since = os.clock()
	elseif os.clock() - goalWatch.since > 150 then
		goalWatch.skipUntil = os.clock() + 180
		goalWatch.since = goalWatch.skipUntil
	end
	return busy
end

-- The server node keeps empty card slots. Floor-PC upgrades never look at
-- those, so a rack can sit on one 400 TF card while the room can cool three more.
local function planRack(lot, roomLeft, cash)
	local machine
	local function consider(item)
		if item:GetAttribute("PartId") ~= "NodeN4" then
			return
		end
		local raw = item:GetAttribute("MachineJson")
		if type(raw) ~= "string" then
			return
		end
		local ok, tree = pcall(HttpService.JSONDecode, HttpService, raw)
		if ok and type(tree) == "table" and type(tree.Case) == "table" then
			-- With several nodes: the racked (or held) one with the fewest
			-- cards. A half-built node on the floor is the node builder's.
			local cards = 0
			for _, slot in ipairs(machineParts(tree)) do
				if string.match(slot.path, "^Gpu") then
					cards += 1
				end
			end
			local racked = item:GetAttribute("Rail") ~= nil or item:GetAttribute("State") == "Held"
			if racked and (not machine or cards < machine.cards) then
				machine = { model = item, tree = tree, cards = cards }
			end
		end
	end
	for _, item in ipairs(machines(lot)) do
		consider(item.model)
	end
	local character = LocalPlayer.Character
	if character and not machine then
		for _, item in ipairs(character:GetDescendants()) do
			consider(item)
		end
	end
	if not machine then
		return nil
	end
	local gpu = partById.GpuDatacenter
	local ram = partById.Ram128
	local fan = partById.FanModule
	local caseDef = partById[machine.tree.Case.Id]
	local boardId
	for _, slot in ipairs(machineParts(machine.tree)) do
		if slot.path == "Board" then
			boardId = slot.id
		end
	end
	local board = boardId and partById[boardId]
	if not gpu or not ram or not fan or not caseDef or not board then
		return nil
	end
	local occupied = {}
	for _, slot in ipairs(machineParts(machine.tree)) do
		occupied[slot.path] = slot
	end
	local gpuPaths = {}
	local fanPaths = {}
	for _, socket in ipairs(caseDef.Sockets or {}) do
		if socket.Kind == "Gpu" and socket.Form == "Rack" then
			table.insert(gpuPaths, socket.Id)
		elseif socket.Kind == "Fan" then
			table.insert(fanPaths, socket.Id)
		end
	end
	table.sort(gpuPaths)
	table.sort(fanPaths)
	local spare = roomLeft
	local steps = {}
	local gpuCount = 0
	for _, path in ipairs(gpuPaths) do
		local current = occupied[path]
		local old = current and partById[current.id]
		local weak = old and (tonumber(old.Compute) or 0) < (tonumber(gpu.Compute) or 0)
		if old and (not weak or spare < (tonumber(gpu.Watts) or 0)) then
			gpuCount += 1
		elseif spare >= (tonumber(gpu.Watts) or 0) and (cash or math.huge) >= (#steps + 1) * ((tonumber(gpu.Price) or 0) + 2000) then
			-- Only the cards you can pay for now, or it slides the server out for nothing.
			table.insert(steps, { path = path, id = gpu.Id })
			spare -= tonumber(gpu.Watts) or 0
			gpuCount += 1
		end
	end
	local ramNeed = gpuCount * (tonumber(gpu.RamNeedGB) or 96)
	local ramHave = 0
	local ramPaths = {}
	for _, socket in ipairs(board.Sockets or {}) do
		if socket.Kind == "Ram" then
			local path = "Board/" .. socket.Id
			local current = occupied[path]
			if current and partById[current.id] then
				ramHave += tonumber(partById[current.id].RamGB) or 0
			else
				table.insert(ramPaths, path)
			end
		end
	end
	table.sort(ramPaths)
	local front = {}
	for _, path in ipairs(ramPaths) do
		if ramHave >= ramNeed then
			break
		end
		table.insert(front, { path = path, id = ram.Id })
		ramHave += tonumber(ram.RamGB) or 0
		spare -= tonumber(ram.Watts) or 0
	end
	local draw, air = 0, 0
	for _, slot in ipairs(machineParts(machine.tree)) do
		local def = partById[slot.id]
		draw += tonumber(def and def.Watts) or 0
		air += tonumber(def and def.Airflow) or 0
	end
	for _, step in ipairs(front) do
		draw += tonumber(partById[step.id].Watts) or 0
	end
	for _, step in ipairs(steps) do
		draw += tonumber(partById[step.id].Watts) or 0
	end
	for _, path in ipairs(fanPaths) do
		if air >= draw or occupied[path] then
			continue
		end
		table.insert(front, { path = path, id = fan.Id })
		air += tonumber(fan.Airflow) or 0
		draw += tonumber(fan.Watts) or 0
		spare -= tonumber(fan.Watts) or 0
	end
	for _, step in ipairs(steps) do
		table.insert(front, step)
	end
	if #front == 0 or spare < 0 then
		return nil
	end
	return { machine = machine, steps = front }
end

-- Parts only seat while the node is out of the rack. Pull it, fit, slide it back.
-- The first rail on the rack with no node on it.
-- Which slots are taken in every rack, in one go. Pass it to freeRail when you check
-- lots of racks in a row.
function STATE.railsUsed(lot)
	local used = {}
	for _, item in ipairs(lot.Objects:GetChildren()) do
		local rail = tonumber(item:GetAttribute("Rail"))
		local on = rail and item:GetAttribute("On")
		if on then
			used[on] = used[on] or {}
			used[on][rail] = true
		end
	end
	return used
end
local function freeRail(lot, rack, rails)
	local def = partById[rack:GetAttribute("PartId")]
	local taken = (rails or STATE.railsUsed(lot))[rack:GetAttribute("Uid")] or {}
	for rail = 1, tonumber(def and def.Rails) or 4 do
		if not taken[rail] then
			return rail
		end
	end
	return nil
end

local function slideOut(machine)
	local case = machine.model
	if case:GetAttribute("Rail") == nil and case:GetAttribute("State") ~= "Held" then
		return true
	end
	if case:GetAttribute("State") ~= "Held" then
		walkNear(case, 4)
		invoke("PartIntent", "Take", case:GetAttribute("Uid"))
		task.wait(0.4)
	end
	if case:GetAttribute("State") ~= "Held" then
		return false, "Couldn't slide the node out"
	end
	-- A server node only sits if its middle is just above the hall floor.
	-- The usual drop spot aims at the rack and the game refuses it.
	local root = rootPart()
	local spot = floorSpot(case)
	if root then
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { LocalPlayer.Character, case }
		local hit = Workspace:Raycast(root.Position + Vector3.new(-8, 8, -6), Vector3.new(0, -30, 0), params)
		if hit and string.find(hit.Instance.Name, "Floor", 1, true) then
			spot = CFrame.new(hit.Position + Vector3.new(0, 0.5, 0))
		end
	end
	if spot then
		invoke("PartIntent", "PutDown", case:GetAttribute("Uid"), spot)
		task.wait(0.5)
	end
	-- Still in your hands: it only rests about 0.75 studs above a clear
	-- patch of hall floor. Try a ring of spots around you, then by the rack.
	if case:GetAttribute("State") == "Held" and root then
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { LocalPlayer.Character, case }
		local centres = { root.Position }
		for _, item in ipairs(case.Parent and case.Parent:GetChildren() or {}) do
			if item:GetAttribute("Kind") == "Rack" then
				table.insert(centres, item:GetPivot().Position)
			end
		end
		for _, centre in ipairs(centres) do
			for angle = 0, 315, 45 do
				for _, reach in ipairs({ 7, 11 }) do
					if case:GetAttribute("State") ~= "Held" then
						break
					end
					local at = centre + Vector3.new(math.cos(math.rad(angle)) * reach, 0, math.sin(math.rad(angle)) * reach)
					local hit = Workspace:Raycast(Vector3.new(at.X, centre.Y + 8, at.Z), Vector3.new(0, -40, 0), params)
					if hit and string.find(hit.Instance.Name, "Floor", 1, true) then
						walkNear(hit.Position, 3)
						for _, lift in ipairs({ 0.75, 0.65, 0.85 }) do
							if case:GetAttribute("State") == "Held" then
								invoke("PartIntent", "PutDown", case:GetAttribute("Uid"), CFrame.new(hit.Position + Vector3.new(0, lift, 0)))
								task.wait(0.4)
							end
						end
					end
				end
			end
		end
	end
	if case:GetAttribute("Rail") ~= nil or case:GetAttribute("State") == "Held" then
		return false, "Couldn't set the node down"
	end
	return true
end

local function slideIn(lot, machine)
	local case = machine.model
	if case:GetAttribute("Rail") ~= nil then
		return true
	end
	local rack
	for _, item in ipairs(lot.Objects:GetChildren()) do
		if item:GetAttribute("Kind") == "Rack" and item:GetAttribute("Bolted") == true then
			rack = item
		end
	end
	if not rack then
		return false, "No rack"
	end
	if case:GetAttribute("State") ~= "Held" then
		walkNear(case, 4)
		invoke("PartIntent", "Take", case:GetAttribute("Uid"))
		task.wait(0.4)
	end
	local look = rack:GetPivot().LookVector
	local flatLook = Vector3.new(look.X, 0, look.Z)
	if flatLook.Magnitude < 0.1 then
		flatLook = Vector3.new(0, 0, -1)
	end
	flatLook = flatLook.Unit
	local size = rack:GetExtentsSize()
	local half = math.abs(flatLook.X) * size.X / 2 + math.abs(flatLook.Z) * size.Z / 2
	local front = rack:GetPivot().Position + flatLook * (half + 2)
	walkNear(front, 2)
	task.wait(0.35)
	invoke("PartIntent", "Rack", case:GetAttribute("Uid"), rack:GetAttribute("Uid"), freeRail(lot, rack) or 1)
	task.wait(0.8)
	if case:GetAttribute("Rail") == nil then
		walkNear(front, 1)
		task.wait(0.35)
		invoke("PartIntent", "Rack", case:GetAttribute("Uid"), rack:GetAttribute("Uid"), freeRail(lot, rack) or 1)
		task.wait(0.8)
	end
	if case:GetAttribute("Rail") == nil then
		return false, "Couldn't slide the node back in"
	end
	return true
end

local function replugNode(lot, node)
	local rackUid
	for _, item in ipairs(lot.Objects:GetChildren()) do
		if item:GetAttribute("Kind") == "Rack" and item:GetAttribute("Bolted") == true then
			rackUid = item:GetAttribute("Uid")
		end
	end
	if type(rackUid) ~= "string" then
		return
	end
	for _, cable in ipairs(lot.Cables:GetChildren()) do
		local a, b = cable:FindFirstChild("EndA"), cable:FindFirstChild("EndB")
		if a and b then
			local loose = a:GetAttribute("State") ~= "Plugged" and a or b:GetAttribute("State") ~= "Plugged" and b or nil
			local other = loose == a and b or a
			local otherPort = tostring(other and other:GetAttribute("Port") or "")
			if loose and string.find(otherPort, rackUid, 1, true) then
				local id = tostring(cable:GetAttribute("CableId") or cable:GetAttribute("PartId") or "")
				local port = string.find(id, "Power", 1, true) and "Power" or "Net"
				walkNear(loose, 4)
				invoke("PowerIntent", "Take", loose:GetAttribute("Uid"))
				task.wait(0.3)
				walkNear(node, 4)
				invoke("PowerIntent", "Plug", loose:GetAttribute("Uid"), node, port)
				task.wait(0.4)
			end
		end
	end
end

-- More server nodes ------------------------------------------------------------
-- The rack holds four nodes and the guide only walks you through the first.
-- Each extra node is a copy of your best one, part for part (about +1,600 TF
-- for $130K), while the rack's breaker and the room can take one more.
-- A free port on the rack; with `near`, the one closest to it (a patch lead
-- is only 4 studs: the top socket doesn't reach a node on the bottom rail).
local function freeRackPort(rack, prefix, near)
	local best, bestDist
	for _, child in ipairs(rack:GetDescendants()) do
		if child:IsA("Attachment") and string.match(child.Name, "^Port_" .. prefix .. "%d+$") and child:GetAttribute("Plugged") == nil then
			local dist = near and (child.WorldPosition - near).Magnitude or 0
			if not best or dist < bestDist then
				best, bestDist = string.sub(child.Name, 6), dist
			end
		end
	end
	return best
end

local function getPatch(lot, id, counter)
	local function find()
		for _, cable in ipairs(lot.Cables:GetChildren()) do
			local a, b = cable:FindFirstChild("EndA"), cable:FindFirstChild("EndB")
			if cable:GetAttribute("CableId") == id and a and b and a:GetAttribute("State") ~= "Plugged" and b:GetAttribute("State") ~= "Plugged" then
				return cable
			end
		end
		-- Bought in bulk they come in one box: lift one out.
		local box = build.leadBox(lot, id)
		if box then
			emptyHands(lot)
			walkNear(box, 4)
			invoke("PowerIntent", "TakeFrom", box:GetAttribute("Uid"))
			local taken
			STATE.settle(function()
				for _, cable in ipairs(lot.Cables:GetChildren()) do
					if cable:GetAttribute("CableId") == id then
						for _, name in ipairs({ "EndA", "EndB" }) do
							local plug = cable:FindFirstChild(name)
							if plug and plug:GetAttribute("State") == "Held" and plug:GetAttribute("Holder") == LocalPlayer.UserId then
								taken = cable
							end
						end
					end
				end
				return taken ~= nil
			end, 0.8)
			return taken
		end
		return nil
	end
	local cable = find()
	if cable then
		return cable
	end
	if build.pending(id) == 0 then
		local ok, why = buy(id)
		if not ok then
			return nil, "Couldn't buy a patch lead: " .. tostring(why)
		end
	end
	local started = os.clock()
	while os.clock() - started < 150 and running() do
		cable = find()
		if cable then
			return cable
		end
		counter.lastText = "Waiting for the patch lead"
		task.wait(0.2)
	end
	return nil, "The patch lead didn't arrive"
end

local function plugEnd(lot, plug, host, port)
	local function is(state)
		STATE.settle(function()
			return plug:GetAttribute("State") == state
		end, 0.4)
	end
	if plug:GetAttribute("State") == "Plugged" then
		return true
	end
	if plug:GetAttribute("State") ~= "Held" then
		-- Hands full (an empty box) and the lead can't be picked up.
		emptyHands(lot)
		walkNear(plug, 4)
		invoke("PowerIntent", "Take", plug:GetAttribute("Uid"))
		is("Held")
	end
	if plug:GetAttribute("State") ~= "Held" then
		-- A lead that fell under a rack: stand just in front of it.
		local at = plug:GetPivot().Position
		walkNear(Vector3.new(at.X, at.Y, at.Z + 3), 1.5)
		invoke("PowerIntent", "Take", plug:GetAttribute("Uid"))
		is("Held")
	end
	if plug:GetAttribute("State") ~= "Held" then
		return false, "couldn't pick the lead up"
	end
	walkNear(host, 4)
	local _, code, why = invoke("PowerIntent", "Plug", plug:GetAttribute("Uid"), host, port)
	is("Plugged")
	if plug:GetAttribute("State") ~= "Plugged" and string.find(string.lower(tostring(why or code)), "far", 1, true) then
		walkNear(host, 2)
		_, code, why = invoke("PowerIntent", "Plug", plug:GetAttribute("Uid"), host, port)
		is("Plugged")
	end
	-- The game hands you the lead's other end: let that land before using it.
	local lead = plug.Parent
	if plug:GetAttribute("State") == "Plugged" and lead then
		for _, name in ipairs({ "EndA", "EndB" }) do
			local other = lead:FindFirstChild(name)
			if other and other ~= plug and other:GetAttribute("State") ~= "Plugged" then
				STATE.settle(function()
					return other:GetAttribute("State") == "Held"
				end, 0.35)
			end
		end
	end
	return plug:GetAttribute("State") == "Plugged", tostring(why or code)
end

local function boltedRacks(lot)
	local list = {}
	for _, item in ipairs(lot.Objects:GetChildren()) do
		if item:GetAttribute("Kind") == "Rack" and item:GetAttribute("Bolted") == true then
			table.insert(list, item)
		end
	end
	table.sort(list, function(a, b)
		return tostring(a:GetAttribute("Bay") or a.Name) < tostring(b:GetAttribute("Bay") or b.Name)
	end)
	return list
end

-- Plugged into its drop and linked to the network. Desert servers each have their
-- own fiber lead, so a rack out there needs no network lead.
local function rackReady(rack)
	return rack:GetAttribute("PduLive") == true and (rack:GetAttribute("Uplinked") == true or LocalPlayer:GetAttribute("SiteLive") == "Desert")
end

-- What goes in a rack server, from the game's own list, so the first one can be
-- built without one of yours to copy. `cards`: how many graphics cards (4 is full).
function build.recipe(cards)
	local class = Core.Machines and type(Core.Machines.Classes) == "table" and Core.Machines.Classes.RackNode
	local steps, watts, tf, cost = {}, 0, 0, tonumber(partById.NodeN4 and partById.NodeN4.Price) or 0
	local fitted, ram = 0, 0
	for _, part in ipairs(type(class) == "table" and type(class.Parts) == "table" and class.Parts or {}) do
		local def = partById[part.Part]
		local gpu = def and def.Kind == "Gpu"
		if def and (not gpu or fitted < (cards or 4)) then
			fitted += gpu and 1 or 0
			ram += tonumber(def.RamGB) or 0
			watts += tonumber(def.Watts) or 0
			tf += gpu and tonumber(def.Compute) or 0
			cost += tonumber(def.Price) or 0
			table.insert(steps, { path = part.Socket, id = part.Part })
		end
	end
	if fitted == 0 then
		return nil
	end
	return { steps = steps, watts = watts, tf = tf, cost = cost }
end
-- Only here: the big warehouse and the desert hall have their own rack builders.
local RACK_TIERS = { SmallWarehouse = true }

-- A card that's weaker than the recipe's gets swapped, anything else stays.
function build.fits(have, step)
	if have == step.id then
		return true
	end
	local old, new = partById[have], partById[step.id]
	return not (old and new and new.Kind == "Gpu" and (tonumber(old.Compute) or 0) < (tonumber(new.Compute) or 0))
end

local function nodePlan(lot, room, cash)
	local racks = boltedRacks(lot)
	local rack, template, building
	if #racks == 0 then
		return nil, RACK_TIERS[tierName(data(), lot)] and "No server rack yet" or nil
	end
	for _, machine in ipairs(machines(lot)) do
		local model = machine.model
		if model:GetAttribute("PartId") == "NodeN4" then
			if model:GetAttribute("Rail") ~= nil and model:GetAttribute("Running") ~= true and machineTF(machine.tree) > 0 then
				-- Racked and built but not plugged in or switched on: finish it first.
				building = machine
			elseif model:GetAttribute("Rail") ~= nil and model:GetAttribute("Running") == true then
				if not template or machineTF(machine.tree) > machineTF(template.tree) then
					template = machine
				end
			elseif model:GetAttribute("Rail") == nil and (model:GetAttribute("State") == "Loose" or model:GetAttribute("State") == "Held") then
				-- They arrive stacked: take one with nothing on it first.
				local covered = false
				for _, other in ipairs(lot.Objects:GetChildren()) do
					covered = covered or other:GetAttribute("On") == model:GetAttribute("Uid")
				end
				if not building or (not covered and building.model:GetAttribute("Rail") == nil) then
					building = machine
				end
			end
		end
	end
	if not template then
		-- Every node is off because the racks lost power in a move. Say so,
		-- or the hub treats "no running server" as "nothing to do".
		local ready = false
		for _, item in ipairs(racks) do
			ready = ready or rackReady(item)
		end
		if not ready then
			return nil, "The racks need power and a network lead"
		elseif not RACK_TIERS[tierName(data(), lot)] then
			return nil
		end
	end
	-- Your first server: as many cards as you can pay for, the rest get added later.
	local recipe = build.recipe(4)
	if recipe and not template then
		for cards = 3, 1, -1 do
			if cash and cash < recipe.cost + 2000 then
				recipe = build.recipe(cards)
			end
		end
	end
	local steps, watts, tf = {}, 0, 0
	if recipe and (not template or recipe.tf >= machineTF(template.tree)) then
		steps, watts, tf = recipe.steps, recipe.watts, recipe.tf
	elseif template then
		for _, part in ipairs(machineParts(template.tree)) do
			table.insert(steps, { path = part.path, id = part.id })
		end
		watts, tf = machineWatts(template.tree), machineTF(template.tree)
	else
		return nil
	end
	local racked = building and building.model:GetAttribute("Rail") ~= nil
	if racked then
		-- Finish it in the rack it's already in.
		for _, item in ipairs(racks) do
			if item:GetAttribute("Uid") == building.model:GetAttribute("On") then
				rack = item
			end
		end
	end
	if not rack then
		-- The first ready rack with a free rail, breaker room and free ports.
		local loads = circuitLoads(lot)
		local why = "The server racks are full"
		for _, item in ipairs(racks) do
			local circuit = tonumber(item:GetAttribute("PduCircuit"))
			local circuitLeft = circuit and breakerCapacity(lot, circuit) - (loads[circuit] or 0) or 0
			if rackReady(item) and item:GetAttribute("PartId") ~= "RackR4L" and freeRail(lot, item) then
				if circuitLeft < watts then
					why = string.format("The rack's breaker is full (a node needs %d W)", watts)
				elseif not freeRackPort(item, "Pdu") or not freeRackPort(item, "Net") then
					why = "No free power or network port on the rack"
				else
					rack = item
					break
				end
			end
		end
		if not rack then
			return nil, why
		end
	end
	local roomWatts = room.watts - (building and machineWatts(building.tree) or 0)
	if not building and roomWatts + watts > room.cap then
		return nil, string.format("Room is full: %s of %s W it can cool (a node needs %d W)", shortNumber(roomWatts), shortNumber(room.cap), watts)
	end
	local filled = {}
	if building then
		for _, part in ipairs(machineParts(building.tree)) do
			filled[part.path] = part.id
		end
	end
	local wanted = {}
	for _, step in ipairs(steps) do
		if not filled[step.path] or not build.fits(filled[step.path], step) then
			wanted[step.id] = (wanted[step.id] or 0) + 1
		end
	end
	if not building then
		wanted.NodeN4 = 1
	end
	local cost = 9
	for id, need in pairs(wanted) do
		local loose, boxed = countPart(lot, id)
		cost += math.max(0, need - loose - #boxed) * (tonumber(partById[id] and partById[id].Price) or 0)
	end
	return { rack = rack, steps = steps, wanted = wanted, building = building and building.model, watts = watts, tf = tf, cost = cost }
end

local function buildNode(lot, plan)
	-- A server still shut in a delivery container can't be picked up.
	build.openContainers(lot)
	emptyHands(lot)
	if next(plan.wanted) then
		build.lastText = "Tidying up the empty boxes"
		recycleBoxes(lot)
		build.lastText = "Buying the server parts"
	end
	local bought, why = buyMissing(lot, plan.wanted, build)
	if not bought then
		return false, why
	end
	-- The node's own box last: opening it puts the node in your hands, and
	-- full hands can't open the other boxes.
	local nodeId = plan.nodeId or "NodeN4"
	local parts = table.clone(plan.wanted)
	parts[nodeId] = nil
	unpackParts(lot, parts, build)
	if plan.wanted[nodeId] then
		unpackParts(lot, { [nodeId] = plan.wanted[nodeId] }, build)
	end
	local node = plan.building
	if not node then
		for _, item in ipairs(lot.Objects:GetChildren()) do
			local state = item:GetAttribute("State")
			if item:GetAttribute("PartId") == nodeId and item:GetAttribute("Rail") == nil and (state == "Loose" or state == "Held") then
				node = item
				break
			end
		end
	end
	if not node then
		return false, "The server node didn't arrive"
	end
	-- Opening its big box puts the node in your hands: set it on the floor.
	if node:GetAttribute("State") == "Held" then
		local down, downWhy = slideOut({ model = node })
		if not down then
			return false, downWhy
		end
	end
	-- Board, then what sits on it, then the cards, power, drive and fans.
	local order = { Motherboard = 1, Cpu = 2, Cooler = 3, Ram = 4, Gpu = 5, Psu = 6, Storage = 7, Fan = 8 }
	local steps = table.clone(plan.steps)
	for index, step in ipairs(steps) do
		step.rank = (order[partById[step.id] and partById[step.id].Kind or ""] or 9) * 100 + index
	end
	table.sort(steps, function(a, b)
		return a.rank < b.rank
	end)
	local machine = { model = node }
	for _, step in ipairs(steps) do
		local done = false
		for _, part in ipairs(machineParts(caseTree(node) or { Case = {} })) do
			if part.path == step.path and build.fits(part.id, step) then
				done = true
			end
		end
		if not done then
			build.lastText = "Fitting the " .. partName(step.id) .. " into the server"
			local ok, err = installStep(lot, machine, step)
			if not ok then
				return false, err
			end
		end
	end
	-- Into the rack.
	local uid = node:GetAttribute("Uid")
	local rail = node:GetAttribute("Rail") == nil and freeRail(lot, plan.rack)
	if node:GetAttribute("Rail") == nil and not rail then
		return false, "The server rack is full"
	end
	if node:GetAttribute("Rail") == nil then
		build.lastText = "Sliding the server into the rack"
		if node:GetAttribute("State") ~= "Held" then
			emptyHands(lot)
			STATE.clearTop(lot, node)
			walkNear(node, 4)
			invoke("PartIntent", "Take", uid)
			STATE.settle(function()
				return node:GetAttribute("State") == "Held"
			end, 0.5)
		end
		if node:GetAttribute("State") ~= "Held" then
			return false, "Couldn't pick the server up"
		end
		-- The rack's middle is not close enough. Stand at the face it looks out of.
		local look = plan.rack:GetPivot().LookVector
		local flatLook = Vector3.new(look.X, 0, look.Z)
		if flatLook.Magnitude < 0.1 then
			flatLook = Vector3.new(0, 0, -1)
		end
		flatLook = flatLook.Unit
		local size = plan.rack:GetExtentsSize()
		local half = math.abs(flatLook.X) * size.X / 2 + math.abs(flatLook.Z) * size.Z / 2
		local front = plan.rack:GetPivot().Position + flatLook * (half + 2)
		local _, code, err
		for _, gap in ipairs({ 3, 2, 1 }) do
			walkNear(front, gap)
			task.wait(0.35)
			_, code, err = invoke("PartIntent", "Rack", uid, plan.rack:GetAttribute("Uid"), rail)
			STATE.settle(function()
				return node:GetAttribute("Rail") ~= nil and node:GetAttribute("State") ~= "Held"
			end, 0.6)
			if node:GetAttribute("Rail") ~= nil then
				break
			end
			if not string.find(string.lower(tostring(err or code)), "far", 1, true) then
				break
			end
		end
		if node:GetAttribute("Rail") == nil then
			emptyHands(lot)
			return false, "Couldn't slide it into the rack: " .. tostring(err or code)
		end
	end
	-- A patch lead left hanging from the rack by a cut-off build: pull it out to reuse it.
	for _, cable in ipairs(lot.Cables:GetChildren()) do
		local id = cable:GetAttribute("CableId")
		local a, b = cable:FindFirstChild("EndA"), cable:FindFirstChild("EndB")
		if (id == "PatchPower" or id == "PatchNet" or id == "FiberLead") and a and b and (a:GetAttribute("State") == "Plugged") ~= (b:GetAttribute("State") == "Plugged") then
			local stuck = a:GetAttribute("State") == "Plugged" and a or b
			emptyHands(lot)
			walkNear(stuck, 4)
			invoke("PowerIntent", "Unplug", stuck:GetAttribute("Uid"))
			task.wait(0.5)
			emptyHands(lot)
		end
	end
	-- Patch leads: rack power strip and switch to the node.
	local used = usedPorts(lot)
	-- Next-gen servers take a fiber lead from the drop over their bay instead.
	local links = { { id = "PatchPower", rack = "Pdu", node = "Power", host = plan.rack }, { id = "PatchNet", rack = "Net", node = "Net", host = plan.rack } }
	if plan.fiber then
		local drops = lot.Building:FindFirstChild("FiberDrops")
		local drop = drops and drops:FindFirstChild("FDrop" .. tostring(plan.rack:GetAttribute("Bay")))
		if not drop then
			return false, "No fiber drop over the bay"
		end
		links[2] = { id = "FiberLead", rack = "", node = "Net", host = drop }
	end
	for _, lead in ipairs(links) do
		if not used[uid .. "/" .. lead.node] then
			build.lastText = "Plugging the server into the rack"
			local cable, leadWhy = getPatch(lot, lead.id, build)
			if not cable then
				return false, leadWhy
			end
			local a, b = cable:FindFirstChild("EndA"), cable:FindFirstChild("EndB")
			local source = a:GetAttribute("Fits") == "Sink" and b or a
			local sink = source == a and b or a
			local socket = node:FindFirstChild("Port_" .. lead.node, true)
			local port = freeRackPort(lead.host, lead.rack, socket and socket:IsA("Attachment") and socket.WorldPosition or nil)
			if not port then
				return false, "No free " .. lead.id .. " port for the server"
			end
			local okA, whyA = plugEnd(lot, source, lead.host, port)
			local okB, whyB = false, "rack end didn't go in"
			if okA then
				okB, whyB = plugEnd(lot, sink, node, lead.node)
			end
			if not okA or not okB then
				-- Don't leave it hanging from the rack, using up a socket.
				if source:GetAttribute("State") == "Plugged" and sink:GetAttribute("State") ~= "Plugged" then
					invoke("PowerIntent", "Unplug", source:GetAttribute("Uid"))
					task.wait(0.5)
				end
				emptyHands(lot)
				return false, "The patch lead didn't fit: " .. tostring(okA and whyB or whyA)
			end
		end
	end
	emptyHands(lot)
	powerOn(machine)
	if next(plan.wanted) then
		recycleBoxes(lot)
	end
	return node:GetAttribute("Running") == true, "It didn't switch on"
end

-- Ready-built servers -------------------------------------------------------------
-- Once you've built one by hand the shop sells the same server in one piece for
-- about a quarter more, several at a time. Orders as many as the racks, the room
-- and your cash can take. True while it's on that (or waiting for the van).
build.readyWait = 0
build.coming = 0
function build.readyNodes(lot, d, cash, room)
	build.coming = 0
	if not RACK_TIERS[tierName(d, lot)] or type(d.HandBuilt) ~= "table" or d.HandBuilt.RackNode == nil or os.clock() < build.readyWait then
		return false
	end
	local box, here
	for _, item in ipairs(lot.Objects:GetChildren()) do
		if item:GetAttribute("Kind") == "Box" and item:GetAttribute("Contains") == "NodeBuilt" and item:GetAttribute("Open") ~= true then
			box = box or item
		elseif item:GetAttribute("PartId") == "NodeN4" and (item:GetAttribute("Rail") == nil or item:GetAttribute("Running") ~= true) then
			here = true
		end
	end
	-- One's already here: the server builder finishes it and racks it.
	if here then
		return false
	end
	if box then
		build.planText = "Now: unpacking a ready-built server"
		STATE.clearTop(lot, box)
		walkNear(box, 4)
		invoke("PartIntent", "OpenBox", box:GetAttribute("Uid"))
		task.wait(0.8)
		return true
	end
	local coming = build.pending("NodeBuilt")
	if coming > 0 then
		build.coming = coming
		build.planText = string.format("Waiting for %d ready-built server%s", coming, coming == 1 and "" or "s")
		-- The next rack or AC can go up in the meantime.
		return "wait"
	end
	local recipe = build.recipe(4)
	if not recipe or recipe.watts <= 0 then
		return false
	end
	local loads = circuitLoads(lot)
	local rails = 0
	for _, rack in ipairs(boltedRacks(lot)) do
		local circuit = tonumber(rack:GetAttribute("PduCircuit"))
		if rackReady(rack) and rack:GetAttribute("PartId") ~= "RackR4L" and circuit then
			local free = tonumber(partById[rack:GetAttribute("PartId")] and partById[rack:GetAttribute("PartId")].Rails) or 4
			for _, item in ipairs(lot.Objects:GetChildren()) do
				if tonumber(item:GetAttribute("Rail")) and item:GetAttribute("On") == rack:GetAttribute("Uid") then
					free -= 1
				end
			end
			rails += math.clamp(math.floor((breakerCapacity(lot, circuit) - (loads[circuit] or 0)) / recipe.watts), 0, math.max(0, free))
		end
	end
	local each = recipe.cost * 1.3
	local many = math.min(rails, math.floor((room.cap - room.watts) / recipe.watts), math.floor(cash / each), 4)
	if many <= 0 then
		return false
	end
	build.planText = string.format("Now: buying %d ready-built server%s (+%d TF)", many, many == 1 and "" or "s", many * recipe.tf)
	local ok, why = buy("NodeBuilt", many)
	if not ok and many > 1 then
		many = 1
		ok, why = buy("NodeBuilt", 1)
	end
	if not ok then
		-- Build them from parts instead.
		build.lastText = "Couldn't buy a ready-built server: " .. tostring(why)
		build.readyWait = os.clock() + 300
		return false
	end
	build.spent = (build.spent or 0) + recipe.cost * 1.25 * many
	build.lastText = string.format("Ordered %d ready-built server%s", many, many == 1 and "" or "s")
	noteActivity(build.lastText)
	-- Their leads come in the same van.
	for _, id in ipairs({ "PatchPower", "PatchNet" }) do
		local spare = build.pending(id)
		for _, cable in ipairs(lot.Cables:GetChildren()) do
			local a, b = cable:FindFirstChild("EndA"), cable:FindFirstChild("EndB")
			if cable:GetAttribute("CableId") == id and a and b and a:GetAttribute("State") ~= "Plugged" and b:GetAttribute("State") ~= "Plugged" then
				spare += 1
			end
		end
		if spare < many then
			buy(id, many - spare)
		end
	end
	return true
end

-- Desktop PCs once the servers run -------------------------------------------------
-- Half-built PCs, PCs no socket can power, and the loose desktop parts nobody has
-- touched for 5 minutes only get in the way of the racks. Running PCs stay, and so
-- does anything won, given or bought for Robux.
build.idleSeen = {}
function build.clearDesktops(lot, blocked)
	local running4 = 0
	for _, machine in ipairs(machines(lot)) do
		if build.isServer(machine.model) and machine.model:GetAttribute("Running") == true then
			running4 += 1
		end
	end
	if running4 == 0 then
		return false
	end
	local keep = { NodeN4 = true, RackR4 = true }
	for _, class in pairs(Core.Machines and type(Core.Machines.Classes) == "table" and Core.Machines.Classes or {}) do
		local case = partById[class.Case]
		if case and case.Form == "Server" then
			for _, part in ipairs(class.Parts or {}) do
				keep[part.Part] = true
			end
		end
	end
	local function plain(id)
		local def = partById[id]
		return def ~= nil and not def.Exclusive and def.Sold ~= false and (tonumber(def.Price) or 0) > 0
	end
	local desktop = { Gpu = true, Ram = true, Cpu = true, Psu = true, Motherboard = true, Cooler = true, Fan = true, Storage = true }
	local now, used, sold = os.clock(), usedPorts(lot), 0
	for _, item in ipairs(lot.Objects:GetChildren()) do
		local uid = item:GetAttribute("Uid")
		local case = item:GetAttribute("HostKind") == "Machine"
		local box = item:GetAttribute("Kind") == "Box"
		local id = box and item:GetAttribute("Open") ~= true and item:GetAttribute("Contains") or not box and item:GetAttribute("PartId") or nil
		local def = partById[id]
		local idle = false
		if def and uid and item:GetAttribute("State") == "Loose" and item:GetAttribute("Rail") == nil and not keep[id] and plain(id) then
			if case then
				idle = def.Kind == "Case" and not build.isServer(item) and item:GetAttribute("Running") ~= true and (blocked or (item:GetAttribute("Need") ~= "NoPower" and item:GetAttribute("Need") ~= "NoNetwork")) and not (used[uid .. "/Power"] and used[uid .. "/Net"])
				local tree = caseTree(item)
				for _, part in ipairs(tree and machineParts(tree) or {}) do
					if not plain(part.id) and partById[part.id] and partById[part.id].Exclusive then
						idle = false
					end
				end
			else
				idle = desktop[def.Kind] == true or (box and def.Kind == "Case" and def.Form ~= "Server")
			end
		end
		if not idle then
			build.idleSeen[uid or ""] = nil
		else
			build.idleSeen[uid] = build.idleSeen[uid] or now
			if now - build.idleSeen[uid] > 300 and sold < 12 and running() then
				emptyHands(lot)
				STATE.clearTop(lot, item)
				walkNear(item, 4)
				local _, value = invoke("ShopIntent", "Sell", uid)
				STATE.settle(function()
					return item.Parent == nil
				end, 0.6)
				if not item.Parent then
					sold += 1
					rig.sold += tonumber(value) or 0
				else
					-- Wouldn't sell: don't keep walking back to it.
					build.idleSeen[uid] = now + 900
				end
			end
		end
	end
	if sold > 0 then
		recycleBoxes(lot)
		build.lastText = string.format("Sold %d old PC part%s the servers don't need", sold, sold == 1 and "" or "s")
		noteActivity(build.lastText)
	end
	return sold > 0
end

-- Room for more servers ---------------------------------------------------------
-- When the racks are full or the room is too hot: a computer-room AC on a cooling
-- pad, then another rack in a free row A bay (one with nothing on its drop).
local growOrderedAt = {}
local NODE_SAVINGS = 150000

local function waitFor(find, seconds, counter, text)
	local started = os.clock()
	while os.clock() - started < seconds and running() do
		local found = find()
		if found then
			return found
		end
		counter.lastText = text
		task.wait(0.2)
	end
	return nil
end

local function roomAcs(lot)
	local list = {}
	for _, folder in ipairs({ lot.Cables, lot.Objects }) do
		for _, item in ipairs(folder:GetChildren()) do
			if item:GetAttribute("Kind") == "RoomAC" then
				table.insert(list, item)
			end
		end
	end
	return list
end

-- Cooling pads, each with the HVAC socket beside it (Pad1 -> AcPad1).
local function acPads(lot)
	local pads = {}
	local holder = lot.Building:FindFirstChild("CoolingPads", true)
	local outlets = lot.Building:FindFirstChild("Outlets")
	for _, item in ipairs(holder and holder:GetDescendants() or {}) do
		if item:IsA("Attachment") and string.match(item.Name, "^Pad%d+$") then
			local socket = outlets and outlets:FindFirstChild("Ac" .. item.Name)
			if socket then
				table.insert(pads, { pad = item, socket = socket })
			end
		end
	end
	table.sort(pads, function(a, b)
		return a.pad.Name < b.pad.Name
	end)
	return pads
end

local function padOf(lot, ac)
	for _, entry in ipairs(acPads(lot)) do
		if flat(entry.pad.WorldPosition, ac:GetPivot().Position) < 1.5 then
			return entry
		end
	end
	return nil
end

local function freePad(lot)
	for _, entry in ipairs(acPads(lot)) do
		local taken = entry.socket:FindFirstChild("Port_1") and entry.socket.Port_1:GetAttribute("Plugged") ~= nil
		for _, ac in ipairs(roomAcs(lot)) do
			if flat(entry.pad.WorldPosition, ac:GetPivot().Position) < 1.5 then
				taken = true
			end
		end
		if not taken then
			return entry
		end
	end
	return nil
end

local function acWorking(ac)
	local plug = ac:FindFirstChild("EndA", true)
	return ac:GetAttribute("Switch") == true and plug ~= nil and plug:GetAttribute("State") == "Plugged"
end

-- Rolls the AC onto a pad, plugs it into the pad's socket and switches it on.
local function setUpAc(lot, ac, counter)
	local uid = ac:GetAttribute("Uid")
	local spot = padOf(lot, ac)
	if not spot then
		spot = freePad(lot)
		if not spot then
			return false, "No free cooling pad"
		end
		counter.lastText = "Rolling the AC onto a cooling pad"
		if ac:GetAttribute("State") ~= "Held" then
			emptyHands(lot)
			walkNear(ac, 4)
			invoke("PowerIntent", "Take", uid)
			task.wait(0.5)
		end
		if ac:GetAttribute("State") ~= "Held" then
			return false, "Couldn't take hold of the AC"
		end
		-- Its back to the wall: the pad's front faces into the room.
		local look = spot.pad.WorldCFrame.LookVector
		local face = Vector3.new(look.X, 0, look.Z).Unit
		local at = spot.pad.WorldPosition + Vector3.new(0, ac:GetExtentsSize().Y * 0.5, 0)
		walkNear(spot.pad.WorldPosition + face * 5, 1)
		local _, code, why = invoke("PowerIntent", "PutDown", uid, CFrame.lookAt(at, at - face))
		task.wait(0.7)
		if ac:GetAttribute("State") == "Held" or not padOf(lot, ac) then
			emptyHands(lot)
			return false, "The AC didn't go on the pad: " .. tostring(why or code)
		end
	end
	local plug = ac:FindFirstChild("EndA", true)
	if plug and plug:GetAttribute("State") ~= "Plugged" then
		counter.lastText = "Plugging the AC in"
		local ok, why = plugEnd(lot, plug, spot.socket, "1")
		if not ok then
			emptyHands(lot)
			return false, "The AC plug didn't fit: " .. tostring(why)
		end
	end
	if ac:GetAttribute("Switch") ~= true then
		counter.lastText = "Switching the AC on"
		walkNear(ac, 4)
		invoke("PowerIntent", "Switch", uid)
		task.wait(0.8)
	end
	return acWorking(ac), "The AC didn't switch on"
end

local function crateOf(lot, id)
	for _, item in ipairs(lot.Objects:GetChildren()) do
		if item:GetAttribute("Kind") == "Box" and item:GetAttribute("Contains") == id and item:GetAttribute("Open") ~= true then
			return item
		end
	end
	return nil
end

-- Big orders come by truck in a container at the dock: nothing inside can be
-- touched until it's opened. It drives off by itself once it's empty.
function build.openContainers(lot)
	for _, item in ipairs(lot.Objects:GetChildren()) do
		if item:GetAttribute("PartId") == "Box_Container" and item:GetAttribute("Open") ~= true then
			emptyHands(lot)
			walkNear(item, 4)
			invoke("PartIntent", "OpenBox", item:GetAttribute("Uid"))
			if not STATE.settle(function()
				return item.Parent == nil or item:GetAttribute("Open") == true
			end, 1.5) and item.Parent and item:GetAttribute("Open") ~= true then
				-- Too big to reach from its middle: go to what's inside it.
				for _, load in ipairs(lot.Objects:GetChildren()) do
					if load:GetAttribute("On") == item:GetAttribute("Uid") and item:GetAttribute("Open") ~= true then
						walkNear(load, 3)
						invoke("PartIntent", "OpenBox", item:GetAttribute("Uid"))
						task.wait(0.6)
					end
				end
			end
		end
	end
end

local function looseRack(lot)
	for _, item in ipairs(lot.Objects:GetChildren()) do
		if item:GetAttribute("Kind") == "Rack" and item:GetAttribute("Bolted") ~= true then
			return item
		end
	end
	return nil
end

-- A bay with no rack in it and a live power feed. Row A first, then B, C...
-- A tap that is not live yet (rows C onward, until the electrician wires the pod) is skipped.
local function freeBay(lot, liquid)
	local paint = STATE.floorPaint(lot)
	local outlets = lot.Building:FindFirstChild("Outlets")
	local marks = {}
	local taps = lot.Building:FindFirstChild("Taps")
	for _, mark in ipairs(paint and paint:GetChildren() or {}) do
		if string.match(mark.Name, "^Bay_[A-L]%d+$") then
			table.insert(marks, mark)
		end
	end
	table.sort(marks, function(a, b)
		local la, na = string.match(a.Name, "^Bay_(%a)(%d+)$")
		local lb, nb = string.match(b.Name, "^Bay_(%a)(%d+)$")
		if la ~= lb then
			return (la or "") < (lb or "")
		end
		return (tonumber(na) or 0) < (tonumber(nb) or 0)
	end)
	local racksIn = {}
	for _, rack in ipairs(boltedRacks(lot)) do
		table.insert(racksIn, { bay = rack:GetAttribute("Bay"), at = rack:GetPivot().Position })
	end
	for _, mark in ipairs(marks) do
		local bay = string.sub(mark.Name, 5)
		local drop = outlets and outlets:FindFirstChild("Drop" .. bay)
		local tap = taps and taps:FindFirstChild("Tap" .. bay)
		local cools = not liquid
		if liquid then
			local ctaps = lot.Building:FindFirstChild("CTaps")
			local ctap = ctaps and ctaps:FindFirstChild("CTap" .. bay)
			cools = ctap ~= nil and ctap:GetAttribute("Live") == true
		end
		-- No drop and no live overhead tap: this bay has nothing to power a rack.
		if cools and (drop or (tap and tap:GetAttribute("Live") == true)) then
		-- At the desert hall only the bay kept for you: the technicians have the rest.
		local busy = build.hall ~= nil and build.hall.only ~= nil and build.hall.only ~= bay
		for _, child in ipairs(drop and drop:GetDescendants() or {}) do
			if child:IsA("Attachment") and child:GetAttribute("Plugged") ~= nil then
				busy = true
			end
		end
		local at = mark:GetPivot().Position
		for _, rack in ipairs(racksIn) do
			if rack.bay == bay or flat(rack.at, at) < 3 then
				busy = true
			end
		end
		if not busy then
			return mark, drop
		end
		end
	end
	return nil
end

-- Where a rack stands in its bay: copied from a rack already bolted in (the
-- game says "Not steady there" half a stud out).
local function rackSpot(lot, mark)
	local paint = STATE.floorPaint(lot)
	for _, rack in ipairs(boltedRacks(lot)) do
		local own = paint and paint:FindFirstChild("Bay_" .. tostring(rack:GetAttribute("Bay")))
		if own then
			return mark:GetPivot() * own:GetPivot():ToObjectSpace(rack:GetPivot())
		end
	end
	return mark:GetPivot() * CFrame.new(0, 3.19, 0.5) * CFrame.Angles(0, math.pi, 0)
end

-- A PC standing in the bay, or just beside it, moves out into the aisle.
-- A rack is about 4 studs across. A PC 5 studs from the mark still sits under
-- a foot, and the game then says "Not steady there".
local function clearBay(lot, mark)
	local center = mark:GetPivot().Position
	local clear = 6.5
	for _, machine in ipairs(machines(lot)) do
		local model = machine.model
		local uid = model:GetAttribute("Uid")
		if not build.isServer(model) and model:GetAttribute("Rail") == nil and flat(model:GetPivot().Position, center) < clear then
			-- Picking it up pulls both ends of its leads: note where each went.
			local leads = {}
			for _, cable in ipairs(lot.Cables:GetChildren()) do
				local a, b = cable:FindFirstChild("EndA"), cable:FindFirstChild("EndB")
				for _, pair in ipairs({ { a, b }, { b, a } }) do
					local mine, other = pair[1], pair[2]
					local port = mine and mine:GetAttribute("Port")
					if other and type(port) == "string" and string.sub(port, 1, #uid + 1) == uid .. "/" then
						local far = other:GetAttribute("Port")
						local hostName = type(far) == "string" and string.match(far, "^([^/]+)/")
						local host = hostName and (lot.Cables:FindFirstChild(hostName) or lot.Objects:FindFirstChild(hostName) or lot.Building:FindFirstChild(hostName, true))
						table.insert(leads, { plug = mine, port = string.sub(port, #uid + 2), far = other, host = host, hostPort = type(far) == "string" and string.match(far, "([^/]+)$") or nil })
					end
				end
			end
			local base = model:GetPivot()
			emptyHands(lot)
			walkNear(model, 4)
			invoke("PartIntent", "Take", uid)
			task.wait(0.5)
			if model:GetAttribute("State") ~= "Held" then
				return false, "Couldn't move the PC out of the bay"
			end
			-- The aisle in front of the bay first (away from the drop); between two
			-- racks the PC's own sockets end up blocked ("No room for the plug").
			local outlets = lot.Building:FindFirstChild("Outlets")
			local drop = outlets and outlets:FindFirstChild("Drop" .. string.sub(mark.Name, 5))
			local back = drop and Vector3.new(drop:GetPivot().Position.X - center.X, 0, drop:GetPivot().Position.Z - center.Z) or Vector3.new(0, 0, 1)
			local front = back.Magnitude > 0.1 and -back.Unit or Vector3.new(0, 0, -1)
			local side = Vector3.new(-front.Z, 0, front.X)
			local spots = {}
			for _, ahead in ipairs({ 8, 10.5, 13 }) do
				for _, across in ipairs({ 0, 3, -3, 6, -6 }) do
					local at = center + front * ahead + side * across
					table.insert(spots, Vector3.new(at.X, base.Position.Y, at.Z))
				end
			end
			local function replug()
				for _, lead in ipairs(leads) do
					if lead.host and lead.hostPort then
						plugEnd(lot, lead.far, lead.host, lead.hostPort)
					end
					plugEnd(lot, lead.plug, model, lead.port)
				end
				for _, lead in ipairs(leads) do
					if lead.plug:GetAttribute("State") ~= "Plugged" then
						return false
					end
				end
				return true
			end
			local settled = false
			for _, at in ipairs(spots) do
				if not settled then
					if model:GetAttribute("State") ~= "Held" then
						-- Its leads didn't fit here: pick it up again (that pulls them).
						emptyHands(lot)
						walkNear(model, 4)
						invoke("PartIntent", "Take", uid)
						task.wait(0.5)
					end
					if model:GetAttribute("State") == "Held" then
						walkNear(at, 2.5)
						invoke("PartIntent", "PutDown", uid, CFrame.new(at) * base.Rotation)
						task.wait(0.6)
						if model:GetAttribute("State") ~= "Held" then
							settled = replug()
						end
					end
				end
			end
			if model:GetAttribute("State") == "Held" then
				emptyHands(lot)
			end
			if model:GetAttribute("State") == "Held" or flat(model:GetPivot().Position, center) < clear then
				return false, "No room to move the PC out of the bay"
			end
			emptyHands(lot)
			powerOn(machine)
			noteActivity("Moved a PC out of rack bay " .. string.sub(mark.Name, 5))
		end
	end
	-- A spare splitter, or a lead with one end loose, lying in the bay makes the
	-- rack "not steady". A lead that still feeds a running PC stays put.
	-- Plugs into a splitter can sit on a lead whose own body is outside the bay,
	-- and Take then answers "Unplug what is in it first".
	local function feedsRunning(cable)
		for _, plug in ipairs(cable:GetDescendants()) do
			if plug:GetAttribute("Kind") == "Plug" and plug:GetAttribute("State") == "Plugged" then
				local hostUid = string.match(tostring(plug:GetAttribute("Port") or ""), "^([^/]+)")
				for _, machine in ipairs(machines(lot)) do
					if machine.model:GetAttribute("Uid") == hostUid and machine.model:GetAttribute("Running") == true then
						return true
					end
				end
			end
		end
		return false
	end
	local function inBay(cable)
		return cable:GetAttribute("Fixed") ~= true and flat(cable:GetPivot().Position, center) < clear
	end
	for _, cable in ipairs(lot.Cables:GetChildren()) do
		local uid = cable:GetAttribute("Uid")
		if inBay(cable) and not feedsRunning(cable) and type(uid) == "string" then
			for _, other in ipairs(lot.Cables:GetChildren()) do
				if other ~= cable and not feedsRunning(other) then
					for _, plug in ipairs(other:GetDescendants()) do
						local port = plug:GetAttribute("Port")
						if plug:GetAttribute("Kind") == "Plug" and plug:GetAttribute("State") == "Plugged" and type(port) == "string" and string.sub(port, 1, #uid + 1) == uid .. "/" then
							local intent = plug:GetAttribute("Intent")
							intent = type(intent) == "string" and intent ~= "" and intent or "PowerIntent"
							emptyHands(lot)
							walkNear(plug, 3)
							invoke(intent, "Unplug", plug:GetAttribute("Uid"))
							task.wait(0.4)
							emptyHands(lot)
						end
					end
				end
			end
		end
	end
	for _, cable in ipairs(lot.Cables:GetChildren()) do
		if inBay(cable) and not feedsRunning(cable) then
			local pluggedEnd, looseEnd
			for _, plug in ipairs(cable:GetDescendants()) do
				if plug:GetAttribute("Kind") == "Plug" then
					if plug:GetAttribute("State") == "Plugged" then
						pluggedEnd = plug
					else
						looseEnd = plug
					end
				end
			end
			if pluggedEnd and looseEnd then
				local intent = pluggedEnd:GetAttribute("Intent")
				intent = type(intent) == "string" and intent ~= "" and intent or "PowerIntent"
				emptyHands(lot)
				walkNear(pluggedEnd, 3)
				invoke(intent, "Unplug", pluggedEnd:GetAttribute("Uid"))
				task.wait(0.4)
				emptyHands(lot)
			end
			local uid = cable:GetAttribute("Uid")
			local stillUsed = false
			for _, other in ipairs(lot.Cables:GetChildren()) do
				if other ~= cable then
					for _, plug in ipairs(other:GetDescendants()) do
						local port = plug:GetAttribute("Port")
						if plug:GetAttribute("State") == "Plugged" and type(port) == "string" and string.sub(port, 1, #uid + 1) == uid .. "/" then
							stillUsed = true
						end
					end
				end
			end
			if not stillUsed then
				local base = cable:GetPivot()
				emptyHands(lot)
				walkNear(cable, 4)
				invoke("PowerIntent", "Take", uid)
				task.wait(0.4)
				if cable:GetAttribute("State") == "Held" then
					local at = center + Vector3.new(0, 0, -12)
					walkNear(at, 2)
					invoke("PowerIntent", "PutDown", uid, CFrame.new(at.X, base.Position.Y, at.Z) * base.Rotation)
					task.wait(0.4)
				end
				emptyHands(lot)
			end
		end
	end
	return true
end

-- Where the new rack's network lead goes: a free router port, else a spare
-- port on a rack's own switch (one its empty rails won't need).
local function uplinkTarget(lot, d, rack)
	-- The big warehouse has a net box over each row, not one router. Use the
	-- closest free port a 24-stud lead can reach.
	local from = rack:GetPivot().Position
	for _, child in ipairs(rack:GetDescendants()) do
		if child.Name == "Port_Up1" then
			from = child.WorldPosition
		end
	end
	local used = usedPorts(lot)
	local bestHost, bestPort, bestDist
	local building = lot:FindFirstChild("Building")
	for _, item in ipairs(building and building:GetDescendants() or {}) do
		if item:GetAttribute("HostKind") == "Router" then
			for _, child in ipairs(item:GetDescendants()) do
				local key = string.match(child.Name, "^Port_(%d+)$")
				if key and child:GetAttribute("PortType") == "Net" and child:GetAttribute("Plugged") == nil and not used[item.Name .. "/" .. key] then
					local dist = (child.WorldPosition - from).Magnitude
					if dist <= 23 and (not bestDist or dist < bestDist) then
						bestHost, bestPort, bestDist = item, key, dist
					end
				end
			end
		end
	end
	if bestHost then
		return bestHost, bestPort
	end
	local router, port = freeRouterPort(lot, d)
	if router then
		return router, port
	end
	for _, other in ipairs(boltedRacks(lot)) do
		if other ~= rack and rackReady(other) then
			local def = partById[other:GetAttribute("PartId")]
			local railsLeft = 0
			for rail = 1, tonumber(def and def.Rails) or 4 do
				local taken = false
				for _, item in ipairs(lot.Objects:GetChildren()) do
					if tonumber(item:GetAttribute("Rail")) == rail and item:GetAttribute("On") == other:GetAttribute("Uid") then
						taken = true
					end
				end
				if not taken then
					railsLeft += 1
				end
			end
			local free = {}
			for _, child in ipairs(other:GetDescendants()) do
				if child:IsA("Attachment") and string.match(child.Name, "^Port_Net%d+$") and child:GetAttribute("Plugged") == nil then
					table.insert(free, string.sub(child.Name, 6))
				end
			end
			table.sort(free)
			if #free > railsLeft then
				return other, free[#free]
			end
		end
	end
	return nil
end

-- Buys (if need be), bolts in, powers and links a rack. Picks up where it
-- left off: a crate on the way, a rack on the floor, a rack with no cord.
local function setUpRack(lot, d, counter, kind, target)
	kind = kind or "RackR4"
	local rack = target or looseRack(lot)
	if not rack then
		for _, item in ipairs(boltedRacks(lot)) do
			-- At the desert hall the technicians' racks are theirs.
			local only = build.hall and build.hall.only
			if not rackReady(item) and (not only or item:GetAttribute("Bay") == only) then
				rack = item
			end
		end
	end
	if not rack then
		local crate = crateOf(lot, kind)
		if not crate then
			if os.clock() - (growOrderedAt[kind] or -math.huge) < 300 then
				counter.lastText = "Waiting for the rack"
				return false, nil
			end
			-- One may still be in the van from before a reload.
			if build.pending(kind) == 0 then
				counter.lastText = "Ordering a server rack"
				local ok, why = buy(kind)
				if not ok then
					return false, "Couldn't buy the rack: " .. tostring(why)
				end
				counter.spent = (counter.spent or 0) + (tonumber(partById[kind] and partById[kind].Price) or 0)
				-- Its cord and network lead come in the same van.
				if #lot.Cables:GetChildren() < 60 and kind == "RackR4" then
					for _, id in ipairs({ "RackCord", "NetLeadLong" }) do
						if build.pending(id) == 0 and not build.spareLead(lot, id) then
							buy(id)
						end
					end
				end
			end
			growOrderedAt[kind] = os.clock()
			crate = waitFor(function()
				return crateOf(lot, kind) or looseRack(lot)
			end, 180, counter, "Waiting for the rack")
			if not crate then
				return false, "The rack didn't arrive"
			end
		end
		if crate:GetAttribute("Kind") == "Box" then
			counter.lastText = "Opening the rack crate"
			build.openContainers(lot)
			emptyHands(lot)
			walkNear(crate, 4)
			invoke("PartIntent", "OpenBox", crate:GetAttribute("Uid"))
		end
		rack = waitFor(function()
			return looseRack(lot)
		end, 10, counter, "Opening the rack crate")
		if not rack then
			return false, "The rack crate didn't open"
		end
	end
	if rack:GetAttribute("Bolted") ~= true then
		local mark = freeBay(lot, rack:GetAttribute("PartId") == "RackR4L")
		if not mark then
			return false, "No free rack bay"
		end
		counter.lastText = "Clearing rack bay " .. string.sub(mark.Name, 5)
		-- A rack in your hands blocks picking up whatever is sitting in the bay.
		-- Set it down off the marks first. Putting it on a mark is what bolts it,
		-- and that is what fails while the bay is occupied.
		if rack:GetAttribute("State") == "Held" then
			local aside = mark:GetPivot().Position + Vector3.new(0, 0, -14)
			local cf = CFrame.new(aside + Vector3.new(0, rack:GetExtentsSize().Y / 2, 0))
			walkNear(aside, 3)
			invoke("PartIntent", "PutDown", rack:GetAttribute("Uid"), cf)
			task.wait(0.5)
			if rack:GetAttribute("State") == "Held" then
				invoke("PartIntent", "Drop", rack:GetAttribute("Uid"))
				task.wait(0.4)
			end
		end
		local cleared, clearWhy = clearBay(lot, mark)
		if not cleared then
			return false, clearWhy
		end
		counter.lastText = "Rolling the rack into bay " .. string.sub(mark.Name, 5)
		local uid = rack:GetAttribute("Uid")
		emptyHands(lot)
		STATE.clearTop(lot, rack)
		walkNear(rack, 5)
		invoke("PartIntent", "Take", uid)
		STATE.settle(function()
			return rack:GetAttribute("State") == "Held"
		end, 0.5)
		if rack:GetAttribute("State") ~= "Held" then
			return false, "Couldn't take hold of the rack"
		end
		local spot = rackSpot(lot, mark)
		local code, why
		for _, gap in ipairs({ 5, 4, 6.5 }) do
			if rack:GetAttribute("Bolted") ~= true and rack:GetAttribute("State") == "Held" then
				walkNear(spot.Position + spot.LookVector * gap, 1)
				_, code, why = invoke("PartIntent", "PutDown", uid, spot)
				STATE.settle(function()
					return rack:GetAttribute("Bolted") == true
				end, 1)
			end
		end
		if rack:GetAttribute("Bolted") ~= true then
			emptyHands(lot)
			return false, "The rack didn't bolt in: " .. tostring(why or code)
		end
		noteActivity("Bolted a server rack into bay " .. string.sub(mark.Name, 5))
		growOrderedAt[rack:GetAttribute("PartId") or kind] = nil
	end
	if rack:GetAttribute("PduLive") ~= true then
		local bay = tostring(rack:GetAttribute("Bay"))
		local outlets = lot.Building:FindFirstChild("Outlets")
		local drop = outlets and outlets:FindFirstChild("Drop" .. bay)
		local taps = lot.Building:FindFirstChild("Taps")
		local tap = taps and taps:FindFirstChild("Tap" .. bay)
		local feed = drop or tap
		if not feed then
			return false, "No power feed over the bay"
		end
		counter.lastText = tap and "Plugging the rack into the power tap" or "Plugging the rack cord in"
		-- A move leaves the cord in the rack and the other end loose.
		local cord
		local uid = rack:GetAttribute("Uid")
		for _, cable in ipairs(lot.Cables:GetChildren()) do
			if cable:GetAttribute("CableId") == "RackCord" then
				local ea, eb = cable:FindFirstChild("EndA"), cable:FindFirstChild("EndB")
				for _, plug in ipairs({ ea, eb }) do
					local port = plug and plug:GetAttribute("Port")
					-- Or a cut-off build left it in the feed with the rack end loose.
					if type(port) == "string" and (string.find(port, uid .. "/Pdu/PduIn", 1, true) or string.find(port, feed.Name .. "/", 1, true)) then
						cord = cable
					end
				end
			end
		end
		if not cord then
			local cordWhy
			cord, cordWhy = getPatch(lot, "RackCord", counter)
			if not cord then
				return false, cordWhy
			end
		end
		local a, b = cord:FindFirstChild("EndA"), cord:FindFirstChild("EndB")
		local source = a:GetAttribute("Fits") == "Sink" and b or a
		local sink = source == a and b or a
		local okA, whyA = plugEnd(lot, source, feed, "1")
		local okB, whyB = false, "drop end didn't go in"
		if okA then
			okB, whyB = plugEnd(lot, sink, rack, "PduIn")
		end
		emptyHands(lot)
		if not okA or not okB then
			return false, "The rack cord didn't fit: " .. tostring(okA and whyB or whyA)
		end
		STATE.settle(function()
			return rack:GetAttribute("PduLive") == true
		end, 1.5)
	end
	if rack:GetAttribute("Uplinked") ~= true and not rackReady(rack) then
		local host, port = uplinkTarget(lot, d, rack)
		if not host then
			return false, "No free network port for the rack (router and rack switches are full)"
		end
		counter.lastText = "Linking the rack to the network"
		local function socketPos(model, name)
			for _, child in ipairs(model:GetDescendants()) do
				if child.Name == "Port_" .. tostring(name) then
					return child.WorldPosition
				end
			end
			return model:GetPivot().Position
		end
		-- Up1 already has a lead and the other end is loose (a new lead
		-- can't go in the same socket). A short lead from the far bay
		-- doesn't reach the router: pull it and use a long one.
		local hanging, upUid, upPos
		for _, child in ipairs(rack:GetDescendants()) do
			if child.Name == "Port_Up1" then
				upUid = child:GetAttribute("Plugged")
				upPos = child.WorldPosition
			end
		end
		local need = ((upPos or rack:GetPivot().Position) - socketPos(host, port)).Magnitude + 1
		local hungCable
		if upUid then
			for _, cable in ipairs(lot.Cables:GetChildren()) do
				local a, b = cable:FindFirstChild("EndA"), cable:FindFirstChild("EndB")
				if a and b and (a:GetAttribute("Uid") == upUid or b:GetAttribute("Uid") == upUid) then
					hungCable = cable
					hanging = a:GetAttribute("State") ~= "Plugged" and a or b:GetAttribute("State") ~= "Plugged" and b or nil
				end
			end
		end
		if hungCable and (tonumber(hungCable:GetAttribute("Length")) or 0) + 0.25 < need then
			walkNear(rack, 5)
			invoke("PowerIntent", "Unplug", upUid)
			task.wait(0.4)
			hanging = nil
		end
		local okA, whyA = true, nil
		local okB, whyB
		if hanging then
			okB, whyB = plugEnd(lot, hanging, host, port)
		else
			-- A lead lying under a rack can't be picked up. Try the ones in
			-- the open, shortest first, and buy a long one only if none fit.
			local failed = {}
			local function candidates()
				local list = {}
				for _, cable in ipairs(lot.Cables:GetChildren()) do
					local id = cable:GetAttribute("CableId")
					local a, b = cable:FindFirstChild("EndA"), cable:FindFirstChild("EndB")
					local size = tonumber(cable:GetAttribute("Length")) or 0
					if not failed[cable] and (id == "NetLead" or id == "NetLeadLong") and a and b and a:GetAttribute("State") ~= "Plugged" and b:GetAttribute("State") ~= "Plugged" and size + 0.25 >= need then
						local buried = false
						for _, plug in ipairs({ a, b }) do
							local at = plug:GetPivot().Position
							if at.Y < 1.2 then
								for _, other in ipairs(boltedRacks(lot)) do
									if flat(at, other:GetPivot().Position) < 3 then
										buried = true
									end
								end
							end
						end
						if not buried then
							table.insert(list, cable)
						end
					end
				end
				table.sort(list, function(p, q)
					return (tonumber(p:GetAttribute("Length")) or 0) < (tonumber(q:GetAttribute("Length")) or 0)
				end)
				return list
			end
			local lead
			for _, cable in ipairs(candidates()) do
				local trial, trialWhy = plugEnd(lot, cable:FindFirstChild("EndA"), rack, "Up1")
				if trial then
					lead = cable
					okA = true
					break
				end
				failed[cable] = true
				whyA = trialWhy
				emptyHands(lot)
			end
			if not lead then
				local bought, buyWhy = true, nil
				if build.pending("NetLeadLong") == 0 then
					bought, buyWhy = buy("NetLeadLong")
				end
				if not bought then
					return false, "Couldn't buy a lead: " .. tostring(buyWhy)
				end
				counter.spent = (counter.spent or 0) + 14
				lead = waitFor(function()
					return candidates()[1]
				end, 120, counter, "Waiting for the lead to arrive")
				if not lead then
					return false, "The lead didn't arrive"
				end
				okA, whyA = plugEnd(lot, lead:FindFirstChild("EndA"), rack, "Up1")
			end
			whyB = "rack end didn't go in"
			if okA and lead then
				okB, whyB = plugEnd(lot, lead:FindFirstChild("EndB"), host, port)
				if not okB and lead:FindFirstChild("EndA"):GetAttribute("State") == "Plugged" then
					invoke("PowerIntent", "Unplug", lead.EndA:GetAttribute("Uid"))
					task.wait(0.3)
				end
			end
		end
		emptyHands(lot)
		if not okA or not okB then
			return false, "The rack's network lead didn't fit: " .. tostring(okA and whyB or whyA)
		end
		STATE.settle(function()
			return rack:GetAttribute("Uplinked") == true
		end, 1.5)
	end
	return rackReady(rack), "The rack isn't live yet"
end

-- A move brings the racks along with their servers in, but unplugged. Nothing earns
-- until they're wired, so this goes before everything else. It needs no running
-- server to copy (they're all off) and no electrician.
build.rewire = { skip = {}, ordered = {} }
function build.rewire.list(lot)
	local list = {}
	if LocalPlayer:GetAttribute("SiteLive") == "Desert" then
		return list
	end
	for _, rack in ipairs(boltedRacks(lot)) do
		local uid = rack:GetAttribute("Uid")
		if uid and not rackReady(rack) and os.clock() >= (build.rewire.skip[uid] or 0) then
			for _, item in ipairs(lot.Objects:GetChildren()) do
				if item:GetAttribute("Rail") ~= nil and item:GetAttribute("On") == uid then
					table.insert(list, rack)
					break
				end
			end
		end
	end
	return list
end
-- One order per rack up front, so it isn't a van trip for each one. Loose leads
-- don't count: the ones under a rack can't be picked up, and a new one is $14.
function build.rewire.orderLeads(lot, list)
	local need = { NetLeadLong = 0, RackCord = 0 }
	for _, rack in ipairs(list) do
		local uid = rack:GetAttribute("Uid")
		local fresh = not build.rewire.ordered[uid]
		build.rewire.ordered[uid] = true
		for _, child in ipairs(fresh and rack:GetDescendants() or {}) do
			if child:GetAttribute("Plugged") == nil then
				if child.Name == "Port_Up1" and rack:GetAttribute("Uplinked") ~= true then
					need.NetLeadLong += 1
				elseif child.Name == "Port_PduIn" and rack:GetAttribute("PduLive") ~= true then
					need.RackCord += 1
				end
			end
		end
	end
	for id, count in pairs(need) do
		for _ = 1, math.min(count - build.pending(id), 8) do
			if not running() or not buy(id) then
				break
			end
		end
	end
end
-- One rack. True when it did something (or the next one is waiting).
function build.rewire.step(lot, d)
	local list = build.rewire.list(lot)
	if #list == 0 then
		return false
	end
	build.planText = string.format("Now: plugging the racks back in (%d to go)", #list)
	build.rewire.orderLeads(lot, list)
	local rack = list[1]
	local bay = tostring(rack:GetAttribute("Bay"))
	local ok, why = setUpRack(lot, d, build, rack:GetAttribute("PartId"), rack)
	if ok then
		build.rewire.ordered[rack:GetAttribute("Uid")] = nil
		build.lastText = "Plugged rack " .. bay .. " back in"
		noteActivity(build.lastText)
	else
		-- Leave this one for a minute, so it can't hold up the others.
		build.rewire.skip[rack:GetAttribute("Uid")] = os.clock() + 60
		build.lastText = "Rack " .. bay .. " stopped: " .. tostring(why)
	end
	return true
end

-- The top-level thing in Cables or Objects a plug belongs to (a lead, a splitter, an AC).
local function ownerOf(lot, item)
	local node = item
	while node and node.Parent and node.Parent ~= lot.Cables and node.Parent ~= lot.Objects do
		node = node.Parent
	end
	return node and node.Parent and node or nil
end

-- A row A bay with no rack whose drop only feeds floor PCs (a drop splitter or
-- a PC lead): what's on it is worth far less than a rack of server nodes.
local function crowdedBay(lot)
	local paint = STATE.floorPaint(lot)
	local outlets = lot.Building:FindFirstChild("Outlets")
	local marks = {}
	for _, mark in ipairs(paint and paint:GetChildren() or {}) do
		if string.match(mark.Name, "^Bay_A%d+$") then
			table.insert(marks, mark)
		end
	end
	table.sort(marks, function(a, b)
		return a.Name < b.Name
	end)
	for _, mark in ipairs(marks) do
		local bay = string.sub(mark.Name, 5)
		local drop = outlets and outlets:FindFirstChild("Drop" .. bay)
		local taken = drop == nil
		for _, rack in ipairs(boltedRacks(lot)) do
			if rack:GetAttribute("Bay") == bay or flat(rack:GetPivot().Position, mark:GetPivot().Position) < 3 then
				taken = true
			end
		end
		if not taken then
			local splitters, pcs, ok = {}, {}, true
			for _, plug in ipairs(lot:GetDescendants()) do
				local port = plug:GetAttribute("Kind") == "Plug" and plug:GetAttribute("State") == "Plugged" and plug:GetAttribute("Port")
				if type(port) == "string" and string.sub(port, 1, #drop.Name + 1) == drop.Name .. "/" then
					local owner = ownerOf(lot, plug)
					if owner and owner:GetAttribute("HostKind") == "DropSplitter" then
						splitters[owner] = true
					elseif owner and owner:GetAttribute("CableId") ~= "RackCord" then
						-- A PC lead straight into the drop: the PC is at its other end.
						for _, other in ipairs({ owner:FindFirstChild("EndA"), owner:FindFirstChild("EndB") }) do
							local at = other ~= plug and other:GetAttribute("Port")
							local uid = type(at) == "string" and string.match(at, "^([^/]+)/Power$")
							if uid and lot.Objects:FindFirstChild(uid) then
								pcs[lot.Objects[uid]] = true
							end
						end
					else
						ok = false
					end
				end
			end
			for splitter in pairs(splitters) do
				for _, plug in ipairs(cordEnds(lot)) do
					local port = plug:GetAttribute("Port")
					if type(port) == "string" and string.sub(port, 1, #splitter.Name + 1) == splitter.Name .. "/" then
						local owner = ownerOf(lot, plug)
						for _, other in ipairs({ owner and owner:FindFirstChild("EndA"), owner and owner:FindFirstChild("EndB") }) do
							local at = other and other ~= plug and other:GetAttribute("Port")
							local uid = type(at) == "string" and string.match(at, "^([^/]+)/Power$")
							if uid and lot.Objects:FindFirstChild(uid) then
								pcs[lot.Objects[uid]] = true
							end
						end
					end
				end
			end
			for pc in pairs(pcs) do
				if build.isServer(pc) or pc:GetAttribute("Rail") ~= nil then
					ok = false
				end
			end
			if ok and (next(splitters) or next(pcs)) then
				return { mark = mark, drop = drop, splitters = splitters, pcs = pcs }
			end
		end
	end
	return nil
end

-- Sells the floor PCs and splitters on a bay's drop so a rack can go there.
local function freeDrop(lot, crowd)
	local tf, sold = 0, 0
	for pc in pairs(crowd.pcs) do
		tf += tonumber(pc:GetAttribute("ComputeTF")) or 0
		local uid = pc:GetAttribute("Uid")
		emptyHands(lot)
		walkNear(pc, 4)
		-- The shop says "Switch it off and unplug it first".
		if pc:GetAttribute("Running") == true then
			invoke("PartIntent", "Power", uid)
			task.wait(1)
		end
		for _, plug in ipairs(cordEnds(lot)) do
			local port = plug:GetAttribute("Port")
			if plug:GetAttribute("State") == "Plugged" and type(port) == "string" and string.sub(port, 1, #uid + 1) == uid .. "/" then
				walkNear(pc, 4)
				invoke("PowerIntent", "Unplug", plug:GetAttribute("Uid"))
				task.wait(0.4)
				emptyHands(lot)
			end
		end
		walkNear(pc, 4)
		local _, value = invoke("ShopIntent", "Sell", uid)
		task.wait(0.6)
		if pc.Parent then
			return false, "Couldn't sell a PC in the way"
		end
		sold += tonumber(value) or 0
	end
	for splitter in pairs(crowd.splitters) do
		walkNear(splitter, 4)
		local _, value = invoke("ShopIntent", "Sell", splitter:GetAttribute("Uid"))
		task.wait(0.6)
		if splitter.Parent then
			-- Still on the drop: unplug it, then sell it.
			local plug = splitter:FindFirstChild("EndA", true)
			if plug then
				walkNear(crowd.drop, 4)
				invoke("PowerIntent", "Unplug", plug:GetAttribute("Uid"))
				task.wait(0.5)
				emptyHands(lot)
			end
			walkNear(splitter, 4)
			_, value = invoke("ShopIntent", "Sell", splitter:GetAttribute("Uid"))
			task.wait(0.6)
		end
		if splitter.Parent then
			return false, "Couldn't take the drop splitter down"
		end
		sold += tonumber(value) or 0
	end
	rig.sold += sold
	noteActivity(string.format("Sold the floor PCs on rack drop %s (%d TF, $%s) to make room for a rack", string.sub(crowd.mark.Name, 5), tf, shortNumber(sold)))
	return true
end

-- Once every rack bay is full, the leftover floor PCs are worth far less than
-- the servers. Sell one per pass so the room ends up as racks only.
local function sellSparePc(lot)
	for _, machine in ipairs(machines(lot)) do
		local model = machine.model
		if not build.isServer(model) and model:GetAttribute("Rail") == nil then
			local uid = model:GetAttribute("Uid")
			local tf = tonumber(model:GetAttribute("ComputeTF")) or 0
			emptyHands(lot)
			walkNear(model, 4)
			if model:GetAttribute("Running") == true then
				invoke("PartIntent", "Power", uid)
				task.wait(1)
			end
			for _, plug in ipairs(cordEnds(lot)) do
				local port = plug:GetAttribute("Port")
				if plug:GetAttribute("State") == "Plugged" and type(port) == "string" and string.sub(port, 1, #uid + 1) == uid .. "/" then
					walkNear(model, 4)
					invoke("PowerIntent", "Unplug", plug:GetAttribute("Uid"))
					task.wait(0.4)
					emptyHands(lot)
				end
			end
			walkNear(model, 4)
			local _, value = invoke("ShopIntent", "Sell", uid)
			task.wait(0.6)
			if model.Parent then
				return false, "Couldn't sell the floor PC"
			end
			rig.sold += tonumber(value) or 0
			noteActivity(string.format("Sold a floor PC (%d TF, $%s)", tf, shortNumber(tonumber(value) or 0)))
			return true
		end
	end
	return false
end

-- Tidy floor: empty boxes, spare PC leads and scrap cards go in the recycle bin.
-- Only once you run server racks (the floor PC builder wants spare leads).
-- `full`: every rack bay is done, so spare rack cords, patch leads, hoses and
-- unopened server parts aren't waiting for anything either.
local tidyAt = 0
local spareSeen = {}
local function tidyUp(lot, full)
	local bin = lot.Building:FindFirstChild("RecycleBin")
	if not bin or #boltedRacks(lot) == 0 or os.clock() - tidyAt < 120 then
		return false
	end
	tidyAt = os.clock()
	recycleBoxes(lot)
	local binned = 0
	-- The bin says "Not possible" for a lead. Selling the plug clears it,
	-- including one still stuck in the wall after its PC was sold.
	local spareLead = { PowerLead = true, PowerLeadLong = true, NetLead = true, NetLeadLong = true }
	for _, cable in ipairs(lot.Cables:GetChildren()) do
		local a, b = cable:FindFirstChild("EndA"), cable:FindFirstChild("EndB")
		local id = cable:GetAttribute("CableId")
		local dangling = a and b and (a:GetAttribute("State") ~= "Plugged" or b:GetAttribute("State") ~= "Plugged")
		local spare = full and a and b and a:GetAttribute("State") == "Loose" and b:GetAttribute("State") == "Loose"
		if dangling and (spareLead[id] or spare) and cable:GetAttribute("Fixed") ~= true and running() then
			for _, plug in ipairs({ a, b }) do
				if plug:GetAttribute("State") == "Plugged" then
					walkNear(plug, 4)
					invoke("PowerIntent", "Unplug", plug:GetAttribute("Uid"))
					task.wait(0.3)
				end
			end
			local plug = a:GetAttribute("State") ~= "Held" and a or b
			walkNear(plug, 4)
			local _, value = invoke("ShopIntent", "Sell", plug:GetAttribute("Uid"))
			task.wait(0.4)
			if cable.Parent then
				emptyHands(lot)
			else
				binned += 1
				rig.sold += tonumber(value) or 0
			end
		end
	end
	for _, item in ipairs(lot.Objects:GetChildren()) do
		local def = partById[item:GetAttribute("PartId")]
		local scrap = item:GetAttribute("State") == "Loose" and def and def.Kind == "Gpu" and (tonumber(def.Price) or 0) <= 0
		if scrap and running() then
			emptyHands(lot)
			walkNear(item, 3)
			invoke("PartIntent", "Take", item:GetAttribute("Uid"))
			task.wait(0.4)
			walkNear(bin, 5)
			invoke("PartIntent", "Recycle", item:GetAttribute("Uid"))
			task.wait(0.5)
			if item.Parent then
				walkNear(item, 4)
				invoke("ShopIntent", "Sell", item:GetAttribute("Uid"))
				task.wait(0.4)
			end
			if item.Parent then
				emptyHands(lot)
			else
				binned += 1
			end
		end
	end
	-- A box of plain server parts nobody opened for 5 minutes. Graphics cards,
	-- crate prizes and decor are never touched.
	local serverPart = { Ram = true, Cpu = true, Psu = true, Motherboard = true, Cooler = true, Fan = true, Storage = true }
	for _, item in ipairs(full and lot.Objects:GetChildren() or {}) do
		local def = item:GetAttribute("Kind") == "Box" and partById[item:GetAttribute("Contains")]
		if def and serverPart[def.Kind] and not def.Exclusive and item:GetAttribute("Open") ~= true and item:GetAttribute("State") == "Loose" and running() then
			local uid = item:GetAttribute("Uid")
			spareSeen[uid] = spareSeen[uid] or os.clock()
			if os.clock() - spareSeen[uid] > 300 then
				emptyHands(lot)
				walkNear(item, 3)
				local _, value = invoke("ShopIntent", "Sell", uid)
				task.wait(0.4)
				if item.Parent == nil then
					binned += 1
					rig.sold += tonumber(value) or 0
				end
			end
		end
	end
	if binned > 0 then
		build.lastText = string.format("Tidied up %d leftover%s", binned, binned == 1 and "" or "s")
		noteActivity(build.lastText)
	end
	return binned > 0
end

-- A full node's parts, at shop prices.
local function nodePrice(lot)
	local best = 0
	for _, machine in ipairs(machines(lot)) do
		if machine.model:GetAttribute("PartId") == "NodeN4" and machine.model:GetAttribute("Running") == true then
			local cost = tonumber(partById.NodeN4 and partById.NodeN4.Price) or 0
			for _, part in ipairs(machineParts(machine.tree)) do
				cost += tonumber(partById[part.id] and partById[part.id].Price) or 0
			end
			best = math.max(best, cost)
		end
	end
	local recipe = best == 0 and RACK_TIERS[tierName(data(), lot)] and build.recipe(4)
	return recipe and recipe.cost or best
end

local function bestNodeWatts(lot)
	local best = 0
	for _, machine in ipairs(machines(lot)) do
		if machine.model:GetAttribute("PartId") == "NodeN4" and machine.model:GetAttribute("Running") == true then
			best = math.max(best, machineWatts(machine.tree))
		end
	end
	local recipe = best == 0 and RACK_TIERS[tierName(data(), lot)] and build.recipe(4)
	return recipe and recipe.watts or best
end

-- One step towards more server room. True when it did (or is doing) something.
local function growServers(lot, d, cash, room)
	-- An AC that's here but not running: finish it.
	for _, ac in ipairs(roomAcs(lot)) do
		-- A move can leave the old ACs on the floor with nowhere to plug them.
		-- Don't stall the racks on an AC this building can't run.
		if not acWorking(ac) and (padOf(lot, ac) or freePad(lot)) then
			build.planText = "Now: setting up the room AC"
			local ok, why = setUpAc(lot, ac, build)
			if ok then
				build.lastText = "The room AC is on"
				notify("Room AC", "On: the room can cool more servers")
				noteActivity(build.lastText)
			else
				build.lastText = "AC stopped: " .. tostring(why)
				rig.nextAt = os.clock() + 60
			end
			return true
		end
	end
	-- A rack that's here but not live: finish it.
	local half = looseRack(lot) or crateOf(lot, "RackR4")
	for _, item in ipairs(boltedRacks(lot)) do
		if not rackReady(item) then
			half = item
		end
	end
	local nodeWatts = bestNodeWatts(lot)
	if nodeWatts <= 0 then
		return false
	end
	-- Rails the servers in the van will fill don't count as free.
	local openRails = 0
	for _, item in ipairs(boltedRacks(lot)) do
		if rackReady(item) and item:GetAttribute("PartId") ~= "RackR4L" and freeRail(lot, item) then
			openRails += tonumber(partById[item:GetAttribute("PartId")] and partById[item:GetAttribute("PartId")].Rails) or 4
			for _, node in ipairs(lot.Objects:GetChildren()) do
				if tonumber(node:GetAttribute("Rail")) and node:GetAttribute("On") == item:GetAttribute("Uid") then
					openRails -= 1
				end
			end
		end
	end
	local railFree = openRails > build.coming
	local function doRack()
		build.planText = "Now: setting up another server rack"
		local ok, why = setUpRack(lot, d, build)
		if ok then
			build.lastText = "A new server rack is ready for nodes"
			notify("Server rack", "Another rack is ready: the hub fills it next")
			noteActivity(build.lastText)
		elseif why then
			build.lastText = "Rack stopped: " .. tostring(why)
			rig.nextAt = os.clock() + 60
		end
		return true
	end
	if half then
		return doRack()
	end
	-- Too hot for another node: an AC on a free pad.
	if room.cap - room.watts < nodeWatts then
		local pad = freePad(lot)
		local price = tonumber(Core.Shop and Core.Shop.Prices and Core.Shop.Prices.RoomAC) or 45000
		if not pad then
			if #acPads(lot) == 0 then
				local jobs = Core.Contractor and Core.Contractor.Jobs or {}
				local function crewOwns(id)
					local raw = LocalPlayer:GetAttribute("ContractorOwned")
					if type(raw) == "string" then
						for piece in string.gmatch(raw, "[^,]+") do
							if piece == id then
								return true
							end
						end
					end
					local owned = d.Premises and d.Premises.Upgrades
					if type(owned) == "table" then
						for _, item in pairs(owned) do
							if item == id then
								return true
							end
						end
					end
					return false
				end
				local active = LocalPlayer:GetAttribute("ContractorJob")
				if type(active) == "string" and active ~= "" then
					local busy = jobs[active]
					build.planText = "Waiting for " .. (busy and busy.Name or "Brightwire") .. " before adding a server"
					return true
				end
				-- Owned is set when the van is booked, and the extra cooling
				-- arrives when the crew finishes. Don't book the next one early.
				local ownedCount = 0
				for index = 1, 4 do
					if crewOwns("Chiller" .. index) then
						ownedCount += 1
					end
				end
				local rooms = type(Core.Heat.Rooms) == "table" and Core.Heat.Rooms or {}
				local shed = tonumber(rooms[tierDef(d, lot).Room or ""] and rooms[tierDef(d, lot).Room or ""].Shed) or 0
				local removes = tonumber(Core.Heat.Cooling and Core.Heat.Cooling.RoofChiller and Core.Heat.Cooling.RoofChiller.Removes) or 200000
				local thermo = lot.Building:FindFirstChild("Thermometer", true)
				local coolNow = thermo and tonumber(thermo:GetAttribute("CoolWatts")) or 0
				if ownedCount > 0 and coolNow < shed + ownedCount * removes - 1000 then
					build.planText = "Waiting for the roof chiller to start cooling"
					return true
				end
				for index = 1, 4 do
					local id = "Chiller" .. index
					local job = jobs[id]
					local ready = job ~= nil and not crewOwns(id) and (not job.Premises or tierName(d, lot) == job.Premises)
					if ready then
						for _, need in ipairs(type(job.Requires) == "table" and job.Requires or {}) do
							if not crewOwns(need) then
								ready = false
							end
						end
					end
					if ready then
						local price = tonumber(job.Price) or 0
						local name = job.Name or id
						if cash < price then
							build.planText = string.format("Next: %s so the room doesn't overheat ($%s)", name, shortNumber(price))
							return true
						end
						if os.clock() - (goalOrderedAt[id] or -math.huge) < 45 then
							build.planText = "Waiting for " .. name
							return true
						end
						build.planText = "Now: hiring " .. name .. " (+200k W of cooling)"
						local ok, reply, why = invoke("ContractorIntent", "Order", id)
						goalOrderedAt[id] = os.clock()
						if ok == true then
							build.lastText = "Hired " .. name
							noteActivity(build.lastText)
							notify("Roof chiller", name .. " is on the way. No new servers until it is cooling")
						else
							build.lastText = "Chiller: " .. tostring(why or reply)
						end
						return true
					end
				end
				build.planText = "The room can't cool another server"
			else
				build.planText = "The room can't cool another server, and every cooling pad has an AC"
			end
			return false
		end
		if cash < price + NODE_SAVINGS then
			build.planText = string.format("Next: a room AC so the room can cool more servers ($%s)", shortNumber(price))
			return false
		end
		if os.clock() - (growOrderedAt.RoomAC or -math.huge) < 300 then
			build.planText = "Waiting for the room AC"
			return false
		end
		build.planText = "Now: buying a room AC (+30K W of cooling)"
		local ok, why = true, nil
		if build.pending("RoomAC") == 0 then
			ok, why = buy("RoomAC")
		end
		if not ok then
			build.lastText = "Couldn't buy the AC: " .. tostring(why)
			rig.nextAt = os.clock() + 60
			return true
		end
		growOrderedAt.RoomAC = os.clock()
		build.spent = (build.spent or 0) + price
		local ac = waitFor(function()
			for _, item in ipairs(roomAcs(lot)) do
				if not acWorking(item) then
					return item
				end
			end
			return nil
		end, 180, build, "Waiting for the room AC")
		if ac then
			local done, setWhy = setUpAc(lot, ac, build)
			build.lastText = done and "The room AC is on" or ("AC stopped: " .. tostring(setWhy))
			if done then
				notify("Room AC", "On: the room can cool more servers")
				noteActivity(build.lastText)
			end
		else
			build.lastText = "The room AC didn't arrive yet"
		end
		return true
	end
	-- Every rack full: another rack in a free bay.
	local price = (tonumber(partById.RackR4 and partById.RackR4.Price) or 8000) + 200
	if not railFree and freeBay(lot) then
		-- The very first rack: enough left for a server with one card.
		local first = #boltedRacks(lot) == 0 and build.recipe(1)
		if cash < price + (first and first.cost or NODE_SAVINGS) then
			build.planText = string.format("Next: another server rack ($%s)", shortNumber(price))
			return false
		end
		return doRack()
	end
	-- No free bay: floor PCs on a rack drop make way for a rack (a rack of
	-- nodes is worth far more), once you can afford the rack and its nodes.
	if not railFree then
		local crowd = crowdedBay(lot)
		if crowd then
			local need = price + 4 * nodePrice(lot) + NODE_SAVINGS
			if cash < need then
				build.planText = string.format("Next: swap the floor PCs on drop %s for a server rack ($%s)", string.sub(crowd.mark.Name, 5), shortNumber(need))
				return false
			end
			build.planText = string.format("Now: swapping the floor PCs on drop %s for a server rack", string.sub(crowd.mark.Name, 5))
			local ok, why = freeDrop(lot, crowd)
			if not ok then
				build.lastText = "Swap stopped: " .. tostring(why)
				rig.nextAt = os.clock() + 60
				return true
			end
			return doRack()
		end
		-- Every live bay has a rack. The next pod lights the next two rows.
		local jobs = Core.Contractor and Core.Contractor.Jobs or {}
		local function owns(id)
			local raw = lot:GetAttribute("ContractorOwned")
			if type(raw) ~= "string" or raw == "" then
				raw = LocalPlayer:GetAttribute("ContractorOwned")
			end
			if type(raw) == "string" then
				for piece in string.gmatch(raw, "[^,]+") do
					if piece == id then
						return true
					end
				end
			end
			local owned = d.Premises and d.Premises.Upgrades
			if type(owned) == "table" then
				for _, item in pairs(owned) do
					if item == id then
						return true
					end
				end
			end
			return false
		end
		local active = lot:GetAttribute("ContractorJob")
		if type(active) ~= "string" or active == "" then
			active = LocalPlayer:GetAttribute("ContractorJob")
		end
		if type(active) == "string" and active ~= "" then
			local busy = jobs[active]
			build.planText = "Waiting for " .. (busy and busy.Name or "Brightwire") .. " before the next row"
			return true
		end
		-- The small warehouse's row B needs the bigger service first, then a drop per bay.
		for _, id in ipairs({ "Main144", "DropB1", "DropB2", "DropB3", "DropB4", "Pod2", "Pod3" }) do
			local job = jobs[id]
			local ready = job ~= nil and not owns(id) and (not job.Premises or tierName(d, lot) == job.Premises)
			if ready then
				for _, need in ipairs(type(job.Requires) == "table" and job.Requires or {}) do
					if not owns(need) then
						ready = false
					end
				end
			end
			if ready then
				local cost = tonumber(job.Price) or 0
				local name = job.Name or id
				if cash < cost then
					build.planText = string.format("Next: %s so the next rows can power racks ($%s)", name, shortNumber(cost))
					return true
				end
				if os.clock() - (goalOrderedAt[id] or -math.huge) < 45 then
					build.planText = "Waiting for " .. name
					return true
				end
				build.planText = "Now: hiring " .. name
				local ok, reply, why = invoke("ContractorIntent", "Order", id)
				goalOrderedAt[id] = os.clock()
				if ok == true then
					build.lastText = "Hired " .. name
					noteActivity(build.lastText)
					notify("Electrician", name .. " is on the way. The next rows power up when the crew finishes")
				else
					build.lastText = name .. ": " .. tostring(why or reply)
				end
				return true
			end
		end
		build.planText = "Now: selling the last floor PCs"
		local sold, why = sellSparePc(lot)
		if sold then
			build.lastText = "Sold a floor PC"
			return true
		elseif why then
			build.lastText = "Sell stopped: " .. tostring(why)
			rig.nextAt = os.clock() + 60
			return true
		end
	end
	return tidyUp(lot)
end

-- Liquid servers ------------------------------------------------------------------
-- Big warehouse only. A liquid node holds 8 cards (12,800 TF against 1,600 for an
-- air-cooled one) and needs a liquid rack in a bay whose coolant tap is live, with
-- a hose from the tap. The first node is built by hand, after that the shop sells
-- them ready-built. Once a pod's loop runs, its air racks are swapped over too.
build.liquid = { waitUntil = 0 }
do
	local liquid = build.liquid
	local NODE, RACK, BUILT = "NodeL8", "RackR4L", "NodeL8Built"

	local function recipe()
		local class = Core.Machines and type(Core.Machines.Classes) == "table" and Core.Machines.Classes.LiquidNode
		return type(class) == "table" and type(class.Parts) == "table" and class.Parts or nil
	end

	local function priceOf(id)
		return tonumber(partById[id] and partById[id].Price) or 0
	end

	local function nodeCost()
		local cost = priceOf(NODE)
		for _, part in ipairs(recipe() or {}) do
			cost += priceOf(part.Part)
		end
		return cost
	end

	local function nodeDraw()
		local watts = 0
		for _, part in ipairs(recipe() or {}) do
			watts += tonumber(partById[part.Part] and partById[part.Part].Watts) or 0
		end
		return watts
	end

	local function crewOwns(d, id)
		local raw = LocalPlayer:GetAttribute("ContractorOwned")
		if type(raw) == "string" then
			for piece in string.gmatch(raw, "[^,]+") do
				if piece == id then
					return true
				end
			end
		end
		for _, item in pairs(d.Premises and type(d.Premises.Upgrades) == "table" and d.Premises.Upgrades or {}) do
			if item == id then
				return true
			end
		end
		return false
	end

	-- Books the next electrician job you can easily pay for. The work carries on
	-- while the crew is here, so this never holds anything up.
	local function bookCrew(lot, d, cash)
		local active = LocalPlayer:GetAttribute("ContractorJob")
		if type(active) == "string" and active ~= "" then
			return
		end
		local jobs = Core.Contractor and Core.Contractor.Jobs or {}
		local order = { "Loop1", "Service4", "Pod2", "Pod3", "Loop3", "Loop2", "Chiller3", "Chiller4" }
		-- The crew does one job at a time. A room that's too hot slows every server,
		-- so the next roof chiller goes in front of the wiring.
		local room = roomInfo(lot, d)
		if room.watts > room.cap then
			local cooling = type(Core.Heat.Cooling) == "table" and Core.Heat.Cooling.RoofChiller or {}
			local removes = tonumber(cooling.Removes) or 200000
			for index = 1, 4 do
				if not crewOwns(d, "Chiller" .. index) then
					-- Not while the last one is still starting up.
					if room.cap >= room.shed + (index - 1) * removes - 1000 then
						table.insert(order, 2, "Chiller" .. index)
					end
					break
				end
			end
		end
		for _, id in ipairs(order) do
			local job = jobs[id]
			local ready = job ~= nil and not crewOwns(d, id) and tierName(d, lot) == job.Premises
			for _, need in ipairs(ready and type(job.Requires) == "table" and job.Requires or {}) do
				if not crewOwns(d, need) then
					ready = false
				end
			end
			if ready and cash >= (tonumber(job.Price) or math.huge) * 2 and os.clock() - (goalOrderedAt[id] or -math.huge) > 60 then
				goalOrderedAt[id] = os.clock()
				local ok, reply, why = invoke("ContractorIntent", "Order", id)
				if ok == true then
					noteActivity("Hired the crew: " .. (job.Name or id))
					notify("Electrician", (job.Name or id) .. " is on the way")
				else
					build.lastText = (job.Name or id) .. ": " .. tostring(why or reply)
				end
				return
			end
		end
	end

	local function coolTap(lot, rack)
		local taps = lot.Building:FindFirstChild("CTaps")
		local tap = taps and taps:FindFirstChild("CTap" .. tostring(rack:GetAttribute("Bay")))
		return tap and tap:GetAttribute("Live") == true and tap or nil
	end

	-- Pulls out everything plugged into a thing, both ends, so the leads can be reused.
	local function unplugAll(lot, uid)
		local pulled = {}
		for _, cable in ipairs(lot.Cables:GetChildren()) do
			local a, b = cable:FindFirstChild("EndA"), cable:FindFirstChild("EndB")
			local mine = false
			for _, plug in ipairs({ a, b }) do
				local port = plug and plug:GetAttribute("State") == "Plugged" and plug:GetAttribute("Port")
				if type(port) == "string" and string.sub(port, 1, #uid + 1) == uid .. "/" then
					mine = true
				end
			end
			if mine then
				for _, plug in ipairs({ a, b }) do
					if plug and plug:GetAttribute("State") == "Plugged" and running() then
						walkNear(plug, 4)
						invoke("PowerIntent", "Unplug", plug:GetAttribute("Uid"))
						STATE.settle(function()
							return plug:GetAttribute("State") ~= "Plugged"
						end, 0.3)
					end
				end
				emptyHands(lot)
				table.insert(pulled, cable)
			end
		end
		return pulled
	end

	local function sellNode(lot, node)
		local uid = node:GetAttribute("Uid")
		emptyHands(lot)
		walkNear(node, 4)
		if node:GetAttribute("Running") == true then
			invoke("PartIntent", "Power", uid)
			STATE.settle(function()
				return node:GetAttribute("Running") ~= true
			end, 1)
		end
		unplugAll(lot, uid)
		walkNear(node, 4)
		local _, value, why = invoke("ShopIntent", "Sell", uid)
		STATE.settle(function()
			return node.Parent == nil
		end, 0.6)
		if node.Parent then
			return false, "Couldn't sell the old server: " .. tostring(why or value)
		end
		rig.sold += tonumber(value) or 0
		return true
	end

	local function nodesIn(lot, rack)
		local list = {}
		for _, item in ipairs(lot.Objects:GetChildren()) do
			if item:GetAttribute("Rail") ~= nil and item:GetAttribute("On") == rack:GetAttribute("Uid") then
				table.insert(list, item)
			end
		end
		return list
	end

	-- Takes an air rack and its servers out of a bay.
	local function sellRack(lot, rack)
		for _, node in ipairs(nodesIn(lot, rack)) do
			local ok, why = sellNode(lot, node)
			if not ok then
				return false, why
			end
		end
		for _, cable in ipairs(unplugAll(lot, rack:GetAttribute("Uid"))) do
			-- Its network lead ends up under the rack next door: sell it, the new
			-- rack gets a fresh one.
			local id = cable:GetAttribute("CableId")
			local plug = cable:FindFirstChild("EndB")
			if plug and (id == "NetLead" or id == "NetLeadLong") then
				walkNear(plug, 4)
				invoke("ShopIntent", "Sell", plug:GetAttribute("Uid"))
				task.wait(0.3)
			end
		end
		walkNear(rack, 4)
		local _, value, why = invoke("ShopIntent", "Sell", rack:GetAttribute("Uid"))
		task.wait(0.6)
		if rack.Parent then
			return false, "Couldn't sell the old rack: " .. tostring(why or value)
		end
		rig.sold += tonumber(value) or 0
		return true
	end

	local function hose(lot, rack, tap)
		local uid = rack:GetAttribute("Uid")
		local cable
		for _, item in ipairs(lot.Cables:GetChildren()) do
			if item:GetAttribute("CableId") == "CoolantHose" then
				for _, plug in ipairs({ item:FindFirstChild("EndA"), item:FindFirstChild("EndB") }) do
					local port = plug:GetAttribute("State") == "Plugged" and plug:GetAttribute("Port")
					if type(port) == "string" and (string.find(port, uid .. "/", 1, true) or string.find(port, tap.Name .. "/", 1, true)) then
						cable = item
					end
				end
			end
		end
		if not cable then
			local why
			cable, why = getPatch(lot, "CoolantHose", build)
			if not cable then
				return false, why
			end
		end
		local a, b = cable:FindFirstChild("EndA"), cable:FindFirstChild("EndB")
		local source = a:GetAttribute("Fits") == "Sink" and b or a
		local sink = source == a and b or a
		local okA, whyA = plugEnd(lot, source, tap, "1")
		local okB, whyB = false, nil
		if okA then
			okB, whyB = plugEnd(lot, sink, rack, "CoolIn")
		end
		emptyHands(lot)
		if not okA or not okB then
			return false, "The coolant hose didn't fit: " .. tostring(okA and whyB or whyA)
		end
		STATE.settle(function()
			return rack:GetAttribute("CoolantLive") == true
		end, 1.5)
		return rack:GetAttribute("CoolantLive") == true, "The coolant isn't flowing yet"
	end

	liquid.hose, liquid.coolTap, liquid.sellNode = hose, coolTap, sellNode

	-- A ready-built (or half-built) liquid node that isn't in a rack, or is but is off.
	local function waitingNode(lot, id, rackUid)
		-- On a pallet they're stacked: only the top one comes off.
		local covered = {}
		for _, item in ipairs(lot.Objects:GetChildren()) do
			local on = item:GetAttribute("On")
			if on and item:GetAttribute("Rail") == nil then
				covered[on] = true
			end
		end
		local best
		for _, machine in ipairs(machines(lot)) do
			local model = machine.model
			if model:GetAttribute("PartId") == (id or NODE) and model:GetAttribute("Running") ~= true then
				if model:GetAttribute("Rail") ~= nil then
					if not rackUid or model:GetAttribute("On") == rackUid then
						return model
					end
				elseif not covered[model:GetAttribute("Uid")] then
					best = best or model
				end
			end
		end
		return best
	end

	local function builtBoxes(lot, id, builtId)
		local list = {}
		for _, item in ipairs(lot.Objects:GetChildren()) do
			local contains = item:GetAttribute("Contains")
			if item:GetAttribute("Kind") == "Box" and item:GetAttribute("Open") ~= true and (contains == (builtId or BUILT) or contains == (id or NODE)) then
				table.insert(list, item)
			end
		end
		return list
	end

	-- Ready-built nodes land on the floor with no box. Counts those and any boxes.
	local function arrived(lot, id, builtId)
		local count = #builtBoxes(lot, id, builtId)
		for _, machine in ipairs(machines(lot)) do
			if machine.model:GetAttribute("PartId") == (id or NODE) and machine.model:GetAttribute("Rail") == nil then
				count += 1
			end
		end
		return count
	end

	liquid.waitingNode, liquid.builtBoxes, liquid.arrived = waitingNode, builtBoxes, arrived

	local function orderNodes(lot, cash, siteLeft, want)
		local each = nodeCost() * 1.3
		local many = math.min(want - arrived(lot) - build.pending(BUILT), math.floor(cash / each), math.floor(siteLeft / nodeDraw()), 8)
		if many <= 0 then
			return true
		end
		local ok, why = buy(BUILT, many)
		if not ok then
			return false, "Couldn't buy a liquid server: " .. tostring(why)
		end
		build.spent = (build.spent or 0) + nodeCost() * 1.25 * many
		return true
	end

	local function handBuilt(d)
		return type(d.HandBuilt) == "table" and d.HandBuilt.LiquidNode ~= nil
	end

	-- Leftovers for the old air servers: parts nothing here will use again. Won and
	-- bought-in-the-Robux-shop parts are left alone.
	-- Only computer parts: decor, carts and the like were bought on purpose.
	local computerPart = { Gpu = true, Ram = true, Cpu = true, Psu = true, Motherboard = true, Cooler = true, Fan = true, Storage = true, Case = true }
	local function sellLeftovers(lot)
		local keep = { [NODE] = true, [RACK] = true, [BUILT] = true }
		for _, part in ipairs(recipe()) do
			keep[part.Part] = true
		end
		local sold = 0
		for _, item in ipairs(lot.Objects:GetChildren()) do
			local box = item:GetAttribute("Kind") == "Box"
			local id = box and item:GetAttribute("Open") ~= true and item:GetAttribute("Contains") or not box and item:GetAttribute("PartId") or nil
			local def = type(id) == "string" and partById[id] or nil
			local free = item:GetAttribute("State") == "Loose" and item:GetAttribute("Rail") == nil and def ~= nil and computerPart[def.Kind] == true
			if free and not keep[id] and def.Exclusive ~= true and def.Sold ~= false and (box or item:GetAttribute("HostKind") ~= "Machine" or item:GetAttribute("Need") == "NoBoard") and running() then
				emptyHands(lot)
				walkNear(item, 4)
				local _, value = invoke("ShopIntent", "Sell", item:GetAttribute("Uid"))
				task.wait(0.5)
				if not item.Parent then
					sold += 1
					rig.sold += tonumber(value) or 0
				end
			end
		end
		if sold > 0 then
			recycleBoxes(lot)
			noteActivity(string.format("Sold %d leftover parts from the old servers", sold))
		end
		return sold > 0
	end

	local failed = 0
	local function stop(text, seconds)
		build.lastText = text
		failed += 1
		liquid.waitUntil = os.clock() + (seconds or math.min(4 * failed, 60))
		return true
	end

	-- Works out what the racks still to come need and keeps about two racks' worth
	-- on the floor or in the van, so building never stands around for a delivery.
	local supply = { till = 0, running = false }
	local function restock()
		local d, lot = data(), myLot()
		if not d or not lot or not lot:FindFirstChild("Building") then
			return
		end
		local cash = tonumber(d.Economy and d.Economy.Cash) or 0
		local rackCost = (priceOf(RACK) + nodeCost() * 4) * 1.3
		-- Only with money to spare: otherwise racks are bought one at a time.
		if not handBuilt(d) or cash < rackCost * 3 then
			return
		end
		local crates, openRails, bays = 0, 0, 0
		local ctaps = lot.Building:FindFirstChild("CTaps")
		local full = {}
		for _, item in ipairs(lot.Objects:GetChildren()) do
			if item:GetAttribute("Kind") == "Rack" and item:GetAttribute("PartId") == RACK then
				if item:GetAttribute("Bolted") == true then
					full[tostring(item:GetAttribute("Bay"))] = true
					for _, node in ipairs(lot.Objects:GetChildren()) do
						if node:GetAttribute("PartId") == NODE and node:GetAttribute("Rail") ~= nil and node:GetAttribute("On") == item:GetAttribute("Uid") then
							openRails -= 1
						end
					end
					openRails += 4
				else
					crates += 1
				end
			elseif item:GetAttribute("Kind") == "Box" and item:GetAttribute("Open") ~= true and item:GetAttribute("Contains") == RACK then
				crates += 1
			end
		end
		for _, tap in ipairs(ctaps and ctaps:GetChildren() or {}) do
			if tap:GetAttribute("Live") == true and not full[tostring(tap:GetAttribute("Bay"))] then
				bays += 1
			end
		end
		local panel = lot.Building:FindFirstChild("Panel")
		local siteLeft = breakerCapacity(lot, 1) - (panel and tonumber(panel:GetAttribute("Breaker1Watts")) or 0)
		if siteLeft < nodeDraw() * 8 then
			return
		end
		local ahead = math.min(2, bays)
		if crates + build.pending(RACK) < ahead then
			if buy(RACK) then
				build.spent = (build.spent or 0) + priceOf(RACK)
			end
		end
		local want = openRails + ahead * 4
		if want - arrived(lot) - build.pending(BUILT) >= math.min(4, want) then
			orderNodes(lot, cash, siteLeft, math.min(want, 12))
		end
		local free = {}
		for _, cable in ipairs(lot.Cables:GetChildren()) do
			local a, b = cable:FindFirstChild("EndA"), cable:FindFirstChild("EndB")
			local id = cable:GetAttribute("CableId")
			if type(id) == "string" and a and b and a:GetAttribute("State") ~= "Plugged" and b:GetAttribute("State") ~= "Plugged" then
				free[id] = (free[id] or 0) + 1
			end
		end
		-- Patch leads come 24 to a box, which is one order instead of 24 of them.
		local toCome = openRails + bays * 4
		for _, id in ipairs({ "PatchPower", "PatchNet" }) do
			local _, boxed = build.leadBox(lot, id)
			local have = (free[id] or 0) + boxed + build.pending(id)
			if have < math.min(toCome, 12) and not buy(id, math.min(toCome - have, 24)) then
				return
			end
		end
		for _, id in ipairs({ "NetLeadLong", "CoolantHose", "RackCord" }) do
			for _ = 1, ahead - (free[id] or 0) - build.pending(id) do
				if not running() or not buy(id) then
					return
				end
			end
		end
	end

	local function keepStocked()
		supply.till = os.clock() + 90
		if supply.running then
			return
		end
		supply.running = true
		task.spawn(function()
			while running() and STATE.autoBuild == true and os.clock() < supply.till do
				local ok, err = pcall(restock)
				if not ok then
					STATE.lastError = tostring(err)
				end
				task.wait(2)
			end
			supply.running = false
		end)
	end

	-- A place for one more liquid node: a hosed liquid rack with a free rail and
	-- room on its row's breaker. Second result: how many rails are free in it.
	local function openRack(lot, loads)
		local draw = nodeDraw()
		for _, rack in ipairs(boltedRacks(lot)) do
			if rack:GetAttribute("PartId") == RACK and rackReady(rack) and rack:GetAttribute("CoolantLive") == true and freeRail(lot, rack) then
				local circuit = tonumber(rack:GetAttribute("PduCircuit"))
				local left = circuit and breakerCapacity(lot, circuit) - (loads[circuit] or 0) or 0
				if left >= draw then
					local def = partById[RACK]
					return rack, (tonumber(def and def.Rails) or 4) - #nodesIn(lot, rack)
				end
			end
		end
		return nil
	end

	function liquid.step(lot, d, cash)
		if os.clock() < liquid.waitUntil or tierName(d, lot) ~= "BigWarehouse" or not recipe() or not partById[NODE] or not partById[RACK] then
			return false
		end
		bookCrew(lot, d, cash)
		if not crewOwns(d, "Loop1") then
			return false
		end
		keepStocked()
		-- Empty pallets and flat boxes pile up where the van unloads, and then
		-- nothing more can land.
		local rubbish, blocked = 0, false
		for _, item in ipairs(lot.Objects:GetChildren()) do
			if item:GetAttribute("Kind") == "Box" and item:GetAttribute("Open") == true and (item:GetAttribute("Flat") == true or item:GetAttribute("Items") == 0) then
				rubbish += 1
			end
		end
		for _, order in pairs(type(d.Economy.Orders) == "table" and d.Economy.Orders or {}) do
			blocked = blocked or type(order) == "table" and order.Wait == "Floor"
		end
		if rubbish >= 4 or rubbish > 0 and blocked then
			build.planText = "Now: clearing the empty pallets and boxes"
			emptyHands(lot)
			recycleBoxes(lot)
		end
		local racks = boltedRacks(lot)
		-- 1. A liquid rack with no hose.
		for _, rack in ipairs(racks) do
			local tap = coolTap(lot, rack)
			if rack:GetAttribute("PartId") == RACK and rack:GetAttribute("CoolantLive") ~= true and tap then
				build.planText = "Now: plugging the coolant hose into rack " .. tostring(rack:GetAttribute("Bay"))
				local ok, why = hose(lot, rack, tap)
				if not ok then
					return stop(why)
				end
				build.lastText = "Coolant is flowing to rack " .. tostring(rack:GetAttribute("Bay"))
				noteActivity(build.lastText)
				return true
			end
		end
		-- 2. A liquid rack that's here but not set up.
		local half = crateOf(lot, RACK)
		local loose = looseRack(lot)
		if loose and loose:GetAttribute("PartId") == RACK then
			half = loose
		end
		for _, rack in ipairs(racks) do
			if rack:GetAttribute("PartId") == RACK and not rackReady(rack) then
				half = rack
			end
		end
		if half and (half:GetAttribute("Bolted") == true or freeBay(lot, true)) then
			-- Empty crates, pallets and boxes from the last one.
			if half:GetAttribute("Kind") == "Box" then
				emptyHands(lot)
				recycleBoxes(lot)
			end
			build.planText = "Now: setting up a liquid rack"
			local ok, why = setUpRack(lot, d, build, RACK)
			if not ok then
				return stop(why and "Liquid rack stopped: " .. tostring(why) or "Waiting for the liquid rack")
			end
			return true
		end
		-- The whole building's feed: leave room on it, or everything goes dark.
		local draw, cost = nodeDraw(), nodeCost()
		local panel = lot.Building:FindFirstChild("Panel")
		local siteLeft = breakerCapacity(lot, 1) - (panel and tonumber(panel:GetAttribute("Breaker1Watts")) or 0)
		-- 3. The next liquid server.
		local loads = circuitLoads(lot)
		local rack, rails = openRack(lot, loads)
		local node = waitingNode(lot)
		if node and node:GetAttribute("Rail") ~= nil then
			for _, item in ipairs(racks) do
				if item:GetAttribute("Uid") == node:GetAttribute("On") then
					rack = item
				end
			end
		end
		if rack then
			if siteLeft < draw then
				build.planText = "Waiting for the 4 MW power feed before more liquid servers"
				return false
			end
			local steps = {}
			for _, part in ipairs(recipe()) do
				table.insert(steps, { path = part.Socket, id = part.Part })
			end
			local plan = { rack = rack, steps = steps, wanted = {}, nodeId = NODE, building = node }
			local byHand = not handBuilt(d)
			if byHand or node then
				local filled = {}
				for _, part in ipairs(node and machineParts(caseTree(node) or { Case = {} }) or {}) do
					filled[part.path] = true
				end
				for _, step in ipairs(steps) do
					if not filled[step.path] then
						plan.wanted[step.id] = (plan.wanted[step.id] or 0) + 1
					end
				end
				if not node then
					plan.wanted[NODE] = 1
				end
				if next(plan.wanted) and cash < cost then
					build.planText = string.format("Next: a liquid server, +12,800 TF ($%s)", shortNumber(cost))
					return false
				end
			else
				-- Ready-built. The old air servers in this rack go first, so one
				-- order fills it.
				if arrived(lot) == 0 then
					if cash < cost * 1.3 then
						build.planText = string.format("Next: a liquid server, +12,800 TF ($%s)", shortNumber(cost * 1.3))
						return false
					end
					for _, old in ipairs(nodesIn(lot, rack)) do
						if old:GetAttribute("PartId") ~= NODE then
							build.planText = "Now: making room for liquid servers in rack " .. tostring(rack:GetAttribute("Bay"))
							local ok, why = sellNode(lot, old)
							if not ok then
								return stop(why)
							end
							rails += 1
						end
					end
					local ok, why = orderNodes(lot, cash, siteLeft, rails)
					if not ok then
						return stop(why)
					end
					waitFor(function()
						return arrived(lot) > 0
					end, 100, build, "Waiting for the liquid servers")
				end
				plan.building = waitingNode(lot)
				local box = builtBoxes(lot)[1]
				if not plan.building and box then
					emptyHands(lot)
					walkNear(box, 3)
					invoke("PartIntent", "OpenBox", box:GetAttribute("Uid"))
					task.wait(1)
					plan.building = waitingNode(lot)
				end
				if not plan.building then
					return stop("The liquid servers didn't arrive yet", 20)
				end
			end
			build.planText = "Now: putting a liquid server in rack " .. tostring(rack:GetAttribute("Bay")) .. " (+12,800 TF)"
			local done, why = buildNode(lot, plan)
			if not done then
				return stop("Liquid server stopped: " .. tostring(why))
			end
			build.built += 1
			failed = 0
			build.lastText = "Liquid server running in rack " .. tostring(rack:GetAttribute("Bay")) .. " (+12,800 TF)"
			notify("Liquid server", "+12,800 TF")
			noteActivity(build.lastText)
			return true
		end
		-- 4. Air servers sitting in a liquid rack make way.
		if cash < (priceOf(RACK) + cost) * 1.3 or siteLeft < draw * 4 then
			return false
		end
		for _, item in ipairs(racks) do
			if item:GetAttribute("PartId") == RACK and item:GetAttribute("CoolantLive") == true then
				for _, old in ipairs(nodesIn(lot, item)) do
					if old:GetAttribute("PartId") ~= NODE then
						build.planText = "Now: making room for liquid servers in rack " .. tostring(item:GetAttribute("Bay"))
						local ok, why = sellNode(lot, old)
						if not ok then
							return stop(why)
						end
						return true
					end
				end
			end
		end
		-- 5. An empty bay with coolant. Its servers are ordered now so they land
		-- while the rack goes in.
		if freeBay(lot, true) then
			if handBuilt(d) and cash >= (priceOf(RACK) + cost * 4) * 1.3 then
				orderNodes(lot, cash, siteLeft, 4)
			end
			build.planText = "Now: setting up a liquid rack"
			if build.pending(RACK) > 0 then
				waitFor(function()
					return crateOf(lot, RACK) or looseRack(lot)
				end, 90, build, "Waiting for the rack")
			end
			local ok, why = setUpRack(lot, d, build, RACK)
			if not ok then
				return stop(why and "Liquid rack stopped: " .. tostring(why) or "Waiting for the liquid rack")
			end
			return true
		end
		-- 6. Swap an air rack in a bay with coolant, once a full liquid rack is affordable.
		if cash < (priceOf(RACK) + cost * 4) * 1.3 then
			return false
		end
		-- From here on every new server is liquid, so old spare parts are clutter.
		if handBuilt(d) and sellLeftovers(lot) then
			return true
		end
		for _, item in ipairs(racks) do
			if item:GetAttribute("PartId") ~= RACK and coolTap(lot, item) then
				local bay = tostring(item:GetAttribute("Bay"))
				build.planText = "Now: swapping rack " .. bay .. " for a liquid one"
				local ok, why = sellRack(lot, item)
				if not ok then
					return stop(why)
				end
				noteActivity("Took the old rack out of bay " .. bay)
				return true
			end
		end
		-- 7. Every bay that can be liquid is: spare leads and empty boxes go.
		build.planText = "Every rack bay is full of liquid servers"
		for _, item in ipairs(lot.Objects:GetChildren()) do
			if item:GetAttribute("PartId") == "Box_LeadBox" and item:GetAttribute("State") == "Loose" and running() then
				emptyHands(lot)
				walkNear(item, 4)
				invoke("ShopIntent", "Sell", item:GetAttribute("Uid"))
				STATE.settle(function()
					return item.Parent == nil
				end, 0.6)
			end
		end
		return tidyUp(lot, true)
	end
end

-- The desert hall -----------------------------------------------------------------
-- What the desert needs beyond the rack builder: a big enough building crew, coffee
-- for the architect, the drive out, fiber for every row, one server built by hand
-- (which unlocks technicians), then rack orders for the technicians.
build.hall = { waitUntil = 0, away = 0, laid = 0, ordered = 0, taken = {}, idleAt = nil }
do
	local hall, liquid = build.hall, build.liquid
	local RACK = "RackR4L"
	local ROWS = { "A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L" }

	local function me(name)
		return LocalPlayer:GetAttribute(name)
	end
	local function num(name)
		return tonumber(me(name)) or 0
	end
	local function stop(text, seconds)
		build.lastText = text
		move.lastText = text
		hall.waitUntil = os.clock() + (seconds or 30)
		return false
	end

	-- The biggest crew whose wages still leave money coming in. A crew of 32 works
	-- about five times as fast as a crew of 4.
	function hall.crewSize(cashNow)
		local rules = Core.Build and Core.Build.Crew or {}
		local wage = tonumber(rules.WagePerWorkerPerMin) or 1000000
		local income = num("IncomePerMin")
		local best = tonumber(rules.Min) or 4
		for _, size in ipairs(type(rules.Steps) == "table" and rules.Steps or {}) do
			-- Or enough cash to cover the wages for an hour.
			if size > best and (size * wage <= income * 0.6 or cashNow >= size * wage * 60) then
				best = size
			end
		end
		return best
	end

	-- Changes the crew while a phase is going, when your income has changed.
	function hall.setCrew(job, cashNow)
		local now = num("BuildCrew")
		if now <= 0 then
			now = tonumber(job.Crew) or 0
		end
		local want = hall.crewSize(cashNow)
		local rules = Core.Build and Core.Build.Crew or {}
		local wage = now * (tonumber(rules.WagePerWorkerPerMin) or 1000000)
		-- Only smaller when the wages are really eating the cash.
		local broke = wage > num("IncomePerMin") and cashNow < wage * 3
		if now <= 0 or want == now or (want < now and not broke) or os.clock() - (hall.crewAt or -math.huge) < 60 then
			return
		end
		hall.crewAt = os.clock()
		local ok, reply, why = invoke("BuildIntent", "Crew", want)
		if ok == true then
			move.lastText = string.format("Desert crew: %d builders now", want)
			noteActivity(move.lastText)
		else
			move.lastText = "Desert crew: " .. tostring(why or reply or ok)
		end
	end

	-- Coffee ----------------------------------------------------------------------
	local function kitchen(lot)
		local folder = lot:FindFirstChild("Coffee")
		return folder, folder and folder:FindFirstChild("Machine")
	end
	local function fullMug(lot)
		local folder = kitchen(lot)
		local best
		for _, item in ipairs(folder and folder:GetChildren() or {}) do
			if item:GetAttribute("Kind") == "Mug" and (tonumber(item:GetAttribute("Fill")) or 0) >= 1 then
				if item:GetAttribute("State") == "Held" then
					if item:GetAttribute("Holder") == LocalPlayer.UserId then
						return item, true
					end
				else
					best = best or item
				end
			end
		end
		return best, false
	end
	-- Brews one if there isn't a full mug about, and picks it up.
	function hall.getCoffee(lot)
		local mug, held = fullMug(lot)
		if held then
			return mug
		end
		emptyHands(lot)
		local _, machine = kitchen(lot)
		if not mug then
			if not machine then
				return nil, "no coffee machine"
			end
			walkNear(machine, 4)
			if machine:GetAttribute("State") == "Idle" then
				local ok, reply, why = invoke("CoffeeIntent", "Brew")
				if ok ~= true then
					return nil, tostring(why or reply)
				end
			end
			STATE.settle(function()
				mug = fullMug(lot)
				return mug ~= nil
			end, 12)
			if not mug then
				return nil, "the coffee didn't brew"
			end
		end
		walkNear(mug, 4)
		local _, reply, why = invoke("CoffeeIntent", "Take", mug:GetAttribute("Uid"))
		STATE.settle(function()
			return mug:GetAttribute("State") == "Held"
		end, 1)
		if mug:GetAttribute("State") ~= "Held" then
			return nil, tostring(why or reply or "couldn't pick the mug up")
		end
		return mug
	end
	-- A full mug makes the architect draw twice as fast for two minutes.
	-- The drawing table is upstairs in the control room. Going "near" it can
	-- leave you right underneath, downstairs, so use the spots around it.
	function hall.atTable(drawing)
		for i = 1, 6 do
			local spot = drawing:FindFirstChild("Spot" .. i, true)
			if spot and spot:IsA("Attachment") then
				local floor = spot.WorldPosition
				walkNear(floor + Vector3.new(0, 3, 0), 1)
				local root = rootPart()
				if root and math.abs(root.Position.Y - floor.Y - 3) < 4.5 and root.Position.Y > floor.Y + 1.5 then
					task.wait(0.3)
					return true
				end
			end
		end
		return walkNear(drawing, 5)
	end

	function hall.coffee(lot)
		local names = Core.Architect and type(Core.Architect.Attributes) == "table" and Core.Architect.Attributes or {}
		local left = tonumber(me(names.SecondsLeft or "PlansSecondsLeft"))
		local till = num(names.CoffeeUntil or "PlansCoffeeUntil")
		if me(names.Done or "PlansDone") == true or (left and left < 40) or till > Workspace:GetServerTimeNow() or os.clock() < (hall.coffeeAt or 0) then
			return false
		end
		local drawing = lot.Building:FindFirstChild("ArchitectTable", true)
		if not drawing then
			return false
		end
		move.planText = "Now: taking the architect a coffee"
		local mug, why = hall.getCoffee(lot)
		if not mug then
			hall.coffeeAt = os.clock() + 60
			move.lastText = "Coffee for the architect: " .. tostring(why)
			return false
		end
		hall.atTable(drawing)
		local ok, reply, text = invoke("ArchitectIntent", "Coffee")
		task.wait(0.3)
		emptyHands(lot)
		if ok == true then
			hall.coffeeAt = os.clock() + 20
			move.lastText = "Gave the architect a coffee: twice as fast for 2 minutes"
			noteActivity(move.lastText)
			return true
		end
		hall.coffeeAt = os.clock() + 45
		move.lastText = "Coffee for the architect: " .. tostring(text or reply or ok)
		return false
	end

	-- The drive out -----------------------------------------------------------------
	-- Puts you on the ground at a point far away, once that bit of the map has loaded.
	local function standAt(point)
		local root, humanoid, character = rootPart()
		if not root then
			return false
		end
		pcall(function()
			LocalPlayer:RequestStreamAroundAsync(point, 6)
		end)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { character }
		params.RespectCanCollide = true
		local hit
		STATE.settle(function()
			hit = Workspace:Raycast(point + Vector3.new(0, 8, 0), Vector3.new(0, -30, 0), params)
			return hit ~= nil
		end, 8)
		if not hit then
			return false
		end
		if STATE.fastMoves == true then
			character:PivotTo(CFrame.new(hit.Position + Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2 + 0.2, 0)) * root.CFrame.Rotation)
			root.AssemblyLinearVelocity = Vector3.zero
			task.wait(0.5)
			return true
		end
		return followPath(hit.Position, 5)
	end
	local function inDesert()
		local root = rootPart()
		return root ~= nil and root.Position.Z < 0
	end
	-- Through the road tunnel, the way the game means you to. It carries you across
	-- itself once you walk past the middle.
	function hall.drive(site)
		local toDesert = site == "Desert"
		if not Core.Sites then
			local ok, mod = pcall(function()
				return STATE.load(ReplicatedStorage.Balancing.Core.Sites)
			end)
			elevate()
			Core.Sites = ok and type(mod) == "table" and mod or {}
		end
		local sites = Core.Sites.Sites
		local tunnel = type(sites) == "table" and sites.Desert and sites.Desert.Tunnel
		if not tunnel then
			return false, "no tunnel"
		end
		if inDesert() == toDesert then
			return true
		end
		local from = toDesert and sites.Street.Center or sites.Desert.Center
		local pivot = Vector3.new(from.X + (toDesert and tunnel.TownPivotX or tunnel.DesertPivotX), 0, from.Z)
		local way = toDesert and 1 or -1
		if not standAt(pivot - Vector3.new(24 * way, 0, 0)) then
			return false, "couldn't get to the tunnel"
		end
		-- The other half has to load before it lets you across.
		pcall(function()
			LocalPlayer:RequestStreamAroundAsync(pivot + Vector3.new(tunnel.Offset.X, 0, tunnel.Offset.Z) * way, 6)
		end)
		local root, humanoid = rootPart()
		local started = os.clock()
		while root and running() and inDesert() ~= toDesert and os.clock() - started < 25 do
			humanoid:MoveTo(Vector3.new(pivot.X + 20 * way, root.Position.Y, pivot.Z))
			task.wait(0.2)
			root, humanoid = rootPart()
		end
		if humanoid and root then
			humanoid:MoveTo(root.Position)
		end
		task.wait(0.5)
		return inDesert() == toDesert, "the tunnel didn't let me across"
	end
	-- The hall is built: go and work there. Your warehouse keeps earning.
	function hall.go()
		if os.clock() < hall.waitUntil then
			return false
		end
		-- Orders only land at the place you bought them for, and they block new ones
		-- out there. Let them arrive first.
		local coming, d = 0, data()
		for _, order in pairs(d and d.Economy and type(d.Economy.Orders) == "table" and d.Economy.Orders or {}) do
			if type(order) == "table" and (order.Site == nil or order.Site == "Street") then
				coming += 1
			end
		end
		hall.leaveBy = hall.leaveBy or os.clock() + 180
		if coming > 0 and os.clock() < hall.leaveBy then
			move.planText = "The desert hall is ready. Leaving when your last deliveries land"
			return false
		end
		hall.leaveBy = nil
		move.planText = "Now: going out to the desert hall"
		emptyHands(myLot())
		local ok, why = hall.drive("Desert")
		if ok then
			standAt(Vector3.new(0, 2, -6000))
			STATE.settle(function()
				local lot = me("SiteLive") == "Desert" and myLot()
				return lot and lot:FindFirstChild("Building") and lot.Building:FindFirstChild("Taps")
			end, 60)
			local lot = me("SiteLive") == "Desert" and myLot()
			if lot and lot:FindFirstChild("Building") then
				local spawn = lot.Building:FindFirstChild("Spawn")
				if spawn then
					standAt(spawn:GetPivot().Position + Vector3.new(0, 2, 0))
				end
				move.lastText = "At the desert hall"
				noteActivity(move.lastText)
				return true
			end
			why = "the hall didn't load"
			hall.drive("Street")
		end
		hall.away += 1
		return stop("Going to the desert hall: " .. tostring(why), math.min(120 * hall.away, 900))
	end

	-- Fiber -------------------------------------------------------------------------
	local function rowOf(lot, letter)
		local runs = lot.Building:FindFirstChild("FiberRuns")
		return runs and runs:FindFirstChild("Row" .. letter)
	end
	local function isLaid(lot, d, letter)
		local row = rowOf(lot, letter)
		if row and (row:GetAttribute("Laid") == true or row:GetAttribute("Lit") == true) then
			return true
		end
		local site = type(d.Sites) == "table" and type(d.Sites.Desert) == "table" and d.Sites.Desert or {}
		return string.find(tostring(site.FiberRows or ""), letter, 1, true) ~= nil
	end
	local function findDrum(lot)
		for _, item in ipairs(lot.Objects:GetChildren()) do
			-- Never opened: you carry it as it comes, like a reel of lights.
			if item:GetAttribute("Contains") == "FiberDrum" or item:GetAttribute("PartId") == "FiberDrum" then
				return item
			end
		end
		return nil
	end
	-- Carries a drum to the row's head panel, clips it in, walks the fiber to the
	-- far end and clips it in there.
	function hall.layRow(lot, d, letter, rowsLeft)
		local row = rowOf(lot, letter)
		local head, finish = row and row:FindFirstChild("Head"), row and row:FindFirstChild("End")
		if not head or not finish then
			return false, "row " .. letter .. " has no panels"
		end
		build.planText = "Now: laying the fiber for row " .. letter
		local drum = findDrum(lot)
		if not drum then
			if build.pending("FiberDrum") == 0 then
				local ok, why = buy("FiberDrum", math.clamp(rowsLeft, 1, 3))
				if not ok then
					return false, "couldn't buy a fiber drum: " .. tostring(why)
				end
			end
			waitFor(function()
				return findDrum(lot)
			end, 150, build, "Waiting for the fiber drum")
			drum = findDrum(lot)
			if not drum then
				return false, "the fiber drum didn't arrive"
			end
		end
		local uid = drum:GetAttribute("Uid")
		if drum:GetAttribute("State") ~= "Held" then
			emptyHands(lot)
			walkNear(drum, 4)
			invoke("PartIntent", "Take", uid)
			STATE.settle(function()
				return drum:GetAttribute("State") == "Held"
			end, 1)
			if drum:GetAttribute("State") ~= "Held" then
				return false, "couldn't pick the fiber drum up"
			end
		end
		-- Two rows share an aisle, with a panel at each end of it: down its middle is
		-- a straight walk with no racks in the way.
		local from, goal = head:GetPivot().Position, finish:GetPivot().Position
		local middle = from.Z
		for _, other in ipairs(ROWS) do
			local pair = other ~= letter and rowOf(lot, other)
			local at = pair and pair:FindFirstChild("Head") and pair.Head:GetPivot().Position
			if at and math.abs(at.X - from.X) < 2 and math.abs(at.Z - from.Z) < 8 then
				middle = (at.Z + from.Z) / 2
			end
		end
		if not standAt(Vector3.new(from.X, from.Y, middle)) then
			walkNear(head, 5)
		end
		local ok, reply, why
		for try = 1, 3 do
			ok, reply, why = invoke("FiberIntent", "Start", uid, letter)
			-- The server can still think you're back where the drum was.
			if ok == true or reply ~= "TooFar" then
				break
			end
			if try == 2 then
				walkNear(head, 3)
			end
			task.wait(0.6)
		end
		if ok ~= true then
			emptyHands(lot)
			return false, tostring(why or reply)
		end
		-- The fiber pays out behind you, so this part is always on foot.
		local root, humanoid = rootPart()
		local target = Vector3.new(goal.X, from.Y, middle)
		local started, best, bestAt = os.clock(), math.huge, os.clock()
		while root and running() and flat(root.Position, target) > 2.5 and os.clock() - started < 25 do
			humanoid:MoveTo(Vector3.new(target.X, root.Position.Y, target.Z))
			local left = flat(root.Position, target)
			if left < best - 0.5 then
				best, bestAt = left, os.clock()
			elseif os.clock() - bestAt > 2 then
				followPath(Vector3.new(target.X, root.Position.Y, target.Z), 2)
				bestAt = os.clock()
			end
			task.wait(0.15)
			root, humanoid = rootPart()
		end
		ok, reply, why = invoke("FiberIntent", "Finish", uid, letter)
		if ok ~= true then
			invoke("FiberIntent", "Cancel")
			emptyHands(lot)
			return false, tostring(why or reply)
		end
		hall.laid += 1
		build.lastText = "Fiber laid for row " .. letter
		noteActivity(build.lastText)
		return true
	end

	-- The server you have to build yourself -------------------------------------------
	local function kinds()
		if not Core.Staff then
			local ok, mod = pcall(function()
				return STATE.load(ReplicatedStorage.Balancing.Core.Staff)
			end)
			elevate()
			Core.Staff = ok and type(mod) == "table" and mod or {}
		end
		return type(Core.Staff.Kinds) == "table" and Core.Staff.Kinds or {}
	end
	local CLASS = { GenA = "GenANode", GenB = "GenBNode" }
	local function recipe(kind)
		local class = Core.Machines and type(Core.Machines.Classes) == "table" and Core.Machines.Classes[CLASS[kind]]
		return type(class) == "table" and type(class.Parts) == "table" and class.Parts or nil
	end
	local function nodeCost(kind)
		local def = kinds()[kind]
		local cost = def and tonumber(partById[def.Chassis] and partById[def.Chassis].Price) or 0
		for _, part in ipairs(recipe(kind) or {}) do
			cost += tonumber(partById[part.Part] and partById[part.Part].Price) or 0
		end
		return cost
	end
	local function genReady(kind, d)
		local card = partById[kind == "GenB" and "GpuGenB" or "GpuGenA"]
		local need = card and type(card.Unlock) == "table" and tonumber(card.Unlock.Gen) or 0
		return card ~= nil and (tonumber(d.Training and d.Training.Gen) or 0) >= need
	end
	local function handBuilt(kind, d)
		return type(d.HandBuilt) == "table" and d.HandBuilt[CLASS[kind]] ~= nil
	end
	-- A rack with your own server in it and rails still free. Technician orders for
	-- those can finish and then never land, which holds up every rack after them, so
	-- the hub fills them itself.
	function hall.openRack(lot, kind)
		local def, rails = kinds()[kind], STATE.railsUsed(lot)
		for _, item in ipairs(boltedRacks(lot)) do
			if def and item:GetAttribute("PartId") == RACK and rackReady(item) and item:GetAttribute("CoolantLive") == true and freeRail(lot, item, rails) then
				for _, machine in ipairs(machines(lot)) do
					if machine.model:GetAttribute("On") == item:GetAttribute("Uid") and machine.model:GetAttribute("PartId") == def.Chassis then
						return item
					end
				end
			end
		end
		return nil
	end
	-- A rack in every bay and a server in every slot: nothing more fits.
	function hall.full(lot)
		local racks = boltedRacks(lot)
		if #racks < #ROWS * 10 then
			return false
		end
		local rails = STATE.railsUsed(lot)
		for _, rack in ipairs(racks) do
			if freeRail(lot, rack, rails) then
				return false
			end
		end
		return true
	end
	-- Racks the technicians finished more than 90 seconds ago that still aren't in.
	function hall.jammed(d)
		local count = 0
		local staff = type(d.Staff) == "table" and d.Staff or {}
		for _, order in pairs(type(staff.Orders) == "table" and staff.Orders or {}) do
			if type(order) == "table" and order.State == "Done" and not order.Placed and os.time() - (tonumber(order.Done) or os.time()) > 90 then
				count += 1
			end
		end
		return count
	end
	-- Bays the technicians are still working on.
	function hall.orderedBays(d)
		local bays = {}
		for _, order in pairs(type(d.Staff) == "table" and type(d.Staff.Orders) == "table" and d.Staff.Orders or {}) do
			if type(order) == "table" and not (order.State == "Done" and order.Placed) then
				bays[tostring(order.Bay)] = true
			end
		end
		return bays
	end
	-- A rack of yours that isn't finished: no cord, no hose or free rails. Racks from
	-- the technicians land full, but can take a moment to load in.
	hall.odd, hall.own = {}, {}
	function hall.halfRack(lot, d)
		local ordered, rails = hall.orderedBays(d), STATE.railsUsed(lot)
		for _, item in ipairs(boltedRacks(lot)) do
			local uid, bay = item:GetAttribute("Uid"), tostring(item:GetAttribute("Bay"))
			if item:GetAttribute("PartId") == RACK and not ordered[bay] and (not rackReady(item) or item:GetAttribute("CoolantLive") ~= true or freeRail(lot, item, rails)) then
				hall.odd[uid] = hall.odd[uid] or os.clock()
				if hall.own[bay] or os.clock() - hall.odd[uid] > 20 then
					return item
				end
			elseif uid then
				hall.odd[uid] = nil
			end
		end
		return nil
	end
	-- The bays you build in yourself: the last ones with power, coolant and fiber that
	-- the technicians don't have. Keeps up to `many` of them for you.
	function hall.myBays(lot, d, many)
		local ordered, used = hall.orderedBays(d), {}
		for _, rack in ipairs(boltedRacks(lot)) do
			used[tostring(rack:GetAttribute("Bay"))] = true
		end
		local list = {}
		for pass = 1, 2 do
			for row = #ROWS, 1, -1 do
				for number = 10, 1, -1 do
					local bay = ROWS[row] .. number
					-- The ones already kept for you first, then new ones.
					if #list < many and (hall.own[bay] == true) == (pass == 1) and not used[bay] and not ordered[bay] and hall.live(lot, bay) and isLaid(lot, d, ROWS[row]) then
						hall.own[bay], hall.taken[bay] = true, true
						table.insert(list, bay)
					end
				end
			end
		end
		return list
	end
	function hall.pickBay(lot, d)
		return hall.myBays(lot, d, 1)[1]
	end

	-- Keeps the next rack, its ready-built servers and the leads coming while you work,
	-- so you never stand about waiting for a delivery.
	local READY = { GenA = "NodeGenABuilt", GenB = "NodeGenBBuilt" }
	function hall.restock()
		local d, lot = data(), myLot()
		local kind, def = hall.kind, hall.kind and kinds()[hall.kind]
		if not d or not lot or not def or me("SiteLive") ~= "Desert" or not lot:FindFirstChild("Building") then
			return
		end
		local cash = tonumber(d.Economy and d.Economy.Cash) or 0
		local half, rails = hall.halfRack(lot, d), 0
		if half then
			rails = 4
			for _, item in ipairs(lot.Objects:GetChildren()) do
				if item:GetAttribute("Rail") ~= nil and item:GetAttribute("On") == half:GetAttribute("Uid") then
					rails -= 1
				end
			end
		end
		local spare = cash - num("StaffWage") * 10
		local each = nodeCost(kind) * 1.3
		local here = liquid.arrived(lot, def.Chassis, READY[kind]) + build.pending(READY[kind])
		-- Two more racks after this one, when there are bays and the money for them.
		local ahead = 0
		if hall.more == true then
			ahead = math.clamp(math.floor((spare - 200000) / each + here - rails) // 4, 0, 2)
			ahead = #hall.myBays(lot, d, ahead)
		end
		local crates = build.pending(RACK)
		for _, item in ipairs(lot.Objects:GetChildren()) do
			local box = item:GetAttribute("Kind") == "Box" and item:GetAttribute("Open") ~= true and item:GetAttribute("Contains") == RACK
			if box or item:GetAttribute("PartId") == RACK and item:GetAttribute("Kind") == "Rack" and item:GetAttribute("Bolted") ~= true then
				crates += 1
			end
		end
		if crates < ahead then
			-- One at a time: two in one order come in a container at the dock.
			buy(RACK)
		end
		-- Swapping old servers out: the next few wait here, so a slot is never empty long.
		local swapping = os.clock() < (hall.swapTill or 0)
		local swaps = swapping and math.min(hall.swapLeft or 0, 8) or 0
		local want = math.min(rails + swaps + ahead * 4 - here, math.floor(spare / each), 8)
		if kind == "GenA" and genReady("GenB", d) and handBuilt("GenB", d) then
			want = 0
		end
		if want > 0 and (want >= 4 or here == 0) then
			local ok, why = buy(READY[kind], want)
			if not ok then
				build.lastText = "Couldn't buy ready-built servers: " .. tostring(why)
			end
		end
		-- A swap uses the old server's own leads again.
		if ahead == 0 and (rails == 0 or swapping) then
			return
		end
		local free = {}
		for _, cable in ipairs(lot.Cables:GetChildren()) do
			local a, b = cable:FindFirstChild("EndA"), cable:FindFirstChild("EndB")
			local id = cable:GetAttribute("CableId")
			if type(id) == "string" and a and b and a:GetAttribute("State") ~= "Plugged" and b:GetAttribute("State") ~= "Plugged" then
				free[id] = (free[id] or 0) + 1
			end
		end
		-- They come many to a box, which is one order instead of one each.
		for id, amount in pairs({ PatchPower = 16, FiberLead = 16, RackCord = 4, CoolantHose = 4 }) do
			local _, boxed = build.leadBox(lot, id)
			if (free[id] or 0) + boxed + build.pending(id) < amount / 4 then
				buy(id, amount)
			end
		end
	end
	function hall.keepStocked(kind)
		hall.kind = kind
		hall.stockTill = os.clock() + 60
		if hall.stocking then
			return
		end
		hall.stocking = true
		task.spawn(function()
			while running() and STATE.autoBuild == true and os.clock() < hall.stockTill do
				local ok, err = pcall(hall.restock)
				if not ok then
					STATE.lastError = tostring(err)
				end
				task.wait(2)
			end
			hall.stocking = false
		end)
	end
	-- Technicians are the slow part, so you build racks next to them.
	function hall.extra(lot, d, cash)
		local kind = genReady("GenB", d) and handBuilt("GenB", d) and "GenB" or handBuilt("GenA", d) and "GenA" or nil
		if not kind then
			return nil
		end
		if hall.halfRack(lot, d) then
			return kind
		end
		-- Servers you've already paid for never stay on the floor.
		if liquid.arrived(lot, kinds()[kind].Chassis, READY[kind]) >= 4 and hall.pickBay(lot, d) then
			return kind
		end
		-- A whole rack's worth, so one never stands half empty.
		local wages = num("StaffWage") * 10
		if hall.more == true and cash >= nodeCost(kind) * 1.3 * 4 + wages and hall.pickBay(lot, d) then
			return kind
		end
		return nil
	end
	-- Builds one next-gen server by hand.
	function hall.byHand(lot, d, cash, kind)
		local def, parts = kinds()[kind], recipe(kind)
		if not def or not parts then
			return false, "the game has no " .. kind .. " server"
		end
		local again = handBuilt(kind, d) and READY[kind] ~= nil
		if again then
			hall.keepStocked(kind)
			build.openContainers(lot)
			-- Empty pallets and boxes pile up where the van unloads, and then nothing
			-- more can land.
			local rubbish = 0
			for _, item in ipairs(lot.Objects:GetChildren()) do
				if item:GetAttribute("Kind") == "Box" and item:GetAttribute("Open") == true and (item:GetAttribute("Flat") == true or item:GetAttribute("Items") == 0) then
					rubbish += 1
				end
			end
			if rubbish >= 3 then
				build.planText = "Now: clearing the empty pallets and boxes"
				emptyHands(lot)
				recycleBoxes(lot)
			end
		end
		local rack = hall.halfRack(lot, d)
		local half = rack
		if rack and not (rackReady(rack) and rack:GetAttribute("CoolantLive") == true and freeRail(lot, rack)) then
			rack = nil
		end
		local ordered, rails = hall.orderedBays(d), STATE.railsUsed(lot)
		for _, item in ipairs(rack and {} or boltedRacks(lot)) do
			if item:GetAttribute("PartId") == RACK and rackReady(item) and item:GetAttribute("CoolantLive") == true and freeRail(lot, item, rails) and not ordered[tostring(item:GetAttribute("Bay"))] then
				rack = rack or item
			end
		end
		if not rack then
			-- A rack that's in but has no hose yet.
			for _, item in ipairs(boltedRacks(lot)) do
				local tap = build.liquid.coolTap(lot, item)
				if item:GetAttribute("PartId") == RACK and item:GetAttribute("CoolantLive") ~= true and rackReady(item) and tap then
					build.planText = "Now: plugging the coolant hose into rack " .. tostring(item:GetAttribute("Bay"))
					return build.liquid.hose(lot, item, tap)
				end
			end
			local bay = again and (half and half:GetAttribute("Bay") or hall.pickBay(lot, d)) or nil
			build.planText = bay and "Now: setting up a rack by hand in bay " .. bay or "Now: setting up the first desert rack"
			if bay and not half and build.pending(RACK) > 0 then
				waitFor(function()
					return crateOf(lot, RACK) or looseRack(lot)
				end, 90, build, "Waiting for the rack")
			end
			hall.only = bay
			local fine, ok, why = pcall(setUpRack, lot, d, build, RACK)
			hall.only = nil
			if not fine then
				return false, tostring(ok)
			end
			return ok, why or "waiting for the rack"
		end
		local uid = rack:GetAttribute("Uid")
		local node = liquid.waitingNode(lot, def.Chassis, uid)
		if not node and again then
			-- Ready-built: no parts to fit, just rack it and plug it in.
			build.planText = string.format("Now: filling rack %s by hand", tostring(rack:GetAttribute("Bay")))
			waitFor(function()
				return liquid.arrived(lot, def.Chassis, READY[kind]) > 0
			end, 100, build, "Waiting for the ready-built servers")
			node = liquid.waitingNode(lot, def.Chassis, uid)
			local box = liquid.builtBoxes(lot, def.Chassis, READY[kind])[1]
			if not node and box then
				emptyHands(lot)
				walkNear(box, 3)
				invoke("PartIntent", "OpenBox", box:GetAttribute("Uid"))
				task.wait(1)
				node = liquid.waitingNode(lot, def.Chassis, uid)
			end
			if not node then
				return false, "the ready-built servers didn't arrive yet"
			end
		end
		local plan = { rack = rack, steps = {}, wanted = {}, nodeId = def.Chassis, building = node, fiber = true }
		local filled = {}
		for _, part in ipairs(node and machineParts(caseTree(node) or { Case = {} }) or {}) do
			filled[part.path] = true
		end
		for _, part in ipairs(parts) do
			table.insert(plan.steps, { path = part.Socket, id = part.Part })
			if not filled[part.Socket] then
				plan.wanted[part.Part] = (plan.wanted[part.Part] or 0) + 1
			end
		end
		if not node then
			plan.wanted[def.Chassis] = 1
			if cash < nodeCost(kind) * 1.1 then
				build.planText = string.format("Next: a %s server by hand ($%s)", tostring(def.NodeName), shortNumber(nodeCost(kind) * 1.1))
				return nil
			end
		end
		local first = not handBuilt(kind, d)
		build.planText = string.format("Now: building %s %s by hand in rack %s", first and "the first" or "a", tostring(def.NodeName), tostring(rack:GetAttribute("Bay")))
		local done, why = buildNode(lot, plan)
		if done then
			build.built += 1
			build.lastText = (first and "First " or "Another ") .. tostring(def.NodeName) .. " running"
			if not first and not freeRail(lot, rack) then
				hall.handRacks = (hall.handRacks or 0) + 1
				build.lastText = "Finished rack " .. tostring(rack:GetAttribute("Bay")) .. " by hand"
			end
			noteActivity(build.lastText)
		end
		return done, why
	end

	-- Once the hall is full, the parts the daily crate and codes give have nowhere to go
	-- and pile up at the dock. Sold after 5 minutes lying around. Anything special
	-- (exclusive parts) stays, and so do E8 parts while there are servers left to swap.
	hall.idleSeen = {}
	function hall.sellSpares(lot, d)
		local keep = {}
		-- Flight computers waiting for the rocket.
		if STATE.autoRocket == true then
			keep.NodeN4 = true
		end
		local new, old = kinds().GenB, kinds().GenA
		local swapping = false
		for _, item in ipairs(genReady("GenB", d) and old and lot.Objects:GetChildren() or {}) do
			swapping = swapping or (item:GetAttribute("Rail") ~= nil and item:GetAttribute("PartId") == old.Chassis)
		end
		if swapping then
			if new then
				keep[new.Chassis] = true
			end
			if READY.GenB then
				keep[READY.GenB] = true
			end
			for _, part in ipairs(recipe("GenB") or {}) do
				keep[part.Part] = true
			end
		end
		local built = { [READY.GenA or ""] = true, [READY.GenB or ""] = true }
		local wanted = { Gpu = true, Ram = true, Cpu = true, Psu = true, Motherboard = true, Cooler = true, Fan = true, Storage = true, Case = true, Rack = true }
		local now, seen, sold = os.clock(), {}, 0
		for _, item in ipairs(lot.Objects:GetChildren()) do
			local uid, box = item:GetAttribute("Uid"), item:GetAttribute("Kind") == "Box"
			local id
			if box then
				id = item:GetAttribute("Open") ~= true and item:GetAttribute("Contains") or nil
			else
				id = item:GetAttribute("PartId")
			end
			local def = type(id) == "string" and partById[id] or nil
			local spare = uid and id and item:GetAttribute("State") == "Loose" and item:GetAttribute("Rail") == nil and item:GetAttribute("Bolted") ~= true and not keep[id] and (built[id] == true or def ~= nil and wanted[def.Kind] == true and not def.Exclusive and def.Sold ~= false)
			if spare and not box and item:GetAttribute("HostKind") == "Machine" then
				local tree = caseTree(item)
				for _, part in ipairs(tree and machineParts(tree) or {}) do
					if partById[part.id] and partById[part.id].Exclusive then
						spare = false
					end
				end
			end
			if spare then
				seen[uid] = hall.idleSeen[uid] or now
				if now - seen[uid] > 300 and sold < 8 and running() then
					emptyHands(lot)
					STATE.clearTop(lot, item)
					walkNear(item, 4)
					local _, value = invoke("ShopIntent", "Sell", uid)
					STATE.settle(function()
						return item.Parent == nil
					end, 0.8)
					if item.Parent then
						-- Wouldn't sell: don't keep walking back to it.
						seen[uid] = now + 900
					else
						sold += 1
						rig.sold += tonumber(value) or 0
					end
				end
			end
		end
		hall.idleSeen = seen
		if sold > 0 then
			recycleBoxes(lot)
			build.lastText = string.format("Sold %d spare part%s the full hall has no room for", sold, sold == 1 and "" or "s")
			noteActivity(build.lastText)
		end
		return sold
	end

	-- E8 for A8 ------------------------------------------------------------------------
	-- An E8 has twice the compute of an A8 and fits the same rack, so once the hall is
	-- full the old servers go one at a time: the new one is here before the old one is
	-- sold, and the rack, its cord, its hose and the leads all stay.
	-- Returns the next old server to replace, or nil when there's nothing to gain.
	function hall.swapNext(lot, d, cash)
		local new, old = kinds().GenB, kinds().GenA
		if not new or not old or not genReady("GenB", d) or not recipe("GenB") then
			return nil
		end
		-- With no run going, compute past what people ask for earns nothing.
		local training = type(d.Training) == "table" and d.Training or {}
		local def = genDef(tonumber(training.Gen) or 0)
		local active = type(training.Run) == "table" and training.Run.Active == true
		if not active and def and num("SiteCompute") >= (tonumber(def.DemandCap) or math.huge) then
			return nil
		end
		local racks, left = {}, 0
		for _, machine in ipairs(machines(lot)) do
			local model = machine.model
			local on, id = model:GetAttribute("On"), model:GetAttribute("PartId")
			if model:GetAttribute("Rail") ~= nil and on and (id == old.Chassis or id == new.Chassis) then
				local rack = racks[on] or { new = 0, bay = tostring(model:GetAttribute("RackBay") or on) }
				racks[on] = rack
				if id == new.Chassis then
					rack.new += 1
				else
					-- Ones with special cards in them are yours to keep.
					local special = false
					for _, part in ipairs(machineParts(machine.tree)) do
						special = special or (partById[part.id] ~= nil and partById[part.id].Exclusive == true)
					end
					if not special then
						rack.node = rack.node or model
						left += 1
					end
				end
			end
		end
		hall.swapLeft = left
		-- The rack that's furthest along first.
		local best
		for _, rack in pairs(racks) do
			if rack.node and (not best or rack.new > best.new or rack.new == best.new and rack.bay < best.bay) then
				best = rack
			end
		end
		if not best then
			return nil
		end
		local price = nodeCost("GenB") * (handBuilt("GenB", d) and 1.3 or 1.15)
		if cash < price and liquid.arrived(lot, new.Chassis, READY.GenB) + build.pending(READY.GenB) == 0 then
			build.planText = string.format("Next: swap a server for a %s, twice as fast ($%s, %d to go)", tostring(new.NodeName), shortNumber(price), left)
			return nil
		end
		return best.node
	end
	function hall.swap(lot, d, cash, node, kind)
		local def = kinds()[kind]
		local bay = tostring(node:GetAttribute("RackBay") or "?")
		if handBuilt(kind, d) then
			hall.swapTill = os.clock() + 60
			hall.keepStocked(kind)
			build.openContainers(lot)
			build.planText = string.format("Now: swapping a server in rack %s for a %s", bay, tostring(def.NodeName))
			waitFor(function()
				return liquid.arrived(lot, def.Chassis, READY[kind]) > 0
			end, 100, build, "Waiting for the ready-built servers")
			if liquid.arrived(lot, def.Chassis, READY[kind]) == 0 then
				return false, "the ready-built servers didn't arrive yet"
			end
		end
		build.lastText = "Taking the old server out of rack " .. bay
		-- From here its slot counts as an open rail, so it isn't ordered for twice.
		hall.swapLeft = math.max((hall.swapLeft or 1) - 1, 0)
		local out, why = liquid.sellNode(lot, node)
		if not out then
			return false, why
		end
		d = data() or d
		local ok, err = hall.byHand(lot, d, tonumber(d.Economy and d.Economy.Cash) or cash, kind)
		if ok then
			hall.swapped = (hall.swapped or 0) + 1
			build.lastText = string.format("Swapped a server in rack %s for a %s", bay, tostring(def.NodeName))
			noteActivity(build.lastText)
		end
		return ok, err
	end

	-- The electrician ------------------------------------------------------------------
	-- The hall comes with no power and no coolant. Each pod is two rows: its wiring
	-- first, then its liquid loop, one job at a time.
	local function crewDone(d, id)
		for piece in string.gmatch(tostring(me("ContractorOwned") or ""), "[^,]+") do
			if piece == id then
				return true
			end
		end
		for _, place in ipairs({ d.Premises, type(d.Sites) == "table" and d.Sites.Desert }) do
			for _, item in pairs(type(place) == "table" and type(place.Upgrades) == "table" and place.Upgrades or {}) do
				if item == id then
					return true
				end
			end
		end
		return false
	end
	-- Power and coolant both on over a bay.
	local function bayLive(lot, bay)
		local taps, ctaps = lot.Building:FindFirstChild("Taps"), lot.Building:FindFirstChild("CTaps")
		local tap, ctap = taps and taps:FindFirstChild("Tap" .. bay), ctaps and ctaps:FindFirstChild("CTap" .. bay)
		return tap ~= nil and ctap ~= nil and tap:GetAttribute("Live") == true and ctap:GetAttribute("Live") == true
	end
	hall.live = bayLive
	local function racked(lot)
		local used = {}
		for _, rack in ipairs(boltedRacks(lot)) do
			used[tostring(rack:GetAttribute("Bay"))] = true
		end
		return used
	end
	function hall.wire(lot, d, cash)
		local jobs = Core.Contractor and Core.Contractor.Jobs or {}
		local active = me("ContractorJob")
		if type(active) == "string" and active ~= "" then
			hall.wiring = "Brightwire is on the " .. tostring(jobs[active] and jobs[active].Name or active)
			return
		end
		hall.wiring = nil
		local want
		local thermo = lot.Building:FindFirstChild("Thermometer", true)
		if thermo and thermo:GetAttribute("Heat") ~= nil and thermo:GetAttribute("Heat") ~= "Ok" then
			for number = 5, 8 do
				want = want or (not crewDone(d, "DesertChiller" .. number) and "DesertChiller" .. number) or nil
			end
		end
		if not want then
			-- Bays you could fill right now. The next pod waits until they're nearly gone.
			local open, used = 0, racked(lot)
			for _, letter in ipairs(ROWS) do
				for number = 1, 10 do
					local bay = letter .. number
					if bayLive(lot, bay) and not used[bay] and not hall.taken[bay] then
						open += 1
					end
				end
			end
			for pod = 1, 6 do
				for _, id in ipairs({ "DesertPod" .. pod, "DesertLoop" .. pod }) do
					want = want or (not crewDone(d, id) and id) or nil
				end
			end
			-- Sooner when there's the cash to fill those bays as well.
			local price = want and jobs[want] and tonumber(jobs[want].Price) or math.huge
			if want and open > 4 and cash < price * 1.05 + (open + 2) * nodeCost(hall.kind or "GenA") * 1.3 * 4 then
				return
			end
		end
		local job = want and jobs[want]
		if not job then
			return
		end
		local price = tonumber(job.Price) or math.huge
		if cash < price * 1.05 then
			hall.wiring = string.format("Saving for the %s ($%s)", tostring(job.Name or want), shortNumber(price))
			return
		end
		if os.clock() - (goalOrderedAt[want] or -math.huge) < 45 then
			return
		end
		goalOrderedAt[want] = os.clock()
		local ok, reply, why = invoke("ContractorIntent", "Order", want)
		if ok == true then
			hall.wiring = "Brightwire is on the " .. tostring(job.Name or want)
			move.lastText = "Hired Brightwire: " .. tostring(job.Name or want)
			noteActivity(move.lastText)
			notify("Electrician", tostring(job.Name or want) .. " is on the way")
		else
			move.lastText = tostring(job.Name or want) .. ": " .. tostring(why or reply)
		end
	end

	-- Technicians ---------------------------------------------------------------------
	local function crew(d)
		local list = {}
		local staff = type(d.Staff) == "table" and d.Staff or {}
		for _, person in pairs(type(staff.Crew) == "table" and staff.Crew or {}) do
			if type(person) == "table" and person.Role == "Technician" then
				table.insert(list, person)
			end
		end
		return list
	end
	local function activeOrders(d)
		local count = 0
		local staff = type(d.Staff) == "table" and d.Staff or {}
		for _, order in pairs(type(staff.Orders) == "table" and staff.Orders or {}) do
			if type(order) == "table" and order.State ~= "Done" then
				count += 1
			end
		end
		return count
	end
	local function ask(action, what)
		local reply, code, text = invoke("StaffIntent", action, what)
		if type(reply) == "table" then
			return reply.Ok == true, tostring(reply.Code or ""), tostring(reply.Text or reply.Code or "no")
		end
		return reply == true, tostring(code or ""), tostring(text or code or "no")
	end
	-- Hires the fastest technicians that pay for themselves, and swaps slower ones out
	-- for them. `left` is how many racks there still are to build. The game puts new
	-- people on the board every 5 minutes: slot 1 is always the free one.
	function hall.crew(d, cash, left, rackTF, want)
		local staff, hired = Core.Staff, crew(d)
		if not Core.Crew then
			local ok, mod = pcall(function()
				return STATE.load(ReplicatedStorage.Shared.Core.Crew)
			end)
			elevate()
			Core.Crew = ok and type(mod) == "table" and mod or {}
		end
		local ok, board = pcall(function()
			return Core.Crew.Applicants(Core.Crew.Read(d.Staff), nil, "Technician")
		end)
		elevate()
		board = ok and type(board) == "table" and board or {}
		local function speedOf(trait)
			local def = type(staff.Traits) == "table" and staff.Traits[trait or "Plain"]
			return def and tonumber(def.Speed) or 1
		end
		local total, slowest = 0, nil
		for _, person in ipairs(hired) do
			total += speedOf(person.Trait)
			if not slowest or speedOf(person.Trait) < speedOf(slowest.Trait) then
				slowest = person
			end
		end
		local minutes = 0
		for _, step in ipairs(type(staff.Steps) == "table" and staff.Steps or {}) do
			minutes += (tonumber(step.Minutes) or 0) * (step.Id == "Node" and 4 or 1)
		end
		minutes = minutes > 0 and minutes or 12
		local compute = math.max(num("SiteCompute"), 1)
		local perRack = num("IncomePerMin") / compute * rackTF
		-- What the extra speed earns: every rack left lands that much sooner.
		local function worth(before, after, fee)
			if fee <= 0 then
				return true
			end
			local saved = left * minutes / math.max(before, 1) - left * minutes / math.max(after, 1)
			return saved * left / 2 * perRack > fee * 3 and cash >= fee * 1.2
		end
		local full = #hired >= want
		local from = full and slowest and speedOf(slowest.Trait) or 1
		local best
		for _, person in ipairs(board) do
			if person.Taken ~= true then
				local speed, fee = speedOf(person.Trait), tonumber(person.Fee) or 0
				local good = full and speed > from + 0.01 or not full
				if good and worth(total, total - from + speed, fee) then
					if not best or speed > best.speed or (speed == best.speed and fee < best.fee) then
						best = { key = person.Key, speed = speed, fee = fee, name = person.Name, trait = person.Trait }
					end
				end
			end
		end
		if not best and not full then
			best = { key = "Technician:1", speed = 1, fee = 0, name = "a technician", trait = "Plain" }
		end
		if not best then
			return false
		end
		if full then
			local gone, _, text = ask("LetGo", slowest.Id)
			if not gone then
				build.lastText = "Swapping a technician: " .. text
				return false
			end
			task.wait(0.4)
		end
		local took, _, text = ask("HireApplicant", best.key)
		if not took then
			build.lastText = "Hiring a technician: " .. text
			return false
		end
		local extra = best.speed > 1 and string.format(" (%s, %d%% faster)", tostring(best.trait), math.floor((best.speed - 1) * 100 + 0.5)) or ""
		build.lastText = "Hired " .. tostring(best.name) .. extra
		noteActivity(build.lastText .. " for the desert hall")
		task.wait(0.4)
		return true
	end
	-- Orders the best racks you can pay for in rows with fiber, keeps just enough
	-- technicians for them, and lets them go when there's nothing left to build.
	function hall.staff(lot, d, cash)
		if me("StaffUnlocked") ~= true or os.clock() < (hall.staffAt or 0) then
			return
		end
		hall.staffAt = os.clock() + 5
		local kind = genReady("GenB", d) and handBuilt("GenB", d) and "GenB" or handBuilt("GenA", d) and "GenA" or "Liquid"
		local def = kinds()[kind]
		if not def then
			return
		end
		local rackTF = tonumber(def.TF) or 0
		local each = kind == "Liquid" and 1300000 or nodeCost(kind) * 1.3
		local price = each * (tonumber(def.Nodes) or 4) + 50000
		local rules = type(Core.Staff.Wage) == "table" and Core.Staff.Wage or {}
		local wage = tonumber(rules.PerMinute) or 2000000
		local active, hired = activeOrders(d), crew(d)
		local jam = hall.jammed(d)
		for _, rack in ipairs(boltedRacks(lot)) do
			hall.taken[tostring(rack:GetAttribute("Bay"))] = true
		end
		-- You put a rack in far faster than they do, so they only keep enough to stay
		-- busy. Ones they haven't started are cancelled (all the money comes back) and
		-- you build those. They get everything if building by hand keeps failing.
		local most = tonumber(Core.Staff.MaxOrders) or 24
		if handBuilt(kind, d) and READY[kind] and (hall.failed or 0) < 3 then
			most = math.min(most, (tonumber(Core.Staff.MaxHired) or 4) + 2)
			local waiting = {}
			for _, order in pairs(type(d.Staff.Orders) == "table" and d.Staff.Orders or {}) do
				if type(order) == "table" and order.State == "Waiting" and (tonumber(order.Work) or 0) == 0 and order.Id ~= nil then
					table.insert(waiting, order)
				end
			end
			table.sort(waiting, function(a, b)
				return (tonumber(a.Id) or 0) > (tonumber(b.Id) or 0)
			end)
			local back = 0
			for _, order in ipairs(waiting) do
				if active <= most or not running() then
					break
				end
				if not ask("Cancel", order.Id) then
					break
				end
				active -= 1
				back += 1
				cash += tonumber(order.Price) or 0
				hall.taken[tostring(order.Bay)] = nil
				task.wait(0.3)
			end
			if back > 0 then
				build.lastText = string.format("Took %d waiting racks off the technicians to build by hand", back)
				noteActivity(build.lastText)
			end
		end
		-- Enough for what you're training now: more than that earns nothing.
		local gen = tonumber(d.Training and d.Training.Gen) or 0
		local aim = genDef(gen + 1) or genDef(gen)
		local goal = aim and tonumber(aim.DemandCap) or math.huge
		-- SiteCompute already has the warehouse you're away from in it. Right after
		-- arriving it can lag behind, so the save's own number for this site backs it up.
		local site = type(d.Training) == "table" and type(d.Training.Site) == "table" and tonumber(d.Training.Site.Compute) or 0
		local have = math.max(num("SiteCompute"), site + num("AwayCompute")) + active * rackTF
		local full = hall.full(lot)
		hall.more = jam == 0 and have < goal and not full
		local done = full and string.format("The desert hall is full: all %d racks are in", #ROWS * 10) or "The desert hall has all the racks your AI can use right now"
		local short, placed = jam > 0, 0
		for _, letter in ipairs(ROWS) do
			for number = 1, 10 do
				if short then
					break
				end
				local bay = letter .. number
				if def.Fiber ~= true or isLaid(lot, d, letter) then
					if not hall.taken[bay] and bayLive(lot, bay) and placed < 8 and active < most and have < goal and running() then
						if cash < price + wage * 4 * 10 then
							short = true
						else
							local ok, code, text = ask("Order", { Bay = bay, Kind = kind })
							if ok then
								placed += 1
								active += 1
								have += rackTF
								cash -= price
								hall.ordered += 1
								hall.taken[bay] = true
							elseif code == "BayTaken" or code == "BayOrdered" or code == "RackFull" or code == "WrongRack" then
								hall.taken[bay] = true
							elseif code == "CantAfford" or code == "TooMany" then
								short = true
							elseif code ~= "Busy" then
								build.lastText = "Rack order for " .. bay .. ": " .. text
								hall.staffAt = os.clock() + 60
								short = true
							end
							task.wait(0.35)
						end
					end
				end
				if short then
					break
				end
			end
			if short then
				break
			end
		end
		if placed > 0 then
			build.lastText = string.format("Ordered %d %s%s from the technicians", placed, tostring(def.Name), placed == 1 and "" or "s")
			noteActivity(build.lastText)
		end
		if active > 0 then
			hall.idleAt = nil
			build.planText = string.format("Technicians are building %d rack%s at the desert hall", active, active == 1 and "" or "s")
			if jam > 0 then
				build.planText = string.format("%d finished rack%s stuck: this server isn't setting them down. Try Server Hop in the Player tab", jam, jam == 1 and " is" or "s are")
				if hall.jamTold ~= true then
					hall.jamTold = true
					noteActivity("Technicians look stuck on this server. Try Server Hop")
					notify("Technicians stuck", "Your racks are finished but this server isn't setting them down. Try Server Hop in the Player tab")
				end
			else
				hall.jamTold = nil
			end
			local want = math.min(active, tonumber(Core.Staff.MaxHired) or 4)
			-- Racks still to build: the ones on order, plus every empty bay your AI can use.
			local used, empty = {}, 0
			for _, rack in ipairs(boltedRacks(lot)) do
				used[tostring(rack:GetAttribute("Bay"))] = true
			end
			for _, order in pairs(type(d.Staff.Orders) == "table" and d.Staff.Orders or {}) do
				if type(order) == "table" and order.State ~= "Done" then
					used[tostring(order.Bay)] = true
				end
			end
			for _, letter in ipairs(ROWS) do
				for number = 1, 10 do
					empty += used[letter .. number] and 0 or 1
				end
			end
			local left = active + math.clamp(math.ceil((goal - have) / math.max(rackTF, 1)), 0, empty)
			for _ = 1, 4 do
				if not hall.crew(data() or d, tonumber(d.Economy and d.Economy.Cash) or cash, left, rackTF, want) then
					break
				end
				task.wait(0.6)
			end
		elseif #hired > 0 then
			build.planText = hall.more and "Next: another desert rack" or done
			-- They get paid even when there's nothing to do. Ones you paid a fee for stay.
			hall.idleAt = hall.idleAt or os.clock()
			if os.clock() - hall.idleAt > 120 then
				for _, person in ipairs(hired) do
					if person.Trait == nil or person.Trait == "Plain" then
						ask("LetGo", person.Id)
						task.wait(0.4)
					end
				end
				hall.idleAt = nil
				noteActivity("Let the technicians go: nothing left to build")
			end
		elseif short then
			build.planText = string.format("Saving for the next desert rack ($%s)", shortNumber(price))
		else
			build.planText = done
		end
	end

	-- One round of work at the hall.
	function hall.step(lot, d, cash)
		move.planText = hall.wiring or "Working at the desert hall. Your warehouse keeps earning"
		if STATE.autoBuild ~= true then
			return
		end
		-- Left standing in the tunnel: go back inside.
		local root, spawn = rootPart(), lot.Building:FindFirstChild("Spawn")
		if root and spawn and flat(root.Position, spawn:GetPivot().Position) > 500 then
			standAt(spawn:GetPivot().Position + Vector3.new(0, 2, 0))
		end
		for _, machine in ipairs(machines(lot)) do
			local model = machine.model
			if build.isServer(model) and model:GetAttribute("Rail") ~= nil and model:GetAttribute("Running") ~= true and machineTF(machine.tree) > 0 then
				powerOn(machine)
			end
		end
		hall.wire(lot, d, cash)
		move.planText = hall.wiring or move.planText
		hall.staff(lot, d, cash)
		if os.clock() < hall.waitUntil then
			return
		end
		local todo = {}
		for _, letter in ipairs(ROWS) do
			if rowOf(lot, letter) and not isLaid(lot, d, letter) then
				table.insert(todo, letter)
			end
		end
		-- Row A's fiber, then the first server by hand, then the other rows.
		local byHand = not handBuilt("GenA", d) and "GenA" or genReady("GenB", d) and not handBuilt("GenB", d) and "GenB" or nil
		byHand = byHand or (hall.openRack(lot, "GenB") and "GenB") or (hall.openRack(lot, "GenA") and (genReady("GenB", d) and handBuilt("GenB", d) and "GenB" or "GenA")) or nil
		-- Nothing else to do out here: build a rack alongside the technicians.
		byHand = byHand or (#todo == 0 and me("StaffUnlocked") == true and hall.extra(lot, d, cash)) or nil
		-- Full: nothing new fits, so old servers make way for better ones.
		local old
		if hall.full(lot) then
			byHand, old = nil, hall.swapNext(lot, d, cash)
		end
		local ok, why
		local place = freeBay(lot, true) ~= nil or #boltedRacks(lot) > 0
		if todo[1] == "A" or (todo[1] and not (byHand and place)) then
			ok, why = hall.layRow(lot, d, todo[1], #todo)
		elseif byHand and not place then
			build.planText = hall.wiring or "Waiting for power and coolant at the first racks"
			return
		elseif old then
			ok, why = hall.swap(lot, d, cash, old, "GenB")
		elseif byHand then
			ok, why = hall.byHand(lot, d, cash, byHand)
		elseif me("StaffUnlocked") ~= true and byHand == nil and not hall.full(lot) then
			build.planText = "Waiting for the game to unlock technicians"
			return
		else
			if hall.full(lot) then
				hall.sellSpares(lot, d)
			end
			-- Every row is wired and there's no bay left for you: spare leads and
			-- empty boxes go.
			if crewDone(d, "DesertLoop6") and (hall.kind or hall.more == false) and not hall.halfRack(lot, d) and #hall.myBays(lot, d, 1) == 0 then
				local sold = false
				for _, item in ipairs(lot.Objects:GetChildren()) do
					if item:GetAttribute("PartId") == "Box_LeadBox" and item:GetAttribute("State") == "Loose" and running() then
						emptyHands(lot)
						walkNear(item, 4)
						invoke("ShopIntent", "Sell", item:GetAttribute("Uid"))
						STATE.settle(function()
							return item.Parent == nil
						end, 0.6)
						sold = true
					end
				end
				recycleBoxes(lot)
				if sold then
					hall.stockTill = 0
					emptyHands(lot)
				end
			end
			return
		end
		if ok == true then
			hall.failed = 0
			move.lastText = build.lastText
			rig.nextAt = os.clock() + 1
			recycleBoxes(lot)
		elseif ok == false then
			hall.failed = (hall.failed or 0) + 1
			stop("Desert hall: " .. tostring(why), math.min(10 * hall.failed, 120))
		end
	end
	STATE.hall = hall
end

-- Desert land, then the architect, then the crew. The street warehouse keeps
-- earning the whole time. Nothing here runs until Frontier has shipped and
-- the cash for the next payment is actually there.
local function stepDesert(lot, d, cashNow)
	local rules = Core.Build
	local land = type(rules) == "table" and rules.Land
	if type(land) ~= "table" then
		return
	end
	if tierName(d, lot) ~= (land.NeedsPremises or "BigWarehouse") then
		return
	end
	local gen = tonumber(d.Training and d.Training.Gen) or 0
	if gen < (tonumber(land.NeedsGen) or 7) then
		return
	end
	local site = type(d.Sites) == "table" and type(d.Sites.Desert) == "table" and d.Sites.Desert or {}
	local owned = site.Owned == true or (tonumber(site.Owned) or 0) > 0
	local function lately(seconds)
		return os.clock() - (move.desertAt or 0) < seconds
	end
	local function stamp()
		move.desertAt = os.clock()
	end
	if not owned then
		local price = tonumber(land.Price) or 0
		if cashNow < price then
			move.planText = string.format("Saving for the desert land ($%s of $%s)", shortNumber(cashNow), shortNumber(price))
			return
		end
		if lately(30) then
			return
		end
		stamp()
		local ok, reply, why = invoke("BuildIntent", "BuyLand")
		local text = tostring(why or reply or ok)
		if ok == true or string.find(string.lower(text), "yours", 1, true) then
			move.lastText = "Bought the desert land"
			noteActivity(move.lastText)
			notify("Desert land", "The land is yours. The architect is next")
		else
			move.lastText = "Desert land: " .. text
		end
		return
	end
	local plans = type(site.Plans) == "table" and site.Plans or {}
	local hired = plans.Hired == true or (tonumber(plans.Hired) or 0) > 0
	local blueprints = plans.Done == true or (tonumber(plans.Done) or 0) > 0
	if not hired then
		local fee = tonumber(Core.Architect and Core.Architect.Fee) or 0
		if cashNow < fee then
			move.planText = string.format("Next: the desert architect ($%s)", shortNumber(fee))
			return
		end
		if lately(30) then
			return
		end
		stamp()
		local ok, reply, why = invoke("ArchitectIntent", "Hire")
		if ok ~= true and string.find(string.lower(tostring(why or reply or "")), "table", 1, true) then
			local drawing = lot:FindFirstChild("ArchitectTable", true)
			if drawing then
				build.hall.atTable(drawing)
				ok, reply, why = invoke("ArchitectIntent", "Hire")
			end
		end
		if ok == true then
			move.lastText = "Hired the desert architect"
			noteActivity(move.lastText)
			notify("Architect", "Arlo is drawing the desert hall")
		else
			move.lastText = "Architect: " .. tostring(why or reply or ok)
		end
		return
	end
	if not blueprints then
		local pending = plans.Decision
		if type(pending) ~= "string" or pending == "" then
			local attr = LocalPlayer:GetAttribute("PlansDecision")
			pending = type(attr) == "string" and attr or nil
		end
		if type(pending) ~= "string" or pending == "" then
			build.hall.coffee(lot)
			local left = tonumber(LocalPlayer:GetAttribute("PlansSecondsLeft"))
			move.planText = "The architect is drawing the desert hall" .. (left and string.format(" (%d min left)", math.ceil(left / 60)) or "")
			return
		end
		if lately(20) then
			return
		end
		if type(Core.ArchitectChoices) ~= "table" then
			local okMod, mod = pcall(function()
				return STATE.load(ReplicatedStorage.Balancing.Core.ArchitectChoices)
			end)
			Core.ArchitectChoices = okMod and type(mod) == "table" and mod or nil
		end
		local choices = Core.ArchitectChoices
		local dec = choices and choices.Decisions and choices.Decisions[pending]
		local option = dec and type(dec.Options) == "table" and dec.Options[1]
		local pick = type(option) == "table" and option.Id or nil
		if not pick then
			return
		end
		stamp()
		local ok, reply, why = invoke("ArchitectIntent", "Decide", pending, pick)
		move.lastText = ok == true and ("Blueprint: " .. tostring(option.Name or pick)) or ("Blueprint: " .. tostring(why or reply or ok))
		if ok == true then
			noteActivity(move.lastText)
		end
		return
	end
	-- Built: the rest happens out there.
	if LocalPlayer:GetAttribute("BuildOpen") == true then
		if STATE.autoBuild == true then
			build.hall.go()
		end
		return
	end
	local job = type(site.Build) == "table" and site.Build or {}
	if job.Paused == "Cash" or LocalPlayer:GetAttribute("BuildPaused") == "Cash" then
		build.hall.setCrew(job, cashNow)
		move.planText = "Desert crew paused until wages are covered. The warehouse keeps earning"
		return
	end
	local phases = type(rules.Phases) == "table" and rules.Phases or {}
	local count = #phases
	local phase = tonumber(job.Phase) or 0
		if phase > 0 and phase <= count then
			local minutes = tonumber(phases[phase].CrewMinutes) or 0
			if job.Paused ~= "Cash" and (tonumber(job.Work) or 0) < minutes then
				build.hall.setCrew(job, cashNow)
				local left = tonumber(LocalPlayer:GetAttribute("BuildSecondsLeft"))
				move.planText = string.format("Desert hall: %s, %d of %d%s", tostring(phases[phase].Name or "building"), phase, count, left and string.format(" (%d min left)", math.ceil(left / 60)) or "")
				return
			end
		end
	if phase >= count and phase > 0 then
		return
	end
	local nxt = phases[phase + 1]
	local materials = nxt and tonumber(nxt.Materials) or 0
	if cashNow < materials then
		move.planText = string.format("Next desert phase needs $%s in materials", shortNumber(materials))
		return
	end
	if lately(45) then
		return
	end
	stamp()
	local crew = build.hall.crewSize(cashNow - materials)
	local ok, reply, why = invoke("BuildIntent", "Start", crew)
	local name = nxt and nxt.Name or "the desert hall"
	if ok == true then
		move.lastText = "Desert crew started: " .. name
		noteActivity(move.lastText)
		notify("Desert hall", "The crew started " .. name .. ". The warehouse keeps running")
	else
		move.lastText = "Desert build: " .. tostring(why or reply or ok)
	end
end

-- The garage can have two more circuits fitted. Called when there's room and
-- cooling for another PC but every socket's breaker is full.
function build.morePower(lot, d, cash)
	local jobs = Core.Contractor and Core.Contractor.Jobs or {}
	local tier = tierName(d, lot)
	local active = LocalPlayer:GetAttribute("ContractorJob")
	if type(active) == "string" and active ~= "" then
		build.planText = "Waiting for " .. tostring(jobs[active] and jobs[active].Name or "the electrician")
		return false
	end
	local owned = {}
	local raw = LocalPlayer:GetAttribute("ContractorOwned")
	for piece in string.gmatch(type(raw) == "string" and raw or "", "[^,]+") do
		owned[piece] = true
	end
	for _, item in pairs(d.Premises and type(d.Premises.Upgrades) == "table" and d.Premises.Upgrades or {}) do
		owned[item] = true
	end
	for _, id in ipairs({ "Circuit3", "Circuit4" }) do
		local job = jobs[id]
		if job and not owned[id] and (not job.Premises or job.Premises == tier) then
			local price = tonumber(job.Price) or math.huge
			local name = tostring(job.Name or id)
			if cash < price then
				build.planText = string.format("Next: %s so more PCs can plug in ($%s)", string.lower(name), shortNumber(price))
				return false
			end
			if os.clock() - (goalOrderedAt[id] or -math.huge) < 45 then
				return false
			end
			goalOrderedAt[id] = os.clock()
			local ok, reply, why = invoke("ContractorIntent", "Order", id)
			if ok == true then
				build.lastText = "Hired the electrician: " .. name
				noteActivity(build.lastText)
				notify("Electrician", name .. " is on the way")
			else
				build.lastText = name .. ": " .. tostring(why or reply)
			end
			return true
		end
	end
	return false
end

-- Floor PCs that can still reach their socket go up on the marked shelf
-- spots, facing the way the spot faces, so they aren't stood in the walkway.
function STATE.parkOnShelves(lot, d)
	local spots = STATE.shelfSpots(lot)
	if #spots == 0 then
		return false
	end
	local cases = {}
	for _, case in ipairs(lot.Objects:GetChildren()) do
		if case:GetAttribute("HostKind") == "Machine" and case:GetAttribute("State") == "Loose" and not build.isServer(case) and not STATE.onShelf(lot, case) then
			table.insert(cases, case)
		end
	end
	local moved = false
	for _, case in ipairs(cases) do
		local leads = {}
		local powerReach, netReach, outletAt, routerAt
		local uid = case:GetAttribute("Uid")
		for _, cable in ipairs(lot.Cables:GetChildren()) do
			local a = cable:FindFirstChild("EndA", true)
			local b = cable:FindFirstChild("EndB", true)
			for _, plug in ipairs({ a, b }) do
				local port = plug and tostring(plug:GetAttribute("Port") or "")
				if plug and uid and string.find(port, uid, 1, true) then
					local casePort = string.match(port, "/([^/]+)$")
					local intent = plug:GetAttribute("Intent")
					table.insert(leads, { plug = plug, casePort = casePort, intent = type(intent) == "string" and intent ~= "" and intent or "PowerIntent" })
					local other = plug == a and b or a
					local hostName = other and string.match(tostring(other:GetAttribute("Port") or ""), "^([^/]+)")
					local host = hostName and lot.Building:FindFirstChild(hostName, true)
					local length = (tonumber(cable:GetAttribute("Length")) or 12) - 0.25
					if casePort == "Power" and host then
						powerReach, outletAt = length, host:GetPivot().Position
					elseif casePort == "Net" and host then
						netReach, routerAt = length, host:GetPivot().Position
					end
				end
			end
		end
		local chosen
		if outletAt then
			for _, spot in ipairs(spots) do
				local at = spot.WorldPosition
				local powerOk = flat(at, outletAt) <= powerReach
				local netOk = not routerAt or flat(at, routerAt) <= (netReach or 20)
				if powerOk and netOk and STATE.spotFree(lot, spot, case) then
					chosen = spot
					break
				end
			end
		end
		if chosen then
			local cf = chosen.WorldCFrame + Vector3.new(0, case:GetExtentsSize().Y / 2, 0)
			walkNear(case, 3)
			invoke("PartIntent", "Take", uid)
			task.wait(0.4)
			if case:GetAttribute("State") == "Held" then
				walkNear(cf.Position, 2.5)
				invoke("PartIntent", "PutDown", uid, cf)
				task.wait(0.5)
				if case:GetAttribute("State") ~= "Held" then
					for _, lead in ipairs(leads) do
						if lead.plug.Parent and lead.plug:GetAttribute("State") ~= "Plugged" and lead.casePort then
							walkNear(lead.plug, 3)
							invoke(lead.intent, "Take", lead.plug:GetAttribute("Uid"))
							task.wait(0.3)
							walkNear(case, 3)
							invoke(lead.intent, "Plug", lead.plug:GetAttribute("Uid"), case, lead.casePort)
							task.wait(0.35)
						end
					end
					powerOn({ model = case })
					moved = true
					noteActivity("Put a PC on the shelf")
				else
					emptyHands(lot)
				end
			end
		end
	end
	return moved
end

-- The brain -----------------------------------------------------------------------
-- One thing at a time, every 20 s:
-- 1. finish a PC that's missing parts or cables,
-- 2. upgrade a PC (the best compute for your cash that the room can cool),
-- 3. build another PC (when the room, a breaker and the router have space),
-- 4. move up to the apartment once the garage is full.
local function stepRig()
	local anyOn = STATE.autoRig == true or STATE.autoBuild == true or STATE.autoMove == true
	if not anyOn or rig.busy or build.busy or os.clock() < rig.nextAt then
		return
	end
	rig.nextAt = os.clock() + 20
	local d = data()
	local lot = myLot()
	if not d or not lot or not rootPart() or not lot:FindFirstChild("Building") then
		return
	end
	-- Never in the last stretch of a run, when the glitches come.
	local run = type(d.Training) == "table" and type(d.Training.Run) == "table" and d.Training.Run or {}
	if STATE.runEnding(run) then
		rig.planText = "Waiting for the end of this run"
		build.planText = rig.planText
		return
	end
	local cash = tonumber(d.Economy and d.Economy.Cash) or 0
	-- Out at the desert hall the work is different.
	if tierName(d, lot) == "DesertHall" then
		rig.busy, build.busy = true, true
		local ok, err = pcall(build.hall.step, lot, d, cash)
		if not ok then
			STATE.lastError = tostring(err)
			pcall(emptyHands, lot)
		end
		rig.busy, build.busy = false, false
		return
	end
	local have = inventory(lot)
	local room = roomInfo(lot, d)
	rig.busy = true
	local ok, err = pcall(function()
		if STATE.autoBuild == true or STATE.autoMove == true then
			local before = move.planText
			move.planText = ""
			stepDesert(lot, d, cash)
			if myLot() ~= lot then
				return
			end
			if move.planText == "" then
				move.planText = before
			else
				move.desertSeen = os.clock()
			end
		end
		if STATE.autoRig == true or STATE.autoBuild == true then
			coolRoom(lot, room)
			if STATE.parkOnShelves(lot, d) then
				rig.nextAt = os.clock() + 1
				return
			end
			local woke = 0
			for _, machine in ipairs(machines(lot)) do
				local model = machine.model
				if build.isServer(model) and model:GetAttribute("Rail") ~= nil and model:GetAttribute("Running") ~= true and machineTF(machine.tree) > 0 then
					local home
					for _, item in ipairs(boltedRacks(lot)) do
						if item:GetAttribute("Uid") == model:GetAttribute("On") and rackReady(item) then
							home = item
						end
					end
					if home then
						powerOn(machine)
						if model:GetAttribute("Running") == true then
							woke += 1
						end
					end
				end
			end
			if woke > 0 then
				build.lastText = string.format("Switched %d server%s back on", woke, woke == 1 and "" or "s")
				noteActivity(build.lastText)
				if #build.rewire.list(lot) > 0 then
					rig.nextAt = os.clock() + 1
				end
				return
			end
			build.busy = true
			-- Whatever came in a container is out of reach until it's opened.
			build.openContainers(lot)
			local wired = build.rewire.step(lot, d)
			build.busy = false
			if wired then
				rig.nextAt = os.clock()
				return
			end
		end

		-- Liquid servers first: each is worth eight air-cooled ones.
		if STATE.autoBuild == true then
			build.busy = true
			-- Straight on to the next job, without going round the whole loop each time.
			local did, started = false, os.clock()
			repeat
				local again = build.liquid.step(lot, data() or d, cash)
				did = did or again
				cash = tonumber(d.Economy and d.Economy.Cash) or cash
			until not again or STATE.autoBuild ~= true or not running() or os.clock() - started > 60 or os.clock() < build.liquid.waitUntil
			build.busy = false
			if did then
				rig.nextAt = math.max(os.clock() + 1, build.liquid.waitUntil or 0)
				return
			end
		end

		-- The note on screen wins over "the warehouse is full".
		if STATE.tryGoal(lot, cash) then
			-- The next note is usually already on screen. Don't stand around for the 20s gap.
			rig.nextAt = os.clock()
			return
		end
		-- Following the note may have just paid for an electrician.
		local fresh = data()
		cash = tonumber(fresh and fresh.Economy and fresh.Economy.Cash) or cash

		-- 0. Keep every breaker under its safe load.
		if balanceCircuits(lot, d) then
			return
		end

		-- 1. Plug in every built PC that isn't (after a move, or a cut-off build).
		if STATE.autoMove == true or STATE.autoBuild == true then
			local used = usedPorts(lot)
			local unplugged = false
			for _, machine in ipairs(machines(lot)) do
				local uid = machine.model:GetAttribute("Uid")
				local server = build.isServer(machine.model)
				-- Built and plugged in, just switched off.
				if not server and machine.model:GetAttribute("Running") ~= true and machine.model:GetAttribute("Need") == "" and used[uid .. "/Power"] and used[uid .. "/Net"] and os.clock() - (build.pressed and build.pressed[uid] or -999) > 120 then
					build.pressed = build.pressed or {}
					build.pressed[uid] = os.clock()
					powerOn(machine)
				end
				if not server and machine.model:GetAttribute("State") == "Loose" and (danglingNet(lot, uid) or (machineTF(machine.tree) > 0 and (not used[uid .. "/Power"] or not used[uid .. "/Net"]))) then
					unplugged = true
				end
			end
			if unplugged then
				local done, failed = plugInAll(lot, d)
				build.noSocket = failed == "No wall socket with power to spare"
				if failed then
					move.lastText = "Plugging in: " .. failed
				else
					move.lastText = string.format("Plugged %d PC%s in%s", done, done == 1 and "" or "s", move.rewire and " after the move" or "")
					move.rewire = false
					noteActivity(move.lastText)
				end
				if done > 0 then
					return
				end
			end
		end

		-- 2. Upgrades, within what the room and each breaker can take.
		local roomLeft = math.max(0, room.cap - room.watts)
		local loads = circuitLoads(lot)
		local function limitFor(machine)
			local circuit = circuitOf(lot, machine.model:GetAttribute("Uid"))
			local circuitLeft = circuit and (breakerCapacity(lot, circuit) - (loads[circuit] or 0)) or math.huge
			return math.min(roomLeft, circuitLeft)
		end
		local anyUpgrade = false
		if STATE.autoRig == true then
			local rack = planRack(lot, roomLeft, cash)
			if rack then
				rig.planText = "Now: filling the empty server card slots"
				-- Buy and open the cards first. Sliding the node out before the
				-- van arrives switches the server off for the whole wait.
				local wanted = {}
				for _, step in ipairs(rack.steps) do
					wanted[step.id] = (wanted[step.id] or 0) + 1
				end
				local bought, buyWhy = buyMissing(lot, wanted, rig)
				if not bought then
					rig.lastText = "Server upgrade stopped: " .. tostring(buyWhy)
					rig.nextAt = os.clock() + 30
					return
				end
				unpackParts(lot, wanted, rig)
				local missing
				for id, need in pairs(wanted) do
					local loose, boxed = countPart(lot, id)
					if loose + #boxed < need then
						missing = id
					end
				end
				if missing then
					rig.lastText = "Server upgrade stopped: the " .. partName(missing) .. " didn't arrive"
					rig.nextAt = os.clock() + 45
					return
				end
				local out, outWhy = slideOut(rack.machine)
				if not out then
					rig.lastText = "Server upgrade stopped: " .. tostring(outWhy)
					rig.nextAt = os.clock() + 20
					return
				end
				local done, why = doUpgrade(rack)
				local back, backWhy = slideIn(lot, rack.machine)
				replugNode(lot, rack.machine.model)
				powerOn(rack.machine)
				if not back then
					rig.lastText = "Couldn't slide the node back: " .. tostring(backWhy)
					rig.nextAt = os.clock() + 20
				elseif done then
					rig.upgrades += 1
					rig.lastText = "Fitted more cards into the server"
					noteActivity(rig.lastText)
				else
					rig.lastText = "Server upgrade stopped: " .. tostring(why)
					rig.nextAt = os.clock() + 30
				end
				return
			end
			local best, next
			for _, machine in ipairs(machines(lot)) do
				local plan = planFor(machine, d, cash, have, limitFor(machine))
				if plan and (not best or plan.gain > best.gain) then
					best = plan
				end
				local later = planFor(machine, d, math.huge, have, limitFor(machine))
				if later and (not next or later.cost < next.cost) then
					next = later
				end
			end
			anyUpgrade = next ~= nil
			if best then
				rig.planText = "Now: " .. describePlan(best)
				local done, why = doUpgrade(best)
				if done then
					rig.upgrades += 1
					rig.lastText = "Upgraded: " .. describePlan(best)
					notify("PC upgraded", partName(best.card.Id) .. " (+" .. best.gain .. " TF)")
				else
					rig.lastText = "Upgrade stopped: " .. tostring(why)
					rig.nextAt = os.clock() + 60
				end
				return
			end
			if next then
				rig.planText = "Next: " .. describePlan(next)
			elseif #machines(lot) > 0 then
				rig.planText = "Your PCs have the best parts the room and power can take here"
			end
		end

		-- Dead PCs and loose desktop parts use up floor and cooling: out first.
		if STATE.autoBuild == true and #boltedRacks(lot) > 0 and RACK_TIERS[tierName(d, lot)] then
			build.busy = true
			local cleared = build.clearDesktops(lot, build.noSocket == true)
			build.busy = false
			if cleared then
				rig.nextAt = os.clock()
				return
			end
		end

		-- 2b. Another server node in the rack (worth ~15 floor PCs).
		if STATE.autoBuild == true then
			build.busy = true
			local ready = build.readyNodes(lot, d, cash, room)
			build.busy = false
			if ready == "wait" then
				build.busy = true
				growServers(lot, d, cash, { cap = room.cap, watts = room.watts + build.coming * build.recipe(4).watts, doors = room.doors })
				build.busy = false
			end
			if ready then
				rig.nextAt = os.clock() + 2
				return
			end
			local plan, planWhy = nodePlan(lot, room, cash)
			if plan and cash >= plan.cost then
				build.planText = string.format("Now: building another server node (+%d TF, $%s)", plan.tf, shortNumber(plan.cost))
				build.busy = true
				local done, why = buildNode(lot, plan)
				build.busy = false
				if done then
					build.built += 1
					build.lastText = string.format("Built a server node (+%d TF)", plan.tf)
					notify("New server node", string.format("+%d TF", plan.tf))
					noteActivity(build.lastText)
					-- Straight on to the next one.
					rig.nextAt = os.clock()
				else
					build.lastText = "Server build stopped: " .. tostring(why)
					rig.nextAt = os.clock() + 60
				end
				return
			elseif plan then
				build.planText = string.format("Next: a server node (+%d TF) for $%s", plan.tf, shortNumber(plan.cost))
				build.serverNext = true
			elseif planWhy then
				build.serverWhy = planWhy
				-- 2c. Racks full or room too hot: a room AC, then another rack.
				build.busy = true
				local grew = growServers(lot, d, cash, room)
				build.busy = false
				if grew then
					return
				end
			end
		end

		-- 3. Another PC. Not once you run server racks: a node is cheaper per TF,
		-- and floor PCs on rack drops are what the rack swap clears away.
		local racksIn = #boltedRacks(lot) > 0
		local spec = not racksIn and designPC(d, have, cash) or nil
		-- A half-built PC of the hub's already counts in the room's watts.
		local resume = unfinishedCase(lot)
		local resumeTree = resume and caseTree(resume)
		local roomWatts = room.watts - (resumeTree and machineWatts(resumeTree) or 0)
		local slot = spec and freeOutlet(lot, d, spec.watts)
		local fits = spec ~= nil and roomWatts + spec.watts <= room.cap and slot ~= nil and freeRouterPort(lot, d) ~= nil
		build.full = not fits
		if STATE.autoBuild == true then
			if racksIn then
				build.planText = build.planText ~= "" and build.planText or "Your server racks are full and the room is tidy"
			elseif not spec then
				build.planText = "No PC to build with the parts you can buy here"
			elseif not fits then
				if roomWatts + spec.watts > room.cap then
					build.planText = string.format("Room is full: %s of %s W it can cool (a new PC needs %d W)", shortNumber(roomWatts), shortNumber(room.cap), spec.watts)
				elseif not slot then
					build.planText = "No wall socket with power to spare"
					if build.morePower(lot, d, cash) then
						return
					end
				else
					build.planText = "The router is full"
				end
			elseif cash < spec.cost then
				build.planText = "Next: " .. describePC(spec)
			else
				build.planText = "Now: building a " .. describePC(spec)
				build.busy = true
				local done, why = buildPC(lot, d, spec, slot)
				build.busy = false
				if done then
					build.built += 1
					build.lastText = "Built a " .. describePC(spec)
					notify("New PC built", string.format("+%d TF", spec.tf))
				else
					build.lastText = "Build stopped: " .. tostring(why)
					rig.nextAt = os.clock() + 60
				end
				return
			end
		end

		-- 4. Move up a place once this one is full (or the next gen needs it):
		-- garage, apartment, small warehouse, big warehouse.
		if STATE.autoMove == true then
			local order = { "Garage", "Apartment", "SmallWarehouse", "BigWarehouse" }
			local names = { Garage = "garage", Apartment = "apartment", SmallWarehouse = "small warehouse", BigWarehouse = "big warehouse" }
			local tier = tierName(d, lot)
			local rank = table.find(order, tier) or 1
			local target = order[rank + 1]
			local nextDef = genDef((tonumber(d.Training and d.Training.Gen) or -1) + 1)
			local needRank = nextDef and table.find(order, tostring(nextDef.NeedsPremises)) or nil
			local needed = needRank ~= nil and needRank > rank
			local price = target and type(Core.Moving.Prices) == "table" and tonumber(Core.Moving.Prices[target]) or nil
			local here, there = names[tier] or tier, target and (names[target] or target) or ""
			local saving = os.clock() - (move.desertSeen or -99) < 60
			if saving then
				-- Keep what the desert step just said.
			elseif not target or not price then
				move.planText = move.moved and "Moved to the " .. here or "You live in the " .. here
			elseif not needed and (anyUpgrade or (STATE.autoBuild == true and not build.full)) then
				move.planText = string.format("Moving to the %s once the %s is full", there, here)
			elseif cash < price then
				move.planText = string.format("The %s is full: saving for the %s ($%s of $%s)", here, there, shortNumber(cash), shortNumber(price))
			else
				move.planText = "Now: moving to the " .. there
				local done, why = doMove(lot, d, target)
				move.lastText = done and "Moved to the " .. there or tostring(why)
				if not done then
					rig.nextAt = os.clock() + 60
				end
			end
		end
	end)
	if not ok then
		STATE.lastError = tostring(err)
		pcall(emptyHands, lot)
	end
	local cooling = {}
	for _, door in ipairs(room.doors) do
		cooling[door] = true
	end
	pcall(shutDoors, cooling)
	rig.busy = false
	build.busy = false
end
STATE.rigPlan = function()
	return rig.planText
end
STATE.pcStatus = function()
	return { rig = rig.planText, rigLast = rig.lastText, build = build.planText, buildLast = build.lastText, move = move.planText, moveLast = move.lastText, built = build.built, upgrades = rig.upgrades }
end

-- Lights ------------------------------------------------------------------------------
-- LED strips and string lights, hung in straight lines that suit any building.
do
	local decor = { text = "", hung = 0, nextAt = 0, skip = {}, used = {}, yours = {}, ordered = {} }
	STATE.decor = decor

	-- Where lights look right in any building: along the top edge of the rack
	-- pods, then a level line round the walls of each big room. `origin` is the
	-- lot's CFrame. Returns { A, B, N } pieces, the best spots first.
	function decor.plan(building, longest)
		local V = Vector3.new
		local only = RaycastParams.new()
		only.FilterType = Enum.RaycastFilterType.Include
		only.FilterDescendantsInstances = { building }
		local overlap = OverlapParams.new()
		overlap.FilterType = Enum.RaycastFilterType.Include
		overlap.FilterDescendantsInstances = { building }
		local rays = 0
		local function cast(from, dir)
			rays += 1
			if rays % 400 == 0 then
				task.wait()
			end
			return Workspace:Raycast(from, dir, only)
		end
		local function clear(at, size)
			return #Workspace:GetPartBoundsInBox(CFrame.new(at), V(size, size, size), overlap) == 0
		end
		local low, high = V(math.huge, math.huge, math.huge), V(-math.huge, -math.huge, -math.huge)
		for _, part in ipairs(building:GetDescendants()) do
			if part:IsA("BasePart") and part.CanQuery and part.CanCollide and part.Transparency < 1 then
				local half = part.Size / 2
				local right, up, look = part.CFrame.RightVector, part.CFrame.UpVector, part.CFrame.LookVector
				local reach = V(
					math.abs(right.X) * half.X + math.abs(up.X) * half.Y + math.abs(look.X) * half.Z,
					math.abs(right.Y) * half.X + math.abs(up.Y) * half.Y + math.abs(look.Y) * half.Z,
					math.abs(right.Z) * half.X + math.abs(up.Z) * half.Y + math.abs(look.Z) * half.Z
				)
				low = low:Min(part.Position - reach)
				high = high:Max(part.Position + reach)
			end
		end
		local runs, pods, info = {}, {}, {}

		-- 1. The long edges of the rack pod roofs.
		local roofs = building:FindFirstChild("PodRoofs", true)
		for _, part in ipairs(roofs and roofs:GetChildren() or {}) do
			if part:IsA("BasePart") and part.CanQuery and part.Transparency < 1 then
				pods[part] = true
				local wide = part.Size.X >= part.Size.Z
				local long, out = wide and V(1, 0, 0) or V(0, 0, 1), wide and V(0, 0, 1) or V(1, 0, 0)
				local half, thick = math.max(part.Size.X, part.Size.Z) / 2, math.min(part.Size.X, part.Size.Z) / 2
				for _, side in ipairs({ 1, -1 }) do
					local edge, from = part.Position + out * side * thick, nil
					for t = -half, half + 1, 0.5 do
						if t <= half and clear(edge + long * t + out * side * 0.6, 0.4) then
							from = from or t
						elseif from then
							if t - 0.5 - from >= 3 then
								table.insert(runs, { A = edge + long * from, B = edge + long * (t - 0.5), N = out * side, weight = 1e6 })
							end
							from = nil
						end
					end
				end
			end
		end

		-- 2. The rooms: spots next to each other with about the same ceiling above
		-- them (a sloping roof counts as one ceiling).
		local grid, spots = {}, {}
		local wide, deep = math.floor((high.X - low.X) / 2), math.floor((high.Z - low.Z) / 2)
		for ix = 0, wide do
			for iz = 0, deep do
				local x, z = low.X + 1 + ix * 2, low.Z + 1 + iz * 2
				local y = low.Y + 0.3
				for _ = 1, 6 do
					local up = cast(V(x, y, z), V(0, 60, 0))
					if not up then
						break
					end
					local top = up.Position.Y
					local down = cast(V(x, top - 0.1, z), V(0, -60, 0))
					local floor = down and down.Position.Y or y
					if top - floor >= 7 and not pods[up.Instance] and up.Normal.Y < -0.7 then
						local spot = { ix = ix, iz = iz, x = x, z = z, top = top, floor = floor }
						local id = ix * 1000 + iz
						grid[id] = grid[id] or {}
						table.insert(grid[id], spot)
						table.insert(spots, spot)
					end
					y = top + 0.75
					if y > high.Y then
						break
					end
				end
			end
		end
		local rooms, biggest = {}, 0
		for _, first in ipairs(spots) do
			if not first.room then
				local room = { top = first.top, peak = first.top, low = first.floor, cells = {}, tops = {} }
				first.room = room
				local queue = { first }
				while #queue > 0 do
					local spot = table.remove(queue)
					table.insert(room.cells, V(spot.x, 0, spot.z))
					table.insert(room.tops, spot.top)
					room.peak = math.max(room.peak, spot.top)
					room.low = math.min(room.low, spot.floor)
					for _, step in ipairs({ 1000, -1000, 1, -1 }) do
						for _, near in ipairs(grid[spot.ix * 1000 + spot.iz + step] or {}) do
							if not near.room and math.abs(near.top - spot.top) < 1 then
								near.room = room
								table.insert(queue, near)
							end
						end
					end
				end
				-- One low beam or duct doesn't make it a low room.
				table.sort(room.tops)
				room.top = room.tops[math.ceil(#room.tops * 0.15)]
				table.insert(rooms, room)
				biggest = math.max(biggest, #room.cells)
			end
		end

		-- 3. A level line round each big room: look out from every spot in it and
		-- join up the flat wall it sees.
		local dirs = { V(1, 0, 0), V(-1, 0, 0), V(0, 0, 1), V(0, 0, -1) }
		for _, room in ipairs(rooms) do
			if #room.cells >= 30 and #room.cells >= biggest * 0.04 then
				local y = room.top - (room.top - room.low > 14 and 4.2 or 1.3)
				local walls = {}
				for _, cell in ipairs(room.cells) do
					for _, dir in ipairs(dirs) do
						local hit = cast(V(cell.X, y, cell.Z), dir * 120)
						local above = hit and hit.Instance.Transparency < 0.3 and hit.Normal:Dot(dir) < -0.98 and cast(hit.Position - dir, V(0, 30, 0))
						if above and above.Position.Y > room.tops[1] - 0.6 and above.Position.Y < room.peak + 0.6 then
							local depth = hit.Position:Dot(dir)
							local key = tostring(dir) .. math.floor(depth * 10 + 0.5)
							walls[key] = walls[key] or { dir = dir, depth = depth, seen = {} }
							walls[key].seen[math.floor((dir.X ~= 0 and cell.Z or cell.X) * 10 + 0.5) / 10] = true
						end
					end
				end
				for _, wall in pairs(walls) do
					local dir = wall.dir
					local marks = {}
					for t in pairs(wall.seen) do
						table.insert(marks, t)
					end
					table.sort(marks)
					local along = dir.X ~= 0 and V(0, 0, 1) or V(1, 0, 0)
					local base = V(dir.X * wall.depth, y, dir.Z * wall.depth)
					local function flat(t)
						local from = base + along * t - dir
						if not clear(from, 0.1) then
							return false
						end
						local hit = cast(from, dir * 1.5)
						return hit ~= nil and hit.Instance.Transparency < 0.3 and math.abs(hit.Position:Dot(dir) - wall.depth) < 0.06
					end
					local function open(a, b)
						return not cast(base + along * a - dir * 0.3, along * (b - a)) and not cast(base + along * b - dir * 0.3, along * (a - b))
					end
					local index = 1
					while index <= #marks do
						local from, to = marks[index], marks[index]
						while marks[index + 1] and marks[index + 1] - to <= 2.1 and open(to, marks[index + 1]) do
							index += 1
							to = marks[index]
						end
						for _ = 1, 12 do
							if not flat(from - 0.2) or not open(from, from - 0.2) then
								break
							end
							from -= 0.2
						end
						for _ = 1, 12 do
							if not flat(to + 0.2) or not open(to, to + 0.2) then
								break
							end
							to += 0.2
						end
						if to - from >= 6 then
							table.insert(runs, { A = base + along * from, B = base + along * to, N = -dir, weight = #room.cells })
						end
						index += 1
					end
				end
				table.insert(info, string.format("ceiling %.1f-%.1f floor %.1f cells %d", room.top, room.peak, room.low, #room.cells))
			end
		end
		table.sort(runs, function(a, b)
			if a.weight ~= b.weight then
				return a.weight > b.weight
			end
			return (a.A - a.B).Magnitude > (b.A - b.B).Magnitude
		end)

		-- 4. No second line right above or below one that's already there, then cut
		-- each run into equal pieces. The walls have panelling you can see in front
		-- of the part the game checks, so lights sit 0.2 off it.
		local kept, pieces = {}, {}
		for _, run in ipairs(runs) do
			local along = (run.B - run.A).Unit
			local double = false
			for _, other in ipairs(kept) do
				if other.N:Dot(run.N) > 0.98 and math.abs((other.A - run.A):Dot(run.N)) < 1 and math.abs(other.A.Y - run.A.Y) < 3 then
					local a, b = run.A:Dot(along), run.B:Dot(along)
					local c, e = other.A:Dot(along), other.B:Dot(along)
					if math.min(math.max(a, b), math.max(c, e)) - math.max(math.min(a, b), math.min(c, e)) > 1 then
						double = true
						break
					end
				end
			end
			if not double then
				table.insert(kept, run)
				local length = (run.B - run.A).Magnitude - 0.4
				local count = math.ceil(length / longest)
				local start = run.A + along * 0.2 + run.N * 0.2
				for index = 1, count do
					table.insert(pieces, { A = start + along * (length * (index - 1) / count), B = start + along * (length * index / count), N = run.N, pod = run.weight == 1e6 })
				end
			end
		end
		return pieces, info
	end

	-- Reels -----------------------------------------------------------------------------
	local LOOKS = {
		["Rainbow LED strips"] = { wall = "LedStripRgb", pod = "LedStripRgb" },
		["White LED strips"] = { wall = "LedStrip", pod = "LedStrip" },
		["Rainbow racks, white walls"] = { wall = "LedStrip", pod = "LedStripRgb" },
		["Rainbow string lights"] = { wall = "StringLightsRgb", pod = "StringLightsRgb" },
		["Warm string lights"] = { wall = "StringLights", pod = "StringLights" },
	}
	local ON_A_REEL = 3
	local rules = { max = 60, range = 20 }
	pcall(function()
		local set = STATE.load(ReplicatedStorage.Balancing.Core.Decor)
		rules.max = tonumber(set.Rules.MaxPerLot) or rules.max
		rules.range = tonumber(set.Rules.AimRange) or rules.range
	end)
	elevate()

	local function near(a, b)
		return typeof(a) == "Vector3" and typeof(b) == "Vector3" and (a - b).Magnitude < 0.8
	end
	-- The lights already up, split into the hub's (they sit on the plan) and yours.
	local function sort(lot, plan)
		local mine, yours = {}, 0
		local folder = lot:FindFirstChild("Decor")
		for _, piece in ipairs(folder and folder:GetChildren() or {}) do
			local a, b = piece:GetAttribute("A"), piece:GetAttribute("B")
			local spot
			for index, want in ipairs(plan) do
				if near(a, want.A) and near(b, want.B) or near(a, want.B) and near(b, want.A) then
					spot = index
					break
				end
			end
			if spot and not mine[spot] then
				mine[spot] = piece
			else
				yours += 1
			end
		end
		return mine, yours
	end
	local function layout(lot)
		local building = lot:FindFirstChild("Building")
		if not building then
			return nil
		end
		local key = tostring(lot:GetAttribute("Premises")) .. tostring(lot:GetAttribute("Site"))
		if decor.building ~= building or decor.key ~= key then
			decor.pieces = decor.plan(building, 15.6)
			if not decor.building then
				for _, item in ipairs(lot.Objects:GetChildren()) do
					if item:GetAttribute("Kind") == "Box" then
						decor.yours[item:GetAttribute("Uid")] = true
					end
				end
			end
			decor.building, decor.key, decor.skip = building, key, {}
		end
		return decor.pieces
	end
	local function reels(lot, id)
		local list = {}
		for _, item in ipairs(lot.Objects:GetChildren()) do
			if item:GetAttribute("Kind") == "Box" and item:GetAttribute("Contains") == id and item:GetAttribute("Open") ~= true then
				table.insert(list, item)
			end
		end
		return list
	end
	local function say(text)
		decor.text = text
	end
	-- Somewhere you can reach both ends from. Already close enough: stay put.
	local function standBy(piece)
		local root = rootPart()
		if not root then
			return false
		end
		local function reach()
			local eye = root.Position + Vector3.new(0, 1.5, 0)
			return math.max((eye - piece.A).Magnitude, (eye - piece.B).Magnitude) < rules.range - 1
		end
		if reach() then
			return true
		end
		local middle = (piece.A + piece.B) / 2 + piece.N * 3
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { decor.building }
		local floor = Workspace:Raycast(middle, Vector3.new(0, -60, 0), params)
		walkNear(floor and floor.Position + Vector3.new(0, 3, 0) or middle, 3)
		return reach()
	end
	local function takeDown(lot, piece)
		standBy({ A = piece:GetAttribute("A"), B = piece:GetAttribute("B"), N = piece:GetAttribute("NA") or Vector3.zero })
		local uid = piece:GetAttribute("Uid")
		for _ = 1, 3 do
			local ok, code = invoke("DecorIntent", "TakeDown", uid)
			if ok == true then
				return true
			end
			-- It winds onto the reel in your hands, and that holds three.
			if code == "ReelFull" or code == "HandsFull" then
				emptyHands(lot)
			else
				task.wait(0.5)
			end
		end
		return false
	end
	-- Sells the reels left over once the hub is done. The ones you already had
	-- when it started stay.
	local function sellReels(lot)
		local sold = 0
		for id in pairs(decor.used) do
			for _, box in ipairs(reels(lot, id)) do
				local uid = box:GetAttribute("Uid")
				if not decor.yours[uid] and running() then
					if box:GetAttribute("State") == "Held" then
						emptyHands(lot)
					end
					walkNear(box, 3)
					local _, value = invoke("ShopIntent", "Sell", uid)
					STATE.settle(function()
						return box.Parent == nil
					end, 0.6)
					sold += 1
					rig.sold += tonumber(value) or 0
				end
			end
		end
		return sold
	end
	local function work(lot, d)
		local plan = layout(lot)
		if not plan then
			return
		end
		local look = LOOKS[STATE.lightStyle] or LOOKS["Rainbow LED strips"]
		local mine, yours = sort(lot, plan)
		local room = math.max(0, rules.max - yours)
		local missing, wrong, up = {}, {}, 0
		local need = {}
		for index, piece in ipairs(plan) do
			local id = piece.pod and look.pod or look.wall
			local there = mine[index]
			if index <= room then
				if there and there:GetAttribute("Item") == id then
					up += 1
				elseif there then
					table.insert(wrong, there)
				elseif (decor.skip[index] or 0) < os.clock() then
					table.insert(missing, index)
					need[id] = (need[id] or 0) + 1
				end
			end
		end
		local total = math.min(#plan, room)
		if #missing == 0 and #wrong == 0 then
			if decor.dirty then
				sellReels(lot)
				decor.dirty = false
			end
			say(string.format("Lights: all %d up", up))
			decor.nextAt = os.clock() + 60
			return
		end
		local cash = tonumber(d.Economy and d.Economy.Cash) or 0
		-- Cheap next to a server, a lot when you've just started: wait until it's small change.
		for id, count in pairs(need) do
			local price = tonumber(partById[id] and partById[id].Price) or 400
			local cost = math.ceil(count / ON_A_REEL) * price
			if cash < cost * 10 then
				say(string.format("Lights: waiting until you have $%s spare", shortNumber(cost * 10)))
				decor.nextAt = os.clock() + 30
				return
			end
		end
		if #wrong > 0 then
			emptyHands(lot)
			say("Lights: taking the old ones down")
			local started = os.clock()
			for _, piece in ipairs(wrong) do
				if not running() or STATE.autoDecor ~= true or os.clock() - started > 45 then
					break
				end
				decor.used[piece:GetAttribute("Item")] = true
				decor.dirty = true
				takeDown(lot, piece)
				task.wait(0.25)
			end
			emptyHands(lot)
			if #wrong < 4 then
				sellReels(lot)
			end
			return
		end
		-- Enough reels on hand or on the way?
		local started, acted = os.clock(), false
		for id, count in pairs(need) do
			local have = 0
			for _, box in ipairs(reels(lot, id)) do
				have += tonumber(box:GetAttribute("Count")) or ON_A_REEL
			end
			local waiting = decor.ordered[id]
			if have == 0 and (not waiting or os.clock() - waiting > 60) then
				local bought = 0
				decor.used[id], decor.dirty = true, true
				for _ = 1, math.min(6, math.ceil(count / ON_A_REEL)) do
					local ok, why = buy(id)
					if not ok then
						say("Lights: " .. tostring(why))
						break
					end
					bought += 1
					build.spent = (build.spent or 0) + (tonumber(partById[id] and partById[id].Price) or 0)
				end
				if bought > 0 then
					decor.ordered[id] = os.clock()
					say(string.format("Lights: %d of %d up, more reels on the way", up, total))
				end
			end
		end
		for _, index in ipairs(missing) do
			if not running() or STATE.autoDecor ~= true or os.clock() - started > 45 then
				break
			end
			local piece = plan[index]
			local id = piece.pod and look.pod or look.wall
			local box
			for _, reel in ipairs(reels(lot, id)) do
				if reel:GetAttribute("State") == "Held" or not box then
					box = reel
				end
			end
			if box then
				decor.ordered[id] = nil
				decor.used[id], decor.dirty = true, true
				local uid = box:GetAttribute("Uid")
				acted = true
				if box:GetAttribute("State") ~= "Held" then
					emptyHands(lot)
					walkNear(box, 3)
					invoke("PartIntent", "Take", uid)
					STATE.settle(function()
						return box:GetAttribute("State") == "Held"
					end, 1)
				end
				standBy(piece)
				local before = tonumber(box:GetAttribute("Count")) or ON_A_REEL
				local ok, code, why = invoke("DecorIntent", "Hang", uid, piece.A, piece.N, piece.B, piece.N)
				if ok == true then
					up += 1
					decor.hung += 1
					-- The reel goes when its last one is up.
					STATE.settle(function()
						return box.Parent == nil or (tonumber(box:GetAttribute("Count")) or 0) < before
					end, 1)
					say(string.format("Lights: %d of %d up", up, total))
				elseif code == "Max" then
					decor.nextAt = os.clock() + 120
					break
				elseif code == "NoAnswer" or code == "Busy" or code == "NotCarried" then
					task.wait(1)
				else
					-- This spot won't take it: try again in a while.
					decor.skip[index] = os.clock() + 600
					decor.lastWhy = tostring(why or code)
				end
				-- The game takes about four of these a second.
				task.wait(0.3)
			end
		end
		if acted then
			emptyHands(lot)
		end
	end

	function decor.step()
		if rig.busy or build.busy or os.clock() < decor.nextAt then
			return
		end
		local d, lot = data(), myLot()
		if STATE.autoDecor ~= true then
			-- Reels that were still on the way when you took the lights down.
			if os.clock() < (decor.clearedAt or -99) + 60 and lot then
				decor.nextAt = os.clock() + 5
				rig.busy, build.busy = true, true
				pcall(sellReels, lot)
				rig.busy, build.busy = false, false
			end
			return
		end
		if not d or not lot or not rootPart() or not lot:FindFirstChild("Building") or not lot:FindFirstChild("Objects") then
			return
		end
		-- Not near the end of a run, when a cord can pop out.
		local run = type(d.Training) == "table" and type(d.Training.Run) == "table" and d.Training.Run or {}
		if STATE.runEnding(run) then
			return
		end
		decor.nextAt = os.clock() + 3
		rig.busy, build.busy = true, true
		local ok, err = pcall(work, lot, d)
		if not ok then
			STATE.lastError = tostring(err)
			decor.nextAt = os.clock() + 30
			pcall(emptyHands, lot)
		end
		rig.busy, build.busy = false, false
	end

	-- The button: takes down only what the hub put up.
	function decor.clear()
		local lot = myLot()
		if not lot or rig.busy or build.busy then
			return false, "The hub is busy with a PC right now"
		end
		STATE.autoDecor = false
		rig.busy, build.busy = true, true
		local count = 0
		local ok, err = pcall(function()
			local plan = layout(lot)
			emptyHands(lot)
			for _, piece in pairs(plan and sort(lot, plan) or {}) do
				decor.used[piece:GetAttribute("Item")] = true
				if running() and takeDown(lot, piece) then
					count += 1
				end
				task.wait(0.25)
			end
			emptyHands(lot)
			sellReels(lot)
			decor.clearedAt, decor.nextAt, decor.dirty = os.clock(), 0, false
		end)
		rig.busy, build.busy = false, false
		if not ok then
			STATE.lastError = tostring(err)
			return false, "Something went wrong"
		end
		decor.text = ""
		return true, count == 0 and "The hub hasn't put any up" or string.format("Took down %d lights", count)
	end
end

-- Player helpers.
-- Roblox kicks you after 20 minutes with no input. Anti AFK clicks off-screen
-- when that timer fires and nudges the mouse by a pixel or two every 90 s, which
-- counts as input.
local virtualInput = nil
pcall(function()
	virtualInput = game:GetService("VirtualInputManager")
end)
local pulseAntiAfk = function()
	if not running() or STATE.antiAfk ~= true then
		return false
	end
	local ok = pcall(function()
		local virtual = game:GetService("VirtualUser") :: any
		virtual:CaptureController()
		virtual:ClickButton2(Vector2.new(-1, -1))
	end)
	if virtualInput then
		local moved = pcall(function()
			local camera = Workspace.CurrentCamera
			local size = camera and camera.ViewportSize or Vector2.new(800, 600)
			virtualInput:SendMouseMoveEvent(size.X * 0.5 + math.random(-3, 3), size.Y * 0.62 + math.random(-3, 3), game)
		end)
		ok = ok or moved
	end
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
-- Its own function: these locals were pushing the script over the 200-local
-- limit, so some executors refused to run it at all.
local function setupPerformance()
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
setupPerformance()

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
		Author = "Build an AI",
		Folder = "ZinoosHub",
		Size = small and UDim2.fromOffset(520, 330) or UDim2.fromOffset(720, 520),
		MinSize = small and Vector2.new(420, 260) or Vector2.new(560, 360),
		MaxSize = Vector2.new(900, 620),
		Theme = themeName,
		Resizable = true,
		SideBarWidth = small and 150 or 190,
		HideSearchBar = small,
		ScrollBarEnabled = true,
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
		elseif key == "autoFixGlitches" and on then
			task.spawn(STATE.fixNow)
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
	local aiTab = Window:Tab({ Title = "AI", Icon = "cpu" })
	local eventTab = Window:Tab({ Title = "Events", Icon = "snowflake" })
	local rewardTab = Window:Tab({ Title = "Rewards", Icon = "gift" })
	local playerTab = Window:Tab({ Title = "Player", Icon = "user" })
	local settingsTab = Window:Tab({ Title = "Settings", Icon = "settings" })
	elevate()

	-- Home dashboard: a status card on top (with Recommended Settings), then the
	-- stats and activity as cards.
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
				confirm("Use the recommended settings?", "Turns on auto training, glitch fixing, contracts, PC upgrades, building PCs, moving up to bigger places, teleporting and no clip while it works, the free daily crate and codes. Your look settings stay as they are.", function()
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
	local activityInfo = card(homeTab, "Activity", "Waiting for the next thing the hub does.", "list")

	local trainInfo
	do
		local trainBox = section(aiTab, "Training", "brain")
		toggle(trainBox, "Auto Train Next Gen", "autoTrain", "Starts the next generation's training run as soon as the last one ships (each new gen pays more per TF and raises demand), and resumes a paused run")
		toggle(trainBox, "Auto Fix Glitches", "autoFixGlitches", "Near the end of a run a cord pops out or a breaker flips off and training stops. Plugs the cord back in and flips the breaker on within a second, so the run keeps its grade (A and S pay more). An overloaded breaker is left off")
		toggle(trainBox, "Auto Contracts", "autoContracts", "From Gen 2, signs the best contract your computers can take and collects the pay when it finishes. A contract pays more than serving on its share of your compute. Two at a time, or three with the slot pass")
		button(trainBox, "Fix Glitches Now", "Replugs loose cords and flips tripped breakers on", "wrench", function()
			task.spawn(function()
				local fixed = STATE.fixNow()
				notify(fixed and "Fixed" or "Nothing to fix", "")
			end)
		end)
		trainInfo = info(trainBox, "Your AI", "Loading...")
	end

	local rigInfo
	local rocketInfo
	local seasonInfo
	local workshopInfo
	local santaInfo
	do
		local rigBox = section(aiTab, "PC Upgrades", "cpu")
		toggle(rigBox, "Auto Upgrade Rig", "autoRig", "Buys the biggest compute jump your cash allows: a better graphics card plus the RAM and power supply it needs. Walks over, opens the boxes, swaps the parts in, sells the old ones back for half, switches your PC on and recycles the boxes. Parts you already own are used first. Only if the room can stay cool and the breaker can take it. Never during the last 10% of a run")
		toggle(rigBox, "Auto Build PCs", "autoBuild", "Builds another PC with the best card you can use (each one adds its compute to your pay): buys the parts, sets the case down on the shelf spots when the room has them (otherwise by a free wall socket), fits everything, plugs it into the wall and the router and switches it on. Only when the room can stay cool, a breaker has the watts to spare and the router has a port. Opens the garage door and leaves it open")
		toggle(rigBox, "Auto Move to a Bigger Place", "autoMove", "Once your place can't fit another PC or part, saves up and moves to the next one: garage, apartment ($25K, unlocks the 110 TF Workstation card), small warehouse ($750K, 9 breakers and more cooling), big warehouse. Every PC moves in still built, and the hub plugs them all back in. Never during the last 10% of a run")
		toggle(rigBox, "No Clip While Working", "noclipWork", "While the hub builds, upgrades or plugs in your PCs you pass through desks, PCs, boxes and walls instead of getting stuck on them. You still stand on the floor, and if you ever drop below it you're put straight back")
		toggle(rigBox, "Teleport Instead of Walking", "fastMoves", "Jumps you straight to each box, part, socket and the recycle bin instead of walking there, so builds and upgrades take seconds. Only to a clear spot on the same side of the wall. Turn it off to walk (it walks round through the doorway)")
		button(rigBox, "Plug In My PCs", "Plugs every PC with a free lead into a free socket and the router", "plug", function()
			task.spawn(function()
				local ok, why = STATE.plugInAll()
				notify(ok and "Done" or "Couldn't plug in", tostring(why))
			end)
		end)
		rigInfo = info(rigBox, "Your PCs", "Loading...")

		local rocketBox = section(aiTab, "Rocket Program", "rocket")
		toggle(rocketBox, "Auto Rocket Program", "autoRocket", "Runs the desert rocket range for you. Meets each supplier rep in your lounge, asks the questions that catch liars best and signs the firm most likely to be honest. Orders the material, checks every delivery and sends bad lots back. Hires engineers (up to 12, the best on the board, only while your income covers their pay 3 times over) and builds each section at the normal pace (the fastest way to get a rocket into space, by the game's own maths), checks it by hand, has the riskiest sections inspected and fixes the serious defects. Each step runs as soon as the game allows it: engine and upper stage test fires, three hand-built flight computers, roll out, static fire and launch. Buys the space station kit, has it loaded and never flies empty. After that it signs clients' launch letters, which pay $12B or more for every pallet, and flies their cargo. Builds the landing pad and practises landings so the booster comes back. Closes the test and flight result cards for you. Needs the rocket range built")
		rocketInfo = info(rocketBox, "Your rocket", "Loading...")

		local lightBox = section(aiTab, "Lights", "lightbulb")
		toggle(lightBox, "Auto Decorate", "autoDecor", "Buys LED strips or string lights and hangs them in neat lines round your place: along the top of your server racks, then round the walls of each big room. Works in every building and puts them back up after a move. They cost next to nothing and use no power. Lights you hung yourself are left alone")
		choice(lightBox, "Light Style", "Change it any time: the hub swaps the ones it put up", CHOICES.LightStyle.options, function()
			return STATE.lightStyle
		end, function(option)
			STATE.lightStyle = option
			STATE.decor.nextAt = 0
			saveConfig()
		end)
		button(lightBox, "Take My Lights Down", "Only the ones the hub put up", "lightbulb-off", function()
			task.spawn(function()
				local ok, why = STATE.decor.clear()
				saveConfig()
				notify(ok and "Lights" or "Couldn't do that", tostring(why))
				rebuildMenu()
			end)
		end)
	end

	do
		local workshopBox = section(eventTab, "Santa's Workshop", "factory")
		toggle(workshopBox, "Auto Santa's Workshop", "autoWorkshop", "Plays the whole workshop for you: orders machines, levels them, hires elves, answers every lost letter right, opens the stockings and rings the 4 bells for the exclusive prizes. It pops in for a few minutes when there's something to buy, then goes straight back to your base. Ends January 7")
		workshopInfo = info(workshopBox, "Workshop", "Loading...")

		local santaBox = section(eventTab, "Santa's Shop", "gift")
		toggle(santaBox, "Auto Free Stocking", "autoStocking", "Grabs Santa's free cash stocking every time he visits (every 10 minutes, worth 1 minute of your income), then goes back to where you were. Ends January 1")
		toggle(santaBox, "Buy Santa's Exclusives", "autoSantaShop", "Buys one of each numbered Santa part to keep, only when it costs less than 5% of your cash. They sell for $0")
		santaInfo = info(santaBox, "Santa", "Loading...")

		local seasonBox = section(eventTab, "Frost Season", "snowflake")
		toggle(seasonBox, "Auto Season", "autoSeason", "Claims every season reward the moment it opens. Does the shop missions (order parts, order GPUs, open boxes, sell parts, recycle boxes) with the cheapest part going and sells it straight back, swaps a mission the hub can't do for a new one once a day, and turns spare Frostbytes into cash (500 for 5 minutes of your income)")
		seasonInfo = info(seasonBox, "Season", "Loading...")
	end

	do
		local claimBox = section(rewardTab, "Free Rewards", "gift")
		toggle(claimBox, "Auto Daily Crate", "autoDaily", "Opens the free daily crate in the shop every day")
		toggle(claimBox, "Auto Redeem Codes", "autoCodes", "Redeems every working code from the game's own list (cash boosts, training boosts, GPU crates), new ones too. Training boosts wait for a run so they aren't wasted")

		local codeBox = section(rewardTab, "Codes", "ticket")
		local typedCode = ""
		if type(codeBox) == "table" and type(codeBox.Input) == "function" then
			elevate()
			pcall(function()
				codeBox:Input({
					Title = "Code",
					Desc = "Codes are case sensitive",
					Placeholder = "Type a code",
					Callback = function(text)
						typedCode = tostring(text or "")
					end,
				})
			end)
		end
		button(codeBox, "Redeem Code", nil, "ticket", function()
			task.spawn(function()
				local ok, why = STATE.redeemCode(typedCode)
				notify(ok and "Code redeemed" or "Code failed", tostring(why))
			end)
		end)
	end

	do
		local clientBox = section(playerTab, "Performance & AFK", "cpu")
		toggle(clientBox, "Anti AFK", "antiAfk", "Stops Roblox kicking you after 20 min AFK")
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
			local shareTag = "ZINOOS-BuildAnAI:"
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

	-- On a phone the tab list is shorter than the five tabs, and WindUI leaves
	-- that list unable to scroll. Dragging it does nothing, so the lower tabs
	-- never open. Force the list to scroll.
	local function fixTabList()
		local root
		local ok, holder = pcall(gethui)
		if ok and typeof(holder) == "Instance" then
			root = holder:FindFirstChild("WindUI")
		end
		if not root then
			local robloxGui = CoreGui:FindFirstChild("RobloxGui")
			root = robloxGui and robloxGui:FindFirstChild("WindUI")
		end
		if typeof(root) ~= "Instance" then
			return
		end
		local function walk(node)
			if node:IsA("ScrollingFrame") and node.Parent and node.Parent.Parent and node.Parent.Parent.Name == "Main" then
				node.Active = true
				node.ScrollingEnabled = true
				node.ScrollBarThickness = math.max(node.ScrollBarThickness, 6)
			end
			for _, child in ipairs(node:GetChildren()) do
				walk(child)
			end
		end
		walk(root)
	end
	fixTabList()
	for _, delay in ipairs({ 0.4, 1.2 }) do
		task.delay(delay, function()
			if running() and not windowGone then
				fixTabList()
			end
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
		local d = data()
		if not d then
			setInfo(overview, (string.find(tostring(STATE.status), "Your executor", 1, true) and STATE.status or "Waiting for your save to load...") .. "\nSession " .. clock)
			return
		end
		local t = type(d.Training) == "table" and d.Training or {}
		local run = type(t.Run) == "table" and t.Run or {}
		local site = type(t.Site) == "table" and t.Site or {}
		local gen = tonumber(t.Gen) or -1
		local def = genDef(gen)
		local grades = Balancing.Training and Balancing.Training.Grades or {}
		local gradePay = grades[t.Grade or "B"] and tonumber(grades[t.Grade or "B"].Pay) or 1
		local compute = tonumber(site.Compute) or 0
		local pay = def and (tonumber(def.PayPerTF) or 0) * gradePay or 0
		local demand = def and tonumber(def.DemandCap) or 0
		local runText
		if run.Active == true then
			local size = math.max(tonumber(run.Size) or 1, 0.001)
			runText = string.format("Training Gen %d %s: %d%%%s", tonumber(run.Gen) or gen + 1, genName(tonumber(run.Gen) or gen + 1), math.floor(math.clamp((tonumber(run.Done) or 0) / size, 0, 1) * 100), run.Paused == true and " (paused)" or "")
		else
			runText = "No run going"
		end
		setInfo(overview, string.format(
			"%s\n$%s  ·  Gen %d %s (grade %s)\n%s TF compute  ·  %s W\n%s\nSession %s",
			tostring(STATE.status or "Waiting"),
			shortNumber(cash()),
			math.max(gen, 0),
			gen >= 0 and genName(gen) or "no model yet",
			tostring(t.Grade or "-"),
			tostring(compute),
			shortNumber(tonumber(site.Watts) or 0),
			runText,
			clock
		))
		local lines = {
			string.format("Runs started %d  ·  Glitches fixed %d cords, %d breakers  ·  Daily crates %d  ·  Codes %d  ·  PC upgrades %d", train.started, glitch.fixed, glitch.breakers, daily.claimed, codes.redeemed, rig.upgrades) .. string.format("  ·  PCs built %d", build.built),
		}
		if STATE.antiAfk == true then
			lines[#lines + 1] = STATE.antiAfkOperational == true and "Anti AFK active" or "Anti AFK waiting for idle"
		end
		for _, item in ipairs(STATE.activity) do
			lines[#lines + 1] = tostring(item)
		end
		setInfo(activityInfo, table.concat(lines, "\n"))

		local rows = {
			string.format("Model: Gen %d %s · grade %s · best smarts %s", math.max(gen, 0), gen >= 0 and genName(gen) or "none yet", tostring(t.Grade or "-"), shortNumber(tonumber(t.BestSmarts) or 0)),
			def and string.format("Pays $%s per TF · demand fills at %s TF%s", tostring(math.floor(pay * 100 + 0.5) / 100), shortNumber(demand), compute >= demand and demand > 0 and " (full: train the next gen to earn more)" or "") or "Train your first model to start earning",
			runText .. (run.Active == true and (tonumber(run.Glitches) or 0) > 0 and string.format(" · glitches %d", tonumber(run.Glitches) or 0) or ""),
		}
		local nextDef = genDef(gen + 1)
		if run.Active ~= true and nextDef then
			rows[#rows + 1] = string.format("Next: Gen %d %s (%s)", gen + 1, nextDef.Name, tostring(nextDef.Blurb or ""))
		end
		if train.lastText ~= "" then
			rows[#rows + 1] = train.lastText
		end
		if STATE.runLog.lastText ~= "" then
			rows[#rows + 1] = "Last run: " .. STATE.runLog.lastText
		end
		if glitch.lastText ~= "" then
			rows[#rows + 1] = "Glitches: " .. glitch.lastText
		end
		if daily.lastText ~= "" then
			rows[#rows + 1] = daily.lastText
		end
		if codes.lastText ~= "" then
			rows[#rows + 1] = codes.lastText
		end
		if contracts.lastText ~= "" then
			rows[#rows + 1] = contracts.lastText
		end
		setInfo(trainInfo, table.concat(rows, "\n"))

		local pcRows = {}
		local lot = myLot()
		-- A line each up to 12, then just the totals: nobody reads 400 lines.
		local all = lot and machines(lot) or {}
		if #all > 12 then
			local on, total = 0, 0
			for _, machine in ipairs(all) do
				if machine.model:GetAttribute("Running") == true then
					on += 1
					total += tonumber(machine.model:GetAttribute("ComputeTF")) or machineTF(machine.tree)
				end
			end
			pcRows[1] = string.format("%d servers and PCs: %d on, %d off · %s TF here", #all, on, #all - on, shortNumber(total))
			all = {}
		end
		for index, machine in ipairs(all) do
			local gpus = {}
			for _, slot in ipairs(machineParts(machine.tree)) do
				local def = partById[slot.id]
				if def and (def.Kind == "Gpu" or def.Kind == "Psu") then
					table.insert(gpus, def.Name)
				end
			end
			pcRows[#pcRows + 1] = string.format("PC %d: %d TF (%s)%s", index, machineTF(machine.tree), table.concat(gpus, ", "), machine.model:GetAttribute("Running") == true and "" or " · OFF")
		end
		if lot and lot:FindFirstChild("Building") then
			local room = roomInfo(lot, d)
			local doorText = #room.doors > 0 and (room.open > 0 and " (door open)" or " (door shut)") or ""
			local feed = siteFeed(lot)
			if feed then
				pcRows[#pcRows + 1] = string.format("%s: %s of %s W · room heat %s of %s W%s", tierName(d, lot), shortNumber(feed.watts), shortNumber(feed.cap), shortNumber(room.watts), shortNumber(room.cap), doorText)
			else
				pcRows[#pcRows + 1] = string.format("%s: PCs draw %s W · room cools %s W%s", tierName(d, lot), shortNumber(room.watts), shortNumber(room.cap), doorText)
			end
		end
		for _, row in ipairs({ rig.planText, rig.lastText, build.planText, build.lastText, move.planText, move.lastText, STATE.decor.text }) do
			if row ~= "" then
				pcRows[#pcRows + 1] = row
			end
		end
		pcRows[#pcRows + 1] = string.format("Upgrades %d · PCs built %d · spent $%s · sold old parts for $%s", rig.upgrades, build.built, shortNumber(rig.spent + build.spent), shortNumber(rig.sold))
		setInfo(rigInfo, table.concat(pcRows, "\n"))
		if rocketInfo then
			local okRocket, rocketText = pcall(STATE.rocket.summary)
			setInfo(rocketInfo, okRocket and rocketText or tostring(rocketText))
		end
		if workshopInfo then
			local okSanta, santaText = pcall(STATE.santa.summary)
			setInfo(workshopInfo, okSanta and santaText or tostring(santaText))
			setInfo(santaInfo, STATE.santa.shopText ~= "" and STATE.santa.shopText or "Turn a switch on to start")
		end
		if seasonInfo then
			local frost = d and type(d.Season) == "table" and type(d.Season.Frost) == "table" and d.Season.Frost or nil
			local seasonRows = {}
			if frost then
				local claimed = 0
				for _ in pairs(type(frost.Claimed) == "table" and frost.Claimed or {}) do
					claimed += 1
				end
				seasonRows[#seasonRows + 1] = string.format("Frostbytes %s · rewards claimed %d", shortNumber(tonumber(frost.Bytes) or 0), claimed)
				local today = type(frost.Today) == "table" and frost.Today or {}
				for _, mission in ipairs(type(today.Missions) == "table" and today.Missions or {}) do
					seasonRows[#seasonRows + 1] = string.format("%s %s: %s of %s", mission.Done == true and "Done" or "To do", tostring(mission.Id), shortNumber(tonumber(mission.Have) or 0), shortNumber(tonumber(mission.Need) or 0))
				end
			else
				seasonRows[1] = "No season on this save"
			end
			if STATE.season.lastText ~= "" then
				seasonRows[#seasonRows + 1] = STATE.season.lastText
			end
			setInfo(seasonInfo, table.concat(seasonRows, "\n"))
		end
	end

	task.spawn(function()
		local drawnAt = -60
		while running() and not windowGone do
			-- Closed menu: nobody sees it, so it's only kept roughly up to date.
			local frame = Window.UIElements and Window.UIElements.Main
			local closed = typeof(frame) == "Instance" and frame:IsA("GuiObject") and not frame.Visible
			if os.clock() - drawnAt >= (closed and 30 or 1) then
				drawnAt = os.clock()
				pcall(refresh)
				setCardTitle(overview, tostring(STATE.status or "Running"))
			end
			task.wait(0.25)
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

-- Frost season ------------------------------------------------------------------
-- The season pass has 30 tiers of rewards (lights, cash, crates, boosts). Each
-- tier opens with Frostbytes from three daily missions, the daily check-in and
-- play time. The hub claims every tier the moment it opens, does the shop
-- missions with the cheapest part the shop sells (and sells it straight back),
-- swaps one mission it can't do for a new one each day, and turns spare
-- Frostbytes into cash (5 minutes of your income for 500).
STATE.season = { nextAt = 0, claimed = 0, lastText = "", swapped = {}, opened = nil, shopFails = {}, bought = 0 }
do
	local season = STATE.season
	-- Missions the hub does itself with a cheap part from the shop.
	local SHOP = { OrderParts = true, OrderGpu = true, OrderMany = true, OpenBoxes = true, SellParts = true, RecycleBoxes = true }
	-- Missions that get done anyway: by playing, or by another switch that's on.
	local function doneAnyway(id)
		if id == "EarnTime" or id == "PlayTime" then
			return true
		end
		local by = { DailyCrate = "autoDaily", StartRun = "autoTrain", TrainTime = "autoTrain", Contract = "autoContracts", Contracts2 = "autoContracts", ShipNext = "autoTrain" }
		return by[id] ~= nil and STATE[by[id]] == true
	end
	local function frost(d)
		local s = d and type(d.Season) == "table" and d.Season.Frost
		return type(s) == "table" and s or nil
	end
	-- The cheapest thing in the shop that the shop will actually sell you.
	local function cheapest(gpuOnly)
		local list = {}
		for id, def in pairs(partById) do
			local price = tonumber(def.Price) or 0
			if price > 0 and not season.shopFails[id] and (not gpuOnly or def.Kind == "Gpu") and def.Kind ~= "Case" and def.Kind ~= "Rack" then
				table.insert(list, { id = id, price = price })
			end
		end
		table.sort(list, function(a, b)
			return a.price < b.price
		end)
		return list
	end
	-- Buys `count` of the cheapest part (GPUs first when a mission wants them),
	-- opens every box, sells the parts back and bins the boxes.
	local function shopRun(lot, count, gpus)
		local bought = {}
		local function order(gpuOnly, amount)
			for _, pick in ipairs(cheapest(gpuOnly)) do
				if amount <= 0 or not running() then
					return
				end
				-- One at a time: an order of several comes in one box, and the
				-- box missions count boxes.
				local got = 0
				for _ = 1, amount do
					local ok, why = buy(pick.id, 1)
					if not ok then
						if got == 0 then
							season.shopFails[pick.id] = tostring(why)
						end
						break
					end
					got += 1
				end
				if got > 0 then
					bought[pick.id] = (bought[pick.id] or 0) + got
					season.bought += got
					return
				end
			end
		end
		emptyHands(lot)
		order(true, gpus)
		order(false, count - gpus)
		if next(bought) == nil then
			return false, "the shop wouldn't sell a part"
		end
		unpackParts(lot, bought, season)
		-- Sell what came out of the boxes.
		for id in pairs(bought) do
			for _, item in ipairs(lot.Objects:GetChildren()) do
				if item:GetAttribute("PartId") == id and item:GetAttribute("Kind") ~= "Box" and item:GetAttribute("State") ~= "Seated" and item:GetAttribute("HostKind") ~= "Machine" and running() then
					invoke("ShopIntent", "Sell", item:GetAttribute("Uid"))
					task.wait(0.35)
				end
			end
		end
		emptyHands(lot)
		recycleBoxes(lot)
		return true
	end
	function season.step()
		if STATE.autoSeason ~= true or os.clock() < season.nextAt then
			return
		end
		season.nextAt = os.clock() + 30
		local d = data()
		local s = frost(d)
		if not s then
			season.lastText = "Season: not open on this save"
			return
		end
		local now = Workspace:GetServerTimeNow()
		local today = type(s.Today) == "table" and s.Today or {}
		-- Open the season page once a day: that's where the check-in is counted.
		if season.opened ~= today.Day then
			season.opened = today.Day
			invoke("SeasonIntent", "Open")
		end
		if (tonumber(LocalPlayer:GetAttribute("SeasonClaimable")) or 0) > 0 then
			local ok, reply = invoke("SeasonIntent", "ClaimAll")
			if ok == true and type(reply) == "table" then
				local got = type(reply.Ids) == "table" and #reply.Ids or tonumber(reply.Claimed) or 0
				season.claimed += got
				season.lastText = string.format("Season: claimed %d reward%s", got, got == 1 and "" or "s")
				noteActivity(season.lastText)
				notify("Season rewards", string.format("Claimed %d", got))
			end
			season.nextAt = os.clock() + 3
			return
		end
		-- Spare Frostbytes into cash, keeping nothing back: the tiers count the
		-- Frostbytes you earn, not the ones you hold.
		local bytes = tonumber(s.Bytes) or 0
		local Bal = STATE.load(ReplicatedStorage.Balancing.Core.Season)
		local cashOffer
		for _, offer in ipairs(type(Bal) == "table" and type(Bal.Market) == "table" and Bal.Market or {}) do
			if offer.Kind == "Cash" and (not cashOffer or (tonumber(offer.Minutes) or 0) / offer.Price > (tonumber(cashOffer.Minutes) or 0) / cashOffer.Price) then
				cashOffer = offer
			end
		end
		if cashOffer and bytes >= cashOffer.Price and (season.buyAgain or 0) < os.clock() then
			local ok, code, why = invoke("SeasonIntent", "Buy", cashOffer.Id)
			if ok == true then
				season.lastText = string.format("Season: swapped %d Frostbytes for %d minutes of cash", cashOffer.Price, tonumber(cashOffer.Minutes) or 0)
				noteActivity(season.lastText)
			else
				season.buyAgain = os.clock() + 600
				season.lastText = "Season shop: " .. tostring(why or code)
			end
			season.nextAt = os.clock() + 3
			return
		end
		local missions = type(today.Missions) == "table" and today.Missions or {}
		local need, gpus = 0, 0
		local stuck
		for _, mission in ipairs(missions) do
			if type(mission) == "table" and mission.Done ~= true then
				local left = math.max(0, (tonumber(mission.Need) or 0) - (tonumber(mission.Have) or 0))
				if SHOP[mission.Id] then
					need = math.max(need, left)
					if mission.Id == "OrderGpu" then
						gpus = math.max(gpus, left)
					end
				elseif not doneAnyway(mission.Id) then
					-- The best-paying slot gets swapped first.
					local rank = { Long = 3, Medium = 2, Easy = 1 }
					if not stuck or (rank[mission.Slot] or 0) > (rank[stuck.Slot] or 0) then
						stuck = mission
					end
				end
			end
		end
		if stuck and today.Swap ~= true and not season.swapped[tostring(today.Day) .. stuck.Slot] then
			season.swapped[tostring(today.Day) .. stuck.Slot] = true
			local ok, code, why = invoke("SeasonIntent", "Swap", stuck.Slot)
			season.lastText = ok == true and ("Season: swapped the " .. tostring(stuck.Id) .. " mission for a new one") or ("Season swap: " .. tostring(why or code))
			noteActivity(season.lastText)
			season.nextAt = os.clock() + 3
			return
		end
		if need <= 0 then
			local done = 0
			for _, mission in ipairs(missions) do
				done += mission.Done == true and 1 or 0
			end
			season.lastText = string.format("Season: %d Frostbytes · missions %d of %d done today", bytes, done, #missions)
			return
		end
		-- Shop missions walk round your place, so wait for the builders.
		local lot = myLot()
		if not lot or rig.busy or build.busy or not rootPart() then
			season.nextAt = os.clock() + 10
			return
		end
		rig.busy, build.busy = true, true
		season.lastText = string.format("Season: ordering %d cheap part%s for today's missions", math.min(need, 24), need == 1 and "" or "s")
		local ok, done, why = pcall(shopRun, lot, math.min(need, 24), math.min(gpus, 24))
		rig.busy, build.busy = false, false
		if not ok or not done then
			season.lastText = "Season missions: " .. tostring(ok and why or done)
			season.nextAt = os.clock() + 120
		else
			noteActivity("Season: did the shop missions")
			season.nextAt = os.clock() + 5
		end
	end
end

-- The Rocket Program ------------------------------------------------------------
-- Out at the desert range you build a rocket from six sections, test it and fly
-- it. Each section needs material lots from a supplier you sign, and some
-- suppliers lie: shoddy, bait-and-switch or counterfeit lots put defects into
-- the rocket. The hub runs the whole program:
--  * Suppliers: meets each rep in your lounge, asks the three questions that
--    tell honest firms from crooks best, weighs every clue (the answers, the
--    paperwork, the price, the lead time) with the game's own odds, and signs
--    the one most likely to be honest (a warranty breaks a tie).
--  * Lots: orders the material for every section, checks each delivery for a
--    visible flaw, has your engineers check it too, and sends a bad lot back
--    (a warranty replaces it free).
--  * Building: orders each section at the normal pace, checks it by hand
--    (its 3 points: free,
--    no engineer time) and fixes what is found. Measured with the game's own
--    risk maths (2026-12-20, 12 engineers): careful pace + 2 inspections took
--    7.9 h a rocket and 11.3 h on average to reach space counting failed
--    flights; normal pace + 1 inspection + hand checks takes 5 h and 9 h.
--    Rush is faster to build but fails so often that it's slower overall.
--    Since flights carry cargo (1.7.1): cargo was lost on 35% of flights with no
--    inspections, 23% with one pass on three sections and the upper
--    stage's own test fire.
--  * Testing and flying: engine test fire, three hand-built flight computers,
--    roll out, static fire, launch, then repairs and bringing the booster back.
STATE.rocket = { nextAt = 0, lastText = "", signed = 0, lots = 0, sentBack = 0, sections = 0, fixed = 0, fires = 0, launches = 0, computers = 0, looked = {}, checked = {}, inspected = {}, paced = {}, handTries = {}, cancelled = {}, waitText = "" }
do
	local rocket = STATE.rocket
	local PACE = "Steady"
	-- Engineer inspections per section. A lost flight costs about $250B with the
	-- cargo, so by the game's own risk maths one pass pays for itself on these
	-- three. The engines and flight computers get test fires and backups instead.
	local INSPECT = { UpperStage = 1, BoosterTanks = 1, PayloadBay = 1 }
	local mods
	local function load()
		if mods then
			return mods
		end
		local read = LocalPlayer.PlayerScripts:FindFirstChild("ProgramRead", true)
		local m = {
			Rocket = STATE.load(ReplicatedStorage.Shared.Core.Rocket),
			Suppliers = STATE.load(ReplicatedStorage.Shared.Core.Suppliers),
			Bal = STATE.load(ReplicatedStorage.Balancing.Core.Rocket),
			SupBal = STATE.load(ReplicatedStorage.Balancing.Core.Suppliers),
			Read = read and STATE.load(read, true) or nil,
		}
		if m.Rocket and m.Suppliers and m.Bal and m.SupBal and m.Read and type(m.Read.Snap) == "function" then
			mods = m
		end
		return mods
	end
	local function myRange()
		local ranges = Workspace:FindFirstChild("Desert") and Workspace.Desert:FindFirstChild("Ranges")
		for _, range in ipairs(ranges and ranges:GetChildren() or {}) do
			if range:GetAttribute("Owner") == LocalPlayer.UserId then
				return range
			end
		end
		return nil
	end
	local function ask(remote, ...)
		local ok, code, why = invoke(remote, ...)
		return ok == true, code, why
	end
	-- Out at the range: teleport too (with Teleport Instead of Walking on),
	-- looking past the rocket and the consoles for the ground.
	-- Out at the range: a teleport too (with Teleport Instead of Walking on).
	-- Finds clear ground `near` to `far` studs from the spot, never inside the
	-- rocket, and looks past the rocket and the console itself for the ground.
	-- Everything there is checked by distance (Fit 12, consoles 14, hand
	-- checks 30), so a few studs further out is fine.
	local function rangeTeleport(at, near, far, extra)
		local root, humanoid, character = rootPart()
		local range = myRange()
		if STATE.fastMoves ~= true or not root or not humanoid or not character or not range then
			return false
		end
		local skip = { character }
		for _, item in ipairs({ range:FindFirstChild("Rocket"), extra }) do
			table.insert(skip, item)
		end
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = skip
		params.RespectCanCollide = true
		local overlap = OverlapParams.new()
		overlap.FilterType = Enum.RaycastFilterType.Exclude
		overlap.FilterDescendantsInstances = { character }
		overlap.RespectCanCollide = true
		local hip = humanoid.HipHeight + root.Size.Y / 2
		local ground = Workspace:Raycast(at + Vector3.new(0, 6, 0), Vector3.new(0, -30, 0), params)
		local groundY = ground and ground.Normal.Y > 0.7 and ground.Position.Y or at.Y - 3
		local flat = Vector3.new(at.X, 0, at.Z)
		local me = Vector3.new(root.Position.X, 0, root.Position.Z)
		local toMe = (me - flat).Magnitude > 0.1 and (me - flat).Unit or Vector3.new(1, 0, 0)
		for _, radius in ipairs({ near, (near + far) / 2, far }) do
			for turn = 0, 15 do
				local angle = math.rad(math.ceil(turn / 2) * 22.5 * (turn % 2 == 0 and 1 or -1))
				local dir = Vector3.new(toMe.X * math.cos(angle) - toMe.Z * math.sin(angle), 0, toMe.X * math.sin(angle) + toMe.Z * math.cos(angle))
				local point = flat + dir * radius
				local hit = Workspace:Raycast(Vector3.new(point.X, groundY + 5, point.Z), Vector3.new(0, -10, 0), params)
				if hit and hit.Normal.Y > 0.7 and math.abs(hit.Position.Y - groundY) < 2 then
					local body = Workspace:GetPartBoundsInBox(CFrame.new(hit.Position + Vector3.new(0, 2.7, 0)), Vector3.new(2, 4.6, 2), overlap)
					if #body == 0 then
						local stand = hit.Position + Vector3.new(0, hip, 0)
						character:PivotTo(CFrame.new(stand) * (root.CFrame - root.CFrame.Position))
						root.AssemblyLinearVelocity = Vector3.zero
						humanoid:MoveTo(stand)
						task.wait(0.3)
						return true
					end
				end
			end
		end
		return false
	end
	local function goTo(at, gap, extra, far)
		if rangeTeleport(at, gap, far or gap + 4, extra) then
			return true
		end
		local range = myRange()
		local ignore = { extra }
		if range and range:FindFirstChild("Rocket") then
			table.insert(ignore, 1, range.Rocket)
		end
		return walkNear(at, gap, ignore)
	end
	rocket.goTo = goTo
	local function snap(m, d)
		local ok, s = pcall(m.Read.Snap, LocalPlayer, d)
		elevate()
		if ok and type(s) == "table" and type(s.Vehicle) == "table" and type(s.Ctx) == "table" then
			return s
		end
		return nil
	end
	local function sectionName(m, id)
		for _, def in ipairs(m.Bal.Sections) do
			if def.Id == id then
				return string.lower(def.Name or id)
			end
		end
		return id
	end

	-- Suppliers -------------------------------------------------------------
	-- The odds of each kind of firm, before you've met them (the game deals
	-- crooks a quarter of the time each).
	local CLASSES = { "Good", "Fair", "Shoddy", "BaitSwitch", "Counterfeit" }
	local PRIOR = { Good = 0.15, Fair = 0.2, Shoddy = 0.15, BaitSwitch = 0.25, Counterfeit = 0.25 }
	-- Solid, thin or dodgy: the line a rep says is one of 4 manners x 5.
	local function substanceOf(index)
		index = tonumber(index)
		if not index then
			return nil
		end
		local k = (index - 1) % 5
		return k <= 1 and 1 or (k == 2 and 2 or 3)
	end
	local function lateChance(m, class)
		local late = m.SupBal.Draw and m.SupBal.Draw.Late
		return type(late) == "table" and tonumber(late[class]) or ({ Good = 0.15, Fair = 0.3, Shoddy = 0.5 })[class] or 0.35
	end
	local function answerOdds(m, question, class, poise)
		local talk = m.SupBal.Talk
		local chance
		if question == "Late" then
			local late = lateChance(m, class)
			local on, off = talk.Chance.Late.OnTime, talk.Chance.Late.Late
			chance = { on[1] * (1 - late) + off[1] * late, on[2] * (1 - late) + off[2] * late, on[3] * (1 - late) + off[3] * late }
		else
			chance = talk.Chance[question] and talk.Chance[question][class]
		end
		if type(chance) ~= "table" then
			return { 1 / 3, 1 / 3, 1 / 3 }
		end
		local solid, thin, dodge = chance[1], chance[2], chance[3]
		if poise == "Polished" then
			local p = tonumber(talk.Polished) or 0
			solid, thin, dodge = solid + p * thin, thin * (1 - p) + p * dodge, dodge * (1 - p)
		elseif poise == "Rough" then
			local p = tonumber(talk.Rough) or 0
			solid, thin, dodge = solid * (1 - p), thin * (1 - p) + p * solid, dodge + p * thin
		end
		return { solid, thin, dodge }
	end
	-- The questions whose answers differ most between honest firms and crooks.
	local bestQuestions
	local function questions(m)
		if bestQuestions then
			return bestQuestions
		end
		local scored = {}
		for _, q in ipairs(m.SupBal.Talk.Order or {}) do
			local honest, crook = { 0, 0, 0 }, { 0, 0, 0 }
			for _, class in ipairs(CLASSES) do
				local odds = answerOdds(m, q, class, "Plain")
				local into = (class == "Good" or class == "Fair") and honest or crook
				local share = (class == "Good" or class == "Fair") and 0.5 or 1 / 3
				for i = 1, 3 do
					into[i] += odds[i] * share
				end
			end
			local gap = 0
			for i = 1, 3 do
				gap += math.abs(honest[i] - crook[i])
			end
			table.insert(scored, { q = q, gap = gap })
		end
		table.sort(scored, function(a, b)
			return a.gap > b.gap
		end)
		bestQuestions = {}
		for _, item in ipairs(scored) do
			table.insert(bestQuestions, item.q)
		end
		return bestQuestions
	end
	local function priceOdds(m, class, factor)
		local total = 0
		for _, seg in ipairs(m.SupBal.Quote.Price[class] or {}) do
			local w, lo, hi = seg[1], seg[2], seg[3]
			if factor >= lo - 0.026 and factor <= hi + 0.026 then
				total += w / (hi - lo + 0.05)
			end
		end
		return math.max(total, 0.01)
	end
	-- How likely this firm is each kind, from everything you can see.
	function rocket.score(m, bid)
		local flags = m.SupBal.Paper and m.SupBal.Paper.Chance or m.SupBal.Flags or {}
		local material = type(m.SupBal.Material) == "table" and m.SupBal.Material[bid.Material]
		local matLead = type(material) == "table" and tonumber(material.Lead) or nil
		local quote = m.SupBal.Quote
		local factor = (tonumber(bid.Steps) or 20) * (tonumber(quote.Step) or 0.05)
		local poises = m.SupBal.Draw and m.SupBal.Draw.Poise or { Plain = 0.3, Polished = 0.35, Rough = 0.35 }
		local post, sum = {}, 0
		for _, class in ipairs(CLASSES) do
			local p = PRIOR[class]
			local function flag(name, seen)
				local chances = type(flags[name]) == "table" and flags[name] or nil
				local q = chances and tonumber(chances[class])
				if q then
					p *= seen and q or (1 - q)
				end
			end
			flag("NoWarranty", bid.Warranty == false)
			flag("BadStamp", (tonumber(bid.Stamp) or 0) > 0)
			flag("TodayOnly", bid.Today == true)
			flag("SmallPrint", (tonumber(bid.Print) or 0) > 0)
			flag("ThinCard", bid.Thin == true)
			if matLead and quote.Lead and tonumber(quote.Lead.Flag) and tonumber(quote.Lead.ShortChance) then
				local q = lateChance(m, class) * quote.Lead.ShortChance
				p *= (tonumber(bid.Lead) or matLead) <= matLead * quote.Lead.Flag and q or (1 - q)
			end
			p *= priceOdds(m, class, factor)
			local heard = 0
			for poise, weight in pairs(poises) do
				local chance = weight
				for question, line in pairs(type(bid.Said) == "table" and bid.Said or {}) do
					local substance = substanceOf(line)
					if substance then
						chance *= answerOdds(m, question, class, poise)[substance]
					end
				end
				heard += chance
			end
			p *= heard
			post[class] = p
			sum += p
		end
		for _, class in ipairs(CLASSES) do
			post[class] = sum > 0 and post[class] / sum or 0.2
		end
		local honest = post.Good + post.Fair * 0.85 + post.Shoddy * 0.3
		-- Equal honesty: a warranty (bad lots replaced free), then the lower price.
		local value = honest + (bid.Warranty == true and 0.05 or 0) - (factor - 1) * 0.1
		return value, post, factor
	end

	local function repModel(company)
		local world = Workspace:FindFirstChild("SupplierWorld")
		for _, item in ipairs(world and world:GetDescendants() or {}) do
			if item:IsA("Model") and item:GetAttribute("SupplierRep") ~= nil and (item:GetAttribute("Company") == company or item.Name == "Rep_" .. company) then
				return item
			end
		end
		return nil
	end
	-- Sits in on the reps seated in your lounge, questions each one, signs the best.
	local function stepSuppliers(m, s, now)
		local sup = s.Suppliers
		local visit = type(sup.Visits) == "table" and sup.Visits[1]
		if type(visit) ~= "table" or visit.Seated ~= true or (tonumber(visit.Here) or 0) <= 0 or visit.Here > now then
			return false
		end
		if sup.Signed and sup.Signed[visit.Material] then
			return false
		end
		local lot = myLot()
		local lounge = lot and lot.Building:FindFirstChild("SupplierMeet", true)
		local qs = questions(m)
		local max = tonumber(m.SupBal.Talk.Per) or 3
		for _, company in ipairs(visit.Bidders or {}) do
			local bid = sup.Bids[company]
			if type(bid) == "table" and running() then
				local rep = repModel(company)
				local stand = rep and rep:GetPivot().Position or (lounge and lounge:GetPivot().Position)
				if stand then
					walkNear(stand, 4)
				end
				if bid.Met ~= true then
					rocket.lastText = "Meeting the " .. string.lower(tostring(visit.Material)) .. " rep from " .. company
					local ok, code, why = ask("SupplierIntent", "Meet", company)
					if not ok then
						rocket.lastText = "Meet " .. company .. ": " .. tostring(why or code)
						return true
					end
					task.wait(0.6)
				end
				local asked = 0
				for _ in pairs(type(bid.Said) == "table" and bid.Said or {}) do
					asked += 1
				end
				for _, q in ipairs(qs) do
					if asked >= max or not running() then
						break
					end
					if not (type(bid.Said) == "table" and bid.Said[q] ~= nil) then
						local ok, reply, why = ask("SupplierIntent", "Ask", company, q)
						if not ok and reply == "Busy" then
							task.wait(1.3)
							ok, reply, why = ask("SupplierIntent", "Ask", company, q)
						end
						if ok then
							asked += 1
							if type(reply) == "table" and reply.Left == 0 then
								asked = max
							end
						elseif reply ~= "Busy" then
							asked = max
						end
						task.wait(1.2)
					end
				end
			end
		end
		-- Read the answers back and pick.
		local fresh = data()
		local s2 = fresh and snap(m, fresh) or s
		local best, bestValue, bestPost
		for _, company in ipairs(visit.Bidders or {}) do
			local bid = s2.Suppliers.Bids[company]
			if type(bid) == "table" then
				local value, post = rocket.score(m, bid)
				if not best or value > bestValue then
					best, bestValue, bestPost = company, value, post
				end
			end
		end
		if not best then
			return true
		end
		local ok, code, why = ask("SupplierIntent", "Sign", best)
		if ok then
			rocket.signed += 1
			local crook = (bestPost.BaitSwitch or 0) + (bestPost.Counterfeit or 0)
			rocket.lastText = string.format("Signed %s for %s (%d%% likely honest)", best, string.lower(tostring(visit.Material)), math.floor((1 - crook - (bestPost.Shoddy or 0)) * 100 + 0.5))
			noteActivity(rocket.lastText)
			notify("Supplier signed", best .. " · " .. tostring(visit.Material))
		else
			rocket.lastText = "Sign " .. best .. ": " .. tostring(why or code)
		end
		return true
	end

	-- Lots ----------------------------------------------------------------------
	local function lotsFor(m, section)
		local def = m.SupBal.Sections[section]
		return type(def) == "table" and type(def.Lots) == "table" and def.Lots or {}
	end
	local function haveLot(sup, section, material)
		for _, lot in ipairs(sup.Lots or {}) do
			if lot.Section == section and lot.Material == material then
				return lot
			end
		end
		return nil
	end
	-- Returns true when it did something that needs a fresh look.
	local function stepLots(m, s, cash)
		local sup = s.Suppliers
		-- Have the engineers look over every delivery (the game's default).
		for material in pairs(type(m.SupBal.Material) == "table" and m.SupBal.Material or {}) do
			if type(sup.Inspect) == "table" and sup.Inspect[material] == false then
				ask("SupplierIntent", "Inspect", material, true)
			end
		end
		-- Order the material for every section that isn't on the board yet.
		for _, def in ipairs(m.Bal.Sections) do
			if not s.Vehicle.Sections[def.Id] then
				for _, need in ipairs(lotsFor(m, def.Id)) do
					local signed = sup.Signed and sup.Signed[need.Material]
					if signed and not haveLot(sup, def.Id, need.Material) then
						local price = tonumber(need.Fair) or 0
						if cash < price * 1.6 then
							rocket.waitText = string.format("Saving $%s for the %s %s", shortNumber(price * 1.6), sectionName(m, def.Id), string.lower(need.Material))
						else
							local ok, reply, why = ask("SupplierIntent", "Order", def.Id, need.Material)
							if ok then
								rocket.lots += 1
								rocket.lastText = string.format("Ordered %s for the %s from %s ($%s)", string.lower(need.Material), sectionName(m, def.Id), signed, shortNumber(type(reply) == "table" and reply.Paid or price))
								noteActivity(rocket.lastText)
								return true
							end
							rocket.lastText = "Lot order: " .. tostring(why or reply)
						end
					end
				end
			end
		end
		-- Deliveries: a visible flaw gets flagged and the lot sent back.
		for _, lot in ipairs(sup.Lots or {}) do
			local key = tostring(lot.N) .. "@" .. tostring(lot.At)
			if lot.State == "Held" then
				-- Flagged (by you or the engineers). A warranty swaps it free.
				local paid = tonumber(lot.Paid) or 0
				if lot.W == true or cash > paid * 4 then
					local ok, reply, why = ask("SupplierIntent", "SendBack", lot.N)
					if ok then
						rocket.sentBack += 1
						rocket.lastText = string.format("Sent the bad %s lot back to %s%s", string.lower(tostring(lot.Material)), tostring(lot.Company), lot.W == true and " (free replacement)" or "")
						noteActivity(rocket.lastText)
						notify("Bad lot sent back", tostring(lot.Company))
					else
						rocket.lastText = "Send back: " .. tostring(why or reply)
					end
				else
					ask("SupplierIntent", "Keep", lot.N)
				end
				return true
			elseif lot.State ~= "Coming" and lot.State ~= "Back" and lot.Known ~= true then
				if not rocket.looked[key] then
					rocket.looked[key] = true
					local ok, reply = ask("SupplierIntent", "Look", lot.N)
					local mark = ok and type(reply) == "table" and type(reply.Marks) == "table" and reply.Marks[1]
					if mark then
						local flagged = ask("SupplierIntent", "Flag", lot.N, mark)
						if flagged then
							rocket.lastText = string.format("Found a flaw in the %s lot from %s", string.lower(tostring(lot.Material)), tostring(lot.Company))
							noteActivity(rocket.lastText)
							return true
						end
					end
				end
				if lot.State == "Stock" and lot.Check ~= "Team" and lot.Check ~= "Both" and not rocket.checked[key] then
					rocket.checked[key] = true
					local ok = ask("SupplierIntent", "CheckLot", lot.N)
					if ok then
						rocket.lastText = string.format("Engineers are checking the %s lot", string.lower(tostring(lot.Material)))
					end
				end
			end
		end
		return false
	end

	-- Flight computers -----------------------------------------------------------
	-- A flight computer is a server node you put together yourself. The hub buys
	-- a server chassis and the parts, builds it on your floor, carries it out to
	-- the rocket and fits it.
	local function complete(node, recipe)
		local filled = {}
		for _, part in ipairs(machineParts(caseTree(node) or { Case = {} })) do
			filled[part.path] = part.id
		end
		for _, step in ipairs(recipe.steps) do
			if filled[step.path] ~= step.id then
				return false
			end
		end
		return true
	end
	-- A loose server chassis: a finished one first when `done` is asked for.
	local function looseNode(lot, recipe, done)
		local any
		for _, item in ipairs(lot.Objects:GetChildren()) do
			local state = item:GetAttribute("State")
			if item:GetAttribute("PartId") == "NodeN4" and item:GetAttribute("Rail") == nil and (state == "Loose" or state == "Held") then
				if not recipe or complete(item, recipe) then
					return item
				end
				any = any or item
			end
		end
		return not done and any or nil
	end
	function rocket.readyComputers(lot)
		local recipe = build.recipe(1)
		local count = 0
		for _, item in ipairs(recipe and lot and lot.Objects:GetChildren() or {}) do
			if item:GetAttribute("PartId") == "NodeN4" and item:GetAttribute("Rail") == nil and item:GetAttribute("State") == "Loose" and complete(item, recipe) then
				count += 1
			end
		end
		return count
	end
	-- `range` nil: just build one and leave it on the floor for later.
	local function buildFlightComputer(lot, range)
		local recipe = build.recipe(1)
		if not recipe then
			return false, "No server recipe"
		end
		emptyHands(lot)
		local wanted = { NodeN4 = 1 }
		local node = range and looseNode(lot, recipe, true) or looseNode(lot, recipe, false)
		if node and not range and complete(node, recipe) then
			node = nil
		end
		local tree = node and caseTree(node)
		local filled = {}
		for _, part in ipairs(tree and machineParts(tree) or {}) do
			filled[part.path] = part.id
		end
		if node then
			wanted.NodeN4 = nil
		end
		for _, step in ipairs(recipe.steps) do
			if filled[step.path] ~= step.id then
				wanted[step.id] = (wanted[step.id] or 0) + 1
			end
		end
		rocket.lastText = "Building a flight computer"
		local bought, why = buyMissing(lot, wanted, rocket)
		if not bought then
			return false, why
		end
		local parts = table.clone(wanted)
		parts.NodeN4 = nil
		unpackParts(lot, parts, rocket)
		if wanted.NodeN4 then
			unpackParts(lot, { NodeN4 = 1 }, rocket)
		end
		if not (node and node.Parent) then
			node = nil
			for _, item in ipairs(lot.Objects:GetChildren()) do
				local state = item:GetAttribute("State")
				if not node and item:GetAttribute("PartId") == "NodeN4" and item:GetAttribute("Rail") == nil and (state == "Loose" or state == "Held") and not complete(item, recipe) then
					node = item
				end
			end
		end
		if not node then
			return false, "The server chassis didn't arrive"
		end
		if node:GetAttribute("State") == "Held" then
			local down, downWhy = slideOut({ model = node })
			if not down then
				return false, downWhy
			end
		end
		local order = { Motherboard = 1, Cpu = 2, Cooler = 3, Ram = 4, Gpu = 5, Psu = 6, Storage = 7, Fan = 8 }
		local steps = table.clone(recipe.steps)
		for index, step in ipairs(steps) do
			step.rank = (order[partById[step.id] and partById[step.id].Kind or ""] or 9) * 100 + index
		end
		table.sort(steps, function(a, b)
			return a.rank < b.rank
		end)
		local machine = { model = node }
		for _, step in ipairs(steps) do
			local have
			for _, part in ipairs(machineParts(caseTree(node) or { Case = {} })) do
				if part.path == step.path and part.id == step.id then
					have = true
				end
			end
			if not have then
				rocket.lastText = "Flight computer: fitting the " .. partName(step.id)
				local ok, err = installStep(lot, machine, step)
				if not ok then
					return false, err
				end
			end
		end
		if not range then
			emptyHands(lot)
			rocket.lastText = "Built a flight computer, ready for the rocket"
			noteActivity(rocket.lastText)
			return true
		end
		-- Carry it out to the rocket.
		emptyHands(lot)
		STATE.clearTop(lot, node)
		walkNear(node, 4)
		invoke("PartIntent", "Take", node:GetAttribute("Uid"))
		STATE.settle(function()
			return node:GetAttribute("State") == "Held"
		end, 0.6)
		if node:GetAttribute("State") ~= "Held" then
			return false, "Couldn't pick the flight computer up"
		end
		local count = #(snap(load(), data()) or { Vehicle = { Computers = {} } }).Vehicle.Computers
		local rail = range:FindFirstChild(string.format("FlightRail%d", math.min(count + 1, 3)), true) or range:FindFirstChild("FlightRail1", true)
		local at = rail and (rail:IsA("Attachment") and rail.WorldPosition or rail:GetPivot().Position)
		if not at then
			return false, "Can't find the avionics ring"
		end
		rocket.lastText = "Fitting the flight computer"
		local fitted, code, why
		for _, gap in ipairs({ 6, 4, 8 }) do
			goTo(at, gap, nil, 10)
			task.wait(0.4)
			fitted, code, why = ask("RocketIntent", "Fit")
			if fitted then
				break
			end
		end
		if not fitted then
			return false, "Fit: " .. tostring(why or code)
		end
		rocket.computers += 1
		noteActivity("Fitted a flight computer")
		return true
	end

	-- Building, testing and flying ----------------------------------------------
	local function queued(v, kind, section)
		for _, item in ipairs(v.Queue or {}) do
			if item.Kind == kind and (section == nil or item.Section == section or item.What == section) then
				return true
			end
		end
		return false
	end
	local function console(range, name)
		local part = range:FindFirstChild(name, true)
		return part and (part:IsA("BasePart") and part.Position or part:GetPivot().Position), part
	end
	local function fireTest(range, test, consoleName)
		local at, part = console(range, consoleName)
		if not at then
			return false, "Can't find the " .. consoleName
		end
		goTo(at, 4, part, 10)
		task.wait(0.4)
		local ok, code, why = ask("RocketIntent", "Fire", test)
		return ok, why or code
	end
	-- Engineers: more of them build faster, better ones make fewer mistakes. Fills
	-- the team (12 at most) with the best person on the board each time it
	-- refreshes, and later swaps the weakest one for someone clearly better.
	-- Only while your income pays their wages three times over.
	local function engineerValue(staffBal, person)
		local trait = staffBal.Traits and staffBal.Traits[person.Trait or "Plain"] or {}
		local grade = staffBal.Grades and staffBal.Grades[person.Grade or "Junior"] or {}
		local speed = tonumber(trait.Speed) or 1
		local care = (tonumber(trait.Care) or 1) * (tonumber(grade.Care) or 1)
		return speed / math.sqrt(math.max(care, 0.1))
	end
	local function stepEngineers(d, cash)
		if os.clock() < (rocket.hireAt or 0) then
			return false
		end
		rocket.hireAt = os.clock() + 45
		local staffBal = STATE.load(ReplicatedStorage.Balancing.Core.Staff)
		local Crew = STATE.load(ReplicatedStorage.Shared.Core.Crew)
		local role = type(staffBal) == "table" and staffBal.Roles and staffBal.Roles.Engineer
		if type(role) ~= "table" or type(Crew) ~= "table" or type(d.Staff) ~= "table" then
			return false
		end
		local hired = {}
		for _, person in pairs(type(d.Staff.Crew) == "table" and d.Staff.Crew or {}) do
			if type(person) == "table" and person.Role == "Engineer" then
				table.insert(hired, person)
			end
		end
		local okBoard, board = pcall(function()
			return Crew.Applicants(Crew.Read(d.Staff), nil, "Engineer")
		end)
		elevate()
		if not okBoard or type(board) ~= "table" then
			return false
		end
		local perMinute = tonumber(role.PerMinute) or 0
		local income = tonumber(LocalPlayer:GetAttribute("IncomePerMin")) or 0
		local wages = tonumber(LocalPlayer:GetAttribute("EngineersWage")) or 0
		local best, bestValue
		for _, person in ipairs(board) do
			local grade = staffBal.Grades and staffBal.Grades[person.Grade or "Junior"] or {}
			local trait = staffBal.Traits and staffBal.Traits[person.Trait or "Plain"] or {}
			local wage = perMinute * (tonumber(grade.Wage) or 1) * (tonumber(trait.Wage) or 1)
			local fee = tonumber(person.Fee) or 0
			if person.Taken ~= true and cash >= fee * 5 and income >= (wages + wage) * 3 then
				local value = engineerValue(staffBal, person)
				if not best or value > bestValue then
					best, bestValue = person, value
				end
			end
		end
		if not best then
			return false
		end
		local function staffAsk(action, what)
			local reply, code, text = invoke("StaffIntent", action, what)
			if type(reply) == "table" then
				return reply.Ok == true, tostring(reply.Text or reply.Code or "")
			end
			return reply == true, tostring(text or code or "")
		end
		if #hired >= (tonumber(role.Max) or 12) then
			local worst, worstValue
			for _, person in ipairs(hired) do
				local value = engineerValue(staffBal, person)
				if not worst or value < worstValue then
					worst, worstValue = person, value
				end
			end
			-- Only for someone clearly better, and never mid-build of a section.
			if not worst or bestValue < worstValue * 1.25 then
				return false
			end
			local gone = staffAsk("LetGo", worst.Id)
			if not gone then
				return false
			end
			task.wait(0.4)
		end
		local took, why = staffAsk("HireApplicant", best.Key)
		if took then
			rocket.lastText = string.format("Hired %s, a %s engineer", tostring(best.Name), string.lower(tostring(best.Grade or "junior")) .. (best.Trait and best.Trait ~= "Plain" and (" " .. string.lower(best.Trait)) or ""))
			noteActivity(rocket.lastText)
			rocket.hireAt = os.clock() + 2
			return true
		end
		rocket.lastText = "Hiring an engineer: " .. tostring(why)
		return false
	end

	-- Whether a section has been through this test (the game keeps a list).
	local function wasFired(section, test)
		local fires = section and type(section.Fires) == "table" and section.Fires or {}
		-- The game keeps a count per test: { EngineFire = 1 }.
		if (tonumber(fires[test]) or 0) > 0 then
			return true
		end
		for _, entry in ipairs(fires) do
			if entry == test or (type(entry) == "table" and (entry.Test == test or entry.Kind == test or entry.Id == test)) then
				return true
			end
		end
		return false
	end

	-- Cargo and the landing pad ---------------------------------------------
	-- An empty flight costs $10B of fuel and brings nothing, so a rocket only
	-- flies with cargo aboard. The first cargo is the station's core kit.
	local FLOWN = { Truss = true, Solar = true, Radiator = true, ServerModule = true }
	local function flightMods()
		if rocket.flightMods == nil then
			local core = ReplicatedStorage.Shared.Core
			local bal = ReplicatedStorage.Balancing.Core
			local f = {
				Manifest = core:FindFirstChild("Manifest") and STATE.load(core.Manifest),
				Station = bal:FindFirstChild("Station") and STATE.load(bal.Station),
				Flight = bal:FindFirstChild("Flight") and STATE.load(bal.Flight),
				Build = bal:FindFirstChild("RangeBuild") and STATE.load(bal.RangeBuild),
			}
			elevate()
			rocket.flightMods = f.Manifest and f.Station and f.Flight and type(f.Manifest.CoreLeft) == "function" and f or false
		end
		return rocket.flightMods or nil
	end
	-- What's in the payload bay, and that plus what the engineers are loading.
	local function aboard(f, v)
		local ok, slots = pcall(f.Manifest.Slots, v, { Orbit = true })
		slots = ok and type(slots) == "table" and slots or {}
		local kinds, coming = {}, #slots
		for _, slot in ipairs(slots) do
			kinds[slot.K] = (kinds[slot.K] or 0) + 1
		end
		for _, item in ipairs(v.Queue or {}) do
			if type(item) == "table" and item.Kind == "Load" then
				for _, pallet in ipairs(type(item.Pallets) == "table" and item.Pallets or {}) do
					kinds[pallet.K] = (kinds[pallet.K] or 0) + 1
					coming += 1
				end
			end
		end
		return #slots, coming, kinds
	end
	local function coreLeft(f, d, kinds)
		local station = type(d.Rocket.Station) == "table" and d.Rocket.Station or {}
		local ok, left = pcall(f.Manifest.CoreLeft, station.Bank, kinds, nil, { Orbit = true })
		return ok and type(left) == "table" and left or { Count = 0, Price = 0, Kinds = {} }
	end
	-- Pallets waiting on your plot, by kind.
	local function loosePallets(f)
		local names, count, letters = {}, {}, {}
		for kind, id in pairs(f.Station.PartIds or {}) do
			names[id] = kind
		end
		local lot = myLot()
		local objects = lot and lot:FindFirstChild("Objects")
		for _, item in ipairs(objects and objects:GetChildren() or {}) do
			local kind = names[item:GetAttribute("PartId")]
			local free = item:GetAttribute("Holder") == nil and item:GetAttribute("ForkBy") == nil and item:GetAttribute("RidesOn") == nil and item:GetAttribute("OnCart") == nil
			if kind and FLOWN[kind] and free then
				count[kind] = (count[kind] or 0) + 1
			elseif kind == "Client" and free and tonumber(item:GetAttribute("Letter")) then
				local n = tonumber(item:GetAttribute("Letter"))
				letters[n] = (letters[n] or 0) + 1
			end
		end
		return count, letters
	end
	-- Launch letters: clients pay $12B to $28B for every pallet you deliver
	-- (more after each good flight), signing is free and you get 24 hours. Once
	-- the station's kit is up, the hub signs the offers that fill the bay best
	-- and has the engineers load them.
	local MIN_PALLETS = 4
	local function lettersOf(f, d, v)
		local flight = type(d.Rocket.Flight) == "table" and d.Rocket.Flight or {}
		local letters = type(flight.Letters) == "table" and flight.Letters or {}
		local inBay = {}
		local ok, slots = pcall(f.Manifest.Slots, v, { Orbit = true })
		for _, slot in ipairs(ok and type(slots) == "table" and slots or {}) do
			if slot.L then
				inBay[slot.L] = (inBay[slot.L] or 0) + 1
			end
		end
		for _, item in ipairs(v.Queue or {}) do
			if type(item) == "table" and item.Kind == "Load" then
				for _, pallet in ipairs(type(item.Pallets) == "table" and item.Pallets or {}) do
					if pallet.L then
						inBay[pallet.L] = (inBay[pallet.L] or 0) + 1
					end
				end
			end
		end
		local open, waiting = {}, 0
		for _, letter in ipairs(type(letters.Signed) == "table" and letters.Signed or {}) do
			if type(letter) == "table" and letter.Lapsed ~= true then
				local left = (tonumber(letter.Pallets) or 0) - (tonumber(letter.Flown) or 0) - (tonumber(letter.Lost) or 0) - (inBay[letter.N] or 0)
				table.insert(open, { N = letter.N, Due = tonumber(letter.Due) or 0, Rate = tonumber(letter.Rate) or 0, Left = math.max(0, left) })
				waiting += math.max(0, left)
			end
		end
		table.sort(open, function(a, b)
			return a.Due < b.Due
		end)
		return open, waiting, type(letters.Offers) == "table" and letters.Offers or {}
	end
	local function signLetter(f, d, v, room)
		local rules = type(f.Flight.Letters) == "table" and f.Flight.Letters or {}
		local open, waiting, offers = lettersOf(f, d, v)
		local need = room - waiting
		if need <= 0 or #open >= (tonumber(rules.MaxSigned) or 3) or (rocket.signAgain or 0) > os.clock() then
			return false
		end
		local now = Workspace:GetServerTimeNow()
		local best
		for _, offer in ipairs(offers) do
			local pallets = tonumber(offer.Pallets) or 0
			if pallets > 0 and now - (tonumber(offer.At) or 0) < (tonumber(rules.Expire) or 7200) - 10 then
				-- The biggest that fits, else the one that spills over least.
				local score = pallets <= need and 100 + pallets or 50 - pallets
				if not best or score > best.score then
					best = { N = offer.N, pallets = pallets, score = score }
				end
			end
		end
		if not best then
			return false
		end
		local ok, code, why = ask("CargoIntent", "Sign", best.N)
		if ok then
			rocket.letters = (rocket.letters or 0) + 1
			rocket.lastText = string.format("Signed a launch letter: %d pallet%s", best.pallets, best.pallets == 1 and "" or "s")
			noteActivity(rocket.lastText)
			rocket.cargoAgain = os.clock() + 3
			return true
		end
		rocket.signAgain = os.clock() + 60
		rocket.lastText = "Launch letter: " .. tostring(why or code)
		return false
	end
	local function stepLanding(f, d, cash)
		local rules = f.Build and f.Build.Landing
		local phase = rules and type(rules.Phases) == "table" and rules.Phases[1]
		local site = type(d.Rocket.Range) == "table" and d.Rocket.Range.Landing
		local price = phase and tonumber(phase.Materials)
		if not price or (rocket.landingAgain or 0) > os.clock() or LocalPlayer:GetAttribute("LandingBuilt") == true then
			return false
		end
		if (tonumber(LocalPlayer:GetAttribute("LandingPhase")) or 0) > 0 or (type(site) == "table" and (tonumber(site.Phase) or 0) > 0) then
			return false
		end
		-- Without a pad every flight throws the booster away.
		if cash < price * 3 then
			return false
		end
		local crewRules = type(rules.Crew) == "table" and rules.Crew or {}
		local wage = tonumber(crewRules.WagePerWorkerPerMin) or 25e6
		local income = tonumber(LocalPlayer:GetAttribute("IncomePerMin")) or 0
		local crew = tonumber(crewRules.Default) or 4
		for _, size in ipairs(type(crewRules.Steps) == "table" and crewRules.Steps or {}) do
			if size > crew and size * wage <= math.max(income / 2, (cash - price) / 60) then
				crew = size
			end
		end
		rocket.landingAgain = os.clock() + 120
		local ok, code, why = ask("BuildIntent", "Start", crew, "Landing")
		if ok then
			rocket.lastText = string.format("Building the landing pad with %d builders, so the booster comes back", crew)
			noteActivity(rocket.lastText)
			return true
		end
		rocket.lastText = "Landing pad: " .. tostring(why or code)
		return false
	end
	local function stepCargo(m, s, d, range, cash)
		if LocalPlayer:GetAttribute("RocketFlightOpen") ~= true then
			return false
		end
		local f = flightMods()
		if not f then
			return false
		end
		if stepLanding(f, d, cash) then
			return true
		end
		-- Landing practice: 20 minutes on a quarter of your compute halves the
		-- chance of losing the booster (40%, 20%, 10%, 5%).
		local flight = type(d.Rocket.Flight) == "table" and d.Rocket.Flight or {}
		if LocalPlayer:GetAttribute("LandingBuilt") == true and not flight.Practice and (tonumber(flight.Learn) or 0) < 3 and (rocket.practiceAgain or 0) < os.clock() then
			rocket.practiceAgain = os.clock() + 600
			if ask("FlightIntent", "Practice") then
				rocket.lastText = "Your AI is practising the rocket landing"
				noteActivity(rocket.lastText)
				return true
			end
		end
		local v = s.Vehicle
		local bay = v.Sections.PayloadBay
		if not bay or (tonumber(bay.Done) or 0) <= 0 or bay.At ~= "Floor" or (rocket.cargoAgain or 0) > os.clock() then
			return false
		end
		local inBay, coming, kinds = aboard(f, v)
		local left = coreLeft(f, d, kinds)
		local rated = tonumber(f.Flight.Bay and f.Flight.Bay.Rated) or 8
		-- Over 8 pallets each extra one burns another $20B of fuel:
		-- take the last one off again.
		if inBay > rated then
			rocket.cargoAgain = os.clock() + 20
			local folder = range:FindFirstChild(m.Bal.Places.Folder or "Rocket")
			local model = folder and folder:FindFirstChild("PayloadBay")
			if model then
				goTo(model:GetPivot().Position, 6, nil, 16)
				task.wait(1)
			end
			local ok, code, why = ask("CargoIntent", "Unload")
			rocket.lastText = ok and "Took a pallet off: the rocket was overloaded" or "Overloaded: " .. tostring(why or code)
			if ok then
				noteActivity(rocket.lastText)
			end
			return ok
		end
		if coming >= rated then
			return false
		end
		if left.Count <= 0 then
			if signLetter(f, d, v, rated - coming) then
				return true
			end
			local _, waiting = lettersOf(f, d, v)
			if waiting <= 0 then
				return false
			end
		end
		if #(v.Queue or {}) >= (tonumber(m.Bal.Queue and m.Bal.Queue.Max) or 12) then
			return false
		end
		-- Pallets are only counted from close by: go and look before paying.
		rocket.cargoAgain = os.clock() + 45
		local folder = range:FindFirstChild(m.Bal.Places.Folder or "Rocket")
		local model = folder and folder:FindFirstChild("PayloadBay")
		if model then
			goTo(model:GetPivot().Position, 6, nil, 16)
			task.wait(2)
		end
		local function load()
			local loose, loaded = loosePallets(f), 0
			for _, kind in ipairs(f.Station.PartOrder or { "Truss", "Solar", "Radiator", "ServerModule" }) do
				local count = math.min(loose[kind] or 0, left.Kinds[kind] or 0, rated - coming - loaded)
				if count > 0 then
					local ok, code, why = ask("CargoIntent", "CrewLoad", kind, count)
					if ok then
						loaded += count
					else
						rocket.lastText = "Loading cargo: " .. tostring(why or code)
					end
					task.wait(0.5)
				end
			end
			if loaded > 0 then
				rocket.lastText = string.format("Engineers are loading %d station pallet%s", loaded, loaded == 1 and "" or "s")
				noteActivity(rocket.lastText)
			end
			return loaded > 0
		end
		if left.Count <= 0 then
			local _, loose = loosePallets(f)
			local loaded, pay = 0, 0
			for _, letter in ipairs((lettersOf(f, d, v))) do
				local count = math.min(loose[letter.N] or 0, letter.Left, rated - coming - loaded)
				if count > 0 then
					local ok, code, why = ask("CargoIntent", "CrewLoad", "Client", count, letter.N)
					if ok then
						loaded += count
						pay += count * letter.Rate
					else
						rocket.lastText = "Loading cargo: " .. tostring(why or code)
					end
					task.wait(0.5)
				end
			end
			if loaded > 0 then
				rocket.lastText = string.format("Engineers are loading %d client pallet%s, worth $%s", loaded, loaded == 1 and "" or "s", shortNumber(pay))
				noteActivity(rocket.lastText)
			end
			return loaded > 0
		end
		if load() then
			return true
		end
		if (rocket.boughtAt or -1e9) + 600 > os.clock() then
			return false
		end
		-- Fuel for the flight has to be left over.
		if cash < left.Price + 3e10 then
			return false
		end
		local ok, code, why = ask("CargoIntent", "BuyCore")
		if not ok then
			rocket.lastText = "Station kit: " .. tostring(why or code)
			rocket.cargoAgain = os.clock() + 120
			return false
		end
		rocket.boughtAt = os.clock()
		rocket.lastText = string.format("Bought the space station kit: %d pallets ($%s)", left.Count, shortNumber(left.Price))
		noteActivity(rocket.lastText)
		task.wait(3)
		load()
		rocket.cargoAgain = os.clock() + 10
		return true
	end
	-- Why the rocket shouldn't fly yet, or nil when it's good to go.
	local function holdFor(d, v, cash, onPad)
		local f = flightMods()
		if not f then
			return nil
		end
		local now, _, kinds = aboard(f, v)
		if now <= 0 then
			local left = coreLeft(f, d, kinds)
			if left.Count <= 0 then
				local open, waiting, offers = lettersOf(f, d, v)
				if waiting > 0 or #offers > 0 and #open < 3 then
					return "Loading clients' cargo first: no empty flights", true
				end
				return "Station delivered. Waiting for a launch letter (one comes every 10 minutes)", false
			end
			if cash < left.Price + 3e10 then
				return string.format("Saving for the space station kit ($%s): no empty flights", shortNumber(left.Price)), false
			end
			return "Loading the space station kit first: no empty flights", true
		end
		-- A flight costs $10B of fuel and only counts for your record (and your
		-- pay) with 4 pallets, so wait indoors for more letters.
		if not onPad and now < MIN_PALLETS then
			return string.format("%d pallet%s loaded. Waiting for more launch letters before flying", now, now == 1 and "" or "s"), false, true
		end
		if LocalPlayer:GetAttribute("LandingBuilt") ~= true and (tonumber(LocalPlayer:GetAttribute("LandingPhase")) or 0) > 0 then
			local seconds = tonumber(LocalPlayer:GetAttribute("LandingSecondsLeft")) or 0
			if seconds > 0 and seconds < 1500 then
				return string.format("Loaded. Waiting for the landing pad (%d min left)", math.ceil(seconds / 60)), false
			end
		end
		local flight = type(d.Rocket.Flight) == "table" and d.Rocket.Flight or {}
		if type(flight.Practice) == "table" and (tonumber(flight.Learn) or 0) <= 0 then
			return "Loaded. Your AI is finishing its first landing practice", false
		end
		return nil
	end

	-- One thing per call, in the order the game's own guide goes.
	local function stepBuild(m, s, d, range, cash, now)
		local v, ctx = s.Vehicle, table.clone(s.Ctx)
		local R = m.Rocket
		-- 1. New reports from the engineers: read them. The game marks an unread
		-- one 0 and a read one with the time. Reading it makes that section 15%
		-- safer on every rocket after.
		for _, report in ipairs(v.Reports or {}) do
			if type(report) == "table" and (tonumber(report.Read) or 0) <= 0 and report.N then
				if ask("RocketIntent", "Read", report.N) then
					return true
				end
			end
		end
		-- 2. A damaged stand, pad or landing deck: repair it.
		for _, what in ipairs(m.Bal.RepairOrder or { "Stand", "Pad", "Landing" }) do
			if v.Damaged and v.Damaged[what] and not queued(v, "Repair", what) then
				local can = R.CanRepair(v, what, ctx)
				if can then
					local ok = ask("RocketIntent", "Repair", what)
					if ok then
						rocket.lastText = "Repairing the " .. string.lower(what)
						noteActivity(rocket.lastText)
						return true
					end
				end
			end
		end
		-- 3. Defects that have been found: fix them.
		for _, def in ipairs(m.Bal.Sections) do
			-- Only serious defects: a minor one rarely matters, and fixing it
			-- holds the rocket on the floor.
			local serious = false
			for _, issue in ipairs(v.Issues or {}) do
				if type(issue) == "table" and issue.Section == def.Id and issue.Sev ~= "Minor" and not issue.Fixed then
					serious = true
				end
			end
			if serious and v.Sections[def.Id] and R.CanFixAll(v, def.Id, ctx) then
				local ok, reply = ask("RocketIntent", "FixAll", def.Id)
				if ok then
					rocket.fixed += 1
					rocket.lastText = "Fixing the defects found in the " .. sectionName(m, def.Id)
					noteActivity(rocket.lastText)
					return true
				end
			end
		end
		-- 4. Order every section its material is ready for.
		for _, def in ipairs(m.Bal.Sections) do
			if not v.Sections[def.Id] then
				local okReady, ready = pcall(m.Suppliers.Ready, s.Suppliers, def.Id)
				ctx.LotsReady = okReady and ready == true
				local can = R.CanOrder(v, def.Id, PACE, ctx)
				if can then
					local ok, reply, why = ask("RocketIntent", "Order", def.Id, PACE)
					if ok then
						rocket.sections += 1
						rocket.lastText = "Building the " .. sectionName(m, def.Id)
						noteActivity(rocket.lastText)
						return true
					end
					rocket.lastText = "Section order: " .. tostring(why or reply)
				end
			end
		end
		ctx.LotsReady = nil
		-- 5a. Builds still going at another pace: switch them over.
		for _, item in ipairs(v.Queue or {}) do
			local section = item.Kind == "Build" and v.Sections[item.Section]
			if section and section.Pace ~= PACE and not rocket.paced[tostring(v.Rocket) .. item.Section] then
				rocket.paced[tostring(v.Rocket) .. item.Section] = true
				local ok = ask("RocketIntent", "Pace", item.Section, PACE)
				if ok then
					rocket.lastText = string.format("Building the %s at the normal pace", sectionName(m, item.Section))
					return true
				end
			end
		end
		-- 5b. Check the 3 points on each finished section by hand: free, and
		-- each one finds about 15% of what's left.
		do
			local points = tonumber(m.Bal.Hand and m.Bal.Hand.Points) or 3
			local folder = range and range:FindFirstChild(m.Bal.Places.Folder or "Rocket")
			for _, def in ipairs(m.Bal.Sections) do
				local section = v.Sections[def.Id]
				local model = folder and folder:FindFirstChild(def.Id)
				local okAt, at = pcall(R.MoveAt, v, def.Id, now)
				if section and model and (tonumber(section.Done) or 0) > 0 and okAt and at == "Floor" and not queued(v, "Build", def.Id) then
					local done = tonumber(section.Hand) or 0
					for k = 1, points do
						local key = tostring(v.Rocket) .. def.Id .. k
						local point = model:FindFirstChild(string.format(m.Bal.Hand.Point or "Inspect%d", k), true)
						if math.floor(done / 2 ^ (k - 1)) % 2 == 0 and point and point:IsA("Attachment") and (rocket.handTries[key] or 0) < 3 then
							rocket.handTries[key] = (rocket.handTries[key] or 0) + 1
							rocket.lastText = string.format("Checking the %s by hand (%d of %d)", sectionName(m, def.Id), k, points)
							goTo(point.WorldPosition, 4, nil, 12)
							task.wait(m.Bal.Hand.Hold or 1.5)
							ask("RocketIntent", "Hand", def.Id, k)
							return true
						end
					end
				end
			end
		end
		-- 5c. Have the engineers inspect each finished section (each pass finds about half).
		local serial = tostring(v.Rocket or 0)
		for _, def in ipairs(m.Bal.Sections) do
			local section = v.Sections[def.Id]
			local key = serial .. def.Id .. tostring(section and section.Built or "")
			if section and (tonumber(section.Done) or 0) > 0 and not queued(v, "Build", def.Id) and not queued(v, "Order", def.Id) and not queued(v, "Inspect", def.Id) and math.max(rocket.inspected[key] or 0, tonumber(section.Insp) or 0) < (INSPECT[def.Id] or 0) then
				local ok, reply = ask("RocketIntent", "Inspect", def.Id)
				if ok then
					rocket.inspected[key] = (rocket.inspected[key] or 0) + 1
					rocket.lastText = "Inspecting the " .. sectionName(m, def.Id)
					return true
				elseif reply == "InQueue" then
					rocket.inspected[key] = (rocket.inspected[key] or 0) + 1
				end
			end
		end
		-- While the engineers work: build the flight computers ahead.
		do
			local rated = tonumber(m.Bal.Computers.Rated) or 3
			local lot = myLot()
			local ready = lot and rocket.readyComputers(lot) or 0
			if lot and #(v.Computers or {}) + ready < rated and (rocket.computerAgain or 0) < os.clock() and cash > 1e9 then
				local ok, why = buildFlightComputer(lot, nil)
				if not ok then
					rocket.lastText = "Flight computer: " .. tostring(why)
					rocket.computerAgain = os.clock() + 300
					pcall(emptyHands, lot)
				end
				return true
			end
			-- Fit them as soon as the avionics ring is built: it's your job, not
			-- the engineers', so it doesn't have to wait for the other sections. (CanFit takes the time, not ctx: with ctx it says "Moving" for good.)
			local okFit, canFit = pcall(R.CanFit, v, now)
			if lot and range and okFit and canFit and #(v.Computers or {}) < rated and ready > 0 and (rocket.fitAgain or 0) < os.clock() then
				local ok, why = buildFlightComputer(lot, range)
				if not ok then
					rocket.lastText = "Flight computer: " .. tostring(why)
					rocket.fitAgain = os.clock() + 120
					pcall(emptyHands, lot)
				end
				return true
			end
		end
		-- 6. Engine test fire on the stand, once per engine bay. Only needs the
		-- engine bay built, so it runs while the engineers finish the rest.
		local bay = v.Sections.EngineBay
		local function engineTest()
			-- 6. Engine test fire on the stand, once per engine bay.
			local engineKey = serial .. "EngineFire" .. tostring(bay and bay.Built or "")
			if bay and not rocket.inspected[engineKey] and not wasFired(bay, "EngineFire") then
				if bay.At == "Floor" and R.CanMove(v, "ToStand", ctx) then
					if ask("RocketIntent", "Move", "ToStand") then
						rocket.lastText = "Moving the engine bay to the test stand"
						return true
					end
				elseif bay.At == "Stand" then
					local can, code = R.CanFire(v, "EngineFire", ctx)
					if can then
						local ok, why = fireTest(range, "EngineFire", "TestConsole")
						if ok then
							rocket.inspected[engineKey] = true
							rocket.fires += 1
							rocket.lastText = "Engine test fire"
							noteActivity(rocket.lastText)
							return true
						end
						rocket.lastText = "Engine test: " .. tostring(why)
					else
						rocket.waitText = "Engine test: " .. tostring(code)
					end
					return false
				end
			end
			if bay and bay.At == "Stand" and R.CanMove(v, "ToFloor", ctx) then
				if ask("RocketIntent", "Move", "ToFloor") then
					rocket.lastText = "Bringing the engine bay back in"
					return true
				end
			end
			return false
		end
		-- The upper stage gets its own test fire on the same stand. If it blows up
		-- there you lose one section, not the whole flight with its cargo.
		local upper = v.Sections.UpperStage
		local function upperTest()
			if not upper or (tonumber(upper.Done) or 0) <= 0 then
				return false
			end
			local key = serial .. "UpperFire" .. tostring(upper.Built or "")
			local due = not rocket.inspected[key] and not wasFired(upper, "UpperFire")
			if upper.At == "Floor" and due and m.Bal.Tests.UpperFire and R.CanMove(v, "ToStand", ctx, "UpperStage") then
				if ask("RocketIntent", "Move", "ToStand", "UpperStage") then
					rocket.lastText = "Moving the upper stage to the test stand"
					return true
				end
				-- Never hold the rocket up over a test the game won't take.
				rocket.inspected[key] = true
			elseif upper.At == "Stand" then
				if due and R.CanFire(v, "UpperFire", ctx) then
					local ok, why = fireTest(range, "UpperFire", "TestConsole")
					if ok then
						rocket.inspected[key] = true
						rocket.fires += 1
						rocket.lastText = "Upper stage test fire"
						noteActivity(rocket.lastText)
						return true
					end
					rocket.lastText = "Upper stage test: " .. tostring(why)
					rocket.upperTries = (rocket.upperTries or 0) + 1
					if rocket.upperTries >= 4 then
						rocket.upperTries = 0
						rocket.inspected[key] = true
					end
				elseif not due and R.CanMove(v, "ToFloor", ctx, "UpperStage") and ask("RocketIntent", "Move", "ToFloor", "UpperStage") then
					rocket.lastText = "Bringing the upper stage back in"
					return true
				end
			end
			return false
		end
		local head = (v.Queue or {})[1]
		if bay and (tonumber(bay.Done) or 0) > 0 and not (head and (head.Section == "EngineBay" or head.What == "EngineBay")) and engineTest() then
			return true
		end
		if not (head and head.Section == "UpperStage") and upperTest() then
			return true
		end
		-- Wait for builds, repairs, our own inspections and fixes of serious
		-- defects. Other inspections and minor fixes don't hold the rocket up.
		local serious = false
		for _, issue in ipairs(v.Issues or {}) do
			if type(issue) == "table" and issue.Sev ~= "Minor" and not issue.Fixed then
				serious = true
			end
		end
		local blocking, optional = 0, {}
		for _, item in ipairs(v.Queue or {}) do
			if (item.Kind == "Inspect" and not INSPECT[item.Section]) or (item.Kind == "Fix" and not serious) then
				table.insert(optional, item)
			else
				blocking += 1
			end
		end
		if blocking > 0 or not R.AllBuilt(v) then
			rocket.waitText = string.format("Engineers working: %d job%s on the board", #(v.Queue or {}), #(v.Queue or {}) == 1 and "" or "s")
			return false
		end
		if engineTest() or upperTest() then
			return true
		end
		if upper and upper.At == "Stand" then
			rocket.waitText = "Upper stage is on the test stand"
			return false
		end
		-- Take the leftover checks off the board before the rocket leaves.
		for _, item in ipairs(optional) do
			if not rocket.cancelled[tostring(item.Id)] then
				rocket.cancelled[tostring(item.Id)] = true
				ask("RocketIntent", "Cancel", item.Id)
				task.wait(0.3)
			end
		end
		-- 7. Three flight computers (fewer works, but the game warns it's risky).
		local rated = tonumber(m.Bal.Computers.Rated) or 3
		local onPad = false
		for _, section in pairs(v.Sections) do
			onPad = onPad or section.At == "Pad"
		end
		if not onPad and #(v.Computers or {}) < rated then
			if (rocket.computerAgain or 0) > os.clock() then
				return false
			end
			local lot = myLot()
			if not lot then
				return false
			end
			local ok, why = buildFlightComputer(lot, range)
			if not ok then
				rocket.lastText = "Flight computer: " .. tostring(why)
				rocket.computerAgain = os.clock() + 120
				pcall(emptyHands, lot)
			end
			return true
		end
		-- 8. Roll out, static fire, launch. Cargo can only be loaded indoors.
		local flightOpen = LocalPlayer:GetAttribute("RocketFlightOpen") == true
		local hold, fetch, light
		if flightOpen then
			hold, fetch, light = holdFor(d, v, cash, onPad)
			if hold and not onPad and (light or aboard(flightMods(), v) <= 0) then
				rocket.waitText = hold
				return false
			end
			if hold and fetch and onPad and R.CanMove(v, "RollBack", ctx) and ask("RocketIntent", "Move", "RollBack") then
				rocket.lastText = "Bringing the empty rocket back in to load it"
				noteActivity(rocket.lastText)
				return true
			end
		end
		if not onPad and R.CanMove(v, "RollOut", ctx) then
			if ask("RocketIntent", "Move", "RollOut") then
				rocket.lastText = "Rolling the rocket out to the pad"
				noteActivity(rocket.lastText)
				return true
			end
		end
		local staticKey = serial .. "StaticFire" .. tostring(bay and bay.Built or "")
		if onPad and not rocket.inspected[staticKey] and not wasFired(v.Sections.BoosterTanks, "StaticFire") and not wasFired(bay, "StaticFire") then
			local can, code = R.CanFire(v, "StaticFire", ctx)
			if can then
				local ok, why = fireTest(range, "StaticFire", "LaunchConsole")
				if ok then
					rocket.inspected[staticKey] = true
					rocket.fires += 1
					rocket.lastText = "Static fire on the pad"
					noteActivity(rocket.lastText)
					return true
				end
				rocket.lastText = "Static fire: " .. tostring(why)
			else
				rocket.waitText = "Static fire: " .. tostring(code)
			end
			return false
		end
		if onPad then
			-- The game opens launches with its own update (Part 2, Sat 26 Dec
			-- 2026). Until then the rocket waits on the pad, ready to fly.
			if not flightOpen then
				rocket.waitText = "Ready to fly: the game opens launches in its next update"
				rocket.lastText = rocket.waitText
				rocket.nextAt = os.clock() + 60
				return false
			end
			if hold then
				rocket.waitText = hold
				return false
			end
			local at, part = console(range, "LaunchConsole")
			local ok, code, why
			-- Right after a teleport the game can still see you at the old spot.
			for try = 1, 3 do
				if at then
					goTo(at, 4, part, 10)
					task.wait(0.4 + try * 0.6)
				end
				ok, code, why = ask("FlightIntent", "Launch")
				if ok or code ~= "TooFar" then
					break
				end
			end
			if ok then
				rocket.launches += 1
				rocket.lastText = "Launched!"
				noteActivity("Rocket launched")
				notify("Rocket launched", "")
				return true
			end
			rocket.waitText = "Launch: " .. tostring(why or code)
		end
		return false
	end
	-- After a flight: bring the booster in from the landing pad and refurbish.
	local function stepAfterFlight(m, s)
		local v, ctx = s.Vehicle, s.Ctx
		local okMove, canRecover = pcall(m.Rocket.CanMove, v, "Recover", table.clone(ctx))
		if okMove and canRecover then
			if ask("RocketIntent", "Move", "Recover") then
				rocket.lastText = "Bringing the booster in from the landing pad"
				noteActivity(rocket.lastText)
				return true
			end
		end
		-- A booster that came home is worn: refurbish it before the next flight.
		local worn = false
		for _, wear in pairs(type(v.Wear) == "table" and v.Wear or {}) do
			worn = worn or (tonumber(wear) or 0) > 0
		end
		local bay = v.Sections.EngineBay
		local f = worn and bay and bay.At == "Floor" and not queued(v, "Refurbish") and (rocket.refurbishAgain or 0) < os.clock() and flightMods()
		local price = f and tonumber(f.Flight.Refurbish and f.Flight.Refurbish.Price)
		if price and (tonumber(s.Cash) or 0) >= price * 3 then
			rocket.refurbishAgain = os.clock() + 120
			if ask("FlightIntent", "Refurbish") then
				rocket.lastText = "Refurbishing the booster for the next flight"
				noteActivity(rocket.lastText)
				return true
			end
		end
		return false
	end

	-- The test and flight result cards stay up in the middle of the screen
	-- until you press Close: close them after a few seconds.
	local function closeCard(name)
		local gui = LocalPlayer:FindFirstChild("PlayerGui")
		local sheets = gui and gui:FindFirstChild("ProgramFrame")
		sheets = sheets and sheets:FindFirstChild("Sheets", true)
		local result = sheets and sheets:FindFirstChild(name)
		local done = result and result:FindFirstChild("Done", true)
		if done and not done:IsA("GuiButton") then
			done = done:FindFirstChildWhichIsA("GuiButton", true)
		end
		local shown = result and result:IsA("GuiObject") and result.Visible
		local at = result and result.Parent
		while shown and at and at ~= gui do
			if (at:IsA("GuiObject") and not at.Visible) or (at:IsA("ScreenGui") and not at.Enabled) then
				shown = false
			end
			at = at.Parent
		end
		rocket.cardSince = rocket.cardSince or {}
		if not shown or not done then
			rocket.cardSince[name] = nil
			return
		end
		rocket.cardSince[name] = rocket.cardSince[name] or os.clock()
		if os.clock() - rocket.cardSince[name] > 5 and typeof(getconnections) == "function" then
			rocket.cardSince[name] = nil
			for _, connection in ipairs(getconnections(done.Activated)) do
				pcall(function()
					connection:Fire()
				end)
			end
		end
	end
	function rocket.step()
		if STATE.autoRocket == true then
			pcall(closeCard, "Result")
			pcall(closeCard, "FlightResult")
		end
		if STATE.autoRocket ~= true or os.clock() < rocket.nextAt then
			return
		end
		rocket.nextAt = os.clock() + 6
		local m = load()
		if not m then
			rocket.lastText = "Rocket: can't read the program's rules"
			rocket.nextAt = os.clock() + 60
			return
		end
		local d = data()
		if not d or type(d.Rocket) ~= "table" then
			rocket.lastText = "Rocket: build the rocket range in the desert first"
			rocket.nextAt = os.clock() + 60
			return
		end
		local s = snap(m, d)
		local range = myRange()
		if not s or not range or not (s.Has and s.Has.Assembly) then
			rocket.lastText = "Rocket: build the rocket range (assembly building) first"
			rocket.nextAt = os.clock() + 60
			return
		end
		if rig.busy or build.busy or not rootPart() then
			return
		end
		local now = Workspace:GetServerTimeNow()
		local cash = tonumber(s.Cash) or tonumber(d.Economy and d.Economy.Cash) or 0
		rocket.waitText = ""
		rig.busy, build.busy = true, true
		local ok, err = pcall(function()
			if stepSuppliers(m, s, now) then
				rocket.nextAt = os.clock() + 2
				return
			end
			if stepLots(m, s, cash) then
				rocket.nextAt = os.clock() + 1.5
				return
			end
			if stepEngineers(d, cash) then
				rocket.nextAt = os.clock() + 1.5
				return
			end
			if s.Vehicle.Flight then
				rocket.waitText = "The rocket is flying"
				return
			end
			if stepAfterFlight(m, s) or stepCargo(m, s, d, range, cash) or stepBuild(m, s, d, range, cash, now) then
				rocket.nextAt = os.clock() + 2
			end
		end)
		rig.busy, build.busy = false, false
		-- Nothing left to do out at the range: teleport back home to your
		-- building instead of standing out there.
		if ok and rocket.waitText ~= "" and STATE.fastMoves == true then
			local lot = myLot()
			local spawn = lot and lot:FindFirstChild("Building") and lot.Building:FindFirstChild("Spawn")
			local root = rootPart()
			if spawn and root then
				local home = spawn:GetPivot().Position
				if (Vector3.new(home.X, 0, home.Z) - Vector3.new(root.Position.X, 0, root.Position.Z)).Magnitude > 150 then
					pcall(walkNear, home + Vector3.new(0, 2, 0), 3)
				end
			end
		end
		if not ok then
			STATE.lastError = tostring(err)
			rocket.lastText = "Rocket: " .. tostring(err)
			pcall(emptyHands, myLot())
			rocket.nextAt = os.clock() + 20
		end
	end
	function rocket.summary()
		local m = load()
		local d = data()
		local s = m and d and type(d.Rocket) == "table" and snap(m, d)
		local rows = {}
		if s then
			local built, total = 0, #m.Bal.Sections
			for _, def in ipairs(m.Bal.Sections) do
				local section = s.Vehicle.Sections[def.Id]
				built += section and (tonumber(section.Done) or 0) > 0 and 1 or 0
			end
			local signed = {}
			for material, company in pairs(s.Suppliers.Signed or {}) do
				table.insert(signed, string.format("%s: %s", string.lower(material), company))
			end
			table.sort(signed)
			rows[#rows + 1] = string.format("Sections %d of %d · flight computers %d · jobs on the board %d", built, total, #(s.Vehicle.Computers or {}), #(s.Vehicle.Queue or {}))
			rows[#rows + 1] = #signed > 0 and ("Suppliers: " .. table.concat(signed, " · ")) or "No suppliers signed yet"
			local coming = 0
			for _, lot in ipairs(s.Suppliers.Lots or {}) do
				coming += (lot.State == "Coming" or lot.State == "Back") and 1 or 0
			end
			if coming > 0 then
				rows[#rows + 1] = string.format("%d material lot%s on the way", coming, coming == 1 and "" or "s")
			end
		end
		for _, row in ipairs({ rocket.lastText, rocket.waitText }) do
			if row ~= "" then
				rows[#rows + 1] = row
			end
		end
		rows[#rows + 1] = string.format("Signed %d · lots %d (%d sent back) · sections %d · fixes %d · test fires %d · launches %d", rocket.signed, rocket.lots, rocket.sentBack, rocket.sections, rocket.fixed, rocket.fires, rocket.launches)
		return table.concat(rows, "\n")
	end
end

-- Santa's Workshop and Santa's shop (Christmas event) ----------------------------
-- The workshop is a little idle game at the North Pole: machines match gifts and
-- pay Cheer, which buys more machines, levels and elves. Ringing its four bells
-- sends exclusive prizes to your real base. It keeps going for hours while you're
-- away, so the hub pops in, spends the Cheer, reads the letters and comes back.
STATE.santa = { workshopAt = 0, shopAt = 0, visits = 0, rings = 0, letters = 0, socks = 0, stockings = 0, text = "", shopText = "", skipped = {} }
do
	local santa = STATE.santa
	local mods
	local function load()
		if mods ~= nil then
			return mods or nil
		end
		local core, bal = ReplicatedStorage.Shared.Core, ReplicatedStorage.Balancing.Core
		if not (core:FindFirstChild("Workshop") and bal:FindFirstChild("Workshop") and bal:FindFirstChild("WorkshopWorld")) then
			mods = false
			return nil
		end
		local ok, client = pcall(function()
			return LocalPlayer.PlayerScripts.Client.Init.World.WorkshopController
		end)
		local m = {
			Rules = STATE.load(core.Workshop),
			Data = STATE.load(bal.Workshop),
			World = STATE.load(bal.WorkshopWorld),
			Client = ok and client and STATE.load(client, true) or nil,
		}
		if m.Rules and m.Data and m.World and m.Client and type(m.Client.Enter) == "function" and type(m.Rules.View) == "function" then
			mods = m
			return m
		end
		return nil
	end
	local function look(m)
		local d = data()
		local saved = d and type(d.Workshop) == "table" and d.Workshop[m.Data.Id] or nil
		local ok, view = pcall(function()
			return m.Rules.View(m.Rules.Read(saved), {
				Now = m.Client.Now(),
				On = m.Client.IsOn(),
				UserId = LocalPlayer.UserId,
				Building = LocalPlayer:GetAttribute("WorkshopBuilding") or "Garage",
				Open = LocalPlayer:GetAttribute("WorkshopOpen") == true,
				Holding = false,
			})
		end)
		elevate()
		return ok and type(view) == "table" and view or nil
	end
	-- What to spend on next: the thing that pays for itself soonest, counting
	-- the wait until you can afford it.
	local function best(m, v)
		local R = m.Rules
		local rate = math.max(v.Rate, 1)
		local pick
		local function offer(kind, total, gain, extra)
			if gain <= 0 or total <= 0 or total == math.huge then
				return
			end
			local score = math.max(0, total - v.Cheer) / rate + total / gain
			if not pick or score < pick.score then
				pick = extra
				pick.kind, pick.total, pick.gain, pick.score = kind, total, gain, score
			end
		end
		for h, hall in ipairs(v.Halls) do
			if hall.Open then
				if hall.Lit and v.Crate == 0 and hall.Order.Cost then
					-- A new machine is cheap to take to level 10, where it doubles.
					offer("Order", math.max(hall.Order.Cost, 1) + R.MarkCost(h, 1), R.MachineRate(h, 10) * hall.Mult, { hall = h, cost = hall.Order.Cost, can = hall.Order.Can, name = hall.Machine })
				end
				for _, bay in ipairs(hall.Bays) do
					if bay.Level > 0 and bay.Next then
						offer("Level", bay.ToMark, (R.MachineRate(h, bay.Next) - bay.Rate) * hall.Mult, { bay = bay.Bay, level = bay.Level, cost = bay.Up.Can and 0 or R.LevelCost(h, bay.Level), can = bay.Up.Can, name = hall.Machine })
					end
				end
			end
		end
		local minutes, refill = v.Desk.Minutes, v.Desk.Refill / 60
		for index, item in ipairs(v.Board) do
			if item.State == "Buy" or item.State == "Short" then
				local def = m.Data.Board[index]
				local gain = 0
				if def.Runner and v.Halls[def.Runner] then
					gain = v.Halls[def.Runner].Rate
				elseif def.Refill then
					gain = rate * (minutes / (def.Refill / 60) - minutes / refill)
				elseif def.Minutes then
					gain = rate * (def.Minutes - minutes) / refill
				elseif def.Awake then
					-- Longer awake only helps while you're not playing.
					gain = rate * 0.1
				end
				offer("Hire", item.Price, gain, { id = item.Id, cost = item.Price, can = item.State == "Buy", name = item.Name })
			end
		end
		return pick
	end
	-- Stands you next to something in the workshop (the game checks 24 studs).
	local function stand(m, x, z)
		local root, humanoid, character = rootPart()
		local frame = m.Client.Frame()
		if not root or not character or typeof(frame) ~= "CFrame" then
			return false
		end
		local spawn = m.World.Spawn.At
		santa.lift = santa.lift or math.clamp(root.Position.Y - frame.Y - spawn[2], 2.5, 8)
		local spot = (frame * CFrame.new(x, spawn[2] + santa.lift, z)).Position
		if (root.Position - spot).Magnitude > 3 then
			character:PivotTo(CFrame.new(spot) * (root.CFrame - root.CFrame.Position))
			root.AssemblyLinearVelocity = Vector3.zero
			humanoid:MoveTo(spot)
			task.wait(0.5)
		end
		return true
	end
	local function ask(m, action, ...)
		local ok, reply, why = m.Client.Ask(action, ...)
		elevate()
		if not ok and reply == "Far" then
			task.wait(0.8)
			ok, reply, why = m.Client.Ask(action, ...)
			elevate()
		end
		task.wait(0.3)
		return ok == true, reply, why
	end
	local function toBay(m, bay)
		local place = m.World.Bays[bay]
		return place and stand(m, place.At[1] + place.Front[1] * 8, place.At[3])
	end
	-- One thing inside. Returns true when it did something, or the seconds until
	-- the next thing can be afforded.
	local function act(m, v)
		local World = m.World
		if v.Phase == "Live" and v.Crate ~= 0 then
			toBay(m, v.Crate)
			if ask(m, "Set", v.Crate) then
				santa.text = "Set down a " .. v.Halls[v.CrateHall].Machine
				return true
			end
			return nil
		end
		if v.Goal.Ready then
			local bell = World.Bells[v.Goal.K]
			stand(m, 0, bell[3] - 5)
			if ask(m, "Ring", v.Goal.K) then
				santa.rings += 1
				santa.text = string.format("Rang the %s bell: the prizes are on the way to your base", v.Goal.Name)
				noteActivity(santa.text)
				notify("Santa's Workshop", santa.text)
				return true
			end
		end
		if v.Phase == "Live" and v.Desk.Open and v.Desk.N > 0 then
			stand(m, World.Targets.Desk.At[1] + 9, World.Targets.Desk.At[3])
			-- The right gift is always the first on the letter's own list.
			local _, tags = m.Rules.Deck(LocalPlayer.UserId, v.Desk.Done)
			local at = type(tags) == "table" and table.find(tags, 1)
			if at and ask(m, "Answer", v.Desk.Done, at) then
				santa.letters += 1
				santa.text = "Read a lost letter"
				return true
			end
		end
		if v.SockReady then
			stand(m, 4, World.Targets.Sock.At[3] - 5)
			if ask(m, "Sock", v.SockReady) then
				santa.socks += 1
				santa.text = string.format("Opened stocking %d of %d", v.SockReady, #v.Socks)
				noteActivity(santa.text)
				return true
			end
		end
		if v.Phase ~= "Live" then
			return nil
		end
		local pick = best(m, v)
		if not pick then
			return nil
		end
		if not pick.can or v.Cheer < pick.cost then
			return math.max(0, pick.cost - v.Cheer) / math.max(v.Rate, 1) * 60
		end
		local ok = false
		if pick.kind == "Level" then
			toBay(m, pick.bay)
			ok = ask(m, "Level", pick.bay, pick.level)
			santa.text = "Levelled up a " .. pick.name
		elseif pick.kind == "Order" then
			local post = World.Posts[pick.hall]
			stand(m, post[1] - 4, post[3] + 5)
			ok = ask(m, "Order", pick.hall)
			santa.text = "Ordered a " .. pick.name
		else
			stand(m, World.Targets.Board.At[1] + 3, World.Targets.Board.At[3] - 5)
			ok = ask(m, "Hire", pick.id)
			santa.text = "Hired " .. pick.name
			if ok then
				noteActivity("Workshop: hired " .. pick.name)
			end
		end
		return ok and true or nil
	end
	-- The workshop's cards (a bell's prizes, "While you were gone") stay up until
	-- they're clicked, and the game won't let you in or out while one is there.
	-- At your base you get 6 seconds to read it, on a visit 2.
	local function closeNote(seconds)
		local gui = LocalPlayer:FindFirstChild("PlayerGui")
		local note = gui and gui:FindFirstChild("WorkshopNote")
		local go = note and note:FindFirstChild("Go", true)
		local shown = go ~= nil and go:IsA("GuiButton")
		local at = go
		while shown and at and at ~= gui do
			if (at:IsA("GuiObject") and not at.Visible) or (at:IsA("ScreenGui") and not at.Enabled) then
				shown = false
			end
			at = at.Parent
		end
		if not shown then
			santa.noteSince = nil
			return false
		end
		santa.noteSince = santa.noteSince or os.clock()
		if os.clock() - santa.noteSince > (seconds or 6) and typeof(getconnections) == "function" then
			santa.noteSince = nil
			for _, connection in ipairs(getconnections(go.Activated)) do
				pcall(connection.Fire, connection)
			end
			elevate()
		end
		return true
	end
	local function waitState(m, want, limit)
		local started = os.clock()
		while m.Client.State() ~= want and os.clock() - started < limit do
			pcall(closeNote, 2)
			task.wait(0.2)
		end
		elevate()
		return m.Client.State() == want
	end
	local function leave(m)
		for _ = 1, 3 do
			if m.Client.State() == "Out" then
				return true
			end
			waitState(m, "In", 8)
			-- A card has to go first.
			for _ = 1, 25 do
				local okNote, noteUp = pcall(closeNote, 2)
				if not (okNote and noteUp) then
					break
				end
				task.wait(0.2)
			end
			pcall(m.Client.Leave)
			if waitState(m, "Out", 12) then
				task.wait(0.5)
				return true
			end
		end
		return false
	end
	-- Is a trip worth it right now?
	local function worth(m, v)
		if v.Goal.Ready or v.SockReady then
			return true
		end
		if v.Phase ~= "Live" then
			return false
		end
		if v.Fresh or v.Crate ~= 0 or v.Awake.Asleep or (v.Desk.Open and v.Desk.N >= v.Desk.Hold) then
			return true
		end
		local pick = best(m, v)
		return pick ~= nil and v.Cheer >= pick.total
	end
	function santa.workshopStep()
		if STATE.autoWorkshop ~= true then
			return
		end
		local okNote, noteUp = pcall(closeNote)
		if (okNote and noteUp) or os.clock() < santa.workshopAt then
			return
		end
		santa.workshopAt = os.clock() + 20
		local m = load()
		if not m then
			santa.text = "The workshop isn't in this server"
			santa.workshopAt = os.clock() + 120
			return
		end
		if LocalPlayer:GetAttribute("WorkshopOpen") ~= true or m.Client.IsOn() ~= true then
			santa.text = "Opens after your first AI model"
			return
		end
		local v = look(m)
		if not v or (v.Phase ~= "Live" and v.Phase ~= "Claim") then
			santa.text = "The workshop is closed"
			santa.workshopAt = os.clock() + 300
			return
		end
		local inside = m.Client.State() == "In"
		if rig.busy or build.busy or not rootPart() or (not inside and not worth(m, v)) then
			return
		end
		rig.busy, build.busy = true, true
		local got = inside
		local ok, err = pcall(function()
			if not inside then
				local lot = myLot()
				if lot then
					pcall(emptyHands, lot)
				end
				m.Client.Enter("Door")
				if not waitState(m, "In", 20) then
					santa.text = "Couldn't get into the workshop, trying again soon"
					return
				end
				got = true
				santa.visits += 1
			end
			-- The first hall starts from nothing, so it's worth staying a bit.
			local limit = v.Goal.K <= 1 and 240 or 100
			local started, misses = os.clock(), 0
			while running() and STATE.autoWorkshop == true and os.clock() - started < limit and m.Client.State() == "In" do
				pcall(closeNote, 2)
				local now = look(m)
				local did = now and act(m, now)
				if did == true then
					misses = 0
				elseif type(did) == "number" then
					if did > 20 then
						break
					end
					task.wait(math.clamp(did, 0.5, 5))
				else
					misses += 1
					if misses >= 3 then
						break
					end
					task.wait(1)
				end
			end
		end)
		pcall(leave, m)
		rig.busy, build.busy = false, false
		v = look(m) or v
		santa.workshopAt = os.clock() + (not got and 60 or v.Goal.K <= 1 and 150 or 420)
		if not ok then
			error(err, 0)
		end
	end

	-- Santa's shop: he stops by for 5 minutes out of every 10.
	function santa.shopStep()
		if (STATE.autoStocking ~= true and STATE.autoSantaShop ~= true) or os.clock() < santa.shopAt then
			return
		end
		santa.shopAt = os.clock() + 15
		local rules = ReplicatedStorage.Shared.Core:FindFirstChild("Santa")
		local spots = ReplicatedStorage.Shared:FindFirstChild("SantaSpots")
		rules, spots = rules and STATE.load(rules), spots and STATE.load(spots)
		local d = data()
		if not rules or not spots or not d or type(rules.Visit) ~= "function" then
			santa.shopText = "Santa isn't in this server"
			santa.shopAt = os.clock() + 300
			return
		end
		local now = Workspace:GetServerTimeNow()
		local phase, visit = rules.Phase(now, true), rules.Visit(now)
		if phase == "After" or phase == "Before" or not visit then
			santa.shopText = "Santa has gone home"
			santa.shopAt = os.clock() + 300
			return
		end
		if LocalPlayer:GetAttribute("SantaReady") ~= true then
			santa.shopText = "Opens after your first AI model"
			return
		end
		local _, leaves, nextAt = rules.Times(visit)
		if phase ~= "Here" or leaves - now < 15 then
			santa.shopText = string.format("Santa is back in %d min", math.ceil(math.max(0, nextAt - now) / 60))
			return
		end
		local building = LocalPlayer:GetAttribute("SantaBuilding") or "Garage"
		local saved = type(d.Santa) == "table" and d.Santa or {}
		local got = saved.Visit == visit and type(saved.Got) == "table" and saved.Got or {}
		local wantGift = STATE.autoStocking == true and (tonumber(got.Stocking) or 0) < 1
		local cash = tonumber(d.Economy and d.Economy.Cash) or 0
		local income = tonumber(LocalPlayer:GetAttribute("IncomePerMin")) or 0
		local wantPart = false
		if STATE.autoSantaShop == true then
			for _, slot in ipairs(rules.Stock(visit, building)) do
				-- One of each to keep, and only when it's small change to you.
				if slot.Exclusive == true and (tonumber(type(saved.Life) == "table" and saved.Life[slot.Key]) or 0) < 1 and (slot.Minutes or 0) * income * 20 <= cash then
					wantPart = true
				end
			end
		end
		if (santa.skipped[visit] or 0) >= 3 or not (wantGift or wantPart) then
			santa.shopText = string.format("Done for this visit. Santa is back in %d min", math.ceil((nextAt - now) / 60))
			return
		end
		if rig.busy or build.busy or not rootPart() then
			return
		end
		local at = spots.At(rules.SiteOf(building))
		local root, humanoid, character = rootPart()
		if typeof(at) ~= "Vector3" then
			santa.shopText = "Can't see Santa from here"
			santa.skipped[visit] = (santa.skipped[visit] or 0) + 1
			return
		end
		rig.busy, build.busy = true, true
		local back = root.CFrame
		local ok, err = pcall(function()
			local lot = myLot()
			if lot then
				pcall(emptyHands, lot)
			end
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { character }
			params.RespectCanCollide = true
			local spot
			for turn = 0, 15 do
				local angle = turn * math.pi / 8
				local point = at + Vector3.new(math.cos(angle), 0, math.sin(angle)) * 10
				local hit = Workspace:Raycast(point + Vector3.new(0, 10, 0), Vector3.new(0, -20, 0), params)
				if hit and hit.Normal.Y > 0.7 and math.abs(hit.Position.Y - at.Y) < 4 then
					spot = hit.Position + Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)
					break
				end
			end
			spot = spot or at + Vector3.new(8, 4, 0)
			character:PivotTo(CFrame.new(spot) * (root.CFrame - root.CFrame.Position))
			root.AssemblyLinearVelocity = Vector3.zero
			humanoid:MoveTo(spot)
			task.wait(1.5)
			local opened, shop, whyNot
			for try = 1, 4 do
				opened, shop, whyNot = invoke("SantaIntent", "Open")
				if opened == true or shop ~= "Far" then
					break
				end
				-- The server can still see you at your base: take a real step.
				humanoid:MoveTo(root.Position + Vector3.new(try % 2 == 1 and 1.5 or -1.5, 0, 0))
				task.wait(0.8)
			end
			if opened ~= true or type(shop) ~= "table" or type(shop.Slots) ~= "table" then
				santa.shopText = "Santa: " .. tostring(whyNot or shop)
				santa.skipped[visit] = (santa.skipped[visit] or 0) + 1
				return
			end
			local failed = false
			for _, slot in ipairs(shop.Slots) do
				local gift = slot.Kind == "Gift" and wantGift
				local part = slot.Exclusive == true and STATE.autoSantaShop == true and (tonumber(slot.Owned) or 0) < 1 and (tonumber(slot.Price) or math.huge) * 20 <= cash
				if slot.Can and (gift or part) then
					local took, code, why
					for _ = 1, 4 do
						took, code, why = invoke("SantaIntent", "Buy", shop.Visit, slot.Index, slot.Key, slot.Price)
						if took == true or code ~= "Far" then
							break
						end
						task.wait(1)
					end
					if took == true then
						if gift then
							santa.stockings += 1
							santa.shopText = string.format("Took Santa's stocking: $%s", shortNumber(tonumber(slot.Amount) or 0))
						else
							santa.shopText = string.format("Bought %s from Santa ($%s)", tostring(slot.Name), shortNumber(tonumber(slot.Price) or 0))
						end
						noteActivity(santa.shopText)
					else
						failed = true
						santa.shopText = "Santa: " .. tostring(why or code)
					end
					task.wait(0.4)
				end
			end
			if failed then
				santa.skipped[visit] = (santa.skipped[visit] or 0) + 1
			end
		end)
		local rootNow, _, characterNow = rootPart()
		if rootNow and characterNow then
			characterNow:PivotTo(back)
			rootNow.AssemblyLinearVelocity = Vector3.zero
		end
		task.wait(0.4)
		rig.busy, build.busy = false, false
		if not ok then
			error(err, 0)
		end
	end
	function santa.summary()
		local rows = {}
		local m = load()
		local v = m and look(m)
		if v and (v.Phase == "Live" or v.Phase == "Claim") then
			if v.Done then
				rows[1] = "All 4 bells rung. Merry Christmas!"
			else
				rows[1] = string.format("%s: %s of %s gifts for bell %d of 4", v.Goal.Name, shortNumber(v.Goal.Have), shortNumber(v.Goal.Need), v.Goal.K)
			end
			rows[2] = string.format("+%s gifts a minute · %s Cheer · closes in %d days", shortNumber(v.Rate), shortNumber(v.Cheer), math.floor(v.Left / 86400))
		else
			rows[1] = "The workshop is closed"
		end
		if santa.text ~= "" then
			rows[#rows + 1] = santa.text
		end
		return table.concat(rows, "\n")
	end
end

-- Season, rocket and Santa: they all walk about, so they take turns with the builders.
task.spawn(function()
	elevate()
	task.wait(8)
	while running() do
		local ok, err = pcall(STATE.season.step)
		if not ok then
			STATE.lastError = tostring(err)
			rig.busy, build.busy = false, false
		end
		elevate()
		for _, step in ipairs({ STATE.rocket.step, STATE.santa.shopStep, STATE.santa.workshopStep }) do
			ok, err = pcall(step)
			if not ok then
				STATE.lastError = tostring(err)
				rig.busy, build.busy = false, false
			end
			elevate()
		end
		task.wait(2)
	end
end)

-- Recommended settings = this hub's own defaults, saved before your settings
-- load. Your sell/keep, walk speed and look settings are never part of it.
do
	local personal = { walkSpeed = true, streamerMode = true, hideOnStart = true, notifications = true, fpsBoost = true, disable3d = true, showFps = true, admin = true, autoDecor = true }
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
-- A first run used to force every feature off and hide the menu, so the hub
-- looked like it never started. Defaults stay on. A save that is still that
-- forced-off file gets the recommended features back and the menu opens.
local FRESH_KEEP_ON = { notifications = true, hideOnStart = true }
local FRESH_DEFAULTS = {}
for flag, key in pairs(FLAG_KEYS) do
	if type(STATE[key]) == "boolean" and FRESH_DEFAULTS[key] == nil then
		FRESH_DEFAULTS[key] = STATE[key]
	end
end
STATE.recommendedDefaults = FRESH_DEFAULTS
local function freshIsFile(path)
	if typeof(isfile) ~= "function" then
		return false
	end
	local ok, exists = pcall(isfile, path)
	return ok and exists == true
end
local function readFreshSave()
	if typeof(readfile) ~= "function" or not freshIsFile(CONFIG_PATH) then
		return nil
	end
	local ok, data = pcall(function()
		return game:GetService("HttpService"):JSONDecode(readfile(CONFIG_PATH))
	end)
	return ok and type(data) == "table" and data or nil
end
local function savedIsForcedOff(saved)
	if type(saved) ~= "table" then
		return false
	end
	for flag, key in pairs(FLAG_KEYS) do
		if saved[flag] ~= (FRESH_KEEP_ON[key] == true) then
			return false
		end
	end
	return true
end
local freshMark = CONFIG_PATH .. ".chosen"
local freshHadMark = freshIsFile(freshMark)
local freshSaved = readFreshSave()
loadSaved()
if savedIsForcedOff(freshSaved) or (not freshHadMark and freshSaved == nil) then
	for key, value in pairs(STATE.recommended or {}) do
		STATE[key] = value
	end
	STATE.hideOnStart = false
	pcall(saveConfig)
	if typeof(writefile) == "function" then
		pcall(writefile, freshMark, "1")
	end
end
STATE.version = "1.7.2"

if running() then
	elevate()
	pcall(freeLook)
	local ok, err = xpcall(installHub, debug.traceback)
	if not ok then
		warn("[Zinoos hub] " .. tostring(err))
	end
end


-- Training, glitches, the daily crate and codes.
task.spawn(function()
	elevate()
	task.wait(2)
	while running() do
		for _, step in ipairs({ stepGlitches, STATE.watchRun, STATE.stepPrize, stepTrain, stepDaily, stepCodes, stepContracts }) do
			local ok, err = pcall(step)
			if not ok then
				STATE.lastError = tostring(err)
			end
			elevate()
		end
		local anyOn = STATE.autoTrain == true or STATE.autoFixGlitches == true or STATE.autoDaily == true or STATE.autoCodes == true or STATE.autoContracts == true or STATE.autoSeason == true or STATE.autoRocket == true or STATE.autoRig == true or STATE.autoBuild == true or STATE.autoMove == true or STATE.autoDecor == true or STATE.autoWorkshop == true or STATE.autoStocking == true or STATE.autoSantaShop == true
		STATE.status = anyOn and "Running" or "Idle (turn features on)"
		-- Never say "Running" while nothing can work.
		if data() == nil then
			STATE.noData = STATE.noData or os.clock()
			if os.clock() - STATE.noData > 12 then
				STATE.status = "Your executor can't read this game's data, so nothing can run"
			end
		elseif next(partById) == nil or not Balancing.Training then
			STATE.status = "Your executor can't read this game's parts list, so it can't build or train"
		else
			STATE.noData = nil
		end
		task.wait(0.5)
	end
end)

-- PC upgrades walk and wait for deliveries, so they get their own loop.
task.spawn(function()
	elevate()
	task.wait(5)
	while running() do
		local ok, err = pcall(stepRig)
		if not ok then
			rig.busy = false
			build.busy = false
			STATE.lastError = tostring(err)
		end
		elevate()
		ok, err = pcall(STATE.decor.step)
		if not ok then
			STATE.lastError = tostring(err)
		end
		elevate()
		task.wait(2)
	end
end)

task.spawn(function()
	elevate()
	while running() do
		pcall(hidePausePopup)
		task.wait(1)
	end
end)

-- Lag fix. A lead pulled out of a box stays tied to that box in the game's own
-- cable script. When the box or the lead is gone the script never forgets it,
-- and every frame it searches the whole building for each dead lead's box. A
-- few hundred of those take the game down to 4 fps, so forget them for it.
STATE.lag = { cleared = 0 }
function STATE.clearDeadLeads()
	local lag = STATE.lag
	local read = debug.getupvalues or getupvalues
	if not lag.cords and type(read) == "function" then
		local script = LocalPlayer.PlayerScripts.Client.Init.Power.CableController
		for _, fn in pairs(require(script)) do
			for _, value in pairs(type(fn) == "function" and read(fn) or {}) do
				if type(value) == "table" and type(rawget(value, "Trailing")) == "table" and type(rawget(value, "Ropes")) == "table" then
					lag.cords = value
				end
			end
			if lag.cords then
				break
			end
		end
		elevate()
	end
	local trailing = lag.cords and lag.cords.Trailing
	if type(trailing) ~= "table" then
		return 0
	end
	-- Only what was already gone last time: a new lead can take a moment.
	local gone, count = {}, 0
	for item in pairs(trailing) do
		local model = type(item) == "table" and item.Model
		if typeof(model) == "Instance" and not model:IsDescendantOf(Workspace) then
			gone[item] = true
		end
	end
	for item in pairs(gone) do
		if lag.gone and lag.gone[item] then
			trailing[item] = nil
			gone[item] = nil
			count += 1
		end
	end
	lag.gone = gone
	lag.cleared += count
	return count
end
task.spawn(function()
	elevate()
	task.wait(3)
	while running() do
		pcall(STATE.clearDeadLeads)
		task.wait(5)
	end
end)

pcall(STATE.apply3d)
pcall(STATE.applyFpsBoost)

task.spawn(function()
	while running() do
		task.wait(90)
		pulseAntiAfk()
	end
end)
end
boot()
