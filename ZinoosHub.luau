-- Zinoos hub loader. One loadstring for every supported game.
-- It works out which game you are in and loads that game's hub from games/.

local BASE = "https://raw.githubusercontent.com/yszvzms6st-pixel/ZinoosHub/main/games/"

local GAMES = {
	{ name = "Lift Rock For Eggs", file = "LiftRock.luau", placeId = 76731343328034 },
	{ name = "Deep Fishing", file = "DeepFishing.luau", gameId = 10526853622 },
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
	warn("[Zinoos hub] This game is not supported yet. Supported: " .. table.concat(names, ", ") .. ".")
	return
end

local ok, source = pcall(function()
	return game:HttpGet(BASE .. entry.file .. "?t=" .. tostring(os.time()))
end)
if not ok or type(source) ~= "string" or source == "" then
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

local chunk, err = loadstring(source, "=ZinoosHub/" .. entry.file)
if not chunk then
	warn("[Zinoos hub] The " .. entry.name .. " hub did not compile: " .. tostring(err))
	return
end
return chunk()
