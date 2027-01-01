-- Embertrace: what the guide learns from the quests you skip.
-- Each skip is looked at once, when it happens: was it a mistake of ours, was it the moment, or is it simply
-- a kind of quest you would rather not do? So a mistake of ours is never taken for your own taste.
-- It is written down with your character, on your own computer.
-- What it learns is only ever a nudge: it never takes the guide over.
--
-- Every skip is sorted: "bug" (ours: the giver didn't offer it, a guessed spot, "Can't get this"), "other" (the
-- moment: dead, in a fight, the quest above you, it failed), or "choice".




-- Only your own choices teach: once you have skipped one kind of quest
-- (escorts, elites, long ones) a few times and taken few of them, the guide plans fewer of that
-- kind for this character (the ones that pay least for their time), says so once, and the undo
-- brings them back (/ember back straight after, or Forget on the Journey page).
local _, NR = ...
if NR.twin then return end
local L = {}
NR.learn = L

L.KEEP = 100            -- skips kept
L.AFTER = 3             -- your own skips of one kind before the guide plans fewer of them
L.LONG = 900            -- seconds of work: a long quest
L.FAR = 40              -- yards from the spot: standing at it

local function char() return type(NakisRoadChar) == "table" and NakisRoadChar or nil end
local function G() return NR.guide end
local function inLog(q)
	local QL = C_QuestLog
	if QL and QL.IsOnQuest then return QL.IsOnQuest(q) end
	return QL and QL.GetLogIndexForQuestID and QL.GetLogIndexForQuestID(q) ~= nil or false
end

-- Which kind a step's quest is, for learning: "escort", "elite", "long", or nil.
function L.kind(step)
	if not (step and step.q) then return nil end
	local g = G()
	if g and g.isEscort and g.isEscort(step.q) then return "escort" end
	if step.elite then return "elite" end
	local _, _, secs = g and g.worth and g.worth(step)
	if secs and secs >= L.LONG then return "long" end
	return nil
end
L.WORDS = { escort = "escort quests", elite = "elite quests", long = "long quests (15 min or more)" }

-- How far you stand from the step's spot, in yards (nil if either is unknown).
local function away(step)
	local T = NR.travel
	local here = T and T.here and T.here()
	local p = step and step.pos
	if not (here and p and T.world) then return nil, here end
	local hc, hx, hy = T.world(here[1], here[2], here[3])
	local sc, sx, sy = T.world(p[1], p[2], p[3])
	if not (hc and sc) or hc ~= sc then return nil, here end
	return math.floor(math.sqrt((hx - sx) ^ 2 + (hy - sy) ^ 2) + 0.5), here
end

-- Objectives done of all, for a quest in your log.
local function progress(q)
	local QL = NR.questLog
	local list = QL and QL.GetQuestObjectives and QL.GetQuestObjectives(q)
	if type(list) ~= "table" then return 0, 0 end
	local done = 0
	for _, o in ipairs(list) do if o.finished then done = done + 1 end end
	return done, #list
end

-- The addon's own first sort; the daily check looks again.
function L.reason(step, how, ctx)
	local c, q = char(), step.q
	if how == "cantGet" then return "bug", "can't get" end      -- (until you say what was wrong)
	if c and c.unoffered and c.unoffered[q] then return "bug", "not offered" end
	if c and c.odd and c.odd[q] then return "bug", "odd step" end
	if step.guess then return "bug", "guessed spot" end
	if how == "dropped" then return "other", "left the log" end
	if UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") then return "other", "dead" end
	if InCombatLockdown and InCombatLockdown() then return "other", "in a fight" end
	local level = UnitLevel and UnitLevel("player") or 1
	local ql = step.ql or (G() and G().qlevel and G().qlevel(q))
	if ql and ql >= level + 3 then return "other", "above you" end
	if ctx.failed then return "other", "failed" end
	-- nothing points at us or the moment: yours only if you said so.
	-- The skip button asks (L.asking); until you answer it is unsure.
	if how == "click" then return "unsure", "not said" end
	return "choice", nil
end
-- What you can answer: { sort, why } for the log.
L.SAID = { bug = { "bug", "you said" }, mine = { "choice", "you said" }, later = { "other", "you said not now" } }
-- After "can't do this" or "It's a bug": what was wrong.
-- Ours to fix, but for a quest the game itself broke.
L.WRONG = { notHere = "not available", wrongSpot = "wrong location", questBug = "a quest bug", done = "already done" }
L.ASK = 90             -- seconds the card asks; then it lets it go
local said = {}        -- [quest] = your answer, so its other steps don't ask again (this session)
local open             -- the skip the card asks about: { key, q, kind, step, at, wrong (ask what was wrong), spot }

-- 0.50.324 guessed: a skip nothing explained was called your choice and taught. Those were never
-- your answers, so once per character: its guesses read "unsure", what they taught is let go
-- (a kind you brought back with /ember back stays brought back).
function L.unguess()
	local c = char()
	if not c or c.learnAsks then return end
	c.learnAsks = true












	c.learnSkip, c.learnSkipped = nil, nil
	local on = false
	for k, v in pairs(type(c.fewer) == "table" and c.fewer or {}) do
		if v then c.fewer[k], on = nil, true end
	end
	if on then
		L.cut = {}
		local g = G()
		if g and g.forget then g.forget() end
		if g and g.refresh then g.refresh() end
	end
end
NR.on("PLAYER_LOGIN", function() L.unguess() end)















-- Your answer (and the sort it makes) on a skip's line, found by its key.
local function mend(key, sort, why, what)













end
-- Where you stood and where the arrow led, as a wrong-arrow report wants them: once the step is
-- skipped, the arrow is already on the next one.
local function spotOf(step, here)
	local a = NR.arrow and NR.arrow.goal and NR.arrow.goal()
	if type(a) ~= "table" then a = step.pos end
	if not a then return nil end
	return { q = step.q, s = step.k, r = NakisRoadChar and NakisRoadChar.route, m = here and here[1], x = here and here[2], y = here and here[3], am = a[1], ax = a[2], ay = a[3] }
end

L.shownAt = nil         -- GetTime when the step in front of you came up (Window.lua tells us)
function L.skipped(step, i, how)
	local c = char()
	if not (c and step and step.q) then return end
	how = how or "click"
	local q = step.q
	local yards, here = away(step)
	local inlog = inLog(q)
	local done, all = 0, 0
	local failed = false
	if inlog then
		done, all = progress(q)
		local QL = C_QuestLog
		failed = QL and QL.IsFailed and QL.IsFailed(q) or false
	end
	local sort, why = L.reason(step, how, { failed = failed })
	local kind = L.kind(step)
	local t = time and time() or 0
	local key = t .. ":" .. q .. ":" .. (i or 0)
	L.lastKey = key
	local told = how == "click" and said[q] or nil
	if told then sort, why = L.SAID[told][1], L.SAID[told][2] end
	local onCard = L.shownAt and GetTime and math.floor(GetTime() - L.shownAt + 0.5) or nil
	local g = G()









	if (how == "click" and not told or how == "cantGet" and NR.forUs()) and not NR.atSixty then      -- (what was wrong: asked only where it is kept)
		open = { key = key, q = q, kind = kind, step = step, i = i, at = GetTime and GetTime() or 0,
			wrong = how == "cantGet" or nil, spot = spotOf(step, here) }
	end
	-- (the box's "pays less" batch never teaches: the guide offered it)
	if sort == "choice" and how ~= "low" then L.teach(q, kind) end
end
-- Teaches only what you said yourself, once for each quest (its pickup, work and hand-in are one skip).
function L.teach(q, kind)
	if not kind or L.counted(q) then return end
	L.counted(q, kind)
	L.count(kind, "s")
end

-- The skip the card is asking about, or nil (answered, brought back, waved off, or too long ago).
function L.asking()
	if open and (GetTime and GetTime() or 0) - open.at > L.ASK then open = nil end
	return open
end
function L.hush() open = nil end
-- The report this quest had before the one just made (false: none): brought straight back, that one stands again.
local pressed = {}      -- [quest] = { that skip's key, the report before }, until you answer (this session)
function L.had(q, old) pressed[q] = { L.lastKey, old } end
-- Your answer: "bug", "mine" or "later", or what was wrong (L.WRONG). Goes on that skip's line in the log.
function L.answer(what)
	local o, a, wrong, g = L.asking(), L.SAID[what], L.WRONG[what], G()
	open = nil
	if not (char() and o and (a or wrong)) then return end
	pressed[o.q] = nil











	if not a then return end                             -- (what was wrong is only kept in ours)
	said[o.q] = what
	mend(o.key, a[1], a[2], what)
	if what == "bug" and g and g.flag and NR.forUs() then
		g.flag(o.step, "saidBug")
		o.wrong, o.at, open = true, GetTime and GetTime() or 0, o      -- and which kind, if you like
	end
	if g and g.note then
		g.note(what == "bug" and (NR.forUs() and "Saved as a bug, so it can be fixed." or "Got it. " .. NR.TELL) or what == "mine" and "Got it, your choice."
			or "Got it, not now. The back arrow brings it back.")
	end
	if what == "mine" then L.teach(o.q, o.kind) end
	if g and g.refresh then g.refresh() end
end

-- The quests your skips were counted for, so each counts once and /ember back takes it back.
-- NakisRoadChar.learnSkipped = { q, q, ... } with their kinds beside them, the last L.KEEP.
function L.counted(q, kind)
	local c = char()
	if not c then return false end
	local list = type(c.learnSkipped) == "table" and c.learnSkipped or {}
	c.learnSkipped = list
	for _, e in ipairs(list) do if e[1] == q then return e[2] end end
	if not kind then return false end
	list[#list + 1] = { q, kind }
	while #list > L.KEEP do table.remove(list, 1) end
	return kind
end
-- A skip brought back (/ember back): you wanted that quest after all, so its count goes.
function L.unskipped(q)
	if q then said[q] = nil end







	if open and open.q == q then open = nil end
	local c = char()
	local list = c and type(c.learnSkipped) == "table" and c.learnSkipped
	if not (list and q) then return end
	for n, e in ipairs(list) do
		if e[1] == q then
			table.remove(list, n)
			local b = type(c.learnSkip) == "table" and c.learnSkip[e[2]]
			if b and (b.s or 0) > 0 then b.s = b.s - 1 end
			return
		end
	end
end

-- A batch you left because it pays less at your level (the box's offer): logged, never taught.
function L.leftLow(list)
	for _, s in ipairs(list or {}) do L.skipped(s, nil, "low") end
end

-- A quest of this route that left your log without being handed in (dropped, or failed and
-- abandoned): written down as "dropped", never taught.
function L.removed(q)
	local g = G()
	if not (q and g and g.route and C_Timer and C_Timer.After) then return end
	C_Timer.After(1, function()
		if not g.route or (g.handedIn and g.handedIn(q)) or inLog(q) then return end
		for i, s in ipairs(g.route.steps) do
			if s.q == q and s.k == "accept" then L.skipped(s, i, "dropped") return end
		end
	end)
end
NR.on("QUEST_REMOVED", function(q) L.removed(q) end)

-- Taken: a quest of a kind you picked up. Kept beside the skips, so one who takes most escorts
-- and skipped three is never told they skip escorts.
local function book()
	local c = char()
	if not c then return nil end
	local b = type(c.learnSkip) == "table" and c.learnSkip or {}
	c.learnSkip = b
	return b
end
function L.count(kind, what)
	local b = book()
	if not b then return end
	local e = type(b[kind]) == "table" and b[kind] or { s = 0, t = 0 }
	b[kind] = e
	e[what] = math.min(99, (e[what] or 0) + 1)
	if what == "s" then L.consider(kind) end
end
function L.taken(q)
	local g = G()
	local route = g and g.route
	if not (route and q) then return end
	for _, s in ipairs(route.steps) do
		if s.q == q and s.k == "accept" then
			local kind = L.kind(s)
			if kind then L.count(kind, "t") end
			return
		end
	end
end
NR.on("QUEST_ACCEPTED", function(a, b) L.taken(b or a) end)

-- After your skips of one kind pass L.AFTER and outweigh what you took two to one: plan fewer,
-- say so once (never again for that kind, unless you Forget what it learned).
L.last = nil
function L.consider(kind)
	local c, b = char(), book()
	local e = b and b[kind]
	if not (c and e) or e.s < L.AFTER or e.s < 2 * (e.t or 0) then return end
	local fewer = type(c.fewer) == "table" and c.fewer or {}
	c.fewer = fewer
	if fewer[kind] ~= nil then return end           -- on, or turned off by you: either way, asked once
	fewer[kind] = true
	L.last = kind
	L.cut = {}
	local text = ("You often skip %s, so the guide now plans fewer of them. /ember back brings them back."):format(L.WORDS[kind] or kind)
	if NR.say and not (NR.opt and NR.opt("quiet")) then NR.say(text) end
	local g = G()
	if g then
		g.passedOn = true                       -- (the steps it leaves out are no work done)
		if g.forget then g.forget() end
		if g.refresh then g.refresh() end
		if g.note then g.note(text) end
	end
end

-- Undo: the kind comes back, and stays (false: you said no, never planned fewer again).
function L.undo(kind)
	local c = char()
	kind = kind or L.last
	if not (c and kind and type(c.fewer) == "table" and c.fewer[kind]) then return false end
	c.fewer[kind] = false
	L.cut, L.last = {}, nil
	local g = G()
	if g then
		if g.forget then g.forget() end
		if g.note then g.note(("Bringing %s back."):format(L.WORDS[kind] or kind)) end
		if g.refresh then g.refresh() end
	end
	return true
end
-- /ember back, straight after the note: the undo first.
function L.undoLast() if L.last then return L.undo(L.last) end return false end

-- The guide asks this about each step: is its quest left out because you plan fewer of its kind?
-- Only the half of that kind on this route that pays least for its time; never a quest in your
-- log or handed in, a class quest, or one that opens others. -> the kind or nil
L.cut = {}
function L.cutQ(q)
	local c = char()
	if not (c and q and type(c.fewer) == "table" and next(c.fewer)) then return nil end
	local g = G()
	local route = g and g.route
	if not route or inLog(q) or (g.handedIn and g.handedIn(q)) then return nil end
	local cut = L.cut[route]
	if not cut then
		cut = {}
		L.cut[route] = cut
		for k in pairs(c.fewer) do
			if c.fewer[k] then
				local list = {}
				for _, s in ipairs(route.steps) do
					-- never a class quest, and never one that opens others (what it leads to is
					-- worth more than the kind says)
					if s.k == "accept" and s.q and not s.cls and not cut[s.q] and L.kind(s) == k
						and not (g.dependants and #g.dependants(s.q) > 0) then
						local xp, _, secs = g.worth(s)
						list[#list + 1] = { s.q, (xp or 0) / math.max(60, secs or 60) }
					end
				end
				table.sort(list, function(a, b) if a[2] ~= b[2] then return a[2] < b[2] end return a[1] < b[1] end)
				for n = 1, math.floor(#list / 2 + 0.5) do cut[list[n][1]] = k end
			end
		end
	end
	return cut[q] or nil
end
-- Any step of such a quest (pickup, work, hand-in) -> words or nil.
function L.fewer(step)
	local kind = step and L.cutQ(step.q)
	if kind then return ("you often skip %s"):format(L.WORDS[kind] or kind) end
	return nil
end

-- Forget: what it learned from your skips goes, and every kind is planned as before (the log stays).
function L.forget()
	local c = char()
	if not c then return end
	c.learnSkip, c.learnSkipped, c.fewer, L.cut, L.last = nil, nil, nil, {}, nil
	local g = G()
	if g and g.forget then g.forget() end
end

-- ---------------------------------------------------------------- what it has learned, in words
-- One short line each, for the Journey page: { { text, tip }, ... }. Only what changes advice.
local function mins(secs)
	if secs < 90 then return ("about %d seconds"):format(math.floor(secs / 5 + 0.5) * 5) end
	local m = math.floor(secs / 60 + 0.5)
	return m == 1 and "about a minute" or ("about %d minutes"):format(m)
end
function L.summary()
	local c, out = char(), {}
	if not c then return out end
	-- the steps of a route
	local by, parts = type(c.stepKinds) == "table" and c.stepKinds or {}, {}
	for _, k in ipairs({ { "accept", "picking up a quest" }, { "do", "doing one" }, { "turnin", "handing one in" } }) do
		local list = by[k[1]]
		if type(list) == "table" and #list >= 3 then
			local sum = 0 for n = 1, #list do sum = sum + list[n] end
			parts[#parts + 1] = k[2] .. " " .. mins(sum / #list)
		end
	end
	if #parts > 0 then out[#out + 1] = { "How long you take: " .. table.concat(parts, ", ") .. ".", "I use these to guess the time left on a route." } end
	-- the zones
	local S = NR.splits
	local done = S and S.zonesDone and S.zonesDone(true) or {}
	if done[1] then
		out[#out + 1] = { ("In %s you got about %s XP an hour."):format(done[1].name, NR.big(done[1].hour)), "This counts a little when I suggest your next zone." }
	end
	-- farming
	local F = NR.farm
	local kills = F and F.killPace and F.paces and F.killPace()
	if kills then out[#out + 1] = { ("Farming: about %d kills an hour."):format(math.floor(kills + 0.5)), "From your last three hours of farming on this character." } end
	-- skips
	if type(c.fewer) == "table" then
		for _, k in ipairs({ "escort", "elite", "long" }) do
			if c.fewer[k] then out[#out + 1] = { ("You often skip %s: the guide plans fewer."):format(L.WORDS[k]), "Forgetting brings them all back." } end
		end
	end
	if NR.sixtyLearn and NR.sixtyLearn.summary then NR.sixtyLearn.summary(out) end
	return out
end

-- Forget: this character's learned pace and skips go back to the plain figures. Your level and
-- zone times stay (they are your records on the Splits page); the skip log stays for the check.
function L.forgetAll()
	local c = char()
	if not c then return end
	c.stepKinds, c.stepSecs, c.farmPace = nil, nil, {}
	c.zonePayFrom = {}                       -- (the zone record stays for Splits; the nudge counts from here)
	for key, z in pairs(type(c.zonePay) == "table" and c.zonePay or {}) do c.zonePayFrom[key] = { xp = z.xp, secs = z.secs } end
	L.forget()
	if NR.sixtyLearn and NR.sixtyLearn.forget then NR.sixtyLearn.forget() end
	if NR.farm and NR.farm.changed then NR.farm.changed() end
	local g = G()
	if g and g.refresh then g.refresh() end
end
