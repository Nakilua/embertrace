-- Embertrace Pages (loaded on demand): the journey. The rest of this zone as a trip: each stop the road makes
-- from here on, what you do there, and the walk between, with the route drawn as one lit
-- line through numbered diamonds so you can see where the day is going.
-- Behind the line lies the game's own map of the zone, asked for from the client by
-- map number (nothing of it is shipped). It fills the page's left and melts into the ground on
-- every side: it follows the stops listed beside it, or shows the whole zone, and the wheel and
-- a drag take it wherever you like. A client that won't hand the map over leaves the bare ground.
-- No gathering nodes.
-- A page of the road book: worked out when you open it and when the guide moves while
-- you are looking, never otherwise. Nothing runs per frame but a drag, while you drag.

local NR = _G.EmbertracePagesHost
if not NR or not NR.kit then return end
local G = NR.guide
local K, D = NR.kit, NR.dusk
local J = NR.journey

J.JOIN = 110          -- yards: steps this close together are one stop
J.MAX = 40            -- stops worked out at most
local ROW_H, DOTS = 63, 40

local nameOf = J.nameOf

-- The stops ahead, in the order planned:
--   { map, x, y, name, kind = whose name it is, first = step number, lv, accept, turnin, job, steps, yards, secs,
--     work = its first job's step number }
-- yards and secs are the walk from the stop before (from you, for the first). A step
-- with no spot of its own (work out in the field) counts toward the stop before it.
function J.stops()
	local out, route = {}, G.route
	if not route then return out, 0 end
	local T = NR.travel
	local seq = G.plan or G.identity(#route.steps)
	local order = {}
	if G.index and G.todo(G.index) then order[1] = G.index end
	for k = G.placeNow(), #seq do
		local j = seq[k]
		if j ~= G.index and G.todo(j) then order[#order + 1] = j end
	end
	if G.woven then table.insert(order, 1, 0) end      -- a hand-in the card has you on now is no step of the route: it leads all the same
	local here = T and T.here()
	local pc, px, py
	if here then pc, px, py = T.world(here[1], here[2], here[3]) end
	local speed = T and T.speed() or 7
	local total, stop = 0, nil
	for _, j in ipairs(order) do
		local s = j == 0 and G.woven or route.steps[j]
		local p = G.posOf(s)
		local c, wx, wy
		if p and T then c, wx, wy = T.world(p[1], p[2], p[3]) end
		local apart = stop and wx and stop.wx and c == stop.c and math.sqrt((wx - stop.wx) ^ 2 + (wy - stop.wy) ^ 2)
		if p and (not stop or not stop.wx or not apart or apart > J.JOIN) then
			if #out >= J.MAX then break end
			local yards
			if wx and px and c == pc then yards = math.sqrt((wx - px) ^ 2 + (wy - py) ^ 2) end
			stop = { map = p[1], x = p[2], y = p[3], c = c, wx = wx, wy = wy, first = j, lv = s.lv,
				accept = 0, turnin = 0, job = 0, steps = 0, yards = yards, secs = yards and (T.onFoot and T.onFoot(p[1], yards) or yards) / speed or nil }
			out[#out + 1] = stop
			if yards then total = total + stop.secs end
			if wx then pc, px, py = c, wx, wy end
		elseif not stop then
			-- work with no spot before the first stop: a stop of its own, wherever you are
			stop = { first = j, lv = s.lv, accept = 0, turnin = 0, job = 0, steps = 0 }
			out[#out + 1] = stop
		end
		if stop.steps == 0 then stop.name, stop.kind = nameOf(s) end
		stop.steps = stop.steps + 1
		if s.k == "accept" then stop.accept = stop.accept + 1
		elseif s.k == "turnin" then stop.turnin = stop.turnin + 1
		else
			stop.job = stop.job + 1
			stop.work = stop.work or j
		end
		if s.lv and (not stop.lv or s.lv > stop.lv) then stop.lv = s.lv end
	end
	return out, total
end

-- A stop's mark wears the step number the card and the maps say there, never its place in this list.
--
function J.number(stop)
	local route = G.route
	if not route then return "" end
	if stop.first == 0 then                          -- the hand-in alone: the game's sign for one. With the card's step on the same spot, the number
		return stop.steps == 1 and "?" or route.rank and route.rank[G.index] or G.index
	end
	return route.rank and route.rank[stop.first] or stop.first
end

-- "2 pickups, 1 hand-in, 3 jobs"
function J.what(stop)
	local parts = {}
	local function add(n, one, many) if n > 0 then parts[#parts + 1] = ("%d %s"):format(n, n == 1 and one or many) end end
	add(stop.turnin, "hand-in", "hand-ins")
	add(stop.accept, "pickup", "pickups")
	add(stop.job, "job", "jobs")
	return table.concat(parts, ", ")
end

-- What the stop is about, in a few words after its count: "collect Flayed Demon Skin", or its quest.
local DO = { kill = "kill ", collect = "collect ", use = "use " }
function J.hint(stop)
	local steps = G.route and G.route.steps
	local s = stop.first == 0 and G.woven or steps and steps[stop.work or stop.first]
	if not s then return "" end
	local quest, what = NR.window.split(s)
	if s.k == "note" then return "" end
	if not stop.work then return stop.kind == "who" and quest or "" end
	what = (what or ""):match("^([^,]+)") or ""
	if what == "" or what == stop.name or what:find("not recorded") then return "" end
	return (what:find("^%l") and "" or DO[s.work or ""] or "") .. what
end

function J.walk(secs)
	if not secs then return "" end
	if secs < 45 then return "under 1 min" end
	local m = math.floor(secs / 60 + 0.5)
	if m >= 60 then return ("%dh %02dm"):format(math.floor(m / 60), m % 60) end
	return ("%d min"):format(math.max(1, m))
end

-- ---------------------------------------------------------------- the page
local stops, total = {}, 0
local marks, hits, tags, lines, nline = {}, {}, {}, {}, 0
local stage, chart, over, plate, list, you, spot, hot, thePage
local mapW, mapH, side, sideX = 400, 300, 320, 420
local picked        -- the stop you picked in the list, by its first step's number
local trip          -- the arrow's side trip, when it was sent from here
-- What the map shows: "near" follows the stops listed beside it, "zone" is the whole zone,
-- "free" is wherever you dragged or zoomed it.
local mode = "near"
local free = { x = 50, y = 50, span = 100 }       -- the spot in the middle, and how much of the zone's width shows
local look          -- { map, x, y }: a spot another page asked to see
J.SPAN = 22         -- the least of the zone the map shows by itself, in map percent
J.SPAN_MIN = 10     -- and the closest the wheel takes it
J.art = { used = 0 }   -- what the client handed over for the zone showing: .list of tiles, .used in sight

-- The road on the map is one road, not a rainbow.
-- The leg you are walking now burns in the look's own
-- accent; the rest are one lit line that fades the further ahead it is, so the eye reads now,
-- next, later. Every colour is the look's own, so on paper the road is ink.
function J.leg(k, skin)
	skin = skin or NR.skin()
	return k == 1 and skin.accent or skin.lit
end
-- How strongly leg k is drawn when `vis` stops are listed: the leg now in full, then each a
-- little fainter, never under a half.
function J.strength(k, vis)
	if k <= 1 then return 1 end
	return math.max(0.5, 0.95 - 0.4 * (k - 2) / math.max(1, (vis or 8) - 2))
end

-- Which map the page is showing: the spot you were sent to look at, else the guide's zone,
-- else wherever you stand.
local function zoneNow()
	if look then return look[1] end
	if G.route and G.route.zone then return G.route.zone end
	local at = NR.travel and NR.travel.here()
	return at and at[1] or nil
end

-- The game's maps are dark pictures. On a light page what is drawn over one takes a pale cut of its own colour
-- and a dark edge, so it reads there as it does on a dark page.
local WHITE, BLACK = { 1, 1, 1 }, { 0.05, 0.03, 0.02 }
local function onMap(c, skin) return skin.light and D.mix(c, WHITE, 0.74) or c end
J.onMap = onMap

-- ---------------------------------------------------------------- the ground a map lies in
-- One picture holds both shades, left to right along its head and downward at its right: left, right, top, foot
local CUT = { { 0, 168 / 256, 8 / 512, 200 / 512 }, { 168 / 256, 0, 8 / 512, 200 / 512 }, { 180 / 256, 250 / 256, 492 / 512, 246 / 512 }, { 180 / 256, 250 / 256, 246 / 512, 492 / 512 } }
-- A map with no box round it: the client's picture (chart), the ground melting in over the page's four sides
-- (veil) and over the zone's own four edges where they lie inside the page (ends), and a layer over all that for
-- what is drawn on it (over). The page's title and note lie on it.
function J.canvas(page)
	local Bk = NR.book
	local st = CreateFrame("Frame", nil, page)
	st:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -1)
	st.chart = K.chart(st)
	local o = CreateFrame("Frame", nil, st)
	st.over = o
	o:SetAllPoints()
	o:SetFrameLevel((st.chart:GetFrameLevel() or 1) + 4)
	local function shade(i, sub)
		local v, c = o:CreateTexture(nil, "BACKGROUND", nil, sub), CUT[i]
		v:SetTexture(D.ART .. "side")
		v:SetTexCoord(c[1], c[2], c[3], c[4])
		return v
	end
	st.veil, st.ends = {}, {}
	for i, at in ipairs({ "LEFT", "RIGHT", "TOP", "BOTTOM" }) do
		st.veil[i] = shade(i, 2)
		st.veil[i]:SetPoint(at)
	end
	for i, at in ipairs({ { "TOPLEFT", "TOPRIGHT", 3 }, { "BOTTOMLEFT", "BOTTOMRIGHT", 4 }, { "TOPLEFT", "BOTTOMLEFT", 1 }, { "TOPRIGHT", "BOTTOMRIGHT", 2 } }) do
		local e = shade(at[3], 1)
		e:SetPoint(at[1], st.chart, at[1]) e:SetPoint(at[2], st.chart, at[2])
		if i < 3 then e:SetHeight(64) else e:SetWidth(64) end
		e:Hide()
		st.ends[i] = e
	end
	page.title:SetParent(o) page.note:SetParent(o)
	page.title:ClearAllPoints() page.note:ClearAllPoints()
	page.title:SetPoint("LEFT", page, "TOPLEFT", Bk.PAD, -44)
	page.title:SetWordWrap(false)
	page.note:SetPoint("TOPLEFT", page, "TOPLEFT", Bk.PAD, Bk.NOTE_Y)
	page.note:SetWordWrap(true)
	if page.note.SetMaxLines then page.note:SetMaxLines(2) end
	return st
end
function J.size(st, w, h)
	st.w, st.h = w, h
	st:SetSize(w, h)
	local v = st.veil
	v[1]:SetSize(74, h) v[2]:SetSize(104, h)
	local more = NR.skin().light and 1.35 or 1          -- dark words over a dark picture want more of the page behind them
	v[3]:SetSize(w, 150 * more) v[4]:SetSize(w, 104 * more)
end
-- The page is a hair lighter at its head than at its foot; `up` is how far up it the canvas ends (0 to 1).
function J.tint(st, skin, up)
	local g = skin.ground
	local top = g
	g = D.mix(g, top, up or 0)
	for i = 1, 4 do
		local v = st.veil[i]
		if i < 3 then D.fade(v, "VERTICAL", g, 1, top, 1) else K.paint(v, i == 3 and top or g, 1) end
		K.paint(st.ends[i], D.mix(top, g, 0.5), 1)
	end
end

-- ---------------------------------------------------------------- where the map is aimed
-- The map lies behind the title and runs out under the figures, so what matters is kept inside the
-- clear part of it: L, T, R, B in units from the map's top left.
local L, T, R, B = 44, 128, 330, 216
-- the view now: where the zone's own top left lies, and the units to one percent of it, across and down
local cam = { x = 0, y = 0, ux = 1, uy = 1 }
local function pt(x, y) return cam.x + x * cam.ux, cam.y + y * cam.uy end

-- Aims the map: (x, y) in map percent in the middle of the clear part, `span` percent of the zone across.
-- With no more said (a drag, the wheel) the zone never leaves the clear part bare where it could fill it. Given
-- the ends of what must be seen (x0..x1, y0..y1) it fills the whole page as far as those stay in the clear part.
-- Where the zone ends inside the page it melts away.
local function aim(x, y, span, x0, x1, y0, y1)
	local ux = mapW / span
	local uy = ux * (chart.mh or 668) / (chart.mw or 1002)
	local function keep(at, u, lo, hi, page, a, b)
		local size, mid = 100 * u, (lo + hi) / 2
		if size <= hi - lo then return mid - size / 2 end
		if not a or size < page then return math.min(lo, math.max(hi - size, mid - at * u)) end
		return math.max(lo - a * u, math.min(hi - b * u, math.min(0, math.max(page - size, mid - at * u))))
	end
	cam.ux, cam.uy = ux, uy
	cam.x = keep(x, ux, L, R, mapW, x0, x1)
	cam.y = keep(y, uy, T, B, mapH, y0, y1)
	free.x, free.y, free.span = ((L + R) / 2 - cam.x) / ux, ((T + B) / 2 - cam.y) / uy, span
end

-- the picked stop: the first one until you pick another
local function current()
	for k, s in ipairs(stops) do if s.first == picked then return s, k end end
	return stops[1], 1
end
local function aimNow(zone, at)
	if mode == "free" then return aim(free.x, free.y, free.span) end
	if mode == "zone" then return aim(50, 50, 100) end
	-- The stops ahead, in order, for as long as the map can hold them and still fill the page; the picked one
	-- before all others. The rest is a drag away, and "Whole zone" shows it all.
	local shape = (chart.mw or 1002) / (chart.mh or 668)
	local full = 100 * math.min(1, mapW / (shape * mapH))
	local x0, x1, y0, y1, span
	local function take(x, y)
		local a, b, c, d = math.min(x0 or x, x), math.max(x1 or x, x), math.min(y0 or y, y), math.max(y1 or y, y)
		local need = math.max((b - a) * mapW / (R - L), (d - c) / shape * mapW / (B - T), J.SPAN)
		if span and need > full then return false end
		x0, x1, y0, y1, span = a, b, c, d, need
		return true
	end
	local from, vis = list.offset, list:visible()
	local on = current()
	if on and on.map == zone and on.x then take(on.x, on.y) end
	if at and at[1] == zone and from == 0 and (not on or on == stops[1]) then take(at[2], at[3]) end
	for k = from + 1, math.min(from + vis, DOTS) do
		local s = stops[k]
		if s and s.map == zone and s.x and not take(s.x, s.y) then break end
	end
	if not span then return aim(50, 50, 100) end
	aim((x0 + x1) / 2, (y0 + y1) / 2, math.min(100, math.max(span, math.min(full, span * 1.15))), x0, x1, y0, y1)
end

-- How much of the route shows at a spot on the page: all of it in the clear part, none under the title or
-- the figures, melting with the map between.
local function melt(x, y)
	return math.max(0, math.min(1, (x - 8) / 24, (mapW - 14 - x) / 34, (y - T + 34) / 26, (mapH - 58 - y) / 24))
end

-- Lays the zone's picture on a canvas where `at` says (x, y, ux, uy: see cam) and melts its edges where they fall
-- inside the page. The rare book's map is laid the same way.
function J.lay(st, at, zone, skin, k)
	local whole = math.floor
	local c, W, H = st.chart, st.w, st.h
	-- (a unit inside the shades on every side, so no hair of it is left bare)
	local x0, x1 = whole(math.max(1, at.x) + 0.5), whole(math.min(W - 1, at.x + 100 * at.ux) + 0.5)
	local y0, y1 = whole(math.max(1, at.y) + 0.5), whole(math.min(H - 1, at.y + 100 * at.uy) + 0.5)
	local w, h = math.max(1, x1 - x0), math.max(1, y1 - y0)
	c:ClearAllPoints()
	c:SetPoint("TOPLEFT", st, "TOPLEFT", x0, -y0)
	c:SetSize(w, h)
	k = k or 1
	local r, g, b = 0.86 * k, 0.81 * k, 0.75 * k          -- held back, so what is drawn over it reads
	if skin.light then r, g, b = 1, 0.97, 0.9 end
	local mapped = c:view(zone, ((x0 + x1) / 2 - at.x) / at.ux, ((y0 + y1) / 2 - at.y) / at.uy, w / at.ux, w, h, r, g, b) and c.used > 0
	for i, on in ipairs({ y0 > 1, y1 < H - 1, x0 > 1, x1 < W - 1 }) do st.ends[i]:SetShown(mapped and on) end
	return mapped
end

-- ---------------------------------------------------------------- the route on it
local function seg(sub, x0, y0, x1, y1, w, c, a)
	nline = nline + 1
	local l = lines[nline]
	if not l then
		if not over.CreateLine then nline = nline - 1 return end
		l = over:CreateLine(nil, "BORDER")
		lines[nline] = l
	end
	l:SetDrawLayer("BORDER", sub)
	l:SetStartPoint("TOPLEFT", over, x0, -y0)
	l:SetEndPoint("TOPLEFT", over, x1, -y1)
	l:SetThickness(w)
	l:SetColorTexture(c[1], c[2], c[3], a)
	l:Show()
end

-- which way it goes: two short strokes
local function chevron(x, y, dx, dy, c, a)
	local d = math.max(0.01, math.sqrt(dx * dx + dy * dy))
	dx, dy = dx / d, dy / d
	for i = -1, 1, 2 do
		seg(5, x - 2.8 * dx - i * 3.8 * dy, y - 2.8 * dy + i * 3.8 * dx, x + 2 * dx + i * 0.5 * dy, y + 2 * dy - i * 0.5 * dx, 1.8, c, a)
	end
end

local WAY = {}         -- points along the legs drawn, x and y by turns: the names keep off them
-- One leg as a soft curve: from (x0, y0) leaving along (ax, ay) to (x1, y1) arriving along (bx, by), stopping
-- short of the marks at its ends (r0, r1).
local function leg(x0, y0, x1, y1, ax, ay, bx, by, r0, r1, now, strong, skin)
	local len = math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2)
	local s0 = r0 / math.max(1, math.sqrt(ax * ax + ay * ay))
	local s1 = 1 - r1 / math.max(1, math.sqrt(bx * bx + by * by))
	if len < r0 + r1 + 3 or s1 - s0 < 0.05 then return end
	local n = math.max(3, math.min(90, math.ceil(len / 14)))        -- (short pieces, so a leg to far off ends where the page does)
	local arrows = len < 52 and 0 or math.max(1, math.min(3, math.floor(len / 88 + 0.5)))
	if now and len < 88 then arrows = 0 end
	local px, py
	local next_ = 1
	for i = 0, n do
		local s = s0 + (s1 - s0) * i / n
		local s2, s3 = s * s, s * s * s
		local h1, h2, h3, h4 = 2 * s3 - 3 * s2 + 1, s3 - 2 * s2 + s, 3 * s2 - 2 * s3, s3 - s2
		local x, y = h1 * x0 + h2 * ax + h3 * x1 + h4 * bx, h1 * y0 + h2 * ay + h3 * y1 + h4 * by
		if px then
			local a = math.min(melt(px, py), melt((px + x) / 2, (py + y) / 2), melt(x, y)) * strong
			if a > 0.02 then
				local c = onMap(J.leg(2, skin), skin)
				if now then c = D.mix(D.mix(skin.deep, skin.accent, 0.6), c, (i - 0.5) / n) end
				seg(1, px + 0.6, py + 1, x + 0.6, y + 1, now and 6 or 5.2, skin.light and BLACK or skin.ground, 0.62 * a)
				if now then seg(2, px, py, x, y, 9, skin.accent, 0.16 * a) end
				seg(3, px, py, x, y, now and 5 or 4, skin.accent, (now and 0.34 or 0.22) * a)
				local ox, oy = (x - px) / 40, (y - py) / 40          -- a hair of overlap, so no joint shows
				seg(4, px - ox, py - oy, x + ox, y + oy, now and 3 or 2, c, a)
				WAY[#WAY + 1] = x
				WAY[#WAY + 1] = y
			end
			if next_ <= arrows and i >= n * next_ / (arrows + 1) then
				next_ = next_ + 1
				if a > 0.3 then chevron(x, y, x - px, y - py, onMap(skin.lit, skin), a) end
			end
		end
		px, py = x, y
	end
end

-- A stop's diamond with its number: dark with a lit edge, warmer under the pointer, and the one you are walking
-- to now alight. The map and the list draw the same one.
local function stopMark(parent, size)
	local m = { size = size, lamp = D.mark(parent, "bead", size * 2.6, "ARTWORK", 1), gem = D.mark(parent, "gem", size, "ARTWORK", 2),
		rim = D.mark(parent, "rim", size, "ARTWORK", 3), num = K.text(parent, "bold", "OVERLAY", "CENTER") }
	m.lamp:SetTexture(D.ART .. "glow")
	m.lamp:SetTexCoord(0, 1, 0, 1)
	m.lamp:SetPoint("CENTER", m.gem, "CENTER")
	m.rim:SetPoint("CENTER", m.gem, "CENTER")
	m.num:SetPoint("CENTER", m.gem, "CENTER", 0, 0)
	function m:draw(n, now, lit, skin, a)
		local long = type(n) == "number" and n >= 100        -- three figures: a wider diamond and smaller ones, inside its edge
		local size = long and self.size >= 20 and self.size + 6 or self.size
		self.gem:SetSize(size, size) self.rim:SetSize(size, size)
		K.paint(self.gem, now and skin.warm or lit and D.mix(skin.hollow, skin.accent, 0.2) or skin.hollow, a or 1)
		K.paint(self.rim, (now or lit) and skin.lit or D.mix(skin.goal, skin.lit, 0.4), a or 1)
		K.paint(self.lamp, skin.accent, skin.light and 0.5 or 1)
		local f = K.typeOf("bold", skin)                     -- every time: a new look sets the font back
		K.setFont(self.num, f[1], long and f[2] - 3 or f[2])
		self.num:SetText(n)
		K.ink(self.num, now and skin.sign or skin.text, a or 1)
		self.num:SetShadowColor(0, 0, 0, 0)
		self.gem:Show() self.rim:Show() self.num:Show() self.lamp:SetShown(now and true or false)
	end
	function m:hide() self.gem:Hide() self.rim:Hide() self.num:Hide() self.lamp:Hide() end
	return m
end

-- A name on the map, on a breath of the ground so it reads over anything: the side of its mark that covers
-- no other mark or name and least of the route; none if every side is taken (the list has it).
local ntag, BOX = 0, {}
local function clash(x0, y0, x1, y1)
	local n = 0
	for i = 1, #BOX, 4 do
		if BOX[i] < x1 and BOX[i + 2] > x0 and BOX[i + 1] < y1 and BOX[i + 3] > y0 then n = n + 50 end
	end
	for i = 1, #WAY, 2 do
		if WAY[i] > x0 - 4 and WAY[i] < x1 + 4 and WAY[i + 1] > y0 and WAY[i + 1] < y1 then n = n + 4 end
	end
	return n
end
local function box(x0, y0, x1, y1)
	local n = #BOX
	BOX[n + 1], BOX[n + 2], BOX[n + 3], BOX[n + 4] = x0, y0, x1, y1
end
local function name(X, Y, text, c, r, skin, leftFirst)
	ntag = ntag + 1
	local t = tags[ntag]
	if not t then
		t = { t = K.text(over, "body", "OVERLAY"), back = D.lamp(over, 60, 40, "ARTWORK", 0) }
		t.back:SetPoint("CENTER", t.t, "CENTER", 0, 0)
		tags[ntag] = t
	end
	t.t:SetText(text)
	local w = math.ceil(t.t:GetStringWidth() or 60)
	local best, bx, by
	for i = 1, 8 do
		local x, y = X + r, Y
		if (i == 2) ~= (leftFirst and i <= 2 or false) then x = X - r - w end
		if i > 2 then              -- over or under it: centred, else set to one side
			x = i < 5 and X - w / 2 or i < 7 and X - 14 or X - w + 14
			x, y = math.max(14, math.min(mapW - 40 - w, x)), i % 2 == 1 and Y - r - 6 or Y + r + 12
		end
		if x >= 12 and x + w <= mapW - 22 and y > T - 18 and y < mapH - 72 then
			local n = clash(x - 2, y - 9, x + w + 2, y + 9) + i * 0.1
			if n < 50 and (not best or n < best) then best, bx, by = n, x, y end
		end
	end
	if not best then t.t:Hide() t.back:Hide() return end
	box(bx - 2, by - 9, bx + w + 2, by + 9)
	t.t:ClearAllPoints()
	t.t:SetPoint("LEFT", over, "TOPLEFT", math.floor(bx + 0.5), -math.floor(by + 0.5))
	K.ink(t.t, c)                    -- (its own ink: the page lies under it, on a light one too)
	t.back:SetSize(w + (skin.light and 64 or 44), skin.light and 46 or 40)
	K.paint(t.back, skin.ground, skin.light and 0.95 or 0.62)
	t.t:Show() t.back:Show()
end

local PX, PY, PK = {}, {}, {}       -- the marks in sight, in the order walked: where, and which stop (0 is you)

-- Draws the map: the game's own picture of the zone, the route over it, you, and the spot
-- you were sent to see. Cheap enough to call on every move of a drag.
local function paintMap()
	if not stage then return end
	local skin = NR.skin()
	local zone = zoneNow()
	local at = NR.travel and NR.travel.here()
	aimNow(zone, at)
	local tall = chart.mh
	J.lay(stage, cam, zone, skin)
	if chart.mh ~= tall then aimNow(zone, at) J.lay(stage, cam, zone, skin) end          -- its first picture told its shape
	J.art.list, J.art.used = chart.list or nil, chart.used
	nline, ntag = 0, 0
	for i = #WAY, 1, -1 do WAY[i] = nil end
	for i = #BOX, 1, -1 do BOX[i] = nil end
	local from, vis = list.offset, list:visible()
	local n, shown = 0, 0
	local here = at and at[1] == zone
	if here then
		PX[0], PY[0] = pt(at[2], at[3])
		PK[0] = 0
	end
	-- the stop you are walking to now: the first one ahead with a spot on this map
	local nowK
	for k = 1, DOTS do
		local s = stops[k]
		if not s then break end
		if s.map == zone and s.x then
			nowK = nowK or k
			local listed = k > from and k <= from + vis          -- one of the rows showing beside the map
			shown = shown + 1
			if listed or mode ~= "near" or k == from + vis + 1 then
				local X, Y = pt(s.x, s.y)
				-- two stops on one spot stand side by side
				if listed then
					for i = 1, n do
						if (PX[i] - X) ^ 2 + (PY[i] - Y) ^ 2 < 22 ^ 2 and PK[i] > from then X = PX[i] + 30 Y = PY[i] end
					end
				end
				n = n + 1
				PX[n], PY[n], PK[n] = X, Y, k
			end
		end
	end
	J.nowK = nowK
	-- the legs: one soft line through them all. At a stop it runs halfway between the way in and the way out; at
	-- a sharp turn it comes in nearly straight and swings out, so out and back again part.
	local first = here and PK[1] == nowK and 0 or 1
	local function slope(i, len, coming)
		local ix, iy, ox, oy = PX[i] - PX[i - 1], PY[i] - PY[i - 1], PX[i + 1] - PX[i], PY[i + 1] - PY[i]
		local id, od = math.max(1, math.sqrt(ix * ix + iy * iy)), math.max(1, math.sqrt(ox * ox + oy * oy))
		ix, iy, ox, oy = ix / id, iy / id, ox / od, oy / od
		local x, y = ix + ox, iy + oy
		if ix * ox + iy * oy < 0 then
			local side = ix * oy - iy * ox < 0 and 1 or -1          -- a sharp turn: the way out opens wide of the way in
			if coming then x, y = ix, iy else x, y = ox - side * oy, oy + side * ox end
		end
		local d = math.max(0.01, math.sqrt(x * x + y * y))
		len = math.min(len * 1.15, 2.4 * (i == 1 and od or math.min(id, od)))          -- a short leg beside a long one is not swept wide
		return x / d * len, y / d * len
	end
	for i = first + 1, n do
		local x0, y0, x1, y1 = PX[i - 1], PY[i - 1], PX[i], PY[i]
		local dx, dy = x1 - x0, y1 - y0
		local len = math.sqrt(dx * dx + dy * dy)
		local ax, ay, bx, by
		if i - 1 > first then ax, ay = slope(i - 1, len) end
		if i < n then bx, by = slope(i, len, true) end
		-- the two ends of the route have no way before or after: they lie as the leg wants to
		ax, ay = ax or 1.5 * dx - 0.5 * (bx or dx), ay or 1.5 * dy - 0.5 * (by or dy)
		bx, by = bx or 1.5 * dx - 0.5 * ax, by or 1.5 * dy - 0.5 * ay
		local bow = ((ax - bx) * dy - (ay - by) * dx) / (len * len + 1)          -- no leg lies dead straight
		if math.abs(bow) < 0.5 then
			bow = (bow < 0.3 and -0.28 or 0.25) - bow / 2
			ax, ay, bx, by = ax + dy * bow, ay - dx * bow, bx - dy * bow, by + dx * bow
		end
		local k = PK[i]
		local listed = k > from and k <= from + vis
		local now = k == nowK and first == 0
		if now then                                -- the leg you walk: nearly straight, a shallow bow over it
			local up = dx < 0 and -0.4 or 0.4
			ax, ay, bx, by = dx + dy * up, dy - dx * up, dx - dy * up, dy + dx * up
		end
		if listed or now then
			-- the leg now is drawn full; the ones after it fade, so now, next and later read at a glance
			local strong = (now or hot == k) and 1 or J.strength(math.max(2, k - math.max(from, nowK) + 1), vis + 1)
			leg(x0, y0, x1, y1, ax, ay, bx, by, i - 1 == 0 and 13 or 16, 16, now, strong, skin)
		else
			-- the rest of the route, past the rows showing: one thin quiet line
			local m = math.min(melt(x0, y0), melt((x0 + x1) / 2, (y0 + y1) / 2), melt(x1, y1))
			if m > 0.02 then seg(1, x0, y0, x1, y1, 1.25, onMap(skin.lit, skin), 0.4 * m) end
		end
	end
	-- the stops themselves, each a door: over it, the row beside lights; a click reads its steps
	local nmark, nhit = 0, 0
	for i = 1, n do
		local k, X, Y = PK[i], PX[i], PY[i]
		local listed = k > from and k <= from + vis
		local a = melt(X, Y)
		-- (a stop past the rows showing hangs on its line, or it says nothing: not without the one before it in sight)
		if not listed and (i == 1 or melt(PX[i - 1], PY[i - 1]) <= 0.35) then a = 0 end
		if a > 0.35 then
			nmark = nmark + 1
			local m = marks[nmark]
			if not m then
				m = stopMark(over, 28)
				marks[nmark] = m
			end
			m.gem:ClearAllPoints()
			m.gem:SetPoint("CENTER", over, "TOPLEFT", X, -Y)
			m.size = not listed and 10 or hot == k and k ~= nowK and 32 or 28
			m:draw(listed and J.number(stops[k]) or "", k == nowK, hot == k, skin, a)
			if not listed then
				m.num:Hide() m.lamp:Hide()
				K.paint(m.gem, skin.goal, 0.8 * a)
				box(X - 6, Y - 6, X + 6, Y + 6)
			else
				box(X - 13, Y - 13, X + 13, Y + 13)
				nhit = nhit + 1
				local h = hits[nhit]
				if not h then
					h = CreateFrame("Button", nil, over)
					h:SetSize(30, 30)
					h.n = false
					h:SetScript("OnEnter", function(self) J.hover(self.n, self) end)
					h:SetScript("OnLeave", function() J.hover(nil) end)
					h:SetScript("OnClick", NR.timed(function(self) J.read(self.n) end))
					hits[nhit] = h
				end
				h.n = k
				h:ClearAllPoints()
				h:SetPoint("CENTER", over, "TOPLEFT", X, -Y)
				h:Show()
			end
		end
	end
	for i = nmark + 1, #marks do marks[i]:hide() end
	for i = nhit + 1, #hits do hits[i]:Hide() end
	for i = nline + 1, #lines do lines[i]:Hide() end
	-- you: the small arrow
	local mine = here and melt(PX[0], PY[0]) > 0.35
	you:SetShown(mine and true or false)
	if mine then
		you:ClearAllPoints()
		you:SetPoint("CENTER", over, "TOPLEFT", PX[0], -PY[0])
		K.paint(you, skin.light and WHITE or skin.text)
		box(PX[0] - 9, PY[0] - 11, PX[0] + 9, PY[0] + 11)
		name(PX[0], PY[0], "You", skin.text, 14, skin, n < 1 or PX[1] >= PX[0])
	end
	-- the names: the one you are walking to first, then down the list. The one under the pointer has its card.
	for i = 1, n do
		local k = PK[i]
		if k > from and k <= from + vis and k ~= hot and melt(PX[i], PY[i]) > 0.35 then
			name(PX[i], PY[i], stops[k].name, NR.wordInk(stops[k].kind or "quest", skin), 21, skin)
		end
	end
	for i = ntag + 1, #tags do tags[i].t:Hide() tags[i].back:Hide() end
	if look and look[1] == zone then
		local X, Y = pt(look[2], look[3])
		local on = melt(X, Y) > 0.1
		spot:ClearAllPoints()
		spot:SetPoint("CENTER", over, "TOPLEFT", X, -Y)
		K.paint(spot, skin.lit)
		K.paint(spot.disc, skin.hollow, 0.8)
		K.paint(spot.ring, skin.lit)
		K.paint(spot.glow, skin.accent, 0.7)
		spot:SetShown(on) spot.disc:SetShown(on) spot.ring:SetShown(on) spot.glow:SetShown(on)
	else
		spot:Hide() spot.disc:Hide() spot.ring:Hide() spot.glow:Hide()
	end
	K.ink(stage.empty, skin.sub)
	stage.empty:SetShown(shown == 0 and not look and #stops > 0)
end

-- ---------------------------------------------------------------- the card over a stop
-- Everything about the stop under the pointer, beside its mark: its name, what you do there, the walk, the
-- level, and what a click does.
local COUNT = { { "turnin", "hand", "hand-in", "hand-ins" }, { "accept", "pick", "pickup", "pickups" }, { "job", "take", "job", "jobs" } }
local function showPlate(n, s, owner)
	local skin = NR.skin()
	local p = plate
	if not p then
		p = CreateFrame("Frame", nil, over)
		plate = p
		p:SetFrameLevel((over:GetFrameLevel() or 1) + 6)
		p.name = K.text(p, "head")
		p.name:SetPoint("TOPLEFT", 14, -10)
		p.kinds = {}
		for i = 1, 3 do p.kinds[i] = { icon = D.mark(p, "take2", 17), t = K.text(p, "small") } end
		p.rows = {}
		for i = 1, 3 do
			p.rows[i] = K.text(p, "tiny")
			p.rows[i]:SetPoint("TOPLEFT", 14, -(43 + i * 19))
		end
	end
	D.body(p, skin, skin.hollow, skin.hollow)
	p.name:SetText(s.name)
	K.ink(p.name, NR.wordInk(s.kind or "quest", skin))
	local wide, x = p.name:GetStringWidth() or 80, 14
	for i, c in ipairs(COUNT) do
		local at, many = p.kinds[i], s[c[1]]
		at.icon:SetShown(many > 0) at.t:SetShown(many > 0)
		if many > 0 then
			local job = c[2] == "take" and G.route and G.route.steps[s.work or 0]
			D.stop(at.icon, job and job.work == "kill" and "fight" or c[2], skin, 17)
			at.icon:ClearAllPoints()
			at.icon:SetPoint("CENTER", p, "TOPLEFT", x + 8, -46)
			at.t:ClearAllPoints()
			at.t:SetPoint("LEFT", p, "TOPLEFT", x + 23, -46)
			at.t:SetText(("%d %s"):format(many, many == 1 and c[3] or c[4]))
			K.ink(at.t, skin.soft)
			x = x + 23 + (at.t:GetStringWidth() or 40) + 16
		end
	end
	wide = math.max(wide, x - 30)
	local r, k = p.rows, 0
	local function row(text)
		k = k + 1
		r[k]:SetText(text)
		K.ink(r[k], skin.sub)
		r[k]:Show()
		wide = math.max(wide, r[k]:GetStringWidth() or 0)
	end
	if s.yards then
		row(("%s yd from %s, %s%s"):format(BreakUpLargeNumbers and BreakUpLargeNumbers(math.floor(s.yards / 10 + 0.5) * 10) or math.floor(s.yards / 10 + 0.5) * 10,
			n == 1 and "you" or "the stop before", (s.secs or 0) < 45 and "" or "about ", J.walk(s.secs)))
	end
	if s.lv then row(("The route expects level %d here"):format(s.lv)) end
	local isRow = rawget(owner, "isRow")
	row(isRow and not J.isPicked(s) and "Click to pick it. Click again to read its steps." or "Click to read its steps.")
	for i = k + 1, 3 do r[i]:Hide() end
	local w, h = math.ceil(wide) + 30, 54 + k * 19 + 14
	p:SetSize(w, h)
	-- beside its mark on the map; with its mark out of sight, by its row
	local X, Y
	for i = 1, #hits do if hits[i]:IsShown() and hits[i].n == n then for j = 1, DOTS do if PK[j] == n then X, Y = PX[j], PY[j] break end end end end
	if X then
		local left = X + 20
		if left + w > mapW - 8 then left = X - 20 - w end
		if left < 8 then left = math.max(8, math.min(mapW - 8 - w, X - w / 2)) Y = Y + 26 end
		X = left
	else
		X, Y = mapW - 8 - w, 200
		local top, ot = owner.GetTop and owner:GetTop(), over.GetTop and over:GetTop()
		if top and ot then Y = ot - top + 4 end
	end
	p:ClearAllPoints()
	p:SetPoint("TOPLEFT", over, "TOPLEFT", math.floor(X + 0.5), -math.floor(math.max(8, math.min(mapH - 14 - h, Y - 4)) + 0.5))
	p:Show()
end

-- A row or a mark under the pointer: its leg stands out on the map, its row lights and its card opens.
function J.hover(n, owner)
	if hot == n then return end
	hot = n
	if list then list:draw() end
	paintMap()
	local s = n and stops[n]
	if s and owner then showPlate(n, s, owner) elseif plate then plate:Hide() end
end

-- ---------------------------------------------------------------- the picked stop
function J.isPicked(s) return s == (current()) end
function J.read(n)
	local s = n and stops[n]
	if s then NR.book.go("steps", s.first ~= 0 and s.first or G.index) end
end
function J.pick(n)
	local s = n and stops[n]
	if not s then return end
	if J.isPicked(s) then return J.read(n) end
	picked = s.first
	if thePage then NR.book.redraw() end
end
-- Is the arrow on this stop because you sent it there from here?
local function leading(s)
	local A = NR.arrow
	return trip ~= nil and A and A.trip == trip and trip.first == s.first
end
-- "Take me there": the arrow leaves the route for the picked stop, and goes back when asked again. The stop you
-- are walking to has the arrow already: the book steps out of the way.
function J.lead()
	local s, A = current(), NR.arrow
	if not (s and A and A.detour) then return end
	if leading(s) then trip = nil A.detour(nil) return end
	if s == stops[1] then
		trip = nil
		if not (NR.dungeon and NR.dungeon.toRoute and NR.dungeon.toRoute()) and A.trip then A.detour(nil) end
		return NR.book.close()
	end
	if not s.x then return end
	A.detour({ s.map, s.x, s.y }, s.name)
	trip = A.trip
	if trip then trip.first = s.first end
	NR.book.redraw()
end

-- ---------------------------------------------------------------- the list beside it
local function paintRow(r, s, n)
	local skin = NR.skin()
	r.n = n
	local lit, on = hot == n, J.isPicked(s)
	r.mark:draw(J.number(s), n == (J.nowK or 1), lit or on, skin)
	r.name:SetText(s.name)
	K.ink(r.name, NR.wordInk(s.kind or "quest", skin))
	local walk = s.secs and J.walk(s.secs) or (s.x and "another map" or "on the way")
	r.walk:SetText(s.secs and s.secs >= 45 and walk .. " walk" or walk)
	if skin.light then K.ink(r.walk, skin.text) else r.walk:SetTextColor(1, 1, 1) end
	-- the name in full comes first: then smaller words, then a shorter way to say how far
	r.name:ClearAllPoints()
	r.name:SetPoint("LEFT", r, "TOPLEFT", 50, -20)
	r.name:SetWordWrap(false)
	local room
	local function fits()
		room = math.floor((r:GetWidth() or side) - 50 - 14 - 10 - (r.walk:GetStringWidth() or 0))
		r.name:SetWidth(room)
		return select(2, K.shrink(r.name, room - 0.5, { "body", "small" }))
	end
	if not fits() then
		r.walk:SetText(s.secs and walk or s.x and "elsewhere" or "")
		if not fits() then                 -- the longest go on two lines, a little higher
			r.name:SetWordWrap(true)
			r.name:SetPoint("LEFT", r, "TOPLEFT", 50, -17)
		end
	end
	r.lv:SetText(s.lv and ("level " .. s.lv) or "")
	K.ink(r.lv, skin.sub)
	-- the count, and what it is about where the line has room for all of it
	local what, hint = J.what(s), J.hint(s)
	r.what:SetText(hint ~= "" and what .. NR.hex(skin.dim) .. ", " .. hint .. "|r" or what)
	K.ink(r.what, skin.sub)
	if hint ~= "" and (r.what:GetStringWidth() or 0) > side - 36 - 12 - (r.lv:GetStringWidth() or 40) then r.what:SetText(what) end
	r.wash:SetShown(lit or on)
	D.fade(r.wash, "HORIZONTAL", skin.accent, on and 0.22 or 0.11, skin.accent, 0)
end

local function makeRow(r)
	r.n = false
	r.isRow = true
	r.wash = K.flat(r, "BACKGROUND", 1)
	r.wash:SetPoint("TOPLEFT") r.wash:SetPoint("BOTTOMRIGHT", 0, 4)
	D.round(r, r.wash, 9, "left")
	r.mark = stopMark(r, 25)
	r.mark.gem:SetPoint("CENTER", r, "TOPLEFT", 24, -20)
	r.walk = K.text(r, "small", "OVERLAY", "RIGHT")
	r.walk:SetPoint("RIGHT", r, "TOPRIGHT", -14, -21)
	r.name = K.text(r, "body")
	r.name:SetWordWrap(false)
	r.lv = K.text(r, "small", "OVERLAY", "RIGHT")
	r.lv:SetPoint("RIGHT", r, "TOPRIGHT", -14, -42)
	r.what = K.text(r, "small")
	r.what:SetPoint("LEFT", r, "TOPLEFT", 50, -42)
	r.what:SetPoint("RIGHT", r.lv, "LEFT", -10, 0)
	r.what:SetWordWrap(false)
	r:SetScript("OnEnter", function(self) J.hover(self.n, self) end)
	r:SetScript("OnLeave", function() J.hover(nil) end)
	r:SetScript("OnClick", NR.timed(function(self) J.pick(self.n) end))
end

-- The foot of the side: the two things to do with the picked stop, and the zone after this one once the route
-- names it (Road.lua does when this zone is done with you).
local function drawFoot(page)
	local skin = NR.skin()
	local s = current()
	page.lead:SetShown(s and true or false) page.read:SetShown(s and true or false)
	if s then
		local on, first = leading(s), s == stops[1]
		page.lead:set(on and "Back to the route" or "Take me there", not (s.x or first),
			on and "The arrow goes back to your route." or first and "The arrow is on it. This closes the window so you can go."
			or s.x and "The arrow points here until you go back to your route." or "This has no set spot. You do it along the way.")
	end
	local then_ = NR.road and NR.road.next and NR.road.next()
	local rows = math.min(#stops - list.offset, list:visible())
	local y = rows * ROW_H + 7
	local on = then_ and then_.name and #stops <= list.offset + list:visible() and list.tall - y > 18
	page.after:SetShown(on and true or false)
	if on then
		page.after:SetText("Then on to " .. NR.hex(NR.wordInk("place", skin)) .. then_.name .. "|r")
		page.after:SetPoint("TOPLEFT", list, "TOPLEFT", 50, -y)
		K.ink(page.after, skin.sub)
	end
end

local function draw(page)
	local skin = NR.skin()
	local route = G.route
	stops, total = J.stops()
	local title
	if look then
		local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(look[1])
		title = info and info.name or "The map"
		if rawget(page, "offerBtn") then page.offerBtn:Hide() end
		page.note:SetText("The spot is circled. Pick a view to go back to your route.")
	elseif not route or #stops == 0 then
		title = "The journey"
		local offer = NR.roadOffer and NR.roadOffer(page)
		if rawget(page, "offerBtn") then page.offerBtn:SetFrameLevel((over:GetFrameLevel() or 1) + 4) end
		page.note:SetText((route and (route.name .. " is done.") or "No guide for this zone yet.")
			.. (offer and " This one has quests for you now:" or (route and " The next zone's route picks up when you get there." or " Pick one under Guides.")))
	else
		if rawget(page, "offerBtn") then page.offerBtn:Hide() end
		title = route.name .. NR.hex(D.mix(skin.head, skin.sub, 0.55)) .. " from here|r"
		page.note:SetText(("Level %d, step %d of %d"):format(UnitLevel("player") or 1, NR.window.stepNow(route), #route.steps))
	end
	page.title:SetText(title)
	local size, room = { "page", "big", "pane", "title", "head" }, sideX - NR.book.PAD - 20
	if route and not look and #stops > 0 and not select(2, K.shrink(page.title, room, size)) then page.title:SetText(route.name) end      -- the zone's name before the words after it
	K.shrink(page.title, room, size)      -- a long name steps down a size before it is cut
	K.ink(page.note, skin.soft, 0.9)
	-- the hint keeps whole sentences on a narrow page
	K.ink(page.hint, D.mix(skin.soft, skin.sub, 0.5))
	for _, t in ipairs({ #stops > 0 and "Wheel to zoom, drag to move. The numbers match the list beside the map." or "Wheel to zoom, drag to move.", "Wheel to zoom, drag to move.", "" }) do
		page.hint:SetText(t)
		if (page.hint:GetStringWidth() or 0) <= sideX - 24 - 20 then break end
	end
	-- the figures: how much road is left
	local last = stops[#stops]
	local eta = NR.window.eta(G.left or 0)
	page.tiles[1]:set(eta and J.walk(math.max(eta * 60, total)) or "Soon", not eta and (side < 300 and "time left" or "you'll see your time left") or side < 300 and "to finish" or eta and eta * 60 < total and "to finish, at least" or "to finish, at your pace", "head")
	page.tiles[2]:set(#stops >= J.MAX and (J.MAX .. "+") or #stops, side < 300 and "stops left" or "stops left in this zone", "head")
	page.tiles[3]:set(total > 0 and J.walk(total) or "0 min", "of walking", "soft")
	page.tiles[4]:set(math.max(last and last.lv or 1, UnitLevel("player") or 1), "your level at the end", "soft")
	page.view:refresh()
	K.ink(page.listHead, skin.sub)
	do  -- which row is "now", for the list's colours (paintMap works it out the same way)
		local zone = zoneNow()
		J.nowK = nil
		for k, st in ipairs(stops) do if st.map == zone and st.x then J.nowK = k break end end
	end
	list:set(stops)
	drawFoot(page)
	paintMap()
end

-- ---------------------------------------------------------------- moving the map by hand
-- The pointer, in units right and down from the map's top left.
local function pointer()
	if not (GetCursorPosition and stage.GetEffectiveScale) then return nil end
	local es = stage:GetEffectiveScale() or 1
	local x, y = GetCursorPosition()
	local l, t = stage:GetLeft(), stage:GetTop()
	if not (x and l and t and es > 0) then return nil end
	return x / es - l, t - y / es
end
local function setFree()
	mode = "free"
	if thePage then thePage.view:refresh() end
end
local function wheel(_, delta)
	local px, py = pointer()
	if not px then px, py = (L + R) / 2, (T + B) / 2 end
	local span = math.max(J.SPAN_MIN, math.min(100, free.span * (delta > 0 and 0.8 or 1.25)))
	if span == free.span then return end
	local mx, my = (px - cam.x) / cam.ux, (py - cam.y) / cam.uy
	local ux = mapW / span
	local uy = ux * cam.uy / cam.ux
	free.span = span
	free.x = mx + ((L + R) / 2 - px) / ux             -- what was under the pointer stays under it
	free.y = my + ((T + B) / 2 - py) / uy
	setFree()
	paintMap()
end
local function grab(self, button)
	if button ~= "LeftButton" then return end
	local px, py = pointer()
	if not px then return end
	local cx, cy = free.x, free.y
	local moved = false
	self:SetScript("OnUpdate", NR.timed(function()
		local qx, qy = pointer()
		if not qx or (qx == px and qy == py and not moved) then return end
		if not moved then moved = true setFree() end
		local nx, ny = cx - (qx - px) / cam.ux, cy - (qy - py) / cam.uy
		if nx ~= self.wx or ny ~= self.wy then
			self.wx, self.wy = nx, ny
			free.x, free.y = nx, ny
			paintMap()               -- (the map stops at its own edge: free is then where it really is)
		end
	end))
end
local function letGo(self) self:SetScript("OnUpdate", nil) end

-- ---------------------------------------------------------------- laying it out
local function layout(page, w, h)
	local Bk = NR.book
	side = math.floor(math.max(262, math.min(460, w * 0.359)))
	sideX = w - Bk.PANE_R - side                        -- the figures' and the list's left edge
	mapW, mapH = math.floor(sideX - 12), math.floor(h - 2)
	L, T, R, B = 44, math.min(128, 90 + h * 0.06), mapW - 70, mapH - 84
	J.size(stage, mapW, mapH)
	stage.empty:SetWidth(math.max(120, R - L))
	stage.empty:SetPoint("CENTER", over, "TOPLEFT", (L + R) / 2, -(T + B) / 2)
	page.note:SetWidth(sideX - 24 - 20)
	local col = math.floor(side * 0.481)
	for i, t in ipairs(page.tiles) do
		local x, big = sideX + (i - 1) % 2 * col, i < 3
		t:SetSize(i % 2 == 1 and col or side - col, 46)
		t:ClearAllPoints()
		t:SetPoint("TOPLEFT", page, "TOPLEFT", x, big and -27 or -92)
	end
	page.view:ClearAllPoints()
	page.view:SetPoint("RIGHT", page, "TOPLEFT", sideX + side, -163)
	page.listHead:ClearAllPoints()
	page.listHead:SetPoint("LEFT", page, "TOPLEFT", sideX, -163)
	list:ClearAllPoints()
	list:SetPoint("TOPLEFT", page, "TOPLEFT", sideX - 14, -188)
	local tall = math.max(ROW_H, h - 188 - (h < 420 and 66 or 74))      -- (two stops on the smallest book)
	list:SetSize(side + 38, tall)
	list.tall = tall
	page.lead:ClearAllPoints()
	page.lead:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", sideX, 30)
	page.read:ClearAllPoints()
	page.read:SetPoint("RIGHT", page, "BOTTOMLEFT", sideX + side, 48)
	if plate then plate:Hide() end
end

-- The look's ground over the map's edges, each side in its own shade of it: the page is a hair lighter at its head.
local function style(page, skin)
	skin = skin or NR.skin()
	J.tint(stage, skin)
	for _, t in ipairs(page.tiles) do t:paint() end
	page.read.rest = "soft"
	page.read:style(skin)
	if plate then plate:Hide() end
end

local function build(page)
	local Bk = NR.book
	thePage = page
	stage = J.canvas(page)
	page.map, chart, over = stage, stage.chart, stage.over
	stage.empty = K.text(over, "small", "OVERLAY", "CENTER")
	stage.empty:SetText("The stops ahead are on another map. They are listed beside this one.")
	page.hint = K.text(over, "note")
	page.hint:SetPoint("LEFT", page, "BOTTOMLEFT", Bk.PAD, 48)
	you = D.mark(over, "arrow", 21, "ARTWORK", 5)
	spot = D.mark(over, "star", 26, "ARTWORK", 7)
	spot.glow = D.mark(over, "bead", 74, "ARTWORK", 4)
	spot.glow:SetTexture(D.ART .. "glow") spot.glow:SetTexCoord(0, 1, 0, 1)
	spot.disc = over:CreateTexture(nil, "ARTWORK", nil, 5)
	spot.disc:SetTexture(K.GLASS .. "disc") spot.disc:SetSize(32, 32)
	spot.ring = over:CreateTexture(nil, "ARTWORK", nil, 6)
	spot.ring:SetTexture(K.GLASS .. "ring") spot.ring:SetSize(34, 34)
	for _, t in ipairs({ spot.glow, spot.disc, spot.ring }) do t:SetPoint("CENTER", spot, "CENTER") t:Hide() end
	spot:Hide()
	-- the wheel zooms about the pointer; a drag moves the map under it. Its head is left to the book, which is
	-- dragged by it like on every page.
	stage:EnableMouse(true)
	stage:EnableMouseWheel(true)
	if stage.SetHitRectInsets then stage:SetHitRectInsets(0, 0, Bk.TOP - 10, 0) end
	stage:SetScript("OnMouseWheel", NR.timed(wheel))
	stage:SetScript("OnMouseDown", grab)
	stage:SetScript("OnMouseUp", letGo)
	stage:SetScript("OnHide", letGo)
	-- four figures beside the map, two large and two smaller under them
	page.tiles = {}
	for i = 1, 4 do
		local t = K.stat(page, nil, i < 3 and "page" or "pane")
		t.v:ClearAllPoints() t.k:ClearAllPoints()
		t.v:SetPoint("LEFT", t, "TOPLEFT", 0, i < 3 and -18 or -14) t.v:SetPoint("RIGHT", t, "RIGHT", -6, 0)
		t.k:SetPoint("LEFT", t, "TOPLEFT", 0, i < 3 and -45 or -36)
		rawset(t.k, "role", "small")
		local f = K.typeOf("small", NR.skin())
		K.setFont(t.k, f[1], f[2])
		page.tiles[i] = t
		if i == 1 then t:explain("To finish this zone", "About how long until you're done in this zone. I guess it from how fast you've been going, so it shows up after your first few steps.") end
	end
	-- which way the map looks, then the stops themselves
	page.listHead = K.text(page, "small")
	page.listHead:SetText("The stops ahead")
	page.view = K.choice(page, {
		{ "near", "Next stops", "The map follows the stops listed here as you scroll." },
		{ "zone", "Whole zone", "The whole zone, with every stop you have left." },
	}, 18, function() return mode end, function(key)
		mode, look = key, nil
		NR.book.redraw()
	end)
	list = K.list(page, ROW_H, makeRow, paintRow)
	page.list = list
	local roll = list:GetScript("OnMouseWheel")
	list:SetScript("OnMouseWheel", function(self, delta)       -- the map follows the list
		if roll then roll(self, delta) end
		drawFoot(page)
		if mode == "near" then paintMap() end
	end)
	page.after = K.text(page, "small")
	page.after:Hide()
	page.lead = K.primary(page, 172, J.lead)
	page.lead:SetHeight(36)
	page.lead:style()
	page.read = K.textButton(page, "Read its steps", 90, "small", "Opens the Steps page on the picked stop.", function()
		local _, n = current()
		J.read(n)
	end)
	page.read:SetSize(math.ceil(page.read.t:GetStringWidth() or 80), 24)
end

NR.book.add("journey", { label = "Journey", glyph = "pin", title = "The journey", name = "NakisRoadJourney",
	build = build, layout = layout, draw = draw, style = function(page, skin) if page.tiles then style(page, skin) end end,
	-- opening asks the client for the map afresh: you may have explored more since
	opened = function()
		hot, picked = nil, nil
		if look then look, mode = nil, "near" end
		if chart then chart:forget() end
		if list then list.offset = 0 end
	end,
	-- another page hands you a spot: the map goes there and rings it
	focus = function(_, m, x, y)
		look = { m, x, y }
		mode = "free"
		free.x, free.y, free.span = x, y, 34
	end })
