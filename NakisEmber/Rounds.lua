-- Rounds: a pickup or a kill that can be at one of several places. The arrow used to stand on
-- the one place the road wrote down, whether or not anything was there.
--
-- Now the step in hand walks them: the road's own
-- place first, and when you have stood there a few seconds with nothing to fight, the nearest
-- place you have not looked at yet, round and round until the step is done.
--   a pickup    from a drop or a thing you click: Data/Rounds.lua (route/build_rounds.py)
--   a kill      one named mob with a handful of spawns: the spawn data (NR.spawnsFor)
-- Only the step in hand has a round, and only while it has one does anything tick (every
-- R.TICK seconds, never per frame); every other step costs nothing.
local _, NR = ...
if NR.twin then return end
local G = NR.guide
local R = {}
NR.round = R

R.TICK = 2             -- seconds between looks
R.ARRIVE = 30          -- yards: this close and you can see whether it is there
R.STAY = 3             -- looks in a row at a place before the arrow moves on (4 to 6 seconds)
R.MOST = 8             -- a kill with more spawns than this is a field, not a round
R.APART = 80           -- yards: a round needs two places at least this far apart
R.GROUP = 15           -- map units: a walking round belongs to the step whose place sits this near its middle

local QL = NR.questLog
function R.current() return G.current and G.current() end   -- the step in hand
local cur                -- { step, spots = { {map, x, y, c, wx, wy} }, i, seen = {}, here = looks at this place }
local made = setmetatable({}, { __mode = "k" })   -- step -> its places, or false

local function world(sp)
	if sp.c == nil and NR.travel then
		local c, x, y = NR.travel.world(sp[1], sp[2], sp[3])
		sp.c, sp.wx, sp.wy = c or false, x, y
	end
	return sp.c, sp.wx, sp.wy
end

local function apart(spots)
	for a = 1, #spots do
		local ca, xa, ya = world(spots[a])
		for b = a + 1, #spots do
			local cb, xb, yb = world(spots[b])
			if ca and ca == cb and (xa - xb) ^ 2 + (ya - yb) ^ 2 >= R.APART * R.APART then return true end
		end
	end
	return false
end

-- Is one of these walking foes ("npc@map:...|npc@...") still to be killed, by this very step? Where the spawn data doesn't
-- say whose objective he is: yes, as long as the step is open.
function R.wanted(step, groups)
	local objs = QL.GetQuestObjectives and QL.GetQuestObjectives(step.q)
	if not (objs and #objs > 1 and NR.spawnRefs and G.opens) then return true end
	for group in groups:gmatch("[^|]+") do
		local npc, known = tonumber(group:match("^(%d+)@")), false
		for i in ipairs(objs) do
			for _, ref in ipairs(NR.spawnRefs(step.q, i) or {}) do
				if ref.kind == "npc" and ref.id == npc then
					known = true
					if G.opens(step, i) then return true end
				end
			end
		end
		if not known then return true end
	end
	return false
end

-- Every place a step can be done at, or nil when it has only the one.
function R.spots(step)
	local known = made[step]
	if known ~= nil then return known or nil end
	local spots
	local q = step.q
	if step.k == "accept" and (step.use or step.obj) and NR.rounds and NR.rounds[q] and step.pos then
		local map, rest = NR.rounds[q]:match("^(%d+):(.*)$")
		if tonumber(map) == step.pos[1] then
			spots = {}
			for x, y in rest:gmatch("([%d.]+),([%d.]+)") do spots[#spots + 1] = { step.pos[1], tonumber(x), tonumber(y) } end
		end
	elseif step.k == "do" and q and step.pos and NR.walkRounds and NR.walkRounds[q] and R.wanted(step, NR.walkRounds[q]) then
		-- one foe with a single spawn who walks a road (Aean Swiftriver's kind): walk the road
		-- one or more groups ("a|b"): the one whose places sit around the step's own place
		local bestD
		for group in NR.walkRounds[q]:gmatch("[^|]+") do
			local map, rest = group:match("^%d+@(%d+):(.*)$")
			if tonumber(map) == step.pos[1] and R.wanted(step, group) then
				local pts, cx, cy = {}, 0, 0
				for x, y in rest:gmatch("([%d.]+),([%d.]+)") do
					pts[#pts + 1] = { step.pos[1], tonumber(x), tonumber(y) }
					cx, cy = cx + tonumber(x), cy + tonumber(y)
				end
				if #pts > 0 then
					local d = (cx / #pts - step.pos[2]) ^ 2 + (cy / #pts - step.pos[3]) ^ 2
					if d <= R.GROUP * R.GROUP and (not bestD or d < bestD) then spots, bestD = pts, d end
				end
			end
		end
	elseif step.k == "do" and q and step.pos and NR.spawnsFor and QL.GetQuestObjectives then
		-- one to kill (the game's own word for it), and only a handful of places it can be
		for i, o in ipairs(QL.GetQuestObjectives(q) or {}) do
			local text = o.text or ""
			if not o.finished and (not G.opens or G.opens(step, i)) and tonumber(o.numRequired) == 1 and o.type == "monster"
				and (text:find("%f[%a]slain%f[%A]") or text:find("%f[%a]killed%f[%A]") or NR.slain(NR.bare(text))) then
				local pts, npc = {}, true
				for _, sp in ipairs(NR.spawnsFor(q, i, step.pos[1])) do
					if sp.kind ~= "npc" then npc = false end
					for _, pt in ipairs(sp.pts or {}) do pts[#pts + 1] = { step.pos[1], pt[1], pt[2] } end
				end
				if npc and #pts >= 2 and #pts <= R.MOST then spots = pts break end
			end
		end
	end
	if spots and (#spots < 2 or not apart(spots)) then spots = nil end
	made[step] = spots or false
	return spots
end

local function nearest(spots, c, x, y, skip)
	local best, bestD
	for i, sp in ipairs(spots) do
		if not (skip and skip[i]) then
			local sc, sx, sy = world(sp)
			if sc and sc == c then
				local d = (sx - x) ^ 2 + (sy - y) ^ 2
				if not bestD or d < bestD then best, bestD = i, d end
			end
		end
	end
	return best, bestD and math.sqrt(bestD)
end

local tick
local function begin(step, spots)
	cur = { step = step, spots = spots, seen = {}, here = 0, nth = 1 }
	-- the road's own place first: it is the one the road was planned around
	local c, x, y = NR.travel.world(step.pos[1], step.pos[2], step.pos[3])
	cur.i = (c and nearest(spots, c, x, y)) or 1
	if not R.running then
		R.running = true
		C_Timer.After(R.TICK, tick)
	end
end

-- Where the step in hand is to be looked for now: { map, x, y }, or nil when it has no round.
function R.pos(step)
	if not step or step ~= R.current() then return nil end
	if not (cur and cur.step == step) then
		local spots = R.spots(step)
		if not spots then cur = nil return nil end
		begin(step, spots)
	end
	return cur.spots[cur.i]
end

-- "2 of 4": the place of the round the arrow is on, counted in the order you visit them (the
-- first is always 1), for its label. nil off a round.
function R.count()
	if not (cur and cur.step == R.current()) then return nil end
	return cur.nth, #cur.spots
end

-- Something says it is here, or that you are not looking: the arrow holds.
local function busy()
	if UnitAffectingCombat and UnitAffectingCombat("player") then return true end
	if UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") then return true end
	if UnitOnTaxi and UnitOnTaxi("player") then return true end
	-- a live enemy in your sights: you found something to fight
	return (UnitExists and UnitExists("target") and UnitCanAttack and UnitCanAttack("player", "target")
		and not (UnitIsDead and UnitIsDead("target"))) and true or false
end

-- One look: standing at the place, nothing to fight, for R.STAY looks in a row: it is not here.
-- On to the nearest place not looked at yet (places within sight of where you stand are looked
-- at with it); all looked at: the round starts over with the nearest other place.
function R.look()
	if not cur or cur.step ~= R.current() then cur = nil return false end
	local map, mx, my = NR.travel.where()
	local c, x, y = nil, nil, nil
	if map then c, x, y = NR.travel.world(map, mx, my) end
	if not c then return true end
	local sc, sx, sy = world(cur.spots[cur.i])
	local at = sc == c and (sx - x) ^ 2 + (sy - y) ^ 2 <= R.ARRIVE * R.ARRIVE
	if not at or busy() then cur.here = 0 return true end
	cur.here = cur.here + 1
	if cur.here < R.STAY then return true end
	cur.here = 0
	local n = #cur.spots
	for i, sp in ipairs(cur.spots) do
		local pc, px, py = world(sp)
		if not cur.seen[i] and pc == c and (px - x) ^ 2 + (py - y) ^ 2 <= R.ARRIVE * R.ARRIVE then
			cur.seen[i] = true
			if i ~= cur.i then cur.nth = cur.nth + 1 end
		end
	end
	local nxt = nearest(cur.spots, c, x, y, cur.seen)
	if nxt then
		cur.nth = math.min(n, cur.nth + 1)
	else
		-- every place looked at: round again, from the nearest place that is not this one
		local skip = {}
		for i, sp in ipairs(cur.spots) do
			local pc, px, py = world(sp)
			if pc == c and (px - x) ^ 2 + (py - y) ^ 2 <= R.ARRIVE * R.ARRIVE then skip[i] = true end
		end
		nxt = nearest(cur.spots, c, x, y, skip)
		cur.seen, cur.nth = skip, 1
		for _ in pairs(skip) do cur.nth = cur.nth + 1 end
		cur.nth = math.min(n, cur.nth)
	end
	if nxt and nxt ~= cur.i then
		cur.i = nxt
		if NR.arrow and NR.arrow.aim then NR.arrow.aim() end
		if NR.pins and NR.pins.forget then NR.pins.forget() end
	end
	return true
end

tick = NR.timed(function()
	if R.look() then C_Timer.After(R.TICK, tick) else R.running = false end
end, "Rounds")

-- the quest log changed: a kill's places are asked again (an objective done has none)
NR.onBatch("quests", function()
	for step, spots in pairs(made) do
		if step.k == "do" then made[step] = nil end
	end
	if cur and cur.step.k == "do" then
		local spots = R.spots(cur.step)
		if spots and spots[1] and cur.spots[1] and #spots == #cur.spots and spots[1][2] == cur.spots[1][2] and spots[1][3] == cur.spots[1][3] then return end
		-- he is dead, or it is another's turn: the arrow goes to what is left at once
		cur = nil
		if NR.arrow and NR.arrow.aim then NR.arrow.aim() end
		if NR.pins and NR.pins.forget then NR.pins.forget() end
	end
end)

-- The guide's "where is this step" answers with the round's place for the step in hand.
local posOf = G.posOf
function G.posOf(step)
	return R.pos(step) or posOf(step)
end
