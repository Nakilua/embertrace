-- Ways in, from the table baked from Shortest Path Forever's walking maps (Cillian Berragan,
-- GPL-3.0-or-later; credited in THIRD_PARTY). Data/Ways.lua lists the quest spots that stand under a
-- roof or rock (a cave, a tower, a building) and the open spots where that cover begins. When the
-- arrow points at such a spot and you are outside, it leads to the way in first, then to the spot.
-- Needs nothing installed: the table is part of Embertrace. Shortest Path Forever's live walk, when you
-- have it, is asked first; a door you walked yourself comes before both.

local _, NR = ...
if NR.twin then return end
local W = {}
NR.ways = W

W.REACH = 6            -- yards: how near a spot may lie to a place's edge to count as in it (on top of its own radius)
W.HOLD = 240           -- seconds a way in stays passed once you have stood on it (so the arrow never sends you back out)

local reached = {}     -- [W.id(place)] = time you last stood on one of its ways in
local function now() return GetTime and GetTime() or 0 end

local function distance(ax, ay, bx, by) return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) end

-- The places are written as text, in strips of W.STRIP yards along x: a table for each of the 2,600 held 530 KB
-- from the login on. Only the strips around a spot you ask about are read, and the last few stay read.
W.STRIP, W.WIDEST = 1000, 90      -- (build_ways.py writes them so: no place is wider than that)
local read, reads, NONE = {}, 0, {}
local function strip(c, k)
	local text = NR.wayData and NR.wayData[c] and NR.wayData[c][k]
	if not text then return NONE end
	local list = read[text]
	if not list then
		if reads >= 4 then read, reads = {}, 0 end
		list, reads = {}, reads + 1
		for row in text:gmatch("[^;]+") do
			local p = {}
			for v in row:gmatch("[^,]+") do p[#p + 1] = tonumber(v) end
			list[#list + 1] = p
		end
		read[text] = list
	end
	return list
end
function W.id(p) return p[1] * 1e10 + p[2] * 1e5 + p[4] end      -- which place it is, whenever it was read

-- The place (its record) that holds the world spot (c, x, y), or nil.
function W.placeOf(c, x, y)
	local best, bestD
	for k = math.floor((x - W.WIDEST) / W.STRIP), math.floor((x + W.WIDEST) / W.STRIP) do
		for _, p in ipairs(strip(c, k)) do
			local d = distance(p[1], p[2], x, y)
			if d <= p[3] + W.REACH and (not bestD or d < bestD) then best, bestD = p, d end
		end
	end
	return best
end

-- Does the spot lie under a roof or rock? true, or "any" when that may be a house up here as well as a cave below it
-- (Riverglades: Fuzzle sits in a hut in Sunnyglade, right over the big cave), or false.
W.HOUSE = 5              -- yards of height between a house's floor and its door, at most
function W.under(c, x, y)
	local house, cave = false, false
	for k = math.floor((x - W.WIDEST) / W.STRIP), math.floor((x + W.WIDEST) / W.STRIP) do
		for _, p in ipairs(strip(c, k)) do
			if distance(p[1], p[2], x, y) <= p[3] + W.REACH then
				local level = false
				for i = 7, #p, 3 do level = level or math.abs(p[i] - p[4]) <= W.HOUSE end
				if level then house = true else cave = true end
			end
		end
	end
	return house and cave and "any" or house or cave
end

-- The way in to lead to first for the spot tgt = { map, x, y } (map percent), when you stand outside it.
-- -> { map, x, y, via = true, ways = true } or nil
function W.lead(step, tgt, done)
	if not (tgt and tgt[1] and NR.wayData) then return nil end
	if NR.doors and NR.doors.indoors and NR.doors.indoors() then return nil end
	local map, mx, my = NR.travel.where()
	if not map or map ~= tgt[1] then return nil end
	local pc, px, py = NR.travel.world(map, mx, my)
	local tc, tx, ty = NR.travel.world(tgt[1], tgt[2], tgt[3])
	if not (pc and tc and pc == tc) then return nil end
	local place = W.placeOf(tc, tx, ty)
	if not place then return nil end
	local toT = distance(px, py, tx, ty)
	local best, bestYards
	for i = 5, #place, 3 do
		local y = distance(px, py, place[i], place[i + 1])
		if not bestYards or y < bestYards then best, bestYards = i, y end
	end
	if not best then return nil end
	local id = W.id(place)
	if bestYards <= (done or 15) then reached[id] = now() return nil end
	if reached[id] and now() - reached[id] < W.HOLD then return nil end   -- you are through it: on to the spot
	if bestYards >= toT then return nil end
	if not (NR.pins and NR.pins.onMapOf) then return nil end
	local x, y = NR.pins.onMapOf(map, tc, place[best], place[best + 1])
	if not (x and y) then return nil end
	return { map, x, y, via = true, ways = true }
end

function W.reset() reached = {} end
