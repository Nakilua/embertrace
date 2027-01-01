-- Embertrace: a dungeon's own guide, for the dungeons that have one (NR.dungeonGuides,
-- built by route/build_dungeons.py from the game's own data and Forever Dungeon Routes).
--   In the book     the dungeon's (or raid's) page shows its floor map live, what to pick up
--                   and bring ("Before you go": its quests and keys, ticking themselves),
--                   what starts inside, what opens later and how far its chain is, and the
--                   way through, one line per stop, each saying which of your quests it is
--                   for. A stop nobody has walked yet sits a little dimmer, with a small
--                   hollow ring; one players were seen fighting at says so on hover.
--   Inside          the card shows only the next stop and the arrow points across the floor.
-- Worked out when you change zone, a boss falls or a quest moves; never per frame. Outside a
-- guided dungeon none of this runs.

local _, NR = ...
if NR.twin then return end
local G = NR.guide
local D = {}
NR.dungeon = D

local function guides() return NR.dungeonGuides or {} end

-- The book's dungeon list keys by the journal's ids, the guides by the game's instance ids;
-- the two meet on the id where they agree (Forever's own dungeons) or on the name.
local function plain(name) return (name or ""):lower():gsub("^the ", ""):gsub("[^%a]", "") end
local byName, byJournal
function D.guide(id, name)
	if not byJournal then
		byJournal, byName = {}, {}
		for _, v in pairs(guides()) do
			if v.journal then byJournal[v.journal] = v end
			byName[plain(v.name)] = v
		end
	end
	return (id and (byJournal[id] or guides()[id])) or (name and byName[plain(name)]) or nil
end

-- A dungeon in wings (Scarlet Monastery, Dire Maul, Blackrock Spire): the wing a floor is in, or nil.
local function wingOf(g, floor)
	if not g.wings then return g end
	for _, w in ipairs(g.wings) do
		for _, f in ipairs(w.floors or {}) do if f == floor then return w end end
	end
end
-- The wing you are in: by your floor; where the game gives none, the last one it named on this run, else the one
-- you set out for, else the first.
local function wingNow(g, r)
	if not g.wings then return g end
	local w = wingOf(g, C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player"))
	if w then
		if r then r.wing = w.key end
		return w
	end
	for _, o in ipairs(g.wings) do if r and r.wing == o.key then return o end end
	return D.focusOf(g) or g.wings[1]
end

-- Optional: a boss you may skip, a rare that may not be up, one who only comes when a quest of yours calls him (`only`).
local function optional(st) return st.optional or st.kind == "optional" or st.kind == "rare" or st.only ~= nil end
D.optional = optional
-- A fight, not a place to go or somebody to speak with.
local function fights(st) return st.kind ~= "quest" and st.kind ~= "talk" and (st.enc or st.kind == "boss" or optional(st)) and true or false end
D.fights = fights

-- ---------------------------------------------------------------- the journal's portraits
local portraits = {}
function D.portrait(enc)
	if not enc then return nil end
	if portraits[enc] == nil then
		local file = false
		if EJ_GetCreatureInfo then
			local ok, _, _, _, _, icon = pcall(EJ_GetCreatureInfo, 1, enc)
			if ok and icon and icon ~= 0 and icon ~= "" then file = icon end
		end
		portraits[enc] = file
	end
	return portraits[enc] or nil
end

-- ---------------------------------------------------------------- what its quests pay
-- forever-db's reward for a dungeon quest (Data/DungeonXP.lua, one string), or nil.
function D.xp(q)
	local all = NR.dungeonXP
	if not (all and q) then return nil end
	local _, _, x = all:find("," .. q .. ":(%d+),", 1)
	return tonumber(x)
end
local big = NR.big          -- "14,200" (Core.lua)
D.big = big
-- A quest done far above its level pays less: the game's cut at 6 to 10 levels over it.
function D.questShare(me, ql) return math.max(1, math.min(10, 10 - 2 * (me - (ql or me) - 5))) / 10 end
-- What you skipped, by quest ("h" before it: its hand-in), for as long as you like.
local function skipped()
	NakisRoadChar = NakisRoadChar or {}
	NakisRoadChar.dungeonSkip = NakisRoadChar.dungeonSkip or {}
	return NakisRoadChar.dungeonSkip
end
-- What the quests you can do here now pay you at your level, together: "about 14,200 XP", or nil. (The rows below it
-- said 230 and 320 while this line promised 10,100: Dec 31.)
function D.counts(o) return o.log or not (o.e and o.e.rep) end      -- (a trade you can repeat is no quest to get ready for)
function D.worth(d, aside)      -- (aside: quests left out of the trip, by id; those it leaves out now, when you don't say)
	local sum, level = 0, UnitLevel and UnitLevel("player") or 1
	if not D.earning() then return nil end      -- (no XP at the top)
	local g = d and D.guide(d.id, d.name)
	aside = aside or g and D.aside(g)
	local wing = g and D.focusOf(g)
	for _, o in ipairs(d and d.open or {}) do
		local e = o.e
		if e and D.counts(o) and (not wing or D.ofWing(wing, e)) and not (aside and not o.log and (aside[e.q] or skipped()[e.q])) then sum = sum + (D.xp(e.q) or 0) * D.questShare(level, (e.lv or 0) > 0 and e.lv or level) end
	end
	if sum <= 0 then return nil end
	sum = sum >= 1000 and math.floor(sum / 100 + 0.5) * 100 or sum
	return ("About %s XP"):format(big(sum))
end

-- ---------------------------------------------------------------- where you are
local here, hereId      -- the guide you are inside, and its key
function D.find()
	here, hereId = nil, nil
	if not IsInInstance then return nil end
	local inside, kind = IsInInstance()
	if not inside or (kind ~= "party" and kind ~= "raid") then return nil end
	local instanceID = GetInstanceInfo and select(8, GetInstanceInfo())
	local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	for id, g in pairs(guides()) do
		local hit = id == instanceID or (g.instance and g.instance == instanceID)
		if not hit and map then
			for _, f in ipairs(g.floors or {}) do if f == map then hit = true break end end
			for _, w in ipairs(g.wings or {}) do
				for _, f in ipairs(w.floors or {}) do if f == map then hit = true break end end
			end
		end
		if hit then here, hereId = g, id return g, id end
	end
	return nil
end
function D.here() return here, hereId end

-- ---------------------------------------------------------------- this run
-- Which bosses fell on this run. Kept per character, so a /reload or a disconnect keeps
-- your place; walking back in after half an hour away starts a fresh run.
D.FRESH = 30 * 60
local function itemName(id)
	local n = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
	if not n and GetItemInfo then n = GetItemInfo(id) end
	return n or "a key"
end
local function count(id)
	local f = (C_Item and C_Item.GetItemCount) or GetItemCount
	return f and f(id) or 0
end
-- The run before this one is kept as well: a look into another dungeon does not lose where you were in the first.
local function runOf(gid)
	local r, b = NakisRoadChar and NakisRoadChar.dungeonRun, NakisRoadChar and NakisRoadChar.dungeonRunBefore
	return r and r.id == gid and r or b and b.id == gid and b or nil
end
-- What is known of a dungeon's trip while its tab is open (D.steps): NakisRoadChar.dungeonTrip[guide].
local function tripOf(gid) return gid and NakisRoadChar and NakisRoadChar.dungeonTrip and NakisRoadChar.dungeonTrip[gid] or nil end
local function beginTrip(gid)
	if not (gid and NakisRoadChar) then return nil end
	local all = NakisRoadChar.dungeonTrip or {}
	NakisRoadChar.dungeonTrip = all
	all[gid] = all[gid] or { k = {} }
	return all[gid]
end
-- Too long ago to go on with, or called off (left = 0)?
local function gone(r) return r.left ~= nil and (r.left == 0 or (time and time() or 0) - r.left > D.FRESH) end
local function callOff(r) r.gaveUp, r.left = r.left or (time and time() or 0), 0 end      -- (gaveUp: when you had left it)
local function run()
	NakisRoadChar = NakisRoadChar or {}
	local c, r = NakisRoadChar, NakisRoadChar.dungeonRun
	local now = time and time() or 0
	if r and r.id ~= hereId then
		local b = c.dungeonRunBefore
		r.left = r.left or now
		c.dungeonRun = b and b.id == hereId and b or nil
		c.dungeonRunBefore = next(r.killed) and r or not c.dungeonRun and b or nil
		r = c.dungeonRun
	end
	-- called off, and back in after all while the same bosses still lie there: it goes on
	if r and r.gaveUp then r.left, r.gaveUp = now - r.gaveUp <= D.FRESH and r.gaveUp or 0, nil end
	if not r or gone(r) then
		if r then      -- the same dungeon again, another run: its steps count from the start
			D.noteWings(here, r)
			D.newTrip(hereId, true)
		end
		r = { id = hereId, killed = {}, gain = 0, lv0 = UnitLevel and UnitLevel("player") or 1, t0 = now }
		NakisRoadChar.dungeonRun = r
		D.wentIn(hereId, r)
	elseif r.left and not (D.fell and D.fell[2] == hereId) then D.wentIn(hereId, r) end      -- (not after a /reload in there, nor as a ghost walking back in: you never left)
	r.left, r.last = nil, now
	return r
end
-- The run you were on is over although you never walked out of it: you logged out inside and came back outside, or
-- the dungeon was reset. The next time in starts from the first boss.
local function closeRun(at)
	local r = NakisRoadChar and NakisRoadChar.dungeonRun
	if r and not here and (not r.left or at < r.left) then r.left, r.timed = at, true end
end

local function isDone(q)
	local QL = C_QuestLog
	return QL and QL.IsComplete and QL.IsComplete(q) or false
end
local function among(list, v)
	for _, x in ipairs(list or {}) do if x == v then return true end end
	return false
end
-- The same for a quest whose record `e` we have: one that only sends you to somebody has no goals at all, and the game
-- need not call it done (The Missing Kor'kron: the card went on to the prison without him).
local function isReady(q, e)
	if isDone(q) then return true end
	if not e or e.st or e.inn or e.many or e.out or e.porch or not NR.side.has(q) then return false end
	local QL = C_QuestLog
	local goals = QL and QL.GetQuestObjectives and QL.GetQuestObjectives(q)
	return type(goals) == "table" and #goals == 0
end
local function questsDone(list)
	if not list or #list == 0 then return false end
	for _, q in ipairs(list) do if not (G.handedIn(q) or isDone(q)) then return false end end
	return true
end

-- Is this stop behind you on this run? (`met`: one the game counts as no boss fight, or somebody to speak with.)
function D.passed(st, r)
	if st.enc and r.killed[st.enc] then return true end
	if st.kind == "quest" then return questsDone(st.quests) end
	return r.met ~= nil and r.met[st.id] or false
end

-- A dungeon with a second way in (Stratholme's side door, `side` in its guide): it needs a key, so the arrow keeps
-- the entrance until you have it and pick the side door on the dungeon's page. Kept per character by the guide's
-- id until its tab closes: NakisRoadChar.dungeonSide.
local function keyOfGuide(g)
	for id, v in pairs(guides()) do if v == g then return id end end
end
function D.hasKey(g) return g ~= nil and g.side ~= nil and count(g.side.key) > 0 end
-- The side door, when that is the way you go in.
function D.sideDoor(g)
	local want = g and g.side and NakisRoadChar and NakisRoadChar.dungeonSide
	return want and want == keyOfGuide(g) and D.hasKey(g) and g.side or nil
end
function D.useDoor(d, g, side)
	NakisRoadChar.dungeonSide = side and keyOfGuide(g) or nil
	local t = NR.tabs and NR.tabs.dungeon and NR.tabs.dungeon()
	if t and t.g == g then D.setOff(t) else NR.side.toDoor(d) end
	if NR.window and NR.window.draw then NR.window.draw() end
	if NR.book and NR.book.isOpen and NR.book.isOpen("dungeons") then NR.book.redraw() end
end
-- The key left your bags (sold, or in the bank) or came back while the arrow is on one of the two doors: it goes to
-- the one the page names.
NR.on("BAG_UPDATE_DELAYED", function()
	local S, id = NR.side, NakisRoadChar and NakisRoadChar.dungeonSide
	local g = id and S and S.door and guides()[id]
	local trip = NR.arrow and NR.arrow.trip
	if not g or g.name ~= S.door or not trip or trip.name ~= S.door or not S.bySide == not D.sideDoor(g) then return end      -- (a pin you clicked since keeps the arrow)
	S.toDoor(D.entryOf(g), true)
	if NR.window and NR.window.draw then NR.window.draw() end
	if NR.book and NR.book.isOpen and NR.book.isOpen("dungeons") then NR.book.redraw() end
end)
-- Which wing you walked into, where the game names no floor: the one you set out for, else the one whose door you last
-- stood nearest to outside.
local function intoWing(g, r)
	if not g.wings then return end
	-- (still in the middle of one: you come back to it. That one behind you: this is the next)
	for _, o in ipairs((r.wing or next(r.killed)) and g.wings or {}) do if o.key == r.wing and not D.wingOver(g, o, r) then return end end
	if not r.wing and next(r.killed) then return end
	local w, best = D.focusOf(g), nil
	local onto = not w and D.nextWing(g, r) or nil
	for _, o in ipairs(not w and NR.doors and NR.doors.lastOn and g.wings or {}) do
		local x, y = nil, nil
		if o.door then x, y = NR.doors.lastOn(o.door.map) end
		local off = x and ((x - o.door.x) * 1.5) ^ 2 + (y - o.door.y) ^ 2      -- (a zone's map is half as wide again as it is tall)
		if off and (not best or off < best or off == best and o == onto) then w, best = o, off end
	end
	w = w or r.wing and onto
	r.wing, r.asked = w and w.key or r.wing, nil
end
-- Walking in: which door was it? The nearer one to where you last stood outside (a friend's key opens it too);
-- not known, the one the arrow led to. Once a boss is down it stays.
local function cameBy(g, r)
	if not g.side or next(r.killed) then return end
	local s, m = g.side, g.door
	local x, y = nil, nil
	if NR.doors and NR.doors.lastOn then x, y = NR.doors.lastOn(s.map) end
	if x and m and m.map == s.map then
		local function off(o) return ((x - o.x) * 1.5) ^ 2 + (y - o.y) ^ 2 end      -- (a zone's map is half as wide again as it is tall)
		r.side = off(s) < off(m) or nil
		NakisRoadChar.dungeonSide = r.side and hereId or nil
	elseif r.side == nil then r.side = D.sideDoor(g) and true or nil end
end

-- The stops of a guide (or a wing) in the order you walk them. In by the side door it is that door's half; the
-- other half comes after it once a boss there is down, or while a quest in your log needs one.
local ways = setmetatable({}, { __mode = "k" })
-- (a stop that is the other side's alone is none of yours: the Lost Dwarves are the Alliance's friends and fight the Horde.
-- `trade` = { skill line, from this skill, until your limit is this }: your craft's teacher, for those who need her: Annora)
local ours = setmetatable({}, { __mode = "k" })
local function schooled(st, r)
	if r and r.met and r.met[st.id] then return true end      -- (you saw her on this run: she keeps her place in the count)
	local p = NR.prof and NR.prof.professions and NR.prof.professions()[st.trade[1]]
	return p ~= nil and not p.planned and (p.rank or 0) >= st.trade[2] and (p.max or 0) < st.trade[3]
end
local function stopsFor(g, r)
	local list = ours[g]
	if list == nil then
		list = { trade = false }
		local side = (UnitFactionGroup and UnitFactionGroup("player") or ""):sub(1, 1)
		local all = true
		for _, st in ipairs(g.stops or {}) do if st.side and st.side ~= side or st.trade then all = false break end end
		for _, st in ipairs(not all and g.stops or {}) do
			if st.trade then list.trade, list.with = st, #list + 1 elseif not st.side or st.side == side then list[#list + 1] = st end
		end
		if all then list = false end
		if side ~= "" then ours[g] = list end
	end
	if not list then return g.stops or {} end
	local now = list.trade and GetTime and GetTime() or 0      -- (asked for many times in one frame)
	if list.trade and (list.at ~= now or r) then list.at, list.on = now, schooled(list.trade, r) end
	if list.trade and list.on then
		if not list.taught then
			list.taught = {}
			for i, st in ipairs(list) do if i == list.with then list.taught[i] = list.trade end list.taught[#list.taught + 1] = st end
			if list.with > #list then list.taught[#list.taught + 1] = list.trade end
		end
		return list.taught
	end
	return list
end
function D.way(g, r)
	local stops = stopsFor(g, r)
	if not g.side then return stops end
	local by
	if r then by = r.side else by = D.sideDoor(g) end
	if not by then return stops end
	local w = ways[g]
	if not w then
		w = { half = {}, all = {}, other = {} }
		for _, st in ipairs(stops) do
			local mine = st.floor == g.side.floor
			local spot = mine and g.side.at and g.side.at[st.id]      -- (who runs ahead of a group that comes in here: Magistrate Barthilas)
			if spot then st = setmetatable({ x = spot[1], y = spot[2] }, { __index = st }) end
			w[mine and "half" or "other"][#w[mine and "half" or "other"] + 1] = st
		end
		if g.side.order then      -- (that door's own way through)
			local at = {}
			for i, id in ipairs(g.side.order) do at[id] = i end
			table.sort(w.half, function(x, y) return (at[x.id] or 99) < (at[y.id] or 99) end)
		end
		for _, list in ipairs({ w.half, w.other }) do for _, st in ipairs(list) do w.all[#w.all + 1] = st end end
		for _, st in ipairs(w.other) do if st.id then w.other[st.id] = true end end
		ways[g] = w
	end
	for _, st in ipairs(w.other) do if r and st.enc and r.killed[st.enc] then return w.all end end
	local d = NR.sideData and NR.sideData.dungeon and g.journal and NR.sideData.dungeon[g.journal]
	for _, e in ipairs(d and NR.side and d.quests or {}) do
		for _, id in ipairs(e.st or {}) do if w.other[id] and NR.side.has(e.q) then return w.all end end
	end
	return w.half
end

-- One goal of a quest is met already, by the quest's own line ("Bazzalan slain: 1/1").
local function goalMet(q, name)
	local QL = C_QuestLog
	for _, o in ipairs(name and QL and QL.GetQuestObjectives and QL.GetQuestObjectives(q) or {}) do
		local text = o.text
		if o.finished and type(text) == "string" and not (issecretvalue and issecretvalue(text)) and text:find(name, 1, true) then return true end
	end
	return false
end
-- The quests of a dungeon's list, by its guide.
local function questsOf(g)
	local d = NR.sideData and NR.sideData.dungeon and g.journal and NR.sideData.dungeon[g.journal]
	return d and NR.side and d.quests or {}
end
-- The quests in your log that still ask for this stop: their names, or nil. (A quest that is done asks for nothing.)
function D.wants(g, st)
	local out
	for _, e in ipairs(st.id and questsOf(g) or {}) do
		if e.st and among(e.st, st.id) and NR.side.has(e.q) and not isDone(e.q) and not goalMet(e.q, st.name) then
			out = out or {}
			out[#out + 1] = e.name
		end
	end
	return out
end
-- Does the card stop here? At a boss, one you may skip as well, and at somebody to speak with. A rare may not be
-- up, and no one tells an addon that a mob is dead that the game counts as no boss fight: the card would stand
-- there for good. Those it leads to only while a quest of yours asks for them, or begins there.
local function leads(g, st)
	if st.only then
		for _, q in ipairs(st.only) do if NR.side.has(q) and not isDone(q) then return true end end      -- (done: nobody else ticks Baron Aquanis)
		return false
	end
	if st.kind == "quest" or st.kind == "talk" and not st.optional or st.enc and st.kind ~= "rare" then return true end
	return D.wants(g, st) ~= nil or st.kind == "talk" and D.handsAt(g, st)[1] ~= nil or NR.opt("dungeonPickups") and D.startsAt(g, st)[1] ~= nil or false
end
D.leads = leads

-- Where you are on the way through: the first and the last stop behind you.
local function span(stops, r)
	local first, last = 0, 0
	for i, st in ipairs(stops) do
		if D.passed(st, r) then
			if first == 0 then first = i end
			last = i
		end
	end
	return first, last
end
-- A boss your group walked past, and he still stands: one before him and one after him fell to you. (Those before
-- your first kill may have been dead when you joined, and a few deaths the game does not report: `mute`.)
local function standing(st, i, first, last, r)
	return i > first and i < last and st.enc and not st.mute and not optional(st) and not D.passed(st, r) and not among(r.aside, st.id)
end
local stopsOf          -- (below, with the page)
-- The next stop, by its place in the guide: the first after the last one behind you. With nothing left ahead, one
-- you walked past that a quest of yours still asks for, or the one or two your group left standing (true as the
-- third answer: it is behind you). One that shows himself only once others are down sends you to them first.
D.LEFT = 2
function D.nextStop(w, r, g)
	g = g or w
	local stops = D.way(w, r)
	local first, last = span(stops, r)
	for i = last + 1, #stops do
		local st = stops[i]
		if not D.passed(st, r) and not among(r.aside, st.id) and leads(g, st) then
			for k = 1, st.after and last or 0 do
				if among(st.after, stops[k].id) and standing(stops[k], k, first, last, r) then return k, stops[k], true end
			end
			return i, st
		end
	end
	for i = 1, last do
		local st = stops[i]
		if not D.passed(st, r) and not among(r.aside, st.id) and D.wants(g, st) then return i, st, true end
	end
	local n, at = 0, nil
	for i, st in ipairs(stops) do if standing(st, i, first, last, r) then n, at = n + 1, at or i end end
	if at and n <= D.LEFT then return at, stops[at], true end
	return nil
end

-- Does somebody further on come only when this one is dead (Ramstein, behind the three ziggurats)?
function D.bars(w, r, st)
	for _, s in ipairs(D.way(w, r)) do if among(s.after, st.id) and not D.passed(s, r) then return true end end
	return false
end

-- The stops the card still leads to, the one it is on first, and how many are behind you.
function D.ahead(w, r, g)
	g = g or w
	local stops = D.way(w, r)
	local out, back, gone = {}, {}, 0
	if not r then
		for _, st in ipairs(stops) do if leads(g, st) then out[#out + 1] = st end end
		return out, 0
	end
	local _, last = span(stops, r)
	local _, cur = D.nextStop(w, r, g)
	out[1] = cur
	for i, st in ipairs(stops) do
		if st == cur then      -- (first on the list already)
		elseif D.passed(st, r) then gone = gone + 1
		elseif leads(g, st) then
			if among(r.aside, st.id) then gone = gone + 1
			elseif i > last then out[#out + 1] = st
			elseif D.wants(g, st) then back[#back + 1] = st
			else gone = gone + 1 end
		end
	end
	for _, st in ipairs(back) do out[#out + 1] = st end
	return out, gone
end

-- How many it is made for, in words (the game's own table of group sizes): nobody said so anywhere.
D.SIZE = { [229] = "5 to 10", [3039] = "up to 10", [3052] = "10", [2981] = "20", [309] = "20", [509] = "20", [249] = "40", [409] = "40", [469] = "40", [531] = "40", [533] = "40" }
function D.size(g) return (D.SIZE[keyOfGuide(g) or 0] or "5") .. " players" end

-- Is the run done: a boss down, and after it on the way through (of its wing, where there are several) nothing but
-- what you may skip?
local function wingOver(g, w, r)
	local stops = D.way(w, r)
	local _, last = span(stops, r)
	if last == 0 or not stops[last].enc then return false end
	for i = last + 1, #stops do
		local st = stops[i]
		if not among(r.aside, st.id) and (st.enc and not optional(st) or D.wants(g, st)) then return false end      -- (skipped, for your group leaves it alone: you are not going back for it)
	end
	return true
end
D.wingOver = wingOver
function D.runOver(g, r)
	for _, w in ipairs(g.wings or { g }) do
		if (not g.wings or not r.wing or r.wing == w.key) and wingOver(g, w, r) then return true end
	end
	return false
end

-- ---------------------------------------------------------------- a trip for several wings
-- ("All of them" ended after the first wing, and the wing you chose was forgotten as you walked in)
-- The wings behind you are kept with the trip, so the next run in there still knows them.
function D.noteWings(g, r)
	local trip = g and g.wings and tripOf(keyOfGuide(g))
	for _, w in ipairs(trip and g.wings or {}) do
		if wingOver(g, w, r) then trip.wings = trip.wings or {} trip.wings[w.key] = r.t0 or 1 end
	end
end
local function wingAsked(g, w)      -- a quest in your log needs one of its stops
	for _, st in ipairs(w.stops or {}) do if D.wants(g, st) then return true end end
	return false
end
-- The next wing that is not behind you (one still too high for you waits, unless a quest of yours needs it), or nil.
function D.nextWing(g, r)
	local trip, level = tripOf(keyOfGuide(g)), UnitLevel and UnitLevel("player") or 1
	for _, w in ipairs(g.wings or {}) do
		if not (trip and trip.wings and trip.wings[w.key]) and not (r and wingOver(g, w, r)) and ((w.lo or 0) <= level or wingAsked(g, w)) then return w end
	end
end
-- The tab a guide has on the card, or nil.
local function tabOf(g)
	local T = NR.tabs
	local at = T and T.find and T.find("dungeon", keyOfGuide(g))
	return at and T.list()[at] or nil
end
-- The wing a trip is for: the one you chose; on a tab that opened by itself as you walked in (or with none), the one
-- you are or were in; nil: all of them.
function D.wingFor(g, r, chosen)
	if not g.wings then return nil end
	local w = chosen or D.focusOf(g)
	if w then return w end
	local tab = tabOf(g)
	if tab and not tab.auto and not tab.owed then return nil end
	if here == g then return wingNow(g, r) end
	for _, o in ipairs(tab and r and g.wings or {}) do if o.key == r.wing then return o end end
end
-- The wing you go back into, or nil: you died in there, or came out with more of it to come. Its own door then, whichever
-- wing you had set out for (dead in Dire Maul North, and the arrow ran to the East door half a zone away). One
-- you picked on the page since then wins.
function D.midWing(g, r)
	if not (g.wings and r and r.wing) or here == g or r.asked and r.asked ~= r.wing then return nil end
	if not (D.fell and D.fell[1] == g) and D.stand(keyOfGuide(g)) ~= "half" then return nil end
	for _, o in ipairs(g.wings) do if o.key == r.wing then return not wingOver(g, o, r) and o or nil end end
end
-- The wing whose door is the way in now (Side.lua S.entrance), or nil.
function D.doorWing(g)
	if not g.wings then return nil end
	local r = runOf(keyOfGuide(g))
	return D.midWing(g, r) or D.wingFor(g, r) or D.nextWing(g, r)
end
-- Is all of it behind you: the run, or every wing the trip was for?
function D.tripOver(g, r)
	if not g.wings then return D.runOver(g, r) end
	local w = D.wingFor(g, r)
	if w then return wingOver(g, w, r) end
	return D.runOver(g, r) and D.nextWing(g, r) == nil
end
-- Where a run stands that you are out of: "over"; "late", you left too long ago to go on with it; "half", something in
-- there is behind you and more is to come; nil, nothing happened in there. In the middle of a run the way back in is
-- the step, whatever is ready to hand in (out to sell, and the card was off to Stormwind with five bosses up).
function D.stand(gid)
	local g, r = guides()[gid], runOf(gid)
	if not (g and r) or here == g then return nil end
	if D.tripOver(g, r) then return "over" end
	if gone(r) then return "late" end
	if next(r.killed) or r.met and next(r.met) or r.gave or r.won and next(r.won) then return "half" end
end

-- The quests in your log whose work is at this stop: their names (first in the page's order).
function D.questsFor(g, st)
	local out = {}
	for _, e in ipairs(st and st.id and questsOf(g) or {}) do
		if e.st and among(e.st, st.id) and NR.side.has(e.q) then out[#out + 1] = e.name end
	end
	return out
end

-- A quest in your log whose work is at this stop: its name, or nil.
function D.questFor(g, st)
	return D.questsFor(g, st)[1]
end

-- The quests you can pick up at this stop (a giver inside, or what a boss drops that starts one):
-- their names. Quests already in your log or handed in are left out.
function D.startsAt(g, st)
	local S, out = NR.side, {}
	local class, race, side, level
	for _, e in ipairs(st and st.id and questsOf(g) or {}) do
		if e.srcSt and among(e.srcSt, st.id) then
			if not side then
				class, race = select(3, UnitClass("player")), select(3, UnitRace("player"))
				side = (UnitFactionGroup and UnitFactionGroup("player") or ""):sub(1, 1)
				level = UnitLevel and UnitLevel("player") or 1
			end
			if S.state(e, class, race, side, level) == "open" then out[#out + 1] = e.name end
		end
	end
	return out
end

-- Does the one at this stop drop what starts a quest (Tunk's mould), rather than give it?
function D.dropsAt(g, st)
	for _, e in ipairs(st.name and questsOf(g) or {}) do if e.src == "drop" and e.drops == st.name and among(e.srcSt, st.id) then return true end end
	return false
end
-- The quests in your log that are done and that this person takes, in here: their names.
function D.handsAt(g, st)
	local out = {}
	for _, e in ipairs(st.kind == "talk" and st.name and questsOf(g) or {}) do
		if e.toIn and e.to and plain(e.to) == plain(st.name) and NR.side.has(e.q) and isDone(e.q) then out[#out + 1] = e.name end
	end
	return out
end
-- What a friend would say at this stop (a gong to ring, who must live): short words kept beside the stops, or nil.
function D.sayAt(g, w, st)
	return D.sided(st and st.id and (w and w.say and w.say[st.id] or g.say and g.say[st.id]) or nil)
end

-- What a friend tells you at the door of a dungeon or a wing, for your side.
function D.tips(of)
	local out = {}
	for _, t in ipairs(of.tips or {}) do out[#out + 1] = D.sided(t) end
	return out
end

-- Your quests whose work is in here but at no boss (mobs, items, places off the main way): their
-- names, so the card can say there is more to do in here than the bosses.
function D.roamers(g, open)      -- (open: those not finished yet)
	local d = NR.sideData and NR.sideData.dungeon and g.journal and NR.sideData.dungeon[g.journal]
	local out = {}
	if not (d and NR.side) then return out end
	for _, e in ipairs(d.quests) do
		if e.inn and not (e.st and #e.st > 0) and NR.side.has(e.q) and not (open and isReady(e.q, e)) then out[#out + 1] = e.name end
	end
	return out
end

-- The entry of NR.side.allDungeons() that is this guide's, or nil.
function D.entryOf(g)
	if not (NR.side and NR.side.allDungeons) then return nil end
	for _, d in ipairs(NR.side.allDungeons()) do
		if D.guide(d.id, d.name) == g then return d end
	end
end

-- One count of a dungeon's quests, for the list, its page and the card alike (they said 6, 4 and 12: Dec 31):
-- to pick up before you go in, in your log, and the ones that start inside.
function D.tally(d, aside)
	local pick, have, within = 0, 0, 0
	local g = d and D.guide(d.id, d.name)
	local wing = g and D.focusOf(g)
	for _, o in ipairs(d and d.open or {}) do
		local e = o.e
		if wing and e and not D.ofWing(wing, e) then
			-- another wing's
		elseif o.log or e and e.q and NR.side.has(e.q) then have = have + 1
		elseif e and e.src and not e.srcIn then within = within + 1
		elseif aside and e and (aside[e.q] or not e.at or skipped()[e.q]) then      -- (the card waits for what this trip can bring: not for one you skipped, that is
		                                                         -- "also possible", starts in another dungeon or has no known giver)
		elseif D.counts(o) and not (e and e.unsure and not e.giver) then pick = pick + 1 end      -- (one nobody knows the giver of is not waited for)
	end
	return pick, have, within
end

-- Quest readiness summary for a dungeon guide `g` (defaults to `here`):
-- "3/5 quests ready  ·  About 14,200 XP", or "3/5 quests ready" if worth is nil, or nil if none.
function D.readySummary(g)
	g = g or here
	if not g then return nil end
	local d = D.entryOf(g)
	local aside = D.aside(g)
	local pick, have, within = D.tally(d, aside)
	local total = pick + have
	if total + within == 0 then return nil end
	for _, o in ipairs(d and d.open or {}) do      -- (its work is out here and still to do: that is not ready)
		local e = o.e
		if o.log and e.out and not (e.st or e.inn or e.porch) and not isDone(e.q) then have = math.max(0, have - 1) end
	end
	local summary = total > 0 and ("%d/%d %s ready"):format(have, total, total == 1 and "quest" or "quests") or within == 1 and "1 quest starts inside" or ("%d quests start inside"):format(within)
	local worth = D.worth(d, aside)
	if worth then return summary .. "  ·  " .. worth end
	return summary
end

-- One-click entrance quest sharing for a dungeon guide `g` (defaults to `here`).
function D.shareQuests(g)
	local inGroup = (IsInGroup and IsInGroup()) or (IsInRaid and IsInRaid())
	if not inGroup then
		if NR.say then NR.say("Not in a group.") end
		return 0
	end
	g = g or here
	if not g then
		if NR.say then NR.say("No shareable dungeon quests in your log.") end
		return 0
	end
	local qids, seen = {}, {}
	local function addQ(q)
		if q and not seen[q] then
			seen[q] = true
			qids[#qids + 1] = q
		end
	end
	local d = D.entryOf(g)
	for _, o in ipairs(d and d.open or {}) do
		if o.e and o.e.q then addQ(o.e.q) end
	end
	local sd = NR.sideData and NR.sideData.dungeon and g.journal and NR.sideData.dungeon[g.journal]
	for _, e in ipairs(sd and sd.quests or {}) do
		if e.q then addQ(e.q) end
	end
	for _, q in ipairs(g.quests or {}) do
		addQ(q)
	end
	local QL = C_QuestLog
	local shared = 0
	for _, q in ipairs(qids) do
		local idx = QL and QL.GetLogIndexForQuestID and QL.GetLogIndexForQuestID(q)
		local onQuest = (QL and QL.IsOnQuest and QL.IsOnQuest(q)) or (idx ~= nil)
		if onQuest then
			local pushable = true
			if QL and QL.IsPushableQuest then
				local ok, res = pcall(QL.IsPushableQuest, q)
				pushable = ok and res and true or false
			end
			if pushable and QuestLogPushQuest then
				if idx and SelectQuestLogEntry then
					pcall(SelectQuestLogEntry, idx)
				elseif QL and QL.SetSelectedQuest then
					pcall(QL.SetSelectedQuest, q)
				end
				if pcall(QuestLogPushQuest) then
					shared = shared + 1
				end
			end
		end
	end
	if NR.say then
		if shared > 0 then
			NR.say(("Shared %d dungeon quest%s with your group."):format(shared, shared == 1 and "" or "s"))
		else
			NR.say("No shareable dungeon quests in your log.")
		end
	end
	return shared
end

-- ---------------------------------------------------------------- a dungeon's route
-- A dungeon's tab is a road of its own, like the zone's,
-- in three legs:
--   Pick up   the quests whose giver stands out in the world, nearest first and ending near the
--             door; a quest that starts a chain you need (its next quest, when you can take it)
--             is a step too; one with no placed giver is named, never dropped.
--   Inside    the bosses in order, each saying which quests it is for and which start there
--             (the stops below, D.cardStop).
--   Hand in   what you carry that is done, nearest taker first; inside takers are named at the
--             last stop.
-- The arrow leads the step you are on; steps tick themselves as quests move (their own events).
-- Every fact comes from questdb through Data/Side.lua; nothing here is a guess.

local function mapPos()
	local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	local pos = map and C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(map, "player")
	local x, y
	if pos then
		x = pos.x or (pos.GetXY and pos:GetXY())
		y = pos.y or (pos.GetXY and select(2, pos:GetXY()))
	end
	if x and y then return map, x * 100, y * 100 end
	return map, 50, 50
end

-- Where a spot is in the world: continent, x, y (yards), or nil when the client cannot say.
local function worldOf(at)
	local T = NR.travel
	if T and T.world and at and at[1] then
		local c, x, y = T.world(at[1], at[2] or 50, at[3] or 50)
		if c then return c, x, y end
	end
end

-- Puts steps (each with .at = { map, x, y }) in the order to do them: what is around you when you set out comes first
-- (you are there already), then the quickest way through all the rest that
-- ends at `last`, the door's { map, x, y }. A crossing costs so much that each side of the sea is seen once.
D.CLOSE, D.AROUND = 150, 1500              -- yards: right beside you; a short ride
-- About how long a leg takes, in seconds: a short one is ridden, a long one mostly flown, and a boat or a zeppelin
-- costs a good quarter of an hour with the wait. (A place on no known land: a zone's ride.)
local SEA, ODD = 840, 180
local function legTime(a, b)
	if not (a.c and b.c) then return a.map == b.map and math.sqrt((a.mx - b.mx) ^ 2 + (a.my - b.my) ^ 2) or ODD end
	if a.c ~= b.c then return SEA end
	local d = math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2)
	return math.min(d / 11, 150 + d / 25)
end
local function placeOf(at)
	local c, x, y = worldOf(at)
	return { map = at[1], mx = at[2] or 50, my = at[3] or 50, c = c, x = x, y = y }
end
-- The shortest way from `from` past all of `nodes` (to `to`, when there is one): the nearest next, then any stretch
-- that is quicker the other way round, or somewhere else, is moved until nothing gets better.
local function shortest(from, nodes, to)
	local n = #nodes
	local way, left = { from }, {}
	for k, p in ipairs(nodes) do left[k] = p end
	while #left > 0 do
		local best, cost = 1, math.huge
		for k, p in ipairs(left) do
			local c = legTime(way[#way], p)
			if c < cost - 0.01 then best, cost = k, c end
		end
		way[#way + 1] = table.remove(left, best)
	end
	way[n + 2] = to
	local function leg(i, j) return way[i] and way[j] and legTime(way[i], way[j]) or 0 end
	for _ = 1, 12 do
		local better = false
		for i = 2, n do for j = i + 1, n + 1 do                         -- turn the stretch i..j round
			if leg(i - 1, j) + leg(i, j + 1) < leg(i - 1, i) + leg(j, j + 1) - 1 then
				local a, b = i, j
				while a < b do way[a], way[b] = way[b], way[a] a, b = a + 1, b - 1 end
				better = true
			end
		end end
		for i = 2, n + 1 do for j = 1, n + 1 do                         -- take i out, put it in behind j
			if j ~= i and j ~= i - 1 then
				local gain = leg(i - 1, i) + leg(i, i + 1) - leg(i - 1, i + 1)
				if leg(j, i) + leg(i, j + 1) - leg(j, j + 1) < gain - 1 then
					local p = table.remove(way, i)
					table.insert(way, j < i and j + 1 or j, p)
					better = true
				end
			end
		end end
		if not better then break end
	end
	table.remove(way, 1)
	way[n + 1] = nil
	return way
end
-- The same, with whoever stands together done together: nobody beside you is left for later.
local function together(from, nodes, to)
	local first, heads, with = {}, {}, {}
	local function beside(a, b) return a.c and a.c == b.c and (a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 <= D.CLOSE ^ 2 or not a.c and a.map == b.map and a.mx == b.mx and a.my == b.my end
	for _, p in ipairs(nodes) do
		local head = beside(p, from) and from or nil
		for _, h in ipairs(head and {} or heads) do if beside(p, h) then head = h break end end
		if head == from then first[#first + 1] = p
		elseif head then with[head][#with[head] + 1] = p
		else heads[#heads + 1] = p with[p] = { p } end
	end
	for _, h in ipairs(shortest(from, heads, to)) do for _, p in ipairs(with[h]) do first[#first + 1] = p end end
	return first
end
-- What is around you first, then the quickest way through the rest that ends at `last` (the door).
local function walk(list, last)
	local cm, cx, cy = mapPos()
	local me = placeOf({ cm, cx, cy })
	local near, far, wait = {}, {}, {}
	for _, st in ipairs(list) do
		local p = placeOf(st.at or st.by)
		p.st = st
		local around = p.c and p.c == me.c and (p.map == cm or (p.x - me.x) ^ 2 + (p.y - me.y) ^ 2 <= D.AROUND ^ 2)
		local to = around and near or st.wait and wait or far
		to[#to + 1] = p
	end
	local out = {}
	local function add(way) for _, p in ipairs(way) do out[#out + 1] = p.st me = p end end
	add(together(me, near, #far == 0 and last and placeOf(last) or nil))
	add(together(me, far, last and placeOf(last) or nil))
	add(together(me, wait, last and placeOf(last) or nil))      -- (a story on this trip comes by there later)
	return out
end

D.walk = walk

-- The order holds while the steps are the same ones: a list sorted again from where you stand at every look
-- let the card name one stop while the arrow led to another, and its numbers moved as you rode. One taken
-- off the list leaves the rest as they were; a new one, or the tab opened again, sorts it afresh.
local kept = setmetatable({}, { __mode = "k" })
function D.aside(g) return kept[g] and kept[g].out or {} end
local function steady(g, which, list, last)
	local c = kept[g]
	if not c then c = {} kept[g] = c end
	if which == "plan" then c.list = list end      -- (for D.passing: where they are, without working the route out)
	local was, same = c[which], true
	for _, st in ipairs(list) do if not (was and was[st.kind .. st.q]) then same = false break end end
	if same then
		table.sort(list, function(a, b) return was[a.kind .. a.q] < was[b.kind .. b.q] end)
		return list
	end
	local out, at = walk(list, last), {}
	for k, st in ipairs(out) do at[st.kind .. st.q] = k end
	c[which] = at
	return out
end
function D.orderAgain(g) if kept[g] then kept[g].plan, kept[g].hand = nil, nil end end      -- (the same steps, from where you stand now)
function D.sortAgain(g)
	local c, gid = kept[g], g and keyOfGuide(g)
	if c then c.plan, c.hand, c.known, c.out, c.going = nil, nil, nil, nil, nil end
	local trip, r = tripOf(gid), runOf(gid)
	if not trip then return end
	trip.kept = nil
	-- the last run is behind you and nothing of it is left to hand in: opened again, it is a new trip
	local tab = trip.inn and r and here ~= g and tabOf(g)
	if tab and not tab.toured and not tab.half and D.stand(gid) ~= "half" then
		local s = D.stand(gid)
		if s then trip.k, trip.inn = {}, nil if D.nextWing(g, r) == nil then trip.wings = nil end end
	end
end

-- You ride past the giver of a later pickup (or whoever takes a hand-in) while the card sends you elsewhere: that
-- is the step now, and it stays so until it is taken or you pass another. Looked at with
-- the "While you're here" box (Near.lua's tick); true when it changed something.
local function gapTo(at, c, x, y)
	local tc, tx, ty = worldOf(at)
	return tc and tc == c and math.sqrt((tx - x) ^ 2 + (ty - y) ^ 2) or math.huge
end
D.LOOK = 100      -- yards you move before the trip is looked at again for a quest that came near
local function legKey(s) return s.kind .. (s.q or s.port or s.wing or "") .. (s.back and s.back.q or "") end
function D.passing()
	local T, V = NR.tabs, NR.travel
	local t = not here and D.tripOf and T and T.dungeon and T.dungeon()
	if not (t and t.g == D.tripOf and V and V.where) then return false end
	if UnitOnTaxi and UnitOnTaxi("player") or UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") then return false end
	local k = kept[t.g]
	if t.tab and t.tab.half and D.stand(t.tab.gid) ~= "half" then      -- you did not go back in: that run is over
		D.outside(t.g, t.tab.gid)
		return true
	end
	if t.tab and t.tab.toured then      -- on the way home only the card's own step moves the arrow
		if not (k and k.stray) then return false end
		k.stray = nil
		if D.legKey == legKey(D.route(t).cur) then return false end
		D.setOff(t, true)
		return true
	end
	if not (k and k.list and (k.plan and k.list[1] or k.doorAt)) then return false end
	local map, mx, my = V.where()
	local c, x, y = nil, nil, nil
	if map then c, x, y = V.world(map, mx, my) end
	if not c then return false end
	local trip = NR.arrow.trip
	if D.leg and trip and (trip[1] ~= D.leg[1] or trip[2] ~= D.leg[2] or trip[3] ~= D.leg[3]) then return false end      -- a side trip of your own
	-- a quest near you came into the trip (or left it) and the card is on another step: the arrow goes along
	-- (from Orgrimmar to Undercity, the card said one giver and the arrow the other)
	local own = trip and not D.leg and not (NR.side and NR.side.door)      -- (on the way to the door, or a trip of your own)
	local at = k.doorAt
	if at and at[1] then      -- on the entrance's porch, or off it again
		local porch = at[1] == c and (at[2] - x) ^ 2 + (at[3] - y) ^ 2 < ((k.porch and 3 or 1) * D.PORCH) ^ 2 or nil
		if porch ~= k.porch and not own then
			k.porch = porch
			if D.legKey ~= legKey(D.route(t).cur) then D.setOff(t, true) return true end
		end
	end
	-- (k.stray: the card was drawn since with another step on it. With no giver left on the way it was never looked at,
	-- and the arrow stayed on a quest the card had let go of, or on the door while the card sent you to a giver: Dec 31)
	local l = k.look
	if not own and (k.stray or not (l and l[1] == c and (l[2] - x) ^ 2 + (l[3] - y) ^ 2 < D.LOOK ^ 2)) then
		k.look, k.stray = { c, x, y }, nil
		if D.legKey ~= legKey(D.route(t).cur) then
			D.setOff(t, true)
			return true
		end
	end
	if not (k.list[1] and k.plan) then return false end
	if D.leg and gapTo(D.leg, c, x, y) <= D.CLOSE then return false end      -- where the arrow leads is right here as well: that first
	local best, bd = nil, D.CLOSE
	for _, st in ipairs(k.list) do
		if st.kind ~= "work" or st.who then      -- (somebody to speak with is passed like any other giver)
			local d = gapTo(st.at, c, x, y)
			if d <= bd and k.plan[st.kind .. st.q] then best, bd = st, d end
		end
	end
	if not best then return false end
	local key = best.kind .. best.q
	k.passed = (k.passed or 0) + 1
	k.plan[key] = -k.passed      -- ahead of all the others, and of one passed before it
	D.setOff(t, true)
	return true
end

-- Names a quest a chain step leads to, once each (a quest offered in two places has one name).
local function opens(st, name, e)
	st.opens = st.opens or {}
	if e then st.to = st.to or {} st.to[#st.to + 1] = e end
	for _, n in ipairs(st.opens) do if n == name then return end end
	st.opens[#st.opens + 1] = name
end

-- A wing's stops by id, for telling which of a dungeon's quests belong to which wing.
local function wingHas(w, ids)
	for _, id in ipairs(ids or {}) do
		for _, st in ipairs(w.stops or {}) do if st.id == id then return true end end
	end
	return false
end
-- Is quest `e` one of wing `w`'s? (Its work, or its start, is at one of the wing's stops, or its line names the
-- wing.) Any quest is when there is no wing, and one nobody can place is every wing's: never left out quietly.
local function ofWing(w, e)
	if not w or wingHas(w, e.st) or wingHas(w, e.srcSt) then return true end
	if e.wing then return e.wing:find(w.key, 1, true) ~= nil end
	return not (e.st or e.srcSt)
end
D.ofWing = ofWing

-- The wing a Do it was for (Scarlet Monastery's Graveyard): that dungeon's tab then walks only that
-- wing's pickups, as the offer said. Kept per character by the dungeon's name, until its tab closes.
local function focused()
	NakisRoadChar = NakisRoadChar or {}
	NakisRoadChar.dungeonWing = NakisRoadChar.dungeonWing or {}
	return NakisRoadChar.dungeonWing
end
function D.focusOf(g)
	local key = g and g.wings and g.name and NakisRoadChar and NakisRoadChar.dungeonWing and NakisRoadChar.dungeonWing[g.name]
	if not key then return nil end
	for _, w in ipairs(g.wings) do if w.key == key then return w end end
end

-- Is this earlier quest one you can take at all? (A chain lists one quest per class, or per
-- race; yours is the only one that counts.)
local function mine(p)
	if p.cls then
		local _, _, c = UnitClass("player")
		if not among(p.cls, c) then return false end
	end
	if p.races then
		local _, _, r = UnitRace("player")
		if not among(p.races, r) then return false end
	end
	return true
end

-- An earlier quest is done (or in your log) when it, or its twin handed out in another place, is.
local function chainDid(q, p)
	local S = NR.side
	if S.did(q) then return true end
	for _, x in ipairs(p and p.alt or {}) do if S.did(x) then return true end end
	return false
end
local function chainHas(q, p)
	local S = NR.side
	if S.has(q) then return true end
	for _, x in ipairs(p and p.alt or {}) do if S.has(x) then return true end end
	return false
end

-- The chain that leads to a locked quest, for your side.
local function chainOf(e, side) return (side == "H" and e.chainH) or e.chain end
local function leadOf(e, side) return (side == "H" and e.leadH) or e.lead end

-- An earlier quest's record for your side. A quest both sides take can start at a different giver
-- for each: the record holds the Alliance's, and `H = { }` the Horde's (giver, spot, inside, drop).
local SIDED = { "giver", "at", "zone", "inside", "item", "itemName", "drops" }
local sided = {}
local function preOf(q)
	local p = NR.sideData and NR.sideData.pre and NR.sideData.pre[q]
	if p and p.H and (UnitFactionGroup and UnitFactionGroup("player") or ""):sub(1, 1) == "H" then
		local m = sided[p]
		if not m then
			m = {}
			for k, v in pairs(p) do if k ~= "H" then m[k] = v end end
			for _, k in ipairs(SIDED) do m[k] = nil end
			for k, v in pairs(p.H) do m[k] = v end
			sided[p] = m
		end
		return m
	end
	return p
end

-- The next quest of the chain that leads to a locked quest `e` that you can take now, and its
-- record (name, giver, zone, at): nil when you are mid-way (it is in your log) or cannot yet,
-- or when its giver waits inside a dungeon (no spot to walk to).
local function chainNext(e, side, level)
	local chain = chainOf(e, side)
	if not chain then return nil end
	for _, q in ipairs(chain) do
		local p = preOf(q)
		if not p or mine(p) then
			if not chainDid(q, p) then
				if chainHas(q, p) then return nil, nil, q end
				if p and p.at and (p.min or 1) <= level then return q, p end
				return nil
			end
		end
	end
end

-- Where a chain quest in your log is worked on out in the world, when a road has a kill or collect
-- step for it (Hidden Enemies part one: the Lieutenant's Insignia in Durotar). { map, x, y } or nil.
local workCache = {}
local function workSpot(q)
	if workCache[q] == nil then
		local found = false
		for _, r in pairs(NR.routes or {}) do
			for _, st in ipairs((NR.guide.onGuide(r, q) or ""):find("d", 1, true) and r.steps or {}) do      -- (its list first: a guide without it stays folded)
				if st.q == q and st.k == "do" and st.pos then found = { st.pos[1], st.pos[2], st.pos[3] } break end
			end
			if found then break end
		end
		workCache[q] = found
	end
	return workCache[q] or nil
end

-- The route of the open dungeon tab `t` ({ g, d } from NR.tabs.dungeon()):
--   pick     steps to pick up, in walking order: { kind = "pickup" | "chain", q, name, giver, zone, at, e, opens, crumb }
--   lost     quests whose giver has no known spot (entries)
--   door     { at, zone } the way in, or nil
--   hand     done quests handed in out in the world, nearest taker first: { kind = "handin", q, name, giver, zone, at }
--   handIn   done quests handed in inside (entries)
--   carried  the quests of the dungeon in your log (entries); taken = how many of them started outside
--   mid      chain quests in your log (ids) with their records: { q, p }
--   plan     before the run, hand and pick together in the order you do them, without what waits until after it
--   cur      the step you are on: one of the above, or { kind = "door" | "finished" }
-- Does the run need this step first? A quest to do inside does, and what opens one; not a hand-in with
-- nothing behind it.
local function needed(st) return st.kind ~= "handin" or not st.late and (st.chain or st.follow ~= nil) end

-- About how many minutes the trip takes from here to the door, once it is a real detour (over ten): "pick up 10 of its
-- 12 quests" turned out to be a tour of half an hour, and nobody had said so.
D.TELL = 10
function D.minsBefore(R)
	local door = R.plan and R.door and R.door.at
	if not door or here then return nil end
	local nodes, work = {}, 0
	for _, st in ipairs(R.plan) do
		if st.at then nodes[#nodes + 1] = placeOf(st.at) end
		if st.kind == "work" and not st.who then work = work + 1 end
	end
	local mins = #nodes > 0 and math.floor((D.pathTime(placeOf({ mapPos() }), nodes, placeOf(door)) + work * 180) / 60 + 0.5) or 0
	return mins >= D.TELL and mins or nil
end

-- Is it worth the way? Of the quests you could still get, the ones that cost you more travel than they pay stay off
-- the trip: "also possible" on the page, a click puts one in.
-- What a stop costs is what the whole trip gets shorter without it: the way to the door, the way home with the
-- hand-ins, and the quests out in the world that come before it. What it pays is the XP of the quest and of what it opens, against what questing pays you in that time.
D.WORTH = 0.75                             -- (across the sea; a far quest may pay a bit less than questing: it is a dungeon's, and one of a kind)
D.WORTH_LAND = 0.65                        -- (on this side of it)
D.WORK = 180                               -- what doing one quest out in the world takes, in seconds (the ones before a dungeon's own; whether
                                           -- it has any is in the leveling guides: never read them from the disk for that)
D.LONG = 3                                 -- more quests than this out in the world before a dungeon's own: a story for another day, one click away
local function pays(e, level)
	local lv = (e.lv or 0) > 0 and e.lv or level
	-- (nobody knows it: what such a quest usually pays, and Forever's own dungeons pay twice what the old ones do)
	local xp = D.xp(e.q) or (e.q >= 76000 and 150 or 75) * lv
	return xp * D.questShare(math.min(level, D.maxLevel() - 1), lv)
end
local function pathTime(from, nodes, to)      -- the nearest next: near enough to weigh by, and quick
	local left, sum, at = {}, 0, from
	for k, p in ipairs(nodes) do left[k] = p end
	while #left > 0 do
		local best, cost = 1, math.huge
		for k, p in ipairs(left) do
			local c = legTime(at, p) + (to and p.c and p.c == to.c and at.c ~= to.c and 1e-3 or 0)
			if c < cost then best, cost = k, c end
		end
		sum = sum + cost
		at = table.remove(left, best)
	end
	return sum + (to and legTime(at, to) or 0)
end
D.pathTime = pathTime
local function spots(into, at)                -- one node a town
	if not (at and at[1]) then return end
	local p = placeOf(at)
	for _, o in ipairs(into) do if o.c == p.c and legTime(o, p) < 30 then return end end
	into[#into + 1] = p
end
-- `list`: the steps you could take or leave, each with .pays, .stops and .homes (spots before and after the run);
-- `held`: the ones that are on the trip whatever happens. -> marks what is left out in `out` ({ [q] = minutes it would take }).
local function weigh(list, held, door, level, out)
	local me, to = placeOf({ mapPos() }), door and placeOf(door) or nil
	if not to or not me.c then return end
	level = math.min(level, D.maxLevel() - 1)      -- (at the top the same way and the same quests are worth the same bother)
	local rate = NR.splits and NR.splits.yard and NR.splits.yard(level) / 3600 or 1100 * (level + 6) / 3600
	local function time(gone)
		local before, after = {}, {}
		for _, l in ipairs({ held, list }) do for _, st in ipairs(l) do
			if not (gone and gone[st]) and not out[st.q] then
				for _, at in ipairs(st.stops) do spots(before, at) end
				for _, at in ipairs(st.homes) do spots(after, at) end
			end
		end end
		return pathTime(me, before, to) + pathTime(to, after, nil)
	end
	for _ = 1, #list do
		local all = time()
		local sets = {}
		-- (the door's own shore is no sea of its own: you sail there anyway, and the trip grew by three quests the moment you landed)
		local function set(key, st) sets[key] = sets[key] or { n = 0, pays = 0, work = 0, worth = D.WORTH_LAND, of = {} } local x, c = sets[key], worldOf(st.at) if c ~= me.c and c ~= to.c then x.worth = D.WORTH end x.work = x.work + (st.work or 0) x.n, x.pays, x.of[st] = x.n + 1, x.pays + st.pays + (st.more or 0), true end
		for _, st in ipairs(list) do if not out[st.q] then
			local c = worldOf(st.at)
			set(st.q, st)
			set("m" .. st.at[1], st)
			if c and c ~= me.c and c ~= to.c then set("c" .. c, st) end
			if c and c ~= me.c or c ~= to.c then set("s" .. tostring(c), st) end
		end end
		local worst, ratio, saved = nil, 1, 0
		for _, x in pairs(sets) do
			local less = all - time(x.of) + x.work
			local is = x.pays / (less * rate * x.worth)
			if less > 240 and (is < ratio or is == ratio and worst and x.n > worst.n) then worst, ratio, saved = x, is, less end
		end
		if not worst then return end
		for st in pairs(worst.of) do out[st.q] = math.floor(saved / 60 + 0.5) end
	end
end

-- The other dungeon an earlier quest is done in, by name, or nil: a run of its own, so no step on the way to this one.
local doneIn
local function runFirst(q, g, wing)
	if not doneIn then
		doneIn = {}
		for id, d in pairs(NR.sideData and NR.sideData.dungeon or {}) do
			for _, e in ipairs(d.quests) do if e.st or e.inn then doneIn[e.q] = doneIn[e.q] or {} doneIn[e.q][#doneIn[e.q] + 1] = { g = D.guide(id, d.name), e = e, name = d.name } end end
		end
	end
	for _, x in ipairs(doneIn[q] or {}) do if x.g == g and ofWing(wing, x.e) then return nil end end
	if doneIn[q] then return doneIn[q][1].name, doneIn[q][1].g end
end

-- Has it something to do in the dungeon itself, or somebody in there who gives or takes it?
local function within(x) return x.st or x.inn or x.srcSt or x.toIn or x.src and not x.srcIn or x.porch end
-- The quests of this dungeon that `q`, one with nothing to do in there, leads to: { entry ... }, those of the dungeon
-- itself first, else the next of its story; and how many come after `q` before the nearest of them.
function D.leadsTo(q, d, side)
	local out, nextOnes, far = {}, {}, nil
	for _, x in ipairs(d.later or {}) do
		local chain = not x.rep and chainOf(x, side)
		if chain and among(chain, q) then
			if within(x) then
				local n = 0
				for _, c in ipairs(chain) do
					local p = preOf(c)
					if c ~= q and (not p or mine(p)) and not NR.side.did(c) and not NR.side.has(c) then n = n + 1 end
				end
				if not far or n < far then far, out = n, { x } elseif n == far then out[#out + 1] = x end
			elseif among((side == "H" and x.preH) or x.pre, q) then nextOnes[#nextOnes + 1] = x end
		end
	end
	return out[1] and out or nextOnes, far
end

-- Does a quest of this dungeon's list open another of it for you?
function D.opensMore(e, d, side, inside)      -- (`inside`: only one with something to do in there counts)
	for _, x in ipairs(d.later or {}) do
		if among((side == "H" and x.preH) or x.pre, e.q) and (not inside or x.st or x.inn) then return true end
	end
	return false
end

-- A quest that asks for nothing but a word with somebody ("Speak with Sully."): its own goal says so. (The game may
-- count it as not done until you have spoken.)
local TALK = { "^Speak ", "^Talk ", "^Report ", "^Return to ", "^Listen ", "^Deliver ", "^Find .- in " }
function D.onlyTalk(e)
	if not e.task or e.st or e.inn or e.many or e.more then return false end
	for _, p in ipairs(TALK) do if e.task:find(p) then return true end end
	return false
end

-- One you do right where you got it, for the one who gave it ("Relieve Jaina's guard and eavesdrop.").
function D.doneThere(e)
	return e.task and e.giver and e.giver == e.to and e.zone == e.toZone and not (e.st or e.inn or e.many or e.more) or false
end

D.PORCH = 350      -- yards round the door that count as being there
function D.route(t)
	local S, d, g = NR.side, t.d, t.g
	local gid = keyOfGuide(g)
	local r, trip = runOf(gid), tripOf(gid)
	if not trip and t.tab then trip = beginTrip(gid) end
	local wing = D.wingFor(g, r, t.wing)          -- a Do it for one wing: only its quests are picked up
	local side = (UnitFactionGroup and UnitFactionGroup("player") or ""):sub(1, 1)
	local level = UnitLevel and UnitLevel("player") or 1
	local skip = skipped()
	local R = { d = d, pick = {}, lost = {}, hand = {}, handIn = {}, carried = {}, mid = {}, setAside = {}, also = {}, taken = 0, skipped = 0 }
	local at = S and S.entrance and S.entrance(d, D.midWing(g, r) or wing or D.nextWing(g, r))
	if at and not at.guess then
		local zone = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(at[1])
		R.door = { at = at, zone = zone and zone.name or nil, side = at.side, wing = at.wing, port = at.port }
	end
	-- "Take me to the entrance" (the dungeon's page): straight there, its quests stay on the page
	R.straight = trip and trip.straight or nil
	local steps, byQ, outside, carriedQ = {}, {}, {}, {}
	-- the next quest of this dungeon's list that handing in `q` opens (Hidden Enemies: Thrall's next, then Neeru's)
	local function followOf(q)
		for _, list in ipairs({ d.open or {}, d.later or {} }) do
			for _, o in ipairs(list) do
				local x = o.e or o
				local pre = (side == "H" and x.preH) or x.pre
				if x.q ~= q and x.at and among(pre, q) and ofWing(wing, x) then return x end
			end
		end
	end
	local function step(st)
		if skip[st.q] then R.skipped = R.skipped + 1 R.setAside[#R.setAside + 1] = st return end
		steps[#steps + 1] = st
	end
	local function handIn(st)      -- (skipping one says nothing about its quest: a mark of its own)
		if skip["h" .. st.q] then R.skipped = R.skipped + 1 R.setAside[#R.setAside + 1] = st return end
		outside[#outside + 1] = st
	end
	-- work out in the world, with the place the game or our own data knows for it
	local function spotOf(q)
		local at = workSpot(q) or S.workAt and S.workAt(q)
		if at and at[1] and at[2] and at[3] then return at, S.zoneName(at[1]) end
	end
	local bare = {}      -- (work nobody knows the place of: a step all the same, with no arrow)
	local worked = {}
	local function work(q, name, p, to, opens, at, zone, run)
		if worked[q] then return end
		worked[q] = true
		local st = { kind = "work", q = q, name = name, zone = zone, at = at, p = p, opens = opens or {}, to = to, run = run }
		if at then step(st) return st end
		if skip[q] then R.skipped = R.skipped + 1 R.setAside[#R.setAside + 1] = st return st end
		st.by = p and (p.toAt or p.at)      -- (done before you cross the sea away from who takes it)
		bare[#bare + 1] = st
		return st
	end
	for _, o in ipairs(d.open or {}) do
		local e = o.e
		if not (o.log or ofWing(wing, e)) then
			-- another wing's quest: not on this trip
		elseif o.log then
			R.carried[#R.carried + 1] = e
			carriedQ[e.q] = true
			if not e.src then R.taken = R.taken + 1 end
			local talk = D.onlyTalk(e)
			local over = isReady(e.q, e)
			if over then
				if e.toAt then handIn({ kind = "handin", q = e.q, name = e.name, giver = e.to, zone = e.toZone, at = e.toAt, follow = followOf(e.q) })
				elseif e.toIn then R.handIn[#R.handIn + 1] = e end
			elseif e.toAt and (talk or D.doneThere(e)) and D.opensMore(e, d, side, not talk) and (not R.door or worldOf(e.toAt) == worldOf(R.door.at)) then
				-- "Find Shaw's agent": nothing to do in there, and it opens one that has (Alcaz: Dec 31)
				worked[e.q] = true
				step({ kind = "work", q = e.q, name = e.name, who = talk and e.to or nil, zone = e.toZone, at = e.toAt, p = e, opens = {}, to = (D.leadsTo(e.q, d, side)) })
			elseif e.out and not (e.st or e.inn or e.porch) then
				-- out here, and the story goes on from it: Skeletal Fragments, for the key to Scholomance (the card went to the shut door)
				local to = D.leadsTo(e.q, d, side)
				if to[1] then
					local names = {}
					for k, x in ipairs(to) do names[k] = x.name end
					work(e.q, e.name, e, to, names, spotOf(e.q))
				end
			end
		elseif e.src then
			-- starts inside: waits for you in there
		elseif e.at then
			byQ[e.q] = { kind = "pickup", q = e.q, name = e.name, giver = e.giver or e.drops, zone = e.zone, at = e.at, e = e }
			step(byQ[e.q])
		else
			R.lost[#R.lost + 1] = e
		end
		-- a breadcrumb: the quest that sends you to a giver we cannot place or that waits inside
		if not o.log and (e.src or not e.at) and not e.rep and ofWing(wing, e) then
			for _, q in ipairs(leadOf(e, side) or {}) do
				local p = preOf(q)
				if p and p.at and mine(p) and not S.did(q) and not S.has(q) and (p.min or 1) <= level then
					if byQ[q] then opens(byQ[q], e.name, e)
					else
						byQ[q] = { kind = "chain", q = q, name = p.name, giver = p.giver or p.drops, zone = p.zone, at = p.at, opens = { e.name }, to = { e }, crumb = true, p = p }
						step(byQ[q])
					end
				end
			end
		end
	end
	-- a locked quest whose chain you can start (or carry on) now
	for _, e in ipairs(d.later or {}) do
		if d.why and d.why[e] == "pre" and not e.rep and ofWing(wing, e) then
			local q, p, mid = chainNext(e, side, level)
			if q then
				local st = byQ[q]
				if st then opens(st, e.name, e)
				else
					st = { kind = "chain", q = q, name = p.name, giver = p.giver or p.drops, zone = p.zone, at = p.at, opens = { e.name }, to = { e }, p = p }
					byQ[q] = st
					step(st)
				end
			elseif mid and not byQ[mid] then
				-- a chain quest in your log: done, it is handed in to the next giver
				local p2 = preOf(mid)
				byQ[mid] = { q = mid, p = p2, opens = { e.name }, to = { e }, own = carriedQ[mid] }      -- (own: a quest of this dungeon's list, looked after above)
				R.mid[#R.mid + 1] = byQ[mid]
				if p2 and p2.toAt and isReady(mid, p2) and not carriedQ[mid] then     -- (a quest of this dungeon's own list is handed in above)
					byQ[mid].hand = { kind = "handin", q = mid, name = p2.name, giver = p2.to, zone = p2.toZone, at = p2.toAt, chain = true, mid = byQ[mid] }
					handIn(byQ[mid].hand)
				end
			elseif mid then
				opens(byQ[mid], e.name, e)
			end
		end
	end
	-- a chain quest in your log that is not done: a step of its own (one done in another dungeon is a run of its own, so
	-- only on the way into a raid, or when you asked for it: Onyxia's door was no use without the amulet)
	for _, m in ipairs(R.mid) do
		if m.p and not m.own and not isReady(m.q, m.p) and not worked[m.q] then
			local first, fg = runFirst(m.q, g, wing)
			if not first then m.work = work(m.q, m.p.name, m.p, m.to, m.opens, spotOf(m.q))
			elseif g.raid or NakisRoadChar and NakisRoadChar.dungeonWant and NakisRoadChar.dungeonWant[m.q] then
				local by = fg and (fg.door or fg.wings and fg.wings[1].door)
				m.work = work(m.q, m.p.name, m.p, m.to, m.opens, by and by.x and { by.map, by.x, by.y } or nil, first, first)
			end
		end
	end
	local door = R.door and R.door.at or nil
	local k = kept[g]
	if not k then k = {} kept[g] = k end
	-- at the door already (the mine before the Deadmines, the cave before the Wailing Caverns): what gets done there
	-- goes home after the run, unless it opens something for it (sent to Stormwind from the portal)
	local function off(at)
		local c, x, y = worldOf(at)
		local dc_, dx, dy = worldOf(door)
		return c and c == dc_ and math.sqrt((x - dx) ^ 2 + (y - dy) ^ 2) or math.huge
	end
	local me = not here and { mapPos() } or nil
	if me and door and (D.tripOf ~= g or not k.doorAt or k.doorMap ~= door[1] or k.doorX ~= door[2]) then      -- (on the trip D.passing keeps it, and takes the arrow along)
		k.doorAt, k.doorMap, k.doorX = { worldOf(door) }, door[1], door[2]
		k.porch = off(me) < D.PORCH or nil
	end
	local mc, mx, my = nil, nil, nil
	if me then mc, mx, my = worldOf(me) end
	local function by(at, yards)      -- is it that near to you?
		local c, x, y = worldOf(at)
		return mc and c == mc and (x - mx) ^ 2 + (y - my) ^ 2 <= yards ^ 2 or false
	end
	if t.tab and t.tab.toured and here ~= g then          -- the run is behind you: its hand-ins are the last leg
		R.hand = steady(g, "hand", outside, nil)
		-- the next part of a story, from the one you just handed in to: before you walk off. Nothing else is picked up on
		-- the way home (the list grew by six quests nobody was sent to: Dec 31)
		local function goesOn(st)
			for _, e in ipairs(st.e and { st.e } or st.to or {}) do
				for _, list in ipairs({ (side == "H" and e.preH) or e.pre or {}, chainOf(e, side) or {} }) do
					for _, q in ipairs(list) do if q ~= st.q and trip and trip.k["h" .. q] and S.did(q) then return true end end
				end
			end
			return false
		end
		for _, st in ipairs(steps) do if st.kind ~= "work" and by(st.at, D.CLOSE) and goesOn(st) then R.pick[#R.pick + 1] = st end end
		-- one that somebody in there takes: go back in for it, first while you stand at the door
		local within_ = r and D.stand(gid) == "over" and not gone(r) and R.handIn or {}
		for _, e in ipairs(within_) do if R.door and not skip["h" .. e.q] then R.back = R.back or e end end
		local home = {}
		if R.back and k.porch then home[1] = { kind = "door", back = R.back } end
		for pass = 1, 3 do
			for _, st in ipairs(pass == 2 and R.pick or R.hand) do
				if pass == 2 or by(st.at, D.CLOSE) == (pass == 1) then home[#home + 1] = st end
			end
		end
		if R.back and not k.porch then home[#home + 1] = { kind = "door", back = R.back } end
		R.home, R.cur = home, home[1]
	elseif D.stand(gid) == "half" then      -- in the middle of a run: back in, whatever is ready (what is right here first, unless you stand at the door)
		R.half = true
		R.onto = g.wings and r.wing and door and D.doorWing(g) or nil      -- (the next wing: a door of its own, not back into the last)
		if R.onto and R.onto.key == r.wing then R.onto = nil end
		steps, outside = D.worthIt(t, R, steps, outside, door, level, side)
		local plan = {}
		for _, list in ipairs({ outside, steps }) do
			for _, st in ipairs(list) do if not k.porch and by(st.at, list == outside and D.AROUND or 2 * D.CLOSE) then plan[#plan + 1] = st end end
		end
		plan = steady(g, "plan", plan, door)
		R.plan = plan
		for _, st in ipairs(plan) do local to = st.kind == "handin" and R.hand or R.pick to[#to + 1] = st end
		R.waits = {}
		for _, st in ipairs(outside) do if not (not k.porch and by(st.at, D.AROUND)) then R.hand[#R.hand + 1], R.waits[#R.waits + 1] = st, st end end
		R.cur = plan[1]
	else
		-- before it, one way through them all. Across the sea from you and from the door only what the run needs:
		-- the rest waits until after it
		steps, outside = D.worthIt(t, R, steps, outside, door, level, side)
		local dc = worldOf(door)
		mc = mc or k.on or dc
		k.on = mc
		local plan, waits = {}, {}
		for _, list in ipairs({ outside, steps }) do
			for _, st in ipairs(list) do
				local c = mc and worldOf(st.at)
				if R.straight or k.porch and st.kind == "handin" and off(st.at) > D.PORCH and not needed(st) then waits[#waits + 1] = st
				elseif (st.late or c and c ~= mc and c ~= (dc or mc)) and not needed(st) then waits[#waits + 1] = st else plan[#plan + 1] = st end
			end
		end
		local last = {}
		if not R.straight then      -- (work with no known place is ordered by who takes it; with nobody known, last)
			for _, st in ipairs(bare) do
				local _, far = D.leadsTo(st.q, d, side)
				local to = st.by and plan or last
				if (far or 0) <= D.LONG then to[#to + 1] = st end
			end
		end
		plan = steady(g, "plan", plan, door)
		for _, st in ipairs(last) do plan[#plan + 1] = st end
		R.plan, R.pick, R.hand = plan, {}, {}
		for _, st in ipairs(plan) do local to = st.kind == "handin" and R.hand or R.pick to[#to + 1] = st end
		R.away = waits
		for _, st in ipairs(waits) do local to = st.kind == "handin" and R.hand or R.pick to[#to + 1] = st end
		R.cur = plan[1]
	end
	if R.cur then -- the step you are on
	elseif #(d.open or {}) == 0 and #(d.later or {}) == 0 and (d.done or 0) > 0 then R.cur = { kind = "finished" }
	elseif R.door then R.cur = { kind = "door", port = R.door.port, wing = R.door.wing }
	else R.cur = { kind = "none" } end
	return R
end

-- The last boss of a dungeon (or of this wing), by its stop: his own quest is what the dungeon is about, and weighs more.
D.FINAL = 1.5
function D.lastOf(g, wing)
	local id
	for _, st in ipairs((wing or g).stops or {}) do if st.enc and not optional(st) then id = st.id end end
	return id
end

-- The steps of this trip without the ones that are not worth their way: those go to R.also ({ st, mins }), a hand-in
-- waits until after the run. Looked at when the trip begins, when a quest turns up and when you have crossed the sea; what
-- is on the trip stays on it, and what you ride up to, or ask for (a click on the page), is put in.
function D.worthIt(t, R, steps, outside, door, level, side)
	local g = t.g
	local wing = t.wing or D.focusOf(g)
	local k = kept[g]
	if not k then k = {} kept[g] = k end
	-- (what was decided for this trip is kept with it: a /reload in there put everything back in that had been left out)
	local trip = tripOf(keyOfGuide(g))
	for name, v in pairs(not k.known and trip and trip.kept or {}) do if type(v) == "table" or name == "land" then k[name] = v end end      -- (a damaged save: weighed anew)
	local out, known, going = k.out or {}, k.known or {}, k.going or {}
	local wants = NakisRoadChar and NakisRoadChar.dungeonWant or {}
	local function want(st)      -- you asked for it, or for what it leads to
		if wants[st.q] then return true end
		for _, e in ipairs(st.to or st.mid and st.mid.to or {}) do if wants[e.q] then return true end end
		return st.follow and wants[st.follow.q] or false
	end
	local me = placeOf({ mapPos() })
	-- (at the door only what is right there: riding up to it turned you round for quests the trip had left out)
	local dc, dx, dy = worldOf(door)
	local round = (k.porch or dc and dc == me.c and (dx - me.x) ^ 2 + (dy - me.y) ^ 2 <= D.PORCH ^ 2) and D.PORCH or D.AROUND      -- (summoned to the stone, before anything else has looked)
	local function near(st)
		local c, x, y = worldOf(st.at)
		return me.c and c == me.c and (x - me.x) ^ 2 + (y - me.y) ^ 2 <= round ^ 2
	end
	local new = not k.known or not here and me.c and k.land ~= me.c
	for _, st in ipairs(steps) do if not known[st.q] then new = true end end
	for _, st in ipairs(outside) do if (st.chain or st.follow) and not known[st.q] then new = true end end
	if new and not here then
		k.land = me.c
		local list, held, ends = {}, {}, D.lastOf(g, wing)
		local function add(st, free)
			st.pays, st.work, st.stops, st.homes, st.leads, st.more = 0, 0, { st.at }, {}, {}, 0
			local seen = {}
			-- how long the story is until `e`: quests before it, crossings on the way to the door, a run of another dungeon
			local function long(e)
				local first, sea, land, run = 0, 0, me.c, nil
				local function to(at)
					local c = at and worldOf(at)
					if c and c ~= land then if land then sea = sea + 1 end land = c end
				end
				to(st.at)
				for _, q in ipairs(chainOf(e, side) or {}) do
					local p = preOf(q)
					if p and mine(p) and not NR.side.did(q) and not NR.side.has(q) then
						first = first + 1
						to(p.at) to(p.toAt)
						run = run or not isDone(q) and runFirst(q, g, wing) or nil
					end
				end
				to(e.at)
				if not within(e) and D.opensMore(e, t.d, side) then to(e.toAt) end      -- (nothing to do in there: handed in before you go in)
				to(door)
				return first, sea, run
			end
			local function quest(e)
				if seen[e.q] then return end
				seen[e.q] = true
				-- (only a word with somebody, and nothing after it: worth it by itself or not at all. Felnok's "Tinkee Steamboil"
				-- sent you back over the sea to him and home again, for what Tinkee gives you anyway)
				if st.e == e or within(e) or not D.onlyTalk(e) or D.opensMore(e, t.d, side) then st.leads[#st.leads + 1] = e.q end
				st.pays = st.pays + pays(e, level)
				if ends and among(e.st, ends) then st.more = st.more + pays(e, level) * (D.FINAL - 1) end
				local l = not within(e) and D.opensMore(e, t.d, side) and st.stops or st.homes
				if e.toAt then l[#l + 1] = e.toAt end
				for _, q in ipairs(chainOf(e, side) or {}) do
					local p = preOf(q)
					if p and not seen[q] and mine(p) and not NR.side.did(q) then
						seen[q] = true
						st.pays = st.pays + (D.xp(q) or 60 * ((p.lv or 0) > 0 and p.lv or level) * 0.75)
						if not isDone(q) and (not NR.routesNow() or workSpot(q)) then st.work = st.work + D.WORK end
						if p.at and q ~= st.q then st.stops[#st.stops + 1] = p.at end
						if p.toAt then st.stops[#st.stops + 1] = p.toAt end
					end
				end
				if e.at and st.kind ~= "pickup" and not e.src then st.stops[#st.stops + 1] = e.at end
			end
			if st.e then quest(st.e) end
			if st.follow then quest(st.follow) end
			-- of what it leads to only what is not too far off, when there is any: the rest is looked at when you get there
			-- (the key to Scholomance came along with the first quest at the Bulwark: to Tanaris and back over the sea)
			local far_, goes = {}, { st.e or st.follow }
			for _, e in ipairs(st.to or st.mid and st.mid.to or {}) do goes[#goes + 1] = e end
			for _, e in ipairs(goes) do
				local first, sea, run = long(e)
				if not run then st.free = true elseif not st.run then st.run = run end      -- (one of what it leads to is enough)
				st.first, st.sails = math.min(st.first or first, first), math.min(st.sails or sea, sea)
				far_[e] = first > D.LONG or sea > 1 or run ~= nil
				st.close = st.close or not far_[e] or goes[1] == (st.e or st.follow)      -- (one of its own is reason enough)
			end
			for _, e in ipairs(st.to or st.mid and st.mid.to or {}) do if g.raid or not (st.close and far_[e]) then quest(e) end end
			-- one with nothing to do in there, the start of a story that ends in there: as long as the story is until then
			-- (Dragonkin Menace, seven quests and half an hour before Marshal Windsor: the trip grew from 40 steps to 70)
			local own = st.e or st.follow
			if not (own and within(own)) then
				local to, far = D.leadsTo(own and own.q or st.q, t.d, side)
				if far then
					st.first, st.far = far + 1, to[1].name
					for _, q in ipairs(chainOf(to[1], side) or {}) do st.leads[#st.leads + 1] = q end      -- (asked for once, its next parts are)
					st.leads[#st.leads + 1] = to[1].q
				end
			end
			for _, q in ipairs(st.leads) do if going[q] then free = false end end      -- the next part of what you set out for
			local to = free and list or held
			to[#to + 1] = st
		end
		local function weighed(st) return not want(st) and (not known[st.q] or out[st.q]) end
		for _, st in ipairs(steps) do add(st, weighed(st)) end
		for _, st in ipairs(outside) do if st.chain or st.follow then add(st, weighed(st)) end end
		-- what you carry leads on just as it did before you took it (Necklace Recovery, taken before the tab was opened:
		-- three quests right beside the door stayed off the trip, for want of the way its story goes home)
		for _, e in ipairs(R.carried) do
			local to
			for _, m in ipairs(R.mid) do if m.own and m.q == e.q then to = m.to end end
			if to then add({ kind = "pickup", q = e.q, e = e, to = to }, false) else held[#held + 1] = { q = e.q, stops = {}, homes = { e.toAt } } end
		end
		for _, o in ipairs(t.d.open or {}) do      -- (what starts in there goes home with you too)
			if o.e.src and not o.log and not o.e.srcIn and D.counts(o) and ofWing(wing, o.e) then held[#held + 1] = { q = o.e.q, stops = {}, homes = { o.e.toAt } } end
		end
		for _, l in ipairs({ list, held }) do for _, st in ipairs(l) do known[st.q] = true out[st.q] = nil end end
		if not g.raid then      -- (a raid's own story is how you get in)
			for _, st in ipairs(list) do
				st.sea = (st.sails or 0) > 1 and not (st.e and within(st.e)) or nil
				if (st.first or 0) > D.LONG or st.kind == "chain" and st.run and not st.free or st.sea then out[st.q] = 0 end
			end
		end
		if not g.raid then
			local rest = {}      -- (what is right here comes along anyway: the others are weighed with it)
			for _, st in ipairs(list) do local to = not out[st.q] and near(st) and held or rest to[#to + 1] = st end
			list = rest
			weigh(list, held, door, level, out)
		end
		for _, l in ipairs({ list, held }) do for _, st in ipairs(l) do if not out[st.q] then for _, q in ipairs(st.leads or {}) do going[q] = true end end end end
		k.way = {}
		for _, l in ipairs({ list, held }) do for _, st in ipairs(l) do if st.kind == "chain" and not out[st.q] then k.way[st.q] = st.stops end end end
		k.out, k.going, k.pays, k.first, k.far = out, going, {}, {}, {}
		for _, st in ipairs(list) do if out[st.q] then k.pays[st.q], k.first[st.q], k.far[st.q] = st.pays, not st.free and st.run or (st.first or 0) <= D.LONG and st.sea or st.first, st.far end end
		k.known = me.c and known or nil      -- (you are nowhere the map knows: weighed again once you are)
		if trip and k.known then trip.kept = { known = known, out = out, going = going, pays = k.pays, first = k.first, far = k.far, land = k.land } end
	end
	local go, hand = {}, {}
	for _, st in ipairs(steps) do
		local mins = out[st.q]
		if mins and (want(st) or mins > 0 and near(st)) then out[st.q] = nil mins = nil end
		if mins then st.pays, st.first, st.far = k.pays and k.pays[st.q], k.first and k.first[st.q], k.far and k.far[st.q] R.also[#R.also + 1] = { st = st, mins = mins } else go[#go + 1] = st end
	end
	-- a giver where one of the trip's stories takes you later: then, and not twice
	for _, st in ipairs(go) do
		if st.kind == "pickup" and not near(st) then
			local p = placeOf(st.at)
			for q, stops in pairs(k.way or {}) do
				if q ~= st.q and p.c then
					local a = placeOf(stops[1])
					for i = 2, #stops do
						local b = placeOf(stops[i])
						if b.c == p.c and legTime(p, b) < 20 and not (a.c == p.c and legTime(p, a) < 60) then st.wait = true end
					end
				end
			end
		end
	end
	for _, st in ipairs(outside) do
		if out[st.q] and not want(st) and not near(st) then st.late = true end
		hand[#hand + 1] = st
	end
	return go, hand
end

-- A click under ALSO POSSIBLE: this one goes in the trip after all.
function D.wantIt(g, st)
	NakisRoadChar.dungeonWant = NakisRoadChar.dungeonWant or {}
	NakisRoadChar.dungeonWant[st.q] = true
	for _, e in ipairs(st.to or {}) do NakisRoadChar.dungeonWant[e.q] = true end
	local trip = NakisRoadChar.dungeonTrip and NakisRoadChar.dungeonTrip[keyOfGuide(g)]
	if trip then trip.straight = nil end
	D.sortAgain(g)
	local t = NR.tabs and NR.tabs.dungeon and NR.tabs.dungeon()
	if t and t.g == g then D.setOff(t, true) end
	if NR.window and NR.window.draw then NR.window.draw() end
	if NR.book and NR.book.isOpen and NR.book.isOpen("dungeons") then NR.book.redraw() end
end

-- ---------------------------------------------------------------- the trip's own steps
--
-- (the card said the zone route's "Step 195 of 266"). A trip is: hand in what is done, pick up,
-- go in, the stops inside, hand in. What is behind you keeps its place in the count, so the number only goes up;
-- a chain that opens another quest adds to the end of it. Kept per character while the tab is open:
-- NakisRoadChar.dungeonTrip[guide] = { k = { "p<quest>" ... }, inn = you were inside, wings = those behind you, kept = what
-- was found worth its way }.
function D.newTrip(gid, inside)
	local c = NakisRoadChar
	local g = gid and guides()[gid]
	if gid and c and not inside then      -- (walking in for another run keeps the door you picked, the wing, and the wings behind you)
		if c.dungeonSide == gid then c.dungeonSide = nil end
		if g and g.name and c.dungeonWing then c.dungeonWing[g.name] = nil end
	end
	local trip = tripOf(gid)
	if trip then c.dungeonTrip[gid] = inside and trip.wings and D.nextWing(g) and { k = {}, wings = trip.wings } or nil end
	if g then kept[g] = nil end
end

local LETTER = { pickup = "p", chain = "p", work = "w", handin = "h" }
local function behind(key)
	local k, q = key:sub(1, 1), tonumber(key:sub(2))
	local S = NR.side
	if k == "p" then return S.has(q) or S.did(q) end
	if k == "w" then return isDone(q) or S.did(q) end
	return S.did(q)
end

-- -> { list = the steps still ahead, the one you are on first: { n, key, kind, q, name, who, pos, now }, at, n = all of them }
-- `R` is D.route(t) when the caller has it.
function D.steps(t, R)
	local g = t.g
	R = R or D.route(t)
	local gid = keyOfGuide(g)
	local trip = tripOf(gid) or t.tab and beginTrip(gid) or nil
	-- (dead in there and out as a ghost, you are still on the run: the card and the list say the same number)
	local inside = here == g or D.fell ~= nil and D.fell[2] == gid and UnitIsDeadOrGhost ~= nil and UnitIsDeadOrGhost("player") or false
	if inside and trip then trip.inn = true end
	local list, seen = {}, {}
	local function add(key, st)
		if seen[key] then return end
		seen[key] = true
		st.key = key
		list[#list + 1] = st
	end
	local function step(s)
		if s.kind == "door" then return add("in" .. s.back.q, { kind = "door", name = g.name, pos = R.door and R.door.at, q = nil }) end
		add(LETTER[s.kind] .. s.q, { kind = s.kind, q = s.q, name = s.name, who = s.giver, pos = s.at, ready = s.kind == "handin" or nil })
	end
	-- the stops: those of the wing the trip is for, else the whole dungeon's (inside, the wing you are in first)
	local r = runOf(gid)
	if r and not inside and (not (trip and trip.inn) or not (t.tab and t.tab.toured) and gone(r)) then r = nil end
	local w = D.wingFor(g, r, t.wing)
	local stops, past = {}, 0
	local wings = w and { w } or g.wings or { g }
	local now = inside and not w and g.wings and wingNow(g, r) or nil
	if now then
		wings = { now }
		for _, one in ipairs(g.wings) do if one ~= now then wings[#wings + 1] = one end end
	end
	for _, one in ipairs(wings) do
		local old = not w and one ~= now and trip and trip.wings and trip.wings[one.key]
		local list, gone = D.ahead(one, not (old and r and not wingOver(g, one, r)) and r or nil, g)
		if not w and g.wings and one ~= now and (old or r and wingOver(g, one, r)) then past = past + gone + #list      -- (behind you, whatever may be left to skip in there)
		else
			for _, st in ipairs(list) do stops[#stops + 1] = st end
			past = past + gone
		end
	end
	local function way()
		for i, st in ipairs(stops) do
			local at = st.floor and st.x and st.y and { st.floor, st.x, st.y } or nil
			add("s" .. (st.id or i), { kind = "stop", name = st.name or "On the way", pos = at, fight = fights(st) })
		end
	end
	if inside then
		way()
		for _, s in ipairs(R.hand) do step(s) end
	elseif R.home then for _, s in ipairs(R.home) do step(s) end      -- the run is behind you: home, and nothing else
	else
		for _, s in ipairs(R.plan) do step(s) end      -- (straight to the entrance: its quests stay on the page, without a number)
		add(R.half and "again" or "door", { kind = "door", name = g.name, pos = R.door and R.door.at })
		way()
	end
	-- and home again: whoever takes what you carry, and what you are about to pick up (inside, what you carry only: you
	-- cannot hand in what you were never given)
	local late, skip = {}, NakisRoadChar and NakisRoadChar.dungeonSkip or {}
	local function home(q, x, name)
		if x and x.toAt and not seen["h" .. q] and not skip["h" .. q] then late[#late + 1] = { kind = "handin", q = q, name = name, who = x.to } end
	end
	if not R.home then
		for _, s in ipairs((R.straight or inside) and {} or R.pick) do home(s.q, s.e or s.p, s.name) end
		for _, e in ipairs(R.carried) do home(e.q, e, e.name) end
		for _, m in ipairs(R.mid) do home(m.q, m.p, m.p and m.p.name) end
	end
	-- (a quest taken stays where it stood among them)
	local c = kept[g] or {}
	kept[g] = c
	local was = c.home or { n = 0 }
	c.home = was
	for _, st in ipairs(late) do if not was[st.q] then was.n = was.n + 1 was[st.q] = was.n end end
	local first = {}      -- (and all that one person takes, together)
	for _, st in ipairs(late) do st.by = st.who or st.q first[st.by] = math.min(first[st.by] or was[st.q], was[st.q]) end
	table.sort(late, function(a, b) local x, y = first[a.by], first[b.by] if x ~= y then return x < y end return was[a.q] < was[b.q] end)
	for _, st in ipairs(late) do add("h" .. st.q, st) end
	-- what is behind you: quests of this dungeon in your log already, and all that this trip did
	local back, count = {}, past
	local function did(key) if not (seen[key] or back[key]) then back[key] = true count = count + 1 end end
	local function had(key) did(key) if t.tab and trip then trip.k[key] = true end end      -- (handed in, it is behind you all the same: the number fell by one)
	for _, e in ipairs(R.carried) do if not e.src then had("p" .. e.q) end end
	for _, m in ipairs(R.mid) do if not m.own then had("p" .. m.q) end end
	if trip and (inside or trip.inn) then did("door") end
	for key in pairs(trip and trip.k or {}) do if not seen[key] and behind(key) then did(key) end end
	if t.tab and trip then
		for _, st in ipairs(list) do if st.q and not trip.k[st.key] then trip.k[st.key] = true end end
	end
	for k, st in ipairs(list) do st.n = count + k st.now = k == 1 end
	local all = count + #list
	return { list = list, at = #list > 0 and count + 1 or all, n = all, w = w, r = r }
end

-- What the maps mark while a dungeon's tab is open: its steps with a place, each with its number. nil on the Road.
function D.marks()
	local T = NR.tabs
	local t = T and T.dungeon and T.dungeon()
	if not (t and NR.side) then return nil end
	local out, S = {}, D.steps(t)
	for _, st in ipairs(S.list) do
		if st.pos and st.pos[1] then out[#out + 1] = st end
	end
	-- a rare may not be up, so it is no step: marked all the same, without a number
	for _, w in ipairs(S.w and { S.w } or t.g.wings or { t.g }) do
		for _, st in ipairs(D.way(w, S.r)) do
			if st.kind == "rare" and st.floor and st.x and st.y and not (S.r and (D.passed(st, S.r) or among(S.r.aside, st.id))) and not leads(t.g, st) then
				out[#out + 1] = { kind = "stop", fight = true, rare = true, name = st.name, pos = { st.floor, st.x, st.y } }
			end
		end
	end
	return out
end

-- The quests you only hand things in for (Indurium Ore: 4 of them to Pozzik), one line a name: { entry ... }.
function D.extras(d)
	local out, seen = {}, {}
	for _, e in ipairs(d and d.extra or {}) do
		if not seen[e.name] then seen[e.name] = true out[#out + 1] = e end
	end
	return out
end
-- The quests of this dungeon that are done and handed in out in the world, now (and one whose taker waits inside).
local function readyHands(gid)
	local g = gid and NR.dungeonGuides and NR.dungeonGuides[gid]
	if not (g and NR.side and NR.side.forget) then return {}, g end
	NR.side.forget()
	local d = D.entryOf(g)
	local R = d and D.route({ g = g, d = d })
	return R and R.hand or {}, g, R and R.handIn[1]
end
-- Going in: what is done already came with you (`brought`), what an earlier visit of this run did stays its own (`won`).
function D.wentIn(gid, r)
	r.brought, r.won = r.brought or {}, r.won or {}
	for _, st in ipairs((readyHands(gid))) do if not r.won[st.q] then r.brought[st.q] = true end end
end
-- You walk out: does this run leave quests to hand in out in the world? (Its tab then stays open, and the arrow
-- carries on.) Only once the run did something: a quest done or handed in there, or its last boss. In and straight
-- out again, for a friend or to come back alive, it is still ahead of you, whatever you carried in.
function D.owed(gid, routeOn)
	local hands, _, back = readyHands(gid)
	local r = runOf(gid)
	if not (r and r.brought) then return #hands > 0 end
	local new = r.gave or false
	for _, st in ipairs(hands) do
		if not r.brought[st.q] then r.won[st.q], new = true, true end
	end
	local stand = D.stand(gid)
	-- (the way back in is the step: what is ready waits; with the route in front there is no such step)
	if stand == "half" then return routeOn and new and #hands > 0 or false end
	if #hands == 0 then return stand == "over" and back ~= nil and not (NakisRoadChar.dungeonSkip or {})["h" .. back.q] end
	return new or stand == "over" or r.gaveUp ~= nil
end
function D.ready(gid) return (readyHands(gid))[1] ~= nil end
NR.on("QUEST_TURNED_IN", function()
	local r = here and NakisRoadChar and NakisRoadChar.dungeonRun
	if r and r.id == hereId then r.gave = true end
end)

-- The foot line while a hand-in is the step.
function D.handLine()
	if D.handTo then return ("Side trip: hand in %s to %s%s"):format(D.hand, D.handTo, D.handZone and (" in " .. D.handZone) or "") end
end

-- Points the arrow and the foot line at the step you are on. `quiet` keeps the chat line off
-- (a step that moved on its own).
local settling = false      -- the arrow is being set by the tab itself (D.takeBack leaves it alone)
local function setOff(t, quiet)
	local S, A = NR.side, NR.arrow
	if D.fell and D.fell[1] == t.g and UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") then      -- a ghost runs back to the door
		D.tripOf = t.g
		S.toDoor(t.d, true)
		return
	end
	local R = D.route(t)
	local s = R.cur
	local toured = t.tab and t.tab.toured
	local was = D.hand or D.homeward
	local leg = s.kind == "handin" or R.home ~= nil and s == R.home[1]      -- (also the next part of a story from the one you stand at, and back in for a taker in there)
	D.homeward = toured and leg and s.kind ~= "handin" or nil
	D.tripOf = t.g
	D.hand, D.handTo, D.handZone = nil, nil, nil
	D.workQ = nil
	D.leg, D.legKey = s.at, legKey(s)
	-- after the run the hand-ins are the last leg: when the last is done the trip is over, whatever else waits.
	-- Before it a hand-in is a link of a chain, and what it opened is next
	--
	local over = toured and not leg and (was or t.tab.owed) and true or false
	if over then s = { kind = "finished" } end
	-- (a run whose hand-ins were done some other way is long past: the next trip starts afresh)
	if toured and not over and not leg then t.tab.toured = nil end
	D.setBy = R.skipped > 0
	local idle = D.idle == t.g
	D.idle = nil
	if s.kind == "work" then
		-- the quest is already in your log: no pickup to queue, the arrow goes to where it is worked on
		S.go(nil, true)
		S.door = nil
		A.detour(s.at and { s.at[1], s.at[2], s.at[3] } or nil, s.at and (s.who or s.name) or nil)
		D.workQ = s.q
		if not s.at then if not quiet then NR.say(("Finish %s first. I don't know where yet."):format(s.name)) end
		elseif s.who then if not quiet then NR.say(("Speak with %s%s. Follow the arrow."):format(s.who, s.zone and (" in " .. s.zone) or "")) end
		elseif not quiet then NR.say(("Finish %s in %s. Follow the arrow, then pick up where you left off."):format(s.name, s.zone or "the field")) end
	elseif s.kind == "pickup" or s.kind == "chain" then
		local list = {}
		for _, st in ipairs(R.pick) do
			if st.kind == "pickup" or st.kind == "chain" then list[#list + 1] = st.e or { q = st.q, name = st.name, giver = st.giver, zone = st.zone, at = st.at } end
		end
		S.go(list, quiet)
	elseif s.kind == "handin" then
		S.go(nil, true)
		S.door = nil
		D.hand, D.handTo, D.handZone = s.name, s.giver or "the NPC who takes it", s.zone
		A.detour({ s.at[1], s.at[2], s.at[3] }, s.giver or s.name)
		if not quiet then NR.say(("Follow the arrow to hand in %s to %s. Your route is paused."):format(s.name, s.giver or "the NPC who takes it")) end
	elseif s.kind == "door" then
		S.toDoor(t.d, quiet)
	else
		-- nothing left: the last hand-in is done (or there was never anything to do). Before a run the tab keeps
		-- the trip: a level or a quest that opens something new sends the arrow there
		if over or not t.tab then D.tripOf = nil else D.idle = t.g end
		if idle and D.idle then return over end        -- still nothing: the arrow may be on a trip of your own by now
		S.door = nil
		S.go(nil, true)
		A.detour(nil)
	end
	return over
end
function D.setOff(t, quiet)
	if settling or not (t and NR.side and NR.arrow and NR.arrow.detour) then return end
	settling = true
	local ok, over = pcall(setOff, t, quiet)
	settling = false
	if not ok then error(over, 0) end
	if not over then return end
	if not quiet then NR.say(D.setBy and "that's all for this one. Back on the route." or "everything handed in. Back on the route.") end
	t.tab.toured = nil
	NR.tabs.finished(t.g)      -- a tab that stayed open for the hand-ins closes now
	D.stepBack(t.g)
end

-- Is this dungeon's trip the one on your card? "all" (its quests, then the door), "door" (straight to the entrance) or nil.
function D.onTrip(g)
	local t = NR.tabs and NR.tabs.dungeon and NR.tabs.dungeon()
	if not (t and t.g == g and D.tripOf == g) then return nil end
	local trip = NakisRoadChar.dungeonTrip and NakisRoadChar.dungeonTrip[keyOfGuide(g)]
	return trip and trip.straight and "door" or "all"
end
-- The page's choice of a wing (no key: all of it): its quests, its door and its way are the trip.
function D.pickWing(g, key)
	if not (g and g.wings and g.name) then return end
	focused()[g.name] = key or nil
	local r = runOf(keyOfGuide(g))
	if r then r.asked = key end
	D.sortAgain(g)
	if D.onTrip(g) then D.setOff(NR.tabs.dungeon(), true) end
	D.forgetOffer()
	if NR.window and NR.window.draw then NR.window.draw() end
	if NR.book and NR.book.isOpen and NR.book.isOpen("dungeons") then NR.book.redraw() end
end

-- The buttons on a dungeon's page: its tab opens and its trip goes on the card, so the card and the arrow say the same
-- (they moved the arrow while the card went on about the zone: Dec 31). `straight`: to the door, its quests left alone.
-- False where the card has no room for a tab: the arrow alone then, as before.
function D.begin(d, straight)
	local T, g = NR.tabs, D.guide(d.id, d.name)
	local gid = g and keyOfGuide(g)
	if not (gid and T and T.open and NakisRoadChar) or here then return false end
	local open = T.find("dungeon", gid)
	if not open and #T.list() >= math.min(T.MAX, T.room()) then return false end
	NakisRoadChar.dungeonTrip = NakisRoadChar.dungeonTrip or {}
	local trip = NakisRoadChar.dungeonTrip[gid] or { k = {} }
	NakisRoadChar.dungeonTrip[gid] = trip
	trip.straight = straight or nil
	-- in the middle of a run, and you ask for its quests: those first
	local r = not straight and D.stand(gid) == "half" and runOf(gid)
	if r then callOff(r) if open then T.list()[open].half = nil end end
	local t = T.dungeon()
	if t and t.g == g then
		t.tab.toured = nil
		D.setOff(t)
	else T.open(gid) end
	if NR.window and NR.window.draw then NR.window.draw() end
	return true
end

-- The trip of a tab you opened yourself is over: the tab stays, the card shows the route the arrow is on again.
function D.stepBack(g)
	local T = NR.tabs
	local t = T.dungeon()
	if t and t.g == g then T.select(1) end
end

-- Another side trip is over (a trainer, a pin you clicked, a class quest) while a dungeon's tab is open: the
-- arrow goes back to the step on its card, not to the zone guide behind it. True when it did.
function D.takeBack()
	if settling then return false end
	if here then      -- inside, the arrow is the card's: the next boss again
		local c = D.cardStop()
		local st = c and c.stop
		if not (st and st.floor and st.x and st.y) then return false end
		D.aim()
		return true
	end
	if not D.tripOf then return false end
	local t = NR.tabs and NR.tabs.dungeon and NR.tabs.dungeon()
	if not (t and t.g == D.tripOf) then return false end
	D.setOff(t, true)
	return not D.idle and NR.arrow.trip ~= nil
end

-- You asked for the step your route is on (its mark, the Journey's first stop) with a dungeon's tab open: the
-- card goes to the route with the arrow. True when there was such a tab.
function D.toRoute()
	local t = not here and D.tripOf and NR.tabs and NR.tabs.dungeon and NR.tabs.dungeon()
	if not (t and t.g == D.tripOf) then return false end
	NR.tabs.select(1)
	if NR.arrow.trip then NR.arrow.detour(nil) end
	return true
end

-- Leaving a dungeon's tab: its trip, to givers, the door or a hand-in, is called off.
function D.leave(name, gid)
	local S = NR.side
	if not S then return end
	local g = gid and NR.dungeonGuides and NR.dungeonGuides[gid]
	if S.door == name or D.hand or (g and D.tripOf == g) then
		D.tripOf, D.hand, D.handTo, D.handZone, D.idle = nil, nil, nil, nil, nil
		S.door = nil
		if S.go then S.go(nil, true) end
		if NR.arrow and NR.arrow.detour then NR.arrow.detour(nil) end
	end
end

-- Inside, the skip button is for the stop on the card: one your group leaves out is set aside for this run.
local function stepOver()
	local r = run()
	local _, st = D.nextStop(wingNow(here, r), r, here)
	if st and st.id then
		r.aside = r.aside or {}
		r.aside[#r.aside + 1] = st.id
	end
	D.refresh()
	return true
end
-- And back brings up again what you last set aside there.
local function takeUp()
	local r = run()
	if r.aside then table.remove(r.aside) end
	if r.aside and #r.aside == 0 then r.aside = nil end
	D.refresh()
	return true
end

-- The skip button on a dungeon's card: this pickup or hand-in is set aside (the road does the same).
function D.skip()
	local T = NR.tabs
	local t = T and T.dungeon and T.dungeon()
	if not t then return false end
	if t.g == here then return stepOver() end
	local R = D.route(t)
	local s = R.cur
	local gid = keyOfGuide(t.g)
	local r = runOf(gid)
	if s and s.kind == "door" and R.half and r then      -- not going back in: that run is over, home with what is ready
		callOff(r)
		D.lastSkip = "run"
		D.outside(t.g, gid)
	else
		local key = s and (s.back and "h" .. s.back.q or s.kind == "handin" and "h" .. s.q or s.q)
		if not key then return false end
		skipped()[key] = true
		D.lastSkip = key
		D.setOff(t, true)
	end
	if NR.window and NR.window.draw then NR.window.draw() end
	if NR.book and NR.book.isOpen and NR.book.isOpen("dungeons") then NR.book.redraw() end
	return true
end

function D.unskip()
	local T = NR.tabs
	local t = T and T.dungeon and T.dungeon()
	if not t then return false end
	if t.g == here then return takeUp() end
	local gid = keyOfGuide(t.g)
	local r = runOf(gid)
	if D.lastSkip == "run" and r and r.gaveUp then      -- back in after all
		r.left, r.gaveUp, D.lastSkip = r.gaveUp, nil, nil
		t.tab.toured, t.tab.half = nil, D.stand(gid) == "half" or nil
	else
		-- the one you last skipped, if it is one of this dungeon's; else all of this dungeon's (never another's)
		local key, mine = D.lastSkip, D.route(t).setAside
		local function keyOf(st) return st.kind == "handin" and "h" .. st.q or st.q end
		for _, st in ipairs(mine) do if keyOf(st) == key then mine = { st } D.lastSkip = nil break end end
		for _, st in ipairs(mine) do skipped()[keyOf(st)] = nil end
	end
	D.setOff(t, true)
	if NR.window and NR.window.draw then NR.window.draw() end
	if NR.book and NR.book.isOpen and NR.book.isOpen("dungeons") then NR.book.redraw() end
	return true
end

-- Out in the world with the tab open, the arrow follows the route: a step done (a quest taken,
-- handed in, a boss fallen, the dungeon left) moves it on.
function D.drive()
	if here then return end
	local T = NR.tabs
	local t = T and T.dungeon and T.dungeon()
	if NR.guild and NR.guild.track and NR.guild.track.leading() then return end      -- (an errand has the arrow: it gives it back by itself)
	if t and D.tripOf == t.g then D.setOff(t, true) end
end

-- Dungeon quests given only to a trade: [quest] = { profession, skill, the specialty's spell }.
local SMITH, LEATHER = 164, 165
D.TRADE = { [4083] = { 186, 230 }, [5126] = { SMITH, 275 }, [5103] = { SMITH, 275, 9788 }, [5124] = { SMITH, 275, 9788 }, [5127] = { SMITH, 275, 9788 },
	[5305] = { SMITH, 250, 9787 }, [5306] = { SMITH, 250, 9787 }, [5307] = { SMITH, 250, 9787 }, [7493] = { LEATHER, 300 }, [7497] = { LEATHER, 300 },
	[7649] = { SMITH, 1, 9788 }, [7650] = { SMITH, 1, 9788 }, [7651] = { SMITH, 1, 9788 } }
local function myTrade(q)      -- (D.myTrade: Side.lua leaves the others' out everywhere)
	local need = D.TRADE[q]
	if not need then return true end
	local p = NR.prof and NR.prof.professions and NR.prof.professions()[need[1]]
	return p ~= nil and not p.planned and (p.rank or 0) >= need[2] and (not need[3] or NR.knows(need[3]))
end
D.myTrade = myTrade

-- The dungeon quests you can take on map `map`, for the "While you're here" box, which looks at your route and
-- your log only: each(q, name, giver, at, dungeon). From every dungeon that fits your level, or that you carry a
-- quest or have a tab for; not one you said "Keep questing" to, nor a quest you set aside. A locked quest of
-- the list gives the part of its chain that you can take. (The map first: the rest is asked of a handful only.)
local onMap, onMapKey = {}, nil          -- { entry, its dungeon, the dungeon's id, by itself, by its chain }, five to a quest: who is on this map never changes
local function mapList(map, side)
	if onMapKey == map .. side then return onMap end
	onMapKey = map .. side
	for k = #onMap, 1, -1 do onMap[k] = nil end
	for id, d in pairs(NR.sideData.dungeon) do
		for _, e in ipairs(not d.raid and d.quests or {}) do
			local on, chained = e.at and e.at[1] == map and e.giver and not e.src or false, false
			for _, q in ipairs(chainOf(e, side) or {}) do
				local p = preOf(q)
				if p and p.at and p.at[1] == map and p.giver then chained = true break end
			end
			if (on or chained) and not e.unsure and not e.rep and (e.f == "B" or e.f == side) then
				local n = #onMap
				onMap[n + 1], onMap[n + 2], onMap[n + 3], onMap[n + 4], onMap[n + 5] = e, d, id, on, chained
			end
		end
	end
	return onMap
end
-- Is this one of your dungeons: its tab is there, you carry one of its quests, or it fits your level and you never said no?
local function yours(e, d, id, level)
	local g = D.guide(id, d.name)
	for _, tab in ipairs(NR.tabs and NR.tabs.list and NR.tabs.list() or {}) do
		if g and tab.k == "dungeon" and NR.dungeonGuides[tab.gid] == g then return true end
	end
	for _, x in ipairs(d.quests) do if NR.side.has(x.q) then return true end end
	local asked = NakisRoadChar and NakisRoadChar.dungeonAsked
	if not (g and g.wings) then
		local lo, hi = g and g.lo or d.lo, g and g.hi or d.hi
		return lo and hi and D.fits(level, lo, hi) == "now" and not (asked and g and asked[g.key]) or false
	end
	for _, w in ipairs(g.wings) do
		if w.lo and w.hi and D.fits(level, w.lo, w.hi) == "now" and not (asked and asked[w.key]) and ofWing(w, e) then return true end
	end
	return false
end
function D.nearby(map, each)
	local S = NR.side
	if not (map and S and NR.sideData and NR.sideData.dungeon) then return end
	local level = UnitLevel and UnitLevel("player") or 1
	local side = (UnitFactionGroup and UnitFactionGroup("player") or ""):sub(1, 1)
	local _, _, class = UnitClass("player")
	local _, _, race = UnitRace("player")
	local skip, list = skipped(), mapList(map, side)
	for k = 1, #list, 5 do
		local e, d, id = list[k], list[k + 1], list[k + 2]
		local st = not skip[e.q] and S.state(e, class, race, side, level)
		if st == "open" and list[k + 3] then
			if myTrade(e.q) and yours(e, d, id, level) then each(e.q, e.name, e.giver, e.at, d.name) end
		elseif st == "pre" and list[k + 4] then
			local q, p = chainNext(e, side, level)
			if q and p.at[1] == map and p.giver and not skip[q] and yours(e, d, id, level) then each(q, p.name, p.giver, p.at, d.name) end
		end
	end
end

local function onMove()
	C_Timer.After(0.8, function()
		if NR.side and NR.side.forget then NR.side.forget() end
		D.drive()
		if NR.window and NR.window.draw then NR.window.draw() end
	end)
end
NR.on("QUEST_ACCEPTED", onMove)
-- a quest being worked on out in the world got done: on to the hand-in (cheap: only while one is the step)
NR.on("QUEST_LOG_UPDATE", function() if D.workQ and isDone(D.workQ) then D.workQ = nil onMove() end end)
NR.on("QUEST_TURNED_IN", onMove)
NR.on("QUEST_REMOVED", onMove)      -- dropped: its pickup is a step again
NR.on("PLAYER_LEVEL_UP", onMove)

-- A dungeon's tab when you are not inside it: the step you are on. The card stays short:
-- what to do, and at most the crossing and how ready you are. The rest is on the dungeon's page.
function D.preview(t)
	local d, g = t.d, t.g
	local R = D.route(t)
	local s = R.cur
	local k, fell = kept[g], D.fell and D.fell[1] == g and UnitIsDeadOrGhost and UnitIsDeadOrGhost("player")
	if k and D.legKey == legKey(s) then k.tried = nil
	elseif k and D.tripOf == g and not D.idle and not fell and not k.stray and k.tried ~= legKey(s) then      -- the arrow catches up at once (tried once for a step, never frame after frame)
		k.stray, k.tried = true, legKey(s)
		if C_Timer and C_Timer.After then C_Timer.After(0, function() if D.passing() and NR.window and NR.window.draw then NR.window.draw() end end) end
	end
	if fell then
		local S = D.steps(t, R)
		return { name = g.name, text = "Run back in through the entrance", i = S.at, n = S.n, preview = true, more = { "You come back to life at the door, and the run goes on where you left it." } }
	end
	local zone = R.door and R.door.zone
	local wing = R.door and R.door.wing and R.door.wing:match(": (.+)$")
	local the = R.door and R.door.side and "The side door" or wing and ("The %s wing's entrance"):format(wing) or "The entrance"
	local door = R.door and R.door.port and ("Take the " .. R.door.port) or zone and (the .. " is in " .. zone) or (R.door and the .. " is marked on the map" or "I don't know the entrance yet")
	local more = {}
	local S = D.steps(t, R)
	local out = { name = g.name, text = door, i = S.at, n = S.n, preview = true, more = more }
	if s.kind == "work" then
		out.name, out.glyph, out.pickup, out.preview, out.skip = s.name, "pickup", s, false, true
		out.text = s.who and ("Speak with %s%s first"):format(s.who, s.zone and (" in " .. s.zone) or "") or s.run and ("It takes a run of %s first"):format(s.run)
			or s.at and "Finish it in " .. (s.zone or "the field") .. " before you go in" or "Finish it before you go in"
		local ask = D.task(s.p)                              -- only a short ask: a long story is the page's
		if ask and #ask <= 100 then more[#more + 1] = ask end
	elseif s.kind == "pickup" or s.kind == "chain" then
		out.name, out.glyph, out.pickup, out.preview, out.skip = s.name, "pickup", s, false, true
		local from = ("%s%s"):format(s.giver or "the quest giver", s.zone and (" in " .. s.zone) or "")
		local drops, what = D.fromDrop(s.e or s.p)
		if drops then      -- nobody with a yellow mark gives this one: it starts from what somebody drops
			local have = count((s.e or s.p).item) > 0
			out.text = have and ("Click %s in your bags"):format(what) or ("Kill %s%s"):format(drops, s.zone and (" in " .. s.zone) or "")
			more[#more + 1] = have and "It starts this quest." or ("They drop what starts it: %s. Click it in your bags."):format(what)
		elseif s.kind == "chain" then
			out.text = (s.crumb and "Optional. Pick it up from " or "Start the chain. Pick it up from ") .. from
		else
			out.text = "Pick it up from " .. from
		end
		-- across the sea: name the crossing the arrow leads to (the arrow and the card agree)
		local pc, tc = worldOf({ mapPos() }), worldOf(s.at)
		if pc and tc and pc ~= tc then
			local T = NR.travel
			local c = T and T.crossing and T.crossing(s.at)
			more[#more + 1] = c and ("Your next stop is on another continent. Take the %s."):format(c.name)
				or "That is on another continent: take the boat or zeppelin first."
		end
	elseif s.kind == "handin" then
		out.name, out.glyph, out.preview, out.skip = s.name, "done", false, true
		out.text = ("Hand it in to %s%s"):format(s.giver or "the NPC who takes it", s.zone and (" in " .. s.zone) or "")
	elseif s.kind == "finished" then
		out.text, out.glyph, out.done, out.preview = "Every quest here is done", "done", true, false
		out.i = out.n
	end
	if s.back then      -- the run is behind you, and somebody in there takes one of your quests
		out.name, out.glyph, out.skip = s.back.name, "done", true
		out.text = ("Go back in: hand it in to %s"):format(s.back.to or "the one who takes it")
	elseif R.half then
		-- (skip: you are not going back in)
		if s.kind == "door" then
			out.skip = true
			more[#more + 1] = R.onto and D.readySummary(g) or not R.onto and "Your run goes on where you left it." or nil
			more[#more + 1] = R.onto and D.tips(R.onto)[1] or nil
		end
		local h = R.waits[1]
		if h then more[#more + 1] = ("Ready to hand in: %s to %s%s%s."):format(h.name, h.giver or "the NPC who takes it", h.zone and (" in " .. h.zone) or "", #R.waits > 1 and (" and %d more"):format(#R.waits - 1) or "") end
	elseif s.kind ~= "finished" and s.kind ~= "handin" then
		if s.kind == "door" then
			local w = D.wingFor(g, nil, t.wing) or D.nextWing(g)
			more[#more + 1] = D.tips(w and w.tips and w or g)[1]      -- (the way in, then what is done before the portal)
			more[#more + 1] = D.porchLine(R)
		end
		more[#more + 1] = D.readySummary(g)
	end
	-- (what lies in your bags comes first; then, with the key, that there is a second way in)
	out.more = D.two(D.leftOn(g, nil, R), more[1], out.preview and g.side and not (R.door and R.door.side) and D.hasKey(g) and "You can use the side door too: see the dungeon's page.", more[2], more[3])
	if R.skipped > 0 then out.back = true end
	return out
end

-- The hover of the card's step while a dungeon is on it: what it is, and what the quests it is for ask. (It told the
-- zone's step before: Dec 31.)
function D.stepTip(b, c)
	b.title(c.name)
	b.line((c.text:gsub("%.$", "")) .. ".")
	local t = NR.tabs and NR.tabs.dungeon()
	local g = t and t.g or here
	local e = c.pickup and (c.pickup.e or c.pickup.p)
	local ask = e and D.task(e)
	if ask then b.line(ask, "quiet") end
	local wants = c.stop and g and D.wants(g, c.stop) or {}
	for _, x in ipairs(#wants > 0 and questsOf(g) or {}) do
		local say = among(wants, x.name) and NR.side.has(x.q) and D.task(x)
		if say then b.line(x.name .. ": " .. say, "quiet") end
	end
	if c.optionalSkip then b.line("No quest of yours needs this one.", "quiet") end
end

-- One that starts from what somebody drops, not from a person: who drops it, and what it is. (Itharius hands you his own.)
function D.fromDrop(e)
	if e and e.item and e.drops and not e.giver and e.drops ~= e.to then return e.drops, e.itemName or "it" end
end
-- Quests in your log whose work is out here, right before the portal (the miners in front of the Deadmines), or nil.
function D.porchLine(R)
	local names = {}
	for _, e in ipairs(R.carried) do if e.porch and not isReady(e.q, e) then names[#names + 1] = e.name end end
	return names[1] and D.full("Do first, before the portal: " .. D.few(names)) or nil
end
-- What starts a quest and lies in your bags, or on the one you just killed: the words went with him, when they were
-- needed. `last`: every stop is behind you, so every one of them counts. No `r`: only what is in your bags.
-- Gives the line, and the quest's name when what starts it is in your bags.
function D.leftOn(g, r, R, last)
	if not NR.opt("dungeonPickups") then return nil end
	local line, stops = nil, r and D.way(wingNow(g, r), r) or {}
	local _, at = span(stops, r or {})
	for _, o in ipairs(R.d and R.d.open or {}) do
		local e = o.e
		if e.src == "drop" and e.item and not o.log and not e.srcIn and not e.unsure then
			if count(e.item) > 0 then return D.full(("Click %s in your bags: it starts %s"):format(e.itemName or "what you found", e.name)), e.name end
			for i, st in ipairs(line and {} or stops) do
				if (last or i == at) and st.enc and r.killed[st.enc] and among(e.srcSt, st.id) then line = D.full(("Did you loot %s? It starts %s"):format(e.itemName or st.name, e.name)) break end
			end
		end
	end
	return line
end

-- "Also in here: Daewyn Songblade has Fallen in the Fen." The quests you can still take from people inside who stand at
-- no stop of the guide, one line; or nil. (The way through named nobody but bosses: Dec 31.)
function D.folk(R, g)
	if not NR.opt("dungeonPickups") then return nil end
	local by, order = {}, {}
	for _, o in ipairs(R.d and R.d.open or {}) do
		local e = o.e
		if not o.log and e.src == "inside" and not e.srcIn and not (e.srcSt and #e.srcSt > 0) and e.giver and not e.unsure and not e.rep and ofWing(wingNow(g, run()), e) then
			if not by[e.giver] then by[e.giver] = {} order[#order + 1] = e.giver end
			table.insert(by[e.giver], e.name)
		end
	end
	if #order == 0 then return nil end
	if #order == 1 then return ("Also in here: %s has %s."):format(order[1], D.listed(by[order[1]])) end
	return ("Also in here, with quests: %s."):format(#order > 3 and ("%s and %d more"):format(table.concat(order, ", ", 1, 2), #order - 2) or D.listed(order))
end

-- The rares between you and stop number `to` (no number: all that are left): no step, but worth a look.
local function raresAhead(w, r, g, to)
	local stops = D.way(w, r)
	local _, last = span(stops, r)
	local names, two = {}, false
	for i = last + 1, (to or #stops + 1) - 1 do
		local st = stops[i]
		if st.kind == "rare" and st.name and not D.passed(st, r) and not among(r.aside, st.id) and not leads(g, st) then
			names[#names + 1] = st.name
			two = two or st.name:find(" & ", 1, true) ~= nil
		end
	end
	if #names == 0 then return nil end
	return ("Look out for %s, %s that may not be up."):format(D.listed(names), (two or #names > 1) and "rares" or "a rare")
end
-- The first stop you walked past that a quest of yours asks for, and the quest: your group may still turn back.
local function walkedPast(w, r, g)
	local stops = D.way(w, r)
	local _, last = span(stops, r)
	for i = 1, last do
		local st = stops[i]
		local needs = not D.passed(st, r) and not among(r.aside, st.id) and D.wants(g, st)
		if needs then return st.name, D.listed(needs) end
	end
end
-- The bosses your group walked past and left standing: "Bael'Gar, Lord Incendius and 3 more", or nil.
local function left(w, r)
	local stops = D.way(w, r)
	local first, last = span(stops, r)
	local names, n = {}, 0
	for i, st in ipairs(stops) do
		if standing(st, i, first, last, r) then
			n = n + 1
			if n <= 3 then names[n] = st.name end
		end
	end
	if n == 0 then return nil end
	if n > 3 then names[3] = nil return ("%s and %d more"):format(table.concat(names, ", "), n - 2) end
	return D.listed(names)
end

-- What the card shows for the dungeon tab: { name, text, i, n, stop, quest, more } or nil. Inside the
-- dungeon it is the next stop; from outside, the way in. On the Road tab, nothing: the road shows.
function D.cardStop()
	local T = NR.tabs
	local t = T and T.dungeon()
	if T and not t then return nil end
	if t and t.g ~= here then return D.preview(t) end
	if not here then return nil end
	local r = run()
	local g, w = here, wingNow(here, r)
	local i, st, behind = D.nextStop(w, r, g)
	local tab = t or { g = g, d = D.entryOf(g) or { id = g.journal, name = g.name, open = {}, later = {} } }
	local R = D.route(tab)
	local S = D.steps(tab, R)
	-- quests that are done and handed in to somebody in here
	local within = {}
	for k = 1, math.min(1, #R.handIn) do within[k] = ("%s to %s%s"):format(R.handIn[k].name, R.handIn[k].to or "the NPC who takes it", type(R.handIn[k].toIn) == "string" and (" in " .. R.handIn[k].toIn) or "") end
	within = within[1] and "Hand in, inside: " .. within[1] .. (#R.handIn > 1 and (" and %d more"):format(#R.handIn - 1) or "") .. "." or nil
	local back = r.aside and #r.aside > 0 or nil
	if not st then
		-- the way through is done: what is not, what you may have left lying, and what you carry that is done is handed in next
		local undone, wing, hand, how = {}, nil, nil, nil
		for _, e in ipairs(R.carried) do
			if ofWing(g.wings and w, e) and (e.st or e.inn or e.many or e.porch) and not isReady(e.q, e) then
				undone[#undone + 1] = e.name
				for _, id in ipairs(not how and e.st or {}) do      -- somebody it needs, still standing: that is what to do now
					local st = stopsOf(g)[id]
					if st and st.name and st.enc and st.kind ~= "rare" and not D.passed(st, r) then how = ("%s is still up, for %s"):format(st.name, e.name) break end
				end
			end
		end
		how = undone[1] and D.full(how or (#undone > 1 and "Finish them in here, or leave: they stay in your log" or "Finish it in here, or leave: it stays in your log"))
		local onto = g.wings and not S.w and D.nextWing(g, r)
		if onto then
			local a, b = w.door, onto.door
			wing = ("Next wing: %s. %s"):format(onto.name:gsub("^.-: ", ""), a and b and a.map == b.map and a.x == b.x and a.y == b.y and "It is behind the same entrance." or "Go out, and follow the arrow to its door.")
		end
		local h = R.hand[1]
		if h then hand = ("Hand in: %s to %s%s%s."):format(h.name, h.giver or "the NPC who takes it", h.zone and (" in " .. h.zone) or "", #R.hand > 1 and (" and %d more"):format(#R.hand - 1) or "") end
		local up = left(w, r)
		-- (what can only be done in here comes first; two lines at most)
		local more = D.two(D.leftOn(g, r, R, true), within, undone[1] and D.full("Not done yet: " .. D.few(undone)), wing, how, hand, up and ("Still up: %s."):format(up), raresAhead(w, r, g))
		return { name = w.name or g.name, undone = undone[1] and true or nil, text = undone[1] and (onto and "That was this wing's last stop" or "That was the last stop") or onto and "This wing is done" or up and "That was the last stop. Good run." or "Every stop done. Good run.", i = S.at, n = S.n, done = true, more = more, back = back }
	end
	local needs = D.wants(g, st)            -- quests of yours need it: say so, and it is no longer one to walk past
	local quest = needs and needs[1]
	local who = needs and D.listed(needs)
	local soft = optional(st)
	local what
	local hands = D.handsAt(g, st)
	local starts = NR.opt("dungeonPickups") and D.startsAt(g, st) or {}
	local lying, held = D.leftOn(g, r, R)
	for k = #starts, 1, -1 do if starts[k] == held then table.remove(starts, k) end end      -- (in your bags already: said once)
	if st.trade then what = "She teaches your craft: train with her while you're here"
	elseif st.kind == "talk" then
		what = #hands > 0 and ("Hand in %s here"):format(D.listed(hands)) or who and ("Speak with them, for " .. who)
			or #starts > 0 and "They have a quest for you" or "Speak with them"
	elseif st.only then what = who and ("Called by your quest, for " .. who) or "Called by your quest"
	elseif behind and not who and D.bars(w, r, st) then what = "Still up. The way on stays shut until it is dead"
	elseif behind then what = who and ("Still up, behind you. Needed for " .. who) or "Still up, behind you. Skip it if you're done"
	elseif st.kind == "rare" then what = who and ("A rare, needed for %s. It may not be up"):format(who) or "A rare. It may not be up; move on if not"
	elseif soft and st.enc then what = who and ("Optional boss, needed for " .. who) or "Optional boss. Safe to skip"
	elseif st.kind == "boss" and st.enc then what = who and ("Next boss, for " .. who) or "Next boss"
	else what = who and ("For " .. who) or st.kind == "quest" and "Quest goal here" or #starts > 0 and (D.dropsAt(g, st) and "They drop something that starts a quest" or "They have a quest for you") or "On the way" end
	-- then two lines at most: what you may have left lying, a friend's word, whom you walked past, what you pick up or
	-- hand in in here, your work off the main path (as you walk in: no boss calls it to mind), who else has a quest, a rare, what comes next
	local list, after = D.ahead(w, r, g), {}
	for k = 2, math.min(3, #list) do after[k - 1] = list[k].name or "On the way" end
	local missed, wanted
	if not behind then missed, wanted = walkedPast(w, r, g) end      -- (two answers: "for nil" came of keeping one)
	local roam = next(r.killed) == nil and D.roamers(g, true) or {}
	local more = D.two(lying, D.sayAt(g, w, st), missed and D.full(("Walked past: %s, for %s"):format(missed, wanted)),
		#starts > 0 and D.full("Pick up here: " .. D.few(starts)), #hands == 0 and within, roam[1] and D.full((#roam > 1 and "Quests" or "A quest") .. " off the main path: " .. D.few(roam)),
		D.folk(R, g), not behind and raresAhead(w, r, g, i), #after > 0 and D.full("Then: " .. D.few(after)))
	return {
		name = st.name or what, text = what, i = S.at, n = S.n, stop = st, quest = quest,
		more = more, unsure = st.ok == false and not st.seen, skip = st.id ~= nil or nil, back = back,
		optionalNeed = soft and who ~= nil or nil, optionalSkip = soft and not who or nil,
	}
end

-- The arrow points at the next stop on the floor map, when it has a spot there.
local aimed = false
function D.aim()
	local A = NR.arrow
	if not (A and A.detour) then return end
	local c = here and D.cardStop()
	local st = c and c.stop
	if st and st.floor and st.x and st.y then
		aimed = true
		if NR.side then NR.side.door = nil end        -- you are through the door: that trip is done
		A.detour({ st.floor, st.x, st.y }, st.name)
	elseif aimed then
		aimed = false
		if not D.tripOf then A.detour(nil) end        -- unless you came out with a trip on (a hand-in)
	end
end

local function redraw()
	if NR.window and NR.window.draw then NR.window.draw() end
	if NR.book and NR.book.isOpen and NR.book.isOpen("dungeons") then NR.book.redraw() end
end

-- What this run earned so far: XP counted as it comes (levels crossed included), so walking
-- out can say it once. Only while inside a guided dungeon; one number, no tables.
local function earned()
	local r = here and NakisRoadChar and NakisRoadChar.dungeonRun
	if not (r and r.id == hereId and UnitXP and UnitXPMax) then return end
	local x, m, lv = UnitXP("player") or 0, UnitXPMax("player") or 0, UnitLevel("player") or 1
	if r.x and r.lv then
		if lv > r.lv then r.gain = (r.gain or 0) + math.max(0, (r.max or 0) - r.x) + x
		else r.gain = (r.gain or 0) + math.max(0, x - r.x) end
	end
	r.x, r.max, r.lv = x, m, lv
end
NR.on("PLAYER_XP_UPDATE", earned)
D.earned = earned

-- Walking out: one note of what the run gave you ("Shadowfang Keep: 12,400 XP, level 26").
-- Said alive only (a ghost walking back in is mid-run), and Quiet keeps it to itself.
function D.runNote(g, r)
	if not (g and r and (r.gain or 0) > 0) then return nil end
	local lv = UnitLevel and UnitLevel("player") or 1
	local text = ("%s: %s XP"):format(g.name or "That run", big(math.floor(r.gain)))
	if r.lv0 and lv > r.lv0 then text = text .. (", level %d"):format(lv) end
	return text
end

-- How long a run really took you, kept per character by the dungeon (or wing) key for the offer's "about
-- N min" (D.runMinutes): learned when you walk out with at least half of its bosses down. A wing is the one
-- most of the run's kills were in. Your last two runs, averaged.
D.LONGEST = 4 * 3600      -- seconds: anything over this is a night's sleep in between, not a run
function D.learnTime(g, r)
	if not (g and r and r.t0 and r.left and r.left > r.t0) or r.timed or r.left - r.t0 > D.LONGEST then return nil end
	local best, bestN, bestOf
	for _, w in ipairs(g.wings or { g }) do
		local n, of = 0, 0
		for _, st in ipairs(w.stops or {}) do
			if st.enc then
				of = of + 1
				if r.killed[st.enc] then n = n + 1 end
			end
		end
		if n > 0 and (not bestN or n > bestN) then best, bestN, bestOf = w, n, of end
	end
	local key = best and (best.key or g.key)
	if not key or bestN * 2 < bestOf then return nil end
	r.timed = true
	NakisRoadChar.dungeonTime = NakisRoadChar.dungeonTime or {}
	local secs, old = r.left - r.t0, NakisRoadChar.dungeonTime[key]
	NakisRoadChar.dungeonTime[key] = old and old <= D.LONGEST and math.floor((old + secs) / 2 + 0.5) or secs
	return key
end

-- Out of a dungeon. With quests you finished in there: the hand-ins, nearest first. Nothing to hand in, and its tab
-- is one you opened yourself: every stop done, or half an hour gone by, back to the route; else the card shows the way in again and the arrow
-- goes with it. A ghost is still on the run (it walks back in): all of this waits until you are alive, and only counts
-- if you are still out here then (a spirit healer, a friend at the door).
D.fell = nil            -- { guide, key }: you died in there and are out as a ghost (kept with the run as `fell`, for a /reload)
local function outside(g, id)
	local T = NR.tabs
	D.homeward = nil
	if T and T.leave then T.leave(id) end
	local t = T and T.dungeon and T.dungeon()
	if D.owed(id, not t) then
		if t then
			if D.tripOf ~= t.g or not D.hand then D.setOff(t) end
		elseif NR.guide and NR.guide.weaveNearest then
			NR.guide.weaveNearest()
		end
		return
	end
	if t and t.g == g then
		local stand = D.stand(id)
		if stand == "over" or stand == "late" then D.stepBack(g) else D.setOff(t, true) end
	elseif t then D.setOff(t, true) end      -- (another dungeon's tab is in front: the arrow goes back to its step)
end
D.outside = outside
local function ghost() return UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") or false end
local function alive()
	if D.fell then C_Timer.After(1, function()
		local d = D.fell
		if not d or here or ghost() then return end
		D.fell = nil
		local r = runOf(d[2])
		if r then r.fell = nil end
		outside(d[1], d[2])
		redraw()
	end) end
end
NR.on("PLAYER_ALIVE", alive)
NR.on("PLAYER_UNGHOST", alive)

function D.refresh()
	local was = hereId
	local wasG = here
	D.find()
	local gone = was and hereId ~= was      -- out in the world, or straight on into another one (Blackrock Depths to Molten Core)
	local r = NakisRoadChar and NakisRoadChar.dungeonRun
	if gone and r and r.id == was then
		r.left, r.gaveUp = time and time() or 0, nil
		D.noteWings(wasG, r)
		D.learnTime(wasG, r)
		local alive = not (UnitIsDeadOrGhost and UnitIsDeadOrGhost("player"))
		local note = alive and not NR.opt("quiet") and D.runNote(wasG, r)
		if note then
			G.note(note)
			r.gain, r.lv0, r.x = 0, UnitLevel and UnitLevel("player") or 1, nil      -- said: a run back in counts afresh
		end
	end
	-- walking in opens the dungeon's tab on the card, walking out closes it again
	if NR.tabs then
		if gone and hereId then NR.tabs.leave(was) end
		if hereId and hereId ~= was then
			intoWing(here, run())
			D.leave(nil, hereId)                 -- through the door: the trip to it (or to the givers) is done
			NR.tabs.enter(hereId)
			cameBy(here, run())
		end
	end
	if here then
		D.fell = nil
		local now = run()
		now.fell = nil
		D.settled(now)
		earned()
	end
	D.aim()
	if wasG and not here then
		if ghost() then
			D.fell = { wasG, was }
			if r and r.id == was then r.fell = true end
			local t = NR.tabs and NR.tabs.dungeon and NR.tabs.dungeon()
			if t and t.g == wasG then D.setOff(t, true) end
		else outside(wasG, was) end
	end
	redraw()
end

local soon = false
local function refreshSoon()
	if soon then return end
	soon = true
	C_Timer.After(0.3, function() soon = false D.refresh() end)
end

local function killed(enc, name)
	if not (here and enc) then return end
	-- by the fight's number; one we do not know (the game gives a fight a new one now and then) by the boss's name
	local word = type(name) == "string" and not (issecretvalue and issecretvalue(name)) and plain(name) or ""
	local mine, same
	for _, w in ipairs(here.wings or { here }) do
		for _, st in ipairs(w.stops or {}) do
			if st.enc == enc then mine = st elseif word ~= "" and plain(st.name) == word then same = st end
		end
	end
	if not (mine or same) then return end
	local r, now = run(), time and time() or 0
	if not mine then
		enc = same.enc
		if not enc then
			r.met = r.met or {}
			r.met[same.id] = true
			return D.refresh()
		end
	end
	-- the same boss down again: this is another run (a kill is told twice within a moment, by two events)
	if r.killed[enc] and now - (r.at and r.at[enc] or now) > 60 then
		r.left = 0
		r = run()
	end
	local trip = here.wings and tripOf(hereId)
	for _, w in ipairs(here.wings or {}) do for _, st in ipairs(w.stops or {}) do if st.enc == enc then      -- (that is the wing you are in)
		r.wing = w.key
		if trip and trip.wings and trip.wings[w.key] ~= (r.t0 or 1) then trip.wings[w.key] = nil end      -- (behind you from an earlier run: you do it again)
	end end end
	r.at = r.at or {}
	if not r.killed[enc] then r.at[enc] = now end
	r.killed[enc] = true
	D.refresh()
end

NR.on("PLAYER_ENTERING_WORLD", function()
	D.refresh()
	local woke = nil
	if not D.resumed and not here then
		local r, long = NakisRoadChar and NakisRoadChar.dungeonRun, NakisRoadChar and NakisRoadChar.dungeonTime
		if r and not r.left then
			closeRun(r.last or r.t0 or 0)
			woke = guides()[r.id]
			if woke then D.noteWings(woke, r) end
		elseif r and r.fell then      -- (a ghost still, after a /reload: back in through the door. Alive again: out of it)
			if ghost() then D.fell = guides()[r.id] and { guides()[r.id], r.id } or nil else r.fell, woke = nil, guides()[r.id] end
		end
		for k, secs in pairs(long or {}) do if secs > D.LONGEST then long[k] = nil end end
		-- What walking out does, a moment later: the quest log is filled by then. (It offered the dungeon all over again,
		-- with your route paused, even after the last boss: Dec 31.)
		if woke then C_Timer.After(2, function()
			if here then return end
			outside(woke, r.id)
			redraw()
		end) end
	end
	-- a dungeon's tab still open from last time: its trip picks up where it was, once
	if not D.resumed then
		D.resumed = true
		local T = NR.tabs
		local t = T and T.dungeon and T.dungeon()
		local S = NR.side
		if t and t.g ~= here and t.g ~= woke and S and #(S.queue or {}) == 0 and not S.door then D.setOff(t) end
	end
end)
NR.on("ZONE_CHANGED_NEW_AREA", refreshSoon)
-- "Deadmines has been reset.": the game's own line, whatever the language
NR.on("CHAT_MSG_SYSTEM", function(msg)
	local r = NakisRoadChar and NakisRoadChar.dungeonRun
	if not r or here or r.left == 0 or type(INSTANCE_RESET_SUCCESS) ~= "string" then return end
	if type(msg) ~= "string" or issecretvalue and issecretvalue(msg) then return end
	for _, pat in ipairs(NR.readBack(INSTANCE_RESET_SUCCESS, 1)) do
		if msg:find(pat) then closeRun(0) return end
	end
end)
NR.on("ENCOUNTER_END", function(enc, name, _, _, success) if success == 1 then killed(enc, name) end end)
NR.on("BOSS_KILL", killed)
-- Somebody to speak with on the way through (Old Ironbark, who breaks the door to Alzzin): once you have, and hold
-- the quests they had for you, that stop is behind you. Not before their time: a word with him while the ones he
-- waits for still stand changes nothing.
local function settled(r)
	for id in pairs(r.spoke or {}) do
		local st = stopsOf(here)[id]
		if not st or #D.startsAt(here, st) + #D.handsAt(here, st) == 0 then
			r.met = r.met or {}
			r.met[id], r.spoke[id] = true, nil
		end
	end
end
D.settled = settled
-- Every creature in there carries the number of the copy of the dungeon it stands in. Another number than before: a
-- fresh copy with everybody alive again (a new group, or a reset nobody told us of: Dec 31).
local function sameCopy(guid)
	if type(guid) ~= "string" or issecretvalue and issecretvalue(guid) then return nil end
	local copy = guid:match("^Creature%-%d+%-%d+%-%d+%-(%d+)%-")
	local r = copy and run()
	if not r then return guid end
	if r.copy and r.copy ~= copy and (next(r.killed) or r.met) then
		r.left = 0
		run().copy = copy
		D.refresh()
	else r.copy = copy end
	return guid
end
NR.on("PLAYER_TARGET_CHANGED", function() if here and UnitGUID then sameCopy(UnitGUID("target")) end end)
local function spoke()
	if not here then return end
	local guid = sameCopy(UnitGUID and UnitGUID("npc"))
	if not guid then return end
	local npc = tonumber(guid:match("%-(%d+)%-%x+$"))
	local r = npc and run()
	for id, st in pairs(npc and stopsOf(here) or {}) do
		if among(st.talk, npc) then
			local ready = true
			for _, a in ipairs(st.after or {}) do local x = stopsOf(here)[a] if x and not D.passed(x, r) then ready = false end end
			if ready then r.spoke = r.spoke or {} r.spoke[id] = true refreshSoon() end
		end
	end
end
-- (somebody with a single quest shows it at once, without a word before it)
for _, ev in ipairs({ "GOSSIP_SHOW", "QUEST_GREETING", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE" }) do NR.on(ev, spoke) end
-- What a trip's steps can move on: which quests you hold, which are done, how many goals each has and how many of
-- those are met. One number out of them all, no tables of our own.
-- A goal that only counts up (3 of 8) moves nothing.
local function logKey()
	local QL = NR.questLog
	if not (QL.GetNumQuestLogEntries and QL.GetInfo) then return nil end
	local key = 1
	for i = 1, QL.GetNumQuestLogEntries() or 0 do
		local info = QL.GetInfo(i)
		local q = info and not info.isHeader and info.questID
		if q then
			local goals, met = QL.GetQuestObjectives and QL.GetQuestObjectives(q), 0
			for _, o in ipairs(goals or {}) do if NR.tips.read(o.finished) then met = met + 1 end end
			key = (key * 31 + q) % 2147483647
			key = (key * 31 + (isDone(q) and 1 or 0) + 2 * met + 64 * (goals and #goals or 0)) % 2147483647
		end
	end
	return key
end
local lastLog
NR.onBatch("quests", function()
	if here then lastLog = nil refreshSoon()
	elseif D.tripOf then                            -- out in the world with a tab's trip on: a quest done moves it on
		local key = logKey()
		if key and key == lastLog then return end
		lastLog = key
		D.drive()
	else lastLog = nil end                          -- (the next trip looks for itself, whatever the log said before)
end)

-- ---------------------------------------------------------------- the page
-- Three grades for a stop: we stood there ourselves (ok), players fought the boss at that spot
-- (seen), or neither: "Not tested yet", a touch dimmer with a small hollow ring.
local NOT_WALKED = "Not tested yet"
local NOT_WALKED_MORE = "This one hasn't been played with Embertrace yet, so some spots may be off."
local SEEN_MORE = "Players fought it at this spot. Nobody has run it with Embertrace yet."
local KEY_MORE = "From the original game. Not checked on Forever yet."
D.NOT_WALKED = NOT_WALKED

-- A guide's stops by their id ("deadmines:3"), across its wings.
local stopCache = setmetatable({}, { __mode = "k" })
function stopsOf(g)
	local c = stopCache[g]
	if not c then
		c = {}
		for _, w in ipairs(g.wings or { g }) do
			for _, st in ipairs(w.stops or {}) do if st.id then c[st.id] = st end end
		end
		stopCache[g] = c
	end
	return c
end

-- "A", "A and B", "A, B and C".
local function listed(t)
	if #t == 0 then return nil end
	if #t == 1 then return t[1] end
	return table.concat(t, ", ", 1, #t - 1) .. " and " .. t[#t]
end
D.listed = listed
-- A sentence closed with a full stop, unless it ends in its own mark ("Oh Brother..." had four, "Princess Must Die!" two).
function D.full(text) return text:find("[.!?]|?r?$") and text or text .. "." end
-- Names for one line of the card: as many as fit in about sixty letters, then "and 2 more".
function D.few(names)
	local out, long = {}, 0
	for i, n in ipairs(names) do
		long = long + #n + 2
		if i > 1 and long > 62 then break end
		out[i] = n
	end
	return #out < #names and ("%s and %d more"):format(table.concat(out, ", "), #names - #out) or D.listed(out)
end
-- The card says what to do and "a line or two": the first two there are, the most pressing first.
function D.two(...)
	local out = {}
	for i = 1, select("#", ...) do
		local line = select(i, ...)
		if line and #out < 2 then out[#out + 1] = line end
	end
	return out
end
-- What a friend says is for you: from "Horde: " or "Alliance: " on it is for that side alone (they read each other's: Dec 31).
function D.sided(text)
	local mine = UnitFactionGroup and UnitFactionGroup("player")
	for _, side in ipairs(text and { "Horde", "Alliance" } or {}) do
		local tail, rest = text:match("^(.-)%f[%a]" .. side .. ": (.+)$")
		if tail and side == mine then return tail .. rest:sub(1, 1):upper() .. rest:sub(2) end
		if tail then tail = tail:gsub("%s+$", "") return tail ~= "" and tail or nil end
	end
	return text
end

local function stopNames(ids, g)
	local by, out = stopsOf(g), {}
	for _, id in ipairs(ids or {}) do
		local st = by[id]
		if st and st.name then out[#out + 1] = st.name end
	end
	return listed(out)
end

-- Everything we know about one dungeon quest, as the lines of its hover: who gives it, where
-- its work is, who takes it. Each fact from questdb; nothing here is a guess.
function D.about(e, g)
	local out = {}
	local where = e.srcIn and ("in " .. e.srcIn) or "inside"
	if e.src == "drop" and e.srcGuess then
		out[#out + 1] = ("No quest giver found. It most likely starts from %s, %s."):format(e.itemName or "an item", e.drops and ("which %s has, %s"):format(e.drops, where) or ("found " .. where))
	elseif e.src == "drop" then
		out[#out + 1] = ("It starts from %s, %s."):format(e.itemName or "an item", e.drops and ("which %s has, %s"):format(e.drops, where) or ("found " .. where))
	elseif e.src == "inside" then
		out[#out + 1] = ("%s gives it, %s."):format(e.giver or "Someone", where)
	elseif e.at and e.item and not e.giver then
		out[#out + 1] = ("It starts from %s%s, in %s."):format(e.itemName or "an item", e.drops and (", dropped by " .. e.drops) or "", e.zone or "the world")
	elseif e.at then
		out[#out + 1] = ("%s gives it, in %s."):format(e.giver or "Someone", e.zone or "the world")
	elseif e.giver then
		out[#out + 1] = ("%s gives it. I don't know where they are yet."):format(e.giver)
	elseif e.itemName then
		out[#out + 1] = ("It starts from %s. I don't know who has it yet."):format(e.itemName)
	else
		out[#out + 1] = "I don't know who gives it yet."
	end
	local side = (UnitFactionGroup and UnitFactionGroup("player") or ""):sub(1, 1)
	for _, q in ipairs(leadOf(e, side) or {}) do     -- a way in: the quest that sends you to its giver
		local p = preOf(q)
		if p and mine(p) and not NR.side.did(q) then
			out[#out + 1] = ("%s leads you there%s. You can skip it."):format(p.name, D.givenBy(p))
			break
		end
	end
	local at = stopNames(e.st, g)
	if at then
		out[#out + 1] = ("Where to do it: %s."):format(at)
		if e.inn then out[#out + 1] = "Some of it is inside, away from the bosses." end
	elseif e.many then
		out[#out + 1] = "Most of the bosses drop what you need."
	elseif e.inn then
		out[#out + 1] = "You do it inside, away from the bosses."
	end
	if e.porch then if not (e.hint and e.hint:find("before the portal", 1, true)) then out[#out + 1] = "You do it at the entrance, before the portal." end
	elseif e.out then out[#out + 1] = (at or e.inn) and "Part of it is out in the world, not inside." or "You do it out in the world, not inside." end
	if e.more then out[#out + 1] = ("It also sends you into %s."):format(listed(e.more)) end
	if e.to then
		out[#out + 1] = e.toIn and ("Hand it in to %s, %s."):format(e.to, type(e.toIn) == "string" and ("in " .. e.toIn) or "inside")
			or (e.toZone and ("Hand it in to %s in %s."):format(e.to, e.toZone)) or ("Hand it in to %s."):format(e.to)
	end
	if e.hint then out[#out + 1] = e.hint end                    -- a how-to note (questdb/hints), from players' notes
	if e.rep then out[#out + 1] = "You can do it again." end
	if e.unsure then out[#out + 1] = "I don't know much about this one yet, so details may be off." end
	return table.concat(out, "\n")
end

-- What a quest asks, in the game's words (questdb's objective text, through Data/Side.lua's
-- `task`), with $N, $C and $R filled in as the game would: your name, class and race. The quest database
-- has a bare counter for a few ("0/6 Dalaran Summoner slain"): that reads "6 Dalaran Summoner slain."
function D.task(e)
	local t = e and e.task
	if not t or t == "" then return nil end
	local name = UnitName and UnitName("player") or "you"
	local class = UnitClass and UnitClass("player") or "adventurer"
	local race = UnitRace and UnitRace("player") or "adventurer"
	t = t:gsub("0/(%d+) ([^\n]+)", function(n, what) return (n == "1" and "" or n .. " ") .. what .. "." end):gsub("\n+", " ")
	-- (the quest text's own marks: a new line, and words for him or her)
	t = t:gsub("%s*%$[Bb]%s*", " "):gsub("%$[Gg]%s*([^:;$]*):([^;$]*);", UnitSex and UnitSex("player") == 3 and "%2" or "%1")
	t = t:gsub("%$[Nn]", function() return name end):gsub("%$[Cc]", function() return class:lower() end):gsub("%$[Rr]", function() return race end)
	return (t:gsub("([%w%)])%s*$", "%1."))      -- (some end without a full stop, and more words follow: "... Force Hand it in to ...")
end

-- Do the quest's own words already say who takes it and where ("... to Baros Alexston in Stormwind.")?
-- Then "Hand it in to ..." is not said again right after them. Only a plain "to" or "with" before the name
-- counts: "Escort Willix out of ..." and "what happened to Ardin" name who takes it, but not that you hand it
-- in there. Two capitals are named for the zone they sit in, where some of their people are marked.
local CAPITAL = { ["Dun Morogh"] = "Ironforge", ["Teldrassil"] = "Darnassus" }
function D.saysTaker(task, to, zone)
	if not (task and to) then return false end
	local at, named = task:find(to, 1, true), false
	while at and not named do
		local before = task:sub(1, at - 1):gsub(" the $", " ")
		named = (before:find(" with $") or (before:find(" to $") and not before:find(" happened to $"))) and true or false
		at = task:find(to, at + 1, true)
	end
	if not named then return false end
	local short = zone and zone:gsub("^The ", ""):gsub(" City$", "")
	return not short or task:find(short, 1, true) ~= nil or (CAPITAL[zone] and task:find(CAPITAL[zone], 1, true) ~= nil) or false
end

-- The words written out under a quest's name on the dungeon page:
-- what it asks, then where its work is and who takes it.
-- `about` is D.about's lines; its first (who gives it) is already on the quest's own line,
-- unless `whole` (a quest that opens later, whose line says when instead).
function D.writtenOut(e, about, whole)
	local out = {}
	out[#out + 1] = D.task(e)
	local first = not whole
	local said = not e.toIn and D.saysTaker(out[1], e.to, e.toZone)
	for l in (about or ""):gmatch("[^\n]+") do
		if not first and not (said and l:find("^Hand it in to ")) then out[#out + 1] = l end
		first = false
	end
	if #out == 0 then return nil end
	return table.concat(out, " ")
end

-- Where an earlier quest starts, as words for "from ...": "Gryan Stoutmantle in Westfall", "inside
-- Blackrock Depths", "an item that Edwin VanCleef drops, inside The Deadmines". nil when nothing is known.
function D.startOf(p)
	local where
	if p.inside then
		where = type(p.inside) == "string" and ("inside " .. p.inside) or "inside the dungeon"
	elseif p.zone then
		where = "in " .. p.zone
	end
	local who = p.giver
	if p.drops then who = (p.itemName and (p.itemName .. ", dropped by ") or "dropped by ") .. p.drops end
	if who and where then return who .. " " .. where end
	return who or where
end

-- ": from Gryan Stoutmantle in Westfall" for a lead-in line, or "".
function D.givenBy(p)
	local from = D.startOf(p)
	return from and (": from " .. from) or ""
end

-- A quest that opens later: how far along its chain you are, and the next quest of it.
--   returns "2 of 6 earlier quests done", "Next: Name, from Giver in Zone." (either may be nil)
-- Only the quests you can take count (one per class, one of a pair of rivals).
function D.chain(e, side)
	local chain = chainOf(e, side)
	if not chain or #chain == 0 then return nil end
	local done, total, nextQ = 0, 0, nil
	for _, q in ipairs(chain) do
		local p = preOf(q)
		if not p or mine(p) then
			total = total + 1
			if chainDid(q, p) then done = done + 1 elseif not nextQ then nextQ = q end
		end
	end
	if total == 0 then return nil end
	local words = (total == 1) and "after 1 earlier quest" or ("%d of %d earlier quests done"):format(done, total)
	local p = nextQ and preOf(nextQ)
	local more
	if p then
		more = ("Next: %s"):format(p.name)
		local from = D.startOf(p)
		if from then more = more .. ", from " .. from end
		more = more .. "."
		if (p.min or 1) > (UnitLevel("player") or 1) then more = more .. (" It opens at level %d."):format(p.min) end
	end
	return words, more
end

-- The way to a locked quest: each quest of its chain still to do, in order, with who gives it and where
-- ("The Defias Brotherhood (Gryan Stoutmantle, Westfall), then ..."), or nil when nothing is left.
function D.chainWay(e, side, most)
	local chain = chainOf(e, side)
	if not chain then return nil end
	local level = UnitLevel and UnitLevel("player") or 1
	local out = {}
	for _, q in ipairs(chain) do
		local p = preOf(q)
		if p and mine(p) and not chainDid(q, p) then
			local bits = {}
			local from = (p.drops and D.startOf(p)) or (p.giver and p.zone and (p.giver .. ", " .. p.zone))
				or (p.giver and p.inside and (p.giver .. ", " .. (type(p.inside) == "string" and p.inside or "inside"))) or p.giver or p.zone
				or (p.inside and (type(p.inside) == "string" and ("inside " .. p.inside) or "inside"))
			if from then bits[#bits + 1] = from end
			if p.alsoIn then bits[#bits + 1] = "or in " .. listed(p.alsoIn) end
			if (p.min or 1) > level then bits[#bits + 1] = ("level %d"):format(p.min) end
			out[#out + 1] = p.name .. (#bits > 0 and (" (" .. table.concat(bits, ", ") .. ")") or "") .. (chainHas(q, p) and " [in your log]" or "")
		end
	end
	if #out == 0 then return nil end
	if most and #out > most then
		local rest = #out - most
		for k = #out, most + 1, -1 do out[k] = nil end
		return "The way there: " .. table.concat(out, ", then ") .. (", and %d more."):format(rest)
	end
	return "The way there: " .. table.concat(out, ", then ") .. "."
end

-- The stories that go on out in the world after this dungeon's quests:
--
--   { { from = the dungeon quest, quests = { quest database entries still to do, in order }, open = the dungeon quest is done }, ... }
-- One that is all done, or not for you, is left out. Who gives each is read from the quest database.
function D.stories(d)
	local out = {}
	local after = NR.sideData and NR.sideData.after
	local list = after and NR.sideData.dungeon and NR.sideData.dungeon[d.id]
	if not (list and NR.qdb and NR.qdb.get) then return out end
	local S = NR.side
	local side = (UnitFactionGroup and UnitFactionGroup("player") or ""):sub(1, 1)
	local seen = {}
	for _, e in ipairs(list.quests or {}) do
		local ids = after[e.q]
		if ids and not seen[e.q] and (e.f == "B" or e.f == side) and mine(e) then
			seen[e.q] = true
			local left = {}
			for _, q in ipairs(ids) do
				local x = NR.qdb.get(q)
				if x and x.name and not S.did(q) and (not x.faction or x.faction == "B" or x.faction == side)
					and NR.qdb.forMe(x.cls, x.races, x.skill) then left[#left + 1] = x end
			end
			if #left > 0 then out[#out + 1] = { from = e, quests = left, open = S.did(e.q) } end
		end
	end
	return out
end

-- The detail pane's lines for a dungeon `d` (an entry of NR.side.allDungeons()) with guide
-- `g`, in the order you do it:
-- PICK UP the quests in the order the arrow walks them, GET IN (the door, what to bring),
-- INSIDE (what starts in there, then the bosses with what each is for), HAND IN (each taker with
-- what goes to them), where THE STORY GOES ON out in the world, and what OPENS LATER. Every quest line says more on hover and is written
-- out under its name. `dim` is the page's dim ink as a hex code. The pane scrolls, so nothing is
-- left out.
function D.lines(d, g, dim)
	local lines = {}
	local side = (UnitFactionGroup and UnitFactionGroup("player") or ""):sub(1, 1)
	local level = UnitLevel and UnitLevel("player") or 1
	local tab = { g = g, d = d, tab = tabOf(g) }
	local R = D.route(tab)
	local function lv(e) return (e.lv or 0) > 0 and e.lv or "" end
	local function quest(mark, e, meta, tone, more, whole)
		local about = D.about(e, g)
		local xp = D.xp(e.q)
		local tipMore = more or about
		-- (at your level, as the line under it says: it promised ten times as much)
		if xp and D.earning() then tipMore = (tipMore and (tipMore .. "\n") or "") .. ("Pays %s XP."):format(big(math.floor(xp * D.questShare(level, (e.lv or 0) > 0 and e.lv or level) + 0.5))) end
		-- and the rest of it in full: its chain in order, what it pays and its reward items
		return { mark, e.name .. (meta and ("  " .. dim .. meta .. "|r") or ""), lv(e), tone, tip = e.name, tipMore = tipMore, rows = 6,
			under = D.writtenOut(e, about, whole), also = { D.chainLine(e, d, side, whole), D.payLine and D.payLine(e, level) or nil }, pays = e.q }
	end
	-- a quest's line, and under it what the quest asks and the rest of its facts, written out (each
	-- fact wraps as far as it needs: nothing on a dungeon's page ends in "...")
	local function put(l)
		lines[#lines + 1] = l
		if l.under then lines[#lines + 1] = { sub = true, rows = 12, l.under } end
		for k = 1, 2 do
			local more = l.also and l.also[k]
			-- (the second is the pay line: the page asks whose it is, to show each reward's own box)
			if more then lines[#lines + 1] = { sub = true, rows = 12, more, pays = k == 2 and l.pays or nil } end
		end
	end
	-- each step wears its number, the one its card and the maps say; what is behind you wears its tick instead
	local nth, steps = {}, D.steps(tab, R).list
	for _, st in ipairs(steps) do nth[st.key] = st.n end
	-- what the stops are for: your quests that need a stop, and the ones that start at one
	local need, start = {}, {}
	local function at(into, ids, e)
		for _, id in ipairs(ids or {}) do
			into[id] = into[id] or {}
			into[id][#into[id] + 1] = e
		end
	end
	local before, within, under, pick = {}, {}, {}, {}
	-- the wing you do today: a dungeon with several asks first
	local focus = D.focusOf(g)
	if g.wings then
		lines[#lines + 1] = { head = "WHICH WING?" }
		local function choice(w)
			local on = focus == w or not focus and not w
			local lo, hi = w and w.lo, w and w.hi
			lines[#lines + 1] = { "travel", choice = on and "on" or "off", apart = true, (w and (w.name:gsub("^.-: ", "")) or "All of them") .. (lo and ("  " .. dim .. (lo == hi and ("Level %d"):format(lo) or ("Level %d to %d"):format(lo, hi)) .. "|r") or ""), "", on and "accent" or "text",
				tip = w and (w.name:gsub(": ", ", ", 1)) or "All of them", tipMore = on and "This is the one your trip is for." or w and "Click: only its quests, its door and its bosses." or "Click: every wing, one after the other.",
				fn = not on and function() D.pickWing(g, w and w.key) end or nil }
		end
		choice(nil)
		for _, w in ipairs(g.wings) do choice(w) end
	end
	for _, o in ipairs(d.open or {}) do if not focus or ofWing(focus, o.e) then
		local e = o.e
		at(need, e.st, e)
		at(start, e.srcSt, e)
		if e.src and not e.srcIn then
			local meta = o.log and "in your log" or (e.src == "drop" and ((e.srcGuess and "likely " or "") .. (e.drops and ("from " .. e.drops) or "from an item inside")))
				or (e.giver and (e.giver .. ", inside") or "inside")
			local l = quest(o.log and "done" or "pickup", e, meta, o.log and "good" or "next")
			-- (one that starts at a known stop stands under it: the discs behind Archaedas are not the first thing in there)
			local by = e.srcSt and #e.srcSt == 1 and e.srcSt[1]
			if by then under[by] = under[by] or {} table.insert(under[by], l) else within[#within + 1] = l end
		elseif e.src then
			-- it starts inside another dungeon: something to have before you go into this one
			local meta = o.log and "in your log" or ((e.src == "drop" and (e.drops and ("from " .. e.drops) or "from an item") or (e.giver or "someone")) .. ", in " .. e.srcIn)
			before[#before + 1] = quest(o.log and "done" or "pickup", e, meta, o.log and "good" or "next")
		elseif o.log then
			pick[#pick + 1] = quest("done", e, "in your log", "good")
		end
	end end
	-- 1. PICK UP: out in the world, in the order the arrow walks it
	for _, st in ipairs(R.pick) do
		if st.kind == "pickup" then
			local e = st.e
			local drops = D.fromDrop(e)
			local l = quest("pickup", e, (e.giver and (e.giver .. ", ") or drops and ("kill %s, "):format(drops) or "") .. (e.zone or ""), "next")
			-- (said once: a chain's own line names what comes after)
			local on = {}
			for _, n in ipairs(st.opens or {}) do if not (l.also[1] and l.also[1]:find(n, 1, true)) then on[#on + 1] = n end end
			if on[1] then l.under = (l.under and (l.under .. " ") or "") .. D.full("It leads on to " .. listed(on)) end
			l.num = nth["p" .. st.q]
			pick[#pick + 1] = l
		elseif st.kind == "work" then
			local ask = st.p and D.task(st.p)
			pick[#pick + 1] = { "pickup", (st.who and "Speak with " .. st.who .. ": " or "Finish: ") .. st.name .. "  " .. dim .. (st.zone or "") .. "|r", st.p and lv(st.p) or "", "next", num = nth["w" .. st.q],
				tip = st.name, tipMore = "It is in your log. " .. (st.run and ("It takes a run of %s first."):format(st.run) or (st.who and "They are in " or "Do it in ") .. (st.zone or "the field") .. ".") .. (ask and ("\n" .. ask) or ""),
				under = ask }
		else
			local drops, what = D.fromDrop(st.p)
			local from = (drops and ("kill %s, "):format(drops) or st.giver and (st.giver .. ", ") or "") .. (st.zone or "")
			local says = { drops and ("It starts from %s: click it in your bags."):format(what) or nil }
			local ask = st.p and D.task(st.p)
			if ask then says[#says + 1] = ask end
			says[#says + 1] = D.full((st.crumb and "It points you to the start of " or "It leads to ") .. listed(st.opens))
			if st.crumb then says[#says + 1] = "You can skip it." end
			pick[#pick + 1] = { "pickup", (st.crumb and "Optional: " or "Start: ") .. st.name .. "  " .. dim .. from .. "|r", st.p and lv(st.p) or "", "next", num = nth["p" .. st.q],
				tip = st.name, tipMore = (drops and ("Dropped by %s%s.\n%s"):format(drops, st.zone and (", in " .. st.zone) or "", table.concat(says, "\n")) or ("%s gives it%s.\n%s"):format(st.giver or "Someone", st.zone and (", in " .. st.zone) or "", table.concat(says, "\n"))),
				under = table.concat(says, " ") }
		end
	end
	-- an earlier part of a chain already in your log, and what it still asks (the card leaves this to the page)
	local listedAbove = {}                 -- (a quest of the dungeon's own that you hold has its row already)
	for _, o in ipairs(d.open or {}) do if o.log then listedAbove[o.e.q] = true end end
	for _, mid in ipairs(R.mid) do
		local p = mid.p
		if p and not mid.work and not listedAbove[mid.q] then
			local leads = {}
			for _, n in ipairs(mid.opens or {}) do if n ~= p.name then leads[#leads + 1] = n end end
			local says = #leads > 0 and D.full("On the way to " .. listed(leads)) or "An earlier part of the same chain."
			if not isDone(mid.q) then
				if p.task then says = says .. " " .. p.task end
			elseif p.to then
				says = says .. (" Done: hand it in to %s%s."):format(p.to, p.toZone and (" in " .. p.toZone) or "")
			end
			pick[#pick + 1] = { "done", p.name .. "  " .. dim .. "in your log|r", lv(p), "good", tip = p.name, tipMore = says, under = says, rows = 6 }
		end
	end
	for _, e in ipairs(R.lost) do if not (e.unsure and not e.giver and not e.itemName) then      -- (a rumour nobody can act on is left out)
		pick[#pick + 1] = quest("pickup", e, e.giver and (e.giver .. ", I don't know where yet") or e.itemName and ("starts from " .. e.itemName .. ", I don't know who has it yet") or "I don't know who gives it yet", "dim")
	end end
	for _, st in ipairs(R.setAside) do
		pick[#pick + 1] = { "skipped", st.name .. "  " .. dim .. "skipped|r", "", "dim", tip = st.name, tipMore = "You skipped this quest. Click the back arrow to bring it back." }
	end
	if #pick > 0 then
		lines[#lines + 1] = { head = "PICK UP" }
		local mins = D.minsBefore(R)
		if mins then lines[#lines + 1] = { sub = true, rows = 6, ("About %d min to pick these up and get to the door."):format(mins) } end
		for _, l in ipairs(pick) do put(l) end
	end
	-- 2. GET IN: the door, and what to have first
	for _, k in ipairs(g.before and g.before.keys or {}) do
		local item = type(k) == "table" and k.item or k
		local have = count(item) > 0
		local name = itemName(item)
		local here = D.focusOf(g)
		if not (g.side and g.side.key == item) and not (here and type(k) == "table" and k.notFor == here.key) then before[#before + 1] = { have and "done" or "lock", name .. "  " .. dim .. (have and "in your bags" or type(k) == "table" and k.opt and "nice to have" or "bring it") .. "|r", "", have and "good" or type(k) == "table" and k.opt and "dim" or "warn",
			unsure = not have and not (type(k) == "table" and k.opt) or nil, tip = name, tipMore = (type(k) == "table" and k.text and (k.text .. "\n") or "") .. KEY_MORE } end
	end
	local told = D.tips(focus and focus.tips and focus or g)
	if R.door or #before > 0 or #told > 0 then
		lines[#lines + 1] = { head = "GET IN" }
		if R.door then
			local bySide = R.door.side
			local on = R.cur.kind == "door" and "accent" or "text"      -- two doors: the filled mark is on the one the arrow goes to
			local words = R.door.port and ("Take the " .. R.door.port .. ": it puts you down at the entrance") or R.door.zone and ("The entrance is in " .. R.door.zone) or "The entrance is marked on the map"
			local off = R.door.at.approx and "Marked on your map. The spot may be a little off." or "Marked on your map."
			lines[#lines + 1] = { "travel", words .. (bySide and "  " .. dim .. "click to go this way instead|r" or ""), "", g.side and not bySide and on or "text", num = not bySide and (nth.door or nth.again) or nil, tip = "The entrance", tipMore = bySide and "Click: the arrow goes here instead." or off,
				fn = bySide and function() D.useDoor(d, g, false) end or nil }
			if g.side then
				local key, have = itemName(g.side.key), D.hasKey(g)
				if key == "a key" then key = "key" end
				lines[#lines + 1] = { have and "travel" or "lock", "The side door, straight to the " .. g.side.to .. "  " .. dim .. (bySide and "the arrow goes here" or have and ("your %s opens it, click to go this way"):format(key) or ("you need the %s"):format(key)) .. "|r", "", bySide and on or have and "text" or "dim",
					door = true, num = bySide and (nth.door or nth.again) or nil, tip = "The side door",
					tipMore = (bySide and off or have and "Click: the arrow goes here instead." or "The arrow takes you to the entrance until you have the key.\n" .. g.side.drop) .. "\n" .. KEY_MORE,
					fn = have and not bySide and function() D.useDoor(d, g, true) end or nil }
			end
		end
		for _, l in ipairs(before) do put(l) end
		for _, say in ipairs(told) do lines[#lines + 1] = { sub = true, rows = 6, say } end      -- (what a friend tells you at the door)
	end
	-- 3. INSIDE: what starts in there, then the way through
	local r = (here and hereId and guides()[hereId] == g) and run() or nil
	lines[#lines + 1] = { head = "INSIDE" }
	for _, l in ipairs(within) do put(l) end
	local roam = D.roamers(g)
	if #roam > 0 then lines[#lines + 1] = { sub = true, rows = 6, D.full((#roam > 1 and "Quests" or "A quest") .. " off the main path: " .. listed(roam)) } end
	for _, w in ipairs(focus and { focus } or g.wings or { g }) do
		if w ~= g then lines[#lines + 1] = { head = (w.name or "A wing"):upper() } end
		local _, nextSt = nil, nil
		if r and (w == g or w == wingNow(g, r)) then _, nextSt = D.nextStop(w, r, g) end
		local list = D.way(w, r)
		local half = #list
		if w.side and half < #stopsFor(w) then      -- in by the side door: its half first, the other half after it
			list = {}
			for _, st in ipairs(D.way(w, r)) do list[#list + 1] = st end
			for _, st in ipairs(stopsFor(w)) do if st.floor ~= w.side.floor then list[#list + 1] = st end end
		end
		for i, st in ipairs(list) do
			if i == half + 1 then lines[#lines + 1] = { head = ("THE " .. w.side.other .. ", IF YOU LIKE"):upper() } end
			local done = r and D.passed(st, r)
			local soft = optional(st)
			local name = st.name or "A stop"
			if soft then name = dim .. "+|r " .. name .. "  " .. dim .. (st.kind == "rare" and "rare, may not be up" or st.only and "only comes for a quest" or "optional") .. "|r" end
			-- what it is for, in your own quests
			local why = {}
			local needs, starts = need[st.id], start[st.id]
			if needs then
				name = name .. "  " .. dim .. (#needs == 1 and ("for " .. needs[1].name) or ("for %d quests"):format(#needs)) .. "|r"
				local t = {}
				for _, e in ipairs(needs) do t[#t + 1] = e.name end
				why[#why + 1] = D.full("For " .. listed(t))
			end
			if starts then
				local t = {}
				for _, e in ipairs(starts) do t[#t + 1] = e.name end
				if not needs then name = name .. "  " .. dim .. "starts " .. (#t == 1 and t[1] or ("%d quests"):format(#t)) .. "|r" end
				why[#why + 1] = D.full("Starts " .. listed(t))
			end
			local unwalked = st.ok == false and not st.seen
			local grade = unwalked and NOT_WALKED_MORE or (st.seen and not st.ok and SEEN_MORE) or nil
			if grade then table.insert(why, 1, grade) end
			local tone = done and "good" or (nextSt and st == nextSt and "accent") or (soft and "dim") or "text"
			lines[#lines + 1] = {
				done and "done" or st.kind == "talk" and "talk" or "elite", name, "", tone, num = nth["s" .. (st.id or i)],
				tex = not done and D.portrait(st.enc) or nil,
				unsure = unwalked or nil,
				tip = (#why > 0) and (unwalked and NOT_WALKED or st.name or "A stop") or nil,
				tipMore = (#why > 0) and table.concat(why, "\n") or nil,
			}
			local say = D.sayAt(g, w, st)
			if say and not done then lines[#lines + 1] = { sub = true, rows = 6, say } end
			for _, l in ipairs(under[st.id] or {}) do put(l) end
			under[st.id] = nil
		end
	end
	for _, o in ipairs(d.open or {}) do      -- (its stop is not on this list: said at the end rather than not at all)
		local id = o.e.srcSt and o.e.srcSt[1]
		for _, l in ipairs(id and under[id] or {}) do put(l) end
		if id then under[id] = nil end
	end
	-- 4. HAND IN: each taker, in the order of the steps, with what goes to them
	local group, order, off = {}, {}, {}
	for _, a in ipairs(R.also) do off[a.st.q] = true end
	local function goesTo(e, held)
		local inside = e.toIn and true or false
		local where = inside and (type(e.toIn) == "string" and e.toIn or nil) or e.toZone
		local key = (inside and "in:" or "out:") .. e.to .. "|" .. (where or "")
		local gr = group[key]
		if not gr then
			gr = { taker = e.to, where = where, inside = inside, at = e.toAt, names = {}, ready = false }
			group[key] = gr
			order[#order + 1] = gr
		end
		return gr
	end
	local listed_ = {}
	local function hands(q, name, e, held)
		if listed_[q] or not e.to then return end
		listed_[q] = true
		local gr = goesTo(e)
		gr.names[#gr.names + 1] = name
		local n = nth["h" .. q]
		if n and (not gr.n or n < gr.n) then gr.n = n end
		if held and isReady(q, e) then gr.ready = true end
	end
	local mineOnly = here == g or R.half or R.home      -- (the run is on, or behind you: only what you hold)
	for _, o in ipairs(d.open or {}) do
		local e = o.e
		if not off[e.q] and (o.log or not mineOnly) and (not focus or ofWing(focus, e)) then hands(e.q, e.name, e, o.log) end
	end
	-- (the parts of a story that go home on this trip too: step 11 had no row)
	local parts = {}
	for _, m in ipairs(R.mid) do parts[m.q] = m.p end
	for _, st in ipairs(R.pick) do parts[st.q] = st.e or st.p end
	for _, st in ipairs(steps) do if st.kind == "handin" and parts[st.q] then hands(st.q, st.name, parts[st.q], NR.side.has(st.q)) end end
	if #order > 0 then
		local outside, within2 = {}, {}
		for _, gr in ipairs(order) do
			if gr.inside then within2[#within2 + 1] = gr elseif gr.at then outside[#outside + 1] = gr else within2[#within2 + 1] = gr end
		end
		local stops = {}
		for k, gr in ipairs(outside) do stops[k] = { at = gr.at, gr = gr } end
		local walked = {}
		for k, w in ipairs(walk(stops, nil)) do walked[k] = w w.k = k end
		table.sort(walked, function(a, b) local x, y = a.gr.n or 1e6 + a.k, b.gr.n or 1e6 + b.k return x < y end)
		lines[#lines + 1] = { head = "HAND IN" }
		local function row(gr, where)
			local names = listed(gr.names)
			local meta = (where and (where .. ", ") or "") .. #gr.names .. (#gr.names == 1 and " quest" or " quests")
			put({ gr.ready and "done" or "handin", gr.taker .. "  " .. dim .. meta .. "|r", "", gr.ready and "good" or "text", num = gr.n,
				tip = gr.taker, tipMore = NR.stop(("Hand in %s.%s"):format(names, gr.ready and " Ready now." or "")),
				under = D.full("Hand in " .. names) })
		end
		for _, w in ipairs(walked) do row(w.gr, w.gr.where) end
		for _, gr in ipairs(within2) do row(gr, gr.inside and ((gr.where and ("in " .. gr.where)) or "inside") or gr.where or "I don't know where yet") end
	end
	-- the quests that cost you more travel than they pay: a click puts one in the trip
	if #R.also > 0 then lines[#lines + 1] = { head = "ALSO POSSIBLE" } end
	for _, a in ipairs(R.also) do
		local st, x = a.st, a.st.e or a.st.p or {}
		local from = (st.giver and (st.giver .. ", ") or "") .. (st.zone or "")
		local n = tonumber(st.first) or 0
		local why = a.mins == 0 and (type(st.first) == "string" and ("It takes a run of %s first."):format(st.first) or st.first == true and "It takes you across the sea and back before you go in." or st.far and ("It is the start of %s: %d quest%s out in the world come%s first."):format(st.far, n, n == 1 and "" or "s", n == 1 and "s" or "") or ("%d quest%s come%s before it, out in the world."):format(n, n == 1 and "" or "s", n == 1 and "s" or "")) or ("About %d min more%s."):format(a.mins, st.pays and st.pays > 0 and D.earning() and (" for about %s XP"):format(big(math.floor(st.pays / 50 + 0.5) * 50)) or "")
		put({ "pickup", st.name .. "  " .. dim .. from .. "|r", lv(x), "dim", tip = st.name, tipMore = why .. "\nClick to add it to your trip.",
			under = why .. (st.opens and #st.opens > 0 and D.full(" It leads to " .. listed(st.opens)) or "")
				.. (st.e and st.e.to and (" Hand it in to %s%s."):format(st.e.to, st.e.toZone and (" in " .. st.e.toZone) or "") or "") .. " Click to add it.",
			fn = function() D.wantIt(g, st) end })
	end
	-- what you may bring somebody, over and over: no step, nothing to pick up
	local extras = D.extras(d)
	if #extras > 0 then lines[#lines + 1] = { head = "IF YOU PASS BY" } end
	for _, e in ipairs(extras) do
		put({ "handin", e.name .. "  " .. dim .. (e.to or e.giver or "someone") .. (e.zone and (", " .. e.zone) or "") .. "|r", lv(e), "dim",
			tip = e.name, tipMore = "Nothing to pick up. Hand it in when you have what it asks for, as often as you like.", under = D.task(e) })
	end
	-- 5. the stories that go on after it, out in the world: the next quest of each, then the rest
	local stories = D.stories(d)
	if #stories > 0 then lines[#lines + 1] = { head = "THE STORY GOES ON" } end
	for _, s in ipairs(stories) do
		local x = s.quests[1]
		local held = NR.side.has(x.id)
		local gv, tk = x.giver, x.taker
		local from = gv and gv.kind ~= "item" and gv.name
		local zone = gv and gv.pos and NR.side.zoneName(gv.pos[1])
		local meta, tone
		if held then meta, tone = "in your log", "good"
		elseif not s.open then meta, tone = "after " .. s.from.name, "dim"
		elseif (x.min or 1) > level then meta, tone = ("at level %d"):format(x.min), "dim"
		else meta, tone = from and zone and (from .. ", " .. zone) or from or zone or "ready to pick up", "next" end
		local says = {}
		if not held and tone == "dim" and from then says[#says + 1] = ("%s gives it%s."):format(from, zone and (", in " .. zone) or "") end
		local task = D.task({ task = x.text })
		says[#says + 1] = task
		local to = tk and tk.pos and NR.side.zoneName(tk.pos[1])
		if tk and tk.name and not D.saysTaker(task, tk.name, to) then says[#says + 1] = ("Hand it in to %s%s."):format(tk.name, to and (" in " .. to) or "") end
		local rest
		if #s.quests > 1 then
			local names = {}
			for k = 2, #s.quests do names[#names + 1] = s.quests[k].name end
			rest = "Then: " .. listed(names) .. "."
		end
		put({ held and "done" or (tone == "next" and "pickup" or "lock"), x.name .. "  " .. dim .. meta .. "|r", x.level or "", tone,
			tip = x.name, tipMore = ("The story continues after %s, outside the dungeon."):format(s.from.name),
			under = #says > 0 and table.concat(says, " ") or nil, also = { rest } })
	end
	-- 6. what opens later
	if #(d.later or {}) > 0 then
		lines[#lines + 1] = { head = "OPENS LATER" }
		-- a story in its own order: what opens a quest stands before it (Hidden Enemies' third part came first)
		local order, at, seen = {}, {}, {}
		for _, e in ipairs(d.later) do at[e.q] = e end
		local function line(e)
			if seen[e.q] then return end
			seen[e.q] = true
			for _, q in ipairs(chainOf(e, side) or {}) do if at[q] then line(at[q]) end end
			order[#order + 1] = e
		end
		for _, e in ipairs(d.later) do line(e) end
		for _, e in ipairs(order) do
			local words, more = D.chain(e, side)
			local meta
			if (e.min or 1) > level then meta = ("at level %d"):format(e.min)
			else meta = words or "after an earlier quest" end
			local whole = D.chainWay(e, side)
			local l = quest("lock", e, meta, "dim", (more and (more .. "\n") or "") .. D.about(e, g) .. (whole and ("\n" .. whole) or ""), true)
			local way = D.chainWay(e, side)            -- the whole way, in order (nothing cut)
			if way then l.under = (l.under and (l.under .. " ") or "") .. way end
			put(l)
		end
	end
	local why = NR.gone("NakisEmber_Pages")
	if why then table.insert(lines, math.min(2, #lines + 1), { sub = true, rows = 12, "What the quests pay is missing. " .. why }) end
	return lines
end

-- ---------------------------------------------------------------- a dungeon at your level, as an offer
--
-- The While-you're-here box (Near.lua) asks
-- about one dungeon at a time, when nothing else is in it, out of combat and outside any instance:
-- while you rest in a town or an inn, or out in the field at a calm moment (just after a hand-in, or as
-- you walk into the zone its door is in; once per dungeon on a character, and never a second box):
--   "Shadowfang Keep  ·  about 45 min  ·  14,300 XP"            Take me there  ·  Not this one
-- Take me there opens the dungeon's tab: its quest pickups first, then the way in and the run, then the
-- hand-ins (D.route). Keep questing never asks about that dungeon (or that wing) again on this
-- character; its page in the book can still start it.
-- Here is only what tells whether a dungeon could be asked about now: your level, a calm moment, your
-- answers. What a run pays, how long it takes, which one is best, the words and the yes are in
-- NakisEmber_Pages (DungeonOffer.lua, with Data/DungeonRun.lua's mobs), loaded the first time one
-- could be asked about. No offer at the level cap, or with your XP turned off.

-- The answers you gave, per character: [wing key] = "yes" | "no".
local function answered()
	NakisRoadChar = NakisRoadChar or {}
	NakisRoadChar.dungeonAsked = NakisRoadChar.dungeonAsked or {}
	return NakisRoadChar.dungeonAsked
end
D.answered = answered

-- One rule for "fits your level", for the offer and the Dungeon Guides page alike: the dungeon's own
-- level range (Data/Dungeons.lua, the levels the game recommends). "ahead", "now" or "behind".
D.FIT_BELOW, D.FIT_ABOVE = 0, 0
function D.fits(level, lo, hi)
	if level < lo - D.FIT_BELOW then return "ahead" end
	if level > hi + D.FIT_ABOVE then return "behind" end
	return "now"
end

-- No offer at the level cap, or with your XP turned off: a run would pay you nothing.
function D.maxLevel() return (GetMaxPlayerLevel and GetMaxPlayerLevel()) or 60 end
local function earning()
	local level = UnitLevel and UnitLevel("player") or 1
	if level >= D.maxLevel() then return false end
	if IsXPUserDisabled and IsXPUserDisabled() then return false end
	return true
end
D.earning = earning

-- Is the box free to ask now? Never in a fight, never inside an instance, not while a dungeon's tab or
-- trip is on, and not while the arrow is out on a side trip. (Resting, or a calm moment out in the
-- field: D.offer.)
local function calm()
	if UnitAffectingCombat and UnitAffectingCombat("player") then return false end
	if InCombatLockdown and InCombatLockdown() then return false end
	if IsInInstance and IsInInstance() then return false end
	local T, S = NR.tabs, NR.side
	if T and T.dungeon and T.dungeon() then return false end
	if D.tripOf or D.hand then return false end
	if S and (S.door or #(S.queue or {}) > 0) or NR.arrow and NR.arrow.trip then return false end
	return true
end
D.calm = calm

-- A calm moment out in the field: just after a hand-in, or as you
-- walk into a zone, for D.MOMENT seconds. Then only the best dungeon may ask (on a zone's moment, only
-- one whose door is in that zone), and each dungeon asks out in the field once on a character.
D.MOMENT = 90
local moment                       -- { id, till, zone }: the moment now, or nil
local function clock() return GetTime and GetTime() or 0 end
local function fieldMoment()
	if moment and clock() > moment.till then moment = nil end
	return moment
end
D.fieldMoment = fieldMoment
function D.moment(zone)
	if IsResting and IsResting() then return end         -- resting asks anyway
	moment = { id = time and time() or clock(), till = clock() + D.MOMENT, zone = zone or nil }
	D.forgetOffer()
	if C_Timer and C_Timer.After then C_Timer.After(D.MOMENT + 0.5, function() D.forgetOffer() end) end
end
-- The dungeons that asked out in the field, per character: [key] = the moment they asked at.
local function fieldAsked()
	NakisRoadChar = NakisRoadChar or {}
	NakisRoadChar.dungeonField = NakisRoadChar.dungeonField or {}
	return NakisRoadChar.dungeonField
end
D.fieldAsked = fieldAsked
-- The box was drawn with it (Window.lua W.drawNear): out in the field that is its one time.
function D.shown(o)
	if o and o.moment then fieldAsked()[o.key] = o.moment end
end

-- Where a dungeon's (or a wing's) door is: { map, x, y }, or nil.
local function doorOf(g, w) return (w and w.door) or g.door end
D.doorOf = doorOf

-- A dungeon with none of its quests for you can still be yours to run (Shadowfang Keep for an Alliance
-- warrior: its mobs pay all the same). Only one in the other side's city is not: every quest of it is
-- theirs alone (the Stockade for the Horde, Ragefire Chasm for the Alliance).
-- Nor is one whose door stands in the other side's city, unless your side has quests of its own for it (the Hall of Thanes
-- is in Ironforge's throne room; the Ruins of Lordaeron lie open above Undercity: Dec 31). It has its page all the same.
local function openToYou(g)
	local list = NR.sideData and NR.sideData.dungeon and g.journal and NR.sideData.dungeon[g.journal]
	if list and list.theirs then return false end      -- (its quests were let go at login: Side.lua S.trim)
	if not (list and list.quests and #list.quests > 0) then return true end
	local side, whose = (UnitFactionGroup and UnitFactionGroup("player") or ""):sub(1, 1), nil
	local map = g.door and g.door.map
	if map and map >= 1453 and map <= 1458 and NR.landOf then whose = select(3, NR.landOf(map)) end
	for _, e in ipairs(list.quests) do if e.f == side or e.f == "B" and (not whose or whose == side) then return true end end
	return false
end
D.openToYou = openToYou

-- What the offer works out is kept until your level, your quests or your zone change.
local offerSeq = 0
function D.forgetOffer() offerSeq = offerSeq + 1 end
function D.offerSeq() return offerSeq end

-- Could any dungeon be asked about now? One that fits your level and is open to you, not answered
-- yet, not the one you just walked out of, and on a zone's moment one whose door is in that zone.
-- Only then are the pages loaded to work the offer out.
local mayAt, mayMemo
local function mayAsk(level, m)
	local zone = m and m.zone and NR.travel and NR.travel.where and NR.travel.where()
	local r = m and NakisRoadChar.dungeonRun
	local ran = r and not gone(r) and r.id
	local stamp = level .. ":" .. offerSeq .. ":" .. (m and m.id or "rest") .. ":" .. tostring(zone) .. ":" .. tostring(ran)
	if mayAt == stamp then return mayMemo end
	local asked, found = answered(), false
	for gid, g in pairs(NR.dungeonGuides) do
		if not g.raid and gid ~= ran and openToYou(g) then
			for _, w in ipairs(g.wings or { g }) do
				local key, lo, hi, door = w.key or g.key, w.lo or g.lo, w.hi or g.hi, doorOf(g, w)
				if key and lo and hi and not asked[key] and D.fits(level, lo, hi) == "now"
					and (not (m and m.zone) or (zone and door and door.map == zone)) then found = true break end
			end
		end
		if found then break end
	end
	mayAt, mayMemo = stamp, found
	return found
end

-- The dungeon to ask about now (see above), or nil. The pages' D.pick chooses it.
function D.offer()
	if not (NR.dungeonGuides and NakisRoadChar) or not earning() or not calm() then return nil end
	local m
	if not (IsResting and IsResting()) then
		m = fieldMoment()
		if not m then return nil end
		if NakisRoadChar.hidden or (NR.stowed and NR.stowed()) then return nil end   -- out in the field it asks once: only where it can be seen
	end
	if not D.pick then
		local level = UnitLevel and UnitLevel("player") or 1
		if not (mayAsk(level, m) and NR.pages.load() and D.pick) then return nil end
	end
	return D.pick(m)
end

-- The dungeon the offer would name for your level now, and each fitting dungeon's rank, by guide
-- (the Dungeon Guides page's "For your level" list): worked out by the pages.
function D.ranks()
	if not (NR.dungeonGuides and NR.pages.load() and D.rankAll) then return {}, nil end
	return D.rankAll()
end

-- What the pages bring: the figures, the box's words and hover, its two answers, and each
-- dungeon quest's pay and reward items for the book.
NR.pages.forward(D, "offerTip takeOffer keepQuesting payLine rewards itemIcon itemWords levelShare round questPays "
	.. "grey mobXP mobs clearXP runQuests mobCount fullClear runMinutes continentOf thin")

NR.onBatch("quests", D.forgetOffer)
NR.on("PLAYER_LEVEL_UP", D.forgetOffer)
NR.on("QUEST_TURNED_IN", function() D.forgetOffer() D.moment(false) end)
NR.on("ZONE_CHANGED_NEW_AREA", function() D.forgetOffer() D.moment(true) end)

-- ---------------------------------------------------------------- a quest's chain, written out
-- (its pay and reward items: D.payLine, in the pages)
-- The quests of a dungeon's list that follow `e` (its next parts), for your side.
local function followers(e, d, side)
	local out = {}
	for _, list in ipairs({ d and d.open or {}, d and d.later or {} }) do
		for _, o in ipairs(list) do
			local x = o.e or o
			local pre = (side == "H" and x.preH) or x.pre
			if x.q ~= e.q and among(pre, e.q) then out[#out + 1] = x.name end
		end
	end
	return out
end

-- A quest's chain, in order: "Its chain: The Defias Brotherhood, then Red Silk Bandanas, then this one."
-- For one that opens later the way there is already written out: only what comes after it is said.
function D.chainLine(e, d, side, locked)
	local before = {}
	if not locked then
		for _, q in ipairs(chainOf(e, side) or {}) do
			local p = preOf(q)
			if p and mine(p) and p.name then before[#before + 1] = p.name end
		end
	end
	local after = followers(e, d, side)
	if #before == 0 and #after == 0 then return nil end
	if locked then return D.full("After it: " .. listed(after)) end
	local parts = {}
	for _, n in ipairs(before) do parts[#parts + 1] = n end
	parts[#parts + 1] = "this one"
	for k, n in ipairs(after) do parts[#parts + 1] = k == 1 and n == e.name and "a second one with the same name" or n end
	return D.full("Its chain: " .. table.concat(parts, ", then "))
end

-- The ways through every dungeon and all their stops are half a megabyte, and you are in one of them at most: folded as you
-- log in, each open again the moment its stops are asked for (Box.lua). Names, levels, doors, wings and floors stay as they are.
local BODY = { "stops", "paths", "links", "before" }
NR.on("ADDON_LOADED", function(name)
	local box = NR.box
	if name ~= NR.name or not (box and box.able()) then return end
	for _, g in pairs(guides()) do
		box.fold(g, BODY)
		for _, w in ipairs(g.wings or {}) do box.fold(w, BODY) end
	end
end)
if NR.box then
	NR.box.gone(function(g)
		ways[g], ours[g] = nil, nil
		for k in pairs(stopCache) do stopCache[k] = nil end      -- (kept under the dungeon's name, while a wing is let go by itself)
	end)
end
