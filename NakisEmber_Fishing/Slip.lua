-- The little journal: a small leaf out of the book, beside the ring of buttons or wherever you put it. The water you
-- are at, your skill, the last few things you caught and what the trip comes to. Something new writes itself in on
-- top, something caught again only ticks up where it stands. One OnUpdate moves all of it and takes itself off when
-- the last thing has landed; one timer a minute keeps the clock, while a trip goes on and the leaf can be seen.
local NR = _G.EmbertraceFishingHost
if not NR or not NR.kit then return end
local K, F = NR.kit, NR.fishing
local J = F.j
local W = J.know
local S = { frame = false }
J.slip = S

S.W, S.PAD = 212, 15                   -- how wide the leaf is, and its margin
S.ROWS, S.PITCH = 4, 27                -- things on it, and from one line to the next
S.TOP = 75                             -- where the first of them stands
S.FOOT, S.EMPTY, S.DONE = 37, 106, 42  -- how tall: the figures, the page before anything is caught, a finished page
S.CLEAR = 60                           -- the leaf moves off the card only where this much is still free beside the middle of the screen
S.GAP, S.RISE = 6, 96                  -- between the leaf and the ring, and how far its head stands over the ring's middle
S.FLIGHT = 1.1                         -- seconds a catch is in the air from the ring to here (Ring.lua)
local WIDE = 0                         -- what is left between the margins (build)
local LAST = 12                        -- the Journey's stretches
local floor, max, min = math.floor, math.max, math.min

local f                                -- the leaf, made when it is first shown
local rows, spare = {}, {}             -- the lines on it, newest on top, and those not in use
local function whole(v)                 -- laid out in whole pixels of the screen it is on
	local p = K.px(f)
	return floor(v / p + 0.5) * p
end
local fight, ringed = InCombatLockdown() and true or false, false      -- a fight is on; the leaf lies beside the ring
local sum = { t0 = false, at = -1, n = 0, copper = 0 }      -- the trip as counted last
local seen = { n = 0, copper = 0 }     -- the figures as they stand on the leaf
local water = { key = false, map = false, zone = false, w = false }

-- ---------------------------------------------------------------- what moves
-- Every move is made once and played again: m.fn(k) puts things where they are at k, 0 to 1.
local moves = {}
local function move(fn) local m = { on = false, at = 0, dur = 0, fn = fn } moves[#moves + 1] = m return m end
local function step(_, dt)
	local busy = false
	dt = min(dt or 0.016, 0.05)
	for i = 1, #moves do
		local m = moves[i]
		if m.on then
			m.at = m.at + dt
			local k = m.at >= m.dur and 1 or m.at / m.dur
			if k == 1 then m.on = false else busy = true end
			m.fn(k)
		end
	end
	if not busy then f:SetScript("OnUpdate", nil) end
end
local run = NR.timed(step)
local function play(m, dur)
	if not (J.moving() and f:IsVisible()) then m.on = false return m.fn(1) end
	m.at, m.dur, m.on = 0, dur, true
	m.fn(0)
	f:SetScript("OnUpdate", run)
end
local function land(m) if m.on then m.on = false m.fn(1) end end
local function landAll()
	for i = 1, #moves do land(moves[i]) end
	if f then f:SetScript("OnUpdate", nil) end
end
local function out(k) return 1 - (1 - k) * (1 - k) * (1 - k) end      -- quick at first, settling
local function part(k, from, to) return max(0, min(1, (k - from) / (to - from))) end
local function mix(t, a, b, k)
	a, b = J.c(a), J.c(b)
	t:SetTextColor(a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k, 1)
end

-- ---------------------------------------------------------------- where you are, how good you are
local function where()
	local T = NR.travel
	if T and T.where then
		local map, x, y = T.where()
		if map then return map, x, y end
	end
	return C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player") or nil
end
-- What bites here, what it is worth and who teaches you is not loaded at a login (130 KB of lists). It comes in once
-- you hold a pole, cast, or lay the mouse on the leaf; until then the leaf says where you are and how good you are.
local knew = false
local function knows(ask)
	if not F.factsLoaded and (ask or F.trip() or J.key and J.key.gear and J.key.gear().on) then F.loadFacts() end
	if F.factsLoaded and not knew then knew, water.key = true, false end
	return knew
end
local function zoneName(map)
	local z = map and knew and W.zone(map)
	if z then return z.name end
	local i = map and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(map)
	return i and i.name or NR.gathering and NR.gathering.zoneName and map and NR.gathering.zoneName(map) or nil
end
-- true when it is another water than the one written on the leaf
local function look()
	local map, x, y = where()
	local w = knows() and map and x and W.at(map, x, y) or nil
	local key = w and w.key or map or 0
	if key == water.key then return false end
	water.key, water.map, water.w, water.zone = key, map or false, w or false, map and knew and W.zone(map) or false
	return true
end
-- A page of the Journey is finished and still waits for its stamp (the Journey stamps it when it is opened there)
local function finished()
	local have = F.skill()
	if not have or J.book and J.book.isOpen and J.book.isOpen("journey") then return false end
	local s, now = F.store(), max(1, min(LAST, floor(have / 25) + 1))
	local was = tonumber(s.page)
	if not was then s.page = now return false end
	return was < now or was == LAST and have >= LAST * 25 and not (s.stamps and s.stamps[LAST])
end
-- Your skill on the page of the Journey you are on, as the book has it: 25 points to a page. A skill that can't
-- grow until somebody teaches you more stands at the end of its line, and so does one that just finished a page.
local function skill()
	local have, top, more = F.skill()
	if not have then return nil, 0, 25, 0 end
	if top and top > 0 and have >= top then return have, top - 25, top, more or 0, true end
	if have > 0 and have % 25 == 0 and finished() then return have, have - 25, have, more or 0 end
	local from = min(LAST - 1, floor(have / 25)) * 25
	return have, from, from + 25, more or 0
end
-- ---------------------------------------------------------------- one line: a thing you caught
local function press() F.open("haul", "trip") end
local function hover(on)                 -- the small cross shows while the mouse is anywhere on the leaf
	if not f then return end
	f.away:SetShown(on or f:IsMouseOver() and true or false)
	if on and not knew and knows(true) then S.paint() end
end
local function reach(b)                  -- a piece of the leaf that catches the mouse: the leaf still knows it is there
	b:HookScript("OnEnter", function() hover(true) end)
	b:HookScript("OnLeave", function() hover(false) end)
	b:RegisterForDrag("LeftButton")
	b:SetScript("OnDragStart", function() S.lift() end)
	b:SetScript("OnDragStop", function() S.drop() end)
	return b
end
local function newRow()
	local r = CreateFrame("Button", nil, f)
	r:SetSize(WIDE + 8, S.PITCH)
	r.item, r.about, r.does = false, false, "Click: open this trip in the journal"
	r.n, r.y, r.from, r.to, r.fresh, r.lit = 0, 0, 0, 0, false, false
	r.said, r.room = false, false
	r.spot = CreateFrame("Frame", nil, r)      -- where its count stands: a catch out of the ring flies there
	r.spot:SetPoint("RIGHT", 2, 0)
	r.spot:SetSize(20, 20)
	r.hot = J.wash(r, "soft", 0.1)
	r.hot:Hide()
	r.plate = J.plate(r, whole(25))
	r.plate:EnableMouse(false)
	r.plate:SetPoint("LEFT", 4, 0)
	r.glow = J.paint(J.art(r, "dot", "ARTWORK", -1), "ember")
	r.glow:SetAlpha(0)
	r.glow:SetSize(36, 32)
	r.count = J.text(r, "fig", "ink", "RIGHT")
	r.count:SetPoint("RIGHT", -4, 0)
	r.glow:SetPoint("CENTER", r.count, "CENTER", 0, 0)
	-- the name stands on a strip that is drawn open from the left: that is how it is written
	r.strip = CreateFrame("Frame", nil, r)
	r.strip:SetPoint("LEFT", 35, 0)
	r.strip:SetHeight(S.PITCH)
	r.strip:SetClipsChildren(true)
	r.name = J.text(r.strip, "small")
	r.name:SetPoint("LEFT", 0, 0)
	r:SetScript("OnEnter", function(self) self.hot:Show() J.itemTip(self) end)
	r:SetScript("OnLeave", function(self) self.hot:Hide() J.itemEnds(self) end)
	r:SetScript("OnClick", NR.timed(function(self) if not J.itemClick(self) then press() end end))
	return reach(r)
end
-- A name on a line this short: "Raw" goes (every fish here is raw), a long one is written smaller, the longest in two
local function fit(r)
	local fs, t = r.name, J.TYPE.small
	r.said = W.name(r.item)
	local words = (r.said or "Something else"):gsub("^Raw ", "")
	local room = WIDE - 31 - 7 - max(10, math.ceil(r.count:GetStringWidth() or 0))
	r.room = room
	local face = rawget(fs, "askFace") or t[1]
	fs:SetWordWrap(false)
	fs:SetWidth(0)
	fs:SetText(words)
	for _, size in ipairs(S.SIZES) do
		K.setFont(fs, face, size)
		if (fs:GetStringWidth() or 0) <= room then return end
	end
	fs:SetWordWrap(true)
	r.room = room + 3
	fs:SetWidth(r.room)
end
S.SIZES = { 14, 13.2, 12.4, 11.6, 11 }
local OWN, AS_IT_IS = { caught = true }, {}
local function dress(r, id, n)
	r.item, r.n = id, n
	r.plate:set(id, OWN)
	local e = W.fish(id)
	J.ink(r.name, J.quality(e and e.q))
	r.count:SetText(NR.big(n))
	J.ink(r.count, "ink")
	fit(r)
	return r
end
local function stand(r)
	r:ClearAllPoints()
	r:SetPoint("TOPLEFT", f, "TOPLEFT", S.PAD - 4, -S.TOP - r.y)
end
-- 0 nothing of it is there yet, 1 all of it
local function written(r, k)
	r.plate:SetAlpha(min(1, k * 3))
	r.strip:SetWidth(max(1, (r.room or WIDE) * part(k, 0.12, 0.85) + 1))
	r.count:SetAlpha(part(k, 0.7, 1))
end
local function set(r, y) r.y = y stand(r) r:SetAlpha(1) written(r, 1) r:Show() end
local function put(r) r:Hide() r.fresh, r.lit = false, false spare[#spare + 1] = r end

-- ---------------------------------------------------------------- the moves
local gone = {}                          -- lines pushed off the foot, on their way out
local slide = move(function(k)           -- the old lines make room, then the new one is written in, quill and all
	local e = out(part(k, 0, 0.55))
	local pen
	for i = 1, #rows do
		local r = rows[i]
		if r.fresh then
			written(r, part(k, 0.3, 1))
			pen = pen or r
			if k == 1 then r.fresh = false end
		elseif r.y ~= r.to then
			r.y = r.from + (r.to - r.from) * e
			stand(r)
		end
	end
	f.quill:SetShown(pen ~= nil and k > 0.36 and k < 0.93)
	if pen then f.quill:SetPoint("BOTTOMLEFT", pen.strip, "RIGHT", -2, -5) end
	for i = #gone, 1, -1 do
		local r = gone[i]
		r.y = r.from + S.PITCH * e
		r:SetAlpha(max(0, 1 - e * 1.7))
		stand(r)
		if k == 1 then gone[i] = nil put(r) end
	end
end)
local glow = move(function(k)            -- a count that went up: wet ember ink that dries
	for i = 1, #rows do
		local r = rows[i]
		if r.lit then
			mix(r.count, "ember", "ink", part(k, 0.35, 1))
			r.glow:SetAlpha(0.42 * (1 - k) * (1 - k))
			r.count:ClearAllPoints()
			r.count:SetPoint("RIGHT", -4, 5 * (1 - out(part(k, 0, 0.22))))
			if k == 1 then r.lit = false end
		end
	end
end)
local from, to = { n = 0, copper = 0, h = 0, foot = 0 }, { n = 0, copper = 0, h = 0, foot = 0 }
local function middle()                  -- the money stands half way between its two neighbours
	local a, b = f.n:GetStringWidth() or 0, f.time:GetStringWidth() or 0
	f.worth:SetPoint("CENTER", f.foot, "LEFT", floor((a + WIDE - b) / 2 + 0.5), -2)
end
-- "2g 18s", but "56 silver": a lone "56s" beside the time would read as seconds. Past ten gold the silver has no room, past a hundred the word.
local UNIT = { g = " gold", s = " silver", c = " copper" }
local function money(c)
	if c <= 0 then return "" end
	return (J.money(c >= 1e5 and c - c % 1e4 or c):gsub("^([%d%.,]+)([gsc])$", function(n, u) return n .. (c < 1e6 and UNIT[u] or u) end))
end
S.money = money
local function figures()
	f.n:SetText(J.count(seen.n, "caught", "caught"))
	f.worth:SetText(money(seen.copper))
	middle()
end
local count = move(function(k)
	local e = out(k)
	local n, c = floor(from.n + (to.n - from.n) * e + 0.5), floor(from.copper + (to.copper - from.copper) * e + 0.5)
	if n == seen.n and c == seen.copper then return end
	seen.n, seen.copper = n, c
	figures()
end)
local function tailor(h, foot)           -- how long the leaf is, and where its figures stand
	from.nowh, from.nowfoot = h, foot
	f:SetHeight(h)
	f.foot:ClearAllPoints()
	f.foot:SetPoint("TOPLEFT", S.PAD, -foot)
	if J.ring and J.ring.words and f:IsShown() then J.ring.words() end      -- (a longer leaf may reach the ring's words)
end
local tall = move(function(k)
	local e = out(k)
	tailor(from.h + (to.h - from.h) * e, from.foot + (to.foot - from.foot) * e)
end)
local turn = move(function(k)            -- "Cast a line" makes way for what you caught
	f.empty:SetAlpha(1 - part(k, 0, 0.4))
	if k == 1 then f.empty:Hide() end
	f.foot:SetAlpha(part(k, 0.4, 1))
end)
local g = { at = 0, from = 0, to = 0 }   -- the skill on its line, 0 to 1
local function gauge(v, dip)
	g.at = v
	local x = floor(WIDE * v + 0.5)
	f.been:SetShown(x > 2)
	f.been:SetWidth(max(3, x))
	f.been:SetTexCoord(0, max(0.02, v), 0, 1)
	f.you:ClearAllPoints()
	f.you:SetPoint("CENTER", f.track, "LEFT", max(4, min(WIDE - 4, x)), 5 - (dip or 0))
end
local grow = move(function(k)            -- the lure runs along its line and bobs a little where it stops
	gauge(g.from + (g.to - g.from) * out(part(k, 0, 0.5)), k > 0.4 and 3 * math.sin((k - 0.4) * 15) * (1 - k) or 0)
end)
local plus = move(function(k)
	f.plus:ClearAllPoints()
	f.plus:SetPoint("LEFT", f.skill, "RIGHT", 8, -4 + 10 * out(k))
	f.plus:SetAlpha(min(1, k * 6) * (1 - part(k, 0.55, 1)))
	f.plus:SetShown(k < 1)
end)
local done = move(function(k)            -- the note comes in at the foot; its stamp is the kit's own
	f.done:SetAlpha(part(k, 0.25, 0.8))
end)

-- ---------------------------------------------------------------- what is written on it
local function height(at_once)
	local foot = S.TOP + max(1, #rows) * S.PITCH + 5
	local h = (f.trip and foot + S.FOOT or S.TOP + S.EMPTY - f.bare) + (f.done.on and S.DONE or 0)
	if to.h == h and to.foot == foot and not at_once then return end
	from.h, from.foot, to.h, to.foot = from.nowh or h, f.trip and from.nowfoot or foot, h, foot
	if at_once then tall.on = false tailor(h, foot) else play(tall, 0.26) end
end
local ROOM = 26                          -- between the two ends of the skill's line: a "+1" rises there
-- the skill at the left, the bonus or the link at the right, in the fullest words that leave that room
-- ("Fishing 300 of 300" ran into "Bonus +102")
local function side(have, b, more, link)
	local long, short = ("Fishing %d of %d"):format(have, b), ("%d of %d"):format(have, b)
	local plus = more > 0 and not link and "+" .. more or ""
	local wide = plus ~= "" and "Bonus " .. plus or ""
	for _, w in ipairs({ { long, wide }, { short, wide }, { short, plus } }) do
		f.skill:SetText(w[1])
		f.more:SetText(w[2])
		local right = link and f.learn:GetWidth() or f.more:GetStringWidth() or 0
		if right == 0 or (f.skill:GetStringWidth() or 0) + ROOM + right <= WIDE then return end
	end
end
local function writeSkill(up)
	local have, a, b, more, full = skill()
	f.track:SetShown(true)
	f.you:SetShown(have ~= nil)
	-- as good as you can get for now: who teaches you more
	local t = (full or not have) and knew and W.teacher(have and floor(b / 75 + 0.5) or 1, have) or nil
	local teach = t and t.map and true or false
	f.learn:SetShown(teach)
	f.learn:set(have and "Learn more" or "Take me there")
	f.learn:ClearAllPoints()
	f.learn:SetPoint("RIGHT", f, "TOPRIGHT", -S.PAD, -60)
	if have then side(have, b, more, teach) else f.skill:SetText("Not learned yet") f.more:SetText("") end
	f.learn.go = t or false
	local v = have and (have - a) / max(1, b - a) or 0
	if up then
		if v < g.at then g.at = 0 end      -- over onto the next page: the line begins again
		g.from, g.to = g.at, v
		play(grow, 0.9)
	else grow.on = false gauge(v) end
end
local tray = {}                          -- the three that bite here most, kept
local function writeEmpty(news)
	local at = water.w or water.zone
	local n = 0
	if at then
		for _, b in ipairs((W.bites(at))) do
			if n < 3 and not b.quest and W.now(b.when) then n = n + 1 tray[n] = b end
		end
	end
	for i = n + 1, 3 do tray[i] = nil end
	for i = 1, 3 do
		local p, b = f.bite[i], tray[i]
		p:SetShown(b ~= nil)
		if b then
			p:set(b.id, AS_IT_IS)
			p:ClearAllPoints()
			p:SetPoint("TOP", f.empty, "TOP", whole((i - (n + 1) / 2) * 42), -29)
			p.about = b.pct and ("About %d in 100 here"):format(max(1, floor(b.pct + 0.5))) or false
		end
	end
	local have, _, more = F.skill()
	f.odds:SetPoint("TOP", 0, n > 0 and -71 or -28)
	f.bare = n == 0 and whole(38) or 0      -- no plates, so a shorter leaf
	if not have then f.learn:ClearAllPoints() f.learn:SetPoint("TOP", f, "TOP", 0, -S.TOP - (n > 0 and 69 or 26)) end
	local c = at and W.chance(at, (have or 0) + (more or 0))
	local hard = c and c <= 0
	f.say:SetText(news or not have and "First, learn to fish" or knew and not at and "No water here" or F.line() and "Waiting for a bite"
		or hard and "Too hard for now" or "Cast a line")
	f.odds:SetText(not have and (f.learn:IsShown() and "" or "A fishing trainer teaches you") or knew and not at and "None that I know of" or not c and ""
		or hard and ("You need %d to fish here"):format(at.base) or c >= 100 and "Nothing gets away here" or ("%d of 100 casts land something"):format(c))
end
-- A long name is written smaller, and a longer one by its place alone: "The pond near Angerfang Encampment" is
-- "Angerfang Encampment" up here (the box says all of it). Never cut.
local function head(name, least)
	local b, t = f.water, J.TYPE.label
	for _, size in ipairs(S.CAPS) do
		if size < least then return false end
		K.setFont(b.t, rawget(b.t, "askFace") or t[1], size)
		if b:set(name).t:GetStringWidth() <= WIDE - 4 then return true end
	end
	return false
end
S.CAPS = { 14.5, 13.5, 12.5, 11.5, 11 }
local function writeWater()
	local w = water.w
	local name = w and w.name or zoneName(water.map or nil) or "Somewhere"
	if name == f.water.name then return end
	f.water.name = name
	if head(name, 12.5) then return end
	local place = name:match("^The .- %l+ (%u.*)$") or name:match("^The .- the (%u.*)$")
	if not place or not head(place, 11) then head(name, 11) end
end
local later
local function clock()                   -- the time you fished: it rests a minute after the last cast
	local p = f.trip and F.trip()
	local secs = p and max(0, min(J.now(), p.last + 60) - p.t0) or 0
	f.time:SetText(secs < 3600 and J.span(secs) or ("%d h %02d"):format(floor(secs / 3600), floor(secs % 3600 / 60)))
	middle()
end
-- what the trip comes to so far, worked out once for every catch
local function reckon(p)
	if sum.t0 == p.t0 and sum.at == p.n then return end
	local c = 0
	for id, n in pairs(p.items) do c = c + n * (W.worth(id) or 0) end
	sum.t0, sum.at, sum.n, sum.copper = p.t0, p.n, p.n, floor(c + 0.5)
end
-- the last things of a trip that was going on before the leaf was here
local order = {}
local function byTime(a, b)
	local x, y = F.last(a) or 0, F.last(b) or 0
	if x ~= y then return x > y end
	return a < b
end
local function lines(p)
	landAll()
	for i = #rows, 1, -1 do put(rows[i]) rows[i] = nil end
	for i = #order, 1, -1 do order[i] = nil end
	for id in pairs(p and p.items or order) do order[#order + 1] = id end
	table.sort(order, byTime)
	for i = 1, min(S.ROWS, #order) do
		local r = dress(table.remove(spare) or newRow(), order[i], p.items[order[i]])
		rows[i] = r
		set(r, (i - 1) * S.PITCH)
	end
end
local function writeDone(stamp)
	local on = finished()
	if on == f.done.on then return end
	f.done.on = on
	f.done:SetShown(on)
	if on then
		f.done.seal:stamp(stamp)
		if stamp then play(done, 0.4) else done.on = false f.done:SetAlpha(1) end
	end
end

-- Everything as it is now, nothing moving. The same twice in a row, and next to nothing made doing it.
function S.paint()
	if not f then return end
	local p = F.trip()
	local caught = p and next(p.items) ~= nil
	look()
	writeWater()
	writeSkill()
	if caught then
		if f.trip ~= p.t0 then lines(p) f.trip = p.t0 end
		for i = 1, #rows do
			local r = rows[i]
			local n = p.items[r.item] or r.n
			if n ~= r.n or r.said ~= W.name(r.item) then dress(r, r.item, n) end
		end
		reckon(p)
		count.on = false
		if seen.n ~= sum.n or seen.copper ~= sum.copper or f.n:GetText() == "" then seen.n, seen.copper = sum.n, sum.copper figures() end
	else
		if f.trip or #rows > 0 then lines() end
		f.trip = false
		writeEmpty()
	end
	turn.on = false
	f.empty:SetShown(not caught) f.empty:SetAlpha(1)
	f.foot:SetShown(caught and true or false) f.foot:SetAlpha(1)
	writeDone()
	height(true)
	later()
end

-- ---------------------------------------------------------------- the clock
-- Not a ticker: each beat asks for the next one, and there is no next one when no trip goes on or nobody looks.
local due = false
local function beat()
	due = false
	if not (f and f:IsVisible() and f.trip) then return end
	if not F.trip() then return S.paint() end      -- it is over: back to an empty leaf
	clock()
	later()
end
function later()
	clock()
	if due or not (f:IsVisible() and f.trip and C_Timer and C_Timer.After) then return end
	local p = F.trip()
	if not p then return end
	due = true
	local over = J.now() - p.last
	C_Timer.After(over < 60 and max(5, 60 - (J.now() - p.t0) % 60) or max(5, F.REST - over + 2), NR.timed(beat, "fishing slip"))
end

-- ---------------------------------------------------------------- something happened
local function caught(things)
	local p = F.trip()
	if not p then return end
	if f.trip ~= p.t0 then                 -- the first of this trip
		landAll()
		for i = #rows, 1, -1 do put(rows[i]) rows[i] = nil end
		f.trip = p.t0
		seen.n, seen.copper = 0, 0
		figures()
		f.foot:Show()
		play(turn, 0.45)
	else land(slide) end
	local new, again = 0, false
	for i = #things, 1, -1 do
		local id, r = things[i][1], nil
		for k = 1, #rows do if rows[k].item == id then r = rows[k] end end
		local n = p.items[id] or things[i][2]
		if r then
			dress(r, id, n)
			r.lit, again = true, true
		elseif new < S.ROWS then
			new = new + 1
			r = dress(table.remove(spare) or newRow(), id, n)
			r.fresh = true
			table.insert(rows, 1, r)
			set(r, 0)
		end
	end
	for i = #rows, 1, -1 do
		local r, y = rows[i], (i - 1) * S.PITCH
		if i > S.ROWS then
			r.from = r.y
			gone[#gone + 1] = r
			rows[i] = nil
		elseif r.fresh then r.y, r.to = y, y stand(r)
		else r.from, r.to = r.y, y end
	end
	if new > 0 then play(slide, 0.4 + 0.05 * new) end
	if again then play(glow, 0.9) end
	reckon(p)
	from.n, from.copper, to.n, to.copper = seen.n, seen.copper, sum.n, sum.copper
	play(count, 0.6)
	height()
	later()
end
local function better(new, old)
	writeSkill(true)
	f.plus:SetText("+" .. max(1, new - old))
	play(plus, 1.3)
	writeDone(true)
	height()
end
F.listen(function(what, a, b)
	if not (f and f:IsShown()) then return end
	if not knew and knows(what == "cast") then S.paint() end
	if what == "catch" then
		look() writeWater()
		-- out of the ring it flies here first, and is written down when it lands
		if ringed and J.moving() and J.ring.frame:IsVisible() and C_Timer then return C_Timer.After(J.ring.flight and J.ring.flight(a) or S.FLIGHT, NR.timed(function() caught(a) end, "fishing slip")) end
		return caught(a)
	elseif what == "skill" then return better(a, b)
	elseif what == "cast" then
		if look() then writeWater() end
		writeSkill()
		writeDone()                            -- (the page may have got its stamp in the book meanwhile)
		height()
		later()
	elseif what == "trip" and f.trip and not F.trip() then return S.paint() end
	if not f.trip then writeEmpty((what == "away" or what == "early") and "It got away" or nil) height() end
end)

if J.key and J.key.listen then J.key.listen(function() 
	if not (f and f:IsShown()) then return end
	if not knew and knows() then return S.paint() end
	if not grow.on then writeSkill() end
 end) end      -- a rod or a lure: what they add

-- ---------------------------------------------------------------- where it lies
local hooked = false
local function ring()                     -- (by its switch: a fight hides it for a while, and the leaf with it)
	local r = J.ring and J.ring.frame
	if type(r) ~= "table" or not NR.opt("fishRing") then return nil end
	if not hooked and type(J.ring.rim) == "table" then
		hooked = true
		J.ring.rim:HookScript("OnDragStop", function() S.place() end)
	end
	return r
end
-- Would the leaf, a page with a few fish on it, lie on the card at that side of the ring?
local function onCard(r, right)
	local win = _G.NakisRoadWindow
	if not (win and win:IsVisible() and win.GetLeft) then return false end
	local k = win:GetEffectiveScale() / r:GetEffectiveScale()
	local l, e, b, t = win:GetLeft(), win:GetRight(), win:GetBottom(), win:GetTop()
	local x, y = r:GetCenter()
	if not (l and e and b and t and x and y) then return false end
	local from = right and r:GetRight() + S.GAP or r:GetLeft() - S.GAP - S.W
	return from < e * k and from + S.W > l * k and y + S.RISE > b * k and y + S.RISE - S.TOP - S.ROWS * S.PITCH - S.FOOT < t * k
end
-- The side away from the middle of the screen, where you stand and the float lies, as long as the leaf fits there
-- and doesn't lie on the card. (Off the card it goes only where it leaves that middle free: the float comes first.)
local function outer(r)
	local x, w = r:GetCenter(), UIParent:GetWidth()
	if type(x) ~= "number" or type(w) ~= "number" then return J.ring.side and J.ring.side() end
	local right = x > w / 2
	local room = (right and w - x or x) - (r:GetWidth() or 0) / 2
	if room < S.W + 2 * S.GAP then right = not right
	elseif onCard(r, right) then
		local inner = math.abs(x - w / 2) - (r:GetWidth() or 0) / 2 - S.GAP - S.W      -- from the middle of the screen to a leaf on the ring's other side
		if inner > S.CLEAR and not onCard(r, not right) then right = not right end
	end
	return right and "right" or "left"
end
-- Chosen once for where the ring and the card stand. It stays there as the card grows and shrinks with its steps, and
-- changes sides only when the card would come to lie on it (it hopped over the ring and back).
local chosen = {}
local function beside(r)
	local win, x, w = _G.NakisRoadWindow, r:GetCenter(), UIParent:GetWidth()
	local at = { x or 0, w or 0, win and win:GetLeft() or 0, win and win:GetRight() or 0 }
	local same = chosen.side ~= nil
	for i = 1, 4 do same = same and math.abs(at[i] - chosen[i]) < 1 end
	if not (same and not onCard(r, chosen.side == "right")) then at.side = outer(r) chosen = at end
	return chosen.side
end
function S.place()
	if not f or f.held then return end
	local r = ring()
	ringed = r and true or false
	f:ClearAllPoints()
	if r then
		-- its first line stays where it is and the leaf grows down from there
		if beside(r) == "left" then f:SetPoint("TOPRIGHT", r, "LEFT", -whole(S.GAP), whole(S.RISE))
		else f:SetPoint("TOPLEFT", r, "RIGHT", whole(S.GAP), whole(S.RISE)) end
		if J.ring.words then J.ring.words() end      -- (the ring's words keep clear of it)
		return
	end
	local s = NakisRoadSettings and NakisRoadSettings.fishSlipAt
	if type(s) == "table" and s[1] then f:SetPoint(s[1], UIParent, s[2] or s[1], s[3] or 0, s[4] or 0)
	else f:SetPoint("TOPLEFT", UIParent, "CENTER", whole(240), whole(110)) end
end
K.onRefit(function() S.place() end)
NR.window.onMoved(function() if f and f:IsShown() then S.place() end end)      -- (it keeps off the card)
function S.lift()                        -- beside the ring it goes where the ring goes
	if ringed then return end
	f.held = true
	NR.tips.hide()
	f:StartMoving()
end
function S.drop()
	if not f.held then return end
	f.held = false
	f:StopMovingOrSizing()
	if f.SetUserPlaced then f:SetUserPlaced(false) end
	-- kept by its top left corner, so it grows downwards wherever it lies
	local x, y = f:GetLeft(), f:GetTop()
	if x and y then
		NakisRoadSettings = NakisRoadSettings or {}
		NakisRoadSettings.fishSlipAt = { "TOPLEFT", "BOTTOMLEFT", whole(x), whole(y) }
	end
	S.place()
end

-- ---------------------------------------------------------------- the leaf itself
local function build()
	f = CreateFrame("Button", "EmbertraceFishingSlip", UIParent)
	S.frame = f
	for _, k in ipairs({ "PAD", "PITCH", "TOP", "FOOT", "EMPTY", "DONE" }) do S[k] = whole(S[k]) end
	S.W = whole(S.W / 2) * 2
	WIDE = S.W - 2 * S.PAD
	f:Hide()
	f:SetSize(S.W, S.TOP + S.EMPTY)
	f:SetFrameStrata("MEDIUM")
	f:SetFrameLevel(20)                    -- over the ring and its line of words, under what flies out of it
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f.trip, f.held, f.bare = false, false, 0
	f.paper = K.slice(f, 256, 48, 30, "BACKGROUND", 0, true):place(7)
	f.paper:set(J.ART .. "slip", 1, 1, 1, 1)
	f:SetScript("OnClick", NR.timed(press))
	reach(f)
	-- the water
	f.water = reach(J.link(f, "", function()
		if water.map then F.open("waters", "z" .. water.map) else F.open("waters") end
	end, { role = "label" }))
	f.water.name = ""
	f.water:HookScript("OnEnter", function(self)
		NR.tips.box(self, function(b)
			local z = zoneName(water.map or nil)
			b.title(self.name)
			if z ~= self.name then b.line(z) end
			b.does("Click", "open its page")
		end, "ANCHOR_TOP")
	end)
	f.water:HookScript("OnLeave", function(self) J.tipEnds(self) end)
	f.water.t:SetWordWrap(false)
	f.water:SetPoint("TOP", 0, -10)
	-- your skill: a line drawn in ink, the lure where you are
	f.track = J.line(f, "soft", 0.55)
	f.track:SetPoint("TOPLEFT", S.PAD, -42)
	f.track:SetWidth(WIDE)
	f.been = J.art(f, "stroke", "ARTWORK", 1)
	f.been:SetHeight(5)
	f.been:SetPoint("LEFT", f.track, "LEFT", 0, 0)
	J.paint(f.been, "teal", 0.95)
	f.you = J.hook(f, 20, "OVERLAY")
	f.skill = J.text(f, "small", "soft")
	f.skill:SetPoint("TOPLEFT", S.PAD, -50)
	f.plus = J.text(f, "fig", "ember")
	f.plus:Hide()
	f.more = J.text(f, "small", "soft", "RIGHT")
	f.more:SetPoint("TOPRIGHT", -S.PAD, -50)
	f.learn = reach(J.link(f, "Learn more", function(self) local t = self.go if t and t.map then J.lead(t.map, t.x, t.y, t.name) end end, { role = "small", tip = false }))
	f.learn.go = false
	f.learn:HookScript("OnEnter", function(self)
		NR.tips.box(self, function(b)
			local t = self.go
			if not t then return end
			b.plain(t.say)
			if t.map then b.line(J.leading(t.map, t.x, t.y) and "Stop leading" or "Take me there", "hint") end
		end, "ANCHOR_RIGHT")
	end)
	local e = reach(CreateFrame("Button", nil, f))
	e:SetPoint("TOPLEFT", S.PAD, -34)
	e:SetSize(WIDE, 32)
	e:SetScript("OnClick", NR.timed(function() F.open("journey", "today") end))
	e:HookScript("OnEnter", function(self)
		NR.tips.box(self, function(b)
			local have, top, more = F.skill()
			if not have then return b.plain("You have not learned Fishing yet") end
			b.title("Fishing")
			b.pair("Your skill", ("%d of %d"):format(have, top or have), "text")
			if (more or 0) > 0 then b.pair("Pole, gear and lure", "+" .. more, "text") end
			b.does("Click", "open your page of the Journey")
		end, "ANCHOR_RIGHT")
	end)
	e:HookScript("OnLeave", function(self) J.tipEnds(self) end)
	f.gauge = e
	f.learn:SetFrameLevel(e:GetFrameLevel() + 2)
	-- before anything is caught
	e = CreateFrame("Frame", nil, f)
	e:SetPoint("TOPLEFT", S.PAD - 4, -S.TOP)
	e:SetPoint("BOTTOMRIGHT", 4 - S.PAD, 6)
	e:SetClipsChildren(true)               -- (the leaf grows shorter over it while it goes)
	f.empty = e
	f.say = J.text(e, "hand", "ink", "CENTER")
	f.say:SetPoint("TOP", 0, 0)
	f.bite = {}
	for i = 1, 3 do
		local p = J.plate(e, whole(17) * 2)
		p.press = press
		f.bite[i] = reach(p)
	end
	f.odds = J.text(e, "small", "soft", "CENTER")
	f.odds:SetPoint("TOP", 0, -71)
	f.odds:SetWidth(WIDE + 8)
	-- a page of the Journey is finished
	e = reach(CreateFrame("Button", nil, f))
	e:SetPoint("BOTTOMLEFT", S.PAD - 4, 10)
	e:SetSize(WIDE + 8, S.DONE - 4)
	e.on = false
	e.hot = J.wash(e, "soft", 0.1)
	e.hot:Hide()
	e.seal = J.seal(e, 36)
	e.seal:SetPoint("LEFT", 4, 0)
	e.t = J.text(e, "note", "teal")
	e.t:SetPoint("LEFT", 46, 0)
	e.t:SetText("A page is finished")
	e:HookScript("OnEnter", function(self) self.hot:Show() J.ink(self.t, "ember") end)
	e:HookScript("OnLeave", function(self) self.hot:Hide() J.ink(self.t, "teal") end)
	e:SetScript("OnClick", NR.timed(function(self)
		self.on = false
		self:Hide()
		height()
		F.open("journey", "today")
		-- by then it has its stamp, and the line begins again
		if C_Timer and C_Timer.After then C_Timer.After(2.6, NR.timed(function() if f:IsVisible() then S.paint() end end, "fishing slip")) end
	end))
	e:Hide()
	f.done = e
	-- one line of figures
	e = reach(CreateFrame("Button", nil, f))
	e:SetSize(WIDE, 28)
	f.foot = e
	e.hair = J.line(e, "soft", 0.35)
	e.hair:SetPoint("TOPLEFT", 0, 0)
	e.hair:SetPoint("TOPRIGHT", 0, 0)
	f.n = J.text(e, "small", "soft")
	f.n:SetPoint("LEFT", 0, -2)
	f.worth = J.text(e, "small", "gold", "CENTER")
	f.time = J.text(e, "small", "soft", "RIGHT")
	f.time:SetPoint("RIGHT", 0, -2)
	e:SetScript("OnClick", NR.timed(press))
	e:HookScript("OnEnter", function(self)
		NR.tips.box(self, function(b)
			local p = F.trip()
			if not p then return end
			b.title("This trip")
			b.pair("Casts", NR.big(p.casts or 0), "text")
			b.pair("Caught", NR.big(p.n or 0), "text")
			if sum.copper > 0 then b.pair("Worth about", J.money(sum.copper), "text") end
			local up = (F.skill() or 0) - (p.skill0 or 0)
			if p.skill0 and up > 0 then b.pair("Skill", "+" .. up, "text") end
			b.does("Click", "open this trip in the journal")
		end, "ANCHOR_RIGHT")
	end)
	e:HookScript("OnLeave", function(self) J.tipEnds(self) end)
	e = CreateFrame("Frame", nil, f)       -- over the lines: the quill that writes them
	e:SetAllPoints()
	e:SetFrameLevel(f:GetFrameLevel() + 8)
	f.quill = J.icon(e, "quill", 17, "ember", "OVERLAY")
	f.quill:Hide()
	f.land = CreateFrame("Frame", nil, f)
	f.land:SetPoint("TOPLEFT", S.PAD, -S.TOP - 1)
	f.land:SetSize(25, 25)
	-- put away
	f.away = J.mark(f, "close", 10, function()
		F.slip(false)
		NR.say("The little journal is put away. The fishing journal has a button for it.")
	end, "Put the little journal away", "faint")
	f.away:SetPoint("TOPRIGHT", -2, -2)
	reach(f.away)
	f.away:Hide()
	f:SetScript("OnHide", function() landAll() NR.tips.hide() if J.ring and J.ring.words then J.ring.words() end end)
end

-- ---------------------------------------------------------------- on and off
-- Its switch, a fight and "hide everything" all come here. Nothing on it is protected, so it may go at any time.
function S.apply()
	local on = NR.opt("fishSlip") and not fight and not (NR.stowed and NR.stowed())
	if not on then
		if f and f:IsShown() then f:Hide() end
		return
	end
	if not f then build() end
	local fresh = not f:IsShown()
	if fresh then f.trip = false end       -- (what was caught while nobody looked is on it too)
	S.place()
	f:Show()
	S.paint()
	if J.ring and J.ring.words then J.ring.words() end      -- (it counts for them only once it is there)
	if fresh and J.moving() then K.fade(f, 0, 1, 0.2) elseif fresh then f:SetAlpha(1) end
end
-- Where a catch flies to: the count that will tick up, or the line it will be written on. The last thing in the log
-- is the one that was just caught.
function S.landing(id)
	if not (f and f:IsVisible()) then return nil end
	local log = F.store().log
	id = id or tonumber((log[#log] or ""):match("^%d+,(%d+)"))
	for i = 1, #rows do if rows[i].item == id then return rows[i].spot end end
	return f.land
end

local function moved()                   -- somewhere else, perhaps: only a new water is written again
	if not (f and f:IsShown()) or not look() then return end
	writeWater()
	if not f.trip then writeEmpty() height() end
end
for _, e in ipairs({ "ZONE_CHANGED", "ZONE_CHANGED_NEW_AREA", "ZONE_CHANGED_INDOORS", "PLAYER_STOPPED_MOVING" }) do NR.on(e, moved) end
NR.on("PLAYER_REGEN_DISABLED", function() fight = true if f and f:IsShown() then S.apply() end end)
NR.on("PLAYER_REGEN_ENABLED", function() fight = false if NR.opt("fishSlip") then S.apply() end end)
if NR.opt("fishSlip") and C_Timer and C_Timer.After then C_Timer.After(0, NR.timed(S.apply, "fishing slip")) end
