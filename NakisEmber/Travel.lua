-- Embertrace: how to get to the step. Walk, fly, or hearth, whichever is quickest.
-- Worked out once when the step changes, when you change zone, or when a flight map
-- opens; never per frame. It only plans with flight paths you have, which it learns
-- each time you open a flight master's map, and a hearth spot it saw you bind.

local _, NR = ...
if NR.twin then return end
local G = NR.guide
local T = {}
NR.travel = T

T.RUN, T.MOUNT_LEVEL, T.MOUNT, T.FLY = 7, 40, 1.6, 21.6   -- yd/s, level (a guess for Forever), x, yd/s
-- T.FLY: yards of straight line a second, only for a flight with no seconds of its own: flights bend, and
-- the game's own flight lines take the straight line at about 21.6 yd/s on the median path (30 ran short)
T.HEARTH, T.HEARTH_CAST, T.TALK = 6948, 10, 15            -- item, seconds, seconds at each flight master
T.WORTH = 45                                              -- seconds a flight/crossing/teleport must save over walking
T.HEARTH_WORTH = 120                                      -- seconds a same-continent hearth must save to spend its 60-min CD
T.HEARTH_WAIT_MAX = 300                                   -- max remaining seconds to display "Hearth ready in M:SS"
T.HEARTH_AHEAD = 6                                        -- upcoming steps scanned for a bigger upcoming hearth
T.HEARTH_BIG = 240                                        -- seconds: savings this big hearth immediately
T.HEARTH_HOLD_EXTRA = 120                                 -- seconds: upcoming return home must save at least this much more
T.HEARTH_HOLD_NEAR = 200                                  -- yards: upcoming step this close to bind counts as returning home
T.STICK = 30                                              -- seconds: a way chosen for a place (flight, boat, hearth, teleport) stays chosen until it
                                                          -- saves this much less than it took to choose it, so the seconds' noise on every zone event
                                                          -- (jitter, a step to the side) never flips the arrow between two ways

local nodeWorld = {}  -- [node] = { continent, x, y }: a flight point never moves
-- The way T.update chose for a place last time (the place's key, its kind, and the crossing it leaned on):
-- T.update runs on every change and zone event, and a way chosen needs less to stay chosen than to be chosen.
local keptKey, keptKind, keptRow
local function stick(kind, key) return keptKind == kind and keptKey == key and T.STICK or 0 end

local vec   -- one vector, reused: the arrow asks ten times a second and garbage adds up

-- Perf: the game's map calls hand back a fresh
-- vector object every time (a table with its methods copied in, a few KB), and forty-odd
-- places ask where you are several times a second. A zone's map is a flat sheet laid on
-- the world, so three asks per map (its corners) give the sum that turns a map spot into
-- world yards and back. After that, where you stand comes from UnitPosition (plain numbers)
-- and nothing is made. The first answer on each map is checked against the game's own;
-- a map that disagrees, or a place UnitPosition won't say (dungeons), asks the game as before.
local sheet = {}      -- [map] = { c, ox, oy, ux, uy, vx, vy, det } or false (ask the game)
T.SHEET_CHECK = 0.005 -- how far (share of the map) the sum may stray from the game on the check

local function sheetOf(map)
	local s = sheet[map]
	if s ~= nil then return s or nil end
	sheet[map] = false
	if not (C_Map and C_Map.GetWorldPosFromMapPos and UnitPosition) then return nil end
	vec = vec or (CreateVector2D and CreateVector2D(0, 0)) or {}
	local function at(u, v)
		vec.x, vec.y = u, v
		local c, w = C_Map.GetWorldPosFromMapPos(map, vec)
		if not (c and w) then return end
		local wx, wy = w.x, w.y
		if w.GetXY then wx, wy = w:GetXY() end
		return c, wx, wy
	end
	local c, ox, oy = at(0, 0)
	local c1, ax, ay = at(1, 0)
	local c2, bx, by = at(0, 1)
	if not (c and c1 == c and c2 == c) then return nil end
	local ux, uy, vx, vy = ax - ox, ay - oy, bx - ox, by - oy
	local det = ux * vy - vx * uy
	if math.abs(det) < 1 then return nil end
	local c3, dx, dy = at(1, 1)                       -- the fourth corner must fit the sum: a flat sheet
	if not (c3 == c and math.abs(ox + ux + vx - dx) + math.abs(oy + uy + vy - dy) < 1) then T.sheetMisses = (T.sheetMisses or 0) + 1 return nil end
	s = { c, ox, oy, ux, uy, vx, vy, det, checked = false }
	sheet[map] = s
	return s
end
T.sheetOf = sheetOf
function T.forgetSheets() for k in pairs(sheet) do sheet[k] = nil end end

-- The game's own answer, which makes a table: only for maps the sum can't serve.
local function askWhere(map)
	local pos = C_Map.GetPlayerMapPosition(map, "player")
	if not pos then return end
	local x, y = pos.x, pos.y
	if pos.GetXY then x, y = pos:GetXY() end
	return x, y
end

function T.world(map, x, y)   -- x, y as 0-100
	local s = map and sheetOf(map)
	if s then
		local u, v = x / 100, y / 100
		return s[1], s[2] + s[4] * u + s[6] * v, s[3] + s[5] * u + s[7] * v
	end
	if not (C_Map and C_Map.GetWorldPosFromMapPos) then return end
	vec = vec or (CreateVector2D and CreateVector2D(0, 0)) or {}
	vec.x, vec.y = x / 100, y / 100
	local c, w = C_Map.GetWorldPosFromMapPos(map, vec)
	if c and w then
		local wx, wy = w.x, w.y
		if w.GetXY then wx, wy = w:GetXY() end
		return c, wx, wy
	end
end

-- Where you are as map, x, y (0-100), without making a table.
function T.where()
	local map = C_Map.GetBestMapForUnit("player")
	if not map then return end
	local s = sheetOf(map)
	local a, b = nil, nil
	if s then a, b = UnitPosition("player") end
	if a and b then
		local dx, dy = a - s[2], b - s[3]
		local u = (dx * s[7] - dy * s[6]) / s[8]
		local v = (s[4] * dy - s[5] * dx) / s[8]
		if not s.checked then                          -- once per map: does the sum agree with the game?
			local gx, gy = askWhere(map)
			if not gx then return end
			if math.abs(gx - u) > T.SHEET_CHECK or math.abs(gy - v) > T.SHEET_CHECK then
				sheet[map] = false
				T.sheetMisses = (T.sheetMisses or 0) + 1
				return map, gx * 100, gy * 100
			end
			s.checked = true
		end
		if u >= -0.01 and u <= 1.01 and v >= -0.01 and v <= 1.01 then
			T.sheetHits = (T.sheetHits or 0) + 1
			return map, u * 100, v * 100
		end
	end
	local x, y = askWhere(map)
	if not x then return end
	return map, x * 100, y * 100
end

function T.here()
	local map, x, y = T.where()
	if map then return { map, x, y } end
end

-- Yards you really walk for `yards` of straight line in zone `map`:
-- the arrow walks the road net itself, but the times the guide adds up (trips, the card, the
-- short loop, the zone picker) take the zone's winding from Data/Winding.lua. A short walk is nearly
-- straight, so the winding comes in over the first T.WIND_IN yards.
T.WIND, T.WIND_IN = 1.15, 300
function T.onFoot(map, yards)
	if not yards then return nil end
	local f = (NR.winding and map and NR.winding[map]) or T.WIND
	return yards * (1 + (f - 1) * math.min(1, yards / T.WIND_IN))
end

-- The same between a place { map, x, y } and a flight point (`node`, on continent `c`), or a place in another zone
-- (`from`), with what stands in between: from Stonard to Uldaman the plan landed at Flame Crest, near in a
-- straight line and a mountain away. How much farther is a letter in Data/Winding.lua.
local slots = {}      -- [the order's own string] = { [id] = its place in it, n = how many }: a handful, worked out as they are asked for
local function slot(order, id)
	local s = slots[order]
	if not s then s = { n = select(2, order:gsub(",", ",")) - 1 } slots[order] = s end
	if s[id] == nil then
		local at = order:find("," .. id .. ",", 1, true)
		s[id] = at and select(2, order:sub(1, at):gsub(",", ",")) or false
	end
	return s[id], s.n
end
-- the letters of a dungeon's own door, when the place is right beside it
local function doorRow(at)
	for _, d in ipairs(at[2] and at[3] and NR.farDoor and NR.farDoor[at[1]] or {}) do
		if math.abs(d[1] - at[2]) < 1.5 and math.abs(d[2] - at[3]) < 1.5 then return d[3] end
	end
end
-- the flight point of the place's own zone that is nearest to it, or nil
local pointsIn = {}      -- [map] = { id, ... }
function T.pointIn(at)
	local list = pointsIn[at[1]]
	if not list then
		list = {}
		for id, f in pairs(NR.flights or {}) do
			if f[1] == at[1] and not f.class then list[#list + 1] = id end
		end
		table.sort(list)
		pointsIn[at[1]] = list
	end
	local best, how
	for _, id in ipairs(list) do
		local f = NR.flights[id]
		local d = (f[2] - (at[2] or 50)) ^ 2 + (f[3] - (at[3] or 50)) ^ 2
		if not how or d < how then best, how = id, d end
	end
	return best, how
end
-- the walk to (or from) the place `at`: the other end is the flight point `node`, or else the place `from`
function T.onWay(at, yards, c, node, from, door)      -- door: doorRow(at), when the caller asks for many flight points
	if not yards then return nil end
	local walk = T.onFoot(at[1], yards)
	if from then
		-- (a door knows the flight points, not the zones: the one nearest to where you stand speaks for you, in the
		-- door's own zone only while it is nearer to you than the door)
		local how
		if door then node, how = T.pointIn(from) end
		if from[1] == at[1] and not (node and how < (from[2] - at[2]) ^ 2 + (from[3] - at[3]) ^ 2) then return walk end
		if not node then door = nil end
	end
	local orders, rows = NR.farZones, NR.farZone
	if node then orders, rows = NR.farNodes, NR.farWalk end
	local order, row = orders and orders[c], door or rows and rows[at[1]]
	if not (order and row) then return walk end
	local k, n = slot(order, node or from[1])
	if not k then return walk end
	if node and not door then k = k + n * (((at[3] or 50) >= 50 and 2 or 0) + ((at[2] or 50) >= 50 and 1 or 0)) end
	local b = row:byte(k) or 48
	return b <= 48 and walk or walk * (1 + (2 ^ ((b - 48) / 8) - 1) * math.min(1, yards / T.WIND_IN))
end

local function dist(ax, ay, bx, by) return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) end
-- Your own end of the way keeps the letters of the spot where the trip was planned. Read afresh they jump at every
-- zone line and map quarter, and the plan swung as you rode over one. They are read again for
-- another place, after a flight or a stone, and when you are well off the way.
T.OFF, T.JUMP = 1500, 1000      -- yards: this much farther from where the plan leads than you got; between two looks
local ownHere, ownAt, own      -- where you stand (the table asked with), the spot whose letters count, { key, c, x, y, t, low, lead }
local function ownEnd(from) return from == ownHere and ownAt or from end
local function keepEnd(from, to, key, now, was)
	local c, x, y = T.world(from[1], from[2], from[3])
	local o = own
	ownHere = from
	if not c or (UnitOnTaxi and UnitOnTaxi("player")) then own, ownAt = nil, from return end
	if o and (o.key ~= key or o.c ~= c or dist(x, y, o.x, o.y) > math.max(T.JUMP, 40 * (now - o.t))) then o = nil end
	local l = was and was.placeKey == key and (was.leg or was.cross) or to
	local lc, lx, ly = T.world(l[1], l[2], l[3])
	if o and lc == c then
		local lead, d = l[1] .. ":" .. tostring(l[2]) .. ":" .. tostring(l[3]), dist(x, y, lx, ly)
		if o.lead ~= lead then o.lead, o.low = lead, d end
		if d > o.low + T.OFF then o = nil else o.low = math.min(o.low, d) end
	end
	if not o then o, ownAt = { key = key }, from end
	o.c, o.x, o.y, o.t, own = c, x, y, now, o
end

function T.speed()
	local level = (UnitLevel and UnitLevel("player")) or 1
	local class = UnitClass and select(2, UnitClass("player"))
	local mult = 1
	-- (86457, 86458: the riding itself, "Standard Ground Mount" and "Epic Ground Mount", as the game's own tables name them)
	if level >= 60 and (NR.knows(33391) or NR.knows(86458)) then
		mult = 2.0
	-- (from T.MOUNT_LEVEL on you can ride, but only once you have paid for it: known by the skill, or by having seen you ride)
	elseif level >= T.MOUNT_LEVEL and (NR.knows(33388) or NR.knows(86457) or NR.near and NR.near.own and NR.near.own.rides()) then
		mult = T.MOUNT
	elseif class == "DRUID" and NR.knows(783) then
		mult = 1.4
	elseif class == "SHAMAN" and NR.knows(2645) then
		mult = 1.4
	elseif class == "HUNTER" and NR.knows(5118) then
		mult = 1.3
	end
	return T.RUN * mult * (NR.near and NR.near.own and NR.near.own.ratio() or 1)
end


T.ISLE = { [1438] = 1, [1457] = 1 }     -- Teldrassil and Darnassus: the same continent on paper, a boat away
local function landOf(pos)
	local c = pos and T.world(pos[1], pos[2] or 50, pos[3] or 50)
	return c and (c * 10 + (T.ISLE[pos[1]] or 0)) or nil
end

local function nodeAt(id)
	local w = nodeWorld[id]
	if w == nil then
		local f = NR.flights[id]
		local c, x, y = T.world(f[1], f[2], f[3])
		w = c and { c, x, y, landOf(f) } or false
		nodeWorld[id] = w
	end
	return w or nil
end

local function usable(id)
	local f = NR.flights and NR.flights[id]
	if not f then return false end
	if f.class then
		-- the druids' own flights from Nighthaven are asked for in talk, never learned: every druid of the side has them
		if f.class ~= (UnitClass and select(2, UnitClass("player"))) then return false end
	elseif not NakisRoadChar.taxi or not NakisRoadChar.taxi[id] then return false end
	local side = (UnitFactionGroup("player") or ""):sub(1, 1)
	return f[4] == side or f[4] == "B"
end

-- Seconds in the air on one flight path: your own time on it, else the game's own flight
-- line (NR.flightAir in Flights.lua, either way round), else a straight line. The straight line runs
-- short: real paths bend, about 1.6 times as long.
-- The game's flight lines as numbers, read once from the NR.flightAir string the first time a flight is
-- timed (two patterns built and the string scanned for every leg the trip search tries
-- cost 1.4 ms a search, about 11 ms a replan for a mage). [from * 4096 + to] = seconds; about 290 numbers.
local airOf, airTable
T.airReads = 0
local function airSecs()
	local air = NR.flightAirOf == NR.flights and NR.flightAir
	if type(air) ~= "string" then return nil end
	if airOf ~= air then
		airTable, airOf = {}, air
		T.airReads = T.airReads + 1
		for a, b, sec in air:gmatch("(%d+)>(%d+):(%d+)") do
			sec = tonumber(sec)
			if sec > 0 then airTable[tonumber(a) * 4096 + tonumber(b)] = sec end
		end
	end
	return airTable
end

local function edgeSecs(u, v, wu, wv)
	local saved = NakisRoadSettings and NakisRoadSettings.flightTimes
	local fu, fv = NR.flights[u], NR.flights[v]
	local nu, nv = fu and fu[5], fv and fv[5]
	if saved and type(nu) == "string" and type(nv) == "string" then
		local s = saved[nu .. ">" .. nv]
		if type(s) == "number" and s > 0 then return s end
	end
	local secs = airSecs()
	local s = secs and (secs[u * 4096 + v] or secs[v * 4096 + u])
	if s then return s end
	return dist(wu[2], wu[3], wv[2], wv[3]) / T.FLY
end
T.edgeSecs = edgeSecs

-- Quickest way from `from` to `to` (both { map, x, y }), walking and flying only.
-- Returns seconds, and for a flight the first and last flight point.
function T.ground(from, to)
	local fc, fx, fy = T.world(from[1], from[2], from[3])
	local tc, tx, ty = T.world(to[1], to[2], to[3])
	if not (fc and tc) then return end
	local run, door, mine = T.speed(), doorRow(to), ownEnd(from)
	-- (nobody walks over the sea to a flight master: from Darnassus the one in Auberdine is a boat away)
	local fl, tl = landOf(from), landOf(to)
	local best, first, last = fl == tl and T.onWay(to, dist(fx, fy, tx, ty), tc, nil, mine, door) / run or math.huge, nil, nil
	if not NR.flights then return best < math.huge and best or nil end
	-- every flight point you can walk to is a start: one search finds the best of them
	local d, src, open = {}, {}, {}
	for id in pairs(NR.flights) do
		local w = usable(id) and nodeAt(id)
		if w and w[4] == fl then
			d[id], src[id] = T.onWay(mine, dist(fx, fy, w[2], w[3]), w[1], id) / run + T.TALK, id
		end
		if w then open[id] = true end
	end
	while true do
		local u, du
		for id in pairs(open) do
			if d[id] and (not du or d[id] < du) then u, du = id, d[id] end
		end
		if not u then break end
		open[u] = nil
		local wu = nodeAt(u)
		if wu[4] == tl then
			local total = du + T.onWay(to, dist(wu[2], wu[3], tx, ty), wu[1], u, nil, door) / run
			if total < best then best, first, last = total, src[u], u end
		end
		for v in pairs(NR.flights[u].to) do
			if open[v] then
				local wv = nodeAt(v)
				local dv = du + edgeSecs(u, v, wu, wv)
				if not d[v] or dv < d[v] then d[v], src[v] = dv, src[u] end
			end
		end
	end
	if best == math.huge then return end
	if first == last then first, last = nil, nil end
	return best, first, last
end

-- The flight point of yours nearest to a place, on the same land -> its id, the yards to it; or nil.
function T.nodeNear(pos)
	local c, x, y = T.world(pos[1], pos[2], pos[3])
	local land = c and landOf(pos)
	local best, bestD
	for id in pairs(land and NR.flights or {}) do
		local w = usable(id) and nodeAt(id)
		if w and w[4] == land then
			local d = dist(x, y, w[2], w[3])
			if not bestD or d < bestD then best, bestD = id, d end
		end
	end
	return best, bestD
end
-- Seconds in the air from one flight point to every other you have, on this continent: { [id] = seconds }.
-- One search for all of them, timed leg by leg as T.ground times them.
function T.airFrom(a)
	local d, open = { [a] = 0 }, { [a] = true }
	while true do
		local u, du
		for id in pairs(open) do
			if not du or d[id] < du then u, du = id, d[id] end
		end
		if not u then return d end
		open[u] = nil
		local wu = nodeAt(u)
		for v in pairs(NR.flights[u].to) do
			local wv = wu and usable(v) and nodeAt(v)
			if wv and wv[1] == wu[1] then
				local dv = du + edgeSecs(u, v, wu, wv)
				if not d[v] or dv < d[v] then d[v], open[v] = dv, true end
			end
		end
	end
end

-- Seconds in the air from flight point `a` to `b` (node ids), over the paths the game
-- offers; nil when no chain of paths joins them. Display only, so it ignores which flight points
-- you've found. Each leg is timed as edgeSecs times it.
function T.flightSecs(a, b)
	if not (NR.flights and NR.flights[a] and NR.flights[b]) then return end
	if a == b then return 0 end
	local d, open = { [a] = 0 }, { [a] = true }
	while true do
		local u, du
		for id in pairs(open) do
			if not du or d[id] < du then u, du = id, d[id] end
		end
		if not u then return end
		if u == b then return du end
		open[u] = nil
		local wu = nodeAt(u)
		for v in pairs(NR.flights[u].to) do
			local wv = NR.flights[v] and nodeAt(v)
			if wu and wv then
				local dv = du + (wu[1] == wv[1] and edgeSecs(u, v, wu, wv) or 600)   -- across continents: a boat, call it ten minutes
				if not d[v] or dv < d[v] then d[v] = dv; open[v] = true end
			end
		end
	end
end

-- The global cooldown (every ability and form swap starts one, 1.5 s or less) shows on the
-- hearthstone and on spells too. It is not the stone or the spell going on cooldown: counting it
-- made a standing hearth or teleport plan replan the whole road on every form swap and every
-- ability in a fight.
T.GCD = 1.5
local function cooled(start, dur)
	return not start or start == 0 or (dur or 0) <= T.GCD or start + (dur or 0) - GetTime() <= 0
end

function T.hearthLeft()
	if NR.itemCount(T.HEARTH) < 1 then return nil end
	local start, dur = NR.itemCooldown(T.HEARTH)
	if not start or start == 0 or (dur or 0) <= T.GCD then return 0 end
	local left = start + dur - (GetTime and GetTime() or 0)
	return left > 0 and left or 0
end

local function hearthReady()
	return T.hearthLeft() == 0
end

-- Class travel (mage portals, druid teleports): a teleport your character
-- already knows, ready and castable, that lands in a city or Moonglade from which the step is
-- near. Arrival is the city's middle, which is close enough to plan the rest from.
T.CAST = 10                                               -- seconds to cast and land
T.TELEPORTS = {
	{ class = "MAGE", spell = 3561, map = 1453, name = "Stormwind" }, { class = "MAGE", spell = 3562, map = 1455, name = "Ironforge" },
	{ class = "MAGE", spell = 3565, map = 1457, name = "Darnassus" }, { class = "MAGE", spell = 3567, map = 1454, name = "Orgrimmar" },
	{ class = "MAGE", spell = 3563, map = 1458, name = "Undercity" }, { class = "MAGE", spell = 3566, map = 1456, name = "Thunder Bluff" },
	{ class = "DRUID", spell = 18960, map = 1450, name = "Moonglade" },
}

local function spellCooldown(spell)
	if C_Spell and C_Spell.GetSpellCooldown then
		local cd = C_Spell.GetSpellCooldown(spell)
		local start, dur = cd and cd.startTime, cd and cd.duration
		-- a fight hides the figures, and nothing may be reckoned with them; whether it is cooling down is still told
		if issecretvalue and (issecretvalue(start) or issecretvalue(dur)) then return nil, nil, cd.isActive and not cd.isOnGCD or false end
		return start, dur
	elseif GetSpellCooldown then return GetSpellCooldown(spell) end
end

-- Went on its own cooldown just now: the stone or the spell was used (a cooldown longer than the
-- global one, still running). The only thing a cooldown event may answer. Being shapeshifted, out
-- of mana or mid-fight makes a teleport unusable for a moment, not used: that is not a reason to
-- plan the whole road again.
local function usedUp(kind, spell)
	local start, dur
	if kind == "hearth" then start, dur = NR.itemCooldown(T.HEARTH) else start, dur = spellCooldown(spell) end
	return start and start > 0 and (dur or 0) > T.GCD and start + dur - GetTime() > 0 or false
end
T.usedUp = usedUp

local function castReady(spell)
	if not NR.knows(spell) then return false end
	local usable = C_Spell and C_Spell.IsSpellUsable or IsUsableSpell
	if usable and not usable(spell) then return false end      -- (its second answer, short of mana, is for others)
	local start, dur, cooling = spellCooldown(spell)
	return not cooling and cooled(start, dur)
end

-- -> { spell, name, map } of the teleport that gets you nearest, or nil
function T.bestTeleport(from, to, walk, worth)
	worth = worth or T.WORTH
	local class = select(2, UnitClass("player"))
	local best, bestSecs
	for _, t in ipairs(T.TELEPORTS) do
		if t.class == class and castReady(t.spell) then
			local after, f2 = T.ground({ t.map, 50, 50 }, to)
			local secs = after and (T.CAST + after) or nil
			if not secs and t.map == to[1] then secs = T.CAST + dist(50, 50, to[2], to[3]) / T.speed() end
			if secs and secs + worth < walk and (not bestSecs or secs < bestSecs) then best, bestSecs = t, secs end
		end
	end
	return best, bestSecs
end

-- Crossing the sea: a spot on the other
-- continent used to leave the arrow with nothing to point at. Now the trip is planned whole:
-- the boats and zeppelins of both sides (Data/Crossings.lua,
-- from the people who stand at each end in our own quest data), weighed with the flights you
-- have at either end, so the card can list "Fly to Menethil Harbor", "Boat to Theramore", and
-- the arrow leads to the next thing to do. Worked out when the step or the
-- place changes, never per frame.
T.CROSSINGS = NR.crossings or {}
T.GUESS = "(the dock may be a little off)"
T.CROSS = 240         -- seconds for a wait and a ride, where a crossing's own time is not on record
-- No walk joins the two places { map, x, y }: another continent, or an island.
function T.apart(a, b)
	local la, lb = landOf(a), landOf(b)
	return la ~= nil and lb ~= nil and la ~= lb
end
local function yards(a, b)      -- straight yards between two places on one continent, or nil
	local ac, ax, ay = T.world(a[1], a[2], a[3])
	local bc, bx, by = T.world(b[1], b[2], b[3])
	if ac and bc and ac == bc then return dist(ax, ay, bx, by) end
end
local memo = {}
-- The crossing to take from `from` (where you stand, by default) to reach `to`:
-- { map, x, y, name = "zeppelin to ...", to, kind, secs = the whole trip, there = seconds to the
--   dock, first/last = the flight to the dock if one is quicker, after, first2/last2 = the same
--   on the far side } pointing at where you board; nil on the same land or with no crossing known.
T.RIDE = 300          -- seconds on foot from where a ride on the same land (the Deeprun Tram, the zeppelin to Grom'gol) is weighed too
function T.crossing(to, from, same)      -- same: a ride that only saves the walk, both ends on this land
	if not (to and to[1]) then return nil end
	if not from then
		local map, mx, my = T.where()
		if not map then return nil end
		from = { map, mx, my }
		ownHere = from                     -- (the arrow asks between two plans: the same letters as the plan)
	end
	local goal = { to[1], to[2] or 50, to[3] or 50 }
	local fl, tl = landOf(from), landOf(goal)
	same = same and true or false
	if not (fl and tl) or (fl == tl) ~= same then return nil end
	-- asked again from the same spot for the same place (the arrow, then the card): the same answer
	local key = ("%d:%.0f:%.0f>%d:%.0f:%.0f%s"):format(from[1], from[2] * 2, from[3] * 2, goal[1], goal[2], goal[3], same and "=" or "")
	if memo.key == key and memo.list == T.CROSSINGS then return memo.out end
	local side = UnitFactionGroup and UnitFactionGroup("player")
	local run = T.speed()
	local function mine(c) return c.side == side or c.side == "Both" end
	local function walkOr(a, b)        -- quickest known way on one land: seconds, and the flight if one is in it
		local secs, f, l = T.ground(a, b)
		if secs then return secs, f, l end
		local y = yards(a, b)
		return y and T.onFoot(a[1], y) / run or 600
	end
	local best, cost
	-- the crossing this place was planned with last time keeps its place unless another saves T.STICK seconds or
	-- more (two piers a few seconds apart flipped the arrow between them as you moved)
	local keep = keptRow and keptKey == ("%d:%.1f:%.1f"):format(goal[1], goal[2], goal[3]) and keptRow or nil
	local function offer(c, total, there, f1, l1, after, f2, l2, nxt)
		local eff = c == keep and total - T.STICK or total
		if cost and eff >= cost then return end
		cost = eff
		best = { c.at[1], c.at[2], c.at[3], name = c.name, to = c.to, kind = c.kind, land = c.land, secs = total, row = c,
			there = there, first = f1, last = l1, after = after, first2 = f2, last2 = l2, next = nxt }
		-- two boats from one harbour, and nobody has ridden this one yet: which pier is whose is our
		-- reading of the layout, not proven (Data/Crossings.lua, guess). The card says so, so nobody
		-- steps on the wrong boat trusting us; the first ride anyone records makes it sure.
		best.twin = c.guess and not c.sure or nil
	end
	for _, c in ipairs(T.CROSSINGS) do
		if mine(c) and (c.same or false) == same and landOf(c.at) == fl and landOf(c.land) == tl then
			local there, f1, l1 = walkOr(from, c.at)
			local after, f2, l2 = walkOr(c.land, goal)
			offer(c, there + (c.secs or T.CROSS) + after, there, f1, l1, after, f2, l2)
		end
	end
	-- no one crossing joins the two lands (Teldrassil to the Eastern Kingdoms): two in a row,
	-- and the plan names the first
	if not best and not same then
		for _, c in ipairs(T.CROSSINGS) do
			local mid = mine(c) and landOf(c.at) == fl and landOf(c.land)
			if mid and mid ~= fl and mid ~= tl then
				for _, d in ipairs(T.CROSSINGS) do
					if mine(d) and landOf(d.at) == mid and landOf(d.land) == tl then
						local there, f1, l1 = walkOr(from, c.at)
						local between = walkOr(c.land, d.at)
						local after, f2, l2 = walkOr(d.land, goal)
						offer(c, there + (c.secs or T.CROSS) + between + (d.secs or T.CROSS) + after, there, f1, l1, after, f2, l2, d)
					end
				end
			end
		end
	end
	-- three in a row (Teldrassil to Zephras Isle, whose zeppelin leaves from Alterac): the plan names the first two
	if not best and not same then
		for _, c in ipairs(T.CROSSINGS) do
			local mid = mine(c) and landOf(c.at) == fl and landOf(c.land)
			for _, d in ipairs(mid and mid ~= fl and T.CROSSINGS or {}) do
				local far = mine(d) and landOf(d.at) == mid and landOf(d.land)
				for _, e in ipairs(far and far ~= mid and far ~= fl and T.CROSSINGS or {}) do
					if mine(e) and landOf(e.at) == far and landOf(e.land) == tl then
						local there, f1, l1 = walkOr(from, c.at)
						local between = walkOr(c.land, d.at) + (d.secs or T.CROSS) + walkOr(d.land, e.at)
						offer(c, there + (c.secs or T.CROSS) + between + (e.secs or T.CROSS) + walkOr(e.land, goal), there, f1, l1, nil, nil, nil, d)
					end
				end
			end
		end
	end
	memo.key, memo.list, memo.out = key, T.CROSSINGS, best
	return best
end
function T.forgetCrossing() memo.key = nil end

-- Places nobody walks up to or down from: somebody at the foot of the mountain sends you up, somebody on top sends you back.
-- `top`: the ground up there, in boxes of world
-- yards { from north, to north, from west, to west }, none with a spot in it that one comes to from below. Where they stand
-- and what they offer: cMaNGOS classic-db (GPL v3), 3503 and 3421. `first`: what the first time takes, until that quest is done.
T.SENT = {
	{ c = 1, up = { 1447, 28.11, 50.09, name = "Sanath Lim-yo", quest = "Meeting with the Master", way = "up",
			first = { 3381, "The first time it costs 2 Undamaged Hippogryph Feathers." } },
		down = { 1447, 26.47, 46.27, name = "Nyrill", quest = "Return Trip", way = "down" },
		top = { { 3872, 4024, -4840, -4616 }, { 3792, 3872, -4736, -4576 }, { 3800, 3856, -4552, -4480 }, { 3952, 4016, -4880, -4840 },
			{ 3760, 3792, -4648, -4592 }, { 3824, 3872, -4744, -4552 }, { 3856, 3872, -4776, -4744 }, { 3784, 3800, -4536, -4512 },
			{ 3784, 3792, -4728, -4712 }, { 3808, 3824, -4568, -4552 } } },       -- Archmage Xylem's tower in Azshara
}
local function atop(s, x, y)
	for _, b in ipairs(s.top) do
		if x >= b[1] and x <= b[2] and y >= b[3] and y <= b[4] then return true end
	end
	return false
end
-- Whoever sends you on your way to `to`: { map, x, y, name, quest, way = "up" or "down" }, or nil when you can walk there.
function T.sender(to)
	if not (to and to[1] and to[2] and to[3]) or UnitOnTaxi and UnitOnTaxi("player") then return nil end
	local tc, tx, ty = T.world(to[1], to[2], to[3])
	if not tc then return nil end
	local c, x, y, known = nil, nil, nil, false
	for _, s in ipairs(T.SENT) do
		if s.c == tc then
			if not known then
				known = true
				local map, mx, my = T.where()
				if map then c, x, y = T.world(map, mx, my) end
			end
			if c == tc and x then
				local there, here = atop(s, tx, ty), atop(s, x, y)
				if there ~= here then return there and s.up or s.down end
			end
		end
	end
end

-- What play has taught: a crossing someone rode gives the real
-- pier, the real landing and the real wait. A learned row that matches a crossing we know
-- (both ends within T.SAME_DOCK yards of ours) corrects it. One
-- you rode yourself that we did not know is added, for you. Run once at login.
T.SAME_DOCK = 500
local function learnOne(a, b, secs, mine)
	local found
	for _, c in ipairs(T.CROSSINGS) do
		do      -- the same crossing when both ends lie close in the world (a city and the zone round it are two maps of one place)
			local y, z = yards(c.at, a), yards(c.land, b)
			if y and z and y <= T.SAME_DOCK and z <= T.SAME_DOCK then
				if not c.dock then c.at, c.land = a, b end      -- (the game's own pier needs no telling)
				c.sure, found = true, true
				if secs and secs > 0 then c.secs = secs end
			end
		end
	end
	if not found and mine then
		local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(b[1])
		local name = info and info.name or "the far side"
		T.CROSSINGS[#T.CROSSINGS + 1] = { side = UnitFactionGroup and UnitFactionGroup("player") or "Both", kind = "crossing",
			at = a, land = b, to = name, name = "ride to " .. name, secs = secs and secs > 0 and secs or T.CROSS }
	end
end
function T.learn()
	local book = NR.gateBook and NR.gateBook.crossings
	for _, r in ipairs(book or {}) do
		if (r.n or 0) >= 1 and r.a and r.b then learnOne(r.a, r.b, (r.wait or 0) + (r.ride or 0), false) end
	end
	local live



	for _, r in ipairs(live or {}) do
		if r.a and r.ax and r.b and r.bx then
			local n = r.waits and r.waits > 0 and r.waits or nil
			learnOne({ r.a, r.ax, r.ay }, { r.b, r.bx, r.by }, n and ((r.wait or 0) + (r.ride or 0)) / n or nil, true)
		end
	end
	T.forgetCrossing()
end
NR.on("PLAYER_LOGIN", function() T.learn() T.forgetGates() keptKey, keptKind, keptRow = nil, nil, nil end)

-- Gates between zones: between two zones the arrow was a
-- straight line, over whatever mountain stood in it. Now it knows the passes: Data/Gates.lua
-- holds where walks cross from one zone into the next (found on Shortest Path Forever's walking
-- maps with our own spawn data; seeds, n = 0), and Data/Gates_Learned.lua
-- holds the ones people really walked. When the spot you are sent to is in another zone, the
-- arrow leads to the gate first, then through it, then to the spot.
-- A learned gate is believed. A seed is only followed when it lies about on the way
-- (T.GATE_BEND): a wrong seed can then bend the arrow a little, never send you off.
-- Asked when the arrow aims (a step change, a zone change, about once a second while a gate
-- is in play), never per frame.
T.GATE_BEND = 1.6      -- a seed gate may make the walk this many times the straight line, plus...
T.GATE_SLACK = 300     -- ...this many yards (and never more than half the straight line again)
T.GATE_NEAR = 40       -- yards: this close to the near side, the arrow moves on to the far side
T.GATE_FAR = 150       -- a spot nearer than this needs no gate
T.GATE_HOLD = 240      -- seconds a gate stays passed once you have stood in it
local gateList, gatePair   -- the gates between the two zones in hand: { { a, b, n, c, ax, ay, bx, by } }: seeds, the book, your own
local gatePassed = {}  -- [row] = when you stood on its near side
local gateNow, gateFor -- the gate in play and the map it leads to: kept until passed or the zone changes, so it never comes and goes
-- Only the gates between these two zones are ever built (the seeds stay one string): a handful of rows.
local function gates(m1, m2)
	local pair = m1 * 100000 + m2
	if gateList and gatePair == pair then return gateList end
	gateList, gatePair, gatePassed = {}, pair, {}
	local function add(a, ax, ay, b, bx, by, n)
		if not ((a == m1 and b == m2) or (a == m2 and b == m1)) then return end
		local ac, awx, awy = T.world(a, ax, ay)
		local bc, bwx, bwy = T.world(b, bx, by)
		if ac and bc and ac == bc then gateList[#gateList + 1] = { a = { a, ax, ay }, b = { b, bx, by }, n = n, c = ac, ax = awx, ay = awy, bx = bwx, by = bwy } end
	end
	for a, ax, ay, b, bx, by in (NR.gateSeeds or ""):gmatch("(%d+),([%d.]+),([%d.]+),(%d+),([%d.]+),([%d.]+)") do
		add(tonumber(a), tonumber(ax), tonumber(ay), tonumber(b), tonumber(bx), tonumber(by), 0)
	end
	for _, r in ipairs(NR.gateBook and NR.gateBook.gates or {}) do add(r.a[1], r.a[2], r.a[3], r.b[1], r.b[2], r.b[3], math.max(1, r.n or 1)) end





	return gateList
end
function T.forgetGates() gateList, gatePassed, gateNow, gateFor = nil, {}, nil, nil end
-- The gate to lead to on the way to `to` = { map, x, y }, from where you stand:
-- { map, x, y, via = true, gate = true, into = the zone's name } or nil (same zone, close by,
-- no gate between the two zones, or none that lies on the way).
function T.gate(to)
	if not (to and to[1] and to[2]) then return nil end
	local map, mx, my = T.where()
	if not map or map == to[1] then return nil end
	local pc, px, py = T.world(map, mx, my)
	local tc, tx, ty = T.world(to[1], to[2], to[3])
	if not (pc and tc and pc == tc) or T.apart({ map, mx, my }, to) then return nil end
	local straight = dist(px, py, tx, ty)
	local key = ("%d>%d:%.0f:%.0f"):format(map, to[1], to[2], to[3] or 0)      -- held for this spot only: a new step is weighed afresh
	local held = gateNow and gateFor == key and gateNow or nil
	if not held then gateNow, gateFor = nil, nil end
	if straight < T.GATE_FAR and not held then return nil end
	local best, cost, flip
	for _, g in ipairs(gates(map, to[1])) do
		if g.c == pc then
			local near
			if g.a[1] == map and g.b[1] == to[1] then near = false
			elseif g.b[1] == map and g.a[1] == to[1] then near = true end
			if near ~= nil then
				local nx, ny, fx, fy = g.ax, g.ay, g.bx, g.by
				if near then nx, ny, fx, fy = g.bx, g.by, g.ax, g.ay end
				local d = dist(px, py, nx, ny) + dist(nx, ny, fx, fy) + dist(fx, fy, tx, ty)
				if (g.n >= 1 or g == held or d <= straight * T.GATE_BEND + math.min(T.GATE_SLACK, straight * 0.5)) then
					if g == held then d = d * 0.5 end         -- the one in play stays in play
					if g.n >= 1 then d = d * 0.8 end          -- a walked gate over a guessed one of about the same length
					if not cost or d < cost then best, cost, flip = g, d, near end
				end
			end
		end
	end
	if not best then return nil end
	gateNow, gateFor = best, key
	local nearPos, farPos, nx, ny = best.a, best.b, best.ax, best.ay
	if flip then nearPos, farPos, nx, ny = best.b, best.a, best.bx, best.by end
	local t = GetTime and GetTime() or 0
	-- passed: you stood in it, or you went by a little to the side and are already nearer the spot than the gate is
	-- and a gate you passed stays passed while you linger around it (a stand at the pass, a fight beside it):
	-- the clock only runs once you are farther than T.GATE_FAR from it
	local atGate, was = dist(px, py, nx, ny), gatePassed[best]
	if atGate <= T.GATE_NEAR or straight < dist(nx, ny, tx, ty) or (was and t - was < T.GATE_HOLD and atGate <= T.GATE_FAR) then gatePassed[best] = t end
	local through = gatePassed[best] and t - gatePassed[best] < T.GATE_HOLD
	local p = through and farPos or nearPos
	local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(to[1])
	return { p[1], p[2], p[3], via = true, gate = true, into = info and info.name or nil }
end

local function townOf(node) return NR.flights[node][5]:match("^[^,]+") end
local function cap(s) return s:sub(1, 1):upper() .. s:sub(2) end

-- The plan for the current step. Sets T.plan = { kind, secs, leg, text } or nil.
T.LEG_WALK = 500      -- a closing walk shorter than this is not a leg of its own
T.TIP_SECS = 6         -- how long the arrow's travel tip stays before the yards come back
-- the tip while it lasts, else nil (Quiet keeps the yards)
function T.tipNow()
	if not (T.tip and T.tipUntil and GetTime and GetTime() < T.tipUntil) or NR.opt("quiet") then return nil end
	return T.tip
end

local hearthGen = 0
local walkKey, walkLow    -- the place whose walk is held, and the least seconds on foot you have been from it since

-- Look ahead a few steps: if an upcoming step is right by your hearth bind spot and returning
-- there saves substantially more than hearthing right now, hold the hearthstone instead.
function T.hearthSaveLater(curSaved, bindPos)
	if not (bindPos and G.route and G.route.steps and G.upcoming) then return nil end
	if (curSaved or 0) >= T.HEARTH_BIG then return nil end
	local cur = G.current and G.current()
	local prevPos = cur and G.posOf and G.posOf(cur)
	if not prevPos then return nil end
	local run = T.speed()
	local up = G.upcoming(T.HEARTH_AHEAD)
	for k, idx in ipairs(up or {}) do
		local s = G.route.steps[idx]
		local p = s and G.posOf and G.posOf(s)
		if p and p[1] then
			local homeD = yards(bindPos, p)
			if homeD and homeD <= T.HEARTH_HOLD_NEAR then
				local walkBack = T.ground(prevPos, p)
				if not walkBack then
					local yd = yards(prevPos, p)
					walkBack = yd and (T.onFoot(p[1], yd) / run) or nil
				end
				local hearthBack = T.HEARTH_CAST + T.onFoot(p[1], homeD) / run
				local laterSave = walkBack and (walkBack - hearthBack) or 0
				if laterSave >= (curSaved or 0) + T.HEARTH_HOLD_EXTRA then
					return {
						save = laterSave,
						stepsAway = k,
						step = s,
						title = (G.titleOf and G.titleOf(s)) or s.text or "a later stop",
					}
				end
			end
			prevPos = p
		end
	end
	return nil
end

function T.compare(from, to)
	if not (from and to) then return nil end
	local secs, first, last = T.ground(from, to)
	local fc, fx, fy = T.world(from[1], from[2], from[3])
	local tc, tx, ty = T.world(to[1], to[2], to[3])
	local apart = T.apart(from, to)       -- another continent, or an island: no walk joins them
	local walk = (fc and tc and fc == tc and not apart) and T.onWay(to, dist(fx, fy, tx, ty), tc, nil, ownEnd(from), doorRow(to)) / T.speed() or math.huge
	local cross
	if walk == math.huge then cross = T.crossing(to, from) elseif walk > T.RIDE then cross = T.crossing(to, from, true) end
	local hLeft = T.hearthLeft()
	local bind = NakisRoadChar and NakisRoadChar.bind
	local hBind, hSecs, hWait, f2, l2, hcross
	if bind and bind.pos and bind.name == (GetBindLocation and GetBindLocation()) and hLeft ~= nil then
		hBind = bind.name
		local after
		if T.apart(bind.pos, to) then          -- home is on the wrong side too: is its dock nearer?
			hcross = T.crossing(to, bind.pos)
			after, f2, l2 = hcross and hcross.secs, hcross and hcross.first, hcross and hcross.last
			T.forgetCrossing()                   -- (the arrow asks from where you stand, not from home)
		else
			after, f2, l2 = T.ground(bind.pos, to)
		end
		if after then
			hSecs = T.HEARTH_CAST + after
			if hLeft > 0 then hWait = hLeft + hSecs end
		end
	end
	return {
		walk = walk, apart = apart,
		fc = fc, fx = fx, fy = fy, tc = tc, tx = tx, ty = ty,
		fly = first and secs or nil, flyFrom = first, flyTo = last,
		cross = cross,
		hearthLeft = hLeft, hearthBind = hBind, hearth = hSecs, hearthWait = hWait,
		hearthFlyFrom = f2, hearthFlyTo = l2, hearthCross = hcross,
	}
end

local function fmtMin(s)
	return ("about %d min"):format(math.max(1, math.floor(s / 60 + 0.5)))
end
local function fmtClock(s)
	s = math.max(0, math.floor(s + 0.5))
	return ("%d:%02d"):format(math.floor(s / 60), s % 60)
end

function T.tipLines(plan)
	local cmp = plan and plan.cmp
	local hs = T.hearthSoon
	local hh = T.hearthHold
	if not (cmp or hs or hh or (plan and plan.text)) then return nil end
	local out = { "Travel options" }
	if cmp then
		if cmp.walk < math.huge then
			out[#out + 1] = ("On foot: %s"):format(fmtMin(cmp.walk))
		end
		if cmp.fly and cmp.flyFrom and cmp.flyTo and NR.flights and NR.flights[cmp.flyFrom] and NR.flights[cmp.flyTo] then
			local line = ("Fly %s to %s: %s"):format(townOf(cmp.flyFrom), townOf(cmp.flyTo), fmtMin(cmp.fly))
			if cmp.walk < math.huge and cmp.walk - cmp.fly >= 60 then
				line = line .. (" (saves %d min)"):format(math.floor((cmp.walk - cmp.fly) / 60 + 0.5))
			end
			out[#out + 1] = line
		end
		if cmp.hearth and cmp.hearthBind then
			local alt = math.min(cmp.walk, cmp.fly or math.huge)
			if cmp.hearthLeft == 0 then
				local line = ("Hearth to %s: %s"):format(cmp.hearthBind, fmtMin(cmp.hearth))
				if alt < math.huge and alt - cmp.hearth >= 60 then
					line = line .. (" (saves %d min)"):format(math.floor((alt - cmp.hearth) / 60 + 0.5))
				end
				out[#out + 1] = line
			elseif cmp.hearthLeft and cmp.hearthLeft > 0 then
				local line = ("Hearth to %s: ready in %s"):format(cmp.hearthBind, fmtClock(cmp.hearthLeft))
				if cmp.hearthWait and alt < math.huge and alt - cmp.hearthWait >= 60 then
					line = line .. (" (saves %d min)"):format(math.floor((alt - cmp.hearthWait) / 60 + 0.5))
				end
				out[#out + 1] = line
			end
		end
		if cmp.tele and cmp.teleSecs then
			local line = ("Teleport %s: %s"):format(cmp.tele.name, fmtMin(cmp.teleSecs))
			if cmp.walk < math.huge and cmp.walk - cmp.teleSecs >= 60 then
				line = line .. (" (saves %d min)"):format(math.floor((cmp.walk - cmp.teleSecs) / 60 + 0.5))
			end
			out[#out + 1] = line
		end
	elseif plan and plan.text then
		out[#out + 1] = plan.text
	end
	if hs and not cmp then
		local rem = hs.readyAt and (hs.readyAt - (GetTime and GetTime() or 0)) or hs.left
		local line = ("Hearth to %s: ready in %s"):format(hs.bind, fmtClock(rem))
		if hs.save and hs.save >= 60 then
			line = line .. (" (saves %d min)"):format(math.floor(hs.save / 60 + 0.5))
		end
		out[#out + 1] = line
	end
	if hh then
		out[#out + 1] = ("Save your hearth for %s and cut about %d min off the trip."):format(hh.title, math.max(1, math.floor((hh.save or 0) / 60 + 0.5)))
	end
	return #out > 1 and out or nil
end

function T.update()
	local was = T.plan
	T.plan, T.hearthSoon, T.hearthHold = nil, nil, nil
	hearthGen = hearthGen + 1
	local myGen = hearthGen
	T.forgetCrossing()
	if UnitIsGhost and UnitIsGhost("player") then T.tipKey, T.tip = nil, nil return end      -- a ghost only walks: no flight, no stone, no boat
	local step = G.current()
	-- a side trip (a dungeon's giver, a class quest, a door, a hand-in) is where the arrow goes, so the
	-- way there is planned for it, not for the road's step
	--
	local trip = NR.arrow and NR.arrow.trip
	if NR.atSixty then step = nil end                     -- at 60 only a trip you asked for is planned
	local to = trip and { trip[1], trip[2], trip[3] } or (step and G.posOf(step))
	local handoff
	if not step and not trip and NR.road and not NR.atSixty then           -- the zone is done: plan the way to the next one
		handoff = NR.road.next()
		to = handoff and handoff.entry
		if not handoff then local c = NR.road.rest() to = c and c.pos end
	end
	if to and IsInInstance then                           -- in a dungeon you walk: no boat or flight to the next boss
		local inside, kind = IsInInstance()
		if inside and (kind == "party" or kind == "raid") then T.tipKey, T.tip = nil, nil return end
	end
	local from = to and T.here()
	if not from then return end
	local placeKey, now = ("%d:%.1f:%.1f"):format(to[1], to[2], to[3] or 0), GetTime and GetTime() or 0
	keepEnd(from, to, placeKey, now, was)
	local cmp = T.compare(from, to)
	local walk = cmp.walk
	local first, last = cmp.flyFrom, cmp.flyTo
	local fc, tc, tx, ty = cmp.fc, cmp.tc, cmp.tx, cmp.ty
	local plan
	local walked = T.walkFor[placeKey] and now - T.walkFor[placeKey] < T.SKIP_HOLD
	if walked then
		-- the walk you chose goes on for as long as you are still on your way there: each look renews it (a hold that
		-- ran out on the clock brought the flight master back mid-walk), until you are well farther off than you got
		-- (a hearth, a death run, a long detour): then the flight is weighed afresh
		if walkKey ~= placeKey then walkKey, walkLow = placeKey, walk end
		if walk <= walkLow + T.SKIP_BACK then
			T.walkFor[placeKey], walkLow = now, math.min(walkLow, walk)
		else
			T.walkFor[placeKey], walked, walkKey = nil, false, nil
		end
	elseif walkKey == placeKey then
		walkKey = nil                       -- lapsed unseen: a walk chosen again starts its count afresh
	end
	if cmp.fly and cmp.fly + (T.WORTH - stick("fly", placeKey)) < walk and not walked then
		plan = { kind = "fly", secs = cmp.fly, leg = { NR.flights[first][1], NR.flights[first][2], NR.flights[first][3] },
			text = ("Fly %s to %s"):format(NR.flights[first][5]:match("^[^,]+"), NR.flights[last][5]:match("^[^,]+")) }
	end
	-- across the water: the boat or zeppelin, with a flight to its dock when that is quicker
	local cross = cmp.cross
	local need = T.WORTH - stick("away", placeKey)
	if cross and (not plan or cross.secs + need < plan.secs) and (walk == math.huge or not walked and cross.secs + need < walk) then
		local f = cross.first and NR.flights[cross.first]
		plan = { kind = "away", secs = cross.secs, cross = cross, leg = f and { f[1], f[2], f[3] } or nil,
			text = f and ("Fly to %s, then take the %s"):format(townOf(cross.last), cross.name) or ("Take the " .. cross.name) }
	end
	local bind = NakisRoadChar and NakisRoadChar.bind
	local hcross
	local alt = math.min(walk, plan and plan.secs or math.huge)
	local hearthNeed = ((walk == math.huge) and T.WORTH or T.HEARTH_WORTH) - stick("hearth", placeKey)
	T.hearthFly = { cmp.hearthFlyFrom, cmp.hearthFlyTo }
	if cmp.hearth and cmp.hearthLeft == 0 and cmp.hearth + hearthNeed < alt then
		local hold = (walk < math.huge) and T.hearthSaveLater(alt - cmp.hearth, bind and bind.pos) or nil
		if hold then
			T.hearthHold = hold
		else
			local f2, l2 = cmp.hearthFlyFrom, cmp.hearthFlyTo
			hcross = cmp.hearthCross
			plan = { kind = "hearth", secs = cmp.hearth, leg = nil, cross = hcross,
				text = ("Hearth to %s"):format(cmp.hearthBind) ..
					(f2 and (", then fly %s to %s"):format(townOf(f2), townOf(l2)) or "") ..
					(hcross and (", then take the %s"):format(hcross.name) or "") }
		end
	elseif cmp.hearthWait and cmp.hearthLeft and cmp.hearthLeft > 0 and cmp.hearthLeft <= T.HEARTH_WAIT_MAX and cmp.hearthWait + hearthNeed < alt then
		T.hearthSoon = {
			left = cmp.hearthLeft,
			readyAt = (GetTime and GetTime() or 0) + cmp.hearthLeft,
			bind = cmp.hearthBind,
			save = alt < math.huge and (alt - cmp.hearthWait) or nil,
			total = cmp.hearthWait,
			flyTo = cmp.hearthFlyTo and townOf(cmp.hearthFlyTo) or nil,
		}
		if C_Timer and C_Timer.After then
			C_Timer.After(cmp.hearthLeft + 0.5, function()
				if hearthGen == myGen and G.onChange then G.onChange() end
			end)
		end
	end
	local tele, tsecs = T.bestTeleport(from, to, math.min(walk, plan and plan.secs or math.huge), T.WORTH - stick("cast", placeKey))
	if tele then
		plan = { kind = "cast", secs = tsecs, spell = tele.spell, leg = nil, text = ("Cast Teleport: %s"):format(tele.name) }
	end
	if not plan and walk == math.huge then
		plan = { kind = "away", text = (fc ~= tc and "On another continent" or "Across the water") .. ": take the boat or zeppelin" }
	end
	if not plan and handoff and walk < math.huge then   -- the way to the next zone, even on foot
		plan = { kind = "walk", secs = walk, leg = nil, text = ("Head to %s"):format(handoff.route.name) }
	end
	-- what it saves over walking, for the arrow's short tip
	if plan and plan.secs and walk < math.huge and (plan.kind == "fly" or plan.kind == "hearth" or plan.kind == "cast") then
		plan.saved = walk - plan.secs
	end
	cmp.tele, cmp.teleSecs = tele, tsecs
	if plan then
		plan.cmp = cmp
		plan.to, plan.placeKey = to, placeKey
		plan.hearthSoon = T.hearthSoon
		plan.hearthHold = T.hearthHold
	end
	local key = plan and (plan.kind .. (plan.text or "")) or nil
	if key ~= T.tipKey then
		T.tipKey = key
		local m = plan and plan.saved and math.floor(plan.saved / 60 + 0.5)
		T.tip = m and m >= 1 and ("%s\nsaves %d min"):format(plan.kind == "fly" and "Fly" or plan.kind == "hearth" and "Hearth" or "Teleport", m) or nil
		T.tipUntil = T.tip and GetTime and (GetTime() + T.TIP_SECS) or nil
	end
	-- the way there, leg by leg:
	-- at most 3 short legs, each in plain words, and the minutes in all
	if plan and plan.secs and plan.kind ~= "walk" then
		local legs = {}
		if plan.kind == "hearth" then
			legs[1] = ("Hearth to %s"):format(bind.name)
		elseif plan.kind == "cast" then
			legs[1] = plan.text
		end
		local f, l = first, last
		if plan.kind == "hearth" then f, l = T.hearthFly and T.hearthFly[1], T.hearthFly and T.hearthFly[2] end
		local x = plan.cross
		if plan.kind == "away" and x then f, l = x.first, x.last end
		if plan.kind ~= "cast" and f and l and NR.flights[f] and NR.flights[l] then
			legs[#legs + 1] = ("Fly to %s"):format(townOf(l))
		end
		local lastPos = (plan.kind ~= "cast" and l and NR.flights[l]) and { NR.flights[l][1], NR.flights[l][2], NR.flights[l][3] }
			or (plan.kind == "hearth" and bind and bind.pos) or nil
		if x then                              -- then the crossing, and what waits on the far side
			legs[#legs + 1] = cap(x.name)
			if x.twin then legs[#legs + 1] = T.GUESS end       -- (an aside under the leg it is about, never a leg of its own)
			lastPos = x.land
			if x.next then legs[#legs + 1] = cap(x.next.name) lastPos = x.next.land end
			if x.last2 and NR.flights[x.last2] then
				legs[#legs + 1] = ("Fly to %s"):format(townOf(x.last2))
				lastPos = { NR.flights[x.last2][1], NR.flights[x.last2][2], NR.flights[x.last2][3] }
			end
		end
		if lastPos then
			local ac, ax, ay = T.world(lastPos[1], lastPos[2], lastPos[3])
			local yd = ac and tc and ac == tc and dist(ax, ay, tx, ty)
			if yd and yd >= T.LEG_WALK then legs[#legs + 1] = ("On foot, %s yd"):format(NR.big(math.floor(yd / 10 + 0.5) * 10)) end
		end
		while #legs > 3 + (x and x.twin and 1 or 0) do table.remove(legs) end      -- three legs; the aside rides along with its boat
		if #legs >= 2 then plan.legs, plan.mins = legs, math.max(1, math.floor(plan.secs / 60 + 0.5)) end
	end
	if plan and plan.secs then
		plan.text = plan.text .. (" (about %d min)"):format(math.max(1, math.floor(plan.secs / 60 + 0.5)))

	end
	T.plan = plan
	keptKey, keptKind, keptRow = placeKey, plan and plan.kind or nil, cmp.cross and cmp.cross.row or nil
end

function T.leg()
	return T.plan and T.plan.leg
end

-- Walk when you would rather. The plan only ever
-- offers flights you know, from the points you have found. And when it says fly but you head on past the
-- flight master towards the place, the guide takes the hint: no setting, it plans the walk instead and the
-- arrow follows the road. Asked about once a second while the arrow leads to a flight master.
T.SKIP_AWAY = 150     -- yards: this much farther from the flight master than you have been...
T.SKIP_ON = 60        -- ...and this much nearer the place: you went on past
T.SKIP_HOLD = 900     -- seconds the walk stays chosen for that place without a look at it (every look renews it)
T.SKIP_BACK = 120     -- seconds: farther from the place on foot than you ever got since, and the walk is no longer your choice
T.walkFor = {}        -- [place] = when you chose to walk there
local legWatch        -- { key, m, x, y (the flight master), best, bestTo }
function T.watchLeg()
	local p = T.plan
	if UnitOnTaxi and UnitOnTaxi("player") then legWatch = nil return end      -- in the air: that is taking the flight, not walking past it
	local leg = p and (p.kind == "fly" and p.leg or p.kind == "away" and p.cross and p.cross.row and p.cross.row.same and (p.leg or p.cross))
	if not (leg and p.to and p.placeKey) then legWatch = nil return end
	local here = T.here()
	if not here then return end
	local hc, hx, hy = T.world(here[1], here[2], here[3])
	local lc, lx, ly = T.world(leg[1], leg[2], leg[3])
	local tc, tx, ty = T.world(p.to[1], p.to[2], p.to[3])
	if not (hc and lc and tc and hc == lc and hc == tc) then return end
	local dLeg, dTo = dist(hx, hy, lx, ly), dist(hx, hy, tx, ty)
	-- the same flight master for the same place, even when the trip was planned again (a new table each time)
	if not legWatch or legWatch.key ~= p.placeKey or legWatch.m ~= leg[1] or legWatch.x ~= leg[2] or legWatch.y ~= leg[3] then
		legWatch = { key = p.placeKey, m = leg[1], x = leg[2], y = leg[3], best = dLeg, bestTo = dTo }
		return
	end
	if dLeg < legWatch.best then legWatch.best, legWatch.bestTo = dLeg, dTo end      -- where you stood nearest it
	if dTo < legWatch.bestTo - T.SKIP_ON and dLeg > legWatch.best + T.SKIP_AWAY then
		T.walkFor[p.placeKey] = GetTime and GetTime() or 0
		legWatch = nil
		if G.onChange then G.onChange() end      -- plans the walk, redraws the card, re-aims the arrow
		return true
	end
end

-- ---------------------------------------------------------------- where to set your hearth
-- Standing at an innkeeper of yours, with the hearthstone in the bag: say so once if binding
-- here would put home at least T.BIND_WORTH seconds closer to where the next stretch of road
-- goes than your bind does. Never per frame: a slow check that does nothing until you are
-- within a few map units of an inn on this very map, and one line per inn per character.
T.BIND_WORTH, T.BIND_AHEAD, T.INN_NEAR = 240, 10, 1.5

local function inRoadAhead()   -- the next few spots you will really walk to, in your own order, as { map, x, y }
	local out, steps = {}, G.route and G.route.steps
	if not (steps and G.index) then return out end
	local function add(i)
		local p = steps[i] and steps[i].pos
		if p and p[1] then out[#out + 1] = p end
	end
	add(G.index)
	for _, i in ipairs(G.upcoming(T.BIND_AHEAD - 1)) do add(i) end
	return out
end

-- -> seconds saved, or nil. `inn` and the bind are { map, x, y }.
function T.bindGain(inn, bind, ahead)
	if #ahead < 3 then return end
	local total, n = 0, 0
	for _, p in ipairs(ahead) do
		local viaBind, viaInn = T.ground(bind, p), T.ground(inn, p)
		if viaBind and viaInn then total, n = total + (viaBind - viaInn), n + 1 end
	end
	if n >= 3 then return total / n end
end

-- Read-only offer for Town.lua: best inn on `map` that moves home >= T.BIND_WORTH closer.
function T.bindOffer(map)
	local c = NakisRoadChar
	local bind = c and c.bind
	if not (bind and bind.pos and NR.inns) or NR.itemCount(T.HEARTH) < 1 then return nil end
	map = map or (T.where and select(1, T.where()))
	if not map then return nil end
	local side = (UnitFactionGroup and UnitFactionGroup("player") or ""):sub(1, 1)
	local ahead = inRoadAhead()
	local best
	for i, inn in ipairs(NR.inns) do
		if inn[1] == map and (inn[4] == side or inn[4] == "B") then
			if not (bind.pos[1] == map and dist(bind.pos[2], bind.pos[3], inn[2], inn[3]) <= T.INN_NEAR * 3) then
				local gain = T.bindGain({ inn[1], inn[2], inn[3] }, bind.pos, ahead)
				if gain and gain >= T.BIND_WORTH and (not best or gain > best.gain) then
					best = { idx = i, inn = inn, name = inn[5]:gsub("^Innkeeper ", ""), gain = gain, mins = math.floor(gain / 60 + 0.5) }
				end
			end
		end
	end
	return best
end

function T.checkBind()
	if NR.opt and NR.opt("asides") == false then return end
	local c = NakisRoadChar
	local bind = c and c.bind
	if not (bind and bind.pos and NR.inns) or NR.itemCount(T.HEARTH) < 1 then return end
	local map, x, y = T.where()
	if not map then return end
	local side = (UnitFactionGroup("player") or ""):sub(1, 1)
	for i, inn in ipairs(NR.inns) do
		if inn[1] == map and (inn[4] == side or inn[4] == "B") and dist(inn[2], inn[3], x, y) <= T.INN_NEAR then
			c.bindSaid = c.bindSaid or {}
			if c.bindSaid[i] then return end
			c.bindSaid[i] = true   -- once per inn, whatever the answer
			if bind.pos[1] == map and dist(bind.pos[2], bind.pos[3], inn[2], inn[3]) <= T.INN_NEAR * 3 then return end
			local gain = T.bindGain({ inn[1], inn[2], inn[3] }, bind.pos, inRoadAhead())
			if gain and gain >= T.BIND_WORTH then
				G.note(("Set your hearth here. From %s's inn, your next stops are about %d min closer."):format(
					inn[5]:gsub("^Innkeeper ", ""), math.floor(gain / 60 + 0.5)))
				if G.onChange then G.onChange() end
			end
			return
		end
	end
end

if C_Timer and C_Timer.NewTicker then C_Timer.NewTicker(6, NR.timed(function() T.checkBind() end, "hearthstone bind check")) end

-- ---------------------------------------------------------------- learning
local function learnTaxi()
	local c = NakisRoadChar
	c.taxi = c.taxi or {}
	local map = GetTaxiMapID and GetTaxiMapID()
	if C_TaxiMap and C_TaxiMap.GetAllTaxiNodes and map then
		for _, n in ipairs(C_TaxiMap.GetAllTaxiNodes(map) or {}) do
			if n.nodeID and n.state ~= 2 then c.taxi[n.nodeID] = true end   -- 2: not discovered
		end
	elseif NumTaxiNodes and TaxiNodeName and NR.flights then
		local byName = {}
		for id, f in pairs(NR.flights) do byName[f[5]] = id end
		for i = 1, NumTaxiNodes() do
			local id = byName[TaxiNodeName(i)]
			if id and (not TaxiNodeGetType or TaxiNodeGetType(i) ~= "NONE") then c.taxi[id] = true end
		end
	end
	-- the map is open, so the point you stand at is yours, whatever name or number the game
	-- gives it (a name we spell differently must never leave it "not learned" for good)
	local here = T.flightHere()
	if here then c.taxi[here] = true end
	T.update()
	if G.onChange then G.onChange() end
end

-- The flight point you are standing at (within T.FLIGHT_HERE yards), by its id, or nil.
T.FLIGHT_HERE = 100
function T.flightHere()
	local map, mx, my = T.where()
	if not (map and NR.flights) then return end
	local hc, hx, hy = T.world(map, mx, my)
	if not hx then return end
	local best, bestD
	for id, f in pairs(NR.flights) do
		local c, x, y = T.world(f[1], f[2], f[3])
		if c == hc and x then
			local d = math.sqrt((x - hx) ^ 2 + (y - hy) ^ 2)
			if d <= T.FLIGHT_HERE and (not bestD or d < bestD) then best, bestD = id, d end
		end
	end
	return best
end

-- A flight path of your side you have not learned, as far as the game has told us: it only
-- lists them while a flight map is open, so one never seen there counts as not learned.
function T.flightNew(id)
	local f = NR.flights and NR.flights[id]
	if not f or f.class or (NakisRoadChar and NakisRoadChar.taxi and NakisRoadChar.taxi[id]) then return false end
	local side = (UnitFactionGroup and UnitFactionGroup("player") or ""):sub(1, 1)
	return f[4] == "B" or f[4] == side
end

-- Has the game shown us a flight map of continent `c`? Until then "not learned" is only a guess.
function T.mapSeen(c)
	for id in pairs(NakisRoadChar and NakisRoadChar.taxi or {}) do
		local f = NR.flights[id]
		if c and f and T.world(f[1], f[2], f[3]) == c then return true end
	end
	return false
end

NR.on("TAXIMAP_OPENED", learnTaxi)
-- "New flight path discovered!": the game's own line when you talk to a new flight master
NR.on("UI_INFO_MESSAGE", function(_, text)
	if not (ERR_NEWTAXIPATH and text == ERR_NEWTAXIPATH and NakisRoadChar) then return end
	local here = T.flightHere()
	if not here then return end
	NakisRoadChar.taxi = NakisRoadChar.taxi or {}
	NakisRoadChar.taxi[here] = true
	T.update()
	if G.onChange then G.onChange() end
end)
NR.on("HEARTHSTONE_BOUND", function()
	local pos = T.here()
	if pos then
		NakisRoadChar.bind = { name = GetBindLocation(), pos = pos }
		if G.onChange then G.onChange() end
	end
end)

-- A hearth or a teleport moves you without changing the step, so the plan that said "hearth"
-- would stay, hiding the arrow at the very spot it should lead from.
-- Once the stone or the spell goes on cooldown or the
-- place changes, plan again. Only while such a plan stands, so it costs nothing otherwise.
-- A cooldown event plans
-- again only when the stone or spell the plan leans on stopped being ready; a place change always does.
local pending
local COOLDOWN = { BAG_UPDATE_COOLDOWN = true, SPELL_UPDATE_COOLDOWN = true }
-- A flight is the same:
-- the plan said "fly" with the flight master you left as its leg, and landing
-- changes no step, so the arrow went on pointing back at it. Cross-continent "away" plans lean on
-- where you stand too. Place changes plan again for these; cooldown events only for the stone and spells.
local PLACE_PLANS = { hearth = true, cast = true, fly = true, away = true }
local function again()
	if pending then return end
	pending = true
	C_Timer.After(0.5, function()
		pending = nil
		if G.onChange then G.onChange() end   -- plans again, redraws the card, re-aims the arrow
	end)
end
local function moved(event)
	local p = T.plan
	if pending or not (p and PLACE_PLANS[p.kind]) then return end
	if COOLDOWN[event] and (p.kind == "fly" or p.kind == "away") then return end
	if COOLDOWN[event] and not usedUp(p.kind, p.spell) then return end
	again()
end
for _, e in ipairs({ "BAG_UPDATE_COOLDOWN", "SPELL_UPDATE_COOLDOWN", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS",
	"ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD" }) do
	NR.on(e, function() moved(e) end)
end
T.moved = moved   -- for the tests
-- A ghost has no plan (T.update), and alive again nothing asked for one until the step changed: a flight planned
-- before you died was gone, and the arrow led all the way on foot. Released or alive: look once.
NR.on("PLAYER_ALIVE", again)
NR.on("PLAYER_UNGHOST", again)

G.follow(function() T.update() end, true)
