-- Page.lua: the page itself: sizes and places, the beam with the guild's name, the tabs, which list and which paper is up, Escape,
-- the quiet line. The lists are P.boards[name] ("board" "yours" "bank" "done"), the papers P.sheets[name] ("errand" "pay" "note" "pin").
--   P.boards[name] = { build(f), layout(f, g), draw(f, g), hide(f) }      f: a frame of its own over the whole page, shown and hidden from here
--   P.sheets[name] = { build(s), layout(s, g), draw(s, id), closed(s) }   s: a frame of its own, exactly the paper's inner size. s.paper: the whole paper round it
--   build once, layout when it is shown and at every new size (make nothing there), draw after each of them and after every change. All but draw may be missing.
--   g.w g.h            the page
--   g.small            small notes and small writing: under 770 wide or 560 high, or the whole hall a good bit smaller than it was painted
--   g.x g.y g.bw g.bh  the room for notes or rows, from the page's top left, y down
--   g.fy               the line under them (21 high): pages on the left, when we last heard news
--   g.sw g.sh g.tight  the paper's inner size: 486 x 410, or tight: 466 x 328
--   g.day              the light look
--   U.page.turn(name)  another list.   U.page.show(what, id) a paper, nil: back to the board (nil, true: without a sound).   U.page.view, .paper, .id: what is up
--   What leaves goes out softly under what comes: a list (leave), the words on a paper (past), the paper itself (G.shut). It counts as gone at once.
--   U.page.soon()      draw again, once, next frame.   U.hint(text): one quiet line, for as long as it takes to read (only while the page is up)
local NR = _G.EmbertraceGuildHost
if not NR or not NR.guild or not NR.guild.hall then return end
local U, K = NR.guild, NR.kit
local P = U.hall
local B, S, C = U.board, U.say, P.C
local G = { view = "board", paper = false, id = false, up = false, boards = {}, papers = {} }
local min, max, floor = math.min, math.max, math.floor
local g = { small = false, day = false }
G.g = g
local top, host, page             -- the beam and the strip; the open paper; the page
local HOST, BOOK = "EmbertraceGuildSheet", "NakisRoadBook"
local going, last = false, {}     -- what was written on a paper that is on its way out and still to be seen; and which one it was
local past = false                -- other words came on the same paper: these are still fading under them
local cover                       -- nothing on a list that leaves can be pressed any more
local rests = 0                   -- counts the papers that were shut (host.rest)
local ox, oy = 0, 0               -- from the page's corner to the next whole screen pixel (sharp)

-- ---------------------------------------------------------------- may there be a board at all?
local EMPTY = {
	noguild = { "An empty hall", "You are not in a guild just now. A guild is a group of players who help each other. Once you join one, you can ask for things here, or help somebody out and get paid for it." },
	soon = { "One moment", "The game hasn't said yet which guild is yours. It never takes long." },
	off = { "The board is put away", "Guild errands are turned off." },
	trial = { "Nothing pinned here yet", "Trial accounts can't send messages, so you can only read along. Notes show up here when guildmates pin them." } }
local function closed()              -- why there is nothing to show, or nil
	if not (IsInGuild and IsInGuild()) then return "noguild" end
	if not NR.opt("guildErrands") then return "off" end
	if not U.mark() or not B.there() then return "soon" end
	return G.view == "board" and U.people.trial() and #B.list("board") == 0 and B.hidden() == 0 and "trial" or nil
end
local function mayPay() local me = U.people.me() return me and U.people.mayPay(me) and true or false end

-- ---------------------------------------------------------------- the quiet line
local said = 0
local function hint(text)
	if not text or not page then return end
	local h, room = G.line, G.paper and (g.tight and 325 or g.sw) or g.bw
	local from = h:IsShown() and h.t:GetText() == text and h:GetAlpha() or 0      -- (said twice, it stays)
	h.t:SetWidth(0)
	h.t:SetText(text)
	local w = min(P.wide(h.t) + 4, room - 36)
	h.t:SetWidth(w)
	local tall = max(20, h.t:GetStringHeight() or 20) + (G.paper and g.tight and 10 or 14)
	h:SetSize(w + 36, tall)
	h:ClearAllPoints()
	if G.paper and g.h - host.py - host:GetHeight() >= tall + 22 then h:SetPoint("TOP", host, "BOTTOM", 0, -14)      -- on the floor, under the paper
	elseif G.paper and g.tight then h:SetPoint("BOTTOMLEFT", host, "BOTTOMLEFT", 30, 54)      -- no room there: over the paper's buttons, clear of the words above and at the right
	elseif G.paper then h:SetPoint("BOTTOM", host, "BOTTOM", 0, 77)
	else h:SetPoint("TOP", page, "TOPLEFT", g.x + g.bw / 2, -min(g.fy + 27, g.h - 10 - tall)) end
	said = said + 1
	local mine = said
	h:Show()
	K.fade(h, from, 1, P.moving() and 0.15 or 0)
	C_Timer.After(max(5, min(10, 2 + #text / 16)), NR.timed(function() if mine == said then K.fade(h, 1, 0, P.moving() and 0.3 or 0, function() if mine == said then h:Hide() end end) end end, "GuildHall line"))
end
local function hush(now)
	said = said + 1
	local h, mine = G.line, said
	if h and h:IsShown() then K.fade(h, h:GetAlpha(), 0, not now and P.moving() and 0.1 or 0, function() if mine == said then h:Hide() end end) end
end

-- ---------------------------------------------------------------- building: once
local TABS = { { "board", "The board" }, { "yours", "Yours" }, { "bank", "Guild bank" }, { "done", "Done" } }
local function tab(strip, name, label)
	local b = CreateFrame("Button", nil, strip)
	b.name, b.n, b.on, b.hot = name, 0, false, false
	b.t = P.word(b, "head", 20, "soft")
	b.t:SetText(label) b.t:SetPoint("LEFT")
	b.line = K.flat(b, "ARTWORK")
	b.line:SetPoint("BOTTOMLEFT", 0, 1) b.line:SetPoint("BOTTOMRIGHT", 0, 1) K.thin(b.line, "h", 2)
	b.num = CreateFrame("Frame", nil, b)
	b.num:SetPoint("LEFT", b.t, "RIGHT", 7, 1)
	P.plate(b.num, 5):set("badge", 1)
	b.num.t = P.word(b.num, "bold", 13.5, "badgeInk", "CENTER") b.num.t:SetPoint("CENTER")
	function b:set(on, n, size)
		self.on, self.n = on, n or 0
		P.size(self.t, size)
		self.num:SetShown(self.n > 0)
		self.num.t:SetText(self.n)
		local nw = P.snap(P.wide(self.num.t) + 12, self)
		self.num:SetSize(nw, 19)
		self:SetSize(P.snap(P.wide(self.t) + (self.n > 0 and nw + 7 or 0), self), 34)
		self.line:SetShown(on)
		K.paint(self.line, g.day and { 1, 0.79, 0.54 } or C.accent)
		P.ink(self.t, (on or self.hot) and "title" or "soft")
	end
	b:SetScript("OnClick", NR.timed(function(self) if G.view ~= self.name then P.sound("page") end G.turn(self.name) end, "GuildHall tab"))
	b:SetScript("OnEnter", NR.timed(function(self)
		self.hot = true
		P.ink(self.t, "title")
		NR.tips.box(self, function(b) if self.n > 0 then b.plain(self.n == 1 and "One of these waits for you." or self.n .. " of these wait for you.") end end, "ANCHOR_TOP")
	end, "GuildHall tab"))
	b:SetScript("OnLeave", NR.timed(function(self) self.hot = false P.ink(self.t, self.on and "title" or "soft") NR.tips.leave() end, "GuildHall tab"))
	return b
end
-- Escape: the game closes every window on its list at once, so while a paper is up it stands there in the book's place
local function swap(from, to) for i, name in ipairs(UISpecialFrames or {}) do if name == from then UISpecialFrames[i] = to return end end end
local function there() local f = NR.book.frame or _G.NakisRoadBook return page:IsShown() and (not f or f:IsShown()) end
local function lay(dy) host.dy = dy host:SetPoint("TOPLEFT", page, "TOPLEFT", host.px + ox, -host.py + dy + oy) end
-- The book can be dragged to half a pixel, and a line one pixel high that falls on a half may not be drawn at all. So all that hangs
-- here starts from a whole pixel. Asked for when the page opens, is laid out or was dragged, never while it only stands there.
local function place(f) f:ClearAllPoints() f:SetPoint("TOPLEFT", page, "TOPLEFT", ox, oy) f:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", ox, oy) end
local function sharp()
	local l, t = page:GetLeft() or 0, page:GetTop() or 0
	local x, y = P.snap(l, page) - l, P.snap(t, page) - t
	if math.abs(x - ox) < 0.001 and math.abs(y - oy) < 0.001 then return end
	ox, oy = x, y
	place(top)
	for _, f in pairs(G.boards) do place(f) end
	if host.px then lay(host.dy) end
end
local function gone()              -- the words that were leaving are out of sight
	local f = past
	past = false
	if f then f:Hide() K.fade(f, 1, 1, 0) host.still:Hide() end
end
local function fadeOut(f)          -- (for that moment nothing on the paper can be pressed: the second half of a double click was meant for the old words)
	if not P.moving() then return f:Hide() end
	past = f
	host.still:Show()
	K.fade(f, f:GetAlpha(), 0, 0.06, function() if past == f then gone() end end)
end
local function away()             -- the paper that was leaving is out of sight
	local f = going
	going = false
	host.still:Hide()
	if f then f:Hide() end
	if host:IsShown() then host:Hide() end      -- (one that still counts as shown would eat the next Escape)
end
function G.build(p, spec)
	page = p
	spec.bare, spec.ink = true, { 1, 0.95, 0.89 }
	-- the whole hall, always: it opens as large as the book is, never smaller than the painting's own size (the usual book), and a pull at the
	-- corner makes all of it larger or smaller. The rail shows its marks alone here at every size, so that nothing jumps on the way
	local rail = NR.book.RAIL_SLIM
	spec.slimAt, spec.keeps = NR.book.MAX_W + 1, "guildBook"
	function spec.shape(w, h, maxW, maxH, least)
		local a, b = P.scene.whole(w - rail, h, maxW - rail, maxH, least)
		if a then return a + rail, b end
		return w, h
	end
	function spec.fit(w, h, maxW, maxH) return spec.shape(w, h, maxW, maxH, 1) end
	p.title:SetText("") p.note:SetText("")
	P.scene.build(p)
	local at = p:GetFrameLevel() or 2
	top = CreateFrame("Frame", nil, p)
	place(top) top:SetFrameLevel(at + 4)
	G.top = top
	-- the beam
	local beam = CreateFrame("Frame", nil, top)
	G.beam, beam.shade = beam, { K.flat(beam, "BACKGROUND"), K.flat(beam, "BACKGROUND") }
	beam.shade[1]:SetPoint("TOPLEFT") beam.shade[1]:SetPoint("BOTTOMRIGHT", beam, "BOTTOM") beam.shade[2]:SetPoint("TOPLEFT", beam, "TOP") beam.shade[2]:SetPoint("BOTTOMRIGHT")
	NR.dusk.fade(beam.shade[1], "HORIZONTAL", { 0.19, 0.08, 0.02 }, 0, { 0.19, 0.08, 0.02 }, 0.62) NR.dusk.fade(beam.shade[2], "HORIZONTAL", { 0.19, 0.08, 0.02 }, 0.62, { 0.19, 0.08, 0.02 }, 0)
	beam.t = P.word(beam, "head", 27, "beam", "CENTER")
	beam.t:SetPoint("CENTER")
	if beam.t.SetShadowOffset then beam.t:SetShadowOffset(0, 1) end                -- cut into the wood: the dark is on its upper edge
	beam.gems = { NR.dusk.mark(beam, "gem", 10, "ARTWORK"), NR.dusk.mark(beam, "gem", 10, "ARTWORK") }
	beam.gems[1]:SetPoint("RIGHT", beam.t, "LEFT", -16, 0) beam.gems[2]:SetPoint("LEFT", beam.t, "RIGHT", 16, 0)
	-- the strip
	local strip = CreateFrame("Frame", nil, top)
	G.strip, strip.tabs = strip, {}
	for i, t in ipairs(TABS) do strip.tabs[i] = tab(strip, t[1], t[2]) end
	strip.pin = P.button(strip, function() G.show("pin") end, { h = 30, sound = false })      -- (the paper sounds when it opens)
	-- nothing here
	local none = CreateFrame("Frame", nil, top)
	none.a, none.b = P.word(none, "head", 24, "title", "CENTER"), P.word(none, "plain", 17, "soft", "CENTER")
	none.a:SetPoint("BOTTOM", none, "CENTER", 0, 26) none.b:SetPoint("TOP", none.a, "BOTTOM", 0, -8)
	none.on = P.button(none, function() NR.setOpt("guildErrands", true) G.soon() end, {})
	none.on:SetPoint("TOP", none.b, "BOTTOM", 0, -18) none.on:set("Turn them on")
	none:Hide()
	G.none = none
	-- the paper, whatever is written on it
	host = CreateFrame("Frame", HOST, p)
	host:Hide()
	host:SetFrameLevel(at + 20) host:EnableMouse(true)
	host.sheet = P.paper(host, "sheet")
	G.host = host
	local x = CreateFrame("Button", nil, host)
	x:SetSize(30, 30) x:SetPoint("TOPRIGHT", -12, -10) x:SetFrameLevel(at + 34)
	x.i = K.glyph(x, "close", 13) x.i:SetPoint("CENTER") K.paint(x.i, C.ink2)
	x:SetScript("OnEnter", function(self) K.paint(self.i, C.hot) end)
	x:SetScript("OnLeave", function(self) K.paint(self.i, C.ink2) end)
	x:SetScript("OnClick", NR.timed(function() G.show(nil) end, "GuildHall paper"))
	host.x = x
	P.scene.dark:SetScript("OnMouseDown", function(self) self.typed = P.typing or P.let == GetTime() end)      -- (the box hears of the mouse first)
	P.scene.dark:SetScript("OnClick", NR.timed(function(self) if GetTime() - (host.since or 0) < 0.35 then return end if self.typed then self.typed = false if P.typing then P.typing:ClearFocus() end else G.show(nil) end end, "GuildHall paper"))
	host.dy, host.still = 0, CreateFrame("Frame", nil, host)      -- while a paper leaves, nothing on it can be pressed any more
	host.still:SetAllPoints() host.still:SetFrameLevel(at + 35) host.still:EnableMouse(true) host.still:Hide()
	host.rest = CreateFrame("Frame", nil, p)      -- and just after it, nothing under it: the second half of a double click was meant for the paper
	host.rest:SetAllPoints() host.rest:SetFrameLevel(at + 35) host.rest:EnableMouse(true) host.rest:Hide()
	host:SetScript("OnHide", NR.timed(function(self)
		if G.paper and self:IsShown() and there() then return end                      -- Alt-Z: everything is only out of sight
		if G.paper then hush() G.shut() elseif going then away() end                         -- Escape, or the page went
	end, "GuildHall paper"))
	cover = CreateFrame("Frame", nil, p)
	cover:SetFrameLevel(at + 5) cover:EnableMouse(true) cover:EnableMouseWheel(true) cover:Hide()
	-- the quiet line
	local line = CreateFrame("Frame", nil, p)
	line:SetFrameLevel(at + 36) line:Hide()
	P.plate(line, 9):set("plate", 1, "plateRim", 1)      -- (it may lie over words)
	line.t = P.word(line, "plain", 16, "plateInk", "CENTER") line.t:SetPoint("CENTER")
	G.line = line
	p:HookScript("OnShow", NR.timed(function() G.wake() end, "GuildHall page"))
	p:HookScript("OnHide", NR.timed(function() G.sleep() end, "GuildHall page"))
	p:GetParent():HookScript("OnDragStop", NR.timed(function() if G.up then sharp() end end, "GuildHall page"))
	K.onRemeasure(function() if G.up and g.w then G.layout(page, g.w, g.h) end end)
	B.onChange(function() G.soon() end)
end

-- ---------------------------------------------------------------- up and away
function G.wake()
	if G.up then return end
	G.up, G.new, U.hint = true, true, hint
	P.takeUp()
	P.banner.read()
	G.soon()                          -- (Alt-Z: whatever came while all was out of sight)
end
local off
function G.sleep()
	if not G.up then return end
	for name, f in pairs(G.boards) do if f.leaves then off(name) end end
	G.up, U.hint = false, nil
	P.landing = false
	hush(true)
	if G.paper and not there() then G.shut() elseif going then away() end
	P.scene.dim(G.paper and true or false, true)
	B.looked()
	NR.tips.hide()
	P.letGo()
end
-- Walking in: the hall, then its light, then the papers one after another; all of it in under half a second.
local walked = false
local function rise(f, wait, secs)
	f:SetAlpha(0)
	C_Timer.After(wait, NR.timed(function() K.fade(f, 0, 1, P.moving() and secs or 0) end, "GuildHall walk in"))
end
function G.opened()
	G.wake()
	sharp()
	if not G.new then return end      -- (also asked for when the page is open already)
	G.new = false
	U.people.look()
	if P.moving() then
		if not walked then
			K.fade(P.scene.layer("wall"), 0, 1, 0.2)
			rise(P.scene.layer("light"), 0.08, 0.2) rise(top, 0.1, 0.15)
			P.arriving = { 0.14, 0.025, 0.1 }
		else P.arriving = { 0.04, 0.02, 0.1 } end
	end
	walked = true
	if U.newer and not G.told then G.told = true hint("Somebody in the guild has a newer Embertrace. A few things may look plain here until you have it too.") end
end
local waiting = false
function G.soon()
	if waiting or not G.up then return end
	waiting = true
	C_Timer.After(0, NR.timed(function() waiting = false if G.up and NR.book.isOpen("guild") then NR.book.redraw() end end, "GuildHall draw"))
end

-- ---------------------------------------------------------------- places
function G.layout(p, w, h)
	local s = P.scene
	s.layout(w, h)
	local k, x0, y0 = s.k, s.x, s.y
	local small = w < 770 or h < 560 or k < 0.95      -- (three of the large notes don't fit side by side any more)
	g.w, g.h, g.small = w, h, small
	local strip = P.snap(((small and 95 or 102) - y0) * k, p)
	g.x = floor(max(19, (278 - x0) * k))
	g.bw = floor(min(w - 19, (822 - x0) * k)) - g.x
	g.y = strip + (small and 39 or 44)
	g.fy = floor(min((566 - y0) * k - 21, h - 28))
	g.bh = g.fy - g.y
	g.tight = w < 612 or h < 490
	g.sw, g.sh = g.tight and 466 or 486, g.tight and 328 or 410
	-- the beam: narrower where the pennants hang from it
	local beam, wide = G.beam, s.near and 510 or 374
	s.at(beam, 553 - wide / 2, 44, wide, 38)
	P.size(beam.t, 27 * min(1.3, k))
	G.strip:ClearAllPoints()
	G.strip:SetPoint("TOPLEFT", top, "TOPLEFT", P.snap(g.x, p), -strip) G.strip:SetSize(g.bw, 34)
	G.none:ClearAllPoints()
	G.none:SetPoint("TOPLEFT", top, "TOPLEFT", g.x, -g.y) G.none:SetSize(g.bw, g.bh)
	G.none.b:SetWidth(min(430, g.bw - 40))
	cover:ClearAllPoints() cover:SetPoint("TOPLEFT", p, "TOPLEFT", g.x - 10, -g.y + 4) cover:SetSize(g.bw + 20, g.fy + 25 - g.y)
	-- the paper: over the middle of the board
	local pw, ph = g.tight and 524 or 572, g.tight and 360 or 470
	local px, py = floor(max(13, min(w - 13 - pw, (550 - x0) * k - pw / 2))), floor(max(8, (h - ph) / 2 - (g.tight and 0 or 3)))
	host:SetSize(pw, ph)
	host.px, host.py = P.snap(px, host), P.snap(py, host)
	host:ClearAllPoints()
	lay(host.dy)
	sharp()
	host.sheet:turn(g.tight and "sheet-s" or "sheet") host.sheet:lay()
	for name, f in pairs(G.papers) do G.lay(name, f) end
	if G.boards[G.view] then G.lay(G.view, G.boards[G.view]) end
	G.cross()
	hush()
	G.soon()                          -- (a new size holds more notes, or fewer)
end
function G.lay(name, f)
	local s = P.sheets[name]
	if f.paper then
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", host, "TOPLEFT", P.snap(g.tight and 30 or 44, f), -P.snap(g.tight and 16 or 33, f)) f:SetSize(g.sw, g.sh)
	else s = P.boards[name] end
	if s and s.layout then s.layout(f, g) end
end
function G.cross()                -- the book's own cross goes where the paper's cross would lie on it
	local x = _G.NakisRoadBook and _G.NakisRoadBook.close
	if x then x:SetShown(not (G.paper and G.up and host.px + host:GetWidth() > g.w - 48 and host.py < 44)) end
end

-- ---------------------------------------------------------------- lists and papers
local function part(name, list, parent, level)
	local own = list == P.sheets and G.papers or G.boards
	local f = own[name]
	if not f then
		f = CreateFrame("Frame", nil, parent)
		f:SetFrameLevel(level)
		if own == G.papers then f.paper = host else place(f) end
		f:Hide()
		own[name] = f
		if list[name].build then list[name].build(f) end
		G.lay(name, f)
	end
	return f
end
local function drawBoard()
	local b = P.boards[G.view]
	if b then b.draw(part(G.view, P.boards, page, page:GetFrameLevel() + 5), g) end
end
local function level(f, up)          -- where a list stands: 5 over the page, and under all of the next one while it leaves
	f:SetFrameLevel(page:GetFrameLevel() + up)
	if f.cast then f.cast:lay() end
	local any = false
	for _, o in pairs(G.boards) do any = any or o.leaves end
	cover:SetShown(any)
end
function off(name)
	local f, b = G.boards[name], P.boards[name]
	if not f or not f:IsShown() then return end
	f:Hide()
	if f.leaves then f.leaves = false P.run(f, 0, function() f:SetAlpha(1) end) level(f, 5) end
	if b.hide then b.hide(f) end
end
-- The old list goes out under the new one, slowly at first: until the new papers are there, the wall would be dark between them.
local function leave(name)
	local f = G.boards[name]
	if not f or not f:IsShown() or not P.moving() or not f:IsVisible() then return off(name) end
	local a = f:GetAlpha()
	K.fade(f, a, a, 0)
	f.leaves = true
	level(f, 1)
	P.run(f, 0.1, function(k) f:SetAlpha(a * (1 - k * k)) end, function() off(name) end)
end
local function back(f)               -- asked for again before it was gone: it turns round from where it is
	local a = f:GetAlpha()
	f.leaves = false
	level(f, 5)
	P.run(f, 0.1, function(k) f:SetAlpha(a + (1 - a) * k) end)
end
function G.turn(name)
	if G.paper then G.show(nil) end
	if name == "bank" and not mayPay() then name = "board" end
	if name == G.view then return G.soon() end
	NR.tips.leave() hush()
	leave(G.view)
	G.view = name
	if not page then return end
	local was = G.boards[name]
	if was and was.leaves then back(was)
	elseif P.moving() then P.arriving = { 0, 0.015, 0.1 } end
	if P.boards[name] and not (was and was:IsShown()) then
		local f = part(name, P.boards, page, page:GetFrameLevel() + 5)
		G.lay(name, f)
	end
	G.draw()
end
-- The paper is closed, by whatever way. That counts at once: Escape is the book's again and nothing on it can be pressed.
-- What you see of it leaves as softly as it came, unless the page itself is gone.
function G.shut(still)
	local was, here = G.paper, there()
	if not was then return end
	gone()
	local s, f = P.sheets[was], G.papers[was]
	going, last.what, last.id = f, was, G.id
	G.paper, G.id = false, false
	rests = rests + 1
	local mine = rests
	host.rest:SetShown(here)
	C_Timer.After(0.35, function() if mine == rests then host.rest:Hide() end end)
	swap(HOST, BOOK)
	if here and not still then P.sound("shut") end
	P.scene.dim(false, not here)
	NR.tips.leave()
	if s and s.closed then s.closed(f) end
	if here and P.moving() then
		local dy = host.dy
		host.still:Show() host:Show()      -- (Escape has hidden it)
		K.fade(host, host:GetAlpha(), 0, 0.1, away)
		P.run(page, 0.1, function(k) lay(dy - (6 + dy) * k * k) end)
	else away() end
	G.cross()
end
function G.show(what, id)
	if not page then return false end
	if not what then
		if not G.paper then return true end
		hush()
		G.shut(id)
		G.soon()
		return true
	end
	local s = P.sheets[what]
	if not s or not G.up or closed() and closed() ~= "trial" then return false end      -- (asked from a mailbox or a trade while the book is shut: it stays shut)
	local v = id and B.view(id)
	if id and (not v or v.state == "down") then
		hint("That note isn't on the board any more.")
		return false
	end
	hush()
	NR.tips.leave()
	gone()
	rests = rests + 1
	host.rest:Hide()
	local before, turned = G.paper, going      -- (turned: one was still leaving, and it turns round)
	if before then last.what, last.id = before, G.id
	elseif turned then
		going = false host.still:Hide()
		if turned == G.papers[what] then turned:Hide() else fadeOut(turned) end
	end
	if before and before ~= what then
		local old = P.sheets[before]
		if old.closed then old.closed(G.papers[before]) end
		fadeOut(G.papers[before])
	end
	G.paper, G.id = what, id or false
	local f = part(what, P.sheets, host, host:GetFrameLevel() + 1)
	G.lay(what, f)
	s.draw(f, id)
	f:Show()
	if v and (v.second or v.own and not v.say) and U.wire and U.wire.ask then U.wire.ask(id) end      -- (part of it is still with somebody else)
	if (before or turned) and (last.what ~= what or last.id ~= G.id) then K.fade(f, 0, 1, P.moving() and 0.12 or 0) end      -- other words on it
	if not before then
		local dy = turned and host.dy or 10
		P.scene.dim(true)
		swap(BOOK, HOST)
		host.since = GetTime()
		host:Show()
		P.sound("open")
		K.fade(host, turned and host:GetAlpha() or 0, 1, P.moving() and 0.14 or 0)
		P.run(page, 0.16, function(k) lay(dy * (1 - k) * (1 - k)) end)
	end
	G.cross()
	return true
end
function G.focus(_, id) if id then G.show("errand", id) end end

-- ---------------------------------------------------------------- drawing
function G.style(p, skin)
	local day = skin and skin.base and skin.base.light and true or false
	if G.skin == skin and g.day == day then return end      -- (the book asks at every hover of its rail too)
	G.skin, g.day = skin, day
	P.dress(day)
	P.scene.look(day)
	for _, t in ipairs(G.beam.shade) do t:SetShown(day) end
	for _, m in ipairs(G.beam.gems) do K.paint(m, day and { 1, 0.87, 0.6 } or { 0.69, 0.486, 0.243 }) end
	host.sheet:light(day and 1 or 0.97)
	G.soon()
end
local function guildName()
	local ok, name = pcall(GetGuildInfo or error, "player")
	return ok and type(name) == "string" and not U.dark(name) and name ~= "" and name or "The guild hall"
end
local function drawStrip()
	local yours, bank = B.waiting()
	local count, pays = { yours = yours, bank = bank }, mayPay()
	if G.view == "bank" and not pays then leave("bank") G.view = "board" if G.boards.board and G.boards.board.leaves then back(G.boards.board) end end
	local strip = G.strip
	local ok, why = B.mayPin()
	strip.pin:set("Pin an errand", not ok, not ok and (S.WHY[why] or S.WHY.refused) or nil)
	local room = g.bw - strip.pin:GetWidth() - 14
	local size, gap = g.small and pays and 18 or 20, g.small and pays and 13 or 20
	while true do
		local x = 0
		for i, t in ipairs(strip.tabs) do
			local on = TABS[i][1] ~= "bank" or pays
			t:SetShown(on)
			if on then
				t:set(G.view == t.name, count[t.name], size)
				t:SetPoint("LEFT", strip, "LEFT", P.snap(x, t), 0)
				x = x + t:GetWidth() + gap
			end
		end
		if x - gap <= room or size <= 14 then break end
		size, gap = size - 1, max(9, gap - 1)
	end
	strip.pin:SetPoint("RIGHT", strip, "RIGHT", 0, 0)
end
function G.draw()
	local beam = G.beam
	beam.t:SetText(guildName())
	P.fit(beam.t, beam:GetWidth() - 64, 15)
	local why = closed()
	G.strip:SetShown(not why or why == "trial")
	local none = G.none
	none:SetShown(why ~= nil)
	if why then
		if why ~= "trial" and G.paper then G.show(nil) end
		none.a:SetText(EMPTY[why][1]) none.b:SetText(EMPTY[why][2])
		none.on:SetShown(why == "off")
	end
	if not why or why == "trial" then drawStrip() end
	for name, f in pairs(G.boards) do if why or name ~= G.view and not f.leaves then off(name) end end
	if not why then
		drawBoard()
		local f = G.boards[G.view]
		if f and not f:IsShown() then f:Show() K.fade(f, 0, 1, P.moving() and walked and not P.arriving and 0.1 or 0) end
		P.scene.under(f and f.foot)
	end
	P.arriving, P.landing = false, false      -- (a note that found no place on the wall doesn't land later)
	if G.paper then
		local id = G.id
		local v = id and B.view(id)
		if id and (not v or v.state == "down") then
			G.show(nil)
			hint("That note just came down.")
		else P.sheets[G.paper].draw(G.papers[G.paper], id or nil) end
	end
end

U.page = G
