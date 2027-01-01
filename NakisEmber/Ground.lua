-- The ground itself.
--
--
-- The load-when-needed folders NakisEmber_GroundEast and NakisEmber_GroundWest hold the real ground of both
-- continents and Zephras Isle, baked from Shortest Path Forever's walking maps (Cillian Berragan,
-- GPL-3.0-or-later; credited in THIRD_PARTY): the land in squares of eight yards, each one ground, road,
-- water or nothing you can stand on, with the walls, cliffs and drops between them; the caves, tunnels and
-- floors that lie under other ground; and a web of way points with the true length of the walk between them.
--
-- From that this file answers one question, for wherever you stand: which way is the quickest from here?
-- 1. The place: the walk to it from every square round it (a window of the ground, 65 squares across).
-- 2. The web: from there out to the way points, as far as you.
-- 3. You: the walk from every square round you, past the way points, to the place.
-- After that a look costs next to nothing, wherever you run inside the window: the answer for every square
-- is there already, so a detour, a fall or a wrong turn needs no new plan. The window moves with you, ahead
-- of need, a slice of a millisecond a frame, and only while there is something to work out.

local _, NR = ...
if NR.twin then return end
local E = {}
NR.ground = E

E.HALF = 32            -- squares from the middle of a window to its edge (about 255 yards)
E.MOVE = 9             -- squares you may stray from a window's middle before the next one is made (about 70 yards)
E.PAST = 130           -- how much farther than you a window is worked out (cost units; about 80 yards of open ground)
E.SLICE = 1.0          -- milliseconds of work a frame, at most
E.FIRST = 2.0          -- ...while there is no answer yet for a new place
E.TILES = 6            -- unpacked pieces of ground kept

local floor, huge = math.floor, math.huge
local byte, sub = string.byte, string.sub

local SIDE = E.HALF * 2 + 1
local W = SIDE + 2                 -- a rim of nothing round the window, so no look ever falls off it
local CELLS = W * W
local DX = { 1, -1, 0, 0, 1, 1, -1, -1 }
local DY = { 0, 0, 1, -1, 1, -1, 1, -1 }
local BACK = { 2, 1, 4, 3, 8, 7, 6, 5 }          -- the way back
local OFF = {}
for k = 1, 8 do OFF[k] = DX[k] * W + DY[k] end
local BIT = { 1, 2, 4, 8, 16, 32, 64, 128 }
-- what one square costs to step into, straight and aslant: 1 ground, 2 road, 3 water, 4 beside a wall or a drop
local STRAIGHT = { 12, 8, 24, 15 }
local ASLANT = { 17, 11, 34, 21 }
-- aslant over the corner of a wall or a drop costs this much more: two straight steps round it are taken when there are any
-- (a line along the very corner is one you catch on, or slip off to the wrong side of)
local CORNER = { 14, 13, 15, 10 }
local FLOOR = 6                    -- from the open ground onto a floor that shares its square, or back: easily missed, so not for nothing
E.STRAIGHT, E.ASLANT = STRAIGHT, ASLANT
local RIDE, RIDE_COST = 2047, 260                -- a lift: its mark in the web, and what it counts as

-- the sides of a square with no wall, for each wall mark met (made the first time it is met)
local OPEN = {}
local CUT = {}                     -- [mark][side] = going aslant there cuts the corner of one of its walls
local function openSides(mask)
	local t, c = {}, {}
	for k = 1, 8 do
		if floor(mask / BIT[k]) % 2 == 0 then t[#t + 1] = k end
		c[k] = k > 4 and (floor(mask / BIT[DX[k] > 0 and 1 or 2]) % 2 == 1 or floor(mask / BIT[DY[k] > 0 and 3 or 4]) % 2 == 1)
	end
	OPEN[mask], CUT[mask] = t, c
	return t
end

-- --- the data ---------------------------------------------------------------------------------------

local FOLDER = { [0] = "NakisEmber_GroundEast", [2991] = "NakisEmber_GroundEast", [1] = "NakisEmber_GroundWest" }
local INSIDE = { [0] = "NakisEmber_InsideEast", [2991] = "NakisEmber_InsideEast", [1] = "NakisEmber_InsideWest" }
local tried = {}
local tiles, tileUse = {}, 0         -- the pieces of it unpacked now
local land                          -- the continent in hand: { c, side, nx, ny, x0, y0, cs, dir, pts, lines, tiles, n }

local rest                                      -- called often: lets the frame go when its slice is used up
local function inflate(raw)
	local m = Enum and Enum.CompressionMethod and Enum.CompressionMethod.Zlib
	return C_EncodingUtil.DecompressString(raw, m)
end

-- Is there ground for continent c on this computer? (Asks nothing of the disk.)
function E.has(c)
	return FOLDER[c] ~= nil and C_EncodingUtil ~= nil and C_EncodingUtil.DecodeBase64 ~= nil and C_EncodingUtil.DecompressString ~= nil and tried[c] ~= false
end

local PIECES = { "dir", "pts", "lines", "tiles", "stands", "hdir", "high" }
function E.load(c)
	if land and land.c == c then return land end
	if not E.has(c) then return nil end
	local src = NakisRoadGround and NakisRoadGround[c]
	if not src and not tried[FOLDER[c]] then
		tried[FOLDER[c]] = true
		local ld = (C_AddOns and C_AddOns.LoadAddOn) or LoadAddOn
		if ld then pcall(ld, FOLDER[c]) end
		src = NakisRoadGround and NakisRoadGround[c]
	end
	if not (src and src.v == 1) then tried[c] = false return nil end
	if not src.ready then
		rest()
		-- one piece at a time, and the frame let go in between (what is unpacked stays so when the work is dropped halfway)
		src.did = src.did or {}
		for _, k in ipairs(PIECES) do
			if not src.did[k] and (src[k] or k ~= "hdir" and k ~= "high") then      -- (a ground without heights leads as well)
				local ok, got = pcall(C_EncodingUtil.DecodeBase64, src[k])
				if ok and got and k ~= "tiles" and k ~= "high" then rest() ok, got = pcall(inflate, got) end
				if not (ok and got) then
					tried[c] = false NakisRoadGround[c] = nil
					if NR.caught then NR.caught("the ground of continent " .. c .. " would not unpack (" .. k .. "): " .. tostring(got)) end
					return nil
				end
				src[k], src.did[k] = got, true
				rest()
			end
		end
		if #src.dir ~= (src.nx * src.ny + 1) * 7 then tried[c] = false NakisRoadGround[c] = nil return nil end
		src.c, src.n, src.ready, src.did = c, #src.pts / 7 - 1, true, nil
	end
	E.insides(c)                                    -- (before the land is in hand: dropped halfway for a new place, they are gone on with the next time)
	for i = #tiles, 1, -1 do tiles[i] = nil end
	land = src
	return land
end
-- The maps of the buildings and caves of that land come in a folder of their own, and what reads them (Inside.lua) in another,
-- with the first of them. Without any of these folders the ground leads by itself.
function E.insides(c)
	local ld, f = (C_AddOns and C_AddOns.LoadAddOn) or LoadAddOn, INSIDE[c]
	if ld and f and not tried[f] then
		tried[f] = true
		pcall(ld, f)
	end
	if NR.inside == nil and NakisRoadInside then
		NR.inside = false
		EmbertraceInsideHost = NR
		if ld then pcall(ld, "NakisEmber_Inside") end
		EmbertraceInsideHost = nil
	end
	return NR.inside and NR.inside.load(c) or nil
end
function E.rest() rest() end

-- One piece of the ground, unpacked: { key, s = walls then kinds (a byte a square), rec = the squares with more
-- than one level: square, level, how many marks, then level and mark by turns }
local function tileOf(L, tx, ty)
	if tx < 0 or ty < 0 or tx >= L.nx or ty >= L.ny then return nil end
	local key = tx * L.ny + ty
	for i = 1, #tiles do
		local t = tiles[i]
		if t.key == key then tileUse = tileUse + 1 t.used = tileUse return t end
	end
	local o = key * 7
	local a, b, d, l1, l2 = byte(L.dir, o + 1, o + 5)
	local len = l1 * 256 + l2
	local at = a * 65536 + b * 256 + d
	local t
	if #tiles >= E.TILES then                          -- the one longest unused makes room
		local w = 1
		for i = 2, #tiles do if tiles[i].used < tiles[w].used then w = i end end
		t = tiles[w]
	else
		t = { rec = {} }
		tiles[#tiles + 1] = t
	end
	tileUse = tileUse + 1
	t.key, t.used, t.s, t.nrec, t.h = key, tileUse, nil, 0, nil
	if len == 0 then return t end
	local s = inflate(sub(L.tiles, at + 1, at + len))
	local N = L.side * L.side
	t.s = s
	-- the levels: four rows of bytes (how far on the next square is, its level and count, the levels it can be reached from, and from which sides)
	local n = byte(s, 2 * N + 1) * 256 + byte(s, 2 * N + 2)
	if n > 0 then
		local rec, m = t.rec, 0
		local p, c, got = 2 * N + 3, 0, 0
		while got < n do                                -- row 1: the squares
			local v = byte(s, p)
			c = c + v
			p = p + 1
			if v < 255 then got = got + 1 rec[got * 3 - 2] = c end
		end
		local marks = 0
		for i = 1, n do                                  -- row 2: level + 16 * marks
			local v = byte(s, p)
			p = p + 1
			rec[i * 3 - 1] = v
			rec[i * 3] = marks
			marks = marks + floor(v / 16)
		end
		t.from, t.mask = p, p + marks                     -- rows 3 and 4 are read where they lie
		m = n * 3
		for i = #rec, m + 1, -1 do rec[i] = nil end
		t.nrec = n
	end
	return t
end

-- How high square i of window F lies, in steps of L.up yards that start over at 256: only good for telling two squares
-- apart that are near each other. nil: not known.
local function tall(L, x, y, level)
	local C = L.side
	local tx, ty = floor(x / C), floor(y / C)
	local t = tileOf(L, tx, ty)
	if not (t and t.s and L.high) then return nil end
	if not t.h then
		local o = t.key * 5
		local a, b, d, l1, l2 = byte(L.hdir, o + 1, o + 5)
		local at = a * 65536 + b * 256 + d
		t.h = inflate(sub(L.high, at + 1, at + l1 * 256 + l2))
	end
	local c = (x - tx * C) * C + y - ty * C
	if level == 0 then return byte(t.h, c + 1) end
	local rec, lo, hi = t.rec, 1, t.nrec                     -- (the squares with more than one level lie in order, and their levels too)
	while lo < hi do
		local m = floor((lo + hi) / 2)
		local v = rec[m * 3 - 2]
		if v < c or v == c and rec[m * 3 - 1] % 8 < level then lo = m + 1 else hi = m end
	end
	return rec[lo * 3 - 2] == c and byte(t.h, C * C + lo) or nil
end
E.tall, E.tileOf = tall, tileOf
function E.several(F, a) return a > CELLS or F.xid[a * 8 + 1] ~= nil end      -- (has the square of a more than one floor?)
local function high(F, i)            -- (square i of window F)
	local q = (i > CELLS and F.xc[i - CELLS] or i) - 1
	local ox = floor(q / W)
	return tall(F.L, F.gx - 1 + ox, F.gy - 1 + q - ox * W, i > CELLS and F.xv[i - CELLS] or 0)
end
-- The yards square b lies above square a (below: less than nothing), or nil.
function E.over(F, a, b)
	local p, q = high(F, a), high(F, b)
	return p and q and ((q - p + 128) % 256 - 128) * F.L.up or nil
end
E.RISE = 60            -- yards of the way ahead that are looked along for whether it climbs
-- How steeply the way climbs (or drops) from square a: yards up for each yard along. nil: no way on, or not known.
function E.rise(F, a)
	local N, xc, u, n = F.N, F.xc, a, 0
	if F.D[a] == huge then return nil end
	while n < E.RISE do
		local v = N[u]
		if v == 0 then break end
		local d = (v > CELLS and xc[v - CELLS] or v) - (u > CELLS and xc[u - CELLS] or u)
		n = n + ((d == 1 or d == -1 or d == W or d == -W) and 7.96 or 11.26)
		u = v
	end
	if n == 0 then return 0 end
	local up = E.over(F, a, u)
	return up and up / math.max(n, 16) or nil
end
-- The same from where you stand, S: nil too when you may as well be on another floor, from which it goes otherwise.
function E.slope(F, a, S)
	local mine = E.rise(F, a)
	local i, odds = a > CELLS and F.xc[a - CELLS] or a, S.odds
	if not (mine and F.xid[i * 8 + 1] and odds and odds[S.level]) then return mine end
	for level = 0, 7 do
		local v = level ~= S.level and odds[level]
		if v and v < odds[S.level] + E.LIKELY then
			local n = level == 0 and i or F.xid[i * 8 + level]
			local other = n and F.D[n] ~= huge and E.rise(F, n)
			if other and math.abs(other - mine) > 0.1 then return nil end
		end
	end
	return mine
end

-- Way point i (0-based): its square (x, y), its level, and where the lines into it start.
local function point(L, i)
	local a, b, d, e, l, s1, s2 = byte(L.pts, i * 7 + 1, i * 7 + 7)
	return a * 256 + b, d * 256 + e, l, s1 * 256 + s2
end
E.point = point

-- --- a window of the ground -------------------------------------------------------------------------

-- { L, gx, gy (its lowest square), K = kind, M = walls, D = cost to the place, N = the next square on the way,
--   n = squares and levels in use, xid[square * 8 + level] = its number, xa = where its ways from other levels begin in xl
--   (0: none; twice that, and one more when its roof is not as its level says: see against), xl = those ways, a 0 after the
--   last, xc/xv = the square and level of number CELLS + 1, 2, ...; seed[i] = way point standing there }
-- All of them lists, used over again from window to window. Kept by other keys they were made anew by the game each time,
-- half a megabyte a window among caves.
-- The long lists come at their full size at once: grown one by one they throw away as much again as they keep.
-- (ROOM: the squares, and some for the other levels. Not over 7,900: more than byte can hand over.)
local ROOM = string.rep("\0", CELLS + 600)
local function list(n) return { byte(ROOM, 1, n or #ROOM) } end
local function newWindow()
	local first, xc = list(CELLS), {}         -- first[i] = the number of square i's level 1, the others follow it; 0: it has none
	return { K = list(), M = list(), D = list(), N = list(), xa = list(), xl = {}, xc = xc, xv = {}, first = first,
		seed = {}, past = {}, n = #ROOM, nx = 0,
		xid = setmetatable({}, { __index = function(_, key)
			local level = key % 8
			local i = (key - level) / 8
			local n = first[i]
			if n and n > 0 and level > 0 then
				n = n + level - 1
				if xc[n - CELLS] == i then return n end
			end
		end }) }
end

local function cellOf(L, wx, wy) return floor((wx - L.x0) / L.cs), floor((wy - L.y0) / L.cs) end
E.cellOf = cellOf
-- the middle of square i of window F, in world yards
local function spotOf(F, i)
	if i > CELLS then i = F.xc[i - CELLS] end
	local L = F.L
	local x = floor((i - 1) / W)
	return L.x0 + (F.gx + x - 1 + 0.5) * L.cs, L.y0 + (F.gy + (i - 1 - x * W) - 1 + 0.5) * L.cs
end
E.spotOf = spotOf
-- the number of square (cx, cy) in window F, or nil when it lies outside
local function numberOf(F, cx, cy)
	local x, y = cx - F.gx + 1, cy - F.gy + 1
	if x < 1 or y < 1 or x > SIDE or y > SIDE then return nil end
	return x * W + y + 1
end
E.numberOf = numberOf

local coroutine = coroutine

local function fill(F, L, cx, cy)
	local K, M, D, N, seed = F.K, F.M, F.D, F.N, F.seed
	F.L, F.gx, F.gy = L, cx - E.HALF, cy - E.HALF
	for i = 1, CELLS do K[i], M[i], D[i], N[i] = 0, 0, huge, 0 end
	for i = CELLS + 1, F.n do K[i], M[i], D[i], N[i] = nil, nil, nil, nil end
	local first, xa = F.first, F.xa
	for i = 1, CELLS do first[i] = 0 end
	for i = 1, F.n do xa[i] = 0 end
	for i = 1, #F.xc do F.xc[i] = 0 end
	for k in pairs(seed) do seed[k] = nil end
	F.n, F.nl = CELLS, 0
	rest()
	local C = L.side
	local gx, gy = F.gx, F.gy
	local ta, tb = floor(gx / C), floor((gx + SIDE - 1) / C)
	local tc, td = floor(gy / C), floor((gy + SIDE - 1) / C)
	for tx = ta, tb do
		for ty = tc, td do
			local t = tileOf(L, tx, ty)
			rest()
			if t and t.s then
				local s, NN = t.s, C * C
				local x1, x2 = math.max(gx, tx * C), math.min(gx + SIDE - 1, tx * C + C - 1)
				local y1, y2 = math.max(gy, ty * C), math.min(gy + SIDE - 1, ty * C + C - 1)
				local len = y2 - y1 + 1
				for x = x1, x2 do
					local p = (x - tx * C) * C + (y1 - ty * C) + 1
					local i = (x - gx + 1) * W + (y1 - gy + 1) + 1
					local q, e = p + NN, p + len
					while p + 7 < e do
						M[i], M[i + 1], M[i + 2], M[i + 3], M[i + 4], M[i + 5], M[i + 6], M[i + 7] = byte(s, p, p + 7)
						K[i], K[i + 1], K[i + 2], K[i + 3], K[i + 4], K[i + 5], K[i + 6], K[i + 7] = byte(s, q, q + 7)
						p, q, i = p + 8, q + 8, i + 8
					end
					while p < e do M[i], K[i] = byte(s, p), byte(s, q) p, q, i = p + 1, q + 1, i + 1 end
				end
				rest()
			end
		end
	end
	-- the other levels: first a number for each, then the ways between them
	local xid, xl, xc, xv = F.xid, F.xl, F.xc, F.xv
	local n, nl = CELLS, 0
	for pass = 1, 2 do
		for tx = ta, tb do
			for ty = tc, td do
				local t = tileOf(L, tx, ty)
				if t and t.s and t.nrec > 0 then
					local s, rec = t.s, t.rec
					for r = 1, t.nrec do
						local c, v, at = rec[r * 3 - 2], rec[r * 3 - 1], rec[r * 3]
						local ox = floor(c / C)
						local x, y = tx * C + ox - gx + 1, ty * C + (c - ox * C) - gy + 1
						if x >= 1 and y >= 1 and x <= SIDE and y <= SIDE then
							local i = x * W + y + 1
							local level = v % 8
							if pass == 1 then
								if level > 0 then
									n = n + 1
									if level == 1 then first[i] = n end
									K[n], M[n], D[n], N[n], xc[n - CELLS], xv[n - CELLS] = 1, 0, huge, 0, i, level
								end
								-- the first floor lies under the sky and the others under a roof; marked are those that do not
								xa[level > 0 and n or i] = floor(v / 8) % 2
							elseif K[level > 0 and xid[i * 8 + level] or i] ~= 0 then
								local me = level > 0 and xid[i * 8 + level] or i
								xa[me] = xa[me] + (nl + 1) * 2
								for j = at, at + floor(v / 16) - 1 do
									local from, mask = byte(s, t.from + j), byte(s, t.mask + j)
									for k = 1, 8 do
										if floor(mask / BIT[k]) % 2 == 1 then
											local o = i + OFF[k]
											if from > 0 then o = xid[o * 8 + from] end
											if o and K[o] ~= 0 then xl[nl + 1], xl[nl + 2] = o, k nl = nl + 2 end
										end
									end
								end
								nl = nl + 1
								xl[nl] = 0
							end
						end
						if r % 48 == 0 then rest() end
					end
				end
			end
		end
		F.n = n
		if pass == 1 then
			if NR.inside then NR.inside.frame(F) else F.Q = nil end
		end
	end
	F.nl = nl
	rest()
	F.walls = E.wallsIn(F)
	-- the way points that stand in it
	local np = 0
	for tx = ta, tb do
		for ty = tc, td do
			if tx >= 0 and ty >= 0 and tx < L.nx and ty < L.ny then
				local o = (tx * L.ny + ty) * 7
				local a, b = byte(L.dir, o + 6, o + 7)
				local a2, b2 = byte(L.dir, o + 13, o + 14)
				for w = a * 256 + b, a2 * 256 + b2 - 1 do
					local x, y, level = point(L, w)
					local i = numberOf(F, x, y)
					if i and level > 0 then i = xid[i * 8 + level] end
					if i and K[i] and K[i] ~= 0 then seed[i] = w np = np + 1 end
				end
			end
		end
	end
	F.np = np
	rest()
end

-- Walls you ran into: where the ground says you can pass and the game did
-- not let you. Kept a while, by square, level and side, and left out of every window made meanwhile. A side you pass
-- over after all is open again at once.
E.WALLS, E.WALL_FOR = 160, 900         -- how many are kept, and for how many seconds
E.GUESS_FOR = 120                      -- seconds a side next to one you ran into is taken for shut too, when you keep running into things there
E.SPREAD = { 0, 0, 1, 2, 4, 6 }        -- squares either side, by how often you ran into something round here within a minute
local walls = {}                      -- { c, cx, cy, level, side, till }
local bumps = {}                      -- { c, cx, cy, when }: the last few times
local function numberAt(F, cx, cy, level)
	local i = numberOf(F, cx, cy)
	if i and level > 0 then i = F.xid[i * 8 + level] end
	return i and F.K[i] and F.K[i] ~= 0 and i or nil
end
E.numberAt = numberAt
local function shutSide(F, a, k)      -- no step from square a over side k any more
	local i = (a > CELLS and F.xc[a - CELLS] or a) + OFF[k]
	if a <= CELLS and F.K[i] ~= 0 and floor(F.M[i] / BIT[BACK[k]]) % 2 == 0 then F.M[i] = F.M[i] + BIT[BACK[k]] end
	for level = 0, 7 do
		local v = level == 0 and i or F.xid[i * 8 + level]
		if not v then break end
		local j = floor((F.xa[v] or 0) / 2)
		if j > 0 then while F.xl[j] ~= 0 do if F.xl[j] == a then F.xl[j] = v end j = j + 2 end end
	end
end
function E.wallsIn(F)
	local n, t = 0, GetTime and GetTime() or 0
	for j = #walls, 1, -1 do
		local w = walls[j]
		if t > w[6] then table.remove(walls, j)
		elseif w[1] == F.L.c then
			local a = numberAt(F, w[2], w[3], w[4])
			if a then shutSide(F, a, w[5]) n = n + 1 end
		end
	end
	return n
end
local function learn(c, cx, cy, level, k, till)
	for _, w in ipairs(walls) do
		if w[5] == k and w[2] == cx and w[3] == cy and w[4] == level and w[1] == c then
			if till > w[6] then w[6] = till end
			return false
		end
	end
	if #walls >= E.WALLS then table.remove(walls, 1) end
	walls[#walls + 1] = { c, cx, cy, level, k, till }
	return true
end
local function sideOf(dx, dy) for k = 1, 8 do if DX[k] == dx and DY[k] == dy then return k end end end
-- You ran into something at square a of window F that stands toward (ux, uy) from (x, y): that side of the square is shut
-- from now on. Run into things again and again within a minute and it is longer than one square: the squares beside it
-- are taken for shut too, ever more of them, so a long fence is given up on and walked round.
function E.wall(F, a, x, y, ux, uy)
	local L = F.L
	local cx, cy = cellOf(L, x, y)
	local fx, fy = (x - L.x0) / L.cs - cx, (y - L.y0) / L.cs - cy
	local tx = ux > 0 and (1 - fx) / ux or ux < 0 and -fx / ux or huge      -- (which side of the square stands that way)
	local ty = uy > 0 and (1 - fy) / uy or uy < 0 and -fy / uy or huge
	local sx, sy = ux > 0 and 1 or -1, uy > 0 and 1 or -1
	local t, level, c, new = GetTime and GetTime() or 0, a > CELLS and F.xv[a - CELLS] or 0, L.c, false
	local n = 1
	for j = #bumps, 1, -1 do
		local w = bumps[j]
		if t - w[4] > 60 or w[1] ~= c then table.remove(bumps, j)
		elseif math.abs(w[2] - cx) <= 12 and math.abs(w[3] - cy) <= 12 then n = n + 1 end
	end
	bumps[#bumps + 1] = { c, cx, cy, t }
	local across = tx <= ty                                               -- it stands on the x side (else on the y side)
	local function shut(j, dx, dy, till)
		if learn(c, cx + (across and 0 or j), cy + (across and j or 0), level, sideOf(dx, dy), till) then new = true end
	end
	local far = t + E.WALL_FOR
	if across then shut(0, sx, 0, far) else shut(0, 0, sy, far) end
	if math.abs(tx - ty) < 0.45 then shut(0, sx, sy, far) end
	local more = E.SPREAD[n] or E.SPREAD[#E.SPREAD]
	if more > 0 then
		local till = t + E.GUESS_FOR
		for j = -more, more do
			if across then shut(j, sx, 0, till) else shut(j, 0, sy, till) end
			if j > -more then if across then shut(j, sx, -1, till) else shut(j, -1, sy, till) end end
			if j < more then if across then shut(j, sx, 1, till) else shut(j, 1, sy, till) end end
		end
	end
	return new
end
-- Is what stands toward (ux, uy) of (x, y), on square a, a wall the ground knows of itself? Then running into it tells
-- nothing new. (One that was learned here does: it is longer than was thought.)
function E.known(F, a, x, y, ux, uy)
	local L = F.L
	local cx, cy = cellOf(L, x, y)
	local i = a > CELLS and F.xc[a - CELLS] or a
	if numberOf(F, cx, cy) ~= i then return false end
	local fx, fy = (x - L.x0) / L.cs - cx, (y - L.y0) / L.cs - cy
	local tx = ux > 0 and (1 - fx) / ux or ux < 0 and -fx / ux or huge      -- (the same side E.wall would shut)
	local ty = uy > 0 and (1 - fy) / uy or uy < 0 and -fy / uy or huge
	if math.min(tx, ty) > E.TOUCH then return false end
	for _, w in ipairs(walls) do if w[1] == L.c and math.abs(w[2] - cx) <= 1 and math.abs(w[3] - cy) <= 1 then return false end end
	local sx, sy = ux > 0 and W or -W, uy > 0 and 1 or -1
	return not E.into(F, a, i + (tx <= ty and sx or sy)) and (math.abs(tx - ty) >= 0.45 or not E.into(F, a, i + sx + sy))
end
E.TOUCH = 0.35                         -- squares: that near to the side of a square you can be up against what stands on it
-- The next step of the way from square a is not to be had: shut for a while.
function E.noStep(F, a)
	local n = F.N[a]
	if not n or n == 0 then return false end
	local xc = F.xc
	local p, q = a > CELLS and xc[a - CELLS] or a, n > CELLS and xc[n - CELLS] or n
	local ax, ay = floor((p - 1) / W), (p - 1) % W
	local k = sideOf(floor((q - 1) / W) - ax, (q - 1) % W - ay)
	return k and learn(F.L.c, F.gx - 1 + ax, F.gy - 1 + ay, a > CELLS and F.xv[a - CELLS] or 0, k, (GetTime and GetTime() or 0) + E.GUESS_FOR) or false
end
-- You went from square a straight into square b: whatever was thought to stand between them doesn't.
function E.passed(F, a, b)
	if #walls == 0 then return end
	local xc, c = F.xc, F.L.c
	local p, q = a > CELLS and xc[a - CELLS] or a, b > CELLS and xc[b - CELLS] or b
	local ax, ay, bx, by = floor((p - 1) / W), (p - 1) % W, floor((q - 1) / W), (q - 1) % W
	local k = sideOf(bx - ax, by - ay)
	if not k then return end
	local x, y = F.gx - 1 + ax, F.gy - 1 + ay
	for j = #walls, 1, -1 do
		local w = walls[j]
		if w[1] == c and (w[5] == k and w[2] == x and w[3] == y
			or w[5] == BACK[k] and w[2] == x + DX[k] and w[3] == y + DY[k]) then
			table.remove(walls, j)
			if not F.been or F.been.id ~= F.id then F.been = { id = F.id } end      -- (the window in hand has it until it is worked out anew)
			F.been[p * 65536 + q], F.been[q * 65536 + p] = true, true
		end
	end
end
-- Was it only a wall you learned of that stood between two squares side by side, as window F has it? (number and place of both)
local function learned(F, p, ax, ay, q, bx, by)
	if F.been and F.been.id == F.id and F.been[p * 65536 + q] then return true end
	local k = #walls > 0 and sideOf(bx - ax, by - ay)
	for j = 1, k and #walls or 0 do
		local w = walls[j]
		if w[1] == F.L.c and (w[5] == k and w[2] == ax and w[3] == ay or w[5] == BACK[k] and w[2] == bx and w[3] == by) then return true end
	end
	return false
end
-- With those walls there is no way left from round (x, y): then it is a narrow door you caught on, not a wall. -> were there any?
function E.forgive(F, x, y)
	local cx, cy = cellOf(F.L, x, y)
	local any = false
	for j = #walls, 1, -1 do
		local w = walls[j]
		if w[1] == F.L.c and math.abs(w[2] - cx) <= E.HALF and math.abs(w[3] - cy) <= E.HALF then table.remove(walls, j) any = true end
	end
	if any then for j = #bumps, 1, -1 do bumps[j] = nil end end
	return any
end
function E.walls() return walls end

-- Work the costs out, outward from the seeds in F.sn/F.sc (squares and what they cost to begin with, cheapest
-- first), until `stop(cost)` says enough. The buckets hold the squares by cost, so nothing is ever sorted.
local BUCKETS = 64
local bucket, count = {}, {}
for i = 0, BUCKETS - 1 do bucket[i], count[i] = {}, 0 end
local function put(F, a, c)                      -- (a door's own square, reached from inside)
	F.D[a], F.N[a] = c, 0
	local b = c % BUCKETS
	local q = count[b] + 1
	count[b] = q
	bucket[b][q] = a
end
local function sweep(F, enough)
	local K, M, D, N = F.K, F.M, F.D, F.N
	local xa, xl = F.xa, F.xl
	local sn, sc, si, ns = F.sn, F.sc, F.si, F.ns
	local c, live = F.at, F.live
	if F.bucketsOf ~= bucket.owner then                   -- (another window used the buckets since: put this one's edge back)
		for i = 0, BUCKETS - 1 do count[i] = 0 end
		live = 0
		for i = 1, F.n do
			local d = D[i]
			if d ~= huge and d >= c then local b = d % BUCKETS local q = count[b] + 1 count[b] = q bucket[b][q] = i live = live + 1 end
		end
	end
	bucket.owner = F.id
	F.bucketsOf = F.id
	local work = 0
	local Q = F.Q                                          -- (the buildings of this window: Inside.lua)
	local I, outs, by = Q and NR.inside, Q and Q.outs, Q and Q.by
	while true do
		if live == 0 then
			local to = si <= ns and sc[si] or huge
			if Q and Q.hn > 0 and Q.hk[1] < to then to = floor(Q.hk[1]) end
			if to == huge then F.done = true break end
			if to > c then c = to end
		end
		while si <= ns and sc[si] <= c do
			local u = sn[si]
			if c < D[u] then
				D[u], N[u] = c, 0
				if by then by[u] = nil end
				local b = c % BUCKETS
				local q = count[b] + 1
				count[b] = q
				bucket[b][q] = u
				live = live + 1
			end
			si = si + 1
		end
		if Q and Q.hn > 0 and Q.hk[1] < c + 1 then
			local m, w = I.run(F, c, put)
			live, work = live + m, work + w
		end
		local b = c % BUCKETS
		local n = count[b]
		if n > 0 then
			local B = bucket[b]
			for q = 1, n do
				local u = B[q]
				if D[u] == c then
					local kind = K[u]
					local base = u <= CELLS
					if base then
						local mask = M[u]
						if kind == 1 and (mask ~= 0 or K[u + 1] == 0 or K[u - 1] == 0 or K[u + W] == 0 or K[u - W] == 0
							or K[u + W + 1] == 0 or K[u + W - 1] == 0 or K[u - W + 1] == 0 or K[u - W - 1] == 0) then
							kind = 4
							K[u] = 4
						end
						local cs, ca = c + STRAIGHT[kind], c + ASLANT[kind]
						local sides = OPEN[mask] or openSides(mask)
						local cut = CUT[mask]
						for j = 1, #sides do
							local k = sides[j]
							local v = u + OFF[k]
							local d = k <= 4 and cs or ca
							if d < D[v] and K[v] ~= 0 then
								if k > 4 then
									local mv = M[v]
									if K[u + DX[k] * W] == 0 or K[u + DY[k]] == 0 or cut[k] or mv ~= 0 and (CUT[mv] or openSides(mv) and CUT[mv])[BACK[k]] then
										d = d + CORNER[kind]
									end
								end
							end
							if d < D[v] and K[v] ~= 0 then
								D[v], N[v] = d, u
								local bb = d % BUCKETS
								local r = count[bb] + 1
								count[bb] = r
								bucket[bb][r] = v
								live = live + 1
							end
						end
					end
					local a = xa[u]
					if a > 1 then
						local cs, ca = c + STRAIGHT[kind], c + ASLANT[kind]
						local j = floor(a / 2)
						while xl[j] ~= 0 do
							local v = xl[j]
							local d = xl[j + 1] <= 4 and cs or ca
							if (v <= CELLS) ~= base then d = d + FLOOR end
							if d < D[v] then
								D[v], N[v] = d, u
								local bb = d % BUCKETS
								local r = count[bb] + 1
								count[bb] = r
								bucket[bb][r] = v
								live = live + 1
							end
							j = j + 2
						end
					end
					if outs and outs[u] then I.enter(F, u, c) end
					work = work + 1
				end
			end
			live = live - n
			count[b] = 0
		end
		if work >= 40 then
			work = 0
			F.at, F.live, F.si = c + 1, live, si
			if enough(c) then return end
			rest()
		end
		c = c + 1
	end
	F.at, F.live, F.si = c, 0, si
end

-- --- the web of way points --------------------------------------------------------------------------

-- G[w] = what way point w costs to the place, Y[w] = the yards that is, T[w] = the line taken on from it (its number)
local web = { G = {}, Y = {}, T = {}, hk = {}, hv = {}, hn = 0, top = 0 }
local function push(k, v)
	local hk, hv = web.hk, web.hv
	local i = web.hn + 1
	web.hn = i
	while i > 1 do
		local p = floor(i / 2)
		if hk[p] <= k then break end
		hk[i], hv[i] = hk[p], hv[p]
		i = p
	end
	hk[i], hv[i] = k, v
end
local function pop()
	local hk, hv, hn = web.hk, web.hv, web.hn
	local k, v = hk[1], hv[1]
	local lk, lv = hk[hn], hv[hn]
	hn = hn - 1
	web.hn = hn
	if hn > 0 then
		local i = 1
		while true do
			local l = i * 2
			if l > hn then break end
			if l < hn and hk[l + 1] < hk[l] then l = l + 1 end
			if hk[l] >= lk then break end
			hk[i], hv[i] = hk[l], hv[l]
			i = l
		end
		hk[i], hv[i] = lk, lv
	end
	return k, v
end
local function webReset()
	local G, Y, T = web.G, web.Y, web.T
	for i = 0, (land and land.n or 0) - 1 do G[i], Y[i], T[i] = huge, 0, -1 end
	web.hn, web.top = 0, 0
end
-- The line on from way point w: whether it is a lift, and where its walk is some 160 yards on (squares over from w, level),
-- what the walk to there costs, and the yards of the whole line.
local function onward(L, w)
	local o = web.T[w]
	if not o or o < 0 then return nil end
	local _, q, r, y, h1, h2, h3 = byte(L.lines, o * 7 + 1, o * 7 + 7)
	local cost = (q % 8) * 256 + r
	if cost == RIDE then return true end
	local h = h1 * 65536 + h2 * 256 + h3
	local at = floor(h / 8192)
	return false, floor(at / 41) - 20, at % 41 - 20, floor(h / 1024) % 8, h % 1024 * 2, cost, y * 8
end
-- The way point that line belongs to: where it comes out.
local function owner(L, o)
	local lo, hi = 0, L.n - 1                                                -- the last way point whose lines start at o or before
	while lo < hi do
		local m = floor((lo + hi + 1) / 2)
		local _, _, _, s = point(L, m)
		if s <= o then lo = m else hi = m - 1 end
	end
	return lo
end
function E.next(L, w)
	local o = web.T[w]
	if not o or o < 0 then return nil end
	return owner(L, o), onward(L, w) == true
end
-- A lift of the web that stops elsewhere than it says, both its ends in the place's own window: that window knows the real one,
-- and what it comes to. Taken all the same it made every way point about it far too near, in each window another.
-- (And one that says it comes out on open land, where really it ends deep in a building, is never taken: the Undercity's.)
local function wrong(L, v, u)
	local F = web.F
	local s = F and F.Q and NR.inside.stale(v, u)
	if not s then return false elseif s == 2 then return true end
	local x, y = point(L, v)
	local a, b = point(L, u)
	return E.numberOf(F, x, y) ~= nil and E.numberOf(F, a, b) ~= nil
end
-- Go on from the place outward until enough(cost) says so (it picks up where it left off).
local function webRun(L, enough)
	local G, Y, T = web.G, web.Y, web.T
	local lines, work = L.lines, 0
	while web.hn > 0 do
		if enough(web.hk[1]) then return end
		local g, u = pop()
		if g == G[u] then
			web.top = g
			local _, _, _, a = point(L, u)
			local _, _, _, b = point(L, u + 1)
			local y0 = Y[u]
			for o = a, b - 1 do
				local p, q, r, y = byte(lines, o * 7 + 1, o * 7 + 4)
				local v = p * 32 + floor(q / 8)
				local cost = (q % 8) * 256 + r
				if cost == RIDE then cost = wrong(L, v, u) and huge or RIDE_COST end
				if g + cost < G[v] then
					G[v], Y[v], T[v] = g + cost, y0 + y * 8, o
					push(g + cost, v)
				end
			end
			work = work + 1
			if work % 8 == 0 then rest() end
		end
	end
end

-- --- the walk to a place ----------------------------------------------------------------------------

local pool, ids = {}, 0
local function take()
	local F = table.remove(pool) or newWindow()
	ids = ids + 1
	F.id, F.sn, F.sc, F.si, F.ns, F.at, F.live, F.done, F.bucketsOf = ids, F.sn or {}, F.sc or {}, 1, 0, 0, 0, false, nil
	for k in pairs(F.past) do F.past[k] = nil end
	return F
end
-- three are in use at most: the place's own, yours, and the one being made. With room for two the third was thrown away and
-- made anew at nearly every new step.
local function give(F) if F and #pool < 3 then F.goal = nil pool[#pool + 1] = F end end

local walk                             -- { c, x, y, under, state = "work" | "ready" | "none", field, wx, wy (you, last told) }
local job                              -- the coroutine at work, for the walk above

-- The squares the place itself stands on: its own, or the nearest you can stand on (a person on a rock, a
-- chest on a roof), each with what is left to go. `under` = the place lies under a roof or rock: the level
-- below counts there, when there is one ("any": a hut over a cave, a terrace over another: the nearer one of all).
-- (Its own square first, whatever floor it has: of 135 people under a roof with no floor below their own square, and one
-- below the next, all stand up here: the innkeeper beside his cellar, the harbour master on his pier.)
local RINGS = { { 0, true }, { 0, false }, { 1, true }, { 2, true }, { 1, false }, { 2, false }, { 3, false }, { 4, false } }
-- The floor a thing at (x, y) is known to stand on, where the ground has more than one there: square and level, or nil.
E.LIFTS = 6000         -- how far round for a lift that gets there sooner (some 4,000 yards)
E.STANDS = 9           -- yards from the spot asked about
function E.standsAt(L, x, y)
	local s = L.stands
	local n = s and #s / 6 or 0
	if n == 0 then return nil end
	local cx, cy = cellOf(L, x, y)
	local best, bx, by, bl
	for gx = cx - 1, cx + 1 do
		local want = gx * 65536 + cy - 1
		local lo, hi = 0, n                                                 -- the first record not before (gx, cy - 1)
		while lo < hi do
			local m = floor((lo + hi) / 2)
			local a, b, c, d = byte(s, m * 6 + 1, m * 6 + 4)
			if (a * 256 + b) * 65536 + c * 256 + d < want then lo = m + 1 else hi = m end
		end
		while lo < n do
			local a, b, c, d, e, l = byte(s, lo * 6 + 1, lo * 6 + 6)
			local gy = c * 256 + d
			if a * 256 + b ~= gx or gy > cy + 1 then break end
			local px, py = L.x0 + (gx + (floor(e / 8) + 0.5) / 8) * L.cs, L.y0 + (gy + (e % 8 + 0.5) / 8) * L.cs
			local far = (px - x) ^ 2 + (py - y) ^ 2
			if far <= E.STANDS ^ 2 and (not best or far < best) then best, bx, by, bl = far, gx, gy, l end
			lo = lo + 1
		end
	end
	return bx, by, bl
end
local function placeSquares(F, L, x, y, under)
	local cx, cy = cellOf(L, x, y)
	local out = {}
	local K = F.K
	local sx, sy, sl = E.standsAt(L, x, y)
	local at = sx and numberAt(F, sx, sy, sl)
	if at then return { at, 0 } end
	for _, ring in ipairs(RINGS) do
		local r, deep = ring[1], ring[2]
		if under == "any" and not deep or under == true or not (under or deep) then
			for dx = -r, r do
				for dy = -r, r do
					local i = math.max(dx, -dx, dy, -dy) == r and numberOf(F, cx + dx, cy + dy)
					if i and (deep or under == "any") then
						for level = 1, 7 do
							local n = F.xid[i * 8 + level]
							if not n then break end
							if K[n] ~= 0 then
								out[#out + 1] = n
								out[#out + 1] = r * 14
							end
						end
					end
					if i and not deep and F.K[i] ~= 0 then
						out[#out + 1] = i
						out[#out + 1] = r * 14
					end
				end
			end
			if #out > 0 then return out end
		end
	end
	return out
end

local function seedOf(F, i, c)                      -- keep them cheapest first
	local sn, sc, n = F.sn, F.sc, F.ns
	local k = n + 1
	while k > 1 and sc[k - 1] > c do sn[k], sc[k] = sn[k - 1], sc[k - 1] k = k - 1 end
	sn[k], sc[k] = i, c
	F.ns = n + 1
end

local function onto(F, wx, wy) return numberOf(F, cellOf(F.L, wx, wy)) end
-- the least any level of square i costs (huge: no way on from it)
local function lowest(F, i)
	local d = i and F.D[i] or huge
	for level = 1, i and 7 or 0 do
		local n = F.xid[i * 8 + level]
		if not n then break end
		if F.D[n] < d then d = F.D[n] end
	end
	return d
end

-- A lift in the place's own window (the village on the rock and the valley under it): the web knows it, a walk over the
-- ground alone doesn't. The end of it you come to counts as a way in from there, where that beats the walk.
local function clean(F)                      -- (once more from the start, with the same seeds)
	for i = 1, F.n do F.D[i], F.N[i] = huge, 0 end
	if F.Q then NR.inside.clean(F.Q, true) end
	F.at, F.si, F.live, F.bucketsOf, F.done = 0, 1, 0, nil, false
end
local function byLift(F, L)
	local ends
	for i, w in pairs(F.seed) do
		local _, _, _, a = point(L, w)
		local _, _, _, b = point(L, w + 1)
		for o = a, b - 1 do
			local p, q, r = byte(L.lines, o * 7 + 1, o * 7 + 3)
			if (q % 8) * 256 + r == RIDE and not (F.Q and NR.inside.stale(w, p * 32 + floor(q / 8))) then ends = ends or {} ends[i] = w break end
		end
	end
	local ups = F.Q and NR.inside.lifts(F.Q)
	if not (ends or ups) then return end
	ends = ends or {}
	local G = web.G
	webRun(L, function(top)
		if top > E.LIFTS then return true end
		for _, w in pairs(ends) do if G[w] > top then return false end end
		for j = 1, ups and #ups or 0, 3 do if G[ups[j]] > top then return false end end
		return true
	end)
	local more
	local function goes(w)                   -- (by lift from here, and by one of the web's own: others stop elsewhere than it says)
		local n, ride = E.next(L, w)
		return (web.hn == 0 or G[w] <= web.hk[1]) and ride and not (F.Q and NR.inside.stale(w, n))
	end
	for i, w in pairs(ends) do
		if G[w] < F.D[i] and goes(w) then seedOf(F, i, G[w]) more = true end
	end
	for j = 1, ups and #ups or 0, 3 do
		local w, i, p = ups[j], ups[j + 1], ups[j + 2]
		if goes(w) and NR.inside.byWay(F, w, i, p, G[w]) then more = true end
	end
	if not more then return end
	clean(F)
	rest()
	sweep(F, function() return false end)
end

-- everything for a new place: its own window, then the web, then yours
local function work(P)
	local L = E.load(P.c)
	if not L then P.state = "none" return end
	if NR.inside and P.S then NR.inside.track(P.c, P.wx, P.wy, P.S) end      -- (in a building already? The first look came before its maps)
	rest()
	local cx, cy = cellOf(L, P.x, P.y)
	local F = take()
	P.making = F
	fill(F, L, cx, cy)
	local I = F.Q and NR.inside or nil
	local inn, at = false, nil
	if I then inn, at = I.goal(P, F) end                                    -- (in a building: that very floor of it, no square)
	local sq = at or not inn and placeSquares(F, L, P.x, P.y, P.under) or {}
	F.goal = sq[1]
	for i = 1, #sq, 2 do seedOf(F, sq[i], sq[i + 1]) end
	local mx, my = cellOf(L, P.wx, P.wy)
	local me = numberOf(F, mx, my)
	local function here()                                                   -- is the way from where you stand known?
		local S = P.S
		if S and S.i then return I ~= nil and I.left(F, S.i, S.p) < huge end
		return me ~= nil and lowest(F, me) < huge
	end
	local never = function() return false end
	sweep(F, never)
	webReset()
	web.F = F
	rest()
	-- shut in by itself (a ledge, a walled yard with no way in we know): lead as near as the ground goes
	local any = false
	for try = 0, 9 do
		for i in pairs(F.seed) do if F.D[i] < huge then any = true break end end
		if not any and I then any = I.some(F) end
		if any or here() then break end
		local r, more = try, false
		for dx = -r, r do
			for dy = -r, r do
				local i = math.max(dx, -dx, dy, -dy) == r and numberOf(F, cx + dx, cy + dy)
				for level = 0, i and 7 or -1 do
					local n = level == 0 and i or F.xid[i * 8 + level]
					if not n then break end
					if F.K[n] ~= 0 and F.D[n] == huge then seedOf(F, n, F.at + 60 + r * 40) more = true end
				end
			end
		end
		if I and I.beside(F, P.x, P.y, r * 3 + 1, F.at + 60 + r * 40) then more = true end
		if more then F.done, P.shut = false, true sweep(F, never) end
	end
	-- the way points round the place
	for i, w in pairs(F.seed) do
		local d = F.D[i]
		if d < huge then
			web.G[w], web.Y[w] = d, floor(d * 0.62)
			push(d, w)
		end
	end
	if I then I.ways(F, function(w, d, yd) if d < web.G[w] then web.G[w], web.Y[w] = d, yd push(d, w) end end) end
	if any then byLift(F, L) end
	P.web = any
	P.near = F                                   -- kept: you walk into it at the end
	if (P.S and P.S.i or me and math.max(math.abs(mx - cx), math.abs(my - cy)) <= E.HALF - 8) and here() then
		P.field, P.making = F, nil
		P.state = "ready"
		return
	end
	P.making = nil
	P.state = "work"
end

-- The way on from way point w (square i of window F), some 160 yards along: -> that square of F, its cost, and the
-- yards from there to the place. The next way point itself may lie outside the window.
-- (in a building: nil, its cost, the yards, building, piece and the spot there. bi, bp: the building and piece w stands in)
local function nextOf(P, F, L, w, i, bi, bp)
	local ride, dx, dy, level, c, whole, yd = onward(L, w)
	local I = F.Q and NR.inside
	if ride == false then
		local x, y = point(L, w)
		local h = numberOf(F, x + dx, y + dy)
		if h and level > 0 then h = F.xid[h * 8 + level] end
		local left = math.max(0, web.Y[w] - floor(yd * c / whole))
		if h and h ~= i and F.K[h] ~= 0 and not F.seed[h] then return h, web.G[w] - c, left
		elseif h and h ~= i and F.K[h] == 0 and I then
			local i2, p2, x2, y2 = I.on(L, x + dx, y + dy, level)
			if i2 then return nil, web.G[w] - c, left, i2, p2, x2, y2 end
		end
	elseif ride == nil and P.near then
		-- the place's own window knows the walk from here: as far along it as this window reaches
		local M = P.near
		local x, y, level = point(L, w)
		local n = numberOf(M, x, y)
		if n and level > 0 then n = M.xid[n * 8 + level] end
		local h, g1
		if bi then
			n = I.out(M, F, bi, bp)
			if n == false then return nil end
		end
		while n and n ~= 0 do
			local q = n > CELLS and M.xc[n - CELLS] or n
			local ox = floor((q - 1) / W)
			local j = numberOf(F, M.gx + ox - 1, M.gy + (q - 1 - ox * W) - 1)
			if j and n > CELLS then j = F.xid[j * 8 + M.xv[n - CELLS]] end
			if not (j and F.K[j] ~= 0) then break end
			h, g1 = j, n
			n = M.N[n]
			if n == 0 and I and M.Q and M.Q.by[g1] then                  -- (in by a door: out by the next, and on)
				n = I.out(M, F, I.behind(M, g1))
				if n == false then return nil end
			end
		end
		if h and h ~= i then return h, M.D[g1], (E.yards(M, g1)) end
	end
end

-- a window round where you stand now, from the web's costs
local function around(P)
	local L = E.load(P.c)
	if not L then P.state = "none" return end
	local cx, cy = cellOf(L, P.wx, P.wy)
	local lost = P.vx                                                      -- (been at the end of the way, and it was in vain: E.dead)
	P.vx = nil
	-- close to the place its own window serves, and all over the buildings it knows
	local G0 = P.near
	local si, sp = P.S and P.S.i, P.S and P.S.p
	if G0 and si and G0.Q and NR.inside.left(G0, si, sp) < huge then
		if P.field ~= G0 then give(P.field) end
		P.field, P.state = G0, "ready"
		return
	end
	if G0 and not si and math.max(math.abs(cx - G0.gx - E.HALF), math.abs(cy - G0.gy - E.HALF)) <= E.HALF - 10 then
		local n, S = numberOf(G0, cx, cy), P.S
		if n and S and S.cx == cx and S.cy == cy and S.level > 0 then n = G0.xid[n * 8 + S.level] or n end
		if G0.D[n] < huge or not (S and S.cx) and lowest(G0, n) < huge then
			if P.field ~= G0 then give(P.field) end
			P.field, P.state = G0, "ready"
			return
		end
	end
	if not P.web then P.state = P.field and "ready" or "none" return end
	local F = take()
	P.making = F
	fill(F, L, cx, cy)
	local G, seed = web.G, F.seed
	local added = {}
	local I, Q = F.Q and NR.inside or nil, F.Q
	if I then I.gates(F, G0) end                                            -- (the doors of the building the place is in)
	-- what it costs from where you stand: from your own level when it is known (the cave under the hill has its own way out)
	local function mine()
		local i, S = onto(F, P.wx, P.wy), P.S
		if S and S.i then return I and I.left(F, S.i, S.p) or huge end
		if not i then return huge end
		if S and S.cx and S.cx - F.gx + 1 == floor((i - 1) / W) and numberOf(F, S.cx, S.cy) == i then
			local n = S.level > 0 and F.xid[i * 8 + S.level] or i
			if F.K[n] and F.K[n] ~= 0 then return F.D[n] end
		end
		return lowest(F, i)
	end
	local more, all, dead = 900, nil, P.dead
	local skip = {}                    -- (way points from which the web goes over a lift of this very window: Inside.lua knows where it really stops)
	local function vain(w)             -- (did w lead nowhere, or does the web lead on from it over one of this window that did?)
		if not dead then return false end
		local n = w
		while n do
			if dead[n] then return true end
			local x, y = point(L, n)
			if not numberOf(F, x, y) then return false end
			n = E.next(L, n)
		end
		return false
	end
	local function raised(w)           -- (the web, which counts squares, is only roughly right where houses stand: the way must not end at w for that)
		local on = skip and vain(w) and huge or I and I.passes(F, w) or 0
		if on < huge then return on end
		if skip then skip[w] = true return nil end
		return 0
	end
	while true do
		-- the web, out to the way points round you, and some way past the nearest of them
		local best
		all = nil
		webRun(L, function(top)
			if best and top > best + more then return true end
			if best == nil or not all then
				local low, open
				for _, w in pairs(seed) do
					if G[w] <= web.top then if not low or G[w] < low then low = G[w] end else open = true end
				end
				for j = 1, Q and Q.pn or 0 do
					local w = Q.pw[j]
					if G[w] <= web.top then if not low or G[w] < low then low = G[w] end else open = true end
				end
				best, all = low, not open
			end
			return all
		end)
		rest()
		-- Each a hair more than its due, the more the farther off the place: so a way point on the way to the next
		-- one never ends the way there, and it is looked along as far as this window reaches.
		local at, back = F.at, false
		for i, w in pairs(seed) do
			local g = G[w]
			if not added[w] and (g <= web.top or web.hn == 0) and g < huge then
				added[w] = true
				local on = raised(w)
				if on then
					local h, cost, yd, i2, p2, x2, y2 = nextOf(P, F, L, w, i)
					if h and dead and dead[-E.key(F, h)] then h = nil end
					if on > 0 or i2 and dead and dead[-(i2 * 8192 + p2)] then i2 = nil end -- (the next way point stands in this window, too, and knows better)
					-- (its own cost may lead through the wall you ran into)
					if not (h and F.walls > 0) then seedOf(F, i, g + floor(g / 64) + (I and math.max(on, (h or i2) and F.Q.nn > 0 and 120 or 0) or 0)) end
					if h then
						seedOf(F, h, cost + floor(cost / 64) + on)
						F.past[h] = yd
					elseif i2 then I.far(F, i2, p2, x2, y2, cost + floor(cost / 64), yd) end
					if ((h or i2) and cost or g) < at then back = true end
				end
				rest()
			end
		end
		for j = 1, Q and Q.pn or 0 do                                 -- (and those that stand in a building)
			local w, g = Q.pw[j], G[Q.pw[j]]
			if not added[w] and (g <= web.top or web.hn == 0) and g < huge then
				added[w] = true
				local on = raised(w)
				if on then
					local h, cost, yd, i2, p2, x2, y2 = nextOf(P, F, L, w, nil, Q.pi[j], Q.pp[j])
					if h and dead and dead[-E.key(F, h)] then h = nil end
					if on > 0 or i2 and dead and dead[-(i2 * 8192 + p2)] then i2 = nil end
					I.byWay(F, w, Q.pi[j], Q.pp[j], g + floor(g / 64) + math.max(on, (h or i2) and 120 or 0))
					if h then
						seedOf(F, h, cost + floor(cost / 64) + on)
						F.past[h] = yd
					elseif i2 then I.far(F, i2, p2, x2, y2, cost + floor(cost / 64), yd) end
					if ((h or i2) and cost or g) < at then back = true end
				end
				rest()
			end
		end
		F.done = false
		if back then clean(F) rest() end                              -- (some of these cost less than what is worked out already: once more, from the cheapest)
		sweep(F, function(c) local d = mine() return d < huge and c > d + E.PAST end)
		-- (a way found that is longer than the web has got to: a way point not counted yet may lead there sooner)
		local d = mine()
		if d < huge then
			if all or web.hn == 0 or web.hk[1] >= d then break end
			more = d - (best or 0) + 1
		elseif web.hn == 0 or all or more > 60000 then
			-- no way in from any of these: those that led nowhere count after all
			if not dead and not (skip and next(skip)) then break end
			if lost then
				P.making, P.state, P.vx, P.vy = nil, "none", P.wx, P.wy
				give(F)
				return
			end
			for w in pairs(P.dead or {}) do added[w] = nil end
			for w in pairs(skip or {}) do added[w] = nil end
			dead, all, skip = nil, nil, nil                             -- (P.dead stays: come to one of them again, and there is no way: E.dead)
		end
		if d == huge then more = more * 4 end
	end
	P.making = nil
	local old = P.field
	P.field, P.state = F, "ready"
	if old and old ~= P.near then give(old) end
end

-- --- one slice a frame ------------------------------------------------------------------------------

local driver
local clock = function() return debugprofilestop and debugprofilestop() or 0 end
local sliceEnd = 0
rest = function()
	if coroutine.running and job and coroutine.running() == job and clock() >= sliceEnd then coroutine.yield() end
end
E.yields = 0
local function pump(budget)
	if not job then return true end
	sliceEnd = clock() + budget
	local ok, err = coroutine.resume(job)
	if not ok then
		local co = job
		job = nil
		if walk then walk.state, walk.making = "none", nil end
		if NR.caught then NR.caught(err, co) end      -- (the arrow points straight at the place, and we get to know why)
		return true
	end
	if coroutine.status(job) == "dead" then job = nil return true end
	return false
end
E.pump = pump
local onReady
local function frameTick()
	if NR.later and NR.later("ground") then return end      -- (a kill or hand-in fills this frame)
	local P = walk
	local done = pump(P and not P.field and E.FIRST or E.SLICE)
	if done then
		if driver then driver:Hide() end
		if onReady then onReady() end
	end
end
E.frameTick = NR.timed and NR.timed(frameTick, "ground") or frameTick
local function start(f, P)
	job = coroutine.create(function() f(P) if P.state == "work" then around(P) end end)
	if not driver and CreateFrame then
		driver = CreateFrame("Frame")
		driver:Hide()
		driver:SetScript("OnUpdate", E.frameTick)
	end
	if driver then driver:Show() end
end
function E.whenReady(f) onReady = f end
function E.busy() return job ~= nil end

-- Lead to (x, y) on continent c from (wx, wy): starts the work when the place is new. `under` = it lies under a
-- roof or rock; `S` = the square and level you stand on, when known (E.stand). -> the walk: .state "work" (not yet), "ready", or "none" (no ground known for it)
function E.to(c, x, y, under, wx, wy, S)
	local P = walk
	if not (P and P.c == c and math.abs(P.x - x) < 0.6 and math.abs(P.y - y) < 0.6 and P.under == under) then
		E.stop()
		if not E.has(c) then return nil end
		P = { c = c, x = x, y = y, under = under, state = "work", wx = wx, wy = wy, S = S }
		walk = P
		start(work, P)
		return P
	end
	P.wx, P.wy, P.S = wx, wy, S
	if P.vx and not job and (wx - P.vx) ^ 2 + (wy - P.vy) ^ 2 > 900 then start(around, P) end      -- (no way from there; from here there may be one)
	if not job and P.state == "ready" then
		-- near the edge of what is worked out: the next window, while this one still serves
		local F = P.field
		local cx, cy = cellOf(F.L, wx, wy)
		local far = math.max(math.abs(cx - F.gx - E.HALF), math.abs(cy - F.gy - E.HALF))
		local i = S and S.i
		if i then
			-- in the house the place is in: only the place's own window knows the way in there (I.gates: the others know its doors, and
			-- would send you out by one of them)
			local G0 = P.near
			if F ~= G0 and G0 and F.Q and F.Q.shut and F.Q.shut[i - 1e6] and NR.inside.left(G0, i, S.p) < huge then
				give(F)
				P.field, F = G0, G0
				far = math.max(math.abs(cx - F.gx - E.HALF), math.abs(cy - F.gy - E.HALF))
			end
			-- in a building: what is worked out holds all over it; and where nothing is, a window made for you, once for each spot
			local none = not F.Q or NR.inside.left(F, i, S.p) == huge
			if (none and (P.rx ~= i or P.ry ~= S.p or P.rl ~= -1) or not none and F ~= P.near and far > E.MOVE) and (P.web or F ~= P.near) then
				if none then P.rx, P.ry, P.rl = i, S.p, -1 end
				start(around, P)
			end
		elseif far > (F == P.near and E.HALF - (F.Q and F.Q.nn > 0 and 5 or 10) or E.MOVE) and (P.web or F ~= P.near) then
			start(around, P)
		elseif S and S.cx == cx and S.cy == cy and (S.cx ~= P.rx or S.cy ~= P.ry or S.level ~= P.rl) then
			-- no way on worked out from the very level you stand on (you fell into a cave, or ran back past what was
			-- worked out): a window made for that level, once for each spot
			local n = numberOf(F, cx, cy)
			if n and S.level > 0 then n = F.xid[n * 8 + S.level] end
			if n and F.K[n] ~= 0 and F.D[n] == huge and P.web then
				P.rx, P.ry, P.rl = S.cx, S.cy, S.level
				start(around, P)
			end
		end
	end
	return P
end

-- The same place again, from the start: the ground has just changed (a wall you ran into).
function E.again()
	local P = walk
	if not P then return end
	local c, x, y, under, wx, wy, S = P.c, P.x, P.y, P.under, P.wx, P.wy, P.S
	E.stop()
	return E.to(c, x, y, under, wx, wy, S)
end
-- The way ended right here, at a way point, and doesn't go on: what the web says of it is no use. Once more without it.
-- (or at the spot along its line: less than nothing, -E.key of the square, in a house -(building * 8192 + piece))
-- Back at a way point of those, for want of a better: no way is known, so straight at the place, until one is found farther on.
function E.dead(w)
	local P = walk
	if job or not (P and P.web and P.state == "ready" and w) then return false end
	if P.dead and P.dead[w] then
		if w >= 0 then P.state, P.vx, P.vy = "none", P.wx, P.wy end
		return false
	end
	P.dead = P.dead or {}
	P.dead[w] = true
	start(around, P)
	return true
end
function E.stop()
	job = nil
	if driver then driver:Hide() end
	local P = walk
	walk = nil
	if not P then return end
	give(P.making)
	if P.field ~= P.near then give(P.field) end
	give(P.near)
end
-- All the working room back. Only the packed ground itself stays: a folder loads once, then not again before a /reload.
function E.drop()
	E.stop()
	land, pool, tiles = nil, {}, {}
	if NR.inside then NR.inside.drop() end
	web.G, web.Y, web.T, web.hk, web.hv, web.hn, web.top, web.F = {}, {}, {}, {}, {}, 0, 0
	for i = 0, BUCKETS - 1 do bucket[i], count[i] = {}, 0 end
	bucket.owner = nil
end
function E.walk() return walk end

-- --- reading the answer -----------------------------------------------------------------------------

-- Can you step from square a straight into square b (next to it)?
local function step(F, a, b)
	if a <= CELLS and b <= CELLS then
		local K = F.K
		if K[b] == 0 or K[a] == 0 then return false end
		local d = a - b
		for k = 1, 8 do if OFF[k] == d then return floor(F.M[b] / BIT[k]) % 2 == 0 end end
		return false
	end
	local j, xl = floor((F.xa[b] or 0) / 2), F.xl
	if j > 0 then while xl[j] ~= 0 do if xl[j] == a then return true end j = j + 2 end end
	return false
end
E.step = step

-- The square (with its level) you step onto at number i coming from square a, or nil. The ground first.
local function into(F, a, i)
	if a <= CELLS and step(F, a, i) then return i end
	local b = (F.xa[i] or 0) > 1 and step(F, a, i) and i or nil
	if b then return b end
	local xid = F.xid
	for level = 1, 7 do
		local n = xid[i * 8 + level]
		if not n then break end
		if step(F, a, n) then return n end
	end
end

E.into = into

-- One number for a square and its floor that holds in every window, and back: -> its number in window F, or nil.
function E.key(F, a)
	local p = a > CELLS and F.xc[a - CELLS] or a
	return ((F.gx - 1 + floor((p - 1) / W)) * 65536 + F.gy - 1 + (p - 1) % W) * 8 + (a > CELLS and F.xv[a - CELLS] or 0)
end
function E.find(F, key)
	local spot = floor(key / 8)
	return E.numberAt(F, floor(spot / 65536), spot % 65536, key % 8)
end
-- How high square a of window F lies (it starts over at 256 L.up), and: that floor of square (cx, cy) the way goes on from which
-- lies nearest to height z, or the lowest when there is no telling. nil: none
function E.high(F, a)
	local p = a > CELLS and F.xc[a - CELLS] or a
	local h = tall(F.L, F.gx - 1 + floor((p - 1) / W), F.gy - 1 + (p - 1) % W, a > CELLS and F.xv[a - CELLS] or 0)
	return h and h * F.L.up
end
function E.near(F, cx, cy, z)
	local i = numberOf(F, cx, cy)
	local best, low
	for level = 0, i and 7 or -1 do
		local n = level == 0 and i or F.xid[i * 8 + level]
		if not n then break end
		if F.K[n] ~= 0 and F.D[n] ~= huge then
			local h = z and tall(F.L, cx, cy, level)
			local w = 256 * F.L.up
			local d = h and math.abs((h * F.L.up - z + w / 2) % w - w / 2) or 0
			if not low or d < low then best, low = n, d end
		end
	end
	return best
end

-- The same, or over the corner in two: square a to n, aslant from it, by one of the two beside them.
local function reach(F, a, n, ia, ib)
	if step(F, a, n) then return true end
	local d = ib - ia
	local dx = d > 1 and W or d < -1 and -W or 0
	local dy = d - dx
	if dx == 0 or dy == 0 then return false end
	for q = 1, 2 do
		local s = ia + (q == 1 and dx or dy)
		if F.K[s] ~= 0 and step(F, a, s) and step(F, s, n) then return true end
		for level = 1, 7 do
			local e = F.xid[s * 8 + level]
			if not e then break end
			if step(F, a, e) and step(F, e, n) then return true end
		end
	end
	return false
end

E.OVERHANG = 5         -- yards
-- Where you stand in window F: the square, and which level of it. The game never says how high you are, so every
-- level of a square is kept with its odds against it, and what you do tells them apart: a step no floor allows
-- counts against that floor, and so does running into a wall where that floor has none (E.doubt); the roof over
-- your head, or none, tips the scale between floors that are as likely. S = { cx, cy, level, odds } remembers from
-- one look to the next.
E.MISS, E.MOST = 2.5, 4
E.LIKELY = 1.5                        -- another floor with no more than this against it, over the one you are thought to be on, is as likely
E.UNDER, E.OPEN = 1.5, 0.5             -- against open ground when you are under a roof; against a covered floor when you are not (not every roof tells)
local function against(F, n, level, S)              -- what being under a roof, or not, says against that floor
	local over = (level > 0) ~= ((F.xa[n] or 0) % 2 == 1)
	return S.inside and not over and E.UNDER or over and not S.inside and E.OPEN or 0
end
local function settle(F, i, S, from)                -- the level with the least against it; the one you were on already when they are even
	local odds, best, low = S.odds, nil, nil
	for level = 0, 7 do if odds[level] and (not low or odds[level] < low) then low = odds[level] end end
	for level = 0, 7 do
		local v = odds[level]
		if v then
			v = math.min(v - low, E.MOST)
			odds[level] = v
			local n = level == 0 and i or F.xid[i * 8 + level]
			local rank = v + against(F, n, level, S) + (from == level and -0.3 or 0) + (F.D[n] == huge and 0.2 or F.D[n] * 1e-6)
			if not best or rank < best then best, S.level = rank, level end
		end
	end
	return S.level == 0 and i or F.xid[i * 8 + S.level]
end
-- Come down from a bridge, a rampart, the edge of a cliff: you are on the floor that lies as much lower as the fall was long (unless
-- it was a jump on the spot, which is likelier: E.DROP). One height is all a square has: at the foot of a cliff whose top is in the
-- same one you stand, as far as the way goes, on the nearest square that is as low as you are (S.foot).
E.DROP = 0.4
local function fell(F, S, i, cx, cy, wx, wy, indoors)
	local z, s, I, L, w = S.fellz, S.fells, NR.inside, F.L, 256 * F.L.up
	S.fellz = nil
	if not I or GetTime() - S.fellt > 3 then return nil end
	local function odds(n, x, y, level)
		local h = n and F.K[n] ~= 0 and tall(L, x, y, level)
		if not h then return nil end
		local d = (z - h * L.up + 8) % w - 8
		return I.fell(d, s) + (d > 2.5 and E.DROP or 0)
	end
	local new, low = {}, nil
	for level = 0, 7 do
		local o = odds(level == 0 and i or F.xid[i * 8 + level], cx, cy, level)
		new[level] = o
		if o and (not low or o < low) then low = o end
	end
	if low and F.xid[i * 8 + 1] then
		S.odds, S.was, S.cx, S.cy, S.level, S.inside, S.foot = new, S.was or {}, cx, cy, -1, indoors, nil
		if low < 1 then return settle(F, i, S) end
	end
	local best, bx, by, bl, near
	for k = 1, 8 do
		local x, y = cx + DX[k], cy + DY[k]
		local b = numberOf(F, x, y)
		for level = 0, b and 7 or -1 do
			local n = level == 0 and b or F.xid[b * 8 + level]
			local o = odds(n, x, y, level)
			if o and (not low or o < low) and F.D[n] ~= huge then
				local d = E.outside(F, n, wx, wy)
				if d < E.OVERHANG and (not near or d + o * 5 < near) then best, bx, by, bl, near = n, x, y, level, d + o * 5 end
			end
		end
	end
	if not best then return nil end
	S.odds, S.was, S.cx, S.cy, S.level, S.inside, S.foot = { [bl] = 0 }, S.was or {}, bx, by, bl, indoors, true
	return best
end
-- Do two squares side by side lie so far over and under each other that there is no step?
local function sheer(F, a, n)
	local h, z = E.high(F, a), E.high(F, n)
	return h and z and math.abs((h - z + 128 * F.L.up) % (256 * F.L.up) - 128 * F.L.up) > E.OVERHANG
end
function E.stand(F, wx, wy, S, indoors)
	local cx, cy = cellOf(F.L, wx, wy)
	local i = numberOf(F, cx, cy)
	if not i then return nil end
	indoors = indoors and true or false
	local K, xid = F.K, F.xid
	local odds = S.odds
	if S.fellz then
		local n = fell(F, S, i, cx, cy, wx, wy, indoors)
		if n then return n end
	end
	if not odds then
		odds = {}
		S.odds, S.was = odds, {}
		-- (logged in, or reloaded, right where you logged out: the floor that was plain then still is)
		-- only at login: gone with the first square that isn't it, or a minute after it was first read
		local k = NakisRoadChar and NakisRoadChar.floor
		if k then
			local t = GetTime and GetTime() or 0
			E.floorAt = E.floorAt or t
			if k[1] ~= F.L.c or k[2] ~= cx or k[3] ~= cy or t - E.floorAt > 60 then NakisRoadChar.floor, k = nil, nil end
		end
		if k and (k[4] == 0 and K[i] ~= 0 or xid[i * 8 + k[4]]) and xid[i * 8 + 1] then
			for level = 0, 7 do
				local n = level == 0 and i or xid[i * 8 + level]
				odds[level] = n and K[n] ~= 0 and (level == k[4] and 0 or E.MISS) or nil
			end
			S.cx, S.cy, S.level, S.inside = cx, cy, k[4], indoors
			return settle(F, i, S, k[4])
		end
	end
	if not xid[i * 8 + 1] then                                       -- one floor: that one
		-- (running along the foot of a cliff that hangs over, a few yards into the square of its top: there is no step up, so you are still at its foot)
		local b = S.cx and (S.cx ~= cx or S.cy ~= cy) and math.abs(S.cx - cx) <= 1 and math.abs(S.cy - cy) <= 1 and numberOf(F, S.cx, S.cy)
		local low = b and K[i] ~= 0 and (S.foot or xid[b * 8 + 1]) and (S.level == 0 and b or xid[b * 8 + S.level])
		if low and K[low] ~= 0 and not reach(F, low, i, b, i) and E.outside(F, low, wx, wy) < E.OVERHANG then return low end
		S.inside, S.foot = indoors, nil
		if S.cx ~= cx or S.cy ~= cy then
			for level = 1, 7 do odds[level] = nil end
			odds[0] = K[i] ~= 0 and 0 or nil
			S.cx, S.cy, S.level = cx, cy, 0
		end
		return K[i] ~= 0 and i or nil
	end
	if S.cx == cx and S.cy == cy then
		if S.inside ~= indoors then S.inside = indoors return settle(F, i, S, S.level) end
		local n = S.level == 0 and i or xid[i * 8 + S.level]
		if n and K[n] ~= 0 then return n end
	end
	S.inside = indoors
	local spot = cx * 65536 + cy
	-- come off a lift: from its other end, as likely as from this one
	local ride = S.ride
	local over = ride and math.abs(ride.cx - cx) <= 1 and math.abs(ride.cy - cy) <= 1 and numberOf(F, ride.cx, ride.cy)
	local top = over and (ride.level == 0 and over or xid[over * 8 + ride.level])
	local up
	local wrong, fork = S.wrong and S.wrong[spot], false             -- (the floor you turned out not to be on, the last time you came by here)
	local was, new = S.cx and math.abs(S.cx - cx) <= 1 and math.abs(S.cy - cy) <= 1 and numberOf(F, S.cx, S.cy), S.was
	local from, near
	for level = 0, 7 do
		local n = level == 0 and i or xid[i * 8 + level]
		new[level] = nil
		if n and K[n] ~= 0 then
			local best = 0
			if was and next(odds) then
				best = huge
				for l0 = 0, 7 do
					local v = odds[l0]
					local a = v and (l0 == 0 and was or xid[was * 8 + l0])
					if a and K[a] ~= 0 then
						-- (a wall you learned of says nothing when you walked on as high as you were: it was none. Up onto a roof is no step)
						local miss = reach(F, a, n, was, i) and 0 or sheer(F, a, n) and 2 * E.MISS or learned(F, was, S.cx, S.cy, i, cx, cy) and 0 or E.MISS
						if miss == 0 and l0 == S.level then          -- two floors you may have stepped onto: the one the way leads by
							local d = level == wrong and huge or F.D[n]
							if near then fork = true end
							if not near or d < near then from, near = level, d end
						end
						v = v + miss
						if v < best then best = v end
					end
				end
				if best == huge then best = 0 end
			end
			if top and (n == top or reach(F, top, n, over, i)) then best, up = 0, up or level end
			new[level] = best
		end
	end
	if not from and was then                                         -- none it goes on to: the one as far from the place as you were
		local a = S.level == 0 and was or xid[was * 8 + S.level]
		local d, low = a and F.D[a], 60
		for level = 0, 7 do
			local n = level == 0 and i or xid[i * 8 + level]
			if d and new[level] and math.abs(F.D[n] - d) < low then from, low = level, math.abs(F.D[n] - d) end
		end
	end
	if up and (not near or (ride.x - wx) ^ 2 + (ride.y - wy) ^ 2 < (ride.fx - wx) ^ 2 + (ride.fy - wy) ^ 2) then from, fork = up, false end
	S.odds, S.was = new, odds
	S.cx, S.cy, S.level = cx, cy, -1
	local n = settle(F, i, S, from)
	if fork then S.fork, S.took = spot, S.level end                      -- (where the floors parted, and which one was taken to be yours)
	return n
end
-- You got nowhere where the floor you are thought to be on goes on, heading (ux, uy) when that is known: is another floor as
-- likely? Then it is that one. If not, it is likelier now: by a good deal when that floor does end there, or when the one you
-- are thought to be on has no way on at all (`off`), else by a little.
E.HINT, E.TELLS = 0.25, 1.25
local function real(F, S)                            -- (none of them the top of a tent: nobody gets up there)
	local I = F.Q and NR.inside
	for level = 0, I and 7 or -1 do
		local h = level ~= S.level and S.odds[level] and tall(F.L, S.cx, S.cy, level)
		if h and I.gone(F.L, h * F.L.up) then S.odds[level] = nil end
	end
end
function E.doubt(F, S, ux, uy, off)
	local i = S.cx and numberOf(F, S.cx, S.cy)
	if not (i and S.odds and S.odds[S.level]) then return false end
	real(F, S)
	local was, best, low = S.level, nil, nil
	local function rank(level) return S.odds[level] + against(F, level == 0 and i or F.xid[i * 8 + level], level, S) end
	for level = 0, 7 do
		if level ~= was and S.odds[level] then local r = rank(level) if not best or r < low then best, low = level, r end end
	end
	if not best then return false end
	local more = off and E.TELLS or E.HINT
	if ux and not off then
		local k, dot = nil, 0
		for j = 1, 8 do local d = (DX[j] * ux + DY[j] * uy) / (j <= 4 and 1 or 1.4142) if d > dot then k, dot = j, d end end
		local j = numberOf(F, S.cx + DX[k], S.cy + DY[k])
		if j and not into(F, best == 0 and i or F.xid[i * 8 + best], j) then more = E.TELLS end
	end
	if low < rank(was) + E.LIKELY then more = E.MISS end
	S.odds[was] = S.odds[was] + more
	settle(F, i, S)
	if S.level == was then return false end
	if S.fork then
		S.wrong = S.wrong or {}
		S.wrong[S.fork], S.fork = S.took, nil
	end
	return true
end

-- You stand right at the place and nothing comes of it: is another floor of this square, one with a way on, about as likely
-- as the one you are thought to be on? Then it is that one. -> true when it is
function E.other(F, S)
	local i = S.cx and numberOf(F, S.cx, S.cy)
	if not (i and S.odds and S.odds[S.level]) then return false end
	real(F, S)
	local function rank(level) return S.odds[level] + against(F, level == 0 and i or F.xid[i * 8 + level], level, S) end
	local was, some = S.level, false
	local mine = rank(was)
	for level = 0, 7 do
		if level ~= was and S.odds[level] then
			local n = level == 0 and i or F.xid[i * 8 + level]
			if F.D[n] ~= huge and rank(level) < mine + E.LIKELY then some = true end
		end
	end
	if not some then return false end
	S.odds[was] = S.odds[was] + E.MOST
	settle(F, i, S)
	return S.level ~= was
end
-- What to remember of it as you log out: { continent, square, level } when no other floor there is as likely, else nil.
function E.keep(c, S)
	if not (S.cx and S.odds and S.odds[S.level]) then return nil end
	local more = false
	for level = 0, 7 do
		if level ~= S.level and S.odds[level] then
			if S.odds[level] < S.odds[S.level] + E.LIKELY then return nil end
			more = true
		end
	end
	return more and { c, S.cx, S.cy, S.level } or nil
end
-- The floor you are thought to be on is yours, whatever spoke against it.
function E.settled(S)
	if not (S.odds and S.odds[S.level]) then return end
	for level = 0, 7 do if S.odds[level] then S.odds[level] = level == S.level and 0 or E.MOST end end
end

-- Straight from (x, y) on square a to (tx, ty): -> true and what it costs when nothing is in the way (and the square
-- it ends on), or false.
local CLIP2 = 1                        -- yards, squared: so much of a square beside the line doesn't count
local function clear(F, a, x, y, tx, ty, loose)      -- (loose: a corner in between doesn't count)
	local L, K = F.L, F.K
	local dx, dy = tx - x, ty - y
	local len = math.sqrt(dx * dx + dy * dy)
	if len < 0.5 then return true, 0, a end
	local n = math.ceil(len / 2)
	local cs, gx, gy = L.cs, F.gx - 1, F.gy - 1
	local fx, fy = (x - L.x0) / cs - gx, (y - L.y0) / cs - gy
	local sx, sy = dx / n / cs, dy / n / cs
	local per = len / n / cs
	local cost, u, ui = 0, a, a > CELLS and F.xc[a - CELLS] or a
	local ox, oy, skip = floor(fx), floor(fy), false
	for _ = 1, n do
		fx, fy = fx + sx, fy + sy
		local nx, ny = floor(fx), floor(fy)
		local i = nx * W + ny + 1
		if i ~= ui then
			-- over a corner: when the line runs through more than a hair of the square beside it, that one must let you through too
			if nx ~= ox and ny ~= oy and not loose then
				local tx1 = ((nx > ox and nx or ox) - fx + sx) / sx
				local ty1 = ((ny > oy and ny or oy) - fy + sy) / sy
				if (tx1 - ty1) * (tx1 - ty1) * per * per * cs * cs > CLIP2 then
					local s = tx1 < ty1 and nx * W + oy + 1 or ox * W + ny + 1
					u = into(F, u, s)
					if not u then return false end
				end
			end
			local v = u <= CELLS and K[i] ~= 0 and step(F, u, i) and i or into(F, u, i)
			-- (over a corner onto one of several floors: by either side it must be the same one)
			if v and nx ~= ox and ny ~= oy and not loose and F.xid[i * 8 + 1] then
				local s, e = into(F, u, nx * W + oy + 1), into(F, u, ox * W + ny + 1)
				if s and into(F, s, i) ~= v or e and into(F, e, i) ~= v then return false end
			end
			if v then u, ui, ox, oy = v, i, nx, ny
			elseif not loose or skip then return false end
			skip = not v
		else
			skip = false
		end
		cost = cost + (STRAIGHT[K[u]] or 12) * per
	end
	return not skip, cost, u
end
E.clear = clear

E.SEE = 34             -- squares of the way looked along for the spot to lead to
E.LEAST = 14           -- yards: a spot this near is led to as soon as nothing stands before it, however the way winds there
-- How far (x, y) lies outside square a, in yards.
function E.outside(F, a, x, y)
	local mx, my = spotOf(F, a)
	local h = F.L.cs / 2
	return math.max(math.abs(x - mx) - h, math.abs(y - my) - h, 0)
end
-- The spot to lead to from (x, y) on square a: the farthest on the way that you can run to in a straight line
-- without it costing more than the way itself. -> square, world x, y, whether the way ends there, whether it is only the
-- middle of your own square
function E.ahead(F, a, x, y, most)
	local D, N = F.D, F.N
	if D[a] == huge then return nil end
	local best, bx, by, ends, mid = nil, nil, nil, false, false
	local u, n, miss = a, 0, 0
	while n < (most or E.SEE) do
		local v = N[u]
		if v == 0 then ends = true break end
		u = v
		n = n + 1
		local sx, sy = spotOf(F, u)
		local d = math.sqrt((sx - x) ^ 2 + (sy - y) ^ 2)
		if n == 1 then
			best, bx, by = u, sx, sy
			-- aslant past a wall's end you have to come from the middle of your square: along its edge you would
			-- run into the wall, or slip into the next square and be sent back, to and fro
			if not clear(F, a, x, y, sx, sy) then
				local mx, my = spotOf(F, a)
				if (mx - x) ^ 2 + (my - y) ^ 2 > 6 then bx, by, mid = mx, my, true end
				miss = 1
			end
		else
			local ok, cost, last = clear(F, a, x, y, sx, sy)
			-- (a step or two on is near enough whatever it costs; not the far side of a stair that turns back)
			if ok and last == u and (cost <= (D[a] - D[u]) * 1.06 + 10 or d <= E.LEAST and n * 7.5 <= d * 1.4 + 6) then
				best, bx, by, miss, mid = u, sx, sy, 0, false
			else
				miss = miss + 1
				if miss >= 6 then break end
			end
		end
	end
	if not best then return a, nil, nil, true end
	return best, bx, by, N[best] == 0, mid
end

-- Where the way gets away from here for good: the first spot after which its next 60 squares never come back within
-- `far` yards (the end of a winding stair), or the end of it. -> square, world x, y
function E.past(F, a, x, y, far)
	local N = F.N
	local out, away = nil, false
	for _ = 1, 60 do
		local v = N[a]
		if v == 0 then break end
		a = v
		local sx, sy = spotOf(F, a)
		if (sx - x) ^ 2 + (sy - y) ^ 2 < far * far then away = false
		elseif not away then out, away = a, true end
	end
	if not away then out = a end
	return out, spotOf(F, out)
end

-- The yards from square a along the way to the place.
function E.yards(F, a)
	local N, xc = F.N, F.xc
	local s, n = 0, 0
	while true do
		local v = N[a]
		if v == 0 or n > 400 then break end
		local p, q = a > CELLS and xc[a - CELLS] or a, v > CELLS and xc[v - CELLS] or v
		local d = q - p
		if d == 1 or d == -1 or d == W or d == -W then s = s + 7.7 else s = s + 10.9 end
		a = v
		n = n + 1
	end
	local d = F.Q and F.N[a] == 0 and F.Q.by[a]
	if d then return s + NR.inside.yards(F, d) end                            -- (on through that door)
	if a == F.goal or F.ns > 0 and F.D[a] <= 60 then return s end
	local w = F.seed[a]
	if w then return s + web.Y[w], onward(F.L, w) and a or nil end
	return s + (F.past[a] or 0)
end
-- The other end of the lift (or portal) at square a: world x, y, its square and level, and its number in F when there is a
-- way on from it.
function E.across(F, a)
	return E.carry(F, F.seed[a])
end
function E.carry(F, w)
	local L = F.L
	local o = w and web.T[w]
	if not o or o < 0 or onward(L, w) ~= true then return nil end
	local cx, cy, level = point(L, owner(L, o))
	local h = numberOf(F, cx, cy)
	if h and level > 0 then h = F.xid[h * 8 + level] end
	if h and (F.K[h] == 0 or F.D[h] == huge) then h = nil end
	return L.x0 + (cx + 0.5) * L.cs, L.y0 + (cy + 0.5) * L.cs, cx, cy, level, h
end
E.web = web
E.W, E.CELLS = W, CELLS
E.now = function() return land end
