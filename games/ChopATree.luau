-- Zinoos hub for Chop a Tree and Grow an Egg.
-- Chops the best tree your strength can fell, then spends cash on training,
-- incubators and the pen. Never spends Robux and never steals an egg.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local CollectionService = game:GetService("CollectionService")
local TeleportService = game:GetService("TeleportService")
local Workspace = game:GetService("Workspace")

if game.GameId ~= 10774649708 then
	warn("[Zinoos hub] This only runs in Chop a Tree and Grow an Egg")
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
	autoChop = true,
	autoUpgrade = true,
	autoHatch = true,
	autoEquip = true,
	autoDaily = true,
	autoQuests = true,
	autoTrain = true,
	autoFeed = true,
	autoTake = true,
	chocolateFirst = false,
	autoSpin = false,
	autoAxes = false,
	autoTrails = false,
	autoMounts = false,
	autoPops = false,
	autoIndex = false,
	bestSkin = false,
	autoCodes = false,
	mutatedFirst = false,
	autoGifts = false,
	fullAuto = false,
	autoTitan = false,
	autoGiantTree = false,
	autoHoliday = false,
	autoGoblin = false,
	autoChristmasShop = false,
	autoPrimal = false,
	autoGarden = false,
	autoSell = false,
	autoMarket = false,
	marketMost = "25 points",
	marketKeep = "Nothing",
	marketGain = "50% more income",
	marketSell = false,
	marketSellWhat = "Spare pets in my bag",
	tradeAccept = false,
	tradeReady = false,
	tradeWith = "Nobody",
	tradeFill = "Nothing",
	gardenGoal = "Gold or better",
	sellTier = "Common",
	travelMode = "Walk",
	shopFirst = "Candy Cane Axe",
	chopZone = "Best for my strength",
	feedEgg = "Best egg",
	trainTime = "Automatic",
	treeKind = "Every tree",
	treeGiant = "Any size",
	primalTrees = false,
	keepFruit = "Feed everything",
	keepGiant = "Do not keep",
	takePlain = "When growing gets slow",
	takeMutated = "Same as plain eggs",
	takeCount = "Any number",
	mountTier = "Any",
	spendFirst = "Strength first",
	statusCard = false,
	fpsBoost = false,
	disable3d = false,
	antiAfk = true,
	notifications = true,
	hideOnStart = true,
	streamerMode = false,
	hubSize = "Normal",
	toggleKey = "RightControl",
	windTheme = "Zinoos",
	activity = {},
	status = "Running",
	detail = "Starting",
	board = {},
	version = "1.18.1",
}
genv.ZinoosEggState = STATE

-- Full Auto Farm runs all of these, whatever their own switches say. Anything
-- that spends or sells something rare is left out on purpose.
local FULL_AUTO = {}
for _, key in ipairs({ "autoChop", "autoTrain", "autoFeed", "autoTake", "autoUpgrade", "autoHatch", "autoEquip", "autoDaily", "autoIndex", "autoQuests", "autoCodes", "autoAxes", "autoTrails", "autoMounts", "autoPops", "mutatedFirst", "autoSpin", "autoGifts", "autoTitan", "autoGiantTree", "autoHoliday", "autoGoblin", "autoGarden", "autoMarket", "antiAfk" }) do
	FULL_AUTO[key] = true
end
local function on(key)
	return STATE[key] == true
end

local CONFIG_PATH = "ZinoosHub/ChopATree_" .. tostring(LocalPlayer.UserId) .. ".json"
local FLAG_KEYS = {
	AutoChop = "autoChop",
	AutoUpgrade = "autoUpgrade",
	AutoHatch = "autoHatch",
	AutoEquip = "autoEquip",
	AutoDaily = "autoDaily",
	AutoIndex = "autoIndex",
	BestSkin = "bestSkin",
	AutoCodes = "autoCodes",
	AutoQuests = "autoQuests",
	AutoTrain = "autoTrain",
	AutoFeed = "autoFeed",
	AutoTake = "autoTake",
	ChocolateFirst = "chocolateFirst",
	AutoSpin = "autoSpin",
	AutoAxes = "autoAxes",
	AutoTrails = "autoTrails",
	AutoMounts = "autoMounts",
	AutoPops = "autoPops",
	MutatedFirst = "mutatedFirst",
	AutoGifts = "autoGifts",
	FullAuto = "fullAuto",
	AutoTitan = "autoTitan",
	AutoGiantTree = "autoGiantTree",
	AutoHoliday = "autoHoliday",
	AutoGoblin = "autoGoblin",
	AutoChristmasShop = "autoChristmasShop",
	AutoPrimal = "autoPrimal",
	AutoGarden = "autoGarden",
	AutoSell = "autoSell",
	AutoMarket = "autoMarket",
	MarketSell = "marketSell",
	TradeAccept = "tradeAccept",
	TradeReady = "tradeReady",
	AntiAfk = "antiAfk",
	Notifications = "notifications",
	HideOnStart = "hideOnStart",
	StreamerMode = "streamerMode",
	PrimalTrees = "primalTrees",
	StatusCard = "statusCard",
	FpsBoost = "fpsBoost",
	Disable3d = "disable3d",
}
local TEXT_KEYS = {
	HubSize = "hubSize",
	ToggleKey = "toggleKey",
	WindTheme = "windTheme",
	GardenGoal = "gardenGoal",
	SellTier = "sellTier",
	TravelMode = "travelMode",
	ShopFirst = "shopFirst",
	ChopZone = "chopZone",
	FeedEgg = "feedEgg",
	TrainTime = "trainTime",
	TreeKind = "treeKind",
	TreeGiant = "treeGiant",
	KeepFruit = "keepFruit",
	KeepGiant = "keepGiant",
	TakePlain = "takePlain",
	TakeMutated = "takeMutated",
	TakeCount = "takeCount",
	MountTier = "mountTier",
	SpendFirst = "spendFirst",
	MarketMost = "marketMost",
	MarketKeep = "marketKeep",
	MarketGain = "marketGain",
	MarketSellWhat = "marketSellWhat",
	TradeWith = "tradeWith",
	TradeFill = "tradeFill",
}

local function readConfig()
	if typeof(isfile) ~= "function" or typeof(readfile) ~= "function" or not isfile(CONFIG_PATH) then
		return
	end
	local ok, saved = pcall(function()
		return HttpService:JSONDecode(readfile(CONFIG_PATH))
	end)
	if ok and type(saved) == "table" then
		for key, field in pairs(FLAG_KEYS) do
			if type(saved[key]) == "boolean" then
				STATE[field] = saved[key]
			end
		end
		-- Index rewards used to be part of Auto Daily.
		if saved.AutoIndex == nil then
			STATE.autoIndex = STATE.autoDaily
		end
		-- Full Auto used to run everything whatever the other switches said.
		-- Now it turns them on, so an older file gets them on once. Auto Feed
		-- stays off if the player picked their own switches and left it off.
		if saved.FullAuto == true and saved.FullAutoSplit ~= true then
			local picked = false
			for key in pairs(FULL_AUTO) do
				picked = picked or (key ~= "antiAfk" and STATE[key] == true)
			end
			for key in pairs(FULL_AUTO) do
				STATE[key] = STATE[key] == true or key ~= "autoFeed" or not picked
			end
		end
		for key, field in pairs(TEXT_KEYS) do
			if type(saved[key]) == "string" and saved[key] ~= "" then
				STATE[field] = saved[key]
			end
		end
		-- The old name sounded like "chop the giants as well".
		if STATE.treeGiant == "Every giant" then
			STATE.treeGiant = "Only giants"
		end
	end
end

local saveConfig = nil
do
	-- The Config page can pause saving. This keeps the page this hub started with.
	local kit = getgenv().ZinoosKit
	saveConfig = function()
		if type(kit) == "table" and kit.blocked("ChopATree") then
			return
		end
		if typeof(writefile) ~= "function" then
			return
		end
		local payload = { FullAutoSplit = true }
		for key, field in pairs(FLAG_KEYS) do
			payload[key] = STATE[field] == true
		end
		for key, field in pairs(TEXT_KEYS) do
			payload[key] = tostring(STATE[field] or "")
		end
		pcall(function()
			if typeof(isfolder) == "function" and typeof(makefolder) == "function" and not isfolder("ZinoosHub") then
				makefolder("ZinoosHub")
			end
			writefile(CONFIG_PATH, HttpService:JSONEncode(payload))
		end)
	end
end

-- New players start with everything off and turn on what they want. Only
-- toggles you turned on yourself come back the next time you execute.
local FRESH_KEEP_ON = { notifications = true, hideOnStart = true }
local FRESH_DEFAULTS = {}
for _, key in pairs(FLAG_KEYS) do
	FRESH_DEFAULTS[key] = STATE[key] == true
end
FRESH_DEFAULTS.hideOnStart = false
local function freshOff()
	for key in pairs(FRESH_DEFAULTS) do
		STATE[key] = FRESH_KEEP_ON[key] == true
	end
end
freshOff()
do
	local mark = CONFIG_PATH .. ".chosen"
	local canRead = typeof(isfile) == "function" and typeof(readfile) == "function"
	local hadMark = canRead and isfile(mark)
	readConfig()
	if not hadMark then
		-- The menu starts closed, with its button at the top of the screen.
		STATE.hideOnStart = true
		-- Older versions saved every toggle on, picked or not. A file that
		-- still matches those defaults starts off once.
		local saved
		if canRead and isfile(CONFIG_PATH) then
			local ok, data = pcall(function()
				return HttpService:JSONDecode(readfile(CONFIG_PATH))
			end)
			saved = ok and type(data) == "table" and data or nil
		end
		local picked = false
		for flag, key in pairs(FLAG_KEYS) do
			if saved and type(saved[flag]) == "boolean" and saved[flag] ~= FRESH_DEFAULTS[key] then
				picked = true
			end
		end
		if not picked then
			freshOff()
		elseif saved.AutoTake == nil then
			-- Hatching never worked without this, so it follows Auto Hatch.
			STATE.autoTake = STATE.autoHatch
		end
		saveConfig()
		if typeof(writefile) == "function" then
			pcall(writefile, mark, "1")
		end
	end
end

local remotes = ReplicatedStorage:WaitForChild("EggGame"):WaitForChild("Remotes")
local Trees = require(ReplicatedStorage.EggGame.Trees)

local function remote(name)
	local item = remotes:FindFirstChild(name)
	return item
end

local function fire(name, ...)
	local item = remote(name)
	if item and item:IsA("RemoteEvent") then
		item:FireServer(...)
		return true
	end
	return false
end

local function invoke(name, ...)
	local item = remote(name)
	if not item or not item:IsA("RemoteFunction") then
		return nil
	end
	-- Never wait for good on an answer that does not come.
	local args, results = table.pack(...), nil
	task.spawn(function()
		results = { pcall(item.InvokeServer, item, table.unpack(args, 1, args.n)) }
	end)
	local asked = os.clock()
	while not results and running() and os.clock() - asked < 20 do
		task.wait()
	end
	elevate()
	if not results then
		return nil, "no answer"
	end
	if not results[1] then
		return nil, results[2]
	end
	return results[2], results[3]
end

local function cash()
	local wallet = LocalPlayer:FindFirstChild("Wallet")
	local value = wallet and wallet:FindFirstChild("Cash")
	if value and (value:IsA("NumberValue") or value:IsA("IntValue")) then
		return tonumber(value.Value) or 0
	end
	return 0
end

local function force()
	return tonumber(LocalPlayer:GetAttribute("Force")) or 0
end

local function rootPart()
	local character = LocalPlayer.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

local function myPlot()
	local plots = Workspace:FindFirstChild("Plots")
	if not plots then
		return nil
	end
	for _, plot in ipairs(plots:GetChildren()) do
		if plot:GetAttribute("Owner") == LocalPlayer.UserId or plot:GetAttribute("OwnerUserId") == LocalPlayer.UserId then
			return plot
		end
	end
	local id = tonumber(LocalPlayer:GetAttribute("PlotId"))
	return id and plots:FindFirstChild("Plot" .. id) or nil
end

local function equipAxe()
	local character = LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return nil
	end
	local held = character:FindFirstChildOfClass("Tool")
	if held and CollectionService:HasTag(held, "EggGameAxe") then
		return held
	end
	local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
	for _, tool in ipairs(backpack and backpack:GetChildren() or {}) do
		if tool:IsA("Tool") and CollectionService:HasTag(tool, "EggGameAxe") then
			humanoid:EquipTool(tool)
			return tool
		end
	end
	return nil
end

-- Seconds one tree takes at this strength: a hit every 0.42s, one in ten doubled.
local function treeSeconds(index, have)
	local health = tonumber(Trees.Zones[index] and Trees.Zones[index].Health) or 0
	return math.min(math.ceil(health / math.max(have * 1.1, 1)), tonumber(Trees.Zones[index] and Trees.Zones[index].MaxHits) or math.huge) * 0.42
end
-- The recommended strength fells a tree in half a minute. Some zones pay so
-- much more that their fruit is worth it long before that, so this goes by the
-- XP a second you really get. The forest shuts every five minutes, so a tree
-- has to fall within one opening.
local ZONE = { LONGEST = 220 }
function ZONE.bestAt(have)
	local best, top = 1, 0
	for index, zone in ipairs(type(Trees.Zones) == "table" and Trees.Zones or {}) do
		local seconds = treeSeconds(index, have)
		local ok, fruit = pcall(ZONE.fruit, zone.Fruit)
		local xp = ok and type(fruit) == "table" and tonumber(fruit.XP) or 0
		if Trees.recommendedForce(index) <= have then
			-- Easy enough by the game's own numbers: never worse than before.
			best, top = index, xp / (30 + index * 1.6 + seconds)
		elseif index > 2 and seconds <= ZONE.LONGEST then
			-- Over two minutes only one tree fits in each opening.
			local rate = xp / (seconds > 120 and 300 or 30 + index * 1.6 + seconds)
			if rate > top * 1.1 then
				best, top = index, rate
			end
		end
	end
	return best
end
local function bestZoneIndex()
	local have = force()
	if ZONE.have ~= have then
		ZONE.have, ZONE.best = have, ZONE.bestAt(have)
		elevate()
	end
	return ZONE.best
end

local function zoneFolder(index)
	local zones = Workspace:FindFirstChild("Lobby") and Workspace.Lobby:FindFirstChild("TreeZones")
	return zones and zones:FindFirstChild("Zone" .. tostring(index))
end

local function standingTrees(index)
	local zone = zoneFolder(index)
	local trees = zone and zone:FindFirstChild("Trees")
	local list = {}
	for _, tree in ipairs(trees and trees:GetChildren() or {}) do
		if tree:IsA("Model") and tree:GetAttribute("State") == "Standing" and (tonumber(tree:GetAttribute("Health")) or 0) > 0 then
			table.insert(list, tree)
		end
	end
	return list
end

-- Helpers for zones, finding the way and feeding live in one table.
local NAV = { known = {}, asked = {}, uids = {}, fedAt = {}, feedWait = 0, feedFails = 0 }

NAV.ZONES = { "Best for my strength" }
for index, def in ipairs(type(Trees.Zones) == "table" and Trees.Zones or {}) do
	table.insert(NAV.ZONES, string.format("%d. %s", index, tostring(def.Name)))
end
function NAV.chosenZone()
	local index = tonumber(string.match(tostring(STATE.chopZone), "^(%d+)%."))
	return index and Trees.Zones[index] and index or nil
end

-- The game only loads the forest around you, so far zones start out empty.
-- Zones are evenly spaced: two loaded ones tell where any other one is.
function NAV.zoneSpot(index)
	local low, high
	for number = 1, #Trees.Zones do
		local zone = zoneFolder(number)
		local ground = zone and zone:FindFirstChild("Ground")
		if ground then
			NAV.known[number] = ground.Position
		end
		if NAV.known[number] then
			low = low or number
			high = number
		end
	end
	if NAV.known[index] then
		return NAV.known[index]
	end
	if not low or low == high then
		return nil
	end
	local step = (NAV.known[high] - NAV.known[low]) / (high - low)
	return NAV.known[low] + step * (index - low)
end

function NAV.loadAround(key, spot, ready, every)
	if ready() then
		return true
	end
	if not spot or os.clock() - (NAV.asked[key] or -60) < (every or 15) then
		return false
	end
	-- This request can hang for good, whatever time limit it gets, so it runs on
	-- its own. With several hanging, walking closer is the only way left.
	if (NAV.streaming or 0) >= 3 and os.clock() - (NAV.streamAt or 0) < 60 then
		return false
	end
	NAV.asked[key] = os.clock()
	NAV.streamAt = os.clock()
	NAV.streaming = (NAV.streaming or 0) + 1
	task.spawn(function()
		pcall(function()
			LocalPlayer:RequestStreamAroundAsync(spot, 5)
		end)
		NAV.streaming -= 1
	end)
	local waited = os.clock()
	while running() and not ready() and os.clock() - waited < 3 do
		task.wait(0.1)
	end
	return ready()
end

function NAV.zoneReady(index)
	local zone = zoneFolder(index)
	local trees = zone and zone:FindFirstChild("Trees")
	return trees ~= nil and #trees:GetChildren() > 0
end
-- The game drops a far zone again seconds after loading it, so ask often.
function NAV.zoneLoaded(index)
	return NAV.loadAround("zone" .. index, NAV.zoneSpot(index), function()
		return NAV.zoneReady(index)
	end, 3)
end

-- Trees only grow back when the forest shuts. A zone seen with none standing
-- stays that way until then, loaded or not.
NAV.bare = {}
function NAV.zoneState(index)
	local round = ReplicatedStorage.EggGame.Trees:GetAttribute("CurtainNextClose") or 0
	if NAV.bare[index] == round then
		return "bare"
	end
	if not NAV.zoneLoaded(index) then
		return "far"
	end
	if #standingTrees(index) == 0 then
		NAV.bare[index] = round
		return "bare"
	end
	return "ready"
end

-- Chopping is no use without the fruit, so Auto Chop brings it home as well.
-- Only Auto Feed gives it to an egg.
function NAV.wantsFruit()
	return on("autoFeed") or on("autoChop")
end

local function nextZoneNeed()
	local have, now = force(), bestZoneIndex()
	if not Trees.Zones[now + 1] then
		return nil, nil
	end
	if not ZONE.need or ZONE.need <= have or ZONE.from ~= now then
		-- The least strength that makes a better zone the best one to chop.
		local low, high = have, math.max(Trees.recommendedForce(now + 1), have * 1.01)
		for _ = 1, 24 do
			local middle = (low + high) / 2
			if ZONE.bestAt(middle) > now then
				high = middle
			else
				low = middle
			end
		end
		elevate()
		ZONE.need, ZONE.from, ZONE.next = high, now, ZONE.bestAt(high)
	end
	local def = Trees.Zones[ZONE.next]
	return ZONE.need, def and def.Name or ("Zone " .. ZONE.next)
end

-- Getting around ------------------------------------------------------------
-- Everything is done on foot, one job at a time, with short pauses between
-- jobs. The game's own Travel button is only used to get unstuck.
local PathfindingService = game:GetService("PathfindingService")
local GameZones = require(ReplicatedStorage.EggGame.Zones)
local GameConfig = require(ReplicatedStorage.EggGame.Config)
ZONE.fruit = GameConfig.fruit
local BaseLayout = require(ReplicatedStorage.Shared.BaseLayout)
local CurtainRules
pcall(function()
	CurtainRules = require(ReplicatedStorage.Shared.CurtainRules)
end)
elevate()

local dice = Random.new()
local function pause(low, high)
	task.wait(dice:NextNumber(low, high))
end

local function flat(a, b)
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function humanoidOf()
	local character = LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return humanoid and humanoid.Health > 0 and humanoid or nil
end

local function curtainShut()
	if not CurtainRules then
		return false
	end
	local ok, shut = pcall(function()
		return CurtainRules:IsShutFor(LocalPlayer)
	end)
	elevate()
	return ok and shut == true
end

local function inForest(position)
	local ok, inside = pcall(GameZones.isPvP, position)
	elevate()
	return ok and inside == true
end

local function carrying()
	return LocalPlayer:GetAttribute("CarriedFruit") ~= nil
end

-- The game's paths run right along signs and fences, too tight for a player
-- on a mount. Moves each point a few steps away from whatever is beside it.
local CLEARANCE = 3
local function giveRoom(points)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { LocalPlayer.Character }
	params.RespectCanCollide = true
	local roomy = {}
	for index, point in ipairs(points) do
		local spot = point.Position
		if index > 1 and index < #points and point.Action ~= Enum.PathWaypointAction.Jump then
			for _ = 1, 3 do
				local closest, gap
				for _, part in ipairs(Workspace:GetPartBoundsInRadius(spot + Vector3.new(0, 3, 0), CLEARANCE, params)) do
					local half = part.Size / 2
					local offset = part.CFrame:PointToObjectSpace(spot + Vector3.new(0, 3, 0))
					local edge = part.CFrame:PointToWorldSpace(Vector3.new(
						math.clamp(offset.X, -half.X, half.X),
						math.clamp(offset.Y, -half.Y, half.Y),
						math.clamp(offset.Z, -half.Z, half.Z)
					))
					local distance = flat(spot, edge)
					-- Low things can be stepped over.
					if edge.Y > spot.Y + 1.4 and distance > 0.05 and distance < CLEARANCE - 0.1 and (not gap or distance < gap) then
						closest, gap = edge, distance
					end
				end
				if not closest then
					break
				end
				local away = (spot - closest) * Vector3.new(1, 0, 1)
				spot += away.Unit * (CLEARANCE - gap)
			end
			if (spot - point.Position).Magnitude > 4 then
				-- A narrow gap: the middle of it is as good as it gets.
				spot = point.Position
			end
		end
		roomy[index] = { Position = spot, Action = point.Action }
	end
	return roomy
end

-- Trees stand on wide roots that a path happily climbs over. Those count as
-- round things to walk past instead, also when the tree itself is down.
function NAV.rootsOf(tree)
	local base = tree:FindFirstChild("TrunkBase", true)
	if not base or not base:IsA("BasePart") then
		return nil
	end
	local wide = math.max(base.Size.X, base.Size.Z) / 2
	return wide, base.Position
end

function NAV.treesBetween(from, goal)
	local list = {}
	local zones = Workspace:FindFirstChild("Lobby") and Workspace.Lobby:FindFirstChild("TreeZones")
	local low, high = math.min(from.X, goal.X) - 40, math.max(from.X, goal.X) + 40
	for _, zone in ipairs(zones and zones:GetChildren() or {}) do
		local trees = zone:FindFirstChild("Trees")
		for _, tree in ipairs(trees and trees:GetChildren() or {}) do
			local roots, middle = NAV.rootsOf(tree)
			-- The tree you are walking to is not in the way.
			if roots and middle.X > low and middle.X < high and flat(middle, goal) > 3 then
				table.insert(list, { at = middle, radius = roots + 2.2 })
			end
		end
	end
	return list
end

-- Is anything solid, too high to step over, this close to the spot?
function NAV.tight(spot, need, params)
	local middle = spot + Vector3.new(0, 3, 0)
	for _, part in ipairs(Workspace:GetPartBoundsInRadius(middle, need, params)) do
		if part.Name ~= "TrunkBase" then
			local half = part.Size / 2
			local offset = part.CFrame:PointToObjectSpace(middle)
			local edge = part.CFrame:PointToWorldSpace(Vector3.new(
				math.clamp(offset.X, -half.X, half.X),
				math.clamp(offset.Y, -half.Y, half.Y),
				math.clamp(offset.Z, -half.Z, half.Z)
			))
			if edge.Y > spot.Y + 1.4 and flat(spot, edge) < need then
				return true
			end
		end
	end
	return false
end

function NAV.solidParams()
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { LocalPlayer.Character }
	params.RespectCanCollide = true
	return params
end

-- Turns a path into as few long straight legs as fit between the walls, so
-- the character runs smoothly instead of steering at every little point.
local function straighten(points)
	if #points < 3 then
		return points
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { LocalPlayer.Character }
	params.RespectCanCollide = true
	local lift = Vector3.new(0, 3, 0)
	local legs = { points[1] }
	local from = 1
	while from < #points do
		local to = from + 1
		if points[to].Action ~= Enum.PathWaypointAction.Jump then
			for ahead = from + 2, #points do
				local point = points[ahead]
				local line = point.Position - points[from].Position
				if point.Action == Enum.PathWaypointAction.Jump or math.abs(line.Y) > 1.5 or line.Magnitude > 90 then
					break
				end
				-- The wide check misses a fence you already touch, so thin lines at
				-- both shoulders look for that one.
				local start = points[from].Position + Vector3.new(0, 2, 0)
				local side = line.Magnitude > 0.1 and line.Unit:Cross(Vector3.yAxis) * 1.4 or Vector3.zero
				if not Workspace:Spherecast(points[from].Position + lift, 2, line, params)
					and not Workspace:Spherecast(points[from].Position + Vector3.new(0, 5.5, 0), 1.5, line, params)
					and not Workspace:Raycast(start, line, params)
					and not Workspace:Raycast(start + side, line, params)
					and not Workspace:Raycast(start - side, line, params) then
					to = ahead
				end
			end
		end
		table.insert(legs, points[to])
		from = to
	end
	return legs
end

local function findPath(from, to)
	-- Riding a mount makes you too tall for signs and low branches.
	for _, radius in ipairs({ 3, 2, 1.5 }) do
		local ok, points = pcall(function()
			local path = PathfindingService:CreatePath({ AgentRadius = radius, AgentHeight = radius > 1.5 and 8 or 5, AgentCanJump = true, WaypointSpacing = 5 })
			path:ComputeAsync(from, to)
			return path.Status == Enum.PathStatus.Success and path:GetWaypoints() or {}
		end)
		if ok and #points > 1 then
			return points
		end
	end
	return {}
end

-- The game's paths like to hop your fences, which a mount cannot do. Your
-- plot has a front gate and a pen gate, both in the middle: go through those.
local plotGates = {}
local function gatesBetween(from, to)
	local plot = myPlot()
	if not plot then
		return {}
	end
	local info = plotGates[plot]
	if not info then
		local ok, built = pcall(function()
			local pen = GameZones.pen(plot)
			local origin = BaseLayout.point(pen.frame, 0, 0, 0)
			local scale = (BaseLayout.point(pen.frame, 0, 1, 0) - origin).Magnitude
			local inward = (BaseLayout.point(pen.frame, 0, 1, 0) - origin).Unit
			local total, count = 0, 0
			for _, name in ipairs({ "Frente_A", "Frente_B" }) do
				for _, part in ipairs(plot.Decor.Cerca[name]:GetChildren()) do
					if part:IsA("BasePart") then
						total += (part.Position - origin):Dot(inward)
						count += 1
					end
				end
			end
			return { origin = origin, inward = inward, lines = { total / count, pen.d1 * scale } }
		end)
		elevate()
		if not ok then
			return {}
		end
		info = built
		plotGates[plot] = info
	end
	local function place(position)
		local offset = (position - info.origin) * Vector3.new(1, 0, 1)
		local depth = offset:Dot(info.inward)
		return depth, (offset - info.inward * depth).Magnitude
	end
	local startDepth, startSide = place(from)
	local endDepth, endSide = place(to)
	local entering = endDepth > startDepth
	if (entering and endSide or startSide) > 48 then
		return {}
	end
	local stops = {}
	for _, line in ipairs(info.lines) do
		if (startDepth - line) * (endDepth - line) < 0 then
			local before = info.origin + info.inward * (line - 5)
			local after = info.origin + info.inward * (line + 5)
			-- Already standing in the gateway: only the far side matters.
			local near = entering and before or after
			local pair = { near, entering and after or before }
			if math.abs(startDepth - line) < 6 and startSide < 4 then
				table.remove(pair, 1)
			end
			if entering then
				table.move(pair, 1, #pair, #stops + 1, stops)
			else
				table.move(stops, 1, #stops, #pair + 1)
				table.move(pair, 1, #pair, 1, stops)
			end
		end
	end
	for index, stop in ipairs(stops) do
		stops[index] = Vector3.new(stop.X, from.Y, stop.Z)
	end
	return stops
end

local function route(from, to)
	local stops = gatesBetween(from, to)
	if #stops > 0 then
		table.insert(stops, to)
		local all, at = {}, from
		for _, stop in ipairs(stops) do
			local leg = findPath(at, stop)
			if #leg < 2 then
				all = nil
				break
			end
			table.move(leg, #all == 0 and 1 or 2, #leg, #all + 1, all)
			at = stop
		end
		if all then
			return all
		end
	end
	return findPath(from, to)
end

-- Teleport mode presses the game's own Base and Farm buttons when that is
-- shorter. The server does the move, so it is a normal thing to see. It never
-- sets your position itself, which is far easier to spot. The game ignores the
-- buttons while you carry something, so that part is always on foot.
local HOPS = { Trees = Vector3.new(64, 3, 39) }
local lastHop = 0
local function hopTowards(goal)
	local root = rootPart()
	if STATE.travelMode ~= "Teleport" or not root or os.clock() - lastHop < 4 then
		return false
	end
	if carrying() or LocalPlayer:GetAttribute("CarriedGift") ~= nil or LocalPlayer:GetAttribute("TutorialStep") ~= nil then
		return false
	end
	if not HOPS.Base then
		local plot = myPlot()
		local base = plot and plot:FindFirstChild("Base")
		local spot = base and base:FindFirstChild("TrainingSpot", true)
		HOPS.Base = spot and spot.Position or nil
	end
	local walk = flat(root.Position, goal)
	local pick, left
	for name, spot in pairs(HOPS) do
		local rest = flat(spot, goal)
		if walk - rest > 45 and (not left or rest < left) then
			pick, left = name, rest
		end
	end
	if not pick then
		return false
	end
	lastHop = os.clock()
	pause(0.15, 0.4)
	local from = root.Position
	fire("Travel", pick)
	local waited = os.clock()
	while running() and os.clock() - waited < 1.2 do
		task.wait()
		root = rootPart()
		if root and flat(root.Position, from) > 25 then
			HOPS[pick] = root.Position
			STATE.hops = (STATE.hops or 0) + 1
			pause(0.2, 0.45)
			return true
		end
	end
	-- It did not move you. Walk, and leave the button alone for a bit.
	lastHop = os.clock() + 20
	return false
end

-- The hub plans its own walks. The game's path finder squeezes through bushes
-- and lamp posts and climbs over roots; this keeps to open ground with room
-- for the mount. The map is flat, so a grid of 3 stud squares does it. Each
-- square knows how far the nearest solid thing is.
local SQUARE, SIDE = 3, 12
NAV.tiles = {}
function NAV.tile(tx, tz)
	local key = tx * 10000 + tz
	local size = SQUARE * SIDE
	local middle = Vector3.new((tx + 0.5) * size, 0, (tz + 0.5) * size)
	local root = rootPart()
	local away = root and flat(root.Position, middle) or 0
	local tile = NAV.tiles[key]
	-- Far parts of the map may not be loaded yet: look again from close by.
	if tile and os.clock() - tile.at < 120 and not (tile.away > 180 and away < 180) then
		return tile
	end
	tile = { at = os.clock(), away = away, gap = table.create(SIDE * SIDE, 5), floor = {} }
	for _, part in ipairs(Workspace:GetPartBoundsInBox(CFrame.new(middle + Vector3.new(0, 3.9, 0)), Vector3.new(size + 10, 5, size + 10), NAV.solidParams())) do
		-- Anything loose is a player or a pet. Trees are looked at on their own.
		if part.Anchored and part.Name ~= "TrunkBase" and part.Name ~= "Hitbox" then
			local half, frame = part.Size / 2, part.CFrame
			local right, up, look = frame.RightVector, frame.UpVector, frame.LookVector
			local reachX = math.abs(right.X) * half.X + math.abs(up.X) * half.Y + math.abs(look.X) * half.Z + 5
			local reachZ = math.abs(right.Z) * half.X + math.abs(up.Z) * half.Y + math.abs(look.Z) * half.Z + 5
			for cx = math.max(tx * SIDE, math.floor((frame.X - reachX) / SQUARE)), math.min(tx * SIDE + SIDE - 1, math.floor((frame.X + reachX) / SQUARE)) do
				for cz = math.max(tz * SIDE, math.floor((frame.Z - reachZ) / SQUARE)), math.min(tz * SIDE + SIDE - 1, math.floor((frame.Z + reachZ) / SQUARE)) do
					local spot = Vector3.new((cx + 0.5) * SQUARE, 3.5, (cz + 0.5) * SQUARE)
					local offset = frame:PointToObjectSpace(spot)
					local edge = frame * Vector3.new(
						math.clamp(offset.X, -half.X, half.X),
						math.clamp(offset.Y, -half.Y, half.Y),
						math.clamp(offset.Z, -half.Z, half.Z)
					)
					if edge.Y > 1.4 and edge.Y < 6.6 then
						local slot = (cx - tx * SIDE) * SIDE + (cz - tz * SIDE) + 1
						tile.gap[slot] = math.min(tile.gap[slot], flat(edge, spot))
					end
				end
			end
		end
	end
	NAV.tiles[key] = tile
	return tile
end

-- Finds the way over open ground. Returns nil if there is none.
function NAV.overGround(from, goal)
	local me = rootPart()
	local rays = RaycastParams.new()
	rays.FilterType = Enum.RaycastFilterType.Exclude
	rays.FilterDescendantsInstances = { LocalPlayer.Character }
	rays.RespectCanCollide = true
	local roots = {}
	for _, tree in ipairs(NAV.treesBetween(from, goal)) do
		local reach = math.ceil((tree.radius + 3) / SQUARE)
		local tx, tz = math.floor(tree.at.X / SQUARE), math.floor(tree.at.Z / SQUARE)
		for cx = tx - reach, tx + reach do
			for cz = tz - reach, tz + reach do
				local gap = flat(Vector3.new((cx + 0.5) * SQUARE, 0, (cz + 0.5) * SQUARE), tree.at) - tree.radius + 1.7
				local key = cx * 100000 + cz
				roots[key] = math.min(roots[key] or 5, gap)
			end
		end
	end
	-- Room around a square, or nil where there is no floor.
	local function room(cx, cz)
		local tx, tz = cx // SIDE, cz // SIDE
		local tile = NAV.tile(tx, tz)
		local slot = (cx - tx * SIDE) * SIDE + (cz - tz * SIDE) + 1
		local floor = tile.floor[slot]
		if floor == nil then
			local spot = Vector3.new((cx + 0.5) * SQUARE, 1.6, (cz + 0.5) * SQUARE)
			floor = Workspace:Raycast(spot, Vector3.new(0, -4, 0), rays) ~= nil or (me ~= nil and flat(me.Position, spot) > 200)
			tile.floor[slot] = floor
		end
		return floor and math.min(tile.gap[slot], roots[cx * 100000 + cz] or 5) or nil
	end
	local lowX, highX = math.floor((math.min(from.X, goal.X) - 60) / SQUARE), math.floor((math.max(from.X, goal.X) + 60) / SQUARE)
	local lowZ, highZ = math.floor((math.min(from.Z, goal.Z) - 60) / SQUARE), math.floor((math.max(from.Z, goal.Z) + 60) / SQUARE)
	local startX, startZ = math.floor(from.X / SQUARE), math.floor(from.Z / SQUARE)
	local endX, endZ = math.floor(goal.X / SQUARE), math.floor(goal.Z / SQUARE)
	local function ahead(cx, cz)
		local dx, dz = math.abs(cx - endX), math.abs(cz - endZ)
		return math.max(dx, dz) + 0.414 * math.min(dx, dz)
	end
	local first, last = startX * 100000 + startZ, endX * 100000 + endZ
	local cost, came, done = { [first] = 0 }, {}, {}
	local heap = { { ahead(startX, startZ), startX, startZ, first } }
	local function push(entry)
		local at = #heap + 1
		heap[at] = entry
		while at > 1 do
			local above = at // 2
			if heap[above][1] <= entry[1] then
				break
			end
			heap[at], heap[above] = heap[above], entry
			at = above
		end
	end
	local function pop()
		local top, tail = heap[1], table.remove(heap)
		if #heap > 0 then
			local at = 1
			heap[1] = tail
			while true do
				local child = at * 2
				if child > #heap then
					break
				end
				if child < #heap and heap[child + 1][1] < heap[child][1] then
					child += 1
				end
				if heap[child][1] >= tail[1] then
					break
				end
				heap[at], heap[child] = heap[child], tail
				at = child
			end
		end
		return top
	end
	local looked, found, rested, budget = 0, false, os.clock(), 0.006
	while #heap > 0 and looked < 15000 do
		local entry = pop()
		local cx, cz, key = entry[2], entry[3], entry[4]
		if key == last then
			found = true
			break
		end
		if not done[key] then
			done[key] = true
			looked += 1
			if os.clock() - rested > budget then
				-- Spread over a few frames, so the game does not hitch. A slow
				-- phone gets a bigger share, or it would stand still for ages.
				budget = math.clamp(task.wait() * 0.3, 0.006, 0.04)
				rested = os.clock()
			end
			for dx = -1, 1 do
				for dz = -1, 1 do
					local nx, nz = cx + dx, cz + dz
					local next = nx * 100000 + nz
					if (dx ~= 0 or dz ~= 0) and not done[next] and nx >= lowX and nx <= highX and nz >= lowZ and nz <= highZ then
						local gap = room(nx, nz)
						local price
						if gap and gap >= 1.7 then
							price = 1 + math.max(0, 4 - gap) * 0.6
						elseif gap and (math.max(math.abs(nx - startX), math.abs(nz - startZ)) <= 4 or math.max(math.abs(nx - endX), math.abs(nz - endZ)) <= 4) then
							-- You can start or end right beside something.
							price = 12
						end
						if price then
							local total = cost[key] + price * (dx ~= 0 and dz ~= 0 and 1.414 or 1)
							if total < (cost[next] or math.huge) then
								cost[next] = total
								came[next] = entry
								push({ total + ahead(nx, nz), nx, nz, next })
							end
						end
					end
				end
			end
		end
	end
	if not found then
		return nil
	end
	local squares = { goal }
	local entry = came[last]
	while entry and entry[4] ~= first do
		table.insert(squares, 1, Vector3.new((entry[2] + 0.5) * SQUARE, 0, (entry[3] + 0.5) * SQUARE))
		entry = came[entry[4]]
	end
	table.insert(squares, 1, from)
	-- Long straight legs wherever the ground between is open.
	local function open(a, b)
		local line = (b - a) * Vector3.new(1, 0, 1)
		local count = math.ceil(line.Magnitude / 1.5)
		for step = 1, count - 1 do
			local spot = a + line * (step / count)
			local gap = room(math.floor(spot.X / SQUARE), math.floor(spot.Z / SQUARE))
			if not gap or gap < 2.6 then
				return false
			end
		end
		return true
	end
	local points, at = { { Position = from, Action = Enum.PathWaypointAction.Walk } }, 1
	while at < #squares do
		local to, misses = at + 1, 0
		for try = at + 2, #squares do
			if (squares[try] - squares[at]).Magnitude > 120 or misses > 6 then
				break
			elseif open(squares[at], squares[try]) then
				to, misses = try, 0
			else
				misses += 1
			end
		end
		table.insert(points, { Position = squares[to], Action = Enum.PathWaypointAction.Walk })
		at = to
	end
	return points
end

function NAV.plan(from, goal, straight)
	if from.Y > 0 and from.Y < 9 and math.abs(goal.Y) < 9 then
		local ok, points = pcall(NAV.overGround, from, goal)
		if ok and points then
			return points
		elseif not ok then
			STATE.lastError = "plan: " .. tostring(points)
		end
	end
	STATE.oldPaths = (STATE.oldPaths or 0) + 1
	local points = giveRoom(route(from, goal))
	return straight and straighten(points) or points
end

-- Stuck on something: steps to the open spot that is best on the way.
function NAV.stepAside(root, humanoid, goal, tries)
	local params = NAV.solidParams()
	local rays = RaycastParams.new()
	rays.FilterType = Enum.RaycastFilterType.Exclude
	rays.FilterDescendantsInstances = { LocalPlayer.Character }
	rays.RespectCanCollide = true
	local ground = Vector3.new(root.Position.X, root.Position.Y - 3, root.Position.Z)
	local pick, top
	for _, reach in ipairs({ 6, 9, 13 }) do
		for step = 0, 15 do
			local angle = step / 16 * 2 * math.pi
			local spot = ground + Vector3.new(math.cos(angle), 0, math.sin(angle)) * reach
			if not NAV.tight(spot, 2.8, params) and not Workspace:Spherecast(root.Position, 1.1, spot - ground, rays) then
				-- A different one each time, so it never bounces between two.
				local score = flat(spot, goal) + dice:NextNumber(0, 4 + tries * 5)
				if not top or score < top then
					pick, top = spot, score
				end
			end
		end
		if pick then
			break
		end
	end
	if not pick then
		humanoid.Jump = true
		pick = root.Position - root.CFrame.LookVector * 5 + root.CFrame.RightVector * dice:NextNumber(-6, 6)
	end
	local started = os.clock()
	while running() and os.clock() - started < 0.9 and flat(root.Position, pick) > 1.5 do
		humanoid:MoveTo(pick)
		task.wait()
	end
end

-- Walks to goal. keepGoing() returning false ends it early.
local stuckCount = 0
local function walkTo(goal, near, timeout, keepGoing)
	local deadline = os.clock() + timeout
	while running() and os.clock() < deadline do
		local root, humanoid = rootPart(), humanoidOf()
		if not root or not humanoid then
			return false
		end
		if flat(root.Position, goal) <= near then
			return true
		end
		if hopTowards(goal) then
			root = rootPart()
			if not root then
				return false
			end
		end
		local points = NAV.plan(root.Position, goal, stuckCount < 3)
		local index = 2
		local begin = root.Position
		local lastSpot, lastCheck = root.Position, os.clock()
		local wasCarrying = carrying() or LocalPlayer:GetAttribute("CarriedGift") ~= nil
		while running() and os.clock() < deadline do
			if wasCarrying and not carrying() and LocalPlayer:GetAttribute("CarriedGift") == nil then
				-- Out of the forest with it: teleporting works again.
				wasCarrying = false
				if hopTowards(goal) then
					break
				end
			end
			root, humanoid = rootPart(), humanoidOf()
			if not root or not humanoid or (keepGoing and keepGoing() == false) then
				if root and humanoid then
					humanoid:MoveTo(root.Position)
				end
				return false
			end
			if flat(root.Position, goal) <= near then
				humanoid:MoveTo(root.Position)
				stuckCount = 0
				return true
			end
			if flat(root.Position, begin) > 150 and flat(root.Position, goal) > 60 then
				-- More of the map has loaded by now: plan the rest again.
				break
			end
			local point = points[index]
			local passed = false
			if point and points[index - 1] then
				-- Running past a corner counts as reaching it: no turning back.
				local leg = (point.Position - points[index - 1].Position) * Vector3.new(1, 0, 1)
				local gone = (root.Position - point.Position) * Vector3.new(1, 0, 1)
				passed = gone.Magnitude < 5 and gone:Dot(leg) > 0
			end
			if point and (passed or flat(root.Position, point.Position) < 1.8) then
				index += 1
				local following = points[index]
				humanoid:MoveTo(following and following.Position or goal)
			elseif point then
				if point.Action == Enum.PathWaypointAction.Jump and flat(root.Position, point.Position) < 6 then
					humanoid.Jump = true
				end
				humanoid:MoveTo(point.Position)
			else
				humanoid:MoveTo(goal)
			end
			if os.clock() - lastCheck > 1.2 then
				if flat(root.Position, lastSpot) < 1.5 then
					-- Back off to one side, then look for a new way round.
					stuckCount += 1
					NAV.stepAside(root, humanoid, goal, stuckCount)
					break
				end
				lastSpot, lastCheck = root.Position, os.clock()
			end
			task.wait()
		end
		if stuckCount >= 6 and not carrying() and LocalPlayer:GetAttribute("CarriedGift") == nil then
			-- Wedged into something: use the game's own Base button.
			stuckCount = 0
			fire("Travel", "Base")
			task.wait(2)
			return false
		end
	end
	return false
end

-- Holds a prompt for as long as a player would have to. With done() it also
-- checks that it worked, and tries the executor's own way if it did not.
local function holdPrompt(prompt, done)
	if not prompt or not prompt.Enabled then
		return false
	end
	prompt:InputHoldBegin()
	task.wait(prompt.HoldDuration + dice:NextNumber(0.1, 0.35))
	prompt:InputHoldEnd()
	if not done then
		return true
	end
	local function settled()
		local waited = os.clock()
		while running() and os.clock() - waited < 1.5 do
			if done() then
				return true
			end
			task.wait(0.05)
		end
		return done()
	end
	if settled() then
		return true
	end
	if typeof(fireproximityprompt) == "function" and prompt.Parent and prompt.Enabled then
		pcall(fireproximityprompt, prompt)
		elevate()
		return settled()
	end
	return false
end

local function findTool(attribute)
	local character = LocalPlayer.Character
	local held = character and character:FindFirstChildOfClass("Tool")
	-- Anything with the game's padlock on it is left alone.
	if held and held:GetAttribute(attribute) ~= nil and held:GetAttribute("Locked") ~= true then
		return held, true
	end
	local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
	for _, tool in ipairs(backpack and backpack:GetChildren() or {}) do
		if tool:IsA("Tool") and tool:GetAttribute(attribute) ~= nil and tool:GetAttribute("Locked") ~= true then
			return tool, false
		end
	end
	return nil, false
end

local function takeOut(attribute)
	local tool, held = findTool(attribute)
	local humanoid = humanoidOf()
	if tool and not held and humanoid then
		humanoid:EquipTool(tool)
		pause(0.25, 0.6)
	end
	return tool
end

-- Trees ----------------------------------------------------------------------
local function isUp(tree)
	local owner = tree:GetAttribute("OnlyFor")
	return tree.Parent ~= nil
		and tree:GetAttribute("State") == "Standing"
		and (tonumber(tree:GetAttribute("Health")) or 0) > 0
		and (owner == nil or owner == LocalPlayer.UserId)
end

local function mutationWorth(tree)
	local worth = 1
	pcall(function()
		worth = GameConfig.fruitXPMultiplier(tree:GetAttribute("Mutation"))
	end)
	elevate()
	local giant = tonumber(tree:GetAttribute("Giant")) or 0
	return (tonumber(worth) or 1) * (1 + giant / 100)
end

-- Your picks: which trees to chop, which fruit to keep, when an egg comes out.
local PICKS = { worth = {}, KINDS = { "Every tree", "Mutated or giant" }, KEEP = { "Feed everything", "Mutated or giant" } }
PICKS.GIANTS = { "Any size", "Only giants", "150% or bigger", "200% or bigger", "300% or bigger", "500% or bigger", "800% or bigger" }
PICKS.KEEP_GIANTS = { "Do not keep", "Every giant", "150% or bigger", "200% or bigger", "300% or bigger", "500% or bigger", "800% or bigger" }
PICKS.COUNTS = { "Any number", "1 or more", "2 or more", "3 or more", "4 or more", "5 or more", "6 or more", "8 or more", "10 or more", "12 or more", "15 or more" }
PICKS.EGGS = { "When growing gets slow" }
PICKS.eggLevel = {}
do
	local list = {}
	for _, mutation in ipairs(GameConfig.Mutations or {}) do
		local worth = tonumber(mutation.XPMultiplier) or 1
		if worth > 1 then
			table.insert(list, { name = mutation.Name .. " or better", worth = worth })
		end
	end
	table.sort(list, function(a, b)
		return a.worth < b.worth
	end)
	for _, entry in ipairs(list) do
		PICKS.worth[entry.name] = entry.worth
		table.insert(PICKS.KINDS, entry.name)
		table.insert(PICKS.KEEP, entry.name)
	end
	for index, egg in ipairs(GameConfig.Eggs or {}) do
		if index > 1 then
			local name = tostring(egg.Name) .. " or better"
			PICKS.eggLevel[name] = index
			table.insert(PICKS.EGGS, name)
		end
	end
	table.insert(PICKS.EGGS, "Never, I take it out")
	PICKS.MUTATED_EGGS = table.clone(PICKS.EGGS)
	table.insert(PICKS.MUTATED_EGGS, 1, "Same as plain eggs")
end

function PICKS.parts(mutation)
	local ok, parts = pcall(GameConfig.mutationParts, mutation)
	elevate()
	local list = {}
	for _, part in pairs(ok and type(parts) == "table" and parts or {}) do
		if part ~= "Normal" and part ~= "" then
			table.insert(list, part)
		end
	end
	return list
end

-- Does this mutation and size match a pick like "Gold or better"?
function PICKS.kindFits(pick, mutation, giant)
	if pick == "Mutated or giant" then
		return (mutation or "Normal") ~= "Normal" or (tonumber(giant) or 0) > 0
	end
	local need = PICKS.worth[pick]
	if not need then
		return false
	end
	local ok, worth = pcall(GameConfig.fruitXPMultiplier, mutation)
	elevate()
	return ok and (tonumber(worth) or 1) >= need
end
function PICKS.giantFits(pick, giant)
	giant = tonumber(giant) or 0
	return giant > 0 and giant >= (tonumber(string.match(tostring(pick), "^(%d+)%%")) or 1)
end

function PICKS.anyTree()
	return STATE.treeKind == "Every tree" and STATE.treeGiant == "Any size"
end
function PICKS.tree(tree)
	local mutation, giant = tree:GetAttribute("Mutation"), tree:GetAttribute("Giant")
	return (STATE.treeKind == "Every tree" or PICKS.kindFits(STATE.treeKind, mutation, giant))
		and (STATE.treeGiant == "Any size" or PICKS.giantFits(STATE.treeGiant, giant))
end

function PICKS.keeps(tool)
	local mutation, giant = tool:GetAttribute("Mutation"), tool:GetAttribute("Giant")
	return (STATE.keepFruit ~= "Feed everything" and PICKS.kindFits(STATE.keepFruit, mutation, giant))
		or (STATE.keepGiant ~= "Do not keep" and PICKS.giantFits(STATE.keepGiant, giant))
end

-- When an egg comes out: nil means the usual rule, false means leave it in.
function PICKS.egg(level, mutation, giant)
	local count = #PICKS.parts(mutation) + ((tonumber(giant) or 0) > 0 and 1 or 0)
	local pick = STATE.takePlain
	if count > 0 then
		if count < (tonumber(string.match(tostring(STATE.takeCount), "^(%d+)")) or 0) then
			return false
		end
		if STATE.takeMutated ~= "Same as plain eggs" then
			pick = STATE.takeMutated
		end
	end
	if pick == "Never, I take it out" then
		return false
	end
	local goal = PICKS.eggLevel[pick]
	if goal then
		return level >= goal
	end
	return nil
end

-- Some quests ask for mutated fruit. Any zone will do for those.
local function wantsMutation()
	local ok, list = pcall(function()
		return HttpService:JSONDecode(LocalPlayer:GetAttribute("Quests"))
	end)
	for _, quest in ipairs(ok and type(list) == "table" and list or {}) do
		if type(quest) == "table" and quest.done ~= true and string.find(tostring(quest.id), "Mutat", 1, true) then
			return true
		end
	end
	return false
end

local function pickTree()
	local root = rootPart()
	if not root then
		return nil
	end
	local chosen = NAV.chosenZone()
	local best = chosen or bestZoneIndex()
	local state = NAV.zoneState(best)
	if STATE.chocolateFirst == true then
		for index = best, chosen or 1, -1 do
			for _, tree in ipairs(standingTrees(index)) do
				if isUp(tree) and string.find(tostring(tree:GetAttribute("Mutation")), "Chocolate", 1, true) then
					return tree
				end
			end
		end
	end
	if STATE.primalTrees == true and STATE.primalMissing then
		local missing = STATE.primalMissing()
		for index = next(missing) and best or 0, chosen or 1, -1 do
			for _, tree in ipairs(standingTrees(index)) do
				if isUp(tree) then
					for _, part in ipairs(PICKS.parts(tree:GetAttribute("Mutation"))) do
						if missing[part] then
							return tree
						end
					end
				end
			end
		end
	end
	local picky = not PICKS.anyTree()
	if not chosen and not picky then
		local tree = PICKS.questTree(best)
		if tree then
			return tree
		end
	end
	if on("mutatedFirst") then
		for index = best, not chosen and wantsMutation() and 1 or best, -1 do
			local pick, top
			for _, tree in ipairs(standingTrees(index)) do
				if isUp(tree) and (not picky or PICKS.tree(tree)) then
					local worth = mutationWorth(tree)
					if index < best and #PICKS.parts(tree:GetAttribute("Mutation")) == 0 then
						-- A giant from an easy zone brings the egg no mutation.
						worth = 1
					end
					if worth > 1 and (not top or worth > top) then
						pick, top = tree, worth
					end
				end
			end
			if pick then
				return pick
			end
		end
	end
	-- Too far away to be loaded: walk there. Never settle for a tree next door,
	-- its fruit is worth next to nothing.
	if state == "far" and NAV.zoneSpot(best) and os.clock() >= (NAV.farWait or 0) then
		return nil, best
	end
	-- Older zones give a fraction of the XP, so with training on the time is
	-- better spent getting stronger. One zone back still helps an egg that is
	-- nearly there.
	local lowest = chosen or 1
	if not chosen and on("autoTrain") and not picky then
		local left = NAV.fruitLeft()
		lowest = left and left <= 8 and math.max(1, best - 1) or best
		if lowest < best then
			NAV.zoneState(lowest)
		end
	end
	for index = best, lowest, -1 do
		local nearest, gap
		for _, tree in ipairs(standingTrees(index)) do
			if isUp(tree) and (not picky or PICKS.tree(tree)) then
				local distance = flat(tree:GetPivot().Position, root.Position)
				if not gap or distance < gap then
					nearest, gap = tree, distance
				end
			end
		end
		if nearest then
			return nearest
		end
	end
	return nil
end

-- Fruit drops with nobody's name on it once the tutorial is over, so yours
-- is told apart by the tree you felled and the moment it fell.
local felled = {}
local myFruit = setmetatable({}, { __mode = "k" })
local fruitDue = 0
local function stepChop()
	if curtainShut() then
		return false
	end
	-- Not enough time left to fell a tree and get out before the forest shuts.
	local closes = tonumber(ReplicatedStorage.EggGame.Trees:GetAttribute("CurtainNextClose"))
	if closes and closes - Workspace:GetServerTimeNow() < 40 then
		return false
	end
	local tree, far = pickTree()
	if far then
		STATE.detail = "Walking to " .. tostring(Trees.Zones[far].Name)
		walkTo(NAV.zoneSpot(far), 30, 60, function()
			return on("autoChop") and not NAV.zoneReady(far) and not curtainShut()
		end)
		if not NAV.zoneReady(far) then
			NAV.farWait = os.clock() + 20
		end
		return true
	end
	if not tree then
		return false
	end
	-- What is left of this tree has to fall before the forest shuts.
	local health = tonumber(tree:GetAttribute("Health")) or 0
	local zone = Trees.Zones[tonumber(tree:GetAttribute("Zone")) or 1]
	local takes = math.min(math.ceil(health / math.max(force() * 1.1, 1)), zone and tonumber(zone.MaxHits) or math.huge) * 0.42
	local limit = math.clamp(takes * 1.5, 60, 240)
	if closes and takes <= ZONE.LONGEST and closes - Workspace:GetServerTimeNow() < takes + 35 then
		return false
	end
	local def = Trees.Zones[tonumber(tree:GetAttribute("Zone")) or 1]
	local name = tostring(tree:GetAttribute("Fruit") or (def and def.Fruit) or "a")
	local function wanted()
		return on("autoChop") and isUp(tree)
	end
	STATE.detail = "Walking to " .. name .. " tree"
	-- Beside the roots, not on top of them. The axe reaches 12.
	local reach = math.clamp((NAV.rootsOf(tree) or 5) + dice:NextNumber(1.2, 2.4), 5.5, 9.8)
	if not walkTo(tree:GetPivot().Position, reach, 90, wanted) then
		return true
	end
	local spot = tree:GetPivot().Position
	local axe = equipAxe()
	pause(0.2, 0.5)
	STATE.detail = string.format("Chopping %s (%s)", name, def and def.Name or "the forest")
	STATE.tree = tree
	local started = os.clock()
	while running() and wanted() and os.clock() - started < limit do
		local root = rootPart()
		if not root or flat(root.Position, tree:GetPivot().Position) > 12 then
			break
		end
		axe = equipAxe()
		if axe and axe.Parent == LocalPlayer.Character then
			axe:Activate()
			task.wait(0.08)
			axe:Deactivate()
		end
		-- The game lets an axe hit every 0.35s, its own Auto Swing every 0.38s.
		pause(0.29, 0.37)
	end
	STATE.tree = nil
	if not isUp(tree) and os.clock() - started < limit then
		table.insert(felled, { at = spot, when = Workspace:GetServerTimeNow() })
		if #felled > 12 then
			table.remove(felled, 1)
		end
		fruitDue = os.clock() + 4
	end
	return true
end

-- Sharing the time between chopping and training. In a zone you only just
-- reached, trees take so long that chopping alone never leaves time to get
-- stronger. Every second away from the log is paid back with training.
NAV.TRAIN_TIME = { "Automatic", "Only when no trees are left", "A quarter of the time", "Half of the time", "Most of the time" }
NAV.trainOwed, NAV.trainSeen = 0, os.clock()
function NAV.trainBoost()
	local ends = tonumber(LocalPlayer:GetAttribute("TrainBoostEnds")) or 0
	return ends > Workspace:GetServerTimeNow() and tonumber(LocalPlayer:GetAttribute("TrainBoost")) or 1
end
function NAV.trainShare()
	local picked = STATE.trainTime
	if picked == "A quarter of the time" then
		return 0.25
	elseif picked == "Half of the time" then
		return 0.5
	elseif picked == "Most of the time" then
		return 0.75
	elseif picked ~= "Automatic" then
		return 0
	end
	local boost = NAV.trainBoost()
	-- The next zone is minutes away and its fruit is worth far more: go for it.
	local wait = NAV.zoneWait()
	if wait and wait <= 1200 then
		return 0.95
	elseif wait == false and boost <= 1 then
		return 0.5
	end
	-- Fruit worth ten times more is next. Nothing here grows you like getting
	-- there, however close an egg is.
	if boost < 4 and NAV.zoneJump() >= 10 then
		return boost > 1 and 0.85 or 0.7
	end
	-- A few more fruit and an egg levels up. Better pets pay for far more
	-- strength than the log gives in that time, so chop first.
	local fruit = NAV.fruitLeft()
	if boost < 4 and fruit and fruit <= 8 then
		return 0
	end
	-- A strength boost is running: do not spend it on walking about.
	if boost > 1 and nextZoneNeed() then
		return boost >= 4 and 0.9 or 0.75
	end
	local zone = Trees.Zones[NAV.chosenZone() or bestZoneIndex()]
	local health = zone and tonumber(zone.Health)
	if not health or not nextZoneNeed() then
		return 0
	end
	-- Seconds one tree of your zone takes at your strength.
	local seconds = health / math.max(force() * 1.1, 1) * 0.42
	return seconds > 15 and 0.5 or 0
end
-- Strength a second at the log, without boosts, from what you really gained.
NAV.gained, NAV.gainTime = 0, 0
function NAV.noteGain(passed)
	local have = force()
	local before = NAV.forceSeen
	NAV.forceSeen = have
	if before and have >= before and passed < 5 and LocalPlayer:GetAttribute("Training") == true then
		NAV.gained += (have - before) / math.max(NAV.trainBoost(), 1)
		NAV.gainTime += passed
		if NAV.gainTime > 90 then
			NAV.gained, NAV.gainTime = NAV.gained / 2, NAV.gainTime / 2
		end
	end
end
-- How many times better the fruit of the next zone is.
function NAV.zoneJump()
	if NAV.chosenZone() or not nextZoneNeed() then
		return 0
	end
	local zone = Trees.Zones[ZONE.next]
	local ok, fruit = pcall(GameConfig.fruit, zone and zone.Fruit)
	elevate()
	return (ok and type(fruit) == "table" and tonumber(fruit.XP) or 0) / math.max(NAV.zoneFruitXP(), 1)
end
-- Seconds of training until the next zone, if its fruit is at least twice as good.
function NAV.zoneWait()
	local need = nextZoneNeed()
	if not need or NAV.chosenZone() then
		return nil
	end
	local zone = Trees.Zones[ZONE.next or bestZoneIndex() + 1]
	local ok, fruit = pcall(GameConfig.fruit, zone and zone.Fruit)
	elevate()
	if not ok or type(fruit) ~= "table" or (tonumber(fruit.XP) or 0) < NAV.zoneFruitXP() * 2 then
		return nil
	end
	if NAV.gainTime < 6 or NAV.gained <= 0 then
		-- Not measured yet: false, so a short bout of training comes first.
		return false
	end
	return (need - force()) / (NAV.gained / NAV.gainTime * math.max(NAV.trainBoost(), 1))
end
function NAV.trainTurn()
	local now = os.clock()
	local passed = math.min(now - NAV.trainSeen, 120)
	NAV.trainSeen = now
	NAV.noteGain(passed)
	local share = NAV.trainShare()
	if share <= 0 or not on("autoTrain") then
		NAV.trainOwed = 0
		NAV.trainNow = false
		return false
	end
	if LocalPlayer:GetAttribute("Training") == true then
		NAV.trainOwed = math.max(0, NAV.trainOwed - passed)
	else
		NAV.trainOwed = math.min(600, NAV.trainOwed + passed * share / (1 - share))
	end
	if NAV.trainOwed <= 0 then
		NAV.trainNow = false
	elseif NAV.trainOwed > (NAV.gainTime < 6 and 5 or 45) then
		NAV.trainNow = true
	end
	return NAV.trainNow == true
end

-- True while trees stand in your zone that your own picks leave alone.
function NAV.skipsTrees()
	if PICKS.anyTree() or curtainShut() then
		return false
	end
	for _, tree in ipairs(standingTrees(NAV.chosenZone() or bestZoneIndex())) do
		if isUp(tree) and not PICKS.tree(tree) then
			return true
		end
	end
	return false
end

-- Training: standing on the pad is all it takes. Stand beside the log, never
-- in it, or the character gets wedged.
local trainSide
local function stepTrain()
	local plot = myPlot()
	local base = plot and plot:FindFirstChild("Base")
	local training = base and base:FindFirstChild("Training")
	local spot = training and training:FindFirstChild("TrainingSpot")
	local pad = training and training:FindFirstChild("TrainingPad")
	local root = rootPart()
	if not spot or not pad or not root then
		return false
	end
	local need, name = nextZoneNeed()
	if need then
		STATE.detail = string.format("Training for %s (%s / %s strength)", name, GameConfig.formatNumber(force()), GameConfig.formatNumber(need))
	else
		STATE.detail = "Training, every zone is already open"
	end
	if on("autoChop") and NAV.skipsTrees() then
		STATE.detail = "Training. Normal trees are skipped, see Skip Normal Trees in Chop"
	end
	local away = flat(root.Position, spot.Position)
	if LocalPlayer:GetAttribute("Training") == true and away > 4.4 then
		equipAxe()
		return true
	end
	if away <= 4.4 then
		fire("Travel", "Base")
		task.wait(1.5)
		return true
	end
	trainSide = trainSide or CFrame.new(pad.Size.X * 0.5 - dice:NextNumber(2.4, 3.2), 0, dice:NextNumber(-2, 2))
	local goal = (pad.CFrame * trainSide).Position
	walkTo(goal, 1.6, 40, function()
		return on("autoTrain")
	end)
	return true
end

-- Fruit and eggs -------------------------------------------------------------
local function incubators()
	local plot = myPlot()
	local folder = plot and plot:FindFirstChild("Incubators")
	local list = {}
	for index = 1, 4 do
		local item = folder and folder:FindFirstChild("Incubator" .. index)
		if item and item:GetAttribute("EggInside") == true and item:FindFirstChild("ControlPanel") then
			NAV.home = item.ControlPanel:GetPivot().Position
			table.insert(list, item)
		end
	end
	return list
end

local function eggIndex(item)
	local ok, index = pcall(GameConfig.eggIndex, item:GetAttribute("EggTier"))
	elevate()
	return ok and tonumber(index) or 1
end

local function eggNeeds(item)
	local ok, egg = pcall(GameConfig.egg, item:GetAttribute("EggTier"))
	elevate()
	local goal = ok and type(egg) == "table" and tonumber(egg.XP)
	if not goal then
		return nil
	end
	return math.max(0, goal - (tonumber(item:GetAttribute("EggXP")) or 0))
end

function NAV.zoneFruitXP()
	local zone = Trees.Zones[NAV.chosenZone() or bestZoneIndex()]
	local ok, fruit = pcall(GameConfig.fruit, zone and zone.Fruit)
	elevate()
	return ok and type(fruit) == "table" and tonumber(fruit.XP) or 0
end

-- How many plain fruit from your zone the egg you feed still needs. The other
-- eggs get none, so being close does not count for them.
function NAV.fruitLeft()
	local worth = NAV.zoneFruitXP()
	if worth <= 0 or not on("autoChop") or not on("autoFeed") then
		return nil
	end
	local item = NAV.feedTarget(incubators())
	local need = item and eggNeeds(item)
	return need and need / worth or nil
end

NAV.FEED = { "Best egg", "Closest to its next level", "Lowest egg", "Share between them", "Incubator 1", "Incubator 2", "Incubator 3", "Incubator 4" }
function NAV.feedTarget(list)
	-- An egg on the last level cannot grow any more.
	local growing = {}
	for _, item in ipairs(list) do
		if eggNeeds(item) then
			table.insert(growing, item)
		end
	end
	if #growing > 0 then
		list = growing
	end
	local slot = string.match(tostring(STATE.feedEgg), "^Incubator (%d)$")
	local pick, top
	for _, item in ipairs(list) do
		if slot and item.Name == "Incubator" .. slot then
			return item
		end
		local need = math.log10((eggNeeds(item) or 0) + 1) / 1000
		local score = eggIndex(item) - need
		if STATE.feedEgg == "Closest to its next level" then
			score = -need
		elseif STATE.feedEgg == "Lowest egg" then
			score = -eggIndex(item) - need
		elseif STATE.feedEgg == "Share between them" then
			score = -(NAV.fedAt[item.Name] or 0)
		end
		if not top or score > top then
			pick, top = item, score
		end
	end
	return pick
end

-- Where home is, also while the game has your base unloaded.
function NAV.homeSpot()
	if not NAV.home then
		pcall(function()
			local frame = BaseLayout.frameFromAttributes(myPlot())
			NAV.home = BaseLayout.point(frame, 0, 60, 0)
		end)
		elevate()
	end
	return NAV.home
end

local function panelPrompt(item)
	return item.ControlPanel:FindFirstChild("EggPrompt", true)
end

local function walkHome(what, keepGoing)
	STATE.detail = what
	local list = incubators()
	if #list == 0 then
		-- On phones the game unloads your base while you are in the forest.
		NAV.loadAround("home", NAV.homeSpot(), function()
			return #incubators() > 0
		end)
		list = incubators()
	end
	local target = NAV.feedTarget(list)
	if not target then
		local spot = NAV.homeSpot()
		if spot then
			walkTo(spot, 10, 120, keepGoing)
		end
		return nil
	end
	if walkTo(target.ControlPanel:GetPivot().Position, dice:NextNumber(6, 8), 120, keepGoing) then
		return target
	end
	return nil
end

local lastFruitXP = 0
local function stepFeed()
	local tool = STATE.spareFruit()
	if not tool or os.clock() < NAV.feedWait then
		return false
	end
	local name = tostring(tool:GetAttribute("Fruit"))
	local function wanted()
		return on("autoFeed") and tool:GetAttribute("Locked") ~= true
	end
	local item = walkHome("Taking " .. name .. " to the egg", wanted)
	if not item then
		if #incubators() == 0 then
			-- Nothing to feed right now. Do something else for a bit.
			NAV.feedWait = os.clock() + 15
		end
		return true
	end
	tool = STATE.spareFruit()
	local humanoid = humanoidOf()
	if not tool or not humanoid or not wanted() then
		return true
	end
	if tool.Parent ~= LocalPlayer.Character then
		humanoid:EquipTool(tool)
		pause(0.25, 0.6)
	end
	lastFruitXP = tonumber(tool:GetAttribute("XP")) or lastFruitXP
	pause(0.2, 0.6)
	local prompt = panelPrompt(item)
	local waited = os.clock()
	while prompt and string.find(prompt.ActionText, "Take", 1, true) and os.clock() - waited < 1.5 do
		-- The button still says take: the game has not seen the fruit yet.
		task.wait(0.1)
	end
	if prompt and not string.find(prompt.ActionText, "Take", 1, true) and holdPrompt(prompt, function()
		return tool.Parent ~= LocalPlayer.Character and tool.Parent ~= LocalPlayer:FindFirstChildOfClass("Backpack")
	end) then
		STATE.detail = "Fed " .. name .. " to the egg"
		STATE.fed = (STATE.fed or 0) + 1
		NAV.fedAt[item.Name] = os.clock()
		NAV.feedFails = 0
	else
		NAV.feedFails += 1
		if NAV.feedFails >= 3 then
			NAV.feedFails = 0
			NAV.feedWait = os.clock() + 60
			STATE.detail = "The egg did not take the fruit, trying again in a minute"
		end
	end
	pause(0.9, 1.6)
	return true
end

local function stepCarry()
	if not carrying() then
		return false
	end
	-- Leaving the forest turns the fruit into an item. Keep running through
	-- that, and only stop if the fruit is really gone.
	local lastSeen = os.clock()
	walkHome("Carrying " .. tostring(LocalPlayer:GetAttribute("CarriedFruit")) .. " home", function()
		if carrying() or findTool("Fruit") then
			lastSeen = os.clock()
		end
		return os.clock() - lastSeen < 1.5
	end)
	return true
end

local pickTries = setmetatable({}, { __mode = "k" })
local function isMine(fruit)
	-- Fruit you had in your hands and dropped, by dying or getting hit.
	if NAV.uids[fruit:GetAttribute("FruitUid") or ""] then
		return true
	end
	local owner = fruit:GetAttribute("OnlyFor")
	if owner ~= nil then
		return owner == LocalPlayer.UserId
	end
	if myFruit[fruit] == nil then
		local from, when = fruit:GetAttribute("DropFrom"), fruit:GetAttribute("DropAt")
		if typeof(from) == "Vector3" and type(when) == "number" then
			for _, drop in ipairs(felled) do
				if math.abs(when - drop.when) < 5 and flat(from, drop.at) < 30 then
					myFruit[fruit] = true
					break
				end
			end
		end
	end
	return myFruit[fruit] == true
end

local function ownFruit()
	local folder = Workspace:FindFirstChild("GroundFruits")
	local best, worth
	for _, fruit in ipairs(folder and folder:GetChildren() or {}) do
		if fruit:IsA("Model") and (pickTries[fruit] or 0) < 4 and isMine(fruit) then
			local xp = tonumber(fruit:GetAttribute("XP")) or 0
			if not worth or xp > worth then
				best, worth = fruit, xp
			end
		end
	end
	return best
end

local function stepPickUp()
	local fruit = ownFruit()
	if not fruit then
		if os.clock() < fruitDue then
			STATE.detail = "Waiting for the fruit to drop"
			return true
		end
		return false
	end
	local spot = fruit:GetPivot().Position
	if curtainShut() and inForest(spot) then
		return false
	end
	STATE.detail = "Picking up " .. tostring(fruit:GetAttribute("Fruit") or fruit.Name)
	local there = walkTo(spot, dice:NextNumber(3.5, 5.5), 60, function()
		return fruit.Parent ~= nil and NAV.wantsFruit()
	end)
	pickTries[fruit] = (pickTries[fruit] or 0) + 1
	if there then
		pause(0.15, 0.4)
		holdPrompt(fruit:FindFirstChildWhichIsA("ProximityPrompt", true), function()
			return carrying() or fruit.Parent == nil
		end)
		fruitDue = 0
		pause(0.3, 0.7)
	end
	return true
end

-- Into the pen through the middle of the gate, never at the fence.
local function walkIntoPen(keepGoing)
	local plot = myPlot()
	local ok, outside, gate, spot = pcall(function()
		local pen = GameZones.pen(plot)
		return BaseLayout.point(pen.frame, 0, pen.d1 - 6, 0), BaseLayout.point(pen.frame, 0, pen.d1 + 5, 0), BaseLayout.point(pen.frame, dice:NextNumber(-7, 7), pen.d1 + dice:NextNumber(11, 16), 0)
	end)
	elevate()
	local root = rootPart()
	if not ok or not root then
		return false
	end
	local okIn, inside = pcall(GameZones.isInPen, plot, root.Position)
	elevate()
	if not (okIn and inside) then
		if not walkTo(outside, 2, 60, keepGoing) or not walkTo(gate, 2, 10, keepGoing) then
			return false
		end
	end
	walkTo(spot, 2.5, 6, keepGoing)
	return true
end

local function penEggs()
	local plot = myPlot()
	local eggs = plot and plot:FindFirstChild("Eggs")
	local count = 0
	for _, egg in ipairs(eggs and eggs:GetChildren() or {}) do
		if egg:GetAttribute("OwnerUserId") == LocalPlayer.UserId then
			count += 1
		end
	end
	return count
end

local placeWait = 0
local function stepPlaceEgg()
	if os.clock() < placeWait or not findTool("EggTier") or penEggs() >= (tonumber(GameConfig.PenEggsMax) or 4) then
		return false
	end
	STATE.detail = "Putting the egg in the pen"
	if not walkIntoPen(function()
		return on("autoTake")
	end) then
		return true
	end
	local tool = takeOut("EggTier")
	if tool then
		pause(0.2, 0.5)
		tool:Activate()
		pause(1, 1.5)
		if tool.Parent == LocalPlayer.Character then
			placeWait = os.clock() + 20
		end
	end
	return true
end

-- Eggs also gain XP on their own, faster with every training upgrade.
-- Kept by name: your base unloads while you are in the forest, and comes back
-- as new parts.
local eggPace = {}
local function paceOf(item)
	local tier, xp, now = item:GetAttribute("EggTier"), tonumber(item:GetAttribute("EggXP")) or 0, os.clock()
	local seen = eggPace[item.Name]
	if not seen or seen.tier ~= tier or xp < seen.xp then
		eggPace[item.Name] = { tier = tier, xp = xp, at = now }
		return nil
	end
	return now - seen.at > 12 and (xp - seen.xp) / (now - seen.at) or nil
end

-- Takes an egg out once its next level is more than five minutes away.
local EGG_PATIENCE = 300
local function eggDone(item)
	if LocalPlayer:GetAttribute("TutorialStep") == "Take" then
		return true
	end
	local pace = paceOf(item)
	local picked = PICKS.egg(eggIndex(item), item:GetAttribute("EggMutation"), item:GetAttribute("EggGiant"))
	if picked ~= nil then
		return picked
	end
	if PICKS.questEgg(item) then
		return true
	end
	if eggIndex(item) < 2 or not pace then
		return false
	end
	local need = eggNeeds(item)
	if not need then
		return true
	end
	-- Right after a restart nothing has been fed yet, so go by what the fruit
	-- in your zone is worth. Otherwise good eggs come out too early.
	local fruitXP = lastFruitXP
	if on("autoChop") or on("autoFeed") then
		local zone = Trees.Zones[NAV.chosenZone() or bestZoneIndex()]
		local ok, fruit = pcall(GameConfig.fruit, zone and zone.Fruit)
		elevate()
		fruitXP = math.max(fruitXP, ok and type(fruit) == "table" and tonumber(fruit.XP) or 0)
	end
	return need > math.max(pace * EGG_PATIENCE, fruitXP * 8, 1)
end

-- The tutorial locks the eggs on every step but its own "Take" one.
local TUTORIAL_LOCKS = { Chop = true, Home = true, Feed = true, PlaceEgg = true, Hatch = true, PlacePet = true, Upgrade = true, Train = true }
local takeWait = setmetatable({}, { __mode = "k" })
local function stepTakeEgg()
	if TUTORIAL_LOCKS[LocalPlayer:GetAttribute("TutorialStep") or ""] then
		return false
	end
	if findTool("EggTier") or penEggs() >= (tonumber(GameConfig.PenEggsMax) or 4) then
		return false
	end
	-- Fruit you just brought home goes in first.
	if on("autoFeed") and os.clock() >= (NAV.feedWait or 0) and STATE.spareFruit() then
		return false
	end
	for _, item in ipairs(incubators()) do
		if os.clock() >= (takeWait[item] or 0) and eggDone(item) then
			local prompt = panelPrompt(item)
			STATE.detail = "Taking the egg out"
			if walkTo(item.ControlPanel:GetPivot().Position, dice:NextNumber(6, 8), 40, function()
				return on("autoTake")
			end) then
				-- With fruit in hand the button feeds instead of taking.
				equipAxe()
				pause(0.4, 0.8)
				-- The button goes dead for about a second after a fruit, then says take.
				local asked = os.clock()
				while running() and prompt and os.clock() - asked < 4 and not (prompt.Enabled and string.find(prompt.ActionText, "Take", 1, true)) do
					task.wait(0.1)
				end
				if prompt and string.find(prompt.ActionText, "Take", 1, true) then
					holdPrompt(prompt, function()
						return findTool("EggTier") ~= nil
					end)
				end
				pause(0.4, 0.8)
				if not findTool("EggTier") then
					-- Still in there: leave it alone for a bit.
					takeWait[item] = os.clock() + 30
				end
			end
			return true
		end
	end
	return false
end

local boughtAt = {}
local function jsonList(name)
	local raw = LocalPlayer:GetAttribute(name)
	if type(raw) ~= "string" or raw == "" then
		return {}
	end
	local ok, list = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	return ok and type(list) == "table" and list or {}
end

local function canSpend(key, price)
	price = tonumber(price) or -1
	if price < 0 or cash() < price then
		return false
	end
	-- With far more cash than it costs there is nothing to wait for.
	return os.clock() - (boughtAt[key] or 0) >= (cash() > price * 5 and 1.5 or 6)
end

local function markBuy(key, text)
	boughtAt[key] = os.clock()
	STATE.detail = text
end

local function stepUpgrade()
	local plot = myPlot()
	if not plot then
		return false
	end
	if LocalPlayer:GetAttribute("TutorialStep") == "Upgrade" and os.clock() - (boughtAt.free or -10) > 8 then
		boughtAt.free = os.clock()
		fire("TrainUpgrade")
		return false
	end
	local training = plot:FindFirstChild("TrainingSign", true)
	if training and training:GetAttribute("Kind") == "Training" then
		local price = training:GetAttribute("Price")
		if canSpend("train", price) then
			fire("TrainUpgrade")
			markBuy("train", "Upgraded training")
			return true
		end
	end
	for _, sign in ipairs(plot:GetDescendants()) do
		local price = sign:GetAttribute("Price")
		local slot = sign:GetAttribute("Slot")
		local kind = sign:GetAttribute("Kind")
		if slot ~= nil and price ~= nil and kind ~= "Training" and kind ~= "Pen" and kind ~= "Speed" and kind ~= "Luck" and canSpend("slot" .. tostring(slot), price) and not NAV.saves("slot", price) then
			fire("UpgradeIncubator", slot)
			markBuy("slot" .. tostring(slot), "Upgraded incubator " .. tostring(slot))
			return true
		end
	end
	local pen = plot:FindFirstChild("PenSign", true)
	if pen and pen:GetAttribute("Kind") == "Pen" and canSpend("pen", pen:GetAttribute("Price")) and not NAV.saves("pen", pen:GetAttribute("Price")) then
		fire("UpgradePen")
		markBuy("pen", "Upgraded the pen")
		return true
	end
	return false
end
-- After a big jump in income there can be twenty upgrades to catch up on.
function NAV.upgrades()
	for _ = 1, 5 do
		if not running() or not stepUpgrade() then
			return
		end
		pause(0.3, 0.7)
	end
end

-- Garden signs are bought with time points, standing at the sign.
local function stepGarden()
	local plot = myPlot()
	local garden = plot and plot:FindFirstChild("Garden", true)
	for _, sign in ipairs(garden and garden:GetChildren() or {}) do
		local kind = sign:GetAttribute("Kind")
		local price = tonumber(sign:GetAttribute("Price")) or -1
		local points = tonumber(LocalPlayer:GetAttribute("TimePoints")) or 0
		local axe = on("autoAxes") and GameConfig.Axes.List[(tonumber(LocalPlayer:GetAttribute("AxeLevel")) or 0) + 1]
		if axe and axe.Price <= price * 4 and not (on("autoGarden") and sign:GetAttribute("Unlock") == true) then
			-- Axes are the better use of points early on.
			price = -1
		end
		if (kind == "Speed" or kind == "Luck") and sign:GetAttribute("Locked") ~= true and price > 0 and points >= price and os.clock() - (boughtAt["garden" .. kind] or -60) >= 60 then
			boughtAt["garden" .. kind] = os.clock()
			local nextLevel = (tonumber(sign:GetAttribute("Level")) or 0) + 1
			local unlocking = sign:GetAttribute("Unlock") == true
			STATE.detail = "Walking to the garden sign"
			if not walkTo((sign:FindFirstChild("Board") or sign):GetPivot().Position, 6, 40) then
				return true
			end
			invoke("Garden", "HoldBegin", unlocking and "Unlock" or kind, nextLevel)
			pause(1.15, 1.4)
			if running() and invoke("Garden", unlocking and "Unlock" or "Upgrade", kind, nextLevel) == true then
				STATE.detail = string.format("Garden %s to level %d", kind, nextLevel)
			end
			return true
		end
	end
	return false
end

-- Shops: axes cost time points, trails and mounts cost cash. Every one of
-- them multiplies strength. Nothing here can spend Robux.
local SharedConfig = require(ReplicatedStorage.Shared.Config)
local Mounts = require(ReplicatedStorage.EggGame.Mounts)
local QuestBook = { ById = {} }
do
	local ok, book = pcall(require, ReplicatedStorage.EggGame:FindFirstChild("Quests"))
	if ok and type(book) == "table" and type(book.ById) == "table" then
		QuestBook = book
	end
end
elevate()

local function shopReady(key)
	return os.clock() - (boughtAt[key] or -600) > 45
end

local function visitShop(key, position, flag, what)
	boughtAt[key] = os.clock()
	STATE.detail = "Walking to buy the " .. what
	if not walkTo(position, 8, 60, function()
		return on(flag)
	end) then
		return false
	end
	pause(0.4, 1)
	return true
end

local function nextTrail()
	local owned = {}
	for _, key in ipairs(jsonList("Trails")) do
		owned[tostring(key)] = true
	end
	local pick
	local money = cash()
	for _, trail in ipairs(SharedConfig.Trails) do
		if owned[trail.Key] then
			pick = nil
		elseif (tonumber(trail.Price) or math.huge) <= money then
			pick = trail
		end
	end
	return pick
end

-- A better trail skips the cheaper ones, but a quest can still ask for one.
-- Only three quests are open at a time, so a skipped trail blocks the rest.
function PICKS.questTrail()
	local owned = jsonList("Trails")
	for _, quest in ipairs(on("autoQuests") and jsonList("Quests") or {}) do
		local key = type(quest) == "table" and quest.done ~= true and string.match(tostring(quest.id), "^Trail(%a+)$")
		if key and not table.find(owned, key) then
			for _, trail in ipairs(SharedConfig.Trails) do
				-- Small change only, so it never eats what you save for the next one.
				if trail.Key == key and (tonumber(trail.Price) or math.huge) <= cash() * 0.2 then
					return trail
				end
			end
		end
	end
	return nil
end

-- Quests that want a certain fruit in the egg. Only three quests are open at
-- a time, so one left undone keeps all the bigger rewards behind it shut.
function PICKS.fruitQuests()
	local list = {}
	for _, quest in ipairs(on("autoQuests") and jsonList("Quests") or {}) do
		local entry = type(quest) == "table" and quest.done ~= true and QuestBook.ById[quest.id]
		if entry and (entry.Kind == "FedGiant" or entry.Kind == "FedMutation" or entry.Kind == "FedMutated" or entry.Kind == "ZoneFruit") then
			table.insert(list, entry)
		end
	end
	return list
end
function PICKS.questWants(entry, fruit, mutation, giant)
	if entry.Kind == "ZoneFruit" then
		return fruit ~= nil and fruit == entry.Fruit
	elseif entry.Kind == "FedGiant" then
		return (tonumber(giant) or 0) >= (tonumber(entry.MinGiant) or math.huge)
	end
	local parts = PICKS.parts(mutation)
	if entry.Kind == "FedMutated" then
		return #parts > 0
	end
	for _, wanted in ipairs(entry.Mutations or {}) do
		if table.find(parts, wanted) then
			return true
		end
	end
	return false
end

-- Quests that want an egg hatched or put in the pen hold up the rest too.
-- Your weakest egg that counts does the job, unless one is hatching already.
function PICKS.questEgg(item)
	if penEggs() > 0 then
		return false
	end
	local function value(egg)
		local count = #PICKS.parts(egg:GetAttribute("EggMutation")) + ((tonumber(egg:GetAttribute("EggGiant")) or 0) > 0 and 1 or 0)
		return eggIndex(egg), count, tonumber(egg:GetAttribute("EggXP")) or 0
	end
	for _, quest in ipairs(on("autoQuests") and jsonList("Quests") or {}) do
		local entry = type(quest) == "table" and quest.done ~= true and QuestBook.ById[quest.id]
		if entry and (entry.Kind == "HatchEgg" or entry.Kind == "PenEgg") then
			local ok, tier = pcall(GameConfig.eggIndex, entry.Tier)
			elevate()
			tier = ok and tonumber(tier)
			local pick, top
			for _, egg in ipairs(tier and incubators() or {}) do
				local level, count, xp = value(egg)
				-- Not an egg far above what is asked, that one can keep growing.
				if level >= tier and level <= tier + 3 and count >= (tonumber(entry.MinMutations) or 0) then
					local score = level * 100 + count + xp / 1e30
					if not top or score < top then
						pick, top = egg, score
					end
				end
			end
			if pick == item then
				return true
			end
		end
	end
	return false
end

-- True when feeding this fruit helps one of your quests.
function PICKS.questFruit(mutation, giant, fruit)
	for _, entry in ipairs(PICKS.fruitQuests()) do
		if PICKS.questWants(entry, fruit, mutation, giant) then
			return true
		end
	end
	return false
end

-- The nearest tree whose fruit helps a quest, in any zone you can chop.
function PICKS.questTree(best)
	if not on("autoFeed") then
		return nil
	end
	local root = rootPart()
	local quests = PICKS.fruitQuests()
	if not root or #quests == 0 then
		return nil
	end
	for _, entry in ipairs(quests) do
		local zone = entry.Kind == "ZoneFruit" and tonumber(entry.Zone)
		if zone and zone < best then
			NAV.zoneLoaded(zone)
		end
		if not zone or zone <= best then
			local pick, gap
			for index = zone or best, zone or 1, -1 do
				for _, tree in ipairs(standingTrees(index)) do
					if isUp(tree) then
						local def = Trees.Zones[index]
						if PICKS.questWants(entry, tree:GetAttribute("Fruit") or def and def.Fruit, tree:GetAttribute("Mutation"), tree:GetAttribute("Giant")) then
							local distance = flat(tree:GetPivot().Position, root.Position)
							if not gap or distance < gap then
								pick, gap = tree, distance
							end
						end
					end
				end
			end
			if pick then
				return pick
			end
		end
	end
	return nil
end

PICKS.MOUNTS, PICKS.mountRank = { "Any" }, {}
for _, mount in ipairs(Mounts.List) do
	if mount.Source == "Shop" and mount.Tier and not PICKS.mountRank[mount.Tier] then
		PICKS.mountRank[mount.Tier] = #PICKS.MOUNTS
		if #PICKS.MOUNTS > 1 or mount.Tier ~= "Common" then
			table.insert(PICKS.MOUNTS, mount.Tier .. " or better")
		else
			PICKS.mountRank[mount.Tier] = 0
		end
	end
end
local function nextMount()
	local lowest = PICKS.mountRank[string.match(tostring(STATE.mountTier), "^(%a+) or better$") or ""] or 0
	local shop = Workspace.Lobby:FindFirstChild("MountShop")
	local have = tonumber(LocalPlayer:GetAttribute("MountBonus")) or 1
	local owned = "," .. tostring(LocalPlayer:GetAttribute("MountsOwned") or "") .. ","
	local pick
	for key in string.gmatch(tostring(shop and shop:GetAttribute("OnSale") or ""), "[^,]+") do
		local mount
		for _, entry in ipairs(Mounts.List) do
			if entry.Key == key then
				mount = entry
			end
		end
		local price = mount and tonumber(mount.Price)
		if price and price > 0 and price <= cash() and (PICKS.mountRank[mount.Tier] or 0) >= lowest and mount.Bonus > have and not string.find(owned, "," .. key .. ",", 1, true) and (not pick or mount.Bonus > pick.Bonus) then
			pick = mount
		end
	end
	return pick, shop
end

local function stepShops()
	if LocalPlayer:GetAttribute("TutorialStep") ~= nil then
		return false
	end
	if on("autoAxes") and shopReady("axe") then
		local level = tonumber(LocalPlayer:GetAttribute("AxeLevel")) or 0
		local axe = GameConfig.Axes.List[level + 1]
		local shop = Workspace.Lobby:FindFirstChild("AxeShop")
		if axe and shop and (tonumber(LocalPlayer:GetAttribute("TimePoints")) or 0) >= axe.Price then
			if visitShop("axe", shop:GetPivot().Position, "autoAxes", axe.Name) and invoke("AxeShop", "Buy", level + 1) == true then
				STATE.say("Bought an axe", axe.Name .. ", " .. axe.Bonus .. "x strength")
				boughtAt.axe = nil
			end
			return true
		end
	end
	if on("autoTrails") and shopReady("trail") then
		local trail = nextTrail()
		local forQuest = trail == nil
		trail = trail or PICKS.questTrail()
		local look = LocalPlayer:GetAttribute("TrailLook")
		local shop = Workspace:FindFirstChild("TrailShop")
		local pad = shop and shop:GetAttribute("Pad")
		if trail and typeof(pad) == "Vector3" then
			if visitShop("trail", pad, "autoTrails", trail.Key .. " trail") then
				fire("Trail", "buy", trail.Key)
				pause(1, 1.5)
				if table.find(jsonList("Trails"), trail.Key) then
					STATE.say("Bought a trail", forQuest and trail.Key .. ", for your quest" or trail.Key .. ", " .. GameConfig.trailForce(trail.Key) .. "x training")
					if forQuest and type(look) == "string" and look ~= "" and LocalPlayer:GetAttribute("TrailLook") ~= look then
						-- Put the one you were wearing back on.
						fire("Trail", "wear", look)
					end
				end
			end
			return true
		end
	end
	if on("autoMounts") and shopReady("mount") then
		local mount, shop = nextMount()
		if mount then
			if visitShop("mount", shop:GetPivot().Position, "autoMounts", mount.DisplayName) and invoke("MountShop", "Buy", mount.Key) == true then
				pause(0.8, 1.4)
				if LocalPlayer:GetAttribute("EquippedMount") ~= mount.Key then
					invoke("MountShop", "Equip", mount.Key)
				end
				STATE.say("Bought a mount", mount.DisplayName .. ", " .. mount.Bonus .. "x strength")
			end
			return true
		end
	end
	return false
end

local function stepHatch()
	local plot = myPlot()
	local eggs = plot and plot:FindFirstChild("Eggs")
	for _, egg in ipairs(eggs and eggs:GetChildren() or {}) do
		if egg:GetAttribute("Ready") == true and egg:GetAttribute("OwnerUserId") == LocalPlayer.UserId then
			local id = egg:GetAttribute("EggId")
			if id ~= nil then
				fire("HatchEgg", id)
				STATE.detail = "Hatching an egg"
				return
			end
		end
	end
end

local lastEquip = 0
local function stepEquip()
	-- A pet on its way to the market would go straight back in the pen.
	if os.clock() - lastEquip < 15 or os.clock() < (NAV.selling or 0) then
		return
	end
	lastEquip = os.clock()
	-- Only when the pets you own or the pen changed. Asking again every time
	-- put "already in your pen" on the screen non-stop.
	local ids = {}
	for _, place in ipairs({ LocalPlayer:FindFirstChildOfClass("Backpack"), LocalPlayer.Character }) do
		for _, tool in ipairs(place:GetChildren()) do
			if tool:IsA("Tool") and tool:GetAttribute("PetId") ~= nil then
				table.insert(ids, tostring(tool:GetAttribute("PetId")))
			end
		end
	end
	if #ids == 0 then
		return
	end
	table.sort(ids)
	local now = table.concat(ids, ",") .. "|" .. tostring(LocalPlayer:GetAttribute("PenLimit"))
	if now == STATE.petsSeen then
		return
	end
	STATE.petsSeen = now
	fire("EquipBestPets")
end

local lastDaily = 0
local function stepDaily()
	if os.clock() - lastDaily < 120 then
		return
	end
	lastDaily = os.clock()
	invoke("Daily", "claim")
end

-- The same short names the game uses: Qa, Qi, Sx, Sp, Oc, No, Dc and on.
local function money(amount)
	local value = tonumber(amount) or 0
	local fine, text = pcall(GameConfig.formatNumber, math.abs(value))
	elevate()
	return (value < 0 and "-$" or "$") .. (fine and tostring(text) or string.format("%.3g", math.abs(value)))
end

-- What to save up for: the training level or trail that adds the most strength
-- for its price. Incubators and pen spots used to go first whenever they were a
-- bit cheaper, and that kept the big ones out of reach for hours.
NAV.SPEND = { "Strength first", "Cheapest first" }
function NAV.trainNext()
	local level = tonumber(LocalPlayer:GetAttribute("TrainingLevel")) or 1
	local levels = GameConfig.Training.Levels
	return level, levels[level], levels[level + 1]
end
function NAV.saveGoal()
	local pick
	local function offer(price, times, name)
		if (tonumber(price) or 0) > 0 and times > 1.05 then
			local score = price / math.log(times)
			if not pick or score < pick.score then
				pick = { price = price, score = score, name = name }
			end
		end
	end
	local level, now, after = NAV.trainNext()
	if now and after then
		offer(after.Price, after.Gain / math.max(now.Gain, 1), "Training Lv " .. (level + 1))
	end
	if on("autoTrails") then
		local owned = jsonList("Trails")
		local have = 1
		for _, trail in ipairs(SharedConfig.Trails) do
			if table.find(owned, trail.Key) then
				have = math.max(have, tonumber(GameConfig.trailForce(trail.Key)) or 1)
			end
		end
		for _, trail in ipairs(SharedConfig.Trails) do
			offer(trail.Price, (tonumber(GameConfig.trailForce(trail.Key)) or 1) / have, trail.Key .. " trail")
		end
	end
	elevate()
	return pick
end
-- True when buying this now would only hold up something far better.
function NAV.saves(kind, price)
	price = tonumber(price) or 0
	if STATE.spendFirst ~= "Strength first" then
		return false
	end
	local goal = NAV.saveGoal()
	if not goal or price <= goal.price * 0.15 or cash() - price >= goal.price then
		return false
	end
	if kind == "slot" then
		local level = table.find(GameConfig.IncubatorUpgradePrices, price)
		if not level then
			-- A whole new incubator.
			return price > goal.price * 0.5
		end
		-- XP it adds in a minute, next to one fruit from your zone.
		local xp = GameConfig.IncubatorXP
		return ((xp[level + 1] or 0) - (xp[level] or 0)) * 60 < NAV.zoneFruitXP() * 0.05
	end
	-- Pen spots are worth what the pets waiting in your bag would earn.
	local waiting, total = {}, 0
	for _, tool in ipairs(NAV.bagTools("PetId")) do
		table.insert(waiting, tonumber(tool:GetAttribute("PetIncome")) or 0)
	end
	for _, pet in ipairs(jsonList("PenPets")) do
		total += tonumber(pet.Income) or 0
	end
	table.sort(waiting, function(a, b)
		return a > b
	end)
	local adds = 0
	for at = 1, tonumber(GameConfig.PenUpgradePets) or 1 do
		adds += waiting[at] or 0
	end
	return adds < total * 0.05
end

local function refreshBoard()
	-- From your own stats: the signs are not loaded while you are in the forest.
	local level, _, after = NAV.trainNext()
	local fine, goal = pcall(NAV.saveGoal)
	elevate()
	STATE.saveText = nil
	if on("autoUpgrade") and STATE.spendFirst == "Strength first" and fine and goal then
		local left = (goal.price - cash()) / math.max(tonumber(LocalPlayer:GetAttribute("IncomePerSecond")) or 0, 1)
		STATE.saveText = string.format("Saving for %s, %s%s", goal.name, money(goal.price), left <= 0 and "" or left < 5940 and string.format("  ·  about %d min", math.ceil(left / 60)) or left < 3600 * 100 and string.format("  ·  about %d hours", math.floor(left / 3600 + 0.5)) or "")
	end
	local zone = bestZoneIndex()
	local def = type(Trees.Zones) == "table" and Trees.Zones[zone]
	STATE.board = {
		cash = money(cash()),
		income = money(LocalPlayer:GetAttribute("IncomePerSecond")),
		force = (string.gsub(money(force()), "%$", "")),
		zone = def and def.Name or ("Zone " .. tostring(zone)),
		fruit = def and def.Fruit or "",
		training = tostring(level),
		trainPrice = after and money(after.Price) or "maxed",
		points = tostring(math.floor(tonumber(LocalPlayer:GetAttribute("TimePoints")) or 0)),
		detail = STATE.detail ~= "" and STATE.detail or "Running",
	}
end

local questAt = {}
local function stepQuests()
	local raw = LocalPlayer:GetAttribute("Quests")
	if type(raw) ~= "string" or raw == "" then
		return
	end
	local ok, list = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	if not ok or type(list) ~= "table" then
		return
	end
	-- "done" means finished and waiting to be claimed. Claimed quests leave
	-- the list.
	for _, quest in ipairs(list) do
		if type(quest) == "table" and quest.id ~= nil and (quest.done == true or (tonumber(quest.p) or 0) >= (tonumber(quest.g) or 1)) and os.clock() - (questAt[quest.id] or -60) > 60 then
			questAt[quest.id] = os.clock()
			fire("ClaimQuest", quest.id)
			STATE.detail = "Claimed quest " .. tostring(quest.id)
			return
		end
	end
end

local runtime = { connections = {}, cleanups = {} }
do
	local function noteCarried()
		local uid = LocalPlayer:GetAttribute("CarriedUid")
		if uid ~= nil then
			NAV.uids[uid] = true
		end
	end
	noteCarried()
	table.insert(runtime.connections, LocalPlayer:GetAttributeChangedSignal("CarriedUid"):Connect(noteCarried))
end
local function hubCleanup(fn)
	table.insert(runtime.cleanups, fn)
end
local function shutdown()
	if genv.ZinoosEggGen == token then
		genv.ZinoosEggGen = token + 1
	end
	STATE.status = "Stopped"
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
genv.ZinoosEggStop = shutdown

local function noteActivity(text)
	text = tostring(text or "")
	if text == "" then
		return
	end
	local list = STATE.activity
	if list[#list] == text then
		return
	end
	table.insert(list, text)
	while #list > 8 do
		table.remove(list, 1)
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
STATE.say = notify

-- The index pays out per finished page (every pet of a rarity or zone), not per
-- pet. A page gives cash and most give a base skin with faster hatching.
function PICKS.indexPages()
	local pages = {}
	for _, tier in ipairs(GameConfig.Tiers or {}) do
		table.insert(pages, { key = tier, name = tier, skin = tier, pets = GameConfig.PetPools[tier] or {} })
	end
	pcall(function()
		local registry = require(ReplicatedStorage.EggGame.PetRegistry)
		for _, zone in pairs(registry.zones()) do
			table.insert(pages, { key = registry.indexKey(zone), name = Trees.Zones[zone] and Trees.Zones[zone].Name or "Zone " .. tostring(zone), pets = registry.zonePets(zone) })
		end
		local titans = {}
		for _, titan in pairs(registry.Titans or {}) do
			table.insert(titans, titan.Species)
		end
		table.insert(pages, { key = "Titans", name = "Titans", skin = "Titan", pets = titans })
	end)
	elevate()
	local function set(name)
		local list = {}
		for _, id in ipairs(jsonList(name)) do
			list[tostring(id)] = true
		end
		return list
	end
	local found, claimed, skins = set("IndexFound"), set("IndexClaimed"), set("BaseSkinsUnlocked")
	local bonus = GameConfig.BaseSkins and GameConfig.BaseSkins.HatchBonus or {}
	for _, page in ipairs(pages) do
		page.have, page.missing = 0, {}
		for _, pet in ipairs(page.pets) do
			if found[pet] then
				page.have += 1
			else
				table.insert(page.missing, pet)
			end
		end
		page.full = #page.pets > 0 and #page.missing == 0
		page.bonus = page.skin and tonumber(bonus[page.skin]) or 0
		page.owned = page.bonus > 0 and skins[page.skin] == true
		page.done = page.key == "Titans" and (claimed.Titans == true or page.owned) or claimed[page.key] == true and (page.owned or page.bonus == 0)
	end
	return pages, bonus, skins
end
local indexAt = {}
local function stepIndex()
	if LocalPlayer:GetAttribute("TutorialStep") ~= nil then
		return
	end
	for _, page in ipairs((PICKS.indexPages())) do
		if page.full and not page.done and os.clock() - (indexAt[page.key] or -300) > 300 then
			indexAt[page.key] = os.clock()
			fire("ClaimIndex", page.key)
			task.wait(1.5)
			for _, id in ipairs(jsonList("IndexClaimed")) do
				if id == page.key then
					notify("Index reward claimed", page.name .. " page finished" .. (page.bonus > 0 and string.format(", base skin with +%d%% hatch speed", math.floor(page.bonus * 100 + 0.5)) or ""))
				end
			end
			return
		end
	end
end
local skinAt = -60
local function stepSkin()
	if os.clock() - skinAt < 60 or LocalPlayer:GetAttribute("TutorialStep") ~= nil then
		return
	end
	skinAt = os.clock()
	local _, bonus, skins = PICKS.indexPages()
	local worn = tostring(LocalPlayer:GetAttribute("BaseSkin") or "")
	local best, top = nil, tonumber(bonus[worn]) or 0
	for key in pairs(skins) do
		if (tonumber(bonus[key]) or 0) > top then
			best, top = key, tonumber(bonus[key])
		end
	end
	if best then
		fire("BaseSkin", "Wear", best)
		noteActivity("Put on the " .. best .. " base skin")
	end
end
local lastGift = -1800
local lastOffline = -900
local function stepRewards()
	if LocalPlayer:GetAttribute("FreeGiftClaimed") ~= true and os.clock() - lastGift > 1800 then
		lastGift = os.clock()
		fire("FreeGift", "claim")
		noteActivity("Claiming the free gift")
	end
	if os.clock() - lastOffline > 900 then
		lastOffline = os.clock()
		fire("OfflineEarnings", "claim")
	end
end

function STATE.redeemCode(text)
	text = type(text) == "string" and (string.gsub(string.gsub(text, "^%s+", ""), "%s+$", "")) or ""
	if text == "" then
		return "Type a code first"
	end
	local result, extra = invoke("Code", text)
	if result == "Done" then
		return "Redeemed"
	elseif result == "Used" then
		return "You already used that one"
	elseif result == "Wrong" then
		return "Wrong or ended code"
	end
	return "Not accepted. Wait a moment and try again"
end

-- Known codes, each worth a boost. Used or ended ones just say so.
local CODES = { "CHOCOTRADE", "200FRUITS", "METEOR", "SANTA", "BOB" }
function STATE.redeemAll()
	local worked = 0
	for _, code in ipairs(CODES) do
		if STATE.redeemCode(code) == "Redeemed" then
			worked += 1
		end
		pause(1.5, 2.2)
	end
	return worked > 0 and string.format("%d of %d codes worked", worked, #CODES) or "All of them are already used or ended"
end

-- One code at a time, while you train, and never on top of a running boost.
NAV.codeAt, NAV.codeWait = 1, os.clock() + 20
function NAV.stepCode()
	local code = CODES[NAV.codeAt]
	if not code or os.clock() < NAV.codeWait or LocalPlayer:GetAttribute("Training") ~= true or LocalPlayer:GetAttribute("TutorialStep") ~= nil then
		return
	end
	if NAV.trainBoost() > 1 then
		return
	end
	NAV.codeWait = os.clock() + dice:NextNumber(6, 12)
	local said = STATE.redeemCode(code)
	NAV.codeSaid = NAV.codeSaid or {}
	NAV.codeSaid[code] = said
	if string.find(said, "Not accepted", 1, true) and (NAV.codeTries or 0) < 2 then
		NAV.codeTries = (NAV.codeTries or 0) + 1
		return
	end
	NAV.codeTries = 0
	NAV.codeAt += 1
	if said == "Redeemed" then
		noteActivity("Redeemed the code " .. code)
	end
end
task.spawn(function()
	while running() do
		task.wait(2)
		if on("autoCodes") then
			pcall(NAV.stepCode)
			elevate()
		end
	end
end)

local function pulseAntiAfk()
	if not running() or not on("antiAfk") then
		return
	end
	pcall(function()
		local virtual = game:GetService("VirtualUser")
		virtual:CaptureController()
		virtual:ClickButton2(Vector2.new())
	end)
	pcall(function()
		-- Some games run their own AFK timer that only counts real input. F15 is
		-- on no normal keyboard, so nothing in a game reacts to it.
		local keys = game:GetService("VirtualInputManager")
		keys:SendKeyEvent(true, Enum.KeyCode.F15, false, game)
		keys:SendKeyEvent(false, Enum.KeyCode.F15, false, game)
	end)
end

table.insert(runtime.connections, LocalPlayer.Idled:Connect(function()
	pulseAntiAfk()
end))

task.spawn(function()
	while running() do
		task.wait(120)
		pulseAntiAfk()
	end
end)

local function publicServers()
	local ok, body = pcall(function()
		return game:HttpGet("https://games.roblox.com/v1/games/" .. tostring(game.PlaceId) .. "/servers/Public?sortOrder=Asc&limit=100")
	end)
	local decoded = ok and select(2, pcall(HttpService.JSONDecode, HttpService, body))
	local list = {}
	for _, server in ipairs(type(decoded) == "table" and decoded.data or {}) do
		if server.id ~= game.JobId and (tonumber(server.playing) or 0) < (tonumber(server.maxPlayers) or 0) then
			table.insert(list, server)
		end
	end
	return list
end

function STATE.rejoin()
	pcall(function()
		TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
	end)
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

-- Opens your own holiday gifts once their timer is up. Never the paid button.
local CollectionService = game:GetService("CollectionService")
local giftAt = {}
local function stepGifts()
	for _, gift in ipairs(CollectionService:GetTagged("PenGift")) do
		local id = gift:GetAttribute("GiftId")
		local prompt = gift:FindFirstChild("OpenPrompt", true)
		if type(id) == "string" and gift:GetAttribute("OwnerUserId") == LocalPlayer.UserId and gift:GetAttribute("OpenedAt") == nil and prompt and prompt.Enabled and os.clock() - (giftAt[id] or -60) > 60 then
			giftAt[id] = os.clock()
			fire("HolidayGifts", "Open", id)
			noteActivity("Opened a holiday gift")
			return
		end
	end
end

-- The free Moon Egg comes back every 12 hours. It only opens from close by, so
-- walk up to it first, and only say so once it really opened.
local moonAt = -600
local function stepMoonEgg()
	if os.clock() < moonAt or LocalPlayer:GetAttribute("TutorialStep") ~= nil then
		return false
	end
	for _, model in ipairs(CollectionService:GetTagged("MoonEgg")) do
		local ends = tonumber(model:GetAttribute("Ends"))
		if model:GetAttribute("Owner") == LocalPlayer.UserId and ends and ends <= Workspace:GetServerTimeNow() and model:GetAttribute("Opening") ~= true then
			moonAt = os.clock() + 120
			STATE.detail = "Walking to your free Moon Egg"
			local function opened()
				return model.Parent == nil or model:GetAttribute("Opening") == true or (tonumber(model:GetAttribute("Ends")) or 0) > ends
			end
			if walkTo(model:GetPivot().Position, dice:NextNumber(7, 9), 60, function()
				return on("autoDaily")
			end) then
				pause(0.4, 0.9)
				if not holdPrompt(model:FindFirstChild("OpenMoonEgg", true), opened) then
					fire("MoonEgg", "open")
					pause(1.5, 2)
				end
				if opened() then
					STATE.say("Moon Egg", "Opened your free Moon Egg")
				end
			end
			return true
		end
	end
	return false
end

-- Bubbles that pop up while you train multiply that hit. Only the free ones:
-- a paid bubble comes with an item name.
table.insert(runtime.connections, remotes:WaitForChild("TrainPop").OnClientEvent:Connect(function(kind, id, _, paid)
	if kind == "Show" and paid == nil and on("autoPops") and running() then
		task.delay(dice:NextNumber(0.6, 1.8), function()
			if running() and on("autoPops") then
				fire("TrainPop", id)
				STATE.pops = (STATE.pops or 0) + 1
			end
		end)
	end
end))

-- Events and extras ----------------------------------------------------------
-- Kept in one table: Luau allows 200 locals in a file and the hub is long.
local EXTRA = {}
do
	local TitanAttacks, GiantTree
	pcall(function()
		TitanAttacks = require(ReplicatedStorage.Shared.TitanAttacks)
	end)
	pcall(function()
		GiantTree = require(ReplicatedStorage.Shared.GiantTree)
	end)
	elevate()
	local waitUntil = {}
	local function resting(key)
		return os.clock() < (waitUntil[key] or 0)
	end
	local function rest(key, seconds)
		waitUntil[key] = os.clock() + seconds
	end
	local function serverNow()
		return Workspace:GetServerTimeNow()
	end
	local function lobbyPad(name)
		local shop = Workspace.Lobby:FindFirstChild(name)
		local pad = shop and shop:GetAttribute("Pad")
		return typeof(pad) == "Vector3" and pad or nil
	end
	local function swing()
		local axe = equipAxe()
		if axe and axe.Parent == LocalPlayer.Character then
			axe:Activate()
			task.wait(0.08)
			axe:Deactivate()
		end
		-- The game lets an axe hit every 0.35s, its own Auto Swing every 0.38s.
		pause(0.29, 0.37)
	end
	-- Titan: walk up, swing, and step out of the marked circles.
	function EXTRA.titanStage()
		local egg = ReplicatedStorage:FindFirstChild("GiantEgg")
		if not egg or not TitanAttacks then
			return ""
		end
		local ok, stage = pcall(TitanAttacks.stageOf, egg, serverNow())
		elevate()
		return ok and tostring(stage) or "", egg
	end
	-- Everything about to land, as circles to stay out of.
	local function titanDanger(attack)
		local circles = {}
		for _, list in ipairs({ { attack and attack.slams, "at", 14 }, { attack and attack.boulders, "landAt", 7 } }) do
			for _, hit in ipairs(type(list[1]) == "table" and list[1] or {}) do
				local left = (tonumber(hit[list[2]]) or 0) - serverNow()
				if left > -0.15 and left < 2.5 and tonumber(hit.x) and tonumber(hit.z) then
					table.insert(circles, { at = Vector3.new(hit.x, 0, hit.z), radius = list[3] + 2.5 })
				end
			end
		end
		return circles
	end
	local function clearOf(circles, point)
		for _, circle in ipairs(circles) do
			if flat(point, circle.at) < circle.radius then
				return false
			end
		end
		return true
	end
	-- The nearest safe spot, close enough to keep hitting if there is one.
	local function titanSpot(circles, position)
		local centre = TitanAttacks.SPOT
		for _, distance in ipairs({ 20, 30, 38 }) do
			local best, gap
			for step = 0, 35 do
				local angle = math.rad(step * 10)
				local point = centre + Vector3.new(math.cos(angle), 0, math.sin(angle)) * distance
				local away = flat(point, position)
				if clearOf(circles, point) and (not gap or away < gap) then
					best, gap = point, away
				end
			end
			if best then
				return best
			end
		end
		return position
	end
	local function titanWave(attack, position)
		for index in ipairs(attack and type(attack.quakes) == "table" and attack.quakes or {}) do
			local at = TitanAttacks.ringReaches(attack, index, flat(position, TitanAttacks.SPOT))
			local left = at and at - serverNow()
			if left and left > 0 and left < 0.22 then
				return true
			end
		end
		return false
	end
	function EXTRA.stepTitan()
		local stage, egg = EXTRA.titanStage()
		if stage ~= "Film" and stage ~= "Fight" and stage ~= "Kneel" then
			return false
		end
		local spot = TitanAttacks.SPOT
		STATE.detail = "Walking to the Titan"
		if not walkTo(spot, 21, 60, function()
			return on("autoTitan")
		end) then
			return true
		end
		local started, nextSwing = os.clock(), 0
		while running() and on("autoTitan") and os.clock() - started < 45 do
			stage = EXTRA.titanStage()
			local root, humanoid = rootPart(), humanoidOf()
			if not root or not humanoid or (stage ~= "Film" and stage ~= "Fight" and stage ~= "Kneel") then
				break
			end
			local gap = flat(root.Position, spot)
			if gap > 48 then
				break
			end
			local attack = TitanAttacks.decode(egg:GetAttribute("TitanAttack"))
			local circles = titanDanger(attack)
			if titanWave(attack, root.Position) and humanoid.FloorMaterial ~= Enum.Material.Air then
				humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
				STATE.jumps = (STATE.jumps or 0) + 1
			end
			if gap > 22 or not clearOf(circles, root.Position) then
				humanoid:MoveTo(titanSpot(circles, root.Position))
			end
			STATE.detail = stage == "Film" and "Waiting for the Titan fight" or "Hitting the Titan"
			if stage ~= "Film" and gap <= 24 and os.clock() >= nextSwing then
				local axe = equipAxe()
				if axe and axe.Parent == LocalPlayer.Character then
					axe:Activate()
					task.delay(0.08, axe.Deactivate, axe)
				end
				nextSwing = os.clock() + dice:NextNumber(0.42, 0.6)
			end
			task.wait(0.05)
		end
		return true
	end

	-- Giant Tree in the lobby: chop it, then stay for what it drops.
	function EXTRA.treeStage()
		local folder = GiantTree and ReplicatedStorage:FindFirstChild(GiantTree.FolderName)
		local starts = folder and folder:GetAttribute("StartAt")
		if type(starts) ~= "number" then
			return ""
		end
		local now = serverNow()
		local function past(name)
			local at = folder:GetAttribute(name)
			return type(at) == "number" and at <= now and now - at
		end
		if past("AbortAt") then
			return ""
		end
		local fell = past("FallAt")
		if fell then
			return fell < 45 and "Drops" or ""
		end
		if past("PausedAt") then
			return "Wait"
		end
		return now >= starts and "Chop" or starts - now < 30 and "Wait" or ""
	end
	function EXTRA.stepGiantTree()
		local stage = EXTRA.treeStage()
		if stage == "" then
			return false
		end
		STATE.detail = "Walking to the Giant Tree"
		local reach = GiantTree.TrunkRadius + dice:NextNumber(6, 9)
		if not walkTo(GiantTree.Center, reach, 60, function()
			return on("autoGiantTree")
		end) then
			return true
		end
		local started = os.clock()
		while running() and on("autoGiantTree") and os.clock() - started < 45 do
			stage = EXTRA.treeStage()
			local root = rootPart()
			if stage == "" or not root or flat(root.Position, GiantTree.Center) > 34 then
				break
			end
			if stage == "Chop" then
				STATE.detail = string.format("Chopping the Giant Tree (%s chops)", tostring(LocalPlayer:GetAttribute("TreeChops") or 0))
				swing()
			else
				STATE.detail = stage == "Drops" and "Picking up what the Giant Tree dropped" or "Waiting for the Giant Tree"
				task.wait(0.5)
			end
		end
		return true
	end
	local treeRemote = remotes:FindFirstChild("GiantTree")
	if treeRemote and treeRemote:IsA("RemoteEvent") then
		table.insert(runtime.connections, treeRemote.OnClientEvent:Connect(function(kind)
			if kind ~= "Present" or not running() or not on("autoGiantTree") then
				return
			end
			task.spawn(function()
				-- The game shows a card with a Claim button once the tree is down.
				local gui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
				local shown = gui and gui:WaitForChild("TreePresentCard", 60)
				pause(2.5, 4)
				-- The same thing its button sends. Not claimed twice if you were faster.
				if shown and shown.Parent then
					fire("GiantTree", "ClaimPresent")
					pcall(shown.Destroy, shown)
				end
				noteActivity("Claimed the Giant Tree present")
			end)
		end))
	end

	-- Christmas trees and lost gifts, on the hour while the event is on.
	local giftTries = setmetatable({}, { __mode = "k" })
	local function lostGift()
		local folder = Workspace:FindFirstChild("MyHolidayGifts")
		local root = rootPart()
		local best, gap
		for _, gift in ipairs(folder and folder:GetChildren() or {}) do
			local prompt = gift:FindFirstChild("Carry", true)
			if gift:IsA("Model") and prompt and (giftTries[gift] or 0) < 3 then
				local spot = gift:GetPivot().Position
				local away = flat(root.Position, spot)
				if not (curtainShut() and inForest(spot)) and (not gap or away < gap) then
					best, gap = gift, away
				end
			end
		end
		return best
	end
	local function holidayTree()
		local root = rootPart()
		local best, gap
		for _, tree in ipairs(CollectionService:GetTagged("HolidayTree")) do
			if tree:IsA("Model") and tree:IsDescendantOf(Workspace) and tree:GetAttribute("FellAt") == nil then
				local spot = tree:GetPivot().Position
				local away = flat(root.Position, spot)
				if not (curtainShut() and inForest(spot)) and (not gap or away < gap) then
					best, gap = tree, away
				end
			end
		end
		return best
	end
	local function penGifts()
		local count = 0
		for _, gift in ipairs(CollectionService:GetTagged("PenGift")) do
			if gift:GetAttribute("OwnerUserId") == LocalPlayer.UserId then
				count += 1
			end
		end
		return count
	end
	local function wanted()
		return on("autoHoliday")
	end
	function EXTRA.stepHoliday()
		if LocalPlayer:GetAttribute("TutorialStep") ~= nil then
			return false
		end
		if LocalPlayer:GetAttribute("CarriedGift") ~= nil then
			-- It goes in your bag as soon as you are out of the forest.
			STATE.detail = "Carrying a gift out of the trees"
			walkIntoPen(wanted)
			return true
		end
		if findTool("HolidayGiftId") and penGifts() < 6 and not resting("placeGift") then
			STATE.detail = "Putting a gift in the pen"
			if walkIntoPen(wanted) then
				local tool = takeOut("HolidayGiftId")
				if tool then
					pause(0.2, 0.5)
					tool:Activate()
					pause(1, 1.5)
					if tool.Parent == LocalPlayer.Character then
						rest("placeGift", 20)
					end
				end
			end
			return true
		end
		local gift = lostGift()
		if gift then
			STATE.detail = "Walking to a lost gift"
			-- Counts as a try either way, so one it cannot reach is left alone.
			giftTries[gift] = (giftTries[gift] or 0) + 1
			if walkTo(gift:GetPivot().Position, dice:NextNumber(4, 6), 40, function()
				return on("autoHoliday") and gift.Parent ~= nil
			end) then
				pause(0.15, 0.4)
				holdPrompt(gift:FindFirstChild("Carry", true))
				pause(0.5, 0.9)
			end
			return true
		end
		local tree = not resting("holidayTree") and holidayTree()
		if tree then
			local function up()
				return on("autoHoliday") and tree.Parent ~= nil and tree:GetAttribute("FellAt") == nil
			end
			STATE.detail = "Walking to a Christmas tree"
			if walkTo(tree:GetPivot().Position, (tonumber(tree:GetAttribute("Radius")) or 3) + dice:NextNumber(4, 6), 40, up) then
				STATE.detail = "Chopping a Christmas tree"
				local started = os.clock()
				while running() and up() and LocalPlayer:GetAttribute("CarriedGift") == nil and os.clock() - started < 60 do
					swing()
				end
			end
			if up() then
				-- Out of reach or not falling: get on with something else.
				rest("holidayTree", 60)
			end
			return true
		end
		return false
	end

	-- The wheel only answers when you stand near it.
	function EXTRA.stepWheel()
		local spins = tonumber(LocalPlayer:GetAttribute("HolidaySpins")) or 0
		local pad = lobbyPad("HolidaySpin")
		if spins < 1 or not pad or resting("wheel") then
			return false
		end
		STATE.detail = "Walking to the Lucky Wheel"
		if not walkTo(pad, 8, 60, function()
			return on("autoSpin")
		end) then
			rest("wheel", 30)
			return true
		end
		for _ = 1, math.min(spins, 20) do
			pause(0.5, 1.1)
			if not running() or not on("autoSpin") then
				break
			end
			local result = invoke("HolidaySpin", "spin", 1)
			if type(result) ~= "table" or not result.ok then
				STATE.wheelSaid = type(result) == "table" and tostring(result.why) or "nothing"
				rest("wheel", 120)
				break
			end
			STATE.spun = (STATE.spun or 0) + 1
			noteActivity("Used a free wheel spin")
			pause(4, 5)
		end
		return true
	end

	-- The goblin works on a key for 12 hours. Only ever gives a key you have or
	-- collects when he is done: the button in between costs Robux.
	function EXTRA.stepGoblin()
		local goblin = Workspace.Lobby:FindFirstChild("HolidayGoblin")
		local ready = LocalPlayer:GetAttribute("GoblinReadyAt")
		local action
		if type(ready) == "number" then
			action = ready + 2 <= serverNow() and "Collect" or nil
		elseif (tonumber(LocalPlayer:GetAttribute("HolidayKeys")) or 0) > 0 or findTool("HolidayKey") then
			action = "Give"
		end
		if not goblin or not action or resting("goblin") then
			return false
		end
		rest("goblin", 60)
		STATE.detail = "Walking to the goblin"
		local prompt = goblin:FindFirstChild("GoblinPrompt", true)
		local at = prompt and prompt.Parent
		local spot = at and (at:IsA("Attachment") and at.WorldPosition or at:IsA("BasePart") and at.Position) or goblin:GetPivot().Position
		if walkTo(spot, 8, 60, function()
			return on("autoGoblin")
		end) then
			pause(0.6, 1)
			fire("HolidayGoblin", action)
			noteActivity(action == "Give" and "Gave the goblin a key" or "Collected from the goblin")
			pause(1, 2)
		end
		return true
	end

	-- Christmas Shop: chocolate only. The Robux pet there is never touched.
	EXTRA.SHOP = {
		{ Kind = "Axe", Key = "Christmas", Name = "Candy Cane Axe" },
		{ Kind = "Mount", Key = "ChristmasReindeer", Name = "Christmas Reindeer" },
		{ Kind = "BaseSkin", Key = "Christmas", Name = "Christmas Base" },
	}
	function EXTRA.stepChristmasShop()
		local rules = GameConfig.Christmas
		local chocolate = tonumber(LocalPlayer:GetAttribute("Chocolate")) or 0
		local pad = lobbyPad("ChristmasShop")
		local cheapest = math.huge
		local prices = {}
		for _, item in ipairs(type(rules) == "table" and rules.Shop or {}) do
			prices[item.Kind .. ":" .. item.Key] = tonumber(item.Price)
			cheapest = math.min(cheapest, tonumber(item.Price) or math.huge)
		end
		if not pad or chocolate < cheapest or resting("christmasShop") then
			return false
		end
		rest("christmasShop", 120)
		local state = invoke("ChristmasShop", "state")
		if type(state) ~= "table" or state.Active ~= true or type(state.Owned) ~= "table" then
			return false
		end
		local order = {}
		for _, item in ipairs(EXTRA.SHOP) do
			table.insert(order, item.Name == STATE.shopFirst and 1 or #order + 1, item)
		end
		for _, item in ipairs(order) do
			local key = item.Kind .. ":" .. item.Key
			if prices[key] and not state.Owned[key] then
				if chocolate < prices[key] then
					-- Save up for this one before anything after it.
					return false
				end
				STATE.detail = "Walking to the Christmas Shop"
				if walkTo(pad, 8, 60, function()
					return on("autoChristmasShop")
				end) then
					pause(0.5, 1)
					local result = invoke("ChristmasShop", "buy", item.Kind, item.Key)
					if type(result) == "table" and result.Ok then
						STATE.say("Christmas Shop", "Bought the " .. item.Name)
						pause(0.8, 1.4)
						local axe = GameConfig.Axes.List[tonumber(LocalPlayer:GetAttribute("AxeLevel")) or 0]
						local special = GameConfig.Axes.Special and GameConfig.Axes.Special[item.Key]
						if item.Kind == "Axe" and special and special.Bonus > (axe and axe.Bonus or 1) then
							invoke("AxeShop", "EquipSpecial", item.Key)
						end
					end
				end
				return true
			end
		end
		return false
	end

	-- Primal Egg: one fruit for each of the 17 mutations, plus time points.
	-- Returns which fruit fills which slot, always using the weakest that fits.
	local Registry
	pcall(function()
		Registry = require(ReplicatedStorage.EggGame.PetRegistry)
	end)
	elevate()
	local function bagTools(attribute)
		local list = {}
		for _, place in ipairs({ LocalPlayer:FindFirstChildOfClass("Backpack"), LocalPlayer.Character }) do
			for _, tool in ipairs(place:GetChildren()) do
				if tool:IsA("Tool") and tool:GetAttribute(attribute) ~= nil then
					table.insert(list, tool)
				end
			end
		end
		return list
	end
	NAV.bagTools = bagTools
	function EXTRA.primalFruit(tools)
		local slots = Registry and Registry.PrimalEgg and Registry.PrimalEgg.Mutations or {}
		local options = {}
		for _, tool in ipairs(tools or bagTools("Fruit")) do
			if tool:GetAttribute("Secured") == true and tool:GetAttribute("Locked") ~= true and tool:GetAttribute("GiantEggId") == nil and tool:GetAttribute("Fruit") ~= "Chestnut" then
				local ok, parts = pcall(GameConfig.mutationParts, tool:GetAttribute("Mutation"))
				local has = {}
				for _, part in pairs(ok and type(parts) == "table" and parts or {}) do
					has[part] = true
				end
				if not has.Glitched then
					table.insert(options, { tool = tool, has = has, xp = tonumber(tool:GetAttribute("XP")) or 0 })
				end
			end
		end
		elevate()
		table.sort(options, function(a, b)
			return a.xp < b.xp
		end)
		local owner, filled = {}, {}
		local function fill(slot, tried)
			for _, option in ipairs(options) do
				if option.has[slot] and not tried[option] then
					tried[option] = true
					if not owner[option] or fill(owner[option], tried) then
						owner[option] = slot
						filled[slot] = option.tool
						return true
					end
				end
			end
			return false
		end
		local count = 0
		for _, slot in ipairs(slots) do
			if fill(slot, {}) then
				count += 1
			end
		end
		return filled, count, #slots
	end
	function EXTRA.fruitRoom()
		local ok, max = pcall(GameConfig.inventoryMax, LocalPlayer, "Fruits")
		elevate()
		return ok and tonumber(max) or type(GameConfig.InventoryMax) == "table" and tonumber(GameConfig.InventoryMax.Fruits) or 200
	end
	-- A bag full of fruit the hub may not feed: chopping more would waste it.
	function NAV.bagStuck()
		if #bagTools("Fruit") < EXTRA.fruitRoom() - 1 or on("autoFeed") and STATE.spareFruit() then
			return false
		end
		if not NAV.saidFull then
			NAV.saidFull = true
			STATE.say("Your fruit bag is full", on("autoFeed") and "Everything in it is locked or kept, so chopping waits" or "Auto Feed is off, so chopping waits")
		end
		return true
	end
	-- Fruit to feed: anything not locked, kept, or saved for the Primal Egg.
	function EXTRA.spareFruit()
		local tools, saved, locked = {}, {}, 0
		for _, tool in ipairs(bagTools("Fruit")) do
			if tool:GetAttribute("Locked") == true then
				locked += 1
			else
				table.insert(PICKS.keeps(tool) and saved or tools, tool)
			end
		end
		STATE.keptFruit = #saved + locked
		-- A full bag cannot take the next fruit: feed the weakest one you keep.
		if #tools == 0 and #saved > 0 then
			if #saved + locked >= EXTRA.fruitRoom() - 2 then
				table.sort(saved, function(a, b)
					return (tonumber(a:GetAttribute("XP")) or 0) < (tonumber(b:GetAttribute("XP")) or 0)
				end)
				return saved[1]
			end
			return nil
		end
		if not (on("autoPrimal") and Registry and Registry.PrimalEgg) then
			return tools[1]
		end
		local kept = {}
		local filled = EXTRA.primalFruit(tools)
		for _, tool in pairs(filled) do
			kept[tool] = true
		end
		for _, tool in ipairs(tools) do
			if not kept[tool] then
				return tool
			end
		end
		return nil
	end
	-- The mutations the Primal Egg still needs and no fruit in your bag has.
	function STATE.primalMissing()
		local missing = {}
		local filled = EXTRA.primalFruit()
		for _, slot in ipairs(Registry and Registry.PrimalEgg and Registry.PrimalEgg.Mutations or {}) do
			if not filled[slot] then
				missing[slot] = true
			end
		end
		return missing
	end
	function EXTRA.stepPrimal()
		local pad = lobbyPad("PrimalAltar")
		local egg = Registry and Registry.PrimalEgg
		if not pad or not egg or resting("primal") then
			return false
		end
		rest("primal", 30)
		local filled, count, need = EXTRA.primalFruit()
		STATE.primal = string.format("%d of %d mutations, %s of %s time points", count, need, tostring(LocalPlayer:GetAttribute("TimePoints") or 0), tostring(egg.Points))
		if need == 0 or count < need or (tonumber(LocalPlayer:GetAttribute("TimePoints")) or 0) < egg.Points then
			return false
		end
		STATE.detail = "Walking to the Primal Altar"
		if walkTo(pad, 8, 90, function()
			return on("autoPrimal")
		end) then
			pause(0.8, 1.5)
			local result = invoke("PrimalAltar", "craft", filled)
			if type(result) == "table" and result.ok then
				STATE.say("Primal Egg", "Made one and put it in your bag")
			else
				STATE.say("Primal Altar said no", type(result) == "table" and tostring(result.why) or "Trying again later")
				rest("primal", 300)
			end
		end
		return true
	end

	-- Mutation garden: plants a plain fruit and takes it out once it has rolled
	-- a mutation that is good enough.
	EXTRA.GARDEN = { "Any mutation" }
	local gardenGoal = { ["Any mutation"] = 1.01, ["Never, I take it out"] = math.huge }
	EXTRA.odds = {}
	for _, mutation in ipairs(GameConfig.Mutations or {}) do
		local chance, worth = tonumber(mutation.Chance) or 0, tonumber(mutation.XPMultiplier) or 1
		if chance > 0 and worth > 1 and not mutation.Secret and not mutation.Limited then
			local name = mutation.Name .. " or better"
			gardenGoal[name] = worth
			table.insert(EXTRA.GARDEN, name)
			local odds = math.floor(1 / chance + 0.5)
			table.insert(EXTRA.odds, string.format("%s 1 in %s (x%g)", mutation.Name, string.reverse((string.gsub(string.gsub(string.reverse(tostring(odds)), "(%d%d%d)", "%1,"), ",$", ""))), worth))
		end
	end
	table.insert(EXTRA.GARDEN, "Never, I take it out")

	-- What the menu says about your eggs, the garden and the zone.
	local function short(value)
		local ok, text = pcall(GameConfig.formatNumber, value)
		elevate()
		return ok and tostring(text) or tostring(math.floor(value))
	end
	local function pretty(mutation, giant)
		local parts = {}
		if mutation and mutation ~= "Normal" and mutation ~= "" then
			table.insert(parts, (string.gsub(tostring(mutation), "%+", " + ")))
		end
		if (tonumber(giant) or 0) > 0 then
			table.insert(parts, tostring(giant) .. "% giant")
		end
		return #parts > 0 and " (" .. table.concat(parts, ", ") .. ")" or ""
	end
	EXTRA.short, EXTRA.pretty = short, pretty
	function EXTRA.describe()
		local lines = {}
		local list = incubators()
		local target = NAV.feedTarget(list)
		for _, item in ipairs(list) do
			local ok, egg = pcall(GameConfig.egg, item:GetAttribute("EggTier"))
			elevate()
			local xp, goal = tonumber(item:GetAttribute("EggXP")) or 0, ok and type(egg) == "table" and tonumber(egg.XP)
			if item == target then
				STATE.cardText = string.format("%s %s%s", ok and type(egg) == "table" and tostring(egg.Name) or "Egg", goal and math.floor(xp / goal * 100) .. "%" or "max", "  ·  fed " .. (STATE.fed or 0))
			end
			table.insert(lines, string.format("%s: %s%s\n%s%s", (string.gsub(item.Name, "Incubator", "Incubator ")), ok and type(egg) == "table" and tostring(egg.Name) or "Egg", pretty(item:GetAttribute("EggMutation"), item:GetAttribute("EggGiant")), goal and string.format("%s / %s XP to the next egg", short(xp), short(goal)) or "Highest egg there is", item == target and (on("autoFeed") and "  ·  gets the next fruit" or "  ·  Auto Feed is off") or ""))
			if on("autoTake") and PICKS.egg(eggIndex(item), item:GetAttribute("EggMutation"), item:GetAttribute("EggGiant")) == false then
				lines[#lines] ..= "  ·  stays in for now"
			end
		end
		if (STATE.keptFruit or 0) > 0 then
			table.insert(lines, string.format("Fruit kept or locked in your bag: %d", STATE.keptFruit))
		end
		if #lines > 0 then
			STATE.eggText = table.concat(lines, "\n")
		end
		local plot = myPlot()
		local garden = plot and plot:FindFirstChild("Garden", true)
		if LocalPlayer:GetAttribute("GardenUnlocked") ~= true then
			STATE.gardenText = "Not unlocked yet. It costs 50 time points."
		elseif garden and garden:GetAttribute("Shown") ~= nil then
			local shown = string.split(tostring(garden:GetAttribute("Shown")), "|")
			local luck, speed = garden:FindFirstChild("SignLuck"), garden:FindFirstChild("SignSpeed")
			local every, times = tonumber(speed and speed:GetAttribute("Now")) or 300, tonumber(luck and luck:GetAttribute("Now")) or 1
			local left = (tonumber(garden:GetAttribute("NextRoll")) or 0) - Workspace:GetServerTimeNow()
			local what = "Empty. It plants your best plain fruit next."
			if (shown[1] or "") ~= "" then
				local ok, worth = pcall(GameConfig.fruitXPMultiplier, shown[2])
				elevate()
				what = string.format("%s%s, worth x%g XP%s", shown[1], pretty(shown[2], shown[3]), ok and tonumber(worth) or 1, left > 0 and string.format("\nNext roll in %d:%02d", math.floor(left / 60), math.floor(left % 60)) or "")
			end
			STATE.gardenText = string.format("%s\nRolls every %g min  ·  Luck x%g", what, math.floor(every / 6 + 0.5) / 10, times)
		end
		-- Started pages that are not finished, closest first.
		local open, finished = {}, 0
		for _, page in ipairs((PICKS.indexPages())) do
			if page.full then
				finished += 1
			elseif page.have > 0 then
				table.insert(open, page)
			end
		end
		table.sort(open, function(a, b)
			return #a.missing < #b.missing
		end)
		local indexLines = { string.format("Pages finished: %d", finished) }
		for at = 1, math.min(3, #open) do
			table.insert(indexLines, string.format("%s %d/%d, still needs %s", open[at].name, open[at].have, #open[at].pets, table.concat(open[at].missing, ", ")))
		end
		STATE.indexText = table.concat(indexLines, "\n")
		local index = NAV.chosenZone() or bestZoneIndex()
		local need = tonumber(Trees.recommendedForce(index)) or 0
		STATE.zoneText = string.format("%d. %s  ·  %s\nMade for %s strength, you have %s", index, tostring(Trees.Zones[index].Name), tostring(Trees.Zones[index].Fruit), short(need), short(force()))
	end
	function EXTRA.stepGardenFruit()
		if LocalPlayer:GetAttribute("GardenUnlocked") ~= true or resting("garden") then
			return false
		end
		local plot = myPlot()
		local garden = plot and plot:FindFirstChild("Garden", true)
		local prompt = garden and garden:FindFirstChild("GardenPrompt", true)
		if not prompt or not prompt:IsA("ProximityPrompt") then
			return false
		end
		local shown = string.split(tostring(garden:GetAttribute("Shown") or ""), "|")
		local tool
		if (shown[1] or "") ~= "" then
			local ok, worth = pcall(GameConfig.fruitXPMultiplier, shown[2])
			elevate()
			local goal = gardenGoal[STATE.gardenGoal] or 2
			-- A fruit that finishes a quest comes out early, unless you take it out yourself.
			local quest = goal ~= math.huge and PICKS.questFruit(shown[2], shown[3], shown[1])
			if not ok then
				return false
			end
			if (tonumber(worth) or 1) < goal and not quest then
				-- Fruit from a zone you left behind: even at its goal it is worth
				-- less than one plain fruit from your zone, so make room.
				local known, fruit = pcall(GameConfig.fruit, shown[1])
				elevate()
				local xp = known and type(fruit) == "table" and tonumber(fruit.XP)
				local waits = false
				for _, entry in ipairs(PICKS.fruitQuests()) do
					waits = waits or entry.Kind == "FedMutated"
				end
				if goal == math.huge or waits or not xp or xp * goal * (1 + (tonumber(shown[3]) or 0) / 100) >= NAV.zoneFruitXP() * 0.5 then
					return false
				end
			end
			STATE.detail = "Taking the " .. ((shown[2] or "Normal") == "Normal" and tostring(shown[1]) or tostring(shown[2]) .. " fruit") .. " out of the garden"
		else
			local least = NAV.zoneFruitXP() * 0.5
			for _, fruit in ipairs(bagTools("Fruit")) do
				if (tonumber(fruit:GetAttribute("XP")) or 0) >= least and not PICKS.questFruit(fruit:GetAttribute("Mutation"), fruit:GetAttribute("Giant"), fruit:GetAttribute("Fruit")) and (fruit:GetAttribute("Mutation") or "Normal") == "Normal" and fruit:GetAttribute("GiantEggId") == nil and fruit:GetAttribute("Fruit") ~= "Chestnut" and fruit:GetAttribute("Locked") ~= true and not PICKS.keeps(fruit) and (not tool or (tonumber(fruit:GetAttribute("XP")) or 0) > (tonumber(tool:GetAttribute("XP")) or 0)) then
					tool = fruit
				end
			end
			if not tool then
				return false
			end
			STATE.detail = "Planting a fruit in the garden"
		end
		local at = prompt.Parent
		local spot = at:IsA("Attachment") and at.WorldPosition or at:IsA("BasePart") and at.Position or garden:GetPivot().Position
		if walkTo(spot, 7, 60, function()
			return on("autoGarden")
		end) then
			local humanoid = humanoidOf()
			if tool and humanoid then
				humanoid:EquipTool(tool)
			else
				equipAxe()
			end
			pause(0.7, 1.1)
			local action = tool and "Plant" or "Take"
			if string.find(prompt.ActionText, action, 1, true) and holdPrompt(prompt) then
				noteActivity(tool and "Planted a fruit in the garden" or "Took the fruit out of the garden")
				pause(0.8, 1.3)
				rest("garden", 5)
				return true
			end
		end
		rest("garden", 60)
		return true
	end

	-- Selling: only plain pets in your bag that earn less than every pet you
	-- have out, up to the rarity you picked.
	EXTRA.SELL = { "Common", "Uncommon", "Rare", "Epic" }
	function EXTRA.weakPets()
		local out = jsonList("PenPets")
		local limit = tonumber(LocalPlayer:GetAttribute("PenLimit")) or math.huge
		if #out < limit then
			return {}
		end
		local lowest = math.huge
		for _, pet in ipairs(out) do
			lowest = math.min(lowest, tonumber(pet.Income) or 0)
		end
		local top = table.find(EXTRA.SELL, STATE.sellTier) or 1
		local ids = {}
		for _, tool in ipairs(bagTools("PetId")) do
			local tier = table.find(EXTRA.SELL, tool:GetAttribute("PetTier"))
			local income = tonumber(tool:GetAttribute("PetIncome"))
			local species = tool:GetAttribute("PetSpecies")
			local ok, special = pcall(function()
				return SharedConfig.isGiantEggPet(species) or Registry.isGen2(species) or Registry.isTitan(species)
			end)
			if ok and not special and tier and tier <= top and income and income < lowest and (tool:GetAttribute("PetMutation") or "Normal") == "Normal" and (tonumber(tool:GetAttribute("PetGiant")) or 0) == 0 and tool:GetAttribute("Locked") ~= true and tool:GetAttribute("Favorite") ~= true and type(tool:GetAttribute("PetId")) == "string" then
				table.insert(ids, tool:GetAttribute("PetId"))
			end
		end
		elevate()
		return ids
	end
	-- The quest that wants a pet sold holds up the bigger rewards behind it, so
	-- while the pen has room one plain pet that earns next to nothing goes.
	function EXTRA.questPet()
		local out = jsonList("PenPets")
		local total = tonumber(LocalPlayer:GetAttribute("IncomePerSecond")) or 0
		local top = table.find(EXTRA.SELL, STATE.sellTier) or 1
		local pick, least
		for _, pet in ipairs(#out >= 3 and out or {}) do
			local tier, income = table.find(EXTRA.SELL, pet.Tier), tonumber(pet.Income)
			local ok, special = pcall(function()
				return SharedConfig.isGiantEggPet(pet.Species) or Registry.isGen2(pet.Species) or Registry.isTitan(pet.Species)
			end)
			if ok and not special and tier and tier <= top and income and income <= total * 0.05 and (pet.Mutation or "Normal") == "Normal" and type(pet.Id) == "string" and (not least or income < least) then
				pick, least = pet, income
			end
		end
		elevate()
		return pick
	end
	local function sellQuest()
		for _, entry in ipairs(jsonList("Quests")) do
			if type(entry) == "table" and entry.id == "Sell" and entry.done ~= true then
				return true
			end
		end
		return false
	end
	local function sellFromPen(pad, pet)
		rest("sell", 300)
		STATE.detail = "Walking to sell a weak pet for your quest"
		if not walkTo(pad, 8, 60, function()
			return on("autoSell")
		end) then
			return
		end
		pause(0.5, 1)
		NAV.selling = os.clock() + 12
		-- Out of the pen a pet gets a new id, so look for the one that turned up.
		local before = {}
		for _, tool in ipairs(bagTools("PetId")) do
			before[tool:GetAttribute("PetId")] = true
		end
		fire("TakePet", pet.Id)
		local asked, held = os.clock(), nil
		while running() and not held and os.clock() - asked < 5 do
			task.wait(0.2)
			for _, tool in ipairs(bagTools("PetId")) do
				if not before[tool:GetAttribute("PetId")] and tool:GetAttribute("PetSpecies") == pet.Species and (tool:GetAttribute("PetMutation") or "Normal") == "Normal" then
					held = tool
				end
			end
		end
		pause(0.6, 1.1)
		if held and held:GetAttribute("Locked") ~= true and held:GetAttribute("Favorite") ~= true then
			fire("SellPets", { held:GetAttribute("PetId") })
			asked = os.clock()
			while running() and held.Parent and os.clock() - asked < 4 do
				task.wait(0.2)
			end
			if not held.Parent then
				noteActivity("Sold a weak pet for your quest")
			end
		end
		-- If it was not sold it goes back in the pen.
		NAV.selling = 0
	end
	function EXTRA.stepSell()
		local pad = lobbyPad("SellShop") or (GameConfig.SellShop and GameConfig.SellShop.Spot.Position)
		if not pad or resting("sell") or LocalPlayer:GetAttribute("TutorialStep") ~= nil then
			return false
		end
		local ids = EXTRA.weakPets()
		local quest = sellQuest()
		if quest and #ids == 0 then
			local pet = EXTRA.questPet()
			if pet then
				sellFromPen(pad, pet)
				return true
			end
		end
		-- Not worth the walk for one pet, unless a quest asks for it.
		if #ids < (quest and 1 or 5) then
			return false
		end
		rest("sell", 60)
		STATE.detail = "Walking to sell weak pets"
		if walkTo(pad, 8, 60, function()
			return on("autoSell")
		end) then
			pause(0.6, 1.1)
			ids = EXTRA.weakPets()
			if #ids > 0 then
				fire("SellPets", ids)
				noteActivity("Sold " .. #ids .. (#ids == 1 and " weak pet" or " weak pets"))
			end
		end
		return true
	end
end

STATE.spareFruit = EXTRA.spareFruit

-- AFK Black Screen + Potato Mode (shared Zinoos version).
-- Black screen: stops drawing the world (GPU rests, PC runs cool) and covers
-- the game with black and a live summary. It sits just under the hub menu, so
-- the menu still opens on top. Potato: lowest graphics, plain materials, no
-- decals, flat water, no shadows, fog, glow, particles or lights; all of it is
-- remembered and put back when turned off.
-- Its own function: these locals were pushing the script over the 200-local
-- limit, so some executors refused to run it at all.
function EXTRA.setupPerformance()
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
EXTRA.setupPerformance()

-- A small card at the top of the screen: what the hub does right now, the
-- health of the tree and how your egg is doing. Drag it where you like.
function EXTRA.applyCard()
	if EXTRA.card then
		pcall(EXTRA.card.Destroy, EXTRA.card)
		EXTRA.card = nil
	end
	if STATE.statusCard ~= true or not running() then
		return
	end
	local ok, parent = pcall(gethui)
	local gui = Instance.new("ScreenGui")
	gui.Name = "ZinoosStatusCard"
	gui.ResetOnSpawn = false
	local box = Instance.new("Frame")
	box.AnchorPoint = Vector2.new(0.5, 0)
	box.Position = EXTRA.cardSpot or UDim2.new(0.5, 0, 0, 46)
	box.Size = UDim2.fromOffset(250, 54)
	box.BackgroundColor3 = Color3.fromHex("#0d0b14")
	box.BackgroundTransparency = 0.12
	box.BorderSizePixel = 0
	box.Active = true
	box.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = box
	local edge = Instance.new("UIStroke")
	edge.Color = Color3.fromHex("#8268FF")
	edge.Thickness = 1.5
	edge.Parent = box
	pcall(function()
		local drag = Instance.new("UIDragDetector")
		drag.Parent = box
		drag.DragEnd:Connect(function()
			EXTRA.cardSpot = box.Position
		end)
	end)
	local function line(y, size, color, font)
		local text = Instance.new("TextLabel")
		text.BackgroundTransparency = 1
		text.Position = UDim2.fromOffset(12, y)
		text.Size = UDim2.new(1, -24, 0, 18)
		text.Font = font
		text.TextSize = size
		text.TextColor3 = color
		text.TextXAlignment = Enum.TextXAlignment.Left
		text.TextTruncate = Enum.TextTruncate.AtEnd
		text.Text = ""
		text.Parent = box
		return text
	end
	local top = line(8, 14, Color3.fromHex("#F5F7FB"), Enum.Font.GothamBold)
	local under = line(28, 12, Color3.fromHex("#b4a7ff"), Enum.Font.GothamMedium)
	gui.Parent = ok and parent or game:GetService("CoreGui")
	EXTRA.card = gui
	task.spawn(function()
		while EXTRA.card == gui and running() do
			pcall(function()
				gui.Enabled = not (STATE.recording and STATE.recording.hidden)
				top.Text = tostring(STATE.detail or "Running")
				local tree = STATE.tree
				if tree and tree.Parent then
					local mutation, giant = tree:GetAttribute("Mutation"), tree:GetAttribute("Giant")
					under.Text = string.format("Tree %s / %s%s", EXTRA.short(math.max(0, tonumber(tree:GetAttribute("Health")) or 0)), EXTRA.short(tonumber(tree:GetAttribute("MaxHealth")) or 0), EXTRA.pretty(mutation, giant))
				else
					under.Text = STATE.cardText or string.format("Fruit fed: %d", STATE.fed or 0)
				end
			end)
			task.wait(0.25)
		end
	end)
end
hubCleanup(function()
	if EXTRA.card then
		EXTRA.card:Destroy()
		EXTRA.card = nil
	end
end)
STATE.applyCard = EXTRA.applyCard
task.spawn(function()
	elevate()
	STATE.apply3d()
	STATE.applyFpsBoost()
	EXTRA.applyCard()
end)

-- The player market. Late players sell pets for a few time points that earn
-- millions of times more than a new pen. Works from anywhere, only ever pays
-- in time points, and never more than the price it saw.
-- There are two lists: "groups" is quick but only has the cheapest 200 of each
-- rarity, "list" goes through all prices page by page.
do
	local Market = {
		MOST = { "10 points", "15 points", "25 points", "50 points", "100 points", "250 points", "500 points", "1000 points", "5000 points" },
		KEEP = { "Nothing", "25 points", "50 points", "100 points", "300 points", "600 points", "1200 points" },
		GAIN = { "Anything more", "10% more income", "50% more income", "Double my income", "10x my income" },
		more = { ["Anything more"] = 0.001, ["10% more income"] = 0.1, ["50% more income"] = 0.5, ["Double my income"] = 1, ["10x my income"] = 9 },
	}
	EXTRA.market = Market
	-- Sold pets stay on the lists for a while. No point asking for them again.
	local gone = {}
	-- The lowest prices seen for each size of income, so it knows what yours are worth.
	local seen = {}
	Market.WHAT = { "Spare pets in my bag", "Weak pets in my pen too" }
	-- When a rarity last had a pet worth buying. Those get looked at far more.
	local hot, round = {}, 0
	local function number(text)
		return tonumber(string.match(tostring(text), "%d+")) or 0
	end
	-- Points it may spend at all, and points it may pay for one pet.
	function Market.purse()
		return (tonumber(LocalPlayer:GetAttribute("TimePoints")) or 0) - number(STATE.marketKeep)
	end
	function Market.budget()
		return math.min(number(STATE.marketMost), Market.purse())
	end
	-- What your pets earn: the best ones that fit in the pen, bag included.
	local function pets()
		local list, ids = {}, {}
		for _, pet in ipairs(jsonList("PenPets")) do
			table.insert(list, tonumber(pet.Income) or 0)
		end
		for _, tool in ipairs(NAV.bagTools("PetId")) do
			table.insert(list, tonumber(tool:GetAttribute("PetIncome")) or 0)
			ids[tostring(tool:GetAttribute("PetId"))] = true
		end
		table.sort(list, function(a, b)
			return a > b
		end)
		return list, ids
	end
	-- 1 means it doubles what you earn.
	local function gainOf(list, income)
		local room = math.max(tonumber(LocalPlayer:GetAttribute("PenLimit")) or 1, 1)
		local total = 0
		for at = 1, math.min(room, #list) do
			total += list[at]
		end
		local out = #list >= room and list[room] or 0
		return math.max(income - out, 0) / math.max(total, 1)
	end
	-- One question at a time: the market says "Later" when asked too fast.
	local function ask(...)
		while running() and (Market.busy or os.clock() < (Market.nextAsk or 0)) do
			task.wait(0.1)
		end
		if not running() then
			return {}
		end
		Market.busy = true
		local reply = invoke("Market", ...)
		Market.busy = false
		Market.nextAsk = os.clock() + dice:NextNumber(1.5, 2)
		return type(reply) == "table" and reply or {}
	end
	local function better(a, b)
		return a.income > b.income or a.income == b.income and a.price < b.price
	end
	local function judge(tier, entry, price, id, key)
		price = tonumber(price)
		local mark = tostring(id or key) .. "@" .. tostring(price)
		if not price or os.clock() < (gone[mark] or 0) then
			return nil
		end
		local fine, income = pcall(GameConfig.petIncome, tier, entry.Mutation or "Normal", tonumber(entry.Giant) or 0, entry.Name)
		if not fine or not tonumber(income) then
			return nil
		end
		if income > 0 then
			local slot = math.floor(math.log10(income) * 5)
			local notes = seen[slot] or {}
			seen[slot] = notes
			for at = #notes, 1, -1 do
				if notes[at].mark == mark or os.clock() - notes[at].at > 900 then
					table.remove(notes, at)
				end
			end
			table.insert(notes, { price = price, at = os.clock(), mark = mark })
			table.sort(notes, function(a, b)
				return a.price < b.price
			end)
			notes[5] = nil
		end
		return { tier = tier, id = id, key = key, mark = mark, name = tostring(entry.Name), price = price, income = income }
	end
	local function quick(tier)
		local reply = ask("groups", "Pet", "Points", tier, true)
		local found = {}
		for _, group in pairs(type(reply.groups) == "table" and reply.groups or {}) do
			if (tonumber(group.Mine) or 0) < (tonumber(group.Count) or 1) then
				table.insert(found, judge(tier, group, group.Lowest, nil, group.Key))
			end
		end
		elevate()
		return found
	end
	local function tiers()
		local out = {}
		for at = #GameConfig.Tiers, 1, -1 do
			local tier = GameConfig.Tiers[at]
			table.insert(out, type(tier) == "table" and (tier.Key or tier.Name) or tier)
		end
		return out
	end
	-- Goes through the full list of one rarity, dearest you can pay first.
	local function deep(tier, most, walk, keepGoing)
		local found, read = {}, {}
		local pages = 1
		local function page(at)
			if read[at] then
				return read[at]
			end
			local reply = ask("list", "Pet", "Points", tier, at)
			if reply.code == "Later" then
				reply = ask("list", "Pet", "Points", tier, at)
			end
			pages = math.max(pages, tonumber(reply.pages) or 1)
			local first = math.huge
			for _, entry in ipairs(type(reply.entries) == "table" and reply.entries or {}) do
				first = math.min(first, tonumber(entry.Price) or math.huge)
				if entry.Mine ~= true then
					table.insert(found, judge(tier, entry, entry.Price, entry.Id))
				end
			end
			elevate()
			read[at] = first
			return first
		end
		if page(1) > most then
			return found
		end
		local low, high = 1, pages
		while low < high and keepGoing() do
			local middle = math.ceil((low + high) / 2)
			if page(middle) <= most then
				low = middle
			else
				high = middle - 1
			end
		end
		for at = low, math.max(low - walk + 1, 1), -1 do
			if not keepGoing() then
				break
			end
			page(at)
		end
		return found
	end
	local function line(pet)
		return string.format("%s  ·  +%s/s  ·  %d points", pet.name, money(pet.income), pet.price)
	end
	-- Puts it in the pen, or gets it out of the market box if your bag was full.
	local function settle(before)
		local asked = os.clock()
		while running() and os.clock() - asked < 12 do
			local _, ids = pets()
			for id in pairs(ids) do
				if not before[id] then
					pause(0.4, 0.9)
					-- Not while a pet is on its way to being sold.
					while running() and os.clock() < (NAV.selling or 0) do
						task.wait(0.2)
					end
					fire("EquipBestPets")
					pause(1.5, 2.5)
					return true
				end
			end
			task.wait(0.3)
		end
		local box = ask("mine", true).inbox
		for _, entry in ipairs(type(box) == "table" and box or {}) do
			if type(entry) == "table" and entry.Index ~= nil then
				ask("collect", entry.Index)
			end
		end
		pause(1, 2)
		fire("EquipBestPets")
		return false
	end
	local STOP = {
		BagFull = "Your bag is full, so it can't buy pets. Sell or place a few.",
		Tutorial = "The market opens when you finish the tutorial.",
		Trading = "Waiting for your trade to finish.",
		TradeCheck = "Waiting for your trade to finish.",
		Carrying = "Waiting until your fruit is home.",
	}
	-- Tries the best ones first. True when it bought one, nil when it has to stop.
	local function buyFrom(found, tries, floor)
		table.sort(found, better)
		local list, before = pets()
		local least = math.max(Market.more[STATE.marketGain] or 0.5, floor or 0)
		local tried = 0
		for _, pet in ipairs(found) do
			if not running() or not on("autoMarket") or tried >= tries or gainOf(list, pet.income) < least then
				break
			end
			if pet.price <= Market.budget() then
				tried += 1
				hot[pet.tier] = os.clock()
				Market.nextAsk = math.min(Market.nextAsk or 0, os.clock() + dice:NextNumber(0.3, 0.6))
				local function buy()
					if pet.id then
						return ask("buy", pet.id, "Points", pet.price)
					end
					return ask("buyCheapest", "Pet", "Points", pet.tier, pet.key, pet.price)
				end
				local reply = buy()
				if reply.code == "Later" then
					reply = buy()
				end
				STATE.marketReply = tostring(reply.code)
				if reply.ok == true then
					STATE.marketBuys = (STATE.marketBuys or 0) + 1
					STATE.marketText = "Bought " .. line(pet)
					STATE.say("Bought a pet", line(pet))
					settle(before)
					return true
				elseif reply.code == nil or reply.code == "Pending" then
					-- The market is still working on it. See if the pet turns up.
					STATE.marketText = "Buying " .. pet.name
					settle(before)
					return true
				elseif STOP[reply.code] then
					STATE.marketText = STOP[reply.code]
					Market.rest = os.clock() + 15
					return nil
				end
				-- Someone was faster. The game gives the points back.
				gone[pet.mark] = os.clock() + 120
				if not Market.missed or os.clock() - Market.missedAt > 60 or pet.income > Market.missed.income then
					Market.missed, Market.missedAt = pet, os.clock()
				end
			end
		end
		return false
	end
	local function ready()
		return running() and on("autoMarket") and Market.budget() >= 10 and not EXTRA.trade.open()
	end
	local function sweep()
		round += 1
		local order = {}
		for _, tier in ipairs(tiers()) do
			if round % 4 == 1 or os.clock() - (hot[tier] or -600) < 300 then
				table.insert(order, tier)
			end
		end
		table.sort(order, function(a, b)
			return (hot[a] or -600) > (hot[b] or -600)
		end)
		for _, tier in ipairs(order) do
			if not ready() then
				return false
			end
			local bought = buyFrom(quick(tier), 4)
			if bought ~= false then
				return bought
			end
		end
		return false
	end
	-- Only the six top rarities have pets from the late zones.
	local function deepAll(walk, keepGoing, onTier)
		local all = {}
		for at, tier in ipairs(tiers()) do
			if at > 6 or not keepGoing() then
				break
			end
			local found = deep(tier, math.max(Market.purse(), 10), walk, keepGoing)
			for _, pet in ipairs(found) do
				table.insert(all, pet)
			end
			if onTier and onTier(found) then
				return all, true
			end
		end
		return all
	end
	-- The best one you have the points for but told it not to pay.
	local function noteOver(all)
		local list = pets()
		local limit, pick = Market.budget(), nil
		local under = 0
		for _, pet in ipairs(all) do
			if pet.price <= limit then
				under = math.max(under, pet.income)
			end
		end
		for _, pet in ipairs(all) do
			if pet.price > limit and pet.price <= Market.purse() and pet.income > under * 2 and gainOf(list, pet.income) >= 0.5 and (not pick or better(pet, pick)) then
				pick = pet
			end
		end
		STATE.marketOver = pick and "Over your limit: " .. line(pick) or nil
	end
	local function report()
		local text = Market.missed and os.clock() - Market.missedAt < 90 and "Just missed " .. line(Market.missed) or string.format("Nothing for up to %d points gives you enough right now.", math.max(Market.budget(), 0))
		STATE.marketText = text .. (STATE.marketOver and "\n" .. STATE.marketOver or "") .. "\nStill looking."
	end
	function Market.look()
		if Market.looking then
			return
		end
		Market.looking = true
		local fine, err = pcall(function()
			STATE.marketText = "Looking through the market. This takes about a minute."
			local list = pets()
			local all = {}
			for _, pet in ipairs(Market.purse() >= 10 and deepAll(3, running) or {}) do
				if pet.price <= Market.purse() and gainOf(list, pet.income) > 0.001 then
					table.insert(all, pet)
				end
			end
			table.sort(all, better)
			local lines = {}
			for at = 1, math.min(4, #all) do
				table.insert(lines, line(all[at]))
			end
			STATE.marketText = #lines > 0 and table.concat(lines, "\n") or Market.purse() < 10 and "Pets start at 10 time points. Save up a few more, or change Points To Keep." or "Nothing you can afford beats your pets right now."
		end)
		Market.looking = false
		Market.rest = os.clock() + 30
		if not fine then
			STATE.lastError = tostring(err)
		end
	end
	STATE.marketLook = Market.look
	-- What pets that earn at least this much go for. nil when it can't tell. The
	-- cheapest one is skipped: it has often been sold already and is still listed.
	function Market.worth(income)
		income = tonumber(income) or 0
		if income <= 0 then
			return nil
		end
		local slot, prices = math.floor(math.log10(income) * 5), {}
		for at, notes in pairs(seen) do
			for _, note in ipairs(at >= slot and notes or {}) do
				if os.clock() - note.at < 900 then
					table.insert(prices, note.price)
				end
			end
		end
		table.sort(prices)
		-- Some ask silly prices, so never more than twice the cheapest.
		return prices[1] and math.min(prices[2] or prices[1], prices[1] * 2), prices[1] and (prices[4] or math.huge) > 10
	end
	function Market.learn(keepGoing)
		if os.clock() - (Market.learned or -600) < 480 then
			return
		end
		for _, tier in ipairs(tiers()) do
			if not keepGoing() then
				return
			end
			quick(tier)
		end
		Market.learned = os.clock()
	end
	function Market.special(species)
		local fine, special = pcall(function()
			return require(ReplicatedStorage.Shared.RobuxPets).isPetLocked(species) or require(ReplicatedStorage.EggGame.PetRegistry).isTitan(species)
		end)
		elevate()
		return not fine or special == true
	end
	-- Just under the cheapest pet that is as good. Pets start at 10 points, and
	-- there are plenty of weak ones for 10, so yours has to be among the best.
	local function priceFor(income)
		local worth, rare = Market.worth(income)
		if not worth or worth <= 10 and not rare then
			return nil
		end
		return math.max(10, math.min(worth - 1, math.floor(worth * 0.95)))
	end
	Market.priceFor = priceFor
	-- What it last asked for a pet, so the price comes down if nobody wants it.
	local asked = {}
	local function nameTag(species, mutation, giant)
		return tostring(species) .. "|" .. tostring(mutation or "Normal") .. "|" .. tostring(tonumber(giant) or 0)
	end
	local function sellable(tool)
		return tool:GetAttribute("Locked") ~= true and tool:GetAttribute("Favorite") ~= true and type(tool:GetAttribute("PetId")) == "string" and not Market.special(tool:GetAttribute("PetSpecies"))
	end
	local function putUp(tool, price)
		local name, income = tostring(tool:GetAttribute("PetSpecies")), tonumber(tool:GetAttribute("PetIncome")) or 0
		local tag = nameTag(tool:GetAttribute("PetSpecies"), tool:GetAttribute("PetMutation"), tool:GetAttribute("PetGiant"))
		if asked[tag] then
			price = math.max(10, math.min(price, math.floor(asked[tag].price * 0.6)))
		end
		local reply = ask("sell", tool:GetAttribute("PetId"), "Pet", "Points", price)
		STATE.sellReply = tostring(reply.code)
		if reply.code == "Listed" then
			asked[tag] = { price = price, at = os.clock() }
			STATE.marketListed = (STATE.marketListed or 0) + 1
			STATE.say("Put a pet on sale", string.format("%s  ·  %s/s  ·  %d points", name, money(income), price))
			return true
		end
		return false
	end
	local function sellSpares()
		local out = jsonList("PenPets")
		local limit = tonumber(LocalPlayer:GetAttribute("PenLimit")) or math.huge
		local mine = ask("mine", true)
		if mine.ok ~= true then
			return
		end
		local listings = type(mine.listings) == "table" and mine.listings or {}
		-- Points from sales, and pets nobody bought.
		for _, entry in ipairs(type(mine.inbox) == "table" and mine.inbox or {}) do
			if type(entry) == "table" and entry.Index ~= nil then
				local reply = ask("collect", entry.Index)
				if reply.ok == true and entry.What == "Sold" then
					local item = type(entry.Item) == "table" and entry.Item or entry
					STATE.say("Sold a pet", string.format("%s  ·  %s points", tostring(item.Name), tostring(entry.Amount or entry.Price)))
				end
			end
		end
		local waiting = #listings
		-- Nobody bought it in 20 minutes: take it back, it goes up cheaper.
		for _, entry in ipairs(listings) do
			local item = type(entry) == "table" and (type(entry.Item) == "table" and entry.Item or entry) or {}
			local note = asked[nameTag(item.Name, item.Mutation, item.Giant)]
			if not note and item.Name then
				-- Put up before this hub started: count from now.
				note = { price = tonumber(entry.Price) or 10, at = os.clock() }
				asked[nameTag(item.Name, item.Mutation, item.Giant)] = note
			end
			if note and note.price > 10 and os.clock() - note.at > 1200 and entry.Id ~= nil then
				ask("cancel", entry.Id)
				return true
			end
		end
		STATE.sellText = waiting > 0 and string.format("%d of your pets on sale.", waiting) or "None of your pets are on sale."
		local total = tonumber(LocalPlayer:GetAttribute("IncomePerSecond")) or 0
		local lowest = math.huge
		for _, pet in ipairs(out) do
			lowest = math.min(lowest, tonumber(pet.Income) or 0)
		end
		local pick, best
		for _, tool in ipairs(#out >= limit and NAV.bagTools("PetId") or {}) do
			local income = tonumber(tool:GetAttribute("PetIncome")) or 0
			local price = (income <= lowest or asked[nameTag(tool:GetAttribute("PetSpecies"), tool:GetAttribute("PetMutation"), tool:GetAttribute("PetGiant"))] and income < total * 0.01) and priceFor(income)
			if price and (not best or price > best) and sellable(tool) then
				pick, best = tool, price
			end
		end
		if not pick and STATE.marketSellWhat == Market.WHAT[2] and total > 0 and not carrying() then
			local weak
			for _, pet in ipairs(out) do
				local income = tonumber(pet.Income) or 0
				local price = income < total * 0.01 and type(pet.Id) == "string" and priceFor(income)
				if price and (not best or price > best) and not Market.special(pet.Species) then
					weak, best = pet, price
				end
			end
			if weak and waiting < 10 and Market.purse() >= 1 then
				-- Out of the pen a pet gets a new id, so look for the one that turned up.
				local _, before = pets()
				NAV.selling = os.clock() + 20
				fire("TakePet", weak.Id)
				local asked = os.clock()
				while running() and not pick and os.clock() - asked < 5 do
					task.wait(0.2)
					for _, tool in ipairs(NAV.bagTools("PetId")) do
						if not before[tostring(tool:GetAttribute("PetId"))] and tool:GetAttribute("PetSpecies") == weak.Species then
							pick = tool
						end
					end
				end
			end
		end
		if pick and waiting < 10 then
			pause(0.5, 1)
			if sellable(pick) and putUp(pick, best) then
				STATE.sellText = string.format("%d of your pets on sale.", waiting + 1)
			end
			if (NAV.selling or 0) > os.clock() then
				NAV.selling = 0
				fire("EquipBestPets")
			end
			return true
		end
		if not pick then
			STATE.sellText = STATE.sellText .. " Your other spare pets are too weak to sell, there are plenty like them for 10 points."
		end
	end
	Market.sellSpares = sellSpares
	-- Selling has its own loop: a full look for pets to buy takes minutes.
	task.spawn(function()
		elevate()
		pause(12, 18)
		while running() do
			if on("marketSell") and not Market.looking and not EXTRA.trade.open() and os.clock() >= (Market.nextSell or 0) and LocalPlayer:GetAttribute("TutorialStep") == nil and not carrying() then
				Market.nextSell = os.clock() + 90
				local fine, more = pcall(function()
					Market.learn(function()
						return running() and on("marketSell")
					end)
					return sellSpares()
				end)
				elevate()
				if not fine then
					NAV.selling = 0
					STATE.lastError = tostring(more)
				elseif more then
					Market.nextSell = os.clock() + 8
				end
			end
			task.wait(1)
		end
	end)
	task.spawn(function()
		elevate()
		pause(4, 8)
		while running() do
			local wait = 3
			if on("autoMarket") and not Market.looking and os.clock() >= (Market.rest or 0) then
				if LocalPlayer:GetAttribute("TutorialStep") ~= nil then
					STATE.marketText = STOP.Tutorial
				elseif Market.budget() < 10 then
					STATE.marketText = "Pets start at 10 time points. Waiting until you have enough to spend."
				elseif not carrying() then
					STATE.marketText = STATE.marketText or "Looking through the market. The first look takes about two minutes."
					local fine, bought = pcall(function()
						local got = sweep()
						if got == false and os.clock() >= (Market.nextDeep or 0) then
							-- Mostly the dearest pages, every page now and then. Going
							-- through all of them takes minutes and good pets sell in seconds.
							Market.deeps = (Market.deeps or 0) + 1
							local all, early = deepAll(Market.deeps % 4 == 0 and 40 or 3, function()
								return ready() and not Market.looking
							end, function(found)
								-- One that makes you earn three times as much is not worth waiting with.
								return buyFrom(found, 4, 2) ~= false
							end)
							Market.nextDeep = os.clock() + 45
							if not early then
								noteOver(all)
							end
							got = early or buyFrom(all, 8)
							if got then
								Market.nextDeep = os.clock() + 20
							end
						end
						if got == false and not Market.looking then
							report()
						end
						return got
					end)
					elevate()
					if not fine then
						STATE.lastError = tostring(bought)
					end
					wait = dice:NextNumber(2, 5)
				end
			end
			local started = os.clock()
			while running() and os.clock() - started < wait do
				task.wait(0.5)
			end
		end
	end)
end

-- Trading with other players. It never gives anything away by itself: Ready is
-- only pressed for you when you give nothing at all.
do
	local Trade = { FILL = { "Nothing", "Spare pets", "Eggs", "Fruit" } }
	EXTRA.trade = Trade
	function Trade.open()
		return Trade.state ~= nil
	end
	function Trade.names()
		local list = { "Nobody" }
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= LocalPlayer then
				table.insert(list, player.Name)
			end
		end
		if not table.find(list, STATE.tradeWith) then
			table.insert(list, STATE.tradeWith)
		end
		return list
	end
	local function chosen()
		local player = STATE.tradeWith ~= "Nobody" and Players:FindFirstChild(STATE.tradeWith)
		return player and player:IsA("Player") and player ~= LocalPlayer and player or nil
	end
	local function count(value)
		return type(value) == "table" and #value or 0
	end
	-- What one side puts in.
	local function sum(side)
		side = type(side) == "table" and side or {}
		local out = { pets = count(side.pets), eggs = count(side.eggs), fruits = count(side.fruits), points = tonumber(side.points) or 0, chocolate = tonumber(side.chocolate) or 0, income = 0, worth = 0 }
		for _, pet in ipairs(out.pets > 0 and side.pets or {}) do
			local fine, income = pcall(GameConfig.petIncome, pet.Tier, pet.Mutation or "Normal", tonumber(pet.Giant) or 0, pet.Species)
			income = fine and tonumber(income) or 0
			out.income += income
			local worth = EXTRA.market.worth(income)
			out.worth += worth and worth > 10 and worth or 0
		end
		elevate()
		out.worth += out.points
		out.items = out.pets + out.eggs + out.fruits
		out.nothing = out.items == 0 and out.points <= 0 and out.chocolate <= 0
		return out
	end
	Trade.sum = sum
	local function words(side)
		local parts = {}
		if side.pets > 0 then
			table.insert(parts, string.format("%d %s (%s/s)", side.pets, side.pets == 1 and "pet" or "pets", money(side.income)))
		end
		for _, note in ipairs({ { side.eggs, "egg", "eggs" }, { side.fruits, "fruit", "fruit" }, { side.points, "time point", "time points" }, { side.chocolate, "chocolate", "chocolate" } }) do
			if note[1] > 0 then
				table.insert(parts, note[1] .. " " .. (note[1] == 1 and note[2] or note[3]))
			end
		end
		return #parts > 0 and table.concat(parts, ", ") or "nothing"
	end
	local function verdict(give, get)
		if give.nothing then
			return get.nothing and "Nothing in the trade yet." or "Free for you."
		elseif get.nothing then
			return "Careful: you get nothing back."
		elseif give.eggs + give.fruits + get.eggs + get.fruits + give.chocolate + get.chocolate > 0 then
			return "It can't put a price on eggs, fruit or chocolate. Check those yourself."
		elseif get.worth >= give.worth * 1.2 and get.income + get.points > 0 and (get.income >= give.income or get.points > 0) then
			return "Good for you."
		elseif give.worth > get.worth * 1.2 or give.points == 0 and get.points == 0 and give.income > get.income * 1.2 then
			return "Careful: you give more than you get."
		end
		return "About even."
	end
	Trade.verdict = verdict
	local function describe()
		local state = Trade.state
		if not state then
			return
		end
		local give, get = sum(state.mine), sum(state.theirs)
		STATE.tradeText = string.format("You give: %s\nYou get: %s\n%s", words(give), words(get), verdict(give, get))
	end
	local function fill()
		local ids = { pets = {}, eggs = {}, fruits = {}, points = 0, chocolate = 0 }
		local kind = table.find(Trade.FILL, STATE.tradeFill) or 1
		if kind == 1 then
			return
		end
		local value = kind == 2 and "PetIncome" or kind == 3 and "EggXP" or "XP"
		local tools = {}
		for _, tool in ipairs(NAV.bagTools(kind == 2 and "PetId" or kind == 3 and "EggId" or "Fruit")) do
			local fine = tool:GetAttribute("Locked") ~= true and tool:GetAttribute("Favorite") ~= true
			if kind == 2 then
				fine = fine and not EXTRA.market.special(tool:GetAttribute("PetSpecies"))
			elseif kind == 4 then
				fine = fine and tool:GetAttribute("Secured") == true and tool:GetAttribute("GiantEggId") == nil
			end
			if fine then
				table.insert(tools, tool)
			end
		end
		table.sort(tools, function(a, b)
			return (tonumber(a:GetAttribute(value)) or 0) > (tonumber(b:GetAttribute(value)) or 0)
		end)
		for at = 1, math.min(#tools, 8) do
			if kind == 2 then
				table.insert(ids.pets, tools[at]:GetAttribute("PetId"))
			elseif kind == 3 then
				table.insert(ids.eggs, tools[at]:GetAttribute("EggId"))
			else
				table.insert(ids.fruits, tools[at])
			end
		end
		if #tools > 0 then
			fire("Trade", "offer", ids)
		end
	end
	local function onState(state)
		local fresh = Trade.state == nil
		Trade.state = type(state) == "table" and state or nil
		if not Trade.state then
			return
		end
		Trade.serial = (Trade.serial or 0) + 1
		describe()
		local serial = Trade.serial
		local friend = chosen()
		local known = friend and friend.UserId == state.partner
		if fresh and known and STATE.tradeFill ~= "Nothing" then
			task.delay(dice:NextNumber(0.8, 1.6), function()
				elevate()
				if Trade.state and running() then
					fill()
				end
			end)
		elseif known and on("tradeReady") and STATE.tradeFill == "Nothing" and state.readyMine ~= true and state.countdown == nil then
			task.delay(dice:NextNumber(1.5, 2.5), function()
				elevate()
				local now = Trade.state
				-- Only if nothing changed while it waited.
				if now and running() and Trade.serial == serial and sum(now.mine).nothing and not sum(now.theirs).nothing then
					fire("Trade", "ready", true, { points = 0, chocolate = 0 })
				end
			end)
		end
	end
	Trade.onState = onState
	local item = remote("Trade")
	if item then
		local link
		link = item.OnClientEvent:Connect(function(what, first)
			if not running() then
				link:Disconnect()
				return
			end
			elevate()
			local fine, err = pcall(function()
				if what == "state" then
					onState(first)
				elseif what == "closed" then
					Trade.state = nil
					STATE.tradeText = "The last trade is closed."
				elseif what == "requested" then
					local friend = chosen()
					if on("tradeAccept") and friend and first == friend.UserId then
						STATE.tradeText = friend.Name .. " wants to trade. Saying yes."
						pause(1, 2)
						fire("Trade", "answer", first, true)
					end
				end
			end)
			if not fine then
				STATE.lastError = tostring(err)
			end
		end)
	end
	function Trade.request()
		local player = chosen()
		if not player then
			STATE.tradeText = STATE.tradeWith == "Nobody" and "Pick a player first." or STATE.tradeWith .. " is not in this server."
			return
		end
		Trade.going, Trade.goingAt = player, os.clock()
		STATE.tradeText = "Going to " .. player.Name .. "."
	end
	-- True while a trade needs your character to stay put or walk somewhere.
	function Trade.step()
		if Trade.open() then
			STATE.detail = "Trading, so it stands still"
			return true
		end
		local player = Trade.going
		if not player then
			return false
		end
		if os.clock() - Trade.goingAt > 90 or player.Parent ~= Players then
			Trade.going = nil
			STATE.tradeText = "Could not reach " .. player.Name .. "."
			return false
		end
		-- The game does not let you trade with fruit in your arms.
		if carrying() then
			return false
		end
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local fine, forest = pcall(function()
			return root and require(ReplicatedStorage.EggGame.Zones).isPvP(root.Position)
		end)
		elevate()
		if not root or not fine or forest then
			STATE.tradeText = "Waiting until " .. player.Name .. " is out of the forest. You can't trade in there."
			return false
		end
		STATE.detail = "Walking to " .. player.Name .. " to trade"
		local goal = root.Position
		if walkTo(goal, 8, 40, function()
			return Trade.going == player and root.Parent ~= nil and (root.Position - goal).Magnitude < 15
		end) and (root.Position - rootPart().Position).Magnitude < 12 then
			pause(0.4, 0.9)
			fire("Trade", "request", player.UserId)
			Trade.going = nil
			STATE.tradeText = "Asked " .. player.Name .. " to trade. They have 15 seconds to say yes."
			-- Stay close while they answer.
			local asked = os.clock()
			while running() and not Trade.open() and os.clock() - asked < 15 do
				STATE.detail = "Waiting for " .. player.Name .. " to answer"
				task.wait(0.3)
			end
			if not Trade.open() then
				STATE.tradeText = player.Name .. " did not say yes."
			end
		end
		return true
	end
end

-- The one thing that moves your character. Each job returns true if it did
-- something, so only one of them ever runs at a time.
local function stepBody()
	if not rootPart() or not humanoidOf() then
		return
	end
	if EXTRA.trade.open() and EXTRA.trade.step() then
		return
	end
	if NAV.wantsFruit() and stepCarry() then
		return
	end
	if EXTRA.trade.step() then
		return
	end
	-- Events come first: they are gone again in a few minutes.
	if on("autoTitan") and EXTRA.stepTitan() then
		return
	end
	if on("autoGiantTree") and EXTRA.stepGiantTree() then
		return
	end
	if on("autoHoliday") and EXTRA.stepHoliday() then
		return
	end
	if on("autoDaily") and stepMoonEgg() then
		return
	end
	if on("autoTake") and (stepPlaceEgg() or stepTakeEgg()) then
		return
	end
	if on("autoGarden") and EXTRA.stepGardenFruit() then
		return
	end
	if NAV.wantsFruit() and stepPickUp() then
		return
	end
	if on("autoFeed") and stepFeed() then
		return
	end
	if stepShops() then
		return
	end
	if (on("autoUpgrade") or on("autoGarden")) and stepGarden() then
		return
	end
	for _, job in ipairs({
		{ "autoSpin", EXTRA.stepWheel },
		{ "autoGoblin", EXTRA.stepGoblin },
		{ "autoChristmasShop", EXTRA.stepChristmasShop },
		{ "autoPrimal", EXTRA.stepPrimal },
		{ "autoSell", EXTRA.stepSell },
	}) do
		if on(job[1]) and job[2]() then
			return
		end
	end
	if on("autoTrain") and LocalPlayer:GetAttribute("TutorialStep") == "Train" and stepTrain() then
		return
	end
	local trainFirst = on("autoTrain") and NAV.trainTurn()
	if trainFirst and stepTrain() then
		return
	end
	if on("autoChop") and not NAV.bagStuck() and stepChop() then
		return
	end
	if on("autoTrain") and stepTrain() then
		return
	end
	if on("autoChop") then
		-- Trees only grow back when the forest shuts, once every five minutes.
		local forest = ReplicatedStorage.EggGame.Trees
		local left = (tonumber(forest:GetAttribute("CurtainNextClose")) or 0) - Workspace:GetServerTimeNow()
		if left > 0 and not curtainShut() and not PICKS.anyTree() then
			STATE.detail = string.format("No tree matches your picks, new ones grow soon (%d:%02d)", math.floor(left / 60), math.floor(left % 60))
		elseif left > 0 and not curtainShut() then
			STATE.detail = string.format("All trees here are chopped, new ones grow soon (%d:%02d)", math.floor(left / 60), math.floor(left % 60))
		else
			STATE.detail = "New trees are growing"
		end
	else
		STATE.detail = "Nothing to do with these switches"
	end
end

task.spawn(function()
	elevate()
	while running() do
		local ok, err
		local started = os.clock()
		local worker = task.spawn(function()
			elevate()
			local fine, why = pcall(stepBody)
			ok, err = fine, why
		end)
		-- No single job takes seven minutes. One that does is stuck: drop it.
		while running() and ok == nil do
			if os.clock() - started > 420 then
				pcall(task.cancel, worker)
				STATE.stalls = (STATE.stalls or 0) + 1
				ok, err = false, "stuck: " .. tostring(STATE.detail)
			else
				task.wait()
			end
		end
		elevate()
		if ok == false then
			STATE.lastError = tostring(err)
			STATE.detail = "Something went wrong, trying again"
			task.wait(2)
		end
		pause(0.1, 0.3)
	end
end)

task.spawn(function()
	elevate()
	while running() do
		for _, job in ipairs({
			{ "autoUpgrade", NAV.upgrades },
			{ "autoHatch", stepHatch },
			{ "autoEquip", stepEquip },
			{ "autoDaily", stepDaily },
			{ "autoQuests", stepQuests },
			{ "autoDaily", stepRewards },
			{ "autoIndex", stepIndex },
			{ "bestSkin", stepSkin },
			{ "autoGifts", stepGifts },
		}) do
			if on(job[1]) then
				local ok, err = pcall(job[2])
				elevate()
				if not ok then
					STATE.lastError = tostring(err)
				end
			end
		end
		pcall(refreshBoard)
		pcall(EXTRA.describe)
		elevate()
		if STATE._noted ~= STATE.detail then
			STATE._noted = STATE.detail
			-- Without the running count, or training fills the whole list.
			noteActivity((string.gsub(STATE.detail, " %(.-%)$", "")))
		end
		STATE.status = "Running"
		pause(1.6, 2.6)
	end
end)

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
			return nil
		end
		source = body
		caches[WINDUI_URL] = source
	end
	local chunk = loadstring(source, "=WindUI")
	if not chunk then
		return nil
	end
	local ok, library = pcall(chunk)
	elevate()
	if not ok or type(library) ~= "table" then
		return nil
	end
	return library
end

local KEY_OPTIONS = { "RightControl", "RightShift", "LeftControl", "LeftAlt", "Home", "Insert", "F8" }
local HIDE_KEYS = { "End", "Home", "Insert", "Delete", "PageDown", "F8", "F9" }
local SIZE_OPTIONS = { "Compact", "Normal", "Large" }
local SIZE_FACTORS = { Compact = 0.94, Normal = 1, Large = 1.08 }
local RECOMMENDED = { autoMarket = true, autoSpin = true, autoGifts = true, autoTitan = true, autoGiantTree = true, autoHoliday = true, autoGoblin = true, autoAxes = true, autoTrails = true, autoMounts = true, autoPops = true, mutatedFirst = true, autoChop = true, autoTrain = true, autoFeed = true, autoTake = true, autoUpgrade = true, autoHatch = true, autoEquip = true, autoDaily = true, autoIndex = true, autoQuests = true, autoCodes = true, antiAfk = true, notifications = true }

local function installHub()
	local WindUI = loadWindUI()
	if not WindUI then
		warn("[Zinoos hub] Menu could not load. Chopping still runs.")
		return
	end
	pcall(WindUI.AddTheme, WindUI, {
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
	})
	elevate()
	local camera = Workspace.CurrentCamera
	local view = camera and camera.ViewportSize or Vector2.new(1280, 720)
	local touch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local small = touch or view.X < 900 or view.Y < 560
	local Window = WindUI:CreateWindow({
		Title = "Zinoos Hub",
		Icon = "sparkles",
		Author = "Chop a Tree and Grow an Egg",
		Folder = "ZinoosHub",
		Size = small and UDim2.fromOffset(520, 330) or UDim2.fromOffset(720, 520),
		MinSize = small and Vector2.new(420, 260) or Vector2.new(560, 360),
		MaxSize = Vector2.new(900, 620),
		Theme = "Zinoos",
		Resizable = true,
		SideBarWidth = small and 150 or 190,
		HideSearchBar = false,
		ScrollBarEnabled = not small,
		AutoScale = true,
		ToggleKey = Enum.KeyCode[STATE.toggleKey] or Enum.KeyCode.RightControl,
		User = { Enabled = true, Anonymous = STATE.streamerMode == true },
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
	if not Window then
		return
	end
	pcall(function()
		local hui = gethui()
		local mine = {}
		for _, child in ipairs(hui:GetChildren()) do
			if child:IsA("ScreenGui") and string.sub(child.Name, 1, 6) == "WindUI" then
				table.insert(mine, child)
			end
		end
		local keep = {}
		for index = #mine, 1, -1 do
			local name = mine[index].Name
			if not keep[name] then
				keep[name] = true
			else
				mine[index]:Destroy()
			end
		end
	end)
	if STATE.windTheme and STATE.windTheme ~= "Zinoos" then
		pcall(WindUI.SetTheme, WindUI, STATE.windTheme)
	end
	elevate()

	local windowGone = false
	local function rebuildMenu()
		if windowGone or not running() then
			return
		end
		windowGone = true
		pcall(Window.Destroy, Window)
		task.defer(function()
			if running() then
				installHub()
			end
		end)
	end
	hubCleanup(function()
		if not windowGone then
			windowGone = true
			pcall(Window.Destroy, Window)
		end
		STATE.toast = nil
	end)
	pcall(Window.Tag, Window, { Title = "v" .. STATE.version, Color = Color3.fromHex("#8268FF") })

	local okFit, fitScale = pcall(Window.GetUIScale, Window)
	fitScale = okFit and tonumber(fitScale) or 1
	local scale = fitScale * (SIZE_FACTORS[STATE.hubSize] or 1)
	if small then
		scale = math.min(scale, fitScale)
	end
	if math.abs(scale - fitScale) > 0.001 then
		pcall(Window.SetUIScale, Window, scale)
	end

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
	end

	local recording = STATE.recording
	if type(recording) ~= "table" then
		recording = { hidden = false, taps = {}, file = "ZinoosHub/recording.json", key = "End", startHidden = false, bound = false }
		STATE.recording = recording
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
		function recording.save()
			pcall(function()
				if not isfolder("ZinoosHub") then
					makefolder("ZinoosHub")
				end
				writefile(recording.file, HttpService:JSONEncode({ key = recording.key, startHidden = recording.startHidden }))
			end)
		end
	end
	function recording.apply()
		for _, name in ipairs({ "ScreenGui", "NotificationGui", "DropdownGui", "TooltipGui" }) do
			local layer = WindUI[name]
			if typeof(layer) == "Instance" and layer:IsA("ScreenGui") then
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
	if not recording.bound then
		recording.bound = true
		table.insert(runtime.connections, UserInputService.InputBegan:Connect(function(input, processed)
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
		pcall(recording.apply)
	end

	local sections = {}
	local paragraphSection = {}
	local pendingReflow = {}
	local function reflow(box)
		if not box or windowGone or box.Opened ~= true then
			return
		end
		pcall(box.Open, box, true)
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
		local ok, paragraph = pcall(function()
			return parent:Paragraph({ Title = title, Desc = text })
		end)
		if not ok or type(paragraph) ~= "table" then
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
			pcall(paragraph.SetDesc, paragraph, text)
			queueReflow(paragraphSection[paragraph])
		end
	end
	local function setTitle(paragraph, title)
		if paragraph and paragraph.__zTitle ~= title then
			paragraph.__zTitle = title
			pcall(paragraph.SetTitle, paragraph, title)
		end
	end
	local function card(parent, title, text, icon, color, buttons)
		if type(parent) ~= "table" or type(parent.Paragraph) ~= "function" then
			return info(parent, title, text)
		end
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
	local function section(tab, title, icon)
		if type(tab) ~= "table" or type(tab.Section) ~= "function" then
			return nil
		end
		local ok, box = pcall(function()
			return tab:Section({ Title = title, Icon = icon, Box = true, Opened = true })
		end)
		if not ok or type(box) ~= "table" then
			return nil
		end
		table.insert(sections, box)
		return box
	end
	local function toggle(parent, title, key, desc)
		if type(parent) ~= "table" or type(parent.Toggle) ~= "function" then
			return nil
		end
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
					STATE[key] = value
					if key == "fullAuto" then
						-- The other switches show what it runs, so any of them can be turned off.
						for name in pairs(FULL_AUTO) do
							if value or name ~= "antiAfk" then
								STATE[name] = value
							end
						end
						saveConfig()
						rebuildMenu()
						return
					end
					saveConfig()
					if (key == "autoChop" or key == "autoFeed") and STATE.autoChop and not STATE.autoFeed then
						notify("Auto Feed is off", "Fruit you chop stays in your bag")
					end
					local apply = key == "disable3d" and STATE.apply3d or key == "fpsBoost" and STATE.applyFpsBoost or key == "statusCard" and STATE.applyCard
					if apply then
						apply()
						elevate()
					end
				end,
			})
		end)
		return ok and type(element) == "table" and element or nil
	end
	local function button(parent, title, desc, icon, callback)
		if type(parent) ~= "table" or type(parent.Button) ~= "function" then
			return nil
		end
		local ok, element = pcall(function()
			return parent:Button({
				Title = title,
				Desc = desc,
				Icon = icon,
				Callback = function()
					local ran, err = pcall(callback)
					if not ran then
						notify(title .. " failed", tostring(err))
					end
				end,
			})
		end)
		return ok and type(element) == "table" and element or nil
	end
	local function choice(parent, title, desc, options, getValue, setValue)
		if type(parent) ~= "table" or type(parent.Dropdown) ~= "function" then
			return nil
		end
		pcall(function()
			parent:Dropdown({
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
					setValue(value)
					saveConfig()
				end,
			})
		end)
	end
	local function pick(parent, title, desc, options, key)
		choice(parent, title, desc, options, function()
			return STATE[key]
		end, function(option)
			STATE[key] = option
		end)
	end
	local function confirm(title, content, onYes)
		local ok = pcall(Window.Dialog, Window, {
			Title = title,
			Content = content,
			Buttons = {
				{ Title = "Cancel", Variant = "Secondary", Callback = function() end },
				{ Title = "Confirm", Variant = "Primary", Callback = function()
					onYes()
				end },
			},
		})
		if not ok then
			onYes()
		end
	end

	local homeTab = Window:Tab({ Title = "Home", Icon = "house" })
	local chopTab = Window:Tab({ Title = "Chop", Icon = "axe" })
	local eggTab = Window:Tab({ Title = "Eggs", Icon = "egg" })
	local eventTab = Window:Tab({ Title = "Events", Icon = "party-popper" })
	local upTab = Window:Tab({ Title = "Upgrades", Icon = "trending-up" })
	local marketTab = Window:Tab({ Title = "Market", Icon = "store" })
	local rewardTab = Window:Tab({ Title = "Rewards", Icon = "gift" })
	local playerTab = Window:Tab({ Title = "Player", Icon = "user" })
	local settingsTab = Window:Tab({ Title = "Settings", Icon = "settings" })

	local overview = card(homeTab, "Starting", "Loading your plot...", "activity", Color3.fromHex("#8268FF"), {
		{
			Title = "Recommended Settings",
			Icon = "sparkles",
			Callback = function()
				confirm("Use the recommended settings?", "Turns on chopping, training, feeding, eggs, hatching, pets, upgrades, boosts, events, cheap market pets, the daily, quests and Anti AFK. Your look settings stay as they are.", function()
					for key, value in pairs(RECOMMENDED) do
						STATE[key] = value
					end
					saveConfig()
					notify("Recommended settings on", "")
					rebuildMenu()
				end)
			end,
		},
	})
	toggle(homeTab, "Full Auto Farm", "fullAuto", "Turns on everything: events, eggs and fruit, shops, market pets, chopping and training. Switch off anything you don't want and it stays off. It never sells pets or spends chocolate.")
	button(homeTab, "Start / Stop Chopping", "Turns Auto Chop on or off", "power", function()
		STATE.autoChop = not on("autoChop")
		saveConfig()
		notify(STATE.autoChop and "Auto Chop on" or "Auto Chop off", "")
		rebuildMenu()
	end)
	local activityInfo = card(homeTab, "Activity", "Waiting for the next thing the hub does.", "list", Color3.fromHex("#5b4bb5"))

	local chopInfo
	do
		local chopBox = section(chopTab, "Trees", "axe")
		toggle(chopBox, "Auto Chop", "autoChop", "Chops trees, picks up the fruit and carries it home. Turn on Auto Feed too if you want it fed to your egg. When the trees are down it trains, or drops back a zone if training is off.")
		choice(chopBox, "Where To Chop", "Pick a zone, or let the hub use the best one for your strength. With a zone picked it only chops there. A zone above your strength takes much longer.", NAV.ZONES, function()
			return STATE.chopZone
		end, function(option)
			STATE.chopZone = option
		end)
		pick(chopBox, "Trees To Chop", "Only chops trees with this mutation or a better one. It also looks in easier zones for them. When none are left it trains.", PICKS.KINDS, "treeKind")
		pick(chopBox, "Skip Normal Trees", "Leave this on Any size to chop everything. Any other choice skips every normal tree and only chops giants of that size and up.", PICKS.GIANTS, "treeGiant")
		toggle(chopBox, "Auto Train", "autoTrain", "Walks to your training log and trains. This raises your strength for the next zone.")
		pick(chopBox, "Training Time", "How much of the time goes into training. Automatic trains about half the time while trees in your zone are still slow to chop, and more while a strength boost runs. If training gets you a much better zone within 20 minutes, it does that first, and if the next fruit is worth 10x more it trains most of the time. Otherwise, when an egg is only a few fruit from its next level it chops first.", NAV.TRAIN_TIME, "trainTime")
		toggle(chopBox, "Mutated Trees First", "mutatedFirst", "Goes for mutated and giant trees in your best zone. Their fruit is worth more. Uses older zones too when a quest asks for mutated fruit.")
		toggle(chopBox, "Pop Training Bubbles", "autoPops", "Pops the free multiplier bubbles while you train. Never the ones that cost Robux.")
		chopInfo = info(chopBox, "Right now", "Waiting for a tree.")
	end

	local eggInfo, gardenInfo
	do
		local feedBox = section(eggTab, "Feeding", "apple")
		toggle(feedBox, "Auto Feed", "autoFeed", "Feeds the fruit in your bag to your egg. When this is off, no fruit is ever fed. Fruit you locked in your bag is never fed.")
		choice(feedBox, "Which Egg To Feed", "The best egg is the one furthest along. Share gives each egg a turn.", NAV.FEED, function()
			return STATE.feedEgg
		end, function(option)
			STATE.feedEgg = option
		end)
		pick(feedBox, "Fruit To Keep", "Fruit this good stays in your bag and is never fed. When the bag is full it feeds the weakest one.", PICKS.KEEP, "keepFruit")
		pick(feedBox, "Giant Fruit To Keep", "Giant fruit of this size and up stays in your bag.", PICKS.KEEP_GIANTS, "keepGiant")
		eggInfo = info(feedBox, "Your eggs", "Looking at your incubators.")
		local eggBox = section(eggTab, "Pen", "egg")
		toggle(eggBox, "Take And Place Eggs", "autoTake", "Moves a finished egg to your pen. The choices below say when it is finished.")
		pick(eggBox, "Take Out Plain Eggs", "Slow means its next level is more than 5 minutes away. Or pick the egg you want and it stays in until then.", PICKS.EGGS, "takePlain")
		pick(eggBox, "Take Out Mutated Eggs", "The same for eggs with a mutation or giant size, so a good one can keep growing.", PICKS.MUTATED_EGGS, "takeMutated")
		pick(eggBox, "Mutations Needed First", "A mutated egg stays in until it has this many. Giant counts as one.", PICKS.COUNTS, "takeCount")
		toggle(eggBox, "Auto Hatch", "autoHatch", "Hatches an egg in your pen the moment it is ready.")
		toggle(eggBox, "Equip Best Pets", "autoEquip", "Puts your highest earning pets out.")
		info(eggBox, "Hands off the eggs", "Ready eggs hatch on their own. The hub never steals an egg and never buys a Robux axe.")
	end

	do
		local petBox = section(eggTab, "Sell weak pets", "coins")
		toggle(petBox, "Sell Weak Pets", "autoSell", "Sells plain pets in your bag that earn less than every pet you have out. Mutated, giant and special pets are always kept. Sold pets are gone for good.")
		choice(petBox, "Sell Up To", "The rarest kind it may sell.", EXTRA.SELL, function()
			return STATE.sellTier
		end, function(option)
			STATE.sellTier = option
		end)
		local gardenBox = section(eggTab, "Mutation garden", "sprout")
		toggle(gardenBox, "Auto Garden", "autoGarden", "Unlocks your garden for 50 time points, plants a plain fruit and takes it out once it has a good mutation.")
		choice(gardenBox, "Take It Out At", "Mutations add up while the fruit stays in, so you can wait for a rare one. Rare ones can take days.", EXTRA.GARDEN, function()
			return STATE.gardenGoal
		end, function(option)
			STATE.gardenGoal = option
		end)
		gardenInfo = info(gardenBox, "In your garden", "Looking at your garden.")
		info(gardenBox, "Chance on each roll, before luck", table.concat(EXTRA.odds, "\n"))
		local primalBox = section(eggTab, "Primal Egg", "flame")
		toggle(primalBox, "Make Primal Eggs", "autoPrimal", "Keeps your weakest fruit of each mutation instead of feeding it. With all 17 and 5,000 time points it makes the egg at the altar.")
		toggle(primalBox, "Chop For The Primal Egg", "primalTrees", "Chops trees with a mutation you still need first. Use it together with Make Primal Eggs.")
	end

	do
		local bossBox = section(eventTab, "Bosses", "swords")
		toggle(bossBox, "Fight The Titan", "autoTitan", "Walks to the Titan when it appears, hits it with your axe and steps out of its attacks.")
		toggle(bossBox, "Chop The Giant Tree", "autoGiantTree", "Chops the Giant Tree in the lobby, stays for the drops and claims the present.")
		local xmasBox = section(eventTab, "Christmas (ends January 7)", "tree-pine")
		toggle(xmasBox, "Chocolate Trees First", "chocolateFirst", "Goes for Chocolate trees before any other. They drop the chocolate for the Christmas Shop.")
		toggle(xmasBox, "Free Christmas Spins", "autoSpin", "Walks to the Lucky Wheel and uses the spins you got for free. Never buys any.")
		toggle(xmasBox, "Christmas Trees And Gifts", "autoHoliday", "Chops the Christmas trees, picks up lost gifts and puts them in your pen.")
		toggle(xmasBox, "Open Holiday Gifts", "autoGifts", "Opens the gifts in your pen when their timer runs out. Never pays to skip it.")
		toggle(xmasBox, "Goblin", "autoGoblin", "Gives the goblin a key when you have one and collects 12 hours later. Never pays to skip it.")
		toggle(xmasBox, "Christmas Shop", "autoChristmasShop", "Spends chocolate on the axe, the reindeer and the base skin. Never Robux.")
		choice(xmasBox, "Buy This First", "The axe costs 100 chocolate and gives 2.1x strength. The reindeer costs 250 and gives 4x, more than any mount you can buy with cash.", { "Candy Cane Axe", "Christmas Reindeer" }, function()
			return STATE.shopFirst
		end, function(option)
			STATE.shopFirst = option
		end)
	end

	local upInfo
	do
		local upBox = section(upTab, "Cash and points", "dumbbell")
		toggle(upBox, "Auto Upgrades", "autoUpgrade", "Buys training, the next incubator and the pen with cash, and garden signs with time points.")
		pick(upBox, "Spend Cash On", "Strength first saves for the training level or trail that helps most, and only buys incubators and pen spots that are cheap next to it or really speed you up. Cheapest first buys anything you can afford.", NAV.SPEND, "spendFirst")
		upInfo = info(upBox, "Next buy", "Checking the signs on your plot.")
	end

	do
		local boostBox = section(upTab, "Strength boosts", "zap")
		toggle(boostBox, "Buy Axes", "autoAxes", "Buys the next axe with time points. Each one makes you stronger, up to 2.75x.")
		toggle(boostBox, "Buy Trails", "autoTrails", "Buys the best trail you can afford with cash. Trails speed up training.")
		toggle(boostBox, "Buy Mounts", "autoMounts", "Buys and rides a better mount when the shop has one you can afford with cash.")
		pick(boostBox, "Mounts To Buy", "Skips mounts below this rarity, so you can save up.", PICKS.MOUNTS, "mountTier")
	end

	local marketInfo, sellInfo, tradeInfo
	do
		local marketBox = section(marketTab, "Pets from other players", "store")
		toggle(marketBox, "Auto Buy Pets", "autoMarket", "Watches the player market and buys pets that earn a lot more than yours. Late players sell strong pets for a few time points. Good ones sell in seconds, so it can take a while. Never spends cash or Robux.")
		pick(marketBox, "Most To Pay", "The most time points it pays for one pet. You get 1 point a minute. Dearer pets are often far better and stay up longer.", EXTRA.market.MOST, "marketMost")
		pick(marketBox, "Points To Keep", "Never goes below this many time points, so you can save for an axe.", EXTRA.market.KEEP, "marketKeep")
		pick(marketBox, "Only Buy If It Gives", "How much your income has to go up. It counts the pet it would push out of your pen.", EXTRA.market.GAIN, "marketGain")
		marketInfo = info(marketBox, "Best pet for you", "Turn on Auto Buy Pets, or press the button below to look.")
		button(marketBox, "Look For Pets Now", "Shows the best pets you have the points for. Takes about a minute. This only looks, it buys nothing.", "search", function()
			task.spawn(EXTRA.market.look)
		end)
		local sellBox = section(marketTab, "Sell your old pets", "tag")
		toggle(sellBox, "Sell Pets For Points", "marketSell", "Puts pets you don't need up for sale, just under the cheapest pet that is as good. Collects your time points when they sell. Locked pets are never sold. The game takes a fee of 2% when it goes up for sale.")
		pick(sellBox, "Pets To Sell", "Weak pen pets are ones that give you less than 1% of your income.", EXTRA.market.WHAT, "marketSellWhat")
		sellInfo = info(sellBox, "Your sales", "Turn on Sell Pets For Points to start.")
		local tradeBox = section(marketTab, "Trade with a player", "handshake")
		if tradeBox then
			local made, list = pcall(function()
				return tradeBox:Dropdown({
					Title = "Player",
					Desc = "Who you want to trade with. Handy for sending things to your other account.",
					Values = EXTRA.trade.names(),
					Value = STATE.tradeWith,
					Callback = function(value)
						value = type(value) == "table" and (value.Title or value.Name) or value
						if type(value) == "string" and value ~= STATE.tradeWith then
							STATE.tradeWith = value
							saveConfig()
						end
					end,
				})
			end)
			local function refresh()
				if made and type(list) == "table" and running() and not windowGone then
					elevate()
					pcall(list.Refresh, list, EXTRA.trade.names())
				end
			end
			for _, signal in ipairs({ Players.PlayerAdded, Players.PlayerRemoving }) do
				local link
				link = signal:Connect(function()
					if not running() or windowGone then
						link:Disconnect()
						return
					end
					task.delay(0.5, refresh)
				end)
			end
		end
		button(tradeBox, "Ask To Trade", "Walks to that player and asks them.", "send", EXTRA.trade.request)
		toggle(tradeBox, "Accept Their Trades", "tradeAccept", "Says yes when the player you picked asks you. Everyone else still gets the normal question.")
		pick(tradeBox, "Put In For Me", "Fills your side with up to 8 things from your bag, best first. Locked ones stay out. You press Ready yourself.", EXTRA.trade.FILL, "tradeFill")
		toggle(tradeBox, "Take Free Stuff", "tradeReady", "Presses Ready for you, but only with the player you picked and only when you give nothing at all.")
		tradeInfo = info(tradeBox, "Is it a good trade?", "Open a trade and it compares both sides here.")
	end

	local indexInfo
	do
		local rewardBox = section(rewardTab, "Free stuff", "gift")
		toggle(rewardBox, "Auto Daily", "autoDaily", "Claims the daily gift when the game will give it.")
		toggle(rewardBox, "Auto Claim Index", "autoIndex", "Claims the cash and base skin the moment you have found every pet on an index page.")
		toggle(rewardBox, "Wear Best Base Skin", "bestSkin", "Puts on the base skin with the fastest hatching you own. This changes how your base looks.")
		indexInfo = info(rewardBox, "Your index", "Looking at your index.")
		toggle(rewardBox, "Auto Quests", "autoQuests", "Claims a quest as soon as the bar is full.")
		info(rewardBox, "Comes with Auto Daily", "The free chest, the free Moon Egg and offline cash. Robux buttons are never pressed.")
		toggle(rewardBox, "Auto Redeem Codes", "autoCodes", "Uses each known code once, one after another while you train, so no boost is wasted.")
		button(rewardBox, "Redeem All Codes", "Tries every known code. Most give 2x strength and cash for 10 minutes, so use it while you farm.", "ticket", function()
			task.spawn(function()
				notify("Codes", STATE.redeemAll())
			end)
		end)
		pcall(function()
			rewardBox:Input({
				Title = "Redeem A Code",
				Desc = "Sends it from here. You do not have to open the shop.",
				Placeholder = "Type a code, then press Enter",
				Callback = function(value)
					if type(value) ~= "string" or value == "" then
						return
					end
					task.spawn(function()
						notify("Code " .. value, STATE.redeemCode(value))
					end)
				end,
			})
		end)
	end

	do
		local clientBox = section(playerTab, "Performance & AFK", "cpu")
		toggle(clientBox, "Anti AFK", "antiAfk", "Stops Roblox's 20 minute kick while you leave this running.")
		toggle(clientBox, "Potato Mode", "fpsBoost", "For phones and slow PCs. Lowest graphics for a smoother game. Turn off to get it all back.")
		toggle(clientBox, "AFK Black Screen", "disable3d", "Black screen with your stats while you AFK, so your device runs cool. The hub still opens on top.")
		local moveBox = section(playerTab, "Getting around", "footprints")
		choice(moveBox, "Walk Or Teleport", "Walk goes everywhere on foot. Teleport presses the game's own Base and Farm buttons when that is quicker.", { "Walk", "Teleport" }, function()
			return STATE.travelMode
		end, function(option)
			STATE.travelMode = option
		end)
		info(moveBox, "Is Teleport safe?", "It uses the game's own buttons, so the server moves you. The game does not allow it with fruit in your hands, so the hub always runs out of the forest on foot.")
		local serverBox = section(playerTab, "Server", "server")
		info(serverBox, "This Server", "Job " .. string.sub(game.JobId, 1, 8) .. "...  ·  Place " .. tostring(game.PlaceId))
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
			return STATE.windTheme or "Zinoos"
		end, function(option)
			STATE.windTheme = option
			pcall(WindUI.SetTheme, WindUI, option)
		end)
		choice(lookBox, "Menu Size", nil, SIZE_OPTIONS, function()
			return STATE.hubSize or "Normal"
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
		toggle(lookBox, "Status Card", "statusCard", "A small card on your screen with what the hub is doing, the tree's health and your egg. Drag it where you like.")
		toggle(lookBox, "Start Hidden", "hideOnStart", "Loads with the menu closed. The Zinoos button and the open key still bring it up.")
		toggle(lookBox, "Streamer Mode", "streamerMode", "Hides your name on this menu. Turn it off and on again after a reload to apply.")
		choice(lookBox, "Hide Everything Key (PC)", "For recording. Hides the whole hub, the Zinoos button and notifications. Press again to bring it back. Phone: tap the top-right corner 3 times.", HIDE_KEYS, function()
			return recording.key
		end, function(option)
			recording.key = option
			recording.save()
		end)
		pcall(function()
			lookBox:Toggle({
				Title = "Start Fully Hidden",
				Desc = "Every Zinoos hub loads with nothing on screen until you press the Hide Everything key. Applies to all games.",
				Value = recording.startHidden == true,
				Callback = function(value)
					recording.startHidden = value == true
					recording.save()
				end,
			})
		end)
		toggle(lookBox, "Hub Notifications", "notifications")

		do
			-- The Config page every Zinoos hub shares (shared/Kit.luau).
			local kit = getgenv().ZinoosKit
			local configTab = Window:Tab({ Title = "Config", Icon = "save" })
			if type(kit) == "table" then
				kit.page({
					game = "ChopATree",
					path = CONFIG_PATH,
					save = saveConfig,
					ask = confirm,
					say = function(title, text)
						-- You pressed a button, so this shows with notifications off too.
						local on = STATE.notifications
						STATE.notifications = true
						pcall(function()
							notify(title, text)
						end)
						STATE.notifications = on
					end,
					section = function(title, icon)
						return section(configTab, title, icon)
					end,
				})
			else
				info(section(configTab, "Config", "save"), "Not loaded", "The config page could not load. Execute the hub again.")
			end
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
				task.defer(shutdown)
			end)
		end)
	end

	pcall(Window.SelectTab, Window, 1)
	pcall(function()
		if Window.Open then
			Window:Open()
		end
		local frame = Window.UIElements and Window.UIElements.Main
		if typeof(frame) == "Instance" and frame:IsA("GuiObject") then
			frame.Visible = true
		end
	end)
	local sessionStarted = os.time()
	local function clockText(seconds)
		seconds = math.max(0, math.floor(tonumber(seconds) or 0))
		if seconds >= 3600 then
			return string.format("%d:%02d:%02d", math.floor(seconds / 3600), math.floor(seconds / 60) % 60, seconds % 60)
		end
		return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
	end
	task.spawn(function()
		while running() and not windowGone do
			local board = STATE.board or {}
			pcall(function()
				setTitle(overview, tostring(STATE.status or "Running"))
				setInfo(overview, string.format("%s\n%s   +%s/s   ·   Strength %s\n%s   ·   Training Lv %s, next %s\nTime points %s   ·   Session %s", board.detail or "Running", board.cash or "$0", board.income or "$0", board.force or "0", board.zone or "", board.training or "1", board.trainPrice or "$0", board.points or "0", clockText(os.time() - sessionStarted)))
				setInfo(activityInfo, #STATE.activity > 0 and table.concat(STATE.activity, "\n") or "Waiting for the next thing the hub does.")
				setInfo(chopInfo, (board.detail or "Waiting") .. (STATE.zoneText and "\n" .. STATE.zoneText or ""))
				setInfo(eggInfo, STATE.eggText or "Looking at your incubators.")
				setInfo(marketInfo, STATE.marketText or "Turn on Auto Buy Pets, or press the button below to look.")
				setInfo(sellInfo, on("marketSell") and (STATE.sellText or "Checking what your pets are worth.") or "Turn on Sell Pets For Points to start.")
				setInfo(tradeInfo, STATE.tradeText or "Open a trade and it compares both sides here.")
				setInfo(indexInfo, STATE.indexText or "Looking at your index.")
				setInfo(gardenInfo, STATE.gardenText or "Looking at your garden.")
				setInfo(upInfo, string.format("%s\nTraining is Lv %s, the next one costs %s.\nYou have %s and %s time points.", STATE.saveText or "Buying whatever you can afford", board.training or "1", board.trainPrice or "$0", board.cash or "$0", board.points or "0"))
			end)
			task.wait(1)
		end
	end)

	if STATE.hideOnStart == true then
		for _, delay in ipairs({ 0.8, 1.6, 3 }) do
			task.delay(delay, function()
				if windowGone or not running() then
					return
				end
				local frame = Window.UIElements and Window.UIElements.Main
				if typeof(frame) == "Instance" and frame.Parent and frame:IsA("GuiObject") and frame.Visible then
					pcall(Window.Close, Window)
				end
			end)
		end
	end
end

if running() then
	-- Loading right as you join can trip the menu up. Give it another go.
	for try = 1, 3 do
		local ok, err = xpcall(installHub, debug.traceback)
		if ok or not running() then
			break
		end
		warn("[Zinoos hub] " .. tostring(err))
		task.wait(try * 1.5)
	end
end

task.delay(8, function()
	if running() and STATE.autoChop and not STATE.autoFeed then
		STATE.say("Auto Feed is off", "Fruit stays in your bag. Turn it on in Eggs to feed your egg")
	end
end)
