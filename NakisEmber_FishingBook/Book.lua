-- The book itself: brown leather, two pages, seven thumb tabs, a ribbon, and leaves that really turn. It is the Fishing
-- page of the road book (NR.book hosts it: size, place, closing). A turning leaf
-- is the page cut in a row of upright strips; for every moment of the turn each strip's four corners are moved to
-- where a bending sheet of paper would have them, the free edge going first and the rest rolling after it, with a
-- little perspective and the light falling off as it stands up. Under it the new page already lies there, and the
-- old one stays until the leaf comes down on it. Nothing runs except while a leaf is in the air.
local NR = _G.EmbertraceFishingHost
if not NR or not NR.kit then return end
local K, F = NR.kit, NR.fishing
local J = F.j
local ART = J.ART
local B = { chapters = {}, order = {} }
J.book = B

B.READS = 12.5                         -- how tall its letters must be on your screen, in pixels (spec.fit)
B.W, B.H = 1084, 680                   -- the open book as it is drawn; B.lay fits it to the page it lies on
B.BIG = 1.35                           -- ... and never more than this times its size
B.PW, B.PH = 498, 624                  -- one page
B.TEXT_W, B.TEXT_H = 404, 516          -- what is written on, inside a page
B.INNER, B.OUTER, B.TOP = 48, 46, 58   -- from the spine, from the outside edge, from the page's head
B.TURN = 0.52                          -- seconds for one leaf
local STRIPS = 14

local win, turner, page               -- page: the road book's Fishing page, all of it leather
local function up() return win ~= nil and page:IsShown() and NR.book.isOpen("fishing") or false end
local pages = {}                       -- pages.left / pages.right: the frame of each page
local at = { chapter = false, n = 1 }  -- where the book is open
local shown = {}                       -- the sheet lying on each side
local tabs = {}

-- ---------------------------------------------------------------- chapters
function B.chapter(key, spec)
	spec.key = key
	spec.made = { left = {}, right = {} }
	if not B.chapters[key] then B.order[#B.order + 1] = key end
	B.chapters[key] = spec
	table.sort(B.order, function(a, b) return (B.chapters[a].order or 50) < (B.chapters[b].order or 50) end)
end
local function spreadsOf(key)
	local c = B.chapters[key]
	local ok, list = pcall(c.spreads)
	if not ok then NR.caught(list) return {} end
	return list
end
-- a page by number, or by the name its chapter gave it
local function find(key, page)
	local list = spreadsOf(key)
	if type(page) == "string" then
		for i, s in ipairs(list) do if s.name == page or s.also == page then return i, list end end
		page = 1
	end
	return math.max(1, math.min(#list, page or 1)), list
end
-- how deep in the whole book a page lies: says which way to turn, and how thick each side is
local function depth(key, n)
	local d, all, here = 0, 0, 0
	for _, k in ipairs(B.order) do
		local c = #spreadsOf(k)
		if k == key then here = d + n end
		d = d + c
		all = all + c
	end
	return here, math.max(1, all)
end

-- ---------------------------------------------------------------- the way through a chapter
-- At the foot of every left page stand the parts of the chapter you are in: a click turns there, the one you are in is
-- inked. A chapter names them in spec.parts(): { { "Lures", "lures" }, ... }, the words and the page they begin at.
local function partsOf(key, n, list)
	local c = B.chapters[key]
	if not c.parts then return nil end
	local ok, t = pcall(c.parts, n, list)
	if not ok then NR.caught(t) return nil end
	local on, from = t.on, 0
	if not on then
		for i, p in ipairs(t) do
			local at = find(key, p[2])
			if at <= n and at > from then on, from = i, at end
		end
	end
	return t, on
end
local WIDE, GAP = 386, 24              -- the room between the turning corner and the spine, and what lies between two parts
function B.footer(page, key, n, list)
	local t, on = partsOf(key, n, list)
	local row = page.parts
	local count = t and #t > 1 and #t or 0
	local wide = 0
	for i = 1, count do
		local b = row[i]
		if not b then
			b = J.link(page, "", function(self) if self.to then B.go(self.key, self.to) end end, { role = "folio" })
			b.dot = J.text(b, "folio", "faint", "CENTER")
			b.dot:SetText("\194\183")
			b.here = J.line(b, "ember", 0.7)      -- under the one you are in
			b.here:SetPoint("TOPLEFT", b.t, "BOTTOMLEFT", 0, -1)
			b.here:SetPoint("TOPRIGHT", b.t, "BOTTOMRIGHT", 0, -1)
			row[i] = b
		end
		b.key, b.to = key, i ~= on and t[i][2] or false      -- (its own chapter: it can still be seen while a leaf goes over to another)
		b.ink = i == on and "ink" or "teal"
		b.hot = b.hot and i ~= on or false
		b:set(t[i][1]):off(false)
		b:EnableMouse(i ~= on)
		b.here:SetShown(i == on)
		wide = wide + b:GetWidth()
	end
	local gap = count > 1 and math.min(GAP, (WIDE - wide) / (count - 1)) or 0
	local x = (B.PW - wide - gap * (count - 1)) / 2
	for i, b in ipairs(row) do
		b:SetShown(i <= count)
		if i <= count then
			b:ClearAllPoints()
			b:SetPoint("BOTTOMLEFT", math.floor(x + 0.5), 19)
			b.dot:SetShown(i > 1 and gap >= 16)      -- (many parts: the gaps alone keep them apart)
			b.dot:SetPoint("CENTER", b, "LEFT", -gap / 2, 0)
			x = x + b:GetWidth() + gap
		end
	end
end
-- where the next page is, or the one before: the corner says it under the pointer
function B.ahead(d)
	local key, n = at.chapter, at.n + d
	local list = spreadsOf(key)
	if n < 1 or n > #list then
		for i, k in ipairs(B.order) do if k == key then local c = B.chapters[B.order[i + d]] return c and c.name end end
	end
	local t, on = partsOf(key, n, list)
	local _, now = partsOf(key, at.n, list)
	return t and on and on ~= now and t[on][1] or d > 0 and "Next page" or "Page before"
end

-- ---------------------------------------------------------------- what lies on a page
local function put(side, key, n, list)
	local c, page = B.chapters[key], pages[side]
	list = list or spreadsOf(key)
	local s = list[n]
	local kind = s and s[side]
	local old = shown[side]
	local sheet = c.sheets and kind and c.sheets[kind]
	local p
	if sheet then
		p = c.made[side][kind]
		if not p then
			p = CreateFrame("Frame", nil, page)
			p:SetPoint("TOPLEFT", side == "left" and B.OUTER or B.INNER, -B.TOP)
			p:SetSize(B.TEXT_W, B.TEXT_H)
			p.w, p.h, p.side = B.TEXT_W, B.TEXT_H, side
			c.made[side][kind] = p
			local ok, err = pcall(sheet.build, p, side)
			if not ok then NR.caught(err) end
		end
	end
	if old and old ~= p then old:Hide() end
	shown[side] = p or false
	if p then
		p:Show()
		local ok, err = pcall(sheet.paint, p, s.arg, side)
		if not ok then NR.caught(err) end
	end
	-- the head of the page, and its number in its chapter
	page.head:SetText(s and s.bare and "" or side == "left" and (s and s.head) or side == "right" and (s and s.headRight) or "")
	if side == "left" then B.footer(page, key, n, list)
	else
		-- (a long chapter may count within the part you are in)
		local at, all = n, #list
		if c.within then at, all = c.within(n, list) end
		page.folio:SetText(s and ("Pages %d and %d of %d"):format(at * 2 - 1, at * 2, all * 2) or "")
	end
	local more
	if side == "left" then more = n > 1 or key ~= B.order[1] else more = n < #list or key ~= B.order[#B.order] end
	page.corner.can = more
	if not more then page.corner:lift(false, true) end
	page.corner.hint:SetShown(more)
end

-- ---------------------------------------------------------------- the leaf in the air
local leaves = {}
local DEEP = 2300                      -- how far off the eye is
local X, Z, PHI = {}, {}, {}           -- where each cut of the leaf is: across, up, and which way it faces

local function newLeaf(k)
	local f = CreateFrame("Frame", nil, win)
	f:SetFrameLevel(win:GetFrameLevel() + 60 + k * 3)
	f:SetPoint("CENTER", win, "CENTER")
	f:SetSize(2, 2)
	f.shade, f.casts = {}, { left = true, right = true }
	for i, side in ipairs({ "left", "right" }) do      -- the shadow it throws on the page either side
		local t = K.flat(f, "BACKGROUND", i)
		t.c1, t.c2 = CreateColor(0.06, 0.03, 0.01, 0), CreateColor(0.06, 0.03, 0.01, 0)
		t.side = side
		f.shade[side] = t
	end
	f.s = {}
	for i = 1, STRIPS do
		local t = f:CreateTexture(nil, "ARTWORK", nil, i - 9)
		if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false) t:SetTexelSnappingBias(0) end
		t.c1, t.c2 = CreateColor(1, 1, 1, 1), CreateColor(1, 1, 1, 1)
		t.pic, t.turned = false, false
		f.s[i] = t
	end
	f:Hide()
	leaves[k] = f
	return f
end

local function light(phi)
	local s = math.sin(phi)
	if phi < math.pi / 2 then return 1 - 0.34 * s * s end                   -- the side you were reading, turning from the lamp
	return 0.68 + 0.32 * (1 - s) ^ 0.8 + 0.04 * s * (phi / math.pi)          -- its back, coming round into the light
end

-- Lays leaf `f` out at `t` of its turn, 0 flat on the right, 1 flat on the left. `o`: w, h, front and back pictures,
-- stiff (a cover does not bend).
local function pose(f, t, o)
	local w, h, n = o.w, o.h, STRIPS
	local ds, lag = w / n, o.stiff and 0 or 0.36
	local x, z = 0, 0
	for i = 0, n do
		-- the free edge goes first, the spine last
		local p = (t - lag * (1 - i / n)) / (1 - lag)
		p = p < 0 and 0 or p > 1 and 1 or p
		local phi = math.pi * p * p * (3 - 2 * p)
		if i > 0 then
			local mid = (phi + PHI[i - 1]) / 2
			x, z = x + math.cos(mid) * ds, z + math.sin(mid) * ds
		end
		X[i], Z[i], PHI[i] = x, z, phi
	end
	local top, foot = h / 2, -h / 2
	local far, near, high = 0, 0, 0
	local lap = t > 0 and t < 1 and 1.3 or 0      -- a hair over the next strip, so no light shows between two; not when it fades: twice as thick there, it shows as lines
	for i = 1, n do
		local a, b = i - 1, i
		local fa, fb = 1 / (1 - Z[a] / DEEP), 1 / (1 - Z[b] / DEEP)
		local xa, xb, la, lb = X[a] * fa, X[b] * fb, Z[a] * 0.035, Z[b] * 0.035
		local ta, ba, tb, bb = top * fa + la, foot * fa + la, top * fb + lb, foot * fb + lb
		local s = f.s[i]
		local back = (PHI[a] + PHI[b]) / 2 > math.pi / 2
		local turned = xb < xa
		local ca, cb = light(PHI[a]), light(PHI[b])
		if turned then xa, xb, ta, tb, ba, bb, ca, cb = xb, xa, tb, ta, bb, ba, cb, ca end
		local pic = back and o.back or o.front
		if s.pic ~= pic then s:SetTexture(pic) s.pic = pic end
		if s.turned ~= turned or s.n ~= n then
			local u1, u2 = a / n, b / n
			if turned then s:SetTexCoord(u2, u1, 0, 1) else s:SetTexCoord(u1, u2, 0, 1) end
			s.turned, s.n = turned, n
		end
		-- the strip rests as a plain box, and its corners are moved from there
		s:ClearAllPoints()
		s:SetPoint("TOPLEFT", f, "CENTER", xa, top)
		local wide = math.max(0.5, xb - xa) + lap
		s:SetSize(wide, h)
		s:SetVertexOffset(1, 0, ta - top)
		s:SetVertexOffset(2, 0, ba - foot)
		s:SetVertexOffset(3, 0, tb - top)
		s:SetVertexOffset(4, 0, bb - foot)
		s.c1:SetRGBA(ca, ca * 0.985, ca * 0.955, 1)
		s.c2:SetRGBA(cb, cb * 0.985, cb * 0.955, 1)
		s:SetGradient("HORIZONTAL", s.c1, s.c2)
		s:Show()
		far, near, high = math.max(far, xa, xb), math.min(near, xa, xb), math.max(high, Z[b])
	end
	-- shadows: on the page it is leaving, and on the one it comes down on
	local lift = high / w
	for side, s in pairs(f.shade) do
		local x1, room
		if side == "right" then x1, room = far, w - far else x1, room = near, w + near end
		local reach = math.min(room, 30 + 110 * lift)
		local dark = 0.42 * math.min(1, lift * 2.2) * (side == "right" and 1 or math.min(1, t * 1.6))
		local seen = reach > 2 and dark > 0.02 and f.casts[side] and not (o.bare and side == "left")      -- (no page there yet to fall on)
		s:SetShown(seen)
		if seen then
			s:ClearAllPoints()
			s:SetSize(reach, h - 8)
			if side == "right" then
				s:SetPoint("LEFT", f, "CENTER", x1, 0)
				s.c1:SetRGBA(0.06, 0.03, 0.01, dark) s.c2:SetRGBA(0.06, 0.03, 0.01, 0)
			else
				s:SetPoint("RIGHT", f, "CENTER", x1, 0)
				s.c1:SetRGBA(0.06, 0.03, 0.01, 0) s.c2:SetRGBA(0.06, 0.03, 0.01, dark)
			end
			s:SetGradient("HORIZONTAL", s.c1, s.c2)
		end
	end
	return math.min(far, -near)      -- how far it reaches over the spine on both sides: 0 while it only lies on one
end
B.pose = function(k, t, o) local f = leaves[k] or newLeaf(k) f:Show() pose(f, t, o) return f end      -- (the picture tool holds one still)

local PAPER = { w = B.PW, h = B.PH, front = ART .. "leaf", back = ART .. "leaf" }
local FIRST = { w = B.PW, h = B.PH, front = PAPER.front, back = PAPER.back, bare = true }      -- no page on the left yet
B.PAPER, B.FIRST = PAPER, FIRST

-- The ribbon lies on the pages, so a leaf that is low goes under it, never over half of it. In the middle of a turn the leaf
-- stands high over the spine and hides it: it gives way there and is back before the leaf is down.
local function ribbonUnder(over) win.ribbon:SetAlpha(1 - math.max(0, math.min(1, (over - 4) / 36))) end

local late = false                     -- something changed while a leaf was in the air: painted when it is down
local turning                          -- { at, dur, gap, n leaves, back, o, cover(), done() }
local EASE_IN, EASE_OUT = 0.05, 0.12   -- the leaf comes up out of the page it lies on, and sinks into the one it lands on
local function smooth(p) return p * p * (3 - 2 * p) end
local function finish()
	if not turning then return end
	local t = turning
	turning = nil
	turner:SetScript("OnUpdate", nil)
	for _, f in ipairs(leaves) do f:Hide() f:SetAlpha(1) end
	ribbonUnder(0)
	if t.cover then t.cover() end
	if t.done then t.done() end
	for _, p in pairs(pages) do      -- the mouse may still be on the corner that was pressed
		local c = p.corner
		if c.can and c:IsVisible() and c:IsMouseOver() then c:lift(true) end
	end
	if late then late = false B.redraw() end
end
B.finish = finish
function B.turning() return turning and true or false end
local function step(_, dt)
	local t = turning
	if not t then turner:SetScript("OnUpdate", nil) return end
	if not J.moving() then return finish() end
	t.at = t.at + math.min(dt or 0.016, 0.05)       -- a hitch must not eat the turn
	local now = t.at - (t.cover and EASE_IN or 0)
	if t.cover then
		-- still lying flat: it only has to come up over the page that was there
		leaves[1]:SetAlpha(math.min(1, t.at / EASE_IN))
		if now < 0 then return end
		leaves[1]:SetAlpha(1)
		local cover = t.cover
		t.cover = nil
		t.at = now
		cover()
	end
	local last, over = nil, 0
	-- of several leaves only one throws a shadow on each side: the one nearest to the page there
	local low, high = t.n, 1
	for k = t.n, 1, -1 do
		local p = (now - (k - 1) * t.gap) / t.dur
		if p < 1 then low = k end
		if p > 0 and k > high then high = k end
	end
	for k = 1, t.n do
		local p = math.max(0, math.min(1, (now - (k - 1) * t.gap) / t.dur))
		last = p
		local f = leaves[k]
		f:SetShown(k == 1 or p > 0)
		if f:IsShown() then
			-- the ones that are over lie on top of each other the other way round
			f:SetFrameLevel(win:GetFrameLevel() + 60 + (p < 0.5 and (t.n - k) or (t.n + k)) * 2)
			f.casts[t.back and "right" or "left"], f.casts[t.back and "left" or "right"] = k == low, k == high
			over = math.max(over, pose(f, t.back and 1 - smooth(p) or smooth(p), t.o))
		end
	end
	ribbonUnder(over)
	if last < 1 then return end
	-- down: the page is painted under it, and it sinks in
	if t.done then local done = t.done t.done = nil done() end
	if turning ~= t then return end
	for k = 1, t.n - 1 do leaves[k]:Hide() end
	local left = 1 - (now - (t.n - 1) * t.gap - t.dur) / EASE_OUT
	if left <= 0 then return finish() end
	leaves[t.n]:SetAlpha(left)
end
-- Sends `n` leaves over. cover(): the first leaf lies on the page now, lay the new one under it; done(): the last is down.
local function send(n, back, o, dur, cover, done)
	finish()
	if not J.moving() then
		if cover then cover() end
		if done then done() end
		return
	end
	for k = 1, n do if not leaves[k] then newLeaf(k) end end
	turning = { at = 0, dur = dur, gap = 0.075, n = n, back = back, o = o, cover = cover, done = done }
	local f = leaves[1]
	f:SetAlpha(cover and 0 or 1)
	f:Show()
	pose(f, back and 1 or 0, o)
	turner:SetScript("OnUpdate", NR.timed(step))
end
function B.turning() return turning ~= nil end

-- ---------------------------------------------------------------- the window
-- the dyes of the leather tabs: at rest, under the mouse, the one you are in
local DYE = { rest = { 0.58, 0.35, 0.21 }, hot = { 0.78, 0.50, 0.31 }, on = { 1, 0.86, 0.62 } }
local function dye(t, on, ink, a)
	local c = on and DYE.on or t.hot and DYE.hot or DYE.rest
	t.bg:SetVertexColor(c[1], c[2], c[3], 1)
	J.paint(t.i, ink, a)
	J.ink(t.t, ink, a)
end
local function dressTabs()
	local a = NR.skin().accent
	for _, key in ipairs(B.order) do
		local t = tabs[key]
		if t then
			local on = at.chapter == key
			t.on = on
			t:SetWidth(on and 136 or t.hot and 130 or 124)
			dye(t, on, on and "ink" or "paper", 1)
		end
	end
	if win.ribbon then win.ribbon.t:SetVertexColor(0.22 + a[1] * 0.54, 0.12 + a[2] * 0.45, 0.10 + a[3] * 0.45, 1) end
end
local made = 0
local function newTab(icon, name)
	local t = CreateFrame("Button", nil, win.under)
	t:SetSize(124, 46)
	t.hot, t.on = false, false
	t.bg = J.art(t, "tab", "BACKGROUND")
	local k = made % 8                    -- each its own piece of the hide
	made = made + 1
	t.bg:SetTexCoord(k % 2 / 2, (k % 2 + 1) / 2, math.floor(k / 2) / 4, (math.floor(k / 2) + 1) / 4)
	t.bg:SetAllPoints()
	t.i = J.icon(t, icon, 20, "paper")
	t.i:SetPoint("CENTER", t, "LEFT", 29, 0)
	t.t = J.text(t, "tab", "paper")
	t.t:SetPoint("LEFT", 44, 0)
	t.t:SetText(name)
	return t
end
local function makeTab(key, i)
	local c = B.chapters[key]
	local t = newTab(c.icon, c.name)
	t:SetPoint("TOPLEFT", win.under, "TOPRIGHT", -16, -(40 + (i - 1) * 52))
	t:SetScript("OnEnter", function(self) self.hot = true dressTabs() if c.tip then K.tip(self, c.name, c.tip, "ANCHOR_RIGHT") end end)
	t:SetScript("OnLeave", function(self) self.hot = false dressTabs() J.tipEnds(self) end)
	t:SetScript("OnClick", NR.timed(function() if at.chapter == key then B.go(key, 1) else B.go(key, B.left and B.left[key] or 1) end end))
	tabs[key] = t
	return t
end
-- the two at the foot switch something on your screen: a brass stud is lit while it is out
local function makeSwitch(icon, name, tip, get, set, y)
	local t = newTab(icon, name)
	t:SetPoint("BOTTOMLEFT", win.under, "BOTTOMRIGHT", -16, y)
	t.stud = J.art(t, "dot", "OVERLAY")
	t.stud:SetSize(14, 14)
	t.stud:SetPoint("CENTER", t, "RIGHT", -17, 0)
	function t:dress()
		self.on = get() and true or false
		self:SetWidth(self.hot and 130 or 124)
		dye(self, false, "paper", (self.on or self.hot) and 1 or 0.85)
		self.stud:SetVertexColor(1, 0.86, 0.5, self.on and 1 or 0)
	end
	t:SetScript("OnEnter", function(self) self.hot = true self:dress() local a, b = tip() K.tip(self, a, b, "ANCHOR_RIGHT") end)
	t:SetScript("OnLeave", function(self) self.hot = false self:dress() J.tipEnds(self) end)
	t:SetScript("OnClick", NR.timed(function(self) set() self:dress() local a, b = tip() K.tip(self, a, b, "ANCHOR_RIGHT") end))
	return t
end

local function makePage(side)
	local left = side == "left"
	local p = CreateFrame("Frame", nil, win)
	p:SetSize(B.PW, B.PH)
	p:SetPoint(left and "RIGHT" or "LEFT", win, "CENTER", 0, 0)
	p:SetFrameLevel(win:GetFrameLevel() + 20)
	p.paper = J.art(p, "page", "BACKGROUND")
	p.paper:SetAllPoints()
	if left then p.paper:SetTexCoord(1, 0, 0, 1) end
	-- the leaves under this one and their shade on the leather: the paper's own shape, each a little further out (thickness)
	p.under = {}
	for i, c in ipairs({ { 0.8, 0.74, 0.66, 1 }, { 0.6, 0.53, 0.45, 1 }, { 0, 0, 0, 0.5 } }) do
		local t = J.art(p, "page", "BACKGROUND", -1 - i)
		t:SetSize(B.PW, B.PH)
		t:SetVertexColor(c[1], c[2], c[3], c[4])
		if left then t:SetTexCoord(1, 0, 0, 1) end
		p.under[i] = t
	end
	p.head = J.text(p, "label", "faint", "CENTER")
	p.head:SetPoint("TOP", left and -2 or 2, -27)
	p.folio = J.text(p, "folio", "soft", "CENTER")
	p.folio:SetPoint("BOTTOM", left and -2 or 2, 21)
	p.parts = {}
	-- the outside bottom corner turns the page
	local c = CreateFrame("Button", nil, p)
	c:SetSize(50, 50)                                        -- (clear of the links at the foot of the page)
	c:SetPoint(left and "BOTTOMLEFT" or "BOTTOMRIGHT", left and 3 or -3, 4)
	c.can = true
	c.fold = J.art(c, "dog", "OVERLAY")
	if left then c.fold:SetTexCoord(1, 0, 0, 1) end
	c.fold:Hide()
	c.hint = J.icon(c, left and "back" or "next", 20, "ink")
	c.hint:SetPoint("CENTER", left and 2 or -2, 1)
	c.up, c.goal = 0, 0                                      -- how far it is lifted, and where to
	function c:pose()
		local e = self.up * self.up * (3 - 2 * self.up)
		self.fold:SetShown(e > 0)
		self.fold:SetSize(math.max(1, 50 * e), math.max(1, 50 * e))
		self.fold:SetPoint(left and "BOTTOMLEFT" or "BOTTOMRIGHT", (left and 14 or -14) * (1 - e), 14 * (1 - e))      -- (it grows out of the page's own corner, which is a round one)
		self.fold:SetAlpha(math.min(1, e * 5))
		self.hint:SetAlpha(0.85 * math.max(0, 1 - e * 3))
	end
	local rise = NR.timed(function(self, dt)
		local d = math.min(dt or 0.016, 0.05) / (self.goal == 1 and 0.22 or 0.16)
		self.up = self.goal == 1 and math.min(1, self.up + d) or math.max(0, self.up - d)
		self:pose()
		if self.up == self.goal then self:SetScript("OnUpdate", nil) end
	end)
	function c:lift(on, now)                                 -- it curls up under the pointer and sinks back, from wherever it is
		self.goal = on and 1 or 0
		if now or not J.moving() then self.up = self.goal self:pose() end
		self:SetScript("OnUpdate", self.up ~= self.goal and rise or nil)
	end
	c:pose()
	c:SetScript("OnEnter", function(self) if self.can and not turning then self:lift(true) K.tip(self, B.ahead(left and -1 or 1), nil, "ANCHOR_TOP") end end)
	c:SetScript("OnLeave", function(self) self:lift(false) J.tipEnds(self) end)
	c:SetScript("OnHide", function(self) self:lift(false, true) end)
	c:SetScript("OnClick", NR.timed(function(self) self:lift(false, true) if left then B.back() else B.next() end end))
	p.corner = c
	pages[side] = p
	return p
end

-- Fits the open book to the page: the leather fills it, the paper lies in the middle, the tabs stand out at its edge.
function B.lay(p, w, h)
	if not win then return end
	local s = math.max(0.5, math.min(B.BIG, w / B.W, h / B.H))
	local ts = math.max(0.8, math.min(1, s))
	local other = s ~= win:GetScale() or ts ~= win.under:GetScale()
	win:SetScale(s)
	win.under:SetScale(ts)
	if other then K.remeasure() K.resnap() end      -- whole pixels are others now
end

function B.build(p, spec)
	page = p
	spec.bare, spec.over, spec.out, spec.slimAt, spec.minW, spec.minH = true, 150, 122, 168 + B.W, 800, 500
	spec.keeps = "fishBook"
	-- A tall, narrow book made the two pages tiny in a slab of leather. Where they would be too
	-- small to read, this page opens as wide as they need, up to their own size and the card beside it, and only as tall
	-- as a good rim of leather round them. The card never makes it too small to read: then it may lie on it.
	function spec.fit(w, h, maxW)
		local book = NR.book
		local at, screen = book.scale(), K.px(UIParent)
		local now = math.min((w - book.railW(w)) / B.W, 0.98 * h / B.H)
		local reads = B.READS * screen / (K.sizeOf(14) * at)
		if now >= reads then return w, h end
		local want, card = book.RAIL_SLIM + B.W * math.min(1 / at, 0.88 * h / B.H), _G.NakisRoadWindow
		local left, right = card and card:IsShown() and card:GetLeft(), card and card:GetRight()
		if type(left) == "number" and type(right) == "number" then          -- (in the book's own units, like the place it is kept at)
			local k = card:GetEffectiveScale() / (UIParent:GetEffectiveScale() * at)
			left, right = left * k, right * k
			local kept, wide = NakisRoadSettings.bookAt, UIParent:GetWidth() / at
			local mid, room = wide / 2 - 40, want
			kept = type(kept) == "table" and kept[1]
			if left > (kept or mid) then room = (kept and left - kept or 2 * (left - mid)) - (kept and 1 or 2) * (spec.out + 8)
			elseif right <= (kept or mid) then room = kept and wide - right - spec.out or 2 * (mid - right) end
			want = math.min(want, math.max(room, book.RAIL_SLIM + math.ceil(B.W * reads)))
		end
		w = math.max(w, math.min(maxW, want))
		return w, math.min(h, math.max(spec.minH, (w - book.railW(w)) * B.H / B.W * 1.12))
	end
	function spec.rim() return (NR.book.HEIGHT - B.PH * win:GetScale()) / 2 end      -- the leather under the paper: what stands there hides nothing
	spec.ink = J.INK.paper                 -- the close mark and the grip lie on the leather
	p.title:SetText("")
	win = CreateFrame("Frame", "EmbertraceFishingBook", p)
	B.win = win
	win:SetSize(B.W, B.H)
	win:SetPoint("CENTER")
	win:SetFrameLevel(p:GetFrameLevel() + 8)
	win:EnableMouseWheel(true)
	win:SetScript("OnMouseWheel", NR.timed(function(_, d) if turning or B.mapped and B.mapped() then return end if d < 0 then B.next() else B.back() end end))
	-- what stands out from under the leather: the thumb tabs
	win.under = CreateFrame("Frame", nil, p)
	win.under:SetAllPoints()
	win.under:SetFrameLevel(p:GetFrameLevel() + 1)
	-- the leather, in two halves that meet in the spine
	win.half = {}
	for _, side in ipairs({ "left", "right" }) do
		local h, left = CreateFrame("Frame", nil, p), side == "left"
		h:SetPoint(left and "TOPLEFT" or "TOPRIGHT")
		h:SetPoint(left and "BOTTOMRIGHT" or "BOTTOMLEFT", p, "BOTTOM")
		h:SetFrameLevel(p:GetFrameLevel() + 6)
		h.board = J.art(h, "board", "BACKGROUND")
		h.board:SetAllPoints()
		h.board:SetTexCoord(left and 0 or 0.5, left and 0.5 or 1, 0, 1)
		win.half[side] = h
	end
	makePage("left") makePage("right")
	for i, key in ipairs(B.order) do makeTab(key, i) end
	-- the ribbon keeps your place: it lies over the spine and goes back to today's page
	local r = CreateFrame("Button", nil, win)
	r:SetSize(26, 118)
	r:SetPoint("TOP", win, "TOP", 0, 2)
	r:SetFrameLevel(win:GetFrameLevel() + 90)      -- (over every leaf in the air, under the unfolded map)
	r.t = J.art(r, "ribbon", "ARTWORK")
	r.t:SetPoint("TOPLEFT", -9, 0) r.t:SetPoint("BOTTOMRIGHT", 9, -8)
	r.t:SetTexCoord(0, 1, 0, 0.716)
	r:SetScript("OnEnter", function(self) K.tip(self, "Back to today's page", "Where to fish right now", "ANCHOR_RIGHT") end)
	r:SetScript("OnLeave", J.tipEnds)
	r:SetScript("OnClick", NR.timed(function() B.go("journey", "today") end))
	win.ribbon = r
	-- the ring and the little journal are switched here
	win.ring = makeSwitch("line", "Ring", function() return NR.opt("fishRing") and "Put the ring of buttons away" or "Show the ring of buttons", "One button to cast and reel in, with lures and the rest around it" end,
		function() return NR.opt("fishRing") end, function() F.ring(not NR.opt("fishRing")) end, 78)
	win.slip = makeSwitch("slip", "Mini", function() return NR.opt("fishSlip") and "Put the little journal away" or "Show the little journal", "What you catch and what it's worth, in a small corner of your screen" end,
		function() return NR.opt("fishSlip") end, function() F.slip(not NR.opt("fishSlip")) end, 26)
	turner = CreateFrame("Frame", nil, win)
	win:SetScript("OnHide", NR.timed(function()
		finish()
		NR.tips.hide()
		if up() then return end                -- (the whole screen was hidden for a moment)
		B.live = false
		if B.unmap then B.unmap(true) end
		if not NR.book.isOpen() then B.cold = true J.sound("shut") end
	end))
	NR.onSkin(dressTabs)
	F.listen(function(what, ...)
		if not up() then return end
		local c = B.chapters[at.chapter]
		if what == "catch" and c and c.catch then local ok, err = pcall(c.catch, ...) if not ok then NR.caught(err) end end
		if what ~= "in" and what ~= "early" then B.redraw() end
	end)
end

-- how thick the book lies on each side
local function thickness()
	local here, all = depth(at.chapter, at.n)
	local f, px = here / all, K.px(win)
	for side, p in pairs(pages) do
		local w, out = 3 + 4 * (side == "left" and f or 1 - f), side == "left" and -1 or 1
		for i, x in ipairs({ w / 2, w, w + 3 }) do p.under[i]:SetPoint("CENTER", math.floor(x / px + 0.5) * px * out, -i * px) end
	end
end

-- ---------------------------------------------------------------- turning
-- opt.quick: no leaf (a redraw of the same page)
function B.go(key, page, opt)
	if not up() then return B.open(key, page) end
	key = B.chapters[key] and key or at.chapter or B.order[1]
	if B.unmap then B.unmap() end            -- (the large map belongs to the page it was opened from)
	local n, list = find(key, page)
	if key == at.chapter and n == at.n then return B.redraw(true) end
	finish()
	local was = at.chapter and depth(at.chapter, at.n) or 0
	local now = depth(key, n)
	local back = now < was
	at.chapter, at.n = key, n
	B.left = B.left or {}
	B.left[key] = list[n] and list[n].name or n
	dressTabs()
	thickness()
	NR.tips.hide()
	local first, last = back and "left" or "right", back and "right" or "left"
	J.sound("page")
	local far = math.abs(now - was)
	send(far >= 6 and 3 or far >= 2 and 2 or 1, back, PAPER, B.TURN, function() put(first, key, n, list) end, function() put(last, key, n) end)
end
function B.next()
	if not at.chapter then return end
	local n = #spreadsOf(at.chapter)
	if at.n < n then return B.go(at.chapter, at.n + 1) end
	for i, k in ipairs(B.order) do if k == at.chapter and B.order[i + 1] then return B.go(B.order[i + 1], 1) end end
end
function B.back()
	if not at.chapter then return end
	if at.n > 1 then return B.go(at.chapter, at.n - 1) end
	for i, k in ipairs(B.order) do if k == at.chapter and B.order[i - 1] then return B.go(B.order[i - 1], 9999) end end
end
-- Painted again where it is open: at most once a frame, and never under a leaf (it lands on fresh pages anyway).
local due = false
local function again()
	due = false
	if not up() then return end
	if turning then late = true return end
	local list = spreadsOf(at.chapter)
	at.n = math.max(1, math.min(#list, at.n))
	put("left", at.chapter, at.n, list)
	put("right", at.chapter, at.n, list)
	win.ring:dress() win.slip:dress()
	if B.remap then B.remap() end
	NR.tips.refresh()
end
function B.redraw(now)
	if not up() then return end
	if now or not (C_Timer and C_Timer.After) then return again() end
	if due then return end
	due = true
	C_Timer.After(0, NR.timed(again))
end

function B.isOpen(key) return up() and B.live and (not key or at.chapter == key) or false end
function B.where() return at.chapter, at.n end

-- B.open: the road book turns to its Fishing page, and B.shown lays the pages out there.
local opened, want = false, {}
B.live, B.cold = false, true           -- lying open now; and the whole book was shut before
function B.open(key, name)
	if up() and B.live then if key then return B.go(key, name) end return end
	want.key, want.page = key, name
	NR.book.open("fishing")
end
function B.shown()
	local key, name = want.key, want.page
	want.key, want.page = nil, nil
	if B.live then if key then B.go(key, name) else B.redraw() end return end
	if not key then key, name = at.chapter or "journey", at.chapter and at.n or "today" end
	key = B.chapters[key] and key or B.order[1]
	local n, list = find(key, name)      -- (a chapter may lay itself out anew here: nobody reads it yet)
	B.live = true
	at.chapter, at.n = key, n
	dressTabs()
	thickness()
	win.ring:dress() win.slip:dress()
	J.sound(B.cold and "open" or "page")
	B.cold = false
	local first = not opened
	opened = true
	-- the first time since you logged in the first leaf turns; after that the book simply lies there
	if first and J.moving() then
		put("right", key, n, list)
		pages.left:Hide()
		send(1, false, FIRST, 0.62, nil, function()
			pages.left:Show()
			put("left", key, n)
			B.came()
		end)
	else
		put("left", key, n, list) put("right", key, n, list)
		B.came()
	end
end
-- the book has come to rest open: a chapter may have something to show (the Journey stamps a page you finished)
function B.came()
	local c = B.chapters[at.chapter]
	if c and c.opened then local ok, err = pcall(c.opened) if not ok then NR.caught(err) end end
end
function B.close() if up() then NR.book.close() end end
function B.toggle(key, name) if up() then B.close() else B.open(key, name) end end
