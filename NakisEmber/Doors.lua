-- Embertrace: doors and floors learned by walking them.
--
-- No data source holds where a cave mouth, a door or a stairway is, and the game gives no
-- floor height for a map spot. But you can see it as you play: when you are indoors and a quest
-- is offered, handed in or ticked off, the door you came in by (the last place you stood
-- outside, when "indoors" turned on) and the spot and height you stood at are one fact about
-- that quest. We keep it, and the next time the arrow leads you to the door first, and says
-- up or down once you are inside. A door is learned from you walking it; nothing is guessed.
-- Kept per account in NakisRoadSettings.inside["<quest>:<accept|turnin|do>"]. Ours reach
-- everyone through questdb/tools/build_doors.py (Data/Doors_Learned.lua), yours first.

local _, NR = ...
if NR.twin then return end
local D = {}
NR.doors = D

D.SAMPLE = 2           -- seconds between looks at where you stand outside
D.FLOOR = 4            -- yards of height that mean another floor
D.SAME_DOOR = 0.4      -- map units (0-100): two doors nearer than this are one
D.MAX_DOORS = 3        -- per quest: a place can have more than one way in

local outside              -- where you last stood outdoors: { map, x, y, z, t }
local before               -- and the same on the map before that one
local door                 -- the way in of the place you are in now: { m, x, y, z }
local wasIn = false

local function indoors() return IsIndoors and IsIndoors() or false end
D.indoors = indoors

-- Height, when the client gives one that means something (0 is how it says "no idea").
function D.height()
	if not UnitPosition then return nil end
	local _, _, z = UnitPosition("player")
	if type(z) == "number" and z ~= 0 then return z end
end

local function book()
	NakisRoadSettings = NakisRoadSettings or {}
	NakisRoadSettings.inside = NakisRoadSettings.inside or {}
	return NakisRoadSettings.inside
end
D.book = book

-- A shipped door, read out of NR.doorText (Data/Doors_Learned.lua: one line "key=m x y/m x y@m x y z"
-- per quest) the first time it is wanted and kept from then on; nothing is unpacked at login.
local shipped = {}
local function spot(t)
	local m, x, y, z = t:match("^(%d+) ([%d%.%-]+) ([%d%.%-]+) ?([%d%.%-]*)$")
	if not m then return end
	return { m = tonumber(m), x = tonumber(x), y = tonumber(y), z = tonumber(z) }
end
local function shippedOf(key)
	if NR.doorBook and NR.doorBook[key] then return NR.doorBook[key] end
	local e = shipped[key]
	if e ~= nil then return e or nil end
	local line = type(NR.doorText) == "string" and NR.doorText:match("\n" .. key .. "=([^\n]+)")
	e = false
	if line then
		local doors, at = line:match("^([^@]+)@?(.*)$")
		local list = {}
		for d in doors:gmatch("[^/]+") do list[#list + 1] = spot(d) end
		if #list > 0 then e = { doors = list, at = at ~= "" and spot(at) or nil } end
	end
	shipped[key] = e
	return e or nil
end

-- What is known of a quest's door: your own walking first, else the ones other players' walking
-- shipped with the guide (Data/Doors_Learned.lua).
local function entryOf(key)
	local e = book()[key]
	if e and e.doors then return e end
	return shippedOf(key) or e
end
D.entryOf = entryOf

local function sample()
	if indoors() then return end
	local map, x, y = NR.travel.where()
	if not map then return end
	if outside and outside[1] ~= map then outside, before = before, outside end
	outside = outside or {}
	outside[1], outside[2], outside[3], outside[4] = map, x, y, D.height()
	outside.t = GetTime and GetTime() or 0
	door = nil                                  -- you are outside: the last place's door is behind you
end

-- Where you last stood outdoors on `map`, in the last two minutes (the loading screen counts): x, y, or nil.
function D.lastOn(map)
	local at = outside and outside[1] == map and outside or before and before[1] == map and before
	if at and (GetTime and GetTime() or 0) - at.t < 120 then return at[2], at[3] end
end

-- "Indoors" turned on: the last place you stood outside is the way in.
local function enter()
	local now = indoors()
	if now and not wasIn and outside and (GetTime and GetTime() or 0) - outside.t < 30 then
		door = { m = outside[1], x = outside[2], y = outside[3], z = outside[4] }
	end
	wasIn = now
end

local function addDoor(list, d)
	for _, o in ipairs(list) do
		if o.m == d.m and math.abs(o.x - d.x) < D.SAME_DOOR and math.abs(o.y - d.y) < D.SAME_DOOR then return false end
	end
	if #list >= D.MAX_DOORS then table.remove(list, 1) end
	list[#list + 1] = { m = d.m, x = d.x, y = d.y, z = d.z }
	return true
end

-- A quest was offered, handed in or worked on while you are indoors: remember the door and the spot.
function D.learn(q, kind)
	if not (q and kind and indoors() and door) then return false end
	local map, x, y = NR.travel.where()
	if not map then return false end
	local key = q .. ":" .. kind
	local b = book()
	local e = b[key] or { doors = {} }
	b[key] = e
	addDoor(e.doors, door)
	e.at = { m = map, x = x, y = y, z = D.height() }
	e.sub = GetSubZoneText and GetSubZoneText() or nil









	return true
end

local function questOf(step)
	return step and step.q and (step.q .. ":" .. (step.k == "turnin" and "turnin" or step.k == "accept" and "accept" or "do"))
end

-- The way in to lead to first for this step, when you are outside and it is nearer than the
-- step's own spot. -> { map, x, y, via = true, learned = true } or nil
-- A door reached is passed: it is not led back to for D.PASSED seconds, so just beyond it the arrow
-- never turns round. One far from the place it leads to was learned wrong and is left out.
D.FAR, D.PASSED = 400, 240
local through = {}                     -- [door] = when you stood in it
function D.lead(step, tgt, done)
	local e = entryOf(questOf(step) or "")
	if not (e and e.doors and tgt) or indoors() then return nil end
	local map, mx, my = NR.travel.where()
	if not map then return nil end
	local pc, px, py = NR.travel.world(map, mx, my)
	local tc, tx, ty = NR.travel.world(tgt[1], tgt[2], tgt[3])
	if not (pc and tc and pc == tc) then return nil end
	local toT = math.sqrt((px - tx) ^ 2 + (py - ty) ^ 2)
	local best, bestYards
	for _, d in ipairs(e.doors) do
		if d.m == map then
			local c, dx, dy = NR.travel.world(d.m, d.x, d.y)
			if c == pc and (dx - tx) ^ 2 + (dy - ty) ^ 2 <= D.FAR * D.FAR then
				local y = math.sqrt((px - dx) ^ 2 + (py - dy) ^ 2)
				if not bestYards or y < bestYards then best, bestYards = d, y end
			end
		end
	end
	if not best then return nil end
	local t = GetTime and GetTime() or 0
	if bestYards <= (done or 15) then through[best] = t return nil end
	if bestYards >= toT or through[best] and t - through[best] < D.PASSED then return nil end
	return { best.m, best.x, best.y, via = true, learned = true }
end

-- "up" or "down" when this step's person or spot is on another floor than you: from a height
-- learned by walking it. Nothing when either height is unknown (the client gives 0 for no idea, and on Forever it
-- always does: whether the way climbs is read from the ground, Roads.lua R.rise).
function D.floor(step)
	if not step then return nil end
	local e = entryOf(questOf(step) or "")
	local z0 = e and e.at and e.at.z
	local z = D.height()
	if not (z and z0 and indoors()) then return nil end      -- (a learned spot is for when you are inside)
	local dz = z0 - z
	if dz >= D.FLOOR then return "up" end
	if dz <= -D.FLOOR then return "down" end
end

-- How many quests have a learned door, for /ember doors.
function D.count()
	local n = 0
	for _ in pairs(book()) do n = n + 1 end
	return n
end

NR.on("ZONE_CHANGED_INDOORS", enter)
NR.on("ZONE_CHANGED", enter)
NR.on("PLAYER_ENTERING_WORLD", function() wasIn = indoors() sample() end)
NR.on("QUEST_DETAIL", function() D.learn(GetQuestID and GetQuestID(), "accept") end)
NR.on("QUEST_COMPLETE", function() D.learn(GetQuestID and GetQuestID(), "turnin") end)
NR.on("QUEST_WATCH_UPDATE", function(index)
	local q = index and C_QuestLog and C_QuestLog.GetQuestIDForLogIndex and C_QuestLog.GetQuestIDForLogIndex(index)
	D.learn(q, "do")
end)
D.tick = function() sample() enter() end
if C_Timer and C_Timer.NewTicker then C_Timer.NewTicker(D.SAMPLE, NR.timed(D.tick, "doors")) end

-- /ember height: what the client says about where you stand, and how steeply our ground says the way ahead goes.
function D.report()
	local a, b, z, inst
	if UnitPosition then a, b, z, inst = UnitPosition("player") end
	NR.say(("height: client says %s, %s, height %s, map %s; indoors %s"):format(tostring(a and math.floor(a)), tostring(b and math.floor(b)),
		tostring(z), tostring(inst), tostring(indoors())))
	local step = NR.guide and NR.guide.current and NR.guide.current()
	local r = NR.roads and NR.roads.rise and NR.roads.rise()
	NR.say("the way ahead: " .. (r and ("%+d yards in a hundred"):format(math.floor(r * 100 + 0.5)) or "no height known"))
	NR.say(("floor says: %s; quests with a learned door: %d"):format(tostring(D.floor(step)), D.count()))
end
local olderDoors = SlashCmdList and SlashCmdList.NAKISROAD
if SlashCmdList then
	SlashCmdList.NAKISROAD = function(msg)
		local cmd = ((msg or ""):match("^%s*(%S*)") or ""):lower()
		if cmd == "height" or cmd == "floor" or cmd == "doors" then D.report() return end
		if olderDoors then olderDoors(msg) end
	end
end
