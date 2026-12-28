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
	mutatedFirst = false,
	autoGifts = false,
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
	version = "1.5.0",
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
	AutoTake = "autoTake",
	ChocolateFirst = "chocolateFirst",
	AutoSpin = "autoSpin",
	AutoAxes = "autoAxes",
	AutoTrails = "autoTrails",
	AutoMounts = "autoMounts",
	AutoPops = "autoPops",
	MutatedFirst = "mutatedFirst",
	AutoGifts = "autoGifts",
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

-- Getting around ------------------------------------------------------------
-- Everything is done on foot, one job at a time, with short pauses between
-- jobs. The game's own Travel button is only used to get unstuck.
local PathfindingService = game:GetService("PathfindingService")
local GameZones = require(ReplicatedStorage.EggGame.Zones)
local GameConfig = require(ReplicatedStorage.EggGame.Config)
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
		local points = route(root.Position, goal)
		points = giveRoom(points)
		if stuckCount == 0 then
			points = straighten(points)
		end
		local index = 2
		local lastSpot, lastCheck = root.Position, os.clock()
		while running() and os.clock() < deadline do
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
					humanoid.Jump = true
					humanoid:MoveTo(root.Position - root.CFrame.LookVector * 5 + root.CFrame.RightVector * dice:NextNumber(-6, 6))
					task.wait(0.6)
					break
				end
				lastSpot, lastCheck = root.Position, os.clock()
			end
			task.wait()
		end
		if stuckCount >= 6 and not carrying() then
			-- Wedged into something: use the game's own Base button.
			stuckCount = 0
			fire("Travel", "Base")
			task.wait(2)
			return false
		end
	end
	return false
end

-- Holds a prompt for as long as a player would have to.
local function holdPrompt(prompt)
	if not prompt or not prompt.Enabled then
		return false
	end
	prompt:InputHoldBegin()
	task.wait(prompt.HoldDuration + dice:NextNumber(0.1, 0.35))
	prompt:InputHoldEnd()
	return true
end

local function findTool(attribute)
	local character = LocalPlayer.Character
	local held = character and character:FindFirstChildOfClass("Tool")
	if held and held:GetAttribute(attribute) ~= nil then
		return held, true
	end
	local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
	for _, tool in ipairs(backpack and backpack:GetChildren() or {}) do
		if tool:IsA("Tool") and tool:GetAttribute(attribute) ~= nil then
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
	local best = bestZoneIndex()
	if STATE.chocolateFirst == true then
		for index = best, 1, -1 do
			for _, tree in ipairs(standingTrees(index)) do
				if isUp(tree) and string.find(tostring(tree:GetAttribute("Mutation")), "Chocolate", 1, true) then
					return tree
				end
			end
		end
	end
	if STATE.mutatedFirst == true then
		for index = best, wantsMutation() and 1 or best, -1 do
			local pick, top
			for _, tree in ipairs(standingTrees(index)) do
				if isUp(tree) then
					local worth = mutationWorth(tree)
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
	-- Older zones give a fraction of the XP, so with training on the time is
	-- better spent getting stronger.
	local lowest = STATE.autoTrain == true and best or 1
	for index = best, lowest, -1 do
		local nearest, gap
		for _, tree in ipairs(standingTrees(index)) do
			if isUp(tree) then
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
	local tree = pickTree()
	if not tree then
		return false
	end
	local def = Trees.Zones[tonumber(tree:GetAttribute("Zone")) or 1]
	local name = tostring(tree:GetAttribute("Fruit") or (def and def.Fruit) or "a")
	local function wanted()
		return STATE.autoChop == true and isUp(tree)
	end
	STATE.detail = "Walking to " .. name .. " tree"
	local reach = (tonumber(tree:GetAttribute("TrunkRadius")) or 3) + dice:NextNumber(3.5, 5)
	if not walkTo(tree:GetPivot().Position, reach, 90, wanted) then
		return true
	end
	local spot = tree:GetPivot().Position
	local axe = equipAxe()
	pause(0.2, 0.5)
	STATE.detail = string.format("Chopping %s (%s)", name, def and def.Name or "the forest")
	local started = os.clock()
	while running() and wanted() and os.clock() - started < 60 do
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
		pause(0.36, 0.55)
	end
	if not isUp(tree) and os.clock() - started < 60 then
		table.insert(felled, { at = spot, when = Workspace:GetServerTimeNow() })
		if #felled > 12 then
			table.remove(felled, 1)
		end
		fruitDue = os.clock() + 3
	end
	return true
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
		STATE.detail = string.format("Training for %s (%s / %s strength)", name, tostring(math.floor(force())), tostring(math.floor(need)))
	else
		STATE.detail = "Training, every zone is already open"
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
		return STATE.autoTrain == true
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

local function panelPrompt(item)
	return item.ControlPanel:FindFirstChild("EggPrompt", true)
end

local function walkHome(what, keepGoing)
	local list = incubators()
	local target = list[1]
	if not target then
		return nil
	end
	-- Feed the egg that is furthest along.
	for _, item in ipairs(list) do
		if eggIndex(item) > eggIndex(target) then
			target = item
		end
	end
	STATE.detail = what
	if walkTo(target.ControlPanel:GetPivot().Position, dice:NextNumber(6, 8), 120, keepGoing) then
		return target
	end
	return nil
end

local lastFruitXP = 0
local function stepFeed()
	local tool = findTool("Fruit")
	if not tool then
		return false
	end
	local name = tostring(tool:GetAttribute("Fruit"))
	local item = walkHome("Taking " .. name .. " to the egg", function()
		return STATE.autoFeed == true
	end)
	if not item then
		return true
	end
	tool = takeOut("Fruit")
	if not tool then
		return true
	end
	lastFruitXP = tonumber(tool:GetAttribute("XP")) or lastFruitXP
	pause(0.2, 0.6)
	if holdPrompt(panelPrompt(item)) then
		STATE.detail = "Fed " .. name .. " to the egg"
		STATE.fed = (STATE.fed or 0) + 1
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
	local owner = fruit:GetAttribute("OnlyFor")
	if owner ~= nil then
		return owner == LocalPlayer.UserId
	end
	if myFruit[fruit] == nil then
		local from, when = fruit:GetAttribute("DropFrom"), fruit:GetAttribute("DropAt")
		if typeof(from) == "Vector3" and type(when) == "number" then
			for _, drop in ipairs(felled) do
				if math.abs(when - drop.when) < 4 and flat(from, drop.at) < 30 then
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
		return fruit.Parent ~= nil and STATE.autoFeed == true
	end)
	if there then
		pause(0.15, 0.4)
		pickTries[fruit] = (pickTries[fruit] or 0) + 1
		holdPrompt(fruit:FindFirstChildWhichIsA("ProximityPrompt", true))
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
		return STATE.autoTake == true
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
local eggPace = setmetatable({}, { __mode = "k" })
local function paceOf(item)
	local tier, xp, now = item:GetAttribute("EggTier"), tonumber(item:GetAttribute("EggXP")) or 0, os.clock()
	local seen = eggPace[item]
	if not seen or seen.tier ~= tier or xp < seen.xp then
		eggPace[item] = { tier = tier, xp = xp, at = now }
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
	if eggIndex(item) < 2 or not pace then
		return false
	end
	local need = eggNeeds(item)
	if not need then
		return true
	end
	return need > math.max(pace * EGG_PATIENCE, lastFruitXP * 8, 1)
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
	for _, item in ipairs(incubators()) do
		if os.clock() >= (takeWait[item] or 0) and eggDone(item) then
			local prompt = panelPrompt(item)
			STATE.detail = "Taking the egg out"
			if walkTo(item.ControlPanel:GetPivot().Position, dice:NextNumber(6, 8), 40, function()
				return STATE.autoTake == true
			end) then
				-- With fruit in hand the button feeds instead of taking.
				equipAxe()
				pause(0.4, 0.8)
				if prompt and string.find(prompt.ActionText, "Take", 1, true) then
					holdPrompt(prompt)
				end
				pause(0.8, 1.3)
				if not findTool("EggTier") then
					-- Still in there: leave it alone for a while.
					takeWait[item] = os.clock() + 90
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
	if LocalPlayer:GetAttribute("TutorialStep") == "Upgrade" and os.clock() - (boughtAt.free or -10) > 8 then
		boughtAt.free = os.clock()
		fire("TrainUpgrade")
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
end

-- Garden signs are bought with time points, standing at the sign.
local function stepGarden()
	local plot = myPlot()
	local garden = plot and plot:FindFirstChild("Garden", true)
	for _, sign in ipairs(garden and garden:GetChildren() or {}) do
		local kind = sign:GetAttribute("Kind")
		local price = tonumber(sign:GetAttribute("Price")) or -1
		local points = tonumber(LocalPlayer:GetAttribute("TimePoints")) or 0
		local axe = STATE.autoAxes == true and GameConfig.Axes.List[(tonumber(LocalPlayer:GetAttribute("AxeLevel")) or 0) + 1]
		if axe and axe.Price <= price * 4 then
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
elevate()

local function shopReady(key)
	return os.clock() - (boughtAt[key] or -600) > 45
end

local function visitShop(key, position, flag, what)
	boughtAt[key] = os.clock()
	STATE.detail = "Walking to buy the " .. what
	if not walkTo(position, 8, 60, function()
		return STATE[flag] == true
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

local function nextMount()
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
		if price and price > 0 and price <= cash() and mount.Bonus > have and not string.find(owned, "," .. key .. ",", 1, true) and (not pick or mount.Bonus > pick.Bonus) then
			pick = mount
		end
	end
	return pick, shop
end

local function stepShops()
	if LocalPlayer:GetAttribute("TutorialStep") ~= nil then
		return false
	end
	if STATE.autoAxes == true and shopReady("axe") then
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
	if STATE.autoTrails == true and shopReady("trail") then
		local trail = nextTrail()
		local shop = Workspace:FindFirstChild("TrailShop")
		local pad = shop and shop:GetAttribute("Pad")
		if trail and typeof(pad) == "Vector3" then
			if visitShop("trail", pad, "autoTrails", trail.Key .. " trail") then
				fire("Trail", "buy", trail.Key)
				pause(1, 1.5)
				if table.find(jsonList("Trails"), trail.Key) then
					STATE.say("Bought a trail", trail.Key .. ", " .. GameConfig.trailForce(trail.Key) .. "x training")
				end
			end
			return true
		end
	end
	if STATE.autoMounts == true and shopReady("mount") then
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
	if os.clock() - lastEquip < 15 then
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

local indexAt = {}
local lastGift = -1800
local lastOffline = -900
local function stepRewards()
	if LocalPlayer:GetAttribute("FreeGiftClaimed") ~= true and os.clock() - lastGift > 1800 then
		lastGift = os.clock()
		fire("FreeGift", "claim")
		noteActivity("Claiming the free gift")
	end
	local claimed = {}
	for _, id in ipairs(jsonList("IndexClaimed")) do
		claimed[tostring(id)] = true
	end
	for _, id in ipairs(LocalPlayer:GetAttribute("TutorialStep") == nil and jsonList("IndexFound") or {}) do
		local key = tostring(id)
		if key ~= "" and not claimed[key] and os.clock() - (indexAt[key] or -900) > 900 then
			indexAt[key] = os.clock()
			fire("ClaimIndex", key)
			noteActivity("Claiming " .. key .. " from the index")
			return
		end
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
local CODES = { "CHOCOTRADE", "200FRUITS", "METEOR", "SANTA" }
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

-- The game gives a free Christmas spin during the first 10 minutes of an hour.
local lastSpin = -60
local function stepSpin()
	local spins = tonumber(LocalPlayer:GetAttribute("HolidaySpins")) or 0
	if spins > 0 and os.clock() - lastSpin > 20 then
		lastSpin = os.clock()
		local result = invoke("HolidaySpin", "spin")
		if type(result) == "table" and result.ok then
			noteActivity("Used a free Christmas spin")
		end
	end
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

local moonAt = -60
local function stepMoonEgg()
	for _, model in ipairs(CollectionService:GetTagged("MoonEgg")) do
		local ends = model:GetAttribute("Ends")
		if model:GetAttribute("Owner") == LocalPlayer.UserId and type(ends) == "number" and ends <= Workspace:GetServerTimeNow() and model:GetAttribute("Opening") ~= true and os.clock() - moonAt > 60 then
			moonAt = os.clock()
			fire("MoonEgg", "open")
			noteActivity("Opened the free Moon Egg")
		end
	end
end

-- Bubbles that pop up while you train multiply that hit. Only the free ones:
-- a paid bubble comes with an item name.
table.insert(runtime.connections, remotes:WaitForChild("TrainPop").OnClientEvent:Connect(function(kind, id, _, paid)
	if kind == "Show" and paid == nil and STATE.autoPops == true and running() then
		task.delay(dice:NextNumber(0.6, 1.8), function()
			if running() and STATE.autoPops == true then
				fire("TrainPop", id)
				STATE.pops = (STATE.pops or 0) + 1
			end
		end)
	end
end))

-- The one thing that moves your character. Each job returns true if it did
-- something, so only one of them ever runs at a time.
local function stepBody()
	if not rootPart() or not humanoidOf() then
		return
	end
	if (STATE.autoFeed == true or STATE.autoChop == true) and stepCarry() then
		return
	end
	if STATE.autoTake == true and (stepPlaceEgg() or stepTakeEgg()) then
		return
	end
	if STATE.autoFeed == true and (stepFeed() or stepPickUp()) then
		return
	end
	if stepShops() then
		return
	end
	if STATE.autoUpgrade == true and stepGarden() then
		return
	end
	if STATE.autoTrain == true and LocalPlayer:GetAttribute("TutorialStep") == "Train" and stepTrain() then
		return
	end
	if STATE.autoChop == true and stepChop() then
		return
	end
	if STATE.autoTrain == true and stepTrain() then
		return
	end
	STATE.detail = STATE.autoChop == true and "Waiting for new trees" or "Nothing to do with these switches"
end

task.spawn(function()
	elevate()
	while running() do
		local ok, err = pcall(stepBody)
		elevate()
		if not ok then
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
			{ "autoUpgrade", stepUpgrade },
			{ "autoHatch", stepHatch },
			{ "autoEquip", stepEquip },
			{ "autoDaily", stepDaily },
			{ "autoQuests", stepQuests },
			{ "autoSpin", stepSpin },
			{ "autoDaily", stepRewards },
			{ "autoDaily", stepMoonEgg },
			{ "autoGifts", stepGifts },
		}) do
			if STATE[job[1]] == true then
				local ok, err = pcall(job[2])
				elevate()
				if not ok then
					STATE.lastError = tostring(err)
				end
			end
		end
		pcall(refreshBoard)
		if STATE._noted ~= STATE.detail then
			STATE._noted = STATE.detail
			noteActivity(STATE.detail)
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
local RECOMMENDED = { autoAxes = true, autoTrails = true, autoMounts = true, autoPops = true, mutatedFirst = true, autoChop = true, autoTrain = true, autoFeed = true, autoTake = true, autoUpgrade = true, autoHatch = true, autoEquip = true, autoDaily = true, autoQuests = true, antiAfk = true, notifications = true }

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
	local eventTab = Window:Tab({ Title = "Events", Icon = "party-popper" })
	local upTab = Window:Tab({ Title = "Upgrades", Icon = "trending-up" })
	local rewardTab = Window:Tab({ Title = "Rewards", Icon = "gift" })
	local playerTab = Window:Tab({ Title = "Player", Icon = "user" })
	local settingsTab = Window:Tab({ Title = "Settings", Icon = "settings" })

	local overview = card(homeTab, "Starting", "Loading your plot...", "activity", Color3.fromHex("#8268FF"), {
		{
			Title = "Recommended Settings",
			Icon = "sparkles",
			Callback = function()
				confirm("Use the recommended settings?", "Turns on chopping, training, feeding, eggs, hatching, pets, cash upgrades, the daily, quests and Anti AFK. Your look settings stay as they are.", function()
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
		toggle(chopBox, "Auto Chop", "autoChop", "Walks to the best zone your strength can handle and chops the trees there. When those are down it trains, or drops back a zone if training is off.")
		toggle(chopBox, "Auto Train", "autoTrain", "Walks to your training log when there are no trees left. This raises your strength for the next zone.")
		toggle(chopBox, "Mutated Trees First", "mutatedFirst", "Goes for mutated and giant trees in your best zone. Their fruit is worth more. Uses older zones too when a quest asks for mutated fruit.")
		toggle(chopBox, "Pop Training Bubbles", "autoPops", "Pops the free multiplier bubbles while you train. Never the ones that cost Robux.")
		chopInfo = info(chopBox, "This swing", "Waiting for a tree.")
	end

	do
		local eggBox = section(eggTab, "Pen", "egg")
		toggle(eggBox, "Auto Feed", "autoFeed", "Picks up your fruit, carries it home and feeds it to the egg.")
		toggle(eggBox, "Take And Place Eggs", "autoTake", "Moves an egg to your pen once its next level is more than 5 minutes away.")
		toggle(eggBox, "Auto Hatch", "autoHatch", "Hatches an egg in your pen the moment it is ready.")
		toggle(eggBox, "Equip Best Pets", "autoEquip", "Puts your highest earning pets out.")
		info(eggBox, "Hands off the eggs", "Ready eggs hatch on their own. The hub never steals an egg and never buys a Robux axe.")
	end

	do
		local xmasBox = section(eventTab, "Christmas (ends January 7)", "tree-pine")
		toggle(xmasBox, "Chocolate Trees First", "chocolateFirst", "Goes for Chocolate trees before any other. They drop the chocolate for the Christmas Shop.")
		toggle(xmasBox, "Free Christmas Spins", "autoSpin", "Uses the spins the game gives you for free. Never buys any.")
		toggle(xmasBox, "Open Holiday Gifts", "autoGifts", "Opens the gifts in your pen when their timer runs out. Never pays to skip it.")
		info(xmasBox, "Christmas Shop", "The hub saves your chocolate. You pick what to buy.")
	end

	local upInfo
	do
		local upBox = section(upTab, "Cash and points", "dumbbell")
		toggle(upBox, "Auto Upgrades", "autoUpgrade", "Buys training, the next incubator and the pen with cash, and garden signs with time points.")
		upInfo = info(upBox, "Next buy", "Checking the signs on your plot.")
	end

	do
		local boostBox = section(upTab, "Strength boosts", "zap")
		toggle(boostBox, "Buy Axes", "autoAxes", "Buys the next axe with time points. Each one makes you stronger, up to 2.75x.")
		toggle(boostBox, "Buy Trails", "autoTrails", "Buys the best trail you can afford with cash. Trails speed up training.")
		toggle(boostBox, "Buy Mounts", "autoMounts", "Buys and rides a better mount when the shop has one you can afford with cash.")
	end

	do
		local rewardBox = section(rewardTab, "Free stuff", "gift")
		toggle(rewardBox, "Auto Daily", "autoDaily", "Claims the daily gift when the game will give it.")
		toggle(rewardBox, "Auto Quests", "autoQuests", "Claims a quest as soon as the bar is full.")
		info(rewardBox, "Comes with Auto Daily", "The free chest, the free Moon Egg, any index reward you have unlocked, and offline cash. Robux buttons are never pressed.")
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
