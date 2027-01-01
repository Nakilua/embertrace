-- Embertrace: what is worth farming, and how your farms go. This file is the small part that is
-- always loaded; the "Worth farming" page and what it works out live in NakisEmber_Farm, loaded
-- the first time you open the page (FarmBook.lua). Here:
--   * prices: read, never scanned. The first addon that has one wins: Auctionator,
--     then DaylightRecipes, then DaylightUI, then what we saw ourselves at the auction house, then
--     the vendor. An Auctionator price older than a week gives way to a newer one of theirs or ours.
--     Every read is wrapped, so a change in theirs can never break ours.
--   * a small history of each farm good's price: one dot for each auction house visit (the
--     price the addons above hold as you close it), the last 60 kept, older than 45 days let go.
--     DaylightRecipes' own day-by-day lows join in when it is there.
--   * your farms: a stretch of looting with no quest handed in or taken, ten minutes or more
--     and worth it, is kept in a short journal (when, where, how long, what it came to).
--     While you farm, the card's foot can say how it is going (F.footLine, asked by the card).
-- No sales, no other servers: an addon sees only your own auction house visits, so every
-- figure here is "about", and says how old it is.
--   * gold while you play: a quiet count of coin, loot worth and quest
--     rewards since you logged in, shown at the card's foot when nothing else is; and a farm
--     you time yourself (Start and Stop on the Worth farming page) that quests don't end.
-- Nothing here runs per frame: loot, coin, quest and auction house events, and one short
-- wait so the card's foot catches up after a burst of loot.

local _, NR = ...
if NR.twin then return end
local F = {}
NR.farm = F

F.rev = 0              -- moves whenever what the page shows could have: the page keeps its rows until then
F.CUT = 0.05            -- the auction house's cut of a sale
F.KEEP = 60             -- visits kept per item
F.DAYS = 45             -- and none older than this
F.GAP = 600             -- seconds without loot that end a farm
F.LINE_AFTER = 300      -- seconds of farming before the card says anything
F.KEEP_AFTER = 600      -- a farm this long (and worth it) goes in the journal
F.JOURNAL = 30          -- farms kept
F.TIMED_KEEP = 120      -- a farm you timed yourself is kept from two minutes
F.IDLE = 600            -- gold while you play: a gap longer than this is a break, not counted
F.TALLY_AFTER = 240     -- ...and the card says the hour only after this much play (ten minutes was too long to wait)
F.TALLY_FRESH = 1800    -- away longer than this (logged out): a new count
F.AWAY = 6 * 3600       -- a farm you timed goes on after a log out shorter than this
F.OLD = 7 * 86400       -- a price seen longer ago than this is not counted on
F.FEW = 3               -- ...nor one with fewer up for sale: a vendor's price stands in
F.BAGS_ROOM, F.BAGS_AGAIN = 4, 600   -- "Bags full" said again after this many free slots, or this long

local now = function() return (GetServerTime and GetServerTime()) or (time and time()) or 0 end
F.now = now

-- ---------------------------------------------------------------- the goods
-- The items whose prices are kept: every herb and ore the gathering files know, the cloth,
-- leather and elements of DROP_IDS (NakisEmber_Farm names them), and what you looted on a farm.
F.DROP_IDS = "2589,2592,4306,4338,14047,14256,2318,2319,4234,4304,8170,7067,7068,7069,7070,7076,7077,7078,7080,12803,12808"
local goods
local gathered = {}       -- [item] = "herb" | "ore": picked or mined, not looted
function F.goods()
	if goods then return goods end
	goods = {}
	for _, prof in ipairs({ 182, 186 }) do
		local src = NR.gather and NR.gather[prof]
		if src and src.data then
			for row in src.data:gmatch("[^\n]+") do
				local id = row:match("^N|%d+|(%d+)|")
				if id then goods[tonumber(id)] = true gathered[tonumber(id)] = prof == 182 and "herb" or "ore" end
			end
		else
			local plan = NR.gathering and NR.gathering.plan and NR.gathering.plan(prof)
			for _, node in ipairs(plan and plan.nodes or {}) do
				if node.item then goods[node.item] = true gathered[node.item] = prof == 182 and "herb" or "ore" end
			end
		end
	end
	for id in F.DROP_IDS:gmatch("%d+") do goods[tonumber(id)] = true end
	for id in pairs(F.store().seen) do goods[id] = true end
	return goods
end
function F.forgetGoods() goods = nil end
-- What farm foes drop that sells (route/build_farm_drops.py writes this line): their prices are kept too, so
-- one day's freak price is known for one. Looked up as text: a table of them would cost more than it.
F.FOE_GOODS = ",117,118,159,414,422,723,729,730,731,765,769,774,778,781,785,814,818,858,929,1015,1077,1080,1081,1179,1181,1195,1205,1206,1210,1213,1288,1384,1388,1389,1399,1401,1445,1462,1468,1475,1477,1529,1645,1703,1705,1707,1708,1710,1711,2054,2055,2057,2064,2065,2066,2067,2070,2091,2108,2110,2112,2251,2257,2258,2259,2260,2268,2282,2287,2289,2290,2327,2447,2449,2450,2452,2453,2455,2589,2592,2633,2672,2673,2674,2675,2677,2698,2770,2771,2772,2775,2835,2836,2838,2886,2898,2924,2934,3013,3172,3173,3174,3182,3262,3263,3319,3321,3325,3327,3328,3335,3355,3356,3357,3358,3385,3404,3667,3685,3712,3730,3731,3770,3771,3818,3819,3820,3821,3827,3857,3864,3927,3928,4096,4234,4306,4337,4338,4359,4361,4363,4364,4377,4382,4387,4402,4409,4425,4426,4461,4479,4480,4481,4536,4537,4538,4539,4540,4541,4542,4544,4589,4599,4601,4602,4603,4604,4605,4606,4607,4608,4625,4634,4636,4637,4638,4791,5020,5079,5082,5107,5109,5116,5465,5466,5467,5468,5469,5470,5471,5498,5503,5504,5523,5524,5568,5635,5637,5767,5771,5773,5775,5784,5785,6149,6211,6289,6303,6308,6317,6347,6361,6362,6530,6716,6889,7067,7068,7069,7070,7072,7075,7076,7077,7078,7079,7080,7081,7082,7090,7094,7095,7097,7307,7909,7910,7912,7972,7973,8146,8150,8151,8152,8153,8167,8168,8170,8395,8397,8398,8399,8400,8401,8402,8766,8831,8836,8838,8839,8845,8846,8932,8948,8950,8952,8953,8959,9259,9260,9451,10285,10286,11151,11152,11166,11203,11205,11206,11903,12037,12184,12202,12203,12204,12205,12206,12207,12208,12223,12803,12804,12820,13443,13444,13446,13463,13464,13476,13491,13496,13499,14047,14227,14256,14473,14477,14482,14490,14500,14505,15420,15728,15732,15738,15739,15747,15748,15752,15753,15761,15772,15774,15779,16056,16219,16223,17056,17057,17058,18512,19441,19933,20406,20407,20408,20424,20766,20767,20768,21547,211780,211785,211786,211787,211854,213543,213544,213545,213546,213547,248690,248692,248693,248694,248697,248699,248825,249796,250176,252022,252028,252030,252031,252032,255663,262889,262890,267474,273815,281016,281018,284871,"
function F.gathered(id) F.goods() return gathered[id] end

-- The page's part, loaded when first wanted. true when it is there.
local tried, ok = false, false
function F.load()
	if F.page then return true end
	if tried then return ok end
	tried = true
	NR.fetch("NakisEmber_Farm")
	ok = F.page ~= nil
	return ok
end

-- ---------------------------------------------------------------- saved
function F.store()
	NakisRoadSettings = NakisRoadSettings or {}
	local s = NakisRoadSettings.farm
	if type(s) ~= "table" then s = {} NakisRoadSettings.farm = s end
	s.h = type(s.h) == "table" and s.h or {}          -- [item] = "hours.copper.listed;" ring, base 36
	s.own = type(s.own) == "table" and s.own or {}    -- [item] = { copper, listed, when } seen at the house ourselves
	s.j = type(s.j) == "table" and s.j or {}          -- the journal, newest first
	s.seen = type(s.seen) == "table" and s.seen or {} -- [item] = true: looted on a farm of yours
	-- (your pace is kept per character since Dec 27: F.paces. The old shared one goes to the
	-- first character that opens it, below)
	-- chances learned before Dec 25 counted skinned and already emptied bodies as tries: learned again
	if s.rv ~= 2 then s.r, s.rv = nil, 2 end
	return s
end

-- Your farming pace, this character's own: ["herb:map"] = { nodes, items, seconds },
-- ["mob:map"] = { kills, things looted, seconds }. An alt starts with the plain figures, not the
-- main's speed. Until Dec 27 it was one book for every character: the first to open it takes it.
function F.paces()
	local c = NakisRoadChar
	if type(c) ~= "table" then return {} end
	if type(c.farmPace) ~= "table" then
		local s = F.store()
		c.farmPace = type(s.pace) == "table" and s.pace or {}
		s.pace = nil
	end
	return c.farmPace
end
-- Newer farms count for more: what is kept of a place never holds more than three hours, and a
-- new run pushes the oldest part out (10 h at 40 an hour, then 2 h at 180: about 130, not 63).
F.PACE_HOLD = 3 * 3600
function F.fade(z, secs)
	local keep = F.PACE_HOLD - secs
	if (z[3] or 0) > 0 and z[3] > keep then
		local f = math.max(0, keep) / z[3]
		z[1], z[2], z[3] = z[1] * f, z[2] * f, z[3] * f
	end
	return z
end

-- ---------------------------------------------------------------- prices
local function tbl(t) return type(t) == "table" and t or nil end
local function num(ok, v) return ok and type(v) == "number" and v > 0 and v or nil end
-- The vendor's price, from what the game already holds: the game's item lookup asks the server
-- for any item it lacks, and a list of thousands asked for thousands at once
-- (measured in the game). An item not held yet has no vendor price until a row of it is on screen (FarmData F.info).
local function held(id)
	local f = C_Item and C_Item.IsItemDataCachedByID
	if not f then return true end
	local ok, c = pcall(f, id)
	return not ok or c and true or false
end
-- (the drop data ships what a vendor pays for every item, for what the game hasn't sent)
local function vendorOf(id)
	local v = held(id) and select(11, NR.itemInfo(id))
	if type(v) ~= "number" then
		v = F.sellOf and F.sellOf(id)
	end
	return type(v) == "number" and v > 0 and v or nil
end
F.vendorOf = vendorOf

-- Our own prices from "Get prices" at the auction house (NakisEmber_Prices, for who has no Auctionator): loaded at the
-- auction house, or when you look at a price (a tooltip, a page) once there are some. Then F.seen(id) knows them.
-- What runs by itself never loads it (the craft on the card did, at login: 236 KB): it asks F.mats,
-- a short copy with only your crafts in it.
local bookTried
function F.book(there)
	if NR.auction and NR.auction.on() then return nil end
	if F.seen or bookTried then return F.seen end
	if not (there or F.store().book) or InCombatLockdown and InCombatLockdown() then return nil end
	bookTried = true
	-- prices saved under our first folder name (addon/old): read once, then they are in Embertrace's own file
	if not F.store().moved then F.store().moved = true NR.fetch("NakisRoad_Prices") end
	NR.fetch("NakisEmber_Prices")
	return F.seen
end
-- One price in a page of them, ";id.copper.listed.minute;" in base 36 -> copper, how many were up, seconds old
function F.readPrice(page, id)
	local _, e = (type(page) == "string" and page or ""):find(";" .. id .. ".", 1, true)
	if not e then return nil end
	local c, l, m = page:match("^(%w+)%.(%w+)%.(%w+);", e + 1)
	c, l, m = tonumber(c or "", 36), tonumber(l or "", 36), tonumber(m or "", 36)
	if c and m and c > 0 then return c, l, math.max(0, now() - m * 60) end
end
-- Whose auction house: your realm and side (nil until the game knows).
local house
function F.house()
	if not house then
		local realm, side = GetRealmName and GetRealmName(), UnitFactionGroup and UnitFactionGroup("player")
		house = realm and side and realm .. "-" .. side or nil
	end
	return house
end
function F.mats(id)
	local m = F.store().mats
	if type(m) == "table" and m.who and m.who == F.house() then return F.readPrice(m[id % 16], id) end
end
-- -> copper, how many were up, how old: the newer of the two we saw ourselves (`ask`: who to ask instead of the folder)
local function mine(id, ask)
	local own, p, n, age = F.store().own[id], nil, nil, nil
	if type(own) == "table" and type(own[1]) == "number" then p, n, age = own[1], own[2], now() - (own[3] or 0) end
	local seen = ask or F.book()
	if seen then
		local q, m, old = seen(id)
		if q and not (age and age + 60 <= old) then return q, m, old end
	end
	return p, n, age
end

-- The price of one, where it came from, and how many seconds old it is (nil: not known).
--   from: "Auctionator" | "DaylightRecipes" | "DaylightUI" | "your visit" | "vendor" (not with noVendor)
local function others(id, ask)
	local own, _, seen = mine(id, ask)
	local api = tbl(DaylightRecipes) and tbl(DaylightRecipes.API)
	if api and type(api.Price) == "function" then
		local p = num(pcall(api.Price, id))
		local age = p and type(api.PriceAge) == "function" and num(pcall(api.PriceAge, id)) or nil
		if p and not (own and age and seen + 3600 < age) then return p, "DaylightRecipes", age end
	end
	local dui = tbl(DaylightUI) and tbl(DaylightUI.AuctionPrices)
	if dui and type(dui.Shown) == "function" and DaylightUI.ahMogul ~= true then
		local ok, p, at = pcall(dui.Shown, id)
		local age = type(at) == "number" and math.max(0, now() - at) or nil
		if num(ok, p) and not (own and age and seen + 3600 < age) then return p, "DaylightUI", age end
	end
	if own then return own, "your visit", seen end
end
function F.price(id, noVendor, ask)
	local A = NR.auction
	local p, age
	if A then p, age = A.price(id) end
	if p and not (age and age > F.OLD) then return p, "Auctionator", age end
	local q, from, old = others(id, ask)
	if q and not (p and (not old or old >= age)) then return q, from, old end
	if p then return p, "Auctionator", age end
	if noVendor then return nil end
	local v = vendorOf(id)
	if v then return v, "vendor", nil end
end

-- Any addon that shares prices loaded at all (the page says what to do when not).
function F.hasSource()
	return (tbl(DaylightRecipes) and tbl(DaylightRecipes.API)) and true
		or (tbl(DaylightUI) and tbl(DaylightUI.AuctionPrices)) and true
		or (tbl(Auctionator) and tbl(Auctionator.API)) and true or false
end

-- the usual price: the middle of the last 14 days' dots, three or more (nil else): your visits', and
-- DaylightRecipes' daily lows for the days you made none. Kept an hour, or until your next dot.
local usual = {}
local function usualOf(id)
	local c = usual[id]
	if c and now() - c[2] < 3600 then return c[1] end
	local from, list, days = math.floor(now() / 3600) - 14 * 24, {}, {}
	for hour, p in (F.store().h[id] or ""):gmatch("(%w+)%.(%w+)%.%w*;") do
		local t = tonumber(hour, 36)
		if t >= from then list[#list + 1] = tonumber(p, 36) days[math.floor(t / 24)] = true end
	end
	local api = tbl(DaylightRecipes) and tbl(DaylightRecipes.API)
	if api and type(api.History) == "function" then
		local ok, seen = pcall(api.History, id)
		for _, d in ipairs(ok and tbl(seen) or {}) do
			if type(d) == "table" and num(true, d.day) and num(true, d.low) and d.day * 24 >= from and not days[d.day] then
				list[#list + 1] = d.low
			end
		end
	end
	local v
	if #list >= 3 then
		table.sort(list)
		local m = (#list + 1) / 2
		v = math.floor((list[math.floor(m)] + list[math.ceil(m)]) / 2)
	end
	usual[id] = { v, now() }
	return v
end
F.usual = usualOf

-- An auction price to count on, before the cut, and where it came from: nil when it is old, or hardly
-- anything is up at it.
local function counted(id, ask)
	local p, from, age = F.price(id, true, ask)
	if not p or age and age > F.OLD then return nil end
	local listed = F.listed(id, ask)
	if listed and listed < F.FEW then return nil end
	return p, from
end

-- What one is worth to count on: the lower of today's auction price and the usual one, after the
-- house's cut, or the vendor's if more. An old price, or one hardly anything is up at, is left out.
function F.worth(id, ask)
	local p, from = counted(id, ask)
	local v = vendorOf(id) or 0
	if p then
		return math.max(math.floor(math.min(p, usualOf(id) or p) * (1 - F.CUT)), v), from
	end
	return v > 0 and v or nil, v > 0 and "vendor" or nil
end

-- Sell it at the auction house or to a vendor? "auction" when what it fetches there after the cut
-- beats a vendor by a tenth or more, else "vendor" (nil when neither pays). With both amounts.
function F.verdict(id)
	local p = counted(id)
	local v = vendorOf(id) or 0
	local ah = p and math.floor(p * (1 - F.CUT)) or nil
	if ah and ah > 0 and ah >= v * 1.1 then return "auction", ah, v end
	if v > 0 then return "vendor", ah, v end
	return nil, ah, v
end
F.VERDICT = { auction = "AH", vendor = "vendor" }

-- How many are up for sale, as last seen (ours, else DaylightRecipes'), or nil.
function F.listed(id, ask)
	local _, n, age = mine(id, ask)
	if type(n) == "number" and age < 86400 * 3 then return n end
	local api = tbl(DaylightRecipes) and tbl(DaylightRecipes.API)
	if api and type(api.Listed) == "function" then return num(pcall(api.Listed, id)) end
end

-- ---------------------------------------------------------------- history
local B36 = "0123456789abcdefghijklmnopqrstuvwxyz"
local function b36(n)
	n = math.max(0, math.floor(n))
	if n == 0 then return "0" end
	local s = ""
	while n > 0 do local r = n % 36 s = B36:sub(r + 1, r + 1) .. s n = math.floor(n / 36) end
	return s
end
F.b36 = b36

-- Adds a dot to an item's line: one per visit (a second visit within three hours replaces it).
function F.note(id, copper, listed, at)
	if not (id and copper and copper > 0) then return end
	F.rev = F.rev + 1
	usual[id] = nil
	at = at or now()
	local h = F.store().h
	local hour = math.floor(at / 3600)
	local dots = {}
	for t, p, q in (h[id] or ""):gmatch("(%w+)%.(%w+)%.(%w*);") do
		local th = tonumber(t, 36)
		if hour - th < F.DAYS * 24 and hour - th >= 3 then dots[#dots + 1] = t .. "." .. p .. "." .. q .. ";" end
	end
	dots[#dots + 1] = b36(hour) .. "." .. b36(copper) .. "." .. (listed and b36(listed) or "") .. ";"
	while #dots > F.KEEP do table.remove(dots, 1) end
	h[id] = table.concat(dots)
end

-- What the auction house showed while you browsed (its own results, no searches of ours).
-- Light on purpose:
-- a price we already hold is updated in place, a fresh row only when it changed or is a minute
-- old, "added" reads just the new rows, and a full re-read waits half a second and runs once.
local function keep(id, copper, listed)
	if not (id and copper and copper > 0) then return end
	if not (goods or F.goods())[id] and not F.FOE_GOODS:find("," .. id .. ",", 1, true) then
		if F.glimpse and not NR.auction.on() then F.glimpse(id, copper, listed) end      -- (without Auctionator all you look at is kept, in its own file)
		return
	end
	local own, t = F.store().own, now()
	local o = own[id]
	if type(o) == "table" then
		if o[1] == copper and o[2] == listed and t - (o[3] or 0) < 60 then return end
		o[1], o[2], o[3] = copper, listed, t
	else
		own[id] = { copper, listed, t }
	end
	F.rev = F.rev + 1
end
F.keep = keep
local function eat(rows)
	for i = 1, #rows do
		local r = rows[i]
		local key = type(r) == "table" and r.itemKey
		if type(key) == "table" and key.itemID then keep(key.itemID, r.minPrice, r.totalQuantity) end
	end
end
local waiting = false
local function browsedAll()
	waiting = false
	local AH = C_AuctionHouse
	if not (AH and AH.GetBrowseResults) then return end
	local ok, rows = pcall(AH.GetBrowseResults)
	if ok and type(rows) == "table" then eat(rows) end
end
local function browsed()
	if waiting then return end
	waiting = true
	if C_Timer and C_Timer.After then C_Timer.After(0.5, browsedAll) else browsedAll() end
end
local function added(rows)
	if type(rows) == "table" then eat(rows) else browsed() end
end
F.browsed, F.added = browsed, added
local function commodity(id)
	local AH = C_AuctionHouse
	if not (id and AH and AH.GetCommoditySearchResultInfo and AH.GetCommoditySearchResultsQuantity) then return end
	local ok, first = pcall(AH.GetCommoditySearchResultInfo, id, 1)
	local okq, n = pcall(AH.GetCommoditySearchResultsQuantity, id)
	if ok and tbl(first) then keep(id, first.unitPrice, okq and n or nil) end
end

-- Closing the auction house: a dot on each good's line (worked out in the farm folder, FarmData.lua)
function F.visit() if F.load() and F.visitFull then F.visitFull() end end

NR.on("AUCTION_HOUSE_BROWSE_RESULTS_UPDATED", browsed)
NR.on("AUCTION_HOUSE_BROWSE_RESULTS_ADDED", added)
NR.on("COMMODITY_SEARCH_RESULTS_UPDATED", commodity)
NR.on("AUCTION_HOUSE_CLOSED", function() F.visit() end)
-- Without Auctionator there is a small "Get prices" button on its window (a moment later: the game makes the window first).
NR.on("AUCTION_HOUSE_SHOW", function()
	if NR.auction.on() then return end
	C_Timer.After(0, function() if F.book(true) and F.scan and NR.auction.open() then F.scan.show() end end)
end)

-- ---------------------------------------------------------------- your farms
-- The least a farm must bring in to count, by your level: 3g at 60, much less early on.
function F.enough(level)
	level = level or (UnitLevel and UnitLevel("player")) or 60
	return math.max(2000, math.floor(level * level * 8.5))     -- 60: about 3g; 20: 34s
end

local run           -- the farm going on: { start, last, value, coins, items = { [id] = n }, map, x, y }
local function here()
	local h = NR.travel and NR.travel.here and NR.travel.here()
	if h then return h[1], h[2], h[3] end
end
local function zoneName(map)
	if type(map) ~= "number" then return nil end
	local G = NR.gathering
	local n = G and G.zoneName and G.zoneName(map)
	if not n and C_Map and C_Map.GetMapInfo then
		local ok, info = pcall(C_Map.GetMapInfo, map)
		n = ok and tbl(info) and info.name or nil
	end
	return n
end
F.zoneName = zoneName

-- Ends the farm going on: kept in the journal when it was long enough and worth it.
function F.stop(quiet)
	F.rev = F.rev + 1
	local r = run
	run = nil
	if not r then return end
	if r.timed then r.last = math.max(r.last, now()) end
	r.worked = (r.worked or 0) + math.min(math.max(0, r.last - (r.seen or r.start)), F.GAP)
	local secs = r.last - r.start
	if r.timed then
		if secs < F.TIMED_KEEP or r.value <= 0 then
			if not quiet and NR.say then
				NR.say(secs < F.TIMED_KEEP and "Farm stopped: too short to save." or "Farm stopped: nothing you got had a price, so it wasn't saved.")
			end
			return
		end
	elseif secs < F.KEEP_AFTER or r.value < F.enough() then return end
	local most = 0                                  -- it is the farm of the zone where most of it was looted
	for m, at in pairs(r.at or {}) do
		if at[1] > most then most, r.map, r.x, r.y = at[1], m, at[2], at[3] end
	end
	local top = {}
	for id, n in pairs(r.items) do top[#top + 1] = { id, n, n * (F.worth(id) or 0) } end
	table.sort(top, function(a, b) return a[3] > b[3] end)
	local keepTop = {}
	for k = 1, math.min(4, #top) do keepTop[#keepTop + 1] = top[k][1] keepTop[#keepTop + 1] = top[k][2] end
	-- what this farm brought joins the goods whose prices are kept (only kept farms: not every
	-- odd thing looted while questing, which grew the saved file over a whole 1 to 60)
	local seen = F.store().seen
	for id in pairs(r.items) do if not seen[id] then seen[id] = true goods = nil end end
	local j = F.store().j
	local rest = 0                                  -- what the items outside those four came to
	for k = 5, #top do rest = rest + top[k][3] end
	table.insert(j, 1, { t = r.began or r.start, m = r.map, x = r.x, y = r.y, s = secs, v = r.value, c = r.coins, o = rest, top = keepTop })
	-- your gathering pace: nodes an hour and what each gives, per zone (the page turns it into hours)
	-- (`worked`: without the time you stood idle with a timed farm left on. A group's speed, or a
	-- dungeon's, is not yours alone: nothing is learned from those)
	if r.map and not r.shared then
		local secs = math.max(1, r.worked)
		-- (a farm of both teaches neither: its hour was shared between them)
		local pace, picked = F.paces(), 0
		for _, n in pairs(r.nodes) do picked = picked + n end
		for kind, n in pairs(r.nodes) do
			if n >= 5 and picked >= 3 * (r.kills or 0) then
				local key = kind .. ":" .. r.map
				local z = F.fade(pace[key] or { 0, 0, 0 }, secs)
				z[1], z[2], z[3] = z[1] + n, z[2] + (r.picked[kind] or 0), z[3] + secs
				pace[key] = z
			end
		end
		-- and your killing pace: foes looted an hour, per zone
		-- [2] is the things looted off them; a count kept without it (before every body was
		-- counted) starts again
		if (r.kills or 0) >= 5 and r.kills >= 3 * picked then
			local key = "mob:" .. r.map
			local z = pace[key]
			if not (z and (z[2] or 0) > 0) then z = { 0, 0, 0 } end
			F.fade(z, secs)
			z[1], z[2], z[3] = z[1] + r.kills, z[2] + math.max(1, r.loot or 0), z[3] + secs
			pace[key] = z
		end
	end
	while #j > F.JOURNAL do table.remove(j) end
	if F.changed then F.changed() end
	if not quiet and NR.say then
		-- the recap: what it came to, how long, the hour, and the item that brought in most
		local where = r.map and zoneName(r.map)
		local best = top[1] and top[1][3] > 0 and top[1] or nil
		NR.say(("%s%s: about %s in %d min (about %s an hour).%s It's in Worth farming, under Your farms."):format(r.timed and "Farm done" or "Good farm",
			where and (" in " .. where) or "", F.coins(r.value), math.floor(secs / 60 + 0.5), F.coins(math.floor(r.value * 3600 / math.max(1, secs))),
			best and (" Best: %d %s, about %s."):format(best[2], NR.itemInfo(best[1]) or "of something", F.coins(best[3])) or ""))
	end
end

-- Whose loot window was open last: a foe's body or a node, and when; foes looted since the last
-- line of loot (counted into the farm with it). Bodies are told apart by the game's own ids.
local lootFrom, lootAt, killed = nil, -99, 0
local bodies, nBodies = {}, 0
local function add(value, id, n)
	F.rev = F.rev + 1
	local t = now()
	if run and not run.timed and t - run.last > F.GAP then F.stop() end
	local inside = IsInInstance and IsInInstance() and true or false
	if inside and not run then killed = 0 return end      -- a dungeon is not a farm of the zone outside it
	local m, x, y = here()
	if not run then
		run = { start = t, last = t, value = 0, coins = 0, items = {}, map = m, x = x, y = y, nodes = {}, picked = {}, kills = 0, loot = 0, at = {} }
	end
	if m then
		local at = run.at[m]
		if at then at[1] = at[1] + 1 else run.at[m] = { 1, x, y } end
	end
	if inside or IsInGroup and IsInGroup() then run.shared = true end
	run.kills = run.kills + killed
	killed = 0
	run.worked = (run.worked or 0) + math.min(math.max(0, t - (run.seen or run.start)), F.GAP)
	run.last, run.seen = t, t
	run.value = run.value + (value or 0)
	if id then
		run.items[id] = (run.items[id] or 0) + (n or 1)
		local kind = F.gathered(id)
		if not kind then run.loot = (run.loot or 0) + (n or 1) end
		if kind then
			-- loot lines a moment apart are one node: herbs and the odd second item come together
			local clock = GetTime and GetTime() or t
			-- an herb or ore off a foe's body is loot, not a node (the loot window says whose it was)
			local fromFoe = lootFrom == "foe" and clock - lootAt < 5
			-- (and what a foe drops says nothing of how much a node gives)
			if not fromFoe then
				if clock - (run.lastPick or -99) > 3 then run.nodes[kind] = (run.nodes[kind] or 0) + 1 end
				run.lastPick = clock
				run.picked[kind] = (run.picked[kind] or 0) + (n or 1)
			end
		end
	else
		run.coins = run.coins + (value or 0)
	end
end

local prefixes
local function selfLoot(msg)
	if not prefixes then
		prefixes = {}
		for _, f in ipairs({ LOOT_ITEM_SELF or "You receive loot: %s.", LOOT_ITEM_SELF_MULTIPLE or "You receive loot: %sx%d." }) do
			local p = f:match("^(.-)%%")
			if p and p ~= "" then prefixes[#prefixes + 1] = p end
		end
	end
	for _, p in ipairs(prefixes) do if msg:sub(1, #p) == p then return true end end
	return false
end
local QUEST = 12          -- the game's item class for quest items: never part of a farm
local function classOf(id)
	local f = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
	if not f then return nil end
	local ok, _, _, _, _, _, cid, sub = pcall(f, id)
	if ok then return cid, sub end
end

-- A line of loot in chat: "You receive loot: [Runecloth]x2."
function F.loot(msg)
	if type(msg) ~= "string" or (issecretvalue and issecretvalue(msg)) or not selfLoot(msg) then return end
	local id = tonumber(msg:match("|Hitem:(%d+)") or "")
	if not id or classOf(id) == QUEST then return end
	local n = tonumber(msg:match("x(%d+)%.?$") or "") or 1
	local v = (F.worth(id) or 0) * n
	add(v, id, n)
	F.tallyAdd("loot", v)
	if v > 0 then                                 -- what you picked up this session, for the gold's tooltip
		local t = F.tally()
		local items = t.items
		if type(items) ~= "table" then items = {} t.items = items end
		items[id] = (items[id] or 0) + n
	end
end
-- "You loot 1 Gold, 12 Silver, 3 Copper", or your share of it in a group, in the game's own words for both. What a
-- guild took of it is not yours, and nor is a line about somebody else.
local coinTexts, mineTexts, theirTexts
local function readAny(list, msg)
	for _, pat in ipairs(list) do
		local hit = msg:match(pat)
		if hit then return hit end
	end
end
function F.coinsFrom(msg)
	if type(msg) ~= "string" or (issecretvalue and issecretvalue(msg)) then return 0 end
	if not coinTexts then
		coinTexts = { { 10000, NR.readBack(GOLD_AMOUNT or "%d Gold", 1, nil, true) }, { 100, NR.readBack(SILVER_AMOUNT or "%d Silver", 1, nil, true) },
			{ 1, NR.readBack(COPPER_AMOUNT or "%d Copper", 1, nil, true) } }
		mineTexts = {}      -- (those with a second sum first: the shorter text fits their lines too)
		for _, k in ipairs({ "YOU_LOOT_MONEY_GUILD", "LOOT_MONEY_SPLIT_GUILD", "YOU_LOOT_MONEY_MOD", "LOOT_MONEY_SPLIT_MOD", "YOU_LOOT_MONEY", "LOOT_MONEY_SPLIT" }) do
			for _, pat in ipairs(NR.readBack(_G[k], 1)) do mineTexts[#mineTexts + 1] = pat end
		end
		theirTexts = NR.readBack(LOOT_MONEY, 2)
	end
	local mine = readAny(mineTexts, msg)
	if not mine and readAny(theirTexts, msg) then return 0 end
	local sum = 0
	for _, c in ipairs(coinTexts) do
		local n = readAny(c[2], mine or msg)
		sum = sum + (n and tonumber((n:gsub("%D", ""))) or 0) * c[1]
	end
	return sum
end
function F.money(msg)
	local v = F.coinsFrom(msg)
	if v > 0 then add(v) F.tallyAdd("coin", v) end
end
-- Drop chances that learn from your own kills: each body you loot is one try for its kind of foe,
-- each item in it one find. Kept small in your saved settings: [foe] = { t = tries, [item] = finds },
-- at most LEARN_KEEP kinds of foe (the least tried are let go). Skinning a body you looted is not a try.
F.LEARN_KEEP = 300
local fresh = {}          -- bodies first opened in this loot window: their other slots count too
function F.learn(guid, slot, more)
	local npc = tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)"))
	if not npc then return end
	local s = F.store()
	local r = type(s.r) == "table" and s.r or {}
	s.r = r
	local e = r[npc]
	if not more then
		if not e then
			e = { t = 0 }
			r[npc] = e
			r.n = (r.n or 0) + 1
			if r.n > F.LEARN_KEEP then                 -- let the least tried half go
				local list = {}
				for k, v in pairs(r) do if type(v) == "table" then list[#list + 1] = { k, v.t or 0 } end end
				table.sort(list, function(a, b) if a[2] ~= b[2] then return a[2] < b[2] end return a[1] < b[1] end)
				for i = 1, math.floor(#list / 2) do r[list[i][1]] = nil end
				r.n = #list - math.floor(#list / 2)
				e = r[npc] or e
				r[npc] = e
			end
		end
		e.t = (e.t or 0) + 1
		fresh[guid] = e
	end
	e = fresh[guid] or e
	local link = GetLootSlotLink and GetLootSlotLink(slot)
	local item = type(link) == "string" and tonumber(link:match("item:(%d+)"))
	if e and item then e[item] = (e[item] or 0) + 1 end
end
-- The chance a kill of this foe gives this item: the loot tables' chance, leaning on your own
-- kills the more of them there are ((finds + base x 10) / (tries + 10)). Also how many kills counted.
F.LEARN_WEIGHT = 10
function F.learned(npc, item, base)
	local r = type(F.store().r) == "table" and F.store().r
	local e = r and r[npc]
	local t = e and e.t or 0
	if t == 0 or not base then return base, 0 end
	local w = F.LEARN_WEIGHT
	return ((e[item] or 0) * 100 + base * w) / (t + w), t
end
-- A skinning window: you just skinned, and every thing in it is a hide or a scale (trade goods, leather),
-- no coin. Its body was looted already, by you or someone else: not a kill, and its leather is not a drop.
-- (a raptor's body can hold nothing but a hide too: without the skinning that is a kill like any other)
local SKIN = { [8613] = true, [8617] = true, [8618] = true, [10768] = true }
local cast, castAt = nil, -99
do
	local f = CreateFrame("Frame")
	f:SetScript("OnEvent", function(_, _, unit, _, spell)
		if unit == "player" then cast, castAt = spell, GetTime and GetTime() or 0 end
	end)
	if f.RegisterUnitEvent then f:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player") else f:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED") end
	F.castFrame = f
end
local function spellName(id)
	local f = C_Spell and C_Spell.GetSpellName or GetSpellInfo
	local ok, n = pcall(f, id)
	return ok and n or nil
end
local function skinned()
	if (GetTime and GetTime() or 0) - castAt > 4 then return false end
	if issecretvalue and issecretvalue(cast) then return false end
	return type(cast) == "number" and (SKIN[cast] or spellName(cast) ~= nil and spellName(cast) == spellName(8613)) or false
end
local function skinning(slots)
	if not (GetLootSlotLink and skinned()) then return false end
	for slot = 1, slots do
		local link = GetLootSlotLink(slot)
		local id = type(link) == "string" and tonumber(link:match("item:(%d+)"))
		local class, sub = nil, nil
		if id then class, sub = classOf(id) end
		if not (class == 7 and sub == 6) then return false end
	end
	return slots > 0
end
-- every body or node one slot came from: GetLootSourceInfo gives guid, count, guid, count, ...
local srcs = {}
local function sourcesOf(ok, ...)
	for k = #srcs, 1, -1 do srcs[k] = nil end
	if not ok then return srcs end
	for k = 1, select("#", ...), 2 do
		local guid = select(k, ...)
		if type(guid) == "string" and not (issecretvalue and issecretvalue(guid)) then srcs[#srcs + 1] = guid end
	end
	return srcs
end
-- Read as the loot is ready (auto loot can empty the window before it opens) and again as it opens.
function F.lootOpened()
	if not (GetNumLootItems and GetLootSourceInfo) then return end
	local foe, node
	local slots = GetNumLootItems() or 0
	local skin = skinning(slots)
	for slot = 1, slots do
		for _, guid in ipairs(sourcesOf(pcall(GetLootSourceInfo, slot))) do
			if guid:find("^Creature") then
				foe = true
				if not bodies[guid] then
					bodies[guid] = true nBodies = nBodies + 1
					if not skin then
						killed = killed + 1
						F.learn(guid, slot)
					end
				elseif fresh[guid] then
					F.learn(guid, slot, true)
				end
			elseif guid:find("^GameObject") then
				node = true
			end
		end
	end
	if slots == 0 then return end
	for g in pairs(fresh) do fresh[g] = nil end
	if nBodies > 400 then bodies, nBodies = {}, 0 end
	lootFrom = foe and not node and "foe" or (node and "node" or nil)
	lootAt = GetTime and GetTime() or 0
end
-- A body with nothing on it is a try too (before, only bodies you opened counted, so
-- chances leaned high). A foe you had the right to loot dies as your target, out of a group;
-- two seconds on, if the game says it holds nothing for you and you never opened it, it was
-- empty. Only foes already being learned count, and only where the game can tell
-- (CanLootUnit: without it nothing changes).
F.emptyWait = 2
local watched, nWatched = {}, 0
function F.bodyCheck(guid, npc)
	if bodies[guid] or not CanLootUnit then return end
	local ok, has = pcall(CanLootUnit, guid)
	if not ok or has ~= false then return end
	bodies[guid] = true nBodies = nBodies + 1
	local r = type(F.store().r) == "table" and F.store().r
	local e = r and r[npc]
	if e then e.t = (e.t or 0) + 1 end
	if NR.rates and NR.rates.emptyBody then NR.rates.emptyBody(guid) end
end
function F.targetDied()
	if not (UnitIsDead and UnitIsDead("target")) or (UnitIsPlayer and UnitIsPlayer("target")) then return end
	if (IsInGroup and IsInGroup()) or (UnitIsTapDenied and UnitIsTapDenied("target")) then return end
	local guid = UnitGUID and UnitGUID("target")
	if type(guid) ~= "string" or (issecretvalue and issecretvalue(guid)) or watched[guid] or bodies[guid] then return end
	local npc = tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)"))
	if not npc then return end
	watched[guid] = true nWatched = nWatched + 1
	if nWatched > 200 then watched, nWatched = {}, 0 end
	if C_Timer and C_Timer.After then C_Timer.After(F.emptyWait, function() F.bodyCheck(guid, npc) end) end
end
do
	local f = CreateFrame("Frame")
	f:SetScript("OnEvent", function(_, _, unit) if unit == "target" then F.targetDied() end end)
	if f.RegisterUnitEvent then f:RegisterUnitEvent("UNIT_HEALTH", "target") else f:RegisterEvent("UNIT_HEALTH") end
end
NR.on("LOOT_READY", function() F.lootOpened() end)
NR.on("LOOT_OPENED", function() F.lootOpened() end)
NR.on("CHAT_MSG_LOOT", function(msg) F.loot(msg) end)
NR.on("CHAT_MSG_MONEY", function(msg) F.money(msg) end)
-- a quest taken or handed in ends the stretch: one already long and worth it is kept as a farm,
-- a shorter one was questing
local function questing()
	if run and run.timed then return end         -- a farm you timed yourself: quests don't end it
	F.stop()                                     -- long and worth it already: kept, like any other
	killed = 0
end
NR.on("QUEST_TURNED_IN", questing)
NR.on("QUEST_ACCEPTED", questing)
-- a farm you timed carries over a /reload (and a short log out); any other ends here
NR.on("PLAYER_LOGOUT", function()
	local g = type(NakisRoadChar) == "table" and NakisRoadChar.gold
	if type(g) == "table" then
		local n = now()
		g.active, g.last = (g.active or 0) + math.min(math.max(0, n - (g.last or n)), F.IDLE), n
	end
	if run and run.timed then
		if type(NakisRoadChar) ~= "table" then NakisRoadChar = {} end
		run.outAt = now()
		NakisRoadChar.farmRun = run
		return
	end
	F.stop(true)
end)
NR.on("PLAYER_LOGIN", function()
	local c = NakisRoadChar
	local r = type(c) == "table" and c.farmRun
	if type(c) == "table" then c.farmRun = nil end
	if type(r) == "table" and r.timed and type(r.items) == "table" and type(r.start) == "number" then
		r.nodes, r.picked, r.kills, r.loot, r.at = r.nodes or {}, r.picked or {}, r.kills or 0, r.loot or 0, r.at or {}
		-- the time you were logged out is not farming time: the clock starts again where it stopped
		local away = math.max(0, now() - (r.outAt or r.last or r.start))
		r.began = r.began or r.start
		r.start = r.start + away
		r.outAt, r.last = nil, now()
		if r.seen then r.seen = r.seen + away end
		run = r
		if away > F.AWAY then F.stop() end      -- a night away: it ended when you logged out, and is kept
	end
end)

-- ---------------------------------------------------------------- a farm you time
-- Start: a farm from now that only Stop ends (quests, breaks and ten quiet minutes don't).
function F.start()
	if run and run.timed then return end
	F.stop(true)
	local m, x, y = here()
	local t = now()
	run = { start = t, last = t, value = 0, coins = 0, items = {}, map = m, x = x, y = y, nodes = {}, picked = {}, kills = 0, loot = 0, at = {}, timed = true }
	killed = 0
	if NR.say then NR.say("Farm started. Stop it on the Worth farming page.") end
	F.soon()
	if F.changed then F.changed() end
end
function F.finish()
	if not (run and run.timed) then return end
	F.stop()
	F.soon()
	if F.changed then F.changed() end
end
function F.timing() return run and run.timed and true or false end

-- ---------------------------------------------------------------- gold while you play
-- { start, last, active, coin, loot, quest }: kept per character so a /reload doesn't lose it.
local function tally()
	if type(NakisRoadChar) ~= "table" then NakisRoadChar = {} end
	local c = NakisRoadChar
	local t = c.gold
	if type(t) ~= "table" then
		local n = now()
		t = { start = n, last = n, active = 0, coin = 0, loot = 0, quest = 0 }
		c.gold = t
	end
	return t
end
F.tally = tally
-- logging in after a while away starts a new count
function F.fresh()
	local c = NakisRoadChar
	local t = type(c) == "table" and c.gold
	if type(t) == "table" and now() - (t.last or 0) <= F.TALLY_FRESH then t.last = now() return end      -- (the time away was not played)
	if type(c) == "table" then c.gold = nil end
	tally()
end
local function tallyAdd(kind, value)
	local t = tally()
	if not t or not value or value <= 0 then return end
	local n = now()
	t.active = t.active + math.min(math.max(0, n - (t.last or n)), F.IDLE)
	t.last = n
	t[kind] = (t[kind] or 0) + value
	F.soon()
end
F.tallyAdd = tallyAdd
-- what the count says: copper in all, copper an hour (nil until there's enough play to say), seconds of play
function F.gold()
	local t = tally()
	if not t then return nil end
	local all = (t.coin or 0) + (t.loot or 0) + (t.quest or 0)
	local secs = t.active + math.min(math.max(0, now() - (t.last or now())), F.IDLE)
	local hour = secs >= F.TALLY_AFTER and math.floor(all * 3600 / secs) or nil
	return all, hour, secs, t
end

-- the card's foot after a burst of loot: one redraw a moment later, only when its words moved
local waiting, lastLine = false, nil
function F.soon()
	if waiting or not (C_Timer and C_Timer.After) then return end
	waiting = true
	C_Timer.After(2, function()
		waiting = false
		local line = F.footLine()
		if line == lastLine then return end
		lastLine = line
		local W = NR.window
		if W and W.draw and NakisRoadWindow and NakisRoadWindow:IsShown() then W.draw() end
	end)
end

NR.on("PLAYER_LOGIN", function() F.fresh() end)
-- a quest's reward coin (the event brings it: quest, xp, money)
NR.on("QUEST_TURNED_IN", function(_, _, money) tallyAdd("quest", tonumber(money)) end)

-- The farm going on, while it is one: its seconds, what it came to and the gold an hour.
function F.current()
	local r = run
	if not r then return nil end
	local t = now()
	if r.timed then
		local secs = math.max(1, t - r.start)
		return secs, r.value, math.floor(r.value * 3600 / secs), r
	end
	if t - r.last > F.GAP then F.stop() return nil end
	local secs = math.max(1, r.last - r.start)
	if secs < F.LINE_AFTER or r.value < F.enough() * secs / 3600 then return nil end
	return secs, r.value, math.floor(r.value * 3600 / secs), r
end
function F.forTests(r, keep) if not keep then run = r end return run end

-- Money as the game writes it on cards, short: "31g", "4g 20s", "65s", "12c".
function F.coins(c)
	c = math.floor(math.abs(c or 0) + 0.5)
	local g, s = math.floor(c / 10000), math.floor(c / 100) % 100
	if g >= 100 then return g .. "g" end
	if g > 0 then return s > 0 and (g .. "g " .. s .. "s") or (g .. "g") end
	if s > 0 then return s .. "s" end
	return (c % 100) .. "c"
end
-- An hour's worth, rounded the way people say it: whole gold from a gold up.
function F.round(c) return c and c >= 10000 and math.floor(c / 10000 + 0.5) * 10000 or c end
-- In-game coins, with the game's own coin pictures: "1|T..gold..|t 20|T..silver..|t".
local GOLD_T = "|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:1:0|t"
local SILVER_T = "|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:1:0|t"
local COPPER_T = "|TInterface\\MoneyFrame\\UI-CopperIcon:0:0:1:0|t"
function F.coinsT(c)
	c = math.floor(math.abs(c or 0) + 0.5)
	local g, s, k = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
	if g > 0 then return g .. GOLD_T .. (s > 0 and (" " .. s .. SILVER_T) or "") end
	if s > 0 then return s .. SILVER_T .. (k > 0 and (" " .. k .. COPPER_T) or "") end
	return k .. COPPER_T
end

-- ---------------------------------------------------------------- bags full
-- When your bags fill: what is in them (at its price, and what a vendor would pay) and the nearest
-- vendor, said once a fill. F.full holds it while they stay full, for the card's line.
local function bagSlots()
	local free, all = 0, 0
	for bag = 0, 4 do
		local n, family = C_Container.GetContainerNumFreeSlots(bag)
		if (family or 0) == 0 then
			free = free + (n or 0)
			all = all + (C_Container.GetContainerNumSlots(bag) or 0)
		end
	end
	return free, all
end
-- What your bags hold: at its price (bound things at what a vendor pays) and all of it at a vendor.
function F.bagWorth()
	local worth, vend = 0, 0
	if not (C_Container and C_Container.GetContainerItemInfo) then return 0, 0 end
	for bag = 0, 4 do
		for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
			local ok, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
			if ok and type(info) == "table" and info.itemID then
				local n, v = info.stackCount or 1, vendorOf(info.itemID) or 0
				vend = vend + v * n
				worth = worth + (info.isBound and v or (F.worth(info.itemID, F.seen or F.mats) or 0)) * n
			end
		end
	end
	return worth, vend
end
local wasFull, saidAt = false, nil      -- saidAt: nil when the next fill should be said
function F.checkBags()
	if not (C_Container and C_Container.GetContainerNumFreeSlots and C_Container.GetContainerNumSlots) then return end
	local free, all = bagSlots()
	local full = all > 0 and free == 0
	if free >= F.BAGS_ROOM then saidAt = nil end
	if full and not wasFull then
		local worth, vend = F.bagWorth()
		F.full = { worth = worth, vend = vend }
		local N = NR.nearest
		local ok, near = pcall(function() return N and N.nearLine and N.nearLine("vendor") end)
		if NR.say and not (saidAt and now() - saidAt < F.BAGS_AGAIN) then
			saidAt = now()
			NR.say(("Bags full: about %s in them, %s of it at a vendor.%s"):format(F.coins(worth), F.coins(vend),
				ok and near and (" " .. near .. " (/ember nearest takes you).") or ""))
		end
	elseif not full then
		F.full = nil
	end
	wasFull = full
end
NR.on("BAG_UPDATE_DELAYED", function() F.checkBags() end)

-- The card's foot, while you farm (lowest of its lines; the card asks, nothing here pushes).
function F.footLine()
	if F.full and F.current() then return ("Bags full: about %s in them · /ember nearest"):format(F.coins(F.full.worth)) end
	local secs, value, hour, r = F.current()
	if secs then
		if secs < F.TALLY_AFTER then            -- a farm you just started: too soon to say an hour
			return ("Your farm: %s in %d min"):format(F.coins(value), math.floor(secs / 60 + 0.5))
		end
		return ("%s: %s in %d min · about %s an hour"):format(r.timed and "Your farm" or "Farming", F.coins(value),
			math.floor(secs / 60 + 0.5), F.coins(hour))
	end
	local all, perHour = F.gold()
	if not (all and all > 0) then return nil end
	if not perHour then return ("This session: %s"):format(F.coins(all)) end   -- the hour once there's enough play to say
	return ("This session: %s · about %s an hour"):format(F.coins(all), F.coins(F.round(perHour)))
end
-- The session's gold alone, short, for a small figure on the card: "12g 40s", nil before any.
-- and, once there is enough play to say, the hour beside it: "12g 40s", "30g/h"
function F.sessionShort()
	local all, perHour = F.gold()
	if not (all and all > 0) then return nil end
	return F.coins(all), perHour and perHour > 0 and (F.coins(F.round(perHour)) .. "/h") or nil
end
-- its tooltip, worked out in the farm folder (loaded on the first hover, never at login)
function F.footTip() if F.load() and F.footTipFull then return F.footTipFull() end end

-- ---------------------------------------------------------------- item tooltips
-- never double up. When Auctionator or DaylightUI already prints prices on the item
-- tooltip, we add only the call, "Best sold at the auction house" or "Best sold to a vendor". With
-- neither, just the price: "Auction: 9s", over "Vendor: 1s" (NakisEmber_Tips S.itemVendor).
function F.othersPrice()
	local dui = tbl(DaylightUI) and tbl(DaylightUI.AuctionPrices)
	if dui then return true end
	if not tbl(Auctionator) then return false end
	local cfg = tbl(Auctionator.Config)
	local opts = cfg and tbl(cfg.Options)
	if opts and type(cfg.Get) == "function" and opts.AUCTION_TOOLTIPS ~= nil then
		local ok, on = pcall(cfg.Get, opts.AUCTION_TOOLTIPS)
		if ok then return on and true or false end
	end
	return true   -- Auctionator is on; it prints its prices unless told not to
end

-- "Auction: 9s", or for more than one "Auction: 9s (1g 80s for 20)"
function F.tipMoney(word, each, n)
	return n and n > 1 and ("%s: %s (%s for %d)"):format(word, F.coinsT(each), F.coinsT(each * n), n) or word .. ": " .. F.coinsT(each)
end
-- how old a price is, in days as you would say it: "today", "yesterday", "3 days ago" (nil: not known)
function F.tipAge(age)
	if not age then return nil end
	local d = tbl(date and date("*t", now()))
	local days = math.ceil((age - (d and d.hour * 3600 + d.min * 60 + d.sec or 0)) / 86400)
	return days <= 0 and "today" or days == 1 and "yesterday" or days .. " days ago"
end
function F.tipLine(id, n, noAdvice)
	if type(id) ~= "number" then return end
	local where, ah, v = F.verdict(id)
	-- which is better takes both prices: with no auction price known there is nothing to say
	if not (where and ah) then return end
	if F.othersPrice() or not NR.opt("tipPrice") then
		return not noAdvice and NR.opt("tipSell") and (where == "auction" and "Best sold at the auction house" or "Best sold to a vendor")
	end
	local p, _, age = F.price(id, true)
	local line, when = F.tipMoney("Auction", p, n), F.tipAge(age)
	return line .. (when and (", %s%s|r"):format(NR.hex(NR.tips.INK.quiet), when) or ""), where == "auction" and "text"      -- (the one that pays more after the cut stands out)
end

-- The last of our lines on an item's box. The price is a fact, so it is there whenever it could be sold at
-- all (not a bound thing or a vendor's own goods), also when you have none. The advice only
-- where selling is a question: you have it, no quest wants it, it is no upgrade and you don't wear it.
function F.tipRows(ctx)
	if ctx.bound or ctx.stock then return end
	local hold = ctx.keep or ctx.upgrade or ctx.worn or ctx.fromSaid and (ctx.all or 0) == 0      -- (none: where to get it was said instead)
	local ok, line, lit = pcall(F.tipLine, ctx.id, ctx.own, hold)
	if ok and line then return { { ctx.yours and line:gsub("^Best sold", "Extras sell best") or line, lit or "quiet" } } end
end
NR.tips.provide("item", "sell", 40, F.tipRows)
