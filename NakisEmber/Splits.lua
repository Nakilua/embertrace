-- Embertrace: how fast you are going.
--   * XP per hour over the last quarter of an hour, and how long until you level
--   * a split for every level (time played while this addon was watching), kept per
--     character, with your best for each level kept across all of them
-- It listens to XP changes on the batched pass and to level-ups. The one timer is the live
-- beat below: once a second, and only while something on screen shows a running figure.

local _, NR = ...
if NR.twin then return end
local S = {}
NR.splits = S

S.WINDOW = 900        -- seconds of XP history the rate looks at
S.WARMUP = 120        -- no rate until this much history exists: early numbers lie

local samples = {}    -- { time, total XP earned this session }
local earned, lastXP, lastMax = 0, nil, nil
local levelStart      -- GetTime() when this level's clock last started running

local function now() return GetTime and GetTime() or 0 end

-- ---------------------------------------------------------------- where your time goes
-- Every second of a level is one of six things: it says WHY
-- a level was slow, not only that it was. Nothing is polled: the game says when each begins, and
-- the stretch that just ended is added to its pile. Being away (AFK) is a seventh, and it stops the
-- level's clock, as the page has always promised.
S.KINDS = { "fight", "move", "town", "fly", "still", "dead" }
local FIGHT, MOVE, TOWN, FLY, STILL, DEAD, AWAY = 1, 2, 3, 4, 5, 6, 7
S.BLINK = 4           -- a stop shorter than this (a loot, a look around) belongs to what you were doing
local kind, since, before             -- what you are doing, from when, and what came before it
local fighting, moving = false, false

local function yes(fn)
	local v = fn and fn("player")
	if issecretvalue and issecretvalue(v) then return false end      -- the game keeps it from addons just now
	return v and true or false
end
local function kindNow()
	-- a flight takes you on whether or not you sit there; a break while dead is a break
	if yes(UnitOnTaxi) then return FLY end
	if fighting and not yes(UnitIsDeadOrGhost) then return FIGHT end
	if yes(UnitIsAFK) then return AWAY end
	if yes(UnitIsDeadOrGhost) then return DEAD end
	if NR.city or IsResting and IsResting() then return TOWN end
	return moving and MOVE or STILL
end

-- The piles of the level you are on: { six counts of seconds, q = quests handed in, d = deaths,
-- z = { [zone] = seconds } }, kept per character; and the same by zone, for good.
local function tally()
	local c = NakisRoadChar
	if not c then return nil end
	if not c.tally then c.tally = { 0, 0, 0, 0, 0, 0, q = 0, d = 0, z = {} } end
	return c.tally
end
local place               -- the zone (or dungeon) the running stretch began in
local function zoneBook(name)
	local c = NakisRoadChar
	if not (c and name and name ~= "") then return nil end
	c.zoneTime = c.zoneTime or {}
	local z = c.zoneTime[name]
	if not z then z = { 0, 0, 0, 0, 0, 0, q = 0, d = 0, xp = 0, steady = 0 } c.zoneTime[name] = z end
	return z
end

local function credit(k, dt)
	if dt <= 0 then return end
	if k == AWAY then
		if levelStart then levelStart = levelStart + dt end      -- the level's clock stood still
		return
	end
	local a, z = tally(), zoneBook(place)
	if a then
		a[k] = a[k] + dt
		if z then a.z[place] = (a.z[place] or 0) + dt end
	end
	if z then z[k] = z[k] + dt end
end

-- Something changed: close the stretch that was running. `all` closes it even if nothing did (a new
-- level, a new zone, logging out).
function S.settle(all)
	local t, k = now(), kindNow()
	if not kind then
		kind, since, place = k, t, GetRealZoneText and GetRealZoneText() or nil
		return
	end
	if k == kind and not all then return end
	local dt = t - since
	local short = kind == STILL and dt < S.BLINK
	credit(short and k ~= AWAY and before or kind, dt)
	if k ~= kind and not short then before = kind end
	kind, since, place = k, t, GetRealZoneText and GetRealZoneText() or nil
end

-- The level you are on, as it stands this second: fills `out` with the six piles, the running stretch in them.
function S.nowSpent(out)
	local a = tally()
	for k = 1, #S.KINDS do out[k] = a and a[k] or 0 end
	if a and kind and kind ~= AWAY then out[kind] = out[kind] + (now() - since) end
	return out
end

-- ---------------------------------------------------------------- your pace, kept
-- XP needed for each level, 1 to 59, on the original curve. The level you are on is read
-- from the game (UnitXPMax); later levels scale this curve by how far the game's own
-- figure for your level sits from it, in case Forever changed it.
S.CURVE = { 400, 900, 1400, 2100, 2800, 3600, 4500, 5400, 6500, 7600, 8800, 10100, 11400, 12900, 14400,
	16000, 17700, 19400, 21300, 23200, 25200, 27300, 29400, 31700, 34000, 36400, 38900, 41400, 44300, 47400,
	50800, 54500, 58600, 62800, 67100, 71600, 76100, 80800, 85700, 90700, 95800, 101000, 106300, 111800, 117500,
	123200, 129100, 135100, 141200, 147500, 153900, 160400, 167100, 173900, 180800, 187900, 195000, 202300, 209800 }
S.CAP = 60
S.IDLE = 300          -- a gap between two XP gains longer than this counts only this much: you were away
S.MIN_HOURS = 0.5     -- the pace isn't trusted until this much active time is kept
-- Our yardstick: the XP an hour a steady questing player makes at each level. It grows
-- with level the way quest rewards do. Only ever used as a ratio against YOUR hours, so
-- its scale cancels out; its shape spreads your pace over the levels still ahead.
function S.yard(level) return 1100 * (level + 6) end

local function char() return NakisRoadChar end

-- Active time and XP per level: { [level] = { secs, xp } }, kept per character.
local function book(level)
	local c = char()
	if not c then return nil end
	c.pace = c.pace or {}
	local b = c.pace[level]
	if not b then b = { secs = 0, xp = 0 } c.pace[level] = b end
	return b
end
local lastGain

local function keep(gain)
	local t = now()
	local level = UnitLevel and UnitLevel("player") or 1
	local b = book(level)
	local dt = math.min(math.max(lastGain and (t - lastGain) or 0, 0), S.IDLE)
	if b then
		b.secs = b.secs + dt
		b.xp = b.xp + gain
	end
	-- the same, by the guide you were on: what each zone really paid you an hour
	local c = char()
	if c and c.route and not (IsInInstance and IsInInstance()) then      -- (a dungeon's XP is not the zone's)
		c.zonePay = c.zonePay or {}
		local z = c.zonePay[c.route]
		if not z then z = { secs = 0, xp = 0 } c.zonePay[c.route] = z end
		z.secs, z.xp = z.secs + dt, z.xp + gain
	end
	-- and by where you stood: XP, what a steady player would have needed for it, and the levels you had
	local z = zoneBook(GetRealZoneText and GetRealZoneText())
	if z then
		z.xp, z.steady = z.xp + gain, z.steady + gain / S.yard(level) * 3600
		z.lo, z.hi = math.min(z.lo or level, level), math.max(z.hi or level, level)
	end
	lastGain = t
end

-- What a zone really paid you:
-- XP an hour of active time on that guide, rounded, or nil until there is half an hour of it.
-- With learned set, only what came after "Learned from your play" was forgotten (Learn.lua keeps
-- where each zone stood then in NakisRoadChar.zonePayFrom): the record stays, the nudge starts over.
S.ZONE_MIN = 1800
function S.zoneRate(key, learned)
	local c = char()
	local z = c and c.zonePay and c.zonePay[key]
	if not z then return nil end
	local xp, secs = z.xp, z.secs
	local from = learned and type(c.zonePayFrom) == "table" and c.zonePayFrom[key]
	if from then xp, secs = xp - (from.xp or 0), secs - (from.secs or 0) end
	if secs < S.ZONE_MIN then return nil end
	return NR.road.about(xp / secs), xp, secs
end
-- Every zone with enough on record, most played first: { key, name, hour, xp, secs }.
function S.zonesDone(learned)
	local c, out = char(), {}
	for key, z in pairs(c and c.zonePay or {}) do
		local hour, xp, secs = S.zoneRate(key, learned)
		if hour then out[#out + 1] = { key = key, name = NR.routes[key] and NR.routes[key].name or key, hour = hour, xp = xp, secs = secs } end
	end
	table.sort(out, function(a, b) if a.secs ~= b.secs then return a.secs > b.secs end return a.key < b.key end)
	return out
end

-- How you go against the yardstick: above 1 is faster than it. Recent levels count most.
-- nil until enough has been kept.
function S.efficiency()
	local c = char()
	if not (c and c.pace) then return nil end
	local mine, yard, hours = 0, 0, 0
	local top = 0
	for level in pairs(c.pace) do top = math.max(top, level) end
	for level, b in pairs(c.pace) do
		if b.secs > 0 and b.xp > 0 then
			local w = 1 / (1 + math.max(0, top - level) * 0.35)   -- older levels fade
			mine = mine + b.xp / (b.secs / 3600) * w * (b.secs / 3600)
			yard = yard + S.yard(level) * w * (b.secs / 3600)
			hours = hours + b.secs / 3600
		end
	end
	if hours < S.MIN_HOURS or yard <= 0 then return nil end
	return mine / yard, hours
end

-- Running slow.
-- Your own book of levels is the measure: each
-- level's XP an hour against the road's own clock for that level (Data/PaceClock.lua, made by
-- route/journey_sim.py: what a steady player takes on these roads), so a level 12 and a level
-- 40 compare, and the quick start zones don't make everyone look slow after them. When the
-- last two levels you finished ran under S.SLOW of your usual (the middle one of the levels
-- before them), and you are not on Speed, the box under the step asks once whether you want
-- Speed: the pace that leaves out what most often costs time (elites, rep grinds, slow
-- escorts, where it can). Yes switches the pace; either answer, or a level with none, keeps
-- it quiet for S.ASK_GAP levels. Nothing
-- is timed for this that Splits did not already keep, and nothing leaves your PC.
S.SLOW = 0.7          -- journey_sim: at 0.8 a steady player is asked in 13 of 30 runs, at 0.7 in 1
S.ASK_GAP = 5
S.ASK_TOP = 47        -- the clock runs short from level 48 (the quest XP on record runs high there), so only
                      -- levels up to 46 are ever measured: no asking above this
S.LEVEL_MIN = 600     -- seconds of active time a level needs before it counts
local ratios = {}
function S.runningSlow()
	local c = char()
	local level = UnitLevel and UnitLevel("player") or 1
	if not (c and c.pace) then return false end
	local side = (UnitFactionGroup and UnitFactionGroup("player") or ""):sub(1, 1)
	local clock = NR.paceClock and NR.paceClock[side]
	clock = clock and clock[NR.guide.pace()]
	if not clock then return false end
	local function ratio(l)
		local b = c.pace[l]
		local steady = clock[l]
		if b and steady and steady > 0 and S.CURVE[l] and b.secs >= S.LEVEL_MIN and b.xp > 0 then
			return (b.xp / b.secs) / (S.CURVE[l] / steady)
		end
	end
	local a, b = ratio(level - 1), ratio(level - 2)
	if not (a and b) then return false end
	for k = #ratios, 1, -1 do ratios[k] = nil end
	for l = level - 3, 1, -1 do
		local r = ratio(l)
		if r then ratios[#ratios + 1] = r end
		if #ratios >= 9 then break end
	end
	if #ratios < 3 then return false end
	table.sort(ratios)
	local usual = ratios[math.floor((#ratios + 1) / 2)]
	return a < S.SLOW * usual and b < S.SLOW * usual
end
-- The offer, in the box's words, or nil.
function S.paceOffer()
	local c = char()
	local G = NR.guide
	if not (c and G and G.route) then return nil end
	local level = UnitLevel and UnitLevel("player") or 1
	if level > S.ASK_TOP then return nil end
	if c.paceAsked and level < c.paceAsked + S.ASK_GAP then return nil end
	-- shown a whole level and not answered: that is an answer too (keep), not a reason to sit there
	if c.paceShown and level > c.paceShown then
		c.paceAsked, c.paceShown = c.paceShown, nil
		return nil
	end
	local _, name = G.pace()
	if name == "speed" or not S.runningSlow() then return nil end
	c.paceShown = level
	return "The last two levels ran slower than usual", G.PACE_NAME[name]
end
function S.takeSpeed()
	local c, G = char(), NR.guide
	if not c then return end
	c.paceAsked, c.paceShown = UnitLevel and UnitLevel("player") or 1, nil
	local _, was = G.pace()
	G.setPace("speed")
	G.note("Switched to Speed. The quests in your log stay.")     -- (true: a pace never takes a quest you hold)
	NR.say(("%s Pace in Settings changes it back to %s."):format(G.paceSaid(), G.PACE_NAME[was] or was))
	if NR.window and NR.window.draw then NR.window.draw() end
end
function S.keepPace()
	local c = char()
	if c then c.paceAsked, c.paceShown = UnitLevel and UnitLevel("player") or 1, nil end
end

-- XP from where you stand to the start of `target` (default the cap).
function S.xpTo(target)
	target = target or S.CAP
	local level = UnitLevel and UnitLevel("player") or 1
	local xp, max = UnitXP and UnitXP("player") or 0, UnitXPMax and UnitXPMax("player") or 0
	if level >= target then return 0 end
	local scale = (S.CURVE[level] and max > 0) and (max / S.CURVE[level]) or 1
	local need = math.max(0, max - xp)
	local parts = { { level, need } }
	for l = level + 1, target - 1 do
		local n = (S.CURVE[l] or S.CURVE[#S.CURVE]) * scale
		need = need + n
		parts[#parts + 1] = { l, n }
	end
	return need, parts
end

-- Played time to reach `target` at YOUR pace (seconds), and the pace it used.
function S.etaTo(target)
	local eff = S.efficiency()
	if not eff then return nil end
	local _, parts = S.xpTo(target)
	if not parts then return 0, eff end
	local secs = 0
	for _, p in ipairs(parts) do secs = secs + p[2] / (S.yard(p[1]) * eff) * 3600 end
	return secs, eff
end

-- The climb ahead, level by level: { [level] = seconds that level should take } from the
-- one you are on (what is left of it) to the last before the cap, at YOUR pace. Until
-- that pace is known it is the yardstick's own, and the third value says so.
function S.forecast()
	local eff = S.efficiency()
	local guess = not eff
	eff = eff or 1
	local _, parts = S.xpTo(S.CAP)
	local out = {}
	for _, p in ipairs(parts or {}) do out[p[1]] = p[2] / (S.yard(p[1]) * eff) * 3600 end
	return out, eff, guess
end

-- "3d 4h", "11h 20m", "45m": played time, short.
function S.long(secs)
	secs = math.floor(secs or 0)
	local d, h, m = math.floor(secs / 86400), math.floor(secs % 86400 / 3600), math.floor(secs % 3600 / 60)
	if d > 0 then return ("%dd %dh"):format(d, h) end
	if h > 0 then return ("%dh %02dm"):format(h, m) end
	return ("%dm"):format(math.max(1, m))
end

-- Called on the XP batch.
function S.sample()
	local xp, max = UnitXP and UnitXP("player"), UnitXPMax and UnitXPMax("player")
	if not xp or not max then return end
	if lastXP then
		local gain = xp - lastXP
		if gain < 0 then gain = (lastMax - lastXP) + xp end   -- you levelled: the bar wrapped
		if gain > 0 then
			keep(gain)
			earned = earned + gain
			samples[#samples + 1] = { now(), earned }
			while #samples > 2 and now() - samples[1][1] > S.WINDOW do table.remove(samples, 1) end
		end
	else
		samples[1] = { now(), 0 }
		lastGain = now()      -- the first gain after login counts from here, not from nothing
	end
	lastXP, lastMax = xp, max
end

-- XP per hour, or nil while there isn't enough to go on.
function S.rate()
	local first, last = samples[1], samples[#samples]
	if not first or first == last then return end
	local span = now() - first[1]
	if span < S.WARMUP then return end
	return (last[2] - first[2]) / span * 3600
end

local paceMemo = {}
-- Minutes until the next level: at the last quarter hour's rate, or, before that has
-- warmed up, at your kept pace.
function S.toLevel()
	local rate = S.rate()
	if rate and rate > 0 and lastXP then return (lastMax - lastXP) / rate * 60 end
	-- the kept-pace answer only changes with your XP or level: worked out once for them, not
	-- on every live beat (it walks the curve and makes tables)
	local level = UnitLevel and UnitLevel("player") or 1
	if not (paceMemo.level == level and paceMemo.xp == lastXP and paceMemo.n == #samples) then
		local secs = S.etaTo(level + 1)
		paceMemo.level, paceMemo.xp, paceMemo.n, paceMemo.mins = level, lastXP, #samples, secs and secs / 60 or false
	end
	return paceMemo.mins or nil
end

function S.short(n)
	if n >= 1000 then return ("%.1fk"):format(n / 1000) end
	return ("%d"):format(math.floor(n + 0.5))
end

function S.clock(secs)
	secs = math.floor(secs)
	if secs >= 3600 then return ("%dh %02dm"):format(math.floor(secs / 3600), math.floor(secs % 3600 / 60)) end
	return ("%dm %02ds"):format(math.floor(secs / 60), secs % 60)
end

-- Seconds on this level's clock so far.
function S.onLevel()
	local c = NakisRoadChar
	if not c then return 0 end
	return (c.levelClock or 0) + (levelStart and ((kind == AWAY and since or now()) - levelStart) or 0)
end

local function bank()   -- move the running part of the clock into the saved part
	local c = NakisRoadChar
	S.settle(true)
	if c and levelStart then
		c.levelClock = (c.levelClock or 0) + (now() - levelStart)
		levelStart = now()
	end
end

-- The piles of a finished level, in whole seconds, and fresh ones for the next. The zones are kept
-- as the two you spent longest in: { six counts, q =, d =, z = "Arathi Highlands", z2 = ... }.
function S.closeTally()
	local c, a = NakisRoadChar, tally()
	if not a then return nil end
	local how = { q = a.q, d = a.d }
	for k = 1, #S.KINDS do how[k] = math.floor(a[k] + 0.5) end
	local most, next1 = 0, 0
	for name, secs in pairs(a.z) do
		if secs > most then how.z2, next1, how.z, most = how.z, most, name, secs
		elseif secs > next1 then how.z2, next1 = name, secs end
	end
	if next1 < S.PLACE_MIN then how.z2 = nil end
	c.tally = nil
	return how
end
S.PLACE_MIN = 180     -- a second zone is named once you spent this long in it (seconds)

S.LEAST = 10          -- no level is done in fewer seconds than this
-- A level-up: close the split. `whole` is false for the level you were part-way through
-- when the addon first saw this character: that one is shown, but never counts as a best.
function S.levelUp(level)
	local c = NakisRoadChar
	if not c then return end
	level = level or (UnitLevel("player") or 1)
	bank()
	local secs = c.levelClock or 0
	c.splits = c.splits or {}
	-- (two levels in one go: the time is for both of them, or none at all is left for the second; neither can be a best)
	local whole = c.levelWhole and secs >= S.LEAST and level == (c.levelAt or level - 1) + 1
	c.splits[level] = { secs = math.floor(secs), whole = whole or false, how = S.closeTally() }
	if whole then S.keepRun(level, math.floor(secs)) end
	c.levelClock, c.levelWhole, c.levelAt = 0, true, level
	levelStart = now()
	local best
	if whole then
		NakisRoadSettings = NakisRoadSettings or {}
		local bests = NakisRoadSettings.bestSplits or {}
		NakisRoadSettings.bestSplits = bests
		best = bests[level]
		if not best or secs < best then bests[level] = math.floor(secs) end
		-- a gold split: this level beat your best for it. Kept on the split, so the page can show it
		if best and secs < best then
			c.splits[level].gold = math.floor(best - secs)
			if NR.pull then NR.pull.gold(level, secs, best - secs) end
		end
	end
	local text = ("Level %d in %s"):format(level, S.clock(secs))
	if not whole then text = text .. " (I missed the start)"
	elseif best and secs < best then text = text .. (". A new best, by %s!"):format(S.clock(best - secs))
	elseif best then text = text .. (". Your best is %s."):format(S.clock(best)) end
	NR.say(text)
	S.last = text
	return text
end

-- ---------------------------------------------------------------- racing your best run
-- Every character's whole splits are kept account-wide as a run (NakisRoadSettings.runs).
-- Your ghost is the other run that was fastest over the levels you have finished (and has
-- the level you are on): the page draws it beside you, the card says how far ahead or
-- behind it you are. Worked out on a redraw (an XP gain or a level), never per frame.
-- A run is kept by the character's own number: two of yours may share a first name, a surname can change, and the game
-- names no realm any more. -> key, first name, whole name, the key it had when only the first name was asked
local function runKey()
	local name = UnitName and UnitName("player") or "?"
	local old = name .. "-" .. (GetRealmName and GetRealmName() or "")
	local id = UnitGUID and UnitGUID("player")
	if type(id) ~= "string" or issecretvalue and issecretvalue(id) or not id:find("^Player%-") then id = old end
	return id, name, NR.wholeName() or name, old
end
S.runKey = runKey

local ghostMemo, runsRev = {}, 0    -- the live beat's copy of the ghost (ghostNow, below), and a count of runs kept
function S.keepRun(level, secs)
	runsRev = runsRev + 1
	NakisRoadSettings = NakisRoadSettings or {}
	local runs = NakisRoadSettings.runs or {}
	NakisRoadSettings.runs = runs
	local key, name, whole = runKey()
	local r = runs[key] or { s = {} }
	runs[key] = r
	r.name, r.whole = name, whole
	r.s[level] = secs
end

-- This character's whole splits into its run, so the times kept before runs existed count.
function S.fillRun()
	local c = NakisRoadChar
	for level, sp in pairs(c and c.splits or {}) do
		if sp.whole and sp.secs then S.keepRun(level, sp.secs) end
	end
	-- a run from before, under the first name alone: what is this character's is in its own run now and goes from there.
	-- What is left is another's with that name, and waits for them (or for good, if they are gone).
	local runs = NakisRoadSettings and NakisRoadSettings.runs
	local key, _, _, old = runKey()
	local was, mine = runs and key ~= old and runs[old], runs and runs[key]
	if not (was and mine) then return end
	for level, secs in pairs(was.s or {}) do
		if mine.s[level] == secs then was.s[level], mine.was = nil, old end
	end
	if not next(was.s or {}) then runs[old] = nil end
	runsRev = runsRev + 1
end

-- Every run you could race from where you are now, the fastest first: it has the level you are on and
-- every level you have finished whole. { key, name, delta = seconds against it over your finished levels
-- (below 0 is ahead), cur = its time for the level you are on, shared = levels compared, s = its times }.
-- A run's name, and all of it: never the character's number.
local function nameOf(key, r)
	local said = not key:find("^Player%-") and key:gsub("%-$", "") or nil
	local name = r.name or said or "Another character"
	return name, r.whole or said or name
end
local function byScore(a, b) if a.score ~= b.score then return a.score < b.score end return a.key < b.key end
function S.racers()
	local c, out = NakisRoadChar, {}
	local runs = NakisRoadSettings and NakisRoadSettings.runs
	if not (c and runs) then return out end
	local level = UnitLevel and UnitLevel("player") or 1
	local mine = {}
	for lv, sp in pairs(c.splits or {}) do
		if sp.whole and sp.secs and lv < level + 1 then mine[lv] = sp.secs end
	end
	local me = runKey()
	for key, r in pairs(runs) do
		local g = r.s or {}
		if key ~= me and g[level + 1] then           -- it has the level you are on now (a split is kept by the level it reached)
			local sum, mineSum, shared, ok = 0, 0, 0, true
			for lv, secs in pairs(mine) do
				if not g[lv] then ok = false break end
				sum, mineSum, shared = sum + g[lv], mineSum + secs, shared + 1
			end
			local name, whole = nameOf(key, r)
			if ok then out[#out + 1] = { key = key, was = r.was, name = name, whole = whole, delta = mineSum - sum, cur = g[level + 1], shared = shared, score = sum + g[level + 1], s = g } end
		end
	end
	table.sort(out, byScore)
	-- two with one first name: each by the whole of it (told apart by a number, where that is the same as well)
	local n = {}
	for _, g in ipairs(out) do n[g.name] = (n[g.name] or 0) + 1 end
	for _, g in ipairs(out) do if n[g.name] > 1 then g.name = g.whole end end
	for k in pairs(n) do n[k] = nil end
	for _, g in ipairs(out) do
		local name = g.name
		n[name] = (n[name] or 0) + 1
		if n[name] > 1 then g.name = ("%s (%d)"):format(name, n[name]) end
	end
	return out
end
-- The one you race: whom you picked on the Splits page while they can still be raced, else the fastest.
function S.ghost()
	local list, pick = S.racers(), NakisRoadChar and NakisRoadChar.raceRun
	for _, g in ipairs(list) do if g.key == pick then return g end end
	for _, g in ipairs(list) do if pick and g.was == pick then return g end end      -- (picked while it still had its old key)
	return list[1]
end

-- Seconds ahead (below 0) or behind (above 0) your ghost right now, or nil with nothing to
-- compare: the finished levels, and this one once you have run past the ghost's time for it.
-- The ghost only changes with a level, a kept run or a new splits table: the live beat asks
-- every second, so it is worked out once for those and kept (no tables made per beat).
local function ghostNow()
	local c = NakisRoadChar
	local level = UnitLevel and UnitLevel("player") or 1
	local runs = NakisRoadSettings and NakisRoadSettings.runs
	local m = ghostMemo
	if m.level ~= level or m.rev ~= runsRev or m.runs ~= runs or m.c ~= c or m.splits ~= (c and c.splits) or m.pick ~= (c and c.raceRun) then
		m.level, m.rev, m.runs, m.c, m.splits, m.pick = level, runsRev, runs, c, c and c.splits, c and c.raceRun
		m.g = S.ghost() or false
	end
	return m.g or nil
end

function S.liveDelta()
	local g = ghostNow()
	if not g then return nil end
	local c = NakisRoadChar
	local over = (c and c.levelWhole ~= false) and math.max(0, S.onLevel() - g.cur) or 0
	if g.shared == 0 and over == 0 then return nil, g end
	return g.delta + over, g
end

-- (the fastest finish still possible and the levels with the most to win back: the page's own, SplitsBook.lua)

-- ---------------------------------------------------------------- live
-- One beat a second for whatever on screen shows a running figure (the card, the Splits
-- page). Each follower returns false when it is no longer on screen and drops out; with
-- no follower left the beat stops, so nothing runs while nothing is shown.
S.BEAT = 1
local followers, beat = {}, nil
local function onBeat()
	local any = false
	for key, fn in pairs(followers) do
		if fn() == false then followers[key] = nil else any = true end
	end
	if not any and beat then beat:Cancel() beat = nil end
end
function S.follow(key, fn)
	followers[key] = fn
	if not beat and C_Timer and C_Timer.NewTicker then beat = C_Timer.NewTicker(S.BEAT, NR.timed(onBeat, "live")) end
end
function S.unfollow(key) followers[key] = nil end
function S.beating() return beat ~= nil end

-- "14:32", "1:05:12": a running split, the way split timers write it
function S.timer(secs)
	secs = math.floor(math.max(0, secs or 0))
	if secs >= 3600 then return ("%d:%02d:%02d"):format(math.floor(secs / 3600), math.floor(secs % 3600 / 60), secs % 60) end
	return ("%d:%02d"):format(math.floor(secs / 60), secs % 60)
end

-- "-2:10", "+0:45", "+1:02:30": a delta the way split timers write it
function S.delta(secs)
	local sign = secs < 0 and "-" or "+"
	secs = math.floor(math.abs(secs) + 0.5)
	if secs >= 3600 then return ("%s%d:%02d:%02d"):format(sign, math.floor(secs / 3600), math.floor(secs % 3600 / 60), secs % 60) end
	return ("%s%d:%02d"):format(sign, math.floor(secs / 60), secs % 60)
end

function S.print()
	local c = NakisRoadChar
	local list = {}
	for level in pairs(c and c.splits or {}) do list[#list + 1] = level end
	table.sort(list)
	if #list == 0 then
		NR.say(("no splits yet. This level so far: %s."):format(S.clock(S.onLevel())))
		return
	end
	local bests = NakisRoadSettings and NakisRoadSettings.bestSplits or {}
	for i = math.max(1, #list - 7), #list do
		local level = list[i]
		local sp = c.splits[level]
		local best = bests[level]
		NR.say(("level %d: %s%s%s"):format(level, S.clock(sp.secs), sp.whole and "" or " (partial)",
			best and sp.whole and best < sp.secs and (", best %s"):format(S.clock(best)) or ""))
	end
	NR.say(("this level so far: %s."):format(S.clock(S.onLevel())))
	local secs, eff = S.etaTo(S.CAP)
	if secs and secs > 0 then
		NR.say(("at your pace (%d%% of a steady questing pace): level %d in about %s played."):format(math.floor(eff * 100 + 0.5), S.CAP, S.long(secs)))
	end
end

NR.on("PLAYER_LOGIN", function()
	-- the clock says which level it is for: levels gained with the addon off leave it behind, and
	-- its time would have been given to a later level as a best no one can beat
	local c = NakisRoadChar
	local level = UnitLevel and UnitLevel("player")
	if c and level then
		if c.levelAt and c.levelAt ~= level then c.levelClock, c.levelWhole, c.tally = 0, nil, nil end
		-- a character nobody has played yet: its first level is watched from the start
		if not c.levelAt and level == 1 and not next(c.splits or {}) and yes(UnitXP) and UnitXP("player") == 0 then c.levelWhole = true end
		c.levelAt = level
	end
	levelStart = now()
	fighting = InCombatLockdown and InCombatLockdown() or false
	kind = nil
	S.settle()
	S.fillRun()
	S.sample()
end)
NR.on("PLAYER_LOGOUT", bank)
NR.on("PLAYER_LEVEL_UP", function(level) S.levelUp(level) end)
NR.onBatch("xp", S.sample)
-- what you are doing now
local function look() S.settle() end
NR.on("PLAYER_REGEN_DISABLED", function() fighting = true S.settle() end)
NR.on("PLAYER_REGEN_ENABLED", function() fighting = false S.settle() end)
NR.on("PLAYER_STARTED_MOVING", function() moving = true S.settle() end)
NR.on("PLAYER_STOPPED_MOVING", function() moving = false S.settle() end)
NR.on("PLAYER_DEAD", function()
	S.settle()
	local a, z = tally(), zoneBook(place)
	if a then a.d = a.d + 1 end
	if z then z.d = z.d + 1 end
end)
for _, e in ipairs({ "PLAYER_ALIVE", "PLAYER_UNGHOST", "PLAYER_UPDATE_RESTING" }) do NR.on(e, look) end
NR.on("PLAYER_FLAGS_CHANGED", function(unit) if unit == nil or unit == "player" then S.settle() end end)
-- (the taxi flag comes a moment after control is taken away: Flight.lua. Looked at again after landing too: if it
-- lingers there, standing still would go on as flying)
for _, e in ipairs({ "PLAYER_CONTROL_LOST", "PLAYER_CONTROL_GAINED" }) do
	NR.on(e, function() S.settle() if C_Timer and C_Timer.After then C_Timer.After(2, look) end end)
end
NR.on("ZONE_CHANGED_NEW_AREA", function() S.settle(true) end)
NR.on("QUEST_TURNED_IN", function()
	local a, z = tally(), zoneBook(GetRealZoneText and GetRealZoneText())
	if a then a.q = a.q + 1 end
	if z then z.q = z.q + 1 end
end)
