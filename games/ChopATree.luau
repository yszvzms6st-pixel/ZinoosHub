-- Zinoos hub for Chop a Tree and Grow an Egg.
-- Chops the best tree your strength can fell, then spends cash on training,
-- incubators and the pen. Never spends Robux and never steals an egg.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local CollectionService = game:GetService("CollectionService")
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
	status = "Starting",
	detail = "Starting",
	board = {},
	version = "1.1.0",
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

local function stepChop()
	if os.clock() < pauseChopUntil then
		return
	end
	local tree = pickTree()
	if not tree then
		STATE.detail = "Waiting for a tree to grow back"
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
		pcall(refreshBoard)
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
		HideSearchBar = small,
		ScrollBarEnabled = true,
		AutoScale = true,
		ToggleKey = Enum.KeyCode.RightControl,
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
	if not Window then
		return
	end
	hubCleanup(function()
		pcall(Window.Destroy, Window)
	end)
	pcall(Window.Tag, Window, { Title = "v" .. STATE.version, Color = Color3.fromHex("#8268FF") })

	local hidden = false
	local function applyHide()
		for _, name in ipairs({ "ScreenGui", "NotificationGui", "DropdownGui", "TooltipGui" }) do
			local layer = WindUI[name]
			if typeof(layer) == "Instance" and layer:IsA("ScreenGui") then
				pcall(function()
					layer.Enabled = not hidden
				end)
			end
		end
	end
	table.insert(runtime.connections, UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not running() then
			return
		end
		if input.KeyCode == Enum.KeyCode.End then
			hidden = not hidden
			applyHide()
		end
	end))

	local function section(tab, title, icon)
		local ok, box = pcall(function()
			return tab:Section({ Title = title, Icon = icon, Box = true, Opened = true })
		end)
		return ok and type(box) == "table" and box or nil
	end
	local function toggle(box, title, field, desc)
		if type(box) ~= "table" then
			return
		end
		pcall(function()
			box:Toggle({
				Title = title,
				Desc = desc,
				Value = STATE[field] == true,
				Callback = function(value)
					STATE[field] = value == true
					saveConfig()
				end,
			})
		end)
	end
	local function card(parent, title, text, color)
		if type(parent) ~= "table" then
			return nil
		end
		local ok, paragraph = pcall(function()
			return parent:Paragraph({
				Title = title,
				Desc = text,
				Color = color,
				Image = "activity",
				ImageSize = 22,
			})
		end)
		return ok and type(paragraph) == "table" and paragraph or nil
	end

	local homeTab = Window:Tab({ Title = "Home", Icon = "house" })
	local chopTab = Window:Tab({ Title = "Chop", Icon = "axe" })
	local eggTab = Window:Tab({ Title = "Eggs", Icon = "egg" })
	local upTab = Window:Tab({ Title = "Upgrades", Icon = "trending-up" })
	local settingsTab = Window:Tab({ Title = "Settings", Icon = "settings" })

	local nowCard = card(homeTab, "Chop a Tree", "Loading your plot...", Color3.fromHex("#8268FF"))
	local statsCard = card(homeTab, "Your plot", "Cash, strength and the zone you can fell.", Color3.fromHex("#5b4bb5"))

	local chopBox = section(chopTab, "Trees", "tree-deciduous")
	toggle(chopBox, "Auto Chop", "autoChop", "Goes to the highest zone your strength can finish and chops every standing tree there. Drops back a zone when those trees are down.")
	local chopCard = card(chopBox, "This swing", "Waiting for a tree.", Color3.fromHex("#8268FF"))

	local eggBox = section(eggTab, "Pen", "egg")
	toggle(eggBox, "Auto Hatch", "autoHatch", "Hatches an egg in your pen the moment it is ready.")
	toggle(eggBox, "Equip Best Pets", "autoEquip", "Puts your highest earning pets out.")
	toggle(eggBox, "Auto Daily", "autoDaily", "Claims the daily gift when the game will give it.")
	toggle(eggBox, "Auto Quests", "autoQuests", "Claims a quest as soon as the bar is full.")

	local upBox = section(upTab, "Cash and points", "dumbbell")
	toggle(upBox, "Auto Upgrades", "autoUpgrade", "Buys training, the next incubator and the pen with cash. Garden speed is bought with time points, and only when you have enough. Robux buttons are never pressed.")
	local upCard = card(upBox, "Next buy", "Checking the signs on your plot.", Color3.fromHex("#8268FF"))

	local setBox = section(settingsTab, "Menu", "settings")
	card(setBox, "Keys", "Right Control opens this menu. End hides the whole hub and brings it back. Your toggles save on this account.", Color3.fromHex("#5b4bb5"))

	task.spawn(function()
		while running() do
			local board = STATE.board or {}
			pcall(function()
				if nowCard and nowCard.SetDesc then
					nowCard:SetDesc(board.detail or "Running")
				end
				if statsCard and statsCard.SetDesc then
					statsCard:SetDesc(string.format("%s   +%s/s\nStrength %s   %s\nTraining Lv %s, next %s\nTime points %s", board.cash or "$0", board.income or "$0", board.force or "0", board.zone or "", board.training or "1", board.trainPrice or "$0", board.points or "0"))
				end
				if chopCard and chopCard.SetDesc then
					chopCard:SetDesc(board.detail or "Waiting")
				end
				if upCard and upCard.SetDesc then
					upCard:SetDesc(string.format("Training Lv %s is next at %s. You have %s and %s time points.", board.training or "1", board.trainPrice or "$0", board.cash or "$0", board.points or "0"))
				end
			end)
			task.wait(1)
		end
	end)
end


if running() then
	task.spawn(installHub)
end
