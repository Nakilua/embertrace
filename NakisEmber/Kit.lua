-- Embertrace: the kit every window is built from. Type, the addon's own glyphs, and a
-- handful of controls (icon button, text button, pill, switch, segmented choice, bar).
-- All of it is drawn from flat colour and Art\dusk-icons.tga, which tools/make_dusk.py draws
-- from plain lines: no game art, so a theme can tint every mark. Its softer shapes are DuskKit.lua's.
-- Nothing here runs while you play: a control is built once and restyled only when the
-- skin changes.

local _, NR = ...
if NR.twin then return end
local K = {}
NR.kit = K

K.WHITE = "Interface\\Buttons\\WHITE8x8"
K.ART = "Interface\\AddOns\\NakisEmber\\Art\\"
K.GLYPHS = K.ART .. "dusk-icons"
K.GLYPHS_SMALL = K.ART .. "dusk-icons-s"   -- the same marks drawn bolder at half the size, for small ones
K.MARKS = K.ART .. "marks"             -- the map marks: full colour, 8 across, 2 down (tools/make_marks.py)
K.MARKS_SMALL = K.ART .. "marks-s"       -- the same, drawn bolder at half the size, for the minimap
K.MARK_COORD = {}
for i, name in ipairs({ "accept", "turnin", "repeats", "kill", "loot", "use", "reach", "escort", "talk", "low" }) do
	local col, row = (i - 1) % 8, math.floor((i - 1) / 8)
	K.MARK_COORD[name] = { col / 8 + 0.002, (col + 1) / 8 - 0.002, row / 2 + 0.004, (row + 1) / 2 - 0.004 }
end
K.CORNER = K.ART .. "corner"
K.GRAIN = K.ART .. "grain"
K.SMALL = 16                           -- a mark this size or under comes off the small sheet

-- The glyph sheet: 8 cells across, 8 down. The order is CELLS in tools/make_dusk.py.
local CELLS = {
	"pickup", "handin", "job", "note", "travel", "ring", "done", "skipped",
	"close", "gear", "fold", "book", "next", "back", "grip", "guides",
	"warn", "check", "wing", "hearth", "flask", "dot", "glow", "elite",
	"road", "clock", "bag", "caret", "pin", "unfold", "cap", "gem",
	"lock", "anvil", "door", "coin", "plus", "minus", "peak", "scroll",
	"swords", "hand", "talk", "flag", "ember", "people",
	"steps", "journey", "arch", "page", "shield", "hammer", "sprout", "star",
	"watch", "flame", "palette", "sliders", "search", "boat", "open", "walk", "bulb", "link",
}
local NO_GLYPH = { 0, 0, 0, 0 }      -- a name the sheet lacks draws nothing
local COORD = {}
for i, name in ipairs(CELLS) do
	local col, row = (i - 1) % 8, math.floor((i - 1) / 8)
	-- a hair inside the cell, so a neighbour never bleeds in when the game scales it
	COORD[name] = { col / 8 + 0.001, (col + 1) / 8 - 0.001, row / 8 + 0.001, (row + 1) / 8 - 0.001 }
end
K.COORD = COORD

-- The glyph a step of each kind wears on the road.
K.KIND = { accept = "pickup", turnin = "handin", ["do"] = "job", note = "note" }

-- ---------------------------------------------------------------- paint
function K.flat(parent, layer, sub)
	local t = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sub)
	t:SetTexture(K.WHITE)
	return t
end

-- One real screen pixel, measured in this region's own units. The game lays the UI out
-- on a 768-unit-tall sheet and stretches it to the screen, so "1" is rarely one pixel:
-- at most UI scales a 1-unit line lands on a pixel and a bit, and comes out soft or
-- uneven. Lines sized in whole pixels stay sharp at any scale.
function K.px(region)
	if not GetPhysicalScreenSize then return 1 end
	local _, h = GetPhysicalScreenSize()
	local s = region and region.GetEffectiveScale and region:GetEffectiveScale()
	if type(h) ~= "number" or h <= 0 or type(s) ~= "number" or s <= 0 then return 1 end
	return 768 / h / s
end

-- A hairline: `n` units thick, rounded to whole screen pixels (never less than one).
-- axis "h" sets its height, "w" its width. Call it again to change the thickness; every
-- hairline is re-measured when the UI scale or the screen size changes.
local hairs = {}
local function measure(t)
	local px = K.px(t)
	local size = math.max(1, math.floor(rawget(t, "hairN") / px + 0.5)) * px
	if rawget(t, "hairAxis") == "h" then t:SetHeight(size) else t:SetWidth(size) end
end
function K.thin(t, axis, n)
	if not rawget(t, "hairAxis") then hairs[#hairs + 1] = t end
	rawset(t, "hairAxis", axis)
	rawset(t, "hairN", n or 1)
	measure(t)
end
local remeasured = {}         -- whoever sizes its own pieces in whole pixels hears when to do it again
function K.onRemeasure(fn) remeasured[#remeasured + 1] = fn end
function K.remeasure()
	for i = 1, #hairs do measure(hairs[i]) end
	for i = 1, #remeasured do remeasured[i]() end
end
NR.on("UI_SCALE_CHANGED", K.remeasure)
NR.on("DISPLAY_SIZE_CHANGED", K.remeasure)
NR.on("PLAYER_ENTERING_WORLD", K.remeasure)   -- the scale is only final once the world is up

function K.paint(t, c, a)
	t:SetVertexColor(c[1], c[2], c[3], a or c[4] or 1)
end

-- Words on a coloured fill: the wanted ink if it can be read there (4.5 to 1, WCAG's bar for
-- small words), else whichever of a near-black and a near-white reads better. Looks whose
-- fills are mid-tones (frost, jade, daylight, sakura...) would otherwise set cream on tan.
local function lin(v) return v <= 0.03928 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4 end
local function lum(c) return 0.2126 * lin(c[1]) + 0.7152 * lin(c[2]) + 0.0722 * lin(c[3]) end
function K.contrast(a, b)
	local la, lb = lum(a), lum(b)
	if la < lb then la, lb = lb, la end
	return (la + 0.05) / (lb + 0.05)
end
local DARK, LIGHT = { 0.07, 0.05, 0.03 }, { 1, 0.98, 0.94 }
function K.legible(want, fill, min)
	min = min or 4.5
	if K.contrast(want, fill) >= min then return want end
	return K.contrast(DARK, fill) >= K.contrast(LIGHT, fill) and DARK or LIGHT
end

-- How dark a shadow words cast on a theme: none on a light one, and none on a bound one.
--
function K.shade(skin)
	skin = skin or NR.skin()
	return (skin.light or skin.kind == "tex") and 0 or 0.7
end

-- Words cast a shadow only when they are light: a black shadow under dark ink (a label on a
-- journal's paper bar) doubles every letter and reads as a smear.
function K.shadeFor(fs, c)
	fs:SetShadowColor(0, 0, 0, lum(c) > 0.3 and K.shade() or 0)
end

-- A colour kept in its own hue but moved lighter or darker until it reads on its ground
-- (a green chip on tan paper goes deeper green, not black).
function K.deepen(want, ground, min)
	min = min or 4
	local c = { want[1], want[2], want[3] }
	local darker = lum(ground) > 0.3
	for _ = 1, 10 do
		if K.contrast(c, ground) >= min then break end
		for i = 1, 3 do c[i] = darker and c[i] * 0.86 or (c[i] + (1 - c[i]) * 0.18) end
	end
	return c
end

function K.ink(fs, c, a)
	fs:SetTextColor(c[1], c[2], c[3], a or 1)
end

-- How tall one line of these words is. A mark that belongs to a line of words is centred
-- on the line's first row by this, so it sits true whatever face and size the game sets
-- (a fixed "6 down" is right for one font only).
function K.lineH(fs)
	local h = fs.GetLineHeight and fs:GetLineHeight()
	if type(h) == "number" and h > 0 then return h end
	local _, size = fs:GetFont()
	return (type(size) == "number" and size > 0) and size or 11
end

-- the marks a step wears are the route's own diamonds, wherever they are listed
local ROUTE = { pickup = "pick2", handin = "hand2", job = "take2" }
function K.setGlyph(t, name)
	local c = COORD[name] or NO_GLYPH
	if t.glyph == name then return end
	t.glyph = name
	if ROUTE[name] then NR.dusk.shape(t, ROUTE[name]) return end
	t:SetTexture(rawget(t, "small") and K.GLYPHS_SMALL or K.GLYPHS)
	t:SetTexCoord(c[1], c[2], c[3], c[4])
end

function K.glyph(parent, name, size, layer, sub)
	local t = parent:CreateTexture(nil, layer or "ARTWORK", nil, sub)
	t:SetSize(size, size)
	rawset(t, "small", size <= K.SMALL)
	K.setGlyph(t, name)
	return t
end

-- Every list's thin scroll track and its thumb, the same on every page.
function K.paintRail(rail, thumb, skin)
	if rail then K.paint(rail, skin.line, 0.05) end
	K.paint(thumb, skin.warm, 0.4)
end

-- ---------------------------------------------------------------- type
-- One scale for every window. Words and figures are both set in the game's own text face
-- (so every language the client ships still reads, and a count looks like it belongs to
-- the words beside it). The narrow face the figures used to have read soft
-- and foreign next to the words.
local WORDS = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local FIGURES = WORDS
K.TYPE = {
	title = { WORDS, 15 }, head = { WORDS, 13 }, body = { WORDS, 12 }, small = { WORDS, 11 },
	tiny = { WORDS, 10 }, big = { WORDS, 20 },
	num = { FIGURES, 12 }, numSmall = { FIGURES, 11 }, numBig = { FIGURES, 16 }, level = { FIGURES, 16 }, levelSet = { FIGURES, 13 },
	-- the look's own steps between those: Dusk.lua D.TYPE sets them in its own faces wherever the language allows
	page = { WORDS, 23 }, pane = { WORDS, 18 }, clock = { FIGURES, 28 }, line = { WORDS, 11 }, tab = { WORDS, 11 }, door = { WORDS, 10 },
	rail = { WORDS, 12 }, yards = { FIGURES, 14 }, bold = { WORDS, 11 }, press = { WORDS, 12 },
	world = { WORDS, 12 }, worldBig = { FIGURES, 14 },      -- words that lie on the game itself, under the arrow
}
K.TYPE.note = K.TYPE.tiny              -- an aside; a skin with its own faces may set it apart
local TEMPLATE = { title = "GameFontNormalLarge", head = "GameFontNormal", body = "GameFontHighlight", big = "GameFontNormalLarge" }
-- A skin may bring its own faces for some roles (skin.type = { title = { file, size } }).
-- They are used only where the game's language is written in letters those faces have.
local LATIN = { enUS = true, enGB = true, deDE = true, frFR = true, esES = true, esMX = true, itIT = true, ptBR = true }
K.FONTS = "Interface\\AddOns\\NakisEmber\\Fonts\\"
local function typeOf(role, skin)
	local own = skin and skin.type and skin.type[role]
	if own and LATIN[GetLocale and GetLocale() or "enUS"] then return own end
	return K.TYPE[role] or K.TYPE.small
end
K.typeOf = typeOf
-- The size words are set at: the role's own size times "Text size" in Settings.
-- Kept to whole and half points so
-- a face's hinting stays crisp.
K.TEXT_MIN, K.TEXT_MAX = 0.7, 1.3
K.WORLD_LEAST = 15     -- screen pixels
K.TEXT_LEAST = 11      -- small asides stop shrinking here: still easy to read
function K.sizeOf(size)
	local s = NR.opt and tonumber(NR.opt("textScale")) or 1
	s = math.max(K.TEXT_MIN, math.min(K.TEXT_MAX, s))
	return math.max(math.floor(size * s * 2 + 0.5) / 2, math.min(size, K.TEXT_LEAST))
end

-- Sets a face at a size that is a whole number of screen pixels tall. The game lays text
-- out in its own units; at most UI scales "12" is fifteen and a half pixels, and the
-- letters come out between pixel rows, soft. A whole pixel height keeps their stems and
-- bars on the grid. The shadow is one screen pixel too, not one unit (a pixel and a bit,
-- which smears into a grey fringe). Asked sizes are kept, and set again when the scale changes.
local snapped = {}
local function snap(fs)
	local px = K.px(fs)
	local size = rawget(fs, "askSize")
	-- the card lays itself out by its words; every other window has rows of a set height, so there
	-- words follow the setting down and never up (the book grows as a whole instead)
	local lean = rawget(fs, "onWorld")
	if lean then
		-- words lying on the world (under the arrow): they follow "Text size" both ways but never shrink
		-- with the thing they hang from, and never go under WORLD_LEAST pixels
		local least = (rawget(fs, "least") or K.WORLD_LEAST) * px
		-- tight: a step smaller, so a long line still fits (the least alone was a hair on a sharp screen)
		size = math.max(K.sizeOf(size) / math.min(1, lean()) * (rawget(fs, "tight") == 2 and 0 or rawget(fs, "tight") and 0.8 or 1), least)
	elseif not rawget(fs, "scaled") then size = math.min(size, K.sizeOf(size)) end
	fs:SetFont(rawget(fs, "askFace"), math.max(1, math.floor(size / px + 0.5)) * px, "")
	local d = rawget(fs, "askShadow") or 1
	fs:SetShadowOffset(d * px, -d * px)
end
K.snap = snap
function K.setFont(fs, file, size, shadow)
	if not rawget(fs, "askFace") then snapped[#snapped + 1] = fs end
	rawset(fs, "askFace", file)
	rawset(fs, "askSize", size)
	if shadow then rawset(fs, "askShadow", shadow) end
	snap(fs)
end
function K.resnap() for i = 1, #snapped do snap(snapped[i]) end end
NR.on("UI_SCALE_CHANGED", K.resnap)
NR.on("DISPLAY_SIZE_CHANGED", K.resnap)
NR.on("PLAYER_ENTERING_WORLD", K.resnap)

-- The screen or the UI scale moved while you play: what was laid out for the old one is laid out again, once, a
-- breath later. A UI addon (DaylightUI, ElvUI) puts its own scale on from code, after a fight too, and the game sends
-- no event for that, so a frame of ours that fills the screen tells it as well.
local refits, seen, due, sized = {}, nil, false, false
function K.onRefit(fn) refits[#refits + 1] = fn end
local function sight()
	local w, h = UIParent:GetWidth(), UIParent:GetHeight()
	if type(w) ~= "number" or type(h) ~= "number" then return nil end
	return ("%.6f %.1f %.1f"):format(K.px(UIParent), w, h)
end
local function refit()
	due = false
	local now = sight()
	if not now or now == seen and not sized then return end
	seen, sized = now, false
	K.resnap() K.remeasure()
	for i = 1, #refits do refits[i]() end
end
function K.refit(words)          -- words: they were sized for a scale that may be gone again by then
	if not seen then return end                          -- (before the world is up nothing is final)
	sized = sized or words or false
	if due then return end
	if not (C_Timer and C_Timer.After) then return refit() end
	due = true
	C_Timer.After(0, NR.timed(refit))
end
NR.on("UI_SCALE_CHANGED", function() K.refit(true) end)
NR.on("DISPLAY_SIZE_CHANGED", function() K.refit(true) end)
NR.on("PLAYER_ENTERING_WORLD", function() if seen then K.refit() else seen = sight() end end)
local screen = CreateFrame("Frame", nil, UIParent)
screen:SetAllPoints(UIParent)
screen:SetScript("OnSizeChanged", function() K.refit() end)

local texts = {}
function K.text(parent, role, layer, justify)
	-- made from a stock font first: if this client refuses our face, the stock one stays
	local fs = parent:CreateFontString(nil, layer or "OVERLAY", TEMPLATE[role] or "GameFontHighlightSmall")
	local t = typeOf(role, NR.skin())
	-- on the card and what hangs from it words take the whole text size in Settings (snap)
	local p, scaled = parent, false
	while p do
		if rawget(p, "textScaled") then scaled = true break end
		p = p.GetParent and p:GetParent() or nil
	end
	rawset(fs, "scaled", scaled)
	K.setFont(fs, t[1], scaled and K.sizeOf(t[2]) or t[2])
	rawset(fs, "role", role)
	fs:SetShadowColor(0, 0, 0, K.shade())
	fs:SetJustifyH(justify or "LEFT")
	texts[#texts + 1] = fs
	return fs
end

-- The ember: Embertrace's face, alive since Dec 26:
-- the same coal, baked by tools/make_ember_alive.py to 128 small pictures of one four-second
-- breath, which the game itself leafs through, round and round, so it costs no script time. With "Let things
-- move" off, or in Quiet, it rests on its first picture. It wears its own colours on every look.
-- `touch`: it lies still and only comes to life while the mouse is on it (the small card).
local embers, alive = {}, {}
K.EMBER = "Interface\\AddOns\\NakisEmber\\Art\\ember"
K.BREATH = 4
K.VIEW = 1.6            -- a picture's side to the coal's own: room round it for its light and its sparks
-- What each ember does now: run when one is made, shown, hidden or pointed at, and when a switch changes.
function K.breathe()
	local on = NR.opt and NR.opt("motion") and not NR.opt("quiet")
	for i = 1, #alive do alive[i](on) end
	for i = 1, #embers do
		local t = embers[i]
		local g, touch = rawget(t, "breath"), rawget(t, "touch")
		if g then
			if on and t:IsVisible() and (not touch or rawget(touch, "over")) then
				if not (g.IsPlaying and g:IsPlaying()) then g:Play() rawget(t, "wake")() end
			elseif not on or not touch then g:Stop() end          -- (one you let go of ends its breath first, below)
		end
	end
end
-- K.alive(frame, fn): anything else that may move by itself. fn(true) when it may: `frame` is on the screen and things are
-- allowed to move; fn(false) when it must hold still. Returns what asks again (after you made or changed what moves).
function K.alive(frame, fn)
	local function ask(on)
		if on == nil then on = NR.opt("motion") and not NR.opt("quiet") end
		fn(on and frame:IsVisible() and true or false)
	end
	alive[#alive + 1] = ask
	frame:HookScript("OnShow", function() ask() end)
	frame:HookScript("OnHide", function() fn(false) end)
	return ask
end
local function leafed(g)
	g:SetLooping("REPEAT")
	local leaf = g:CreateAnimation("FlipBook")
	leaf:SetFlipBookRows(8) leaf:SetFlipBookColumns(16) leaf:SetFlipBookFrames(128) leaf:SetDuration(K.BREATH)
end
-- The colour of the fire (a worn fire from the Rewards page; nil: its own). The coal stays coal: ember-alive-rock is
-- the coal with no fire, -fire the fire alone in greys, which takes the colour, deeper at its edges (K.deep), and
-- -heart what is hottest in it, laid over it as light and paler (K.heart).
local fire
function K.heart(c)
	local h = c.heart
	if h then return h[1], h[2], h[3] end          -- (one of its own)
	return c[1] * 0.4 + 0.42, c[2] * 0.4 + 0.42, c[3] * 0.4 + 0.42
end
function K.deep(c)
	local m = math.max(c[1], c[2], c[3])
	return m * (c[1] / m) ^ 1.5, m * (c[2] / m) ^ 1.5, m * (c[3] / m) ^ 1.5
end
function K.dye(t, c)
	local d = rawget(t, "dyed")
	if not (d or c) then return end
	if not d then
		d = { leaves = {} }
		local layer, sub = t:GetDrawLayer()
		for i = 1, 4 do          -- the still first picture, twice, and the whole sheet, twice
			local p = t:GetParent():CreateTexture(nil, layer, nil, (sub or 1) + 2 - i % 2)
			p:SetAllPoints(t)
			p:SetTexture(K.EMBER .. (i % 2 == 0 and "-alive-heart" or "-alive-fire"))
			if i % 2 == 0 then p:SetBlendMode("ADD") end
			if i < 3 then p:SetTexCoord(0, 1 / 16, 0, 1 / 8) else d.leaves[i] = K.anim(p, leafed) end
			p:SetShown(t:IsShown())
			d[i] = p
		end
		rawset(t, "dyed", d)
	end
	local g = rawget(t, "breath")
	if g then g:Stop() end          -- (it draws breath again in its new colour: K.breathe)
	d.on = c and true or false
	for i = 1, c and 4 or 0 do
		if i % 2 == 1 then d[i]:SetVertexColor(K.deep(c)) else d[i]:SetVertexColor(K.heart(c)) end
	end
	t:SetTexture(K.EMBER .. (c and "-alive-rock" or "-alive"))
	t:SetTexCoord(0, c and 1 or 1 / 16, 0, c and 1 or 1 / 8)
	rawget(t, "show")(false)
end
-- The small still ember, for a mark or a sum: K.stamp(t, large) paints it on `t`, and it follows the fire when the worn
-- one brings its picture (c.mark, and c.mark .. "-l"); the words' own small ember does too.
local stamps = {}
function K.stampOf(large)
	if fire and fire.mark then return fire.mark .. (large and "-l" or "") end
	return K.EMBER .. (large and "-l-bright" or "-bright")
end
function K.stamp(t, large)
	stamps[t] = large and 1 or 0
	t:SetTexture(K.stampOf(large))
end
function K.fire(c)
	if fire == c then return end
	local had = fire and fire.mark
	fire = c
	if had ~= (c and c.mark) then
		for t, large in pairs(stamps) do t:SetTexture(K.stampOf(large == 1)) end
		NR.EMBER_ICON = "|T" .. K.stampOf() .. ":0|t"
		if NR.tips then NR.tips.MARK = NR.EMBER_ICON .. " " end
	end
	for i = 1, #embers do if not rawget(embers[i], "mine") then K.dye(embers[i], c) end end
	K.breathe()
end
function K.ember(parent, size, layer, touch)
	local t = parent:CreateTexture(nil, layer or "ARTWORK", nil, 1)
	t:SetSize(size * K.VIEW, size * K.VIEW)
	t:SetTexture(K.EMBER .. "-alive")
	t:SetTexCoord(0, 1 / 16, 0, 1 / 8)
	-- two of them, one on the other: this one lies still on the first picture, and `live` keeps the whole sheet
	-- for the game to leaf through. A frame after it starts they change places, so the sheet itself never shows.
	local live = parent:CreateTexture(nil, layer or "ARTWORK", nil, 1)
	live:SetAllPoints(t)
	live:SetTexture(K.EMBER .. "-alive")
	local function more(what)
		local d = rawget(t, "dyed")
		if d and d.on then for _, a in pairs(d.leaves) do a[what](a) end end
	end
	-- (in a fire of its own colour the coal, `t`, always shows, and its fire lies over it: K.dye)
	local function show(on)
		local d = rawget(t, "dyed")
		local own = d and d.on
		live:SetAlpha(on and not own and 1 or 0) t:SetAlpha(on and not own and 0 or 1)
		for i = 1, d and 4 or 0 do d[i]:SetAlpha(own and (i > 2) == on and 1 or 0) end
	end
	rawset(t, "show", show)
	show(false)
	local g = K.anim(live, function(g)
		leafed(g)
		g:SetScript("OnStop", function() more("Stop") show(false) end)
		g:SetScript("OnLoop", function()
			local hand = rawget(t, "touch")
			if hand and not rawget(hand, "over") then g:Stop() end
		end)
	end)
	rawset(t, "breath", g)
	rawset(t, "live", live)
	rawset(t, "wake", function()
		more("Play")
		C_Timer.After(0, function() if g.IsPlaying and g:IsPlaying() then show(true) end end)
	end)
	if touch and g then
		-- it feels the mouse and lets every click through to the card
		local hand = CreateFrame("Frame", nil, parent)
		hand:SetPoint("CENTER", t)
		hand:SetSize(size * 1.15, size * 1.15)
		if hand.SetMouseClickEnabled then
			hand:EnableMouse(true)
			hand:SetMouseClickEnabled(false)
		end
		hand:SetScript("OnEnter", function() rawset(hand, "over", true) K.breathe() end)
		hand:SetScript("OnLeave", function() rawset(hand, "over", nil) end)
		hand:SetScript("OnHide", function() rawset(hand, "over", nil) g:Stop() end)
		rawset(t, "touch", hand)
	elseif g and parent.HookScript then
		parent:HookScript("OnShow", K.breathe)
		parent:HookScript("OnHide", function() g:Stop() end)
	end
	embers[#embers + 1] = t
	K.dye(t, fire)
	K.breathe()
	return t
end

-- Show or hide an ember; nothing of it runs while it is hidden.
function K.emberShown(t, on)
	on = on and true or false
	t:SetShown(on)
	rawget(t, "live"):SetShown(on)
	for _, d in ipairs(rawget(t, "dyed") or {}) do d:SetShown(on) end
	K.breathe()
end

-- ---------------------------------------------------------------- tooltips
-- A name with something said about it under it is a title; a lone sentence is not.
function K.tip(owner, text, extra, anchor, over)
	NR.tips.box(owner, function(b)
		if not extra or extra == "" then return b.plain(text) end
		local named = not text:find("[.?!]$")
		if named then b.title(text) else b.plain(text) end
		-- what it is, then (after an empty line) what is beside the point; what a click does is dimmest
		local main, rest = extra:match("^(.-)\n\n(.+)$")
		main = main or extra
		b.line(main, (main:find("^Click") or main:find("^Right%-click") or main:find("^Tap")) and "hint" or named and "text" or "quiet")
		if rest then b.line(" ") b.line(rest, "quiet") end
	end, anchor or "ANCHOR_TOP", over)
end
-- (often set as an OnLeave script, so it is handed frames: it takes nothing, and puts away only our own box)
local function hideTip() NR.tips.leave() end
K.hideTip = hideTip

-- ---------------------------------------------------------------- controls
local widgets = {}
local function keep(w)
	widgets[#widgets + 1] = w
	w:style(NR.skin())
	return w
end
K.keep = keep        -- (the pages' own controls, NakisEmber_Pages/Kit.lua, are kept the same way)

-- A glyph you can click. It rests in `rest` (a skin colour name) and lights up under
-- the mouse.
function K.iconButton(parent, glyph, size, tipText, fn)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(size + 4, size + 4)
	b.icon = K.glyph(b, glyph, size, "ARTWORK")
	b.icon:SetPoint("CENTER")
	b.rest, b.tipText = "dim", tipText
	if fn then b:SetScript("OnClick", NR.timed(fn)) end
	-- a button on the card's step (b.sheet) is drawn in the inks of the paper it may lie on
	local function inks(self, skin) return self.sheet and NR.dusk.page() or self.page and NR.page() or skin or NR.skin() end
	b:SetScript("OnEnter", function(self)
		K.paint(self.icon, inks(self).accent)
		if self.tipText then K.tip(rawget(self, "by") or self, self.tipText, nil, nil, self) end      -- (`by`: the frame its words stand clear of)
	end)
	b:SetScript("OnLeave", function(self) K.paint(self.icon, inks(self)[self.rest]) hideTip() end)
	function b:style(skin) K.paint(self.icon, inks(self, skin)[self.rest]) end
	return keep(b)
end

-- Words you can click. Kept under its old name too: the side windows use it.
function K.textButton(parent, label, width, role, tipText, fn)
	local b = CreateFrame("Button", nil, parent)
	b.t = K.text(b, role or "small", "OVERLAY", "CENTER")
	b.t:SetPoint("CENTER")
	b.t:SetText(label)
	b:SetSize(width or 40, 16)
	b.rest, b.tipText = "dim", tipText
	if fn then b:SetScript("OnClick", NR.timed(fn)) end
	b:SetScript("OnEnter", function(self)
		K.ink(self.t, NR.skin().accent)
		if self.tipText then K.tip(self, self.tipText) end
	end)
	b:SetScript("OnLeave", function(self) K.ink(self.t, NR.skin()[self.rest]) hideTip() end)
	function b:style(skin) K.ink(self.t, skin[self.rest]) end
	return keep(b)
end

-- A small button: words in a fine rounded outline that warms under the mouse; lit when `on`. As a
-- cell of a choice (K.choice) it is only the words, the pick brighter with a line under it.
function K.pill(parent, label, width, tipText, fn)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(width, 20)
	b.bg = K.flat(b, "BACKGROUND")
	b.bg:SetAllPoints()
	b.bg:SetVertexColor(0, 0, 0, 0)
	b.t = K.text(b, "small", "OVERLAY", "CENTER")
	b.t:SetPoint("CENTER")
	b.t:SetWordWrap(false)
	b.t:SetText(label)
	b.tone, b.tipText = "accent", tipText
	if fn then b:SetScript("OnClick", NR.timed(fn)) end
	function b:style(skin)
		skin = skin or NR.skin()
		local c = skin[self.tone]
		local seg, stepKey = rawget(self, "seg"), rawget(self, "step")
		self.t:SetShadowColor(0, 0, 0, 0)
		if seg then
			K.ink(self.t, self.on and skin.text or (self.hot and skin.soft or skin.sub))
			local face = rawget(self, "face")
			if face then face:shown(false) rawget(self, "rim"):shown(false) end
			local sl, l = rawget(self, "segLine"), skin.title
			sl:ClearAllPoints()                     -- the line sits under the word, not across the cell
			sl:SetPoint("BOTTOM", 0, -1)
			sl:SetWidth(math.min(self:GetWidth() or 0, math.floor((self.t:GetStringWidth() or 0) + 0.5)))
			sl:SetVertexColor(l[1], l[2], l[3], self.on and 1 or 0)
			rawset(self, "lit", self.on and true or false)
			return
		end
		local h = self:GetHeight() or 20
		local face, rim = rawget(self, "face"), rawget(self, "rim")
		if not face then
			face = K.capsule(self, h * 30 / 64, "BACKGROUND", 2):set(K.ART .. "dusk-btn")
			rim = K.capsule(self, h * 30 / 64, "BACKGROUND", 3):set(K.ART .. "dusk-btnline")
			rawset(self, "face", face) rawset(self, "rim", rim)
		end
		face:ends(h * 30 / 64) rim:ends(h * 30 / 64)
		local ic = rawget(self, "ic")
		if stepKey then                             -- a stepper's - or +: a small square with a drawn mark
			if not ic then
				ic = K.glyph(self, stepKey == "+" and "plus" or "minus", 12, "OVERLAY")
				ic:SetPoint("CENTER")
				rawset(self, "ic", ic)
				self.t:Hide()
			end
			self:SetSize(22, 20)
			K.paint(ic, self.hot and skin.text or skin.soft)
		end
		if self.on then
			face:set(nil, skin.btn[1], skin.btn[2], skin.btn[3], 1)
			rim:set(nil, skin.lit[1], skin.lit[2], skin.lit[3], 0.4)
			K.ink(self.t, K.legible(skin.btnInk, skin.btn))
		else
			face:set(nil, skin.accent[1], skin.accent[2], skin.accent[3], self.hot and 0.2 or 0)
			local l = self.tone ~= "accent" and c or skin.warm
			rim:set(nil, l[1], l[2], l[3], self.hot and 0.75 or 0.42)
			K.ink(self.t, self.tone ~= "accent" and c or (self.hot and skin.text or skin.title))
		end
	end
	b:SetScript("OnEnter", function(self) self.hot = true self:style() if self.tipText then K.tip(self, self.tipText) end end)
	b:SetScript("OnLeave", function(self) self.hot = false self:style() hideTip() end)
	return keep(b)
end

-- Words that must stay on one line in a fixed box: set a size smaller, role by role, until
-- they fit (the box still ends them with "..." if even the smallest is too wide).
function K.shrink(fs, width, roles)
	local skin = NR.skin()
	for _, role in ipairs(roles) do
		local t = typeOf(role, skin)
		K.setFont(fs, t[1], t[2])
		-- (a text held between two edges answers with what is left of it once it is cut: ask for the whole)
		if ((fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth()) or fs:GetStringWidth() or 0) <= width then return role, true end
	end
	return roles[#roles]
end

-- A small outlined label: a faint tint of its colour with a hairline round it.
function K.chip(parent)
	local c = CreateFrame("Frame", nil, parent)
	c:SetHeight(18)
	c.t = K.text(c, "small", "OVERLAY")
	c.t:SetPoint("LEFT")
	c.t:SetWordWrap(false)
	function c:set(label, tone)
		self.t:SetText(label)
		local w = math.ceil(self.t:GetStringWidth() or 40)
		self:SetWidth(w)
		K.ink(self.t, K.deepen(tone, NR.skin().ground or NR.skin().bg, 4.5))
		return w
	end
	return c
end

-- The one filled button on a pane: a warm slab lit from above.
-- button:set(label, off) ; `off` draws it as an outline you can't press.
K.PRIMARY_H = 30
function K.primary(parent, width, fn)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(width, K.PRIMARY_H)
	b.t = K.text(b, "press", "OVERLAY", "CENTER")
	b.t:SetPoint("CENTER", 0, 0)
	b.shadow = b:CreateTexture(nil, "BACKGROUND", nil, 1)
	b.shadow:SetTexture(K.ART .. "dusk-lamp")
	b.shadow:SetPoint("TOPLEFT", -14, -12) b.shadow:SetPoint("BOTTOMRIGHT", 14, -14)
	b.face = K.capsule(b, K.PRIMARY_H * 30 / 64, "BACKGROUND", 2):set(K.ART .. "dusk-btn")
	b.rim = K.capsule(b, K.PRIMARY_H * 30 / 64, "BACKGROUND", 3):set(K.ART .. "dusk-btnline")
	function b:style(skin)
		skin = skin or NR.skin()
		local ends = (self:GetHeight() or K.PRIMARY_H) * 30 / 64
		self.face:ends(ends) self.rim:ends(ends)
		self.t:SetShadowColor(0, 0, 0, 0)
		local c = skin.btn
		if self.off then
			self.shadow:SetVertexColor(0, 0, 0, 0)
			self.face:set(nil, c[1], c[2], c[3], 0.1)
			self.rim:set(nil, skin.dim[1], skin.dim[2], skin.dim[3], 0.4)
			K.ink(self.t, skin.dim)
			return
		end
		local k = self.hot and 1.14 or 1
		self.shadow:SetVertexColor(0, 0, 0, skin.light and 0.25 or 0.5)
		self.face:set(nil, math.min(1, c[1] * k), math.min(1, c[2] * k), math.min(1, c[3] * k), 1)
		self.rim:set(nil, skin.lit[1], skin.lit[2], skin.lit[3], self.hot and 0.5 or 0.3)
		K.ink(self.t, K.legible(skin.btnInk, c, 4))
	end
	function b:set(label, off, tip)
		self.t:SetText(label)
		self.off, self.tipText = off and true or false, tip
		self:style()
	end
	b:SetScript("OnClick", NR.timed(function(self) if not self.off and fn then fn() end end))
	b:SetScript("OnEnter", function(self) self.hot = true self:style() if self.tipText then K.tip(self, self.tipText) end end)
	b:SetScript("OnLeave", function(self) self.hot = false self:style() hideTip() end)
	return keep(b)
end

-- A switch for one yes-or-no setting. The whole row is the target: a small groove with a diamond in it,
-- lit from its right end when on. `role` sets the label's size ("body" unless said).
function K.switch(parent, label, key, tipText, role)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(220, 22)
	b.track = b:CreateTexture(nil, "BACKGROUND", nil, 1)
	b.track:SetPoint("LEFT", 0, 0)
	b.track:SetTexture(K.ART .. "dusk-switch")
	b.track:SetSize(32, 16)
	b.edge = b:CreateTexture(nil, "BACKGROUND", nil, 2)
	b.edge:SetAllPoints(b.track)
	b.edge:SetTexture(K.ART .. "dusk-switchline")
	b.lamp = b:CreateTexture(nil, "ARTWORK", nil, 1)
	b.lamp:SetTexture(K.ART .. "dusk-glow")
	b.lamp:SetSize(22, 22)
	b.knob = NR.dusk.mark(b, "gem", 12, "ARTWORK", 2)
	b.lamp:SetPoint("CENTER", b.knob, "CENTER", 0, 0)
	b.t = K.text(b, role or "body")
	b.t:SetPoint("LEFT", b.track, "RIGHT", 12, 0)
	b.t:SetPoint("RIGHT")
	b.t:SetWordWrap(false)
	b.t:SetText(label)
	b.key, b.tipText = key, tipText
	function b:style(skin)
		skin = skin or NR.skin()
		local on = NR.opt(self.key) and true or false
		local hot = self.hot and true or false
		if on then
			NR.dusk.fade(self.track, "HORIZONTAL", skin.deep, 0.1, skin.btn, 0.95)
			K.paint(self.edge, skin.accent, hot and 0.8 or 0.55)
			K.paint(self.knob, skin.lit)
			K.paint(self.lamp, skin.accent, 0.55)
		else
			NR.dusk.fade(self.track, "HORIZONTAL", skin.line, 0.04, skin.line, 0.04)
			K.paint(self.edge, skin.sub, hot and 0.65 or 0.4)
			K.paint(self.knob, skin.dim)
			K.paint(self.lamp, skin.accent, 0)
		end
		self.knob:ClearAllPoints()
		self.knob:SetPoint("CENTER", self.track, on and "RIGHT" or "LEFT", on and -8 or 8, 0)
		K.ink(self.t, hot and skin.text or skin.soft)
	end
	b:SetScript("OnClick", NR.timed(function(self)
		NR.setOpt(self.key, not NR.opt(self.key))
		self:style()
	end))
	b:SetScript("OnEnter", function(self) self.hot = true self:style() if self.tipText then K.tip(self, label, self.tipText, "ANCHOR_RIGHT") end end)
	b:SetScript("OnLeave", function(self) self.hot = false self:style() hideTip() end)
	return keep(b)
end

-- One choice out of a few, side by side. `choices` is { { key, label, tip }, ... };
-- `get()` says which is on, `set(key)` picks.
function K.choice(parent, choices, gap, get, set)
	local f = CreateFrame("Frame", nil, parent)
	f.cells = {}
	f.gap = type(gap) == "number" and gap <= 30 and gap or 20       -- (it was once a width for each cell)
	for i, c in ipairs(choices) do
		local b = K.pill(f, c[2], 20, c[3], function()
			set(c[1])
			f:refresh()
		end)
		rawset(b, "seg", true)
		local under = K.flat(b, "ARTWORK")
		rawset(b, "segLine", under)
		under:SetPoint("BOTTOMLEFT") under:SetPoint("BOTTOMRIGHT")
		K.thin(under, "h", 2)
		under:SetVertexColor(1, 1, 1, 0)
		b.key = c[1]
		b:SetHeight(24)
		f.cells[i] = b
	end
	f:SetHeight(24)
	-- each word is as wide as it is, and the same gap parts them; `total` closes the gaps up to fit
	function f:lay(total)
		local sum, n = 0, #self.cells
		for _, b in ipairs(self.cells) do sum = sum + math.ceil(b.t:GetStringWidth() or 40) end
		local g = self.gap
		if total and n > 1 then g = math.max(6, math.min(g, (total - sum) / (n - 1))) end
		local x = 0
		for _, b in ipairs(self.cells) do
			local w = math.ceil(b.t:GetStringWidth() or 40)
			b:SetWidth(w)
			b:ClearAllPoints()
			b:SetPoint("LEFT", x, 0)
			if b.SetHitRectInsets then b:SetHitRectInsets(-g / 2, -g / 2, 0, 0) end
			x = x + w + g
		end
		self:SetWidth(math.max(1, x - g))
	end
	function f:refresh()
		local now = get()
		for _, b in ipairs(self.cells) do b.on = (b.key == now) b:style() end
	end
	function f:style() self:refresh() end
	function f:spread(total) self:lay(total) end
	f:lay()
	return keep(f)
end

-- A bar with words across it.
local bars = {}
K.BAR_INSET = 6      -- how far words sit in from either end of any bar
function K.bar(parent, height, role)
	local s = CreateFrame("StatusBar", nil, parent)
	s:SetHeight(height)
	s:SetStatusBarTexture(NR.skin().bar or K.WHITE)
	bars[#bars + 1] = s
	s:SetMinMaxValues(0, 1)
	s.bg = K.flat(s, "BACKGROUND")
	s.bg:SetAllPoints()
	s.groove = s:CreateTexture(nil, "BACKGROUND", nil, 1)   -- a skin with materials sinks the bar into a groove
	s.groove:SetPoint("TOPLEFT", -1, 1)
	s.groove:SetPoint("BOTTOMRIGHT", 1, -1)
	s.groove:Hide()
	s.text = K.text(s, role or "numSmall")
	s.text:SetPoint("LEFT", K.BAR_INSET, 0)
	s.text:SetPoint("RIGHT", -K.BAR_INSET, 0)
	s.text:SetWordWrap(false)
	return s
end

-- ---------------------------------------------------------------- motion
-- Small, quick, and only when something really changed. Every recipe checks the motion
-- setting; with it off (or on a client without animations) things simply land.
-- Nothing here runs while idle: the one ticker stops itself when the last bar arrives.
function K.anim(region, build)
	local ok, g = pcall(function()
		local g = region:CreateAnimationGroup()
		build(g)
		return g
	end)
	return ok and g or nil
end

local function play(g)
	if not (g and NR.opt("motion")) then return false end
	local ok = pcall(function()
		if g.IsPlaying and g:IsPlaying() then g:Stop() end
		g:Play()
	end)
	return ok
end
K.play = play

-- One ticker for everything that moves by hand (bars easing, frames fading). It runs only
-- while something is moving and takes itself off the frame when the last thing arrives.
local gliding, fading, driver = {}, {}, nil
local function tick(_, dt)
	dt = dt or 0.016
	local busy, over = false, nil
	for bar, target in pairs(gliding) do
		local v = bar:GetValue()
		if type(v) ~= "number" then v = target end
		v = v + (target - v) * math.min(1, dt * 14)
		if math.abs(target - v) < 0.004 then
			v = target
			gliding[bar] = nil
		else
			busy = true
		end
		bar:SetValue(v)
	end
	for f, t in pairs(fading) do
		t.at = t.at + dt
		local k = math.min(1, t.at / t.dur)
		f:SetAlpha(t.from + (t.to - t.from) * (1 - (1 - k) * (1 - k)))      -- quick at first, settling
		if k >= 1 then
			fading[f] = nil
			if t.done then over = over or {} over[#over + 1] = t.done end
		else
			busy = true
		end
	end
	if over then for _, done in ipairs(over) do done() end end      -- (after the walk: one may start a fade of its own)
	if not busy and not next(fading) and not next(gliding) then driver:SetScript("OnUpdate", nil) end
end
local function run()
	driver = driver or CreateFrame("Frame")
	driver:SetScript("OnUpdate", tick)
end

-- Fading a whole frame: its own alpha, stepped by hand, from `from` to `to` in `dur`
-- seconds, then `done`. Never the game's Alpha animation: played on a frame, that takes
-- hold of the alpha of every piece inside it and, when it ends, puts back what each had
-- when it began, so anything painted while it played loses its new alpha (a tab's bar
-- left lit on the wrong tab, a faint rule left bright until the mouse repaints its row).
-- A frame's SetAlpha only ever multiplies what is inside. A second fade on the same frame
-- takes over from the first, whose `done` is then never called.
function K.fade(frame, from, to, dur, done)
	if not NR.opt("motion") or not dur or dur <= 0 then
		fading[frame] = nil
		frame:SetAlpha(to)
		if done then done() end
		return false
	end
	local t = { from = from, to = to, dur = dur, at = 0, done = done }
	fading[frame] = t
	frame:SetAlpha(from)
	run()
	if C_Timer and C_Timer.After then      -- and if nothing ticks (a hidden screen, a stalled client), it still lands
		C_Timer.After(dur + 0.05, function()
			if fading[frame] == t then
				fading[frame] = nil
				frame:SetAlpha(to)
				if done then done() end
			end
		end)
	end
	return true
end
function K.fadingNow(frame) return fading[frame] ~= nil end

-- Arriving: fades in over `dur` seconds while rising `rise` units into place. Returns a
-- function that plays it. It drops first (in no time) and rises back, so it ends exactly
-- where it is anchored. `whole` says the thing arriving is a frame with pieces inside:
-- its fade is then done by K.fade, and only the rise is the game's animation.
function K.arrive(region, dur, rise, delay, whole)
	local g = K.anim(region, function(g)
		if not whole and g.SetToFinalAlpha then g:SetToFinalAlpha(true) end
		if rise and rise ~= 0 then
			local drop = g:CreateAnimation("Translation")
			drop:SetOffset(0, -rise)
			drop:SetDuration(0)
			drop:SetOrder(1)
			local up = g:CreateAnimation("Translation")
			up:SetOffset(0, rise)
			up:SetDuration(dur)
			up:SetOrder(2)
			up:SetSmoothing("OUT")
			if delay then up:SetStartDelay(delay) end
		end
		if whole then return end
		local a = g:CreateAnimation("Alpha")
		a:SetFromAlpha(0)
		a:SetToAlpha(1)
		a:SetDuration(dur)
		a:SetOrder(2)
		a:SetSmoothing("OUT")
		if delay then a:SetStartDelay(delay) end
	end)
	if whole then
		return function()
			if rise and rise ~= 0 then play(g) end
			return K.fade(region, 0, 1, dur)
		end
	end
	return function() return play(g) end
end

-- A bar that eases to its new value instead of jumping. With `ghost`, a rise first shows
-- pale where it is going, and the fill catches up.
function K.glide(bar, v, ghost)
	local cur = bar:GetValue()
	local first = not rawget(bar, "glided")      -- the first value a bar is ever given just lands
	rawset(bar, "glided", true)
	if first or type(cur) ~= "number" or not NR.opt("motion") or not bar:IsVisible() or math.abs(cur - v) < 0.004 then
		gliding[bar] = nil
		bar:SetValue(v)
		return
	end
	if ghost and v > cur then
		local g = rawget(bar, "ghost")
		if not g then
			g = K.flat(bar, "BORDER")
			rawset(bar, "ghost", g)
			rawset(bar, "ghostFade", K.anim(g, function(a)
				if a.SetToFinalAlpha then a:SetToFinalAlpha(true) end
				local f = a:CreateAnimation("Alpha")
				f:SetFromAlpha(1)
				f:SetToAlpha(0)
				f:SetStartDelay(0.25)
				f:SetDuration(0.3)
			end))
		end
		local w = bar:GetWidth() or 0
		if w > 0 and rawget(bar, "ghostFade") then
			local r, gr, b = bar:GetStatusBarColor()
			if type(r) ~= "number" then r, gr, b = 1, 1, 1 end
			g:ClearAllPoints()
			g:SetPoint("TOPLEFT", bar, "TOPLEFT", w * cur, 0)
			g:SetPoint("BOTTOMLEFT", bar, "BOTTOMLEFT", w * cur, 0)
			g:SetWidth(math.max(1, w * (v - cur)))
			g:SetVertexColor(r + (1 - r) * 0.5, gr + (1 - gr) * 0.5, b + (1 - b) * 0.5, 0.75)
			g:Show()
			play(rawget(bar, "ghostFade"))
		end
	end
	gliding[bar] = v
	run()
end
function K.gliding() return next(gliding) ~= nil end

-- A list that scrolls with the wheel: `rows` are built by the caller; this keeps the
-- offset and draws a thin thumb down the right side. list:set(total) after each fill.
function K.scroller(frame, visible, redraw)
	local s = { offset = 0, total = 0, visible = visible }
	s.rail = K.flat(frame, "BORDER")
	NR.kit.thin(s.rail, "w", 2)
	s.thumb = K.flat(frame, "ARTWORK")
	NR.kit.thin(s.thumb, "w", 3)
	function s:place(top, bottom, right)
		self.top, self.bottom = top, bottom
		self.rail:ClearAllPoints()
		self.rail:SetPoint("TOPRIGHT", frame, "TOPRIGHT", right or -4, -top)
		self.rail:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", right or -4, bottom)
		self.right = right or -4
	end
	function s:set(total)
		self.total = total
		self.offset = math.max(0, math.min(self.offset, total - self.visible))
		local skin = NR.skin()
		K.paintRail(self.rail, self.thumb, skin)
		if total <= self.visible then self.thumb:Hide() self.rail:Hide() return end
		self.rail:Show()
		local h = (self.span or frame:GetHeight() or 0) - (self.top or 0) - (self.bottom or 0)
		local size = math.max(16, h * self.visible / total)
		local at = (h - size) * self.offset / (total - self.visible)
		self.thumb:ClearAllPoints()
		self.thumb:SetPoint("TOPRIGHT", frame, "TOPRIGHT", self.right or -4, -((self.top or 0) + at))
		self.thumb:SetHeight(size)
		self.thumb:Show()
	end
	frame:EnableMouseWheel(true)
	frame:SetScript("OnMouseWheel", NR.timed(function(_, delta)
		s.offset = math.max(0, math.min(s.offset - delta * 3, math.max(0, s.total - s.visible)))
		redraw()
	end))
	return s
end

-- A capsule in three pieces: a round end, a stretch, a round end. K.capsule(parent, ends, layer, sub)
-- lays it over the whole of `parent`; `ends` is how wide each end is (half its height for a round one).
-- The art is a 64 x 64 picture whose ends are its left and right halves: the stretch is the four texels
-- in its middle, so a long capsule and a short one are drawn from the same picture.
function K.capsule(parent, ends, layer, sub)
	local s = { parts = {} }
	local U = { { 0, 30 / 64 }, { 30 / 64, 34 / 64 }, { 34 / 64, 1 } }
	for i = 1, 3 do
		local t = parent:CreateTexture(nil, layer or "ARTWORK", nil, sub)
		t:SetTexCoord(U[i][1], U[i][2], 0, 1)
		s.parts[i] = t
	end
	local p = s.parts
	p[1]:SetPoint("TOPLEFT") p[1]:SetPoint("BOTTOMLEFT") p[1]:SetWidth(ends)
	p[3]:SetPoint("TOPRIGHT") p[3]:SetPoint("BOTTOMRIGHT") p[3]:SetWidth(ends)
	p[2]:SetPoint("TOPLEFT", p[1], "TOPRIGHT") p[2]:SetPoint("BOTTOMRIGHT", p[3], "BOTTOMLEFT")
	function s:set(file, r, g, b, a)
		for i = 1, 3 do
			if file then p[i]:SetTexture(file) end
			if r then p[i]:SetVertexColor(r, g, b, a or 1) end
		end
		return self
	end
	function s:shown(on)
		for i = 1, 3 do if on then p[i]:Show() else p[i]:Hide() end end
		return self
	end
	function s:ends(w)                      -- how wide each round end is: half the capsule's height
		p[1]:SetWidth(w) p[3]:SetWidth(w)
		return self
	end
	return s
end

-- a picture's four corners, covered in the colour of what lies behind it (K.cut)
local NOTCH = { { "TOPLEFT", 0, 1, 0, 1 }, { "TOPRIGHT", 1, 0, 0, 1 }, { "BOTTOMLEFT", 0, 1, 1, 0 }, { "BOTTOMRIGHT", 1, 0, 1, 0 } }

-- Shadows suit light words on a dark card; on a light skin (Parchment) they smear.
NR.onSkin(function(skin)
	local a = K.shade(skin)
	for i = 1, #texts do
		local fs = texts[i]
		fs:SetShadowColor(0, 0, 0, (skin.page and rawget(fs, "onPage")) and 0 or a)
		local t = typeOf(rawget(fs, "role"), skin)
		K.setFont(fs, t[1], rawget(fs, "scaled") and K.sizeOf(t[2]) or t[2])
	end
	for i = 1, #widgets do widgets[i]:style(skin) end
	for i = 1, #bars do
		local b = bars[i]
		local own = skin.mat and rawget(b, "fill")          -- a bar may ask for a material of its own (the XP bar is enamel)
		b:SetStatusBarTexture(own and K.mat(skin, own) or skin.bar or K.WHITE)
		if skin.mat then
			b.groove:SetTexture(K.mat(skin, (skin.page and rawget(b, "onPage")) and "trough-page" or "trough"))
			b.groove:Show()
		else
			b.groove:Hide()
		end
	end
end)

-- ---------------------------------------------------------------- materials
-- A skin with `mat = "<prefix>"` is made of pictures, not flat colour: Art\<prefix>-leather,
-- -paper, -frame and the rest, all drawn by tools/make_materials.py. The core never
-- changes; only what each surface is cut from.
K.ONE = { 1, 1, 1, 1 }
-- A look's own pictures are "<its prefix>-<name>". The ones with no colour of their own
-- (shadows, and the white faces a skin tints) exist once, under the Journal's prefix.
local SHARED = { shadow = true, vignette = true, bar = true, button = true, enamel = true }
-- A look another addon brings names its own folder (`art`): its pictures there are plainly "<name>".
function K.mat(skin, name)
	if skin.art and not SHARED[name] then return skin.art .. name end
	return K.ART .. (SHARED[name] and "mat" or skin.mat) .. "-" .. name
end
function K.pad() return 0 end       -- a window's binding lies inside its own edge now: nothing stands out past it

-- A forged look (skin.forged) is cut from one set of bare-metal pictures that every such
-- look shares, and tints them: the plate with `tint`, the frame, studs and rims with its
-- `alloy`. A bound book's pictures are in full colour already and are left as they are.
function K.alloy(skin) return skin.forged and skin.alloy or K.ONE end

-- A well sunk into a metal plate: dark inside, shaded under its top and left lips, light
-- caught along the bottom and right. K.well(frame, skin) lays it under everything in
-- `frame`; K.well(frame, nil) puts it away.
function K.well(frame, skin)
	local w = rawget(frame, "well")
	if not (skin and skin.mat and skin.well) then
		if w then w:shown(false) end
		return false
	end
	if not w then
		w = K.slice(frame, 64, 20, 10, "BACKGROUND", 3, true):place(0)
		rawset(frame, "well", w)
	end
	w:set(K.mat(skin, "well"), 1, 1, 1, skin.wellAlpha or 1):shown(true)
	return true
end

-- A picture that repeats: `uw` by `uh` units a tile (left out, it stretches that way).
-- The game repeats a picture when its coordinates run past 1, so the count is worked out
-- from the size, and again whenever `owner` changes size. flipU/flipV mirror it.
local function retile(t)
	local w, h = t:GetWidth() or 0, t:GetHeight() or 0
	if w <= 0 or h <= 0 then return end
	local uw, uh = rawget(t, "tileW"), rawget(t, "tileH")
	local u, v = uw and w / uw or 1, uh and h / uh or 1
	local fu, fv = rawget(t, "flipU"), rawget(t, "flipV")
	t:SetTexCoord(fu and u or 0, fu and 0 or u, fv and v or 0, fv and 0 or v)
end
function K.retile(owner)
	local list = rawget(owner, "tileList")
	if list then for i = 1, #list do retile(list[i]) end end
end
function K.tile(owner, t, file, uw, uh, flipU, flipV)
	t:SetTexture(file, "REPEAT", "REPEAT")
	if not rawget(t, "tiled") then
		rawset(t, "tiled", true)
		local list = rawget(owner, "tileList")
		if not list then
			list = {}
			rawset(owner, "tileList", list)
			if owner.HookScript then owner:HookScript("OnSizeChanged", function() K.retile(owner) end) end
		end
		list[#list + 1] = t
	end
	rawset(t, "tileW", uw) rawset(t, "tileH", uh) rawset(t, "flipU", flipU) rawset(t, "flipV", flipV)
	retile(t)
end

-- A picture cut in nine: four corners that keep their size, four sides that stretch, and
-- (with `fill`) a middle. `tex` is the picture's size, `corner` the corner's size in it,
-- `size` how big a corner is drawn. slice:place(out) lays it round its parent, `out`
-- units outside its edge; slice:set(file, r, g, b, a) changes what it is cut from.
local SIDES = { "TOPLEFT", "TOP", "TOPRIGHT", "LEFT", "CENTER", "RIGHT", "BOTTOMLEFT", "BOTTOM", "BOTTOMRIGHT" }
function K.slice(parent, tex, corner, size, layer, sub, fill)
	local s = { parts = {}, size = size }
	local c = corner / tex
	local U = { 0, c, 1 - c, 1 }
	for i = 1, 9 do
		if i ~= 5 or fill then
			local col, row = (i - 1) % 3 + 1, math.floor((i - 1) / 3) + 1
			local t = parent:CreateTexture(nil, layer or "BORDER", nil, sub)
			t:SetTexCoord(U[col], U[col + 1], U[row], U[row + 1])
			s.parts[i] = t
		end
	end
	function s:place(out, to, dx, dy)
		to = to or parent
		out, dx, dy = out or 0, dx or 0, dy or 0
		local p, z = self.parts, self.size
		for _, i in ipairs({ 1, 3, 7, 9 }) do p[i]:ClearAllPoints() p[i]:SetSize(z, z) end
		p[1]:SetPoint("TOPLEFT", to, "TOPLEFT", -out + dx, out + dy)
		p[3]:SetPoint("TOPRIGHT", to, "TOPRIGHT", out + dx, out + dy)
		p[7]:SetPoint("BOTTOMLEFT", to, "BOTTOMLEFT", -out + dx, -out + dy)
		p[9]:SetPoint("BOTTOMRIGHT", to, "BOTTOMRIGHT", out + dx, -out + dy)
		p[2]:SetPoint("TOPLEFT", p[1], "TOPRIGHT") p[2]:SetPoint("BOTTOMRIGHT", p[3], "BOTTOMLEFT")
		p[8]:SetPoint("TOPLEFT", p[7], "TOPRIGHT") p[8]:SetPoint("BOTTOMRIGHT", p[9], "BOTTOMLEFT")
		p[4]:SetPoint("TOPLEFT", p[1], "BOTTOMLEFT") p[4]:SetPoint("BOTTOMRIGHT", p[7], "TOPRIGHT")
		p[6]:SetPoint("TOPLEFT", p[3], "BOTTOMLEFT") p[6]:SetPoint("BOTTOMRIGHT", p[9], "TOPRIGHT")
		if p[5] then p[5]:SetPoint("TOPLEFT", p[1], "BOTTOMRIGHT") p[5]:SetPoint("BOTTOMRIGHT", p[9], "TOPLEFT") end
		return self
	end
	-- slice:margin(l, t, r, b) lays it inside its parent, that far in from each edge (a soft pill
	-- that does not touch the sides of the row it marks)
	function s:margin(l, t, r, b, to)
		to = to or parent
		local p, z = self.parts, self.size
		for _, i in ipairs({ 1, 3, 7, 9 }) do p[i]:ClearAllPoints() p[i]:SetSize(z, z) end
		p[1]:SetPoint("TOPLEFT", to, "TOPLEFT", l, -t)
		p[3]:SetPoint("TOPRIGHT", to, "TOPRIGHT", -r, -t)
		p[7]:SetPoint("BOTTOMLEFT", to, "BOTTOMLEFT", l, b)
		p[9]:SetPoint("BOTTOMRIGHT", to, "BOTTOMRIGHT", -r, b)
		p[2]:SetPoint("TOPLEFT", p[1], "TOPRIGHT") p[2]:SetPoint("BOTTOMRIGHT", p[3], "BOTTOMLEFT")
		p[8]:SetPoint("TOPLEFT", p[7], "TOPRIGHT") p[8]:SetPoint("BOTTOMRIGHT", p[9], "BOTTOMLEFT")
		p[4]:SetPoint("TOPLEFT", p[1], "BOTTOMLEFT") p[4]:SetPoint("BOTTOMRIGHT", p[7], "TOPRIGHT")
		p[6]:SetPoint("TOPLEFT", p[3], "BOTTOMLEFT") p[6]:SetPoint("BOTTOMRIGHT", p[9], "TOPRIGHT")
		if p[5] then p[5]:SetPoint("TOPLEFT", p[1], "BOTTOMRIGHT") p[5]:SetPoint("BOTTOMRIGHT", p[9], "TOPLEFT") end
		return self
	end
	function s:set(file, r, g, b, a)
		for _, i in ipairs({ 1, 2, 3, 4, 5, 6, 7, 8, 9 }) do
			local t = self.parts[i]
			if t then
				if file then t:SetTexture(file) end
				if r then t:SetVertexColor(r, g, b, a or 1) end
			end
		end
		return self
	end
	function s:shown(on)
		for i = 1, 9 do local t = self.parts[i] if t then if on then t:Show() else t:Hide() end end end
		return self
	end
	return s
end

-- A page lying on the leather: paper under everything in `frame`, torn along all four
-- edges, browned toward them, with the shadow it throws. Words on it are written in the
-- skin's page inks (NR.page()), and lose their drop shadow.
function K.sheet(frame, skin)
	local p = rawget(frame, "sheet")
	K.well(frame, (skin.mat and skin.well and not skin.page) and skin or nil)
	if not (skin.mat and skin.page) then
		if p then
			p.paper:Hide() p.age:shown(false) p.shadow:shown(false)
			for i = 1, 4 do p.tear[i]:Hide() end
		end
		return
	end
	if not p then
		p = { tear = {} }
		p.shadow = K.slice(frame, 64, 28, 14, "BACKGROUND", 2, true):place(7, nil, 1.5, -2.5)
		p.paper = frame:CreateTexture(nil, "BACKGROUND", nil, 3)
		p.paper:SetAllPoints()
		p.age = K.slice(frame, 64, 24, 12, "BACKGROUND", 4, true):place(0)
		-- the torn fringe: 4.5 units of it outside the frame, the rest fading in over the paper. Each
		-- strip goes END past the corner, to meet the next one's tear there (it left a square notch, 0.50.398)
		local OUT, IN, RUN, END = 4.5, 3.5, 64, 1.1
		for i, at in ipairs({ { "TOPLEFT", "TOPRIGHT", -END, OUT, END, OUT }, { "BOTTOMLEFT", "BOTTOMRIGHT", -END, -OUT, END, -OUT },
			{ "TOPLEFT", "BOTTOMLEFT", -OUT, END, -OUT, -END }, { "TOPRIGHT", "BOTTOMRIGHT", OUT, END, OUT, -END } }) do
			local t = frame:CreateTexture(nil, "BACKGROUND", nil, 5)
			t:SetPoint(at[1], frame, at[1], at[3], at[4])
			t:SetPoint(at[2], frame, at[2], at[5], at[6])
			if i < 3 then t:SetHeight(OUT + IN) else t:SetWidth(OUT + IN) end
			rawset(t, "run", RUN)
			p.tear[i] = t
		end
		rawset(frame, "sheet", p)
	end
	K.tile(frame, p.paper, K.mat(skin, "paper"), 128, 128)
	local t = skin.pageTint or K.ONE
	p.paper:SetVertexColor(t[1], t[2], t[3], 1)
	p.paper:Show()
	p.age:set(K.mat(skin, "age"), 1, 1, 1, 1):shown(true)
	p.shadow:set(K.mat(skin, "shadow"), 1, 1, 1, 0.8):shown(true)
	K.tile(frame, p.tear[1], K.mat(skin, "deckle-h"), 64, nil)
	K.tile(frame, p.tear[2], K.mat(skin, "deckle-h"), 64, nil, true, true)
	K.tile(frame, p.tear[3], K.mat(skin, "deckle-v"), nil, 64)
	K.tile(frame, p.tear[4], K.mat(skin, "deckle-v"), nil, 64, true, true)
	for i = 1, 4 do p.tear[i]:SetVertexColor(t[1], t[2], t[3], 1) p.tear[i]:Show() end
end

-- Marks words as written on a page: page inks suit paper, a drop shadow does not.
function K.onPage(fs)
	rawset(fs, "onPage", true)
	local cells = rawget(fs, "cells")             -- a choice: each of its cells and their words
	if cells then for _, b in ipairs(cells) do K.onPage(b) K.onPage(b.t) end return fs end
	if NR.skin().page and fs.SetShadowColor then fs:SetShadowColor(0, 0, 0, 0) end
	return fs
end

-- ---------------------------------------------------------------- the game's own maps
local function pow2(n)   -- the file a ragged last tile sits in is the next power of two
	local p = 16
	while p < n do p = p * 2 end
	return p
end

-- Lists every tile of a zone: { file, x, y, w, h, u, v, sub } in the map's own pixels.
function K.mapArt(zone)
	local list = {}
	if not (C_Map and C_Map.GetMapArtLayers and C_Map.GetMapArtLayerTextures) then return nil end
	local ok, layers = pcall(C_Map.GetMapArtLayers, zone)
	local layer = ok and layers and layers[1]
	local ok2, files = pcall(C_Map.GetMapArtLayerTextures, zone, 1)
	if not (layer and ok2 and files and #files > 0 and (layer.layerWidth or 0) > 0) then return nil end
	local tw, th = layer.tileWidth or 256, layer.tileHeight or 256
	local cols = math.ceil(layer.layerWidth / tw)
	for i = 1, #files do
		list[#list + 1] = { files[i], ((i - 1) % cols) * tw, math.floor((i - 1) / cols) * th, tw, th, 1, 1, 0 }
	end
	local X = C_MapExplorationInfo
	local ok3, seen = pcall(function() return X and X.GetExploredMapTextures and X.GetExploredMapTextures(zone) end)
	if ok3 and seen then
		for _, e in ipairs(seen) do
			local w, h = e.textureWidth or 0, e.textureHeight or 0
			local nw, nh = math.ceil(w / 256), math.ceil(h / 256)
			for r = 1, nh do
				local ph = (r < nh or h % 256 == 0) and 256 or h % 256
				for c = 1, nw do
					local pw = (c < nw or w % 256 == 0) and 256 or w % 256
					local file = e.fileDataIDs and e.fileDataIDs[(r - 1) * nw + c]
					if file and #list < 400 then
						list[#list + 1] = { file, (e.offsetX or 0) + (c - 1) * 256, (e.offsetY or 0) + (r - 1) * 256,
							pw, ph, pw / pow2(pw), ph / pow2(ph), 1 }
					end
				end
			end
		end
	end
	return list, layer.layerWidth, layer.layerHeight
end


-- A window onto a zone's map: the game's own map of `zone`, cut to this frame, showing
-- `span` percent of the zone's width across it, centred on (cx, cy) in map percent. The
-- height follows from the frame's shape. The view is kept inside the map, and never goes
-- further out than fills the frame.
--   local m = K.chart(parent)            a frame: place and size it like any other
--   m:view(zone, cx, cy, span)           lays the tiles in sight; true if the client has the map
--   m:pt(x, y)                           map percent -> units right and down from its top left
--   m:at(px, py)                         and back
--   m:forget()                           ask the client afresh next time (you explored more)
-- m.over is a frame above the tiles for lines, pins and words. Tiles are only asked for
-- when the zone changes, and only moved when the view does.
function K.chart(parent)
	local m = CreateFrame("Frame", nil, parent)
	if m.SetClipsChildren then m:SetClipsChildren(true) end
	m.tiles, m.used = {}, 0
	m.zone, m.list, m.mw, m.mh, m.key = false, false, 1002, 668, false
	m.ux, m.uy, m.x0, m.y0, m.span, m.spanY = 1, 1, 0, 0, 100, 100
	m.over = CreateFrame("Frame", nil, m)
	m.over:SetAllPoints()
	m.over:SetFrameLevel((m:GetFrameLevel() or 1) + 2)
	function m:forget() self.zone = false end
	function m:view(zone, cx, cy, span, w, h, r, g, b)
		w, h = w or self:GetWidth() or 0, h or self:GetHeight() or 0
		-- a zone the client had no art for yet is asked again (a few times): a picture that came up
		-- blank once stayed blank until you left the zone
		if self.zone ~= zone or (zone and self.list == false and (rawget(self, "misses") or 0) < 3) then
			if self.zone ~= zone then rawset(self, "misses", 0) end
			self.zone = zone
			local list, mw, mh
			if zone then list, mw, mh = K.mapArt(zone) end
			if zone and not list then rawset(self, "misses", (rawget(self, "misses") or 0) + 1) end
			self.list, self.mw, self.mh = list or false, mw or 1002, mh or 668
			self.key = false
		end
		local mw, mh = self.mw, self.mh
		span = math.max(1, span or 100)
		if w <= 0 or h <= 0 then return self.list and true or false end
		span = math.min(span, 100, 100 * (w / h) * (mh / mw))      -- never further out than fills the frame both ways
		local ux = w / span                         -- units for one percent of the map, across
		local uy = ux * mh / mw                     -- and down: the map keeps its shape
		local spanY = h / uy
		local x0, y0 = (cx or 50) - span / 2, (cy or 50) - spanY / 2
		if span <= 100 then x0 = math.max(0, math.min(100 - span, x0)) else x0 = 50 - span / 2 end
		if spanY <= 100 then y0 = math.max(0, math.min(100 - spanY, y0)) else y0 = 50 - spanY / 2 end
		self.ux, self.uy, self.x0, self.y0, self.span, self.spanY = ux, uy, x0, y0, span, spanY
		r = r or 1
		g, b = g or r, b or r
		local key = ("%s:%.3f:%.3f:%.3f:%d:%d:%.2f:%.2f:%.2f"):format(tostring(zone), x0, y0, span, w, h, r, g, b)
		if key == self.key then return self.list and true or false end
		self.key = key
		local n = 0
		if self.list then
			local k = ux * 100 / mw                 -- units for one pixel of the map
			local ox, oy = -x0 * ux, -y0 * uy
			for _, t in ipairs(self.list) do
				local x, y, tw, th = ox + t[2] * k, oy + t[3] * k, t[4] * k, t[5] * k
				if x < w and y < h and x + tw > 0 and y + th > 0 then      -- only the tiles in sight
					local l, t0, tr, tb = 0, 0, t[6], t[7]
					-- `crop`: the tiles are cut to the frame here, not by the frame (which then clips nothing)
					local crop = rawget(self, "crop")
					if crop then
						local x1, y1 = math.max(x, 0), math.max(y, 0)
						local x2, y2 = math.min(x + tw, w), math.min(y + th, h)
						l, tr = t[6] * (x1 - x) / tw, t[6] * (x2 - x) / tw
						t0, tb = t[7] * (y1 - y) / th, t[7] * (y2 - y) / th
						x, y, tw, th = x1, y1, x2 - x1, y2 - y1
					end
					n = n + 1
					local tex = self.tiles[n]
					if not tex then
						tex = self:CreateTexture(nil, "BACKGROUND")
						self.tiles[n] = tex
						local cut = rawget(self, "cuts")
						if cut and tex.AddMaskTexture then for _, c in ipairs(cut) do pcall(tex.AddMaskTexture, tex, c) end end
					end
					tex:SetTexture(t[1])
					tex:SetTexCoord(l, tr, t0, tb)
					tex:SetDrawLayer("BACKGROUND", t[8] + (crop and 1 or 0))
					tex:SetVertexColor(r, g, b, 1)
					tex:ClearAllPoints()
					tex:SetPoint("TOPLEFT", self, "TOPLEFT", x, -y)
					tex:SetSize(tw, th)
					tex:Show()
				end
			end
		end
		for i = n + 1, self.used do self.tiles[i]:Hide() end
		self.used = n
		return self.list and true or false
	end
	function m:pt(x, y) return (x - self.x0) * self.ux, (y - self.y0) * self.uy end
	function m:at(px, py) return self.x0 + px / self.ux, self.y0 + py / self.uy end
	return m
end

-- A zone's map as a heading picture, fading into the panel below it. Two ways to aim it:
--   banner:set(zone, fy, width)                  the whole width of the map, the slice around fy
--   banner:set(zone, fy, width, fx, span)        closer in, centred on a spot, with a pin on it
-- Returns false when the client has no map for the zone.
function K.banner(parent, height)
	local b = K.chart(parent)
	b:SetHeight(height)
	-- it melts into the page along its left and its foot
	local veil = CreateFrame("Frame", nil, parent)      -- (not the map's child: its own edge is cut sharp, and the shade must reach past it)
	veil:SetFrameLevel((b:GetFrameLevel() or 1) + 1)
	b.side = veil:CreateTexture(nil, "ARTWORK")
	b.side:SetTexture(K.ART .. "dusk-side")
	b.side:SetPoint("TOPLEFT", b, -2, 0) b.side:SetPoint("BOTTOMRIGHT", b, 0, -2)      -- past the edges that melt, so no bright line is left there
	b.pinRing = K.glyph(b.over, "glow", 30, "ARTWORK", 1)
	b.pin = K.glyph(b.over, "pin", 20, "OVERLAY")
	b.pin:Hide() b.pinRing:Hide()
	function b:set(zone, fy, width, fx, span)
		local skin = NR.skin()
		local c = skin.bg
		local height = self:GetHeight() or 0
		K.paint(self.side, skin.ground or c, 1)
		width = width or self:GetWidth() or 0
		local has = self:view(zone, fx or 50, fy or 50, span or 100, width, height, skin.light and 1 or 0.86)
		has = has and self.used > 0
		if has and fx and fy then
			local px, py = self:pt(fx, fy)
			self.pin:ClearAllPoints()
			self.pin:SetPoint("BOTTOM", self, "TOPLEFT", px, -py)       -- the pin's point stands on the spot
			self.pinRing:ClearAllPoints()
			self.pinRing:SetPoint("CENTER", self, "TOPLEFT", px, -py)
			K.paint(self.pin, skin.text)
			K.paint(self.pinRing, skin.accent, 0.55)
			self.pin:Show() self.pinRing:Show()
		else
			self.pin:Hide() self.pinRing:Hide()
		end
		return has
	end
	return b
end

-- ---------------------------------------------------------------- lists
-- A list that fills its frame and scrolls with the wheel. However tall the frame is made
-- it shows as many rows as fit: a row is built the first time it is needed.
--   local list = K.list(parent, rowH, make, paint)    make(row) builds one; paint(row, item, index) draws it
--   list:SetPoint(...)                                 place it like any frame
--   list:set(items)                                    what it lists (kept, not copied), then draws
--   list:draw()                                        again, as it is
--   list:see(index)                                    scrolls so that item is in view
-- Rows stop 10 short of the right edge: that gutter is the thumb's.
function K.list(parent, rowH, make, paint)
	local f = CreateFrame("Frame", nil, parent)
	f.rows, f.items, f.offset, f.rowH = {}, {}, 0, rowH
	f.tall = false          -- a page that knows how tall it made the list says so here; else the frame is asked
	f.rail = K.flat(f, "BORDER")
	f.rail:SetPoint("TOPRIGHT", -2, 0) f.rail:SetPoint("BOTTOMRIGHT", -2, 0)
	K.thin(f.rail, "w", 2)
	f.thumb = K.flat(f, "ARTWORK")
	K.thin(f.thumb, "w", 3)
	function f:visible()
		return math.max(1, math.floor(((self.tall or self:GetHeight() or 0) + 0.5) / self.rowH))
	end
	function f:draw()
		local n, vis = #self.items, self:visible()
		self.offset = math.max(0, math.min(self.offset, n - vis))
		for k = 1, math.max(vis, #self.rows) do
			local r = self.rows[k]
			local it = k <= vis and self.items[self.offset + k] or nil
			if it ~= nil then
				if not r then
					r = CreateFrame("Button", nil, self)
					r:SetHeight(self.rowH)
					r:SetPoint("TOPLEFT", 0, -(k - 1) * self.rowH)
					r:SetPoint("RIGHT", -10, 0)
					r.hot = false
					make(r)
					self.rows[k] = r
				end
				r.item, r.index = it, self.offset + k
				paint(r, it, self.offset + k)
				r:Show()
			elseif r then
				r.item, r.index = false, false
				r:Hide()
			end
		end
		local skin = NR.skin()
		K.paintRail(self.rail, self.thumb, skin)
		if n <= vis then self.thumb:Hide() self.rail:Hide() return end
		self.rail:Show()
		local h = self.tall or self:GetHeight() or 0
		local size = math.max(16, h * vis / n)
		self.thumb:ClearAllPoints()
		self.thumb:SetPoint("TOPRIGHT", self, "TOPRIGHT", -2, -((h - size) * self.offset / (n - vis)))
		self.thumb:SetHeight(size)
		self.thumb:Show()
	end
	function f:set(items)
		self.items = items or {}
		self:draw()
	end
	function f:see(index)
		local vis = self:visible()
		if index <= self.offset then self.offset = math.max(0, index - 1)
		elseif index > self.offset + vis then self.offset = index - vis end
	end
	f:EnableMouseWheel(true)
	f:SetScript("OnMouseWheel", NR.timed(function(self, delta)
		local was = self.offset
		self.offset = math.max(0, math.min(self.offset - delta * 3, math.max(0, #self.items - self:visible())))
		if self.offset ~= was then self:draw() end
	end))
	f:SetScript("OnSizeChanged", NR.timed(function(self) if self:IsVisible() and #self.items > 0 then self:draw() end end))
	return f
end

-- A figure in a tile: a number, and a few words under it saying what it counts.
--   local t = K.stat(parent, leather, role)   leather = true where it lies on the cover, not on a sheet;
--                                             role = the figure's type role (numBig if left out)
--   t:set("12 min", "to the next level", "good")
-- In forged metal it sits in a well; on paper and on plain looks it is a faint wash.
function K.stat(parent, _, role)
	local t = CreateFrame("Frame", nil, parent)
	t:SetSize(100, 46)
	t.v = K.text(t, role or "numBig")
	t.v:SetPoint("TOPLEFT", 0, 0)
	t.v:SetPoint("RIGHT", -6, 0)
	t.v:SetWordWrap(false)
	t.k = K.text(t, "tiny")
	t.k:SetPoint("TOPLEFT", t.v, "BOTTOMLEFT", 0, -1)
	t.k:SetPoint("RIGHT", -6, 0)
	t.k:SetWordWrap(false)
	t.tone = false
	function t:paint()
		local skin = NR.skin()
		K.ink(self.v, skin[self.tone or "text"] or skin.text)
		K.ink(self.k, skin.sub)
	end
	function t:set(v, k, tone)
		self.v:SetText(v or "")
		if k then self.k:SetText(k) end
		self.tone = tone or false
		self:paint()
	end
	-- t:explain(title, text): what the figure means and what you can do about it, on hover.
	-- nil: none.
	function t:explain(title, text)
		self.tipTitle, self.tipText = title, text
		if not self.hasTip and title then
			self.hasTip = true
			self:EnableMouse(true)
			self:SetScript("OnEnter", K.explainEnter)
			self:SetScript("OnLeave", K.explainLeave)
		end
	end
	return t
end

-- The one tooltip every explained thing shares: a title in the game's gold, then plain words.
local function explained(b, o)
	if not o.tipTitle then return end
	b.title(o.tipTitle)
	b.line(o.tipText)
end
function K.explainEnter(self)
	if not self.tipTitle then return end
	NR.tips.box(self, explained, "ANCHOR_RIGHT")
end
function K.explainLeave() NR.tips.leave() end

-- Makes sure `pool` holds `n` things, building the missing ones with make(k). For a page
-- whose row count follows the window's size.
function K.grow(pool, n, make)
	for k = #pool + 1, n do pool[k] = make(k) end
	return pool
end

-- A thin line all the way round a window, and a darker strip behind its title, for a
-- skin with edge = "frame". `strip` is the title strip's height (none if left out).
-- ---------------------------------------------------------------- glass
-- Ember Glass: a plain look with `glass = true` is rounded
-- and layered. A window is a rounded body in the look's own ground, a fine light edge and
-- a soft shadow on the world; a tile or control is the same, smaller. Every piece is white
-- art (tools/make_glass.py) tinted here, so each look keeps its colours. Nothing here runs
-- per frame: it is laid once and re-tinted when the look changes.
K.GLASS = K.ART .. "glass-"
function K.glassy(skin) return (skin and skin.glass and not skin.mat) and true or false end

-- The body of a window (DuskKit.lua D.body).
function K.glass(frame, skin, top, foot) NR.dusk.card(frame, skin, 13, true, top, foot) return true end

-- A raised tile or a sunk track inside a window: K.tile9(owner, key, layer, sub) makes the
-- piece once (kept on the owner under `key`), then :tint(r, g, b, a) and :shown(on).
function K.glassPiece(owner, key, art, corner, size, layer, sub)
	local s = rawget(owner, key)
	if not s then
		s = K.slice(owner, 64, corner, size, layer or "BACKGROUND", sub or 1, true):place(0)
		s:set(K.GLASS .. art)
		rawset(owner, key, s)
	end
	return s
end

-- A row's flat tint (`r.bg`) becomes a soft rounded pill on glass: K.wash(r, skin, colour, alpha, gap).
function K.wash(r, skin, c, a, gap, rise)
	local gp = rawget(r, "gp")
	if not K.glassy(skin) then
		if gp then gp:shown(false) end
		K.paint(r.bg, c, a)
		return false
	end
	r.bg:SetVertexColor(0, 0, 0, 0)
	gap = gap or 2
	K.glassPiece(r, "gp", "pill", 30, 8, "BACKGROUND", 1):margin(gap, rise or 1, gap, rise or 1):set(nil, c[1], c[2], c[3], a):shown(true)
	return true
end

-- A box you type in (`e.bg` its ground, `e.under` the line at its foot): only the line, lit while you type.
function K.field(e, skin)
	skin = skin or NR.skin()
	K.paint(e.bg, skin.line, 0)
	K.paint(e.under, e.focused and skin.accent or skin.line, e.focused and 1 or 0.2)
end

-- A bar you slide (sizes, Gear's weights): K.slideLook(s, skin, pg). `s.track`, `s.fill` and `s.thumb`:
-- a fine groove, its lit part growing brighter to a diamond you hold.
function K.slideLook(s, skin)
	K.paint(s.track, skin.line, 0.13)
	NR.dusk.fade(s.fill, "HORIZONTAL", skin.deep, 0.9, skin.warm, 1)
	local th = rawget(s, "thumb")
	if th then NR.dusk.shape(th, "gem", 15) K.paint(th, skin.text) end
end

-- Rounds the corners of a square picture on glass: four small pieces in the colour of what lies
-- behind it cover its corners (a picture cannot be cut round itself). `which` is "all", "top" or
-- "bottom"; `r` the corner's size; `c` the colour behind (the window's ground if left out).
function K.cut(owner, key, skin, r, which, c)
	local n = rawget(owner, key)
	if not K.glassy(skin) then
		if n then for i = 1, 4 do n[i]:Hide() end end
		return false
	end
	if not n then
		n = {}
		for i, at in ipairs(NOTCH) do
			local t = owner:CreateTexture(nil, "OVERLAY", nil, 7)
			t:SetTexture(K.GLASS .. "notch")
			t:SetTexCoord(at[2], at[3], at[4], at[5])
			t:SetPoint(at[1])
			n[i] = t
		end
		rawset(owner, key, n)
	end
	c = c or skin.bg
	for i = 1, 4 do
		local on = which == nil or which == "all" or (which == "top" and i <= 2) or (which == "bottom" and i > 2)
		n[i]:SetSize(r, r)
		n[i]:SetVertexColor(c[1], c[2], c[3], 1)
		n[i]:SetShown(on)
	end
	return true
end

-- Dresses a window: its body, its edge, the shadow behind it.
function K.frame(frame, skin) NR.dusk.card(frame, skin, 11) end
function K.surface() end           -- (a window's ground is part of its body now; kept for whoever asks)
function K.border() end
