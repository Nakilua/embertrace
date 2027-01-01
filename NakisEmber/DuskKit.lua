-- Embertrace: the shapes of the look (its colours are in Dusk.lua): the soft window, the lit button,
-- the switch with a diamond in it, the route's marks and its glowing line, and the picture of the place
-- you are in. All of it is our own drawing (tools/make_dusk.py), tinted here. Nothing runs per frame.

local _, NR = ...
if NR.twin then return end
local K, D = NR.kit, NR.dusk
local ART = K.ART .. "dusk-"
D.ART = ART

-- ---------------------------------------------------------------- the route's marks
-- One sheet, eight across and four down: the stop you are at, single shapes, the stops to come, extras.
local MARK = {}
for i, name in ipairs({ "pick", "hand", "fight", "take", "fly", "go", "done", "note", "rim", "gem", "open", "ring", "bead", "eye", "tick", "goal",
	"pick2", "hand2", "fight2", "take2", "fly2", "go2", "done2", "note2", "star", "arrow", "cross", "openstar" }) do
	local col, row = (i - 1) % 8, math.floor((i - 1) / 8)
	MARK[name] = { col / 8, (col + 1) / 8, row / 4, (row + 1) / 4 }
end
-- D.shape(texture, name, size): one shape off the sheet, `size` units square.
function D.shape(t, name, size)
	if size then t:SetSize(size, size) end
	size = size or t:GetWidth() or 16
	local c = MARK[name]
	t:SetTexture(ART .. (size <= 20 and "marks-s" or "marks"))
	t:SetTexCoord(c[1], c[2], c[3], c[4])
	return t
end
-- A pale page: the marks are filled in the theme's ink there, and what each one says lies over it in the
-- page's own light (its dark sign could not be read on it). `t.sign` lies on its mark and comes and goes with it.
local SIGN = { pick = 0, hand = 1, fight = 2, take = 3, fly = 4, done = 6, note = 7 }
local function over(t, on)
	local s = rawget(t, "sign")
	if not s then
		if not on then return end
		local layer, sub = t:GetDrawLayer()
		s = t:GetParent():CreateTexture(nil, layer or "ARTWORK", nil, math.min(7, (sub or 0) + 1))
		s:SetAllPoints(t)
		rawset(t, "sign", s)
		for _, f in ipairs({ "Show", "Hide", "SetShown" }) do
			local was = t[f]
			rawset(t, f, function(self, ...) was(self, ...) s:SetShown(rawget(s, "says") and self:IsShown() and true or false) end)
		end
		local was = t.SetAlpha
		rawset(t, "SetAlpha", function(self, a) was(self, a) s:SetAlpha(a) end)
	end
	rawset(s, "says", on and true or false)
	s:SetShown(on and t:IsShown() and true or false)
	return on and s or nil
end
local function signed(t, kind, skin, size)
	local s = over(t, skin.light and SIGN[kind])
	if not s then return end
	s:ClearAllPoints() s:SetAllPoints(t)
	s:SetTexture(ART .. (size <= 20 and "signs-s" or "signs"))
	s:SetTexCoord(SIGN[kind] / 8, (SIGN[kind] + 1) / 8, 0, 1)
	s:SetVertexColor(skin.sign[1], skin.sign[2], skin.sign[3], 1)
end
-- An open diamond, its heart the ground's own: dark on a dark theme, the page's on a pale one.
function D.hollow(t, skin, size)
	D.shape(t, skin.light and "gem" or "open", size)
	local s = over(t, skin.light)
	if not s then return end
	local inset = size * 0.2
	s:ClearAllPoints()
	s:SetPoint("TOPLEFT", t, "TOPLEFT", inset, -inset) s:SetPoint("BOTTOMRIGHT", t, "BOTTOMRIGHT", -inset, inset)
	D.shape(s, "gem")
	s:SetVertexColor(skin.ground[1], skin.ground[2], skin.ground[3], 1)
end
-- Puts away what lay over a mark that is something else now.
function D.plain(t) over(t, false) end
function D.mark(parent, name, size, layer, sub)
	return D.shape(parent:CreateTexture(nil, layer or "ARTWORK", nil, sub), name, size)
end
-- What a step asks, as the mark on the route says it: ! pick up, ? hand in, a cross to fight, a heart to
-- collect or use, a wing to fly, an open diamond to go somewhere.
function D.kindOf(step, act)
	local k = step and step.k
	if k == "accept" then return "pick" end
	if k == "turnin" then return "hand" end
	if k == "do" then return act == "Kill" and "fight" or "take" end
	if step and (step.fly or step.taxi) then return "fly" end
	return "go"
end
-- A stop to come, in its colour: the hand-ins green, the rest the route's fire.
function D.stop(t, kind, skin, size)
	size = size or 16
	if skin.light and kind == "go" then D.hollow(t, skin, size)      -- (open on every theme: somewhere to be, nothing to do yet)
	else
		D.shape(t, skin.light and kind or kind .. "2", size)
		signed(t, kind, skin, size)
	end
	local c = kind == "hand" and skin.hand or kind == "done" and skin.hand or (skin.own or skin).accent
	t:SetVertexColor(c[1], c[2], c[3], 1)
end
-- The stop you are at: a lit diamond, its bright edge, and the light it throws. host.lamp, host.gem, host.rim
function D.now(host, size)
	local n = { lamp = host:CreateTexture(nil, "BORDER", nil, 4), gem = host:CreateTexture(nil, "ARTWORK", nil, 3), rim = host:CreateTexture(nil, "ARTWORK", nil, 4) }
	n.lamp:SetTexture(ART .. "glow")
	n.lamp:SetSize(50, 50)
	n.lamp:SetPoint("CENTER", n.gem, "CENTER", 0, 0)
	n.rim:SetPoint("CENTER", n.gem, "CENTER", 0, 0)
	D.shape(n.gem, "take", size or 25)
	D.shape(n.rim, "rim", size or 25)
	function n:set(kind, skin, px)
		local z = px or size or 25
		local hand = kind == "hand" or kind == "done"
		D.shape(self.gem, kind, z) D.shape(self.rim, "rim", z)
		signed(self.gem, kind, skin, z)
		local c, l, e = hand and skin.handLit or (skin.own or skin).warm, hand and skin.hand or (skin.own or skin).accent, skin.text
		self.gem:SetVertexColor(c[1], c[2], c[3], 1)
		self.rim:SetVertexColor(e[1], e[2], e[3], 1)
		self.lamp:SetVertexColor(l[1], l[2], l[3], skin.light and 0.5 or 0.8)
	end
	function n:shown(on) for _, t in pairs({ self.lamp, self.gem, self.rim }) do t:SetShown(on and true or false) end end
	return n
end

-- ---------------------------------------------------------------- light
local function rgba(c, a) return CreateColor(c[1], c[2], c[3], a) end
-- A fade between two colours, or two strengths of one: "HORIZONTAL" from the left, "VERTICAL" from the foot.
function D.fade(t, dir, c1, a1, c2, a2)
	if t.SetGradient and CreateColor then
		t:SetVertexColor(1, 1, 1, 1)
		t:SetGradient(dir, rgba(c1, a1), rgba(c2, a2))
	else t:SetVertexColor(c1[1], c1[2], c1[3], (a1 + a2) / 2) end
end
-- The warm wash behind the thing that matters: an ellipse of light, `w` by `h`, from its left middle.
function D.lamp(parent, w, h, layer, sub)
	local t = parent:CreateTexture(nil, layer or "BORDER", nil, sub)
	t:SetTexture(ART .. "lamp")
	t:SetSize(w, h)
	return t
end
-- The picked row of any list, and the open tab: light from the left and a lit bar down its edge.
function D.lit(r, skin, on, hot, w)
	local l = rawget(r, "lit")
	if not (on or hot) and not l then return end
	if not l then
		l = { wash = K.flat(r, "BACKGROUND", 2), bar = K.flat(r, "ARTWORK", 2) }
		l.wash:SetPoint("TOPLEFT") l.wash:SetPoint("BOTTOMLEFT")
		l.bar:SetPoint("TOPLEFT", 0, -3) l.bar:SetPoint("BOTTOMLEFT", 0, 3)
		K.thin(l.bar, "w", 2)
		rawset(r, "lit", l)
	end
	l.wash:SetWidth(w or math.max(60, (r:GetWidth() or 0) > 0 and r:GetWidth() or 200))
	D.fade(l.wash, "HORIZONTAL", skin.accent, on and 0.26 or 0.1, skin.accent, 0)
	K.paint(l.bar, skin.accent, 1)
	l.wash:SetShown((on or hot) and true or false)
	l.bar:SetShown(on and true or false)
end
-- A rule that fades out to the right.
function D.rule(t, skin, a) D.fade(t, "HORIZONTAL", skin.line, a or 0.15, skin.line, 0) end

-- ---------------------------------------------------------------- the route's line
-- D.route(frame): the one glowing line everything hangs on, down the left of the card and of the lists.
--   line:lay(skin, x, top, foot, now)   from `top` to `foot` units down the frame, its middle at x; brightest
--                                       at `now` (left out: one quiet stretch), green where you have been
--   line:shown(false)
--   `out`: nothing waits at its foot, so there it fades away; `dim`: how strong it is, where a trail with a stem of its own grows over it (1)
-- Drawn as up to seven short fades, laid once when something moved; nothing runs.
function D.route(frame, layer, sub)
	local l = { parts = {} }
	for i = 1, 7 do
		local t = K.flat(frame, layer or "BORDER", sub or 3)
		K.thin(t, "w", 2)
		t:Hide()
		l.parts[i] = t
	end
	local at, col = {}, {}
	function l:lay(skin, x, top, foot, now, out, dim)
		local a, n = skin.accent, 0
		local function stop(y, c, al) n = n + 1 at[n] = y col[n] = { c[1], c[2], c[3], al } end
		if now then
			stop(math.min(top, now - 40), skin.hand, 0)
			stop(now - 34, skin.hand, 0.45)
			stop(now - 8, a, 1)
			stop(now, skin.lit, 1)
			stop(now + 30, skin.walk, 1)
			stop(now + 80, D.mix(skin.far, skin.walk, 0.2), 1)
			stop(math.max(foot, now + 81), skin.far, 1)
		else
			stop(top, a, 0.9)
			stop(foot, skin.far, 1)
		end
		if out and foot > (now or top) + 24 then          -- (its last stretch starts where it begins to fade)
			while n > 1 and at[n] > foot - 16 do n = n - 1 end
			local c = n > 0 and col[n] or skin.far
			stop(foot - 16, now and foot - 16 < now + 80 and skin.walk or c, 1) stop(foot, skin.far, 0)
		end
		for i, t in ipairs(self.parts) do
			local y1, y2 = at[i], at[i + 1]
			if i < n and y2 > top and y1 < foot and y2 > y1 then
				local function mid(y)
					local k = (y - y1) / (y2 - y1)
					return D.mix(col[i], col[i + 1], k), col[i][4] + (col[i + 1][4] - col[i][4]) * k
				end
				local s, e = math.max(y1, top), math.min(y2, foot)
				local c1, a1 = mid(s)
				local c2, a2 = mid(e)
				t:ClearAllPoints()
				t:SetPoint("TOP", frame, "TOPLEFT", x, -s)
				t:SetHeight(math.max(0.1, e - s))
				D.fade(t, "VERTICAL", c2, a2 * (dim or 1), c1, a1 * (dim or 1))
				t:Show()
			else t:Hide() end
		end
	end
	function l:shown(on) if not on then for _, t in ipairs(self.parts) do t:Hide() end end end
	return l
end

-- D.garland(frame, still): what a worn trail grows along that line. Art/ember-trail-<key> holds its painting on the left
-- and the light on it on the right, each 32 of the card's units wide and 256 long: 16 links of 16, one going on into the
-- next. g:lay(look, pale, x, nodes, unit): `nodes` are the diamonds on it from the top, y and half height by turns; whole
-- links lie between them, never cut, drawn out or in a little so that they reach from one to the other. look nil: none.
-- A look of one piece (look.whole: the dragon, the last LONG links of its picture) lies in the longest stretch instead,
-- its head by the next diamond, a little smaller where there is less room, and the line stays bare elsewhere; where no
-- stretch has room for it, each gets its small flame (the first link).
-- A look that floats (look.float: the lanterns) has a soft band of light on its first eight links, and on links 8 to 10 one
-- lantern. A few of those climb the whole route, to its left and to its right.
-- The light wanders slowly down the route, link by link, and the lanterns drift up, come and go; the game's own animations do
-- that, and only while the frame is on the screen (K.alive). All holds still in Calm, with "Let things move" off, and when `still`.
local WHITE = { 1, 1, 1 }
-- How strong the route's line is under a worn trail (D.route's `dim`): hardly there where the trail has a stem of its own, or is a band of light.
function D.under(look) return look and (look.whole and 0.6 or look.float and 0.05 or 0.15) or nil end
local LONG = 7
local REST, TURN = 0.4, 11          -- its strength at rest, and how many seconds from one light to the next
-- The lanterns by turns: how far from the line, how big, and how much above or below its own share of the way (so that they never look counted out).
local SKY = { { -10.6, 1, -0.1 }, { 11.2, 0.78, -0.45 }, { 10.6, 1, 0.1 }, { -11.2, 0.72, -0.1 }, { 11, 0.86, 0.2 }, { -10.8, 0.92, -0.2 }, { -11.2, 0.76, 0.25 }, { 11.2, 0.8, 0.05 } }
local GAP, CLIMB, EDGE, OUT = 32, 2.4, 8, 2          -- one for so much route; how fast they rise, in units a second; how long the way is on which they come, and go; how far they drift apart
function D.garland(frame, still)
	local g, lights, sky, on, lit, up, ask = {}, {}, {}, false, 0, 0, nil
	local function light(i)
		local t = lights[i]
		if not t then
			t = frame:CreateTexture(nil, "BORDER", nil, 6)
			t:SetBlendMode("ADD")
			lights[i] = t
			if not still then rawset(t, "wave", K.anim(t, function(a)
				local at = (i - 1) % 20 * 0.22
				a:SetLooping("REPEAT")
				local up, down = a:CreateAnimation("Alpha"), a:CreateAnimation("Alpha")
				up:SetOrder(1) up:SetFromAlpha(REST) up:SetToAlpha(1) up:SetStartDelay(at) up:SetDuration(0.8) up:SetSmoothing("IN_OUT")
				down:SetOrder(2) down:SetFromAlpha(1) down:SetToAlpha(REST) down:SetDuration(1.5) down:SetSmoothing("IN_OUT") down:SetEndDelay(TURN - 2.3 - at)
			end)) end
		end
		return t
	end
	local function lantern(i)          -- it sets out from where it rests: up and away, unseen back to the foot of its way, and up to there again
		local t = sky[i]
		if not t then
			t = frame:CreateTexture(nil, "BORDER", nil, 7)
			t:SetVertexColor(1, 1, 1, 1)
			t:SetSnapToPixelGrid(false) t:SetTexelSnappingBias(0)          -- (or so slow a drift goes by jerks)
			sky[i] = t
			local moves = {}
			rawset(t, "moves", moves)
			if not still then rawset(t, "wave", K.anim(t, function(a)
				a:SetLooping("REPEAT")
				for o = 1, 5 do
					local m, f = a:CreateAnimation("Translation"), o > 1 and o < 5 and a:CreateAnimation("Alpha")
					m:SetOrder(o)
					if f then f:SetOrder(o) f:SetFromAlpha(o == 2 and 1 or 0) f:SetToAlpha(o == 4 and 1 or 0) f:SetDuration(o == 3 and 0.3 or EDGE / CLIMB) f:SetSmoothing("IN_OUT") end
					moves[o] = m
				end
			end)) end
		end
		return t
	end
	local function wave(go)          -- all of them begin together, so that they stay one behind the other
		on = go
		for of, n in pairs({ [lights] = lit, [sky] = up }) do
			for i, t in ipairs(of) do
				local w = rawget(t, "wave")
				if w then w:Stop() if go and i <= n then w:Play() end end
			end
		end
	end
	if not still then ask = K.alive(frame, function(go) if go ~= on then wave(go) end end) end
	function g:lay(look, pale, x, nodes, unit)
		local got, n, at, had = 0, #nodes, 0, lit + up
		lit, up = 0, 0
		local art = look and K.ART .. "ember-trail-" .. look.key
		local c, px = pale and look and look.pale, K.px(frame)
		local function edge(y) return math.floor(y / px + 0.5) * px end          -- on a whole pixel: where two pieces meet there is never a gap
		local function put(t, from, k, y, long, side, ends, wide, a)          -- a: how strong (paint writes the alpha, so a light's rest is given here)
			t:SetTexture(art)
			t:SetTexCoord(side, side + 0.5, from / 16, (from + k) / 16)
			local tint = c or WHITE
			t:SetVertexColor(tint[1], tint[2], tint[3], a)
			if ends then D.fade(t, "VERTICAL", tint, 0, tint, a) end
			local top = edge(y)
			t:SetSize(wide or 32 * unit, edge(y + k * long) - top)
			t:ClearAllPoints()
			t:SetPoint("TOP", frame, "TOPLEFT", x, -top)
			t:Show()
		end
		local function lay(from, k, y, long, ends, wide)          -- k links from there on (ends: fading out); the light is laid link by link
			got = got + 1
			local t = self[got]
			if not t then t = frame:CreateTexture(nil, "BORDER", nil, 5) self[got] = t end
			put(t, from, k, y, long, 0, ends, wide, 1)
			for i = 0, pale and -1 or k - 1 do
				lit = lit + 1
				if look.float then put(light(lit), 12, 2, y + (i - 0.5) * long, long, 0.5, ends, wide, still and 0.7 or REST)          -- (two links long, swelling and fading: one goes over into the next)
				else put(light(lit), from + i, 1, y + i * long, long, 0.5, ends, wide, still and 0.7 or REST) end
			end
			return y + k * long
		end
		local function rise(a, b)          -- its lanterns: all of them climb the whole way, from the last diamond to the first, each already somewhere on it
			local far = b - a
			local many, edge = math.max(far > 30 * unit and 2 or 1, math.floor(far / GAP / unit + 0.5)), math.min(EDGE * unit, far / 4)
			for m = 1, many do
				up = up + 1
				local t, s = lantern(up), SKY[(up - 1) % #SKY + 1]
				local low = math.min(math.max(far * (1 - (m - 0.5 + s[3]) / many), edge), far - edge)          -- how much of its way lies below it
				t:SetTexture(art)
				t:SetTexCoord(0.0625, 0.4375, 0.515625, 0.609375)
				t:SetSize(14 * s[2] * unit, 14 * s[2] * unit)
				t:ClearAllPoints()
				t:SetPoint("CENTER", frame, "TOPLEFT", x + (s[1] + (s[1] > 0 and OUT or -OUT) * (low / far - 0.5)) * unit, low - b)
				t:Show()
				local way = math.floor(low * 10 + 0.5) + math.floor(far * 10 + 0.5) * 1e5
				if rawget(t, "way") ~= way then
					rawset(t, "way", way)
					for o, v in ipairs({ far - edge - low, edge, -far, edge, low - edge }) do
						local move = t.moves[o]
						if move then move:SetOffset((s[1] > 0 and OUT or -OUT) * unit * v / far, v) move:SetDuration(math.max(0, v / CLIMB / unit)) end
					end
				end
			end
		end
		local link, best, span, turn = 16 * unit, nil, 0, look and look.float and 8 or 16
		local in_ = look and look.float and 0 or 0.6          -- (the band of light goes on behind the diamonds)
		local function room(i) return nodes[i - 2] + nodes[i - 1] * in_, nodes[i] - nodes[i + 1] * in_ end
		if look and look.whole then
			for i = 3, n, 2 do
				local a, b = room(i)
				if b - a > span and b - a >= (still and 0.2 or 0.5) * LONG * link then best, span = i, b - a end
			end
		end
		for i = 3, look and n or 0, 2 do
			local a, b = room(i)
			local left = math.floor((b - a) / link + 0.5)
			if look.whole then
				if i == best then
					local long = math.min(link, (b - a) / LONG)
					lay(16 - LONG, LONG, b - LONG * long, long, false, 2 * long)
				elseif not best and b - a > 0.45 * link then lay(0, 1, (a + b - link) / 2, link) end
			elseif left < 2 then          -- room for one: it keeps its size, and its ends lie under the diamonds
				if b - a > 0.45 * link then
					if look.float then lay(at, 1, a, b - a) else lay(at, 1, (a + b - link) / 2, link) end          -- (a band of light has no size to keep: it fills the room, or it would end beside the diamonds)
					at = (at + 1) % turn
				end
			else
				local long, y = (b - a) / left, a
				while left > 0 do
					local k = math.min(left, turn - at)
					local out = nodes[i + 1] == 0          -- (nothing waits at its foot: there it fades away, as the line does)
					if out and left > 1 then k = math.min(k, left - 1) end
					y = lay(at, k, y, long, out and left == 1)
					at, left = (at + k) % turn, left - k
				end
			end
		end
		if look and look.float and n > 2 and nodes[n - 1] - nodes[1] > 0.45 * link then rise(nodes[1], nodes[n - 1]) end
		for i = got + 1, #self do self[i]:Hide() end
		for i = lit + 1, #lights do lights[i]:Hide() end
		for i = up + 1, #sky do sky[i]:Hide() end
		if lit + up ~= had and ask then on = nil ask() end
	end
	return g
end

-- D.bar(parent, height): a thin lit bar with a bead at its end. b:set(part 0-1, skin, from, to); from and to
-- are the fade's two colours (the route's fire if left out).
function D.bar(parent, height)
	local b = CreateFrame("Frame", nil, parent)
	b:SetHeight(height or 3)
	b.trough = K.flat(b, "BACKGROUND")
	b.trough:SetAllPoints()
	b.fill = K.flat(b, "BORDER")
	b.fill:SetPoint("TOPLEFT") b.fill:SetPoint("BOTTOMLEFT")
	b.bead = D.mark(b, "bead", math.max(9, (height or 3) * 3), "ARTWORK", 1)
	b.bead:SetPoint("CENTER", b.fill, "RIGHT", 0, 0)
	function b:set(part, skin, from, to)
		part = math.max(0, math.min(1, part or 0))
		local w = self:GetWidth() or 0
		K.paint(self.trough, skin.line, 0.14)
		self.fill:SetWidth(math.max(0.1, w * part))
		D.fade(self.fill, "HORIZONTAL", from or skin.deep, 1, to or skin.accent, 1)
		K.paint(self.bead, skin.lit)
		self.fill:SetShown(part > 0) self.bead:SetShown(part > 0)
	end
	return b
end

-- D.icon(parent, size): one of the game's own icons, its corners soft and a fine line round it.
--   i:set(texture, colour of the line or nil, skin)
function D.icon(parent, size)
	local i = CreateFrame("Frame", nil, parent)
	i:SetSize(size, size)
	i.pic = i:CreateTexture(nil, "ARTWORK")
	i.pic:SetAllPoints()
	i.pic:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	local r = math.max(3, math.min(7, size * 0.16))
	D.cut(i, i.pic, "cut-all")
	i.rim = K.slice(i, 64, 16, r, "OVERLAY", 1, true):place(0)
	function i:set(tex, c, skin)
		self.pic:SetTexture(tex or "Interface\\Icons\\INV_Misc_QuestionMark")
		c = c or skin.line
		self.rim:set(K.GLASS .. "tilerim", c[1], c[2], c[3], c == skin.line and 0.35 or 0.85)
	end
	return i
end

-- ---------------------------------------------------------------- pictures
-- The real places are pictures in an optional add-on (NakisEmber_Places, not part of this
-- download): "zone-<map>" the whole view, "card-<map>" the strip a card's head shows. Without it
-- the game's own picture of the zone lies there instead, warmed to the hour.
D.PLACES = "Interface\\AddOns\\NakisEmber_Places\\"
local HAVE = {}
for z in ("1413 1416 1417 1418 1419 1420 1421 1422 1423 1424 1425 1427 1428 1434 1435 1440 1441 1442 1443 1444 1445 1446 1447 1448 1449 1451 1452 2482 2521 2548 2652"):gmatch("%d+") do HAVE[tonumber(z)] = true end
-- The game's own picture of a zone, 256 x 128, asked for by its number (the file stays in the game): 1851000 and the
-- whole part here. Behind the point, first how far down it a strip looks (0 its top, 9 its foot), then how much dimmer
-- it is shown (0 to 9), so names and buttons stay easy to read; below nought, a dark one in its full light.
local SCENE = { [1411] = 76.3, [1412] = 83.5, [1413] = 84.33, [1417] = -92.0, [1418] = 93.1, [1419] = -94.1, [1420] = -89.5, [1421] = -86.5, [1422] = 112.33, [1423] = 100.64, [1424] = 80.51, [1425] = 103.42,
	[1426] = 75.5, [1427] = 105.31, [1428] = 95.2, [1429] = 68.03, [1430] = 98.5, [1431] = 98.5, [1432] = 81.43, [1433] = 85.41, [1434] = 104.42, [1435] = -108.1, [1436] = 91.51, [1437] = 113.4, [1438] = 88.5, [1439] = 74.92,
	[1440] = -70.6, [1441] = 110.01, [1442] = 107.4, [1443] = 97.6, [1444] = 102.85, [1445] = 99.0, [1446] = 109.3, [1447] = 71.71, [1448] = -101.0, [1449] = 111.6, [1450] = -126.3, [1451] = 106.92, [1452] = 114.94, [2482] = -126.3 }
-- and its paintings, where a zone has no such picture: file, then the part of it to look at (from the left, from the top, to the right), and how much blue is left in it
local PAINT = { [1416] = { 7963775, 0.12, 0.165, 0.97 }, [2521] = { 7950679, 0.12, 0.165, 0.97 } }
-- a zone the game has neither of: painted by us (tools/paint), 512 x 225 in a 512 x 256 file; how far down it a strip looks
local OURS = { [2548] = 0, [2652] = 0 }
-- a city shows the land it stands in
local LAND = { [1453] = 1429, [1454] = 1411, [1455] = 1426, [1456] = 1412, [1457] = 1438, [1458] = 1420 }
function D.landOf(map) return LAND[map or 0] or map end
local EAST, WEST = { 131839 }, { 131848 }
local places
function D.places()
	if places == nil then
		local X = C_AddOns or {}
		local ask = X.DoesAddOnExist or (X.GetAddOnInfo and function(n) return (select(5, X.GetAddOnInfo(n))) ~= "MISSING" end)
		places = ask and ask("NakisEmber_Places") and true or false
	end
	return places
end
-- D.crop(texture, w, h, pw, ph, fx, fy): shows the part of a pw x ph picture that fills w x h, aimed at (fx, fy)
function D.crop(t, w, h, pw, ph, fx, fy, tw, th)
	local k = math.max(w / pw, h / ph)
	local cw, ch = w / k, h / k
	local x, y = (pw - cw) * (fx or 0.5), (ph - ch) * (fy or 0.5)
	tw, th = tw or pw, th or ph
	t:SetTexCoord(x / tw, (x + cw) / tw, y / th, (y + ch) / th)
end
-- D.view(texture, map, w, h, strip): the place `map` (a uiMapID, or the name of one of our own pictures)
-- filling w x h; `strip` asks for the card's cut of it. fx, fy aim it when there is more than fits; `shade` (0 to 1) dims it.
-- Our pictures are 1024 x 450 in a 1024 x 512 file, the strips 512 x 164 in 512 x 256.
function D.view(t, map, w, h, strip, fx, fy, shade)
	shade = shade or 1
	map = D.landOf(map)
	local named = type(map) == "string"
	if D.places() and (named or HAVE[map]) then
		t:SetTexture(D.PLACES .. (named and map or (strip and "card-" or "zone-") .. map))
		if strip then D.crop(t, w, h, 512, 164, fx, fy, 512, 256) else D.crop(t, w, h, 1024, 450, fx, fy, 1024, 512) end
		t:SetVertexColor(shade, shade, shade, 1)
		return true
	end
	if named then map = nil end
	local n = SCENE[map or 0]
	if n then
		local r, g, b = 0.95, 0.85, 0.78
		if n < 0 then n, r, g, b = -n, 1, 0.98, 0.94 end
		local f = math.floor(n)
		local aim = math.floor((n - f) * 100 + 0.5)
		local k = (1 - aim % 10 * 0.05) * (shade < 1 and shade + 0.1 or 1)      -- (its own light is dimmer than ours)
		t:SetTexture(1851000 + f)
		-- (Azshara's right half is a mountain this game does not have yet)
		D.crop(t, w, h, map == 1447 and 150 or 256, 128, fx, math.floor(aim / 10) / 9, 256)
		t:SetVertexColor(r * k, g * k, b * k, 1)
		return true
	end
	if OURS[map or 0] then
		t:SetTexture(ART .. "place-" .. map)
		D.crop(t, w, h, 512, 225, fx, strip and OURS[map] or fy, 512, 256)
		t:SetVertexColor(shade, shade, shade, 1)
		return true
	end
	local info = map and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(map)
	local p = PAINT[map or 0] or (info and info.parentMapID == 1414 and WEST) or EAST
	t:SetTexture(p[1])
	-- the old paintings are 4 by 3, kept in a square file; the drawings are 16 by 9; both carry a band above and below
	local x0, y0, x1, wide = p[2] or 0.02, p[3] or 0.236, p[4] or 0.98, p[2] and 16 / 9 or 4 / 3
	local pw = (x1 - x0) * wide
	local ph = math.min(pw * h / w, 0.79 - y0)
	pw = ph * w / h
	local cx = (x0 + x1) / 2
	t:SetTexCoord(cx - pw / wide / 2, cx + pw / wide / 2, y0, y0 + ph)
	t:SetVertexColor(0.95 * shade, 0.8 * shade, (p[5] or 0.7) * shade, 1)
	return true
end
-- How light a place's picture is at the card's head, in tenths: behind the little buttons, then behind the place's name
-- (the lightest spot a letter wide; measured with tools/uishot/readable.py, kept true by test_readable.py). The card shades
-- it there only as much as its words need. A picture nobody measured counts as a light one.
local LIGHT = { [true] = "1411:95 1412:95 1413:96 1416:96 1417:96 1418:75 1419:96 1420:97 1421:95 1422:96 1423:96 1424:86 1425:86 1426:96 1427:95 1428:96 1429:75 1430:96 1431:96 1432:95 1433:63 1434:96 1435:96 1436:96 1437:73 1438:85 1439:95 1440:96 1441:96 1442:96 1443:76 1444:96 1445:86 1446:96 1447:97 1448:95 1449:97 1450:74 1451:96 1452:95 2482:76 2521:96 2548:86 2652:86 scarlet:75",
	[false] = "1411:95 1412:95 1413:85 1416:75 1417:97 1418:75 1419:64 1420:65 1421:96 1422:95 1423:64 1424:95 1425:95 1426:96 1427:63 1428:83 1429:75 1430:96 1431:96 1432:95 1433:63 1434:96 1435:54 1436:96 1437:73 1438:85 1439:95 1440:64 1441:64 1442:64 1443:85 1444:85 1445:96 1446:85 1447:75 1448:97 1449:75 1450:74 1451:74 1452:74 2482:74 2521:85 2548:85 2652:75" }
function D.light(map, strip)
	map = D.landOf(map)
	local a, b = LIGHT[D.places() and (not strip or type(map) == "string" or HAVE[map]) and true or false]:match(tostring(map) .. ":(%d)(%d)")
	return a and a ~= "9" and a / 10 or 1, (b or 7) / 10      -- (nine is nine and up)
end
-- A theme that brings a picture of its own (`scene`, laid out as the strips are) shows that behind the names, wherever you are.
function D.own(t, base, w, h, fx, fy)
	if not base.scene then return false end
	t:SetTexture(base.scene)
	D.crop(t, w, h, 512, 164, fx, fy, 512, 256)
	t:SetVertexColor(1, 1, 1, 1)
	return true
end
-- D.scene(frame, sub, r, which): the picture and the shade that melts it into the window, corners cut to `r`.
-- s:set(map, skin) for the place; s.side is the shade ("side": left and foot, "veil": a card's head).
function D.scene(frame, layer, sub, shade, r, which)
	local s = { pic = frame:CreateTexture(nil, layer or "BACKGROUND", nil, sub or -5) }
	s.shade = frame:CreateTexture(nil, layer or "BACKGROUND", nil, (sub or -5) + 1)
	s.shade:SetTexture(ART .. (shade or "side"))
	s.shade:SetPoint("TOPLEFT", s.pic) s.shade:SetPoint("BOTTOMRIGHT", s.pic, 0, -2)      -- a hair past its foot, so no bright row is left there
	if r then D.round(frame, s.pic, r, which) D.round(frame, s.shade, r, which) end
	function s:tint(c, a) self.shade:SetVertexColor(c[1], c[2], c[3], a or 1) end
	function s:shown(on)
		self.pic:SetShown(on and true or false) self.shade:SetShown(on and true or false)
		if on then return end
		self.key = nil
		if self.back then self.back:Hide() end
	end
	-- Another place (`key`): paint(pic) draws it, and it melts in over the one before, so no frame is ever empty. The
	-- two pictures take turns: s.pic is always the new one.
	function s:turn(key, paint)
		local old, was = self.pic, self.key
		self.key = key
		if was == nil or was == key or not old:IsVisible() or not NR.opt("motion") then
			local a = K.fadingNow(old) and old:GetAlpha() or 1
			paint(old)
			return old:SetAlpha(a)          -- (its colour writes its alpha too)
		end
		local new = self.back
		if not new then
			new = frame:CreateTexture(nil, layer or "BACKGROUND", nil, sub or -5)
			if r then D.round(frame, new, r, which) end
		end
		self.pic, self.back = new, old
		K.fade(old, 1, 1, 0)                 -- (picked faster than it melts: the one before is all there at once)
		old:SetDrawLayer(layer or "BACKGROUND", (sub or -5) - 1)
		new:SetDrawLayer(layer or "BACKGROUND", sub or -5)
		self.shade:ClearAllPoints()
		self.shade:SetPoint("TOPLEFT", new) self.shade:SetPoint("BOTTOMRIGHT", new, 0, -2)
		paint(new)
		new:Show()
		K.fade(new, 0, 1, 0.2, function() if self.back == old then old:Hide() end end)
	end
	return s
end

-- ---------------------------------------------------------------- windows
-- The body of a window: soft corners, the ground a shade darker at its foot, a fine light along its top
-- edge and a hair of it all round, and a shadow on the world behind.
function D.body(frame, skin, c1, c2)
	local g = rawget(frame, "glass")
	if not g then
		g = {}
		g.shadow = K.slice(frame, 128, 48, 28, "BACKGROUND", -8, true):place(16, nil, 0, -5)
		g.panel = K.slice(frame, 64, 24, 12, "BACKGROUND", -6, true):place(0)
		g.rim = K.slice(frame, 64, 24, 12, "BORDER", 7):place(0)
		rawset(frame, "glass", g)
	end
	c1, c2 = c1 or skin.bg, c2 or skin.bg2
	g.shadow:set(K.GLASS .. "shadow", 0, 0, 0, skin.light and 0.4 or 0.6):shown(true)
	local a = c1[4] or 1                      -- (a see-through theme lets the world in)
	g.panel:set(K.GLASS .. "panel", c1[1], c1[2], c1[3], a):shown(true)
	local p = g.panel.parts
	for i = 4, 6 do D.fade(p[i], "VERTICAL", c2, a, c1, a) end
	for i = 7, 9 do p[i]:SetVertexColor(c2[1], c2[2], c2[3], a) end
	local l = skin.rimInk or skin.line
	g.rim:set(K.GLASS .. "rim", l[1], l[2], l[3], skin.rimInk and 0.8 or 0.2):shown(true)
	local flat = rawget(frame, "bg")
	if flat and flat.SetVertexColor then flat:SetVertexColor(0, 0, 0, 0) end
	return g
end

-- The card's body. A plain theme's is the window above; a bound or a forged one keeps its own material:
-- its leather or its plate over the whole card, and its brass or steel drawn round the inside of the edge.
-- The small windows and the book wear the same, thinner (`thick`); the book keeps its own dark ground (`bare`).
D.FRAME = 15
function D.card(frame, skin, thick, bare, top, foot)
	local base = skin.base
	local c1, c2 = top or skin.bg, foot or skin.bg2
	-- glass lets the world through
	if skin.key == "glass" and not thick then c1, c2 = { c1[1], c1[2], c1[3], 0.72 }, c2 end
	local g = D.body(frame, skin, c1, c2)
	local b = rawget(frame, "bind")
	if skin.kind == "pln" then
		if b then b.fill:Hide() b.edge:shown(false) end
		return
	end
	if not b then
		b = { fill = frame:CreateTexture(nil, "BACKGROUND", nil, -6) }
		b.fill:SetPoint("TOPLEFT", 2, -2) b.fill:SetPoint("BOTTOMRIGHT", -2, 2)
		local host = frame
		if bare then                                       -- (the book's pane and its pictures reach the edge: the frame lies over them)
			host = CreateFrame("Frame", nil, frame)
			host:SetAllPoints()
			host:SetFrameLevel((frame:GetFrameLevel() or 1) + 60)
		end
		b.edge = K.slice(host, 128, 36, thick or D.FRAME, "BORDER", 7):place(0)
		rawset(frame, "bind", b)
	end
	g.panel:shown(bare or false) g.rim:shown(false)
	b.fill:SetShown(not bare)
	local t, al = base.tint or K.ONE, K.alloy(base)
	if not bare then
		K.tile(frame, b.fill, K.mat(base, base.cover or "leather"), 200, 200)
		local v = thick and 0.8 or 1                       -- (a small window is all words: its hide a shade darker)
		b.fill:SetVertexColor(t[1] * v, t[2] * v, t[3] * v, 1)
	end
	b.edge:set(K.mat(base, "frame"), al[1], al[2], al[3], 1):shown(true)
end

-- A map laid in tiles (K.chart): its upper right corner cut to the window's, on every tile it lays.
function D.clip(chart, r)
	local m = chart.CreateMaskTexture and chart:CreateMaskTexture(nil, "ARTWORK")
	if not m then return end
	m:SetTexture(ART .. "cut-tr", "CLAMP", "CLAMP")
	m:SetSize(r, r)
	m:SetPoint("TOPRIGHT", chart, "TOPRIGHT", 0, 0)
	rawset(chart, "cuts", { m })
end
-- Rounds the corners of a picture that reaches a window's own, `r` units: "top" the upper two, "right" and
-- "left" that side's. The game cannot round a picture, so each corner has a little mask that cuts it, and it
-- takes three of them on one picture and no more: for all four corners at once D.cut has one mask.
local CORNER = { tl = "TOPLEFT", tr = "TOPRIGHT", bl = "BOTTOMLEFT", br = "BOTTOMRIGHT" }
-- a picture takes so many masks and no more: one too many must never break a window
local function wear(tex, m) pcall(tex.AddMaskTexture, tex, m) end
local SIDES = { top = { "tl", "tr" }, right = { "tr", "br" }, left = { "tl", "bl" } }
function D.round(frame, tex, r, which)
	if not (frame.CreateMaskTexture and tex.AddMaskTexture) then return end
	for _, k in ipairs(SIDES[which or "top"]) do
		local m = frame:CreateMaskTexture(nil, "ARTWORK")
		if not m then return end
		m:SetTexture(ART .. "cut-" .. k, "CLAMP", "CLAMP")
		m:SetSize(r, r)
		m:SetPoint(CORNER[k], tex, CORNER[k], 0, 0)
		wear(tex, m)
	end
end
-- Cuts a picture to one of our shapes, the whole of it at once: "cut-all" soft corners for a square,
-- "cut-wide" for one about twice as wide as it is high, "melt-head", "melt-fly", "melt-next" the fades that let a picture run out into the card.
function D.cut(frame, tex, shape)
	local m = frame.CreateMaskTexture and tex.AddMaskTexture and frame:CreateMaskTexture(nil, "ARTWORK")
	if not m then return end
	m:SetTexture(ART .. shape, "CLAMP", "CLAMP")
	m:SetAllPoints(tex)
	wear(tex, m)
	return m
end
