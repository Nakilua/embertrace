-- Embertrace: which step of the route you are on.
-- No frames and no timers here. The only work is one pass over the route when the
-- quest log has changed, and that pass comes through the core's batch.

local _, NR = ...
if NR.twin then return end
if not NR.loadRoutes then NR.routes = NR.routes or {} end      -- (RouteLoad.lua reads them when they are wanted)
local G = {}
NR.guide = G
-- The guide moved on: G.onChange() tells everyone who shows it, one after the other (Core.lua NR.chain). G.follow(fn) is told
-- after those before it, G.follow(fn, true) before all of them. G.onCounts(): only a count moved (a kill, a pick-up), so the
-- card's words, the target list and an open page are all that change (G.count(fn)).
G.onChange, G.follow = NR.chain("guide change")
G.onCounts, G.count = NR.chain("count")

local QL = NR.questLog
local box = NR.box      -- (nil where only some of our files are read: the tests)
local turnedIn = {}   -- [questId] = true; a handed-in quest never comes back, so remember it
local answers, answersAt = {}, nil       -- [step] = G.todo's answer within one look (below, at G.todo)
local proven = {}     -- [questId] = true; a later quest of its chain is done or held, so this one was done long ago (provenByLater)

local function handedIn(q)
	if turnedIn[q] then return true end
	if QL.IsQuestFlaggedCompleted and QL.IsQuestFlaggedCompleted(q) then
		turnedIn[q] = true
		return true
	end
	return proven[q] or false
end

G.handedIn = handedIn

local function inLog(q)
	if QL.IsOnQuest then return QL.IsOnQuest(q) end
	if QL.GetLogIndexForQuestID then return QL.GetLogIndexForQuestID(q) ~= nil end
	return GetQuestLogIndexByID and (GetQuestLogIndexByID(q) or 0) > 0 or false
end

G.inLog = inLog

local function objectivesDone(q)
	if QL.IsComplete then return QL.IsComplete(q) end
	return IsQuestComplete and IsQuestComplete(q) or false
end

-- The accept step of each quest carries what we know about it (giver, level, rep,
-- what follows it). Other steps of the same quest look it up here.
local facts = setmetatable({}, { __mode = "k" })
local function factsFor(route)
	local f = facts[route]
	if f then return f end
	f = { at = {} }
	for i, s in ipairs(route.steps) do
		if s.k == "accept" and s.q then f[s.q] = s f.at[s.q] = i end
	end
	facts[route] = f
	return f
end

local setAside   -- defined below, once `about` exists
local preDone    -- defined below, by the givers

-- You skipped this quest's pickup by hand, and it isn't in your log or done.
local function questSkipped(q)
	local route = G.route
	if not (route and q) then return false end
	local i = factsFor(route).at[q]
	return i and NakisRoadChar.skipped[i] and not inLog(q) and not handedIn(q) or false
end
G.questSkipped = questSkipped

local function titleOf(step)
	-- the last " from " or " to " is the one that names the person: "Deliver to MacKinley to ..."
	local t = step and step.text or ""
	local rest = t:match("^Accept (.+)$")
	if rest then return rest:match("^(.+) from ") or rest end
	rest = t:match("^Turn in (.+)$")
	if rest then return rest:match("^(.+) to ") or rest end
	return t
end
G.titleOf = titleOf

-- What skipping a quest's pickup costs: every later quest on this route that needs it,
-- directly or through a chain. Returns a list of accept steps.
function G.dependants(q)
	local route, out, seen = G.route, {}, { [q] = true }
	if not route then return out end
	local me = G.about and G.about(q)
	if me and me.bc then return out end          -- a lead-in: what follows is offered without it
	local grew = true
	while grew do
		grew = false
		for _, s in ipairs(route.steps) do
			if s.k == "accept" and s.q and s.pre and not seen[s.q] then
				-- one of several ways in (preAny) is only lost when every way is
				local hit, lost = false, true
				for _, p in ipairs(s.pre) do
					if seen[p] then hit = true else lost = false end
				end
				if hit and (lost or not s.preAny) then
					seen[s.q] = true
					out[#out + 1] = s
					grew = true
				end
			end
		end
	end
	return out
end
-- What a skipped quest `s` takes along, each name once: a chain often keeps one name from part to part ("its later parts").
function G.namesOf(lost, s)
	local seen, names, own = { [G.titleOf(s)] = 0 }, {}, 0
	for _, a in ipairs(lost) do
		local t = G.titleOf(a)
		if seen[t] == 0 then own = own + 1 elseif not seen[t] then seen[t] = 1 names[#names + 1] = t end
	end
	return names, own > 0 and (own == 1 and "its next part" or "its later parts") or nil
end

-- The one-line "why" the card shows when the guide does something on its own.
-- It goes when the step changes, or after G.NOTE_LIFE seconds, whichever comes first: on a
-- long step it used to sit there for good.
G.NOTE_LIFE = 25
function G.note(text)
	text = text and NR.stop(text)      -- (a quest called "How Big a Threat?" ends the line by itself)
	G.why, G.whyAt = text, (G.whyAt or 0) + 1   -- whyAt counts notes, so the card can tell a new one
	local mine = G.whyAt
	if C_Timer and C_Timer.After then
		C_Timer.After(G.NOTE_LIFE, function()
			if G.whyAt == mine and G.why then
				G.why = nil
				if NR.window and NR.window.draw then NR.window.draw() end
			end
		end)
	end
end
local function about(q)
	return G.route and q and factsFor(G.route)[q] or nil
end
G.about = about      -- a quest's pickup step on this route, where everything known about it sits

-- A later quest in the chain is done or in your log: then this one was done long ago,
-- even if the game's own flag for it is missing.
-- ... unless it sits in your log this minute: then it is still yours to hand in. (Walked by
-- route/roadwalk.py: Your Place in the World, held and finished, with Cutting Teeth taken beside
-- it, lost its hand-in and stayed in the log for good.) Taking it later un-proves it too.
local function provenByLater(q)
	local a = about(q)
	if not (a and a.after) then return false end
	for _, later in ipairs(a.after) do
		if handedIn(later) or inLog(later) then
			if inLog(q) then return false end
			proven[q] = true
			for k in pairs(answers) do answers[k] = nil end      -- (a quest before this one may count as done now too)
			return true
		end
	end
	return false
end

-- Some givers only talk to you once what they want is in your bags.
-- The quest is never in your log: you walk up with the
-- item and it is taken on the spot. So its pickup is no step at all: you get the item, then you hand it in.
-- The route knows these (`hand` = { item, how many } on the pickup, questdb/hints/in-hand.json); one nobody
-- knew of is learned the moment its giver asks for something you lack (NakisRoadChar.wants).
local function handOf(q)
	local a = q and about(q)
	local c = NakisRoadChar
	return a and (a.hand or c and c.wants and c.wants[q]) or nil
end
G.handOf = handOf
local function holds(h)          -- item, how many, item, how many...
	for i = 1, #h, 2 do if (NR.itemCount(h[i]) or 0) < h[i + 1] then return false end end
	return true
end
function G.inHand(q)
	local h = handOf(q)
	return h and holds(h) or false
end

-- Has the game already seen this step happen?
-- A quest with several places to work has one step per place ("The Warsong Reports: Warsong Outrider
-- Update"). A step of that kind is done when the objectives it names are finished in your log, not only
-- when the whole quest is: the card moves to the next place as soon as this one is done.
-- Names must match
-- exactly; if any doubt, nil, and the step waits for the whole quest as before.
-- (asked for every goal at every look: each wording is worked out once, and the lot let go when it has grown)
local plain, plains = {}, 0
local function objName(words)
	local t = plain[words or ""]
	if t then return t end
	t = (words or ""):gsub("^%s+", ""):gsub("^%d+/%d+%s*", ""):gsub("%s*:?%s*%d+/%d+%s*$", ""):gsub("%s+slain$", ""):gsub("%s+$", ""):lower()
	if plains >= 300 then plain, plains = {}, 0 end
	plain[words or ""], plains = t, plains + 1
	return t
end
-- A step's words in their two halves: "Quest: this, that". Either half may hold a colon of its own ("WANTED: Baron Longshore:
-- ...", "From the Ashes: Attack Plan: Thelsamar"), so with two colons or more the quest's own name says where it ends: the
-- route's pickup or hand-in has it, else the game. -> the quest, the rest (nil, nil: no colon)
local cut = {}      -- [words] = the length of the quest's name, once known
function G.halves(step)
	local t = step.text or ""
	local quest, rest = t:match("^(.-): (.+)$")
	if not rest or not rest:find(": ", 1, true) then return quest, rest end
	local n = cut[t]
	if not n then
		local told = QL.GetTitleForQuestID and step.q and QL.GetTitleForQuestID(step.q)
		if told and t:sub(1, #told + 2) == told .. ": " then n = #told end
		for _, st in ipairs(not n and step.q and G.route and G.route.steps or {}) do
			if st.q == step.q and st.text and (st.k == "accept" or st.k == "turnin") then
				local a, b = st.text:match("^Accept (.+) from ") or st.text:match("^Accept (.+)$"), st.text:match("^Turn in (.+) to ") or st.text:match("^Turn in (.+)$")
				local name = st.k == "accept" and a or b
				if name and t:sub(1, #name + 2) == name .. ": " then n = #name break end
			end
		end
		cut[t] = n
	end
	if n then return t:sub(1, n), t:sub(n + 3) end
	return t:match("^(.+): (.+)$")      -- not known: "WANTED: Somebody: his head" is the usual one
end
-- The names in a step's words, or the game's own words for its part where ours are others (route/parts.py).
local function labelsOf(step)
	if step.obj then return step.obj end
	return (select(2, G.halves(step)))
end
-- Which of the quest's objectives a step names: -> { [objective] = true }, and how many of its names fit none.
-- The game may say more than the name ("Hillsbrad Proclamation destroyed"): a name that opens just one objective is that one.
local function named(step, objs)
	local labels, out, lost = labelsOf(step), {}, 0
	if not labels then return out, 0 end
	for name in labels:gmatch("[^,]+") do
		local want, hit = objName(name), false
		for i, o in ipairs(objs) do if objName(o.en or o.text) == want then out[i], hit = true, true end end
		if not hit then
			local one
			for i, o in ipairs(objs) do
				if objName(o.en or o.text):sub(1, #want + 1) == want .. " " then if one == nil then one = i else one = false end end
			end
			if one then out[one] = true else lost = lost + 1 end
		end
	end
	return out, lost
end
local function objDone(o) return o.finished or (o.numRequired and (o.numFulfilled or 0) >= o.numRequired) or false end
-- Is objective i still open, and this step's to do? (Rounds.lua: no walking about after a foe that is dead, or another step's.)
function G.opens(step, i)
	local objs = step and step.q and QL.GetQuestObjectives and QL.GetQuestObjectives(step.q)
	local o = objs and objs[i]
	if not o or objDone(o) then return false end
	local mine = named(step, objs)
	return next(mine) == nil or mine[i] == true
end
-- A quest whose places have no names of their own:
-- three spots to set a vial
-- at, three objectives ("Western vial placed", "Northern ...", "Southern ..."), and steps that only
-- say "Credit". Which spot is which objective, G.partOf(step) -> the objective's number or nil:
--   1. learned: an objective that finishes while you stand at a spot is that spot's (kept per character);
--   2. read from the words: "Northern" is the spot furthest north of them, and so on.
-- With neither, nil, and the step waits for the whole quest as before. Worked out when a step is
-- weighed (a quest log change), for one quest's handful of steps; never per frame.
local unpack = unpack or table.unpack
local COMPASS = { north = { 0, -1 }, south = { 0, 1 }, west = { -1, 0 }, east = { 1, 0 } }
local function spotKey(step) local p = step.pos return p and ("%d:%.1f:%.1f"):format(p[1], p[2], p[3] or 0) end
-- The places of this route worded alike, found once per route: alike[quest][words] = those steps, two or more; and
-- spotQuests[quest] = one of them. (Every step weighed asks: looking through the whole route each time was a third of a redraw.)
local spotRoute, alike, spotQuests = false, {}, {}
local function spotted()
	if spotRoute == G.route then return spotQuests end
	spotRoute, alike, spotQuests = G.route, {}, {}
	local first = {}
	for _, st in ipairs(G.route and G.route.steps or {}) do
		if st.k == "do" and st.q and st.pos and st.text then
			local k = st.q .. st.text
			local a = first[k]
			if a then
				spotQuests[st.q] = a
				local byText = alike[st.q] or {}
				alike[st.q] = byText
				local list = byText[st.text] or { a }
				byText[st.text] = list
				list[#list + 1] = st
			else
				first[k] = st
			end
		end
	end
	return spotQuests
end
-- the steps of this quest that are places without a name: same quest, same words as `step` (nil: it is the only one)
local function sameSpots(step)
	spotted()
	local byText = alike[step.q]
	return byText and byText[step.text]
end
local function nameless(step, objs)      -- true when the step's words name none of the quest's objectives
	return labelsOf(step) ~= nil and next((named(step, objs))) == nil
end
function G.partOf(step)
	local q = step and step.q
	local c = NakisRoadChar
	local known = q and c and c.partAt and c.partAt[q]
	local all = q and step.pos and sameSpots(step)
	if not all and not known then return nil end      -- the usual step: nothing learned, no twin
	local objs = q and step.pos and QL.GetQuestObjectives and QL.GetQuestObjectives(q)
	if not objs or #objs < 2 or not nameless(step, objs) then return nil end
	local key = spotKey(step)
	if known and known[key] and objs[known[key]] then return known[key] end
	local T = NR.travel
	if not (T and T.world) or not all or #all > #objs then return nil end
	-- what play has already tied is left out: the rest is paired from the words
	local usedObj, spots = {}, {}
	for k, n in pairs(known or {}) do usedObj[n] = true end
	for _, st in ipairs(all) do if not (known and known[spotKey(st)]) then spots[#spots + 1] = st end end
	if #spots == 0 then return nil end
	-- from the words: every objective that names a side of the compass takes the spot furthest that way.
	-- North and east are the map sheet's own up and right.
	local m = step.pos[1]
	local _, ox, oy = T.world(m, 50, 50)
	local _, ex, ey = T.world(m, 100, 50)
	local _, sx, sy = T.world(m, 50, 100)
	if not (ox and ex and sx) then return nil end
	-- every spot left gets one compass objective left: the pairing that fits best as a whole (a spot that
	-- is both the furthest west and, by a hair, the furthest north is the Western one)
	local dirs, idx = {}, {}
	for i, o in ipairs(objs) do
		if not usedObj[i] then
			local low = (o.en or o.text or ""):lower()
			local dir
			for word, d in pairs(COMPASS) do if low:find(word, 1, true) then if dir == nil then dir = d else dir = false end end end
			if dir then dirs[#dirs + 1], idx[#idx + 1] = dir, i end
		end
	end
	if #dirs ~= #spots or #spots > 5 then return nil end
	local score = {}
	for a, st in ipairs(spots) do
		local cc, wx, wy = T.world(st.pos[1], st.pos[2], st.pos[3])
		if not cc then return nil end
		score[a] = {}
		for b, dir in ipairs(dirs) do
			score[a][b] = ((wx - ox) * (ex - ox) + (wy - oy) * (ey - oy)) * dir[1] + ((wx - ox) * (sx - ox) + (wy - oy) * (sy - oy)) * dir[2]
		end
	end
	local used, pick, bestSum, bestPick = {}, {}, nil, nil
	local function try(a, sum)
		if a > #spots then
			if not bestSum or sum > bestSum then bestSum, bestPick = sum, { unpack(pick) } end
			return
		end
		for b = 1, #dirs do
			if not used[b] then used[b], pick[a] = true, b try(a + 1, sum + score[a][b]) used[b] = nil end
		end
	end
	try(1, 0)
	for a, st in ipairs(spots) do if st == step then return idx[bestPick[a]] end end
	return nil
end
-- An objective just finished: the nameless spot you stand at is its place. Asked on a quest log
-- change, for every quest on this road whose places are worded alike and that is in your log.
G.PART_NEAR = 120      -- yards: "at" a spot
local partSeen = {}    -- [quest] = { [objective] = finished when last looked }
function G.learnPart()
	local learned
	local T = NR.travel
	local c0 = NakisRoadChar
	for q, step in pairs(spotted()) do
		local objs = inLog(q) and QL.GetQuestObjectives and QL.GetQuestObjectives(q)
		if objs and #objs >= 2 and nameless(step, objs) then
			local seen = partSeen[q]
			local fresh
			if seen then
				for i, o in ipairs(objs) do
					local fin = o.finished or (o.numRequired and (o.numFulfilled or 0) >= o.numRequired) or false
					if fin and seen[i] == false then if fresh == nil then fresh = i else fresh = false end end      -- two at once: no telling which
				end
			else
				seen = {} partSeen[q] = seen
			end
			for i, o in ipairs(objs) do seen[i] = (o.finished or (o.numRequired and (o.numFulfilled or 0) >= o.numRequired)) and true or false end
			local map, mx, my
			if fresh then for _, n in pairs(c0 and c0.partAt and c0.partAt[q] or {}) do if n == fresh then fresh = nil end end end
			if fresh and T and T.where and T.world then map, mx, my = T.where() end
			local pc, px, py
			if map then pc, px, py = T.world(map, mx, my) end
			if pc then
				local c = NakisRoadChar
				local known = c.partAt and c.partAt[q] or {}
				local best, d
				for _, st in ipairs(sameSpots(step) or {}) do
					local sc, wx, wy = T.world(st.pos[1], st.pos[2], st.pos[3])
					if sc == pc and not known[spotKey(st)] then
						local yd = math.sqrt((wx - px) ^ 2 + (wy - py) ^ 2)
						if yd <= G.PART_NEAR and (not d or yd < d) then best, d = st, yd end
					end
				end
				if best then
					c.partAt = c.partAt or {}
					c.partAt[q] = known
					known[spotKey(best)] = fresh
					learned = true
				end
			end
		end
	end
	return learned
end
NR.onBatch("quests", function() if G.learnPart() then G.refresh() end end)
NR.on("QUEST_TURNED_IN", function(q) local c = NakisRoadChar if q and c and c.partAt then c.partAt[q] = nil end partSeen[q or 0] = nil end)

function G.partsDone(step)
	local q = step and step.q
	local objs = q and QL.GetQuestObjectives and QL.GetQuestObjectives(q)
	if not objs or #objs < 2 then return false end
	local own = G.partOf(step)
	if own then
		local o = objs[own]
		return o.finished or (o.numRequired and (o.numFulfilled or 0) >= o.numRequired) or false
	end
	-- every name must fit an objective, and every one of those be done: a name that fits none may be the very thing still open
	local mine, lost = named(step, objs)
	if lost > 0 or next(mine) == nil then return false end
	for i in pairs(mine) do if not objDone(objs[i]) then return false end end
	return true
end

function G.stepDone(step)
	local q = step.q
	if not q then                             -- a note: only you can tick it,
		-- except "nothing is open until level N", which is done once you are N
		return step.gap and (UnitLevel and UnitLevel("player") or 1) >= step.gap - G.EARLY or false
	end
	if handedIn(q) or provenByLater(q) then return true end
	if step.k == "accept" then return inLog(q) end
	if step.k == "do" then
		if inLog(q) then return objectivesDone(q) or G.partsDone(step) or false end
		return G.inHand(q)
	end
	return false
end

-- Reputation with a faction, in points from the start of Neutral (negative below it).
-- nil when the client won't say.
local function repWith(faction)
	local R = C_Reputation
	if R and R.GetFactionDataByID then
		local d = R.GetFactionDataByID(faction)
		if d and d.currentStanding then return d.currentStanding end
	end
	if GetFactionInfoByID then
		local name, _, _, _, _, value = GetFactionInfoByID(faction)
		if name then return value end
	end
end
G.repWith = repWith

local STANDING = { [-42000] = "Hated", [-6000] = "Hostile", [-3000] = "Unfriendly", [0] = "Neutral",
	[3000] = "Friendly", [9000] = "Honored", [21000] = "Revered", [42000] = "Exalted" }

-- A quest's real level. The data knows it for most quests, the game tells us for the rest:
-- what a giver offers, what is in your log, and (where the client answers) a direct ask.
-- Learned levels are kept on the account, so each is learned once.
G.REACH = 4           -- quests this many levels above you are held back until you catch up
G.REACH_EXPLORE = 10  -- a quest that only asks you to find a place waits for this big a gap
G.EARLY = 1           -- ... unless the road itself plans the pickup within this many levels of you
                      --
local askedLevel = {}
local function learnLevel(q, lvl)
	if not (q and lvl and lvl > 0) then return false end
	NakisRoadSettings = NakisRoadSettings or {}
	local t = NakisRoadSettings.qlevel or {}
	NakisRoadSettings.qlevel = t
	if t[q] == lvl then return false end
	t[q] = lvl
	return true
end
G.learnLevel = learnLevel

function G.qlevel(q)
	local t = NakisRoadSettings and NakisRoadSettings.qlevel
	if t and t[q] then return t[q] end
	local a = about(q)
	if a and a.ql then return a.ql end
	if not askedLevel[q] and QL.GetQuestDifficultyLevel then
		askedLevel[q] = true
		local ok, lvl = pcall(QL.GetQuestDifficultyLevel, q)
		if ok and type(lvl) == "number" and lvl > 0 then learnLevel(q, lvl) return lvl end
	end
end

function G.reachFor(a)
	local reach = NR.opt("reach") or G.REACH
	return a and a.explore and math.max(reach, G.REACH_EXPLORE) or reach
end

-- Too far above you to pick up yet? (The caller knows it isn't in your log or handed in.)
local function tooHigh(q)
	local lvl = G.qlevel(q)
	local me = UnitLevel and UnitLevel("player") or 1
	local a = about(q)
	-- below the level its giver asks for: nobody offers it yet, wherever a road puts it (walked by
	-- route/roadwalk.py: a pace's order sent a level 12 to a pickup that opens at 30)
	if a and a.min and UnitLevel and a.min > me then return true end
	if not (lvl and lvl > me + G.reachFor(a)) then return false end
	return not (a and a.lv and me >= a.lv - G.EARLY)   -- one short of the level the road plans it for is close enough
end
function G.levelClosed(q) return not (handedIn(q) or inLog(q)) and tooHigh(q) end

-- Why a quest is closed to you right now, or nil if it isn't. Closed quests are passed
-- over without touching your own skips, so they come back the moment they open
-- (your rep climbs, say).
-- Answers are kept until the quest log, your rep or a giver's offer changes, so the many
-- looks per pass (route, next rows) cost one check per quest, and no new strings.
local blockCache, quietWhy, paceWhy = {}, {}, {}
local lowList, lowLevel, lowRoute        -- quests you have grown past, kept like the answers above
local livePos, liveReady = {}, {}
local liveWay = {}                       -- [quest] = true while livePos holds only the game's next waypoint
local wayThere = setmetatable({}, { __mode = "k" })   -- [step] = the game's answer that was only the way there
local mineLeft                           -- quests of yours left on this road (Just your quests), kept like these
local leadFar = {}       -- below, at G.leadFar
function G.forget()
	for k in pairs(answers) do answers[k] = nil end
	for k in pairs(blockCache) do blockCache[k] = nil end
	lowList, mineLeft = nil, nil
	for k in pairs(livePos) do livePos[k] = nil end
	for k in pairs(liveReady) do liveReady[k] = nil end
	for k in pairs(liveWay) do liveWay[k] = nil end
	for k in pairs(wayThere) do wayThere[k] = nil end
	for k in pairs(leadFar) do leadFar[k] = nil end
end

-- Where the game itself says a quest in your log goes next: its hand-in once you are done,
-- its next objective before that. Our data has no turn-in spot for many of Forever's new
-- quests, so the route guesses "back to the giver", and the game knows better. Asked once
-- per quest until something changes (G.forget), and only for quests in your log.
-- place = true: where the thing IS (a hand-in's person), from the map's quest marks; the next
-- waypoint is the way there (a door, a bend of the road), which is not the place. The
-- hand-in for Taming the Beast sat away from the person the game's own "?" stands on.
-- The second answer is true when only the next waypoint was known: that is a bend on the way, never
-- the place itself (Orgrimmar's gate was taken for a hand-in's person).
local function askClient(q, map, place)
	local function onMap()
		if QL.GetQuestsOnMap and map then
			local ok, list = pcall(QL.GetQuestsOnMap, map)
			for _, info in ipairs(ok and list or {}) do
				if info.questID == q and info.x and info.y then
					return { map, math.floor(info.x * 1000 + 0.5) / 10, math.floor(info.y * 1000 + 0.5) / 10 }
				end
			end
		end
	end
	if place then local at = onMap() if at then return at end end
	if QL.GetNextWaypoint then
		local ok, m, x, y = pcall(QL.GetNextWaypoint, q)
		if ok and m and x and y then return { m, math.floor(x * 1000 + 0.5) / 10, math.floor(y * 1000 + 0.5) / 10 }, true end
	end
	return onMap()
end

-- A hand-in for a quest you hold whose objectives aren't done. It should never be the step
-- in front of you; if it is (a step skipped by hand, or data that missed an objective),
-- the card shows what's left and points at it, and we note how it happened.
function G.unfinished(step)
	if not (step and step.k == "turnin" and step.q and inLog(step.q)) or objectivesDone(step.q) then return false end
	-- a quest with nothing to kill or collect (talk, deliver) is never "unfinished"
	local objs = QL.GetQuestObjectives and QL.GetQuestObjectives(step.q)
	return objs and #objs > 0 or false
end

-- The spot to point at for a step: the game's answer where we have no good one of our own.
-- Spots the game itself showed for steps we had to guess, kept so the next run has them:
-- NakisRoadSettings.spots[quest] = { do = { {map, x, y}, ... }, turnin = ... }. Local to this account.
-- Worked out once per quest per look, never per frame, and only for a step that was a real guess.



local function addSpot(list, v)
	for _, p in ipairs(list) do
		if p[1] == v[1] and math.abs(p[2] - v[2]) < 1 and math.abs(p[3] - v[3]) < 1 then return false end
	end
	if #list >= 6 then return false end
	list[#list + 1] = { v[1], v[2], v[3] }
	return true
end

local function learnSpot(step, v)
	local kind = objectivesDone(step.q) and "turnin" or "do"
	NakisRoadSettings = NakisRoadSettings or {}
	local book = NakisRoadSettings.spots or {}
	NakisRoadSettings.spots = book
	local mine = book[step.q] or {}
	book[step.q] = mine
	mine[kind] = mine[kind] or {}
	addSpot(mine[kind], v)










end

-- The game's waypoint moved on while the quest stood as it was: what was kept was a bend of the
-- way there, not the place, so it is forgotten again.
local function unlearnSpot(step, v)
	local function drop(book)
		local list = type(book) == "table" and type(book[step.q]) == "table" and book[step.q]
		list = list and (list.spots or list)
		list = type(list) == "table" and list[step.k == "turnin" and "turnin" or "do"]
		for i = type(list) == "table" and #list or 0, 1, -1 do
			if list[i][1] == v[1] and list[i][2] == v[2] and list[i][3] == v[3] then table.remove(list, i) end
		end
	end
	drop(NakisRoadSettings and NakisRoadSettings.spots)




end

-- A finished quest's mark can stand on the work for a moment before the game moves it to the person
-- (the arrow stayed on the boars for the whole hand-in). True when `v` lies on one of the
-- quest's own places of work and the person we know stands somewhere else.
local function onTheWork(step, v)
	local T, p = NR.travel, step.pos
	if not (G.route and p and not step.guess and T and T.world) then return false end
	local c, x, y = T.world(v[1], v[2], v[3])
	local pc, px, py = T.world(p[1], p[2], p[3])
	if not (c and pc) then return false end
	local near = G.ON_WORK * G.ON_WORK
	if c == pc and (x - px) ^ 2 + (y - py) ^ 2 <= near then return false end
	for _, s in ipairs(G.route.steps) do
		if s.q == step.q and s.k == "do" and s.pos then
			local wc, wx, wy = T.world(s.pos[1], s.pos[2], s.pos[3])
			if wc == c and (x - wx) ^ 2 + (y - wy) ^ 2 <= near then return true end
		end
	end
	return false
end

local function learnedSpot(step)
	local book = NakisRoadSettings and NakisRoadSettings.spots
	local mine = book and book[step.q]
	local list = mine and mine[step.k == "turnin" and "turnin" or "do"]
	return list and list[1] or nil
end

function G.posOf(step)
	if not step then return nil end
	local q = step.q
	if not q or step.k == "accept" or not (step.guess or not step.pos or step.k == "turnin") then return step.pos end
	-- A hand-in whose quest is not finished yet: the game's mark is still the place of the work,
	-- not the taker. A spot of ours that is no guess stays; nothing is kept for later either,
	-- so the answer is asked again once the quest is done.
	--
	local ready = step.k ~= "turnin" or objectivesDone(q)
	if not ready and step.pos and not step.guess then return step.pos end
	if liveReady[q] ~= ready then livePos[q], liveReady[q] = nil, ready end
	local v = livePos[q]
	if v == nil then
		v = false
		if inLog(q) then   -- done: its hand-in; not yet: its next objective
			local way
			v, way = askClient(q, step.pos and step.pos[1] or (C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")), true)
			v = v or false
			if v and step.k == "turnin" and not way and onTheWork(step, v) then v = false end
			if v and (step.guess or not step.pos) then learnSpot(step, v) end
			liveWay[q] = v and way or nil
		end
		livePos[q] = v
	end
	if not v and (step.guess or not step.pos) then v = learnedSpot(step) or false end
	-- The game knows only its next waypoint, and we know where they stand: the waypoint is a bend on the way there.
	if v and liveWay[q] and step.pos and step.pos[1] and not step.guess then return step.pos end
	-- A spot of ours that is no guess, and the game answering with another map: that is the
	-- game's next waypoint on the way there (a zone line, a boat, a cave mouth), not the
	-- place. The mark and the arrow keep our spot (a hand-in in the next zone used to wear
	-- its "?" on the border). The same place seen on two maps (a city and the zone around
	-- it) is within a short walk in the world, and the game's answer is kept.
	if v and step.pos and step.pos[1] and not step.guess and v[1] ~= step.pos[1] then
		local no = wayThere[step]
		if no == nil or no.v ~= v then
			local T, same = NR.travel, false
			if T and T.world then
				local c1, x1, y1 = T.world(v[1], v[2], v[3])
				local c2, x2, y2 = T.world(step.pos[1], step.pos[2], step.pos[3])
				same = x1 and x2 and c1 == c2 and (x1 - x2) ^ 2 + (y1 - y2) ^ 2 <= G.SAME_PLACE * G.SAME_PLACE or false
			end
			no = { v = v, same = same }
			wayThere[step] = no
		end
		if not no.same then return step.pos end
	end
	return v or step.pos
end
G.SAME_PLACE = 150                    -- yards: the game's spot and ours this close are one place
G.ON_WORK = 60                        -- yards: the game's mark this close to a place of work stands on it

-- The game moves its marks without a word: a finished quest's a moment after the last kill, its next
-- waypoint as you pass one. G.moved(step) asks again and is true when the step's place is another
-- than the arrow was given. `marks` asks for the map's marks too, which costs a table, so that is for
-- the few looks after a change; the waypoint alone is free and is asked while you walk to one.
function G.moved(step, marks)
	local q = step and step.q
	if not q or step.k == "accept" or livePos[q] == nil or not (marks or liveWay[q]) then return false end
	local old, way = livePos[q], liveWay[q]
	if not marks then
		if not QL.GetNextWaypoint then return false end
		local ok, m, x, y = pcall(QL.GetNextWaypoint, q)
		if not (ok and m and x and y) or (m == old[1] and math.abs(x * 100 - old[2]) < 1 and math.abs(y * 100 - old[3]) < 1) then return false end
	end
	livePos[q] = nil
	G.posOf(step)
	local new = livePos[q]
	if old == new or (old and new and old[1] == new[1] and math.abs(old[2] - new[2]) < 1 and math.abs(old[3] - new[3]) < 1) then return false end
	if way and old and liveReady[q] == (step.k ~= "turnin" or objectivesDone(q)) then unlearnSpot(step, old) end
	return true
end

-- A quest it needs first that this route never sends you to, and you haven't done. A quest
-- picked up in another zone rides along on the route (pace 4) but the route never sends you
-- for it either: unless you have it, what follows from it is out of reach too (Khan
-- Dez'hepah needs The Kolkar of Desolace, handed out in the Barrens).
-- So is one your pace leaves out.
local function needsOffRoute(q)
	local a = about(q)
	if not (a and a.pre and G.route) then return false end
	local f = factsFor(G.route)
	local all = true
	for _, p in ipairs(a.pre) do
		local s = f[p]
		if s and s.bc then
			all = false                                  -- a lead-in it can do without
		elseif (not s or (s.pace or 0) > G.pace()) and not handedIn(p) and not inLog(p) then
			if not a.preAny then return true end
		else
			all = false
		end
	end
	return a.preAny and all or false
end

-- Some guides begin with an errand on the way to their zone (Tanaris: a chain in the Undercity). Good when
-- you come from there; standing in Tanaris it is a flight to Orgrimmar and a zeppelin before the first quest.
-- So a stop of a guide before its first one in its own zone waits while it is over the sea
-- from you and the zone, or adds more than G.LEAD yards to your way in. It is back by itself the moment you
-- are near it: in that city later on, or coming from that side. And once the zone has nothing else left, the
-- ones that open more of it (G.LEAD_OPENS quests or up) are worth the trip after all (Silithus: seven behind
-- one errand in Thunder Bluff). -> why it waits, or false
G.LEAD, G.LEAD_OPENS = 3000, 3
local leads, leadHere = {}, {}
function G.dropped(r)      -- (a guide let go: these two hold steps of it)
	if leads.route == r then leads = {} end
	if spotRoute == r then spotRoute = false end
end
function G.leadFar(step)
	local r, T = G.route, NR.travel
	if not (r and step and step.pos and T and T.world and T.where) then return false end
	if leads.route ~= r or leads.seq ~= r.seq then
		leads = { route = r, seq = r.seq }
		local list = {}
		for _, i in ipairs(G.identity(#r.steps)) do
			local s = r.steps[i]
			if s.pos and s.pos[1] == r.zone then
				leads.c, leads.x, leads.y = T.world(s.pos[1], s.pos[2], s.pos[3])
				if leads.c then leads.list = list end
				break
			elseif s.pos and s.q then
				list[s] = true
				if s.k == "accept" then list[s.q] = s end
			end
		end
	end
	if not (leads.list and leads.list[step]) or leads.open and leads.open[step.q] then return false end
	local v = leadFar[step]
	if v == nil then
		v = false
		local map, hx, hy = T.where()
		local hc
		if map then hc, hx, hy = T.world(map, hx, hy) end
		if hc then leadHere[1], leadHere[2], leadHere[3] = hc, hx, hy else hc, hx, hy = leadHere[1], leadHere[2], leadHere[3] end      -- (inside a dungeon: where you went in)
		local c, x, y = T.world(step.pos[1], step.pos[2], step.pos[3])
		if hc and c then
			local d = c == hc and math.sqrt((x - hx) ^ 2 + (y - hy) ^ 2)
			local far
			if hc ~= leads.c then far = d and d > 2 * G.LEAD                              -- you still have the sea to cross
			else far = not d or d + math.sqrt((x - leads.x) ^ 2 + (y - leads.y) ^ 2) - math.sqrt((leads.x - hx) ^ 2 + (leads.y - hy) ^ 2) > G.LEAD end
			if far then
				local to = step.pos[1]
				if not leads[to] then      -- (the words once per place: this is asked at every look at the log)
					local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(to)
					leads[to] = ("that stop is in %s: it waits until you are there"):format(info and info.name or "another place")
				end
				v = leads[to]
			end
		end
		leadFar[step] = v
	end
	return v
end
-- the quest starts at a stop like that, and you don't have it
local function startsFar(q)
	local s = leads.route == G.route and leads.list and leads.list[q]
	return s and not inLog(q) and not handedIn(q) and G.leadFar(s) or false
end
-- Nothing is left in the zone but what stands behind those: they are for now, when they open enough.
local function openLead(q, set, depth)
	if set[q] or depth > 6 or not startsFar(q) then return end
	set[q] = true
	for _, p in ipairs(about(q).pre or {}) do
		local pa = about(p)
		if not (pa and pa.bc) then openLead(p, set, depth + 1) end
	end
end
function G.openLeads()
	local steps = G.route and G.route.steps
	if steps then G.leadFar(steps[1]) end
	if not steps or not leads.list or leads.open then return false end
	local n, set = 0, {}
	for _, s in ipairs(steps) do
		if s.k == "accept" and s.q and not leads.list[s] and not handedIn(s.q) and not inLog(s.q) and not G.paceCut(s.q) and not G.classCut(s) and not tooHigh(s.q) then
			local root = setAside(s.q, 0)
			if root and root ~= s.q and startsFar(root) then n = n + 1 openLead(root, set, 0) end
		end
	end
	if n < G.LEAD_OPENS then return false end
	leads.open = set
	G.forget()
	return n
end
-- How many quests of your guide wait like that, and where the first one is.
function G.leadsWaiting()
	local n, map, more = 0, nil, nil
	if G.route then G.leadFar(G.route.steps[1]) end
	for _, s in ipairs(G.route and leads.list and G.route.steps or {}) do
		if s.k == "accept" and s.q and not G.paceCut(s.q) and not G.classCut(s) and not tooHigh(s.q) and startsFar(s.q) then
			n, map, more = n + 1, map or s.pos[1], more or map and map ~= s.pos[1]
		end
	end
	local info = map and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(map)
	return n, more and "other cities" or info and info.name
end

-- The giver was seen not offering this quest, and you neither hold it nor have done it.
local function notOffered(q)
	local gone = NakisRoadChar and NakisRoadChar.unoffered
	return gone and q and gone[q] and not inLog(q) and not handedIn(q) or false
end

-- Is this quest out of reach because of a skip of yours, its own or one further up its
-- chain? Returns the quest you actually skipped. A quest its giver wouldn't offer stops
-- the quests after it just the same.
--
function setAside(q, depth)
	if questSkipped(q) or notOffered(q) or G.isLeft(q) or startsFar(q) then return q end
	if NR.learn and NR.learn.cutQ(q) then return q end      -- a kind you plan fewer of (Learn.lua)
	local a = about(q)
	if not a or depth > 12 then return nil end
	if depth > 0 and (handedIn(q) or inLog(q)) then return nil end   -- the first caller has looked already
	if tooHigh(q) or needsOffRoute(q) then return q end
	if not a.pre then return nil end
	local first
	for _, p in ipairs(a.pre) do
		local pa = about(p)
		local root = not (pa and pa.bc) and setAside(p, depth + 1) or nil   -- a skipped lead-in hides nothing
		if not root and a.preAny then return nil end         -- another way in is still open
		first = first or root
		if root and not a.preAny then return root end
	end
	return first
end

-- How much of the route you want: Speed (1) keeps only quests that pay well for their
-- time, Balanced (2, the default) leaves out rep grinds, poor quests and elites that aren't
-- worth it, Do everything (3) keeps everything. Each pickup carries the slowest pace that
-- still wants it (`pace`, missing means every pace) and why the others don't (`cut`).
G.PACES = { "speed", "balanced", "all" }
G.PACE_NAME = { speed = "Speed", balanced = "Balanced", all = "Do everything" }
function G.pace()
	local p = NR.opt("pace")
	for i, name in ipairs(G.PACES) do if name == p then return i, name end end
	return 2, "balanced"
end

-- Does your pace leave this quest out? Returns why. A quest already in your log or handed
-- in is yours whatever the pace; so is a follow-up of one you took anyway.
function G.paceCut(q)
	local a = about(q)
	if not (a and a.pace) or a.pace <= G.pace() then return nil end
	if handedIn(q) or inLog(q) then return nil end
	if a.cutby and (handedIn(a.cutby) or inLog(a.cutby)) then return nil end
	return a.cut or "not worth its time"
end

-- Pace roads. A route file may carry `paces`: for Speed (1) and Balanced (2), the order that
-- pace walks the steps in (`o`, indices into route.steps) and the level the road expects at
-- each of them (`lv`). Built by route/build_route.py: the route ordered again with only the
-- quests that pace wants, so it takes another line and levels at its own speed. Completionist
-- walks the steps as written, unless the file gives it an order of its own (3). A note that belongs
-- to some roads only says so in `only`.
-- Applied to every route at once, so the road picker and the book read the same levels.
-- The orders are number lists for every zone and pace, and only the one you walk is read, so they are
-- kept as short strings (two letters a step, two for each run of one level) and unpacked when a route is asked for its `seq`
-- (the order your pace walks), its `rank` (each step's place in it), its `paces` or its `lv3` (the levels
-- as written): about 550 KB less held after login.
G.paceNow = 2
local LIST = { seq = true, rank = true, lv3 = true }
local char, byte = string.char, string.byte
local buf = {}
-- a list of whole numbers from 0 up as a string, `wide` letters each; nil when one doesn't fit (it stays a list)
local function pack(list, wide)
	local top = wide == 2 and 65535 or 255
	for i = 1, #list do
		local v = list[i]
		if type(v) ~= "number" or v < 0 or v > top or v % 1 ~= 0 then return nil end
		buf[i] = wide == 2 and char((v - v % 256) / 256, v % 256) or char(v)
	end
	return table.concat(buf, "", 1, #list)
end
-- levels climb slowly along a road, so they are kept as "how many, which level" (a tenth of the letters)
local function packRuns(list)
	local n, i = 0, 1
	while list[i] do
		local v, k = list[i], 1
		if type(v) ~= "number" or v < 0 or v > 255 or v % 1 ~= 0 then return nil end
		while list[i + k] == v and k < 255 do k = k + 1 end
		n, i = n + 1, i + k
		buf[n] = char(k, v)
	end
	return table.concat(buf, "", 1, n)
end
local function unpackList(s, wide)
	if type(s) ~= "string" then return s end
	local out = {}
	if wide == 0 then
		for i = 1, #s, 2 do
			local k, v = byte(s, i, i + 1)
			for _ = 1, k do out[#out + 1] = v end
		end
		return out
	end
	if wide == 2 then
		for i = 1, #s / 2 do local hi, lo = byte(s, i * 2 - 1, i * 2) out[i] = hi * 256 + lo end
	else
		for i = 1, #s do out[i] = byte(s, i) end
	end
	return out
end
local packed = setmetatable({}, { __mode = "k" })      -- [route] = { [pace] = { o, lv }, lv3 }
local onRoute = { __index = function(r, k)
	if k == "steps" then return box and box.ask(r, k) end      -- (folded while you are on another: Box.lua)
	local p = LIST[k] and packed[r]
	if not p then return nil end
	local out
	if k == "lv3" then return unpackList(p.lv3, 1) end
	local road = p[rawget(r, "applied") or 0]
	if not road then return nil end
	if k == "seq" then out = unpackList(road.o, 2)
	else
		out = {}
		for i, at in ipairs(r.seq) do out[at] = i end
	end
	rawset(r, k, out)
	return out
end }
local spots = {}           -- only while the routes are packed
local function packRoute(r, folding)
	local p = { lv3 = {} }
	for i, s in ipairs(r.steps) do
		p.lv3[i] = s.lv or 0
		-- a spot many steps share (a town's giver, taker and trainer) is one table, not one each: nobody writes to them
		local at = not folding and s.pos
		if at and at[2] and at[3] then
			local key = at[1] * 1e7 + math.floor(at[2] * 10) * 1e4 + math.floor(at[3] * 10)
			local had = spots[key]
			if not had then spots[key] = at
			elseif had[1] == at[1] and had[2] == at[2] and had[3] == at[3] and had[4] == at[4] then s.pos = had end
		end
	end
	p.lv3 = pack(p.lv3, 1) or p.lv3
	for k, road in pairs(r.paces) do p[k] = { o = pack(road.o, 2) or road.o, lv = packRuns(road.lv) or road.lv } end
	packed[r] = p
	r.paces = setmetatable({}, { __index = function(_, k)
		local road = p[k]
		if type(k) ~= "number" or not road then return nil end
		return { o = k == r.applied and r.seq or unpackList(road.o, 2), lv = unpackList(road.lv, 0) }
	end })
	setmetatable(r, onRoute)
end
-- The level of every step at the pace the route is at now, from its packed lists: a list, 0 where a step has none.
local function levelsOf(r)
	local mine, out = packed[r], {}
	local lv = mine.lv3
	if type(lv) == "string" then for i = 1, #lv do out[i] = byte(lv, i) end
	else for i = 1, #lv do out[i] = lv[i] end end
	local road = mine[r.applied]
	if road then
		local o, l = unpackList(road.o, 2), unpackList(road.lv, 0)
		for k, i in ipairs(o) do out[i] = l[k] end
	end
	return out
end
local leveled = setmetatable({}, { __mode = "k" })      -- [route] = the steps, and the pace, their levels were written for
local function writeLevels(r)
	local steps, at = r.steps, leveled[r]
	if not packed[r] or at and at[1] == steps and at[2] == r.applied then return end
	local lv = levelsOf(r)
	for i, s in ipairs(steps) do s.lv = (lv[i] or 0) > 0 and lv[i] or nil end
	leveled[r] = setmetatable({ steps, r.applied }, { __mode = "v" })
end
function G.applyPace()
	local p = G.pace()
	G.paceNow = p
	for _, r in pairs(rawget(NR, "routes") or {}) do
		if r.paces and r.applied ~= p then
			if not packed[r] then packRoute(r) end
			r.applied = p
			r.seq, r.rank, leveled[r] = nil, nil, nil
			if rawget(r, "steps") then writeLevels(r) end      -- (a folded one gets them when it opens)
		end
	end
	spots, buf = {}, {}        -- (the letters of the last packing go too)
	if NR.road and NR.road.reset then NR.road.reset() end
end

-- What a guide comes to, for whoever looks over all of them (the zone picker, the Guides page, the map's strip). Noted as it
-- is folded, so nobody has to open it to know:
--   low, high   lowest and highest level of its steps     top   the highest level of its steps and quests
--   first       the level of its first step               lo, hi, qhi   as low, high and the pickups' highest, the odd ones left out (G.ODD)
--   qlow, qtop  lowest and highest level of its quests    n     how many steps
--   least       the lowest level any step is planned at (one without: 1)      qmin  the lowest level of a pickup (one without: 0)
-- and G.standsAt(r): where it first stands in its own zone (not at the edge: the zone next door lies on that map too)
G.ODD = 0.05      -- the lowest and highest twentieth: a capital errand at level 1 in a level 51 zone
local noted = setmetatable({}, { __mode = "k" })      -- [route] = { n, qlow, qtop, qhi, [pace] = the figures }
local function noteOf(r)
	local steps, ql = r.steps or {}, {}
	local t = { n = #steps }
	for _, s in ipairs(steps) do
		local p = not t.x and s.pos
		if p and p[1] == r.zone and math.max(math.abs(p[2] - 50), math.abs(p[3] - 50)) < 40 then t.x, t.y = p[2], p[3] end
		if s.k == "accept" and s.q then t.qmin = math.min(t.qmin or 99, s.ql or 0) end
		if type(s.ql) == "number" then
			t.qtop, t.qlow = math.max(t.qtop or s.ql, s.ql), math.min(t.qlow or s.ql, s.ql)
			if s.k == "accept" and s.ql > 0 then ql[#ql + 1] = s.ql end
		end
	end
	table.sort(ql)
	t.qhi = ql[#ql - math.floor(#ql * G.ODD)]
	return t
end
function G.figures(r)
	local t = noted[r]
	local key = r.applied or 0
	if t and t[key] then return t[key] end
	local folded = t ~= nil
	t = t or noteOf(r)
	local lv, f = {}, { n = t.n, qlow = t.qlow, qtop = t.qtop, qhi = t.qhi, qmin = t.qmin, least = 99 }
	local all = folded and packed[r] and levelsOf(r) or nil
	for i = 1, t.n do
		local v = all and all[i] or not all and r.steps[i].lv
		if type(v) == "number" and v > 0 then
			if i == 1 then f.first = v end
			lv[#lv + 1] = v
			if v < f.least then f.least = v end
		else f.least = 1 end
	end
	table.sort(lv)
	local cut = math.floor(#lv * G.ODD)
	f.low, f.high, f.lo, f.hi = lv[1], lv[#lv], lv[1 + cut], lv[#lv - cut]
	f.top = f.high and t.qtop and math.max(f.high, t.qtop) or f.high or t.qtop
	if folded then t[key] = f end
	return f
end

function G.standsAt(r)
	local t = noted[r] or noteOf(r)
	return t.x, t.y
end
function G.isGuide(r) return noted[r] ~= nil end      -- (one of ours that folds, no dungeon)

-- Which quests a guide has a hand in: ";id" and letters behind it (d = work with a place, t = handed in in its own zone).
-- One short text a guide, looked through in place of all its steps.
local quests = setmetatable({}, { __mode = "k" })
local function questsOf(r)
	local text = quests[r]
	if text then return text end
	local at, list = {}, {}
	for _, s in ipairs(r.steps or {}) do
		if s.q then
			local e = at[s.q]
			if not e then e = { s.q } at[s.q], list[#list + 1] = e, e end
			if s.k == "do" and s.pos then e.d = "d" end
			if s.k == "turnin" and s.pos and s.pos[1] == r.zone then e.t = "t" end
		end
	end
	for i, e in ipairs(list) do list[i] = e[1] .. (e.d or "") .. (e.t or "") end
	text = ";" .. table.concat(list, ";") .. ";"
	quests[r] = text
	return text
end
G.questsOf = questsOf
-- does this guide have the quest? -> its letters ("" for neither), or nil
function G.onGuide(r, q) return questsOf(r):match(";" .. q .. "(%a*);") end

-- Every guide folded (Box.lua), but for the one you are on. At login all at once, behind the loading screen; `slow`: they were
-- read in the middle of play (a guide opened at 60), so one in a frame, and what may be in use stays as it is until it is let go.
function G.fold(slow)
	if not (box and box.able()) then return end
	local list = {}
	for _, r in pairs(rawget(NR, "routes") or {}) do list[#list + 1] = r end
	local function one(r)
		if box.isFolded(r) or not r.steps then return end
		if r.paces and not packed[r] then packRoute(r, true) end
		noted[r] = noteOf(r)
		if not packed[r] then G.figures(r) end      -- (one level for every pace: only its steps know it)
		questsOf(r)
		if not getmetatable(r) then setmetatable(r, onRoute) end
		if not box.fold(r, { "steps" }, writeLevels, slow) then noted[r] = nil end
	end
	if not slow then for _, r in ipairs(list) do one(r) end return end
	local i, go = 0, nil
	go = NR.timed(function()
		i = i + 1
		if list[i] then one(list[i]) C_Timer.After(0, go) end
	end, false)
	C_Timer.After(1, go)
end
if box then
	box.gone(function(r)      -- let go: what was kept of its steps goes too
		facts[r] = nil
		if r.applied then r.seq, r.rank = nil, nil end
		G.dropped(r)
	end)
end

function G.setPace(name)
	name = (name or ""):lower()
	if name == "completionist" or name == "everything" or name == "do everything" then name = "all" end
	if not G.PACE_NAME[name] then return false end
	NR.setOpt("pace", name)
	G.applyPace()
	G.dropPlan()
	for k in pairs(paceWhy) do paceWhy[k] = nil end
	G.forget()
	G.replan("pace")
	G.left = nil   -- another road: count what is left again, even if the step in front of you stays
	G.refresh()
	return true
end

-- How many quests of this route your pace leaves out, for chat and the settings panel.
function G.paceCount()
	local n, route = 0, G.route
	for _, s in ipairs(route and route.steps or {}) do
		if s.k == "accept" and s.q and G.paceCut(s.q) then n = n + 1 end
	end
	return n
end

function G.quests(n) return n == 1 and "1 quest" or n .. " quests" end
-- Your pace and what it leaves out, in a sentence or two.
function G.paceSaid()
	local _, name = G.pace()
	local n = G.paceCount()
	return ("Your pace is %s."):format(G.PACE_NAME[name]) .. (not G.route and "" or n == 0 and " It keeps every quest in this zone." or " It leaves out " .. G.quests(n) .. " in this zone.")
end

-- Why your pace leaves a quest out, said once and plainly: "Not on Speed: pays about half of
-- this zone's usual XP for its time", or for the rest of a chain "Not on Speed: the quest
-- before it isn't either".
--
-- (a refresh, ten or more times a minute, asks this for every quest the pace leaves out,
-- about 1,500 times a minute, and got the same words each time. The answer is kept per quest while its
-- inputs stand: the cut, the pace and the route. A new pace, route or cut makes the words again.)
local whyMemo = {}   -- [q] = { cut, name, route, text }
function G.paceWhy(q, cut, name)
	cut = cut or "not worth its time"
	local m = whyMemo[q]
	if m and m.cut == cut and m.name == name and m.route == G.route then return m.text end
	local pace = G.PACE_NAME[name] or name
	local said = cut
	local before = cut:match("^follows (.-), which this pace leaves out$") or cut:match("^follows (.+)$")
	if before then
		local a = about(q)
		if before == titleOf(a) or before == "the part before it" then
			said = "the part before it isn't either"
		else
			said = ("%s isn't either"):format(before)
		end
	end
	local text = ("Left out on %s: %s"):format(pace, said)
	if not m then m = {} whyMemo[q] = m end
	m.cut, m.name, m.route, m.text = cut, name, G.route, text
	return text
end

-- Class steps (route steps with `cls`): only for a class in the list.
-- Always on for yours.
-- Another class's is passed over silently, like a pace cut. The same goes for a step only some
-- races can take (`races`: each race's level 10 flight errand on the Barrens, Westfall,
-- Loch Modan and Silverpine routes, which every race of the side walks).
function G.classCut(step)
	local cls = step and step.cls
	local races = step and step.races
	if not (cls or races) then return nil end
	if cls then
		local _, _, mine = UnitClass("player")
		local ok = false
		for _, c in ipairs(cls) do if c == mine then ok = true break end end
		if not ok then return "another class's quest" end
	end
	if races then
		local _, _, mine = UnitRace("player")
		local ok = false
		for _, r in ipairs(races) do if r == mine then ok = true break end end
		if not ok then return "another race's quest" end
	end
	return nil
end

-- Quests you have grown past.
-- Every pickup carries what its quest pays and costs (`w`: reward XP, kills,
-- seconds of work; route/pace.py), and the game's own rules say what that is worth at your
-- level: the reward shrinks from six levels above the quest, and a kill pays less the further
-- below you it is and nothing once it is grey. A quest gone grey, or one that pays under G.LOW
-- of what it paid at its own level, is "low" (the kill counts are patchy, so grey is the firm
-- half of the rule and the sum catches the rest). The guide never drops one by itself: the box under the step
-- offers it once per level, and you say yes or keep them.
G.LOW = 0.75     -- from route/level_sim.py: the bar that saved the most time and cost next to none
local function greyAt(level)       -- the highest level that is grey to you
	if level <= 5 then return 0 end
	if level <= 39 then return level - math.floor(level / 10) - 5 end
	if level <= 59 then return level - math.floor(level / 5) - 1 end
	return level - 9
end
local function fade(level)         -- levels below you over which a kill's XP runs out
	return level <= 7 and 5 or level <= 9 and 6 or level <= 11 and 7 or level <= 15 and 8 or level <= 19 and 9
		or level <= 29 and 11 or level <= 39 and 12 or level <= 44 and 13 or level <= 49 and 14 or level <= 54 and 15 or 16
end
-- What a quest pays you now, and what it paid at its own level (XP, reward and kills).
-- A pickup's worth is one number in the route file (reward XP, kills, seconds of work packed
-- together: a table of three on every quest was 300 KB held). -> xp, kills, secs
function G.worth(a)
	local w = a and a.w
	if not w then return nil end
	if type(w) == "table" then return w[1], w[2], w[3] end      -- (hand-written steps)
	local xp = math.floor(w / 1e8)
	local rest = w - xp * 1e8
	local kills = math.floor(rest / 1e5)
	return xp, kills, rest - kills * 1e5
end
function G.pay(a, level)
	local ql = a and a.ql
	local wx, wk = G.worth(a)
	if not (wx and ql) then return nil end
	local d = level - ql
	local cut = d <= 5 and 1 or d == 6 and 0.8 or d == 7 and 0.6 or d == 8 and 0.4 or d == 9 and 0.2 or 0.1
	local each = 45 + 5 * ql
	local kill = 0
	if ql > greyAt(level) then kill = d > 0 and each * math.max(0, 1 - d / fade(level)) or each end
	return wx * cut + wk * kill, wx + wk * each
end
function G.lowStep(a, level)
	local ql = a and a.ql
	if ql and ql <= greyAt(level) then return true end      -- grey in your log: the game says so itself
	local now, full = G.pay(a, level)
	return now ~= nil and now < G.LOW * full
end
-- You chose to leave this quest (and have not finished it anyway since).
function G.isLeft(q)
	local left = NakisRoadChar and NakisRoadChar.left
	return left and left[q] and not handedIn(q) and not (inLog(q) and objectivesDone(q)) or false
end
-- The low quests still ahead of you on this road, in road order (their pickup steps). A quest
-- is weighed with everything it opens, as one sum: a grey quest that leads to good ones stays,
-- three grey ones that lead to one green one go together. Class quests never go, and a quest
-- already finished in your log is just a hand-in.
function G.lowAhead()
	local route, c = G.route, NakisRoadChar
	local level = UnitLevel and UnitLevel("player") or 1
	if not (route and c) then return nil end
	if lowList and lowLevel == level and lowRoute == route then return lowList end
	local low, any = {}, false
	for i, s in ipairs(route.steps) do
		local q = s.q
		if s.k == "accept" and q and not low[q] and not s.cls and G.lowStep(s, level) and not handedIn(q) and not G.isLeft(q) then
			local mine = inLog(q)
			if (mine and not objectivesDone(q)) or (not mine and G.todo(i)) then
				local now, full = G.pay(s, level)
				now, full = now or 0, full or 0
				local fam, keep = G.dependants(q), false
				for _, d in ipairs(fam) do
					if d.cls then keep = true break end
					if not handedIn(d.q) and not G.paceCut(d.q) then
						local n, f = G.pay(d, level)
						if n then now, full = now + n, full + f end
					end
				end
				if not keep and (#fam == 0 or now < G.LOW * full) then
					low[q], any = true, true
					for _, d in ipairs(fam) do
						if not handedIn(d.q) and not G.paceCut(d.q) then low[d.q] = true end
					end
				end
			end
		end
	end
	local list = {}
	if any then
		for _, s in ipairs(route.steps) do
			if s.k == "accept" and s.q and low[s.q] then list[#list + 1] = s end
		end
	end
	lowList, lowLevel, lowRoute = list, level, route
	return list
end
-- The offer, in the box's words, or nil: nothing low ahead, or you said "keep them" at this level.
function G.lowOffer()
	local c = NakisRoadChar
	local level = UnitLevel and UnitLevel("player") or 1
	if not c or c.lowKept == level then return nil end
	local list = G.lowAhead()
	if not list or #list == 0 then return nil end
	if #list == 1 then return ("%s gives less experience at level %d"):format(titleOf(list[1]), level), list end
	return ("%d quests ahead give less experience at level %d"):format(#list, level), list
end
-- What leaving them saves: about this many minutes of their own work (their kills and
-- collecting; the walking between is not counted, so it never promises too much), or nil.
function G.lowSaves(list)
	if not list then _, list = G.lowOffer() end
	if not list then return nil end
	local secs = 0
	for _, s in ipairs(list) do secs = secs + (select(3, G.worth(s)) or 0) end
	local mins = math.floor(secs / 60 + 0.5)
	return mins >= 1 and mins or nil
end
-- Yes: leave them. The road walks on without them; the ones in your log stay there until you
-- drop them yourself. /ember back (or the card's back button) brings the lot back.
function G.leaveLow()
	local _, list = G.lowOffer()
	local c = NakisRoadChar
	if not list then return end
	c.left = c.left or {}
	local held, batch = 0, {}
	for k, s in ipairs(list) do
		c.left[s.q] = true
		batch[k] = s.q
		if inLog(s.q) then held = held + 1 end
	end
	c.leftBatches = c.leftBatches or {}          -- kept with the character: back works after a reload too
	c.leftBatches[#c.leftBatches + 1] = batch
	if NR.learn then NR.learn.leftLow(list) end
	G.lastSkip, G.passedOn = nil, true           -- this is now the last thing you skipped
	local one = #batch == 1
	local text = one and ("Skipped %s."):format(titleOf(list[1])) or ("Skipped %d quests."):format(#batch)
	if held > 0 then
		text = text .. ((one and " It is still in your log. You can abandon it if you like.") or (held == 1 and " One is still in your log. You can abandon it if you like.")
			or (" %d are still in your log. You can abandon them if you like."):format(held))
	end
	G.forget()
	G.forgetCamp()
	G.dropPlan()
	NR.say(text .. (one and " /ember back brings it back." or " /ember back brings them back."))
	G.refresh()
	G.note(text)        -- after the refresh: a new plan's own note must not cover this one
	if NR.window and NR.window.draw then NR.window.draw() end
end
-- No: keep them, and don't ask again until you level.
function G.keepLow()
	if NakisRoadChar then NakisRoadChar.lowKept = UnitLevel and UnitLevel("player") or 1 end
end

-- Escorts and elites, your call: when the step you are
-- walking to picks one up, the While-you're-here box asks once, before the walk. A click skips
-- it like the skip button (back brings it back); the x keeps it and it is never asked again for
-- this character. What it takes comes from the route: minutes of work, XP at your level.
local escorts, escortsOf = nil, nil
local function isEscort(route, q)
	if escortsOf ~= route then
		escorts, escortsOf = {}, route
		for _, s in ipairs(route.steps) do if s.k == "do" and s.work == "escort" and s.q then escorts[s.q] = true end end
	end
	return escorts[q]
end
function G.isEscort(q) return G.route and isEscort(G.route, q) or false end
-- -> words, "escort" | "elite", the elite's name, quest id; or nil
function G.askOffer()
	local c, route = NakisRoadChar, G.route
	local s = route and G.index and route.steps[G.index]
	if not (c and s and s.k == "accept" and s.q) then return nil end
	local q = s.q
	if (c.asked and c.asked[q]) or inLog(q) or handedIn(q) then return nil end
	local what = s.elite and "elite" or (isEscort(route, q) and "escort")
	if not what then return nil end
	local level = UnitLevel and UnitLevel("player") or 1
	local _, _, secs = G.worth(s)
	local xp = G.pay(s, level)
	local parts = {}                       -- the step above already names the quest
	if what == "elite" and s.elite ~= titleOf(s) then parts[#parts + 1] = s.elite end
	if secs and secs > 0 then parts[#parts + 1] = ("about %d min"):format(math.max(1, math.floor(secs / 60 + 0.5))) end
	if xp and xp > 0 then
		parts[#parts + 1] = NR.big(xp) .. " XP"
	end
	if #parts == 0 then parts[1] = titleOf(s) end
	return table.concat(parts, "  ·  "), what, s.elite, q
end
-- Asking for friends waits until the quest is yours or its giver is close: a minute or
-- two away, never a flight. Where you stand unknown: no reason to hold it back.
G.CALL_YARDS = 1000
function G.callTime(s)
	if not (s and s.elite and s.q) then return false end
	if s.k ~= "accept" or inLog(s.q) or not s.pos then return true end
	local T = NR.travel
	local map, x, y = T.where()
	if not map then return true end
	local c, a, b = T.world(map, x, y)
	local d, e, f = T.world(s.pos[1], s.pos[2], s.pos[3])
	if not (c and d) then return true end
	return c == d and (a - e) ^ 2 + (b - f) ^ 2 <= G.CALL_YARDS ^ 2
end
function G.askKeep()
	local s = G.route and G.index and G.route.steps[G.index]
	if not (s and s.q and NakisRoadChar) then return end
	NakisRoadChar.asked = NakisRoadChar.asked or {}
	NakisRoadChar.asked[s.q] = true
end
function G.askSkip()
	if G.askOffer() then G.skip(nil, "asked") end
end

local highSaid = {}
-- Returns the reason, and true when it follows from your own skip (so chat stays quiet).
local function blockedNow(step)
	local classCut = G.classCut(step)
	if classCut then return classCut, "pace" end
	if G.isLeft(step.q) then return "you skipped it: it gives less at your level", "pace" end
	local fewer = NR.learn and NR.learn.fewer(step)      -- a kind you often skip (Learn.lua; never one in your log)
	if fewer then return fewer, "pace" end
	local a = about(step.q)
	if not a or handedIn(step.q) or inLog(step.q) then return nil end
	local cut = G.paceCut(step.q)
	if cut then
		local _, name = G.pace()
		return G.paceWhy(step.q, cut, name), "pace"
	end
	if step.k ~= "accept" and questSkipped(step.q) then return "you skipped picking it up", true end
	if step.k ~= "accept" and startsFar(step.q) then return "you can pick it up once you are there", true end
	if step.k ~= "accept" and tooHigh(step.q) then return "you are too low to pick it up", true end
	if step.k ~= "accept" and needsOffRoute(step.q) then return "it needs a quest that isn't on this route first", true end
	-- wants something in your bags first (handOf): the item, then the hand-in, and never one without the other
	local h = handOf(step.q)
	if h then
		if step.k == "accept" then return "bring what it needs and hand it in right away", true end
		local work = false
		for i, s in ipairs(G.route.steps) do
			if s.q == step.q and s.k ~= "accept" then
				if NakisRoadChar.skipped[i] then return "you skipped it", true end
				work = work or s.k == "do"
			end
		end
		if not work and not holds(h) then return "it needs something you don't have yet", true end
	end
	local root = setAside(step.q, 0)
	if root and root ~= step.q then
		if questSkipped(root) then return ("follows %s, which you skipped"):format(titleOf(about(root))), true end
		if G.isLeft(root) then return ("follows %s, which you skipped"):format(titleOf(about(root))), true end
		if notOffered(root) then return ("follows %s, which the quest giver didn't offer"):format(titleOf(about(root))), true end
		if startsFar(root) then return ("follows %s: %s"):format(titleOf(about(root)), startsFar(root)), true end
		if needsOffRoute(root) then return ("follows %s, which needs a quest that isn't on this route"):format(titleOf(about(root))), true end
		return ("follows %s, which is above your level"):format(titleOf(about(root))), true
	end
	-- (what only waits for your level or for another quest is said by hovering the step, never in chat or on the card: at a first
	-- login that was two dozen lines about quests nobody had asked for)
	if step.k == "accept" and needsOffRoute(step.q) then
		return "it needs an earlier quest that isn't on this route", true
	end
	if step.k == "accept" and tooHigh(step.q) then
		local ql = G.qlevel(step.q) or a.min or 1
		local opens = ql - G.reachFor(a)
		if a.lv then opens = math.min(opens, a.lv - G.EARLY) end
		opens = math.max(opens, a.min or 1)
		-- (asked for about every quest above you at every look: the sentence is made once a level)
		local me = UnitLevel and UnitLevel("player") or 1
		if highSaid.me ~= me then highSaid = { me = me } end
		local said = highSaid[ql * 100 + opens]
		if not said then
			said = ("it opens at level %d, you're %d"):format(opens, me)
			highSaid[ql * 100 + opens] = said
		end
		return said, true
	end
	if a.excl then
		for _, other in ipairs(a.excl) do
			if handedIn(other) or inLog(other) then return "you took the other choice" end
		end
	end
	if a.rep then
		local have = repWith(a.rep[1])
		if have and have < a.rep[2] then
			local R = C_Reputation
			local d = R and R.GetFactionDataByID and R.GetFactionDataByID(a.rep[1])
			local name = d and d.name or GetFactionInfoByID and GetFactionInfoByID(a.rep[1]) or "their faction"
			return ("needs %s with %s"):format(STANDING[a.rep[2]] or a.rep[2], name)
		end
	end
	local gone = NakisRoadChar and NakisRoadChar.unoffered
	if gone and gone[step.q] then return "the quest giver didn't offer it" end
	return nil
end

function G.blocked(step)
	local q = step.q
	if not q then return nil end
	local far = G.leadFar(step)
	if far then quietWhy[q] = true return far end
	local key = step.k == "accept" and q or -q   -- a pickup and its later steps can differ
	local v = blockCache[key]
	if v == nil then
		local why, quiet = blockedNow(step)
		v = why or false
		blockCache[key] = v
		if quiet == "pace" then paceWhy[q] = true elseif quiet then quietWhy[q] = true end
	end
	return v or nil
end

-- Is step i still yours to do? One look (G.refresh) asks it of the whole route two or three times over: the answers stand
-- for that look, and never past the frame it is taken in.
local told = {}
local isTodo
function G.todo(i)
	if not answersAt or answersAt ~= GetTime() then return isTodo(i) end
	local v = answers[i]
	if v == nil then v = isTodo(i) answers[i] = v end
	return v
end
local function keepAnswers(on)
	answersAt = on and GetTime and GetTime() or nil
end
function isTodo(i)
	local route = G.route
	local s = route and route.steps[i]
	if not s or NakisRoadChar.skipped[i] or G.stepDone(s) then return false end
	if NakisRoadChar.mine and not (s.q and inLog(s.q)) then return false end   -- Just your quests: only what you hold
	if s.only and not s.only[G.paceNow] then return false end   -- a note of another pace's road
	local why = G.blocked(s)
	if why then
		if not told[s.q] and not quietWhy[s.q] then
			told[s.q] = true
			-- a pace cut is the pace you picked doing its job: no chat and no card note.
			-- /ember steps still shows why on hover.
			if not paceWhy[s.q] then
				NR.say(("skipping %s for now: %s."):format(titleOf(s), why))
				G.note(("Skipped %s for now: %s"):format(titleOf(s), why))
			end
		end
		return false
	end
	return true
end

-- The route for the zone you are standing in: one written for your race if there is
-- one, otherwise the one for your faction.
-- Where there is none (a city, Moonglade, another race's first valley), or only one that doesn't suit you (R.suits), the
-- guide you are on stays; and who has none yet gets a good zone for their level close by (R.handy). The zone you
-- stand in decides again as soon as its guide suits you.
local function fits(key, mine) return not (NR.road and NR.road.suits) or NR.road.suits(key, mine) end
function G.pickRoute(asked)      -- a second answer: not decided yet, you will be asked again in a moment (R.handy)
	-- a zone guide open in the card's own tab is the one you are on, wherever you stand (Tabs.lua)
	local held = NR.tabs and NR.tabs.zone and NR.tabs.zone()
	if held then return held end
	local map = C_Map.GetBestMapForUnit("player")
	-- a guide you picked by hand holds until you reach its zone; from there on, the zone decides
	local c = NakisRoadChar
	local picked = c and c.pick and NR.routes[c.pick]
	if c and c.pick and not picked and next(NR.routes) then c.pick = nil end      -- (kept while the guides' folder is off)
	if picked then
		local key = c.pick
		if not picked.special and picked.zone == map then c.pick = nil end        -- (a guide of its own holds until it is done)
		return key
	end
	local _, race = UnitRace("player")
	race = (race or ""):lower()
	local side = (UnitFactionGroup("player") or ""):sub(1, 1)
	local fallback
	for key, r in pairs(NR.routes) do
		if r.zone == map and not r.special and (r.faction == side or r.faction == "B") then
			if r.race == race then fallback = key break end
			if not r.race then fallback = key end
		end
	end
	if not c or NR.atSixty or fallback and (fallback == c.route or fits(fallback)) then return fallback end
	if c.route and NR.routes[c.route] and (not fallback or fits(c.route, true)) then return fallback and c.route or nil end
	local best, wait = nil, nil
	if NR.road and NR.road.handy then best, wait = NR.road.handy(not asked and NR.routes[c.route or ""] ~= nil) end
	return best and best.key or not wait and fallback or nil, wait
end

-- Crossing a zone line is not always a change of plan (the Westfall guide sent you to
-- Stormwind, and one step into Elwynn it was Elwynn's guide and the arrow turned round). The guide you
-- were on stays while
--   its step in front of you is somewhere off its own zone: you are on its errand; or
--   you come back to its zone from elsewhere (a hearth, a flight, a class trainer) and only pass through.
-- Passing through ends the moment you take or hand in a quest of the zone you are in, when you turn away
-- from the step, or after a while there. Walking out of the guide's own zone is your choice, as ever,
-- but a few steps over the line are not (round a camp at the edge of Badlands, and guide and arrow
-- changed with every crossing): your guide stays until you go on into the next zone, or stay there.
G.PASS_TIME = 600     -- seconds in a zone you only pass through before its own guide takes over
G.PASS_BACK = 800     -- yards farther from the step than you were: you are not on the way to it
G.EDGE_TIME, G.EDGE_BACK = 45, 200      -- the same, a step over the line of the guide's own zone
G.EDGE_LOAD = 10      -- seconds after a loading screen: a hearth, a boat or a portal took you there, no step over a line
local passing         -- { map, key, at = when, low = nearest yards to the step }
local lastMap, loaded
NR.on("PLAYER_ENTERING_WORLD", function() loaded = GetTime() end)
-- the first step still to do on the route you hold, without planning anything
local function firstOpen(key)
	local route = NR.routes[key]
	if G.route == route then
		local step = not G.woven and G.current() or nil
		return step or (G.base and route.steps[G.base]) or nil
	end
	local was, skipped = G.route, NakisRoadChar.skipped           -- login: nothing is open yet
	G.route, NakisRoadChar.skipped = route, NakisRoadChar.skips and NakisRoadChar.skips[key] or {}
	local step
	for i, s in ipairs(route.steps) do           -- (as G.todo, saying nothing)
		if not NakisRoadChar.skipped[i] and not (s.only and not s.only[G.paceNow]) and not G.stepDone(s) and not G.blocked(s) then step = s break end
	end
	G.route, NakisRoadChar.skipped = was, skipped
	G.forget()
	return step
end
local function yardsTo(step)
	local T, p = NR.travel, step and G.posOf(step)
	local here = p and T and T.here and T.here()
	if not here then return nil end
	local hc, hx, hy = T.world(here[1], here[2], here[3])
	local function off(p)
		local c, x, y
		if p then c, x, y = T.world(p[1], p[2], p[3]) end
		return c and c == hc and math.sqrt((x - hx) ^ 2 + (y - hy) ^ 2) or nil
	end
	local far = off(p)
	if far then return far end
	return off(T.crossing and T.crossing(p, here))      -- over the sea: to the dock on this side
end
function G.holdRoute(found)
	local c = NakisRoadChar
	local key = c.route
	local route = key and NR.routes[key]
	if not (found and route and found ~= key) or c.pick or route.special or (NR.tabs and NR.tabs.zone and NR.tabs.zone()) then passing = nil return nil end
	if c.handTrip and c.handTrip.key == key then passing = nil return key end      -- on a hand-in trip you said yes to: it comes back here after
	local map = C_Map.GetBestMapForUnit("player")
	local came = lastMap
	local step = firstOpen(key)
	if not step or step.gap or not step.pos then passing = nil return nil end
	if NR.road and NR.road.outgrown and NR.road.outgrown(route) then passing = nil return nil end    -- nothing holds you to a zone you have outgrown
	if step.pos[1] ~= route.zone then passing = nil return key end
	if passing and passing.key == key and passing.map == map then return key end
	-- (from its own zone over the line: the zone you are in decides. Logging in, you are still on your way to where you were going)
	local edge = came == route.zone
	local low, T = yardsTo(step), NR.travel
	if came and T and T.apart and T.apart({ map }, step.pos) and not T.apart({ came }, step.pos) then low = nil end      -- (you left its land by boat: that was on purpose)
	if not low or came == map or not came and not fits(key, true) or edge and (UnitOnTaxi and UnitOnTaxi("player") or GetTime() - (loaded or -99) < G.EDGE_LOAD) then passing = nil return nil end
	passing = { map = map, key = key, at = GetTime(), low = low, edge = edge }
	if edge then
		local mine = passing
		local function again() if passing == mine and G.stillPassing() then C_Timer.After(5, again) end end
		C_Timer.After(5, again)
	end
	return key
end
-- Looked at on every smaller move and every quest taken or handed in while passing through.
function G.stillPassing(quest)
	local p = passing
	if not p then return true end
	local over = GetTime() - p.at > (p.edge and G.EDGE_TIME or G.PASS_TIME)
	if quest and not over then
		local mine = false
		for _, s in ipairs(NR.routes[p.key] and NR.routes[p.key].steps or {}) do if s.q == quest then mine = true break end end
		over = not mine
	end
	if not over then
		local d = yardsTo(G.current())
		if d and not (NR.arrow and NR.arrow.aboard) then p.low = math.min(p.low, d) over = d > p.low + (p.edge and G.EDGE_BACK or G.PASS_BACK) end
	end
	if not over then return true end
	passing, lastMap = nil, C_Map.GetBestMapForUnit("player")
	G.choose()
	return false
end
NR.on("ZONE_CHANGED", function() if passing then G.stillPassing() end end)
NR.on("QUEST_ACCEPTED", function(a, b) if passing then G.stillPassing(b or a) end end)
NR.on("QUEST_TURNED_IN", function(q) if passing then G.stillPassing(q) end end)

-- Moves to the route for this zone if there is one; otherwise keeps the one you had.
local saidLeads = {}
function G.choose(asked)
	G.applyPace()
	-- at 60 the guides are not read until one is wanted: nothing to choose from, and the one you were on is kept
	if NR.atSixty and not rawget(NR, "routes") and not (NR.tabs and NR.tabs.zone and NR.tabs.zone()) then return end
	local c = NakisRoadChar
	local found, wait = G.pickRoute(asked)
	if wait then G.choosing = true return end      -- (the guide you are on stays till then)
	if asked then passing, lastMap = nil, nil end
	local key = not asked and G.holdRoute(found) or found or (c.route and NR.routes[c.route] and c.route) or nil
	lastMap = C_Map.GetBestMapForUnit("player")
	c.skips = c.skips or {}
	if key then c.skips[key] = c.skips[key] or {} end
	local start = key ~= c.route
	if start then G.fresh = key end                                        -- a guide you just started: Trip.lua asks before it
	if c.handTrip and c.handTrip.key ~= key then c.handTrip = nil end
	c.route, c.skipped = key or not next(NR.routes) and c.route or nil, key and c.skips[key] or {}
	local route = key and NR.routes[key] or nil
	if route ~= G.route then
		G.route, G.index, G.left = route, nil, nil
		if box then box.stir() end      -- (the guide you leave is folded again)
		G.dropPlan()
		G.pinned = nil
	end
	G.forget()
	G.replan("zone")
	if not G.refresh() and G.onChange then G.onChange() end
	if start and route and not saidLeads[key] then
		saidLeads[key] = true          -- once per guide until you reload; a moment later, so nothing on the way in talks over it
		C_Timer.After(1.5, function()
			local n, where = 0, nil
			if G.route == route then n, where = G.leadsWaiting() end
			if n > 0 and where then
				G.note((n == 1 and "%s has a quest in %s. It waits until you're there." or "%s has %d quests in %s. They wait until you're there."):format(route.name, n == 1 and where or n, where))
				if NR.window and NR.window.draw then NR.window.draw() end
			end
		end)
	end
end

-- Live re-planning. The route's order is the plan, but you are not on rails: if a quest
-- already in your log has its next step much closer than the route's next step, do that
-- one first. Only steps the game can prove are open take part (the quest is in your log,
-- and for a hand-in its objectives are done), and only the next few, so the route never
-- runs off from you.
G.LOOKAHEAD = 10      -- steps ahead the guide will consider
G.CLOSER = 0.5        -- a step jumps the queue only when it is under half as far away
G.MIN_SAVE = 150      -- and saves at least this many yards
G.NEARBY = 90         -- a pickup this close is taken on the way ...
G.NEARBY_SAVE = 60    -- ... when the planned step is at least this much further
G.WOVEN_NEAR = 120    -- yards: an off-route finished turn-in this close is woven in on the way
G.WOVEN_HUB = 100     -- yards: an off-route finished turn-in this close to your next step's hub ...
G.WOVEN_APPROACH = 250 -- ... is woven in once you are arriving within this range
G.LOOT_WAY = 400      -- yards the hand-in of a quest you looted may add to the way to your next step ...
G.LOOT_HOLD = 600     -- ... and once the card points at it, it stays until that grows past this
G.ONWAY = 150         -- yards a stop may add to the way to your next step, for anything open to you now, however far down the road
G.ONWAY_HOLD = 250    -- ... and once the card points at it, it stays until the way there grows past this (no flicker mid-fight)
G.ONWAY_SAVE = 60     -- ... and it has to shorten the road's own walk by this many yards, or the road's order stands
G.ONWAY_TRIES = 8     -- ... weighed nearest first, and no more than this many in one look
G.ONWAY_ABOVE = 2     -- work this many levels above you is never pulled forward (Near.lua N.ABOVE)
G.LOG_SPARE = 2       -- a pickup is taken ahead of the road only if this many places in your log stay free until the road gets to it
G.LOG_CAP = 40        -- the quest log's size when the game won't say
G.AT_WORK = 150       -- yards: this near the place of the work in front of you, you are at it, and it stays in front
G.CAMP_RADIUS = 140   -- yards: another log quest whose mobs/camp overlap with the current step
G.CAMP_MAX = 3        -- max overlapping camp objectives shown under the current step

local campCacheStep, campCacheRoute, campCacheMap, campCacheSig, campCacheList
local EMPTY_CAMP = {}
local campGen, campSeen = 0, -1   -- campGen moves on every quest log change; campSeen is the one the cache was checked at
function G.forgetCamp()
	campCacheStep, campCacheRoute, campCacheMap, campCacheSig, campCacheList = nil, nil, nil, nil, nil
	campSeen = -1
end
-- The open-quest walk below costs a table per quest from the game, and the card, the target list
-- and the While you're here box all ask every few seconds: walk again only when the log changed.
local function campLogMoved(e, unit)
	if e == "UNIT_QUEST_LOG_CHANGED" and unit ~= "player" then return end     -- a groupmate's log
	campGen = campGen + 1
end
for _, e in ipairs({ "QUEST_LOG_UPDATE", "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN", "UNIT_QUEST_LOG_CHANGED" }) do
	NR.on(e, function(a) campLogMoved(e, a) end)
end

-- Same-Camp Quest Overlap: other unfinished quests in your log whose targets/mobs share
-- spawns or sit within G.CAMP_RADIUS yards of the current "do" step. Membership is cached
-- per (step, route, map, open-quest signature) so kills only read live counts.
function G.campOverlap(step)
	step = step or G.current()
	if not (step and step.k == "do" and step.q and not step.woven) then return EMPTY_CAMP end
	if not (QL.GetNumQuestLogEntries and QL.GetInfo and QL.GetQuestObjectives) then return EMPTY_CAMP end
	if campSeen ~= campGen or campCacheStep ~= step or campCacheRoute ~= G.route then
		campSeen = campGen
		if not G.campRebuild(step) then campCacheStep, campCacheRoute, campCacheSig, campCacheList = step, G.route, nil, nil end
	end
	return G.campLive()
end

-- Works out which open quests share this step's camp; false when no other quest is open.
function G.campRebuild(step)
	local openList = {}
	for k = 1, QL.GetNumQuestLogEntries() or 0 do
		local info = QL.GetInfo(k)
		local q = info and not info.isHeader and not info.isHidden and info.questID
		if q and q ~= step.q and not handedIn(q) and not G.isLeft(q) and not objectivesDone(q) then
			local title = (info.title and info.title ~= "" and info.title)
				or (QL.GetTitleForQuestID and QL.GetTitleForQuestID(q)) or ("Quest " .. q)
			openList[#openList + 1] = { q = q, title = title }
		end
	end
	if #openList == 0 then return false end
	if #openList > 1 then table.sort(openList, function(a, b) return a.q < b.q end) end
	local sigParts = {}
	for i, e in ipairs(openList) do sigParts[i] = tostring(e.q) end
	local openSig = table.concat(sigParts, ",")
	local stepPos = G.posOf(step)
	local stepMap = stepPos and stepPos[1] or 0
	if campCacheStep ~= step or campCacheRoute ~= G.route or campCacheMap ~= stepMap or campCacheSig ~= openSig then
		local cands = {}
		local stepRefs, hasStepRef = {}, false
		local sobjs = QL.GetQuestObjectives(step.q)
		if NR.spawnRefs and sobjs then
			for i, so in ipairs(sobjs) do
				if not so.finished then
					for _, r in ipairs(NR.spawnRefs(step.q, i) or {}) do
						if (r.kind == "npc" or r.kind == "object") and r.id then
							stepRefs[r.kind .. ":" .. tostring(r.id)] = true
							hasStepRef = true
						end
					end
				end
			end
		end
		local T = NR.travel
		local sc, sx, sy
		if stepPos and stepPos[1] and T and T.world then
			sc, sx, sy = T.world(stepPos[1], stepPos[2], stepPos[3])
		end
		local function worldDist(pos)
			if not (sc and pos and pos[1] and T and T.world) then return nil end
			local c, x, y = T.world(pos[1], pos[2], pos[3])
			if c == sc and x then return math.sqrt((x - sx) ^ 2 + (y - sy) ^ 2) end
		end
		local routeDos
		if sc and G.route and G.route.steps then
			routeDos = {}
			for _, rs in ipairs(G.route.steps) do
				if rs.k == "do" and rs.q and rs.q ~= step.q and rs.pos then
					local lst = routeDos[rs.q]
					if not lst then lst = {} routeDos[rs.q] = lst end
					lst[#lst + 1] = rs
				end
			end
		end
		local clientPos = {}
		for _, entry in ipairs(openList) do
			local q, title = entry.q, entry.title
			local objs = QL.GetQuestObjectives(q) or {}
			local unfinishedCount = 0
			for _, o in ipairs(objs) do
				if not o.finished and o.numRequired and o.numRequired > 0 then unfinishedCount = unfinishedCount + 1 end
			end
			for j, o in ipairs(objs) do
				if not o.finished and o.numRequired and o.numRequired > 0 then
					local matched
					-- Matcher A: exact shared mob or object ID
					if hasStepRef and NR.spawnRefs then
						for _, r in ipairs(NR.spawnRefs(q, j) or {}) do
							if (r.kind == "npc" or r.kind == "object") and r.id and stepRefs[r.kind .. ":" .. tostring(r.id)] then
								matched = { q = q, title = title, objIndex = j, shared = true, dist = 0 }
								break
							end
						end
					end
					-- Matcher B: spatial camp proximity via spawn points on the step's map
					local hasSpawns = false
					if not matched and sc and stepPos and stepPos[1] and NR.spawnsFor then
						local sps = NR.spawnsFor(q, j, stepPos[1]) or {}
						local minD
						for _, sp in ipairs(sps) do
							for _, pt in ipairs(sp.pts or {}) do
								hasSpawns = true
								local c, x, y = T.world(stepPos[1], pt[1], pt[2])
								if c == sc and x then
									local d = math.sqrt((x - sx) ^ 2 + (y - sy) ^ 2)
									if not minD or d < minD then minD = d end
								end
							end
						end
						if minD and minD <= G.CAMP_RADIUS then
							matched = { q = q, title = title, objIndex = j, shared = false, dist = minD }
						end
					end
					-- Matcher C: route "do" step or client POI fallback when no spawns exist on this map
					if not matched and sc and stepPos and stepPos[1] and not hasSpawns then
						local bestRouteD
						for _, rs in ipairs(routeDos and routeDos[q] or {}) do
							if rs.pos[1] == stepPos[1] then
								local d = worldDist(rs.pos)
								if d and d <= G.CAMP_RADIUS then
									local labels = labelsOf(rs)
									local ok = false
									if labels then
										local named, anyObj = {}, false
										for name in labels:gmatch("[^,]+") do named[objName(name)] = true end
										for _, oo in ipairs(objs) do if named[objName(oo.en or oo.text)] then anyObj = true break end end
										if anyObj then ok = named[objName(o.en or o.text)] or false
										elseif unfinishedCount == 1 then ok = true end
									else
										ok = true
									end
									if ok and (not bestRouteD or d < bestRouteD) then bestRouteD = d end
								end
							end
						end
						if bestRouteD then
							matched = { q = q, title = title, objIndex = j, shared = false, dist = bestRouteD }
						elseif #objs == 1 or (not NR.spawnMaps or #(NR.spawnMaps(q, j) or {}) == 0) then
							local at = clientPos[q]
							if at == nil then
								at = askClient(q, stepPos[1]) or false
								clientPos[q] = at
							end
							if at and at[1] == stepPos[1] then
								local d = worldDist(at)
								if d and d <= G.CAMP_RADIUS then
									matched = { q = q, title = title, objIndex = j, shared = false, dist = d }
									if #objs > 1 then clientPos[q] = false end
								end
							end
						end
					end
					if matched then cands[#cands + 1] = matched end
				end
			end
		end
		table.sort(cands, function(a, b)
			if a.shared ~= b.shared then return a.shared end
			if a.dist ~= b.dist then return a.dist < b.dist end
			if a.q ~= b.q then return a.q < b.q end
			return a.objIndex < b.objIndex
		end)
		local distinct, seenQ = 0, {}
		for _, c in ipairs(cands) do
			if not seenQ[c.q] then seenQ[c.q] = true distinct = distinct + 1 end
		end
		local perQ, picked = {}, {}
		local cap = distinct > 1 and 2 or G.CAMP_MAX
		for _, c in ipairs(cands) do
			local n = perQ[c.q] or 0
			if n < cap then
				perQ[c.q] = n + 1
				picked[#picked + 1] = c
				if #picked >= G.CAMP_MAX then break end
			end
		end
		campCacheStep, campCacheRoute, campCacheMap, campCacheSig, campCacheList = step, G.route, stepMap, openSig, picked
	end
	return true
end

-- The cached camp quests with their counts read live (a kill moves a count without a rebuild).
function G.campLive()
	if not campCacheList or #campCacheList == 0 then return EMPTY_CAMP end
	local out = {}
	for _, e in ipairs(campCacheList) do
		if inLog(e.q) then
			local objs = QL.GetQuestObjectives(e.q)
			local o = objs and objs[e.objIndex]
			if o and o.numRequired and o.numRequired > 0 then
				local have = o.numFulfilled or 0
				out[#out + 1] = {
					q = e.q, title = e.title, objIndex = e.objIndex,
					have = have, need = o.numRequired,
					done = (o.finished or have >= o.numRequired) and true or false,
					text = o.text or "", kind = o.type,
					shared = e.shared, dist = e.dist,
				}
			end
		end
	end
	return out
end

function G.campQuests(step)
	local list = G.campOverlap(step)
	if #list == 0 then return nil end
	local set = {}
	for _, c in ipairs(list) do set[c.q] = true end
	return set
end

local wovenSkip, lastWovenSkip = {}, nil
-- Is `q` already covered by an open turn-in step on `route`? The turn-in steps of each quest are
-- listed once per route, so a look costs a few steps, not the whole road.
local turnins = setmetatable({}, { __mode = "k" })
local function routeHasTurnin(route, q)
	if not (route and q) then return false end
	local by = turnins[route]
	if not by then
		by = {}
		for i, s in ipairs(route.steps) do
			if s.k == "turnin" and s.q then
				local l = by[s.q]
				if not l then l = {} by[s.q] = l end
				l[#l + 1] = i
			end
		end
		turnins[route] = by
	end
	local l = by[q]
	if l then
		for k = 1, #l do if G.todo(l[k]) then return true end end
	end
	return false
end

-- A quest that started from a thing you looted: the guide could not plan for it, so its
-- hand-in joins the route as you play. Remembered per character from when you take it until you hand it in
-- or drop it; the quest database knows most of them too.
function G.fromLoot(q, yes, giver)
	local c = NakisRoadChar
	if yes and c then
		c.looted = c.looted or {}
		c.looted[q] = true
	end
	return (c and c.looted and c.looted[q]) or (giver and giver.kind == "item") or false
end

-- Who takes a finished quest, and where: the game's own mark, else the quest book's taker.
-- -> { map, x, y } or nil, true when that is only the way there, their name, the quest's giver
function G.takerOf(q, hereMap)
	local pos, way = askClient(q, hereMap, true)
	local qi = NR.qdb and NR.qdb.get and NR.qdb.get(q)
	local t = qi and qi.taker
	if t and t.pos and (not pos or way) then pos, way = t.pos, nil end
	return pos and pos[1] and pos or nil, way, t and t.name, qi and qi.giver
end
-- The finished quests in your log that this route does not hand in itself (`all`: those too, and the ones
-- you set aside): for _, q, title in G.eachFinished(all) do. (An iterator, not a call with a function: it
-- runs at every look at the log, and a function made each time is 40 KB a minute.)
local function nextFinished(all, k)
	local trip = NakisRoadChar and NakisRoadChar.handTrip
	local picked = trip and trip.q                       -- a short hop (Trip.lua): its own quests, also ones the route hands in later
	for i = k + 1, QL.GetNumQuestLogEntries and QL.GetInfo and QL.IsComplete and QL.GetNumQuestLogEntries() or 0 do
		local info = QL.GetInfo(i)
		local q = info and not info.isHeader and not info.isHidden and info.questID
		if q and QL.IsComplete(q) and not handedIn(q) and (all or not wovenSkip[q] and (picked and picked[q] or not routeHasTurnin(G.route, q))) then
			return i, q, info.title and info.title ~= "" and info.title or QL.GetTitleForQuestID and QL.GetTitleForQuestID(q) or "Quest " .. q
		end
	end
end
function G.eachFinished(all) return nextFinished, all or false, 0 end
function G.setAsideNow(q) return wovenSkip[q] or false end      -- (you passed its hand-in over by hand)

-- Finished quests in your quest log that are not handled by an open turn-in on the current route:
-- One you looted: also when it is only a little off the way to your next step (G.LOOT_WAY).
-- Layer 2: nearby (<= WOVEN_NEAR), arriving at the same hub (<= WOVEN_HUB while <= WOVEN_APPROACH),
--          or in the same city you are currently in.
-- Layer 3: the ones further off, nearest first: only once this zone is done, or on a hand-in trip you said
--          yes to (Trip.lua). The guide never sets off on one by itself.
--
local function pickWoven(here, hc, hx, hy, baseStep, baseD, zoneDone)
	local world = NR.travel and NR.travel.world
	local trip = NakisRoadChar.handTrip
	local bc, bx, by
	if baseStep and not baseStep.gap and world then
		local bp = G.posOf(baseStep)
		if bp then bc, bx, by = world(bp[1], bp[2], bp[3]) end
	end
	local hereMap = here and here[1]
	local near, far, kept
	local waits = 0
	for _, q, title in G.eachFinished() do
		local pos, way, taker, giver = G.takerOf(q, hereMap)
		local d, hubD, tc, tx, ty
		if world and pos then tc, tx, ty = world(pos[1], pos[2], pos[3]) end
		if tc then
			if hc and tc == hc then d = math.sqrt((tx - hx) ^ 2 + (ty - hy) ^ 2) end
			if bc and tc == bc then hubD = math.sqrt((tx - bx) ^ 2 + (ty - by) ^ 2) end
		end
		local nearOk = d and d <= G.WOVEN_NEAR and (not baseD or (d < baseD and baseD - d >= G.NEARBY_SAVE))
		local hubOk = hubD and hubD <= G.WOVEN_HUB and d and d <= G.WOVEN_APPROACH
		local cityOk = pos and NR.city and hereMap and pos[1] == hereMap
		local lootOk = d and hubD and baseD and G.fromLoot(q, nil, giver)
			and d + hubD - baseD <= (G.woven and G.woven.q == q and G.LOOT_HOLD or G.LOOT_WAY)
		if (nearOk or hubOk or cityOk or lootOk) and not way then      -- (a waypoint is a gate or a bend: nobody stands there)
			d = d or 0
			if not near or d < near.d then near = { q = q, title = title, taker = taker, pos = pos, d = d, way = not (nearOk or hubOk or cityOk) } end
		elseif pos and (zoneDone or trip and tc == trip.c and (not trip.q or trip.q[q])) then
			waits = waits + 1
			local one = { q = q, title = title, taker = taker, pos = pos, d = d or 1e9 }
			if not far or one.d < far.d then far = one end
			if G.woven and G.woven.far and G.woven.q == q then kept = one end      -- the one you are on your way to stays
		end
	end
	local one = near or kept or far
	if not one then return nil end
	return { k = "turnin", q = one.q, text = (one.taker and "Turn in %s to %s" or "Turn in %s"):format(one.title, one.taker), pos = one.pos, woven = true, far = one ~= near or nil },
		(one ~= near and (waits > 1 and "Ready to hand in: %s (%d waiting)." or "Ready to hand in: %s.")
			or one.way and "A little off your way: hand in %s." or "You can hand in %s right here."):format(one.title, waits)
end

local function open(step)
	if not step.q then return false end
	if not inLog(step.q) then return step.k == "turnin" and G.inHand(step.q) end
	if step.k == "do" then return true end
	return step.k == "turnin" and objectivesDone(step.q)
end

-- A pickup you could take this minute: high enough, and nothing before it still owed.
local function pickupReady(step)
	if step.k ~= "accept" or not step.q then return false end
	if (step.min or 1) > (UnitLevel("player") or 1) then return false end
	local h = handOf(step.q)
	if h and not holds(h) then return false end
	if step.pre then
		local owed = false
		for _, p in ipairs(step.pre) do
			local pa = about(p)
			if step.preAny and handedIn(p) then
				return true                                   -- one way in is done
			elseif pa and pa.bc and (questSkipped(p) or G.paceCut(p)) then
				-- a lead-in you passed over, or one this route never sends you for (handed out in
				-- another zone): what follows is offered without it (Sigil of Strom)
			elseif pa and not handedIn(p) then
				if not step.preAny then return false end
				if not G.classCut(pa) then owed = true end    -- a way in this road still has for you
			end
			-- (a way in another class takes, or one not on this road, is no way in for you: Vile
			-- Familiars for warlocks is not the troll road's, and the Medallion waits on yours)
		end
		if owed then return false end
	end
	return true
end

G.pickupReady = pickupReady
G.clientSpot = askClient   -- where the game itself puts a quest's next objective or hand-in

local function away(step, here, hc, hx, hy)
	local p = G.posOf(step)
	if not (p and here) then return end
	local c, x, y = NR.travel.world(p[1], p[2], p[3])
	if c ~= hc or not x then return end
	return math.sqrt((x - hx) ^ 2 + (y - hy) ^ 2)
end

-- On your way. The look-ahead only weighs the next few steps; past those the road used
-- to notice nothing but a finished hand-in. Walked on every road by route/roadwalk.py, that left
-- trips back for a pickup the giver would already have given you, or for a camp of a quest
-- already in your log, while you stood next to it or walked straight past it. So: anything
-- open to you this minute, however far down the road, comes first when it stands where you are
-- or adds no more than G.ONWAY yards to the way to your next step, and only when taking it now
-- really shortens the road: its own place on the road has to lose a walk by it. (A camp the road
-- comes back to anyway, for quests you don't hold yet, is left for then: one fight, not two.)
-- Never work above your level, an escort, an elite, a drop, or a pickup into a log that is
-- filling up. /ember order, and a hand-in you clicked in the Waiting footer, switch it off.
-- The spots weighed in one look are kept flat in these lists and written over: nothing new made.
local wayI, wayD, wayX, wayY, wayK, wayA = {}, {}, {}, {}, {}, {}
local waySeen, wayLook = {}, 0      -- [quest] = the look that last met it: its first open step only, no table per look
local wayMine = {}                  -- [quest] = the look that found it in your log: its other places to work count too
local wayP = {}                     -- the stop is such another place, not its quest's first open step
-- Will the card know by itself when this place is done? Yes when the quest has one line (either
-- place is the same work), when the step's words name a line in your log, or when play has tied
-- the spot to one. If not, the place waits its turn: pulled forward it would sit on the card,
-- done and unticked (Blood Tithe on Zephras: "Alvarion Windfield" against the log's "Listen to
-- Alvarion Windfield's Story"). Asked for the stop about to be picked only: the game makes a
-- new list for every ask.
local function partTold(step)
	local objs = QL.GetQuestObjectives and QL.GetQuestObjectives(step.q)
	if not objs or #objs < 2 then return true end
	if G.partOf(step) then return true end
	local labels = labelsOf(step)
	if not labels then return false end
	for name in labels:gmatch("[^,]+") do
		for _, o in ipairs(objs) do if objName(o.en or o.text) == objName(name) then return true end end
	end
	return false
end
local function heldCount()
	if not QL.GetNumQuestLogEntries then return 0 end
	local entries, quests = QL.GetNumQuestLogEntries()
	return quests or entries or 0
end
function G.logCap() return QL.GetMaxNumQuestsCanAccept and QL.GetMaxNumQuestsCanAccept() or MAX_QUESTS or G.LOG_CAP end
function G.logFull() return heldCount() >= G.logCap() end
-- A pickup taken now rides in your log until the road reaches its place. Is there room all the
-- way? The road's own pickups and hand-ins from seq[from] up to seq[to] are counted through,
-- starting from what you hold now. (Asked only for a pickup that already stands on your way.)
local riding = {}
local function roomUntil(seq, steps, from, to)
	for q in pairs(riding) do riding[q] = nil end
	local held = heldCount()
	local peak = held
	for k = from, to - 1 do
		local i = seq[k]
		local s = steps[i]
		if s.q and G.todo(i) then
			if s.k == "accept" then
				riding[s.q] = true
				held = held + 1
				if held > peak then peak = held end
			elseif s.k == "turnin" and (riding[s.q] or inLog(s.q)) then
				held = held - 1
			end
		end
	end
	return peak + 1 <= G.logCap() - G.LOG_SPARE
end
-- Yards the road's own walk loses when the stop at seq[k] is taken out of its place: the way
-- there from the stop before it and on to the stop after it, less the straight way between
-- those two. Stops that would be done in the same visit (the same quest's, or open to you now,
-- within G.NEARBY yards) are looked past; a stop on another continent ends the look.
local function tripSaved(seq, steps, k, lo, best, cq, cx, cy, hc, tx, ty)
	local px, py, nx, ny = tx, ty, nil, nil
	local near = G.NEARBY * G.NEARBY
	for dir = -1, 1, 2 do
		local last = dir < 0 and lo or #seq
		for j = k + dir, last, dir do
			local i = seq[j]
			if i ~= best and G.todo(i) then
				local s = steps[i]
				local p = G.posOf(s)
				if p then
					local c, x, y = NR.travel.world(p[1], p[2], p[3])
					if c ~= hc or not x then
						if dir < 0 then return 0 end              -- the road gets there from over the sea: no telling
						break
					end
					local along = (x - cx) ^ 2 + (y - cy) ^ 2 <= near and s.q
						and (s.q == cq or (s.k == "accept" and pickupReady(s)) or open(s))
					if not along then
						if dir < 0 then px, py = x, y else nx, ny = x, y end
						break
					end
				end
			end
		end
	end
	local toIt = math.sqrt((px - cx) ^ 2 + (py - cy) ^ 2)
	if not nx then return toIt end
	return toIt + math.sqrt((nx - cx) ^ 2 + (ny - cy) ^ 2) - math.sqrt((nx - px) ^ 2 + (ny - py) ^ 2)
end
local function onWayFits(route, s, level)
	if s.k == "turnin" then return true end                    -- finished: handing it in is never the hard part
	if s.danger or isEscort(route, s.q) then return false end  -- (an escort sets off the moment you take it)
	if s.k == "accept" then return not s.drop and not s.use and pickupReady(s) end   -- an elite's quest may ride along; its fight may not
	if s.elite then return false end
	local ql = G.qlevel(s.q)
	return not (ql and ql > level + G.ONWAY_ABOVE)
end

-- Finds the step to do now. Returns true if it moved.
-- "Never stranded": nothing in this zone fits your level (the road reached a "nothing is open
-- until level N" note, or its end). One quiet line points at the zone with the most quests
-- you can take right now. No pop-up, and it says so once per level, not every refresh.
function G.stranded()
	local route, c = G.route, NakisRoadChar
	if not (route and NR.picker and G.index) or NR.sixty.view() then return nil end      -- (at 60 the list is what comes after)
	local cur = route.steps[G.index]
	if cur and not cur.gap then return nil end
	-- the zone the Guides page puts first; where none is weighed, the one with the most to pick up
	for _, z in ipairs(NR.road and NR.road.zones() or {}) do
		if not z.here and z.open then return { key = z.key, name = z.name, n = z.open } end
	end
	local level = UnitLevel and UnitLevel("player") or 1
	local best
	for _, e in ipairs(NR.picker.list()) do
		if e.key ~= c.route and e.hi >= level then
			local n = NR.road and NR.road.open(e.key, level) or 0     -- the road's own count of what you can take now
			if n >= 3 and (not best or n > best.n) then best = { key = e.key, name = e.name, n = n } end
		end
	end
	return best
end

-- The road to offer when there is no guide for where you stand (or nothing fits yet): the one
-- whose first quest you can take now is nearest to you, with how many it has open.
--   -> { key, name, n, label = "Feralas, 12 quests" } and NR.picker.set(key) takes it; or nil.
-- Worked out when asked (the card draws it once), never per frame.
function G.nearestRoad()
	if not NR.picker then return nil end
	local level = UnitLevel and UnitLevel("player") or 1
	local here = NR.travel and NR.travel.here()
	local hc, hx, hy
	if here then hc, hx, hy = NR.travel.world(here[1], here[2], here[3]) end
	local best
	for _, e in ipairs(NR.picker.list()) do
		local route = NR.routes[e.key]
		local n, first = 0, nil
		if e.hi >= level then
			n = NR.road and NR.road.open(e.key, level) or 0          -- the road's own count of what you can take now
			if n > 0 then
				for _, st in ipairs(route.steps) do
					if st.k == "accept" and st.q and (st.min or 1) <= level and not handedIn(st.q) and not inLog(st.q) then
						first = st.pos
						break
					end
				end
			end
		end
		if n >= 1 then
			local d = 1e9
			if first and hc then
				local fc, fx, fy = NR.travel.world(first[1], first[2], first[3])
				if fc == hc then d = math.sqrt((fx - hx) ^ 2 + (fy - hy) ^ 2) elseif fc then d = 1e8 end
			end
			if not best or d < best.d or (d == best.d and n > best.n) then
				best = { key = e.key, name = e.name, n = n, d = d }
			end
		end
	end
	if best then best.label = best.name .. ", " .. G.quests(best.n) end
	return best
end

-- said: how many notes there were when it was first asked (its guides were opened since); new: the card had yet to turn to this step then
function G.checkStranded(said, new)
	local c = NakisRoadChar
	local level = UnitLevel and UnitLevel("player") or 1
	local stamp = tostring(c.route) .. ":" .. level
	if G.strandedFor == stamp then return end
	local cur = G.route and G.route.steps[G.index]
	if cur and not cur.gap then G.strandedFor = nil return end    -- the common case: nothing to work out
	G.strandedFor = stamp                                          -- once per route and level, hint or none
	-- (it counts in every guide of your level and up: the folded ones are opened first, one in a frame)
	local shut = {}
	if box and NR.picker and NR.road and not said then
		for _, e in ipairs(NR.picker.list()) do
			local r = NR.routes[e.key]
			if rawget(r, "steps") == nil and (NR.road.near(r, level) or e.hi >= level and not NR.road.above(r, level)) then shut[#shut + 1] = r end
		end
	end
	if #shut > 1 then
		local notes, turning = G.whyAt or 0, NR.window and NR.window.lastStep ~= G.current()
		box.warm(shut, "steps", function() if G.strandedFor == stamp then NR.road.zones() end end)      -- (weighed in one frame, said in the next)
		box.warm({}, "steps", function() if G.strandedFor == stamp then G.strandedFor = nil G.checkStranded(notes, turning) end end)
		return
	end
	local hint = G.stranded()
	G.strandedHint = hint
	if not hint then return end
	hint.label = hint.name .. ", " .. G.quests(hint.n)    -- the card can draw this as a button: NR.picker.set(hint.key)
	if said and said ~= (G.whyAt or 0) then return end          -- (something newer was said meanwhile: that one stays)
	G.note(("Try %s instead. It has %s at your level. Open Guides to switch zones."):format(hint.name, G.quests(hint.n)))
	-- (the card has turned to this step meanwhile: the note came with it, and goes with it. In a fight the card is still a step behind: it gets both after it)
	local W = said and NR.window
	if W and W.draw and W.lastStep == G.current() then
		if new then W.whySeen = G.whyAt end
		W.draw()
	end
end

local mineOn      -- the route Just your quests found something of yours on: once that is done, it says so
function G.refresh()
	if G.waitingDirty then G.waitingDirty() end      -- the step may have changed: the waiting count is worked out again
	local route = G.route
	if not route then return false end
	G.forget()
	keepAnswers(true)
	local steps = route.steps
	local seq = G.plan or G.identity(#steps)
	local at = #steps + 1
	for k = 1, #seq do
		if G.todo(seq[k]) then
			at = seq[k]
			break
		end
	end
	if at > #steps and NakisRoadChar.mine then
		-- Just your quests, and none of yours is on this road: the whole road again, never a blank card
		local done = mineOn == route
		NakisRoadChar.mine, mineOn = nil, nil
		G.dropPlan()
		G.forget()
		keepAnswers(false)
		local moved = G.refresh()
		-- said after the look, so a quest passed over on the way back in doesn't talk over it
		G.note(done and "All your quests here are done. Back to the whole route." or "None of your quests are on this route. Showing all of it.")
		if G.onChange then G.onChange() end
		return moved
	end
	if NakisRoadChar.mine then mineOn = route end
	-- The zone is done but for what waits behind an errand far off (G.leadFar): now that errand is next.
	if at > #steps then
		local n = G.openLeads()
		if n then
			G.dropPlan()
			G.refresh()
			local s = G.current()
			local info = s and s.pos and C_Map.GetMapInfo and C_Map.GetMapInfo(s.pos[1])
			G.note(("%s has %d more quests after a stop in %s."):format(route.name or "This guide", n, info and info.name or "another city"))
			if G.onChange then G.onChange() end
			return true
		end
	end
	-- A step that was shut when the plan was made (a pace leaving it out until you took the quest
	-- before it, a giver's rep, a choice between two) and has opened since stands in front of the
	-- whole plan, before even the hand-in it waits on (found by route/roadwalk.py: The Angry
	-- Scytheclaws ahead of Echeyakee's hand-in). Plan again with it in its place, saying nothing.
	if G.plan and G.planned and at <= #steps and not G.planned[at] then
		G.plan, G.planAt, G.planned = nil, nil, nil
		G.replan("opened")
		-- (a plan that leaves it out once more would be made again for ever, and the game would hang)
		if G.planned and not G.planned[at] then G.plan, G.planAt, G.planned = nil, nil, nil end
		return G.refresh()
	end
	G.base = at   -- the plan's own next step, whatever the short look-ahead picks
	local here = NR.travel and NR.travel.here()
	local hc, hx, hy
	if here then hc, hx, hy = NR.travel.world(here[1], here[2], here[3]) end
	G.lookC, G.lookX, G.lookY = hc, hx, hy      -- where this look was taken (G.rideLook)
	local base = at <= #steps and hc and not steps[at].gap and away(steps[at], here, hc, hx, hy) or nil      -- (a note's camp is no stop of the route)
	local promoted = false
	-- a turn-in picked by a click on the Waiting footer stays until it is handed in, set aside or gone
	-- from the log: quest events arrive all the time and must not quietly drop it
	local clicked = G.woven and G.woven.picked and not handedIn(G.woven.q) and not wovenSkip[G.woven.q] and inLog(G.woven.q)
	local lookAt, lookD = at, base      -- where the short look-ahead settled, before anything on your way
	if base then
		local best, bestD = at, base
		local seen, n = { [steps[at].q or 0] = true }, 0
		local onWay
		local nWay = 0
		-- the road's own order was asked for, or you clicked a hand-in to walk to: nothing is pulled forward
		local wayOn = NR.opt("replan") and not G.pinned and not clicked and not NakisRoadChar.handTrip   -- (nor into a hand-in trip)
		wayLook = wayLook + 1
		if steps[at].q then
			waySeen[steps[at].q] = wayLook
			if wayOn and steps[at].k == "do" and inLog(steps[at].q) then wayMine[steps[at].q] = wayLook end
		end
		-- (with no plan, Speed and Balanced walk the steps in their own order: the step's place in
		-- that order, not its number. Its number started the look in the wrong place; roadwalk.py)
		local from = (G.planAt and G.planAt[at] or route.rank and route.rank[at] or at) + 1
		for k = from, #seq do
			local i = seq[k]
			local s = steps[i]
			if G.todo(i) then
				n = n + 1
				local first = wayOn and s.q and waySeen[s.q] ~= wayLook
				if n <= G.LOOKAHEAD then
					-- the first open step of each quest only: never a hand-in before its objectives
					if s.q and not seen[s.q] then
						seen[s.q] = true
						if open(s) then
							local d = away(s, here, hc, hx, hy)
							if d and d < bestD * G.CLOSER and base - d >= G.MIN_SAVE then best, bestD, onWay = i, d, nil
							-- a finished quest whose taker you are all but standing on: hand it in now
							elseif d and s.k == "turnin" and d <= G.NEARBY and d < bestD and base - d >= G.NEARBY_SAVE then best, bestD, onWay = i, d, s end
						elseif pickupReady(s) and not s.drop then   -- a drop is no pickup you stand on: its foe may walk off (The Runed Scroll)
							-- a pickup you are all but standing on: take it now, not on the way back
							local d = away(s, here, hc, hx, hy)
							if d and d <= G.NEARBY and d < bestD and base - d >= G.NEARBY_SAVE then best, bestD, onWay = i, d, s end
						end
					end
				elseif s.k == "turnin" and s.q and not seen[s.q] and open(s) then
					-- Layer 1: finished on-route turn-ins beyond G.LOOKAHEAD still promote when you are right there
					seen[s.q] = true
					local d = away(s, here, hc, hx, hy)
					if d and d < bestD * G.CLOSER and base - d >= G.MIN_SAVE then best, bestD, onWay = i, d, s
					elseif d and d <= G.NEARBY and d < bestD and base - d >= G.NEARBY_SAVE then best, bestD, onWay = i, d, s end
				end
				-- on your way: the first open step of each quest, wherever it sits on the route, and
				-- every other place to work of a quest in your log. (A quest with two places only had
				-- its first weighed: the second was walked past and walked back to: more than
				-- half of the trips back still left.) Its hand-in stays behind the work.
				local held = false
				if first then
					waySeen[s.q] = wayLook
					held = s.k ~= "accept" and (inLog(s.q) or s.k == "turnin" and open(s))
					if held then wayMine[s.q] = wayLook end
				elseif wayOn and s.k == "do" and s.q and (s.work == "kill" or s.work == "collect") and not s.first then
					-- (only a place to fight or gather. One to use something at, to reach or to talk at
					-- may need what the place before it gives: collect here, then use it there, as in Augustus'
					-- Receipt Book and Rite of Vision. Those keep their turn.)
					held = wayMine[s.q] == wayLook
				end
				if first or held then
					if (s.k == "accept" or held) and (s.k ~= "turnin" or open(s)) then
						local p = G.posOf(s)
						local c, x, y
						if p then c, x, y = NR.travel.world(p[1], p[2], p[3]) end
						if x and c == hc then
							local d = math.sqrt((x - hx) ^ 2 + (y - hy) ^ 2)
							if d < base then
								nWay = nWay + 1
								wayI[nWay], wayD[nWay], wayX[nWay], wayY[nWay], wayK[nWay], wayP[nWay] = i, d, x, y, k, not first
							end
						end
					end
				end
			end
		end
		-- You are at work: the step in front of you stays while you are within its place, whichever way the
		-- last kill drew you. Another camp is weighed again once this one is done or left behind (or
		-- the arrow swings between two camps kill by kill). A person you are standing beside still goes first.
		local cur = G.index and steps[G.index]
		local busy = false
		if cur and cur.k == "do" and cur.q and wayOn and G.left and inLog(cur.q) and G.todo(G.index) then
			local d = away(cur, here, hc, hx, hy)
			if d and d <= G.AT_WORK and not (onWay and best ~= G.index and onWay.k ~= "do") then
				best, bestD, onWay, busy = G.index, d, nil, true
			end
		end
		lookAt, lookD = best, bestD
		local wayPick
		local tp = nWay > 0 and G.posOf(steps[best])
		local tc, tx, ty
		if tp then tc, tx, ty = NR.travel.world(tp[1], tp[2], tp[3]) end
		if tx and tc == hc then
			-- measured against the step the look-ahead settled on. First the cheap tests, how far, how
			-- far round and whether it is yours to do now: the stops that pass are kept at the front
			-- of the lists
			local level = UnitLevel and UnitLevel("player") or 1
			local m = 0
			for c = 1, nWay do
				local i, d = wayI[c], wayD[c]
				if i ~= best and d < bestD and not (busy and steps[i].k == "do") then
					local add = d + math.sqrt((wayX[c] - tx) ^ 2 + (wayY[c] - ty) ^ 2) - bestD
					-- (the one the card points at already stays unless it has stopped paying)
					if ((d <= G.NEARBY and bestD - d >= G.NEARBY_SAVE) or add <= (i == G.onWayAt and G.ONWAY_HOLD or G.ONWAY))
						and onWayFits(route, steps[i], level) then
						m = m + 1
						wayI[m], wayD[m], wayX[m], wayY[m], wayK[m], wayA[m], wayP[m] = i, d, wayX[c], wayY[c], wayK[c], add, wayP[c]
					end
				end
			end
			-- Then the closer look, nearest first, and the first that fits is it. That look walks the
			-- road (log room, the trip saved), so only the nearest few get one, however many stand open
			-- (250 open pickups on a made-up road cost 25 ms a look).
			local pickD
			for _ = 1, math.min(m, G.ONWAY_TRIES) do
				local c
				for k = 1, m do if wayD[k] and (not c or wayD[k] < wayD[c]) then c = k end end
				local i, d = wayI[c], wayD[c]
				wayD[c] = false
				local kept = i == G.onWayAt
				local beside = d <= G.NEARBY and bestD - d >= G.NEARBY_SAVE
				if (steps[i].k ~= "accept" or roomUntil(seq, steps, from - 1, wayK[c]))
					-- a giver or taker you are all but standing on is taken as the look-ahead takes one;
					-- a fight, or anything further off, has to pay for itself
					and ((beside and steps[i].k ~= "do")
						or tripSaved(seq, steps, wayK[c], from - 1, best, steps[i].q, wayX[c], wayY[c], hc, tx, ty) - wayA[c] >= (kept and 0 or G.ONWAY_SAVE))
					and (not wayP[c] or partTold(steps[i])) then
					wayPick, pickD = i, d
					break
				end
			end
			if wayPick then best, bestD, onWay = wayPick, pickD, steps[wayPick] end
		end
		G.onWayAt = wayPick
		if onWay and best ~= G.index and not NakisRoadChar.handTrip then
			G.note((bestD > G.NEARBY and "This one is on your way, so I put it first." or onWay.k == "turnin" and "You can hand in %s right here." or "This one is right here, so I put it first."):format(titleOf(onWay)))
		end
		promoted = lookAt ~= at       -- (a stop on your way is no reason to pass a hand-in you are standing on)
		at = best
		if at ~= lookAt then lookD = bestD end
		-- far from where the plan wants you, and you've moved since it was made: make it again
		-- (not on a look taken only because you ride: a new plan every few hundred yards would pull you about)
		if not G.riding and G.replanFar(hx, hy, bestD) then return G.refresh() end
	end
	local prevWovenQ = G.woven and G.woven.q or nil
	local newWoven, wovenNote
	if not promoted or NakisRoadChar.handTrip then
		newWoven, wovenNote = pickWoven(here, hc, hx, hy, at <= #steps and steps[at] or nil, lookD, at > #steps)
		if NakisRoadChar.handTrip and G.tripLook then G.tripLook(newWoven) end      -- (the last one is handed in: the trip is over)
	end
	if not newWoven and not promoted and clicked then newWoven = G.woven end
	local newWovenQ = newWoven and newWoven.q or nil
	if at == G.index and prevWovenQ == newWovenQ and G.left then keepAnswers(false) return false end
	G.index = at
	G.woven = newWoven
	if newWoven and newWovenQ ~= prevWovenQ and wovenNote then G.note(wovenNote) end
	G.checkStranded()
	local cur = steps[at]
	if G.unfinished(cur) then
		-- how did we get here? kept so the next look at the saved file can say
		local odd = NakisRoadChar.odd or {}
		NakisRoadChar.odd = odd
		if not odd[cur.q] then
			local notes = {}
			for i, s in ipairs(steps) do
				if s.q == cur.q and s.k == "do" then
					notes[#notes + 1] = ("do %d: %s%s"):format(i, NakisRoadChar.skipped[i] and "skipped " or "", G.stepDone(s) and "done" or "open")
				end
			end
			odd[cur.q] = { step = at, version = NR.version, dos = #notes > 0 and table.concat(notes, "; ") or "no do step on the route" }
		end
		G.note(("%s isn't finished yet: do what's left, then hand it in."):format(titleOf(cur)))
	end
	-- steps still to do, for the window's count: worked out only when the step changes
	-- (and of each kind: pick-ups, the work, hand-ins take you different times; Window.lua W.eta)
	local left, kinds = 0, G.leftKinds or {}
	for k in pairs(kinds) do kinds[k] = 0 end
	for i = 1, #steps do
		if G.todo(i) then
			left = left + 1
			local k = steps[i].k or "other"
			kinds[k] = (kinds[k] or 0) + 1
		end
	end
	keepAnswers(false)
	G.left, G.leftKinds = left, kinds
	if NR.learn then NR.learn.shownAt = GetTime and GetTime() or nil end
	if G.onChange then G.onChange() end
	return true
end

-- ---------------------------------------------------------------- the planner
-- The route's order is a plan made at your desk. Out in the world you take a flight to the
-- far side, pick up something off-route, or hearth home. Then the rest of the zone is
-- planned again from where you stand, by the same rules the route was built with:
-- hand-ins first, near before far, nothing above your level, a quest's chain in order,
-- objectives before their hand-in. It runs only at those moments, never per frame.
-- The road stays the backbone.
-- A road you
-- haven't begun starts at its start, after what lies on your way to it. A level gained or a quest picked up off the road
-- changes nothing while you walk the road (it already plans your levels); it re-makes
-- only a plan made away from it. A plan pays for each yard of road it skips ahead, and it
-- replaces the road only when it walks less. Tried on every road and pace, with a hearth
-- home midway: the old plan jumped 20+ steps ahead of the road 1,000 to 2,200 times per
-- pace and sent you into 64 to 94 fights five or more levels above you; this one jumps
-- 0 to 14 times, next to no such fights, and walks 1 to 2% less than the road.
G.FAR = 700           -- yards: the plan's next step this far away ...
G.MOVED = 400         -- ... and you've moved this far since the last plan: plan again
G.TURNIN = 0.7        -- hand-ins weigh less: finishing beats starting
G.OTHER = 1e6         -- another continent: last
G.HARD = 400          -- yards of penalty per level a quest is above you (beyond 2)
G.AHEAD = 0.5         -- yards of penalty per yard of road a plan skips ahead
G.PLAN_SAVE = 150     -- a plan takes over from the road only when it walks this much less
G.ENTRY = 150         -- yards the way in to a road not begun may grow for what lies along it

G.WHY = {
	landed = "You landed. Here's where to go next.",
	arrived = "New area. Here's where to go next.",
	["off-route"] = "Picked up a quest off the route. Here's where to go next.",
	far = "That next stop was far away, so here's a closer one.",
	asked = "Planned the rest of the zone from here.",
	mine = "Just your quests: nearest first from here.",
}

-- Just your quests: one tap and the card walks only the
-- quests in your log, nearest first from where you stand, with no new pickups. Kept with the
-- character until you tap it off; the While-you're-here box says it is on and turns it off.
function G.mine() return NakisRoadChar and NakisRoadChar.mine or false end
function G.setMine(on)
	local c = NakisRoadChar
	if not c then return end
	c.mine = on and true or nil
	c.ownAsked, c.handTrip = true, nil
	G.pinned = nil
	G.dropPlan()
	G.forget()
	if on then G.replan("mine") end
	G.left = nil
	G.refresh()
	-- (none of yours on this route: the refresh has turned it off again, and said why)
	if c.mine or not on then G.note(on and G.WHY.mine or "Showing the whole route again.") end
	if NR.window then NR.window.lastStep, NR.window.lastLeft = nil, nil end      -- (the step it stood on was passed over, not done: no tick)
	if NR.near and NR.near.update then NR.near.update() end
	if NR.window and NR.window.draw then NR.window.draw() end
end
-- How many of your quests are left on this road: worked out once per refresh.
function G.mineLeft()
	if mineLeft then return mineLeft end
	local route, seen, n = G.route, {}, 0
	for i, s in ipairs(route and route.steps or {}) do
		if s.q and not seen[s.q] and G.todo(i) then seen[s.q], n = true, n + 1 end
	end
	mineLeft = n
	return n
end
function G.mineWords()
	local n = G.mineLeft()
	if n == 0 then return "None left in this zone" end
	return n == 1 and "1 quest left here, nearest first" or ("%d quests left here, nearest first"):format(n)
end
-- The offer, once per character: for who comes to us with a full log, many of its quests on this road (never for
-- quests the guide itself gave you). -> words or nil
G.OWN_MIN = 10
function G.ownOffer()
	local c, route = NakisRoadChar, G.route
	if not (c and route and (c.came or c.came == nil and NR.forUs())) or c.mine or c.ownAsked then return nil end      -- (our own characters are older than that note)
	local seen, n = {}, 0
	for _, s in ipairs(route.steps) do
		if s.q and not seen[s.q] and inLog(s.q) and (not c.came or c.came:find("," .. s.q .. ",", 1, true)) then seen[s.q], n = true, n + 1 end
	end
	if n < G.OWN_MIN then return nil end
	return ("%d of your quests are on this route. Do these first, and no new ones for now."):format(n)
end
-- The quests in your log the first time we meet, kept as one short line, and only when they are many.
function G.meet()
	local c, key = NakisRoadChar, NR.readQuestSet() or ""
	if c.came == nil then c.came = select(2, key:gsub(",", ",")) + 1 >= G.OWN_MIN and "," .. key .. "," end
end
function G.ownKeep() if NakisRoadChar then NakisRoadChar.ownAsked = true end end

local ident = {}
function G.identity(n)
	-- Speed and Balanced walk their own road through the zone's steps (G.applyPace)
	local r = G.route
	if r and r.seq and n == #r.steps then return r.seq end
	for i = #ident + 1, n do ident[i] = i end
	for i = n + 1, #ident do ident[i] = nil end
	return ident
end

local lastPlanX, lastPlanY
function G.replanFar(hx, hy, d)
	if not NR.opt("replan") or G.pinned or not d or d < G.FAR or not hx then return false end
	if lastPlanX and math.sqrt((hx - lastPlanX) ^ 2 + (hy - lastPlanY) ^ 2) < G.MOVED then return false end
	return G.replan("far")
end

-- Have you begun this road? A step of it in its own zone done (or skipped by you). Quests
-- carried in from elsewhere, handed in on the road, don't count.
function G.begun(route)
	route = route or G.route
	local zone, skipped = route and route.zone, NakisRoadChar and NakisRoadChar.skipped or {}
	if not zone then return false end
	for i, s in ipairs(route.steps) do
		if s.q and s.pos and s.pos[1] == zone and (skipped[i] or G.stepDone(s)) then return true end
	end
	return false
end

-- Plans the rest of this route from where you are. Returns true if the plan changed.
function G.replan(why)
	local route = G.route
	local mine = NakisRoadChar and NakisRoadChar.mine
	if not route or not (NR.opt("replan") or mine) or not NR.travel then return false end
	if G.pinned and why ~= "asked" then return false end
	if (why == "level" or why == "off-route") and not G.plan then return false end
	-- Just your quests: nearest first from where you stand, the road's order no longer the backbone
	local entry = why ~= "asked" and not mine and not G.begun(route)
	local ahead = mine and 0 or G.AHEAD
	G.pinned = nil
	local here = NR.travel.here()
	if not here then return false end
	local hc, hx, hy = NR.travel.world(here[1], here[2], here[3])
	if not hx then return false end
	local steps, level = route.steps, UnitLevel("player") or 1
	-- what is left, quest by quest, in route order; notes hold their place as fences
	local queue, heads, fences, wx, wy, wc = {}, {}, {}, {}, {}, {}
	local remaining = 0
	local rank = route.rank
	local function rk(i) return rank and rank[i] or i end
	local road = G.identity(#steps)   -- this pace's road order
	-- along[i]: yards of what is left of the road up to step i
	local along, left, run, lc, lx, ly = {}, {}, 0, nil, nil, nil
	for _, i in ipairs(road) do
		local s = steps[i]
		if G.todo(i) then
			remaining = remaining + 1
			if s.q then
				local list = queue[s.q]
				if not list then list = {} queue[s.q] = list heads[#heads + 1] = s.q end
				list[#list + 1] = i
			else
				fences[#fences + 1] = i
			end
			local sp = not s.gap and G.posOf(s)
			if sp then wc[i], wx[i], wy[i] = NR.travel.world(sp[1], sp[2], sp[3]) end
			if wx[i] then
				if lc == wc[i] then run = run + math.sqrt((wx[i] - lx) ^ 2 + (wy[i] - ly) ^ 2) end
				lc, lx, ly = wc[i], wx[i], wy[i]
			end
			along[i] = run
			left[#left + 1] = i
		end
	end
	if remaining == 0 then return false end
	local plan, at, done, locked = {}, {}, {}, {}
	local px, py = hx, hy
	local mark = 0          -- how far along the road the plan has got
	local firstFence = 1
	local function ready(q, i, s)
		if fences[firstFence] and rk(i) > rk(fences[firstFence]) then return false end
		if s.k == "do" and handOf(q) then s = about(q) end      -- its work comes before its pickup: open when that would be
		if s.k ~= "accept" then return true end
		if (s.min or 1) > level then return false end
		if s.pre then
			local wait, free = false, false
			for _, p in ipairs(s.pre) do
				-- a quest before it in the chain, still on this route: its hand-in comes first; of
				-- several ways in, one handed in (or planned) opens it, one this road doesn't send
				-- you for (another class's, another road's) does not
				if queue[p] and not done[p] and not handedIn(p) then wait = true
				elseif done[p] or handedIn(p) then free = true end
			end
			if wait and not (s.preAny and free) then return false end
		end
		return true
	end
	if entry then
		-- A road not begun starts at its start, but what lies on your way there comes first.
		--
		-- Nearest first, as long as
		-- the whole way in grows by no more than G.ENTRY yards.
		local first
		for _, i in ipairs(left) do if wx[i] then first = i break end end
		if not first or wc[first] ~= hc then return false end
		local fx, fy, spent = wx[first], wy[first], 0
		local function d(ax, ay, bx, by) return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) end
		while true do
			local best, bestQ, bestD, bestAdd
			local direct = d(px, py, fx, fy)
			for _, q in ipairs(heads) do
				local i = queue[q][(at[q] or 0) + 1]
				local s = i and steps[i]
				if s and i ~= first and wx[i] and wc[i] == hc and ready(q, i, s)
					and not (s.lv and s.lv > level + 2) then
					local near, rest = d(px, py, wx[i], wy[i]), d(wx[i], wy[i], fx, fy)
					local add = near + rest - direct
					-- (what stands at the start itself keeps the road's order)
					if rest > G.ENTRY and spent + add <= G.ENTRY and (not bestD or near < bestD) then
						best, bestQ, bestD, bestAdd = i, q, near, add
					end
				end
			end
			if not best then break end
			plan[#plan + 1] = best
			spent = spent + bestAdd
			at[bestQ] = (at[bestQ] or 0) + 1
			if steps[best].k == "turnin" then done[bestQ] = true end
			px, py = wx[best], wy[best]
		end
		lastPlanX, lastPlanY = hx, hy
		if #plan == 0 then
			local had = G.plan ~= nil
			G.plan, G.planAt, G.planned, G.planWhy = nil, nil, nil, nil
			return had
		end
		local early = {}
		for _, i in ipairs(plan) do early[i] = true end
		for _, i in ipairs(left) do if not early[i] then plan[#plan + 1] = i end end
	end
	while not entry and #plan < remaining do
		local best, bestQ, bestCost
		for _, q in ipairs(heads) do
			local list = queue[q]
			local i = list[(at[q] or 0) + 1]
			if i then
				local s = steps[i]
				if ready(q, i, s) then
					local cost
					if not wx[i] then cost = 0
					elseif wc[i] ~= hc then cost = G.OTHER
					else cost = math.sqrt((wx[i] - px) ^ 2 + (wy[i] - py) ^ 2) end
					if s.k == "turnin" then cost = cost * G.TURNIN end
					if s.k == "accept" and s.lv and s.lv > level + 2 then cost = cost + (s.lv - level - 2) * G.HARD end
					-- a step further along the road than the last one planned: you'll be back for
					-- what it skips
					if along[i] > mark then cost = cost + (along[i] - mark) * ahead end
					cost = cost + rk(i) * 0.01       -- a tie keeps the road's order
					if not bestCost or cost < bestCost then best, bestQ, bestCost = i, q, cost end
				end
			end
		end
		if not best then
			-- only a fence (or a quest locked behind something off this route) is left
			local f = fences[firstFence]
			if f then
				plan[#plan + 1] = f
				firstFence = firstFence + 1
			else
				-- locked behind something off this route: the rest in route order
				local rest = {}
				for _, q in ipairs(heads) do
					local list = queue[q]
					for k = (at[q] or 0) + 1, #list do rest[#rest + 1] = list[k] end
				end
				table.sort(rest, function(a, b) return rk(a) < rk(b) end)
				for _, i in ipairs(rest) do plan[#plan + 1] = i locked[i] = true end
				break
			end
		else
			plan[#plan + 1] = best
			mark = along[best]
			at[bestQ] = (at[bestQ] or 0) + 1
			if steps[best].k == "turnin" then done[bestQ] = true end
			if wx[best] and wc[best] == hc then px, py = wx[best], wy[best] end
		end
	end
	-- the road as it is, unless the plan walks clearly less (what isn't open to you yet, the
	-- plan's tail in road order, left out of both)
	local function walk(list)
		local total, c, x, y = 0, hc, hx, hy
		for _, i in ipairs(list) do
			if wx[i] and not locked[i] then
				if c == wc[i] then total = total + math.sqrt((wx[i] - x) ^ 2 + (wy[i] - y) ^ 2) end
				c, x, y = wc[i], wx[i], wy[i]
			end
		end
		return total
	end
	lastPlanX, lastPlanY = hx, hy
	if not entry and not mine and walk(plan) > walk(left) - G.PLAN_SAVE then
		local had = G.plan ~= nil
		G.plan, G.planAt, G.planned, G.planWhy = nil, nil, nil, nil
		return had
	end
	-- the steps already behind you keep their places in front, so counts still add up. (Only this pace's own
	-- order: a step it has no place for stood in front of every plan and could never be in one, so the look
	-- began again for ever and the game hung; a paladin's tome in Elwynn)
	local full, inPlan = {}, {}
	for _, i in ipairs(plan) do inPlan[i] = true end
	for _, i in ipairs(road) do if not inPlan[i] then full[#full + 1] = i end end
	for _, i in ipairs(plan) do full[#full + 1] = i end
	G.plan, G.planAt, G.planned = full, {}, inPlan
	for k, i in ipairs(full) do G.planAt[i] = k end
	G.planWhy = why
	local said = G.WHY[why]
	if said then G.note(said) end
	return true
end

function G.dropPlan()
	G.plan, G.planAt, G.planned, lastPlanX, lastPlanY = nil, nil, nil, nil, nil
end

-- Where you are in the order you walk (`seq` of G.upcoming and the Journey): the plan's place, else the pace's own
-- order's (route.rank), else the step's number itself.
function G.placeNow()
	local base, route = G.base, G.route
	return base and (G.planAt and G.planAt[base] or route and route.rank and route.rank[base]) or base or 1
end
-- The next `max` steps after the current one, in plan order.
function G.upcoming(max)
	local out, route = {}, G.route
	if not route then return out end
	local seq = G.plan or G.identity(#route.steps)
	for k = G.placeNow(), #seq do
		local j = seq[k]
		if j ~= G.index and G.todo(j) then
			out[#out + 1] = j
			if #out >= max then break end
		end
	end
	return out
end

-- Hand-ins waiting elsewhere: finished quests in your
-- log that are not the step you are on, and the XP they hold. -> count, xp, titles
G.WAIT_MIN = 4
local waitN, waitXP, waitDirty = 0, 0, true
function G.waitingDirty() waitDirty = true end
function G.waiting(wantTitles)
	if not wantTitles and not waitDirty then return waitN, waitXP end
	if not (QL.GetNumQuestLogEntries and QL.GetInfo and QL.IsComplete) then return 0, 0, wantTitles and {} or nil end
	local cur = G.current()
	local n, xp, titles, sig = 0, 0, wantTitles and {} or nil, 0
	for k = 1, QL.GetNumQuestLogEntries() or 0 do
		local info = QL.GetInfo(k)
		local q = info and not info.isHeader and not info.isHidden and info.questID
		local done = q and QL.IsComplete(q)
		if done then sig = (sig * 31 + q) % 1e9 end
		if done and not (cur and cur.q == q) then
			n = n + 1
			if titles then titles[#titles + 1] = info.title end
			local ok, x = pcall(GetQuestLogRewardXP or function() return 0 end, q)
			if ok and type(x) == "number" then xp = xp + x end
		end
	end
	waitN, waitXP, waitDirty = n, xp, false
	G.waitSig = sig            -- which ones they are, as one number
	return n, xp, titles
end
NR.on("QUEST_LOG_UPDATE", G.waitingDirty)
NR.on("QUEST_TURNED_IN", G.waitingDirty)

function G.current()
	if G.woven then return G.woven, G.index, G.route and #G.route.steps or 0 end
	return G.route and G.route.steps[G.index], G.index, G.route and #G.route.steps or 0
end

-- Hand controls: for a step the game cannot see, or a quest you would rather leave.
-- Skips step i (the current one if not given). Skipping a pickup also sets aside every
-- quest that follows from it; the card and chat say what that costs. Undo with back.
function G.skip(i, how)
	if not i and G.woven then
		local q = G.woven.q
		wovenSkip[q] = true
		lastWovenSkip = q
		G.aside = (G.aside or 0) + 1         -- (Trip.lua counts again)
		G.note(("Skipped %s for now."):format(titleOf(G.woven)))
		if NR.learn then NR.learn.skipped(G.woven, 0, how) end      -- a ready hand-in passed over is a skip too: asked and written down
		if NR.pins and NR.pins.tripOver then NR.pins.tripOver(q) end
		G.woven = nil
		if not G.refresh() and G.onChange then G.onChange() end      -- (the same step again, but the card still showed the hand-in)
		return
	end
	i = i or G.index
	local route = G.route
	if not route or not i or i > #route.steps then return end
	local s = route.steps[i]
	NakisRoadChar.skipped[i] = true
	G.lastSkip, G.passedOn = i, true
	if NR.learn then NR.learn.skipped(s, i, how) end      -- written down with why (Learn.lua)
	if s.q and NR.pins and NR.pins.tripOver then NR.pins.tripOver(s.q) end      -- (the arrow lets go of it too)
	if s.k == "accept" and s.q then
		local lost = G.dependants(s.q)
		if #lost > 0 then
			local names, own = G.namesOf(lost, s)
			if own then table.insert(names, 1, own) end
			local more = #names > 3 and (" and %d more"):format(#names - 3) or ""
			local text = ("Skipped %s. That also skips %s%s."):format(titleOf(s), table.concat(names, ", ", 1, math.min(#names, 3)), more)
			NR.say(text .. " /ember back undoes it.")
			G.note(text)
		else
			G.note(("Skipped %s."):format(titleOf(s)))
		end
	end
	G.refresh()
	if NR.near and NR.near.update then NR.near.update() end      -- (the card asks why, right away)
end

-- "Can't get this": the step you are on asks for something the game won't give you (the giver
-- doesn't offer it, a gate you can't pass, a mob that isn't there). It sets the quest aside
-- like a skip (and what follows from it) and says so in one line.



-- On-demand: point the card and arrow at the nearest finished quest waiting in your log.
function G.weaveNearest()
	local here = NR.travel and NR.travel.here()
	local world = NR.travel and NR.travel.world
	local hc, hx, hy
	if here then hc, hx, hy = world(here[1], here[2], here[3]) end
	local best
	for _, q, title in G.eachFinished(true) do
		local pos, _, taker = G.takerOf(q, here and here[1])
		local d = 1e9
		if pos and hc and world then
			local tc, tx, ty = world(pos[1], pos[2], pos[3])
			if tc == hc then d = math.sqrt((tx - hx) ^ 2 + (ty - hy) ^ 2) elseif tc then d = 1e8 end
		end
		if pos and (not best or d < best.d) then best = { q = q, title = title, taker = taker, pos = pos, d = d } end
	end
	if not best then return false end
	wovenSkip[best.q] = nil
	if lastWovenSkip == best.q then lastWovenSkip = nil end
	G.woven = { k = "turnin", q = best.q, text = (best.taker and "Turn in %s to %s" or "Turn in %s"):format(best.title, best.taker), pos = best.pos, woven = true, picked = true }
	G.note(("Let's hand in %s first."):format(best.title))
	if G.waitingDirty then G.waitingDirty() end
	if G.onChange then G.onChange() end
	return true
end

function G.cantGet(i, why)
	if not i and G.woven then
		local title, s = titleOf(G.woven), G.woven
		local old = G.flag(s, why)
		G.skip(nil, "cantGet")
		if NR.learn then NR.learn.had(s.q, old) end
		local text = ("Skipped %s for now."):format(title)
		G.note(text)
		return text
	end
	i = i or G.index
	local route = G.route
	local s = route and i and route.steps[i]
	if not (s and s.q) then return false end
	local old = G.flag(s, why)
	-- before the pickup: set the pickup aside; already holding it: just this step
	local pickup = i
	if not inLog(s.q) then
		for k, st in ipairs(route.steps) do if st.k == "accept" and st.q == s.q then pickup = k break end end
	end
	G.skip(pickup, "cantGet")
	if NR.learn then NR.learn.had(s.q, old) end
	local text = (NR.forUs() and "Skipped %s, and saved the problem so it can be fixed." or "Skipped %s. Is the guide wrong? " .. NR.TELL):format(titleOf(about(s.q) or s))
	local p = NR.near and NR.near.pick
	if not (p and p.kind == "why") then G.note(text) end      -- (else the box under the step says it, and asks what was wrong)
	return text
end




function G.flag(s, why)

















	return false
end















function G.saveFix(kind, to, extra)




























	return nil
end

-- "The arrow points wrong": what to tell us, or (ours) saved with where you stand and where it pointed. Nothing else changes
function G.arrowOff()
	G.saveFix("arrow")
	if NR.opt("quiet") then return end
	if NR.forUs() then return NR.say("Saved, thank you! I'll fix that arrow.") end
	-- the copy for everyone: what to tell us, ready to type over
	local s = G.current and G.current()
	local at = NR.travel and NR.travel.here and NR.travel.here()
	local zone = at and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(at[1])
	local where = zone and zone.name and at[2] and (" (I stood at %.0f, %.0f in %s)"):format(at[2], at[3], zone.name) or ""
	local step = s and (s.text or titleOf(s)) or "I had no step open"
	NR.say(("Is the arrow wrong? Tell me this on CurseForge, so I can fix it: %s%s."):format((step:gsub("[%s%.]+$", "")), where))
end

function G.unskip(i)
	NakisRoadChar.skipped[i] = nil
	G.refresh()
end

function G.back()
	if NR.learn and NR.learn.undoLast() then return end      -- straight after "plans fewer": that first
	if lastWovenSkip and wovenSkip[lastWovenSkip] then
		if NR.learn then NR.learn.unskipped(lastWovenSkip) end
		wovenSkip[lastWovenSkip], lastWovenSkip = nil, nil
		G.aside = (G.aside or 0) + 1
		G.note("That quest is ready to hand in again.")
		G.refresh()
		return
	end
	local skipped = NakisRoadChar.skipped
	local batches = NakisRoadChar.leftBatches
	-- whichever came last: a step you skipped by hand since, or the low quests you skipped together
	if batches and #batches > 0 and not (G.lastSkip and skipped[G.lastSkip]) then
		local left = NakisRoadChar.left or {}
		local batch = table.remove(batches)
		for _, q in ipairs(batch) do left[q] = nil end
		NakisRoadChar.lowKept = UnitLevel and UnitLevel("player") or 1   -- and no asking again this level
		G.forget()
		G.forgetCamp()
		G.dropPlan()
		G.refresh()
		G.note(#batch == 1 and "Brought that quest back." or "Brought those quests back.")
		if NR.window and NR.window.draw then NR.window.draw() end
		return
	end
	if G.lastSkip and skipped[G.lastSkip] then   -- the one you just skipped, wherever the plan put it
		local was = G.route and G.route.steps[G.lastSkip]
		skipped[G.lastSkip], G.lastSkip = nil, nil
		if was and NR.learn then NR.learn.unskipped(was.q) end   -- (a misclick teaches nothing)
		G.note("Brought the skipped step back.")
		G.refresh()
		return
	end
	for i = (G.index or 1) - 1, 1, -1 do
		if skipped[i] then
			skipped[i] = nil
			local was = G.route and G.route.steps[i]
			if was and NR.learn then NR.learn.unskipped(was.q) end
			G.refresh()
			return
		end
	end
end

function G.reset()
	local c = NakisRoadChar
	c.skipped, c.unoffered = {}, {}
	for k in pairs(told) do told[k] = nil end
	for k in pairs(wovenSkip) do wovenSkip[k] = nil end
	lastWovenSkip, G.woven = nil, nil
	if c.route then c.skips[c.route] = c.skipped end
	G.forgetCamp()
	G.refresh()
end

NR.on("PLAYER_LOGIN", function()
	NakisRoadChar = NakisRoadChar or {}
	if not NakisRoadChar.route then C_Timer.After(5, G.meet) end      -- (your log may come a moment after you)
	G.choose()
	if G.pruneUnoffered() then G.forget() G.refresh() end
end)
NR.on("ZONE_CHANGED_NEW_AREA", function() G.forgetCamp() if NakisRoadChar then G.choose() end end)

-- What the game says is left on the current step, e.g. "4/10 Kodo Bone". Only for
-- steps that are about doing a quest's objectives; nil when there is nothing to show.
function G.progress()
	G.progressShape = ""
	local step = G.current()
	if not step or step.k ~= "do" or not step.q or not QL.GetQuestObjectives or not inLog(step.q) then return end
	local objs = QL.GetQuestObjectives(step.q)
	if not objs or #objs == 0 then return end
	local out, shape = {}, {}
	for i = 1, #objs do
		local o = objs[i]
		local text = o.text
		if not text or text == "" or text:match("^%s*%d+/%d+%s*$") then
			text = o.numRequired and ("%d/%d"):format(o.numFulfilled or 0, o.numRequired) or nil
		end
		if text then
			out[#out + 1] = (o.finished and "|cff40c040" or "|cffffffff") .. text .. "|r"
			shape[#shape + 1] = o.finished and "!" or "-"
		end
	end
	G.progressShape = table.concat(shape)
	return #out > 0 and table.concat(out, "\n") or nil
end

-- Counters the route itself carries, beside the game's objectives: items a hand-in takes
-- (bag count) and reputation goals (points). -> { {have, need, text, done} ... } or nil.
local REPNAME = { [-42000] = "Hated", [-6000] = "Hostile", [-3000] = "Unfriendly", [0] = "Neutral",
	[3000] = "Friendly", [9000] = "Honored", [21000] = "Revered", [42000] = "Exalted" }
function G.counters(step)
	if not step or step.k ~= "do" or not (step.items or step.repgoal) then return end
	local out = {}
	local one = step.items and #step.items == 1       -- (the title names it already: "Get 1 Hippogryph Egg")
	for _, it in ipairs(step.items or {}) do
		local have = NR.itemCount(it[1]) or 0
		local name = (C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(it[1]))
			or NR.itemInfo(it[1]) or step.text:match(":%s*get%s+%d+%s+(.+)$") or ("item " .. it[1])
		out[#out + 1] = { have = math.min(have, it[2]), need = it[2], done = have >= it[2],
			text = ("%d/%d %s"):format(math.min(have, it[2]), it[2], one and "in your bags" or name) }
	end
	local g = step.repgoal
	if g then
		local have = repWith(g[1])
		local goal = REPNAME[g[2]] or tostring(g[2])
		if have then
			-- the bar runs from the start of the standing you are in up to the goal
			local floor = -42000
			for at in pairs(REPNAME) do if at <= have and at > floor then floor = at end end
			if floor >= g[2] then floor = g[2] - 1 end
			out[#out + 1] = { have = have - floor, need = g[2] - floor, done = have >= g[2],
				text = have >= g[2] and ("%s reached"):format(goal) or ("%d rep to %s"):format(g[2] - have, goal) }
		else
			out[#out + 1] = { have = 0, need = 1, done = false, text = "Reach " .. goal }
		end
	end
	return #out > 0 and out or nil
end

-- Quests that share a name ("The Corrupter" is five) know which part they are.
function G.part(q)
	local a = about(q)
	return a and a.part or nil
end

-- What a step asks of you, for the hover tooltip: { title, lines = { {text, done} ... } }.
-- Reads the game's own objectives when the quest is in your log; otherwise says what the
-- route expects. Worked out only when you hover, never per frame.
function G.needs(step)
	if not step then return end
	local title = step.q and titleOf(step) or step.text
	local part = G.part(step.q)
	if part then title = title .. (" (part %d of %d)"):format(part[1], part[2]) end
	local out = { title = title, lines = {} }
	local function add(text, done) out.lines[#out.lines + 1] = { text = text, done = done and true or false } end
	if step.elite then add(("Strong enemy (elite): %s. Bring a friend, or skip it."):format(step.elite), false) end
	local objs = step.q and inLog(step.q) and QL.GetQuestObjectives and QL.GetQuestObjectives(step.q)
	if step.k == "do" then
		for _, c in ipairs(G.counters(step) or {}) do add(c.text, c.done) end
		if step.repgoal or step.items then
			-- the counters above say it all; the game's own lines follow when the quest is in the log
			for _, o in ipairs(objs or {}) do if o.type ~= "reputation" and o.text and o.text ~= "" then add(o.text, o.finished) end end
		elseif objs and #objs > 0 then
			for _, o in ipairs(objs) do
				local text = o.text
				if not text or text == "" or text:match("^%s*%d+/%d+%s*$") then
					text = o.numRequired and ("%d/%d"):format(o.numFulfilled or 0, o.numRequired) or nil
				end
				if text then add(text, o.finished) end
			end
		else
			local what = step.text:match(":%s*(.+)$")
			add(what or step.text, false)
			if step.q and not inLog(step.q) and not handOf(step.q) then add("Not in your log yet. Pick it up first.", false) end
		end
		if step.q and not inLog(step.q) and handOf(step.q) then add("This one never goes in your log. Have this in your bags and hand it straight in.", false)
		end
	elseif step.k == "turnin" then
		add("Hand in " .. (step.text:match("^Turn in%s+(.+)%s+to%s") or step.text:match("^Turn in%s+(.+)$") or "the quest"), false)
		if step.q and inLog(step.q) and not objectivesDone(step.q) then add("Finish what the quest asks for first.", false) end
	elseif step.k == "accept" and step.use then
		local item = step.thing or "the item"
		local have = (NR.itemCount(step.use) or 0) > 0
		if have then add(("Use %s to start the quest."):format(item), false)
		elseif not step.drop then add(("You get %s from the quest before it. Use it to start this one."):format(item), false)
		else add(("%s %s for %s, then use it."):format(step.loot and "Loot" or "Kill", table.concat(step.drop or { "what drops it" }, ", "), item), false) end
	elseif step.k == "accept" and step.obj then
		add("Click " .. (step.text:match("%sfrom%s+(.+)$") or "it where the arrow points") .. " to pick it up.", false)
	elseif step.k == "accept" then
		local lvl = step.q and G.qlevel(step.q)
		add("Pick it up from " .. (step.text:match("%sfrom%s+(.+)$") or "the giver") .. (lvl and (" (level %d quest)"):format(lvl) or ""), false)
		if step.min and step.min > (UnitLevel("player") or 1) then add(("Needs level %d."):format(step.min), false) end
	else
		add(step.text, false)
	end
	return out
end

-- A quest log change either moves the guide on, or may have moved a counter on the
-- step you are on: redraw for that, and only for that.
-- The game sends that event for many things that are not yours (any quest's counter, a
-- timer, the log being opened), so the redraw waits until the words on your step differ.
local counted, countedShape, countedStep
-- In a fight the card and its buttons wait, as they must; the arrow does not (the last boar fell
-- with two more on you, and it stood on the finished camp until the fight was over). When the step in
-- front of you is done the next one is found and the arrow turns to it; the rest follows after the fight.
local fought, foughtShape, foughtStep
NR.inFight("quests", function()
	local step, i = G.current()
	if not step then return end
	local over
	if G.woven then over = handedIn(step.q) else over = not G.todo(i) end
	if not over then
		if step.k ~= "do" then return end
		G.progress()
		local shape = G.progressShape or ""
		local new = foughtStep == step and shape ~= foughtShape
		foughtStep, foughtShape = step, shape
		if new and NR.arrow and NR.arrow.aim then fought = true NR.arrow.aim() end      -- one of its foes or things is done: the arrow goes to what is left
		return
	end
	local all = G.onChange
	G.onChange = nil
	local ok, moved = pcall(G.refresh)
	G.onChange = all
	if not ok then error(moved, 0) end
	if not moved then return end
	fought = true
	if NR.travel and NR.travel.update then NR.travel.update() end
	if NR.arrow and NR.arrow.aim then NR.arrow.aim() end
end)
local wasFull = false
NR.onBatch("quests", function()
	local late, full = fought, G.logFull()
	fought, foughtStep = nil, nil
	if full ~= wasFull then wasFull, late = full, true end      -- the card says when the log is full
	if G.refresh() then counted = nil return end
	if late then
		counted = nil
		if G.onChange then G.onChange() end
		return
	end
	local step = G.current()
	if step and step.k == "do" and G.onChange then
		local now = G.progress() or ""
		local shape = G.progressShape or ""          -- which objectives are done, apart from their counts
		if campCacheStep == step and campCacheList and #campCacheList > 0 and QL.GetQuestObjectives then
			for _, e in ipairs(campCacheList) do
				if inLog(e.q) then
					local objs = QL.GetQuestObjectives(e.q)
					local o = objs and objs[e.objIndex]
					if o and o.numRequired then
						now = now .. "|" .. e.q .. ":" .. e.objIndex .. ":" .. (o.numFulfilled or 0) .. (o.finished and "!" or "")
						shape = shape .. (o.finished and "!" or "-")
					end
				end
			end
		end
		if now ~= counted then
			-- only a count moved (a kill, a pick-up) and nothing finished: the card's words, the target
			-- list and an open page are all that change. A finished objective or a new step plans again.
			local light = counted ~= nil and shape == countedShape and step == countedStep and G.onCounts
			counted, countedShape, countedStep = now, shape, step
			if light then G.onCounts() else G.onChange() end
		end
	end
end)
-- Bags and reputation move the route's own counters (items to bring, rep goals) and the
-- "use the item you looted" pickup: redraw the step you are on when it has one.
-- Every loot planned the whole route again, and that
-- also threw away the maps' marks. Now only a loot that changes what the step needs plans
-- again (an item reaching its count, the item to use turning up); a count moving on is a
-- redraw of the card, as with kills.
local bagShape, bagStep
local NONE = {}
NR.onBatch("bags", function()
	local step = G.current()
	-- an item a quest wants in hand: got it, or lost it, and the guide looks again
	local c, had = NakisRoadChar, false
	for _, h in pairs(c and c.wants or NONE) do
		local now = holds(h)
		if (h.got or false) ~= now then h.got, had = now or nil, true end
	end
	if had or step and step.k == "do" and step.q and not inLog(step.q) and G.inHand(step.q) then
		G.forget()
		G.refresh()
		step = G.current()
	end
	-- a pickup that asks for items you may already carry says what you hold, so it redraws on loot too
	local brings = step and step.k == "accept" and step.q and NR.keep and NR.keep.bringsOf(step.q)
	if not (step and (step.items or step.use or brings)) then bagStep = nil return end
	local shape = ""
	for _, it in ipairs(step.items or NONE) do shape = shape .. ((NR.itemCount(it[1]) or 0) >= it[2] and "!" or "-") end
	if step.use then shape = shape .. ((NR.itemCount(step.use) or 0) > 0 and "u" or "-") end
	for _, id in ipairs(type(brings) == "table" and brings or NONE) do shape = shape .. ((NR.itemCount(id) or 0) > 0 and "b" or "-") end
	if bagStep == step and shape == bagShape and G.onCounts then
		G.onCounts()
	else
		bagStep, bagShape = step, shape
		if G.onChange then G.onChange() end
	end
	if NR.buttons and NR.buttons.apply then NR.buttons.apply() end
end)






G.HANDIN_OFF = 60   -- yards between you and the step's spot before it counts as elsewhere
local function noticeHandIn(q)

















end
G.noticeHandIn = noticeHandIn

local function lootDone(q)
	if q and NakisRoadChar and NakisRoadChar.looted then NakisRoadChar.looted[q] = nil end
end
NR.on("QUEST_REMOVED", lootDone)
NR.on("QUEST_TURNED_IN", function(q)
	if q then pcall(noticeHandIn, q) end
	lootDone(q)
	if q and NakisRoadChar and NakisRoadChar.wants then NakisRoadChar.wants[q] = nil end
	if q then turnedIn[q] = true end   -- the completed flag can lag the event by a moment
	G.refresh()
end)

-- Talking to a giver shows what they will give you. A route quest from this giver that
-- isn't on offer (and you are high enough for it) is closed to you: rep, a choice made
-- long ago, or a quest the game already counts as done without telling us.
local function npcId()
	local guid = UnitGUID and UnitGUID("npc")
	local id = guid and not (issecretvalue and issecretvalue(guid)) and guid:match("^%a+%-%d+%-%d+%-%d+%-%d+%-(%d+)")
	return tonumber(id)
end

local learned = false   -- set when a giver's offer taught us a quest level
local function offered()
	local list, titles = {}, {}
	local GI = C_GossipInfo
	if GI and GI.GetAvailableQuests then
		for _, info in ipairs(GI.GetAvailableQuests() or {}) do
			if info.questID then list[info.questID] = true learned = learnLevel(info.questID, info.questLevel) or learned end
			if info.title then titles[info.title] = true end
		end
	end
	if GetNumAvailableQuests then
		for i = 1, GetNumAvailableQuests() do
			local id = GetAvailableQuestInfo and select(5, GetAvailableQuestInfo(i))
			if id then list[id] = true learned = learnLevel(id, GetAvailableLevel and GetAvailableLevel(i)) or learned end
			local t = GetAvailableTitle and GetAvailableTitle(i)
			if t then titles[t] = true end
		end
	end
	return list, titles
end

-- A giver opened on what it wants from you, and you lack it: a quest of the guide you do not hold, that only
-- starts with something in your bags. It steps aside until you have it, and the card says what it is.
NR.on("QUEST_PROGRESS", function()
	local q = GetQuestID and GetQuestID()
	local a = q and about(q)
	if not a or inLog(q) or handedIn(q) or not GetQuestItemInfo or (IsQuestCompletable and IsQuestCompletable()) then return end
	local all, lack, many = {}, {}, false          -- every thing it asks for, so one walk back is enough
	for i = 1, GetNumQuestItems and GetNumQuestItems() or 0 do
		local name, _, n, _, _, id = GetQuestItemInfo("required", i)
		n = n or 1
		if not id then
			local link = GetQuestItemLink and GetQuestItemLink("required", i)
			id = link and tonumber(link:match("item:(%d+)"))
		end
		if id then
			all[#all + 1], all[#all + 2] = id, n
			if (NR.itemCount(id) or 0) < n then
				lack[#lack + 1] = (n > 1 and n .. " " or "") .. (name or "an item")
				many = many or n > 1
			end
		end
	end
	if #lack == 0 then return end
	local c = NakisRoadChar
	c.wants = c.wants or {}






	c.wants[q] = all
	G.forget()
	G.refresh()
	G.note(("%s asks for something first: %s. It comes back once you have %s."):format(titleOf(a), table.concat(lack, " and "), (many or #lack > 1) and "them" or "it"))
	if NR.window and NR.window.draw then NR.window.draw() end
end)

-- Everything a quest needs first is handed in: only then does a giver not offering it mean
-- anything. (Maurin won't offer The Corrupter part 3 while you still hold part 2.)
-- Earlier versions marked a quest "not offered" while its chain was still open: undo those.
function G.pruneUnoffered()
	local gone = NakisRoadChar and NakisRoadChar.unoffered
	if not (gone and G.route) then return false end
	local fixed = false
	for q in pairs(gone) do
		if about(q) and not preDone(q) then gone[q] = nil fixed = true end
	end
	return fixed
end

function preDone(q)
	local a = about(q)
	for _, p in ipairs(a and a.pre or {}) do
		if a.preAny and handedIn(p) then return true end
		if not a.preAny and not handedIn(p) then return false end
	end
	return not (a and a.preAny and a.pre and #a.pre > 0)
end

function G.sawGiver(only)
	local id, route = npcId(), G.route
	if not (id and route) then return end
	local list, titles = offered()
	if only then list[only] = true end
	local level = UnitLevel("player") or 1
	local c = NakisRoadChar
	c.unoffered = c.unoffered or {}
	local changed = false
	for q in pairs(list) do if c.unoffered[q] then c.unoffered[q], changed = nil, true end end      -- on offer after all
	for _, s in ipairs(route.steps) do
		if s.k == "accept" and s.npc == id and s.q and (s.min or 1) <= level
			and not list[s.q] and not handedIn(s.q) and not inLog(s.q) and not c.unoffered[s.q]
			and preDone(s.q) and not G.levelClosed(s.q) then
			local title = (s.text or ""):gsub("^Accept ", ""):gsub("^(.+) from .*$", "%1")
			if not titles[title] then
				c.unoffered[s.q] = true
				changed = true
			end
		end
	end
	if learned then learned, changed = false, true end
	if changed then G.forget() G.refresh() end
end

local lastList, listBy = -math.huge, nil
local function listed() lastList, listBy = GetTime(), npcId() G.sawGiver() end
NR.on("GOSSIP_SHOW", listed)
NR.on("QUEST_GREETING", listed)
-- (a hand-in may open the next quest by itself: that isn't all this giver has either)
local function handing() lastList, listBy = GetTime(), npcId() end
NR.on("QUEST_COMPLETE", handing)
-- A giver with one quest opens straight onto it: that one quest is the whole offer. Not when you picked it from this
-- giver's list, however long you read it: the others are still there.
G.LISTED = 300
NR.on("QUEST_DETAIL", function()
	local q, by = GetQuestID and GetQuestID(), npcId()
	if not (q and q > 0) then return end
	local ago = GetTime() - lastList
	if ago < 3 or by and by == listBy and ago < G.LISTED then
		local un = NakisRoadChar and NakisRoadChar.unoffered
		if un and un[q] then un[q] = nil G.forget() G.refresh() end
		return
	end
	G.sawGiver(q)
end)
-- A level gained opens quests that were held back for being too high.
NR.on("PLAYER_LEVEL_UP", function()
	-- (looked at again even when no step changes: the zone that comes next may be another one, and the arrow led on to the
	-- old one until something else moved)
	C_Timer.After(0.5, function() G.forget() G.replan("level") if not G.refresh() and G.onChange then G.onChange() end end)
end)
-- Rep moved: a closed quest may have opened. Rep ticks come with every kill of a faction's
-- foe, and a gate opening can wait: at most one look every 10 seconds.
local repLook = -99
NR.noisy("UPDATE_FACTION", "quests", function()
	local t = GetTime and GetTime() or 0
	if t - repLook < 10 then return false end
	repLook = t
	return true
end)
-- Something you were offered after all: take it off the list. And a quest picked up
-- that isn't the step in front of you changes what's best next: plan again.
NR.on("QUEST_ACCEPTED", function(a, b)
	local q = b or a
	local c = NakisRoadChar
	if c and c.unoffered and q then c.unoffered[q] = nil end
	if q then proven[q] = nil end       -- in your log now: not "done long ago" after all (provenByLater)
	if q and QL.GetLogIndexForQuestID and QL.GetInfo then
		local idx = QL.GetLogIndexForQuestID(q)
		local info = idx and QL.GetInfo(idx)
		if info then learnLevel(q, info.level) end
	end
	local step = G.current()
	if q and G.route and not (step and step.q == q) then
		counted = nil
		G.forget()
		if G.replan("off-route") then
			if NR.over() then C_Timer.After(0, G.refresh) else G.refresh() end      -- (two heavy looks: a frame each)
		end
	end
end)

-- On a long way: the step was only weighed on a
-- quest event or in a new zone, so across a big zone you rode past things you could have done. Now it is
-- weighed again every G.RIDE yards; asked by the box's slow look (Near.lua), a few plain numbers otherwise.
G.RIDE = 250
function G.rideLook()
	if not G.route or not G.lookX or NakisRoadChar.handTrip then return false end
	if InCombatLockdown and InCombatLockdown() or UnitAffectingCombat and UnitAffectingCombat("player") then return false end
	if UnitOnTaxi and UnitOnTaxi("player") or UnitIsGhost and UnitIsGhost("player") then return false end
	local map, mx, my = NR.travel.where()
	if not map then return false end
	local c, x, y = NR.travel.world(map, mx, my)
	if not c or c == G.lookC and (x - G.lookX) ^ 2 + (y - G.lookY) ^ 2 < G.RIDE * G.RIDE then return false end
	G.riding = true
	local ok, moved = pcall(G.refresh)
	G.riding = nil
	if not ok then error(moved, 0) end
	return moved
end

-- Landed from a flight, or came out of a loading screen (hearth, portal, boat): you are
-- somewhere new, and all of it is looked at again from there, the plan another or not. The zone's own
-- event can come before the game knows where you are: the way there was then worked out from nowhere, and
-- the arrow stayed away (or on the flight master you had passed) until the step changed.
local function somewhere(why)
	C_Timer.After(1, function()
		if not G.route then return end
		G.forget()
		G.replan(why)
		if not G.refresh() and G.onChange then G.onChange() end
	end)
end
-- (the game sets the taxi flag a moment after it takes control away: asked a little later too, as Flight.lua does)
local onTaxi = false
local function aloft() onTaxi = onTaxi or UnitOnTaxi and UnitOnTaxi("player") or false end
NR.on("PLAYER_CONTROL_LOST", function()
	onTaxi = false
	aloft()
	if not onTaxi then C_Timer.After(1, aloft) C_Timer.After(4, aloft) end
end)
NR.on("PLAYER_CONTROL_GAINED", function()
	if not onTaxi then return end
	onTaxi = false
	somewhere("landed")
end)
NR.on("PLAYER_ENTERING_WORLD", function(login, reload)
	if not (login or reload) then somewhere("arrived") end
end)

-- /ember next | back | reset, on top of what Perf.lua already answers
local older = SlashCmdList.NAKISROAD
SlashCmdList.NAKISROAD = function(msg)
	local cmd = ((msg or ""):match("^%s*(%S*)") or ""):lower()
	if cmd == "next" or cmd == "skip" then NR.window.skipStep()











	elseif cmd == "arrowoff" then G.arrowOff()
	elseif cmd == "back" then NR.window.unskipStep()
	elseif cmd == "calm" or cmd == "quiet" then
		NR.setOpt("quiet", not NR.opt("quiet"))
		NR.say(NR.opt("quiet") and "Calm is on. You see just the step and the arrow. /ember calm turns it off." or "Calm is off. Everything is back.")
	elseif cmd == "reset" then G.reset() NR.say("The steps you skipped in this zone are back.")
	elseif cmd == "steps" or cmd == "list" then NR.browser.toggle()
	elseif cmd == "log" or cmd == "tidy" then NR.cleanup.toggle()
	elseif cmd == "splits" then NR.splits.print()
	elseif cmd == "skin" then
		local want = ((msg or ""):match("^%s*%S+%s+(%S+)") or ""):lower()
		if want ~= "" and NR.setSkin(want) then NR.say("theme: " .. NR.skin().name .. ".")
		elseif want ~= "" then NR.say("no theme called " .. want .. ". Try: " .. table.concat(NR.skinOrder, ", ") .. ".")
		else local s = NR.nextSkin() NR.say(("theme: %s. %s"):format(s.name, s.blurb or "")) end
	elseif cmd == "quest" then
		-- /ember quest <id or name>: what the quest database knows (loads it the first time)
		local arg = (msg or ""):match("^%s*%S+%s+(.-)%s*$") or ""
		if not (NR.qdb and NR.qdb.load()) then NR.say(NR.gone("NakisEmber_QuestDB") or "The quest book didn't load. Close the game all the way and start it again.") return end
		local ids = tonumber(arg) and { tonumber(arg) } or NR.qdb.find(arg, 5)
		if #ids == 0 then NR.say("/ember quest <id or name>: no quest matches.") return end
		for _, id in ipairs(ids) do
			local q = NR.qdb.get(id)
			NR.say(q and ("%d: %s"):format(id, NR.qdb.describe(q)) or ("%d: not in the quest database."):format(id))
		end
	elseif cmd == "pace" then
		local want = (msg or ""):match("^%s*%S+%s+(%S.-)%s*$")
		if want and not G.setPace(want) then NR.say("The paces are speed, balanced and do everything.") return end
		NR.say(G.paceSaid() .. (G.paceCount() > 0 and " Hover one on the Steps page to see why." or "") .. " To change it: /ember pace speed, balanced or do everything.")
	elseif cmd == "mine" or cmd == "own" or cmd == "free" then
		local want = not G.mine()
		G.setMine(want)
		NR.say(want and not G.mine() and "None of your quests are on this route yet. Pick one up first." or want and "Showing your quests, nearest first. Type /ember mine again for the whole route." or "Showing the whole route again.")
	elseif cmd == "replan" then
		G.forget()
		if G.replan("asked") then G.refresh() NR.say("Updated the rest of the route from here.") end
	elseif cmd == "order" then
		G.dropPlan()
		G.pinned = true   -- stays in route order until the next zone or /ember replan
		G.refresh()
		NR.say("Back to the route's own order. Type /ember replan to start from here again.")
	elseif (cmd == "arrow" or (cmd == "show" or cmd == "hide") and (msg or ""):lower():match("^%s*%a+%s+arrow%s*$")) and NR.pages.load() then
		NR.askArrow(cmd ~= "hide")
	elseif cmd == "show" or cmd == "hide" then
		NakisRoadChar.hidden = (cmd == "hide")
		if G.onChange then G.onChange() end
		local why = cmd == "show" and not G.route and not NR.atSixty and (NR.gone("NakisEmber_Routes") or NR.gone("NakisEmber_Sixty"))
		if why then NR.say(why) end
	elseif cmd == "config" or cmd == "settings" or cmd == "options" then NR.config()
	elseif NR.companion and (cmd == "persona" or cmd == "companion") then NR.companion.picker()
	elseif cmd == "selftest" or cmd == "test" then NR.selftest.run()
	elseif cmd == "gear" or cmd == "upgrades" or cmd == "weights" then if NR.book then NR.book.open("gear") end
	elseif cmd == "" then if NR.book then NR.book.toggle() end
	elseif cmd == "help" then
		NR.say(("version %s. Type /ember, and the book opens or closes. Add one of these words to do something right away, like /ember find to look something up:"):format(NR.version))
		NR.say("  find, nearest, guide, steps, gear, splits, log, settings, fish, ring, group, tips, tour" .. (NR.forUs() and ", news" or ""))
		NR.say("  next, back, mine, calm, hide, show, show arrow, hideall, button, replan, reset, pace, skin" .. (NR.companion and ", persona" or ""))
		NR.say("  If something looks off, tell me on CurseForge and add what this one says: selftest" .. (NR.forUs() and ", pins, blessings, hitch, perf, shot" or ""))
	elseif older then older(msg) end
end
