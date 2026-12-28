-- Zinoos hub for Build a Bank.
-- Same WindUI window as the other Zinoos games. It keeps every desk stocked,
-- levels up your desks, runs ad campaigns, sends idle staff on unpaid leave,
-- catches thieves and claims the free rewards.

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

if game.GameId ~= 10771620506 then
	warn("[Zinoos hub] This only runs in Build a Bank")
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
if typeof(genv.ZinoosBankStop) == "function" then
	pcall(genv.ZinoosBankStop)
	elevate()
end
genv.ZinoosBankGen = (typeof(genv.ZinoosBankGen) == "number" and genv.ZinoosBankGen or 0) + 1
local token = genv.ZinoosBankGen
local function running()
	return genv.ZinoosBankGen == token
end

local STATE = {
	_gen = token,
	autoRestock = true,
	autoVehicles = true,
	autoDecor = true,
	autoGrow = true,
	autoUpgrade = true,
	autoMarketing = true,
	autoPE = true,
	keepCash = "Auto",
	smartStaff = true,
	catchThieves = true,
	autoClaim = true,
	walkSpeed = false,
	speed = 32,
	antiAfk = true,
	autoReconnect = false,
	noPausePopup = true,
	fpsBoost = false,
	disable3d = false,
	hideOnStart = false,
	streamerMode = false,
	notifications = true,
	toggleKey = "RightControl",
	hubSize = "Compact",
	windTheme = "Zinoos",
	toggleControls = {},
	status = "Starting",
	detail = "",
}
genv.ZinoosBankState = STATE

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
	if genv.ZinoosBankGen == token then
		genv.ZinoosBankGen = token + 1
	end
	STATE._unloaded = true
	STATE.walkSpeed = false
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
genv.ZinoosBankStop = shutdownHub
local function unloadHub()
	shutdownHub()
end

local CONFIG_PATH = "Rayfield/Configurations/ZinoosHub/BuildABank_" .. tostring(LocalPlayer.UserId) .. ".rfld"

local FLAG_KEYS = {
	AutoRestock = "autoRestock",
	AutoVehicles = "autoVehicles",
	AutoDecor = "autoDecor",
	AutoGrow = "autoGrow",
	AutoUpgrade = "autoUpgrade",
	AutoMarketing = "autoMarketing",
	AutoPE = "autoPE",
	SmartStaff = "smartStaff",
	CatchThieves = "catchThieves",
	AutoClaim = "autoClaim",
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
	KeepCash = { key = "keepCash", options = { "Auto", "$10K", "$100K", "$1M", "$10M", "$100M", "$1B" } },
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

local stats = { orders = 0, upgrades = 0, campaigns = 0, spent = 0, thieves = 0, claimed = 0, claimedCash = 0, onLeave = 0, backFromLeave = 0 }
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

local function cash()
	return tonumber(attr("Cash")) or 0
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

-- Game modules.
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local function gameModule(parent, name)
	local ok, result = pcall(function()
		return require(parent:WaitForChild(name, 20))
	end)
	elevate()
	return ok and result or nil
end
local Config = gameModule(Shared, "Config")
local Fleet = gameModule(Shared, "Fleet")
elevate()

local function invoke(remoteName, ...)
	if not running() then
		return false, "stopped"
	end
	local remote = Remotes:FindFirstChild(remoteName)
	if not remote then
		return false, "missing remote " .. remoteName
	end
	local packed = table.pack(...)
	local ok, a, b, c = pcall(function()
		return remote:InvokeServer(table.unpack(packed, 1, packed.n))
	end)
	elevate()
	if not ok then
		return false, a
	end
	return a, b, c
end

-- Your bank: the plot named by the Plot attribute. Pieces sit in Items, staff,
-- customers and thieves in NPCs.
local function myPlot()
	local name = attr("Plot")
	local plots = Workspace:FindFirstChild("Plots")
	if type(name) ~= "string" or not plots then
		return nil
	end
	return plots:FindFirstChild(name)
end

local function plotFolder(name)
	local plot = myPlot()
	return plot and plot:FindFirstChild(name)
end

-- The game hides pieces you are not looking at by moving them out of Items.
-- They still count: a culled safe or vault floor is still in the bank.
local function plotModels()
	local now = os.clock()
	if STATE._models and now - (STATE._modelsAt or 0) < 1.5 then
		return STATE._models
	end
	local list = {}
	local items = plotFolder("Items")
	if items then
		for _, model in ipairs(items:GetChildren()) do
			table.insert(list, model)
		end
	end
	if typeof(getnilinstances) == "function" then
		local ok, nils = pcall(getnilinstances)
		if ok and type(nils) == "table" then
			for _, inst in ipairs(nils) do
				if typeof(inst) == "Instance" and inst.Name == "SightCull" then
					for _, model in ipairs(inst:GetChildren()) do
						table.insert(list, model)
					end
				end
			end
		end
	end
	STATE._models = list
	STATE._modelsAt = now
	return list
end

local function commaList(value)
	local list = {}
	for item in string.gmatch(tostring(value or ""), "[^,]+") do
		item = item:match("^%s*(.-)%s*$")
		if item ~= "" then
			table.insert(list, item)
		end
	end
	return list
end

-- Money: the game's own Statement page (profit of every service, wages and
-- losses from the last hour of play). Read once a minute.
local money = { nextRead = 0, minutes = 0, income = 0, wages = 0, other = 0, net = nil, wagesPerMin = 0, netPerHour = nil }
local POSITIVE = { sale = true, fee = true, tip = true, earn = true, bonus = true, interest = true, deal = true }
local function readStatement(force)
	if not force and os.clock() < money.nextRead then
		return money
	end
	money.nextRead = os.clock() + 60
	local result = invoke("Statement")
	if type(result) ~= "table" or type(result.rows) ~= "table" then
		return money
	end
	local minutes = math.max(tonumber(result.minutes) or 0, 0.5)
	-- The game's net is sales minus stock cost, plus bounties, minus wages
	-- and theft. Stock orders, building, and campaigns are cash spent, not
	-- part of that net. Counting them as losses made a profitable bank look
	-- like it was losing money.
	local sales, cogs, otherIn, wages, theft = 0, 0, 0, 0, 0
	for key, value in pairs(result.rows) do
		value = tonumber(value) or 0
		local kind = string.match(tostring(key), "^(%a+)") or ""
		if kind == "sale" then
			sales += value
		elseif kind == "cogs" then
			cogs += value
		elseif kind == "in" then
			otherIn += value
		elseif tostring(key) == "run:wages" then
			wages += value
		elseif kind == "run" then
			theft += value
		end
	end
	money.minutes = minutes
	money.income = sales - cogs + otherIn
	money.wages = wages
	money.other = theft
	money.wagesPerMin = wages / minutes
	money.netPerHour = (sales - cogs + otherIn - wages - theft) / minutes * 60
	return money
end
STATE.readStatement = readStatement

-- Cash the hub never spends below: the amount you picked, and at least five
-- minutes of wages so your staff always get paid.
local KEEP_OPTIONS = { "Auto", "$10K", "$100K", "$1M", "$10M", "$100M", "$1B" }
local KEEP_VALUES = { ["$10K"] = 1e4, ["$100K"] = 1e5, ["$1M"] = 1e6, ["$10M"] = 1e7, ["$100M"] = 1e8, ["$1B"] = 1e9 }
local function keepCash()
	local floor = math.max(1000, (money.wagesPerMin or 0) * 5, KEEP_VALUES[STATE.keepCash] or 0)
	-- Auto used to keep only five minutes of wages, about $20K. One campaign
	-- could then spend the whole till and leave nothing to restock gold.
	-- It grows with the bank: about ten minutes of profit, up to $200K. A flat
	-- $200K meant a new bank never spent anything at all.
	if STATE.keepCash == "Auto" then
		local perHour = math.max(tonumber(money.netPerHour) or 0, 0)
		floor = math.max(floor, math.min(200000, perHour / 6))
	end
	return floor
end
local function spendable()
	return cash() - keepCash()
end
STATE.keepCashNow = keepCash

-- Stations ---------------------------------------------------------------------
-- Every desk or machine on your plot: what it sells, how much it holds and its level.
local function stations()
	local list = {}
	local items = plotFolder("Items")
	if not items or not Config or type(Config.Items) ~= "table" then
		return list
	end
	for _, model in ipairs(plotModels()) do
		local id = model:GetAttribute("ItemId")
		local def = id and Config.Items[id]
		local station = type(def) == "table" and def.station
		if type(station) == "table" then
			local stock = tonumber(model:GetAttribute("Stock")) or 0
			local stockBy = {}
			local rawStock = model:GetAttribute("StockBy")
			if type(rawStock) == "string" and rawStock ~= "" then
				local okStock, decoded = pcall(HttpService.JSONDecode, HttpService, rawStock)
				if okStock and type(decoded) == "table" then
					stockBy = decoded
				end
			elseif type(rawStock) == "table" then
				stockBy = rawStock
			end
			local mk = tonumber(model:GetAttribute("Mk")) or 1
			local cap = tonumber(station.cap) or 0
			if type(Config.StationStats) == "function" then
				local ok, info = pcall(Config.StationStats, id, mk)
				if ok and type(info) == "table" and tonumber(info.cap) then
					cap = tonumber(info.cap)
				end
			end
			table.insert(list, {
				model = model,
				id = id,
				name = tostring(def.name or id),
				supply = station.supply,
				staff = station.staff,
				-- Safe deposit boxes are rented out: nothing to stock, but levels still pay.
				rental = station.rental == true and not (type(Config.StationProducts) == "function" and (function()
					local ok, list = pcall(Config.StationProducts, id)
					return ok and type(list) == "table" and #list > 0
				end)()),
				cap = cap,
				stock = stock,
				stockBy = stockBy,
				mk = mk,
				uid = model:GetAttribute("Uid"),
			})
		end
	end
	return list
end
STATE.stations = stations

-- Supplies ---------------------------------------------------------------------
-- Desks only earn while they have stock. The hub orders more of the product
-- that earns the most for each kind of desk, but only products your customers
-- buy (their tier comes from appeal) and your vehicles can carry. A Delivery
-- Driver brings the order to your Loading Dock and Vault Runners fill the desks.
local restock = { nextTry = 0, lastOrder = {}, lastText = "", blocked = {} }

local function ownedVehicles()
	return commaList(attr("Vehicles"))
end

local function canCarry(product)
	if not Fleet or type(Fleet.canCarry) ~= "function" then
		return true
	end
	for _, vehicle in ipairs(ownedVehicles()) do
		local ok, yes = pcall(Fleet.canCarry, vehicle, product)
		if ok and yes then
			return true
		end
	end
	return false
end

local function bestTier()
	local appeal = tonumber(attr("Appeal")) or 0
	local best = 1
	if Config and type(Config.Tiers) == "table" then
		for index, tier in ipairs(Config.Tiers) do
			if appeal >= (tonumber(tier.appeal) or math.huge) then
				best = index
			end
		end
	end
	return best
end

local function productsFor(stationId)
	if not Config or type(Config.StationProducts) ~= "function" then
		return {}
	end
	local ok, list = pcall(Config.StationProducts, stationId)
	return ok and type(list) == "table" and list or {}
end

local function marginOf(product)
	local supply = Config and Config.Supplies and Config.Supplies[product]
	if type(supply) ~= "table" then
		return -math.huge
	end
	return (tonumber(supply.sell) or 0) - (tonumber(supply.buy) or 0)
end

-- Best product this tier can buy. carryOnly skips anything no owned vehicle can bring.
local function bestForTier(stationId, tier, carryOnly)
	local best, bestProfit = nil, -math.huge
	for _, product in ipairs(productsFor(stationId)) do
		local supply = Config.Supplies and Config.Supplies[product]
		if type(supply) == "table" and (tonumber(supply.minTier) or 1) <= tier then
			if not carryOnly or canCarry(product) then
				local profit = marginOf(product)
				if profit > bestProfit then
					best, bestProfit = product, profit
				end
			end
		end
	end
	return best
end

-- Every product a current customer can buy, not just the one with the best
-- margin. Otherwise tellers never stock cash or cashier's checks, and those
-- customers leave wishing the bank sold them.
local function productMix(stationId, carryOnly)
	local appeal = tonumber(attr("Appeal")) or 0
	local maxTier = 1
	if Config and type(Config.TierWeights) == "function" then
		local ok, weights = pcall(Config.TierWeights, appeal)
		if ok and type(weights) == "table" then
			for tier, weight in ipairs(weights) do
				if (tonumber(weight) or 0) > 0 then
					maxTier = tier
				end
			end
		end
	else
		maxTier = bestTier()
	end
	local shares = {}
	local order = {}
	for _, product in ipairs(productsFor(stationId)) do
		local supply = Config.Supplies and Config.Supplies[product]
		local minTier = type(supply) == "table" and (tonumber(supply.minTier) or 1) or 1
		if type(supply) == "table" and minTier <= maxTier and (not carryOnly or canCarry(product)) then
			table.insert(order, product)
		end
	end
	local share = #order > 0 and (1 / #order) or 0
	for _, product in ipairs(order) do
		shares[product] = share
	end
	return order, shares
end

-- Kept for the desk check: the single product with the biggest share.
local function pickProduct(stationId)
	local order, shares = productMix(stationId, true)
	local best, bestShare, anyCarry = nil, -1, false
	for _, product in ipairs(productsFor(stationId)) do
		if canCarry(product) then
			anyCarry = true
		end
	end
	for _, product in ipairs(order) do
		if (shares[product] or 0) > bestShare then
			best, bestShare = product, shares[product]
		end
	end
	return best, anyCarry
end

local function inventory()
	return jsonAttr("Inventory")
end

local function held(inv, products)
	local total = 0
	for _, place in ipairs({ "vault", "dock", "desks", "pending" }) do
		local bucket = type(inv[place]) == "table" and inv[place] or {}
		for _, product in ipairs(products) do
			total += tonumber(bucket[product]) or 0
		end
	end
	return total
end

-- What each kind of desk needs right now.
local function supplyPlan()
	local groups = {}
	for _, st in ipairs(stations()) do
		-- Desks share a group only when they sell the same things. The Trading
		-- Terminal and the Investment Desk both use "securities", and the
		-- terminal's stocks were never ordered.
		local key = tostring(st.supply or st.id) .. ":" .. table.concat(productsFor(st.id), ",")
		local group = groups[key]
		if not st.rental then
			if not group then
				local product, anyCarry = pickProduct(st.id)
				local mix, shares = productMix(st.id, true)
				group = { key = key, name = st.name, stationId = st.id, cap = 0, stock = 0, desks = 0, empty = 0, product = product, mix = mix, shares = shares, anyCarry = anyCarry, products = productsFor(st.id) }
				groups[key] = group
			end
			group.cap += st.cap
			group.stock += st.stock
			group.desks += 1
			if st.stock <= 0 then
				group.empty += 1
			end
		end
	end
	local inv = inventory()
	for _, group in pairs(groups) do
		group.have = held(inv, group.products)
	end
	return groups
end
STATE.supplyPlan = supplyPlan

local function stepRestock(force)
	if not force and (STATE.autoRestock ~= true or os.clock() < restock.nextTry) then
		return 0
	end
	restock.nextTry = os.clock() + 8
	readStatement()
	local ordered = 0
	local notes = {}
	local deskList = stations()
	-- An empty gold counter is what rich customers complain about. Keep the
	-- price of one bar aside before the cheap desks spend the till.
	local goldReserve = 0
	local goldSupply = Config.Supplies and Config.Supplies.gold
	if type(goldSupply) == "table" and held(inventory(), { "gold" }) <= 0 then
		for _, st in ipairs(deskList) do
			if st.id == "bullion" then
				goldReserve = tonumber(goldSupply.buy) or 0
				break
			end
		end
	end
	for key, group in pairs(supplyPlan()) do
		if not group.product then
			if group.empty > 0 and group.anyCarry then
				table.insert(notes, group.name .. ": no product your customers buy yet")
			end
		else
			-- Each product the customer mix wants is ordered on its own, up to
			-- its share of the desks. A cooldown is per product, so one order
			-- does not block the others.
			for _, product in ipairs(group.mix or { group.product }) do
				local share = group.shares and group.shares[product] or 1
				local target = group.cap * 1.5 * share
				-- Cash leaves the desks fast, and ATMs only take cash. Keep a
				-- bigger pile of it than the even split would order.
				if product == "cash" then
					target = math.max(target, group.cap * 0.8)
				end
				local have = held(inventory(), { product })
				-- A full bank can still leave one window empty. Count desks that
				-- sell this product and have none of it, and what is left in the
				-- vault or on the dock for the runners to carry over.
				local reserve = 0
				local invNow = inventory()
				for _, place in ipairs({ "vault", "dock", "pending" }) do
					local bucket = type(invNow[place]) == "table" and invNow[place] or {}
					reserve += tonumber(bucket[product]) or 0
				end
				local missing = 0
				local atmEmpty = false
				for _, st in ipairs(deskList) do
					local sells = false
					for _, sold in ipairs(productsFor(st.id)) do
						if sold == product then
							sells = true
							break
						end
					end
					if sells then
						local onDesk = tonumber(st.stockBy and st.stockBy[product]) or 0
						if onDesk <= 0 then
							missing += 1
						end
						if st.id == "atm" and (tonumber(st.stock) or 0) <= 0 then
							atmEmpty = true
						end
					end
				end
				local waitFor = (have <= 0 or missing > 0) and 40 or 120
				local recent = os.clock() - (restock.lastOrder[product] or -1e9) < waitFor
				-- Don't pile on another order while runners still have this product
				-- waiting on the dock or in the vault.
				-- Empty desks that sell only this (ATMs and cash) need a full
				-- desk's worth on the way. A few crates already coming used to
				-- block every new order while the ATMs sat empty.
				local emptyCap = 0
				for _, st in ipairs(deskList) do
					local list = productsFor(st.id)
					if #list == 1 and list[1] == product and (tonumber(st.stockBy and st.stockBy[product]) or tonumber(st.stock) or 0) <= 0 then
						emptyCap += tonumber(st.cap) or 0
					end
				end
				-- Desks that sell only this one thing (ATMs: cash) can't use what
				-- sits in other desks' drawers, and teller windows grab most of
				-- each cash delivery first. Count only what is on the way plus
				-- their own stock, and keep twice their size coming.
				local single = #group.products == 1
				if single then
					target = group.cap * 2
					have = reserve + group.stock
				end
				local short = (reserve <= 0 and (have < target * 0.6 or missing > 0 or (product == "cash" and atmEmpty)))
					or (emptyCap > 0 and reserve < emptyCap)
					or (single and have < target)
				if share >= 0.02 and short and not recent then
					local supply = Config.Supplies[product]
					local price = tonumber(supply and supply.buy) or 0
					-- Gold bars and the like cost too much to insist on five at once.
					local minQty = price >= 1000 and 1 or 5
					local qty = math.floor(target - have)
					if missing > 0 then
						qty = math.max(qty, minQty, emptyCap - reserve)
					end
					-- Richer customers (high appeal) buy up to 6 things a visit. 25 at a
					-- time left most teller windows and the ATMs empty.
					local maxQty = math.min(300, tonumber(Config.ORDER_MAX) or 100)
					-- Expensive stock (gold, deeds, diamonds) is ordered by what
					-- 30% of the spare cash buys. One bar at a time left the gold
					-- counter, the bank's best desk, almost empty all day.
					if price >= 10000 then
						maxQty = math.max(1, math.min(maxQty, math.floor(spendable() * 0.3 / price)))
					end
					qty = math.clamp(qty, minQty, maxQty)
					local budget = spendable()
					if product ~= "gold" and goldReserve > 0 then
						budget -= goldReserve
					end
					local afford = price > 0 and math.floor(math.max(budget, 0) / price) or qty
					qty = math.min(qty, afford)
					if qty >= minQty then
						local ok, err = invoke("OrderTruck", product, qty)
						if ok then
							restock.lastOrder[product] = os.clock()
							ordered += 1
							stats.orders += 1
							stats.spent += qty * price
							noteActivity("Ordered " .. qty .. " " .. tostring(supply and supply.name or product) .. " for " .. group.name .. " ($" .. shortNumber(qty * price) .. ")")
						elseif type(err) == "string" then
							table.insert(notes, group.name .. ": " .. err)
						end
					elseif price > 0 and afford < minQty then
						table.insert(notes, group.name .. ": waiting for cash")
					end
				end
			end
		end
	end
	restock.lastText = table.concat(notes, "\n")
	return ordered
end
STATE.restockNow = function()
	return stepRestock(true)
end

-- Vehicles: buy the cheapest truck that can carry a product the customer mix
-- wants and nothing owned can bring. Then give it a driver.
local vehiclesJob = { nextTry = 0 }

local function fleetVehicles()
	local list = {}
	if Fleet and type(Fleet.Vehicles) == "table" then
		for id, def in pairs(Fleet.Vehicles) do
			if type(def) == "table" and type(def.cost) == "number" and def.cost > 0 then
				table.insert(list, { id = id, cost = def.cost })
			end
		end
	end
	table.sort(list, function(a, b)
		return a.cost < b.cost
	end)
	return list
end

local function wantedUncarried()
	local wanted = {}
	for _, st in ipairs(stations()) do
		local order = productMix(st.id, false)
		for _, product in ipairs(order) do
			if not canCarry(product) then
				wanted[product] = true
			end
		end
	end
	return wanted
end

local function crates(vehicleId)
	local def = Fleet and Fleet.Vehicles and Fleet.Vehicles[vehicleId]
	return type(def) == "table" and tonumber(def.crates) or 0
end

-- The trucks worth driving: the ones that carry the most, one per driver.
-- Drivers left over used to be moved from truck to truck every 25 seconds,
-- which dropped deliveries halfway and pulled the Mobile Branch driver off.
local function wantedTrucks(driverCount)
	local list = {}
	for _, id in ipairs(ownedVehicles()) do
		if crates(id) > 0 then
			table.insert(list, id)
		end
	end
	table.sort(list, function(a, b)
		return crates(a) > crates(b)
	end)
	local wanted = {}
	for index = 1, math.min(driverCount, #list) do
		wanted[list[index]] = true
	end
	return wanted
end

local function driverPool()
	local all = {}
	local npcs = plotFolder("NPCs")
	for _, npc in ipairs(npcs and npcs:GetChildren() or {}) do
		if npc:GetAttribute("StaffKind") == "delivery_driver" and npc:GetAttribute("StaffId") then
			table.insert(all, npc)
		end
	end
	return all
end

local function assignIdleDriver(vehicleId)
	local all = driverPool()
	local haulers = 0
	for _, npc in ipairs(all) do
		if not npc:GetAttribute("BranchCrew") then
			haulers += 1
		end
	end
	local wanted = wantedTrucks(haulers)
	if not wanted[vehicleId] then
		return false
	end
	-- Only a driver on leave, with no truck, or on a truck nobody needs.
	local pick
	for _, npc in ipairs(all) do
		local current = tostring(npc:GetAttribute("Vehicle") or "")
		if not npc:GetAttribute("BranchCrew") and (current == "" or not wanted[current] or npc:GetAttribute("OnLeave") == true) then
			pick = npc
			break
		end
	end
	if not pick then
		return false
	end
	if pick:GetAttribute("OnLeave") == true then
		STATE.setLeave("delivery_driver", pick, false)
		task.wait(0.4)
	end
	local ok = invoke("AssignDriverVehicle", pick:GetAttribute("StaffId"), vehicleId)
	return ok == true
end

-- Mobile Branch: a van that sets up on a busy street and earns on its own.
-- It needs one Delivery Driver and one Teller, and only earns while both ride
-- it (a teller pulled off for leave or a desk left it earning nothing).
-- It can't be sold back, so it is only bought from plenty of spare cash.
local branchJob = { nextTry = 0, lastText = "" }
function STATE.stepBranch(force)
	if not force and (STATE.autoVehicles ~= true or os.clock() < branchJob.nextTry) then
		return 0
	end
	branchJob.nextTry = os.clock() + 15
	local def = Fleet and Fleet.Vehicles and Fleet.Vehicles.mobile_branch
	if type(def) ~= "table" then
		return 0
	end
	-- It earns about $27K an hour and takes one of only four drivers. With a
	-- truck for every driver, that driver brings in far more by hauling stock
	-- (an idle box truck left the ATMs empty), so the van stays parked.
	local trucks = 0
	for _, id in ipairs(ownedVehicles()) do
		if crates(id) > 0 then
			trucks += 1
		end
	end
	local driverDef = Config.Employees and Config.Employees.delivery_driver
	local maxDrivers = tonumber(type(driverDef) == "table" and driverDef.max) or 4
	local owned = table.find(ownedVehicles(), "mobile_branch") ~= nil
	if trucks >= maxDrivers then
		local npcs = plotFolder("NPCs")
		local freed = 0
		for _, npc in ipairs(npcs and npcs:GetChildren() or {}) do
			local kind = npc:GetAttribute("StaffKind")
			if npc:GetAttribute("BranchCrew") and kind and npc:GetAttribute("StaffId") then
				if invoke("AssignBranchCrew", kind, npc:GetAttribute("StaffId"), false) then
					freed += 1
				end
			end
		end
		if freed > 0 then
			noteActivity("Parked the Mobile Branch: its driver hauls stock in a truck instead")
		end
		branchJob.lastText = owned and "Mobile Branch parked: every driver is on a truck (that earns more)" or "Mobile Branch: skipped, every driver is on a truck"
		return 0
	end
	if not owned then
		local cost = tonumber(def.cost) or math.huge
		if cost > spendable() * 0.15 then
			branchJob.lastText = "Mobile Branch: buys it at $" .. shortNumber(cost / 0.15) .. " spare cash"
			return 0
		end
		local ok = invoke("BuyVehicle", "mobile_branch")
		task.wait(0.6)
		if not (ok or table.find(ownedVehicles(), "mobile_branch")) then
			return 0
		end
		stats.spent += cost
		noteActivity("Bought a Mobile Branch ($" .. shortNumber(cost) .. ")")
	end
	local npcs = plotFolder("NPCs")
	local crew, driverOk = {}, false
	for _, npc in ipairs(npcs and npcs:GetChildren() or {}) do
		local kind = npc:GetAttribute("StaffKind")
		if npc:GetAttribute("BranchCrew") and kind then
			crew[kind] = npc
		end
	end
	-- A crew driver who lost the van (it can be handed to a truck) gets it back.
	local driver = crew.delivery_driver
	if driver and tostring(driver:GetAttribute("Vehicle") or "") ~= "mobile_branch" then
		invoke("AssignBranchCrew", "delivery_driver", driver:GetAttribute("StaffId"), true)
	end
	for _, kind in ipairs({ "delivery_driver", "teller" }) do
		if not crew[kind] then
			-- Take the worker doing the least: on leave first, then idle, and
			-- for drivers the one on the smallest truck.
			local best, bestScore
			for _, npc in ipairs(npcs and npcs:GetChildren() or {}) do
				if npc:GetAttribute("StaffKind") == kind and npc:GetAttribute("StaffId") then
					local status = string.lower(tostring(npc:GetAttribute("Status") or ""))
					local score = npc:GetAttribute("OnLeave") == true and 0 or (status:find("break") or status:find("waiting")) and 1e3 or 1e6
					if kind == "delivery_driver" then
						score += crates(tostring(npc:GetAttribute("Vehicle") or ""))
					end
					if not bestScore or score < bestScore then
						best, bestScore = npc, score
					end
				end
			end
			if best then
				if best:GetAttribute("OnLeave") == true then
					STATE.setLeave(kind, best, false)
					task.wait(0.4)
				end
				local ok = invoke("AssignBranchCrew", kind, best:GetAttribute("StaffId"), true)
				if ok then
					noteActivity("Put a " .. (kind == "teller" and "Teller" or "Delivery Driver") .. " on the Mobile Branch")
				end
			end
		end
	end
	branchJob.lastText = "Mobile Branch is out earning"
	return 1
end

function STATE.stepVehicles(force)
	if not force and (STATE.autoVehicles ~= true or os.clock() < vehiclesJob.nextTry) then
		return 0
	end
	vehiclesJob.nextTry = os.clock() + 25
	local assigned = {}
	for _, id in ipairs(commaList(attr("DriverVehicle"))) do
		assigned[id] = true
	end
	for _, id in ipairs(ownedVehicles()) do
		if not assigned[id] and id ~= "mobile_branch" then
			assignIdleDriver(id)
		end
	end
	local wanted = wantedUncarried()
	local need = false
	for _ in pairs(wanted) do
		need = true
		break
	end
	if not need then
		return 0
	end
	local owned = {}
	for _, id in ipairs(ownedVehicles()) do
		owned[id] = true
	end
	local budget = spendable() * 0.25
	for _, vehicle in ipairs(fleetVehicles()) do
		if not owned[vehicle.id] and vehicle.cost <= budget then
			local carries = false
			for product in pairs(wanted) do
				local ok, yes = pcall(Fleet.canCarry, vehicle.id, product)
				if ok and yes then
					carries = true
					break
				end
			end
			if carries then
				local ok, err = invoke("BuyVehicle", vehicle.id)
				if ok then
					noteActivity("Bought a " .. vehicle.id .. " ($" .. shortNumber(vehicle.cost) .. ")")
					task.wait(0.5)
					assignIdleDriver(vehicle.id)
					return 1
				elseif type(err) == "string" then
					noteActivity("Vehicle: " .. err)
				end
				return 0
			end
		end
	end
	return 0
end

-- Decorations: raise appeal with the best appeal per dollar, inside the bank,
-- off the customer path, and never more than half of spendable cash.
local decorJob = { nextTry = 0 }

local function itemLocked(id, item)
	local level = tonumber(attr("Level")) or 1
	if (tonumber(item.level) or 1) > level then
		return true
	end
	if item.pass or item.pack then
		local Shop = gameModule(Shared, "Shop")
		if Shop and type(Shop.ownsItem) == "function" then
			local ok, owns = pcall(Shop.ownsItem, LocalPlayer, item)
			if not ok or owns ~= true then
				return true
			end
		else
			return true
		end
	end
	return false
end

local function decorCandidates()
	local list = {}
	if not Config or type(Config.Items) ~= "table" then
		return list
	end
	local ownedGroup = {}
	local items = plotFolder("Items")
	for _, model in ipairs(items and items:GetChildren() or {}) do
		local id = model:GetAttribute("ItemId")
		local def = id and Config.Items[id]
		if type(def) == "table" then
			local group = def.decayAs or id
			ownedGroup[group] = (ownedGroup[group] or 0) + 1
		end
	end
	for id, item in pairs(Config.Items) do
		if type(item) == "table" and item.layer == "object" and (tonumber(item.appeal) or 0) > 0 then
			local cost = type(Config.ItemCost) == "function" and tonumber(Config.ItemCost(id)) or tonumber(item.cost)
			if cost and cost > 0 and not itemLocked(id, item) then
				local group = item.decayAs or id
				local appeal = (tonumber(item.appeal) or 0) * (0.85 ^ (ownedGroup[group] or 0))
				table.insert(list, { id = id, cost = cost, appeal = appeal, score = appeal / cost })
			end
		end
	end
	table.sort(list, function(a, b)
		return a.score > b.score
	end)
	return list
end

local function frontWallGz(plot)
	local base = plot and plot:FindFirstChild("Base")
	local items = plot and plot:FindFirstChild("Items")
	if not base or not items or not Config then
		return 17
	end
	local origin = base.Position - base.Size / 2
	local front = math.huge
	for _, model in ipairs(items:GetChildren()) do
		local id = model:GetAttribute("ItemId")
		local def = id and Config.Items[id]
		if type(def) == "table" and def.layer == "edge" then
			local gz = math.floor((model:GetPivot().Position.Z - origin.Z) / 4)
			if gz < front then
				front = gz
			end
		end
	end
	return front < math.huge and front or 17
end

local function blockedCells(plot)
	local blocked = {}
	local base = plot:FindFirstChild("Base")
	local items = plot:FindFirstChild("Items")
	if not base or not items or not Config then
		return blocked
	end
	local origin = base.Position - base.Size / 2
	local function mark(gx, gz, radius)
		for dx = -radius, radius do
			for dz = -radius, radius do
				blocked[(gx + dx) .. "," .. (gz + dz)] = true
			end
		end
	end
	for _, model in ipairs(items:GetChildren()) do
		local id = model:GetAttribute("ItemId")
		local def = id and Config.Items[id]
		if type(def) == "table" and def.layer ~= "object" and def.layer ~= "floor" and def.layer ~= "roof" and def.layer ~= "ceiling" then
			local p = model:GetPivot().Position
			mark(math.floor((p.X - origin.X) / 4), math.floor((p.Z - origin.Z) / 4), 2)
		end
	end
	local npcs = plot:FindFirstChild("NPCs")
	for _, npc in ipairs(npcs and npcs:GetChildren() or {}) do
		if npc.Name == "Customer" then
			local root = npc:FindFirstChild("HumanoidRootPart")
			if root then
				local p = root.Position
				mark(math.floor((p.X - origin.X) / 4), math.floor((p.Z - origin.Z) / 4), 1)
			end
		end
	end
	return blocked
end

-- After the fixed layout: every new kind of decoration adds its full appeal
-- (the same kind again adds 15% less each time), so this adds kinds you don't
-- have yet, best appeal per dollar first: wall decor on the side walls, lights
-- on the ceiling, and one-tile showpieces against the side walls. Appeal 1500
-- brings in every Billionaire customer; past that it still brings more
-- customers, so it keeps going while it is cheap, up to 3000.
local extraDecor = { busy = false, learned = {}, failed = {}, nextTry = 0, text = "" }
STATE.extraDecor = extraDecor
local function decorPlace(items, Grid, id, gx, gz, rot)
	local target = nil
	pcall(function()
		target = Grid.buildTarget(items, id, gx, gz, rot, 0)
	end)
	local ok, err = invoke("PlaceItem", attr("BuildSeat"), id, gx, gz, rot, nil, 0, nil, target)
	return ok == true, err
end
local function runExtraDecor(items, Grid, cells, budget)
	local appeal = tonumber(attr("Appeal")) or 0
	if appeal >= 3000 then
		extraDecor.text = "Appeal " .. appeal .. ": decorated"
		return
	end
	local minGx, maxGx = math.huge, -math.huge
	for _, cell in ipairs(cells) do
		minGx = math.min(minGx, cell.gx)
		maxGx = math.max(maxGx, cell.gx)
	end
	if minGx == math.huge then
		return
	end
	local clientCount = {}
	for _, model in ipairs(items:GetChildren()) do
		local id = model:GetAttribute("ItemId")
		local def = id and Config.Items[id]
		if type(def) == "table" then
			local group = def.decayAs or id
			clientCount[group] = (clientCount[group] or 0) + 1
		end
	end
	local list = {}
	for id, item in pairs(Config.Items) do
		local base = tonumber(item.appeal) or 0
		local w, d = tonumber(item.w) or 1, tonumber(item.d) or 1
		local kind = nil
		if item.layer == "mount" and w == 1 and d == 1 then
			kind = "mount"
		elseif item.layer == "ceiling" and item.sub == "Lighting" and w <= 2 and d <= 2 then
			kind = "ceiling"
		elseif item.layer == "object" and not item.station and ((w == 1 and d == 1 and (item.sub == "Showpieces" or item.sub == "Furniture"))
			or (item.sub == "Showpieces" and w <= 2 and d <= 2)) then
			-- The server refuses a piece that blocks the way to a desk.
			kind = "floor"
		end
		if kind and base > 0 and not itemLocked(id, item) then
			local cost = type(Config.ItemCost) == "function" and tonumber(Config.ItemCost(id)) or tonumber(item.cost)
			local group = item.decayAs or id
			local have = math.max(clientCount[group] or 0, extraDecor.learned[group] or 0)
			local gain = base * (0.85 ^ have)
			if cost and cost > 0 and cost <= budget and gain / cost >= 0.002 then
				table.insert(list, { id = id, kind = kind, group = group, have = have, gain = gain, cost = cost, w = w })
			end
		end
	end
	-- Biggest appeal first (all of these are cheap for what they add), so the
	-- bank gets there in a few pieces instead of hundreds of tiny ones.
	table.sort(list, function(a, b)
		return a.gain > b.gain
	end)
	-- Try the best pieces first; one with no room left is skipped for the next.
	local tries = 0
	for index = 1, #list do
		local pick = list[index]
		local spots = {}
		for _, cell in ipairs(cells) do
			if pick.kind == "ceiling" then
				table.insert(spots, { cell.gx, cell.gz, 0 })
			elseif cell.gx == minGx then
				table.insert(spots, { cell.gx, cell.gz, pick.kind == "mount" and 3 or 0 })
			elseif cell.gx == maxGx then
				table.insert(spots, { cell.gx - (pick.kind == "floor" and pick.w > 1 and 1 or 0), cell.gz, pick.kind == "mount" and 1 or 0 })
			end
		end
		if tries >= 4 then
			break
		end
		for _, spot in ipairs(spots) do
			local key = pick.kind .. ":" .. pick.w .. ":" .. spot[1] .. "," .. spot[2]
			if not extraDecor.failed[key] then
				local okFree, free = pcall(Grid.isFree, items, pick.id, spot[1], spot[2], spot[3], nil, 0, nil)
				if okFree and free then
					tries += 1
					local before = tonumber(attr("Appeal")) or 0
					local ok, err = decorPlace(items, Grid, pick.id, spot[1], spot[2], spot[3])
					task.wait(1.6) -- the server says "Slow down" to quick placements
					if ok then
						local after = tonumber(attr("Appeal")) or before
						-- The appeal it really added says how many of its kind you already had.
						local got = after - before
						local had = pick.have
						if got <= 0.5 then
							had = pick.have + 3
						elseif got < pick.gain * 0.9 then
							had = math.max(pick.have + 1, math.floor(math.log(got / (pick.gain / 0.85 ^ pick.have)) / math.log(0.85) + 0.5))
						end
						extraDecor.learned[pick.group] = had + 1
						extraDecor.failed[key] = true
						stats.spent += pick.cost
						noteActivity("Decorated: " .. tostring(Config.Items[pick.id].name or pick.id) .. " (+" .. math.floor(got) .. " appeal)")
						extraDecor.text = "Appeal " .. after
						return
					end
					if type(err) == "string" and err:lower():find("slow down") then
						task.wait(3)
					else
						extraDecor.failed[key] = pick.id .. ": " .. tostring(err)
					end
					if tries >= 4 then
						break
					end
				end
			end
		end
	end
	-- Pieces get moved and desks come and go: look at every spot again later.
	if tries == 0 then
		extraDecor.failed = {}
		extraDecor.nextTry = os.clock() + 120
	end
end

function STATE.stepDecor(force)
	if not force and (STATE.autoDecor ~= true or os.clock() < decorJob.nextTry) then
		return 0
	end
	decorJob.nextTry = os.clock() + 2
	-- Desks first: decor only once the bank has a few desks earning.
	if #stations() < 3 then
		return 0
	end
	local plot = myPlot()
	local items = plot and plot:FindFirstChild("Items")
	local Grid = gameModule(Shared, "Grid")
	if not plot or not items or not Grid then
		return 0
	end
	local budget = spendable() * 0.5
	local cells = {}
	local doorGz = frontWallGz(plot)
	local backGz = doorGz
	for _, model in ipairs(items:GetChildren()) do
		local id = model:GetAttribute("ItemId")
		if (id == "wall" or id == "wall_window") and model:GetAttribute("R") == 2 then
			local gz = model:GetAttribute("Gz")
			if type(gz) == "number" and gz > backGz then
				backGz = gz
			end
		end
	end
	for _, model in ipairs(items:GetChildren()) do
		local id = model:GetAttribute("ItemId")
		if id == "floor_marble" or id == "floor_wood" then
			local gx, gz = model:GetAttribute("Gx"), model:GetAttribute("Gz")
			if type(gx) == "number" and type(gz) == "number" and gz > doorGz + 1 and gz < backGz then
				table.insert(cells, { gx = gx, gz = gz })
			end
		end
	end
	local function decorCount()
		local n = 0
		for _, model in ipairs(items:GetChildren()) do
			local id = model:GetAttribute("ItemId")
			local def = id and Config.Items[id]
			if type(def) == "table" and def.layer == "object" and (tonumber(def.appeal) or 0) > 0 then
				n += 1
			end
		end
		return n
	end
	-- Keep one bank layout: queue, lounge, side plants, ceiling lights.
	-- Random appeal pieces made the hall look dumped together.
	local layout = {
		{ "rope_barrier", 22, 20 }, { "rope_barrier", 23, 20 }, { "rope_barrier", 24, 20 },
		{ "rope_barrier", 25, 20 }, { "rope_barrier", 26, 20 }, { "rope_barrier", 27, 20 },
		{ "rope_barrier", 20, 31 }, { "rope_barrier", 21, 31 }, { "rope_barrier", 22, 31 },
		{ "rope_barrier", 23, 31 }, { "rope_barrier", 24, 31 }, { "rope_barrier", 25, 31 },
		{ "rope_barrier", 26, 31 }, { "rope_barrier", 27, 31 },
		{ "rug", 20, 28 }, { "rug", 23, 28 }, { "rug", 26, 28 },
		{ "coffee_table", 20, 28 }, { "coffee_table", 23, 28 }, { "coffee_table", 26, 28 },
		{ "sofa", 20, 29 }, { "sofa", 23, 29 }, { "sofa", 26, 29 },
		{ "plant", 19, 28 }, { "plant", 28, 28 },
		{ "chandelier", 23, 24 }, { "chandelier", 23, 30 },
		{ "aquarium", 27, 30 },
		{ "bank_clock", 27, 18 }, { "coin_sculpture", 19, 18 },
		{ "floor_lamp", 19, 34 },
		-- One of each, so appeal can reach the jewelry lounge and the gold counter.
		{ "statue", 21, 27 },
		{ "chandelier_atrium", 20, 32 },
		{ "grand_chandelier", 26, 32 },
	}
	local placed = 0
	for _, piece in ipairs(layout) do
		if placed >= 4 then
			break
		end
		local id, gx, gz = piece[1], piece[2], piece[3]
		local cost = type(Config.ItemCost) == "function" and tonumber(Config.ItemCost(id)) or 0
		local have = false
		for _, model in ipairs(plotModels()) do
			if model:GetAttribute("ItemId") == id and model:GetAttribute("Gx") == gx and model:GetAttribute("Gz") == gz then
				have = true
				break
			end
		end
		if not have and cost and cost <= budget and cost <= spendable() then
			local okFree, free = pcall(Grid.isFree, items, id, gx, gz, 0, nil, 0, nil)
			if okFree and free then
				local target = nil
				pcall(function()
					target = Grid.buildTarget(items, id, gx, gz, 0, 0)
				end)
				local before = decorCount()
				invoke("PlaceItem", attr("BuildSeat"), id, gx, gz, 0, nil, 0, nil, target)
				task.wait(0.15)
				if decorCount() > before or id == "rug" or id == "chandelier" or id == "rope_barrier" then
					local now = false
					for _, model in ipairs(items:GetChildren()) do
						if model:GetAttribute("ItemId") == id and model:GetAttribute("Gx") == gx and model:GetAttribute("Gz") == gz then
							now = true
							break
						end
					end
					if now then
						placed += 1
						budget -= cost
						noteActivity("Placed " .. id .. " in the bank layout")
					end
				end
			end
		end
	end
	if placed == 0 and not extraDecor.busy and os.clock() >= extraDecor.nextTry then
		extraDecor.busy = true
		extraDecor.nextTry = os.clock() + 4
		local budgetNow = math.min(budget, spendable() * 0.3)
		task.spawn(function()
			pcall(runExtraDecor, items, Grid, cells, budgetNow)
			extraDecor.busy = false
		end)
	end
	return placed
end

-- Grow the teller hall backward onto land you already own, and buy the next
-- touching chunk when the hall reaches the edge. The front doors stay put.
local growJob = { nextTry = 0, lastText = "" }

local function itemAt(items, id, gx, gz)
	for _, model in ipairs(items:GetChildren()) do
		if model:GetAttribute("ItemId") == id and model:GetAttribute("Gx") == gx and model:GetAttribute("Gz") == gz then
			return model
		end
	end
	return nil
end

local function placePiece(items, Grid, id, gx, gz, rot)
	if itemAt(items, id, gx, gz) then
		return true
	end
	local okFree, free = pcall(Grid.isFree, items, id, gx, gz, rot, nil, 0, nil)
	if not okFree or not free then
		return false
	end
	local target = nil
	pcall(function()
		target = Grid.buildTarget(items, id, gx, gz, rot, 0)
	end)
	local before = #items:GetChildren()
	invoke("PlaceItem", attr("BuildSeat"), id, gx, gz, rot, nil, 0, nil, target)
	task.wait(0.15)
	return #items:GetChildren() > before or itemAt(items, id, gx, gz) ~= nil
end

local function hallBack(items)
	local back = nil
	for _, model in ipairs(items:GetChildren()) do
		local id = model:GetAttribute("ItemId")
		if (id == "wall" or id == "wall_window") and model:GetAttribute("R") == 2 then
			local gz = model:GetAttribute("Gz")
			local gx = model:GetAttribute("Gx")
			if type(gz) == "number" and type(gx) == "number" and gx >= 17 and gx <= 28 then
				if not back or gz > back then
					back = gz
				end
			end
		end
	end
	return back
end

local function chunkOwned(gx, gz)
	if not Config or type(Config.ChunkOf) ~= "function" or type(Config.ParseChunks) ~= "function" then
		return false
	end
	local ok, cx, cz = pcall(Config.ChunkOf, gx, gz)
	if not ok then
		return false
	end
	local owned = Config.ParseChunks(attr("Chunks"))
	return type(owned) == "table" and owned[tostring(cx) .. "," .. tostring(cz)] == true, cx, cz
end

local function buyTouchingLand(cx, cz)
	if type(cx) ~= "number" or type(cz) ~= "number" then
		return false
	end
	if not Config.ChunkBuyable(cx, cz) then
		return false
	end
	if Config.ChunkGamepass(cx, cz) and not Config.GAMEPASS_LAND_LIVE then
		return false
	end
	local owned = Config.ParseChunks(attr("Chunks"))
	local touches = owned[tostring(cx - 1) .. "," .. tostring(cz)] or owned[tostring(cx + 1) .. "," .. tostring(cz)] or owned[tostring(cx) .. "," .. tostring(cz - 1)] or owned[tostring(cx) .. "," .. tostring(cz + 1)]
	if not touches then
		return false
	end
	local bought = tonumber(attr("ChunksBought")) or 0
	local cost = type(Config.ChunkCost) == "function" and tonumber(Config.ChunkCost(bought)) or nil
	if not cost or cost > spendable() then
		growJob.lastText = "Next land costs $" .. shortNumber(cost or 0)
		return false
	end
	local before = tostring(attr("Chunks") or "")
	invoke("BuyLand", attr("BuildSeat"), cx, cz, before)
	task.wait(0.4)
	if tostring(attr("Chunks") or "") ~= before then
		stats.spent += cost
		noteActivity("Bought land " .. cx .. "," .. cz .. " ($" .. shortNumber(cost) .. ")")
		growJob.lastText = "Bought land " .. cx .. "," .. cz
		return true
	end
	return false
end

function STATE.stepGrow(force)
	if not force and (STATE.autoGrow ~= true or os.clock() < growJob.nextTry) then
		return 0
	end
	growJob.nextTry = os.clock() + 3
	-- A new bank needs desks before a bigger room: walls, floors and roofs are
	-- paid for piece by piece and used to eat the whole till.
	if spendable() < 50000 then
		growJob.lastText = "Grows the hall once you have $50K to spare"
		return 0
	end
	local plot = myPlot()
	local items = plot and plot:FindFirstChild("Items")
	local Grid = gameModule(Shared, "Grid")
	if not plot or not items or not Grid or not Config then
		return 0
	end
	local back = hallBack(items)
	if not back then
		growJob.lastText = "Could not find the back wall"
		return 0
	end
	-- Grow back to the last row of land you can buy with cash (row 55; the
	-- row after is Robux-only land). At 44 the hall ran out of room for a
	-- 3rd gold counter while the two it had were busy all the time.
	local maxBack = 55
	if back >= maxBack then
		-- Keep the side walls closed even after the hall stops growing.
		local repaired = 0
		for gz = 26, back - 1 do
			if not itemAt(items, "wall", 16, gz) and placePiece(items, Grid, "wall", 16, gz, 1) then
				repaired += 1
			end
			if not itemAt(items, "wall", 29, gz) and placePiece(items, Grid, "wall", 29, gz, 3) then
				repaired += 1
			end
		end
		growJob.lastText = repaired > 0 and "Closed a gap in the hall wall" or "Teller hall is expanded"
		return repaired
	end
	local target = math.min(maxBack, back + 6)
	local placed = 0
	local function need(gx, gz)
		local owned, cx, cz = chunkOwned(gx, gz)
		if owned then
			return true
		end
		buyTouchingLand(cx, cz)
		return chunkOwned(gx, gz)
	end
	-- A roof on the wall line can knock a back-wall piece out. Put the wall back
	-- before doing anything else.
	for gx = 17, 28 do
		if not itemAt(items, "wall", gx, back) and not itemAt(items, "wall_window", gx, back) then
			local roof = itemAt(items, "roof", gx, back)
			if roof then
				invoke("RemoveItem", attr("BuildSeat"), roof:GetAttribute("Uid"))
				task.wait(0.12)
			end
			placePiece(items, Grid, "wall", gx, back, 2)
			growJob.lastText = "Closing the back wall"
			return 1
		end
	end
	-- Floors and roofs go behind the current back wall, never on the wall line.
	for gz = back + 1, target - 1 do
		for gx = 17, 28 do
			if placed >= 16 then
				return placed
			end
			if need(gx, gz) then
				if not itemAt(items, "floor_marble", gx, gz) and not itemAt(items, "floor_wood", gx, gz) then
					if placePiece(items, Grid, "floor_marble", gx, gz, 0) then
						placed += 1
					end
				end
				if not itemAt(items, "roof", gx, gz) then
					if placePiece(items, Grid, "roof", gx, gz, 0) then
						placed += 1
					end
				end
			end
		end
		if need(16, gz) and not itemAt(items, "wall", 16, gz) and placePiece(items, Grid, "wall", 16, gz, 1) then
			placed += 1
		end
		if need(29, gz) and not itemAt(items, "wall", 29, gz) then
			if placePiece(items, Grid, "wall", 29, gz, 3) then
				placed += 1
			end
		end
		if not itemAt(items, "wall", 20, gz) and placePiece(items, Grid, "wall", 20, gz, 1) then
			placed += 1
		end
	end
	for gx = 17, 28 do
		if need(gx, target) then
			if placePiece(items, Grid, "wall", gx, target, 2) then
				placed += 1
			end
		end
	end
	-- Open the old back wall only after the new shell is closed.
	local closed = true
	for gx = 17, 28 do
		if not itemAt(items, "wall", gx, target) then
			closed = false
		end
	end
	if closed and target > back then
		for _, model in ipairs(items:GetChildren()) do
			local id = model:GetAttribute("ItemId")
			if (id == "wall" or id == "wall_window") and model:GetAttribute("Gz") == back and model:GetAttribute("R") == 2 then
				local gx = model:GetAttribute("Gx")
				if type(gx) == "number" and gx >= 17 and gx <= 28 then
					invoke("RemoveItem", attr("BuildSeat"), model:GetAttribute("Uid"))
					task.wait(0.12)
					placed += 1
				end
			end
		end
		noteActivity("Expanded the teller hall")
		growJob.lastText = "Teller hall back wall is now at " .. target
		-- The old wall line is inside the hall now, so floor and roof it.
		for gx = 17, 28 do
			if not itemAt(items, "floor_marble", gx, back) and not itemAt(items, "floor_wood", gx, back) then
				placePiece(items, Grid, "floor_marble", gx, back, 0)
			end
			if not itemAt(items, "roof", gx, back) then
				placePiece(items, Grid, "roof", gx, back, 0)
			end
		end
	else
		growJob.lastText = "Expanding the teller hall"
	end
	return placed
end

-- More teller windows, so the extra hall space actually serves customers.
local deskJob = { nextTry = 0 }

function STATE.stepDesks(force)
	if not force and (STATE.autoGrow ~= true or os.clock() < deskJob.nextTry) then
		return 0
	end
	deskJob.nextTry = os.clock() + 4
	local plot = myPlot()
	local items = plot and plot:FindFirstChild("Items")
	local Grid = gameModule(Shared, "Grid")
	if not items or not Grid then
		return 0
	end
	local tellers = 0
	for _, model in ipairs(items:GetChildren()) do
		if model:GetAttribute("ItemId") == "teller" then
			tellers += 1
		end
	end
	if tellers >= 8 then
		return 0
	end
	local cost = type(Config.ItemCost) == "function" and tonumber(Config.ItemCost("teller")) or 300
	if not cost or cost > spendable() then
		return 0
	end
	local back = hallBack(items) or 26
	-- Two straight rows, same columns, with a lane in front of each.
	local slots = {
		{ 20, 22 }, { 22, 22 }, { 24, 22 }, { 26, 22 },
		{ 20, 33 }, { 22, 33 }, { 24, 33 }, { 26, 33 },
	}
	for _, slot in ipairs(slots) do
		local gx, gz = slot[1], slot[2]
		if gz < back then
			local have = false
			for _, model in ipairs(items:GetChildren()) do
				if model:GetAttribute("ItemId") == "teller" and model:GetAttribute("Gx") == gx and model:GetAttribute("Gz") == gz then
					have = true
					break
				end
			end
			if not have then
				local okFree, free = pcall(Grid.isFree, items, "teller", gx, gz, 0, nil, 0, nil)
				if okFree and free then
					local target = nil
					pcall(function()
						target = Grid.buildTarget(items, "teller", gx, gz, 0, 0)
					end)
					invoke("PlaceItem", attr("BuildSeat"), "teller", gx, gz, 0, nil, 0, nil, target)
					task.wait(0.2)
					local now = 0
					for _, piece in ipairs(items:GetChildren()) do
						if piece:GetAttribute("ItemId") == "teller" then
							now += 1
						end
					end
					if now > tellers then
						stats.spent += cost
						noteActivity("Placed a teller window")
						return 1
					end
				end
			end
		end
	end
	return 0
end

-- Customers wish for services the bank does not offer. Place one desk for each
-- service their appeal has unlocked, and hire the worker that desk needs.
local serviceJob = { nextTry = 0 }

-- How busy each kind of desk is: stock sold per second against the most it
-- can serve. A desk that sells flat out has customers waiting in line.
local busyJob = { last = {}, sold = {}, since = os.clock(), extra = {}, text = "" }
STATE.busyJob = busyJob
function STATE.trackBusy()
	local now = os.clock()
	local seenTypes, mkOf = {}, {}
	for _, st in ipairs(stations()) do
		local key = st.uid
		if key then
			local before = busyJob.last[key]
			if before and st.stock < before then
				busyJob.sold[st.id] = (busyJob.sold[st.id] or 0) + (before - st.stock)
			end
			busyJob.last[key] = st.stock
			seenTypes[st.id] = (seenTypes[st.id] or 0) + 1
			mkOf[st.id] = st.mk
			if st.stock <= 0 then
				busyJob.emptySeen = busyJob.emptySeen or {}
				busyJob.emptySeen[st.id] = true
			end
		end
	end
	local window = now - busyJob.since
	if window < 180 then
		return
	end
	local lines = {}
	for id, count in pairs(seenTypes) do
		local okStats, info = pcall(Config.StationStats, id, mkOf[id] or 1)
		local per = okStats and type(info) == "table" and tonumber(info.time) or nil
		local def = Config.Items[id]
		-- Self-serve machines count too: at the 60-customer cap, someone
		-- queuing at a maxed Crypto Kiosk holds a slot a gold buyer could use.
		local single = type(def) == "table" and type(def.station) == "table" and def.station.staff ~= "teller"
		if per and per > 0 and single then
			local load = (busyJob.sold[id] or 0) / (window / per * count)
			local wasEmpty = busyJob.emptySeen and busyJob.emptySeen[id]
			if load >= 0.9 and not wasEmpty and count < 3 then
				busyJob.extra[id] = count
				table.insert(lines, tostring(def.name or id) .. " is busy all the time: adding another")
			end
		end
	end
	busyJob.text = table.concat(lines, "\n")
	busyJob.sold, busyJob.emptySeen, busyJob.since = {}, {}, now
end

function STATE.stepServices(force)
	if not force and (STATE.autoGrow ~= true or os.clock() < serviceJob.nextTry) then
		return 0
	end
	serviceJob.nextTry = os.clock() + 6
	local plot = myPlot()
	local items = plot and plot:FindFirstChild("Items")
	local Grid = gameModule(Shared, "Grid")
	if not items or not Grid or not Config or type(Config.Services) ~= "table" then
		return 0
	end
	local appeal = tonumber(attr("Appeal")) or 0
	local models = plotModels()
	local have = {}
	for _, model in ipairs(models) do
		local id = model:GetAttribute("ItemId")
		if id then
			have[id] = (have[id] or 0) + 1
		end
	end
	-- A safe on the vault door traps the runners inside, and withdrawals stop.
	local doorGx, doorGz
	for _, model in ipairs(models) do
		if model:GetAttribute("ItemId") == "vault_door" then
			doorGx = tonumber(model:GetAttribute("Gx"))
			doorGz = tonumber(model:GetAttribute("Gz"))
		end
	end
	if doorGx and doorGz then
		for _, model in ipairs(models) do
			if model:GetAttribute("ItemId") == "safe_deposit" and tonumber(model:GetAttribute("Gz")) == doorGz then
				invoke("RemoveItem", attr("BuildSeat"), model:GetAttribute("Uid"))
				noteActivity("Took a safe off the vault door so runners can get out")
				return 1
			end
		end
	end
	-- A gold counter and a jewelry lounge both need a wealth advisor.
	local advisors = tonumber(attr("Emp_advisor")) or 0
	if (have.bullion or have.lounge) and advisors < 2 and spendable() > 5000 then
		invoke("Hire", "advisor", math.random(1, 1000000))
	end
	local wanted = {
		{ service = "accounts", desk = "accounts_desk" },
		{ service = "loans", desk = "loan_desk" },
		{ service = "fx", desk = "exchange" },
		{ service = "invest", desk = "invest_desk" },
		{ service = "crypto", desk = "crypto_kiosk" },
		{ service = "safe", desk = "safe_deposit" },
		{ service = "banking", desk = "atm" },
		{ service = "luxury", desk = "lounge" },
		{ service = "gold", desk = "bullion" },
		{ service = "homes", desk = "mortgage" },
		-- Sells stocks over the phone, so it earns without walk-in customers.
		{ desk = "trading" },
	}
	for _, entry in ipairs(wanted) do
		local svc = entry.service and Config.Services[entry.service]
		local needAppeal = type(svc) == "table" and (tonumber(svc.appeal) or 0) or 0
		local already = have[entry.desk] or 0
		local goal = (entry.desk == "atm" and 2 or 1) + math.max(0, (busyJob.extra[entry.desk] or 0) - (entry.desk == "atm" and 1 or 0))
		if appeal >= needAppeal and already < goal then
			local cost = type(Config.ItemCost) == "function" and tonumber(Config.ItemCost(entry.desk)) or nil
			-- A second copy of a desk only from spare cash, never the till.
			if cost and cost <= spendable() * (already > 0 and 0.4 or 1) then
				local spots = {}
				if entry.desk == "safe_deposit" then
					for _, model in ipairs(models) do
						if model:GetAttribute("ItemId") == "floor_steel" then
							local steelGz = tonumber(model:GetAttribute("Gz"))
							-- The door row has to stay clear or the vault traps the runners.
							if not doorGz or (steelGz and steelGz > doorGz) then
								table.insert(spots, { model:GetAttribute("Gx"), model:GetAttribute("Gz") })
							end
						end
					end
				else
					-- Columns 17-19 are the strip behind the hall's inside wall:
					-- customers can't reach a desk there. The hall runs back to its
					-- back wall: it used to stop at row 34, so once the hall grew,
					-- a busy desk never got its second copy.
					local lastRow = math.max(34, (hallBack(items) or 35) - 1)
					for gx = 20, 28 do
						for gz = 22, lastRow do
							table.insert(spots, { gx, gz })
						end
					end
				end
				for _, spot in ipairs(spots) do
					local gx, gz = spot[1], spot[2]
					if type(gx) == "number" and type(gz) == "number" then
						for rot = 0, 3 do
							local okFree, free = pcall(Grid.isFree, items, entry.desk, gx, gz, rot, true, 0, nil)
							if okFree and free then
								local target = nil
								pcall(function()
									target = Grid.buildTarget(items, entry.desk, gx, gz, rot, 0)
								end)
								local before = #plotModels()
								invoke("PlaceItem", attr("BuildSeat"), entry.desk, gx, gz, rot, nil, 0, nil, target)
								task.wait(0.15)
								if #plotModels() > before then
									noteActivity("Placed a " .. entry.desk .. " so customers can get that service")
									return 1
								end
							end
						end
					end
				end
			end
		end
	end
	return 0
end

-- Private Equity: buy whole companies and hold them. Buying is free, selling
-- costs 2%. While you own one it can boom (x5-10 for Main Street, x2-3 for Blue
-- Chip) or go bust (lost), and by the game's own numbers a boom is three times
-- as likely as a bust. So: fill every slot with the best company you can
-- afford, never at the top of its range, and sell after a boom to free the slot.
local peJob = { nextTry = 0, busy = false, text = "Checking..." }
local function peSpot(items, Grid)
	for gz = 22, 43 do
		for gx = 17, 28 do
			for rot = 0, 3 do
				local okFree, free = pcall(Grid.isFree, items, "pe_office", gx, gz, rot, true, 0, nil)
				if okFree and free then
					return gx, gz, rot
				end
			end
		end
	end
end
local function runPE()
	local PE = Config.PE
	local stage = tonumber(attr("PEStage")) or 0
	if stage == 0 then
		local cost = type(Config.ItemCost) == "function" and tonumber(Config.ItemCost("pe_office")) or 20000
		if spendable() < cost * 10 then
			peJob.text = "Places the Private Equity Office once you have $" .. shortNumber(cost * 10) .. " spare"
			return
		end
		local plot = myPlot()
		local items = plot and plot:FindFirstChild("Items")
		local Grid = gameModule(Shared, "Grid")
		local gx, gz, rot = nil, nil, nil
		if items and Grid then
			gx, gz, rot = peSpot(items, Grid)
		end
		if not gx then
			peJob.text = "No room for the Private Equity Office (6x4) in your hall yet"
			peJob.nextTry = os.clock() + 300
			return
		end
		local target = nil
		pcall(function()
			target = Grid.buildTarget(items, "pe_office", gx, gz, rot, 0)
		end)
		local ok, err = invoke("PlaceItem", attr("BuildSeat"), "pe_office", gx, gz, rot, nil, 0, nil, target)
		if ok then
			stats.spent += cost
			noteActivity("Placed a Private Equity Office")
		else
			peJob.text = "Private Equity Office: " .. tostring(err or "couldn't place it")
			peJob.nextTry = os.clock() + 300
		end
		return
	end
	-- More office pieces = more companies at once and bigger ones.
	local nextStage = PE.stages and PE.stages[stage + 1]
	if nextStage and tonumber(nextStage.cost) and nextStage.cost <= spendable() * 0.25 then
		local ok = invoke("PE", "upgrade", stage + 1)
		if ok then
			stats.spent += nextStage.cost
			noteActivity("Added the " .. tostring(nextStage.name) .. " (Private Equity)")
			return
		end
	end
	local okState, st = pcall(function()
		return Remotes.PE:InvokeServer("state")
	end)
	if not okState or type(st) ~= "table" then
		return
	end
	local fee = tonumber(st.fee) or 0.02
	local owned = {}
	local worth, paid = 0, 0
	for _, company in ipairs(type(st.own) == "table" and st.own or {}) do
		owned[company.id] = true
		local price, cost = tonumber(company.price) or 0, tonumber(company.paid) or 0
		worth += price
		paid += cost
		-- Take a boom (or any big jump) and free the slot for the next one.
		if (company.boom or price * (1 - fee) >= cost * 1.5) and price > 0 then
			local ok = invoke("PE", "sell", company.id)
			if ok then
				stats.earned = (stats.earned or 0) + price * (1 - fee) - cost
				noteActivity(string.format("Sold %s for $%s (paid $%s)", tostring(company.name), shortNumber(price * (1 - fee)), shortNumber(cost)))
				return
			end
		end
	end
	local used, cap = tonumber(st.used) or 0, tonumber(st.cap) or 0
	local lines = { string.format("Companies %d/%d, worth $%s (paid $%s)", used, cap, shortNumber(worth), shortNumber(paid)) }
	if used < cap then
		local best = nil
		for _, company in ipairs(type(st.market) == "table" and st.market or {}) do
			local price, mid, hi = tonumber(company.price) or 0, tonumber(company.mid) or 0, tonumber(company.hi) or 0
			if not company.locked and not company.owned and not owned[company.id] and price > 0
				and price <= spendable() * 0.3 and (mid <= 0 or price <= mid * 1.1) and (hi <= 0 or price < hi * 0.8) then
				if not best or (tonumber(company.tier) or 0) > (tonumber(best.tier) or 0) then
					best = company
				end
			end
		end
		if best then
			local ok = invoke("PE", "buy", best.id)
			if ok then
				stats.spent += tonumber(best.price) or 0
				noteActivity(string.format("Bought %s for $%s (Private Equity)", tostring(best.name), shortNumber(best.price)))
			end
		else
			table.insert(lines, "Waiting for a company at a fair price")
		end
	end
	peJob.text = table.concat(lines, "\n")
end
function STATE.stepPE(force)
	if not force and (STATE.autoPE ~= true or os.clock() < peJob.nextTry) then
		return 0
	end
	if peJob.busy or type(Config.PE) ~= "table" or not Remotes:FindFirstChild("PE") then
		return 0
	end
	peJob.nextTry = os.clock() + 30
	peJob.busy = true
	task.spawn(function()
		pcall(runPE)
		peJob.busy = false
	end)
	return 1
end
STATE.peText = function()
	return peJob.text
end

-- Parking: each space brings its own stream of customers' cars, and a space
-- costs a few thousand at most. Adds them in a row beside the ones you have.
local parkJob = { nextTry = 0, failed = {}, busy = false }
function STATE.stepParking(force)
	if not force and (STATE.autoGrow ~= true or os.clock() < parkJob.nextTry or parkJob.busy) then
		return 0
	end
	parkJob.nextTry = os.clock() + 30
	local items = plotFolder("Items")
	local Grid = gameModule(Shared, "Grid")
	if not items or not Grid or not Config or not Config.Items.parking_spot then
		return 0
	end
	local owned = tonumber(attr("Own_parking_spot")) or 0
	if owned >= 4 then
		return 0
	end
	local cost = type(Config.ItemCost) == "function" and tonumber(Config.ItemCost("parking_spot", owned)) or 500
	if not cost or cost > spendable() * 0.05 then
		return 0
	end
	local rows = {}
	for _, model in ipairs(items:GetChildren()) do
		if model:GetAttribute("ItemId") == "parking_spot" then
			rows[tonumber(model:GetAttribute("Gz")) or -1] = true
		end
	end
	for gz in pairs(rows) do
		for gx = 10, 40 do
			local key = gx .. "," .. gz
			if not parkJob.failed[key] then
				local okFree, free = pcall(Grid.isFree, items, "parking_spot", gx, gz, 0, nil, 0, nil)
				local okPark, park = pcall(Grid.parkingOk, items, "parking_spot", gx, gz, 0, nil, 0)
				if okFree and free and okPark and park then
					local target = nil
					pcall(function()
						target = Grid.buildTarget(items, "parking_spot", gx, gz, 0, 0)
					end)
					-- The server can take a while to check a parking space; don't hold the loop.
					parkJob.busy = true
					task.spawn(function()
						invoke("PlaceItem", attr("BuildSeat"), "parking_spot", gx, gz, 0, nil, 0, nil, target)
						parkJob.busy = false
						if (tonumber(attr("Own_parking_spot")) or 0) > owned then
							stats.spent += cost
							noteActivity("Added a parking space ($" .. shortNumber(cost) .. "): more customers drive in")
						else
							parkJob.failed[key] = true
						end
					end)
					return 1
				end
				parkJob.failed[key] = true
			end
		end
	end
	return 0
end

-- Upgrades ---------------------------------------------------------------------
-- Levelling up a desk makes it earn more and serve faster. Cheapest first, never
-- below the cash you keep, and only desks the hub can keep stocked.
local upgrades = { nextTry = 0, lastText = "" }

local function upgradeCost(st)
	if not Config or type(Config.Mk) ~= "table" or not Config.Mk[st.mk + 1] or type(Config.UpgradeCost) ~= "function" then
		return nil
	end
	local ok, cost = pcall(Config.UpgradeCost, st.id, st.mk + 1)
	return ok and tonumber(cost) or nil
end

local function stepUpgrades(force)
	if not force and (STATE.autoUpgrade ~= true or os.clock() < upgrades.nextTry) then
		return 0
	end
	upgrades.nextTry = os.clock() + 15
	readStatement()
	local stockable = {}
	for key, group in pairs(supplyPlan()) do
		stockable[key] = group.product ~= nil
	end
	local list = {}
	for _, st in ipairs(stations()) do
		local cost = upgradeCost(st)
		if cost and (st.rental or stockable[tostring(st.supply or st.id) .. ":" .. table.concat(productsFor(st.id), ",")]) then
			st.cost = cost
			table.insert(list, st)
		end
	end
	table.sort(list, function(a, b)
		return a.cost < b.cost
	end)
	local done = 0
	for _, st in ipairs(list) do
		if done >= 5 or not running() or st.cost > spendable() then
			break
		end
		local ok, err = invoke("UpgradeStation", attr("BuildSeat"), st.uid, st.mk)
		if ok then
			done += 1
			stats.upgrades += 1
			stats.spent += st.cost
			noteActivity("Upgraded a " .. st.name .. " to level " .. (st.mk + 1) .. " ($" .. shortNumber(st.cost) .. ")")
			task.wait(0.3)
		else
			upgrades.lastText = tostring(err or "Upgrade refused")
			break
		end
	end
	if list[1] then
		upgrades.lastText = "Next: " .. list[1].name .. " level " .. (list[1].mk + 1) .. " · $" .. shortNumber(list[1].cost)
	else
		upgrades.lastText = "Every desk you can stock is at max level"
	end
	return done
end
STATE.upgradeNow = function()
	return stepUpgrades(true)
end

-- Marketing ----------------------------------------------------------------------
-- Campaigns bring more customers (reach) and add profit to every sale (brand).
local marketing = { nextTry = 0, lastText = "" }
local function nextCampaign()
	if not Config or type(Config.NextCampaign) ~= "function" then
		return nil
	end
	local ok, kind, cost = pcall(Config.NextCampaign, tonumber(attr("Marketing")) or 0, tonumber(attr("Brand")) or 0)
	if not ok or not kind then
		return nil
	end
	return kind, tonumber(cost)
end

local function stepMarketing(force)
	if not force and (STATE.autoMarketing ~= true or os.clock() < marketing.nextTry) then
		return 0
	end
	marketing.nextTry = os.clock() + 20
	readStatement()
	local kind, cost = nextCampaign()
	if not kind or not cost then
		marketing.lastText = "Every campaign is done"
		return 0
	end
	marketing.lastText = "Next campaign: $" .. shortNumber(cost) .. (kind == "brand" and " (brand: more profit per sale)" or " (reach: more visitors)")
	if cost > spendable() then
		return 0
	end
	-- Worth it when the extra profit pays the campaign back within an hour.
	-- Cash that just sits in the till earns nothing, though: once a campaign
	-- costs a tenth of the spare cash or less, a payback of up to 12 hours
	-- still beats leaving the money idle.
	-- A full bank (at the customer cap) can only earn more per sale, so the
	-- spare cash just piles up: up to a day's payback is still better than
	-- idle, once there are 10+ minutes of real profit to judge it by.
	local maxPayback = cost <= spendable() * 0.1 and 12 * 60 or (money.minutes >= 10 and 24 * 60) or 60
	local level = tonumber(attr(kind == "brand" and "Brand" or "Marketing")) or 0
	local multFn = kind == "brand" and Config.BrandMult or Config.MarketingMult
	-- More visitors can't come in once the bank holds the most customers the
	-- game allows, so reach then only pays as the key to the next brand level
	-- (brand 30 needs reach 8). Judge the pair: both prices against the brand.
	local customers = 0
	local npcs = plotFolder("NPCs")
	for _, npc in ipairs(npcs and npcs:GetChildren() or {}) do
		if not npc:GetAttribute("StaffKind") then
			customers += 1
		end
	end
	-- 90% of the cap: the count dips for a moment as customers leave.
	if kind == "reach" and customers >= (tonumber(Config.MAX_CUSTOMERS) or 60) * 0.9 and type(Config.BrandMult) == "function" and money.minutes > 0 then
		local brand = tonumber(attr("Brand")) or 0
		local okAfter, afterKind, brandCost = pcall(Config.NextCampaign, level + 1, brand)
		local okNow, now = pcall(Config.BrandMult, brand)
		local okNext, nextMult = pcall(Config.BrandMult, brand + 1)
		now, nextMult = okNow and tonumber(now) or 0, okNext and tonumber(nextMult) or 0
		local perMinute = (now > 0 and nextMult > now) and money.income / money.minutes * (nextMult / now - 1) or 0
		local total = cost + (okAfter and afterKind == "brand" and tonumber(brandCost) or math.huge)
		local payback = perMinute > 0 and total / perMinute or math.huge
		if payback > maxPayback then
			marketing.lastText ..= string.format("\nYour bank is full of customers, so reach only unlocks the next brand level ($%s). Together they'd take %s to pay back, so it waits", okAfter and afterKind == "brand" and shortNumber(brandCost) or "?", payback >= 48 * 60 and (math.floor(payback / 60) .. " hours") or payback >= 120 and (math.floor(payback / 60) .. " hours") or (math.floor(payback) .. " minutes"))
			return 0
		end
		multFn = nil
	end
	if type(multFn) == "function" and money.minutes > 0 then
		local okNow, now = pcall(multFn, level)
		local okNext, nextMult = pcall(multFn, level + 1)
		now, nextMult = okNow and tonumber(now) or 0, okNext and tonumber(nextMult) or 0
		if now > 0 and nextMult > now then
			local perMinute = money.income / money.minutes * (nextMult / now - 1)
			-- income is already profit, so the payback uses what the bank keeps.
			local payback = perMinute > 0 and cost / perMinute or math.huge
			if payback > maxPayback then
				marketing.lastText ..= string.format("\nWaiting: it would take %s to pay back. Buys it once it pays back within a day (and costs under a third of your cash)", payback >= 48 * 60 and "days" or payback >= 120 and (math.floor(payback / 60) .. " hours") or (math.floor(payback) .. " minutes"))
				return 0
			end
		end
	end
	-- A campaign that costs more than a third of the till leaves the desks
	-- unable to restock, even when the campaign itself pays back later.
	if cost > cash() * 0.35 then
		marketing.lastText ..= "\nWaiting until this costs less than a third of your cash"
		return 0
	end
	local ad = nil
	if kind == "brand" and type(Config.Ads) == "table" then
		local used = {}
		for _, id in ipairs(commaList(attr("Ads"))) do
			used[id] = true
		end
		for _, option in ipairs(Config.Ads) do
			if type(option) == "table" and not used[option.id] then
				ad = option.id
				break
			end
		end
		ad = ad or (Config.Ads[1] and Config.Ads[1].id)
	end
	local before = (tonumber(attr("Marketing")) or 0) + (tonumber(attr("Brand")) or 0)
	local ok, err = invoke("BuyCampaign", ad)
	task.wait(0.5)
	local after = (tonumber(attr("Marketing")) or 0) + (tonumber(attr("Brand")) or 0)
	if ok or after > before then
		stats.campaigns += 1
		stats.spent += cost
		noteActivity("Ran a " .. (kind == "brand" and "brand" or "reach") .. " campaign ($" .. shortNumber(cost) .. ")")
		return 1
	end
	marketing.lastText = tostring(err or "Campaign refused")
	return 0
end
STATE.bankInfo = { restock = restock, upgrades = upgrades, marketing = marketing }
STATE.marketNow = function()
	return stepMarketing(true)
end

-- Staff ------------------------------------------------------------------------
-- Staff are paid even while they sit on a break in the staff room. Smart Staff
-- sends the idle ones on unpaid leave (keeping a couple spare for breaks) and
-- brings them back as soon as a kind runs out of free hands. Guards, K-9
-- handlers, camera operators, the security chief and managers are never touched.
local SPARE = { teller = 2, vault_runner = 2, janitor = 2, loan_officer = 1, advisor = 1, analyst = 1 }
local staffing = { nextTry = 0, lastText = "", seen = {} }
-- Only act when the same thing shows on two checks in a row (a minute apart),
-- so a quick rush or a quiet moment doesn't send people home and back.
local function steady(kind, what)
	local same = staffing.seen[kind] == what
	staffing.seen[kind] = what
	return same
end

local function staffByKind()
	local kinds = {}
	local npcs = plotFolder("NPCs")
	for _, npc in ipairs(npcs and npcs:GetChildren() or {}) do
		local kind = npc:GetAttribute("StaffKind")
		local id = npc:GetAttribute("StaffId")
		-- The Mobile Branch crew works on the street: leave them alone.
		if kind and id and not npc:GetAttribute("BranchCrew") then
			local entry = kinds[kind]
			if not entry then
				entry = { idle = {}, leave = {}, busy = {} }
				kinds[kind] = entry
			end
			local status = string.lower(tostring(npc:GetAttribute("Status") or ""))
			if npc:GetAttribute("OnLeave") == true or string.find(status, "on leave", 1, true) then
				table.insert(entry.leave, npc)
			elseif string.find(status, "break", 1, true) or string.find(status, "staff room", 1, true)
				or string.find(status, "waiting for a free desk", 1, true)
				or string.find(status, "waiting for a mess", 1, true) then
				table.insert(entry.idle, npc)
			else
				table.insert(entry.busy, npc)
			end
		end
	end
	return kinds
end
STATE.staffByKind = staffByKind

local function wageOf(kind)
	local def = Config and Config.Employees and Config.Employees[kind]
	return def and tonumber(def.wage) or 0
end

local function setLeave(kind, npc, leave)
	local ok, err = invoke("StaffLeave", kind, npc:GetAttribute("StaffId"), leave)
	if ok then
		if leave then
			stats.onLeave += 1
		else
			stats.backFromLeave += 1
		end
		return true
	end
	staffing.lastText = tostring(err or "Refused")
	return false
end
STATE.setLeave = setLeave

local function rank(npc)
	return (tonumber(npc:GetAttribute("StaffLevel")) or 0) * 1e6 + (tonumber(npc:GetAttribute("Jobs")) or 0)
end

-- Desks like the Gold Bullion Counter, the Private Lounge and the Mortgage
-- Office need their own worker. With one Wealth Advisor short, the lounge sat
-- full of stock and sold almost nothing. Hire one when a desk has nobody.
local hireJob = { lastAt = -1e9 }
local function hireForDesks()
	if os.clock() - hireJob.lastAt < 60 or not Config or type(Config.Employees) ~= "table" then
		return 0
	end
	local need = {}
	local stocked = 0
	for _, st in ipairs(stations()) do
		if type(st.staff) == "string" then
			need[st.staff] = (need[st.staff] or 0) + 1
		end
		if not st.rental then
			stocked += 1
		end
	end
	-- A new bank starts with nobody: no tellers for its windows, no driver to
	-- fetch orders from the suppliers, no runner to carry stock to the desks.
	local trucks = 0
	for _, id in ipairs(ownedVehicles()) do
		local def = Fleet and Fleet.Vehicles and Fleet.Vehicles[id]
		if type(def) == "table" and (tonumber(def.crates) or 0) > 0 then
			trucks += 1
		elseif id == "mobile_branch" then
			trucks += 1
			need.teller = (need.teller or 0) + 1
		end
	end
	if trucks > 0 then
		need.delivery_driver = math.min(trucks, 4)
	end
	if stocked > 0 then
		need.vault_runner = math.max(1, math.ceil(stocked / 3))
	end
	local hired = 0
	for kind, count in pairs(need) do
		local def = Config.Employees[kind]
		local have = tonumber(attr("Emp_" .. kind)) or 0
		local cost = type(def) == "table" and (tonumber(def.hire) or 0) or math.huge
		if have < count and have < (tonumber(def and def.max) or 30) and cost <= spendable() then
			hireJob.lastAt = os.clock()
			local ok = invoke("Hire", kind, math.random(1, 1000000))
			task.wait(0.5)
			if ok or (tonumber(attr("Emp_" .. kind)) or 0) > have then
				noteActivity("Hired a " .. tostring(def.name or kind) .. " so every desk has someone to run it")
				hired += 1
				if hired >= 3 then
					break
				end
			end
		end
	end
	return hired
end

local function stepStaff(force)
	if not force and (STATE.smartStaff ~= true or os.clock() < staffing.nextTry) then
		return 0
	end
	pcall(hireForDesks)
	staffing.nextTry = os.clock() + 30
	local changed = 0
	local kinds = staffByKind()
	local saved = 0
	for kind, entry in pairs(kinds) do
		local spare = SPARE[kind]
		if kind == "delivery_driver" then
			-- One driver per vehicle: a driver with no vehicle can never work.
			local vehicles = #ownedVehicles()
			local active = #entry.idle + #entry.busy
			if active > vehicles then
				table.sort(entry.idle, function(a, b)
					return rank(a) < rank(b)
				end)
				for index = 1, math.min(active - vehicles, #entry.idle) do
					if setLeave(kind, entry.idle[index], true) then
						changed += 1
						saved += wageOf(kind)
					end
				end
			elseif active < vehicles and #entry.leave > 0 then
				table.sort(entry.leave, function(a, b)
					return rank(a) > rank(b)
				end)
				for index = 1, math.min(vehicles - active, #entry.leave) do
					if setLeave(kind, entry.leave[index], false) then
						changed += 1
					end
				end
			end
		elseif spare then
			-- A gap between "too many idle" and "none idle" so nobody gets
			-- sent home and called back over and over.
			local what = #entry.idle > spare + 1 and "send" or (#entry.idle == 0 and #entry.leave > 0) and "back" or "ok"
			if what ~= "ok" and not steady(kind, what) then
				what = "wait"
			elseif what == "ok" then
				staffing.seen[kind] = "ok"
			end
			if what == "send" then
				-- Keep the most experienced ones working; the rest go on leave.
				table.sort(entry.idle, function(a, b)
					return rank(a) < rank(b)
				end)
				for index = 1, #entry.idle - spare do
					if not running() then
						break
					end
					if setLeave(kind, entry.idle[index], true) then
						changed += 1
						saved += wageOf(kind)
					end
					task.wait(0.15)
				end
			elseif what == "back" then
				table.sort(entry.leave, function(a, b)
					return rank(a) > rank(b)
				end)
				for index = 1, math.min(spare, #entry.leave) do
					if setLeave(kind, entry.leave[index], false) then
						changed += 1
					end
				end
			end
		end
	end
	if saved > 0 then
		noteActivity("Sent " .. changed .. " idle staff on unpaid leave (saves $" .. shortNumber(saved) .. " a minute in wages)")
	elseif changed > 0 then
		noteActivity("Brought " .. changed .. " staff back from leave")
	end
	return changed
end
STATE.staffNow = function()
	return stepStaff(true)
end
STATE.bringEveryoneBack = function()
	local count = 0
	for kind, entry in pairs(staffByKind()) do
		for _, npc in ipairs(entry.leave) do
			if setLeave(kind, npc, false) then
				count += 1
			end
			task.wait(0.1)
		end
	end
	return count
end

local function staffSummary()
	local kinds = staffByKind()
	local working, idle, leave, wages = 0, 0, 0, 0
	for kind, entry in pairs(kinds) do
		working += #entry.busy
		idle += #entry.idle
		leave += #entry.leave
		wages += (#entry.busy + #entry.idle) * wageOf(kind)
	end
	return working, idle, leave, wages
end
STATE.staffSummary = staffSummary

-- Thieves ----------------------------------------------------------------------
-- Thieves walk into your bank as NPCs with a Thief tag; a Spotted marker shows
-- once your cameras, guards or you see them. You arrest one by running into it.
-- The hub jumps right behind the thief until it is caught, then puts you back.
local thieves = { busy = false, skip = setmetatable({}, { __mode = "k" }) }
-- A thief can only be arrested once it has been spotted (it glows red). You
-- spot a Snatch & Grab yourself just by being close; an Inside Man needs an
-- AI Camera or a Security Chief, a Tunnel Crew a Seismic Sensor or K-9.
local SPOT_YOURSELF = { snatch = true, pickpocket = true }

-- The arrest itself is the "Tackle" prompt on the thief: standing next to one
-- did nothing, so the guards got there first.
local function tacklePrompt(npc)
	local prompt = npc:FindFirstChild("Tackle", true)
	if prompt and prompt:IsA("ProximityPrompt") then
		return prompt
	end
end
local function pressTackle(prompt)
	if not prompt or not prompt.Enabled then
		return false
	end
	if type(fireproximityprompt) == "function" then
		local ok = pcall(fireproximityprompt, prompt)
		if ok then
			return true
		end
	end
	local ok = pcall(function()
		prompt:InputHoldBegin()
		task.wait((tonumber(prompt.HoldDuration) or 0) + 0.05)
		prompt:InputHoldEnd()
	end)
	return ok
end

local function thiefList(all)
	local list = {}
	local npcs = plotFolder("NPCs")
	for _, npc in ipairs(npcs and npcs:GetChildren() or {}) do
		local kind = npc:GetAttribute("Thief")
		if kind and npc:FindFirstChild("HumanoidRootPart") and not npc:HasTag("Arrested") then
			local hum = npc:FindFirstChildOfClass("Humanoid")
			local prompt = tacklePrompt(npc)
			local catchable = npc:FindFirstChild("Spotted") ~= nil or SPOT_YOURSELF[kind] == true or (prompt ~= nil and prompt.Enabled)
			if (not hum or hum.Health > 0) and (all or (catchable and os.clock() >= (thieves.skip[npc] or 0))) then
				table.insert(list, npc)
			end
		end
	end
	return list
end
STATE.thiefList = thiefList

local function stepThieves()
	if STATE.catchThieves ~= true or thieves.busy then
		return
	end
	local list = thiefList()
	if #list == 0 then
		return
	end
	local _, root = character()
	if not root or attr("Driving") then
		return
	end
	thieves.busy = true
	local home = root.CFrame
	for _, thief in ipairs(list) do
		if not running() or STATE.catchThieves ~= true then
			break
		end
		STATE.status = "Catching a thief"
		local started = os.clock()
		while running() and thief.Parent and thief:GetAttribute("Thief") and not thief:HasTag("Arrested") and os.clock() - started < 15 do
			local target = thief:FindFirstChild("HumanoidRootPart")
			local _, me = character()
			if not target or not me then
				break
			end
			me.AssemblyLinearVelocity = Vector3.zero
			me.CFrame = target.CFrame * CFrame.new(0, 0, 2.5)
			pressTackle(tacklePrompt(thief))
			task.wait(0.15)
		end
		if not thief.Parent or not thief:GetAttribute("Thief") or thief:HasTag("Arrested") then
			stats.thieves += 1
			noteActivity("Caught a thief")
		else
			-- Couldn't make the arrest: leave it a minute (a guard may get it).
			thieves.skip[thief] = os.clock() + 60
		end
	end
	local _, me = character()
	if me and (me.Position - home.Position).Magnitude < 2000 then
		me.AssemblyLinearVelocity = Vector3.zero
		me.CFrame = home
	end
	STATE.status = "Running your bank"
	thieves.busy = false
end

local function securityText()
	local sec = jsonAttr("SecStats")
	return string.format(
		"Heat %s  ·  Security rating %s\nCaught %s thieves  ·  Recovered $%s  ·  Bounties $%s",
		tostring(attr("Heat") or "?"),
		tostring(attr("SecRating") or "?"),
		tostring(sec.caught or 0),
		shortNumber(sec.recovered or 0),
		shortNumber(sec.bounty or 0)
	)
end
STATE.securityText = securityText

-- Free rewards -------------------------------------------------------------------
local claims = { nextTry = 0, groupTried = false }

local function stepClaims(force)
	if not force and (STATE.autoClaim ~= true or os.clock() < claims.nextTry) then
		return 0
	end
	claims.nextTry = os.clock() + 15
	local count = 0
	local before = cash()
	-- Daily (7-day) reward.
	if attr("RewardReady") == true and attr("RewardLocked") ~= true then
		local ok, text = invoke("ClaimReward", nil)
		if ok then
			count += 1
			noteActivity("Claimed the daily reward (" .. tostring(text or "") .. ")")
		end
	end
	-- Advent Calendar door (one a day until Christmas).
	if attr("AdventReady") == true and attr("AdventLocked") ~= true then
		local ok, text = invoke("ClaimReward", "door")
		if ok then
			count += 1
			noteActivity("Opened Advent Calendar " .. tostring(text or "door"))
		end
	end
	-- Group reward: the server checks you're in the group; once per session.
	if not claims.groupTried then
		claims.groupTried = true
		local ok = invoke("GroupReward")
		if ok == true then
			count += 1
			noteActivity("Claimed the group reward")
		end
	end
	if count > 0 then
		task.wait(0.5)
		stats.claimed += count
		stats.claimedCash += math.max(0, cash() - before)
	end
	return count
end
STATE.claimNow = function()
	return stepClaims(true)
end

STATE.redeemCode = function(code)
	local ok, text = invoke("RedeemCode", code)
	return ok == true, text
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
	if hum and STATE.walkSpeed == true and hum.WalkSpeed > 0 and not attr("Driving") then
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
		Author = "Build a Bank",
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
		elseif key == "smartStaff" and not on then
			task.spawn(STATE.bringEveryoneBack)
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
	local bankTab = Window:Tab({ Title = "Bank", Icon = "landmark" })
	local staffTab = Window:Tab({ Title = "Staff", Icon = "users" })
	local securityTab = Window:Tab({ Title = "Security", Icon = "shield" })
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
	local overview = card(homeTab, "Starting", "Loading your bank...", "activity", Color3.fromHex("#8268FF"), {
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
	button(homeTab, "Claim Now", "Daily reward, Advent Calendar door and group reward", "gift", function()
		task.spawn(function()
			local count = STATE.claimNow()
			notify(count > 0 and ("Claimed " .. count) or "Nothing ready", "")
		end)
	end)
	local activityInfo = card(homeTab, "Activity", "Waiting for the next thing the hub does.", "list")

	local supplyInfo, upgradeInfo, marketInfo, peInfo
	do
		local supplyBox = section(bankTab, "Supplies", "package")
		toggle(supplyBox, "Auto Restock", "autoRestock", "Orders stock for every kind of desk before it runs out, split across the products each customer tier buys, as long as a vehicle can carry them. A Delivery Driver brings it in")
		toggle(supplyBox, "Auto Vehicles", "autoVehicles", "Buys the cheapest vehicle that can carry a product your customers want and nothing you own can bring, up to a quarter of the cash the hub is allowed to spend, then gives it a driver. Also buys the Mobile Branch when you have plenty spare, and keeps a driver and a teller on it")
		toggle(supplyBox, "Auto Decorate", "autoDecor", "Keeps the bank laid out: a rope queue at each teller row, a lounge with sofas and rugs, plants on the side walls, and chandeliers. It only fills a spot that is empty. Then adds new kinds of decor (wall art, lights, small showpieces) to raise appeal: 1500 brings in every Billionaire customer, and it stops at 3000")
		toggle(supplyBox, "Auto Grow", "autoGrow", "Extends the teller hall onto land you own, buys the next touching plot when the hall reaches the edge, and adds teller windows so the extra room earns. Adds parking spaces too (up to 4): each one brings its own stream of customers")
		button(supplyBox, "Restock Now", "Checks every desk and orders what's missing", "truck", function()
			task.spawn(function()
				local count = STATE.restockNow()
				notify(count > 0 and ("Ordered for " .. count .. " kind" .. (count == 1 and "" or "s") .. " of desk") or "Nothing to order right now", "")
			end)
		end)
		supplyInfo = info(supplyBox, "Desks", "Checking...")

		local upgradeBox = section(bankTab, "Upgrades", "trending-up")
		toggle(upgradeBox, "Auto Upgrade Desks", "autoUpgrade", "Levels up your desks and machines, cheapest first. A higher level earns more and serves faster. Skips desks it can't keep stocked")
		upgradeInfo = info(upgradeBox, "Next", "Checking...")

		local marketBox = section(bankTab, "Marketing", "megaphone")
		toggle(marketBox, "Auto Marketing", "autoMarketing", "Runs the next ad campaign once it pays itself back within an hour: reach campaigns bring more visitors, brand campaigns add profit to every sale")
		marketInfo = info(marketBox, "Next", "Checking...")

		local peBox = section(bankTab, "Private Equity", "briefcase")
		toggle(peBox, "Auto Private Equity", "autoPE", "Places a Private Equity Office, adds its pieces for more slots, buys the best company you can afford (never at the top of its price), and sells after a boom")
		peInfo = info(peBox, "Portfolio", "Checking...")

		local cashBox = section(bankTab, "Spending", "wallet")
		choice(cashBox, "Keep Cash", "The hub never spends below this. Auto = five minutes of wages, so your staff always get paid", KEEP_OPTIONS, function()
			return STATE.keepCash
		end, function(option)
			STATE.keepCash = option
		end)
	end

	local staffInfo
	do
		local staffBox = section(staffTab, "Smart Staff", "users")
		toggle(staffBox, "Smart Staff", "smartStaff", "Staff on a break in the staff room still get paid. This sends the idle ones on unpaid leave (keeps 2 spare of each kind, and one driver per vehicle) and brings them back as soon as they're needed. Guards and managers are never touched")
		button(staffBox, "Bring Everyone Back", "Ends unpaid leave for all your staff", "user-check", function()
			task.spawn(function()
				local count = STATE.bringEveryoneBack()
				notify(count > 0 and ("Brought back " .. count .. " staff") or "Nobody is on leave", "")
			end)
		end)
		staffInfo = info(staffBox, "Your Staff", "Checking...")
	end

	local securityInfo
	do
		local thiefBox = section(securityTab, "Thieves", "shield")
		toggle(thiefBox, "Auto Catch Thieves", "catchThieves", "Jumps to every spotted thief in your bank and tackles them (you get the bounty and the stolen cash back), then puts you back where you were")
		info(thiefBox, "Tip", "A thief has to be spotted before anyone can arrest it. Cameras, sensors and guards spot most of them. An Inside Man needs an AI Camera or a Security Chief, a Tunnel Crew a Seismic Sensor or K-9")
		securityInfo = info(thiefBox, "Security", "Checking...")
	end

	do
		local claimBox = section(rewardTab, "Free Rewards", "gift")
		toggle(claimBox, "Auto Claim", "autoClaim", "Daily reward, Advent Calendar door and the group reward")
		info(claimBox, "Cash Video", "The free cash video is a real Roblox ad, so the hub leaves it to you (Shop > Rewards)")

		local codeBox = section(rewardTab, "Codes", "ticket")
		pcall(function()
			codeBox:Input({
				Title = "Redeem Code",
				Desc = "Type a code and press Enter",
				Placeholder = "Code",
				Callback = function(value)
					value = type(value) == "string" and value:match("^%s*(.-)%s*$") or ""
					if value == "" then
						return
					end
					task.spawn(function()
						local ok, text = STATE.redeemCode(value)
						notify(ok and "Code redeemed" or "Code didn't work", tostring(text or value))
					end)
				end,
			})
		end)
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
			local shareTag = "ZINOOS-BuildABank:"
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
		local m = STATE.readStatement()
		local working, idle, leave, wages = STATE.staffSummary()
		local rating = tonumber(attr("Rating")) or 0
		local netText = m.netPerHour and ((m.netPerHour >= 0 and "+$" or "-$") .. shortNumber(math.abs(m.netPerHour)) .. "/hour") or "checking..."
		setInfo(overview, string.format(
			"%s\n$%s  ·  Net %s  ·  %.1f stars\nAppeal %s  ·  Staff %d working, %d idle, %d on leave\nSession %s",
			tostring(STATE.status or "Running your bank"),
			shortNumber(cash()),
			netText,
			rating,
			tostring(attr("Appeal") or 0),
			working,
			idle,
			leave,
			clock
		))
		local lines = {
			string.format("Orders %d  ·  Upgrades %d  ·  Campaigns %d  ·  Spent $%s", stats.orders, stats.upgrades, stats.campaigns, shortNumber(stats.spent)),
			string.format("Thieves caught %d  ·  Claimed %d (+$%s)", stats.thieves, stats.claimed, shortNumber(stats.claimedCash)),
			string.format("Staff sent on leave %d  ·  Brought back %d", stats.onLeave, stats.backFromLeave),
		}
		if m.netPerHour and m.netPerHour < 0 then
			lines[#lines + 1] = "Your bank is losing money: wages are higher than what your desks earn"
		end
		if STATE.antiAfk == true then
			lines[#lines + 1] = STATE.antiAfkOperational == true and "Anti AFK active" or "Anti AFK waiting for idle"
		end
		for _, item in ipairs(STATE.activity) do
			lines[#lines + 1] = tostring(item)
		end
		setInfo(activityInfo, table.concat(lines, "\n"))

		local desks = {}
		for _, group in pairs(STATE.supplyPlan()) do
			desks[#desks + 1] = string.format("%s x%d: %d / %d in desks, %d in stock%s", group.name, group.desks, group.stock, group.cap, group.have - group.stock, group.empty > 0 and ("  (" .. group.empty .. " empty)") or "")
		end
		table.sort(desks)
		if restock.lastText ~= "" then
			desks[#desks + 1] = restock.lastText
		end
		setInfo(supplyInfo, #desks > 0 and table.concat(desks, "\n") or "No desks yet")
		setInfo(upgradeInfo, upgrades.lastText ~= "" and upgrades.lastText or "Turn on Auto Upgrade Desks to see the next one")
		setInfo(peInfo, STATE.autoPE and STATE.peText() or "Turn on Auto Private Equity to grow a portfolio")
		setInfo(marketInfo, (marketing.lastText ~= "" and marketing.lastText or "Turn on Auto Marketing to see the next campaign") .. "\nKeeping $" .. shortNumber(STATE.keepCashNow()) .. " cash")
		local perKind = {}
		for kind, entry in pairs(STATE.staffByKind()) do
			local def = Config and Config.Employees and Config.Employees[kind]
			perKind[#perKind + 1] = string.format("%s: %d working, %d idle, %d on leave", tostring(def and def.name or kind), #entry.busy, #entry.idle, #entry.leave)
		end
		table.sort(perKind)
		table.insert(perKind, 1, string.format("Wages about $%s a minute (staff on leave aren't paid)", shortNumber(m.wagesPerMin > 0 and m.wagesPerMin or wages)))
		setInfo(staffInfo, table.concat(perKind, "\n"))
		setInfo(securityInfo, STATE.securityText() .. "\nThieves in your bank now: " .. #STATE.thiefList(true) .. " (" .. #STATE.thiefList() .. " spotted)")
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
-- A save from before Auto Grow has no key for it. Leave the new default on.
if typeof(readfile) == "function" and typeof(isfile) == "function" and isfile(CONFIG_PATH) then
	local okSaved, savedFlags = pcall(function()
		return HttpService:JSONDecode(readfile(CONFIG_PATH))
	end)
	if okSaved and type(savedFlags) == "table" and savedFlags.AutoGrow == nil then
		STATE.autoGrow = true
	end
end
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
STATE.version = "1.6.7"

if running() then
	elevate()
	local ok, err = xpcall(installHub, debug.traceback)
	if not ok then
		warn("[Zinoos hub] " .. tostring(err))
	end
end

-- Thieves: checked often so they're caught before they get away.
task.spawn(function()
	elevate()
	task.wait(2)
	while running() do
		pcall(stepThieves)
		elevate()
		task.wait(0.3)
	end
end)

-- Supplies, upgrades, marketing, staff and rewards.
task.spawn(function()
	elevate()
	task.wait(3)
	while running() do
		pcall(stepClaims)
		pcall(stepRestock)
		pcall(STATE.stepVehicles)
		pcall(STATE.stepGrow)
		pcall(STATE.stepDesks)
		pcall(STATE.trackBusy)
		pcall(STATE.stepServices)
		pcall(STATE.stepParking)
		pcall(STATE.stepBranch)
		pcall(STATE.stepPE)
		pcall(STATE.stepDecor)
		pcall(stepStaff)
		pcall(stepUpgrades)
		pcall(stepMarketing)
		if not thieves.busy then
			local on = STATE.autoRestock or STATE.autoVehicles or STATE.autoDecor or STATE.autoGrow or STATE.autoUpgrade or STATE.autoMarketing or STATE.autoPE or STATE.smartStaff or STATE.catchThieves or STATE.autoClaim
			STATE.status = on and "Running your bank" or "Turn on a feature to start"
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
