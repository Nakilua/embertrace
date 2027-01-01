-- Embertrace: finished quests waiting elsewhere, asked about before the guide goes anywhere.
--
--
-- When you start a guide (or later, once enough of them pile up) the While-you're-here box asks once:
--   Hand in 7 finished quests first?
--   Orgrimmar, Thunder Bluff, Feralas
--   About 20 min, 12,400 XP
--   Hand them in     Start Tanaris
-- Yes: the card and arrow take them nearest first, this continent only, and come back to the guide after
-- the last one. The box says how many are left, and a click on it stops. No: straight into the zone, and no
-- asking again until three more are finished, or you start another guide an hour or more later.
-- What stands right beside you, or in the city you are in, is offered as ever (Guide.lua pickWoven).
--
-- A short hop.
--
-- The question above waits for three, comes last in the box, and one "no" could
-- silence it for good. So in the middle of a guide, between two pieces of work, one place at a time:
--   Hand in 3 quests in Orgrimmar?
--   4 min flight each way, 12,300 XP
--   Hand them in     Keep questing
-- Also quests the route hands in itself, when it only gets there much later. A no holds for an hour.

local _, NR = ...
if NR.twin then return end
local G = NR.guide
local H = { MIN = 3, AGAIN = 3600 }      -- this many finished quests on your continent; seconds a "no" holds for the next guide
NR.trip = H

local function now() return time and time() or GetTime() end
local function zoneName(map)
	local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(map)
	return info and info.name or "another zone"
end

-- What is waiting: { n, xp, c = your continent, other = how many across the sea,
--   here = where you stood, at = { every taker's spot },
--   places = { { map, name, n, d = yards to the nearest, titles = {...} } ... nearest first } }
-- Worked out again only when other quests are finished, or you are on another map or guide.
local info = { places = {} }
function H.look()
	local T = NR.travel
	local here = T and T.here and T.here()
	local on, x, y                  -- the continent you stand on
	if here then on, x, y = T.world(here[1], here[2], here[3]) end
	if not on then return nil end
	local trip = NakisRoadChar.handTrip
	local c = trip and trip.c or on         -- on a trip it is the trip's own, wherever you have gone meanwhile
	local only = trip and trip.q or nil     -- a short hop: just the quests of that one place
	G.waiting()
	if info.sig == G.waitSig and info.c == c and info.map == here[1] and info.route == G.route and info.aside == G.aside and info.only == only then return info end
	info = { sig = G.waitSig, map = here[1], route = G.route, aside = G.aside, only = only, c = c, n = 0, xp = 0, other = 0, places = {}, here = here, at = {} }
	local by = {}
	for _, q, title in G.eachFinished() do
		local pos = G.takerOf(q, here[1])
		local tc, tx, ty
		if pos then tc, tx, ty = T.world(pos[1], pos[2], pos[3]) end
		if only and not only[q] then tc = nil end
		if tc and tc ~= c then info.other = info.other + 1
		elseif tc then
			local xp = GetQuestLogRewardXP and GetQuestLogRewardXP(q)
			info.at[#info.at + 1] = pos
			info.n, info.xp = info.n + 1, info.xp + (type(xp) == "number" and xp or 0)
			local p = by[pos[1]]
			if not p then
				p = { map = pos[1], name = zoneName(pos[1]), n = 0, d = 1e9, titles = {} }
				by[pos[1]] = p
				info.places[#info.places + 1] = p
			end
			p.n, p.titles[p.n + 1] = p.n + 1, title
			if c == on then p.d = math.min(p.d, math.sqrt((tx - x) ^ 2 + (ty - y) ^ 2)) end
		end
	end
	table.sort(info.places, function(a, b) return a.d < b.d end)
	return info
end

-- The question, when there is one to ask now: what is waiting, or nil.
function H.offer()
	local ch, route = NakisRoadChar, G.route
	if not (ch and route) or ch.handTrip or ch.mine or G.woven and G.woven.picked then return nil end
	if (G.base or 1) > #route.steps then return nil end        -- the zone is done: the hand-ins are what is left, and the card has them
	if G.waiting() < H.MIN - 1 then return nil end             -- (the step in front of you is not counted there)
	local w = H.look()
	if not w or w.n < H.MIN then return nil end
	local no = ch.handNo
	if no then
		local all = w.n + w.other
		if all < no.n then no.n = all end
		if all < no.n + H.MIN and (no.key == ch.route or now() - no.at < H.AGAIN) then return nil end
	end
	return w
end

-- The short hop to ask about now, or nil: { quick = true, n, xp, name, q = { [quest] = true }, titles,
--   fly = seconds in the air (nil: near enough to walk), secs = there and back }
H.HOP, H.WALK = 300, 180        -- seconds: the longest flight; the longest walk to a flight master, from one, or all the way
H.LATER = 15                    -- a hand-in the route reaches within this many steps is left to it
H.HOP_MIN = 2                   -- so many quests are always worth a word; a single one when it pays as well as questing does
local hop, hopKey, hopRoute = nil, nil, nil
local soon = {}
local function townOf(id) return NR.flights[id][5]:match("^[^,]+") end
local function payRate()        -- XP a second your level usually brings at your pace, or nil
	local l = math.min(UnitLevel and UnitLevel("player") or 1, 47)      -- (the clock runs short above this: Splits.lua S.ASK_TOP)
	local clock = NR.paceClock and NR.paceClock[(UnitFactionGroup and UnitFactionGroup("player") or ""):sub(1, 1)]
	clock = clock and clock[(G.pace())]
	local curve = NR.splits and NR.splits.CURVE
	return clock and clock[l] and clock[l] > 0 and curve and curve[l] and curve[l] / clock[l] or nil
end
function H.lookHop(here, hc, hx, hy)
	local T = NR.travel
	local speed = T.speed()
	-- the flight master you would leave from: in the zone you are in, or a short walk away
	local from, fromD = T.nodeNear(here)
	local walkIn = from and T.onFoot(here[1], fromD) / speed
	if from and NR.flights[from][1] ~= here[1] and walkIn > H.WALK then from = nil end
	local air
	for q in pairs(soon) do soon[q] = nil end
	for _, i in ipairs(G.upcoming(H.LATER)) do local s = G.route.steps[i] if s.q then soon[s.q] = true end end
	local cur = G.current()
	if cur and cur.q then soon[cur.q] = true end
	local by, list = {}, {}
	for _, q, title in G.eachFinished(true) do
		local pos, way = nil, nil
		if not soon[q] and not G.setAsideNow(q) then pos, way = G.takerOf(q, here[1]) end
		local c, x, y
		if pos and not way then c, x, y = T.world(pos[1], pos[2], pos[3]) end
		if c == hc and not (pos[1] == here[1] and G.about(q)) then      -- (what this guide hands in in the zone you are in is its own to order)
			local onFoot = not T.apart(here, pos) and T.onFoot(pos[1], math.sqrt((x - hx) ^ 2 + (y - hy) ^ 2)) / speed or nil
			local to, toD = T.nodeNear(pos)
			local walkOut = to and T.onFoot(pos[1], toD) / speed
			local fly
			if from and to and to ~= from and walkOut <= H.WALK then
				air = air or T.airFrom(from)
				if air[to] and air[to] <= H.HOP then fly = air[to] end
			end
			local there = fly and walkIn + T.TALK + fly + walkOut
			if onFoot and (onFoot > H.WALK or there and there < onFoot) then onFoot = nil end
			if onFoot or there then
				local key = onFoot and "w" .. pos[1] or to
				local p = by[key]
				if not p then
					p = { quick = true, n = 0, xp = 0, q = {}, titles = {}, c = hc, fly = not onFoot and fly or nil, secs = 0,
						name = not onFoot and toD <= 500 and townOf(to) or zoneName(pos[1]) }
					by[key] = p
					list[#list + 1] = p
				end
				local xp = GetQuestLogRewardXP and GetQuestLogRewardXP(q)
				p.n, p.xp = p.n + 1, p.xp + (type(xp) == "number" and xp or 0)
				p.q[q], p.titles[p.n] = true, title
				-- there and back once, and a stop with each of them (the farthest one's walk counts for all)
				p.way = math.max(p.way or 0, onFoot or there)
				p.secs = 2 * p.way + p.n * H.TALK
			end
		end
	end
	local best, bestPay
	local rate = payRate()
	for _, p in ipairs(list) do
		local pay = (p.xp > 0 and p.xp or p.n) / p.secs
		if (p.n >= H.HOP_MIN or rate and p.xp > 0 and pay >= rate) and (not best or pay > bestPay) then best, bestPay = p, pay end
	end
	return best
end
local function hopNow()
	local ch, route = NakisRoadChar, G.route
	if not (ch and route) or ch.handTrip or ch.mine or G.woven and G.woven.picked then return nil end
	if (G.base or 1) > #route.steps then return nil end        -- the zone is done: the card has them already
	local n = G.waiting()
	if n == 0 then return nil end
	local T = NR.travel
	local here = T and T.here and T.here()
	local c, x, y
	if here then c, x, y = T.world(here[1], here[2], here[3]) end
	if not c then return nil end
	-- (worked out again when other quests are finished, on another map or step, or a good way further on)
	local key = ("%s:%d:%d:%d:%d:%d"):format(G.waitSig or 0, here[1], math.floor(x / 400), math.floor(y / 400), G.base or 0, G.aside or 0)
	if key ~= hopKey or hopRoute ~= route then hopKey, hopRoute, hop = key, route, H.lookHop(here, c, x, y) end
	return hop
end
function H.hop()
	local no = NakisRoadChar and NakisRoadChar.handNo
	if no and now() - no.at < H.AGAIN then return nil end
	return hopNow()
end
-- For the card's bottom line (Window.lua), which may repeat it quietly, also after a "not now": nil, or
-- { n, xp, place, mins, flight = false when it is near enough to walk, go = sets off }. Kept with the hop: asking costs a look at its key.
function H.byFlight()
	local w = hopNow()
	if not w then return nil end
	local f = w.foot
	if not f then
		f = { n = w.n, xp = w.xp, place = w.name, mins = H.mins(w), flight = w.fly ~= nil, go = function() return H.yes(w) end }
		w.foot = f
	end
	return f
end

local function guideName() return G.route and G.route.name or "the guide" end
local function starting() return G.fresh ~= nil and G.fresh == NakisRoadChar.route end
-- The box's words: the question, where they are, and its two answers.
function H.ask(w)
	if w.quick then return ("Hand in %d quest%s in %s?"):format(w.n, w.n == 1 and "" or "s", w.name) end
	return (starting() and "Hand in %d finished quests first?" or "Hand in %d finished quests?"):format(w.n)
end
-- What the whole round costs, in seconds: from hand-in to hand-in as the trip goes (nearest first, on foot
-- or by the flights you have), and on to your guide from the last one, less the way there you have to go
-- anyway. nil when a leg of it has no honest time (a boat in between): then the box names no minutes.
H.TALK, H.STROLL = 15, 300      -- seconds at each taker; yards so few that nobody flies them
function H.secs(w)
	if w.secs ~= nil then return w.secs or nil end
	w.secs = false
	local T = NR.travel
	local left, at, total = {}, w.here, 0
	for i, pos in ipairs(w.at or left) do left[i] = pos end
	if not at or #left == 0 then return nil end
	local function leg(a, b)
		if T.apart(a, b) then return nil end
		local _, ax, ay = T.world(a[1], a[2], a[3])
		local _, bx, by = T.world(b[1], b[2], b[3])
		local d = math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2)
		if d <= H.STROLL then return T.onFoot(b[1], d) / T.speed(), d end
		return T.ground(a, b), d
	end
	local step = G.route and G.route.steps[G.base or 1]
	local goal = step and G.posOf(step)
	local straight = goal and leg(at, goal)
	while #left > 0 do
		local k, best
		local _, ax, ay = T.world(at[1], at[2], at[3])
		for i, pos in ipairs(left) do
			local _, x, y = T.world(pos[1], pos[2], pos[3])
			local d = (x - ax) ^ 2 + (y - ay) ^ 2
			if not best or d < best then k, best = i, d end
		end
		local secs = leg(at, left[k])
		if not secs then return nil end
		total, at = total + secs + H.TALK, table.remove(left, k)
	end
	local back = straight and leg(at, goal)
	if back then total = total + math.max(0, back - straight) end
	w.secs = total
	return total
end
-- Where they are: "Orgrimmar, Thunder Bluff, Feralas"; with only the first `k` by name (the card takes as many
-- as fit on its line) "Orgrimmar and 2 more places".
function H.where(w, k)
	if w.quick then return w.name end
	if not k and w.line then return w.line end
	local names, all = {}, #w.places
	for i = 1, math.min(k or all, all) do names[i] = w.places[i].name end
	local more = all - #names
	if not k then w.line = table.concat(names, ", ") return w.line end
	return table.concat(names, ", ") .. (more > 0 and (" and %d more place%s"):format(more, more == 1 and "" or "s") or "")
end
function H.mins(w) return math.max(1, math.floor((w.fly or w.way) / 60 + 0.5)) end      -- a hop, one way
-- What it costs and what it pays: "About 20 min, 12,400 XP" (nil when neither is known)
function H.gives(w)
	if w.gives == nil and w.quick then
		w.gives = ("%d min %s"):format(H.mins(w), w.fly and "flight each way" or "away") .. (w.xp > 0 and ", " .. NR.big(w.xp) .. " XP" or "")
	elseif w.gives == nil then
		local secs, says = H.secs(w), nil
		if secs then
			local min = math.max(1, math.floor(secs / 60 + 0.5))
			says = ("About %d min"):format(min > 10 and math.floor(min / 5 + 0.5) * 5 or min)
		end
		if w.xp > 0 then says = (says and says .. ", " or "") .. NR.big(w.xp) .. " XP" end
		w.gives = says or false
	end
	return w.gives or nil
end
function H.answers() return "Hand them in", starting() and "Start " .. guideName() or "Keep questing" end
-- Hovering the yes: every place and what is handed in there. -> the first line, the rest
function H.tip(w)
	if w and w.quick then
		return ("About %d min there and back. Then your guide goes on."):format(math.max(1, math.floor(w.secs / 60 + 0.5))), table.concat(w.titles, "\n")
	end
	local lines = {}
	for _, p in ipairs(w and w.places or {}) do lines[#lines + 1] = p.name .. ": " .. table.concat(p.titles, ", ") end
	if w and w.other > 0 then lines[#lines + 1] = ("%d more wait%s across the sea. Those can wait."):format(w.other, w.other == 1 and "s" or "") end
	return ("Nearest first, then back to %s."):format(guideName()), table.concat(lines, "\n")
end
H.NO = "They stay in your log. Embertrace won't ask again until you finish a few more."
H.NO_HOP = "They stay in your log. Embertrace won't ask again for an hour."

local function redraw()
	if NR.near and NR.near.update then NR.near.update() end
	if NR.window and NR.window.draw then NR.window.draw() end
end
function H.yes(pick)
	local ch, w = NakisRoadChar, pick and pick.quick and pick or H.look()
	if not (ch and w and w.n > 0) then return false end
	ch.handTrip, ch.handNo = { c = w.c, key = ch.route, q = w.quick and w.q or nil }, nil
	G.woven, G.fresh = nil, nil
	G.refresh()
	redraw()
	return true
end
function H.no()
	local w = H.look()
	NakisRoadChar.handNo = { n = w and w.n + w.other or 0, at = now(), key = NakisRoadChar.route }
	G.fresh = nil
end
-- On the trip: where the next ones are and how many are left, or nil. The same box says it, and its x stops it.
function H.left()
	if not NakisRoadChar.handTrip then return nil end
	local w = H.look()
	if not w or w.n == 0 then return nil end
	local names = {}
	for k = 1, math.min(2, #w.places) do names[k] = w.places[k].name end
	return table.concat(names, ", then "), w.n
end
function H.stop()
	NakisRoadChar.handTrip, G.woven = nil, nil
	H.no()
	G.refresh()
	G.note(("Back to %s."):format(guideName()))
	redraw()
end
-- The guide looked for the next one of the trip: none left ends it. (Right after a login the log can
-- still be empty: a trip that has shown nothing yet ends only once H.SETTLE seconds have passed.)
H.SETTLE = 20
local shown, came
function G.tripLook(step)
	if step then shown = true return end
	if not shown and GetTime() - (came or 0) < H.SETTLE then return end
	NakisRoadChar.handTrip, shown = nil, nil
	G.note(("That was the last one. Back to %s."):format(guideName()))
end
-- A click on the card's "ready to hand in" line: one is walked to, several are a trip.
function G.handInAll()
	local w = not NakisRoadChar.handTrip and H.look()
	if w and w.n > 1 then return H.yes() end
	return G.weaveNearest()
end

local function begun(q)
	if q and G.fresh and G.about(q) then G.fresh = nil end      -- the first quest of it taken or handed in: started
end
NR.on("PLAYER_ENTERING_WORLD", function()
	came = GetTime()
	if NakisRoadChar and NakisRoadChar.handTrip then      -- nothing may move the guide until then: look once by ourselves
		C_Timer.After(H.SETTLE + 1, function() if NakisRoadChar.handTrip then G.refresh() redraw() end end)
	end
end)
NR.on("QUEST_ACCEPTED", function(a, b) begun(b or a) end)
NR.on("QUEST_TURNED_IN", begun)
