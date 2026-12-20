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
	antiAfk = true,
	notifications = true,
	hideOnStart = false,
	streamerMode = false,
	hubSize = "Normal",
	toggleKey = "RightControl",
	windTheme = "Zinoos",
	activity = {},
	status = "Running",
	detail = "Starting",
	board = {},
	version = "1.3.0",
}
genv.ZinoosEggState = STATE

local CONFIG_PATH = "ZinoosHub/ChopATree_" .. tostring(LocalPlayer.UserId) .. ".json"
local FLAG_KEYS = {
	AutoChop = "autoChop",
	AutoUpgrade = "autoUpgrade",
	AutoHatch = "autoHatch",
	AutoEquip = "autoEquip",
	AutoDaily = "autoDaily",
	AutoQuests = "autoQuests",
	AutoTrain = "autoTrain",
	AutoFeed = "autoFeed",
	AntiAfk = "antiAfk",
	Notifications = "notifications",
	HideOnStart = "hideOnStart",
	StreamerMode = "streamerMode",
}
local TEXT_KEYS = {
	HubSize = "hubSize",
	ToggleKey = "toggleKey",
	WindTheme = "windTheme",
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
		for key, field in pairs(TEXT_KEYS) do
			if type(saved[key]) == "string" and saved[key] ~= "" then
				STATE[field] = saved[key]
			end
		end
	end
end

local function saveConfig()
	if typeof(writefile) ~= "function" then
		return
	end
	local payload = {}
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
readConfig()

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
	local results = { pcall(item.InvokeServer, item, ...) }
	elevate()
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

local function bestZoneIndex()
	local have = force()
	local best = 1
	local count = type(Trees.Zones) == "table" and #Trees.Zones or 0
	for index = 1, count do
		if Trees.recommendedForce(index) <= have then
			best = index
		end
	end
	return best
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

local currentTree = nil
local function pickTree()
	if currentTree and currentTree.Parent and currentTree:GetAttribute("State") == "Standing" and (tonumber(currentTree:GetAttribute("Health")) or 0) > 0 then
		return currentTree
	end
	currentTree = nil
	local root = rootPart()
	local bestIndex = bestZoneIndex()
	for index = bestIndex, 1, -1 do
		local list = standingTrees(index)
		local nearest, dist
		for _, tree in ipairs(list) do
			local gap = root and (tree:GetPivot().Position - root.Position).Magnitude or 0
			if not dist or gap < dist then
				nearest, dist = tree, gap
			end
		end
		if nearest then
			currentTree = nearest
			return nearest
		end
	end
	return nil
end

local function standNear(tree)
	local root = rootPart()
	local character = LocalPlayer.Character
	if not root or not character then
		return false
	end
	local pivot = tree:GetPivot().Position
	local flat = Vector3.new(root.Position.X - pivot.X, 0, root.Position.Z - pivot.Z)
	if flat.Magnitude <= 9 then
		return true
	end
	local dir = flat.Magnitude > 1 and flat.Unit or Vector3.new(0, 0, 1)
	local radius = tonumber(tree:GetAttribute("TrunkRadius")) or 3
	local stand = pivot + dir * (radius + 5)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }
	local hit = Workspace:Raycast(stand + Vector3.new(0, 30, 0), Vector3.new(0, -80, 0), params)
	local feet = hit and hit.Position or Vector3.new(stand.X, pivot.Y + 3, stand.Z)
	local hip = root.Size.Y / 2 + 2
	character:PivotTo(CFrame.lookAt(feet + Vector3.new(0, hip, 0), Vector3.new(pivot.X, feet.Y + hip, pivot.Z)))
	return true
end

local pauseChopUntil = 0

local function standOn(part)
	local character = LocalPlayer.Character
	local root = rootPart()
	if not character or not root or not part then
		return
	end
	local pivot = part:GetPivot().Position
	character:PivotTo(CFrame.new(pivot.X, pivot.Y + 4, pivot.Z + 3))
end

local function nextZoneNeed()
	local have = force()
	local count = type(Trees.Zones) == "table" and #Trees.Zones or 0
	for index = 1, count do
		local need = Trees.recommendedForce(index)
		if type(need) == "number" and need > have then
			local def = Trees.Zones[index]
			return need, def and def.Name or ("Zone " .. index)
		end
	end
	return nil, nil
end

local function stepTrain()
	local plot = myPlot()
	local base = plot and plot:FindFirstChild("Base")
	local training = base and base:FindFirstChild("Training")
	local log = training and training:FindFirstChild("TrainingLog")
	local spot = training and training:FindFirstChild("TrainingSpot")
	local character = LocalPlayer.Character
	if not log or not spot or not character or not spot:IsA("BasePart") then
		STATE.detail = "Waiting for a tree to grow back"
		return
	end
	equipAxe()
	local root = rootPart()
	if not root or (root.Position - spot.Position).Magnitude > 6 then
		character:PivotTo(CFrame.lookAt(spot.Position + Vector3.new(0, 4, 0), log:GetPivot().Position))
	end
	local held = character:FindFirstChildOfClass("Tool")
	if held and CollectionService:HasTag(held, "EggGameAxe") then
		fire("TreeChop", log)
	end
	local need, name = nextZoneNeed()
	if need then
		STATE.detail = string.format("Training for %s (%s / %s strength)", name, tostring(math.floor(force())), tostring(math.floor(need)))
	else
		STATE.detail = "Training, every zone is already open"
	end
end

local function heldFruit()
	local character = LocalPlayer.Character
	local held = character and character:FindFirstChildOfClass("Tool")
	if held and type(held:GetAttribute("Fruit")) == "string" then
		return held
	end
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
	for _, tool in ipairs(backpack and backpack:GetChildren() or {}) do
		if tool:IsA("Tool") and type(tool:GetAttribute("Fruit")) == "string" then
			if humanoid then
				humanoid:EquipTool(tool)
			end
			return tool
		end
	end
	return nil
end

local function ownFruit()
	local folder = Workspace:FindFirstChild("GroundFruits")
	local root = rootPart()
	local best, gap
	for _, fruit in ipairs(folder and folder:GetChildren() or {}) do
		if fruit:IsA("Model") and fruit:GetAttribute("OnlyFor") == LocalPlayer.UserId then
			local distance = root and (fruit:GetPivot().Position - root.Position).Magnitude or 0
			if not gap or distance < gap then
				best, gap = fruit, distance
			end
		end
	end
	return best
end

local function stepFruit()
	if os.clock() < pauseChopUntil then
		return
	end
	local tool = heldFruit()
	if tool then
		local plot = myPlot()
		local prompt = plot and plot:FindFirstChild("EggPrompt", true)
		if prompt and prompt:IsA("ProximityPrompt") and typeof(fireproximityprompt) == "function" then
			pauseChopUntil = os.clock() + 2
			standOn(prompt)
			fireproximityprompt(prompt)
			STATE.detail = "Feeding " .. tostring(tool:GetAttribute("Fruit")) .. " to the egg"
		end
		return
	end
	local fruit = ownFruit()
	local prompt = fruit and fruit:FindFirstChildWhichIsA("ProximityPrompt", true)
	if fruit and prompt and typeof(fireproximityprompt) == "function" then
		pauseChopUntil = os.clock() + 1.6
		standOn(fruit)
		fireproximityprompt(prompt)
		STATE.detail = "Picking up " .. tostring(fruit:GetAttribute("Fruit") or fruit.Name)
	end
end

local function stepChop()
	if os.clock() < pauseChopUntil then
		return
	end
	local tree = pickTree()
	if not tree then
		if STATE.autoTrain == true then
			stepTrain()
		else
			STATE.detail = "Waiting for a tree to grow back"
		end
		return
	end
	local zone = tonumber(tree:GetAttribute("Zone")) or bestZoneIndex()
	local def = Trees.Zones[zone]
	STATE.detail = string.format("Chopping %s (%s, strength %s)", tree:GetAttribute("Fruit") or (def and def.Fruit) or "a tree", def and def.Name or ("zone " .. zone), tostring(math.floor(force())))
	equipAxe()
	standNear(tree)
	local character = LocalPlayer.Character
	local held = character and character:FindFirstChildOfClass("Tool")
	if held and CollectionService:HasTag(held, "EggGameAxe") then
		fire("TreeChop", tree)
	end
end

local boughtAt = {}
local function canSpend(key, price)
	price = tonumber(price) or -1
	if price < 0 or cash() < price then
		return false
	end
	if os.clock() - (boughtAt[key] or 0) < 6 then
		return false
	end
	return true
end

local function markBuy(key, text)
	boughtAt[key] = os.clock()
	STATE.detail = text
end

local function stepUpgrade()
	local plot = myPlot()
	if not plot then
		return
	end
	local training = plot:FindFirstChild("TrainingSign", true)
	if training and training:GetAttribute("Kind") == "Training" then
		local price = training:GetAttribute("Price")
		if canSpend("train", price) then
			fire("TrainUpgrade")
			markBuy("train", string.format("Upgraded training ($%s)", tostring(price)))
			return
		end
	end
	for _, sign in ipairs(plot:GetDescendants()) do
		local price = sign:GetAttribute("Price")
		local slot = sign:GetAttribute("Slot")
		local kind = sign:GetAttribute("Kind")
		if slot ~= nil and price ~= nil and kind ~= "Training" and kind ~= "Pen" and kind ~= "Speed" and kind ~= "Luck" and canSpend("slot" .. tostring(slot), price) then
			fire("UpgradeIncubator", slot)
			markBuy("slot" .. tostring(slot), string.format("Incubator %s ($%s)", tostring(slot), tostring(price)))
			return
		end
	end
	local pen = plot:FindFirstChild("PenSign", true)
	if pen and pen:GetAttribute("Kind") == "Pen" and canSpend("pen", pen:GetAttribute("Price")) then
		fire("UpgradePen")
		markBuy("pen", "Upgraded the pen")
		return
	end
	for _, sign in ipairs(plot:GetDescendants()) do
		local kind = sign:GetAttribute("Kind")
		if (kind == "Speed" or kind == "Luck") and sign:GetAttribute("Locked") ~= true and canSpend("garden" .. tostring(kind), sign:GetAttribute("Price")) then
			local points = tonumber(LocalPlayer:GetAttribute("TimePoints")) or 0
			local price = tonumber(sign:GetAttribute("Price")) or 0
			if points < price then
				return
			end
			local nextLevel = (tonumber(sign:GetAttribute("Level")) or 0) + 1
			local unlocking = sign:GetAttribute("Unlock") == true
			local board = sign:FindFirstChild("Board") or sign
			pauseChopUntil = os.clock() + 2.5
			standOn(board)
			invoke("Garden", "HoldBegin", unlocking and "Unlock" or kind, nextLevel)
			task.wait(1.15)
			if not running() then
				return
			end
			local bought
			if unlocking then
				bought = invoke("Garden", "Unlock", kind, nextLevel)
			else
				bought = invoke("Garden", "Upgrade", kind, nextLevel)
			end
			if bought == true then
				markBuy("garden" .. tostring(kind), string.format("Garden %s to level %d", tostring(kind), nextLevel))
			end
			return
		end
	end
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
	if os.clock() - lastEquip < 15 then
		return
	end
	lastEquip = os.clock()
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

local function money(amount)
	local value = tonumber(amount) or 0
	local suffixes = { "", "K", "M", "B", "T", "Qd", "Qn" }
	local index = 1
	local sign = value < 0 and "-" or ""
	value = math.abs(value)
	while value >= 1000 and index < #suffixes do
		value /= 1000
		index += 1
	end
	if index == 1 then
		return sign .. "$" .. tostring(math.floor(value))
	end
	return string.format("%s$%.1f%s", sign, value, suffixes[index])
end

local function refreshBoard()
	local plot = myPlot()
	local training = plot and plot:FindFirstChild("TrainingSign", true)
	local zone = bestZoneIndex()
	local def = type(Trees.Zones) == "table" and Trees.Zones[zone]
	STATE.board = {
		cash = money(cash()),
		income = money(LocalPlayer:GetAttribute("IncomePerSecond")),
		force = tostring(math.floor(force())),
		zone = def and def.Name or ("Zone " .. tostring(zone)),
		fruit = def and def.Fruit or "",
		training = tostring(training and training:GetAttribute("Level") or 1),
		trainPrice = money(training and training:GetAttribute("Price")),
		points = tostring(math.floor(tonumber(LocalPlayer:GetAttribute("TimePoints")) or 0)),
		detail = STATE.detail ~= "" and STATE.detail or "Running",
	}
end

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
	for _, quest in ipairs(list) do
		if type(quest) == "table" and quest.done ~= true and (tonumber(quest.p) or 0) >= (tonumber(quest.g) or 1) then
			fire("ClaimQuest", quest.id)
			STATE.detail = "Claimed quest " .. tostring(quest.id)
			return
		end
	end
end

local runtime = { connections = {}, cleanups = {} }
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

local indexAt = {}
local lastGift = 0
local lastOffline = 0
local function stepRewards()
	if LocalPlayer:GetAttribute("FreeGiftClaimed") ~= true and os.clock() - lastGift > 15 then
		lastGift = os.clock()
		fire("FreeGift", "claim")
		noteActivity("Claiming the free gift")
	end
	local claimed = {}
	for _, id in ipairs(jsonList("IndexClaimed")) do
		claimed[tostring(id)] = true
	end
	for _, id in ipairs(jsonList("IndexFound")) do
		local key = tostring(id)
		if key ~= "" and not claimed[key] and os.clock() - (indexAt[key] or 0) > 25 then
			indexAt[key] = os.clock()
			fire("ClaimIndex", key)
			STATE.detail = "Claiming " .. key .. " from the index"
			return
		end
	end
	if os.clock() - lastOffline > 90 then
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
	if result == true or result == "ok" or extra == true then
		return "Redeemed"
	end
	return tostring(extra or result or "That code was not accepted")
end

local function pulseAntiAfk()
	if not running() or STATE.antiAfk ~= true then
		return
	end
	pcall(function()
		local virtual = game:GetService("VirtualUser")
		virtual:CaptureController()
		virtual:ClickButton2(Vector2.new())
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

task.spawn(function()
	while running() do
		if STATE.autoChop == true then
			local ok, err = pcall(stepChop)
			if not ok then
				STATE.detail = "Chop: " .. tostring(err)
			end
		end
		task.wait(0.4)
	end
end)

task.spawn(function()
	while running() do
		if STATE.autoUpgrade == true then
			pcall(stepUpgrade)
		end
		if STATE.autoHatch == true then
			pcall(stepHatch)
		end
		if STATE.autoEquip == true then
			pcall(stepEquip)
		end
		if STATE.autoDaily == true then
			pcall(stepDaily)
		end
		if STATE.autoQuests == true then
			pcall(stepQuests)
		end
		if STATE.autoFeed == true then
			pcall(stepFruit)
		end
		pcall(stepRewards)
		pcall(refreshBoard)
		if STATE._noted ~= STATE.detail then
			STATE._noted = STATE.detail
			noteActivity(STATE.detail)
		end
		STATE.status = "Running"
		task.wait(2)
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
local RECOMMENDED = { autoChop = true, autoTrain = true, autoFeed = true, autoUpgrade = true, autoHatch = true, autoEquip = true, autoDaily = true, autoQuests = true, antiAfk = true, notifications = true }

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
					saveConfig()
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
	local upTab = Window:Tab({ Title = "Upgrades", Icon = "trending-up" })
	local rewardTab = Window:Tab({ Title = "Rewards", Icon = "gift" })
	local playerTab = Window:Tab({ Title = "Player", Icon = "user" })
	local settingsTab = Window:Tab({ Title = "Settings", Icon = "settings" })

	local overview = card(homeTab, "Starting", "Loading your plot...", "activity", Color3.fromHex("#8268FF"), {
		{
			Title = "Recommended Settings",
			Icon = "sparkles",
			Callback = function()
				confirm("Use the recommended settings?", "Turns on chopping, cash upgrades, hatching, pets, the daily, quests and Anti AFK. Your look settings stay as they are.", function()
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
	button(homeTab, "Start / Stop Chopping", "Turns Auto Chop on or off", "power", function()
		STATE.autoChop = STATE.autoChop ~= true
		saveConfig()
		notify(STATE.autoChop and "Auto Chop on" or "Auto Chop off", "")
		rebuildMenu()
	end)
	local activityInfo = card(homeTab, "Activity", "Waiting for the next thing the hub does.", "list", Color3.fromHex("#5b4bb5"))

	local chopInfo
	do
		local chopBox = section(chopTab, "Trees", "axe")
		toggle(chopBox, "Auto Chop", "autoChop", "Walks to the highest zone your strength can fell and chops every standing tree there. Drops back a zone when those trees are down.")
		toggle(chopBox, "Auto Train", "autoTrain", "When those trees are down, hits your training log. That is what raises strength. The next zone opens when you reach its number.")
		chopInfo = info(chopBox, "This swing", "Waiting for a tree.")
	end

	do
		local eggBox = section(eggTab, "Pen", "egg")
		toggle(eggBox, "Auto Hatch", "autoHatch", "Hatches an egg in your pen the moment it is ready.")
		toggle(eggBox, "Equip Best Pets", "autoEquip", "Puts your highest earning pets out.")
		toggle(eggBox, "Auto Feed", "autoFeed", "Picks up your fruit and feeds it to the egg. That is the zone quest on the screen.")
		info(eggBox, "Hands off the eggs", "Ready eggs hatch on their own. The hub never steals an egg and never buys a Robux axe.")
	end

	local upInfo
	do
		local upBox = section(upTab, "Cash and points", "dumbbell")
		toggle(upBox, "Auto Upgrades", "autoUpgrade", "Buys training, the next incubator and the pen with cash. Garden speed is bought with time points, and only when you have enough.")
		upInfo = info(upBox, "Next buy", "Checking the signs on your plot.")
	end

	do
		local rewardBox = section(rewardTab, "Free stuff", "gift")
		toggle(rewardBox, "Auto Daily", "autoDaily", "Claims the daily gift when the game will give it.")
		toggle(rewardBox, "Auto Quests", "autoQuests", "Claims a quest as soon as the bar is full.")
		info(rewardBox, "Also claimed for you", "The free chest, any index reward you have unlocked, and offline cash. Robux buttons are never pressed.")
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

		local configBox = section(settingsTab, "Config", "save")
		info(configBox, "Saving", "Changes save automatically for this Roblox account. To use the same settings on another account, copy your config and import it there.")
		button(configBox, "Save Now", nil, "save", function()
			saveConfig()
			notify("Saved", "Settings saved for this account")
		end)
		do
			-- Share your settings with another account: copy a code here, paste it there.
			local shareTag = "ZINOOS-ChopATree:"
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
				setInfo(chopInfo, board.detail or "Waiting")
				setInfo(upInfo, string.format("Training Lv %s is next at %s.\nYou have %s and %s time points.", board.training or "1", board.trainPrice or "$0", board.cash or "$0", board.points or "0"))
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
	local ok, err = xpcall(installHub, debug.traceback)
	if not ok then
		warn("[Zinoos hub] " .. tostring(err))
	end
end
