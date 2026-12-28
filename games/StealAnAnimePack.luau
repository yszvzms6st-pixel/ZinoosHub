-- Zinoos hub for Steal an Anime Pack.
-- Same WindUI window as the other Zinoos games. It steals the best pack from the
-- best stage your speed can handle, runs it home, places it, opens it when it's
-- grown, equips your best characters, trains your speed and claims the free stuff.
-- Everything is walked (pathfinding), never teleported: the server checks movement.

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
local PathfindingService = game:GetService("PathfindingService")

if game.GameId ~= 10701622575 then
	warn("[Zinoos hub] This only runs in Steal an Anime Pack")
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
if typeof(genv.ZinoosAnimeStop) == "function" then
	pcall(genv.ZinoosAnimeStop)
	elevate()
end
genv.ZinoosAnimeGen = (typeof(genv.ZinoosAnimeGen) == "number" and genv.ZinoosAnimeGen or 0) + 1
local token = genv.ZinoosAnimeGen
local function running()
	return genv.ZinoosAnimeGen == token
end

local STAGE_BEST = "Best for my speed"

local STATE = {
	_gen = token,
	autoSteal = true,
	autoRecover = true,
	autoDefend = true,
	showFps = true,
	hidePopups = true,
	dodgeTraps = true,
	autoTraps = true,
	stage = STAGE_BEST,
	autoPlace = true,
	autoOpen = true,
	autoEquipBest = true,
	autoTrain = true,
	trainSeconds = "60",
	autoTreadmillUpgrade = true,
	autoBaseUpgrade = true,
	autoLuckUpgrade = true,
	autoAura = true,
	autoTap = true,
	autoCoach = true,
	autoTutorial = true,
	autoRebirth = false,
	autoClaim = true,
	autoMerge = true,
	autoWeapon = true,
	autoGear = true,
	autoSpins = true,
	autoGrades = false,
	gradeTarget = "S",
	autoTraits = false,
	autoTowers = false,
	towerChoice = "Best open",
	towerMinutes = "5",
	towerEvery = "30",
	autoDungeon = false,
	dungeonChoice = "Double Dungeon",
	dungeonMinutes = "15",
	dungeonEvery = "60",
	traitTarget = "Income x2 or better",
	autoPotions = true,
	autoCodes = true,
	antiAfk = true,
	autoReconnect = false,
	noPausePopup = true,
	skipDiscover = true,
	blockInvitePad = true,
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
genv.ZinoosAnimeState = STATE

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
	if STATE.slowByHub then
		STATE.slowByHub = nil
		pcall(function()
			local remotes = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
			local speed = remotes and remotes:FindFirstChild("Speed")
			local slow = speed and speed:FindFirstChild("SetSlowMode")
			if slow then
				task.spawn(slow.InvokeServer, slow, false)
			end
		end)
	end
	if genv.ZinoosAnimeGen == token then
		genv.ZinoosAnimeGen = token + 1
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
genv.ZinoosAnimeStop = shutdownHub
local function unloadHub()
	shutdownHub()
end

local CONFIG_PATH = "Rayfield/Configurations/ZinoosHub/StealAnAnimePack_" .. tostring(LocalPlayer.UserId) .. ".rfld"

local FLAG_KEYS = {
	AutoSteal = "autoSteal",
	AutoRecover = "autoRecover",
	AutoDefend = "autoDefend",
	AutoPlace = "autoPlace",
	AutoOpen = "autoOpen",
	AutoEquipBest = "autoEquipBest",
	AutoTrain = "autoTrain",
	AutoTreadmillUpgrade = "autoTreadmillUpgrade",
	AutoBaseUpgrade = "autoBaseUpgrade",
	AutoLuckUpgrade = "autoLuckUpgrade",
	AutoAura = "autoAura",
	AutoTap = "autoTap",
	AutoCoach = "autoCoach",
	AutoTutorial = "autoTutorial",
	AutoRebirth = "autoRebirth",
	AutoClaim = "autoClaim",
	AutoMerge = "autoMerge",
	AutoWeapon = "autoWeapon",
	AutoGear = "autoGear",
	AutoSpins = "autoSpins",
	AutoGrades = "autoGrades",
	AutoTraits = "autoTraits",
	AutoTowers = "autoTowers",
	DodgeTraps = "dodgeTraps",
	AutoTraps = "autoTraps",
	AutoDungeon = "autoDungeon",
	AutoPotions = "autoPotions",
	AutoCodes = "autoCodes",
	AntiAfk = "antiAfk",
	AutoReconnect = "autoReconnect",
	NoPausePopup = "noPausePopup",
	SkipDiscover = "skipDiscover",
	BlockInvitePad = "blockInvitePad",
	FpsBoost = "fpsBoost",
	Disable3d = "disable3d",
	HideOnStart = "hideOnStart",
	ShowFps = "showFps",
	HidePopups = "hidePopups",
	StreamerMode = "streamerMode",
	Notifications = "notifications",
}

local STAGE_OPTIONS = { STAGE_BEST }
for index = 1, 14 do
	STAGE_OPTIONS[#STAGE_OPTIONS + 1] = "Stage " .. index
end
local TRAIN_OPTIONS = { "30", "60", "120", "300" }
local GRADE_OPTIONS = { "A", "A+", "S", "S+", "Z", "Z+", "God", "Infinity", "Omega" }
local TRAIT_OPTIONS = { "Any income trait", "Income x2 or better", "Blessed (x3)" }
local TOWER_OPTIONS = { "Best open" }
for index = 1, 11 do
	TOWER_OPTIONS[#TOWER_OPTIONS + 1] = "Stage" .. index
end
local TOWER_MINUTE_OPTIONS = { "3", "5", "10", "20" }
local TOWER_EVERY_OPTIONS = { "15", "30", "60", "120" }
local DUNGEON_OPTIONS = { "Double Dungeon", "Infinity Castle" }
local DUNGEON_LABELS = { ["Double Dungeon"] = "Double Dugeons", ["Infinity Castle"] = "Infinity Castle" }
local DUNGEON_MINUTE_OPTIONS = { "10", "15", "30", "60", "Until my team falls" }
local DUNGEON_EVERY_OPTIONS = { "30", "60", "120", "240" }
local KEY_OPTIONS = { "RightControl", "RightShift", "LeftAlt", "Insert", "End", "Home" }
local CHOICES = {
	Stage = { key = "stage", options = STAGE_OPTIONS },
	TrainSeconds = { key = "trainSeconds", options = TRAIN_OPTIONS },
	ToggleKey = { key = "toggleKey", options = KEY_OPTIONS },
	WindTheme = { key = "windTheme" },
	HubSize = { key = "hubSize", options = { "Compact", "Normal", "Large" } },
	GradeTarget = { key = "gradeTarget", options = GRADE_OPTIONS },
	TraitTarget = { key = "traitTarget", options = TRAIT_OPTIONS },
	TowerChoice = { key = "towerChoice", options = TOWER_OPTIONS },
	TowerMinutes = { key = "towerMinutes", options = TOWER_MINUTE_OPTIONS },
	TowerEvery = { key = "towerEvery", options = TOWER_EVERY_OPTIONS },
	DungeonChoice = { key = "dungeonChoice", options = DUNGEON_OPTIONS },
	DungeonMinutes = { key = "dungeonMinutes", options = DUNGEON_MINUTE_OPTIONS },
	DungeonEvery = { key = "dungeonEvery", options = DUNGEON_EVERY_OPTIONS },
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

local stats = { taps = 0, coaches = 0, auras = 0, steals = 0, lost = 0, placed = 0, opened = 0, upgrades = 0, claimed = 0, rebirths = 0, trained = 0 }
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

local function character()
	local char = LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if root and hum and hum.Health > 0 then
		return char, root, hum
	end
	return nil
end

-- Dungeons ---------------------------------------------------------------------
-- A Dungeon is its own server: the game teleports you there and back. The main
-- game hub writes a small ticket file before it starts one, so this same script,
-- loaded again in the dungeon server, knows the hub sent you and for how long.
-- A dungeon you start yourself (no fresh ticket) is left alone.
local DUNGEON_PLACE = 135412798316370
local DUNGEON_TICKET = "ZinoosHub/AnimeDungeon.json"
local HUB_LOADER = 'loadstring(game:HttpGet("https://raw.githubusercontent.com/yszvzms6st-pixel/ZinoosHub/main/ZinoosHub.luau"))()'
local function readTicket()
	if typeof(readfile) ~= "function" or typeof(isfile) ~= "function" then
		return nil
	end
	local ok, data = pcall(function()
		if not isfile(DUNGEON_TICKET) then
			return nil
		end
		return HttpService:JSONDecode(readfile(DUNGEON_TICKET))
	end)
	return ok and type(data) == "table" and data or nil
end
local function writeTicket(data)
	if typeof(writefile) ~= "function" then
		return
	end
	if typeof(makefolder) == "function" then
		pcall(makefolder, "ZinoosHub")
	end
	pcall(function()
		writefile(DUNGEON_TICKET, HttpService:JSONEncode(data))
	end)
end
-- Load the hub again after the teleport (to the dungeon and back).
local function queueHub()
	local queue = typeof(queue_on_teleport) == "function" and queue_on_teleport
		or (typeof(syn) == "table" and typeof(syn.queue_on_teleport) == "function" and syn.queue_on_teleport)
	if queue and not getgenv().ZinoosHubQueued then
		-- The loader also queues itself on teleport; only one of them may.
		getgenv().ZinoosHubQueued = true
		pcall(queue, HUB_LOADER)
	end
end

if game.PlaceId == DUNGEON_PLACE then
	STATE.dungeonMode = true
	STATE.status = "In the Dungeon"
	local ticket = readTicket()
	local fresh = ticket and ticket.state == "going" and os.time() - (tonumber(ticket.startedAt) or 0) <= 300
	-- Already inside (the hub got loaded a second time here): carry on with the
	-- same timer instead of treating it as your own dungeon.
	local resumed = ticket and ticket.state == "inside" and os.time() - (tonumber(ticket.arrivedAt) or 0) < 3 * 3600
	-- A dungeon you went into yourself: the hub still helps (auto battle,
	-- replay, AFK) but never takes you out on its own.
	local hubTrip = (fresh or resumed) and true or false
	if not hubTrip then
		ticket = nil
	end
	local remotes = ReplicatedStorage:WaitForChild("Remotes", 30)
	local towers = remotes and remotes:WaitForChild("Towers", 30)
	local function towerFire(name, ...)
		local target = towers and towers:FindFirstChild(name)
		if target and target:IsA("RemoteEvent") then
			pcall(target.FireServer, target, ...)
		end
	end
	local function gems()
		local ok, value = pcall(function()
			local receiver = require(ReplicatedStorage:WaitForChild("Shared").Modules.DataReceiver)
			return receiver.Data.Player.Gems
		end)
		elevate()
		return ok and tonumber(value) or 0
	end
	local function defeated()
		local gui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		local hud = gui and gui:FindFirstChild("DungeonHud")
		local frame = hud and hud:FindFirstChild("Defeat", true)
		return frame ~= nil and frame:IsA("GuiObject") and frame.Visible
	end
	-- This run's wave, from the banner ("Wave 12  •  BOSS"); the BestWave
	-- attribute is your all-time best, not the current run.
	local function wave()
		local gui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
		local hud = gui and gui:FindFirstChild("DungeonHud")
		local label = hud and hud:FindFirstChild("wAVE", true)
		return label and label:IsA("TextLabel") and tonumber(string.match(label.Text, "%d+")) or 0
	end

	local D = {
		auto = true,
		autoUlt = true,
		replay = true,
		afk = true,
		treadmill = true,
		untilFall = hubTrip and ticket.untilFall == true or false,
		leaveNow = false,
		runs = 1,
		bestWave = 0,
	}
	STATE.dungeon = D
	if hubTrip then
		if not resumed then
			ticket.state = "inside"
			ticket.arrivedAt = os.time()
			ticket.gemsBefore = gems()
			writeTicket(ticket)
		end
		local minutes = D.untilFall and 60 or math.clamp(tonumber(ticket.minutes) or 15, 1, 120)
		D.endsAt = (tonumber(ticket.arrivedAt) or os.time()) + minutes * 60
		D.gemsBefore = tonumber(ticket.gemsBefore) or gems()
		D.bestWave = tonumber(ticket.bestWave) or 0
	else
		D.gemsBefore = gems()
	end
	local function applySwitches()
		towerFire("SetAuto", D.auto)
		towerFire("SetAutoUlt", D.autoUlt)
		towerFire("SetAfk", D.afk)
	end
	local function leave()
		D.leaveNow = true
	end
	-- Dungeon treadmill: the game's own button puts a treadmill next to you
	-- and you run on it (Speed training) while your team fights. Seen live:
	-- +5.9B Speed in 6 s. Player attribute DungeonTreadmill is set while on it.
	local treadmillControl = nil
	local function treadmillRunning()
		return LocalPlayer:GetAttribute("DungeonTreadmill") ~= nil
	end
	local function toggleTreadmill()
		if not treadmillControl then
			local ok, module = pcall(function()
				return require(LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Client"):WaitForChild("Controllers"):WaitForChild("DungeonTreadmill", 10))
			end)
			treadmillControl = ok and type(module) == "table" and module or nil
		end
		if treadmillControl and type(treadmillControl.Toggle) == "function" then
			pcall(treadmillControl.Toggle)
		end
		elevate()
	end

	-- Small window: what's happening and the switches that matter in here.
	task.spawn(function()
		elevate()
		local url = "https://github.com/Footagesus/WindUI/releases/download/1.6.66/main.lua"
		local caches = type(genv.ZinoosWindUISources) == "table" and genv.ZinoosWindUISources or {}
		genv.ZinoosWindUISources = caches
		local source = caches[url]
		if type(source) ~= "string" or #source < 1000 then
			local ok, body = pcall(function()
				return game:HttpGet(url)
			end)
			elevate()
			if not ok or type(body) ~= "string" or #body < 1000 then
				return
			end
			source = body
			caches[url] = source
		end
		local chunk = loadstring(source, "=WindUI")
		local okLib, WindUI = pcall(chunk or function() end)
		elevate()
		if not okLib or type(WindUI) ~= "table" or not running() then
			return
		end
		local okWin, Window = pcall(function()
			return WindUI:CreateWindow({
				Title = "Zinoos Hub",
				Icon = "sparkles",
				Author = "Steal an Anime Pack · Dungeon",
				Folder = "ZinoosHub",
				Size = UDim2.fromOffset(460, 360),
				Theme = "Dark",
				Resizable = true,
				SideBarWidth = 150,
				HideSearchBar = true,
				ToggleKey = Enum.KeyCode.RightControl,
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
		end)
		elevate()
		if not okWin or type(Window) ~= "table" then
			return
		end
		hubCleanup(function()
			pcall(Window.Destroy, Window)
		end)
		local tab = Window:Tab({ Title = "Dungeon", Icon = "swords" })
		local status = tab:Paragraph({ Title = "Dungeon", Desc = "Starting..." })
		local function toggle(title, desc, key, apply)
			pcall(function()
				tab:Toggle({
					Title = title,
					Desc = desc,
					Value = D[key],
					Callback = function(value)
						elevate()
						D[key] = value == true
						if apply then
							applySwitches()
						end
					end,
				})
			end)
		end
		toggle("Auto Battle", "The game's own Auto: your team walks and fights by itself", "auto", true)
		toggle("Auto Ult", "Your units use their ult as soon as it's charged", "autoUlt", true)
		toggle("Auto Replay", "Starts again when your team falls", "replay", false)
		toggle("AFK Mode", "The game's AFK mode, so you don't get kicked", "afk", true)
		toggle("Run On Treadmill", "Puts down the game's dungeon treadmill next to you and keeps you running on it (Speed) while your team fights", "treadmill", false)
		if hubTrip then
			toggle("Stay Until My Team Falls", "Ignore the timer and keep going until your team falls", "untilFall", false)
			pcall(function()
				tab:Button({
					Title = "Stay 10 More Minutes",
					Icon = "clock",
					Callback = function()
						D.endsAt = math.max(D.endsAt or os.time(), os.time()) + 600
					end,
				})
			end)
		end
		pcall(function()
			tab:Button({
				Title = "Leave Dungeon Now",
				Desc = "Back to the main game, the hub starts stealing again",
				Icon = "log-out",
				Callback = function()
					elevate()
					leave()
				end,
			})
		end)
		pcall(Window.SelectTab, Window, 1)
		-- Start closed (the Zinoos button at the top opens it). WindUI opens
		-- itself just after it's made, so close it once it has settled.
		for _, delay in ipairs({ 0.8, 1.6, 3 }) do
			task.delay(delay, function()
				elevate()
				local frame = Window.UIElements and Window.UIElements.Main
				if running() and typeof(frame) == "Instance" and frame.Parent and frame:IsA("GuiObject") and frame.Visible then
					pcall(Window.Close, Window)
				end
			end)
		end
		elevate()
		while running() do
			local left = ""
			if hubTrip then
				left = D.untilFall and "until your team falls" or (math.max(0, (D.endsAt or os.time()) - os.time()) // 60 .. " min left")
			else
				left = "you started this one, leave whenever you want"
			end
			local text = string.format("Wave %d · run %d · best wave %d\n+%d Gems so far\n%s", wave(), D.runs, D.bestWave, math.max(0, gems() - D.gemsBefore), left)
			pcall(status.SetDesc, status, text)
			elevate()
			task.wait(1)
		end
	end)

	task.wait(4)
	applySwitches()
	local treadmillAt = 0
	while running() do
		task.wait(1)
		D.bestWave = math.max(D.bestWave, wave())
		if os.clock() - treadmillAt > 5 then
			treadmillAt = os.clock()
			if D.treadmill == treadmillRunning() then
				-- already as wanted
			elseif not D.leaveNow then
				toggleTreadmill()
			end
		end
		if D.leaveNow then
			break
		end
		if hubTrip and not D.untilFall and os.time() >= D.endsAt then
			break
		end
		if defeated() then
			if hubTrip and (D.untilFall or (not D.untilFall and D.endsAt - os.time() < 45)) then
				break
			end
			if D.replay then
				task.wait(2)
				towerFire("Replay")
				D.runs += 1
				task.wait(4)
				applySwitches()
			end
		end
		STATE.status = string.format("In the Dungeon · wave %d · run %d", wave(), D.runs)
	end
	if not running() then
		return
	end
	if hubTrip then
		ticket.state = "done"
		ticket.leftAt = os.time()
		ticket.gems = math.max(0, gems() - D.gemsBefore)
		ticket.wave = D.bestWave
		ticket.runs = D.runs
		ticket.reported = false
		writeTicket(ticket)
	end
	STATE.status = "Leaving the Dungeon"
	queueHub()
	while running() do
		towerFire("Exit")
		task.wait(20)
	end
	return
end

-- Game modules ----------------------------------------------------------------
local Shared = ReplicatedStorage:WaitForChild("Shared")
local RemoteRoot = ReplicatedStorage:WaitForChild("Remotes")
local function gameModule(instance)
	local ok, result = pcall(require, instance)
	elevate()
	return ok and result or nil
end
local DataReceiver = gameModule(Shared.Modules.DataReceiver)
local PlacementUtil = gameModule(Shared.Utilities.PlacementUtil)
local PacksConfig = gameModule(Shared.Configs.PacksConfig)
local StageConfig = gameModule(Shared.Configs.StageConfig)
local TutorialConfig = gameModule(Shared.Configs.TutorialConfig)
local TreadmillConfig = gameModule(Shared.Configs.TreadmillConfig)
local LuckMachineConfig = gameModule(Shared.Configs.LuckMachineConfig)
local AurasConfig = gameModule(Shared.Configs.AurasConfig)
local CoachConfig = gameModule(Shared.Configs.CoachConfig)
local SpeedConfig = gameModule(Shared.Configs.SpeedConfig)
local AdminAbuseConfig = gameModule(Shared.Configs.AdminAbuseConfig)
local Extra = {
	Hatchery = gameModule(Shared.Utilities.HatcheryUtil),
	BaseUpgrade = gameModule(Shared.Configs.BaseUpgradeConfig),
	Items = gameModule(Shared.Configs.ItemConfig),
	Cosmetic = gameModule(Shared.Utilities.CosmeticUtil),
	PlotUtil = gameModule(Shared.Utilities.PlotUtil),
	Weapons = gameModule(Shared.Configs.WeaponConfig),
	Grades = gameModule(Shared.Configs.GradeConfig),
	Traits = gameModule(Shared.Configs.TraitConfig),
	Towers = gameModule(Shared.Configs.TowerConfig),
	TowerUtil = gameModule(Shared.Utilities.TowerUtil),
	DungeonUtil = gameModule(Shared.Utilities.DungeonUtil),
	Characters = gameModule(Shared.Configs.CharacterConfig),
}
elevate()

-- The game sends your save to the client as JSON; DataReceiver keeps it.
local function playerData()
	local data = DataReceiver and DataReceiver.Data
	return type(data) == "table" and type(data.Player) == "table" and data.Player or {}
end
local function serverData()
	local data = DataReceiver and DataReceiver.Data
	return type(data) == "table" and type(data.Server) == "table" and data.Server or {}
end
local function cash()
	return tonumber(playerData().Cash) or 0
end
local function speedStat()
	return tonumber(playerData().Speed) or 0
end
local function packsData()
	local inventory = playerData().Inventory
	local packs = type(inventory) == "table" and inventory.Packs
	return type(packs) == "table" and packs or {}
end
local function backpack()
	local list = packsData().Backpack
	return type(list) == "table" and list or {}
end
local function placedList()
	local list = packsData().Placed
	return type(list) == "table" and list or {}
end
-- The pack you're carrying right now (the server tracks steals per player).
local function carrying()
	local stealing = serverData().Stealing
	return type(stealing) == "table" and stealing[tostring(LocalPlayer.UserId)] or nil
end

local function remote(namespace, name)
	local folder = RemoteRoot:FindFirstChild(namespace)
	return folder and folder:FindFirstChild(name) or nil
end
local function invoke(namespace, name, ...)
	if not running() then
		return false, "stopped"
	end
	local target = remote(namespace, name)
	if not target or not target:IsA("RemoteFunction") then
		return false, "missing remote " .. namespace .. "/" .. name
	end
	local packed = table.pack(...)
	local ok, result = pcall(function()
		return target:InvokeServer(table.unpack(packed, 1, packed.n))
	end)
	elevate()
	if not ok then
		return false, result
	end
	return true, result
end
local function fire(namespace, name, ...)
	local target = remote(namespace, name)
	if target and target:IsA("RemoteEvent") then
		pcall(target.FireServer, target, ...)
		return true
	end
	return false
end
local function succeeded(ok, result)
	return ok and (result == true or (type(result) == "table" and result.Success == true))
end
local function reasonOf(ok, result)
	if not ok then
		return tostring(result)
	end
	if type(result) == "table" then
		return tostring(result.Reason or result.Message or "refused")
	end
	return tostring(result)
end

-- Your plot ---------------------------------------------------------------------
local function myPlot()
	local plots = Workspace:FindFirstChild("Plots")
	if not plots then
		return nil
	end
	if PlacementUtil and type(PlacementUtil.GetPlayerPlot) == "function" then
		local ok, info = pcall(PlacementUtil.GetPlayerPlot, LocalPlayer)
		elevate()
		if ok and type(info) == "table" and info.Name ~= nil then
			local plot = plots:FindFirstChild(tostring(info.Name))
			if plot then
				return plot
			end
		elseif ok and typeof(info) == "Instance" then
			return info
		end
	end
	for _, plot in ipairs(plots:GetChildren()) do
		local label = plot:FindFirstChild("Sign") and plot.Sign:FindFirstChild("DisplayName", true)
		if label and label:IsA("TextLabel") and label.Text == LocalPlayer.DisplayName then
			return plot
		end
	end
	return nil
end
local function homePoint()
	local plot = myPlot()
	local model = plot and plot:FindFirstChild("PlotModel")
	local spawn = model and model:FindFirstChild("SpawnPoint")
	return spawn and spawn.Position or nil
end
local function inOwnPlot()
	if not PlacementUtil or type(PlacementUtil.IsPlayerInOwnedPlot) ~= "function" then
		return false
	end
	local ok, inside = pcall(PlacementUtil.IsPlayerInOwnedPlot, LocalPlayer)
	return ok and inside == true
end

-- Treadmill: stepping on one locks you into training, so walking routes avoid
-- every treadmill, and the hub steps off yours before it goes anywhere.
local function training()
	return LocalPlayer:GetAttribute("TrainingOnTreadmill") ~= nil
end
local function leaveTreadmill()
	if not training() then
		return true
	end
	fire("Treadmill", "ExitRequest")
	local started = os.clock()
	while training() and os.clock() - started < 3 and running() do
		task.wait(0.1)
	end
	task.wait(0.3)
	return not training()
end

local avoidParts = {}
local function clearAvoid()
	for _, part in ipairs(avoidParts) do
		pcall(part.Destroy, part)
	end
	table.clear(avoidParts)
end
hubCleanup(clearAvoid)
local avoidRefreshed = 0
local function refreshAvoid()
	if os.clock() - avoidRefreshed < 30 and #avoidParts > 0 then
		return
	end
	avoidRefreshed = os.clock()
	clearAvoid()
	local plots = Workspace:FindFirstChild("Plots")
	for _, plot in ipairs(plots and plots:GetChildren() or {}) do
		local treadmill = plot:FindFirstChild("Treadmil")
		if treadmill and treadmill:IsA("Model") then
			local ok, cf, size = pcall(treadmill.GetBoundingBox, treadmill)
			if ok then
				local part = Instance.new("Part")
				part.Name = "ZinoosAvoid"
				part.Anchored = true
				part.CanCollide = false
				part.CanTouch = false
				part.CanQuery = false
				part.Transparency = 1
				part.CFrame = cf
				part.Size = size + Vector3.new(8, 6, 8)
				local modifier = Instance.new("PathfindingModifier")
				modifier.Label = "ZinoosAvoid"
				modifier.Parent = part
				part.Parent = Workspace
				avoidParts[#avoidParts + 1] = part
			end
		end
	end
end

local function flat(a, b)
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

-- How early to let go so the coast ends on the target. A release of
-- glideFactor x speed (it had learned ~0.3, about 90 studs) plus Slow Mode
-- braking that coast left a long walk at speed 20 onto the pack and the spot.
function STATE.glideReach(speed)
	-- ~0.30 is a full-speed coast (about 90 studs at walk speed 292). Letting
	-- go that early, then braking, is what made the last stretch a crawl.
	local factor = math.clamp(tonumber(STATE.glideFactor) or 0.30, 0.12, 0.40)
	return math.clamp((tonumber(speed) or 0) * factor, 12, 110)
end

-- The walk speed the game itself gives your Speed stat. After a guard ragdolls
-- you, the game's ragdoll code puts WalkSpeed back to 50 and its speed code only
-- fixes it once you stop and start walking again, which a non-stop walk never
-- does. The hub puts back exactly the game's own value (never more: the server
-- snaps anything faster back).
local function expectedWalkSpeed()
	if not SpeedConfig or type(SpeedConfig.ToWalkSpeed) ~= "function" then
		return nil
	end
	local ok, value = pcall(SpeedConfig.ToWalkSpeed, speedStat(), playerData().SlowMode == true)
	if not ok or not tonumber(value) then
		return nil
	end
	value = tonumber(value)
	local stealing = serverData().Stealing
	local mine = type(stealing) == "table" and stealing[tostring(LocalPlayer.UserId)] or nil
	if type(mine) == "table" and mine.Heavy and AdminAbuseConfig and type(AdminAbuseConfig.GetCarrySpeedMultiplier) == "function" then
		local okMult, mult = pcall(AdminAbuseConfig.GetCarrySpeedMultiplier, mine.Weight)
		if okMult and tonumber(mult) and mult < 1 then
			local minimum = AdminAbuseConfig.Rocket and AdminAbuseConfig.Rocket.CarrySpeed and tonumber(AdminAbuseConfig.Rocket.CarrySpeed.MinimumWalkSpeed) or 0
			value = math.max(value * mult, minimum)
		end
	end
	return value
end
-- Walk like a player: Humanoid:Move sets MoveDirection, which is what the
-- game's speed code watches to give you your real walk speed. MoveTo leaves
-- MoveDirection at zero, so the game thinks you're standing still and keeps
-- you at the slow base speed.
-- Roblox's own controls call Humanoid:Move with your (zero) input every frame,
-- so the hub re-applies its direction every frame right after them. It only
-- steers while it is walking you somewhere; otherwise your controls are yours.
local drive = { direction = nil, untilT = 0 }
do
	local BIND = "ZinoosAnimeWalk"
	pcall(RunService.UnbindFromRenderStep, RunService, BIND)
	RunService:BindToRenderStep(BIND, Enum.RenderPriority.Last.Value - 1, function()
		if not running() then
			return
		end
		local direction = drive.direction
		if not direction or os.clock() > drive.untilT then
			return
		end
		local _, _, hum = character()
		if hum then
			hum:Move(direction, false)
		end
	end)
	hubCleanup(function()
		pcall(RunService.UnbindFromRenderStep, RunService, BIND)
	end)
end
-- The Friend Boost pad (workspace.FriendBoost.Hitbox) opens Roblox's Invite
-- Friends window whenever you step on it, and it sits on the straight line
-- between the plots and the stages. Every walk and run bends around it: if
-- the straight line to where you're going passes over the pad, aim for a
-- point beside it first. Once you're past, the line is clear again.
local function invitePadDetour(from, target)
	local folder = Workspace:FindFirstChild("FriendBoost")
	local pad = folder and folder:FindFirstChild("Hitbox")
	if not pad or not pad:IsA("BasePart") then
		return target
	end
	local center = Vector3.new(pad.Position.X, 0, pad.Position.Z)
	local radius = math.max(pad.Size.X, pad.Size.Z) * 0.75 + 5
	local start = Vector3.new(from.X, 0, from.Z)
	local goal = Vector3.new(target.X, 0, target.Z)
	if (start - center).Magnitude <= radius then
		return target -- already on/next to it: just carry on out
	end
	if (goal - center).Magnitude <= radius then
		-- Never aim at a spot on the pad itself: aim at its edge instead.
		local away = goal - center
		away = away.Magnitude > 0.5 and away.Unit or (start - center).Unit
		local point = center + away * (radius + 4)
		return Vector3.new(point.X, target.Y, point.Z)
	end
	local segment = goal - start
	local length = segment.Magnitude
	if length < 1 then
		return target
	end
	local t = math.clamp((center - start):Dot(segment) / (length * length), 0, 1)
	local closest = start + segment * t
	if (closest - center).Magnitude >= radius then
		return target
	end
	-- Go round on the side you're already on.
	local side = Vector3.new(-segment.Z, 0, segment.X).Unit
	if (start - center):Dot(side) < 0 then
		side = -side
	end
	local point = center + side * (radius + 4)
	return Vector3.new(point.X, target.Y, point.Z)
end

-- Traps (workspace.Game.PlayerTraps): players drop them inside the stages
-- (never on plots or the road, those are safe zones); stepping on one
-- freezes you 7 s, long enough for a guard to catch you. Every walk bends
-- around active traps, and packs lying on one are skipped.
local traps = {}
function traps.list()
	local game_ = Workspace:FindFirstChild("Game")
	local folder = game_ and game_:FindFirstChild("PlayerTraps")
	local out = {}
	for _, model in ipairs(folder and folder:GetChildren() or {}) do
		if model:IsA("Model") and model:GetAttribute("TrapActive") == true then
			local hitbox = model:FindFirstChild("Hitbox")
			local okPivot, pivot = pcall(model.GetPivot, model)
			if okPivot then
				local size = hitbox and hitbox:IsA("BasePart") and math.max(hitbox.Size.X, hitbox.Size.Z) or 6
				out[#out + 1] = {
					model = model,
					center = Vector3.new(pivot.Position.X, 0, pivot.Position.Z),
					radius = size / 2 + 4,
					mine = model:GetAttribute("OwnerUserId") == LocalPlayer.UserId,
				}
			end
		end
	end
	return out
end
function traps.near(point, extra)
	for _, trap in ipairs(traps.list()) do
		if (Vector3.new(point.X, 0, point.Z) - trap.center).Magnitude <= trap.radius + (extra or 0) then
			return trap
		end
	end
	return nil
end
function traps.detour(from, target)
	if STATE.dodgeTraps ~= true then
		return target
	end
	local start = Vector3.new(from.X, 0, from.Z)
	local goal = Vector3.new(target.X, 0, target.Z)
	local segment = goal - start
	local length = segment.Magnitude
	if length < 1 then
		return target
	end
	local nearest, nearestT = nil, math.huge
	for _, trap in ipairs(traps.list()) do
		if (start - trap.center).Magnitude > trap.radius and (goal - trap.center).Magnitude > trap.radius then
			local t = math.clamp((trap.center - start):Dot(segment) / (length * length), 0, 1)
			if (start + segment * t - trap.center).Magnitude < trap.radius and t < nearestT then
				nearest, nearestT = trap, t
			end
		end
	end
	if not nearest then
		return target
	end
	local side = Vector3.new(-segment.Z, 0, segment.X).Unit
	if (start - nearest.center):Dot(side) < 0 then
		side = -side
	end
	local point = nearest.center + side * (nearest.radius + 3)
	return Vector3.new(point.X, target.Y, point.Z)
end
STATE.traps = traps

-- The plots sit in a column and the stages in a line along one road. Rock
-- walls stand between the top/bottom plots and the stages, so going straight
-- from a corner plot runs into a wall. Every trip between the plots and the
-- stages (both ways) goes through the road entrance in front of Stage 1.
local stageArea
local function roadGate()
	local packs = Workspace:FindFirstChild("Game") and Workspace.Game:FindFirstChild("Packs")
	local first = packs and packs:FindFirstChild("Stage1")
	local area = first and stageArea and stageArea(first)
	if not area then
		return nil
	end
	local center = area.cf.Position
	return Vector3.new(center.X - area.size.X / 2 - 20, center.Y, center.Z)
end
STATE.roadGate = roadGate
local function steer(root, hum, target)
	local gate = roadGate()
	if gate then
		local fromSide = root.Position.X - gate.X
		local toSide = target.X - gate.X
		-- On opposite sides of the entrance and not at it yet: go to it first.
		if fromSide * toSide < 0 and math.abs(fromSide) > 8 and flat(root.Position, gate) > 10 then
			target = Vector3.new(gate.X, target.Y, gate.Z)
		end
	end
	target = invitePadDetour(root.Position, target)
	target = traps.detour(root.Position, target)
	local offset = Vector3.new(target.X - root.Position.X, 0, target.Z - root.Position.Z)
	if offset.Magnitude < 0.5 then
		drive.direction = nil
		hum:Move(Vector3.zero, false)
	else
		drive.direction = offset.Unit
		drive.untilT = os.clock() + 0.5
	end
end

local function stopMoving()
	drive.direction = nil
	local _, _, hum = character()
	if hum then
		hum:Move(Vector3.zero, false)
	end
end
hubCleanup(stopMoving)

local function fixWalkSpeed(char, hum)
	if not hum or hum.Health <= 0 or hum.PlatformStand or hum.Sit or training() then
		return
	end
	if char:GetAttribute("Ragdolled") == true or char:GetAttribute("TrapImmobilized") == true then
		return
	end
	local wanted = expectedWalkSpeed()
	if wanted and hum.MoveDirection.Magnitude > 0.05 and math.abs(hum.WalkSpeed - wanted) > 0.5 and hum.WalkSpeed > 0 then
		hum.WalkSpeed = wanted
	end
end

-- Walks with PathfindingService (no teleports). goal() is read again on every
-- re-path so moving targets work. Stops when done() says so or after timeout.
-- True when the straight line from a to b crosses a treadmill (stepping on one
-- locks you into training). Uses the same boxes the pathfinder avoids.
local function lineHitsAvoid(a, b)
	if #avoidParts == 0 then
		return false
	end
	local flatA = Vector3.new(a.X, 0, a.Z)
	local flatB = Vector3.new(b.X, 0, b.Z)
	local length = (flatB - flatA).Magnitude
	local steps = math.max(1, math.ceil(length / 4))
	for _, part in ipairs(avoidParts) do
		if part.Parent then
			local half = part.Size / 2
			local center = Vector3.new(part.Position.X, 0, part.Position.Z)
			-- Quick reject: box far from the line's span.
			local reach = math.max(half.X, half.Z) * 1.5
			local closestT = length > 0 and math.clamp((center - flatA):Dot(flatB - flatA) / (length * length), 0, 1) or 0
			if (flatA + (flatB - flatA) * closestT - center).Magnitude <= reach then
				for i = 0, steps do
					local point = flatA:Lerp(flatB, i / steps)
					local inside = part.CFrame:PointToObjectSpace(Vector3.new(point.X, part.Position.Y, point.Z))
					if math.abs(inside.X) <= half.X and math.abs(inside.Z) <= half.Z then
						return true
					end
				end
			end
		end
	end
	return false
end

-- Walks like a player (no teleports). Runs straight at the target, like the
-- run home, which is the fastest way and what the map is built for. It only
-- falls back to PathfindingService when the straight line crosses a treadmill
-- or you stop making progress (a wall or prop in the way). goal() is read
-- every tick so moving targets work. Stops when done() says so or on timeout.
local function walkTo(goal, timeout, done)
	refreshAvoid()
	local started = os.clock()
	local points, index = {}, 1
	local pathUntil = 0
	local lastPos, stuckSince = nil, os.clock()
	local function computePath(root, target)
		points, index = {}, 1
		pcall(function()
			local path = PathfindingService:CreatePath({
				AgentRadius = 2.5,
				AgentHeight = 5,
				AgentCanJump = true,
				WaypointSpacing = 12,
				Costs = { ZinoosAvoid = math.huge },
			})
			path:ComputeAsync(root.Position, target)
			if path.Status == Enum.PathStatus.Success then
				points = path:GetWaypoints()
			end
		end)
	end
	while running() and os.clock() - started < timeout do
		local char, root, hum = character()
		if not root then
			return false
		end
		if done and done(root) then
			hum:Move(Vector3.zero, false)
			return true
		end
		if training() then
			leaveTreadmill()
		end
		fixWalkSpeed(char, hum)
		local target = goal()
		if typeof(target) ~= "Vector3" then
			return false
		end
		local usePath = os.clock() < pathUntil
		if not usePath and lineHitsAvoid(root.Position, target) then
			usePath = true
			pathUntil = os.clock() + 3
			computePath(root, target)
		end
		if usePath and #points > 0 then
			-- Aim at the furthest waypoint that's still a straight, safe run,
			-- so you don't zigzag between close waypoints at high speed.
			local reachStuds = math.max(3, hum.WalkSpeed * 0.2)
			while points[index] and flat(root.Position, points[index].Position) < reachStuds do
				index += 1
			end
			local aim = points[index]
			local look = index + 1
			while points[look] and look <= index + 6 and not lineHitsAvoid(root.Position, points[look].Position) do
				aim = points[look]
				look += 1
			end
			if aim then
				if aim.Action == Enum.PathWaypointAction.Jump then
					hum.Jump = true
				end
				steer(root, hum, aim.Position)
			else
				steer(root, hum, target)
			end
		else
			steer(root, hum, target)
			if not done and flat(root.Position, target) < 4 then
				hum:Move(Vector3.zero, false)
				return true
			end
		end
		if lastPos and (root.Position - lastPos).Magnitude > 0.6 then
			stuckSince = os.clock()
		elseif os.clock() - stuckSince > 0.8 then
			-- Blocked: hop, and let the pathfinder route around for a while.
			hum.Jump = true
			stuckSince = os.clock()
			pathUntil = os.clock() + 4
			computePath(root, target)
		end
		lastPos = root.Position
		task.wait(0.05)
	end
	stopMoving()
	local _, rootNow = character()
	return rootNow ~= nil and done ~= nil and done(rootNow)
end

-- Once a pack is in hand, the only safe route is the shortest one. General
-- pathfinding can bend around harmless props and gives the faster guard time
-- to close the gap. Run straight at the plot, while keeping the same real
-- Humanoid input and server-owned walk speed used everywhere else.
local function runHome(timeout, done)
	if STATE.slowByHub then
		invoke("Speed", "SetSlowMode", false)
		STATE.slowByHub = nil
	end
	local started = os.clock()
	local lastPos, stuckSince = nil, os.clock()
	while running() and os.clock() - started < timeout do
		local char, root, hum = character()
		if not root then
			return false
		end
		if done and done(root) then
			stopMoving()
			return true
		end
		if training() then
			leaveTreadmill()
		end
		fixWalkSpeed(char, hum)
		local target = homePoint()
		if typeof(target) ~= "Vector3" then
			return false
		end
		steer(root, hum, target)
		if lastPos and (root.Position - lastPos).Magnitude > 0.6 then
			stuckSince = os.clock()
		elseif os.clock() - stuckSince > 0.8 then
			hum.Jump = true
			stuckSince = os.clock()
		end
		lastPos = root.Position
		task.wait(0.05)
	end
	stopMoving()
	local _, rootNow = character()
	return rootNow ~= nil and done ~= nil and done(rootNow)
end

-- Stages ------------------------------------------------------------------------
local function rarityRank(rarity)
	local ranks = PacksConfig and PacksConfig.RarityRank
	return type(ranks) == "table" and tonumber(ranks[rarity]) or 0
end

local function stageInfo(key)
	local stages = StageConfig and StageConfig.Stages
	return type(stages) == "table" and stages[key] or nil
end
STATE.stageInfo = stageInfo

-- The tutorial only lets you steal from one stage at certain steps.
local function tutorialStage()
	local data = playerData()
	if data.TutorialComplete == true or not TutorialConfig or type(TutorialConfig.Step) ~= "table" then
		return nil
	end
	local step = tonumber(data.TutorialStep)
	local steps = TutorialConfig.Step
	if step == tonumber(steps.StealStagePack) or step == tonumber(steps.ReturnStagePack) then
		return TutorialConfig.StealStage or "Stage2"
	end
	if step == tonumber(steps.StealPack) or step == tonumber(steps.ReturnToBase) then
		return "Stage1"
	end
	return nil
end

-- Best stage = the furthest one where you have 1.5x the recommended speed (at
-- exactly the recommended speed the guard still catches you). Two losses in a
-- row in a stage park it for 5 minutes.
local SPEED_MARGIN = 1.5
-- Stages above your recommended one have tougher guards (Stage 11 has three
-- that flank you, Stage 12's leaps up to 650 studs), so only one stage above,
-- only packs very near the exit, and one catch keeps the hub off it 20 min.
local STAGE_STRETCH = 1
local STRETCH_REACH = 0.5
local stretchStages = {}
local stageLosses = {}
-- Your own stages are never parked (a Stage 11 pack that sometimes gets
-- caught is still worth far more than a safe Stage 10 one). Instead each stage
-- has its own reach: a catch there means only packs nearer its exit for a
-- while, clean steals win the reach back.
local function noteStageResult(key, won)
	local entry = stageLosses[key] or { count = 0, blockedUntil = 0, scale = 1 }
	stageLosses[key] = entry
	entry.scale = entry.scale or 1
	if won then
		entry.count = 0
		entry.scale = math.min(1, entry.scale + 0.05)
		return
	end
	entry.count += 1
	if stretchStages[key] then
		entry.count = 0
		entry.blockedUntil = os.clock() + 1200
		noteActivity(key .. " guard caught you, staying on your own stages for 20 min")
		return
	end
	entry.scale = math.max(0.6, entry.scale - 0.1)
end
STATE.stageLosses = stageLosses
local function bestStage()
	local mySpeed = speedStat()
	local pick = "Stage1"
	for index = 1, 14 do
		local key = "Stage" .. index
		local info = stageInfo(key)
		local needed = info and tonumber(info.RecommendedSpeed)
		local entry = stageLosses[key]
		local blocked = entry and os.clock() < entry.blockedUntil
		if needed and mySpeed >= needed * SPEED_MARGIN and info.RuntimeEnabled ~= false and not blocked then
			pick = key
		end
	end
	return pick
end
STATE.bestStage = bestStage

local function targetStage()
	local forced = tutorialStage()
	if forced then
		return forced, true
	end
	if STATE.stage ~= STAGE_BEST then
		local number = tonumber(string.match(tostring(STATE.stage), "%d+"))
		if number then
			return "Stage" .. number, false
		end
	end
	return bestStage(), false
end

local function packWeight(prompt)
	local text = tostring(prompt:GetAttribute("DetailText") or "")
	return tonumber(string.match(text, "%[([%d%.]+)kg%]")) or 0
end

-- How far you can run in the time before a guard catches you. The guard waits
-- at the far end of the stage and catches anyone still inside about 1.5 s
-- after the steal, and the steal counts as soon as you leave the stage. So only
-- packs within that run of the stage exit are worth taking.
-- Starts careful, gets bolder after clean steals and backs off after losses.
STATE.safeSeconds = 1.0
local function walkSpeedFor(speed)
	if SpeedConfig and type(SpeedConfig.ToWalkSpeed) == "function" then
		local ok, value = pcall(SpeedConfig.ToWalkSpeed, speed, playerData().SlowMode == true)
		if ok and tonumber(value) then
			return tonumber(value)
		end
	end
	return 16
end
local function stageFolder(stageKey)
	local packs = Workspace:FindFirstChild("Game") and Workspace.Game:FindFirstChild("Packs")
	return packs and packs:FindFirstChild(stageKey) or nil
end
-- The game only loads the map near you: from your plot, stages 7+ have no
-- Area part, and without it a pack's distance to the exit is unknown. Each
-- stage's Area is remembered the first time it loads (saved to a file, the
-- stages never move), the game is asked to load ones not seen yet, and until
-- then that stage is skipped instead of guessed (it used to count as 0 studs,
-- so every pack on a far stage looked safe).
do
local STAGE_FILE = "ZinoosHub/AnimeStages.json"
local stageAreas = {}
pcall(function()
	if typeof(readfile) == "function" and typeof(isfile) == "function" and isfile(STAGE_FILE) then
		for key, saved in pairs(HttpService:JSONDecode(readfile(STAGE_FILE))) do
			if type(saved) == "table" and type(saved.cf) == "table" and #saved.cf == 12 and type(saved.size) == "table" then
				stageAreas[key] = {
					cf = CFrame.new(table.unpack(saved.cf)),
					size = Vector3.new(saved.size[1], saved.size[2], saved.size[3]),
				}
				if type(saved.hcf) == "table" and #saved.hcf == 12 and type(saved.hsize) == "table" then
					stageAreas[key].hcf = CFrame.new(table.unpack(saved.hcf))
					stageAreas[key].hsize = Vector3.new(saved.hsize[1], saved.hsize[2], saved.hsize[3])
				end
			end
		end
	end
end)
local function saveStageAreas()
	if typeof(writefile) ~= "function" then
		return
	end
	local out = {}
	for key, known in pairs(stageAreas) do
		out[key] = { cf = { known.cf:GetComponents() }, size = { known.size.X, known.size.Y, known.size.Z } }
		if known.hcf and known.hsize then
			out[key].hcf = { known.hcf:GetComponents() }
			out[key].hsize = { known.hsize.X, known.hsize.Y, known.hsize.Z }
		end
	end
	pcall(function()
		if typeof(makefolder) == "function" then
			pcall(makefolder, "ZinoosHub")
		end
		writefile(STAGE_FILE, HttpService:JSONEncode(out))
	end)
end
local streamAsked = {}
function stageArea(stage)
	if not stage then
		return nil
	end
	local area = stage:FindFirstChild("Area")
	if area and area:IsA("BasePart") then
		local known = stageAreas[stage.Name]
		local hitbox = stage:FindFirstChild("Hitbox")
		hitbox = hitbox and hitbox:IsA("BasePart") and hitbox or nil
		if not known or (known.cf.Position - area.Position).Magnitude > 1 or (known.size - area.Size).Magnitude > 1
			or (hitbox and not known.hcf) then
			stageAreas[stage.Name] = {
				cf = area.CFrame,
				size = area.Size,
				hcf = hitbox and hitbox.CFrame or (known and known.hcf),
				hsize = hitbox and hitbox.Size or (known and known.hsize),
			}
			saveStageAreas()
		end
		return stageAreas[stage.Name]
	end
	local cached = stageAreas[stage.Name]
	if cached and cached.hcf then
		return cached
	end
	-- Not seen up close yet (or its hitbox wasn't): ask the game to load it.
	if os.clock() - (streamAsked[stage.Name] or 0) > (cached and 120 or 30) then
		streamAsked[stage.Name] = os.clock()
		local spawned = stage:FindFirstChild("SpawnedPacks")
		local any = spawned and spawned:FindFirstChildWhichIsA("Model")
		if any then
			local okPivot, pivot = pcall(any.GetPivot, any)
			if okPivot then
				task.spawn(function()
					pcall(LocalPlayer.RequestStreamAroundAsync, LocalPlayer, pivot.Position, 10)
					stageArea(stage)
				end)
			end
		end
	end
	return cached
end
end
STATE.stageArea = stageArea

-- Distance from a pack to the stage's exit (the edge nearest your base).
-- math.huge when the stage's layout isn't known yet.
local function exitDistance(stage, spot)
	local area = stageArea(stage)
	local home = homePoint()
	if not area or not home then
		return math.huge
	end
	local localHome = area.cf:PointToObjectSpace(home)
	local half = area.size / 2
	local edge = Vector3.new(math.clamp(localHome.X, -half.X, half.X), 0, math.clamp(localHome.Z, -half.Z, half.Z))
	local localSpot = area.cf:PointToObjectSpace(spot)
	-- Measure along the axis that points out of the stage toward home.
	if math.abs(localHome.X) - half.X > math.abs(localHome.Z) - half.Z then
		return math.max(0, math.abs(localSpot.X - edge.X))
	end
	return math.max(0, math.abs(localSpot.Z - edge.Z))
end
STATE.exitDistance = exitDistance

-- Escaping a guard (seen live): the Stage 13 guard chased a carried pack
-- ~1500 studs, through Stages 12 and 11, and caught it just before the gap
-- between Stages 11 and 10. So from Stage 11 up, touching stage hitboxes act
-- as one zone and the way out is the home end of that row, not the pack's
-- own stage edge (below Stage 11 leaving the own stage was enough). And whether you get there first depends on
-- where the guard is: it was 425 studs away and needed ~1500 studs of
-- running to catch you, so a pack is only taken when the run out is under
-- about 2x the guard's distance (scaled by how the stage has gone lately).
local escape = {}
function escape.distance(stage, spot)
	local area = stageArea(stage)
	local home = homePoint()
	if not area or not home or not spot then
		return math.huge
	end
	local localHome = area.cf:PointToObjectSpace(home)
	local half = area.size / 2
	local axis = (math.abs(localHome.X) - half.X > math.abs(localHome.Z) - half.Z) and area.cf.XVector or area.cf.ZVector
	local towardHome = ((home - area.cf.Position):Dot(axis) >= 0) and 1 or -1
	-- Measured: a hitbox reaches ~25 studs past its pack area on the plot
	-- side and ~95 on the far side (the guard's walk area). Used until the
	-- real hitbox has loaded once.
	local function interval(record)
		local cf = record.hcf or record.cf
		local size = record.hsize or record.size
		local center = cf.Position:Dot(axis)
		local extent = math.abs(cf.XVector:Dot(axis)) * size.X / 2 + math.abs(cf.ZVector:Dot(axis)) * size.Z / 2
		local lo, hi = center - extent, center + extent
		if not record.hsize then
			if towardHome < 0 then
				lo, hi = lo - 25, hi + 95
			else
				lo, hi = lo - 95, hi + 25
			end
		end
		return lo, hi
	end
	-- Only the special-guard stages (11 up) chain: from Stages 9-10 a steal
	-- got away just by leaving the pack's own stage, though those stages touch.
	local myIndex = tonumber(string.match(stage.Name, "%d+")) or 0
	local intervals = {}
	local packs = Workspace:FindFirstChild("Game") and Workspace.Game:FindFirstChild("Packs")
	for index = (myIndex >= 11 and 11 or 15), 14 do
		local other = packs and packs:FindFirstChild("Stage" .. index)
		local record = other and stageArea(other)
		if record then
			local lo, hi = interval(record)
			intervals[#intervals + 1] = { lo = lo, hi = hi }
		end
	end
	local lo, hi = interval(area)
	local edge = towardHome < 0 and lo or hi
	for _ = 1, 20 do
		local moved = false
		for _, other in ipairs(intervals) do
			if towardHome < 0 and other.lo < edge - 1 and other.hi >= edge - 25 then
				edge, moved = other.lo, true
			elseif towardHome > 0 and other.hi > edge + 1 and other.lo <= edge + 25 then
				edge, moved = other.hi, true
			end
		end
		if not moved then
			break
		end
	end
	return math.abs(spot:Dot(axis) - edge)
end
function escape.guardDistance(stage, spot)
	local nearest = math.huge
	for _, child in ipairs(stage and stage:GetChildren() or {}) do
		if child.Name == "Enemy" and child:IsA("Model") then
			local ok, pivot = pcall(child.GetPivot, child)
			if ok then
				nearest = math.min(nearest, flat(pivot.Position, spot))
			end
		end
	end
	local area = stageArea(stage)
	local stageLength = area and math.max(area.size.X, area.size.Z) or 0
	if nearest == math.huge then
		-- Guard not loaded: assume it waits at the far end of the stage.
		nearest = stageLength / 2
	end
	-- A guard off chasing someone else races back home fast (up to 10x), so
	-- never count it as further away than the length of its stage.
	return math.min(nearest, stageLength)
end
STATE.escape = escape

-- Best safe pack in a stage: highest rarity, then the one nearest the exit.
local failedPacks = {}
local function packKey(prompt)
	local node = prompt and prompt.Parent
	while node and node ~= Workspace do
		local id = node:GetAttribute("PackId")
		if id then
			return id
		end
		node = node.Parent
	end
	return prompt
end
local function bestPackIn(stageKey, ignoreSafety, factor)
	local stage = stageFolder(stageKey)
	local spawned = stage and stage:FindFirstChild("SpawnedPacks")
	local stageEntry = stageLosses[stageKey]
	local boldness = (stageEntry and stageEntry.scale or 1) * (STATE.safeSeconds / 1.25) * (factor or 1)
	local best, bestRank, bestDist = nil, -1, math.huge
	for _, pack in ipairs(spawned and spawned:GetChildren() or {}) do
		local prompt = pack:FindFirstChild("StealPrompt", true)
		if prompt and prompt:IsA("ProximityPrompt") and prompt.Enabled and prompt.Parent and prompt.Parent:IsA("Attachment")
			and os.clock() >= (failedPacks[packKey(prompt)] or 0)
			and not (STATE.dodgeTraps == true and traps.near(prompt.Parent.WorldPosition, 2)) then
			local spot = prompt.Parent.WorldPosition
			local dist = escape.distance(stage, spot)
			local allowed = escape.guardDistance(stage, spot) * 2 * boldness
			if ignoreSafety or dist <= allowed then
				local rank = rarityRank(prompt:GetAttribute("DetailRarity"))
				if rank > bestRank or (rank == bestRank and dist < bestDist) then
					best, bestRank, bestDist = prompt, rank, dist
				end
			end
		end
	end
	return best, bestDist
end

local function promptPosition(prompt)
	local parent = prompt and prompt.Parent
	if parent and parent:IsA("Attachment") then
		return parent.WorldPosition
	elseif parent and parent:IsA("BasePart") then
		return parent.Position
	end
	return nil
end

-- Stealing ------------------------------------------------------------------------
local function packCount()
	return #backpack()
end

-- Knocked down (another player's bat) or caught while carrying: the pack is
-- dropped right there and can be stolen again like any other. Find it again
-- by its PackId so the hub goes back for it instead of walking off to train.
local recoverTries = 0
local function findDroppedPack(packId)
	local packs = Workspace:FindFirstChild("Game") and Workspace.Game:FindFirstChild("Packs")
	for _, stage in ipairs(packs and packs:GetChildren() or {}) do
		local spawned = stage:FindFirstChild("SpawnedPacks")
		for _, model in ipairs(spawned and spawned:GetChildren() or {}) do
			if model:GetAttribute("PackId") == packId then
				local prompt = model:FindFirstChild("StealPrompt", true)
				if prompt and prompt:IsA("ProximityPrompt") and prompt.Enabled and prompt.Parent and prompt.Parent:IsA("Attachment") then
					return prompt, stage
				end
			end
		end
	end
	-- Packs taken off a plot aren't in a stage: look everywhere else.
	for _, item in ipairs(Workspace:GetDescendants()) do
		if item.Name == "StealPrompt" and item:IsA("ProximityPrompt") and item.Enabled
			and item.Parent and item.Parent:IsA("Attachment") then
			local node = item.Parent
			while node and node ~= Workspace and node:GetAttribute("PackId") == nil do
				node = node.Parent
			end
			if node and node ~= Workspace and node:GetAttribute("PackId") == packId then
				return item, node.Parent or node
			end
		end
	end
	return nil
end

-- Where a trap goes: just inside the stage's exit edge (the side facing
-- the plots), across from the pack you're going for. Not near another of
-- your traps, and never in the safe zone (the game refuses those).
function traps.placeOnWay(stageKey, packSpot)
	local area = stageArea(stageFolder(stageKey))
	local home = homePoint()
	if not area or not home or not packSpot then
		return
	end
	local half = area.size / 2
	local localHome = area.cf:PointToObjectSpace(home)
	local localPack = area.cf:PointToObjectSpace(packSpot)
	local localPoint
	if math.abs(localHome.X) - half.X > math.abs(localHome.Z) - half.Z then
		local edge = (localHome.X >= 0 and 1 or -1) * math.max(0, half.X - 10)
		localPoint = Vector3.new(edge, localPack.Y, math.clamp(localPack.Z, -half.Z + 6, half.Z - 6))
	else
		local edge = (localHome.Z >= 0 and 1 or -1) * math.max(0, half.Z - 10)
		localPoint = Vector3.new(math.clamp(localPack.X, -half.X + 6, half.X - 6), localPack.Y, edge)
	end
	local spot = area.cf:PointToWorldSpace(localPoint)
	for _, trap in ipairs(traps.list()) do
		if (Vector3.new(spot.X, 0, spot.Z) - trap.center).Magnitude < (trap.mine and 40 or trap.radius + 6) then
			return
		end
	end
	STATE.detail = "Setting a trap at the " .. stageKey .. " exit"
	local reached = walkTo(function()
		return spot
	end, 20, function(root)
		local velocity = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z)
		return flat(root.Position, spot) < math.max(6, STATE.glideReach(velocity.Magnitude))
	end)
	stopMoving()
	if not reached then
		return
	end
	local char, _, hum = character()
	local tool = nil
	for _, holder in ipairs({ char, LocalPlayer:FindFirstChild("Backpack") }) do
		for _, item in ipairs(holder and holder:GetChildren() or {}) do
			if item:IsA("Tool") and item:GetAttribute("IsTrap") == true then
				tool = item
			end
		end
	end
	if not tool or not hum then
		return
	end
	local before = tonumber(LocalPlayer:GetAttribute("TrapCount")) or 0
	if tool.Parent ~= char then
		pcall(hum.EquipTool, hum, tool)
		task.wait(0.4)
	end
	-- The game's own trap button: its Activated handler sends Trap.Place.
	pcall(tool.Activate, tool)
	local waited = os.clock()
	while (tonumber(LocalPlayer:GetAttribute("TrapCount")) or 0) >= before and os.clock() - waited < 1.5 and running() do
		task.wait(0.1)
	end
	pcall(hum.UnequipTools, hum)
	if (tonumber(LocalPlayer:GetAttribute("TrapCount")) or 0) < before then
		stats.traps = (stats.traps or 0) + 1
		noteActivity("Set a trap at the " .. stageKey .. " exit")
	end
end

-- During a mutation event, leave the treadmill only for an event pack that
-- would earn more than this player's own best character. Grade, size, trait
-- and mutation all count, and the stage cap is the one their speed (or their
-- stage pick) already allows. A newer player's bar is lower than a further
-- player's. Anything that doesn't clear it keeps the normal train timer.
function STATE.eventTarget()
	if not STATE._mutEvent then
		STATE._mutEvent = gameModule(Shared.Configs.MutationEventConfig)
	end
	local eventCfg = STATE._mutEvent
	if not eventCfg or type(eventCfg.GetActive) ~= "function" then
		return nil
	end
	local ok, event = pcall(eventCfg.GetActive)
	if not ok or type(event) ~= "string" then
		return nil
	end
	local characters = Extra.Characters
	local function incomeOf(entry)
		if not characters or type(characters.Income) ~= "function" then
			return 0
		end
		local okIncome, value = pcall(characters.Income, entry)
		return okIncome and tonumber(value) or 0
	end
	if not STATE._ownedIncomeAt or os.clock() - STATE._ownedIncomeAt > 8 then
		local best = 0
		for _, list in ipairs({ backpack(), placedList() }) do
			for _, entry in pairs(list) do
				if type(entry) == "table" and entry.Kind == "Character" and type(entry.CharacterName) == "string" then
					best = math.max(best, incomeOf(entry))
				end
			end
		end
		STATE._ownedIncome = best
		STATE._ownedIncomeAt = os.clock()
	end
	local owned = STATE._ownedIncome or 0
	local pickedPrompt, pickedStage, bestScore = nil, nil, owned
	local allowedStage, tutorial = targetStage()
	if tutorial then
		return nil
	end
	local top = tonumber(string.match(tostring(allowedStage), "%d+")) or 1
	for _, inst in ipairs(game:GetService("CollectionService"):GetTagged("MutatedCharacter")) do
		if inst:GetAttribute("Mutation") == event and inst:GetAttribute("MutationGroup") ~= true then
			local prompt = inst:FindFirstChild("StealPrompt", true)
			if prompt and prompt:IsA("ProximityPrompt") and prompt.Enabled and prompt.Parent and prompt.Parent:IsA("Attachment")
				and os.clock() >= (failedPacks[packKey(prompt)] or 0)
				and not (STATE.dodgeTraps == true and traps.near(prompt.Parent.WorldPosition, 2)) then
				local stage = inst
				while stage and stage.Parent and stage.Parent.Name ~= "Packs" do
					stage = stage.Parent
				end
				local stageKey = stage and stage.Name
				local index = tonumber(stageKey and string.match(stageKey, "%d+"))
				if stage and index and index <= top + STAGE_STRETCH then
					local entry = stageLosses[stageKey]
					if not (entry and os.clock() < entry.blockedUntil) then
						local spot = prompt.Parent.WorldPosition
						local stretch = index > top
						local boldness = (entry and entry.scale or 1) * (STATE.safeSeconds / 1.25) * (stretch and STRETCH_REACH or 1)
						local dist = escape.distance(stage, spot)
						local allowed = escape.guardDistance(stage, spot) * 2 * boldness
						local score = incomeOf({
							CharacterName = inst.Name,
							Mutation = event,
							Size = tonumber(inst:GetAttribute("Size")) or 1,
							Weight = tonumber(inst:GetAttribute("Weight")),
						})
						if dist <= allowed and score > bestScore then
							pickedPrompt, pickedStage, bestScore = prompt, stageKey, score
						end
					end
				end
			end
		end
	end
	return pickedPrompt, pickedStage, event
end

local function stepSteal()
	if STATE.autoSteal ~= true or not running() then
		return false
	end
	local home = homePoint()
	if not home then
		STATE.status = "Looking for your plot"
		return false
	end
	-- Already holding one (from a reload or a manual steal): just run it home.
	local stageKey = nil
	if not carrying() then
		local tutorial
		stageKey, tutorial = targetStage()
		local prompt = nil
		local recover = STATE.recover
		STATE.recover = nil
		if recover and os.clock() < recover.untilT then
			-- Wait until you're back on your feet.
			local getUp = os.clock()
			while os.clock() - getUp < 5 and running() do
				local char = character()
				if not char or not (char:GetAttribute("Ragdolled") or char:GetAttribute("TrapImmobilized")) then
					break
				end
				STATE.status = "Knocked down, getting back up"
				task.wait(0.2)
			end
			local found, stage = findDroppedPack(recover.id)
			local _, root = character()
			if found and root then
				local spot = promptPosition(found)
				local reach = walkSpeedFor(speedStat()) * math.max(STATE.safeSeconds, 1) * 1.25
				-- Dropped outside the stage (on the way home): no guard there.
				local area = stageArea(stage)
				local inside = area == nil
				if spot and area then
					local localSpot = area.cf:PointToObjectSpace(spot)
					inside = math.abs(localSpot.X) <= area.size.X / 2 and math.abs(localSpot.Z) <= area.size.Z / 2
				end
				-- Inside the stage the guards are already on alert: don't go back
				-- into a stage blocked as too tough, and wait (up to 8 s) for every
				-- guard to be well away from the pack before going in.
				local blockedEntry = stageLosses[stage.Name]
				local stageBlocked = blockedEntry and os.clock() < blockedEntry.blockedUntil
				local guardsClear = true
				if inside and spot then
					local waitEnds = os.clock() + 8
					repeat
						guardsClear = true
						for _, guard in ipairs(stage:GetChildren()) do
							if guard.Name == "Enemy" and guard:IsA("Model") then
								local okPivot, pivot = pcall(guard.GetPivot, guard)
								if okPivot and flat(pivot.Position, spot) < 260 then
									guardsClear = false
								end
							end
						end
						if not guardsClear then
							STATE.status = "Waiting for the guard to walk off before grabbing the pack back"
							task.wait(0.5)
						end
					until guardsClear or os.clock() > waitEnds or not running()
				end
				if inside and (stageBlocked or not guardsClear) then
					noteActivity("Left the dropped " .. tostring(recover.name or "pack") .. " (guard too close)")
				elseif spot and flat(root.Position, spot) < 700 and (not inside or exitDistance(stage, spot) <= reach) then
					prompt, stageKey = found, stage.Name
					recoverTries = recover.tries
					noteActivity("Going back for the dropped " .. tostring(recover.name or "pack"))
				end
			end
		end
		if not prompt and not tutorial then
			local eventPrompt, eventStage, eventName = STATE.eventTarget()
			if eventPrompt then
				prompt, stageKey = eventPrompt, eventStage
				STATE.detail = tostring(eventName) .. " event"
			end
		end
		if prompt then
			-- going back for the dropped pack, or an event pack worth more than what you have
		elseif not tutorial and STATE.stage == STAGE_BEST then
			-- A stage's "recommended speed" is only a guide: what matters is
			-- getting back out before the guard catches you, which bestPackIn
			-- already checks (distance to the exit vs your speed). So look at
			-- every stage up to one above the recommended one and take the best
			-- pack you can safely reach: highest stage first, then the rarest,
			-- then the one nearest the exit. Stages where the guard caught you
			-- twice are skipped for 5 minutes (noteStageResult).
			local top = tonumber(string.match(stageKey, "%d+")) or 1
			local bestScore = -math.huge
			for index = 1, math.min(14, top + STAGE_STRETCH) do
				local key = "Stage" .. index
				local info = stageInfo(key)
				local entry = stageLosses[key]
				local blocked = entry and os.clock() < entry.blockedUntil
				if info and info.RuntimeEnabled ~= false and not blocked then
					local stretch = index > top
					local candidate, dist = bestPackIn(key, false, stretch and STRETCH_REACH or 1)
					if candidate then
						-- Higher stages' packs are worth far more than a rarer pack
						-- lower down, so stage first, then rarity, then nearest.
						local score = index * 1000 + rarityRank(candidate:GetAttribute("DetailRarity")) * 10 - (tonumber(dist) or 0) / 1000
						if score > bestScore then
							bestScore, prompt, stageKey = score, candidate, key
							stretchStages[key] = stretch or nil
						end
					end
				end
			end
		else
			prompt = bestPackIn(stageKey, tutorial)
		end
		if not prompt then
			STATE.status = "Waiting for a pack near the exit of " .. stageKey
			return false
		end
		local label = tostring(prompt:GetAttribute("DetailText") or "a pack")
		local rarity = tostring(prompt:GetAttribute("DetailRarity") or "")
		local mutation = nil
		local node = prompt
		while node and node ~= Workspace do
			mutation = node:GetAttribute("Mutation") or mutation
			if mutation then
				break
			end
			node = node.Parent
		end
		STATE.status = "Going for " .. label .. " (" .. (mutation or rarity) .. ")"
		STATE.detail = mutation and (stageKey .. " · " .. mutation .. " event") or (stageKey .. (tutorial and " (tutorial)" or ""))
		leaveTreadmill()
		-- Auto Traps: on the way in, drop one of your traps just inside this
		-- stage's exit, where other thieves run out with their packs.
		if STATE.autoTraps == true and not tutorial and (tonumber(LocalPlayer:GetAttribute("TrapCount")) or 0) > 0 then
			pcall(traps.placeOnWay, stageKey, promptPosition(prompt))
		end
		-- At full speed the game keeps your momentum: stopping on the pack
		-- slid you ~100 studs past it and back (it looked like swaying). Let go
		-- one slide-length early so the slide ends on the pack. The slide
		-- length is learned from each stop (STATE.glideFactor x your speed).
		local stopSpeed, stopDir = 0, nil
		local reached = walkTo(function()
			return promptPosition(prompt)
		end, 40, function(root)
			local spot = promptPosition(prompt)
			if not prompt.Parent or not prompt.Enabled then
				return true
			end
			if not spot then
				return false
			end
			local velocity = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z)
			local glide = STATE.glideReach(velocity.Magnitude)
			if flat(root.Position, spot) < math.max(4, glide) then
				stopSpeed = velocity.Magnitude
				stopDir = velocity.Magnitude > 1 and velocity.Unit or nil
				return true
			end
			return false
		end)
		if not reached or not prompt.Parent or not prompt.Enabled then
			STATE.status = "That pack got taken, picking another"
			-- Couldn't get there in time: don't pick the same one straight away.
			if prompt.Parent and prompt.Enabled then
				failedPacks[packKey(prompt)] = os.clock() + 120
			end
			return false
		end
		stopMoving()
		-- Coast at full speed first. Slow Mode (walk speed 20) brakes that
		-- coast, and the rest of the way was a crawl. Only use it if the
		-- coast stops short of the pack.
		local function speedNow()
			local _, r = character()
			return r and Vector3.new(r.AssemblyLinearVelocity.X, 0, r.AssemblyLinearVelocity.Z).Magnitude or 0
		end
		if stopDir and stopSpeed > 40 then
			local waitRest = os.clock()
			while speedNow() > 14 and os.clock() - waitRest < 1 and running() do
				task.wait(0.05)
			end
			local _, restRoot = character()
			local spotNow = promptPosition(prompt)
			if restRoot and spotNow then
				local offset = Vector3.new(restRoot.Position.X - spotNow.X, 0, restRoot.Position.Z - spotNow.Z)
				local overshoot = offset:Dot(stopDir)
				STATE.glideFactor = math.clamp((STATE.glideFactor or 0.30) + overshoot / stopSpeed * 0.7, 0.12, 0.40)
			end
		end
		local hadSlow = playerData().SlowMode == true
		local settleEnds = os.clock() + 2
		while os.clock() < settleEnds and running() do
			local char, root, hum = character()
			local spot = promptPosition(prompt)
			if not root or not spot or not prompt.Enabled then
				break
			end
			local dist = flat(root.Position, spot)
			if dist <= 4 then
				stopMoving()
				if speedNow() < 10 then
					break
				end
			else
				if not hadSlow and not STATE.slowByHub then
					STATE.slowByHub = true
					invoke("Speed", "SetSlowMode", true)
				end
				fixWalkSpeed(char, hum)
				steer(root, hum, spot)
			end
			task.wait(0.05)
		end
		stopMoving()
		if not hadSlow and STATE.slowByHub then
			invoke("Speed", "SetSlowMode", false)
			STATE.slowByHub = nil
		end
		-- The game switches every prompt off while a cinematic plays and back
		-- on after. Two cinematics at once (rare pulls opening back to back)
		-- leave them off for good, and then no steal works, by hand or hub.
		pcall(function()
			game:GetService("ProximityPromptService").Enabled = true
		end)
		pcall(prompt.InputHoldBegin, prompt)
		task.wait((tonumber(prompt.HoldDuration) or 1.5) + 0.2)
		pcall(prompt.InputHoldEnd, prompt)
		local waited = os.clock()
		while not carrying() and os.clock() - waited < 2 and running() do
			task.wait(0.05)
		end
		if not hadSlow then
			invoke("Speed", "SetSlowMode", false)
			STATE.slowByHub = nil
		end
		if not carrying() then
			-- Don't keep walking back to the same pack: try a different one.
			failedPacks[packKey(prompt)] = os.clock() + 180
			STATE.status = "Steal didn't go through, picking another pack"
			return false
		end
		STATE.status = "Running " .. label .. " home"
	end
	local carried = carrying()
	local carriedId = type(carried) == "table" and carried.Id or nil
	local carriedName = type(carried) == "table" and carried.PackName or nil
	local before = packCount()
	runHome(20, function()
		return packCount() > before or not carrying()
	end)
	-- The server clears the steal and adds the pack to your backpack in two
	-- separate updates; give the backpack a moment to catch up.
	local settle = os.clock()
	while packCount() <= before and os.clock() - settle < 3 and running() do
		task.wait(0.1)
	end
	if packCount() > before then
		if stageKey then
			noteStageResult(stageKey, true)
		end
		-- Bolder by a little after a clean steal, more careful by more after a
		-- catch: equal steps settled right at the edge (~30% of steals lost).
		-- 0.05 up / 0.15 down settles where about 3 in 4 get home.
		STATE.safeSeconds = math.min(1.6, STATE.safeSeconds + 0.05)
		recoverTries = 0
		stats.steals += 1
		notify("Stole a pack", tostring(STATE.detail))
		return true
	end
	stats.lost += 1
	if stageKey then
		noteStageResult(stageKey, false)
	end
	-- A catch on a stage above your level is handled by blocking that stage;
	-- it shouldn't make the hub timid on your normal stages. Never drop so low
	-- that only junk right by the exit is left (it stalled at 0.45 before).
	if not (stageKey and stretchStages[stageKey]) then
		STATE.safeSeconds = math.max(0.8, STATE.safeSeconds - 0.15)
	end
	STATE.status = "Lost the pack on the way home"
	noteActivity("Lost " .. tostring(carriedName or "a pack") .. " (knocked down or caught)")
	if carriedId and STATE.autoRecover == true and (recoverTries or 0) < 2 then
		STATE.recover = { id = carriedId, name = carriedName, untilT = os.clock() + 30, tries = (recoverTries or 0) + 1 }
	end
	recoverTries = 0
	return false
end

-- Placing, opening, equipping ------------------------------------------------------
-- The game checks a spot with the pack's footprint box (HatcheryUtil): the
-- box must sit inside your plot and not touch another growing pack.
-- Checked exactly like the game's own placement preview: the pack's footprint
-- box, unturned, must sit inside your plot and not touch a growing pack
-- (characters on the plot don't block anything). Spots the server still
-- refuses are remembered for a while and skipped.
local refusedSpots = {}
local function spotIsFree(pack, point, area)
	for _, bad in ipairs(refusedSpots) do
		if os.clock() < bad.untilT and flat(bad.point, point) < 4 then
			return false
		end
	end
	local hatch = Extra.Hatchery
	if pack and hatch and type(hatch.GetPlacementFootprint) == "function" then
		local ok, free = pcall(function()
			local footprint = hatch.GetPlacementFootprint(pack)
			if not footprint then
				return nil
			end
			local cf, size = hatch.GetPlacementBox(footprint, point, CFrame.identity)
			-- Only your own growing packs matter (same as the game's preview).
			if hatch.OverlapsPlacedModels(cf, size, LocalPlayer.UserId) then
				return false
			end
			if type(PlacementUtil.BoundsFitInArea) == "function" and PlacementUtil.BoundsFitInArea(area, cf, size) == false then
				return false
			end
			return true
		end)
		elevate()
		if ok and free ~= nil then
			return free
		end
	end
	local ok, overlaps = pcall(PlacementUtil.OverlapsPlacedPack, LocalPlayer, point)
	return not (ok and overlaps)
end

-- Every free spot on the plot, found with a fine grid over the whole area (a
-- big pack can fit in only a handful of places; random tries missed them).
-- Nearest to you first, and not on your treadmill.
local function freeSpot(area, pack, near)
	if not area or not area:IsA("BasePart") then
		return nil
	end
	local plot = myPlot()
	local treadmill = plot and plot:FindFirstChild("Treadmil")
	local box = treadmill and treadmill:FindFirstChild("TreadmilBox", true)
	local avoid = box and box:IsA("BasePart") and box.Position or nil
	local half = area.Size / 2
	local step = 4
	-- You have to stand on the spot, and the game only counts you as on your
	-- plot a little way in from its edge: an edge spot (next to the treadmill)
	-- left the hub waiting there 12 s for "on your plot" and giving up.
	local margin = 6
	local function standable(point)
		if PlacementUtil and type(PlacementUtil.IsInOwnedPlot) == "function" then
			local ok, inside = pcall(PlacementUtil.IsInOwnedPlot, LocalPlayer, point)
			elevate()
			if ok and inside == false then
				return false
			end
		end
		return true
	end
	local best, bestScore = nil, math.huge
	local row = 0
	for x = -half.X + margin, half.X - margin, step do
		row += 1
		if row % 6 == 0 then
			task.wait()
		end
		for z = -half.Z + margin, half.Z - margin, step do
			local point = area.CFrame:PointToWorldSpace(Vector3.new(x, half.Y, z))
			if not (avoid and flat(point, avoid) < 12) and spotIsFree(pack, point, area) and standable(point) then
				local score = near and flat(point, near) or math.random()
				if score < bestScore then
					best, bestScore = point, score
				end
			end
		end
	end
	return best
end

local placeBlockedUntil = 0
local placeSkip = {}
local placeRefused = {}
local function stepPlace()
	if STATE.autoPlace ~= true or os.clock() < placeBlockedUntil then
		return false
	end
	-- Rarest packs first. A pack that doesn't fit right now is skipped
	-- (for a few minutes) instead of blocking every pack behind it.
	local candidates = {}
	for _, entry in ipairs(backpack()) do
		if type(entry) == "table" and entry.Id and entry.Kind ~= "Character"
			and os.clock() >= (placeSkip[entry.Id] or 0) then
			candidates[#candidates + 1] = entry
		end
	end
	if #candidates == 0 then
		return false
	end
	table.sort(candidates, function(a, b)
		local ra, rb = rarityRank(a.Rarity), rarityRank(b.Rarity)
		if ra ~= rb then
			return ra > rb
		end
		return (tonumber(a.Weight) or 0) > (tonumber(b.Weight) or 0)
	end)
	local plot = myPlot()
	local area = plot and plot:FindFirstChild("PlotModel") and plot.PlotModel:FindFirstChild("AnimeArea")
	if not area then
		return false
	end
	local pack, spot = nil, nil
	local _, rootNow = character()
	local comingFrom = rootNow and rootNow.Position or nil
	for _, entry in ipairs(candidates) do
		spot = freeSpot(area, entry, comingFrom)
		if spot then
			pack = entry
			break
		end
		placeSkip[entry.Id] = os.clock() + 180
	end
	if not pack then
		STATE.status = "No room on your plot for more packs"
		placeBlockedUntil = os.clock() + 20
		return false
	end
	STATE.status = "Placing " .. tostring(pack.PackName or "a pack")
	leaveTreadmill()
	if STATE.slowByHub then
		invoke("Speed", "SetSlowMode", false)
		STATE.slowByHub = nil
	end
	-- Same coast as a steal: let go one slide early and stop on the spot.
	-- Slow Mode only if that coast finishes short of the plot, and only for
	-- those last few studs. Braking the whole way in is what made placing crawl.
	local hadSlow = playerData().SlowMode == true
	local function speedNow()
		local _, r = character()
		return r and Vector3.new(r.AssemblyLinearVelocity.X, 0, r.AssemblyLinearVelocity.Z).Magnitude or 0
	end
	local function approachSpot(target, timeout)
		STATE.detail = "Running onto the spot"
		local stopSpeed, stopDir = 0, nil
		local reached = walkTo(function()
			return target
		end, timeout, function(root)
			local velocity = Vector3.new(root.AssemblyLinearVelocity.X, 0, root.AssemblyLinearVelocity.Z)
			if flat(root.Position, target) < math.max(8, STATE.glideReach(velocity.Magnitude)) then
				stopSpeed = velocity.Magnitude
				stopDir = velocity.Magnitude > 1 and velocity.Unit or nil
				return true
			end
			return false
		end)
		stopMoving()
		if stopDir and stopSpeed > 40 then
			local waitRest = os.clock()
			while speedNow() > 14 and os.clock() - waitRest < 0.8 and running() do
				task.wait(0.05)
			end
			local _, restRoot = character()
			if restRoot then
				local overshoot = Vector3.new(restRoot.Position.X - target.X, 0, restRoot.Position.Z - target.Z):Dot(stopDir)
				STATE.glideFactor = math.clamp((STATE.glideFactor or 0.30) + overshoot / stopSpeed * 0.7, 0.12, 0.40)
			end
		end
		local _, landed = character()
		if not landed or not inOwnPlot() or flat(landed.Position, target) > 8 then
			if not hadSlow and not STATE.slowByHub then
				STATE.slowByHub = true
				invoke("Speed", "SetSlowMode", true)
			end
			STATE.detail = "Stepping onto the spot"
			walkTo(function()
				return target
			end, 3, function(root)
				return inOwnPlot() and flat(root.Position, target) < 6
			end)
			stopMoving()
			if not hadSlow and STATE.slowByHub then
				invoke("Speed", "SetSlowMode", false)
				STATE.slowByHub = nil
			end
		end
		local _, rootHere = character()
		return reached and rootHere ~= nil and inOwnPlot() and flat(rootHere.Position, target) < 12
	end
	-- Already standing on the plot: if the game refuses a spot, try another
	-- one right away instead of running off and coming back.
	local reason = "?"
	for attempt = 1, 5 do
		if attempt > 1 then
			local _, rootRetry = character()
			spot = freeSpot(area, pack, rootRetry and rootRetry.Position or nil)
			if not spot then
				break
			end
			STATE.detail = "Trying another spot (" .. attempt .. "/5)"
		end
		local _, rootHere = character()
		local reached = rootHere and inOwnPlot() and flat(rootHere.Position, spot) <= 8
		if not reached then
			reached = approachSpot(spot, inOwnPlot() and 8 or 25)
		end
		if not reached then
			STATE.detail = "Walking into your plot before placing"
			placeBlockedUntil = os.clock() + 2
			return false
		end
		-- The server only places the pack you're holding: equip its tool first.
		local char, _, hum = character()
		local tool = nil
		for _, holder in ipairs({ char, LocalPlayer:FindFirstChild("Backpack") }) do
			for _, item in ipairs(holder and holder:GetChildren() or {}) do
				if item:IsA("Tool") and item:GetAttribute("PackId") == pack.Id then
					tool = item
				end
			end
		end
		if tool and hum and tool.Parent ~= char then
			pcall(hum.UnequipTools, hum)
			pcall(hum.EquipTool, hum, tool)
			fire("Tools", "RequestEquip", { Equipped = true, Tool = tool })
			task.wait(0.2)
		end
		stopMoving()
		task.wait(0.1)
		local _, rootNow = character()
		if not inOwnPlot() or (rootNow and flat(rootNow.Position, spot) > 10) then
			if not approachSpot(spot, 4) then
				STATE.detail = "Walking into your plot before placing"
				placeBlockedUntil = os.clock() + 2
				return false
			end
		end
		local ok, result = invoke("Packs", "PlaceOwned", { PackId = pack.Id, Position = spot })
		if succeeded(ok, result) then
			stats.placed += 1
			placeRefused[pack.Id] = nil
			STATE.detail = "Placed " .. tostring(pack.PackName or "pack")
			noteActivity("Placed " .. tostring(pack.PackName) .. " (" .. tostring(pack.Rarity) .. ")")
			return true
		end
		reason = reasonOf(ok, result)
		STATE.detail = "Place: " .. reason
		if reason == "OVERLAPS_PACK" then
			refusedSpots[#refusedSpots + 1] = { point = spot, untilT = os.clock() + 300 }
			if #refusedSpots > 40 then
				table.remove(refusedSpots, 1)
			end
		end
		if reason ~= "OVERLAPS_PACK" and reason ~= "NOT_IN_PLOT" then
			break
		end
		task.wait(0.3)
	end
	-- Five spots refused (very big merged packs): leave that pack in your
	-- backpack for 10 minutes instead of stepping off the treadmill for it
	-- every few seconds.
	if reason == "OVERLAPS_PACK" then
		placeRefused[pack.Id] = (placeRefused[pack.Id] or 0) + 1
		if placeRefused[pack.Id] >= 2 then
			placeRefused[pack.Id] = 0
			placeSkip[pack.Id] = os.clock() + 600
			noteActivity(tostring(pack.PackName or "A pack") .. " doesn't fit on your plot yet (" .. tostring(pack.Weight or "?") .. "kg), trying again in 10 min")
		end
	end
	placeBlockedUntil = os.clock() + ((reason == "NOT_IN_PLOT" or reason == "OVERLAPS_PACK") and 2 or 15)
	return false
end

local function stepOpen()
	if STATE.autoOpen ~= true then
		return 0
	end
	local now = os.time()
	local opened = 0
	local ready = {}
	for _, entry in ipairs(placedList()) do
		if type(entry) == "table" and entry.Id and entry.Kind ~= "Character" and not entry.OpenedAt
			and (tonumber(entry.GrowthEndsAt) or math.huge) <= now then
			ready[#ready + 1] = entry
		end
	end
	table.sort(ready, function(a, b)
		return rarityRank(a.Rarity) > rarityRank(b.Rarity)
	end)
	-- A Lucky Spin boosts the luck of your next pack open: spend it on the
	-- rarest pack that's ready.
	if STATE.autoSpins == true and ready[1] and STATE.useLuckySpin then
		pcall(STATE.useLuckySpin, ready[1])
	end
	for _, entry in ipairs(ready) do
		do
			local ok, result = invoke("Packs", "OpenOwned", entry.Id)
			if succeeded(ok, result) then
				opened += 1
				stats.opened += 1
				STATE.detail = "Opened " .. tostring(entry.PackName or "pack")
				noteActivity("Opened " .. tostring(entry.PackName) .. " (" .. tostring(entry.Rarity) .. ")")
				task.wait(0.5)
			end
		end
	end
	return opened
end

local equipAt = 0
local function stepEquipBest()
	if STATE.autoEquipBest ~= true or os.clock() - equipAt < 30 then
		return
	end
	equipAt = os.clock()
	-- The game's own button sends an empty table; with no argument the server
	-- silently does nothing (your best characters stayed in the backpack).
	local ok, result = invoke("Packs", "EquipBest", {})
	if ok and type(result) == "table" and result.Success and (tonumber(result.Changed) or 0) > 0 then
		noteActivity("Equipped your best characters (" .. tostring(result.Changed) .. " swapped)")
	end
end

-- Speed: training and upgrades ------------------------------------------------------
local function treadmillLevel()
	return tonumber(string.match(tostring(playerData().TreadmillLevel or ""), "%d+")) or 1
end
local function treadmillPrice()
	local upgrade = TreadmillConfig and TreadmillConfig.Upgrade
	local prices = type(upgrade) == "table" and upgrade.Prices
	if type(prices) ~= "table" then
		return nil
	end
	local level = treadmillLevel()
	if level >= (tonumber(upgrade.MaximumLevel) or 18) then
		return nil
	end
	return tonumber(prices[level + 1] or prices[tostring(level + 1)])
end
STATE.treadmillPrice = treadmillPrice

local function startTraining()
	if training() then
		return true
	end
	-- Training starts when you step onto your own treadmill's box.
	local plot = myPlot()
	local treadmill = plot and plot:FindFirstChild("Treadmil")
	local box = treadmill and treadmill:FindFirstChild("TreadmilBox", true)
	if not box or not box:IsA("BasePart") then
		return false
	end
	walkTo(function()
		return box.Position
	end, 15, function()
		return training()
	end)
	return training()
end

local upgradeAt = { treadmill = 0, base = 0, luck = 0 }
local function stepUpgrades()
	-- The treadmill upgrade only works within 24 studs of it, i.e. while training.
	if STATE.autoTreadmillUpgrade == true and training() and os.clock() - upgradeAt.treadmill > 5 then
		local price = treadmillPrice()
		if price and cash() >= price then
			upgradeAt.treadmill = os.clock()
			local ok, result = invoke("Treadmill", "Upgrade", {})
			if succeeded(ok, result) or (ok and result ~= false and result ~= nil) then
				stats.upgrades += 1
				notify("Treadmill upgraded", "Level " .. tostring(treadmillLevel()))
			end
		end
	end
	local baseLevel = tonumber(playerData().BaseUpgradeLevel) or 0
	local basePrice = nil
	if Extra.BaseUpgrade and type(Extra.BaseUpgrade.GetPriceForNextLevel) == "function" then
		local okPrice, value = pcall(Extra.BaseUpgrade.GetPriceForNextLevel, baseLevel)
		basePrice = okPrice and tonumber(value) or nil
	end
	if STATE.autoBaseUpgrade == true and os.clock() - upgradeAt.base > 20 and basePrice and cash() >= basePrice then
		upgradeAt.base = os.clock()
		local before = baseLevel
		invoke("BaseUpgrade", "Purchase", {})
		task.wait(0.3)
		if (tonumber(playerData().BaseUpgradeLevel) or 0) > before then
			stats.upgrades += 1
			notify("Base upgraded", "Level " .. tostring(playerData().BaseUpgradeLevel))
		end
	end
	-- Hatch Luck: your opening luck multiplier = your Luck Machine level. The
	-- machine takes "One" or "Max" (up to 1000 levels). Uses the game's own
	-- price: "Max" whenever 1000 levels cost at most 75% of your cash (the
	-- next treadmill level costs far more than that, so luck is the better
	-- buy), single levels while one costs at most 2%.
	if STATE.autoLuckUpgrade == true and os.clock() - upgradeAt.luck > 10 and LuckMachineConfig
		and type(LuckMachineConfig.GetPrice) == "function" then
		upgradeAt.luck = os.clock()
		local before = tonumber(playerData().HatchLuckLevel) or 0
		local wallet = cash()
		local okPrice, price = pcall(LuckMachineConfig.GetPrice, before)
		price = okPrice and tonumber(price) or nil
		local total = math.huge
		if price and price * 1000 <= wallet * 0.75 then
			total = 0
			for step = 0, 999 do
				local okStep, value = pcall(LuckMachineConfig.GetPrice, before + step)
				total += okStep and tonumber(value) or math.huge
			end
		end
		if total <= wallet * 0.75 then
			invoke("LuckMachine", "Upgrade", "Max")
		elseif price and price <= wallet * 0.02 then
			for _ = 1, 25 do
				local level = tonumber(playerData().HatchLuckLevel) or 0
				local okNext, nextPrice = pcall(LuckMachineConfig.GetPrice, level)
				if not okNext or not tonumber(nextPrice) or nextPrice > cash() * 0.02 then
					break
				end
				local ok, result = invoke("LuckMachine", "Upgrade", "One")
				if not (ok and type(result) == "table" and result.Success) then
					break
				end
				task.wait(0.15)
			end
		end
		task.wait(0.4)
		local after = tonumber(playerData().HatchLuckLevel) or 0
		if after > before then
			stats.upgrades += 1
			-- One summary line every 2 minutes instead of one per level.
			upgradeAt.luckGained = (upgradeAt.luckGained or 0) + (after - before)
			if os.clock() - (upgradeAt.luckNoted or 0) > 120 then
				upgradeAt.luckNoted = os.clock()
				noteActivity("Hatch Luck +" .. upgradeAt.luckGained .. " levels (x" .. (after + 1) .. " opening luck)")
				upgradeAt.luckGained = 0
			end
		end
	end
end

local rebirthAt = 0
local function stepRebirth()
	if STATE.autoRebirth ~= true or os.clock() - rebirthAt < 30 then
		return
	end
	rebirthAt = os.clock()
	local before = tonumber(playerData().Rebirths) or 0
	invoke("Rebirth", "Request")
	task.wait(1)
	if (tonumber(playerData().Rebirths) or 0) > before then
		stats.rebirths += 1
		notify("Rebirthed", "Rebirth " .. tostring(playerData().Rebirths))
	end
end


-- Auras multiply your training speed. Buys the best one you can afford (cash
-- auras only) and always wears the strongest one you own.
local auraAt = 0
local function auraList()
	local list = {}
	local ordered = AurasConfig and AurasConfig.Ordered
	for _, aura in pairs(type(ordered) == "table" and ordered or {}) do
		if type(aura) == "table" and aura.Id and aura.DungeonOnly ~= true then
			list[#list + 1] = aura
		end
	end
	table.sort(list, function(a, b)
		return (tonumber(a.SpeedMultiplier) or 0) < (tonumber(b.SpeedMultiplier) or 0)
	end)
	return list
end
local function ownedAuras()
	local auras = playerData().Auras
	local owned = type(auras) == "table" and auras.Owned
	return type(owned) == "table" and owned or {}, type(auras) == "table" and auras.Equipped or ""
end
local function stepAura(force)
	if not force and (STATE.autoAura ~= true or os.clock() - auraAt < 10) then
		return
	end
	auraAt = os.clock()
	local list = auraList()
	local owned = ownedAuras()
	local strongest = 0
	for _, aura in ipairs(list) do
		if owned[aura.Id] then
			strongest = math.max(strongest, tonumber(aura.SpeedMultiplier) or 0)
		end
	end
	for index = #list, 1, -1 do
		local aura = list[index]
		local price = tonumber(aura.CashPrice)
		-- Only ever buy an upgrade on the strongest aura you already own.
		if (tonumber(aura.SpeedMultiplier) or 0) <= strongest then
			break
		end
		if price and not owned[aura.Id] and cash() >= price then
			local ok, result = invoke("Auras", "Purchase", aura.Id)
			if succeeded(ok, result) then
				stats.auras += 1
				notify("Bought " .. tostring(aura.DisplayName or aura.Id), "x" .. tostring(aura.SpeedMultiplier) .. " speed")
			end
			break
		end
	end
	local equipped
	owned, equipped = ownedAuras()
	local best, bestMult = nil, 0
	for _, aura in ipairs(list) do
		if owned[aura.Id] and (tonumber(aura.SpeedMultiplier) or 0) > bestMult then
			best, bestMult = aura, tonumber(aura.SpeedMultiplier) or 0
		end
	end
	if best and best.Id ~= equipped then
		invoke("Auras", "Equip", best.Id)
	end
end

-- Tutorial: the steps stealing, placing and training don't finish by themselves.
local tutorialAt = 0
local function stepTutorial()
	local data = playerData()
	if STATE.autoTutorial ~= true or data.TutorialComplete == true or not TutorialConfig or os.clock() - tutorialAt < 3 then
		return false
	end
	tutorialAt = os.clock()
	local step = tonumber(data.TutorialStep)
	local steps = TutorialConfig.Step or {}
	if step == tonumber(steps.BoostLuck) then
		STATE.status = "Tutorial: boosting your luck"
		invoke("LuckMachine", "Upgrade", 1)
		return true
	elseif step == tonumber(steps.EarnAuraCash) or step == tonumber(steps.BuyAura) then
		STATE.status = "Tutorial: buying your first aura"
		stepAura(true)
		local owned = ownedAuras()
		if next(owned) == nil then
			for _, aura in ipairs(auraList()) do
				if tonumber(aura.CashPrice) and cash() >= tonumber(aura.CashPrice) then
					invoke("Auras", "Purchase", aura.Id)
					break
				end
			end
		end
		return true
	elseif step == tonumber(steps.VisitFreeGift) then
		local plot = myPlot()
		local prompt = plot and plot:FindFirstChild("Giftbox") and plot.Giftbox:FindFirstChild("FreeGiftProxy", true)
		if prompt and prompt:IsA("ProximityPrompt") then
			STATE.status = "Tutorial: visiting your free gift"
			leaveTreadmill()
			walkTo(function()
				return promptPosition(prompt)
			end, 15, function(root)
				local spot = promptPosition(prompt)
				return spot ~= nil and (root.Position - spot).Magnitude < 5
			end)
			task.wait(1)
			if tonumber(playerData().TutorialStep) == step and playerData().TutorialComplete ~= true then
				pcall(prompt.InputHoldBegin, prompt)
				task.wait((tonumber(prompt.HoldDuration) or 0) + 0.2)
				pcall(prompt.InputHoldEnd, prompt)
			end
			return true
		end
	end
	return false
end

-- Treadmill TAP boost: while you train the server flashes a TAP button with a
-- token; sending the token back in time keeps the training combo going.
do
	local boost = remote("Treadmill", "Boost")
	if boost and boost:IsA("RemoteEvent") then
		-- Press the game's own TAP button handler (TreadmillBoostPopup's
		-- Detector.Activated), found once with getgc. It sends the same token
		-- AND tells the button it was hit; sending the token alone kept the
		-- combo on the server but the button still showed "COMBO LOST".
		local tapHandler, tapSearched = nil, 0
		local function findTapHandler()
			if tapHandler or os.clock() - tapSearched < 60 or typeof(getgc) ~= "function" then
				return tapHandler
			end
			tapSearched = os.clock()
			local ok, list = pcall(getgc, false)
			if ok and type(list) == "table" then
				for _, fn in ipairs(list) do
					if type(fn) == "function" then
						local okInfo, source, line = pcall(debug.info, fn, "sl")
						if okInfo and source == "ReplicatedStorage.UI.Modules.TreadmillBoostPopup" and line == 294 then
							tapHandler = fn
							break
						end
					end
				end
			end
			return tapHandler
		end
		trackConnection(boost.OnClientEvent:Connect(function(tokenValue)
			if STATE.autoTap ~= true or not running() or not training() then
				return
			end
			task.delay(0.15 + math.random() * 0.3, function()
				if running() and training() then
					-- Only press the button while the game is actually showing it
					-- (it skips showing it while the shop is open); otherwise just
					-- send the token so the combo still counts.
					local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
					local button = playerGui and playerGui:FindFirstChild("TAPTreadmillBoost", true)
					local screen = button and button:FindFirstAncestorWhichIsA("ScreenGui")
					local handler = screen and screen.Enabled and findTapHandler() or nil
					local pressed = handler ~= nil and pcall(handler)
					if not pressed then
						pcall(boost.FireServer, boost, tokenValue)
					end
					stats.taps += 1
				end
			end)
		end))
	end
end

-- Coaches give a speed boost. Buys the strongest one you can afford (cash ones,
-- while the shop has stock) and wears the best you own.
local coachAt = 0
local function stepCoach()
	if STATE.autoCoach ~= true or os.clock() - coachAt < 15 or not CoachConfig then
		return
	end
	coachAt = os.clock()
	local data = playerData().Coaches
	local owned = type(data) == "table" and type(data.Owned) == "table" and data.Owned or {}
	local ownedSet = {}
	for key, value in pairs(owned) do
		if value == true or (type(value) == "number" and value > 0) then
			ownedSet[key] = true
		elseif type(value) == "string" then
			ownedSet[value] = true
		elseif type(value) == "table" then
			ownedSet[key] = true
		end
	end
	local list = {}
	for _, coach in pairs(type(CoachConfig.Coaches) == "table" and CoachConfig.Coaches or {}) do
		if type(coach) == "table" and coach.Id then
			list[#list + 1] = coach
		end
	end
	table.sort(list, function(a, b)
		return (tonumber(a.Boost) or 0) > (tonumber(b.Boost) or 0)
	end)
	local bestOwned, bestBoost = nil, 0
	for _, coach in ipairs(list) do
		if ownedSet[coach.Id] and (tonumber(coach.Boost) or 0) > bestBoost then
			bestOwned, bestBoost = coach, tonumber(coach.Boost) or 0
		end
	end
	for _, coach in ipairs(list) do
		local price = tonumber(coach.Price)
		if (tonumber(coach.Boost) or 0) <= bestBoost then
			break
		end
		if price and not ownedSet[coach.Id] and cash() >= price then
			local ok, result = invoke("Coaches", "Purchase", coach.Id)
			if succeeded(ok, result) then
				stats.coaches += 1
				notify("Bought coach " .. tostring(coach.Name or coach.Id), "+" .. tostring(coach.Boost) .. " speed boost")
				return
			end
		end
	end
	local equipped = type(data) == "table" and data.Equipped or ""
	if bestOwned and bestOwned.Id ~= equipped then
		invoke("Coaches", "Equip", bestOwned.Id)
	end
end

-- Merge: two of the same pack in the Mutate Machine make one heavier pack.
-- The game nags about it and the server takes it from anywhere.
local mergeAt = 0
-- Bigger packs earn more (game's own formula: 100 kg ~6T/s, 1000 kg ~16T/s,
-- 2778 kg ~38T/s for the same character), and one merged pack takes less plot
-- space than the two it came from. Past ~4000 kg its footprint (~30x38 studs)
-- rarely finds a gap between growing packs, so merging stops there.
local MERGE_MAX_KG = 4000
local function stepMerge()
	if STATE.autoMerge ~= true or os.clock() - mergeAt < 20 then
		return
	end
	mergeAt = os.clock()
	local groups = {}
	for _, entry in ipairs(backpack()) do
		if type(entry) == "table" and entry.Id and entry.Kind ~= "Character" and entry.PackName and entry.CoachId == nil then
			local key = tostring(entry.PackName) .. "|" .. tostring(entry.Mutation or "")
			local group = groups[key]
			if not group then
				group = { count = 0 }
				groups[key] = group
			end
			group.count += 1
			group.weight = (group.weight or 0) + (tonumber(entry.Weight) or 0)
			if not group.best or (tonumber(entry.Weight) or 0) > (tonumber(group.best.Weight) or 0) then
				group.best = entry
			end
		end
	end
	for _, group in pairs(groups) do
		-- Merging adds the weights together and a pack's size grows with its
		-- weight; past MERGE_MAX_KG it stops fitting on a full plot.
		if group.count >= 2 and (group.weight or 0) <= MERGE_MAX_KG then
			local ok, result = invoke("Mutate", "MergeAll", group.best.Id)
			if succeeded(ok, result) then
				stats.merged = (stats.merged or 0) + (type(result) == "table" and tonumber(result.Count) or 1)
				local pack = type(result) == "table" and type(result.Pack) == "table" and result.Pack or group.best
				noteActivity("Merged " .. tostring(group.best.PackName) .. " packs · " .. tostring(pack.Weight or "?") .. " kg")
			end
			task.wait(1.1)
		end
	end
end

-- Potions: drink luck, cash, speed and mutation potions when that boost isn't
-- already running.
local potionAt = 0
local function stepPotions()
	if STATE.autoPotions ~= true or os.clock() - potionAt < 20 or not Extra.Items or not Extra.Cosmetic then
		return
	end
	potionAt = os.clock()
	local active = playerData().Potions
	active = type(active) == "table" and active or {}
	local now = os.time()
	local best = {}
	for _, item in pairs(type(Extra.Items.Items) == "table" and Extra.Items.Items or {}) do
		local kind = type(item) == "table" and item.Potion
		if kind and item.Id then
			local boost = active[kind]
			local endsAt = type(boost) == "table" and tonumber(boost.EndsAt) or 0
			if endsAt <= now + 5 then
				local okCount, count = pcall(function()
					local cosmetic = Extra.Cosmetic.Get(item.Id)
					return cosmetic and Extra.Cosmetic.GetPlayerCount(LocalPlayer, cosmetic) or 0
				end)
				elevate()
				if okCount and (tonumber(count) or 0) > 0 then
					local power = (tonumber(item.Multiplier) or 1) * 1000 + (tonumber(item.Minutes) or 0)
					if not best[kind] or power > best[kind].power then
						best[kind] = { item = item, power = power }
					end
				end
			end
		end
	end
	for kind, pick in pairs(best) do
		local ok, result = invoke("Items", "Use", pick.item.Id)
		if succeeded(ok, result) then
			stats.potions = (stats.potions or 0) + 1
			noteActivity("Used " .. tostring(pick.item.DisplayName or pick.item.Id) .. " (x" .. tostring(pick.item.Multiplier) .. " " .. kind .. ")")
		end
		task.wait(0.5)
	end
end

-- Owned count of a backpack item (potions, spins, gear are all "cosmetics").
local function itemCount(id)
	if not Extra.Cosmetic then
		return 0
	end
	local ok, count = pcall(function()
		local cosmetic = Extra.Cosmetic.Get(id)
		return cosmetic and Extra.Cosmetic.GetPlayerCount(LocalPlayer, cosmetic) or 0
	end)
	elevate()
	return ok and tonumber(count) or 0
end

-- Lucky Spins (dungeon drops): x100 / x250 / x500 luck on the next pack open.
function STATE.useLuckySpin(pack)
	local best = nil
	for _, item in pairs(Extra.Items and type(Extra.Items.Items) == "table" and Extra.Items.Items or {}) do
		if type(item) == "table" and type(item.Id) == "string" and string.find(item.Id, "^LuckySpin")
			and itemCount(item.Id) > 0 and (not best or (tonumber(item.Luck) or 0) > (tonumber(best.Luck) or 0)) then
			best = item
		end
	end
	if not best then
		return false
	end
	local ok, result = invoke("Items", "Use", best.Id)
	if succeeded(ok, result) then
		stats.spins = (stats.spins or 0) + 1
		noteActivity("Used " .. tostring(best.DisplayName or "Lucky Spin") .. " (x" .. tostring(best.ShownLuck or "?") .. " luck) on " .. tostring(pack and pack.PackName or "a pack"))
		task.wait(0.4)
		return true
	end
	return false
end

-- Gear (dungeon drops) gives speed, luck and damage: wear the best.
local gearAt = 0
local function stepGear()
	if STATE.autoGear ~= true or os.clock() - gearAt < 120 then
		return
	end
	gearAt = os.clock()
	local ok, result = invoke("Items", "EquipBest")
	if ok and type(result) == "table" and result.Success == true and (tonumber(result.Changed) or 1) > 0 then
		noteActivity("Equipped your best gear")
	end
end

-- Weapons unlock as you progress: hold the strongest one you've unlocked.
local weaponAt = 0
local weaponLocked = {}
local function stepWeapon()
	local config = Extra.Weapons
	if STATE.autoWeapon ~= true or os.clock() - weaponAt < 300 or not config or type(config.GetAll) ~= "function" then
		return
	end
	weaponAt = os.clock()
	local okList, list = pcall(config.GetAll)
	if not okList or type(list) ~= "table" then
		return
	end
	local index = playerData().Index
	local current = type(index) == "table" and index.EquippedWeapon or nil
	local currentPower = 0
	for _, weapon in ipairs(list) do
		if weapon.Id == current then
			currentPower = tonumber(weapon.Power) or 0
		end
	end
	table.sort(list, function(a, b)
		return (tonumber(a.Power) or 0) > (tonumber(b.Power) or 0)
	end)
	for _, weapon in ipairs(list) do
		local power = tonumber(weapon.Power) or 0
		if power <= currentPower then
			break
		end
		if os.clock() >= (weaponLocked[weapon.Id] or 0) then
			local ok, result = invoke("Tools", "EquipWeapon", weapon.Id)
			local reason = type(result) == "table" and result.Reason or nil
			if reason == "Cooldown" then
				task.wait(1.6)
				ok, result = invoke("Tools", "EquipWeapon", weapon.Id)
				reason = type(result) == "table" and result.Reason or nil
			end
			if ok and type(result) == "table" and result.Success then
				noteActivity("Equipped " .. tostring(result.DisplayName or weapon.Id) .. " (power " .. tostring(power) .. ")")
				return
			end
			if reason == "Locked" then
				weaponLocked[weapon.Id] = os.clock() + 1800
			end
			task.wait(1.6)
		end
	end
end

-- The characters earning on your plot, best first (rarity, then weight).
local function bestPlacedCharacters()
	local list = {}
	for _, entry in pairs(placedList()) do
		if type(entry) == "table" and entry.Id and entry.Kind == "Character" then
			list[#list + 1] = entry
		end
	end
	table.sort(list, function(a, b)
		local ra, rb = rarityRank(a.Rarity), rarityRank(b.Rarity)
		if ra ~= rb then
			return ra > rb
		end
		return (tonumber(a.Weight) or 0) > (tonumber(b.Weight) or 0)
	end)
	return list
end

-- Grades multiply a character's income (Gems from the Dungeons, 100 a roll).
-- A roll REPLACES the grade, so like the game's own auto roll it only rolls a
-- character until it reaches your target grade, best characters first.
local gradesAt = 0
local function stepGrades()
	local config = Extra.Grades
	if STATE.autoGrades ~= true or os.clock() - gradesAt < 5 or not config then
		return
	end
	gradesAt = os.clock()
	local order = type(config.Order) == "table" and config.Order or {}
	local targetRank = table.find(order, STATE.gradeTarget) or 99
	local cost = tonumber(config.RollCost) or 100
	for _ = 1, 20 do
		if not running() or STATE.autoGrades ~= true or (tonumber(playerData().Gems) or 0) < cost then
			return
		end
		local pick = nil
		for _, entry in ipairs(bestPlacedCharacters()) do
			if (table.find(order, entry.Grade) or 0) < targetRank then
				pick = entry
				break
			end
		end
		if not pick then
			return
		end
		local ok, result = invoke("Grades", "Roll", pick.Id)
		if not (ok and type(result) == "table" and result.Success) then
			return
		end
		stats.grades = (stats.grades or 0) + 1
		local got = tostring(result.Grade)
		if (table.find(order, got) or 0) >= targetRank then
			noteActivity(tostring(pick.CharacterName) .. " got grade " .. got .. "!")
			notify("Grade " .. got, tostring(pick.CharacterName) .. " reached your target")
		end
		task.wait(0.4)
	end
end

-- Traits (Trait Rerolls, one per roll): income traits for your best characters.
local TRAIT_TARGET_INCOME = { ["Any income trait"] = 1.01, ["Income x2 or better"] = 2, ["Blessed (x3)"] = 3 }
local traitsAt = 0
local function stepTraits()
	local config = Extra.Traits
	if STATE.autoTraits ~= true or os.clock() - traitsAt < 5 or not config or type(config.Traits) ~= "table" then
		return
	end
	traitsAt = os.clock()
	local wanted = TRAIT_TARGET_INCOME[STATE.traitTarget] or 2
	local function income(trait)
		local info = trait and config.Traits[trait]
		return type(info) == "table" and tonumber(info.Income) or 1
	end
	for _ = 1, 20 do
		if not running() or STATE.autoTraits ~= true or (tonumber(playerData().TraitRerolls) or 0) < (tonumber(config.RollCost) or 1) then
			return
		end
		local pick = nil
		for _, entry in ipairs(bestPlacedCharacters()) do
			if income(entry.Trait) < wanted then
				pick = entry
				break
			end
		end
		if not pick then
			return
		end
		local ok, result = invoke("Traits", "Roll", pick.Id)
		if not (ok and type(result) == "table" and result.Success) then
			return
		end
		stats.traits = (stats.traits or 0) + 1
		if income(result.Trait) >= wanted then
			noteActivity(tostring(pick.CharacterName) .. " got the " .. tostring(result.Trait) .. " trait!")
		end
		task.wait(0.4)
	end
end

-- Towers: endless floors fought by the game's own auto battle with your best
-- characters. Every floor can drop Gems, potions, gear, Lucky Spins or units
-- (rare, ~1% each on the early towers). Runs for a while every so often, then
-- the hub goes back to stealing and training.
local tower = { nextAt = os.clock() + 20, floor = 0, name = nil }
do
	local remote = RemoteRoot:FindFirstChild("Towers")
	local event = remote and remote:FindFirstChild("Event")
	if event and event:IsA("RemoteEvent") then
		trackConnection(event.OnClientEvent:Connect(function(data)
			if type(data) == "table" and data.Kind == "Floor" and tonumber(data.Floor) then
				tower.floor = tonumber(data.Floor)
				tower.best = math.max(tower.best or 0, tower.floor)
			end
		end))
	end
end
local function towerTeam()
	local size = Extra.Towers and tonumber(Extra.Towers.TeamSize) or 4
	local ids, names = {}, {}
	for _, entry in ipairs(bestPlacedCharacters()) do
		if #ids >= size then
			break
		end
		ids[#ids + 1] = entry.Id
		names[#names + 1] = tostring(entry.CharacterName)
	end
	return ids, names
end
local function stepTower()
	if STATE.autoTowers ~= true or os.clock() < tower.nextAt or carrying() then
		return false
	end
	tower.nextAt = os.clock() + 120
	local ids, names = towerTeam()
	if #ids == 0 then
		return false
	end
	local list = {}
	if STATE.towerChoice == "Best open" then
		local top = tonumber(string.match(bestStage(), "%d+")) or 1
		for index = math.min(top, 11), 1, -1 do
			list[#list + 1] = "Stage" .. index
		end
	else
		list[1] = STATE.towerChoice
	end
	leaveTreadmill()
	local started = nil
	for _, name in ipairs(list) do
		local ok, result = invoke("Towers", "Start", { Tower = name, Ids = ids, Auto = true })
		if ok and type(result) == "table" and result.Success then
			started = name
			break
		end
		local reason = type(result) == "table" and tostring(result.Reason or result.Message or "") or ""
		if reason == "Busy" then
			started = name
			break
		end
		task.wait(0.7)
	end
	if not started then
		STATE.detail = "No tower open right now"
		return false
	end
	tower.name, tower.floor = started, 0
	local minutes = tonumber(STATE.towerMinutes) or 5
	local gemsBefore = tonumber(playerData().Gems) or 0
	noteActivity("Tower " .. started .. " with " .. table.concat(names, ", "))
	local ends = os.clock() + minutes * 60
	while running() and STATE.autoTowers == true and os.clock() < ends do
		STATE.status = string.format("In the %s tower · floor %d · %ds left", started, tower.floor, math.ceil(ends - os.clock()))
		task.wait(1)
	end
	fire("Towers", "Exit")
	task.wait(2)
	local gems = (tonumber(playerData().Gems) or 0) - gemsBefore
	noteActivity(string.format("Tower %s: reached floor %d%s", started, tower.floor, gems > 0 and (" · +" .. gems .. " Gems") or ""))
	tower.nextAt = os.clock() + (tonumber(STATE.towerEvery) or 30) * 60
	tower.name = nil
	return true
end

-- Dungeons (50B+ Speed): the real Gem source (Gems roll Grades), plus potions,
-- gear, Lucky Spins and units. The hub picks the same team as the game's
-- Equip Best: anyone the game will fight with, Cosmic or better, strongest
-- first. Craft machine units count. Dungeon and Infinity Castle units still
-- don't. It opens a party, starts it, and the game teleports you in. The
-- dungeon side of this script fights with the game's Auto battle, replays
-- when your team falls, and brings you back.
local dungeon = { nextTry = os.clock() + 45 }
do
	local ticket = readTicket()
	if ticket and ticket.state == "done" and ticket.reported == false then
		ticket.reported = true
		writeTicket(ticket)
		task.defer(function()
			noteActivity(string.format("Dungeon: +%s Gems, reached wave %s", tostring(ticket.gems or 0), tostring(ticket.wave or 0)))
		end)
	elseif ticket and (ticket.state == "going" or ticket.state == "inside") then
		-- Came back without the dungeon side finishing (kicked, rejoined): count
		-- it as a run so the hub doesn't go straight back in.
		ticket.state = "done"
		ticket.leftAt = os.time()
		ticket.reported = true
		writeTicket(ticket)
	end
end
local function dungeonTeam()
	local util, characters = Extra.TowerUtil, Extra.Characters
	local ranks = PacksConfig and PacksConfig.RarityRank or {}
	local floor = ranks.Cosmic or 7
	local units = {}
	for _, list in ipairs({ backpack(), placedList() }) do
		for _, entry in pairs(list) do
			if type(entry) == "table" and entry.Kind == "Character" and entry.OpeningCommittedAt == nil and type(entry.CharacterName) == "string" then
				local info = characters and characters.Get and characters.Get(entry.CharacterName)
				-- The game's own IsPlayable list. Craft machine units are on it
				-- now; dungeon, dungeon-pack and Infinity Castle units are not.
				local playable = false
				if util and type(util.IsPlayable) == "function" then
					local okPlay, result = pcall(util.IsPlayable, entry.CharacterName)
					playable = okPlay and result == true
				else
					local stage = info and tostring(info.Stage)
					local never = util and type(util.NeverPlayable) == "table" and util.NeverPlayable[entry.CharacterName]
					playable = info ~= nil and not never and stage ~= "Dungeons" and stage ~= "DungeonPack" and stage ~= "InfinityCastle"
				end
				if playable then
					local rank = ranks[entry.Rarity or (info and info.Rarity)]
					if rank and rank >= floor then
						local okStats, statsOf = pcall(util.GetStats, entry)
						units[#units + 1] = { id = entry.Id, name = entry.CharacterName, damage = okStats and type(statsOf) == "table" and tonumber(statsOf.Damage) or 0 }
					end
				end
			end
		end
	end
	elevate()
	table.sort(units, function(a, b)
		return a.damage > b.damage
	end)
	local size = 3
	if util and type(util.GetTeamSize) == "function" then
		local okSize, value = pcall(util.GetTeamSize, playerData().Tower)
		size = okSize and tonumber(value) or size
	end
	local ids, names = {}, {}
	for index = 1, math.min(size, #units) do
		ids[index] = units[index].id
		names[index] = units[index].name
	end
	return ids, names
end
STATE.dungeonTeam = dungeonTeam
local function dungeonWait()
	local ticket = readTicket()
	local last = ticket and tonumber(ticket.leftAt or ticket.startedAt) or 0
	return math.max(0, last + (tonumber(STATE.dungeonEvery) or 60) * 60 - os.time())
end
STATE.dungeonWait = dungeonWait
local function stepDungeon()
	if STATE.autoDungeon ~= true or os.clock() < dungeon.nextTry or carrying() then
		return false
	end
	dungeon.nextTry = os.clock() + 60
	local portal = Extra.Towers and Extra.Towers.Portal
	local minimum = portal and tonumber(portal.MinimumSpeed) or 50e9
	if speedStat() < minimum then
		dungeon.nextTry = os.clock() + 300
		return false
	end
	if dungeonWait() > 0 then
		return false
	end
	if Extra.DungeonUtil and type(Extra.DungeonUtil.GetPortal) == "function" then
		local okPortal, open = pcall(Extra.DungeonUtil.GetPortal, Workspace:GetServerTimeNow())
		elevate()
		if okPortal and open == false then
			return false
		end
	end
	local ids, names = dungeonTeam()
	if #ids == 0 then
		STATE.detail = "No Cosmic or better character for the Dungeon yet"
		dungeon.nextTry = os.clock() + 600
		return false
	end
	leaveTreadmill()
	local label = DUNGEON_LABELS[STATE.dungeonChoice] or "Double Dugeons"
	-- The party remotes answer "Slow down!" when pressed back to back, like a
	-- player clicking through the window too fast.
	local function partyCall(name, ...)
		local ok, result
		for _ = 1, 4 do
			ok, result = invoke("DungeonParty", name, ...)
			if succeeded(ok, result) or reasonOf(ok, result) ~= "Slow down!" then
				break
			end
			task.wait(2.5)
		end
		task.wait(1.2)
		return ok, result
	end
	local ok, result = partyCall("SetTeam", ids)
	if succeeded(ok, result) then
		ok, result = partyCall("Open", label)
	end
	if not succeeded(ok, result) then
		noteActivity("Dungeon: " .. reasonOf(ok, result))
		fire("DungeonParty", "Leave")
		dungeon.nextTry = os.clock() + 300
		return false
	end
	local previous = readTicket()
	local untilFall = STATE.dungeonMinutes == "Until my team falls"
	writeTicket({
		state = "going",
		startedAt = os.time(),
		dungeon = label,
		minutes = tonumber(STATE.dungeonMinutes) or 15,
		untilFall = untilFall,
	})
	queueHub()
	STATE.status = "Going to the " .. tostring(STATE.dungeonChoice)
	noteActivity("Dungeon " .. tostring(STATE.dungeonChoice) .. " with " .. table.concat(names, ", "))
	ok, result = partyCall("Start")
	if succeeded(ok, result) then
		-- The game teleports you a few seconds after the start.
		local started = os.clock()
		while running() and os.clock() - started < 45 do
			STATE.status = "Teleporting to the " .. tostring(STATE.dungeonChoice)
			task.wait(1)
		end
	end
	if not running() then
		return true
	end
	-- Still here: the start or the teleport didn't go through.
	writeTicket(previous or { state = "done", leftAt = 0, reported = true })
	fire("DungeonParty", "Leave")
	noteActivity("Dungeon didn't start: " .. reasonOf(ok, result))
	dungeon.nextTry = os.clock() + 300
	return true
end

-- Codes: each gives a short potion. Tried once per account (the game remembers).
local CODES = { "KaidoBossBug", "Buubles", "Update3", "ThanksGuys", "FreeAcy", "ThanksFor500K", "BuubWasHere", "StealAnAnimePack", "BestCommunity", "AdminAbuse" }
local codeTried = {}
local function stepCodes()
	if STATE.autoCodes ~= true then
		return
	end
	local redeemed = playerData().RedeemedCodes
	redeemed = type(redeemed) == "table" and redeemed or {}
	local done = {}
	for key, value in pairs(redeemed) do
		done[string.lower(tostring(type(key) == "string" and key or value))] = true
	end
	for _, code in ipairs(CODES) do
		if not codeTried[code] and not done[string.lower(code)] then
			local ok, result = invoke("Codes", "Redeem", code)
			local message = type(result) == "table" and tostring(result.Message or "") or ""
			if string.find(message, "Wait a moment", 1, true) then
				task.wait(3)
				return
			end
			codeTried[code] = true
			if succeeded(ok, result) then
				noteActivity("Code " .. code .. ": " .. message)
			end
			task.wait(3)
		end
	end
end

-- Free rewards ------------------------------------------------------------------------
local claimAt = 0
local function stepClaims(force)
	if not force and (STATE.autoClaim ~= true or os.clock() - claimAt < 60) then
		return 0
	end
	claimAt = os.clock()
	local count = 0
	for _, call in ipairs({
		{ "Daily", "Claim" },
		{ "FreeGift", "Claim" },
		{ "Offline", "Claim" },
	}) do
		local ok, result = invoke(call[1], call[2])
		if succeeded(ok, result) then
			count += 1
		end
		task.wait(0.3)
	end
	-- Index rewards are claimed per tab: normal, then each mutation tab
	-- (Gold, Diamond, ...). The game's Claim All sends (nil, nil, mutation).
	local tabs = { false }
	local okMutations, MutationConfig = pcall(require, Shared.Configs.MutationConfig)
	elevate()
	local names = okMutations and type(MutationConfig) == "table" and MutationConfig.Mutations
	for name in pairs(type(names) == "table" and names or {}) do
		if type(name) == "string" then
			tabs[#tabs + 1] = name
		end
	end
	if #tabs == 1 then
		for _, name in ipairs({ "Gold", "Emerald", "Diamond", "Cursed", "Transcendent", "Glitched", "Mystic", "Demonic" }) do
			tabs[#tabs + 1] = name
		end
	end
	for _, tab in ipairs(tabs) do
		local ok, claimed = invoke("Index", "ClaimReward", nil, nil, tab or nil)
		if ok and claimed == true then
			count += 1
			noteActivity("Claimed Index rewards" .. (tab and (" (" .. tab .. ")") or ""))
		end
		task.wait(0.4)
	end
	stats.claimed += count
	if count > 0 then
		noteActivity("Claimed " .. count .. " reward" .. (count == 1 and "" or "s"))
	end
	return count
end
function STATE.claimNow()
	return stepClaims(true)
end

-- Defend My Packs: other players can steal the packs growing on your plot.
-- When someone is carrying one of yours, chase them, swing your bat (the
-- game's own swing, its normal reach and cooldown) until they drop it, then
-- grab it back. Only ever goes after a player carrying YOUR pack.
local defend = { ids = {}, scanned = 0 }
local function myPackIds()
	if os.clock() - defend.scanned > 1 then
		defend.scanned = os.clock()
		for _, entry in ipairs(placedList()) do
			if type(entry) == "table" and entry.Id and entry.Kind ~= "Character" then
				defend.ids[entry.Id] = os.clock()
			end
		end
		for id, seen in pairs(defend.ids) do
			if os.clock() - seen > 900 then
				defend.ids[id] = nil
			end
		end
	end
	return defend.ids
end
local function findThief()
	local stealing = serverData().Stealing
	if type(stealing) ~= "table" then
		return nil
	end
	local mine = myPackIds()
	for userId, entry in pairs(stealing) do
		if tostring(userId) ~= tostring(LocalPlayer.UserId) and type(entry) == "table" and entry.Id and mine[entry.Id] then
			local thief = Players:GetPlayerByUserId(tonumber(userId) or 0)
			local root = thief and thief.Character and thief.Character:FindFirstChild("HumanoidRootPart")
			if root then
				return thief, entry, tostring(userId)
			end
		end
	end
	return nil
end
local function batTool()
	local char = character()
	for _, holder in ipairs({ char, LocalPlayer:FindFirstChild("Backpack") }) do
		for _, item in ipairs(holder and holder:GetChildren() or {}) do
			if item:IsA("Tool") and (item:GetAttribute("IsWeapon") or item:GetAttribute("IsBat")) then
				return item
			end
		end
	end
	return nil
end
local function stepDefend()
	if STATE.autoDefend ~= true or carrying() then
		return false
	end
	local thief, entry, userId = findThief()
	if not thief then
		return false
	end
	local name = STATE.streamerMode and "a thief" or thief.DisplayName
	local packName = tostring(entry.PackName or "pack")
	noteActivity("Chasing " .. name .. " (stole your " .. packName .. ")")
	notify("Someone stole your " .. packName, "Chasing them with your bat")
	leaveTreadmill()
	local bat = batTool()
	local char, _, hum = character()
	if bat and hum and bat.Parent ~= char then
		pcall(hum.UnequipTools, hum)
		pcall(hum.EquipTool, hum, bat)
		fire("Tools", "RequestEquip", { Equipped = true, Tool = bat })
	end
	local lastSwing = 0
	local ends = os.clock() + 30
	while running() and STATE.autoDefend == true and os.clock() < ends do
		local stealing = serverData().Stealing
		local still = type(stealing) == "table" and stealing[userId] or nil
		if type(still) ~= "table" or still.Id ~= entry.Id then
			break
		end
		local theirRoot = thief.Character and thief.Character:FindFirstChild("HumanoidRootPart")
		local myChar, root, myHum = character()
		if not theirRoot or not root then
			break
		end
		STATE.status = "Chasing " .. name .. " · they have your " .. packName
		fixWalkSpeed(myChar, myHum)
		steer(root, myHum, theirRoot.Position + theirRoot.AssemblyLinearVelocity * 0.15)
		bat = bat and bat.Parent == myChar and bat or batTool()
		if bat and bat.Parent ~= myChar then
			pcall(myHum.EquipTool, myHum, bat)
		end
		if bat and (theirRoot.Position - root.Position).Magnitude <= 11 and os.clock() - lastSwing > 0.65 then
			lastSwing = os.clock()
			pcall(bat.Activate, bat)
		end
		task.wait(0.05)
	end
	stopMoving()
	local _, _, humNow = character()
	if humNow then
		pcall(humNow.UnequipTools, humNow)
	end
	local stealing = serverData().Stealing
	local still = type(stealing) == "table" and stealing[userId] or nil
	if not (type(still) == "table" and still.Id == entry.Id) then
		stats.defended = (stats.defended or 0) + 1
		noteActivity(name .. " dropped your " .. packName .. ", grabbing it back")
		if STATE.autoRecover == true then
			STATE.recover = { id = entry.Id, name = packName, untilT = os.clock() + 30, tries = 0 }
		end
	else
		noteActivity(name .. " got away with your " .. packName)
	end
	return true
end

-- Main loop: one job at a time so walking never fights itself.
local lastSteal = 0
local function stepMain()
	if stepDefend() then
		return
	end
	stepOpen()
	stepMerge()
	if stepPlace() then
		return
	end
	stepEquipBest()
	if stepTutorial() then
		return
	end
	stepAura()
	stepCoach()
	stepPotions()
	stepGear()
	stepWeapon()
	stepGrades()
	stepTraits()
	stepUpgrades()
	stepRebirth()
	if stepDungeon() then
		return
	end
	if stepTower() then
		return
	end
	local trainFor = tonumber(STATE.trainSeconds) or 60
	-- Plot full and packs already waiting: more steals would only pile up in
	-- the backpack, so train (speed unlocks better stages) until there's room.
	local waiting = 0
	for _, entry in ipairs(backpack()) do
		if type(entry) == "table" and entry.Kind ~= "Character" then
			waiting += 1
		end
	end
	local backlog = waiting >= 6 and STATE.autoTrain == true and tutorialStage() == nil
	local recovering = STATE.recover ~= nil and os.clock() < STATE.recover.untilT
	local eventPrompt, _, eventName = nil, nil, nil
	if STATE.autoSteal == true and not recovering then
		eventPrompt, _, eventName = STATE.eventTarget()
	end
	-- An event pack that beats what you already own skips the train timer.
	-- If the event is up and nothing spawned is better, keep training.
	local stealDue = STATE.autoSteal == true and (eventPrompt or recovering or (not backlog
		and (STATE.autoTrain ~= true or os.clock() - lastSteal >= trainFor or tutorialStage() ~= nil)))
	if stealDue then
		lastSteal = os.clock()
		stepSteal()
		return
	end
	if STATE.autoTrain == true then
		if not training() then
			STATE.status = "Training on the treadmill"
			if startTraining() then
				stats.trained += 1
			end
		else
			local left = math.max(0, math.ceil(trainFor - (os.clock() - lastSteal)))
			STATE.status = backlog and ("Training · " .. waiting .. " packs waiting for room on your plot")
				or (STATE.autoSteal == true and ("Training · next steal in " .. left .. "s") or "Training on the treadmill")
		end
		if eventName and not eventPrompt then
			STATE.detail = eventName .. " event · nothing better than what you have"
		end
	elseif STATE.autoSteal ~= true then
		STATE.status = "Idle"
	end
end

-- Player helpers.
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
		Author = "Steal an Anime Pack",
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
		elseif key == "autoClaim" and on then
			task.spawn(STATE.claimNow)
		elseif key == "autoTrain" and not on and training() then
			task.spawn(leaveTreadmill)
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
	local farmTab = Window:Tab({ Title = "Stealing", Icon = "package" })
	local speedTab = Window:Tab({ Title = "Speed", Icon = "zap" })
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
				confirm("Use the recommended settings?", "Puts every feature back to the hub's recommended setup. Your sell and keep settings, walk speed and look settings stay as they are.", function()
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
	button(homeTab, "Start / Stop Stealing", "Turns Auto Steal on or off", "power", function()
		local on = STATE.autoSteal ~= true
		onToggle("autoSteal", on)
		syncToggle("autoSteal")
		notify(on and "Stealing started" or "Stealing stopped", "")
	end)
	button(homeTab, "Claim Now", "Daily reward, free gift, offline cash and Index rewards", "gift", function()
		task.spawn(function()
			local count = STATE.claimNow()
			notify(count > 0 and ("Claimed " .. count) or "Nothing ready", "")
		end)
	end)
	local activityInfo = card(homeTab, "Activity", "Waiting for the next thing the hub does.", "list")

	local stealInfo
	do
		local stealBox = section(farmTab, "Auto Steal", "package")
		toggle(stealBox, "Auto Steal", "autoSteal", "Walks to the best pack, steals it and runs it back to your plot. Walked, never teleported")
		toggle(stealBox, "Dodge Traps", "dodgeTraps", "Walks around traps other players dropped on the stages (one freezes you 7 s, long enough for the guard to catch you) and skips packs lying on one")
		toggle(stealBox, "Auto Traps", "autoTraps", "Drops your traps just inside the exit of the stage you steal from, where other thieves run out. Traps only work on stages, not on plots or the road")
		toggle(stealBox, "Defend My Packs", "autoDefend", "If another player steals a pack from your plot, the hub chases them and swings your bat until they drop it, then takes it back. Only goes after players carrying YOUR pack")
		toggle(stealBox, "Go Back For Dropped Packs", "autoRecover", "If you get knocked down or caught and drop your pack, the hub gets back up and steals it again right away (up to 2 tries)")
		choice(stealBox, "Stage", "Best for my speed = the highest stage with a pack you can safely reach (rarest pack there), plus packs right by the exit one stage above. The tutorial stage always goes first", STAGE_OPTIONS, function()
			return STATE.stage
		end, function(option)
			STATE.stage = option
		end)
		stealInfo = info(stealBox, "Status", "Starting")

		local plotBox = section(farmTab, "Your Plot", "home")
		toggle(plotBox, "Finish Tutorial", "autoTutorial", "Does the tutorial steps the farm doesn't: luck boost, first aura, free gift")
		toggle(plotBox, "Auto Place", "autoPlace", "Places stolen packs on your plot so they grow")
		toggle(plotBox, "Auto Open", "autoOpen", "Opens packs as soon as they finish growing")
		toggle(plotBox, "Auto Equip Best", "autoEquipBest", "Keeps your best characters on the plot earning cash")
		toggle(plotBox, "Auto Merge Packs", "autoMerge", "Merges 2+ of the same pack into one heavier pack (Mutate Machine). Fewer, bigger packs for your plot")
		toggle(plotBox, "Auto Lucky Spins", "autoSpins", "Uses your Lucky Spins (dungeon drops) right before opening your rarest ready pack")

		local charBox = section(farmTab, "Characters & Gear", "sparkles")
		toggle(charBox, "Auto Equip Best Weapon", "autoWeapon", "Holds the strongest weapon you've unlocked")
		toggle(charBox, "Auto Equip Best Gear", "autoGear", "Wears your best gear (dungeon drops: speed, luck and damage)")
		toggle(charBox, "Auto Grades", "autoGrades", "Spends Gems (100 a roll) rolling grades on your best plot characters until they reach the target. A roll replaces the grade, so it stops at the target")
		choice(charBox, "Grade Target", "Stop rolling a character once it has this grade or better", GRADE_OPTIONS, function()
			return STATE.gradeTarget
		end, function(option)
			STATE.gradeTarget = option
		end)
		local dungeonBox = section(farmTab, "Dungeons", "swords")
		toggle(dungeonBox, "Auto Dungeon", "autoDungeon", "Needs 50B Speed. Every so often, takes your strongest Cosmic+ characters into a Dungeon (the game teleports you there and back). The game's Auto battle fights, the hub replays when your team falls. Best way to get Gems for Grades, plus potions, gear and units")
		choice(dungeonBox, "Dungeon", "Which Dungeon to go to", DUNGEON_OPTIONS, function()
			return STATE.dungeonChoice
		end, function(option)
			STATE.dungeonChoice = option
		end)
		choice(dungeonBox, "Dungeon Minutes", "How long to stay each time (no stealing while you're in there)", DUNGEON_MINUTE_OPTIONS, function()
			return STATE.dungeonMinutes
		end, function(option)
			STATE.dungeonMinutes = option
		end)
		choice(dungeonBox, "Dungeon Every (min)", "How long to steal and train between Dungeon trips", DUNGEON_EVERY_OPTIONS, function()
			return STATE.dungeonEvery
		end, function(option)
			STATE.dungeonEvery = option
		end)
		local towerBox = section(farmTab, "Towers", "castle")
		toggle(towerBox, "Auto Towers", "autoTowers", "Every so often, fights a tower with your best 4 characters using the game's auto battle. Floors can drop Gems, potions, gear, Lucky Spins and units (rare, about 1% each on early towers)")
		choice(towerBox, "Tower", "Best open = the highest stage tower you can enter", TOWER_OPTIONS, function()
			return STATE.towerChoice
		end, function(option)
			STATE.towerChoice = option
		end)
		choice(towerBox, "Tower Minutes", "How long each tower run lasts", TOWER_MINUTE_OPTIONS, function()
			return STATE.towerMinutes
		end, function(option)
			STATE.towerMinutes = option
		end)
		choice(towerBox, "Tower Every (min)", "How often to go fight a tower", TOWER_EVERY_OPTIONS, function()
			return STATE.towerEvery
		end, function(option)
			STATE.towerEvery = option
		end)
		toggle(charBox, "Auto Traits", "autoTraits", "Spends Trait Rerolls on your best plot characters until they have an income trait")
		choice(charBox, "Trait Target", "Income traits: Nature x1.2, Tough x1.25, Income x2, Evolved x2, Blessed x3", TRAIT_OPTIONS, function()
			return STATE.traitTarget
		end, function(option)
			STATE.traitTarget = option
		end)
	end

	local speedInfo
	do
		local trainBox = section(speedTab, "Training", "activity")
		toggle(trainBox, "Auto Train", "autoTrain", "Trains on your treadmill between steals. Speed lets you steal from better stages")
		toggle(trainBox, "Auto Tap Boost", "autoTap", "Hits the TAP button while you train to keep the boost combo going")
		choice(trainBox, "Train Between Steals (seconds)", "How long it trains before the next steal when Auto Steal is on too", TRAIN_OPTIONS, function()
			return STATE.trainSeconds
		end, function(option)
			STATE.trainSeconds = option
		end)
		speedInfo = info(trainBox, "Speed", "Loading")

		local upgradeBox = section(speedTab, "Upgrades", "trending-up")
		toggle(upgradeBox, "Auto Buy Coaches", "autoCoach", "Buys the strongest coach you can afford when the shop has stock (more speed)")
		toggle(upgradeBox, "Auto Buy Auras", "autoAura", "Buys the best aura you can afford and wears your strongest one. Auras multiply your training speed")
		toggle(upgradeBox, "Auto Treadmill Upgrade", "autoTreadmillUpgrade", "Upgrades your treadmill (more speed per second) while it trains")
		toggle(upgradeBox, "Auto Base Upgrade", "autoBaseUpgrade", "Upgrades your base when you can afford it")
		toggle(upgradeBox, "Auto Hatch Luck", "autoLuckUpgrade", "Buys Luck Machine levels (your opening luck = your level). Spends at most 20% of your cash at a time so speed upgrades still get bought")
		toggle(upgradeBox, "Auto Rebirth", "autoRebirth", "Rebirths when you have the speed for it. Rebirth resets your cash for a cash and luck boost")
	end

	do
		local claimBox = section(rewardTab, "Free Rewards", "gift")
		toggle(claimBox, "Auto Claim", "autoClaim", "Daily reward, free gift, offline cash and Index rewards")
		toggle(claimBox, "Auto Redeem Codes", "autoCodes", "Redeems the game's codes once (each gives a short potion)")
		toggle(claimBox, "Auto Use Potions", "autoPotions", "Drinks your luck, cash, speed and mutation potions when that boost isn't running")
	end

	do
		local clientBox = section(playerTab, "Performance & AFK", "cpu")
		toggle(clientBox, "Anti AFK", "antiAfk")
		toggle(clientBox, "Auto Reconnect on Kick", "autoReconnect")
		toggle(clientBox, "Hide Roblox Pause Popup", "noPausePopup")
		toggle(clientBox, "No Invite Pad Popup", "blockInvitePad", "Stops the Invite Friends window that opens every time you run over the Friend Boost pad")
		toggle(clientBox, "Skip New Character Popups", "skipDiscover", "Closes the \"Click Anywhere To Continue\" card for new characters by itself, so it doesn't sit on your screen")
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
		toggle(lookBox, "Show FPS", "showFps", "A small FPS and ping counter at the top of your screen")
		toggle(lookBox, "Hide Popups & Effects", "hidePopups", "No message pop-ups (Hatch Luck upgraded, pack spawned, potion used...) and no fireworks, money bursts, camera zooms or highlights. Less lag. Turn off to get them back")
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
			local shareTag = "ZINOOS-StealAnAnimePack:"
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
		local data = playerData()
		local equipped = 0
		for _, entry in ipairs(placedList()) do
			if type(entry) == "table" and entry.Kind == "Character" then
				equipped += 1
			end
		end
		setInfo(overview, string.format(
			"%s\n$%s  ·  %s speed  ·  Level %s  ·  Rebirths %s\n%d on your plot  ·  %d in backpack\nSession %s",
			tostring(STATE.status or "Waiting"),
			shortNumber(cash()),
			shortNumber(speedStat()),
			tostring(data.Level or 0),
			tostring(data.Rebirths or 0),
			#placedList(),
			#backpack(),
			clock
		))
		local lines = {
			string.format("Stolen %d  ·  Lost %d  ·  Placed %d  ·  Opened %d", stats.steals, stats.lost, stats.placed, stats.opened),
			string.format("Upgrades %d  ·  Auras %d  ·  Coaches %d  ·  Rebirths %d  ·  Claimed %d", stats.upgrades, stats.auras, stats.coaches, stats.rebirths, stats.claimed),
			string.format("Training taps %d  ·  Safe run %.2fs from the exit", stats.taps, tonumber(STATE.safeSeconds) or 0),
		}
		if data.TutorialComplete ~= true and tonumber(data.TutorialStep) then
			lines[#lines + 1] = "Tutorial step " .. tostring(data.TutorialStep) .. " (the hub follows it)"
		end
		if STATE.antiAfk == true then
			lines[#lines + 1] = STATE.antiAfkOperational == true and "Anti AFK active" or "Anti AFK waiting for idle"
		end
		for _, item in ipairs(STATE.activity) do
			lines[#lines + 1] = tostring(item)
		end
		setInfo(activityInfo, table.concat(lines, "\n"))
		local stageKey, tutorial = targetStage()
		local stage = stageInfo(stageKey)
		setInfo(stealInfo, tostring(STATE.status or "Waiting")
			.. (STATE.detail ~= "" and ("\n" .. tostring(STATE.detail)) or "")
			.. "\nTarget: " .. stageKey .. (stage and stage.Text and (" · " .. tostring(stage.Text)) or "") .. (tutorial and " (tutorial)" or ""))
		local nextStage = nil
		for index = 1, 14 do
			local info = stageInfo("Stage" .. index)
			local needed = info and tonumber(info.RecommendedSpeed)
			if needed and speedStat() < needed * 1.5 then
				nextStage = string.format("Stage %d at %s speed (1.5x its %s)", index, shortNumber(needed * 1.5), shortNumber(needed))
				break
			end
		end
		local price = treadmillPrice()
		setInfo(speedInfo, string.format("%s speed  ·  Best stage: %s\n%s\nTreadmill level %d%s",
			shortNumber(speedStat()),
			bestStage(),
			nextStage or "Every stage unlocked",
			treadmillLevel(),
			price and (" · next $" .. shortNumber(price)) or " · max"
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
STATE.version = "1.8.0"

if running() then
	elevate()
	local ok, err = xpcall(installHub, debug.traceback)
	if not ok then
		warn("[Zinoos hub] " .. tostring(err))
	end
end

-- Hide Popups & Effects: the game's message pop-ups (Notification /
-- GlobalMessage) and its server-sent effects (fireworks, money bursts,
-- camera zooms, highlights...) pile up and cost frames. Their handlers are
-- switched off (Disable) and back on when the setting is turned off.
task.spawn(function()
	elevate()
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	if not remotes or typeof(getconnections) ~= "function" then
		return
	end
	local targets = {
		{ "Notification", "Notification" },
		{ "GlobalMessage", "Show" },
		{ "FX", "Firework" },
		{ "FX", "MoneyGained" },
		{ "FX", "PurchaseBurst" },
		{ "FX", "PackGrab" },
		{ "FX", "OfflineCash" },
		{ "FX", "CameraFOV" },
		{ "FX", "Highlight" },
		{ "FX", "GuardImpact" },
	}
	local function setAll(off)
		for _, target in ipairs(targets) do
			local folder = remotes:FindFirstChild(target[1])
			local remote = folder and folder:FindFirstChild(target[2])
			if remote and (remote:IsA("RemoteEvent") or remote:IsA("UnreliableRemoteEvent")) then
				local ok, connections = pcall(getconnections, remote.OnClientEvent)
				for _, connection in ipairs(ok and connections or {}) do
					pcall(function()
						if off and connection.Enabled ~= false then
							connection:Disable()
						elseif not off and connection.Enabled == false then
							connection:Enable()
						end
					end)
				end
			end
		end
	end
	hubCleanup(function()
		setAll(false)
	end)
	local wasOn = nil
	while running() do
		local on = STATE.hidePopups == true
		if on or wasOn then
			-- Re-scan every few seconds: the game can add new handlers.
			setAll(on)
		end
		wasOn = on
		task.wait(5)
	end
end)

-- FPS counter: a small "60 FPS · 45 ms" label at the top of the screen,
-- next to the Zinoos button (Settings > Show FPS).
task.spawn(function()
	elevate()
	local RunService_ = game:GetService("RunService")
	local Stats = game:GetService("Stats")
	local gui, label = nil, nil
	local frames = 0
	trackConnection(RunService_.RenderStepped:Connect(function()
		frames += 1
	end))
	local function build()
		local ok, parent = pcall(function()
			return typeof(gethui) == "function" and gethui() or game:GetService("CoreGui")
		end)
		if not ok or not parent then
			return
		end
		gui = Instance.new("ScreenGui")
		gui.Name = "ZinoosFps"
		gui.ResetOnSpawn = false
		gui.IgnoreGuiInset = true
		gui.DisplayOrder = 50
		label = Instance.new("TextLabel")
		label.AnchorPoint = Vector2.new(0, 0)
		label.Position = UDim2.new(0.5, 78, 0, 10)
		label.Size = UDim2.fromOffset(118, 26)
		label.BackgroundColor3 = Color3.fromRGB(13, 11, 20)
		label.BackgroundTransparency = 0.25
		label.TextColor3 = Color3.fromRGB(245, 247, 251)
		label.Font = Enum.Font.GothamBold
		label.TextSize = 13
		label.Text = "-- FPS"
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(1, 0)
		corner.Parent = label
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromHex("8268FF")
		stroke.Thickness = 1.5
		stroke.Parent = label
		label.Parent = gui
		gui.Parent = parent
		hubCleanup(function()
			pcall(function()
				gui:Destroy()
			end)
		end)
	end
	local last = os.clock()
	while running() do
		task.wait(0.5)
		elevate()
		if STATE.showFps == true then
			if not gui or not gui.Parent then
				pcall(build)
			end
			local now = os.clock()
			local fps = frames / math.max(now - last, 0.001)
			frames, last = 0, now
			local ping = 0
			pcall(function()
				ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue())
			end)
			if label then
				label.Text = string.format("%d FPS · %d ms", math.floor(fps + 0.5), ping)
				label.TextColor3 = fps >= 45 and Color3.fromRGB(140, 255, 170) or (fps >= 25 and Color3.fromRGB(255, 214, 102) or Color3.fromRGB(255, 110, 110))
			end
			if gui then
				gui.Enabled = true
			end
		else
			frames, last = 0, os.clock()
			if gui then
				gui.Enabled = false
			end
		end
	end
end)

-- New character cards ("Click Anywhere To Continue"): the game closes them on
-- a click, which never comes while you're AFK. Call the game's own click
-- handler (Discover module) with a pretend click instead of moving your mouse.
task.spawn(function()
	elevate()
	local handler = nil
	local lastSearch = 0
	local function findHandler()
		if handler or os.clock() - lastSearch < 30 or typeof(getgc) ~= "function" then
			return handler
		end
		lastSearch = os.clock()
		local ok, list = pcall(getgc, false)
		if not ok or type(list) ~= "table" then
			return nil
		end
		for _, fn in ipairs(list) do
			if type(fn) == "function" then
				local okInfo, source, line = pcall(debug.info, fn, "sl")
				if okInfo and source == "ReplicatedStorage.UI.Modules.Discover" and line == 279 then
					handler = fn
					break
				end
			end
		end
		return handler
	end
	local promptsOffSince = nil
	while running() do
		task.wait(1)
		-- Prompts stuck off (see the steal code): turn them back on once no
		-- cinematic has kept them off for 8 seconds.
		pcall(function()
			local service = game:GetService("ProximityPromptService")
			if service.Enabled then
				promptsOffSince = nil
			elseif not promptsOffSince then
				promptsOffSince = os.clock()
			elseif os.clock() - promptsOffSince > 8 then
				service.Enabled = true
				promptsOffSince = nil
			end
		end)
		if STATE.skipDiscover == true then
			pcall(function()
				local gui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
				local message = gui and gui:FindFirstChild("ClickAnywhereMSG", true)
				local screen = message and message:FindFirstAncestorWhichIsA("ScreenGui")
				if message and message.Visible and screen and screen.Enabled and message.TextTransparency < 0.5 then
					local fn = findHandler()
					if fn then
						fn({ UserInputType = Enum.UserInputType.MouseButton1, KeyCode = Enum.KeyCode.Unknown })
					end
				end
			end)
			elevate()
		end
	end
end)

-- The FriendBoost pad (workspace.FriendBoost.Hitbox) opens Roblox's Invite
-- Friends window whenever you stand on it, and it sits right on the straight
-- run between your plot and the stages. Walking around it would slow every
-- trip, so the hub cancels that window only while you're standing on the pad.
-- Inviting friends from the game's buttons still works.
do
	local SocialService = game:GetService("SocialService")
	local function onInvitePad()
		local folder = Workspace:FindFirstChild("FriendBoost")
		local pad = folder and folder:FindFirstChild("Hitbox")
		local _, root = character()
		if not pad or not pad:IsA("BasePart") or not root then
			return false
		end
		local inside = pad.CFrame:PointToObjectSpace(root.Position)
		return math.abs(inside.X) <= pad.Size.X / 2 + 3 and math.abs(inside.Z) <= pad.Size.Z / 2 + 3
			and inside.Y >= -4 and inside.Y <= 12
	end
	if typeof(hookfunction) == "function" and typeof(newcclosure) == "function" then
		local original
		local ok = pcall(function()
			original = hookfunction(SocialService.PromptGameInvite, newcclosure(function(self, ...)
				if running() and STATE.blockInvitePad == true and onInvitePad() then
					return nil
				end
				return original(self, ...)
			end))
		end)
		if ok and original then
			hubCleanup(function()
				pcall(function()
					if typeof(restorefunction) == "function" then
						restorefunction(SocialService.PromptGameInvite)
					else
						hookfunction(SocialService.PromptGameInvite, original)
					end
				end)
			end)
		end
	end
end

-- Stealing, placing, training and upgrades: one job at a time.
task.spawn(function()
	elevate()
	task.wait(1)
	while running() do
		local ok, err = pcall(stepMain)
		if not ok then
			STATE.detail = tostring(err)
			warn("[Zinoos hub] " .. tostring(err))
			task.wait(2)
		else
			task.wait(0.3)
		end
	end
end)

-- Free rewards.
task.spawn(function()
	elevate()
	task.wait(5)
	while running() do
		pcall(stepClaims)
		pcall(stepCodes)
		elevate()
		task.wait(5)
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
		task.wait(4 * 60)
		pulseAntiAfk()
	end
end)
