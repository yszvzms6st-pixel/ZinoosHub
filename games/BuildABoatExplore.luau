-- Zinoos hub for Build a Boat to Explore.
-- Same WindUI window as the other Zinoos games. Auto Sail launches your boat,
-- steers it down the river around the banks and rocks, takes it home when the
-- trip is over and goes again. It also claims the free rewards, opens your
-- deliveries and can park you at the AFK dock. Never spends Robux.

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

if game.GameId ~= 10779620809 then
	warn("[Zinoos hub] This only runs in Build a Boat to Explore")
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
if typeof(genv.ZinoosBoatStop) == "function" then
	pcall(genv.ZinoosBoatStop)
	elevate()
end
genv.ZinoosBoatGen = (typeof(genv.ZinoosBoatGen) == "number" and genv.ZinoosBoatGen or 0) + 1
local token = genv.ZinoosBoatGen
local function running()
	return genv.ZinoosBoatGen == token
end

local STATE = {
	_gen = token,
	autoSail = true,
	autoTurbo = true,
	rideCurrent = false,
	autoClaim = true,
	autoCrates = true,
	autoUpgrade = false,
	autoAfkDock = false,
	walkSpeed = false,
	speed = 32,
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
genv.ZinoosBoatState = STATE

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
	if genv.ZinoosBoatGen == token then
		genv.ZinoosBoatGen = token + 1
	end
	STATE._unloaded = true
	STATE.walkSpeed = false
	STATE.noPausePopup = false
	STATE.autoSail = false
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
genv.ZinoosBoatStop = shutdownHub
local function unloadHub()
	shutdownHub()
end

local CONFIG_PATH = "Rayfield/Configurations/ZinoosHub/BuildABoatExplore_" .. tostring(LocalPlayer.UserId) .. ".rfld"

local FLAG_KEYS = {
	AutoSail = "autoSail",
	AutoTurbo = "autoTurbo",
	RideCurrent = "rideCurrent",
	AutoClaim = "autoClaim",
	AutoCrates = "autoCrates",
	AutoUpgrade = "autoUpgrade",
	AutoAfkDock = "autoAfkDock",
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

local SPEED_OPTIONS = { "16", "24", "32", "50", "75", "100" }
local KEY_OPTIONS = { "RightControl", "RightShift", "LeftAlt", "Insert", "End", "Home" }
local CHOICES = {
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
	if type(saved.Speed) == "number" then
		STATE.speed = math.clamp(saved.Speed, 16, 100)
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
	local payload = { Speed = STATE.speed }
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

local stats = { claimed = 0 }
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

local function coins()
	return tonumber(attr("Coins")) or 0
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

-- Game modules. The client's own controllers run the boat, so the hub drives
-- them the way a player does: the HUD's Launch / Return buttons and the keys.
local Shared = ReplicatedStorage:WaitForChild("Shared")
local function gameModule(parent, name)
	local ok, result = pcall(function()
		return require(parent:WaitForChild(name, 20))
	end)
	elevate()
	return ok and result or nil
end
local Config = gameModule(Shared, "Config")
local Net = gameModule(Shared, "Net")
local Controllers = LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("Client"):WaitForChild("Controllers")
local Hud = gameModule(Controllers, "HudController")
local Flight = gameModule(Controllers, "FlightController")
elevate()

local function invoke(remoteName, ...)
	if not running() or not Net then
		return false, "stopped"
	end
	local packed = table.pack(...)
	local ok, a, b = pcall(function()
		local remote = Net.Function(remoteName)
		return remote:InvokeServer(table.unpack(packed, 1, packed.n))
	end)
	elevate()
	if not ok then
		return false, a
	end
	return a, b
end

local function myBase()
	local bases = Workspace:FindFirstChild("Bases")
	local index = attr("Base")
	return bases and type(index) == "number" and bases:FindFirstChild("Base" .. index) or nil
end

local function boat()
	if not Flight or type(Flight.Boat) ~= "function" then
		return nil
	end
	local ok, value = pcall(Flight.Boat)
	return ok and type(value) == "table" and value or nil
end

local function resultShown()
	if not Flight or type(Flight.ResultShown) ~= "function" then
		return false
	end
	local ok, value = pcall(Flight.ResultShown)
	return ok and value == true
end

local function hudAction(name)
	if Hud and Hud.Action then
		pcall(function()
			Hud.Action:Fire(name)
		end)
	end
end

local function hasCaptainSeat()
	local base = myBase()
	local build = base and base:FindFirstChild("Build")
	for _, item in ipairs(build and build:GetChildren() or {}) do
		if string.find(item.Name, "Seat", 1, true) then
			return true
		end
	end
	return false
end

-- Keys go in through VirtualInputManager, the same as a player pressing them.
local VirtualInput = game:GetService("VirtualInputManager")
local heldKeys = {}
local function holdKey(keyCode, down)
	down = down == true
	if heldKeys[keyCode] == down then
		return
	end
	heldKeys[keyCode] = down
	pcall(function()
		VirtualInput:SendKeyEvent(down, keyCode, false, game)
	end)
end
local function releaseKeys()
	for keyCode, down in pairs(heldKeys) do
		if down then
			pcall(function()
				VirtualInput:SendKeyEvent(false, keyCode, false, game)
			end)
		end
	end
	table.clear(heldKeys)
end
hubCleanup(releaseKeys)

-- Autopilot. The river runs north (-Z) and winds left and right; land, rocks
-- and bridges stick out of it. Every few frames it looks down at a row of
-- points ahead of the boat and keeps the stretches that are open water. It
-- steers for the middle of the stretch the boat is heading into.
local sail = {
	trips = 0,
	coinsEarned = 0,
	bestTrip = 0,
	lastText = "",
	targetX = nil,
	stuckSince = nil,
	backUntil = 0,
	phase = "idle",
	phaseAt = 0,
	tripStartCoins = nil,
}
STATE.sail = sail
local waterParams = RaycastParams.new()
waterParams.IgnoreWater = false
waterParams.FilterType = Enum.RaycastFilterType.Exclude

local function isWater(x, z)
	local hit = Workspace:Raycast(Vector3.new(x, 220, z), Vector3.new(0, -440, 0), waterParams)
	return hit ~= nil and hit.Instance == Workspace.Terrain and hit.Material == Enum.Material.Water
end

local function waterRuns(z, centerX, half, step)
	local runs = {}
	local start = nil
	for x = centerX - half, centerX + half, step do
		if isWater(x, z) then
			start = start or x
		elseif start then
			runs[#runs + 1] = { start, x - step }
			start = nil
		end
	end
	if start then
		runs[#runs + 1] = { start, centerX + half }
	end
	return runs
end

local function wrapAngle(angle)
	return (angle + math.pi) % (2 * math.pi) - math.pi
end

-- Open water wide enough for the boat (its middle and both sides).
local function wideWater(x, z, sideX, sideZ)
	return isWater(x, z) and isWater(x + sideX * 5, z + sideZ * 5) and isWater(x - sideX * 5, z - sideZ * 5)
end

-- The straight line from one point to another is open water the whole way,
-- checked every 10 studs and as wide as the boat.
local function pathClear(x1, z1, x2, z2)
	local dx, dz = x2 - x1, z2 - z1
	local length = math.sqrt(dx * dx + dz * dz)
	if length < 1 then
		return true
	end
	local sideX, sideZ = -dz / length, dx / length
	local steps = math.max(2, math.floor(length / 10))
	for step = 1, steps do
		local f = step / steps
		if not wideWater(x1 + dx * f, z1 + dz * f, sideX, sideZ) then
			return false
		end
	end
	return true
end

-- How far the boat could go in a direction before reaching land.
local function clearDistance(x, z, dirX, dirZ, maxDist)
	local sideX, sideZ = -dirZ, dirX
	local d = 6
	while d <= maxDist do
		if not wideWater(x + dirX * d, z + dirZ * d, sideX, sideZ) then
			return d - 6
		end
		d += 6
	end
	return maxDist
end

-- Water still carries on past a point (a bay that ends just after it is a
-- trap): some open water near the same line further north.
local function waterContinues(x, z, farther)
	for dx = -40, 40, 10 do
		if isWater(x + dx, z - farther) then
			return true
		end
	end
	return false
end

-- Places the boat got stuck this session: routes past them score worse.
sail.traps = {}
local function nearTrap(x1, z1, x2, z2)
	for _, trap in ipairs(sail.traps) do
		for f = 0, 1, 0.25 do
			local px, pz = x1 + (x2 - x1) * f, z1 + (z2 - z1) * f
			if (px - trap.X) ^ 2 + (pz - trap.Z) ^ 2 < 30 * 30 then
				return true
			end
		end
	end
	return false
end

-- After backing off a bank: the direction with the most open water, leaning
-- towards going on down the river.
local function escapeHeading(pos)
	local best, bestScore = 0, -1
	for i = -18, 18 do
		local h = i * 0.175
		local clear = clearDistance(pos.X, pos.Z, -math.sin(h), -math.cos(h), 150)
		local score = clear * (0.55 + 0.45 * math.cos(h))
		if score > bestScore then
			best, bestScore = h, score
		end
	end
	return best, bestScore
end

-- Route planner: a map of the river ahead in 8-stud cells (water or land,
-- remembered for the whole session since the river never changes), then the
-- cheapest route north that keeps well away from the banks. Auto Sail follows
-- that route instead of reacting to what is right in front of the boat.
local CELL = 8
local PLAN_HALF = 26 -- cells either side of the boat
local PLAN_AHEAD = 52 -- cells ahead (about 400 studs)
local planner = { cache = {}, path = nil, at = 0, casts = 0 }
sail.planner = planner

local function cellWater(cx, cz, budget)
	local col = planner.cache[cx]
	if not col then
		col = {}
		planner.cache[cx] = col
	end
	local v = col[cz]
	if v ~= nil then
		return v
	end
	if planner.casts >= budget then
		return 2
	end
	planner.casts += 1
	local hit = Workspace:Raycast(Vector3.new(cx * CELL, 220, cz * CELL), Vector3.new(0, -440, 0), waterParams)
	if not hit then
		return 2 -- not loaded yet: try again next plan
	end
	v = (hit.Instance == Workspace.Terrain and hit.Material == Enum.Material.Water) and 1 or 0
	col[cz] = v
	return v
end

local function planRoute(pos)
	local bx, bz = math.floor(pos.X / CELL + 0.5), math.floor(pos.Z / CELL + 0.5)
	local W, H = PLAN_HALF * 2 + 1, PLAN_AHEAD + 4
	local x0, z0 = bx - PLAN_HALF, bz - PLAN_AHEAD
	local N = W * H
	planner.casts = 0
	-- 0 land, 1 water, 2 unknown. Rows nearest the boat are read first, so a
	-- raycast budget only ever leaves the far end unknown.
	local grid = table.create(N, 2)
	for j = H - 1, 0, -1 do
		local cz = z0 + j
		for i = 0, W - 1 do
			grid[j * W + i + 1] = cellWater(x0 + i, cz, 900)
		end
	end
	-- Distance to the nearest land, in cells (capped at 4).
	local dist = table.create(N, 4)
	local queue, head = {}, 1
	for n = 1, N do
		if grid[n] == 0 then
			dist[n] = 0
			queue[#queue + 1] = n
		end
	end
	while head <= #queue do
		local n = queue[head]
		head += 1
		local d = dist[n] + 1
		if d < 4 then
			local i, j = (n - 1) % W, (n - 1) // W
			for dj = -1, 1 do
				for di = -1, 1 do
					local ni, nj = i + di, j + dj
					if ni >= 0 and ni < W and nj >= 0 and nj < H then
						local m = nj * W + ni + 1
						if dist[m] > d then
							dist[m] = d
							queue[#queue + 1] = m
						end
					end
				end
			end
		end
	end
	local function enterCost(n)
		if grid[n] == 0 then
			return nil
		end
		local d = dist[n]
		local pen = d <= 1 and 14 or d == 2 and 4 or d == 3 and 1 or 0
		if grid[n] == 2 then
			pen += 1
		end
		return 1 + pen
	end
	-- A* from the boat's cell to any cell of the top row.
	local si, sj = bx - x0, bz - z0
	local start = sj * W + si + 1
	local g = { [start] = 0 }
	local from = {}
	local heap = { { start, sj } }
	local closed = {}
	local goal, bestNode, bestJ = nil, start, sj
	local pops = 0
	while #heap > 0 and pops < 6000 do
		-- pop the smallest f
		local top = heap[1]
		local last = table.remove(heap)
		if #heap > 0 then
			heap[1] = last
			local k = 1
			while true do
				local l, r, m = k * 2, k * 2 + 1, k
				if l <= #heap and heap[l][2] < heap[m][2] then
					m = l
				end
				if r <= #heap and heap[r][2] < heap[m][2] then
					m = r
				end
				if m == k then
					break
				end
				heap[k], heap[m] = heap[m], heap[k]
				k = m
			end
		end
		local n = top[1]
		if not closed[n] then
			closed[n] = true
			pops += 1
			local i, j = (n - 1) % W, (n - 1) // W
			if j < bestJ then
				bestNode, bestJ = n, j
			end
			if j == 0 then
				goal = n
				break
			end
			for dj = -1, 1 do
				for di = -1, 1 do
					if di ~= 0 or dj ~= 0 then
						local ni, nj = i + di, j + dj
						if ni >= 0 and ni < W and nj >= 0 and nj < H then
							local m = nj * W + ni + 1
							local c = not closed[m] and enterCost(m)
							if c then
								local step = (di ~= 0 and dj ~= 0) and 1.414 or 1
								local cost = g[n] + c * step
								if not g[m] or cost < g[m] then
									g[m] = cost
									from[m] = n
									heap[#heap + 1] = { m, cost + nj }
									local k = #heap
									while k > 1 do
										local parent = k // 2
										if heap[parent][2] <= heap[k][2] then
											break
										end
										heap[parent], heap[k] = heap[k], heap[parent]
										k = parent
									end
								end
							end
						end
					end
				end
			end
		end
	end
	local node = goal or bestNode
	local path = {}
	while node do
		local i, j = (node - 1) % W, (node - 1) // W
		table.insert(path, 1, Vector3.new((x0 + i) * CELL, 0, (z0 + j) * CELL))
		node = from[node]
	end
	planner.grid, planner.dist, planner.W, planner.H, planner.x0, planner.z0 = grid, dist, W, H, x0, z0
	planner.reached = goal ~= nil
	return path
end

-- Open water with room for the boat (two cells from any bank) on the map
-- the last plan made.
local function roomyCell(x, z)
	local W = planner.W
	if not W then
		return true
	end
	local i, j = math.floor(x / CELL + 0.5) - planner.x0, math.floor(z / CELL + 0.5) - planner.z0
	if i < 0 or i >= W or j < 0 or j >= planner.H then
		return true
	end
	return planner.dist[j * W + i + 1] >= 2
end

-- Follow the route: aim at a point some way along it, as far as the boat
-- can see over open water, so it sails smooth lines instead of zig-zags.
local function pursuitPoint(pos, path, look)
	local closest, closestD = 1, math.huge
	for k, p in ipairs(path) do
		local d = (p.X - pos.X) ^ 2 + (p.Z - pos.Z) ^ 2
		if d < closestD then
			closest, closestD = k, d
		end
	end
	local target = path[#path]
	local walked = 0
	for k = closest, #path - 1 do
		walked += (path[k + 1] - path[k]).Magnitude
		if walked >= look then
			target = path[k + 1]
			break
		end
	end
	-- Pull the aim point back along the route until the straight line to it
	-- stays clear of the banks.
	local index = table.find(path, target) or #path
	while index > closest + 1 do
		local p = path[index]
		local clear = true
		local dx, dz = p.X - pos.X, p.Z - pos.Z
		local steps = math.max(2, math.floor(math.sqrt(dx * dx + dz * dz) / 4))
		for step = 1, steps do
			local f = step / steps
			if not roomyCell(pos.X + dx * f, pos.Z + dz * f) then
				clear = false
				break
			end
		end
		if clear then
			return p
		end
		index -= 1
	end
	return path[math.min(#path, closest + 1)]
end

local lastScan = 0
local function steer(current)
	local state = current.state
	local pos = state.pos
	local heading = tonumber(state.heading) or 0
	local speed = tonumber(state.speed) or 0
	if typeof(pos) ~= "Vector3" then
		return
	end
	local filter = { Workspace:FindFirstChild("Flights") }
	if LocalPlayer.Character then
		filter[#filter + 1] = LocalPlayer.Character
	end
	-- Fuel cans float and respawn: never map them as land.
	if Workspace:FindFirstChild("FuelCans") then
		filter[#filter + 1] = Workspace.FuelCans
	end
	waterParams.FilterDescendantsInstances = filter

	-- Facing heading h, the boat moves along (-sin h, 0, -cos h).
	local ahead = math.clamp(math.abs(speed) * 1.5, 40, 220)
	-- Leaving your base: drive straight down the middle of the runway and off
	-- the launch ramp before looking for open water.
	local base = myBase()
	local runway = base and base:FindFirstChild("Runway")
	local onRunway = state.onWater ~= true and runway and runway:IsA("BasePart")
		and (Vector3.new(pos.X, 0, pos.Z) - Vector3.new(runway.Position.X, 0, runway.Position.Z)).Magnitude < 260
	if onRunway then
		sail.targetX = runway.Position.X
		sail.path = nil
		lastScan = os.clock()
	elseif os.clock() - lastScan > 0.12 then
		lastScan = os.clock()
		if os.clock() - planner.at > 0.3 then
			planner.at = os.clock()
			local started = os.clock()
			local ok, path = pcall(planRoute, pos)
			planner.ms = (os.clock() - started) * 1000
			planner.err = not ok and tostring(path) or nil
			sail.path = ok and #path >= 2 and path or nil
		end
		local headX = pos.X - math.sin(heading) * ahead
		local aheadZ = pos.Z - ahead
		local runs = waterRuns(aheadZ, pos.X, 520, 16)
		-- Cheapest first: each run's base score, then the (slower) water checks
		-- only for runs that could still win.
		local options = {}
		for _, run in ipairs(runs) do
			local width = run[2] - run[1]
			if width >= 24 then
				-- Aim where the boat already points, kept a safe gap from the
				-- banks, so it holds a straight line through wide water.
				local margin = math.min(width * 0.35, 60)
				local aimX = math.clamp(headX, run[1] + margin, run[2] - margin)
				options[#options + 1] = { x = aimX, score = math.abs(aimX - headX) - width * 0.05 }
			end
		end
		table.sort(options, function(a, b)
			return a.score < b.score
		end)
		local best, bestScore = nil, math.huge
		for _, option in ipairs(options) do
			if option.score >= bestScore then
				break
			end
			local aimX, score = option.x, option.score
			-- The straight line there has to be open water too (islands,
			-- rocks, the tip of a spit, the corner of a bend), as wide as the
			-- boat.
			if not pathClear(pos.X, pos.Z, aimX, aheadZ) then
				score += 400
			end
			-- And the water has to carry on past it: a bay that ends just
			-- beyond is a dead end the boat can't turn out of.
			if score < bestScore and not waterContinues(aimX, aheadZ, 60) then
				score += 300
			elseif score < bestScore and not waterContinues(aimX, aheadZ, 120) then
				score += 120
			end
			if score < bestScore and #sail.traps > 0 and nearTrap(pos.X, pos.Z, aimX, aheadZ) then
				score += 250
			end
			if score < bestScore then
				best, bestScore = aimX, score
			end
		end
		if best then
			sail.targetX = best
		end
		-- Fuel cans float on the river, each worth half a starter tank. Steer
		-- through one when it's close ahead and the way there is open water.
		local capacity = type(current.stats) == "table" and tonumber(current.stats.gas) or 0
		local gasNow = tonumber(state.gas) or 0
		if sail.canPart and sail.canPart.LocalTransparencyModifier >= 1 then
			sail.cans = (sail.cans or 0) + 1
			noteActivity("Grabbed a fuel can on the river")
		end
		sail.canPart = nil
		local cans = Workspace:FindFirstChild("FuelCans")
		if cans and capacity > 0 and gasNow > 0 and gasNow < capacity - 1 then
			local nearest = nil
			for _, can in ipairs(cans:GetChildren()) do
				local part = can:IsA("Model") and can.PrimaryPart or nil
				if part and part.LocalTransparencyModifier < 1 then
					local dx, dz = part.Position.X - pos.X, pos.Z - part.Position.Z
					if dz > 12 and dz < 180 and math.abs(dx) < dz * 0.7 and (not nearest or dz < nearest) then
						local open = isWater(part.Position.X, part.Position.Z)
						for step = 1, 4 do
							local f = step / 5
							if open and not isWater(pos.X + dx * f, pos.Z - dz * f) then
								open = false
							end
						end
						if open then
							sail.canPart, nearest = part, dz
						end
					end
				end
			end
		end
	end
	local want = sail.targetX and -math.atan2(sail.targetX - pos.X, ahead) or 0
	if not onRunway and sail.path then
		local aim = pursuitPoint(pos, sail.path, math.clamp(math.abs(speed) * 0.6, 32, 96))
		local dx, dzNorth = aim.X - pos.X, pos.Z - aim.Z
		if dx * dx + dzNorth * dzNorth > 16 then
			want = -math.atan2(dx, dzNorth)
		end
		sail.aim = aim
	end
	local can = sail.canPart
	if can and can.Parent and can.LocalTransparencyModifier < 1 and pos.Z - can.Position.Z > 4 then
		-- Only when the way to it keeps clear of the banks too.
		local dx, dz = can.Position.X - pos.X, can.Position.Z - pos.Z
		local roomy = true
		for step = 1, 8 do
			if not roomyCell(pos.X + dx * step / 8, pos.Z + dz * step / 8) then
				roomy = false
				break
			end
		end
		if roomy then
			want = -math.atan2(dx, -dz)
		else
			sail.canPart = nil
		end
	end

	-- Stuck against a bank with fuel left: the boat barely moves for 2.5 s.
	-- Back straight off, then drive out towards the most open water.
	local now = os.clock()
	local gas = tonumber(state.gas) or 0
	local track = sail.track
	if not track or #track == 0 or now - track[#track].t >= 0.5 then
		track = track or {}
		track[#track + 1] = { t = now, x = pos.X, z = pos.Z }
		while #track > 7 do
			table.remove(track, 1)
		end
		sail.track = track
	end
	local escaping = now < (sail.backUntil or 0) or now < (sail.escapeUntil or 0)
	if not escaping and gas > 0 and state.onWater == true and #track >= 6 and now - (sail.launchAt or 0) > 4 then
		local first = track[1]
		local moved = math.sqrt((pos.X - first.x) ^ 2 + (pos.Z - first.z) ^ 2)
		if moved < 8 and now - first.t >= 2.5 then
			sail.backUntil = now + 1.6
			sail.escapeHeading = nil
			sail.track = {}
			sail.stuckTimes = sail.stuckTimes or {}
			table.insert(sail.stuckTimes, now)
			while #sail.stuckTimes > 0 and now - sail.stuckTimes[1] > 45 do
				table.remove(sail.stuckTimes, 1)
			end
			table.insert(sail.traps, Vector3.new(pos.X, 0, pos.Z))
			while #sail.traps > 40 do
				table.remove(sail.traps, 1)
			end
			sail.unstuck = (sail.unstuck or 0) + 1
			noteActivity("Boat got stuck at " .. shortNumber(math.floor(tonumber(state.best) or 0)) .. " studs, backing out")
		end
	end
	if now < (sail.backUntil or 0) then
		holdKey(Enum.KeyCode.LeftShift, false)
		holdKey(Enum.KeyCode.W, false)
		holdKey(Enum.KeyCode.A, false)
		holdKey(Enum.KeyCode.D, false)
		holdKey(Enum.KeyCode.S, true)
		return
	end
	if sail.backUntil and sail.backUntil > 0 and not sail.escapeHeading and now - sail.backUntil < 1 then
		sail.escapeHeading = escapeHeading(pos)
		sail.escapeUntil = now + 2.5
	end
	if now < (sail.escapeUntil or 0) and sail.escapeHeading and not sail.path then
		want = sail.escapeHeading
	end
	local err = wrapAngle(want - heading)
	holdKey(Enum.KeyCode.S, false)
	holdKey(Enum.KeyCode.W, true)
	-- Turbo burns nitro (only some engines have it): used on the straights.
	holdKey(Enum.KeyCode.LeftShift, STATE.autoTurbo == true and (tonumber(state.nitro) or 0) > 0 and math.abs(err) < 0.15)
	if err < -0.04 then
		holdKey(Enum.KeyCode.A, false)
		holdKey(Enum.KeyCode.D, true)
	elseif err > 0.04 then
		holdKey(Enum.KeyCode.D, false)
		holdKey(Enum.KeyCode.A, true)
	else
		holdKey(Enum.KeyCode.A, false)
		holdKey(Enum.KeyCode.D, false)
	end
end

local function setPhase(phase)
	if sail.phase ~= phase then
		sail.phase = phase
		sail.phaseAt = os.clock()
	end
end

local function phaseFor()
	return os.clock() - sail.phaseAt
end

function sail.countTrip()
	sail.trips += 1
	local best = sail.lastBest or 0
	sail.bestTrip = math.max(sail.bestTrip, best)
	noteActivity("Trip " .. sail.trips .. " done: " .. shortNumber(best) .. " studs")
end

-- One tick of Auto Sail: launch, steer, and when the trip is over take the
-- boat home and go again.
local function stepSail()
	if STATE.autoSail ~= true then
		if sail.phase ~= "idle" then
			releaseKeys()
			setPhase("idle")
		end
		return
	end
	if attr("Racing") then
		releaseKeys()
		sail.lastText = "Waiting: you're in a race"
		return
	end
	local current = boat()
	if current and current.over ~= true and type(current.state) == "table" then
		if sail.phase ~= "sailing" then
			setPhase("sailing")
			sail.tripStartCoins = sail.tripStartCoins or coins()
			sail.launchAt = os.clock()
			sail.dryAt, sail.dryStartBest, sail.samples = nil, nil, {}
			sail.progressAt, sail.progressBest, sail.stuckTimes, sail.track = nil, nil, {}, {}
			sail.launchTries = 0
			sail.backUntil, sail.escapeUntil, sail.escapeHeading = 0, 0, nil
		end
		local state = current.state
		local best = math.floor(tonumber(state.best) or 0)
		sail.lastBest = best
		-- Out of fuel: ride the current while it still carries the boat further.
		-- Once it stops getting anywhere, end the trip so the coins are paid.
		if (tonumber(state.gas) or 0) <= 0 then
			if not sail.drySince or best > sail.dryBest + 5 then
				sail.drySince, sail.dryBest = os.clock(), best
			end
			-- Coins come from distance, so compare: how fast the current is
			-- still carrying the boat, against how fast a fresh trip covers
			-- ground (launch time included). Go again when that pays more.
			local now = os.clock()
			if not sail.dryAt then
				sail.dryAt, sail.dryStartBest, sail.samples = now, best, {}
			end
			local samples = sail.samples
			if #samples == 0 or now - samples[#samples].t >= 1 then
				samples[#samples + 1] = { t = now, best = best }
				while #samples > 12 do
					table.remove(samples, 1)
				end
			end
			local freshRate = sail.dryStartBest / math.max(10, (sail.dryAt - (sail.launchAt or sail.dryAt)) + 12)
			local driftRate = #samples >= 2 and (samples[#samples].best - samples[1].best) / math.max(1, samples[#samples].t - samples[1].t) or 0
			sail.driftRate = driftRate
			local slowDrift = STATE.rideCurrent ~= true and now - sail.dryAt > 5 and #samples >= 4 and driftRate < freshRate
			if slowDrift or now - sail.drySince > 8 then
				releaseKeys()
				if not sail.homeAt or os.clock() - sail.homeAt > 4 then
					sail.homeAt = os.clock()
					hudAction("Return")
				end
				sail.lastText = (slowDrift and "Drifting slower than a new trip would go" or "Out of fuel and stopped") .. " at " .. shortNumber(best) .. " studs, cashing the trip"
				STATE.detail = sail.lastText
				return
			end
		else
			sail.drySince, sail.dryBest = nil, nil
		end
		-- A launch that stalls on the runway: go again straight away instead of
		-- waiting for the game to call the trip off.
		if state.onWater ~= true and best < 80 and math.abs(tonumber(state.speed) or 0) < 3 and os.clock() - (sail.launchAt or 0) > 1.5 then
			sail.stallSince = sail.stallSince or os.clock()
			if os.clock() - sail.stallSince > 1 then
				releaseKeys()
				if not sail.homeAt or os.clock() - sail.homeAt > 4 then
					sail.homeAt = os.clock()
					hudAction("Return")
				end
				sail.lastText = "Launch stalled on the runway, trying again"
				STATE.detail = sail.lastText
				return
			end
		else
			sail.stallSince = nil
		end
		-- Beached (engines don't push on land): end the trip and go again.
		if state.onWater ~= true and math.abs(tonumber(state.speed) or 0) < 2 then
			sail.groundSince = sail.groundSince or os.clock()
			if os.clock() - sail.groundSince > 6 then
				releaseKeys()
				if not sail.homeAt or os.clock() - sail.homeAt > 4 then
					sail.homeAt = os.clock()
					hudAction("Return")
				end
				sail.lastText = "Stuck on land at " .. shortNumber(best) .. " studs, starting a new trip"
				STATE.detail = sail.lastText
				return
			end
		else
			sail.groundSince = nil
		end
		-- Fuel left but the trip stopped getting anywhere (boxed in a bay, or
		-- backing out didn't work): cash what it has and start fresh instead of
		-- burning the rest of the fuel against a bank.
		if (tonumber(state.gas) or 0) > 0 and os.clock() - (sail.launchAt or 0) > 8 then
			if not sail.progressAt or best > (sail.progressBest or 0) + 25 then
				sail.progressAt, sail.progressBest = os.clock(), best
			end
			local boxedIn = sail.stuckTimes and #sail.stuckTimes >= 3
			if os.clock() - sail.progressAt > 15 or boxedIn then
				releaseKeys()
				if not sail.homeAt or os.clock() - sail.homeAt > 4 then
					sail.homeAt = os.clock()
					sail.stuckTimes = {}
					sail.rescues = (sail.rescues or 0) + 1
					noteActivity("Boat was boxed in at " .. shortNumber(best) .. " studs, cashed the trip")
					hudAction("Return")
				end
				sail.lastText = "Boxed in at " .. shortNumber(best) .. " studs, cashing the trip and going again"
				STATE.detail = sail.lastText
				return
			end
		else
			sail.progressAt, sail.progressBest = nil, nil
		end
		steer(current)
		sail.lastText = string.format("Sailing: %s studs this trip  ·  %s studs/s  ·  fuel %s",
			shortNumber(best), tostring(math.floor(math.abs(tonumber(state.speed) or 0))),
			(tonumber(state.gas) or 0) > 0 and string.format("%.1f", tonumber(state.gas) or 0) or ("empty, riding the current at " .. math.floor(sail.driftRate or 0) .. " studs/s"))
		STATE.detail = sail.lastText
		return
	end
	releaseKeys()
	if current and current.over == true or resultShown() then
		-- Trip finished: coins are paid. Take the boat home for the next one.
		if sail.phase == "sailing" then
			sail.countTrip()
		end
		setPhase("ending")
		if phaseFor() > 2.5 then
			hudAction("Return")
			sail.phaseAt = os.clock()
		end
		sail.lastText = "Trip over, taking the boat home"
		return
	end
	if sail.phase == "ending" or sail.phase == "sailing" then
		if sail.phase == "sailing" then
			sail.countTrip()
		end
		sail.drySince, sail.dryBest, sail.groundSince = nil, nil, nil
		sail.targetX = nil
		if sail.tripStartCoins then
			sail.coinsEarned += math.max(0, coins() - sail.tripStartCoins)
			sail.tripStartCoins = nil
		end
		setPhase("home")
	end
	if not hasCaptainSeat() then
		sail.lastText = "Build a boat with a Captain Seat on your pad first"
		return
	end
	if attr("AfkPad") ~= nil then
		-- Get up from the AFK dock before sailing.
		local _, _, hum = character()
		if hum and hum.SeatPart then
			hum.Sit = false
			hum.Jump = true
		end
		return
	end
	-- Boat upgrades are built at the pad, between trips.
	local upgrader = STATE.upgrade
	if sail.phase ~= "launching" and upgrader and upgrader.step() then
		sail.lastText = "Upgrading your boat: " .. tostring(upgrader.lastText or "")
		return
	end
	-- The map streams in around you. Back from a long trip, your runway and
	-- launch ramp may not be loaded yet, and a launch then stalls on the
	-- runway. Ask for the area around your base and wait until the ramp is in.
	if sail.phase ~= "launching" then
		local base = myBase()
		local ready = base and base:FindFirstChild("Runway") and base:FindFirstChild("LaunchRamp")
		if not ready then
			sail.streamSince = sail.streamSince or os.clock()
			if not sail.streamAsked or os.clock() - sail.streamAsked > 3 then
				sail.streamAsked = os.clock()
				local pad = base and base:FindFirstChild("Pad")
				local at = pad and pad:IsA("BasePart") and (pad.Position + Vector3.new(0, 0, -100)) or nil
				if at then
					task.spawn(function()
						pcall(function()
							LocalPlayer:RequestStreamAroundAsync(at, 5)
						end)
					end)
				end
			end
			if os.clock() - sail.streamSince < 6 then
				sail.lastText = "Waiting for your runway to load"
				return
			end
		end
		sail.streamSince, sail.streamAsked = nil, nil
	end
	if sail.phase ~= "launching" or phaseFor() > 8 then
		if sail.phase == "launching" then
			sail.launchTries = (sail.launchTries or 0) + 1
		else
			sail.launchTries = 0
		end
		-- Launches keep failing: usually you've walked or fallen away from
		-- your pad. Go back to it and stand up, then try again.
		if sail.launchTries >= 2 then
			local base = myBase()
			local pad = base and base:FindFirstChild("Pad")
			local _, root, hum = character()
			if pad and pad:IsA("BasePart") and root then
				if hum and hum.SeatPart then
					hum.Sit = false
				end
				root.AssemblyLinearVelocity = Vector3.zero
				root.CFrame = CFrame.new(pad.Position + Vector3.new(0, 6, 0))
			end
			if sail.launchTries == 2 then
				noteActivity("Launch didn't start, went back to your pad")
			end
		end
		setPhase("launching")
		sail.tripStartCoins = coins()
		hudAction("Launch")
		sail.lastText = sail.launchTries > 0 and ("Launching (try " .. (sail.launchTries + 1) .. ")") or "Launching"
	end
end
STATE.stepSail = stepSail

-- AFK dock: the game pays coins while you rest in your boat at the dock.
local afk = { lastTry = 0, lastText = "" }
local function stepAfk()
	if STATE.autoAfkDock ~= true then
		return
	end
	if STATE.autoSail == true then
		afk.lastText = "Auto Sail is on, so the boat is out sailing instead"
		return
	end
	if boat() then
		afk.lastText = "Bring the boat home first"
		return
	end
	if attr("AfkPad") ~= nil then
		local rate = tonumber(attr("AfkRate")) or 0
		afk.lastText = "Resting at the AFK dock" .. (rate > 0 and (": " .. shortNumber(rate) .. " coins a minute") or "")
		return
	end
	if not hasCaptainSeat() then
		afk.lastText = "Build a boat with a Captain Seat on your pad first"
		return
	end
	if os.clock() - afk.lastTry < 10 then
		return
	end
	afk.lastTry = os.clock()
	local base = myBase()
	local dock = base and base:FindFirstChild("AfkDock")
	local _, root = character()
	if not dock or not root then
		return
	end
	-- The game's AFK prompt asks the server to seat you; it only has to be
	-- done next to your own dock.
	local at = dock:GetPivot().Position
	if (root.Position - at).Magnitude > 10 then
		root.CFrame = CFrame.new(at + Vector3.new(0, 4, 0))
		task.wait(0.5)
	end
	local result = invoke("AfkStart")
	if type(result) == "table" and result.ok then
		afk.lastText = "Resting at the AFK dock"
		noteActivity("Sat down at the AFK dock")
	elseif type(result) == "table" and type(result.reason) == "string" then
		afk.lastText = "AFK dock said: " .. result.reason
	end
end
STATE.stepAfk = stepAfk

-- Free rewards: daily reward, goal rewards and the coins earned while away.
local claims = { nextTry = 0, communityTried = false }
local function stepClaims(force)
	if not force and (STATE.autoClaim ~= true or os.clock() < claims.nextTry) then
		return 0
	end
	claims.nextTry = os.clock() + 10
	local count = 0
	local daily = jsonAttr("Daily")
	if daily.ready == true then
		local result = invoke("ClaimDaily")
		if type(result) == "table" and result.ok then
			count += 1
			stats.claimed += 1
			noteActivity("Claimed the daily reward")
		end
	end
	local goals = jsonAttr("Goals")
	for _, goal in ipairs(type(goals.list) == "table" and goals.list or {}) do
		if type(goal) == "table" and goal.r == true and goal.id ~= nil then
			local result = invoke("GoalClaim", goal.id)
			if type(result) == "table" and result.ok ~= false then
				count += 1
				stats.claimed += 1
				noteActivity("Claimed a goal reward (+" .. shortNumber(tonumber(goal.c) or 0) .. " coins)")
			end
			task.wait(0.3)
		end
	end
	local away = tonumber(attr("AwayCoins")) or 0
	if away > 0 then
		local result = invoke("ClaimAway")
		if type(result) == "table" and result.ok then
			count += 1
			stats.claimed += 1
			noteActivity("Collected " .. shortNumber(away) .. " coins earned while away")
		end
	end
	if not claims.communityTried and attr("CommunityClaimed") == false then
		-- The server checks group membership itself; tried once a session.
		claims.communityTried = true
		local result = invoke("ClaimCommunity")
		if type(result) == "table" and result.ok then
			count += 1
			stats.claimed += 1
			noteActivity("Claimed the community reward")
		end
	end
	return count
end
STATE.claimNow = function()
	return stepClaims(true)
end

-- Deliveries: ordered parts arrive as crates on your deck. Opens them and
-- picks the parts up, so they land in your hotbar.
local crates = { nextTry = 0, opened = 0 }
local function stepCrates()
	if STATE.autoCrates ~= true or os.clock() < crates.nextTry or boat() then
		return
	end
	crates.nextTry = os.clock() + 4
	local base = myBase()
	local folder = base and base:FindFirstChild("Deliveries")
	local _, root = character()
	if not folder or not root or typeof(fireproximityprompt) ~= "function" then
		return
	end
	for _, prompt in ipairs(folder:GetDescendants()) do
		if prompt:IsA("ProximityPrompt") and prompt.Enabled then
			local spot = prompt.Parent
			local at = spot:IsA("Attachment") and spot.WorldPosition or spot:IsA("BasePart") and spot.Position or spot:IsA("Model") and spot:GetPivot().Position or nil
			if at then
				local back = root.CFrame
				root.CFrame = CFrame.new(at + Vector3.new(0, 3, 0))
				task.wait(0.35)
				pcall(fireproximityprompt, prompt)
				task.wait(0.6)
				root.CFrame = back
				crates.opened += 1
				noteActivity(prompt.ActionText == "Pick up" and "Picked up a delivered part" or "Opened a delivery crate")
				return
			end
		end
	end
end
STATE.stepCrates = stepCrates

-- Boat upgrades. Coins come from distance and distance comes from fuel. When
-- the boat is home and you can afford one, this buys the fuel tank that adds
-- the most coins a minute and builds it onto your boat in a free spot. It
-- stops once more weight would slow the boat more than the extra fuel pays.
local PlaneStats = gameModule(Shared, "PlaneStats")
local BuildRules = gameModule(Shared, "BuildRules")
local upgrade = { busy = false, nextTry = 0, lastText = "", built = 0, refused = {} }
STATE.upgrade = upgrade
local TRIP_OVERHEAD = 15 -- seconds each trip loses launching and going home

local function boatRecords()
	local base = myBase()
	local build = base and base:FindFirstChild("Build")
	local records = {}
	for _, item in ipairs(build and build:GetChildren() or {}) do
		local id = item:GetAttribute("ItemId")
		if type(id) == "string" then
			records[#records + 1] = {
				id = id,
				x = tonumber(item:GetAttribute("X")) or 0,
				y = tonumber(item:GetAttribute("Y")) or 0,
				z = tonumber(item:GetAttribute("Z")) or 0,
				rot = tonumber(item:GetAttribute("Rot")) or 0,
				line = tonumber(item:GetAttribute("Line")),
				sailing = item:GetAttribute("Sailing") == true,
			}
		end
	end
	return records
end

-- Rough coins a second for a build: how far it gets under power, paid the way
-- the game pays a trip (longer trips earn more per stud), over the time the
-- trip takes. Only used to compare builds, so the rough parts cancel out.
local function tripWorth(studs)
	if Config and type(Config.TripWorth) == "function" then
		local ok, value = pcall(Config.TripWorth, studs)
		if ok and type(value) == "number" then
			return value
		end
	end
	return studs
end
local function tripValue(records)
	if not PlaneStats then
		return nil
	end
	local ok, stats = pcall(PlaneStats.compute, records)
	if not ok or type(stats) ~= "table" then
		return nil
	end
	local accel, waterK = tonumber(stats.thrustAccel) or 0, tonumber(stats.waterK) or 0
	local gas, burn = tonumber(stats.gas) or 0, math.max(tonumber(stats.burn) or 1, 0.01)
	if accel <= 0 or waterK <= 0 or gas <= 0 then
		return 0, stats, 0
	end
	local speed = math.sqrt(accel / waterK)
	local seconds = gas / burn
	local studs = speed * seconds
	return tripWorth(studs) / (seconds + TRIP_OVERHEAD), stats, studs
end
upgrade.tripValue = tripValue
upgrade.boatRecords = boatRecords

local function ownedCount(id)
	for _, entry in ipairs(jsonAttr("Hotbar")) do
		if type(entry) == "table" and entry.id == id then
			return tonumber(entry.count) or 0
		end
	end
	return 0
end

-- Fuel tanks sold for coins that sit anywhere on the hull (no motors: those
-- come by delivery, and no Robux packs or chest-only parts).
local function tankChoices()
	local list = {}
	for id, item in pairs(Config and type(Config.Items) == "table" and Config.Items or {}) do
		if type(item) == "table" and item.category == "Fuel" and item.kind == "Body" and (tonumber(item.price) or 0) > 0
			and not item.pack and not item.chest and not item.delivery and not item.limited
			and (upgrade.refused[id] or 0) < os.clock() then
			local onSale = true
			if type(Config.OnSale) == "function" then
				local ok, value = pcall(Config.OnSale, id)
				onSale = not ok or value ~= false
			end
			if onSale then
				list[#list + 1] = { id = id, item = item, price = tonumber(item.price) }
			end
		end
	end
	return list
end

-- The free spot that keeps the boat most level: every spot on a half-stud
-- grid around the boat, dropped to the lowest height where it doesn't overlap
-- anything and still touches the boat.
local function findSpot(records, id)
	if not BuildRules then
		return nil
	end
	local best, bestScore = nil, math.huge
	for x = -7, 7, 0.5 do
		for z = -7, 7, 0.5 do
			for y = 0, 10, 0.1 do
				local record = { id = id, x = x, y = BuildRules.round(y), z = z, rot = 0 }
				local ok, problem = pcall(BuildRules.check, records, record)
				if not ok or problem == "high" or problem == "full" or problem == "unknown" then
					break
				end
				if problem == nil then
					local joinsOk, joins = pcall(BuildRules.joins, records, record)
					if joinsOk and joins then
						local test = table.clone(records)
						test[#test + 1] = record
						local _, stats = tripValue(test)
						local tilt = stats and (math.abs(tonumber(stats.tiltRoll) or 0) + math.abs(tonumber(stats.tiltPitch) or 0)) or 1
						local score = tilt * 10 + record.y * 0.3 + (math.abs(x) + math.abs(z)) * 0.05
						if score < bestScore then
							best, bestScore = record, score
						end
					end
					break
				end
			end
		end
		task.wait()
		if not running() then
			return nil
		end
	end
	return best
end


local function deliveryStock()
	local raw = Workspace:GetAttribute("DeliveryStock")
	local ok, decoded = pcall(function()
		return HttpService:JSONDecode(raw)
	end)
	return ok and type(decoded) == "table" and decoded or {}
end

local function pendingOrders()
	local count = 0
	for _, order in ipairs(jsonAttr("Orders")) do
		if type(order) == "table" then
			count += 1
		end
	end
	return count
end

local function isBackMotor(item)
	return type(item) == "table" and item.category == "Motors" and item.kind == "Back" and item.delivery == true
		and (tonumber(item.thrust) or 0) > 0 and not item.paddle and not item.pack and not item.chest and (tonumber(item.price) or 0) > 0
end

-- Motors go on the back of a hull piece. A spot behind each hull piece's back
-- face, and the mirrored pair that keeps the boat straightest.
local function motorSpots(records, id, count)
	if not BuildRules then
		return nil
	end
	local okProbe, probe = pcall(BuildRules.box, { id = id, x = 0, y = 0, z = 0, rot = 0 })
	if not okProbe or type(probe) ~= "table" then
		return nil
	end
	local size = probe.max - probe.min
	local spots = {}
	for _, record in ipairs(records) do
		local item = Config.Items[record.id]
		if type(item) == "table" and item.kind == "Body" then
			local okBox, box = pcall(BuildRules.box, record)
			if okBox and type(box) == "table" then
				local spot = {
					id = id,
					x = BuildRules.round((box.min.X + box.max.X) / 2),
					y = BuildRules.round(box.min.Y + size.Y / 2),
					z = BuildRules.round(box.max.Z + size.Z / 2),
					rot = 0,
				}
				local okCheck, problem = pcall(BuildRules.check, records, spot)
				if okCheck and problem == nil then
					spots[#spots + 1] = spot
				end
			end
		end
	end
	local best, bestScore = nil, math.huge
	local function consider(set)
		local test = table.clone(records)
		for _, spot in ipairs(set) do
			test[#test + 1] = spot
		end
		local _, stats = tripValue(test)
		if stats then
			local score = math.abs(tonumber(stats.thrustYaw) or 0) * 5 + math.abs(tonumber(stats.tiltRoll) or 0) + math.abs(tonumber(stats.tiltPitch) or 0)
			if score < bestScore then
				best, bestScore = set, score
			end
		end
	end
	for _, a in ipairs(spots) do
		if count == 1 then
			if math.abs(a.x) < 0.01 then
				consider({ a })
			end
		elseif a.x > 0.01 then
			for _, b in ipairs(spots) do
				if math.abs(a.x + b.x) < 0.01 and math.abs(a.z - b.z) < 0.01 and math.abs(a.y - b.y) < 0.01 then
					local okPair, problem = pcall(BuildRules.check, { a }, b)
					if okPair and problem == nil then
						consider({ a, b })
					end
				end
			end
		end
	end
	return best
end

-- Ordered parts wait on your dock as crates: open them and pick them up.
local function pickUpDeliveries()
	local base = myBase()
	local folder = base and base:FindFirstChild("Deliveries")
	if not folder or typeof(fireproximityprompt) ~= "function" then
		return 0
	end
	local picked, back = 0, nil
	for _ = 1, 16 do
		local prompt = nil
		for _, item in ipairs(folder:GetDescendants()) do
			if item:IsA("ProximityPrompt") and item.Enabled then
				prompt = item
				break
			end
		end
		local _, root, hum = character()
		if not prompt or not root then
			break
		end
		if hum.SeatPart then
			hum.Sit = false
			hum.Jump = true
			task.wait(0.4)
		end
		back = back or root.CFrame
		local spot = prompt.Parent
		local at = spot:IsA("BasePart") and spot.Position or spot:IsA("Attachment") and spot.WorldPosition or spot:IsA("Model") and spot:GetPivot().Position or nil
		if not at then
			break
		end
		root.CFrame = CFrame.new(at + Vector3.new(0, 4, 0))
		task.wait(0.35)
		pcall(fireproximityprompt, prompt)
		picked += 1
		task.wait(0.8)
	end
	if back then
		local _, root = character()
		if root then
			root.CFrame = back
		end
	end
	if picked > 0 then
		crates.opened += picked
		noteActivity("Picked up your delivered parts")
	end
	return picked
end

local function placeAll(spots, name)
	local placed = 0
	for _, spot in ipairs(spots) do
		for _ = 1, 5 do
			local result = invoke("BuildPlace", spot.id, spot.x, spot.y, spot.z, spot.rot)
			if type(result) == "table" and result.ok then
				placed += 1
				break
			end
			local reason = type(result) == "table" and tostring(result.reason or "") or "busy"
			if reason == "farFromPad" then
				local base = myBase()
				local pad = base and base:FindFirstChild("Pad")
				local _, root = character()
				if pad and pad:IsA("BasePart") and root then
					root.CFrame = CFrame.new(pad.Position + Vector3.new(0, 6, pad.Size.Z / 2 - 6))
				end
			elseif reason ~= "sailing" and reason ~= "busy" then
				upgrade.lastText = "Couldn't build the " .. name .. ": " .. reason .. " (it's in your hotbar)"
				upgrade.refused[spot.id] = os.clock() + 600
				return placed
			end
			task.wait(1)
		end
		task.wait(0.3)
	end
	return placed
end

-- Motors you own but haven't built: put them on as a mirrored pair (or one in
-- the middle).
local function buildOwnedMotors()
	for _, entry in ipairs(jsonAttr("Hotbar")) do
		local item = type(entry) == "table" and Config.Items[entry.id] or nil
		local count = type(entry) == "table" and tonumber(entry.count) or 0
		if count > 0 and isBackMotor(item) and (upgrade.refused[entry.id] or 0) < os.clock() then
			local records = boatRecords()
			local spots = count >= 2 and motorSpots(records, entry.id, 2) or motorSpots(records, entry.id, 1)
			if spots then
				local name = tostring(item.name or entry.id)
				upgrade.lastText = "Building your " .. name .. (#spots > 1 and "s" or "")
				local placed = placeAll(spots, name)
				if placed > 0 then
					upgrade.built += placed
					local _, _, studs = tripValue(boatRecords())
					upgrade.lastText = "Built " .. placed .. " " .. name .. (placed > 1 and "s" or "") .. " onto your boat" .. (studs and studs > 0 and (": about " .. shortNumber(math.floor(studs)) .. " studs a trip under power") or "")
					noteActivity("Built " .. placed .. " " .. name .. (placed > 1 and "s" or "") .. " onto your boat")
				end
				return true
			end
		end
	end
	return false
end

-- What to buy next: the tank that adds the most coins a second, if it adds
-- at least 5% and the boat still floats well.
local function planUpgrade()
	local records = boatRecords()
	if #records == 0 then
		return nil, "Build a boat first"
	end
	local nowValue = tripValue(records)
	if not nowValue then
		return nil, "Couldn't read your boat"
	end
	local have = coins()
	local best, bestGain, cheapest = nil, 0, nil
	for _, choice in ipairs(tankChoices()) do
		local test = table.clone(records)
		test[#test + 1] = { id = choice.id, x = 0, y = 20, z = 0, rot = 0 }
		local value, stats = tripValue(test)
		local floats = stats and (tonumber(stats.float) or 0) >= (tonumber(stats.mass) or 0) * 1.2
		local gain = value and value - nowValue or 0
		if floats and gain > nowValue * 0.05 then
			if not cheapest or choice.price < cheapest.price then
				cheapest = choice
			end
			if (choice.price <= have or ownedCount(choice.id) > 0) and gain > bestGain then
				best, bestGain = choice, gain
			end
		end
	end
	-- Motors: a mirrored pair behind the hull (one each side keeps it
	-- straight). They come by delivery, so only one order at a time.
	local stock = deliveryStock()
	local motorBest, motorGain, motorCheapest = nil, 0, nil
	if pendingOrders() == 0 then
		for id, item in pairs(Config.Items) do
			if isBackMotor(item) and (tonumber(stock[id]) or 0) >= 2 and (upgrade.refused[id] or 0) < os.clock() then
				local spots = motorSpots(records, id, 2)
				if spots then
					local test = table.clone(records)
					for _, spot in ipairs(spots) do
						test[#test + 1] = spot
					end
					local value, stats = tripValue(test)
					local floats = stats and (tonumber(stats.float) or 0) >= (tonumber(stats.mass) or 0) * 1.2
					local gain = value and value - nowValue or 0
					local price = tonumber(item.price) * 2
					if floats and gain > nowValue * 0.05 then
						if not motorCheapest or price < motorCheapest.price then
							motorCheapest = { id = id, item = item, price = price }
						end
						if price <= have and gain > motorGain then
							motorBest, motorGain = { id = id, item = item, price = price, motor = true }, gain
						end
					end
				end
			end
		end
	end
	if motorBest and motorGain >= bestGain then
		return motorBest
	end
	if best then
		return best
	end
	if pendingOrders() > 0 then
		return nil, "Waiting for your delivery"
	end
	local saving = cheapest
	if motorCheapest and (not saving or motorCheapest.price < saving.price) then
		saving = motorCheapest
	end
	if saving then
		return nil, "Saving for " .. (saving == motorCheapest and "2 " or "a ") .. tostring(saving.item.name or saving.id) .. (saving == motorCheapest and "s" or "") .. " (" .. shortNumber(saving.price) .. " coins)"
	end
	return nil, "Your boat has everything that pays off right now"
end
upgrade.plan = planUpgrade

local function runUpgrade()
	-- First anything that came by delivery: pick it up and build it on.
	if pickUpDeliveries() > 0 then
		task.wait(0.8)
	end
	if buildOwnedMotors() then
		upgrade.nextTry = os.clock() + 3
		return
	end
	local choice, why, name
	-- Parts from far biomes are locked until you've sailed there: the shop
	-- says so when asked, and the next best part is tried instead.
	for _ = 1, 4 do
		choice, why = planUpgrade()
		if not choice then
			upgrade.lastText = why or ""
			upgrade.nextTry = os.clock() + 30
			return
		end
		name = tostring(choice.item.name or choice.id)
		if choice.motor then
			upgrade.lastText = "Ordering 2 " .. name .. "s"
			local result = invoke("Order", choice.id, 2)
			if type(result) == "table" and result.ok then
				upgrade.lastText = "Ordered 2 " .. name .. "s: they come by boat in about " .. tostring(math.floor(tonumber(result.due) or 15)) .. "s, then get built on between trips"
				noteActivity("Ordered 2 " .. name .. "s (" .. shortNumber(choice.price) .. " coins)")
				upgrade.nextTry = os.clock() + 10
				return
			end
			local reason = type(result) == "table" and tostring(result.reason or "") or "busy"
			upgrade.refused[choice.id] = os.clock() + (reason == "locked" and 1800 or 120)
			choice = nil
		elseif ownedCount(choice.id) > 0 then
			break
		else
			upgrade.lastText = "Buying a " .. name
			local result = invoke("Buy", choice.id, 1)
			if type(result) == "table" and result.ok then
				task.wait(0.6)
				break
			end
			local reason = type(result) == "table" and tostring(result.reason or "") or "busy"
			if reason == "locked" or reason == "pack" or reason == "chest" or reason == "product" or reason == "limitedOver" then
				upgrade.refused[choice.id] = os.clock() + 1800
				choice = nil
			else
				upgrade.lastText = "Couldn't buy a " .. name .. (reason ~= "" and (": " .. reason) or "")
				upgrade.nextTry = os.clock() + 20
				return
			end
		end
	end
	if not choice then
		upgrade.nextTry = os.clock() + 30
		return
	end
	upgrade.lastText = "Finding a spot for the " .. name
	local spot = findSpot(boatRecords(), choice.id)
	if not running() then
		return
	end
	if not spot then
		upgrade.lastText = "No free spot for the " .. name .. " on your boat (it's in your hotbar)"
		upgrade.refused[choice.id] = os.clock() + 600
		upgrade.nextTry = os.clock() + 30
		return
	end
	local placed = false
	for _ = 1, 5 do
		local result = invoke("BuildPlace", choice.id, spot.x, spot.y, spot.z, spot.rot)
		if type(result) == "table" and result.ok then
			placed = true
			break
		end
		local reason = type(result) == "table" and tostring(result.reason or "") or "busy"
		if reason == "farFromPad" then
			-- Building only works standing at your own pad.
			local base = myBase()
			local pad = base and base:FindFirstChild("Pad")
			local _, root = character()
			if pad and pad:IsA("BasePart") and root then
				root.CFrame = CFrame.new(pad.Position + Vector3.new(0, 6, pad.Size.Z / 2 - 6))
			end
		elseif reason ~= "sailing" and reason ~= "busy" then
			upgrade.lastText = "Couldn't build the " .. name .. ": " .. reason .. " (it's in your hotbar)"
			upgrade.refused[choice.id] = os.clock() + 600
			upgrade.nextTry = os.clock() + 20
			return
		end
		task.wait(1)
	end
	if placed then
		upgrade.built += 1
		local _, _, studs = tripValue(boatRecords())
		upgrade.lastText = "Built a " .. name .. " onto your boat" .. (studs and studs > 0 and (": about " .. shortNumber(math.floor(studs)) .. " studs a trip under power") or "")
		noteActivity("Built a " .. name .. " onto your boat (" .. shortNumber(choice.price) .. " coins)")
		upgrade.nextTry = os.clock() + 5
	else
		upgrade.lastText = "Couldn't build the " .. name .. " yet, trying again soon (it's in your hotbar)"
		upgrade.nextTry = os.clock() + 20
	end
end

-- Called by Auto Sail while the boat is home. True while it's working, so
-- the launch waits for it.
function upgrade.step()
	if STATE.autoUpgrade ~= true then
		return false
	end
	if upgrade.busy then
		-- Never hold the boat at home for long: a server call that never
		-- answers would otherwise stop sailing for good.
		if os.clock() - (upgrade.busySince or os.clock()) < 90 then
			return true
		end
		upgrade.busy = false
		upgrade.runId = (upgrade.runId or 0) + 1
		upgrade.lastText = "Upgrade took too long, sailing on and trying later"
		upgrade.nextTry = os.clock() + 300
		return false
	end
	if os.clock() < upgrade.nextTry then
		return false
	end
	for _, record in ipairs(boatRecords()) do
		if record.sailing then
			return false
		end
	end
	upgrade.busy = true
	upgrade.busySince = os.clock()
	upgrade.runId = (upgrade.runId or 0) + 1
	local runId = upgrade.runId
	task.spawn(function()
		local ok, err = pcall(runUpgrade)
		if upgrade.runId ~= runId then
			return
		end
		if not ok then
			upgrade.lastText = "Upgrade hit a problem: " .. tostring(err)
			upgrade.nextTry = os.clock() + 60
		end
		upgrade.busy = false
	end)
	return true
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
	if hum and STATE.walkSpeed == true and hum.WalkSpeed > 0 and not boat() then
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
		Author = "Build a Boat to Explore",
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
		elseif key == "walkSpeed" and not on then
			restoreWalkSpeed()
		elseif key == "autoClaim" and on then
			task.spawn(STATE.claimNow)
		elseif key == "autoSail" and not on then
			releaseKeys()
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
	local sailTab = Window:Tab({ Title = "Sail", Icon = "sailboat" })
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
	local overview = card(homeTab, "Starting", "Loading your boat...", "activity", Color3.fromHex("#8268FF"), {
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
	button(homeTab, "Claim Now", "Daily reward, goal rewards, away coins and the community reward", "gift", function()
		task.spawn(function()
			local count = STATE.claimNow()
			notify(count > 0 and ("Claimed " .. count) or "Nothing ready", "")
		end)
	end)
	local activityInfo = card(homeTab, "Activity", "Waiting for the next thing the hub does.", "list")

	local sailInfo, afkInfo, crateInfo, upgradeInfo
	do
		local sailBox = section(sailTab, "Auto Sail", "sailboat")
		toggle(sailBox, "Auto Sail", "autoSail", "Launches your boat and steers it down the river for you: it looks at the water ahead and keeps to the middle of the open channel, away from the banks and rocks. Backs off if it gets stuck. When the trip ends (out of fuel or broken) it takes the boat home and goes again. Coins come from how far you get")
		toggle(sailBox, "Use Turbo", "autoTurbo", "Fires the turbo on the straights when your boat has nitro")
		toggle(sailBox, "Ride the Current to the End", "rideCurrent", "Off: once the fuel is gone it keeps drifting only while that earns more than starting a new trip (most coins). On: drifts until the boat stops, for longer trips, new areas and chests")
		button(sailBox, "Take Boat Home", "Ends the trip now and brings the boat back to your pad", "house", function()
			hudAction("Return")
		end)
		sailInfo = info(sailBox, "Trip", "Checking...")
		info(sailBox, "Tip", "Distance is everything, and long trips pay extra per stud. More fuel and more motors go further: turn on Auto Upgrade Boat in Boat Upgrades to have the hub build them on for you. Auto Sail also steers through fuel cans on the river")

		local afkBox = section(sailTab, "AFK Dock", "anchor")
		toggle(afkBox, "Auto AFK Dock", "autoAfkDock", "Sits you in your boat at your AFK dock, where the game pays coins every minute. Only while Auto Sail is off: sailing earns much more")
		afkInfo = info(afkBox, "AFK Dock", "Checking...")

		local crateBox = section(sailTab, "Deliveries", "package")
		toggle(crateBox, "Auto Open Deliveries", "autoCrates", "Parts you ordered arrive as crates on your deck. This opens them and picks the parts up into your hotbar, so you can build with them")
		crateInfo = info(crateBox, "Deliveries", "Checking...")

		local upgradeBox = section(sailTab, "Boat Upgrades", "fuel")
		toggle(upgradeBox, "Auto Upgrade Boat", "autoUpgrade", "Spends coins. Between trips, adds whatever earns the most coins a minute: a fuel tank (built in a free spot that keeps the boat level) or a pair of motors (ordered, picked up off your dock and built behind the hull, one each side so it sails straight). Stops by itself once more parts would slow the boat more than they pay")
		upgradeInfo = info(upgradeBox, "Upgrades", "Checking...")
	end

	do
		local claimBox = section(rewardTab, "Free Rewards", "gift")
		toggle(claimBox, "Auto Claim", "autoClaim", "Daily reward, finished goals, the coins your boat earned while you were away, and the community reward (if you're in the group)")
		info(claimBox, "Robux", "Anything that costs Robux (the sleigh, packs, skips) is left alone")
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
			local shareTag = "ZINOOS-BuildABoatExplore:"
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
	local startCoins = coins()
	local function refresh()
		local elapsed = math.max(0, os.time() - sessionStarted)
		local clock = elapsed >= 3600
			and string.format("%d:%02d:%02d", elapsed // 3600, elapsed % 3600 // 60, elapsed % 60)
			or string.format("%d:%02d", elapsed // 60, elapsed % 60)
		elevate()
		local gained = coins() - startCoins
		setInfo(overview, string.format(
			"%s\n%s coins  ·  Best %s studs\nThis session: %s%s coins  ·  %d trips\nSession %s",
			tostring(STATE.detail ~= "" and STATE.detail or STATE.status or "Running"),
			shortNumber(coins()),
			shortNumber(tonumber(attr("Best")) or 0),
			gained >= 0 and "+" or "-",
			shortNumber(math.abs(gained)),
			sail.trips,
			clock
		))
		local lines = {
			string.format("Trips %d  ·  Longest %s studs  ·  Claimed %d  ·  Deliveries %d", sail.trips, shortNumber(sail.bestTrip), stats.claimed, crates.opened),
		}
		if STATE.antiAfk == true then
			lines[#lines + 1] = STATE.antiAfkOperational == true and "Anti AFK active" or "Anti AFK waiting for idle"
		end
		for _, item in ipairs(STATE.activity) do
			lines[#lines + 1] = tostring(item)
		end
		setInfo(activityInfo, table.concat(lines, "\n"))
		local unstuck = ""
		if (sail.unstuck or 0) > 0 or (sail.rescues or 0) > 0 then
			unstuck = string.format("\nGot unstuck %d times  ·  Cashed %d boxed-in trips", sail.unstuck or 0, sail.rescues or 0)
		end
		setInfo(sailInfo, STATE.autoSail and ((sail.lastText ~= "" and sail.lastText or "Starting") .. unstuck) or "Turn on Auto Sail to start")
		setInfo(afkInfo, STATE.autoAfkDock and (afk.lastText ~= "" and afk.lastText or "Checking...") or "Turn on Auto AFK Dock to rest at the dock")
		local orders = 0
		for _, order in ipairs(jsonAttr("Orders")) do
			if type(order) == "table" then
				orders += 1
			end
		end
		do
			local studs = nil
			if STATE.upgrade and STATE.upgrade.tripValue then
				local _, _, value = STATE.upgrade.tripValue(STATE.upgrade.boatRecords())
				studs = value
			end
			local line = studs and studs > 0 and ("Your boat now: about " .. shortNumber(math.floor(studs)) .. " studs a trip under power") or "Your boat now: no motor or fuel"
			local text = STATE.upgrade and STATE.upgrade.lastText or ""
			if STATE.autoUpgrade ~= true then
				text = "Turn on Auto Upgrade Boat to add fuel tanks and motors between trips"
			elseif text == "" then
				text = "Waits for the boat to come home"
			end
			setInfo(upgradeInfo, line .. "\n" .. text .. ((sail.cans or 0) > 0 and ("\nFuel cans grabbed: " .. sail.cans) or ""))
		end
		setInfo(crateInfo, orders > 0 and (orders .. " order" .. (orders == 1 and "" or "s") .. " on the way or waiting on your deck") or "No orders waiting")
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
STATE.version = "1.2.0"

if running() then
	elevate()
	local ok, err = xpcall(installHub, debug.traceback)
	if not ok then
		warn("[Zinoos hub] " .. tostring(err))
	end
end

-- Steering runs every frame while the boat is out.
trackConnection(RunService.Heartbeat:Connect(function()
	if not running() then
		return
	end
	local ok, err = pcall(stepSail)
	if not ok then
		releaseKeys()
		sail.lastText = "Autopilot hit an error, retrying: " .. tostring(err)
	end
end))

-- Rewards, deliveries and the AFK dock.
task.spawn(function()
	elevate()
	task.wait(3)
	while running() do
		pcall(stepClaims)
		pcall(stepCrates)
		pcall(stepAfk)
		local on = STATE.autoSail or STATE.autoClaim or STATE.autoCrates or STATE.autoAfkDock
		STATE.status = on and "Running" or "Turn on a feature to start"
		if not STATE.autoSail then
			STATE.detail = STATE.autoAfkDock and afk.lastText or ""
		end
		elevate()
		task.wait(1)
	end
end)

task.spawn(function()
	elevate()
	while running() do
		pcall(stepSpeed)
		pcall(hidePausePopup)
		task.wait(0.25)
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
