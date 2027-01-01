-- Walking paths from Shortest Path Forever, when you have it installed.
-- Shortest Path Forever (Cillian Berragan, GPL-3.0-or-later,
-- https://github.com/cjber/shortest-path-forever) bakes walkable ground, cave mouths, stairs and lifts
-- from the game's own files, and follows which floor you are on as you walk. Embertrace asks it, through
-- its public addon interface (ShortestPathForever.API.WalkPath), for the way on foot to the place the
-- arrow points at. Nothing of it is copied or shipped: no map, no code, only the call. Without it
-- installed, nothing here does anything.
--
-- When that walk is far longer than the straight line (a cave mouth, a tower's door, the foot of a
-- stair, a cliff to go round), the arrow leads to the next bend of the walk first, and to the
-- objective once the walk runs straight. When the walk is about as long as the straight line, the
-- arrow points straight as before.

local _, NR = ...
if NR.twin then return end
if not NR.around("ShortestPathForever") then return end
local S = {}
NR.spf = S

S.OWNER = "NakisEmber"
S.RATIO = 1.3            -- the walk must be this much longer than the straight line...
S.EXTRA = 40             -- ...and at least this many yards longer, to be worth a detour
S.LEAD = 14              -- yards: lead to the first bend at least this far ahead of you
S.MOVED = 20             -- yards you walk before the path is asked for again
S.MAX_AGE = 8            -- seconds before it is asked for again, however still you stand
S.BACKOFF = 20           -- seconds to leave it alone after "no way", "no data" or a refusal

local cache                -- { key, at, px, py, pc, wp = { {c, x, y} ... }, yards, failed }
local pending              -- the key being asked for now

local function api()
	local root = _G.ShortestPathForever
	local a = root and root.API
	if a and type(a.WalkPath) == "function" then return a end
end
function S.available() return api() ~= nil end

local function now() return GetTime and GetTime() or 0 end

local function keyOf(tgt) return ("%d:%.1f:%.1f"):format(tgt[1], tgt[2], tgt[3]) end

-- Ask for the walk from where you stand to tgt = { map, x, y } (map percent). The answer lands in
-- the cache for the next look; a second ask for the same place while one is out does nothing.
local function ask(tgt, pc, px, py)
	local a = api()
	if not a then return end
	local key = keyOf(tgt)
	if pending == key then return end
	pending = key
	local ok, cancel, why = pcall(a.WalkPath, S.OWNER, "player", { map = tgt[1], x = tgt[2] / 100, y = tgt[3] / 100 }, function(path, reason)
		if pending ~= key then return end
		pending = nil
		local c = { key = key, at = now(), pc = pc, px = px, py = py }
		if path and type(path.waypoints) == "table" and #path.waypoints >= 2 and type(path.yards) == "number" then
			c.yards, c.wp = path.yards, {}
			for _, w in ipairs(path.waypoints) do
				local wc, wx, wy = NR.travel.world(w.map, w.x * 100, w.y * 100)
				if wc then c.wp[#c.wp + 1] = { wc, wx, wy, w.map, w.x * 100, w.y * 100 } end
			end
			if #c.wp < 2 then c.wp, c.yards, c.failed = nil, nil, true end
		else
			c.failed = reason or true
		end
		cache = c
	end)
	if not ok or (not cancel and why) then
		pending = nil
		cache = { key = key, at = now(), pc = pc, px = px, py = py, failed = why or true }
	end
end

-- The bend to lead to, or nil when the arrow should point straight. step is the guide's step (unused
-- for now, kept so the caller reads like the other ways in); tgt = { map, x, y }; done = yards.
-- Returns { map, x, y, via = true, spf = true } in map percent.
function S.lead(step, tgt, done)
	if not (tgt and tgt[1]) or not api() then return nil end
	local map, mx, my = NR.travel.where()
	if not map or map ~= tgt[1] then return nil end
	local pc, px, py = NR.travel.world(map, mx, my)
	local tc, tx, ty = NR.travel.world(tgt[1], tgt[2], tgt[3])
	if not (pc and tc and pc == tc) then return nil end
	local straight = math.sqrt((px - tx) ^ 2 + (py - ty) ^ 2)
	if straight <= (done or 15) + S.LEAD then return nil end
	local key, t = keyOf(tgt), now()
	local c = cache
	local stale = not c or c.key ~= key
	if c and not stale then
		local limit = c.failed and S.BACKOFF or S.MAX_AGE
		local moved = c.pc == pc and math.sqrt((px - c.px) ^ 2 + (py - c.py) ^ 2) or math.huge
		stale = t - c.at > limit or (not c.failed and moved > S.MOVED)
	end
	if stale then
		-- do not hammer a refusal: wait the back-off out before asking the same place again
		if not (c and c.key == key and c.failed and t - c.at <= S.BACKOFF) then ask(tgt, pc, px, py) end
	end
	c = cache
	if not (c and c.key == key and c.wp and c.yards) then return nil end
	if c.yards < straight * S.RATIO or c.yards - straight < S.EXTRA then return nil end
	-- where you are on the walk: the segment nearest to you; then the first bend past it that is at
	-- least LEAD yards from you, before the end of the walk (a bend behind you is never led to)
	local best, bestD = 1, math.huge
	for i = 1, #c.wp - 1 do
		local a, b = c.wp[i], c.wp[i + 1]
		if a[1] == pc and b[1] == pc then
			local dx, dy = b[2] - a[2], b[3] - a[3]
			local len2 = dx * dx + dy * dy
			local u = len2 > 0 and math.max(0, math.min(1, ((px - a[2]) * dx + (py - a[3]) * dy) / len2)) or 0
			local d = math.sqrt((px - (a[2] + u * dx)) ^ 2 + (py - (a[3] + u * dy)) ^ 2)
			if d < bestD then best, bestD = i, d end
		end
	end
	for j = best + 1, #c.wp - 1 do
		local w = c.wp[j]
		if w[1] == pc and math.sqrt((px - w[2]) ^ 2 + (py - w[3]) ^ 2) >= S.LEAD then
			return { w[4], w[5], w[6], via = true, spf = true }
		end
	end
	return nil
end

function S.reset() cache, pending = nil, nil end

-- /ember walk: what Shortest Path Forever says about the way to where the arrow points (or to your own
-- map pin when there is no arrow), so the bridge can be tried without any particular quest.
function S.report()
	local a = api()
	if not a then NR.say("Shortest Path Forever is not loaded. Install it, tick it on the addon screen, then /reload.") return end
	local tgt = NR.arrow and NR.arrow.goal and NR.arrow.goal()
	local from = "the arrow's place"
	if not (tgt and tgt[1]) and C_Map and C_Map.GetUserWaypoint then
		local w = C_Map.GetUserWaypoint()
		if w and w.uiMapID and w.position then tgt, from = { w.uiMapID, w.position.x * 100, w.position.y * 100 }, "your map pin" end
	end
	if not (tgt and tgt[1]) then NR.say("No arrow and no map pin to walk to. Put a pin on the world map, or step to a quest, then /ember walk.") return end
	local map, mx, my = NR.travel.where()
	local pc, px, py = NR.travel.world(map or 0, mx or 0, my or 0)
	local tc, tx, ty = NR.travel.world(tgt[1], tgt[2], tgt[3])
	local straight = pc and tc and pc == tc and math.sqrt((px - tx) ^ 2 + (py - ty) ^ 2) or nil
	local ok, cancel, why = pcall(a.WalkPath, S.OWNER, "player", { map = tgt[1], x = tgt[2] / 100, y = tgt[3] / 100 }, function(path, reason)
		if not (path and type(path.yards) == "number") then
			NR.say(("Shortest Path Forever: no walk to %s (%s)."):format(from, tostring(reason or "no answer")))
			return
		end
		local n = type(path.waypoints) == "table" and #path.waypoints or 0
		local line = ("Walk to %s: %.0f yards on foot, %d turns"):format(from, path.yards, math.max(0, n - 2))
		if straight then
			line = line .. (", %.0f yards in a straight line. "):format(straight)
			if path.yards >= straight * S.RATIO and path.yards - straight >= S.EXTRA then
				line = line .. "The straight line is blocked, so the arrow points to the first turn."
			else
				line = line .. "About as short as straight, so the arrow points straight."
			end
		else
			line = line .. ". (Not on that map, so no comparison.)"
		end
		NR.say(line)
	end)
	if not ok or (not cancel and why) then NR.say(("Shortest Path Forever refused: %s."):format(tostring(why or cancel))) end
end
-- /ember hint off|on: Shortest Path Forever's "Shift-click to plan a journey here" line on map, flight point and
-- minimap tooltips. It is Shortest Path Forever's own switch
-- (Guidance page: journeyHint and minimapHint); this only flips the same two saved values, which it reads live.
function S.hint(on)
	local db = _G.ShortestPathForeverDB
	if type(db) ~= "table" then
		NR.say("Shortest Path Forever is not loaded, so there is no journey hint to change.")
		return
	end
	db.journeyHint, db.minimapHint = on and true or false, on and true or false
	NR.say(on and "Shortest Path Forever's journey hint is back on the map, flight point and minimap tooltips."
		or "Shortest Path Forever's journey hint is hidden from the map, flight point and minimap tooltips. /ember hint on brings it back.")
end
if SlashCmdList then
	local olderSpf = SlashCmdList.NAKISROAD
	SlashCmdList.NAKISROAD = function(msg)
		local cmd, arg = (msg or ""):lower():match("^%s*(%S*)%s*(%S*)")
		if cmd == "walk" then S.report() return end
		if cmd == "hint" and (arg == "off" or arg == "on") then S.hint(arg == "on") return end
		if olderSpf then olderSpf(msg) end
	end
end
