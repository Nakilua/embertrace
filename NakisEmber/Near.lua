-- Embertrace: "While you're here". One small box on the card when something worth a few
-- steps is right where you stand and the road won't get to it soon:
--   a hand-in    a finished quest whose taker is close by
--   a fight      what another quest in your log needs, around you now: any of its
--                objectives, from the road's own spots, the quest data's spawn areas
--                (NR.spawnsFor) and the game's own marker for it
--   a target     one named mob another quest in your log needs (a boss, a wanted-poster
--                kill: one to kill, a handful of places it can be), noticed from much further
--                out than a field of mobs, as far as its XP pays for the walk there and back
--
--
--   a pickup     a quest the road walks later whose giver you are standing next to
--                (not one your pace leaves out: that is the pace doing its job)
--   a flight     a flight path of your side you have not learned, when you pass close by, or a
--                little farther off when it is hardly out of your way to the step
--
--   a dungeon   one that fits your level, while you rest in a town or an inn, or at a calm moment out
--                in the field (just after a hand-in, or walking into the zone its door is in), with
--                how long a run takes and what it pays: Do it or Keep questing (Dungeon.lua D.offer;
--                asked once per dungeon, and out in the field only once)
--   hand-ins    finished quests waiting elsewhere on your continent, asked about before a guide you just
--                started (Trip.lua): Hand them in, or straight into the zone; and later on, a few at a time,
--                those a flight of five minutes or less away
-- Never more than one at a time, and it never nags: walk on past one, or wave it off with
-- the x, and that quest stays quiet for a while (waved off: until you reload). Only what fits
-- your level: a fight or a pickup gone grey pays too little to walk over for, and a fight for
-- a quest taken early, above you, waits until you catch up (a hand-in always pays).
-- The list is worked out when the quest log, the step or the map changes; a slow tick (every
-- couple of seconds, never per frame) only measures how far each one is, so it stays cheap.

local _, NR = ...
if NR.twin then return end
local G = NR.guide
local N = {}
NR.near = N

N.TICK, N.TICK_CITY = 2, 6                 -- seconds between looks: a mount covers 40 yards in two
N.HANDIN, N.FIGHT, N.PICKUP = 60, 70, 40   -- yards: how close each kind has to be (a fight: to its nearest spawn)
N.DUNGEON = 150                            -- yards: whoever has a quest for a dungeon of yours: no route brings you back to them
N.FLIGHT = 120                             -- yards: a flight master you have not met yet
N.FLIGHT_FAR, N.FLIGHT_OFF = 450, 200      -- yards: farther off, when going there and on to your step costs at most this much more
                                           -- than going straight to the step
N.FLIGHT_HOLD = 1.1                        -- ...and one up holds to this many times both, so a few yards either side of the line never flickers it
N.TARGET, N.TARGET_MAX = 150, 250          -- yards: a named target, when its worth is not known; and at the most
N.FEW = 4                                  -- places: a mob with more spawns than this is a field, not a target
N.KILL_S = 45                              -- seconds: finding it and the fight
N.MAX_SPOTS = 120                          -- spots kept for one quest's work
N.SOON = 4                                 -- steps: what the road reaches this soon is no detour
N.QUIET = 600                              -- seconds a quest you walked past stays quiet
N.GONE = 1.8                               -- walked past: this many times its reach away
N.HOLD = 1.2                               -- one showing stays up to this many times its reach
N.KEEP = 0.8                               -- ...and keeps its place against another of its kind unless that one is this much nearer
N.BAND = 6                                 -- levels: a fight or pickup this far below you is not worth the walk
N.ABOVE = 2                                -- levels: a fight this far above you waits until you catch up

local function ql() return NR.questLog end
local function inCombat()
	return (UnitAffectingCombat and UnitAffectingCombat("player"))
		or (InCombatLockdown and InCombatLockdown())
		or false
end
local list, dirty = {}, true               -- the candidates, with world spots worked out once
local folded = false                       -- the card is folded to its step: no coming steps on it, no "Also nearby"
local quiet, waved = {}, {}                -- [q] = until (GetTime), [q] = true
local told = {}                            -- [q] = true: a dungeon's pickup the box has named since you came near
N.pick = nil                               -- { kind, q, text, d, pos, c, x, y }
local lowPick                              -- the one offer that is not a place: quests you have grown past

-- "Thousand Needles: about 14,000 XP an hour, against 10,000 here" (numbers from the road; "about", never exact)
function N.zoneWords(z)
	local name = z and z.route and z.route.name or "Another zone"
	local n = NR.big
	-- the road's figure is a guess and yours is real: "likely", and the old words when the guess is thin
	if z and z.hour and z.code ~= "guess" then
		if z.hereHour and z.mine then return ("%s: likely %s XP an hour (you get %s here)"):format(name, n(z.hour), n(z.hereHour)) end
		if z.hereHour then return ("%s: likely %s XP an hour (%s here)"):format(name, n(z.hour), n(z.hereHour)) end
		return ("%s: likely %s XP an hour"):format(name, n(z.hour))
	end
	return ("More XP in %s"):format(name)
end

local function now() return GetTime and GetTime() or 0 end
local function inLog(q)
	local cql = ql()
	if cql.IsOnQuest then return cql.IsOnQuest(q) end
	return cql.GetLogIndexForQuestID and cql.GetLogIndexForQuestID(q) ~= nil or false
end
local function finished(q)
	local cql = ql()
	if cql.IsComplete then return cql.IsComplete(q) end
	return IsQuestComplete and IsQuestComplete(q) or false
end

-- The first thing still to do for a quest, in the card's own words ("Kill Mottled Boar").
local function firstNeed(q)
	local cql = ql()
	local objs = cql.GetQuestObjectives and cql.GetQuestObjectives(q)
	local verb = NR.window and NR.window.verb
	for _, o in ipairs(objs or {}) do
		if not o.finished and o.text and o.text ~= "" then
			if verb then
				local act, name = verb(o.text, o.type)
				if name and name ~= "" then return (act and act .. " " or "") .. name end
			else
				return o.text
			end
		end
	end
end

-- Does it fit your level? A hand-in always does; a quest whose level nobody knows yet too.
local function fits(kind, ql)
	if kind == "handin" or not ql then return true end
	local me = UnitLevel and UnitLevel("player") or 1
	if ql < me - N.BAND then return false end
	return not (kind == "fight" and ql > me + N.ABOVE)
end
N.fits = fits

-- One candidate: what to say and every spot it could be done at (the nearest one counts).
-- A quest has at most one candidate of each kind; more spots join the one already there.
-- (the spots lie flat, six numbers each: map, x, y on the map, then continent, x, y in the
-- world; no table for each, as the list is made again on every step and quest change)
local byKey = {}
local spotPool = {}                        -- [key] = a spot list from the last time the list was made
local function spotAt(e, m, mx, my)
	local s, n = e.spots, e.n or 0
	if not (m and mx and my and NR.travel and NR.travel.world and n < N.MAX_SPOTS) then return end
	local c, x, y = NR.travel.world(m, mx, my)
	if not c then return end
	local b = n * 6
	s[b + 1], s[b + 2], s[b + 3], s[b + 4], s[b + 5], s[b + 6] = m, mx, my, c, x, y
	e.n = n + 1
	if not e.pos then e.pos, e.c, e.x, e.y = { m, mx, my }, c, x, y end   -- the first one, for whoever just wants "where"
end
local function spot(e, pos)
	if pos then spotAt(e, pos[1], pos[2], pos[3]) end
end

-- (`part`: a named target is one candidate per objective, so two bosses of one quest each
-- keep their own name and place; `id` is what "shown", "quiet" and "waved off" remember, so
-- a quest's far-off field of mobs never hushes its boss right beside you)
-- (the key is a string made of the kind, the quest and the part; the same few hundred are asked on
-- every gather, so each is made once and kept: a minute of gathers made them 1,500 times over)
local plainKeys, partKeys = {}, {}     -- [kind][q] and [kind][q][part]
local function keyOf(kind, q, part)
	if not part then
		local kc = plainKeys[kind]
		if not kc then kc = {} plainKeys[kind] = kc end
		local k = kc[q]
		if not k then k = kind .. q kc[q] = k end
		return k
	end
	local kc = partKeys[kind]
	if not kc then kc = {} partKeys[kind] = kc end
	local qc = kc[q]
	if not qc then qc = {} kc[q] = qc end
	local k = qc[part]
	if not k then k = kind .. q .. "#" .. part qc[part] = k end
	return k
end
local function add(kind, q, text, pos, part)
	local key = keyOf(kind, q, part)
	local e = byKey[key]
	if not e then
		local spots = spotPool[key]       -- last time's spot list for it, written over: nothing new made
		if spots then spotPool[key] = nil else spots = {} end
		e = { kind = kind, q = q, text = text, spots = spots, id = kind == "target" and key or q, part = part }
		byKey[key] = e
		list[#list + 1] = e
	end
	spot(e, pos)
	return e
end

local function titleOf(q)
	local cql = ql()
	local t = cql.GetTitleForQuestID and cql.GetTitleForQuestID(q)
	return t and t ~= "" and t or nil
end

-- What a quest still needs, objective by objective: { index, words }, unfinished ones only.
local function needs(q)
	local out = {}
	local cql = ql()
	local objs = cql.GetQuestObjectives and cql.GetQuestObjectives(q)
	local verb = NR.window and NR.window.verb
	for i, o in ipairs(objs or {}) do
		if not o.finished then
			local words, who
			if o.text and o.text ~= "" then
				if verb then
					local act, name = verb(o.text, o.type)
					if name and name ~= "" then words, who = (act and act .. " " or "") .. name, name end
				else
					words = o.text
				end
			end
			-- one to get, and a kill only when the game's own words say so ("slain", "killed"):
			-- it counts a talk or an escort as a monster too, and "Kill" must never name a friend
			local text = o.text or ""
			local kill = o.type == "monster" and (text:find("%f[%a]slain%f[%A]") or text:find("%f[%a]killed%f[%A]") or NR.slain(NR.bare(text))) and true or false
			out[#out + 1] = { i = i, words = words, name = who, one = tonumber(o.numRequired) == 1 and (kill or o.type == "item") }
		end
	end
	return out
end

-- The quests in your log, whether or not any road walks them.
local function logQuests()
	local out = {}
	local cql = ql()
	if cql.GetNumQuestLogEntries and cql.GetInfo then
		for i = 1, cql.GetNumQuestLogEntries() or 0 do
			local info = cql.GetInfo(i)
			if info and not info.isHeader and not info.isHidden and info.questID then
				out[#out + 1] = { id = info.questID, title = info.title, level = info.level }
			end
		end
	end
	return out
end

-- How far a named target is worth walking to: its share of the quest's XP has to pay for the
-- way there and back and the fight at what a level usually pays you a second (the road's own
-- clock, Data/PaceClock.lua). Worth not known: N.TARGET. Never under a fight's reach.
local function targetReach(q, parts)
	local me = UnitLevel and UnitLevel("player") or 1
	local pay = G.pay and G.pay(G.about and G.about(q), me)
	local side = (UnitFactionGroup and UnitFactionGroup("player") or ""):sub(1, 1)
	local clock = NR.paceClock and NR.paceClock[side]
	clock = clock and G.pace and clock[(G.pace())]
	local l = math.min(me, 47)                 -- (the clock runs short above this: Splits.lua S.ASK_TOP)
	local curve = NR.splits and NR.splits.CURVE
	if not (pay and clock and clock[l] and clock[l] > 0 and curve and curve[l]) then return N.TARGET end
	local secs = (pay / math.max(1, parts)) / (curve[l] / clock[l]) - N.own.killSecs()
	local speed = (NR.travel and NR.travel.RUN or 7) * N.own.ratio()      -- on foot, always: the list is not re-made when you mount up
	return math.max(N.FIGHT, math.min(N.TARGET_MAX, secs * speed / 2))
end
N.targetReach = targetReach

-- Your own pace, learned from play: how long a kill takes you (the gap between one fight's end
-- and the next, while you are working a field) and how much of your run speed the ground gives
-- you (a straight line over two seconds of running). Two averages per character, nothing on
-- screen; the fixed guesses stand until there is enough play to trust.
local O = {}
N.own = O
O.KILLS, O.STEPS = 8, 40
local function ema(o, key, nkey, v)
	local n = o[nkey] or 0
	o[key] = (n == 0 or not o[key]) and v or o[key] + (v - o[key]) / math.min(n + 1, 20)
	o[nkey] = n + 1
end
local function seen(key) return NakisRoadChar and NakisRoadChar.own and NakisRoadChar.own[key] end
function O.killSecs()
	local k = seen("k")
	return (k and (seen("kn") or 0) >= O.KILLS) and math.max(15, math.min(90, k)) or N.KILL_S
end
function O.ratio()
	local r = seen("r")
	return (r and (seen("rn") or 0) >= O.STEPS) and math.max(0.6, math.min(1, r)) or 1
end
function O.workScale() return O.killSecs() / N.KILL_S end
function O.rides() return seen("m") or false end       -- you were seen on a mount of your own
local function mine()
	if not NakisRoadChar then return end
	NakisRoadChar.own = NakisRoadChar.own or {}
	return NakisRoadChar.own
end
local lastEnd
NR.on("PLAYER_REGEN_ENABLED", function()
	local now, o = GetTime(), mine()
	if o and lastEnd and now - lastEnd >= 5 and now - lastEnd <= 120 and not (UnitIsDeadOrGhost and UnitIsDeadOrGhost("player")) then
		ema(o, "k", "kn", now - lastEnd)
	end
	lastEnd = now
end)
local px, py, pt, pc
function O.step(now)
	local x, y
	if UnitPosition then x, y = UnitPosition("player") end
	local cur = NR.speed() or 0
	local taxi = UnitOnTaxi and UnitOnTaxi("player")
	local ride = (IsMounted and IsMounted()) or taxi or (IsFlying and IsFlying()) or (IsSwimming and IsSwimming())
	local o = mine()
	if o and not o.m and not taxi and IsMounted and IsMounted() then o.m = true end
	if o and x and px and pc and pc > 0 and cur > 0 and not ride and now - pt > 1.5 and now - pt < 3 then
		local r = math.sqrt((x - px) ^ 2 + (y - py) ^ 2) / (cur * (now - pt))
		if r <= 1.05 then ema(o, "r", "rn", r) end
	end
	px, py, pt, pc = x, y, now, ride and 0 or cur
end

-- Back to your body: as a ghost the arrow leads to the corpse (the game knows it on the map you
-- stand on), and gives the road back the moment you are alive, or the trip it broke into. The card says so all
-- the while (N.dead, over the step).
local body, taken, deadSaid, broke
function N.dead()
	if IsInInstance and IsInInstance() then return end      -- (a friend may wake you there, and a battleground does)
	if UnitIsGhost and UnitIsGhost("player") then return body and NR.opt("arrow") and "First follow the arrow to your body to live again." or "First walk to your body to live again.", "Back to your body." end
	if UnitIsDead and UnitIsDead("player") then return "You died. Click Release Spirit.", "Click Release Spirit." end      -- (and a short one, for a narrow card)
end
function N.body()
	local A = NR.arrow
	if body and not (A and A.trip == body) then body, taken, broke = nil, true, nil end      -- someone else took the arrow: leave it until you are alive
	local ghost = UnitIsGhost and UnitIsGhost("player")
	if not ghost then taken = nil end
	if ghost and not taken and A and A.detour and C_DeathInfo and C_DeathInfo.GetCorpseMapPosition and C_Map then
		-- the map you stand on may not hold it (you died over the border): then the one round it, up to the continent
		local map = C_Map.GetBestMapForUnit("player")
		local x, y
		for _ = 1, 5 do
			local v = map and C_DeathInfo.GetCorpseMapPosition(map)
			if v then x, y = v:GetXY() end
			if not map or x and y and x > 0 then break end
			local info = C_Map.GetMapInfo and C_Map.GetMapInfo(map)
			map = info and info.parentMapID and info.parentMapID > 0 and info.parentMapID or nil
		end
		if x and y and x > 0 and (not body or body[1] ~= map) then
			if not body then      -- (a dungeon's trip goes on by itself: Dungeon.lua D.takeBack)
				local D, S = NR.dungeon, NR.side
				broke = not (D and (D.here() or D.tripOf and not (S and S.elsewhere()))) and A.trip or nil
			end
			A.detour({ map, x * 100, y * 100 }, "Your body", true)
			body = A.trip
		end
	elseif body then
		if A and A.trip == body then A.detour(broke) end
		body, broke = nil, nil
	end
	local say = N.dead()
	if say ~= deadSaid then deadSaid = say if NR.window then NR.window.draw() end end
end
for _, e in ipairs({ "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST" }) do NR.on(e, function() N.body() end) end

-- Enemy town ahead: the straight way from where you stand to the step you are on runs through a
-- town of the other side (Data/Towns.lua). Only a note; the route and the arrow are untouched.
-- Looked at once per step and map (the 2 s look, never per frame), and named once: not again for
-- the same town within N.TOWN_AGAIN seconds, so a string of steps past Southshore is one line, not
-- five. Quiet mutes it. The card says the line (Window.lua); this only names the town.
N.TOWN_AGAIN = 600
local townFor = {}                   -- the last look: step, map and what it found, written over
local function point(m, x, y)
	local c, wx, wy = NR.travel.world(m, x, y)
	return c, wx, wy
end
function N.townLook()
	local cur, idx = G.current()
	local T = NR.travel
	local map, mx, my
	if T and T.where then map, mx, my = T.where() end
	if not (cur and cur.pos and map and cur.pos[1] == map and NR.towns) then return nil end
	if townFor.idx == idx and townFor.map == map then return townFor.name, townFor.side end
	townFor.idx, townFor.map, townFor.name, townFor.side = idx, map, nil, nil
	local mine = (UnitFactionGroup and UnitFactionGroup("player") or ""):sub(1, 1)
	local c, ax, ay = point(map, mx, my)
	local _, bx, by = point(map, cur.pos[2], cur.pos[3])
	if not (c and ax and bx) then return nil end
	local dx, dy = bx - ax, by - ay
	local len2 = dx * dx + dy * dy
	if len2 < 40000 then return nil end                  -- under 200 yards: no town in the way
	-- (only this map's towns are read out of the list: nothing is made for the other forty)
	if NR.towns:sub(1, 1) ~= ";" then NR.towns = ";" .. NR.towns end
	for x, y, r, side, name in NR.towns:gmatch(";" .. map .. ",([%d.]+),([%d.]+),(%d+),(%a),([^;]+)") do
		if side ~= mine and mine ~= "" then
			local _, tx, ty = point(map, tonumber(x), tonumber(y))
			if tx then
				local t = math.max(0, math.min(1, ((tx - ax) * dx + (ty - ay) * dy) / len2))
				local px, py = ax + t * dx - tx, ay + t * dy - ty
				if px * px + py * py < tonumber(r) ^ 2 and ((tx - bx) ^ 2 + (ty - by) ^ 2 > 3600) then
					townFor.name, townFor.side = name, side
					break
				end
			end
		end
	end
	return townFor.name, townFor.side
end
-- name and side ("A" or "H") of the enemy town on the straight way to this step, until it is
-- said (G.enemyTownSaid); else nil
local townSaid
local townAt = {}                    -- [town] = when it was last said
function G.enemyTown()
	local name, side = N.townLook()
	if not name then return nil end
	local _, idx = G.current()
	if townSaid == idx or NR.opt("quiet") then return nil end
	if townAt[name] and GetTime() - townAt[name] < N.TOWN_AGAIN then return nil end
	return name, side
end
function G.enemyTownSaid()
	local _, idx = G.current()
	townSaid = idx
	if townFor.idx == idx and townFor.name then townAt[townFor.name] = GetTime() end
end

-- The Argent Dawn Commission: Scourgestones only drop while it is worn. On a step
-- in the Plaguelands, carrying it but not wearing it: one quiet note, once per step, at most every
-- N.ADC_AGAIN seconds. A heads-up only; the guide never swaps your gear.
N.ADC_ITEM, N.ADC_NAME, N.ADC_AGAIN = 12846, "Argent Dawn Commission", 900   -- the trinket; next to the Valor Token (12844) in our item data
N.ADC_MAPS = { [1422] = true, [1423] = true }          -- Western and Eastern Plaguelands
local adcSaid, adcAt = nil, -math.huge
function G.commission()
	local s, idx = G.current()
	if not (s and s.pos and N.ADC_MAPS[s.pos[1]]) or adcSaid == idx then return false end
	if NR.opt("quiet") or GetTime() - adcAt < N.ADC_AGAIN then return false end
	-- by id, and by name as well (the name is what the game shows; both must agree that it is off)
	local carried = NR.itemCount(N.ADC_ITEM) > 0 or NR.itemCount(N.ADC_NAME) > 0
	if not carried or NR.wears(N.ADC_ITEM) or NR.wears(N.ADC_NAME) then return false end
	return true
end
function G.commissionSaid()
	local _, idx = G.current()
	adcSaid, adcAt = idx, GetTime()
end

-- A step's words, cut into the quest and who it is with. Only for a step that offers something:
-- most steps of a road offer nothing, and cutting every one of them made 4,700 strings a minute
-- of play. One plain function, so no closure is made per step either.
local function wordsOf(split, s)
	if split then return split(s) end
	return s.text or "", nil
end

local flights, flightRev, flightFor = {}, nil, nil   -- flight paths not learned, kept between looks (flightRev: how many you knew then)

-- Works out what could go in the box. Only quests the road won't reach in the next few
-- steps; the road's own look-ahead already takes anything closer than that.
function N.gather()
	dirty = false
	for k = #list, 1, -1 do list[k] = nil end
	for k in pairs(spotPool) do spotPool[k] = nil end
	for k, e in pairs(byKey) do
		if e.kind ~= "flight" then spotPool[k] = e.spots end
		byKey[k] = nil
	end
	-- flight paths not learned yet, road or no road (71 points: a handful of numbers each)
	-- (worked out once, and again only when you learn one: the list is re-made often, and
	-- this part of it must cost nothing then)
	local T = NR.travel
	if NakisRoadChar and NR.flights and T and T.flightNew and T.world then
		local known = 0      -- (counted, not trusted: a reset or another character changes it too)
		for _ in pairs(NakisRoadChar.taxi or {}) do known = known + 1 end
		if flightRev ~= known or flightFor ~= NakisRoadChar then
			flightRev, flightFor, flights = known, NakisRoadChar, {}
			-- The game only lists what you know while a flight map is open. Where it has shown us
			-- one on this continent, "not learned" is true; where it never has, the box only says
			-- to visit, which is true either way (and that visit tells us the rest).
			local shown = {}
			for id, f in pairs(NR.flights) do
				if T.flightNew(id) then
					local c = T.world(f[1], f[2], f[3])
					if c and shown[c] == nil then shown[c] = T.mapSeen(c) end
					local words = c and shown[c] and "Learn the flight path at %s" or "Visit the flight master at %s"
					local fname = type(f[5]) == "string" and (f[5]:match("^[^,]+") or f[5]) or "this flight master"
					local e = { kind = "flight", q = "fp" .. id, id = "fp" .. id, text = words:format(fname), spots = {}, unsure = not (c and shown[c]) }
					spot(e, { f[1], f[2], f[3] })
					if e.pos then flights[#flights + 1] = e end
				end
			end
		end
		for _, e in ipairs(flights) do
			byKey[keyOf(e.kind, e.q)] = e
			list[#list + 1] = e
		end
	end
	local route = G.route
	if not (route and NakisRoadChar) then return list end
	-- `soon`: what the guide reaches in a moment, left to it. Work (a fight, a target) is left out only while the card says it
	-- anyway, in its coming steps or under "Also nearby". Folded small it has neither, and nothing named the quests with work
	-- right where you are. So with a folded card the box names those, at any level, as the open card does.
	local soon, seen, left = {}, {}, {}
	local said, camp = soon, nil
	local cur = G.current and G.current()
	if cur and cur.q then soon[cur.q] = true end
	if folded then
		said, camp = { [cur and cur.q or 0] = true }, G.campQuests and G.campQuests() or nil
	end
	for _, i in ipairs(G.upcoming and G.upcoming(N.SOON) or {}) do
		local s = route.steps[i]
		if s and s.q then soon[s.q] = true end
	end
	local map = NR.travel and NR.travel.where and NR.travel.where()
	local me = UnitLevel and UnitLevel("player") or 1
	-- the road: every step of it, so a quest with work in two places offers whichever is near
	local split = NR.window and NR.window.split
	for i, s in ipairs(route.steps or {}) do
		local q = s.q
		if q and not (s.k == "do" and said or soon)[q] then
			local todo = not G.todo or G.todo(i)
			local qlv = G.qlevel and G.qlevel(q) or nil
			local about = G.about and G.about(q) or nil
			if s.k == "accept" and NakisRoadChar.skipped and NakisRoadChar.skipped[i] then left[q] = true end
			if s.k == "turnin" and inLog(q) and finished(q) and todo then
				seen[q] = true
				local quest, who = wordsOf(split, s)
				local to = (who or ""):gsub("^hand in ?", "")
				add("handin", q, to ~= "" and ("Hand in %s %s"):format(quest, to) or ("Hand in %s"):format(quest), G.posOf and G.posOf(s))
			elseif s.k == "do" and inLog(q) and not finished(q) and (camp and camp[q] or fits("fight", qlv) and not (G.lowStep and G.lowStep(about, me))) and todo then
				local need = needs(q)[1]
				local quest = wordsOf(split, s)
				add("fight", q, need and need.words and ("%s for %s"):format(need.words, quest) or ("Work on %s"):format(quest), G.posOf and G.posOf(s))
			elseif s.k == "accept" and not s.use and not inLog(q) and not (G.handedIn and G.handedIn(q)) and not seen[q]
				and fits("pickup", s.ql or qlv) and not (G.lowStep and G.lowStep(s, me)) and (not G.pickupReady or G.pickupReady(s)) and todo then
				seen[q] = true
				local quest, who = wordsOf(split, s)
				add("pickup", q, ("Pick up %s %s"):format(quest, who or ""):gsub("%s+$", ""), s.pos)
			end
		end
	end
	-- quests for a dungeon of yours, from whoever gives them on this map: most are on no route.
	-- At any level: they are for the run.
	if NR.dungeon and NR.dungeon.nearby and not (G.mine and G.mine()) then
		NR.dungeon.nearby(map, function(q, name, giver, at, dungeon)
			if soon[q] or left[q] or G.isLeft and G.isLeft(q) then return end
			local e = add("pickup", q, ("Pick up %s from %s"):format(name, giver), at)
			e.reach, e.rank, e.dungeon = N.DUNGEON, 2.5, dungeon      -- (before work around you, which stays there)
		end)
	end
	-- the quest log, road or no road: where its work is, from the spawn data and the game
	for _, e in ipairs(logQuests()) do
		local q = e.id
		local done = finished(q)
		if not (done and soon or said)[q] then
			if done then
				if not byKey[keyOf("handin", q)] then   -- the road has no hand-in for it here: the game's spot, else the quest book's
					local title = e.title or titleOf(q) or "it"
					local at = G.clientSpot and G.clientSpot(q, map)
					if at then
						add("handin", q, ("Hand in %s"):format(title), at)
					elseif NR.cleanup and NR.cleanup.ledger and NR.qdb and not G.about(q) then
						local info = NR.qdb.get(q)
						local t = info and info.taker
						if t and t.pos then add("handin", q, ("Hand in %s to %s"):format(title, t.name or "the NPC who takes it"), t.pos) end
					end
				end
			elseif not G.isLeft(q) and (camp and camp[q] or fits("fight", (e.level and e.level > 0 and e.level) or G.qlevel(q))) then
				local list_ = needs(q)
				local text
				for _, n in ipairs(list_) do
					if map and NR.spawnsFor then
						local sps = NR.spawnsFor(q, n.i, map)
						-- one to kill, and only a handful of places it can be: a named target
						local places, named = 0, n.one and #sps > 0
						for _, sp in ipairs(sps) do
							places = places + #(sp.pts or {})
							if sp.kind ~= "npc" or (sp.rate and sp.rate < 50) then named = false end
						end
						named = named and places <= N.FEW
						for _, sp in ipairs(sps) do
							local title = e.title or titleOf(q) or "it"
							local words = n.words and ("%s for %s"):format(n.words, title) or ("Work on %s"):format(title)
							local f
							if named then
								-- a quest named after its target says the name once ("Kill Verog the Dervish")
								-- (either way round: "WANTED: Tharil'zun" holds the name too)
								if n.name and (n.name:lower():find(title:lower(), 1, true) or title:lower():find(n.name:lower(), 1, true)) then words = n.words end
								f = byKey[keyOf("target", q, n.i)] or add("target", q, words, nil, n.i)
								f.reach = f.reach or targetReach(q, #list_)
							else
								f = byKey[keyOf("fight", q)] or add("fight", q, words)
							end
							for _, pt in ipairs(sp.pts or {}) do spotAt(f, map, pt[1], pt[2]) end
						end
					end
				end
				local f = byKey[keyOf("fight", q)]
				if f then   -- the game's own marker for it too, when it is on this map
					local at = G.clientSpot and G.clientSpot(q, map)
					if at and at[1] == map then spot(f, at) end
				end
			end
		end
	end
	return list
end

local REACH = { handin = N.HANDIN, target = N.TARGET, fight = N.FIGHT, pickup = N.PICKUP, flight = N.FLIGHT }
local RANK = { handin = 1, target = 2, fight = 3, pickup = 4, flight = 5 }   -- a quest thing first: the flight master waits

local function rankOf(e) return e.rank or RANK[e.kind] end

-- How far each one is from where you stand; the best one in reach, or nil. A candidate with
-- several spots is as far as its nearest one on this continent, and that spot is where the
-- arrow takes you.
local zoneUp       -- the zone the box is offering, once it has been raised
local function askTrip(H, w)
	lowPick.kind, lowPick.text, lowPick.q, lowPick.one, lowPick.trip = "trip", H.where(w), H.ask(w), nil, w
	return lowPick
end
function N.look()
	if not NR.opt("nearby") then return nil end      -- switched off: not even the list is made
	local small = NR.opt("compact") and true or false
	if small ~= folded then folded, dirty = small, true end      -- (what the card says itself changed with it)
	if dirty then N.gather() end
	local pick = N.pick
	if UnitOnTaxi and UnitOnTaxi("player") then return nil end   -- on a flight path: nothing to detour to
	if UnitIsGhost and UnitIsGhost("player") then return nil end  -- a ghost walks to the body, nothing else
	if not (NR.travel and NR.travel.where and NR.travel.world) then return nil end
	local map, mx, my = NR.travel.where()
	if not map then return nil end
	local hc, hx, hy = NR.travel.world(map, mx, my)
	if not hc then return nil end
	-- you just skipped a quest: was it us, you, or the moment? (Learn.lua; it lets go by itself)
	local o = NR.learn and NR.learn.asking and NR.learn.asking()
	if o then
		lowPick.kind, lowPick.text, lowPick.q, lowPick.one = "why", G.titleOf(o.step), (o.wrong and "wrong" or "why") .. o.key, nil
		lowPick.wrong = o.wrong
		return lowPick
	end
	-- the step you are walking to is an escort or an elite: your call first, before the walk
	-- (the same box as every other question)
	local ask, what, elite, aq = nil, nil, nil, nil
	if G.askOffer and not NR.atSixty then ask, what, elite, aq = G.askOffer() end
	if ask then
		lowPick.kind, lowPick.text, lowPick.q, lowPick.one, lowPick.what, lowPick.elite = "ask", ask, "ask" .. tostring(aq or ""), true, what, elite
		return lowPick
	end
	local t = now()
	local busy = inCombat()   -- mid-fight is no time to name another
	-- a guide you just started, with finished quests waiting elsewhere on this continent: asked before it begins
	local H = not NR.atSixty and NR.trip or nil      -- (at 60 there is no guide to start)
	local w = H and H.offer()
	if w and busy and not (pick and pick.kind == "trip") then w = nil end
	-- where the step you are walking to lies, for the question below and for flight masters a little off the way there
	local nx, ny
	local cur = G.current and G.current()
	local cp = cur and cur.pos
	if cp and cp[1] then
		local nc, wx, wy = NR.travel.world(cp[1], cp[2], cp[3])
		if nc == hc then nx, ny = wx, wy end
	end
	-- (at work on the first of it with the question unanswered: you have begun, so it steps back and what is beside you is said)
	if w and G.fresh and cur and cur.k == "do" and nx and (nx - hx) ^ 2 + (ny - hy) ^ 2 <= G.AT_WORK * G.AT_WORK then G.fresh = nil end
	if w and G.fresh then return askTrip(H, w) end
	-- on a hand-in trip: where to next and how many are left, and the x stops it
	-- (before anything beside you: you said yes to the trip, and this is where it ends)
	local left, togo
	if H then left, togo = H.left() end
	if left then
		lowPick.kind, lowPick.text, lowPick.q, lowPick.one = "tour", left, "tour" .. togo, togo
		return lowPick
	end
	-- a short hop to hand some in (Trip.lua H.hop): asked between two pieces of work, never at one or in a fight
	local hop = H and not busy and not (cur and cur.k == "do" and nx and (nx - hx) ^ 2 + (ny - hy) ^ 2 <= G.AT_WORK * G.AT_WORK) and H.hop() or nil
	local campQs = G.campQuests and G.campQuests() or nil
	local best, bestD, bestSpot, bestEff
	for _, e in ipairs(list) do
		local mate = campQs and e.kind == "fight" and campQs[e.q] or false      -- work in the very camp of your step
		if (folded or not mate) and not (NR.atSixty and e.kind ~= "flight") then
			local d, near
			local sp = e.spots
			for b = 0, ((e.n or 0) - 1) * 6, 6 do
				if sp[b + 4] == hc then
					local dd = math.sqrt((sp[b + 5] - hx) ^ 2 + (sp[b + 6] - hy) ^ 2)
					if not d or dd < d then d, near = dd, b end
				end
			end
			if d then
				local reach = e.reach or mate and G.CAMP_RADIUS or REACH[e.kind]
				-- one up now holds a little past its reach, so the edge never flickers it: the far reach of a flight
				-- master and the detour it may cost hold the same way (a few yards either side of 200 flickered it)
				local up = pick and pick.id == e.id and pick.kind == e.kind
				local hold = up and N.FLIGHT_HOLD or 1
				if e.kind == "flight" and nx and d <= N.FLIGHT_FAR * hold then
					local fx, fy = sp[near + 5], sp[near + 6]
					local off = d + math.sqrt((fx - nx) ^ 2 + (fy - ny) ^ 2) - math.sqrt((hx - nx) ^ 2 + (hy - ny) ^ 2)
					if off <= N.FLIGHT_OFF * hold then reach, e.far = N.FLIGHT_FAR, true end
				end
				-- the last one shown, walked away from: you passed on it; keep it quiet a while
				-- (a flight master stays put and loses nothing by waiting: quiet until you reload)
				if N.shown == e.id and d > (e.far and N.FLIGHT_FAR or reach) * N.GONE then   -- offered from farther: walked away from farther
					if e.kind == "flight" then waved[e.id] = true else quiet[e.id] = t + N.QUIET end
					N.shown = nil
				end
				-- (a dungeon's pickup is offered from far off: a flight master or another giver is up before you are that far
				-- away, so each is remembered by itself, and rests once you are out of its reach)
				if told[e.id] and d > reach * N.HOLD then told[e.id], quiet[e.id] = nil, t + N.QUIET end
				local holds = up and d <= reach * N.HOLD
				local shut = busy and e.kind == "target" and not up
				if (d <= reach or holds) and not shut and not waved[e.id] and (quiet[e.id] or 0) <= t then
					local eff = up and d * N.KEEP or d      -- (two of a kind about as far: the one up stays up)
					if not best or rankOf(e) < rankOf(best) or (rankOf(e) == rankOf(best) and eff < bestEff) then best, bestD, bestSpot, bestEff = e, d, near, eff end
				end
			end
		end
	end
	if hop and not (best and best.kind == "handin") then return askTrip(H, hop) end      -- (one to hand in right here goes first)
	if best then
		best.d = bestD
		local sp, b = best.spots, bestSpot
		local p = best.at                  -- one table per candidate, filled with the nearest spot
		if not p then p = {} best.at = p end
		p[1], p[2], p[3] = sp[b + 1], sp[b + 2], sp[b + 3]
		best.pos, best.c, best.x, best.y = p, sp[b + 4], sp[b + 5], sp[b + 6]
		return best
	end
	if NR.sixty.view() then return nil end      -- the offers below are all about leveling
	-- finished quests piled up elsewhere while you were at it: the same question, when the box is free
	if w then return askTrip(H, w) end
	-- Just your quests is on: the box says so, and a click brings the whole road back (no offers
	-- of other zones, paces or quests to leave meanwhile: you asked for your own log)
	if G.mine and G.mine() then
		lowPick.kind, lowPick.text, lowPick.q, lowPick.one = "mine", G.mineWords and G.mineWords() or "Just your quests", "mine", nil
		return lowPick
	end
	-- nothing close by: the box is free for the one thing the guide would ask you about, the
	-- quests ahead that you have grown past (G.lowOffer; asked once per level)
	local words, low = nil, nil
	if G.lowOffer then words, low = G.lowOffer() end
	if words then
		lowPick.kind, lowPick.text, lowPick.q, lowPick.one = "low", words, "low" .. (UnitLevel and UnitLevel("player") or 0), low and #low == 1 or false
		return lowPick
	end
	-- ... or a zone that pays more, once you are at the top of this one (Road.lua R.better)
	local zone = NR.road and NR.road.better and NR.road.better()
	-- (never first raised mid-fight: you mostly reach a zone's top level on a kill)
	if not zone then zoneUp = nil end
	if zone then
		-- held back by a fight: nothing else takes its place meanwhile (one change, after the fight)
		if zoneUp ~= zone.key and busy then return nil end
		zoneUp = zone.key
		lowPick.kind, lowPick.text, lowPick.q, lowPick.one, lowPick.zone = "zone", N.zoneWords(zone), "zone" .. zone.key, nil, zone
		return lowPick
	end
	-- ... or about your pace, when the last levels ran slow (Splits.lua S.paceOffer)
	local was
	if NR.splits and NR.splits.paceOffer then words, was = NR.splits.paceOffer() end
	if words then
		lowPick.kind, lowPick.text, lowPick.q, lowPick.one, lowPick.was = "pace", words, "pace", nil, was
		return lowPick
	end
	-- ... or, once per character, when your log holds many of this road's quests: just do those?
	words = G.ownOffer and G.ownOffer()
	if words then
		lowPick.kind, lowPick.text, lowPick.q, lowPick.one = "own", words, "own", nil
		return lowPick
	end
	-- ... or a dungeon that fits your level, once each, at a calm moment (Dungeon.lua D.offer)
	local dun = not busy and NR.dungeon and NR.dungeon.offer and NR.dungeon.offer()
	if dun then
		lowPick.kind, lowPick.text, lowPick.q, lowPick.one, lowPick.dungeon = "dungeon", dun.words, "dungeon" .. dun.key, nil, dun
		return lowPick
	end
	return nil
end

-- "40 yd", rounded to tens: a box that changed its figure every step would only flicker.
function N.far(d) return ("%d yd"):format(math.max(10, math.floor((d or 0) / 10 + 0.5) * 10)) end

lowPick = { kind = "low" }
local trip   -- the arrow detour this box set, if any
local function endTrip()
	local mine = trip and NR.arrow and NR.arrow.trip == trip
	if trip and trip == broke then broke = nil end
	trip = nil
	if mine then NR.arrow.detour(nil) end
end

-- Takes a new look; redraws the card only when the box comes, goes, or says something new.
local lastSig     -- what the box said last: the offers share one table, so it is compared by its words
local callWas
function N.update()
	local was, best = N.pick, N.look()
	-- close enough now (or no more) to ask for friends for an elite: the card's words for it follow
	local s = G.route and G.index and G.route.steps[G.index]
	local call = s and s.elite and s.q and G.callTime(s) and s.q or nil
	local turned = call ~= callWas
	callWas = call
	local sig = best and (best.kind .. "|" .. tostring(best.id or best.q) .. "|" .. (best.text or "")) or nil
	local same = was and best and sig == lastSig
	lastSig = sig
	N.pick = best
	if best then N.shown = best.id or best.q end
	if best and best.kind == "pickup" and best.dungeon then told[best.id] = true end
	if not best and trip then endTrip() end
	if same then
		if N.far(was.d) ~= N.far(best.d) and NR.window and NR.window.nearFar then NR.window.nearFar() end
		if turned and NR.window and NR.window.draw then NR.window.draw() end
		return
	end
	if was or best or turned then
		if was and trip then endTrip() end
		if NR.window and NR.window.draw then NR.window.draw() end
	end
end

-- What a flight master is, for who never met one (the card's box and its bottom line, Wants.lua).
NR.FLY = "Flight masters fly you from town to town for a little money, but only between towns where you've talked to theirs."
-- What the hover says of the current "While you're here" item, where the card's own words (Window.lua's nearBox) don't.
function N.tip(p)
	p = p or N.pick
	if not p then return nil end
	if p.kind == "why" and p.wrong then return "Your answer helps fix the right thing.", "Click x to leave it unanswered." end
	if p.kind == "why" then return "Skip a few of the same kind with \"Not for me\", and the guide shows you fewer of them.", "Don't feel like answering? Simply click the small x." end
	if p.kind == "dungeon" then return NR.dungeon.offerTip(p.dungeon) end
	if p.kind == "trip" then return NR.trip.tip(p.trip) end
	if p.kind == "tour" then return "Your finished quests, nearest first.", "Click x to stop and go back to your route." end
	return nil, p.dungeon and ("It's for a dungeon, %s."):format(p.dungeon) or p.unsure and "Talk to the flight master once and I'll know all your flight paths on this continent." or nil
end

-- The box's own buttons.
function N.wave()
	local p = N.pick
	if not p then return end
	if p.kind == "low" then if G.keepLow then G.keepLow() end N.update() return end
	if p.kind == "pace" then if NR.splits and NR.splits.keepPace then NR.splits.keepPace() end N.update() return end
	if p.kind == "zone" then if NR.road and NR.road.keepZone then NR.road.keepZone() end N.update() return end
	if p.kind == "why" then NR.learn.hush() N.update() return end
	if p.kind == "ask" then if G.askKeep then G.askKeep() end N.update() return end
	if p.kind == "mine" then if G.setMine then G.setMine(false) end return end           -- the x and the click agree: never a mode you can't see
	if p.kind == "own" then if G.ownKeep then G.ownKeep() end N.update() return end
	if p.kind == "dungeon" then NR.dungeon.keepQuesting(p.dungeon) N.update() return end   -- Keep questing
	if p.kind == "trip" then NR.trip.no() N.update() return end                             -- straight into the zone
	if p.kind == "tour" then NR.trip.stop() return end
	waved[p.id or p.q] = true
	endTrip()
	N.update()
end

function N.go()
	local p = N.pick
	if p and p.kind == "low" then if G.leaveLow then G.leaveLow() end N.update() return end
	if p and p.kind == "pace" then if NR.splits and NR.splits.takeSpeed then NR.splits.takeSpeed() end N.update() return end
	if p and p.kind == "zone" then if NR.road and NR.road.takeZone then NR.road.takeZone(p.zone) end N.update() return end
	if p and p.kind == "why" then return end                                                   -- (its three words answer it)
	if p and p.kind == "ask" then if G.askSkip then G.askSkip() end N.update() return end
	if p and p.kind == "mine" then if G.setMine then G.setMine(false) end return end
	if p and p.kind == "own" then if G.setMine then G.setMine(true) end return end
	if p and p.kind == "dungeon" then NR.dungeon.takeOffer(p.dungeon) N.update() return end   -- Do it
	if p and p.kind == "trip" then NR.trip.yes(p.trip) return end                                    -- Hand them in
	if p and p.kind == "tour" then return end                                                  -- (only its x stops it)
	if not (p and p.pos and NR.arrow and NR.arrow.detour) then return end
	if trip and NR.arrow.trip == trip then endTrip()
	else
		NR.arrow.detour({ p.pos[1], p.pos[2], p.pos[3] }, p.text)   -- map, x, y as 0-100, like every step
		trip = NR.arrow.trip
	end
	if NR.window and NR.window.nearFar then NR.window.nearFar() end
end
N.going = function() return trip ~= nil and NR.arrow and NR.arrow.trip == trip end

function N.forget() dirty = true end

local tick
tick = NR.timed(function()
	if NR.later("near") then return C_Timer.After(0, tick) end      -- (a kill or hand-in is being worked through in this frame)
	if C_Timer and C_Timer.After then C_Timer.After(NR.city and N.TICK_CITY or N.TICK, tick) end   -- first, so one error never stops the looks
	if not NR.city then O.step(GetTime()) end
	N.body()
	N.townLook()
	if NR.dungeon and NR.dungeon.passing and NR.dungeon.passing() and NR.window and NR.window.draw then NR.window.draw() end
	if not NR.atSixty then G.rideLook() end
	N.update()
end, "While you're here")

NR.onBatch("quests", function() dirty = true end)
NR.on("ZONE_CHANGED_NEW_AREA", function() dirty = true end)
NR.on("ZONE_CHANGED", function() dirty = true end)
NR.on("ZONE_CHANGED_INDOORS", function() dirty = true end)
NR.on("PLAYER_LEVEL_UP", function() dirty = true end)
NR.on("PLAYER_ENTERING_WORLD", function()
	if N.started then return end
	N.started = true
	if C_Timer and C_Timer.After then C_Timer.After(N.TICK, tick) end
end)

G.follow(function() dirty = true end, true)
