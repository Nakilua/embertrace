-- The flight card's words.
--
-- Window.lua draws the card in place of the travel line while
-- you fly; this file builds the two lists the card reads its facts from, keeps the few counters
-- they need, and steps through them (row 1 changes at 10 s, 20 s ...; row 2 at 15 s, 25 s ...).
-- Nothing about quests ahead: the card above already shows those.
-- Cost: the lists are built once at takeoff and dropped at landing. The counters move on a
-- landing, a quest handed in, money changing, a new zone, a level, a death and an XP kill
-- line (one chat event per kill, the name read from the game's own sentence). No combat log,
-- nothing per frame.
local _, NR = ...
if NR.twin then return end
local C = {}
NR.flightCard = C

local unpack = unpack or table.unpack
local loaded = GetTime and GetTime() or 0
local sessionQuests = 0

local function trip()
	local c = NakisRoadChar
	if not c then return nil end
	c.trip = c.trip or {}
	local t = c.trip
	t.routes = t.routes or {}
	t.zones = t.zones or {}
	t.mobs = t.mobs or {}
	t.last = t.last or {}
	if not t.since then       -- when counting began
		local mo, dy = date and date("%b"), date and tonumber(date("%d"))
		t.since = (type(mo) == "string" and dy) and (mo .. " " .. dy) or "today"
	end
	return t
end
C.trip = trip

local n = NR.big
C.n = n
local function today() return date and date("%Y-%m-%d") or "?" end
-- today's counters start over when the day turns
local function dayRoll(t)
	if t.day ~= today() then t.day, t.dayQuests, t.dayLevels = today(), 0, 0 end
end

-- "45 min" under an hour, whole hours above it
function C.span(secs)
	secs = math.floor(secs or 0)
	if secs < 3600 then return ("%d min"):format(math.max(1, math.floor(secs / 60 + 0.5))) end
	local h = math.floor(secs / 3600 + 0.5)
	return h == 1 and "1 hour" or ("%d hours"):format(h)
end

local function ord(k)
	local t = k % 100
	if t >= 11 and t <= 13 then return k .. "th" end
	return k .. (({ "st", "nd", "rd" })[k % 10] or "th")
end
C.ord = ord

local function coins(c)
	local said = NR.coinText(c)
	if said then return said end
	if c < 100 then return ("%dc"):format(c) end
	if c < 10000 then return ("%ds %dc"):format(math.floor(c / 100), c % 100) end
	return ("%dg %ds"):format(math.floor(c / 10000), math.floor(c % 10000 / 100))
end

local function questsDone()
	local QL = C_QuestLog
	local list = (QL and QL.GetAllCompletedQuestIDs and QL.GetAllCompletedQuestIDs()) or nil
	if list then return #list end
	if GetQuestsCompleted then
		local t, k = GetQuestsCompleted(), 0
		for _ in pairs(t or {}) do k = k + 1 end
		return k
	end
end

local function idOf(name)
	if not (name and NR.flights) then return end
	for id, f in pairs(NR.flights) do if f[5] == name then return id end end
end
local function fareOf(a, b)
	local ia, ib = idOf(a), idOf(b)
	local f = ia and ib and NR.flights[ia] and NR.flights[ia].to
	return f and f[ib] or nil
end
C.fareOf = fareOf

-- ---------------------------------------------------------------- the lists
-- Every fact has a test: it is only listed when it has something real to say, and counters that
-- only began when this card did say "since <date>" so they never claim a whole life. Each fact
-- has a kind; the two rows never show the same kind together. Row 1 is about you, row 2 about
-- this trip and what is ahead (and tips, which every flight can fall back on). Each list is
-- shuffled once; "First time on this route" leads.
local function tips(known, zoneOffer)
	local list = {
		"The Splits page times each level.",
		"Journey shows the whole route.",
		"Too busy? Turn on Calm in Settings.",
	}
	if zoneOffer then
		list[#list + 1] = "Hover a suggested zone to see why."
		list[#list + 1] = "Right-click a suggested zone to pick another."
	end
	if not known then list[#list + 1] = "Next time here, this counts down." end
	return list
end
C.tips = tips

local function shuffle(list, rnd)
	for i = #list, 2, -1 do
		local j = rnd(i)
		list[i], list[j] = list[j], list[i]
	end
	return list
end

local function ago(stamp)
	local days = math.floor(((time and time() or 0) - stamp) / 86400)
	if days <= 0 then return "earlier today" end
	if days == 1 then return "yesterday" end
	return days .. " days ago"
end

function C.facts(from, to)
	local t = trip() or { routes = {}, best = {}, zones = {}, mobs = {}, last = {} }
	local c = NakisRoadChar or {}
	local S = NR.splits
	local you, ahead = {}, {}
	local function add(list, kind, text) list[#list + 1] = { k = kind, t = text } end
	local lvl = UnitLevel and UnitLevel("player") or 1
	local cap = S and S.CAP or 60
	local since = t.since or "today"

	-- about you
	local q = questsDone()
	if q and q >= 10 then add(you, "q", ("%s quests done. Not bad."):format(n(q))) end
	if t.day == today() and (t.dayQuests or 0) >= 5 then add(you, "q", ("%d quests today. Busy day."):format(t.dayQuests)) end
	local log = C_QuestLog and C_QuestLog.GetNumQuestLogEntries and select(2, C_QuestLog.GetNumQuestLogEntries())
	if type(log) == "number" and log >= 3 then add(you, "q", ("%d quests in your log."):format(log)) end
	local played, wholes, total, bestL, bestS, slowL, slowS = 0, 0, 0, nil, nil, nil, nil
	for l, sp in pairs(c.splits or {}) do
		played = played + (sp.secs or 0)
		if sp.whole and sp.secs and sp.secs > 60 then
			wholes, total = wholes + 1, total + sp.secs
			if not bestS or sp.secs < bestS then bestL, bestS = l, sp.secs end
			if not slowS or sp.secs > slowS then slowL, slowS = l, sp.secs end
		end
	end
	local onLevel = S and S.onLevel and S.onLevel() or 0
	played = played + onLevel
	-- only when the addon watched from the very first level, so the figure is the whole truth
	if c.splits and c.splits[2] and c.splits[2].whole and played >= 3600 then add(you, "t", ("%s on the route so far."):format(C.span(played))) end
	if wholes >= 3 and total / wholes >= 300 then add(you, "t", ("Levels take you about %s."):format(C.span(total / wholes))) end
	if onLevel >= 600 then add(you, "t", ("%s into this level."):format(C.span(onLevel))) end
	local up = (GetTime and GetTime() or 0) - loaded
	if up >= 5400 then add(you, "t", ("%s in. Time for a stretch?"):format(C.span(up))) end
	if bestL then add(you, "l", ("Level %d took %s. Your best."):format(bestL, C.span(bestS))) end
	if slowL and slowL ~= bestL and slowS >= 3600 then add(you, "l", ("Level %d took %s. Ouch."):format(slowL, C.span(slowS))) end
	if t.day == today() and (t.dayLevels or 0) >= 1 then
		add(you, "l", t.dayLevels == 1 and "1 level today." or ("%d levels today. On a roll."):format(t.dayLevels))
	end
	local xp, xm = UnitXP and UnitXP("player"), UnitXPMax and UnitXPMax("player")
	if xp and xm and xm > 0 and lvl < cap then add(you, "l", ("%d%% of the way to level %d."):format(math.floor(xp / xm * 100), lvl + 1)) end
	if lvl < cap - 1 then add(you, "l", ("%d levels to go. You've got this."):format(cap - lvl)) end
	local rested = GetXPExhaustion and GetXPExhaustion()
	if rested and rested >= 100 then add(you, "x", ("Resting saved up %s bonus XP."):format(n(rested))) end
	if (t.bigXP or 0) > 0 then add(you, "x", ("Biggest quest since %s: %s XP."):format(since, n(t.bigXP))) end
	local purse = GetMoney and GetMoney() or 0
	if purse >= 100 then add(you, "m", ("%s in your pockets."):format(coins(purse))) end
	if (t.maxGold or 0) >= 10000 and t.maxGold > purse * 1.2 then add(you, "m", ("Richest since %s: %s."):format(since, coins(t.maxGold))) end
	local zs = 0
	for _ in pairs(t.zones) do zs = zs + 1 end
	if zs >= 3 then add(you, "c", ("%d zones seen since %s."):format(zs, since)) end
	if (t.kills or 0) >= 100 then add(you, "c", ("%s kills since %s."):format(n(t.kills), since)) end
	local topName, topN = nil, 0
	for name, k in pairs(t.mobs) do if k > topN then topName, topN = name, k end end
	if topName and topN >= 25 then add(you, "c", ("Top target: %s, %s kills."):format(topName, n(topN))) end
	if (t.deaths or 0) >= 1 then add(you, "c", ("%d spirit healer %s since %s."):format(t.deaths, t.deaths == 1 and "visit" or "visits", since)) end
	local race, class = UnitRace and UnitRace("player"), UnitClass and UnitClass("player")
	if race and class then add(you, "me", ("Level %d %s %s. Look at you go."):format(lvl, race, class)) end
	local pet = UnitExists and UnitExists("pet") and UnitName and UnitName("pet")
	if pet and pet ~= "" and UnitLevel then add(you, "me", ("%s is level %d."):format(pet, UnitLevel("pet") or 1)) end
	if NR.itemCount(6948) > 0 then
		local start, dur = 0, 0
		if NR.itemCooldown then start, dur = NR.itemCooldown(6948) end
		local left = start and dur and dur > 0 and (start + dur - (GetTime and GetTime() or 0)) or 0
		if left > 60 then add(you, "me", ("Hearthstone ready in %s."):format(C.span(left)))
		elseif GetBindLocation and GetBindLocation() ~= "" then add(you, "me", ("Hearth set to %s."):format(GetBindLocation())) end
	end

	-- this trip, and what is ahead
	local key = from and to and (from .. ">" .. to)
	local times = key and t.routes[key] or 0
	if key and times == 0 then
		add(ahead, "trip", "First time on this route!")
	elseif key then
		add(ahead, "trip", ("This one again? Trip %d."):format(times + 1))
		if t.last and t.last[key] then add(ahead, "trip", ("Last flown here: %s."):format(ago(t.last[key]))) end
	end
	if (t.flights or 0) >= 2 then add(ahead, "trip", ("Flight %d since %s. %s flown."):format(t.flights + 1, since, C.span(t.air or 0))) end
	local eta = S and S.etaTo and lvl < cap and S.etaTo(lvl + 1)
	if eta and eta > 0 and eta < 6 * 3600 then add(ahead, "l", ("Level %d in about %s."):format(lvl + 1, C.span(eta))) end
	local h = GetGameTime and GetGameTime()
	if h then
		if h >= 21 or h < 4 then add(ahead, "trip", "Night flight. The stars are out.")
		elseif h >= 4 and h < 7 then add(ahead, "trip", "Up at dawn. Lovely light.")
		elseif h >= 18 then add(ahead, "trip", "Dusk. Golden hour flight.") end
	end
	local fs = NR.flight and NR.flight.state and NR.flight.state()
	local fare = (fs and fs.fare) or fareOf(from, to)
	if fare and fare > 0 then add(ahead, "m", ("This ride cost %s."):format(coins(fare))) end
	if (t.fares or 0) >= 100 then add(ahead, "m", ("%s on rides since %s."):format(coins(t.fares), since)) end
	local offer = NR.near and NR.near.pick and NR.near.pick.kind == "zone"
	for _, tx in ipairs(tips(fs and fs.total, offer)) do add(ahead, "tip", tx) end
	return you, ahead
end

-- The two rows as they are listed for this flight: the lists, shuffled once, and where each
-- row is in its list. "First time on this route" stays on top of its list. Two of the same
-- kind never sit together.
function C.build(from, to, rnd)
	rnd = rnd or math.random
	local you, ahead = C.facts(from, to)
	local first = ahead[1] and ahead[1].t == "First time on this route!" and table.remove(ahead, 1) or nil
	shuffle(you, rnd) shuffle(ahead, rnd)
	if first then table.insert(ahead, 1, first) end
	C.pool, C.at, C.turn = { you, ahead }, { 1, 1 }, 0
	C.lines = { you[1] and you[1].t, ahead[1] and ahead[1].t }
	C.kinds = { you[1] and you[1].k, ahead[1] and ahead[1].k }
	if C.kinds[1] and C.kinds[1] == C.kinds[2] then C.step(1) end
	return C.lines
end

-- One row moves on to its next fact, skipping any of the kind the other row is showing.
-- Returns the row if its text changed, else nil. (The tick calls row 1 at 10 s, 20 s ... and
-- row 2 at 15 s, 25 s ..., so the two never change together and a lead fact lasts a while.)
function C.step(row)
	local pool = C.pool
	if not (pool and row) then return nil end
	local list = pool[row]
	if #list < 2 then return nil end
	local other = C.kinds[3 - row]
	local at = C.at[row]
	for _ = 1, #list do
		at = at % #list + 1
		if list[at].k ~= other then break end
	end
	if at == C.at[row] or list[at].k == other then return nil end
	C.at[row] = at
	C.lines[row], C.kinds[row] = list[at].t, list[at].k
	return row
end

function C.clear() C.pool, C.at, C.turn, C.lines, C.kinds = nil, nil, nil, nil, nil end

NR.flight.onStart(function(from, to) C.build(from, to) end)
NR.flight.onLand(function(from, to, secs, paid)
	C.clear()
	local t = trip()
	if not (t and secs and secs > 5) then return end
	t.flights = (t.flights or 0) + 1
	t.air = (t.air or 0) + math.floor(secs + 0.5)
	local fare = paid or fareOf(from, to)
	if fare then t.fares = (t.fares or 0) + fare end
	if from and to then
		local key = from .. ">" .. to
		t.routes[key] = (t.routes[key] or 0) + 1
		t.last[key] = time and time() or nil
	end
end)

-- ---------------------------------------------------------------- the counters
NR.on("QUEST_TURNED_IN", function(_, xp)
	sessionQuests = sessionQuests + 1
	local t = trip()
	if not t then return end
	dayRoll(t)
	t.dayQuests = (t.dayQuests or 0) + 1
	if type(xp) == "number" and xp > (t.bigXP or 0) then t.bigXP = xp end
end)
NR.on("PLAYER_MONEY", function()
	local t = trip()
	local m = t and GetMoney and GetMoney()
	if m and m > (t.maxGold or 0) then t.maxGold = m end
end)
NR.on("ZONE_CHANGED_NEW_AREA", function()
	local t = trip()
	local z = t and GetRealZoneText and GetRealZoneText()
	if z and z ~= "" then t.zones[z] = true end
end)
NR.on("PLAYER_LEVEL_UP", function()
	local t = trip()
	if not t then return end
	dayRoll(t)
	t.dayLevels = (t.dayLevels or 0) + 1
end)
NR.on("PLAYER_DEAD", function()
	local t = trip()
	if t then t.deaths = (t.deaths or 0) + 1 end
end)

-- Kills: the game's own "<name> dies, you gain <n> experience." line, read in the game's own wording. There is one
-- text alone, others when you are rested or tired, in a group or a raid, and some languages word those differently
-- from the first word on. Each is read up to the XP: what stands behind it says nothing of who died. One chat event
-- per kill that gave XP; the names are kept in a small table (60 at most: when it fills, the names seen only once are
-- let go).
local killed
local function killPatterns()
	killed = {}
	local seen = {}
	for _, kind in ipairs({ "FIRSTPERSON", "EXHAUSTION1", "EXHAUSTION2", "EXHAUSTION4", "EXHAUSTION5" }) do
		for _, with in ipairs({ "", "_GROUP", "_RAID" }) do
			for _, pat in ipairs(NR.readBack(_G["COMBATLOG_XPGAIN_" .. kind .. with], 1, 2)) do
				if not seen[pat] then seen[pat] = true killed[#killed + 1] = pat end
			end
		end
	end
	return killed
end
C.MOB_CAP = 60
function C.kill(msg)
	if type(msg) ~= "string" or (issecretvalue and issecretvalue(msg)) then return end
	local name
	for _, pat in ipairs(killed or killPatterns()) do
		name = msg:match(pat)
		if name then break end
	end
	if not name or name == "" then return end
	local t = trip()
	if not t then return end
	t.kills = (t.kills or 0) + 1
	local mobs = t.mobs
	if mobs[name] then mobs[name] = mobs[name] + 1 return end
	t.mobN = (t.mobN or 0) + 1
	if t.mobN > C.MOB_CAP then
		local keep, k = {}, 0
		for nm, c in pairs(mobs) do if c > 1 then keep[nm] = c k = k + 1 end end
		mobs, t.mobs, t.mobN = keep, keep, k + 1
	end
	mobs[name] = 1
end
NR.on("CHAT_MSG_COMBAT_XP_GAIN", C.kill)

-- Once, the card is on for everyone.
-- After this, the switch is yours again.
NR.on("PLAYER_LOGIN", function()
	local s = NakisRoadSettings
	if s and not s.flightCard1 then s.flightTimer, s.flightCard1 = nil, true end
end)
