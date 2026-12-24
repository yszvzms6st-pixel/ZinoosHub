-- Zinoos hub for Throw An Egg Into Space.
-- Same WindUI window as the other Zinoos games. It tosses your egg with a PERFECT
-- every time (through the game's own meter), lifts on your bench for Strength,
-- plays Admin Abuse and Blizzards, buys bench bars and pen slots, puts your best
-- pets in the pen, sells junk when the bag fills and claims the free rewards.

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

if game.GameId ~= 10775691788 then
	warn("[Zinoos hub] This only runs in Throw An Egg Into Space")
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
if typeof(genv.ZinoosEggStop) == "function" then
	pcall(genv.ZinoosEggStop)
	elevate()
end
genv.ZinoosEggGen = (typeof(genv.ZinoosEggGen) == "number" and genv.ZinoosEggGen or 0) + 1
local token = genv.ZinoosEggGen
local function running()
	return genv.ZinoosEggGen == token
end

local STATE = {
	_gen = token,
	autoToss = true,
	perfectToss = true,
	skipReveal = true,
	luckyMode = "Admin Abuse",
	hitPresents = true,
	autoBench = true,
	hitBubbles = true,
	showTimer = true,
	cycle = true,
	leaderboardMode = false,
	boardTarget = "Highest Throw",
	benchMinutes = 5,
	tossMinutes = 2,
	playAbuse = true,
	blizzardToss = true,
	meteorToss = true,
	autoUpgradeBench = true,
	autoUnlockSlots = true,
	autoEquipBest = true,
	autoEquipTrail = true,
	autoBuyTrail = true,
	autoPresentShop = true,
	sellMode = "Junk only",
	autoClaim = true,
	autoHatch = true,
	autoCodes = true,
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
	mode = "idle",
}
genv.ZinoosEggState = STATE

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
	if genv.ZinoosEggGen == token then
		genv.ZinoosEggGen = token + 1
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
genv.ZinoosEggStop = shutdownHub
local function unloadHub()
	shutdownHub()
end

local CONFIG_PATH = "Rayfield/Configurations/ZinoosHub/ThrowAnEgg_" .. tostring(LocalPlayer.UserId) .. ".rfld"

local FLAG_KEYS = {
	AutoToss = "autoToss",
	PerfectToss = "perfectToss",
	SkipReveal = "skipReveal",
	HitPresents = "hitPresents",
	AutoBench = "autoBench",
	HitBubbles = "hitBubbles",
	ShowTimer = "showTimer",
	Cycle = "cycle",
	LeaderboardMode = "leaderboardMode",
	PlayAbuse = "playAbuse",
	BlizzardToss = "blizzardToss",
	MeteorToss = "meteorToss",
	AutoUpgradeBench = "autoUpgradeBench",
	AutoUnlockSlots = "autoUnlockSlots",
	AutoEquipBest = "autoEquipBest",
	AutoEquipTrail = "autoEquipTrail",
	AutoBuyTrail = "autoBuyTrail",
	AutoPresentShop = "autoPresentShop",
	AutoClaim = "autoClaim",
	AutoHatch = "autoHatch",
	AutoCodes = "autoCodes",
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

local LUCKY_OPTIONS = { "Admin Abuse", "Always", "Off" }
local SELL_OPTIONS = { "Junk only", "All but the best", "Off" }
local MINUTE_OPTIONS = { "1", "2", "3", "5", "10", "15", "30" }
local SPEED_OPTIONS = { "16", "24", "32", "50", "75", "100" }
local KEY_OPTIONS = { "RightControl", "RightShift", "LeftAlt", "Insert", "End", "Home" }
local BOARD_OPTIONS = { "Highest Throw", "Cash Per Second", "Luckiest Catch" }
local CHOICES = {
	LuckyMode = { key = "luckyMode", options = LUCKY_OPTIONS },
	BoardTarget = { key = "boardTarget", options = BOARD_OPTIONS },
	SellMode = { key = "sellMode", options = SELL_OPTIONS },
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
	if type(saved.BenchMinutes) == "number" then
		STATE.benchMinutes = math.clamp(saved.BenchMinutes, 1, 60)
	end
	if type(saved.TossMinutes) == "number" then
		STATE.tossMinutes = math.clamp(saved.TossMinutes, 1, 60)
	end
	if type(saved.CodesUsed) == "table" then
		STATE.codesUsed = saved.CodesUsed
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
		BenchMinutes = STATE.benchMinutes,
		TossMinutes = STATE.tossMinutes,
		CodesUsed = STATE.codesUsed or {},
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

local stats = { tosses = 0, perfects = 0, lucky = 0, skips = 0, bubbles = 0, presents = 0, benchSeconds = 0, strengthGained = 0, bars = 0, slots = 0, equips = 0, trails = 0, trailsBought = 0, boxes = 0, presentBuys = 0, sold = 0, soldCash = 0, claimed = 0, hatched = 0, best = 0, abuseTosses = 0 }
STATE.stats = stats
STATE.activity = {}

-- Leaderboard Mode: plays to climb one of the game's 3 boards.
local function boardOn(target)
	return STATE.leaderboardMode == true and (target == nil or STATE.boardTarget == target)
end
local function wantPerfect()
	return STATE.perfectToss == true or boardOn()
end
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

-- Game modules. The game keeps your save in TossClient.State.data (the server
-- sends it on the Data remote) and sends every action on the Act remote.
local Shared = ReplicatedStorage:WaitForChild("Shared", 30)
local PlayerScripts = LocalPlayer:WaitForChild("PlayerScripts", 30)
local TossClient = PlayerScripts and PlayerScripts:WaitForChild("TossClient", 30)
local function gameModule(parent, name)
	if not parent then
		return nil
	end
	local ok, result = pcall(function()
		return require(parent:WaitForChild(name, 20))
	end)
	elevate()
	return ok and result or nil
end
local Net = gameModule(Shared, "Net")
local Config = gameModule(Shared, "Config")
local Abuse = gameModule(Shared, "Abuse")
local Quests = gameModule(Shared, "Quests")
local SellPlan = gameModule(Shared, "SellPlan")
local GameState = gameModule(TossClient, "State")
local Toss = gameModule(TossClient, "Toss")
local ThrowMeter = gameModule(TossClient, "ThrowMeter")
elevate()

local function data()
	local d = GameState and GameState.data
	return type(d) == "table" and d or nil
end

local function act(...)
	if not running() or not (Net and Net.Act) then
		return false
	end
	local packed = table.pack(...)
	local ok = pcall(function()
		Net.Act:FireServer(table.unpack(packed, 1, packed.n))
	end)
	elevate()
	return ok
end

local function cash()
	local d = data()
	return d and tonumber(d.Cash) or 0
end

local function strength()
	return tonumber(attr("Strength")) or 0
end

local function benching()
	return attr("Benching") == true
end

local function tossInProgress()
	return GameState ~= nil and GameState.run ~= nil
end

local function waitFor(check, timeout)
	local started = os.clock()
	while running() and os.clock() - started < timeout do
		if check() then
			return true
		end
		task.wait(0.1)
	end
	return check()
end

-- Admin Abuse ----------------------------------------------------------------
-- The game runs Admin Abuse from workspace attributes: Abuse<Kind> is the
-- multiplier and Abuse<Kind>Ends the server time it stops. Kinds: Luck, Cash,
-- Lift (Strength) and the modes Triple (Triple Toss), Super (100x Luck Tosses)
-- and Presents (2x Presents). AbuseCount is the countdown sign (Admin Abuse in,
-- Update in, The Blizzard in).

local function abuseOn(key)
	if not Abuse then
		return false
	end
	local ok, on = pcall(Abuse.on, key)
	return ok and on == true
end

local function abuseList()
	local list = {}
	if not Abuse then
		return list
	end
	local function add(key)
		local okMult, mult = pcall(Abuse.mult, key)
		if okMult and type(mult) == "number" and mult > 1 then
			local okLeft, left = pcall(Abuse.left, key)
			table.insert(list, {
				key = key,
				name = Abuse.NAMES and Abuse.NAMES[key] or key,
				mult = mult,
				left = okLeft and left or 0,
			})
		end
	end
	for _, key in ipairs(Abuse.KINDS or {}) do
		add(key)
	end
	for _, key in ipairs(Abuse.MODES or {}) do
		add(key)
	end
	return list
end
STATE.abuseList = abuseList

local function abuseText()
	local list = abuseList()
	if #list > 0 then
		local parts = {}
		for _, item in ipairs(list) do
			local name = tostring(item.name)
			if item.key == "Luck" or item.key == "Cash" or item.key == "Lift" then
				name = "x" .. tostring(item.mult) .. " " .. name
			end
			table.insert(parts, name .. " (" .. clockText(item.left) .. ")")
		end
		return "ADMIN ABUSE ON: " .. table.concat(parts, ", ")
	end
	if Abuse then
		local ok, name, seconds = pcall(Abuse.count)
		if ok and type(name) == "string" then
			return name .. " " .. clockText(seconds)
		end
	end
	return "No Admin Abuse right now"
end
STATE.abuseText = abuseText

-- Blizzard: a 5 minute storm, every hour while Meteor Showers are on (every 30
-- minutes before that); tosses in a storm can
-- give Frozen pets (x2).
local function blizzard()
	if not Config or type(Config.blizzardStorm) ~= "function" then
		return nil, 0
	end
	local ok, storm, left = pcall(Config.blizzardStorm)
	if not ok or storm == nil then
		return nil, 0
	end
	return storm == true, tonumber(left) or 0
end

local function blizzardText()
	local storm, left = blizzard()
	if storm == nil then
		return "No Blizzard event"
	end
	if storm then
		return "BLIZZARD NOW (" .. clockText(left) .. " left)"
	end
	return "Next Blizzard in " .. clockText(left)
end
STATE.blizzardText = blizzardText

-- Meteor Shower (20 Dec update): every 15 minutes for 5 minutes (skipped on the
-- hour). Each toss in it has a 25% chance of a Meteor pet (x1.5 cash). Your own
-- shower (player attr MeteorUntil) counts too: Config.meteorShower covers both.
local function meteor()
	if not Config or type(Config.meteorShower) ~= "function" then
		return nil, 0
	end
	local ok, shower, left = pcall(Config.meteorShower)
	if not ok or shower == nil then
		return nil, 0
	end
	return shower == true, tonumber(left) or 0
end

local function meteorText()
	local shower, left = meteor()
	if shower == nil then
		return "No Meteor Shower event"
	end
	if shower then
		return "METEOR SHOWER NOW (" .. clockText(left) .. " left)"
	end
	return "Next Meteor Shower in " .. clockText(left)
end
STATE.meteorText = meteorText

-- Tossing --------------------------------------------------------------------
-- The hub uses the game's own toss: Toss.begin() opens the meter and the game's
-- ThrowMeter stops itself at the top when State.autoPerfect is on (a switch the
-- game has for its testers). The time sent to the server is the real time the
-- meter ran, so it is a genuine PERFECT, the same as a perfect tap.

local toss = { fails = 0, pauseUntil = 0, lastBest = 0 }
-- The game's "tap to skip" after the egg lands (SkipReveal.skip only works once
-- the game shows the hint: 0.6 s after landing, never for a new pet).
toss.skipper = gameModule(TossClient, "SkipReveal")

-- The open meter. ThrowMeter keeps it in a local that lock() reads, so it is one
-- of lock()'s upvalues. Its stopNow() is the same as the player's tap.
function toss.meterView()
	if not ThrowMeter or type(ThrowMeter.lock) ~= "function" then
		return nil
	end
	local getup = (debug and debug.getupvalue) or getupvalue
	if type(getup) ~= "function" then
		return nil
	end
	for i = 1, 6 do
		local ok, v = pcall(getup, ThrowMeter.lock, i)
		if not ok then
			break
		end
		if type(v) == "table" and type(v.stopNow) == "function" then
			return v
		end
	end
	return nil
end

-- A locked meter (Lucky Toss) waits for a tap, and so does any meter when
-- Perfect Toss is off: tap it for the player.
function toss.tapMeter(openedAt)
	local run = GameState.run
	if not run or run.state ~= "meter" then
		return
	end
	local view = toss.meterView()
	if not view then
		return
	end
	if view.locked or (not wantPerfect() and os.clock() - openedAt >= 0.9) then
		pcall(view.stopNow)
	end
end

local function bagFull()
	local d = data()
	if not d or not Config or type(Config.bagFull) ~= "function" then
		return false
	end
	local ok, full = pcall(Config.bagFull, d)
	return ok and full == true
end

local function bagCount()
	local d = data()
	local count = 0
	for _, item in ipairs(d and d.Bag or {}) do
		if type(item) == "table" and item.t == "pet" then
			count += 1
		end
	end
	local cap = 0
	if d and Config and type(Config.bagCap) == "function" then
		local ok, value = pcall(Config.bagCap, d)
		cap = ok and tonumber(value) or 0
	end
	return count, cap
end

local function wantLucky()
	local d = data()
	if not d or (tonumber(d.LuckyThrows) or 0) <= 0 then
		return false
	end
	if STATE.luckyMode == "Always" then
		return true
	end
	if STATE.luckyMode == "Admin Abuse" then
		return abuseOn("Super") or abuseOn("Luck")
	end
	return false
end

-- The server only lets you lift while you stand at your own bench (the Curl in
-- your plot), so Auto Lift did nothing when you were somewhere else.
local function myPlot()
	local map = workspace:FindFirstChild("Map")
	local plots = map and map:FindFirstChild("Plots")
	if not plots then
		return nil
	end
	for _, plot in ipairs(plots:GetChildren()) do
		if plot:GetAttribute("Owner") == LocalPlayer.UserId then
			return plot
		end
	end
	return nil
end
local function ownBench()
	local plot = myPlot()
	return plot and plot:FindFirstChild("Curl")
end
local function goToBench()
	local bench = ownBench()
	local character = LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not (bench and root) then
		return
	end
	local ok, pivot = pcall(bench.GetPivot, bench)
	if ok and (pivot.Position - root.Position).Magnitude > 15 then
		pcall(character.PivotTo, character, CFrame.new(pivot.Position + Vector3.new(0, 3, 0)))
		task.wait(0.5)
	end
end

local function setBench(on)
	if benching() == on then
		return true
	end
	if on then
		goToBench()
	end
	act("bench", on)
	return waitFor(function()
		return benching() == on
	end, 3)
end

-- 2x bubbles: while you lift, the game pops a bubble every 4-6 s (the server
-- sets the CurlBubble attribute). Tapping it within 4 s gives x2 Strength for
-- 1.5 s. The hub taps it like a player would, a moment after it shows up.
do
	local rng = Random.new()
	local function tryBubble()
		local id = tonumber(attr("CurlBubble")) or 0
		if id == 0 or STATE.hitBubbles ~= true or not benching() then
			return
		end
		task.delay(rng:NextNumber(0.25, 0.65), function()
			if not running() or STATE.hitBubbles ~= true or not benching() then
				return
			end
			if (tonumber(attr("CurlBubble")) or 0) ~= id then
				return
			end
			if act("curlBoost", id) then
				stats.bubbles += 1
			end
		end)
	end
	trackConnection(LocalPlayer:GetAttributeChangedSignal("CurlBubble"):Connect(tryBubble))
	STATE.tryBubble = tryBubble
end

local function tossOnce()
	local d = data()
	if not d or not Toss or not GameState then
		STATE.detail = "Waiting for the game to load"
		return false
	end
	if tossInProgress() then
		return false
	end
	if benching() and not setBench(false) then
		STATE.detail = "Could not get off the bench"
		return false
	end
	local okStart, canStart = pcall(Toss.canStart)
	elevate()
	if not okStart or not canStart then
		STATE.detail = "The game isn't ready to toss yet"
		return false
	end
	GameState.autoPerfect = wantPerfect() or nil
	local before = tonumber(d.Tosses) or 0
	local bestBefore = tonumber(d.Best) or 0
	local okBegin, began = pcall(Toss.begin)
	elevate()
	if not okBegin or not began then
		toss.fails += 1
		STATE.detail = "Toss didn't start" .. (okBegin and "" or (": " .. tostring(began)))
		return false
	end
	-- Lucky toss: the same as pressing the LUCKY button on the meter.
	local usedLucky = false
	if wantLucky() then
		task.wait(0.15)
		local run = GameState.run
		if run and run.state == "meter" and (tonumber(d.LuckyThrows) or 0) > 0 then
			run.lucky = true
			if ThrowMeter and type(ThrowMeter.lock) == "function" then
				pcall(ThrowMeter.lock)
				elevate()
			end
			usedLucky = true
		end
	end
	local skipped = false
	local openedAt = os.clock()
	waitFor(function()
		if GameState.run == nil then
			return true
		end
		toss.tapMeter(openedAt)
		if not skipped and STATE.skipReveal == true and toss.skipper and type(toss.skipper.skip) == "function" then
			local okSkip, did = pcall(toss.skipper.skip)
			elevate()
			if okSkip and did == true then
				skipped = true
				stats.skips += 1
			end
		end
		return false
	end, 45)
	local now = data() or d
	if (tonumber(now.Tosses) or 0) > before then
		toss.fails = 0
		stats.tosses += 1
		if wantPerfect() then
			stats.perfects += 1
		end
		if usedLucky then
			stats.lucky += 1
			noteActivity("Used a Lucky Toss")
		end
		if #abuseList() > 0 then
			stats.abuseTosses += 1
		end
		if (tonumber(now.Best) or 0) > bestBefore and bestBefore > 0 then
			noteActivity("New best height: " .. shortNumber(now.Best))
		end
		return true
	end
	toss.fails += 1
	return false
end
STATE.tossOnce = tossOnce

-- x2 Luck presents: while the egg flies the game pops up about 6 presents
-- (PlayerGui.TossPresents.Present1..N); each tap doubles the toss's luck up to
-- the game's cap. The game builds these frames ahead of time and reuses them, so
-- only a visible frame named Present<number> is a present you can tap. The hub
-- taps each one a moment after it shows, through the game's own tap handler
-- (Button.InputBegan), or with the same "present" call if the executor can't.
do
	local rng = Random.new()
	local tapped = setmetatable({}, { __mode = "k" })
	local tossId = nil
	if Net and Net.Note then
		trackConnection(Net.Note.OnClientEvent:Connect(function(kind, info)
			if kind == "tossed" and type(info) == "table" then
				tossId = info.id
			end
		end))
	end
	local function tap(frame, button, name)
		local function open()
			return frame.Parent ~= nil and frame.Visible and frame.Name == name
		end
		if not running() or STATE.hitPresents ~= true or not open() then
			return
		end
		if typeof(getconnections) == "function" then
			local middle = frame.AbsolutePosition + frame.AbsoluteSize / 2
			local press = {
				UserInputType = Enum.UserInputType.MouseButton1,
				UserInputState = Enum.UserInputState.Begin,
				Position = Vector3.new(middle.X, middle.Y, 0),
			}
			pcall(function()
				for _, connection in ipairs(getconnections(button.InputBegan)) do
					connection:Fire(press)
				end
				for _, connection in ipairs(getconnections(button.MouseButton1Down)) do
					connection:Fire()
				end
			end)
			elevate()
			-- A tapped present hides itself within 0.1 s.
			task.wait(0.15)
		end
		local done = not open()
		if not done then
			local index = tonumber(string.match(name, "%d+"))
			if tossId ~= nil and index then
				done = act("present", tossId, index)
			end
		end
		if done then
			stats.presents += 1
		end
	end
	task.spawn(function()
		local gui = LocalPlayer:WaitForChild("PlayerGui"):WaitForChild("TossPresents", 60)
		while running() and gui do
			for _, frame in ipairs(gui:GetChildren()) do
				if frame:IsA("GuiObject") and string.match(frame.Name, "^Present%d+$") then
					if not frame.Visible then
						tapped[frame] = nil
					elseif STATE.hitPresents == true and tapped[frame] ~= frame.Name and tossInProgress() then
						local button = frame:FindFirstChild("Button", true)
						if button and button:IsA("GuiButton") then
							tapped[frame] = frame.Name
							task.delay(rng:NextNumber(0.3, 0.7), tap, frame, button, frame.Name)
						end
					end
				end
			end
			task.wait(0.1)
		end
	end)
end

-- Selling: only when the bag is full. "Junk only" keeps every pet the game
-- calls special (mutations, HUGE/COLOSSAL/giants, rare 1-in-25+ pets) on top of
-- what the game always keeps (favourites, your pen, your best pets, paid-egg
-- pets). "All but the best" is the game's own Sell button.
local function sellPlan()
	local d = data()
	if not d or not SellPlan or type(SellPlan.make) ~= "function" then
		return nil
	end
	local ok, plan = pcall(SellPlan.make, d)
	elevate()
	if not ok or type(plan) ~= "table" then
		return nil
	end
	-- Loose junk: once nearly every pet counts as special (late game: Gold/Diamond/
	-- Frozen mutations everywhere and every pet is 1 in 50+), keep only HUGE /
	-- COLOSSAL / giants and mutations x3 and up (Diamond, Frozen Gold, Rainbow,
	-- Dark Matter...). Otherwise a full bag would stop tossing for good.
	local function keeper(it)
		local mut = tonumber(it.m) or 0
		if mut > 0 then
			local def = type(Config.Mutations) == "table" and Config.Mutations[mut]
			if type(def) ~= "table" or (tonumber(def.mult) or 99) >= 3 then
				return true
			end
		end
		local w = tonumber(it.w) or 0
		if w > 0 then
			local okClass, class = pcall(Config.weightClass, w)
			if not okClass or (class and (class.name == "HUGE" or class.name == "COLOSSAL")) then
				return true
			end
			local okGiant, giant = pcall(Config.giantClass, w)
			if not okGiant or giant ~= nil then
				return true
			end
		end
		return false
	end
	local function collect(loose)
		local ids, total = {}, 0
		for _, pet in ipairs(plan.pets or {}) do
			if not pet.keep and not pet.line and type(pet.it) == "table" and type(pet.it.id) == "number" then
				local special = false
				if STATE.sellMode ~= "All but the best" then
					if loose then
						special = keeper(pet.it)
					else
						local okSpecial, isSpecial = pcall(SellPlan.special, pet.it)
						special = not okSpecial or isSpecial == true
					end
				end
				if not special then
					table.insert(ids, pet.it.id)
					total += tonumber(pet.price) or 0
				end
			end
		end
		return ids, total
	end
	local ids, total = collect(false)
	-- A toss can bring back 3 pets, so selling one or two from a full bag isn't
	-- enough: make room for at least MAKE_ROOM.
	local MAKE_ROOM = 30
	local loose = false
	if #ids < MAKE_ROOM and STATE.sellMode ~= "All but the best" and bagFull() then
		local looseIds, looseTotal = collect(true)
		if #looseIds > #ids then
			ids, total = looseIds, looseTotal
			loose = true
		end
	end
	-- Last resort: the bag is full of keepers too (Diamond and up everywhere).
	-- Sell the cheapest 100 so tossing never stops. Favourites, the
	-- pen, the game's best pets and HUGE / COLOSSAL / giants are never sold.
	local cheapest = false
	if #ids < MAKE_ROOM and STATE.sellMode ~= "All but the best" and bagFull() then
		local chosen = {}
		for _, id in ipairs(ids) do
			chosen[id] = true
		end
		local pool = {}
		for _, pet in ipairs(plan.pets or {}) do
			local it = pet.it
			if not pet.keep and not pet.line and type(it) == "table" and type(it.id) == "number" then
				local w = tonumber(it.w) or 0
				local big = false
				if w > 0 then
					local okClass, class = pcall(Config.weightClass, w)
					local okGiant, giant = pcall(Config.giantClass, w)
					big = not okClass or not okGiant or giant ~= nil or (class ~= nil and (class.name == "HUGE" or class.name == "COLOSSAL"))
				end
				if not big and not chosen[it.id] then
					table.insert(pool, pet)
				end
			end
		end
		table.sort(pool, function(a, b)
			return (tonumber(a.price) or 0) < (tonumber(b.price) or 0)
		end)
		local count = math.min(#pool, 100)
		for index = 1, count do
			table.insert(ids, pool[index].it.id)
			total += tonumber(pool[index].price) or 0
		end
		cheapest = count > 0
	end
	return { ids = ids, total = total, plan = plan, loose = loose, cheapest = cheapest }
end
STATE.sellPlan = sellPlan

local sell = { nextTry = 0 }
local function stepSell(force)
	if not force and (STATE.sellMode == "Off" or not bagFull() or os.clock() < sell.nextTry) then
		return 0
	end
	sell.nextTry = os.clock() + 20
	local result = sellPlan()
	if not result or #result.ids == 0 then
		return 0
	end
	local d = data()
	local before = d and #d.Bag or 0
	act("sellMany", { ids = result.ids, lines = {} })
	waitFor(function()
		local now = data()
		return now ~= nil and #now.Bag < before
	end, 5)
	local now = data()
	local sold = math.max(0, before - (now and #now.Bag or before))
	if sold > 0 then
		stats.sold += sold
		stats.soldCash += result.total
		notify("Sold " .. sold .. " pets" .. (result.cheapest and " (bag was full of keepers: sold the cheapest 100)" or result.loose and " (bag was all keepers: sold plain, Gold and Frozen)" or ""), "+$" .. shortNumber(result.total))
	end
	return sold
end
STATE.sellNow = function()
	return stepSell(true)
end

-- Shop: bench bars, pen slots, equip best ---------------------------------------

local shop: { [string]: any } = { nextBench = 0, nextSlot = 0, nextEquip = 0, nextTrail = 0, nextBuyTrail = 0, lastText = "" }
local Trails = gameModule(Shared, "Trails")

local function nextBar()
	local d = data()
	if not d or not Config or type(Config.Benches) ~= "table" then
		return nil
	end
	return Config.Benches[(tonumber(d.Bench) or 0) + 2]
end
STATE.nextBar = nextBar

-- Since the 13 Dec update the top bars also need a level (Config.barLocked
-- returns locked, level). The server refuses them until then.
function shop.barLock()
	local d = data()
	if not d or not Config or type(Config.barLocked) ~= "function" then
		return false, nil
	end
	local ok, locked, level = pcall(Config.barLocked, d, (tonumber(d.Bench) or 0) + 2)
	if not ok or locked ~= true then
		return false, nil
	end
	local okNow, now = pcall(Config.reachedLevel, d)
	return true, tonumber(level), okNow and tonumber(now) or nil
end
function shop.barText()
	local bar = nextBar()
	if not bar then
		return "Every bar bought"
	end
	local locked, level, now = shop.barLock()
	local text = "Next bar: " .. tostring(bar.name) .. " · $" .. shortNumber(bar.cost)
	if locked then
		text = text .. " · needs level " .. tostring(level or "?") .. (now and " (you're " .. tostring(now) .. ")" or "")
	end
	return text
end
STATE.barText = shop.barText

-- The best trail you can buy with cash right now: open to you, better than every
-- trail you own. Never sends the Robux flag.
function shop.trailToBuy(d)
	if not Trails or type(Trails.List) ~= "table" then
		return nil
	end
	local owned, pick = 0, nil
	for _, trail in ipairs(Trails.List) do
		local okOwn, owns = pcall(Trails.owns, d, trail.id)
		if okOwn and owns then
			owned = math.max(owned, tonumber(trail.mult) or 0)
		end
	end
	for _, trail in ipairs(Trails.List) do
		local mult, cost = tonumber(trail.mult) or 0, tonumber(trail.cost)
		local okOwn, owns = pcall(Trails.owns, d, trail.id)
		if okOwn and not owns and cost and cost > 0 and cost <= cash() and mult > owned and (not pick or mult > (tonumber(pick.mult) or 0)) then
			local okOpen, open = true, true
			if type(Trails.isOpen) == "function" then
				okOpen, open = pcall(Trails.isOpen, trail, d)
			end
			if okOpen and open then
				pick = trail
			end
		end
	end
	return pick
end
STATE.trailToBuy = function()
	local d = data()
	return d and shop.trailToBuy(d)
end

-- Present Shop (Winter Pass): weekly items and 10 Mystery Boxes a day, paid with
-- presents you popped. The Robux packs, skips, restock and Gold Pass are never
-- touched. Saves for the Rainbow Egg, Frozen Pet and Lucky Throws first.
shop.Winter = gameModule(Shared, "WinterPass")
shop.presentWait = {}
function shop.randomAllowed()
	if shop.randomOk == nil then
		local ok, info = pcall(function()
			return game:GetService("PolicyService"):GetPolicyInfoForPlayerAsync(LocalPlayer)
		end)
		elevate()
		if not ok or type(info) ~= "table" then
			return false
		end
		shop.randomOk = info.ArePaidRandomItemsRestricted ~= true
	end
	return shop.randomOk
end
function shop.wallet()
	local d = data()
	local winter = d and d.Winter
	return type(winter) == "table" and tonumber(winter.Balls) or 0
end
function shop.spend(key, label, payload)
	local before = shop.wallet()
	act("winter", payload)
	if waitFor(function()
		return shop.wallet() < before
	end, 5) then
		shop.presentWait[key] = os.clock() + 2
		noteActivity("Present Shop: " .. label .. " (" .. (before - shop.wallet()) .. " presents)")
		return true
	end
	shop.presentWait[key] = os.clock() + 300
	return false
end
function shop.stepPresents(d)
	local W = shop.Winter
	if STATE.autoPresentShop ~= true or not W or type(d.Winter) ~= "table" or type(W.SHOP) ~= "table" then
		return
	end
	local now = workspace:GetServerTimeNow()
	local okOn, on = pcall(W.shopOn, now)
	if not okOn or not on then
		return
	end
	local okView, view = pcall(W.view, d.Winter, now)
	if not okView or type(view) ~= "table" then
		return
	end
	local function buy(id)
		local item = W.shopById and W.shopById[id]
		if not item or os.clock() < (shop.presentWait[id] or 0) or (item.random and not shop.randomAllowed()) then
			return false, false
		end
		local okLeft, left = pcall(W.shopLeft, view, id, now)
		if not okLeft or (tonumber(left) or 0) <= 0 then
			return false, false
		end
		local okRoom, room = pcall(W.needsRoom, item.reward, now)
		if okRoom and room and bagFull() then
			return false, false
		end
		if shop.wallet() < item.cost then
			return false, true
		end
		local okLabel, label = pcall(W.label, item.reward, now)
		if shop.spend(id, okLabel and tostring(label) or id, { cmd = "buy", id = id, w = W.weekOf(now) }) then
			stats.presentBuys += 1
			return true, false
		end
		return false, false
	end
	for _, id in ipairs({ "rainbow", "frozen", "lucky" }) do
		local done, saving = buy(id)
		if done or saving then
			return
		end
	end
	if os.clock() >= (shop.presentWait.box or 0) and shop.randomAllowed() then
		local okLeft, left = pcall(W.boxesLeft, view)
		left = okLeft and tonumber(left) or 0
		for _, count in ipairs({ 10, 3, 1 }) do
			local okPrice, price = pcall(W.presentPrice, view, count)
			if count <= left and okPrice and type(price) == "number" and price > 0 and price <= shop.wallet() then
				if shop.spend("box", count .. " Mystery Box" .. (count == 1 and "" or "es"), { cmd = "present", n = count }) then
					stats.boxes += count
				end
				return
			end
		end
	end
	-- 2x Lift only helps while you're lifting.
	if benching() and buy("lift") then
		return
	end
	if not buy("cash3") then
		buy("cash1")
	end
end
function shop.presentText()
	local W, d = shop.Winter, data()
	if not W or not d or type(d.Winter) ~= "table" then
		return "No Present Shop right now"
	end
	local now = workspace:GetServerTimeNow()
	local okOn, on = pcall(W.shopOn, now)
	if not okOn or not on then
		return "The Present Shop is closed"
	end
	local okView, view = pcall(W.view, d.Winter, now)
	local okLeft, left = pcall(W.boxesLeft, okView and view or d.Winter)
	return shortNumber(shop.wallet()) .. " presents · " .. tostring(okLeft and left or "?") .. " Mystery Boxes left today"
end
STATE.presentText = shop.presentText

local function stepShop()
	local d = data()
	if not d or tossInProgress() then
		return
	end
	-- Bench bars: more Strength every lift. Paid with cash ("upgrade", "Bench").
	local bar = nextBar()
	if STATE.autoUpgradeBench and bar and type(bar.cost) == "number" and os.clock() >= shop.nextBench then
		if cash() >= bar.cost and not shop.barLock() then
			local before = tonumber(d.Bench) or 0
			act("upgrade", "Bench")
			shop.nextBench = os.clock() + 2
			if waitFor(function()
				local now = data()
				return now ~= nil and (tonumber(now.Bench) or 0) > before
			end, 4) then
				stats.bars += 1
				notify("New bar", tostring(bar.name) .. " for $" .. shortNumber(bar.cost))
			else
				shop.nextBench = os.clock() + 60
			end
		end
		shop.lastText = shop.barText()
	elseif not bar then
		shop.lastText = "All bars bought"
	end
	-- Pen slots bought with cash. Slots past CASH_SLOTS are Robux only: never touched.
	local slots = tonumber(d.Slots) or 0
	local cashSlots = Config and tonumber(Config.CASH_SLOTS) or 0
	if STATE.autoUnlockSlots and slots < cashSlots and os.clock() >= shop.nextSlot and type(Config.slotCost) == "function" then
		local okCost, cost = pcall(Config.slotCost, slots + 1)
		if okCost and type(cost) == "number" and cash() >= cost then
			act("unlock")
			shop.nextSlot = os.clock() + 2
			if waitFor(function()
				local now = data()
				return now ~= nil and (tonumber(now.Slots) or 0) > slots
			end, 4) then
				stats.slots += 1
				notify("New pen slot", "Slot " .. (slots + 1) .. " for $" .. shortNumber(cost))
			else
				shop.nextSlot = os.clock() + 60
			end
		end
	end
	-- Equip Best when a pet in the bag beats one in the pen.
	if (STATE.autoEquipBest or boardOn("Cash Per Second")) and os.clock() >= shop.nextEquip then
		shop.nextEquip = os.clock() + 30
		local result = sellPlan()
		local better = false
		for _, pet in ipairs(result and result.plan.pets or {}) do
			if pet.keep == "best" and not pet.line then
				better = true
				break
			end
		end
		if better then
			act("equipBest")
			stats.equips += 1
			noteActivity("Put your best pets in the pen")
			shop.nextEquip = os.clock() + 90
		end
	end
	-- Buy a better trail with cash, after the next bar if that one is in reach.
	if STATE.autoBuyTrail and Trails and os.clock() >= shop.nextBuyTrail then
		shop.nextBuyTrail = os.clock() + 10
		local trail = shop.trailToBuy(d)
		if trail then
			act("trail", { id = trail.id })
			if waitFor(function()
				local now = data()
				local ok, owns = pcall(Trails.owns, now or d, trail.id)
				return ok and owns == true
			end, 5) then
				stats.trailsBought += 1
				shop.nextTrail = 0
				notify("New trail", (trail.name == "???" and "The secret top trail" or tostring(trail.name)) .. " (x" .. shortNumber(trail.mult) .. " Strength) for $" .. shortNumber(trail.cost))
			else
				shop.nextBuyTrail = os.clock() + 120
			end
		end
	end
	-- Best trail: the owned trail with the biggest x Strength. The game's trail
	-- button takes off the one you're wearing, so only send it for a different
	-- trail, and only for one you own (on a trail you don't own it buys it).
	if STATE.autoEquipTrail and Trails and os.clock() >= shop.nextTrail then
		shop.nextTrail = os.clock() + 15
		local best, bestMult = nil, 0
		for _, trail in ipairs(type(Trails.List) == "table" and Trails.List or {}) do
			local okOwn, owns = pcall(Trails.owns, d, trail.id)
			local mult = tonumber(trail.mult) or 0
			if okOwn and owns and mult > bestMult then
				best, bestMult = trail, mult
			end
		end
		if best and d.Trail ~= best.id then
			act("trail", { id = best.id })
			stats.trails += 1
			noteActivity("Put on your best trail: " .. (best.name == "???" and "the secret top trail" or tostring(best.name)) .. " (x" .. shortNumber(bestMult) .. ")")
			shop.nextTrail = os.clock() + 30
		end
	end
	shop.stepPresents(d)
end

-- Free rewards ----------------------------------------------------------------

local CODES = { "10KLIKES", "RELEASE", "LUCKY" }
STATE.codesUsed = STATE.codesUsed or {}
local claims = { nextTry = 0, nextIndex = 0 }
-- Xmas Booth (rewards for presents popped) and the Forever chest's free steps.
claims.Presents = gameModule(Shared, "Presents")
claims.Forever = gameModule(Shared, "Forever")
-- Playtime gifts: the server sets GiftT0 (start time) and GiftGot (bitmask of
-- claimed gifts) on the player while the event is on; PlayGifts.ready lists them.
claims.PlayGifts = gameModule(Shared, "PlayGifts")
claims.nextHatch = 0
claims.nextOffline = 0
-- Free Stardust Egg (added 19 Dec): one every 12 hours on your plot's stand.
-- FreeEgg.state(data.FreeEgg, now) == "ready" -> Act "freeEgg" (works from your plot).
claims.FreeEgg = gameModule(Shared, "FreeEgg")
claims.nextFreeEgg = 0
claims.PresentsMore = gameModule(Shared, "PresentsMore")
claims.Weekly = gameModule(Shared, "Weekly")
claims.QuestWeek = gameModule(Shared, "QuestWeek")
claims.Goals = gameModule(Shared, "Goals")

-- Quests window, WEEK and GOALS tabs. Weekly quests give points for the 6 weekly
-- gifts; goals are lifetime milestones with several steps each. All three are
-- the "questWeek" call: cmd "week" (quest i), "gift" (gift i), "goal" (id, step n).
function claims.stepQuestWindow()
	local count = 0
	local Week = claims.QuestWeek
	local week = data() and data().QuestWeek
	if Week and type(week) == "table" and type(week.Ids) == "table" and type(Week.canClaim) == "function" then
		for index = 1, tonumber(Week.COUNT) or #week.Ids do
			local ok, can = pcall(Week.canClaim, week, index)
			if ok and can then
				act("questWeek", { cmd = "week", i = index, w = week.W })
				count += 1
				noteActivity("Weekly quest done: " .. tostring(week.Ids[index]))
				task.wait(0.6)
			end
		end
		week = data() and data().QuestWeek or week
		for index = 1, type(Week.Gifts) == "table" and #Week.Gifts or 0 do
			local ok, can = pcall(Week.canTake, week, index)
			if ok and can then
				act("questWeek", { cmd = "gift", i = index, w = week.W })
				count += 1
				noteActivity("Claimed weekly gift " .. index)
				task.wait(0.6)
			end
		end
		-- Gifts from a past week that were never picked up.
		if type(week.Late) == "table" and #week.Late > 0 then
			act("questWeek", { cmd = "late" })
			count += 1
			noteActivity("Claimed last week's gifts")
			task.wait(0.6)
		end
	end
	local Goals = claims.Goals
	if Goals and type(Goals.Rows) == "table" and type(Goals.look) == "function" then
		local claimed = 0
		for _, row in ipairs(Goals.Rows) do
			while claimed < 40 and running() do
				local ok, look = pcall(Goals.look, data(), row)
				if not (ok and type(look) == "table" and look.done and look.i) then
					break
				end
				act("questWeek", { cmd = "goal", id = row.id, n = look.i })
				-- Wait for the server before asking for the next step of the same goal.
				if not waitFor(function()
					local okNow, now = pcall(Goals.look, data(), row)
					return okNow and type(now) == "table" and now.i ~= look.i
				end, 3) then
					break
				end
				claimed += 1
			end
		end
		if claimed > 0 then
			count += claimed
			noteActivity("Claimed " .. claimed .. " goal reward" .. (claimed == 1 and "" or "s"))
		end
	end
	elevate()
	return count
end

-- Pen eggs: a Slots child with State "egg" hatches once its ReadyAt has passed.
local function stepHatch(force)
	if not force and (STATE.autoHatch ~= true or os.clock() < claims.nextHatch) then
		return 0
	end
	claims.nextHatch = os.clock() + 5
	local plot = myPlot()
	local slots = plot and plot:FindFirstChild("Slots")
	if not slots then
		return 0
	end
	local now = workspace:GetServerTimeNow()
	local count = 0
	for _, slot in ipairs(slots:GetChildren()) do
		local n = tonumber(string.match(slot.Name, "%d+"))
		local readyAt = slot:GetAttribute("ReadyAt")
		if n and slot:GetAttribute("State") == "egg" and not slot:GetAttribute("ToBag") and type(readyAt) == "number" and readyAt <= now then
			act("hatch", n)
			count += 1
			task.wait(0.2)
		end
	end
	if count > 0 then
		stats.hatched += count
		noteActivity("Hatched " .. count .. " pen egg" .. (count == 1 and "" or "s"))
	end
	return count
end

-- Eggs tab (Rainbow, Frost, Hero, arena "???" eggs from presents and rewards):
-- Bag items with t == "mecha". Hold one ("hold", id) while not tossing or lifting,
-- "mechaPlaceAll" puts the held stack on your plot, then "mechaHatchAll" hatches
-- everything placed. Plot attr MechaEggs = "id,x,y,z,kind[,roll,time];...".
claims.nextBagEggs = 0
function claims.bagEggIds(d)
	local ids = {}
	for _, item in ipairs(type(d.Bag) == "table" and d.Bag or {}) do
		if type(item) == "table" and item.t == "mecha" and item.id ~= nil then
			table.insert(ids, item.id)
		end
	end
	return ids
end
function claims.inBag(id)
	local d = data()
	for _, item in ipairs(d and type(d.Bag) == "table" and d.Bag or {}) do
		if type(item) == "table" and item.id == id and item.t == "mecha" then
			return true
		end
	end
	return false
end
function claims.plotEggsWaiting()
	local plot = myPlot()
	local list = plot and plot:GetAttribute("MechaEggs")
	if type(list) ~= "string" or list == "" then
		return false
	end
	for entry in string.gmatch(list, "[^;]+") do
		if #string.split(entry, ",") <= 5 then
			return true
		end
	end
	return false
end
function claims.stepBagEggs()
	if STATE.autoHatch ~= true or os.clock() < claims.nextBagEggs or tossInProgress() then
		return 0
	end
	claims.nextBagEggs = os.clock() + 15
	local d = data()
	if not d or bagFull() then
		return 0
	end
	local ids = claims.bagEggIds(d)
	local placed = 0
	if #ids > 0 then
		STATE.status = "Hatching eggs"
		if benching() then
			setBench(false)
		end
		for _, id in ipairs(ids) do
			if not running() or tossInProgress() then
				break
			end
			act("hold", id)
			if waitFor(function()
				return attr("Held") == id
			end, 3) then
				act("mechaPlaceAll")
				if waitFor(function()
					return not claims.inBag(id)
				end, 4) then
					placed += 1
				end
			end
		end
	end
	if placed == 0 and not claims.plotEggsWaiting() then
		return 0
	end
	local before = tonumber(d.Hatched) or 0
	task.wait(0.5)
	act("mechaHatchAll")
	waitFor(function()
		local now = data()
		return now ~= nil and (tonumber(now.Hatched) or 0) > before
	end, 5)
	local now = data()
	local got = math.max((now and tonumber(now.Hatched) or before) - before, 0)
	if got > 0 then
		stats.hatched += got
		noteActivity("Hatched " .. got .. " egg" .. (got == 1 and "" or "s") .. " from your Eggs tab")
	end
	return got
end

-- Like codes: every 10,000 likes the game makes a new one (20KLIKES, 30KLIKES...)
-- and puts the newest on the LikeCode attribute.
function claims.allCodes()
	local list = table.clone(CODES)
	local newest = workspace:GetAttribute("LikeCode")
	if type(newest) == "string" and newest ~= "" then
		local top = tonumber(string.match(newest, "^(%d+)KLIKES$"))
		for thousands = 10, math.min(top or 0, 1000), 10 do
			local code = thousands .. "KLIKES"
			if not table.find(list, code) then
				table.insert(list, code)
			end
		end
		if not table.find(list, newest) then
			table.insert(list, newest)
		end
	end
	-- Other codes the game gives out: the update code (METEOR), the codes on its
	-- "new codes" sign, and a code shown live during a show.
	local function add(code)
		if type(code) == "string" and string.match(code, "^[%w_]+$") and #code <= 40 and not table.find(list, code) then
			table.insert(list, code)
		end
	end
	if claims.Weekly and type(claims.Weekly.updateCode) == "function" then
		local ok, code = pcall(claims.Weekly.updateCode)
		add(ok and code or nil)
	end
	for code in string.gmatch(tostring(attr("NewCodes") or ""), "[^,%s]+") do
		add(code)
	end
	add(workspace:GetAttribute("LiveCode"))
	return list
end

local function redeemCodes(force)
	local count = 0
	for _, code in ipairs(claims.allCodes()) do
		if force or STATE.codesUsed[code] ~= true then
			act("code", code)
			STATE.codesUsed[code] = true
			count += 1
			task.wait(1.5)
		end
	end
	if count > 0 then
		saveConfig()
		noteActivity("Tried " .. count .. " codes")
	end
	return count
end
STATE.redeemCodes = redeemCodes

local function stepClaims(force)
	if not force and (STATE.autoClaim ~= true or os.clock() < claims.nextTry) then
		return 0
	end
	claims.nextTry = os.clock() + 20
	local d = data()
	if not d or not GameState then
		return 0
	end
	local count = 0
	if GameState.dailyReady == true then
		act("daily")
		count += 1
		noteActivity("Claimed the daily reward")
	end
	if GameState.adventReady == true then
		act("advent")
		count += 1
		noteActivity("Opened today's Advent Calendar door")
	end
	local quest = d.DailyQuest
	if Quests and type(quest) == "table" and type(quest.Ids) == "table" and type(Quests.canClaim) == "function" then
		for index = 1, #quest.Ids do
			local ok, can = pcall(Quests.canClaim, quest, index)
			if ok and can then
				act("dailyQuest", { cmd = "claim", i = index, on = quest.On, id = quest.Ids[index] })
				count += 1
				noteActivity("Quest done: " .. tostring(quest.Ids[index]))
				task.wait(0.5)
			end
		end
		-- "Hatch a <pet>" quests ("index:<egg>:<kind>") need one exact pet, often from
		-- a zone you already throw past. The game lets you swap one quest a day for
		-- free, so once every other quest is claimed the hub swaps it for a simple one.
		if type(quest.Claimed) == "table" and type(Quests.canReroll) == "function" and os.clock() >= (claims.nextSwap or 0) then
			local stuck, left = nil, 0
			for index = 1, #quest.Ids do
				if quest.Claimed[index] ~= true then
					left += 1
					stuck = index
				end
			end
			local id = stuck and quest.Ids[stuck]
			if left == 1 and type(id) == "string" and string.match(id, "^index:") then
				local ok, can = pcall(Quests.canReroll, quest, stuck)
				if ok and can then
					claims.nextSwap = os.clock() + 300
					act("dailyQuest", { cmd = "reroll", i = stuck, on = quest.On, id = id })
					if waitFor(function()
						local now = data() and data().DailyQuest
						return type(now) == "table" and type(now.Ids) == "table" and now.Ids[stuck] ~= id
					end, 4) then
						count += 1
						noteActivity("Swapped a daily quest you couldn't finish")
					end
				end
			end
		end
	end
	count += claims.stepQuestWindow()
	if Config and (force or os.clock() >= claims.nextIndex) then
		claims.nextIndex = os.clock() + 60
		-- Config.indexWaiting = the number on the game's Index button (pets and
		-- finished arena collections). indexClaimable takes the Config.Pets key.
		local any = false
		if type(Config.indexWaiting) == "function" then
			local ok, waiting = pcall(Config.indexWaiting, d)
			any = ok and (tonumber(waiting) or 0) > 0
		elseif type(Config.indexClaimable) == "function" and type(Config.Pets) == "table" then
			for key in pairs(Config.Pets) do
				local ok, can = pcall(Config.indexClaimable, d, key)
				if ok and can then
					any = true
					break
				end
			end
		end
		if any then
			act("indexClaim", "all")
			count += 1
			noteActivity("Claimed Pet Index rewards")
		end
	end
	local Presents = claims.Presents
	if Presents and type(Presents.claimable) == "function" then
		local claimed = type(d.Xmas) == "table" and type(d.Xmas.Claimed) == "table" and d.Xmas.Claimed or {}
		for index = 1, 40 do
			if not table.find(claimed, index) then
				local ok, can = pcall(Presents.claimable, d, index)
				if ok and can then
					act("xmasClaim", index)
					count += 1
					noteActivity("Claimed Xmas Booth reward " .. index)
					task.wait(0.5)
				end
			end
		end
	end
	-- Prize Track (PresentsMore): today's goals (the CLAIM buttons by TODAY) are
	-- "winter" {cmd = "goal", k = step}; once the main track is done the Bonus
	-- Track rewards are "xmasClaim" #TRACK + k, one at a time in order.
	local More = claims.PresentsMore
	if More and type(More.today) == "function" then
		local now = workspace:GetServerTimeNow()
		local okToday, today = pcall(More.today, d, now)
		if okToday and type(today) == "table" and type(today.steps) == "table" then
			for index, step in ipairs(today.steps) do
				if type(step) == "table" and step.state == "claim" then
					act("winter", { cmd = "goal", k = index })
					count += 1
					noteActivity("Claimed Prize Track daily goal " .. index)
					task.wait(0.6)
				end
			end
		end
		local Track = claims.Presents and claims.Presents.TRACK
		if type(More.canClaim) == "function" and type(More.claimed) == "function" and type(Track) == "table" then
			for _ = 1, 10 do
				local current = data() or d
				local okK, done = pcall(More.claimed, current)
				local k = (okK and tonumber(done) or 0) + 1
				local okCan, can = pcall(More.canClaim, current, k, now)
				if not (okCan and can) then
					break
				end
				act("xmasClaim", #Track + k)
				count += 1
				noteActivity("Claimed Bonus Track reward " .. k)
				if not waitFor(function()
					local okN, n = pcall(More.claimed, data() or current)
					return okN and (tonumber(n) or 0) >= k
				end, 3) then
					break
				end
			end
		end
	end
	local Forever = claims.Forever
	if Forever and type(Forever.claimable) == "function" and type(d.Forever) == "table" then
		local ok, can = pcall(Forever.claimable, d.Forever, workspace:GetServerTimeNow())
		if ok and can then
			act("forever", "claim")
			count += 1
			noteActivity("Claimed a free Forever reward")
		end
	end
	local PlayGifts = claims.PlayGifts
	local giftStart = LocalPlayer:GetAttribute("GiftT0")
	if PlayGifts and type(PlayGifts.ready) == "function" and type(giftStart) == "number" then
		local elapsed = math.max(0, workspace:GetServerTimeNow() - giftStart)
		local got = tonumber(LocalPlayer:GetAttribute("GiftGot")) or 0
		local ok, ready = pcall(PlayGifts.ready, elapsed, got)
		if ok and type(ready) == "table" and #ready > 0 then
			act("playGift", "all")
			count += #ready
			noteActivity("Claimed " .. #ready .. " playtime gift" .. (#ready == 1 and "" or "s"))
		end
	end
	local FreeEgg = claims.FreeEgg
	if FreeEgg and type(FreeEgg.state) == "function" and type(d.FreeEgg) == "table" and (force or os.clock() >= claims.nextFreeEgg) then
		local ok, st = pcall(FreeEgg.state, d.FreeEgg, workspace:GetServerTimeNow())
		if ok and st == "ready" and not bagFull() then
			claims.nextFreeEgg = os.clock() + 60
			local due = d.FreeEgg.Due
			act("freeEgg")
			if waitFor(function()
				local now = data()
				return now ~= nil and type(now.FreeEgg) == "table" and now.FreeEgg.Due ~= due
			end, 4) then
				count += 1
				stats.freeEggs = (stats.freeEggs or 0) + 1
				noteActivity("Opened the free " .. tostring(FreeEgg.NAME or "Stardust Egg"))
			end
		end
	end
	-- Offline cash: the free claim only (the x10 is a Robux product).
	if (tonumber(d.Offline) or 0) > 0 and (force or os.clock() >= claims.nextOffline) then
		claims.nextOffline = os.clock() + 30
		act("offline", "claim")
		count += 1
		noteActivity("Claimed offline cash ($" .. shortNumber(d.Offline) .. ")")
	end
	if STATE.autoCodes then
		count += redeemCodes(false)
	end
	stats.claimed += count
	return count
end
STATE.claimNow = function()
	return stepClaims(true) + stepHatch(true)
end

-- What to do right now: toss, bench or nothing ----------------------------------

local plan: { [string]: any } = { phase = "toss", phaseEnds = 0, recordTried = 0, liftStart = nil, liftStallUntil = 0 }

-- The game's 3 boards. ReplicatedStorage.Leaderboards.<key> = JSON top 10
-- ({name, id, value}); the BoardYou attribute = JSON {{key, rank, value}, ...}
-- (rank 101 = not in the top 100).
local Fmt = gameModule(Shared, "Fmt")
local BOARDS = {
	{ key = "Throw", name = "Highest Throw" },
	{ key = "Money", name = "Cash Per Second", prefix = "$", suffix = "/s" },
	{ key = "Luck", name = "Luckiest Catch", prefix = "1 in " },
}
-- Same number style as the boards in the game.
local function boardNumber(board, value)
	value = tonumber(value) or 0
	local fn = Fmt and (board.key == "Throw" and Fmt.mShort or Fmt.n)
	local text
	if type(fn) == "function" then
		local ok, out = pcall(fn, value)
		if ok and type(out) == "string" then
			text = out
		end
	end
	if not text then
		text = shortNumber(value) .. (board.key == "Throw" and " m" or "")
	end
	return (board.prefix or "") .. text .. (board.suffix or "")
end
local function boardRead()
	local you = {}
	local okYou, list = pcall(HttpService.JSONDecode, HttpService, LocalPlayer:GetAttribute("BoardYou") or "")
	if okYou and type(list) == "table" then
		for _, entry in ipairs(list) do
			if type(entry) == "table" and type(entry[1]) == "string" then
				you[entry[1]] = { rank = tonumber(entry[2]) or 0, value = tonumber(entry[3]) or 0 }
			end
		end
	end
	local folder = ReplicatedStorage:FindFirstChild("Leaderboards")
	local result = {}
	for _, board in ipairs(BOARDS) do
		local top = {}
		local holder = folder and folder:FindFirstChild(board.key)
		if holder and type(holder.Value) == "string" then
			local ok, decoded = pcall(HttpService.JSONDecode, HttpService, holder.Value)
			if ok and type(decoded) == "table" then
				top = decoded
			end
		end
		result[board.key] = { board = board, top = top, you = you[board.key] or { rank = 0, value = 0 } }
	end
	return result
end
STATE.boardRead = boardRead
-- One readable block per board: your rank, how far off the next goal is, and #1.
local function boardText()
	local all = boardRead()
	local blocks = {}
	for _, board in ipairs(BOARDS) do
		local entry = all[board.key]
		local top, rank, mine = entry.top, entry.you.rank, entry.you.value
		local rankText = rank <= 0 and "not ranked yet" or (rank > 100 and "#100+" or ("#" .. rank))
		local lines = { board.name .. (boardOn(board.name) and "  (climbing)" or "") .. ": " .. rankText .. " · you " .. boardNumber(board, mine) }
		local goal, goalName
		if rank > 1 and rank <= #top then
			goal, goalName = top[rank - 1], "pass #" .. (rank - 1) .. " " .. tostring(top[rank - 1].name)
		elseif #top > 0 and (rank <= 0 or rank > #top) then
			goal, goalName = top[#top], "get into the top " .. #top
		end
		if goal and tonumber(goal.value) then
			local need = tonumber(goal.value)
			local times = mine > 0 and need / mine or 0
			lines[#lines + 1] = "To " .. goalName .. ": " .. boardNumber(board, need) .. (times > 1 and (" (x" .. shortNumber(times) .. " yours)") or "")
		elseif rank == 1 then
			lines[#lines + 1] = "You're #1!"
		end
		local first = top[1]
		if type(first) == "table" and rank ~= 1 then
			lines[#lines + 1] = "#1 " .. tostring(first.name) .. " · " .. boardNumber(board, first.value)
		end
		blocks[#blocks + 1] = table.concat(lines, "\n")
	end
	return table.concat(blocks, "\n\n")
end
STATE.boardText = boardText

-- Highest Throw: a toss only counts when it beats your best, so lift and toss
-- once each time a PERFECT toss would set a new record.
local function recordHeight(d)
	if not (Config and type(Config.tossHeight) == "function") then
		return nil
	end
	local source = d
	if type(Config.powered) == "function" then
		local okPowered, powered = pcall(Config.powered, d)
		if okPowered and type(powered) == "table" then
			source = powered
		end
	end
	local ok, height = pcall(Config.tossHeight, source, 1)
	return ok and tonumber(height) or nil
end
local function recordReady(d)
	local height = recordHeight(d)
	if not height then
		return false, nil
	end
	local best = math.max(tonumber(d.Best) or 0, plan.recordTried)
	return height > best * 1.000001, height
end
STATE.recordReady = function()
	local d = data()
	if not d then
		return nil
	end
	return recordReady(d)
end

-- When lifting can't raise your toss any more: tosses are capped at the top
-- arena (Config.ARENA_CAP), and at the last bars a lift adds too little to
-- change Strength at all. Then Highest Throw tosses for luck until it can climb.
local function liftHelps(d)
	if not (Config and type(Config.tossHeight) == "function") then
		return true
	end
	local copy = table.clone(d)
	copy.Strength = (tonumber(d.Strength) or 0) * 10
	local okNow, now = pcall(Config.tossHeight, d, 1)
	local okMore, more = pcall(Config.tossHeight, copy, 1)
	if not (okNow and okMore and tonumber(now) and tonumber(more)) then
		return true
	end
	return more > now * 1.0001
end
local function maxLift(d)
	if Config and type(Config.benchTier) == "function" and type(Config.Benches) == "table" then
		local ok, tier = pcall(Config.benchTier, d)
		return ok and tonumber(tier) ~= nil and tier >= #Config.Benches
	end
	return false
end
local function throwStuck(d)
	if maxLift(d) then
		return "you're max lift"
	end
	if not liftHelps(d) then
		return "your toss is at the top arena's cap"
	end
	local strengthNow = tonumber(d.Strength) or 0
	if benching() then
		if not plan.liftStart then
			plan.liftStart = { at = os.clock(), strength = strengthNow }
		elseif os.clock() - plan.liftStart.at >= 90 then
			if strengthNow <= plan.liftStart.strength then
				plan.liftStallUntil = os.clock() + 900
			end
			plan.liftStart = nil
		end
	else
		plan.liftStart = nil
	end
	if os.clock() < (plan.liftStallUntil or 0) then
		return "lifting isn't adding Strength right now"
	end
	return nil
end

local function decideMode()
	local d = data()
	if not d then
		return "idle", "Waiting for your save to load"
	end
	-- Lift & Toss Cycle does both on its own, even with Auto Toss / Auto Lift off.
	-- Leaderboard Mode does too.
	local board = STATE.leaderboardMode == true
	local cycling = STATE.cycle == true or board
	local canToss = (STATE.autoToss == true or cycling) and os.clock() >= toss.pauseUntil
	local canBench = STATE.autoBench == true or cycling
	if canToss and bagFull() then
		canToss = false
	end
	if STATE.playAbuse then
		if abuseOn("Lift") and canBench then
			return "bench", "Strength Admin Abuse"
		end
		for _, key in ipairs({ "Super", "Luck", "Triple", "Cash", "Presents" }) do
			if abuseOn(key) and canToss then
				return "toss", "Admin Abuse: " .. tostring(Abuse.NAMES and Abuse.NAMES[key] or key)
			end
		end
	end
	if STATE.blizzardToss and canToss and blizzard() == true and not boardOn("Highest Throw") then
		return "toss", "Blizzard (frozen pets)"
	end
	if STATE.meteorToss and canToss and meteor() == true and not boardOn("Highest Throw") then
		return "toss", "Meteor Shower (meteor pets)"
	end
	if boardOn("Highest Throw") then
		local ready, height = recordReady(d)
		if ready and canToss then
			return "toss", "Leaderboard: new best toss ready (" .. boardNumber(BOARDS[1], height) .. ")"
		end
		local stuck = throwStuck(d)
		if stuck and canToss then
			return "toss", "Leaderboard: " .. stuck .. ", tossing for luck meanwhile"
		end
		return "bench", "Leaderboard: lifting for a higher toss (best " .. boardNumber(BOARDS[1], d.Best) .. ")"
	end
	if boardOn("Luckiest Catch") then
		if canToss then
			return "toss", "Leaderboard: tossing for a luckier catch"
		end
		return "bench", "Leaderboard: bag full, lifting until it's sold"
	end
	if boardOn("Cash Per Second") and canToss and maxLift(d) then
		return "toss", "Leaderboard: tossing for better pets (you're max lift)"
	end
	if canToss and canBench and cycling then
		if os.clock() >= plan.phaseEnds then
			plan.phase = plan.phase == "toss" and "bench" or "toss"
			local minutes = plan.phase == "toss" and STATE.tossMinutes or STATE.benchMinutes
			plan.phaseEnds = os.clock() + math.max(1, tonumber(minutes) or 1) * 60
		end
		local left = clockText(plan.phaseEnds - os.clock())
		local tag = board and "Leaderboard: " or ""
		if plan.phase == "toss" then
			return "toss", tag .. "Toss turn · " .. left .. " left"
		end
		return "bench", tag .. "Lift turn · " .. left .. " left"
	end
	if canToss then
		return "toss", "Tossing"
	end
	if canBench then
		if (STATE.autoToss or cycling) and bagFull() then
			return "bench", "Bag full: lifting instead"
		end
		return "bench", "Lifting"
	end
	if STATE.autoToss and bagFull() then
		return "idle", "Bag full"
	end
	return "idle", "Everything is off"
end
STATE.decideMode = decideMode

local function stepMain()
	-- Eggs tab eggs can only be placed while you're not tossing or lifting.
	pcall(claims.stepBagEggs)
	elevate()
	local mode, why = decideMode()
	STATE.mode = mode
	if mode == "toss" then
		STATE.status = "Tossing"
		STATE.detail = why
		local recordTry = boardOn("Highest Throw") and data()
		local recordAim = recordTry and select(2, recordReady(recordTry)) or nil
		local bestBefore = recordTry and tonumber(recordTry.Best) or 0
		local tossed = tossOnce()
		if tossed and recordAim then
			local now = data() or {}
			local bestNow = tonumber(now.Best) or 0
			if bestNow > bestBefore then
				notify("New best toss", boardNumber(BOARDS[1], bestNow))
			else
				-- The toss landed lower than the game's own PERFECT number (it
				-- happens): don't toss again until Strength beats it.
				plan.recordTried = math.max(plan.recordTried, recordAim)
			end
		end
		-- Shop between tosses (the shop loop waits while a toss is in the air).
		pcall(stepShop)
		elevate()
		if not tossed then
			if toss.fails >= 4 then
				toss.pauseUntil = os.clock() + 20
				toss.fails = 0
				STATE.detail = "Tosses aren't going through, trying again soon"
			end
			task.wait(1)
		end
	elseif mode == "bench" then
		STATE.status = "Lifting"
		STATE.detail = why
		if not tossInProgress() then
			setBench(true)
		end
		task.wait(1)
	else
		STATE.status = "Idle"
		STATE.detail = why
		task.wait(1)
	end
end

-- On-screen timer: shows what the hub is doing and how long the lift / toss
-- turn has left, so you can see it without opening the menu.
do
	local gui, label
	local function build()
		gui = Instance.new("ScreenGui")
		gui.Name = "ZinoosEggTimer"
		gui.ResetOnSpawn = false
		gui.DisplayOrder = 50
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		local pill = Instance.new("Frame")
		pill.Name = "Pill"
		pill.AnchorPoint = Vector2.new(0, 0)
		pill.Position = UDim2.new(0, 12, 0, 62)
		pill.Size = UDim2.fromOffset(0, 30)
		pill.AutomaticSize = Enum.AutomaticSize.X
		pill.BackgroundColor3 = Color3.fromRGB(18, 14, 32)
		pill.BackgroundTransparency = 0.2
		pill.Parent = gui
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = pill
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(130, 104, 255)
		stroke.Thickness = 1.5
		stroke.Parent = pill
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 12)
		pad.PaddingRight = UDim.new(0, 12)
		pad.Parent = pill
		label = Instance.new("TextLabel")
		label.Name = "Text"
		label.BackgroundTransparency = 1
		label.Size = UDim2.new(0, 0, 1, 0)
		label.AutomaticSize = Enum.AutomaticSize.X
		label.Font = Enum.Font.GothamBold
		label.TextSize = 14
		label.TextColor3 = Color3.new(1, 1, 1)
		label.Text = ""
		label.Parent = pill
		local parent = nil
		pcall(function()
			parent = typeof(gethui) == "function" and gethui() or nil
		end)
		if not pcall(function()
			gui.Parent = parent or CoreGui
		end) then
			gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
		end
	end
	local function timerText()
		local mode = STATE.mode
		if mode ~= "toss" and mode ~= "bench" then
			return nil
		end
		local why = tostring(STATE.detail or "")
		local turn = string.find(why, "turn", 1, true) ~= nil
		if turn and plan.phaseEnds > 0 then
			local left = clockText(math.max(0, plan.phaseEnds - os.clock()))
			if plan.phase == "toss" then
				return "TOSS TURN  " .. left .. "   ·   next: lift " .. tostring(STATE.benchMinutes) .. " min"
			end
			return "LIFT TURN  " .. left .. "   ·   next: toss " .. tostring(STATE.tossMinutes) .. " min"
		end
		return (mode == "toss" and "TOSSING" or "LIFTING") .. "   ·   " .. why
	end
	hubCleanup(function()
		if gui then
			gui:Destroy()
			gui = nil
		end
	end)
	task.spawn(function()
		while running() do
			local text = STATE.showTimer == true and timerText() or nil
			if text and not gui then
				pcall(build)
				elevate()
			end
			if gui then
				gui.Enabled = text ~= nil
				if text and label.Text ~= text then
					label.Text = text
				end
			end
			task.wait(0.5)
		end
	end)
end

-- Strength gained while the hub runs (Strength is a player attribute).
do
	local last = strength()
	trackConnection(LocalPlayer:GetAttributeChangedSignal("Strength"):Connect(function()
		local now = strength()
		if now > last then
			stats.strengthGained += now - last
		end
		last = now
	end))
end

hubCleanup(function()
	if GameState then
		GameState.autoPerfect = nil
	end
end)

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
	if hum and STATE.walkSpeed == true and not benching() and not tossInProgress() and hum.WalkSpeed > 0 then
		if walkSpeedsBefore[hum] == nil then
			walkSpeedsBefore[hum] = hum.WalkSpeed
		end
		hum.WalkSpeed = STATE.speed
	end
end

-- Anti AFK. The game sends idle players to another server after about 17
-- minutes (its AntiAfk script watches UserInputService mouse movement), and
-- Roblox kicks after 20. A VirtualUser click covers Roblox; a tiny mouse move
-- through VirtualInputManager covers the game's own idle timer.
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
		Author = "Throw An Egg Into Space",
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
		elseif (key == "autoBench" or key == "cycle") and not on and benching() then
			task.spawn(setBench, false)
		elseif key == "leaderboardMode" and not on and benching() and not (STATE.autoBench or STATE.cycle) then
			task.spawn(setBench, false)
		elseif key == "cycle" or key == "leaderboardMode" then
			plan.phaseEnds = 0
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
	local farmTab = Window:Tab({ Title = "Farming", Icon = "egg" })
	local boardTab = Window:Tab({ Title = "Leaderboard", Icon = "trophy" })
	local abuseTab = Window:Tab({ Title = "Events", Icon = "party-popper" })
	local upgradeTab = Window:Tab({ Title = "Upgrades", Icon = "dumbbell" })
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
				confirm("Use the recommended settings?", "Puts every feature back to the hub's recommended setup. Your sell setting, walk speed and look settings stay as they are.", function()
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
	local abuseCard = card(homeTab, "Admin Abuse", "Checking...", "zap", Color3.fromHex("#F6BE3A"))
	button(homeTab, "Start / Stop Tossing", "Turns Auto Toss on or off", "power", function()
		local on = STATE.autoToss ~= true
		onToggle("autoToss", on)
		syncToggle("autoToss")
		notify(on and "Tossing started" or "Tossing stopped", "")
	end)
	button(homeTab, "Claim Now", "Daily reward, Advent Calendar, daily quests, Pet Index, playtime gifts, offline cash, ready pen eggs and codes", "gift", function()
		task.spawn(function()
			local count = STATE.claimNow()
			notify(count > 0 and ("Claimed " .. count) or "Nothing ready", "")
		end)
	end)
	local activityInfo = card(homeTab, "Activity", "Waiting for the next thing the hub does.", "list")

	local tossInfo, bagInfo
	do
		local tossBox = section(farmTab, "Tossing", "egg")
		toggle(tossBox, "Auto Toss", "autoToss", "Tosses your egg over and over with the game's own toss and meter")
		toggle(tossBox, "Perfect Every Toss", "perfectToss", "Stops the meter right at the top every time: PERFECT, more height and luck")
		toggle(tossBox, "Skip Reward Screen", "skipReveal", "Taps to skip the pet reveal after landing (about 7 s faster per toss). New pets still show")
		toggle(tossBox, "Tap x2 Luck Presents", "hitPresents", "Taps every present that pops up while the egg flies: each one doubles that toss's luck")
		toggle(tossBox, "Show Turn Timer", "showTimer", "Small timer on screen: what the hub is doing and how long the lift / toss turn has left")
		choice(tossBox, "Use Lucky Tosses", "Admin Abuse: only during Luck or 100x Luck Tosses abuse. Always: every toss while you have them", LUCKY_OPTIONS, function()
			return STATE.luckyMode
		end, function(option)
			STATE.luckyMode = option
		end)
		tossInfo = info(tossBox, "Status", "Starting")

		local liftBox = section(farmTab, "Strength", "dumbbell")
		toggle(liftBox, "Auto Lift", "autoBench", "Lifts on your bench for Strength. More Strength = higher tosses")
		toggle(liftBox, "Hit 2x Bubbles", "hitBubbles", "Taps the 2X bubble that pops up while you lift: x2 Strength for a moment, every time")
		toggle(liftBox, "Lift & Toss Cycle", "cycle", "Takes turns by itself: lifts for a while, then tosses for a while (no need to turn on Auto Toss or Auto Lift)")
		choice(liftBox, "Lift For (minutes)", nil, MINUTE_OPTIONS, function()
			return tostring(STATE.benchMinutes)
		end, function(option)
			STATE.benchMinutes = tonumber(option) or STATE.benchMinutes
			plan.phaseEnds = 0
		end)
		choice(liftBox, "Toss For (minutes)", nil, MINUTE_OPTIONS, function()
			return tostring(STATE.tossMinutes)
		end, function(option)
			STATE.tossMinutes = tonumber(option) or STATE.tossMinutes
			plan.phaseEnds = 0
		end)

		local bagBox = section(farmTab, "Bag", "backpack")
		choice(bagBox, "Sell When Bag Is Full", "Junk only: keeps favourites, your pen, your best pets and anything special (mutations, HUGE, rare). If the whole bag is special, it sells plain pets and Gold / Frozen ones, and keeps HUGE, giants and Diamond or better. All but the best: the game's own Sell button", SELL_OPTIONS, function()
			return STATE.sellMode
		end, function(option)
			STATE.sellMode = option
		end)
		bagInfo = info(bagBox, "Bag", "Checking...")
		button(bagBox, "Sell Now", "Sells what the setting above allows, right now", "coins", function()
			confirm("Sell now?", "Sells the pets your 'Sell When Bag Is Full' setting allows (" .. tostring(STATE.sellMode) .. ").", function()
				task.spawn(function()
					local sold = STATE.sellNow()
					if sold == 0 then
						notify("Nothing to sell", "")
					end
				end)
			end)
		end)
	end

	local boardInfo, boardModeInfo
	do
		local modeBox = section(boardTab, "Leaderboard Mode", "trophy")
		toggle(modeBox, "Leaderboard Mode", "leaderboardMode", "Plays to climb the board you pick below. Takes over from Lift & Toss Cycle while it's on (Admin Abuse still comes first)")
		choice(modeBox, "Climb", "Highest Throw: lifts and tosses a PERFECT only when it beats your best. Cash Per Second: lift & toss turns, keeps your best pets in the pen. Luckiest Catch: tosses non-stop with PERFECT", BOARD_OPTIONS, function()
			return STATE.boardTarget
		end, function(option)
			STATE.boardTarget = option
			plan.phaseEnds = 0
		end)
		boardModeInfo = info(modeBox, "Doing", "Checking...")
		local liveBox = section(boardTab, "Your Ranks", "list-ordered")
		boardInfo = info(liveBox, "Live", "Loading the boards...")
	end

	local abuseInfo, blizzardInfo, meteorInfo
	do
		local abuseBox = section(abuseTab, "Admin Abuse", "zap")
		toggle(abuseBox, "Play Admin Abuse", "playAbuse", "When Admin Abuse starts: Strength abuse = lift, Luck / Cash / Triple Toss / 100x Luck Tosses / 2x Presents = toss non-stop. Goes back to normal after")
		abuseInfo = info(abuseBox, "Live", "Checking...")

		local stormBox = section(abuseTab, "Blizzard", "snowflake")
		toggle(stormBox, "Toss During Blizzards", "blizzardToss", "A Blizzard comes every hour for 5 minutes and can freeze your pets (x2). The hub tosses the whole storm")
		blizzardInfo = info(stormBox, "Storm", "Checking...")

		local meteorBox = section(abuseTab, "Meteor Shower", "flame")
		toggle(meteorBox, "Toss During Meteor Showers", "meteorToss", "A Meteor Shower comes every 15 minutes for 5 minutes. Each toss has a 25% chance of a Meteor pet (x1.5 cash). The hub tosses the whole shower")
		meteorInfo = info(meteorBox, "Shower", "Checking...")

		local newsBox = section(abuseTab, "Update", "newspaper")
		info(newsBox, "20 Dec update", "Meteor Showers every 15 minutes (Meteor pets earn x1.5), a free Stardust Egg every 12 hours, the Zenith and Ascendant bars, and cheaper Present Shop prices. The hub does all of it.")
		info(newsBox, "13 Dec update", "New top arena, new bars (the top ones need a level too), a new x10,935 trail and the Present Shop: spend the presents you pop on eggs, Lucky Throws and 10 Mystery Boxes a day. The hub does all of it.")
	end

	local upgradeInfo
	do
		local benchBox = section(upgradeTab, "Bench & Pen", "dumbbell")
		toggle(benchBox, "Auto Buy Bars", "autoUpgradeBench", "Buys the next bench bar as soon as you have the cash and the level (more Strength per lift)")
		toggle(benchBox, "Auto Buy Pen Slots", "autoUnlockSlots", "Buys pen slots with cash. Robux-only slots are never touched")
		toggle(benchBox, "Auto Equip Best", "autoEquipBest", "Puts your best pets in the pen when you get a better one")
		toggle(benchBox, "Auto Equip Best Trail", "autoEquipTrail", "Wears your best trail (biggest x Strength) and puts it back on if it comes off. Only trails you own")
		toggle(benchBox, "Auto Buy Best Trail", "autoBuyTrail", "Buys the best trail you can afford with cash when it beats the one you have (more Strength per lift). Never spends Robux")
		upgradeInfo = info(benchBox, "Next", "Checking...")
		local presentBox = section(upgradeTab, "Present Shop", "gift")
		toggle(presentBox, "Auto Spend Presents", "autoPresentShop", "Buys the weekly items (Rainbow Egg, Frozen Pet and Lucky Throws first) and opens your 10 Mystery Boxes a day with the presents you pop. Never spends Robux")
		STATE.presentInfo = info(presentBox, "Presents", "Checking...")
	end

	do
		local claimBox = section(rewardTab, "Free Rewards", "gift")
		toggle(claimBox, "Auto Claim", "autoClaim", "Daily reward, Advent Calendar door, finished daily and weekly quests (swaps a stuck \"Hatch a pet\" quest for free), weekly gifts, goals, Pet Index, Xmas Booth, Prize Track goals and Bonus Track, the free Stardust Egg, free Forever rewards, playtime gifts and offline cash")
		toggle(claimBox, "Auto Hatch Eggs", "autoHatch", "Hatches eggs in your pen as soon as they are ready, and the eggs in your Eggs tab (Rainbow, Frost, ??? eggs and more)")
		toggle(claimBox, "Auto Redeem Codes", "autoCodes", "Tries every known code once, and new codes (like METEOR or 100KLIKES) as soon as they come out")
		button(claimBox, "Redeem Codes Again", "Sends every known code again", "ticket", function()
			task.spawn(function()
				local count = STATE.redeemCodes(true)
				notify("Codes sent", tostring(count))
			end)
		end)
	end

	do
		local moveBox = section(playerTab, "Movement", "footprints")
		toggle(moveBox, "Custom Walk Speed", "walkSpeed")
		choice(moveBox, "Walk Speed", "16 is the normal speed", SPEED_OPTIONS, function()
			return tostring(STATE.speed)
		end, function(option)
			STATE.speed = tonumber(option) or STATE.speed
		end)

		local clientBox = section(playerTab, "Performance & AFK", "cpu")
		toggle(clientBox, "Anti AFK", "antiAfk", "Stops Roblox's 20 minute kick and the game's AFK server move")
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
			local shareTag = "ZINOOS-ThrowAnEgg:"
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
		elevate()
		local d = data() or {}
		local bagNow, bagCap = bagCount()
		setInfo(overview, string.format(
			"%s\n$%s  ·  %s/s  ·  Strength %s\nBest %s  ·  Bar %s/%s  ·  Pen %s slots\nBag %d/%d  ·  Lucky Tosses %s  ·  Session %s",
			tostring(STATE.detail ~= "" and STATE.detail or STATE.status or "Waiting"),
			shortNumber(cash()),
			(function()
				local board = LocalPlayer:FindFirstChild("leaderstats")
				local value = board and board:FindFirstChild("Money/s")
				return value and tostring(value.Value) or "?"
			end)(),
			(function()
				local board = LocalPlayer:FindFirstChild("leaderstats")
				local value = board and board:FindFirstChild("Strength")
				return value and shortNumber(tonumber(value.Value) or 0) or shortNumber(strength())
			end)(),
			shortNumber(d.Best),
			tostring((tonumber(d.Bench) or 0) + 1),
			tostring(Config and type(Config.Benches) == "table" and #Config.Benches or "?"),
			tostring(d.Slots or "?"),
			bagNow,
			bagCap,
			tostring(d.LuckyThrows or 0),
			clockText(elapsed)
		))
		local storm = blizzard()
		setInfo(abuseCard, STATE.abuseText() .. "\n" .. STATE.blizzardText() .. "\n" .. STATE.meteorText() .. (STATE.playAbuse and "" or "\nPlay Admin Abuse is off"))
		local lines = {
			string.format("Tosses %d (%d perfect, %d lucky, %d in Admin Abuse)", stats.tosses, stats.perfects, stats.lucky, stats.abuseTosses),
			string.format("Strength +%s  ·  2x bubbles %d  ·  Reveals skipped %d", shortNumber(stats.strengthGained), stats.bubbles, stats.skips),
			string.format("Luck presents %d  ·  Bars %d  ·  Pen slots %d", stats.presents, stats.bars, stats.slots),
			string.format("Sold %d pets (+$%s)  ·  Equip best %d  ·  Claimed %d  ·  Hatched %d", stats.sold, shortNumber(stats.soldCash), stats.equips, stats.claimed, stats.hatched),
		}
		if STATE.antiAfk == true then
			lines[#lines + 1] = STATE.antiAfkOperational == true and "Anti AFK active" or "Anti AFK waiting for idle"
		end
		for _, item in ipairs(STATE.activity) do
			lines[#lines + 1] = tostring(item)
		end
		setInfo(activityInfo, table.concat(lines, "\n"))
		setInfo(tossInfo, tostring(STATE.status or "Waiting") .. (STATE.detail ~= "" and ("\n" .. tostring(STATE.detail)) or "") .. "\nLucky Tosses: " .. tostring(d.LuckyThrows or 0))
		if STATE.sellMode ~= "Off" and (os.clock() >= (STATE._sellableAt or 0) or STATE._sellableMode ~= STATE.sellMode) then
			STATE._sellableAt = os.clock() + 5
			STATE._sellableMode = STATE.sellMode
			local result = STATE.sellPlan()
			STATE._sellable = result and tostring(#result.ids) or "?"
		end
		local sellable = STATE._sellable or "?"
		setInfo(bagInfo, string.format("%d / %d pets%s\nSellable now: %s", bagNow, bagCap, bagFull() and "  (FULL)" or "", STATE.sellMode == "Off" and "selling is off" or sellable))
		local abuseLines = { STATE.abuseText() }
		if STATE.mode == "toss" or STATE.mode == "bench" then
			abuseLines[#abuseLines + 1] = "Doing now: " .. tostring(STATE.detail)
		end
		setInfo(abuseInfo, table.concat(abuseLines, "\n"))
		setInfo(blizzardInfo, STATE.blizzardText() .. (storm and STATE.blizzardToss and "\nTossing for frozen pets" or ""))
		setInfo(meteorInfo, STATE.meteorText() .. (meteor() and STATE.meteorToss and "\nTossing for meteor pets" or ""))
		setInfo(boardInfo, boardText())
		if STATE.leaderboardMode then
			local modeLines = { "Climbing " .. tostring(STATE.boardTarget), tostring(STATE.detail ~= "" and STATE.detail or STATE.status) }
			if STATE.boardTarget == "Highest Throw" then
				local height = recordHeight(d)
				if height then
					modeLines[#modeLines + 1] = "PERFECT toss now " .. boardNumber(BOARDS[1], height) .. " · your best " .. boardNumber(BOARDS[1], d.Best)
				end
			end
			setInfo(boardModeInfo, table.concat(modeLines, "\n"))
		else
			setInfo(boardModeInfo, "Off")
		end
		local slotText = ""
		local slots = tonumber(d.Slots) or 0
		if Config and slots < (tonumber(Config.CASH_SLOTS) or 0) and type(Config.slotCost) == "function" then
			local ok, cost = pcall(Config.slotCost, slots + 1)
			slotText = ok and ("\nNext pen slot: $" .. shortNumber(cost)) or ""
		else
			slotText = "\nPen: every cash slot bought"
		end
		setInfo(upgradeInfo, STATE.barText() .. slotText .. "\nYou have $" .. shortNumber(cash()))
		if STATE.presentInfo then
			setInfo(STATE.presentInfo, STATE.presentText())
		end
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
-- load. Your sell setting, walk speed and look settings are never part of it.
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
STATE.version = "1.6.3"

if running() then
	elevate()
	local ok, err = xpcall(installHub, debug.traceback)
	if not ok then
		warn("[Zinoos hub] " .. tostring(err))
	end
end

-- Tossing and lifting.
task.spawn(function()
	elevate()
	waitFor(function()
		return data() ~= nil
	end, 60)
	while running() do
		local ok, err = pcall(stepMain)
		elevate()
		if not ok then
			STATE.detail = tostring(err)
			warn("[Zinoos hub] " .. tostring(err))
			task.wait(2)
		else
			task.wait(0.2)
		end
	end
end)

-- Shop, selling and rewards.
task.spawn(function()
	elevate()
	task.wait(3)
	while running() do
		pcall(stepShop)
		pcall(stepSell)
		pcall(stepClaims)
		pcall(stepHatch)
		elevate()
		task.wait(2)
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

task.spawn(function()
	while running() do
		task.wait(2 * 60)
		pulseAntiAfk()
	end
end)
