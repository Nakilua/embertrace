-- The insides.
--
--
-- The ground's squares are eight yards wide; a door, a stair, a gallery over a hall are smaller. So every building, cave,
-- tower and bridge people can walk into has a small map of its own: its floors as flat pieces that touch, where it stands,
-- its doors, and which square of the ground lies before each door. Made from the game's own files by questdb/tools/inside,
-- packed in two folders of their own (Inside_0.lua and Inside_2991.lua in NakisEmber_InsideEast, Inside_1.lua in -West).
--
-- Three things are done with them:
-- 1. Where you are. The game tells where you stand, but never how high. So you are followed from piece to piece: in by a
--    door, up a stair, out by another door. What can't be (through a wall, no roof where there is one) tells a wrong guess.
-- 2. The way. From the place outward over the pieces to every door, and from there the ground's own way goes on (Ground.lua).
--    And the other way about: from the doors of the house you are in, each with what is left from there to the place.
-- 3. The arrow. That way pulled taut like a string: round this corner, up that stair, out by the right door.
--
-- How it is packed (numbers of two bytes come as all their high bytes, then all their low ones):
--   kinds   18 bytes a kind of building: where its shape begins in `shapes` (3) and how long it is (3), its box in quarter
--           yards of its own space (6 x 2, signed)
--   places  20 bytes a building: kind (2), where it stands (3, 3, eighths of a yard; height 2, sixteenths), how it is turned
--           (3 x 2), its size (2, 1024ths), the number of its first door (2); one more at the end holds the number of doors
--   doors   10 bytes: level outside * 8192 + piece (level 7: no ground known there), the middle of the sill from where the
--           building stands (2 x 2, eighths of a yard), the way out (256ths of a turn), half its width (eighths; 64 more: no door
--           but an edge over deep water, where one jumps in and never gets up), and the spot outside from there, in the ground's
--           square before it (2 x 1, eighths)
--   joints  12 bytes, where two buildings touch: building, piece, the other one, its piece, and where (2 x 2)
--   tiles   which buildings stand in each 267 yards of land
--   points  6 bytes: a way point of the ground's web, the building and piece it stands in
--   hops    16 bytes: a magic door inside (building, piece, where; and the same where you come out)
--   lifts   4 bytes: a lift of the ground's web, from this way point (in a building) to that one
--   stale   4 bytes: one of the web's that is not used any more, because its stops are known exactly:
--   cars    every lift: the middle of its platform (2 x 3, eighths of a yard), half its breadth (eighths), how it is turned
--           (256ths of a turn), its shortest ride (tenths of a second), how many stops; and for each of them 10 bytes: height
--           (16ths of a yard, from 1,000 below), building
--           (65535: the open land) and piece (or level) you step off onto, and where (2 x 2, quarter yards from the middle)
--   spots   10 bytes: a place the guide knows (2 x 2, eighths of a square), where from there it really is (2 x 1, half yards),
--           the building (65535: on the open land) and its piece (or the level of the ground); in order of those places
--   each    12 bytes: where people upstairs and downstairs share one spot of the map: that spot, whose this row is (two bytes made
--           of the name), then as in `spots`
--   cover   which squares of the ground (and which level of them) are really a building's floor: for every piece of the ground
--           where its runs begin; then the runs: level * 8192 + square, and how many squares on
--   bits    for every building where its bits begin (3); then for every eight pieces of each three bytes, a bit a piece: open land
--           lies over or under it (so you can be there and yet be outside); somebody lives within a dozen yards on that floor;
--           nobody gets there (walled up, or buried in the land where this one stands)
--   shut    6 bytes: a building and two of its pieces that touch, with something in between where this one stands (land, a rock);
--           32768 more on the first: from there to the other one gets with a jump only
--   cuts    7 bytes: a building, a piece of it, a line over that piece (128ths of a turn; how far along that way from where the
--           building stands, quarter yards): beyond it the land has come up through the floor, and you stand on the land
--   shapes  each: pieces, sides, corners, joins (4 x 2); a byte a piece (sides * 8 + what it is: 2 open, 3 roofed, 4 water,
--           5 a street or a bridge under the sky, 6 one under a roof); the corner and the neighbour of every side; what those
--           count from; the corners (x, y, z); the joins; and, when there are many pieces, the ground under every sixteen

local NR = _G.EmbertraceInsideHost or select(2, ...)
if not NR or NR.twin or not NR.ground then return end
local I, E = {}, NR.ground
NR.inside = I

I.KEEP = 320 * 1024     -- bytes of unpacked buildings kept before the ones longest unused make room
I.NEAR, I.FRESH = 34, 8 -- yards round you in which doors are watched, and how far you go before they are looked up again
I.LEAP = 25             -- yards from one look to the next: you did not walk
I.LOST = 2.2            -- odds: when every guess has this much against it, all floors here are looked at afresh
I.MOST = 4              -- odds: a guess with so much more against it than the best is dropped
I.ROOF = 0.7            -- seconds a roof (or none) must speak against a guess before it counts
I.RATE, I.WET = 1.5, 2.6    -- what a yard costs, walked and swum (the ground's squares: 12 for eight yards)
I.WALL = 400            -- what it costs to be led where something is in the way as far as we know: only when there is no other way
I.HOP = 24              -- ...and where one only gets with a jump: up onto a rail, the top of a wall. A few steps round it are better (16 yards)
I.LEDGE, I.LONG = 0.8, 2.5      -- a stretch of so many yards (LONG) and more over what is narrower than LEDGE, with nothing beside it: the top of
                        -- a rail, a ledge. Every yard of it counts three times, as nobody runs up there who can go beside it
I.MARGIN = 15           -- cost units a way round by the outside must save (some ten yards)
I.SIGHT = 45            -- yards of the way ahead the string is pulled over
I.LEAST = 4             -- yards: the arrow points at least this far along it
I.HERE = 6              -- yards: this near, with nothing in between, the place itself is pointed at
I.WORK = 50             -- yards: this far from the middle of it an area of work goes on being one, once you have been there (Arrow.lua, A.AREA)
I.EVERY = 0.3           -- seconds between two looks along the way while you stay on one piece
I.KEEPS = 4.5           -- cost units another side of your piece must be better by before the arrow changes to it

local floor, ceil, sqrt, abs, max, min, huge = math.floor, math.ceil, math.sqrt, math.abs, math.max, math.min, math.huge
local cos, sin, pi = math.cos, math.sin, math.pi
local byte, sub = string.byte, string.sub

local X0, TILE = -51200 / 3, 800 / 3
local TURN = 2 * pi / 65536
local BLOCK, MANY = 16, 48
local OUT = -1                          -- "outside", in place of a building's number
local ROOM = string.rep("\0", 7000)
local JOIN, DOOR, POINT = -1000, -100000, -200000    -- how the way goes on from a piece: see "the way over both"
local GATE = 10                         -- bytes a door
local STEP = 9                          -- numbers a join: building, piece, x, y, z where you step on it, its cost, x, y, z where you come out

local D                                 -- the continent in hand: NakisRoadInside[c], unpacked
local sheets, houses, held, uses = {}, {}, 0, 0

local function now() return GetTime and GetTime() or 0 end
local function two(s, o) local a, b = byte(s, o + 1, o + 2) return a * 256 + b end
local function sig(v) return v >= 32768 and v - 65536 or v end
local function dist(ax, ay, bx, by) return sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) end
local function inflate(raw)
	return C_EncodingUtil.DecompressString(raw, Enum and Enum.CompressionMethod and Enum.CompressionMethod.Zlib)
end

-- --- the data ----------------------------------------------------------------------------------------------------------

local PARTS = { "kinds", "places", "doors", "joints", "tiles", "points", "hops", "lifts", "stale", "cars", "spots", "each", "cover", "bits", "shut", "cuts", "shapes" }
-- The insides of continent c, unpacked a piece at a time while the ground's work is done. nil: there are none.
function I.load(c)
	if D and D.c == c then return D end
	local src = NakisRoadInside and NakisRoadInside[c]
	if not src or src.v ~= 7 or src.bad then I.clear() D = nil return nil end
	if not src.ready then
		src.did = src.did or {}
		for _, k in ipairs(PARTS) do
			if not src.did[k] then
				local ok, got = pcall(C_EncodingUtil.DecodeBase64, src[k])
				if ok and got and k ~= "shapes" then E.rest() ok, got = pcall(inflate, got) end
				if not (ok and got) then
					src.bad = true
					I.clear() D = nil
					if NR.caught then NR.caught("the insides of continent " .. c .. " would not unpack (" .. k .. "): " .. tostring(got)) end
					return nil
				end
				src[k], src.did[k] = got, true
				E.rest()
			end
		end
		src.c, src.n, src.ready, src.did = c, #src.places / 20 - 1, true, nil
	end
	I.clear()
	D = src
	I.rides()
	return D
end
function I.has() return D end

-- One kind of building, unpacked: { s = its shape, how many pieces, sides, corners and joins, where each list begins in s,
-- first[p + 1] = the first side of piece p, its box }
local function sheet(k)
	local K = sheets[k]
	if K then return K end
	if held > I.KEEP then I.trim() end
	local o = k * 18
	local a, b, c, d, e, f = byte(D.kinds, o + 1, o + 6)
	local at = a * 65536 + b * 256 + c
	local s = inflate(sub(D.shapes, at + 1, at + d * 65536 + e * 256 + f))
	local np, ns, nc, nl = two(s, 0), two(s, 2), two(s, 4), two(s, 6)
	K = { k = k, s = s, np = np, ns = ns, nc = nc, nl = nl }
	K.lx, K.ly, K.lz = sig(two(D.kinds, o + 6)), sig(two(D.kinds, o + 8)), sig(two(D.kinds, o + 10))
	K.hx, K.hy, K.hz = sig(two(D.kinds, o + 12)), sig(two(D.kinds, o + 14)), sig(two(D.kinds, o + 16))
	K.oP = 8
	K.oC = 8 + np
	K.oN = K.oC + 2 * ns
	K.oB = K.oN + 2 * ns
	K.oX = K.oB + 2 * np
	K.oY = K.oX + 2 * nc
	K.oZ = K.oY + 2 * nc
	K.oJ = K.oZ + 2 * nc
	K.oG = K.oJ + 10 * nl
	local first, n = { byte(ROOM, 1, min(np + 1, #ROOM)) }, 0
	for p = 1, np do first[p] = n n = n + floor(byte(s, 8 + p) / 8) end
	first[np + 1] = n
	K.first, K.size = first, #s + np * 16
	sheets[k] = K
	held = held + K.size
	return K
end

-- Building i, opened: { i, K, x, y, z = where it stands, 1..12 = from its own quarter yards to the world, d0, d1 = its doors
-- (from d0 up to before d1), links[p] = the joins of piece p (STEP numbers each), into[p] = the one-way ones that end there,
-- by = the buildings it touches }
local function house(i)
	local B = houses[i]
	uses = uses + 1
	if B then B.K.used = uses return B end
	local p, o = D.places, i * 20
	local x1, x2, x3, y1, y2, y3 = byte(p, o + 3, o + 8)
	local K = sheet(two(p, o))
	local x, y = (x1 * 65536 + x2 * 256 + x3) / 8 + X0, (y1 * 65536 + y2 * 256 + y3) / 8 + X0
	local z = two(p, o + 8) / 16 - 1000
	local b, a, c = two(p, o + 10) * TURN, two(p, o + 12) * TURN, two(p, o + 14) * TURN
	local q = two(p, o + 16) / 4096
	local ca, sa, cb, sb, cc, sc = cos(a), sin(a), cos(b), sin(b), cos(c), sin(c)
	local u1, u2, u3 = -q * ca * cb, -q * (ca * sb * sc - sa * cc), -q * (ca * sb * cc + sa * sc)
	local v1, v2, v3 = -q * sa * cb, -q * (sa * sb * sc + ca * cc), -q * (sa * sb * cc - ca * sc)
	local w1, w2, w3 = -q * sb, q * cb * sc, q * cb * cc
	B = { x + u1 * K.lx + u2 * K.ly + u3 * K.lz, y + v1 * K.lx + v2 * K.ly + v3 * K.lz, z + w1 * K.lx + w2 * K.ly + w3 * K.lz,
		u1, u2, u3, v1, v2, v3, w1, w2, w3,
		i = i, K = K, x = x, y = y, z = z, q = q, d0 = two(p, o + 18), d1 = two(p, o + 38),
		flip = cb * cc < 0 }                                  -- (a wreck that lies upside down: its pieces are turned the other way round)
	houses[i], K.used = B, uses
	I.knit(B)
	return B
end

local function hand() return { X = {}, Y = {}, Z = {}, N = {}, n = 0, what = 0, p = -1 } end
local H, H2, H3 = hand(), hand(), hand()

-- Piece p of building B taken into hand h: its corners in the world, its neighbours (-1: none), what it is
local function fetch(h, B, p)
	if h.B == B and h.p == p then return h end
	local K = B.K
	local s, a, ns, nc = K.s, K.first[p + 1], K.ns, K.nc
	local n = K.first[p + 2] - a
	local X, Y, Z, N = h.X, h.Y, h.Z, h.N
	h.B, h.p, h.n = B, p, n
	h.what, h.size = byte(s, 9 + p) % 8, nil
	h.cut = B.cut and B.cut[p] or nil
	local base = byte(s, K.oB + p + 1) * 256 + byte(s, K.oB + K.np + p + 1)
	local oc, on, ox, oy, oz = K.oC + a, K.oN + a, K.oX + 1, K.oY + 1, K.oZ + 1
	local m1, m2, m3, m4, m5, m6, m7, m8, m9 = B[1], B[2], B[3], B[4], B[5], B[6], B[7], B[8], B[9]
	local m10, m11, m12 = B[10], B[11], B[12]
	for k = 1, n do
		local v = byte(s, oc + k) * 256 + byte(s, oc + ns + k)
		if v >= 32768 then v = v - 65536 end
		v = v + base
		local u1 = byte(s, ox + v) * 256 + byte(s, ox + nc + v)
		local u2 = byte(s, oy + v) * 256 + byte(s, oy + nc + v)
		local u3 = byte(s, oz + v) * 256 + byte(s, oz + nc + v)
		X[k] = m1 + m4 * u1 + m5 * u2 + m6 * u3
		Y[k] = m2 + m7 * u1 + m8 * u2 + m9 * u3
		Z[k] = m3 + m10 * u1 + m11 * u2 + m12 * u3
		v = byte(s, on + k) * 256 + byte(s, on + ns + k)
		N[k] = v == 0 and -1 or p + (v >= 32768 and v - 65536 or v)
	end
	if B.flip then
		for k = 1, floor(n / 2) do
			local l = n + 1 - k
			X[k], X[l], Y[k], Y[l], Z[k], Z[l] = X[l], X[k], Y[l], Y[k], Z[l], Z[k]
		end
		for k = 1, floor((n - 1) / 2) do N[k], N[n - k] = N[n - k], N[k] end      -- (side k lies between corner k and the next)
	end
	return h
end
-- One corner of piece p (k from 0), in the world
local function corner(B, p, k)
	local K = B.K
	local s, nc = K.s, K.nc
	if B.flip then k = K.first[p + 2] - K.first[p + 1] - 1 - k end
	local o = K.oC + K.first[p + 1] + k + 1
	local v = byte(s, o) * 256 + byte(s, o + K.ns)
	if v >= 32768 then v = v - 65536 end
	v = v + byte(s, K.oB + p + 1) * 256 + byte(s, K.oB + K.np + p + 1) + 1
	local u1 = byte(s, K.oX + v) * 256 + byte(s, K.oX + nc + v)
	local u2 = byte(s, K.oY + v) * 256 + byte(s, K.oY + nc + v)
	local u3 = byte(s, K.oZ + v) * 256 + byte(s, K.oZ + nc + v)
	return B[1] + B[4] * u1 + B[5] * u2 + B[6] * u3, B[2] + B[7] * u1 + B[8] * u2 + B[9] * u3, B[3] + B[10] * u1 + B[11] * u2 + B[12] * u3
end
-- Side k (from 0) of piece p: both its ends
local function side(B, p, k)
	local n = B.K.first[p + 2] - B.K.first[p + 1]
	local x1, y1, z1 = corner(B, p, k)
	return x1, y1, z1, corner(B, p, k + 1 < n and k + 1 or 0)
end

-- How far (x, y) lies outside the piece in hand, in yards (0: on it); and true where it lies within, but under the land
local function off(h, x, y)
	local X, Y, n = h.X, h.Y, h.n
	local best, inn = huge, true
	local ax, ay = X[n], Y[n]
	for k = 1, n do
		local bx, by = X[k], Y[k]
		local ux, uy, vx, vy = bx - ax, by - ay, x - ax, y - ay
		if ux * vy - uy * vx < 0 then
			inn = false
			local l = ux * ux + uy * uy
			local t = l > 0 and (vx * ux + vy * uy) / l or 0
			t = t < 0 and 0 or t > 1 and 1 or t
			local dx, dy = vx - t * ux, vy - t * uy
			local d = dx * dx + dy * dy
			if d < best then best = d end
		end
		ax, ay = bx, by
	end
	local d, c = inn and 0 or sqrt(best), h.cut
	if c then
		local e = c[1] * x + c[2] * y - c[3]
		if e > d then return e, inn end
	end
	return d
end
-- How high the piece in hand is at (x, y)
local function height(h, x, y)
	local X, Y, Z = h.X, h.Y, h.Z
	local ox, oy, oz = X[1], Y[1], Z[1]
	local best, z = -huge, oz
	for k = 2, h.n - 1 do
		local ax, ay, bx, by = X[k] - ox, Y[k] - oy, X[k + 1] - ox, Y[k + 1] - oy
		local det = ax * by - ay * bx
		if det > 1e-6 then
			local u = ((x - ox) * by - (y - oy) * bx) / det
			local v = (ax * (y - oy) - ay * (x - ox)) / det
			local m = min(u, v, 1 - u - v)
			if m > best then best, z = m, oz + u * (Z[k] - oz) + v * (Z[k + 1] - oz) end
		end
	end
	return z
end
-- The spot of the piece in hand that is nearest to (x, y)
local function nearest(h, x, y)
	local c = h.cut
	if c then
		local e = c[1] * x + c[2] * y - c[3]
		if e > 0 then x, y = x - e * c[1], y - e * c[2] end
	end
	if off(h, x, y) < 1e-6 then return x, y, height(h, x, y) end
	local X, Y, Z, n = h.X, h.Y, h.Z, h.n
	local best, bx, by, bz = huge, x, y, Z[1]
	for k = 1, n do
		local l = k < n and k + 1 or 1
		local ux, uy = X[l] - X[k], Y[l] - Y[k]
		local q = ux * ux + uy * uy
		local t = q > 0 and ((x - X[k]) * ux + (y - Y[k]) * uy) / q or 0
		t = t < 0 and 0 or t > 1 and 1 or t
		local px, py = X[k] + t * ux, Y[k] + t * uy
		local d = (px - x) ^ 2 + (py - y) ^ 2
		if d < best then best, bx, by, bz = d, px, py, Z[k] + t * (Z[l] - Z[k]) end
	end
	return bx, by, bz
end

-- Door d of building B: x, y, z of its sill, the way out (x, y), half its width, its piece, the level of the ground outside
-- (nil: none known), and x, y of the spot outside that lies in the ground's square
local function door(B, d)
	local a, b, c1, c2, e1, e2, dir, w, f, g = byte(D.doors, d * GATE + 1, d * GATE + GATE)
	local v = a * 256 + b
	local level = floor(v / 8192)
	local p = v - level * 8192
	local x, y = B.x + sig(c1 * 256 + c2) / 8, B.y + sig(e1 * 256 + e2) / 8
	dir = dir / 128 * pi
	return x, y, height(fetch(H3, B, p), x, y), cos(dir), sin(dir), w % 64 / 8, p, level < 7 and level or nil,
		x + (f > 127 and f - 256 or f) / 8, y + (g > 127 and g - 256 or g) / 8
end
-- The piece door d belongs to, and the yards from its sill to the spot outside
local function sillOf(d)
	local a, b, _, _, _, _, _, _, f, g = byte(D.doors, d * GATE + 1, d * GATE + GATE)
	f, g = f > 127 and f - 256 or f, g > 127 and g - 256 or g
	return a % 32 * 256 + b, sqrt(f * f + g * g) / 8
end
-- Is door d an edge to jump into the water from? Then nobody comes in by it.
function I.plunge(d) return floor(byte(D.doors, d * GATE + 8) / 64) % 2 == 1 end
-- The spot outside door d of a building that stands at (bx, by), and the level of the ground there (7: none known)
local function outOf(d, bx, by)
	local a, _, c1, c2, e1, e2, _, _, f, g = byte(D.doors, d * GATE + 1, d * GATE + GATE)
	return bx + (sig(c1 * 256 + c2) + (f > 127 and f - 256 or f)) / 8, by + (sig(e1 * 256 + e2) + (g > 127 and g - 256 or g)) / 8, floor(a / 32)
end
-- Is there open land over or under piece p of building i? (folk: does somebody live near there, on that floor?)
local FOLK, GONE = 1, 2
local function bit(i, p, which)
	local s, o = D.bits, i * 3
	local a, b, c = byte(s, o + 1, o + 3)
	local k = p % 8
	return floor(byte(s, D.n * 3 + a * 65536 + b * 256 + c + (p - k) / 8 * 3 + (which or 0) + 1) / 2 ^ k) % 2 == 1
end
I.door, I.house, I.fetch, I.off, I.height, I.hand, I.side = door, house, fetch, off, height, hand, side

-- The ground's web: its way points that stand in a building, and its lifts with an end in one. And every lift as the game has it.
--   points[i] = { way point, piece, ... }, ups[w] = a lift goes from here to the open land,
--   stale[w * 65536 + v] = the web's lift from way point w to v leads to the wrong spot (2: to land one never comes to from there),
--   rides[i] = { piece, other building, its piece, x, y here, x, y there, ... },
--   cars = { x, y, half its breadth, how it is turned (cosine, sine), then its stops: { height, building (OUT: the open land),
--   piece (or level), x, y where you step off }, ride = seconds its shortest ride takes } each
local rides, points, ups, stale, cars = {}, {}, {}, {}, {}
function I.rides()
	rides, points, ups, stale, cars = {}, {}, {}, {}, {}
	local s = D.points
	for o = 0, #s - 6, 6 do
		local w, i, p = two(s, o), two(s, o + 2), two(s, o + 4)
		local t = points[i] or {}
		points[i] = t
		t[#t + 1], t[#t + 2] = w, p
	end
	s = D.lifts
	for o = 0, #s - 4, 4 do ups[two(s, o)] = true end
	s = D.stale
	for o = 0, #s - 4, 4 do
		local w, lost = two(s, o), false
		if w >= 32768 then w, lost = w - 32768, true end
		stale[w * 65536 + two(s, o + 2)] = lost and 2 or 1
	end
	s = D.cars
	local o = 0
	while o < #s do
		local x1, x2, x3, y1, y2, y3, half, turn, ride, n = byte(s, o + 1, o + 10)
		turn = turn / 128 * pi
		local C = { (x1 * 65536 + x2 * 256 + x3) / 8 + X0, (y1 * 65536 + y2 * 256 + y3) / 8 + X0, half / 8, cos(turn), sin(turn), ride = ride / 10 }
		o = o + 10
		for k = 1, n do
			local i = two(s, o + 2)
			C[5 + k] = { two(s, o) / 16 - 1000, i == 65535 and OUT or i, two(s, o + 4), C[1] + sig(two(s, o + 6)) / 4, C[2] + sig(two(s, o + 8)) / 4 }
			o = o + 10
		end
		cars[#cars + 1] = C
		for k = 6, #C do
			local a = C[k]
			local t = a[2] ~= OUT and (rides[a[2]] or {})
			if t then
				rides[a[2]] = t
				for l = 6, #C do
					local b, m = C[l], #t
					if l ~= k and b[2] ~= OUT then t[m + 1], t[m + 2], t[m + 3], t[m + 4], t[m + 5], t[m + 6], t[m + 7] = a[3], b[2], b[3], a[4], a[5], b[4], b[5] end
				end
			end
		end
	end
end
function I.stale(w, v) return stale[w * 65536 + v] or false end
-- Is (x, y) on the platform of lift C, or within m yards of it? And the lift that is so near to there.
local function aboard(C, x, y, m)
	local u, v = x - C[1], y - C[2]
	return max(abs(u * C[4] + v * C[5]), abs(v * C[4] - u * C[5])) <= C[3] + m
end
local function carBy(x, y, m)
	for j = 1, #cars do
		local C = cars[j]
		if abs(C[1] - x) < 20 and abs(C[2] - y) < 20 and aboard(C, x, y, m) then return C end
	end
end

local function link(t, p, i2, p2, x, y, z, cost, x2, y2, z2)
	local l = t[p]
	if not l then t[p] = { i2, p2, x, y, z, cost, x2, y2, z2 } return end      -- (most have one only: made at its full size it takes half the room)
	local n = #l
	l[n + 1], l[n + 2], l[n + 3], l[n + 4], l[n + 5], l[n + 6], l[n + 7], l[n + 8], l[n + 9] = i2, p2, x, y, z, cost, x2, y2, z2
end
-- The first row of a list (n bytes each, in order of their buildings) that is of building i or a later one, from 0
local function row(t, n, i)
	local lo, hi = 0, #t / n
	while lo < hi do
		local m = floor((lo + hi) / 2)
		if two(t, m * n) < i then lo = m + 1 else hi = m end
	end
	return lo * n
end
-- What is known of building B where it stands: where the land comes up through its floors, what is walled up; and its joins,
-- piece by piece: what its shape says, where it touches another building, magic doors, lifts.
function I.knit(B)
	local K, links, into, by = B.K, {}, {}, {}
	local s, i = K.s, B.i
	B.links, B.into, B.by = links, into, by
	local t = D.cuts
	local o = row(t, 7, i)
	while o < #t and two(t, o) == i do
		local a = byte(t, o + 5) / 64 * pi
		local u, v = cos(a), sin(a)
		B.cut = B.cut or {}
		B.cut[two(t, o + 2)] = { u, v, u * B.x + v * B.y + sig(two(t, o + 5)) / 4 }
		o = o + 7
	end
	t = D.shut
	o = row(t, 6, i)
	while o < #t and two(t, o) == i do
		local a, b = two(t, o + 2), two(t, o + 4)
		B.shut = B.shut or {}
		if a >= 32768 then B.shut[(a - 32768) * 8192 + b] = I.HOP         -- (only with a jump, and only that way)
		else B.shut[a * 8192 + b], B.shut[b * 8192 + a] = I.WALL, I.WALL end
		o = o + 6
	end
	for j = 0, K.nl - 1 do
		local o = K.oJ + j * 10
		local a, b, u1, u2, u3 = two(s, o), two(s, o + 2), two(s, o + 4), two(s, o + 6), two(s, o + 8)
		local x = B[1] + B[4] * u1 + B[5] * u2 + B[6] * u3
		local y = B[2] + B[7] * u1 + B[8] * u2 + B[9] * u3
		local z = B[3] + B[10] * u1 + B[11] * u2 + B[12] * u3
		link(links, a, i, b, x, y, z, 0, x, y, z)
		link(links, b, i, a, x, y, z, 0, x, y, z)
	end
	t = D.joints
	o = row(t, 12, i)
	while o < #t and two(t, o) == i do
		local p, i2 = two(t, o + 2), two(t, o + 4)
		local x, y = B.x + sig(two(t, o + 8)) / 4, B.y + sig(two(t, o + 10)) / 4
		local z = height(fetch(H3, B, p), x, y)
		link(links, p, i2, two(t, o + 6), x, y, z, 0, x, y, z)
		by[i2] = true
		o = o + 12
	end
	t = D.hops
	for o = 0, #t - 16, 16 do
		local i1, p1, i2, p2 = two(t, o), two(t, o + 2), two(t, o + 8), two(t, o + 10)
		if i1 == i or i2 == i then
			local x1, y1 = I.spot(i1, two(t, o + 4), two(t, o + 6))
			local x2, y2 = I.spot(i2, two(t, o + 12), two(t, o + 14))
			-- (how high the far end lies is asked when it is needed: opening the other building from here would open them all)
			if i1 == i then link(links, p1, i2, p2, x1, y1, height(fetch(H3, B, p1), x1, y1), 30, x2, y2, false) by[i2] = true end
			if i2 == i then link(into, p2, i1, p1, x1, y1, false, 30, x2, y2, height(fetch(H3, B, p2), x2, y2)) by[i1] = true end
		end
	end
	t = rides[i]
	for n = 1, t and #t or 0, 7 do
		local p, i2 = t[n], t[n + 1]
		local x1, y1, x2, y2 = t[n + 3], t[n + 4], t[n + 5], t[n + 6]
		link(links, p, i2, t[n + 2], x1, y1, height(fetch(H3, B, p), x1, y1), 260, x2, y2, false)
		by[i2] = true
	end
end
-- Where building i stands, and a spot so many quarter yards from there
function I.spot(i, dx, dy)
	local x1, x2, x3, y1, y2, y3 = byte(D.places, i * 20 + 3, i * 20 + 8)
	return (x1 * 65536 + x2 * 256 + x3) / 8 + X0 + sig(dx or 0) / 4, (y1 * 65536 + y2 * 256 + y3) / 8 + X0 + sig(dy or 0) / 4
end

-- --- what stands round you -----------------------------------------------------------------------------------------------

local near = { n = 0 }                  -- the buildings of the tile you are in: [n] = number; x, y, r = the middle and half the breadth of each
local nx, ny, nr = {}, {}, {}
local function around(x, y)
	local a, b = floor((x - X0) / TILE) - D.tx, floor((y - X0) / TILE) - D.ty
	if near.D == D and near.a == a and near.b == b then return end
	near.D, near.a, near.b, near.n = D, a, b, 0
	if a < 0 or b < 0 or a >= D.nx or b >= D.ny then return end
	local t, cells = D.tiles, D.nx * D.ny + 1
	local k = a * D.ny + b
	local from, to = byte(t, k + 1) * 256 + byte(t, cells + k + 1), byte(t, k + 2) * 256 + byte(t, cells + k + 2)
	local o, all = cells * 2, #t / 2 - cells
	local n = 0
	for j = from + 1, to do
		local i = byte(t, o + j) * 256 + byte(t, o + all + j)
		local p, q = D.places, i * 20
		local kd = two(p, q) * 18
		local lx, ly, lz = sig(two(D.kinds, kd + 6)), sig(two(D.kinds, kd + 8)), sig(two(D.kinds, kd + 10))
		local hx, hy, hz = sig(two(D.kinds, kd + 12)), sig(two(D.kinds, kd + 14)), sig(two(D.kinds, kd + 16))
		local f, g, c = two(p, q + 10) * TURN, two(p, q + 12) * TURN, two(p, q + 14) * TURN
		local s = two(p, q + 16) / 4096
		local ca, sa, cb, sb, cc, sc = cos(g), sin(g), cos(f), sin(f), cos(c), sin(c)
		local mx, my, mz = (lx + hx) / 2, (ly + hy) / 2, (lz + hz) / 2
		local x0, y0 = I.spot(i)
		n = n + 1
		near[n] = i
		nx[n] = x0 - s * (ca * cb * mx + (ca * sb * sc - sa * cc) * my + (ca * sb * cc + sa * sc) * mz)
		ny[n] = y0 - s * (sa * cb * mx + (sa * sb * sc + ca * cc) * my + (sa * sb * cc - ca * sc) * mz)
		nr[n] = s * sqrt((hx - lx) ^ 2 + (hy - ly) ^ 2 + (abs(sb) + abs(sc)) * (hz - lz) ^ 2) / 2
	end
	near.n = n
end

-- The doors within I.NEAR yards of you: x, y of the sill, the way out, half its width, building, piece, number, level, spot outside
local dn, DX, DY, DU, DV, DW, DI, DP, DN, DL, DOX, DOY = 0, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}
local dx0, dy0, dD
local function doors(x, y)
	if dD == D and (x - dx0) ^ 2 + (y - dy0) ^ 2 < I.FRESH ^ 2 then return end
	dD, dx0, dy0, dn = D, x, y, 0
	local s, r = D.doors, I.NEAR
	for j = 1, near.n do
		if (nx[j] - x) ^ 2 + (ny[j] - y) ^ 2 < (nr[j] + r) ^ 2 then
			local i = near[j]
			local bx, by = I.spot(i)
			for d = two(D.places, i * 20 + 18), two(D.places, i * 20 + 38) - 1 do
				local a, b, c1, c2, e1, e2, dir, w, f, g = byte(s, d * GATE + 1, d * GATE + GATE)
				local px = bx + sig(c1 * 256 + c2) / 8
				if abs(px - x) < r then
					local py = by + sig(e1 * 256 + e2) / 8
					if abs(py - y) < r then
						local v = a * 256 + b
						local level = floor(v / 8192)
						dir = dir / 128 * pi
						dn = dn + 1
						DX[dn], DY[dn], DU[dn], DV[dn], DW[dn], DI[dn], DP[dn], DN[dn] = px, py, cos(dir), sin(dir), w % 64 / 8, i, v - level * 8192, d
						DL[dn], DOX[dn], DOY[dn] = level, px + (f > 127 and f - 256 or f) / 8, py + (g > 127 and g - 256 or g) / 8
					end
				end
			end
		end
	end
end

-- Every floor within `reach` yards of (x, y): building, piece, height, how far off, what it is. -> how many
local cn, CI, CP, CZ, CO, CW = 0, {}, {}, {}, {}, {}
local lid = false                       -- does the land lie over a floor there?
local floors
do      -- (200 names are the most a file may have at its top: what only these need stays in here)
local function try(B, p, x, y, reach)
	fetch(H3, B, p)
	local o, under = off(H3, x, y)
	if under then lid = true end
	if o > reach then return end
	local px, py, z = x, y, nil
	if o > 0 then px, py, z = nearest(H3, x, y) end
	cn = cn + 1
	CI[cn], CP[cn], CZ[cn], CO[cn], CW[cn] = B.i, p, z or height(H3, px, py), o, H3.what
end
local function search(B, x, y, reach)
	local K = B.K
	local np = K.np
	if np <= MANY then
		for p = 0, np - 1 do try(B, p, x, y, reach) end
		return
	end
	-- the spot in the building's own space; a leaning one is taken at half its height, with room for the lean
	local q2, dx, dy, dz = B.q * B.q, x - B.x, y - B.y, B.q * (K.lz + K.hz) / 2
	local u = (B[4] * dx + B[7] * dy + B[10] * dz) / q2 - K.lx
	local v = (B[5] * dx + B[8] * dy + B[11] * dz) / q2 - K.ly
	local r = (reach + (abs(B[10]) + abs(B[11])) * (K.hz - K.lz) / 2) / B.q + 2
	local s, o = K.s, K.oG + 1
	local unit = byte(s, o)
	for b = 0, floor((np - 1) / BLOCK) do
		local x1, y1, x2, y2 = byte(s, o + b * 4 + 1, o + b * 4 + 4)
		if u + r >= x1 * unit and u - r <= x2 * unit and v + r >= y1 * unit and v - r <= y2 * unit then
			for p = b * BLOCK, min(np, b * BLOCK + BLOCK) - 1 do try(B, p, x, y, reach) end
		end
	end
end
local fx, fy, fr, fD
function floors(x, y, reach)
	if x == fx and y == fy and reach == fr and D == fD then return cn end
	fx, fy, fr, fD = x, y, reach, D
	cn, lid = 0, false
	around(x, y)
	for j = 1, near.n do
		if (nx[j] - x) ^ 2 + (ny[j] - y) ^ 2 < (nr[j] + reach) ^ 2 then search(house(near[j]), x, y, reach) end
	end
	return cn
end
end
-- (for the tests, and for whoever asks what floors there are: calls f with each)
function I.floors(x, y, reach, f) for j = 1, floors(x, y, reach or 0) do f(CI[j], CP[j], CZ[j], CO[j], CW[j]) end return cn end
function I.near(x, y) around(x, y) doors(x, y) return near.n, dn end
local function apart(a, b, w) return abs((a - b + w / 2) % w - w / 2) end      -- (heights of the ground start over at w yards)


-- --- the way over both: the land and the floors ----------------------------------------------------------------------------
-- A window of the ground (Ground.lua) works out what every square costs to the place, from the place outward. With it go the
-- buildings that stand there: every piece has a cost of its own (at the spot where the way leaves it), and how the way goes
-- on. The two meet at the doors only: a square that is really a building's floor is no square of the window any more, so no
-- way leads through a house's wall, and none is worked out twice.
--   F.Q = { D[i][p + 1] = one more than what piece p of building i costs (0: not reached), V[i][p + 1] = how it goes on:
--     p2 * 64 + k + t: over side k of piece p2, a share t along it; -g: goal number g; JOIN - j: by its join j;
--     DOOR - d: out by door d; POINT - w: at way point w of the web, and on by it,
--   outs[a] = the first door before square a (dn[k] = the next one, dd[k] = its number, di[k] = its building),
--   by[a] = the door (k) by which the way goes in from square a, near = the buildings of the window, ... }

local web = E.web
local W, CELLS, SIDE = E.W, E.CELLS, E.HALF * 2 + 1
local ROAD = 1.0                        -- a street of a city, a bridge: what a yard of it costs
local RATES = { [0] = I.RATE, I.RATE, I.RATE, I.RATE, I.WET, ROAD, ROAD, I.RATE }      -- by what a piece is
local bars, tills, nbars = {}, {}, 0    -- [(building * 8192 + from) * 8192 + to] = so much more it costs to go over there (you ran into something), and until when
I.TOLL = 150                            -- so much more: a way round of a hundred yards is better, no way at all is not. And three times that each time it happens again

local function push(Q, k, v)
	local hk, hv = Q.hk, Q.hv
	local i = Q.hn + 1
	Q.hn = i
	while i > 1 do
		local p = floor(i / 2)
		if hk[p] <= k then break end
		hk[i], hv[i] = hk[p], hv[p]
		i = p
	end
	hk[i], hv[i] = k, v
end
local function pop(Q)
	local hk, hv, hn = Q.hk, Q.hv, Q.hn
	local k, v = hk[1], hv[1]
	local lk, lv = hk[hn], hv[hn]
	hn = hn - 1
	Q.hn = hn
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

-- The lists of building i in window F's Q (made when it is first reached, from those of the last windows)
local function lists(Q, i)
	local d = Q.D[i]
	if d then return d, Q.V[i] end
	local n, pool = house(i).K.np, Q.pool
	local at = #pool
	if at > 0 then                                      -- the one that fits best: none grows, and no big one goes to a hut
		local best
		for j = 1, at do
			local size = pool[j].room
			if size >= n and (not best or size < best) then best, at = size, j end
		end
		if not best then
			for j = 1, at do if not best or pool[j].room > best then best, at = pool[j].room, j end end
		end
		d = pool[at]
		pool[at] = pool[#pool]
		pool[#pool] = nil
	else
		d = { room = 0, V = {} }
	end
	local v = d.V
	for p = 1, n do d[p], v[p] = 0, 0 end
	if n > d.room then d.room = n end
	Q.D[i], Q.V[i] = d, v
	return d, v
end
-- Piece p of building i costs c, and the way goes on from it by v: taken when that beats what was known.
local function reach(Q, i, p, c, v)
	local d, w = lists(Q, i)
	local was = d[p + 1]
	if was == 0 or c + 1 < was then
		d[p + 1], w[p + 1] = c + 1, v
		push(Q, c, i * 8192 + p)
		return true
	end
	return false
end
-- The same, kept: when the window is worked out once more it counts again.
local function seed(Q, i, p, c, v)
	local n = Q.ns + 1
	Q.ns = n
	Q.si[n], Q.sp[n], Q.sc[n], Q.sv[n] = i, p, c, v
	return reach(Q, i, p, c, v)
end

-- all that was worked out let go; the seeds count again when it is the same place (`again`)
function I.clean(Q, again)
	local pool = Q.pool
	for i, d in pairs(Q.D) do
		pool[#pool + 1] = d
		Q.D[i], Q.V[i] = nil, nil
	end
	for a in pairs(Q.by) do Q.by[a] = nil end
	Q.hn = 0
	if not again then Q.ns, Q.gn = 0, 0 return end
	for n = 1, Q.ns do
		if Q.sp[n] then reach(Q, Q.si[n], Q.sp[n], Q.sc[n], Q.sv[n]) else push(Q, Q.sc[n], -Q.si[n]) end
	end
end

-- From Ground.lua's fill, once the squares and their floors are numbered: which of them are a building's own, which
-- buildings stand here, and before which squares their doors lie.
local seen = {}
function I.frame(F)
	local L = F.L
	if not D or D.c ~= L.c then F.Q = nil return end
	local Q = F.Q
	if not Q then
		Q = { D = {}, V = {}, hk = {}, hv = {}, hn = 0, pool = {}, by = {}, outs = {}, dn = {}, dd = {}, di = {}, near = {},
			si = {}, sp = {}, sc = {}, sv = {}, gi = {}, gp = {}, gx = {}, gy = {}, gz = {}, gd = {}, pw = {}, pi = {}, pp = {} }
		F.Q = Q
	end
	I.clean(Q)
	if nbars > 0 then I.unbar() end
	Q.c, Q.shut = L.c, nil
	local K, xid, gx, gy = F.K, F.xid, F.gx, F.gy
	-- the squares that are a building's own floor
	local s, C = D.cover, L.side
	local cells = L.nx * L.ny + 1
	local o = 2 * cells
	local all = (#s - o) / 3
	for tx = max(0, floor(gx / C)), min(L.nx - 1, floor((gx + SIDE - 1) / C)) do
		for ty = max(0, floor(gy / C)), min(L.ny - 1, floor((gy + SIDE - 1) / C)) do
			local t = tx * L.ny + ty
			local from, to = byte(s, t + 1) * 256 + byte(s, cells + t + 1), byte(s, t + 2) * 256 + byte(s, cells + t + 2)
			for r = o + from + 1, o + to do
				local v = byte(s, r) * 256 + byte(s, r + all)
				local level = floor(v / 8192)
				local c = v - level * 8192
				local ox = floor(c / C)
				local x, y = tx * C + ox - gx + 1, ty * C + c - ox * C - gy + 1
				if x >= 1 and x <= SIDE then
					for yy = max(1, y), min(SIDE, y + byte(s, r + 2 * all) - 1) do
						local n = x * W + yy + 1
						if level > 0 then n = xid[n * 8 + level] end
						if n then K[n] = 0 end
					end
				end
			end
			E.rest()
		end
	end
	-- the buildings
	local x0, y0, r = L.x0 + gx * L.cs - X0, L.y0 + gy * L.cs - X0, SIDE * L.cs
	local near, nn = Q.near, 0
	local tl, tn = D.tiles, D.nx * D.ny + 1
	local rest = #tl / 2 - tn
	for a = max(0, floor(x0 / TILE) - D.tx), min(D.nx - 1, floor((x0 + r) / TILE) - D.tx) do
		for b = max(0, floor(y0 / TILE) - D.ty), min(D.ny - 1, floor((y0 + r) / TILE) - D.ty) do
			local k = a * D.ny + b
			for j = byte(tl, k + 1) * 256 + byte(tl, tn + k + 1) + 1, byte(tl, k + 2) * 256 + byte(tl, tn + k + 2) do
				local i = byte(tl, 2 * tn + j) * 256 + byte(tl, 2 * tn + rest + j)
				if not seen[i] then seen[i] = true nn = nn + 1 near[nn] = i end
			end
		end
	end
	Q.nn = nn
	for j = 1, nn do seen[near[j]] = nil end
	-- their doors, and the way points that stand in them
	local outs, dn, dd, di, n = Q.outs, Q.dn, Q.dd, Q.di, 0
	for a in pairs(outs) do outs[a] = nil end
	local pn = 0
	for j = 1, nn do
		local i = near[j]
		local bx, by = I.spot(i)
		for d = two(D.places, i * 20 + 18), two(D.places, i * 20 + 38) - 1 do
			local ox, oy, level = outOf(d, bx, by)
			if level < 7 then
				local cx, cy = E.cellOf(L, ox, oy)
				local sq = E.numberAt(F, cx, cy, level)
				if sq then
					n = n + 1
					dn[n], dd[n], di[n] = outs[sq] or 0, d, i
					outs[sq] = n
				end
			end
		end
		local t = points[i]
		for k = 1, t and #t or 0, 2 do
			local w = t[k]
			local x, y = E.point(L, w)
			if E.numberOf(F, x, y) then pn = pn + 1 Q.pw[pn], Q.pi[pn], Q.pp[pn] = w, i, t[k + 1] end
		end
		if j % 12 == 0 then E.rest() end
	end
	Q.n, Q.pn = n, pn
end
-- The square before door k of window F, or nil
local function before(F, k)
	local Q, L = F.Q, F.L
	local d = Q.dd[k]
	local ox, oy, level = outOf(d, I.spot(Q.di[k]))
	local cx, cy = E.cellOf(L, ox, oy)
	return E.numberAt(F, cx, cy, level)
end
local function doorBefore(F, i, d)              -- the same for a door of building i, by its number among all
	local L = F.L
	local ox, oy, level = outOf(d, I.spot(i))
	local _, far = sillOf(d)
	if level == 7 then return nil, far end
	local cx, cy = E.cellOf(L, ox, oy)
	return E.numberAt(F, cx, cy, level), far
end

-- The spot where the way leaves piece p of building B by v
local function leave(Q, B, p, v)
	if v >= 0 then
		local q = floor(v / 64)
		local r = v - q * 64
		local k = floor(r)
		r = r - k
		local x1, y1, z1, x2, y2, z2 = side(B, q, k)
		return x1 + r * (x2 - x1), y1 + r * (y2 - y1), z1 + r * (z2 - z1)
	elseif v > JOIN then
		return Q.gx[-v], Q.gy[-v], Q.gz[-v]
	elseif v > DOOR then
		local l, o = B.links[p], (JOIN - v) * STEP
		return l[o + 3], l[o + 4], l[o + 5]
	elseif v > POINT then
		return door(B, DOOR - v)
	end
	local L = E.now()
	local x, y = E.point(L, POINT - v)
	return L.x0 + (x + 0.5) * L.cs, L.y0 + (y + 0.5) * L.cs, nil
end
-- The doors of piece p: from which number up to which (they lie in the order of the pieces)
local function doorsOf(B, p)
	local s, lo, hi = D.doors, B.d0, B.d1
	if lo == hi then return 0, -1 end
	while lo < hi do
		local m = floor((lo + hi) / 2)
		local a, b = byte(s, m * GATE + 1, m * GATE + 2)
		if (a % 32) * 256 + b < p then lo = m + 1 else hi = m end
	end
	hi = lo
	while hi < B.d1 do
		local a, b = byte(s, hi * GATE + 1, hi * GATE + 2)
		if (a % 32) * 256 + b ~= p then break end
		hi = hi + 1
	end
	return lo, hi - 1
end
-- The join of piece p that leads to piece p2 of building i2 (nearest to x, y): its number, or nil
local function joinTo(B, p, i2, p2, x, y)
	local l, best, low = B.links[p], nil, nil
	for o = 0, l and #l - 1 or -1, STEP do
		if l[o + 1] == i2 and l[o + 2] == p2 then
			local d = (l[o + 7] - x) ^ 2 + (l[o + 8] - y) ^ 2
			if not best or d < low then best, low = o / STEP, d end
		end
	end
	return best
end

-- What `run` yards over the piece in hand count more than others: nothing, unless it is a ledge all along
function I.ledge(h, run)
	if run < I.LONG then return 0 end
	if not h.size then                                               -- (twice its size, and how much of its rim has nothing beside it)
		local X, Y, N, n = h.X, h.Y, h.N, h.n
		local ox, oy, size, bare = X[1], Y[1], 0, 0
		for k = 1, n do
			local l = k < n and k + 1 or 1
			size = size + (X[k] - ox) * (Y[l] - oy) - (Y[k] - oy) * (X[l] - ox)
			if N[k] < 0 then bare = bare + dist(X[k], Y[k], X[l], Y[l]) end
		end
		h.size, h.bare = size, bare
	end
	return h.size < 2 * I.LEDGE * run and h.bare > 1.5 * run and 2 * run or 0
end
-- One piece whose cost is settled: what it costs from every piece beside it, and before its doors.
local function settle(F, Q, i, p, k)
	local B = house(i)
	local d, v = Q.D[i], Q.V[i]
	local h = fetch(H2, B, p)
	local ex, ey = leave(Q, B, p, v[p + 1])
	local rate = RATES[h.what]
	local X, Y, N, n = h.X, h.Y, h.N, h.n
	local shut, gone = B.shut, bit(i, p, GONE)
	for s = 1, n do
		local q = N[s]
		if q >= 0 then
			local was = d[q + 1]
			if was == 0 or was > k + 1 then
				local l = s < n and s + 1 or 1
				local ax, ay = X[s], Y[s]
				local ux, uy = X[l] - ax, Y[l] - ay
				local w = ux * ux + uy * uy
				local t = 0.5
				if w > 1 then                                        -- (the spot of the side nearest to where the way goes on, half a yard from its ends)
					t = ((ex - ax) * ux + (ey - ay) * uy) / w
					local g = 0.5 / sqrt(w)
					t = t < g and g or t > 1 - g and 1 - g or t
				end
				local dx, dy = ax + t * ux - ex, ay + t * uy - ey
				local run = sqrt(dx * dx + dy * dy)
				local c = k + rate * (run + I.ledge(h, run))
				if nbars > 0 then c = c + (bars[(i * 8192 + q) * 8192 + p] or 0) end
				if shut then c = c + (shut[q * 8192 + p] or 0) end
				if gone and not bit(i, q, GONE) then c = c + I.WALL end
				if was == 0 or c + 1 < was then
					d[q + 1], v[q + 1] = c + 1, p * 64 + s - 1 + t
					push(Q, c, i * 8192 + q)
				end
			end
		end
	end
	-- the joins: whoever can come to here by one
	for pass = 1, 2 do
		local l = pass == 1 and B.links[p] or pass == 2 and B.into[p] or nil
		for o = 0, l and #l - 1 or -1, STEP do
			local i2, p2 = l[o + 1], l[o + 2]
			local B2 = house(i2)
			local j = joinTo(B2, p2, i, p, ex, ey)
			if j then
				local m = B2.links[p2]
				local e = j * STEP
				local c = k + rate * dist(ex, ey, m[e + 7], m[e + 8]) + m[e + 6]
				if nbars > 0 then c = c + (bars[(i2 * 8192 + p2) * 8192 + p] or 0) end
				if shut and i2 == i then c = c + (shut[p2 * 8192 + p] or 0) end
				if gone and not bit(i2, p2, GONE) then c = c + I.WALL end
				reach(Q, i2, p2, c, JOIN - j)
			end
		end
	end
	-- out by its doors
	local a, b = doorsOf(B, p)
	for e = a, b do
		local sq, far = doorBefore(F, i, e)
		if sq and not I.plunge(e) then
			local x, y = door(B, e)
			local run = dist(ex, ey, x, y)
			local c = k + rate * (run + I.ledge(h, run)) + I.RATE * far
			if nbars > 0 then c = c + (bars[DOOR - e] or 0) end
			if c < F.D[sq] then
				local g = Q.outs[sq] or 0
				while g > 0 and Q.dd[g] ~= e do g = Q.dn[g] end
				if g > 0 then push(Q, c, -g) end
			end
		end
	end
end
-- From the sweep: every piece and door that costs less than c + 1. -> how many squares were reached, and what work it was
function I.run(F, c, put)
	local Q, m, w = F.Q, 0, 0
	local hk = Q.hk
	while Q.hn > 0 and hk[1] < c + 1 do
		local k, v = pop(Q)
		if v >= 0 then
			local i = floor(v / 8192)
			local p = v - i * 8192
			if Q.D[i][p + 1] == k + 1 then settle(F, Q, i, p, k) w = w + 6 end
		else
			local a = before(F, -v)
			k = max(c, ceil(k))
			if a and k < F.D[a] then
				put(F, a, k)
				Q.by[a] = -v
				m = m + 1
			end
			w = w + 1
		end
		if w >= 48 then E.rest() end
	end
	return m, w
end
-- From the sweep: square a is settled at c, and there are doors before it: in.
function I.enter(F, a, c)
	local Q = F.Q
	local came = F.N[a] == 0 and Q.by[a]                  -- (the way comes out of this one)
	local k = Q.outs[a]
	while k > 0 do
		local d, i = Q.dd[k], Q.di[k]
		if k ~= came and not (Q.shut and Q.shut[d]) then
			local p, far = sillOf(d)
			reach(Q, i, p, c + I.RATE * far + (nbars > 0 and bars[DOOR - d] or 0), DOOR - d)
		end
		k = Q.dn[k]
	end
end
-- What piece p of building i costs (at the spot the way leaves it by), or huge
function I.left(F, i, p)
	local d = F.Q and F.Q.D[i]
	d = d and d[p + 1] or 0
	return d > 0 and d - 1 or huge
end

-- --- the web's way points in buildings -------------------------------------------------------------------------------------

-- Way point w stands on piece p of building i and costs c: taken when nothing better is known there.
function I.byWay(F, w, i, p, c)
	if I.left(F, i, p) <= c then return false end
	return seed(F.Q, i, p, c, POINT - w)
end
-- Is any of this window's reached?
function I.some(F)
	local Q = F.Q
	for j = 1, Q.pn do if I.left(F, Q.pi[j], Q.pp[j]) < huge then return true end end
	return false
end
-- Each one that is reached, with what it costs and the yards from there: f(w, cost, yards)
function I.ways(F, f)
	local Q, L = F.Q, F.L
	for j = 1, Q.pn do
		local i, p, w = Q.pi[j], Q.pp[j], Q.pw[j]
		local c = I.left(F, i, p)
		if c < huge then
			local x, y = E.point(L, w)
			x, y = L.x0 + (x + 0.5) * L.cs, L.y0 + (y + 0.5) * L.cs
			local ex, ey = leave(Q, house(i), p, Q.V[i][p + 1])
			f(w, floor(c + I.RATE * dist(x, y, ex, ey)), floor(I.rest(F, i, p, x, y)))
		end
	end
end
-- The ones here from which a lift goes: { way point, building, piece, ... } or nil
function I.lifts(Q)
	local t
	for j = 1, Q.pn do
		local w = Q.pw[j]
		if ups[w] then t = t or {} t[#t + 1], t[#t + 2], t[#t + 3] = w, Q.pi[j], Q.pp[j] end
	end
	return t
end
-- What the cost of way point w is raised by as an end of the way in window F: the web counts squares, not every step and
-- corner of a house, so where the way goes on from w past more way points of this window and houses stand about, w would be
-- a place the arrow leads to and no farther. 0: it goes on past none; huge: over a lift of this very window, whose stops are
-- known exactly: the way of the web is not wanted there.
function I.passes(F, w)
	local L = F.L
	if F.Q.nn == 0 then return 0 end
	local more, v = 0, w
	for _ = 1, 12 do
		local n, ride = E.next(L, v)
		if ride and stale[v * 65536 + n] then return huge end
		if not n or ride then break end
		local x, y = E.point(L, n)
		if not E.numberOf(F, x, y) then break end
		more = max(more, 60) + 60
		v = n
	end
	return more
end
-- The floor of a building that square (cx, cy) of the ground stands for, on that level: building, piece, and its spot there
function I.on(L, cx, cy, level)
	local x, y, h = L.x0 + (cx + 0.5) * L.cs, L.y0 + (cy + 0.5) * L.cs, E.tall(L, cx, cy, level)
	if not h then return nil end
	local b, low
	for j = 1, floors(x, y, 5) do
		local d = apart(CZ[j], h * L.up, 256 * L.up)
		if d < 7 and (not b or d + CO[j] < low) then b, low = j, d + CO[j] end
	end
	if not b then return nil end
	local px, py = nearest(fetch(H2, house(CI[b]), CP[b]), x, y)
	return CI[b], CP[b], px, py
end
-- The way goes over piece p of building i, at (x, y), and costs c from there, `yd` yards: as far as this window has to know.
function I.far(F, i, p, x, y, c, yd)
	local Q = F.Q
	local g = Q.gn + 1
	Q.gn = g
	local _
	_, _, Q.gz[g] = nearest(fetch(H2, house(i), p), x, y)
	Q.gi[g], Q.gp[g], Q.gx[g], Q.gy[g], Q.gd[g] = i, p, x, y, yd
	seed(Q, i, p, c, -g)
end
-- In window M the way goes on from piece p of building i: the square it comes out on; nil: it doesn't, false: the place is in
-- there (its doors are known to every window)
function I.out(M, F, i, p)
	if I.left(M, i, p) == huge then return nil end
	for _ = 1, 8 do
		local how, d, i2 = I.root(M.Q, i, p)
		if how == "goal" then return false end
		if how ~= "door" then return nil end
		local a = doorBefore(M, i2, d)
		if not (a and M.D[a] < huge) then return nil end
		if M.N[a] ~= 0 or not M.Q.by[a] then return a end
		i, p = I.behind(M, a)                                       -- (and straight in by another one)
	end
end
-- The building and piece behind the door by which the way goes in from square a
function I.behind(M, a)
	local k = M.Q.by[a]
	return M.Q.di[k], (sillOf(M.Q.dd[k]))
end

-- The doors of the building the place is in (its own window, G0, knows all of it): from outside each costs what is left from
-- there, and what lies behind it is not worked out again.
function I.gates(F, G0)
	local Q, M = F.Q, G0 and G0.Q
	Q.shut = nil
	if not (M and M.gn > 0 and M.c == Q.c) then return end
	for k = 1, Q.n do
		local d, i = Q.dd[k], Q.di[k]
		if M.D[i] then
			local p, far = sillOf(d)
			local c = I.left(G0, i, p)
			if c < huge and I.root(M, i, p) == "goal" then
				local B = house(i)
				local x, y = door(B, d)
				local ex, ey = leave(M, B, p, M.V[i][p + 1])
				Q.shut = Q.shut or {}
				Q.shut[d], Q.shut[i - 1e6] = true, true
				if not I.plunge(d) then
					local n = Q.ns + 1
					Q.ns = n
					Q.si[n], Q.sp[n], Q.sc[n], Q.sv[n] = k, false, c + I.RATE * (dist(x, y, ex, ey) + far) + (nbars > 0 and bars[DOOR - d] or 0), 0
					push(Q, Q.sc[n], -k)
				end
			end
			if k % 8 == 0 then E.rest() end
		end
	end
end

-- Where the way from piece p of building i ends as far as the buildings go: "goal", "door" (and which), "way" (and which way
-- point); with it the building and piece it does so from, and what the lifts on it count for
function I.root(Q, i, p)
	local B, v, ride = nil, Q.V[i], 0
	for _ = 1, 6000 do
		local w = v[p + 1]
		if w >= 0 then p = floor(w / 64)
		elseif w > JOIN then return "goal", -w, i, p, ride
		elseif w > DOOR then
			B = house(i)
			local l, o = B.links[p], (JOIN - w) * STEP
			ride = ride + l[o + 6]
			i, p = l[o + 1], l[o + 2]
			v = Q.V[i]
		elseif w > POINT then return "door", DOOR - w, i, p, ride
		else return "way", POINT - w, i, p, ride end
	end
	return "goal", 1, i, p, ride
end
-- The yards from (x, y) on piece p of building i to the place, along the way
function I.rest(F, i, p, x, y)
	local Q = F.Q
	local B, d, v = house(i), Q.D[i], Q.V[i]
	local ex, ey = leave(Q, B, p, v[p + 1])
	local s = dist(x, y, ex, ey)
	for _ = 1, 6000 do
		local w, c, i1, p1 = v[p + 1], d[p + 1], i, p
		local cost = 0
		if w >= 0 then p = floor(w / 64)
		elseif w > JOIN then return s + (Q.gd[-w] or 0)
		elseif w > DOOR then
			local l, o = B.links[p], (JOIN - w) * STEP
			cost = l[o + 6]
			local i2 = l[o + 1]
			p = l[o + 2]
			if i2 ~= i then i = i2 B, d, v = house(i), Q.D[i], Q.V[i] end
		elseif w > POINT then
			local a, far = doorBefore(F, i, DOOR - w)
			return s + (far or 0) + (a and F.D[a] < huge and E.yards(F, a) or 0)
		else return s + (web.Y[POINT - w] or 0) end
		-- (what a wall or a jump counts for is no way one walks, nor what you ran into)
		if i == i1 and B.shut then cost = cost + (B.shut[p1 * 8192 + p] or 0) end
		if nbars > 0 then cost = cost + (bars[(i1 * 8192 + p1) * 8192 + p] or 0) end
		if bit(i, p, GONE) and not bit(i1, p1, GONE) then cost = cost + I.WALL end
		s = s + max(0, c - d[p + 1] - cost) / RATES[byte(B.K.s, 9 + p) % 8]
	end
	return s
end
-- The yards from the square before door k of window F on, in by it
function I.yards(F, k)
	local Q = F.Q
	local d, i = Q.dd[k], Q.di[k]
	local _, far = sillOf(d)
	local W0 = Q.shut and Q.shut[d] and E.walk() and E.walk().near or F
	local B = house(i)
	local x, y, _, _, _, _, p = door(B, d)
	if I.left(W0, i, p) == huge then return far end
	return far + I.rest(W0, i, p, x, y)
end

-- --- the place -----------------------------------------------------------------------------------------------------------

-- A goal on piece p of building i, at the spot of it nearest to (x, y); c: what it costs to begin with
local function goalAt(Q, i, p, x, y, c)
	local g = Q.gn + 1
	Q.gn = g
	x, y, Q.gz[g] = nearest(fetch(H2, house(i), p), x, y)
	Q.gi[g], Q.gp[g], Q.gx[g], Q.gy[g], Q.gd[g] = i, p, x, y, nil
	seed(Q, i, p, c or 0, -g)
end
-- What is known of the place asked for at (x, y): the first of its records, and how many there are of it; or nil
local SPOT = 10
local function asked(L, x, y)
	local s = D.spots
	local n = #s / SPOT
	local ax, ay = (x - L.x0) / L.cs * 8, (y - L.y0) / L.cs * 8
	local sx, sy = floor(ax), floor(ay)
	local best, low, many
	for gx = sx - 1, sx + 1 do
		local lo, hi = 0, n
		while lo < hi do
			local m = floor((lo + hi) / 2)
			local a = two(s, m * SPOT)
			if a < gx or a == gx and two(s, m * SPOT + 2) < sy - 1 then lo = m + 1 else hi = m end
		end
		while lo < n and two(s, lo * SPOT) == gx do
			local gy = two(s, lo * SPOT + 2)
			if gy > sy + 1 then break end
			local d = (gx + 0.5 - ax) ^ 2 + (gy + 0.5 - ay) ^ 2
			if not best or d < low then best, low, many = lo, d, 1 elseif d == low then many = many + 1 end
			lo = lo + 1
		end
	end
	if best and low < 2 then return best, many end
end
-- One of those records: building (OUT: under the sky), piece (or level of the ground), where the thing really is, and how
-- sure that is: 0 it is, 1 one of several floors it can be, 2 one to try when the others were no good
local function spotAt(L, r)
	local s, o = D.spots, r * SPOT
	local dx, dy = byte(s, o + 5, o + 6)
	local i, p = two(s, o + 6), two(s, o + 8)
	local u = p < 32768 and 2 or 1                                         -- (a way off: in whole yards)
	return i == 65535 and OUT or i, p % 8192, L.x0 + (two(s, o) + 0.5) / 8 * L.cs + (dx > 127 and dx - 256 or dx) / u,
		L.y0 + (two(s, o + 2) + 0.5) / 8 * L.cs + (dy > 127 and dy - 256 or dy) / u, floor(p / 8192) % 4
end

-- The same for somebody who shares that spot of the map with people on another floor: building, piece and the spot, or nil
local EACH = 12
local function shared(L, x, y, who)
	local s, h = D.each, 0
	if not who or #s == 0 then return nil end
	for k = 1, #who do h = (h * 31 + byte(who, k)) % 65521 end
	local ax, ay = floor((x - L.x0) / L.cs * 8), floor((y - L.y0) / L.cs * 8)
	for o = 0, #s - EACH, EACH do
		if two(s, o + 4) == h and abs(two(s, o) - ax) <= 1 and abs(two(s, o + 2) - ay) <= 1 then
			local dx, dy = byte(s, o + 7, o + 8)
			local i = two(s, o + 8)
			return i == 65535 and OUT or i, two(s, o + 10), L.x0 + (two(s, o) + 0.5) / 8 * L.cs + (dx > 127 and dx - 256 or dx) / 2,
				L.y0 + (two(s, o + 2) + 0.5) / 8 * L.cs + (dy > 127 and dy - 256 or dy) / 2
		end
	end
end
-- Where the place lead P asks for (P.ax, P.ay, and for whom: P.who) really is: from now on that is what P is after. -> true
-- once it has been looked up. (Several floors it can be: it stays where it was asked for.)
local want
function I.place(P)
	local L = E.now()
	if not (D and D.c == P.c and L and L.c == P.c) then return false end
	local x, y = P.ax, P.ay
	local i, _, px, py = shared(L, x, y, P.who)
	if not i then
		local r, many = asked(L, x, y)
		if r and many == 1 then i, _, px, py = spotAt(L, r) end
	end
	if i and dist(px, py, x, y) > 0.7 then P.x, P.y = px, py else P.x, P.y = x, y end
	want = P
	return true
end

-- Which floors square (x, y) of the land has: one bit each (1: the open ground, 2: level 1, 4: level 2, ...)
function I.levels(L, x, y)
	local C = L.side
	local tx, ty = floor(x / C), floor(y / C)
	local t = E.tileOf(L, tx, ty)
	if not (t and t.s) then return 0 end
	local c, n = (x - tx * C) * C + y - ty * C, 0
	if byte(t.s, C * C + c + 1) ~= 0 then n = 1 end
	local rec, lo, hi = t.rec, 1, t.nrec + 1
	while lo < hi do
		local m = floor((lo + hi) / 2)
		if rec[m * 3 - 2] < c then lo = m + 1 else hi = m end
	end
	while lo <= t.nrec and rec[lo * 3 - 2] == c do
		local level = rec[lo * 3 - 1] % 8
		if level > 0 then n = n + 2 ^ level end
		lo = lo + 1
	end
	return n
end

-- Which floors of square (cx, cy) are open ground, one bit each: what the walking map has there, less what is a building's own
local function open(L, cx, cy)
	local n = I.levels(L, cx, cy)
	if n == 0 then return 0 end
	local C = L.side
	local tx, ty = floor(cx / C), floor(cy / C)
	local s, cells = D.cover, L.nx * L.ny + 1
	local o = 2 * cells
	local all, t = (#s - o) / 3, tx * L.ny + ty
	local c = (cx - tx * C) * C + cy - ty * C
	for r = o + byte(s, t + 1) * 256 + byte(s, cells + t + 1) + 1, o + byte(s, t + 2) * 256 + byte(s, cells + t + 2) do
		local v = byte(s, r) * 256 + byte(s, r + all)
		local level = floor(v / 8192)
		v = v - level * 8192
		if v <= c and c < v + byte(s, r + 2 * all) then
			local b = 2 ^ level
			if floor(n / b) % 2 == 1 then n = n - b end
		end
	end
	return n
end
I.open = open

-- The place P is after, as goals of window F. -> true when it lies in a building; and the squares it is on, when those are
-- known ({ square, 0, ... })
local tried, triedx, triedy = {}, nil, nil        -- where one place can be on several floors: those looked at in vain (.been: the one you had a look round on)
function I.goal(P, F)
	local Q, L, x, y = F.Q, F.L, P.x, P.y
	local who
	if want and want.c == P.c and want.x == x and want.y == y then x, y, who = want.ax, want.ay, want.who end      -- (as it was asked for)
	Q.maybe = nil
	if triedx ~= x or triedy ~= y then
		triedx, triedy = x, y
		for k in pairs(tried) do tried[k] = nil end
	end
	local i, p, px, py = shared(L, x, y, who)
	if i then
		if i ~= OUT then goalAt(Q, i, p, px, py) return true end
		local cx, cy = E.cellOf(L, px, py)
		local a = E.numberAt(F, cx, cy, p)
		if a then return false, { a, 0 } end
	end
	local r, many = asked(L, x, y)
	Q.r0, Q.rn = r, many
	if r then
		for wave = 1, 3 do                          -- (the likely ones; then the others; then all over again)
			if wave == 3 then for k in pairs(tried) do tried[k] = nil end end
			local inn, sq = false, nil
			for k = r, r + many - 1 do
				local i, p, px, py, maybe = spotAt(L, k)
				if (maybe == 2) == (wave == 2) and not tried[i * 8192 + p] then
					if i ~= OUT then
						goalAt(Q, i, p, px, py)
						inn = true
					elseif p < 8 then
						local cx, cy = E.cellOf(L, px, py)
						local a = E.numberAt(F, cx, cy, p)
						if a then sq = sq or {} sq[#sq + 1], sq[#sq + 2] = a, 0 end
					end
				end
			end
			if inn or sq then Q.maybe = many > 1 or nil return inn, sq end
		end
	end
	-- nobody told us: a floor that lies about as high as the land there is a house's own; one far below is a cave, and meant only when we know it is under a roof
	local cx, cy = E.cellOf(L, x, y)
	local lv, h, w = open(L, cx, cy), E.tall(L, cx, cy, 0), 256 * L.up
	h = h and h * L.up
	local n = floors(x, y, 0.6)
	if n == 0 then
		if lv ~= 0 then return false end
		n = floors(x, y, 4)
	end
	local best, low
	for j = 1, n do
		local roofed = CW[j] == 3 or CW[j] == 6
		local d = CO[j] * 2 + (h and apart(CZ[j], h, w) or 0) * (P.under and 0.1 or 1) + (P.under and not roofed and 20 or 0)
		if not best or d < low then best, low = j, d end
	end
	if not best or lv ~= 0 and not P.under and low > 4.5 then return false end
	if P.under and h then
		-- (several floors under that roof: any of them, so the nearest)
		for j = 1, n do if j ~= best and (CW[j] == 3 or CW[j] == 6) and CO[j] < 0.6 then goalAt(Q, CI[j], CP[j], x, y, 6) end end
	end
	goalAt(Q, CI[best], CP[best], x, y)
	return true
end
-- Nothing came of being at the place, on piece p of building i (OUT: on the land, on level p): when it can be on another floor as
-- well, that one is next. -> true when there is one
function I.vain(i, p)
	local F = E.walk() and E.walk().near
	if not (F and F.Q and F.Q.maybe) then return false end
	tried[(i or OUT) * 8192 + p] = true
	E.again()
	return true
end
-- You have been at the place for so many seconds, on piece p of building i. Who had a look round on one floor of it and then
-- comes to the next by themselves is done with the first.
I.LOOKED = 3
function I.seen(i, p, secs)
	local key = i * 8192 + p
	local been = tried.been
	if been and been ~= key then tried[been], tried.been = true, nil end
	if secs >= I.LOOKED then tried.been = key end
end
-- Nothing leads there: the floors within r yards of it count for it too, at c. -> were there any?
function I.beside(F, x, y, r, c)
	local any = false
	local n = floors(x, y, r)
	for j = 1, n do
		if I.left(F, CI[j], CP[j]) == huge then goalAt(F.Q, CI[j], CP[j], x, y, c + CO[j] * 2) any = true end
	end
	return any
end

-- --- where you are --------------------------------------------------------------------------------------------------------
-- The game says where you stand and whether there is a roof over you, never how high. So every way it can be is a guess of
-- its own, each followed from floor to floor as you walk: the one with the least against it is where you are.
--   guess k: building (OUT: on the open land), piece, height, what speaks against it, yards you are beside its floor,
--   what that piece is, seconds the roof (or none) has spoken against it, seconds you have been beside it, and how far beside
--   it you may be (you came down there on a rail, a table: things that are on no map of ours)

I.GUESSES = 6           -- how many at once
I.GROW = 1              -- odds a second against a floor whose roof goes on saying otherwise than the game
I.ASIDE = 0.5           -- odds a yard against another floor you are beside of as well
I.BESIDE = 3            -- odds a second and a yard against a floor you are beside of...
I.FULL = 1.5            -- ...but no more than this until you are on it again, while it is no farther off than I.THING yards: a crate, a rail, a
I.THING = 4             -- ledge are on no map, and three steps along one made a floor 24 yards overhead the likelier one, for good

local T = { n = 0, b = 0, full = {} }    -- (full[k]: how much being beside it has spoken against guess k so far)
local GI, GP, GZ, GO, GF, GW, GR, GT, GA = {}, {}, {}, {}, {}, {}, {}, {}, {}

local function roofed(w) return w == 3 or w == 6 end
-- Ironforge and Undercity lie under ground, though the client says "outdoors" in them (you may ride there): on their maps you
-- are not on the open land, nor on a floor higher than this. (Undercity's map begins up in the ruins, at their outer gate)
local DEEP = { [1455] = 560, [1458] = 999 }
local function deep()
	local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	return DEEP[map or 0], map
end
-- The city lies right under those ruins, and the name on the minimap tells the two apart: -> how low and how high your floor can be
-- for that name (the rooms the lifts end in have the ruins' name too; the sewer, beyond y 600, climbs from the city up to the land),
-- and whether there is none: in passages of the city, and for a moment after a loading screen
local RUINS = 153       -- (their number in the game's list of names)
local function named(y)
	local name = GetSubZoneText and GetSubZoneText() or ""
	if name ~= "" and name == (C_Map.GetAreaInfo and C_Map.GetAreaInfo(RUINS)) then return -43, 999 end
	return -999, y < 600 and 20 or 999, name == ""
end
-- How far within the piece in hand (x, y) lies from the nearest of its sides that is a wall
local function within(h, x, y)
	local low = 9
	for s = 1, h.n do
		if h.N[s] < 0 then
			local l = s < h.n and s + 1 or 1
			local ax, ay = h.X[s], h.Y[s]
			local ux, uy = h.X[l] - ax, h.Y[l] - ay
			local q = sqrt(ux * ux + uy * uy)
			if q > 0 then low = min(low, abs(ux * (y - ay) - uy * (x - ax)) / q) end
		end
	end
	return low
end
local function guess(i, p, z, odds)
	local worst, k = nil, nil
	for j = 1, T.n do
		if GI[j] == i and GP[j] == p then
			if odds < GO[j] then GO[j], GR[j], GT[j], T.full[j] = odds, 0, 0, 0 end
			return j
		end
		if j ~= T.b and (not worst or GO[j] > GO[worst]) then worst = j end
	end
	if T.n < I.GUESSES then T.n = T.n + 1 k = T.n
	elseif worst and GO[worst] > odds then k = worst
	else return nil end
	GI[k], GP[k], GZ[k], GO[k], GF[k], GR[k], GT[k], GA[k], T.full[k] = i, p, z, odds, 0, 0, 0, 0, 0
	GW[k] = i == OUT and 0 or byte(house(i).K.s, 9 + p) % 8
	return k
end
-- How much speaks against being on piece p of building i from the outset: nobody gets there, as far as we know
local function odd(i, p) return bit(i, p, GONE) and 1 or 0 end
local function drop(k)
	local n = T.n
	if k ~= n then GI[k], GP[k], GZ[k], GO[k], GF[k], GW[k], GR[k], GT[k], GA[k], T.full[k] = GI[n], GP[n], GZ[n], GO[n], GF[n], GW[n], GR[n], GT[n], GA[n], T.full[n] end
	T.n = n - 1
	if T.b == k then T.b = 0 elseif T.b == n then T.b = k end
end
local function best()
	local b, low = 0, nil
	for k = 1, T.n do
		local o = GO[k] - (k == T.b and 0.3 or 0)
		if not low or o < low then b, low = k, o end
	end
	T.b = b
	return b
end

-- How near side s of the piece in hand comes to (x, y), squared
local function toSide(h, s, x, y)
	local l = s < h.n and s + 1 or 1
	local ax, ay = h.X[s], h.Y[s]
	local ux, uy = h.X[l] - ax, h.Y[l] - ay
	local q = ux * ux + uy * uy
	local t = q > 0 and ((x - ax) * ux + (y - ay) * uy) / q or 0
	t = t < 0 and 0 or t > 1 and 1 or t
	return (ax + t * ux - x) ^ 2 + (ay + t * uy - y) ^ 2
end
-- Straight on from (x0, y0) to (x, y), over the sides of the pieces, beginning on piece p. -> the piece where that ends; or nil,
-- where a wall is in the way (or where a join goes on), and the piece before it
local function straight(B, p, x0, y0, x, y)
	fetch(H, B, p)
	if off(H, x0, y0) > 0 then
		x0, y0 = nearest(H, x0, y0)
	end
	for _ = 1, 16 do
		fetch(H, B, p)
		local X, Y, n = H.X, H.Y, H.n
		local low, out = nil, nil
		for s = 1, n do
			local l = s < n and s + 1 or 1
			local ux, uy = X[l] - X[s], Y[l] - Y[s]
			local e = ux * (y - Y[s]) - uy * (x - X[s])
			if e < 0 then
				local b = ux * (y0 - Y[s]) - uy * (x0 - X[s])
				if b > e then
					-- where on that side: a landing's side and the rail of the stair beside it lie in one line, and who went
					-- down the stair and under the landing was taken to be up on it
					local t = b / (b - e)
					local u = ((x0 + t * (x - x0) - X[s]) * ux + (y0 + t * (y - y0) - Y[s]) * uy) / (ux * ux + uy * uy)
					if u < -0.02 or u > 1.02 then t = t + 9 + abs(u - 0.5) end
					if not low or t < low then low, out = t, s end
				end
			end
		end
		if not out then
			local c = H.cut
			if c and c[1] * x + c[2] * y > c[3] then return nil, p end      -- (up onto the land that comes through the floor there)
			return p
		end
		if H.N[out] < 0 then return nil, p end
		p = H.N[out]
	end
	return nil, p
end
local follow
do
local qi, qp, qo, qz = {}, {}, {}, {}
-- Guess k goes with you from (x0, y0) to (x, y), m yards: over the sides of its floor and the joins, as far as you went. Where it
-- can have been this floor or that (a stair over the hall it begins in), the other one is a guess from now on, too.
function follow(k, x0, y0, x, y, m)
	local i, p, z0 = GI[k], GP[k], GZ[k]
	local B = house(i)
	local e, last = straight(B, p, x0, y0, x, y)
	if e then
		if e ~= p then GP[k], GW[k], GO[k] = e, byte(B.K.s, 9 + e) % 8, GO[k] + max(0, odd(i, e) - odd(i, p)) end
		GF[k], GZ[k] = 0, height(fetch(H, B, e), x, y)
		return
	end
	local r, n = (m + 0.7) ^ 2, 1
	qi[1], qp[1] = i, p
	if last ~= p then n = 2 qi[2], qp[2] = i, last end
	local b, low
	local j = 1
	while j <= n do
		local a, q = qi[j], qp[j]
		local A = house(a)
		fetch(H, A, q)
		local o, _, z = off(H, x, y), nil, nil
		if o == 0 then z = height(H, x, y) else _, _, z = nearest(H, x, y) end
		qo[j], qz[j] = o, z
		local d = o + max(0, abs(z - z0) - m) * 0.4
		if not b or d < low - 0.01 then b, low = j, d end
		if n < 40 then
			for s = 1, H.n do
				local u = H.N[s]
				if u >= 0 and toSide(H, s, x, y) <= r and toSide(H, s, x0, y0) <= r then
					local new = true
					for w = n, 1, -1 do if qp[w] == u and qi[w] == a then new = false break end end
					if new then n = n + 1 qi[n], qp[n] = a, u end
				end
			end
			local l = A.links[q]
			for w = 0, l and #l - 1 or -1, STEP do
				if l[w + 6] == 0 and (l[w + 3] - x) ^ 2 + (l[w + 4] - y) ^ 2 < 25 then            -- (a join may lead over a few yards that are on no piece)
					local new = true
					for v = n, 1, -1 do if qp[v] == l[w + 2] and qi[v] == l[w + 1] then new = false break end end
					if new then n = n + 1 qi[n], qp[n] = l[w + 1], l[w + 2] end
				end
			end
		end
		j = j + 1
	end
	GI[k], GP[k], GF[k], GZ[k] = qi[b], qp[b], qo[b], qz[b]
	GW[k] = byte(house(qi[b]).K.s, 9 + qp[b]) % 8
	if b > 1 then GO[k] = GO[k] + max(0, odd(qi[b], qp[b]) - odd(i, p)) end
	local o = GO[k]
	for a = 1, n do
		if a ~= b and qo[a] < 0.3 and abs(qz[a] - qz[b]) > 1.2 and abs(qz[a] - z0) < 1.3 + m then guess(qi[a], qp[a], qz[a], o + 0.15 + odd(qi[a], qp[a])) end
	end
end
end
-- It has come off its floor by no side we know: where another one lies right under you, about as high (a stair climbs as much
-- as you walk, hardly more), it goes on there
local function beside(k, x, y, z, m)
	local to, low
	for j = 1, floors(x, y, 0.45) do
		local d = abs(CZ[j] - z)
		if CO[j] + 0.25 < GF[k] and d < 1.3 + m then
			d = d * 0.5 + CO[j]
			if not to or d < low then to, low = j, d end
		end
	end
	if to then
		GI[k], GP[k], GZ[k], GF[k], GW[k] = CI[to], CP[to], CZ[to], CO[to], CW[to]
		GO[k] = GO[k] + 0.04
	end
end
-- The open floor of square (cx, cy) whose height is nearest to z: level and how far off, or nil
local function levelAt(L, cx, cy, lv, z)
	local best, low
	for level = 0, 7 do
		if floor(lv / 2 ^ level) % 2 == 1 then
			local h = E.tall(L, cx, cy, level)
			local d = h and apart(z, h * L.up, 256 * L.up) or 3
			if not low or d < low then best, low = level, d end
		end
	end
	return best, low
end

-- How high the open land lies on which you are thought to stand (it starts over at 256 L.up): as Ground.lua has it, S, when it
-- has looked at this very square, else the floor of it nearest to z, where you were. nil: no telling.
local function mine(L, S, cx, cy, z)
	local h
	if S.level and S.level >= 0 and not S.i and (S.cx == cx and S.cy == cy or S.foot) then h = E.tall(L, S.cx, S.cy, S.level)
	elseif T.open and T.open ~= 0 then
		local level = z and levelAt(L, cx, cy, T.open, z) or 0
		h = E.tall(L, cx, cy, level)
	end
	return h and h * L.up or z or nil
end
-- How far off the land's height a floor at z lies: h is that of the square you are on, T.hz that of the one you just came from
local function offland(z, h, w)
	local d = apart(z, h, w)
	local g = T.hz
	if not g or d < 1 then return d end
	local e, f = apart(z, g, w), apart(g, h, w)
	if d + e < f + 0.5 then return 0 end              -- (between the two)
	return min(d, e)
end
-- How high door j of those round you lies (its building is opened for it)
local sill
do
local DZ, dzD, dzx, dzy = {}, nil, nil, nil
function sill(j)
	if dzD ~= D or dzx ~= dx0 or dzy ~= dy0 then
		dzD, dzx, dzy = D, dx0, dy0
		for n = #DZ, 1, -1 do DZ[n] = nil end
		for n = 1, dn do DZ[n] = false end
	end
	local z = DZ[j]
	if not z then
		local _
		_, _, z = door(house(DI[j]), DN[j])
		DZ[j] = z
	end
	return z
end
end
-- Seconds in the air: how much a drop of h yards speaks against itself (walked off, or jumped off). It is known to a tenth of a second.
local function fall(h, s)
	local a = abs(h - 9.65 * s * s)
	if s > 0.4 then a = min(a, abs(h - (9.65 * (s - 0.41) ^ 2 - 1.64))) end
	return max(0, a - 0.8 - 2 * s) * 0.4
end
I.fell = fall
-- ...and coming down so many yards beside a floor of ours
local function aside(o) return o > 0.6 and 0.1 + o * 0.25 or 0 end

-- What speaks against another floor for lying d yards higher or lower than yours: nobody gets that far up or down without a
-- stair, a lift or a fall. (Unless yours was a guess from the beginning: T.blank)
local function far(d, a, c, most) return min(most, max(0, d - a) * c) + (T.blank and 0 or min(1, max(0, d - 6) * 0.05)) end

-- Nothing to go by (just logged in, come out of the sky, all guesses wrong): every floor there is, the likelier first.
-- z: how high you were not long ago; base: what is held against all of them
local function anew(L, x, y, roof, z, base)
	local cx, cy = E.cellOf(L, x, y)
	local lv = open(L, cx, cy)
	local n = floors(x, y, 0.6)
	if n == 0 then n = floors(x, y, lv == 0 and 3 or 1.2) end
	local k = NakisRoadChar and NakisRoadChar.floor                       -- (where you logged out)
	if k and k[2] == -1 then
		if k[1] == D.c and dist(x, y, k[4], k[5]) < 5 then z = k[3] end
		NakisRoadChar.floor = nil
	end
	if not z then T.blank = true end
	T.named = nil
	local h, w, top, map = E.tall(L, cx, cy, 0), 256 * L.up, deep()
	local low = -999
	if map == 1458 then low, top = named(y) end
	h = h and h * L.up
	local on = 0
	for j = 1, n do
		local o = base + CO[j] * 0.8 - (bit(CI[j], CP[j], FOLK) and 0.7 or 0) + 2 * odd(CI[j], CP[j])        -- (where people live is where you were most likely)
		if CW[j] ~= 4 and not top and roofed(CW[j]) ~= roof then o = o + 1.2 end
		if z then o = o + far(abs(CZ[j] - z), 0, 0.3, 1.5) end
		if top and (CZ[j] > top or CZ[j] < low) then o = o + 3 end
		if h then
			local d = apart(CZ[j], h, w)
			o = o + min(0.4, d * 0.04)
			if CO[j] == 0 and d < 4 then on = max(on, 0.4) end
		end
		if CO[j] == 0 and not bit(CI[j], CP[j]) and not bit(CI[j], CP[j], GONE) then on = 2 end                       -- (no open land over or under it)
		guess(CI[j], CP[j], CZ[j], o)
	end
	if lv ~= 0 or T.n == 0 then guess(OUT, 0, h or false, base + ((roof or top) and 2 or 0) + on) end
	T.searched, T.sx, T.sy = now(), x, y
end

-- In Undercity, once after every such look: the name is there now, and the floor you were taken to be on can't have it?
function I.misnamed(y)
	local low, top, none = named(y)
	T.named = not none
	local b = T.b
	return T.named and b > 0 and GI[b] ~= OUT and (GZ[b] < low or GZ[b] > top)
end

-- How many yards what you are taken to stand on lies above or below stop s of a lift
local function fromStop(L, s)
	local b = T.b
	local z = GZ[b]
	if GI[b] == OUT then return s[2] == OUT and 0 or z and apart(z, s[1], 256 * L.up) or 9 end
	return abs(z - s[1])
end
-- On the platform of a lift? The one you are on, until you step off it (then nil, and the one you were on). How long you have
-- stood on it counts: nobody is at another stop sooner than the ride takes.
local function atLift(L, x, y, dt)
	local r = T.ride
	if r then
		if not aboard(r.C, x, y, 1) then T.ride = nil return nil, r end
		if aboard(r.C, x, y, 0.3) then r.s = r.s + dt end
		return r
	end
	local C = T.b > 0 and carBy(x, y, 0.3)
	if not C then return nil end
	for k = 6, #C do
		if fromStop(L, C[k]) < 6 then T.ride = { C = C, s = 0 } return T.ride end
	end
end
-- Stop s of it becomes a guess, with odds o.
local function stop(L, s, x, y, o)
	if s[2] == OUT then
		T.out, T.outy, T.outl = s[4], s[5], s[3]
		return guess(OUT, 0, s[1] % (256 * L.up), o)
	end
	local k
	for j = 1, floors(x, y, 0.6) do if abs(CZ[j] - s[1]) < 3 then k = guess(CI[j], CP[j], CZ[j], o) or k end end
	return k or guess(s[2], s[3], s[1], o)
end
-- Long enough on it: you may be at any of its stops by now. And once you step off: where the way was to take you (r.to) is the likeliest.
local function across(L, r, left, x, y)
	local o = T.b > 0 and GO[T.b] or 0
	if r and not r.on and r.s > r.C.ride * 0.8 then
		r.on = true
		for k = 6, #r.C do if T.b > 0 and fromStop(L, r.C[k]) >= 6 then stop(L, r.C[k], x, y, o + 0.6) end end
	elseif left and left.on and left.to then stop(L, left.to, x, y, o - 1.2) end
end
-- From outside the way goes over the lift you are on, to (x, y)
function I.bound(x, y)
	local r, L, low = T.ride, E.now(), nil
	if not r or T.b == 0 then return end
	for k = 6, #r.C do
		local s = r.C[k]
		local d = dist(s[4], s[5], x, y)
		if fromStop(L, s) >= 6 and (not low or d < low) then r.to, low = s, d end
	end
end

-- On the land over n floors: can one be there and yet be outside? Or is one of them for certain a room you stand well within?
local function over(n, x, y)
	local may, solid = lid, false
	for j = 1, n do
		local i, p = CI[j], CP[j]
		if bit(i, p) then may = true
		elseif not solid and not bit(i, p, GONE) and within(fetch(H3, house(i), p), x, y) > 0.6 then solid = true end
	end
	return may, solid
end

-- Down from a ledge, `landed` seconds in the air: onto whichever floor lies so far below
local function land(L, x, y, cx, cy, landed, S)
	local n = floors(x, y, 1.6)                      -- (a rail or a thing one comes down on is on no map of ours: what lies beside it counts)
	for k = T.n, 1, -1 do
		local o, z = GO[k], GZ[k]
		if GI[k] == OUT then
			local h = landed > 0.5 and z
			if h then
				if k == T.b then S.fellz, S.fells, S.fellt = h, landed, now() end       -- (a bridge, a rampart, a cliff's edge: E.stand)
				for j = 1, n do
					local d = (h - CZ[j] + 8) % (256 * L.up) - 8
					if d > 2 and d < 60 then guess(CI[j], CP[j], CZ[j], o + 0.8 + fall(d, landed) + aside(CO[j])) end
				end
			end
		elseif landed > 0.3 then
			-- (as long as a jump on the spot takes: near an edge it may as well have been a fall)
			local edge = (GF[k] > 0.35 or T.brink) and 0.1 or within(fetch(H, house(GI[k]), GP[k]), x, y) < 1.5 and 0.35 or 0.8
			local stay = GF[k] > 0.35 and 2.5 or fall(0, landed) + (T.brink and 0.8 or 0)
			local any = false
			for j = 1, n do
				local d = z - CZ[j]
				if d > 1.5 or d > -1.5 and GF[k] > 0.35 then
					local e = guess(CI[j], CP[j], CZ[j], o + edge + fall(d, landed) + aside(CO[j]))
					if e and CO[j] > 0.35 then GA[e] = CO[j] end
					any = any or e ~= nil
				end
			end
			if stay > 0 and not any and GF[k] <= 0.35 then stay = 0 end
			if T.open ~= 0 then
				local low, on
				for level = 0, 7 do
					if floor(T.open / 2 ^ level) % 2 == 1 then
						local h = E.tall(L, cx, cy, level)
						if h then
							local d = fall((z - h * L.up + 8) % (256 * L.up) - 8, landed)
							if not low or d < low then low, on = d, level end
						end
					end
				end
				if low then
					if GI[T.b] ~= OUT then T.out, T.outy, T.outl = x, y, on end
					local h = E.tall(L, cx, cy, on)
					guess(OUT, 0, h and h * L.up or false, o + edge + low)
					any = true
				end
			end
			if any then
				GO[k] = GO[k] + stay
				if k == T.b then best() end
			end
		end
	end
end

-- You swim, and are thought to be on a dry floor: then you are in the water under it or beside it, a house's own (a canal, a
-- pool) or else the open one. Under a jetty the ground's map has the jetty and no water, and nobody thought of it.
function I.afloat(L, x, y, cx, cy)
	local b = T.b
	if b <= 0 or GI[b] == OUT or GW[b] == 4 then return end
	local o, any = GO[b], false
	for j = 1, floors(x, y, 1) do
		if CW[j] == 4 then any = guess(CI[j], CP[j], CZ[j], o + CO[j]) or any end
	end
	if any or not guess(OUT, 0, false, o + 0.2) then return end
	T.out, T.outy, T.outl = x, y, T.open ~= 0 and levelAt(L, cx, cy, T.open, GZ[b]) or nil
end

-- Through a magic door (Stormwind's mages live behind two): by its one end a moment ago, and now right where it lets you out. It takes
-- you from seven yards off, before you stand in its middle, and it lets you out over your own head, or under your feet (four yards
-- aside and no more, where you come at the one up there from behind)
function I.hopped(c, x, y, t)
	local s, b = D.hops, T.b
	if T.c ~= c or b <= 0 or GI[b] == OUT or t - T.t > 3 then return false end
	for o = 0, #s - 16, 16 do
		local i, p = two(s, o + 8), two(s, o + 10)
		local x2, y2 = I.spot(i, two(s, o + 12), two(s, o + 14))
		if dist(x, y, x2, y2) < 3 then
			local i1 = two(s, o)
			local x1, y1 = I.spot(i1, two(s, o + 4), two(s, o + 6))
			if dist(T.x, T.y, x1, y1) < 9 and abs(GZ[b] - height(fetch(H3, house(i1), two(s, o + 2)), x1, y1)) < 8 then
				T.n, T.b, T.fall, T.ride, T.out, T.hz, T.flying = 0, 0, nil, nil, nil, nil, nil
				T.b = guess(i, p, height(fetch(H3, house(i), p), x, y), 0)
				T.t, T.x, T.y, T.m = t, x, y, 0
				return true
			end
		end
	end
	return false
end

-- You, now at (x, y) of continent c. S = what Ground.lua knows of the square you stand on (E.stand). -> the building you
-- are in and the piece of its floor you stand on, or nil: on the open land (or nothing is known of buildings here)
function I.track(c, x, y, S)
	local L = E.now()
	if not (D and D.c == c and L and L.c == c) then T.n, T.b, S.i, S.p = 0, 0, nil, nil return nil end
	local t = now()
	local dt = T.t and t - T.t or 1e9
	if T.n > 0 and T.c == c and dt < 0.02 and T.b > 0 then return I.stands(S) end
	local roof = NR.doors and NR.doors.indoors and NR.doors.indoors() or false
	local m = T.x and dist(x, y, T.x, T.y) or 1e9
	if m > 2 and m < I.LEAP and T.n > 0 and I.hopped(c, x, y, t) then return I.stands(S) end
	if m > I.LEAP and dt < 1 then                       -- (through the air, or a portal: where you come down is looked at once you walk again)
		local on = T.flying
		T.flying = true
		if on or m > 60 then
			T.n, T.b, T.c, T.t, T.x, T.y, T.fall, T.ride, T.out, T.hz = 0, 0, c, t, x, y, nil, nil, nil, nil
			S.i, S.p = nil, nil
			return nil
		end
	else T.flying = nil end
	around(x, y)
	doors(x, y)
	if T.n == 0 or T.c ~= c or dt > 5 or dt < 0 or m > I.LEAP then
		local z = T.n > 0 and T.b > 0 and T.c == c and dt < 60 and m < 40 and GI[T.b] ~= OUT and GZ[T.b] or nil
		T.n, T.b, T.fall, T.ride, T.out, T.hz = 0, 0, nil, nil, nil, nil
		anew(L, x, y, roof, z, 0)
	else
		local x0, y0 = T.x, T.y
		local cx, cy = E.cellOf(L, x, y)
		if T.ocx ~= cx or T.ocy ~= cy or T.oD ~= D then T.ocx, T.ocy, T.oD, T.open = cx, cy, D, open(L, cx, cy) end
		local falling = IsFalling and IsFalling() or false
		local landed = nil
		if falling then
			if not T.fall then T.fall, T.brink = t - dt / 2, T.b > 0 and GI[T.b] ~= OUT and GF[T.b] > 0.2 end
		elseif T.fall then landed, T.fall = t - dt / 2 - T.fall, nil end
		local swim = IsSwimming and IsSwimming() or false
		T.swim = swim and (T.swim or 0) + dt or nil
		local ride, left = atLift(L, x, y, dt)
		if ride or left then across(L, ride, left, x, y) end
		for k = T.n, 1, -1 do
			if GI[k] ~= OUT then
				local z0 = GZ[k]
				follow(k, x0, y0, x, y, m)
				if falling then GZ[k] = z0                         -- (as high as where you left the ground)
				elseif GF[k] > 0.35 and not ride then beside(k, x, y, z0, m) end
				-- out by a door?
				if GF[k] > 0.1 then
					for j = 1, dn do
						local ax, ay = x - DX[j], y - DY[j]
						if DI[j] == GI[k] and abs(ax) < 9 and abs(ay) < 9 then
							local along = ax * DU[j] + ay * DV[j]
							if along > 0.2 and along < m + 3 and abs(ay * DU[j] - ax * DV[j]) <= DW[j] + 1.2
								and (x0 - DX[j]) * DU[j] + (y0 - DY[j]) * DV[j] <= along + 0.3 and abs(sill(j) - GZ[k]) < 3
								and (falling or swim or not I.plunge(DN[j])) then
								if GI[T.b] ~= OUT then T.out, T.outy, T.outl = DOX[j], DOY[j], DL[j] end      -- (out there already: this one's door tells nothing of where)
								local o = GO[k]
								GO[k] = o + 1
								local e = guess(OUT, 0, sill(j), o)
								if e and k == T.b then T.b = e end
								break
							end
						end
					end
				end
			end
		end
		-- in by one?
		for k = T.n, 1, -1 do
			if GI[k] == OUT then
				GF[k] = 0
				local h = mine(L, S, cx, cy, GZ[k])
				if not falling then
					-- (a square has one height, a slope has them all: near where you came over from the last one, that one's counts too)
					if h and GZ[k] and k == T.b and abs(h - GZ[k]) > 1 and (T.hcx ~= cx or T.hcy ~= cy) then T.hz, T.hx, T.hy = GZ[k], x, y end
					if k == T.b then T.hcx, T.hcy = cx, cy end
					GZ[k] = h or false
				end
				if T.hz and (k ~= T.b or dist(x, y, T.hx, T.hy) > 6) then T.hz = nil end
				for j = 1, dn do
					local ax, ay = x - DX[j], y - DY[j]
					if abs(ax) < 9 and abs(ay) < 9 then
						local along = ax * DU[j] + ay * DV[j]
						local was = (x0 - DX[j]) * DU[j] + (y0 - DY[j]) * DV[j]
						if along < -0.1 and was >= -0.1 and along > -(m + 1) and abs(ay * DU[j] - ax * DV[j]) <= DW[j] + 1 and not I.plunge(DN[j]) then
							if not h or offland(sill(j), h, 256 * L.up) < 5 then
								local o = GO[k]
								local e = guess(DI[j], DP[j], sill(j), o)
								if e then
									follow(e, x0, y0, x, y, m + 1)
									if GF[e] < 1 then
										GO[k] = o + 1.2
										if k == T.b then T.b, T.blank = e, nil end
									else GO[e] = GO[e] + 1 end
								end
								break
							end
						end
					end
				end
			end
		end
		if landed then land(L, x, y, cx, cy, landed, S) end
		-- what speaks against each (nothing does by a lift: you stand on it, high or low). In the cities under ground the roof says
		-- nothing: the client has you "outdoors" there, and it went against every dry floor of Undercity but not the canals
		local calm, under, map = true, deep()
		if map == 1458 and not T.named and not falling and not ride and I.misnamed(y) then
			T.n, T.b = 0, 0
			anew(L, x, y, roof, nil, 0)
			T.named = true
		end
		for k = 1, T.n do
			local w, o = GW[k], 0
			local against = false
			local top = under and GI[k] ~= OUT and GZ[k] > under                      -- (that high there is no floor on this map)
			if GI[k] == OUT then against = roof or under else against = top or not under and w ~= 4 and roofed(w) ~= roof and GF[k] < 0.5 end
			if against and not ride then
				GR[k] = GR[k] + dt
				if GR[k] > I.ROOF then o = GR[k] - dt <= I.ROOF and 2 or GR[k] > 1.2 and I.GROW * dt or 0 end
			else GR[k] = 0 end
			if GI[k] == OUT then
				if T.open == 0 and not ride and not swim and not T.may then
					if T.ax and dist(x, y, T.ax, T.ay) > 6 then T.ax = nil end          -- (I.away: on a ledge there, for as long as you stay about it)
					if not T.ax then o = o + 0.7 * dt end
				end
			elseif GF[k] > 0.35 and not falling and not ride then
				-- (the pieces are half a yard off here and there, and one can walk on a low wall. Who stands, or pushes at a wall, tells nothing new)
				local e, f = I.BESIDE * min(dt, m / 3) * min(max(0, GF[k] - 0.5 - GA[k]), 2), T.full
				if GF[k] < I.THING then e = min(e, max(0, I.FULL - f[k])) end
				o, f[k] = o + e, f[k] + e
				GT[k] = GT[k] + dt
			else
				GT[k], GA[k] = 0, falling and GA[k] or 0
				if not falling then T.full[k] = 0 end
			end
			-- (nobody swims on a dry floor, and nobody walks on water)
			if GI[k] ~= OUT and not ride then
				if swim then if w ~= 4 and T.swim > 0.25 then o = o + 5 * dt end
				elseif w == 4 and not falling and GF[k] < 0.3 then o = o + 0.5 * dt end
			end
			GO[k] = GO[k] + o
			if k == T.b and o > 0 then calm = false end
		end
		if swim and T.swim > 0.25 and not ride then I.afloat(L, x, y, cx, cy) end
		-- Where a building's floor lies there is no land as high: on the land and over such a floor, you are on it. And beside your
		-- floor you are on whatever else there is, as high as you are; what lies higher or lower takes a stair or a fall.
		local b = T.b
		if b > 0 and not falling and not ride then
			local o, z = GO[b], GZ[b]
			if GI[b] == OUT then
				if (x - (T.lx or 1e9)) ^ 2 + (y - (T.ly or 0)) ^ 2 > 0.2 or t - (T.other or -9) > 0.5 then
					T.lx, T.ly, T.other = x, y, t
					local n, solid = floors(x, y, 0), nil
					T.may, solid = over(n, x, y)
					for j = 1, n do
						local d = z and offland(CZ[j], z, 256 * L.up) or T.open == 0 and 1 or 4
						-- (a floor with no open land over or under it: you can't be there and be outside. Who swims is under it, not on it)
						local e = (not swim or CW[j] == 4) and guess(CI[j], CP[j], CZ[j], o + odd(CI[j], CP[j]) + min(solid and 0.8 or 1.8, max(0, d - 3) * (solid and 0.1 or 0.4)))
						if e and (d < 3 or solid) then GO[b] = max(GO[b], o + (solid and 2 or 0.5)) end
					end
				end
			elseif GF[b] > 0.35 and GT[b] > 0.05 then
				-- (one beside you counts too when it is nearer than yours and about as high: a corner of the stair cut, or its rail walked on)
				local n = floors(x, y, min(1.5, GF[b] - 0.3))
				for j = 1, n do
					local d = abs(CZ[j] - z)
					if CO[j] == 0 or d < 3 then guess(CI[j], CP[j], CZ[j], o + 0.1 + CO[j] * I.ASIDE + odd(CI[j], CP[j]) + far(d, 1.5, 0.4, 2)) end
				end
				if T.open ~= 0 then
					local level, low = levelAt(L, cx, cy, T.open, z)
					local e = guess(OUT, 0, z, o + 0.15 + (roof and 1.2 or 0) + min(2, max(0, low - 3) * 0.3))      -- (with a roof over you that is hardly it)
					if e and T.b ~= e then T.out, T.outy, T.outl = x, y, level end
				end
			end
		end
		-- (two guesses that have come to the same floor are one)
		for k = T.n, 2, -1 do
			for j = 1, k - 1 do
				if GI[j] == GI[k] and GP[j] == GP[k] then
					if GO[k] < GO[j] then GO[j], GR[j], GT[j], GA[j], T.full[j] = GO[k], GR[k], GT[k], GA[k], T.full[k] end
					local was = T.b == k
					drop(k)
					if was then T.b = j end
					break
				end
			end
		end
		b = best()
		-- all of them wrong: look at it afresh
		if (b == 0 or GO[b] >= I.LOST) and (not T.searched or t - T.searched > 1 and dist(x, y, T.sx, T.sy) > 2 or t - T.searched > 5) and not falling and not ride then
			anew(L, x, y, roof, b > 0 and GI[b] ~= OUT and GZ[b] or nil, 1)
			b = best()
		end
		-- as it was: what spoke against it is forgotten little by little
		if b > 0 then
			local low = GO[b]
			if low < 0 or calm and low > 0 then I.ease(b, min(low, 0.5 * dt)) end
			for k = T.n, 1, -1 do if k ~= T.b and GO[k] > GO[T.b] + I.MOST then drop(k) end end
		end
	end
	if T.b <= 0 then best() end
	T.c, T.t, T.x, T.y, T.m = c, t, x, y, min(m, I.LEAP)
	-- (thought to be somewhere else a moment ago, and right back on that floor: nothing comes of that thought here. I.doubt)
	local g = T.left
	if g and t > g.t and t - g.t < 0.7 and T.b > 0 and GI[T.b] == g.i and GP[T.b] == g.p then g.back = true end
	return I.stands(S)
end
-- Is what lies over you at height z only the top of a tent or a house, where nobody gets to? The ground's squares have it as a floor
-- like any other, and who ran into the tent's side was "up there" from then on
function I.gone(L, z)
	if T.c ~= D.c or not T.x then return false end
	local n, w, top = floors(T.x, T.y, 2), 256 * L.up, false
	for j = 1, n do
		if apart(CZ[j], z, w) < 6 then
			if not bit(CI[j], CP[j], GONE) then return false end
			top = true
		end
	end
	return top
end
-- What spoke against floor b, where you are, is forgotten by so much, and what speaks against the others with it. (Not against a floor
-- nobody gets to, the top of a tent: what you run into below it doesn't put you up there, however often)
I.UP = 2                -- odds against such a floor, at the least, as long as you are thought to be on another
function I.ease(b, low)
	for k = 1, T.n do
		GO[k] = GO[k] - low
		if k ~= b and GO[k] < I.UP and GI[k] ~= OUT and bit(GI[k], GP[k], GONE) then GO[k] = I.UP end
	end
end
-- A rug, a kerb, the rim of a fire: a low thing on the open land, and it leads nowhere but back onto that all around. Who stands on
-- it is still out there: on which floor of the land, or nil
local function low(i, p)
	local B = house(i)
	local t = B.low
	if not t then t = {} B.low = t end
	if t[p] == nil then
		local yes = not B.links[p] and not B.into[p] and not bit(i, p, FOLK)
		if yes then
			local h = fetch(H3, B, p)
			yes = h.what == 2 or h.what == 5
			for k = 1, h.n do if h.N[k] ~= -1 then yes = false end end
			local a, b = doorsOf(B, p)
			yes = yes and b >= a
		end
		t[p] = yes
	end
	return t[p]
end
I.LOW = 1.5
function I.onLow(b)
	if not low(GI[b], GP[b]) then return nil end
	local L = E.now()
	local cx, cy = E.cellOf(L, T.x, T.y)
	local level, d = levelAt(L, cx, cy, open(L, cx, cy), GZ[b])
	return level and d < I.LOW and level or nil
end
-- What Ground.lua and the others are told of it
function I.stands(S)
	local b = T.b
	local out = b > 0 and GI[b] ~= OUT and I.onLow(b)
	if out and S.i then T.out, T.outy, T.outl = T.x, T.y, out end
	if b > 0 and GI[b] ~= OUT and not out then
		-- (all at once on another floor: fallen, or thought again. How near you were counts from there: I.look)
		if T.lz and abs(GZ[b] - T.lz) > 3 + (T.m or 0) then T.leaps = (T.leaps or 0) + 1 end
		T.lz = GZ[b]
		S.i, S.p = GI[b], GP[b]
		return S.i, S.p
	end
	if S.i or T.out then                              -- (out again: on the ground before that door, on that floor of it)
		local L = E.now()
		S.odds, S.was = S.odds or {}, S.was or {}
		for level = 0, 7 do S.odds[level] = nil end
		S.cx, S.cy, S.foot = nil, nil, nil
		if T.out and L and T.outl and T.outl < 7 then
			S.odds[T.outl] = 0
			S.cx, S.cy = E.cellOf(L, T.out, T.outy)
			S.level = T.outl
		end
		T.out = nil
	end
	S.i, S.p = nil, nil
	return nil
end
function I.lose() T.n, T.b, T.t, T.out, T.ride = 0, 0, nil, nil, nil end
-- (for the tests: you are on the floor at height z, and that is certain)
function I.tell(c, x, y, z)
	if not (D and D.c == c) then return false end
	around(x, y) doors(x, y)
	local n, bestj, low = floors(x, y, 1.5), nil, nil
	for j = 1, n do
		local d = abs(CZ[j] - z) + CO[j]
		if d < 2.5 and (not bestj or d < low) then bestj, low = j, d end
	end
	T.n, T.b, T.fall, T.ride, T.out, T.hz, T.blank = 0, 0, nil, nil, nil, nil, nil
	if bestj then guess(CI[bestj], CP[bestj], CZ[bestj], 0) else
		guess(OUT, 0, false, 0)
		local L = E.now()
		local cx, cy = E.cellOf(L, x, y)
		local lv = open(L, cx, cy)
		if lv ~= 0 then T.out, T.outy, T.outl = x, y, (levelAt(L, cx, cy, lv, z)) end
	end
	T.b = 1
	T.c, T.t, T.x, T.y = c, now(), x, y
	return true
end
function I.guesses() return T, GI, GP, GZ, GO, GF, GR end
function I.when() return T.t or 0 end          -- (the last time you were looked for)
-- Building (nil: outside), piece and height you are thought to be at
function I.at() local b = T.b if b > 0 and GI[b] ~= OUT then return GI[b], GP[b], GZ[b] end end
-- You are at the place, and nobody knows which floor of it is meant: where the ones lie that were not looked at yet, in the
-- words the arrow says after "here"; nil when it is surely here
I.STOREY = 2.5          -- yards: another floor, no step of the same
function I.other()
	local L, F, b = E.now(), E.walk(), T.b
	local Q = F and F.near and F.near.Q
	local z = b > 0 and GZ[b]
	if not (L and Q and Q.maybe and z) then return nil end
	local w, up, down = 256 * L.up, false, false
	for k = Q.r0, Q.r0 + Q.rn - 1 do
		local i, p, px, py = spotAt(L, k)
		if not tried[i * 8192 + p] then
			local h
			if i ~= OUT then h = height(fetch(H2, house(i), p), px, py)
			else
				local cx, cy = E.cellOf(L, px, py)
				h = E.tall(L, cx, cy, p)
				h = h and h * L.up
			end
			local d = h and (h - z + w / 2) % w - w / 2 or 0
			if d > I.STOREY then up = true elseif d < -I.STOREY then down = true end
		end
	end
	return up and down and "above or below" or up and "or above you" or down and "or below you" or nil
end

-- You got nowhere: when something else is nearly as likely, it is likelier now. (spot: you go round and round here, so every
-- thought of another floor must not open again what you could not get through. ux, uy: the way to what you ran into, when you did:
-- a floor that has a wall there says just that, and nothing speaks against it; one that is free there is none you are on.)
-- -> true when you are taken to be somewhere else from now on
function I.doubt(S, spot, ux, uy)
	local b = T.b
	if b <= 0 then return false end
	local i, p, z, x, y, t = GI[b], GP[b], GZ[b], T.x, T.y, now()
	if ux then
		for k = 1, T.n do
			if GI[k] ~= OUT and k ~= b and straight(house(GI[k]), GP[k], x, y, x + 1.5 * ux, y + 1.5 * uy) then GO[k] = GO[k] + 0.9 end
		end
	end
	GO[b] = GO[b] + 1.25
	if best() == b and i ~= OUT and (T.n == 1 or T.doubted and t - T.doubted < 20) then
		-- (nothing else had come to mind, or it is the second time: every floor there is here is thought of)
		anew(E.now(), T.x, T.y, NR.doors and NR.doors.indoors and NR.doors.indoors() or false, not T.blank and GZ[b] or nil, max(1, GO[b] - 1))
		best()
	end
	T.doubted = t
	local k = T.b
	if k == b then return false end
	-- (back on the floor you were thought off a moment ago, and not a step farther: the two would take turns for good, and what
	-- stands there would never be learned. Twice it stays as it is: it is the way on that isn't what the map says. And so it does
	-- for as long as you are at a spot where that other floor was thought of and you were back on this one at the next look)
	local g = T.left
	if g and b <= T.n and GI[b] == i and GP[b] == p and t - g.t < 40 and dist(x, y, g.x, g.y) < 6
		and (g.n < 2 and g.i == GI[k] and (g.i == OUT or abs(g.z - GZ[k]) < 3) or g.back and g.i == i and g.k == GI[k]) then
		g.n = g.n + 1
		GO[b], T.b = min(GO[b] - 1.25, GO[k]), b
		return false
	end
	g = g or {}
	T.left, g.i, g.p, g.k, g.z, g.x, g.y, g.t, g.n, g.back = g, i, p, GI[k], z or 0, x, y, t, 0, nil
	if nbars > 0 and not spot then                   -- (what you ran into was then no such place either)
		local n = nbars
		for k, till in pairs(tills) do if till > now() + I.BAR - 30 then bars[k], tills[k] = nil, nil nbars = nbars - 1 end end
		if n ~= nbars then E.again() end
	end
	I.stands(S)
	return GI[T.b] ~= i or GP[T.b] ~= p
end
-- Nobody gets to the place from the floor you are thought to be on: then that is hardly the one you are on, when there is
-- another here the way does lead from. -> true when you are taken to be on that one from now on
I.NOWAY = 1.5           -- odds a second against such a floor
function I.strand(S, F)
	local b, t, L = T.b, now(), F.L
	if b <= 0 or GI[b] == OUT then return false end
	local dt = t - (T.stt or -9)
	T.stt = t
	if dt > 2 then T.str, T.strs = 0, false return false end           -- (the arrow looks less often where it has nothing to say)
	T.str = T.str + dt
	if T.str < 0.5 then return false end
	local any = false
	for k = 1, T.n do
		if k ~= b and not any then
			if GI[k] ~= OUT then any = I.left(F, GI[k], GP[k]) < huge
			else
				local cx, cy = E.cellOf(L, T.x, T.y)                        -- (the square itself is the tent's, or has no floor: one beside it will do)
				for dx = -1, 1 do for dy = -1, 1 do any = any or E.near(F, cx + dx, cy + dy, GZ[k]) ~= nil end end
			end
		end
	end
	if not any then
		if not T.strs then
			T.strs = true
			anew(E.now(), T.x, T.y, NR.doors and NR.doors.indoors and NR.doors.indoors() or false, GZ[b], max(1, GO[b] - 1))
		end
		return false
	end
	GO[b] = GO[b] + I.NOWAY * dt
	if best() == b then return false end
	I.stands(S)
	return true
end
-- Whichever way it leads you from here you can't go: then you are beside that floor, on a ledge or a roof none of our maps
-- have, and not on it. -> true when you are taken to be on the open land from now on
function I.away(S)
	local b, L = T.b, E.now()
	if b <= 0 or GI[b] == OUT or not L then return false end
	local z, o = GZ[b], GO[b]
	local cx, cy = E.cellOf(L, T.x, T.y)
	local lv = open(L, cx, cy)
	for k = 1, T.n do if GI[k] ~= OUT then GO[k] = GO[k] + 2.5 end end
	local e = guess(OUT, 0, z, o)
	if not e then return false end
	if lv ~= 0 then T.out, T.outy, T.outl = T.x, T.y, (levelAt(L, cx, cy, lv, z)) end
	T.b = e
	T.ax, T.ay = T.x, T.y
	I.stands(S)
	return true
end
-- Something came of being here: this is the floor.
function I.settled()
	local b = T.b
	if b <= 0 then return end
	T.blank = nil
	for k = 1, T.n do GO[k] = k == b and 0 or max(GO[k], I.MOST - 0.5) end
end
-- It led you here, then thought better of it (another floor, or the place on another one), and you stayed all the same: reading,
-- trading, away from the keys. Then it was right the first time, and that place isn't looked for elsewhere again. (P.stay: where
-- you stood, until when, on which piece of which building, and what the place was in `tried`, if that is what it doubted.)
function I.stayed(P, x, y)
	local s = P.stay
	if dist(x, y, s[1], s[2]) > 3 then P.stay = nil return end
	if now() < s[3] then return end
	P.stay = nil
	if s[6] then tried[s[6]], P.settled = nil, true E.again() end
	for k = 1, T.n do
		if GI[k] == s[4] and GP[k] == s[5] then
			T.b = k
			I.settled()
			I.stands(P.S)
			P.tx, P.hi = nil, nil
			return
		end
	end
end
-- What to remember of it as you log out (see anew), or nil
function I.keep()
	local b = T.b
	return b > 0 and GI[b] ~= OUT and T.c and { T.c, -1, GZ[b], T.x, T.y } or nil
end

-- --- what the arrow points at ----------------------------------------------------------------------------------------------
-- From the piece you stand on the way goes on from side to side: a row of gates. A string from you through all of them,
-- pulled taut, touches the corners you have to go round; the arrow points at the first of them, or a few steps along the
-- string once that one is near.

I.EDGE = 0.4            -- yards kept from the ends of a gate: the frame of a door, the corner of a wall
I.GATES = 90            -- how many are looked at
I.CARE = 6              -- seconds you are led through the middle of every gate once you ran into something
I.BAR = 120             -- seconds nobody is led over a side you could not get over, when there is another way

local gn, LX, LY, RX, RY, LZ, LK = 0, {}, {}, {}, {}, {}, {}      -- the gates: left end, right end, height, and what they are called in `bars`
local sn, SX, SY = 0, {}, {}                                      -- where the string bends, and its end
local middle = false

local function gate(lx, ly, rx, ry, z, key)
	local ux, uy = rx - lx, ry - ly
	local l = sqrt(ux * ux + uy * uy)
	local e = l > 0 and (middle and min(0.5, 2.5 / l) or min(I.EDGE / l, 0.45)) or 0
	gn = gn + 1
	LX[gn], LY[gn], RX[gn], RY[gn], LZ[gn], LK[gn] = lx + e * ux, ly + e * uy, rx - e * ux, ry - e * uy, z or false, key or false
end
-- The gate from piece p to piece q of building B: their side from (ax, ay) to (bx, by), as far as the land has not come up through either floor
local function free(B, p, q, ax, ay, bx, by)
	for k = 1, B.cut and 2 or 0 do
		local c = B.cut[k == 1 and p or q]
		if c then
			local a, b = c[1] * ax + c[2] * ay - c[3], c[1] * bx + c[2] * by - c[3]
			if a > 0 and b < 0 then local t = a / (a - b) ax, ay = ax + t * (bx - ax), ay + t * (by - ay)
			elseif b > 0 and a < 0 then local t = b / (b - a) bx, by = bx + t * (ax - bx), by + t * (ay - by) end
		end
	end
	return ax, ay, bx, by
end
local function wayPoint(w)
	local L = E.now()
	local x, y = E.point(L, w)
	return L.x0 + (x + 0.5) * L.cs, L.y0 + (y + 0.5) * L.cs
end
-- The gates from (x, y) on piece p of building i on, first by o: its own side s (s: 1, 2, ...), or as V has it for a piece (nil: as V has it).
-- -> how it ends: "goal" (its number), "door" (its number), "ride" (which join), "way" (way point) or "far"; the building and
-- piece it ends on, and x, y there
local function ahead(F, i, p, o, x, y)
	local Q = F.Q
	local B, v = house(i), Q.V[i]
	local run, px, py, w = 0, x, y, o or v[p + 1]
	if o and o > 0 then
		local h = fetch(H2, B, p)
		local l, q = o < h.n and o + 1 or 1, h.N[o]
		local lx, ly, rx, ry = free(B, p, q, h.X[l], h.Y[l], h.X[o], h.Y[o])
		gate(lx, ly, rx, ry, (h.Z[o] + h.Z[l]) / 2, (i * 8192 + p) * 8192 + q)
		px, py = (LX[gn] + RX[gn]) / 2, (LY[gn] + RY[gn]) / 2
		run = dist(x, y, px, py)
		p = q
		w = v[p + 1]
	end
	while gn < I.GATES do
		if w >= 0 then
			local q = floor(w / 64)
			local t = w - q * 64
			local k = floor(t)
			t = t - k
			local x1, y1, z1, x2, y2, z2 = side(B, q, k)
			local mx, my = x1 + t * (x2 - x1), y1 + t * (y2 - y1)
			x1, y1, x2, y2 = free(B, p, q, x1, y1, x2, y2)
			gate(x1, y1, x2, y2, z1 + t * (z2 - z1), (i * 8192 + p) * 8192 + q)
			run = run + dist(px, py, mx, my)
			px, py, p = mx, my, q
			if run > I.SIGHT then gate(mx, my, mx, my, LZ[gn]) return "far", nil, i, p, mx, my end
		elseif w > JOIN then
			local g = -w
			gate(Q.gx[g], Q.gy[g], Q.gx[g], Q.gy[g], Q.gz[g])
			return Q.gd[g] and "far" or "goal", g, i, p, Q.gx[g], Q.gy[g]
		elseif w > DOOR then
			local l, e = B.links[p], (JOIN - w) * STEP
			local jx, jy = l[e + 3], l[e + 4]
			gate(jx, jy, jx, jy, l[e + 5], (i * 8192 + p) * 8192 + l[e + 2])
			if l[e + 6] > 0 then return "ride", e, i, p, jx, jy end
			run = run + dist(px, py, jx, jy)
			px, py = jx, jy
			i, p = l[e + 1], l[e + 2]
			B, v = house(i), Q.V[i]
		elseif w > POINT then
			local dx, dy, dz, ux, uy, half, _, _, ox, oy = door(B, DOOR - w)
			gate(dx - uy * half, dy + ux * half, dx + uy * half, dy - ux * half, dz, w)
			gate(ox, oy, ox, oy, I.plunge(DOOR - w) and dz - I.DIVE or dz)
			return "door", DOOR - w, i, p, ox, oy
		else
			local wx, wy = wayPoint(POINT - w)
			gate(wx, wy, wx, wy)
			return "way", POINT - w, i, p, wx, wy
		end
		w = v[p + 1]
	end
	return "far", nil, i, p, px, py
end

local function cr(ax, ay, bx, by, cx, cy) return (bx - ax) * (cy - ay) - (by - ay) * (cx - ax) end      -- over 0: c lies left of the way from a to b
-- The string from (x, y) through all the gates: SX, SY = where it bends, and its end. -> its length
local function taut(x, y)
	sn = 0
	local ax, ay, lx, ly, rx, ry = x, y, x, y, x, y
	local li, ri, k = 0, 0, 1
	while k <= gn and sn < 40 do
		local bent = false
		local ux, uy = RX[k], RY[k]
		local bare, bare2 = rx == ax and ry == ay, lx == ax and ly == ay
		if bare or cr(ax, ay, rx, ry, ux, uy) >= 0 then
			if bare2 or cr(ax, ay, lx, ly, ux, uy) <= 0 then rx, ry, ri = ux, uy, k
			else                                                    -- (all of this gate lies left of the left end in hand: round that one)
				sn = sn + 1
				SX[sn], SY[sn] = lx, ly
				ax, ay, k, bent = lx, ly, li, true
			end
		end
		if not bent then
			ux, uy = LX[k], LY[k]
			bare = rx == ax and ry == ay
			if bare2 or cr(ax, ay, lx, ly, ux, uy) <= 0 then
				if bare or cr(ax, ay, rx, ry, ux, uy) >= 0 then lx, ly, li = ux, uy, k
				else
					sn = sn + 1
					SX[sn], SY[sn] = rx, ry
					ax, ay, k, bent = rx, ry, ri, true
				end
			end
		end
		if bent then lx, ly, rx, ry = ax, ay, ax, ay end
		k = k + 1
	end
	if gn > 0 then sn = sn + 1 SX[sn], SY[sn] = LX[gn], LY[gn] end
	local s, px, py = 0, x, y
	for j = 1, sn do s = s + dist(px, py, SX[j], SY[j]) px, py = SX[j], SY[j] end
	return s
end
-- The spot to show: the first bend, or I.LEAST yards along when that is nearer. -> x, y
local function aim(x, y)
	local s, px, py = 0, x, y
	for j = 1, sn do
		local d = dist(px, py, SX[j], SY[j])
		if s + d >= I.LEAST then
			if j == 1 then return SX[1], SY[1] end
			local t = (I.LEAST - s) / d
			return px + t * (SX[j] - px), py + t * (SY[j] - py)
		end
		s, px, py = s + d, SX[j], SY[j]
	end
	return px, py
end
-- Does it climb or drop in the next steps? Yards up for each yard along, from height z.
local function climb(x, y, z)
	local s, px, py, at = 0, x, y, nil
	for k = 1, gn do
		local mx, my = (LX[k] + RX[k]) / 2, (LY[k] + RY[k]) / 2
		s = s + dist(px, py, mx, my)
		px, py = mx, my
		if LZ[k] then at = (LZ[k] - z) / max(s, 6) end
		if s >= I.CLIMB then break end
	end
	return at
end
I.CLIMB = 12            -- yards ahead that are looked at for it
I.DIVE = 6              -- yards: so far down it goes where you are to jump into the water, whatever the height (the arrow shows it)

-- Where the straight line from (x, y) to (ex, ey) crosses a side from (ax, ay) to (bx, by), or as near to that as you can pass
local function crossing(x, y, ex, ey, ax, ay, bx, by)
	local ux, uy, vx, vy = bx - ax, by - ay, ex - x, ey - y
	local l, q = sqrt(ux * ux + uy * uy), ux * vy - uy * vx
	if l < 2 * I.EDGE then return ax + ux / 2, ay + uy / 2 end
	local t = abs(q) > 1e-6 and ((x - ax) * vy - (y - ay) * vx) / q or ((ex - ax) * ux + (ey - ay) * uy) / (l * l)
	local e = I.EDGE / l
	t = t < e and e or t > 1 - e and 1 - e or t
	return ax + t * ux, ay + t * uy
end
-- Which way on from (x, y) on piece p of building i costs least: over one of its sides (1, 2, ...), or as its V says. The one
-- in hand (`had`) stays while another is less than I.KEEPS better; back to where you came from (piece bp of building bi) as well.
local function choose(F, i, p, x, y, had, bi, bp)
	local Q = F.Q
	local B, d, v = house(i), Q.D[i], Q.V[i]
	local h = fetch(H2, B, p)
	local rate, n = RATES[h.what], h.n
	local w = v[p + 1]
	local own = w >= 0 and floor(w / 64) or -1
	local best, low, kept
	if w < 0 then
		local ex, ey = leave(Q, B, p, w)
		fetch(H2, B, p)
		local run = dist(x, y, ex, ey)
		best, low = w, d[p + 1] - 1 + rate * (run + I.ledge(h, run))
		if had == w then kept = low end
	end
	for s = 1, n do
		local q = h.N[s]
		local c = q >= 0 and d[q + 1] or 0
		if c > 0 then
			local u = v[q + 1]
			if not (u >= 0 and floor(u / 64) == p) then
				local ex, ey = leave(Q, B, q, u)
				local l = s < n and s + 1 or 1
				local cx, cy = crossing(x, y, ex, ey, h.X[s], h.Y[s], h.X[l], h.Y[l])
				local on, to = dist(cx, cy, ex, ey), dist(x, y, cx, cy)
				c = c - 1 + RATES[byte(B.K.s, 9 + q) % 8] * (on + (on < I.LONG and 0 or I.ledge(fetch(H3, B, q), on))) + rate * (to + I.ledge(h, to))
				if bi == i and bp == q and q ~= own then c = c + I.KEEPS end
				if nbars > 0 then c = c + (bars[(i * 8192 + p) * 8192 + q] or 0) end
				if B.shut then c = c + (B.shut[p * 8192 + q] or 0) end
				if bit(i, q, GONE) and not bit(i, p, GONE) then c = c + I.WALL end
				if had == s then kept = c end
				if not low or c < low then best, low = s, c end
			end
		end
	end
	if best ~= had and kept and kept <= low + I.KEEPS then best, low = had, kept end
	return best, low
end

-- A reached piece near by, on about your height: you stand on something the maps don't have.
local function beside(F, x, y)
	local b = T.b
	local z = b > 0 and GZ[b]
	local n, bi, bp, low = floors(x, y, 3), nil, nil, nil
	for j = 1, n do
		if I.left(F, CI[j], CP[j]) < huge then
			local d = CO[j] + (z and abs(CZ[j] - z) or 0)
			if d < 4.5 and (not low or d < low) then bi, bp, low = CI[j], CP[j], d end
		end
	end
	return bi, bp
end
-- Nobody is led over there for a while. (With a door go those right beside it to the same floor: the foot of a rail has one to
-- each side, and ten seconds of to and fro before one of them were ten more before the other)
function I.shut(key)
	if not bars[key] then nbars = nbars + 1 end
	bars[key], tills[key] = min(bars[key] and bars[key] * 3 or I.TOLL, 4000), now() + I.BAR
	if key >= 0 then return end
	local s, d = D.doors, DOOR - key
	local function spot(e)
		local a, b, x1, x2, y1, y2 = byte(s, e * GATE + 1, e * GATE + 6)
		if b then return a % 32 * 256 + b, sig(x1 * 256 + x2) / 8, sig(y1 * 256 + y2) / 8 end
	end
	local p, x, y = spot(d)
	for way = -1, 1, 2 do
		local e = d + way
		while e >= 0 do
			local q, ex, ey = spot(e)
			if q ~= p or dist(x, y, ex, ey) > 3 then break end
			if not bars[DOOR - e] then nbars = nbars + 1 bars[DOOR - e] = I.TOLL end
			tills[DOOR - e] = now() + I.BAR
			e = e + way
		end
	end
end
function I.unbar()
	local t = now()
	for k, till in pairs(tills) do if t > till then bars[k], tills[k] = nil, nil nbars = nbars - 1 end end
end
-- What is left from the square before door d of building i on, and the spot to go to from there: x, y (nil: none), yards
local function outside(P, F, i, d, ox, oy)
	local a = doorBefore(F, i, d)
	if not a or F.D[a] == huge then return nil, nil, 0 end
	local k = F.N[a] == 0 and F.Q.by[a]
	if k then                                                     -- (over the street, in by the next door)
		local dx, dy = door(house(F.Q.di[k]), F.Q.dd[k])
		return dx, dy, I.yards(F, k)
	end
	if P.oa ~= a or P.of ~= F.id or P.ox1 ~= ox then
		local _, nx, ny = E.ahead(F, a, ox, oy)
		P.oa, P.of, P.ox1, P.onx, P.ony = a, F.id, ox, nx, ny
	end
	return P.onx, P.ony, (E.yards(F, a))
end

-- You got up here by chance (the way passes by; it did not lead in by a door), and the open land lies no more than a step or a
-- jump below: -> the ground's square under you, the spot its way goes to from here, and what is left that way. nil: no such thing
I.STEP = 3
local function beneath(P, F, i, p, x, y)
	local L, b = F.L, T.b
	local z = b > 0 and GI[b] == i and GZ[b]
	if not z then return nil end
	local cx, cy = E.cellOf(L, x, y)
	local lv = open(L, cx, cy)
	local level = lv ~= 0 and levelAt(L, cx, cy, lv, z)
	local h = level and E.tall(L, cx, cy, level)
	if not h then return nil end
	local w = 256 * L.up
	local d = (z - h * L.up + w / 2) % w - w / 2
	if d > I.STEP or d < -1 then return nil end
	local a = E.numberAt(F, cx, cy, level)
	if not a or F.D[a] == huge or F.N[a] == 0 then return nil end
	local u, nx, ny = E.ahead(F, a, x, y)
	if not nx then nx, ny = E.spotOf(F, u) end
	return a, nx, ny, (E.yards(F, u)) + dist(x, y, nx, ny)
end

-- One look from inside: the same answers as Roads.lua's own (world x, y to show, yards past it, "lift" or "portal"; nil: the
-- place itself), or false: you turned out to be somewhere else, look once more.
function I.look(P, F, x, y)
	local S, Q, R, t = P.S, F.Q, NR.roads, now()
	local i, p = S.i, S.p
	if not Q then P.lost = not E.busy() P.rise = nil return nil end
	if I.left(F, i, p) == huge then
		if P.bt and t - P.bt < 0.3 and P.bf == F.id then i, p = P.bi, P.bp
		else
			i, p = beside(F, x, y)
			P.bi, P.bp, P.bt, P.bf = i, p, t, F.id
		end
		if not i then
			P.rise = nil
			if not E.busy() then
				P.lost = true
				if I.strand(S, F) then P.tx, P.hi, P.key = nil, nil, nil return false end
			end
			return nil
		end
	end
	P.lost = false
	local ride = T.ride
	-- you run into something the maps don't have, or are not where you are thought to be
	local stuck, ux, uy = R.pushed(P, x, y)
	if F.id ~= P.sf or T.leaps ~= P.leaps then P.sf, P.leaps, P.low, P.still = F.id, T.leaps, huge, 0 end
	local wait = ride or P.shaft                                       -- (on a lift, or by one: whoever waits gets no nearer, and nothing is in their way)
	if wait then P.still, P.round = 0, nil elseif P.round then P.still = R.STILL end
	local twice = P.round == "again"
	if not twice or P.key then P.round = nil end
	if P.still >= R.STILL then stuck, P.still = true, 0 end             -- (you run and run, and what is left gets no less)
	-- (led on over a rim or a kerb, by the open land's own way: what you ran into stands in that way, and is learned for out there.
	-- When there is nothing to learn, back by its own steps. Theramore's keep: round and round over one rim for a minute)
	if stuck and not wait and P.by and P.byf == F.id then
		local a = P.by
		P.by, P.tx, P.hi, stuck = nil, nil, nil, false
		if a == 0 then a, ux, P.chance = P.chk and E.find(F, P.chk) or 0, nil, nil end          -- (no land the maps know of: the step that led up here, then)
		if a > 0 and t >= (P.trust or 0) and (ux and E.wall(F, a, x, y, ux, uy) or not ux and E.noStep(F, a)) then
			P.t0 = t
			E.again()
			P.known = "work"
			return nil
		end
		P.nochance = t + R.TIGHT
	end
	if stuck and not wait then
		if not twice and I.doubt(S, P.ct and t - P.ct < R.AGAIN, ux, uy) then P.tx, P.hi, P.mids = nil, nil, nil return false end
		-- (first by the middle of each floor; and when that was no good either, the next time at that same spot, it is shut)
		if not twice and t > (P.mids or 0) and not (P.key and P.key == P.midk and t < (P.mids or 0) + 2 * R.STILL) then P.mids, P.midk, P.tx = t + I.CARE, P.key, nil
		elseif P.key then
			I.shut(P.key)
			P.tx, P.hi, P.mids, P.key, P.t0 = nil, nil, nil, nil, t
			if not P.sx or dist(x, y, P.sx, P.sy) > 6 then P.sx, P.sy, P.shuts = x, y, 0 end
			P.shuts = P.shuts + 1
			-- (outside after all? Once: who is taken to be in here again at the next look is in here)
			if P.shuts >= 3 and not (P.wx and t - P.wt < I.BAR and dist(x, y, P.wx, P.wy) <= 6) and I.away(S) then P.wx, P.wy, P.wt, P.sx = x, y, t, nil return false end
			E.again()
			P.known = "work"
			return nil
		end
	end
	-- the way in hand serves for a step or two
	if P.tx and P.hi == i and P.hp == p and P.hf == F.id and t - P.ht < I.EVERY and (x - P.hx) ^ 2 + (y - P.hy) ^ 2 < 0.6 then
		return P.tx, P.ty, P.rest, P.lift
	end
	P.by = nil
	if P.hi ~= i or P.hp ~= p then
		if P.hi then P.wi, P.wp = P.hi, P.hp end
		P.ho = nil
	end
	local o = choose(F, i, p, x, y, P.hf == F.id and P.ho or nil, P.wi, P.wp)
	P.hi, P.hp, P.hf, P.ht, P.hx, P.hy, P.ho = i, p, F.id, t, x, y, o
	gn, middle = 0, t < (P.mids or 0)
	local how, n, i2, p2, ex, ey = ahead(F, i, p, o, x, y)
	P.key = LK[1] or nil
	local past, lift, lx, ly = 0, false, nil, nil
	if how == "door" then
		local near = dist(x, y, ex, ey) < 14
		local nx, ny, yd = outside(P, F, i2, n, ex, ey)
		if P.chance and i2 == i and t > (P.nochance or 0) then
			local w = GW[T.b]                                              -- (under a roof there are walls round it)
			local a, sx, sy, left
			if w == 2 or w == 5 then
				a, sx, sy, left = beneath(P, F, i, p, x, y)
				local d = not a and P.chx and dist(x, y, P.chx, P.chy) or 0     -- (no land here the maps know of: on to the spot you were led to)
				if d > R.CLOSE then a, sx, sy, left = 0, P.chx, P.chy, P.chl + d end
			end
			if a and left < dist(x, y, ex, ey) + yd then
				P.key, P.direct, P.led, P.hereAt, P.here, P.by, P.byf = nil, false, true, nil, 0, a, F.id
				P.tx, P.ty, P.rise, P.lift, P.rest = sx, sy, 0, false, max(0, left - dist(x, y, sx, sy))
				if left < P.low - 3 then P.low, P.still = left, 0 end
				return sx, sy, P.rest, false
			end
		end
		if nx and near then
			gate(nx, ny, nx, ny)
			yd = max(0, yd - dist(ex, ey, nx, ny))
		end
		past = yd
	elseif how == "far" then
		past = I.rest(F, i2, p2, ex, ey)
		if dist(x, y, ex, ey) < 5 then E.dead(-(i2 * 8192 + p2)) end
	elseif how == "way" then
		past = web.Y[n] or 0
		lx, ly = E.carry(F, n)
		if not lx and dist(x, y, ex, ey) < 5 then E.dead(n) end
	elseif how == "ride" then
		local l = house(i2).links[p2]
		lx, ly = l[n + 7], l[n + 8]
		past = I.rest(F, l[n + 1], l[n + 2], lx, ly)
	end
	local z = height(fetch(H2, house(i), p), x, y)
	local rise, long = climb(x, y, z), taut(x, y)
	-- at a lift you are led onto it, and once you stand there to where you get off; into a magic door you are led all the way
	if lx then
		lift = (dist(lx, ly, ex, ey) > R.PORTAL or how == "ride" and house(i2).links[p2][n + 6] < 100) and "portal" or "lift"
		local near, C = dist(x, y, ex, ey), lift == "lift" and carBy(ex, ey, 6)
		if C and (long <= I.LEAST + 1 or aboard(C, x, y, P.shaft == C and 8 or 0.3)) then      -- (come to it once, that holds while you wait about it)
			P.shaft = C
			local s, tx, ty, yd = I.onto(F, C, how, n, i2, p2, x, y, past)
			if ride then ride.to = s end
			P.tx, P.ty, P.rest, P.lift, P.direct = tx, ty, yd, lift, false
			P.rise = s and s[1] - z or nil
			return tx, ty, yd, lift
		end
		if near > R.REACHED then lift = false end
	end
	P.shaft = nil
	if long + past < P.low - 3 then
		if P.low < huge then P.still = 0 end
		P.low = long + past
	end
	-- the place itself, straight ahead. (Once you are there you are until you are two yards farther off: where small pieces meet
	-- the string bends by a hair, and "here" and "3 yd" took turns as you stood there. And where there is work to do, all of
	-- the area is yours to do it in: it called you back to the middle after each one you went for)
	local off = long > I.HERE + 2
	if how == "goal" and (long <= I.HERE and long < dist(x, y, ex, ey) + 0.5 or P.direct and (not off or long <= I.WORK
		and type(P.from) == "table" and P.from.k == "do" and not (NR.round and NR.round.count and NR.round.count()))) then
		P.tx, P.hi, P.rise, P.direct, P.pt, P.gx, P.gy = nil, nil, nil, true, t, ex, ey
		-- nothing comes of being here: you are on another floor, if that is as likely; or it is on another, if it can be
		P.here = (P.here or 0) + ((off or InCombatLockdown and InCombatLockdown()) and 0 or min(t - (P.hereAt or t), 1))      -- (nil still when you got here in a fight)
		P.hereAt = t
		I.seen(i2, p2, P.here)
		if P.here >= R.PATIENT and not P.settled then
			P.here = 0
			if (P.moved or 0) < 1 and I.doubt(S) then
				P.moved = (P.moved or 0) + 1
				P.stay = { x, y, t + R.SHOWN, i, p }
				return false
			end
			if I.vain(i2, p2) then P.known, P.stay = "work", { x, y, t + R.SHOWN, i, p, i2 * 8192 + p2 } end
		end
		return nil
	end
	P.hereAt, P.here, P.direct, P.led = nil, 0, false, true
	local tx, ty = aim(x, y)
	P.tx, P.ty, P.rise, P.lift = tx, ty, rise, lift
	P.rest = max(0, long + past - dist(x, y, tx, ty))
	return tx, ty, P.rest, lift
end
-- On a lift that takes you to stop s: where the way goes on up (or down) there, as if you were there already. -> s, where to
-- point, the yards past that
local function beyond(F, C, s, x, y, past)
	gn, middle = 0, false
	-- (stepping off there already: on from where that is)
	local i2, p2 = nil, nil
	for k = 1, T.n do if GI[k] ~= OUT and GF[k] == 0 and abs(GZ[k] - s[1]) < 4 then i2, p2 = GI[k], GP[k] end end
	if i2 and I.left(F, i2, p2) < huge then ahead(F, i2, p2, nil, x, y)
	else
		if not aboard(C, s[4], s[5], 0) then gate(s[4], s[5], s[4], s[5]) end
		ahead(F, s[2], s[3], nil, s[4], s[5])
	end
	taut(x, y)
	local tx, ty = aim(x, y)
	return s, tx, ty, max(0, past - dist(s[4], s[5], tx, ty))
end
-- At lift C, which takes you on from piece p of building i: its middle, until you stand on it, then the way beyond.
function I.onto(F, C, how, n, i, p, x, y, past)
	local l = how == "ride" and house(i).links[p]
	local s
	for k = 6, #C do if l and C[k][2] == l[n + 1] and C[k][3] == l[n + 2] or not l and C[k][2] == OUT then s = C[k] end end
	if not s or not (T.ride and T.ride.C == C) then return s, C[1], C[2], past end      -- (T.ride: until you are a yard off it again)
	if s[2] == OUT then
		local lx, ly, _, _, _, h = E.carry(F, n)
		local _, nx, ny = nil, nil, nil
		if h then _, nx, ny = E.ahead(F, h, lx, ly) end
		return s, nx or lx, ny or ly, past
	end
	return beyond(F, C, s, x, y, past)
end
-- The same from the open land, at the lift by (fx, fy). -> where to point, how far up it takes you; nil: none whose stops are known
function I.upon(F, fx, fy, x, y)
	local C = F.Q and carBy(fx, fy, 6)
	local s, low, z = nil, huge, 0
	for k = 6, C and #C or 0 do
		local q = C[k]
		local c = q[2] ~= OUT and I.left(F, q[2], q[3]) or huge
		if q[2] == OUT then z = q[1] elseif c < low then s, low = q, c end      -- (a ride costs the same to each: off where the least is left)
	end
	if not s then return nil end
	if not (T.ride and T.ride.C == C) then return C[1], C[2], s[1] - z end
	T.ride.to = s
	local _, tx, ty = beyond(F, C, s, x, y, 0)
	return tx, ty, s[1] - z
end

I.ROUND_ABOUT, I.SPOT = 24, 9      -- yards run without getting so many yards away from where you were, nor nearer along the way: round and round on one spot
-- Round and round on one spot: a good stretch run, and you are where you were, no nearer along the way. Whichever way you
-- face and whatever floor you are taken to be on meanwhile (in by the door and out again, each look another arrow: the
-- seconds counted in pushed() began anew every time, and it went on for good). -> true once each time round, and "again"
-- every other time: to think of another floor was no help there, it is the way on that isn't what the map says
function I.rounds(P, x, y)
	local ox, oy = P.lx, P.ly
	P.lx, P.ly = x, y
	local left = P.tx and P.rest and P.rest + dist(x, y, P.tx, P.ty)
	if not P.cx or not left or P.direct or P.board or dist(x, y, P.cx, P.cy) > I.SPOT or left < P.cleft - 4 or InCombatLockdown and InCombatLockdown() then
		P.cx, P.cy, P.cleft, P.crun = x, y, left or huge, 0
		return false
	end
	local m = dist(x, y, ox, oy)
	if m < 5 and (x - ox) * (P.tx - ox) + (y - oy) * (P.ty - oy) > 0 then P.crun = P.crun + m end      -- (only what you ran the arrow's way: you may have your own business there)
	if P.crun < I.ROUND_ABOUT then return false end
	P.crun = 0
	local t = now()
	local more = P.ct and t - P.ct < NR.roads.AGAIN and dist(x, y, P.cox, P.coy) < 2 * I.SPOT and P.cn ~= "again"
	P.ct, P.cox, P.coy, P.cn = t, x, y, more and "again" or true
	return P.cn
end

-- From outside, at (x, y), in by door k of window F: where to point, the yards past it. The spot before the door comes first,
-- unless you stand before it already.
function I.through(P, F, k, x, y)
	local Q = F.Q
	local i, d = Q.di[k], Q.dd[k]
	local B = house(i)
	local dx, dy, dz, ux, uy, half, p, _, ox, oy = door(B, d)
	local along, across = (x - dx) * ux + (y - dy) * uy, abs((y - dy) * ux - (x - dx) * uy)
	gn, middle = 0, now() < (P.mids or 0)
	if not (along > -1 and across <= half + max(0, along) * 0.8) then gate(ox, oy, ox, oy, dz) end
	gate(dx + uy * half, dy - ux * half, dx - uy * half, dy + ux * half, dz, DOOR - d)      -- (seen from outside: left is where, looking out, right is)
	local past = 0
	local M = Q.shut and Q.shut[d] and E.walk() and E.walk().near or F
	if I.left(M, i, p) < huge and dist(x, y, dx, dy) < I.SIGHT then
		local how, n, i2, p2, ex, ey = ahead(M, i, p, nil, dx, dy)
		if how == "door" then local _, _, yd = outside(P, M, i2, n, ex, ey) past = yd
		elseif how == "far" then past = I.rest(M, i2, p2, ex, ey)
		elseif how == "way" then past = web.Y[n] or 0
		elseif how == "ride" then local l = house(i2).links[p2] past = I.rest(M, l[n + 1], l[n + 2], l[n + 7], l[n + 8]) end
	else past = I.yards(F, k) end
	local long = taut(x, y)
	local tx, ty = aim(x, y)
	P.key, P.kx, P.ky = DOOR - d, dx, dy
	return tx, ty, max(0, long + past - dist(x, y, tx, ty)), climb(x, y, dz)
end
-- On the step of a door, where the ground's square is the house's own: the square before that door, and the spot there.
function I.step(F, S, x, y)
	local Q, L = F.Q, F.L
	if not Q then return nil end
	around(x, y)
	doors(x, y)
	local cx, cy = E.cellOf(L, x, y)
	local b = T.b
	local h = b > 0 and GI[b] == OUT and GZ[b] or nil
	local best, low, bx, by
	for j = 1, dn do
		local ax, ay = x - DX[j], y - DY[j]
		if DL[j] < 7 and abs(ax) < 16 and abs(ay) < 16 then
			local along, across = ax * DU[j] + ay * DV[j], abs(ay * DU[j] - ax * DV[j])
			local far = (DOX[j] - DX[j]) * DU[j] + (DOY[j] - DY[j]) * DV[j]
			if along > -1.5 and along < far + 2 and across < DW[j] + 3 and (not h or apart(h, sill(j), 256 * L.up) < 5) then
				local gx, gy = E.cellOf(L, DOX[j], DOY[j])
				local a = E.numberAt(F, gx, gy, DL[j])
				if a and F.D[a] < huge and (not low or across < low) then best, low, bx, by = a, across, DOX[j], DOY[j] end
			end
		end
	end
	return best, bx, by
end
-- From (x, y) by the spot (vx, vy) to (tx, ty): where to point
function I.turn(x, y, vx, vy, tx, ty)
	local d = dist(x, y, vx, vy)
	if d >= I.LEAST then return vx, vy end
	local e = dist(vx, vy, tx, ty)
	local t = e > 0 and min(1, (I.LEAST - d) / e) or 0
	if (tx - vx) * (vx - x) + (ty - vy) * (vy - y) > 0.94 * d * e then return tx, ty end      -- (straight on)
	return vx + t * (tx - vx), vy + t * (ty - vy)
end

-- --- the net ---------------------------------------------------------------------------------------------------------------

-- Running the arrow's way, and nothing comes of it? Whoever is led right comes nearer with every step, or over ground not seen on
-- this try (a way round). Neither for so many yards of running, in a circle, at a wall or about the place itself: what these maps
-- say is wrong here, and Roads.lua puts them aside.
I.NET, I.NETS, I.NEARER, I.PATCH, I.ASTRAY = 450, 200, 12, 16, 40      -- (so many yards for nothing, and how many later on; that is nearer; a patch of ground; off on a way of your own)
-- And places where that is known already, from walking to every one of them: put aside there from the first yard on. Continent, north,
-- west, and for some: only for who sets out from farther off than so many yards (from nearby the maps know better).
I.WRONG = {
	{ 1, -4350, 2431 },                     -- (the boat to Feathermoon: no doorway onto the pier of the Forgotten Coast)
	{ 0, -1086, -553 },                     -- (the boats from Southshore: no boards on the pier)
	{ 1, 6587, 768 },                       -- (the boat to Rut'theran: round and round in the big house of Auberdine, for whoever comes from the east)
	{ 0, 257, 274 },                        -- (the innkeeper of Dalaran: twenty yards short of her, for whoever comes from the north)
	{ 1, 338, -4691, 90 },                  -- (the innkeeper of Razor Hill: up and down the slope behind the inn, for whoever comes from the hills)
}
local function fresh(P, left)
	for k in pairs(P.been) do P.been[k] = nil end
	P.vain, P.least, P.offx = 0, left, nil
end
function I.vainly(P, x, y, sx, sy, yd, kind)
	if P.wrong == nil then
		P.wrong = false
		for _, w in ipairs(I.WRONG) do
			if w[1] == P.c and dist(w[2], w[3], P.ax, P.ay) < 12 and dist(x, y, P.ax, P.ay) > (w[4] or 0) then P.wrong = true end
		end
	end
	if P.wrong then return NR.inside and true or false end
	local t, W = now(), E.walk()
	local dt = t - (P.nt or t)
	if P.nt and dt < 0.03 then return false end             -- (looked at twice in one frame)
	P.nt = t
	local here = not sx and P.direct and not P.settled
	if here then sx, sy, yd = P.gx or P.x, P.gx and P.gy or P.y, 0 end
	if dt > 0.7 or not sx or kind or P.known ~= "ready" or InCombatLockdown and InCombatLockdown() then return false end
	local Q = W and W.field and W.field.Q
	if NR.inside and not (P.S.i or Q and Q.nn > 0) then fresh(P, huge) return false end      -- (no house far and wide)
	local d, k = dist(x, y, sx, sy), floor(x / I.PATCH) * 4096 + floor(y / I.PATCH)
	if d + yd < P.least - I.NEARER then fresh(P, d + yd) end
	if not P.been[k] then P.been[k], P.vain = true, max(0, P.vain - 1.5 * I.PATCH) end
	local v, f = NR.roads.legs()
	if v <= 2 or not f or here and d < I.LEAST + 1 then return false end      -- (at the place itself one runs round and round for other reasons: waiting for somebody, say)
	local m = here and v * dt / 2 or v * dt                 -- (and about it, too)
	if d < I.LEAST + 1 or (sx - x) * cos(f) + (sy - y) * sin(f) > 0.5 * d then P.vain, P.offx = P.vain + m, nil      -- (right before you: whichever way you turn there)
	else                                                    -- (another way than the arrow's: looking about, or off to do something else)
		P.vain = max(0, P.vain - m)
		if not P.offx then P.offx, P.offy = x, y
		elseif dist(x, y, P.offx, P.offy) > I.ASTRAY then fresh(P, huge) end
	end
	-- (with the maps: so long that who gets there late still does; then without them; and then each of the two a longer try)
	if P.vain <= (P.try == 1 and I.NET or I.NETS * ceil(P.try / 2)) then return false end
	triedx = nil                                            -- (then "not on that floor" was no news either: see I.goal)
	return true
end

-- --- clearing up -----------------------------------------------------------------------------------------------------------

-- Too many shapes open: those longest unused go, until there is room again.
function I.trim()
	while held > I.KEEP * 0.75 do
		local old
		for k, K in pairs(sheets) do if not old or (K.used or 0) < (sheets[old].used or 0) then old = k end end
		if not old or (sheets[old].used or 0) > uses - 50 then return end
		held = held - sheets[old].size
		for i, B in pairs(houses) do if B.K == sheets[old] then houses[i] = nil end end
		sheets[old] = nil
	end
end
function I.clear()
	sheets, houses, held, near.D, near.n, dD, dn = {}, {}, 0, nil, 0, nil, 0
	for _, h in ipairs({ H, H2, H3 }) do h.B = nil end
	rides, points, ups, stale, cars = {}, {}, {}, {}, {}
	bars, tills, nbars = {}, {}, 0                   -- (the other continent's buildings have the same numbers)
	I.lose()
end
-- All the working room back (the packed maps stay, as the ground's do).
function I.drop()
	I.clear()
	D = nil
end
-- (for the tests)
function I.held() return held, uses end
