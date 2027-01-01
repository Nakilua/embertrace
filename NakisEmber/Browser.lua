-- Embertrace: the step list. Every step of this zone in the order the guide plans to do
-- them, all hanging on the one glowing line of the route and gathered under the stop they
-- happen at (a name you can fold): done ones ticked, the current one bigger and lit, skipped
-- ones marked. Stops you have finished fold away by themselves. Scroll with the mouse
-- wheel. Click a step to read it on the pane beside the list (the spot on the map and the way
-- to it, what it asks, why the guide skips it), with a quiet link there to skip it or
-- bring it back; click a stop to fold it.
-- A page of the road book (Book.lua): built the first time you open it, redrawn only
-- while you are looking at it. The words above the list narrow it to what is left,
-- what you skipped, or what the guide left out and why.
-- Here too: the list on the route's line (B.hung) and what the pane wears besides what the book
-- writes on it (B.wear), which the Quest log page uses as well.

local _, NR = ...
if NR.twin then return end
local G = NR.guide
local B = {}
NR.browser = B

local K, D = NR.kit, NR.dusk
local ROW_H, NOW_H, GAP, LINE_H = 23, 34, 4, 17      -- a row, the one you are on, the breath over a stop, and a second line
local filter = "all"
local query = ""    -- live search string (plain, case-insensitive)
local queryFor      -- route the current query belongs to
local searchBox     -- page.search EditBox, once built
local list = {}     -- step numbers, in plan order
local view = {}     -- what the list shows: { head = stop } or { step = number }, in order
local folded = {}   -- [first step of a stop] = true folded / false opened by hand; nil = decide
B.JOIN = 110        -- yards: steps this close together, one after another, are one stop

-- What a step is right now: "now", "done", "skipped", "closed" (the guide skips it)
-- or "todo".
function B.state(i)
	local s = G.route.steps[i]
	if i == G.index then return "now" end
	if NakisRoadChar.skipped[i] then return "skipped" end
	if G.stepDone(s) then return "done" end
	if G.blocked(s) then return "closed" end
	return "todo"
end

function B.fill()
	for k in pairs(list) do list[k] = nil end
	local route = G.route
	if not route then return list end
	local seq = G.plan or G.identity(#route.steps)
	for k = 1, #seq do list[k] = seq[k] end
	return list
end

-- The stops: runs of steps in plan order that happen in one place. Worked out once per
-- route and plan (a re-plan makes a new plan table), not on every draw.
local stops, stopsFor, stopsPlan = {}, nil, nil
local stopAt = {}   -- [step number] = its stop
function B.stops()
	local route = G.route
	if not route then return stops end
	if stopsFor == route and stopsPlan == G.plan and #stops > 0 then return stops end
	stopsFor, stopsPlan = route, G.plan
	for k = #stops, 1, -1 do stops[k] = nil end
	for k in pairs(stopAt) do stopAt[k] = nil end
	B.fill()
	local T, J = NR.travel, NR.journey
	local cur, cc, cx, cy
	for _, i in ipairs(list) do
		local s = route.steps[i]
		local p = G.posOf(s)
		local c, wx, wy
		if p and T then c, wx, wy = T.world(p[1], p[2], p[3]) end
		local far = not cur or (wx and (not cx or c ~= cc or math.sqrt((wx - cx) ^ 2 + (wy - cy) ^ 2) > B.JOIN))
		if far then
			cur = { first = i, steps = {}, name = J and J.nameOf(s) or (s.text or "") }
			stops[#stops + 1] = cur
		end
		cur.steps[#cur.steps + 1] = i
		stopAt[i] = cur
		-- a stop is named for whoever you meet there, if anyone; else for the first quest
		-- (never for the trainer of another class, whose step isn't yours)
		if s.k ~= "do" and not cur.met and not G.classCut(s) then cur.met = true cur.name = J and J.nameOf(s) or cur.name end
		if wx then cc, cx, cy = c, wx, wy end
	end
	return stops
end

-- What a stop is called: whoever you meet there, or, out in the field, the work.
function B.stopName(st)
	return st.met and st.name or ("Work on " .. st.name)
end

-- The stop a step happens at (the card asks, to mark where the place changes).
function B.stopOf(i)
	if not i then return nil end
	B.stops()
	return stopAt[i]
end

local SHOWS = {
	all = function() return true end,
	todo = function(state) return state == "todo" or state == "now" end,
	skipped = function(state) return state == "skipped" end,
	closed = function(state) return state == "closed" end,
}

-- ---------------------------------------------------------------- a list hung on the route's line
-- Rows of their own heights, the wheel, a thin thumb, and the one line of the route down their left with the
-- marks on it. The Steps page and the Quest log are both one of these.
--   make(row) builds a row; paint(row, item) draws it and says row.hang (it is on the line), row.gap (how much
--   of the line its mark covers), row.now (the kind of the mark, when it is the one lit)
--   tall(item, before) -> its height, and the breath over it; x = where the line runs
--   f:set(items, lit) what it lists and which of them the line is brightest at; f.tall = how tall it is;
--   f.last = the last one that hangs on the line, when not all do
local function fontOf(fs, role)           -- a pooled row's words change size with what it shows
	if rawget(fs, "role") == role then return end
	local t = K.typeOf(role, NR.skin())
	K.setFont(fs, t[1], t[2])
	rawset(fs, "role", role)
end
B.fontOf = fontOf
-- A stop's mark on the line.
function B.stop(t, kind, skin) D.stop(t, kind, skin, 16) end
function B.hung(parent, make, paint, tall, x)
	local f = CreateFrame("Frame", nil, parent)
	f.rows, f.items, f.offset, f.tall, f.lit, f.last, f.top = {}, {}, 0, false, false, false, 0
	local line, gem, wash = D.route(f, "BORDER", 1), D.now(f, 24), {}
	for i = 1, 2 do                       -- the ember's light behind the row you are on: short to the left, long to the right
		wash[i] = D.lamp(f, i == 1 and 34 or 340, 82, "BORDER", 3)
		wash[i]:SetTexCoord(i == 1 and 0 or 0.5, i == 1 and 0.5 or 1, 0, 1)
	end
	local fade = {}                       -- it goes on past either end of the list: there it dies away
	for i = 1, 2 do
		fade[i] = K.flat(f, "BORDER", 2)
		fade[i]:SetSize(4, 22)
	end
	f.rail, f.thumb = K.flat(f, "BORDER"), K.flat(f, "ARTWORK")
	f.rail:SetPoint("TOPRIGHT") f.rail:SetPoint("BOTTOMRIGHT")
	K.thin(f.rail, "w", 2) K.thin(f.thumb, "w", 3)
	function f:ground(_, skin) return skin.ground end
	function f:draw()
		local items, n, skin = self.items, #self.items, NR.skin()
		local H = self.tall or self:GetHeight() or 0
		local most, room = n, H           -- how far it can scroll: until the last rows fill it
		while most > 0 do
			local h, gap = tall(items[most], items[most - 1])
			room = room - h
			if room < 0 then break end
			most, room = most - 1, room - gap
		end
		self.most = most
		self.offset = math.max(0, math.min(self.offset, most))
		local y, shown, first, last, at, on = 0, 0, nil, nil, nil, nil
		for k = self.offset + 1, n do
			local it = items[k]
			local h, gap = tall(it, items[k - 1])
			if shown == 0 then gap = 0 end
			if shown > 0 and y + gap + h > H then break end
			shown = shown + 1
			local r = self.rows[shown]
			if not r then
				r = CreateFrame("Button", nil, self)
				r.hot, r.cut = false, K.flat(self, "BORDER", 2)
				r.cut:SetPoint("CENTER", r, "LEFT", x, 0)
				r.cut:SetWidth(4)
				make(r)
				self.rows[shown] = r
			end
			y = y + gap
			r:ClearAllPoints()
			r:SetPoint("TOPLEFT", 0, -y) r:SetPoint("RIGHT")
			r:SetHeight(h)
			r.item, r.hang, r.gap, r.now = it, true, 0, false
			paint(r, it)
			r:Show()
			local mid = y + math.floor(h / 2)
			-- where a mark stands the line gives way: a patch of the book's own ground
			if r.gap > 0 then
				K.paint(r.cut, self:ground(mid, skin), 1)
				r.cut:SetHeight(r.gap)
			end
			r.cut:SetShown(r.gap > 0)
			if r.hang then first, last = first or mid, mid end
			if k == self.lit then on = mid end
			if r.now then
				at = mid
				gem.gem:ClearAllPoints()
				gem.gem:SetPoint("CENTER", self, "TOPLEFT", x, -mid)
				gem:set(r.now, skin)
				for i = 1, 2 do
					wash[i]:ClearAllPoints()
					wash[i]:SetPoint(i == 1 and "RIGHT" or "LEFT", self, "TOPLEFT", x, -mid)
					K.paint(wash[i], skin.accent, skin.light and 0.3 or 0.26)
				end
			end
			y = y + h
		end
		for k = shown + 1, #self.rows do self.rows[k]:Hide() self.rows[k].cut:Hide() end
		gem:shown(at) wash[1]:SetShown(at and true or false) wash[2]:SetShown(at and true or false)
		local more = self.offset + shown < n
		if first and (last > first or more) then
			-- brightest where you are; that may be over the list's head, or under its foot
			local lit = self.lit
			local top, foot = self.offset > 0 and 0 or first, more and not (self.last and self.offset + shown >= self.last) and H or last
			line:lay(skin, x, top, foot, at or on or lit and (lit <= self.offset and top - 90 or foot + 60) or nil)
			for i = 1, 2 do
				local y = i == 1 and 0 or H
				local c = self:ground(y, skin)
				fade[i]:ClearAllPoints()
				fade[i]:SetPoint(i == 1 and "TOP" or "BOTTOM", self, "TOPLEFT", x, -y)
				D.fade(fade[i], "VERTICAL", c, i == 1 and 0 or 1, c, i == 1 and 1 or 0)
			end
			fade[1]:SetShown(top == 0) fade[2]:SetShown(foot == H)
		else line:shown(false) fade[1]:Hide() fade[2]:Hide() end
		K.paintRail(self.rail, self.thumb, skin)
		self.rail:SetShown(most > 0) self.thumb:SetShown(most > 0)
		if most > 0 then
			local size = math.max(16, H * (n - most) / n)
			self.thumb:ClearAllPoints()
			self.thumb:SetPoint("TOPRIGHT", 0, -(H - size) * self.offset / most)
			self.thumb:SetHeight(size)
		end
	end
	function f:set(items, lit) self.items, self.lit = items or {}, lit or false self:draw() end
	f:EnableMouseWheel(true)
	f:SetScript("OnMouseWheel", NR.timed(function(self, delta)
		local was = self.offset
		self.offset = math.max(0, math.min(was - delta * 3, self.most or 0))
		if self.offset ~= was then self:draw() NR.tips.refresh() end      -- (the row under the pointer is another one now)
	end))
	return f
end

-- ---------------------------------------------------------------- what the pane wears besides
-- The book writes the pane (Book.lua B.show). A page that wants more on it gives `wear(pane, s, W)`, called each
-- time the book has written it: W holds the pieces, made once for whoever asks: `far` how far it is, `link` a
-- quiet link at the right, `me`, `spot` and the way between them on the map, `rows` of figures with a hairline
-- over each. Whatever a page does not ask for is put away.
local wear
local PATH = 14
local function pieces(d)
	local over = d.banner.over
	wear = { far = K.text(d, "bold"), text = K.text(d, "body"), rows = {}, way = {}, at = over, spot = D.now(over, 23), me = D.mark(over, "arrow", 17, "ARTWORK", 5) }
	wear.link = K.textButton(d, "", 60, "small", nil, function() local s = NR.book.shown if s and s.link then s.link.fn() end end)
	wear.link.rest = "accent"
	wear.link:HookScript("OnEnter", function(self) K.ink(self.t, NR.skin().lit) end)
	if over.CreateLine then
		for i = 1, PATH * 2 do wear.way[i] = over:CreateLine(nil, "ARTWORK") wear.way[i]:SetDrawLayer("ARTWORK", i <= PATH and 0 or 1) end
	end
	return wear
end
local show = NR.book.show
function NR.book.show(s)
	show(s)
	local d = NakisRoadDetail
	if not d then return end
	local wants = s and s.wear
	local w = wear or wants and pieces(d)
	if not w then return end
	w.far:Hide() w.text:Hide() w.link:Hide() w.me:Hide() w.spot:shown(false)
	for _, l in ipairs(w.way) do l:Hide() end
	for _, r in ipairs(w.rows) do r.k:Hide() r.v:Hide() r.rule:Hide() end
	d.title:SetWordWrap(false)
	if wants then wants(d, s, w) end
end

-- How far a spot { map, x, y } is, "180 yd away", and where you stand; nil when it is on another continent.
function B.away(p)
	local T = NR.travel
	if not (p and T and T.where) then return nil end
	local m, x, y = T.where()
	if not m then return nil end
	local c, wx, wy = T.world(p[1], p[2], p[3])
	local hc, hx, hy = T.world(m, x, y)
	if not (c and c == hc and wx and hx) then return nil end
	local yd = math.sqrt((wx - hx) ^ 2 + (wy - hy) ^ 2)
	return NR.window.yardWords(yd) .. " away", m == p[1] and x or nil, y
end

-- Aims the pane's map (s.at, s.span) at spot `p` with you in it too, when you stand close enough on the same map.
function B.aim(s, p, mx, my)
	s.spot, s.at, s.span = p, { p[1], p[2], p[3] }, 46
	s.heroClick = function() NR.journey.lookAt(p[1], p[2], p[3]) end
	if not mx then return end
	local bk = NR.book
	local wide = bk.DETAIL + 26
	local span = math.max(30, math.abs(mx - p[2]) / 0.52, math.abs(my - p[3]) * 0.667 * wide / (bk.HERO * 0.52))
	if span > 100 then return end
	s.me, s.span = { mx, my }, span
	s.at[2], s.at[3] = (mx + p[2]) / 2 - span * 0.03, (my + p[3]) / 2 + span * (bk.HERO + 22) / wide / 0.667 * 0.06
end

-- Draws the spot as the route's lit diamond, you as a small arrow, and the way between: one easy curve.
function B.drawWay(d, s, w)
	local b, p, skin = d.banner, s.spot, NR.skin()
	if not (p and b.used > 0) then return end
	b.pin:Hide() b.pinRing:Hide()
	local x, y = b:pt(p[2], p[3])
	w.spot.gem:ClearAllPoints()
	w.spot.gem:SetPoint("CENTER", b, "TOPLEFT", x, -y)
	w.spot:shown(true)
	w.spot:set("go", skin)
	if not s.me then return end
	local mx, my = b:pt(s.me[1], s.me[2])
	local dx, dy = x - mx, y - my
	local len = math.sqrt(dx * dx + dy * dy)
	if len < 24 then return end                -- you stand on it
	local bend = math.min(0.2, 26 / len)
	local cx, cy = (mx + x) / 2 + dy * bend * (dx < 0 and -1 or 1), (my + y) / 2 - math.abs(dx) * bend
	w.me:ClearAllPoints()
	w.me:SetPoint("CENTER", b, "TOPLEFT", mx, -my)
	w.me:SetRotation(math.atan2 and math.atan2(mx - cx, my - cy) or math.atan(mx - cx, my - cy))      -- it looks along the way
	w.me:SetVertexColor(1, 1, 1, 1)
	w.me:Show()
	local t0, t1 = 11 / len, 1 - 10 / len
	local ax, ay
	local n = math.max(4, math.min(PATH, math.floor(len / 9)))
	for i = 0, n do
		local t = t0 + (t1 - t0) * i / n
		local u = 1 - t
		local px, py = u * u * mx + 2 * u * t * cx + t * t * x, u * u * my + 2 * u * t * cy + t * t * y
		for k = 0, i > 0 and 1 or -1 do
			local l = w.way[i + k * PATH]
			if l then
				local e = k * 0.1                      -- each lit piece runs a little into the next: no gaps at the bends
				local ex, ey = (px - ax) * e, (py - ay) * e
				l:SetStartPoint("TOPLEFT", b, ax - ex, ey - ay) l:SetEndPoint("TOPLEFT", b, px + ex, -py - ey)
				l:SetThickness(k == 0 and 6 or 3)
				local c = k == 0 and skin.sign or D.mix(skin.accent, skin.lit, t)
				l:SetColorTexture(c[1], c[2], c[3], k == 0 and 0.4 or 1)
				l:Show()
			end
		end
		ax, ay = px, py
	end
end

-- ---------------------------------------------------------------- the pane
-- What the pane beside the list says about step i.
local picked        -- the step you clicked; the one you are on until you click another
local STATE = {
	now = { "Your next step", "accent" }, done = { "Done", "good" }, skipped = { "Skipped by you", "bad" },
	closed = { "Left out", "warn" }, todo = { "Still to do", "dim" },
}
local KIND_NAME = { accept = "Quest pickup", turnin = "Quest hand-in", ["do"] = "Quest goal", note = "A note" }
local WORK = { kill = "Kill", collect = "Collect" }
-- What the names in a step of work are: "who" to kill, or "item" to bring (some of those are killed for).
local function thing(s)
	if s.work == "collect" or (NR.questNeeds or ""):find(";" .. s.q .. ":", 1, true) then return "item" end
	return "who"
end
-- "A, B, C" -> "A and 2 more"
local function first(names)
	local one, rest = names:match("^([^,]+), (.+)$")
	if not one then return names end
	return one, (" and %d more"):format(select(2, rest:gsub(",", "")) + 1)
end

-- The arrow leaves the route for a step you picked here, until you have done it or call it back.
local led, trip
-- (s is the step, or for a quest no route walks as much of one as there is: { k, q, title }.)
local function going(s)
	local t = NR.arrow and NR.arrow.trip
	return t and t.q == s.q and t.kind == s.k
end
function B.leadButton(s, p, now)
	local A = NR.arrow
	if not (p and A and A.detour and NR.pins and NR.pins.go) then return nil end
	if going(s) and not now then
		return { label = "Back to the route", tip = "The arrow goes back to the step you are on.", fn = function() A.detour(nil) NR.book.redraw() end }
	end
	return { label = "Take me there", tip = "Points the arrow at it.", fn = function()
		led, trip = s, nil
		NR.pins.go({ q = s.q, kind = s.k, pos = p, title = s.title or NR.window.headline(s), now = now })
		trip = A.trip
		NR.book.close()
	end }
end
NR.onBatch("quests", function()
	if not (trip and led) then return end
	if NR.arrow.trip ~= trip then trip = nil
	elseif G.stepDone(led) then trip = nil NR.arrow.detour(nil) end
end)

function B.twoLines(d, hero, cw)
	d.title:ClearAllPoints()
	d.title:SetPoint("BOTTOMLEFT", d, "TOPLEFT", NR.book.PANE_L, -(hero + 25))
	d.title:SetWidth(cw)
	d.title:SetWordWrap(true)
	if d.title.SetMaxLines then d.title:SetMaxLines(0) end
	for _, role in ipairs({ "title", "head", "body" }) do        -- a size down before a third line
		if not d.title.GetNumLines or (d.title:GetNumLines() or 1) <= 2 then break end
		local t = K.typeOf(role, NR.skin())
		K.setFont(d.title, t[1], t[2])
	end
	if d.title.SetMaxLines then d.title:SetMaxLines(2) end
end

local function paneWear(d, s, w)
	local W, skin = NR.window, NR.skin()
	local bk = NR.book
	local pad, right, hero = bk.PANE_L, bk.PANE_R, s.hero or bk.HERO
	-- the title with its name in its own colour; one too long for a line takes a second, up over the picture
	d.title:SetText(s.rich)
	local cw = bk.DETAIL - pad - right
	if (d.title:GetStringWidth() or 0) > cw then B.twoLines(d, hero, cw) end
	B.drawWay(d, s, w)
	-- where it stands in the route, at the right of the line under the title
	local c, y = d.chips, -(hero + 34)
	c[1]:ClearAllPoints()
	c[1]:SetPoint("TOPRIGHT", -right, y)
	d.sub:ClearAllPoints()
	local drop = math.max(0, (18 - K.sizeOf(14.5) * 1.22) / 2)      -- small words sit on the middle of the 18 tall boxes beside them
	d.sub:SetPoint("TOPLEFT", pad, y - drop)
	d.sub:SetPoint("RIGHT", c[1], "LEFT", -12, 0)
	local crowded = (d.sub:GetStringWidth() or 0) + 12 + (c[1]:GetWidth() or 0) > cw      -- no room for both: it joins the line below
	if crowded then d.sub:SetPoint("RIGHT", -right, 0) end
	-- then how far, what to look out for, and the way to the map
	local x, second = pad, false
	y = y - 31 - (d.subMore or 0)
	local function put(t, width, dy)
		if x > pad and x + width > pad + cw then x, y, second = pad, y - 21, true end
		t:ClearAllPoints()
		t:SetPoint("TOPLEFT", x, y - (dy or 0))
		x = x + width + 18
		t:Show()
	end
	if s.far then
		fontOf(w.far, "bold")
		w.far:SetText(s.far)
		K.ink(w.far, skin.title)
		put(w.far, math.ceil(w.far:GetStringWidth() or 70), drop)
	end
	c[1]:SetShown(not (crowded and s.chips[1] == STATE.todo))      -- (still to do goes without saying)
	for i = crowded and s.chips[1] ~= STATE.todo and 1 or 2, #s.chips do if c[i] then put(c[i], c[i]:GetWidth() or 60) end end
	if s.link then
		local t = w.link.t
		t:SetText(s.link.label)
		w.link.tipText = s.link.tip
		local lw = math.ceil(t:GetStringWidth() or 100)
		w.link:SetSize(lw, 18)
		K.ink(t, skin.accent)
		w.link:ClearAllPoints()
		w.link:SetPoint("TOPRIGHT", -right, -(hero + 65 + (d.subMore or 0)))
		-- no room beside them: it stands by the coordinates it is about, and where even that is full the picture is the door
		local f = d.facts[1].v
		local ok = not second and x + lw <= pad + cw
		if not ok and s.facts[1] and pad + 74 + (f:GetStringWidth() or 0) + 14 + lw <= pad + cw then
			w.link:SetPoint("TOPRIGHT", d, "TOPRIGHT", -right, select(5, f:GetPoint(1)) or 0)
			ok = true
		end
		w.link:SetShown(ok)
	end
	-- a kill wears the route's own cross; the aside rests on the buttons
	if s.fight then for _, l in ipairs(d.lines) do if l.icon.glyph == "job+" and l.icon:IsShown() then l.icon.glyph = nil D.stop(l.icon, "fight", skin, 15) end end end
	if d.body:IsShown() and (s.primary or s.second) then
		d.body:ClearAllPoints()
		d.body:SetPoint("BOTTOMLEFT", pad, 80)
		d.body:SetWidth(cw)
	end
end

local function detail(i)
	local route = G.route
	local s = route and route.steps[i]
	if not s then return nil end
	local W, skin = NR.window, NR.skin()
	local state = B.state(i)
	local quest, who = W.split(s)
	local head = W.headline(s)
	local need = G.needs(s)
	local lines = {}
	local icon, ink = K.KIND[s.k] or "note", s.k == "turnin" and "hand" or "accent"
	for k, l in ipairs(need and need.lines or {}) do
		if k > 6 then break end
		local _, name, figure = W.verb(l.text)
		if not figure or name == "" then name, figure = l.text, nil end
		lines[#lines + 1] = { l.done and "done" or icon, name, figure, l.done and "good" or ink, l.done and "good" or "title" }
	end
	local facts = {}
	local p = G.posOf(s)
	if p then
		local zone = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(p[1])
		facts[#facts + 1] = { "Where", ("%s%.1f, %.1f"):format(zone and zone.name and p[1] ~= route.zone and (W.word("place", zone.name, skin) .. " ") or "", p[2], p[3]) }
	end
	if s.lv then facts[#facts + 1] = { "Level", ("%d suggested"):format(s.lv) } end
	local st = B.stopOf(i)
	if st then facts[#facts + 1] = { "Stop", B.stopName(st) } end
	local chain = s.q and NR.pull and NR.pull.chain(s.q)
	if chain then facts[#facts + 1] = { "Chain", ("%d of %d, %s"):format(chain.at, #chain.list, chain.at == #chain.list and "this quest ends it"
		or "ending with " .. (chain.sure and chain.name or "a quest not yet confirmed")) } end
	local worth = s.q and B.worth(s.q)
	if worth then facts[#facts + 1] = { "Worth", worth } end
	local chips = { STATE[state] }
	if s.elite then chips[#chips + 1] = { "Elite, optional", "bad" } end
	if s.guess then chips[#chips + 1] = { "Best guess", "warn" } end
	local risk, warning = W.danger(s)
	if risk then
		chips[#chips + 1] = { risk:gsub("^%l", string.upper), "bad" }
		-- the chip names it; the words under what it asks say the rest
		warning = (warning or ""):match(":%s*(.+)$") or warning
		if warning and warning ~= "" then table.insert(lines, math.min(2, #lines + 1), { (warning:gsub("^%l", string.upper):gsub("([^.!?])$", "%1.")), sub = true }) end
	end
	local body, primary, second
	local onMap = p and { label = "Show it on the map", tip = "Opens the Journey page on this spot.", fn = function() NR.journey.lookAt(p[1], p[2], p[3]) end } or nil
	local link = onMap
	if state == "closed" then
		body = "Left out: " .. (G.blocked(s) or "the guide skips it") .. "."
		primary, link = onMap, nil
	elseif state == "skipped" then
		body = "You skipped this step. Click to put it back where it was."
		primary = { label = "Bring it back", fn = function() G.unskip(i) end }
	elseif state == "done" then
		body = "All done."
	else
		local lost = s.k == "accept" and s.q and G.dependants(s.q) or {}
		body = #lost > 0 and ("Skipping it also skips %d quest%s after it."):format(#lost, #lost == 1 and "" or "s")
			or "Don't feel like this one? Skip it. You can bring it back here anytime."
		second = { label = "Skip this step", fn = function() G.skip(i) end }
		primary = B.leadButton(s, p, state == "now")
		if not primary then primary, link = onMap, nil end
		if not primary then primary, second = second, nil end
	end
	-- the title with its name in its own colour: "Collect" and the thing, "Kill" and the foe, or the quest
	local rich = W.tintHead(head, s, quest, skin)
	if rich == head and s.k == "do" then
		if who and WORK[s.work] then
			local kind = thing(s)
			local one, more = first(head)
			rich = (kind == "item" and "Collect " or "Kill ") .. W.word(kind, one, skin) .. (more or "")
		elseif head == quest then rich = W.word("quest", quest, skin) end
	end
	local sub, short = KIND_NAME[s.k] or "A note", nil
	if s.k == "do" and quest ~= head then sub = "for " .. W.word("quest", quest, skin)
	elseif s.k == "accept" or s.k == "turnin" then
		local from = s.text:match(s.k == "accept" and "^.+ from (.+)$" or "^.+ to (.+)$")
		if from then
			short = (s.k == "accept" and "from " or "to ") .. W.word("who", from, skin)
			sub = sub .. " " .. short
		end
	end
	-- a short pane keeps what matters most
	local bk = NR.book
	local most = math.max(2, math.floor((bk.HEIGHT - bk.HERO - 97 - (primary and second and bk.DETAIL < 330 and 90 or 80)) / 24))
	while #facts > most do table.remove(facts, #facts > 3 and 3 or #facts) end
	local out = {
		map = route.zone, title = head, rich = rich, plain = true, sub = sub, subShort = short, link = link, fight = s.work == "kill",
		chips = chips, facts = facts, head = #lines > 0 and "What it asks" or nil, lines = lines,
		body = body, primary = primary, second = second, wear = paneWear,
	}
	if p then
		local far, mx, my = B.away(p)
		out.far = far
		B.aim(out, p, mx, my)
	end
	return out
end

-- What a quest pays at your level: the game's own word for one in your log, else what the route file knows.
function B.worth(q)
	local ok, xp = pcall(GetQuestLogRewardXP or function() end, q)
	xp = ok and type(xp) == "number" and xp > 0 and xp or G.worth and G.worth(G.about(q))
	return xp and xp > 0 and NR.big(xp) .. " experience" or nil
end

-- ---------------------------------------------------------------- the list
-- What a quest in your log counts: "4/10", all of its things together when it asks for several.
function B.count(q, name)
	local QL = C_QuestLog
	local objs = q and QL and QL.IsOnQuest and QL.IsOnQuest(q) and QL.GetQuestObjectives and QL.GetQuestObjectives(q)
	if not (objs and objs[1]) then return nil end
	local got, all = 0, 0
	for _, o in ipairs(objs) do
		local n, of = o.numFulfilled or 0, o.numRequired or 0
		if name and o.text and o.text:find(name, 1, true) then got, all = n, of break end
		got, all = got + math.min(n, of), all + of
	end
	return all > 0 and ("%d/%d"):format(got, all) or nil
end

-- A step in one line under its stop: the quest in its colour and what to do with it, or, under "Work on" that
-- quest, the thing itself in its own.
local said, saidIn = setmetatable({}, { __mode = "k" }), nil          -- kept until the theme changes
local function wordsOf(s, skin, stop)
	if saidIn ~= skin then saidIn = skin for k in pairs(said) do said[k] = nil end end
	if said[s] and not s.use then return said[s] end      -- (a drop that starts a quest changes its words once looted)
	local W = NR.window
	local text
	if s.k == "note" then text = W.rowText(s, skin) else
		local quest, who = W.split(s)
		local head = stop and B.stopName(stop)
		if who then
			who = W.tintWho(who, skin)
			if s.k == "do" and WORK[s.work] and who:find("^%u") and not who:find("|", 1, true) then
				local one, more = first(who)          -- a list of them: the first, and how many more (the hover has them all)
				who = W.word(thing(s), one, skin) .. (more or "")
			end
		end
		if head and head:match("^Work on (.+)$") == quest then text = who or quest
		else text = W.word("quest", quest, skin) .. (who and " " .. NR.hex(skin.sub) .. who .. "|r" or "") end
		if s.elite then text = text .. "  " .. NR.hex(skin.bad) .. "Elite|r" end
		text = W.underHead(text, head)
	end
	said[s] = text
	return text
end

-- Words too long for their row give up what the mark says anyway; if even that is too long they go on a second line,
-- and the row stands taller for it (`tall`, below).
local steplist, probe
local function room(head) return steplist:GetWidth() - (head and 44 or 60) - 47 end
local wide, wideN = {}, 0                -- how wide words stand: [face, size and words]
local function widthOf(words, role)
	if not probe then probe = K.text(steplist, "small") probe:Hide() end
	fontOf(probe, role)
	local face, size = probe:GetFont()
	local key = tostring(face) .. tostring(size) .. words
	local w = wide[key]
	if w then return w end
	probe:SetText(words)
	w = probe:GetStringWidth() or 0
	if wideN > 400 then wide, wideN = {}, 0 end
	wide[key], wideN = w, wideN + 1
	return w
end
local function fit(r, role, full, less, least)
	local t, w = r.text, room(r.stop)
	r.full = full
	local say = widthOf(full, role) <= w and full or widthOf(less, role) <= w and less or least and widthOf(least, role) <= w and least
	t:SetWordWrap(not say)
	t:SetText(say or less)
end
-- The shortest a row can say, and its face.
local function shortest(v)
	if v.head then return v.head.name or B.stopName(v.head), "body" end
	local st, skin = G.route.steps[v.step], NR.skin()
	local quest = NR.window.split(st)
	return (st.k == "accept" or st.k == "turnin") and NR.window.word("quest", quest, skin) or wordsOf(st, skin, B.stopOf(v.step)), v.step == G.index and "yards" or "small"
end

local function paintRow(r, v)
	local route, skin = G.route, NR.skin()
	local look = picked and route.steps[picked] and picked or G.index
	r.index, r.stop, r.state = false, false, false
	r.icon:Show()
	if v.head then
		-- a stop: its name, how far along it is, a small chevron on the line to fold it
		local st = v.head
		local over = st.done == #st.steps
		r.stop, r.gap = st, 16
		r.icon.glyph = nil
		K.setGlyph(r.icon, st.open and "unfold" or "next")   -- open: a chevron down; folded: one pointing on
		K.paint(r.icon, over and skin.dim or skin.title, over and 1 or 0.85)
		fontOf(r.text, "body") fontOf(r.lv, "num")
		r.text:SetPoint("LEFT", 44, 0)
		fit(r, "body", B.stopName(st) .. "  " .. NR.hex(skin.dim) .. (over and "done" or ("%d/%d"):format(st.done, #st.steps)) .. "|r", B.stopName(st), st.name)
		K.ink(r.text, over and skin.sub or st.here and not st.open and skin.accent or skin.title)      -- (you are inside it, folded)
		r.lv:SetText(st.lv or "")
		K.ink(r.lv, skin.dim)
		D.lit(r, skin, false, r.hot)
		return
	end
	local i = v.step
	local st = route.steps[i]
	local state = B.state(i)
	local now = state == "now"
	r.index, r.state = i, state
	r.icon.glyph = nil
	local kind = st.k == "note" and "note" or st.k == "do" and st.work == "go" and "go" or D.kindOf(st, st.work == "kill" and "Kill")
	if now then r.now = kind r.icon:Hide()
	elseif state == "skipped" then
		r.gap = 16
		K.setGlyph(r.icon, "skipped")
		K.paint(r.icon, skin.bad)
	else
		B.stop(r.icon, state == "done" and "done" or state == "closed" and "note" or kind, skin)
		if state == "closed" then K.paint(r.icon, skin.dim) end
	end
	fontOf(r.text, now and "yards" or "small") fontOf(r.lv, now and "bold" or "num")
	r.text:SetPoint("LEFT", 60, 0)
	local words = wordsOf(st, skin, B.stopOf(i))
	local quest, who = NR.window.split(st)
	local count = st.k == "do" and (now or state == "todo") and B.count(st.q, who)
	fit(r, now and "yards" or "small", count and words .. "  " .. NR.hex(now and skin.title or skin.dim) .. count .. "|r" or words, words,
		(st.k == "accept" or st.k == "turnin") and NR.window.word("quest", quest, skin) or nil)
	K.ink(r.text, now and skin.text or state == "todo" and skin.soft or skin.dim)
	r.lv:SetText(st.lv or "")
	K.ink(r.lv, now and skin.text or skin.dim)
	D.lit(r, skin, i == look and not now, r.hot)
end

-- One tap to the nearest road with quests open to you (the routes lane's G.nearestRoad, or
-- the stranded hint): shown under the page's note when there's no road here, or nothing fits.
-- -> the offer shown, or nil
function NR.roadOffer(page, hint)
	if not hint then                       -- the same zone Guides names first; the nearest with a quest only where none is weighed
		local z = NR.road and NR.road.zones and NR.road.zones()[1]
		if z and not z.here then hint = { key = z.key, name = z.name, label = (z.open or 0) > 0 and ("%s, %s"):format(z.name, z.open == 1 and "1 quest" or z.open .. " quests") or z.name } end
	end
	hint = hint or (G.nearestRoad and G.nearestRoad())
	if not rawget(page, "offerBtn") then
		page.offerBtn = K.pill(page, "", 200, nil, function(self)
			if self.key and NR.picker and NR.picker.set then NR.picker.set(self.key) NR.book.redraw() end
		end)
		page.offerBtn:SetPoint("TOPLEFT", page.note, "BOTTOMLEFT", 0, -6)
	end
	if not (hint and hint.key) then page.offerBtn:Hide() return nil end
	page.offerBtn.key = hint.key
	page.offerBtn.t:SetText("Take me to " .. (hint.label or hint.name or hint.key))
	page.offerBtn:SetWidth(math.max(120, (page.offerBtn.t:GetStringWidth() or 160) + 24))
	if page.offerBtn.style then page.offerBtn:style() end
	page.offerBtn:Show()
	return hint
end

local function clearSearch()
	query, queryFor = "", G.route
	if searchBox then
		if searchBox.SetText and ((searchBox.GetText and searchBox:GetText()) or "") ~= "" then searchBox:SetText("") end
		if searchBox.hint then searchBox.hint:SetShown(true) end
	end
end

local NONE = { all = "", todo = "Nothing left to do in this zone.", skipped = "You haven't skipped any step here. Don't want to do one? Click it, then Skip this step. You can bring it back from here.", closed = "The guide isn't leaving anything out here." }
local function draw(page)
	local route, skin = G.route, NR.skin()
	for _, k in ipairs(page.tops) do k:SetShown(route and true or false) end      -- what stands over the list, when there is one
	page.none:SetText("")
	if not route then
		if query ~= "" then clearSearch() end
		local offer = NR.roadOffer(page)
		if NR.gone("NakisEmber_Routes") then rawset(page, "bad", "files") return end      -- (no guides: the book says why)
		page.note:SetText(offer and "No guide for this zone yet. This one has quests for you now:" or "No guide for this zone yet. Pick one under Guides.")
		steplist:set({})
		NR.book.show(nil)
		return
	end
	if rawget(page, "offerBtn") then page.offerBtn:Hide() end
	if query ~= "" and queryFor and route ~= queryFor then clearSearch() end
	B.fill()
	B.view()
	page.filter:refresh()
	page.title:SetText(route.name)
	K.shrink(page.title, page.ink, { "page", "pane" })
	-- your level against the route's, at the right of the note where both fit
	local W = NR.window
	local pace, tone = W.paceChip(UnitLevel("player") or 1, G.current())
	page.pace:SetText(pace)
	K.ink(page.pace, skin[tone] or skin.sub)
	-- the card's count is your place on the road; say both, so the two pages agree
	local note = ("Step %d of %d, %d open at your level."):format(W.stepNow(route), #route.steps, G.left or 0)
	local room = page.ink - (pace ~= "" and (page.pace:GetStringWidth() or 0) + 16 or 0)
	page.note:SetText(note .. " Click a step to read it.")
	if (page.note:GetStringWidth() or 0) > room then page.note:SetText(note) end
	page.pace:SetShown((page.note:GetStringWidth() or 0) <= room)
	page.prog:set(W.roadDone(route) / math.max(1, #route.steps), skin)
	local look = picked and route.steps[picked] and picked or G.index
	NR.book.show(detail(look))
	local lit
	for k, v in ipairs(view) do if v.step == G.index then lit = k break end end
	if B.wantNow then        -- just opened: the step you are on sits a few rows from the top
		B.wantNow = nil
		steplist.offset = math.max(0, (lit or 1) - 5)
	end
	-- the one you are on is folded away or filtered out: the line is lit from the end it lies at
	if not lit then
		local before = G.index and stopAt[G.index]
		for k, v in ipairs(view) do if v.head and v.head == before then lit = k break end end
	end
	steplist:set(view, lit)
	if #view == 0 then
		page.none:SetText(query ~= "" and ("No step here matches \"%s\"."):format(query) or NONE[filter])
		K.ink(page.none, skin.dim)
	end
end

local function matches(s, needle)
	if needle == "" then return true end
	if s.text and s.text:lower():find(needle, 1, true) then return true end
	if type(s.npc) == "string" and s.npc:lower():find(needle, 1, true) then return true end
	if NR.window and NR.window.split then
		local quest, who = NR.window.split(s)
		if quest and quest:lower():find(needle, 1, true) then return true end
		if who and who:lower():find(needle, 1, true) then return true end
	end
	return false
end

function B.search(text)
	query = type(text) == "string" and text or ""
	queryFor = G.route
	if searchBox then
		local cur = (searchBox.GetText and searchBox:GetText()) or ""
		if cur ~= query and searchBox.SetText then searchBox:SetText(query) end
		if searchBox.hint then searchBox.hint:SetShown(query == "") end
	end
	if steplist then steplist.offset = 0 end
	NR.book.redraw()
end

-- Lays out what the list shows under the filter: each stop that has a step the filter
-- lets through, then (unless it is folded) those steps. A stop folds by itself once all
-- of it is behind you, and stays as you set it if you click it.
local heads = {}
function B.view()
	for k = #view, 1, -1 do view[k] = nil end
	local route = G.route
	if not route then return view end
	local shows = SHOWS[filter]
	local needle = query:gsub("^%s+", ""):gsub("%s+$", ""):lower()
	for si, st in ipairs(B.stops()) do
		local done, any, here, lv = 0, false, false, nil
		for _, i in ipairs(st.steps) do
			local state = B.state(i)
			if state == "done" or state == "skipped" or state == "closed" then done = done + 1 end
			if state == "now" then here = true end
			if shows(state) and matches(route.steps[i], needle) then any = true end
			local l = route.steps[i].lv
			if l and (not lv or l > lv) then lv = l end
		end
		if any then
			st.done, st.here, st.lv = done, here, lv
			if needle ~= "" then
				st.open = true
			else
				local f = folded[st.first]
				if f == nil then f = filter == "all" and done == #st.steps end
				st.open = not f
			end
			local h = heads[si] or {}
			heads[si] = h
			h.head = st
			view[#view + 1] = h
			if st.open then
				for _, i in ipairs(st.steps) do
					if shows(B.state(i)) and matches(route.steps[i], needle) then
						view[#view + 1] = { step = i }
					end
				end
			end
		end
	end
	return view
end

function B.fold(first, shut)
	folded[first] = shut
end

-- Scrolls so the current step sits a few rows from the top (on the next draw).
function B.toNow()
	B.fill()
	filter = "all"
	B.wantNow = true
end

-- What a row says on hover, read from what it holds now (the list's rows are pooled).
local function rowBox(b, self)
	local st = self.index and G.route and G.route.steps[self.index]
	if self.stop then
		b.title(B.stopName(self.stop))
		b.does("Click", self.stop.open and "close this stop." or "open this stop.")
		return
	end
	if not st then return end
	local t = self.text
	local full = self.full:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
	if self.full ~= t:GetText() or (t:GetStringWidth() or 0) > (t:GetWidth() or 1e9) + 0.5 or full:find(" and %d+ more") then      -- a cut row says its full words on hover
		b.plain(st.k == "do" and select(2, NR.window.split(st)) or full)
	end
end

local function makeRow(r)
	r.full = ""
	r.icon = r:CreateTexture(nil, "ARTWORK", nil, 1)
	r.icon:SetSize(16, 16)
	r.icon:SetPoint("CENTER", r, "LEFT", 22, 0)
	rawset(r.icon, "small", true)
	r.lv = K.text(r, "num", "OVERLAY", "RIGHT")
	r.lv:SetPoint("RIGHT", -14, 0)
	r.lv:SetWidth(24)
	r.text = K.text(r, "small")
	r.text:SetPoint("LEFT", 44, 0)
	r.text:SetPoint("RIGHT", r.lv, "LEFT", -8, 0)
	r.text:SetWordWrap(false)
	r:SetScript("OnClick", NR.timed(function(self)
		if self.stop then
			B.fold(self.stop.first, self.stop.open)
			NR.book.redraw()
			return
		end
		if not self.index then return end
		picked = self.index                    -- read it on the pane; the pane has the buttons
		NR.book.redraw()
	end))
	r:SetScript("OnEnter", function(self)
		local st = self.index and G.route and G.route.steps[self.index]
		if not (st or self.stop) then return end
		self.hot = true
		if self.item then paintRow(self, self.item) end
		NR.tips.box(self, rowBox, "ANCHOR_RIGHT")
	end)
	r:SetScript("OnLeave", function(self)
		self.hot = false
		K.hideTip()
		if self.item and self:IsShown() then paintRow(self, self.item) end
	end)
end

-- The box you search in: a soft dark well with a small glass in it, its edge lit while you type.
local function styleSearch(page, skin)
	local e = page and rawget(page, "search")
	if not e then return end
	skin = skin or NR.skin()
	local l, on = skin.line, e.focused
	local a = on and skin.accent or l
	K.glassPiece(e, "well", "tile", 16, 8, "BACKGROUND", 1):set(nil, skin.light and l[1] or 0, skin.light and l[2] or 0, skin.light and l[3] or 0, skin.light and 0.1 or 0.4)
	K.glassPiece(e, "edge", "tilerim", 16, 8, "BACKGROUND", 2):set(nil, a[1], a[2], a[3], on and 0.7 or 0.12)
	K.paint(e.glass, on and skin.accent or skin.dim)
	if e.SetTextColor then K.ink(e, skin.text) end
	if e.SetShadowColor then e:SetShadowColor(0, 0, 0, K.shade(skin)) end
	K.ink(e.hint, skin.dim)
	if e.SetFont and e.SetShadowOffset then
		local t = K.typeOf("small", skin)
		K.setFont(e, t[1], t[2])
	end
end

-- What a row takes: a stop breathes a little over it, and the step you are on stands taller.
local function tall(v, before)
	local words, role = shortest(v)
	local more, w = 0, room(v.head)
	if widthOf(words, role) > w then                                    -- as many lines as it takes
		if not v.head then words = wordsOf(G.route.steps[v.step], NR.skin(), B.stopOf(v.step)) end
		fontOf(probe, role)
		probe:SetWordWrap(true) probe:SetWidth(w - 0.5) probe:SetText(words)
		more = math.max(LINE_H, math.ceil((probe:GetStringHeight() or 0) - K.lineH(probe)))
		probe:SetWordWrap(false) probe:SetWidth(0)
	end
	if v.head then return ROW_H + more, before and before.step and GAP or 0 end
	return (v.step == G.index and NOW_H or ROW_H) + more, 0
end

local function build(page)
	page.title:SetWordWrap(false)
	page.pace = K.text(page, "small", "OVERLAY", "RIGHT")
	page.pace:SetPoint("TOPRIGHT", -NR.book.INK_R, NR.book.NOTE_Y)
	page.ink = 430
	page.prog = D.bar(page, 2)
	page.prog:SetPoint("TOPLEFT", NR.book.INK_L, -(NR.book.TOP - 9))
	page.prog:EnableMouse(true)
	if page.prog.SetHitRectInsets then page.prog:SetHitRectInsets(0, 0, -5, -5) end
	page.prog:SetScript("OnEnter", function(self) NR.window.routeTip(self) end)
	page.prog:SetScript("OnLeave", K.hideTip)
	steplist = B.hung(page, makeRow, paintRow, tall, 22)
	B.list = steplist
	page.none = K.text(page, "small")
	page.none:SetPoint("TOPLEFT", steplist, "TOPLEFT", NR.book.INK_L - NR.book.SHEET_L, -4)
	page.none:SetPoint("RIGHT", page, "RIGHT", -NR.book.INK_R, 0)
	page.filter = K.choice(page, {
		{ "all", "All" }, { "todo", "To do" }, { "skipped", "Skipped", "Steps you skipped by hand" },
		{ "closed", "Left out", "Quests skipped because of your pace, level or reputation" },
	}, 18, function() return filter end, function(key) filter = key steplist.offset = 0 NR.book.redraw() end)
	page.filter:SetPoint("TOPLEFT", NR.book.INK_L, -(NR.book.TOP + 6))
	local e = CreateFrame("EditBox", nil, page)
	page.search = e
	searchBox = e
	page.tops = { e, page.filter, page.prog, page.pace }
	if e.SetAutoFocus then e:SetAutoFocus(false) end
	if e.SetMaxLetters then e:SetMaxLetters(60) end
	if e.SetTextInsets then e:SetTextInsets(30, 8, 0, 0) end
	e.focused = false
	e.glass = K.glyph(e, "search", 15, "ARTWORK")
	e.glass:SetPoint("CENTER", e, "LEFT", 16, 0)
	e.hint = K.text(e, "small")
	e.hint:SetPoint("LEFT", 30, 0)
	e.hint:SetPoint("RIGHT", -8, 0)
	e.hint:SetWordWrap(false)
	e.hint:SetText("Search steps...")
	e:SetScript("OnEscapePressed", function(self)
		local txt = (self.GetText and self:GetText()) or ""
		if txt ~= "" or query ~= "" then
			B.search("")
		elseif self.ClearFocus then
			self:ClearFocus()
		end
	end)
	e:SetScript("OnEnterPressed", function(self)
		if self.ClearFocus then self:ClearFocus() end
	end)
	e:SetScript("OnTextChanged", function(self, user)
		local txt = (self.GetText and self:GetText()) or ""
		if self.hint then self.hint:SetShown(txt == "") end
		if not user then return end
		if txt ~= query then B.search(txt) end
	end)
	e:SetScript("OnEditFocusGained", function(self)
		self.focused = true
		styleSearch(page)
	end)
	e:SetScript("OnEditFocusLost", function(self)
		self.focused = false
		styleSearch(page)
	end)
	styleSearch(page)
end

NR.book.add("steps", { folder = "NakisEmber_Routes", label = "Steps", glyph = "book", title = "Step by step", name = "NakisRoadBrowser", detail = true,
	build = build, draw = draw, style = styleSearch, opened = function() picked = nil clearSearch() B.toNow() end,
	-- the filter and the search share a line; on a narrow page the search steps down under it
	layout = function(page, w, h)
		local bk = NR.book
		local ink = w - bk.INK_L - bk.INK_R
		page.ink = ink
		page.title:ClearAllPoints()
		page.title:SetPoint("TOPLEFT", bk.PAD, bk.titleY())
		page.title:SetWidth(ink)
		page.prog:SetWidth(ink)
		page.filter:lay(ink)
		local fw = page.filter:GetWidth() or 200
		local top, x = bk.TOP + 3, fw + 22
		if ink - x < 130 then top, x = top + 34, 0 end
		page.search:ClearAllPoints()
		page.search:SetPoint("TOPLEFT", bk.INK_L + x, -top)
		page.search:SetSize(ink - x, 30)
		top = top + 30 + 14
		steplist.top = top
		steplist:ClearAllPoints()
		steplist:SetPoint("TOPLEFT", bk.SHEET_L, -top)
		steplist.tall = h - top - 26
		steplist:SetSize(w - bk.SHEET_L - bk.SHEET_R, steplist.tall)
	end,
	-- another page hands you a step: it is picked, and scrolled into view
	focus = function(_, i)
		if not (G.route and G.route.steps[i]) then return end
		picked, filter = i, "all"
		clearSearch()
		B.fill()
		local st = B.stopOf(i)
		if st then folded[st.first] = false end
		B.view()
		for k, v in ipairs(view) do if v.step == i then steplist.offset = math.max(0, k - 5) break end end
		B.wantNow = nil
	end })
function B.pick(i) picked = i NR.book.redraw() end      -- for the tests, and for anything that wants to show a step

function B.toggle()
	if not G.route then NR.say("no route for this zone yet.") return end
	NR.book.toggle("steps")
end
function B.draw() NR.book.redraw() end
