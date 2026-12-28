-- Zinoos kit: the loading screen and the Config page, the same on every hub.
-- The loader (ZinoosHub.luau) loads this first and keeps it in getgenv().
-- Change something here and every hub has it.

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()

local ROOT = "https://raw.githubusercontent.com/yszvzms6st-pixel/ZinoosHub/main/"
local FOLDER = "ZinoosHub/Configs"
local MAX_CONFIGS = 30
local MAX_SIZE = 200000

local Kit = { hold = false, force = false }

local function elevate()
	if typeof(setthreadidentity) == "function" then
		pcall(setthreadidentity, 8)
	end
end

-- Files ----------------------------------------------------------------------
local function readJson(path)
	if typeof(readfile) ~= "function" or typeof(isfile) ~= "function" then
		return nil
	end
	local ok, data = pcall(function()
		return isfile(path) and HttpService:JSONDecode(readfile(path)) or nil
	end)
	return ok and type(data) == "table" and data or nil
end
local function writeText(path, text)
	if typeof(writefile) ~= "function" then
		return false
	end
	if typeof(makefolder) == "function" then
		local built = ""
		for part in string.gmatch(string.match(path, "^(.*)/") or "", "[^/]+") do
			built = built == "" and part or built .. "/" .. part
			pcall(makefolder, built)
		end
	end
	return (pcall(writefile, path, text))
end
local function writeJson(path, data)
	local ok, text = pcall(HttpService.JSONEncode, HttpService, data)
	return ok and writeText(path, text)
end

-- Every account on this device shares the saved configs of a game. What is
-- picked and how it saves is kept for each account.
local function listPath(name)
	return FOLDER .. "/" .. name .. ".json"
end
local function prefsPath(name)
	return FOLDER .. "/" .. name .. "_" .. tostring(LocalPlayer.UserId) .. ".json"
end
local prefs = {}
function Kit.prefs(name)
	if not prefs[name] then
		local saved = readJson(prefsPath(name)) or {}
		prefs[name] = {
			autoSave = saved.autoSave ~= false,
			autoLoad = saved.autoLoad == true,
			selected = type(saved.selected) == "string" and saved.selected or "",
			path = type(saved.path) == "string" and saved.path or nil,
		}
	end
	return prefs[name]
end
function Kit.savePrefs(name)
	return writeJson(prefsPath(name), Kit.prefs(name))
end
function Kit.configs(name)
	local data = readJson(listPath(name))
	return data and type(data.configs) == "table" and data.configs or {}
end
local function writeConfigs(name, configs)
	-- An empty table would turn into a list, so it always has the version.
	return writeJson(listPath(name), { version = 1, configs = next(configs) and configs or nil })
end
function Kit.names(name)
	local list = {}
	for key in pairs(Kit.configs(name)) do
		table.insert(list, key)
	end
	table.sort(list, function(a, b)
		return string.lower(a) < string.lower(b)
	end)
	return list
end
function Kit.cleanName(text)
	text = string.gsub(tostring(text or ""), "[%c]", "")
	text = string.match(text, "^%s*(.-)%s*$") or ""
	local cut = utf8.len(text) and utf8.offset(text, 25)
	return cut and string.sub(text, 1, cut - 1) or string.sub(text, 1, 40)
end

-- Hubs ask this before they save by themselves.
function Kit.blocked(name)
	if Kit.force then
		return false
	end
	return Kit.hold or not Kit.prefs(name).autoSave
end

-- The loader calls this before the hub starts: Auto Load puts the picked
-- config in place of the last settings.
function Kit.start(name)
	Kit.hold = false
	local mine = Kit.prefs(name)
	if mine.autoLoad and mine.path and mine.selected ~= "" then
		local raw = Kit.configs(name)[mine.selected]
		if type(raw) == "string" and writeText(mine.path, raw) then
			return mine.selected
		end
	end
	return nil
end

-- Configs --------------------------------------------------------------------
-- hub = { game = "ChopATree", path = "...", save = function, say = function(title, text, bad) }
local function current(hub)
	Kit.force = true
	local saved, problem = pcall(hub.save)
	Kit.force = false
	elevate()
	if not saved then
		return nil, tostring(problem)
	end
	local ok, raw = pcall(readfile, hub.path)
	if ok and type(raw) == "string" and raw ~= "" then
		return raw
	end
	return nil
end
local function isConfig(raw)
	if type(raw) ~= "string" or #raw > MAX_SIZE then
		return false
	end
	local ok, data = pcall(HttpService.JSONDecode, HttpService, raw)
	return ok and type(data) == "table"
end
-- Puts these settings in place and starts the hub again with them. Without
-- any, the hub starts like it does for a new player.
local function put(hub, raw)
	if raw then
		return writeText(hub.path, raw)
	end
	local done = writeText(hub.path, "{}")
	if typeof(delfile) == "function" then
		pcall(delfile, hub.path)
		pcall(delfile, hub.path .. ".chosen")
	end
	return done
end
local function apply(hub, raw)
	Kit.hold = true
	if not put(hub, raw) then
		Kit.hold = false
		return false
	end
	task.delay(0.8, function()
		put(hub, raw)
		local ok, problem = pcall(function()
			local fetch = getgenv().ZinoosFetch
			local source = typeof(fetch) == "function" and fetch("ZinoosHub.luau") or game:HttpGet(ROOT .. "ZinoosHub.luau?t=" .. tostring(os.time()))
			local run, broken = loadstring(source)
			assert(run, broken)
			run()
		end)
		if not ok then
			Kit.hold = false
			hub.say("Could not reload", "Execute the hub again to use these settings", true)
			warn("[Zinoos hub] " .. tostring(problem))
		end
	end)
	return true
end

function Kit.saveAs(hub, name)
	name = Kit.cleanName(name)
	if name == "" then
		hub.say("Save Config", "Type a name first", true)
		return false
	end
	local raw = current(hub)
	if not raw then
		hub.say("Save Config", "Your executor can't save files", true)
		return false
	end
	local configs = Kit.configs(hub.game)
	local existed = configs[name] ~= nil
	if not existed and #Kit.names(hub.game) >= MAX_CONFIGS then
		hub.say("Save Config", "You already have " .. MAX_CONFIGS .. " configs. Delete one first", true)
		return false
	end
	configs[name] = raw
	if not writeConfigs(hub.game, configs) then
		hub.say("Save Config", "Your executor can't save files", true)
		return false
	end
	Kit.prefs(hub.game).selected = name
	Kit.savePrefs(hub.game)
	hub.say(existed and "Config updated" or "Config saved", name)
	return true
end
function Kit.load(hub, name)
	local raw = Kit.configs(hub.game)[name]
	if not isConfig(raw) then
		hub.say("Load Config", "Pick a saved config first", true)
		return false
	end
	Kit.prefs(hub.game).selected = name
	Kit.savePrefs(hub.game)
	if not apply(hub, raw) then
		hub.say("Load Config", "Your executor can't save files", true)
		return false
	end
	hub.say("Loading " .. name, "The hub starts again with these settings")
	return true
end
function Kit.delete(hub, name)
	local configs = Kit.configs(hub.game)
	if configs[name] == nil then
		hub.say("Delete Config", "Pick a saved config first", true)
		return false
	end
	configs[name] = nil
	if not writeConfigs(hub.game, configs) then
		hub.say("Delete Config", "Your executor can't save files", true)
		return false
	end
	local mine = Kit.prefs(hub.game)
	if mine.selected == name then
		mine.selected = ""
	end
	Kit.savePrefs(hub.game)
	hub.say("Config deleted", name)
	return true
end
local function stopAutoLoad(hub)
	local mine = Kit.prefs(hub.game)
	mine.autoLoad = false
	Kit.savePrefs(hub.game)
end
function Kit.reset(hub)
	if not apply(hub, nil) then
		hub.say("Reset Settings", "Your executor can't save files", true)
		return false
	end
	stopAutoLoad(hub)
	hub.say("Settings reset", "The hub starts again with the defaults")
	return true
end
function Kit.export(hub)
	local raw = current(hub)
	if not raw then
		hub.say("Export Config", "Couldn't read your settings on this executor", true)
		return nil
	end
	-- A webhook link is private: whoever has it can post in your Discord.
	local ok, data = pcall(HttpService.JSONDecode, HttpService, raw)
	if ok and type(data) == "table" then
		local found = false
		for key, value in pairs(data) do
			if type(value) == "string" and string.find(value, "/api/webhooks/", 1, true) then
				data[key] = nil
				found = true
			end
		end
		if found then
			raw = HttpService:JSONEncode(data)
		end
	end
	local code = "ZINOOS-" .. hub.game .. ":" .. raw
	if typeof(setclipboard) == "function" and pcall(setclipboard, code) then
		hub.say("Config copied", "Send the code to a friend or paste it on your other account")
	else
		hub.say("Export Config", "Your executor can't copy to the clipboard", true)
	end
	return code
end
function Kit.import(hub, text)
	text = string.match(tostring(text or ""), "^%s*(.-)%s*$") or ""
	local tag = "ZINOOS-" .. hub.game .. ":"
	if text == "" then
		hub.say("Import Config", "Paste a config code first", true)
		return false
	end
	if string.sub(text, 1, #tag) ~= tag then
		hub.say("Import Config", string.match(text, "^ZINOOS%-") and "That code is for a different game" or "That isn't a Zinoos config code", true)
		return false
	end
	local raw = string.sub(text, #tag + 1)
	if not isConfig(raw) then
		hub.say("Import Config", "That code is broken. Copy it again", true)
		return false
	end
	if not apply(hub, raw) then
		hub.say("Import Config", "Your executor can't save files", true)
		return false
	end
	stopAutoLoad(hub)
	hub.say("Config imported", "The hub starts again with the new settings")
	return true
end

-- The loading screen can be turned off for every hub at once.
local LOOK_PATH = "ZinoosHub/kit.json"
function Kit.look()
	if not Kit.lookData then
		local saved = readJson(LOOK_PATH)
		Kit.lookData = { loading = not saved or saved.loading ~= false, seen = saved ~= nil and saved.seen == true }
	end
	return Kit.lookData
end
function Kit.saveLook()
	writeJson(LOOK_PATH, Kit.look())
end

local function setUp(hub)
	local mine = Kit.prefs(hub.game)
	if mine.path ~= hub.path then
		mine.path = hub.path
		Kit.savePrefs(hub.game)
	end
	-- Deleting and resetting ask for a second press.
	local armed = {}
	return mine, function(key, title, text)
		if hub.ask then
			local answer = nil
			hub.ask(title, text, function()
				answer = true
			end)
			local started = os.clock()
			while answer == nil and os.clock() - started < 60 do
				task.wait(0.1)
			end
			return answer == true
		end
		if armed[key] and os.clock() - armed[key] < 5 then
			armed[key] = nil
			return true
		end
		armed[key] = os.clock()
		hub.say(title, text)
		return false
	end
end

local NONE = "None"
-- The Config tab in the hubs that use WindUI.
-- hub.section(title, icon) makes a box in that tab.
function Kit.page(hub)
	elevate()
	local mine, sure = setUp(hub)
	local typed = mine.selected
	local picker, busy
	local function add(box, kind, spec)
		if type(box) ~= "table" or type(box[kind]) ~= "function" then
			return nil
		end
		local ok, element = pcall(box[kind], box, spec)
		if not ok then
			warn("[Zinoos hub] Config page: " .. tostring(element))
		end
		return ok and element or nil
	end
	local function refresh()
		elevate()
		local names = Kit.names(hub.game)
		if mine.selected ~= "" and not table.find(names, mine.selected) then
			mine.selected = ""
		end
		if picker then
			busy = true
			pcall(picker.Refresh, picker, #names > 0 and names or { NONE })
			pcall(picker.Select, picker, mine.selected ~= "" and mine.selected or #names == 0 and NONE or nil)
			busy = false
		end
		return names
	end
	local function run(work)
		return function()
			task.spawn(function()
				elevate()
				work()
			end)
		end
	end

	local box = hub.section("Your configs", "folder")
	local names = Kit.names(hub.game)
	if mine.selected ~= "" and not table.find(names, mine.selected) then
		mine.selected = ""
		typed = ""
	end
	picker = add(box, "Dropdown", {
		Title = "Select Config",
		Desc = "Pick a saved config to load or delete.",
		Values = #names > 0 and names or { NONE },
		Value = mine.selected ~= "" and mine.selected or #names == 0 and NONE or nil,
		Callback = function(value)
			if type(value) == "table" then
				value = value.Title or value.Name
			end
			if busy or type(value) ~= "string" or value == NONE or value == mine.selected then
				return
			end
			mine.selected = value
			typed = value
			Kit.savePrefs(hub.game)
		end,
	})
	add(box, "Input", {
		Title = "Config Name",
		Desc = "The name Save Config uses.",
		Placeholder = "Type a name",
		Value = typed,
		Callback = function(value)
			if type(value) == "string" then
				typed = Kit.cleanName(value)
			end
		end,
	})
	add(box, "Toggle", {
		Title = "Auto Save",
		Desc = "Keeps your settings whenever you change something.",
		Value = mine.autoSave,
		Callback = function(value)
			if mine.autoSave == (value == true) then
				return
			end
			mine.autoSave = value == true
			Kit.savePrefs(hub.game)
			if mine.autoSave then
				pcall(hub.save)
			end
		end,
	})
	add(box, "Toggle", {
		Title = "Auto Load",
		Desc = "Starts with the config picked above every time, instead of your last settings.",
		Value = mine.autoLoad,
		Callback = function(value)
			if mine.autoLoad == (value == true) then
				return
			end
			mine.autoLoad = value == true
			Kit.savePrefs(hub.game)
			if mine.autoLoad and mine.selected == "" then
				hub.say("Auto Load", "Save or pick a config first, then it loads that one")
			end
		end,
	})
	add(box, "Button", { Title = "Save Config", Desc = "Saves your settings under this name.", Icon = "save", Callback = run(function()
		if Kit.saveAs(hub, typed) then
			refresh()
		end
	end) })
	add(box, "Button", { Title = "Load Config", Desc = "Uses the picked config. The hub starts again.", Icon = "folder-open", Callback = run(function()
		Kit.load(hub, mine.selected)
	end) })
	add(box, "Button", { Title = "Delete Config", Desc = "Removes the picked config.", Icon = "trash-2", Callback = run(function()
		if mine.selected == "" then
			hub.say("Delete Config", "Pick a saved config first", true)
		elseif sure("delete" .. mine.selected, "Delete " .. mine.selected .. "?", hub.ask and "This config is removed for good." or "Press it again to delete it") and Kit.delete(hub, mine.selected) then
			typed = ""
			refresh()
		end
	end) })
	add(box, "Button", { Title = "Refresh Configs", Desc = "Updates the list, for example after saving on another account.", Icon = "refresh-cw", Callback = run(function()
		hub.say("Configs", #refresh() .. " saved")
	end) })
	add(box, "Button", { Title = "Reset Settings", Desc = "Sets every setting back to default. Your saved configs stay.", Icon = "rotate-ccw", Callback = run(function()
		if sure("reset", "Reset every setting?", hub.ask and "Every setting goes back to default and the hub starts again. Your saved configs stay." or "Press it again to reset") then
			Kit.reset(hub)
		end
	end) })

	local share = hub.section("Share config", "share-2")
	local code = ""
	add(share, "Input", {
		Title = "Config Code",
		Desc = "Paste a code here, then press Import Config.",
		Placeholder = "Paste a config code",
		Callback = function(value)
			if type(value) == "string" then
				code = value
			end
		end,
	})
	add(share, "Button", { Title = "Export Config", Desc = "Copies a code of your settings.", Icon = "copy", Callback = run(function()
		Kit.export(hub)
	end) })
	add(share, "Button", { Title = "Import Config", Desc = "Uses the pasted code. The hub starts again.", Icon = "clipboard-paste", Callback = run(function()
		Kit.import(hub, code)
	end) })

	local look = hub.section("Loading screen", "sparkles")
	add(look, "Toggle", {
		Title = "Show Loading Screen",
		Desc = "For every Zinoos hub on this device.",
		Value = Kit.look().loading,
		Callback = function(value)
			if Kit.look().loading ~= (value == true) then
				Kit.look().loading = value == true
				Kit.saveLook()
			end
		end,
	})
end

-- The same page for the older hubs with their own menu.
-- hub.button(text, order, filled, callback) and hub.field(placeholder, order, height)
function Kit.oldPage(hub)
	elevate()
	local mine, sure = setUp(hub)
	local picker, name, saves, loads, screen
	local function show()
		local names = Kit.names(hub.game)
		if mine.selected ~= "" and not table.find(names, mine.selected) then
			mine.selected = ""
		end
		picker.Text = mine.selected ~= "" and "Config: " .. mine.selected .. "  (tap for the next one)" or #names > 0 and "Select Config  (tap to pick)" or NONE
		saves.Text = "Auto Save: " .. (mine.autoSave and "On" or "Off")
		loads.Text = "Auto Load: " .. (mine.autoLoad and "On" or "Off")
		screen.Text = "Loading Screen: " .. (Kit.look().loading and "On" or "Off")
		return names
	end
	picker = hub.button("Select Config", 4, false, function()
		local names = Kit.names(hub.game)
		if #names == 0 then
			hub.say("Select Config", "Type a name and press Save Config first")
			return
		end
		mine.selected = names[(table.find(names, mine.selected) or 0) % #names + 1]
		name.Text = mine.selected
		Kit.savePrefs(hub.game)
		show()
	end)
	name = hub.field("Config name", 5, 30)
	name.Text = mine.selected
	hub.button("Save Config", 6, true, function()
		Kit.saveAs(hub, name.Text)
		show()
	end)
	hub.button("Load Config", 7, true, function()
		Kit.load(hub, mine.selected)
	end)
	hub.button("Delete Config", 8, false, function()
		if mine.selected == "" then
			hub.say("Delete Config", "Pick a saved config first", true)
		elseif sure("delete" .. mine.selected, "Delete " .. mine.selected .. "?", hub.ask and "This config is removed for good." or "Press it again to delete it") and Kit.delete(hub, mine.selected) then
			name.Text = ""
			show()
		end
	end)
	saves = hub.button("Auto Save", 9, false, function()
		mine.autoSave = not mine.autoSave
		Kit.savePrefs(hub.game)
		if mine.autoSave then
			pcall(hub.save)
		end
		show()
	end)
	loads = hub.button("Auto Load", 10, false, function()
		mine.autoLoad = not mine.autoLoad
		Kit.savePrefs(hub.game)
		show()
		if mine.autoLoad then
			hub.say("Auto Load", mine.selected ~= "" and "Starts with " .. mine.selected .. " every time" or "Save or pick a config first, then it loads that one")
		end
	end)
	hub.button("Refresh Configs", 11, false, function()
		hub.say("Configs", #show() .. " saved")
	end)
	hub.button("Reset Settings", 12, false, function()
		if sure("reset", "Reset every setting?", hub.ask and "Every setting goes back to default and the hub starts again. Your saved configs stay." or "Press it again to reset") then
			Kit.reset(hub)
		end
	end)
	hub.button("Export Config", 13, false, function()
		Kit.export(hub)
	end)
	local code = hub.field("Paste a config code here", 14, 46)
	hub.button("Import Config", 15, true, function()
		if Kit.import(hub, code.Text) then
			code.Text = ""
		end
	end)
	screen = hub.button("Loading Screen", 16, false, function()
		Kit.look().loading = not Kit.look().loading
		Kit.saveLook()
		show()
	end)
	show()
end

-- Loading screen --------------------------------------------------------------
local function make(class, props, parent)
	local item = Instance.new(class)
	for key, value in pairs(props) do
		item[key] = value
	end
	item.Parent = parent
	return item
end

-- Streamer Mode in this game's settings hides the name here as well.
local function nameHidden(name)
	local uid = tostring(LocalPlayer.UserId)
	for _, path in ipairs({
		Kit.prefs(name).path or "",
		"Rayfield/Configurations/ZinoosHub/" .. name .. "_" .. uid .. ".rfld",
		"ZinoosHub/" .. name .. "_" .. uid .. ".json",
	}) do
		local saved = path ~= "" and readJson(path)
		if saved then
			return saved.StreamerMode == true
		end
	end
	return false
end

local silent = { step = function() end, done = function() end, fail = function() end }
-- Returns { step(text, percent), done(), fail(text) }.
function Kit.loading(title, name)
	elevate()
	local recording = readJson("ZinoosHub/recording.json")
	if not Kit.look().loading or (recording and recording.startHidden == true) then
		return silent
	end
	local okParent, parent = pcall(function()
		return typeof(gethui) == "function" and gethui() or game:GetService("CoreGui")
	end)
	if not okParent or typeof(parent) ~= "Instance" then
		return silent
	end
	local old = parent:FindFirstChild("ZinoosLoading")
	if old then
		old:Destroy()
	end
	local hidden = nameHidden(name)
	local back = Kit.look().seen
	if not back then
		Kit.look().seen = true
		Kit.saveLook()
	end
	local INK, SOFT, PURPLE, LILAC = Color3.fromHex("#F5F7FB"), Color3.fromHex("#9BA8BA"), Color3.fromHex("#8268FF"), Color3.fromHex("#C084FC")

	local gui = Instance.new("ScreenGui")
	gui.Name = "ZinoosLoading"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 900000
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local shade = make("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0 }, gui)
	local camera = Workspace.CurrentCamera
	local view = camera and camera.ViewportSize or Vector2.new(1280, 720)
	local fit = math.clamp(math.min(view.X / 640, view.Y / 330), 0.6, 1.25)
	local card = make("CanvasGroup", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(470, 168), BackgroundColor3 = Color3.fromHex("#0d0b14"), BorderSizePixel = 0, GroupTransparency = 1 }, gui)
	make("UICorner", { CornerRadius = UDim.new(0, 18) }, card)
	local scale = make("UIScale", { Scale = fit * 0.92 }, card)

	local side = make("Frame", { Size = UDim2.new(0, 158, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, card)
	make("UIGradient", { Rotation = 60, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromHex("#9B7BFF")), ColorSequenceKeypoint.new(0.55, Color3.fromHex("#5b3fd6")), ColorSequenceKeypoint.new(1, Color3.fromHex("#1c1733")) }) }, side)
	local ring = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(108, 108), BackgroundColor3 = Color3.fromHex("#15111f"), BorderSizePixel = 0 }, side)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, ring)
	local glow = make("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 3, Transparency = 0.15 }, ring)
	make("TextLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = Enum.Font.GothamBlack, Text = "Z", TextSize = 60, TextColor3 = LILAC }, ring)
	if not hidden then
		local face = make("ImageLabel", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(LocalPlayer.UserId) .. "&w=150&h=150", ZIndex = 2 }, ring)
		make("UICorner", { CornerRadius = UDim.new(1, 0) }, face)
	end

	local function text(y, height, size, color, font, words)
		return make("TextLabel", { Position = UDim2.fromOffset(180, y), Size = UDim2.new(1, -202, 0, height), BackgroundTransparency = 1, Font = font, TextSize = size, TextColor3 = color, Text = words, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, card)
	end
	local brand = text(18, 16, 13, Color3.new(1, 1, 1), Enum.Font.GothamBlack, "ZINOOS HUB")
	make("UIGradient", { Color = ColorSequence.new(PURPLE, LILAC) }, brand)
	text(44, 16, 13, SOFT, Enum.Font.GothamMedium, back and "Welcome back," or "Welcome,")
	text(60, 28, 23, INK, Enum.Font.GothamBold, hidden and "Player" or LocalPlayer.DisplayName)
	text(90, 16, 12, Color3.fromHex("#b4a7ff"), Enum.Font.GothamMedium, title)
	local status = text(120, 14, 12, SOFT, Enum.Font.GothamMedium, "Getting ready")
	status.Size = UDim2.new(1, -250, 0, 14)
	local number = text(120, 14, 12, INK, Enum.Font.GothamBold, "0%")
	number.TextXAlignment = Enum.TextXAlignment.Right
	local track = make("Frame", { Position = UDim2.fromOffset(180, 140), Size = UDim2.new(1, -202, 0, 6), BackgroundColor3 = Color3.fromHex("#241d3a"), BorderSizePixel = 0 }, card)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, track)
	local bar = make("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0 }, track)
	make("UICorner", { CornerRadius = UDim.new(1, 0) }, bar)
	local shine = make("UIGradient", { Color = ColorSequence.new(PURPLE, LILAC) }, bar)
	gui.Parent = parent

	TweenService:Create(shade, TweenInfo.new(0.3), { BackgroundTransparency = 0.5 }):Play()
	TweenService:Create(card, TweenInfo.new(0.3), { GroupTransparency = 0 }):Play()
	TweenService:Create(scale, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = fit }):Play()

	local started, goal, shown, ended = os.clock(), 8, 0, false
	local function close(after)
		if ended then
			return
		end
		ended = true
		task.delay(after, function()
			elevate()
			TweenService:Create(shade, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
			TweenService:Create(card, TweenInfo.new(0.3), { GroupTransparency = 1 }):Play()
			TweenService:Create(scale, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = fit * 0.94 }):Play()
			task.wait(0.4)
			gui:Destroy()
		end)
	end
	task.spawn(function()
		elevate()
		while gui.Parent do
			local step = task.wait()
			-- Never jumps, and creeps on a little while it waits.
			goal = goal < 94 and goal + step * 1.5 or goal
			shown += (goal - shown) * math.min(1, step * 7)
			local full = goal >= 100 and shown > 99.4
			bar.Size = UDim2.fromScale(math.clamp(full and 1 or shown / 100, 0, 1), 1)
			number.Text = math.floor(full and 100 or shown) .. "%"
			glow.Transparency = 0.25 + math.sin(os.clock() * 4) * 0.2
			if full then
				close(0.35)
			elseif os.clock() - started > 45 then
				-- The hub is still starting: get out of the way.
				close(0)
			end
		end
	end)
	return {
		step = function(words, percent)
			elevate()
			if not ended then
				status.Text = words
				goal = math.max(goal, math.min(percent, 94))
			end
		end,
		done = function()
			elevate()
			if not ended then
				status.Text = "Ready"
				goal = 100
			end
		end,
		fail = function(words)
			elevate()
			if not ended then
				status.Text = words
				status.TextColor3 = Color3.fromHex("#ff8a8a")
				status.Size = UDim2.new(1, -202, 0, 14)
				number.Text = ""
				number.Visible = false
				shine.Color = ColorSequence.new(Color3.fromHex("#ff6b6b"), Color3.fromHex("#ff9d9d"))
				close(5)
			end
		end,
	}
end

return Kit
