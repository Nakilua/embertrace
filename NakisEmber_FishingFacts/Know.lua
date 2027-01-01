-- What the journal knows about fishing: every water and what bites in it, schools and wrecks, what a catch is worth
-- and what is made of it, tackle, and the road from 1 to 300. The facts lie packed in Data/ (route/build_fishing.py
-- says whose they are); a string is taken apart the first time a page asks, and what is made is kept, so asking at
-- every redraw costs nothing. Every table handed out is shared: read it, never write in it.
local NR = _G.EmbertraceFishingHost
if not NR or not NR.kit then return end
local F = NR.fishing
local J = F.j
local W = J.know or {}                        -- (Kit.lua made it: whoever asked it first had this folder loaded)
setmetatable(W, nil)
J.know = W

local floor, max, min, sqrt, log = math.floor, math.max, math.min, math.sqrt, math.log
local NONE = {}                         -- the answer for what nobody knows

-- ---------------------------------------------------------------- reading the strings
local function data(name) return J.data and J.data[name] or "" end
local function lines(name) return data(name):gmatch("[^\n]+") end
local function cells(line)
	local t, n = {}, 0
	for c in (line .. "|"):gmatch("([^|]*)|") do
		n = n + 1
		if c ~= "" then t[n] = c end
	end
	return t
end
local function nums(s, by)
	local t, n = {}, 0
	for v in (s or ""):gmatch("%-?[%d%.]+") do n = n + 1 t[n] = tonumber(v) / (by or 1) end
	return t
end
-- { [first cell] = its line }, or the lines where many begin alike
local firsts = {}
local function line(name, id)
	local t = firsts[name]
	if not t then
		t = {}
		for l in lines(name) do t[l:match("^[^|]+")] = l end
		firsts[name] = t
	end
	return t[tostring(id)]
end
-- what is only ever looked at one page at a time is kept for the last few pages: { n = how many, [id] = answer }
local FEW = 12
local function keep(cache, id, v)
	if cache.n >= FEW then for k in pairs(cache) do cache[k] = nil end cache.n = 0 end
	cache.n, cache[id] = cache.n + 1, v
	return v
end
-- the lines under "#map"
local parts = {}
local function under(name, map)
	local t = parts[name]
	if not t then
		t = {}
		for id, a, b in data(name):gmatch("#(%d+)\n()[^#]*()") do t[tonumber(id)] = { a, b - 1 } end
		parts[name] = t
	end
	local at = t[map]
	return at and data(name):sub(at[1], at[2]) or nil
end

-- ---------------------------------------------------------------- you, and how far things are
local function foreign() local l = GetLocale and GetLocale() return l ~= nil and l ~= "enUS" and l ~= "enGB" end
local function mySide()
	local f = UnitFactionGroup and UnitFactionGroup("player")
	return f == "Alliance" and "A" or f == "Horde" and "H" or nil
end
local function myLevel() return UnitLevel and UnitLevel("player") or 60 end
local function here()
	local T = NR.travel
	if not (T and T.where) then return nil end
	local ok, map, x, y = pcall(T.where)
	if ok then return map, x, y end
end
local function landOf(map)
	local z = map and W.zone(map)
	if z then return z.land end
	local G = NR.gathering
	local ok, c = pcall(G and G.continent or type, map)
	if ok and (c == "K" or c == "E") then return c end
	ok, c = pcall(NR.travel and NR.travel.world or type, map, 50, 50)
	return ok and (c == 1 and "K" or c == 0 and "E") or nil
end
-- yards from one place to another, nil when the game can't say or they lie on different lands
local function yards(m1, x1, y1, m2, x2, y2)
	if not (x1 and x2) then return nil end
	local z = m1 == m2 and W.zone(m1)
	if z and z.w then return sqrt(((x1 - x2) * z.w / 100) ^ 2 + ((y1 - y2) * z.h / 100) ^ 2) end
	local T = NR.travel
	if not (T and T.world) or not m1 or not m2 then return nil end
	local ok, a, ax, ay = pcall(T.world, m1, x1, y1)
	local ok2, b, bx, by = pcall(T.world, m2, x2, y2)
	if ok and ok2 and a and a == b and ax and bx then return sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) end
end

-- ---------------------------------------------------------------- when it bites (the realm's own clock)
local WHEN = { w = "winter", s = "summer", d = "day", n = "night" }
local TIMES = {
	winter = "Bites from late September to March", summer = "Bites from late March to September",
	day = "Bites from 6 in the morning to 9 at night", night = "Bites from 6 in the evening to noon",
}
local hour, day, read = 12, 101, nil
local function clock()
	local t = GetTime and GetTime() or 0
	if read and t - read < 60 and t >= read then return end
	read = t
	local C = C_DateAndTime and C_DateAndTime.GetCurrentCalendarTime
	local ok, d = pcall(C or type, nil)
	if ok and type(d) == "table" and d.month then
		hour, day = d.hour or 12, d.month * 100 + (d.monthDay or 1)
	else
		if GetGameTime then hour = GetGameTime() or 12 end
		if date then day = (tonumber(date("%m")) or 1) * 100 + (tonumber(date("%d")) or 1) end
	end
end
function W.now(when)                    -- does it bite now?
	if not when then return true end
	clock()
	if when == "day" then return hour >= 6 and hour < 21 end
	if when == "night" then return hour >= 18 or hour < 12 end
	if when == "summer" then return day >= 320 and day <= 922 end
	return day >= 923 or day <= 320
end
function W.whenText(when) return when and TIMES[when] or nil end

-- ---------------------------------------------------------------- the catches
local fish, album
local function catches()
	if fish then return fish end
	fish, album = {}, {}
	for l in lines("fish") do
		local c = cells(l)
		local id, has = tonumber(c[1]), c[8] or ""
		fish[id] = {
			id = id, name = c[2], q = tonumber(c[3]), kind = c[4], icon = tonumber(c[5]), vendor = tonumber(c[6]), usual = tonumber(c[7]),
			water = has:find("w") ~= nil, pool = has:find("p") ~= nil, fountain = has:find("f") ~= nil, raw = has:find("r") ~= nil,
			sure = has:find("s") ~= nil, new = has:find("n") ~= nil, when = WHEN[c[9]], tip = c[10], wish = c[11],
		}
		local a = album[c[4]]
		if not a then a = {} album[c[4]] = a end
		a[#a + 1] = id
	end
	return fish
end
function W.fish(id) return id and catches()[id] or nil end
function W.album(key) catches() return album[key] or NONE end
W.kinds = {
	{ key = "fish", title = "Fish", blurb = "For the pan, the flask and the market." },
	{ key = "record", title = "Record fish", blurb = "The big ones. A vendor pays a good price for each." },
	{ key = "wreck", title = "Chests and wreck goods", blurb = "What went down with the ships: chests, trunks, rum and weed." },
	{ key = "full", title = "Something inside", blurb = "Fish and clams that swallowed something. Open them and see." },
	{ key = "odd", title = "Odd things", blurb = "What people lost and the water kept." },
	{ key = "coin", title = "Wishing coins", blurb = "Old wishes out of Dalaran's fountain. Everyone who threw one had a name." },
	{ key = "quest", title = "Only on a quest", blurb = "These bite only while you are on their quest." },
	{ key = "contest", title = "The Stranglethorn contest", blurb = "Every Sunday the coast fills with Tastyfish for two hours." },
}

-- a thing you don't fish up: what a recipe takes or makes, what lies in a trunk
local goods = {}
local function good(id)
	local g = goods[id]
	if g == nil then
		local l = line("goods", id)
		local c = l and cells(l)
		g = c and { name = c[2], vendor = tonumber(c[3]), usual = tonumber(c[4]) } or false
		goods[id] = g
	end
	return g or nil
end
local tackle                            -- { [id] = row }, further down
function W.name(id)
	if not id then return nil end
	if NR.itemInfo then
		local ok, name = pcall(NR.itemInfo, id)
		if ok and type(name) == "string" and name ~= "" then return name end
	end
	local e = W.fish(id) or good(id) or tackle(id)
	return e and e.name or nil
end
function W.icon(id)
	if not id then return nil end
	local e = W.fish(id) or tackle(id)
	if e and e.icon then return e.icon end
	local ok, tex = pcall(NR.prof and NR.prof.icon or type, id)
	return ok and tex ~= "number" and tex or nil
end

-- ---------------------------------------------------------------- what it is worth
local function box(id) local l = line("boxes", id) return l and cells(l) end
function W.worth(id)
	if not id then return nil end
	local e = W.fish(id) or good(id)
	local v = e and e.vendor or 0
	if NR.farm and NR.farm.worth then
		local ok, c, from = pcall(NR.farm.worth, id)
		if ok and c and c > 0 then
			if from ~= "vendor" then return c, "auction" end
			v = max(v, c)
		end
	end
	local u = e and e.usual or 0
	if e and (e.kind == "wreck" or e.kind == "full") then       -- a trunk is worth what lies in it
		local b = box(id)
		u = max(u, b and tonumber(b[2]) or 0)
	end
	if u > v then return u, "usual" end
	if v > 0 then return v, "vendor" end
end

local inside = {}
function W.inside(id)
	if not id then return nil end
	local t = inside[id]
	if t == nil then
		local b = box(id)
		t = b and { opened = tonumber(b[4]), more = tonumber(b[5]), vendor = tonumber(b[3]), worth = tonumber(b[2]) } or false
		for i, how, n in (b and b[6] or ""):gmatch("(%d+):(=?)([%d%.]+)") do
			i, n = tonumber(i), tonumber(n)
			t[#t + 1] = { id = i, name = W.name(i), pct = how == "" and n or nil, seen = how ~= "" and n or nil }
		end
		inside[id] = t
	end
	if t then return t, t.worth end
end

-- ---------------------------------------------------------------- zones
local zones, order
local function allZones()
	if zones then return zones end
	zones = {}
	for l in lines("zones") do
		local c = cells(l)
		local base, w, h = tonumber(c[3]), (c[11] or ""):match("(%d+),(%d+)")
		local z = {
			map = tonumber(c[1]), name = c[2], base = base, bite = base and max(1, base), safe = base and base + 95, cast = tonumber(c[4]),
			guess = c[5] and true or nil, lo = tonumber(c[6]), hi = tonumber(c[7]), side = c[8], land = c[9], city = c[10] and true or nil,
			w = tonumber(w), h = tonumber(h), fresh = c[12], sea = c[13], partFresh = c[14], partSea = c[15], caught = c[16],
		}
		if foreign() then
			local ok, info = pcall(C_Map and C_Map.GetMapInfo or type, z.map)
			if ok and type(info) == "table" and info.name then z.name = info.name end
		end
		zones[z.map] = z
	end
	return zones
end
function W.zone(map) return map and allZones()[map] or nil end
function W.zones()                      -- every zone with water, the easiest first
	if order then return order end
	order = {}
	for map in pairs(allZones()) do if under("waters", map) then order[#order + 1] = map end end
	table.sort(order, function(a, b)
		local x, y = zones[a], zones[b]
		if (x.base or 999) ~= (y.base or 999) then return (x.base or 999) < (y.base or 999) end
		if (x.city or false) ~= (y.city or false) then return not x.city end
		if (x.lo or 99) ~= (y.lo or 99) then return (x.lo or 99) < (y.lo or 99) end
		return x.name < y.name
	end)
	return order
end

-- ---------------------------------------------------------------- waters
local SIZE = { h = "huge", l = "large", m = "middling", s = "small" }
local waters, byKey = {}, {}
-- What follows from the rest is worked out when asked, and the marks along the shore only for a map or a measure:
-- there are 350 waters, and most are never looked at.
local lazy = { __index = function(w, k)
	if k == "bite" then return w.base and max(1, w.base) end
	if k == "safe" then return w.base and w.base + 95 end
	if k == "guess" then return W.zone(w.map).guess end
	if k == "seen" then return 0 end
	if k == "reach" then return 67 end
	if k == "dots" then
		local d = nums(rawget(w, "marks"), 10)
		w.marks = nil
		rawset(w, "dots", d)
		return d
	end
end }
function W.waters(map)
	if not map then return NONE end
	local t = waters[map]
	if t then return t end
	local z, text = W.zone(map), under("waters", map)
	if not (z and text) then return NONE end
	t = {}
	local tongue = foreign() and C_Map and C_Map.GetAreaInfo
	for l in text:gmatch("[^\n]+") do
		local c = cells(l)
		local b = nums(c[9], 10)
		local base = tonumber(c[12]) or z.base
		local w = {
			key = map .. "." .. c[1], map = map, name = c[2], kind = c[3], water = c[4] == "s" and "sea" or "fresh",
			x = tonumber(c[5]) / 10, y = tonumber(c[6]) / 10, sx = c[7] and tonumber(c[7]) / 10, sy = c[8] and tonumber(c[8]) / 10,
			box = b, size = SIZE[c[10]] or "small", list = c[11], base = base, marks = c[17],
		}
		if c[13] then w.side = c[13] end
		if c[14] then w.seen = tonumber(c[14]) end
		if c[16] ~= "67" then w.reach = tonumber(c[16]) end
		if tongue and c[15] then
			local ok, name = pcall(tongue, tonumber(c[15]))
			if ok and type(name) == "string" and name ~= "" then w.name = name end
		end
		t[#t + 1] = setmetatable(w, lazy)
		byKey[w.key] = w
	end
	waters[map] = t
	return t
end
function W.water(key)
	if type(key) ~= "string" then return nil end
	W.waters(tonumber(key:match("^(%d+)%.")))
	return byKey[key]
end

-- The water you stand at. Its marks lie w.reach yards apart, so standing nearer than that to one is standing at the
-- water. Of two, the one whose nearest mark is nearer for how far apart its marks are.
function W.at(map, x, y)
	local z = W.zone(map)
	if not (z and z.w and x and y) then return nil end
	local best, how, far
	local kx, ky = z.w / 100, z.h / 100
	for _, w in ipairs(W.waters(map)) do
		local b, room = w.box, w.reach + 60
		if x > b[1] - room / kx and x < b[3] + room / kx and y > b[2] - room / ky and y < b[4] + room / ky then
			local d, near = w.dots, math.huge
			for i = 1, #d, 2 do
				local dx, dy = (d[i] - x) * kx, (d[i + 1] - y) * ky
				local r = dx * dx + dy * dy
				if r < near then near = r end
			end
			near = sqrt(near)
			local off = max(0, near - w.reach)
			if off <= 60 and (not how or near / w.reach < how) then best, how, far = w, near / w.reach, off end
		end
	end
	return best, best and floor(far + 0.5) or nil
end

-- ---------------------------------------------------------------- what bites
-- One table for a list in a zone: the same list says "seen here" of other fish in another zone.
local lists, bite = {}, {}
local function listOf(map, code)
	if not code then return NONE, 0 end
	local key = map .. ":" .. code
	local t = lists[key]
	if not t then
		local l, z = line("lists", code), W.zone(map)
		local c, caught = l and cells(l) or NONE, "," .. (z and z.caught or "") .. ","
		t = { n = tonumber(c[2]) or 0 }
		for id, pct, how in (c[3] or ""):gmatch("(%d+):([%d%.]*)(%a*)") do
			local sure = caught:find("," .. id .. ",", 1, true) and true or nil
			local same = id .. ":" .. pct .. how .. (sure and "!" or "")      -- (many lists share a line)
			local r = bite[same]
			if not r then
				r = { id = tonumber(id), pct = tonumber(pct), when = WHEN[how:match("[wsdn]")], quest = how:find("q") and true or nil, sure = sure }
				bite[same] = r
			end
			t[#t + 1] = r
		end
		lists[key] = t
	end
	return t, t.n
end
local whole = {}                        -- a zone's own list, and after it what only some of its waters have
local function zoneList(z, kind)
	local key = z.map .. kind
	local t = whole[key]
	if t then return t, t.n end
	local main, more = z[kind], z.partFresh
	if kind == "sea" then more = z.partSea end
	if not main then return NONE, 0 end
	if not more then return listOf(z.map, main) end
	local have, rest = {}, {}
	t = { n = select(2, listOf(z.map, main)) }
	for _, r in ipairs((listOf(z.map, main))) do t[#t + 1] = r have[r.id] = true end
	for code in more:gmatch("[^,]+") do
		for _, r in ipairs((listOf(z.map, code))) do
			if not have[r.id] then
				have[r.id] = true
				rest[#rest + 1] = { id = r.id, pct = r.pct, when = r.when, quest = r.quest, sure = r.sure, part = true }
			end
		end
	end
	table.sort(rest, function(a, b) if (a.pct or 0) ~= (b.pct or 0) then return (a.pct or 0) > (b.pct or 0) end return a.id < b.id end)
	for _, r in ipairs(rest) do t[#t + 1] = r end
	whole[key] = t
	return t, t.n
end
function W.bites(at, kind)
	if type(at) == "string" then at = W.water(at) end
	if type(at) == "table" and at.key then return listOf(at.map, at.list) end
	local z = type(at) == "table" and at or W.zone(at)
	if not z then return NONE, 0 end
	return zoneList(z, kind == "sea" and "sea" or kind == "fresh" and "fresh" or z.fresh and "fresh" or "sea")
end

-- The old game's rule: below the water's own number nothing takes the hook, at it 5 casts in 100 land a fish, and
-- one more for every point of skill, rod, gear and lure counted. Nobody has measured it in Forever.
function W.chance(at, skill)
	if type(at) == "string" then at = W.water(at) elseif type(at) == "number" then at = W.zone(at) end
	if not (at and at.base and skill) then return nil end
	if skill < at.base then return 0 end
	return max(0, min(100, skill - at.base + 5))
end

-- ---------------------------------------------------------------- schools and wrecks
local kindsOf = { school = "s", wreck = "r", other = "s" }
local pools, places, held = {}, {}, {}
local function holds(id, c)             -- what a pool gives, the same wherever it comes up
	local t = held[id]
	if not t then
		t = {}
		for i, pct, a, b in (c[10] or ""):gmatch("(%d+):([%d%.]*):(%d+):(%d+)") do
			t[#t + 1] = { id = tonumber(i), pct = tonumber(pct), least = tonumber(a), most = tonumber(b) }
		end
		held[id] = t
	end
	return t
end
local function readPools(map)
	local list, all = {}, {}
	pools[map], places[map] = list, all
	local same = {}
	for l in (under("spots", map) or ""):gmatch("[^\n]+") do
		local c = cells(l)
		local who = { water = c[2] == "s" and "sea" or "fresh" }       -- which pools take turns there
		for id, share in (c[1] or ""):gmatch("(%d+):?(%d*)") do
			local e = same[id]
			if not e then
				local p = cells(line("pools", id) or "")
				local catch = holds(id, p)
				-- two of one name with the same first fish are one to you: they differ in the trunk
				local key = (p[2] or "") .. (catch[1] and catch[1].id or "")
				e = same[key]
				if not e then
					e = { key = map .. ":" .. id, map = map, name = p[2], kind = p[3], holds = { tonumber(p[4]), tonumber(p[5]) }, lock = tonumber(p[6]) or 0,
						respawn = { tonumber(p[7]), tonumber(p[8]) }, contest = p[9] and true or nil, catch = catch, spots = {} }
					same[key] = e
					list[#list + 1] = e
				else
					local both = {}
					for k, r in ipairs(e.catch) do both[k] = r end
					for _, r in ipairs(catch) do
						local had
						for _, o in ipairs(both) do had = had or o.id == r.id end
						if not had then both[#both + 1] = { id = r.id, pct = r.pct, least = r.least, most = r.most, some = true } end
					end
					e.catch = both
				end
				same[id] = e
			end
			local old
			for _, h in ipairs(who) do if h[1] == e then old = h end end
			if old then old[2] = old[2] + (tonumber(share) or 0) else who[#who + 1] = { e, tonumber(share) or 0 } end
		end
		for x, y, met in (c[3] or ""):gmatch("(%d+),(%d+),(%a?)") do
			local s = { x = tonumber(x) / 10, y = tonumber(y) / 10, seen = met == "b" and 3 or met == "a" and 2 or 1, who = who }
			all[#all + 1] = s
			for _, h in ipairs(who) do local t = h[1].spots t[#t + 1] = s end
		end
	end
	local rank = { school = 1, wreck = 2, other = 3 }
	table.sort(list, function(a, b)
		if a.kind ~= b.kind then return (rank[a.kind] or 4) < (rank[b.kind] or 4) end
		if #a.spots ~= #b.spots then return #a.spots > #b.spots end
		return a.key < b.key
	end)
end
function W.pools(map)
	if not map then return NONE end
	if not pools[map] then
		if not under("spots", map) then return NONE end
		readPools(map)
	end
	return pools[map]
end
local FAR = 45                          -- yards: a long cast and a step
local function nearSpot(map, x, y, kind)
	local z = W.zone(map)
	if not (z and z.w and x and y) or W.pools(map) == NONE then return nil end
	local best, near
	for _, s in ipairs(places[map]) do
		local dx, dy = (s.x - x) * z.w / 100, (s.y - y) * z.h / 100
		local d = dx * dx + dy * dy
		if d <= FAR * FAR and (not near or d < near) then
			local fits = kind == nil
			if not fits then for _, h in ipairs(s.who) do fits = fits or kindsOf[h[1].kind] == kind end end
			if fits then best, near = s, d end
		end
	end
	return best, near and sqrt(near)
end
local function likeliest(s, kind)
	local best
	for _, h in ipairs(s.who) do
		if (not kind or kindsOf[h[1].kind] == kind) and (not best or h[2] > best[2]) then best = h end
	end
	return best and best[1]
end
function W.nearPool(map, x, y)
	local s, d = nearSpot(map, x, y)
	if s then return likeliest(s), floor(d + 0.5), s end
end

-- What a spot of the log most likely was. The game never says, but its fish do: ten blackmouth in a row are a school,
-- and a trunk by known planks is a wreck. Open water has it unless the catch speaks against it.
local SCHOOL = { [6358] = true, [6359] = true, [6522] = true, [13422] = true, [19807] = true, [21071] = true, [21153] = true, [251524] = true }
local function odds(list, spot)         -- how well a list explains what was caught, as a logarithm
	local sum = 0
	for _, it in ipairs(spot.items or NONE) do
		local id, n, p = it.id or it[1], it.n or it[2] or 1, 0.05
		for i = 1, #list do if list[i].id == id then p = max(p, list[i].pct or 1) end end
		sum = sum + log(p) * min(n, 20)
	end
	return sum
end
function W.kindAt(map, spot)
	if not spot then return nil end
	local known = spot.kind == "s" or spot.kind == "r"
	local at = nearSpot(map, spot.x, spot.y, known and spot.kind or nil)
	if known then return spot.kind, at and likeliest(at, spot.kind) or nil end
	local w = W.at(map, spot.x, spot.y)
	local list = w and W.bites(w) or NONE
	if #list == 0 then list = W.bites(map, w and w.water) end
	if at then
		local best, pool = log(0.8) + odds(list, spot), nil
		for _, h in ipairs(at.who) do
			local o = log(0.2 * max(h[2], 10) / 100) + odds(h[1].catch, spot)
			if o > best then best, pool = o, h[1] end
		end
		if pool then return kindsOf[pool.kind], pool end
		return "w"
	end
	-- nobody has written down a pool here: only what never bites in open water tells
	local odd, school
	for _, it in ipairs(spot.items or NONE) do
		local id = it.id or it[1]
		local e = W.fish(id)
		if e and e.pool and not e.water then odd = true end
		if SCHOOL[id] then school = true end
	end
	return odd and (school and "s" or "r") or "w"
end

-- ---------------------------------------------------------------- where one bites
local wheres, whereSide = { n = 0 }, nil
function W.where(id)
	if not (id and W.fish(id)) then return NONE end
	local side = mySide()
	if whereSide ~= side then wheres, whereSide = { n = 0 }, side end
	local t = wheres[id]
	if t then return t end
	t = {}
	for _, map in ipairs(W.zones()) do
		local z = zones[map]
		local shut = z.side and side and z.side ~= side or false
		local done = {}
		for pass = 1, 2 do      -- the biggest water with each list that has it, yours before the other side's
			for _, w in ipairs(W.waters(map)) do
				local own = w.side or z.side                  -- (a town's water is that town's, whoever's land it lies in)
				local theirs = side and own and own ~= "B" and own ~= side or false
				if w.list and not done[w.list] and theirs == (pass == 2) then
					done[w.list] = true
					local list, n = listOf(map, w.list)
					for i = 1, #list do
						local r = list[i]
						if r.id == id then
							t[#t + 1] = { water = w, map = map, pct = r.pct, when = r.when, quest = r.quest, sure = r.sure, n = n, shut = theirs }
						end
					end
				end
			end
		end
		for _, p in ipairs(W.pools(map)) do
			for _, r in ipairs(p.catch) do
				if r.id == id then t[#t + 1] = { pool = p, map = map, pct = r.pct, n = 0, shut = shut } end
			end
		end
	end
	table.sort(t, function(a, b)
		if a.shut ~= b.shut then return not a.shut end
		if (a.pct or 0) ~= (b.pct or 0) then return (a.pct or 0) > (b.pct or 0) end
		if a.map ~= b.map then return a.map < b.map end
		return (a.water and a.water.key or a.pool.key) < (b.water and b.water.key or b.pool.key)
	end)
	return keep(wheres, id, t)
end

-- ---------------------------------------------------------------- people
local folk = {}
local function person(id)
	id = tonumber(id)
	local p = id and folk[id]
	if p == nil and id then
		local l = line("people", id)
		local c = l and cells(l)
		p = c and { id = id, name = c[2], side = c[3], map = tonumber(c[4]), x = tonumber(c[5]), y = tonumber(c[6]) } or false
		folk[id] = p
	end
	return p or nil
end
-- how far to walk: the same zone before the same land, before the rest
local function walk(p, map, x, y)
	if p.map == map then return yards(map, x, y, map, p.x, p.y) or 0 end
	local d = yards(map, x, y, p.map, p.x, p.y)
	if d then return 5000 + d end
	local a = landOf(map)
	return a and a == landOf(p.map) and 30000 or 90000
end
local function nearest(ids)             -- ids: a string of them. Your own side's or a neutral one
	local side, map, x, y = mySide(), here()
	local best, near
	for id in (ids or ""):gmatch("%d+") do
		local p = person(id)
		if p and not (p.side and side and p.side ~= side) then
			local d = walk(p, map, x, y)
			if not near or d < near then best, near = p, d end
		end
	end
	return best
end
local function zoneSaid(map) local z = W.zone(map) return z and z.name or NR.gathering and NR.gathering.zoneName and NR.gathering.zoneName(map) or nil end

-- ---------------------------------------------------------------- what is made of it
local CRAFT = { [129] = "First Aid", [164] = "Blacksmithing", [165] = "Leatherworking", [171] = "Alchemy", [185] = "Cooking", [186] = "Mining",
	[197] = "Tailoring", [202] = "Engineering", [333] = "Enchanting", [356] = "Fishing" }
local function learned(how, craft, who, quest)
	local at = who and zoneSaid(who.map)
	local by = who and at and who.name .. " in " .. at or who and who.name
	if how == "s" then return "You know it from the start" end
	if how == "t" then return ("Any %s trainer teaches it"):format(craft) end
	if how == "v" then return by and "Sold by " .. by or "A vendor sells it" end
	if how == "d" then return by and "Dropped by " .. by or "An enemy drops it" end
	if how == "w" then return "Drops here and there, or look at the auction house" end
	if how == "q" then return quest and "From the quest " .. quest or "From a quest" end
	if how == "r" then return "Sold to friends of a faction" end
	if how == "f" then return at and "It lies in " .. at .. ", waiting to be found" or "It lies somewhere, waiting to be found" end
	return "Nobody has said yet who teaches it"
end
local lineOf, counts                    -- { [catch] = its lines }, { [catch] = how many recipes take it }
local recipes = { n = 0 }
local function recipe(l)
	local c = cells(l)
	local y, g, r = (c[6] or ""):match("(%d+),(%d+),(%d+)")
	local skill, with = tonumber(c[2]), {}
	for a, n in (c[8] or ""):gmatch("(%d+):(%d+)") do with[#with + 1] = { id = tonumber(a), name = W.name(tonumber(a)), n = tonumber(n) } end
	local who = c[13] and (nearest(c[13]) or c[11] ~= "v" and person(c[13]:match("%d+"))) or nil
	local shut = c[11] == "v" and c[13] and not who or false      -- only the other side's vendors have it
	local made = tonumber(c[9])
	return {
		skill = skill, craft = CRAFT[skill], spell = tonumber(c[3]), name = c[4], opens = tonumber(c[5]), yellow = tonumber(y), green = tonumber(g), grey = tonumber(r),
		takes = tonumber(c[7]) or 1, with = with, makes = made, makesName = made and W.name(made), n = tonumber(c[10]) or 1, how = c[11],
		shut = shut,
		learn = shut and ("Only the %s sells it. Try the auction house"):format(mySide() == "A" and "Horde" or "Alliance") or learned(c[11], CRAFT[skill], who, c[14]), item = tonumber(c[12]), map = who and who.map, x = who and who.x, y = who and who.y,
	}
end
function W.recipes(id)
	if not id then return NONE, 0 end
	if not lineOf then
		lineOf, counts = {}, {}
		for l in lines("recipes") do
			local a, n = l:match("^(%d+)#(%d+)$")
			if a then counts[tonumber(a)] = tonumber(n)
			else
				a = tonumber(l:match("^%d+"))
				lineOf[a] = (lineOf[a] or "") .. l .. "\n"
			end
		end
	end
	if not lineOf[id] then return NONE, 0 end
	local t = recipes[id]
	if not t then
		t = {}
		for l in lineOf[id]:gmatch("[^\n]+") do t[#t + 1] = recipe(l) end
		keep(recipes, id, t)
	end
	return t, counts[id] or #t
end

-- ---------------------------------------------------------------- where to fish now
-- What a catch there brings, on average, in copper: only what bites now, and no quest fish. The one in a thousand is
-- left out (a ring worth gold would say that every pond sells well), and for a map what bites in some of its waters only.
function W.each(at)
	local list = W.bites(at)
	local sum, all = 0, 0
	for i = 1, #list do
		local r = list[i]
		if r.pct and r.pct >= 0.1 and not r.quest and not r.part and W.now(r.when) then
			sum, all = sum + r.pct * (W.worth(r.id) or 0), all + r.pct
		end
	end
	return all > 0 and floor(sum / all + 0.5) or nil
end
-- the three fish that say most about a water: common there, and worth something
local function three(list)
	local ids, much = {}, {}
	for i = 1, #list do
		local r = list[i]
		local e = W.fish(r.id)
		if e and e.kind == "fish" and not r.quest and W.now(r.when) then
			ids[#ids + 1] = r.id
			much[r.id] = (r.pct or 1) * sqrt((W.worth(r.id) or 0) + 1)
		end
	end
	table.sort(ids, function(a, b) if much[a] ~= much[b] then return much[a] > much[b] end return a < b end)
	for i = #ids, 4, -1 do ids[i] = nil end
	return ids
end
local schools = {}
local function schoolsIn(w)             -- places of schools and wrecks along it
	if schools[w.key] then return schools[w.key] end
	local n, b = 0, w.box
	if W.pools(w.map) ~= NONE then
		for _, s in ipairs(places[w.map]) do
			if s.who.water == w.water and s.x >= b[1] - 1 and s.x <= b[3] + 1 and s.y >= b[2] - 1 and s.y <= b[4] + 1 then n = n + 1 end
		end
	end
	schools[w.key] = n
	return n
end
-- why a water is on the list: the first that is true and that no water above it said (the first two are always said)
local WHY = {
	{ "Over the sea", function(e) return e.over end, true },
	{ "Bring a lure", function(e) return e.chance < 60 end, true },
	{ "Right where you are", function(e, me) return e.yards and e.water.map == me.map and e.yards < 350 end },
	{ "Sells well", function(e, _, top) return e.each and e.each >= 90 and e.each >= top * 0.85 end },
	{ "Schools come up here", function(e) return schoolsIn(e.water) > 2 and e.chance >= 85 end },
	{ "Safe, inside the city", function(e) return W.zone(e.water.map).city end },
	{ "Nothing gets away here", function(e) return e.chance >= 100 end },
	{ "Close by", function(e) return e.yards and e.yards < 1500 end },
	{ "In the zone you are in", function(e, me) return e.water.map == me.map end },
	{ "Hardly any get away", function(e) return e.chance >= 85 and e.chance < 100 end },
	{ "A few still get away", function(e) return e.chance >= 60 and e.chance < 85 end },
	{ "A long way off", function(e) return e.yards and e.yards > 4000 end },
}
local bestOf, bestFor = {}, nil
function W.best(skill, n, opts)
	skill, n = skill or 1, n or 3
	local map, x, y = here()
	local me = { map = opts and opts.map or map, x = x, y = y, side = opts and opts.side or mySide(), level = opts and opts.level or myLevel() }
	if opts and opts.map then me.x, me.y = opts.x or opts.map == map and x or nil, opts.y or opts.map == map and y or nil end
	local kind = opts and opts.kind
	clock()
	-- kept until you have walked a bit, or the skill, the hour or the season is another
	local about = ("%s:%s:%s:%s:%s:%s:%s"):format(me.map or "", me.x and floor(me.x / 4) or "", me.y and floor(me.y / 4) or "", me.side or "", me.level, hour, day)
	if bestFor ~= about then bestOf, bestFor = {}, about end
	local key = skill .. ":" .. n .. ":" .. (kind or "")
	if bestOf[key] then return bestOf[key] end

	local land, all, paid = landOf(me.map), {}, {}
	for _, m in ipairs(W.zones()) do
		local z = zones[m]
		local theirs = z.side and me.side and z.side ~= me.side
		local c0 = W.chance(z, skill) or 0
		if c0 > 0 and skill >= (z.cast or 0) and (z.city or (z.lo or 1) <= me.level + 6) then
			for _, w in ipairs(W.waters(m)) do
				local list = w.list and W.bites(w) or NONE
				local mine = not w.side and not theirs or w.side == "B" or w.side and w.side == me.side
				local c = mine and #list > 0 and (not kind or kind == w.water) and W.chance(w, skill) or 0
				if c > 0 then
					local e = { water = w, chance = c, pct = list }
					if paid[list] == nil then paid[list] = W.each(w) or false end
					e.each = paid[list] or nil
					e.yards = yards(me.map, me.x, me.y, m, w.sx or w.x, w.sy or w.y)
					local s = c * 0.4 - (c < 60 and 40 or 0)
					if m == me.map then s = s + 30 + (e.yards and max(0, 15 - e.yards / 100) or 0)
					elseif land and z.land == land then s = s + (e.yards and max(0, 24 - e.yards / 350) or 5)
					elseif land then s, e.over = s - 25, true end
					-- what it pays, less for waters you have long outgrown
					s = s + min(18, 5 * log(1 + (e.each or 0) / 20)) - min(25, max(0, skill - w.safe) / 7)
					if not z.city and (z.lo or 1) > me.level + 2 then s = s - 30 end
					if theirs then s = s - 10 end        -- your side's place, but the road there is not
					if schoolsIn(w) > 2 then s = s + 4 end
					if w.seen > 0 then s = s + 2 end
					if not w.sx then s = s - 12 end
					if w.size == "small" then s = s - 3 end
					e.score = s
					all[#all + 1] = e
				end
			end
		end
	end
	table.sort(all, function(a, b) if a.score ~= b.score then return a.score > b.score end return a.water.key < b.water.key end)
	-- two of a zone at most, and those with other fish
	local out, took = {}, {}
	for pass = 1, 3 do          -- nothing over the sea while your own land still has a water to name
		for _, e in ipairs(all) do
			local m = e.water.map
			local list = m .. e.water.list
			if #out < n and not took[e] and (pass == 3 or not e.over and (pass == 2 or (took[m] or 0) < 2 and not took[list])) then
				out[#out + 1] = e
				took[e], took[list], took[m] = true, true, (took[m] or 0) + 1
			end
		end
	end
	table.sort(out, function(a, b) if a.score ~= b.score then return a.score > b.score end return a.water.key < b.water.key end)
	local top, said = 0, {}
	for _, e in ipairs(out) do top = max(top, e.each or 0) end
	for _, e in ipairs(out) do
		local first
		for _, why in ipairs(WHY) do
			if why[2](e, me, top) then
				first = first or why[1]
				if why[3] or not said[why[1]] then e.why = why[1] break end
			end
		end
		e.why = e.why or first
		said[e.why] = true
		e.ids = three(e.pct)
	end
	bestOf[key] = out
	return out
end

-- ---------------------------------------------------------------- the tackle box
local groups, things, shopAt, sellers
local function readTackle()
	if groups then return end
	groups, things = { rod = {}, lure = {}, gear = {}, charm = {} }, {}
	for l in lines("tackle") do
		local c = cells(l)
		local m, x, y = (c[13] or ""):match("([%d%.]+),([%d%.]+),([%d%.]+)")
		local has, id = c[15] or "", tonumber(c[2])
		local e = {
			id = id, name = c[3], icon = tonumber(c[4]), bonus = tonumber(c[5]), req = tonumber(c[6]), level = tonumber(c[7]), slot = c[8], kind = c[1],
			mins = tonumber(c[9]), use = tonumber(c[10]), q = tonumber((c[11] or ""):match("%d+")), side = c[12],
			map = tonumber(m), x = tonumber(x), y = tonumber(y), price = tonumber(c[14]), shop = has:find("s") and true or nil,
			new = has:find("n") and true or nil, unknown = has:find("u") and true or nil, once = has:find("o") and true or nil, how = c[16], note = c[17],
		}
		if e.slot == "hands" then e.enchant = true end       -- (the id is the formula's)
		groups[c[1]][#groups[c[1]] + 1] = e
		if id then things[id] = e end
	end
end
tackle = function(id) readTackle() return things[id] end
local function sellersOf(id)
	if not sellers then
		sellers = {}
		for l in lines("shops") do
			local who, what = l:match("^(%d+)|(.*)$")
			for i in (what or ""):gmatch("%d+") do sellers[i] = (sellers[i] or "") .. who .. "," end
		end
	end
	return sellers[tostring(id)]
end
function W.shop(id)                     -- the nearest of your side who sells it: { id, name, side, map, x, y }
	local s = id and sellersOf(id)
	return s and nearest(s) or nil
end
local function shelf(group)
	readTackle()
	local map = here() or 0
	if shopAt ~= map then               -- what shops sell lies with the nearest one: looked up anew in another zone
		shopAt = map
		for _, e in pairs(things) do
			if e.shop then
				local p = W.shop(e.id)
				e.map, e.x, e.y, e.seller = p and p.map, p and p.x, p and p.y, p and p.name
			end
		end
	end
	return groups[group]
end
function W.poles() return shelf("rod") end
function W.lures() return shelf("lure") end
function W.gear() return shelf("gear") end
function W.charms() return shelf("charm") end
function W.trainer() return nearest(data("trainers")) end

local quests, questSide
function W.quests()                     -- the ones about fishing, your side's
	local side = mySide()
	if quests and questSide == side then return quests end
	quests, questSide = {}, side
	for l in lines("quests") do
		local c = cells(l)
		if not (c[4] and side and c[4] ~= side) then
			local m, x, y = (c[9] or ""):match("([%d%.]+),([%d%.]+),([%d%.]+)")
			local bring = {}
			for i, n in (c[10] or ""):gmatch("(%d+):(%d+)") do bring[#bring + 1] = { id = tonumber(i), n = tonumber(n), name = W.name(tonumber(i)) } end
			quests[#quests + 1] = { id = tonumber(c[1]), name = c[2], kind = c[3], side = c[4], level = tonumber(c[5]), from = tonumber(c[6]), req = tonumber(c[7]),
				giver = c[8], map = tonumber(m), x = tonumber(x), y = tonumber(y), bring = bring, line = c[11] }
		end
	end
	return quests
end
local contest
function W.contest()
	if contest then return contest end
	local c = cells(data("contest"):gsub("\n", "") .. "")
	if not c[1] then return nil end
	local m, x, y = (c[5] or ""):match("([%d%.]+),([%d%.]+),([%d%.]+)")
	contest = { name = c[1], day = c[2], starts = c[3], hours = tonumber(c[4]), map = tonumber(m), x = tonumber(x), y = tonumber(y), rod = tonumber(c[6]), rare = {} }
	for a, b in (c[7] or ""):gmatch("(%d+):(%d+)") do contest.rare[#contest.rare + 1] = { fish = tonumber(a), gives = tonumber(b) } end
	return contest
end

-- ---------------------------------------------------------------- the road to 300
W.ranks = {
	{ name = "Apprentice", from = 1, to = 75, title = "Home waters", line = "Quiet ponds and home shores. All you need is a pole, a cheap lure and a little patience." },
	{ name = "Journeyman", from = 75, to = 150, title = "Schools and wrecks", line = "Rings on the water are a school, floating planks a wreck. Cast right into them." },
	{ name = "Expert", from = 150, to = 225, title = "The wide coasts", line = "Trout in the inland rivers, cod along the coasts, and heavier trunks in every wreck." },
	{ name = "Artisan", from = 225, to = 300, title = "The far waters", line = "Nat Pagle opens the last part. Some fish here bite only by day, and some only by night." },
}
-- Each goal is counted out of the log. Every fish named bites where both sides can go at that skill (tested).
local ROAD = {
	{ "First casts", "The ponds and shores of the starting zones are kind. From 25 on, nothing gets away there.",
		{ "skill", 25 }, { "catch", 6289, 10 }, { "kinds", 3 } },
	{ "The home shore", "Mackerel fill the sea off Durotar, Tirisfal and Teldrassil. At 50 a trainer has more to teach.",
		{ "skill", 50 }, { "catch", 6303, 10 }, { "zone", 2 } },
	{ "One zone over", "Catfish wait one zone over, and in the cities. At 75 nothing gets away in those waters either.",
		{ "skill", 75 }, { "catch", 6308, 5 }, { "zone", 3 } },
	{ "The first schools", "Along the Barrens, Westfall, Darkshore and Silverpine, blackmouth come up in schools.",
		{ "skill", 100 }, { "catch", 6361, 10 }, { "catch", 6358, 5 }, { "wreck", 1 } },
	{ "Lakes and rivers", "Sagefish hide in inland schools and hardly ever bite outside them. Firefin like the coast.",
		{ "skill", 125 }, { "catch", 21071, 10 }, { "catch", 6359, 5 } },
	{ "Old Man Heming's book", "From 125 on he sells it in Booty Bay. Without it you stop at 150.",
		{ "skill", 150 }, { "catch", 21113, 1 }, { "wreck", 3 } },
	{ "Trout country", "Stranglethorn, Arathi, Dustwallow, Desolace: big waters, and trout in every river.",
		{ "skill", 175 }, { "catch", 8365, 10 }, { "zone", 5 } },
	{ "Along the coast", "Rockscale cod fill the sea here, and the bigger sagefish come up in schools inland.",
		{ "skill", 200 }, { "catch", 6362, 10 }, { "catch", 21153, 5 } },
	{ "Yellowtail and trunks", "At 225 nothing gets away on these coasts, and Nat Pagle will talk to you.",
		{ "skill", 225 }, { "catch", 4603, 10 }, { "catch", 21150, 1 }, { "wreck", 5 } },
	{ "Nat Pagle's four fish", "From level 35 he teaches you the rest, for four fish that bite only on his quest.",
		{ "catch", 16967, 1 }, { "catch", 16970, 1 }, { "catch", 16968, 1 }, { "catch", 16969, 1 } },
	{ "Night and day", "In the same lakes nightfin bite from evening to noon, and sunscale while the sun is up.",
		{ "skill", 275 }, { "catch", 13758, 10 }, { "catch", 13759, 5 }, { "catch", 13760, 5 } },
	{ "The last cast", "Winterspring, the Eastern Plaguelands and Azshara's bays need every bit of gear and lure.",
		{ "skill", 300 }, { "catch", 13889, 5 }, { "catch", 13888, 3 }, { "catch", 21228, 1 } },
}
local SAY = { skill = "Reach %d", zone = "Fish in %d zones", kinds = "Catch %d different things" }
local function said(g)
	if g.kind == "catch" then
		local name = W.name(g.id) or ""
		return ("Catch %s %s"):format(g.n > 1 and g.n or name:find("^[AEIOU]") and "an" or "a", name)
	end
	if g.kind == "wreck" then return g.n > 1 and ("Fish in wreckage %d times"):format(g.n) or "Fish in some wreckage" end
	return SAY[g.kind]:format(g.to or g.n)
end
local road = {}
function W.stretch(i)
	local r = ROAD[i]
	if not r then return nil end
	local t = road[i]
	if not t then
		t = { from = max(1, (i - 1) * 25), to = i * 25, rank = floor((i - 1) / 3) + 1, title = r[1], line = r[2], goals = {} }
		for k = 3, #r do
			local g = r[k]
			t.goals[k - 2] = g[1] == "skill" and { kind = "skill", to = g[2] } or g[1] == "catch" and { kind = "catch", id = g[2], n = g[3] } or { kind = g[1], n = g[2] }
		end
		road[i] = t
	end
	for _, g in ipairs(t.goals) do g.text = said(g) end      -- (the game's own name for a fish can come late)
	return t
end

-- How many catches a stretch takes. The original game's rule, out of cMaNGOS' server code: one good catch a point up
-- to 75, after that skill / 44 of them, and now and then one counts double. Its own writers guessed at it.
local speed
function W.casts(from, to)
	if not speed then
		speed = {}
		for upto, per in data("speed"):gmatch("(%d+):([%d%.]+)") do speed[#speed + 1] = { tonumber(upto), tonumber(per) } end
	end
	local sum = 0
	for s = max(1, floor(from or 1)), floor(to or 1) - 1 do
		for _, b in ipairs(speed) do if s <= b[1] then sum = sum + b[2] break end end
	end
	return math.ceil(sum)
end

-- Who opens the rank after this one, and what it takes. The same table until something about it changes.
local step, stepFor = {}, {}
local function coins(c)
	local g, s = floor(c / 10000), floor(c / 100) % 100
	return (g > 0 and g .. " gold" or "") .. (g > 0 and s > 0 and " " or "") .. ((s > 0 or g == 0) and s .. " silver" or "")
end
function W.teacher(rank, skill)
	local have, top = nil, nil
	if F.skill then have, top = F.skill() end
	skill = skill or have or 0
	if not rank or rank < 1 or rank > 3 then return nil end
	if have and top and top >= (rank + 1) * 75 then return nil end
	local new = not have and rank == 1
	local c = cells(line("ranks", (rank + 1) * 75) or "")
	local at, ready = tonumber(c[4]) or 0, skill >= (tonumber(c[4]) or 0)
	local map = here()
	local key = (map or "") .. (new and "new" or ready and "ready" or "") .. (mySide() or "")
	if stepFor[rank] == key then return step[rank] end
	local t = step[rank] or {}
	local who
	if new or rank == 1 then who = W.trainer() else who = person(c[7]) end
	if new then t.say = "Learn Fishing from any trainer, and buy a Fishing Pole."
	elseif rank == 1 then
		t.say = (ready and "You can learn Journeyman Fishing now, from level %d on. Any trainer teaches it for %s."
			or "At 50 you can learn Journeyman Fishing, from level %d on. Any trainer teaches it for %s."):format(tonumber(c[3]) or 10, coins(tonumber(c[5]) or 500))
	elseif rank == 2 then
		t.say = (ready and "You can read the Expert Fishing book now, from level %d on. Old Man Heming in Booty Bay sells it for %s."
			or "At 125 you can read the Expert Fishing book, from level %d on. Old Man Heming in Booty Bay sells it for %s."):format(tonumber(c[3]) or 20, coins(tonumber(c[5]) or 10000))
	else
		t.say = (ready and "Nat Pagle teaches you Artisan Fishing now, from level %d on. Bring him four rare fish that bite only on his quest."
			or "At " .. at .. " Nat Pagle teaches Artisan Fishing, from level %d on. He wants four rare fish that bite only on his quest."):format(tonumber(c[3]) or 35)
	end
	t.map, t.x, t.y, t.name = who and who.map, who and who.x, who and who.y, who and who.name
	step[rank], stepFor[rank] = t, key
	return t
end
F.factsLoaded = true                    -- (the last file of the folder)
