-- Embertrace: the road book. One window for everything that isn't the step in front of
-- you: every step of the zone, the journey on a map, the dungeons, your professions, the
-- quest-log tidy, your gear, your level splits, the other guides, the looks, the settings.
-- A rail of tabs down the left, one page showing at a time, and beside a page that lists
-- things, a pane that reads the one you picked.
--
-- The book has a size of its own: drag its bottom-right corner and every page lays itself
-- out again for the room it has (right-click the corner for the usual size). The size and
-- the place are kept for all your characters.
--
-- A page registers itself when its file loads:
--     NR.book.add("steps", { label = "Steps", glyph = "book", title = "Every step",
--         name = "NakisRoadBrowser", build = function(page) ... end,
--         layout = function(page, w, h) ... end, draw = function(page) ... end })
-- Nothing is built until the book is first opened, a page not until it is first shown,
-- and only the page you are looking at is ever laid out or redrawn.
--
-- A page may bring a cover of its own (the fishing journal): bare = true leaves out the title and its note,
-- slim = true folds the rail to its marks where the page needs the room (a book under spec.slimAt wide),
-- fit = function(w, h, maxW, maxH) returns the size it wants instead, where the one the book is kept at suits it badly,
-- keeps = the setting its own size goes to once you drag the corner on such a page (the other pages keep theirs),
-- shape = function(w, h, maxW, maxH) the nearest size it can be drawn at while you drag (a picture that keeps its shape),
-- out = how far it reaches past the window's right edge (kept on the screen), over = how high it stacks
-- (the close mark and the corner grip stay above it), ink = { r, g, b } for those two on its paper, minW and minH
-- the least it can be read at.

local _, NR = ...
if NR.twin then return end
local G = NR.guide
local K = NR.kit
local B = { pages = {}, order = {} }
NR.book = B

-- The size it opens at, and the least and most it can be dragged to.
-- The most is really the screen.
B.DEF_W, B.DEF_H = 1060, 640
B.MIN_W, B.MIN_H = 600, 380
B.MAX_W, B.MAX_H = 4000, 2400
B.WIDTH, B.HEIGHT = B.DEF_W, B.DEF_H          -- as it is now: pages read these when they lay out
-- The rail of tabs: words and marks on a roomy book, marks alone (the name on hover) on a
-- narrow one, so the page keeps the room.
B.RAIL_FULL, B.RAIL_SLIM, B.SLIM_AT = 168, 50, 820
B.RAIL, B.TOP = B.RAIL_FULL, 104
-- Where a page's title sits from the top, and the note under it.
B.TITLE_Y, B.NOTE_Y = -25, -66
function B.titleY() return B.TITLE_Y end
B.RADIUS = 10                 -- (the window's own corner: Art/glass-panel)
B.DETAIL, B.HERO = 410, 205                   -- the pane's width and its picture's height, as they are now
-- One set of margins for every page, so their edges agree from page to page.
--   PAD      words start this far in from the page's left
--   INK_L    the same; INK_R how far from the page's right everything ends
--   SHEET_L, SHEET_R  a list whose picked row lights up reaches this much further out on either side
--   PANE_L, PANE_R    the same two margins for the pane beside the page
B.PAD, B.SHEET_L, B.SHEET_R = 24, 10, 14
B.INK_L, B.INK_R = 24, 28
B.PANE_L, B.PANE_R = 22, 34
local frame, tabs, current = nil, {}, nil
local D = NR.dusk
local paint, ink = K.paint, K.ink
local STOP = { pickup = "pick", handin = "hand", job = "take" }          -- a line's icon that is one of the route's marks

-- Where each page sits on the rail, whatever order the files load in, and which shelf of
-- the rail it is on (a small gap and a hairline part the shelves): the road, things to do
-- off it, you, and the book itself. A page this list doesn't know goes after the ones it does.
local PLACE = { steps = 1, journey = 2, guides = 3, dungeons = 4, sixty = 5, log = 11, gear = 12, profs = 13, fishing = 14, farm = 15, rares = 16, guild = 17, splits = 21, embers = 22, looks = 31, settings = 32 }
local ALIAS = { side = "dungeons", professions = "profs", map = "journey" }   -- older names for a page still open it
B.SHELF_GAP = 16
-- the rail's own marks, one for each page
local ICON = { sixty = "peak", steps = "steps", journey = "journey", guides = "book", dungeons = "arch", profs = "hammer", fishing = "boat", log = "page", rares = "star", farm = "sprout",
	gear = "shield", guild = "people", splits = "watch", embers = "flame", looks = "palette", settings = "sliders" }

local function byPlace(a, b)
	local pa, pb = PLACE[a] or 50, PLACE[b] or 50
	if pa ~= pb then return pa < pb end
	return a < b
end
function B.add(key, spec)
	local new = not B.pages[key]
	if new then B.order[#B.order + 1] = key end
	spec.key = key
	B.pages[key] = spec
	table.sort(B.order, byPlace)
	-- a page that arrives once the book is built (Level 60, on the ding) gets its tab then
	if frame and B.makeTab and not tabs[key] then B.makeTab(key) B.placeRail() end
end
local function open_() return current and B.pages[current] or nil end      -- the page showing

local function clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end

-- The size the book is kept at, held to what fits on this screen.
function B.size()
	local s = NakisRoadSettings or {}
	local sw, sh = UIParent and UIParent.GetWidth and UIParent:GetWidth() or 0, UIParent and UIParent.GetHeight and UIParent:GetHeight() or 0
	local sc = B.scale()
	local spec = open_()
	local maxW = (sw and sw > 0) and math.max(B.MIN_W, math.min(B.MAX_W, sw / sc - 20 - (spec and spec.out or 0))) or B.MAX_W
	local maxH = (sh and sh > 0) and math.max(B.MIN_H, math.min(B.MAX_H, sh / sc - 20)) or B.MAX_H
	local minW, minH = spec and spec.minW or B.MIN_W, spec and spec.minH or B.MIN_H      -- (a page may need more room than the least)
	local own = spec and spec.keeps and s[spec.keeps]
	if type(own) ~= "table" then own = nil end
	local w, h = clamp(math.floor(tonumber(own and own[1] or s.bookW) or B.DEF_W), math.min(minW, maxW), maxW), clamp(math.floor(tonumber(own and own[2] or s.bookH) or B.DEF_H), math.min(minH, maxH), maxH)
	if spec and spec.fit and not own then w, h = spec.fit(w, h, maxW, maxH) elseif spec and spec.shape then w, h = spec.shape(w, h, maxW, maxH) end
	return math.floor(w), math.floor(h)
end

-- Does the page showing lie open at a size of its own, not the book's?
local function ownSize()
	local s, spec = NakisRoadSettings or {}, open_()
	local key = spec and spec.keeps
	if not key then return false end
	local own, w, h = s[key], B.size()
	if own then return true end
	s[key] = { tonumber(s.bookW) or B.DEF_W, tonumber(s.bookH) or B.DEF_H }
	local w2, h2 = B.size()
	s[key] = nil
	return w ~= w2 or h ~= h2
end

-- The pane beside a list takes a bit over a third of the room right of the rail.
function B.detailW(w)
	return math.floor(clamp((w - B.RAIL) * 0.46, 250, 620))
end

-- The rail's tab for a page (tests read it).
function B.tab(key) return tabs[key] end

-- How wide the rail is at this width.
function B.railW(w)
	local spec = open_()
	return (w or B.WIDTH) < (spec and spec.slimAt or B.SLIM_AT) and B.RAIL_SLIM or B.RAIL_FULL
end

B.SCALE_MIN, B.SCALE_MAX = 0.6, 2.0
function B.scale()
	local v = tonumber(NakisRoadSettings and NakisRoadSettings.bookScale) or 1
	return math.max(B.SCALE_MIN, math.min(B.SCALE_MAX, v))
end

-- The close mark sits in the window's corner, on every page the same.
function B.closeY() return -18 end

function B.gripInk(skin)
	local g = frame and frame.grip
	if not g then return end
	skin = skin or NR.skin()
	local own = open_()
	if own and own.ink then return paint(g.icon, own.ink, g.hot and 1 or 0.75) end      -- (it lies on the page's own cover)
	paint(g.icon, g.hot and skin.accent or skin.sub, g.hot and 1 or 0.6)
end

local function style(skin)
	if not frame then return end
	skin = skin or NR.skin()
	-- the book is plain in every theme, however its card is bound: one dark (or pale) ground, so a picture melts into it anywhere
	K.glass(frame, skin, skin.ground, skin.ground)
	B.gripInk(skin)
	frame.glass.rim:shown(false)
	local l = skin.rimInk or skin.line
	frame.edge.rim:set(K.GLASS .. "rim", l[1], l[2], l[3], skin.rimInk and 0.8 or 0.2)
	local own = open_()
	frame.close:style(skin)
	frame.close.dusk:SetVertexColor(skin.ground[1], skin.ground[2], skin.ground[3], own and own.ink and 0 or 0.75)
	if own and own.ink then paint(frame.close.icon, own.ink) end
	if B.shown then B.show(B.shown) elseif current and B.pages[current].detail then B.show(nil) end
	ink(frame.brand, skin.title)
	ink(frame.version, skin.dim)
	for _, key in ipairs(B.order) do
		local t = tabs[key]
		if t then
			local on = key == current
			D.lit(t, skin, on, t.hot, B.RAIL * 0.86)
			paint(t.icon, on and skin.warm or t.hot and skin.text or skin.soft, on and 1 or 0.85)
			ink(t.text, (on or t.hot) and skin.text or skin.soft)
		end
		local p = B.pages[key] and B.pages[key].frame
		if p then
			ink(p.title, skin.head)
			ink(p.note, skin.sub)
			if B.pages[key].style then NR.try(B.pages[key].style, p, skin) end
		end
	end
end
NR.onSkin(style)

-- Where the book sits and how big it is, kept when you let go of it.
local function keepPlace()
	if not (frame and NakisRoadSettings) then return end
	local left, top = frame:GetLeft(), frame:GetTop()
	if left and top then NakisRoadSettings.bookAt = { math.floor(left + 0.5), math.floor(top + 0.5) } end
	rawset(frame, "lent", nil)
end
-- Is it pushed in from the edge of the screen, away from the place you gave it (for a page that is wider than the others)?
local function pushed()
	local at, left, top = NakisRoadSettings and NakisRoadSettings.bookAt, frame:GetLeft(), frame:GetTop()
	return type(at) == "table" and left and top and (math.abs(left - at[1]) > 1 or math.abs(top - at[2]) > 1)
end
local function toPlace()      -- where you put it, else in the middle
	local at = NakisRoadSettings and NakisRoadSettings.bookAt
	frame:ClearAllPoints()
	if type(at) == "table" and tonumber(at[1]) and tonumber(at[2]) then
		frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", at[1], at[2])
	else
		frame:SetPoint("CENTER", UIParent, "CENTER", -40, 20)
	end
	rawset(frame, "lent", nil)
end

-- One page's fault stays with that page: it is caught, some words stand in its place, and the rail, the card and
-- every other page go on. (One page that couldn't be laid out left the whole book half open, and it opened
-- there again every time.) p.bad: what failed, "files" (not loaded), "build", "layout" or "draw".
local WHY = {
	files = "This page isn't loaded yet. Close the game all the way and start it again, and it will be here. If it stays away, put every NakisEmber folder in again.",
	page = "This page couldn't open. The rest of Embertrace is fine" .. (NR.forUs() and ", and what went wrong is written down to be fixed." or ". " .. NR.TELL),
	part = "This part couldn't open. The others are fine" .. (NR.forUs() and ", and what went wrong is written down to be fixed." or ". " .. NR.TELL),
}
function B.sorry(host, why, folder)      -- those words on `host`, or none; `folder`: whose files it needs
	local t = rawget(host, "sorry")
	if not why then if t then t:Hide() end return end
	if not t then
		t = K.text(host, "body")
		t:SetPoint("TOPLEFT", B.INK_L, -110) t:SetPoint("TOPRIGHT", -B.INK_R, -110)
		t:SetWordWrap(true)
		rawset(host, "sorry", t)
	end
	t:SetText(why == "files" and (folder and NR.gone(folder) or NR.gone("NakisEmber_Pages")) or WHY[why])
	ink(t, NR.skin().text)
	t:Show()
end
local function run(spec, what, ...)
	local p = spec.frame
	local bad = rawget(p, "bad")
	if bad == "files" or bad == "build" or (bad == "layout" and what == "draw") then return end
	if not spec[what] or NR.try(spec[what], p, ...) then
		if bad == what then rawset(p, "bad", nil) end
		if what == "draw" then rawset(p, "drawn", true) end
	-- a page that was drawn once keeps what is on it: its next drawing puts it right
	elseif what ~= "draw" or not rawget(p, "drawn") then rawset(p, "bad", what) end
end
local sheet      -- the sheet those words stand on, made the first time one is needed
local function settle(spec)      -- the page, or the words in its place
	local p = spec.frame
	local bad = rawget(p, "bad")
	if p:IsShown() == (bad and true or false) then p:SetShown(not bad) end
	if bad and not sheet then
		sheet = CreateFrame("Frame", nil, frame)
		sheet.title = K.text(sheet, "page")
		sheet.title:SetPoint("TOPLEFT", B.PAD, B.TITLE_Y)
		B.sheet = sheet
	end
	if not sheet then return end
	sheet:SetShown(bad and true or false)
	if not bad then return end
	sheet:ClearAllPoints()
	sheet:SetPoint("TOPLEFT", B.RAIL, 0) sheet:SetPoint("BOTTOMRIGHT")
	sheet.title:SetText(spec.title or spec.label)
	ink(sheet.title, NR.skin().head)
	B.sorry(sheet, bad == "files" and bad or "page", spec.folder)
	frame.detail:Hide()
end

-- Lays the book and the page showing out for the size it is kept at.
function B.layout()
	if not frame then return end
	local w, h = B.size()
	local other = w ~= B.WIDTH or h ~= B.HEIGHT
	B.WIDTH, B.HEIGHT = w, h
	B.RAIL = B.railW(w)
	B.DETAIL = B.detailW(w)
	-- the pane's picture: a share of its width, and never more than a quarter of a short book
	B.HERO = math.floor(clamp(math.min(B.DETAIL * 0.5, h * 0.33), 90, 300))
	frame:SetSize(w, h)
	local own = open_()
	if frame.SetClampRectInsets then frame:SetClampRectInsets(0, own and own.out or 0, 0, 0) end      -- what reaches past its edge stays on the screen too
	local top = (frame.detail:GetFrameLevel() or 1) + (own and own.over or 40)
	if frame.close and frame.close:GetFrameLevel() ~= top then frame.close:SetFrameLevel(top) frame.grip:SetFrameLevel(top) end
	if frame.detail then frame.detail:SetWidth(B.DETAIL) end
	B.placeRail()
	local spec = current and B.pages[current]
	local p = spec and spec.frame
	if p then
		p:ClearAllPoints()
		p:SetPoint("TOPLEFT", B.RAIL, 0)
		p:SetPoint("BOTTOMRIGHT", spec.detail and -B.DETAIL or 0, 0)
		run(spec, "layout", w - B.RAIL - (spec.detail and B.DETAIL or 0), h)
		settle(spec)
	end
	if other and frame:IsShown() and NR.arrow and NR.arrow.recheck then NR.arrow.recheck() end      -- (its words stay clear of the edge that moved)
end

-- Puts the rail's tabs, rules and corner words where the book's size wants them: full words
-- on a roomy book, marks alone on a narrow one, and the tabs drawn closer on a short one.
function B.placeRail()
	if not (frame and frame.shelfRules) then return end
	local rail, slim = B.RAIL, B.RAIL < B.RAIL_FULL
	local n, gaps = 0, #frame.shelfRules
	for _, key in ipairs(B.order) do if tabs[key] then n = n + 1 end end
	local room = (B.HEIGHT or B.DEF_H) - 70 - (slim and 34 or 54)            -- under the brand, over the corner words
	local step = clamp(math.floor((room - gaps * B.SHELF_GAP) / math.max(1, n)), 20, 28)
	if n * step + gaps * 6 > room then step = math.max(16, math.floor((room - gaps * 6) / n)) end      -- the shortest books: no tab over the corner words
	local gap = step < 28 and math.max(6, B.SHELF_GAP - (28 - step)) or B.SHELF_GAP
	frame.mark:ClearAllPoints()
	frame.mark:SetPoint("CENTER", frame, "TOPLEFT", slim and rail / 2 or 29, -33)
	frame.brand:SetShown(not slim)
	frame.version:SetShown(not slim)
	local y, ri = 71, 1
	for _, key in ipairs(B.order) do
		local t = tabs[key]
		if t then
			local r = frame.shelfRules[ri]
			if r and r.before == key then
				y = y + gap
				ri = ri + 1
			end
			t:SetSize(rail, step)
			local l = rawget(t, "lit")
			if l then l.wash:SetWidth(rail * 0.86) end
			t:ClearAllPoints()
			t:SetPoint("TOPLEFT", 0, -y)
			t.icon:ClearAllPoints()
			if slim then t.icon:SetPoint("CENTER", t, "LEFT", rail / 2, 0) else t.icon:SetPoint("CENTER", t, "LEFT", 29, 0) end
			t.text:SetShown(not slim)
			y = y + step
		end
	end
	B.railEnd = y
	local hidden = NakisRoadChar and NakisRoadChar.hidden and frame:IsShown() and true or false
	frame.cardBack:SetShown(hidden and not slim)
	frame.cardMark:SetShown(hidden and slim)
end

local function build()
	frame = CreateFrame("Frame", "NakisRoadBook", UIParent)
	local w, h = B.size()
	B.WIDTH, B.HEIGHT = w, h
	B.RAIL = B.railW(w)
	B.DETAIL = B.detailW(w)
	frame:SetSize(w, h)
	frame:SetScale(B.scale())
	K.resnap() K.remeasure()
	toPlace()
	frame:SetFrameStrata("HIGH")
	frame:SetClampedToScreen(true)
	frame:SetMovable(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", frame.StartMoving)
	-- the arrow's task line stays clear of the book: it looks again whenever the book shows, goes (Escape
	-- too, which hides it without B.close) or is dragged
	local function arrowLooks() if NR.arrow and NR.arrow.recheck then NR.arrow.recheck() end end
	frame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() keepPlace() arrowLooks() end)
	frame:HookScript("OnShow", arrowLooks)
	frame:HookScript("OnHide", arrowLooks)
	if UISpecialFrames then UISpecialFrames[#UISpecialFrames + 1] = "NakisRoadBook" end   -- Escape closes it
	frame.mark = K.ember(frame, 31)
	frame.brand = K.text(frame, "head")
	frame.brand:SetPoint("LEFT", frame, "TOPLEFT", 50, -33)
	frame.brand:SetText("Embertrace")
	frame.version = K.text(frame, "tiny")
	frame.version:SetPoint("BOTTOMLEFT", 22, 16)
	frame.version:SetText(NR.version)
	-- the card hidden by its own close mark: one quiet tap here brings it back
	frame.cardBack = K.textButton(frame, "Show the card", 110, "tiny", "The card comes back where it was.", function()
		if NakisRoadChar then NakisRoadChar.hidden = false end
		if NR.guide and NR.guide.onChange then NR.guide.onChange() end
		frame.cardBack:Hide()
		if frame.cardMark then frame.cardMark:Hide() end
	end)
	frame.cardBack:SetPoint("BOTTOMLEFT", 22, 36)
	frame.cardBack.t:ClearAllPoints()
	frame.cardBack.t:SetPoint("LEFT")
	frame.cardBack:Hide()
	frame.cardMark = K.iconButton(frame, "road", 12, "Show the card", function()
		if NakisRoadChar then NakisRoadChar.hidden = false end
		if NR.guide and NR.guide.onChange then NR.guide.onChange() end
		frame.cardBack:Hide() frame.cardMark:Hide()
	end)
	frame.cardMark:SetPoint("BOTTOM", frame, "BOTTOMLEFT", B.RAIL_SLIM / 2, 10)
	frame.cardMark:Hide()
	-- the detail pane: what you picked on the page, with its place on the map across the top
	local d = CreateFrame("Frame", "NakisRoadDetail", frame)
	frame.detail = d
	d:SetPoint("TOPRIGHT") d:SetPoint("BOTTOMRIGHT")
	d:SetWidth(B.DETAIL)
	-- its picture: the real place at dusk (s.scene), or the ground itself from above (s.at, s.map)
	d.scene = D.scene(d, "BACKGROUND", 1, "side", B.RADIUS, "right")
	d.scene:shown(false)
	d.banner = K.banner(d, B.HERO)
	d.banner:SetPoint("TOPLEFT", -8, 0) d.banner:SetPoint("TOPRIGHT")      -- (right of the list's own scroll track, never over it)
	D.clip(d.banner, B.RADIUS)
	-- the picture is a door: click it and the Journey page opens on that spot
	d.banner:EnableMouse(true)
	d.banner:SetScript("OnMouseUp", NR.timed(function()
		local s = B.shown
		if s and s.heroClick then s.heroClick() elseif s and s.at and NR.journey and NR.journey.lookAt then NR.journey.lookAt(s.at[1], s.at[2], s.at[3]) end
	end))
	d.banner:SetScript("OnEnter", function(self)
		local s = B.shown
		if s and (s.heroClick or s.at) then K.tip(self, s.heroTip or "Open this spot on the Journey map.", nil, "ANCHOR_LEFT") end
	end)
	d.banner:SetScript("OnLeave", K.hideTip)
	d.over = CreateFrame("Frame", nil, d)          -- its name is written over the foot of the picture
	d.over:SetAllPoints()
	d.over:SetFrameLevel((d.banner.over:GetFrameLevel() or 1) + 2)
	d.title = K.text(d.over, "pane", "OVERLAY")
	d.title:SetWordWrap(false)
	d.sub = K.text(d.over, "small")
	d.sub:SetWordWrap(false)
	d.chips = {}
	for i = 1, 4 do d.chips[i] = K.chip(d) end
	-- up to six figures in tiles, two or three across
	d.tiles = {}
	for i = 1, 6 do
		local t = CreateFrame("Frame", nil, d)
		t:SetSize(100, 42)
		t.v = K.text(t, "numBig")
		t.v:SetPoint("TOPLEFT", 0, 0)
		t.k = K.text(t, "tiny")
		t.k:SetPoint("TOPLEFT", t.v, "BOTTOMLEFT", 0, -1)
		t.k:SetPoint("RIGHT", -2, 0)
		t.k:SetWordWrap(false)
		d.tiles[i] = t
	end
	d.meter = K.flat(d, "ARTWORK")
	d.meter:SetHeight(3)
	d.fill = K.flat(d, "ARTWORK", 1)
	d.fill:SetHeight(3)
	d.bead = D.mark(d, "bead", 11, "ARTWORK", 2)
	d.bead:SetPoint("CENTER", d.fill, "RIGHT", 0, 0)
	d.facts = {}
	for i = 1, 6 do
		local f = { k = K.onPage(K.text(d, "small")), v = K.onPage(K.text(d, "small")) }
		f.v:SetWordWrap(false)
		f.k:SetWordWrap(false)
		d.facts[i] = f
	end
	d.lineRule = K.flat(d, "ARTWORK")
	K.thin(d.lineRule, "h", 1)
	d.head = K.text(d, "head")
	d.lines = {}
	-- a long list of lines scrolls under the wheel, three at a time; a hair of a thumb says where you are
	d.off = 0
	d.thumb = K.flat(d, "ARTWORK")
	K.thin(d.thumb, "w", 2)
	d.thumb:Hide()
	d:EnableMouseWheel(true)
	d:SetScript("OnMouseWheel", NR.timed(function(self, delta)
		local s = B.shown
		if not (s and s.lines and #s.lines > 0) then return end
		if delta < 0 and not rawget(self, "more") then return end      -- the last line is in view
		local was = self.off or 0
		self.off = math.max(0, was - delta * B.WHEEL)
		if self.off ~= was then B.show(s) end
	end))
	d.body = K.onPage(K.text(d, "small"))
	d.body:SetJustifyV("TOP")
	d.primary = K.primary(d, B.DETAIL - 32, function() local s = B.shown if s and s.primary and s.primary.fn then s.primary.fn() end end)
	d.primary:SetHeight(36)
	-- a second, quieter thing to do, as a line of words under the button
	d.second = K.textButton(d, "", 200, "small", nil, function() local s = B.shown if s and s.second and s.second.fn then s.second.fn() end end)
	d.second.rest = "sub"
	d.second.t:ClearAllPoints()
	d.second.t:SetPoint("RIGHT")
	d:Hide()
	-- the corner grip: drag to make the book wider and taller, the top-left
	-- corner staying put; right-click for the usual size. Kept for every character.
	local grip = CreateFrame("Button", "WayfarerBookGrip", frame)
	frame.grip = grip
	grip:SetSize(18, 18)
	grip:SetPoint("BOTTOMRIGHT", -4, 4)
	grip:SetFrameLevel((d:GetFrameLevel() or 1) + 40)
	grip.icon = K.glyph(grip, "grip", 12, "ARTWORK")
	grip.icon:SetPoint("CENTER")
	grip:RegisterForClicks("RightButtonUp")
	grip:SetScript("OnMouseDown", function(self, button)
		if button ~= "LeftButton" or not GetCursorPosition then return end
		local ui = (UIParent.GetEffectiveScale and UIParent:GetEffectiveScale() or 1) * B.scale()
		local x, y = GetCursorPosition()
		self.from = { x / ui, y / ui, B.WIDTH, B.HEIGHT }
		self.from.own = ownSize()
		self:SetScript("OnUpdate", NR.timed(function()
			local f = rawget(self, "from")
			if not f then return end
			local cx, cy = GetCursorPosition()
			if not f.moved then
				if math.abs(cx / ui - f[1]) < 2 and math.abs(cy / ui - f[2]) < 2 then return end      -- a click is no drag: it moves and keeps nothing
				f.moved = true
				local left, top = frame:GetLeft(), frame:GetTop()
				if left and top then
					frame:ClearAllPoints()
					frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
				end
			end
			local nw = math.floor((f[3] + cx / ui - f[1]) / 2 + 0.5) * 2       -- in even steps, so halves stay whole
			local nh = math.floor((f[4] - (cy / ui - f[2])) / 2 + 0.5) * 2
			local s, spec = NakisRoadSettings, open_()
			if spec and spec.keeps then s[spec.keeps] = { nw, nh } else s.bookW, s.bookH = nw, nh end      -- (so it follows your hand, whatever size that page would like)
			local w2, h2 = B.size()
			if w2 ~= B.WIDTH or h2 ~= B.HEIGHT then
				B.layout()
				style()
				B.redraw()
			end
		end))
	end)
	grip:SetScript("OnMouseUp", function(self)
		self:SetScript("OnUpdate", nil)
		local f = rawget(self, "from")
		self.from = nil
		if f and f.moved then
			local s, spec = NakisRoadSettings, open_()
			local key = spec and spec.keeps
			local w, h, w0, h0 = B.WIDTH, B.HEIGHT, s.bookW, s.bookH      -- what it settled at, never past a limit
			if key then s[key] = nil end
			if not f.own then s.bookW, s.bookH = w, h end
			if key and (f.own or ownSize()) then s.bookW, s.bookH = w0, h0 s[key] = { w, h } end      -- (the one or the other, never both)
			-- a page wider than the others may stand pushed in from the edge of the screen: it stays so while it is open,
			-- and the book keeps the place you gave it
			if key and (f.own or pushed()) then rawset(frame, "lent", true) else keepPlace() end
		end
	end)
	grip:SetScript("OnClick", NR.timed(function()
		local s, spec = NakisRoadSettings, open_()
		local own, lent = ownSize(), spec and spec.keeps and pushed()
		if own then s[spec.keeps] = nil else s.bookW, s.bookH = nil, nil end      -- (a page with a size of its own: only that one goes)
		B.layout()
		style()
		B.redraw()
		if lent then rawset(frame, "lent", true) elseif not own then keepPlace() end
	end))
	grip:SetScript("OnEnter", function(self)
		self.hot = true
		paint(self.icon, NR.skin().accent)
		K.tip(self, "Drag to make the book bigger or smaller.", "Right-click: back to the usual size.", "ANCHOR_RIGHT")
	end)
	grip:SetScript("OnLeave", function(self) self.hot = false B.gripInk() K.hideTip() end)
	frame.close = K.iconButton(frame, "close", 14, "Close", function() B.close() end)
	frame.close:SetPoint("TOPRIGHT", -21, -18)
	frame.close:SetFrameLevel((d:GetFrameLevel() or 1) + 40)
	frame.close.rest = "text"
	frame.close:HookScript("OnLeave", function(self) local own = open_() if own and own.ink then paint(self.icon, own.ink) end end)
	frame.close.dusk = frame.close:CreateTexture(nil, "BACKGROUND")      -- a breath of dark behind it, for a bright picture
	frame.close.dusk:SetTexture(D.ART .. "glow")
	frame.close.dusk:SetSize(46, 46)
	frame.close.dusk:SetPoint("CENTER")
	-- the window's fine edge is drawn once more over the pictures that reach it
	frame.edge = CreateFrame("Frame", nil, frame)
	frame.edge:SetAllPoints()
	frame.edge:SetFrameLevel((d:GetFrameLevel() or 1) + 38)
	frame.edge.rim = K.slice(frame.edge, 64, 24, 12, "OVERLAY", 1):place(0)
	-- the rail: a tab for every page, in shelves (placed by B.placeRail)
	frame.shelfRules = {}
	local shelf = nil
	for _, key in ipairs(B.order) do
		local s = math.floor((PLACE[key] or 50) / 10)
		if shelf and s ~= shelf then
			local r = { before = key }        -- only a breath between the shelves, no line
			frame.shelfRules[#frame.shelfRules + 1] = r
		end
		shelf = s
		B.makeTab(key)
	end
	B.placeRail()
	-- opening: the book comes up out of the dark with K.fade (see there for why).
	-- the book only fades in. It used to grow from 97% as well, and while it grew the
	-- game redrew its thin gold edges and rules off the pixel grid: you saw quick yellow lines
	-- crossing the book as it opened.
	frame:Hide()
end

function B.makeTab(key)
	local spec = B.pages[key]
	local t = CreateFrame("Button", nil, frame)
	t.icon = K.glyph(t, ICON[key] or spec.glyph or "dot", 16, "ARTWORK")
	t.icon:SetPoint("CENTER", t, "LEFT", 29, 0)
	t.text = K.text(t, "rail")
	t.text:SetPoint("LEFT", 50, 0)
	t.text:SetPoint("RIGHT", -6, 0)
	t.text:SetWordWrap(false)
	t.text:SetText(spec.label)
	t:SetScript("OnClick", NR.timed(function() B.open(key) end))
	t:SetScript("OnEnter", function(self)
		self.hot = true
		style()
		if B.RAIL < B.RAIL_FULL then K.tip(self, spec.label, nil, "ANCHOR_RIGHT") end      -- a slim rail names the page on hover
	end)
	t:SetScript("OnLeave", function(self) self.hot = false style() K.hideTip() end)
	tabs[key] = t
end

local function lineOf(d, i)
	local l = d.lines[i]
	if not l then
		l = { icon = K.glyph(d, "dot", 15, "ARTWORK"), t = K.onPage(K.text(d, "small")), r = K.onPage(K.text(d, "numSmall", "OVERLAY", "RIGHT")) }
		l.t:SetWordWrap(true)                        -- a long objective takes a second row, never "..."
		if l.t.SetMaxLines then l.t:SetMaxLines(2) end
		-- a line nobody has walked yet: a small hollow ring at its end, and a word on hover
		l.ring = K.glyph(d, "ring", 8, "ARTWORK")
		l.ring:Hide()
		l.hit = CreateFrame("Frame", nil, d)
		l.hit:EnableMouse(false)
		l.hit:SetScript("OnEnter", function(self) if rawget(self, "tip") then K.tip(self, self.tip, rawget(self, "tipMore"), "ANCHOR_LEFT") end end)
		l.hit:SetScript("OnLeave", K.hideTip)
		d.lines[i] = l
	end
	return l
end

-- Fills the detail pane. `s` is nil for "nothing picked", or:
--   { at = { uiMapID, x, y } a spot to show with a pin (span = percent of the map across, 46 if left out),
--     or map = uiMapID, fy = 0-100 down that map for a strip of the whole width,
--     title (short = what it says where the whole of it does not fit), sub, chips = { { text, tone } }, tiles = { { figure, label } }, progress = 0-1,
--     facts = { { label, value } }, head = "heading over the lines",
--     lines = { { glyph, text, right, tone, right's tone } } (as many as fit; the rest are counted, and
--       the mouse wheel over the pane scrolls to them),
--       a line may also carry: head = "a second heading" (a heading row, nothing else),
--       tex = a texture file in place of the glyph (a boss's portrait), unsure = true (a touch
--       dimmer, with a small hollow ring), tip / tipMore = what hovering the line says,
--     rightW = how wide the lines' right-hand column is (34 if left out),
--     body = "a paragraph", primary = { label, fn, tip, off = true for a dead button },
--     second = { label, fn, tip } a quiet link under the button,
--     heroClick = fn, heroTip = text: what clicking the picture does (a spot opens on the Journey map by itself) }
B.WHEEL = 3
local TITLE = { "pane", "title", "head" }
function B.show(s)
	local was = B.shown
	B.shown = s
	local d = frame and frame.detail
	if not d then return end
	if not (was and s and was.title == s.title) then d.off = 0 end      -- a different thing picked: from its top
	-- its words are simply there, and only its picture melts into the next one. The whole pane used to go out and fade
	-- back in on every click: that was a flash.
	local skin = NR.skin()
	local w = d:GetWidth() or 0
	if w <= 0 then w = B.DETAIL end
	local h = d:GetHeight() or 0
	if h <= 0 then h = B.HEIGHT end
	local pad, right = B.PANE_L, B.PANE_R
	local cw = w - pad - right                  -- the room for words and figures
	local hero = s and s.hero or B.HERO
	-- the picture runs out past the pane on its left and on down behind the first words, and melts away there
	local tall, wide = hero + 22, w + 26
	local scene = s and s.scene
	d.banner:SetHeight(tall)
	local at = s and s.at
	d.scene:shown(scene and true or false)
	d.banner.side:SetShown(not scene)
	if scene then
		d.scene:turn(scene, function(pic)
			pic:ClearAllPoints()
			pic:SetPoint("TOPRIGHT", 0, 0)
			pic:SetSize(wide, tall)
			D.view(pic, scene, wide, tall, false, s.sceneX, s.sceneY)
			if skin.light then pic:SetVertexColor(1, 0.97, 0.9, 1) end
		end)
		d.scene:tint(skin.ground)
		d.banner:set(nil, nil, wide)
	elseif at then d.banner:set(at[1], at[3], wide, at[2], s.span or 46)
	else d.banner:set(s and s.map, s and s.fy, wide) end
	d.title:ClearAllPoints()
	d.title:SetPoint("TOPLEFT", d, "TOPLEFT", pad, -(hero + 5))
	d.title:SetPoint("RIGHT", d, "RIGHT", -right, 0)
	d.title:SetText(s and s.title or "Nothing picked")
	local _, fits = K.shrink(d.title, cw, TITLE)        -- a long name steps down a size before it is cut
	if not fits and s and s.short then d.title:SetText(s.short) K.shrink(d.title, cw, TITLE) end      -- or says its short one
	-- (or, with neither, takes a second line, up over the picture, as a step's does)
	d.title:SetWordWrap(false)
	if s and not fits and not s.short and NR.browser then NR.browser.twoLines(d, hero, cw) end
	ink(d.title, s and s.plain and skin.text or skin.head)      -- (a step: only the name in it wears a colour)
	local y = -(hero + 34)
	d.sub:ClearAllPoints()
	d.sub:SetPoint("TOPLEFT", pad, y)
	d.sub:SetPoint("RIGHT", d, "RIGHT", -right, 0)
	d.sub:SetText(s and s.sub or "Click a row on the left to see it here.")
	if not s and (d.sub:GetStringWidth() or 0) > cw then d.sub:SetText("Click a row on the left.") end
	ink(d.sub, skin.sub)
	-- a step's own line (`subShort`: how to say it shorter) takes a second one before it is cut
	d.subMore = 0
	d.sub:SetWordWrap(false)
	if s and s.wear and s.rich and (d.sub:GetStringWidth() or 0) > cw then
		if s.subShort then d.sub:SetText(s.subShort) end
		if (d.sub:GetStringWidth() or 0) > cw then
			d.sub:SetWordWrap(true)
			d.subMore = math.max(0, math.ceil((d.sub:GetStringHeight() or 0) - K.lineH(d.sub)))
		end
	end
	y = y - 31 - d.subMore
	-- small facts in their own colours, on one line
	local x = pad
	local any = false
	for i, c in ipairs(d.chips) do
		local it = s and s.chips and s.chips[i]
		if it then
			local cwid = c:set(it[1], skin[it[2] or "accent"] or skin.accent)
			if x + cwid > pad + cw and x > pad then x, y = pad, y - 21 end      -- no room on this row: the next
			c:ClearAllPoints()
			c:SetPoint("TOPLEFT", x, y)
			c:Show()
			x, any = x + cwid + 22, true
		else
			c:Hide()
		end
	end
	if any then y = y - 32 end
	local n = s and s.tiles and math.min(#s.tiles, #d.tiles) or 0
	local across = n > 4 and 3 or math.max(2, n)
	while across > 2 and cw / across < 78 do across = across - 1 end      -- a narrow pane: fewer to a row, so the labels keep their words
	local tw = cw / across
	for i, t in ipairs(d.tiles) do
		local it = s and s.tiles and s.tiles[i]
		if it then
			t:SetWidth(tw)
			t:ClearAllPoints()
			t:SetPoint("TOPLEFT", pad + ((i - 1) % across) * tw, y - math.floor((i - 1) / across) * 52)
			t.v:SetText(it[1]) t.k:SetText(it[2])
			ink(t.v, skin[it[3] or "text"] or skin.text) ink(t.k, skin.sub)
			t:Show()
		else
			t:Hide()
		end
	end
	if n > 0 then y = y - math.ceil(n / across) * 52 - 4 end
	if s and s.progress then
		local part = math.max(0, math.min(1, s.progress))
		d.meter:ClearAllPoints() d.fill:ClearAllPoints()
		d.meter:SetPoint("TOPLEFT", pad, y) d.meter:SetWidth(cw)
		d.fill:SetPoint("TOPLEFT", pad, y) d.fill:SetWidth(math.max(1, cw * part))
		paint(d.meter, skin.line, 0.14)
		D.fade(d.fill, "HORIZONTAL", skin.deep, 1, skin.accent, 1)
		paint(d.bead, skin.lit)
		d.meter:Show() d.fill:SetShown(part > 0) d.bead:SetShown(part > 0)
		y = y - 24
	else
		d.meter:Hide() d.fill:Hide() d.bead:Hide()
	end
	for i, f in ipairs(d.facts) do
		local it = s and s.facts and s.facts[i]
		if it then
			f.k:ClearAllPoints() f.v:ClearAllPoints()
			f.k:SetPoint("TOPLEFT", pad, y)
			f.k:SetWidth(70)
			f.v:SetPoint("TOPLEFT", pad + 74, y)
			f.v:SetPoint("RIGHT", d, "RIGHT", -right, 0)
			f.k:SetText(it[1]) f.v:SetText(it[2])
			ink(f.k, skin.sub) ink(f.v, skin.text)
			f.k:Show() f.v:Show()
			local over = (f.v:GetStringWidth() or 0) > cw - 74          -- a long one goes on under itself
			f.v:SetWordWrap(over)
			y = y - 24 - (over and math.max(0, math.ceil((f.v:GetStringHeight() or 0) - K.lineH(f.v))) or 0)
		else
			f.k:Hide() f.v:Hide()
		end
	end
	-- the foot: the button, and at its right the quiet link (under it, on a pane too narrow for both)
	local pr, sc = s and s.primary, s and s.second
	local foot = 30
	d.primary:SetShown(pr and true or false)
	d.second:SetShown(sc and true or false)
	local pw = 0
	if pr then
		d.primary:set(pr.label, pr.off, pr.tip)
		pw = math.min(cw, math.max(170, math.ceil(d.primary.t:GetStringWidth() or 100) + 48))
		d.primary:SetWidth(pw)
	end
	if sc then
		d.second.t:SetText(sc.label)
		d.second.tipText = sc.tip
		local sw = math.min(cw, math.ceil(d.second.t:GetStringWidth() or 120))
		local beside = not pr or pw + 18 + sw <= cw
		d.second:SetWidth(sw)
		d.second:ClearAllPoints()
		d.second:SetPoint("RIGHT", d, "BOTTOMRIGHT", -right, beside and foot + 18 or 22)
		if not beside then foot = foot + 10 end
		ink(d.second.t, skin[d.second.rest])
	end
	d.primary:ClearAllPoints()
	d.primary:SetPoint("BOTTOMLEFT", pad, foot)
	if pr or sc then foot = foot + 36 + 14 end
	local floor_ = -(h - foot)                  -- nothing is written below this
	local lines = s and s.lines
	if lines and #lines > 0 and y - 6 - 9 - 30 - 23 < floor_ then lines = nil end     -- a short pane: no room for the heading and a line under it
	-- scrolled: the lines start further down, under the heading of the part they belong to
	local off = lines and math.max(0, math.min(d.off or 0, #lines - 1)) or 0
	d.off = off
	local start, head = off + 1, s and s.head
	for i = 1, off do if lines[i].head then head = lines[i].head end end
	if off > 0 and lines[start] and lines[start].head and start < #lines then head, start = lines[start].head, start + 1 end
	local more, top = false, nil
	if lines and #lines > 0 then
		y = y - 6
		d.lineRule:ClearAllPoints()
		d.lineRule:Hide()
		y = y - 8
		d.head:ClearAllPoints()
		d.head:SetPoint("TOPLEFT", pad, y)
		d.head:SetPoint("RIGHT", d, "RIGHT", -right, 0)
		d.head:SetWordWrap(false)
		d.head:SetText(head or "")
		ink(d.head, skin.head)
		d.head:Show()
		if (head or "") ~= "" then y = y - 30 end
		top = y
	else
		d.lineRule:Hide() d.head:Hide()
	end
	local shown = 0
	for i = start, lines and #lines or 0 do
		local it = lines[i]
		local l = lineOf(d, i - start + 1)
		-- the last row that fits says how many more there are, when there are more
		local last = (y - 23 - 19 < floor_) and i < #lines and i > start     -- never "and 3 more" with nothing above it
		if y - 23 < floor_ then more = true break end
		l.icon:ClearAllPoints() l.t:ClearAllPoints() l.r:ClearAllPoints()
		l.icon:SetPoint("CENTER", d, "TOPLEFT", pad + 7, y - K.lineH(l.t) / 2)      -- on the middle of its first row
		l.r:SetPoint("TOPRIGHT", d, "TOPRIGHT", -right, y)
		l.r:SetWidth(s.rightW or 34)
		l.t:SetPoint("TOPLEFT", pad + 24, y)
		l.t:SetAlpha(1) l.icon:SetAlpha(1) l.icon:SetSize(15, 15)
		if l.t.SetMaxLines then l.t:SetMaxLines(last and 2 or it.rows or 4) end
		if last then
			l.ring:Hide() l.hit:EnableMouse(false) l.hit:Hide()
			l.t:SetPoint("RIGHT", d, "RIGHT", -right, 0)
			K.setGlyph(l.icon, "dot")
			paint(l.icon, skin.dim)
			local rest = 0
			for k = i, #lines do if not (lines[k].head or lines[k].sub) then rest = rest + 1 end end
			l.t:SetText(rest > 0 and ("and %d more. Scroll down"):format(rest) or "Scroll down for the rest") l.r:SetText("")
			ink(l.t, skin.dim)
			l.icon:Show() l.t:Show() l.r:Show()
			shown = i - start + 1
			more = true
			y = y - 23
			break
		end
		l.ring:Hide()
		l.hit.tip, l.hit.tipMore = nil, nil
		l.hit:EnableMouse(false)
		l.hit:Hide()
		if it.head then
			-- a second heading among the lines: a breath above it, small dim capitals, no mark
			y = y - 6
			l.t:ClearAllPoints()
			l.t:SetPoint("TOPLEFT", pad, y)
			l.t:SetPoint("RIGHT", d, "RIGHT", -right, 0)
			l.t:SetText(it.head) l.r:SetText("")
			ink(l.t, skin.dim)
			l.icon:Hide() l.t:Show() l.r:Hide()
			shown = i - start + 1
			y = y - 18
		elseif it.sub then
			-- what the line above says more of, written out under it (a dungeon quest's ask and its
			-- facts): set in under the words, small and dim, up to four rows, no mark
			l.t:ClearAllPoints()
			l.t:SetPoint("TOPLEFT", pad + 24, y + 3)
			l.t:SetPoint("RIGHT", d, "RIGHT", -right, 0)
			l.t:SetText(it[1] or "") l.r:SetText("")
			ink(l.t, skin.sub or skin.dim)
			l.icon:Hide() l.r:Hide()
			local tall = math.max(14, math.ceil((l.t:GetStringHeight() or 12) + 5))
			if y + 3 - tall < floor_ then
				-- it would run under the button: as many of its rows as fit show now (never a blank
				-- gap where the words should be), and the wheel brings up the rest
				local fit = math.floor((y + 3 - floor_ - 5) / math.max(1, K.lineH(l.t)))
				if fit >= 1 and l.t.SetMaxLines then
					l.t:SetMaxLines(fit)
					l.t:Show()
					shown = i - start + 1
				else
					l.t:Hide()
				end
				more = true
				break
			end
			l.t:Show()
			shown = i - start + 1
			y = y - tall
		else
		-- no figure on this line: its column folds away and the words run to the margin
		local tail = (it[3] or "") ~= "" or it.unsure
		if not tail then l.t:SetPoint("RIGHT", d, "RIGHT", -right, 0)
		else l.t:SetPoint("RIGHT", l.r, "LEFT", -4, 0) end
		if it.tex then
			-- the journal's own portrait for a boss, cropped round
			l.icon.glyph = nil
			NR.dusk.plain(l.icon)
			l.icon:SetTexture(it.tex)
			l.icon:SetTexCoord(0.1, 0.9, 0.1, 0.9)
			l.icon:SetSize(18, 18)
			l.icon:SetVertexColor(1, 1, 1)
		else
			local stop = STOP[it[1]]
			if stop then      -- what a step asks wears the route's own mark, its sign as clear as in the list beside it
				l.icon.glyph = it[1] .. "+"
				NR.dusk.stop(l.icon, stop, skin, 15)
			else
				l.icon:SetSize(15, 15)
				NR.dusk.plain(l.icon)
				K.setGlyph(l.icon, it[1] or "dot")
			end
			paint(l.icon, skin[it[4] or "dim"] or skin.dim)
		end
		l.t:SetText(it[2]) l.r:SetText(it[3] or "")
		ink(l.t, skin.text, 1) ink(l.r, skin[it[5] or "dim"] or skin.dim)
		local faint = it.unsure and 0.72 or 1          -- not walked yet: a touch quieter, never hidden
		l.t:SetAlpha(faint) l.icon:SetAlpha(faint)
		l.icon:Show() l.t:Show() l.r:Show()
		local tall = math.max(24, math.ceil((l.t:GetStringHeight() or 12) + 6))
		if y - tall < floor_ and l.t.SetMaxLines then      -- never down into the button
			l.t:SetMaxLines(math.max(1, math.floor((y - floor_) / math.max(1, K.lineH(l.t)))))
			tall = math.max(24, math.ceil((l.t:GetStringHeight() or 12) + 6))
		end
		if it.unsure then
			l.ring:ClearAllPoints()
			l.ring:SetPoint("CENTER", d, "TOPRIGHT", -right - 4, y - K.lineH(l.t) / 2)
			paint(l.ring, skin.dim, 0.8)
			l.ring:Show()
		end
		if it.tip then
			l.hit:ClearAllPoints()
			l.hit:SetPoint("TOPLEFT", d, "TOPLEFT", pad, y + 2)
			l.hit:SetPoint("RIGHT", d, "RIGHT", -right, 0)
			l.hit:SetHeight(tall - 2)
			l.hit.tip, l.hit.tipMore = it.tip, it.tipMore
			l.hit:EnableMouse(true)
			l.hit:Show()
		end
		shown = i - start + 1
		y = y - tall
		end
	end
	for i = shown + 1, #d.lines do
		local l = d.lines[i]
		l.icon:Hide() l.t:Hide() l.r:Hide() l.ring:Hide()
		l.hit.tip = nil l.hit:EnableMouse(false) l.hit:Hide()
	end
	-- the thumb: only when there is more above or below what shows
	rawset(d, "more", more or nil)
	if top and (off > 0 or more) and #lines > 0 then
		local track = math.max(20, top - floor_)
		local size = math.max(12, track * math.min(1, math.max(shown, 1) / #lines))
		d.thumb:ClearAllPoints()
		d.thumb:SetPoint("TOPRIGHT", d, "TOPRIGHT", -5, top - (track - size) * math.min(1, off / math.max(1, #lines - math.max(shown, 1))))
		d.thumb:SetHeight(size)
		K.paintRail(nil, d.thumb, skin)
		d.thumb:Show()
	else
		d.thumb:Hide()
	end
	if s and s.body then
		y = y - 6
		d.body:ClearAllPoints()
		d.body:SetPoint("TOPLEFT", pad, y)
		d.body:SetPoint("RIGHT", d, "RIGHT", -right, 0)
		d.body:SetText(s.body)
		ink(d.body, skin.sub)
		-- the body is a quiet aside: where it would run under the button, it is left out
		if (d.body:GetStringHeight() or 0) > (y - floor_) then d.body:Hide() else d.body:Show() end
	else
		d.body:Hide()
	end
end

-- Builds a page the first time it is wanted.
local function pageFrame(spec)
	if spec.frame then return spec.frame end
	local p = CreateFrame("Frame", spec.name, frame)
	p:SetPoint("TOPLEFT", B.RAIL, 0)
	p:SetPoint("BOTTOMRIGHT", spec.detail and -B.DETAIL or 0, 0)
	p.title = K.text(p, "page")
	p.title:SetPoint("TOPLEFT", B.PAD, B.TITLE_Y)
	p.title:SetText(spec.bare and "" or spec.title or spec.label)
	p.note = K.text(p, "small")
	p.note:SetPoint("TOPLEFT", B.PAD, B.NOTE_Y)
	p.note:SetPoint("RIGHT", -B.INK_R, 0)
	p.note:SetWordWrap(false)
	rawset(p, "headNote", p.note)
	-- A note is one quiet line. Where the page is too narrow for all of it, it keeps whole
	-- sentences and lets the last go, so it never ends half a word ("Pick up their quest...").
	local setText = p.note.SetText
	p.note.SetText = function(fs, text)
		local lead = rawget(p, "pageWord")          -- (your name stands where the page's did: the line under it says which page this is)
		if lead and text then text = lead .. ". " .. text end
		setText(fs, text)
		rawset(fs, "full", text)
		local room = (p:GetWidth() or 0) - B.PAD - B.INK_R
		if room <= 0 or not text or (fs:GetStringWidth() or 0) <= room then return end
		local keep = text
		while true do
			local cut = 0
			for at in keep:gmatch("()[%.!?]%s") do cut = at end
			if cut <= 1 then return end
			keep = keep:sub(1, cut)
			setText(fs, keep)
			if (fs:GetStringWidth() or 0) <= room then return end
		end
	end
	p:Hide()
	spec.frame = p
	run(spec, "build")
	return p
end

function B.isOpen(key)
	key = key and (ALIAS[key] or key)
	return frame and frame:IsShown() and not rawget(frame, "closing") and (key == nil or current == key) or false
end

-- The screen or the UI scale moved while it lies open: laid out for the new one, in its place, all of it on the screen.
NR.kit.onRefit(function()
	if not B.isOpen() then return end
	B.layout()
	style()
	B.redraw()
end)

-- Redraws the page you are looking at, if the book is open.
function B.redraw()
	if not B.isOpen() then return end
	if frame.cardBack then
		local hidden = NakisRoadChar and NakisRoadChar.hidden and true or false
		local slim = B.RAIL < B.RAIL_FULL
		frame.cardBack:SetShown(hidden and not slim)
		frame.cardMark:SetShown(hidden and slim)
	end
	local spec = B.pages[current]
	if spec and spec.draw then run(spec, "draw") settle(spec) end
	NR.tips.refresh()      -- a box under the pointer says what the page says now
end
B.redraw = NR.timed(B.redraw)

local peeked = false      -- the page showing was only looked in on (B.peek)
function B.open(key)
	key = key and (ALIAS[key] or key)
	key = key or not peeked and current or (NakisRoadSettings and B.pages[NakisRoadSettings.bookPage or ""] and NakisRoadSettings.bookPage) or current or B.order[1]
	peeked = false
	local spec = B.pages[key]
	if not spec then return end
	if not frame then build() end
	for _, k in ipairs(B.order) do
		local f = B.pages[k].frame
		if f and k ~= key then f:Hide() end
	end
	local turned = current ~= key
	current = key
	-- the empty quest-item slot shows only on Settings: tell it the page changed (next frame, once the book is up)
	if NR.buttons and C_Timer then C_Timer.After(0, function() NR.buttons.apply() end) end
	frame.detail:SetShown(spec.detail and true or false)
	if not spec.detail then B.shown = nil end
	local p = pageFrame(spec)
	local closed = not frame:IsShown()
	if rawget(frame, "closing") then      -- opened again while it was still going: come up afresh (the new fade takes over)
		rawset(frame, "closing", nil)
		closed = true
	end
	p:Show()
	frame:Show()
	p:SetAlpha(1)
	if (turned or closed) and rawget(frame, "lent") then toPlace() end      -- (lent to one page while you pulled its corner)
	B.layout()
	if closed then
		K.fade(frame, 0, 1, 0.18)
	elseif turned then
		K.fade(p, 0, 1, 0.12)             -- turning to another page: it fades in, once
	end
	if spec.opened and not rawget(p, "bad") then NR.try(spec.opened, p) end
	style()
	B.redraw()
	-- the book opens where you left it, next time too; never on a page that couldn't open
	local set = NakisRoadSettings
	if set and not rawget(p, "bad") then set.bookPage = key elseif set and set.bookPage == key then set.bookPage = nil end
end

-- Opens a page on one thing: the page's own `focus(page, ...)` says what that means (a
-- step for Steps, a spot for the Journey, a profession for Professions). This is how one
-- page hands you to another.
function B.go(key, ...)
	key = ALIAS[key] or key
	local spec = B.pages[key]
	if not spec then return end
	B.open(key)
	spec = B.pages[key]          -- (a page drawn on demand has put its own here by now)
	if spec.focus and not rawget(spec.frame, "bad") then
		spec.focus(spec.frame, ...)
		B.redraw()
	end
end

-- Closed at once as far as anyone asking is concerned; the frame itself goes when its
-- short exit has played (or after a moment, on a client that never says it finished).
local function gone()
	if frame and rawget(frame, "closing") then
		rawset(frame, "closing", nil)
		frame:Hide()
		frame:SetAlpha(1)
		if NR.buttons then NR.buttons.apply() end
	end
end
function B.close()
	if not frame or not frame:IsShown() or rawget(frame, "closing") then return end
	rawset(frame, "closing", true)
	K.fade(frame, frame:GetAlpha() or 1, 0, 0.12, gone)      -- with motion off this lands and puts the book away at once
end

-- With no key: open where you left off, or close. With a key: that page, or close if it
-- is the one already showing.
function B.toggle(key)
	if B.isOpen(key) then B.close() else B.open(key) end
end

-- The same for a button that is a shortcut to one page (the card's Settings and steps): it doesn't move
-- the place you left off, so "open the book" still opens on the page you were reading.
-- With `what`: on that one thing (a dungeon, by its number), as B.go does.
function B.peek(key, what)
	if B.isOpen(key) then return B.close() end
	local set = NakisRoadSettings
	local was = set and set.bookPage or NR.atSixty and "sixty" or B.order[1]
	if what then B.go(key, what) else B.open(key) end
	peeked = true
	if set then set.bookPage = was end
end

function B.current() return current end

-- The book's own size setting changed (Settings): wear it.
function B.rescale()
	if not frame then return end
	local s0 = frame:GetScale() or 1
	local left, top = frame:GetLeft(), frame:GetTop()
	local s = B.scale()
	frame:SetScale(s)
	K.resnap() K.remeasure()
	if left and top then           -- the top-left corner stays where it was on screen
		frame:ClearAllPoints()
		frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left * s0 / s, top * s0 / s)
	end
	B.layout()
	style()
	keepPlace()
	if NR.arrow and NR.arrow.recheck then NR.arrow.recheck() end      -- (its edge moved on the screen, whatever its size says)
end

-- Anything that moves the guide redraws the open page, after the card.
-- A page that shows nothing of the guide (Settings, Looks) says still = true and is left alone:
-- Settings used to redraw on every guide change while it was open, 7.8 MB a minute.
local function follow()
	if frame and frame:IsShown() then
		local spec = current and B.pages[current]
		if not (spec and spec.still) then B.redraw() end
	end
end
G.follow(follow)
G.count(follow)
NR.onBatch("quests", function() if B.isOpen("log") or B.isOpen("dungeons") then B.redraw() end end)
NR.onBatch("xp", function() if B.isOpen("splits") then B.redraw() end end)

