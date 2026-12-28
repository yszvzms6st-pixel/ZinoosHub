-- Zinoos hub for Fish for Secret Animals!
-- Same WindUI window as the other Zinoos games. Nothing starts on its own:
-- fishing, training, buying, selling, potions and the rest stay off until you
-- turn them on. Recommended Settings on Home turns the usual setup on.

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

if game.GameId ~= 10774303559 then
	warn("[Zinoos hub] This only runs in Fish for Secret Animals!")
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
if typeof(genv.ZinoosFishStop) == "function" then
	pcall(genv.ZinoosFishStop)
	elevate()
end
genv.ZinoosFishGen = (typeof(genv.ZinoosFishGen) == "number" and genv.ZinoosFishGen or 0) + 1
local token = genv.ZinoosFishGen
local function running()
	return genv.ZinoosFishGen == token
end

local STATE = {
	_gen = token,
	autoFish = false,
	perfectCast = false,
	catchMode = "Pen best, sell rest",
	keepRarity = "Legendary",
	keepMutated = false,
	autoTrain = false,
	split = "Mostly fish",
	autoDoubleRep = false,
	autoBuyRod = false,
	autoBuyPen = false,
	autoBuyBar = false,
	autoBuyBait = false,
	autoBestBait = false,
	useSpecialBait = false,
	makeRoom = false,
	autoClaim = false,
	autoCodes = false,
	autoIndex = false,
	indexHunt = false,
	jackpotHunt = false,
	autoAquarium = false,
	autoHatch = false,
	autoEquipPets = false,
	blockOffers = false,
	autoLair = false,
	lairSpot = "Hot Spring",
	lairRisk = "Smart",
	lairTime = "60s",
	autoDoubloons = false,
	autoGhostSea = false,
	pirateShop = "Off",
	autoPotions = false,
	autoFuse = false,
	autoPrestige = false,
	playAbuse = false,
	popBubbles = false,
	autoLegends = false,
	autoBuyLegend = false,
	autoFrozen = false,
	autoBuyFrozen = false,
	frozenTimer = false,
	frostShop = "Off",
	frozenTime = "5 min",
	rodSkin = "Don't change",
	walkSpeed = false,
	speed = 32,
	antiAfk = false,
	autoReconnect = false,
	noPausePopup = false,
	fpsBoost = false,
	disable3d = false,
	hideOnStart = false,
	streamerMode = false,
	notifications = true,
	toggleKey = "RightControl",
	hubSize = "Compact",
	windTheme = "Zinoos",
	redeemed = {},
	toggleControls = {},
	status = "Starting",
	detail = "",
}
genv.ZinoosFishState = STATE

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
	if genv.ZinoosFishGen == token then
		genv.ZinoosFishGen = token + 1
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
genv.ZinoosFishStop = shutdownHub
local function unloadHub()
	shutdownHub()
end

local CONFIG_PATH = "Rayfield/Configurations/ZinoosHub/FishSecretAnimals_" .. tostring(LocalPlayer.UserId) .. ".rfld"

local FLAG_KEYS = {
	AutoFish = "autoFish",
	PerfectCast = "perfectCast",
	KeepMutated = "keepMutated",
	AutoTrain = "autoTrain",
	AutoDoubleRep = "autoDoubleRep",
	AutoBuyRod = "autoBuyRod",
	AutoBuyPen = "autoBuyPen",
	AutoBuyBar = "autoBuyBar",
	AutoBuyBait = "autoBuyBait",
	AutoBestBait = "autoBestBait",
	UseSpecialBait = "useSpecialBait",
	MakeRoom = "makeRoom",
	AutoClaim = "autoClaim",
	AutoCodes = "autoCodes",
	AutoIndex = "autoIndex",
	IndexHunt = "indexHunt",
	JackpotHunt = "jackpotHunt",
	AutoAquarium = "autoAquarium",
	AutoHatch = "autoHatch",
	AutoEquipPets = "autoEquipPets",
	BlockOffers = "blockOffers",
	AutoLair = "autoLair",
	AutoDoubloons = "autoDoubloons",
	AutoGhostSea = "autoGhostSea",
	AutoPotions = "autoPotions",
	AutoFuse = "autoFuse",
	AutoPrestige = "autoPrestige",
	PlayAbuse = "playAbuse",
	PopBubbles = "popBubbles",
	AutoLegends = "autoLegends",
	AutoBuyLegend = "autoBuyLegend",
	AutoFrozen = "autoFrozen",
	AutoBuyFrozen = "autoBuyFrozen",
	FrozenTimer = "frozenTimer",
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

-- What v1.6.3 and earlier turned on by themselves. A saved file that still
-- matches this was written by the hub, not picked in the menu.
local OLD_FLAG_DEFAULTS = {
	AutoFish = true,
	PerfectCast = true,
	KeepMutated = true,
	AutoTrain = true,
	AutoDoubleRep = true,
	AutoBuyRod = true,
	AutoBuyPen = true,
	AutoBuyBar = true,
	AutoBuyBait = true,
	AutoBestBait = true,
	UseSpecialBait = true,
	MakeRoom = true,
	AutoClaim = true,
	AutoCodes = true,
	AutoIndex = true,
	IndexHunt = true,
	JackpotHunt = true,
	AutoAquarium = true,
	AutoHatch = true,
	AutoEquipPets = true,
	BlockOffers = true,
	AutoLair = true,
	AutoDoubloons = true,
	AutoGhostSea = true,
	AutoPotions = true,
	AutoFuse = true,
	AutoPrestige = false,
	WalkSpeed = false,
	AntiAfk = true,
	AutoReconnect = false,
	NoPausePopup = true,
	FpsBoost = false,
	Disable3d = false,
	HideOnStart = false,
	StreamerMode = false,
	Notifications = true,
}
local OLD_ACTION_CHOICES = {
	PirateShop = "Save for Kaiju",
	RodSkin = "Best I own",
}

local CATCH_OPTIONS = { "Pen best, sell rest", "Keep everything", "Sell everything" }
local KEEP_OPTIONS = { "Rare", "Epic", "Legendary", "Mythic", "Secret", "Divine" }
local SPLIT_OPTIONS = { "Mostly fish", "Even", "Mostly train" }
local SPLITS = {
	["Mostly fish"] = { 150, 45 },
	["Even"] = { 90, 90 },
	["Mostly train"] = { 45, 150 },
}
local LAIR_RISK_OPTIONS = { "Safe", "Smart", "Greedy" }
local LAIR_RISKS = { Safe = 0.6, Smart = 1, Greedy = 1.4 }
local LAIR_TIME_OPTIONS = { "30s", "60s", "120s", "240s" }
local LAIR_SPOT_OPTIONS = { "Hot Spring", "Ice Hole", "Pearl Pool", "Abyss Hole" }
local SKIN_OPTIONS = { "Best I own", "Don't change", "No skin", "Coral Reef", "Frostbite", "Abyssal", "Neptune's Gold", "Sunken Treasure", "Golden Whale" }
local SPEED_OPTIONS = { "16", "24", "32", "50", "75", "100" }
local KEY_OPTIONS = { "RightControl", "RightShift", "LeftAlt", "Insert", "End", "Home" }
local PIRATE_SHOP_OPTIONS = { "Save for Kaiju", "Baits & potions", "Off" }
local FROST_SHOP_OPTIONS = { "Off", "Kaiju Potions", "Rainbow Worms", "Jackpot Baits", "x2 Luck Potions", "Frost Eggs" }
local FROST_SHOP_IDS = {
	["Kaiju Potions"] = "Kaiju",
	["Rainbow Worms"] = "Worm",
	["Jackpot Baits"] = "Jackpot",
	["x2 Luck Potions"] = "Luck",
	["Frost Eggs"] = "FrostEgg",
}
local FROZEN_TIME_OPTIONS = { "2 min", "5 min", "10 min", "20 min" }
local CHOICES = {
	CatchMode = { key = "catchMode", options = CATCH_OPTIONS },
	KeepRarity = { key = "keepRarity", options = KEEP_OPTIONS },
	Split = { key = "split", options = SPLIT_OPTIONS },
	LairSpot = { key = "lairSpot", options = LAIR_SPOT_OPTIONS },
	LairRisk = { key = "lairRisk", options = LAIR_RISK_OPTIONS },
	LairTime = { key = "lairTime", options = LAIR_TIME_OPTIONS },
	RodSkin = { key = "rodSkin", options = SKIN_OPTIONS },
	PirateShop = { key = "pirateShop", options = PIRATE_SHOP_OPTIONS },
	FrostShop = { key = "frostShop", options = FROST_SHOP_OPTIONS },
	FrozenTime = { key = "frozenTime", options = FROZEN_TIME_OPTIONS },
	ToggleKey = { key = "toggleKey", options = KEY_OPTIONS },
	WindTheme = { key = "windTheme" },
	HubSize = { key = "hubSize", options = { "Compact", "Normal", "Large" } },
}
local LIST_KEYS = { Redeemed = "redeemed" }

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
	-- Chosen is written from v1.6.4 on, once the menu actually saves. Older
	-- files that are still the everything-on defaults stay off.
	local chosen = saved.Chosen == true
	local custom = false
	if not chosen then
		for flag, key in pairs(FLAG_KEYS) do
			if key ~= "notifications" and type(saved[flag]) == "boolean" and saved[flag] ~= OLD_FLAG_DEFAULTS[flag] then
				custom = true
				break
			end
		end
	end
	if chosen or custom then
		for flag, key in pairs(FLAG_KEYS) do
			if type(saved[flag]) == "boolean" then
				STATE[key] = saved[flag]
			end
		end
	elseif type(saved.Notifications) == "boolean" then
		STATE.notifications = saved.Notifications
	end
	if type(saved.Speed) == "number" then
		STATE.speed = math.clamp(saved.Speed, 16, 100)
	end
	for flag, choice in pairs(CHOICES) do
		local value = saved[flag]
		if type(value) == "string" and (not choice.options or table.find(choice.options, value)) then
			local old = OLD_ACTION_CHOICES[flag]
			if chosen or custom or old == nil or value ~= old then
				STATE[choice.key] = value
			end
		end
	end
	for flag, key in pairs(LIST_KEYS) do
		if type(saved[flag]) == "table" then
			local list = {}
			for _, value in ipairs(saved[flag]) do
				if type(value) == "string" then
					table.insert(list, value)
				end
			end
			STATE[key] = list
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
	local payload = { Speed = STATE.speed, Chosen = true }
	for flag, key in pairs(FLAG_KEYS) do
		payload[flag] = STATE[key] == true
	end
	for flag, choice in pairs(CHOICES) do
		payload[flag] = STATE[choice.key]
	end
	for flag, key in pairs(LIST_KEYS) do
		payload[flag] = type(STATE[key]) == "table" and STATE[key] or {}
	end
	local ok, encoded = pcall(function()
		return HttpService:JSONEncode(payload)
	end)
	if ok then
		pcall(writefile, CONFIG_PATH, encoded)
	end
end
STATE.writeConfig = saveConfig

local stats = { gold = 0, ghostCasts = 0, fused = 0, kaiju = 0, prestiges = 0, casts = 0, kept = 0, sold = 0, soldCash = 0, doubles = 0, bought = 0, claimed = 0, hatched = 0, bubbles = 0, abuseCasts = 0 }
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

local function cash()
	return tonumber(attr("Cash")) or 0
end

local function inLegends()
	return attr("World") == 2
end

local function inFrozen()
	return attr("InFrozen") == true
end

local function hubPart(name)
	local map = Workspace:FindFirstChild("Map")
	if not map or inFrozen() then
		return nil
	end
	if not inLegends() then
		return map:FindFirstChild(name)
	end
	local legends = map:FindFirstChild("Legends")
	local hub = legends and legends:FindFirstChild("Hub")
	return hub and hub:FindFirstChild(name)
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

-- Game modules. Everything below talks to the game through its own Net module.
local Client = LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Client")
local Net = require(Client:WaitForChild("Net"))
local Cast = require(Client:WaitForChild("Cast"))
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
elevate()

local function call(name, ...)
	if not running() then
		return false, "stopped"
	end
	local packed = table.pack(...)
	local ok, a, b = pcall(function()
		return Net.invoke(name, table.unpack(packed, 1, packed.n))
	end)
	elevate()
	if not ok then
		return false, tostring(a)
	end
	return a, b
end

local function send(name, ...)
	if not running() then
		return
	end
	local packed = table.pack(...)
	pcall(function()
		Net.fire(name, table.unpack(packed, 1, packed.n))
	end)
	elevate()
end

local function gameState()
	local state = Net.State
	return type(state) == "table" and state or {}
end

local function beasts()
	local list = gameState().Beasts
	return type(list) == "table" and list or {}
end

local function carried()
	for _, beast in ipairs(beasts()) do
		if type(beast) == "table" and beast.S == "carry" then
			return beast
		end
	end
	return nil
end

local RARITY_RANK = {}
for index, rarity in ipairs(type(Config.Rarities) == "table" and Config.Rarities or {}) do
	if type(rarity) == "table" and rarity.Id then
		RARITY_RANK[rarity.Id] = index
	end
end

local function beastName(beast)
	local ok, name = pcall(Config.BeastName, beast.K)
	return ok and tostring(name) or tostring(beast.K)
end

local function beastRank(beast)
	local rarity
	local ok, shown = pcall(Config.ShownRarity, beast.K)
	if ok and type(shown) == "table" then
		rarity = shown.Id
	end
	if not rarity then
		local info = Config.BeastById[beast.K]
		rarity = type(info) == "table" and info.Rarity or nil
	end
	return RARITY_RANK[rarity] or 1, rarity or "Common"
end

local function beastValue(beast)
	local ok, value = pcall(Config.BeastValue, beast.K, beast.M)
	return ok and tonumber(value) or 0
end

-- Locked, exclusive, mutated (when kept) and rare-enough beasts are never sold.
local function protected(beast)
	if beast.L then
		return true
	end
	local info = Config.BeastById[beast.K]
	if type(info) ~= "table" or info.Exclusive then
		return true
	end
	if STATE.keepMutated and type(beast.M) == "string" and beast.M ~= "" then
		return true
	end
	return beastRank(beast) >= (RARITY_RANK[STATE.keepRarity] or 99)
end

local function isTraining()
	local char = LocalPlayer.Character
	return char ~= nil and char:GetAttribute("Training") == true
end

-- Perfect Cast: the game's own cast code checks this ReplicatedStorage attribute
-- and locks the power bar at the very top when it is set. It only exists on
-- this client.
local perfectSet = false
local function applyPerfect()
	local want = running() and STATE.autoFish == true and STATE.perfectCast == true
	if want then
		if ReplicatedStorage:GetAttribute("StudioPerfect") ~= true then
			ReplicatedStorage:SetAttribute("StudioPerfect", true)
		end
		perfectSet = true
	elseif perfectSet then
		perfectSet = false
		ReplicatedStorage:SetAttribute("StudioPerfect", nil)
	end
end
hubCleanup(function()
	if perfectSet then
		perfectSet = false
		pcall(function()
			ReplicatedStorage:SetAttribute("StudioPerfect", nil)
		end)
	end
end)

-- v1.4.1 wrapped Net.invoke to send a top-of-bar value; the server scores the
-- cast by its own timing, so that did nothing. Put the game's own back.
if type(genv.ZinoosFishInvoke) == "function" then
	Net.invoke = genv.ZinoosFishInvoke
	genv.ZinoosFishInvoke = nil
end

-- The power bar and the catch card both take Space, a click or a tap.
local VirtualInputManager = game:GetService("VirtualInputManager")
local function tap()
	if UserInputService:GetFocusedTextBox() then
		return
	end
	pcall(function()
		VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
		task.wait(0.04)
		VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
	end)
end

-- Index Hunting: Prestige needs a number of Sea Beasts in your Index, and most
-- of the missing ones live in the nearer areas that a full-power cast flies
-- right over. The game's Cast Power setting (10-100%, Settings) sets how far a
-- cast goes, and the rarity odds are the same wherever you land, so the hub
-- turns Cast Power down to land in the area with the best chance of a Sea Beast
-- you don't have yet, and puts it back once nothing new is likely.
local hunt = { target = nil, pickAt = 0, casts = 0, found = 0, indexCount = nil, userPower = nil }
STATE.hunt = hunt

local function indexCount(state)
	local count = 0
	if type(state.Index) == "table" then
		for _, got in pairs(state.Index) do
			if got then
				count += 1
			end
		end
	end
	return count
end

local function biomeSpans()
	if inLegends() then
		local list = Config.Legend and Config.Legend.Biomes
		if type(list) ~= "table" then
			return nil
		end
		local spans = {}
		for _, biome in ipairs(list) do
			local x0, x1 = tonumber(biome.X0), tonumber(biome.X1)
			if x0 and x1 then
				table.insert(spans, { biome = biome, x0 = x0, x1 = x1 })
			end
		end
		table.sort(spans, function(a, b)
			return a.x0 < b.x0
		end)
		return spans
	end
	local map = Workspace:FindFirstChild("Map")
	local areas = map and map:FindFirstChild("Areas")
	if not areas or type(Config.Biomes) ~= "table" then
		return nil
	end
	local spans = {}
	for _, biome in ipairs(Config.Biomes) do
		local area = areas:FindFirstChild(tostring(biome.Area or ""))
		local x0 = area and tonumber(area:GetAttribute("WaterX0"))
		local x1 = area and tonumber(area:GetAttribute("WaterX1"))
		if x0 and x1 then
			table.insert(spans, { biome = biome, x0 = x0, x1 = x1 })
		end
	end
	table.sort(spans, function(a, b)
		return a.x0 < b.x0
	end)
	return spans
end

-- The Cast Power (0.1..1) that lands a perfect cast this far from the ledge
-- (a perfect bar adds a little distance on top).
local function castPowerFor(power, distance)
	local full = Config.CastDistance(power)
	local base = Config.DistanceBase
	local minCast = Config.MinCastPower
	if full <= base then
		return nil
	end
	local bonus = Config.StudsPerDoubling * math.log(1 + (Config.PowerBarMax or 25) / 100, 2)
	return minCast + (distance - bonus - base) / (full - base) * (1 - minCast)
end

-- A Jackpot Bait's Secret Cast spins its own rarity reel (mostly Rare to
-- Mythic), lands where Cast Power sends it, and gives a Sea Beast of that
-- rarity from the area. Same maths as the game's odds page.
local function jackpotRarityOdds(state, power)
	local secret = Config.SecretCast
	if type(secret) ~= "table" or type(Config.SecretReels) ~= "function" then
		return nil
	end
	local ok, odds = pcall(function()
		local rodLuck = Config.RodLuckFor(state.Rod, state.OwnedRods or {})
		local tier = 1 + (Config.CastDistance(power) - Config.DistanceBase) / Config.StudsPerDoubling
		local double = (type(state.Passes) == "table" and state.Passes.DoubleLuck == true) and 2 or 1
		local luck = (rodLuck / Config.RodLuck(tier) * double) ^ (secret.ReelLuck or 1)
		local reels = Config.SecretReels(false, false) or {}
		local list = {}
		for _, slot in ipairs(reels.Rarity or {}) do
			if Config.RarityById[slot.Id] then
				table.insert(list, slot)
			end
		end
		list = Config.HarderReel(list, Config.ReachBiome(power))
		local out = {}
		for _, slot in ipairs(Config.ReelChances(list, luck)) do
			out[slot.Id] = (out[slot.Id] or 0) + (tonumber(slot.p) or 0)
		end
		return out
	end)
	return ok and type(odds) == "table" and odds or nil
end

local function pickHuntTarget()
	-- During Admin Abuse / boosts the luck is worth most far down the lane, so
	-- index hunting waits and the cast goes back to full power.
	if STATE.indexHunt ~= true or STATE.abusePlaying == true then
		hunt.target = nil
		return nil
	end
	if os.clock() < hunt.pickAt then
		return hunt.target
	end
	hunt.pickAt = os.clock() + 4
	local state = gameState()
	if type(state.Index) ~= "table" or type(Config.SpeciesChances) ~= "function" then
		hunt.target = nil
		return nil
	end
	local count = indexCount(state)
	if hunt.indexCount and count > hunt.indexCount then
		hunt.found += count - hunt.indexCount
	end
	hunt.indexCount = count
	local spans = biomeSpans()
	if not spans then
		hunt.target = nil
		return nil
	end
	local legends = inLegends()
	local power = tonumber(attr(legends and "LegendPower" or "Power")) or Config.StartPower
	local okLuck, rodLuck = pcall(Config.RodLuckFor, state.Rod, state.OwnedRods or {})
	rodLuck = okLuck and tonumber(rodLuck) or 1
	if legends then
		-- Legend luck comes from Rod Mastery, pets, prestige and more. The
		-- server's last Cast reply says what it is at that depth: scale it back
		-- to depth 1, or fall back to the Rod Mastery part alone.
		local seen = STATE.luckSeen
		local okBase, baseDepth = false, nil
		if seen and seen.base and seen.biome and seen.biome.Legend == true and seen.biome.X0 and seen.biome.X1 then
			okBase, baseDepth = pcall(Config.DepthLuck, (seen.biome.X0 + seen.biome.X1) / 2 - Config.LedgeX)
		end
		if okBase and tonumber(baseDepth) and baseDepth > 0 then
			rodLuck = seen.base / baseDepth
		else
			local okMastery, mastery = pcall(Config.LegendLuck, {
				Mastery = { Luck = attr("MasteryLuck"), Mutation = attr("MasteryMutation"), Size = attr("MasterySize") },
			})
			rodLuck = okMastery and tonumber(mastery) or 1
		end
	end
	local best
	local jackpots = type(state.Baits) == "table" and tonumber(state.Baits.JackpotBait) or 0
	-- Jackpot odds use the main sea's maths: not in the Sea of Legends.
	local slotOdds = not legends and STATE.jackpotHunt == true and jackpots > 0 and jackpotRarityOdds(state, power) or nil
	for _, span in ipairs(spans) do
		local center = (span.x0 + span.x1) / 2 - Config.LedgeX
		local castPower = castPowerFor(power, center)
		if castPower and castPower > 1 then
			-- Past the end of the slider: a full-power cast still lands here if
			-- it reaches (casts stop at the end of the lane).
			local laneEnd = spans[#spans].x1
			local reach = Config.LedgeX + math.min(Config.CastDistanceFor(power, 1, Config.PowerBarMax or 25), laneEnd - Config.LedgeX - 8)
			castPower = reach >= span.x0 + 6 and 1 or nil
		end
		if castPower then
			castPower = math.clamp(castPower, Config.MinCastPower, 1)
			local okDepth, depth = pcall(Config.DepthLuck, center)
			local okList, list = pcall(Config.SpeciesChances, span.biome, (okDepth and tonumber(depth) or 1) * rodLuck)
			if okList and type(list) == "table" then
				local chance = 0
				local byRarity = {}
				for _, entry in ipairs(list) do
					local beast = entry.beast
					local id = type(beast) == "table" and beast.Id
					if id then
						local rarity = tostring(beast.Rarity)
						local slot = byRarity[rarity] or { all = 0, missing = 0 }
						byRarity[rarity] = slot
						slot.all += 1
						if not state.Index[id] then
							chance += tonumber(entry.p) or 0
							slot.missing += 1
						end
					end
				end
				local name = tostring(span.biome.Name or span.biome.Id)
				if chance >= 0.01 and (not best or chance > best.chance) then
					best = { biome = span.biome, name = name, chance = chance, castPower = castPower }
				end
				if slotOdds then
					local jackpot = 0
					for rarity, odds in pairs(slotOdds) do
						local slot = byRarity[rarity]
						if slot and slot.all > 0 then
							jackpot += odds * slot.missing / slot.all
						end
					end
					if jackpot >= 0.01 and (not best or jackpot > best.chance) then
						best = { biome = span.biome, name = name, chance = jackpot, castPower = castPower, jackpot = true }
					end
				end
			end
		end
	end
	if best and (not hunt.target or hunt.target.biome ~= best.biome or hunt.target.jackpot ~= best.jackpot) then
		noteActivity(string.format("Index hunting in %s%s (%d%% new per cast)", best.name, best.jackpot and " with Jackpot Baits" or "", math.floor(best.chance * 100 + 0.5)))
	end
	hunt.target = best
	return best
end
STATE.pickHuntTarget = pickHuntTarget

-- Sets the game's Cast Power for the next cast. Returns true when it changed
-- (the server needs a moment before the cast uses it).
local function setCastPower(value)
	local current = tonumber(attr("CastPower")) or 1
	if math.abs(current - value) < 0.002 then
		return false
	end
	send("SetSetting", "CastPower", value)
	return true
end

local function huntCastPower()
	local target = hunt.target
	-- Back to 100% (full distance) when done. The game saves Cast Power, so
	-- this also fixes it if a hunt was cut off by leaving the game.
	if target then
		hunt.userPower = 1
		return setCastPower(target.castPower)
	elseif hunt.userPower ~= nil or (tonumber(attr("CastPower")) or 1) < 0.999 and STATE.indexHunt == true then
		hunt.userPower = nil
		return setCastPower(1)
	end
	return false
end
hubCleanup(function()
	if hunt.userPower ~= nil then
		pcall(send, "SetSetting", "CastPower", hunt.userPower)
		hunt.userPower = nil
	end
end)

-- Perfect Cast (Update 4): the power bar sweeps up and down every 2.2 s and only
-- the very top (0.98+, about 0.04 s) scores 25 = PERFECT. Each cast starts the
-- sweep at a random point, so the hub watches the bar the game draws
-- (CastGui.Aim.Body.Marker, Y offset 9 = top, 381 = bottom) every frame and
-- presses release just before it peaks, like a perfectly timed player.
local aimWatch = { last = nil, firedAt = nil, misses = 0, rising = 0 }
STATE.aimWatch = aimWatch
local function barValue()
	local gui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local castGui = gui and gui:FindFirstChild("CastGui")
	local aim = castGui and castGui:FindFirstChild("Aim")
	local body = aim and aim:FindFirstChild("Body")
	local marker = body and body:FindFirstChild("Marker")
	if not marker or not marker:IsA("GuiObject") then
		return nil
	end
	return 1 - (marker.Position.Y.Offset - 9) / 372
end
local function aimShowing()
	local gui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local castGui = gui and gui:FindFirstChild("CastGui")
	local aim = castGui and castGui:FindFirstChild("Aim")
	return aim ~= nil and aim:IsA("GuiObject") and aim.Visible == true
end
local function reelStopShowing()
	local gui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
	local castGui = gui and gui:FindFirstChild("CastGui")
	local slots = castGui and castGui:FindFirstChild("Slots")
	if not slots or not slots:IsA("GuiObject") or not slots.Visible then
		return false
	end
	local tapLabel = slots:FindFirstChild("Tap", true)
	return tapLabel ~= nil and tapLabel:IsA("GuiObject") and tapLabel.Visible == true
end
trackConnection(RunService.RenderStepped:Connect(function()
	if not running() or STATE.autoFish ~= true or STATE.perfectCast ~= true then
		aimWatch.last = nil
		return
	end
	local okAim, aiming = pcall(Cast.aiming)
	if not okAim or not aiming then
		aimWatch.last = nil
		aimWatch.firedAt = nil
		return
	end
	local value = barValue()
	if not value then
		return
	end
	local last = aimWatch.last
	aimWatch.last = value
	-- Only trust a bar seen rising (a fresh bar can show the last cast's
	-- position for a frame). The top of the sweep only lasts about 0.04 s,
	-- which is two frames, so waiting for a third rising frame missed the
	-- peak and the cast sat until the fallback.
	if last and value > last then
		aimWatch.rising += 1
	else
		aimWatch.rising = 0
	end
	-- One press per sweep; if the game didn't take it, try the next peak.
	if aimWatch.firedAt and os.clock() - aimWatch.firedAt < 0.6 then
		return
	end
	-- The game reads the bar about a frame after the press lands, which adds
	-- ~0.007 on the way up; 0.978 lands it in the 0.98+ (25 points) window
	-- (measured 0.980-0.986 sent, 25 every time but one 0.979 at 0.976).
	if aimWatch.rising >= 2 and value >= 0.978 then
		aimWatch.firedAt = os.clock()
		task.spawn(tap)
	end
end))

-- The game's Robux offer popups (pen full, cash packs, Legend Lure...) stop the
-- next cast until someone closes them, so a full pen froze Auto Fish after one
-- catch. Every offer goes through the Offers module's show(), so the hub skips
-- it while Block Offer Popups is on and hides one that is already open.
local offers = { hooked = false, nextClose = 0 }
do
	local module = Client:FindFirstChild("Offers")
	if module then
		local ok, result = pcall(require, module)
		if ok and type(result) == "table" and type(result.show) == "function" then
			offers.module = result
			offers.show = result.show
		end
	end
	elevate()

	function offers.apply()
		local module = offers.module
		if not module then
			return
		end
		local want = running() and STATE.blockOffers == true
		if want and not offers.hooked then
			offers.hooked = true
			local original = offers.show
			module.show = function(...)
				if running() and STATE.blockOffers == true then
					return nil
				end
				return original(...)
			end
		elseif not want and offers.hooked then
			offers.hooked = false
			module.show = offers.show
		end
	end

	function offers.close()
		if STATE.blockOffers ~= true or os.clock() < offers.nextClose then
			return false
		end
		local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		local gui = playerGui and playerGui:FindFirstChild("OfferGui")
		if not (gui and gui:IsA("ScreenGui") and gui.Enabled) then
			return false
		end
		offers.nextClose = os.clock() + 1
		gui.Enabled = false
		noteActivity("Closed a Robux offer popup")
		return true
	end

	-- What the game is waiting on before it will cast, for the status line.
	function offers.holding()
		local ok, held = pcall(function()
			return type(Cast.hold) == "function" and Cast.hold() == true
		end)
		elevate()
		return ok and held
	end
end
hubCleanup(function()
	if offers.hooked and offers.module then
		offers.hooked = false
		offers.module.show = offers.show
	end
end)

local fish = {
	aimSince = nil,
	aimDelay = 0.25,
	nextTap = 0,
	nextCast = 0,
	wasBusy = false,
	nextFill = 0,
	lastFill = 0,
	nextSell = 0,
	sellBlock = {},
	phase = "train",
	phaseUntil = 0,
	nextStart = 0,
	nextDouble = 0,
	nextBuy = 0,
	buyBlock = {},
	nextBait = 0,
	nextClaim = 0,
	claimBlock = {},
	nextPets = 0,
	nextAquarium = 0,
	nextSkin = 0,
	hatchBlock = {},
	favoriteTried = false,
}

local function sellBeast(beast)
	-- The game wants half a second between sells: a quicker one is refused.
	for try = 1, 2 do
		local ok, value = call("SellBeast", beast.Id)
		if ok then
			stats.sold += 1
			stats.soldCash += tonumber(value) or 0
			return true, tonumber(value) or 0
		end
		if try == 1 then
			task.wait(0.8)
		end
	end
	fish.sellBlock[beast.Id] = os.clock() + 600
	return false, 0
end

-- A fresh catch is carried. Sell it, or put it away and let the game fill the
-- pen with your best Sea Beasts.
local function handleCatch()
	local beast = carried()
	if not beast then
		return false
	end
	local name = beastName(beast)
	if STATE.catchMode == "Sell everything" and not protected(beast) then
		local ok, value = call("Sell", "Landed")
		if ok then
			stats.sold += 1
			stats.soldCash += tonumber(value) or 0
			noteActivity("Sold " .. name .. " for $" .. shortNumber(value))
			return true
		end
	end
	send("PutAway")
	task.wait(0.35)
	send("FillPen")
	fish.lastFill = os.clock()
	fish.nextFill = os.clock() + 30
	stats.kept += 1
	local _, rarity = beastRank(beast)
	noteActivity("Caught " .. tostring(rarity) .. " " .. name)
	return true
end

-- Selling stored Sea Beasts. The server only sells at the SELL stall, and not
-- while you are casting, training or down in the Treasury. So this picks what
-- to sell here, and the main loop walks over and sells it between casts.
local function stepSellExtras()
	if STATE.autoFish ~= true or os.clock() < fish.nextSell or STATE.catchMode == nil or fish.sellList then
		return
	end
	fish.nextSell = os.clock() + 15
	if fish.lastFill == 0 or os.clock() - fish.lastFill < 2 then
		return
	end
	local all = beasts()
	local limit = (tonumber(Config.MaxBeasts) or 100) - 5
	local list, picked = {}, {}
	local function pick(beast)
		if #list < 10 and not picked[beast.Id] then
			picked[beast.Id] = true
			table.insert(list, beast)
		end
	end
	local function cheapestFirst(a, b)
		return beastValue(a) < beastValue(b)
	end
	-- Storage holds Config.MaxBeasts. Once it is full the game removes a Sea
	-- Beast for every new catch, so sell the cheapest stored ones first.
	-- Never Secret or rarer, locked or exclusive ones, and never the pen.
	if STATE.makeRoom == true and #all >= limit then
		local secret = RARITY_RANK.Secret or 99
		local spare = {}
		for _, beast in ipairs(all) do
			if type(beast) == "table" and beast.S == "store" and not beast.L and (fish.sellBlock[beast.Id] or 0) < os.clock() then
				local info = Config.BeastById[beast.K]
				if type(info) == "table" and not info.Exclusive and beastRank(beast) < secret then
					table.insert(spare, beast)
				end
			end
		end
		table.sort(spare, cheapestFirst)
		-- Make room for 10 at once: one Sea Beast per trip meant a trip to the
		-- stall every 15 s, and each one stopped training.
		for index = 1, math.min(#all - limit + 10, #spare) do
			pick(spare[index])
		end
	end
	-- Spare catches can wait for the end of a training turn (each trip to the
	-- stall stops training); a full storage can't.
	if STATE.catchMode ~= "Keep everything" and (#list > 0 or not isTraining()) then
		for _, beast in ipairs(all) do
			if type(beast) == "table" and beast.S == "store" and not protected(beast) and (fish.sellBlock[beast.Id] or 0) < os.clock() then
				pick(beast)
			end
		end
	end
	if #list > 0 then
		fish.sellList = list
		fish.sellFull = #all >= limit
	end
end

local function sellSpot()
	local stands = hubPart("Stands")
	local stall = stands and stands:FindFirstChild("Sell")
	local circle = stall and stall:FindFirstChild("Circle")
	if circle and circle:IsA("Model") and circle:FindFirstChildWhichIsA("BasePart", true) then
		return (circle:GetBoundingBox()).Position
	end
	return stall and stall:GetPivot().Position or nil
end

-- Runs on the main loop between casts.
local function stepSellTrip()
	local list = fish.sellList
	if not list or Cast.busy() or carried() then
		return false
	end
	fish.sellList = nil
	local spot = sellSpot()
	local _, root = character()
	if not spot or not root then
		return false
	end
	if isTraining() then
		send("StopTraining")
		task.wait(0.6)
	end
	STATE.status = "Selling"
	STATE.detail = "At the SELL stall"
	-- Right after a trip to the Sea of Legends (or back) the game can still move
	-- you to the arrival spot: stand on the stall again before every sale, or
	-- the game says "Walk up to the SELL stall".
	local stand = spot + Vector3.new(0, 3.2, 0)
	local function toStall()
		local _, now = character()
		if not now then
			return false
		end
		if (now.Position - stand).Magnitude > 6 then
			now.AssemblyLinearVelocity = Vector3.zero
			now.CFrame = CFrame.new(stand)
			task.wait(0.6)
		end
		return true
	end
	-- Buying and pen filling in the other loop can move you off the stall: they
	-- wait while a sell trip runs.
	fish.tripUntil = os.clock() + 30
	toStall()
	local sold, earned = 0, 0
	for _, beast in ipairs(list) do
		if not running() or not toStall() then
			break
		end
		local ok, value = sellBeast(beast)
		if ok then
			sold += 1
			earned += value
		end
		task.wait(0.6)
	end
	fish.tripUntil = 0
	if sold > 0 then
		local why = fish.sellFull and "Storage full: sold " or "Sold "
		-- The game doesn't always say what a sale paid (and Legend Sea Beasts
		-- pay Legend Coins): only show a price it gave.
		local price = earned > 0 and (" for " .. (inLegends() and shortNumber(earned) .. " Legend Coins" or "$" .. shortNumber(earned))) or ""
		noteActivity(why .. sold .. " Sea Beast" .. (sold == 1 and "" or "s") .. " at the stall" .. price)
	end
	fish.nextCast = os.clock() + 0.3
	fish.nextStart = 0
	return true
end

local function stepFillPen()
	if STATE.autoFish ~= true or STATE.catchMode == "Sell everything" or os.clock() < fish.nextFill then
		return
	end
	fish.nextFill = os.clock() + 30
	send("FillPen")
	fish.lastFill = os.clock()
end

-- Rainbow Worm and Neptune Pearl always score 25 on the server, so holding
-- the bar for them does not change the catch.
local function equippedPerfect()
	local info = Config.BaitById and Config.BaitById[tostring(attr("Bait") or "")]
	return type(info) == "table" and info.PerfectCast == true
end

local function stepFish()
	local busy = Cast.busy()
	if busy then
		fish.wasBusy = true
		if aimShowing() then
			fish.aimSince = fish.aimSince or os.clock()
			fish.lastAim = os.clock()
			-- A press while the bar is still at the bottom scores +1. Rainbow
			-- Worm and Neptune Pearl are already perfect, so they can let go
			-- straight away. Jackpot Bait is not: only let go near the top.
			local value = barValue()
			local release = false
			if equippedPerfect() then
				release = os.clock() - fish.aimSince >= 0.2
			elseif not STATE.perfectCast then
				release = os.clock() - fish.aimSince >= fish.aimDelay
			elseif value and value >= 0.96 then
				release = true
			end
			if release and os.clock() >= fish.nextTap then
				fish.nextTap = os.clock() + 0.35
				tap()
			end
			STATE.status = "Fishing"
			local aimingLabel = equippedPerfect() and "Casting" or (STATE.perfectCast and "Locking a perfect cast" or "Aiming")
			STATE.detail = aimingLabel .. (hunt.target and (" · Index hunting in " .. hunt.target.name) or "")
		elseif Cast.aiming() then
			-- The jackpot reels ask for a stop after the bar is gone. The row
			-- is already chosen, so this press only finishes the spin. It must
			-- not happen while the power bar is still up, or the bar scores +1.
			fish.lastAim = os.clock()
			if reelStopShowing() and os.clock() >= fish.nextTap then
				fish.nextTap = os.clock() + 0.4
				tap()
			end
			STATE.status = "Fishing"
			STATE.detail = "Reeling it in" .. (hunt.target and (" · Index hunting in " .. hunt.target.name) or "")
		else
			fish.aimSince = nil
			-- Skips the catch card the same way a tap would. Not in the first
			-- moments of a cast: the power bar opens then, and a press would
			-- release it at the bottom.
			local sinceAim = os.clock() - (fish.lastAim or 0)
			local sinceStart = os.clock() - (fish.castStartedAt or 0)
			local okAim, aimingNow = pcall(Cast.aiming)
			if os.clock() >= fish.nextTap and sinceStart > 1.6 and sinceAim > 0.45 and not (okAim and aimingNow) and not aimShowing() then
				fish.nextTap = os.clock() + 0.35
				tap()
			end
			STATE.status = "Fishing"
			STATE.detail = "Reeling it in"
		end
		return
	end
	fish.aimSince = nil
	if fish.wasBusy then
		fish.wasBusy = false
		stats.casts += 1
		fish.nextCast = os.clock() + 0.2
	end
	if os.clock() < fish.nextCast then
		return
	end
	if handleCatch() then
		fish.nextCast = os.clock() + 0.3
		return
	end
	local char = LocalPlayer.Character
	if char and char:GetAttribute("Riding") ~= nil then
		STATE.status = "Riding"
		STATE.detail = "Get off the ride to fish"
		return
	end
	if isTraining() then
		send("StopTraining")
		fish.nextCast = os.clock() + 0.8
		return
	end
	if offers.holding() then
		-- The game will not start a cast while one of its popups is open.
		-- Robux offers get closed; reveals ("click to open!", "tap to
		-- continue", e.g. after eggs hatch) take Space like a player's tap.
		if not offers.close() and os.clock() >= fish.nextTap then
			fish.nextTap = os.clock() + 0.6
			tap()
		end
		fish.nextCast = os.clock() + 0.5
		STATE.status = "Fishing"
		STATE.detail = STATE.blockOffers and "Waiting for a game popup to close" or "Close the game's popup to keep fishing"
		return
	end
	local okHunt = pcall(pickHuntTarget)
	if not okHunt then
		hunt.target = nil
	end
	if STATE.autoBestBait then
		local current = Config.BaitById[tostring(attr("Bait") or "")]
		local wantJackpot = hunt.target ~= nil and hunt.target.jackpot == true
		if wantJackpot and attr("Bait") ~= "JackpotBait" then
			call("Equip", "Bait", "JackpotBait")
			fish.nextCast = os.clock() + 0.5
			STATE.detail = "Putting on a Jackpot Bait for the Index"
			return
		elseif not wantJackpot and current and current.SecretCast == true then
			-- Back to the normal best bait (the bait loop picks it).
			fish.nextBait = 0
			fish.nextCast = os.clock() + 1
			STATE.detail = "Swapping bait"
			return
		end
	end
	local okPower, changed = pcall(huntCastPower)
	if okPower and changed then
		fish.nextCast = os.clock() + 0.5
		STATE.status = "Fishing"
		STATE.detail = hunt.target and ("Aiming at " .. hunt.target.name .. " for the Index") or "Cast Power back to normal"
		return
	end
	local ok, started = pcall(Cast.goFish)
	elevate()
	if ok and started then
		if hunt.target then
			hunt.casts += 1
		end
		fish.castStartedAt = os.clock()
		fish.aimDelay = 0.25 + math.random() * 0.2
		STATE.status = "Fishing"
		STATE.detail = "Casting"
	else
		fish.nextCast = os.clock() + 1.5
		STATE.status = "Waiting to cast"
	end
end

local function legendCall(...)
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local remote = remotes and remotes:FindFirstChild("Legends")
	if not remote then
		return false, "The Sea of Legends isn't in this server"
	end
	local ok, result, message = pcall(remote.InvokeServer, remote, ...)
	if not ok then
		return false, tostring(result)
	end
	return result == true, message
end

local function gymBar()
	local plot = attr("PlotIndex")
	local gym = hubPart("Gym")
	return gym and plot and gym:FindFirstChild("PullUpBar_" .. tostring(plot)) or nil
end

local function stepTrain()
	if Cast.busy() then
		stepFish()
		return
	end
	local legends = inLegends()
	if isTraining() then
		STATE.status = legends and "Training (Sea of Legends)" or "Training"
		if legends then
			STATE.detail = "Legend Level " .. tostring(attr("LegendStrength") or 0) .. " · XP " .. shortNumber(tonumber(attr("LegendXP")) or 0) .. "/" .. shortNumber(tonumber(attr("LegendXPNeed")) or 0)
		else
			STATE.detail = "Level " .. tostring(attr("Level") or 1) .. " · XP " .. tostring(attr("XP") or 0) .. "/" .. tostring(attr("XPNeed") or 0)
		end
		return
	end
	if (tonumber(attr(legends and "LegendBarTier" or "BarTier")) or 0) < 1 then
		local ok
		if legends then
			ok = legendCall("Bar")
		else
			ok = call("BuyTier", "Bar")
		end
		if not ok then
			STATE.status = "Training"
			STATE.detail = "Need money for the first pull-up bar"
			return
		end
	end
	if handleCatch() then
		return
	end
	local _, root = character()
	local bar = gymBar()
	if not root or not bar then
		STATE.detail = "Looking for your pull-up bar"
		return
	end
	local pos = bar:GetPivot().Position
	local flat = Vector3.new(root.Position.X - pos.X, 0, root.Position.Z - pos.Z).Magnitude
	if flat > 3 then
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
		fish.nextStart = os.clock() + 0.4
	end
	if os.clock() >= fish.nextStart then
		fish.nextStart = os.clock() + 1.5
		send("StartTraining")
	end
	STATE.status = "Training"
	STATE.detail = "Getting on the bar"
end

local function stepDoubleRep()
	if STATE.autoDoubleRep ~= true or not isTraining() then
		return
	end
	if attr("DoubleRep") == true and os.clock() >= fish.nextDouble then
		fish.nextDouble = os.clock() + 0.4
		send("DoubleRep")
		stats.doubles += 1
	end
end

-- Sunken Treasury: doubloon dives. It opens once your power reaches the
-- Prehistoric sea. Each dive goes deeper for bigger chests while the snap
-- chance is worth it, then keeps the haul.
local LAIR = type(Config.Lair) == "table" and Config.Lair or {}
local LAIR_DEPTHS = type(LAIR.Depths) == "table" and LAIR.Depths or {}
local LAIR_LOOT_VALUE = { NeptunePearl = 3000, DivineBait = 90000, Egg = 1500, Skin = 25000, Beast = 25000 }
local lair = {
	nextDive = 0,
	nextEnter = 0,
	nextLeave = 0,
	nextShop = 0,
	dives = 0,
	snaps = 0,
	doubloons = 0,
	deepest = 0,
	fails = 0,
	token = nil,
}
STATE.lair = lair
-- Unloading mid-dive keeps what that dive already found.
hubCleanup(function()
	local open = lair.token
	lair.token = nil
	if open ~= nil then
		task.spawn(pcall, Net.invoke, "Lair", "keep", open)
	end
end)

local function lairOpen()
	-- Update 4 closed the Sunken Treasury (Config.LairOn = false, no Map.Lair).
	if Config.LairOn == false then
		return false
	end
	local ok, open = pcall(Config.LairOpen, tonumber(attr("Power")) or 0)
	elevate()
	return ok and open == true
end
STATE.lairOpen = lairOpen

local function inLair()
	local _, root = character()
	local origin = LAIR.Origin
	return root ~= nil and typeof(origin) == "Vector3" and (root.Position - origin).Magnitude < 400
end

local function lairSpotId()
	for _, spot in ipairs(type(LAIR.Spots) == "table" and LAIR.Spots or {}) do
		if spot.Name == STATE.lairSpot then
			return spot.Id
		end
	end
	return "HotSpring"
end

local function chestAverage(depth)
	local row = LAIR_DEPTHS[depth]
	if type(row) ~= "table" then
		return 0
	end
	for _, chest in ipairs(type(LAIR.Chests) == "table" and LAIR.Chests or {}) do
		if chest.Id == row.Chest then
			return ((tonumber(chest.Min) or 0) + (tonumber(chest.Max) or 0)) / 2
		end
	end
	return 0
end

local function lootValue(got)
	if type(got) ~= "table" then
		return 0
	end
	if got.Kind == "Chest" then
		return tonumber(got.Doubloons) or 0
	end
	if got.SeaKing or got.Kind == "SeaKing" then
		return math.huge
	end
	local each = LAIR_LOOT_VALUE[got.Bait or ""] or LAIR_LOOT_VALUE[got.Kind or ""] or 3000
	return each * (tonumber(got.Count) or 1)
end

local function lootWords(got)
	if type(got) ~= "table" or got.Kind == "Chest" then
		return nil
	end
	if got.SeaKing or got.Kind == "SeaKing" then
		return "the SEA KING"
	end
	if got.Kind == "Bait" then
		local bait = Config.BaitById and Config.BaitById[got.Bait or ""]
		return tostring(got.Count or 1) .. "x " .. tostring(bait and bait.Name or got.Bait or "bait")
	end
	if got.Kind == "Beast" then
		return "a Sea Beast"
	end
	local word = string.lower(tostring(got.Kind or "prize"))
	return (string.find(word, "^[aeiou]") and "an " or "a ") .. word
end

local function stepLeaveLair()
	if STATE.autoFish ~= true and STATE.autoTrain ~= true and STATE.autoGhostSea ~= true then
		return false
	end
	if not inLair() or os.clock() < lair.nextLeave then
		return false
	end
	lair.nextLeave = os.clock() + 3
	STATE.status = "Leaving the Treasury"
	STATE.detail = ""
	call("Lair", "leave")
	return true
end

-- One dive: go down while the snap chance is lower than what the next chest adds.
local function lairDive()
	local spotId = lairSpotId()
	local map = Workspace:FindFirstChild("Map")
	local lairMap = map and map:FindFirstChild("Lair")
	local spots = lairMap and lairMap:FindFirstChild("Spots")
	local spot = spots and spots:FindFirstChild(spotId)
	local _, root = character()
	if not spot or not root then
		STATE.detail = "Looking for the dive spot"
		lair.nextDive = os.clock() + 2
		return
	end
	local pos = spot:GetPivot().Position
	if (root.Position - pos).Magnitude > 6 then
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = CFrame.new(pos + Vector3.new(0, 4, 0))
		task.wait(0.4)
	end
	local result, message = call("Lair", "dive", spotId, "Strong")
	if type(result) ~= "table" or result.Token == nil then
		lair.nextDive = os.clock() + 2
		if type(message) == "string" and message ~= "stopped" then
			STATE.detail = message
		end
		-- The server can forget you are down here (after a reload or a lag spike):
		-- going in again fixes it.
		lair.fails += 1
		if lair.fails >= 2 and running() then
			lair.fails = 0
			call("Lair", "stop")
			call("Lair", "enter")
			lair.nextDive = os.clock() + 1.5
		end
		return
	end
	lair.fails = 0
	local diveToken = result.Token
	lair.token = diveToken
	local depth = tonumber(result.Depth) or 1
	local snap = tonumber(result.Snap) or 1
	local haul = lootValue(result.Got)
	local found = {}
	local scale = 1
	local function learn(got, at)
		local average = chestAverage(at)
		if type(got) == "table" and got.Kind == "Chest" and average > 0 then
			scale = math.clamp((tonumber(got.Doubloons) or average) / average, 0.5, 3)
		end
		local words = lootWords(got)
		if words then
			table.insert(found, words)
		end
	end
	learn(result.Got, depth)
	local risk = LAIR_RISKS[STATE.lairRisk] or 1
	while running() and STATE.autoLair == true and depth < #LAIR_DEPTHS and haul ~= math.huge do
		local gain = chestAverage(depth + 1) * scale
		if gain <= 0 or snap >= gain / (haul + gain) * risk then
			break
		end
		STATE.status = "Sunken Treasury"
		STATE.detail = string.format("Depth %d · %s doubloons so far · %d%% snap risk", depth, shortNumber(haul), math.floor(snap * 100 + 0.5))
		local step
		local started = os.clock()
		-- The server takes about 0.9 s between steps.
		task.wait(0.6)
		repeat
			task.wait(0.3)
			step = call("Lair", "deeper", diveToken)
		until type(step) == "table" or os.clock() - started > 6 or not running()
		if type(step) ~= "table" then
			break
		end
		if step.Snapped then
			lair.token = nil
			lair.snaps += 1
			if #found > 0 then
				noteActivity("Line snapped at depth " .. tostring(depth + 1) .. ", lost " .. table.concat(found, ", "))
			end
			lair.nextDive = os.clock() + 1
			return
		end
		depth = tonumber(step.Depth) or depth + 1
		snap = tonumber(step.Snap) or 1
		haul += lootValue(step.Got)
		learn(step.Got, depth)
	end
	local kept
	for _ = 1, 20 do
		task.wait(0.3)
		kept = call("Lair", "keep", diveToken)
		if type(kept) == "table" or not running() then
			break
		end
	end
	lair.token = nil
	if type(kept) ~= "table" then
		call("Lair", "stop")
		lair.nextDive = os.clock() + 2
		return
	end
	local coins = tonumber(kept.Doubloons) or tonumber(kept.Total) or 0
	lair.dives += 1
	lair.doubloons += coins
	lair.deepest = math.max(lair.deepest, depth)
	-- Every dive is in the Treasury line on Home; only the good ones go in the log.
	if #found > 0 then
		notify("Treasury loot", table.concat(found, ", ") .. " · +" .. shortNumber(coins) .. " doubloons")
	elseif depth >= 7 then
		noteActivity("Treasury dive to depth " .. tostring(depth) .. ": +" .. shortNumber(coins) .. " doubloons")
	end
	lair.nextDive = os.clock() + 0.5
end

local function stepLair()
	if Cast.busy() then
		stepFish()
		return
	end
	if not inLair() then
		if handleCatch() then
			return
		end
		if isTraining() then
			send("StopTraining")
			return
		end
		if os.clock() < lair.nextEnter then
			return
		end
		lair.nextEnter = os.clock() + 4
		STATE.status = "Sunken Treasury"
		STATE.detail = "Diving down to the Treasury"
		local ok, message = call("Lair", "enter")
		if ok ~= true and type(message) == "string" and message ~= "stopped" then
			STATE.detail = message
			lair.nextEnter = os.clock() + 15
		end
		return
	end
	if os.clock() < lair.nextDive then
		return
	end
	STATE.status = "Sunken Treasury"
	STATE.detail = "Diving at the " .. tostring(STATE.lairSpot)
	lairDive()
end

-- Doubloon shop: Line Strength first (fewer snaps), then Luck, then keep a Luck Potion going.
local function stepDoubloons()
	if STATE.autoDoubloons ~= true or os.clock() < lair.nextShop then
		return
	end
	lair.nextShop = os.clock() + 1.5
	local coins = tonumber(attr("Doubloons")) or 0
	for _, id in ipairs({ "Line", "Luck" }) do
		local skill = Config.LairSkillById and Config.LairSkillById[id]
		if type(skill) == "table" and type(skill.Levels) == "table" then
			local level = math.clamp(math.floor(tonumber(attr("Lair" .. id)) or 0), 0, #skill.Levels)
			local row = skill.Levels[level + 1]
			if row then
				if coins >= (tonumber(row.Price) or math.huge) then
					local ok, message = call("Lair", "upgrade", id)
					if ok == true then
						stats.bought += 1
						notify(tostring(skill.Name) .. " upgraded", "Level " .. tostring(level + 1))
					else
						-- Refused (often mid-dive): try again a bit later.
						lair.nextShop = os.clock() + 15
						if type(message) == "string" and message ~= "stopped" then
							noteActivity(tostring(skill.Name) .. ": " .. message)
						end
					end
				end
				return
			end
		end
	end
	local potion = Config.LairShopById and Config.LairShopById.Luck
	local ends = tonumber(attr("LuckBoostEnds")) or 0
	if type(potion) == "table" and coins >= (tonumber(potion.Price) or math.huge) and ends < Workspace:GetServerTimeNow() then
		local ok, message = call("Lair", "buy", "Luck", nil, false)
		if ok == true then
			stats.bought += 1
			notify("Luck Potion", "x2 luck for " .. tostring(potion.Minutes or 15) .. " min")
		else
			if type(message) == "string" then
				noteActivity("Luck Potion: " .. message)
			end
			lair.nextShop = os.clock() + 60
		end
	end
end

-- Update 4 ---------------------------------------------------------------------
-- Pirate Raids come every so often and last 10 minutes. While one is on, the
-- Pirate Galleon sails to the Ghost Sea, where every catch is gold, baits,
-- potions, Pirate Eggs or (rarely) a Ghost Kraken / Leviathan. Gold ("pieces
-- of eight") buys from the pirates' shop.
local ghost = { checkAt = 0, raidOn = false, eight = 0, blockedUntil = 0, shopAt = 0, potionAt = 0, fuseAt = 0, prestigeAt = 0, leaveAt = 0 }
STATE.ghost = ghost

local function raidState(force)
	if not force and os.clock() < ghost.checkAt then
		return ghost.raidOn
	end
	ghost.checkAt = os.clock() + 5
	-- Gold is the "Eight" attribute. (Asking PirateRaid State for it right
	-- before a Buy made the server turn the Buy down.)
	ghost.eight = tonumber(attr("Eight")) or ghost.eight
	-- State.On is not "a raid is on". The raid's end time is a workspace
	-- attribute, and the Pirate Galleon (PirateRaidShip) is there while it lasts.
	local ends = tonumber(Workspace:GetAttribute("PirateRaidEnds")) or 0
	local ship = Workspace:FindFirstChild("PirateRaidShip", true)
	ghost.raidOn = ends > Workspace:GetServerTimeNow() + 5 or (ship ~= nil and ends == 0)
	return ghost.raidOn
end

local function ghostCenter()
	local center = Config.GhostSea and Config.GhostSea.Center
	return typeof(center) == "Vector3" and center or nil
end

local function aboardGhost()
	local _, root = character()
	local center = ghostCenter()
	return root ~= nil and center ~= nil and (root.Position - center).Magnitude < 600
end
STATE.aboardGhost = aboardGhost

local function ghostCatchName(result)
	local info = Config.GhostSea and Config.GhostSea.CatchById and Config.GhostSea.CatchById[tostring(result.Id or "")]
	return tostring(result.Name or (info and info.Name) or result.Id or "a catch")
end

-- One Ghost Sea cast: full power (x2 luck), wait for the bite, then reel it in
-- with the taps the catch needs, at a human tapping pace.
-- The Pirate Shop only sells while a raid is on, and not in the middle of a
-- Ghost Sea cast, so stepGhost also shops in the gap between casts.
local stepPirateShop

local function stepGhost()
	if not aboardGhost() then
		if os.clock() < ghost.blockedUntil or Cast.busy() or carried() then
			return false
		end
		if isTraining() then
			send("StopTraining")
			task.wait(0.6)
		end
		STATE.status = "Sailing to the Ghost Sea"
		STATE.detail = "Pirate Raid is on"
		local ok, message = call("GhostSea", "Board")
		if ok ~= true then
			ghost.blockedUntil = os.clock() + 30
			if type(message) == "string" and message ~= "stopped" then
				noteActivity("Ghost Sea: " .. message)
			end
			return false
		end
		local started = os.clock()
		while running() and not aboardGhost() and os.clock() - started < 8 do
			task.wait(0.2)
		end
		notify("Ghost Sea", "Fishing for gold, baits and legends")
		return true
	end
	STATE.status = "Ghost Sea fishing"
	-- Ghost Sea catches can be Pirate Eggs, which pop up a "click to open!"
	-- reveal. Open it with Space like a player before the next cast.
	if offers.holding() then
		if not offers.close() and os.clock() >= fish.nextTap then
			fish.nextTap = os.clock() + 0.6
			tap()
		end
		STATE.detail = "Opening a reveal"
		task.wait(0.3)
		return true
	end
	local result = call("GhostSea", "Cast", 1)
	if type(result) ~= "table" or type(result.BiteIn) ~= "number" then
		STATE.detail = "Cast: " .. tostring(result)
		task.wait(1.5)
		return true
	end
	local tier = tostring(result.Tier or "Common")
	STATE.detail = "Waiting for a bite (" .. tier .. ")"
	task.wait(result.BiteIn + 0.08)
	local info = Config.GhostSea.Tiers and Config.GhostSea.Tiers[tier]
	local taps = math.ceil(tonumber(result.Taps) or (info and tonumber(info.Taps)) or 8)
	STATE.detail = "Reeling (" .. taps .. " taps)"
	task.wait(math.max(0.7, taps / 9))
	local reel = call("GhostSea", "Reel", taps + 1)
	stats.ghostCasts += 1
	if type(reel) == "table" and reel.Ok then
		local gold = tonumber(reel.Gold) or 0
		stats.gold += gold
		ghost.eight += gold
		if tier == "Legend" or tier == "Rare" then
			notify("Ghost Sea", ghostCatchName(reel) .. (gold > 0 and (" +" .. gold .. " gold") or ""))
		else
			noteActivity("Ghost Sea: " .. ghostCatchName(reel) .. (gold > 0 and (" +" .. gold .. " gold") or ""))
		end
	else
		noteActivity("Ghost Sea: it got away")
	end
	if STATE.pirateShop ~= "Off" and (ghost.eight >= 6000 or STATE.pirateShop ~= "Save for Kaiju") then
		pcall(stepPirateShop, true)
	end
	task.wait(0.15)
	return true
end

local function leaveGhost()
	if aboardGhost() and os.clock() >= ghost.leaveAt then
		ghost.leaveAt = os.clock() + 10
		STATE.status = "Sailing home"
		call("GhostSea", "Leave")
		task.wait(1.5)
		return true
	end
	return false
end

-- Pirate shop. "Save for Kaiju" keeps the gold for Kaiju Potions (x25 cash on a
-- Sea Beast for good); "Baits & potions" spends it on luck as it comes in.
function stepPirateShop(force)
	if STATE.pirateShop == "Off" or (not force and os.clock() < ghost.shopAt) then
		return
	end
	ghost.shopAt = os.clock() + 30
	raidState(true)
	local shop = Config.PirateRaid and Config.PirateRaid.ShopById or {}
	local order = STATE.pirateShop == "Save for Kaiju" and { "Kaiju" } or { "Kaiju", "TreasureMap", "Worm", "Luck", "KrakenInk" }
	for _, id in ipairs(order) do
		local item = shop[id]
		local price = item and tonumber(item.Price)
		if price and ghost.eight >= price then
			local ok, message = call("PirateRaid", "Buy", id)
			if ok then
				ghost.eight -= price
				stats.bought += 1
				notify("Pirate shop: " .. tostring(item.Name), price .. " gold")
			elseif type(message) == "string" and message ~= "stopped" then
				noteActivity("Pirate shop: " .. message)
				ghost.shopAt = os.clock() + 120
			end
			return
		end
	end
end

-- Kept potions sit in the Potions attribute as "Luck=2,Kaiju=1".
local luckSeen = { luck = nil, base = nil, biome = nil, at = 0 }
STATE.luckSeen = luckSeen

local function baitLuckOf(id)
	local bait = Config.BaitById and Config.BaitById[id or ""]
	return math.max(1, tonumber(bait and bait.Luck) or 1)
end

local function noteCastLuck(reply, baitId)
	local luck = tonumber(reply.Luck)
	local biome = Config.BiomeById and Config.BiomeById[tostring(reply.Biome or "")]
	if not luck or luck <= 0 or not biome or reply.Secret == true then
		return
	end
	luckSeen.luck = luck
	luckSeen.base = luck / baitLuckOf(baitId)
	luckSeen.biome = biome
	luckSeen.at = os.clock()
end

do
	local original = Net.invoke
	if type(original) == "function" then
		local wrapper
		wrapper = function(name, ...)
			local baitId = name == "Cast" and attr("Bait") or nil
			local results = table.pack(original(name, ...))
			if name == "Cast" and type(results[1]) == "table" and running() then
				pcall(noteCastLuck, results[1], baitId)
			end
			return table.unpack(results, 1, results.n)
		end
		Net.invoke = wrapper
		hubCleanup(function()
			if Net.invoke == wrapper then
				Net.invoke = original
			end
		end)
	end
end

local function luckMaxedWith(mult)
	if not luckSeen.base or not luckSeen.biome or os.clock() - luckSeen.at > 300 or type(Config.LuckMaxed) ~= "function" then
		return nil
	end
	local ok, maxed = pcall(Config.LuckMaxed, luckSeen.biome, luckSeen.base * (mult or 1))
	if not ok then
		return nil
	end
	return maxed == true
end
STATE.luckMaxedWith = luckMaxedWith

function STATE.luckText()
	local maxed = luckMaxedWith(1)
	if maxed == nil then
		return nil
	end
	local sea = tostring(luckSeen.biome.Name or luckSeen.biome.Id)
	if maxed then
		return "Luck maxed in " .. sea .. " even without bait: luck baits are kept"
	end
	return "Luck not maxed in " .. sea .. " yet: using luck baits"
end

local function keptPotions()
	local list = {}
	for entry in string.gmatch(tostring(attr("Potions") or ""), "[^,]+") do
		local id, count = string.match(entry, "^([%w_]+)=(%d+)$")
		if id and tonumber(count) and tonumber(count) > 0 then
			list[id] = tonumber(count)
		end
	end
	return list
end

-- The Sea Beast a Kaiju Potion helps most: the biggest jump in value.
local function kaijuTarget()
	local best, bestGain = nil, 0
	for _, beast in ipairs(beasts()) do
		if type(beast) == "table" and (beast.S == "pen" or beast.S == "store") then
			local okNow, now = pcall(Config.BeastValue, beast.K, beast.M)
			local okK, after = pcall(Config.BeastValue, beast.K, "Kaiju")
			local gain = (okK and tonumber(after) or 0) - (okNow and tonumber(now) or 0)
			if gain > bestGain then
				best, bestGain = beast, gain
			end
		end
	end
	return best, bestGain
end

local function stepPotions()
	if STATE.autoPotions ~= true or os.clock() < ghost.potionAt or Cast.busy() then
		return
	end
	ghost.potionAt = os.clock() + 20
	local kept = keptPotions()
	local holdLuck = luckMaxedWith(baitLuckOf(attr("Bait"))) == true
	if not holdLuck and (kept.Luck or 0) > 0 and (tonumber(attr("LuckBoostEnds")) or 0) < Workspace:GetServerTimeNow() then
		local ok, message = call("Lair", "use", "Luck")
		if ok == true then
			notify("Luck Potion", "x2 luck for 15 min")
		elseif type(message) == "string" then
			noteActivity("Luck Potion: " .. message)
		end
	end
	if (kept.Kaiju or 0) > 0 then
		local beast = kaijuTarget()
		if beast then
			local ok, message = call("Lair", "use", "Kaiju", beast.Id)
			if ok == true then
				stats.kaiju += 1
				notify("Kaiju Potion", beastName(beast) .. " is KAIJU now (x25 cash)")
			elseif type(message) == "string" then
				noteActivity("Kaiju Potion: " .. message)
				ghost.potionAt = os.clock() + 120
			end
		end
	end
end

-- Fusion Machine: 5 of the same Sea Beast with the same mutation become one
-- with a better mutation (Golden > Ruby > Diamond > Rainbow > Omnipotent >
-- Kaiju). Same groups the game's own Fusion menu offers.
local function fusionGroups()
	local groups, list = {}, {}
	local need = tonumber(Config.Fusion and Config.Fusion.Need) or 5
	for _, beast in ipairs(beasts()) do
		local info = type(beast) == "table" and Config.BeastById[beast.K]
		if info and not info.Exclusive and not info.BestTimes and not beast.L and (beast.S == "pen" or beast.S == "store") then
			local okTraits, traits = pcall(Config.TraitsOf, beast.M or "")
			traits = okTraits and traits or nil
			if not traits or not traits.Shiny then
				local mid = traits and traits.Id or ""
				local key = beast.K .. "|" .. mid
				local group = groups[key]
				if not group then
					group = { N = 0, K = beast.K, Mid = mid }
					groups[key] = group
					table.insert(list, group)
				end
				group.N += 1
			end
		end
	end
	local ready = {}
	for _, group in ipairs(list) do
		local okOdds, odds = pcall(Config.FusionOdds, group.Mid)
		if group.N >= need and okOdds and odds ~= nil then
			table.insert(ready, group)
		end
	end
	return ready
end
STATE.fusionGroups = fusionGroups

local function fusionSpot()
	local stands = hubPart("Stands")
	local machine = stands and stands:FindFirstChild("FusionMachine")
	local spot = machine and machine:FindFirstChild("PromptSpot")
	if spot and spot:IsA("BasePart") then
		return spot.Position
	end
	return machine and machine:GetPivot().Position or nil
end

local function stepFuse()
	if STATE.autoFuse ~= true or os.clock() < ghost.fuseAt or Cast.busy() or carried() then
		return false
	end
	ghost.fuseAt = os.clock() + 20
	local ready = fusionGroups()
	if #ready == 0 then
		return false
	end
	local spot = fusionSpot()
	local _, root = character()
	if not spot or not root then
		return false
	end
	if isTraining() then
		send("StopTraining")
		task.wait(0.6)
	end
	STATE.status = "Fusing Sea Beasts"
	root.AssemblyLinearVelocity = Vector3.zero
	root.CFrame = CFrame.new(spot + Vector3.new(0, 3, 4))
	task.wait(0.6)
	local fused = 0
	for _, group in ipairs(ready) do
		if not running() then
			break
		end
		local ok, message = call("Fusion", "Fuse", group.K, group.Mid)
		for _ = 1, 4 do
			-- The machine takes one fusion at a time; wait for it and try again.
			if ok or message ~= "One at a time!" or not running() then
				break
			end
			task.wait(2.5)
			ok, message = call("Fusion", "Fuse", group.K, group.Mid)
		end
		if ok then
			fused += 1
			stats.fused += 1
			local okName, name = pcall(Config.BeastName, group.K)
			noteActivity("Fused 5 " .. (group.Mid ~= "" and (group.Mid .. " ") or "") .. tostring(okName and name or group.K))
		elseif type(message) == "string" and message ~= "stopped" then
			noteActivity("Fusion: " .. message)
			ghost.fuseAt = os.clock() + 120
			break
		end
		task.wait(2.5)
	end
	if fused > 0 then
		notify("Fusion Machine", "Fused " .. fused .. " group" .. (fused == 1 and "" or "s"))
		send("FillPen")
	end
	fish.nextCast = os.clock() + 0.3
	fish.nextStart = 0
	return true
end

-- Prestige (off by default): resets your run for permanent cash, luck and
-- training boosts and keeps your best Sea Beasts.
local function stepPrestige()
	if STATE.autoPrestige ~= true or attr("PrestigeReady") ~= true or os.clock() < ghost.prestigeAt or Cast.busy() then
		return
	end
	ghost.prestigeAt = os.clock() + 60
	-- The game won't prestige mid-training ("Busy: training").
	if isTraining() then
		send("StopTraining")
		task.wait(0.8)
	end
	local ok, message = call("Prestige", "go")
	if ok then
		stats.prestiges += 1
		notify("Prestiged", "Level " .. tostring(attr("Prestige") or ""))
	elseif type(message) == "string" then
		noteActivity("Prestige: " .. message)
	end
end

-- Fishing, training and the Treasury take turns when more than one is on.
-- Admin Abuse (Update 5) -------------------------------------------------------
-- The game now runs Admin Abuse by itself: a show of about 50 minutes
-- (workspace AutoAbusePhase = "live" until AutoAbuseEndsAt). The host turns on
-- storms (Egg, Shiny, Kaiju, Galaxy, Meteor Shower, Thunderstorm, Singularity),
-- Server Luck, x2 Mutations, Secret Cast Rush and sometimes a finale boss that
-- every catch hits. Players can buy Server Luck and the boosts too. All of it
-- pays off by casting in the lane, so Play Admin Abuse fishes non-stop then.
local abuse = { wasOn = false, castsAtStart = 0 }
STATE.abuse = abuse

local function liveBoosts()
	local now = Workspace:GetServerTimeNow()
	local list = {}
	local luckEnds = tonumber(Workspace:GetAttribute("ServerLuckEnds")) or 0
	if luckEnds > now then
		table.insert(list, { name = "x" .. tostring(Workspace:GetAttribute("ServerLuck") or 2) .. " Server Luck", left = luckEnds - now })
	end
	for _, boost in ipairs(type(Config.ServerBoosts) == "table" and Config.ServerBoosts or {}) do
		local ends = tonumber(Workspace:GetAttribute(tostring(boost.Key) .. "ServerEnds")) or 0
		if ends > now then
			table.insert(list, { name = tostring(boost.Title or boost.Key), left = ends - now })
		end
	end
	for id, event in pairs(type(Config.EventById) == "table" and Config.EventById or {}) do
		if id ~= "PirateRaid" then
			local ends = tonumber(Workspace:GetAttribute(tostring(id) .. "Ends")) or 0
			if ends > now then
				table.insert(list, { name = tostring(event.Name or id), left = ends - now })
			end
		end
	end
	if Workspace:GetAttribute("FinaleId") ~= nil then
		table.insert(list, { name = "Finale boss (every catch hits it)", left = 0 })
	end
	table.sort(list, function(a, b)
		return a.left > b.left
	end)
	return list
end
STATE.liveBoosts = liveBoosts

local function abuseLive()
	if Workspace:GetAttribute("AutoAbusePhase") ~= "live" then
		return false, 0
	end
	local ends = tonumber(Workspace:GetAttribute("AutoAbuseEndsAt")) or 0
	return ends == 0 or ends > Workspace:GetServerTimeNow(), math.max(0, ends - Workspace:GetServerTimeNow())
end
STATE.abuseLive = abuseLive

local function clockText(seconds)
	seconds = math.max(0, math.floor(seconds))
	if seconds >= 3600 then
		return string.format("%d:%02d:%02d", seconds // 3600, seconds % 3600 // 60, seconds % 60)
	end
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

function STATE.abuseText()
	local live, left = abuseLive()
	local lines = {}
	if live then
		local host = Workspace:GetAttribute("AutoAbuseHostName")
		table.insert(lines, "ADMIN ABUSE IS LIVE" .. (left > 0 and (" · ends in " .. clockText(left)) or "") .. (type(host) == "string" and host ~= "" and (" · host " .. host) or ""))
	else
		table.insert(lines, "No Admin Abuse right now (the game runs it by itself now and then)")
	end
	for _, boost in ipairs(liveBoosts()) do
		table.insert(lines, boost.left > 0 and (boost.name .. " · " .. clockText(boost.left)) or boost.name)
	end
	return table.concat(lines, "\n")
end

-- True while Play Admin Abuse should take over: abuse is live, or any boost
-- or storm is on.
local function abuseTime()
	if STATE.playAbuse ~= true or STATE.autoFish ~= true then
		return false
	end
	return abuseLive() or #liveBoosts() > 0
end

local function legendReach()
	if type(Config.LegendReach) ~= "function" then
		return nil
	end
	local ok, biome = pcall(Config.LegendReach, { LegendStrength = attr("LegendStrength") })
	return ok and type(biome) == "table" and biome or nil
end
STATE.legendReach = legendReach

local function legendNeedsTraining()
	if STATE.autoLegends ~= true or not inLegends() or not Config.Legend then
		return false
	end
	local reach = legendReach()
	local list = Config.Legend.Biomes
	local last = type(list) == "table" and list[#list] or nil
	return reach ~= nil and last ~= nil and reach.Id ~= last.Id
end

local function phaseList()
	local list = {}
	if STATE.autoFish == true then
		table.insert(list, "fish")
	end
	if STATE.autoTrain == true or legendNeedsTraining() then
		table.insert(list, "train")
	end
	if STATE.autoLair == true and lairOpen() then
		table.insert(list, "dive")
	end
	if STATE.autoFrozen == true and Config.Frozen and Config.FrozenOn == true then
		table.insert(list, "frost")
	end
	return list
end

local function phaseLength(phase)
	local split = SPLITS[STATE.split] or SPLITS["Mostly fish"]
	if phase == "fish" then
		return split[1]
	elseif phase == "train" then
		return split[2]
	elseif phase == "frost" then
		-- Once Ice Gramps nets for you, a short visit sells his cooler.
		local fisher = STATE.frost and STATE.frost.state and STATE.frost.state.Fisher
		if type(fisher) == "table" and fisher.Hired == true and STATE.frost.allBought == true then
			return 60
		end
		return (tonumber(string.match(tostring(STATE.frozenTime), "%d+")) or 5) * 60
	end
	return tonumber(string.match(tostring(STATE.lairTime), "%d+")) or 60
end

local function currentPhase()
	local list = phaseList()
	if #list == 0 then
		return "none"
	end
	if #list == 1 then
		fish.phase = list[1]
		return fish.phase
	end
	local index = table.find(list, fish.phase)
	if (not index or os.clock() >= fish.phaseUntil) and not Cast.busy() then
		fish.phase = list[(index or 0) % #list + 1]
		fish.phaseUntil = os.clock() + phaseLength(fish.phase)
	end
	return fish.phase
end

-- Frozen Depths timer: how long the Frozen turn has left, or how long until
-- the next one (the turns go round in order: fish, train, Treasury, Frozen).
function fish.frozenTimer()
	if STATE.autoFrozen ~= true or not Config.Frozen or Config.FrozenOn ~= true then
		return nil
	end
	local list = phaseList()
	local at = table.find(list, fish.phase)
	local frostAt = table.find(list, "frost")
	if not frostAt then
		return nil
	end
	local left = math.max(0, fish.phaseUntil - os.clock())
	if #list == 1 then
		return "now", nil
	end
	if fish.phase == "frost" and at then
		return "now", left
	end
	if not at then
		return "next", nil
	end
	local wait = left
	local index = at
	while true do
		index = index % #list + 1
		if index == frostAt then
			break
		end
		wait += phaseLength(list[index])
	end
	return "next", wait
end

function fish.frozenTimerText()
	local kind, seconds = fish.frozenTimer()
	if kind == "now" then
		return seconds and ("FROZEN DEPTHS  " .. clockText(seconds) .. " left") or "FROZEN DEPTHS  (only turn on)"
	elseif kind == "next" then
		return seconds and ("NEXT FROZEN DEPTHS TRIP IN  " .. clockText(seconds)) or "NEXT FROZEN DEPTHS TRIP SOON"
	end
	return nil
end
STATE.frozenTimerText = fish.frozenTimerText

-- Sea of Legends (Update 5) ---------------------------------------------------
-- World 2, entered through the rune gate (Prestige 1 or 20T Power). It has its
-- own four seas, Legend Coins, Legend bars (Legend Level), a Legend pen and the
-- Rod Mastery tree. The same Cast/StartTraining/FillPen remotes work there;
-- bars, pen and mastery are bought on the Legends remote with Legend Coins.
local legend = { nextTravel = 0, movedIn = false, nextBuy = 0, block = {} }
STATE.legend = legend

local function legendUnlocked()
	if type(Config.LegendUnlocked) ~= "function" then
		return false
	end
	local ok, yes = pcall(Config.LegendUnlocked, { Prestige = attr("Prestige"), Power = attr("Power") })
	return ok and yes == true
end

-- Things that only happen in the main world: Admin Abuse fishing, Pirate Raids
-- and Treasury dives. The hub pops back for them and returns after.
local function legendWanted(playing)
	if STATE.autoLegends ~= true or not legendUnlocked() then
		return false
	end
	if playing then
		return false
	end
	if STATE.autoGhostSea == true and raidState() then
		return false
	end
	local phase = currentPhase()
	return phase ~= "dive" and phase ~= "frost"
end

local function stepLegendTravel(playing)
	if inFrozen() then
		return false
	end
	local here = inLegends()
	local want = legendWanted(playing)
	if want == here or os.clock() < legend.nextTravel then
		return false
	end
	-- You walked in yourself with Farm Sea of Legends off: stay.
	if here and STATE.autoLegends ~= true and not legend.movedIn then
		return false
	end
	if Cast.busy() or carried() then
		return false
	end
	if isTraining() then
		send("StopTraining")
		task.wait(0.6)
	end
	legend.nextTravel = os.clock() + 10
	STATE.status = want and "Going to the Sea of Legends" or "Back to the hub"
	STATE.detail = ""
	local ok, message = legendCall(want and "Go" or "Back")
	if ok then
		legend.movedIn = want
		fish.nextCast = os.clock() + 1.5
		fish.nextStart = 0
		hunt.pickAt = 0
		noteActivity(want and "Went to the Sea of Legends" or "Back to the hub from the Sea of Legends")
	else
		legend.nextTravel = os.clock() + 60
		noteActivity("Sea of Legends: " .. tostring(message or "the game said no"))
	end
	return true
end

local function masteryLevels()
	local levels = {}
	local nodes = Config.Legend and Config.Legend.Mastery and Config.Legend.Mastery.Nodes or {}
	for _, node in ipairs(nodes) do
		levels[node.Id] = math.floor(tonumber(attr("Mastery" .. node.Id)) or 0)
	end
	return levels, nodes
end

-- Legend Coins buy, cheapest first: Legend bars (more Legend XP per rep),
-- Legend pen slots and the Rod Mastery tree (Luck, Mutation and Size luck,
-- plus a better Legend bait every few levels).
local function stepLegendBuy()
	if STATE.autoBuyLegend ~= true or not Config.Legend or os.clock() < legend.nextBuy then
		return
	end
	legend.nextBuy = os.clock() + 1
	if not inLegends() and not legendUnlocked() then
		return
	end
	local coins = tonumber(attr("LegendCoins")) or 0
	local options = {}
	local function add(kind, label, price, buy)
		if price and price <= coins and (legend.block[kind] or 0) < os.clock() then
			table.insert(options, { kind = kind, label = label, price = price, buy = buy })
		end
	end
	local bars = Config.Legend.Bars and Config.Legend.Bars.Tiers or {}
	local barTier = math.floor(tonumber(attr("LegendBarTier")) or 0)
	local bar = bars[barTier + 1]
	if bar then
		add("Bar", tostring(bar.Name or "Legend bar"), tonumber(bar.Price), function()
			return legendCall("Bar")
		end)
	end
	if type(Config.LegendPenPrice) == "function" then
		local ok, price = pcall(Config.LegendPenPrice, { LegendPenTier = attr("LegendPenTier") })
		if ok and tonumber(price) then
			add("Pen", "Bigger Legend pen", tonumber(price), function()
				return legendCall("Pen")
			end)
		end
	end
	if type(Config.MasteryPrice) == "function" then
		local levels, nodes = masteryLevels()
		for _, node in ipairs(nodes) do
			local ok, price = pcall(Config.MasteryPrice, { Mastery = levels }, node.Id)
			if ok and tonumber(price) then
				add("Mastery" .. node.Id, "Rod Mastery: " .. tostring(node.Name or node.Id), tonumber(price), function()
					return legendCall("Mastery", node.Id, 1)
				end)
			end
		end
	end
	if #options == 0 then
		return
	end
	table.sort(options, function(a, b)
		return a.price < b.price
	end)
	local pick = options[1]
	local ok, message = pick.buy()
	if ok then
		stats.bought += 1
		notify("Bought " .. pick.label, shortNumber(pick.price) .. " Legend Coins")
		legend.nextBuy = os.clock() + 0.4
	else
		legend.block[pick.kind] = os.clock() + 60
		if type(message) == "string" then
			noteActivity(pick.label .. ": " .. message)
		end
	end
end

function STATE.legendText()
	if not Config.Legend then
		return "Not in this server yet"
	end
	local lines = {}
	if inLegends() then
		lines[#lines + 1] = "You're in the Sea of Legends"
	elseif legendUnlocked() then
		lines[#lines + 1] = "Unlocked: you're in the main sea"
	else
		local ok, why = pcall(Config.LegendGateWhy)
		lines[#lines + 1] = "Locked. " .. (ok and tostring(why) or "Needs Prestige 1 or 20T Power")
	end
	lines[#lines + 1] = "Legend Coins " .. shortNumber(tonumber(attr("LegendCoins")) or 0)
		.. "  ·  Legend Level " .. tostring(attr("LegendStrength") or 0)
	local reach = legendReach()
	if reach then
		local list = Config.Legend.Biomes
		local last = list[#list]
		lines[#lines + 1] = "Your cast reaches " .. tostring(reach.Name or reach.Id)
			.. (last and reach.Id ~= last.Id and (STATE.autoLegends == true and ": training to reach " .. tostring(last.Name) or "") or " (the last sea)")
	end
	local index = type(gameState().Index) == "table" and gameState().Index or {}
	local found = {}
	for _, biome in ipairs(Config.Legend.Biomes or {}) do
		local got, all = 0, 0
		for _, beast in ipairs(type(biome.Beasts) == "table" and biome.Beasts or {}) do
			all += 1
			if index[beast.Id] then
				got += 1
			end
		end
		found[#found + 1] = tostring(biome.Name or biome.Id) .. " " .. got .. "/" .. all
	end
	if #found > 0 then
		lines[#lines + 1] = "Index: " .. table.concat(found, ", ")
	end
	local bars = Config.Legend.Bars and Config.Legend.Bars.Tiers or {}
	local barTier = math.floor(tonumber(attr("LegendBarTier")) or 0)
	local bar = bars[barTier]
	lines[#lines + 1] = "Bar " .. (bar and tostring(bar.Name) or "none yet") .. " (" .. barTier .. "/" .. #bars .. ")"
		.. "  ·  Pen " .. tostring(attr("LegendPenSlots") or "?") .. " slots"
	local levels, nodes = masteryLevels()
	local parts = {}
	for _, node in ipairs(nodes) do
		parts[#parts + 1] = tostring(node.Id) .. " " .. tostring(levels[node.Id] or 0) .. "/" .. tostring(node.Max or 10)
	end
	if #parts > 0 then
		lines[#lines + 1] = "Rod Mastery: " .. table.concat(parts, ", ")
	end
	return table.concat(lines, "\n")
end

-- Frozen Depths (Update 5) ----------------------------------------------------
-- An ice cave (workspace.FrozenCavern, player attribute InFrozen). Stand at
-- your ice hole and "Net" (every ~4 s): fish go in your bag, now and then a
-- Frozen Sea Beast (yours to keep), a relic or the Leviathan. Fish sell for
-- Frost Coins at the SELL FISH counter. Frost Coins buy drills (deeper ice,
-- more coins per net), Ice Gramps (nets for you, even offline, into a cooler
-- you sell) and the Frost Shop (Kaiju Potions, Rainbow Worms, Jackpot Baits).
-- Relics open the Sanctuary, whose pool nets more.
local frost = { state = nil, stateAt = 0, fetching = false, nextGo = 0, nextNet = 0, nextBuy = 0, netsSinceSell = 0, movedIn = false, block = {}, allBought = false, lastCall = 0 }
STATE.frost = frost

local function frozenCall(...)
	if not running() then
		return nil, "stopped"
	end
	-- "Back" has been seen to hang: never wait on the game for more than 12 s.
	local packed = table.pack(...)
	local done, a, b = false, nil, nil
	task.spawn(function()
		local ok, r1, r2 = pcall(Net.invoke, "Frozen", table.unpack(packed, 1, packed.n))
		if ok then
			a, b = r1, r2
		else
			b = tostring(r1)
		end
		done = true
	end)
	local started = os.clock()
	while not done and os.clock() - started < 12 do
		task.wait(0.1)
	end
	frost.lastCall = os.clock()
	elevate()
	return a, b
end

-- Some Frozen calls (Sell, Place) get no answer at all when they come too soon
-- after another one: leave a gap, and ask again if the game stays quiet.
local function frozenCallSpaced(...)
	local reply, message
	for try = 1, 3 do
		local gap = 1.6 - (os.clock() - frost.lastCall)
		if gap > 0 then
			task.wait(gap)
		end
		reply, message = frozenCall(...)
		if reply ~= nil or not running() then
			break
		end
		task.wait(try)
	end
	return reply, message
end

local function frozenState(force)
	if not force and frost.state and os.clock() - frost.stateAt < 3 then
		return frost.state
	end
	local state = frozenCall("State")
	if type(state) == "table" then
		frost.state = state
		frost.stateAt = os.clock()
	end
	return frost.state
end

local function frozenWhy(reply, fallback)
	if type(reply) == "table" and reply.Why then
		return tostring(reply.Why)
	end
	return tostring(fallback or "the game said no")
end

local function cavern()
	return Workspace:FindFirstChild("FrozenCavern")
end

local function standAt(part, offset)
	local _, root = character()
	if not root or not part then
		return false
	end
	local pos = part:IsA("BasePart") and part.Position or part:GetPivot().Position
	local target = pos + (offset or Vector3.new(0, 3, 4))
	if (root.Position - target).Magnitude > 3 then
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = CFrame.new(target)
		task.wait(0.4)
	end
	return true
end

local function netSpotPart(state)
	local cave = cavern()
	if not cave then
		return nil
	end
	if state.Open == true then
		local sanctuary = cave:FindFirstChild("Sanctuary")
		local pool = sanctuary and sanctuary:FindFirstChild("Pool", true)
		if pool then
			return pool
		end
	end
	local holes = cave:FindFirstChild("Holes")
	local hole = state.Hole and holes and holes:FindFirstChild("Hole" .. tostring(state.Hole))
	return hole and hole:FindFirstChild("Water", true) or nil
end

local function frozenSell(state)
	local bag = type(state.Bag) == "table" and tonumber(state.Bag.Value) or 0
	local fisher = type(state.Fisher) == "table" and state.Fisher or {}
	if bag <= 0 and (tonumber(fisher.Fish) or 0) <= 0 and (tonumber(fisher.Value) or 0) <= 0 then
		return false
	end
	local cave = cavern()
	local marks = cave and cave:FindFirstChild("Marks")
	local counter = marks and marks:FindFirstChild("Sell")
	if not counter then
		return false
	end
	STATE.status = "Frozen Depths"
	STATE.detail = "Selling fish at SELL FISH"
	standAt(counter, Vector3.new(0, 3, 0))
	local reply = frozenCallSpaced("Sell")
	frost.netsSinceSell = 0
	frost.stateAt = 0
	if type(reply) == "table" and reply.Ok then
		local got = tonumber(reply.Coins) or 0
		local count = tonumber(reply.Count) or 0
		noteActivity(got > 0 and ("Sold " .. shortNumber(count) .. " fish for " .. shortNumber(got) .. " Frost Coins") or "Sold fish at SELL FISH")
	elseif reply == nil then
		-- No answer in time: try again after a few more nets.
		frost.netsSinceSell = 10
	else
		noteActivity("Frozen Depths sell: " .. frozenWhy(reply))
	end
	return true
end

local function frozenBuy(state)
	if STATE.autoBuyFrozen ~= true or os.clock() < frost.nextBuy then
		return false
	end
	frost.nextBuy = os.clock() + 2
	local frozen = Config.Frozen
	local coins = tonumber(state.Coins) or 0
	local fisher = type(state.Fisher) == "table" and state.Fisher or {}
	local drills = type(frozen.Drills) == "table" and frozen.Drills or {}
	local drillTier = tonumber(state.Drill) or 1
	local nextDrill = drills[drillTier + 1]
	local options = {}
	if nextDrill and tonumber(nextDrill.Price) and (frost.block.Drill or 0) < os.clock() then
		table.insert(options, { kind = "Drill", label = tostring(nextDrill.Name or "Drill"), price = tonumber(nextDrill.Price) })
	end
	local hirePrice = type(frozen.Fisher) == "table" and tonumber(frozen.Fisher.Price) or nil
	if fisher.Hired ~= true and hirePrice and (frost.block.Hire or 0) < os.clock() then
		table.insert(options, { kind = "Hire", label = "Ice Gramps", price = hirePrice })
	end
	frost.allBought = nextDrill == nil and fisher.Hired == true
	if frost.allBought and STATE.frostShop ~= "Off" then
		local id = FROST_SHOP_IDS[STATE.frostShop]
		local item = id and frozen.ShopById and frozen.ShopById[id]
		if item and (frost.block["Shop" .. id] or 0) < os.clock() and type(Config.FrozenShopPrice) == "function" then
			local ok, price = pcall(Config.FrozenShopPrice, item, drillTier)
			if ok and tonumber(price) then
				table.insert(options, { kind = "Shop" .. id, label = tostring(item.Name or id), price = tonumber(price), id = id })
			end
		end
	end
	table.sort(options, function(a, b)
		return a.price < b.price
	end)
	local pick = options[1]
	if not pick or pick.price > coins then
		return false
	end
	local reply, message
	if pick.kind == "Hire" then
		local cave = cavern()
		local prompts = cave and cave:FindFirstChild("Prompts")
		standAt(prompts and prompts:FindFirstChild("GrampsPrompt"), Vector3.new(0, 0, 4))
		reply, message = frozenCallSpaced("Hire")
	elseif pick.kind == "Drill" then
		reply, message = frozenCallSpaced("Drill")
	else
		reply, message = frozenCallSpaced("Buy", pick.id)
	end
	local ok = reply == true or (type(reply) == "table" and reply.Ok == true)
	frozenState(true)
	if ok then
		stats.bought += 1
		-- The State reply can lag a moment behind: don't buy the same thing twice.
		frost.block[pick.kind] = os.clock() + 20
		if pick.kind == "Hire" and type(frost.state) == "table" and type(frost.state.Fisher) == "table" then
			frost.state.Fisher.Hired = true
		end
		notify("Bought " .. pick.label, shortNumber(pick.price) .. " Frost Coins")
	else
		frost.block[pick.kind] = os.clock() + (pick.kind:sub(1, 4) == "Shop" and 600 or 60)
		noteActivity(pick.label .. ": " .. frozenWhy(reply, message))
	end
	return true
end

-- The Leviathan bites now and then: the game plays a ring game, then asks the
-- server for the catch. Give it a fight's worth of time first.
local function frozenLeviathan()
	STATE.status = "Frozen Depths"
	STATE.detail = "The Leviathan is on the line!"
	notify("Leviathan!", "Fighting it")
	task.wait(8)
	for _ = 1, 3 do
		local reply = frozenCall("Levi", true)
		if type(reply) == "table" and reply.Ok then
			local name = type(reply.Leviathan) == "table" and (reply.Leviathan.Name or reply.Leviathan.Beast) or "the Leviathan"
			notify("Caught " .. tostring(name), "From the Frozen Depths")
			noteActivity("Caught " .. tostring(name) .. " in the Frozen Depths")
			return
		end
		task.wait(2)
	end
	frozenCall("Levi", false)
	noteActivity("The Leviathan got away: it's still on your line for the Sanctuary pool")
end

local function stepFrozen()
	if not Config.Frozen or Config.FrozenOn ~= true then
		STATE.status = "Frozen Depths"
		STATE.detail = "Not in this server"
		return
	end
	if not inFrozen() then
		if Cast.busy() then
			stepFish()
			STATE.detail = "Finishing the cast first"
			return
		end
		STATE.status = "Frozen Depths"
		-- The canoe leaves from the main hub: come back from the Sea of Legends.
		if inLegends() then
			if handleCatch() then
				return
			end
			if os.clock() >= legend.nextTravel then
				if isTraining() then
					send("StopTraining")
					task.wait(0.6)
				end
				STATE.detail = "Leaving the Sea of Legends first"
				legend.nextTravel = os.clock() + 10
				local ok = legendCall("Back")
				if ok then
					legend.movedIn = false
				end
			end
			return
		end
		if os.clock() < frost.nextGo then
			STATE.detail = "Waiting to paddle out"
			return
		end
		if handleCatch() then
			return
		end
		if isTraining() then
			send("StopTraining")
			task.wait(0.8)
		end
		STATE.detail = "Paddling out"
		frost.nextGo = os.clock() + 15
		local ok, message = frozenCall("Go")
		if ok == true then
			frost.movedIn = true
			frost.netsSinceSell = 0
			noteActivity("Paddled out to the Frozen Depths")
			task.wait(2)
			frozenState(true)
		else
			frost.nextGo = os.clock() + 60
			noteActivity("Frozen Depths: " .. tostring(message or "can't paddle out right now"))
		end
		return
	end
	local state = frozenState()
	if type(state) ~= "table" then
		return
	end
	-- Relics found go on the Relic Gate (opens the Sanctuary).
	local unplaced = 0
	for id in pairs(type(state.Relics) == "table" and state.Relics or {}) do
		if not (type(state.Placed) == "table" and state.Placed[id]) then
			unplaced += 1
		end
	end
	if unplaced > 0 and (frost.block.Place or 0) < os.clock() then
		local cave = cavern()
		local marks = cave and cave:FindFirstChild("Marks")
		local door = marks and marks:FindFirstChild("Door")
		STATE.status = "Frozen Depths"
		STATE.detail = "Placing relics at the Relic Chamber"
		-- The game wants you at the Relic Chamber's door.
		standAt(door, Vector3.new(0, 3, 0))
		local reply = frozenCallSpaced("Place")
		frost.block.Place = os.clock() + 120
		if type(reply) == "table" and reply.Ok then
			noteActivity("Placed " .. unplaced .. " relic" .. (unplaced == 1 and "" or "s") .. " on the Relic Gate")
		else
			noteActivity("Relic Gate: " .. frozenWhy(reply))
		end
		frost.stateAt = 0
		return
	end
	-- Every 15 nets (and on the way home) the bag and Ice Gramps' cooler sell
	-- together: he adds fish every 12 s, so selling on "cooler not empty"
	-- would sell after every net.
	if frost.netsSinceSell >= 15 then
		if frozenSell(state) then
			return
		end
		frost.netsSinceSell = 1
	end
	if frozenBuy(state) then
		return
	end
	local spot = netSpotPart(state)
	if not spot then
		STATE.status = "Frozen Depths"
		STATE.detail = "No ice hole free right now"
		frozenState(true)
		return
	end
	if os.clock() < frost.nextNet then
		return
	end
	standAt(spot)
	frost.nextNet = os.clock() + 4.2
	STATE.status = "Frozen Depths"
	STATE.detail = (state.Open == true and "Netting at the Sanctuary pool" or "Netting at your ice hole") .. " · " .. shortNumber(tonumber(state.Coins) or 0) .. " Frost Coins"
	local reply = frozenCall("Net", state.Drill or 1)
	if type(reply) ~= "table" or not reply.Ok then
		frost.nextNet = os.clock() + 6
		frozenState(true)
		return
	end
	frost.netsSinceSell += 1
	stats.casts += 1
	if type(reply.Frozen) == "table" then
		local beast = reply.Frozen.Beast
		local id = type(beast) == "table" and (beast.Id or beast.K) or beast
		local okName, name = pcall(Config.BeastName, id)
		name = okName and name or (type(beast) == "table" and beast.Name) or tostring(id or "Sea Beast")
		noteActivity((reply.Frozen.New and "New Frozen " or "Frozen ") .. tostring(name) .. (reply.Frozen.New and "" or " (had it: +" .. shortNumber(tonumber(reply.Frozen.Coins) or 0) .. " Frost Coins)"))
	end
	if reply.Relic then
		local relic = reply.Relic
		local id = type(relic) == "table" and (relic.Id or relic.Name) or relic
		local info = type(Config.Frozen.RelicById) == "table" and Config.Frozen.RelicById[id]
		noteActivity("Found a relic: " .. tostring(type(info) == "table" and info.Name or type(relic) == "table" and relic.Name or id))
		frozenState(true)
	end
	if type(reply.Leviathan) == "table" and reply.Leviathan.Hook then
		frozenLeviathan()
	end
	frost.stateAt = 0
end

-- On-screen Frozen Depths timer, so you can see it without opening the menu.
do
	local gui, label
	local function build()
		gui = Instance.new("ScreenGui")
		gui.Name = "ZinoosFrozenTimer"
		gui.ResetOnSpawn = false
		gui.DisplayOrder = 50
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		local pill = Instance.new("Frame")
		pill.Name = "Pill"
		pill.Position = UDim2.new(0, 12, 0, 62)
		pill.Size = UDim2.fromOffset(0, 30)
		pill.AutomaticSize = Enum.AutomaticSize.X
		pill.BackgroundColor3 = Color3.fromRGB(14, 24, 38)
		pill.BackgroundTransparency = 0.2
		pill.Parent = gui
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = pill
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(150, 228, 255)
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
		label.TextColor3 = Color3.fromRGB(200, 240, 255)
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
	hubCleanup(function()
		if gui then
			gui:Destroy()
			gui = nil
		end
	end)
	task.spawn(function()
		while running() do
			local text = STATE.frozenTimer == true and fish.frozenTimerText() or nil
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

-- Leaves the cave when its turn is over (or for Admin Abuse / a Pirate Raid).
local function stepLeaveFrozen(playing)
	if not inFrozen() then
		return false
	end
	local stay = STATE.autoFrozen == true and not playing
		and not (STATE.autoGhostSea == true and raidState())
		and currentPhase() == "frost"
	if stay or os.clock() < frost.nextGo then
		return false
	end
	-- You paddled out yourself with Farm Frozen Depths off: stay.
	if STATE.autoFrozen ~= true and not frost.movedIn then
		return false
	end
	local state = frozenState(true)
	if type(state) == "table" and frozenSell(state) then
		task.wait(0.3)
	end
	STATE.status = "Frozen Depths"
	STATE.detail = "Paddling home"
	frost.nextGo = os.clock() + 10
	local ok = frozenCall("Back")
	if ok == true then
		frost.movedIn = false
		fish.nextCast = os.clock() + 1.5
		fish.nextStart = 0
		hunt.pickAt = 0
		noteActivity("Paddled home from the Frozen Depths")
	else
		frost.nextGo = os.clock() + 30
	end
	return true
end

function STATE.frozenText()
	if not Config.Frozen or Config.FrozenOn ~= true then
		return "Not in this server yet"
	end
	if not frost.fetching and os.clock() - frost.stateAt > 30 then
		frost.fetching = true
		task.spawn(function()
			pcall(frozenState, true)
			frost.fetching = false
		end)
	end
	local state = frost.state
	if type(state) ~= "table" then
		return "Checking..."
	end
	local lines = {}
	lines[#lines + 1] = inFrozen() and "You're in the Frozen Depths" or "You're not in the Frozen Depths"
	local kind, seconds = fish.frozenTimer()
	if kind == "now" and seconds then
		lines[#lines + 1] = "Frozen turn: " .. clockText(seconds) .. " left"
	elseif kind == "next" and seconds then
		lines[#lines + 1] = "Next Frozen trip in " .. clockText(seconds)
	end
	local drills = Config.Frozen.Drills or {}
	local drill = drills[tonumber(state.Drill) or 1]
	lines[#lines + 1] = "Frost Coins " .. shortNumber(tonumber(state.Coins) or 0) .. "  ·  " .. tostring(drill and drill.Name or "Drill") .. " (" .. tostring(state.Drill or 1) .. "/" .. #drills .. ")"
	local fisher = type(state.Fisher) == "table" and state.Fisher or {}
	if fisher.Hired == true then
		lines[#lines + 1] = "Ice Gramps: " .. tostring(fisher.Nets or 0) .. "/" .. tostring(fisher.Cap or "?") .. " nets in his cooler"
	else
		lines[#lines + 1] = "Ice Gramps not hired yet (" .. shortNumber(tonumber(Config.Frozen.Fisher and Config.Frozen.Fisher.Price) or 0) .. " Frost Coins)"
	end
	local relics, placed = 0, 0
	for _ in pairs(type(state.Relics) == "table" and state.Relics or {}) do
		relics += 1
	end
	for _ in pairs(type(state.Placed) == "table" and state.Placed or {}) do
		placed += 1
	end
	local got = 0
	for _ in pairs(type(state.Got) == "table" and state.Got or {}) do
		got += 1
	end
	lines[#lines + 1] = "Frozen Sea Beasts " .. got .. "  ·  Relics found " .. relics .. ", placed " .. placed .. "/" .. #(Config.Frozen.Relics or {}) .. (state.Open == true and " (Sanctuary open)" or "") .. "  ·  Leviathans " .. tostring(state.Levi or 0)
	return table.concat(lines, "\n")
end

local function stepMain()
	applyPerfect()
	-- Admin Abuse and boosts: fish the lane non-stop. Ghost Sea catches,
	-- training and the Treasury get none of the luck, so they wait.
	local playing = abuseTime()
	STATE.abusePlaying = playing
	if stepLeaveFrozen(playing) then
		return
	end
	if inFrozen() and STATE.autoFrozen == true and not playing and currentPhase() == "frost" then
		stepFrozen()
		return
	end
	if stepLegendTravel(playing) then
		return
	end
	if playing ~= abuse.wasOn then
		abuse.wasOn = playing
		hunt.pickAt = 0
		if playing then
			abuse.castsAtStart = stats.casts
			notify("Admin Abuse", "Fishing non-stop while it lasts")
			noteActivity("Admin Abuse / boost on: fishing non-stop")
		else
			stats.abuseCasts += math.max(0, stats.casts - abuse.castsAtStart)
			noteActivity("Admin Abuse over: back to normal")
		end
	end
	if playing then
		if aboardGhost() then
			if leaveGhost() then
				return
			end
		elseif inLair() then
			if os.clock() >= lair.nextLeave then
				lair.nextLeave = os.clock() + 3
				STATE.status = "Leaving the Treasury"
				call("Lair", "leave")
			end
			return
		else
			if stepFuse() then
				return
			end
			stepPotions()
			if stepSellTrip() then
				return
			end
			stepFish()
			return
		end
	end
	-- Pirate Raid: the Ghost Sea comes first while it is on.
	if STATE.autoGhostSea == true and raidState() and not inLair() then
		if stepGhost() then
			return
		end
	elseif aboardGhost() and not raidState() and STATE.autoGhostSea == true then
		if leaveGhost() then
			return
		end
	end
	if aboardGhost() then
		STATE.status = "On the Ghost Sea"
		STATE.detail = STATE.autoGhostSea == true and "Waiting to board" or "Auto Ghost Sea is off"
		return
	end
	if stepFuse() then
		return
	end
	stepPotions()
	stepPrestige()
	local phase = currentPhase()
	if phase ~= "dive" and stepLeaveLair() then
		return
	end
	if phase ~= "dive" and stepSellTrip() then
		return
	end
	if phase == "fish" or (phase == "dive" and inLegends()) then
		stepFish()
	elseif phase == "train" then
		stepTrain()
	elseif phase == "dive" then
		stepLair()
	elseif phase == "frost" then
		stepFrozen()
	else
		STATE.status = "Idle"
		STATE.detail = "Auto Fish, Auto Train and Auto Treasury are off"
	end
end

-- Shop.
local function rodPrice(index)
	local rod = Config.Rods[index]
	if not rod then
		return nil
	end
	if type(rod.FixedPrice) == "number" then
		return rod.FixedPrice
	end
	-- The late rods (Rocket and up) cost their listed Price, far above the curve.
	local ok, price = pcall(Config.RodPrice, index)
	local curve = ok and tonumber(price) or nil
	local listed = tonumber(rod.Price)
	if curve and listed then
		return math.max(curve, listed)
	end
	return curve or listed
end

local function nextRod()
	local owned = gameState().OwnedRods
	owned = type(owned) == "table" and owned or {}
	local best = 0
	for index, rod in ipairs(Config.Rods) do
		if owned[rod.Id] then
			best = index
		end
	end
	local rod = Config.Rods[best + 1]
	if not rod then
		return nil
	end
	return rod, rodPrice(best + 1)
end

-- Something in Update 5 (prestige or the free rod trial) can leave you holding
-- the Wooden Rod (luck x1) while you own far better ones. Equip works any time,
-- even mid-cast. A trial rod that is better than yours is left alone.
local function rodLuck(id, owned)
	local ok, luck = pcall(Config.RodLuckFor, id, owned)
	return ok and tonumber(luck) or 0
end

local function stepBestRod()
	if (STATE.autoFish ~= true and STATE.autoBuyRod ~= true) or os.clock() < (fish.nextRodCheck or 0) then
		return
	end
	fish.nextRodCheck = os.clock() + 5
	local state = gameState()
	local owned = type(state.OwnedRods) == "table" and state.OwnedRods or nil
	if not owned then
		return
	end
	local best, bestLuck
	for _, rod in ipairs(Config.Rods) do
		if owned[rod.Id] then
			local luck = rodLuck(rod.Id, owned)
			if not bestLuck or luck > bestLuck then
				best, bestLuck = rod, luck
			end
		end
	end
	local current = attr("Rod") or state.Rod
	if best and current ~= best.Id and rodLuck(current, owned) < bestLuck then
		local ok = call("Equip", "Rod", best.Id)
		if ok then
			notify("Equipped your best rod", tostring(best.Name or best.Id))
			noteActivity("Was holding the " .. tostring(current) .. " rod, switched to " .. tostring(best.Name or best.Id))
		else
			fish.nextRodCheck = os.clock() + 30
		end
	end
end

local function nextPen()
	local tier = tonumber(attr("PenTier")) or 1
	local row = type(Config.PenTiers) == "table" and Config.PenTiers[tier + 1] or nil
	return row, row and tonumber(row.Price)
end

local function nextBar()
	local tier = tonumber(attr("BarTier")) or 0
	local row = type(Config.BarTiers) == "table" and Config.BarTiers[tier + 1] or nil
	if not row then
		return nil
	end
	-- Like the rods, the late bars (Rocket Bar and up) cost their listed Price.
	local ok, price = pcall(Config.BarPrice, tier + 1)
	local curve = ok and tonumber(price) or nil
	local listed = tonumber(row.Price)
	if curve and listed then
		return row, math.max(curve, listed)
	end
	return row, curve or listed
end

local function stepBuy()
	if os.clock() < fish.nextBuy then
		return
	end
	-- One purchase used to wait 0.6s, so a run of rods crawled. Buy a few back
	-- to back, then leave a short gap so a refusal doesn't get hammered.
	fish.nextBuy = os.clock() + 0.35
	for _ = 1, 4 do
		local money = cash()
		local options = {}
		local function add(kind, label, price, buy)
			if price and price <= money and (fish.buyBlock[kind] or 0) < os.clock() then
				table.insert(options, { kind = kind, label = label, price = price, buy = buy })
			end
		end
		if STATE.autoBuyRod then
			local rod, price = nextRod()
			if rod then
				add("Rod", rod.Name or rod.Id, price, function()
					return call("Buy", "Rod", rod.Id)
				end)
			end
		end
		if STATE.autoBuyPen then
			local row, price = nextPen()
			if row then
				add("Pen", tostring(row.Slots or "") .. " slot pen", price, function()
					return call("BuyTier", "Pen")
				end)
			end
		end
		if STATE.autoBuyBar then
			local row, price = nextBar()
			if row then
				add("Bar", row.Name or "Pull-up bar", price, function()
					return call("BuyTier", "Bar")
				end)
			end
		end
		if #options == 0 then
			return
		end
		table.sort(options, function(a, b)
			return a.price < b.price
		end)
		local pick = options[1]
		local ok, message = pick.buy()
		if ok then
			stats.bought += 1
			notify("Bought " .. pick.label, "$" .. shortNumber(pick.price))
		else
			fish.buyBlock[pick.kind] = os.clock() + 30
			if type(message) == "string" then
				noteActivity(pick.label .. ": " .. message)
			end
			return
		end
	end
end

local function baitCount(id)
	if id == "Worm" then
		return math.huge
	end
	local owned = gameState().Baits
	return type(owned) == "table" and (tonumber(owned[id]) or 0) or 0
end

-- Guaranteed-rarity baits beat luck baits; then the luckiest one wins.
-- Jackpot Bait is only used by Index hunting, when its slot spin is the best
-- chance at a missing Sea Beast; otherwise it's worse than a normal cast.
local function baitScore(bait)
	if bait.SecretCast == true then
		return (bait.Id == "JackpotBait" and hunt.target and hunt.target.jackpot) and 1e9 or 0
	end
	local luck = tonumber(bait.Luck) or 1
	if STATE.useSpecialBait == true then
		local effect = tostring(bait.Effect or "")
		if bait.Id == "DivineBait" or string.find(effect, "Always a Divine", 1, true) then
			return 1e6
		elseif string.find(effect, "Always a Secret", 1, true) then
			return 1e5
		elseif string.find(effect, "Mythic or rarer", 1, true) then
			return 1e4
		end
	end
	return luck
end

local function stepBait()
	if os.clock() < fish.nextBait then
		return
	end
	fish.nextBait = os.clock() + 5
	if STATE.autoBuyBait then
		-- Best cash bait that costs under 1% of your cash. Keeps 10+ in stock so a
		-- cast never goes out on a worse bait while waiting to restock.
		local best
		for _, bait in ipairs(Config.Baits) do
			if (tonumber(bait.Price) or 0) > 0 and (tonumber(bait.Robux) or 0) == 0 and cash() >= bait.Price * 100 then
				if not best or (bait.Luck or 1) > (best.Luck or 1) then
					best = bait
				end
			end
		end
		if best and baitCount(best.Id) < 10 and (fish.buyBlock["Bait" .. best.Id] or 0) < os.clock() then
			local ok = call("Buy", "Bait", best.Id)
			if ok then
				notify("Bought " .. tostring(best.Name), "x" .. tostring(best.Pack or ""))
			else
				fish.buyBlock["Bait" .. best.Id] = os.clock() + 60
			end
		end
	end
	if STATE.autoBestBait then
		local best = Config.BaitById.Worm
		for _, bait in ipairs(Config.Baits) do
			if baitCount(bait.Id) > 0 and baitScore(bait) > (best and baitScore(best) or 1) then
				best = bait
			end
		end
		-- Plain luck baits: once your luck is past the sea's cap, more luck only
		-- helps mutations and sizes. Then a bought bait does the job and the
		-- free-only ones (Lucky Charm, Neptune Pearl, Rainbow Worm) are kept.
		-- Below the cap, use the weakest bait that still reaches it.
		if best and baitScore(best) == (tonumber(best.Luck) or 1) and luckMaxedWith(1) ~= nil then
			local owned = {}
			for _, bait in ipairs(Config.Baits) do
				if baitCount(bait.Id) > 0 and bait.SecretCast ~= true and baitScore(bait) == (tonumber(bait.Luck) or 1) then
					table.insert(owned, bait)
				end
			end
			table.sort(owned, function(a, b)
				return (tonumber(a.Luck) or 1) < (tonumber(b.Luck) or 1)
			end)
			local bought
			for _, bait in ipairs(owned) do
				if (tonumber(bait.Price) or 0) > 0 or bait.Id == "Worm" then
					bought = bait
				end
			end
			if luckMaxedWith(1) then
				best = bought or Config.BaitById.Worm
			else
				for _, bait in ipairs(owned) do
					if luckMaxedWith(tonumber(bait.Luck) or 1) then
						best = bait
						break
					end
				end
			end
		end
		if best and attr("Bait") ~= best.Id then
			call("Equip", "Bait", best.Id)
		end
	end
end

-- Free rewards.
local PUBLIC_CODES = {}
for code, info in pairs(type(Config.Codes) == "table" and Config.Codes or {}) do
	if type(code) == "string" and type(info) == "table" and info.Users == nil then
		table.insert(PUBLIC_CODES, code)
	end
end
table.sort(PUBLIC_CODES)
STATE.publicCodes = PUBLIC_CODES

local function claim(key, ...)
	if (fish.claimBlock[key] or 0) > os.clock() then
		return false
	end
	local ok, message = call("Claim", ...)
	if ok then
		stats.claimed += 1
		return true
	end
	fish.claimBlock[key] = os.clock() + 90
	return false, message
end

-- Prestige makes the codes usable again, so each prestige level keeps its own
-- list ("CODE@2"; plain "CODE" is from before the first prestige).
local function codeKey(code)
	local prestige = tonumber(attr("Prestige")) or 0
	return prestige > 0 and (code .. "@" .. prestige) or code
end

local function codesLeft()
	local left = 0
	for _, code in ipairs(PUBLIC_CODES) do
		if not table.find(STATE.redeemed, codeKey(code)) then
			left += 1
		end
	end
	return left
end

local function redeemCodes()
	local done = 0
	for _, code in ipairs(PUBLIC_CODES) do
		if not table.find(STATE.redeemed, codeKey(code)) then
			local ok, message = call("RedeemCode", code)
			local text = type(message) == "string" and message or ""
			if ok then
				done += 1
				table.insert(STATE.redeemed, codeKey(code))
				notify("Code redeemed", code)
			elseif string.find(string.lower(text), "slow", 1, true) then
				-- The game rate-limits codes. Try this one again on the next pass.
				break
			else
				table.insert(STATE.redeemed, codeKey(code))
				if text ~= "" then
					noteActivity(code .. ": " .. text)
				end
			end
			task.wait(3)
		end
	end
	saveConfig()
	return done
end
STATE.redeemCodes = redeemCodes

local function stepClaims(force)
	if not force and os.clock() < fish.nextClaim then
		return 0
	end
	fish.nextClaim = os.clock() + 15
	local state = gameState()
	local count = 0
	if STATE.autoClaim or force then
		local daily = state.Daily
		if type(daily) == "table" and daily.Ready == true and claim("Daily", "Daily") then
			count += 1
			notify("Daily reward claimed", "")
		end
		local gifts = state.Gifts
		local started = tonumber(state.SessionStart)
		if type(gifts) == "table" and started and type(Config.Gifts) == "table" then
			local minutes = (Workspace:GetServerTimeNow() - started) / 60
			for index, gift in ipairs(Config.Gifts) do
				if gifts[index] ~= true and minutes >= (tonumber(gift.Minutes) or math.huge) then
					if claim("Gift" .. index, "Gift", index) then
						count += 1
						noteActivity("Claimed the " .. tostring(gift.Minutes) .. " minute gift")
					end
				end
			end
		end
		if (attr("GroupMember") == true or state.GroupMember == true) and state.GroupClaimed ~= true and claim("Group", "Group") then
			count += 1
		end
		if state.FavoriteClaimed ~= true and not fish.favoriteTried then
			fish.favoriteTried = true
			if claim("Favorite", "Favorite") then
				count += 1
			end
		end
		if (tonumber(state.Offline) or 0) > 0 and claim("Offline", "Offline") then
			count += 1
			notify("Offline cash claimed", "")
		end
		-- Advent Calendar (Update 5): one door a day until Christmas.
		if type(Config.AdventLive) == "function" and type(Config.AdventDay) == "function" and (force or os.clock() >= (fish.nextAdvent or 0)) then
			fish.nextAdvent = os.clock() + 300
			local now = Workspace:GetServerTimeNow()
			local okLive, live = pcall(Config.AdventLive, now)
			local okDay, day = pcall(Config.AdventDay, now)
			day = okDay and tonumber(day) or 0
			if okLive and live == true and day > 0 then
				local got, advent = call("Advent", "State")
				if got == true and type(advent) == "table" and type(advent.Got) == "table" then
					local waiting = 0
					for door = 1, math.min(day, #advent.Got) do
						if (tonumber(advent.Got[door]) or 0) <= 0 then
							waiting += 1
						end
					end
					if waiting > 0 then
						local opened = call("Advent", "OpenAll")
						if opened == true then
							count += 1
							stats.claimed += 1
							notify("Advent Calendar", "Opened " .. waiting .. (waiting == 1 and " door" or " doors"))
						end
					end
				end
			end
		end
		-- Free Sea Beast at the bottom of the Shop, one per player.
		local free = Config.FreeShopAnimal
		if type(free) == "table" and free.On == true and state.FreeShopAnimal ~= true and not fish.freeAnimalDone
			and (tonumber(attr("Tutorial")) or 0) == 0 and not Cast.busy() and not carried() then
			fish.freeAnimalDone = true
			local ok, message = call("FreeShopAnimal")
			if ok then
				count += 1
				stats.claimed += 1
				notify("Free Sea Beast", type(message) == "string" and message or "Claimed")
			end
		end
	end
	if STATE.autoIndex or force then
		local index = type(state.Index) == "table" and state.Index or {}
		local done = type(state.IndexClaimed) == "table" and state.IndexClaimed or {}
		local seas, seen = {}, {}
		for _, list in ipairs({ Config.Biomes, Config.Legend and Config.Legend.Biomes }) do
			for _, biome in ipairs(type(list) == "table" and list or {}) do
				if type(biome) == "table" and biome.Id and not seen[biome.Id] then
					seen[biome.Id] = true
					table.insert(seas, biome)
				end
			end
		end
		for _, biome in ipairs(seas) do
			if done[biome.Id] ~= true and type(biome.Beasts) == "table" and #biome.Beasts > 0 then
				local complete = true
				for _, beast in ipairs(biome.Beasts) do
					local id = type(beast) == "table" and beast.Id or beast
					if index[id] ~= true then
						complete = false
						break
					end
				end
				if complete and claim("Index" .. tostring(biome.Id), "Index", biome.Id) then
					count += 1
					notify("Index reward", tostring(biome.Name or biome.Id))
				end
			end
		end
	end
	if (STATE.autoAquarium or force) and (force or os.clock() >= fish.nextAquarium) then
		-- Aquarium milestones: every new species + mutation you catch fills it up,
		-- and each milestone (5%, 10%, 20%...) has a reward to claim.
		fish.nextAquarium = os.clock() + 60
		local aquarium = type(Config.Aquarium) == "table" and Config.Aquarium or {}
		local ok, data = call("Aquarium", "Get", LocalPlayer.UserId)
		if ok == true and type(data) == "table" and data.Mine == true and type(Config.AquariumDone) == "function" then
			local okDone, done = pcall(Config.AquariumDone, data.Record)
			done = okDone and tonumber(done) or 0
			local claimed = type(data.Claimed) == "table" and data.Claimed or {}
			for _, milestone in ipairs(type(aquarium.Milestones) == "table" and aquarium.Milestones or {}) do
				local at = tonumber(milestone.At)
				if at and at <= done + 1e-6 and claimed[tostring(milestone.At)] ~= true then
					local good, message = call("Aquarium", "Claim", milestone.At)
					if not good then
						break
					end
					count += 1
					stats.claimed += 1
					notify("Aquarium " .. tostring(milestone.At) .. "% reward", type(message) == "string" and message or "")
					task.wait(0.5)
				end
			end
		end
	end
	if STATE.autoCodes and codesLeft() > 0 then
		count += redeemCodes()
	end
	return count
end
STATE.claimNow = function()
	return stepClaims(true)
end

-- Luck bubbles (Update 5) float up every minute or so while you fish. Popping
-- one is x2 Luck for 30 s (a Mega one is x100 on the next cast). The game pops
-- them with Remotes.Bubbles:FireServer("Pop", id) when you tap them.
task.spawn(function()
	local remotes = ReplicatedStorage:WaitForChild("Remotes", 30)
	local bubbles = remotes and remotes:WaitForChild("Bubbles", 60)
	if not bubbles or not bubbles:IsA("RemoteEvent") or not running() then
		return
	end
	elevate()
	trackConnection(bubbles.OnClientEvent:Connect(function(message)
		if STATE.popBubbles ~= true or not running() or type(message) ~= "table" then
			return
		end
		if message.Kind == "Spawn" and type(message.Id) == "string" then
			local id = message.Id
			task.delay(0.4 + math.random() * 0.6, function()
				if STATE.popBubbles == true and running() then
					pcall(bubbles.FireServer, bubbles, "Pop", id)
				end
			end)
		elseif message.Kind == "Popped" and message.Auto ~= true then
			stats.bubbles += 1
		end
	end))
end)

-- Eggs and pets.
-- Rod skins only change how the rod looks. Pack and pool-only skins rank
-- above the doubloon ones, then the pricier one wins.
local SKIN_RANK = { Whale = 1e9, SunkenTreasure = 1e8 }
local function skinRank(skin)
	return SKIN_RANK[skin.Id] or tonumber(skin.Price) or 1
end

local function ownedSkins()
	local owned = {}
	for id in string.gmatch(tostring(attr("RodSkins") or ""), "[^,%s]+") do
		owned[id] = true
	end
	return owned
end

local function stepSkin()
	if STATE.rodSkin == "Don't change" or os.clock() < fish.nextSkin then
		return
	end
	fish.nextSkin = os.clock() + 10
	local skins = type(Config.RodSkins) == "table" and Config.RodSkins or {}
	local owned = ownedSkins()
	local want, wantName
	if STATE.rodSkin == "No skin" then
		want = ""
	elseif STATE.rodSkin == "Best I own" then
		local best
		for _, skin in ipairs(skins) do
			if owned[skin.Id] and (not best or skinRank(skin) > skinRank(best)) then
				best = skin
			end
		end
		if not best then
			return
		end
		want, wantName = best.Id, best.Name
	else
		for _, skin in ipairs(skins) do
			if skin.Name == STATE.rodSkin and owned[skin.Id] then
				want, wantName = skin.Id, skin.Name
			end
		end
		if not want then
			return
		end
	end
	if (attr("RodSkin") or "") == want then
		return
	end
	local ok, message = call("Lair", "skin", want)
	if ok == true then
		notify("Rod skin", want == "" and "Back to your rod's own look" or (tostring(wantName) .. " is on your rod"))
	else
		fish.nextSkin = os.clock() + 60
		if type(message) == "string" and message ~= "stopped" then
			noteActivity("Rod skin: " .. message)
		end
	end
end

local function stepPets()
	if os.clock() < fish.nextPets then
		return
	end
	fish.nextPets = os.clock() + 20
	local state = gameState()
	if STATE.autoHatch and type(state.NestEggs) == "table" then
		local now = Workspace:GetServerTimeNow()
		for _, egg in pairs(state.NestEggs) do
			local id = type(egg) == "table" and egg.Id ~= nil and tostring(egg.Id) or nil
			-- Eggs waiting for a nest spot have no ready time yet; the game moves
			-- them in by itself when a spot frees up.
			local readyAt = type(egg) == "table" and tonumber(egg.R) or nil
			if id and readyAt and readyAt <= now and (fish.hatchBlock[id] or 0) < os.clock() then
				local result = call("NestHatch", id)
				if type(result) == "table" then
					stats.hatched += 1
					notify("Hatched", tostring(result.Name or "a pet"))
				else
					fish.hatchBlock[id] = os.clock() + 45
				end
				task.wait(0.5)
			end
		end
	end
	if STATE.autoEquipPets then
		call("PetEquip", "Best")
	end
end
STATE.equipBestNow = function()
	return call("PetEquip", "Best")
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
	if hum and STATE.walkSpeed == true and not Cast.busy() and not isTraining() and hum.WalkSpeed > 0 then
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

-- AFK Black Screen: stops drawing the world (the GPU rests) and covers the
-- screen in black with a small live summary, so the game's own buttons and
-- popups are hidden too. The hub menu stays on top (it lives above the
-- game's GUIs), so it can always be opened with the toggle key.
local afkScreen = nil
local function afkLines()
	local lines = {}
	lines[1] = tostring(STATE.status or "Running") .. (STATE.detail and STATE.detail ~= "" and ("  ·  " .. tostring(STATE.detail)) or "")
	local okCash, cashText = pcall(function()
		return "$" .. shortNumber(tonumber(attr("Cash")) or 0) .. "   ·   " .. shortNumber(tonumber(attr("Power")) or 0) .. " Power   ·   $" .. shortNumber(tonumber(attr("Income")) or 0) .. "/s"
	end)
	lines[2] = okCash and cashText or ""
	local hunt = STATE.hunt
	lines[3] = type(hunt) == "table" and hunt.indexCount and ("Index " .. tostring(hunt.indexCount) .. "   ·   Prestige " .. tostring(attr("Prestige") or 0)) or ("Prestige " .. tostring(attr("Prestige") or 0))
	return lines
end

function STATE.apply3d()
	local on = STATE.disable3d == true and running()
	pcall(function()
		RunService:Set3dRenderingEnabled(not on)
	end)
	if on and not afkScreen then
		local gui = Instance.new("ScreenGui")
		gui.Name = "ZinoosAFK"
		gui.IgnoreGuiInset = true
		gui.ResetOnSpawn = false
		gui.DisplayOrder = 2147483000
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		local back = Instance.new("Frame")
		back.Size = UDim2.fromScale(1, 1)
		back.BackgroundColor3 = Color3.new(0, 0, 0)
		back.BorderSizePixel = 0
		back.Active = true
		back.Parent = gui
		local function label(y, size, color, font)
			local text = Instance.new("TextLabel")
			text.BackgroundTransparency = 1
			text.AnchorPoint = Vector2.new(0.5, 0.5)
			text.Position = UDim2.fromScale(0.5, y)
			text.Size = UDim2.new(0.9, 0, 0, size + 8)
			text.Font = font or Enum.Font.GothamMedium
			text.TextSize = size
			text.TextColor3 = color
			text.Text = ""
			text.Parent = back
			return text
		end
		local title = label(0.40, 30, Color3.fromRGB(162, 75, 255), Enum.Font.GothamBold)
		title.Text = "Zinoos Hub  ·  AFK"
		local rows = { label(0.47, 18, Color3.fromRGB(230, 230, 240)), label(0.52, 18, Color3.fromRGB(190, 190, 205)), label(0.57, 18, Color3.fromRGB(190, 190, 205)) }
		local hint = label(0.66, 14, Color3.fromRGB(120, 120, 135))
		hint.Text = "Still farming. Press " .. tostring(STATE.toggleKey or "RightControl") .. " for the hub, turn off AFK Black Screen to see the game."
		local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		gui.Parent = playerGui
		afkScreen = gui
		task.spawn(function()
			while afkScreen == gui and gui.Parent do
				local ok, lines = pcall(afkLines)
				if ok then
					for index, row in ipairs(rows) do
						row.Text = lines[index] or ""
					end
				end
				task.wait(1)
			end
		end)
	elseif not on and afkScreen then
		local gui = afkScreen
		afkScreen = nil
		pcall(function()
			gui:Destroy()
		end)
	end
end
hubCleanup(function()
	pcall(function()
		RunService:Set3dRenderingEnabled(true)
	end)
	if afkScreen then
		pcall(function()
			afkScreen:Destroy()
		end)
		afkScreen = nil
	end
end)

-- Potato Mode: lowest graphics, plain materials, no decals, flat water, no
-- shadows, lighting effects, particles, trails or lights. Everything it
-- changes is remembered and put back when it's turned off.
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
		local profile = {
			enabled = setmetatable({}, { __mode = "k" }),
			parts = setmetatable({}, { __mode = "k" }),
			decals = setmetatable({}, { __mode = "k" }),
			atmosphere = setmetatable({}, { __mode = "k" }),
			connections = {},
		}
		potato = profile
		pcall(function()
			profile.quality = settings().Rendering.QualityLevel
			settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
		end)
		pcall(function()
			profile.shadows = Lighting.GlobalShadows
			Lighting.GlobalShadows = false
		end)
		pcall(function()
			local terrain = Workspace.Terrain
			profile.water = { terrain.WaterWaveSize, terrain.WaterWaveSpeed, terrain.WaterReflectance }
			terrain.WaterWaveSize = 0
			terrain.WaterWaveSpeed = 0
			terrain.WaterReflectance = 0
		end)
		for _, root in ipairs({ Workspace, Lighting }) do
			table.insert(profile.connections, root.DescendantAdded:Connect(function(instance)
				task.defer(potatoOne, profile, instance)
			end))
		end
		task.spawn(function()
			local stack = { Workspace, Lighting }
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
							RunService.Heartbeat:Wait()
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
		task.spawn(function()
			local done = 0
			local function step()
				done += 1
				if done % 400 == 0 then
					RunService.Heartbeat:Wait()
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
		pcall(function()
			if profile.quality then
				settings().Rendering.QualityLevel = profile.quality
			end
			if profile.shadows ~= nil then
				Lighting.GlobalShadows = profile.shadows
			end
			if profile.water then
				local terrain = Workspace.Terrain
				terrain.WaterWaveSize = profile.water[1]
				terrain.WaterWaveSpeed = profile.water[2]
				terrain.WaterReflectance = profile.water[3]
			end
		end)
	end
end
hubCleanup(function()
	STATE.fpsBoost = false
	STATE.applyFpsBoost()
end)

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
		Author = "Fish for Secret Animals",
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
		elseif key == "autoTrain" and not on and isTraining() then
			send("StopTraining")
		elseif key == "autoClaim" and on then
			task.spawn(STATE.claimNow)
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
	local fishTab = Window:Tab({ Title = "Fishing", Icon = "fish" })
	local abuseTab = Window:Tab({ Title = "Admin Abuse", Icon = "zap" })
	local legendTab = Window:Tab({ Title = "Sea of Legends", Icon = "crown" })
	local frozenTab = Window:Tab({ Title = "Frozen Depths", Icon = "snowflake" })
	local shopTab = Window:Tab({ Title = "Shop", Icon = "shopping-cart" })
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
				confirm("Use the recommended settings?", "Turns on the usual fishing, training, buying and reward setup. Your sell and keep settings, walk speed and look settings stay as they are.", function()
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
	button(homeTab, "Start / Stop Fishing", "Turns Auto Fish on or off", "power", function()
		local on = STATE.autoFish ~= true
		onToggle("autoFish", on)
		syncToggle("autoFish")
		notify(on and "Fishing started" or "Fishing stopped", "")
	end)
	button(homeTab, "Claim Now", "Daily, timed gifts, offline cash, Advent Calendar, Index and Aquarium rewards and codes", "gift", function()
		task.spawn(function()
			local count = STATE.claimNow()
			notify(count > 0 and ("Claimed " .. count) or "Nothing ready", "")
		end)
	end)
	local abuseCard = card(homeTab, "Admin Abuse", "Checking...", "zap", Color3.fromHex("#F6BE3A"))
	local activityInfo = card(homeTab, "Activity", "Waiting for the next thing the hub does.", "list")

	local fishInfo
	local abuseInfo
	local lairInfo
	local pirateInfo
	do
		local castBox = section(fishTab, "Casting", "fish")
		toggle(castBox, "Auto Fish", "autoFish", "Casts, lands the catch and casts again")
		toggle(castBox, "Perfect Cast", "perfectCast", "Lets go at the top of the power bar. Since Update 4 the game scores the bar itself, so only Rainbow Worm and Neptune Pearl always get 25")
		toggle(castBox, "Index Hunting", "indexHunt", "Turns Cast Power down to land in the nearer areas and catch Sea Beasts missing from your Index (Prestige needs them), then puts it back")
		toggle(castBox, "Jackpot Baits for Index", "jackpotHunt", "Uses a Jackpot Bait when its spin is the better chance at a missing Sea Beast (it's best for the Rare, Epic and Legendary ones)")
		toggle(castBox, "Block Offer Popups", "blockOffers", "Keeps the game's Robux offers closed. They stop fishing until closed")
		fishInfo = info(castBox, "Status", "Starting")


		local catchBox = section(fishTab, "Your Catch", "package")
		choice(catchBox, "After A Catch", "Pen best puts your best Sea Beasts in the pen for $/s and sells the others", CATCH_OPTIONS, function()
			return STATE.catchMode
		end, function(option)
			STATE.catchMode = option
		end)
		choice(catchBox, "Never Sell", "Keeps this rarity and anything rarer", KEEP_OPTIONS, function()
			return STATE.keepRarity
		end, function(option)
			STATE.keepRarity = option
		end)
		toggle(catchBox, "Keep Mutated", "keepMutated", "Never sells a Sea Beast with a mutation")
		toggle(catchBox, "Make Room When Full", "makeRoom", "Storage holds 100. When it fills up the game removes one for every catch, so this sells the cheapest first (never Secret or rarer)")
		button(catchBox, "Fill Pen Now", "Puts your best Sea Beasts in the pen", "layout-grid", function()
			send("FillPen")
			notify("Pen filled", "")
		end)

		local trainBox = section(fishTab, "Gym", "dumbbell")
		toggle(trainBox, "Auto Train", "autoTrain", "Trains on your pull-up bar for Power. Takes turns with fishing")
		choice(trainBox, "Fish / Train Split", "Mostly fish: 150s fishing, 45s training", SPLIT_OPTIONS, function()
			return STATE.split
		end, function(option)
			STATE.split = option
			fish.phaseUntil = 0
		end)
		toggle(trainBox, "Auto Double Rep", "autoDoubleRep", "Hits the 2x button every time it pops up")

		local lairBox = section(fishTab, "Sunken Treasury", "gem")
		toggle(lairBox, "Auto Treasury", "autoLair", "Dives for doubloon chests. Takes turns with fishing and training")
		choice(lairBox, "Dive Spot", "Hot Spring: more doubloons. Ice Hole: bigger chests. Pearl Pool: eggs and pearls. Abyss Hole: Sea Beasts", LAIR_SPOT_OPTIONS, function()
			return STATE.lairSpot
		end, function(option)
			STATE.lairSpot = option
		end)
		choice(lairBox, "Dive Risk", "Smart goes deeper only while the next chest is worth the snap chance", LAIR_RISK_OPTIONS, function()
			return STATE.lairRisk
		end, function(option)
			STATE.lairRisk = option
		end)
		choice(lairBox, "Treasury Time", "How long each Treasury turn lasts", LAIR_TIME_OPTIONS, function()
			return STATE.lairTime
		end, function(option)
			STATE.lairTime = option
			fish.phaseUntil = 0
		end)
		toggle(lairBox, "Auto Spend Doubloons", "autoDoubloons", "Line Strength, then Luck upgrades, then keeps a Luck Potion going")
		lairInfo = info(lairBox, "Treasury", "Waiting")

		local pirateBox = section(fishTab, "Pirate Raid & Ghost Sea", "anchor")
		toggle(pirateBox, "Auto Ghost Sea", "autoGhostSea", "While a Pirate Raid is on, sails to the Ghost Sea and reels in gold, baits, potions, Pirate Eggs and Ghost legends")
		choice(pirateBox, "Pirate Shop", "Save for Kaiju: keeps your gold for Kaiju Potions (x25 cash on a Sea Beast). Baits & potions: spends it on Treasure Maps, Rainbow Worms and Luck", PIRATE_SHOP_OPTIONS, function()
			return STATE.pirateShop
		end, function(option)
			STATE.pirateShop = option
			ghost.shopAt = 0
		end)
		toggle(pirateBox, "Use Potions", "autoPotions", "Keeps a Luck Potion going and puts Kaiju Potions on the Sea Beast they help most")
		pirateInfo = info(pirateBox, "Pirates", "Waiting")

		local fuseBox = section(fishTab, "Fusion & Prestige", "combine")
		toggle(fuseBox, "Auto Fuse", "autoFuse", "Fuses 5 of the same Sea Beast and mutation into one with a better mutation, at the Fusion Machine")
		toggle(fuseBox, "Auto Prestige", "autoPrestige", "Prestiges when it's ready: restarts your run for permanent cash, luck and training boosts (keeps your best Sea Beasts)")
	end

	do
		local liveBox = section(abuseTab, "Live", "radio")
		abuseInfo = info(liveBox, "Admin Abuse", "Checking...")

		local playBox = section(abuseTab, "Play It", "zap")
		toggle(playBox, "Play Admin Abuse", "playAbuse", "While Admin Abuse, Server Luck, x2 Mutations, Secret Cast Rush or a storm is on, fishes non-stop and casts all the way down the lane (Index Hunting waits). No training, Treasury or Ghost Sea till it ends. Needs Auto Fish")

		local boostBox = section(abuseTab, "Boosts", "sparkles")
		toggle(boostBox, "Pop Luck Bubbles", "popBubbles", "Pops the luck bubbles that float up while you fish: x2 Luck for 30 seconds each")
		info(boostBox, "How it works", "The game runs Admin Abuse by itself for about 50 minutes: storms, Server Luck up to x16, x2 Mutations, Secret Cast Rush and finale bosses that every catch hits. It all pays off just by fishing the far seas, which is what Play Admin Abuse does.")

		local newsBox = section(abuseTab, "Update 5", "newspaper")
		info(newsBox, "What's new", "Sea of Legends (Prestige 1 or 20T Power), Frozen Depths, Advent Calendar, luck bubbles, a free Sea Beast in the Shop and codes UPDATE5, LEGENDS and FROZEN. The hub claims the calendar, the free Sea Beast and the codes for you.")
	end

	local frozenInfo
	do
		local liveBox = section(frozenTab, "Your Frozen Depths", "snowflake")
		frozenInfo = info(liveBox, "Frozen Depths", "Checking...")

		local farmBox = section(frozenTab, "Farm It", "fish")
		toggle(farmBox, "Farm Frozen Depths", "autoFrozen", "Adds a Frozen Depths turn to the fishing, training and Treasury turns: paddles out, nets at your ice hole (or the Sanctuary pool), sells the fish for Frost Coins, places relics and lands the Leviathan. Once Ice Gramps works for you and the drills are bought, the turn is a short visit to sell his cooler")
		choice(farmBox, "Frozen Depths Time", "How long each Frozen Depths turn lasts", FROZEN_TIME_OPTIONS, function()
			return STATE.frozenTime
		end, function(option)
			STATE.frozenTime = option
			fish.phaseUntil = 0
		end)
		toggle(farmBox, "Show Frozen Timer", "frozenTimer", "Shows on screen how long your Frozen Depths turn has left, or how long until the next trip")
		toggle(farmBox, "Auto Buy Frozen Upgrades", "autoBuyFrozen", "Spends Frost Coins on the next drill (deeper ice, more coins per net) and hires Ice Gramps (he nets for you, even offline). Then on the Frost Shop pick below")
		choice(farmBox, "Frost Shop", "What Frost Coins buy once every drill and Ice Gramps are bought", FROST_SHOP_OPTIONS, function()
			return STATE.frostShop
		end, function(option)
			STATE.frostShop = option
		end)
		button(farmBox, "Paddle Home", "Leave the Frozen Depths now", "log-out", function()
			local ok = frozenCall("Back")
			if ok == true then
				frost.movedIn = false
				frost.nextGo = os.clock() + 30
			end
			notify("Frozen Depths", ok == true and "Back home" or "The game said no")
		end)
	end

	local legendInfo
	do
		local liveBox = section(legendTab, "Your Legends", "crown")
		legendInfo = info(liveBox, "Sea of Legends", "Checking...")

		local farmBox = section(legendTab, "Farm It", "anchor")
		toggle(farmBox, "Farm Sea of Legends", "autoLegends", "Takes you through the rune gate and fishes there for Legend Coins and the Legend Index (Index Hunting works there too). Trains your Legend Level by itself until your cast reaches the last Legend sea. Pops back for Admin Abuse, Pirate Raids and Treasury dives. Needs Prestige 1 or 20T Power")
		toggle(farmBox, "Auto Buy Legend Upgrades", "autoBuyLegend", "Spends Legend Coins on the cheapest of: the next Legend bar, a bigger Legend pen and Rod Mastery (Luck, Mutation, Size). Mastery levels also unlock better Legend baits")
		button(farmBox, "Go to the Sea of Legends", "Through the rune gate now", "log-in", function()
			local ok, message = legendCall("Go")
			if ok then
				legend.movedIn = true
			end
			notify("Sea of Legends", ok and "You're in" or tostring(message or "The game said no"))
		end)
		button(farmBox, "Back to the Hub", "Leave the Sea of Legends", "log-out", function()
			local ok, message = legendCall("Back")
			if ok then
				legend.movedIn = false
				legend.nextTravel = os.clock() + 30
			end
			notify("Sea of Legends", ok and "Back in the main sea" or tostring(message or "The game said no"))
		end)
	end

	do
		local buyBox = section(shopTab, "Upgrades", "arrow-up-circle")
		toggle(buyBox, "Auto Buy Rods", "autoBuyRod", "Buys the next rod as soon as you can afford it and keeps your best rod in your hand")
		toggle(buyBox, "Auto Buy Pen", "autoBuyPen", "More pen slots for more $/s")
		toggle(buyBox, "Auto Buy Pull-Up Bar", "autoBuyBar", "More XP per rep")

		local baitBox = section(shopTab, "Bait", "bug")
		toggle(baitBox, "Use Best Bait", "autoBestBait", "Equips the bait that gets you the most. Once your luck is maxed for the sea you fish (more luck no longer makes rarer catches) it keeps Lucky Charms, Neptune Pearls and Rainbow Worms and uses a bought bait")
		toggle(baitBox, "Use Special Baits", "useSpecialBait", "Always-Divine, Always-Secret and Mythic Magnet baits go first. Turn off to save them")
		toggle(baitBox, "Auto Buy Bait", "autoBuyBait", "Buys the luckiest cash bait that costs under 1% of your money")

		local skinBox = section(shopTab, "Rod Skin", "sparkles")
		choice(skinBox, "Rod Skin", "Only changes how your rod looks. Best I own wears your rarest skin and switches when you get a better one", SKIN_OPTIONS, function()
			return STATE.rodSkin
		end, function(option)
			STATE.rodSkin = option
			fish.nextSkin = 0
		end)
	end

	do
		local claimBox = section(rewardTab, "Free Rewards", "gift")
		toggle(claimBox, "Auto Claim", "autoClaim", "Daily reward, timed gifts, offline cash, group and favorite rewards, the Advent Calendar door and the free Sea Beast in the Shop")
		toggle(claimBox, "Auto Index Rewards", "autoIndex", "Claims each area once you have caught every Sea Beast in it")
		toggle(claimBox, "Auto Aquarium Rewards", "autoAquarium", "Claims the Aquarium milestones (5%, 10%, 20%...): cash, worms and luck")
		toggle(claimBox, "Redeem Codes", "autoCodes", "Redeems the free codes once: " .. table.concat(PUBLIC_CODES, ", "))
		button(claimBox, "Redeem Codes Now", nil, "ticket", function()
			table.clear(STATE.redeemed)
			task.spawn(redeemCodes)
		end)

		local petBox = section(rewardTab, "Eggs & Pets", "egg")
		toggle(petBox, "Auto Hatch Eggs", "autoHatch", "Hatches the eggs in your nest when they are ready")
		toggle(petBox, "Auto Equip Best Pets", "autoEquipPets", "Equips your best pets")
		button(petBox, "Equip Best Now", nil, "paw-print", function()
			STATE.equipBestNow()
			notify("Best pets equipped", "")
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
		toggle(clientBox, "Anti AFK", "antiAfk")
		toggle(clientBox, "Auto Reconnect on Kick", "autoReconnect")
		toggle(clientBox, "Hide Roblox Pause Popup", "noPausePopup")
		toggle(clientBox, "Potato Mode", "fpsBoost", "Lowest graphics: plain materials, no decals, flat water, no shadows, lighting effects, particles or lights. Turn off to get it all back")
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
			local shareTag = "ZINOOS-FishSecretAnimals:"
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
		local rod = Config.RodById and Config.RodById[attr("Rod") or ""]
		local bait = Config.BaitById and Config.BaitById[attr("Bait") or ""]
		local baitLeft = baitCount(attr("Bait") or "Worm")
		setInfo(overview, string.format(
			"%s\n$%s  ·  $%s/s\nLevel %s  ·  Power %s\n%s  ·  %s%s\nPen %s/%s  ·  %s doubloons  ·  Session %s",
			tostring(STATE.status or "Waiting"),
			shortNumber(cash()),
			shortNumber(attr("Income") or 0),
			tostring(attr("Level") or 1),
			shortNumber(attr("Power") or 0),
			tostring(rod and rod.Name or attr("Rod") or "Rod"),
			tostring(bait and bait.Name or attr("Bait") or "Bait"),
			baitLeft ~= math.huge and (" x" .. tostring(baitLeft)) or "",
			tostring(attr("PenCount") or 0),
			tostring(attr("PenSlots") or 0),
			shortNumber(attr("Doubloons") or 0),
			clock
		))
		local lines = {
			string.format("Casts %d  ·  Kept %d  ·  Sold %d ($%s)", stats.casts, stats.kept, stats.sold, shortNumber(stats.soldCash)),
			string.format("Ghost Sea casts %d (+%d gold)  ·  Fused %d  ·  Kaiju %d", stats.ghostCasts, stats.gold, stats.fused, stats.kaiju),
			string.format("Index %d/%d  ·  %s", hunt.indexCount or 0, type(Config.Beasts) == "table" and #Config.Beasts or 0, hunt.target and string.format("hunting in %s (%d new so far)", hunt.target.name, hunt.found) or "not hunting"),
			string.format("Double reps %d  ·  Bought %d  ·  Claimed %d  ·  Bubbles %d", stats.doubles, stats.bought, stats.claimed, stats.bubbles),
		}
		if abuse.wasOn or stats.abuseCasts > 0 then
			lines[#lines + 1] = string.format("Admin Abuse casts %d", stats.abuseCasts + (abuse.wasOn and math.max(0, stats.casts - abuse.castsAtStart) or 0))
		end
		if lair.dives > 0 or lair.snaps > 0 then
			lines[#lines + 1] = string.format("Treasury dives %d  ·  +%s doubloons  ·  Snapped %d", lair.dives, shortNumber(lair.doubloons), lair.snaps)
		end
		if (tonumber(attr("Tutorial")) or 0) ~= 0 then
			lines[#lines + 1] = "Finishing the game's tutorial for you"
		end
		if STATE.antiAfk == true then
			lines[#lines + 1] = STATE.antiAfkOperational == true and "Anti AFK active" or "Anti AFK waiting for idle"
		end
		for _, item in ipairs(STATE.activity) do
			lines[#lines + 1] = tostring(item)
		end
		setInfo(activityInfo, table.concat(lines, "\n"))
		setInfo(fishInfo, tostring(STATE.status or "Waiting") .. "\n" .. tostring(STATE.detail or ""))
		local abuseText = STATE.abuseText()
		local playNote = ""
		if STATE.playAbuse ~= true then
			playNote = "\nPlay Admin Abuse is off"
		elseif STATE.autoFish ~= true then
			playNote = "\nTurn on Auto Fish for Play Admin Abuse"
		elseif abuse.wasOn then
			playNote = "\nFishing non-stop for it"
		end
		local luckLine = STATE.luckText and STATE.luckText()
		if luckLine then
			playNote ..= "\n" .. luckLine
		end
		setInfo(abuseCard, abuseText .. playNote)
		setInfo(legendInfo, STATE.legendText())
		setInfo(frozenInfo, STATE.frozenText())
		setInfo(abuseInfo, abuseText .. playNote)
		local lairText
		if not lairOpen() then
			lairText = "Opens when your power can reach the Prehistoric sea. Keep training!"
		else
			local lineSkill = math.floor(tonumber(attr("LairLine")) or 0)
			local luckSkill = math.floor(tonumber(attr("LairLuck")) or 0)
			lairText = string.format("%s doubloons  ·  Line Strength %d/5  ·  Luck %d/5\nThis session: %d dives, +%s, deepest %d, snapped %d",
				shortNumber(attr("Doubloons") or 0), lineSkill, luckSkill, lair.dives, shortNumber(lair.doubloons), lair.deepest, lair.snaps)
		end
		setInfo(lairInfo, lairText)
		setInfo(pirateInfo, string.format("%s\n%s gold  ·  %d fusions ready%s",
			ghost.raidOn and (aboardGhost() and "Pirate Raid on: fishing the Ghost Sea" or "Pirate Raid on") or "No Pirate Raid right now (they come every so often)",
			shortNumber(ghost.eight),
			#fusionGroups(),
			attr("PrestigeReady") == true and "  ·  Prestige ready" or ""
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

-- Recommended settings is the old ready-to-play setup. It is a button now,
-- not what happens when the script runs. Sell/keep, walk speed and look stay out.
STATE.recommended = {
	autoFish = true,
	perfectCast = true,
	autoTrain = true,
	autoDoubleRep = true,
	autoBuyRod = true,
	autoBuyPen = true,
	autoBuyBar = true,
	autoBuyBait = true,
	autoBestBait = true,
	useSpecialBait = true,
	makeRoom = true,
	autoClaim = true,
	autoCodes = true,
	autoIndex = true,
	indexHunt = true,
	jackpotHunt = true,
	autoAquarium = true,
	autoHatch = true,
	autoEquipPets = true,
	blockOffers = true,
	autoLair = true,
	autoDoubloons = true,
	autoGhostSea = true,
	autoPotions = true,
	autoFuse = true,
	autoPrestige = false,
	playAbuse = true,
	popBubbles = true,
	autoLegends = true,
	autoBuyLegend = true,
	autoFrozen = true,
	autoBuyFrozen = true,
	frozenTimer = true,
	antiAfk = true,
	autoReconnect = false,
	noPausePopup = true,
	pirateShop = "Save for Kaiju",
	frostShop = "Kaiju Potions",
	frozenTime = "5 min",
}
loadSaved()
STATE.version = "1.12.0"

if running() then
	elevate()
	local ok, err = xpcall(installHub, debug.traceback)
	if not ok then
		warn("[Zinoos hub] " .. tostring(err))
	end
end

-- Casting and training.
task.spawn(function()
	elevate()
	while running() do
		local ok, err = pcall(stepMain)
		if not ok then
			STATE.status = "Fishing error"
			STATE.detail = tostring(err)
			warn("[Zinoos hub] " .. tostring(err))
			task.wait(2)
		else
			task.wait(0.15)
		end
	end
end)

-- Shop, pen, rewards and pets.
task.spawn(function()
	elevate()
	task.wait(2)
	while running() do
		while running() and os.clock() < (fish.tripUntil or 0) do
			task.wait(0.25)
		end
		pcall(stepFillPen)
		pcall(stepSellExtras)
		pcall(stepBestRod)
		pcall(stepBuy)
		pcall(stepLegendBuy)
		pcall(stepBait)
		pcall(stepDoubloons)
		pcall(stepPirateShop)
		pcall(stepSkin)
		pcall(stepClaims)
		pcall(stepPets)
		elevate()
		task.wait(0.5)
	end
end)

task.spawn(function()
	elevate()
	while running() do
		pcall(stepDoubleRep)
		pcall(stepSpeed)
		pcall(hidePausePopup)
		pcall(offers.apply)
		pcall(offers.close)
		task.wait(0.15)
	end
end)

pcall(STATE.apply3d)
pcall(STATE.applyFpsBoost)

task.spawn(function()
	while running() do
		task.wait(4 * 60)
		pulseAntiAfk()
	end
end)
