-- Zinoos hub for Anime Pixel Legends.
-- Same WindUI window as the other Zinoos games. It keeps your waves on auto at
-- max speed, summons (free + gems, keeping the gems you choose), puts your
-- strongest team in, uses your XP scrolls, grades heroes up with dupes,
-- awakens them, claims every free reward, plays story, raids and the boss
-- rush, hatches and fuses pets, rolls crests, keeps a ramen buff on and runs
-- tavern quests.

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

if game.GameId ~= 10774764208 then
	warn("[Zinoos hub] This only runs in Anime Pixel Legends")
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
if typeof(genv.ZinoosPixelStop) == "function" then
	pcall(genv.ZinoosPixelStop)
	elevate()
end
genv.ZinoosPixelGen = (typeof(genv.ZinoosPixelGen) == "number" and genv.ZinoosPixelGen or 0) + 1
local token = genv.ZinoosPixelGen
local function running()
	return genv.ZinoosPixelGen == token
end

local STATE = {
	_gen = token,
	autoBattle = true,
	maxSpeed = true,
	autoFreeSummon = true,
	autoSummon = true,
	summonCount = "x10",
	keepGems = "10K",
	autoTeam = true,
	teamStyle = "Healer + Tank",
	autoLevel = true,
	autoGrade = true,
	autoAwaken = true,
	autoTrain = true,
	autoClaim = true,
	stopOnMythic = false,
	summonBanner = "Auto",
	autoStory = true,
	autoStars = true,
	autoRaid = true,
	raidBoss = "Rotate",
	krampusRaids = "Rotate",
	raidDiff = "Auto",
	autoRush = true,
	autoElemRush = true,
	elemUseKeys = true,
	elemBosses = "",
	autoHatch = true,
	autoFusePets = true,
	autoPetSkins = true,
	autoCrest = true,
	autoRamen = true,
	autoTavern = true,
	autoGuild = true,
	autoGuildBoss = true,
	autoGuildBags = true,
	autoGuildShop = true,
	autoCodes = true,
	autoGear = true,
	autoCraft = true,
	autoWorldBoss = true,
	autoSecretBoss = true,
	autoCraftMythic = true,
	autoSalvage = true,
	autoSalvageEpic = true,
	autoSalvageLegendary = true,
	autoReforge = true,
	autoLimitBreak = true,
	autoUpgradeGear = false,
	autoBond = true,
	autoSkillTree = true,
	autoRevive = true,
	autoArena = false,
	autoArenaShop = false,
	autoPixelmas = true,
	pixelmasTokens = true,
	autoDungeon = false,
	autoWaveReset = false,
	waveResetAt = "100",
	autoSellPets = false,
	petKeep = "2",
	autoGuildDonate = false,
	guildReserve = "10000",
	stopOnNew = false,
	summonWish = "",
	summonTier = "Game",
	modePriority = "Take turns",
	modeSwap = true,
	modeOrder = "World Boss,Guild Boss,Boss Rush,Element Rush,Raid,Story,Arena,Dungeon",
	pauseKey = "RightShift",
	webhookAlerts = false,
	webhookUrl = "",
	targetMode = "Off",
	skillPath = "Auto",
	autoAuction = false,
	auctionMax = "Auto",
	junkGrade = "Off",
	autoSell = false,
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
genv.ZinoosPixelState = STATE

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
	if genv.ZinoosPixelGen == token then
		genv.ZinoosPixelGen = token + 1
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
genv.ZinoosPixelStop = shutdownHub
local function unloadHub()
	shutdownHub()
end

local CONFIG_PATH = "Rayfield/Configurations/ZinoosHub/AnimePixelLegends_" .. tostring(LocalPlayer.UserId) .. ".rfld"

local FLAG_KEYS = {
	AutoBattle = "autoBattle",
	MaxSpeed = "maxSpeed",
	AutoFreeSummon = "autoFreeSummon",
	AutoSummon = "autoSummon",
	AutoTeam = "autoTeam",
	AutoLevel = "autoLevel",
	AutoGrade = "autoGrade",
	AutoAwaken = "autoAwaken",
	AutoTrain = "autoTrain",
	AutoClaim = "autoClaim",
	StopOnMythic = "stopOnMythic",
	AutoStory = "autoStory",
	AutoStars = "autoStars",
	AutoRaid = "autoRaid",
	AutoRush = "autoRush",
	AutoElemRush = "autoElemRush",
	ElemUseKeys = "elemUseKeys",
	AutoHatch = "autoHatch",
	AutoFusePets = "autoFusePets",
	AutoPetSkins = "autoPetSkins",
	AutoCrest = "autoCrest",
	AutoRamen = "autoRamen",
	AutoTavern = "autoTavern",
	AutoGuild = "autoGuild",
	AutoGuildBoss = "autoGuildBoss",
	AutoGuildBags = "autoGuildBags",
	AutoGuildShop = "autoGuildShop",
	AutoCodes = "autoCodes",
	AutoGear = "autoGear",
	AutoCraft = "autoCraft",
	AutoWorldBoss = "autoWorldBoss",
	AutoSecretBoss = "autoSecretBoss",
	AutoCraftMythic = "autoCraftMythic",
	AutoSalvage = "autoSalvage",
	AutoSalvageEpic = "autoSalvageEpic",
	AutoSalvageLegendary = "autoSalvageLegendary",
	AutoReforge = "autoReforge",
	AutoLimitBreak = "autoLimitBreak",
	AutoUpgradeGear = "autoUpgradeGear",
	AutoBond = "autoBond",
	AutoSkillTree = "autoSkillTree",
	AutoRevive = "autoRevive",
	AutoArena = "autoArena",
	AutoArenaShop = "autoArenaShop",
	AutoPixelmas = "autoPixelmas",
	PixelmasTokens = "pixelmasTokens",
	AutoDungeon = "autoDungeon",
	AutoWaveReset = "autoWaveReset",
	AutoSellPets = "autoSellPets",
	AutoGuildDonate = "autoGuildDonate",
	StopOnNew = "stopOnNew",
	WebhookAlerts = "webhookAlerts",
	ModeSwap = "modeSwap",
	AutoAuction = "autoAuction",
	AutoSell = "autoSell",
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
	SummonCount = { key = "summonCount", options = { "x1", "x10", "x50" } },
	TeamStyle = { key = "teamStyle", options = { "Healer + Tank", "Tank + 3 Damage", "Max Power" } },
	SummonBanner = { key = "summonBanner", options = { "Auto", "Standard", "Limited Banner" } },
	KeepGems = { key = "keepGems", options = { "0", "1K", "5K", "10K", "25K", "50K", "100K" } },
	AuctionMax = { key = "auctionMax", options = { "Auto", "50K", "100K", "250K", "500K", "1M", "2.5M", "5M" } },
	JunkGrade = { key = "junkGrade", options = { "Off", "Below B", "Below A", "Below S" } },
	RaidBoss = { key = "raidBoss", options = { "Arsenal Horror", "Siege Golem", "Twin Devils", "Rotate" } },
	KrampusRaids = { key = "krampusRaids", options = { "Off", "Daily Quest", "Rotate", "Always" } },
	RaidDiff = { key = "raidDiff", options = { "Auto", "Normal", "Nightmare", "Abyss" } },
	ToggleKey = { key = "toggleKey", options = KEY_OPTIONS },
	TargetMode = { key = "targetMode", options = { "Off", "Lowest HP", "Boss First" } },
	SkillPath = { key = "skillPath", options = { "Auto", "Path 1", "Path 2", "Path 3" } },
	SummonTier = { key = "summonTier", options = { "Game", "Normal", "Gold", "Diamond" } },
	ModePriority = { key = "modePriority", options = { "Take turns", "Custom", "Story first", "Raid first", "World Boss first", "Boss Rush first", "Element Rush first", "Guild Boss first" } },
	ModeOrder = { key = "modeOrder" },
	PauseKey = { key = "pauseKey", options = { "RightShift", "LeftAlt", "End", "Home", "F6", "P" } },
	WaveResetAt = { key = "waveResetAt" },
	PetKeep = { key = "petKeep" },
	ElemBosses = { key = "elemBosses" },
	GuildReserve = { key = "guildReserve" },
	SummonWish = { key = "summonWish" },
	WebhookUrl = { key = "webhookUrl" },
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
	-- The game renamed this boss.
	if saved.RaidBoss == "Gun Devil" then
		saved.RaidBoss = "Arsenal Horror"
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

local stats = { summons = 0, bigPulls = 0, newHeroes = 0, scrolls = 0, levels = 0, grades = 0, awakened = 0, teamChanges = 0, claimed = 0 }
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

-- Game modules. Anime Pixel Legends keeps your whole save in one table that
-- the game's own UI module hands out (UI.Data()); the server pushes changes
-- into it, so reading it is free.
local Shared = ReplicatedStorage:WaitForChild("Shared")
local ClientFolder = ReplicatedStorage:WaitForChild("Client")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local function gameModule(parent, name)
	local ok, result = pcall(function()
		local screens = parent:FindFirstChild("Screens")
		local found = parent:FindFirstChild(name) or (screens and screens:FindFirstChild(name)) or parent:WaitForChild(name, 20)
		return require(found)
	end)
	elevate()
	return ok and result or nil
end
local Defs = gameModule(Shared, "Defs")
local Meta = gameModule(Shared, "Meta")
local Balance = gameModule(Shared, "Balance")
local GameUI = gameModule(ClientFolder, "UI")
local BannerUI = gameModule(ClientFolder, "BannerUI")
elevate()

local function invoke(remoteName, ...)
	if not running() then
		return nil, "stopped"
	end
	local remote = Remotes:FindFirstChild(remoteName)
	if not remote or not remote:IsA("RemoteFunction") then
		return nil, "missing remote " .. remoteName
	end
	local packed = table.pack(...)
	local ok, a, b = pcall(function()
		return remote:InvokeServer(table.unpack(packed, 1, packed.n))
	end)
	elevate()
	if not ok then
		return nil, a
	end
	return a, b
end

local function fire(remoteName, ...)
	local remote = Remotes:FindFirstChild(remoteName)
	if not remote or not remote:IsA("RemoteEvent") then
		return false
	end
	local packed = table.pack(...)
	local ok = pcall(function()
		remote:FireServer(table.unpack(packed, 1, packed.n))
	end)
	elevate()
	return ok
end

local function data()
	if not GameUI or type(GameUI.Data) ~= "function" then
		return nil
	end
	local ok, d = pcall(GameUI.Data)
	elevate()
	if ok and type(d) == "table" and type(d.owned) == "table" then
		return d
	end
	return nil
end
STATE.data = data

local function serverNow()
	local Clock = gameModule(Shared, "ServerClock")
	local ok, now = pcall(function()
		return Clock.Now()
	end)
	return math.floor(ok and tonumber(now) or os.time())
end

-- Heroes ------------------------------------------------------------------------

local function heroName(key, d)
	local ok, form = pcall(Defs.Form, key, d and type(d.evo) == "table" and d.evo[key] == true)
	if ok and type(form) == "table" and type(form.name) == "string" then
		return form.name
	end
	return tostring(key)
end

local function isSecret(key)
	local ok, secret = pcall(Defs.IsSecret, key)
	return ok and secret == true
end

local function rarityOf(key)
	if isSecret(key) then
		return 5
	end
	local def = Defs.Chars and Defs.Chars[key]
	return def and tonumber(def.rarity) or 1
end

local function rarityName(rarity)
	if rarity >= 5 then
		return "Secret"
	end
	local entry = Defs.Rarities and Defs.Rarities[rarity]
	return entry and entry.name or "?"
end

local function levelOf(d, key)
	local ok, level, cap = pcall(Defs.LevelOf, d, key)
	if not ok then
		return 1, 60
	end
	return tonumber(level) or 1, tonumber(cap) or 60
end

-- Team power is the game's own number (Meta.TeamPower: stats, level, grade,
-- gear, pets and the team bonuses). A proxy table lets it rate a team that
-- isn't set yet.
local function teamPower(d, team)
	local proxy = setmetatable({ team = team }, { __index = d })
	local ok, power = pcall(Meta.TeamPower, proxy)
	return ok and tonumber(power) or 0
end

-- Gear stays on a hero when it leaves the team and Auto Equip moves it to
-- whoever needs it, so picking heroes compares them WITHOUT gear. Otherwise a
-- benched hero (say a new Mythic) never looks better than a team hero that
-- is wearing all the +10 gear.
local function rankPower(d, team)
	local proxy = setmetatable({ team = team, equip = {} }, { __index = d })
	local ok, power = pcall(Meta.TeamPower, proxy)
	return ok and tonumber(power) or 0
end

local function soloPower(d, key)
	return rankPower(d, { key })
end

local function teamSize()
	return tonumber(Defs.TeamSize) or 4
end

local function classOf(key)
	local def = Defs.Chars and Defs.Chars[key]
	return def and def.class or "fighter"
end
local function isRoleHero(key)
	local class = classOf(key)
	return class == "tank" or class == "healer"
end

-- Potential: what a hero would have fully trained (awakened, max level) at its
-- current grade, using the game's own power math. Heroes you don't own count
-- at +0. This is how the hub ranks heroes it should train or summon for.
local function maxLevelOf(d, key)
	local evo = setmetatable({ [key] = true }, { __index = type(d.evo) == "table" and d.evo or {} })
	local ok, _, cap = pcall(Defs.LevelOf, setmetatable({ evo = evo }, { __index = d }), key)
	return ok and tonumber(cap) or 80
end

local function heroPotential(d, key)
	local lv = type(d.lv) == "table" and table.clone(d.lv) or {}
	local evo = type(d.evo) == "table" and table.clone(d.evo) or {}
	local owned = table.clone(d.owned)
	lv[key] = maxLevelOf(d, key)
	evo[key] = true
	owned[key] = tonumber(owned[key]) or 0
	local proxy = setmetatable({ team = { key }, lv = lv, evo = evo, owned = owned, equip = {} }, { __index = d })
	local ok, power = pcall(Meta.TeamPower, proxy)
	return ok and tonumber(power) or 0
end
STATE.heroPotential = function(key)
	local d = data()
	return d and heroPotential(d, key) or 0
end

-- Training: once the team is maxed, scrolls (and awakening) go to the benched
-- hero with the highest potential, but only one that will clearly beat the
-- weakest team hero. Auto Best Team swaps it in once it's actually stronger.
local train = { key = nil, potential = 0, weakest = nil, weakPower = 0, checkedAt = -math.huge, text = "" }
STATE.trainState = train
local function pickTrainee(d)
	if os.clock() - train.checkedAt < 60 and (train.key == nil or d.owned[train.key] ~= nil) then
		return train.key
	end
	train.checkedAt = os.clock()
	-- The team picker knows who it's missing; the power check below is only the
	-- backup for when it can't tell.
	if STATE.wantedTrainee then
		local ok, key, replaces = pcall(STATE.wantedTrainee, d)
		-- A nil here means the four already in are the strongest even fully
		-- trained. Keep looking: a benched hero, or a team-up partner, can
		-- still beat the weakest once they're leveled.
		if ok and key then
			train.key, train.weakest, train.planned = key, replaces, true
			train.text = ""
			return key
		end
	end
	train.planned = false
	local weakest, weakPower = nil, math.huge
	-- In a Healer + Tank team only the damage heroes are compared: the
	-- healer and tank train inside the team.
	local roleMode = STATE.teamStyle ~= "Max Power"
	for _, key in ipairs(d.team or {}) do
		if not (roleMode and isRoleHero(key)) then
			local power = soloPower(d, key)
			if power < weakPower then
				weakest, weakPower = key, power
			end
		end
	end
	local previous = train.key
	train.key, train.potential, train.weakest, train.weakPower = nil, 0, weakest, weakPower
	if not weakest then
		train.text = ""
		return nil
	end
	-- Rated by the whole team's power with the hero trained and swapped in
	-- (team-up bonuses count), not by the hero alone.
	local team = d.team or {}
	local base = rankPower(d, team)
	local function trainedSwap(key)
		local lv = type(d.lv) == "table" and table.clone(d.lv) or {}
		local evo = type(d.evo) == "table" and table.clone(d.evo) or {}
		lv[key] = maxLevelOf(d, key)
		evo[key] = true
		local proxy = setmetatable({ lv = lv, evo = evo }, { __index = d })
		local bestPower, replaces = 0, nil
		for index, member in ipairs(team) do
			if not (roleMode and isRoleHero(member)) then
				local try = table.clone(team)
				try[index] = key
				local power = rankPower(proxy, try)
				if power > bestPower then
					bestPower, replaces = power, member
				end
			end
		end
		return bestPower, replaces
	end
	local best, bestPower, bestReplaces = nil, base * 1.03, nil
	local previousPower, previousReplaces = 0, nil
	for key in pairs(d.owned) do
		if not table.find(team, key) and not (roleMode and isRoleHero(key)) then
			local lv = levelOf(d, key)
			local fullyTrained = lv >= maxLevelOf(d, key) and type(d.evo) == "table" and d.evo[key] == true
			if not fullyTrained then
				local power, replaces = trainedSwap(key)
				if key == previous then
					previousPower, previousReplaces = power, replaces
				end
				if power > bestPower then
					best, bestPower, bestReplaces = key, power, replaces
				end
			end
		end
	end
	-- Stick with the hero already being trained unless the new one is clearly
	-- better, so scrolls already spent aren't wasted.
	if best and best ~= previous and previousPower > base * 1.03 and bestPower < previousPower * 1.05 then
		best, bestPower, bestReplaces = previous, previousPower, previousReplaces
	end
	if best then
		train.key, train.potential, train.weakest, train.weakPower = best, bestPower, bestReplaces, base
		train.text = string.format("Training %s: team goes %s -> %s when it's maxed (replaces %s, without gear)", heroName(best, d), shortNumber(base), shortNumber(bestPower), heroName(bestReplaces or "", d))
	else
		train.text = "No benched hero would make the team stronger yet"
	end
	return best
end
-- Ore the hub should keep for a medal the trainee/team still needs (Reforge
-- spends ore only above this).
STATE.medalOreNeeded = function(d)
	local keys = table.clone(d.team or {})
	if STATE.autoAwaken == true and STATE.autoTrain == true and train.key then
		table.insert(keys, train.key)
	end
	local need = 0
	for _, key in ipairs(keys) do
		local okCost, cost = pcall(Defs.MedalCraftCost, key)
		cost = okCost and tonumber(cost) or nil
		local awakened = type(d.evo) == "table" and d.evo[key] == true
		local hasMedal = type(d.medals) == "table" and (tonumber(d.medals[key]) or 0) > 0
		if STATE.autoAwaken == true and cost and d.owned[key] ~= nil and not awakened and not hasMedal then
			need += cost
		end
	end
	return need
end
STATE.pickTrainee = function()
	local d = data()
	if d then
		train.checkedAt = -math.huge
		return pickTrainee(d)
	end
end

-- Waves -------------------------------------------------------------------------

local battle = { nextAt = 0 }
local function stepBattle()
	if os.clock() < battle.nextAt then
		return
	end
	battle.nextAt = os.clock() + 3
	local d = data()
	if not d then
		return
	end
	if STATE.autoBattle == true and d.auto ~= true then
		if fire("Setting", "auto", true) then
			d.auto = true
			noteActivity("Turned the game's Auto (specials) on")
		end
	end
	if STATE.maxSpeed == true then
		local ok, best = pcall(Defs.MaxSpeed, d)
		best = ok and tonumber(best) or nil
		if best and (tonumber(d.speed) or 1) < best then
			if fire("Setting", "speed", best) then
				d.speed = best
				noteActivity("Battle speed set to x" .. tostring(best))
			end
		end
	end
	if STATE.autoWaveReset == true and Defs and type(Defs.WaveReset) == "function" then
		local want = Defs.WaveReset(STATE.waveResetAt)
		local have = type(d.opts) == "table" and tonumber(d.opts.waveReset) or 0
		local best = tonumber(d.best) or 0
		local wave = tonumber(d.wave) or 0
		-- Restarting at or below the best wave can never raise it. Idle gems are
		-- paid from that best, so the run was looping on 80 while the record sat
		-- at 140. Leave the game's option off until the typed wave is higher.
		if want >= 1 and best >= want then
			if have ~= 0 and fire("Setting", "opt", { "waveReset", 0 }) then
				d.opts = type(d.opts) == "table" and d.opts or {}
				d.opts.waveReset = 0
				noteActivity("Infinite keeps climbing. Restarting at wave " .. tostring(want) .. " can't beat the best of " .. tostring(best))
			end
			STATE.waveResetText = string.format("Left off so Infinite can climb. Best is wave %d, and restarting at %d only loops. Type a wave above %d.", best, want, best)
		elseif want >= 1 then
			if have ~= want and fire("Setting", "opt", { "waveReset", want }) then
				d.opts = type(d.opts) == "table" and d.opts or {}
				d.opts.waveReset = want
				noteActivity("Infinite restarts at wave 1 after wave " .. tostring(want))
			end
			STATE.waveResetText = "Infinite restarts after wave " .. tostring(want)
			if wave > want then
				STATE.waveResetText ..= string.format(". You're on wave %d, so the next clear starts again at wave 1", wave)
			end
		else
			STATE.waveResetText = "Type the wave to restart after"
		end
	end
end

-- Summons -----------------------------------------------------------------------

local KEEP_OPTIONS = { "0", "1K", "5K", "10K", "25K", "50K", "100K" }
local KEEP_VALUES = { ["0"] = 0, ["1K"] = 1000, ["5K"] = 5000, ["10K"] = 10000, ["25K"] = 25000, ["50K"] = 50000, ["100K"] = 100000 }
local SUMMON_OPTIONS = { "x1", "x10", "x50" }
local SUMMON_COUNTS = { x1 = 1, x10 = 10, x50 = 50 }

local summon = { nextAt = 0, lastText = "", pulls = 0 }
STATE.summonState = summon

local function freeReadyIn(d)
	local ok, left = pcall(Defs.FreeLeft, d, BannerUI and BannerUI.Now and BannerUI.Now() or serverNow())
	return ok and tonumber(left) or math.huge
end

-- Some banners cost more per pull (THE QUEEN'S HOUNDS is 10x), and the Gold and
-- Diamond summon tiers have their own price, so both go into the cost.
STATE.chosenTier = function()
	local picked = STATE.summonTier == "Gold" and "gold" or STATE.summonTier == "Diamond" and "diamond" or STATE.summonTier == "Normal" and "normal" or nil
	local function tierOf(id)
		return type(id) == "string" and type(Defs.TierById) == "table" and Defs.TierById[id] or nil
	end
	if picked and tierOf(picked) then
		return tierOf(picked), picked
	end
	if BannerUI and type(BannerUI.TierId) == "function" then
		local idOk, tierId = pcall(BannerUI.TierId)
		if idOk and type(tierId) == "string" then
			local tier = tierOf(tierId)
			if type(BannerUI.Tier) == "function" then
				local ok, live = pcall(BannerUI.Tier)
				if ok and type(live) == "table" then
					tier = live
				end
			end
			return tier, tierId
		end
	end
	return nil, nil
end
local function summonCost(d, count, bannerId)
	local tier = STATE.chosenTier and STATE.chosenTier() or nil
	local banner = bannerId and type(Defs.BannerById) == "table" and Defs.BannerById[bannerId] or nil
	local ok, cost = pcall(Defs.SummonCost, d, count, nil, tier, banner)
	return ok and tonumber(cost) or math.huge
end

local function wantsGemsForAwaken(d)
	if STATE.autoAwaken ~= true then
		return 0
	end
	-- Awakening a team hero needs gems too; summons leave enough for it once a
	-- team hero is close to its level cap.
	local need = 0
	local keys = table.clone(d.team or {})
	if STATE.autoTrain == true and train.key and d.owned[train.key] ~= nil then
		table.insert(keys, train.key)
	end
	for _, key in ipairs(keys) do
		local level, cap = levelOf(d, key)
		local awakened = type(d.evo) == "table" and d.evo[key] == true
		if not awakened and cap - level <= 5 then
			local ok, req = pcall(Defs.AwakenReq, key, d)
			if not ok or type(req) ~= "table" then
				ok, req = pcall(Defs.AwakenReq, d, key)
			end
			if ok and type(req) == "table" and tonumber(req.gems) then
				need = math.max(need, tonumber(req.gems))
			end
		end
	end
	return need
end

STATE.postWebhook = function(text)
	if STATE.webhookAlerts ~= true or type(text) ~= "string" or text == "" then
		return
	end
	local url = tostring(STATE.webhookUrl or "")
	if string.sub(url, 1, 33) ~= "https://discord.com/api/webhooks/" and string.sub(url, 1, 36) ~= "https://discordapp.com/api/webhooks/" then
		return
	end
	local env = typeof(getgenv) == "function" and getgenv() or {}
	local req = type(env.request) == "function" and env.request or type(env.http_request) == "function" and env.http_request or nil
	if type(req) ~= "function" then
		return
	end
	local okBody, body = pcall(function()
		return HttpService:JSONEncode({ content = string.sub(text, 1, 1800) })
	end)
	if not okBody then
		return
	end
	task.spawn(function()
		pcall(req, {
			Url = url,
			Method = "POST",
			Headers = { ["Content-Type"] = "application/json" },
			Body = body,
		})
	end)
end

local function noteSummons(results)
	if type(results) ~= "table" then
		return
	end
	local counts = {}
	for _, result in ipairs(results) do
		local key = type(result) == "table" and result.key
		if key then
			local rarity = rarityOf(key)
			counts[rarity] = (counts[rarity] or 0) + 1
			stats.summons += 1
			if rarity >= 3 then
				stats.bigPulls += 1
			end
			if result.new == true then
				stats.newHeroes += 1
				notify("New hero!", heroName(key) .. " (" .. rarityName(rarity) .. ")")
			elseif rarity >= 4 then
				notify(rarityName(rarity) .. " pulled!", heroName(key))
			end
			if result.new == true or rarity >= 4 then
				STATE.postWebhook(heroName(key) .. " (" .. rarityName(rarity) .. ")" .. (result.new == true and " is new" or " pulled"))
			end
			local wished = false
			local raw = string.lower(tostring(STATE.summonWish or ""))
			if raw ~= "" then
				local name = string.lower(heroName(key))
				local id = string.lower(tostring(key))
				for piece in string.gmatch(raw, "[^,]+") do
					local want = string.match(piece, "^%s*(.-)%s*$")
					if want ~= "" and (want == id or want == name or string.find(name, want, 1, true)) then
						wished = true
					end
				end
			end
			local stopWhy = nil
			if wished then
				stopWhy = "Wishlist hit: " .. heroName(key)
			elseif result.new == true and STATE.stopOnNew == true then
				stopWhy = "New fighter: " .. heroName(key)
			elseif rarity >= 4 and STATE.stopOnMythic == true then
				stopWhy = "You pulled " .. heroName(key) .. " (" .. rarityName(rarity) .. ")"
			end
			if stopWhy and STATE.autoSummon == true then
				STATE.autoSummon = false
				pcall(STATE.writeConfig)
				local element = STATE.toggleControls and STATE.toggleControls.autoSummon
				if type(element) == "table" then
					pcall(element.Set, element, false, false)
				end
				notify("Gem summons stopped", stopWhy)
			end
		end
	end
	local parts = {}
	for rarity = 5, 1, -1 do
		if counts[rarity] then
			table.insert(parts, counts[rarity] .. " " .. rarityName(rarity))
		end
	end
	summon.lastText = table.concat(parts, ", ")
end

-- Banner pick. Every banner has the same odds, so the difference is WHICH
-- Mythics are featured (half of all Mythic pulls). Each limited banner keeps
-- its own pity counter (Standard's does not count there). Auto rolls where
-- the featured Mythics are strongest when trained, per gem spent.
local BANNER_OPTIONS = { "Auto", "Standard", "Limited Banner" }
local bannerPick = { at = -math.huge, id = nil, text = "" }
local function featuredNow()
	if BannerUI and type(BannerUI.FeaturedNow) == "function" then
		local ok, value = pcall(BannerUI.FeaturedNow)
		return ok and value or nil
	end
end
local function liveBanners()
	local list = {}
	local okNow, now = pcall(function()
		return BannerUI.Now()
	end)
	now = okNow and now or serverNow()
	for _, banner in ipairs(type(Defs.Banners) == "table" and Defs.Banners or {}) do
		local ok, live = pcall(Defs.BannerLive, banner, now)
		if ok and live and type(banner.id) == "string" then
			table.insert(list, banner)
		end
	end
	return list
end
local function featuredScore(d, keys)
	local total, count = 0, 0
	for _, key in ipairs(keys) do
		if type(key) == "string" and Defs.Chars and Defs.Chars[key] then
			total += heroPotential(d, key)
			count += 1
		end
	end
	return count > 0 and total / count or 0
end
-- Mythic plan. Mythics come almost only from pity (5000), and the one you
-- get is fixed by the banner: on Standard it's the hero featured right then
-- (the server changes it every 20 min), on a limited banner one of its
-- featured heroes. So the pity pull is saved for the Mythic that adds the most
-- to the team: a copy of a team Mythic grades it up (+1 star), a new one only
-- counts if it would make the team once trained.
local function mythicGain(d, key)
	if not (Defs.Chars and Defs.Chars[key]) or type(d.owned) ~= "table" then
		return 0
	end
	local grade = tonumber(d.owned[key])
	if grade and grade >= (tonumber(Defs.MaxStars) or 5) then
		return 0
	end
	local owned = table.clone(d.owned)
	owned[key] = grade and grade + 1 or 0
	local lv = type(d.lv) == "table" and table.clone(d.lv) or {}
	local evo = type(d.evo) == "table" and table.clone(d.evo) or {}
	lv[key] = math.max(tonumber(lv[key]) or 1, maxLevelOf(d, key))
	evo[key] = true
	local proxy = setmetatable({ owned = owned, lv = lv, evo = evo }, { __index = d })
	local team = d.team or {}
	local base = rankPower(d, team)
	if table.find(team, key) then
		return math.max(0, rankPower(proxy, team) - base)
	end
	local function group(class)
		return (class == "tank" or class == "healer") and class or "damage"
	end
	local best = base
	for index, member in ipairs(team) do
		if group(classOf(member)) == group(classOf(key)) then
			local try = table.clone(team)
			try[index] = key
			best = math.max(best, rankPower(proxy, try))
		end
	end
	return math.max(0, best - base)
end
local mythicPlanCache = { at = -math.huge }
local function mythicPlan(d)
	if os.clock() - mythicPlanCache.at < 300 and mythicPlanCache.owned == d.owned and mythicPlanCache.team == d.team then
		return mythicPlanCache.plan
	end
	local gains = {}
	local function gainOf(key)
		if gains[key] == nil then
			gains[key] = mythicGain(d, key)
		end
		return gains[key]
	end
	local plan
	local pool = type(Defs.FeaturedPool) == "table" and Defs.FeaturedPool.keys or {}
	for _, key in ipairs(pool) do
		local gain = gainOf(key)
		if gain > 0 and (not plan or gain > plan.gain) then
			plan = { key = key, gain = gain }
		end
	end
	for _, banner in ipairs(liveBanners()) do
		local keys = type(banner.featured) == "table" and banner.featured or {}
		local total = 0
		for _, key in ipairs(keys) do
			total += gainOf(key)
		end
		local value = #keys > 0 and total / #keys or 0
		if banner.themed then
			value *= tonumber(Defs.MythicShare) or 0.5
		end
		-- A dearer banner (THE QUEEN'S HOUNDS is 10x) builds its own pity at
		-- its own price, so its Mythic has to be worth that many times more.
		local price = (tonumber(banner.rollCost) or 0) / (tonumber(Defs.RollCost) or 100)
		if price > 1 then
			value /= price
		end
		if value > 0 and (not plan or value > plan.gain * 1.02) then
			plan = { bannerId = banner.id, banner = banner, gain = value }
		end
	end
	mythicPlanCache.at, mythicPlanCache.owned, mythicPlanCache.team, mythicPlanCache.plan = os.clock(), d.owned, d.team, plan
	return plan
end

-- The Mythic pity of the banner being pulled: Standard's, or the limited
-- banner's own counter.
function bannerPick.pityNow(d, bannerId)
	local banner = bannerId and type(Defs.BannerById) == "table" and Defs.BannerById[bannerId] or nil
	local ok, pity
	if banner then
		ok, pity = pcall(Defs.PityOf, d, bannerId)
	else
		ok, pity = pcall(Defs.PityOf, d)
	end
	local max = banner and tonumber(banner.pity) or tonumber(Defs.StandardPity) or 5000
	return ok and tonumber(pity) or 0, max
end
-- How far the Mythic pity is after one more pull of this size.
function bannerPick.pityAfter(d, count, mode, bannerId)
	local pity = bannerPick.pityNow(d, bannerId)
	local perPull = 1
	if mode ~= "free" and STATE.chosenTier then
		local tier = STATE.chosenTier()
		perPull = tier and tonumber(tier.pity) or 1
	end
	return pity + count * perPull
end
-- A banner that costs more per pull (same odds, its own pity at its price).
function bannerPick.costsMore(id)
	local banner = id and type(Defs.BannerById) == "table" and Defs.BannerById[id]
	return banner ~= nil and banner ~= false and (tonumber(banner.rollCost) or 0) > (tonumber(Defs.RollCost) or 100)
end
function bannerPick.now(d)
	return bannerPick.id
end

local function chooseBanner(d)
	local mode = STATE.summonBanner or "Auto"
	if mode == "Standard" then
		local featured = featuredNow()
		bannerPick.text = "Standard" .. (featured and (" (featured " .. heroName(featured) .. ")") or "")
		return nil
	end
	if os.clock() - bannerPick.at < 120 and bannerPick.mode == mode then
		return bannerPick.now(d)
	end
	bannerPick.at, bannerPick.mode = os.clock(), mode
	local live = liveBanners()
	if mode == "Limited Banner" then
		local banner = live[1]
		bannerPick.id = banner and banner.id or nil
		bannerPick.text = banner and tostring(banner.name) or "Standard (no limited banner is up)"
		if bannerPick.costsMore(bannerPick.id) then
			bannerPick.text ..= string.format(" · %dx the price of Standard, same odds", math.floor(banner.rollCost / (tonumber(Defs.RollCost) or 100) + 0.5))
		end
		return bannerPick.id
	end
	local plan = mythicPlan(d)
	if plan then
		bannerPick.id, bannerPick.target = plan.bannerId, plan.key
		if plan.key then
			bannerPick.text = string.format("Standard · saving the pity Mythic for %s (+%s team power)", heroName(plan.key, d), shortNumber(plan.gain))
		else
			local names = {}
			for _, key in ipairs(plan.banner.featured or {}) do
				table.insert(names, heroName(key, d))
			end
			bannerPick.text = string.format("%s (featured %s) · best Mythics for your team", tostring(plan.banner.name), table.concat(names, ", "))
			local _, max = bannerPick.pityNow(d, plan.bannerId)
			bannerPick.text ..= string.format(" · its own pity %s/%s", shortNumber((bannerPick.pityNow(d, plan.bannerId))), shortNumber(max))
		end
		return bannerPick.now(d)
	end
	bannerPick.target = nil
	local featured = featuredNow()
	local bestId, bestScore = nil, featured and featuredScore(d, { featured }) or 0
	local bestName = "Standard" .. (featured and (" (featured " .. heroName(featured) .. ")") or "")
	for _, banner in ipairs(live) do
		local keys = type(banner.featured) == "table" and banner.featured or {}
		local score = featuredScore(d, keys)
		local price = (tonumber(banner.rollCost) or 0) / (tonumber(Defs.RollCost) or 100)
		if price > 1 then
			score /= price
		end
		if score > bestScore * 1.02 then
			local names = {}
			for _, key in ipairs(keys) do
				table.insert(names, heroName(key))
			end
			bestId, bestScore = banner.id, score
			bestName = tostring(banner.name) .. " (featured " .. table.concat(names, ", ") .. ")"
		end
	end
	bannerPick.id = bestId
	bannerPick.text = bestName .. " · strongest Mythics right now"
	if bannerPick.costsMore(bestId) then
		bannerPick.text ..= string.format(" · %dx the price of Standard", math.floor((tonumber(Defs.BannerById[bestId].rollCost) or 0) / (tonumber(Defs.RollCost) or 100) + 0.5))
	end
	return bannerPick.now(d)
end
STATE.bannerPick = bannerPick

local function doSummon(count, mode)
	local d = data()
	-- The game's own free x10 button is on Standard only.
	local bannerId = mode ~= "free" and d and chooseBanner(d) or nil
	local featured = bannerId == nil and featuredNow() or nil
	local tier = nil
	if mode ~= "free" and STATE.chosenTier then
		local _, id = STATE.chosenTier()
		tier = id
	end
	local reply = invoke("Roll", count, bannerId, mode, featured, tier)
	if type(reply) ~= "table" then
		return false, "no reply"
	end
	if not reply.ok then
		return false, tostring(reply.msg or "refused")
	end
	summon.pulls += 1
	noteSummons(reply.results)
	return true
end

-- Holds a pull that would reach the Mythic pity while the wrong hero is
-- featured on Standard; the featured hero changes every 20 minutes.
local function pityHold(d, count, mode)
	if (STATE.summonBanner or "Auto") ~= "Auto" or chooseBanner(d) ~= nil then
		return nil
	end
	local target = bannerPick.target
	if not target then
		return nil
	end
	local _, max = bannerPick.pityNow(d, nil)
	if bannerPick.pityAfter(d, count, mode, nil) < max then
		return nil
	end
	if featuredNow() == target then
		return nil
	end
	return target
end

STATE.pityHold = function(count)
	local d = data()
	return d and pityHold(d, count or 10, nil) or nil
end

local function stepSummon()
	if STATE.autoFreeSummon ~= true and STATE.autoSummon ~= true then
		return
	end
	if os.clock() < summon.nextAt then
		return
	end
	local d = data()
	if not d then
		return
	end
	-- Only while Auto is saving the Standard pity Mythic for one hero: pull up
	-- to one short of the pity, and the pull that claims it waits until that
	-- hero is featured. Anything else pulls the size picked (x50 was being cut
	-- to x10 and x1 with nothing to save for, worst on Diamond luck).
	local function stayShort(want, pullMode, bannerId)
		if bannerId ~= nil or (STATE.summonBanner or "Auto") ~= "Auto" or not bannerPick.target then
			return want
		end
		local have, max = bannerPick.pityNow(d, nil)
		local cap = max - 1
		if bannerPick.pityAfter(d, want, pullMode, nil) <= cap then
			return want
		end
		if featuredNow() == bannerPick.target then
			return want
		end
		local per = 1
		if pullMode ~= "free" and STATE.chosenTier then
			local tier = STATE.chosenTier()
			per = math.max(1, tonumber(tier and tier.pity) or 1)
		end
		local room = math.floor((cap - have) / per)
		if room >= 50 and want >= 50 then
			return 50
		elseif room >= 10 and want >= 10 then
			return 10
		elseif room >= 1 then
			return 1
		end
		return 0
	end
	local count, mode
	if STATE.autoFreeSummon == true and freeReadyIn(d) <= 0 and stayShort(10, "free", nil) >= 10 then
		count, mode = 10, "free"
	elseif STATE.autoSummon == true then
		count = SUMMON_COUNTS[STATE.summonCount] or 10
		local bannerId = chooseBanner(d)
		local want = count
		count = stayShort(count, nil, bannerId)
		summon.shortText = nil
		if count > 0 and count < want and bannerPick.target then
			summon.shortText = string.format("x%d for now: an x%d would hit the Mythic pity while %s is featured, not %s (Auto saves it for them)", count, want, heroName(featuredNow() or "", d), heroName(bannerPick.target, d))
		end
		if count > 0 then
			local keep = (KEEP_VALUES[STATE.keepGems] or 0) + wantsGemsForAwaken(d)
			local gems = tonumber(d.gems) or 0
			local cost = summonCost(d, count, bannerId)
			if gems - cost < keep then
				summon.nextAt = os.clock() + 5
				summon.waitText = string.format("Waiting for %s gems: x%d costs %s here and %s are kept", shortNumber(cost + keep), count, shortNumber(cost), shortNumber(keep))
				return
			end
			summon.waitText = nil
		end
	else
		return
	end
	if not count or count <= 0 then
		count = SUMMON_COUNTS[STATE.summonCount] or 10
	end
	local hold = pityHold(d, count, mode)
	if hold then
		summon.nextAt = os.clock() + 15
		if summon.holding ~= hold then
			summon.holding = hold
			noteActivity("Pity pull is waiting for " .. heroName(hold, d))
		end
		summon.holdText = "Pity pull is waiting for " .. heroName(hold, d) .. " to be featured (now " .. heroName(featuredNow() or "", d) .. ", changes every 20 min)"
		return
	end
	if summon.holding then
		noteActivity(heroName(summon.holding, d) .. " is featured: pulling for the pity Mythic")
	end
	summon.holding, summon.holdText = nil, nil
	local okWait, wait = pcall(Defs.SummonWait, count)
	summon.nextAt = os.clock() + math.max(1.2, (okWait and tonumber(wait) or 1) + 0.4)
	STATE.status = mode == "free" and "Free summon" or ("Summoning x" .. tostring(count))
	local ok, why = doSummon(count, mode)
	if ok then
		if mode == "free" then
			notify("Free summon used", summon.lastText)
		end
		noteActivity((mode == "free" and "Free summon: " or "Summon: ") .. summon.lastText)
	else
		local lower = string.lower(why or "")
		if string.find(lower, "too fast", 1, true) then
			summon.nextAt = os.clock() + 1.5
		else
			summon.nextAt = os.clock() + 15
			noteActivity("Summon refused: " .. tostring(why))
		end
	end
end
STATE.summonNow = function(count)
	return doSummon(count or 10, nil)
end

-- Levels, grades and awakening -------------------------------------------------

local SCROLL_ORDER = { "l", "m", "s" }
local level = { nextAt = 0 }
local function stepLevel()
	if STATE.autoLevel ~= true or os.clock() < level.nextAt then
		return
	end
	level.nextAt = os.clock() + 3
	local d = data()
	if not d or type(d.scrolls) ~= "table" then
		return
	end
	-- The lowest team hero that still has room to level gets the scrolls.
	local pick, pickLevel
	for _, key in ipairs(d.team or {}) do
		if d.owned[key] ~= nil then
			local lv, cap = levelOf(d, key)
			if lv < cap and (not pick or lv < pickLevel) then
				pick, pickLevel = key, lv
			end
		end
	end
	-- Team maxed: scrolls go to the benched hero being trained.
	if not pick and STATE.autoTrain == true then
		local key = pickTrainee(d)
		if key then
			local lv, cap = levelOf(d, key)
			if lv < cap then
				pick = key
			end
		end
	end
	if not pick then
		return
	end
	for _, id in ipairs(SCROLL_ORDER) do
		local have = tonumber(d.scrolls[id]) or 0
		if have > 0 then
			local reply = invoke("Level", "scroll", pick, id, math.min(10, have))
			if type(reply) == "table" and reply.ok then
				local used = tonumber(reply.used) or 1
				stats.scrolls += used
				if type(reply.scrolls) == "table" then
					d.scrolls = reply.scrolls
				end
				if type(d.lv) == "table" and reply.lv then
					d.lv[pick] = reply.lv
				end
				if (tonumber(reply.levels) or 0) > 0 then
					stats.levels += tonumber(reply.levels)
					noteActivity(heroName(pick, d) .. " reached level " .. tostring(reply.lv))
				end
				level.nextAt = os.clock() + 0.6
			else
				level.nextAt = os.clock() + 20
				noteActivity("Scroll refused: " .. tostring(type(reply) == "table" and reply.msg or reply))
			end
			return
		end
	end
end

local grade = { nextAt = 0 }
local function stepGrades()
	if STATE.autoGrade ~= true or os.clock() < grade.nextAt then
		return
	end
	grade.nextAt = os.clock() + 4
	local d = data()
	if not d or type(d.dupes) ~= "table" then
		return
	end
	local maxGrade = tonumber(Balance and Balance.MaxGrade) or 5
	for key, count in pairs(d.dupes) do
		if (tonumber(count) or 0) > 0 and d.owned[key] ~= nil and (tonumber(d.owned[key]) or 0) < maxGrade then
			local reply = invoke("Level", "dupe", key)
			if type(reply) == "table" and reply.ok then
				d.owned[key] = reply.stars
				d.dupes[key] = (tonumber(reply.left) or 0) > 0 and reply.left or nil
				stats.grades += 1
				noteActivity(heroName(key, d) .. " is now +" .. tostring(reply.stars))
				grade.nextAt = os.clock() + 0.6
			else
				grade.nextAt = os.clock() + 20
			end
			return
		end
	end
end

local awaken = { nextAt = 0 }
local function stepAwaken()
	if STATE.autoAwaken ~= true or os.clock() < awaken.nextAt then
		return
	end
	awaken.nextAt = os.clock() + 5
	local d = data()
	if not d then
		return
	end
	local keys = table.clone(d.team or {})
	if STATE.autoTrain == true and train.key and d.owned[train.key] ~= nil then
		table.insert(keys, train.key)
	end
	for _, key in ipairs(keys) do
		local ok, needs = pcall(Defs.AwakenNeeds, d, key)
		if type(d.evo) == "table" and d.evo[key] == true then
			ok = false
		end
		-- Mythics awaken with their own medal. Standard-banner ones craft it
		-- with ore (650), so that comes first once the ore is there.
		local okCost, medalCost = pcall(Defs.MedalCraftCost, key)
		medalCost = okCost and tonumber(medalCost) or nil
		if ok and medalCost and not (type(d.medals) == "table" and (tonumber(d.medals[key]) or 0) > 0) and (tonumber(d.ore) or 0) >= medalCost then
			local reply = invoke("Evolve", key, "craftmedal")
			if type(reply) == "table" and reply.ok then
				d.medals = type(d.medals) == "table" and d.medals or {}
				d.medals[key] = (tonumber(d.medals[key]) or 0) + 1
				d.ore = (tonumber(d.ore) or 0) - medalCost
				noteActivity("Crafted " .. heroName(key, d) .. "'s awakening medal (" .. medalCost .. " ore)")
			else
				awaken.nextAt = os.clock() + 60
				noteActivity("Medal craft refused: " .. tostring(type(reply) == "table" and reply.msg or reply))
			end
			return
		end
		if ok and type(needs) == "table" and #needs > 0 then
			local ready = true
			for _, need in ipairs(needs) do
				if type(need) ~= "table" or need.ok ~= true then
					ready = false
					break
				end
			end
			if ready then
				local reply = invoke("Evolve", key)
				if type(reply) == "table" and reply.ok then
					stats.awakened += 1
					notify("Awakened!", heroName(key, d))
				else
					awaken.nextAt = os.clock() + 30
					noteActivity("Awaken refused: " .. tostring(type(reply) == "table" and reply.msg or reply))
				end
				return
			end
		end
	end
end

-- Auto Best Team only changes the team when it has to, because a team change
-- restarts the wave.
local team = { nextAt = 0, lastText = "" }
-- Team picker. The score is the game's own team power (stats, stars, gear,
-- passives and team-ups). Favourites only break a tie. A hero that isn't
-- trained yet stays on the bench until leveling them would actually raise
-- that number.
local TEAM_STYLE_OPTIONS = { "Healer + Tank", "Tank + 3 Damage", "Max Power" }
local ROLE_READY_LEVEL = 60
local function roleReady(d, key)
	return levelOf(d, key) >= ROLE_READY_LEVEL or (type(d.evo) == "table" and d.evo[key] == true)
end
local roleCache = { text = "" }
STATE.roleState = roleCache
do
	local Equip = gameModule(Shared, "Equip")
	local PRIORITY = { "soulking", "herox", "lioness", "moonfang", "sorcerer", "overseer", "scientist", "golden", "goddess" }
	local RANK = {}
	for index, key in ipairs(PRIORITY) do
		RANK[key] = index
	end
	local GEAR_WEIGHTS = {
		tank = { hp = 1, dr = 1, dodge = 0.5, heal = 0.2, ls = 0.3, en = 0.2, atk = 0.1, sp = 0.1 },
		damage = { atk = 1, sp = 0.9, crit = 0.8, critDmg = 0.8, spd = 0.6, en = 0.5, ls = 0.2, hp = 0.1, dr = 0.1 },
		support = { en = 1, spd = 0.9, sp = 0.9, atk = 0.5, crit = 0.2, critDmg = 0.2, hp = 0.2, dr = 0.2 },
		healer = { en = 1, spd = 0.9, heal = 0.9, sp = 0.8, atk = 0.6, hp = 0.2, dr = 0.2 },
	}
	local PLACE = { tank = 1, fighter = 2, ranged = 3, support = 4, healer = 5 }
	local function roleOf(key)
		local class = classOf(key)
		return GEAR_WEIGHTS[class] and class or "damage"
	end
	roleCache.roleOf = roleOf

	-- Gear scores, remembered for a few seconds. A stat counts compared to the
	-- best one in the bag; fit is how much of the piece is useful for the role.
	local function gearBook(d)
		local book = roleCache.book
		if book and book.gear == d.gear and os.clock() - book.at < 5 then
			return book
		end
		book = { gear = d.gear, at = os.clock(), values = {}, top = {}, scores = {}, lists = {} }
		for id, piece in pairs(type(d.gear) == "table" and d.gear or {}) do
			local ok, values = pcall(Equip.Value, piece)
			if ok and type(values) == "table" then
				book.values[id] = values
				for stat, amount in pairs(values) do
					book.top[stat] = math.max(book.top[stat] or 0, tonumber(amount) or 0)
				end
			end
		end
		roleCache.book = book
		return book
	end
	function roleCache.gearScore(d, key, id)
		local book = gearBook(d)
		local role = roleOf(key)
		local scores = book.scores[role]
		if not scores then
			scores = {}
			book.scores[role] = scores
		end
		if not scores[id] then
			local score, total = 0, 0
			for stat, amount in pairs(book.values[id] or {}) do
				local share = (book.top[stat] or 0) > 0 and (tonumber(amount) or 0) / book.top[stat] or 0
				score += share * (GEAR_WEIGHTS[role][stat] or 0)
				total += share
			end
			scores[id] = { score = score, fit = total > 0 and math.min(1, score / total) or 0 }
		end
		return scores[id].score, scores[id].fit
	end
	-- The two pieces a hero would play with.
	local function gearFor(d, key, used)
		if STATE.autoGear ~= true or type(d.gear) ~= "table" then
			return type(d.equip) == "table" and d.equip[key] or {}
		end
		local book = gearBook(d)
		local role = roleOf(key)
		local list = book.lists[role]
		if not list then
			list = {}
			for id in pairs(book.values) do
				table.insert(list, id)
			end
			table.sort(list, function(a, b)
				local sa, sb = roleCache.gearScore(d, key, a), roleCache.gearScore(d, key, b)
				if sa ~= sb then
					return sa > sb
				end
				return a < b
			end)
			book.lists[role] = list
		end
		local slots = tonumber(Meta.GearSlots) or 2
		local pick, kinds = {}, {}
		for _, id in ipairs(list) do
			local piece = d.gear[id]
			if piece and not used[id] and not kinds[piece.t] then
				kinds[piece.t], used[id] = true, true
				table.insert(pick, id)
				if #pick >= slots then
					break
				end
			end
		end
		return pick
	end
	-- Team power with the gear each hero would actually wear. The number is
	-- the game's own, so a favourite can't outrank a stronger hero.
	local function gearedPower(d, keys)
		local equip, used = {}, {}
		for _, key in ipairs(keys) do
			equip[key] = gearFor(d, key, used)
		end
		local proxy = setmetatable({ team = keys, equip = equip }, { __index = d })
		local ok, power = pcall(Meta.TeamPower, proxy)
		return ok and tonumber(power) or 0
	end
	roleCache.gearedPower = gearedPower

	local function newContext(d, trained)
		local ctx = { d = d, trained = trained == true, values = {}, best = 0 }
		if ctx.trained then
			local lv, evo = {}, {}
			for key in pairs(d.owned) do
				lv[key], evo[key] = maxLevelOf(d, key), true
			end
			ctx.d = setmetatable({ lv = lv, evo = evo }, { __index = d })
		else
			for key in pairs(d.owned) do
				ctx.best = math.max(ctx.best, soloPower(d, key))
			end
		end
		ctx.inTeam = {}
		for _, key in ipairs(d.team or {}) do
			ctx.inTeam[key] = true
		end
		return ctx
	end
	local function value(ctx, key)
		if not ctx.values[key] then
			local power = gearedPower(ctx.d, { key })
			-- The hero that's already in keeps a close call, so the team
			-- doesn't flip back and forth. A clearly stronger hero still takes the spot.
			if ctx.inTeam[key] or (ctx.trained and train.key == key) then
				power *= 1.02
			end
			ctx.values[key] = power
		end
		return ctx.values[key]
	end
	-- Trained, or at least half as strong as your best hero (so new accounts
	-- can use their favourites straight away).
	local function usable(ctx, key)
		return ctx.trained or roleReady(ctx.d, key) or soloPower(ctx.d, key) >= ctx.best * 0.5
	end
	-- Strongest first. A favourite only wins when the power is the same.
	local function ordered(ctx, accept)
		local list = {}
		for key in pairs(ctx.d.owned) do
			if accept(key) and usable(ctx, key) then
				table.insert(list, key)
			end
		end
		table.sort(list, function(a, b)
			local va, vb = value(ctx, a), value(ctx, b)
			if va ~= vb then
				return va > vb
			end
			local ra, rb = RANK[a] or 99, RANK[b] or 99
			if ra ~= rb then
				return ra < rb
			end
			return a < b
		end)
		return list
	end
	local function ofClass(class)
		return function(key)
			return classOf(key) == class
		end
	end
	local function isDamage(key)
		return roleOf(key) == "damage"
	end
	-- Slots 1-2 are the front row, 3-4 the back row: tank, fighters, ranged,
	-- support, healer. A role hero still training always stands at the very back.
	local function place(keys, trainee)
		local at = {}
		for index, key in ipairs(keys) do
			at[key] = index
		end
		table.sort(keys, function(a, b)
			local pa = a == trainee and 9 or PLACE[classOf(a)] or 3
			local pb = b == trainee and 9 or PLACE[classOf(b)] or 3
			if pa ~= pb then
				return pa < pb
			end
			return at[a] < at[b]
		end)
		return keys
	end

	local function composeRoles(ctx, forRun)
		local info = {}
		local wantHealer = STATE.teamStyle ~= "Tank + 3 Damage"
		local tank = ordered(ctx, ofClass("tank"))[1]
		local healer = wantHealer and ordered(ctx, ofClass("healer"))[1] or nil
		-- Nobody trained for the job yet: one at a time learns it in the team on
		-- normal waves, the healer first. Runs go with the heroes that are ready.
		if not forRun then
			if wantHealer and not healer then
				healer = ordered(newContext(ctx.d, true), ofClass("healer"))[1]
				info.trainee = healer
			elseif not tank then
				tank = ordered(newContext(ctx.d, true), ofClass("tank"))[1]
				info.trainee = tank
			end
		end
		local keys = {}
		if tank then
			table.insert(keys, tank)
		end
		local spots = teamSize() - #keys - (healer and 1 or 0)
		local pool = ordered(ctx, isDamage)
		-- Sorcerer King + Pure-White Devil: +30% ATK, +30% Special, +20% DEF.
		if tank == "overseer" then
			local at = table.find(pool, "sorcerer")
			if at and at > spots and spots > 0 then
				table.remove(pool, at)
				table.insert(pool, spots, "sorcerer")
			end
		end
		for _, accept in ipairs({ ofClass("support"), ofClass("tank"), ofClass("healer") }) do
			if #pool < spots then
				for _, key in ipairs(ordered(ctx, accept)) do
					if key ~= tank and key ~= healer then
						table.insert(pool, key)
					end
				end
			end
		end
		for index = 1, math.min(spots, #pool) do
			table.insert(keys, pool[index])
		end
		if healer then
			table.insert(keys, healer)
		end
		info.tank, info.healer = tank, healer
		return place(keys, info.trainee), info
	end

	local function teamScore(ctx, keys)
		return gearedPower(ctx.d, keys)
	end
	roleCache.score = function(d, keys)
		return teamScore({ d = d }, keys)
	end
	local function composePower(ctx)
		local all = {}
		for key in pairs(ctx.d.owned) do
			if usable(ctx, key) then
				table.insert(all, key)
			end
		end
		table.sort(all, function(a, b)
			local va, vb = value(ctx, a), value(ctx, b)
			if va ~= vb then
				return va > vb
			end
			local ra, rb = RANK[a] or 99, RANK[b] or 99
			if ra ~= rb then
				return ra < rb
			end
			return a < b
		end)
		local size = math.min(teamSize(), #all)
		local function climb(keys)
			local best = teamScore(ctx, keys)
			for _ = 1, 3 do
				local improved = false
				for slot = 1, size do
					for index, key in ipairs(all) do
						if (index <= 14 or RANK[key]) and not table.find(keys, key) then
							local try = table.clone(keys)
							try[slot] = key
							local score = teamScore(ctx, try)
							if score > best then
								best, keys, improved = score, try, true
							end
						end
					end
				end
				if not improved then
					break
				end
			end
			return keys, best
		end
		local keys, best = climb(table.move(all, 1, size, 1, {}))
		local info = {}
		-- A full team-up is tried only for heroes who can play today. The
		-- trained look (who to level next) stays on the strongest four, so a
		-- level 1 partner never gets simulated into the team.
		local Passives = not ctx.trained and gameModule(Shared, "Passives") or nil
		if Passives and type(Passives.TeamUps) == "table" then
			for _, up in ipairs(Passives.TeamUps) do
				local pair, ready = {}, true
				for _, key in ipairs(up.keys or {}) do
					if ctx.d.owned[key] == nil or not usable(ctx, key) then
						ready = false
						break
					end
					table.insert(pair, key)
				end
				if ready and #pair > 0 and #pair <= size then
					for _, key in ipairs(all) do
						if #pair >= size then
							break
						end
						if not table.find(pair, key) then
							table.insert(pair, key)
						end
					end
					local other, score = climb(pair)
					if score > best then
						keys, best, info.teamUp = other, score, up.name
					end
				end
			end
		end
		return place(keys), info
	end

	-- Why these heroes, and why a favourite you own is on the bench.
	local function explain(d, keys, info, style)
		local lines = {}
		local function name(key)
			return heroName(key, d)
		end
		local damage = {}
		for _, key in ipairs(keys) do
			if key ~= info.tank and key ~= info.healer then
				table.insert(damage, name(key))
			end
		end
		if style == "Max Power" then
			table.insert(lines, "Strongest four by the game's own power: " .. table.concat(damage, ", "))
			if info.teamUp then
				table.insert(lines, "Team-up on: " .. info.teamUp)
			else
				table.insert(lines, "No team-up beat these four")
			end
		else
			if info.tank then
				table.insert(lines, name(info.tank) .. (info.trainee == info.tank and " is learning to tank (at the back for now)" or " tanks up front (best tank you have ready)"))
			end
			table.insert(lines, table.concat(damage, ", ") .. " do the damage (strongest you have ready)")
			if info.healer then
				table.insert(lines, name(info.healer) .. (info.trainee == info.healer and " is training as your healer" or " heals from the back"))
			end
		end
		if table.find(keys, "sorcerer") and table.find(keys, "overseer") then
			table.insert(lines, "Team-Up on: +30% ATK, +30% Special, +20% DEF")
		end
		local out = {}
		for _, key in ipairs(PRIORITY) do
			if d.owned[key] ~= nil and not table.find(keys, key) then
				local why
				local role = roleOf(key)
				if not roleReady(d, key) then
					why = "Lv " .. tostring((levelOf(d, key))) .. (role == "healer" and info.healer and ", your healer is already trained" or ", needs training")
				elseif style == "Max Power" then
					why = "lower power than the four in"
				elseif role == "support" then
					why = "supports only play in Max Power"
				elseif role == "healer" then
					why = info.healer and "healer spot is taken" or "no healer in this style"
				elseif role == "tank" then
					why = "tank spot is taken"
				else
					why = "damage spots are full"
				end
				table.insert(out, name(key) .. " (" .. why .. ")")
			end
		end
		if #out > 0 then
			table.insert(lines, "On the bench: " .. table.concat(out, ", "))
		end
		return table.concat(lines, "\n")
	end

	roleCache.pick = function(d, style, forRun)
		local ctx = newContext(d)
		local keys, info
		if style == "Max Power" then
			keys, info = composePower(ctx)
		else
			keys, info = composeRoles(ctx, forRun)
		end
		if not forRun and style == STATE.teamStyle then
			roleCache.text = explain(d, keys, info, style)
		end
		return keys, rankPower(d, keys)
	end

	-- The hero to train next: the first one that would be in the team if
	-- everybody was fully trained, but isn't trained yet.
	STATE.wantedTrainee = function(d)
		local ctx = newContext(d, true)
		local keys
		if STATE.teamStyle == "Max Power" then
			keys = composePower(ctx)
		else
			keys = composeRoles(ctx, true)
		end
		table.sort(keys, function(a, b)
			return value(ctx, a) > value(ctx, b)
		end)
		-- A second healer isn't worth the scrolls and gems: in Abyss raids Golden
		-- Gangstar won exactly as often as an already trained healer.
		local haveHealer = false
		for key in pairs(d.owned) do
			if classOf(key) == "healer" and roleReady(d, key) then
				haveHealer = true
			end
		end
		for _, key in ipairs(keys) do
			local awakened = type(d.evo) == "table" and d.evo[key] == true
			local spare = haveHealer and classOf(key) == "healer" and not roleReady(d, key)
			if not spare and not ctx.inTeam[key] and not (awakened and levelOf(d, key) >= maxLevelOf(d, key)) then
				local replaces
				for _, member in ipairs(d.team or {}) do
					if not table.find(keys, member) and (not replaces or roleOf(member) == roleOf(key)) then
						replaces = member
					end
				end
				return key, replaces
			end
		end
	end
end

local function bestTeam(d)
	return roleCache.pick(d, "Max Power")
end
local function roleTeam(d, forRun)
	return roleCache.pick(d, STATE.teamStyle == "Tank + 3 Damage" and "Tank + 3 Damage" or "Healer + Tank", forRun)
end

local function pickTeam(d)
	if STATE.teamStyle == "Max Power" then
		return bestTeam(d)
	end
	return roleTeam(d)
end

-- Called right before a story/raid/boss rush starts: swaps a hero that's
-- still training out for the run. Auto Best Team puts it back afterwards.
local function runTeam(d)
	if STATE.autoTeam ~= true or STATE.teamStyle == "Max Power" then
		return d.team or {}
	end
	return (roleTeam(d, true))
end
local runPowerCache = { at = -math.huge, value = 0 }
STATE.runTeamPower = function(d)
	-- The modes panel asks for this every refresh; the pick is heavy, so cache it.
	if os.clock() - runPowerCache.at > 10 then
		runPowerCache.at, runPowerCache.value = os.clock(), teamPower(d, runTeam(d))
	end
	return runPowerCache.value
end
STATE.strongestTeam = bestTeam
STATE.prepareRunTeam = function()
	local d = data()
	if not d or STATE.autoTeam ~= true or STATE.teamStyle == "Max Power" then
		return
	end
	local pick = runTeam(d)
	local current = d.team or {}
	local same = #pick == #current
	for index, key in ipairs(pick) do
		if current[index] ~= key then
			same = false
		end
	end
	if same or #pick == 0 then
		return
	end
	if fire("SetTeam", pick) then
		d.team = table.clone(pick)
		task.wait(0.6)
		if STATE.equipBestGear then
			pcall(STATE.equipBestGear)
		end
	end
end

STATE.bestTeam = function()
	local d = data()
	if d then
		return pickTeam(d)
	end
end

local function sameTeam(a, b)
	if #a ~= #b then
		return false
	end
	local set = {}
	for _, key in ipairs(a) do
		set[key] = true
	end
	for _, key in ipairs(b) do
		if not set[key] then
			return false
		end
	end
	return true
end

local function stepTeam(force)
	if STATE.autoTeam ~= true and not force then
		return
	end
	if os.clock() < team.nextAt and not force then
		return
	end
	-- A team change restarts the fight, so never swap during a story/raid run.
	if type(STATE.modeBusy) == "function" and STATE.modeBusy() then
		team.lastText = "Waiting for the story/raid run to end before changing the team"
		return
	end
	team.nextAt = os.clock() + 45
	local d = data()
	if not d then
		return
	end
	local current = d.team or {}
	local now = rankPower(d, current)
	local shown = teamPower(d, current)
	local roleMode = STATE.teamStyle ~= "Max Power"
	local pick, power = pickTeam(d)
	local same = sameTeam(pick, current)
	if same and roleMode then
		-- Order matters here: slot 1 is the front line.
		for index, key in ipairs(pick) do
			if current[index] ~= key then
				same = false
				break
			end
		end
	end
	if #pick == 0 or same then
		team.lastText = roleMode and ("Your best team is in (" .. shortNumber(shown) .. " power with gear)")
			or ("Your team is already the strongest (" .. shortNumber(shown) .. " power)")
		return
	end
	if not force and not roleMode and roleCache.score(d, pick) < roleCache.score(d, current) * 1.03 then
		team.lastText = "Best team found is only a little stronger; keeping yours"
		return
	end
	if fire("SetTeam", pick) then
		d.team = table.clone(pick)
		stats.teamChanges += 1
		local names = {}
		for _, key in ipairs(pick) do
			table.insert(names, heroName(key, d))
		end
		team.lastText = "Team set: " .. table.concat(names, ", ") .. " (gear moves over next)"
		notify(roleMode and "Team set" or "Stronger team set", table.concat(names, ", "))
		if STATE.equipBestGear then
			task.wait(0.6)
			pcall(STATE.equipBestGear)
		end
		noteActivity(team.lastText)
	end
end
STATE.setBestTeam = function()
	stepTeam(true)
	return team.lastText
end

-- Free rewards ------------------------------------------------------------------

local claims = { nextAt = 0, groupTried = false }
local function claimReply(reply, label)
	if type(reply) == "table" and reply.ok then
		stats.claimed += 1
		noteActivity("Claimed " .. label)
		return 1
	end
	return 0
end

local function stepClaims(force)
	if STATE.autoClaim ~= true and not force then
		return 0
	end
	if os.clock() < claims.nextAt and not force then
		return 0
	end
	claims.nextAt = os.clock() + 15
	local d = data()
	if not d then
		return 0
	end
	local got = 0
	local ok, ready = pcall(Meta.Claimable, d)
	ready = ok and type(ready) == "table" and ready or {}
	if ready.daily then
		got += claimReply(invoke("Claim", "daily"), "the daily gift")
	end
	if ready.missions or ready.milestones then
		got += claimReply(invoke("Claim", "all"), "missions and achievements")
		ok, ready = pcall(Meta.Claimable, d)
		ready = ok and type(ready) == "table" and ready or {}
		if ready.missions then
			got += claimReply(invoke("Claim", "bonus"), "the mission bonus")
		end
	end
	if ready.index then
		for _, milestone in ipairs(Meta.Milestones or {}) do
			if milestone.sec == "index" and not (type(d.ms) == "table" and d.ms[milestone.id]) then
				local okProgress, progress = pcall(Meta.MilestoneProgress, d, milestone)
				if okProgress and (tonumber(progress) or 0) >= (tonumber(milestone.goal) or math.huge) then
					got += claimReply(invoke("Claim", "milestone", milestone.id), "an Index reward")
				end
			end
		end
	end
	if type(d.offline) == "table" then
		got += claimReply(invoke("Claim", "offline"), "offline rewards")
	end
	if (tonumber(d.wbBags) or 0) > 0 then
		got += claimReply(invoke("WorldBoss", "openbag"), "a World Boss bag")
	end
	-- Free daily XP for the VIP track (VIP owners only, the game pays gems per rank).
	local Track = gameModule(Shared, "CrownTrack")
	if Track and type(Track.DailyAmount) == "function" and os.clock() >= (claims.vipAt or 0) then
		local okDaily, amount = pcall(Track.DailyAmount, d.crownXP, d.passOwn, d.crownClaimDay, d.day)
		if okDaily and (tonumber(amount) or 0) > 0 then
			claims.vipAt = os.clock() + 600
			local reply = invoke("ClaimDailyVipXP")
			if reply and not (type(reply) == "table" and reply.ok == false) then
				got += 1
				noteActivity("Claimed " .. tostring(amount) .. " daily VIP XP")
			end
		end
	end
	return got
end
STATE.claimNow = function()
	return stepClaims(true)
end

-- Extras (v1.1.0): story, raids, boss rush, pets, crests, ramen, tavern, guild
-- and codes. Everything goes through the same remotes the game's own buttons
-- use.
local Pets = gameModule(Shared, "Pets")
local Crests = gameModule(Shared, "Crests")
local Ramen = gameModule(Shared, "Ramen")
local Tavern = gameModule(Shared, "Tavern")
local Story = gameModule(Shared, "Story")
local Raid = gameModule(Shared, "Raid")
local BossRush = gameModule(Shared, "BossRush")
local ElemRush = gameModule(Shared, "ElemRush")
local Elements = gameModule(Shared, "Elements")
elevate()

local function replyText(reply)
	if type(reply) == "table" then
		return tostring(reply.msg or (reply.ok and "ok") or "refused")
	end
	return tostring(reply)
end

-- Story, raids and boss rush --------------------------------------------------------
-- The game tells the client when a run ends through its "Battle" event
-- (storyend / raidend / rushend). Infinite waves come back by themselves
-- about 30 seconds after a run ends.

local RAID_BOSS_OPTIONS = { "Arsenal Horror", "Siege Golem", "Twin Devils", "Rotate" }
local RAID_DIFF_OPTIONS = { "Auto", "Normal", "Nightmare", "Abyss" }
STATE.raidBossOptions = RAID_BOSS_OPTIONS
STATE.raidDiffOptions = RAID_DIFF_OPTIONS

local modes = {
	busy = nil,
	since = 0,
	nextAt = 0,
	storyFails = {},
	-- Every loss on a new stage, kept across pauses: [diff:stage] = { fails, power, at }
	stageTries = {},
	replayBlock = {},
	raidDiffBlock = {},
	raidLost = {},
	storyPauseUntil = 0,
	raidPauseUntil = 0,
	rushPauseUntil = 0,
	erPauseUntil = 0,
	erLost = {},
	erWins = 0,
	erLosses = 0,
	erText = "",
	raidTurn = 0,
	lastText = "",
	stories = 0,
	storyLosses = 0,
	raids = 0,
	raidLosses = 0,
	rushes = 0,
	gems = 0,
}
STATE.modes = modes

local function teamPowerNow(d)
	local ok, power = pcall(Meta.TeamPower, d)
	return ok and tonumber(power) or 0
end

-- Element Rush only lets one element in, so its fights swap the team; this
-- puts the team from before the fight back.
local function restoreMainTeam()
	local prev = modes.erPrevTeam
	modes.erPrevTeam = nil
	if type(prev) == "table" and #prev > 0 and fire("SetTeam", prev) then
		local d = data()
		if d then
			d.team = table.clone(prev)
		end
	end
end

-- True when the run that just ended was started by the hub and its switch is
-- still on. Runs the player started by hand are never closed for them.
modes.own = {}
modes.endedOwn = function(kind, flag)
	local own = modes.own[kind] == true
	modes.own[kind] = nil
	return own and STATE[flag] == true
end

local function onBattleEvent(name, payload)
	if type(payload) ~= "table" then
		return
	end
	if name == "storyend" then
		modes.busy = nil
		modes.lastEndAt = os.clock()
		modes.gems += tonumber(payload.gems) or 0
		local stage = tonumber(payload.stage) or 0
		local replay = modes.replay
		if replay and replay.stage == stage and tostring(replay.diff) == tostring(payload.diff) then
			-- A star replay: never counts toward the "lost twice" pause.
			modes.replay = nil
			local key = tostring(replay.diff) .. ":" .. tostring(stage)
			if payload.win == true then
				local stars = tonumber(payload.stars) or 0
				modes.starReplays = (modes.starReplays or 0) + 1
				modes.lastText = string.format("Replayed stage %d: %d stars (+%s gems)", stage, stars, tostring(payload.gems or 0))
				if stars < 3 then
					modes.replayBlock[key] = os.clock() + 600
				end
			else
				modes.replayBlock[key] = os.clock() + 1800
				modes.lastText = string.format("Star replay of stage %d lost, skipping it for 30 min", stage)
			end
			modes.nextAt = os.clock() + 2
			noteActivity(modes.lastText)
			return
		end
		local key = tostring(payload.diff) .. ":" .. tostring(stage)
		if payload.win == true then
			modes.stories += 1
			modes.storyFails[key] = nil
			modes.stageTries[key] = nil
			modes.lastText = string.format("Story stage %d won (%s stars, +%s gems)", stage, tostring(payload.stars or "?"), tostring(payload.gems or 0))
			modes.nextAt = os.clock() + 2
		else
			modes.storyLosses += 1
			modes.storyFails[key] = (modes.storyFails[key] or 0) + 1
			local tries = modes.stageTries[key] or { fails = 0 }
			tries.fails += 1
			local dNow = data()
			tries.power = dNow and (STATE.runTeamPower and STATE.runTeamPower(dNow) or teamPowerNow(dNow)) or 0
			tries.at = os.clock()
			modes.stageTries[key] = tries
			modes.lastText = string.format("Story stage %d lost", stage)
			if modes.storyFails[key] >= 2 then
				-- Lost it twice: farm waves for a while and get stronger first.
				modes.storyPauseUntil = os.clock() + 900
				modes.storyFails[key] = nil
				modes.lastText ..= " twice, trying again in 15 min"
			end
			modes.nextAt = os.clock() + 4
		end
		noteActivity(modes.lastText)
	elseif name == "raidend" then
		modes.busy = nil
		modes.lastEndAt = os.clock()
		if not modes.endedOwn("Raid", "autoRaid") then
			-- The player's own raid (or their party's): leaving here would drop
			-- them out of the party and stop the game's own Auto Raid. Other
			-- modes wait too, so they don't jump in before the next one starts.
			modes.lastText = payload.result == "win" and ("Raid won (" .. tostring(payload.time or "?") .. "s)") or "Raid lost"
			modes.nextAt = os.clock() + (tonumber(payload.autoIn) or 5) + 10
			noteActivity(modes.lastText)
			return
		end
		task.spawn(invoke, "Raid", "leave")
		local raidKey = tostring(modes.raidDiffIndex) .. ":" .. tostring(modes.raidBossNow)
		if payload.result == "win" then
			modes.raids += 1
			modes.raidLost[raidKey] = nil
			modes.lastText = "Raid won (" .. tostring(payload.time or "?") .. "s)"
			-- The game takes the next raid right after leaving this one (measured
			-- over 5 raids), so no time goes to waves in between.
			modes.nextAt = os.clock() + 0.6
		else
			modes.raidLosses += 1
			local lostIndex = modes.raidDiffIndex
			if STATE.raidDiff == "Auto" and lostIndex and lostIndex > 1 then
				-- Lost on a harder difficulty: that boss on that difficulty waits
				-- until the team is 5% stronger than when it lost (and 1 h has
				-- passed). Other bosses / easier raids are played meanwhile.
				local dNow = data()
				local lostPower = dNow and (STATE.runTeamPower and STATE.runTeamPower(dNow) or teamPowerNow(dNow)) or 0
				local before = modes.raidLost[raidKey]
				modes.raidLost[raidKey] = { power = math.max(lostPower, before and before.power or 0), at = os.clock() }
				local def = Raid and Raid.Diffs and Raid.Diffs[lostIndex]
				local boss = Raid and Raid.Bosses and Raid.Bosses[modes.raidBossNow]
				modes.lastText = "Raid lost on " .. tostring(def and def.name or "that difficulty") .. " (" .. tostring(boss and boss.name or "boss") .. "), retrying it at " .. shortNumber(modes.raidLost[raidKey].power * 1.05) .. " power"
			else
				modes.raidPauseUntil = os.clock() + 1200
				modes.lastText = "Raid lost, trying again in 20 min"
			end
			modes.nextAt = os.clock() + 4
		end
		noteActivity(modes.lastText)
	elseif name == "rushwin" then
		-- The game waits 15 s for an answer after every boss: go on right away.
		-- A rush the player started keeps their own Auto Continue choice.
		local d = data()
		local opts = d and d.opts
		if STATE.autoRush == true and (modes.own["Boss Rush"] == true or not (type(opts) == "table" and opts.rushAuto == false)) then
			task.spawn(function()
				for _ = 1, 8 do
					local reply = invoke("Rush", "continue")
					if type(reply) == "table" and reply.ok then
						modes.rushSkips = (modes.rushSkips or 0) + 1
						return
					end
					task.wait(0.4)
				end
			end)
		end
	elseif name == "rushend" then
		modes.busy = nil
		modes.lastEndAt = os.clock()
		modes.rushes += 1
		modes.gems += tonumber(payload.gems) or 0
		modes.rushPauseUntil = os.clock() + 3600
		modes.lastText = string.format("Boss Rush over: beat %s/%s bosses (+%s gems)", tostring(payload.reached or 0), tostring(payload.of or 10), tostring(payload.gems or 0))
		modes.nextAt = os.clock() + 3
		-- Leave the results screen so the next raid/story is allowed.
		if modes.endedOwn("Boss Rush", "autoRush") then
			task.spawn(invoke, "Rush", "leave")
		end
		noteActivity(modes.lastText)
	elseif name == "erushend" then
		if modes.busy == "Element Rush" then
			modes.busy = nil
		end
		modes.lastEndAt = os.clock()
		if not modes.endedOwn("Element Rush", "autoElemRush") then
			restoreMainTeam()
			return
		end
		task.spawn(function()
			invoke("Elem", "leave")
			task.wait(1)
			restoreMainTeam()
		end)
		local bossKey = tostring(payload.key or modes.erBoss or "")
		local boss = ElemRush and ElemRush.Bosses and ElemRush.Bosses[bossKey]
		local bossName = boss and boss.name or "the boss"
		if payload.result == "win" then
			modes.erWins += 1
			modes.erLost[bossKey] = nil
			modes.lastText = "Element Rush: beat " .. bossName .. (type(payload.item) == "table" and ", got gear!" or "")
			modes.erPauseUntil = os.clock() + 5
		else
			modes.erLosses += 1
			local lostPower = modes.erPower or 0
			modes.erLost[bossKey] = { power = lostPower, at = os.clock() }
			local left = math.clamp((tonumber(payload.hp) or 0) / math.max(1, tonumber(payload.maxHp) or 1), 0, 1)
			modes.lastText = string.format("Element Rush: lost to %s (%d%% HP left), retrying at %s power", bossName, math.max(1, math.ceil(left * 100)), shortNumber(lostPower * 1.05))
		end
		modes.nextAt = os.clock() + 4
		noteActivity(modes.lastText)
	elseif name == "gbossend" and payload.world == true then
		-- The World Boss wipes most teams in seconds. Go straight back in: every
		-- fight adds damage and the boss is only there for a short while.
		if modes.busy == "World Boss" then
			modes.busy = nil
		end
		modes.lastEndAt = os.clock()
		modes.wbHit = tonumber(payload.damage) or 0
		modes.wbText = string.format("World Boss: %s damage so far", shortNumber(tonumber(payload.total) or 0))
		modes.wbNextAt, modes.nextAt = os.clock() + 1, os.clock() + 1
	elseif name == "gbossend" and payload.world ~= true and payload.dummy ~= true then
		if modes.busy == "Guild Boss" then
			modes.busy = nil
		end
		modes.lastEndAt = os.clock()
		modes.gbLast = tonumber(payload.damage) or 0
		modes.gbTeam = table.clone((data() or {}).team or {})
		modes.lastText = string.format("Guild Boss: %s damage, %s HP left%s", shortNumber(modes.gbLast), shortNumber(tonumber(payload.left) or 0), payload.fell and " (it fell!)" or "")
		modes.gbText = modes.lastText
		modes.gbNextAt = os.clock() + 8
		modes.nextAt = os.clock() + 5
		noteActivity(modes.lastText)
		-- Close the results screen so waves and runs carry on.
		if modes.endedOwn("Guild Boss", "autoGuildBoss") then
			task.delay(3, invoke, "Guild", "bossquit")
		end
	elseif name == "secret" and payload.op == "offer" then
		-- A Secret Boss shows up now and then during waves or story: gems,
		-- scrolls and a shot at Mythic+ gear. Losing sends the waves back to the
		-- start (best wave stays), so it only fights with a clear power edge.
		if STATE.autoSecretBoss ~= true then
			return
		end
		local d = data()
		local power = d and teamPowerNow(d) or 0
		local rec = tonumber(payload.rec) or 0
		if power >= rec * 1.2 then
			modes.secretPrev, modes.secretPrevSince = modes.busy, modes.since
			modes.busy, modes.since = "Secret Boss", os.clock()
			modes.lastText = "Fighting the Secret Boss (" .. shortNumber(power) .. " power vs " .. shortNumber(rec) .. ")"
			noteActivity(modes.lastText)
			task.spawn(function()
				local reply = invoke("Secret", "fight")
				if type(reply) ~= "table" or not reply.ok then
					if modes.busy == "Secret Boss" then
						modes.busy, modes.since = modes.secretPrev, modes.secretPrevSince or os.clock()
					end
					noteActivity("Secret Boss fight refused: " .. replyText(reply))
				end
			end)
		else
			modes.lastText = "Skipped the Secret Boss: needs " .. shortNumber(rec * 1.2) .. " power to be safe (team has " .. shortNumber(power) .. ")"
			noteActivity(modes.lastText)
			task.spawn(invoke, "Secret", "ignore")
		end
	elseif name == "secretend" then
		if modes.busy == "Secret Boss" then
			modes.busy, modes.since = modes.secretPrev, modes.secretPrevSince or os.clock()
		end
		modes.secretPrev = nil
		modes.gems += tonumber(payload.gems) or 0
		if payload.win == true then
			modes.secrets = (modes.secrets or 0) + 1
			modes.lastText = "Beat the Secret Boss (+" .. tostring(payload.gems or 0) .. " gems" .. (payload.item and ", got treasure!" or "") .. ")"
			if payload.item then
				notify("Secret Boss treasure!", "Check your gear bag")
			end
		else
			modes.lastText = "Lost to the Secret Boss"
		end
		noteActivity(modes.lastText)
	elseif name == "arenaend" then
		local ours = modes.busy == "Arena" or modes.own["Arena"] == true
		if modes.busy == "Arena" then
			modes.busy = nil
			modes.lastEndAt = os.clock()
			modes.nextAt = os.clock() + 3
		end
		modes.own["Arena"] = nil
		if ours and STATE.arena and STATE.arena.onEnd then
			STATE.arena.onEnd(payload)
		end
	elseif name == "dgturn" and STATE.dungeon then
		STATE.dungeon.onTurn(payload)
	elseif name == "dgchoice" and STATE.dungeon then
		STATE.dungeon.onChoice(payload)
	elseif name == "dgend" and STATE.dungeon then
		STATE.dungeon.onEnd(payload)
	end
end

do
	local battleRemote = Remotes:FindFirstChild("Battle")
	if battleRemote and battleRemote:IsA("RemoteEvent") then
		trackConnection(battleRemote.OnClientEvent:Connect(function(name, payload)
			if not running() then
				return
			end
			pcall(onBattleEvent, name, payload)
		end))
	end
end

local function raidBossWeight(key)
	local boss = Raid and Raid.Bosses and Raid.Bosses[key] or {}
	return (tonumber(boss.hpW) or 5) * (tonumber(boss.atkMul) or 1)
end

-- A boss lost on a harder difficulty is skipped there (and so is every boss
-- that's a lot tougher) until the team is 5% stronger than when it lost and an
-- hour has passed. One that's about as tough still gets its own try: a team
-- that lost to Arsenal Horror on Abyss beat Siege Golem there every time.
local function raidLostBlocks(index, key, power)
	local prefix = tostring(index) .. ":"
	for lostKey, lost in pairs(modes.raidLost) do
		local lostBoss = string.sub(lostKey, 1, #prefix) == prefix and string.sub(lostKey, #prefix + 1) or nil
		if lostBoss and (lostBoss == key or raidBossWeight(key) > raidBossWeight(lostBoss) * 1.2) then
			if os.clock() < (lost.at or 0) + 3600 or power < (lost.power or 0) * 1.05 then
				return true
			end
		end
	end
	return false
end

-- Harder raids on Rotate try the easiest boss first (least HP, softest hits).
local function raidBossFor(index, power)
	local list = Raid and Raid.List or {}
	if STATE.raidBoss ~= "Rotate" then
		for _, key in ipairs(list) do
			local boss = Raid.Bosses and Raid.Bosses[key]
			if boss and boss.name == STATE.raidBoss then
				return not raidLostBlocks(index, key, power) and key or nil
			end
		end
		return nil
	end
	local sorted = table.clone(list)
	table.sort(sorted, function(a, b)
		return raidBossWeight(a) < raidBossWeight(b)
	end)
	for _, key in ipairs(sorted) do
		if not raidLostBlocks(index, key, power) then
			return key
		end
	end
	return nil
end

local function raidBossKey()
	local list = Raid and Raid.List or {}
	if STATE.raidBoss == "Rotate" then
		modes.raidTurn = modes.raidTurn % math.max(1, #list) + 1
		return list[modes.raidTurn]
	end
	for _, key in ipairs(list) do
		local boss = Raid.Bosses and Raid.Bosses[key]
		if boss and boss.name == STATE.raidBoss then
			return key
		end
	end
	return list[1]
end

-- The hardest raid difficulty your team clearly beats (1.5x its power target:
-- a team right at the target still loses; Nightmare at 1.25x lost too). A loss
-- on a harder difficulty blocks only that boss there (see raidLostBlocks).
local function raidDiff(d)
	local diffs = Raid and Raid.Diffs or {}
	local power = STATE.runTeamPower and STATE.runTeamPower(d) or teamPowerNow(d)
	if STATE.raidDiff ~= "Auto" then
		for index, diff in ipairs(diffs) do
			if string.lower(diff.name or "") == string.lower(STATE.raidDiff or "") then
				return index, diff
			end
		end
	end
	local pick, pickDiff
	for index, diff in ipairs(diffs) do
		if power >= (tonumber(diff.rec) or math.huge) * 1.5 and (index == 1 or raidBossFor(index, power)) then
			pick, pickDiff = index, diff
		end
	end
	return pick, pickDiff
end
STATE.raidDiffNow = function()
	local d = data()
	if d then
		return raidDiff(d)
	end
end

local function rushRec()
	local rush = BossRush and BossRush.Rushes and BossRush.Rushes[1]
	if not rush then
		return math.huge
	end
	-- The game's own target is too low: at 1.03x it lost to the first boss.
	local ok, rec = pcall(BossRush.RecPower, rush, 1)
	return ok and tonumber(rec) and tonumber(rec) * 1.3 or math.huge
end
STATE.rushRec = rushRec

-- A start can be refused because another run is going ("Finish the raid
-- first", "already in a party") - e.g. after re-running the hub mid-run - or
-- because a finished story's results screen is still up. Wait for a real run;
-- close a stale results screen.
local RUN_CHECKS = {
	Story = { "StoryUI", "InStory" },
	["Boss Rush"] = { "BossRushUI", "InRush" },
	Raid = { "RaidUI", "InRaid" },
	["Element Rush"] = { "ElemRushUI", "InFight" },
	Arena = { "ArenaSeasonUI", "InArena" },
	Dungeon = { "DungeonUI", "InFight" },
}

local function handleBusyRefusal(reply)
	local text = string.lower(replyText(reply))
	if not (string.find(text, "finish", 1, true) or string.find(text, "already in", 1, true)) then
		return false
	end
	-- A story that just ended still has its results screen up: try again in
	-- a few seconds instead of waiting on it.
	if os.clock() - (modes.lastEndAt or -100) < 10 then
		modes.nextAt = os.clock() + 4
		return true
	end
	local checks = { StoryUI = "InStory", BossRushUI = "InRush", RaidUI = "InRaid", ElemRushUI = "InFight" }
	local labels = { StoryUI = "Story", BossRushUI = "Boss Rush", RaidUI = "Raid", ElemRushUI = "Element Rush" }
	for moduleName, fnName in pairs(checks) do
		local module = gameModule(ClientFolder, moduleName)
		local check = module and module[fnName]
		if type(check) == "function" then
			local okCheck, value = pcall(check)
			if okCheck and value == true then
				modes.busy, modes.since = labels[moduleName], os.clock()
				return true
			end
		end
	end
	invoke("Story", "leave")
	invoke("Rush", "leave")
	-- Only Auto Raid needs the raid lobby: never pull the player out of a party
	-- they joined themselves just to play something else.
	if STATE.autoRaid == true then
		invoke("Raid", "leave")
	end
	modes.nextAt = os.clock() + 3
	return true
end

-- A finished story keeps its results screen counted as "in a story" for a
-- while, and raids / Boss Rush refuse to start until it's closed (a new
-- story start replaces it by itself). Close it before starting those.
local function closeStoryResults()
	if modes.busy or os.clock() - (modes.lastEndAt or -100) > 90 then
		return
	end
	local module = gameModule(ClientFolder, "StoryUI")
	local check = module and module.InStory
	if type(check) == "function" then
		local okCheck, value = pcall(check)
		if okCheck and value == true then
			invoke("Story", "leave")
			task.wait(0.5)
		end
	end
end

local function tryRush(d)
	if STATE.autoRush ~= true or os.clock() < modes.rushPauseUntil then
		return false
	end
	local rush = BossRush and BossRush.Rushes and BossRush.Rushes[1]
	if not rush then
		return false
	end
	local okRest, rest = pcall(BossRush.RestLeft, d.rushClearAt, serverNow())
	if okRest and (tonumber(rest) or 0) > 0 then
		modes.rushPauseUntil = os.clock() + math.min(600, tonumber(rest) + 1)
		return false
	end
	if (STATE.runTeamPower and STATE.runTeamPower(d) or teamPowerNow(d)) < rushRec() then
		modes.rushPauseUntil = os.clock() + 300
		return false
	end
	closeStoryResults()
	pcall(STATE.prepareRunTeam)
	local reply = invoke("Rush", "start", rush.id)
	if type(reply) == "table" and reply.ok then
		modes.busy, modes.since = "Boss Rush", os.clock()
		modes.own["Boss Rush"] = true
		noteActivity("Started the Boss Rush")
		return true
	end
	if handleBusyRefusal(reply) then
		return true
	end
	modes.rushPauseUntil = os.clock() + 600
	noteActivity("Boss Rush refused: " .. replyText(reply))
	return false
end

-- Element Rush ----------------------------------------------------------------------
-- Five element bosses, 3 wins each per day; an Elemental Key buys one more
-- fight once those are used. Only heroes of the boss's weak element may
-- enter, so it builds the strongest 4 of that element, fights, then puts the
-- main team back. The game calls it extremely hard: it only fights once that
-- team reaches the boss's power target (1.1x for a key fight), and a loss
-- waits for 5% more power and an hour.
local function elemTeam(d, bossKey)
	local solo = {}
	for key in pairs(d.owned or {}) do
		local okAllowed, allowed = pcall(ElemRush.Allowed, bossKey, key, Elements)
		if okAllowed and allowed then
			solo[#solo + 1] = { key = key, power = teamPowerNow(setmetatable({ team = { key } }, { __index = d })) }
		end
	end
	table.sort(solo, function(a, b)
		return a.power > b.power
	end)
	local pick = {}
	for index = 1, math.min(tonumber(ElemRush.TeamSize) or 4, #solo) do
		pick[index] = solo[index].key
	end
	return pick, teamPowerNow(setmetatable({ team = pick }, { __index = d }))
end

local function elemNeed(bossKey)
	local boss = ElemRush.Bosses and ElemRush.Bosses[bossKey] or {}
	local weight = math.max(tonumber(boss.hpW) or 1, tonumber(boss.atkW) or 1)
	return (tonumber(ElemRush.Rec) or math.huge) * weight
end

local function elemKeysLeft(d)
	local ok, count = pcall(Pets.Eggs, d, "ekey")
	return ok and tonumber(count) or tonumber(d.elemKeys) or 0
end

-- The bosses ticked in the menu, saved as "er_puck,er_adam". Nothing ticked (or
-- only bosses the game has since removed) means all of them.
function STATE.elemWanted()
	local wanted, count = {}, 0
	for bossKey in string.gmatch(tostring(STATE.elemBosses or ""), "[^,]+") do
		if ElemRush and table.find(ElemRush.List or {}, bossKey) then
			wanted[bossKey] = true
			count += 1
		end
	end
	return count > 0 and wanted or nil
end
function STATE.elemLabel(bossKey)
	local boss = ElemRush and ElemRush.Bosses and ElemRush.Bosses[bossKey]
	if type(boss) ~= "table" then
		return bossKey
	end
	local element = tostring(boss.element or "")
	return string.format("%s (%s)", tostring(boss.name or bossKey), string.upper(string.sub(element, 1, 1)) .. string.sub(element, 2))
end

-- Picks the boss to fight (free wins before keys, biggest power edge first)
-- and keeps a status line about the closest one.
local function elemPick(d)
	local wanted = STATE.elemWanted()
	local keys = elemKeysLeft(d)
	local best, closest
	local freeLeft = 0
	for _, bossKey in ipairs(ElemRush.List or {}) do
		local okLeft, left = pcall(ElemRush.WinsLeft, d, bossKey, d.day)
		left = okLeft and tonumber(left) or 0
		local skipped = wanted ~= nil and not wanted[bossKey]
		freeLeft += skipped and 0 or left
		if not skipped and (left > 0 or (STATE.elemUseKeys == true and keys > 0)) then
			local pick, power = elemTeam(d, bossKey)
			local useKey = left <= 0
			local need = elemNeed(bossKey) * (useKey and 1.1 or 1)
			local lost = modes.erLost[bossKey]
			local blocked = lost and (os.clock() < lost.at + 3600 or power < lost.power * 1.05)
			local entry = { boss = bossKey, team = pick, power = power, need = need, key = useKey, ratio = power / need }
			if #pick > 0 and not blocked and power >= need then
				if not best or (best.key and not useKey) or (best.key == useKey and entry.ratio > best.ratio) then
					best = entry
				end
			end
			if #pick > 0 and (not closest or entry.ratio > closest.ratio) then
				closest = entry
			end
		end
	end
	local keyText = keys > 0 and (" · " .. keys .. " key" .. (keys == 1 and "" or "s")) or ""
	if best then
		modes.erText = "Element Rush: ready" .. keyText
	elseif closest then
		local boss = ElemRush.Bosses[closest.boss]
		local names = {}
		for _, key in ipairs(closest.team) do
			local def = Defs and Defs.Chars and Defs.Chars[key]
			names[#names + 1] = def and def.name or key
		end
		modes.erText = string.format("Element Rush: best is %s vs %s (%s power, needs %s)%s", table.concat(names, ", "), boss and boss.name or closest.boss, shortNumber(closest.power), shortNumber(closest.need), keyText)
	elseif freeLeft <= 0 then
		modes.erText = (wanted and "Element Rush: your picked bosses are beaten 3x today" or "Element Rush: all bosses beaten 3x today") .. keyText
	else
		modes.erText = "Element Rush: no heroes of the right element"
	end
	return best
end

STATE.elemPick = elemPick

local function tryElemRush(d)
	if STATE.autoElemRush ~= true or not ElemRush or not Elements or os.clock() < modes.erPauseUntil then
		return false
	end
	-- Rating every hero is heavy: look again in 2 minutes.
	modes.erPauseUntil = os.clock() + 120
	local pick = elemPick(d)
	if not pick then
		return false
	end
	closeStoryResults()
	modes.busy, modes.since = "Element Rush", os.clock()
	-- The boss fights with the team slot picked for it; point it at the one in use.
	local slot = tonumber(d.teamSlot) or 1
	if type(d.erTeams) == "table" and d.erTeams[pick.boss] ~= nil and tonumber(d.erTeams[pick.boss]) ~= slot then
		invoke("Elem", "slot", pick.boss, slot)
		d.erTeams[pick.boss] = slot
	end
	modes.erPrevTeam = table.clone(d.team or {})
	if not fire("SetTeam", pick.team) then
		modes.busy, modes.erPrevTeam = nil, nil
		return false
	end
	d.team = table.clone(pick.team)
	task.wait(1)
	local reply = invoke("Elem", "start", pick.boss)
	if type(reply) == "table" and reply.ok then
		modes.since = os.clock()
		modes.own["Element Rush"] = true
		modes.erBoss, modes.erPower = pick.boss, pick.power
		local boss = ElemRush.Bosses[pick.boss]
		noteActivity(string.format("Element Rush: fighting %s (%s power vs %s)%s", boss and boss.name or pick.boss, shortNumber(pick.power), shortNumber(pick.need), pick.key and " with a key" or ""))
		return true
	end
	modes.busy = nil
	restoreMainTeam()
	if handleBusyRefusal(reply) then
		return true
	end
	modes.erPauseUntil = os.clock() + 600
	noteActivity("Element Rush refused: " .. replyText(reply))
	return false
end
STATE.elemRushText = function()
	return modes.erText
end

local function tryRaid(d)
	if STATE.autoRaid ~= true or os.clock() < modes.raidPauseUntil then
		return false
	end
	local diffIndex, diff = raidDiff(d)
	if not diffIndex then
		modes.raidPauseUntil = os.clock() + 300
		return false
	end
	local boss = raidBossKey()
	if diffIndex > 1 and STATE.raidDiff == "Auto" then
		local power = STATE.runTeamPower and STATE.runTeamPower(d) or teamPowerNow(d)
		boss = raidBossFor(diffIndex, power) or boss
	end
	-- Christmas Krampus raid: started solo with "soloWinter".
	local okWinter, winter = pcall(function()
		return STATE.krampusPick and STATE.krampusPick(d) == true
	end)
	winter = okWinter and winter == true
	if winter then
		boss = "krampus"
	end
	closeStoryResults()
	pcall(STATE.prepareRunTeam)
	local reply = invoke("Raid", winter and "soloWinter" or "create", diffIndex, boss)
	if type(reply) ~= "table" or not reply.ok then
		if handleBusyRefusal(reply) then
			return true
		end
		if winter and STATE.pixelmas then
			-- Krampus refused: go back to normal raids for 10 min.
			STATE.pixelmas.krampusBlockUntil = os.clock() + 600
			noteActivity("Krampus raid refused: " .. replyText(reply))
			modes.raidPauseUntil = os.clock() + 2
			return false
		end
		-- "The next raid can start in 2s" is a short cooldown, not a reason to
		-- stop raiding for 5 minutes.
		local soon = tonumber(string.match(string.lower(replyText(reply)), "in (%d+)%s*s"))
		modes.raidPauseUntil = os.clock() + (soon and soon <= 60 and soon + 1 or 300)
		if not (soon and soon <= 60) then
			noteActivity("Raid refused: " .. replyText(reply))
		end
		return false
	end
	task.wait(0.4)
	local started = invoke("Raid", "start")
	local soon = type(started) == "table" and not started.ok and tonumber(string.match(string.lower(replyText(started)), "in (%d+)%s*s"))
	if soon and soon <= 15 then
		-- Raid cooldown of a few seconds: wait it out and start the same raid.
		task.wait(soon + 0.5)
		started = invoke("Raid", "start")
		soon = type(started) == "table" and not started.ok and tonumber(string.match(string.lower(replyText(started)), "in (%d+)%s*s"))
	end
	if type(started) == "table" and started.ok then
		local def = Raid.Bosses and Raid.Bosses[boss]
		modes.busy, modes.since = "Raid", os.clock()
		modes.own["Raid"] = true
		modes.raidDiffIndex = diffIndex
		modes.raidBossNow = boss
		noteActivity("Started a raid: " .. tostring(def and def.name or boss) .. " (" .. tostring(diff.name) .. ")")
		return true
	end
	invoke("Raid", "leave")
	modes.raidPauseUntil = os.clock() + (soon and soon <= 60 and soon + 1 or 300)
	if not (soon and soon <= 60) then
		noteActivity("Raid start refused: " .. replyText(started))
	end
	return false
end

-- Star replays: beaten stages with fewer than 3 stars pay gems for the
-- missing stars. Played when there's no new stage the team can beat right now
-- (the next one was lost twice, or its power target is above the team's).
local function tryStarReplay(d)
	if STATE.autoStars ~= true then
		return false
	end
	local power = STATE.runTeamPower and STATE.runTeamPower(d) or teamPowerNow(d)
	local pickStage, pickDiff, pickRec
	for diffIndex, diffDef in ipairs(Story.Diffs or {}) do
		local stars = type(diffDef) == "table" and d[diffDef.key]
		if type(stars) == "table" then
			for stage, count in pairs(stars) do
				stage, count = tonumber(stage), tonumber(count) or 0
				if stage and count > 0 and count < 3 and os.clock() >= (modes.replayBlock[diffIndex .. ":" .. stage] or 0) then
					local okRec, rec = pcall(Story.RecPower, stage, diffIndex)
					rec = okRec and tonumber(rec) or math.huge
					if rec * 1.2 <= power and (not pickRec or rec < pickRec) then
						pickStage, pickDiff, pickRec = stage, diffIndex, rec
					end
				end
			end
		end
	end
	if not pickStage then
		return false
	end
	pcall(STATE.prepareRunTeam)
	local reply = invoke("Story", "start", pickStage, pickDiff)
	if type(reply) == "table" and reply.ok then
		modes.busy, modes.since = "Story", os.clock()
		modes.replay = { stage = pickStage, diff = pickDiff }
		modes.lastText = "Replaying stage " .. pickStage .. " for 3 stars"
		return true
	end
	if handleBusyRefusal(reply) then
		return true
	end
	modes.replayBlock[pickDiff .. ":" .. pickStage] = os.clock() + 1800
	return false
end

local function tryStory(d)
	if STATE.autoStory ~= true then
		return false
	end
	if os.clock() < modes.storyPauseUntil then
		return tryStarReplay(d)
	end
	local ok, diff, stage = pcall(Story.Continue, d)
	if not ok or not tonumber(diff) or not tonumber(stage) then
		return tryStarReplay(d)
	end
	do
		local okRec, rec = pcall(Story.RecPower, stage, diff)
		local power = STATE.runTeamPower and STATE.runTeamPower(d) or teamPowerNow(d)
		if okRec and tonumber(rec) and power < tonumber(rec) and tryStarReplay(d) then
			return true
		end
		-- Lost this stage 4+ times: don't keep throwing the team at it. Try
		-- again once the team is 3% stronger than at the last loss, or after an hour.
		local tries = modes.stageTries[tostring(diff) .. ":" .. tostring(stage)]
		if tries and tries.fails >= 4 and power < (tries.power or 0) * 1.03 and os.clock() < (tries.at or 0) + 3600 then
			modes.storyWait = { stage = stage, fails = tries.fails, need = (tries.power or 0) * 1.03, untilAt = (tries.at or 0) + 3600 }
			return tryStarReplay(d)
		end
		modes.storyWait = nil
	end
	pcall(STATE.prepareRunTeam)
	local reply = invoke("Story", "start", stage, diff)
	if type(reply) == "table" and reply.ok then
		modes.busy, modes.since = "Story", os.clock()
		local okStage, def = pcall(Story.Stage, stage)
		local label = okStage and type(def) == "table" and def.chapter and ("chapter " .. tostring(def.chapter) .. ", stage " .. tostring(stage)) or ("stage " .. tostring(stage))
		modes.lastText = "Playing story " .. label
		return true
	end
	if handleBusyRefusal(reply) then
		return true
	end
	modes.storyPauseUntil = os.clock() + 600
	noteActivity("Story refused: " .. replyText(reply))
	return false
end

-- World boss: shows up every 6 hours for an hour. Loot bags depend on your
-- damage (Auto Claim opens them). The hub joins again right after every fight
-- while the boss is still up.
modes.wbFights = 0
modes.wbNextAt = 0
local function tryWorldBoss()
	if STATE.autoWorldBoss ~= true or os.clock() < modes.wbNextAt then
		return false
	end
	modes.wbNextAt = os.clock() + 30
	local view = invoke("WorldBoss", "view")
	if type(view) ~= "table" or not view.ok then
		return false
	end
	if view.up ~= true or view.dead == true then
		local wait = tonumber(view.nextIn) or 300
		modes.wbNextAt = os.clock() + math.clamp(wait, 30, 1800)
		modes.wbText, modes.wbComesAt = nil, os.clock() + wait
		return false
	end
	-- Bags come at set damage marks. Once the next one is out of reach (and a
	-- top 10 place too), raids and the Boss Rush are worth more.
	local total, hit, leaves = tonumber(view.mine) or 0, tonumber(modes.wbHit) or 0, tonumber(view.leavesIn) or 3600
	if hit > 0 and total > 0 then
		local info = gameModule(Shared, "WorldBoss")
		local reach = total + hit * leaves / 12
		local goal
		for _, mark in ipairs(info and info.BagAt or {}) do
			if total < mark then
				goal = mark
				break
			end
		end
		local last = type(view.top) == "table" and view.top[tonumber(info and info.TopPlaces) or 10]
		local place = type(last) == "table" and tonumber(last.d) or 0
		if info and info.BagAt and (not goal or reach < goal) and reach < place then
			modes.wbNextAt = os.clock() + math.clamp(leaves, 30, 1800)
			modes.wbText = string.format("World Boss: %s damage, the next bag is out of reach", shortNumber(total))
			return false
		end
	end
	local reply = invoke("WorldBoss", "fight")
	if type(reply) == "table" and reply.ok then
		modes.wbRefused = nil
		modes.busy, modes.since = "World Boss", os.clock()
		modes.wbFights += 1
		modes.wbText = "World Boss: fighting it now"
		if modes.wbFights == 1 or modes.wbFights % 10 == 0 then
			noteActivity("World Boss fight " .. modes.wbFights .. " (" .. shortNumber(total) .. " damage so far)")
		end
		return true
	end
	-- Right after a fight the game may need a moment before the next one.
	modes.wbRefused = (modes.wbRefused or 0) + 1
	modes.wbNextAt = os.clock() + (modes.wbRefused <= 5 and 4 or 120)
	modes.wbText = "World Boss: " .. replyText(reply)
	return false
end

-- Guild boss: 3 free fights a day, 60 seconds each, the whole guild shares its
-- HP. It has tiers (Normal, Hard, Nightmare) and each one that falls pays its
-- own loot, so one fight is kept for every tier still to come; leftovers are
-- used in the last 2 hours of its day. Damage is all that counts, so it goes
-- in with the strongest team.
modes.gbFights = 0
modes.gbNextAt = 0
modes.gbText = ""
local function tryGuildBoss(d)
	if STATE.autoGuildBoss ~= true or os.clock() < modes.gbNextAt then
		return false
	end
	modes.gbNextAt = os.clock() + 120
	if (d.guild or "") == "" then
		modes.gbText = "Guild Boss: join a guild first"
		modes.gbNextAt = os.clock() + 600
		return false
	end
	local view = invoke("Guild", "view")
	local boss = type(view) == "table" and view.ok and type(view.guild) == "table" and view.guild.boss
	if type(boss) ~= "table" then
		return false
	end
	local tries, tier, tiers = tonumber(boss.tries) or 0, tonumber(boss.tier) or 1, tonumber(boss.tiers) or 1
	if boss.claim == true then
		local reply = invoke("Guild", "bossclaim")
		if type(reply) == "table" and reply.ok then
			local got = type(reply.msg) == "table" and reply.msg or {}
			noteActivity(string.format("Guild boss loot: +%s gems, +%s ore", shortNumber(tonumber(got.gems) or 0), shortNumber(tonumber(got.ore) or 0)))
			STATE.guildState.nextAt = 0
		end
	end
	local left = tonumber(boss.left) or 0
	local resetText = string.format("new one in %dh %02dm", left // 3600, left % 3600 // 60)
	if boss.dead == true then
		modes.gbText = "Guild Boss: every tier beaten today, " .. resetText
		modes.gbNextAt = os.clock() + 600
		return false
	end
	if tries <= 0 then
		modes.gbText = "Guild Boss: all fights used, " .. resetText
		modes.gbNextAt = os.clock() + 600
		return false
	end
	if tries <= tiers - tier and left > 7200 then
		modes.gbText = string.format("Guild Boss: keeping %d fight%s for the next tier%s", tries, tries == 1 and "" or "s", tries == 1 and "" or "s")
		modes.gbNextAt = os.clock() + 300
		return false
	end
	closeStoryResults()
	if STATE.autoTeam == true and type(STATE.strongestTeam) == "function" then
		local ok, pick = pcall(STATE.strongestTeam, d)
		if ok and type(pick) == "table" and #pick > 0 and fire("SetTeam", pick) then
			d.team = table.clone(pick)
			task.wait(0.6)
			if STATE.equipBestGear then
				pcall(STATE.equipBestGear)
			end
		end
	end
	local reply = invoke("Guild", "bossstart")
	if type(reply) == "table" and reply.ok then
		modes.busy, modes.since = "Guild Boss", os.clock()
		modes.own["Guild Boss"] = true
		modes.gbFights += 1
		modes.gbText = "Guild Boss: fighting " .. tostring(boss.name or "it")
		noteActivity("Fighting the guild boss (" .. tries .. " fight" .. (tries == 1 and "" or "s") .. " left)")
		return true
	end
	if handleBusyRefusal(reply) then
		modes.gbNextAt = os.clock() + 10
		return true
	end
	modes.gbText = "Guild Boss: " .. replyText(reply)
	modes.gbNextAt = os.clock() + 300
	return false
end

STATE.modesTakeTurns = function()
	if STATE.modePriority == "Custom" then
		return STATE.modeSwap == true
	end
	return STATE.modePriority == nil or STATE.modePriority == "Take turns"
end
STATE.priorityOrder = function()
	local names = { "World Boss", "Guild Boss", "Boss Rush", "Element Rush", "Raid", "Story", "Arena", "Dungeon" }
	local presets = {
		["Story first"] = "Story,Raid,World Boss,Guild Boss,Boss Rush,Element Rush,Arena,Dungeon",
		["Raid first"] = "Raid,Story,World Boss,Guild Boss,Boss Rush,Element Rush,Arena,Dungeon",
		["World Boss first"] = "World Boss,Guild Boss,Boss Rush,Element Rush,Raid,Story,Arena,Dungeon",
		["Boss Rush first"] = "Boss Rush,Element Rush,World Boss,Guild Boss,Raid,Story,Arena,Dungeon",
		["Element Rush first"] = "Element Rush,Boss Rush,World Boss,Guild Boss,Raid,Story,Arena,Dungeon",
		["Guild Boss first"] = "Guild Boss,World Boss,Boss Rush,Element Rush,Raid,Story,Arena,Dungeon",
	}
	local raw = presets[STATE.modePriority] or STATE.modeOrder
	local seen, list = {}, {}
	for piece in string.gmatch(tostring(raw or ""), "[^,]+") do
		local name = string.match(piece, "^%s*(.-)%s*$")
		if table.find(names, name) and not seen[name] then
			seen[name] = true
			list[#list + 1] = name
		end
	end
	for _, name in ipairs(names) do
		if not seen[name] then
			list[#list + 1] = name
		end
	end
	return list
end
STATE.priorityLine = function()
	local lines = {
		STATE.modesTakeTurns() and "Story and raids swap each run. Everything else follows the list." or "The top mode that can start is the one that runs.",
	}
	for index, name in ipairs(STATE.priorityOrder()) do
		lines[#lines + 1] = index .. ". " .. name
	end
	return table.concat(lines, "\n")
end
STATE.moveMode = function(name, dir)
	local list = STATE.priorityOrder()
	local index = table.find(list, name)
	local destination = index and index + dir
	if not index or destination < 1 or destination > #list then
		return
	end
	list[index], list[destination] = list[destination], list[index]
	STATE.modeOrder = table.concat(list, ",")
	STATE.modePriority = "Custom"
	STATE.modeSwap = false
	modes.nextAt = 0
	local element = STATE.toggleControls and STATE.toggleControls.modeSwap
	if type(element) == "table" then
		pcall(element.Set, element, false, false)
	end
	saveConfig()
	if STATE.refreshPriority then
		STATE.refreshPriority()
	end
end
local function stepModes()
	if STATE.autoStory ~= true and STATE.autoRaid ~= true and STATE.autoRush ~= true and STATE.autoWorldBoss ~= true and STATE.autoElemRush ~= true and STATE.autoGuildBoss ~= true and STATE.autoArena ~= true and STATE.autoDungeon ~= true then
		return
	end
	if modes.busy then
		-- World boss fights last up to 5 min; a run that never reported back
		-- (rejoin, server hiccup) frees up after 8 min.
		-- Ask the game whether the run is still going. A finished story's
		-- results screen can refuse the next start for a moment; once the game
		-- says no run is going, free up right away. Long Boss Rushes (9+ min)
		-- keep going as long as the game says they're on.
		local age = os.clock() - modes.since
		local runCheck = RUN_CHECKS[modes.busy]
		local running
		if runCheck then
			local module = gameModule(ClientFolder, runCheck[1])
			local check = module and module[runCheck[2]]
			if type(check) == "function" then
				local okCheck, value = pcall(check)
				if okCheck and type(value) == "boolean" then
					running = value
				end
			end
		end
		if running == false and age > 15 then
			modes.idleChecks = (modes.idleChecks or 0) + 1
			if modes.idleChecks >= 3 then
				modes.own[modes.busy] = nil
				modes.busy, modes.idleChecks = nil, 0
				modes.nextAt = os.clock() + 2
			end
			return
		end
		modes.idleChecks = 0
		local limit = modes.busy == "World Boss" and 320 or modes.busy == "Guild Boss" and 120 or (running and 1500 or 480)
		if age > limit then
			modes.busy = nil
		end
		return
	end
	if os.clock() < modes.nextAt then
		return
	end
	modes.nextAt = os.clock() + 5
	local d = data()
	if not d then
		return
	end
	-- The Priority tab is the run order. Take turns still swaps raid and story
	-- so a raid that always wins does not starve story.
	local runners = {
		["World Boss"] = function()
			return tryWorldBoss()
		end,
		["Guild Boss"] = function()
			return tryGuildBoss(d)
		end,
		["Boss Rush"] = function()
			return tryRush(d)
		end,
		["Element Rush"] = function()
			return tryElemRush(d)
		end,
		["Raid"] = function()
			return tryRaid(d)
		end,
		["Story"] = function()
			return tryStory(d)
		end,
		["Arena"] = function()
			if STATE.arena and STATE.arena.step then
				STATE.arena.step(true)
			end
			return modes.busy == "Arena"
		end,
		["Dungeon"] = function()
			if STATE.dungeon and STATE.dungeon.step then
				STATE.dungeon.step()
			end
			return modes.busy == "Dungeon"
		end,
	}
	local order = STATE.priorityOrder()
	if STATE.modesTakeTurns() then
		local raidAt, storyAt
		for index, name in ipairs(order) do
			if name == "Raid" then
				raidAt = index
			elseif name == "Story" then
				storyAt = index
			end
		end
		if raidAt and storyAt then
			local firstPos, secondPos = math.min(raidAt, storyAt), math.max(raidAt, storyAt)
			if modes.lastKind == "Raid" then
				order[firstPos], order[secondPos] = "Story", "Raid"
			else
				order[firstPos], order[secondPos] = "Raid", "Story"
			end
		end
	end
	-- A raid that only needs a few seconds before the next one must not hand the
	-- turn to story, arena, or a dungeon. A long pause still falls through.
	local function holdFor(name)
		if name == "Raid" and STATE.autoRaid == true then
			local left = (modes.raidPauseUntil or 0) - os.clock()
			if left > 0 and left <= 70 then
				return true
			end
		end
		return false
	end
	-- Full arena tickets stop refilling: spend one before anything else so
	-- none are wasted (one short fight every 2 hours).
	-- With Arena above raids and story in the order, any ticket counts.
	-- Hold the other modes for up to 45s so the fight can start after a raid
	-- (the next raid starts sooner than arena is allowed to). An arena that
	-- can't start now (no opponent, refused) lets them run and tries again
	-- 10 minutes later.
	if STATE.autoArena == true and STATE.arena and STATE.arena.ticketsFull and (STATE.arena.ticketsFull(d) or STATE.arena.goesFirst(d, order)) then
		if runners["Arena"]() then
			STATE.arena.fullSince = nil
			return
		end
		STATE.arena.fullSince = STATE.arena.fullSince or os.clock()
		local waited = os.clock() - STATE.arena.fullSince
		if waited < 45 and (STATE.arena.nextAt or 0) - os.clock() <= 20 then
			return
		end
		if waited > 600 then
			STATE.arena.fullSince = nil
		end
	elseif STATE.arena then
		STATE.arena.fullSince = nil
	end
	for _, name in ipairs(order) do
		if holdFor(name) then
			return
		end
		local run = runners[name]
		if run and run() then
			if (name == "Raid" or name == "Story") and modes.busy == name then
				modes.lastKind = name
			end
			return
		end
		if holdFor(name) then
			return
		end
	end
end
STATE.modeBusy = function()
	return modes.busy ~= nil
end

-- Pets ----------------------------------------------------------------------------
-- The server puts your best pet on by itself after a hatch.

local pets = { nextAt = 0, hatched = 0, fused = 0, sold = 0 }
STATE.petState = pets
STATE.previewPetSell = function(d, keep)
	if not Pets or type(d) ~= "table" or type(d.petBag) ~= "table" then
		return {}
	end
	keep = math.clamp(math.floor(tonumber(keep) or tonumber(STATE.petKeep) or 2), 0, 30)
	local maxStars = tonumber(Pets.MaxStars) or 5
	local groups = {}
	for id, pet in pairs(d.petBag) do
		if type(pet) == "table" and type(pet.k) == "string" then
			local list = groups[pet.k]
			if not list then
				list = {}
				groups[pet.k] = list
			end
			list[#list + 1] = id
		end
	end
	local sell = {}
	for _, list in pairs(groups) do
		table.sort(list, function(a, b)
			local pa, pb = d.petBag[a], d.petBag[b]
			return (tonumber(pa and pa.st) or 0) < (tonumber(pb and pb.st) or 0)
		end)
		local bestStars = 0
		local extras = {}
		for _, id in ipairs(list) do
			local pet = d.petBag[id]
			bestStars = math.max(bestStars, tonumber(pet.st) or 0)
			local skinned = false
			if type(Pets.SkinOn) == "function" then
				local okSkin, on = pcall(Pets.SkinOn, d, id)
				skinned = okSkin and on and true or false
			end
			local held = STATE.sellHeld and STATE.sellHeld(id)
			if not (pet.lk or pet.sh ~= nil or id == d.petId or skinned or held) then
				extras[#extras + 1] = id
			end
		end
		if not (STATE.autoFusePets == true and bestStars < maxStars and #list > 1) then
			local spare = #extras - keep
			for index = 1, spare do
				sell[#sell + 1] = extras[index]
			end
		end
	end
	return sell
end
local function stepPets()
	if (STATE.autoHatch ~= true and STATE.autoFusePets ~= true and STATE.autoSellPets ~= true) or not Pets or os.clock() < pets.nextAt then
		return
	end
	pets.nextAt = os.clock() + 5
	local d = data()
	if not d then
		return
	end
	if STATE.autoHatch == true then
		for _, kind in ipairs({ "egg", "beast" }) do
			local okEggs, eggs = pcall(Pets.Eggs, d, kind)
			local okRoom, room = pcall(Pets.Room, d)
			eggs = okEggs and tonumber(eggs) or 0
			room = okRoom and tonumber(room) or 0
			local count = math.min(eggs, tonumber(Pets.HatchMany) or 10, room)
			if count > 0 then
				local reply = invoke("Pet", kind == "beast" and "beast" or "hatch", count)
				if type(reply) == "table" and reply.ok then
					pets.hatched += count
					pcall(Pets.AddEggs, d, kind, -count)
					noteActivity("Hatched " .. count .. (kind == "beast" and " beast egg" or " pet egg") .. (count == 1 and "" or "s"))
				else
					noteActivity("Hatch refused: " .. replyText(reply))
					pets.nextAt = os.clock() + 30
				end
				return
			end
		end
	end
	if STATE.autoFusePets == true and type(d.petBag) == "table" then
		local maxStars = tonumber(Pets.MaxStars) or 5
		local order = {}
		if d.petId and d.petBag[d.petId] then
			order[1] = d.petId
		end
		for id in pairs(d.petBag) do
			if id ~= d.petId then
				order[#order + 1] = id
			end
		end
		for _, id in ipairs(order) do
			local pet = d.petBag[id]
			if pet and not pet.lk and (tonumber(pet.st) or 0) < maxStars then
				local ok, fodder = pcall(Pets.Fodder, d, id)
				local food = ok and fodder and d.petBag[fodder]
				local okSkin, fodderSkin = pcall(Pets.SkinOn, d, fodder)
				if food and fodder ~= d.petId and not food.lk and not (okSkin and fodderSkin) and not STATE.sellHeld(id) and not STATE.sellHeld(fodder) then
					local reply = invoke("Pet", "fuse", id, fodder)
					if type(reply) == "table" and reply.ok then
						pets.fused += 1
						pet.st = tonumber(reply.stars) or pet.st
						d.petBag[fodder] = nil
						local okName, def = pcall(function()
							return Pets.Defs[pet.k]
						end)
						noteActivity("Fused " .. tostring(okName and def and def.name or pet.k) .. " to " .. tostring(reply.stars) .. " stars")
					else
						pets.nextAt = os.clock() + 30
					end
					return
				end
			end
		end
	end
	if STATE.autoSellPets == true and type(d.petBag) == "table" then
		local id = STATE.previewPetSell(d)[1]
		local pet = id and d.petBag[id]
		if pet then
			local reply = invoke("Pet", "sell", id)
			if type(reply) == "table" and reply.ok then
				pets.sold += 1
				d.petBag[id] = nil
				local okName, def = pcall(function()
					return Pets.Defs[pet.k]
				end)
				noteActivity("Sold a spare " .. tostring(okName and def and def.name or pet.k))
			else
				noteActivity("Pet sell refused: " .. replyText(reply))
				pets.nextAt = os.clock() + 30
			end
		end
	end
end

-- Pet skins -----------------------------------------------------------------------
-- A skin on your active pet gives the whole team +2% (Rare) to +8% (Mythic)
-- HP and ATK. Skins come from Pet Capsule Tokens (or trades/auctions). Opens
-- the tokens and keeps the best skin you own on the active pet.

local skins = { nextAt = 0, opened = 0, worn = 0 }
STATE.skinState = skins
local function skinBoost(key)
	local ok, boost = pcall(Pets.SkinBoostOf, key)
	return ok and tonumber(boost) or 0
end
local function skinName(key)
	local def = key and Pets.Skins and Pets.Skins[key]
	return def and def.name or tostring(key)
end
local function stepSkins()
	if STATE.autoPetSkins ~= true or not Pets or not Pets.Skins or os.clock() < skins.nextAt then
		return
	end
	skins.nextAt = os.clock() + 10
	local d = data()
	if not d then
		return
	end
	local tokens = math.floor(tonumber(d.capSpins) or 0)
	local capsule = Pets.Capsules and Pets.Capsules[1]
	if tokens > 0 and capsule then
		local count = tokens >= 10 and 10 or 1
		local reply = invoke("Pet", "capsule", capsule.id, count)
		if type(reply) == "table" and reply.ok then
			skins.opened += count
			d.capSpins = tokens - count
			local names = {}
			for _, pull in ipairs(type(reply.pulls) == "table" and reply.pulls or {}) do
				local key = type(pull) == "table" and (pull.k or pull.key) or pull
				names[#names + 1] = skinName(key)
			end
			noteActivity("Opened " .. count .. " pet capsule" .. (count == 1 and "" or "s") .. (#names > 0 and (": " .. table.concat(names, ", ")) or ""))
			skins.nextAt = os.clock() + 3
		else
			noteActivity("Pet capsule refused: " .. replyText(reply))
			skins.nextAt = os.clock() + 120
		end
		return
	end
	local petId = d.petId
	if not petId or petId == "" then
		return
	end
	local okOn, current = pcall(Pets.SkinOn, d, petId)
	current = okOn and current or nil
	local best, bestBoost, wornOn = nil, skinBoost(current), nil
	for key in pairs(Pets.Skins) do
		local okCount, count = pcall(Pets.Eggs, d, "psk_" .. key)
		if okCount and (tonumber(count) or 0) > 0 and skinBoost(key) > bestBoost then
			best, bestBoost, wornOn = key, skinBoost(key), nil
		end
	end
	-- A better skin can also be on a pet that isn't active anymore.
	for otherId, key in pairs(type(d.petSkinOn) == "table" and d.petSkinOn or {}) do
		if otherId ~= petId and type(key) == "string" and skinBoost(key) > bestBoost then
			best, bestBoost, wornOn = key, skinBoost(key), otherId
		end
	end
	if not best then
		return
	end
	if wornOn then
		local off = invoke("Pet", "skinoff", wornOn)
		if type(off) ~= "table" or not off.ok then
			skins.nextAt = os.clock() + 120
			return
		end
		task.wait(0.4)
	end
	local reply = invoke("Pet", "skin", best, petId)
	if type(reply) == "table" and reply.ok then
		skins.worn += 1
		noteActivity("Put the " .. skinName(best) .. " skin on your active pet (+" .. math.floor(bestBoost * 100 + 0.5) .. "% HP/ATK)")
	else
		noteActivity("Pet skin refused: " .. replyText(reply))
		skins.nextAt = os.clock() + 120
	end
end

-- Crests --------------------------------------------------------------------------
-- Rolls crests on your team (the hero with the weakest crest first). A new
-- crest only replaces the old one when it's a higher rarity.

local crest = { nextAt = 0, rolls = 0, upgrades = 0 }
STATE.crestState = crest
local function crestRarity(id)
	local def = id and Crests.Defs and Crests.Defs[id]
	return def and tonumber(def.r) or 0
end
local function crestName(id)
	local def = id and Crests.Defs and Crests.Defs[id]
	return def and def.name or tostring(id)
end
local function crestRarityName(id)
	local rarity = Crests.Rarities and Crests.Rarities[crestRarity(id)]
	return rarity and rarity.name or "?"
end

-- The game pops its own "keep old or equip new" window when a roll comes
-- back. Once the hub has answered, that window stays up, so close it.
local function closeCrestPrompt()
	local gui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local root = gui and gui:FindFirstChild("RollBrawl")
	local hud = root and root:FindFirstChild("HUD")
	local prompt = hud and hud:FindFirstChild("CrestRoll")
	if prompt then
		prompt:Destroy()
	end
end

local function settleCrest(d, key, old, new)
	local better = crestRarity(new) > crestRarity(old)
	local reply = invoke("Crest", better and "replace" or "keep")
	if type(reply) == "table" and reply.ok then
		d.crestPending = nil
		task.delay(0.3, closeCrestPrompt)
		task.delay(2.5, closeCrestPrompt)
		if better then
			d.crests = d.crests or {}
			d.crests[key] = new
			crest.upgrades += 1
			noteActivity(heroName(key, d) .. " got a " .. crestRarityName(new) .. " crest (" .. crestName(new) .. ")")
			if crestRarity(new) >= 4 then
				notify(crestRarityName(new) .. " crest!", heroName(key, d) .. ": " .. crestName(new))
			end
		end
		return true
	end
	return false
end

local function stepCrests()
	if STATE.autoCrest ~= true or not Crests or os.clock() < crest.nextAt then
		return
	end
	crest.nextAt = os.clock() + 1.2
	local d = data()
	if not d then
		return
	end
	d.crests = d.crests or {}
	local pending = d.crestPending
	if type(pending) == "table" and pending.k and pending.c then
		if not settleCrest(d, pending.k, d.crests[pending.k], pending.c) then
			crest.nextAt = os.clock() + 15
		end
		return
	end
	closeCrestPrompt()
	if (tonumber(d.crestTokens) or 0) < (tonumber(Crests.RollCost) or 1) then
		crest.nextAt = os.clock() + 20
		return
	end
	local maxRarity = Crests.Rarities and #Crests.Rarities or 5
	local pick, pickRarity
	for _, key in ipairs(d.team or {}) do
		local rarity = crestRarity(d.crests[key])
		if rarity < maxRarity and (not pick or rarity < pickRarity) then
			pick, pickRarity = key, rarity
		end
	end
	if not pick then
		crest.nextAt = os.clock() + 30
		return
	end
	-- The game's own Auto Skip throws rolls away. If it would throw away something
	-- better than what this hero wears, switch it off for that rarity first.
	if type(d.crestSkip) == "table" then
		for rarity = pickRarity + 1, maxRarity do
			if d.crestSkip[rarity] == true then
				fire("Setting", "crestSkip", { rarity, false })
				d.crestSkip[rarity] = false
				noteActivity("Crest Auto Skip off for " .. tostring(Crests.Rarities[rarity].name) .. ": it's an upgrade for " .. heroName(pick, d))
				task.wait(0.4)
			end
		end
	end
	local reply = invoke("Crest", "roll", pick)
	if type(reply) ~= "table" or not reply.ok or type(reply.res) ~= "table" then
		crest.nextAt = os.clock() + 15
		noteActivity("Crest roll refused: " .. replyText(reply))
		return
	end
	crest.rolls += 1
	d.crestTokens = math.max(0, (tonumber(d.crestTokens) or 1) - (tonumber(Crests.RollCost) or 1))
	local res = reply.res
	if res.pending then
		settleCrest(d, pick, res.old or d.crests[pick], res.crest)
	elseif res.skipped then
		-- The game's own Auto Skip threw the roll away, so the old crest is still on.
		d.crests[pick] = res.old or d.crests[pick]
	elseif res.crest and res.crest ~= d.crests[pick] then
		d.crests[pick] = res.crest
		crest.upgrades += 1
		noteActivity(heroName(pick, d) .. " got a " .. crestRarityName(res.crest) .. " crest (" .. crestName(res.crest) .. ")")
	end
end

-- Ramen ---------------------------------------------------------------------------
-- Keeps a meal buff going: when the current one is nearly over it cooks the
-- best meal your ingredients allow and eats it.

local MEAL_ORDER = { "parfait", "dragonbun", "sushi", "firecurry", "shavedice", "meatbone", "taiyaki", "dango", "onigiri", "ramen" }
local ramen = { nextAt = 0, eaten = 0, lastText = "" }
STATE.ramenState = ramen
local function mealName(id)
	local def = Ramen and Ramen.Meals and Ramen.Meals[id]
	if type(def) == "table" and def.name then
		return def.name
	end
	return (string.gsub(tostring(id), "^%l", string.upper))
end
local function mealLeft(d)
	local meal = d.meal
	if type(meal) ~= "table" or not meal.k then
		return nil, 0
	end
	return meal.k, math.max(0, (tonumber(meal.untilT) or 0) - serverNow())
end
STATE.mealLeft = function()
	local d = data()
	if d then
		return mealLeft(d)
	end
end

local function stepRamen()
	if STATE.autoRamen ~= true or not Ramen or os.clock() < ramen.nextAt then
		return
	end
	ramen.nextAt = os.clock() + 10
	local d = data()
	if not d then
		return
	end
	local current, left = mealLeft(d)
	if current and left > 300 then
		return
	end
	for _, id in ipairs(MEAL_ORDER) do
		local okFood, have = pcall(Ramen.Food, d, id)
		have = okFood and tonumber(have) or 0
		if have <= 0 then
			local okMax, max = pcall(Ramen.MaxCook, d, id)
			if okMax and (tonumber(max) or 0) > 0 then
				local cooked = invoke("Ramen", "cook", id, 1)
				if type(cooked) == "table" and cooked.ok then
					have = 1
					d.foods = d.foods or {}
					d.foods[id] = (tonumber(d.foods[id]) or 0) + 1
				end
			end
		end
		if have > 0 then
			-- The 3rd arg confirms swapping out a different meal that's about to end
			-- (otherwise the game answers need = "replace" and nothing is eaten).
			local reply = invoke("Ramen", "eat", id, current ~= nil and current ~= id)
			if type(reply) == "table" and reply.need == "replace" then
				reply = invoke("Ramen", "eat", id, true)
			end
			if type(reply) == "table" and reply.ok then
				ramen.eaten += 1
				d.meal = { k = id, untilT = serverNow() + (tonumber(reply.left) or 3600) }
				ramen.lastText = "Ate " .. mealName(id)
				noteActivity(ramen.lastText)
			else
				ramen.nextAt = os.clock() + 60
				noteActivity("Ramen refused: " .. replyText(reply))
			end
			return
		end
	end
	ramen.nextAt = os.clock() + 120
end

-- Tavern --------------------------------------------------------------------------
-- Sends heroes that aren't in your team on the tavern board quests and
-- collects them when they're back. The game only allows this in a guild.

local tavern = { nextAt = 0, sent = 0, collected = 0, lastText = "" }
STATE.tavernState = tavern
local function stepTavern()
	if STATE.autoTavern ~= true or not Tavern or os.clock() < tavern.nextAt then
		return
	end
	tavern.nextAt = os.clock() + 30
	local d = data()
	if not d then
		return
	end
	if (d.guild or "") == "" then
		tavern.lastText = "Join a guild to use the tavern board"
		return
	end
	local now = Tavern.Now()
	local runs = Tavern.Runs(d, now) or {}
	for _, run in ipairs(runs) do
		if (tonumber(run.left) or 1) <= 0 then
			local reply = invoke("Tavern", "collect", run.slot)
			if type(reply) == "table" and reply.ok ~= false then
				tavern.collected += 1
				noteActivity("Collected a tavern quest")
			end
			tavern.nextAt = os.clock() + 4
			return
		end
	end
	local free = (tonumber(Tavern.SlotCount(d)) or 0) - #runs
	if free <= 0 then
		tavern.lastText = "All " .. tostring(Tavern.SlotCount(d)) .. " tavern slots are busy"
		return
	end
	local day, seed, taken = Tavern.Today(d, now)
	local board = Tavern.Board(LocalPlayer.UserId, day, seed) or {}
	local busy = {}
	for _, key in ipairs(d.team or {}) do
		busy[key] = true
	end
	for _, run in ipairs(runs) do
		for _, key in ipairs(type(run.run) == "table" and run.run.f or {}) do
			busy[key] = true
		end
	end
	local pool = {}
	for key in pairs(d.owned) do
		if not busy[key] then
			table.insert(pool, key)
		end
	end
	table.sort(pool, function(a, b)
		return levelOf(d, a) > levelOf(d, b)
	end)
	for index = 1, math.min(#board, tonumber(Tavern.Count(d)) or 0) do
		local mission = board[index]
		if mission and not (type(taken) == "table" and taken[tostring(index)]) then
			local party, used = {}, {}
			for _, req in ipairs(mission.reqs or {}) do
				local have = 0
				for _, key in ipairs(party) do
					if Tavern.Fits(req, key) then
						have += 1
					end
				end
				for _, key in ipairs(pool) do
					if have >= (tonumber(req.n) or 1) or #party >= mission.size then
						break
					end
					if not used[key] and Tavern.Fits(req, key) then
						used[key] = true
						table.insert(party, key)
						have += 1
					end
				end
			end
			for _, key in ipairs(pool) do
				if #party >= mission.size then
					break
				end
				if not used[key] then
					used[key] = true
					table.insert(party, key)
				end
			end
			local met = Tavern.Met(d, mission, party)
			if type(met) == "table" and met.full and met.all then
				local reply = invoke("Tavern", "send", mission.idx, party)
				if type(reply) == "table" and reply.ok then
					tavern.sent += 1
					tavern.lastText = "Sent " .. #party .. " heroes on " .. tostring(mission.name)
					noteActivity(tavern.lastText)
				else
					tavern.lastText = "Tavern: " .. replyText(reply)
					tavern.nextAt = os.clock() + 300
				end
				return
			end
		end
	end
	tavern.lastText = "No tavern quest your free heroes can take right now"
end

-- Guild ---------------------------------------------------------------------------

local guild = { nextAt = 0, lastText = "", bagText = "", shopText = "", donateText = "", bags = 0, bought = 0, donated = 0 }
STATE.guildState = guild
STATE.previewDonate = function(gems, reserveText)
	local raw = string.gsub(string.lower(tostring(reserveText or "")), ",", "")
	local reserve = tonumber(raw)
	if not reserve then
		local k = string.match(raw, "^(%d+%.?%d*)%s*k$")
		local m = string.match(raw, "^(%d+%.?%d*)%s*m$")
		reserve = k and tonumber(k) * 1000 or m and tonumber(m) * 1000000 or 0
	end
	gems = tonumber(gems) or 0
	local GuildMod = gameModule(Shared, "Guild")
	local amounts = GuildMod and type(GuildMod.Donations) == "table" and GuildMod.Donations or { 1000, 10000, 100000 }
	local pick = 0
	for _, amount in ipairs(amounts) do
		amount = tonumber(amount) or 0
		if amount >= 1000 and gems - amount >= reserve and amount > pick then
			pick = amount
		end
	end
	return pick
end

-- Quests (weekly) and milestones pay gems only once you press their button.
local function claimGuildGoals(info)
	local function claimList(list, action, label)
		for _, goal in pairs(type(list) == "table" and list or {}) do
			if type(goal) == "table" and goal.got ~= true and (tonumber(goal.have) or 0) >= (tonumber(goal.goal) or math.huge) then
				local reply = invoke("Guild", action, goal.id)
				if type(reply) == "table" and reply.ok then
					noteActivity(string.format("Claimed a guild %s (+%s gems)", label, shortNumber(tonumber(reply.msg) or 0)))
				end
				task.wait(0.4)
			end
		end
	end
	claimList(type(info.quests) == "table" and info.quests.list, "quest", "quest")
	claimList(info.milestones, "milestone", "milestone")
end

-- Guild loot bags (boss, chest, shop) hold Legendary to Secret gear. Opened
-- while the gear bag has room, so nothing gets lost.
local function openGuildBags(d)
	if STATE.autoGuildBags ~= true then
		return
	end
	local field = Pets and type(Pets.LootBag) == "table" and Pets.LootBag.field or "lootBags"
	local opened = 0
	local room = (tonumber(Meta.GearCap) or 100) - (STATE.gearCount and STATE.gearCount() or 0) - 5
	local bags = math.floor(tonumber(d[field]) or 0)
	while opened < bags and opened < room and opened < 10 and running() do
		local reply = invoke("Guild", "openbag")
		if type(reply) ~= "table" or not reply.ok then
			break
		end
		opened += 1
		guild.bags += 1
		local got = type(reply.msg) == "table" and reply.msg or {}
		if got.unit then
			notify("8-star hero from a guild bag!", heroName(got.unit, d))
			noteActivity("Guild bag: " .. heroName(got.unit, d) .. "!")
		elseif type(got.item) == "table" then
			local okName, name = pcall(Meta.GearName, got.item)
			local rarity = type(Meta.GearRarities) == "table" and Meta.GearRarities[got.item.r]
			local text = tostring(okName and name or "gear") .. (rarity and (" (" .. tostring(rarity.name) .. ")") or "")
			guild.bagText = text
			noteActivity("Guild bag: " .. text)
			if (tonumber(got.item.r) or 0) >= 5 then
				notify("Guild bag", text)
			end
		end
		task.wait(0.6)
	end
end

-- Guild token shop: buys from the top of this list down and saves up for the
-- next one. In the last day before the weekly restock it stops saving and
-- buys whatever it can still afford, because unsold stock doesn't carry over.
-- Elemental Keys only once Element Rush is beatable.
local GUILD_SHOP_ORDER = { "mtoken", "bag", "crest", "egg", "ore", "scroll" }
local function guildShop(d)
	if STATE.autoGuildShop ~= true then
		return
	end
	local TokenShop = gameModule(Shared, "TokenShop")
	local Guild = gameModule(Shared, "Guild")
	if not (TokenShop and Guild and Tavern) then
		return
	end
	local okNow, now = pcall(Tavern.Now)
	if not okNow then
		return
	end
	local okWeek, week = pcall(function()
		return Guild.Week(Meta.Day(now))
	end)
	local okLeft, weekLeft = pcall(Guild.WeekLeft, now)
	if not okWeek or not okLeft then
		return
	end
	local order = table.clone(GUILD_SHOP_ORDER)
	if string.sub(modes.erText or "", 1, 19) == "Element Rush: ready" or (modes.erWins or 0) > 0 then
		table.insert(order, 1, "ekey")
	end
	guild.shopText = "everything bought this week"
	local tries = 0
	for _, id in ipairs(order) do
		while running() and tries < 30 do
			tries += 1
			d = data() or d
			local item = TokenShop.Item("guild", id)
			local okStock, stock = pcall(TokenShop.Left, d, "guild", id, week, d.day)
			if not item or not okStock or (tonumber(stock) or 0) <= 0 then
				break
			end
			local coins = tonumber(TokenShop.Coins(d, "guild")) or 0
			if coins < item.price then
				guild.shopText = string.format("%d/%d tokens for %s", coins, item.price, string.lower(tostring(item.name)))
				if weekLeft > 86400 then
					return
				end
				break
			end
			local reply = invoke("TokenShop", "buy", "guild", id)
			if type(reply) ~= "table" or not reply.ok then
				guild.shopText = "shop refused: " .. replyText(reply)
				return
			end
			guild.bought += 1
			noteActivity("Guild shop: bought " .. string.lower(tostring(item.name)))
			task.wait(0.8)
		end
	end
end

local function stepGuild()
	if (STATE.autoGuild ~= true and STATE.autoGuildBags ~= true and STATE.autoGuildShop ~= true and STATE.autoGuildDonate ~= true) or os.clock() < guild.nextAt then
		return
	end
	guild.nextAt = os.clock() + 600
	local d = data()
	if not d then
		return
	end
	if (d.guild or "") == "" then
		guild.lastText = "Not in a guild"
		openGuildBags(d)
		return
	end
	if STATE.autoGuild == true then
		local checkin = invoke("Guild", "checkin")
		if type(checkin) == "table" and checkin.ok then
			noteActivity("Guild daily check-in done")
		end
		local claim = invoke("Guild", "claim")
		if type(claim) == "table" and claim.ok then
			noteActivity("Opened the guild chest")
		end
		local boss = invoke("Guild", "bossclaim")
		if type(boss) == "table" and boss.ok then
			noteActivity("Claimed guild boss rewards")
		end
		local view = invoke("Guild", "view")
		if type(view) == "table" and view.ok and type(view.guild) == "table" then
			claimGuildGoals(view.guild)
		end
	end
	if STATE.autoGuildDonate == true then
		local pick = STATE.previewDonate(d.gems, STATE.guildReserve)
		if pick > 0 then
			local reply = invoke("Guild", "donate", pick)
			if type(reply) == "table" and reply.ok then
				d.gems = (tonumber(d.gems) or 0) - pick
				guild.donated += pick
				guild.donateText = "Put " .. shortNumber(pick) .. " gems in the chest"
				noteActivity(guild.donateText)
			else
				guild.donateText = "Donate refused: " .. replyText(reply)
			end
		else
			guild.donateText = "Keeping a gem reserve"
		end
	end
	guildShop(d)
	openGuildBags(data() or d)
	guild.lastText = "Checked the guild " .. os.date("%H:%M")
end

-- Gear ----------------------------------------------------------------------------
-- Every hero has Meta.GearSlots (2) gear slots. Story and raids drop gear into
-- a 100-piece bag; once it's full new drops are lost.

local gear = { nextAt = 0, upgradeAt = 0, equipped = 0, salvaged = 0, upgrades = 0, lastText = "" }
STATE.gearState = gear

local function gearCount(d)
	local count = 0
	for _ in pairs(d.gear or {}) do
		count += 1
	end
	return count
end
STATE.gearCount = function()
	local d = data()
	return d and gearCount(d) or 0
end

local function wornSet(d)
	local worn = {}
	for _, slots in pairs(d.equip or {}) do
		for _, id in pairs(slots) do
			if id ~= "" then
				worn[id] = true
			end
		end
	end
	return worn
end

local function equipPower(d, equip)
	local proxy = setmetatable({ equip = equip }, { __index = d })
	local ok, power = pcall(Meta.TeamPower, proxy)
	return ok and tonumber(power) or 0
end

-- Greedy: keeps putting the piece that helps most into the best slot until
-- nothing helps. A piece counts for the team power it adds plus how well its
-- stats fit the hero's role: the power number alone put a damage bow on the
-- tank. The same item twice on one hero doesn't stack.
local function bestGear(d)
	local slots = tonumber(Meta.GearSlots) or 2
	local equip = {}
	for key, list in pairs(d.equip or {}) do
		equip[key] = table.clone(list)
	end
	local pool = {}
	for id in pairs(d.gear or {}) do
		if not (STATE.sellHeld and STATE.sellHeld(id)) then
			table.insert(pool, id)
		end
	end
	table.sort(pool, function(a, b)
		local ga, gb = d.gear[a], d.gear[b]
		if (ga.r or 0) ~= (gb.r or 0) then
			return (ga.r or 0) > (gb.r or 0)
		end
		return (ga.l or 0) > (gb.l or 0)
	end)
	for index = #pool, 41, -1 do
		pool[index] = nil
	end
	local moves = {}
	local roleWorth = rankPower(d, d.team or {}) / math.max(1, #(d.team or {})) * 0.15
	local function worth(hero, id)
		return id and id ~= "" and d.gear[id] and (roleCache.gearScore(d, hero, id)) * roleWorth or 0
	end
	for _ = 1, #(d.team or {}) * slots do
		local current = equipPower(d, equip)
		local best, bestHero, bestSlot, bestId = 0, nil, nil, nil
		local worn = {}
		for key, list in pairs(equip) do
			if table.find(d.team, key) then
				for _, id in pairs(list) do
					worn[id] = true
				end
			end
		end
		for _, hero in ipairs(d.team or {}) do
			equip[hero] = equip[hero] or {}
			for slot = 1, slots do
				local old = equip[hero][slot]
				for _, id in ipairs(pool) do
					if not worn[id] and id ~= old then
						local same = false
						for other = 1, slots do
							local otherId = equip[hero][other]
							if other ~= slot and otherId and d.gear[otherId] and d.gear[otherId].t == d.gear[id].t then
								same = true
							end
						end
						if not same then
							equip[hero][slot] = id
							local gain = equipPower(d, equip) - current + worth(hero, id) - worth(hero, old)
							if gain > best then
								best, bestHero, bestSlot, bestId = gain, hero, slot, id
							end
						end
					end
				end
				equip[hero][slot] = old
			end
		end
		if not bestHero or best < 1 then
			break
		end
		equip[bestHero][bestSlot] = bestId
		table.insert(moves, { hero = bestHero, slot = bestSlot, id = bestId, gain = best })
	end
	return moves
end

-- Puts the best gear on the current team right away (used after a team
-- change, so a hero that just joined doesn't play a run without gear).
STATE.equipBestGear = function()
	local d = data()
	if not d or STATE.autoGear ~= true or type(d.gear) ~= "table" then
		return 0
	end
	local count = 0
	for _, move in ipairs(bestGear(d)) do
		local reply = invoke("Gear", "equip", move.hero, move.slot, move.id)
		if type(reply) == "table" and reply.ok then
			for _, slots in pairs(d.equip or {}) do
				for slot, id in pairs(slots) do
					if id == move.id then
						slots[slot] = ""
					end
				end
			end
			d.equip = d.equip or {}
			d.equip[move.hero] = d.equip[move.hero] or {}
			d.equip[move.hero][move.slot] = move.id
			gear.equipped += 1
			count += 1
		else
			break
		end
		task.wait(0.3)
	end
	return count
end

local function stepGear()
	if STATE.autoGear ~= true and STATE.autoSalvage ~= true and STATE.autoUpgradeGear ~= true and STATE.autoAuction ~= true and STATE.autoCraft ~= true and STATE.autoCraftMythic ~= true and STATE.autoLimitBreak ~= true and STATE.autoReforge ~= true and STATE.autoSalvageLegendary ~= true and (STATE.junkGrade or "Off") == "Off" then
		return
	end
	local d = data()
	if not d or type(d.gear) ~= "table" then
		return
	end
	-- Limit Break: a worn piece at +5..+9 goes up one level for a spare copy of
	-- the same piece (no gems or ore). Meta.BreakDupes lists copies nobody wears
	-- and that aren't locked, weakest first. Lowest worn piece goes first.
	if STATE.autoLimitBreak == true and os.clock() >= (gear.breakAt or 0) then
		gear.breakAt = os.clock() + 30
		local pick, pickPiece, pickCopies
		for _, key in ipairs(d.team or {}) do
			for _, id in pairs(type(d.equip) == "table" and d.equip[key] or {}) do
				local piece = d.gear[id]
				local okNeed, need = pcall(Meta.BreakNeed, piece)
				need = okNeed and tonumber(need) or nil
				-- A spare Secret sells for millions, far more than one level is worth.
				if STATE.autoSell == true and piece and (tonumber(piece.r) or 0) >= 7 then
					need = nil
				end
				if piece and need and (not pickPiece or (tonumber(piece.l) or 0) < (tonumber(pickPiece.l) or 0)) then
					local okCost, cost = pcall(Meta.BreakCost, piece)
					local okDupes, dupes = pcall(Meta.BreakDupes, d, id)
					for index = okDupes and type(dupes) == "table" and #dupes or 0, 1, -1 do
						if STATE.sellHeld(dupes[index]) then
							table.remove(dupes, index)
						end
					end
					if okCost and (tonumber(cost) or 0) == 0 and okDupes and type(dupes) == "table" and #dupes >= need then
						pick, pickPiece, pickCopies = id, piece, table.move(dupes, 1, need, 1, {})
					end
				end
			end
		end
		if pick then
			local reply = invoke("Gear", "limit", pick, pickCopies)
			if type(reply) == "table" and reply.ok then
				for _, id in ipairs(pickCopies) do
					d.gear[id] = nil
				end
				pickPiece.l = type(reply.extra) == "table" and tonumber(reply.extra.l) or (tonumber(pickPiece.l) or 0) + 1
				gear.breaks = (gear.breaks or 0) + 1
				local Equip = gameModule(Shared, "Equip")
				local def = Equip and Equip.Defs and Equip.Defs[pickPiece.t]
				noteActivity("Limit Break: " .. tostring(def and def.name or "gear") .. " is now +" .. tostring(pickPiece.l))
				gear.breakAt = os.clock() + 1.5
			else
				gear.breakAt = os.clock() + 120
				noteActivity("Limit Break refused: " .. replyText(reply))
			end
		end
	end
	-- Reforge: rerolls a worn piece's stats for ore (Legendary 50, Epic 15).
	-- Each new roll is only taken if it raises team power, otherwise the old
	-- roll is kept. It works on the worn piece with the most power to gain
	-- from a tier S roll, and stops when no piece has much left to gain.
	if STATE.autoReforge == true and os.clock() >= (gear.reforgeAt or 0) then
		gear.reforgeAt = os.clock() + 3
		local Equip = gameModule(Shared, "Equip")
		local function powerWith(id, stats)
			local copy = {}
			for key, piece in pairs(d.gear) do
				copy[key] = piece
			end
			if id and copy[id] then
				local piece = table.clone(copy[id])
				piece.s = stats
				copy[id] = piece
			end
			local ok, power = pcall(Meta.TeamPower, setmetatable({ gear = copy }, { __index = d }))
			return ok and tonumber(power) or 0
		end
		local function rollAt(piece, quality)
			local stats = {}
			for stat, value in pairs(piece.s or {}) do
				local okRange, low, high = pcall(Equip.Range, piece.t, stat)
				if okRange and type(low) == "number" and type(high) == "number" then
					stats[stat] = low + quality * (high - low)
				else
					stats[stat] = value
				end
			end
			return stats
		end
		local function settle(id, stats)
			local piece = d.gear[id]
			if not piece then
				return invoke("Gear", "keep"), false
			end
			if powerWith(id, stats) > powerWith(nil) + 0.5 then
				local reply = invoke("Gear", "take")
				if type(reply) == "table" and reply.ok then
					piece.s = stats
					return reply, true
				end
				return reply, false
			end
			return invoke("Gear", "keep"), false
		end
		if Equip and type(d.smithPending) == "table" and type(d.smithPending.s) == "table" then
			settle(d.smithPending.id, d.smithPending.s)
			d.smithPending = nil
		end
		local base = Equip and powerWith(nil) or 0
		local pick, pickGain = nil, 0
		for _, key in ipairs(Equip and d.team or {}) do
			for _, id in pairs(type(d.equip) == "table" and d.equip[key] or {}) do
				local piece = d.gear[id]
				if piece and type(piece.s) == "table" then
					local gain = powerWith(id, rollAt(piece, 0.9)) - base
					if gain > pickGain then
						pick, pickGain = id, gain
					end
				end
			end
		end
		local okCost, cost = pcall(Meta.ReforgeCostOf, pick and d.gear[pick])
		cost = okCost and type(cost) == "table" and tonumber(cost.ore) or math.huge
		if not pick or pickGain < 40 then
			gear.reforgeAt = os.clock() + 600
		elseif (tonumber(d.ore) or 0) - (STATE.medalOreNeeded and STATE.medalOreNeeded(d) or 0) < cost then
			gear.reforgeAt = os.clock() + 300
		else
			local piece = d.gear[pick]
			local before = powerWith(nil)
			for _ = 1, 6 do
				if (tonumber(d.ore) or 0) - (STATE.medalOreNeeded and STATE.medalOreNeeded(d) or 0) < cost or not running() then
					break
				end
				local reply = invoke("Gear", "reforge", pick)
				local stats = type(reply) == "table" and reply.ok and type(reply.extra) == "table" and reply.extra.s
				if type(stats) ~= "table" then
					gear.reforgeAt = os.clock() + 120
					noteActivity("Reforge refused: " .. replyText(reply))
					break
				end
				d.ore = (tonumber(d.ore) or 0) - cost
				gear.reforges = (gear.reforges or 0) + 1
				local settled, took = settle(pick, stats)
				if type(settled) ~= "table" or not settled.ok then
					gear.reforgeAt = os.clock() + 120
					noteActivity("Reforge keep/take refused: " .. replyText(settled))
					break
				end
				if took then
					gear.reforgeKept = (gear.reforgeKept or 0) + 1
				end
				task.wait(0.25)
			end
			local gained = powerWith(nil) - before
			if gained >= 1 then
				local def = Equip.Defs and Equip.Defs[piece.t]
				local okGrade, grade = pcall(Equip.Grade, piece)
				noteActivity("Reforged " .. tostring(def and def.name or "gear") .. ": +" .. shortNumber(gained) .. " power" .. (okGrade and type(grade) == "table" and (" (tier " .. tostring(grade.id) .. ")") or ""))
			end
		end
	end
	if os.clock() >= gear.nextAt then
		gear.nextAt = os.clock() + 60
		if STATE.autoGear == true then
			local moves = bestGear(d)
			for _, move in ipairs(moves) do
				local reply = invoke("Gear", "equip", move.hero, move.slot, move.id)
				if type(reply) == "table" and reply.ok then
					d.equip = d.equip or {}
					d.equip[move.hero] = d.equip[move.hero] or {}
					d.equip[move.hero][move.slot] = move.id
					gear.equipped += 1
				else
					break
				end
				task.wait(0.4)
			end
			if #moves > 0 then
				local total = 0
				for _, move in ipairs(moves) do
					total += move.gain
				end
				gear.lastText = "Put on " .. #moves .. " gear piece" .. (#moves == 1 and "" or "s") .. " (+" .. shortNumber(total) .. " power)"
				noteActivity(gear.lastText)
			end
		end
		-- Commons (never upgraded, not worn, not locked) go to ore once the bag
		-- is past 60, so new drops always have room.
		if STATE.autoSalvage == true and gearCount(d) >= 60 then
			local worn = wornSet(d)
			local list = {}
			for id, piece in pairs(d.gear) do
				if (tonumber(piece.r) or 0) <= 1 and not worn[id] and not piece.lk and (tonumber(piece.l) or 0) == 0 then
					table.insert(list, id)
				end
			end
			if #list > 0 then
				local reply = invoke("Gear", "salvagemany", list)
				if type(reply) == "table" and reply.ok then
					for _, id in ipairs(list) do
						d.gear[id] = nil
					end
					gear.salvaged += #list
					noteActivity("Salvaged " .. #list .. " common gear for ore")
				end
			end
		end
		-- Junk filter (asked for by players): Epic and Legendary gear under the
		-- grade you pick goes to ore right away instead of waiting for a full
		-- bag. Never worn, locked, upgraded or perfect (X) gear, nothing that
		-- would make the team stronger, and the best copies your worn gear
		-- still needs for Limit Break stay.
		local junkRank = ({ ["Below B"] = 3, ["Below A"] = 4, ["Below S"] = 5 })[STATE.junkGrade or "Off"]
		if junkRank then
			local Equip = gameModule(Shared, "Equip")
			local rankOf = { D = 1, C = 2, B = 3, A = 4, S = 5, X = 6 }
			local worn = wornSet(d)
			local wanted = {}
			for _, move in ipairs(bestGear(d)) do
				wanted[move.id] = true
			end
			local breakMax = tonumber(Meta.GearBreakMax) or 10
			local keep = {}
			for id in pairs(worn) do
				local piece = d.gear[id]
				if piece then
					keep[piece.t] = (keep[piece.t] or 0) + math.max(0, breakMax - math.max(tonumber(piece.l) or 0, tonumber(Meta.GearMaxLevel) or 5))
				end
			end
			local byKind = {}
			for id, piece in pairs(d.gear) do
				local rarity = tonumber(piece.r) or 0
				if (rarity == 3 or rarity == 4) and not worn[id] and not wanted[id] and not piece.lk and (tonumber(piece.l) or 0) == 0 and not (type(d.smithPending) == "table" and d.smithPending.id == id) then
					local okGrade, grade = pcall(function()
						return Equip.Grade(piece)
					end)
					local rank = okGrade and type(grade) == "table" and rankOf[tostring(grade.id)] or nil
					if rank then
						byKind[piece.t] = byKind[piece.t] or {}
						table.insert(byKind[piece.t], { id = id, rank = rank })
					end
				end
			end
			local list = {}
			for kind, pieces in pairs(byKind) do
				-- Best grades first: those are the ones kept for Limit Break.
				table.sort(pieces, function(a, b)
					if a.rank ~= b.rank then
						return a.rank > b.rank
					end
					return tostring(a.id) < tostring(b.id)
				end)
				for index, entry in ipairs(pieces) do
					if index > (keep[kind] or 0) and entry.rank < junkRank then
						table.insert(list, entry.id)
					end
				end
			end
			if #list > 0 then
				local reply = invoke("Gear", "salvagemany", list)
				if type(reply) == "table" and reply.ok then
					for _, id in ipairs(list) do
						d.gear[id] = nil
					end
					gear.salvaged += #list
					gear.junked = (gear.junked or 0) + #list
					noteActivity("Salvaged " .. #list .. " Epic/Legendary gear " .. string.lower(STATE.junkGrade) .. " for ore")
				else
					noteActivity("Junk salvage refused: " .. replyText(reply))
				end
			end
		end
		-- A full bag throws away new drops and stops Legendary crafts. At 90
		-- it turns Epics you don't wear into ore (spare copies of the same
		-- piece first) until the bag is back to 75.
		local cap = tonumber(Meta.GearCap) or 100
		local count = gearCount(d)
		if STATE.autoSalvageEpic == true and count >= cap - 10 then
			local worn = wornSet(d)
			local spares, singles, seen = {}, {}, {}
			local ids = {}
			for id, piece in pairs(d.gear) do
				if tonumber(piece.r) == 3 and not worn[id] and not piece.lk and (tonumber(piece.l) or 0) == 0 then
					table.insert(ids, id)
				end
			end
			table.sort(ids)
			for _, id in ipairs(ids) do
				local kind = tostring(d.gear[id].t)
				if seen[kind] then
					table.insert(spares, id)
				else
					seen[kind] = true
					table.insert(singles, id)
				end
			end
			local need = count - (cap - 25)
			local list = {}
			for _, group in ipairs({ spares, singles }) do
				for _, id in ipairs(group) do
					if #list >= need then
						break
					end
					table.insert(list, id)
				end
			end
			if #list > 0 then
				local reply = invoke("Gear", "salvagemany", list)
				if type(reply) == "table" and reply.ok then
					for _, id in ipairs(list) do
						d.gear[id] = nil
					end
					gear.salvaged += #list
					noteActivity("Bag was full: salvaged " .. #list .. " unworn Epic gear for ore")
				else
					noteActivity("Epic salvage refused: " .. replyText(reply))
				end
			end
		end
		-- Still full after that: Legendaries you have piles of go to ore (25
		-- each). Per piece it keeps 2 copies plus whatever the worn copies
		-- still need for Limit Break to +10, and takes from the biggest piles
		-- first until the bag is back to 75.
		count = gearCount(d)
		-- Also when a Mythic's awakening medal is short on ore: just enough
		-- spares to cover it.
		local orePer = tonumber(type(Meta.OrePerSalvage) == "table" and Meta.OrePerSalvage[4]) or 25
		local medalShort = (STATE.medalOreNeeded and STATE.medalOreNeeded(d) or 0) - (tonumber(d.ore) or 0)
		if STATE.autoSalvageLegendary == true and (count >= cap - 10 or medalShort > 0) then
			local worn = wornSet(d)
			local breakMax = tonumber(Meta.GearBreakMax) or 10
			local keep, spare = {}, {}
			for id in pairs(worn) do
				local piece = d.gear[id]
				if piece then
					keep[piece.t] = (keep[piece.t] or 0) + math.max(0, breakMax - math.max(tonumber(piece.l) or 0, tonumber(Meta.GearMaxLevel) or 5))
				end
			end
			for id, piece in pairs(d.gear) do
				if tonumber(piece.r) == 4 and not worn[id] and not piece.lk and (tonumber(piece.l) or 0) == 0 and not (type(d.smithPending) == "table" and d.smithPending.id == id) then
					spare[piece.t] = spare[piece.t] or {}
					table.insert(spare[piece.t], id)
				end
			end
			local piles = {}
			for kind, ids in pairs(spare) do
				table.sort(ids)
				local extra = #ids - ((medalShort > 0 and count < cap - 10) and 1 or 2) - (keep[kind] or 0)
				if extra > 0 then
					table.insert(piles, { ids = ids, extra = extra })
				end
			end
			local need = math.max(count - (cap - 25), medalShort > 0 and math.ceil(medalShort / orePer) or 0)
			local list = {}
			while #list < need do
				table.sort(piles, function(a, b)
					return a.extra > b.extra
				end)
				local top = piles[1]
				if not top or top.extra <= 0 then
					break
				end
				table.insert(list, table.remove(top.ids))
				top.extra -= 1
			end
			if #list > 0 then
				local reply = invoke("Gear", "salvagemany", list)
				if type(reply) == "table" and reply.ok then
					for _, id in ipairs(list) do
						d.gear[id] = nil
					end
					gear.salvaged += #list
					d.ore = (tonumber(d.ore) or 0) + #list * orePer
					noteActivity((medalShort > 0 and count < cap - 10 and "Salvaged " .. #list .. " spare Legendary gear for a Mythic's awakening medal" or "Bag was full: salvaged " .. #list .. " spare Legendary gear for ore"))
				else
					noteActivity("Legendary salvage refused: " .. replyText(reply))
				end
			end
		end
	end
	-- Crafting only costs story map fragments: 150 makes a Legendary. It picks
	-- the Legendary from that map you own the fewest copies of.
	if STATE.autoCraft == true and os.clock() >= (gear.craftAt or 0) then
		gear.craftAt = os.clock() + 60
		local Equip = gameModule(Shared, "Equip")
		local owned = {}
		for _, piece in pairs(d.gear) do
			owned[piece.t] = (owned[piece.t] or 0) + 1
		end
		for _, map in ipairs(Equip and Equip.MapOrder or {}) do
			local okReached, reached = pcall(Meta.MapReached, d, map)
			local okFrags, frags = pcall(Meta.Frags, d, map)
			frags = okFrags and tonumber(frags) or 0
			if okReached and reached and frags >= 150 and gearCount(d) < (tonumber(Meta.GearCap) or 100) then
				local pick, pickOwned, pickCost
				for key, def in pairs(Equip.Defs or {}) do
					local okCost, cost = pcall(Meta.CraftCostOf, key)
					if okCost and type(cost) == "table" and cost.map == map and (tonumber(def.r) or 0) >= 4 and (tonumber(cost.frags) or math.huge) <= frags then
						if not pick or (owned[key] or 0) < pickOwned then
							pick, pickOwned, pickCost = key, owned[key] or 0, cost
						end
					end
				end
				if pick then
					local reply = invoke("Gear", "craft", pick)
					if type(reply) == "table" and reply.ok then
						gear.crafted = (gear.crafted or 0) + 1
						gear.nextAt = 0
						local name = Equip.Defs[pick] and Equip.Defs[pick].name or pick
						noteActivity("Crafted a Legendary: " .. tostring(name) .. " (" .. tostring(pickCost.frags) .. " " .. map .. " fragments)")
						notify("Crafted Legendary gear", tostring(name))
					else
						noteActivity("Craft refused: " .. replyText(reply))
					end
					break
				end
			end
		end
	end
	-- Mythic tokens (from extra copies of a +5 Mythic, or trades): 10 craft any
	-- Mythic at the Blacksmith. Picks the one that's strongest when maxed and
	-- isn't +5 yet.
	if STATE.autoCraftMythic == true and os.clock() >= (gear.mythicAt or 0) then
		gear.mythicAt = os.clock() + 30
		local cost = tonumber(Defs.MythicCraftCost) or 10
		if (tonumber(d.mythicTokens) or 0) >= cost then
			local okList, list = pcall(Defs.MythicList)
			local maxStars = tonumber(Defs.MaxStars) or 5
			local pick, pickPower
			for _, key in ipairs(okList and type(list) == "table" and list or {}) do
				key = type(key) == "table" and key.id or key
				local stars = d.owned[key] ~= nil and ((tonumber(d.owned[key]) or 0) + (type(d.dupes) == "table" and tonumber(d.dupes[key]) or 0)) or -1
				if type(key) == "string" and stars < maxStars then
					local power = STATE.heroPotential(key)
					if not pick or power > pickPower then
						pick, pickPower = key, power
					end
				end
			end
			if pick then
				local isNew = d.owned[pick] == nil
				local reply = invoke("Gear", "mythic", pick)
				if type(reply) == "table" and reply.ok then
					noteActivity("Crafted a Mythic: " .. heroName(pick, d) .. (isNew and " joined you!" or " +1"))
					notify("Mythic crafted!", heroName(pick, d))
				else
					gear.mythicAt = os.clock() + 300
					noteActivity("Mythic craft refused: " .. replyText(reply))
				end
			end
		end
	end
	-- Upgrades cost gems, so they keep the same gems the summons keep.
	-- Auto Auction prices a piece at +5, so it also levels the Mythic+ gear it wears.
	if (STATE.autoUpgradeGear == true or STATE.autoAuction == true) and os.clock() >= gear.upgradeAt then
		gear.upgradeAt = os.clock() + 4
		local maxLevel = tonumber(Meta.GearMaxLevel) or 5
		local pick, pickPiece
		for _, key in ipairs(d.team or {}) do
			for _, id in pairs(type(d.equip) == "table" and d.equip[key] or {}) do
				local piece = d.gear[id]
				if piece and (tonumber(piece.l) or 0) < maxLevel and (STATE.autoUpgradeGear == true or (tonumber(piece.r) or 0) >= 5) and (not pickPiece or (piece.l or 0) < (pickPiece.l or 0)) then
					pick, pickPiece = id, piece
				end
			end
		end
		if not pick then
			gear.upgradeAt = os.clock() + 60
			return
		end
		local okCost, cost = pcall(Meta.UpgradeCost, pickPiece)
		cost = okCost and tonumber(cost) or math.huge
		if (tonumber(d.gems) or 0) - cost < (KEEP_VALUES[STATE.keepGems] or 0) then
			gear.upgradeAt = os.clock() + 30
			return
		end
		local reply = invoke("Gear", "upgrade", pick)
		if type(reply) == "table" and reply.ok then
			pickPiece.l = (tonumber(pickPiece.l) or 0) + 1
			d.gems = (tonumber(d.gems) or 0) - cost
			gear.upgrades += 1
			noteActivity("Upgraded gear to +" .. pickPiece.l .. " (" .. shortNumber(cost) .. " gems)")
		else
			gear.upgradeAt = os.clock() + 60
		end
	end
end

-- Auction House -------------------------------------------------------------------
-- A bid must be exactly the starting price or +10/20/30% on the top bid. The gems
-- are held while you're on top and come back (by mail) when you're outbid. A bid
-- in the last 15 s adds time, so bidding late only hides the interest.

do
	local PRICE_CAPS = { ["50K"] = 50000, ["100K"] = 100000, ["250K"] = 250000, ["500K"] = 500000, ["1M"] = 1000000, ["2.5M"] = 2500000, ["5M"] = 5000000 }
	-- Real sales (2026-12-14): small pieces mostly close at 100-300 gems per point
	-- of team power, good deals at 30-80. The Secret pieces behind a big jump close
	-- at 210-480, so a limit of 80 would never win one, however rich the player is.
	local GEMS_PER_POWER, BIG_JUMP_RATE = 80, 300
	-- Auto limit: a big jump (2%+ team power) may cost up to 80% of the gems this
	-- player has. A small one gets a low price per power and 40% of the gems,
	-- so it doesn't eat what the next big one needs.
	local AUTO_BIG, AUTO_SMALL = { rate = BIG_JUMP_RATE, share = 0.8 }, { rate = GEMS_PER_POWER * 0.5, share = 0.4 }
	local BID_AT = 20 -- seconds left when it starts bidding
	local auction = { scanAt = 0, mailAt = 0, won = 0, spent = 0, bids = 0, text = "", lastText = "", list = {}, base = { at = -math.huge } }
	STATE.auction = auction

	local function ask(...)
		for _ = 1, 4 do
			local reply = invoke("Auction", ...)
			if type(reply) ~= "table" then
				return {}
			end
			if not reply.wait then
				return reply
			end
			task.wait(0.9)
		end
		return {}
	end

	-- The team wearing the best gear it already owns: what a new piece has to beat.
	local function baseline(d)
		local base = auction.base
		local key = table.concat(d.team or {}, ",")
		if base.key == key and os.clock() - base.at < 45 then
			return base
		end
		local equip = {}
		for hero, slots in pairs(d.equip or {}) do
			equip[hero] = table.clone(slots)
		end
		for _, move in ipairs(bestGear(d)) do
			equip[move.hero] = equip[move.hero] or {}
			equip[move.hero][move.slot] = move.id
		end
		auction.base = { at = os.clock(), key = key, equip = equip, team = table.clone(d.team or {}), power = equipPower(d, equip) }
		return auction.base
	end

	local function gainOf(d, piece, level)
		local base = baseline(d)
		local copy = table.clone(piece)
		copy.l = level
		local view = setmetatable({ team = base.team, gear = setmetatable({ __new = copy }, { __index = d.gear }) }, { __index = d })
		local best = 0
		for _, hero in ipairs(base.team) do
			for slot = 1, tonumber(Meta.GearSlots) or 2 do
				local slots = table.clone(base.equip[hero] or {})
				local same = false
				for other, id in pairs(slots) do
					if other ~= slot and d.gear[id] and d.gear[id].t == copy.t then
						same = true
					end
				end
				if not same then
					slots[slot] = "__new"
					local equip = table.clone(base.equip)
					equip[hero] = slots
					best = math.max(best, equipPower(view, equip) - base.power)
				end
			end
		end
		return best
	end

	-- What a piece adds once it's +5, and the gems it takes to get it there.
	-- It has to help right away too, or Auto Equip would never put it on.
	local function worth(d, piece)
		local level = tonumber(piece.l) or 0
		local now = gainOf(d, piece, level)
		local maxLevel = tonumber(Meta.GearMaxLevel) or 5
		if now < 1 or level >= maxLevel then
			return now, 0
		end
		local cost = 0
		for step = level, maxLevel - 1 do
			local ok, gems = pcall(Meta.UpgradeCost, { r = piece.r, l = step })
			cost += ok and tonumber(gems) or math.huge
		end
		return gainOf(d, piece, maxLevel), cost
	end

	-- The most it will pay. Anything under 1% of team power isn't worth a bid.
	local function limitFor(d, gain, upgrade)
		if gain < auction.base.power * 0.01 then
			return 0
		end
		local spare = (tonumber(d.gems) or 0) - (KEEP_VALUES[STATE.keepGems] or 0) - upgrade
		local cap = PRICE_CAPS[STATE.auctionMax]
		local big = gain >= auction.base.power * 0.02
		if cap then
			return math.floor(math.min(cap, gain * (big and BIG_JUMP_RATE or GEMS_PER_POWER) - upgrade, spare))
		end
		local auto = big and AUTO_BIG or AUTO_SMALL
		return math.floor(math.min(gain * auto.rate - upgrade, spare * auto.share))
	end

	-- Auto Sell: puts up Mythic+ gear that can't make the team stronger. The
	-- starting price comes from what the same piece really sold for just now.
	local sell = { nextAt = 0, learnAt = 0, mineAt = 0, sold = 0, earned = 0, text = "", lastText = "", prices = type(genv.ZinoosPixelSales) == "table" and genv.ZinoosPixelSales or {}, watch = {}, cuts = {} }
	genv.ZinoosPixelSales = sell.prices
	STATE.sell = sell
	sell.key = function(piece)
		return tostring(piece.t) .. ":" .. tostring(piece.r)
	end

	local function claimMail(Mail)
		local d = data()
		if not d or Mail.Count(d) == 0 then
			return
		end
		local things = Mail.List(d)
		local reply = ask("claim", "all")
		if not reply.ok then
			auction.mailAt = os.clock() + 60
			return
		end
		for _, thing in ipairs(things) do
			if thing.k == "won" and type(thing.g) == "table" then
				gear.nextAt, gear.upgradeAt = 0, 0
				auction.base.at = -math.huge
				auction.waitUntil = os.clock() + 5
			elseif thing.k == "sold" then
				local got = tonumber(thing.n) or 0
				local what = thing.w or thing.g
				sell.sold += 1
				sell.earned += got
				local okName, name = pcall(gameModule(Shared, "Auction").Name, what)
				sell.lastText = string.format("sold %s for %s gems", okName and tostring(name) or "gear", shortNumber(got))
				if type(what) == "table" then
					sell.cuts[sell.key(what)] = nil
				end
				if STATE.manualSell.up and STATE.manualSell.sig(what) == STATE.manualSell.up.sig then
					STATE.manualSell.up, STATE.manualSell.lastText = nil, sell.lastText
				end
				noteActivity("Auction: " .. sell.lastText)
				notify("Sold!", sell.lastText)
			elseif thing.k == "back" then
				-- Nobody wanted it at that price: start lower next time.
				local what = thing.g or thing.w
				local mine = STATE.manualSell.up
				if mine and STATE.manualSell.sig(what) == mine.sig then
					STATE.manualSell.up = nil
					STATE.manualSell.lastText = mine.name .. " didn't sell, it's back in your bag"
					notify("Didn't sell", mine.name .. " is back in your bag. Put it up again for less")
				else
					if type(what) == "table" then
						local key = sell.key(what)
						sell.cuts[key] = math.max(0.35, (sell.cuts[key] or 1) * 0.75)
					end
					sell.lastText = "one piece didn't sell, trying again cheaper"
				end
				sell.spareAt = nil
			end
		end
		task.wait(0.5)
	end

	local function scan(d, Auction)
		auction.scanAt = os.clock() + 30
		local list, pages = {}, 1
		local page, last = 1, 0
		while page <= math.min(pages, 8) and running() and STATE.autoAuction == true do
			local reply = ask("browse", { cat = "gear", sort = "end", page = page, q = "", buy = false })
			if not reply.ok then
				break
			end
			pages = tonumber(reply.pages) or 1
			local now = tonumber(reply.now) or serverNow()
			for _, entry in ipairs(reply.list or {}) do
				local old = auction.list[entry.id]
				last = (tonumber(entry.e) or 0) - now
				if old then
					list[entry.id] = old
				elseif last > 2 and type(entry.g) == "table" then
					local gain, upgrade = worth(d, entry.g)
					list[entry.id] = { id = entry.id, g = entry.g, ends = tonumber(entry.e) or 0, gain = gain, upgrade = upgrade }
				end
			end
			if last > 150 then
				break
			end
			page += 1
			task.wait(0.9)
		end
		for id, item in pairs(auction.list) do
			if not list[id] and item.ends > serverNow() then
				list[id] = item
			end
		end
		auction.list = list
		local useful = 0
		for _, item in pairs(list) do
			if not item.done and limitFor(d, item.gain, item.upgrade) > 0 then
				useful += 1
			end
		end
		auction.text = string.format("watching %d pieces that would help", useful)
	end

	-- One auction, from the last seconds until it's won or too dear.
	local function fight(item, Auction, Mail)
		local okName, name = pcall(Auction.Name, item.g)
		name = okName and tostring(name) or "gear"
		local fails, blind, myBid, onTop, lastLook = 0, 0, nil, false, -math.huge
		local fresh = data()
		local startGems = fresh and tonumber(fresh.gems) or 0
		if fresh then
			-- The team or its gear may have changed since the scan.
			item.gain, item.upgrade = worth(fresh, item.g)
		end
		while running() and STATE.autoAuction == true do
			-- The game takes one look and one bid a second. Looking right before
			-- every bid, at that pace, is what wins a fast bidding war.
			local pause = lastLook + 1.05 - os.clock()
			if pause > 0 then
				task.wait(pause)
			end
			if myBid and not onTop then
				claimMail(Mail) -- the outbid gems come back here
			end
			lastLook = os.clock()
			local live = ask("look", item.id)
			if not live.ok then
				blind += 1
				if blind >= 4 then
					return
				end
				continue
			end
			blind = 0
			local left = (tonumber(live.e) or 0) - (tonumber(live.now) or serverNow())
			item.ends = tonumber(live.e) or item.ends
			if live.mine then
				return
			end
			onTop = live.top == true
			if left <= 0 or (live.st ~= nil and live.st ~= "open") then
				if live.top and myBid then
					auction.won += 1
					auction.spent += myBid
					auction.lastText = string.format("won %s for %s gems (+%s power)", name, shortNumber(myBid), shortNumber(item.gain))
					noteActivity("Auction: " .. auction.lastText)
					notify("Auction won!", name .. " for " .. shortNumber(myBid) .. " gems")
					auction.mailAt, auction.waitUntil = 0, os.clock() + 90
				elseif myBid then
					auction.lastText = "lost " .. name .. " at " .. shortNumber(live.cur or 0)
				end
				return
			end
			if live.top then
				myBid = tonumber(live.cur) or myBid
				auction.text = string.format("on top of %s at %s gems, %ds left", name, shortNumber(live.cur or 0), left)
			elseif left <= BID_AT then
				local d = data()
				if myBid and d and Mail.Count(d) > 0 then
					-- Just outbid: the held gems came back to the mail. Claim them
					-- first, or the hub thinks it's poorer and gives up (and the game
					-- would refuse the bid anyway).
					claimMail(Mail)
					d = data()
				end
				local price = Auction.NextBid({ cur = live.cur, sp = live.sp })
				local limit = d and limitFor(d, item.gain, item.upgrade) or 0
				local have = d and tonumber(d.gems) or 0
				if d and myBid and have < startGems - myBid * 0.5 then
					-- Outbid, but the game hasn't handed the held gems back yet:
					-- they're still ours. Count them, and if the bid is refused for
					-- now, the loop tries again once they land.
					limit = limitFor(setmetatable({ gems = have + myBid }, { __index = d }), item.gain, item.upgrade)
				end
				if tonumber(live.cur) and price <= limit * 0.4 then
					-- Far from the limit: jump 30% so a bidding war over a cheap
					-- piece doesn't hold up the next auctions.
					price = tonumber(Auction.BidAt({ cur = live.cur, sp = live.sp }, 3)) or price
				end
				if price < 1 or price > limit then
					auction.passed = (auction.passed or 0) + 1
					if myBid then
						auction.lastText = string.format("let %s go at %s gems (too dear)", name, shortNumber(live.cur or 0))
						noteActivity("Auction: " .. auction.lastText)
					end
					return
				end
				local okRoom, room = pcall(Auction.Room, d, item.g)
				if okRoom and room == false then
					auction.text = "gear bag is full, can't bid"
					return
				end
				-- No retry here: a second later the price is usually an old one.
				local reply = invoke("Auction", "bid", item.id, price)
				reply = type(reply) == "table" and reply or {}
				if reply.ok then
					myBid, onTop, fails = price, true, 0
					auction.bids += 1
					auction.text = string.format("bid %s gems on %s (+%s power)", shortNumber(price), name, shortNumber(item.gain))
				else
					-- Usually someone was a moment faster: look again and answer the
					-- new price until it's too dear or over.
					fails += 1
					auction.missed = (auction.missed or 0) + 1
					if fails >= 60 then
						auction.lastText = "bid refused: " .. replyText(reply)
						return
					end
				end
			elseif left > BID_AT + 12 then
				return true
			end
		end
	end

	STATE.auctionLimit = limitFor
	STATE.stepAuction = function()
		if STATE.autoAuction ~= true then
			return
		end
		local d = data()
		local Auction = gameModule(Shared, "Auction")
		local Mail = gameModule(Shared, "Mail")
		if not d or not Auction or not Mail or type(d.gear) ~= "table" then
			return
		end
		if Auction.Enabled == false or not Auction.LevelOk(d, false) then
			auction.text = Auction.Enabled == false and "the Auction House is closed" or ("opens at level " .. tostring(Auction.MinLevel))
			return
		end
		if os.clock() >= auction.mailAt then
			auction.mailAt = os.clock() + 5
			claimMail(Mail)
		end
		if os.clock() >= auction.scanAt then
			scan(d, Auction)
		end
		-- A win has to reach the bag first, or it could buy the same thing twice.
		if os.clock() < (auction.waitUntil or 0) then
			if os.clock() >= (auction.mineAt or 0) then
				auction.mineAt = os.clock() + 12
				ask("mine")
			end
			return
		end
		local now = serverNow()
		local pick
		for _, item in pairs(auction.list) do
			if not item.done and item.ends - now <= BID_AT + 8 and item.ends > now and limitFor(d, item.gain, item.upgrade) > 0 and (not pick or item.gain > pick.gain) then
				pick = item
			end
		end
		if pick then
			auction.fighting = true
			local ok, later = pcall(fight, pick, Auction, Mail)
			auction.fighting = false
			if not ok then
				pick.done = true
				error(later, 0)
			elseif not later then
				pick.done = true
			end
		end
	end

	-- Gear that's safe to sell: the game allows it, nobody wears it (or is about
	-- to), it adds nothing to the team even at +5, and no Limit Break needs it.
	sell.spares = function(d, Auction)
		if sell.spareAt and os.clock() - sell.spareAt < 20 then
			return sell.list
		end
		local busy, keep = wornSet(d), {}
		for _, slots in pairs(baseline(d).equip) do
			for _, id in pairs(slots) do
				busy[id] = true
			end
		end
		local maxLevel, breakMax = tonumber(Meta.GearMaxLevel) or 5, tonumber(Meta.GearBreakMax) or 10
		for _, hero in ipairs(d.team or {}) do
			for _, id in pairs(baseline(d).equip[hero] or {}) do
				local piece = d.gear[id]
				if piece and (tonumber(piece.r) or 0) < 7 then
					local key = sell.key(piece)
					keep[key] = (keep[key] or 0) + math.max(0, breakMax - math.max(tonumber(piece.l) or 0, maxLevel))
				end
			end
		end
		local list = {}
		for id, piece in pairs(d.gear) do
			if (tonumber(piece.r) or 0) >= (tonumber(Auction.MinGearRarity) or 5) and not busy[id] and not piece.lk then
				local okList, can = pcall(Auction.CanList, d, id)
				local level = tonumber(piece.l) or 0
				if okList and can == true and gainOf(d, piece, level) < 1 and gainOf(d, piece, math.max(level, maxLevel)) < 1 then
					table.insert(list, { id = id, g = piece, key = sell.key(piece) })
				end
			end
		end
		-- The best copies stay when a Limit Break still needs some.
		table.sort(list, function(a, b)
			local la, lb = tonumber(a.g.l) or 0, tonumber(b.g.l) or 0
			if la ~= lb then
				return la > lb
			end
			return tostring(a.id) < tostring(b.id)
		end)
		local out = {}
		for _, item in ipairs(list) do
			if (keep[item.key] or 0) > 0 then
				keep[item.key] -= 1
			else
				table.insert(out, item)
			end
		end
		sell.list, sell.spareAt = out, os.clock()
		return out
	end

	-- Watches the same pieces on the market and writes down what they sold for.
	sell.learn = function(spares, Auction)
		-- While it waits for a free space every second counts, so it looks at
		-- prices only once in a while.
		if os.clock() < sell.learnAt + (sell.full and 90 or 0) then
			return
		end
		sell.learnAt = os.clock() + 15
		local seen = {}
		for _, item in ipairs(spares) do
			if not seen[item.key] and #(sell.prices[item.key] or {}) < 25 then
				seen[item.key] = true
				local okName, name = pcall(Auction.Name, item.g)
				for page = 1, okName and 2 or 0 do
					local reply = ask("browse", { cat = "gear", sort = "end", page = page, q = tostring(name), buy = false })
					for _, entry in ipairs(reply.list or {}) do
						if type(entry.g) == "table" and sell.key(entry.g) == item.key and not sell.watch[entry.id] then
							sell.watch[entry.id] = { key = item.key, level = tonumber(entry.g.l) or 0, ends = tonumber(entry.e) or 0 }
						end
					end
					task.wait(0.9)
				end
			end
		end
		local looks = 0
		for id, entry in pairs(sell.watch) do
			if looks >= 4 or auction.fighting or not running() then
				break
			end
			if not entry.done and entry.ends < serverNow() - 15 then
				looks += 1
				local live = ask("look", id)
				if live.ok and live.st == "open" and (tonumber(live.e) or 0) > serverNow() then
					entry.ends = tonumber(live.e)
				else
					entry.done = true
					local price = tonumber(live.cur)
					if live.ok and price then
						local prices = sell.prices[entry.key] or {}
						sell.prices[entry.key] = prices
						table.insert(prices, { price = price, level = entry.level })
					end
				end
				task.wait(1.1)
			end
		end
	end

	-- The middle of the recent sales (of upgraded copies, for an upgraded piece).
	sell.value = function(item)
		local all, same = {}, {}
		local upgraded = (tonumber(item.g.l) or 0) >= 5
		for _, sale in ipairs(sell.prices[item.key] or {}) do
			table.insert(all, sale.price)
			if (sale.level >= 5) == upgraded then
				table.insert(same, sale.price)
			end
		end
		local list = #same >= 8 and same or all
		if #list < 8 then
			return nil, #list
		end
		table.sort(list)
		return list[math.ceil(#list / 2)], #list
	end

	-- Sell At Your Price: the player picks the exact item and the price, the hub
	-- puts it up. Only one auction can be up at a time (with a wait in between) and
	-- the whole Auction House is often full, so picks wait in a queue. It always
	-- goes before Auto Sell. The queue isn't saved: a fresh execute starts empty.
	local manual = { queue = {}, held = {}, labels = {}, text = "", seq = 0 }
	STATE.manualSell = manual
	manual.MAX = 10
	manual.HOURS = { ["15 min"] = 0.25, ["30 min"] = 0.5, ["1 hour"] = 1, ["2 hours"] = 2 }

	-- The same item gets a new id when it comes back to the bag, so it's
	-- recognised by what it is: kind, level, stars and stats.
	manual.sig = function(g)
		if type(g) ~= "table" then
			return ""
		end
		if g.k == "stack" then
			return "stack|" .. tostring(g.t)
		end
		local stats = {}
		for stat, amount in pairs(type(g.s) == "table" and g.s or {}) do
			table.insert(stats, string.format("%s=%.4f", tostring(stat), tonumber(amount) or 0))
		end
		table.sort(stats)
		return table.concat({ tostring(g.k or "gear"), tostring(g.t), tostring(g.r or ""), tostring(g.l or g.st or 0), tostring(g.sh or ""), table.concat(stats, ",") }, "|")
	end
	local function titled(text)
		return (string.gsub(string.lower(tostring(text)), "(%a)([%w']*)", function(first, rest)
			return string.upper(first) .. rest
		end))
	end
	manual.name = function(g)
		local Auction = gameModule(Shared, "Auction")
		local ok, name = pcall(Auction.Name, g)
		return ok and (string.gsub(titled(name), " X(%d)", " x%1")) or "Item"
	end

	-- Everything the game lets this player put up right now.
	manual.items = function(d, Auction)
		local list = {}
		local Equip = gameModule(Shared, "Equip")
		for id, piece in pairs(type(d.gear) == "table" and d.gear or {}) do
			local ok, g = pcall(Auction.Pick, d, { k = "gear", id = id })
			if ok and g then
				local okGrade, grade = pcall(Equip.Grade, piece)
				local level = tonumber(g.l) or 0
				table.insert(list, { kind = "gear", id = id, g = g, order = 100 + (tonumber(g.r) or 0) * 10 + level / 10, label = manual.name(g) .. (level > 0 and " +" .. level or "") .. (okGrade and type(grade) == "table" and " (" .. tostring(grade.id) .. ")" or "") })
			end
		end
		for id, pet in pairs(type(d.petBag) == "table" and d.petBag or {}) do
			local ok, g = pcall(Auction.Pick, d, { k = "pet", id = id })
			if ok and g then
				local okGrade, grade = pcall(Pets.Grade, pet.k, pet.s)
				local okDef, def = pcall(Pets.Def, pet.k)
				local stars = tonumber(g.st) or 0
				table.insert(list, { kind = "pet", id = id, g = g, order = 10 + (okDef and def and tonumber(def.rarity) or 1) * 10 + stars / 10, label = "Pet: " .. manual.name(g) .. (stars > 0 and " " .. stars .. " star" or "") .. (okGrade and type(grade) == "table" and " (" .. tostring(grade.id) .. ")" or "") })
			end
		end
		for _, stack in ipairs(type(Pets.Stacks) == "table" and Pets.Stacks or {}) do
			local okHave, have = pcall(Pets.Eggs, d, stack.key)
			have = okHave and tonumber(have) or 0
			if have >= 1 then
				local ok, g = pcall(Auction.Pick, d, { k = "stack", id = stack.key, n = 1 })
				if ok and g then
					table.insert(list, { kind = "stack", id = stack.key, g = g, have = have, order = 5, label = manual.name(g) .. " (have " .. have .. ")" })
				end
			end
		end
		table.sort(list, function(a, b)
			if a.order ~= b.order then
				return a.order > b.order
			end
			if a.label ~= b.label then
				return a.label < b.label
			end
			return tostring(a.id) < tostring(b.id)
		end)
		local seen = {}
		for _, item in ipairs(list) do
			seen[item.label] = (seen[item.label] or 0) + 1
			if seen[item.label] > 1 then
				item.label ..= " #" .. seen[item.label]
			end
		end
		return list
	end
	-- Names for the menu. Queued items are left out (the queue shows those).
	manual.options = function()
		local d, Auction = data(), gameModule(Shared, "Auction")
		local names, labels = {}, {}
		if d and Auction then
			for _, item in ipairs(manual.items(d, Auction)) do
				if not manual.held[item.id] then
					table.insert(names, item.label)
					labels[item.label] = item
				end
			end
		end
		manual.labels = labels
		return names
	end

	-- "250000", "250,000", "250K" and "2.5M" all work.
	manual.number = function(text)
		text = string.lower((string.gsub(tostring(text or ""), "[%s,]", "")))
		if text == "" then
			return nil
		end
		local number, unit = string.match(text, "^(%d*%.?%d+)([kmbt]?)$")
		number = tonumber(number)
		return number and math.floor(number * (({ k = 1e3, m = 1e6, b = 1e9, t = 1e12 })[unit] or 1) + 0.5) or false
	end

	manual.add = function(picked, priceText, buyText, countText, hoursText)
		local d, Auction = data(), gameModule(Shared, "Auction")
		if not d or not Auction then
			return false, "the game is still loading"
		end
		if Auction.Enabled == false or not Auction.LevelOk(d, false) then
			return false, Auction.Enabled == false and "the Auction House is closed" or ("the Auction House opens at level " .. tostring(Auction.MinLevel))
		end
		if #manual.queue >= manual.MAX then
			return false, "your queue is full (" .. manual.MAX .. ")"
		end
		local item = type(picked) == "table" and picked or nil
		if not item then
			return false, "pick an item first"
		end
		local count = 1
		if item.kind == "stack" then
			count = manual.number(countText)
			if count == nil then
				count = 1
			end
			if not count or count < 1 or count > (tonumber(Auction.MaxQty) or 100) then
				return false, "How Many must be 1 to " .. tostring(Auction.MaxQty or 100)
			end
		end
		local want = { kind = item.kind, id = item.id, count = count, sig = manual.sig(item.g) }
		if manual.held[want.id] then
			return false, "that one is already in your queue"
		end
		local g, why = manual.locate(d, Auction, want)
		if not g then
			return false, tostring(why or "that item isn't in your bag anymore")
		end
		local price = manual.number(priceText)
		if not price then
			return false, price == nil and "type a starting price" or "that price isn't a number (try 250000 or 250K)"
		end
		local start, startWhy = Auction.Start(g, price)
		if not start then
			return false, tostring(startWhy)
		end
		local buy = manual.number(buyText)
		if buy == false then
			return false, "the Buy Now price isn't a number"
		end
		local buyNow, buyWhy = Auction.BuyNow(start, buy)
		if buyNow == nil then
			return false, tostring(buyWhy)
		end
		manual.seq += 1
		table.insert(manual.queue, { n = manual.seq, kind = item.kind, id = want.id, sig = want.sig, name = manual.name(g), count = count, price = start, buy = buyNow or nil, hours = manual.HOURS[hoursText] or 0.25 })
		if item.kind ~= "stack" then
			manual.held[want.id] = true
		end
		return true, string.format("%s from %s gems%s. Listing fee %s", manual.name(g), shortNumber(start), buyNow and ", Buy Now " .. shortNumber(buyNow) or "", shortNumber(Auction.ListFee(g)))
	end
	manual.clear = function()
		-- One that was just sent can't be taken back.
		local left = {}
		for _, item in ipairs(manual.queue) do
			if item.sentAt then
				table.insert(left, item)
			end
		end
		local gone = #manual.queue - #left
		manual.queue, manual.held = left, {}
		for _, item in ipairs(left) do
			manual.held[item.id] = item.kind ~= "stack" or nil
		end
		manual.text = ""
		return gone
	end
	-- Queued gear and pets stay out of Auto Equip, Limit Break and pet fusing.
	STATE.sellHeld = function(id)
		return manual.held[id] == true
	end

	local function drop(item, why)
		local at = table.find(manual.queue, item)
		if at then
			table.remove(manual.queue, at)
		end
		manual.held[item.id] = nil
		if why then
			manual.lastText = item.name .. ": " .. why
			noteActivity("Auction: couldn't put up " .. manual.lastText)
			notify("Not put up", manual.lastText)
		end
	end
	local function listed(item, now)
		drop(item)
		manual.up, manual.text = item, ""
		sell.upName, sell.upUntil = item.name, now + item.hours * 3600
		sell.spareAt = nil
		manual.lastText = string.format("%s is up from %s gems", item.name, shortNumber(item.price))
		noteActivity("Auction: " .. manual.lastText)
		notify("It's up for sale!", manual.lastText)
	end
	-- Finds a queued item in the bag again (its id changes when the game hands it back).
	manual.locate = function(d, Auction, item)
		local g, why = Auction.Pick(d, { k = item.kind, id = item.id, n = item.count })
		if item.kind == "stack" then
			return g, why
		end
		if g and manual.sig(g) == item.sig then
			return g
		end
		for id in pairs(item.kind == "pet" and (d.petBag or {}) or d.gear or {}) do
			if not manual.held[id] then
				local other = Auction.Pick(d, { k = item.kind, id = id })
				if other and manual.sig(other) == item.sig then
					manual.held[item.id] = nil
					item.id = id
					manual.held[id] = true
					return other
				end
			end
		end
		return nil, why
	end

	manual.step = function(d, Auction, now)
		local item = manual.queue[1]
		if os.clock() < sell.nextAt or (auction.fighting and os.clock() - (sell.triedAt or 0) < 12) then
			return
		end
		sell.full = nil
		local g, why = manual.locate(d, Auction, item)
		if item.sentAt then
			-- The game said yes but it isn't up. Back in the bag = it didn't fit, go again.
			local back = g ~= nil
			if item.kind == "stack" then
				local okHave, have = pcall(Pets.Eggs, d, item.id)
				back = (okHave and tonumber(have) or 0) >= (item.before or 0)
			end
			if os.clock() - item.sentAt < 12 and not (back and item.seen) then
				return
			end
			if not back then
				-- Gone from both places: it was bought straight away.
				listed(item, now)
				return
			end
			item.sentAt, item.seen = nil, nil
		end
		if not g then
			item.lostAt = item.lostAt or os.clock()
			manual.text = "looking for " .. item.name .. " in your bag"
			if os.clock() - item.lostAt > 60 then
				drop(item, tostring(why or "it isn't in your bag anymore"))
			end
			return
		end
		item.lostAt = nil
		local rest = tonumber(Auction.CooldownLeft(d, now)) or 0
		if rest > 0 then
			manual.text = string.format("%s goes up in %d min", item.name, math.ceil(rest / 60))
			return
		end
		local fee = tonumber(Auction.ListFee(g)) or 0
		if (tonumber(d.gems) or 0) < fee then
			manual.text = string.format("%s needs %s gems for the listing fee", item.name, shortNumber(fee))
			return
		end
		sell.nextAt, sell.triedAt = os.clock() + 2, os.clock()
		if item.kind == "stack" then
			item.before = tonumber(Pets.Eggs(d, item.id)) or 0
		end
		local reply = ask("list", { k = item.kind, id = item.id, n = item.count }, { p = item.price, h = item.hours, b = item.buy })
		if reply.ok then
			item.sentAt = os.clock()
			manual.text = "putting up " .. item.name
			return
		end
		local reason = replyText(reply)
		local lower = string.lower(reason)
		if string.find(lower, "full", 1, true) then
			sell.nextAt = os.clock() + 1
			sell.full = true
			manual.text = "the Auction House is full, waiting for a space for " .. item.name
		elseif string.find(lower, "one thing at a time", 1, true) or string.find(lower, "wait a moment", 1, true) then
			sell.nextAt = os.clock() + 1
		else
			item.fails = (item.fails or 0) + 1
			sell.nextAt = os.clock() + 8
			manual.text = "couldn't put up " .. item.name .. " yet: " .. reason
			if item.fails >= 5 then
				drop(item, reason)
			end
		end
	end

	STATE.manualSellText = function()
		local lines = {}
		if manual.text ~= "" and #manual.queue > 0 then
			table.insert(lines, (string.gsub(manual.text, "^%l", string.upper)))
		end
		for index, item in ipairs(manual.queue) do
			table.insert(lines, string.format("%d. %s from %s%s", index, item.name, shortNumber(item.price), item.buy and " · Buy Now " .. shortNumber(item.buy) or ""))
		end
		if #lines == 0 then
			table.insert(lines, "Nothing in your queue")
		end
		if manual.lastText then
			table.insert(lines, "Last: " .. manual.lastText)
		end
		return table.concat(lines, "\n")
	end

	STATE.stepSell = function()
		-- Your own picks keep it going with Auto Sell off, until they're paid out.
		if STATE.autoSell ~= true and #manual.queue == 0 and not manual.up then
			return
		end
		local d = data()
		local Auction = gameModule(Shared, "Auction")
		local Mail = gameModule(Shared, "Mail")
		if not d or not Auction or not Mail or type(d.gear) ~= "table" then
			return
		end
		if Auction.Enabled == false or not Auction.LevelOk(d, false) then
			sell.text = Auction.Enabled == false and "the Auction House is closed" or ("opens at level " .. tostring(Auction.MinLevel))
			return
		end
		if STATE.autoAuction ~= true and os.clock() >= auction.mailAt then
			auction.mailAt = os.clock() + 5
			claimMail(Mail)
		end
		local spares = {}
		if STATE.autoSell == true then
			spares = sell.spares(d, Auction)
			if #manual.queue == 0 then
				sell.learn(spares, Auction)
			end
		end
		-- The game can still hand it back (fee too) until it's in the public list,
		-- even when it already says "open". ix = 1 means it's in the list.
		local now, up, open = serverNow(), 0, false
		for _, entry in pairs(type(d.ah) == "table" and type(d.ah.out) == "table" and d.ah.out or {}) do
			up += 1
			if type(entry) == "table" then
				local okName, name = pcall(Auction.Name, entry.g)
				sell.upName = okName and tostring(name) or sell.upName
				sell.upUntil = tonumber(entry.exp) or sell.upUntil
				open = open or (entry.st == "open" and (entry.ix == 1 or now - (tonumber(entry.at) or now) > 600))
			end
		end
		if up >= (tonumber(Auction.Slots(d)) or 1) then
			sell.text = string.format(open and "%s is up for sale, %d more to sell" or "putting up %s, %d to sell", sell.upName or "a piece", #spares)
			local first = manual.queue[1]
			if first and first.sentAt then
				if open then
					listed(first, now)
				else
					first.sentAt, first.seen = os.clock(), true
					manual.text = "putting up " .. first.name
				end
			elseif first then
				manual.text = string.format("%s is up right now, %s goes next", sell.upName or "a piece", first.name)
			end
			-- Asking for your own auctions is what makes a finished one pay out.
			if now > (sell.upUntil or 0) and os.clock() >= sell.mineAt then
				sell.mineAt = os.clock() + 15
				ask("mine")
			end
			return
		end
		if #manual.queue > 0 then
			sell.text = "your own picks go first"
			manual.step(d, Auction, now)
			return
		end
		-- Your last pick is sold or back: nothing left to wait for.
		if manual.up and now > (sell.upUntil or 0) + 120 then
			manual.up = nil
		end
		if STATE.autoSell ~= true then
			if manual.up and os.clock() >= sell.mineAt then
				sell.mineAt = os.clock() + 15
				ask("mine")
			end
			return
		end
		if #spares == 0 then
			sell.text = "no spare Mythic+ gear to sell"
			return
		end
		local rest = tonumber(Auction.CooldownLeft(d, now)) or 0
		if rest > 0 then
			sell.text = string.format("next sale in %d min (%d to sell)", math.ceil(rest / 60), #spares)
			return
		end
		-- The game does one auction thing at a time, so a bid goes first.
		if os.clock() < sell.nextAt or (auction.fighting and os.clock() - (sell.triedAt or 0) < 12) then
			return
		end
		sell.full = nil
		local pick, pickValue, waiting
		for _, item in ipairs(spares) do
			local value, count = sell.value(item)
			local fee = tonumber(Auction.ListFee(item.g)) or math.huge
			if not value then
				waiting = count
			elseif value * 0.85 >= fee * 4 and (tonumber(d.gems) or 0) >= fee and (not pick or value > pickValue) then
				pick, pickValue = item, value
			end
		end
		if not pick then
			sell.text = waiting and string.format("checking what your %d spares sell for (%d/8 sales seen)", #spares, waiting) or "your spares aren't worth the listing fee"
			return
		end
		local price = math.max(1, math.floor(pickValue * 0.85 * (sell.cuts[pick.key] or 1)))
		local okName, name = pcall(Auction.Name, pick.g)
		name = okName and tostring(name) or "gear"
		sell.nextAt, sell.triedAt = os.clock() + 20, os.clock()
		local reply = ask("list", { k = "gear", id = pick.id, n = 1 }, { p = price, h = 0.25 })
		if reply.ok then
			sell.upName, sell.upUntil = name, now + 900
			sell.spareAt = nil
			sell.text = string.format("putting up %s", name)
			noteActivity(string.format("Auction: put up %s from %s gems (they go for about %s)", name, shortNumber(price), shortNumber(pickValue)))
		else
			-- A refused piece comes back to the bag under a new id.
			sell.spareAt = nil
			local why = replyText(reply)
			local lower = string.lower(why)
			if string.find(lower, "full", 1, true) then
				-- Only so many auctions fit in the whole game. Spaces open every few
				-- seconds and go to whoever asks first.
				sell.nextAt = os.clock() + 1
				sell.full = true
				sell.text = string.format("the Auction House is full, waiting for a space for %s", name)
			elseif string.find(lower, "one thing at a time", 1, true) or string.find(lower, "wait a moment", 1, true) then
				sell.nextAt = os.clock() + 1
			else
				sell.nextAt = os.clock() + 90
				sell.text = "couldn't put up " .. name .. ": " .. why
			end
			sell.tries = (sell.tries or 0) + 1
		end
	end

	STATE.sellText = function()
		if STATE.autoSell ~= true then
			return "Off"
		end
		return string.format("%s\nSold %d for %s gems%s", sell.text ~= "" and sell.text or "Looking...", sell.sold, shortNumber(sell.earned), sell.lastText ~= "" and ("\nLast: " .. sell.lastText) or "")
	end

	STATE.auctionText = function()
		if STATE.autoAuction ~= true then
			return "Off"
		end
		return string.format("%s\nWon %d for %s gems · %d bids · passed on %d too dear · %s%s", auction.text ~= "" and auction.text or "Looking...", auction.won, shortNumber(auction.spent), auction.bids, auction.passed or 0, PRICE_CAPS[STATE.auctionMax] and ("max " .. STATE.auctionMax .. " per item") or "smart limit", auction.lastText ~= "" and ("\nLast: " .. auction.lastText) or "")
	end
end


-- Codes ---------------------------------------------------------------------------

STATE.redeemCode = function(code)
	code = string.gsub(tostring(code or ""), "^%s+", "")
	code = string.gsub(code, "%s+$", "")
	if code == "" then
		return false, "Type a code first"
	end
	for _ = 1, 4 do
		local reply = invoke("Code", code)
		if type(reply) == "table" and reply.ok then
			noteActivity("Redeemed code " .. code)
			return true, "Redeemed " .. code
		end
		local msg = replyText(reply)
		if not string.find(string.lower(msg), "slow down", 1, true) then
			return false, msg
		end
		task.wait(2.2)
	end
	return false, "The game says slow down, try again in a moment"
end

-- Every code known to work (checked in the game 2026-12-16). Some need a player
-- level, so one that's refused for another reason is tried again later.
STATE.knownCodes = { "CONTRACTQUEEN", "310KCCU", "200KCCU", "150KCCU", "100KCCU", "50KCCU" }
STATE.codeState = { nextAt = 0, done = {}, redeemed = 0, text = "" }
STATE.stepCodes = function()
	local codes = STATE.codeState
	if STATE.autoCodes ~= true or os.clock() < codes.nextAt then
		return
	end
	codes.nextAt = os.clock() + 900
	local waiting = 0
	for _, code in ipairs(STATE.knownCodes) do
		if not running() or STATE.autoCodes ~= true then
			return
		end
		if not codes.done[code] then
			local ok, why = STATE.redeemCode(code)
			local text = string.lower(tostring(why))
			if ok then
				codes.done[code] = true
				codes.redeemed += 1
				notify("Code redeemed", code)
			elseif string.find(text, "already", 1, true) or string.find(text, "exist", 1, true) or string.find(text, "expired", 1, true) then
				codes.done[code] = true
			else
				waiting += 1
				codes.text = code .. ": " .. tostring(why)
			end
			task.wait(1.5)
		end
	end
	if waiting == 0 then
		codes.text = "every known code is used"
		codes.nextAt = math.huge
	end
end

-- Player helpers.
-- The game sends you to a new server after about 18 minutes with no input
-- ("YOU ARE AFK: REJOINING..."). Only real input resets its clock, so Anti AFK
-- also nudges the mouse by a pixel or two, which counts.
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
		Author = "Anime Pixel Legends",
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
				return
			end
			local okPause, pauseCode = pcall(function()
				return Enum.KeyCode[STATE.pauseKey or ""]
			end)
			if okPause and input.KeyCode == pauseCode then
				STATE.hubPaused = not STATE.hubPaused
				notify(STATE.hubPaused and "Paused" or "Running again", STATE.hubPaused and "Farms are paused. A fight that's already going still finishes." or "Farms are back on")
			end
		end))
		pcall(function()
			trackConnection(game:GetService("NetworkClient").ChildRemoved:Connect(function()
				if running() and STATE.postWebhook then
					STATE.postWebhook("Disconnected from Anime Pixel Legends.")
				end
			end))
		end)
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
		elseif key == "autoClaim" and on then
			task.spawn(STATE.claimNow)
		elseif key == "autoTeam" and on then
			task.spawn(STATE.setBestTeam)
		elseif (key == "autoArena" or key == "autoArenaShop") and STATE.arena then
			STATE.arena.nextAt = 0
		elseif key == "autoDungeon" and STATE.dungeon then
			STATE.dungeon.nextAt = 0
		elseif key == "autoWaveReset" then
			battle.nextAt = 0
		elseif key == "autoSellPets" then
			pets.nextAt = 0
		elseif key == "autoGuildDonate" then
			guild.nextAt = 0
		elseif key == "modeSwap" then
			STATE.modePriority = on and "Take turns" or "Custom"
			modes.nextAt = 0
			if STATE.refreshPriority then
				STATE.refreshPriority()
			end
		elseif key == "webhookAlerts" and on then
			local env = typeof(getgenv) == "function" and getgenv() or {}
			if type(env.request) ~= "function" and type(env.http_request) ~= "function" then
				notify("Webhook", "This executor can't send a Discord message")
			elseif string.sub(tostring(STATE.webhookUrl or ""), 1, 33) ~= "https://discord.com/api/webhooks/" and string.sub(tostring(STATE.webhookUrl or ""), 1, 36) ~= "https://discordapp.com/api/webhooks/" then
				notify("Webhook", "Paste a Discord webhook link first")
			end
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
	local heroTab = Window:Tab({ Title = "Heroes", Icon = "users" })
	local summonTab = Window:Tab({ Title = "Summon", Icon = "sparkles" })
	local battleTab = Window:Tab({ Title = "Battle", Icon = "swords" })
	local priorityTab = Window:Tab({ Title = "Priority", Icon = "list" })
	local gearTab = Window:Tab({ Title = "Gear", Icon = "shield" })
	local extrasTab = Window:Tab({ Title = "More", Icon = "package" })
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
				confirm("Use the recommended settings?", "Turns on every feature: best team (tank + healer), scrolls, grade ups, awakening, training your next best hero, free + gem summons (keeps " .. tostring(STATE.keepGems) .. " gems), max speed, auto claim, story, raids, boss rush, pets, crests, ramen, tavern, guild boss and guild shop. Your look settings stay as they are.", function()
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
	button(homeTab, "Claim Now", "Daily gift, missions, achievements, Index rewards and offline rewards", "gift", function()
		task.spawn(function()
			local count = STATE.claimNow()
			notify(count > 0 and ("Claimed " .. count) or "Nothing ready", "")
		end)
	end)
	button(homeTab, "Set Best Team Now", "Picks your 4 strongest heroes (team bonuses count)", "users", function()
		task.spawn(function()
			notify("Best team", tostring(STATE.setBestTeam()))
		end)
	end)
	local activityInfo = card(homeTab, "Activity", "Waiting for the next thing the hub does.", "list")

	local heroInfo
	do
		local teamBox = section(heroTab, "Team", "users")
		toggle(teamBox, "Auto Best Team", "autoTeam", "Picks the four with the highest real power. Gear, passives and team-ups count. A favourite only wins a tie. The Heroes box says why")
		choice(teamBox, "Team Style", "Healer + Tank: 1 tank, 2 damage, 1 healer. Tank + 3 Damage: no healer, hits harder. Max Power: your strongest 4 with gear on", TEAM_STYLE_OPTIONS, function()
			return STATE.teamStyle
		end, function(option)
			STATE.teamStyle = option
			team.nextAt = 0
		end)
		heroInfo = info(teamBox, "Your Team", "Loading...")

		local growBox = section(heroTab, "Level Up", "trending-up")
		toggle(growBox, "Auto Use XP Scrolls", "autoLevel", "Levels the lowest hero in your team, big scrolls first")
		toggle(growBox, "Auto Grade Up", "autoGrade", "Uses duplicate heroes to grade them up (+1 to +5)")
		toggle(growBox, "Auto Awaken", "autoAwaken", "Awakens team heroes at level 60 when you have the gems")
		toggle(growBox, "Train Next Best Hero", "autoTrain", "Once your team is maxed, levels the next hero your best team needs")

		local powerBox = section(heroTab, "Bond & Skill Tree", "heart")
		toggle(powerBox, "Auto Bond Focus", "autoBond", "Bond XP goes to the team hero closest to its next bond level: gems, eggs and +HP/ATK come faster")
		toggle(powerBox, "Auto Skill Tree", "autoSkillTree", "Spends free skill points on your heroes (team first)")
		choice(powerBox, "Skill Tree Path", "Auto: path 1 (the main stat path) first, then path 2", { "Auto", "Path 1", "Path 2", "Path 3" }, function()
			return STATE.skillPath
		end, function(option)
			STATE.skillPath = option
			STATE.power.nextAt = 0
		end)
		STATE.powerInfo = info(powerBox, "Bond & Skill Tree", "Loading...")
	end

	local summonInfo
	do
		local summonBox = section(summonTab, "Summon", "sparkles")
		summonInfo = info(summonBox, "Summons", "Loading...")
		toggle(summonBox, "Auto Free Summon", "autoFreeSummon", "Uses the free x10 summon every day")
		toggle(summonBox, "Auto Summon With Gems", "autoSummon", "Keeps summoning while you have more gems than Keep Gems")
		toggle(summonBox, "Stop On Mythic+", "stopOnMythic", "Stops gem summons when you pull a Mythic or Secret")
		toggle(summonBox, "Stop On New Fighter", "stopOnNew", "Stops gem summons when a fighter you didn't own shows up")
		choice(summonBox, "Summon Tier", "Game uses whatever tier the summon screen is on. Gold and Diamond cost more gems per pull", CHOICES.SummonTier.options, function()
			return STATE.summonTier
		end, function(option)
			STATE.summonTier = option
			summon.nextAt = 0
		end)
		if type(summonBox) == "table" and type(summonBox.Input) == "function" then
			elevate()
			pcall(function()
				summonBox:Input({
					Title = "Wishlist",
					Desc = "Comma-separated names. Gem summons stop when one of these is pulled",
					Placeholder = "Soul King, moonfang",
					Value = STATE.summonWish or "",
					Callback = function(text)
						STATE.summonWish = tostring(text or "")
						saveConfig()
					end,
				})
			end)
		end
		choice(summonBox, "Summon Banner", "Auto (best): saves your Mythic pity for the hero that helps your team most", BANNER_OPTIONS, function()
			return STATE.summonBanner
		end, function(option)
			STATE.summonBanner = option
			bannerPick.at = -math.huge
		end)
		choice(summonBox, "Summon Size", "x50 needs enough gems for 50 pulls. With Banner on Auto it goes smaller just before the Mythic pity, so the Mythic lands on the hero it saves for", SUMMON_OPTIONS, function()
			return STATE.summonCount
		end, function(option)
			STATE.summonCount = option
		end)
		choice(summonBox, "Keep Gems", "Gems the hub never spends on summons, upgrades or auctions", KEEP_OPTIONS, function()
			return STATE.keepGems
		end, function(option)
			STATE.keepGems = option
		end)
		button(summonBox, "Summon x10 Now", "One x10 summon with gems", "star", function()
			task.spawn(function()
				local ok, why = STATE.summonNow(10)
				notify(ok and "Summoned" or "Summon failed", ok and tostring(summon.lastText) or tostring(why))
			end)
		end)

		local mythicBox = section(summonTab, "Mythic Tokens", "gem")
		toggle(mythicBox, "Auto Craft Mythic Hero", "autoCraftMythic", "With 10 Mythic tokens, crafts the Mythic that's strongest for your team")
	end

	local battleInfo
	local modesInfo
	do
		modesInfo = info(battleTab, "Status", "Loading...")

		local battleBox = section(battleTab, "Waves", "zap")
		toggle(battleBox, "Keep Game AUTO On", "autoBattle", "Your heroes use their specials by themselves")
		toggle(battleBox, "Max Battle Speed", "maxSpeed", "Fastest speed you have unlocked")
		toggle(battleBox, "Auto Revive Tokens", "autoRevive", "If your team falls in a raid, boss or story fight, uses a saved revive token. Never on plain waves, never Robux")
		choice(battleBox, "Focus Fire", "Every hero hits the same enemy. Lowest HP finishes enemies off fast", { "Off", "Lowest HP", "Boss First" }, function()
			return STATE.targetMode
		end, function(option)
			STATE.targetMode = option
		end)
		toggle(battleBox, "Infinite Wave Reset", "autoWaveReset", "After a wave above your best, Infinite starts again at wave 1. A number at or below your best is left off, so the run can climb")
		if type(battleBox) == "table" and type(battleBox.Input) == "function" then
			elevate()
			pcall(function()
				battleBox:Input({
					Title = "Reset After Wave",
					Desc = "Only restarts Infinite when this is above your best wave",
					Placeholder = "100",
					Value = STATE.waveResetAt or "100",
					Callback = function(text)
						local value = tostring(text or "")
						if value ~= "" then
							STATE.waveResetAt = value
							battle.nextAt = 0
							saveConfig()
						end
					end,
				})
			end)
		end
		battleInfo = info(battleBox, "Waves", "Loading...")

		local storyBox = section(battleTab, "Story", "book-open")
		toggle(storyBox, "Auto Story", "autoStory", "Plays the next stage. After 2 losses it farms waves for 15 min to get stronger")
		toggle(storyBox, "Replay For 3 Stars", "autoStars", "Replays beaten stages under 3 stars for gems (needs Auto Story)")

		local raidBox = section(battleTab, "Raids", "skull")
		toggle(raidBox, "Auto Raid", "autoRaid", "Solo raids for awakening medals and gear. Waits 20 min after a loss")
		choice(raidBox, "Raid Boss", "Rotate takes turns", RAID_BOSS_OPTIONS, function()
			return STATE.raidBoss
		end, function(option)
			STATE.raidBoss = option
		end)
		choice(raidBox, "Raid Difficulty", "Auto (best): the hardest one your team clearly beats", RAID_DIFF_OPTIONS, function()
			return STATE.raidDiff
		end, function(option)
			STATE.raidDiff = option
		end)
		choice(raidBox, "Krampus Raids (Christmas)", "Always wins the daily Krampus quest first. Rotate: every 4th raid. Each win also pays Frost Shards", { "Off", "Daily Quest", "Rotate", "Always" }, function()
			return STATE.krampusRaids
		end, function(option)
			STATE.krampusRaids = option
		end)

		local rushBox = section(battleTab, "Boss Rush", "flame")
		toggle(rushBox, "Auto Boss Rush", "autoRush", "Runs it every hour once your team is strong enough")

		local elemBox = section(battleTab, "Element Rush", "droplets")
		toggle(elemBox, "Auto Element Rush", "autoElemRush", "Fights each element boss with your best heroes of that element, then puts your team back")
		if ElemRush and type(ElemRush.List) == "table" and type(elemBox) == "table" and type(elemBox.Dropdown) == "function" then
			local labels, keyOf, picked = {}, {}, {}
			local wanted = STATE.elemWanted() or {}
			for _, bossKey in ipairs(ElemRush.List) do
				local label = STATE.elemLabel(bossKey)
				labels[#labels + 1] = label
				keyOf[label] = bossKey
				if wanted[bossKey] then
					picked[#picked + 1] = label
				end
			end
			elevate()
			local ok, element = pcall(function()
				return elemBox:Dropdown({
					Title = "Bosses To Fight",
					Desc = "Only fights the ones you pick, and only spends keys on them. Pick none to fight all 5",
					Values = labels,
					Value = picked,
					Multi = true,
					AllowNone = true,
					Callback = function(list)
						local chosen, keys = {}, {}
						for _, value in ipairs(type(list) == "table" and list or {}) do
							local label = type(value) == "table" and (value.Title or value.Name) or value
							if keyOf[label] then
								chosen[keyOf[label]] = true
							end
						end
						for _, bossKey in ipairs(ElemRush.List) do
							if chosen[bossKey] then
								keys[#keys + 1] = bossKey
							end
						end
						local text = table.concat(keys, ",")
						if text == STATE.elemBosses then
							return
						end
						elevate()
						STATE.elemBosses = text
						-- Look again right away, not in 2 minutes.
						modes.erPauseUntil = 0
						saveConfig()
					end,
				})
			end)
			if ok then
				STATE.elemDropdown = element
			else
				warn("[Zinoos hub] Bosses To Fight failed: " .. tostring(element))
			end
		end
		toggle(elemBox, "Use Elemental Keys", "elemUseKeys", "One more fight after the 3 daily wins, only when your team is well ahead")

		local bossBox = section(battleTab, "Bosses", "crown")
		toggle(bossBox, "Auto World Boss", "autoWorldBoss", "Joins every World Boss (every 6 hours) and keeps hitting for bigger loot")
		toggle(bossBox, "Auto Guild Boss", "autoGuildBoss", "Uses your 3 free guild boss fights a day. Never buys more")
		toggle(bossBox, "Auto Secret Boss", "autoSecretBoss", "Fights the rare Secret Boss only when your team clearly wins")

		local arenaBox = section(battleTab, "Arena", "trophy")
		toggle(arenaBox, "Auto Arena", "autoArena", "Uses your arena tickets on the season ladder. Picks a clearly weaker opponent that pays the most points, else the weakest one")
		toggle(arenaBox, "Auto Arena Shop", "autoArenaShop", "Spends arena tokens on the best items, mythic token first. Never gems or Robux")

		local dungeonBox = section(battleTab, "Dungeon", "castle")
		toggle(dungeonBox, "Auto Dungeon", "autoDungeon", "Plays a solo dungeon. Picks the strongest fighter and weapon, lands every timing hit, and takes the chest after each floor. Chests pay more on later floors. The game is not paying dungeon loot out yet")
	end

	do
		STATE.modeSwap = STATE.modesTakeTurns() == true
		local priorityBox = section(priorityTab, "Run order", "list")
		local priorityInfo = info(priorityBox, "What runs first", "Loading...")
		STATE.refreshPriority = function()
			setInfo(priorityInfo, STATE.priorityLine())
		end
		toggle(priorityBox, "Story and raids take turns", "modeSwap", "On: a raid, then story, then a raid. Off: the numbered list is the order. Moving a mode turns this off")
		for _, name in ipairs({ "World Boss", "Guild Boss", "Boss Rush", "Element Rush", "Raid", "Story", "Arena", "Dungeon" }) do
			button(priorityBox, name .. " up", "Move it ahead of the one above it", "arrow-up", function()
				STATE.moveMode(name, -1)
			end)
			button(priorityBox, name .. " down", "Move it behind the one below it", "arrow-down", function()
				STATE.moveMode(name, 1)
			end)
		end
		button(priorityBox, "Reset order", "Bosses, then Raid, then Story. Story and raids take turns again", "rotate-ccw", function()
			STATE.modeOrder = "World Boss,Guild Boss,Boss Rush,Element Rush,Raid,Story,Arena,Dungeon"
			STATE.modePriority = "Take turns"
			STATE.modeSwap = true
			modes.nextAt = 0
			local element = STATE.toggleControls and STATE.toggleControls.modeSwap
			if type(element) == "table" then
				pcall(element.Set, element, true, false)
			end
			saveConfig()
			STATE.refreshPriority()
		end)
		STATE.refreshPriority()
	end

	local gearInfo
	do
		gearInfo = info(gearTab, "Status", "Loading...")

		local gearBox = section(gearTab, "Equip & Upgrade", "sword")
		toggle(gearBox, "Auto Equip Best Gear", "autoGear", "Best gear for each role: HP and Defense on tanks, damage stats on damage heroes, Energy and Speed on healers")
		toggle(gearBox, "Auto Upgrade Worn Gear", "autoUpgradeGear", "Upgrades worn gear, lowest first. Costs gems (keeps Keep Gems)")
		toggle(gearBox, "Auto Limit Break Worn Gear", "autoLimitBreak", "Takes worn gear past +5 with spare copies. Free")
		toggle(gearBox, "Auto Reforge Worn Gear", "autoReforge", "Rerolls worn gear stats with ore and only keeps better rolls")
		toggle(gearBox, "Auto Craft Legendary Gear", "autoCraft", "Crafts a Legendary when a story map has 150 fragments")

		local bagBox = section(gearTab, "Clean Up Bag", "trash-2")
		info(bagBox, "Always Safe", "Gear that's worn, locked or upgraded is never salvaged")
		choice(bagBox, "Salvage Gear Below Grade", "Epic and Legendary gear under this grade turns into ore as it drops. Keeps anything that makes your team stronger", CHOICES.JunkGrade.options, function()
			return STATE.junkGrade or "Off"
		end, function(option)
			STATE.junkGrade = option
		end)
		toggle(bagBox, "Auto Salvage Commons", "autoSalvage", "Commons turn into ore once your bag passes 60")
		toggle(bagBox, "Salvage Epics When Bag Is Full", "autoSalvageEpic", "At 90 in the bag, Epics turn into ore until it's back to 75")
		toggle(bagBox, "Salvage Spare Legendaries When Bag Is Full", "autoSalvageLegendary", "Still full? Spare Legendary copies turn into ore. Keeps 2 of each and your Limit Break copies")

		local auctionBox = section(gearTab, "Auction House", "gavel")
		STATE.auctionInfo = info(auctionBox, "Auctions", "Off")
		toggle(auctionBox, "Auto Auction", "autoAuction", "Bids gems on gear that makes your team stronger, at a fair price. Needs level 50")
		choice(auctionBox, "Max Per Item", "Most gems for one piece. Auto (best) pays more for bigger upgrades", CHOICES.AuctionMax.options, function()
			return STATE.auctionMax
		end, function(option)
			STATE.auctionMax = option
		end)
		STATE.sellInfo = info(auctionBox, "Selling", "Off")
		toggle(auctionBox, "Auto Sell Spare Gear", "autoSell", "Sells Mythic+ gear your team can't use. Sold gear is gone for good. Needs level 50")

		local priceBox = section(gearTab, "Sell At Your Price", "tag")
		STATE.manualInfo = info(priceBox, "Your Queue", "Nothing in your queue")
		local form = { hours = "15 min", find = "" }
		-- A search box, not a dropdown: the menu library lays out the whole window
		-- for every dropdown entry (about 0.1 s each), which froze big bags.
		local itemsInfo = info(priceBox, "Your Items", "Loading...")
		local function lower(text)
			return string.lower(tostring(text or ""))
		end
		-- Picks from what was typed: a number from the list, or part of a name.
		local function pickFrom(text, names)
			text = string.gsub(tostring(text or ""), "^%s*(.-)%s*$", "%1")
			if text == "" then
				return nil, names
			end
			local number = tonumber(text)
			if number and names[number] then
				return names[number], { names[number] }
			end
			-- Words that start with what was typed win: "key" is the key, not Monkey King.
			local starts, inside, exact = {}, {}, nil
			local want = lower(text)
			for _, name in ipairs(names) do
				local low = lower(name)
				if low == want then
					exact = name
				end
				if string.sub(low, 1, #want) == want or string.find(low, "[^%w]" .. string.gsub(want, "%W", "%%%0")) then
					table.insert(starts, name)
				elseif string.find(low, want, 1, true) then
					table.insert(inside, name)
				end
			end
			local matches = #starts > 0 and starts or inside
			return exact or (#matches == 1 and matches[1] or nil), matches
		end
		local function listText(names, matches)
			local lines = {}
			local picked = form.pick and form.pick.label
			table.insert(lines, picked and ("Picked: " .. picked) or (#names == 0 and "Nothing you can sell right now" or "Type a name or a number in Item to pick one"))
			local shown = 0
			for _, name in ipairs(matches) do
				if shown >= 12 then
					table.insert(lines, string.format("...and %d more, type more of the name", #matches - shown))
					break
				end
				table.insert(lines, string.format("%d. %s", table.find(names, name) or 0, name))
				shown += 1
			end
			if #matches == 0 and #names > 0 then
				table.insert(lines, "Nothing matches \"" .. form.find .. "\"")
			end
			return table.concat(lines, "\n")
		end
		-- Cheap: only the text changes. The picked item stays the same copy even
		-- when the list moves around.
		STATE.refreshSellItems = function(repick)
			local names = STATE.manualSell.options()
			local labels = STATE.manualSell.labels
			local wanted, matches = pickFrom(form.find, names)
			if repick then
				form.pick = wanted and labels[wanted] or nil
			elseif form.pick then
				local still
				for _, item in pairs(labels) do
					if item.id == form.pick.id and item.kind == form.pick.kind then
						still = item
						break
					end
				end
				form.pick = still
			end
			setInfo(itemsInfo, listText(names, matches))
		end
		if type(priceBox) == "table" and type(priceBox.Input) == "function" then
			elevate()
			pcall(function()
				priceBox:Input({
					Title = "Item",
					Desc = "Type part of the name (katana, monkey, key) or its number from the list. Take gear off and unlock it first",
					Placeholder = "Name or number",
					Callback = function(text)
						form.find = tostring(text or "")
						STATE.refreshSellItems(true)
					end,
				})
			end)
			for _, field in ipairs({
				{ "price", "Starting Price", "Bids start here. 250000 and 250K both work", "Gems" },
				{ "buy", "Buy Now Price", "Optional. Someone can pay this to get it straight away", "Leave empty for none" },
				{ "count", "How Many", "Only for eggs, keys, tokens and other things you have more of", "1" },
			}) do
				pcall(function()
					priceBox:Input({
						Title = field[2],
						Desc = field[3],
						Placeholder = field[4],
						Callback = function(text)
							form[field[1]] = tostring(text or "")
						end,
					})
				end)
			end
		end
		choice(priceBox, "Auction Length", "How long people can bid", { "15 min", "30 min", "1 hour", "2 hours" }, function()
			return form.hours
		end, function(option)
			form.hours = option
		end)
		button(priceBox, "Put It Up", "The game takes a listing fee you don't get back, and 10% when it sells. 1 auction at a time, the rest wait in your queue", "gavel", function()
			local ok, why = STATE.manualSell.add(form.pick, form.price, form.buy, form.count, form.hours)
			notify(ok and "Added to your queue" or "Can't put that up", tostring(why))
			if ok then
				form.pick = nil
			end
			STATE.refreshSellItems()
		end)
		button(priceBox, "Clear Queue", "Takes everything out that isn't up yet", "trash-2", function()
			local gone = STATE.manualSell.clear()
			notify("Queue cleared", gone .. (gone == 1 and " item" or " items") .. " taken out")
			STATE.refreshSellItems()
		end)
	end

	local extrasInfo
	do
		extrasInfo = info(extrasTab, "Status", "Loading...")

		local petBox = section(extrasTab, "Pets", "paw-print")
		toggle(petBox, "Auto Hatch Eggs", "autoHatch", "Hatches pet and beast eggs, 10 at a time")
		toggle(petBox, "Auto Fuse Pet Copies", "autoFusePets", "Fuses copies for stars. Never locked or skinned pets")
		toggle(petBox, "Auto Pet Skins", "autoPetSkins", "Opens capsule tokens and keeps your best skin on your active pet")
		toggle(petBox, "Sell Extra Pets", "autoSellPets", "Sells copies past the number you keep. Never sells a shiny, locked, equipped or skinned pet")
		if type(petBox) == "table" and type(petBox.Input) == "function" then
			elevate()
			pcall(function()
				petBox:Input({
					Title = "Pets To Keep",
					Desc = "How many of each pet to keep. The weakest extras are sold",
					Placeholder = "2",
					Value = STATE.petKeep or "2",
					Callback = function(text)
						local value = tostring(text or "")
						if value ~= "" then
							STATE.petKeep = value
							pets.nextAt = 0
							saveConfig()
						end
					end,
				})
			end)
		end

		local crestBox = section(extrasTab, "Crests & Ramen", "shield")
		toggle(crestBox, "Auto Roll Crests", "autoCrest", "Spends crest tokens. Only keeps a crest of higher rarity")
		toggle(crestBox, "Auto Cook + Eat", "autoRamen", "Keeps the best ramen buff on")

		local tavernBox = section(extrasTab, "Guild & Tavern", "beer")
		toggle(tavernBox, "Auto Guild Check-in", "autoGuild", "Check-in, chest, quests and milestones (needs a guild)")
		toggle(tavernBox, "Auto Tavern Quests", "autoTavern", "Sends benched heroes on tavern quests (needs a guild)")
		toggle(tavernBox, "Auto Open Guild Bags", "autoGuildBags", "Opens guild loot bags while your gear bag has room")
		toggle(tavernBox, "Auto Guild Shop", "autoGuildShop", "Spends guild tokens on the best items. Never gems or Robux")
		toggle(tavernBox, "Guild Donate", "autoGuildDonate", "Puts spare gems in the guild chest. Never spends the reserve, never Robux")
		if type(tavernBox) == "table" and type(tavernBox.Input) == "function" then
			elevate()
			pcall(function()
				tavernBox:Input({
					Title = "Gem Reserve",
					Desc = "Gems left untouched. 10000 and 10K both work",
					Placeholder = "10000",
					Value = STATE.guildReserve or "10000",
					Callback = function(text)
						local value = tostring(text or "")
						if value ~= "" then
							STATE.guildReserve = value
							guild.nextAt = 0
							saveConfig()
						end
					end,
				})
			end)
		end
	end

	do
		local claimBox = section(rewardTab, "Free Rewards", "gift")
		toggle(claimBox, "Auto Claim", "autoClaim", "Daily gift, missions, achievements, Index, offline rewards and World Boss bags")
		toggle(claimBox, "Auto Christmas Quests", "autoPixelmas", "Claims the Pixelmas daily quests for Frost Shards")
		toggle(claimBox, "Buy Mythic Tokens With Shards", "pixelmasTokens", "Spends Frost Shards on Mythic Tokens (800 each, up to 10). Shards only work during the event")
		STATE.pixelmasInfo = info(claimBox, "Christmas Event", "Loading...")

		local codeBox = section(rewardTab, "Codes", "ticket")
		toggle(codeBox, "Auto Redeem Codes", "autoCodes", "Redeems every working code. Ones that need a higher level are retried every 15 min")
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
		toggle(clientBox, "Anti AFK", "antiAfk", "Stops Roblox and the game kicking you for being AFK")
		choice(clientBox, "Pause All Key", "Pauses every farm. A fight that's already going still finishes", CHOICES.PauseKey.options, function()
			return STATE.pauseKey
		end, function(option)
			STATE.pauseKey = option
		end)
		toggle(clientBox, "Auto Reconnect on Kick", "autoReconnect")
		toggle(clientBox, "Hide Roblox Pause Popup", "noPausePopup")
		toggle(clientBox, "Potato Mode", "fpsBoost", "Lowest graphics for a smoother game. Turn off to get it all back")
		toggle(clientBox, "AFK Black Screen", "disable3d", "Black screen with your stats while you AFK, so your PC runs cool")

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
			local shareTag = "ZINOOS-AnimePixelLegends:"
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
		toggle(communityBox, "Discord Alerts", "webhookAlerts", "Posts rare pulls and disconnects to your own Discord webhook")
		if type(communityBox) == "table" and type(communityBox.Input) == "function" then
			elevate()
			pcall(function()
				communityBox:Input({
					Title = "Webhook Link",
					Desc = "A discord.com webhook. The link stays on this account and is not shown in the status",
					Placeholder = "https://discord.com/api/webhooks/...",
					Value = STATE.webhookUrl or "",
					Callback = function(text)
						STATE.webhookUrl = tostring(text or "")
						saveConfig()
					end,
				})
			end)
		end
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
		local d = data()
		if not d then
			setInfo(overview, "Waiting for your save to load...\nSession " .. clock)
			return
		end
		local scrolls = type(d.scrolls) == "table" and d.scrolls or {}
		local power = teamPower(d, d.team or {})
		local ownedCount = 0
		for _ in pairs(d.owned) do
			ownedCount += 1
		end
		setInfo(overview, string.format(
			"%s gems  ·  Level %s  ·  Best wave %s\nTeam power %s  ·  %d heroes\nXP scrolls: %s big · %s mid · %s small\nRunning for %s",
			shortNumber(d.gems or 0),
			tostring(d.level or "?"),
			tostring(d.best or 0),
			shortNumber(power),
			ownedCount,
			shortNumber(tonumber(scrolls.l) or 0),
			shortNumber(tonumber(scrolls.m) or 0),
			shortNumber(tonumber(scrolls.s) or 0),
			clock
		))
		local lines = {}
		do
			-- Only what actually happened this session, so it stays short.
			local parts = {}
			for _, part in ipairs({
				{ stats.summons, "summons" }, { stats.newHeroes, "new heroes" }, { stats.levels, "levels gained" }, { stats.grades, "grade ups" },
				{ stats.awakened, "awakened" }, { stats.teamChanges, "team changes" }, { stats.claimed, "rewards claimed" },
			}) do
				if (tonumber(part[1]) or 0) > 0 then
					parts[#parts + 1] = tostring(part[1]) .. " " .. part[2]
				end
			end
			if #parts > 0 then
				lines[1] = table.concat(parts, " · ")
			end
		end
		if STATE.antiAfk == true then
			lines[#lines + 1] = STATE.antiAfkOperational == true and "Anti AFK on" or nil
		end
		for _, item in ipairs(STATE.activity) do
			lines[#lines + 1] = tostring(item)
		end
		setInfo(activityInfo, #lines > 0 and table.concat(lines, "\n") or "Nothing done yet this session")

		local teamLines = {}
		for slot, key in ipairs(d.team or {}) do
			local lv, cap = levelOf(d, key)
			local gradeText = (tonumber(d.owned[key]) or 0) > 0 and (" +" .. tostring(d.owned[key])) or ""
			local classDef = Defs.ClassById and Defs.ClassById[classOf(key)]
			local className = classDef and classDef.name and (string.sub(classDef.name, 1, 1) .. string.lower(string.sub(classDef.name, 2))) or classOf(key)
			teamLines[#teamLines + 1] = string.format("%d. %s%s (%s %s) · Lv %d/%d", slot, heroName(key, d), gradeText, rarityName(rarityOf(key)), className, lv, cap)
		end
		teamLines[#teamLines + 1] = "Team power " .. shortNumber(power) .. " · Style: " .. tostring(STATE.teamStyle or "Healer + Tank")
		if STATE.autoTeam == true and STATE.roleState and STATE.roleState.text and STATE.roleState.text ~= "" then
			teamLines[#teamLines + 1] = STATE.roleState.text
		end
		if team.lastText ~= "" then
			teamLines[#teamLines + 1] = team.lastText
		end
		if STATE.autoTrain == true then
			local trainee = train.key
			if trainee and d.owned[trainee] ~= nil then
				local lv, cap = levelOf(d, trainee)
				teamLines[#teamLines + 1] = train.planned and string.format("Training %s · Lv %d/%d · joins your team once trained%s", heroName(trainee, d), lv, cap, train.weakest and (" (replaces " .. heroName(train.weakest, d) .. ")") or "") or string.format("Training %s · Lv %d/%d%s · team %s -> %s when maxed (replaces %s)", heroName(trainee, d), lv, cap, type(d.evo) == "table" and d.evo[trainee] == true and " awakened" or "", shortNumber(train.weakPower), shortNumber(train.potential), heroName(train.weakest or "", d))
			elseif train.text ~= "" then
				teamLines[#teamLines + 1] = train.text
			end
		end
		setInfo(heroInfo, table.concat(teamLines, "\n"))
		setInfo(STATE.powerInfo, STATE.power.text())
		if STATE.pixelmasInfo and STATE.pixelmas then
			setInfo(STATE.pixelmasInfo, STATE.pixelmas.line())
		end

		local freeIn = freeReadyIn(d)
		local freeText = freeIn <= 0 and "Free x10 ready" or ("Free x10 in " .. string.format("%d:%02d:%02d", freeIn // 3600, freeIn % 3600 // 60, freeIn % 60))
		local okBanner, showBanner = pcall(chooseBanner, d)
		local okPity, pity, pityMax = pcall(bannerPick.pityNow, d, okBanner and showBanner or nil)
		pityMax = okPity and pityMax or 5000
		setInfo(summonInfo, string.format(
			"%s gems  ·  x10 costs %s  ·  keeping %s\n%s  ·  Total summons %s\nMythic pity %s/%s (a Mythic is guaranteed at %s)\nBanner: %s\n%s",
			shortNumber(d.gems or 0),
			shortNumber(summonCost(d, 10, okBanner and showBanner or nil)),
			tostring(STATE.keepGems),
			freeText,
			tostring(d.rolls or 0),
			shortNumber(okPity and tonumber(pity) or 0),
			shortNumber(pityMax),
			shortNumber(pityMax),
			bannerPick.text ~= "" and bannerPick.text or "Standard",
			(summon.holdText and (summon.holdText .. string.char(10)) or "") .. (STATE.autoSummon == true and summon.shortText and (summon.shortText .. string.char(10)) or "") .. (STATE.autoSummon == true and summon.waitText and (summon.waitText .. string.char(10)) or "") .. (summon.lastText ~= "" and ("Last: " .. summon.lastText) or "No summons this session yet")
		))
		do
			local function wait(untilClock)
				local left = math.max(0, math.floor(untilClock - os.clock()))
				return left > 0 and string.format(" (next try in %d:%02d)", left // 60, left % 60) or ""
			end
			local function countdown(left)
				left = math.max(0, math.floor(left))
				if left >= 3600 then
					return string.format("%d:%02d:%02d", left // 3600, left % 3600 // 60, left % 60)
				end
				return string.format("%d:%02d", left // 60, left % 60)
			end
			local rushModule = gameModule(Shared, "BossRush")
			local okRush, rushLeft = pcall(function()
				return tonumber(rushModule.RestLeft(d.rushClearAt, serverNow()))
			end)
			rushLeft = okRush and rushLeft or 0
			local power = teamPower(d, d.team or {})
			local okStory, diff, stage = pcall(Story.Continue, d)
			local diffDef = okStory and Story.Diffs and Story.Diffs[diff]
			local raidIndex, raidDef = STATE.raidDiffNow()
			local rows = {
				modes.busy and ("Playing: " .. modes.busy) or "Playing: waves",
				string.format("Story: next stage %s%s%s", tostring(okStory and stage or "?"), diffDef and diff > 1 and (" (" .. tostring(diffDef.name) .. ")") or "",
					modes.storyWait and modes.storyWait.stage == stage and os.clock() < modes.storyWait.untilAt
						and string.format(" (lost %dx, waiting for %s power or %d min)", modes.storyWait.fails, shortNumber(modes.storyWait.need), math.max(1, math.ceil((modes.storyWait.untilAt - os.clock()) / 60)))
						or wait(modes.storyPauseUntil)),
				raidIndex and ("Raids: " .. tostring(raidDef.name) .. " is beatable" .. wait(modes.raidPauseUntil))
					or string.format("Raids: team needs %s power for Normal (has %s)", shortNumber((tonumber(Raid and Raid.Diffs and Raid.Diffs[1] and Raid.Diffs[1].rec) or 0) * 1.5), shortNumber(power)),
				STATE.rushRec() < math.huge and power < STATE.rushRec()
					and string.format("Boss Rush: team needs %s power (has %s)", shortNumber(STATE.rushRec()), shortNumber(power))
					or (rushLeft > 0 and "Boss Rush in " .. countdown(rushLeft) or "Boss Rush: ready" .. wait(modes.rushPauseUntil)),
				STATE.autoElemRush == true and (STATE.elemRushText and STATE.elemRushText() ~= "" and STATE.elemRushText() or "Element Rush: checking...") or "Element Rush: off",
				STATE.autoGuildBoss == true and (modes.gbText ~= "" and modes.gbText or "Guild Boss: checking...") or "Guild Boss: off",
				(STATE.autoWorldBoss ~= true and "World Boss: off" or modes.wbText or modes.wbComesAt and "World Boss in " .. countdown(modes.wbComesAt - os.clock()) or "World Boss: checking...") .. " · joined " .. tostring(modes.wbFights or 0) .. "x",
				STATE.arena and STATE.arena.line() or "Arena: off",
				STATE.dungeon and STATE.dungeon.line() or "Dungeon: off",
			}
			do
				-- Session totals: only what actually happened, so it stays short.
				local parts = {}
				for _, part in ipairs({
					{ modes.stories, "stories" }, { modes.starReplays or 0, "star replays" }, { modes.raids, "raids" },
					{ modes.rushes, "boss rushes" }, { modes.erWins or 0, "element bosses" }, { modes.secrets or 0, "secret bosses" },
				}) do
					if (tonumber(part[1]) or 0) > 0 then
						parts[#parts + 1] = tostring(part[1]) .. " " .. part[2]
					end
				end
				local lost = (modes.storyLosses or 0) + (modes.raidLosses or 0) + (modes.erLosses or 0)
				rows[#rows + 1] = #parts == 0 and "Won this session: nothing yet"
					or ("Won this session: " .. table.concat(parts, " · ") .. (lost > 0 and (" (" .. lost .. " lost)") or "") .. ((tonumber(modes.gems) or 0) > 0 and (" · +" .. shortNumber(modes.gems) .. " gems") or ""))
			end
			if modes.lastText ~= "" then
				rows[#rows + 1] = "Last: " .. modes.lastText
			end
			setInfo(modesInfo, table.concat(rows, "\n"))
			if STATE.refreshPriority then
				STATE.refreshPriority()
			end

			local mealId, mealLeftSec = STATE.mealLeft()
			local crestsDone = 0
			for _, key in ipairs(d.team or {}) do
				if type(d.crests) == "table" and d.crests[key] then
					crestsDone += 1
				end
			end
			local okEggs, eggs = pcall(Pets.Eggs, d, "egg")
			local okCount, petCount = pcall(Pets.Count, d)
			local okCap, petCap = pcall(Pets.Cap, d)
			setInfo(STATE.auctionInfo, STATE.auctionText())
			setInfo(STATE.sellInfo, STATE.sellText())
			setInfo(STATE.manualInfo, STATE.manualSellText())
			if STATE.refreshSellItems and os.clock() >= (STATE.sellItemsAt or 0) then
				STATE.sellItemsAt = os.clock() + 5
				pcall(STATE.refreshSellItems)
			end
			setInfo(gearInfo, (function()
				local parts = {}
				for _, part in ipairs({ { gear.equipped, "put on" }, { gear.crafted or 0, "crafted" }, { gear.salvaged, "salvaged" }, { gear.upgrades, "upgraded" }, { gear.breaks or 0, "limit broken" }, { gear.reforgeKept or 0, "reforged better" } }) do
					if (tonumber(part[1]) or 0) > 0 then
						parts[#parts + 1] = tostring(part[1]) .. " " .. part[2]
					end
				end
				return string.format("Bag: %d/%s", STATE.gearCount(), tostring(Meta.GearCap or 100)) .. "\nThis session: " .. (#parts > 0 and table.concat(parts, " · ") or "nothing yet")
			end)())
			setInfo(extrasInfo, table.concat({
				string.format("Pets: %s eggs · %s/%s pets · hatched %d, fused %d", tostring(okEggs and eggs or "?"), tostring(okCount and petCount or "?"), tostring(okCap and petCap or "?"), pets.hatched, pets.fused),
				(function()
					local okSkin, skinKey = pcall(Pets.SkinOn, d, d.petId)
					local def = okSkin and skinKey and Pets.Skins and Pets.Skins[skinKey]
					local sk = STATE.skinState or { opened = 0, worn = 0 }
					return string.format("Pet skin: %s · %s capsule tokens · opened %d", def and (def.name .. " (+" .. math.floor((Pets.SkinBoostOf(skinKey) or 0) * 100 + 0.5) .. "% HP/ATK)") or "none on your active pet", shortNumber(d.capSpins or 0), sk.opened)
				end)(),
				string.format("Crests: %s tokens · %d/%d team heroes have one · rolled %d, upgraded %d", shortNumber(d.crestTokens or 0), crestsDone, #(d.team or {}), crest.rolls, crest.upgrades),
				mealId and string.format("Ramen: %s for %d:%02d more · ate %d", mealName(mealId), mealLeftSec // 60, mealLeftSec % 60, ramen.eaten) or ("Ramen: no meal buff · ate " .. ramen.eaten),
				"Tavern: " .. ((d.guild or "") == "" and "join a guild to use the tavern board" or (tavern.lastText ~= "" and tavern.lastText or ("sent " .. tavern.sent .. ", collected " .. tavern.collected))),
				"Guild: " .. ((d.guild or "") == "" and "not in a guild" or (guild.lastText ~= "" and guild.lastText or "waiting"))
					.. (STATE.autoGuildBags == true and guild.bags > 0 and string.format(" · opened %d bags", guild.bags) or "")
					.. (STATE.autoGuildShop == true and guild.shopText ~= "" and (d.guild or "") ~= "" and (" · shop: " .. guild.shopText) or "")
					.. (STATE.autoGuildDonate == true and guild.donateText ~= "" and (" · " .. guild.donateText) or ""),
			}, "\n"))
		end
		local okSpeed, maxSpeed = pcall(Defs.MaxSpeed, d)
		setInfo(battleInfo, string.format(
			"Best wave %s  ·  Kills %s\nSpeed x%s (max x%s)  ·  Auto %s%s%s",
			tostring(d.best or 0),
			shortNumber(d.totalKills or 0),
			tostring(d.speed or 1),
			tostring(okSpeed and maxSpeed or "?"),
			d.auto == true and "on" or "off",
			STATE.autoWaveReset == true and STATE.waveResetText and ("\n" .. STATE.waveResetText) or "",
			STATE.hubPaused == true and "\nPaused" or ""
		))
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
-- load. Your sell/keep, walk speed and look settings are never part of it.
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
-- Team power: Bond focus, Skill Tree points, revive tokens and focus fire.
-- Kept on STATE so it adds no top-level locals.
do
	local power = { nextAt = 0, bondText = "", skillText = "", reviveText = "", targetText = "", lastTarget = nil, targetAt = 0 }
	STATE.power = power
	local function mod(parent, name)
		local ok, m = pcall(function()
			local screens = parent:FindFirstChild("Screens")
			return require(parent:FindFirstChild(name) or (screens and screens:FindFirstChild(name)))
		end)
		elevate()
		return ok and type(m) == "table" and m or nil
	end

	-- Bond XP goes to one hero in your team. Point it at the one closest to
	-- its next bond level, so the rewards (gems, eggs, scrolls) and the
	-- +5%/+10% HP and ATK bonuses come as fast as possible.
	function power.stepBond(d)
		local Bond = mod(Shared, "Bond")
		if not Bond or type(d.team) ~= "table" then
			power.bondText = "Bond: not found"
			return
		end
		local top = Bond.Need[Bond.Max]
		local best, bestLeft, maxed = nil, math.huge, 0
		for _, key in ipairs(d.team) do
			if d.owned[key] ~= nil then
				local xp = Bond.Xp(d, key)
				if xp >= top then
					maxed += 1
				else
					local lv = Bond.Level(xp)
					local left = (Bond.Need[lv + 1] or top) - xp
					if left < bestLeft then
						best, bestLeft = key, left
					end
				end
			end
		end
		if not best then
			power.bondText = string.format("Bond: your whole team is max bond (%d/%d)", maxed, #d.team)
			return
		end
		local now = Bond.Focus(d, d.team)
		if now ~= best and d.bondOn ~= best then
			local reply = invoke("Bond", "focus", best)
			if type(reply) == "table" and reply.ok then
				d.bondOn = best
				noteActivity("Bond focus set to " .. heroName(best, d))
			end
		end
		local lv = Bond.Level(Bond.Xp(d, best))
		power.bondText = string.format("Bond: %s Lv %d/%d, %d XP to the next level", heroName(best, d), lv, Bond.Max, bestLeft)
	end

	-- Skill Tree: spends free points. Path 1 of every class is the main stat
	-- path (Sniper, Fortress, Berserker...). Auto fills it to the top, then path 2.
	function power.stepSkill(d)
		local ST = mod(Shared, "SkillTree")
		if not ST then
			power.skillText = "Skill Tree: not found"
			return
		end
		if ST.Enabled ~= true then
			power.skillText = "Skill Tree: not open in the game yet (turns on by itself when it is)"
			return
		end
		local order
		if STATE.skillPath == "Path 2" then
			order = { 2, 1, 3 }
		elseif STATE.skillPath == "Path 3" then
			order = { 3, 1, 2 }
		else
			order = { 1, 2, 3 }
		end
		local keys, seen = {}, {}
		for _, key in ipairs(d.team or {}) do
			if not seen[key] then
				seen[key] = true
				keys[#keys + 1] = key
			end
		end
		for key in pairs(d.owned) do
			if not seen[key] then
				seen[key] = true
				keys[#keys + 1] = key
			end
		end
		local spent, waiting = 0, 0
		for _, key in ipairs(keys) do
			local okU, unlocked = pcall(ST.Unlocked, d, key)
			if okU and unlocked then
				local free = ST.Free(d, key)
				local guard = 0
				while free > 0 and guard < 12 and running() do
					guard += 1
					local counts = ST.Counts(d, key)
					local branch
					for _, b in ipairs(order) do
						if (counts[b] or 0) < ST.PerBranch then
							branch = b
							break
						end
					end
					if not branch then
						break
					end
					local reply = invoke("Skill", "spend", key, branch)
					if type(reply) ~= "table" or not reply.ok then
						break
					end
					spent += 1
					task.wait(0.4)
					free = ST.Free(d, key)
				end
				if free > 0 then
					waiting += free
				end
			end
		end
		if spent > 0 then
			noteActivity("Spent " .. spent .. " Skill Tree point" .. (spent == 1 and "" or "s"))
		end
		power.skillText = waiting > 0 and ("Skill Tree: " .. waiting .. " points left to spend") or "Skill Tree: all points spent"
	end

	function power.step()
		if os.clock() < power.nextAt then
			return
		end
		power.nextAt = os.clock() + 20
		local d = data()
		if not d then
			return
		end
		if STATE.autoBond == true then
			power.stepBond(d)
		end
		if STATE.autoSkillTree == true then
			power.stepSkill(d)
		end
	end

	-- When your team falls in a raid, boss or story fight, use a saved revive
	-- token (full HP and energy for the whole team). Never on plain waves,
	-- never Robux.
	function power.stepRevive()
		if STATE.autoRevive ~= true then
			return
		end
		local ReviveUI = mod(ClientFolder, "ReviveUI")
		if not ReviveUI or type(ReviveUI.IsOpen) ~= "function" or not ReviveUI.IsOpen() then
			return
		end
		local d = data()
		local tokens = d and tonumber(d.reviveTokens) or 0
		if tokens <= 0 then
			power.reviveText = "Team fell, no revive tokens"
			return
		end
		if not modes.busy then
			power.reviveText = "Team fell on waves, saving tokens for bosses"
			return
		end
		if os.clock() - (power.revivedAt or 0) < 3 then
			return
		end
		power.revivedAt = os.clock()
		local reply = invoke("Revive", "token")
		if type(reply) == "table" and reply.ok then
			power.reviveText = "Used a revive token in " .. tostring(modes.busy)
			notify("Revived", "Used a revive token (" .. (tokens - 1) .. " left)")
		end
	end

	-- Focus fire: every hero hits the same enemy.
	function power.stepTarget()
		local mode = STATE.targetMode
		if mode ~= "Lowest HP" and mode ~= "Boss First" then
			return
		end
		local Field = mod(ClientFolder, "Field")
		if not Field or type(Field.views) ~= "table" then
			return
		end
		local pick, pickHp, pickBoss = nil, math.huge, false
		for id, view in pairs(Field.views) do
			if type(view) == "table" and view.side == "foe" and view.alive and (tonumber(view.hp) or 0) > 0 then
				local hp = tonumber(view.hp)
				local boss = view.boss == true or view.elite == true
				local better
				if mode == "Boss First" and boss ~= pickBoss then
					better = boss
				else
					better = hp < pickHp
				end
				if better then
					pick, pickHp, pickBoss = view.id or id, hp, boss
				end
			end
		end
		if pick and Field.focus ~= pick and (power.lastTarget ~= pick or os.clock() - power.targetAt > 2) then
			power.lastTarget, power.targetAt = pick, os.clock()
			fire("Target", pick)
		end
	end

	function power.text()
		local lines = {}
		if STATE.autoBond == true and power.bondText ~= "" then
			lines[#lines + 1] = power.bondText
		end
		if STATE.autoSkillTree == true and power.skillText ~= "" then
			lines[#lines + 1] = power.skillText
		end
		if STATE.autoRevive == true then
			local d = data()
			lines[#lines + 1] = "Revive tokens: " .. tostring(d and d.reviveTokens or 0) .. (power.reviveText ~= "" and ("  ·  " .. power.reviveText) or "")
		end
		if STATE.targetMode ~= "Off" then
			lines[#lines + 1] = "Focus fire: " .. tostring(STATE.targetMode)
		end
		return #lines > 0 and table.concat(lines, "\n") or "Turn something on above"
	end

	task.spawn(function()
		elevate()
		task.wait(3)
		while running() do
			pcall(power.stepRevive)
			pcall(power.stepTarget)
			elevate()
			task.wait(0.5)
		end
	end)
end
-- Arena: daily fights against the weakest opponent, plus the arena token shop.
-- Ranked arena is Closed in the game right now, so fights wait until it opens.
-- Kept on STATE so it adds no top-level locals.
do
	local arena = {
		nextAt = 0,
		shopAt = 0,
		text = "",
		shopText = "",
		beat = {},
		beatDay = nil,
		lastId = nil,
	}
	STATE.arena = arena
	local SHOP_ORDER = { "mtoken", "crest", "egg", "scroll", "gems" }
	local function mod(parent, name)
		local ok, m = pcall(function()
			local screens = parent:FindFirstChild("Screens")
			return require(parent:FindFirstChild(name) or (screens and screens:FindFirstChild(name)))
		end)
		elevate()
		return ok and type(m) == "table" and m or nil
	end

	-- Same idea as the guild shop: save up for the mythic token, and in the
	-- last day before the weekly restock buy whatever is still affordable.
	function arena.stepShop(d)
		if STATE.autoArenaShop ~= true or os.clock() < arena.shopAt then
			return
		end
		arena.shopAt = os.clock() + 30
		local TokenShop = mod(Shared, "TokenShop")
		local Guild = mod(Shared, "Guild")
		if not (TokenShop and Guild and Tavern) then
			arena.shopText = "not found"
			return
		end
		local okNow, now = pcall(Tavern.Now)
		if not okNow then
			return
		end
		local okWeek, week = pcall(function()
			return Guild.Week(Meta.Day(now))
		end)
		local okLeft, weekLeft = pcall(Guild.WeekLeft, now)
		if not okWeek or not okLeft then
			return
		end
		arena.shopText = "everything bought this week"
		local tries = 0
		for _, id in ipairs(SHOP_ORDER) do
			while running() and tries < 20 do
				tries += 1
				d = data() or d
				local item = TokenShop.Item("arena", id)
				local okStock, stock = pcall(TokenShop.Left, d, "arena", id, week, d.day)
				if not item or not okStock or (tonumber(stock) or 0) <= 0 then
					break
				end
				local coins = tonumber(TokenShop.Coins(d, "arena")) or 0
				if coins < item.price then
					arena.shopText = string.format("%d/%d tokens for %s", coins, item.price, string.lower(tostring(item.name)))
					if weekLeft > 86400 then
						return
					end
					break
				end
				local before = tonumber(stock) or 0
				local reply = invoke("TokenShop", "buy", "arena", id)
				if type(reply) ~= "table" or not reply.ok then
					arena.shopText = "refused: " .. replyText(reply)
					arena.shopAt = os.clock() + 120
					return
				end
				noteActivity("Arena shop: bought " .. string.lower(tostring(item.name)))
				task.wait(0.8)
				d = data() or d
				local okAfter, after = pcall(TokenShop.Left, d, "arena", id, week, d.day)
				if not okAfter or (tonumber(after) or before) >= before then
					-- The save hasn't caught up yet. Buying again would look like a refusal.
					arena.shopAt = os.clock() + 5
					return
				end
			end
		end
	end

	local function weakest(list)
		local best, bestRating
		for _, opp in ipairs(type(list) == "table" and list or {}) do
			if type(opp) == "table" and opp.userId ~= nil and not arena.beat[tostring(opp.userId)] then
				local rating = tonumber(opp.rating) or math.huge
				local easier = not best or rating < bestRating or (rating == bestRating and opp.bot == true and best.bot ~= true)
				if easier then
					best, bestRating = opp, rating
				end
			end
		end
		return best
	end

	function arena.stepFight(d)
		if STATE.autoArena ~= true then
			return
		end
		local Season = mod(Shared, "ArenaSeason")
		if Season and type(Season.IsOn) == "function" then
			local okOn, on = pcall(Season.IsOn)
			if okOn and on == true then
				return arena.stepSeason(d, Season)
			end
		end
		local Arena = mod(Shared, "Arena")
		if not Arena then
			arena.text = "Arena: not found"
			return
		end
		if Arena.Closed == true then
			arena.text = "Arena: not open in the game yet (turns on by itself when it is)"
			arena.nextAt = os.clock() + 60
			return
		end
		if modes.busy and modes.busy ~= "Arena" then
			arena.text = "Arena: waiting until " .. tostring(modes.busy) .. " ends"
			return
		end
		-- modes.nextAt is the other modes' own poll timer. Waiting on it means
		-- a fight never starts, because that timer is refreshed first.
		if modes.busy ~= "Arena" and os.clock() - (modes.lastEndAt or -100) < 8 then
			arena.text = "Arena: waiting its turn"
			return
		end
		if modes.busy == "Arena" then
			local ArenaUI = mod(ClientFolder, "ArenaUI")
			local inFight = false
			if ArenaUI and type(ArenaUI.InArena) == "function" then
				local okFight, value = pcall(ArenaUI.InArena)
				inFight = okFight and value == true
			end
			if inFight or os.clock() - (modes.since or 0) < 120 then
				arena.text = inFight and "Arena: fighting" or "Arena: waiting for the result"
				return
			end
			modes.own["Arena"] = nil
			modes.busy = nil
			arena.text = "Arena: the last fight never reported back"
			arena.nextAt = os.clock() + 8
			return
		end
		local day = d.day
		if arena.beatDay ~= day then
			arena.beat, arena.beatDay = {}, day
		end
		local Duel = mod(Shared, "Duel")
		local okTeam, team = pcall(function()
			return Duel and Duel.Team(d) or d.team
		end)
		if not okTeam or type(team) ~= "table" or #team == 0 then
			arena.text = "Arena: pick a team first"
			return
		end
		local found = invoke("Arena", "find")
		if type(found) ~= "table" or not found.ok then
			local msg = string.lower(replyText(found))
			if string.find(msg, "closed", 1, true) or string.find(msg, "not open", 1, true) then
				arena.text = "Arena: not open yet"
				arena.nextAt = os.clock() + 120
			else
				arena.text = "Arena: " .. replyText(found)
			end
			return
		end
		local left = tonumber(found.left)
		if left == nil and type(Arena.FightsLeft) == "function" then
			local okLeft, value = pcall(Arena.FightsLeft, d, d.day)
			left = okLeft and tonumber(value) or 0
		end
		if (left or 0) <= 0 then
			arena.text = string.format("Arena: no fights left today (%s rating)", tostring(found.rating or "?"))
			arena.nextAt = os.clock() + 300
			return
		end
		local pick = weakest(found.list)
		if not pick then
			local refreshed = invoke("Arena", "refresh")
			if type(refreshed) == "table" and refreshed.ok then
				found = refreshed
				left = tonumber(found.left) or left
				pick = weakest(found.list)
			end
		end
		if not pick then
			arena.text = "Arena: these opponents were already beaten today, looking again later"
			arena.nextAt = os.clock() + 90
			return
		end
		arena.lastId = pick.userId
		local reply = invoke("Arena", "fight", pick.userId)
		if type(reply) == "table" and reply.ok then
			modes.busy, modes.since = "Arena", os.clock()
			modes.own["Arena"] = true
			arena.text = string.format("Arena: fighting %s (%s rating)", tostring(pick.name or "opponent"), tostring(pick.rating or "?"))
			noteActivity(arena.text)
		else
			local msg = string.lower(replyText(reply))
			if string.find(msg, "gone", 1, true) then
				arena.beat[tostring(pick.userId)] = true
			end
			arena.text = "Arena fight refused: " .. replyText(reply)
			arena.nextAt = os.clock() + 20
		end
	end

	-- Arena Season (from placeVersion 917): real power, ranked points, tickets
	-- (5 max, one back every 2 hours). Pick the clearly weaker opponent that
	-- pays the most points; with none, the weakest one.
	function arena.pickSeason(list, mine)
		mine = tonumber(mine) or 0
		local best, bestScore
		for _, opp in ipairs(type(list) == "table" and list or {}) do
			if type(opp) == "table" and opp.userId ~= nil and not arena.beat[tostring(opp.userId)] then
				local power = tonumber(opp.power) or math.huge
				local safe = mine > 0 and power <= mine * 0.9
				local score = safe and (1e9 + (tonumber(opp.win) or 0) * 1e6 - power / 1e3) or -power
				if not best or score > bestScore then
					best, bestScore = opp, score
				end
			end
		end
		return best
	end

	function arena.ticketsFull(d)
		local Season = mod(Shared, "ArenaSeason")
		if not Season or type(Season.Tickets) ~= "function" then
			return false
		end
		local okOn, on = pcall(Season.IsOn)
		local okTickets, tickets = pcall(Season.Tickets, type(d.ar) == "table" and d.ar or {}, workspace:GetServerTimeNow())
		return okOn and on == true and okTickets and (tonumber(tickets) or 0) >= (tonumber(Season.TicketMax) or 5)
	end

	-- Free tickets plus the bonus tickets from the bag (3 a day). The game takes
	-- a bonus ticket by itself once the free ones are gone.
	function arena.ticketsNow(d, Season)
		local save, now = type(d.ar) == "table" and d.ar or {}, workspace:GetServerTimeNow()
		local okTickets, tickets = pcall(Season.Tickets, save, now)
		if not okTickets or not tonumber(tickets) then
			return nil
		end
		local bonus = tonumber(d.arenaTickets) or 0
		if bonus > 0 and type(Season.BonusLeft) == "function" then
			local okBonus, left = pcall(Season.BonusLeft, save, now)
			bonus = okBonus and math.clamp(tonumber(left) or 0, 0, bonus) or 0
		else
			bonus = 0
		end
		return tonumber(tickets) + bonus
	end

	-- True when the player put Arena above both raids and story and has a ticket.
	function arena.goesFirst(d, order)
		local at = table.find(order, "Arena")
		if not at or at > (table.find(order, "Raid") or 99) or at > (table.find(order, "Story") or 99) then
			return false
		end
		local Season = mod(Shared, "ArenaSeason")
		if not Season or type(Season.Tickets) ~= "function" then
			return false
		end
		local okOn, on = pcall(Season.IsOn)
		return okOn and on == true and (arena.ticketsNow(d, Season) or 0) >= 1
	end

	function arena.stepSeason(d, Season)
		if modes.busy and modes.busy ~= "Arena" then
			arena.text = "Arena: waiting until " .. tostring(modes.busy) .. " ends"
			return
		end
		if modes.busy ~= "Arena" and os.clock() - (modes.lastEndAt or -100) < 8 then
			arena.text = "Arena: waiting its turn"
			return
		end
		if modes.busy == "Arena" then
			local SeasonUI = mod(ClientFolder, "ArenaSeasonUI")
			local inFight = false
			if SeasonUI and type(SeasonUI.InArena) == "function" then
				local okFight, value = pcall(SeasonUI.InArena)
				inFight = okFight and value == true
			end
			if inFight or os.clock() - (modes.since or 0) < 120 then
				arena.text = inFight and "Arena: fighting" or "Arena: waiting for the result"
				return
			end
			modes.own["Arena"] = nil
			modes.busy = nil
			arena.text = "Arena: the last fight never reported back"
			arena.nextAt = os.clock() + 8
			return
		end
		if arena.beatDay ~= d.day then
			arena.beat, arena.beatDay = {}, d.day
		end
		local okLevel, levelOk = pcall(Season.LevelOk, d)
		if okLevel and levelOk == false then
			arena.text = "Arena: reach level " .. tostring(Season.MinLevel or 25) .. " first"
			arena.nextAt = os.clock() + 300
			return
		end
		local tickets = arena.ticketsNow(d, Season)
		if tickets and tickets <= 0 then
			arena.text = "Arena: no tickets left, one comes back every 2 hours"
			arena.nextAt = os.clock() + 300
			return
		end
		local found = invoke("ArenaSeason", "find")
		if type(found) ~= "table" or not found.ok then
			arena.text = "Arena: " .. replyText(found)
			arena.nextAt = os.clock() + 60
			return
		end
		local pick = arena.pickSeason(found.list, found.power)
		if not pick then
			arena.text = "Arena: no opponent to fight right now, looking again later"
			arena.nextAt = os.clock() + 90
			return
		end
		arena.lastId = pick.userId
		local reply = invoke("ArenaSeason", "fight", pick.userId)
		if type(reply) == "table" and reply.ok then
			modes.busy, modes.since = "Arena", os.clock()
			modes.own["Arena"] = true
			arena.text = string.format("Arena: fighting %s (%s power, +%s / -%s points, %s tickets)", tostring(pick.name or "opponent"), shortNumber(tonumber(pick.power) or 0), tostring(pick.win or "?"), tostring(pick.lose or "?"), tostring(tickets or "?"))
			noteActivity(arena.text)
		else
			local msg = string.lower(replyText(reply))
			if string.find(msg, "ticket", 1, true) then
				arena.nextAt = os.clock() + 600
			elseif string.find(msg, "raid party", 1, true) and STATE.autoRaid == true then
				-- Arena only gets its turn when the next raid is a long way off.
				invoke("Raid", "leave")
				arena.nextAt = os.clock() + 3
			elseif string.find(msg, "already in", 1, true) or string.find(msg, "finish", 1, true) then
				-- Another run is still going (e.g. right after reloading the hub).
				arena.nextAt = os.clock() + 20
			else
				arena.beat[tostring(pick.userId)] = true
				arena.nextAt = os.clock() + 20
			end
			arena.text = "Arena fight refused: " .. replyText(reply)
		end
	end

	function arena.onEnd(payload)
		if payload.season ~= nil then
			arena.lastEnd = payload
			-- The game closes its result screen with "leave"; until then every
			-- other mode is refused with "already in a fight".
			task.delay(3, function()
				invoke("ArenaSeason", "leave")
			end)
			local change = tonumber(payload.change) or 0
			local rival = type(payload.rival) == "table" and payload.rival or {}
			local outcome = "lost"
			if payload.win == true or payload.result == "win" or change > 0 then
				modes.arenaWins = (modes.arenaWins or 0) + 1
				outcome = "won"
			else
				modes.arenaLosses = (modes.arenaLosses or 0) + 1
			end
			arena.text = string.format("Arena %s vs %s (%s%d points, now %s, +%s tokens)", outcome, tostring(rival.name or payload.name or "?"), change >= 0 and "+" or "", change, tostring(payload.after or "?"), tostring(payload.tokens or 0))
			noteActivity(arena.text)
			return
		end
		if arena.lastId ~= nil and (payload.why2 == "same" or payload.result == "win") then
			arena.beat[tostring(arena.lastId)] = true
		end
		local outcome = "lost"
		if payload.result == "win" then
			modes.arenaWins = (modes.arenaWins or 0) + 1
			outcome = "won"
		elseif payload.result == "draw" then
			modes.arenaDraws = (modes.arenaDraws or 0) + 1
			outcome = "drew"
		else
			modes.arenaLosses = (modes.arenaLosses or 0) + 1
		end
		local delta = tonumber(payload.delta) or 0
		arena.text = string.format(
			"Arena %s vs %s (%s%d rating, +%s tokens, %s left)",
			outcome,
			tostring(payload.name or "?"),
			delta >= 0 and "+" or "",
			delta,
			tostring(payload.tok or 0),
			tostring(payload.left or "?")
		)
		noteActivity(arena.text)
	end

	-- The main loop only shops. Fights start from the Priority order, so a
	-- raid party or a higher mode is never interrupted.
	function arena.step(turn)
		if STATE.autoArena ~= true and STATE.autoArenaShop ~= true then
			return
		end
		if turn ~= true then
			local d = data()
			if d then
				arena.stepShop(d)
			end
			return
		end
		if os.clock() < arena.nextAt then
			return
		end
		arena.nextAt = os.clock() + 8
		local d = data()
		if not d then
			return
		end
		arena.stepShop(d)
		arena.stepFight(d)
	end

	function arena.line()
		if STATE.autoArena ~= true and STATE.autoArenaShop ~= true then
			return "Arena: off"
		end
		local parts = {}
		if STATE.autoArena == true then
			parts[#parts + 1] = arena.text ~= "" and arena.text or "Arena: checking..."
		end
		if STATE.autoArenaShop == true and arena.shopText ~= "" then
			parts[#parts + 1] = "Shop: " .. arena.shopText
		end
		local played = (modes.arenaWins or 0) + (modes.arenaLosses or 0) + (modes.arenaDraws or 0)
		if played > 0 then
			parts[#parts + 1] = string.format("%d won, %d lost, %d drew", modes.arenaWins or 0, modes.arenaLosses or 0, modes.arenaDraws or 0)
		end
		return table.concat(parts, " · ")
	end
end
-- Dungeon: a solo run. Draft the strongest fighter, the hardest-hitting weapon,
-- perfect-time every attack and dodge, and take the chest after each floor.
-- Chests are the reward, and later floors pay more. Loot is not paid out yet.
do
	local dg = { nextAt = 0, text = "", sent = "", runs = 0, floors = 0, chests = 0 }
	STATE.dungeon = dg
	local BOON_RANK = { chest = 100, revive = 80, surge = 70, atk = 60, bars = 55, hp = 40, partyheal = 35, fullheal = 30, heal = 20, pact = 5 }
	local function mod(parent, name)
		local ok, m = pcall(function()
			local screens = parent:FindFirstChild("Screens")
			return require(parent:FindFirstChild(name) or (screens and screens:FindFirstChild(name)))
		end)
		elevate()
		return ok and type(m) == "table" and m or nil
	end
	local function mine(turn)
		if type(turn) ~= "table" or turn.wait ~= true or turn.actor == nil then
			return false
		end
		if turn.owner == nil or turn.owner == LocalPlayer.UserId then
			return true
		end
		return false
	end
	local function ultReady(turn)
		for _, bar in ipairs(type(turn.bars) == "table" and turn.bars or {}) do
			if type(bar) == "table" and bar[1] == turn.actor and (tonumber(bar[3]) or 3) <= (tonumber(bar[2]) or 0) then
				return true
			end
		end
		return false
	end
	local function skillReady(turn)
		for _, skill in ipairs(type(turn.skills) == "table" and turn.skills or {}) do
			if type(skill) == "table" and (skill[1] == LocalPlayer.UserId or skill[1] == 0) and (tonumber(skill[4]) or 0) <= 0 then
				return true
			end
		end
		return false
	end
	local function dodgeForUs(turn)
		local def = type(turn) == "table" and turn.def
		if type(def) ~= "table" or type(def.who) ~= "table" then
			return false
		end
		return table.find(def.who, LocalPlayer.UserId) ~= nil or table.find(def.who, 0) ~= nil
	end
	function dg.bestFighter(options)
		local best, bestRank = 1, -1
		for index, key in ipairs(type(options) == "table" and options or {}) do
			local hero = type(key) == "table" and (key.key or key.id) or key
			local def = Defs and Defs.Chars and Defs.Chars[hero]
			local rank = def and tonumber(def.rarity) or 0
			if rank > bestRank then
				best, bestRank = index, rank
			end
		end
		return best
	end
	function dg.bestWeapon(weapons)
		local Dungeon = mod(Shared, "Dungeon")
		local best, bestHit = 1, -1
		for index, id in ipairs(type(weapons) == "table" and weapons or {}) do
			local hit = 0
			if Dungeon and type(Dungeon.Skill) == "function" then
				local ok, skill = pcall(Dungeon.Skill, type(id) == "table" and (id.id or id.key) or id)
				hit = ok and type(skill) == "table" and type(skill.hit) == "table" and tonumber(skill.hit[1]) or 0
			end
			if hit > bestHit then
				best, bestHit = index, hit
			end
		end
		return best
	end
	function dg.bestBoon(options)
		local best, bestRank = 1, -1
		for index, opt in ipairs(type(options) == "table" and options or {}) do
			local id = type(opt) == "table" and (opt.id or opt.key) or opt
			local rank = BOON_RANK[id] or 10
			if rank > bestRank then
				best, bestRank = index, rank
			end
		end
		return best
	end
	function dg.advance(party)
		if type(party) ~= "table" or party.picked == true then
			return
		end
		if party.stage == "lobby" then
			local you = party.you or LocalPlayer.UserId
			if party.leader == nil or party.leader == you then
				dg.text = "Dungeon: starting the run"
				return invoke("Dungeon", "begin")
			end
			dg.text = "Dungeon: waiting for the party leader"
			return
		end
		if party.stage == "draft" then
			local pick = dg.bestFighter(party.options)
			dg.text = "Dungeon: picking fighter " .. tostring(pick)
			return invoke("Dungeon", "pick", pick)
		end
		if party.stage == "weapon" then
			local pick = dg.bestWeapon(party.weapons)
			dg.text = "Dungeon: picking weapon " .. tostring(pick)
			return invoke("Dungeon", "weapon", pick)
		end
	end
	function dg.onTurn(turn)
		if STATE.autoDungeon ~= true or type(turn) ~= "table" then
			return
		end
		local action, aim
		if dodgeForUs(turn) then
			action = "dodge"
			aim = tonumber(turn.def.zone) or 0.6
		elseif mine(turn) then
			if ultReady(turn) then
				action = "ult"
			elseif skillReady(turn) then
				action = "skill"
			else
				action = "attack"
			end
			aim = tonumber(turn.zone) or 0.6
		else
			return
		end
		local key = table.concat({ tostring(turn.floor), tostring(turn.round), tostring(turn.actor), action, tostring(turn.def and turn.def.k) }, ":")
		if key == dg.sent then
			return
		end
		dg.sent = key
		modes.busy, modes.since = "Dungeon", os.clock()
		modes.own["Dungeon"] = true
		if action == "dodge" then
			invoke("Dungeon", "act", { a = "dodge", aim = aim })
		else
			invoke("Dungeon", "act", { a = action, aim = aim })
		end
		dg.text = string.format("Dungeon: floor %s, %s", tostring(turn.floor or "?"), action)
	end
	function dg.onChoice(choice)
		if STATE.autoDungeon ~= true or type(choice) ~= "table" or type(choice.options) ~= "table" then
			return
		end
		local key = "choice:" .. tostring(choice.floor)
		if key == dg.sent then
			return
		end
		dg.sent = key
		modes.since = os.clock()
		local pick = dg.bestBoon(choice.options)
		local opt = choice.options[pick]
		local id = type(opt) == "table" and (opt.id or opt.name) or opt
		invoke("Dungeon", "boon", pick)
		dg.text = string.format("Dungeon: floor %s reward, took %s", tostring(choice.floor or "?"), tostring(id))
		if id == "chest" then
			dg.chests += 1
		end
		noteActivity(dg.text)
	end
	function dg.onEnd(payload)
		if type(payload) ~= "table" then
			return
		end
		if modes.busy == "Dungeon" then
			modes.busy = nil
			modes.lastEndAt = os.clock()
			modes.nextAt = os.clock() + 3
		end
		modes.own["Dungeon"] = nil
		dg.sent = ""
		if STATE.autoDungeon == true then
			invoke("Dungeon", "leave")
		end
		local won = payload.result == "win"
		if won then
			dg.runs += 1
		end
		dg.floors = math.max(dg.floors, tonumber(payload.floor) or tonumber(payload.floors) or 0)
		dg.text = won and ("Dungeon cleared, " .. tostring(payload.floors or "?") .. " floors") or ("Dungeon ended on floor " .. tostring(payload.floor or "?"))
		noteActivity(dg.text)
	end
	function dg.step()
		if STATE.autoDungeon ~= true or os.clock() < dg.nextAt then
			return
		end
		dg.nextAt = os.clock() + 8
		if modes.busy and modes.busy ~= "Dungeon" then
			dg.text = "Dungeon: waiting until " .. tostring(modes.busy) .. " ends"
			return
		end
		if modes.busy ~= "Dungeon" and os.clock() - (modes.lastEndAt or -100) < 8 then
			dg.text = "Dungeon: waiting its turn"
			return
		end
		local DungeonUI = mod(ClientFolder, "DungeonUI")
		if DungeonUI and type(DungeonUI.InFight) == "function" then
			local ok, value = pcall(DungeonUI.InFight)
			if ok and value == true then
				dg.text = dg.text ~= "" and dg.text or "Dungeon: fighting"
				modes.busy = modes.busy or "Dungeon"
				return
			end
		end
		if modes.busy == "Dungeon" then
			if os.clock() - (modes.since or os.clock()) > 180 then
				invoke("Dungeon", "leave")
				modes.busy = nil
				modes.own["Dungeon"] = nil
				dg.sent = ""
				dg.text = "Dungeon: the last run never reported back"
				dg.nextAt = os.clock() + 20
				return
			end
			local open = invoke("Dungeon", "open")
			if type(open) == "table" and type(open.party) == "table" then
				dg.advance(open.party)
			end
			return
		end
		if DungeonUI and type(DungeonUI.Allowed) == "function" then
			local okAllowed, allowed = pcall(DungeonUI.Allowed)
			if okAllowed and allowed == false then
				dg.text = "Dungeon: not open for players yet (turns on by itself when it is)"
				dg.nextAt = os.clock() + 120
				return
			end
		end
		local reply = invoke("Dungeon", "solo")
		if type(reply) ~= "table" or reply.ok == false then
			local msg = string.lower(replyText(reply))
			if string.find(msg, "closed", 1, true) or string.find(msg, "not open", 1, true) or string.find(msg, "soon", 1, true) then
				dg.text = "Dungeon: not open yet"
				dg.nextAt = os.clock() + 120
			else
				dg.text = "Dungeon: " .. replyText(reply)
				dg.nextAt = os.clock() + 30
			end
			return
		end
		if type(reply.party) ~= "table" then
			dg.text = "Dungeon: " .. replyText(reply)
			dg.nextAt = os.clock() + 30
			return
		end
		modes.busy, modes.since = "Dungeon", os.clock()
		modes.own["Dungeon"] = true
		local party = reply.party
		local guard = 0
		while type(party) == "table" and guard < 8 and running() do
			guard += 1
			local before, wasPicked = party.stage, party.picked
			local nextReply = dg.advance(party)
			if type(nextReply) ~= "table" then
				break
			end
			party = nextReply.party or party
			if nextReply.ok == false or party.stage == before and party.picked == wasPicked then
				break
			end
			task.wait(0.3)
		end
	end
	function dg.line()
		if STATE.autoDungeon ~= true then
			return "Dungeon: off"
		end
		local text = dg.text ~= "" and dg.text or "Dungeon: waiting for a free moment"
		if dg.runs > 0 or dg.chests > 0 then
			text ..= string.format(" · %d cleared, %d chests", dg.runs, dg.chests)
		end
		return text
	end
end
-- Best pet: with Auto Best Team on, wear the pet that gives the most team
-- power by the game's own number (Meta.TeamPower). Pets were never swapped.
do
	local bp = { nextAt = 0, text = "" }
	STATE.bestPet = bp
	function bp.step()
		if STATE.autoTeam ~= true or os.clock() < bp.nextAt then
			return
		end
		bp.nextAt = os.clock() + 60
		local d = data()
		if not d or type(d.petBag) ~= "table" or not Meta or type(Meta.TeamPower) ~= "function" then
			return
		end
		local function power(id)
			local ok, value = pcall(Meta.TeamPower, setmetatable({ petId = id }, { __index = d }))
			return ok and tonumber(value) or 0
		end
		local current = d.petId ~= "" and d.petId or nil
		local now = power(current)
		local bestId, best = nil, now
		for id in pairs(d.petBag) do
			if id ~= current then
				local value = power(id)
				if value > best then
					bestId, best = id, value
				end
			end
		end
		if not bestId or best - now < 1 then
			bp.text = "Pet: wearing your strongest pet"
			return
		end
		local reply = invoke("Pet", "equip", bestId)
		if type(reply) == "table" and reply.ok == false then
			bp.text = "Pet swap refused: " .. replyText(reply)
			bp.nextAt = os.clock() + 20
			return
		end
		local pet = d.petBag[bestId]
		bp.text = string.format("Pet: switched to %s (+%s power)", tostring(pet and pet.k or bestId), shortNumber(best - now))
		noteActivity(bp.text)
	end
end
-- Pixelmas (Christmas event): claim the finished daily quests for Frost
-- Shards, and (if on) turn them into Mythic Tokens, 800 each, 10 per event.
do
	local px = { nextAt = 0, text = "", claimed = 0 }
	STATE.pixelmas = px
	local function pixelmasModule()
		local ok, m = pcall(function()
			return require(Shared:FindFirstChild("Pixelmas"))
		end)
		elevate()
		return ok and type(m) == "table" and m or nil
	end
	function px.step()
		if STATE.autoPixelmas ~= true or os.clock() < px.nextAt then
			return
		end
		px.nextAt = os.clock() + 45
		local P = pixelmasModule()
		local d = data()
		if not P or not d or type(P.Rows) ~= "function" then
			px.text = "Christmas event: not in the game"
			px.nextAt = os.clock() + 300
			return
		end
		local now = workspace:GetServerTimeNow()
		if tonumber(P.EndAt) and now >= P.EndAt then
			px.text = "Christmas event: over"
			px.nextAt = os.clock() + 600
			return
		end
		local day = math.floor(now / (tonumber(P.SecondsPerDay) or 86400))
		local okRows, rows = pcall(P.Rows, d.quest, d.pixelmas, day)
		if not okRows or type(rows) ~= "table" then
			px.text = "Christmas event: quests not loaded yet"
			return
		end
		local done, total, ready = 0, 0, 0
		for i, row in ipairs(rows) do
			total += 1
			if row.claimed then
				done += 1
			elseif (tonumber(row.progress) or 0) >= (tonumber(row.goal) or math.huge) then
				local ok, why = invoke("PixelmasClaim", day, i)
				if ok == true then
					done += 1
					px.claimed += tonumber(row.reward) or 0
					noteActivity(string.format("Christmas quest: %s (+%s Frost Shards)", tostring(row.title), tostring(row.reward)))
					task.wait(0.6)
				else
					ready += 1
					px.text = "Christmas quest refused: " .. tostring(why or "?")
				end
			end
		end
		d = data() or d
		local shards = type(d.pixelmas) == "table" and tonumber(d.pixelmas.shards) or 0
		local tokenText = ""
		if STATE.pixelmasTokens == true and type(P.Shop) == "table" and type(P.Purchased) == "function" then
			for _, item in ipairs(P.Shop) do
				if item.Id == "mythic" then
					local okPrice, price = pcall(function()
						return item.Price:Get()
					end)
					local okLimit, limit = pcall(function()
						return item.Limit:Get()
					end)
					price = okPrice and tonumber(price) or 800
					limit = okLimit and tonumber(limit) or 10
					local okBought, bought = pcall(P.Purchased, d.pixelmas, item.Id, item.Daily, day)
					bought = okBought and tonumber(bought) or 0
					if bought < limit and shards >= price then
						local ok, why = invoke("PixelmasBuy", day, item.Id, bought, price)
						if ok == true then
							bought += 1
							shards -= price
							noteActivity(string.format("Christmas shop: bought a Mythic Token (%d/%d)", bought, limit))
						else
							tokenText = " · token buy refused: " .. tostring(why or "?")
						end
					end
					if tokenText == "" then
						tokenText = bought >= limit and string.format(" · all %d Mythic Tokens bought", limit) or string.format(" · Mythic Tokens %d/%d (next at %s shards)", bought, limit, shortNumber(price))
					end
				end
			end
		end
		if ready == 0 then
			px.text = string.format("Christmas quests: %d/%d claimed today · %s Frost Shards%s", done, total, shortNumber(shards), tokenText)
		end
	end
	-- Krampus raids: the daily quest win first, then every 4th raid on Rotate.
	function STATE.krampusPick(d)
		local mode = STATE.krampusRaids or "Off"
		if mode == "Off" or not Raid or not (Raid.Bosses and Raid.Bosses.krampus) then
			return false
		end
		local okOn, on = pcall(function()
			return Raid.KrampusEnabled:Get()
		end)
		if not okOn or on ~= true or os.clock() < (px.krampusBlockUntil or 0) then
			return false
		end
		local P = pixelmasModule()
		local now = workspace:GetServerTimeNow()
		if P and tonumber(P.EndAt) and now >= P.EndAt then
			return false
		end
		if mode == "Always" then
			return true
		end
		if P and type(P.Rows) == "function" then
			local okRows, rows = pcall(P.Rows, d.quest, d.pixelmas, math.floor(now / (tonumber(P.SecondsPerDay) or 86400)))
			for _, row in ipairs(okRows and type(rows) == "table" and rows or {}) do
				if row.stat == "krampus" and not row.claimed and (tonumber(row.progress) or 0) < (tonumber(row.goal) or 1) then
					return true
				end
			end
		end
		if mode == "Rotate" then
			px.krampusTurn = (px.krampusTurn or 0) + 1
			return px.krampusTurn % 4 == 0
		end
		return false
	end

	function px.line()
		if STATE.autoPixelmas ~= true then
			return "Christmas quests: off"
		end
		return px.text ~= "" and px.text or "Christmas quests: checking..."
	end
end
STATE.version = "1.26.2"

if running() then
	elevate()
	local ok, err = xpcall(installHub, debug.traceback)
	if not ok then
		warn("[Zinoos hub] " .. tostring(err))
	end
end

task.spawn(function()
	elevate()
	task.wait(8)
	while running() do
		local ok, err = pcall(STATE.stepSell)
		if not ok then
			STATE.lastError = "selling: " .. tostring(err)
			task.wait(15)
		end
		elevate()
		task.wait(STATE.sell.full and 1 or 3)
	end
end)

-- Summons, levels and the team.
-- Auctions need a reaction every second, so they get their own loop.
task.spawn(function()
	elevate()
	task.wait(6)
	while running() do
		if STATE.hubPaused == true then
			task.wait(0.5)
		else
			local ok, err = pcall(STATE.stepAuction)
			if not ok then
				STATE.lastError = "auction: " .. tostring(err)
				task.wait(10)
			end
			elevate()
			task.wait(1.1)
		end
	end
end)

task.spawn(function()
	elevate()
	task.wait(2)
	while running() do
		if STATE.hubPaused == true then
			STATE.status = modes.busy and ("Paused, still in " .. modes.busy) or "Paused"
			task.wait(0.5)
		else
		for _, step in ipairs({ stepBattle, stepClaims, STATE.stepCodes, stepSummon, stepGrades, stepLevel, stepAwaken, stepTeam, stepPets, stepSkins, stepCrests, stepRamen, stepTavern, stepGuild, stepGear, stepModes, STATE.power.step, STATE.arena.step, STATE.dungeon.step, STATE.pixelmas.step, STATE.bestPet.step }) do
			local ok, err = pcall(step)
			if not ok then
				STATE.lastError = tostring(err)
			end
			elevate()
		end
		local anyOn = false
		for _, key in pairs(FLAG_KEYS) do
			if string.sub(key, 1, 4) == "auto" and key ~= "autoReconnect" and STATE[key] == true then
				anyOn = true
				break
			end
		end
		STATE.status = anyOn and (modes.busy and ("Playing " .. modes.busy) or "Running") or "Idle (turn features on)"
		task.wait(0.5)
		end
	end
end)

task.spawn(function()
	elevate()
	while running() do
		pcall(hidePausePopup)
		task.wait(1)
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
