-- Zinoos hub loader. One loadstring for every supported game.
-- It works out which game you are in and loads that game's hub from games/.

local ROOT = "https://raw.githubusercontent.com/yszvzms6st-pixel/ZinoosHub/main/"
local function fetch(path)
	local own = getgenv().ZinoosFetch
	if typeof(own) == "function" then
		return own(path)
	end
	return game:HttpGet(ROOT .. path .. "?t=" .. tostring(os.time()))
end

if not game:IsLoaded() then
	game.Loaded:Wait()
end

-- The loading screen and the Config page every hub shares. A hub still loads
-- without them.
local Kit = nil
do
	local ok, kit = pcall(function()
		return assert(loadstring(fetch("shared/Kit.luau"), "=ZinoosHub/Kit.luau"))()
	end)
	if ok and type(kit) == "table" then
		Kit = kit
		getgenv().ZinoosKit = kit
	else
		warn("[Zinoos hub] The loading screen could not load: " .. tostring(kit))
	end
end
local function showLoading(title, name)
	local ok, screen = pcall(function()
		return Kit.loading(title, name)
	end)
	return ok and screen or { step = function() end, done = function() end, fail = function() end }
end

local GAMES = {
	{ name = "Solve The Cube", file = "SolveTheCube.luau", gameId = 10769259605 },
	{ name = "Climb For Animals Eggs", file = "ClimbAnimals.luau", gameId = 10765490774 },
	{ name = "Throw Food For Animals", file = "ThrowFoodAnimals.luau", gameId = 10766972131 },
	{ name = "Throw a Seed", file = "ThrowASeed.luau", gameId = 10775182046 },
	{ name = "Volley Bomb", file = "VolleyBomb.luau", gameId = 10774204862 },
	{ name = "Ant Evolution", file = "AntEvolution.luau", gameId = 10773487349 },
	{ name = "Fish for Secret Animals", file = "FishSecretAnimals.luau", gameId = 10774303559 },
	{ name = "Barber Empire", file = "BarberEmpire.luau", gameId = 10773971368 },
	{ name = "Build a Bank", file = "BuildABank.luau", gameId = 10771620506 },
	{ name = "Snipe For Animals", file = "SnipeForAnimals.luau", gameId = 10776692342 },
	{ name = "Steal an Anime Pack", file = "StealAnAnimePack.luau", gameId = 10701622575 },
	{ name = "Throw An Egg Into Space", file = "ThrowAnEgg.luau", gameId = 10775691788 },
	{ name = "Fake a Player", file = "FakeAPlayer.luau", gameId = 10772423220 },
	{ name = "Anime Pixel Legends", file = "AnimePixelLegends.luau", gameId = 10774764208 },
	{ name = "Build an AI", file = "BuildAnAI.luau", gameId = 10776505075 },
	{ name = "Fist Fight Arena", file = "FistFightArena.luau", gameId = 10770911355 },
	{ name = "Chop a Tree and Grow an Egg", file = "ChopATree.luau", gameId = 10774649708 },
	{ name = "Build a Boat to Explore", file = "BuildABoatExplore.luau", gameId = 10779620809 },
}

local entry = nil
for _, candidate in ipairs(GAMES) do
	if (candidate.placeId and game.PlaceId == candidate.placeId) or (candidate.gameId and game.GameId == candidate.gameId) then
		entry = candidate
		break
	end
end
if not entry then
	local names = {}
	for _, candidate in ipairs(GAMES) do
		names[#names + 1] = candidate.name
	end
	showLoading("No hub for this game", "None").fail("This game is not supported yet")
	warn("[Zinoos hub] This game is not supported yet. Supported: " .. table.concat(names, ", ") .. ".")
	return
end

local name = string.gsub(entry.file, "%.luau$", "")
local screen = showLoading(entry.name, name)
screen.step("Downloading the hub", 35)
local ok, source = pcall(fetch, "games/" .. entry.file)
if not ok or type(source) ~= "string" or source == "" then
	screen.fail("Could not download. Execute it again")
	warn("[Zinoos hub] Could not download the " .. entry.name .. " hub: " .. tostring(source))
	return
end

-- After a rejoin, server hop or auto reconnect, load the hub again by itself:
-- queue this loader for the next teleport, once per server.
do
	local genv = getgenv()
	local queue = typeof(queue_on_teleport) == "function" and queue_on_teleport
		or (typeof(syn) == "table" and typeof(syn.queue_on_teleport) == "function" and syn.queue_on_teleport)
	if queue and not genv.ZinoosHubQueued then
		genv.ZinoosHubQueued = true
		pcall(queue, 'loadstring(game:HttpGet("https://raw.githubusercontent.com/yszvzms6st-pixel/ZinoosHub/main/ZinoosHub.luau"))()')
	end
end

screen.step("Loading your settings", 60)
local chunk, err = loadstring(source, "=ZinoosHub/" .. entry.file)
if not chunk then
	screen.fail("This hub could not start. Tell us on Discord")
	warn("[Zinoos hub] The " .. entry.name .. " hub did not compile: " .. tostring(err))
	return
end
if Kit then
	pcall(Kit.start, name)
end
screen.step("Starting the hub", 85)
local result = table.pack(xpcall(chunk, function(problem)
	return debug.traceback(tostring(problem))
end))
if not result[1] then
	screen.fail("The hub hit a problem. Execute it again")
	warn("[Zinoos hub] " .. tostring(result[2]))
	return
end
screen.done()
return table.unpack(result, 2, result.n)
