-- Zinoos hub for Fist Fight Arena.
-- Same WindUI window as the other Zinoos games. It fights with the game's own
-- buttons (punch combo, heavy, slam, push and stomp) at the normal speed
-- and the normal reach: no god mode, no long arms, no fake hits.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local PathfindingService = game:GetService("PathfindingService")
local UserInputService = game:GetService("UserInputService")
local TeleportService = game:GetService("TeleportService")
local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local Workspace = game:GetService("Workspace")

if game.GameId ~= 10770911355 then
	warn("[Zinoos hub] This only runs in Fist Fight Arena")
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
if typeof(genv.ZinoosFistStop) == "function" then
	pcall(genv.ZinoosFistStop)
	elevate()
end
genv.ZinoosFistGen = (typeof(genv.ZinoosFistGen) == "number" and genv.ZinoosFistGen or 0) + 1
local token = genv.ZinoosFistGen
local function running()
	return genv.ZinoosFistGen == token
end

local STATE = {
	_gen = token,
	autoFight = true,
	useHeavy = true,
	useSlam = true,
	useStomp = true,
	usePush = false,
	holdCombo = true,
	autoEquip = true,
	autoWeave = false, -- not in the recommended set, the server can stop protecting weaves
	runLow = true,
	skipFriends = true,
	punchAssist = false,
	stompAssist = false,
	autoSprint = false,
	playerInfo = true,
	antiAfk = true,
	autoReconnect = false,
	noPausePopup = true,
	fpsBoost = false,
	disable3d = false,
	hideOnStart = true,
	streamerMode = false,
	notifications = true,
	targetMode = "Nearest",
	maxLevel = "Any",
	runBelow = "30%",
	toggleKey = "RightControl",
	hubSize = "Compact",
	windTheme = "Zinoos",
	toggleControls = {},
	status = "Starting",
	detail = "",
}
genv.ZinoosFistState = STATE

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
	if genv.ZinoosFistGen == token then
		genv.ZinoosFistGen = token + 1
	end
	STATE._unloaded = true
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
genv.ZinoosFistStop = shutdownHub
local function unloadHub()
	shutdownHub()
end

local CONFIG_PATH = "Rayfield/Configurations/ZinoosHub/FistFightArena_" .. tostring(LocalPlayer.UserId) .. ".rfld"

local FLAG_KEYS = {
	AutoFight = "autoFight",
	UseHeavy = "useHeavy",
	UseSlam = "useSlam",
	UseStomp = "useStomp",
	UsePush = "usePush",
	HoldCombo = "holdCombo",
	AutoEquip = "autoEquip",
	AutoWeave = "autoWeave",
	RunLow = "runLow",
	SkipFriends = "skipFriends",
	PunchAssist = "punchAssist",
	StompAssist = "stompAssist",
	AutoSprint = "autoSprint",
	PlayerInfo = "playerInfo",
	AntiAfk = "antiAfk",
	AutoReconnect = "autoReconnect",
	NoPausePopup = "noPausePopup",
	FpsBoost = "fpsBoost",
	Disable3d = "disable3d",
	HideOnStart = "hideOnStart",
	StreamerMode = "streamerMode",
	Notifications = "notifications",
}

local TARGET_OPTIONS = { "Smart", "Nearest", "Weakest", "Highest Bounty", "Whoever Hits Me", "Practice Dummy" }
local LEVEL_OPTIONS = { "Any", "5", "10", "25", "50", "100", "200" }
local RUN_OPTIONS = { "20%", "30%", "40%", "50%" }
local KEY_OPTIONS = { "RightControl", "RightShift", "LeftAlt", "Insert", "End", "Home" }
local CHOICES = {
	TargetMode = { key = "targetMode", options = TARGET_OPTIONS },
	MaxLevel = { key = "maxLevel", options = LEVEL_OPTIONS },
	RunBelow = { key = "runBelow", options = RUN_OPTIONS },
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

local stats = { kos = 0, deaths = 0, landed = 0, taken = 0, heavies = 0, slams = 0, pushes = 0, stomps = 0, dodged = 0, runs = 0, bestStreak = 0 }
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

local function shortNumber(value)
	value = tonumber(value) or 0
	if math.abs(value) < 1000 then
		return tostring(math.floor(value))
	end
	local names = { "K", "M", "B", "T" }
	local index = 0
	while math.abs(value) >= 1000 and index < #names do
		value /= 1000
		index += 1
	end
	return (string.gsub(string.format("%.1f", value), "%.0$", "")) .. names[index]
end

local function clockText(seconds)
	seconds = math.max(0, math.floor(tonumber(seconds) or 0))
	if seconds >= 3600 then
		return string.format("%d:%02d:%02d", seconds // 3600, seconds % 3600 // 60, seconds % 60)
	end
	return string.format("%d:%02d", seconds // 60, seconds % 60)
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

-- Game modules. Every fight action goes through the game's own controller: the
-- MobileInput event is what the phone buttons fire, and the Fist tool is the punch.
local Events = ReplicatedStorage:WaitForChild("Events", 30)
local MobileInput = Events and Events:WaitForChild("MobileInput", 30)
local GameSettings, RemoteEvents, Replica, CodeInfo
do
	local function gameModule(path)
		local ok, result = pcall(function()
			local at = ReplicatedStorage
			for _, name in ipairs(path) do
				at = at:WaitForChild(name, 20)
			end
			return require(at)
		end)
		elevate()
		return ok and result or nil
	end
	GameSettings = gameModule({ "GameSettings" })
	RemoteEvents = gameModule({ "Modules", "Shared", "RemoteEvents" })
	Replica = gameModule({ "Modules", "Shared", "Replica" })
	CodeInfo = gameModule({ "Modules", "Shared", "RedeemCodeInfo" })
end
local gameGlobals = typeof(getrenv) == "function" and getrenv()._G or _G

local function data()
	return type(Replica) == "table" and type(Replica.Data) == "table" and Replica.Data or {}
end

local function press(action, down)
	if MobileInput then
		MobileInput:Fire(action, down ~= false)
	end
end

local function board(player, name)
	local list = player and player:FindFirstChild("leaderstats")
	local value = list and list:FindFirstChild(name)
	return value and value.Value
end
-- Bounty shows as text like "$1,250" or "$2.5K".
local function boardNumber(player, name)
	local raw = board(player, name)
	if type(raw) == "number" then
		return raw
	end
	local clean = string.gsub(tostring(raw or "0"), "[$,%s]", "")
	local digits, unit = string.match(clean, "^([%d%.]+)(%a*)")
	local scale = ({ K = 1e3, M = 1e6, B = 1e9, T = 1e12 })[string.upper(unit or "")] or 1
	return (tonumber(digits) or 0) * scale
end

local FIGHT = {
	cooldowns = {}, -- skill name -> os.clock() when it is ready again
	hitBy = {}, -- player -> os.clock() of their last hit on you
	avoid = setmetatable({}, { __mode = "k" }), -- model -> os.clock() until it can be picked again
	friends = {},
	nextPunch = 0,
	nextSkill = 0,
	stompAt = 0,
	-- Animations that start an attack. They show 0.1 to 0.25 s before the hit, which
	-- is enough to weave. New ones are learned from real swings.
	swings = {
		["rbxassetid://90672123657474"] = true, -- punches
		["rbxassetid://86307459963501"] = true,
		["rbxassetid://89163581132421"] = true,
		["rbxassetid://82845043270514"] = true,
		["rbxassetid://80480758208993"] = true, -- heavy
		["rbxassetid://125451913741716"] = true, -- slam grab
		["rbxassetid://103569329991418"] = true, -- push
	},
	dodgeUntil = 0,
	nextDodge = 0,
	side = 1,
}
STATE.fight = FIGHT

do
	local REACH = 5
	local FINISH = 39
	local STEP = "ZinoosFistSteer" .. tostring(token)

	local function flat(v)
		return Vector3.new(v.X, 0, v.Z)
	end

	local function sprintOn()
		return LocalPlayer:GetAttribute("SprintToggled") == true
	end
	local function stamina()
		return tonumber(gameGlobals.Stamina) or 100
	end
	FIGHT.stamina = stamina
	local function setSprint(on)
		if sprintOn() ~= on and os.clock() >= (FIGHT.sprintAt or 0) then
			FIGHT.sprintAt = os.clock() + 0.25
			press("Sprint", true)
		end
	end

	local function knocked(char, hum)
		if char:GetAttribute("Ragdolled") == true then
			return true
		end
		local values = char:FindFirstChild("CharacterValues")
		local down = values and values:FindFirstChild("Knockdown")
		if down and down.Value == true then
			return true
		end
		local state = hum:GetState()
		return state == Enum.HumanoidStateType.FallingDown or state == Enum.HumanoidStateType.GettingUp or state == Enum.HumanoidStateType.Physics
	end

	local function partsOf(model)
		local hum = model and model:FindFirstChildOfClass("Humanoid")
		local root = model and model:FindFirstChild("HumanoidRootPart")
		if not hum or not root or hum.Health <= 0 then
			return nil
		end
		if model:GetAttribute("Ragdolled") == true then
			return hum, model:FindFirstChild("UpperTorso") or root, true
		end
		return hum, root, false
	end

	-- Fresh spawns and people being slammed cannot be hurt; a weave only lasts a moment.
	local function shielded(model)
		for _, child in ipairs(model:GetChildren()) do
			if child:IsA("ForceField") and child.Name ~= "WeaveForceField" then
				return true
			end
		end
		return false
	end

	local function isFriend(player)
		local known = FIGHT.friends[player]
		if known == nil then
			-- Not known yet: leave them alone until Roblox answers.
			FIGHT.friends[player] = true
			task.spawn(function()
				local ok, result = pcall(LocalPlayer.IsFriendsWith, LocalPlayer, player.UserId)
				FIGHT.friends[player] = ok and result == true
			end)
			return true
		end
		return known
	end

	local function dummy()
		for _, model in ipairs(CollectionService:GetTagged("WeakestDummy")) do
			-- The game also tags a hidden ragdoll copy that has no Humanoid.
			if model:IsDescendantOf(Workspace) and model:FindFirstChildOfClass("Humanoid") then
				return model
			end
		end
		return nil
	end

	local function allowed(player, model, char, anyLevel)
		if not partsOf(model) or shielded(model) then
			return false
		end
		if model:GetAttribute("RingMatch") ~= char:GetAttribute("RingMatch") then
			return false
		end
		-- In a 1v1 ring the opponent is always fair game.
		if char:GetAttribute("RingMatch") ~= nil then
			return true
		end
		if STATE.skipFriends and isFriend(player) then
			return false
		end
		local cap = tonumber(STATE.maxLevel)
		if cap and not anyLevel and boardNumber(player, "Level") > cap and os.clock() - (FIGHT.hitBy[player] or -99) > 10 then
			return false
		end
		return true
	end

	local function pickTarget(char, root)
		local mode = STATE.targetMode
		local now = os.clock()
		if mode == "Practice Dummy" and char:GetAttribute("RingMatch") == nil then
			local model = dummy()
			return model and partsOf(model) and model or nil, nil
		end
		local best, bestPlayer, bestScore = nil, nil, math.huge
		for _, player in ipairs(Players:GetPlayers()) do
			local model = player ~= LocalPlayer and player.Character or nil
			if model and (FIGHT.avoid[model] or 0) < now and allowed(player, model, char) then
				local hum, part = partsOf(model)
				local distance = (part.Position - root.Position).Magnitude
				local score = distance
				local hitAge = now - (FIGHT.hitBy[player] or -99)
				if mode == "Whoever Hits Me" and hitAge > 15 then
					score = nil
				elseif mode == "Weakest" then
					score = distance * 0.6 + hum.Health * 1.2
				elseif mode == "Smart" then
					-- An even fight or better: hurt, lower level, close, not in a crowd.
					local crowd = 0
					for _, other in ipairs(Players:GetPlayers()) do
						local body = other ~= LocalPlayer and other ~= player and other.Character or nil
						local _, spot, flatOut = partsOf(body)
						if spot and not flatOut and (spot.Position - part.Position).Magnitude < 12 then
							crowd += 1
						end
					end
					local gap = boardNumber(player, "Level") - boardNumber(LocalPlayer, "Level")
					score = distance * 0.5 + hum.Health * 0.7 + math.clamp(gap, 0, 100) * 0.5 + math.max(0, crowd - 1) * 25
				elseif mode == "Highest Bounty" then
					score = distance - math.min(boardNumber(player, "Bounty"), 1e6) * 10
				end
				if score then
					if model == FIGHT.target then
						score -= hum.Health < 50 and 25 or 12
					end
					-- Somebody punching you up close matters more than somebody far away.
					if hitAge < 3 and distance < 12 then
						score -= 60
					end
					if score < bestScore then
						best, bestPlayer, bestScore = model, player, score
					end
				end
			end
		end
		return best, bestPlayer
	end

	local function weakClose(char, root, hum)
		local best, bestHealth = nil, math.min(24, hum.Health)
		for _, player in ipairs(Players:GetPlayers()) do
			local model = player ~= LocalPlayer and player.Character or nil
			if model and allowed(player, model, char) then
				local other, part = partsOf(model)
				if other.Health < bestHealth and (part.Position - root.Position).Magnitude < 9 then
					best, bestHealth = model, other.Health
				end
			end
		end
		return best
	end

	-- Getting there: a straight run when the way is clear, else the game's paths.
	local rays = RaycastParams.new()
	rays.FilterType = Enum.RaycastFilterType.Include
	do
		local solid = { Workspace.Terrain }
		local world = Workspace:WaitForChild("World", 20)
		for _, name in ipairs({ "Map", "Scriptable" }) do
			local folder = world and world:FindFirstChild(name)
			if folder then
				solid[#solid + 1] = folder
			end
		end
		rays.FilterDescendantsInstances = solid
	end
	rays.RespectCanCollide = true

	local function groundAt(position)
		return Workspace:Raycast(position + Vector3.new(0, 2, 0), Vector3.new(0, -14, 0), rays) ~= nil
	end
	local function clearWay(from, to)
		local way = flat(to - from)
		local distance = way.Magnitude
		if distance < 4 then
			return true
		end
		local unit = way.Unit
		local hit = Workspace:Raycast(from - Vector3.new(0, 1.4, 0), unit * math.min(distance - 2, 40), rays)
		if hit and hit.Normal.Y < 0.6 and not hit.Instance:FindFirstAncestor("WeakestDummy") then
			return false
		end
		for _, ahead in ipairs({ 4, 8, 14, 22 }) do
			if ahead < distance and not groundAt(from + unit * ahead) then
				return false
			end
		end
		return math.abs(to.Y - from.Y) < 7
	end

	local function wayTo(from, to)
		if clearWay(from, to) then
			FIGHT.path = nil
			return to
		end
		local now = os.clock()
		if not FIGHT.pathBusy and (not FIGHT.path or now - FIGHT.path.at > 1.2) then
			FIGHT.pathBusy = true
			task.spawn(function()
				local ok, points = pcall(function()
					local path = PathfindingService:CreatePath({ AgentRadius = 2.2, AgentHeight = 5, AgentCanJump = false })
					path:ComputeAsync(from, to)
					return path.Status == Enum.PathStatus.Success and path:GetWaypoints() or nil
				end)
				FIGHT.path = { at = os.clock(), points = ok and points or nil, index = 2 }
				FIGHT.pathBusy = false
			end)
		end
		local path = FIGHT.path
		if path and path.points then
			while path.points[path.index] and flat(path.points[path.index].Position - from).Magnitude < 2.5 do
				path.index += 1
			end
			local point = path.points[path.index]
			if point then
				return point.Position
			end
		end
		return path and not path.points and to or nil
	end

	local function fleeTo(root)
		local threats = {}
		for _, player in ipairs(Players:GetPlayers()) do
			local model = player ~= LocalPlayer and player.Character or nil
			local _, part = partsOf(model)
			if part and (part.Position - root.Position).Magnitude < 60 then
				threats[#threats + 1] = part.Position
			end
		end
		if #threats == 0 then
			return nil
		end
		local best, bestScore, pick = nil, -math.huge, nil
		for step = 0, 15 do
			local angle = step / 16 * math.pi * 2
			local spot = root.Position + Vector3.new(math.cos(angle), 0, math.sin(angle)) * 18
			if clearWay(root.Position, spot) then
				local score = math.huge
				for _, threat in ipairs(threats) do
					score = math.min(score, flat(threat - spot).Magnitude)
				end
				-- Stay on the same heading unless another one is clearly better.
				if FIGHT.fleeAngle then
					local turn = math.abs((angle - FIGHT.fleeAngle + math.pi) % (math.pi * 2) - math.pi)
					score += turn < 0.5 and 6 or 0
				end
				if score > bestScore then
					best, bestScore, pick = spot, score, angle
				end
			end
		end
		FIGHT.fleeAngle = pick
		return best
	end

	-- You always win: move with WASD, a controller stick or the phone stick and you steer.
	local controls = nil
	task.spawn(function()
		local scripts = LocalPlayer:WaitForChild("PlayerScripts", 30)
		local module = scripts and scripts:WaitForChild("PlayerModule", 30)
		local ok, result = pcall(function()
			return require(module):GetControls()
		end)
		controls = ok and result or nil
	end)
	local function playerSteers()
		if not controls or UserInputService:GetFocusedTextBox() then
			return false
		end
		local ok, vector = pcall(controls.GetMoveVector, controls)
		return ok and typeof(vector) == "Vector3" and vector.Magnitude > 0.2
	end

	-- Hold To Fight: R2 on a controller or the left mouse button, held down.
	-- Tapping it works too: it stays locked on for a moment after each press.
	local held = { pad = false, mouse = false, upAt = -99 }
	local function holding()
		return STATE.holdCombo == true and (held.pad or held.mouse or os.clock() - held.upAt < 0.45) and not UserInputService:GetFocusedTextBox()
	end
	FIGHT.held = held
	trackConnection(UserInputService.InputBegan:Connect(function(input, taken)
		if input.KeyCode == Enum.KeyCode.ButtonL2 or input.KeyCode == Enum.KeyCode.Space then
			held.weaveAt = os.clock()
		end
		if input.KeyCode == Enum.KeyCode.ButtonR2 then
			held.pad = true
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 and not taken then
			held.mouse = true
		end
	end))
	trackConnection(UserInputService.InputEnded:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.ButtonR2 then
			held.pad = false
			held.upAt = os.clock()
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
			if held.mouse then
				held.upAt = os.clock()
			end
			held.mouse = false
		end
	end))
	trackConnection(UserInputService.WindowFocusReleased:Connect(function()
		held.pad, held.mouse, held.upAt = false, false, -99
	end))
	trackConnection(UserInputService.GamepadDisconnected:Connect(function()
		held.pad = false
	end))
	-- Your own weave button comes first. The game cannot weave while a punch is still
	-- going, so every punch and skill stops for a moment after you press it.
	local function selfDodging()
		if os.clock() - (held.weaveAt or -99) < 0.6 then
			return true
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
			return true
		end
		for _, pad in ipairs(UserInputService:GetConnectedGamepads()) do
			if UserInputService:IsGamepadButtonDown(pad, Enum.KeyCode.ButtonL2) then
				return true
			end
		end
		return false
	end

	local turned = nil
	local function releaseTurn()
		if turned then
			if turned.Parent then
				turned.AutoRotate = true
			end
			turned = nil
		end
	end
	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Character.Value + 5, function()
		if not running() then
			return
		end
		local char, root, hum = character()
		if not char or root.Anchored or knocked(char, hum) then
			releaseTurn()
			return
		end
		local manual = playerSteers()
		local face = FIGHT.face
		if face and face.Parent and (not manual or FIGHT.holding) then
			local look = flat(face.Position - root.Position)
			if look.Magnitude > 0.5 then
				hum.AutoRotate = false
				turned = hum
				root.CFrame = CFrame.lookAt(root.Position, root.Position + look)
			end
		else
			releaseTurn()
		end
		if os.clock() < FIGHT.dodgeUntil then
			if not manual then
				hum:Move(root.CFrame.RightVector * FIGHT.side, false)
			end
			return
		end
		if (STATE.autoFight or FIGHT.holding) and not manual then
			local goal = FIGHT.goal
			local way = goal and flat(goal - root.Position)
			hum:Move(way and way.Magnitude > 0.6 and way.Unit or Vector3.zero, false)
		end
	end)
	hubCleanup(function()
		RunService:UnbindFromRenderStep(STEP)
		releaseTurn()
		if FIGHT.dodgeUntil > os.clock() then
			press("Weave", false)
		end
		if sprintOn() then
			press("Sprint", true)
		end
	end)

	-- Skills report their own cooldowns.
	if Events and Events:FindFirstChild("SkillCooldownStarted") then
		trackConnection(Events.SkillCooldownStarted.Event:Connect(function(name, seconds)
			if type(name) == "string" then
				FIGHT.cooldowns[name] = os.clock() + (tonumber(seconds) or 5)
				local counter = ({ Slam = "slams", Heavy = "heavies", Shove = "pushes" })[name]
				if counter then
					stats[counter] += 1
				end
				FIGHT.skillName = nil
				FIGHT.nextPunch = os.clock() + 0.3
			end
		end))
	end
	local function ready(name)
		return os.clock() >= (FIGHT.cooldowns[name] or 0)
	end

	local function fist(char, hum)
		local tool = char:FindFirstChild("Fist")
		if tool then
			return tool
		end
		local bag = LocalPlayer:FindFirstChildOfClass("Backpack")
		tool = bag and bag:FindFirstChild("Fist")
		if tool and os.clock() >= (FIGHT.equipAt or 0) then
			FIGHT.equipAt = os.clock() + 1
			hum:EquipTool(tool)
		end
		return nil
	end

	local function punch(tool)
		if os.clock() < FIGHT.nextPunch then
			return
		end
		FIGHT.nextPunch = os.clock() + 0.1
		tool:Activate()
		task.delay(0.05, function()
			pcall(tool.Deactivate, tool)
		end)
	end

	-- The game answers with a cooldown once the move really starts. Until then this
	-- keeps asking (a punch may still be finishing) and holds the next punch back.
	local function skill(action, name)
		if not ready(name) then
			return false
		end
		if os.clock() >= FIGHT.nextSkill then
			if os.clock() - FIGHT.nextSkill > 0.5 then
				FIGHT.skillName = nil
			end
			FIGHT.nextSkill = os.clock() + 0.12
			FIGHT.skillSince = FIGHT.skillName == name and FIGHT.skillSince or os.clock()
			FIGHT.skillName = name
			press(action, true)
		end
		-- Not going off (the game said no for a while): carry on punching.
		return os.clock() - FIGHT.skillSince < 1
	end

	local function stomp()
		if os.clock() < FIGHT.stompAt then
			return
		end
		FIGHT.stompAt = os.clock() + 1.05
		press("Stomp", true)
		stats.stomps += 1
	end

	local function attack(model, downed, distance, tool, full)
		if selfDodging() or os.clock() < FIGHT.dodgeUntil then
			return
		end
		-- Holding the button yourself uses every move except the push.
		local mine = full == "hold"
		if downed then
			local wanted = mine or full and STATE.useStomp or not full and STATE.stompAssist
			if wanted and distance <= 4 then
				stomp()
			end
			return
		end
		if distance > REACH + 0.3 or model:FindFirstChild("WeaveForceField") then
			return
		end
		-- Hold To Fight finishes people: a heavy or a slam plus two stomps is at least
		-- 39 damage, all while they are down. So when only one of the two is ready and
		-- they have a bit more than that left, punch them down to it first.
		local useSlam, useHeavy = STATE.useSlam, STATE.useHeavy
		if mine then
			local enemy = model:FindFirstChildOfClass("Humanoid")
			local health = enemy and enemy.Health or 100
			local heavyReady, slamReady = ready("Heavy"), ready("Slam")
			useHeavy, useSlam = true, true
			if health <= FINISH and heavyReady then
				useSlam = false -- the heavy is enough, keep the slam for the next one
			elseif health > FINISH and health <= FINISH + 19 and heavyReady ~= slamReady then
				useHeavy, useSlam = false, false
			end
		end
		if full and distance <= REACH then
			if useSlam and distance <= 4.5 and skill("Takedown", "Slam") then
				return
			end
			if useHeavy and skill("Heavy", "Heavy") then
				return
			end
			if not mine and STATE.usePush and skill("Push", "Shove") then
				return
			end
		end
		punch(tool)
	end

	local function nameOf(player)
		return player and player.DisplayName or "Practice dummy"
	end

	local function stop()
		FIGHT.goal, FIGHT.face, FIGHT.target, FIGHT.path = nil, nil, nil, nil
	end
	FIGHT.stop = function()
		stop()
		FIGHT.fleeing = false
		if sprintOn() and not STATE.autoSprint then
			press("Sprint", true)
		end
	end

	-- Helpers for people who fight by hand: punch or stomp whoever is in front.
	local function stepAssist(char, root)
		local tool = char:FindFirstChild("Fist")
		STATE.status = "Helping you fight"
		STATE.detail = tool and "Nobody in reach" or "Hold your fists out to use the helpers"
		if not tool then
			return
		end
		local models = {}
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= LocalPlayer and player.Character and allowed(player, player.Character, char) then
				models[#models + 1] = { player.Character, player }
			end
		end
		local training = dummy()
		if training and partsOf(training) then
			models[#models + 1] = { training }
		end
		local best, bestDistance = nil, REACH + 0.3
		for _, entry in ipairs(models) do
			local _, part, downed = partsOf(entry[1])
			local offset = flat(part.Position - root.Position)
			local wanted = downed and STATE.stompAssist or not downed and STATE.punchAssist
			if wanted and offset.Magnitude < bestDistance and math.abs(part.Position.Y - root.Position.Y) < 5 then
				if offset.Magnitude < 1.5 or root.CFrame.LookVector:Dot(offset.Unit) > 0.45 then
					best, bestDistance = { entry[1], downed, entry[2] }, offset.Magnitude
				end
			end
		end
		if best then
			STATE.detail = (best[2] and "Stomping " or "Punching ") .. nameOf(best[3])
			attack(best[1], best[2], bestDistance, tool, false)
		end
	end

	-- Hold To Fight: you move, this locks on to whoever you are going for and keeps
	-- the best moves coming. Let go of the stick and it steps in for you.
	local function stepHold(char, root, hum)
		local camera = Workspace.CurrentCamera
		local aim = hum.MoveDirection.Magnitude > 0.1 and flat(hum.MoveDirection) or flat(camera.CFrame.LookVector)
		aim = aim.Magnitude > 0.01 and aim.Unit or root.CFrame.LookVector
		local best, bestPlayer, bestScore = nil, nil, math.huge
		local function consider(model, player)
			local other, part, downed = partsOf(model)
			if not other then
				return
			end
			local offset = flat(part.Position - root.Position)
			-- Somebody you are already on can run a bit further, unless you turn away.
			local toward = offset.Magnitude > 0.1 and aim:Dot(offset.Unit) or 1
			local far = model == FIGHT.target and (not playerSteers() or toward > 0.3) and 32 or 14
			if offset.Magnitude > far or math.abs(part.Position.Y - root.Position.Y) > 5 then
				return
			end
			local score = offset.Magnitude - toward * 5 + other.Health * 0.03 + (downed and 2 or 0)
			if model == FIGHT.target then
				score -= 3
			end
			if score < bestScore then
				best, bestPlayer, bestScore = model, player, score
			end
		end
		for _, player in ipairs(Players:GetPlayers()) do
			local model = player ~= LocalPlayer and player.Character or nil
			if model and allowed(player, model, char, true) then
				consider(model, player)
			end
		end
		consider(dummy(), nil)
		STATE.status = "You are fighting"
		FIGHT.target, FIGHT.targetPlayer, FIGHT.path = best, bestPlayer, nil
		if not best then
			FIGHT.goal, FIGHT.face = nil, nil
			if FIGHT.chasing then
				FIGHT.chasing = false
				setSprint(false)
			end
			STATE.detail = "Nobody close enough"
			return
		end
		local other, part, downed = partsOf(best)
		local distance = flat(part.Position - root.Position).Magnitude
		STATE.detail = string.format("%s · %d HP", nameOf(bestPlayer), math.ceil(other.Health))
		FIGHT.face = part
		FIGHT.goal = distance > (downed and 1.6 or 3) and part.Position or nil
		if selfDodging() then
			FIGHT.goal = nil
			return
		end
		-- Chase: sprint after them when they back away. Punches do not come out while
		-- sprinting, so it stops again just before you are in reach.
		local offset = flat(part.Position - root.Position)
		local closing = not playerSteers() or offset.Magnitude > 0.1 and aim:Dot(offset.Unit) > 0.5
		if distance < 6 then
			FIGHT.chasing = false
			setSprint(false)
		elseif distance > 7.5 and closing and stamina() > 8 then
			FIGHT.chasing = true
			setSprint(true)
		elseif FIGHT.chasing and not closing then
			FIGHT.chasing = false
			setSprint(false)
		end
		if FIGHT.chasing then
			FIGHT.goal = part.Position + flat(part.AssemblyLinearVelocity) * math.clamp(distance / 40, 0, 0.5)
			STATE.detail = "Chasing " .. STATE.detail
		end
		local tool = char:FindFirstChild("Fist")
		if tool then
			attack(best, downed, distance, tool, "hold")
		end
	end

	local function stepFight()
		local char, root, hum = character()
		if not char then
			stop()
			STATE.status, STATE.detail = STATE.autoFight and "Fighting" or "Ready", "Waiting to respawn"
			return
		end
		if STATE.autoSprint and not STATE.autoFight and not FIGHT.holding then
			local moving = hum.MoveDirection.Magnitude > 0.1
			if not moving and sprintOn() then
				setSprint(false)
			elseif moving and not sprintOn() and stamina() > 35 and os.clock() >= FIGHT.nextPunch + 0.6 then
				setSprint(true)
			end
		end
		if knocked(char, hum) then
			FIGHT.goal, FIGHT.face = nil, nil
			STATE.detail = "Knocked down"
			return
		end
		-- Fists out whenever your hands are empty (after a respawn too). Another tool
		-- in your hand, like the emojis, is left alone.
		if STATE.autoEquip and hum.Health > 0 and not char:FindFirstChildOfClass("Tool") then
			fist(char, hum)
		end
		-- Only with your fists out, so the emoji tool still works on the same button.
		if holding() and char:FindFirstChild("Fist") then
			FIGHT.holding = true
			FIGHT.fleeing = false
			stepHold(char, root, hum)
			return
		elseif FIGHT.holding then
			FIGHT.holding = false
			if FIGHT.chasing and sprintOn() and not STATE.autoSprint then
				press("Sprint", true)
			end
			FIGHT.chasing = false
			stop()
		end
		if not STATE.autoFight then
			FIGHT.goal, FIGHT.face = nil, nil
			if STATE.punchAssist or STATE.stompAssist then
				stepAssist(char, root)
			else
				STATE.status = "Ready"
				STATE.detail = "Turn on Auto Fight, or the helpers if you want to fight yourself"
			end
			return
		end

		local now = os.clock()
		STATE.status = "Fighting"
		local tool = fist(char, hum)

		-- Low health: get away, come back once it has grown again.
		local share = hum.Health / math.max(1, hum.MaxHealth) * 100
		local low = tonumber(string.match(STATE.runBelow, "%d+")) or 30
		if not STATE.runLow or char:GetAttribute("RingMatch") ~= nil then
			FIGHT.fleeing = false
		elseif share < low and not FIGHT.fleeing then
			FIGHT.fleeing = true
			stats.runs += 1
		elseif FIGHT.fleeing and share >= math.min(95, low + 25) then
			FIGHT.fleeing = false
		end
		-- A KO heals you to full, so somebody nearly beaten right next to you is worth it.
		local finish = nil
		if FIGHT.fleeing then
			finish = weakClose(char, root, hum)
		end
		if FIGHT.fleeing and not finish then
			FIGHT.target, FIGHT.face = nil, nil
			FIGHT.goal = fleeTo(root)
			setSprint(FIGHT.goal ~= nil and stamina() > 8)
			STATE.detail = string.format("Low health (%d%%): %s", math.floor(share), FIGHT.goal and "getting away" or "resting")
			return
		end

		if finish and FIGHT.target ~= finish or now >= (FIGHT.retargetAt or 0) or not FIGHT.target or not partsOf(FIGHT.target) then
			FIGHT.retargetAt = now + 0.4
			local model, player = finish, finish and Players:GetPlayerFromCharacter(finish)
			if not model then
				model, player = pickTarget(char, root)
			end
			if model ~= FIGHT.target then
				FIGHT.path = nil
				FIGHT.stuckAt, FIGHT.stuckFrom = now, root.Position
			end
			FIGHT.target, FIGHT.targetPlayer = model, player
		end
		local model = FIGHT.target
		local enemy, part, downed = partsOf(model)
		if not enemy then
			FIGHT.goal, FIGHT.face = nil, nil
			setSprint(false)
			STATE.detail = STATE.targetMode == "Whoever Hits Me" and "Waiting for somebody to hit you" or STATE.targetMode == "Practice Dummy" and "Waiting for the dummy" or "Nobody to fight right now"
			return
		end

		local distance = flat(part.Position - root.Position).Magnitude
		STATE.detail = string.format("%s · %d HP · %d studs", nameOf(FIGHT.targetPlayer), math.ceil(enemy.Health), math.floor(distance))
		FIGHT.face = distance < 12 and part or nil
		if distance > (downed and 1.6 or 3) then
			local lead = part.Position + flat(part.AssemblyLinearVelocity) * math.clamp(distance / 40, 0, 0.5)
			FIGHT.goal = wayTo(root.Position, distance > 10 and lead or part.Position)
		else
			FIGHT.goal = nil
		end
		setSprint(distance > 9 and stamina() > 10)

		-- Stuck on something: leave this one for a bit.
		if distance < 8 or (root.Position - (FIGHT.stuckFrom or root.Position)).Magnitude > 3 or playerSteers() then
			FIGHT.stuckAt, FIGHT.stuckFrom = now, root.Position
		elseif now - (FIGHT.stuckAt or now) > 3 then
			FIGHT.avoid[model] = now + 6
			FIGHT.stuckAt, FIGHT.target, FIGHT.path = now, nil, nil
			return
		end

		if tool and math.abs(part.Position.Y - root.Position.Y) < 5 then
			attack(model, downed, distance, tool, true)
		end
	end
	STATE.stepFight = stepFight

	-- Auto Weave: weave the moment somebody close swings at you.
	local function dodge(attacker)
		local now = os.clock()
		if STATE.autoWeave ~= true or now < FIGHT.nextDodge or FIGHT.dodgeOff or selfDodging() then
			return
		end
		local char, root, hum = character()
		local from = attacker and attacker:FindFirstChild("HumanoidRootPart")
		if not char or not from or attacker == char or knocked(char, hum) or not char:FindFirstChild("Fist") then
			return
		end
		if attacker:GetAttribute("RingMatch") ~= char:GetAttribute("RingMatch") then
			return
		end
		local offset = flat(root.Position - from.Position)
		if offset.Magnitude > 8.5 or offset.Magnitude > 1.5 and from.CFrame.LookVector:Dot(offset.Unit) < 0.35 then
			return
		end
		FIGHT.side = -FIGHT.side
		FIGHT.dodgeUntil = now + 0.9
		FIGHT.nextDodge = now + 0.7
		press("Weave", true)
		-- A punch that is still going has to finish before the weave can start, so hold
		-- the button until it does (the game sets your speed to 0 while you weave).
		task.spawn(function()
			local started = nil
			while running() and os.clock() - now < 0.9 do
				if not started and hum.WalkSpeed == 0 then
					started = os.clock()
				end
				if started and os.clock() - started > 0.32 or not started and os.clock() - now > 0.55 then
					break
				end
				task.wait()
			end
			press("Weave", false)
			FIGHT.dodgeUntil = 0
			FIGHT.nextDodge = os.clock() + 0.3
			-- A real weave gives a moment of immunity. If the server stops giving it
			-- (seen twice, after a while in the same server), weaving only wastes time: stop and say so.
			if started and not knocked(char, hum) and hum.Health > 0 then
				if (FIGHT.shieldAt or 0) >= now then
					FIGHT.emptyDodges = 0
				else
					FIGHT.emptyDodges = (FIGHT.emptyDodges or 0) + 1
					if FIGHT.emptyDodges >= 8 and not FIGHT.dodgeOff then
						FIGHT.dodgeOff = true
						notify("Auto Weave paused", "This server stopped protecting you when you weave. Rejoin or hop to get it back")
					end
				end
			end
		end)
	end

	local function ownerOf(part)
		return typeof(part) == "Instance" and part:FindFirstAncestorOfClass("Model") or nil
	end
	local function listen(name, callback)
		pcall(function()
			trackConnection(RemoteEvents[name].OnClientEvent:Connect(function(...)
				if running() then
					pcall(callback, ...)
				end
			end))
		end)
	end
	if type(RemoteEvents) == "table" then
		local function landed(victimPart, attackerPart)
			local victim, attacker = ownerOf(victimPart), ownerOf(attackerPart)
			local char = LocalPlayer.Character
			if not char or not victim or not attacker or victim == attacker then
				return
			end
			if victim == char then
				stats.taken += 1
				local player = Players:GetPlayerFromCharacter(attacker)
				if player then
					FIGHT.hitBy[player] = os.clock()
				end
			elseif attacker == char then
				stats.landed += 1
			end
		end
		listen("PunchImpactEffect", function(victimPart, _, attackerPart)
			landed(victimPart, attackerPart)
		end)
		listen("HeavyImpactEffect", landed)
		listen("PushEffect", function(victimPart, _, attackerPart)
			landed(victimPart, attackerPart)
		end)
		listen("WeaveDodgeEffect", function(first, second)
			local char = LocalPlayer.Character
			if char and (ownerOf(first) == char or ownerOf(second) == char) then
				stats.dodged += ownerOf(first) == char and 1 or 0
			end
		end)
		-- A swing: dodge it, and learn which animation it was so the next one is
		-- seen as soon as it starts.
		listen("AttackSwingEffect", function(part)
			local attacker = ownerOf(part)
			if not attacker or attacker == LocalPlayer.Character then
				return
			end
			local hum = attacker:FindFirstChildOfClass("Humanoid")
			local animator = hum and hum:FindFirstChildOfClass("Animator")
			for _, track in ipairs(animator and animator:GetPlayingAnimationTracks() or {}) do
				local level = track.Priority.Value
				if not track.Looped and level >= Enum.AnimationPriority.Action.Value and level < 1000 and track.TimePosition < 0.7 and track.Animation then
					FIGHT.swings[track.Animation.AnimationId] = true
				end
			end
			dodge(attacker)
		end)
	end
	local function watchCharacter(model)
		local hum = model:WaitForChild("Humanoid", 10)
		local animator = hum and hum:WaitForChild("Animator", 10)
		if animator and running() then
			trackConnection(animator.AnimationPlayed:Connect(function(track)
				if STATE.autoWeave and track.Animation and FIGHT.swings[track.Animation.AnimationId] then
					dodge(model)
				end
			end))
		end
	end
	local function watchPlayer(player)
		if player == LocalPlayer then
			return
		end
		trackConnection(player.CharacterAdded:Connect(watchCharacter))
		if player.Character then
			task.spawn(watchCharacter, player.Character)
		end
	end
	for _, player in ipairs(Players:GetPlayers()) do
		watchPlayer(player)
	end
	trackConnection(Players.PlayerAdded:Connect(watchPlayer))
	trackConnection(Players.PlayerRemoving:Connect(function(player)
		FIGHT.friends[player] = nil
		FIGHT.hitBy[player] = nil
	end))

	-- KOs and knockouts of your own, from the game's own counters.
	local function watchSelf(model)
		trackConnection(model.ChildAdded:Connect(function(child)
			if child.Name == "WeaveForceField" then
				FIGHT.shieldAt = os.clock()
				FIGHT.emptyDodges = 0
				FIGHT.dodgeOff = nil
			end
		end))
		local hum = model:WaitForChild("Humanoid", 10)
		if hum then
			trackConnection(hum.Died:Once(function()
				if running() then
					stats.deaths += 1
					FIGHT.fleeing = false
					noteActivity("Knocked out")
				end
			end))
		end
	end
	trackConnection(LocalPlayer.CharacterAdded:Connect(watchSelf))
	if LocalPlayer.Character then
		task.spawn(watchSelf, LocalPlayer.Character)
	end
	task.spawn(function()
		local list = LocalPlayer:WaitForChild("leaderstats", 60)
		local kills = list and list:WaitForChild("Kills", 30)
		if not kills or not running() then
			return
		end
		local last = boardNumber(LocalPlayer, "Kills")
		trackConnection(kills:GetPropertyChangedSignal("Value"):Connect(function()
			local now = boardNumber(LocalPlayer, "Kills")
			if now > last then
				stats.kos += now - last
				noteActivity("KO! " .. shortNumber(now) .. " in total")
			end
			last = now
		end))
		trackConnection(LocalPlayer:GetAttributeChangedSignal("KillStreak"):Connect(function()
			stats.bestStreak = math.max(stats.bestStreak, tonumber(LocalPlayer:GetAttribute("KillStreak")) or 0)
		end))
	end)
end

-- Player Info: level, health, distance, bounty and streak over everybody's head.
do
	local tags = {}
	local folder = nil
	local function clear()
		for _, tag in pairs(tags) do
			pcall(tag.gui.Destroy, tag.gui)
		end
		table.clear(tags)
		if folder then
			folder:Destroy()
			folder = nil
		end
	end
	hubCleanup(clear)
	local function build(player)
		local gui = Instance.new("BillboardGui")
		gui.Name = "ZinoosFistInfo"
		gui.AlwaysOnTop = true
		gui.Size = UDim2.fromOffset(180, 34)
		gui.StudsOffset = Vector3.new(0, 4.6, 0)
		gui.MaxDistance = 400
		local text = Instance.new("TextLabel")
		text.BackgroundTransparency = 1
		text.Size = UDim2.new(1, 0, 0, 26)
		text.Font = Enum.Font.GothamBold
		text.TextSize = 12
		text.TextStrokeTransparency = 0.4
		text.TextYAlignment = Enum.TextYAlignment.Bottom
		text.TextColor3 = Color3.new(1, 1, 1)
		text.Parent = gui
		local back = Instance.new("Frame")
		back.Position = UDim2.new(0.5, -40, 0, 28)
		back.Size = UDim2.fromOffset(80, 5)
		back.BackgroundColor3 = Color3.fromRGB(25, 20, 40)
		back.BorderSizePixel = 0
		back.Parent = gui
		local bar = Instance.new("Frame")
		bar.Size = UDim2.fromScale(1, 1)
		bar.BorderSizePixel = 0
		bar.Parent = back
		gui.Parent = folder
		tags[player] = { gui = gui, text = text, bar = bar }
		return tags[player]
	end
	local function step()
		if STATE.playerInfo ~= true then
			if folder then
				clear()
			end
			return
		end
		if not folder then
			folder = Instance.new("Folder")
			folder.Name = "ZinoosFistInfo"
			local parent = nil
			pcall(function()
				parent = typeof(gethui) == "function" and gethui() or nil
			end)
			folder.Parent = parent or CoreGui
		end
		local _, root = character()
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= LocalPlayer then
				local model = player.Character
				local hum = model and model:FindFirstChildOfClass("Humanoid")
				local head = model and model:FindFirstChild("Head")
				local tag = tags[player] or build(player)
				if hum and head and hum.Health > 0 then
					local bounty = boardNumber(player, "Bounty")
					local streak = tonumber(player:GetAttribute("KillStreak")) or 0
					local line = "Lv " .. tostring(board(player, "Level") or "?") .. "  ·  " .. math.ceil(hum.Health) .. " HP"
					if root then
						line ..= "  ·  " .. math.floor((head.Position - root.Position).Magnitude) .. " studs"
					end
					if bounty > 0 then
						line = "$" .. shortNumber(bounty) .. " bounty" .. (streak > 1 and ("  ·  " .. streak .. " streak") or "") .. "\n" .. line
					end
					tag.text.Text = line
					local share = math.clamp(hum.Health / math.max(1, hum.MaxHealth), 0, 1)
					tag.bar.Size = UDim2.fromScale(share, 1)
					tag.bar.BackgroundColor3 = Color3.fromRGB(255, 70, 80):Lerp(Color3.fromRGB(110, 230, 130), share)
					tag.text.TextColor3 = model == FIGHT.target and Color3.fromRGB(255, 160, 70) or bounty > 0 and Color3.fromRGB(246, 222, 120) or Color3.new(1, 1, 1)
					tag.gui.Adornee = head
					tag.gui.Enabled = true
				else
					tag.gui.Enabled = false
				end
			end
		end
		for player, tag in pairs(tags) do
			if not player.Parent then
				tag.gui:Destroy()
				tags[player] = nil
			end
		end
	end
	task.spawn(function()
		while running() do
			elevate()
			pcall(step)
			task.wait(0.2)
		end
	end)
end

-- Codes can be sent from anywhere instead of walking to the code guy.
do
	local result = type(CodeInfo) == "table" and type(CodeInfo.RESULT) == "table" and CodeInfo.RESULT or {}
	local words = { Success = "Redeemed", Invalid = "That code does not exist", Inactive = "That code has expired", AlreadyRedeemed = "You already used that code", TooFast = "Too fast, wait a moment", Failed = "The game could not redeem it" }
	STATE.redeemCode = function(code)
		code = string.gsub(tostring(code or ""), "%s+", "")
		if code == "" or type(RemoteEvents) ~= "table" then
			return "Type a code first"
		end
		local sent, status, reward = pcall(function()
			return RemoteEvents.RedeemCode:Fire(code)
		end)
		elevate()
		if not sent then
			return "The game did not answer"
		end
		for name, text in pairs(words) do
			if result[name] ~= nil and result[name] == status then
				if name == "Success" and reward and reward ~= "" then
					text ..= ": " .. tostring(reward)
				end
				return text
			end
		end
		return "The game did not answer"
	end
end

-- Anti AFK. Roblox kicks after 20 idle minutes and the game itself moves you to
-- another server after 19 minutes without a key press. One tap of a key nobody
-- uses (F15) counts for the game, a VirtualUser click counts for Roblox.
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
		vim:SendKeyEvent(true, Enum.KeyCode.F15, false, game)
		task.wait(0.05)
		vim:SendKeyEvent(false, Enum.KeyCode.F15, false, game)
	end)
	STATE.antiAfkOperational = ok
	return ok
end
STATE.pulseAntiAfk = pulseAntiAfk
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
		Author = "Fist Fight Arena",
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
		elseif key == "autoFight" and not on then
			FIGHT.stop()
		elseif key == "autoSprint" and not on and LocalPlayer:GetAttribute("SprintToggled") == true then
			press("Sprint", true)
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
	local fightTab = Window:Tab({ Title = "Fighting", Icon = "swords" })
	local helpTab = Window:Tab({ Title = "Fight Yourself", Icon = "hand" })
	local infoTab = Window:Tab({ Title = "Players", Icon = "users" })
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
				confirm("Use the recommended settings?", "Turns on Auto Fight with the best moves, Hold To Fight, running at low health and Player Info. Who you fight and your look settings stay as they are.", function()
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
	button(homeTab, "Start / Stop Fighting", "Turns Auto Fight on or off", "power", function()
		local on = STATE.autoFight ~= true
		onToggle("autoFight", on)
		syncToggle("autoFight")
		notify(on and "Auto Fight on" or "Auto Fight off", "")
	end)
	local activityInfo = card(homeTab, "Activity", "Waiting for the next thing the hub does.", "list")

	local fightInfo
	do
		local fightBox = section(fightTab, "Auto Fight", "swords")
		toggle(fightBox, "Auto Fight", "autoFight", "Runs up to people and fights them for you with the game's own moves. Move yourself any time (keys, controller or phone stick) and you steer")
		choice(fightBox, "Who To Fight", "Smart (hurt, close, lower level, not in a crowd), Nearest, Weakest (lowest health), Highest Bounty (beat them and their bounty is yours), Whoever Hits Me (only fights back), or the Practice Dummy in the middle", TARGET_OPTIONS, function()
			return STATE.targetMode
		end, function(option)
			STATE.targetMode = option
			FIGHT.target = nil
		end)
		choice(fightBox, "Highest Level To Fight", "Leaves higher levels alone, unless they hit you first", LEVEL_OPTIONS, function()
			return STATE.maxLevel
		end, function(option)
			STATE.maxLevel = option
			FIGHT.target = nil
		end)
		toggle(fightBox, "Skip Friends", "skipFriends", "Never goes after people on your Roblox friends list")
		fightInfo = info(fightBox, "Now", "Off")

		local moveBox = section(fightTab, "Moves", "zap")
		toggle(moveBox, "Slam", "useSlam", "Grabs and slams them as soon as it is ready: big damage and they are down")
		toggle(moveBox, "Heavy Punch", "useHeavy", "Throws a heavy punch whenever it is ready")
		toggle(moveBox, "Stomp Downed Players", "useStomp", "Keeps hitting people while they are on the floor")
		toggle(moveBox, "Push", "usePush", "Pushes people whenever it is ready. It moves them away from you, so the combo is slower with it on")

		local safeBox = section(fightTab, "Staying Alive", "shield")
		toggle(safeBox, "Run At Low Health", "runLow", "Auto Fight gets away when your health is low and comes back when it has grown")
		choice(safeBox, "Run Below", nil, RUN_OPTIONS, function()
			return STATE.runBelow
		end, function(option)
			STATE.runBelow = option
		end)
	end

	do
		local helpBox = section(helpTab, "Helpers", "hand")
		toggle(helpBox, "Hold To Fight", "holdCombo", "For controller and mouse. Hold or tap R2 (or left click) near somebody: it locks on and lands the best combo with slams, heavies and stomps, sprints after them if they back away and saves your last big move for the knockout. You move with the stick and weave with L2 (Space on a keyboard). Works with Auto Fight on too")
		toggle(helpBox, "Auto Equip Fists", "autoEquip", "Takes your fists out whenever your hands are empty, also right after you respawn. Leaves the emojis alone while you use them")
		toggle(helpBox, "Auto Weave", "autoWeave", "Weaves for you the moment somebody close swings at you, in Hold To Fight, Auto Fight or on your own. Careful: after a while the server can stop protecting your weaves until you change server. It tells you and pauses if that happens")
		info(helpBox, "Hands free helpers", "You walk and aim, the hub presses the buttons. These work when Auto Fight is off.")
		toggle(helpBox, "Auto Punch", "punchAssist", "Keeps the combo going on whoever is in front of you and in reach")
		toggle(helpBox, "Auto Stomp", "stompAssist", "Stomps people lying in front of you")
		toggle(helpBox, "Auto Sprint", "autoSprint", "Sprints whenever you walk and have the stamina for it")

		local codeBox = section(helpTab, "Codes", "ticket")
		elevate()
		pcall(function()
			codeBox:Input({
				Title = "Redeem A Code",
				Desc = "Sends it from anywhere, no need to walk to the code guy",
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

	local boardInfo
	do
		local infoBox = section(infoTab, "Player Info", "eye")
		toggle(infoBox, "Show Player Info", "playerInfo", "Level, health, distance, bounty and streak over everybody's head. Yellow has a bounty, orange is who you are fighting")
		local listBox = section(infoTab, "This Server", "list-ordered")
		boardInfo = info(listBox, "Highest bounties", "Loading...")
	end

	do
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
			local shareTag = "ZINOOS-FistFightArena:"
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
		local d = data()
		local level = tonumber(d.Level) or boardNumber(LocalPlayer, "Level")
		local need = math.min(math.round((50 + 33 * math.max(0, level - 1) ^ 1.22) / 5) * 5, 1500)
		setInfo(overview, string.format(
			"%s\nLevel %d (%s / %s EXP)  ·  Cash $%s  ·  Bounty $%s\nKOs %s  ·  Streak %d  ·  Session %s",
			tostring(STATE.detail ~= "" and STATE.detail or "Waiting"),
			level,
			shortNumber(d.Exp),
			shortNumber(need),
			shortNumber(d.Cash),
			shortNumber(boardNumber(LocalPlayer, "Bounty")),
			tostring(board(LocalPlayer, "Kills") or 0),
			tonumber(LocalPlayer:GetAttribute("KillStreak")) or 0,
			clockText(elapsed)
		))
		local lines = {
			string.format("KOs %d  ·  Knocked out %d  ·  Best streak %d", stats.kos, stats.deaths, stats.bestStreak),
			string.format("Hits landed %d  ·  Hits taken %d  ·  Weaved %d", stats.landed, stats.taken, stats.dodged),
			string.format("Slams %d  ·  Heavies %d  ·  Stomps %d  ·  Got away %d", stats.slams, stats.heavies, stats.stomps, stats.runs),
		}
		if STATE.antiAfk == true then
			lines[#lines + 1] = STATE.antiAfkOperational == true and "Anti AFK active" or "Anti AFK waiting for idle"
		end
		for _, item in ipairs(STATE.activity) do
			lines[#lines + 1] = tostring(item)
		end
		setInfo(activityInfo, table.concat(lines, "\n"))
		local function left(name)
			local seconds = (FIGHT.cooldowns[name] or 0) - os.clock()
			return seconds > 0 and string.format("%d s", math.ceil(seconds)) or "ready"
		end
		setInfo(fightInfo, (STATE.autoFight and tostring(STATE.detail) or "Off") .. "\nSlam " .. left("Slam") .. "  ·  Heavy " .. left("Heavy") .. "  ·  Push " .. left("Shove") .. "  ·  Stamina " .. math.floor(FIGHT.stamina()) .. (STATE.autoWeave and FIGHT.dodgeOff and "\nAuto Weave paused: this server stopped protecting your weaves, rejoin or hop" or ""))
		local list = {}
		for _, player in ipairs(Players:GetPlayers()) do
			list[#list + 1] = { player, boardNumber(player, "Bounty"), tonumber(player:GetAttribute("KillStreak")) or 0, boardNumber(player, "Level") }
		end
		table.sort(list, function(a, b)
			if a[2] ~= b[2] then
				return a[2] > b[2]
			end
			return a[4] > b[4]
		end)
		local rows = {}
		for index, entry in ipairs(list) do
			if index <= 8 then
				local name = entry[1].DisplayName
				if entry[1] == LocalPlayer then
					name = STATE.streamerMode and "You" or name .. " (you)"
				end
				rows[index] = string.format("%d. %s  ·  $%s  ·  Lv %s  ·  %d streak", index, name, shortNumber(entry[2]), shortNumber(entry[4]), entry[3])
			end
		end
		setInfo(boardInfo, table.concat(rows, "\n"))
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
-- load. Look settings are never part of it.
do
	local personal = { punchAssist = true, stompAssist = true, autoSprint = true, streamerMode = true, hideOnStart = true, notifications = true, fpsBoost = true, disable3d = true, showFps = true, admin = true }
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
STATE.version = "1.0.2"

if running() then
	elevate()
	local ok, err = xpcall(installHub, debug.traceback)
	if not ok then
		warn("[Zinoos hub] " .. tostring(err))
	end
end

-- Fighting.
task.spawn(function()
	while running() do
		elevate()
		local ok, err = pcall(STATE.stepFight)
		if not ok then
			STATE.lastError = tostring(err)
			STATE.detail = tostring(err)
			task.wait(1)
		else
			task.wait(0.04)
		end
	end
end)

task.spawn(function()
	elevate()
	while running() do
		pcall(hidePausePopup)
		task.wait(0.5)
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
