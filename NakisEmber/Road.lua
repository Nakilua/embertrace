-- Embertrace: one road, not separate zones. When the zone you are in is done, or you have
-- outgrown it, the road picks the next zone for you: one that fits your level, still has
-- quests for you, and is quick to reach. The card names it, says how to get there, and the
-- arrow points the way.
-- It works this out only when it could change (a zone done, a level, a quest handed in,
-- a new zone), never per frame, and keeps the answer until then.

local _, NR = ...
if NR.twin then return end
local G = NR.guide
local R = {}
NR.road = R

R.ENOUGH = 10       -- a zone with fewer quest steps than this left is not worth the trip
R.OUTGROWN = 2      -- levels past a zone's top before the road says to move on
R.TOO_HIGH = 5      -- never send you to a zone whose bottom is more than this above you
R.TRIP = 300        -- seconds a trip counts for when the way there is not known

-- A route's level span, from its own steps: { low, high }. The odd step far off the rest
-- (a capital errand at level 1 in a level 51 zone) must not stretch the span, so the
-- lowest and highest twentieth of the steps are left out (Guide.lua G.figures).
-- A third answer says how high its quests really go: the level a step is planned at (the
-- span) can sit well below the quest's own, and a zone whose quests still reach you is a
-- zone you may be sent to (at 28 Ashenvale held 15 open quests, its planned span
-- ended at 26, and the road had nothing to name).
local spans = {}
function R.span(route)
	local s = spans[route]
	if not s then
		local f = G.figures(route)
		if not f.lo then s = { 1, 1, 1, 1 }
		else s = { f.lo, f.hi, math.max(f.hi, f.qhi or f.hi), f.low } end
		spans[route] = s
	end
	return s[1], s[2], s[3], s[4]
end

-- Quest steps still open on a route you are not on: pickups and hand-ins whose quest the
-- game has not seen handed in, and that you have not skipped there.
local leftCache = {}
function R.left(key)
	local v = leftCache[key]
	if v then return v end
	local route = NR.routes[key]
	local skips = NakisRoadChar and NakisRoadChar.skips and NakisRoadChar.skips[key] or {}
	v = 0
	for i, st in ipairs(route.steps) do
		if st.q and (st.k == "accept" or st.k == "turnin") and not skips[i] and not G.handedIn(st.q)
			and not (st.races and G.classCut(st)) then v = v + 1 end      -- (another race's errand is never left for you)
	end
	leftCache[key] = v
	return v
end

-- Pickups on a route that you could take right now, counted the way the guide would: not
-- handed in (or proven done by a later quest of the chain), not yours already, not skipped or
-- found not offered by that giver, not left out by your pace (a step that rides along from
-- another zone is never counted), high enough for you and not too far above you, and not shut
-- behind a quest, a rep or a quest you chose instead. Class quests and anything
-- behind a rep are left out whoever you are: they are never the reason to name a zone. A zone
-- with quests left but none of them open yet (all of Hillsbrad's wait for level 30) must not
-- be the one the card names. Kept per level: it changes when you level, hand in or take a
-- quest, or change pace.
local openCache = {}
local function opensNow(key, i, st, level, pace)
	if not (st.k == "accept" and st.q) or st.rep then return false end
	-- a class quest beside the road (opt) never names a zone; a main-road step for nearly every
	-- class (Vile Familiars, all but warlocks) counts for those classes
	if (st.cls or st.races) and (st.opt or G.classCut(st)) then return false end   -- (a race's own errand beside the road likewise)
	local q, c = st.q, NakisRoadChar
	if G.handedIn(q) or G.inLog(q) then return false end
	local skips = c and c.skips and c.skips[key]
	if skips and skips[i] then return false end
	if c and c.unoffered and c.unoffered[q] then return false end
	if (st.pace or 1) > pace or (st.min or 1) > level then return false end
	if G.lowStep(st, level) or (c and c.left and c.left[q]) then return false end   -- grown past it: no reason to go there
	local ql = st.ql
	if ql and ql > level + G.reachFor(st) and not (level >= (st.lv or 1) - G.EARLY) then return false end
	if st.after then
		for _, later in ipairs(st.after) do
			if G.handedIn(later) or G.inLog(later) then return false end
		end
	end
	if st.pre then
		local any = false
		for _, p in ipairs(st.pre) do
			if G.handedIn(p) then any = true elseif not st.preAny then return false end
		end
		if st.preAny and not any then return false end
	end
	if st.excl then
		for _, e in ipairs(st.excl) do if G.handedIn(e) or G.inLog(e) then return false end end
	end
	return true
end

-- every pickup of this guide is still out of your reach (opensNow's own rule, asked of its lowest ones)
function R.above(r, level)
	local f = G.figures(r)
	return (f.qmin or 0) > level + math.max(G.reachFor(), G.REACH_EXPLORE) and f.least - G.EARLY > level
end
function R.open(key, level)
	local pace = G.pace()
	local c = openCache[key]
	if c and c.level == level and c.pace == pace then return c.n end
	local n, r = 0, NR.routes[key]
	for i, st in ipairs(R.above(r, level) and {} or r.steps) do
		if opensNow(key, i, st, level, pace) then n = n + 1 end
	end
	openCache[key] = { level = level, pace = pace, n = n }
	return n
end

-- Quests of a route in your log: how many still to do, and how many are finished and wait to be handed in.
local isComplete
local readyCache = {}
function R.ready(key)
	local v = readyCache[key]
	if v then return v[1], v[2] end
	local route = NR.routes[key]
	if not route then return 0, 0 end
	local seen = {}
	v = { 0, 0 }
	for _, st in ipairs(route.steps) do
		local q = st.q
		if q and not seen[q] then
			seen[q] = true
			if not G.handedIn(q) and G.inLog(q) then local k = isComplete(q) and 2 or 1 v[k] = v[k] + 1 end
		end
	end
	readyCache[key] = v
	return v[1], v[2]
end
-- All three at once, for a zone being weighed: one look over its steps in place of three.
local function survey(key, route, level)
	local pace, open = G.pace(), openCache[key]
	if leftCache[key] and readyCache[key] and open and open.level == level and open.pace == pace then return end
	local skips = NakisRoadChar and NakisRoadChar.skips and NakisRoadChar.skips[key]
	local over, left, ready, n = {}, 0, { 0, 0 }, 0
	for i, st in ipairs(route.steps) do
		local q, k = st.q, st.k
		if q then
			local done = over[q]
			if done == nil then
				done = G.handedIn(q)
				over[q] = done
				if not done and G.inLog(q) then local at = isComplete(q) and 2 or 1 ready[at] = ready[at] + 1 end
			end
			if not done and (k == "accept" or k == "turnin") then
				if not (skips and skips[i]) and not (st.races and G.classCut(st)) then left = left + 1 end
				if k == "accept" and opensNow(key, i, st, level, pace) then n = n + 1 end
			end
		end
	end
	leftCache[key], readyCache[key], openCache[key] = left, ready, { level = level, pace = pace, n = n }
end

-- Where a route starts: its first step with a place on the map. With its key, the first place it
-- would really send you now (the way to Hillsbrad led to a quest giver in Thunder Bluff, the
-- first line of its file, and stayed on them once their quest was taken). A place in the zone itself
-- goes before one in another zone, which the guide will come to by itself.
function R.entry(route, key, level)
	local first, off
	for i, st in ipairs(route.steps) do
		if st.pos then
			first = first or st.pos
			if not key then return first end
			local q = st.q
			local go = opensNow(key, i, st, level, G.pace())
				or (q and st.k ~= "accept" and G.inLog(q) and (st.k ~= "turnin" or isComplete(q)))
			if go and st.pos[1] == route.zone then return st.pos end
			if go then off = off or st.pos end
		end
	end
	return off or first
end

-- A race's own start is walked by that race alone (yours, below, and G.pickRoute), so nobody else
-- holds it: three of the Horde's four starting routes, about 400 KB after login. Like
-- Side, Shop and Train this trims once, at load, and only when the game can tell your race; the
-- tests that change race mid-run set NakisRoadKeepAllData.
function NR.trimRoutes()
	if NakisRoadKeepAllData or not UnitRace then return end
	local _, race = UnitRace("player")
	race = race and race:lower() or ""
	if race ~= "" then
		for key, r in pairs(NR.routes) do
			if r.race and r.race ~= race then NR.routes[key] = nil end
		end
	end
end
if rawget(NR, "routes") then NR.trimRoutes() end

-- Routes written for you: your faction's, and a race's own start only if it is yours.
local function yours(r)
	if r.special then return false end        -- a guide of its own (the sleeping bag chain) is never a zone to move on to
	local side = (UnitFactionGroup("player") or ""):sub(1, 1)
	if r.faction ~= side and r.faction ~= "B" then return false end
	if r.race then
		local _, race = UnitRace("player")
		return (race or ""):lower() == r.race
	end
	if r.zone == 2521 then        -- the Skyborne's own isle (their race's name in the game isn't known, its two numbers are): theirs, or yours while you stand on it
		local id = UnitRace and select(3, UnitRace("player"))
		local here = NR.travel and NR.travel.here and NR.travel.here()
		return type(id) == "number" and id >= 95 or here and here[1] == r.zone or false
	end
	return true
end

-- How far a zone's levels are from yours: 0 inside its span, else the gap. A zone above
-- you counts double: being too low hurts more than being a little high.
local function gap(level, lo, hi)
	if level < lo then return (lo - level) * 2 end
	if level > hi then return level - hi end
	return 0
end

-- (`first` is where its quests really begin: a starting zone counts as 2 to 12, and a level 1 player
-- was told that the best zone for them is above their level)
local function levelFit(level, route)
	local _, hi, _, first = R.span(route)
	if level < first then return "high" end
	if level > hi then return "low" end
	return "fit"
end

-- What the next stretch of a road pays you, in XP a second: its next R.AHEAD quests walked the
-- way the guide would hand them out at your level (what you have grown past left out), with
-- the road's own places in yards, each quest's own seconds of work (`w`) and the trip there.
-- route/journey_sim.py walks characters from 1 to 60 both ways: naming the zone that pays the
-- most an hour, in place of the one whose levels fit best, got them there 8 to 13% sooner.
-- Worked out only when the road looks for a next zone, for the few zones in reach.
-- -> XP a second, how many quests, and true when most of that XP is for quests already finished: a few minutes of
-- handing in, which no hour goes on like (four of them read as 221,000 XP an hour).
R.AHEAD = 12
R.HOP = 1500        -- yards a step on another map or continent counts for at most
R.STOP = 15         -- seconds: talking to someone
function isComplete(q)
	local QL = C_QuestLog
	if QL and QL.IsComplete then return QL.IsComplete(q) end
	return IsQuestComplete and IsQuestComplete(q) or false
end

local held = {}
function R.rate(key, level, trip)
	local route, T = NR.routes[key], NR.travel
	if not (route and T and T.world) then return 0, 0 end
	local pace = G.pace()
	local steps, seq = route.steps, route.seq
	local speed = T.speed and T.speed() or 7
	for k in pairs(held) do held[k] = nil end
	local n, got, xp, secs, given = 0, 0, 0, trip or 0, 0
	-- seed with quests already accepted in the player's log so held ready/in-progress quests count
	for _, st in ipairs(steps) do
		local q = st.q
		if st.k == "accept" and q and not held[q] and not G.handedIn(q) and G.inLog(q) then
			held[q] = st
			n = n + 1
		end
	end
	local lc, lx, ly, lm
	for k = 1, seq and #seq or #steps do
		local i = seq and seq[k] or k
		local st = steps[i]
		local q = st.q
		if q and st.pos and not G.handedIn(q) then
			local mine = held[q]
			if st.k == "accept" then
				mine = n < R.AHEAD and not mine and opensNow(key, i, st, level, pace)
				if mine then held[q] = st n = n + 1 end
			elseif st.k == "do" and mine and G.inLog(q) and isComplete(q) then
				mine = false
			end
			if mine then
				local c, x, y = T.world(st.pos[1], st.pos[2], st.pos[3])
				if c then
					if lc then
						local d = c == lc and math.sqrt((x - lx) ^ 2 + (y - ly) ^ 2) or R.HOP
						if st.pos[1] ~= lm and d > R.HOP then d = R.HOP end
						secs = secs + (T.onFoot and d < R.HOP and T.onFoot(st.pos[1], d) or d) / speed
					end
					lc, lx, ly, lm = c, x, y, st.pos[1]
				end
				if st.k == "accept" then
					secs = secs + R.STOP
				elseif st.k == "turnin" then
					local a = held[q]
					local pay, over = G.pay(a, level) or 0, G.inLog(q) and isComplete(q)
					xp, given = xp + pay, given + (over and pay or 0)
					local work = over and 0 or (select(3, G.worth(a)) or 0) * (NR.near and NR.near.own and NR.near.own.workScale() or 1)
					secs = secs + R.STOP + work
					held[q] = nil
					got = got + 1
					if got >= R.AHEAD then break end
				end
			end
		end
	end
	if given * 2 > xp then return xp / secs, got, true end
	return secs > 0 and xp / secs or 0, got
end

-- The next zone: { key, route, lo, hi, left, entry, secs, rate } or nil. Among the zones in
-- reach of your level with enough left, the one whose next stretch pays the most an hour, the
-- trip there counted (with the flight paths you have); where the pay is not known, by level
-- fit, then the trip, then how much is left.
-- One zone weighed from where you stand: the candidate and its score (lower is better), or nil
-- when it does not fit your level, has too little left, or has nothing to pick up now.
-- (a zone whose levels are nowhere near yours is no candidate, whatever else is true of it: asked first, its guide stays folded)
local function near(r, level)
	local lo, _, top = R.span(r)
	return level <= top + 1 and lo <= level + R.TOO_HIGH
end
R.near = near
-- (the trip first: seconds there or nil, and true where it goes over the sea: the way to the dock, the wait and the
-- ride, the far side)
local function tripTo(here, entry)
	if not (here and entry) then return nil end
	local secs, sea = NR.travel.ground(here, entry), NR.travel.crossing and NR.travel.apart(here, entry) or nil
	if sea then
		local c = NR.travel.crossing(entry, here)
		secs = c and c.secs or nil
	end
	return secs, sea
end
local function weigh(key, r, level, here)
	local lo, hi, top = R.span(r)
	survey(key, r, level)
	local left = R.left(key)
	-- (the third answer says why not, for the Guides page: "done", "low", "high", "shut")
	if left < R.ENOUGH then return nil, nil, "done" end
	if level > top + 1 then return nil, nil, "low" end
	if lo > level + R.TOO_HIGH then return nil, nil, "high" end
	-- the trip is only worth naming if there is something to pick up at the end of it
	local open = R.open(key, level)
	if open <= 0 then return nil, nil, "shut" end
	local entry = R.entry(r, key, level)
	local secs, sea = tripTo(here, entry)
	local g = gap(level, lo, hi)
	local mins = secs and secs / 60 or 30
	local depth = math.min(left, 150) / 50
	local score = g * 10 + mins * 0.5 - depth
	local rate, _, owed = R.rate(key, level, secs or R.TRIP)
	-- a known rate beats any guess, still weighed against level fit, trip length and depth
	if rate > 0 then
		local penalty = 1 + g * 0.25 + mins * 0.02 + (3 - depth) * 0.05
		score = -1000 - rate / penalty
	end
	return { key = key, route = r, lo = lo, hi = hi, top = top, left = left, open = open, owed = owed, fit = levelFit(level, r), entry = entry, secs = secs, rate = rate, sea = sea }, score
end
function R.pick()
	local level = UnitLevel("player") or 1
	local here = NR.travel and NR.travel.here()
	local best, bestScore
	for key, r in pairs(NR.routes) do
		if r ~= G.route and yours(r) and near(r, level) then
			local z, score = weigh(key, r, level, here)
			if z and (not bestScore or score < bestScore) then best, bestScore = z, score end
		end
	end
	return best
end

-- The zone choice in the open.
--
-- R.zones(n): the n best zones for you from here, best first, each
-- { key, name, lo, hi, hour, mins, open, left, why, code, best }, and the zone you are in as
-- one more entry with here = true (its rate has no trip in it). `hour` is XP an hour for the
-- next stretch there, rounded so it reads as "about" (nil where the pay is not known); `mins`
-- the trip in minutes (nil where no way is known); `why` one plain line, `code` its kind
-- ("best", "here", "trip", "high", "low", "less", "guess"). The first entry that is not
-- `here` is always R.pick()'s zone. Worked out when asked after something changed, never per frame.
R.SHOW = 3
function R.about(rate)      -- XP a second as a round XP an hour
	if not rate or rate <= 0 or (UnitLevel("player") or 1) >= NR.sixty.cap() then return nil end      -- (at 60 there is none to earn)
	local h = rate * 3600
	local step = h >= 10000 and 1000 or h >= 2000 and 500 or 100
	return math.floor(h / step + 0.5) * step
end
local zoneList, zonesFresh, zonesRoute, zonesLevel, zonesN = nil, false, nil, nil, nil
local zoneBest      -- the weighed zone at the top of the list, for telling the others apart from it
-- one weighed zone as the list tells it; `ready` quests in your log, `hand` of them finished. Where handing those in is
-- most of what it pays there is no `hour`
local function told(z, best, level)
	local code
	if z == best or not best then code = z.rate > 0 and "best" or "guess"
	elseif z.rate <= 0 then code = "guess"
	elseif z.secs and best.secs and z.secs > best.secs + 300 and z.secs > best.secs * 1.5 then code = "trip"
	elseif z.fit == "high" then code = "high"
	elseif z.hi < level then code = "low"
	else code = "less" end
	local ready, hand = R.ready(z.key)
	return { key = z.key, name = z.route.name, lo = z.lo, hi = z.hi, hour = not z.owed and R.about(z.rate) or nil, owed = z.owed, mins = z.secs and math.max(1, math.floor(z.secs / 60 + 0.5)) or nil,
		rate = z.rate, open = z.open, left = z.left, ready = ready, hand = hand, fit = z.fit, sea = z.sea, code = code, why = R.WHY[code], best = z == best or nil }
end
-- What a zone the guide names pays an hour: the number the list of zones shows for it while that stands, else its own weighing.
function R.hour(z)
	for _, e in ipairs(zonesFresh and zonesRoute == G.route and zonesLevel == UnitLevel("player") and zoneList or {}) do if e.key == z.key then return e.hour end end
	return not z.owed and R.about(z.rate) or nil
end
function R.zones(n)
	n = n or R.SHOW
	local level = UnitLevel("player") or 1
	if zonesFresh and zonesRoute == G.route and zonesLevel == level and zonesN == n then return zoneList end
	zonesFresh, zonesRoute, zonesLevel, zonesN = true, G.route, level, n
	local here = NR.travel and NR.travel.here()
	local all = {}
	for key, r in pairs(NR.routes) do
		if r ~= G.route and yours(r) and near(r, level) then
			local z, score = weigh(key, r, level, here)
			if z then z.score = score all[#all + 1] = z end
		end
	end
	table.sort(all, function(a, b) if a.score ~= b.score then return a.score < b.score end return a.key < b.key end)
	local out, best = {}, all[1]
	for i = 1, math.min(n, #all) do
		out[#out + 1] = told(all[i], best, level)
	end
	zoneBest = best
	local c = NakisRoadChar
	if G.route and not G.route.special and c and c.route then
		local lo, hi = R.span(G.route)
		-- (standing somewhere else, the way back to it counts as for any other)
		local secs = here and here[1] ~= G.route.zone and tripTo(here, R.entry(G.route, c.route, level)) or 0
		local rate, _, owed = 0, nil, nil
		if G.current() and not G.current().gap then rate, _, owed = R.rate(c.route, level, secs) end      -- (nothing open yet: it pays nothing today)
		local ready, hand = R.ready(c.route)
		out[#out + 1] = { key = c.route, name = G.route.name, lo = lo, hi = hi, hour = not owed and R.about(rate) or nil, rate = rate, owed = owed, hand = hand,
			mins = math.floor(secs / 60 + 0.5), open = R.open(c.route, level), left = R.left(c.route),
			ready = ready, fit = levelFit(level, G.route), code = "here", why = R.WHY.here, here = true }      -- (the guide you are on, wherever you stand)
	end
	zoneList = out
	return out
end
-- Does a zone's guide suit you? One rule, for the guide that takes over where you stand, the one you keep and the one
-- you start on:
--   your level is in it, or one below (two for the guide you are on already: mine), and you haven't outgrown it; and
--   it has something for you: a quest to pick up now, or one of its quests in your log that still pays (an old low one
--   is no reason to be there). The guide you are on needs none: done, it still tells you where to go next.
R.SOON = 2
function R.suits(key, mine)
	local r, level = NR.routes[key], UnitLevel("player") or 1
	if not r or r.special or R.outgrown(r) or (R.span(r)) > level + (mine and R.SOON or 1) then return false end
	if mine or R.open(key, level) > 0 then return true end
	for _, s in ipairs(r.steps) do
		if s.k == "accept" and s.q and G.inLog(s.q) and not G.lowStep(s, level) then return true end
	end
	return false
end
-- The zone the guide starts you on by itself: of the best few your level is in (or one below), the one with the shortest
-- way there that pays at least three quarters of the best; and none across the sea while one on this side pays half as
-- much (an elf of 9 in Darnassus stays in Teldrassil, where Westfall would pay more on paper).
-- wait: you are on a guide already and in the middle of play, so the guides it weighs are opened first (R.ahead); it says
-- so with a second answer, and a moment later G.choose is asked again
R.FEW = 4
local playing
NR.on("PLAYER_ENTERING_WORLD", function() playing = true end)
function R.handy(wait)
	local level = UnitLevel("player") or 1
	if wait and playing and not R.ahead(level) then return nil, true end
	local list, first, best = R.zones(99), nil, nil
	for shore = 1, 2 do      -- this side of the water, then all
		local top, pick, n = nil, nil, 0
		for _, z in ipairs(list) do
			if not z.here then
				first = first or z
				if z.lo <= level + 1 and z.hi >= level then
					best = best or z.rate
					if n < R.FEW and (shore == 2 or not z.sea and z.rate >= 0.5 * best) then
						top, n = top or z.rate, n + 1
						if not pick or (z.mins or 99) < (pick.mins or 99) and z.rate >= 0.75 * top then pick = z end
					end
				end
			end
		end
		if pick then return pick end
	end
	return first
end
-- Any one zone, for the Guides page:
-- the same entry as in R.zones, or for a zone the road would not send you to,
-- { key, name, code, why } with why it would not ("done", "low", "high", "shut"). Asked for the
-- one guide you are looking at, never for the whole list.
function R.zone(key)
	local r = NR.routes[key]
	if not r then return nil end
	for _, z in ipairs(R.zones()) do if z.key == key then return z end end
	if not yours(r) then return nil end
	local level = UnitLevel("player") or 1
	local z, _, code = weigh(key, r, level, NR.travel and NR.travel.here())
	if not z then
		local lo, hi = R.span(r)
		local ready, hand = R.ready(key)
		return { key = key, name = r.name, lo = lo, hi = hi, ready = ready, hand = hand, fit = levelFit(level, r), code = code, why = R.WHY[code] }
	end
	return told(z, zoneBest, level)
end
R.WHY = {
	done = "Nearly all done",
	shut = "Nothing new to pick up there yet",
	best = "Best XP for the trip",
	here = "Where you are now",
	trip = "Good XP, longer trip",
	high = "Quests above your level",
	low = "Mostly below your level now",
	less = "Good XP too",
	guess = "Fits your level, XP rate unknown",
}
-- The card's calm line: "Thousand Needles · about 14,000 XP an hour" (name alone where the pay is not known).
R.SAY = 0.15   -- the calm line names another zone only when it beats here by this much
function R.bestLine()
	local z = R.zones()[1]
	if not z or z.here then return nil end
	local list = R.zones() local me = list[#list]
	if G.current() and me and me.here and me.hour and z.hour and z.hour < me.hour * (1 + R.SAY) then return nil end
	if not z.hour then return z.name end
	return ("%s  ·  about %s XP an hour"):format(z.name, NR.big(z.hour))
end

-- Levels past a zone's top: nothing there should hold you any more (Guide.lua, crossing its border).
function R.outgrown(route)
	local _, hi = R.span(route)
	return hi and (UnitLevel("player") or 1) >= hi + R.OUTGROWN or false
end

-- The hand-off, if the road wants you to move on: the zone is done, or you have outgrown
-- it. The card asks on every redraw; the answer is worked out again only when the zone,
-- your level, or whether the zone is done changes, or after R.forget().
local cached, fresh, seenRoute, seenLevel, seenDone = nil, false, nil, nil, nil
local nextKey, nextFrom, nextLevel          -- the next zone as it was named, the route and level it was named at
local soon
local function known(route, level, done) return fresh and route == seenRoute and level == seenLevel and done == seenDone end
function R.next()
	local route = G.route
	local step = G.current()
	local level = UnitLevel("player") or 1
	local done = not step
	if known(route, level, done) then return cached end
	local said, before = route == seenRoute and done == seenDone, cached
	fresh, seenRoute, seenLevel, seenDone = true, route, level, done
	cached = nil
	if not (said and R.looking) then R.looking = nil end
	if not route or NR.sixty.guide then R.looking = nil return nil end      -- (at 60 a guide leads nowhere but to its end)
	local _, hi = R.span(route)
	local why = (done and "done") or (level >= hi + R.OUTGROWN and "outgrown") or nil
	if not why then return nil end
	-- the zone it named stays the next one all the way there: weighed afresh from every bend of the way
	-- it changed its mind, boat, zeppelin and back. A level or a zone with nothing left asks anew.
	local pick
	if nextKey and nextFrom == route and nextLevel == level and NR.routes[nextKey] then
		pick = weigh(nextKey, NR.routes[nextKey], level, NR.travel and NR.travel.here())
	end
	if not pick then
		-- a zone you did before, ridden into: the guides are opened first, and what was said before stands till then
		if done and not R.ahead(level) then
			fresh, cached = false, said and before or nil
			if not said then R.looking = true end
			return cached
		end
		pick = R.pick()
	elseif done then soon() end      -- (the others too, one in a frame: "Pick another" lists them)
	R.looking = nil
	nextKey, nextFrom, nextLevel = pick and pick.key, route, level
	if pick then pick.why = why end
	cached = pick
	return cached
end

local askedHour, askedHere, askedMine
local askedRoute, askedLevel, askedKey     -- the offer standing at this level (in memory only: a /reload weighs it afresh)
local better, betterFresh, betterRoute, betterLevel = nil, false, nil, nil   -- R.better's answer, kept until something changes
function R.forget(all)
	fresh, betterFresh, zonesFresh = false, false, false
	if all then leftCache, openCache, readyCache = {}, {}, {} end
end

-- Another pace changes the levels the steps are planned at, and with them every route's span.
function R.reset()
	spans, leftCache, openCache, readyCache = {}, {}, {}, {}
	fresh, betterFresh, zonesFresh = false, false, false
end

-- Weighing the next zone reads the guides of all that come into question, and those lie folded (Box.lua). So what weighs them
-- by itself, on a level or a border crossed, maybe in a fight, has them opened first, one in a frame, and is asked again then.
-- (R.looking: a done zone's next one is being looked for and nothing was said yet, a fifth of a second)
local go, waiting = nil, nil      -- go: the frame it is all open and may be weighed
local function clock() return GetTime and GetTime() or 0 end
-- the guides among these that are folded now
local function closed(level)
	local list = {}
	for _, r in pairs(NR.routes) do
		if r ~= G.route and yours(r) and near(r, level) and rawget(r, "steps") == nil then list[#list + 1] = r end
	end
	return list
end
-- what is asked again, in turn, each in a frame of its own
local function choose() if G.choosing then G.choosing = nil G.choose() end end
local AGAIN = {
	function() if G.choosing then R.zones(99) end end,      -- (weighed in one frame, chosen in the next)
	choose,
	function() betterFresh = false R.better() end,
	function() R.next() end,
	function() if not G.current() and NR.travel and NR.travel.update then NR.travel.update() end end,      -- (a done zone: the way to the next one)
	function()
		waiting = nil
		if G.choosing then NR.box.warm({}, "steps", function() go = clock() choose() end) end      -- (asked for while this ran)
		if not G.current() and NR.arrow and NR.arrow.aim then NR.arrow.aim() end
		if NR.near then NR.near.update() end
		if NR.window and NR.window.draw then NR.window.draw() end
	end,
}
function R.ahead(level)
	if not NR.box or go == clock() then return true end
	if waiting then return false end
	local list = closed(level)
	if #list < 2 then return true end
	waiting = true
	NR.box.warm(list, "steps")
	for _, ask in ipairs(AGAIN) do NR.box.warm({}, "steps", function() go = clock() ask() end) end
	return false
end
-- At a zone's end (its last steps, or its top level behind you) they are wanted again and again: open they stay till you move on.
R.LAST = 3          -- steps left
-- (asked by the box itself: it must not read a guide's steps, or the box would open what it is just putting by)
local function moving(level)
	local route = G.route
	return route and not NR.sixty.view() and ((G.left or 99) <= R.LAST or level >= select(2, R.span(route)) + R.TOP) or false
end
if NR.box then
	NR.box.keep = function(r)
		local level = UnitLevel("player") or 1
		if not (G.isGuide(r) and yours(r) and near(r, level)) then return false end
		if moving(level) then return true end
		local page = NR.book and NR.book.isOpen("guides") or false      -- (it weighs them anew with every quest while it is open)
		return page, page
	end
end
function soon()
	local level = UnitLevel("player") or 1
	if NR.box and moving(level) then NR.box.warm(closed(level), "steps") end
end

-- Moving on before a zone is done.
--
--
-- Ours asks, and says why: once you are at
-- the top of this zone's levels, and the next stretch of another zone pays clearly more XP for
-- the time (the trip there counted) than the next stretch here, the box offers that zone. One
-- click opens its guide; the x keeps you here until you level. A guide you picked by hand is
-- never argued with. journey_sim (policy "top", 30 characters 1 to 60): about the same hours
-- to 60 either way (0.2% sooner, no run slower; within 0.2% for a character ahead of the
-- road), so it is an offer and never a push.
R.TOP = 0           -- levels past the zone's top where moving on early is weighed
R.GAIN = 0.3        -- the other zone's next stretch pays this much more an hour
R.WORTH = 6         -- ... over at least this many quests
-- Your own XP an hour in this zone (Splits.lua S.zoneRate: half an hour of it or more), in the
-- same units as R.rate, or nil. A figure far off the guide's own (a third or three times) is a
-- broken sample, not a pace: left out.
R.LEAN = 0.2
function R.realHere(key, model)
	local S = NR.splits
	if not (S and S.zoneRate) then return nil end
	local _, xp, secs = S.zoneRate(key, true)
	if not (xp and secs and secs > 0 and model and model > 0) then return nil end
	local real = xp / secs
	if real < model / 3 or real > model * 3 then return nil end
	return real
end
function R.better()
	local c, route = NakisRoadChar, G.route
	local level = UnitLevel("player") or 1
	if betterFresh and route == betterRoute and level == betterLevel then return better end
	betterFresh, betterRoute, betterLevel, better = true, route, level, nil
	if not (c and route and c.route and G.current()) then return nil end
	if c.pick or (NR.tabs and NR.tabs.zone and NR.tabs.zone()) then return nil end   -- your own choice of guide stands
	if c.zoneKept == c.route .. ":" .. level then return nil end
	local _, hi = R.span(route)
	if level < hi + R.TOP then return nil end
	-- once offered at a level, the offer stands until the click, the x or the next level: a
	-- hand-in that nudges the sums must not make the box come and go
	if askedRoute == c.route and askedLevel == level and NR.routes[askedKey] then
		better = { key = askedKey, route = NR.routes[askedKey], from = route.name, hour = askedHour, hereHour = askedHere, mine = askedMine }
		return better
	end
	if not R.ahead(level) then return nil end      -- (a moment later the box asks again)
	local pick = R.pick()
	if not (pick and pick.rate and pick.rate > 0) then return nil end
	local _, there = R.rate(pick.key, level, pick.secs or R.TRIP)
	local here = R.rate(c.route, level, 0)
	if here <= 0 then return nil end      -- nothing known to weigh it against (a finished zone is R.next's to name)
	-- what this zone really paid you leans the sum a little, never more than a fifth either way;
	-- still only asked at the zone's top
	local real = R.realHere(c.route, here)
	local weighed = real and here * math.max(1 - R.LEAN, math.min(1 + R.LEAN, (here + real) / 2 / here)) or here
	if there < R.WORTH or pick.rate <= weighed * (1 + R.GAIN) then return nil end
	askedRoute, askedLevel, askedKey = c.route, level, pick.key
	-- "about 14,000 against 10,000 XP an hour", for the hover; your own figure where there is one
	askedHour, askedHere, askedMine = not pick.owed and R.about(pick.rate) or nil, R.about(real or here), real and true or nil
	better = { key = pick.key, route = pick.route, from = route.name, hour = askedHour, hereHour = askedHere, mine = askedMine }
	return better
end
-- The x: stay here; no asking again until you level.
function R.keepZone()
	local c = NakisRoadChar
	if c and c.route then c.zoneKept = c.route .. ":" .. (UnitLevel("player") or 1) end
	betterFresh, askedRoute, askedLevel, askedKey = false, nil, nil, nil
end
-- The click: that zone's guide opens, as if you had picked it under Guides (it holds until you
-- get there; "Follow my zone" brings this one back).
function R.takeZone(pick)
	local c = NakisRoadChar
	if not (c and pick and NR.routes[pick.key]) then return end
	local from = pick.from or (G.route and G.route.name) or "this zone"
	R.keepZone()       -- change your mind with "Follow my zone" and it does not ask again at once
	if not c.pick then c.before = c.route end
	c.pick = pick.key
	betterFresh = false
	G.choose()
	G.note(("Switching to %s. Your quest log stays as it is."):format(pick.route.name))
	NR.say(("Your guide is %s now. Want to go back to %s? Choose Follow my zone on the Guides page."):format(pick.route.name, from))
end

-- "Feralas, levels 42 to 47, 38 quests left"
function R.describe(n)
	local lv = n.lo == n.hi and ("level %d"):format(n.lo) or ("levels %d to %d"):format(n.lo, n.hi)
	return ("%s, %s, %d steps left"):format(n.route.name, lv, n.left)
end

-- The card's foot line when you have outgrown the zone but it is not done.
function R.alert()
	local level = UnitLevel("player") or 1
	if G.current() and R.outgrown(G.route) and not known(G.route, level, false) and not R.ahead(level) then return nil end
	local n = R.next()
	if not (n and n.why == "outgrown") then return nil end
	local lv = n.lo == n.hi and ("level %d"):format(n.lo) or ("%d to %d"):format(n.lo, n.hi)
	return ("Next zone: %s, %s"):format(n.route.name, lv)      -- short and calm: the mark beside it says it matters
end

-- ---------------------------------------------------------------- where quests run dry
--  A note that says nothing is open until a level sends you somewhere:
-- the nearest foes at your level worth fighting, one of our routes' own camps (Data/Camps.lua, made by
-- route/build_camps.py). Kept for the note, the level and the zone you asked it in, never per frame.
R.CAMP_LOW, R.CAMP_HIGH = 5, 1      -- a camp's level: this many below you to this many above
R.CAMP_OFF = 250                    -- yards more you would ride for foes one level nearer to yours
R.CAMP_FAR = 6000                   -- yards: past this it is a journey, not a way to pass the time
local campStep, campStamp, camp
function R.camp(step)
	if not (step and step.gap and NR.camps) then return nil end
	local T, level = NR.travel, UnitLevel("player") or 1
	local here = T and T.here and T.here()
	if not here then return campStep == step and camp or nil end
	local stamp = level .. ":" .. here[1]
	if campStep == step and campStamp == stamp then return camp end
	local hc, hx, hy = T.world(here[1], here[2], here[3])
	if not hx then return campStep == step and camp or nil end
	campStep, campStamp, camp = step, stamp, nil
	local side, best = (UnitFactionGroup("player") or ""):sub(1, 1), nil
	for s, lv, map, x, y, name in NR.camps:gmatch("(%a),(%d+),(%d+),([%d.]+),([%d.]+),([^\n]+)") do
		lv = tonumber(lv)
		if (s == side or s == "B") and lv >= level - R.CAMP_LOW and lv <= level + R.CAMP_HIGH then
			map, x, y = tonumber(map), tonumber(x), tonumber(y)
			local c, wx, wy = T.world(map, x, y)
			if c == hc and wx then
				local far = math.sqrt((wx - hx) ^ 2 + (wy - hy) ^ 2)
				local d = far + math.abs(level - lv) * R.CAMP_OFF
				if far <= R.CAMP_FAR and (not best or d < best) then best, camp = d, { pos = { map, x, y }, name = name, lv = lv } end
			end
		end
	end
	return camp
end
-- The zone is done and no other fits yet: the same, for as long as that lasts.
local REST = { k = "note", gap = 61 }
function R.rest() return not (NR.sixty.view() or R.looking) and R.camp(REST) or nil end
-- Only the note you are at points anywhere: the plan and the look-ahead weigh a route's own places alone.
local posOf = G.posOf
function G.posOf(step)
	if step and step.gap then
		local c = step == G.current() and R.camp(step)
		return c and c.pos or nil
	end
	return posOf(step)
end

-- How much of this level and the next the quests still open to you (or a level off) would fill, on every
-- route of your side at your pace: 1 = just enough if you did every one of them. Characters walked from 1
-- to 60 by route/ledger.py run out where this falls under R.THIN a level or two before.
R.THIN = 2.5
R.THIN_FROM = 20
-- (guides whose quests are all far above you, or all grey, hold nothing for it)
local function feeds(r, level)
	local f = yours(r) and G.figures(r)
	return f and f.qlow and f.qlow <= level + 1 + G.REACH and not G.lowStep({ ql = f.qtop }, level) or false
end
function R.supply(level)
	local curve = NR.splits and NR.splits.CURVE
	local need = curve and curve[level] or UnitXPMax and UnitXPMax("player") or 0
	if need <= 0 then return nil end
	local pace, c = G.pace(), NakisRoadChar
	local seen, list = {}, {}
	for key, r in pairs(NR.routes) do
		if feeds(r, level) then
			local skips = c and c.skips and c.skips[key]
			for i, st in ipairs(r.steps) do
				local q = st.k == "accept" and st.q
				if q and not seen[q] and st.ql and (st.min or 1) <= level + 1 and st.ql <= level + 1 + G.REACH and (st.pace or 1) <= pace
					and not st.rep and not (skips and skips[i]) and not (c and c.left and c.left[q]) and not ((st.cls or st.races) and (st.opt or G.classCut(st)))
					and not G.handedIn(q) and not G.lowStep(st, level) then
					seen[q] = st
					if st.pre then list[#list + 1] = st end
				end
			end
		end
	end
	-- a chain whose start is out of reach never opens
	local again = true
	while again do
		again = false
		for _, st in ipairs(list) do
			if seen[st.q] then
				local any, all = false, true
				for _, p in ipairs(st.pre) do if G.handedIn(p) or seen[p] then any = true else all = false end end
				if not (st.preAny and any or all) then seen[st.q], again = nil, true end
			end
		end
	end
	local xp = 0
	for _, st in pairs(seen) do xp = xp + (G.pay(st, level) or 0) end
	return xp / need
end
-- Said once, on reaching the first level of a thin stretch, with a dungeon that fits you now.
function R.thin()
	local c, level = NakisRoadChar, UnitLevel("player") or 1
	if not (c and G.route) or level < R.THIN_FROM or NR.atSixty then return nil end
	if IsXPUserDisabled and IsXPUserDisabled() then return nil end
	if c.thinAt == level then return nil end
	local s = R.supply(level)
	if not s or s >= R.THIN then return nil end
	local told = c.thinAt == level - 1
	c.thinAt = level
	if told then return nil end
	local D = NR.dungeon
	local o = D and D.thin and D.thin()
	local text = "Quests run low soon. "
	if o then text = text .. ("Try a dungeon: %s%s."):format(o.name, (o.total or 0) > 0 and o.words and ", " .. o.words or "")
	else text = text .. "A dungeon run or two fills the gap." end
	G.note(text)
	NR.say(text)
	return text, o
end

NR.on("QUEST_TURNED_IN", function() R.forget(true) soon() end)
NR.on("QUEST_ACCEPTED", function() R.forget(true) end)     -- a quest in your log is no pickup
NR.on("QUEST_REMOVED", function() R.forget(true) end)
NR.on("PLAYER_LEVEL_UP", function()
	R.forget()
	soon()
	if C_Timer and C_Timer.After then      -- (after the level's own words; the guides it reads are opened one in a frame)
		C_Timer.After(8, function()
			local c, level, list = NakisRoadChar, UnitLevel("player") or 1, {}
			if G.route and c and level >= R.THIN_FROM and c.thinAt ~= level and not NR.atSixty then
				for _, r in pairs(NR.routes) do if feeds(r, level) then list[#list + 1] = r end end
			end
			if NR.box and #list > 0 then NR.box.warm(list, "steps", R.thin) else R.thin() end
		end)
	end
end)
NR.on("ZONE_CHANGED_NEW_AREA", function() R.forget() end)
NR.on("TAXIMAP_OPENED", function() R.forget() end)
