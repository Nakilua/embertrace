-- Embertrace Pages (loaded on demand): the small courtesies. Each is said once and never in a fight.
--   * what's new: after an update, one small page with a few plain lines about it, once per account
--   * the welcome and each page's first hello are in Tour.lua, written on the same note




--   * first tips: on a new account, one line beside the real card the first time each thing shows
--   * the quick menu: right-click the minimap button or the card's gear (Nearest wears the same one)
-- NakisEmber/Polish.lua keeps what is always there (hide everything, the minimap button, the typed
-- commands) and says when one of these is due; this is loaded then. Every window here is made the
-- first time it is shown. Nothing runs per frame.

local NR = _G.EmbertracePagesHost
if not NR or not NR.polish then return end
local G = NR.guide
local K = NR.kit
local P = NR.polish
local S, D = NR.small, NR.dusk          -- the small windows' build (Pull.lua) and the look's shapes
local max, min = math.max, math.min
-- ---------------------------------------------------------------- what's new, by release
-- Newest first. Each release adds its own entry: three to five short lines in plain words, and
-- its number to P.NEWS_V in NakisEmber/Polish.lua (which says when one is due without loading this).
P.NEWS = {









}

P.W = 330           -- the note's width
P.TIP_W = 270       -- a tip's
P.TIP_FOR = 25      -- seconds a tip stays
P.TIP_GAP = 20      -- seconds between two tips
P.TIP_LOOK = 5      -- seconds between looks for a tip, only while tips are still to come
P.READ = 4          -- what was on your screen this long has been read: it doesn't come back

local num = P.num
-- The newest release this copy has reached that you have not seen yet, or nil.
function P.unseen()
	local s = NakisRoadSettings
	if not s then return nil end
	local seen, have = num(s.newsSeen), num(NR.version)
	for _, e in ipairs(P.NEWS) do
		if num(e.v) > seen and num(e.v) <= have then return e end
	end
end

-- ---------------------------------------------------------------- the note (what's new, the welcome)
local note

local function build()
	local f = CreateFrame("Frame", "NakisRoadNote", UIParent)
	note = f
	f:SetFrameStrata("DIALOG")
	f:SetSize(P.W, 200)
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	S.head(f)
	f.ember = K.ember(f, 25)                              -- the first page only: the mark and the name over the picture
	f.ember:SetPoint("CENTER", f, "TOPLEFT", S.PAD + 10.5, -25.5)
	f.brand = K.text(f, "head")
	f.brand:SetPoint("LEFT", f.ember, "CENTER", 19.5, 0)
	f.brand:SetText("Embertrace")
	f.step = K.text(f, "small", "OVERLAY", "RIGHT")
	f.step:SetWordWrap(false)
	f.hush = D.lamp(f, 200, 76, "BACKGROUND", 3)          -- a soft dark behind words that lie on a bright sky
	f.wash, f.bar = K.flat(f, "BACKGROUND", 4), K.flat(f, "ARTWORK")      -- the news' first line stands in the light
	f.wash:SetSize(P.W * 0.9, 10)
	f.bar:SetPoint("TOPLEFT", f.wash) f.bar:SetPoint("BOTTOMLEFT", f.wash)
	K.thin(f.bar, "w", 2)
	f.body = K.text(f, "body")
	f.body:SetWordWrap(true)
	f.hint = K.text(f, "small")
	f.hint:SetWordWrap(true)
	f.lines, f.dots = {}, {}
	f.go = K.primary(f, 64, function() if f.onGo then f.onGo() end end)
	f.go:SetPoint("BOTTOMLEFT", S.PAD, S.PAD)
	f.skip = K.textButton(f, "Skip", 30, "body", nil, function() if f.onSkip then f.onSkip() end end)
	f.skip.rest = "soft"
	f.skip:SetPoint("RIGHT", f, "BOTTOMRIGHT", -S.PAD, S.PAD + K.PRIMARY_H / 2)
	f.skip:SetWidth(math.ceil(f.skip.t:GetStringWidth() or 28))
	f.back = K.textButton(f, "Back", 30, "body", nil, function() if f.onBack then f.onBack() end end)      -- the tour's, one stop back
	f.back.rest = "soft"
	f.back:SetPoint("LEFT", f.go, "RIGHT", 16, 0)
	f.back:SetWidth(math.ceil(f.back.t:GetStringWidth() or 28))
	f:SetScript("OnHide", function() K.hideTip() if P.hideRing then P.hideRing() end end)
	f:Hide()
	local function again() if f:IsShown() and f.redo then f.redo() end end
	NR.onSkin(again)
	K.onRefit(again)
	return f
end
-- The main button, as wide as its word.
local function say(b, label)
	b:set(label)
	b:SetWidth(math.ceil((b.t:GetStringWidth() or 30) + 36))
end

-- Lays the note out from the top: the place, the title over it, words, the page's own control, the
-- button at the foot. o: title, step, body, lines (what's new, the first in the light), ctl (a choice or
-- a switch), hint, go (the button's word), hero (the whole view, the
-- title under it; a picture's name, or true for the first page's), back (true: the quiet Back beside the button),
-- place (where the note goes; P.place unless said).
local HERO = 176
local function lay(o)
	local f = note or build()
	f.told = false
	local lines, ctl, hint, hero = o.lines, o.ctl, o.hint, o.hero
	local inner = P.W - 2 * S.PAD
	local function at(r, y) r:ClearAllPoints() r:SetPoint("TOPLEFT", S.PAD, -y) end
	f.title:SetText(o.title)
	f.step:SetText(o.step or "")
	local role = hero and "pane" or "title"
	if f.title.role ~= role then
		f.title.role = role
		local t = K.typeOf(role, NR.skin())
		K.setFont(f.title, t[1], t[2])
	end
	local skin = S.paint(f, P.W, hero and HERO or lines and 78 or ctl and not o.body and 46 or nil,      -- (a choice right under the title stands on plain ground)
		hero and { map = hero == true and "sunset" or hero, whole = true, fy = 0.35, side = 0.4, melt = 0.36, gold = true } or lines and { map = 1416, melt = 1 } or o.place and { side = 0.95 } or nil)
	K.emberShown(f.ember, hero)
	f.brand:SetShown(hero and true or false)
	K.ink(f.brand, skin.title)
	local top = hero and HERO - 4 or S.TOP
	at(f.title, top)
	f.title:SetPoint("RIGHT", f.step, "LEFT", -8, 0)
	local lh = math.ceil(K.lineH(f.title))
	f.step:ClearAllPoints()
	f.step:SetPoint("RIGHT", f, "TOPRIGHT", -S.PAD, -(top + lh / 2 + 1))
	K.ink(f.step, hero and skin.sub or skin.soft)
	f.hush:ClearAllPoints()
	f.hush:SetPoint("CENTER", hero and f.brand or f.step, "CENTER", 0, 0)
	f.hush:SetShown(hero or (o.step or "") ~= "")
	f.hush:SetSize(hero and 200 or math.ceil(f.step:GetStringWidth() or 40) + 2 * S.PAD, 76)      -- (never past the window's edge)
	K.paint(f.hush, skin.bg, 0.8)
	local y = top + lh + (hero and 9 or lines and 36 or 9)
	local body = o.body or lines and lines[1]
	f.body:SetShown(body and true or false)
	f.wash:SetShown(lines and true or false) f.bar:SetShown(lines and true or false)
	if body then
		at(f.body, y)
		f.body:SetWidth(inner)
		f.body:SetText(body)
		local h = math.ceil(f.body:GetStringHeight() or 16)
		if lines then
			f.wash:ClearAllPoints()
			f.wash:SetPoint("TOPLEFT", 0, -(y - 7))
			f.wash:SetHeight(h + 14)
			D.fade(f.wash, "HORIZONTAL", skin.accent, 0.2, skin.accent, 0)
			K.paint(f.bar, skin.accent)
			y = y + 8
		end
		y = y + h + 10
	end
	for i = 1, math.max(#f.lines, lines and #lines - 1 or 0) do
		local t, d = f.lines[i], f.dots[i]
		if not t then
			t = K.text(f, "small")
			t:SetWordWrap(true)
			d = K.glyph(f, "dot", 6, "ARTWORK")
			f.lines[i], f.dots[i] = t, d
		end
		local text = lines and lines[i + 1]
		t:SetShown(text and true or false)
		d:SetShown(text and true or false)
		if text then
			t:ClearAllPoints()
			t:SetPoint("TOPLEFT", S.PAD + 15, -y)
			t:SetWidth(inner - 15)
			t:SetText(text)
			d:ClearAllPoints()
			d:SetPoint("CENTER", f, "TOPLEFT", S.PAD + 3, -math.floor(y + K.lineH(t) / 2 + 0.5))
			K.paint(d, skin.accent)
			K.ink(t, skin.soft)
			y = y + math.ceil(t:GetStringHeight() or 14) + 7
		end
	end
	for _, c in pairs(P.controls) do c:Hide() end
	if ctl then
		at(ctl, y)
		if ctl.spread then ctl:spread(inner) end
		if ctl.style then ctl:style(skin) end
		ctl:Show()
		y = y + math.ceil(ctl:GetHeight() or 22) + 8
	end
	f.hint:SetShown(hint and true or false)
	if hint then
		at(f.hint, y)
		f.hint:SetWidth(inner)
		f.hint:SetText(hint)
		K.ink(f.hint, skin.sub)
		y = y + math.ceil(f.hint:GetStringHeight() or 14) + 8
	end
	say(f.go, o.go or "Next")
	f:SetHeight(y + 12 + K.PRIMARY_H + S.PAD)
	K.ink(f.body, lines and skin.text or skin.soft)
	f.skip:style(skin)
	f.back:style(skin)
	f.back:SetShown(o.back and true or false)
	;(o.place or P.place)(f)
	return f
end

-- Where the note goes: clear of the card and its arrow. Beside the card on the side away from
-- the arrow, else the other side, else above both, else below; kept on the screen. With no
-- card in view, a little above the middle of the screen.
local function rect(fr)
	if not (fr and fr.IsShown and fr:IsShown() and fr.GetLeft) then return nil end
	local l, r, t, b = fr:GetLeft(), fr:GetRight(), fr:GetTop(), fr:GetBottom()
	if not (l and r and t and b) then return nil end
	local k = ((fr.GetEffectiveScale and fr:GetEffectiveScale()) or 1) / ((UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()) or 1)
	return { l * k, r * k, t * k, b * k }
end
P.rect = rect
P.EDGE = 8          -- the note keeps this far inside the screen
-- The card, the arrow with the words under it, the screen's size, and whether a thing `w` wide and `h` tall with its
-- top left at x, y would cover none of them.
local function room(w, h)
	local card = rect(NakisRoadWindow)
	local sw = (UIParent.GetWidth and UIParent:GetWidth()) or 1024
	local sh = (UIParent.GetHeight and UIParent:GetHeight()) or 768
	local arrow = rect(_G.NakisRoadArrow)
	for _, key in ipairs(arrow and { "label", "sub", "talk" } or {}) do
		local r = rect(_G.NakisRoadArrow[key])
		if r and r[2] > r[1] then arrow = { min(arrow[1], r[1]), max(arrow[2], r[2]), arrow[3], min(arrow[4], r[4]) } end
	end
	local gap, E = 16, P.EDGE
	return card, arrow, sw, sh, function(x, y)
		if x < E or x + w > sw - E or y > sh - E or y - h < E then return false end
		for _, r in ipairs({ card, arrow or false }) do
			if r and x < r[2] + gap and x + w > r[1] - gap and y > r[4] - gap and y - h < r[3] + gap then return false end
		end
		return true
	end
end
-- (whether a thing that big is clear of them there, and how low the arrow and its words reach)
function P.clear(w, h)
	local _, arrow, _, _, clear = room(w, h)
	return clear, arrow and arrow[4]
end
function P.spot(w, h)
	local card, arrow, sw, sh, clear = room(w, h)
	if not card then return nil end
	local gap, E = 16, P.EDGE
	local top = math.max(math.min(card[3], sh - E), h + E)
	local mid = (card[1] + card[2]) / 2
	local away                                                   -- the side the arrow is not on; else toward the middle
	if arrow then away = (arrow[1] + arrow[2]) / 2 < mid and "right" or "left"
	else away = mid < sw / 2 and "right" or "left" end
	local right, left = { card[2] + gap, top }, { card[1] - gap - w, top }
	local x = math.max(E, math.min(sw - E - w, mid - w / 2))
	local high = math.max(card[3], arrow and arrow[3] or 0) + gap + h
	local low = math.min(card[4], arrow and arrow[4] or sh) - gap
	for _, at in ipairs({ away == "right" and right or left, away == "right" and left or right,
		arrow and { arrow[1] - 80 - w, top } or left, arrow and { arrow[2] + 80, top } or left,      -- (past the arrow and the words under it)
		{ x, high }, { x, low } }) do
		if clear(at[1], at[2]) then return at[1], at[2] end
	end
end
function P.place(f)
	f:ClearAllPoints()
	local x, y = P.spot(P.W, f:GetHeight() or 200)
	if not x then f:SetPoint("CENTER", UIParent, "CENTER", 0, 110) return end
	local px = K.px(f)
	f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", math.floor(x / px + 0.5) * px, math.floor(y / px + 0.5) * px)
end

P.controls = {}

local function open(f)
	if f:IsShown() then return end
	f:Show()
	if NR.opt("motion") and not NR.opt("quiet") then K.fade(f, 0, 1, 0.25) end
end

-- What is said once counts as said the moment it is up, whatever you do with it: press its button, fight on, log out.
-- tell(true) writes that down. A fight or a dungeon
-- that takes it away before you could read it brings it back, one time: tell(false).
local function clock() return GetTime and GetTime() or 0 end
local cut = {}          -- what was cut short already
local function short(what, at)
	if clock() - at >= P.READ or cut[what] then return false end
	cut[what] = true
	return true
end
local function once(f, what, tell)
	f.told, f.what, f.toldAt = tell, what, clock()
	tell(true)
end
local function putAway()
	if not (note and note:IsShown()) then return end
	note:Hide()
	if note.told and short(note.what, note.toldAt) then note.told(false) end
	note.told = false
end

-- What's new: the release's lines and one Close. Seen once it is up.
function P.whatsNew(e)
	e = e or P.NEWS[1]
	if not e then NR.say("nothing new to tell yet.") return false end
	P.hideTip()
	local f = note or build()
	f.redo = function() P.whatsNew(e) end
	lay({ title = "What's new", step = "Embertrace " .. e.v, lines = e.lines, go = "Close" })
	f.skip:Hide()
	f.onGo = function()
		f.redo = nil
		f:Hide()
		P.later(2)
	end
	open(f)
	local was = NakisRoadSettings.newsSeen
	if num(e.v) > num(was) then once(f, e, function(yes) NakisRoadSettings.newsSeen = yes and e.v or was end) end
	return true
end

-- The quiet word at the foot, beside the button.
local function skipWord(word)
	note.skip.t:SetText(word)
	note.skip:SetWidth(math.ceil(note.skip.t:GetStringWidth() or 28))
end

-- The note as the tour writes on it (Tour.lua): the frame, its laying out, its showing, the quiet word.
P.paper = { frame = function() return note or build() end, up = function() return note and note:IsShown() and true or false end, lay = lay, open = open, word = skipWord }

-- ---------------------------------------------------------------- a gift
-- What came with it, side by side, each with its name; shown once, after the welcome.
local row
local function giftRow(g)
	local E = NR.embers
	row = row or CreateFrame("Frame", nil, note or build())
	P.controls.gift = row
	local n, of = 0, 3
	for _, l in ipairs(g.looks or {}) do if l.friend then of = 4 end end
	local wide = math.floor((P.W - 2 * S.PAD) / of)
	row.t = row.t or {}
	local function put(art, name, w, h, l, r, by)
		n = n + 1
		local c = row.t[n]
		if not c then
			c = { lamp = D.lamp(row, 96, 78, "ARTWORK", 0), pic = row:CreateTexture(nil, "ARTWORK", nil, 1), say = K.text(row, "small", "ARTWORK", "CENTER") }
			c.say:SetWordWrap(false)
			row.t[n] = c
		end
		c.lamp:ClearAllPoints() c.lamp:SetPoint("CENTER", row, "TOPLEFT", (n - 0.5) * wide, -32)
		c.pic:ClearAllPoints() c.pic:SetPoint("CENTER", c.lamp, "CENTER", by and by[1] or 0, by and by[2] or 0)
		c.pic:SetTexture(art) c.pic:SetTexCoord(l or 0, r or 1, 0, 1) c.pic:SetSize(w, h)
		c.say:ClearAllPoints() c.say:SetPoint("CENTER", row, "TOPLEFT", (n - 0.5) * wide, -74)
		c.say:SetText(name)
	end
	for _, l in ipairs(g.looks or {}) do
		if l.kind == "arrow" and n < 3 then put(l.art, l.name, 60, 60) elseif l.kind == "card" and n < 2 then put(l.art, l.name, 62, 62, 0, 0.5, l.mid) end
		if l.friend then put(l.friend.art, l.friend.name, 58, 58, 0, 0.5) end          -- (what comes with it)
	end
	for _, key in ipairs(g.have or {}) do if n < 2 then put(K.ART .. "ember-card-" .. key, E.BY[key].name or "Card", 62, 62, 0, 0.5) end end
	if g.embers then put(K.stampOf(true), g.embers .. " embers", 50, 50) end
	row:SetSize(P.W - 2 * S.PAD, 90)
	function row:style(skin) for _, c in ipairs(self.t) do K.paint(c.lamp, skin.accent, 0.16) K.ink(c.say, skin.sub) end end
	return row
end
function P.thanks(g)
	P.hideTip()
	local f = note or build()
	f.redo = function() P.thanks(g) end
	lay({ title = g.thanks[1], body = g.thanks[2], ctl = giftRow(g), hint = g.thanks[3], go = "Thank you", hero = true })
	f.skip:Hide()
	f.onGo = function()
		f.redo = nil
		f:Hide()
		P.later(4)
	end
	open(f)
	once(f, g, function(yes) NakisRoadSettings.gifts[g.key] = yes or "next" end)
	return true
end



























































































































-- ---------------------------------------------------------------- first tips
-- Each points at the real thing on the card, the first time it shows. `at` gives the frame.
local function seen(f) return f and f.IsVisible and f:IsVisible() and true or false end
local function card() return NakisRoadWindow and seen(NakisRoadWindow) end
-- The box's question (the x says no), or a dungeon's "Do it". An escort's or an elite's banner
-- says what its two words do itself: no tip.
local TWO = { ask = true, dungeon = true, mine = true }      -- (mine: answered already, a click takes it back)
local function nearOf(kind)
	local W, pick = NR.window, NR.near and NR.near.pick
	local box = W and W.parts and W.parts.now.near
	if not (pick and seen(box)) then return nil end
	if kind == "dungeon" then
		local yes = pick.kind == "dungeon" and rawget(box, "yes")
		return seen(yes) and yes or nil
	end
	return W.OFFER and W.OFFER[pick.kind] and not TWO[pick.kind] and box or nil
end
P.TIPS = {
	{ key = "arrow", title = "The arrow", text = "This arrow points to your next step, so just follow it. Is it in your way? Drag it anywhere you like.",
		at = function() local a = _G.NakisRoadArrow return seen(a) and a or nil end, above = true },
	{ key = "steps", title = "What comes next", text = "These are the steps after this one. Don't want to do one of them? Simply right-click it to skip it.",
		at = function() local W = NR.window local r = W and W.parts and W.parts.rows[1] return seen(r) and r or nil end },
	{ key = "offer", title = "A question for you", text = "Now and then I ask you something here. Click it for yes or pick an answer, or click the small x if you'd rather not.", at = function() return nearOf("offer") end },
	{ key = "dungeon", title = "A dungeon on your way", text = "This one fits your level. Take me there brings you to its quests first, if it has any, and then to its door. Click Not this one, and I won't suggest it again.",
		at = function() return nearOf("dungeon") end },
}

local tip, tipAt, tipUntil, looking = nil, nil, 0, false

local function tipsLeft()
	local t = NakisRoadSettings and NakisRoadSettings.tips
	if type(t) ~= "table" or t.off then return false end
	for _, e in ipairs(P.TIPS) do if not t[e.key] then return true end end
	return false
end
P.tipsLeft = tipsLeft

function P.hideTip()
	if tip and tip:IsShown() then tip:Hide() end
end

local function tipDone(off)
	local t = NakisRoadSettings and NakisRoadSettings.tips
	if t and tipAt then t[tipAt] = true end
	if t and off then t.off = true end
	tipAt = nil
	P.hideTip()
	tipUntil = clock() + P.TIP_GAP
end

-- A fight, or you log out: a tip you had time to read is done, else it comes again, one time.
local function tipAway()
	if not (tip and tip:IsShown()) then return end
	if not short(tipAt, tipUntil - P.TIP_FOR) then return tipDone() end
	tip:Hide()
	tipAt, tipUntil = nil, 0
end
NR.on("PLAYER_LOGOUT", tipAway)

local function buildTip()
	tip = CreateFrame("Frame", "NakisRoadTip", UIParent)
	tip:SetFrameStrata("DIALOG")
	tip:SetClampedToScreen(true)
	tip:SetSize(P.TIP_W, 40)
	tip:EnableMouse(true)
	-- the little pointer: a corner standing out of the bubble's edge, its outline behind the body and
	-- its fill over the edge, so the outline runs on round it
	tip.point = { D.mark(tip, "gem", 32, "BACKGROUND", -7), D.mark(tip, "gem", 30, "ARTWORK", -8) }
	tip.point[1]:SetPoint("CENTER", tip.point[2])
	tip.title = K.text(tip, "title")
	tip.title:SetPoint("TOPLEFT", S.PAD, -13)
	tip.title:SetWordWrap(false)
	tip.text = K.text(tip, "body")
	tip.text:SetWordWrap(true)
	tip.text:SetPoint("TOPLEFT", tip.title, "BOTTOMLEFT", 0, -4)
	tip.text:SetWidth(P.TIP_W - 2 * S.PAD)
	tip.close = K.iconButton(tip, "close", 14, "Got it", function() tipDone() end)
	tip.close.rest = "text"
	tip.off = K.textButton(tip, "No more tips", 80, "note", nil, function() tipDone(true) end)
	tip.off:SetWidth(math.ceil(tip.off.t:GetStringWidth() or 80))
	tip.off:SetPoint("BOTTOMLEFT", S.PAD, 12)
	tip:Hide()
end

-- Shows tip `e` beside frame `at`: outside the card, level with it; above the arrow. Its pointer
-- stands on the edge that faces the thing. Where it would cover the card, the arrow or the arrow's words it goes
-- under the card, then over it, then wherever the tour's note would find room; with none at all it waits.
function P.showTip(e, at)
	if not tip then buildTip() end
	local skin = NR.skin()
	tip.title:SetText(e.title)
	tip.text:SetText(e.text)
	local lh = math.ceil(K.lineH(tip.title))
	tip:SetHeight(13 + lh + 4 + math.ceil(tip.text:GetStringHeight() or 16) + 10 + 16 + 12)
	local top, foot = D.mix(skin.bg, skin.accent, 0.08, 1), D.mix(skin.bg2, skin.accent, 0.03, 1)
	local rim = D.body(tip, skin, top, foot).rim
	local l = skin.title
	rim:set(nil, l[1], l[2], l[3], 0.42)
	K.ink(tip.title, skin.text)
	K.ink(tip.text, skin.soft)
	tip.off:style(skin)
	tip.close:ClearAllPoints()
	tip.close:SetPoint("CENTER", tip, "TOPRIGHT", -S.PAD - 5, -math.floor(13 + lh / 2 + 0.5))
	tip.close:style(skin)
	local w, h, pad = P.TIP_W, tip:GetHeight(), 22
	local card, _, sw, sh, clear = room(w, h)
	local a = rect(at) or card
	if not a then return false end
	local mid, high = (a[1] + a[2]) / 2, (a[3] + a[4]) / 2
	local level = max(h + P.EDGE, min(sh - P.EDGE, high + h / 2))
	local function over(r, x) return { "BOTTOM", r[3] + pad + h, x or r[1] } end
	local spots = e.above and { over(a, card and mid < (card[1] + card[2]) / 2 and a[2] - w), over(a) }      -- above it, leaning away from the card
		or { { "LEFT", level, card[2] + pad }, { "RIGHT", level, card[1] - pad - w }, { "TOP", card[4] - pad, min(card[2], sw - P.EDGE) - w }, over(card) }
	local side, x, y
	for _, s in ipairs(spots) do if not side and clear(s[3], s[2]) then side, y, x = s[1], s[2], s[3] end end
	if not side then x, y = P.spot(w, h) end
	if not x then return false end
	-- (held by the card or the arrow, so it goes along when they move)
	local by = e.above and at or NakisRoadWindow
	local r = e.above and a or card
	tip:ClearAllPoints()
	if side == "TOP" then tip:SetPoint("TOPLEFT", by, "BOTTOMLEFT", x - r[1], y - r[4])
	else tip:SetPoint("TOPLEFT", by, "TOPLEFT", x - r[1], y - r[3]) end
	local flat = side == "TOP" or side == "BOTTOM"
	local along = flat and max(30 - w / 2, min(w / 2 - 30, mid - x - w / 2)) or 0
	for _, p in ipairs(tip.point) do p:SetShown(side and true or false) end
	tip.point[2]:ClearAllPoints()
	tip.point[2]:SetPoint("CENTER", tip, side or "LEFT", along, flat and 0 or high - y + h / 2)
	K.paint(tip.point[1], l, 0.42)
	K.paint(tip.point[2], side == "BOTTOM" and foot or side == "TOP" and top or D.mix(top, foot, 0.5))
	tipAt = e.key
	tipUntil = clock() + P.TIP_FOR
	tip:Show()
	if NR.opt("motion") and not NR.opt("quiet") then K.fade(tip, 0, 1, 0.25) end
	return true
end

-- One look for a tip to show. Never in a fight, never over a note, never while hidden away.
function P.tipLook()
	if tip and tip:IsShown() then
		if not P.calm() or NR.near.dead() then return tipAway() end
		local there = clock() < tipUntil
		for _, e in ipairs(P.TIPS) do if e.key == tipAt and not e.at() then there = false end end      -- what it speaks of is gone: so is the tip
		if not there then tipDone() end
		return
	end
	if not tipsLeft() or clock() < tipUntil then return end
	if not P.calm() or NR.near.dead() or (note and note:IsShown()) or P.stowed() or not card() then return end
	if NakisRoadChar and NakisRoadChar.welcome then return end
	local t = NakisRoadSettings.tips
	for _, e in ipairs(P.TIPS) do
		if not t[e.key] then
			local at = e.at()
			if at then return P.showTip(e, at) end
		end
	end
end

-- The tips look again every few seconds while some are still to come; then they stop for good.
local function tipBeat()
	looking = false
	if not tipsLeft() then return end
	P.tipLook()
	looking = true
	C_Timer.After(P.TIP_LOOK, tipBeat)
end
function P.watchTips() if not looking and tipsLeft() then looking = true C_Timer.After(P.TIP_LOOK, tipBeat) end end

-- ---------------------------------------------------------------- what shows when
-- The welcome first (a new character), then what's new, a friend's question, then the tips.
function P.check()
	if note and note:IsShown() then return false end
	if not P.calm() then return false end                     -- the fight's end or the way out of the dungeon looks again
	local picker = _G.NakisRoadPersonaPicker
	if picker and picker.IsShown and picker:IsShown() then P.later(10) return false end
	if NakisRoadChar and NakisRoadChar.welcome then
		-- a stop on your screen, and you're reading: it waits, it never shuts your book (not halfway through, either)
		if math.floor(tonumber(NakisRoadChar.welcome) or 1) <= #P.TOUR and NR.book.isOpen() then P.later(5) return false end
		return P.resume()
	end
	if P.gift() then return P.thanks(P.gift()) end
	local e = P.unseen()
	if e then return P.whatsNew(e) end




	P.watchTips()
	return false
end

-- Into a dungeon: put away, shown again outside (NakisEmber/Polish.lua looks again then).
NR.on("PLAYER_ENTERING_WORLD", function()
	if not P.calm() then putAway() P.hideTip() end
end)
NR.on("PLAYER_REGEN_DISABLED", function()
	putAway()          -- out of the fight's way: what still needs you (the tour, a question) is back after it
	tipAway()
end)

-- /ember tips: they start again, one at a time, as each thing first shows.
function P.tipsAgain()
	tipUntil = 0
	P.watchTips()
end

-- ---------------------------------------------------------------- the quick menu
-- The few switches people reach for mid-play, all of them settings that already exist.
function P.menuList()
	return {
		{ "Open the book", fn = function() if NR.book then NR.book.open() end end },
		{ "Nearest shop or inn...", fn = function() if NR.nearest then NR.nearest.menu(P.menuOwner) end end },
		{ "Lock the card", key = "lock" },
		{ "See-through in a fight", key = "fadeCombat" },
		{ "Show the arrow", key = "arrow" },
		{ NakisRoadChar.hidden and "Show everything" or "Hide everything", fn = function() P.hideAll() end },
		{ "All settings", fn = function() NR.config() end },
	}
end
function P.flip(key)
	NR.setOpt(key, not NR.opt(key))
	if NR.book and NR.book.isOpen and NR.book.isOpen("settings") and NR.book.redraw then NR.book.redraw() end
end
-- The menu: the small windows' head, then one row for each thing. `m`: title, ember (the mark before it),
-- rows of { left, who = the middle, ink = a word's colour, far = the figure, key = a setting to flip,
-- fn = what a click does, on = the arrow is on it, picked = lit without a word (the one now chosen) }. It opens at the pointer, and goes with a click
-- outside it, Escape, or a click on any row that does something.
local menu
local function shut() if menu then menu:Hide() end end
local function menuRow(i)
	local r = CreateFrame("Button", nil, menu)
	r:SetHeight(S.ROW)
	r:SetPoint("LEFT") r:SetPoint("RIGHT")
	r:SetPoint("TOP", 0, -(S.TOP + 32 + (i - 1) * S.ROW))
	r.a, r.b, r.c = K.text(r, "body"), K.text(r, "body"), K.text(r, "body", "OVERLAY", "RIGHT")
	r.a:SetPoint("LEFT", S.PAD, 0)
	r.c:SetPoint("RIGHT", -S.PAD, 0)
	r.b:SetPoint("RIGHT", r.c, "LEFT", -10, 0)
	r.b:SetWordWrap(false)
	function r:ink()
		local skin, it = NR.skin(), self.it
		local able = it.fn or it.key
		D.lit(self, skin, it.on or it.picked or self.hot and able, false, P.W * 0.86)
		K.ink(self.a, (it.on or it.picked) and skin.title or it.far and skin.sub or not able and skin.sub or self.hot and skin.text or skin.soft)
		K.ink(self.b, skin.words[it.ink or "who"])
		K.ink(self.c, it.note and skin.dim or skin.text)
		if rawget(self, "ic") then K.paint(self.ic, skin.warm) end
		if rawget(self, "sw") then self.sw:style(skin) end
	end
	r:SetScript("OnEnter", function(self) self.hot = true self:ink() end)
	r:SetScript("OnLeave", function(self) self.hot = false self:ink() end)
	r:SetScript("OnClick", NR.timed(function(self)
		local it = self.it
		if it.key then P.flip(it.key) self:ink() return end           -- a switch: the menu stays, to flip another
		if not it.fn then return end
		shut()
		menu.stay = true                                              -- "Nearest..." opens where this one stood
		it.fn()
		menu.stay = false
	end, "quick menu"))
	menu.rows[i] = r
	return r
end
function P.list(owner, m)
	if not menu then
		menu = CreateFrame("Frame", "NakisRoadMenu", UIParent)
		menu:SetFrameStrata("FULLSCREEN_DIALOG")
		menu:SetClampedToScreen(true)
		menu:EnableMouse(true)
		menu.rows, menu.stay = {}, false
		S.head(menu)
		menu.ember = K.ember(menu, 24)
		menu.ember:SetPoint("CENTER", menu, "TOPLEFT", S.PAD + 10, -S.TOP - 12)
		if UISpecialFrames then UISpecialFrames[#UISpecialFrames + 1] = "NakisRoadMenu" end       -- Escape closes it
		-- a press anywhere else closes it; listened for only while it is up
		menu:SetScript("OnEvent", function(self)
			if self:IsMouseOver() then return end
			local o = self.owner
			self.by, self.shutAt = o and o.IsMouseOver and o:IsMouseOver() and o or nil, GetTime()
			self:Hide()
		end)
		menu:SetScript("OnShow", function(self) pcall(self.RegisterEvent, self, "GLOBAL_MOUSE_DOWN") end)
		menu:SetScript("OnHide", function(self) pcall(self.UnregisterEvent, self, "GLOBAL_MOUSE_DOWN") end)
		menu:Hide()
		NR.onSkin(shut)
	end
	if menu.by == owner and owner and GetTime() - (menu.shutAt or 0) < 0.4 then menu.by = nil return end     -- a second click on its button only closes it
	menu.owner = owner
	S.paint(menu, P.W, 62, { gold = true })
	menu.title:SetText(m.title)
	menu.title:ClearAllPoints()
	menu.title:SetPoint("TOPLEFT", S.PAD + (m.ember and 28 or 0), -S.TOP)
	K.emberShown(menu.ember, m.ember)
	local col = 0
	for i, it in ipairs(m.rows) do
		local r = menu.rows[i] or menuRow(i)
		r.it, r.hot = it, false
		r.a:SetText(it[1])
		r.b:SetText((it.who or "") .. (it.on and (it.who and "   " or "") .. NR.hex(NR.skin().title) .. "arrow on it|r" or ""))
		r.c:SetText(it.far or it.note or "")
		-- a row with a mark (the card's "Also waiting"): the mark first, its words after it, the why at the right
		if it.icon and not rawget(r, "ic") then
			r.ic = K.glyph(r, it.icon, 15)
			r.ic:SetPoint("CENTER", r, "LEFT", S.PAD + 8, 0)
		end
		if rawget(r, "ic") then r.ic:SetShown(it.icon and true or false) if it.icon then K.setGlyph(r.ic, it.icon) end end
		r.a:SetPoint("LEFT", S.PAD + (it.icon and 24 or 0), 0)
		if it.note and (r.a:GetStringWidth() or 0) + (r.c:GetStringWidth() or 0) + 24 + 12 > P.W - 2 * S.PAD then r.c:SetText("") end      -- (no room for the why: what to do stands whole)
		if it.far then col = math.max(col, r.a:GetStringWidth() or 0) end
		if it.key and not rawget(r, "sw") then
			r.sw = K.switch(r, "", it.key)
			r.sw:SetSize(32, 16)
			r.sw:SetPoint("RIGHT", -S.PAD, 0)
			r.sw:EnableMouse(false)
		end
		if rawget(r, "sw") then r.sw.key = it.key or r.sw.key r.sw:SetShown(it.key and true or false) end
	end
	col = math.max(112, math.ceil(col) + 14)
	for i, r in ipairs(menu.rows) do
		r.b:SetPoint("LEFT", S.PAD + col, 0)
		r:SetShown(i <= #m.rows)
		if i <= #m.rows then r:ink() end
	end
	menu:SetSize(P.W, S.TOP + 32 + #m.rows * S.ROW + 10)
	if not menu.stay then
		local x, y = nil, nil
		if GetCursorPosition then x, y = GetCursorPosition() end
		local k = UIParent.GetEffectiveScale and UIParent:GetEffectiveScale() or 1
		menu:ClearAllPoints()
		if x and y then menu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / k, y / k)
		else menu:SetPoint("TOPRIGHT", owner, "BOTTOMLEFT", 0, 0) end
	end
	menu:Show()
	return menu
end
function P.menu(owner)
	P.menuOwner = owner
	return P.list(owner, { title = "Embertrace", ember = true, rows = P.menuList() })
end

-- ---------------------------------------------------------------- the card, standing still
-- P.still(parent, width, full): the card as any theme draws it, cut from the card's own parts, with a
-- step written on it: the Themes page shows the look you point at, Settings what its switches change
-- (`full`: the tip above, the box beside the step, the item button and the target list, each only while
-- its switch is on). s:paint(key, w, h) draws it as large as fits w by h. Nothing on it moves.
local Book, D = NR.book, NR.dusk
local FACE = K.FONTS
local BUNDLED
-- The place a look is shown in, w by h: the card's strip in that look's own light where the zone pictures
-- are installed, else the zone you stand in, washed with the look's colour.
function P.lookView(t, key, w, h, fx, fy)
	if D.own(t, NR.skins[key], w, h, fx, fy) then return end
	if not BUNDLED then
		BUNDLED = {}
		for i = 1, 26 do BUNDLED[NR.skinOrder[i] or ""] = true end      -- a theme another addon added has no picture of its own
	end
	if D.places() and BUNDLED[key] then return D.view(t, "theme-" .. key, w, h, true, fx, fy) end
	D.view(t, C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player"), w, h, true, fx, fy)
	local s = NR.skins[key]
	local c = D.mix(s.accent, { 1, 1, 1 }, s.light and 0.75 or 0.45)
	t:SetVertexColor(c[1], c[2], c[3], 1)
end
-- The small picture that stands for a look in the list: a place of its own, in its own light.
local LAND = { journal = 1424, nightbound = 1421, warbound = 1418, wildwood = 1445, blossom = 1440, ember = 1428, daylight = 1417, horde = 1413, sakura = 1441,
	jade = 1434, midnight = 1443, frost = 1416, parchment = 1420, glass = 1435, contrast = 1441, forever = 1441, foreverdusk = 1443, obsidian = 1427,
	ashen = 1422, bloodstone = 1423, tidewater = 1434, verdant = 1444, voidstone = 1451, sandstone = 1446, moonwell = 2482, rosewood = 1425 }
function P.tileView(t, key, w, h)
	if NR.skins[key].tile then
		t:SetTexture(NR.skins[key].tile)
		D.crop(t, w, h, 256, 170, 0.5, 0.4, 256, 256)
		return t:SetVertexColor(1, 1, 1, 1)
	end
	if D.places() and LAND[key] then
		t:SetTexture(D.PLACES .. "tile-" .. key)
		D.crop(t, w, h, 256, 170, 0.5, 0.4, 256, 256)
		return t:SetVertexColor(1, 1, 1, 1)
	end
	D.view(t, LAND[key] or 1424, w, h, true, 0.5, 0.4)
	local s = NR.skins[key]
	local c = D.mix(s.accent, { 1, 1, 1 }, s.light and 0.75 or 0.45)
	t:SetVertexColor(c[1], c[2], c[3], 1)
end
-- how a bound or forged look's surface is laid: its hide or plate, in its own tint
local function plate(owner, t, s, size)
	local c = s.tint or K.ONE
	K.tile(owner, t, K.mat(s, s.cover or "leather"), size, size)
	K.retile(owner)
	t:SetVertexColor(c[1], c[2], c[3], 1)
end
local function shade(fs, light, a) fs:SetShadowColor(0, 0, 0, light and 0 or a or 0.8) end

local COMING = { { "go", 0, "who", "\"Swamp Eye\" Jarl", "" }, { "hand", 12, "quest", "Soothing Spices", " hand in" },
	{ "pick", 12, "quest", "Jarl Needs Eyes", " pick up" }, { "pick", 0, "quest", "The Severed Head", " from " } }
-- Embertrace's ember, still, in the colour of a fire: o.rock is the coal (place and size that), o:dye(colour or nil)
-- lays the fire over it. `large`: drawn from the big painting, for more than 40 or so units.
function P.coal(parent, layer, sub, large)
	local o, from = {}, K.EMBER .. (large and "-l-bright" or "-bright")
	o.rock = parent:CreateTexture(nil, layer, nil, sub)
	o.rock:SetTexture(from)
	function o:dye(c)
		if c and not self.fire then
			for i, n in ipairs({ "fire", "heart" }) do
				local t = parent:CreateTexture(nil, layer, nil, sub + i)
				t:SetTexture(from .. "-" .. n)
				t:SetAllPoints(self.rock)
				self[n] = t
			end
			self.heart:SetBlendMode("ADD")
		end
		self.rock:SetTexture(c and from .. "-rock" or from)
		if not self.fire then return end
		self.fire:SetShown(c and true or false) self.heart:SetShown(c and true or false)
		if c then self.fire:SetVertexColor(K.deep(c)) self.heart:SetVertexColor(K.heart(c)) end
	end
	return o
end

function P.still(parent, W, full)
	local f = CreateFrame("Frame", nil, parent)
	local card = CreateFrame("Frame", nil, f)
	local box = CreateFrame("Frame", nil, card)           -- the step to do: on its paper, in its well, or on nothing
	local over = CreateFrame("Frame", nil, box)           -- every word and mark, over both
	over:SetAllPoints(card)
	f.card, f.box, f.over = card, box, over
	local mine
	local words, k = {}, 1
	-- everything is measured at the card's own size and drawn at `k` of it, to the half unit
	local function z(n) return math.floor(n * k * 2 + 0.5) / 2 end
	local function pt(o, point, rel, at, x, y) o:ClearAllPoints() o:SetPoint(point, rel, at, z(x), z(y)) end
	local function sized(o, w, h) o:SetSize(z(w), z(h or w)) end
	local function word(role, tone, text, x, right, on)
		local fs = K.text(on or over, role, "OVERLAY", right and "RIGHT" or "LEFT")
		fs:SetWordWrap(false)
		if text then fs:SetText(text) end
		words[#words + 1] = { fs, tone, x, right, role }
		return fs
	end
	-- a word on its line: its middle `y` down the card
	local function line(fs, y)
		for _, w in ipairs(words) do
			if w[1] == fs then return pt(fs, w[4] and "RIGHT" or "LEFT", over, w[4] and "TOPRIGHT" or "TOPLEFT", w[4] and -w[3] or w[3], -y) end
		end
	end
	local function mark(o, x, y, size) sized(o, size) pt(o, "CENTER", over, x < 0 and "TOPRIGHT" or "TOPLEFT", x, -y) end
	-- the head: the place, the marks, its name and the two bars
	card.plate = card:CreateTexture(nil, "BACKGROUND", nil, -5)
	card.plate:SetAllPoints()
	local scene = D.scene(card, "BACKGROUND", -4, "veil", 10, "top")
	scene.pic:SetPoint("TOPLEFT", 0.4, 0) scene.pic:SetPoint("TOPRIGHT", -0.4, 0)      -- half a pixel in: rounded to whole ones it never passes the rim
	local melt = K.flat(card, "BACKGROUND", -3)
	local veil = K.flat(card, "BACKGROUND", -3)         -- (a pale theme: paper over the picture, as on the card)
	veil:SetAllPoints(scene.pic)
	D.round(card, veil, 10, "top")
	melt:SetPoint("TOPLEFT", scene.pic, "BOTTOMLEFT") melt:SetPoint("TOPRIGHT", scene.pic, "BOTTOMRIGHT")
	local ember = P.coal(over, "ARTWORK", 0)
	local icons, open, rows, doors, acts, tabs = {}, {}, {}, {}, {}, {}
	for i, name in ipairs({ "close", "sliders", "fold", "steps", "guides" }) do icons[i] = K.glyph(over, name, 15, "ARTWORK") end
	local zone, pct = word("title", "title", "Dustwallow Marsh", 36), word("numSmall", "text", "33%", 16, true)
	local level = word("level", "text", "39", 0)
	level:SetJustifyH("CENTER")
	local xp, way = D.bar(over, 5), D.bar(over, 2)
	for i = 1, 3 do open[i] = D.mark(over, "open", 11, "ARTWORK", 2) end
	local step, ahead, clock = word("line", "soft", "Step 33 of 108", 38), word("line", "good", "4 levels ahead", 0), word("line", "soft", "53:24", 16, true)
	-- the step
	local done, doneMark = word("line", "sub", "Soothing Spices: done", 38), D.mark(over, "done2", 16, "ARTWORK", 2)
	local lamp = D.lamp(box, 266, 170, "BACKGROUND", 4)
	lamp:SetTexCoord(0.468, 1, 0, 1)
	local now, road, grown = D.now(over, 25), D.route(over), D.garland(over)
	f.now = now.gem
	local title = word("title", "pgtext", nil, 38)
	title:SetWordWrap(true)
	title:SetJustifyV("TOP")
	local count, place, danger = word("numBig", "pgquest", "0/1", 16, true), word("small", "pgplace", "The Theramore Docks", 38), word("small", "pgbad", "guarded town", 0)
	local yards, foot, where = word("yards", "pgtext", "340 yd", 38), word("small", "pgsub", "0:52 on foot", 0), word("line", "pgsub", "Inside the Captain's Footlocker", 38)
	for i, name in ipairs({ "next", "back", "skipped" }) do acts[i] = K.glyph(over, name, 15, "ARTWORK") end
	local paper = K.flat(box, "BACKGROUND", 2)           -- the high-contrast look's lighter step
	paper:SetAllPoints()
	f.box = box
	-- beside it, and what comes after
	local near = full and { wash = K.flat(over, "BORDER", 1), bar = K.flat(over, "ARTWORK", 1), x = K.glyph(over, "close", 11, "ARTWORK"),
		t = word("small", "accent", "While you're here", 50), far = word("small", "sub", "70 yd", 34, true), say = word("small", "soft", nil, 50) }
	if near then
		K.thin(near.bar, "w", 2)
		near.bar:SetPoint("TOPLEFT", near.wash) near.bar:SetPoint("BOTTOMLEFT", near.wash)
	end
	for i, c in ipairs(COMING) do rows[i] = { D.mark(over, "go2", 16, "ARTWORK", 2), word("small", "sub", nil, 38 + c[2]) } end
	local far = word("small", "sub", "1.4k yd", 16, true)
	local rule = K.flat(over, "ARTWORK")
	K.thin(rule, "h", 1)
	local bags, bagMark = word("small", "soft", "Sell soon, 2 bag slots left", 38), K.glyph(over, "warn", 15, "ARTWORK")
	for i, name in ipairs({ "Steps", "Journey", "Log", "Splits", "Guides", "Themes" }) do doors[i] = word("door", "sub", name, 0) end
	local grip = K.glyph(over, "grip", 11, "ARTWORK")
	local frame = K.slice(over, 128, 36, 15, "OVERLAY", 5)
	-- the tabs on its top edge
	for i, name in ipairs({ "Route", "Scarlet Monastery" }) do
		local t = CreateFrame("Frame", nil, f)
		t.face = K.slice(t, 64, 24, 8, "BACKGROUND", 1, true):place(0):set(K.GLASS .. "panel")
		t.t = word("tab", i == 1 and "title" or "sub", name, 0, nil, t)
		tabs[i] = t
	end
	local gem, plus = D.mark(tabs[1], "gem", 11, "ARTWORK", 1), K.glyph(f, "plus", 11, "ARTWORK")
	card:SetFrameLevel((tabs[2]:GetFrameLevel() or 1) + 2)
	box:SetFrameLevel((card:GetFrameLevel() or 1) + 1)
	over:SetFrameLevel((card:GetFrameLevel() or 1) + 2)
	-- round it, on Settings: the tip above, the item button and the target list below
	local slip, item, list
	if full then
		slip, list = CreateFrame("Frame", nil, f), CreateFrame("Frame", nil, f)
		slip.icon = K.glyph(slip, "bulb", 15, "ARTWORK")
		slip.b, slip.t = word("small", "title", "Tip", 0, nil, slip), word("small", "soft", "Crates come back after 3 minutes.", 0, nil, slip)
		item = D.icon(f, 55)
		list.a, list.b, list.n = word("small", "who", "Firemane Scout", 0, nil, list), word("small", "who", "Theramore Guard", 0, nil, list), word("num", "text", "0/7", 0, true, list)
		list.rule = K.flat(list, "ARTWORK")
		K.thin(list.rule, "h", 1)
	end
	local function on(key) return full and NR.opt(key) and true or false end

	-- Parts of the drawing on their own: the game's Lua lets one function reach for 60 things outside it and no more.
	local function around(c, tip, it, tl)
		slip:SetShown(tip) item:SetShown(it) list:SetShown(tl)
		if tip then
			sized(slip, W, 33)
			slip:SetPoint("TOPLEFT")
			D.body(slip, c, c.bg, c.bg)                 -- (too low for a fade: one ground)
			sized(slip.icon, 15)
			pt(slip.icon, "CENTER", slip, "LEFT", 18, 0) pt(slip.b, "LEFT", slip, "LEFT", 38, 0) pt(slip.t, "LEFT", slip.b, "RIGHT", 6, 0)
			K.paint(slip.icon, c.warm)
		end
		if it then
			sized(item, 55)
			pt(item, "TOPLEFT", card, "BOTTOMLEFT", 0, -11)
			item:set("Interface\\Icons\\INV_Scroll_03", nil, c)
		end
		if tl then
			sized(list, it and W - 65 or W, 55)
			pt(list, "TOPRIGHT", card, "BOTTOMRIGHT", 0, -11)
			D.body(list, c)
			pt(list.a, "LEFT", list, "TOPLEFT", 14, -14) pt(list.b, "LEFT", list, "TOPLEFT", 14, -41) pt(list.n, "RIGHT", list, "TOPRIGHT", -14, -14)
			list.rule:ClearAllPoints()
			list.rule:SetPoint("LEFT", z(14), 0) list.rule:SetPoint("RIGHT", -z(14), 0)
			K.paint(list.rule, c.line, 0.08)
		end
	end
	local function tabsUp(c, bound, pet)
		tabs[2].t:SetText(pet and "Monastery" or "Scarlet Monastery")          -- (shorter where a pet lies, as on the card)
		local x = z(bound and 18 or 28)
		for i, t in ipairs(tabs) do
			local lead = z(i == 1 and 22 or 10)
			local tw = math.ceil((t.t:GetStringWidth() or 60) + lead + z(10))
			t:SetSize(tw, z(25) + 12)
			t:ClearAllPoints()
			t:SetPoint("TOPLEFT", card, "TOPLEFT", x, z(25))
			t.t:ClearAllPoints()
			t.t:SetPoint("LEFT", t, "TOPLEFT", lead, -z(13))
			local g = i == 1 and c.bg or D.mix(c.bg, c.bg2, 0.5)
			t.face:set(nil, g[1], g[2], g[3], i == 1 and 1 or 0.72)
			x = x + tw + z(3)
		end
		sized(gem, 11)
		pt(gem, "CENTER", tabs[1], "TOPLEFT", 13, -13)
		K.paint(gem, c.warm)
		sized(plus, 11)
		plus:ClearAllPoints()
		plus:SetPoint("CENTER", card, "TOPLEFT", x + z(10), z(12))
		K.paint(plus, NR.skin().sub)      -- it stands on what lies behind the card
	end
	local function footAt(c, y, inset, locked)
		rule:ClearAllPoints()
		rule:SetPoint("TOPLEFT", z(38), -z(y + 4)) rule:SetPoint("RIGHT", -z(16), 0)
		D.rule(rule, c, 0.2)
		line(bags, y + 20)
		mark(bagMark, 18, y + 20, 15)
		K.paint(bagMark, c.warm)
		local sum = 0
		for _, d in ipairs(doors) do sum = sum + (d:GetStringWidth() or 30) end
		local x, gap = z(38), math.min(20 * k, (z(W - 62) - sum) / 5)
		for _, d in ipairs(doors) do
			d:ClearAllPoints()
			d:SetPoint("LEFT", over, "TOPLEFT", math.floor(x + 0.5), -z(y + 42))
			x = x + (d:GetStringWidth() or 30) + gap
		end
		K.setGlyph(grip, locked and "lock" or "grip")
		sized(grip, 11)
		pt(grip, "BOTTOMRIGHT", over, "BOTTOMRIGHT", -(6 + inset * 2), 6 + inset * 2)
		K.paint(grip, c.dim)
	end
	-- Your own words on it: where you are, your level, and the step your card has now with the ones after it.
	local ACT = { accept = "Pick up ", turnin = "Hand in ", ["do"] = "Work on " }
	function mine(c, pg, inks)
		local G = NR.guide
		local here = (GetRealZoneText and GetRealZoneText()) or ""
		zone:SetText(here) place:SetText(here)
		level:SetText(tostring((UnitLevel and UnitLevel("player")) or 1))
		local step_ = G.route and G.route.steps[G.index or 0]
		if not step_ then return end
		local function named(s, tone) return (ACT[s.k] or "") .. NR.hex(tone) .. (NR.window.split(s) or s.text or "") .. "|r" end
		title:SetText(named(step_, pg.words.quest))
		local face, _ = K.typeOf("title", c)[1]
		for _, size in ipairs({ 20, 18.5, 17, 15.5 }) do        -- one line of it, as large as fits
			if (title:GetStringWidth() or 0) <= z(W - 54) then break end
			K.setFont(title, rawget(title, "askFace") or face, size * k)
		end
		step:SetText(("Step %d of %d"):format(G.index, #G.route.steps))
		danger:SetText("") count:SetText("") where:SetText("")
		local list = G.upcoming(#rows)
		for i, r in ipairs(rows) do
			local s = G.route.steps[list[i] or 0]
			if s then
				r[2]:SetText(named(s, c.words.quest))
				D.stop(r[1], D.kindOf(s), inks, 16)
				sized(r[1], 16)
			end
		end
	end
	-- Draws it as the theme `key`, as large as fits w by h (never over 1.4 of its own size).
	-- `try`, on the Rewards page: `mine` your own zone, level and step on it; `trail` and `card` the colours of a look tried on,
	-- `trailLook`, `cardLook` and `petLook` the looks themselves (`petHeld`: it holds still), `fire` the colour of the fire (false: its own).
	function f:paint(key, w, h, try)
		local base = NR.skins[key]
		local c = D.skin(base)
		local pg, kind = c.sheet or c, D.kind(base)
		local trail = try and try.trail
		local inks, pway = trail and NR.window.routeIn(c, trail) or c, trail and NR.window.routeIn(pg, trail) or pg
		local bound, fold, beside = kind ~= "pln", on("compact"), on("nearby")
		local tip, it, tl = on("asides"), on("itemButton"), on("targetList")
		local yours = try and try.mine
		local lines = W < 340 and not yours and 2 or 1
		-- how tall it stands: the step's first line, the line under its title, the foot of the step
		local y0 = bound and 141 or 135
		local y1 = y0 + 23 * lines
		local y = y1 + (bound and 72 or 66)
		local foot_ = y + (beside and 53 or 0) + (fold and -4 or 97) + (bound and 68 or 60)
		local top = tip and 43 or 0
		local tall = top + 25 + foot_ + ((it or tl) and 66 or 0)
		k = math.max(0.4, math.min(1.4, w / W, h / tall))
		self.k, self.key = k, key
		self:SetSize(z(W), z(tall))
		sized(card, W, foot_)
		pt(card, "TOPLEFT", self, "TOPLEFT", 0, -(top + 25))
		-- its faces and inks
		local head = K.typeOf("title", c)
		local own = kind == "tex" and head ~= K.typeOf("title", nil)       -- a bound look writes its names in the book's old face
		for _, o in ipairs(words) do
			local tone, set, t = o[2], c, K.typeOf(o[5], c)
			if tone:sub(1, 2) == "pg" then tone, set = tone:sub(3), pg end
			if own and o[1] == zone then t = { FACE .. "fell-sc.ttf", 21 } elseif own and o[1] == title then t = { FACE .. "fell.ttf", 20.5 } end
			K.setFont(o[1], t[1], t[2] * k)
			K.ink(o[1], set.words[tone] or set[tone])
			shade(o[1], set.light)
		end
		local function hex(name, set) return NR.hex((set or c).words[name]) end
		-- the head
		scene.pic:SetHeight(z(100)) melt:SetHeight(z(50))
		if yours and not D.own(scene.pic, base, z(W), z(100), 0.6, 0.35) then D.view(scene.pic, C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player"), z(W), z(100), true, 0.6, 0.35)
		elseif not yours then P.lookView(scene.pic, key, z(W), z(100), 0.6, 0.35) end
		scene:tint(c.bg)
		veil:SetShown(c.light and not bound)
		D.fade(veil, "VERTICAL", c.bg, 0.72, c.bg, 0.34)
		D.fade(melt, "VERTICAL", c.bg, 0, c.bg, bound and 1 or 0)
		local inset = bound and 3 or 0
		sized(ember.rock, 21)
		pt(ember.rock, "TOPLEFT", over, "TOPLEFT", 8 + inset, -8 - inset / 2)
		if try and try.fire ~= nil then ember:dye(try.fire or nil) else ember:dye(NR.embers.tint("fire")) end
		for i, t in ipairs(icons) do mark(t, -(20 + inset) - 23 * (i - 1), 19 + inset / 2, 15) K.paint(t, c.text) end
		line(zone, 47) line(pct, 48) line(level, 67) line(step, 97) line(clock, 97)
		level:SetWidth(z(36))
		pt(ahead, "LEFT", step, "RIGHT", 10, 0)
		clock:SetShown(not full or on("liveCard"))
		for i, b in ipairs({ xp, way }) do
			b:SetSize(z(W - 54), math.max(2, z(i == 1 and 5 or 2)))
			pt(b, "LEFT", over, "TOPLEFT", 38, i == 1 and -67 or -82)
			b:set(i == 1 and 0.33 or 0.3, i == 1 and c or inks, i == 1 and c.xp or nil, i == 1 and c.xpLit or nil)
			sized(b.bead, i == 1 and 11 or 9)
		end
		K.paint(xp.bead, c.xpBead)
		for i, part in ipairs({ 0.42, 0.57, 0.66 }) do D.hollow(open[i], c, 11) mark(open[i], 38 + (W - 54) * part, 82, 11) K.paint(open[i], (inks.own or inks).warm) end
		-- the step
		line(done, 118) line(count, y0 + 12) line(place, y1 + 11) line(yards, y1 + 34) line(where, y1 + 55)
		pt(danger, "LEFT", place, "RIGHT", 8, 0) pt(foot, "LEFT", yards, "RIGHT", 9, 0)
		pt(title, "TOPLEFT", over, "TOPLEFT", 38, -y0)
		title:SetWidth(z(W - 38 - 16 - (yours and 0 or 38)))
		title:SetWordWrap(not yours)
		title:SetText("Collect " .. hex("item", pg) .. "Captain's Documents|r")
		for i, t in ipairs(acts) do mark(t, -20 - 23 * (i - 1), y1 + 34, 15) K.paint(t, pg.soft) end
		local bt = bound and 133 or 124
		box:ClearAllPoints()
		box:SetPoint("TOPLEFT", z(bound and 9 or 0), -z(bt))
		box:SetPoint("BOTTOMRIGHT", card, "TOPRIGHT", -z(bound and 9 or 0), -z(bound and y - 2 or y1 + 64))
		D.stop(doneMark, "done", c, 16)
		mark(doneMark, 18, 119, 16)
		now:set("take", pway)                                  -- (in the inks of what it lies on, as the card does)
		mark(now.gem, 18, y0 + 12, 25) sized(now.rim, 25) sized(now.lamp, 50)
		if near then
			for _, o in pairs(near) do o:SetShown(beside) end
			if beside then
				near.wash:ClearAllPoints()
				near.wash:SetPoint("TOPLEFT", z(38), -z(y + 5)) near.wash:SetPoint("BOTTOMRIGHT", over, "TOPRIGHT", -z(6), -z(y + 51))
				D.fade(near.wash, "HORIZONTAL", c.accent, 0.3, c.accent, 0)
				K.paint(near.bar, c.warm) K.paint(near.x, c.sub)
				mark(near.x, -19, y + 18.5, 11)
				near.say:SetText("Hand in " .. hex("quest") .. "Hungry!|r to " .. hex("who") .. "Mudcrush Durtfeet|r")
				line(near.t, y + 19) line(near.far, y + 19) line(near.say, y + 38)
				y = y + 53
			end
		end
		-- what comes after, and the foot
		local last = y1 - 11
		for i, r in ipairs(rows) do
			local n = COMING[i]
			r[1]:SetShown(not fold) r[2]:SetShown(not fold)
			if not fold then
				last = y + 18 + 22 * (i - 1)
				D.stop(r[1], n[1], inks, 16)
				mark(r[1], 18, last, 16)
				r[2]:SetText(hex(n[3]) .. n[4] .. "|r" .. n[5] .. (i == 4 and hex("who") .. "Loose Dirt|r" or ""))
				line(r[2], last)
				if yours then pt(r[2], "LEFT", over, "TOPLEFT", 38, -last) end
			end
		end
		far:SetShown(not fold)
		line(far, y + 18)
		local grow = try and try.trailLook
		road:lay(inks, z(18), z(98), z(last), z(y0 + 12), false, D.under(grow))
		-- what a trail tried on grows along it, and what a card look sets on its corners
		local at = { z(119), z(8), z(y0 + 12), z(12.5) }
		for i = 1, fold and 0 or #rows do at[#at + 1] = z(y + 18 + 22 * (i - 1)) at[#at + 1] = z(8) end
		if fold then at[#at + 1] = z(last) at[#at + 1] = 0 end
		grown:lay(grow, c.light, z(18), at, k)
		local lies = NR.embers.pet(over, card, try and try.petLook, k, try and try.petHeld)
		NR.embers.corners(over, card, try and try.cardLook, k, lies)
		plus:SetAlpha(lies and 0 or 1)          -- (the pet's nose is where it stands)
		y = y + (fold and -4 or 97)
		footAt(c, y, bound and 3 or 0, on("lock"))
		-- its body, and the step's ground
		local body = D.body(card, c)
		if try and try.card then NR.embers.rim(body, c, try.card) end
		if yours then mine(c, pg, inks) end
		card.plate:SetShown(bound)
		frame:shown(bound)
		if bound then
			local al = K.alloy(base)
			plate(card, card.plate, base, z(200))
			frame.size = z(15)
			frame:place(0):set(K.mat(base, "frame"), al[1], al[2], al[3], 1)
		end
		K.sheet(box, base)                                   -- a bound look: the same torn page; the rest a well or nothing
		local sheet = kind == "tex"
		K.paint(paper, c.text, 0.12)
		paper:SetShown(key == "contrast")
		lamp:SetShown(not sheet and key ~= "contrast")
		sized(lamp, kind == "met" and 200 or 266, kind == "met" and 46 or 130)
		pt(lamp, "LEFT", box, "TOPLEFT", 0, bt - y0 - 12)
		K.paint(lamp, c.accent, c.light and 0.2 or 0.26)
		-- the tabs
		tabsUp(c, bound, try and try.petLook)
		-- and what stands round it
		if full then around(c, tip, it, tl) end
		return z(tall)
	end
	return f
end

-- ---------------------------------------------------------------- themes
do
	-- Three shelves: the looks bound in drawn hide with a page of paper, the ones forged from plate, and
	-- the plain ones. Every look is a strip of the card in its own light, its name written on it; the one
	-- you point at stands whole beside them, and a click wears it.
	local GAP, HEAD, TOP, PANE = 9, 28, 99, 300
	local SHELVES = { { "Textures", "leather, brass and paper" }, { "Metals", "forged plate, rivets and sunk wells" }, { "Plain", "flat color and a fine line" } }
	local cells, heads = {}, {}
	local pageW, pageH = 892, 640
	local look                       -- the look beside the shelves: the one you pointed at last, else the one you wear
	local draw

	local function shelfOf(s) return s.mat and (s.forged and 2 or 1) or 3 end
	local shelves = { {}, {}, {} }
	local function wipe(t) for i = #t, 1, -1 do t[i] = nil end end
	local function order()
		for _, t in ipairs(shelves) do wipe(t) end
		for _, key in ipairs(NR.skinOrder) do
			local t = shelves[shelfOf(NR.skins[key])]
			t[#t + 1] = key
		end
		return shelves
	end

	-- the rings: the look you wear in the route's fire, the one beside in white, the one under the mouse faint
	local function ring(c, skin)
		local worn, shown = c.key == skin.key, c.key == look and rawget(cells, "pane")
		local ink = shown and skin.text or worn and skin.accent or skin.text
		local a = (shown or worn) and 0.95 or c.hot and 0.45 or 0
		c.outline:set(nil, ink[1], ink[2], ink[3], a)
		local l = c.key and NR.skins[c.key].accent or skin.accent
		c.glow:set(nil, l[1], l[2], l[3], (shown or worn) and (skin.light and 0.25 or 0.4) or 0)
		c.dusk:SetAlpha((shown or worn or c.hot) and 0 or 0.16)
		local cut = rawget(c, "cut")                   -- its rounded corners take the glow behind them
		if cut then for i = 1, 4 do K.paint(cut[i], (shown or worn) and D.mix(skin.ground, l, skin.light and 0.14 or 0.2) or skin.ground) end end
	end
	local function rings() local skin = NR.skin() for _, c in ipairs(cells) do if c.key and c:IsShown() then ring(c, skin) end end end

	-- The pane: the look's name, what it is made of, the card in it, and the button that wears it.
	local function pane(page)
		local skin = NR.skin()
		local on = rawget(cells, "pane")
		local s = NR.skins[look or skin.key] or NR.skins[skin.key]
		for _, o in ipairs({ page.look, page.blurb, page.still, page.wear, page.now, page.at }) do o:SetShown(on and true or false) end
		if not on then return end
		page.look:SetText(s.name) page.blurb:SetText(s.blurb or "")
		K.ink(page.look, skin.text) K.ink(page.blurb, skin.sub)
		page.still:paint(s.key, on, pageH - 101 - 80)
		local worn = s.key == skin.key
		page.wear:SetShown(not worn) page.at:SetShown(not worn) page.now:SetShown(worn)
		K.ink(page.at, skin.sub) K.ink(page.now, skin.good)
	end

	local function makeCell(page, host)
		local c = CreateFrame("Button", nil, host)
		c.key, c.hot = false, false
		c.glow = K.slice(c, 128, 48, 22, "BACKGROUND", -8, true):place(14):set(K.GLASS .. "shadow")
		c.bg = c:CreateTexture(nil, "BACKGROUND", nil, 1)
		c.bg:SetAllPoints()
		c.pic = c:CreateTexture(nil, "BACKGROUND", nil, 2)
		c.pic:SetPoint("TOPLEFT") c.pic:SetPoint("TOPRIGHT")
		c.foot = K.flat(c, "BACKGROUND", 3)              -- the picture sinks into the look's own ground, where its name stands
		c.foot:SetPoint("BOTTOMLEFT") c.foot:SetPoint("BOTTOMRIGHT")
		c.deep = K.flat(c, "BACKGROUND", 4)
		c.deep:SetPoint("BOTTOMLEFT") c.deep:SetPoint("BOTTOMRIGHT")
		c.dusk = K.flat(c, "BACKGROUND", 5)              -- a shade dimmer until you point at it
		c.dusk:SetAllPoints()
		c.dusk:SetVertexColor(0, 0, 0, 1)
		c.rim = K.slice(c, 64, 16, 7, "OVERLAY", 4, true):place(0):set(K.GLASS .. "tilerim")
		c.frame = K.slice(c, 128, 36, 9, "OVERLAY", 5):place(0)
		c.outline = K.slice(c, 64, 20, 11, "OVERLAY", 6):place(4):set(K.ART .. "dusk-btnline")
		c.name = K.text(c, "small", "OVERLAY", "CENTER")
		c.name:SetWordWrap(false)
		c.tagBg = K.slice(c, 64, 30, 9, "ARTWORK", 1, true):set(K.GLASS .. "pill")
		c.tag = K.text(c, "tiny", "OVERLAY", "CENTER")
		c.tag:SetPoint("CENTER", c, "TOPRIGHT", -20, -14)
		c:SetScript("OnClick", NR.timed(function(self)
			if not self.key then return end
			look = self.key
			NR.setSkin(self.key)
			draw(page)
		end))
		c:SetScript("OnEnter", NR.timed(function(self)
			self.hot = true
			local s = self.key and NR.skins[self.key]
			if not s then return end
			if rawget(cells, "pane") then
				if look ~= self.key then look = self.key pane(page) end
			else K.tip(self, s.name, s.blurb) end      -- what the look is made of, where there is no room to show it
			rings()
		end))
		c:SetScript("OnLeave", function(self) self.hot = false rings() K.hideTip() end)
		return c
	end
	-- Paints tile c as look s, w by h.
	local function paintCell(c, s, w, h, worn, skin)
		local kind = D.kind(s)
		local bound = kind ~= "pln"
		local col = D.skin(s)
		if bound then plate(c, c.bg, s, 80)
		else c.bg:SetTexture(K.WHITE) c.bg:SetTexCoord(0, 1, 0, 1) K.paint(c.bg, col.bg) end
		c.pic:SetHeight(h)
		P.tileView(c.pic, s.key, w, h)
		c.foot:SetHeight(math.floor(h * 0.7))
		local g = s.light and col.bg or D.mix(col.bg, { 0, 0, 0 }, 0.6)
		D.fade(c.foot, "VERTICAL", g, 0.94, g, 0)
		c.deep:SetHeight(math.floor(h * 0.42))
		D.fade(c.deep, "VERTICAL", g, 0.7, g, 0)
		local l = col.rimInk or col.accent
		c.rim:shown(not bound):set(nil, l[1], l[2], l[3], 0.9)
		c.frame:shown(bound)
		if bound then
			local al = K.alloy(s)
			c.frame:set(K.mat(s, "frame"), al[1], al[2], al[3], 1)
			if rawget(c, "cut") then for i = 1, 4 do c.cut[i]:Hide() end end
		else K.cut(c, "cut", skin, 7, "all", skin.ground) end
		local head = K.typeOf("title", col)
		local own = kind == "tex" and head ~= K.typeOf("title", nil)
		c.name:ClearAllPoints()
		c.name:SetPoint("BOTTOM", 0, bound and 6 or 4)
		c.name:SetText(s.name)
		for _, size in ipairs({ 14.5, 13, 12, 11 }) do
			K.setFont(c.name, own and FACE .. "fell-sc.ttf" or head[1], size)
			if (c.name:GetStringWidth() or 0) <= w - (bound and 12 or 6) then break end
		end
		K.ink(c.name, s.light and col.text or s.key == "foreverdusk" and D.mix(col.title, col.text, 0.5) or s.title or s.accent)
		c.name:SetShadowColor(0, 0, 0, s.light and 0 or 0.9)
		c.tag:SetText(worn and "on" or "")
		c.tagBg:shown(worn)
		if worn then
			local b = skin.ground
			c.tagBg:margin(w - 35, 5, 5, h - 23):set(nil, b[1], b[2], b[3], 0.88)
			K.ink(c.tag, skin.title)
			c.tag:SetShadowColor(0, 0, 0, 0)
		end
		ring(c, skin)
	end
	-- A tile out of view, or the page closed: it waits holding no look and no picture.
	local function empty(c)
		if not c.key then return end
		c.bg:SetTexture(nil) c.pic:SetTexture(nil)
		c.key, c.hot = false, false
	end
	local function rest() for _, c in ipairs(cells) do empty(c) end end

	-- Is the example card beside the shelves? Only where the book has the room.
	function P.sample() return pageW >= 781 and pageH >= 460 end
	function draw(page)
		local skin = NR.skin()
		local worn = skin.key
		local set = order()
		-- the pane beside, where the book has the room; the shelves take the rest
		local paneW = pageW >= 1100 and 400 or PANE
		local beside = P.sample()
		rawset(cells, "pane", beside and paneW or nil)
		local span = beside and pageW - Book.PAD - paneW - 34 - 28 or pageW - Book.PAD - Book.INK_R
		local most_ = math.max(3, math.min(7, math.floor((span + GAP) / (94 + GAP))))
		local host = page.host
		local view = pageH - TOP - 8
		local across, cw, ch, rows
		-- as few across (from five) as still shows every look at once, so a big book gets big pictures
		for n = math.min(5, most_), most_ do
			across, rows = n, 0
			cw = math.floor((span - (n - 1) * GAP) / n)
			ch = math.floor(cw * 62 / 94)
			for _, keys in ipairs(set) do rows = rows + math.ceil(#keys / n) end
			if 20 + 3 * HEAD + rows * (ch + GAP) <= view then break end
		end
		-- a little lower when that is what keeps every look in view
		local room = math.floor((view - 20 - 3 * HEAD) / math.max(1, rows)) - GAP
		if room < ch and room >= 44 then ch = room end
		local off = rawget(page, "scroll") or 0
		page.note:SetText(pageW < 460 and "Click a theme to try it on."
			or ("%d textured, %d metal and %d plain themes. %s"):format(#set[1], #set[2], #set[3], beside and ("You are using %s%s|r."):format(NR.hex(skin.accent), NR.skins[worn].name) or "Click one to use it."))
		if beside then page.note:SetWidth(span) end
		local n, y, stops = 0, 4 - off, page.stops
		wipe(stops)
		stops[1] = 0
		local nowAt, nowHead
		for k, keys in ipairs(set) do
			local h = heads[k]
			local headAt = #keys > 0 and y + off - 4 or 0
			if headAt > 0 then stops[#stops + 1] = headAt end
			h.name:ClearAllPoints()
			h.name:SetPoint("LEFT", host, "TOPLEFT", Book.PAD, -(y + 12))
			K.ink(h.name, skin.head) K.ink(h.sub, skin.sub)
			local headIn = #keys > 0 and y >= -0.5 and y + HEAD + ch <= view + 0.5        -- a heading only with its first row under it
			h.name:SetShown(headIn) h.sub:SetShown(headIn)
			if #keys > 0 then y = y + HEAD end
			for i, key in ipairs(keys) do
				local r = math.floor((i - 1) / across)
				local cy = y + r * (ch + GAP)
				if r > 0 and (i - 1) % across == 0 then stops[#stops + 1] = cy + off - 4 end
				if key == worn then nowAt, nowHead = cy + off, headAt end
				if cy >= 3.5 and cy + ch <= view - 3.5 then           -- cut at the fold, no tile: the pool lends one to a look in view
					n = n + 1
					local c = cells[n]
					if not c then c = makeCell(page, host) cells[n] = c end
					c.key = key
					c:SetSize(cw, ch)
					c:ClearAllPoints()
					c:SetPoint("TOPLEFT", host, "TOPLEFT", Book.PAD + ((i - 1) % across) * (cw + GAP), -cy)
					paintCell(c, NR.skins[key], cw, ch, key == worn, skin)
					c:Show()
				end
			end
			y = y + math.ceil(#keys / across) * (ch + GAP)
		end
		for i = n + 1, #cells do cells[i]:Hide() empty(cells[i]) end
		-- how far the wheel may roll, to the first whole row past the end; the view only ever starts at a stop
		local most = math.max(0, math.ceil(y + off - GAP + 4 - view))
		if most > 0 then
			local last
			for _, v in ipairs(stops) do if v >= most then last = v break end end
			if not last then last = most stops[#stops + 1] = most end
			most = math.floor(last)
		end
		page.scrollMax = most
		local at = 0
		for _, v in ipairs(stops) do if v <= math.min(off, most) + 0.5 then at = math.floor(v) end end
		if off ~= at then page.scroll = at return draw(page) end
		-- opening the page brings the look you wear into view, from its shelf's heading when both fit
		if rawget(page, "seekNow") then
			rawset(page, "seekNow", nil)
			if nowAt and nowAt + ch > view - 4 and most > 0 then
				page.scroll = math.min(most, math.max(0, math.floor((nowAt + ch - nowHead <= view - 4) and nowHead or nowAt - 4)))
				return draw(page)
			end
		end
		local thumb = page.thumb
		thumb:SetShown(most > 0)
		if most > 0 then
			local size = math.max(24, view * view / (view + most))
			thumb:ClearAllPoints()
			thumb:SetPoint("TOPRIGHT", host, "TOPLEFT", Book.PAD + span + 14, -((view - size) * off / most))
			thumb:SetHeight(size)
			K.paintRail(nil, thumb, skin)
		end
		pane(page)
	end

	local function build(page)
		local host = CreateFrame("Frame", nil, page)
		page.host, page.stops = host, { 0 }
		host:SetPoint("TOPLEFT", 0, -TOP)
		host:SetPoint("BOTTOMRIGHT", 0, 8)
		if host.SetClipsChildren then host:SetClipsChildren(true) end
		host:EnableMouseWheel(true)
		host:SetScript("OnMouseWheel", NR.timed(function(_, delta)
			local most = rawget(page, "scrollMax") or 0
			if most <= 0 then return end
			-- a whole row at a time: the next stop down, or the one before
			local off, to = rawget(page, "scroll") or 0, nil
			if delta < 0 then
				for _, at in ipairs(page.stops) do if at > off + 0.5 then to = at break end end
				to = to or most
			else
				to = 0
				for _, at in ipairs(page.stops) do if at < off - 0.5 then to = at end end
			end
			page.scroll = math.max(0, math.min(most, math.floor(to)))
			draw(page)
		end))
		page.thumb = K.flat(host, "OVERLAY")
		K.thin(page.thumb, "w", 3)
		page.thumb:Hide()
		host:SetScript("OnHide", rest)
		for k, shelf in ipairs(SHELVES) do
			local h = { name = K.text(host, "head"), sub = K.text(host, "small") }
			h.name:SetText(shelf[1])
			h.sub:SetPoint("LEFT", h.name, "RIGHT", 9, -1)
			h.sub:SetText(shelf[2])
			heads[k] = h
		end
		-- the pane
		page.look = K.text(page, "page")
		page.blurb = K.text(page, "small")
		page.blurb:SetWordWrap(false)
		page.still = P.still(page, PANE)
		page.wear = K.primary(page, 150, function() if look then NR.setSkin(look) draw(page) end end)
		page.wear:set("Use this theme")
		page.now, page.at = K.text(page, "body"), K.text(page, "body", "OVERLAY", "RIGHT")
		page.now:SetText("You are using this one") page.at:SetText("Changes at once")
	end
	local function layout(page, w, h)
		pageW, pageH = w, h or pageH
		local x = -(34 + (w >= 1100 and 400 or PANE))
		for _, o in ipairs({ page.look, page.blurb, page.still, page.wear, page.now }) do o:ClearAllPoints() end
		page.look:SetPoint("TOPLEFT", page, "TOPRIGHT", x, Book.TITLE_Y)
		page.blurb:SetPoint("TOPLEFT", page, "TOPRIGHT", x, Book.NOTE_Y)
		page.wear:SetPoint("BOTTOMLEFT", page, "BOTTOMRIGHT", x, 30)
		page.now:SetPoint("LEFT", page, "BOTTOMRIGHT", x, 30 + K.PRIMARY_H / 2)
		page.at:SetPoint("RIGHT", page, "BOTTOMRIGHT", -34, 30 + K.PRIMARY_H / 2)
		page.still:SetPoint("TOPLEFT", page, "TOPRIGHT", x, -101)
	end

	Book.add("looks", { label = "Themes", glyph = "dot", title = "Themes", name = "NakisRoadLooks", build = build, draw = function(page)
		if not look or not NR.skins[look] then look = NR.skin().key end
		draw(page)
	end, still = true, opened = function(p) rawset(p, "seekNow", true) look = NR.skin().key end, layout = layout, cells = cells, heads = heads, shelfOf = shelfOf })
end

-- ---------------------------------------------------------------- /ember show arrow, /ember hide arrow
-- One command for "where did my arrow go": the switch, the card, a place on the screen,
-- and at 60 somewhere to point. When there is nowhere, it says why and what to click.
local function whyNot()
	local w = NakisRoadWindow
	if not (w and w:IsShown()) then return "there's no guide for this zone, so there's nothing to point at yet." end
	if not NR.atSixty then return "nothing to point at right now. This step on your card has no spot on the map." end
	local c = NR.sixty.card()
	if c.day then return "at level 60 the arrow only goes where you ask. Click a line on your card, then type /ember show arrow again." end
	if c.empty or not c.goal then return "at level 60 the arrow needs a goal. Type /ember, open Level 60 and tick something you want." end
	if not c.canLead then
		if c.earn or c.drop then return ('"%s" has no single spot to walk to. Click the button under it on your card to pick one.'):format(c.title) end
		return ('"%s" on your card has no place to walk to. Type /ember, open Level 60 and pick another goal.'):format(c.title)
	end
	return "the arrow can't find the way right now. Try again in a moment."
end
function NR.askArrow(show)
	local c = NakisRoadChar
	if not c then return end
	if not show then
		NR.setOpt("arrow", false)
		NR.say("arrow hidden. /ember show arrow brings it back.")
		return
	end
	local A = NR.arrow
	if P.stowed() then P.hideAll(false) end
	c.hidden = false
	-- dragged off the screen, or left there by a bigger screen: back beside the card
	local at, us = c.arrow, UIParent
	if at and us and us:GetWidth() > 0 and (at[1] < 20 or at[2] < 20 or at[1] > us:GetWidth() - 20 or at[2] > us:GetHeight() - 20) then c.arrow = nil end
	NR.setOpt("arrow", true)      -- (draws the card and aims again)
	A.place()
	A.aim()
	if NR.atSixty and not A.goal() then
		local card = NR.sixty.card()
		if not card.day and card.goal and card.canLead and not card.leading then NR.sixty.lead(card.goal) A.aim() end
	end
	local f = NakisRoadArrow
	if f and f:IsShown() then
		NR.say("your arrow is on. Right-click it to put it back beside the card.")
	elseif A.goal() and A.blind then
		NR.say("the arrow can't tell where you are in here. It comes back once you're outside.")
	else
		NR.say(whyNot())
	end
end

NR.pages.loaded = true
