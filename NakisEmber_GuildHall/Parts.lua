-- Parts.lua: everything small the guild hall is built from. U.hall = P, and every other file of the page starts from here.
-- Sizes are book units, money is copper, x goes right and y goes down where a call says x, y.
--
--   P.C.<name>                          the hall's inks. "title soft heard beam accent" lie on the wood: they cast a shadow and turn pale by day by themselves
--   P.word(parent, face, size, ink, justify, layer) -> words. face: head paper paper-sc paper-it plain bold. ink: a name in P.C or { r, g, b }.
--                                       SetText as ever: other alphabets get the game's own face. P.ink(fs, ink, alpha)
--   P.fit(fs, width, least) -> fits     a line that must stay one: half a size smaller until it fits, not under `least` (12)
--   P.button(parent, fn, o)             filled, the hall's red.   o = { big = true, w = fixed width, h = height, size = words, sound = name or false }
--   P.ghost(parent, fn, o)              an outline on paper       the same o
--   P.link(parent, fn, o)               underlined words          o = { size, face, ink }
--                                       all three: b:set(label, off, tip) -> b, as wide as its words. tip: words, or a function giving them. b.off
--   P.box(parent, o), P.area(parent, o) one line, several lines   o = { w, h, most = letters, hint = grey words while empty, size, typed = fn(text), enter = fn(text) }
--                                       f:get() f:put(text) f:say(hint) f:focus() f:letGo() f:lay(w, h, size)   f.left = "12 letters left", place it where you like (f.warn: only from so few on)
--   P.typing                            the edit box that has the keyboard just now, or nil
--   P.stepper(parent, o, told)          a number with two arrows   o = { lo, hi, step, coins = true, w }.  s:set(n, quiet) s:limits(lo, hi, step) s.v.  Shift: ten steps. An arrow held down runs on
--                                       A click on the number lets you type it: told(n, true). s.typing while you do, o.look() as it begins and ends. s:use(on) may it be changed
--   P.coins(parent, size, ink)          c:set(copper) -> width     every coin that isn't nought
--   P.icon(parent, size)                i:set(picture, quality)  i:about(item or nil) gives it the game's own item box
--   P.bar(parent, w)                    b:set(have, of)  b:lay(w)
--   P.trail(parent)                     t:set(S.steps(v), width) -> are the long words up?
--   P.seal(parent, size)                (Banner.lua) the guild's own wax, follows a new tabard by itself
--   P.stamp(parent, size)               (Banner.lua) s:set("Paid", new) -> width, height. new: it comes down with a small thud
--   P.paper(parent, kind, index)        (Scene.lua) a sheet under the whole of `parent`: note 1-6, hunt, trace 1-2, small 1-3, smallhunt, slip 1-4, sheet, sheet-s.
--                                       t:lay(w, h) t:turn(kind, index) t:tilt(degrees) t:light(0 to 1).  P.PAPER[kind] = { its own w, h }
--   P.plate(parent, corner, layer)      a rounded ground: p:set(ink, alpha, rim ink, rim alpha)       P.rule(parent, ink, alpha) a hairline: give it two sides
--   P.mark(parent, size, kind)          a diamond: "done" "now" "next"
--   P.moving() P.sound(name) P.snap(n, region)       may things move; a soft sound; whole screen pixels
--   P.run(owner, secs, fn(k), done)     k from 0 to 1 while `owner` is up; at once when nothing may move
--   P.pic(texture, file)                a big picture: let go when the page closes, back when it opens
local NR = _G.EmbertraceGuildHost
if not NR or not NR.guild then return end
local U, K, D = NR.guild, NR.kit, NR.dusk
local P = { boards = {}, sheets = {}, day = false, typing = false, arriving = false }
U.hall = P
P.ART = "Interface\\AddOns\\NakisEmber_GuildHall\\Art\\gh-"
local floor, max, min = math.floor, math.max, math.min

local function hex(s) return { tonumber(s:sub(1, 2), 16) / 255, tonumber(s:sub(3, 4), 16) / 255, tonumber(s:sub(5, 6), 16) / 255 } end
local C = {}
for name, s in pairs({ ink = "241305", ink2 = "2e1a09", rust = "4e1404", rustb = "8f2f12", line = "502e12", edge = "46240e", groove = "46260c", stamp = "5f1206",      -- on paper
	title = "ffcf98", soft = "ede3d6", heard = "e6d3ba", beam = "d9a662", accent = "f5943d",                                                                        -- on the wood
	btn = "a84314", hot = "cc541b", rim = "dea456", press = "fff0d8", off = "5b3a24", offInk = "dcc3a4", badge = "97370f", badgeInk = "ffe9cf",
	field = "fff6de", low = "6d2a10", high = "b54f18", now = "e07a2c", plate = "2a1509", plateRim = "7a4a22", plateInk = "ffe6c4", dark = "140903", cream = "fff3e4" }) do C[name] = hex(s) end
P.C = C
local WOOD = { title = hex("fff6e2"), soft = hex("fff6e2"), heard = hex("fff6e2"), beam = hex("fff0cc"), accent = hex("ffc98a") }      -- the same by day
local function tone(c) return type(c) == "table" and c or P.day and WOOD[c] or C[c] or C.ink end

-- ---------------------------------------------------------------- may it move, may it sound, whole pixels
function P.moving() return NR.opt("motion") and not NR.opt("quiet") and true or false end
local SOUND = { tap = { "IG_MAINMENU_OPTION_CHECKBOX_ON", 856 }, page = { "IG_ABILITY_PAGE_TURN", 836 }, open = { "IG_SPELLBOOK_OPEN", 829 }, shut = { "IG_SPELLBOOK_CLOSE", 830 },
	pin = { "IG_ABILITY_ICON_DROP", 838 }, stamp = { "IG_ABILITY_ICON_DROP", 838 }, coins = { "LOOT_WINDOW_COIN_SOUND", 120 } }
function P.sound(name)
	local s = SOUND[name]
	if s and NR.opt("sound") and not NR.opt("quiet") and PlaySound then pcall(PlaySound, SOUNDKIT and SOUNDKIT[s[1]] or s[2], "SFX") end
end
function P.snap(n, region) local px = K.px(region) return floor(n / px + 0.5) * px end
local snap = P.snap
function P.run(owner, secs, fn, done)
	local f = rawget(owner, "mover")
	if not P.moving() or secs <= 0 then
		if f then f:SetScript("OnUpdate", nil) end
		fn(1)
		return done and done()
	end
	if not f then f = CreateFrame("Frame", nil, owner) rawset(owner, "mover", f) end
	local at = 0
	fn(0)
	f:SetScript("OnUpdate", NR.timed(function(self, dt)
		at = min(1, at + min(dt or 0.016, 0.05) / secs)
		if at >= 1 then self:SetScript("OnUpdate", nil) end
		fn(at)
		if at >= 1 and done then done() end
	end))
	f:SetScript("OnHide", NR.timed(function(self) if self:GetScript("OnUpdate") then self:SetScript("OnUpdate", nil) fn(1) end end))
end
-- P.arriving = { first wait, step, how long one takes }, set by Page.lua while a view opens (P.enter, Scene.lua)

-- ---------------------------------------------------------------- big pictures: only in memory while the page is up
local held, away = {}, false
function P.pic(t, file)
	held[t] = file or nil
	if not away or not file then t:SetTexture(file) end
	return t
end
function P.letGo() away = true for t in pairs(held) do t:SetTexture(nil) end end
function P.takeUp() if away then away = false for t, file in pairs(held) do t:SetTexture(file) end end end

-- ---------------------------------------------------------------- words
local LATIN = { enUS = true, enGB = true, deDE = true, frFR = true, esES = true, esMX = true, itIT = true, ptBR = true }
local latin = LATIN[GetLocale and GetLocale() or "enUS"] or false
local J = "Interface\\AddOns\\NakisEmber_Fishing\\Fonts\\journal"
local FACE = { head = K.FONTS .. "marcellus.ttf", plain = K.FONTS .. "dusk.ttf", bold = K.FONTS .. "dusk-b.ttf", paper = J .. ".ttf", ["paper-sc"] = J .. "-sc.ttf", ["paper-it"] = J .. "-it.ttf" }
local OTHER = "[\206-\225\227-\244]"      -- how a letter begins that our faces don't have (a guildmate's name in Greek or Cyrillic)
local wood = setmetatable({}, { __mode = "k" })
local function dress(fs, size)
	local plain = not latin or fs.odd
	K.setFont(fs, plain and STANDARD_TEXT_FONT or FACE[fs.face] or FACE.plain, plain and size * 0.86 or size)
end
local function ink(fs, c, a)
	fs.tone, fs.strong = c, a or 1
	wood[fs] = type(c) == "string" and WOOD[c] and true or nil
	K.ink(fs, tone(c), a)
	if fs.SetShadowColor then
		if not wood[fs] then fs:SetShadowColor(0, 0, 0, 0) elseif P.day then fs:SetShadowColor(0.165, 0.063, 0.016, 0.95) else fs:SetShadowColor(0, 0, 0, 0.9) end
	end
end
P.ink = ink
function P.word(parent, face, size, c, justify, layer)
	local fs = parent:CreateFontString(nil, layer or "OVERLAY", "GameFontHighlightSmall")
	fs.face, fs.size0, fs.odd = face, size, false
	dress(fs, size)
	ink(fs, c or "ink")
	fs:SetJustifyH(justify or "LEFT")
	local put = fs.SetText
	function fs:SetText(s)
		local odd = type(s) == "string" and not U.dark(s) and s:find(OTHER) and true or false
		if odd ~= self.odd then self.odd = odd dress(self, self.size0) end
		put(self, s)
	end
	return fs
end
function P.size(fs, size) if fs.size0 ~= size then fs.size0 = size dress(fs, size) end end
local function wide(fs) return (fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth()) or fs:GetStringWidth() or 0 end
P.wide = wide
function P.fit(fs, width, least)
	local size = fs.size0
	dress(fs, size)
	while wide(fs) > width and size > (least or 12) do size = size - 0.5 dress(fs, size) end
	return wide(fs) <= width
end
function P.dress(day)                -- (Page.lua: the look changed)
	P.day = day and true or false
	for fs in pairs(wood) do ink(fs, fs.tone, fs.strong) end
end

-- ---------------------------------------------------------------- grounds, lines, diamonds
function P.plate(parent, corner, layer, sub)
	local p = {}
	local face = K.slice(parent, 64, 16, corner, layer or "BACKGROUND", sub or 1, true):place(0)
	local rim = K.slice(parent, 64, 16, corner, layer or "BACKGROUND", (sub or 1) + 1):place(0)
	face:set(K.GLASS .. "tile", 1, 1, 1, 1) rim:set(K.GLASS .. "tilerim", 1, 1, 1, 1)
	function p:set(c, a, r, ra)
		c, r = tone(c), tone(r or c)
		face:set(nil, c[1], c[2], c[3], a or 1) rim:set(nil, r[1], r[2], r[3], ra or 0)
	end
	return p
end
function P.rule(parent, c, a, layer)
	local t = K.flat(parent, layer or "ARTWORK")
	K.paint(t, tone(c or "line"), a or 0.55)
	K.thin(t, "h", 1)
	return t
end
-- the addon's diamond: done, where you are, still to come
function P.mark(parent, size, kind, layer)
	local m = { back = D.mark(parent, "gem", size * 1.42, layer or "ARTWORK", 1), top = D.mark(parent, "gem", size, layer or "ARTWORK", 2) }
	m.back:SetPoint("CENTER", m.top)
	function m:set(k)
		m.back:SetShown(k == "now")
		if k == "now" then K.paint(m.back, C.rust) end
		D.shape(m.top, k == "next" and "rim" or "gem", size) K.paint(m.top, k == "next" and C.ink2 or k == "now" and C.now or C.rustb)
	end
	function m:at(...) m.top:ClearAllPoints() m.top:SetPoint(...) end
	function m:shown(on) m.top:SetShown(on) if not on then m.back:Hide() end end
	m:set(kind or "done")
	return m
end

-- ---------------------------------------------------------------- what you press
local function pressed(parent, fn, o, h)
	local b = CreateFrame("Button", nil, parent)
	b.hot, b.down, b.off, b.about, b.fix, b.pad = false, false, false, false, o.w or false, o.pad or 14
	b:SetHeight(h)
	function b:set(label, off, tip)
		self.t:SetText(label)
		if self.fix then self:SetWidth(self.fix) P.fit(self.t, self.fix - 12, 11) else self:SetWidth(snap(max(24, wide(self.t) + 2 * self.pad), self)) end
		self.off, self.about = off and true or false, tip or false
		self:paint()
		return self
	end
	local function put(key, on) b[key] = on b.t:SetPoint("CENTER", 0, b.down and not b.off and -snap(1.2, b) or 0) b:paint() end
	b:SetScript("OnClick", NR.timed(function(self) if self.off then return end if o.sound ~= false then P.sound(o.sound or "tap") end fn(self) end, "GuildHall button"))
	b:SetScript("OnEnter", NR.timed(function(self)
		put("hot", true)
		local say = self.about
		if type(say) == "function" then say = say(self) end
		if say then K.tip(self, say) end
	end, "GuildHall button"))
	b:SetScript("OnLeave", NR.timed(function() b.down = false put("hot", false) NR.tips.leave() end, "GuildHall button"))
	b:SetScript("OnMouseDown", NR.timed(function() put("down", true) end, "GuildHall button"))
	b:SetScript("OnMouseUp", NR.timed(function() put("down", false) end, "GuildHall button"))
	b:SetScript("OnHide", NR.timed(function() b.down = false put("hot", false) end, "GuildHall button"))
	return b
end
local function capsule(b, h, art, sub) return K.capsule(b, h * 30 / 64, "BACKGROUND", sub):set(D.ART .. art) end
function P.button(parent, fn, o)
	o = o or {}
	local h = o.h or o.big and 38 or 32
	o.pad = o.pad or o.big and 28 or 20
	local b = pressed(parent, fn, o, h)
	b.shade = b:CreateTexture(nil, "BACKGROUND", nil, 1)
	b.shade:SetTexture(K.GLASS .. "shade")
	b.shade:SetPoint("TOPLEFT", -7, -h * 0.35) b.shade:SetPoint("BOTTOMRIGHT", 7, -8)
	b.face, b.rim = capsule(b, h, "btn", 2), capsule(b, h, "btnline", 3)
	b.t = P.word(b, "bold", o.size or o.big and 16 or 15, "press", "CENTER")
	b.t:SetPoint("CENTER")
	function b:paint()
		local c, k = self.off and C.off or self.hot and C.hot or C.btn, self.down and not self.off and 0.82 or 1
		self.shade:SetVertexColor(0.1, 0.04, 0.01, self.off and 0.2 or self.down and 0.4 or 0.6)
		self.face:set(nil, c[1] * k, c[2] * k, c[3] * k, 1)
		self.rim:set(nil, C.rim[1], C.rim[2], C.rim[3], self.off and 0.22 or self.hot and 0.8 or 0.55)
		ink(self.t, self.off and "offInk" or "press")
	end
	return b
end
function P.ghost(parent, fn, o)
	o = o or {}
	local h = o.h or 32
	local b = pressed(parent, fn, o, h)
	b.face, b.rim = capsule(b, h, "btn", 2), capsule(b, h, "btnline", 3)
	b.t = P.word(b, "plain", o.size or 15, "ink", "CENTER")
	b.t:SetPoint("CENTER")
	function b:paint()
		local lit = self.hot and not self.off
		local r = lit and C.rustb or C.edge
		self.face:set(nil, C.rustb[1], C.rustb[2], C.rustb[3], lit and (self.down and 0.24 or 0.13) or 0)
		self.rim:set(nil, r[1], r[2], r[3], self.off and 0.4 or 0.95)
		ink(self.t, "ink", self.off and 0.55 or 1)
	end
	return b
end
function P.link(parent, fn, o)
	o = o or {}
	local b = pressed(parent, fn, { pad = 0, sound = o.sound, w = o.w }, 20)
	b.t = P.word(b, o.face or "paper-it", o.size or 15.5, o.ink or "rust", "CENTER")
	b.t:SetPoint("CENTER")
	b.under = K.flat(b, "ARTWORK")
	b.under:SetPoint("TOPLEFT", b.t, "BOTTOMLEFT", 0, 0) b.under:SetPoint("TOPRIGHT", b.t, "BOTTOMRIGHT", 0, 0)
	K.thin(b.under, "h", 1)
	if b.SetHitRectInsets then b:SetHitRectInsets(-5, -5, -4, -5) end
	function b:paint()
		local c = self.hot and not self.off and (o.ink and "accent" or "rustb") or o.ink or "rust"
		ink(self.t, c, self.off and 0.55 or 1)
		K.paint(self.under, tone(c), self.off and 0 or self.hot and 1 or 0.7)
	end
	return b
end

-- ---------------------------------------------------------------- what you type in
local function letters(s) return select(2, s:gsub("[^\128-\191]", "")) end
local function field(parent, o, many)
	local f = CreateFrame("Button", nil, parent)      -- (the whole ground takes the click: the box itself is only as tall as its words)
	f.ground = P.plate(f, 6)
	local e = CreateFrame("EditBox", nil, f)
	f.e, f.warn, f.most = e, o.warn or false, o.most or 60
	e:SetAutoFocus(false)
	if many and e.SetMultiLine then e:SetMultiLine(true) end
	if e.SetMaxLetters then e:SetMaxLetters(f.most) end
	if e.SetHighlightColor then e:SetHighlightColor(0.56, 0.24, 0.07, 0.35) end
	if e.SetJustifyV then e:SetJustifyV(many and "TOP" or "MIDDLE") end
	e:SetFrameLevel((f:GetFrameLevel() or 1) + 1)
	e.face, e.odd, e.size0 = "paper", false, o.size or 17
	f.hint = P.word(f, "paper-it", o.size or 17, "ink2")
	f.hint:SetText(o.hint or "")
	if many then f.hint:SetJustifyV("TOP") else f.hint:SetWordWrap(false) end
	f.left = P.word(f, "paper-it", 14.5, "ink2", "RIGHT")
	local function paint() f.ground:set("field", f.lit and 0.6 or 0.42, f.lit and "rustb" or "edge", f.lit and 0.9 or 0.65) end
	local function look()
		local s = f:get()
		f.hint:SetShown(s == "")
		local n = f.most - letters(s)
		f.left:SetText(n == 1 and "1 letter left" or max(0, n) .. " letters left")
		f.left:SetShown(not f.warn or n <= f.warn)
	end
	function f:get() local s = e:GetText() return type(s) == "string" and s or "" end
	function f:put(s) e:SetText(s or "") look() end
	function f:say(s) f.hint:SetText(s or "") end
	function f:focus() e:SetFocus() end
	function f:letGo() e:ClearFocus() end
	function f:lay(w, h, size)
		self:SetSize(w, h)
		e.size0 = size or e.size0
		dress(e, e.size0) P.size(f.hint, e.size0)
		local x, y = many and 12 or 9, many and 8 or 0
		e:ClearAllPoints() f.hint:ClearAllPoints()
		if many then e:SetPoint("TOPLEFT", x, -y) e:SetSize(w - 2 * x, h - 2 * y) f.hint:SetPoint("TOPLEFT", x, -y) f.hint:SetPoint("TOPRIGHT", -x, -y)
		else e:SetPoint("LEFT", x, 0) e:SetSize(w - 2 * x, h) f.hint:SetPoint("LEFT", x, 0) f.hint:SetPoint("RIGHT", -x, 0) end
	end
	f.lit = false
	if e.SetTextColor then e:SetTextColor(C.ink[1], C.ink[2], C.ink[3]) end
	if e.SetShadowColor then e:SetShadowColor(0, 0, 0, 0) end
	f:SetScript("OnClick", NR.timed(function() e:SetFocus() end, "GuildHall box"))
	e:SetScript("OnTextChanged", NR.timed(function(_, user)
		local s = f:get()
		if s:find("[\r\n]") then return e:SetText((s:gsub("[\r\n]+", " "))) end      -- (pasted: one paragraph is all there is room for)
		local odd = s:find(OTHER) and true or false
		if odd ~= e.odd then e.odd = odd dress(e, e.size0) end
		look()
		if user and o.typed then o.typed(s) end
	end, "GuildHall box"))
	e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	e:SetScript("OnEnterPressed", NR.timed(function(self) self:ClearFocus() if o.enter then o.enter(f:get()) end end, "GuildHall box"))
	e:SetScript("OnEditFocusGained", NR.timed(function(self)
		if InCombatLockdown and InCombatLockdown() then return self:ClearFocus() end      -- (or your keys go into the box and you stand there)
		P.typing, f.lit = self, true
		paint()
		pcall(self.RegisterEvent, self, "GLOBAL_MOUSE_DOWN")
	end, "GuildHall box"))
	e:SetScript("OnEditFocusLost", NR.timed(function(self)
		if P.typing == self then P.typing, P.let = false, GetTime() end
		f.lit = false
		paint()
		if self.HighlightText then self:HighlightText(0, 0) end
		pcall(self.UnregisterEvent, self, "GLOBAL_MOUSE_DOWN")
	end, "GuildHall box"))
	e:SetScript("OnEvent", NR.timed(function(self) if not f:IsMouseOver() then self:ClearFocus() end end, "GuildHall box"))
	e:SetScript("OnHide", function(self) self:ClearFocus() end)
	paint()
	f:lay(o.w or 200, o.h or many and 58 or 34, o.size)
	look()
	return f
end
function P.box(parent, o) return field(parent, o, false) end
function P.area(parent, o) return field(parent, o, true) end
NR.on("PLAYER_REGEN_DISABLED", function() if P.typing then P.typing:ClearFocus() end end)

-- ---------------------------------------------------------------- money, and a number with two arrows
local COINS = { 237618, 237620, 237617 }      -- the game's own gold, silver and copper
function P.coins(parent, size, c)
	local f = CreateFrame("Frame", nil, parent)
	local part, coin = {}, floor(size * 0.8 + 0.5)
	f.v = 0
	f:SetSize(1, size * 1.2)
	function f:set(copper)
		copper = max(0, floor((copper or 0) + 0.5))
		self.v = copper
		local x, v = 0, { floor(copper / 10000), floor(copper / 100) % 100, copper % 100 }
		for i = 1, 3 do
			local p, on = part[i], v[i] > 0 or i == 3 and x == 0
			if on and not p then
				p = { P.word(self, "paper", size, c or "ink"), self:CreateTexture(nil, "ARTWORK") }
				p[2]:SetTexture(COINS[i]) p[2]:SetSize(coin, coin)
				part[i] = p
			end
			if p then p[1]:SetShown(on) p[2]:SetShown(on) end
			if on then
				p[1]:SetText(v[i])
				p[1]:SetPoint("LEFT", self, "LEFT", x, 0)
				x = snap(x + wide(p[1]) + size * 0.16, self)
				p[2]:SetPoint("LEFT", self, "LEFT", x, 0)
				x = x + coin + size * 0.3
			end
		end
		self:SetWidth(max(1, x - size * 0.3))
		return self:GetWidth()
	end
	function f:tint(to) c = to for i = 1, 3 do if part[i] then ink(part[i][1], to) end end end
	return f
end
local function whole(t)                -- "120" or "3,000". Anything else is no number
	t = t:gsub("%s+", "")
	t = t:gsub("^(%d%d?%d?)[,.](%d%d%d)$", "%1%2")
	return t:find("^%d+$") and tonumber(t) or nil
end
-- The number itself, typed: a click on it and it stands in a box, for coins the gold in one and the silver in the other, as in the game's own
-- windows. Enter or a click anywhere else takes it, held to the same limits. Escape, or anything that is no whole number, and the old one stays.
local function typeIn(s, o, ground)
	local hit, box = CreateFrame("Button", nil, s), nil
	hit:SetPoint("TOPLEFT") hit:SetPoint("BOTTOMRIGHT", -26, 0)
	s.hit, s.typing = hit, false
	local function look(on)
		s.typing = on
		ground:set("field", on and 0.6 or 0.42, on and "rustb" or "edge", on and 0.9 or 0.65)
		s.n:SetAlpha(on and 0 or 1)
		for _, b in ipairs(box) do b:SetShown(on) b.line:SetShown(on) if b.coin then b.coin:SetShown(on) end end
		if o.look then o.look() end
	end
	local function read()               -- the number in the box or boxes, nil: none, or nothing that was changed
		local all, words, new = 0, false, false
		for _, b in ipairs(box) do
			local t = b:GetText() or ""
			local n = whole(t)
			if not n and t:find("%S") then return nil end
			all, words, new = all + (n or 0) * b.worth, words or n ~= nil, new or t ~= b.was
		end
		return new and words and (all > 0 or s.lo == 0) and all or nil
	end
	function s:typed(drop)              -- that's it. drop: the old one stays
		if not s.typing then return end
		local v = not drop and read() or nil
		s.typing = false                   -- (letting go of the boxes comes back here)
		for _, b in ipairs(box) do b:ClearFocus() end
		look(false)
		if v then s:set(v, false, true) end
	end
	local function one(worth, x, w, coin)
		local e = CreateFrame("EditBox", nil, s)
		e.worth, e.face, e.odd, e.was = worth, "paper", false, ""
		e:SetAutoFocus(false)
		if e.SetMaxLetters then e:SetMaxLetters(coin and 4 or 7) end
		if e.SetAltArrowKeyMode then e:SetAltArrowKeyMode(false) end      -- (or the arrow keys walk you away)
		if e.SetHighlightColor then e:SetHighlightColor(0.56, 0.24, 0.07, 0.35) end
		if e.SetTextColor then e:SetTextColor(C.ink[1], C.ink[2], C.ink[3]) end
		if e.SetShadowColor then e:SetShadowColor(0, 0, 0, 0) end
		if e.SetJustifyH then e:SetJustifyH(coin and "RIGHT" or "LEFT") end
		dress(e, coin and 17 or 18)
		e:SetFrameLevel((hit:GetFrameLevel() or 1) + 1)
		e:SetPoint("LEFT", x, 0) e:SetSize(w, 26)
		e.line = K.flat(s, "ARTWORK")
		e.line:SetPoint("TOPLEFT", e, "BOTTOMLEFT", 0, 4) e.line:SetPoint("TOPRIGHT", e, "BOTTOMRIGHT", 0, 4)
		K.thin(e.line, "h", 1) K.paint(e.line, C.rustb, 0.6)
		if coin then
			e.coin = s:CreateTexture(nil, "ARTWORK")
			e.coin:SetTexture(coin) e.coin:SetSize(14, 14) e.coin:SetPoint("LEFT", e, "RIGHT", 2, 0)
		end
		e:SetScript("OnEscapePressed", NR.timed(function() s:typed(true) end, "GuildHall stepper"))
		e:SetScript("OnEnterPressed", NR.timed(function() s:typed() end, "GuildHall stepper"))
		e:SetScript("OnTabPressed", NR.timed(function(self)
			local to = box[self == box[1] and 2 or 1]
			if to and to ~= self then to:SetFocus() else s:typed() end
		end, "GuildHall stepper"))
		e:SetScript("OnEditFocusGained", NR.timed(function(self)
			P.typing = self
			if self.HighlightText then self:HighlightText() end
			pcall(self.RegisterEvent, self, "GLOBAL_MOUSE_DOWN")
		end, "GuildHall stepper"))
		e:SetScript("OnEditFocusLost", NR.timed(function(self)
			if P.typing == self then P.typing, P.let = false, GetTime() end
			if self.HighlightText then self:HighlightText(0, 0) end
			pcall(self.UnregisterEvent, self, "GLOBAL_MOUSE_DOWN")
			if not box[2] then return s:typed() end
			C_Timer.After(0, NR.timed(function() if P.typing ~= box[1] and P.typing ~= box[2] then s:typed() end end, "GuildHall stepper"))      -- (from the gold to the silver: still typing)
		end, "GuildHall stepper"))
		e:SetScript("OnEvent", NR.timed(function() if not hit:IsMouseOver() then s:typed() end end, "GuildHall stepper"))
		e:SetScript("OnHide", NR.timed(function() s:typed() end, "GuildHall stepper"))
		return e
	end
	hit:SetScript("OnClick", NR.timed(function()
		if s.typing or InCombatLockdown and InCombatLockdown() then return end      -- (in a fight your keys are yours)
		NR.tips.leave()
		box = box or o.coins and { one(10000, 10, 27, COINS[1]), one(100, 57, 20, COINS[2]) } or { one(1, 10, s:GetWidth() - 42) }
		look(true)
		local gold = floor(s.v / 10000)
		if o.coins then box[1].was, box[2].was = gold > 0 and tostring(gold) or "", tostring(floor(s.v / 100) % 100) else box[1].was = tostring(s.v) end
		for _, b in ipairs(box) do b:SetText(b.was) end
		box[(not box[2] or gold > 0) and 1 or 2]:SetFocus()
	end, "GuildHall stepper"))
	hit:SetScript("OnEnter", NR.timed(function(self) if not s.typing then K.tip(self, "Click to type it.") end end, "GuildHall stepper"))
	hit:SetScript("OnLeave", function() NR.tips.leave() end)
	function s:use(on)
		if not on then s:typed(true) end
		self:EnableMouse(on) hit:EnableMouse(on) self.more:SetShown(on) self.less:SetShown(on)
	end
end
function P.stepper(parent, o, told)
	local s = CreateFrame("Frame", nil, parent)
	s.lo, s.hi, s.step, s.v = o.lo or 1, o.hi or 200, o.step or 1, o.lo or 1
	s:SetSize(o.w or o.coins and 132 or 92, 34)
	local ground = P.plate(s, 6)
	ground:set("field", 0.42, "edge", 0.65)
	local n = o.coins and P.coins(s, 18) or P.word(s, "paper", 18, "ink")
	n:SetPoint("LEFT", 10, 0)
	s.n = n
	function s:set(v, quiet, typed)
		v = max(self.lo, min(self.hi, v or self.lo))
		if o.coins then v = floor(v / 100 + 0.5) * 100 end      -- (pay is whole silver)
		local new = v ~= self.v
		self.v = v
		if o.coins then n:set(v) else n:SetText(v) end
		self.more:SetAlpha(v >= self.hi and 0.35 or 1) self.less:SetAlpha(v <= self.lo and 0.35 or 1)
		if new and not quiet and told then told(v, typed) end
	end
	function s:limits(lo, hi, step) self.lo, self.hi, self.step = lo or self.lo, hi or self.hi, step or self.step self:set(self.v, true) end
	local function by(d, times)            -- times: from an arrow held down, 1 or 10, and without a sound. -> did it move?
		s:typed()                          -- (what you were typing counts first)
		local was = s.v
		s:set(was + d * s.step * (times == 10 and 10 or IsShiftKeyDown and IsShiftKeyDown() and 10 or 1))
		if s.v ~= was then if not times then P.sound("tap") end return true end
	end
	local function arrow(glyph, d, at)
		local b = CreateFrame("Button", nil, s)
		b:SetSize(26, 17) b:SetPoint(at, 0, 0)
		b.i = K.glyph(b, glyph, 13)
		b.i:SetPoint("CENTER", 0, d > 0 and -2 or 2)
		K.paint(b.i, C.rustb)
		local held, due, down = 0, 0, false     -- one step at once, after 0.35 s one every 0.08 s, after 1.5 s ten at a time
		local function stop(up) b:SetScript("OnUpdate", nil) down = up and down end
		local run = NR.timed(function(_, dt)
			held = held + (dt or 0.016)
			if held >= due then due = held + 0.08 if not by(d, held > 1.5 and 10 or 1) then stop(true) end end
		end, "GuildHall stepper")
		b:SetScript("OnMouseDown", NR.timed(function(_, key)
			if key and key ~= "LeftButton" then return end
			held, due, down = 0, 0.35, true if by(d) then b:SetScript("OnUpdate", run) end
		end, "GuildHall stepper"))
		b:SetScript("OnMouseUp", NR.timed(function() stop(true) end, "GuildHall stepper")) b:SetScript("OnHide", NR.timed(function() stop(false) end, "GuildHall stepper"))
		b:SetScript("OnClick", NR.timed(function() if not down then by(d) end down = false end, "GuildHall stepper"))      -- (the press has counted: only a click without a mouse steps here)
		b:SetScript("OnEnter", NR.timed(function(self) K.paint(self.i, C.hot) K.tip(self, "Hold it to go faster.") end, "GuildHall stepper"))
		b:SetScript("OnLeave", NR.timed(function(self) stop(false) K.paint(self.i, C.rustb) NR.tips.leave() end, "GuildHall stepper"))
		return b
	end
	s.more, s.less = arrow("fold", 1, "TOPRIGHT"), arrow("unfold", -1, "BOTTOMRIGHT")
	if s.EnableMouseWheel then s:EnableMouseWheel(true) end
	s:SetScript("OnMouseWheel", NR.timed(function(_, d) by(d > 0 and 1 or -1) end, "GuildHall stepper"))
	typeIn(s, o, ground)
	s:set(s.v, true)
	return s
end

-- ---------------------------------------------------------------- pictures of things, bars, the way
local BARE = { 0.19, 0.1, 0.04 }
function P.icon(parent, size)
	local i = D.icon(parent, size)
	local put = i.set
	i.item = false
	function i:set(tex, quality)
		local q = type(quality) == "number" and quality >= 2 and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
		put(self, tex, q and { q.r, q.g, q.b } or BARE, BARE)
	end
	function i:about(item)
		self.item = item or false
		self:EnableMouse(item and true or false)
	end
	i:SetScript("OnEnter", NR.timed(function(self) if self.item then NR.tips.item(self, self.item) end end, "GuildHall icon"))
	i:SetScript("OnLeave", NR.timed(function() NR.tips.leave() end, "GuildHall icon"))
	i:EnableMouse(false)
	return i
end
function P.bar(parent, w)
	local b = CreateFrame("Frame", nil, parent)
	b.part = 0
	local groove, fill = K.flat(b, "BACKGROUND"), K.flat(b, "ARTWORK")
	groove:SetAllPoints() K.paint(groove, C.groove, 0.32)
	fill:SetPoint("TOPLEFT") fill:SetPoint("BOTTOMLEFT")
	D.fade(fill, "HORIZONTAL", C.low, 1, C.high, 1)
	local gem = P.mark(b, 11, "now", "OVERLAY")
	gem:at("CENTER", fill, "RIGHT", 0, 0)
	function b:set(have, of)
		self.part = of and of > 0 and max(0, min(1, (have or 0) / of)) or 0
		fill:SetWidth(max(0.1, (self:GetWidth() or 0) * self.part))
		fill:SetShown(self.part > 0) gem:shown(self.part > 0)
		if self.part > 0 then gem:set("now") end
	end
	function b:lay(to) self:SetSize(to, 5) self:set(self.part, 1) end
	b:lay(w or 190)
	return b
end
function P.trail(parent)
	local t = CreateFrame("Frame", nil, parent)
	t.step, t.line = {}, {}
	for i = 1, 4 do
		t.step[i] = { P.mark(t, 11), P.word(t, "paper-it", 15.5, "ink2") }
		if i > 1 then t.line[i] = P.rule(t, "edge", 0.5) end
	end
	function t:set(steps, w)
		self:SetShown(steps ~= nil)
		if not steps then return end
		self:SetSize(w, 20)
		local all, long
		for which = 1, 2 do                -- the long words; where they don't fit, the short ones
			all = 0
			for i, s in ipairs(self.step) do s[2]:SetText(steps[i][which]) all = all + 20 + wide(s[2]) end
			long = which == 1
			if all + 3 * 30 <= w then break end
		end
		local gap, x = max(6, (w - all) / 3), 0
		for i, s in ipairs(self.step) do
			local k = steps[i][3]
			local line = self.line[i]
			if line then
				line:SetShown(gap >= 26)
				line:SetPoint("LEFT", self, "LEFT", snap(x - gap + 10, self), 0) line:SetWidth(max(1, gap - 20))
			end
			s[1]:set(k) s[1]:at("CENTER", self, "LEFT", snap(x + 5, self), 0)
			ink(s[2], k == "now" and "ink" or "ink2") s[2]:SetPoint("LEFT", self, "LEFT", snap(x + 19, self), 0)
			x = x + 20 + wide(s[2]) + gap
		end
		return long
	end
	return t
end

-- turns a picture by moving its corners: its middle is dx, dy (up) from the point everything turns round
function P.turn(t, a, dx, dy, w, h)
	if not t.SetVertexOffset then return end
	local cos, sin = math.cos(a), math.sin(a)
	for i = 1, 4 do
		local x, y = dx + (i > 2 and w or -w) / 2, dy + (i % 2 == 1 and h or -h) / 2
		t:SetVertexOffset(i, x * cos - y * sin - x, x * sin + y * cos - y)
	end
end
