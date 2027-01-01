-- Embertrace at 60 (loaded only for a level 60): what is left to do once the leveling is over.
-- Data.lua lists the goals; this works out where you stand on each, which one
-- the card shows, and leads the arrow there when you ask. Nothing runs on its own: the card and the page ask,
-- and the game's quest, standing and lockout events only mark that something may have changed.

local NR = _G.EmbertraceSixtyHost
if not NR then return end
local X, S, G = NR.sixty, NR.side, NR.guide

local RIDING = 33391                       -- Journeyman Riding
local RIDE_NAME = "Swift as the Wind"
local RIDE_CHEAP = 900                     -- gold for the lesson once you are Honored with the trainer's people (1,000 before)
local STANDS = { [6] = 9000, [7] = 21000, [8] = 42000 }      -- points from the start of Neutral
local STAND_NAME = { [6] = "Honored", [7] = "Revered", [8] = "Exalted" }

local rows, doors = NR.sixtyQuests or "", NR.sixtyDoors or {}      -- every quest a line of text, read when somebody looks at it
local goals, hints, bring, asks = NR.sixtyGoals or {}, NR.sixtyHints or {}, NR.sixtyBring or {}, NR.sixtyAsk or {}
local only, things, coins = NR.sixtyOnly or {}, NR.sixtyItems or {}, NR.sixtyCoins or { places = {}, wares = {} }
local needs, set, honor = NR.sixtyNeed or {}, NR.sixtySet or { token = {}, pieces = {}, sets = {} }, NR.sixtyHonor or { slots = {}, arms = {} }
local horde, ofClass = NR.sixtyHorde or {}, NR.sixtyClass or {}

local function you()
	local _, _, class = UnitClass("player")
	local _, _, race = UnitRace("player")
	return class, race, ((UnitFactionGroup and UnitFactionGroup("player")) or ""):sub(1, 1)
end

local function has(list, v)
	for _, x in ipairs(list or {}) do if x == v then return true end end
	return false
end

-- What only another class or the other side would do is let go at once; the tests that change either mid-run set the flag.
if not NakisRoadKeepAllData and UnitClass and UnitFactionGroup then
	local class, _, side = you()
	local other = side == "A" and "H" or "A"
	local mine = {}
	local function keep(v)
		if type(v) == "table" then for _, x in pairs(v) do keep(x) end
		elseif v then
			local c = ofClass[v]
			if not c or c == class or type(c) == "table" and has(c, class) then mine[v] = true end
		end
	end
	local function fits(x) return not (x.side and x.side ~= side or x.classes and not has(x.classes, class) or x.skip and has(x.skip, class)) end
	for k = #goals, 1, -1 do
		local g = goals[k]
		if not fits(g) then table.remove(goals, k)
		else
			g[other] = nil
			keep(g.steps) keep(g[side]) keep(g.ids) keep(g.byRace) keep(g.done and g.done[side])
			for i = #(g.hand or {}), 1, -1 do
				local h = g.hand[i]
				if fits(h) then keep(h.q) keep(h.first) else table.remove(g.hand, i) end
			end
		end
	end
	for _, p in ipairs(set.pieces) do keep(p[3][set.token[class]]) end
	keep(coins.first)
	for q in pairs(horde) do if not mine[q] or side ~= "H" then horde[q] = nil end end
	local own = {}
	for line in rows:gmatch("[^\n]+") do if mine[tonumber(line:match("^%d+"))] then own[#own + 1] = line end end
	rows, NR.sixtyClass, honor[other] = "\n" .. table.concat(own, "\n") .. "\n", nil, nil
	local function yours(t)
		local out = {}
		for q, x in pairs(t) do if mine[q] then out[q] = x end end
		return out
	end
	ofClass, only, hints, bring, needs, asks = yours(ofClass), yours(only), yours(hints), yours(bring), yours(needs), yours(asks)
	NR.sixtyOnly, NR.sixtyHints, NR.sixtyBring, NR.sixtyNeed, NR.sixtyAsk = only, nil, nil, nil, nil
	for _, by in ipairs({ set.sets, honor[side] or {} }) do for c in pairs(by) do if c ~= class then by[c] = nil end end end
	for k = #coins.wares, 1, -1 do if coins.wares[k][3] and not has(coins.wares[k][3], class) then table.remove(coins.wares, k) end end
end

NR.sixtyQuests, NR.sixtyDoors = nil, nil

local byKey = {}
for _, g in ipairs(goals) do byKey[g.key] = g end
X.goals, X.byKey = goals, byKey
-- Its whole name: the rows have a shorter one where it is too long for the smallest book.
local function whole(g) return g.full or g.name end
X.whole = whole

local knows = NR.knows

local function flagged(q)
	local QL = C_QuestLog
	return QL and QL.IsQuestFlaggedCompleted and QL.IsQuestFlaggedCompleted(q) or false
end

local function zoneName(map) return S.zoneName(map) end

-- ---------------------------------------------------------------- one quest, as the arrow and the words want it
local entries = {}         -- one per quest, kept so the arrow's trip knows it again
-- Somebody and where he is: { name, spot, place }. Inside a dungeon ("Vaelan@Blackrock Spire") the spot is its door.
local function person(name, map, x, y)
	local who, inside = strsplit("@", name or "")
	map = tonumber(map)
	return who ~= "" and who ~= "?" and who or nil, map and { map, tonumber(x), tonumber(y) } or nil, inside or map and zoneName(map) or nil
end
local function entry(q)
	local own = horde[q] and UnitFactionGroup("player") == "Horde" and horde[q] or nil      -- each side has its own giver
	local key = own and -q or q
	local e = entries[key]
	if e then return e end
	local _, from = rows:find("\n" .. q .. "|", 1, true)
	if not from then return nil end
	local r = { strsplit("|", rows:sub(from + 1, rows:find("\n", from, true) - 1)) }
	e = { q = q, name = r[1], min = tonumber(r[2]) }
	e.giver, e.at, e.zone = person(r[3], r[4], r[5], r[6])
	if own then e.giver, e.at, e.zone = person(own[1], own[2], own[3], own[4]) end
	if (r[7] or "") == "" then e.to, e.toAt, e.toZone = e.giver, e.at, e.zone      -- (the giver takes it back)
	else e.to, e.toAt, e.toZone = person(r[7], r[8], r[9], r[10]) end
	if (r[11] or "") ~= "" then
		local id, name = strsplit("=", r[11])
		e.item, e.itemId = name, tonumber(id)
	end
	for k, d in (r[12] or ""):gmatch("(%d+)=(%d+)") do      -- its work is in a dungeon: by objective, the door and the name
		e.inside = e.inside or {}
		e.inside[tonumber(k)] = doors[tonumber(d)]
	end
	if only[q] == true then      -- a hand-in you can do again: it is the taker you go to, and it is never over
		e.again = true
		if own then e.to, e.toAt, e.toZone = e.giver, e.at, e.zone end
		if not e.at then e.giver, e.at, e.zone = e.to, e.toAt, e.toZone end
	end
	entries[key] = e
	return e
end
X.entry = entry

-- A trainer is no quest record: the riding lesson and the mount seller, by race.
local function rideEntry(race)
	local r = NR.train and NR.train.RIDE and NR.train.RIDE[60][race or 0]
	if not r then return nil end
	local e = entries[r[1]]
	if not e then
		e = { q = r[1], name = RIDE_NAME, min = 60, giver = r[2], at = { r[3], r[4], r[5] }, zone = zoneName(r[3]) }
		entries[r[1]] = e
	end
	return e
end

-- ---------------------------------------------------------------- does a goal apply to you, and how far are you
function X.applies(g)
	local class, race, side = you()
	if g.classes and not has(g.classes, class) then return false end
	if g.skip and has(g.skip, class) then return false end
	if g.side and g.side ~= side then return false end
	if g.skills then
		local mine = NR.prof and NR.prof.mine() or {}
		for id, rank in pairs(g.skills) do if mine[id] and mine[id].rank >= rank then return true end end
		return false
	end
	if g.kind == "chain" then return (g.steps or g[side]) ~= nil end
	if g.kind == "epic" then return g.byRace[race or 0] ~= nil end
	if g.kind == "ride" then return rideEntry(race) ~= nil end
	if g.kind == "cool" then
		for _, s in ipairs(g.spells) do if knows(s) then return true end end
		return false
	end
	if g.kind == "legacy" then return GetAchievementInfo ~= nil end
	return true
end

-- ---------------------------------------------------------------- your list
-- What you ticked on the Level 60 page. The card follows it and nothing else. Until you say otherwise it holds
-- the main goals and what comes round for everybody; only what you changed is kept.
function X.canList(g) return g.kind ~= "page" end

function X.listed(g)
	if not X.canList(g) then return false end
	local own = NakisRoadChar and NakisRoadChar.sixtyList and NakisRoadChar.sixtyList[g.key]
	if own ~= nil then return own end
	return (g.main or g.week) and true or false
end

local function setListed(g, on)
	local c = NakisRoadChar
	c.sixtyList = c.sixtyList or {}
	c.sixtyList[g.key] = nil
	if X.listed(g) ~= on then c.sixtyList[g.key] = on end
	if not next(c.sixtyList) then c.sixtyList = nil end
	if not on and c.sixtyPin == g.key then c.sixtyPin = nil end
	if not on then X.dropArrow(g.key) end
	if on then
		for k = #(c.sixtySkip or {}), 1, -1 do if c.sixtySkip[k] == g.key then table.remove(c.sixtySkip, k) end end
	end
end

function X.list(g, on)
	setListed(g, on)
	X.changed(true)
end

-- How a whole shelf stands: "all", "some" or "none" of it on your list, or nil when nothing on it can be.
function X.shelfListed(shelf)
	local yes, no = 0, 0
	for _, g in ipairs(goals) do
		if g.shelf == shelf and X.canList(g) and X.applies(g) then
			if X.listed(g) then yes = yes + 1 else no = no + 1 end
		end
	end
	return yes + no > 0 and (no == 0 and "all" or yes == 0 and "none" or "some") or nil
end

function X.listShelf(shelf, on)
	for _, g in ipairs(goals) do
		if g.shelf == shelf and X.canList(g) and X.applies(g) then setListed(g, on) end
	end
	X.changed(true)
end

-- How far a stop is from where you stand, in minutes or so: enough to say which is nearer. nil: nobody knows.
local function minutes(at)
	local T = NR.travel
	local map, x, y = nil, nil, nil
	if at and at[2] and at[3] and T and T.where then map, x, y = T.where() end
	if not (map and x and y) then return nil end
	local c1, x1, y1 = T.world(map, x, y)
	local c2, x2, y2 = T.world(at[1], at[2], at[3])
	if not (c1 and c2) then return nil end
	if c1 ~= c2 then return X.SEA end
	local d = ((x1 - x2) ^ 2 + (y1 - y2) ^ 2) ^ 0.5
	return d / X.PACE, d
end
X.PACE, X.SEA = 700, 30       -- yards a minute; the way to the other continent
X.TURN = 4                   -- minutes a place in the goal's own order is worth
X.CAMP, X.LOG_SPARE = 150, 2  -- yards that are one camp; places in the quest log that stay free

-- A step is one quest, or any one of a few (the same errand under two numbers, or one for each class): the one
-- you have done or hold, else your class's own, else the first.
local function pick(step)
	if type(step) ~= "table" then return step end
	for _, q in ipairs(step) do if S.did(q) then return q end end
	for _, q in ipairs(step) do if S.has(q) then return q end end
	local class = you()
	for _, q in ipairs(step) do
		local c = ofClass[q]
		if c == class or type(c) == "table" and has(c, class) then return q end
	end
	-- (the same errand in each city: the one nearest to you)
	local near, far, first = step[1], nil, entry(step[1])
	for _, q in ipairs(step) do
		local e = entry(q)
		local m = e and first and e.min == first.min and minutes(e.at)
		if m and (not far or m < far) then near, far = q, m end
	end
	return near
end
X.pick = pick

-- What the game may not tell an addon, seen with our own eyes: a raid boss falling saves you to that raid until
-- the week turns, and an errand of the week handed in is done until then. Kept for the character; a note whose
-- week is over is worth nothing.
local function weekEnds()
	local left = C_DateAndTime and C_DateAndTime.GetSecondsUntilWeeklyReset and C_DateAndTime.GetSecondsUntilWeeklyReset()
	local now = GetServerTime and GetServerTime() or time()
	return now, now + (left and left > 0 and left or 7 * 86400)
end
local function noteWeek(key)
	NakisRoadChar.sixtyWeek = NakisRoadChar.sixtyWeek or {}
	local _, ends = weekEnds()
	NakisRoadChar.sixtyWeek[key] = ends
end
-- true: this week. false: noted, and its week is over. nil: never noted.
local function notedWeek(key)
	local ends = NakisRoadChar and NakisRoadChar.sixtyWeek and NakisRoadChar.sixtyWeek[key]
	if not ends then return nil end
	return ends > (weekEnds())
end

-- A standing somebody wants before they offer you a quest, and that you are short of: { faction, points }, or nil.
local function wants(q)
	local n = needs[q]
	return n and (G.repWith(n[1]) or 0) < n[2] and n or nil
end

-- That standing by its name, and the faction's id.
local function standing(q)
	local n = wants(q)
	if n then return n[2] > 42000 and "the top of Exalted" or n[2] == 3000 and "Friendly" or STAND_NAME[n[2] == 9000 and 6 or n[2] == 21000 and 7 or 8], n[1] end
end
X.standing = standing

local function logState(q, e)
	if S.has(q) then return S.finished(q) and "ready" or "log" end
	return ((e and e.min > (UnitLevel("player") or 1)) or wants(q)) and "wait" or "go"
end

local function logRoom()
	local QL = C_QuestLog
	if not (QL and QL.GetNumQuestLogEntries) then return true end
	local lines, quests = QL.GetNumQuestLogEntries()
	return (quests or lines or 0) < (QL.GetMaxNumQuestsCanAccept and QL.GetMaxNumQuestsCanAccept() or 25) - X.LOG_SPARE
end

-- Several quests of a goal can be open side by side. The one to do now, as you would play it: what stands around you
-- (hand in, then pick up), then the work in this zone, then its people, then the next zone on this
-- continent, by the goal's own order and how far it is. The choice
-- stays until it is done or a better kind of stop comes up, so the arrow never swings between two camps.
local chosen = {}      -- goal key: { quest, state }
-- He takes another one you are still working on, out in the open: one way to him for both.
local function moreFor(e, open)
	for _, q in ipairs(open) do
		local o = q ~= e.q and entry(q)
		if o and o.to == e.to and not o.inside and logState(q, o) == "log" and S.legOf(o) then return true end
	end
	return false
end
local function best(g, open)
	local held = chosen[g.key] or {}
	chosen[g.key] = held
	if held.q and UnitOnTaxi and UnitOnTaxi("player") and has(open, held.q) then return held.q end      -- (the zones you fly over change nothing)
	local here = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	local room = logRoom()
	-- (asked many times in one breath, by the card, the list and the page: thought out once)
	local map, x, y = nil, nil, nil
	if NR.travel and NR.travel.where then map, x, y = NR.travel.where() end
	local same = (map or 0) + (x or 0) * 1e3 + (y or 0) * 1e6 + (room and 1 or 0)
	for _, q in ipairs(open) do
		local st = logState(q, entry(q))
		same = (same * 31 + q * 4 + (st == "go" and 1 or st == "log" and 2 or st == "ready" and 3 or 0)) % 2147483647
	end
	local now = GetTime and GetTime() or 0
	if held.q and held.at == now and held.same == same then return held.q end
	held.at, held.same = now, same
	local top, state, first, near
	for k, q in ipairs(open) do
		local e = entry(q)
		local st = logState(q, e)
		if e and st ~= "wait" then
			local at = e.at
			if st == "ready" then at = e.toAt elseif st == "log" then at = select(2, S.legOf(e)) end
			local far, yards = minutes(at)
			local mine = at and at[1] == here
			local rank = 6
			if st == "go" and not room then rank = 8
			elseif st == "go" and e.item then rank = NR.itemCount(e.itemId) > 0 and 0 or 7
			elseif st ~= "log" and yards and yards < X.CAMP then rank = st == "ready" and 1 or 2
			elseif mine then rank = st ~= "log" and 4 or e.inside and 5 or 3
			elseif not at then rank = st == "go" and 7 or 5.5
			elseif st == "ready" and moreFor(e, open) then rank = 6.5 end
			if held.q == q and held.st == st then far = far == X.SEA and 100 or -1
			elseif rank == 6 then far = k * X.TURN + (far or X.SEA) + (far == X.SEA and 100 or 0)      -- (another zone: this continent first, and the goal's own order counts too)
			else far = far or 0 end
			if not top or rank < first or rank == first and far < near then top, state, first, near = q, st, rank, far end
		end
	end
	held.q, held.st = top, state
	return top
end

local open = {}
local ids, past, begins = {}, {}, {}        -- reused: the chain's quests for you in order, which are behind you, which begin an errand
local function chainState(g, out, side)
	local steps = g.steps or g[side]
	for k = #ids, 1, -1 do ids[k], past[k], begins[k] = nil, nil, nil end
	for k, step in ipairs(steps) do ids[k] = pick(step) past[k] = S.did(ids[k]) end
	local n, have, next_ = #ids, 0, nil
	-- one after the other: past a later step, nobody asks for the ones before it. A goal of several errands (parts)
	-- is a few such lines, a strict one (line) is one.
	-- `after`: an errand that waits for steps of another.
	local parts, after = g.parts and (g.parts[side] or g.parts), g.after and (g.after[side] or g.after)
	if g.line or parts then
		local last = 0
		local errands = parts or { n }
		-- (from the last one back: an errand you are on says the ones it waited for are behind you)
		last = n
		for nth = #errands, 1, -1 do
			local on = false
			for k = last, last - errands[nth] + 1, -1 do
				if on then past[k] = true else on = past[k] or S.has(ids[k]) end
			end
			last = last - errands[nth]
			for _, k in ipairs(on and after and after[nth] or {}) do past[k] = true end
		end
		for nth, long in ipairs(errands) do
			begins[last + 1] = after and after[nth] and "then" or true      -- ("then": it goes on from another errand)
			for _, k in ipairs(after and after[nth] or {}) do if not past[k] then begins[last + 1] = false end end
			last = last + long
		end
	end
	for k = 1, n do
		local q = ids[k]
		if past[k] then have = have + 1
		elseif not next_ or S.has(q) and not S.has(next_) then next_ = q
		-- nobody waits here for the one before: what still wants a better standing gives way to what doesn't
		elseif (g.each or parts) and wants(next_) and not S.has(next_) and not wants(q) and (begins[k] or past[k - 1] or g.each and not parts) then next_ = q end
	end
	if next_ and (g.each or parts) then
		for k = #open, 1, -1 do open[k] = nil end
		for k = 1, n do
			local q = ids[k]
			if not past[k] and (S.has(q) or g.each and not parts or begins[k] or begins[k] == nil and past[k - 1]) then open[#open + 1] = q end
		end
		next_ = open[2] and best(g, open) or next_
	end
	out.have, out.total = have, n
	local proof = (g.item and NR.itemCountBank(g.item) > 0) or (g.spell and knows(g.spell))
	if not proof and g.done then
		for _, q in ipairs(g.done[side] or {}) do if S.did(q) then proof = true end end
	end
	if proof or not next_ then out.st, out.have = "done", n return out end
	-- the last quest handed in closes it, whatever an earlier flag says
	if not g.done and not g.each and not parts and S.did(ids[n]) then out.st, out.have = "done", n return out end
	out.e = entry(next_)
	out.st = logState(next_, out.e)
	return out
end

-- The steps of a chain for you: the quest of each, whether it is behind you, and whether it begins an errand of its own.
function X.steps(g)
	local _, _, side = you()
	chainState(g, {}, side)
	return ids, past, begins
end

local function lockedFor(map, name)
	if notedWeek(map) then return true end
	if not GetNumSavedInstances then return false end
	for i = 1, GetNumSavedInstances() do
		local nm, _, _, _, locked, _, _, _, _, _, _, _, _, instance = GetSavedInstanceInfo(i)
		if locked and (instance == map or nm == name) then return true end
	end
	return false
end

-- ---------------------------------------------------------------- how far along your gear is
-- The goals sort themselves by it: dungeon gear first, then the raids, then what isn't about gear.
-- NakisEmber_Gear does the looking (NR.gear.progress: worn, bags, and the bank as last opened). It is asked a while
-- after you log in and when you change gear, never by the drawing; what it said last is kept for the character, so
-- the card opens in the right order. Nothing is hidden: a goal only goes further down, and its page says why.
local gear                 -- this session's answer, or nil until it has looked
local worth = {}           -- a thing you can buy: { rank, meta } (see wareWorth)
local LEAN = { fresh = { dungeon = 1, gear = 1, raid = -1 }, raid = { raid = 1, gear = 1, dungeon = -1 }, full = { dungeon = -1, set = -1, raid = -1 } }
local WHY = { fresh = "This can wait. Get dungeon gear first.", raid = "You can skip this. Your gear is good enough for raids.",
	full = "You can skip this. Nearly all of your gear is raid gear." }

function X.gearNow() return gear or NakisRoadChar and NakisRoadChar.sixtyGear or nil end

local function gold() return math.floor((GetMoney and GetMoney() or 0) / 10000) end
-- The lesson for the fast mounts costs more than you carry.
local function saving(g) return g.kind == "ride" and gold() < RIDE_CHEAP end

-- 1: this comes first now, -1: further down, 0: neither. What you ticked yourself never goes down.
local function lean(g)
	local now = g.aim and X.gearNow()
	local by = now and LEAN[now.stage] and LEAN[now.stage][g.aim] or 0
	if by < 0 and NakisRoadChar.sixtyList and NakisRoadChar.sixtyList[g.key] then return 0 end
	if by < 0 and g.kind == "coins" and X.better() then return 0 end      -- his things are worth dungeons while one of them beats yours
	return by
end
X.lean = lean
function X.why(g)
	if lean(g) >= 0 or X.status(g).st == "done" then return nil end
	return g.kind == "coins" and (NR.english and "This can wait. Pix sells nothing that is clearly better than yours."
		or "This can wait. I can't read all of Pix's things in your language yet, so look at them yourself.") or WHY[X.gearNow().stage]
end

-- What a thing you can buy would do for you. rank 1: better than what you wear, 2: it can't be told (or the game has not
-- sent it yet), 3: no better, 4: you have it. meta: that in a word.
local function wareWorth(id)
	if NR.itemCountBank(id) > 0 then return 4, "you have it" end
	local _, link = NR.itemInfo(id)
	if not link then return nil end
	local c, wait = NR.gear.compare(link)
	if not c then
		if wait == "blind" then return 2, "I can't read what it does" end
		if wait then return nil end
		return 2
	end
	if c.cannot then return 3 end
	if c.torn then return 2, "better, but you lose a set bonus" end
	if c.delta > 0 and not (c.pct and c.pct < NR.gear.SAME) then return 1, c.empty and "fills an empty slot" or c.pct and c.pct < 100 and (c.pct < 1 and "%.1f%% better than yours" or "%.0f%% better than yours"):format(c.pct) or "far better than yours" end
	if c.extra then return 2, "its effect isn't counted" end
	return 3
end
-- One of them is a sure step up.
function X.better()
	for _, w in ipairs(coins.wares) do if worth[w[1]] and worth[w[1]][1] == 1 then return true end end
	return false
end

local looking, begun = false, false
-- The good things to wear in your bags, blue or better, as one number: another number, and there is something to look at.
local wearable, inBags = {}, nil
local function gearInBags()
	local CT, sum = C_Container, 0
	if not (CT and CT.GetContainerNumSlots and CT.GetContainerItemID) then return 0 end
	for bag = 0, NUM_BAG_SLOTS or 4 do
		for slot = 1, CT.GetContainerNumSlots(bag) or 0 do
			local id = CT.GetContainerItemID(bag, slot)
			if id and not wearable[id] then
				local name, _, q, _, _, _, _, _, loc = NR.itemInfo(id)
				if name then wearable[id] = q and q >= 3 and loc and loc ~= "" and loc ~= "INVTYPE_BAG" and loc ~= "INVTYPE_NON_EQUIP_IGNORE" and id or 0 end
			end
			sum = sum + (id and wearable[id] or 0)
		end
	end
	return sum
end
local counted      -- { have, total } of the Legacy challenges, until one is earned or the page is opened
function X.look(again)
	if looking or not NR.atSixty then return end
	begun, counted = true, nil
	again = tonumber(again) or 0
	-- (not in a fight: swapping weapons there is no news)
	if InCombatLockdown and InCombatLockdown() then
		looking = true
		C_Timer.After(10, function() looking = false X.look(again) end)
		return
	end
	inBags = gearInBags()
	local ask = NR.gear and NR.gear.progress
	local p = ask and ask()
	if not p then return end
	local waiting = p.waiting
	if not waiting then
		gear = p
		NakisRoadChar.sixtyGear = { stage = p.stage, slots = p.slots, ready = p.ready, top = p.top }
	end
	local class = you()
	local function weigh(id)
		local rank, meta = wareWorth(id)
		if rank then worth[id] = { rank, meta } else waiting = true end
	end
	for _, w in ipairs(coins.wares) do if not w[5] and (not w[3] or has(w[3], class)) then weigh(w[1]) end end
	-- (the Honor gear is a long list: only for who follows it, or looks at it)
	if byKey.honorgear and (X.listed(byKey.honorgear) or X.shopping) then for _, w in ipairs(X.arms()) do weigh(w[1]) end end
	if waiting and again < 5 then      -- the game sends what it has not shown yet a moment later
		looking = true
		C_Timer.After(2, function() looking = false X.look(again + 1) end)
	end
	X.changed(true)
end

-- ---------------------------------------------------------------- Honor gear
-- What your side's quartermasters have for your class: { item, price, mark, how many }, armor by slot, then the arms.
local arms
function X.arms()
	local class, _, side = you()
	if arms and arms.of == side .. class then return arms end
	arms = { of = side .. class }
	local k = 0
	for id in ((honor[side] or {})[class] or ""):gmatch("%d+") do
		local s = honor.slots[k % #honor.slots + 1]
		k = k + 1
		arms[k] = { tonumber(id), s[1], s[2], s[3] }
	end
	for _, a in ipairs(honor.arms) do
		for id in (side == "A" and a[4] or a[5]):gmatch("%d+") do arms[#arms + 1] = { tonumber(id), a[1], a[2], a[3] } end
	end
	return arms
end
-- The ones that beat what you wear, cheapest first; then how many can't be told, and how many do nothing for you.
function X.armsWorth()
	local out, unsure, rest = {}, 0, 0
	for _, w in ipairs(X.arms()) do
		local is = worth[w[1]]
		if is and is[1] == 1 then out[#out + 1] = w w[5] = is[2]
		elseif is and is[1] > 2 then rest = rest + 1
		else unsure = unsure + 1 end
	end
	for k, w in ipairs(out) do w.at = k end
	table.sort(out, function(a, b) if a[2] ~= b[2] then return a[2] < b[2] end return a.at < b.at end)
	return out, unsure, rest
end
function X.canBuy(w) return (X.honor() or 0) >= w[2] and NR.itemCount(w[3]) >= w[4] end
local shop      -- the vendor, as the arrow wants one
local function shopEntry()
	local _, _, side = you()
	local v = honor.vendor and honor.vendor[side]
	if not v then return nil end
	if not shop or shop.name ~= v[1] then shop = { q = -2, name = v[1], giver = v[1], min = 60, at = { v[2], v[3], v[4] }, zone = zoneName(v[2]), again = true, shop = true } end
	return shop
end

-- What is still missing, in words, and that the bank has not been looked into.
function X.gearMissing(most)      -- most: name no more than so many
	local list, seen = {}, {}
	for _, name in ipairs(gear and gear.stage == "fresh" and gear.missing or {}) do
		if not seen[name] then seen[name] = true list[#list + 1] = name end
	end
	if most and #list > most + 1 then return ("%s and %d more"):format(table.concat(list, ", ", 1, most), #list - most) end
	return #list > 0 and (#list > 1 and table.concat(list, ", ", 1, #list - 1) .. " and " or "") .. list[#list] or nil
end
function X.gearHint(brief)      -- brief: the line above says already what is missing
	if not gear then return nil end
	local said = not brief and X.gearMissing()
	said = said and "Still to get: " .. said .. "." or nil
	local bank = not gear.bank and gear.stage ~= "full" and "Open your bank once, so the gear in it counts too." or nil
	return said and bank and said .. "\n" .. bank or said or bank
end

-- ---------------------------------------------------------------- reputation hand-ins
-- Where one hand-in stands: { st, q, gate, have, need, short } (kept on the row). st: "ready" (your bags hold it all),
-- "log" (in your log), "take" (work with nothing to bring: pick it up), "gather" (short: what is still missing, or with
-- banked: what is only in your bank),
-- "start" (gate: the quest that opens it) or "later" (your standing is too low). nil: not yours, or you are past it.
local function handNow(h, side, class, pts)
	if h.side and h.side ~= side or h.classes and not has(h.classes, class) or h.hi and pts >= h.hi then return nil end
	local n = h.now
	if not n then n = {} h.now = n end
	n.h, n.gate, n.have, n.need, n.short, n.banked = h, nil, 0, 0, nil, false
	-- the same errand at two givers: the one in your zone, else your side's own
	local here = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	n.q = h.q[1]
	for _, q in ipairs(#h.q > 1 and h.q or {}) do
		local at = entry(q) and entry(q).at
		if at and at[1] == here then n.q = q end
	end
	for _, q in ipairs(h.q) do if S.has(q) then n.q = q n.st = S.finished(q) and "ready" or "log" return n end end
	for k = 1, #(h.items or {}), 2 do
		local got, want = NR.itemCount(h.items[k]), h.items[k + 1]
		n.have, n.need = n.have + math.min(got, want), n.need + want
		if got < want and (not n.short or n.banked) then      -- (what you have nowhere is said before what lies in the bank)
			local bank = NR.itemCountBank(h.items[k]) >= want
			if not (bank and n.short) then n.short, n.banked = k, bank end
		end
	end
	local first = h.first
	if first and not S.did(pick(first[#first])) then
		for _, step in ipairs(first) do
			local q = pick(step)
			if not S.did(q) then n.gate, n.st = q, "start" return n end
		end
	end
	if h.lo and pts < h.lo then n.st = "later" return n end
	n.st = not h.items and "take" or n.short and "gather" or "ready"
	return n
end

local RANK = { ready = 5, log = 4, take = 3.5, gather = 3, start = 2, later = 1 }
-- The hand-in that is furthest along, as a goal's next move.
local function bestHand(out, list, side, class, pts)
	local best, score
	for _, h in ipairs(list) do
		local n = handNow(h, side, class, pts)
		if n then
			local r = RANK[n.st] + (n.need > 0 and n.have / n.need or 0) * 0.9
			if not best or r > score then best, score = n, r end
		end
	end
	if not best then return out end
	out.hand = best
	if best.st == "ready" or best.st == "log" then out.st, out.e = best.st, entry(best.q)
	elseif best.st == "take" then out.st, out.e = "go", entry(best.q)
	elseif best.st == "start" then
		out.e = entry(best.gate)
		out.st = logState(best.gate, out.e)
	end
	return out
end
local scratch = {}      -- reused
local function repState(g, out, side, class)
	local pts = G.repWith(g.faction)
	out.st, out.have, out.total, out.hand = "rep", pts, STANDS[g.want], nil
	if pts and pts >= STANDS[g.want] then out.st = "done" return out end
	bestHand(out, g.hand or {}, side, class, pts or 0)
	-- their own quests come first, while there is no more to a hand-in than what you still gather for
	local n = out.hand
	if (g.steps or g[side]) and (not n or n.st == "gather" or n.st == "later") then
		local own = chainState(g, scratch, side)
		if own.st == "done" then out.dry = not n or n.st == "later" or nil
		elseif own.st ~= "wait" or not n then out.st, out.e, out.hand = own.st, own.e, nil end
	end
	return out
end

-- ---------------------------------------------------------------- the raid set
-- Your six pieces: { slot, h = the hand-in that makes it (its token first, then what the dungeons add), own = the piece of
-- any of your class's sets, by item }. A piece you have needs no hand-in; one whose token you lack is the raid's business.
local pieces, open = nil, {}
function X.pieces()
	local class = you()
	if pieces and pieces.of == class then return pieces end
	pieces = { of = class }
	local mine, all = set.token[class], {}
	for id in (set.sets[class] or ""):gmatch("%d+") do all[#all + 1] = tonumber(id) end
	for k, p in ipairs(set.pieces) do
		local items, own = { p[2][mine], 1 }, {}
		for _, id in ipairs(p[4]) do items[#items + 1] = id items[#items + 1] = 1 end
		for i = k, #all, #set.pieces do own[#own + 1] = all[i] end
		pieces[k] = { p[1], h = { q = { p[3][mine] }, items = items, slot = p[1]:lower() }, own = own }
	end
	return pieces
end
function X.hasPiece(p)
	for _, id in ipairs(p.own) do if NR.itemCountBank(id) > 0 then return true end end
	return false
end
-- What Loren makes of each: with more than one set for your class he lets you choose, so it is the one your spec likes
-- best, the same set for all six; the first when the game won't say what they do. Asked for by the first words that
-- name a piece, and again by the page when it opens.
local fitting = false
function X.fit(again)
	local waiting, sum, count, best = false, {}, {}, nil
	for _, p in ipairs(X.pieces()) do
		for k, id in ipairs(p.own) do
			local _, link = NR.itemInfo(id)
			local n = link and (#p.own == 1 and 0 or NR.gear.score(link))
			if n then sum[k], count[k] = (sum[k] or 0) + n, (count[k] or 0) + 1 else waiting = true end
		end
	end
	for k = 1, #X.pieces()[1].own do if sum[k] and (not best or sum[k] / count[k] > sum[best] / count[best]) then best = k end end
	if not waiting or again == 4 then for _, p in ipairs(pieces) do p.best = p.own[best or 1] end end
	if waiting and again < 4 then C_Timer.After(1 + again, function() X.fit(again + 1) end) end      -- (the game sends them a moment later)
	X.changed(true)
end
function X.refit() if fitting then X.fit(0) end end
-- The piece itself: the one you have, else the one for you. -> its item, its name once the game has sent it
function X.made(p)
	local id = p.best or #p.own == 1 and p.own[1] or nil
	for _, own in ipairs(p.own) do if NR.itemCountBank(own) > 0 then id = own end end
	local name = id and NR.itemInfo(id)
	if not name and not fitting then fitting = true C_Timer.After(0.1, function() X.fit(0) end) end
	return id, name
end
-- The piece you clicked to go for, by its place in the list, until you have it.
function X.aimed()
	local k = NakisRoadChar and NakisRoadChar.sixtyPiece
	local p = k and X.pieces()[k]
	return p and not X.hasPiece(p) and k or nil
end
function X.aim(k)
	NakisRoadChar.sixtyPiece = X.aimed() ~= k and k or nil
	if NakisRoadChar.sixtyPiece then X.pin("raidset") else X.changed(true) end
end
-- ---------------------------------------------------------------- the secret
-- One thing to do after the other (NR.sixtyHunt). What you carry, wear or have handed in shows how far you are; talking to
-- somebody leaves no such trace, so that is noted for the character when you walk away from him.
local hunt, clue = nil, {}      -- the steps for your side; whether each is behind you
function X.hunt()
	local _, _, side = you()
	if hunt and hunt.of == side then return hunt, clue end
	hunt = { of = side }
	for line in (NR.sixtyHunt or ""):gmatch("[^\n]+") do
		local p = { strsplit("|", line) }
		for k = 3, 5 do p[k] = tonumber(p[k]) end
		for k, v in p[8]:gmatch("(%a+)=(%S+)") do
			if k == "items" or k == "quests" or k == "talk" then
				p[k] = {}
				for id in v:gmatch("%d+") do p[k][#p[k] + 1] = tonumber(id) end
			else p[k] = tonumber(v) or v end
		end
		if not p.side or p.side == side then hunt[#hunt + 1] = p end
	end
	return hunt, clue
end
local function noted(k)
	local c = NakisRoadChar and NakisRoadChar.sixtyHunt
	return c and c[k] or false
end
local function note(k)
	NakisRoadChar.sixtyHunt = NakisRoadChar.sixtyHunt or {}
	NakisRoadChar.sixtyHunt[k] = true
end
local function proven(p, k)
	for _, id in ipairs(p.items or {}) do if NR.itemCountBank(id) >= (p.many or 1) then return true end end
	for _, q in ipairs(p.quests or {}) do if S.did(q) then return true end end
	return noted(k)
end
-- The step you clicked to go for, until it is behind you.
function X.huntAim(k)
	NakisRoadChar.sixtyStep = NakisRoadChar.sixtyStep ~= k and k or nil
	if NakisRoadChar.sixtyStep then X.pin("dawn") else X.changed(true) end
end
local function huntState(out)
	local list = X.hunt()
	local from = #list + 1      -- a later one that takes all before it, or those from its start on
	for k = #list, 1, -1 do
		local p = list[k]
		local yes = proven(p, k)
		if yes and p.keep and not noted(k) then note(k) end
		clue[k] = yes or k >= from
		if clue[k] and p.all then from = 1 elseif clue[k] and p.start then from = math.min(from, p.start) end
	end
	out.have, out.total, out.step = 0, #list, nil
	for k = #list, 1, -1 do if clue[k] then out.have = out.have + 1 else out.step = k end end
	out.first = out.step
	local aim = NakisRoadChar and NakisRoadChar.sixtyStep
	if aim and list[aim] and not clue[aim] then out.step = aim end
	if not out.step or clue[#list] then out.st, out.have, out.step = "done", #list, nil return out end
	local p = list[out.step]
	p.e = p.e or { q = -10 - out.step, name = p[1], giver = p[6], min = 1, at = { p[3], p[4], p[5] }, zone = zoneName(p[3]), again = true, hunt = true }
	out.e = p.e
	return out
end
-- A step you chose before its turn: what comes first.
function X.early(s)
	return s.step and s.step ~= s.first and ("You picked this one. In order, %s comes next."):format((X.hunt()[s.first][1]:gsub("^The ", "the "))) or nil
end
local speaking
NR.on("GOSSIP_SHOW", function()
	local guid = UnitGUID and UnitGUID("npc")
	if not guid or issecretvalue and issecretvalue(guid) then speaking = nil return end      -- (the game may hide who it is)
	speaking = tonumber(guid:match("^%a+%-%d+%-%d+%-%d+%-%d+%-(%d+)"))
end)
NR.on("GOSSIP_CLOSED", function()
	local new = false
	for k, p in ipairs(speaking and X.hunt() or {}) do
		if p.talk and p.talk[1] == speaking and not noted(k) and NR.itemCount(p.talk[2]) > 0 then note(k) new = true end
	end
	speaking = nil
	if new then X.changed(true) end
end)

local function setState(out, side, class)
	for k = #open, 1, -1 do open[k] = nil end
	out.st, out.have, out.total = "rep", 0, #set.pieces
	local aim = X.aimed()
	for k, p in ipairs(X.pieces()) do
		if X.hasPiece(p) then out.have = out.have + 1
		elseif k == aim or not aim and (NR.itemCountBank(p.h.items[1]) > 0 or S.has(p.h.q[1])) then open[#open + 1] = p.h end
	end
	if out.have == out.total then out.st = "done" return out end
	return bestHand(out, open, side, class, 0)
end

-- ---------------------------------------------------------------- mounts, and the Legacy challenges
local rides      -- the spells of the mounts you have; read again when you learn one
NR.on("NEW_MOUNT_ADDED", function() rides = nil end)
local function hasRide(item, spell)
	if not rides then
		rides = {}
		local MJ = C_MountJournal
		local ok, list = pcall(function() return MJ.GetMountIDs() end)
		for _, id in ipairs(ok and type(list) == "table" and list or {}) do
			local _, sp, _, _, _, _, _, _, _, _, mine = MJ.GetMountInfoByID(id)
			if sp and mine then rides[sp] = true end
		end
	end
	return rides[spell] or knows(spell) or NR.itemCountBank(item) > 0
end
-- The mounts your side can chase: { name, how, have }.
function X.mounts()
	local _, _, side = you()
	local out = {}
	for _, m in ipairs(NR.sixtyMounts or {}) do
		if not m[5] or m[5] == side then out[#out + 1] = { m[3], m[4], hasRide(m[1], m[2]) } end
	end
	return out
end

local function achieved(id)
	local ok, _, _, _, done = pcall(GetAchievementInfo, id)
	return ok and done or false
end
-- The challenges by kind: { what, done, of }, and the two sums; nil where the game doesn't say. Each has two numbers.
function X.legacy()
	if not GetAchievementInfo then return nil end
	local out, have, total = {}, 0, 0
	for k, r in ipairs(NR.sixtyLegacy or {}) do
		local a, b, twins, n, of = r[2], r[3], {}, 0, 0
		for i = 1, #b, 2 do for id = b[i], b[i + 1] do twins[#twins + 1] = id end end
		for i = 1, #a, 2 do
			for id = a[i], a[i + 1] do
				of = of + 1
				if achieved(id) or achieved(twins[of]) then n = n + 1 end
			end
		end
		out[k] = { r[1], n, of }
		have, total = have + n, total + of
	end
	return out, have, total
end

-- Every hand-in of a reputation as it stands for you, for the page.
function X.hands(g)
	local class, _, side = you()
	local pts, out = G.repWith(g.faction) or 0, {}
	for _, h in ipairs(g.hand or {}) do out[#out + 1] = handNow(h, side, class, pts) end
	return out
end

-- How many more hand-ins to the standing you are after, or nil.
function X.handsLeft(s)
	local pays = s.hand and s.hand.h.pays
	if not pays or not s.total or s.hand.h.hi then return nil end
	return math.ceil((s.total - (s.have or 0)) / pays)
end

local function thing(item) return things[item] and things[item][1] or "?" end
X.thing = thing
function X.from(item) return things[item][3], things[item][4] end      -- who has it, and where
function X.farmed(item) return things[item][2] end      -- the Farming page knows its drops
-- The item a hand-in is short of, when something out there drops it.
function X.dropOf(n)
	local item = n and n.st == "gather" and not n.banked and n.h.items[n.short]
	return item and things[item] and things[item][2] and item or nil
end

-- ---------------------------------------------------------------- the dungeon coins
-- The game marks each boss it has paid you for today with a hidden quest; what comes in is counted here as well,
-- by dungeon, for the ones whose marks nobody has written down.
local function dayEnds()
	local left = C_DateAndTime and C_DateAndTime.GetSecondsUntilDailyReset and C_DateAndTime.GetSecondsUntilDailyReset()
	local now = GetServerTime and GetServerTime() or time()
	return now, now + (left and left > 0 and left or 86400)
end
function X.today()
	local t = NakisRoadChar and NakisRoadChar.sixtyCoins
	return t and t.ends > (dayEnds()) and t or nil
end
local function currency(id)
	local C = C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo and C_CurrencyInfo.GetCurrencyInfo(id)
	return C and C.quantity or nil
end
function X.num(n) return BreakUpLargeNumbers and BreakUpLargeNumbers(n) or tostring(n) end
function X.purse() return currency(coins.id) end
function X.honor() return currency(honor.id) end
function X.places()
	local out = {}
	for k, p in ipairs(coins.places) do
		local left = {}
		for _, b in ipairs(p[2]) do if not flagged(b[1]) then left[#left + 1] = b[2] end end
		out[k] = { name = p[1], total = #p[2], left = left, map = p[3] }
	end
	return out
end
-- What Pix Xizzix has for your class: { name, price, rank, meta, plain = no gear } (see wareWorth), what beats yours
-- first, then cheapest first.
function X.wares()
	local class, out = you(), {}
	for rank = 1, 4 do
		for _, w in ipairs(coins.wares) do
			local is = worth[w[1]]
			if (not w[3] or has(w[3], class)) and (is and is[1] or 2) == rank then out[#out + 1] = { w[4], w[2], rank, is and is[2], plain = w[5] } end
		end
	end
	return out
end
-- The least you need for a piece that is worth having, or nil when nothing he has beats yours.
function X.least()
	local class, least, sure = you(), nil, X.better()
	for _, w in ipairs(coins.wares) do
		local rank = worth[w[1]] and worth[w[1]][1] or 2
		if not w[5] and (rank == 1 or rank == 2 and not sure) and (not w[3] or has(w[3], class)) then least = math.min(least or w[2], w[2]) end
	end
	return least
end
local pix = { q = -1, name = "Pix Xizzix", giver = "Pix Xizzix", min = 55, at = { 1434, 28.5, 75.8 }, again = true }

-- When a recipe can be made again: seconds left, or 0.
function X.wait(spell)
	local ok, left = pcall(function()
		local cd = C_Spell and C_Spell.GetSpellCooldown and C_Spell.GetSpellCooldown(spell)
		local from, long = cd and cd.startTime, cd and cd.duration
		if not cd and GetSpellCooldown then from, long = GetSpellCooldown(spell) end
		return from and long and long > 60 and math.max(0, from + long - GetTime()) or 0      -- (under a minute is only the game's own beat)
	end)
	return ok and left or 0
end
X.knows = knows

NR.on("ACHIEVEMENT_EARNED", function() counted = nil end)

local cache = {}
-- Where you stand on a goal: { st =, have =, total =, e = the next quest's entry }.
-- st: "done", "go" (go and pick it up), "log" (in your log), "ready" (hand it in), "wait" (something first),
-- "rep" (a standing: have/total are its points; hand = its best hand-in) or "page" (it only opens a page of the book).
function X.status(g)
	local out = cache[g.key]
	if not out then out = {} cache[g.key] = out end
	out.st, out.have, out.total, out.e, out.hand, out.step, out.need, out.dry = "go", nil, nil, nil, nil, nil, nil, nil
	local class, race, side = you()
	if g.kind == "chain" then return chainState(g, out, side) end
	if g.kind == "ride" then
		out.e = rideEntry(race)
		if knows(RIDING) or (out.e and S.did(out.e.q)) then out.st = "done" end
	elseif g.kind == "epic" then
		local q = g.byRace[race or 0]
		out.e = q and entry(q)
		if S.did(q) then out.st = "done"
		elseif S.has(q) then out.st = logState(q, out.e)
		elseif not knows(RIDING) then out.st = "wait" end
	elseif g.kind == "weekly" then
		local noted = notedWeek(g.key)      -- (false: the game still calls last week's done, and it is not)
		if noted then out.st = "done" return out end
		out.st = "go"
		for _, q in ipairs(g.ids) do
			if flagged(q) and noted == nil then out.st, out.e = "done", entry(q) return out end
			if S.has(q) then out.st, out.e = S.finished(q) and "ready" or "log", entry(q) return out end
		end
		out.e = g.key == "demand" and X.pixEntry() or entry(g.ids[1])
		if g.day then
			local d = C_DateAndTime and C_DateAndTime.GetCurrentCalendarTime and C_DateAndTime.GetCurrentCalendarTime()
			if not (d and d.weekday == g.day) then out.st = "wait" end
		end
	elseif g.kind == "lock" then
		if lockedFor(g.map, g.name) then out.st = "done"
		elseif g.need and byKey[g.need] then
			local k = byKey[g.need]
			local need = cache[k.key]
			if not need then need = {} cache[k.key] = need end
			need.st, need.have, need.total, need.e = "go", nil, nil, nil
			if chainState(k, need, side).st ~= "done" then out.st, out.need = "wait", k end
		end
	elseif g.kind == "rep" then
		return repState(g, out, side, class)
	elseif g.kind == "set" then
		return setState(out, side, class)
	elseif g.kind == "hunt" then
		return huntState(out)
	elseif g.kind == "own" then
		out.st = NR.itemCountBank(g.item) > 0 and "done" or "rep"
	elseif g.kind == "mounts" then
		local list = X.mounts()
		out.have, out.total = 0, #list
		for _, m in ipairs(list) do if m[3] then out.have = out.have + 1 end end
		out.st = out.have == out.total and "done" or "rep"
	elseif g.kind == "legacy" then
		if not counted then
			local _, have, total = X.legacy()
			counted = { have, total }
		end
		out.have, out.total = counted[1], counted[2]
		out.st = out.have == out.total and "done" or "rep"
	elseif g.kind == "honor" then
		out.st = "rep"
		for _, w in ipairs((X.armsWorth())) do if X.canBuy(w) then out.e = shopEntry() end end
	elseif g.kind == "coins" then
		out.have, out.total = 0, 0
		for _, p in ipairs(coins.places) do
			for _, b in ipairs(p[2]) do
				out.total = out.total + 1
				if flagged(b[1]) then out.have = out.have + 1 end
			end
		end
		out.st = out.have == out.total and "done" or "rep"
		-- to Pix only when there is something to do there: his first quest takes one, and after it what you can afford
		local purse, least = X.purse(), 1
		if S.did(coins.first) then least = X.least() end
		if not purse or least and purse >= least then out.e = S.did(coins.first) and pix or entry(coins.first) end
		pix.zone = zoneName(1434)
	elseif g.kind == "cool" then
		out.st = "done"
		for _, sp in ipairs(g.spells) do if knows(sp) and X.wait(sp) == 0 then out.st = "rep" end end
	elseif g.kind == "gear" then
		local now = X.gearNow()
		out.st = now and now.stage == "full" and "done" or "rep"
		if now then out.have, out.total = now.stage == "fresh" and now.ready or now.top, now.slots end
	else
		out.st = "page"
	end
	return out
end

X.standName = STAND_NAME

-- ---------------------------------------------------------------- which goal the card shows
local function char()
	local c = NakisRoadChar or {}
	c.sixtySkip = c.sixtySkip or {}
	return c
end

local LEADS = { chain = true, ride = true, epic = true, weekly = true }
local HANDS = { rep = true, set = true }                  -- it asks for things you hand in
local LAST = { rep = true, set = true, own = true, hunt = true }       -- worked at a little at a time

local function hereMap() return C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player") or nil end
local function aloft() return UnitOnTaxi and UnitOnTaxi("player") or false end
-- Its next stop stands in this zone: who has it, who takes it, or where its work is.
local function stopsIn(s, map)
	local e = s.e
	if not (e and map) then return false end
	local at = e.at
	if s.st == "log" then at = select(2, S.legOf(e)) elseif s.st == "ready" then at = e.toAt or e.at end
	return at ~= nil and at[1] == map
end

-- The goal the arrow goes along, one stop after the other (see "leading there"), and the one the card showed last.
local along, shown
function X.along() return along end

-- The goal the arrow goes along, else the one you put on your card, else the first on your list still open that you
-- have not set aside: what has an end before the reputations, and among those what you can hand in now before what you
-- still gather for. Of goals that matter as much, one with something to do in your zone comes first. A
-- hand-in waiting in your zone comes before them all, unless the arrow is already on your way somewhere.
local function skipped(c, key) return has(c.sixtySkip, key) or X.isAside(key) end
local function handHere(c, here)
	if not here or S.queue[1] or S.lead then return end
	for _, g in ipairs(goals) do
		if HANDS[g.kind] and X.listed(g) and X.applies(g) and not skipped(c, g.key) then
			local s = X.status(g)
			if s.st == "ready" and stopsIn(s, here) then return g, s end
		end
	end
end

-- There is no next stop to wait for: it is done, waits for something else, or there is nothing left to bring.
local function over(s) return s.st == "done" or s.st == "wait" or s.st == "page" or s.st == "rep" and not s.e end

local function choose()
	local c = char()
	local on = along and byKey[along]
	if on then
		local s = X.status(on)
		if not over(s) then return on, s end
	end
	local pin = c.sixtyPin and byKey[c.sixtyPin]
	if pin and X.applies(pin) then
		local s = X.status(pin)
		if s.st ~= "done" and s.st ~= "page" then return pin, s end
		c.sixtyPin = nil
	end
	-- (the zones you fly over change nothing)
	local kept = shown and aloft() and byKey[shown]
	if kept and X.listed(kept) and X.applies(kept) and not skipped(c, shown) and not over(X.status(kept)) then return kept, X.status(kept) end
	local here = hereMap()
	local near, how = handHere(c, here)
	if near then return near, how end
	-- by what your gear says: first what matters now, last what doesn't any more; with raid gear all over, that
	-- comes after the reputations too
	local full = (X.gearNow() or cache).stage == "full"
	local best, top, down, save, close = nil, 0, nil, nil, false      -- (close: the best so far is in your zone)
	local function take(g, s, r, by)
		if r > top or r == top and not close and lean(best) == by and stopsIn(s, here) then best, top, close = g, r, stopsIn(s, here) end
	end
	for by = 1, -1, -1 do
		local first
		for _, g in ipairs(goals) do
			if (LEADS[g.kind] or LAST[g.kind]) and lean(g) == by and X.listed(g) and X.applies(g) and not skipped(c, g.key) then
				local s = X.status(g)
				if g.kind == "weekly" and s.st == "go" then      -- a new errand waits for a hand-in that is ready
					take(g, s, 3.5, by)
				elseif LEADS[g.kind] then
					if s.st == "go" or s.st == "log" or s.st == "ready" then
						if saving(g) then save = g
						elseif by < 0 and full then down = down or g
						elseif stopsIn(s, here) then return g, s
						else first = first or g end
					end
				elseif s.st ~= "done" and s.st ~= "wait" and not s.dry then
					local r = s.st == "ready" and 4 or s.st == "log" and 3 or (s.hand or s.e) and 2 or 1
					if r == 1 and by < 0 and full then down = down or g
					else take(g, s, r, by) end
				end
			end
		end
		if first then return first, X.status(first) end
	end
	best = best or down or save
	if best then return best, X.status(best) end
end
function X.next()
	local g, s = choose()
	if not aloft() then shown = g and g.key end
	return g, s
end

-- How many goals on your list are done, and how many there are.
function X.count()
	local done, total = 0, 0
	for _, g in ipairs(goals) do
		if X.listed(g) and X.applies(g) then
			total = total + 1
			if X.status(g).st == "done" then done = done + 1 end
		end
	end
	return done, total
end

-- ---------------------------------------------------------------- leading there
function X.canLead(s)
	local e = s.e
	if not e then return false end
	if e == pix or e.shop or e.q == coins.first then return true end
	if s.st == "log" or s.st == "ready" then return S.legOf(e) ~= nil or e.again and s.st == "ready" and e.at ~= nil end
	return s.st == "go" and e.at ~= nil
end

-- g: that goal's card and page also say so in the moment between two stops.
function X.leading(s, g)
	local e = s and s.e
	if not e then
		local d = s and g and S.door and X.doorOf(g, s)
		return d and d.name == S.door or false
	end
	return (S.on(e) or g ~= nil and along == g.key and not (NR.arrow and NR.arrow.trip) and X.canLead(s)) and true or false
end

-- One click, and the arrow goes from stop to stop along the goal until you say stop. A stop ends by
-- itself (Side.lua: picked up, done, handed in) and tells us; `stop` is the one we set it on.
local stop
local function aim(s, quiet)
	local e = s.e
	if S.legOf(e) then S.leadTo(e, quiet)
	elseif e.at then
		S.go({ e }, true)
		if not quiet then NR.say(("Follow the arrow to %s%s."):format(e.giver or e.name, e.zone and (" in " .. e.zone) or "")) end
	else return end
	stop = e
end
function X.lead(g)
	local s = X.status(g)
	if not s.e then      -- no person to see: the entrance it is behind
		local d = X.doorOf(g, s)
		along = nil
		if d and S.toDoor(d) then NakisRoadChar.sixtyDoor = { key = g.key, name = d.name }
		elseif d then NR.say(("I don't know where the entrance to %s is yet."):format(d.name)) end
		X.changed(true)
		return
	end
	along = X.canLead(s) and g.key or nil
	aim(s)
	X.changed(true)
end

local function small(words) return words:sub(1, 1):lower() .. words:sub(2) end
-- On to the goal's next stop, if it has one now. True when the arrow moved.
local function onward()
	local g = byKey[along]
	local s = X.status(g)
	local on = S.queue[1] or S.lead and S.lead.e or nil
	if over(s) then
		along = nil
		if on and on == stop and s.st ~= "rep" then S.back(true) end
		if s.st == "done" then NR.say("All done: " .. whole(g) .. ".")
		elseif s.st == "wait" then NR.say(("%s: %s."):format(whole(g), small(X.plain(X.say(g, s, {})))))
		elseif not on then NR.say("That was the last stop for now.") end
		return true
	end
	-- not in the air, nor in a dungeon (its own guide has the arrow there), nor while you are on a trip of another kind
	if aloft() or IsInInstance and IsInInstance() or S.door or on and on ~= stop then return false end
	if on == s.e and on or not X.canLead(s) then
		if on and on == s.e and not (NR.arrow and NR.arrow.trip) then aim(s, true) end      -- (something else had the arrow, and is over)
		return false
	end
	if not on and NR.arrow and NR.arrow.trip then return false end
	local there = stop and stop.to or nil
	aim(s, true)
	if not (s.st == "go" and there and there == s.e.giver) then NR.say("Next: " .. small(X.plain(X.say(g, s, {}))) .. ".") end      -- (you stand in front of him)
	return true
end
-- Side.lua: a stop is behind you. True while there is a goal to go on with (then nothing is said of the stop itself).
function X.stopOver()
	if not (NR.atSixty and along) then return false end
	C_Timer.After(0.5, function() X.changed() end)
	return true
end
-- Side.lua: the arrow was put away.
function X.letGo() along = nil end
-- The arrow goes with the goal it was for: put aside, or taken off your list.
function X.dropArrow(key)
	local door = NakisRoadChar.sixtyDoor
	if along == key or door and door.key == key and S.door == door.name or X.leading(X.status(byKey[key]), byKey[key]) then S.back(true) end
end
-- And an entrance with what was behind it: the raid is done for the week, or the thing is yours.
local function doorOver()
	local door = NakisRoadChar and NakisRoadChar.sixtyDoor
	if not door or not S.door then return false end
	local g = byKey[door.key]
	local d = S.door == door.name and g and X.doorOf(g, X.status(g))
	if d and d.name == S.door then return false end
	NakisRoadChar.sixtyDoor = nil
	if S.door ~= door.name then return false end      -- (an entrance you chose elsewhere)
	S.back(true)
	return true
end

function X.stop()
	X.letGo()
	S.back()
	X.changed(true)
end

-- "Not now": the card moves on to the next goal; the back mark brings it round again.
function X.notNow()
	local g = X.next()
	if not g then return end
	local c = char()
	if c.sixtyPin == g.key then c.sixtyPin = nil end
	if not has(c.sixtySkip, g.key) then c.sixtySkip[#c.sixtySkip + 1] = g.key end
	if NR.sixtyLearn then NR.sixtyLearn.aside(g) end      -- (Learn.lua: the third time, an offer)
	X.letGo()
	S.back()
	X.changed(true)
end

function X.bringBack()
	local c = char()
	if X.dayNow() or X.anyAside() then c.sixtySkip = {} return X.againToday() end      -- (from the list: everything)
	if #c.sixtySkip == 0 then return end
	X.dayShut()
	c.sixtyPin = table.remove(c.sixtySkip)
	X.changed(true)
end

function X.pin(key)
	local c = char()
	X.dayShut()
	if along ~= key then along = nil end      -- (the arrow keeps the stop it is on, and no further)
	if byKey[key] and not X.listed(byKey[key]) then setListed(byKey[key], true) end
	c.sixtyPin = key
	if X.isAside(key) then NakisRoadChar.sixtyNot.keys[key] = nil end
	for k = #c.sixtySkip, 1, -1 do if c.sixtySkip[k] == key then table.remove(c.sixtySkip, k) end end
	X.changed(true)
end

function X.setAside() return #char().sixtySkip + (X.anyAside() and 1 or 0) end

-- ---------------------------------------------------------------- the card's words
local function factionName(id)
	local d = C_Reputation and C_Reputation.GetFactionDataByID and C_Reputation.GetFactionDataByID(id)
	local name = d and d.name or GetFactionInfoByID and GetFactionInfoByID(id)
	if name and name ~= "" then return name end
	for _, g in ipairs(goals) do if g.faction == id then return whole(g) end end
	return "them"
end
X.factionName = factionName
-- The sentence for a goal's next move, in pieces: plain words, and { kind, words } the card colours.
function X.say(g, s, out)
	for k = #out, 1, -1 do out[k] = nil end
	local e = s.e
	local full = X.lines(g, s)      -- (Day.lua: what, from whom and where)
	local here = C_Map and C_Map.GetBestMapForUnit and zoneName(C_Map.GetBestMapForUnit("player"))
	local function add(a) out[#out + 1] = a end
	local function at(who, zone)
		if zone == here then zone = nil end      -- you are standing in it
		if who then add({ "who", who }) end
		if zone then add(" in ") add({ "place", zone }) end
	end
	if full then
		for _, p in ipairs(full[1]) do
			if type(p) == "table" and p[1] == "place" and p[2] == here and out[#out] == " in " then out[#out] = nil
			elseif p ~= "" then add(p) end
		end
	elseif g.kind == "coins" then
		if e then add(e == pix and "Spend them with " or "Bring your first to ") at(e.giver, e.zone)
		else add(("%d bosses still have coins for you today"):format(s.total - s.have)) end
	elseif g.kind == "cool" then add(s.st == "done" and "Nothing is ready yet" or "Something is ready to make")
	elseif g.kind == "honor" then
		local n = X.honor()
		if e then add("Spend your Honor with ") at(e.giver, e.zone)
		else add(n and X.num(n) .. " Honor so far" or "Honor from battlegrounds") end
	elseif g.kind == "own" then
		if s.st == "done" then add("You have it") else add("Take it from ") at(g.from[1], g.from[2]) end
	elseif s.step then
		local p = X.hunt()[s.step]
		add(p[2]) add({ p[2] == "Talk to " and "who" or "quest", (p[1]:gsub("^The ", "the ")) })
		if e.zone and e.zone ~= here then add(" in ") add({ "place", e.zone }) end
	elseif g.kind == "mounts" or g.kind == "legacy" then
		add(("%d of %d %s"):format(s.have, s.total, g.kind == "mounts" and "are yours" or "done"))
	elseif g.kind == "gear" then
		add(s.st == "done" and "Nearly all of your gear is raid gear" or not s.have and "Checking your gear"
			or ("%d of %d slots %s"):format(s.have, s.total, X.gearNow().stage == "fresh" and "are ready for raids" or "have raid gear"))
	elseif s.st == "wait" and g.day then add("On Sundays, in ") add({ "place", e.zone or "Stranglethorn Vale" })
	elseif s.hand and s.hand.st == "gather" then
		local n = s.hand
		local item, want = n.h.items[n.short], n.h.items[n.short + 1]
		if n.banked then add("Take ") add({ "quest", thing(item) }) add(" out of your bank")
		elseif n.h.slot then add(("For your %s, get "):format(n.h.slot)) add({ "quest", thing(item) })
		else
			local got, all = NR.itemCount(item), NR.itemCountBank(item)
			add("Gather ") add({ "quest", thing(item) }) add((all > got and ": %d of %d in your bags, %d in your bank" or ": %d of %d in your bags"):format(got, want, all - got))
		end
	elseif g.kind == "set" and s.st == "rep" then
		add(("%d of %d pieces. The next one needs a token from a raid boss"):format(s.have, s.total))
	elseif s.st == "rep" then
		add(s.have and ("%s of %s to %s"):format(X.num(math.max(0, s.have)), X.num(s.total), STAND_NAME[g.want]) or "You haven't met them yet")
	elseif g.kind == "lock" then
		add(s.st == "done" and "Done this week" or s.st == "wait" and "You need the Drakefire Amulet first" or "Not done yet this week")
	elseif s.st == "done" then add(g.kind == "weekly" and "Done this week" or "Done")
	elseif not e then add(g.about)
	elseif g.kind == "ride" then
		add("Learn it from ") at(e.giver, e.zone)
	elseif s.st == "ready" and s.hand and s.hand.h.slot then
		local name
		for _, p in ipairs(X.pieces()) do if p.h == s.hand.h then name = select(2, X.made(p)) end end
		add("Trade for ") add(name and { "quest", name } or "your " .. s.hand.h.slot) add(" with ") at(e.to or e.giver, e.zone or e.toZone)
	elseif s.st == "ready" then
		add("Hand in ") add({ "quest", e.name })
		if e.to then add(" to ") at(e.to, e.toZone) end
	elseif s.st == "log" then
		add("Work on ") add({ "quest", e.name })
		local _, spot = S.legOf(e)
		if spot then at(nil, spot[4] or zoneName(spot[1]))
		elseif e.to then add(", then see ") at(e.to, e.toZone) end
	elseif s.st == "wait" and wants(e.q) then
		local name, who = standing(e.q)
		add(("You need %s with "):format(name)) add({ "who", factionName(who) })
	elseif s.st == "wait" then
		add(g.kind == "epic" and "Learn Journeyman Riding first" or ("Opens at level %d"):format(e.min))
	elseif e.giver and e.at then
		-- (the errand's own name, without the goal's before it)
		add("Pick up ") add({ "quest", e.name:sub(1, #g.name + 3) == g.name .. " - " and e.name:sub(#g.name + 4) or e.name }) add(" from ") at(e.giver, e.zone)
	elseif e.item and NR.itemCount(e.itemId) > 0 then add("Use ") add({ "quest", e.item }) add(" in your bags. It starts the quest")
	elseif e.item and NR.itemCountBank(e.itemId) > 0 then add("Take ") add({ "quest", e.item }) add(" out of your bank. It starts the quest")
	elseif e.item then
		add("Starts with ") add({ "quest", e.item }) add(", an item you find")
	else
		add("Pick up ") add({ "quest", e.name })
		if e.giver then add(" from ") add({ "who", e.giver }) end
	end
	return out
end

-- The same sentence without colours (chat, the page's rows).
function X.plain(parts)
	local t = {}
	for i, p in ipairs(parts) do t[i] = type(p) == "table" and p[2] or p end
	return table.concat(t)
end

-- A quest that waits for a reputation: the goal that gets you there.
local function toward(s)
	local who
	if s.st == "wait" and s.e and wants(s.e.q) then who = select(2, standing(s.e.q)) end
	for _, g in ipairs(who and goals or {}) do
		if g.faction == who and X.applies(g) then return ("Do the goal %s to get there."):format(whole(g)) end
	end
end

-- The item a goal still wants you to bring, how many you are short of (bank counted) and its name; or nil.
function X.short(s)
	if not s or s.st == "done" then return nil end
	local id, want, name
	local b = s.e and bring[s.e.q]
	if b then id, want, name = b[1], b[2], b[3]
	else
		local n = s.hand and s.hand.st == "gather" and s.hand
		if not n or not n.short then return nil end
		id, want = n.h.items[n.short], n.h.items[n.short + 1]
		name = things[id] and things[id][1]
	end
	local left = id and name and (want or 0) - NR.itemCountBank(id) or 0
	if left > 0 then return id, left, name end
end

-- What you must know to find the one you are sent to (a ghost, someone who hides), or nil.
function X.hint(s)
	if s == cache.best and s.st ~= "done" then return X.gearHint() end
	if s.need and s.st == "wait" then return ("Do the goal %s to get it."):format(whole(s.need)) end
	if s == cache.riding and s.st ~= "done" then
		return ("It costs 1,000 gold, or 900 if you are Honored with your trainer's faction. You have %d."):format(gold())
	end
	if s.step then
		local p = X.hunt()[s.step]
		local n = p.many and NR.itemCount(p.items[1]) or 0
		return p[7] .. (n > 0 and (" You have %d."):format(n) or "")
	end
	local b = s.e and s.st ~= "done" and bring[s.e.q]
	local got = b and NR.itemCount(b[1])
	if b and got < b[2] then
		local bank = NR.itemCountBank(b[1]) - got
		if bank == 0 and s.st == "log" and #X.left(s.e.q) > 0 then return nil end      -- (the quest's own count says it)
		local to = toward(s)
		return (to and to .. " Then bring %d %s. You have %d%s." or "Bring %d %s. You have %d%s."):format(b[2], b[3], got, bank > 0 and (", and %d in your bank"):format(bank) or "")
	end
	local n = s.hand and s.hand.st == "gather" and s.hand
	if n and n.banked then return nil end
	if n then      -- how you come by what is missing
		local t = things[n.h.items[n.short]]
		return type(hints[n.q]) == "table" and hints[n.q].gather or not n.h.how and not n.h.slot and t and t[3] and ("From %s in %s."):format(t[3], t[4]) or nil
	end
	if s.st == "wait" then return toward(s) end
	local hint = s.e and hints[s.e.q]
	if hint and s.e.item and s.st == "go" and NR.itemCountBank(s.e.itemId) > 0 then return nil end      -- (you have what it says how to find)
	if type(hint) == "table" then return hint[s.st] end      -- true on one part of the way only
	return hint and (s.st == "go" or s.st == "ready") and hint or nil
end

-- What a quest in your log asks, part by part, as the game counts it: { name, words, kind, count, done }.
-- The words carry what to do with it: a name alone says neither "kill" nor "collect".
local left = {}      -- reused
function X.left(q)
	for k = #left, 1, -1 do left[k] = nil end
	local QL = NR.questLog
	for _, o in ipairs(q and QL.GetQuestObjectives and QL.GetQuestObjectives(q) or {}) do
		local act, name = NR.window.verb(o.text, o.type)
		if act == "Kill" and not (o.text or ""):find(" slain") and not (o.text or ""):find(" killed") then act = nil end      -- (the game files "Ysida freed" under kills too)
		if name ~= "" then
			local need = o.numRequired or 0
			left[#left + 1] = { name = name, act = act, kind = act == "Kill" and "who" or act and "item" or nil,
				done = o.finished and true or false, count = need > 0 and ("%d/%d"):format(o.numFulfilled or 0, need) or nil }
		end
	end
	return left
end

-- And in words, whole, for the page: the game's own, read while the quest is in your log, else the quest data's.
local function told(q, load)
	local QL, words, _ = C_QuestLog, nil, nil
	local i = S.has(q) and QL.GetLogIndexForQuestID and QL.GetLogIndexForQuestID(q)
	if i and GetQuestLogQuestText then _, words = GetQuestLogQuestText(i) end
	if not words or words == "" then
		if not (load or NakisRoadQuestDB) then return nil end      -- (the card never loads the data for it)
		local x = NR.qdb.get(q)
		words = x and x.text
		if words and S.has(q) then words = words:gsub("\n?0/%d+ [^\n]+", "") end      -- (what it counts stands under it)
	end
	words = words and NR.dungeon.task({ task = words })
	words = words and words:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
	return words ~= "" and words or nil
end
function X.ask(q) return told(q, true) end

-- For the card short, and only where it says more than the lines beneath it: whom to go back to is told once the
-- quest is finished, and of the rest whole sentences only, as many as fit.
local ROOM = 100
local function brief(t, e, counted)
	local out, to = "", e.to and #e.to > 2 and e.to or nil
	for s in (t .. (t:find("[%.!%?][\"']?$") and " " or ". ")):gmatch("(.-[%.!%?]+[\"']?)%s+") do
		if out == "" or not (s:find("^Return ") or s:find("^Then return ") or s:find("^Report back ") or to and s:find(to, 1, true)) then
			s = s:gsub(",? and then return .*$", "."):gsub(",? then return .*$", "."):gsub(",? and return .*$", ".")
			s = s:gsub("^.- wants you to (%l)", string.upper)
			local a = counted and to and (s:find(" to " .. to, 1, true) or s:find(" to the " .. to, 1, true) or s:find(" for " .. to, 1, true)
				or s:find(" to " .. to:gsub(" .+ ", " "), 1, true))      -- (some texts leave the middle name out)
			if a then
				s = s:sub(1, a - 1):gsub(",? and bring %l+$", "") .. "."
				s = s:gsub("^Acquire (.-) and (%d+ gold) and bring %l+ along with .- set of ", "Bring %1, %2 and your ")      -- (the armor chain, in every class's words)
			end
			if out ~= "" and #out + #s >= ROOM then break end
			out = out == "" and s or out .. " " .. s
		end
	end
	return out ~= "" and out or t
end
local SMALL, KILLS, GETS = {}, {}, {}
for w in ("battle enemy faction hold holding pair same time sample a an the and or of from in at on by to with for your you his her its him them it all total each piece set return go travel venture must need he she they that this who is are be back along then also receive one two three four five six seven eight nine ten"):gmatch("%l+") do SMALL[w] = true end
for w in ("slay kill slaughter destroy defeat"):gmatch("%l+") do KILLS[w] = true end
for w in ("collect gather bring acquire obtain retrieve recover get take give find"):gmatch("%l+") do GETS[w] = true end
local function adds(t, e, list, said)
	local known, kills, gets = {}, false, false
	local function know(x) for w in (x or ""):lower():gmatch("%l+") do known[w:gsub("s$", "")] = true end end
	for _, o in ipairs(list) do know(o.name) kills, gets = kills or o.act == "Kill", gets or o.act == "Collect" end
	know(e.to) know(e.giver) know(e.zone) know(e.toZone)
	for _, p in ipairs(said or {}) do if type(p) == "table" then know(p[2]) end end
	for w in t:lower():gmatch("%l+") do
		local one = w:gsub("s$", "")
		if #w > 1 and not (SMALL[w] or SMALL[one] or known[one] or KILLS[w] and kills or GETS[w] and gets) then return true end
	end
	return false
end

-- What the card says of it, beneath the line it has said already: a sentence or none, and the parts.
function X.todo(s, said)
	local e = s.e
	local list, words = X.left(e.q), asks[e.q]
	if type(words) == "table" then      -- (who holds which: only of what your bags do not have yet)
		local open = {}
		for k = 1, #words, 2 do if NR.itemCount(words[k]) == 0 then open[#open + 1] = words[k + 1] end end
		words = open[1] and table.concat(open, " ") or nil
	elseif not words then
		words = told(e.q)
		words = words and brief(words, e, #list > 0)
	end
	if words and #list > 0 and not adds(words, e, list, said) then words = nil end
	if words and #list == 1 and not list[1].done and list[1].name == e.name then list[1] = nil end      -- (it only repeats the quest's name)
	return words, list
end

function X.anyListed()
	for _, g in ipairs(goals) do if X.listed(g) and X.applies(g) then return true end end
	return false
end

local function dayCard(card, parts)
	card.day, card.key, card.goal, card.status = true, "day", nil, nil
	card.hint, card.early, card.drop, card.earn, card.quest, card.focus = nil, nil, nil, false, false, nil
	card.count, card.note, card.glyph, card.canLead, card.leading, card.allDone, card.empty = "", nil, "go", false, false, false, false
	card.title = "What you could do today"
	for k = #parts, 1, -1 do parts[k] = nil end
	parts[1] = "Click one to start"
	card.say = parts
	return card
end
local card, parts = {}, {}
local GLYPH = { go = "pick", log = "take", ready = "hand" }
-- What the card shows now: { key, title, count, say = {pieces}, note, glyph, at = a spot the arrow can take you to,
-- leading =, allDone = }
function X.card()
	if X.dayNow() then return dayCard(card, parts) end
	local g, s = X.next()
	card.day = false
	card.key, card.goal, card.status = g and g.key or nil, g, s
	card.hint, card.early, card.drop, card.earn, card.quest = nil, nil, nil, false, false
	card.count, card.note, card.glyph, card.canLead, card.leading, card.allDone, card.empty = "", nil, "done", false, false, false, false
	if not g then
		card.allDone, card.empty = true, not X.anyListed()
		if card.empty then card.glyph = "go" end
		card.title = card.empty and "What's next?" or "You're set for now"
		for k = #parts, 1, -1 do parts[k] = nil end
		parts[1] = card.empty and "Mounts, raids, reputations: tick what sounds fun." or X.setAside() > 0 and "You skipped the rest. Bring one back any time." or "Everything on your list is done."
		card.say = parts
		return card
	end
	card.title = whole(g)
	card.say = X.say(g, s, parts)
	if g.kind == "honor" then card.count = ""
	elseif g.kind == "rep" then card.count = (s.have or 0) >= s.total / 100 and ("%d%%"):format(math.floor(100 * math.max(0, s.have or 0) / s.total)) or ""
	elseif s.total and s.total > 1 and (s.st ~= "rep" or g.kind == "set") then card.count = ("%d/%d"):format(s.have, s.total) end
	card.note = g.about
	card.hint, card.early = X.hint(s), X.early(s)
	if g.kind == "gear" and s.st ~= "done" then card.hint = X.gearHint(not X.gearBest()) end
	if card.early then card.hint = card.hint .. "\n" .. card.early end
	card.glyph = g.kind == "ride" and "go" or s.hand and s.hand.st == "gather" and "take" or GLYPH[s.st] or "go"
	card.quest = s.st == "log" and s.e ~= nil      -- in your log and not done: the card says what to do
	local door = X.doorOf(g, s) ~= nil
	card.canLead = X.canLead(s) or door
	card.drop = X.dropOf(s.hand)
	card.earn = not door and (g.kind == "gear" and "gear" or (g.kind == "coins" and not s.e or g.kind == "own") and "dungeons")      -- (the page its button opens)
	card.focus = g.kind == "own" and g.focus or nil
	card.leading = X.leading(s, g)
	return card
end

-- What is still open on your list, for the card's lower rows: what you can hand in now, then the reputations you
-- ticked, then what comes round today and this week, the longer goals, what your gear moved further down, and last what
-- waits for something. The goal the card is on is not said twice.
local rows = {}
local function rowWords(g, s)
	if g.kind == "coins" then
		local t, purse = X.today(), X.purse()
		return t and ("+%d today"):format(t.n) or purse and ("%d so far"):format(purse) or "today"
	end
	if g.kind == "cool" then return s.st == "done" and "waiting" or "ready" end
	if s.st == "done" then return "done" end
	if g.kind == "gear" or g.kind == "mounts" or g.kind == "legacy" then return s.have and ("%d of %d"):format(s.have, s.total) or "" end
	if g.kind == "own" then return "to do" end
	if g.kind == "honor" then
		local n = X.honor()
		return n and X.num(n) .. " Honor" or ""
	end
	if g.kind == "set" then return s.st == "ready" and s.hand.h.slot .. " ready" or ("%d of %d"):format(s.have, s.total) end
	if saving(g) and s.st == "go" then return ("%d of %d gold"):format(gold(), RIDE_CHEAP) end
	if g.kind == "lock" then return s.st == "wait" and "needs amulet" or "this week" end
	if g.kind == "rep" then
		if s.st == "ready" then return "hand in" end
		local n = s.hand
		if n and n.st == "gather" and n.have > 0 then return ("%d of %d"):format(n.have, n.need) end
		return ("%d%%"):format(math.floor(100 * math.max(0, s.have or 0) / s.total))
	end
	if s.st == "wait" then return g.day and "Sunday" or g.kind == "epic" and "needs riding" or standing(s.e.q) and "needs " .. standing(s.e.q) or "later" end
	if s.st == "ready" then return "hand in" end
	if s.total and s.total > 1 and (s.have or 0) > 0 then return ("%d of %d"):format(s.have, s.total) end
	return s.st == "log" and "in log" or g.kind == "ride" and "learn it" or "pick up"
end
X.rowWords = rowWords
local function byPlace(a, b) return a.at < b.at end
function X.rows()
	local mine = X.next()
	local n = 0
	for k, g in ipairs(goals) do
		if g ~= mine and X.listed(g) and X.applies(g) then
			local s = X.status(g)
			if s.st ~= "done" then
				local by = lean(g)
				local at = s.st == "ready" and 1 or s.st == "wait" and 7 or saving(g) and 6 or by < 0 and 5 or HANDS[g.kind] and 2 or (g.week or g.kind == "gear") and 3 or 4
				n = n + 1
				local row = rows[n]
				if not row then row = {} rows[n] = row end
				row.at = at * 1000 - by * 200 + k
				row.goal, row.name, row.right, row.ready = g, g.name, rowWords(g, s), s.st == "ready"
			end
		end
	end
	for k = #rows, n + 1, -1 do rows[k] = nil end
	table.sort(rows, byPlace)
	return rows
end

-- ---------------------------------------------------------------- what the maps, the arrow and the windows ask
local function holds(v, q)
	if type(v) ~= "table" then return v == q end
	for _, x in pairs(v) do if holds(x, q) then return true end end
	return false
end
-- A quest that a goal on your list is made of: the only ones taken for you at 60. (What takes your things is yours to press.)
function X.wants(q)
	if q == nil or only[q] == true then return false end
	if only[q] then
		local g = byKey[only[q]]
		return g ~= nil and X.listed(g)
	end
	local _, race, side = you()
	local r = rideEntry(race)
	if r and r.q == q then return true end
	for _, g in ipairs(goals) do
		if X.listed(g) and X.applies(g) and (holds(g.steps, q) or holds(g[side], q) or holds(g.ids, q) or holds(g.byRace, q) or g.kind == "coins" and q == coins.first) then return true end
	end
	return false
end

-- A small fingerprint of what the card would show, so a bag or quest event redraws only on a change.
local function sig()
	local c = X.card()
	local d, t = X.count()
	local w = ""
	if c.quest then
		local words, list = X.todo(c.status, c.say)
		w = words or ""
		for _, o in ipairs(list) do w = w .. o.name .. (o.count or "") .. tostring(o.done) end
	end
	if c.goal then for _, o in ipairs(X.pickRows(c.goal, c.status) or {}) do w = w .. o.name .. (o.count or "") .. (o.under or "") .. tostring(o.done) end end
	for _, it in ipairs(X.day()) do w = w .. it.name .. X.plain(it.lines[1]) .. it.right .. (it.items and #it.items or "") end
	w = w .. table.concat((X.weekDone()))
	for _, row in ipairs(X.rows()) do w = w .. row.name .. row.right end
	return (c.key or "-") .. "|" .. X.plain(c.say) .. "|" .. (c.hint or "") .. "|" .. c.count .. "|" .. tostring(c.leading) .. tostring(c.canLead) .. "|" .. d .. "/" .. t .. w
end

-- The arrow is on its way to a hand-in you can repeat, or to Pix, and there is nothing left to bring there.
local settling = false      -- just handed one in: the bags are still being counted
local function idle()
	local e = S.queue[1]
	if not (e and e.again) or settling then return false end
	local of = e.q == -1 and "coins" or e.q == -2 and "honorgear" or e.q == -3 and "demand" or e.q < -10 and "dawn"
	if of then      -- (by its number: after a /reload it is another copy)
		local now = byKey[of] and X.status(byKey[of]).e
		return not now or now.q ~= e.q
	end
	local class, _, side = you()
	for _, g in ipairs(goals) do
		if g.kind == "set" and X.applies(g) then
			local s = X.status(g)
			if s.st == "ready" and s.e == e then return false end
		elseif g.kind == "rep" and X.applies(g) and X.status(g).st ~= "done" then
			for _, h in ipairs(g.hand or {}) do
				local n = has(h.q, e.q) and handNow(h, side, class, G.repWith(g.faction) or 0)
				if n and (n.st == "ready" or n.st == "take") then return false end      -- (or work to pick up, with nothing to bring)
			end
		end
	end
	return true
end

local last
function X.changed(force)
	if not NR.atSixty then return end
	if along and onward() then force = true end
	if doorOver() then force = true end
	if idle() then
		force = true
		if along then S.go(nil, true) else S.back() end
	end
	local now = sig()
	if not force and now == last then return end
	last = now
	if NR.window and NR.window.draw then NR.window.draw() end
	if NR.book and NR.book.redraw then NR.book.redraw() end
	if NR.buttons and NR.buttons.apply then NR.buttons.apply() end      -- (the quest item button goes by the card's goal)
end

NR.onBatch("quests", function() X.changed() end)
NR.onBatch("bags", function() X.changed() end)
-- (NR.on, not NR.noisy: a noisy event carries one batch key for everyone, and UPDATE_FACTION's is Guide's)
local soon = false
local function later()
	if soon then return end
	soon = true
	C_Timer.After(0.5, function() soon = false X.changed() end)
end
NR.on("ENCOUNTER_END", function(_, _, _, _, success)
	local map = success == 1 and GetInstanceInfo and select(8, GetInstanceInfo())
	for _, g in ipairs(goals) do
		if map and g.kind == "lock" and g.map == map then
			noteWeek(map)
			if RequestRaidInfo then RequestRaidInfo() end
			later()
		end
	end
end)
-- a coin came in: counted for the day, under the dungeon you are in
NR.on("CURRENCY_DISPLAY_UPDATE", function(id, _, change)
	if id == honor.id then return later() end
	if id ~= coins.id then return end
	if change and change > 0 then
		local t = X.today()
		if not t then
			if NR.sixtyLearn then NR.sixtyLearn.dayDone(NakisRoadChar.sixtyCoins) end      -- (the day before: kept by Learn.lua)
			local _, ends = dayEnds()
			t = { ends = ends, n = 0, by = {} }
			NakisRoadChar.sixtyCoins = t
		end
		local where = GetInstanceInfo and select(8, GetInstanceInfo()) or 0
		t.n, t.by[where] = t.n + change, (t.by[where] or 0) + change
	end
	later()
end)
NR.on("QUEST_TURNED_IN", function(q)
	if only[q] == true then
		-- a hand-in you can repeat: the arrow stays only while your bags hold another one
		settling = true
		C_Timer.After(0.7, function() settling = false X.changed(true) end)
	end
	for _, g in ipairs(goals) do
		if g.kind == "weekly" and has(g.ids, q) then noteWeek(g.key) later() end
	end
end)
-- What you wear, own or are changed: your gear is looked at again as soon as it goes quiet (talents come point by point).
local due, respec = 0, false
local function lookSoon()
	if not begun or not NR.atSixty then return end      -- (not while you log in)
	due = due + 1
	local mine = due
	C_Timer.After(1, function()
		if mine ~= due then return end
		if respec then respec = false X.refit() end
		X.look()
	end)
end
NR.on("PLAYER_EQUIPMENT_CHANGED", lookSoon)
NR.onBatch("bags", function() if begun and gearInBags() ~= inBags then lookSoon() end end)
for _, e in ipairs(NR.talent and NR.talent.EVENTS or {}) do
	if e ~= "PLAYER_ENTERING_WORLD" then NR.on(e, function() respec = true lookSoon() end) end
end
-- Your gold counts only while the fast mount is still to learn.
local purse
NR.on("PLAYER_MONEY", function()
	local now = gold()
	if now == purse or knows(RIDING) then return end
	purse = now
	later()
end)
NR.on("BANKFRAME_CLOSED", function() C_Timer.After(1, function() X.look() end) end)
NR.on("UPDATE_FACTION", later)
NR.on("UPDATE_INSTANCE_INFO", later)
NR.on("SPELLS_CHANGED", later)
NR.on("PLAYER_CONTROL_GAINED", later)      -- (you landed)
NR.on("PLAYER_UNGHOST", later)
NR.on("PLAYER_ENTERING_WORLD", function()
	if RequestRaidInfo then RequestRaidInfo() end
	C_Timer.After(1, function() X.changed(true) end)
	C_Timer.After(6, function() if not begun then X.look() end end)
end)
NR.on("ZONE_CHANGED_NEW_AREA", function() C_Timer.After(0.5, function() X.changed(true) end) end)

-- for Day.lua, which takes them and lets go of the table
X.lent = { goals = goals, byKey = byKey, things = things, has = has, char = char, entry = entry, bring = bring, asks = asks, weekEnds = weekEnds, dayEnds = dayEnds, saving = saving }
X.loaded = true
