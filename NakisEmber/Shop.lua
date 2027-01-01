-- Embertrace: profession errands. One quiet line on the card when you stand near a trainer
-- or a recipe seller that is worth a stop for a profession you have:
--   "Cooking trainer here: 2 recipes you can learn"      (your skill is high enough, not learned)
--   "Recipe for Spiced Wolf Meat sold here"              (a recipe you could use by about now)
-- Where those people stand is learned, not shipped: the first time you open a trainer or a
-- recipe seller's window, the spot is kept (account wide, a few lines of saved data). Said once
-- per spot per session, never for a profession you don't have, off with the "Shopping hints"
-- switch. A slow tick (a few seconds, longer in a capital) looks at the spots on this map only.

local _, NR = ...
if NR.twin then return end
local G = NR.guide
local S = {}
NR.shop = S

S.REACH = 60                  -- yards
S.TICK, S.TICK_CITY = 5, 15   -- seconds between looks
S.MAX = 80                    -- spots kept
S.SAME = 25                   -- yards: the same person, seen again
S.AHEAD = 20                  -- skill points: a recipe this far above you still counts
local said = {}               -- [spot key] = true, this session

local function spots()
	NakisRoadSettings = NakisRoadSettings or {}
	NakisRoadSettings.shopSpots = NakisRoadSettings.shopSpots or {}
	return NakisRoadSettings.shopSpots
end

local function world(map, x, y)
	if not (NR.travel and NR.travel.world) then return end
	return NR.travel.world(map, x, y)
end

-- "Cooking Trainer" under an NPC's name: the profession it teaches.
local function subtext(unit)
	local T = C_TooltipInfo
	if not (T and T.GetUnit) then return nil end
	local ok, data = pcall(T.GetUnit, unit)
	if not (ok and data and data.lines) then return nil end
	for i = 2, math.min(#data.lines, 3) do
		local t = data.lines[i] and data.lines[i].leftText
		if t and t:find("Trainer") then return t end
	end
end

local function profFor(text)
	if not text then return nil end
	for id, p in pairs(NR.profs or {}) do
		if text:find(p.name, 1, true) then return id end
	end
end

local function remember(kind, name, prof, rec)
	if not (NR.travel and NR.travel.where) then return end
	local map, x, y = NR.travel.where()
	if not map then return end
	local list = spots()
	for _, s in ipairs(list) do
		if s.k == kind and s.name == name and s.map == map and math.abs(s.x - x) + math.abs(s.y - y) < 4 then
			if rec then s.rec = rec end
			return s
		end
	end
	if #list >= S.MAX then table.remove(list, 1) end
	local s = { k = kind, name = name, prof = prof, map = map, x = math.floor(x * 10) / 10, y = math.floor(y * 10) / 10, rec = rec }
	list[#list + 1] = s
	return s
end

NR.on("TRAINER_SHOW", function()
	if not NR.opt("shopHints") then return end
	local id = profFor(subtext("npc"))
	if id then remember("t", UnitName("npc") or "trainer", id) end
end)

local PREFIX = "^[%a']+: "      -- Recipe: Pattern: Plans: Formula: Design: Schematic:
NR.on("MERCHANT_SHOW", function()
	if not NR.opt("shopHints") or not (GetMerchantNumItems and GetMerchantItemLink) then return end
	local mine = NR.prof and NR.prof.mine and NR.prof.mine()
	if not mine or not next(mine) then return end
	local byName = {}
	for id in pairs(mine) do
		local p = NR.prof.plan(id)
		if p then
			for _, r in pairs(p.recipes) do byName[r[1]] = id end
		end
	end
	local found, prof = {}, nil
	for i = 1, GetMerchantNumItems() do
		local link = GetMerchantItemLink(i)
		local nm = link and NR.itemInfo(link)
		local recipe = nm and nm:gsub(PREFIX, "")
		if recipe and nm ~= recipe and byName[recipe] and #found < 12 then
			found[#found + 1] = recipe
			prof = byName[recipe]
		end
	end
	if #found > 0 then remember("m", UnitName("npc") or "seller", prof, found) end
end)

-- ---- the profession trainers that ship with the guide (Data/ProfTrainers.lua)
-- Where they stand needs no visit: your side's, for one skill line, as { npc, name, side, map, x, y,
local function mySide()
	return (UnitFactionGroup and UnitFactionGroup("player") or ""):sub(1, 1)
end
-- how far they teach (75 to 300), dungeon they stand in }. `need`: only those who can take you that far.
function S.trainersOf(line, need)
	local out, side = {}, mySide()
	for _, t in ipairs(NR.profTrainers and NR.profTrainers[line] or {}) do
		if (t[3] == "B" or t[3] == side) and (not need or not t[7] or t[7] >= need) then out[#out + 1] = t end
	end
	return out
end

-- trainersOf never hands out the other side's trainers, so the shipped list does not hold them
-- (about 50 KB after login). Like Side and Train it trims once, at load, and only to a
-- side it can tell; the tests that change side mid-run set NakisRoadKeepAllData.
function S.trimTrainers(side)
	local data = NR.profTrainers
	if not (data and (side == "A" or side == "H")) then return false end
	for line, list in pairs(data) do
		local keep = {}
		for _, t in ipairs(list) do
			if t[3] == "B" or t[3] == side then keep[#keep + 1] = t end
		end
		data[line] = keep
	end
	return true
end

if not NakisRoadKeepAllData and UnitFactionGroup then
	S.trimTrainers(mySide())
end

-- Every zone's levels and whose land it is: a capital H or A is a home (guards at every corner), a small one their low
-- lands. No letter: anybody's. Kept as one string, read a zone at a time.
local LAND = "1411=1-10H 1412=1-10H 1413=10-25h 1416=30-40 1417=30-40 1418=35-45 1419=45-55 1420=1-10H 1421=10-20h 1422=51-58 1423=53-60 "
	.. "1424=20-30 1425=40-50 1426=1-10A 1427=43-50 1428=50-58 1429=1-10A 1430=55-60 1431=18-30 1432=10-20a 1433=15-25 1434=30-45 1435=35-45 "
	.. "1436=10-20a 1437=20-30 1438=1-10A 1439=10-20a 1440=18-30 1441=25-35 1442=15-27 1443=30-40 1444=40-50 1445=35-45 1446=40-50 1447=45-55 "
	.. "1448=48-55 1449=48-55 1450=50-60 1451=55-60 1452=53-60 1453=1-60A 1454=1-60H 1455=1-60A 1456=1-60H 1457=1-60A 1458=1-60H 2482=55-60 "
	.. "2521=1-10 2548=36-45 2652=40-60 "
-- { lowest level, highest level, whose ("A", "H" or nil), home (true where their guards stand) } of a zone, or nil.
function NR.landOf(map)
	local lo, hi, who = LAND:match("%f[%d]" .. (tonumber(map) or 0) .. "=(%d+)%-(%d+)(%a?)")
	if not lo then return nil end
	return tonumber(lo), tonumber(hi), who ~= "" and who:upper() or nil, who == "A" or who == "H"
end

-- Where you are, for "who is nearest". Inside a dungeon the game gives no spot: its door out in the world stands in for
-- you, and where that isn't known the last place it did give.
local lastMap, lastX, lastY
function S.here()
	local T = NR.travel
	if not (T and T.where) then return end
	local map, x, y = T.where()
	if map and world(map, x, y) then
		lastMap, lastX, lastY = map, x, y
		return map, x, y
	end
	local g = NR.dungeon and NR.dungeon.here and NR.dungeon.here()
	local door = g and (g.door or g.wings and g.wings[1] and g.wings[1].door)
	if door and door.map then return door.map, door.x, door.y end
	return lastMap, lastX, lastY
end

-- How much of a trip a place is from where you are, in yards: the way over land as the crow flies; the sea counts for
-- more than any land you can cross, your own capitals least of all over there. A zone too high for you, the other side's
-- home and the inside of a dungeon make a place far, however close it is (a level 20 was sent to Felwood, Booty Bay
-- and into Uldaman for what a capital teaches too). Second value: the yards alone, nil over the sea.
S.SEA, S.OTHER, S.ABOVE, S.HOME, S.DEEP = 25000, 8000, 3000, 30000, 100000
S.FINE = 2                    -- levels: a zone that begins this little above you is no trouble
function S.trip(map, x, y, inside)
	local m, hx, hy = S.here()
	local c1, px, py, c2, wx, wy
	if m then c1, px, py = world(m, hx, hy) end
	if map and x then c2, wx, wy = world(map, x, y) end
	if not c2 then return 1e6 end
	local lo, _, who, home = NR.landOf(map)
	local yards = c1 == c2 and math.sqrt((wx - px) ^ 2 + (wy - py) ^ 2) or nil
	local side = mySide()
	local far = yards or S.SEA + (home and who == side and map >= 1453 and map <= 1458 and 0 or S.OTHER)
	if home and who ~= side then far = far + S.HOME end
	local above = (lo or 1) - (UnitLevel and UnitLevel("player") or 60) - S.FINE
	if above > 0 then far = far + above * S.ABOVE end
	if inside then far = far + S.DEEP end
	return far, yards
end

-- The nearest of your trainers for a skill line on the continent you stand on (its row), and how many yards, or nil.
-- With `need`: only those who teach that far, and somebody over the sea where nobody here can or only somebody in a zone
-- far too high for you (S.trip).
function S.nearest(line, need)
	if not S.here() then return end
	local best, bestD, bestY
	for _, t in ipairs(S.trainersOf(line, need)) do
		local d, y = S.trip(t[4], t[5], t[6], t[8])
		if t[7] == 0 then d = d + S.DEEP end          -- (they teach their own craft only, no ranks)
		if (need or y) and (not bestD or d < bestD) then best, bestD, bestY = t, d, y end
	end
	return best, bestY
end

function S.nearestPlace(line, need)
	local t = S.nearest(line, need)
	if t and t[8] then return t[8] end
	if t and t[9] and not t[9]:find("^%l") and not (t[4] >= 1453 and t[4] <= 1458) then return t[9] end          -- the town, where it has one
	local info = t and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(t[4])
	return info and info.name or nil
end

-- What a spot offers you now: the card's line, or nil.
local function offer(s, mine)
	local m = mine[s.prof]
	if not m then return nil end
	local p = NR.prof.plan(s.prof)
	if not p then return nil end
	if s.k == "t" then
		local n = 0
		for spell, r in pairs(p.recipes) do
			if r[7] and r[2] <= m.rank and not NR.prof.known(s.prof, spell) then n = n + 1 end
		end
		if n > 0 then return ("%s trainer here: %d recipe%s you can learn"):format(m.name, n, n == 1 and "" or "s") end
	else
		for _, name in ipairs(s.rec or {}) do
			for spell, r in pairs(p.recipes) do
				if r[1] == name and r[2] <= m.rank + S.AHEAD and r[6] > m.rank and not NR.prof.known(s.prof, spell) then
					return ("Recipe for %s sold here"):format(name)
				end
			end
		end
	end
end

function S.look()
	if not NR.opt("shopHints") then return end
	local list = NakisRoadSettings and NakisRoadSettings.shopSpots
	if not (NR.prof and NR.prof.mine) then return end
	if (not list or #list == 0) and not NR.profTrainers then return end
	local map, x, y = NR.travel.where()
	if not map then return end
	local pc, px, py = world(map, x, y)
	if not pc then return end
	local mine
	-- the trainers that ship: a spot you stand at, for a profession you have
	mine = NR.prof.mine()
	for line in pairs(mine) do
		for _, t in ipairs(S.trainersOf(line)) do
			local key = "t" .. t[2] .. t[4]
			if t[4] == map and not said[key] then
				local c, wx, wy = world(t[4], t[5], t[6])
				if c == pc and (wx - px) ^ 2 + (wy - py) ^ 2 <= S.REACH ^ 2 then
					said[key] = true
					local text = offer({ k = "t", prof = line }, mine)
					if text then G.note(text) if NR.window and NR.window.draw then NR.window.draw() end return end
				end
			end
		end
	end
	for _, s in ipairs(list or {}) do
		local key = s.k .. s.name .. s.map
		if s.map == map and not said[key] then
			local c, wx, wy = world(s.map, s.x, s.y)
			if c == pc and (wx - px) ^ 2 + (wy - py) ^ 2 <= S.REACH ^ 2 then
				mine = mine or NR.prof.mine()
				local text = offer(s, mine)
				said[key] = true            -- looked at once: a miss stays a miss until you reload
				if text then G.note(text) if NR.window and NR.window.draw then NR.window.draw() end return end
			end
		end
	end
end

local tick
tick = NR.timed(function()
	C_Timer.After(NR.city and S.TICK_CITY or S.TICK, tick)
	S.look()
end, "Shopping hints")

NR.on("PLAYER_ENTERING_WORLD", function()
	if S.started then return end
	S.started = true
	C_Timer.After(S.TICK, tick)
end)
