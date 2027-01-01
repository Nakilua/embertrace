-- The fishing journal's own kit: its inks, its faces and the small pieces every chapter is made of. The book is a
-- thing of its own (brown leather, rag paper, old print), the same in every theme, so its colours are its own
-- too: they belong to the paper (tools/make_journal.py) and were measured against it. Built once, painted when
-- shown, and nothing here runs while the book is shut.
local NR = _G.EmbertraceFishingHost
if not NR or not NR.kit then return end
local K, F = NR.kit, NR.fishing
local J = F.j or {}
F.j = J
J.data = J.data or {}

J.ART = "Interface\\AddOns\\NakisEmber_Fishing\\Art\\fj-"
local ART = J.ART

-- ---------------------------------------------------------------- inks and faces
J.INK = {
	ink = { 0.165, 0.098, 0.055 },       -- what is written
	soft = { 0.275, 0.18, 0.1 },        -- asides
	faint = { 0.375, 0.262, 0.155 },        -- figures under figures, headings of columns
	teal = { 0.05, 0.255, 0.285 },       -- the second ink: whatever you can click
	ember = { 0.6, 0.165, 0.05 },        -- marks and stamps
	green = { 0.16, 0.31, 0.1 },         -- done, caught
	gold = { 0.36, 0.215, 0.01 },        -- money
	paper = { 0.86, 0.74, 0.54 },        -- words on leather
	-- how rare a thing is, written in inks the paper takes
	q0 = { 0.4, 0.34, 0.28 }, q1 = { 0.165, 0.098, 0.055 }, q2 = { 0.13, 0.33, 0.07 }, q3 = { 0.07, 0.2, 0.42 }, q4 = { 0.34, 0.12, 0.44 }, q5 = { 0.6, 0.27, 0.02 },
}
local INK = J.INK
function J.c(name) return type(name) == "table" and name or INK[name or "ink"] or INK.ink end
function J.hex(name) return NR.hex(J.c(name)) end
function J.quality(q) return INK["q" .. math.max(0, math.min(5, q or 1))] end

local LATIN = { enUS = true, enGB = true, deDE = true, frFR = true, esES = true, esMX = true, itIT = true, ptBR = true }
local latin = LATIN[GetLocale and GetLocale() or "enUS"] or false
local FACE = "Interface\\AddOns\\NakisEmber_Fishing\\Fonts\\journal"      -- the old print with figures that stand level (tools/make_journal_font.py)
local ROMAN, CAPS, SLOPE = FACE .. ".ttf", FACE .. "-sc.ttf", FACE .. "-it.ttf"
J.TYPE = {
	title = { CAPS, 27 }, head = { CAPS, 19 }, label = { CAPS, 14 }, body = { ROMAN, 16 }, small = { ROMAN, 14.5 },
	note = { SLOPE, 15 }, hand = { SLOPE, 17 }, fig = { ROMAN, 15 }, figBig = { ROMAN, 34 }, folio = { ROMAN, 14 }, tab = { CAPS, 15 },
}
function J.ink(fs, name, a)
	local c = J.c(name)
	fs:SetTextColor(c[1], c[2], c[3], a or 1)
	return fs
end
function J.paint(t, name, a)
	local c = J.c(name)
	t:SetVertexColor(c[1], c[2], c[3], a or 1)
	return t
end
function J.text(parent, role, ink, justify, layer)
	local fs = parent:CreateFontString(nil, layer or "ARTWORK", "GameFontHighlightSmall")
	local t = J.TYPE[role] or J.TYPE.body
	K.setFont(fs, latin and t[1] or STANDARD_TEXT_FONT, latin and t[2] or t[2] * 0.86)
	fs:SetShadowColor(0, 0, 0, 0)          -- ink casts no shadow
	fs:SetJustifyH(justify or "LEFT")
	return J.ink(fs, ink or "ink")
end

-- ---------------------------------------------------------------- the small rules of the house
function J.moving() return NR.opt("motion") and not NR.opt("quiet") end
local KIT = SOUNDKIT or {}
local SOUND = {
	page = KIT.IG_ABILITY_PAGE_TURN or 836, open = KIT.IG_SPELLBOOK_OPEN or 829, shut = KIT.IG_SPELLBOOK_CLOSE or 830,
	stamp = KIT.IG_ABILITY_ICON_DROP or 838, tick = KIT.IG_MAINMENU_OPTION_CHECKBOX_ON or 856, coin = KIT.LOOT_WINDOW_COIN_SOUND or 120,
}
function J.sound(name) if NR.opt("sound") and PlaySound and SOUND[name] then PlaySound(SOUND[name], "SFX") end end

function J.count(n, one, many) return ("%s %s"):format(NR.big(n), n == 1 and one or many or one .. "s") end
-- 12345 -> "1g 23s"; the copper only when there is nothing bigger
function J.money(copper)
	copper = math.floor((copper or 0) + 0.5)
	local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
	if g >= 100 then return ("%sg"):format(NR.big(g)) end
	if g > 0 then return s > 0 and ("%dg %ds"):format(g, s) or ("%dg"):format(g) end
	if s > 0 then return (c > 0 and s < 10) and ("%ds %dc"):format(s, c) or ("%ds"):format(s) end
	return ("%dc"):format(c)
end
local MONTHS = { "Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec" }
local stamp = date or (os and os.date)
function J.when(t)
	if not (t and stamp) then return "" end
	return ("%s %d"):format(MONTHS[tonumber(stamp("%m", t))] or "", tonumber(stamp("%d", t)) or 0)
end
function J.now() return (GetServerTime and GetServerTime()) or (time and time()) or 0 end
function J.ago(t)
	local s = math.max(0, J.now() - (t or 0))
	if s < 90 then return "just now" end
	if s < 3600 then return ("%d min ago"):format(math.floor(s / 60)) end
	if s < 86400 then return ("%d h ago"):format(math.floor(s / 3600)) end
	local d = math.floor(s / 86400)
	return d == 1 and "yesterday" or d < 30 and ("%d days ago"):format(d) or J.when(t)
end
function J.span(secs)
	secs = math.floor(secs or 0)
	if secs < 3600 then return ("%d min"):format(math.max(1, math.floor(secs / 60 + 0.5))) end
	return ("%d h %02d min"):format(math.floor(secs / 3600), math.floor(secs % 3600 / 60))
end

-- ---------------------------------------------------------------- marks
local NAMES = { "rod", "lure", "journal", "slip", "sound", "quill", "compass", "close", "catch", "wreck", "school", "note", "you", "coin", "pot", "flask",
	"tick", "back", "next", "pin", "sun", "moon", "wave", "flag", "fish", "glass", "chest", "hat", "glove", "boot", "line", "plus" }
local CELL = {}
for i, n in ipairs(NAMES) do
	local c, r = (i - 1) % 8, math.floor((i - 1) / 8)
	CELL[n] = { c / 8 + 0.002, (c + 1) / 8 - 0.002, r / 4 + 0.004, (r + 1) / 4 - 0.004 }
end
J.CELL = CELL
function J.setIcon(t, name)
	local c = CELL[name] or CELL.fish
	t:SetTexCoord(c[1], c[2], c[3], c[4])
	return t
end
function J.icon(parent, name, size, ink, layer, sub)
	local t = parent:CreateTexture(nil, layer or "ARTWORK", nil, sub)
	t:SetTexture(ART .. "icons")
	t:SetSize(size or 18, size or 18)
	J.setIcon(t, name)
	return J.paint(t, ink or "ink")
end
function J.art(parent, name, layer, sub)
	local t = parent:CreateTexture(nil, layer or "ARTWORK", nil, sub)
	t:SetTexture(ART .. name)
	return t
end
-- The game's own fishing hook, the one you see over a bobber (its big cursor sheet, the first picture on it). That sheet
-- draws the pointer in the corner too, so it is seen through a mask with the corner cut away.
J.HOOK = 7958139
function J.hook(parent, size, layer, sub)
	local t = parent:CreateTexture(nil, layer or "ARTWORK", nil, sub)
	t:SetTexture(J.HOOK)
	t:SetTexCoord(0, 0.25, 0, 0.5)
	t:SetSize(size, size)
	if parent.CreateMaskTexture and t.AddMaskTexture then
		local m = parent:CreateMaskTexture(nil, layer or "ARTWORK")
		m:SetTexture(ART .. "melt-hook", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		m:SetAllPoints(t)
		t:AddMaskTexture(m)
	end
	return t
end
-- the hook ornament under a title (512 x 32 as painted); `w` wide
function J.rule(parent, w, ink, a)
	local t = J.art(parent, "rule")
	t:SetSize(w or 260, (w or 260) / 16)
	return J.paint(t, ink or "soft", a or 0.8)
end
function J.line(parent, ink, a, axis)
	local t = K.flat(parent, "ARTWORK", -2)
	K.thin(t, axis or "h", 1)
	return J.paint(t, ink or "soft", a or 0.3)
end
-- ink laid thin over the paper: a row under the mouse, the ground of a box
function J.wash(parent, ink, a, layer)
	local t = K.flat(parent, layer or "BACKGROUND")
	t:SetAllPoints()
	return J.paint(t, ink or "soft", a or 0.08)
end

-- ---------------------------------------------------------------- words you can click
local function linkInk(b)
	local on = b.hot and not b.gone
	J.ink(b.t, b.gone and "faint" or on and "ember" or b.ink)
	if b.mark then J.paint(b.mark, b.gone and "faint" or on and "ember" or b.ink) end
	b.under:SetShown(on and true or false)
end
-- J.link(parent, "Take me there", fn, { icon = "compass", tip = "...", role = "small", ink = "teal" })
function J.link(parent, words, fn, o)
	o = o or {}
	local b = CreateFrame("Button", nil, parent)
	b.ink, b.hot, b.gone, b.tip = o.ink or "teal", false, false, o.tip or false
	b.t = J.text(b, o.role or "body", b.ink)
	b.gap = 0
	if o.icon then
		local s = o.size or 17
		b.mark = J.icon(b, o.icon, s)
		b.mark:SetPoint("LEFT", 0, 0)
		b.gap = s + 6
	else b.mark = false end
	b.t:SetPoint("LEFT", b.gap, 0)
	b.under = J.line(b, "ember", 0.6)
	b.under:SetPoint("TOPLEFT", b.t, "BOTTOMLEFT", 0, -1)
	b.under:SetPoint("TOPRIGHT", b.t, "BOTTOMRIGHT", 0, -1)
	function b:set(s)
		self.t:SetText(s)
		self:SetSize(self.gap + math.ceil(self.t:GetStringWidth() or 40), math.max(22, K.lineH(self.t)))
		return self
	end
	function b:off(on)
		self.gone = on and true or false
		if self.gone and self.hot then self.hot = false K.hideTip() end      -- the game may not tell it the mouse is gone
		self:EnableMouse(not self.gone)
		linkInk(self)
		return self
	end
	if fn then b:SetScript("OnClick", NR.timed(function(self, ...) fn(self, ...) end)) end
	b:SetScript("OnEnter", function(self)
		self.hot = true linkInk(self)
		local tip = self.tip
		if type(tip) == "function" then tip = tip(self) end
		if tip then K.tip(self, tip, nil, "ANCHOR_TOP") end
	end)
	b:SetScript("OnLeave", function(self) self.hot = false linkInk(self) J.tipEnds(self) end)
	linkInk(b)
	return b:set(words or "")
end
-- a mark you can click, with what it does said over it
function J.mark(parent, name, size, fn, tip, ink)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(size + 8, size + 8)
	b.rest, b.tip = ink or "soft", tip or false
	b.i = J.icon(b, name, size, b.rest)
	b.i:SetPoint("CENTER")
	if fn then b:SetScript("OnClick", NR.timed(function(self, ...) fn(self, ...) end)) end
	b:SetScript("OnEnter", function(self)
		J.paint(self.i, "ember")
		local t = self.tip
		if type(t) == "function" then t = t(self) end
		if t then K.tip(self, t, nil, "ANCHOR_TOP") end
	end)
	b:SetScript("OnLeave", function(self) J.paint(self.i, self.rest) J.tipEnds(self) end)
	return b
end

-- ---------------------------------------------------------------- things
-- the game sends an item's name a moment after it is asked for: the book is painted again then, a few times at most
local asked, waiting = {}, false
function J.want(id)
	if not id or (asked[id] or 0) > 2 then return end
	asked[id] = (asked[id] or 0) + 1
	if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
	if waiting or not (C_Timer and C_Timer.After) then return end
	waiting = true
	C_Timer.After(0.6, NR.timed(function() waiting = false if J.book then J.book.redraw() end end, "fishing names"))
end
local function itemLines(b, self)
	local W, id = J.know, self.item
	local n = id and F.count(id) or 0
	local first = n > 0 and F.first(id)
	b.line(n > 0 and ("Caught %s%s"):format(NR.big(n), first and ", first on " .. J.when(first.t) or "") or "Not caught yet", n > 0 and "good" or "quiet")
	if self.about then b.line(self.about, "quiet") end
	local copper, from = nil, nil
	if W and W.worth then copper, from = W.worth(id) end
	if copper and copper > 0 then b.pair("Worth about", J.money(copper) .. (from == "vendor" and " at a vendor" or ""), "quiet") end
	if self.does then b.line(self.does, "hint") end
end
local function itemOf(self) return self.item and ("item:" .. self.item) end
function J.itemTip(self) if self.item then NR.tips.item(self, itemOf, itemLines, "ANCHOR_RIGHT") end end
-- The pointer left a thing with a box. The box waits a blink before it goes: from one icon to the next lies a sliver of
-- page, and a box put away and drawn again there is seen as a flash. The next one takes it over as it stands.
local function on(f)                       -- is the pointer on it again? (on it, and not on something that lies over it)
	if not f:IsVisible() then return false end
	local focus = f.IsMouseMotionFocus and f:IsMouseMotionFocus()
	if focus == nil then return f:IsMouseOver() end
	return focus
end
function J.tipEnds(self)
	local function ends() if not on(self) then NR.tips.hide(self) end end
	if C_Timer and C_Timer.After then C_Timer.After(0.06, ends) else ends() end
end
J.itemEnds = J.tipEnds
-- shift-click puts it in chat, as everywhere in the game
function J.itemClick(self)
	local put = ChatFrameUtil and ChatFrameUtil.InsertLink or ChatEdit_InsertLink
	if self.item and put and IsModifiedClick and IsModifiedClick("CHATLINK") then
		local link = NR.itemInfo and select(2, NR.itemInfo(self.item))
		if link then put(link) return true end
	end
	return false
end

-- A specimen plate: the game's own icon mounted on card. Not caught yet, it is only a faint print of it.
-- p:set(id, { caught = true, n = 12 }); p.press = function(p) end for a click
function J.plate(parent, size)
	local p = CreateFrame("Button", nil, parent)
	p:SetSize(size, size)
	p.item, p.press, p.about, p.does = false, false, false, false
	p.card = J.art(p, size < 38 and "mat" or "plate", "BORDER")      -- (a small one has no corners: they would only crowd it)
	p.card:SetAllPoints()
	p.pic = p:CreateTexture(nil, "ARTWORK")
	local m = size * (size < 38 and 0.1 or 0.135)
	p.pic:SetPoint("TOPLEFT", m, -m)
	p.pic:SetPoint("BOTTOMRIGHT", -m, m)
	p.pic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	p.lit = J.art(p, "platelit", "OVERLAY")
	p.lit:SetAllPoints()
	p.lit:Hide()
	if size >= 38 then
		p.tag = J.art(p, "tag", "OVERLAY", 1)
		p.n = J.text(p, "small", "ink", "RIGHT", "OVERLAY")
		p.n:SetPoint("BOTTOMRIGHT", -size * 0.1, size * 0.07)
		p.tag:SetPoint("RIGHT", p.n, "RIGHT", 4, 0)
		p.tag:SetHeight(17)
	else p.tag, p.n = false, false end
	function p:set(id, o)
		o = o or {}
		self.item = id or false
		local W = J.know
		self.pic:SetTexture(id and (W and W.icon and W.icon(id) or NR.prof.icon(id)) or nil)
		local caught = o.caught
		if caught == nil then caught = id and F.count(id) > 0 end
		self.pic:SetDesaturated(not caught)
		if caught then self.pic:SetVertexColor(1, 1, 1, 1) else self.pic:SetVertexColor(0.62, 0.5, 0.35, o.dim or 0.55) end
		self.card:SetAlpha(caught and 1 or 0.72)
		if self.n then
			local on = o.n and o.n > 1
			self.n:SetText(on and (NR.big(o.n)) or "")
			self.tag:SetShown(on and true or false)
			if on then self.tag:SetWidth(math.max(18, (self.n:GetStringWidth() or 8) + 9)) end
		end
		return self
	end
	p:SetScript("OnEnter", function(self) self.lit:Show() J.itemTip(self) end)
	p:SetScript("OnLeave", function(self) self.lit:Hide() J.itemEnds(self) end)
	p:SetScript("OnClick", NR.timed(function(self) if not J.itemClick(self) and self.press then self.press(self) end end))
	return p
end

-- ---------------------------------------------------------------- the stamp
function J.seal(parent, size)
	local s = CreateFrame("Frame", nil, parent)
	s:SetSize(size, size)
	s.t = J.art(s, "seal", "OVERLAY")
	s.t:SetPoint("CENTER")
	s.t:SetSize(size, size)
	s.t:SetRotation(-0.2)
	J.paint(s.t, "ember", 0.62)
	s.grow = K.anim(s.t, function(g)
		local a = g:CreateAnimation("Scale")
		a:SetDuration(0.16) a:SetSmoothing("IN")
		if a.SetScaleFrom then a:SetScaleFrom(1.7, 1.7) a:SetScaleTo(1, 1) end
	end)
	function s:stamp(animate)
		self:Show()
		if animate then J.sound("stamp") if J.moving() then K.play(self.grow) end end
	end
	return s
end

-- ---------------------------------------------------------------- the arrow
local trip, tripKey
function J.leading(map, x, y) return trip ~= nil and NR.arrow and NR.arrow.trip == trip and tripKey == ("%s:%.1f:%.1f"):format(tostring(map), x or 0, y or 0) end
function J.lead(map, x, y, name)
	local A = NR.arrow
	if not (A and A.detour and map and x and y) then return false end
	if J.leading(map, x, y) then A.detour(nil) trip = nil
	else
		A.detour({ map, x, y }, name)
		trip, tripKey = A.trip, ("%s:%.1f:%.1f"):format(tostring(map), x, y)
	end
	if J.book then J.book.redraw() end
	return true
end
-- The pages themselves (NakisEmber_FishingBook) wait until the journal is opened. Until then nobody has it open.
J.book = {
	isOpen = function() return false end,
	redraw = function() end,
	open = function(chapter, page) return F.open(chapter, page) end,
	toggle = function() return F.toggle() end,
}

-- What it knows (NakisEmber_FishingFacts) waits until something asks: the first question loads it, and Know.lua fills
-- this same table. Without that folder every answer is "nothing".
local function nothing() end
J.know = setmetatable({}, { __index = function(t, k)
	if not F.factsLoaded and F.loadFacts() then return rawget(t, k) end
	return nothing
end })
