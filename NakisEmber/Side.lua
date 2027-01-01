-- Embertrace: dungeon guides and class quests, off the main road but worth knowing about.
--   Dungeons       every dungeon with its own painting, the ones that fit your level first.
--                  Each says how many of its quests you can pick up before you go in, lists
--                  them on the route's line, and can lead you to their givers or to the door.
--   Class quests   your class's own quests that are open to you now: your level, your race,
--                  their earlier quests done. The card mentions one when its giver is in the
--                  zone you are in.
-- Both are optional: nothing here changes the road. Worked out when the page opens, when you
-- level, when a quest is handed in and when you change zone; never per frame.

local _, NR = ...
if NR.twin then return end
local G = NR.guide
local K, D = NR.kit, NR.dusk
local floor, max, min = math.floor, math.max, math.min
local S = {}
NR.pages.forward(S, "art theirDoor")      -- (DungeonOffer.lua)
NR.side = S

-- A dungeon fits your level by one rule, the dungeon offer's (Dungeon.lua D.fits): its own level range.
local function fitOf(level, lo, hi)
	local D = NR.dungeon
	if D and D.fits then return D.fits(level, lo, hi) end
	return (level < lo and "ahead") or (level > hi and "behind") or "now"
end
local function below() return NR.dungeon and NR.dungeon.FIT_BELOW or 0 end

local function you()
	local _, _, classId = UnitClass("player")
	local _, _, raceId = UnitRace("player")
	local side = (UnitFactionGroup("player") or ""):sub(1, 1)
	return classId, raceId, side, UnitLevel("player") or 1
end

local function inLog(q)
	local QL = C_QuestLog
	if QL and QL.IsOnQuest then return QL.IsOnQuest(q) end
	return GetQuestLogIndexByID and (GetQuestLogIndexByID(q) or 0) > 0 or false
end

-- The server keeps a few quests under two ids (a class quest and its later copy): either one
-- handed in, or in your log, counts for both.
local function either(q, test)
	if test(q) then return true end
	local same = NR.sideData and NR.sideData.same and NR.sideData.same[q]
	if same then
		for _, x in ipairs(same) do if test(x) then return true end end
	end
	return false
end
function S.did(q) return either(q, G.handedIn) end
function S.has(q) return either(q, inLog) end

-- An earlier quest counts as done when its twin is: the same quest handed out somewhere else, of
-- which you take one (The Great Masquerade and the copy Forever added, Call of Air at each shaman
-- trainer). The earlier quests' records name their twins.
function S.didPre(q)
	if S.did(q) then return true end
	local p = NR.sideData and NR.sideData.pre and NR.sideData.pre[q]
	for _, x in ipairs(p and p.alt or {}) do if S.did(x) then return true end end
	return false
end

local function among(list, v)
	for _, x in ipairs(list) do if x == v then return true end end
	return false
end

-- Where a quest stands for you: "open", "log" (in your quest log), "done" (handed in),
-- "level" or "pre" (it opens later: at a level, or after earlier quests), or nil when it is
-- never yours (the other side's, another class's or race's, or you chose its rival).
function S.state(e, class, race, side, level)
	if e.f ~= "B" and e.f ~= side then return nil end
	if e.cls and not among(e.cls, class or select(3, UnitClass("player"))) then return nil end
	if S.did(e.q) then return "done" end
	if S.has(e.q) then return "log" end
	if e.races and not among(e.races, race) then return nil end
	if e.excl then
		for _, x in ipairs(e.excl) do if S.did(x) or S.has(x) then return nil end end
	end
	if NR.dungeon and NR.dungeon.TRADE[e.q] and not NR.dungeon.myTrade(e.q) then return nil end      -- (only for a smith, say)
	if (e.min or 1) > level then return "level" end
	-- the earlier quests are the side's own where the Alliance's and the Horde's differ
	local pre, need = e.pre, e.preN
	if side == "H" and e.preH then pre, need = e.preH, e.preNH end
	if pre then
		local done = 0
		for _, p in ipairs(pre) do if S.didPre(p) then done = done + 1 end end
		if done < (need or #pre) then return "pre" end
	end
	return "open"
end

-- Is this quest open to you? Returns "log" when it is already in your quest log.
function S.open(e, race, side, level)
	local st = S.state(e, nil, race, side, level)
	if st == "log" then return "log" end
	return st == "open"
end

-- Your class quests open now, lowest level first: { entry, inLog } pairs.
local classCache, dungeonCache, guideCache
function S.classQuests()
	if classCache then return classCache end
	classCache = {}
	local data = NR.sideData and NR.sideData.class
	local classId, race, side, level = you()
	for _, e in ipairs(data and data[classId] or {}) do
		local open = S.open(e, race, side, level)
		if open then classCache[#classCache + 1] = { e = e, log = open == "log" } end
	end
	return classCache
end

-- The class guide: every quest of your class from 1 to 60,
-- lowest first, each as it stands for you: { e, st, log, d }. st is "done", "log", "open", "level"
-- or "pre". One quest offered in several cities (take one) shows once, the one you took or the
-- first. Your class's dungeon quests come last; `d` is their dungeon.
local GRANK = { done = 5, log = 4, open = 3, level = 2, pre = 1 }
function S.classGuide()
	if guideCache then return guideCache end
	guideCache = {}
	local classId, race, side, level = you()
	local seen = {}
	local function add(e, st, d)
		local key = e.excl and e.name
		local o = key and seen[key]
		if o then
			if GRANK[st] > GRANK[o.st] then o.e, o.st, o.log, o.d = e, st, st == "log", d end
			return
		end
		local it = { e = e, st = st, log = st == "log", d = d }
		guideCache[#guideCache + 1] = it
		if key then seen[key] = it end
	end
	local data = NR.sideData and NR.sideData.class
	for _, e in ipairs(data and data[classId] or {}) do
		local st = S.state(e, classId, race, side, level)
		if st and GRANK[st] then add(e, st) end
	end
	-- a chain whose parts share one name (Stalk With The Earthmother, three parts): "part 2", "part 3"
	local byName = {}
	for _, it in ipairs(guideCache) do
		local n = it.e.name
		byName[n] = (byName[n] or 0) + 1
		if byName[n] > 1 then it.part = byName[n] end
	end
	for _, d in ipairs(S.allDungeons()) do
		for _, o in ipairs(d.open) do
			if o.e.cls and among(o.e.cls, classId) then add(o.e, o.log and "log" or "open", d) end
		end
		for _, e in ipairs(d.later) do
			if e.cls and among(e.cls, classId) and GRANK[d.why[e]] then add(e, d.why[e], d) end
		end
	end
	return guideCache
end

-- The quest that follows `e` in your class's list (its next part), or nil.
function S.nextOf(e)
	for _, it in ipairs(S.classGuide()) do
		for _, p in ipairs(it.e.pre or {}) do
			if p == e.q and it.e ~= e then return it.e end
		end
	end
end

-- Where a quest's work is: the game's own objectives while it is in your log (the first one not
-- done yet), else the middle of the biggest patch of its first objective. { map, x, y } or nil.
-- `inside`: the objectives known to be in a dungeon, each with its door.
function S.workAt(q, inside)
	local P, QL = NR.pins, NR.questLog
	if P and P.workSpot and S.has(q) then
		local spot = P.workSpot(q, inside)
		-- (what the game lists and is still to do has no known spot: the first one's would be the wrong place)
		if spot or next(QL.GetQuestObjectives and QL.GetQuestObjectives(q) or {}) then return spot end
	end
	if inside and inside[1] then return inside[1] end
	if not NR.spawnsFor then return nil end
	local best, on
	for _, s in ipairs(NR.spawnsFor(q, 1)) do
		for _, a in ipairs(s.areas or {}) do
			if not best or (a.n or 1) > (best.n or 1) then best, on = a, s.map end
		end
	end
	if best then return { on, math.floor(best.x * 10 + 0.5) / 10, math.floor(best.y * 10 + 0.5) / 10 } end
end

-- Every dungeon and raid for your side, lowest level first:
--   { id, name, lo, hi, raid, open = { { e, log } you can pick up now or carry }, later = { entries
--     that open later }, why = { [entry] = "level" | "pre" }, extra = { entries you only hand things in for },
--     done = n handed in,
--     fit = "now" | "ahead" | "behind" }
-- A dungeon in the other side's city, its quests all theirs, is left out; any other is here, quests for you or not.
-- A quest you can do over and over is a trade: someone takes things you bring (4 Indurium Ore), and until you have
-- them there is nothing to pick up. Never a step, nor counted, unless it is in your log: `extra`, a quiet line.
-- One that starts inside stays: no trip.
local allCache
-- Not inside the other side's city (the offer's rule).
local function yours(d, id)
	local g = NR.dungeon and NR.dungeon.guide(id or d.id, d.name)
	return not g and not d.theirs or g and NR.dungeon.openToYou(g)
end
function S.allDungeons()
	if allCache then return allCache end
	allCache = {}
	local data = NR.sideData and NR.sideData.dungeon
	local class, race, side, level = you()
	for id, d in pairs(data or {}) do
		local qlo, qhi, open, later, why, extra, done = nil, nil, {}, {}, {}, {}, 0
		local states = {}
		for i, e in ipairs(d.quests) do states[i] = S.state(e, class, race, side, level) end
		-- one quest offered at several places, of which you take one (the three Sparklematic
		-- machines, the two Tastes of Flame): one line, not one per place. The one you can take
		-- now stays; one that is still locked gives way to its open twin.
		local RANK = { open = 3, level = 2, pre = 1 }
		-- (its state first; then the copy with no earlier quest, which is the quicker one to take)
		local function weight(st, e) return RANK[st] * 2 + (e.pre and 0 or 1) end
		for i, e in ipairs(d.quests) do
			local st = states[i]
			if st and RANK[st] and e.excl then
				for j, k in ipairs(d.quests) do
					local sj = states[j]
					if j ~= i and k.name == e.name and sj and RANK[sj] and among(e.excl, k.q) then
						local wi, wj = weight(st, e), weight(sj, k)
						if wj > wi or (wj == wi and j < i) then
							states[i] = nil
							break
						end
					end
				end
			end
		end
		for i, e in ipairs(d.quests) do
			local st = states[i]
			if st then
				qlo, qhi = math.min(qlo or e.lv, e.lv), math.max(qhi or e.lv, e.lv)
				if e.rep and not e.src and st ~= "log" then
					if st == "open" then extra[#extra + 1] = e end
				elseif st == "open" or st == "log" then open[#open + 1] = { e = e, log = st == "log" }
				elseif st == "done" then done = done + 1
				else later[#later + 1] = e why[e] = st end
			end
		end
		if qlo or d.lo and yours(d, id) then
			-- the dungeon's own level where the data has it, else the span of its quests'
			local lo, hi = d.lo or qlo, d.hi or qhi
			local fit = fitOf(level, lo, hi)
			allCache[#allCache + 1] = { id = id, name = d.name, lo = lo, hi = hi, raid = d.raid, open = open, later = later, why = why, extra = extra, done = done, fit = fit }
		end
	end
	table.sort(allCache, function(a, b) if a.lo ~= b.lo then return a.lo < b.lo end return a.name < b.name end)
	return allCache
end

-- Dungeons for your level with something still to do: the same entries (`later` there is a
-- list; this view counts it, as it always has).
function S.dungeons()
	if dungeonCache then return dungeonCache end
	dungeonCache = {}
	for _, d in ipairs(S.allDungeons()) do
		if d.fit == "now" and (#d.open > 0 or #d.later > 0) then
			dungeonCache[#dungeonCache + 1] = { id = d.id, name = d.name, lo = d.lo, hi = d.hi, open = d.open, later = #d.later }
		end
	end
	return dungeonCache
end

-- ---------------------------------------------------------------- where the door is
-- The game's own journal knows where each dungeon's door is; it is asked once, the first
-- time the page wants a door. For the old world's dungeons there is a spot of our own to
-- fall back on (near enough for a thumbnail and an arrow, marked `approx`). Failing both,
-- the first quest giver stands in (`guess`): the picture then shows where the quests start.
S.DOORS = {
	[226] = { 1454, 52.5, 49.0 }, [240] = { 1413, 46.0, 36.5 }, [63] = { 1436, 42.5, 71.7 }, [64] = { 1421, 44.8, 67.8 },
	[227] = { 1440, 14.1, 14.2 }, [231] = { 1426, 24.3, 39.8 }, [234] = { 1413, 42.3, 89.9 }, [316] = { 1420, 83.0, 33.5 },
	[233] = { 1413, 49.2, 94.0 }, [239] = { 1418, 44.4, 12.2 }, [241] = { 1446, 38.7, 20.0 }, [232] = { 1443, 29.1, 62.5 },
	[237] = { 1435, 69.9, 53.6 }, [228] = { 1427, 34.8, 85.3 }, [229] = { 1428, 29.4, 38.3 }, [230] = { 1444, 59.2, 45.0 },
	[246] = { 1422, 69.4, 73.0 }, [236] = { 1423, 27.6, 12.0 }, [760] = { 1445, 52.4, 75.8 },
}
local doors
S.found = 0           -- how many doors the client's journal gave us (the self-test reports it)

local function scan()
	doors = {}
	S.found = 0
	local EJ = C_EncounterJournal
	if not (EJ and EJ.GetDungeonEntrancesForMap and C_Map) then return end
	local maps, seen = {}, {}
	local function add(m) if type(m) == "number" and not seen[m] then seen[m] = true maps[#maps + 1] = m end end
	if C_Map.GetMapChildrenInfo then
		for _, top in ipairs({ 947, 1414, 1415 }) do
			local ok, kids = pcall(C_Map.GetMapChildrenInfo, top, nil, true)
			if ok and type(kids) == "table" then for _, k in ipairs(kids) do add(k.mapID) end end
		end
	end
	for m in pairs(NR.BIOME or {}) do add(m) end
	for _, r in pairs(rawget(NR, "routes") or {}) do add(r.zone) end
	for _, at in pairs(S.DOORS) do add(at[1]) end
	for _, m in ipairs(maps) do
		local ok, list = pcall(EJ.GetDungeonEntrancesForMap, m)
		if ok and type(list) == "table" then
			local info = C_Map.GetMapInfo and C_Map.GetMapInfo(m)
			local zone = info and info.mapType == 3            -- a zone's own map beats a continent's or a cave's
			for _, e in ipairs(list) do
				local id, pos = e.journalInstanceID, e.position
				local x, y = type(pos) == "table" and pos.x, type(pos) == "table" and pos.y
				if id and x and y and (not doors[id] or (zone and not doors[id].zone)) then
					if not doors[id] then S.found = S.found + 1 end
					doors[id] = { m, x * 100, y * 100, zone = zone or false }
				end
			end
		end
	end
end

-- { map, x, y, approx = true | nil, guess = true | nil } for a dungeon, or nil. With `wing` (or the wing you picked): that
-- wing's own door, and its name (Dire Maul's three are half a zone apart: Dec 31).
-- A way in that a quest opens: Scooty's teleporter in Booty Bay, for the Horde. Named until you stand in the door's own zone.
S.PORTS = { gnomeregan = { 1434, 27.6, 77.5, q = 2843, side = "Horde", to = 1426, name = "teleporter beside Scooty in Booty Bay" } }
function S.entrance(d, wing)
	local side = NR.dungeon and NR.dungeon.sideDoor and NR.dungeon.sideDoor(NR.dungeon.guide(d.id, d.name))
	if side then return { side.map, side.x, side.y, approx = side.ok == false or nil, side = true } end
	local g = NR.dungeon and NR.dungeon.guide(d.id, d.name)
	wing = wing or g and NR.dungeon.doorWing(g)
	local port = g and S.PORTS[g.key]
	if port and S.did(port.q) and (UnitFactionGroup and UnitFactionGroup("player")) == port.side then
		local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
		if map and map ~= port.to then return { port[1], port[2], port[3], port = port.name } end
	end
	local own = wing and wing.door
	if not own then      -- none chosen, all behind one door (Blackrock Spire): that one
		for _, w in ipairs(g and g.wings or {}) do
			local o = w.door
			if not o or own and (o.map ~= own.map or o.x ~= own.x or o.y ~= own.y) then own = nil break end
			own = o
		end
	end
	if own and own.map and own.x and own.y then return { own.map, own.x, own.y, approx = own.ok == false or nil, wing = wing and wing.name } end
	if not doors then scan() end
	local at = doors[d.id]
	if at then return at end
	if g and g.door and g.door.map and g.door.x and g.door.y then return { g.door.map, g.door.x, g.door.y, approx = g.door.ok == false or nil } end
	own = S.DOORS[d.id]
	if own then return { own[1], own[2], own[3], approx = true } end
	for _, list in ipairs({ d.open, d.later }) do
		for _, o in ipairs(type(list) == "table" and list or {}) do
			local e = o.e or o
			if e.at then return { e.at[1], e.at[2], e.at[3], guess = true } end
		end
	end
end

local zoneNames = {}
local function zoneName(map)
	if not map then return nil end
	if zoneNames[map] == nil then
		local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(map)
		zoneNames[map] = info and info.name or false
	end
	return zoneNames[map] or nil
end
S.zoneName = zoneName

function S.forget() classCache, dungeonCache, allCache, guideCache = nil, nil, nil, nil end

-- ---------------------------------------------------------------- side trips
-- "Take me there": the arrow leaves the road for a quest's giver, or for each of a
-- dungeon's givers in turn, until the quests are in your log or you call it off.
S.queue = {}

local function aimAt()
	local e = S.queue[1]
	if not (NR.arrow and NR.arrow.detour) then return end
	if e then NR.arrow.detour({ e.at[1], e.at[2], e.at[3] }, e.giver or e.name) else NR.arrow.detour(nil) end
end

-- What is said of the route, left unsaid at 60: there is none to pause or come back to.
local function ofRoute(words) return NR.atSixty and "" or words end

-- Sets off for these quests (only the ones with a known giver), nearest-listed first.
function S.go(list, quiet)
	if list then S.door, S.lead = nil, nil end
	for k = #S.queue, 1, -1 do S.queue[k] = nil end
	for _, e in ipairs(list or {}) do
		if e.at and not S.has(e.q) and (e.again or not S.did(e.q)) then S.queue[#S.queue + 1] = e end      -- (again: a hand-in you can repeat)
	end
	aimAt()
	if #S.queue > 0 and not quiet then
		NR.say(("Follow the arrow to %s%s.%s"):format(S.queue[1].name, #S.queue > 1 and (" and %d more"):format(#S.queue - 1) or "", ofRoute(" Your route will pick up where you left off.")))
	end
	return #S.queue
end

function S.back(quiet)
	if NR.sixty and NR.sixty.letGo then NR.sixty.letGo() end      -- (at 60: nor on to the goal's next stop)
	if #S.queue == 0 and not S.door and not S.lead and not (NR.dungeon and NR.dungeon.tripOf) then return end
	local D = not S.lead and NR.dungeon or nil
	local g = D and D.tripOf      -- a dungeon tab's own trip, called off by you: the card goes back to the route with the arrow
	if g then D.tripOf, D.idle = nil, nil end
	S.door = nil
	if S.lead then S.lead = nil if NR.arrow and NR.arrow.detour then NR.arrow.detour(nil) end end
	S.go(nil)
	if g then D.stepBack(g) end
	if not quiet then NR.say(NR.atSixty and "arrow cleared." or "side trip cancelled. Back on the route.") end
end

-- "Take me to the entrance": the arrow leaves the road for a dungeon's entrance.
S.door = nil          -- the dungeon whose door the arrow is on
function S.toDoor(d, quiet)
	local at = S.entrance(d)
	if not (at and not at.guess and NR.arrow and NR.arrow.detour) then return false end
	S.go(nil)
	S.door, S.bySide = d.name, at.side
	NR.arrow.detour({ at[1], at[2], at[3] }, d.name)
	if not quiet then NR.say(("Follow the arrow to the %s of %s.%s"):format(at.port and (at.port .. ". It puts you down at the entrance") or at.side and "side door" or "entrance", d.name, ofRoute(" Your route is paused."))) end
	return true
end

-- A class quest in your log, from the class guide: the arrow leaves the road for where its work
-- is, and once it is done, for whoever takes it; handing it in ends the trip. S.lead = { e, kind }.
S.lead = nil
local function finished(q)
	local QL = C_QuestLog
	if QL and QL.IsComplete then return QL.IsComplete(q) end
	return IsQuestComplete and IsQuestComplete(q) or false
end
S.finished = finished

-- Which leg a class quest in your log is on: "work" (with its spot), "handin", or nil (no spot known).
function S.legOf(e)
	if not S.has(e.q) then return nil end
	if finished(e.q) then return e.toAt and "handin" or nil, e.toAt end
	local at = S.workAt(e.q, e.inside)
	if at then return "work", at end
	return nil
end

function S.leadTo(e, quiet)
	local A = NR.arrow
	if not (A and A.detour) then return false end
	local kind, at = S.legOf(e)
	if not kind then return false end
	S.go(nil, true)
	S.door = nil
	S.lead = { e = e, kind = kind, at = at }
	A.detour({ at[1], at[2], at[3] }, kind == "handin" and (e.to or e.name) or e.name)
	if not quiet then
		NR.say((kind == "handin" and ("Follow the arrow to hand in %s to %s."):format(e.name, e.to or "the NPC who takes it")
			or ("Follow the arrow to finish %s."):format(e.name)) .. ofRoute(" Your route is paused."))
	end
	return true
end

-- At 60 the arrow goes on along the goal it is on (NakisEmber_Sixty): true when it does.
local function goesOn() return NR.sixty and NR.sixty.stopOver and NR.sixty.stopOver() or false end

-- The lead moves on by itself: one part of the work done, on to where the next is; all of it, on to the hand-in;
-- handed in, back to the road.
local function leadOn()
	local l = S.lead
	if not l then return end
	if not l.e.again and S.did(l.e.q) or not S.has(l.e.q) then
		S.lead = nil
		if NR.arrow and NR.arrow.detour then NR.arrow.detour(nil) end
		if not goesOn() and S.did(l.e.q) then NR.say("handed in." .. ofRoute(" Back on the route.")) end
		if NR.book and NR.book.redraw then NR.book.redraw() end
	elseif l.kind == "work" then
		local kind, at = S.legOf(l.e)
		if kind == "work" and at[1] == l.at[1] and at[2] == l.at[2] and at[3] == l.at[3] then return end
		if not S.leadTo(l.e) then
			if goesOn() then
				S.lead = nil
				if NR.arrow and NR.arrow.detour then NR.arrow.detour(nil) end
			else S.back() end
		end
		if NR.book and NR.book.redraw then NR.book.redraw() end
	end
end
NR.on("QUEST_LOG_UPDATE", function() if S.lead then leadOn() end end)
NR.on("QUEST_TURNED_IN", function() if S.lead then C_Timer.After(0.5, leadOn) end end)
NR.onBatch("skills", S.forget)      -- (a trade learned brings its quests)

-- A quest picked up (or handed in): drop it from the trip and aim at the next.
local function advance()
	S.forget()
	if #S.queue == 0 then return end
	local changed = false
	for k = #S.queue, 1, -1 do
		local q = S.queue[k].q
		if S.has(q) or not S.queue[k].again and S.did(q) then table.remove(S.queue, k) changed = true end
	end
	if changed then
		aimAt()
		if #S.queue == 0 and not goesOn() then NR.say(NR.atSixty and "picked up." or "side trip done. Back on the route.") end
	end
end
NR.on("QUEST_TURNED_IN", advance)
NR.on("QUEST_ACCEPTED", function() C_Timer.After(0.5, advance) end)
NR.on("PLAYER_LEVEL_UP", S.forget)
NR.on("QUEST_REMOVED", function() C_Timer.After(0.5, S.forget) end)

-- The arrow is on this quest: the first of the trip, or the one it leads. (By its number: after a reload the
-- pages hold another table for the same quest.)
function S.on(e)
	local at = S.lead and S.lead.e or S.queue[1]
	return e ~= nil and at ~= nil and (at == e or at.q ~= nil and at.q == e.q) or false
end

-- "Take me there" is still on after a reload or a new login: the trip is written down as you leave (the game
-- saves nothing without that moment either) and picked up once your quest log is in. A dungeon tab's trip starts
-- again by itself (Dungeon.lua), and an arrow you put somewhere else meanwhile is left alone.
S.KEEP = 12      -- quests at most
local KEPT = { "q", "name", "giver", "zone", "at", "to", "toAt", "again", "inside" }
local function slim(e)
	local out = {}
	for _, k in ipairs(KEPT) do out[k] = e[k] end
	return out
end
function S.save()
	local ch, A, D = NakisRoadChar, NR.arrow, NR.dungeon
	if not ch then return end
	ch.sideTrip = nil
	local trip = A and A.trip
	if not trip or D and (D.tripOf or D.hand) then return end
	local l, e = S.lead, S.queue[1]
	local at = l and l.at or e and e.at or nil
	if at and not (at[1] == trip[1] and at[2] == trip[2] and at[3] == trip[3]) then return end
	if l then ch.sideTrip = { lead = slim(l.e) }
	elseif e then
		local list = {}
		for k = 1, math.min(#S.queue, S.KEEP) do list[k] = slim(S.queue[k]) end
		ch.sideTrip = { list = list }
	elseif S.door and trip.name == S.door then ch.sideTrip = { door = S.door, at = { trip[1], trip[2], trip[3] }, bySide = S.bySide } end
end
function S.resume(tries)
	local ch, A, D = NakisRoadChar, NR.arrow, NR.dungeon
	local t = ch and ch.sideTrip
	if not (t and A and A.detour) then return end
	if A.trip or S.queue[1] or S.lead or S.door or D and D.tripOf then ch.sideTrip = nil return end
	if t.lead and not S.leadTo(t.lead, true) and not S.did(t.lead.q) and (tries or 0) < 5 then      -- the quest log is still on its way
		C_Timer.After(2, function() S.resume((tries or 0) + 1) end)
		return
	end
	ch.sideTrip = nil
	if type(t.list) == "table" then S.go(t.list, true)
	elseif t.door then
		S.door, S.bySide = t.door, t.bySide
		A.detour({ t.at[1], t.at[2], t.at[3] }, t.door)
	end
end
NR.on("PLAYER_LOGOUT", S.save)
NR.on("PLAYER_LOGIN", function() C_Timer.After(3, S.resume) end)

-- The class quests the road you are on already carries (0.50.80, the route's cls steps): the
-- foot line leaves those to the road. Kept per route table.
local roadOf, roadSet
function S.roadQuests()
	local route = NR.guide and NR.guide.route
	if route ~= roadOf then
		roadOf, roadSet = route, {}
		for _, s in ipairs(route and route.steps or {}) do
			if s.cls and s.q then roadSet[s.q] = true end
		end
	end
	return roadSet or {}
end

-- The trip somebody else set the arrow on: a trainer, a seller, the inn, a mark you clicked. (Your body, the box
-- "While you're here", a quest's giver and a dungeon's own steps are told elsewhere.)
function S.elsewhere()
	local t, D, N = NR.arrow and NR.arrow.trip, NR.dungeon, NR.near
	if not t or t.body or N and N.going and N.going() or D and D.here() then return nil end
	local function on(p) return p and p[1] == t[1] and p[2] == t[2] and p[3] == t[3] end
	if on(S.lead and S.lead.at or S.queue[1] and S.queue[1].at) or S.door and t.name == S.door or D and D.tripOf and on(D.leg) then return nil end
	return t
end
-- The card's line for the trip was clicked: over, whoever set it.
function S.stop()
	if not S.elsewhere() then return S.back() end
	if not (NR.dungeon and NR.dungeon.tripOf) then S.door, S.lead = nil, nil S.go(nil, true) end
	NR.arrow.detour(nil)
end

-- The card's foot line: the side trip you are on (and where, apart), or a class quest whose giver stands in the zone
-- you are in.
function S.alert()
	local t = S.elsewhere()
	if t then
		local place = NR.prof and NR.prof.placeName(t[1])
		return (NR.atSixty and "Arrow to " or "Side trip: ") .. (t.name or "the spot you picked"), place and place ~= t.name and "in " .. place or nil
	end
	local e = S.queue[1]
	if NR.atSixty and (e or S.lead) then      -- (said where the card shows another goal than the one the arrow is on)
		local l = S.lead
		if e then return ("Arrow to %s%s"):format(e.giver or e.name, e.zone and " in " .. e.zone or "") end
		return "Arrow to " .. (l.kind == "handin" and l.e.to or l.e.name)
	end
	local hand = not e and NR.dungeon and NR.dungeon.handLine and NR.dungeon.handLine()
	if hand then return hand end
	-- a dungeon's tab already says it on its card: no second line saying the same
	if (e or S.door) and NR.tabs and NR.tabs.dungeon and NR.tabs.dungeon() then return nil end
	if S.door and not e then return ("Side trip: the %s %s"):format(S.bySide and "side door of" or "entrance to", S.door) end
	if e then
		return ("Side trip: %s, from %s in %s%s"):format(e.name, e.giver or "the quest giver", e.zone or "?", #S.queue > 1 and (" (%d more after)"):format(#S.queue - 1) or "")
	end
	if NR.opt("quiet") or NR.atSixty then return nil end      -- (at 60 the class quests are a goal, not a nudge)
	local map = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	if not map then return nil end
	local className = UnitClass("player")
	local onRoad = S.roadQuests()
	for _, c in ipairs(S.classQuests()) do
		if not c.log and c.e.at and c.e.at[1] == map and not onRoad[c.e.q] then
			return ("%s quest here: %s, from %s"):format(className or "Class", c.e.name, c.e.giver or "a trainer")
		end
	end
end

-- ---------------------------------------------------------------- the page
local ROW_H = 26
local cards, rows              -- the list of dungeons with their pictures, and the list of quests
local picked          -- the dungeon or class quest showing in the detail pane
local view            -- "fit" | "all" | "class" | "after": what the page lists (nil until first opened)
local bestG           -- the dungeon's guide the offer would name for your level now (Dungeon.lua D.ranks): marked

local function onTrip(e)
	for _, q in ipairs(S.queue) do if q == e or q.q ~= nil and q.q == e.q then return true end end
	return false
end

local function levels(d) return d.lo == d.hi and tostring(d.lo) or (d.lo .. " to " .. d.hi) end

-- What the detail pane says about a dungeon, or about a class quest.
local function detail(it)
	if not it then return nil end
	if it.story then return NR.after60 and NR.after60.detail(it) or nil end
	local skin = NR.skin()
	local className = UnitClass("player") or "Class"
	if it.dungeon then
		local d = it.dungeon
		local at = S.entrance(d)
		local lines, first, go = {}, nil, {}
		local g, off = NR.dungeon and NR.dungeon.guide(d.id, d.name), {}      -- (what is not worth its way: under Also possible)
		for _, a in ipairs(g and NR.dungeon.route({ g = g, d = d }).also or {}) do off[a.st.q] = true end
		local wing = g and NR.dungeon.focusOf(g)
		for _, o in ipairs(d.open) do if not wing or NR.dungeon.ofWing(wing, o.e) then
			local e = o.e
			local meta = e.at and (((e.giver or e.drops) and ((e.giver or e.drops) .. ", ") or "") .. (e.zone or "")) or (e.src and "picked up inside") or "I don't know where yet"
			lines[#lines + 1] = { o.log and "done" or "pickup", e.name .. "  " .. NR.hex(NR.page().dim) .. meta .. "|r", (e.lv or 0) > 0 and e.lv or "", o.log and "good" or "next" }
			if not o.log and not e.src and e.at and not off[e.q] then      -- one picked up inside is no trip
				go[#go + 1] = e
				first = first or e
			end
		end end
		for _, e in ipairs(d.later) do
			lines[#lines + 1] = { "lock", e.name .. "  " .. NR.hex(NR.page().dim) .. ((e.min or 1) > (UnitLevel("player") or 1) and ("at level %d"):format(e.min) or "after an earlier quest") .. "|r", (e.lv or 0) > 0 and e.lv or "", "dim" }
		end
		local on = g and NR.dungeon.onTrip(g)                       -- its trip is the one on your card
		local trip = on == "all" or not on and first and onTrip(first)
		local door = on == "door" or S.door == d.name
		local where = at and zoneName(at[1])
		local best = bestG and NR.dungeon.guide(d.id, d.name) == bestG
		local fit = best and { "Best fit for your level", "good" } or d.fit == "now" and { "Fits your level", "good" } or d.fit == "ahead" and { ("From level %d"):format(math.max(1, d.lo - below())), "warn" } or { "Below your level", "dim" }
		local primary
		local all = NR.dungeon and NR.dungeon.tally(d) or #go
		local function toDoor() if not (g and NR.dungeon.begin(d, true)) then S.toDoor(d) end NR.book.redraw() end
		if trip or (door and #go == 0) then primary = { label = NR.atSixty and "Stop the arrow" or "Back to the route", fn = function() S.back() NR.book.redraw() end }
		elseif first then primary = { label = #go < all and ("Pick up %d of its %d quests"):format(#go, all) or #go == 1 and "Pick up its quest" or ("Pick up its %d quests"):format(#go),
			tip = "Follow the arrow to each quest giver, then to the entrance. Your route resumes when you're done." .. (#go < all and "\nThe others cost more travel than they pay: click one on the page to add it." or ""),
			fn = function() if not (g and NR.dungeon.begin(d)) then S.go(go) end NR.book.redraw() end }
		elseif at and not at.guess then primary = { label = "Take me to the entrance", tip = "The arrow points to the entrance. Your route waits for you.", fn = toDoor }
		else primary = { label = "Nothing to pick up yet", off = true } end
		local second
		if door and not trip and #go > 0 then second = { label = NR.atSixty and "Stop the arrow" or "Back to the route", fn = function() S.back() NR.book.redraw() end }
		elseif first and at and not at.guess and not door then second = { label = "Take me to the entrance instead", short = "Take me to the entrance", tip = "The arrow points to the entrance. Your route waits for you.", fn = toDoor } end
		if g then
			-- a dungeon with its own guide: its floor map, its level, what to bring, the way through
			local gl, gh = g.lo or d.lo, g.hi or d.hi
			local inside = NR.dungeon.here() == g
			local kind = d.raid and "Raid" or "Dungeon"
			if not first and not door and not (at and not at.guess) and g.door and g.door.map then
				primary = { label = "Take me to the entrance", tip = "The arrow points to the entrance. Your route waits for you.", fn = toDoor }
			end
			if inside then primary, second = nil, nil end
			local gLines = NR.dungeon.lines(d, g, NR.hex(NR.page().dim))
			local gHead = gLines[1] and gLines[1].head      -- the first heading sits where the pane's heading goes
			if gHead then table.remove(gLines, 1) end
			-- the picture: the dungeon's own floor map when the game has art for it; else its door on the world map
			--
			local floor = (g.floors and g.floors[1]) or (g.wings and g.wings[1].floors and g.wings[1].floors[1]) or nil
			local drawn = not (floor and C_Map and C_Map.GetMapArtLayers) or (K.mapArt(floor) and true or false)      -- a client that cannot say keeps the floor
			local doorPic = not drawn and at and { at[1], at[2], at[3] } or nil
			local spot = at and (at.guess and "Where its first quest starts. Click to open the Journey map there." or "Its entrance. Click to open the Journey map there.") or nil
			return {
				map = drawn and floor or nil, fy = 50, at = doorPic, span = doorPic and 38 or nil, title = d.name,
				-- its painting is a door to the Journey map; its floor (or its door on the world map) lies among the words
				heroClick = at and function() if NR.journey and NR.journey.lookAt then NR.journey.lookAt(at[1], at[2], at[3]) end end or function() end,
				heroTip = inside and "You're inside. The card updates as you defeat each boss." or spot,
				mapTip = doorPic and spot or "The game's own map of the dungeon.",
				dungeon = d, guide = g,
				sub = inside and "You are inside. The card shows the next stop." or (where and ("%s in %s"):format(kind, where) or kind) .. ", for " .. NR.dungeon.size(g),
				chips = { { gl == gh and ("Level %d"):format(gl) or ("Level %d to %d"):format(gl, gh), "dim" }, not inside and fit or nil,
					-- what its quests pay you, together (catch-up: the reward that makes a run worth the walk)
					(function() local w = NR.dungeon.worth and NR.dungeon.worth(d) return w and { w, "dim" } or nil end)(),
					door and { S.bySide and "The arrow is on its side door" or "The arrow is on its entrance", "accent" } or on and { "On your card", "accent" } or nil },
				head = gHead, lines = gLines,
				primary = primary, second = second,
			}
		end
		return {
			at = at and { at[1], at[2], at[3] } or nil, span = 38, title = d.name, dungeon = d,
			sub = at and (at.guess and ("Dungeon. Its quests start in %s"):format(where or "another zone") or ("Dungeon in %s"):format(where or "the world")) or "Dungeon",
			heroTip = at and (at.guess and "Where its first quest starts. Click to open the Journey map there." or "Its entrance. Click to open the Journey map there.") or nil,
			chips = { fit, door and { "The arrow is on its entrance", "accent" } or nil, (at and at.approx) and { "Entrance: about here", "dim" } or nil },
			tiles = {
				{ levels(d), "quest levels" },
				{ tostring(#go), "to pick up", #go > 0 and "accent" or nil },
				{ tostring(d.done), "handed in" },
			},
			head = (#d.open + #d.later) > 0 and "ITS QUESTS: PICK THEM UP BEFORE YOU GO IN" or "NO QUESTS LEFT TO PICK UP HERE", lines = lines,
			primary = primary, second = second,
		}
	end
	local e = it.e
	local pre = e.pre and #e.pre or 0
	local trip = onTrip(e)
	local st = it.st or (it.log and "log" or "open")
	local dim = NR.hex(NR.page().dim)
	local led = S.lead and S.on(e)
	local ready = st == "log" and S.finished(e.q)
	local workAt = st == "log" and not ready and S.workAt(e.q) or nil
	local function zoneOf(at) return at and zoneName(at[1]) or nil end
	-- the three steps: pick it up, do it, hand it in (then what follows, when there is more)
	local Q = NR.qdb and NR.qdb.get(e.q)
	local ask = Q and Q.text and (NR.dungeon and NR.dungeon.task and NR.dungeon.task({ task = Q.text:match("^[^\n]+") }) or Q.text) or nil
	local took, did = st == "log" or st == "done", st == "done" or ready
	local lines = {
		{ took and "done" or "pickup", ((e.itemName and not e.giver) and "It starts from %s%s" or "Pick it up from %s%s"):format(e.giver or (e.itemName and e.itemName .. (e.drops and ", dropped by " .. e.drops or "")) or "the quest giver", e.zone and (" " .. dim .. "in " .. e.zone .. "|r") or (it.d and (" " .. dim .. "in " .. it.d.name .. "|r") or "")),
			"", took and "good" or (st == "open" and "next" or "dim") },
		{ did and "done" or "job", workAt and ("Do it %sin %s|r"):format(dim, zoneOf(workAt) or (workAt[1] == (e.at or {})[1] and e.zone) or "the field") or "Do it",
			"", did and "good" or (st == "log" and "next" or "dim") },
	}
	if ask and ask ~= "" then lines[#lines + 1] = { sub = true, ask } end
	local toZone = zoneOf(e.toAt) or (e.toAt and e.at and e.toAt[1] == e.at[1] and e.zone) or nil
	lines[#lines + 1] = { st == "done" and "done" or "handin", ("Hand it in to %s%s"):format(e.to or "the person who takes it", toZone and (" " .. dim .. "in " .. toZone .. "|r") or ""),
		"", st == "done" and "good" or (ready and "next" or "dim") }
	local nx = S.nextOf(e)
	if nx then lines[#lines + 1] = { "next", ("Then: %s"):format(nx.name), (nx.lv or 0) > 0 and nx.lv or "", "dim" } end
	-- the button: the next thing to do for it
	local primary, body
	if led then
		primary = { label = NR.atSixty and "Stop the arrow" or "Back to the route", fn = function() S.back() NR.book.redraw() end }
		body = S.lead.kind == "handin" and "The arrow points to the hand-in. Your route waits for you." or "The arrow points to the quest spot, then to the hand-in once you are done."
	elseif st == "done" then primary, body = { label = "Handed in", off = true }, "Done. Nothing left to do for it."
	elseif st == "level" then primary, body = { label = ("Opens at level %d"):format(e.min or 1), off = true }, "You can pick it up at that level."
	elseif st == "pre" then primary, body = { label = "Opens after an earlier one", off = true }, "Hand in the quest before it first."
	elseif st == "log" then
		local kind = S.legOf(e)
		if kind == "handin" then primary = { label = "Take me to the hand-in", fn = function() S.leadTo(e) NR.book.redraw() end }
		elseif kind == "work" then primary = { label = "Take me to the quest spot", fn = function() S.leadTo(e) NR.book.redraw() end }
		else primary = { label = "In your log", off = true } end
		body = ready and "All done. Hand it in when you like." or "It is in your log. The map shows where to do it."
	elseif trip then
		primary, body = { label = NR.atSixty and "Stop the arrow" or "Back to the route", fn = function() S.back() NR.book.redraw() end }, not NR.atSixty and "Your route resumes when you pick up this quest." or nil
	elseif not e.at then
		primary, body = { label = "Location unknown", off = true }, (it.d and ("It starts inside %s."):format(it.d.name) or "Embertrace doesn't know where this quest giver is yet, so the arrow can't point you there.")
	else
		primary, body = { label = "Take me there", fn = function() S.go({ e }) NR.book.redraw() end }, "Follow the arrow to the quest giver. Your route resumes when you pick up the quest."
	end
	local second = it.d and { label = "Open its dungeon", fn = function() view, picked = "all", { dungeon = it.d } S.wantSee = true NR.book.redraw() end } or nil
	local chip = ({ done = { "Handed in", "dim" }, log = ready and { "Ready to hand in", "good" } or { "In your log", "good" },
		open = { "Ready to pick up", "good" }, level = { ("At level %d"):format(e.min or 1), "dim" }, pre = { "After an earlier one", "dim" } })[st]
	return {
		at = e.at and { e.at[1], e.at[2], e.at[3] } or nil, span = 38, title = e.name,
		sub = it.d and (className .. " quest, " .. it.d.name) or (className .. " quest"),
		chips = { chip },
		tiles = {
			{ (e.lv or 0) > 0 and tostring(e.lv) or "any", "quest level" },
			{ tostring(e.min or 1), "level you need" },
		},
		facts = {
			{ "From", e.giver or e.itemName or "not known yet" },
			{ "Where", e.at and ("%s  %.1f, %.1f"):format(e.zone or "?", e.at[2], e.at[3]) or (it.d and ("inside " .. it.d.name) or "I don't know where yet") },
			pre > 0 and { "Before it", pre == 1 and "1 earlier quest" or ("%d earlier quests"):format(pre) } or nil,
		},
		head = "THE STEPS", lines = lines,
		body = body, primary = primary, second = second,
	}
end

S.detailOf = function(it)
	local s = detail(it)
	if s then
		s.paint = S.paint
		local guards = it.dungeon and S.theirDoor and S.theirDoor(S.entrance(it.dungeon))
		if guards then s.call = guards end
		local at = s.at or it.dungeon and S.entrance(it.dungeon)
		s.scene = at and at[1] or 0
		s.names, s.kind = S.names(it)
		s.plain = it.e and not it.story      -- its lines are sentences, not names
		if s.at and not s.heroClick then s.heroClick = function() if NR.journey and NR.journey.lookAt then NR.journey.lookAt(s.at[1], s.at[2], s.at[3]) end end end
		s.mapTip = s.mapTip or s.heroTip or "Open this spot on the Journey map."
	end
	return s
end

local function same(a, b) return a and b and ((a.e and a.e == b.e) or (a.dungeon and b.dungeon and a.dungeon.name == b.dungeon.name)) or false end

-- ---------------------------------------------------------------- the pane
-- Everything about the one you picked, hung on the route's line: it scrolls under the wheel.
local view_                     -- the clipped window and the long sheet that moves inside it
local EDGE = 24                 -- the sheet's room at the left of the words, for a lit mark's glow
local ITEM = "|T([^:|]+):[^|]*|t |c%x%x%x%x%x%x%x%x(.-)|r"

local function rise(s)          -- "GET IN" -> "Get in"; a wing by its own name
	return s:sub(1, 1):upper() .. s:sub(2):lower()
end

-- Every name this pane knows, longest first, each with what it is: they wear their own colours in a sentence.
function S.names(it)
	local kind, list = {}, {}
	local function add(name, k) if type(name) == "string" and #name > 3 and not kind[name] then kind[name] = k list[#list + 1] = name end end
	local function quest(e)
		add(e.giver, "who") add(e.to, "who") add(e.drops, "who")
		add(e.zone, "place") add(e.toZone, "place") add(e.srcIn, "place")
	end
	if it.e and not it.story then quest(it.e) end
	local d = it.dungeon or it.d
	if d then
		for _, o in ipairs(d.open or {}) do quest(o.e) end
		for _, e in ipairs(d.later or {}) do quest(e) end
		local g = it.dungeon and NR.dungeon and NR.dungeon.guide(d.id, d.name)
		for _, w in ipairs(g and (g.wings or { g }) or {}) do for _, st in ipairs(w.stops or {}) do add(st.name, "who") end end
		for _, o in ipairs(it.dungeon and d.open or {}) do add(o.e.name, "quest") end
		for _, e in ipairs(it.dungeon and d.later or {}) do add(e.name, "quest") end
		add(d.name, "place")
	end
	table.sort(list, function(a, b) return #a > #b end)
	return list, kind
end
local function tint(text, list, kind, skin)
	if not list or text:find("|c", 1, true) then return text end
	local held, n = {}, 0
	for _, name in ipairs(list) do
		if text:find(name, 1, true) then
			text = text:gsub(name:gsub("%p", "%%%0"), function() n = n + 1 held[n] = name return "\1" .. n .. "\2" end)
		end
	end
	if n == 0 then return text end
	local handed = text:find("^Hand in ") and "quest"          -- (a quest named after the one who gives it)
	return (text:gsub("\1(%d+)\2", function(i) local w = held[tonumber(i)] return NR.hex(skin.words[handed or kind[w]]) .. w .. "|r" end))
end

-- What a quest asks, and apart from it the rest of its facts: where the work is, who takes it, what it leads to.
local FACTS = { " Where to do it", " You do it ", " Hand it in to ", " Part of it ", " It also ", " The way there", " It leads ", " You can skip " }
local function parts(text, list)
	local cut = #text + 1
	for _, f in ipairs(FACTS) do cut = min(cut, text:find(f, 1, true) or cut) end
	local gives = text:find("%. [^%.]- gives it[,%.]")
	if gives then cut = min(cut, gives + 1) end
	local ask, rest = text:sub(1, cut - 1), text:sub(cut + 1)
	-- (the ask has named everyone the work is on: they are not named twice)
	local a, b = rest:find("Where to do it: .-%.")
	if a then
		local work, all, any = rest:sub(a, b), true, false
		for _, name in ipairs(list or {}) do
			if work:find(name, 1, true) then any = true if not ask:find(name, 1, true) then all = false end end
		end
		if any and all then rest = (rest:sub(1, a - 1) .. rest:sub(b + 1)):gsub("^%s+", "") end
	end
	return ask, rest
end

-- a reward's row answers the mouse with the game's own box for the item
local function besideItem(b, self)
	if self.say then b.line(self.say, "quiet") end
	if self.more then b.does("Click", self.more) end
end
local function overItem(self) NR.tips.item(self, self.id, besideItem, "ANCHOR_LEFT") end
local function makeThing(f)
	local h = CreateFrame("Button", nil, f)
	h:SetScript("OnEnter", overItem)
	h:SetScript("OnLeave", function() NR.tips.leave() end)
	h:SetScript("OnClick", NR.timed(function(self) if self.fn then self.fn() end end))
	return h
end

local function buildView(d)
	local f = CreateFrame("Frame", nil, d)
	if f.SetClipsChildren then f:SetClipsChildren(true) end
	local c = CreateFrame("Frame", nil, f)
	c:SetPoint("TOPLEFT") c:SetSize(100, 100)
	view_ = { f = f, c = c, pen = NR.picker.pen(c), off = 0, max = 0, h = 0, hits = {} }
	-- over it: the soft edges, and the thumb
	local o = CreateFrame("Frame", nil, f)
	o:SetAllPoints() o:SetFrameLevel((c:GetFrameLevel() or 1) + 8)
	view_.head, view_.foot = K.flat(o, "ARTWORK"), K.flat(o, "ARTWORK")
	view_.head:SetPoint("TOPLEFT") view_.head:SetPoint("TOPRIGHT") view_.head:SetHeight(22)
	view_.foot:SetPoint("BOTTOMLEFT", 0, -1) view_.foot:SetPoint("BOTTOMRIGHT", 0, -1) view_.foot:SetHeight(17)      -- (one further than what it covers: the tip of the next mark showed under it)
	view_.rail, view_.thumb = K.flat(o, "ARTWORK", 1), K.flat(o, "ARTWORK", 2)
	K.thin(view_.rail, "w", 2) K.thin(view_.thumb, "w", 3)
	view_.rail:SetPoint("TOPRIGHT", -2, 0) view_.rail:SetPoint("BOTTOMRIGHT", -2, 0)
	-- the dungeon's floor (or its door on the world map), in the sheet with the words
	local m = K.chart(c)
	view_.map = m
	local cut = m.CreateMaskTexture and m:CreateMaskTexture(nil, "ARTWORK")      -- (one for all four corners: a tile takes three at most)
	if cut then
		cut:SetTexture(D.ART .. "cut-wide", "CLAMP", "CLAMP")
		cut:SetAllPoints(m)
		rawset(m, "cuts", { cut })
	end
	m.ring, m.pin = K.glyph(m.over, "glow", 30, "ARTWORK", 1), K.glyph(m.over, "pin", 20, "OVERLAY")
	m:EnableMouse(true)
	m:SetScript("OnEnter", function(self) local s = NR.book.shown if s and s.mapTip then K.tip(self, s.mapTip, nil, "ANCHOR_LEFT") end end)
	m:SetScript("OnLeave", K.hideTip)
	m:SetScript("OnMouseUp", NR.timed(function() local s = NR.book.shown if s and s.at and s.heroClick then s.heroClick() end end))
	f:EnableMouseWheel(true)
	f:SetScript("OnMouseWheel", NR.timed(function(_, delta) S.scroll(delta) end))
	S.sheet, d.sheet = view_, f      -- (the pane is every painted page's: it puts the sheet away for the others)
end

-- Moves the sheet by the wheel; only its place changes, nothing is written again.
function S.scroll(delta)
	local v = view_
	v.off = max(0, min(v.max, v.off - delta * 66))
	v.c:ClearAllPoints()
	v.c:SetPoint("TOPLEFT", 0, v.off)
	v.head:SetShown(v.off > 0) v.foot:SetShown(v.off < v.max)
	v.rail:SetShown(v.max > 0) v.thumb:SetShown(v.max > 0)
	if v.max > 0 then
		local size = max(20, v.h * v.h / (v.h + v.max))
		v.thumb:SetHeight(size)
		v.thumb:ClearAllPoints()
		v.thumb:SetPoint("TOPRIGHT", v.f, "TOPRIGHT", -2, -floor((v.h - size) * v.off / v.max + 0.5))
	end
	-- what has scrolled out of the window answers no mouse
	v.map:SetShown(v.mapY and v.mapY + v.mapH > v.off and v.mapY < v.off + v.h or false)
	for _, h in ipairs(v.hits) do h:SetShown(h.y + h.tall > v.off and h.y < v.off + v.h) end
	NR.tips.refresh()      -- a box must not stay behind for a row that has moved on
end

-- The facts under the name, spread from edge to edge on one line; on lines of their own where they are too many.
local function facts(s, pen, skin, y, cw)
	local x0, list, sum = NR.book.PANE_L, {}, 0
	local function add(text, c, ring)
		local t = pen:words("small", text, c, 0, 0)
		local w = math.ceil(t:GetStringWidth() or 60) + (ring and 18 or 0)
		list[#list + 1] = { t = t, w = w, ring = ring }
		sum = sum + w
	end
	local where = s.sub and s.sub:match("^Dungeon in (.+)$")
	if s.sub then add(where or s.sub, where and skin.words.place or skin.sub) end
	for i = 1, 4 do
		local c = s.chips and s.chips[i]
		if c then add((c[1]:gsub("^Best fit for your level$", "Best fit")), c[2] == "dim" and skin.text or K.deepen(skin[c[2]] or skin.accent, skin.ground, 4.5), c[2] == "accent") end
	end
	local n = #list
	local gap = n > 1 and min(300, (cw - sum) / (n - 1)) or 0
	local spread = gap >= 14
	local x = x0
	for _, it in ipairs(list) do
		if not spread and x > x0 and x + it.w > x0 + cw then x, y = x0, y + 20 end
		if it.ring then NR.picker.ring(pen, skin, x + 7, y) end
		it.t:ClearAllPoints()
		it.t:SetPoint("LEFT", NakisRoadDetail, "TOPLEFT", floor(x + (it.ring and 18 or 0) + 0.5), -y)
		x = x + it.w + (spread and gap or 16)
	end
	return y
end

function S.paint(d, s, shellPen)
	local skin, P, B = NR.skin(), NR.picker, NR.book
	if not view_ then buildView(shellPen.frame) end
	local v = view_
	v.f:Show()
	local cw, h, t = P.room()
	local function L(a, b) return floor(a + (b - a) * t + 0.5) end
	if s.dungeon then
		local w, tall = d.scene.pic:GetWidth() or 0, d.scene.pic:GetHeight() or 0
		if w <= 0 then w, tall = 436, 227 end
		if S.art then S.art(d.scene.pic, s.dungeon, w, tall, 1) end
	end
	local y = P.hero() - L(12, 26)
	P.name(d, y, L(24, 29), cw)
	y = facts(s, shellPen, skin, y + L(23, 30), cw)
	P.foot(s, shellPen, skin)

	local top = y + L(12, 23)
	local foot = (s.primary or s.second) and L(66, 74) or 20
	if s.second and d.primary:IsShown() and d.primary:GetWidth() + 18 + d.second:GetWidth() > cw then foot = foot + 10 end      -- the link lies under the button
	v.f:ClearAllPoints()
	v.f:SetPoint("TOPLEFT", d, "TOPLEFT", B.PANE_L - EDGE, -top)
	v.f:SetSize(cw + EDGE + 16, h - top - foot)
	v.h = h - top - foot
	local ground, up = skin.ground, P.ground(skin, 0.6)
	D.fade(v.head, "VERTICAL", up, 0, up, 1) D.fade(v.foot, "VERTICAL", ground, 1, ground, 0)
	K.paintRail(v.rail, v.thumb, skin)
	if v.title ~= s.title then v.title, v.off, v.reveal = s.title, 0, nil end      -- a different thing picked: from its top, or at what you chose on it

	-- the page draws again on every kill and pick-up: where nothing on the sheet changed, it stands as it is
	local sig = { s.title, cw, h, top, s.body or "", s.map or 0, s.at and s.at[2] or 0 }
	for _, l in ipairs(s.lines or {}) do sig[#sig + 1] = tostring(l.head or l[2] or l[1]) .. (l.sub and (l.done and "+" or l.goal) or l.sub and "" or tostring(l[1]) .. tostring(l[4])) sig[#sig + 1] = l.tipMore or l.item and l.item .. l[1] .. (l.more or "") .. (l.say or "") or "" end
	for _, f in pairs(s.tiles or {}) do sig[#sig + 1] = f[1] end
	sig[#sig + 1] = (s.intro or "") .. (s.call or "") .. (s.prize and s.prize.item or "")
	sig = table.concat(sig, "\1")
	if v.sig == sig and v.skin == skin and v.map.zone ~= false then S.scroll(0) return end
	v.sig, v.skin = sig, skin

	local pen, m = v.pen, v.map
	pen:start()
	for k = #v.hits, 1, -1 do v.hits[k] = nil end
	m:Hide()
	v.mapY = nil
	local yy = 0
	local names, kind = s.names, s.kind
	local function para(role, text, c, x, w, side)
		local fs = pen:words(role, text, c, EDGE + x, yy + 9, w or cw - x, side, 60)
		if fs.SetSpacing then fs:SetSpacing(2) end
		yy = yy + max(16, math.ceil(fs:GetStringHeight() or 14)) + 1
		return fs
	end
	local wings = {}
	for _, w in ipairs(s.guide and s.guide.wings or {}) do if w.name then wings[w.name:upper()] = w.name end end

	-- the game's box for an item, over its row; `l`: a line that says more there, or does something when clicked
	local function over(id, x, y, tall, l)
		local h = pen.take("thing", makeThing)
		local new = h.id ~= id
		h.id, h.y, h.tall, h.say, h.more, h.fn = id, y, tall, l and l.say or false, l and l.more or false, l and l.fn or false
		if new and NR.tips.owns(h) then overItem(h) end      -- pooled: another item's row now
		h:SetPoint("TOPLEFT", v.c, "TOPLEFT", x, -y)
		h:SetSize(cw + EDGE - x, tall)
		v.hits[#v.hits + 1] = h
	end
	-- its picture, `size` high, its middle at x, y
	local function picture(id, size, x, y)
		local pic = pen.take("icon" .. size, function(f) return D.icon(f, size) end)
		pic:SetPoint("CENTER", v.c, "TOPLEFT", x, -y)
		pic:set(C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id) or GetItemIcon and GetItemIcon(id), skin.words.item, skin)
	end
	-- a thing: its picture, its name, and a line on it
	local function thing(l, x)
		local top = yy
		picture(l.item, 26, EDGE + x + 13, yy + 18)
		yy = yy - 1
		para("small", l[1], skin.words.item, x + 34)      -- (a long name takes two lines in a small book)
		para("small", l[2], l.got and skin.good or skin.sub, x + 34)
		over(l.item, EDGE + x, top, yy - top, l)
	end
	if s.intro then yy = yy + 2 para("small", s.intro, skin.sub, 0) yy = yy + 6 end
	if s.prize then yy = yy + 4 thing(s.prize, 0) yy = yy + 8 end      -- what it is all for
	if s.call then para("small", s.call, skin.text, 0) yy = yy + 6 end      -- what to do here, a little brighter
	-- its figures and what is known of it, in a line and in pairs
	local n = s.tiles and #s.tiles or 0
	for i = 1, n do
		local it = s.tiles[i]
		local x = EDGE + (i - 1) * min(150, floor(cw / n))
		pen:words("numBig", it[1], skin[it[3] or "text"] or skin.text, x, 12)
		pen:words("small", it[2], skin.sub, x, 34)
	end
	if n > 0 then yy = 52 end
	for i = 1, 6 do
		local f = s.facts and s.facts[i]
		if f then
			pen:words("small", f[1], skin.dim, EDGE, yy + 9, 66)
			para("small", tint(f[2], names, kind, skin), skin.text, 72)
			yy = yy + 2
		end
	end

	local mapped = false
	local function map()
		mapped = true
		local at, tall = s.at, floor(min(cw * 0.42, 190))
		m:ClearAllPoints()
		m:SetPoint("TOPLEFT", v.c, "TOPLEFT", EDGE, -yy - 2)
		m:SetSize(cw - 4, tall)
		local has
		if at then has = m:view(at[1], at[2], at[3], s.span or 38, cw - 4, tall, skin.light and 1 or 0.9)
		else has = m:view(s.map, 50, s.fy or 50, 100, cw - 4, tall, skin.light and 1 or 0.9) end
		if not (has and m.used > 0) then return end
		m.pin:SetShown(at and true or false) m.ring:SetShown(at and true or false)
		if at then
			local px, py = m:pt(at[2], at[3])
			m.pin:ClearAllPoints() m.pin:SetPoint("BOTTOM", m, "TOPLEFT", px, -py)
			m.ring:ClearAllPoints() m.ring:SetPoint("CENTER", m, "TOPLEFT", px, -py)
			K.paint(m.pin, skin.text) K.paint(m.ring, skin.accent, 0.55)
		end
		v.mapY, v.mapH = yy, tall
		yy = yy + tall + 14
	end
	-- the line everything hangs on, from the first mark of a part to its last
	local from, last
	local function thread()
		if from and last > from and not s.loose then      -- (loose: things side by side, not one after the other)
			local l = pen:flat("BORDER")
			K.thin(l, "w", 2)
			l:SetPoint("TOP", v.c, "TOPLEFT", EDGE + 7, -from)
			l:SetHeight(last - from)
			D.fade(l, "VERTICAL", skin.far, 1, D.mix(skin.accent, skin.far, 0.25), 1)
		end
		from = nil
	end
	local function heading(text, say)      -- say: a word at its right end
		thread()
		local wing = wings[text]
		yy = yy + (yy > 0 and (wing and 4 or 12) or 0)
		pen:words(wing and "bold" or "head", wing or rise(text), wing and skin.text or skin.head, EDGE, yy + 12, cw)
		if say then pen:words("small", say, skin.sub, EDGE + cw, yy + 13, cw * 0.6, "RIGHT") end
		yy = yy + (wing and 27 or 34)
		if not mapped and (s.at and text == "GET IN" or s.map and text == "INSIDE") then map() end
	end
	if s.head then heading(s.head, s.headSay) end

	-- a small patch of ground behind a mark the line should not run through
	local function patch(shape, size, at)
		local pg = pen.take(shape, function(f) return D.mark(f, shape, size, "ARTWORK", 0) end)
		pg:SetPoint("CENTER", v.c, "TOPLEFT", EDGE + 7, -at)
		K.paint(pg, P.ground(skin, 0.3))
	end
	local show, shown             -- what a click has opened: its first line, and where it ends
	local lit = false             -- the first thing to do now is the lit stop
	local X, same_ = 28, nil      -- same_: the hand-in the "from" line has already told of
	for i, l in ipairs(s.lines or {}) do
		local nextL = s.lines[i + 1]
		if l.apart then thread() end      -- it does not follow from the one above
		if l.head then heading(l.head)
		elseif l.sub and l.item then      -- a thing the stop above takes: its picture, its name, and who has it
			if not s.lines[i - 1].sub then yy = yy + 5 end
			thing(l, X)
			yy = yy + (nextL and nextL.sub and 6 or 12)
			if s.reveal and not (nextL and nextL.sub) then show = yy end
		elseif l.sub and l.goal then      -- a part of the quest above, as the card lists it: a small diamond (a tick once done), what to do, the live count
			yy = yy + (s.lines[i - 1].goal and 2 or 5)
			local mark = pen.take("goal", function(f) return D.mark(f, "goal", 15, "ARTWORK", 1) end)
			D.shape(mark, l.done and "tick" or "goal", l.done and 16 or 15)
			mark:SetPoint("CENTER", v.c, "TOPLEFT", EDGE + X + 6, -(yy + 9))
			K.paint(mark, l.done and skin.good or skin.goal)
			pen:words("small", l.goal, skin.soft, EDGE + cw - (s.flush and 0 or 8), yy + 9, nil, "RIGHT")
			local name = l.kind and NR.hex(skin.words[l.kind]) .. l[1] .. "|r" or l[1]
			para("small", l.act and l.act .. " " .. name or name, l.done and skin.goalDone or skin.soft, X + 21, cw - X - 21 - 44)
			if not (nextL and nextL.sub) then yy = yy + 9 end
		elseif l.sub then
			local text = l[1]:gsub("about under", "under")
			if text:find("|c", 1, true) then          -- what it pays: its things in rows of their own, each with its icon
				local rest, k = text, 0
				local choice, given
				if l.pays and NR.dungeon.rewards then choice, given = NR.dungeon.rewards(l.pays) end      -- its rows come in this order
				while rest ~= "" do
					local a, b, icon, name = rest:find(ITEM)
					local a2, b2, name2 = rest:find("|c%x%x%x%x%x%x%x%x(.-)|r")
					if a2 and (not a or a2 < a) then a, b, icon, name = a2, b2, nil, name2 end
					local words = (a and rest:sub(1, a - 1) or rest):gsub("^[,%.]%s*", ""):gsub("^%s+", ""):gsub("%s+$", "")
					if words ~= "" and words ~= "or" and words ~= "and" and words ~= "." then para("small", words, skin.sub, X) end
					if not a then break end
					yy = yy + 2
					local pic = pen.take("icon", function(f) return D.icon(f, 22) end)
					pic:SetPoint("TOPLEFT", v.c, "TOPLEFT", EDGE + X, -yy)
					pic:set(icon and (tonumber(icon) or icon), skin.words.item, skin)
					pen:words("small", name, skin.words.item, EDGE + X + 33, yy + 11, cw - X - 33)
					k = k + 1
					local id = choice and (choice[k] or given[k - #choice])
					if id then over(id, EDGE + X, yy, 24) end
					yy = yy + 25
					rest = rest:sub(b + 1)
				end
			else
				local ask, rest = "", text
				if not (s.lines[i - 1] or {}).sub and not text:find("^Pays") then
					if same_ then text = text:gsub(same_, "", 1) same_ = nil end
					ask, rest = parts(text, names)
				end
				if ask ~= "" then para("small", tint(ask, names, kind, skin), skin.soft, X) end
				if rest ~= "" then para("small", tint(rest, names, kind, skin), skin.sub, X) end
			end
			if not (nextL and nextL.sub) then
				yy = yy + 9
				if s.reveal then show = yy end
			end
		else
			-- a stop: its mark on the line, its name, and in a quieter line what there is to say of it
			local at, faint = yy + 10, l.unsure and 0.72 or 1
			local name, meta = l[2]:match("^(.-)  (|c%x%x%x%x%x%x%x%x.*)$")
			name = (name or l[2]):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
			meta = meta and meta:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("  ", ", ") or nil
			if name:sub(1, 2) == "+ " then name = name:sub(3) end
			local g, tone = l[1], l[4]
			local boss, taker = g == "elite" or l.tex, g == "handin" and not s.plain
			local quest = not (boss or taker or s.plain or l.door) and (g == "pickup" or g == "lock" or g == "job" or g == "skipped" or g == "done" and s.dungeon)
			local c = boss and skin.words.who or taker and skin.words.who or meta and (meta == "bring it" or meta == "in your bags") and skin.words.item or quest and skin.words.quest or skin.text
			if l.door and tone == "dim" then c = skin.sub end      -- a way in you have no key for
			if not (quest or boss or taker) then name = tint(name, names, kind, skin) end
			if tone == "dim" and (quest or s.plain and (g == "lock" or g == "dot" and not s.loose)) then c = D.mix(c, skin.ground, 0.25) end
			local now = not lit and not l.choice and (tone == "next" or tone == "accent")
			local markKind = g == "pickup" and "pick" or g == "handin" and "hand" or (g == "job") and "take" or boss and "fight" or g == "done" and "done" or g == "travel" and "go"
			if now then
				lit = true
				v.now = v.now or D.now(v.c, 24)
				v.now.gem:ClearAllPoints()
				v.now.gem:SetPoint("CENTER", v.c, "TOPLEFT", EDGE + 7, -at)
				v.now:set(markKind or "take", skin)
			elseif l.choice then          -- one of several to choose from: a hollow diamond, filled for the one you chose
				pen:mark("go", 16, EDGE + 7, at)
				if l.choice == "on" then
					local fill = pen.take("chosen", function(f) return D.mark(f, "gem", 9, "OVERLAY") end)      -- (over the hollow one)
					fill:SetPoint("CENTER", v.c, "TOPLEFT", EDGE + 7, -at)
					K.paint(fill, skin.accent)
					c = skin.head
				end
			elseif markKind then
				if markKind == "fight" or markKind == "go" then patch("gem", 15, at) end      -- a hollow mark: the line stops at its edge
				local mk = pen:mark(markKind, 16, EDGE + 7, at, faint)
				if tone == "dim" and not boss then mk:SetAlpha(0.6) end
			else
				local small = g == "dot" and (s.loose or s.plain and tone == "dim")
				if not s.loose then patch("bead", small and 12 or 20, at) end
				pen:glyph(g or "dot", small and (s.loose and 7 or 8) or 14, skin[tone or "dim"] or skin.dim, EDGE + 7, at)
			end
			from, last = from or at, at
			local head = yy
			if nextL and nextL.sub then shown = head end
			local right = l[3] ~= nil and l[3] ~= "" and tostring(l[3]) or nil
			local room = cw - X - 12 - (right and 28 or 0) - (l.unsure and 16 or 0) - (l.tex and 26 or l.item and 24 or 0)
			if l.num then name = NR.hex(skin.sub) .. l.num .. "|r  " .. name end      -- a dungeon's step wears the number its card and the maps say
			local fs = pen:words("body", name, c, EDGE + X, at, room, nil, 3)
			fs:SetAlpha(faint)
			if right then pen:words("small", right, skin.sub, EDGE + cw - (s.flush and 0 or 8), at, nil, "RIGHT") end
			if l.unsure then pen:glyph("ring", 8, skin.dim, EDGE + cw - 12, at, 0.8) end
			if l.tex then            -- the journal's own picture of a boss, small, at the end of its line
				local pic = pen.take("face", function(f) return D.icon(f, 20) end)
				pic:SetPoint("CENTER", v.c, "TOPLEFT", EDGE + cw - (l.unsure and 34 or 18), -at)
				pic:set(l.tex, nil, skin)
			end
			yy = yy + max(20, math.ceil(fs:GetStringHeight() or 16) + 1)
			if meta and meta ~= "" then
				if g == "pickup" and tone == "next" and meta:find(", ") and not meta:find("^from ") and not meta:find("^likely ") then meta = "from " .. meta end
				local who, place = meta:match("^from ([^,]+), ([^,]+)$")
				if who and place ~= "inside" and not (kind and kind[who]) then
					meta = "from " .. NR.hex(skin.words.who) .. who .. "|r, " .. NR.hex(skin.words.place) .. place .. "|r"
				else meta = tint(meta, names, kind, skin) end
				who, place = l[2]:match("|c%x%x%x%x%x%x%x%x([^,|]+), ([^,|]+)|r$")
				local back = who and nextL and nextL.sub and (" Hand it in to %s in %s."):format(who, place)
				if back and nextL[1]:find(back, 1, true) then
					same_ = back:gsub("%p", "%%%0")
					meta = meta .. ". Hand it in there too"
				end
				para("small", meta, (tone == "good" or s.plain and now and g == "handin") and skin.good or skin.sub, X, l.item and cw - X - 36):SetAlpha(faint)
			end
			if l.item then
				picture(l.item, 28, EDGE + cw - 14, head + 18)
				over(l.item, EDGE, head, yy - head, l)
			elseif l.tip then
				local hit = pen:hit(EDGE, head, cw - 6, yy - head, l.tip, l.tipMore, l.fn or g == "travel" and s.heroClick or nil)
				hit.y, hit.tall = head, yy - head
				v.hits[#v.hits + 1] = hit
			end
			if not (nextL and nextL.sub) then yy = yy + (boss and 5 or 9) end
		end
	end
	if v.now then v.now:shown(lit) end
	thread()
	if not mapped and not s.noMap and (s.at or s.map) then yy = yy + 8 map() end      -- (noMap: the picture on top is that map already)
	if s.body then yy = yy + 4 para("small", s.body, skin.sub, 0) end
	pen:stop()
	v.c:SetSize(cw + EDGE + 16, yy + 10)
	v.max = yy + 6 - v.h
	if v.max < 8 then v.max = 0 end      -- (only the last line's own air is over: nothing to roll to)
	if v.reveal ~= s.reveal and show then v.off = max(min(max(v.off, show + 30 - v.h), shown - 14), 0) end      -- all of it in view with the row after it, its name before the rest
	v.reveal = s.reveal
	S.scroll(0)
end

-- ---------------------------------------------------------------- the list
-- One dungeon: its picture, its name, its levels and how it fits you, what waits to be picked up.
local PW, PH = 162, 75
local function paintCard(c, it)
	local skin = NR.skin()
	local d = it.dungeon
	c.it = it
	local on = same(it, picked)
	c.pic:SetSize(PW, PH)
	if S.art then S.art(c.pic, d, PW, PH, (on or c.hot) and 1.08 or skin.light and 0.96 or 0.84) end
	c.lamp:SetSize(PW + 96, PH + 70)
	K.paint(c.lamp, skin.accent, on and (skin.light and 0.35 or 0.5) or 0)
	local x, tight = NR.book.PAD + PW + 20, PH < 60
	local w = (cards.across or 462) - x - 8
	local best = bestG and NR.dungeon.guide(d.id, d.name) == bestG
	c.name:SetText(d.name)
	local _, whole = K.shrink(c.name, w, tight and { "title", "head" } or { "title" })
	if not whole then                       -- "Temple of Atal'Hakkar" says it as well, and stays as large as the others
		c.name:SetText((d.name:gsub("^The ", "")))
		K.shrink(c.name, w, { "title", "head", "body" })
	end
	if tight or (c.name:GetUnboundedStringWidth() or 0) > w then      -- ("Excavation Site: Wetlands" in a middling window)
		local face = K.typeOf("title", skin)[1]
		for size = 17, 12, -1 do
			K.setFont(c.name, face, size)
			if (c.name:GetStringWidth() or 0) <= w then break end
		end
	end
	K.ink(c.name, on and skin.head or c.hot and skin.text or D.mix(skin.soft, skin.sub, 0.4))
	c.lv:SetText(levels(d))
	-- the one the dungeon offer would name for your level now: its levels in the look's colour (and first)
	K.ink(c.lv, best and skin.accent or skin.soft)
	local fit = best and "Best fit" or d.fit == "now" and (d.raid and "A raid" or "Fits your level") or d.fit == "ahead" and ("From level %d"):format(max(1, d.lo - below())) or "Below your level"
	c.fit:SetText(fit)
	local lead = tight and 62 or 70
	c.fit:SetText("Below your level")         -- (the longest of them: the same column in every row)
	if (c.fit:GetStringWidth() or 0) > w - lead - 1 then lead = min(lead, 58) end
	c.fit:SetText(fit)
	if (c.fit:GetStringWidth() or 0) > w - lead - 1 then c.fit:SetText(best and "Best fit" or d.fit == "now" and "Fits" or d.fit == "ahead" and ("From %d"):format(max(1, d.lo - below())) or "Below you") end
	K.ink(c.fit, K.deepen(d.fit == "now" and skin.good or best and skin.good or d.fit == "ahead" and skin.title or skin.sub, skin.ground, 4.5))
	local n, carried, within = NR.dungeon.tally(d)             -- to pick up on the way, in your log, picked up inside
	local words, tone, mark
	if n > 0 then words, tone, mark = (n == 1 and "1 quest to pick up" or ("%d quests to pick up"):format(n)), skin.words.quest, "pick"
	elseif carried > 0 then words, tone, mark = "its quests are in your log", skin.good, "done"
	elseif within > 0 then words, tone, mark = (within == 1 and "1 quest starts inside" or ("%d quests start inside"):format(within)), skin.sub, "pick"
	elseif #d.later > 0 then words, tone, mark = (#d.later == 1 and "1 quest, later on" or ("%d quests, later on"):format(#d.later)), skin.dim, "lock"
	elseif d.done > 0 then words, tone, mark = "every quest handed in", skin.good, "done"
	else words, tone, mark = "no quests, just the way through", skin.dim, "peak" end
	c.meta:SetText(words)
	if mark == "peak" and (c.meta:GetUnboundedStringWidth() or 0) > w - 21 then c.meta:SetText("no quests here") end
	K.ink(c.meta, (on or c.hot) and tone or D.mix(tone, skin.ground, 0.14))
	local stop = mark == "pick" or mark == "done"
	c.icon:SetShown(not stop) c.stop:SetShown(stop)
	if stop then D.stop(c.stop, mark, skin, 16) c.stop:SetAlpha(n > 0 and (on and 1 or 0.85) or 0.6) else K.setGlyph(c.icon, mark) K.paint(c.icon, tone) end
	local mid = tight and 1 or 3
	c.name:SetPoint("LEFT", c, "TOPLEFT", x, -(tight and 9 or 14))
	c.lv:SetPoint("LEFT", c, "TOPLEFT", x, -(PH / 2 + mid))
	c.fit:SetPoint("LEFT", c, "TOPLEFT", x + lead, -(PH / 2 + mid))
	c.icon:SetPoint("CENTER", c, "TOPLEFT", x + 7, -(PH - (tight and 8 or 10))) c.stop:SetPoint("CENTER", c, "TOPLEFT", x + 7, -(PH - (tight and 8 or 10)))
	c.meta:SetPoint("LEFT", c, "TOPLEFT", x + 21, -(PH - (tight and 8 or 10)))
	c.name:SetWidth(w) c.fit:SetWidth(w - lead) c.meta:SetWidth(w - 21)
end

local function makeCard(c)
	c.it = false
	c.lamp = c:CreateTexture(nil, "BACKGROUND")
	c.lamp:SetTexture(D.ART .. "lamp")
	c.pic = c:CreateTexture(nil, "BORDER")
	c.pic:SetPoint("TOPLEFT", NR.book.PAD, 0)
	c.lamp:SetPoint("CENTER", c.pic, "CENTER")
	D.cut(c, c.pic, "cut-wide")
	c.name, c.lv, c.fit, c.meta = K.text(c, "title"), K.text(c, "small"), K.text(c, "small"), K.text(c, "small")
	c.icon, c.stop = K.glyph(c, "lock", 14, "ARTWORK"), D.mark(c, "pick2", 16)
	for _, t in ipairs({ c.name, c.fit, c.meta }) do t:SetWordWrap(false) end
	c:SetScript("OnClick", NR.timed(function(self) if self.it then picked = self.it NR.book.redraw() end end))
	c:SetScript("OnEnter", function(self) self.hot = true if self.it then paintCard(self, self.it) end end)
	c:SetScript("OnLeave", function(self) self.hot = false if self.it then paintCard(self, self.it) end end)
end

local META_W = 150
local ROLES, ROW_TWO, slim = { "body", "small" }, 42, false          -- a narrow list: where a quest stands for you goes under its name, so the name keeps the line
local function paintRow(r, it)
	local skin = NR.skin()
	local e = it.e
	r.it = it
	r.on = same(it, picked)
	r:wash()
	-- where it stands for you: handed in, in your log, open now, or later
	local st = it.st or (it.log and "log" or "open")
	local mark, tone, words
	if st == "done" then mark, tone, words = "done", skin.dim, "handed in"
	elseif st == "log" then mark, tone, words = S.finished(e.q) and "hand" or "take", skin.good, S.finished(e.q) and "ready to hand in" or "in your log"
	elseif st == "open" then mark, tone, words = "pick", skin.accent, it.d and ("in " .. it.d.name) or (e.zone or "I don't know where yet")
	elseif st == "level" then tone, words = skin.dim, ("at level %d"):format(e.min or 1)
	else tone, words = skin.dim, "after an earlier one" end
	r.icon:SetShown(not mark) r.stop:SetShown(mark and true or false)
	if mark then D.stop(r.stop, mark, skin, 14) r.stop:SetAlpha(st == "done" and 0.6 or 1) else K.paint(r.icon, tone, 0.8) end
	local later = st == "done" or st == "level" or st == "pre"
	r.text:SetText(it.part and ("%s  %spart %d|r"):format(e.name, NR.hex(skin.dim), it.part) or e.name)
	K.ink(r.text, later and skin.sub or skin.text)
	r.meta:SetText(words)
	r.meta:ClearAllPoints() r.text:ClearAllPoints()
	if slim then
		local room, full = (r:GetWidth() or 300) - 48 - 40, r.text:GetText()
		if it.part then r.text:SetText(e.name) r.meta:SetText(("part %d, %s"):format(it.part, words)) end
		if (r.meta:GetUnboundedStringWidth() or 0) > room then r.meta:SetText(words) end
		local _, fits = K.shrink(r.text, room - 0.5, ROLES)
		-- the longest names take both lines themselves (the mark, and the page beside it, still say where it stands)
		if not fits then r.text:SetText(full) end
		r.text:SetWordWrap(not fits)
		r.text:SetPoint("LEFT", 48, fits and 8 or 0) r.text:SetWidth(room)
		r.meta:SetPoint("LEFT", 48, -10) r.meta:SetWidth(room)
		r.meta:SetJustifyH("LEFT")
		r.meta:SetShown(fits and true or false)
	else
		r.meta:SetPoint("RIGHT", r.right, "LEFT", -8, 0)
		r.meta:SetJustifyH("RIGHT")
		r.meta:SetWidth(min(META_W, math.ceil(r.meta:GetUnboundedStringWidth() or META_W) + 1))   -- a short word leaves the name the room
		r.meta:Show()
		r.text:SetWordWrap(false)
		r.text:SetWidth(0)
		r.text:SetPoint("LEFT", 48, 0) r.text:SetPoint("RIGHT", r.meta, "LEFT", -8, 0)
		K.shrink(r.text, (r:GetWidth() or 600) - 48 - 40 - 8 - (r.meta:GetWidth() or 0), ROLES)
	end
	K.ink(r.meta, st == "log" and skin.good or skin.dim)
	-- the class guide lists by the level you need, so that is the number it shows
	r.right:SetText(it.st and (e.min or "") or ((e.lv or 0) > 0 and e.lv or ""))
	K.ink(r.right, skin.sub)
end

local function makeRow(r)
	r.it, r.on = false, false
	NR.picker.washing(r, function(self) return self.on end)
	r:SetScript("OnClick", NR.timed(function(self) if self.it then picked = self.it NR.book.redraw() end end))
	r.icon, r.stop = K.glyph(r, "lock", 13, "ARTWORK"), D.mark(r, "pick2", 14)
	r.icon:SetPoint("CENTER", r, "LEFT", 31, 0) r.stop:SetPoint("CENTER", r, "LEFT", 31, 0)
	r.right = K.text(r, "small", "OVERLAY", "RIGHT")
	r.right:SetPoint("RIGHT", -8, 0)
	r.right:SetWidth(24)
	r.meta = K.text(r, "small", "OVERLAY", "RIGHT")
	r.meta:SetWordWrap(false)
	r.text = K.text(r, "body")
	r.text:SetWordWrap(false)
end

local function draw(page)
	page.skin = NR.skin()
	local all = S.allDungeons()
	local fits = {}
	for _, d in ipairs(all) do if d.fit == "now" then fits[#fits + 1] = d end end
	-- in the offer's order (Dungeon.lua D.ranks), the one it would name first and marked
	local rank
	rank, bestG = {}, nil
	if NR.dungeon and NR.dungeon.ranks then rank, bestG = NR.dungeon.ranks() end
	local function key(d)
		local g = NR.dungeon.guide(d.id, d.name)
		return (g and g == bestG) and -1e9 or (g and rank[g]) or 1e9
	end
	if #fits > 1 and NR.dungeon then
		local k = {}
		for _, d in ipairs(fits) do k[d] = key(d) end
		table.sort(fits, function(a, b)
			if k[a] ~= k[b] then return k[a] < k[b] end
			if a.lo ~= b.lo then return a.lo < b.lo end
			return a.name < b.name
		end)
	end
	local soon                 -- too low for any: your first one, so the page is not an empty room
	for _, d in ipairs(#fits == 0 and all or {}) do
		if not soon and d.fit == "ahead" and not d.raid and yours(d) then soon = d end
	end
	-- first time: the dungeons for your level, or your first one if there are none yet; else every dungeon
	if not view then view = (soon or #fits > 0) and "fit" or "all" end
	page.view:refresh()
	local className = UnitClass("player") or "Class"
	local list = {}
	if view == "class" then
		local done, now = 0, 0
		for _, c in ipairs(S.classGuide()) do
			list[#list + 1] = c
			if c.st == "done" then done = done + 1 elseif c.st == "open" or c.st == "log" then now = now + 1 end
		end
		page.note:SetText(#list == 0 and ("No %s quests to show yet."):format(className:lower())
			or ("Every %s quest, 1 to 60. %d handed in, %d open now. All optional."):format(className:lower(), done, now))
	elseif view == "after" then
		-- what the routes leave for after 60 (AfterSixty.lua, in the pages)
		if NR.pages.load() and NR.after60 then list = NR.after60.list() end
		page.note:SetText("Extra quests your leveling guide skips. Do them only if you like.")
	else
		for _, d in ipairs(view == "fit" and fits or all) do list[#list + 1] = { dungeon = d } end
		if view == "all" then soon = nil end
		if soon then list[1] = { dungeon = soon } end
		page.note:SetText(soon and ("No dungeon fits your level yet. This is your first one, from level %d."):format(max(1, soon.lo - below()))
			or #list == 0 and "No dungeon fits your level yet. Look under All dungeons for the next ones."
			or (view == "fit" and "Dungeons for your level. Pick up their quests before you go in." or "Every dungeon and raid, lowest first. Pick up its quests before you go in."))
	end
	-- keep what was picked if it is still listed; otherwise the first thing there, never a dungeon in their city
	local keep, top
	for _, it in ipairs(list) do
		if same(it, picked) then keep = it break end
		if not top and (not it.dungeon or yours(it.dungeon)) then top = it end
	end
	picked = keep or top or list[1]
	NR.book.show(S.detailOf(picked))
	local quests = view == "class" or view == "after"
	rows:SetShown(quests) cards:SetShown(not quests)
	if quests then rows:set(list) return end
	if S.wantSee then              -- another page sent you to one dungeon: it is in view
		S.wantSee = nil
		for k, it in ipairs(list) do if it == picked then cards.offset = k - 1 end end
	end
	cards:set(list)
end

-- the choices at the top: whole words when the page has the room, short ones on a small book
local VIEWS = { { "For your level", "Your level" }, { "All dungeons", "All" }, { "Class quests", "Class quests" }, { "After 60", "After 60" } }

local function layout(page, w, h)
	local B = NR.book
	local W = w - B.INK_L - B.INK_R
	local t = min(1, max(0, (h - 420) / 180))
	local function L(a, b) return floor(a + (b - a) * t + 0.5) end
	for i, b in ipairs(page.view.cells) do b.t:SetText(VIEWS[i][W < 330 and 2 or 1]) end
	page.view:spread(W)
	page.view:SetPoint("TOPLEFT", B.PAD, -L(90, 100))
	local top = L(126, 150)
	-- a small book: smaller pictures, so there are rows to choose from
	local tight = W < 330 or h < 500
	PW, PH = tight and min(96, W - 171) or min(210, floor(162 + max(0, W - 430) * 0.2)), 0
	PH = tight and 58 or floor(PW * 75 / 162 + 0.5)
	cards.rowH = PH + (tight and 12 or 16)
	for k, r in ipairs(cards.rows) do r:SetHeight(cards.rowH) r:SetPoint("TOPLEFT", 0, -(k - 1) * cards.rowH) end
	slim = W < 560
	rows.rowH = slim and ROW_TWO or ROW_H
	for k, r in ipairs(rows.rows) do r:SetHeight(rows.rowH) r:SetPoint("TOPLEFT", 0, -(k - 1) * rows.rowH) end
	for _, f in ipairs({ cards, rows }) do
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", 0, -top)
		f.tall = max(f.rowH, floor((h - top - L(8, 20)) / f.rowH) * f.rowH)
		f:SetSize(W + B.PAD + 18, f.tall)
	end
	cards.across = W + B.PAD + 8
end

local function build(page)
	page.view = K.choice(page, {
		{ "fit", VIEWS[1][1], "The dungeons that suit your level right now." },
		{ "all", VIEWS[2][1], "Every dungeon and raid, even the ones too low or too high for you." },
		{ "class", VIEWS[3][1], "Quests only your class can do, from level 1 to 60. See which are done, which are ready for you now, and which come later." },
		{ "after", VIEWS[4][1], "Extra quests for when you're level 60, like the dungeon armor. Your guide leaves them out on purpose." },
	}, 20, function() return view end, function(key)
		view = key
		cards.offset, rows.offset = 0, 0
		picked = nil
		NR.book.redraw()
	end)
	cards, rows = K.list(page, 91, makeCard, paintCard), K.list(page, ROW_H, makeRow, paintRow)
	S.cards, S.rows = cards, rows
	rows:Hide()
end

NR.book.add("dungeons", { label = "Dungeon Guides", glyph = "door", title = "Dungeon Guides", name = "NakisRoadSide", build = build, layout = layout, draw = draw, detail = true,
	style = function(p, skin) if p.skin ~= skin and NR.book.isOpen("dungeons") then NR.book.redraw() end end,
	opened = function() S.forget() end,
	-- another page hands you a dungeon by name, or asks for the class quests or the After 60 list
	focus = function(_, what)
		if what == "class" or what == "after" or what == "all" or what == "fit" then view = what picked = nil return end
		if type(what) == "table" and what.e then view = "class" picked = what return end
		for _, d in ipairs(S.allDungeons()) do
			if d.name == what or d.id == what then
				view = "all"
				picked = { dungeon = d }
				S.wantSee = true
			end
		end
	end })

-- Opens the page on your class quests (the card's foot line is a door to it).
-- With a class guide item ({ e, st }), opens on that quest.
function S.showClass(it) NR.book.go("dungeons", it or "class") end

-- Light at load. Your class never changes and your side
-- never changes without a relog, so the other eight classes' quests and the other side's rows
-- are dead weight: let them go before the game ever holds them for long. Rows for both sides
-- ("B") and the earlier-quest tables stay whole. If the game can't say who you are yet, keep it all.
function S.trim(classId, side)
	local data = NR.sideData
	if not (data and classId and (side == "A" or side == "H")) then return false end
	local function mine(list)
		local kept = {}
		for _, e in ipairs(list) do
			if not e.f or e.f == "B" or e.f == side then kept[#kept + 1] = e end
		end
		return kept
	end
	if data.class then
		local own = data.class[classId]
		data.class = { [classId] = own and mine(own) or nil }
	end
	for _, d in pairs(data.dungeon or {}) do
		-- a dungeon whose quests are all the other side's stayed off the list before the trim
		-- (only a dungeon with no quests at all, a raid mostly, shows bare): `theirs` keeps it so
		if d.quests and #d.quests > 0 then
			d.quests = mine(d.quests)
			if #d.quests == 0 then d.theirs = true end
		end
	end
	-- one inside the other side's capital is theirs too, unless a quest of your own side leads there: a quest for anyone
	-- that waits behind their guards is no way in (the Hall of Thanes under Ironforge)
	for _, g in pairs(NR.dungeonGuides or {}) do
		local d, m = data.dungeon and data.dungeon[g.journal], g.door and g.door.map or 0
		if d and m >= 1453 and m <= 1458 and (m % 2 == 1 and "A" or "H") ~= side then
			local own
			for _, e in ipairs(d.quests) do own = own or e.f == side end
			if not own then d.quests, d.theirs = {}, true end
		end
	end
	-- the earlier quests' records: only those a quest you still have leads back to. One that names a twin
	-- keeps that much, since any quest's lead-up may ask for it (S.didPre).
	if data.pre then
		local want, stack = {}, {}
		local function add(q) if not want[q] then want[q] = true stack[#stack + 1] = q end end
		local function follow(e)
			for _, k in ipairs({ "pre", "preH", "chain", "chainH", "lead", "leadH", "alt" }) do
				local v = e[k]
				if type(v) == "table" then for _, q in ipairs(v) do add(q) end elseif type(v) == "number" then add(v) end
			end
		end
		for _, e in ipairs(data.class and data.class[classId] or {}) do follow(e) end
		for _, d in pairs(data.dungeon or {}) do for _, e in ipairs(d.quests or {}) do follow(e) end end
		while #stack > 0 do
			local e = data.pre[table.remove(stack)]
			if e then follow(e) if e.H then follow(e.H) end end
		end
		for q, e in pairs(data.pre) do
			if not want[q] then data.pre[q] = e.alt and { alt = e.alt, f = e.f } or nil end
		end
	end
	-- the same spot, race list or lead-up stands in this data many times over: one table does for all that say the same
	-- (1,800 of them, about 200 KB. They are only ever read.)
	local one = {}
	local function share(t)
		for k, v in pairs(t) do
			if type(v) == "table" then
				local flat = #v > 0
				for i, x in pairs(v) do if type(i) ~= "number" or type(x) ~= "number" then flat = false break end end
				if flat then
					local key = table.concat(v, ",")
					if one[key] then t[k] = one[key] else one[key] = v end
				else
					share(v)
				end
			end
		end
	end
	share(data)
	S.forget()
	return true
end

if not NakisRoadKeepAllData and UnitClass and UnitFactionGroup then
	local _, _, classId = UnitClass("player")
	S.trim(classId, (UnitFactionGroup("player") or ""):sub(1, 1))
end
