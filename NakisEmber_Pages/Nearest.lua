-- Embertrace Pages (loaded on demand): Nearest. "Where's the closest repair?" Right-click the card's title strip and a small
-- menu lists the nearest of each of these, by the time it takes to get there
-- from where you stand:
--   Repair: Tharm, 140 yd          Vendor: Kurran Steele, 60 yd
--   Warrior trainer: Frang, 80 yd  Mailbox: 40 yd
--   Innkeeper: Grosk, 120 yd       Flight master: Razor Hill, 4 min
-- From level 40, until you have learned it, your race's riding trainer is a row too ("Riding trainer:
-- Xar'Ti, 4 min"): the guide has said "Riding: see Xar'Ti in Durotar" since the ding, this takes you there.
-- Once you ride, the seller who has your free first mount takes its place until you have it.
-- Click one and the arrow takes you there; the route waits. Opening that person's window (or the
-- mailbox) gives the arrow back to the route, as does clicking the same line again.
-- The town line on the card ("In town: Sell & repair") uses the same: a click on it walks you to
-- the nearest repair or vendor, and its tooltip names them.
-- Where they stand: vendors and mailboxes from Data/Services.lua (route/build_services.py), the
-- class trainers, innkeepers and flight masters the guide already ships. Whether a vendor repairs
-- is learned when you open their window (a few lines of saved data, account wide), on top of the
-- few whose title says they work arms or armour.
-- Cost: nothing until you ask: this and Services.lua are loaded the first time you do (NakisEmber/
-- Polish.lua stands in until then, and learns the vendors). The lists are read once per ask,
-- nothing is kept, and no timer runs.

local NR = _G.EmbertracePagesHost
if not NR or not NR.nearest then return end
local S = NR.nearest

S.KINDS = { "repair", "vendor", "trainer", "riding", "mount", "mail", "inn", "flight" }
S.LABEL = { repair = "Repair", vendor = "Vendor", trainer = "Class trainer", riding = "Riding trainer", mount = "Free mount", mail = "Mailbox", inn = "Innkeeper", flight = "Flight master", vault = "Guild bank" }
-- The guild banks (map, x, y, side), as the game's own "Guild Vault" was seen standing there (questdb/data/objects.json).
-- Not a row of the menu: only an errand for the guild asks for one (NakisEmber_Guild, Track.lua).
S.VAULTS = "1413,62.7,37.5,B;1434,26.6,76.4,B;1446,52.3,28.8,B;1452,61.2,37,B;1453,63.7,80.8,A;1454,49,69.7,H;1455,33.8,60.3,A;1455,35.4,63.1,A;1455,31.6,59.4,A;1456,43.4,59,H;1457,38.9,44.1,A;1457,40.1,42.2,A;1458,65.2,43.5,H;1458,65.9,40.9,H;1458,64.3,46.9,H;1458,67.6,41.6,H;2521,57.6,76.9,B;2548,76.8,54.3,B"
S.PICK = 3            -- the few nearest in a straight line are then timed properly (a flight can win)
S.FLY_CHECK = 500     -- yards: nearer than this, walking is always the quickest
S.MINS = 120          -- seconds: a list whose farthest row is this far or more is told in minutes
S.THERE = 40          -- yards: a window opened this close to where the arrow points means you are there

local T = function() return NR.travel end

local function side() return ((UnitFactionGroup and UnitFactionGroup("player")) or ""):sub(1, 1) end

-- ---------------------------------------------------------------- where each kind stands
-- each(kind, fn) calls fn(map, x, y, name) for every one of your side.
local function eachVendor(me, fn, repairOnly)
	local mend = S.learned() or {}
	local src = NR.services and NR.services.vendors
	if type(src) == "string" then
		for id, m, x, y, s, fix, name in src:gmatch("(%d+),(%d+),([%d%.]+),([%d%.]+),(%a),(%d),([^\n]*)") do
			if s == "B" or s == me then
				local known = mend[tonumber(id)]
				local repairs = known and known:sub(1, 1) == "1" or (known == nil and fix == "1")
				if not repairOnly or repairs then fn(tonumber(m), tonumber(x), tonumber(y), name) end
			end
		end
	end
	for _, v in pairs(mend) do
		local can, m, x, y, s, name = tostring(v):match("^(%d),(%d+),([%d%.]+),([%d%.]+),(%a),(.*)$")
		if m and (s == "B" or s == me) and (not repairOnly or can == "1") then fn(tonumber(m), tonumber(x), tonumber(y), name) end
	end
end

local function each(kind, fn)
	local me = side()
	if kind == "vendor" or kind == "repair" then
		eachVendor(me, fn, kind == "repair")
	elseif kind == "mail" then
		local src = NR.services and NR.services.mail
		if type(src) == "string" then
			for m, x, y in src:gmatch("(%d+),([%d%.]+),([%d%.]+)") do fn(tonumber(m), tonumber(x), tonumber(y), nil) end
		end
	elseif kind == "vault" then
		for m, x, y, s in S.VAULTS:gmatch("(%d+),([%d%.]+),([%d%.]+),(%a)") do
			if s == "B" or s == me then fn(tonumber(m), tonumber(x), tonumber(y), nil) end
		end
	elseif kind == "inn" then
		for _, t in ipairs(NR.inns or {}) do
			if t[4] == "B" or t[4] == me then fn(t[1], t[2], t[3], ((t[5] or ""):gsub("^Innkeeper ", ""))) end
		end
	elseif kind == "riding" then
		-- your race's trainer, only while riding is open to you and not yet learned (Train.lua T.ride)
		local r = NR.train and NR.train.ride and NR.train.ride()
		if r and r[6] and r[7] then fn(r[3], r[6], r[7], r[2]) end
	elseif kind == "mount" then
		-- and then the sellers who have your first mount for nothing, until it is yours (Train.lua T.mounts)
		for _, m in ipairs(NR.train and NR.train.mounts and NR.train.mounts() or {}) do fn(m[3], m[4], m[5], m[2]) end
	elseif kind == "trainer" then
		local list = NR.train and NR.train.trainers and NR.train.trainers() or {}
		for _, t in ipairs(list) do fn(t[4], t[5], t[6], t[2]) end
	elseif kind == "flight" then
		-- (Nighthaven's druid flights serve druids only)
		local class = UnitClass and select(2, UnitClass("player"))
		for _, f in pairs(NR.flights or {}) do
			if type(f) == "table" and (f[4] == "B" or f[4] == me) and (not f.class or f.class == class) then
				fn(f[1], f[2], f[3], type(f[5]) == "string" and (f[5]:match("^[^,]+") or f[5]) or nil)
			end
		end
	end
end

-- The other side's guarded towns (Data/Towns.lua) in world yards: nothing is offered inside one.
local function enemyTowns(me)
	local out = {}
	for m, x, y, r, o in (NR.towns or ""):gmatch("(%d+),([%d%.]+),([%d%.]+),(%d+),(%a)") do
		if o ~= me then
			local c, wx, wy = T().world(tonumber(m), tonumber(x), tonumber(y))
			if c then out[#out + 1] = { c, wx, wy, tonumber(r) } end
		end
	end
	return out
end

-- ---------------------------------------------------------------- the nearest
-- The nearest of one kind from where you stand: { kind, name, pos = { map, x, y }, yards, secs, fly }
-- or nil. Ranked by time: the few nearest in a straight line, then the quickest way to each.
function S.find(kind, here, towns)
	local Tr = T()
	if not (Tr and Tr.where and Tr.world) then return nil end
	if not here then
		local map, mx, my = Tr.where()
		if not map then return nil end
		here = { map, mx, my }
	end
	local pc, px, py = Tr.world(here[1], here[2], here[3])
	if not pc then return nil end
	towns = towns or enemyTowns(side())
	local best = {}
	each(kind, function(m, x, y, name)
		if not (m and x and y) then return end
		local c, wx, wy = Tr.world(m, x, y)
		if c ~= pc or not wx then return end
		for _, t in ipairs(towns) do
			if t[1] == c and (wx - t[2]) ^ 2 + (wy - t[3]) ^ 2 <= t[4] * t[4] then return end
		end
		local d = math.sqrt((wx - px) ^ 2 + (wy - py) ^ 2)
		if #best < S.PICK or d < best[#best].yards then
			local e = { kind = kind, name = name, pos = { m, x, y }, yards = d }
			local i = #best + 1
			while i > 1 and best[i - 1].yards > d do best[i] = best[i - 1] i = i - 1 end
			best[i] = e
			if #best > S.PICK then best[#best] = nil end
		end
	end)
	local run = Tr.speed and Tr.speed() or 7
	local pick
	for _, e in ipairs(best) do
		e.secs = e.yards / run
		if e.yards > S.FLY_CHECK and Tr.ground then
			local g = Tr.ground(here, e.pos)
			if g and g < e.secs then e.secs, e.fly = g, true end
		end
		if not pick or e.secs < pick.secs then pick = e end
	end
	return pick
end

-- Every kind that has one near you, nearest first (in the unit the list is told in; S.KINDS
-- order between two the same).
function S.list()
	local Tr = T()
	if not (Tr and Tr.where and Tr.world) then return {} end
	local map, mx, my = Tr.where()
	if not map then return {} end
	local here, towns, out = { map, mx, my }, enemyTowns(side()), {}
	for i, kind in ipairs(S.KINDS) do
		local e = S.find(kind, here, towns)
		if e then e.order = i out[#out + 1] = e end
	end
	return S.sort(out)
end

function S.sort(list)
	local by = S.unit(list) == "yd" and "yards" or "secs"
	table.sort(list, function(a, b)
		local x, y = a[by] or 0, b[by] or 0
		if x ~= y then return x < y end
		return (a.order or 0) < (b.order or 0)
	end)
	return list
end

-- "140 yd", in tens like the box on the card; "4 min" once it is two minutes or more away. A list
-- wears one unit: minutes only when its farthest row is two minutes or more,
-- else yards for every row, so close rows are never all "1 min".
function S.unit(list)
	for _, e in ipairs(list or {}) do if (e.secs or 0) >= S.MINS then return "min" end end
	return "yd"
end
function S.far(e, unit)
	unit = unit or S.unit({ e })
	if unit == "yd" then return ("%d yd"):format(math.max(10, math.floor(e.yards / 10 + 0.5) * 10)) end
	return ("%d min"):format(math.max(1, math.floor((e.secs or 0) / 60 + 0.5)))
end

function S.label(kind)
	if kind == "trainer" then
		local className = UnitClass and UnitClass("player")
		if type(className) == "string" and className ~= "" then return className .. " trainer" end
	end
	return S.LABEL[kind] or kind
end

-- "Repair: Tharm, 140 yd"; a mailbox has no name: "Mailbox: 40 yd"
function S.line(e, unit)
	local name = e.name and e.name ~= "" and (e.name .. ", ") or ""
	return ("%s: %s%s"):format(S.label(e.kind), name, S.far(e, unit))
end

-- "Nearest repair: Tharm, 140 yd", for a tooltip
function S.nearLine(kind)
	local e = S.find(kind)
	if not e then return nil end
	local name = e.name and e.name ~= "" and (e.name .. ", ") or ""
	return ("Nearest %s: %s%s"):format(S.label(kind):lower(), name, S.far(e))
end

-- ---------------------------------------------------------------- the arrow
local trip
function S.going(e)
	local A = NR.arrow
	local t = A and A.trip
	if not (trip and t == trip) then      -- (somebody else's way to the same person: the craft page's, the map's)
		return t and e and e.name and t.name == e.name and t[1] == e.pos[1] and math.abs((t[2] or 0) - e.pos[2]) < 0.5 and math.abs((t[3] or 0) - e.pos[3]) < 0.5 or false
	end
	if e == nil then return true end
	return trip.nearKind == e.kind and trip[1] == e.pos[1] and trip[2] == e.pos[2] and trip[3] == e.pos[3]
end

function S.stop()
	local mine = S.going()
	trip = nil
	if mine then NR.arrow.detour(nil) end
end

function S.go(e)
	local A = NR.arrow
	if not (e and e.pos and A and A.detour) then return end
	if S.going(e) then trip = nil A.detour(nil) return end
	A.detour({ e.pos[1], e.pos[2], e.pos[3] }, e.name or S.label(e.kind))
	trip = A.trip
	if trip then trip.nearKind = e.kind end
	if not (NakisRoadWindow and NakisRoadWindow:IsShown()) then NR.say("the arrow shows with the card. /ember show brings it back.") end
end

-- The nearest of the first kind that has one (the town line: a repair, else any vendor).
function S.goKind(...)
	for i = 1, select("#", ...) do
		local e = S.find((select(i, ...)))
		if e then S.go(e) return e end
	end
	NR.say(("no %s known close by."):format(S.label((select(1, ...)) or "vendor"):lower()))
end

-- ---------------------------------------------------------------- the menu
-- The quick menu's own window (Polish.lua P.list): what, who, how far.
function S.menu(owner)
	local list = S.list()
	local unit = S.unit(list)
	local rows = {}
	for _, e in ipairs(list) do
		rows[#rows + 1] = { S.label(e.kind), who = e.name ~= "" and e.name or nil, ink = e.kind == "flight" and "place" or "who",
			far = S.far(e, unit), on = S.going(e), fn = function() S.go(e) end }
	end
	if #list == 0 then rows[1] = { "Nothing known close by" } end
	if S.going() then rows[#rows + 1] = { "Back to the route", fn = function() S.stop() end } end
	NR.polish.list(owner, { title = "Nearest", rows = rows })
	return list
end

-- There: opening their window gives the arrow back to the route. Only near the spot the arrow
-- points at, so a word with a quest giver on the way does not call the trip off.
local function arrived()
	if not (trip and S.going()) then trip = nil return end
	local Tr = T()
	if Tr and Tr.where and Tr.world then
		local map, mx, my = Tr.where()
		if not map then return end                  -- inside, where the game says no place: you are not at it
		local pc, px, py = Tr.world(map, mx, my)
		local c, wx, wy = Tr.world(trip[1], trip[2], trip[3])
		if pc and c and (pc ~= c or (wx - px) ^ 2 + (wy - py) ^ 2 > S.THERE * S.THERE) then return end
	end
	S.stop()
end
for _, ev in ipairs({ "MERCHANT_SHOW", "MAIL_SHOW", "TRAINER_SHOW", "TAXIMAP_OPENED", "GOSSIP_SHOW", "GUILDBANKFRAME_OPENED" }) do NR.on(ev, arrived) end

-- /ember nearest: the list, said in the chat.
function S.sayAll()
	local list = S.list()
	if #list == 0 then NR.say("nothing known close by.") end
	for _, e in ipairs(list) do NR.say(S.line(e, S.unit(list))) end
	return list
end
