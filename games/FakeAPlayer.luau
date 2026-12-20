-- Zinoos hub for Fake a Player
-- Same WindUI window as the other Zinoos games. It keeps you in every round
-- (the game sits AFK players out), plays tag rounds for you (runs from
-- chasers, jukes to break ankles, chases runners), claims every free reward
-- and spin, votes your favourite mode, plus anti AFK, black screen and potato.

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

if game.GameId ~= 10772423220 then
	warn("[Zinoos hub] This only runs in Fake a Player")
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
if typeof(genv.ZinoosFakeStop) == "function" then
	pcall(genv.ZinoosFakeStop)
	elevate()
end
genv.ZinoosFakeGen = (typeof(genv.ZinoosFakeGen) == "number" and genv.ZinoosFakeGen or 0) + 1
local token = genv.ZinoosFakeGen
local function running()
	return genv.ZinoosFakeGen == token
end

local STATE = {
	_gen = token,
	stayIn = true,
	autoPlay = true,
	autoJuke = true,
	baitChasers = false,
	groundFix = false,
	autoVoteMode = false,
	voteMode = "Chase Tag",
	chaserEsp = true,
	autoClaim = true,
	autoSpin = true,
	useSavedSpins = false,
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
genv.ZinoosFakeState = STATE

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
	if genv.ZinoosFakeGen == token then
		genv.ZinoosFakeGen = token + 1
	end
	STATE._unloaded = true
	STATE.autoPlay = false
	STATE.autoJuke = false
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
genv.ZinoosFakeStop = shutdownHub
local function unloadHub()
	shutdownHub()
end

local CONFIG_PATH = "Rayfield/Configurations/ZinoosHub/FakeAPlayer_" .. tostring(LocalPlayer.UserId) .. ".rfld"

local FLAG_KEYS = {
	StayIn = "stayIn",
	AutoPlay = "autoPlay",
	AutoJuke = "autoJuke",
	BaitChasers = "baitChasers",
	GroundFix = "groundFix",
	AutoVoteMode = "autoVoteMode",
	ChaserEsp = "chaserEsp",
	AutoClaim = "autoClaim",
	AutoSpin = "autoSpin",
	UseSavedSpins = "useSavedSpins",
	AntiAfk = "antiAfk",
	AutoReconnect = "autoReconnect",
	NoPausePopup = "noPausePopup",
	FpsBoost = "fpsBoost",
	Disable3d = "disable3d",
	HideOnStart = "hideOnStart",
	StreamerMode = "streamerMode",
	Notifications = "notifications",
}

local MODE_NAMES = {
	ChaseTag = "Chase Tag",
	Infection = "Infection",
	Sport = "Sports",
	BombTag = "Bomb Tag",
	ShadowHunt = "Shadow Hunt",
	Tail = "Glowing Tail",
	Duels = "Duels",
}
local VOTE_OPTIONS = { "Chase Tag", "Infection", "Sports", "Bomb Tag" }
local KEY_OPTIONS = { "RightControl", "RightShift", "LeftAlt", "Insert", "End", "Home" }
local CHOICES = {
	ToggleKey = { key = "toggleKey", options = KEY_OPTIONS },
	WindTheme = { key = "windTheme" },
	HubSize = { key = "hubSize", options = { "Compact", "Normal", "Large" } },
	VoteMode = { key = "voteMode", options = VOTE_OPTIONS },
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

local stats = { votes = 0, unAfk = 0, claims = 0, spins = 0, jukes = 0, breaks = 0, shots = 0, steals = 0, combos = 0, crossings = 0 }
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

-- Game state. Fake a Player keeps everything in attributes. RoundState is a
-- module with GetAttribute: State (Waiting, Countdown, Active, MapVote...),
-- Mode, EndsAt, Message and VoteModes. Every player and character carries
-- Role and InRound. Remotes live in ReplicatedStorage.Shared.Remotes.
local Shared = ReplicatedStorage:WaitForChild("Shared", 30)
local Remotes = Shared and Shared:WaitForChild("Remotes", 30)
local Config = nil
local RoundState = nil
pcall(function()
	Config = require(Shared:WaitForChild("Config", 10))
end)
pcall(function()
	RoundState = require(Shared:WaitForChild("RoundState", 10))
end)
elevate()

local function remote(name)
	return Remotes and Remotes:FindFirstChild(name) or nil
end

local function cfg(...)
	local node = Config
	for _, key in ipairs({ ... }) do
		if type(node) ~= "table" then
			return nil
		end
		node = node[key]
	end
	return node
end

local function roundAttr(name)
	if type(RoundState) ~= "table" or type(RoundState.GetAttribute) ~= "function" then
		return nil
	end
	local ok, value = pcall(RoundState.GetAttribute, RoundState, name)
	elevate()
	if ok then
		return value
	end
	return nil
end

local function serverNow()
	local ok, now = pcall(function()
		return Workspace:GetServerTimeNow()
	end)
	return ok and now or os.time()
end

local function modeKey(label)
	for key, name in pairs(MODE_NAMES) do
		if name == label then
			return key
		end
	end
	return label
end

local function modeName(key)
	return MODE_NAMES[key] or tostring(key or "?")
end

local RUNNER_ROLES = { Runner = true, Survivor = true }
local CHASER_ROLES = { Chaser = true, Infected = true, Tagger = true, Hunter = true }

local function roleOf(player)
	local char = player.Character
	local role = char and char:GetAttribute("Role")
	if role == nil then
		role = player:GetAttribute("Role")
	end
	return role
end

local function inRound(player)
	return player:GetAttribute("InRound") == true
end

-- Everyone else in a round: real players plus the game's own bots (Workspace.Bots,
-- which fill most rounds). Bots keep their Role on the model itself.
local function others()
	local list = {}
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if player ~= LocalPlayer and root and inRound(player) then
			-- Downed runners (Chase Tag) are already caught; Safe ones can't be tagged.
			local out = char:GetAttribute("Downed") == true or char:HasTag("AAADowned") or player:GetAttribute("Safe") == true
			list[#list + 1] = { model = char, root = root, role = roleOf(player), name = player.DisplayName, frozen = out }
		end
	end
	local folder = Workspace:FindFirstChild("Bots")
	if folder then
		for _, model in ipairs(folder:GetChildren()) do
			local root = model:FindFirstChild("HumanoidRootPart")
			local role = model:GetAttribute("Role")
			if root and role ~= nil then
				local out = model:GetAttribute("Frozen") == true or model:GetAttribute("Downed") == true or model:HasTag("AAADowned") or model:GetAttribute("Safe") == true
				list[#list + 1] = { model = model, root = root, role = role, name = model.Name, frozen = out }
			end
		end
	end
	return list
end

local STATE_NAMES = {
	Waiting = "Waiting for players",
	Intermission = "Intermission",
	Countdown = "Starting",
	Active = "Playing",
	MapVote = "Map vote",
	Results = "Results",
	Ending = "Round over",
}

local function roundText()
	local state = roundAttr("State")
	local mode = roundAttr("Mode")
	local title = STATE_NAMES[state] or tostring(state or "Lobby")
	if state == "Active" and mode then
		title = modeName(mode)
	end
	local parts = {}
	if inRound(LocalPlayer) then
		local role = roleOf(LocalPlayer)
		parts[#parts + 1] = "You're playing" .. (role and (" as " .. tostring(role)) or "")
	elseif attr("AfkBot") == true or attr("SitOut") == true then
		parts[#parts + 1] = "You're sitting out (AFK)"
	elseif attr("Queued") == true then
		parts[#parts + 1] = "You're in the next round"
	else
		parts[#parts + 1] = "Watching from the lobby"
	end
	local endsAt = tonumber(roundAttr("EndsAt"))
	if state == "Active" and endsAt and endsAt > serverNow() then
		parts[#parts + 1] = clockText(endsAt - serverNow()) .. " left"
	end
	local text = table.concat(parts, "  ·  ")
	local message = roundAttr("Message")
	if type(message) == "string" and message ~= "" then
		text ..= "\n" .. message
	end
	return title, text
end

-- No Floating Look. Everyone else's game decides if you're on the ground by
-- checking for floor within 3.6 studs under your middle. Avatars with long
-- legs sit higher than that, so on other screens they're always in the
-- in-air pose (floating). Lowering your hip height to normal-avatar height
-- (middle ~3.3 above the floor) fixes it; your feet still clear the floor.
local groundFix = { original = setmetatable({}, { __mode = "k" }) }
local function stepGroundFix()
	local character = LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoid or not root then
		return
	end
	local original = groundFix.original[humanoid]
	if STATE.groundFix ~= true then
		if original and humanoid.HipHeight ~= original then
			humanoid.HipHeight = original
		end
		groundFix.original[humanoid] = nil
		return
	end
	local target = 3.3 - root.Size.Y / 2
	if humanoid.HipHeight > target + 0.01 then
		if not original then
			groundFix.original[humanoid] = humanoid.HipHeight
		end
		humanoid.HipHeight = target
	end
end

-- Stay In Rounds. When you stop pressing keys the game marks you AFK
-- (AfkBot / AutoAfk) and sits you out of rounds, so you miss the ankles every
-- round gives. Sending "Back" (what the game sends when you return) puts you
-- straight back in the queue.
local stay = { lastFix = 0 }
local function stepStayIn()
	if STATE.stayIn ~= true then
		return
	end
	local afk = attr("AfkBot") == true or attr("AutoAfk") == true
	local sitOut = attr("SitOut") == true
	if not afk and not sitOut then
		return
	end
	if os.clock() - stay.lastFix < 4 then
		return
	end
	stay.lastFix = os.clock()
	local ok = false
	if afk then
		local afkRemote = remote("Afk")
		if afkRemote then
			ok = pcall(afkRemote.FireServer, afkRemote, "Back")
		end
	else
		local voteRemote = remote("Vote")
		if voteRemote then
			ok = pcall(voteRemote.FireServer, voteRemote, "Join")
		end
	end
	elevate()
	if ok then
		stats.unAfk += 1
		noteActivity("Turned AFK off so you play the next round")
	end
end

-- Auto Vote Mode: votes for your favourite mode whenever it is one of the
-- choices for the next round.
local voting = { last = 0, counted = false }
local function stepVoteMode()
	if STATE.autoVoteMode ~= true then
		return
	end
	local want = modeKey(STATE.voteMode)
	if attr("Vote") == want then
		if not voting.counted then
			voting.counted = true
			stats.votes += 1
			noteActivity("Voted for " .. modeName(want))
		end
		return
	end
	voting.counted = false
	if roundAttr("State") == "MapVote" then
		return
	end
	local offered = string.split(tostring(roundAttr("VoteModes") or ""), ",")
	if not table.find(offered, want) then
		return
	end
	if roundAttr("ModeRest_" .. want) == true or roundAttr("ModeFull_" .. want) == true then
		return
	end
	if os.clock() - voting.last < 15 then
		return
	end
	voting.last = os.clock()
	local voteRemote = remote("Vote")
	if voteRemote then
		pcall(voteRemote.FireServer, voteRemote, want)
	end
	elevate()
end

-- Rewards. Every claim goes through the same remotes the game's own buttons
-- use and the server decides what you get.
local claims = { daily = 0, quests = 0, group = 0, gifts = 0, star = 0 }
local function invoke(name, ...)
	local target = remote(name)
	if not target then
		return nil
	end
	local args = table.pack(...)
	local ok, result = pcall(function()
		return target:InvokeServer(table.unpack(args, 1, args.n))
	end)
	elevate()
	if ok then
		return result
	end
	return nil
end

local function okResult(result)
	return type(result) == "table" and result.ok == true
end

local function prizeText(result)
	if type(result) ~= "table" then
		return ""
	end
	local bits = {}
	local aura = tonumber(result.aura)
	if aura and aura > 0 then
		bits[#bits + 1] = "+" .. shortNumber(aura) .. " Ankles"
	end
	local spins = tonumber(result.spins)
	if spins and spins > 0 then
		bits[#bits + 1] = "+" .. tostring(spins) .. (spins == 1 and " spin" or " spins")
	end
	if #bits == 0 and type(result.msg) == "string" and result.msg ~= "" then
		bits[#bits + 1] = result.msg
	end
	return table.concat(bits, ", ")
end

local function claimed(what, result)
	stats.claims += 1
	notify(what, prizeText(result))
end

local function questData()
	local raw = attr("Quests")
	if type(raw) ~= "string" then
		return nil
	end
	local ok, data = pcall(HttpService.JSONDecode, HttpService, raw)
	if ok and type(data) == "table" then
		return data
	end
	return nil
end

local function stepClaims(force)
	if STATE.autoClaim ~= true and not force then
		return
	end
	local now = os.clock()
	if force then
		claims.daily, claims.quests, claims.group, claims.gifts, claims.star = 0, 0, 0, 0, 0
	end

	-- Star Pack: the free one-time gift at the lobby stand (+2,500 Ankles).
	if now >= claims.star and attr("StarPackClaimed") ~= true and remote("StarPack") then
		claims.star = now + 600
		local result = invoke("StarPack", "Claim")
		if okResult(result) then
			if tonumber(result.aura) == nil then
				result.aura = 2500
			end
			claimed("Star Pack gift", result)
		end
	end

	-- Daily reward, ready about 20 hours after the last one.
	if now >= claims.daily then
		local last = tonumber(attr("DailyLast")) or 0
		local cooldown = tonumber(cfg("Rewards", "DailyCooldown")) or 72000
		if serverNow() - last >= cooldown then
			claims.daily = now + 600
			local result = invoke("Rewards", "Daily")
			if okResult(result) then
				claimed("Daily reward", result)
			end
		else
			claims.daily = now + 60
		end
	end

	-- Quests: claim each finished one, then the bonus for finishing all.
	if now >= claims.quests then
		claims.quests = now + 20
		local data = questData()
		local list = data and data.q
		if type(list) == "table" then
			for index, quest in ipairs(list) do
				if type(quest) == "table" and quest.c ~= true and (tonumber(quest.p) or 0) >= (tonumber(quest.g) or math.huge) then
					local result = invoke("Quests", "Claim", index)
					if okResult(result) then
						claimed("Quest done: " .. tostring(quest.t or index), result)
					end
					task.wait(1.5)
				end
			end
			data = questData()
			list = data and data.q
			if type(list) == "table" and #list > 0 and data.b ~= true then
				local allDone = true
				for _, quest in ipairs(list) do
					if type(quest) ~= "table" or quest.c ~= true then
						allDone = false
					end
				end
				if allDone then
					task.wait(1.5)
					local result = invoke("Quests", "Bonus")
					if okResult(result) then
						claimed("Quest bonus", result)
					end
				end
			end
		end
	end

	-- Playtime gifts (when the game has them on).
	local gifts = cfg("Rewards", "Gifts")
	if type(gifts) == "table" and #gifts > 0 and now >= claims.gifts then
		claims.gifts = now + 60
		local mask = tonumber(attr("GiftMask")) or 0
		for index in ipairs(gifts) do
			if bit32.band(mask, bit32.lshift(1, index - 1)) == 0 then
				local result = invoke("Rewards", "Gift", index)
				if okResult(result) then
					claimed("Playtime gift", result)
				end
				task.wait(1.2)
			end
		end
	end

	-- Group reward, once, if you are in the game's group.
	if now >= claims.group and attr("GroupRewardClaimed") ~= true then
		claims.group = now + 600
		local groupId = tonumber(cfg("GroupReward", "GroupId"))
		local okGroup, member = false, false
		if groupId then
			okGroup, member = pcall(LocalPlayer.IsInGroup, LocalPlayer, groupId)
		end
		elevate()
		if okGroup and member == true then
			local result = invoke("GroupReward", "Claim")
			if okResult(result) then
				claimed("Group reward", result)
			end
		end
	end
end

-- Wheel: the free spin every 12 hours, and your saved spins if you want.
local spin = { next = 0, n = 0 }
local function stepSpin(force)
	if STATE.autoSpin ~= true and STATE.useSavedSpins ~= true and not force then
		return
	end
	local now = os.clock()
	if now < spin.next and not force then
		return
	end
	local expect = nil
	if (STATE.autoSpin == true or force) and (tonumber(attr("WheelFreeAt")) or 0) <= serverNow() then
		expect = "free"
	elseif (STATE.useSavedSpins == true or force) and (tonumber(attr("WheelSpins")) or 0) > 0 then
		expect = "paid"
	end
	if not expect then
		spin.next = now + 15
		return false
	end
	spin.next = now + 4
	spin.n += 1
	local result = invoke("Rewards", "Spin", {
		nonce = string.format("%d-zh%d", os.time(), spin.n),
		expect = expect,
		count = 1,
	})
	if okResult(result) then
		stats.spins += 1
		local prize = prizeText(result)
		noteActivity((expect == "free" and "Free spin: " or "Spin: ") .. (prize ~= "" and prize or "a prize"))
		return true
	end
	spin.next = now + 60
	return false
end

-- ESP: chasers glow red through walls. When you are the chaser, runners glow
-- green instead.
local esp = { marks = {} }
local espFolder = Instance.new("Folder")
espFolder.Name = "ZinoosFakeESP"
pcall(function()
	espFolder.Parent = (typeof(gethui) == "function" and gethui()) or CoreGui
end)
hubCleanup(function()
	pcall(espFolder.Destroy, espFolder)
end)

local function clearEsp()
	for _, mark in pairs(esp.marks) do
		pcall(mark.Destroy, mark)
	end
	table.clear(esp.marks)
end

local function stepEsp()
	if STATE.chaserEsp ~= true then
		if next(esp.marks) then
			clearEsp()
		end
		return
	end
	local seen = {}
	local mine = roleOf(LocalPlayer)
	local _, myRoot = character()
	local playing = roundAttr("State") == "Active" and inRound(LocalPlayer)
	for _, other in ipairs(playing and others() or {}) do
		local char = other.model
		local role = other.role
		local color = nil
		if CHASER_ROLES[role] then
			color = Color3.fromRGB(255, 64, 64)
		elseif RUNNER_ROLES[role] and CHASER_ROLES[mine] then
			color = Color3.fromRGB(80, 225, 120)
		end
		-- Several rounds run at once in different arenas; only mark your arena.
		local near = myRoot == nil or (other.root.Position - myRoot.Position).Magnitude < 600
		if color and near then
			seen[char] = true
			local mark = esp.marks[char]
			if not mark or mark.Parent == nil then
				mark = Instance.new("Highlight")
				mark.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
				mark.FillTransparency = 0.65
				mark.OutlineTransparency = 0
				mark.Adornee = char
				mark.Parent = espFolder
				esp.marks[char] = mark
			end
			mark.FillColor = color
			mark.OutlineColor = color
		end
	end
	for char, mark in pairs(esp.marks) do
		if not seen[char] then
			pcall(mark.Destroy, mark)
			esp.marks[char] = nil
		end
	end
end

-- Auto Play. The game reads your movement from the MoveAction input (the same
-- one WASD drives), so the hub steers by setting it, and jukes through the
-- game's own juke request. As a runner it runs from the nearest chasers and
-- jukes when one closes in (that's how ankles get broken). As a chaser it
-- runs at the nearest runner and pounces. Press any move key to take over.
local bot = { steering = false, jukeAt = 0, pounceAt = 0, userAt = 0, cutDir = nil, cutUntil = 0, status = "Waiting for a round" }
-- Smooth steering state: the direction you're "holding" right now, and which
-- side it is rounding an obstacle on.
local drive = { heading = nil, lastAt = os.clock(), detourSide = nil }
local moveActionRef = nil
local function moveAction()
	if moveActionRef and moveActionRef.Parent then
		return moveActionRef
	end
	local ok, found = pcall(function()
		return game:GetService("StarterPlayer").PlayerModule.InputContexts.CharacterContext.MoveAction
	end)
	moveActionRef = ok and found or nil
	return moveActionRef
end

local movementModule = nil
local function movement()
	if movementModule then
		return movementModule
	end
	local ok, found = pcall(function()
		return require(LocalPlayer.PlayerScripts.Client.Movement)
	end)
	elevate()
	if ok and type(found) == "table" then
		movementModule = found
	end
	return movementModule
end

local MOVE_KEYS = {
	Enum.KeyCode.W,
	Enum.KeyCode.A,
	Enum.KeyCode.S,
	Enum.KeyCode.D,
	Enum.KeyCode.Up,
	Enum.KeyCode.Down,
	Enum.KeyCode.Left,
	Enum.KeyCode.Right,
}
local function userMoving()
	if UserInputService:GetFocusedTextBox() then
		return false
	end
	for _, key in ipairs(MOVE_KEYS) do
		if UserInputService:IsKeyDown(key) then
			return true
		end
	end
	return false
end

local function flat(vector)
	return Vector3.new(vector.X, 0, vector.Z)
end

local function setMove(direction)
	local action = moveAction()
	if not action then
		return
	end
	if direction == nil or direction.Magnitude < 0.05 then
		if bot.steering then
			pcall(action.Fire, action, Vector2.zero)
			bot.steering = false
		end
		return
	end
	local camera = Workspace.CurrentCamera
	local forward = camera and flat(camera.CFrame.LookVector) or Vector3.new(0, 0, -1)
	if forward.Magnitude < 0.01 then
		forward = Vector3.new(0, 0, -1)
	end
	forward = forward.Unit
	local right = Vector3.new(-forward.Z, 0, forward.X)
	local unit = flat(direction).Unit
	pcall(action.Fire, action, Vector2.new(unit:Dot(right), unit:Dot(forward)))
	bot.steering = true
	drive.heading = unit
end

local function releaseBot()
	setMove(nil)
	bot.cutDir = nil
end
hubCleanup(releaseBot)

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
local function isHazard(part)
	if not part then
		return true
	end
	local name = string.lower(part.Name)
	return part.Material == Enum.Material.CrackedLava or string.find(name, "lava", 1, true) ~= nil or string.find(name, "kill", 1, true) ~= nil
end

-- Pass the Bomb drops the floor in rings. Each tile gets a FallAt time a couple
-- of seconds early (that's the shaking). Treat one that's going soon as gone.
local function doomed(part)
	local at = part and part:GetAttribute("FallAt")
	return type(at) == "number" and at - serverNow() < 3.5
end

-- Middle of the rings that are dropping, so you can stay in from the edge.
local shrink = { at = 0, center = nil }
local function shrinkCenter()
	if os.clock() - shrink.at < 4 then
		return shrink.center
	end
	shrink.at = os.clock()
	shrink.center = nil
	local arena = nil
	local private = LocalPlayer:GetAttribute("PrivateArena")
	local folder = Workspace:FindFirstChild("PrivateArenas")
	if type(private) == "string" and folder then
		arena = folder:FindFirstChild(private)
	end
	arena = arena or Workspace:FindFirstChild("Arena")
	if not arena then
		return nil
	end
	local sum, count = Vector3.zero, 0
	for _, part in ipairs(arena:GetDescendants()) do
		if part:IsA("BasePart") and part.Anchored and part:GetAttribute("FallAt") ~= nil then
			sum += part.Position
			count += 1
		end
	end
	if count > 0 then
		shrink.center = sum / count
	end
	return shrink.center
end

local function groundUnder(origin, pos)
	local ground = Workspace:Raycast(pos + Vector3.new(0, 3, 0), Vector3.new(0, -18, 0), rayParams)
	if not ground or isHazard(ground.Instance) or ground.Normal.Y < 0.55 or doomed(ground.Instance) then
		return false
	end
	-- A hit far below is the void, not the platform. Falling off ends the round.
	return origin.Y - ground.Position.Y < 8
end

-- Pass the Bomb is the mode where leaving the floor puts you out. A basketball
-- court has walls, a hoop and jump shots, and treating those as edges stops you playing.
local function fallMatters()
	return roundAttr("Mode") == "BombTag"
end

-- How good is running this way from here: open ground ahead, no wall, no lava.
local function pathScore(root, direction)
	local origin = root.Position
	if fallMatters() then
		local look = math.clamp(flat(root.AssemblyLinearVelocity).Magnitude * 0.3, 6, 11)
		for _, height in ipairs({ 1.5, -1.9 }) do
			local wall = Workspace:Raycast(origin + Vector3.new(0, height, 0), direction * look, rayParams)
			if wall and wall.Instance and wall.Instance.CanCollide and math.abs(wall.Normal.Y) < 0.45 then
				return wall.Distance < 4.5 and -8 or -3
			end
		end
		for _, reach in ipairs({ 8, 16 }) do
			if not groundUnder(origin, origin + direction * reach) then
				return -10
			end
		end
		local side = Vector3.new(-direction.Z, 0, direction.X)
		if not groundUnder(origin, origin + direction * 12 + side * 3) or not groundUnder(origin, origin + direction * 12 - side * 3) then
			return -10
		end
		return 0
	end
	-- Look far enough ahead for the speed you're at, and at knee height too:
	-- running into a crate or wall makes the game vault / wall-run you, which
	-- looks like flying about on everyone else's screen.
	local look = math.clamp(flat(root.AssemblyLinearVelocity).Magnitude * 0.42, 7, 15)
	for _, height in ipairs({ 0.4, -1.9 }) do
		local wall = Workspace:Raycast(origin + Vector3.new(0, height, 0), direction * look, rayParams)
		-- (knee ray: skip stair steps, only real crates/walls count)
		local tall = height > 0 or not wall or not wall.Instance:IsA("BasePart") or wall.Instance.Size.Y > 1.6
		if wall and wall.Instance and wall.Instance.CanCollide and math.abs(wall.Normal.Y) < 0.6 and tall then
			return -2
		end
	end
	for _, reach in ipairs({ 5, 10 }) do
		local ahead = origin + direction * reach
		local ground = Workspace:Raycast(ahead + Vector3.new(0, 2, 0), Vector3.new(0, -14, 0), rayParams)
		if not ground or isHazard(ground.Instance) then
			return -10
		end
	end
	return 0
end

-- Rays ignore every character (yours, players', bots'). Refreshed each tick.
local function refreshRayFilter()
	local filter = {}
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			filter[#filter + 1] = player.Character
		end
	end
	local folder = Workspace:FindFirstChild("Bots")
	if folder then
		filter[#filter + 1] = folder
	end
	rayParams.FilterDescendantsInstances = filter
end

local function rotateFlat(vector, angle)
	local c, s = math.cos(angle), math.sin(angle)
	return Vector3.new(vector.X * c - vector.Z * s, 0, vector.X * s + vector.Z * c)
end

local function bestDirection(root, want)
	want = flat(want)
	if want.Magnitude < 0.05 then
		return drive.heading or Vector3.new(0, 0, -1)
	end
	want = want.Unit
	-- Clear straight line: take it exactly. A good player runs a clean line to
	-- where they're going, not a staircase of fixed angles.
	if pathScore(root, want) >= 0 then
		drive.detourSide = nil
		return want
	end
	-- Blocked: bend off the line by as little as works, and keep bending to the
	-- same side as last time so it rounds a wall in one smooth arc instead of
	-- flicking left-right.
	local side = drive.detourSide or 0
	local best, bestScore, bestSide = want, -math.huge, side
	for step = 1, 12 do
		local angle = step * math.pi / 12
		for _, sign in ipairs(side >= 0 and { 1, -1 } or { -1, 1 }) do
			local direction = rotateFlat(want, angle * sign).Unit
			local score = pathScore(root, direction)
			if score >= 0 then
				drive.detourSide = sign
				return direction
			end
			score += direction:Dot(want)
			if score > bestScore then
				best, bestScore, bestSide = direction, score, sign
			end
		end
	end
	drive.detourSide = bestSide
	return best
end

-- Some characters report no physics velocity here, so fall back to how far
-- they moved since the last look.
local tracked = setmetatable({}, { __mode = "k" })
local function velocityOf(model, part)
	local physics = flat(part.AssemblyLinearVelocity)
	if physics.Magnitude > 1 and physics.Magnitude < 120 then
		return physics
	end
	local now = os.clock()
	local entry = tracked[model]
	local position = part.Position
	if not entry or entry.part ~= part then
		tracked[model] = { part = part, pos = position, t = now, vel = Vector3.zero }
		return Vector3.zero
	end
	local dt = now - entry.t
	if dt >= 0.05 then
		local raw = flat(position - entry.pos) / dt
		if raw.Magnitude > 120 then
			raw = Vector3.zero
		end
		entry.vel = entry.vel:Lerp(raw, 0.6)
		entry.pos, entry.t = position, now
	end
	return entry.vel
end

-- Smooth steering. Turns in an arc, the way a thumbstick actually moves.
-- A one-frame reverse reads as a spin, so it never snaps the stick around.
local function turnToward(current, desired, maxAngle)
	local angle = math.acos(math.clamp(current:Dot(desired), -1, 1))
	if angle <= maxAngle or angle < 1e-3 then
		return desired
	end
	local sign = (current.X * desired.Z - current.Z * desired.X) >= 0 and 1 or -1
	return rotateFlat(current, maxAngle * sign).Unit
end

local function smoothMove(root, desired, turnRate, reach)
	desired = flat(desired)
	if desired.Magnitude < 0.05 then
		setMove(nil)
		return
	end
	desired = desired.Unit
	local now = os.clock()
	local dt = math.clamp(now - drive.lastAt, 0.01, 0.05)
	drive.lastAt = now
	local heading = drive.heading or desired
	local offFloor = false
	if fallMatters() then
		local floorHit = Workspace:Raycast(root.Position, Vector3.new(0, -9, 0), rayParams)
		local onFloor = floorHit and floorHit.Normal.Y > 0.55 and not isHazard(floorHit.Instance) and root.Position.Y - floorHit.Position.Y < 6
		offFloor = not onFloor
		if onFloor and doomed(floorHit.Instance) then
			-- Standing on a tile that's about to drop: get in toward the middle now.
			local center = shrinkCenter()
			local inward = center and flat(center - root.Position)
			if inward and inward.Magnitude > 1 then
				desired = inward.Unit
				turnRate = math.max(turnRate or 0, 14)
				bot.status = "Floor's dropping, getting off it"
			end
		elseif onFloor and root.AssemblyLinearVelocity.Y > -8 then
			drive.safePos = root.Position
		elseif drive.safePos then
			local back = flat(drive.safePos - root.Position)
			if back.Magnitude > 1.5 then
				desired = back.Unit
				bot.status = "Getting back on the platform"
			end
			local state = movement() and movement().S
			if state and (state.mode == "WallRun" or state.mode == "Air") then
				state.jumpPressedAt = -10
				state.jumpWasHeld = false
			end
		end
	end
	-- Callers pass urgency. A wander stays a slow arc. Closing on someone is allowed
	-- to cut, because at full sprint a lazy turn just circles them.
	local urgent = turnRate or 8
	local rate = math.clamp(1.2 + urgent * 0.28, 1.4, 6)
	if offFloor or (fallMatters() and pathScore(root, heading) <= -10) then
		rate = 7.5
	end
	-- Going for something close (a loose ball, a runner, a downed teammate): an arc
	-- wider than the gap orbits it forever at sprint speed. Turn as tight as it
	-- takes to actually get there, like a player cutting hard to the ball.
	local gap = math.acos(math.clamp(heading:Dot(desired), -1, 1))
	local tight = false
	if reach and reach > 0 and gap > 0.05 then
		local speed = flat(root.AssemblyLinearVelocity).Magnitude
		local needed = speed * 2 * math.sin(math.min(gap, math.pi / 2)) / math.max(reach, 1)
		if needed * 1.3 > rate then
			rate = math.min(needed * 1.3, 16)
			tight = true
		end
	end
	-- Eased turn: swings in quickly, then settles onto the new line without a
	-- visible tick at the end, the way a good player rolls the stick.
	local step = rate * dt
	if not tight then
		step = math.min(step, math.max(gap * (1 - math.exp(-dt * 7)), 0.012))
	end
	heading = turnToward(heading, desired, step)
	local out = heading
	local score = pathScore(root, out)
	if score <= -10 then
		-- Edge ahead: curve off it hard. Only flick the stick if the drop is right
		-- in front of you; further out a hard curve is enough and looks clean.
		heading = turnToward(heading, desired, 4.5 * dt)
		out = heading
		local origin = root.Position
		if not groundUnder(origin, origin + out * 5) then
			out = desired
			heading = desired
		end
	elseif score < 0 then
		heading = turnToward(heading, desired, 3.2 * dt)
		out = heading
	end
	setMove(out)
	drive.heading = heading
end

-- Returns true when it is steering (or you are), false when you'd stand still.
-- Moves every mode shares.
local function steerTo(root, target, closeRange, precise)
	local want = flat(target - root.Position)
	if want.Magnitude < (precise and 0.8 or 2.5) then
		-- Basically there: keep going the same way instead of jittering on top of it.
		if drive.heading then
			smoothMove(root, drive.heading, 6)
		end
		return
	end
	local direct = want.Magnitude < (closeRange or 12) and pathScore(root, want.Unit) >= 0
	if not direct then
		smoothMove(root, bestDirection(root, want.Unit), 10)
		return
	end
	-- Close in like a player lining something up: point at it and cancel the
	-- sideways drift your momentum carries, so you run straight through the spot
	-- instead of swinging past it and circling back.
	local unit = want.Unit
	local velocity = flat(root.AssemblyLinearVelocity)
	local sideways = velocity - unit * velocity:Dot(unit)
	local aim = unit * math.max(velocity.Magnitude, 16) - sideways * 1.3
	smoothMove(root, aim.Magnitude > 0.05 and aim or want, 14, want.Magnitude)
end

-- F / left click. The game works out who is grabbable (GrabTarget) in every mode.
local function pressGrab(mod, now, force)
	if not (mod and type(mod.TryGrab) == "function" and mod.GrabEnabled == true) then
		return false
	end
	if now < (bot.grabAt or 0) or (mod.GrabTarget == nil and not force) then
		return false
	end
	bot.grabAt = now + 0.3
	pcall(mod.TryGrab)
	return true
end

-- Infection items (soda, smoke, banana, snowball, spring). G is the game's
-- use key; the server takes the aim. Banana drops behind you, snowball goes
-- where this points.
local function useItem(aim, now)
	if now < (bot.itemAt or 0) or LocalPlayer:GetAttribute("AAAItem") == nil then
		return false
	end
	local event = remote("ItemUse")
	if not event then
		return false
	end
	bot.itemAt = now + 1.2
	pcall(event.FireServer, event, aim)
	return true
end

-- Pick the right moment for whatever item you hold. Snowball (range 70,
-- slows them 2.5 s) gets thrown with a lead; Banana drops behind you when
-- they're on your back; Smoke (can't be tagged 1.5 s) right before they reach
-- you; Soda/Spring to get away (runner) or close the gap (infected).
local function smartItem(root, now, chasing, targetRoot, targetVel, distance)
	local item = LocalPlayer:GetAttribute("AAAItem")
	if item == nil or not targetRoot or now < (bot.itemAt or 0) then
		return false
	end
	item = tostring(item)
	local line = flat(targetRoot.Position - root.Position)
	if line.Magnitude < 0.1 then
		return false
	end
	-- How hard they're coming at you (runner) or getting away (infected).
	local closing = -flat(targetVel):Dot(line.Unit)
	local fire = false
	local aim = line.Unit
	if item == "Snowball" then
		if distance < 60 and distance > 4 and (chasing or distance < 30 or closing > 4) then
			local lead = flat(targetRoot.Position + targetVel * math.clamp(distance / 80, 0.1, 0.7) - root.Position)
			aim = lead.Magnitude > 0.1 and lead.Unit or aim
			fire = true
		end
	elseif item == "Banana" then
		local behind = flat(root.AssemblyLinearVelocity):Dot(line) < 0
		fire = (chasing and distance < 25) or (not chasing and distance < 16 and behind)
	elseif item == "Smoke" then
		fire = chasing or (distance < 7 and closing > 2)
	elseif item == "Soda" then
		fire = (chasing and distance > 8 and distance < 45) or (not chasing and distance < 16 and closing > 2)
	elseif item == "Spring" then
		fire = (chasing and distance > 10 and distance < 30) or (not chasing and distance < 12)
	else
		fire = distance < 20
	end
	if fire and useItem(aim, now) then
		noteActivity("Used " .. item)
		return true
	end
	return false
end

local function closestPickup(root, maxDistance)
	local folder = Workspace:FindFirstChild("AAAPickups")
	if not folder then
		return nil
	end
	-- Some pickups sit up on ledges. Skip ones you can't reach, and give up on
	-- one you've chased for 2.5 s without getting closer (no circling it).
	local now = os.clock()
	bot.pickupBan = bot.pickupBan or {}
	local limit = maxDistance or 36
	local best, bestDistance, bestChild = nil, math.huge, nil
	for _, child in ipairs(folder:GetChildren()) do
		local pos = child:IsA("BasePart") and child.Position or child:GetPivot().Position
		local distance = flat(pos - root.Position).Magnitude
		local reachable = math.abs(pos.Y - root.Position.Y) < 7
		-- The one you're already going for counts as closer, so you don't flip
		-- between it and something else every few frames.
		local score = child == bot.pickupChild and distance - 25 or distance
		if reachable and now >= (bot.pickupBan[child] or 0) and score < limit and score < bestDistance then
			best, bestDistance, bestChild = pos, distance, child
		end
	end
	if not bestChild then
		bot.pickupChild = nil
		return nil
	end
	if bot.pickupChild ~= bestChild then
		bot.pickupChild, bot.pickupSince, bot.pickupBest = bestChild, now, bestDistance
	elseif bestDistance < bot.pickupBest - 3 then
		bot.pickupSince, bot.pickupBest = now, bestDistance
	elseif now - bot.pickupSince > 2.5 then
		bot.pickupBan[bestChild] = now + 15
		bot.pickupChild = nil
		return nil
	end
	return best
end

-- Ankle breaker. The game breaks the chaser's ankles when they commit at you
-- (closing fast, inside ~8 studs) and you change direction by 46°+ and keep
-- your speed. Breaks inside 4 s of each other are a combo (bonus ankles).
-- Q picks the move from the way you steer: sideways = Crossover, forward =
-- Hesi, back = Stepback. E = Spin. A sharp turn at speed = Cut (chains for a
-- burst within 0.5 s). So each move here is: steer a way, press the key.
local COMBOS = {
	{ name = "Crossover → Cut back", steps = { { "cross", 1 }, { "cut", -1, 0.26 } }, headOn = true },
	{ name = "Hesi → Crossover", steps = { { "hesi" }, { "cross", 1, 0.9 } }, headOn = true },
	{ name = "Spin → Cut", steps = { { "spin", 1 }, { "cut", 1, 0.36 } }, lunge = true },
	{ name = "Double Crossover", steps = { { "cross", 1 }, { "cross", -1, 0.9 } }, headOn = true },
	{ name = "Stepback → Crossover", steps = { { "stepback" }, { "cross", 1, 0.9 } }, lunge = true },
	{ name = "Crossover → Spin", steps = { { "cross", 1 }, { "spin", -1, 0.9 } } },
	{ name = "Triple Cut", steps = { { "cut", 1 }, { "cut", -1, 0.3 }, { "cut", 1, 0.3 } } },
	{ name = "Slide Under", steps = { { "slide" } }, lunge = true, headOn = true, weight = 1.3, needSpeed = 14 },
	-- v1.4.1 runner combos
	{ name = "Killer Crossover", steps = { { "cross", 1 }, { "cross", -1, 0.9 }, { "cut", 1, 0.28 } }, headOn = true },
	{ name = "Hesi → Spin", steps = { { "hesi" }, { "spin", 1, 0.9 } }, headOn = true },
	{ name = "Stepback → Spin", steps = { { "stepback" }, { "spin", 1, 0.9 } }, lunge = true },
	{ name = "Spin → Crossover → Cut", steps = { { "spin", 1 }, { "cross", -1, 0.9 }, { "cut", 1, 0.28 } } },
	{ name = "Hesi → Stepback → Crossover", steps = { { "hesi" }, { "stepback", 1, 0.9 }, { "cross", 1, 0.9 } }, headOn = true },
	{ name = "Crossover → Reverse", steps = { { "cross", 1 }, { "reverse", 1, 0.3 } }, lunge = true },
	{ name = "Cut → Reverse", steps = { { "cut", 1 }, { "reverse", -1, 0.32 } }, lunge = true },
	{ name = "Crossover → Slide", steps = { { "cross", 1 }, { "slide", 1, 0.34 } }, needSpeed = 14 },
	{ name = "Stepback → Cut", steps = { { "stepback" }, { "cut", 1, 0.3 } } },
	{ name = "Double Spin", steps = { { "spin", 1 }, { "spin", -1, 0.9 } }, lunge = true, weight = 0.7 },
	-- Infection: use your item in the middle of the move.
	{ name = "Crossover → Soda Burst", steps = { { "cross", 1 }, { "item", 1, 0.2 }, { "cut", 1, 0.25 } }, needItem = "Soda", weight = 2.2 },
	{ name = "Smoke → Spin", steps = { { "item" }, { "spin", 1, 0.15 } }, needItem = "Smoke", weight = 2.2 },
	{ name = "Banana Crossover", steps = { { "cross", 1 }, { "item", 1, 0.25 } }, needItem = "Banana", weight = 2.2 },
}

local combo = { active = false, i = 1, nextAt = 0, side = 1, lastIndex = 0, lastEndAt = 0, encounter = nil, encounterAt = 0, ttc = 0.4, skip = false, name = nil, lastName = nil, lastAt = 0 }

local function moveClock(mod)
	local state = mod and mod.S
	return os.clock() - (state and state.timeDebt or 0)
end

local function myForward(root)
	local velocity = flat(root.AssemblyLinearVelocity)
	if velocity.Magnitude > 2 then
		return velocity.Unit
	end
	local look = flat(root.CFrame.LookVector)
	return look.Magnitude > 0.01 and look.Unit or Vector3.new(0, 0, -1)
end

local function holdDirection(root, direction, seconds, now)
	if pathScore(root, direction) <= -10 then
		direction = bestDirection(root, direction)
	end
	bot.cutDir = direction
	bot.cutUntil = now + seconds
end

-- Nothing to do: jog a straight line for a few seconds, then pick a new one.
-- (Bending the way you're already going a little every frame is a circle.)
-- Bias leans the new line a way (away from danger, toward the middle).
local function wanderDir(root, bias, now)
	local current = drive.wanderDir
	if not current or now >= (drive.wanderUntil or 0) or pathScore(root, current) < 0 then
		local pick = rotateFlat(drive.heading or myForward(root), (math.random() - 0.5) * math.rad(110))
		if bias and bias.Magnitude > 0.05 then
			pick = (pick.Unit + bias).Unit
		end
		drive.wanderDir = bestDirection(root, pick)
		drive.wanderUntil = now + 2.5 + math.random() * 3
	end
	return drive.wanderDir
end

-- One move of a combo. Returns false if it has to wait (juke cooldown).
local function comboStep(step, root, mod, now, userControl)
	local kind, relative = step[1], step[2] or 1
	local side = combo.side * relative
	local forward = myForward(root)
	local right = Vector3.new(-forward.Z, 0, forward.X)
	local state = mod.S
	local steer = STATE.autoPlay == true and not userControl
	local isJuke = kind == "cross" or kind == "hesi" or kind == "stepback" or kind == "spin"
	if isJuke and state and type(state.jukeReadyAt) == "number" and moveClock(mod) < state.jukeReadyAt then
		return false
	end
	if kind == "cross" then
		if steer then
			setMove(right * side)
		end
		pcall(mod.DemoJuke, "Juke")
		if steer then
			holdDirection(root, (right * side * 0.8 + forward * 0.6).Unit, 0.45, now)
		end
	elseif kind == "hesi" then
		if steer then
			setMove(forward)
		end
		pcall(mod.DemoJuke, "Juke")
		if steer then
			holdDirection(root, forward, 0.3, now)
		end
	elseif kind == "stepback" then
		if steer then
			setMove(-forward)
		end
		pcall(mod.DemoJuke, "Juke")
		if steer then
			holdDirection(root, right * side, 0.4, now)
		end
	elseif kind == "spin" then
		if steer then
			setMove(right * side)
		end
		pcall(mod.DemoJuke, "Spin")
		if steer then
			holdDirection(root, (right * side * 0.7 + forward * 0.7).Unit, 0.45, now)
		end
	elseif kind == "cut" then
		if not steer then
			return true
		end
		local exit = rotateFlat(forward, math.rad(68 + math.random() * 24) * side).Unit
		setMove(exit)
		holdDirection(root, exit, 0.32 + math.random() * 0.1, now)
	elseif kind == "reverse" then
		-- A hard plant back the other way (130°+ = the game's Reverse, with a
		-- burst). Bend it to whichever side goes past them, not into them.
		if not steer then
			return true
		end
		local angle = math.rad(138 + math.random() * 14)
		local toThreat = combo.threatRoot and combo.threatRoot.Parent and flat(combo.threatRoot.Position - root.Position)
		local best, bestScore = nil, -math.huge
		for _, s in ipairs({ side, -side }) do
			local exit = rotateFlat(forward, angle * s).Unit
			local score = pathScore(root, exit) + (s == side and 0.3 or 0)
			if toThreat and toThreat.Magnitude > 0.1 then
				score -= exit:Dot(toThreat.Unit) * 2
			end
			if score > bestScore then
				best, bestScore = exit, score
			end
		end
		setMove(best)
		holdDirection(root, best, 0.38 + math.random() * 0.08, now)
	elseif kind == "item" then
		-- Use the held item mid-move (Soda burst, Smoke shield, Banana drop).
		local aim = steer and bot.cutDir or forward
		local event = remote("ItemUse")
		if event and LocalPlayer:GetAttribute("AAAItem") ~= nil then
			bot.itemAt = os.clock() + 1.2
			local item = tostring(LocalPlayer:GetAttribute("AAAItem"))
			pcall(event.FireServer, event, aim)
			noteActivity("Used " .. item .. " in a combo")
		end
	elseif kind == "slide" or kind == "through" or kind == "poster" then
		local aim = combo.aim
		if not aim or aim.Magnitude < 0.05 then
			aim = forward
		else
			aim = flat(aim)
			aim = aim.Magnitude > 0.05 and aim.Unit or forward
		end
		if kind == "poster" then
			if state then
				state.jumpPressedAt = moveClock(mod)
			end
			if steer then
				setMove(aim)
				holdDirection(root, aim, 0.4, now)
			end
		else
			-- A slide aimed through someone who is facing you is a nutmeg.
			-- The game locks onto their legs and plays it. Anywhere else it is a slide under.
			if state then
				state.slideRequestAt = moveClock(mod)
				state.slideHeld = true
				task.delay(kind == "through" and 0.6 or (0.45 + math.random() * 0.15), function()
					state.slideHeld = false
				end)
			end
			if steer then
				setMove(aim)
				holdDirection(root, aim, kind == "through" and 0.62 or 0.55, now)
			end
		end
	end
	if isJuke then
		stats.jukes += 1
	end
	return true
end

local function pickCombo(root, threatRoot, threatVel)
	local forward = myForward(root)
	local toThreat = flat(threatRoot.Position - root.Position)
	local headOn = toThreat.Magnitude > 0.1 and forward:Dot(toThreat.Unit) > 0.25
	local lunging = threatVel.Magnitude >= 24
	local mySpeed = flat(root.AssemblyLinearVelocity).Magnitude
	-- Side: the exit that leads away from them and into open floor.
	local right = Vector3.new(-forward.Z, 0, forward.X)
	local side, sideScore = 1, -math.huge
	for _, s in ipairs({ 1, -1 }) do
		local exit = (right * s * 0.8 + forward * 0.6).Unit
		local score = pathScore(root, exit) + (toThreat.Magnitude > 0.1 and -exit:Dot(toThreat.Unit) * 1.5 or 0) + math.random() * 0.5
		if score > sideScore then
			side, sideScore = s, score
		end
	end
	-- Weighted pick that fits the situation, never the same one twice in a row.
	local total, pool = 0, {}
	for index, entry in ipairs(COMBOS) do
		local weight = entry.weight or 1
		if entry.headOn and headOn then
			weight *= 1.8
		end
		if entry.lunge and lunging then
			weight *= 1.8
		end
		if entry.needSpeed and mySpeed < entry.needSpeed then
			weight = 0
		end
		if entry.needItem and tostring(LocalPlayer:GetAttribute("AAAItem")) ~= entry.needItem then
			weight = 0
		end
		if index == combo.lastIndex then
			weight *= 0.1
		end
		total += weight
		pool[#pool + 1] = { index, weight }
	end
	local roll = math.random() * total
	for _, item in ipairs(pool) do
		roll -= item[2]
		if roll <= 0 then
			return item[1], side
		end
	end
	return 1, side
end

-- Watches the closest threat and runs combos on it with human timing.
local function ankleBreaker(root, mod, now, userControl, threatModel, threatRoot, threatVel)
	if STATE.autoJuke ~= true or not mod or type(mod.DemoJuke) ~= "function" then
		return false
	end
	if combo.active then
		local stillThere = threatRoot and flat(threatRoot.Position - root.Position).Magnitude < 14
		if not stillThere and combo.i > 1 then
			combo.active = false
			combo.lastEndAt = now
			return false
		end
		if now >= combo.nextAt then
			local step = combo.steps[combo.i]
			if comboStep(step, root, mod, now, userControl) then
				combo.i += 1
				local nextStep = combo.steps[combo.i]
				if nextStep then
					combo.nextAt = now + (nextStep[3] or 0.3) + (math.random() - 0.5) * 0.08
				else
					combo.active = false
					combo.lastEndAt = now
				end
			else
				combo.nextAt = now + 0.03
			end
		end
		return true
	end
	if not threatRoot then
		return false
	end
	local toMe = flat(root.Position - threatRoot.Position)
	local distance = toMe.Magnitude
	local closing = distance > 0.1 and flat(threatVel - root.AssemblyLinearVelocity):Dot(toMe.Unit) or 0
	-- New encounter: roll this one's reaction timing, like a person would vary.
	if combo.encounter ~= threatModel or now - combo.encounterAt > 3 then
		combo.encounter = threatModel
		combo.encounterAt = now
		combo.ttc = 0.28 + math.random() * 0.2
		combo.skip = math.random() < 0.05
	end
	if combo.skip or now - combo.lastEndAt < 0.3 then
		return false
	end
	if distance > 9 or closing < 4 or threatVel.Magnitude < 10 then
		return false
	end
	local timeToContact = distance / math.max(closing, 0.1)
	if timeToContact > combo.ttc and distance > 2.6 then
		return false
	end
	-- The embarrassing ones. A slide straight through someone facing you is a
	-- nutmeg. A jump over a commit is a poster. Pass the Bomb never runs at
	-- the holder just to style on them.
	local modeNow = roundAttr("Mode")
	local toThem = flat(threatRoot.Position - root.Position)
	local mySpeed = flat(root.AssemblyLinearVelocity).Magnitude
	local theirLook = flat(threatRoot.CFrame.LookVector)
	local facingUs = toThem.Magnitude > 0.5 and theirLook.Magnitude > 0.1 and theirLook.Unit:Dot(-toThem.Unit) > 0.4
	local lane = toThem.Magnitude > 0.5 and pathScore(root, toThem.Unit) or -10
	local canStyle = modeNow ~= "BombTag" and now - (combo.specialAt or 0) > 2.8 and lane > -10
	if canStyle and mySpeed >= 13 and distance < 8 and distance > 2.2 then
		local specialName, specialStep = nil, nil
		if facingUs then
			specialName, specialStep = "Through the legs", "through"
		elseif closing >= 6 and distance < 6.5 then
			specialName, specialStep = "Poster", "poster"
		end
		if specialName then
			combo.active = true
			combo.i = 1
			combo.steps = { { specialStep } }
			combo.side = 1
			combo.aim = toThem
			combo.nextAt = now
			combo.name = specialName
			combo.lastName = specialName
			combo.lastAt = now
			combo.specialAt = now
			stats.combos = (stats.combos or 0) + 1
			return true
		end
	end
	local index, side = pickCombo(root, threatRoot, threatVel)
	local chosen = COMBOS[index]
	combo.active = true
	combo.i = 1
	combo.steps = chosen.steps
	combo.side = side
	combo.aim = nil
	combo.threatRoot = threatRoot
	combo.lastIndex = index
	combo.nextAt = now
	combo.name = chosen.name
	combo.lastName = chosen.name
	combo.lastAt = now
	stats.combos = (stats.combos or 0) + 1
	return true
end

-- Old name, used by the special modes.
local function jukeFrom(root, mod, now, userControl, threatRoot, threatVel, threatModel)
	return ankleBreaker(root, mod, now, userControl, threatModel or (threatRoot and threatRoot.Parent), threatRoot, threatVel)
end

-- The closest of a list (within this arena), with its speed.
local function closest(root, list)
	local best, bestDistance, bestVel = nil, math.huge, Vector3.zero
	for _, other in ipairs(list) do
		local distance = flat(other.root.Position - root.Position).Magnitude
		if distance < bestDistance and distance < 400 then
			best, bestDistance = other, distance
		end
	end
	if best then
		bestVel = velocityOf(best.model, best.root)
	end
	return best, bestDistance, bestVel
end

local function fleeFrom(root, list, range)
	local away = Vector3.zero
	for _, other in ipairs(list) do
		local offset = flat(root.Position - other.root.Position)
		local distance = offset.Magnitude
		if distance < range and distance > 0.1 then
			away += offset.Unit / math.max(distance, 4)
		end
	end
	if away.Magnitude < 1e-4 then
		return false
	end
	smoothMove(root, bestDirection(root, away.Unit), 9)
	return true
end

-- Sports: basketball or football in your arena. The ball's Carrier says who has it.
local sport = { stealAt = 0, stealTry = 0, enemyHad = false, shootAt = 0, passAt = 0, shooting = false, lastDist = math.huge, progressAt = 0 }
local function sportArena()
	local private = LocalPlayer:GetAttribute("PrivateArena")
	if type(private) == "string" then
		local folder = Workspace:FindFirstChild("PrivateArenas")
		local arena = folder and folder:FindFirstChild(private)
		if arena then
			return arena
		end
	end
	return Workspace:FindFirstChild("Arena")
end

local function sportShoot(direction, kind, dunk)
	local event = remote("Sport")
	if not event then
		return
	end
	stats.shots = (stats.shots or 0) + 1
	if dunk then
		pcall(event.FireServer, event, "Shoot", direction, nil, "dunk")
		local mod = movement()
		if mod and mod.Action then
			pcall(function()
				mod.Action:Fire("Dunk", direction, true)
			end)
		end
		return
	end
	if kind == "Football" then
		pcall(event.FireServer, event, "Shoot", direction, 0.08)
		return
	end
	-- Basketball jump shot: the game times the meter from ShootStart, and a
	-- 0.45 s hold is a perfect release.
	sport.shooting = true
	task.spawn(function()
		local mod = movement()
		if mod and type(mod.ShotJump) == "function" then
			pcall(mod.ShotJump)
		end
		pcall(event.FireServer, event, "ShootStart")
		task.wait(tonumber(cfg("Sport", "Basketball", "ReleaseTime")) or 0.45)
		pcall(event.FireServer, event, "Shoot", direction, tonumber(cfg("Sport", "Basketball", "ReleaseTime")) or 0.45)
		task.wait(0.3)
		sport.shooting = false
	end)
end

local function sportLogic(root, mod, now, userControl)
	local arena = sportArena()
	local ball = arena and arena:FindFirstChild("SportBall", true)
	local team = LocalPlayer:GetAttribute("SportTeam") or (LocalPlayer.Character and LocalPlayer.Character:GetAttribute("SportTeam"))
	if not ball or not team then
		bot.status = "Sports: waiting for the ball"
		return false
	end
	local kind = ball:GetAttribute("Sport") or "Basketball"
	local label = kind == "Football" and "Football" or "Basketball"
	local goal = arena:FindFirstChild("Goal" .. tostring(3 - team), true)
	local holder = ball:FindFirstChild("Carrier")
	local carrier = holder and holder.Value
	local ballPos = ball:IsA("BasePart") and ball.Position or ball:GetPivot().Position
	local char = LocalPlayer.Character
	local playing = STATE.autoPlay == true and not userControl
	local event = remote("Sport")

	-- Only count a steal when the ball actually ends up yours (a swipe can miss,
	-- or knock it loose and someone else grabs it).
	local carrierTeam = carrier and carrier:GetAttribute("SportTeam")
	if carrier == char and sport.enemyHad and now - (sport.stealTry or 0) < 2.5 then
		stats.steals = (stats.steals or 0) + 1
		sport.stealTry = 0
		noteActivity("Stole the ball")
	end
	if carrier ~= nil then
		sport.enemyHad = carrierTeam ~= nil and carrierTeam ~= team
	end

	if carrier == char and goal then
		local toGoal = flat(goal.Position - root.Position)
		local distance = toGoal.Magnitude
		local direction = distance > 0.1 and toGoal.Unit or flat(root.CFrame.LookVector).Unit
		-- Defenders closing in: juke them (that's an ankle break too).
		local defenders = {}
		for _, other in ipairs(others()) do
			if other.model:GetAttribute("SportTeam") ~= nil and other.model:GetAttribute("SportTeam") ~= team then
				defenders[#defenders + 1] = other
			end
		end
		local defender, defenderDistance, defenderVel = closest(root, defenders)
		jukeFrom(root, mod, now, userControl, defender and defender.root, defenderVel)
		if STATE.autoPlay ~= true then
			bot.status = label .. ": you have the ball"
			return userControl
		end
		if distance < sport.lastDist - 1.5 then
			sport.progressAt = now
		end
		sport.lastDist = math.min(sport.lastDist, distance)
		local stuck = now - sport.progressAt > 2.5
		local open = (defenderDistance or 999) > 11
		-- Pass to a teammate who is clearly closer to the goal and not marked.
		local maxPass = tonumber(cfg("Sport", "MaxPassDistance")) or 90
		local mate, mateGain = nil, 16
		for _, other in ipairs(others()) do
			if other.model:GetAttribute("SportTeam") == team and not other.frozen then
				local apart = flat(other.root.Position - root.Position).Magnitude
				local theirGoal = flat(goal.Position - other.root.Position).Magnitude
				if apart > 8 and apart < maxPass and distance - theirGoal > mateGain then
					local marked = false
					for _, def in ipairs(defenders) do
						if flat(def.root.Position - other.root.Position).Magnitude < 7 then
							marked = true
							break
						end
					end
					if not marked then
						mate, mateGain = other, distance - theirGoal
					end
				end
			end
		end
		if mate and event and (not open or stuck or mateGain >= 40) and now >= sport.passAt and not (bot.cutDir and now < bot.cutUntil) then
			sport.passAt = now + 0.7
			local passDir = flat(mate.root.Position - root.Position)
			passDir = passDir.Magnitude > 0.1 and passDir.Unit or direction
			pcall(event.FireServer, event, "Pass", passDir, mate.model)
			bot.status = string.format("%s: passing to %s", label, mate.name)
			return playing or userControl
		end
		if not sport.shooting and now >= sport.shootAt then
			local dunkRange = (tonumber(ball:GetAttribute("DunkReach")) or 7) - 1.5
			local threeRange = tonumber(cfg("Sport", "Basketball", "ThreeRange")) or 27
			if kind ~= "Football" and distance <= dunkRange then
				sport.shootAt = now + 1.2
				sportShoot(direction, kind, true)
			elseif kind == "Football" and (distance <= 24 or (open and distance <= 36) or (stuck and distance <= 40)) then
				sport.shootAt = now + 1.2
				sportShoot(direction, kind, false)
			elseif kind ~= "Football" and open and distance <= threeRange and distance > dunkRange + 6 then
				sport.shootAt = now + 1.6
				sportShoot(direction, kind, false)
				bot.status = "Basketball: open three"
			elseif kind ~= "Football" and stuck and distance <= 24 then
				sport.shootAt = now + 1.5
				sportShoot(direction, kind, false)
			end
		end
		bot.status = string.format("%s: driving to the %s (%d studs)", label, kind == "Football" and "goal" or "hoop", distance)
		if playing and not (bot.cutDir and now < bot.cutUntil) then
			steerTo(root, goal.Position, 8)
		end
		return playing or userControl
	end
	sport.lastDist, sport.progressAt = math.huge, now

	if carrier ~= nil and carrier:GetAttribute("SportTeam") ~= nil and carrier:GetAttribute("SportTeam") ~= team then
		-- They have it: run at the carrier and steal.
		local carrierRoot = carrier:FindFirstChild("HumanoidRootPart")
		if carrierRoot then
			local distance = flat(carrierRoot.Position - root.Position).Magnitude
			bot.status = string.format("%s: defending %s (%d studs)", label, carrier.Name, distance)
			if playing then
				steerTo(root, carrierRoot.Position + velocityOf(carrier, carrierRoot) * 0.25, 12)
			end
			local reach = tonumber(cfg("Sport", "SwipeRange")) or 3.6
			if STATE.autoPlay == true and event and distance <= reach + 0.4 and now >= sport.stealAt then
				sport.stealAt = now + (tonumber(cfg("Sport", "SwipeCooldown")) or 1.05) + 0.05
				local direction = flat(carrierRoot.Position - root.Position)
				direction = direction.Magnitude > 0.01 and direction.Unit or Vector3.new(0, 0, 1)
				pcall(event.FireServer, event, "Steal", direction)
				if mod and mod.Action then
					pcall(function()
						mod.Action:Fire(kind == "Football" and "Tag" or "Grab", direction, false)
					end)
				end
				sport.stealTry = now
			end
			return playing or userControl
		end
	end

	if carrier ~= nil and goal then
		-- A teammate has it: get open near their hoop.
		local carrierRoot = carrier:FindFirstChild("HumanoidRootPart")
		local spot = goal.Position + flat(root.Position - goal.Position).Unit * 14
		if carrierRoot then
			local side = flat(goal.Position - carrierRoot.Position)
			if side.Magnitude > 1 then
				spot = goal.Position - side.Unit * 12 + Vector3.new(-side.Unit.Z, 0, side.Unit.X) * 8
			end
		end
		bot.status = label .. ": teammate has it, getting open"
		if playing and flat(spot - root.Position).Magnitude > 4 then
			steerTo(root, spot, 10)
			return true
		end
		return userControl
	end

	-- Ball in the air (a shot, a rim rattle, a pass): the game stores the whole
	-- flight on the ball, so go to where it comes down and wait there like a
	-- player boxing out, instead of chasing its shadow around the rim.
	local landing = nil
	if ball:GetAttribute("State") == "flight" then
		local p0, v0 = ball:GetAttribute("FlightP0"), ball:GetAttribute("FlightV0")
		local dur, g = tonumber(ball:GetAttribute("FlightDur")), tonumber(ball:GetAttribute("FlightG"))
		if typeof(p0) == "Vector3" and typeof(v0) == "Vector3" and dur and g then
			landing = p0 + v0 * dur - Vector3.new(0, 0.5 * g * dur * dur, 0)
		end
	end
	local spot = landing or ballPos
	local gap = flat(spot - root.Position).Magnitude
	if landing then
		bot.status = string.format("%s: going to the rebound (%d studs)", label, gap)
	else
		bot.status = string.format("%s: going for the loose ball (%d studs)", label, gap)
	end
	if playing then
		if landing and gap < 2.5 then
			setMove(nil)
			return true
		end
		-- Pickup only counts within a few studs of your middle and the ball sits on
		-- the floor, so run right over it.
		steerTo(root, spot, 40, true)
		return true
	end
	return userControl
end

-- Shadow Hunt: the game puts a highlight called AAAHuntTarget on your target.
local hunt = { mark = nil, lookAt = 0 }
local function huntTarget()
	local mark = hunt.mark
	if not (mark and mark.Parent) and os.clock() >= hunt.lookAt then
		hunt.lookAt = os.clock() + 1
		mark = nil
		local places = { Workspace.CurrentCamera, LocalPlayer:FindFirstChildOfClass("PlayerGui") }
		for _, other in ipairs(others()) do
			places[#places + 1] = other.model
		end
		for _, place in ipairs(places) do
			local found = place and place:FindFirstChild("AAAHuntTarget", true)
			if found then
				mark = found
				break
			end
		end
		hunt.mark = mark
	end
	if not (mark and mark.Parent) then
		return nil
	end
	local model = (mark:IsA("Highlight") and mark.Adornee) or mark.Parent
	if model and not model:IsA("Model") then
		model = model:FindFirstAncestorOfClass("Model")
	end
	return model
end

-- Everyone else, as enemies: other team when there are teams, everyone otherwise.
local function enemies()
	local char = LocalPlayer.Character
	local myTeam = char and (char:GetAttribute("DuelTeam") or char:GetAttribute("SportTeam")) or LocalPlayer:GetAttribute("DuelTeam")
	local list = {}
	for _, other in ipairs(others()) do
		local theirTeam = other.model:GetAttribute("DuelTeam") or other.model:GetAttribute("SportTeam")
		if not other.frozen and other.model:GetAttribute("HuntOut") ~= true and other.role ~= "Spectator" and other.role ~= "Out" and (myTeam == nil or theirTeam ~= myTeam) then
			list[#list + 1] = other
		end
	end
	return list
end

-- Modes that aren't plain runner/chaser tag.
local function specialLogic(mode, root, mod, now, userControl)
	local char = LocalPlayer.Character
	if mode == "Sport" or LocalPlayer:GetAttribute("SportTeam") ~= nil then
		return true, sportLogic(root, mod, now, userControl)
	end
	local playing = STATE.autoPlay == true and not userControl
	if combo.active and combo.encounter then
		ankleBreaker(root, mod, now, userControl, combo.encounter, combo.encounter:FindFirstChild("HumanoidRootPart"), Vector3.zero)
	end
	if bot.cutDir and now < bot.cutUntil then
		setMove(bot.cutDir)
		return true, true
	end
	bot.cutDir = nil

	if mode == "ShadowHunt" then
		local list = enemies()
		local target = huntTarget()
		-- Break the person hunting you, not the one you're supposed to tag.
		local hunters = {}
		for _, other in ipairs(list) do
			if other.model ~= target then
				hunters[#hunters + 1] = other
			end
		end
		local threat, _, threatVel = closest(root, hunters)
		jukeFrom(root, mod, now, userControl, threat and threat.root, threatVel)
		local targetRoot = target and target:FindFirstChild("HumanoidRootPart")
		if targetRoot then
			local distance = flat(targetRoot.Position - root.Position).Magnitude
			bot.status = string.format("Shadow Hunt: hunting %s (%d studs)", target.Name, distance)
			if playing then
				steerTo(root, targetRoot.Position + velocityOf(target, targetRoot) * 0.3, 12)
			end
			if STATE.autoPlay == true then
				pressGrab(mod, now, distance < 4)
			end
			return true, playing or userControl
		end
		bot.status = "Shadow Hunt: looking for your target"
		return true, userControl
	end

	if mode == "Tail" then
		local serverTime = Workspace:GetServerTimeNow()
		local tails, chasers = {}, {}
		for _, other in ipairs(enemies()) do
			if other.model:FindFirstChild("AAATail") and (tonumber(other.model:GetAttribute("TailImmuneUntil")) or 0) < serverTime then
				tails[#tails + 1] = other
			end
			chasers[#chasers + 1] = other
		end
		local hasTail = char and char:FindFirstChild("AAATail") ~= nil
		local threat, threatDistance, threatVel = closest(root, chasers)
		if hasTail then
			jukeFrom(root, mod, now, userControl, threat and threat.root, threatVel)
		end
		if STATE.autoPlay == true then
			pressGrab(mod, now, false)
		end
		if hasTail and threat and threatDistance < 22 then
			bot.status = string.format("Glowing Tail: protecting your tail from %s (%d studs)", threat.name, threatDistance)
			if playing then
				fleeFrom(root, chasers, 30)
			end
			return true, playing or userControl
		end
		local target, distance = closest(root, tails)
		if target then
			bot.status = string.format("Glowing Tail: going for %s's tail (%d studs)", target.name, distance)
			if playing then
				-- Grabs only work from behind, so aim for a spot behind them.
				local behind = target.root.Position - flat(target.root.CFrame.LookVector).Unit * (distance > 8 and 4 or 1.5)
				steerTo(root, behind, 12)
			end
			return true, playing or userControl
		end
		bot.status = hasTail and "Glowing Tail: safe, holding your tail" or "Glowing Tail: no tails to steal"
		return true, userControl
	end


-- Anything else (Duels, new modes): if the game lets you tag, chase the other
	-- side and tag; if not, run from them.
	local list = enemies()
	local target, distance, targetVel = closest(root, list)
	if not target then
		return false, false
	end
	local canTag = mod and mod.GrabEnabled == true
	if canTag then
		bot.status = string.format("%s: chasing %s (%d studs)", modeName(mode), target.name, distance)
		if playing then
			steerTo(root, target.root.Position + targetVel * 0.3, 12)
		end
		if STATE.autoPlay == true then
			pressGrab(mod, now, distance < 5)
		end
		return true, playing or userControl
	end
	jukeFrom(root, mod, now, userControl, target.root, targetVel)
	if distance < 45 then
		bot.status = string.format("%s: running from %s (%d studs)", modeName(mode), target.name, distance)
		if playing then
			fleeFrom(root, list, 60)
		end
		return true, playing or userControl
	end
	bot.status = modeName(mode) .. ": safe"
	return true, userControl
end

	-- Chase Tag crossings. A cross is running from one end zone to the other
-- (ZoneA / ZoneB). That is the 300-point score, plus a time bonus. The round
-- is a series of runs: someone is picked, they choose SOLO (they cross alone
-- first) or TOGETHER (everyone goes). The start zone turns deadly, so the
-- runner has to reach the other side. Once you are Safe, stay in that zone.
local chase = { phase = nil, startZone = nil, target = nil, chosen = false, run = 0, choseAt = 0, pickedAt = 0, safeAt = 0 }
local chaseZoneCache = { at = 0, zones = nil }

local function chaseArena()
	local privateRound = LocalPlayer:GetAttribute("PrivateRound") == true and LocalPlayer:GetAttribute("Match") ~= nil
	if privateRound then
		local name = LocalPlayer:GetAttribute("PrivateArena")
		local folder = Workspace:FindFirstChild("PrivateArenas")
		return type(name) == "string" and folder and folder:FindFirstChild(name) or nil
	end
	return Workspace:FindFirstChild("Arena")
end

local function chaseZones()
	local now = os.clock()
	local cached = chaseZoneCache.zones
	if cached and cached.A and cached.A.Parent and cached.B and cached.B.Parent and now - chaseZoneCache.at < 1 then
		return cached
	end
	local arena = chaseArena()
	local _, root = character()
	if not arena or not root then
		return nil
	end
	local best, bestDistance = nil, math.huge
	for _, part in ipairs(arena:GetDescendants()) do
		if part.Name == "ZoneA" and part:IsA("BasePart") and part.Parent then
			local other = part.Parent:FindFirstChild("ZoneB")
			if other and other:IsA("BasePart") then
				local distance = math.min(flat(part.Position - root.Position).Magnitude, flat(other.Position - root.Position).Magnitude)
				if distance < bestDistance then
					best, bestDistance = { A = part, B = other }, distance
				end
			end
		end
	end
	chaseZoneCache.at = now
	chaseZoneCache.zones = best
	return best
end

local function insideZone(zone, position)
	if not zone then
		return false
	end
	local localPos = zone.CFrame:PointToObjectSpace(position)
	return math.abs(localPos.X) <= zone.Size.X * 0.5 and math.abs(localPos.Z) <= zone.Size.Z * 0.5 and localPos.Y > -8 and localPos.Y < 30
end

local function zoneKeyAt(zones, position)
	if insideZone(zones.A, position) then
		return "A"
	end
	if insideZone(zones.B, position) then
		return "B"
	end
	return nil
end

local function otherZoneKey(key)
	if key == "A" then
		return "B"
	end
	if key == "B" then
		return "A"
	end
	return nil
end

-- True when this run is yours to cross: together, or you were the one picked.
local function myCross()
	local phase = chase.phase
	if phase == "Run" then
		return true
	end
	if (phase == "Solo" or phase == "Final") and chase.chosen then
		return true
	end
	return false
end

local function crossDestination(zones, root)
	local key = chase.target
	if key == chase.startZone then
		key = nil
	end
	if key ~= "A" and key ~= "B" then
		key = otherZoneKey(chase.startZone)
	end
	if key ~= "A" and key ~= "B" then
		key = otherZoneKey(zoneKeyAt(zones, root.Position)) or "B"
	end
	return zones[key], key
end

-- Stay inside a zone. Walk back to the middle if you drift, otherwise a small
-- wander so the game does not mark you AFK.
local function holdZone(root, zone)
	local toward = flat(zone.Position - root.Position)
	local room = math.min(zone.Size.X, zone.Size.Z) * 0.35
	if toward.Magnitude > math.max(room, 6) then
		steerTo(root, zone.Position, 10)
		return
	end
	local pull = toward.Magnitude > 0.1 and toward.Unit * math.clamp(toward.Magnitude / math.max(room, 1), 0, 1.5) or nil
	smoothMove(root, wanderDir(root, pull, os.clock()), 3)
end

-- Returns true when Chase Tag movement is handled (cross, hold, or downed).
local function chaseCross(root, threatRoot, threatDistance)
	local char = LocalPlayer.Character
	local downed = char and (char:GetAttribute("Downed") == true or char:HasTag("AAADowned"))
	if downed then
		bot.status = "Downed, waiting for a pickup"
		setMove(nil)
		return true
	end
	local zones = chaseZones()
	if not zones then
		return false
	end
	if LocalPlayer:GetAttribute("Safe") == true then
		local here = zoneKeyAt(zones, root.Position)
		local home = (here and zones[here]) or zones[chase.target] or zones[otherZoneKey(chase.startZone)]
		bot.status = "Crossed in, holding the safe zone"
		if home then
			holdZone(root, home)
		end
		return true
	end
	if not myCross() then
		local homeKey = chase.startZone or zoneKeyAt(zones, root.Position)
		local home = homeKey and zones[homeKey]
		if chase.phase == "Solo" or chase.phase == "Final" then
			bot.status = "Waiting, it is not your run"
		elseif chase.phase == nil then
			return false
		else
			bot.status = "Waiting for the run"
		end
		if home then
			holdZone(root, home)
			return true
		end
		return false
	end
	local dest = crossDestination(zones, root)
	if not dest then
		return false
	end
	local want = flat(dest.Position - root.Position)
	local distance = want.Magnitude
	bot.status = string.format("Crossing to the other side (%d studs)", distance)
	if distance < 4 then
		holdZone(root, dest)
		return true
	end
	-- A chaser in the way: keep going at the zone, but step off their line so
	-- the cross still happens and the ankle breaker gets a clean angle.
	if threatRoot and threatDistance and threatDistance < 16 and threatDistance > 0.1 then
		local away = flat(root.Position - threatRoot.Position)
		local side = Vector3.new(-want.Z, 0, want.X)
		if side.Magnitude > 0.1 then
			local lean = side.Unit:Dot(away)
			if not drive.crossSide or math.abs(lean) > 0.35 then
				drive.crossSide = lean >= 0 and 1 or -1
			end
			want = (want.Unit * 1.4 + side.Unit * drive.crossSide * 0.4).Unit
		end
	else
		drive.crossSide = nil
	end
	smoothMove(root, bestDirection(root, want.Unit), distance < 30 and 12 or 8)
	return true
end

local function chaseChoice(action, value)
	local event = remote("ChaseChoice")
	if not event then
		return false
	end
	return pcall(event.FireServer, event, action, value)
end

-- Chase Tag only lets you pick someone up during a together run, and only from
-- right next to them. Hold it for the revive time, then let go.
local revive = { target = nil, untilAt = 0, sent = false }
local function downedMate(root)
	local best, bestDistance = nil, 14
	local models = {}
	for _, player in ipairs(Players:GetPlayers()) do
		if player.Character then
			models[#models + 1] = player.Character
		end
	end
	local folder = Workspace:FindFirstChild("Bots")
	if folder then
		for _, model in ipairs(folder:GetChildren()) do
			models[#models + 1] = model
		end
	end
	for _, model in ipairs(models) do
		local downed = model ~= LocalPlayer.Character and (model:GetAttribute("Downed") == true or model:HasTag("AAADowned"))
		local part = downed and model:FindFirstChild("HumanoidRootPart")
		if part then
			local distance = flat(part.Position - root.Position).Magnitude
			if distance < bestDistance then
				best, bestDistance = model, distance
			end
		end
	end
	return best, bestDistance
end

local function stepRevive(root, now)
	if chase.phase ~= "Run" or LocalPlayer:GetAttribute("Downed") == true then
		if revive.sent then
			chaseChoice("reviveStop", nil)
			revive.sent = false
		end
		revive.target = nil
		return false
	end
	local holding = revive.sent and now < revive.untilAt and revive.target and revive.target.Parent
	local stillDown = holding and (revive.target:GetAttribute("Downed") == true or revive.target:HasTag("AAADowned"))
	if stillDown then
		local part = revive.target:FindFirstChild("HumanoidRootPart")
		if part then
			steerTo(root, part.Position, 4)
		end
		bot.status = "Picking up " .. revive.target.Name
		return true
	end
	if revive.sent then
		chaseChoice("reviveStop", nil)
		revive.sent = false
		revive.target = nil
	end
	local mate, distance = downedMate(root)
	if not mate then
		return false
	end
	local part = mate:FindFirstChild("HumanoidRootPart")
	if not part then
		return false
	end
	bot.status = "Going to pick up " .. mate.Name
	steerTo(root, part.Position, 4)
	if distance < 5.5 then
		if chaseChoice("revive", mate) then
			revive.sent = true
			revive.target = mate
			revive.untilAt = now + (tonumber(cfg("Modes", "ChaseTag", "ReviveTime")) or 3) + 0.4
			noteActivity("Picking up " .. mate.Name)
		end
	end
	return true
end

local function hookChase()
	local roundEvent = remote("RoundEvent")
	if roundEvent then
		trackConnection(roundEvent.OnClientEvent:Connect(function(mode, packet, privateFlag)
			if mode ~= "ChaseTag" or type(packet) ~= "table" or packet.kind ~= "Phase" then
				return
			end
			local privateRound = LocalPlayer:GetAttribute("PrivateRound") == true and LocalPlayer:GetAttribute("Match") ~= nil
			if (privateFlag == true) ~= privateRound then
				return
			end
			chase.phase = packet.phase
			chase.run = tonumber(packet.run) or chase.run
			if packet.target == "A" or packet.target == "B" then
				chase.target = packet.target
			end
			if packet.startZone == "A" or packet.startZone == "B" then
				chase.startZone = packet.startZone
			end
			if typeof(packet.chosenModel) == "Instance" then
				chase.chosen = packet.chosenModel == LocalPlayer.Character
			end
			if packet.phase == "Intro" then
				chase.chosen = false
				chase.startZone = nil
				chase.target = nil
			end
		end))
	end
	local notify = remote("Notify")
	if notify then
		trackConnection(notify.OnClientEvent:Connect(function(mode, packet)
			if mode ~= "ChaseTag" or type(packet) ~= "table" or STATE.autoPlay ~= true then
				return
			end
			local now = os.clock()
			if packet.kind == "Choose" and now - chase.choseAt > 1.5 then
				chase.choseAt = now
				if chaseChoice("choose", "solo") then
					noteActivity("Chose SOLO, so you cross first")
				end
			elseif packet.kind == "Pick" and type(packet.runners) == "table" and now - chase.pickedAt > 1.5 then
				local mine = LocalPlayer.Name
				local display = LocalPlayer.DisplayName
				local pick = nil
				for _, runner in ipairs(packet.runners) do
					local text = tostring(runner)
					if runner == LocalPlayer or runner == LocalPlayer.Character or text == mine or text == display then
						pick = runner
						break
					end
				end
				if pick ~= nil then
					chase.pickedAt = now
					if chaseChoice("pick", pick) then
						noteActivity("Picked you for the cross")
					end
				end
			end
		end))
	end
	trackConnection(LocalPlayer:GetAttributeChangedSignal("Safe"):Connect(function()
		if LocalPlayer:GetAttribute("Safe") ~= true or roundAttr("Mode") ~= "ChaseTag" then
			return
		end
		local now = os.clock()
		if now - chase.safeAt < 2 then
			return
		end
		chase.safeAt = now
		stats.crossings = (stats.crossings or 0) + 1
		noteActivity("Crossed in")
	end))
end

local function botLogic()
	if roundAttr("State") ~= "Active" or not inRound(LocalPlayer) then
		bot.status = (STATE.autoPlay == true or STATE.autoJuke == true) and "Waiting for your round" or "Off"
		return false
	end
	if STATE.autoPlay ~= true and STATE.autoJuke ~= true then
		bot.status = "Off"
		return false
	end
	local char, root = character()
	local mod = movement()
	if not char or not root then
		return false
	end
	if mod and type(mod.IsStunned) == "function" and mod.IsStunned() then
		bot.status = "Stunned"
		return true
	end
	local now = os.clock()
	if userMoving() then
		bot.userAt = now
	end
	local userControl = now - bot.userAt < 1.5
	local mine = roleOf(LocalPlayer)
	local chasing = CHASER_ROLES[mine] == true
	local mode = roundAttr("Mode")
	if mode == "Sport" or mode == "ShadowHunt" or mode == "Tail" or (not chasing and not RUNNER_ROLES[mine]) then
		if mine == "Out" or mine == "Spectator" then
			bot.status = "You're out this round, waiting for the next one"
			return false
		end
		local handled, steering = specialLogic(mode, root, mod, now, userControl)
		if handled then
			return steering
		end
		bot.status = modeName(mode) .. ": nobody near, keeping you moving"
		return false
	end

	-- Who matters: chasers when you run, runners when you chase.
	local nearest, nearestDistance, nearestRoot, nearestVel = nil, math.huge, nil, Vector3.zero
	local away = Vector3.zero
	for _, other in ipairs(others()) do
		local role = other.role
		local relevant = not other.frozen and ((chasing and RUNNER_ROLES[role]) or (not chasing and CHASER_ROLES[role]))
		local otherRoot = other.root
		local offset = flat(root.Position - otherRoot.Position)
		local distance = offset.Magnitude
		-- Other arenas run their own rounds far away; ignore them.
		if relevant and distance < 400 then
			local otherVel = velocityOf(other.model, otherRoot)
			if distance < nearestDistance then
				nearest, nearestDistance, nearestRoot, nearestVel = other, distance, otherRoot, otherVel
			end
			local notice = mode == "BombTag" and 140 or (mode == "Infection" and 120 or 60)
			if not chasing and distance < notice and distance > 0.1 then
				away += offset.Unit / math.max(distance, 4)
			end
		end
	end

	if chasing then
		if not nearestRoot then
			bot.status = "No runners left"
			return false
		end
		bot.status = (mode == "BombTag" and "Passing the bomb to " or "Chasing ") .. nearest.name .. string.format(" (%d studs)", nearestDistance)
		local steering = userControl
		-- Infected with empty hands and nobody close: grab the powerup on the way.
		local itemPickup = STATE.autoPlay == true and not userControl and mode == "Infection" and LocalPlayer:GetAttribute("AAAItem") == nil and nearestDistance > 28 and closestPickup(root, 30)
		if itemPickup then
			bot.status = "Infected: grabbing a powerup"
			steerTo(root, itemPickup, 40, true)
			steering = true
		elseif STATE.autoPlay == true and not userControl then
			local lead = flat(nearestRoot.Position + nearestVel * 0.35 - root.Position)
			if lead.Magnitude > 0.5 then
				local direct = nearestDistance < 12 and pathScore(root, lead.Unit) >= 0
				smoothMove(root, direct and lead or bestDirection(root, lead.Unit), direct and 15 or 10, direct and lead.Magnitude or nil)
			end
			steering = true
		end
		-- Tagging is the F key / left click: the game's TryGrab grabs whoever it has
		-- lined up (GrabTarget). Press it whenever someone is in reach.
		if STATE.autoPlay == true and mod and type(mod.TryGrab) == "function" and mod.GrabEnabled == true and now >= (bot.grabAt or 0) then
			if mod.GrabTarget ~= nil or nearestDistance < 6 then
				bot.grabAt = now + 0.3
				pcall(mod.TryGrab)
			end
		end
		-- Pounce like a person: not always at the same distance.
		if (bot.pounceRange or 0) <= 0 then
			bot.pounceRange = 6 + math.random() * 2.5
		end
		-- Don't dive when they're cutting. That's how chasers get their own ankles broken.
		local cutting = false
		if nearestRoot and nearestVel.Magnitude > 8 and nearestDistance > 0.1 then
			local line = flat(nearestRoot.Position - root.Position)
			cutting = line.Magnitude > 0.1 and nearestVel.Unit:Dot(line.Unit) < 0.35
		end
		if mode ~= "BombTag" and not cutting and STATE.autoJuke == true and nearestDistance < bot.pounceRange and now >= bot.pounceAt and mod and type(mod.DemoJuke) == "function" then
			bot.pounceRange = 0
			bot.pounceAt = now + 3.6
			pcall(mod.DemoJuke, "Pounce")
		end
		-- Infected: snowball them, soda after them.
		if STATE.autoPlay == true and (mode == "Infection" or mode == "ShadowHunt") then
			smartItem(root, now, true, nearestRoot, nearestVel, nearestDistance)
		end
		return steering
	end

	-- Runner. Break ankles when a chaser commits at you.
	local comboRunning = ankleBreaker(root, mod, now, userControl, nearest and nearest.model, nearestRoot, nearestVel)
	if comboRunning and combo.name then
		bot.status = string.format("Breaking ankles: %s on %s", combo.name, nearest and nearest.name or "them")
	end

	if STATE.autoPlay ~= true or userControl then
		if not comboRunning then
			bot.status = userControl and "You're steering" or "Juking for you"
		end
		return userControl
	end
	if bot.cutDir and now < bot.cutUntil then
		setMove(bot.cutDir)
		return true
	end
	bot.cutDir = nil
	-- Chase Tag: cross end to end when it is your run (300 points). Combos above
	-- still break a chaser who commits on the way.
	if mode == "ChaseTag" and stepRevive(root, now) then
		return true
	end
	if mode == "ChaseTag" and chaseCross(root, nearestRoot, nearestDistance) then
		return true
	end
	-- Flee inside 45 studs, keep fleeing until 58 (no flip-flopping at the edge).
	-- Pass the Bomb: stay well clear. Baiting the holder is how you catch the bomb.
	-- Infection: go at them and break them, unless 3+ infected are on you
	-- (then you'd just get swarmed), so run from a crowd.
	local fleeRange = bot.fleeing and 58 or 45
	local crowd = 0
	if mode == "Infection" then
		for _, other in ipairs(others()) do
			if CHASER_ROLES[other.role] and not other.frozen and flat(other.root.Position - root.Position).Magnitude < 40 then
				crowd += 1
			end
		end
	end
	local bait = STATE.baitChasers == true and mode ~= "BombTag" and (mode ~= "Infection" or crowd < 3)
	if mode == "BombTag" then
		fleeRange = bot.fleeing and 110 or 85
	elseif mode == "Infection" and not bait then
		fleeRange = bot.fleeing and 105 or 80
	elseif bait then
		fleeRange = bot.fleeing and 80 or 70
	end
	bot.fleeing = nearestRoot ~= nil and nearestDistance < fleeRange
	if nearestRoot and nearestDistance < fleeRange and away.Magnitude > 1e-4 then
		local want = away.Unit
		-- Pass the Bomb: running straight away from the bomb ends at the edge, and
		-- the edge is what drops next. Keep a pull toward the middle.
		if mode == "BombTag" then
			local center = shrinkCenter()
			local inward = center and flat(center - root.Position)
			if inward and inward.Magnitude > 12 then
				want = (want + inward.Unit * math.clamp(inward.Magnitude / 50, 0.25, 0.95)).Unit
			end
		end
		-- Bait Chasers: walk up on them at an angle, then run across them so
		-- they commit and you can break them. Never in Pass the Bomb.
		if bait and nearestDistance >= 24 then
			if (bot.baitSide or 0) == 0 then
				bot.baitSide = math.random() < 0.5 and 1 or -1
			end
			want = rotateFlat(want, math.rad(125) * bot.baitSide).Unit
		elseif bait and nearestDistance > 9 and nearestDistance < 24 then
			if (bot.baitSide or 0) == 0 then
				bot.baitSide = math.random() < 0.5 and 1 or -1
			end
			local across = rotateFlat(want, math.rad(62) * bot.baitSide).Unit
			if pathScore(root, across) < 0 then
				bot.baitSide = -bot.baitSide
				across = rotateFlat(want, math.rad(62) * bot.baitSide).Unit
			end
			want = across
		elseif nearestDistance >= 24 then
			bot.baitSide = 0
		end
		if mode == "Infection" or mode == "ShadowHunt" then
			smartItem(root, now, false, nearestRoot, nearestVel, nearestDistance)
		end
		local turn = 7
		if mode == "BombTag" then
			turn = 11
		elseif mode == "Infection" and not bait then
			turn = 13
		end
		smoothMove(root, bestDirection(root, want), turn)
		if not comboRunning then
			local verb = "Running from "
			if mode == "BombTag" then
				verb = "Staying away from the bomb, "
			elseif bait and nearestDistance >= 24 then
				verb = "Going at "
			elseif bait and nearestDistance > 9 and nearestDistance < 24 then
				verb = "Baiting "
			elseif mode == "Infection" then
				verb = crowd >= 3 and "Too many on you, running from " or "Staying clear of "
			end
			bot.status = verb .. nearest.name .. string.format(" (%d studs)", nearestDistance)
		end
		return true
	end
	-- Safe: wander calmly (keeps you moving for the AFK check), drifting away
	-- from the chasers, instead of jogging into the middle of them.
	if mode == "BombTag" and nearestRoot then
		bot.status = "Bomb is far (" .. nearest.name .. string.format(", %d studs)", nearestDistance)
	elseif mode == "Infection" and nearestRoot then
		bot.status = "Infection: clear of " .. nearest.name .. string.format(" (%d studs)", nearestDistance)
	else
		bot.status = nearestRoot and "Safe, chaser far away" or "Safe"
	end
	if STATE.autoPlay == true and not userControl then
		local pickup = mode == "Infection" and LocalPlayer:GetAttribute("AAAItem") == nil and (not nearestRoot or nearestDistance > 35) and closestPickup(root, 45)
		if pickup then
			-- Run straight over it (a lazy turn just orbits it).
			bot.status = "Infection: grabbing a powerup"
			steerTo(root, pickup, 40, true)
			return true
		end
		-- Infection with Bait Chasers: go find someone to cook instead of hiding.
		if mode == "Infection" and bait and nearestRoot then
			local toward = flat(nearestRoot.Position - root.Position)
			if toward.Magnitude > 0.1 then
				bot.status = "Hunting " .. nearest.name .. string.format(" (%d studs)", nearestDistance)
				smoothMove(root, bestDirection(root, rotateFlat(toward.Unit, math.rad(20) * ((bot.baitSide or 0) ~= 0 and bot.baitSide or 1))), 5)
				return true
			end
		end
		local bias = Vector3.zero
		if nearestRoot then
			local awayFrom = flat(root.Position - nearestRoot.Position)
			if awayFrom.Magnitude > 0.1 then
				bias += awayFrom.Unit
			end
		end
		if mode == "BombTag" then
			local center = shrinkCenter()
			local inward = center and flat(center - root.Position)
			if inward and inward.Magnitude > 12 then
				bias += inward.Unit * math.clamp(inward.Magnitude / 40, 0.3, 1.2)
			end
		end
		smoothMove(root, wanderDir(root, bias, now), 4)
		return true
	end
	return false
end

-- The game also sends you back to the lobby if you stand still in a round, so
-- while nothing else is moving you, Stay In Rounds jogs a few steps now and then.
local function keepMoving(now)
	if STATE.stayIn ~= true or roundAttr("State") ~= "Active" or not inRound(LocalPlayer) then
		return false
	end
	local _, root = character()
	if not root then
		return false
	end
	if now < (bot.jogUntil or 0) and bot.jogDir then
		if pathScore(root, bot.jogDir) < 0 then
			bot.jogDir = bestDirection(root, drive.heading or -bot.jogDir)
		end
		smoothMove(root, bot.jogDir, 3)
		return true
	end
	if now >= (bot.jogNext or 0) then
		-- A short jog, bent a little off the way you're already facing.
		local sum, count = Vector3.zero, 0
		for _, other in ipairs(others()) do
			local offset = flat(other.root.Position - root.Position)
			if offset.Magnitude < 300 then
				sum += offset
				count += 1
			end
		end
		local want = drive.heading or myForward(root)
		want = rotateFlat(want, (math.random() - 0.5) * 0.9)
		if count > 0 and (sum / count).Magnitude > 15 then
			want = (want.Unit * 1.4 + (sum / count).Unit).Unit
		end
		bot.jogDir = bestDirection(root, want)
		bot.jogUntil = now + 1.2
		bot.jogNext = now + 6
		smoothMove(root, bot.jogDir, 3)
		return true
	end
	return false
end

local function stepBot()
	STATE.botStatus = bot.status
	local now = os.clock()
	refreshRayFilter()
	if botLogic() then
		return
	end
	if userMoving() or keepMoving(now) then
		return
	end
	releaseBot()
end

-- Count your ankle breaks as they happen.
task.spawn(function()
	local board = LocalPlayer:WaitForChild("leaderstats", 30)
	local breaks = board and board:WaitForChild("Breaks", 30)
	if not breaks then
		return
	end
	local last = tonumber(breaks.Value) or 0
	local conn = breaks.Changed:Connect(function()
		local value = tonumber(breaks.Value) or 0
		if value > last then
			stats.breaks += value - last
			local recent = combo.lastName and os.clock() - combo.lastAt < 2.5
			noteActivity(recent and ("Broke ankles with " .. combo.lastName .. "!") or "Broke someone's ankles!")
		end
		last = value
	end)
	hubCleanup(function()
		conn:Disconnect()
	end)
end)

hookChase()

-- A reload can leave the game's slide key held down, which looks like you never stop sliding.
task.defer(function()
	local mod = movement()
	local state = mod and mod.S
	if state then
		state.slideHeld = false
		state.jumpWasHeld = false
	end
end)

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
		Author = "Fake a Player",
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
		elseif key == "stayIn" and on then
			task.spawn(stepStayIn)
		elseif key == "autoPlay" and not on then
			releaseBot()
		elseif key == "groundFix" then
			task.spawn(stepGroundFix)
		elseif key == "chaserEsp" and not on then
			clearEsp()
		elseif (key == "autoClaim" or key == "autoSpin" or key == "useSavedSpins") and on then
			claims.daily, claims.quests = 0, 0
			spin.next = 0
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
	local playTab = Window:Tab({ Title = "Rounds", Icon = "zap" })
	local rewardsTab = Window:Tab({ Title = "Rewards", Icon = "gift" })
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
	local roundCard = card(homeTab, "Round", "Checking...", "swords", Color3.fromHex("#F472B6"))
	local activityInfo = card(homeTab, "Activity", "Waiting for the next thing the hub does.", "list")

	local botInfo, rewardsInfo
	do
		local playBox = section(playTab, "Auto Play", "zap")
		toggle(playBox, "Auto Play Rounds", "autoPlay", "Plays every mode for you: in Chase Tag it crosses end to end for the 300 point run (picks you, chooses SOLO), runs from chasers and tags runners (Infection, Bomb Tag, Duels), drives to the hoop and dunks, shoots and steals (basketball and football), hunts your Shadow Hunt target, steals Glowing Tails from behind. Bots count too. Press any move key to take over")
		toggle(playBox, "Auto Juke", "autoJuke", "Breaks ankles with real combos (Crossover into Cut back, Hesi into Crossover, Spin into Cut, Double Crossover, Stepback, Triple Cut, Slide Under). Picks the move for how they come at you, times it like a person, never the same combo twice in a row. As the chaser it pounces. Works while you play yourself too")
		toggle(playBox, "Bait Chasers", "baitChasers", "Runs across chasers instead of straight away so they commit at you, then breaks their ankles. More ankle breaks, but riskier")
		toggle(playBox, "No Floating Look", "groundFix", "If your avatar has long legs, everyone else sees you floating in the air pose (the game thinks you're off the ground). This lowers you to normal height so you look like you're running on the floor")
	botInfo = info(playBox, "Status", "Waiting for a round")

		local roundBox = section(playTab, "Staying In", "users")
		toggle(roundBox, "Stay In Rounds", "stayIn", "The game sits you out when you go AFK. This puts you straight back in, so you get the ankles every round gives")
		toggle(roundBox, "Auto Vote Mode", "autoVoteMode", "Votes for your favourite mode whenever it's one of the choices")
		choice(roundBox, "Favourite Mode", "The mode Auto Vote picks", VOTE_OPTIONS, function()
			return STATE.voteMode
		end, function(option)
			STATE.voteMode = option
		end)

		local seeBox = section(playTab, "ESP", "eye")
		toggle(seeBox, "Chaser ESP", "chaserEsp", "Chasers glow red through walls. When you're the chaser, runners glow green")
	end

	do
		local claimBox = section(rewardsTab, "Free Rewards", "gift")
		toggle(claimBox, "Auto Claim Rewards", "autoClaim", "Daily reward, finished quests, the quest bonus, playtime gifts and the group reward (if you're in the group)")
		toggle(claimBox, "Auto Free Spin", "autoSpin", "Spins the wheel every time your free spin is ready (every 12 hours)")
		toggle(claimBox, "Also Use Saved Spins", "useSavedSpins", "Spends the spins you've saved up too, one every few seconds")
		rewardsInfo = info(claimBox, "Rewards", "Checking...")
		button(claimBox, "Claim Everything Now", "Daily, quests, gifts and group reward", "gift", function()
			task.spawn(function()
				local before = stats.claims
				stepClaims(true)
				if stats.claims == before then
					notify("Nothing to claim right now", "")
				end
			end)
		end)
		button(claimBox, "Spin Now", "Uses the free spin, or one saved spin", "rotate-cw", function()
			task.spawn(function()
				if not stepSpin(true) then
					notify("No spins left", "Your free spin comes back every 12 hours")
				end
			end)
		end)
	end

	do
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
			local shareTag = "ZINOOS-FakeAPlayer:"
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
	local startAnkles = tonumber(attr("Aura"))
	local function refresh()
		local elapsed = math.max(0, os.time() - sessionStarted)
		elevate()
		local board = LocalPlayer:FindFirstChild("leaderstats")
		local function boardValue(name)
			local value = board and board:FindFirstChild(name)
			return value and value.Value or 0
		end
		local ankles = tonumber(attr("Aura")) or tonumber(boardValue("Aura")) or 0
		startAnkles = startAnkles or ankles
		STATE.status = RoundState and "Running" or "Waiting for the game"
		setInfo(overview, string.format(
			"Ankles %s  (+%s this session)\nBreaks %s  ·  Wins %s  ·  Level %s %s\nRounds %s  ·  Saved spins %s  ·  Session %s",
			shortNumber(ankles),
			shortNumber(math.max(0, ankles - startAnkles)),
			shortNumber(boardValue("Breaks")),
			shortNumber(boardValue("Wins")),
			tostring(attr("Level") or boardValue("Level")),
			attr("RankTitle") and ("(" .. tostring(attr("RankTitle")) .. ")") or "",
			shortNumber(tonumber(attr("Rounds")) or 0),
			tostring(attr("WheelSpins") or 0),
			clockText(elapsed)
		))
		local name, line = roundText()
		setCardTitle(roundCard, "Round: " .. name)
		setInfo(roundCard, line)
		local lines = {
			string.format("Ankles broken %d  ·  Combos %d  ·  Jukes %d  ·  Crossings %d  ·  Rewards %d  ·  Spins %d", stats.breaks, stats.combos, stats.jukes, stats.crossings or 0, stats.claims, stats.spins),
			string.format("Shots %d  ·  Steals %d  ·  AFK turned off %d  ·  Votes %d", stats.shots, stats.steals, stats.unAfk, stats.votes),
		}
		if STATE.antiAfk == true then
			lines[#lines + 1] = STATE.antiAfkOperational == true and "Anti AFK active" or "Anti AFK waiting for idle"
		end
		for _, item in ipairs(STATE.activity) do
			lines[#lines + 1] = tostring(item)
		end
		setInfo(activityInfo, table.concat(lines, "\n"))
		setInfo(botInfo, tostring(bot.status))

		local now = serverNow()
		local reward = {}
		local freeAt = tonumber(attr("WheelFreeAt")) or 0
		reward[#reward + 1] = "Free spin: " .. (freeAt <= now and "ready" or ("in " .. clockText(freeAt - now)))
		local dailyAt = (tonumber(attr("DailyLast")) or 0) + (tonumber(cfg("Rewards", "DailyCooldown")) or 72000)
		reward[#reward + 1] = "Daily reward: " .. (dailyAt <= now and "ready" or ("in " .. clockText(dailyAt - now))) .. "  ·  Streak " .. tostring(attr("DailyStreak") or 0)
		local data = questData()
		if data and type(data.q) == "table" then
			for _, quest in ipairs(data.q) do
				if type(quest) == "table" then
					reward[#reward + 1] = string.format("%s %s  %s/%s", quest.c == true and "✓" or "•", tostring(quest.t or "Quest"), tostring(quest.p or 0), tostring(quest.g or "?"))
				end
			end
			if data.b == true then
				reward[#reward + 1] = "✓ Quest bonus claimed"
			end
		end
		setInfo(rewardsInfo, table.concat(reward, "\n"))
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
STATE.version = "1.5.0"

if running() then
	elevate()
	local ok, err = xpcall(installHub, debug.traceback)
	if not ok then
		warn("[Zinoos hub] " .. tostring(err))
	end
end

-- Auto Play (fast), then staying in, votes and ESP, then rewards.
task.spawn(function()
	elevate()
	while running() do
		local ok, err = pcall(stepBot)
		if not ok then
			STATE.lastBotError = tostring(err)
		end
		elevate()
		task.wait(0.03)
	end
end)

task.spawn(function()
	elevate()
	while running() do
		pcall(stepStayIn)
		pcall(stepGroundFix)
		pcall(stepVoteMode)
		pcall(stepEsp)
		pcall(hidePausePopup)
		elevate()
		task.wait(1)
	end
end)

task.spawn(function()
	elevate()
	task.wait(5)
	while running() do
		pcall(stepClaims)
		pcall(stepSpin)
		elevate()
		task.wait(5)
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
