-- Scene.lua: the hall itself, by night and by day: the painting, the fire, its light on everything, embers, candles, the moving
-- cloth, the dark behind an open paper, the papers' own pictures (P.paper), and how papers come, move up and go (P.cast, P.enter).
-- Everything pinned to the painting is given in the painting's own units, 1010 wide and 640 high, x to the right, y down, whatever
-- the window's size. The left banner hangs at 28, 56 (154 x 284), the fire burns at 40, 411 (124 x 139), the shelf over it is about 215 to 362 down.
--   P.scene.at(region, x, y, w, h)      pins it there and keeps it there when the window changes. No w and h: it keeps its own size
--   P.scene.layer(name) -> frame        "wall": what hangs or stands on the wall, the firelight falls on it. "light": the light itself. "front": before both
--   P.scene.k                           how many book units one of the painting's units is just now
--   P.scene.dim(on, now)                the soft dark behind an open paper; the fire stays bright in it. It turns round from wherever it is. now: at once
--   P.scene.under(f)                    f is what stands under the board: it goes as the dark comes, and comes back with the light
--   P.scene.dark -> the button that is the dark: a click beside the paper
--   P.cast(parent, make, grid) -> c     papers that keep to their errand while others come and go. grid: they hang in rows, not in one column
--                                       c:start(live, turning)  c:get(key) -> paper, new  c:put(key, paper, new, x, y, i)  c:finish(all), all = { [key] = true } of every page
--                                       live: the player is looking, so a new one flutters in, one that is gone falls, the others move up
--                                       turning: another page of the same list, so the old papers go out under the new ones
--                                       c:lay() once parent has another level: the papers follow it
--                                       c:along(frame, from, to, fn(y, k))  after finish: a heading moves up together with them
--                                       c.land = key, before finish: this one flutters in even while the list opens
--                                       make() gives a Button with .paper (P.paper); .leaf counts 1, 2, 3 so that neighbours never look the same, .lean is its tilt
--   P.enter(frame, i)                   while a list opens: this one comes as the i-th. Else nothing happens
local NR = _G.EmbertraceGuildHost
if not NR or not NR.guild or not NR.guild.hall then return end
local U, K, D = NR.guild, NR.kit, NR.dusk
local P = U.hall
local S = { k = 1, x = 0, y = 0, up = false, deep = 0, below = false }
P.scene = S
local min, max, floor = math.min, math.max, math.floor
local W, H = 1010, 640
local ROUND, GLOW = D.ART .. "lamp", D.ART .. "glow"

-- ---------------------------------------------------------------- places
local pinned = {}
local function put(t, c)
	t:ClearAllPoints()
	t:SetPoint("TOPLEFT", S.page, "TOPLEFT", (c[1] - S.x) * S.k, -(c[2] - S.y) * S.k)
	if c[3] then t:SetSize(c[3] * S.k, c[4] * S.k) end
end
function S.at(t, x, y, w, h)
	local c = pinned[t] or {}
	c[1], c[2], c[3], c[4] = x, y, w, h
	pinned[t] = c
	put(t, c)
	return t
end
function S.layer(name) return S.frames[name] end

-- ---------------------------------------------------------------- building it: once, when the page is first opened
local cells = { rows = 4, cols = 8, n = 32 }
local function leafed(secs)
	return function(g)
		g:SetLooping("REPEAT")
		local leaf = g:CreateAnimation("FlipBook")
		leaf:SetFlipBookRows(cells.rows) leaf:SetFlipBookColumns(cells.cols) leaf:SetFlipBookFrames(cells.n) leaf:SetDuration(secs)
	end
end
local function breath(steps, secs)      -- through these strengths and back to the first
	return function(g)
		g:SetLooping("REPEAT")
		for i = 1, #steps do
			local a = g:CreateAnimation("Alpha")
			a:SetFromAlpha(steps[i]) a:SetToAlpha(steps[i % #steps + 1]) a:SetDuration(secs / #steps) a:SetOrder(i) a:SetSmoothing("IN_OUT")
		end
	end
end
local EMBERS = { { 84, 478, 3.36, 9, 5 }, { 102, 474, 2.24, -7, 4 }, { 114, 480, 6.72, 12, 5 }, { 95, 482, 4.48, -13, 3.5 }, { 72, 480, 5.6, 6, 3.5 } }      -- x, y, seconds, how far aside, how big
local WICKS = { { 231, 302, 44, 1.31 }, { 215, 319, 38, 1.73 }, { 204, 323, 34, 1.12 }, { 244, 124, 88, 2.9 }, { 864, 124, 88, 3.4 } }      -- three candles, two lanterns: x, y, how wide the light, seconds
local alive, night               -- the groups that play while we may move, and those of them that only the night has
function S.build(page)
	S.page = page
	local at = page:GetFrameLevel() or 2
	S.level, S.frames, alive, night = at, {}, {}, {}
	local pane = CreateFrame("Frame", nil, page)      -- (a smaller window cuts the painting: what is pinned to it is cut with it)
	pane:SetAllPoints()
	if pane.SetClipsChildren then pane:SetClipsChildren(true) end
	for name, up in pairs({ wall = 1, light = 2, front = 3 }) do
		local f = CreateFrame("Frame", nil, pane)
		f:SetAllPoints() f:SetFrameLevel(at + up)
		S.frames[name] = f
	end
	local wall, light = S.frames.wall, S.frames.light
	local function add(t, r, g, b, a) t:SetBlendMode("ADD") t:SetVertexColor(r, g, b) t:SetAlpha(a) return t end
	local function pic(f, file, sub, layer) return P.pic(f:CreateTexture(nil, layer or "ARTWORK", nil, sub), file) end
	local function play(t, build, dark) local g = K.anim(t, build) if g then alive[#alive + 1], night[g] = g, dark end end

	S.hall = wall:CreateTexture(nil, "BACKGROUND", nil, -8)
	S.hall:SetAllPoints()
	D.round(wall, S.hall, NR.book.RADIUS, "right")
	S.spine = K.flat(wall, "BACKGROUND", -7)      -- by day the wall has no dark to melt into: a post stands at the rail
	S.spine:SetPoint("TOPLEFT") S.spine:SetPoint("BOTTOMLEFT") S.spine:SetWidth(9)
	D.fade(S.spine, "HORIZONTAL", { 0.16, 0.08, 0.02 }, 0.55, { 0.16, 0.08, 0.02 }, 0)
	S.banners = { P.banner.hang(wall, "big", 28, 56), P.banner.hang(wall, "small", 871, 68) }
	S.pennants = { P.banner.hang(wall, "pennant", 331, 47), P.banner.hang(wall, "pennant", 745, 47) }

	-- the fire: a second, redder one behind it, and for both a still first picture. The game shows the whole sheet for one
	-- frame when a picture book starts, so the still ones only make way once the book leafs (S.flames)
	S.fire = { back = pic(light, P.ART .. "fire-b", 1), backStill = pic(light, P.ART .. "fire-b", 2), live = pic(light, P.ART .. "fire", 3), still = pic(light, P.ART .. "fire", 4) }
	for _, t in pairs(S.fire) do t:SetTexCoord(0.5 / 1024, 1 / 8 - 0.5 / 1024, 0.5 / 512, 1 / 4 - 0.5 / 512) S.at(t, 40.1, 410.8, 123.9, 139.4) end
	play(S.fire.back, leafed(3.36)) play(S.fire.live, leafed(2.24))
	S.lick = S.at(add(pic(light, ROUND, 5), 1, 0.52, 0.18, 0.7), 46, 511, 116, 24)
	S.log = S.at(pic(light, P.ART .. "front", 6), 30, 440, 170, 132)

	-- its light: over the whole wall, and once more where the window is too small to show the fire
	S.glow = add(pic(light, P.ART .. "glow", 0, "OVERLAY"), 1, 1, 1, 0.12)
	S.glow:SetAllPoints()
	D.round(light, S.glow, NR.book.RADIUS, "right")
	S.warm = S.at(add(pic(light, GLOW, 0, "OVERLAY"), 1, 0.45, 0.13, 0.26), -55, 110, 659, 593)
	play(S.glow, breath({ 0.12, 0.17, 0.13, 0.185, 0.14 }, 6.72), true) play(S.warm, breath({ 0.22, 0.27, 0.23, 0.29, 0.245 }, 6.72), true)
	S.wicks = {}
	for i, w in ipairs(WICKS) do
		local t = S.at(add(pic(light, GLOW, 1, "OVERLAY"), 1, 0.62, 0.24, 0.16), w[1] - w[3] / 2, w[2] - w[3] / 2, w[3], w[3])
		play(t, breath({ 0.16, 0.22, 0.15, 0.2, 0.13, 0.19 }, w[4]), true)
		S.wicks[i] = t
	end
	S.embers = {}
	for i, e in ipairs(EMBERS) do
		local t = S.at(add(pic(light, ROUND, 7), 1, 0.66, 0.28, 0), e[1] - e[5] / 2, e[2], e[5], e[5])
		play(t, function(g)
			g:SetLooping("REPEAT")
			local up = g:CreateAnimation("Translation")
			up:SetOffset(e[4] * S.k, 74 * S.k) up:SetDuration(e[3])
			for n, a in ipairs({ { 0, 0.95, 0.15 }, { 0.95, 0.55, 0.55 }, { 0.55, 0, 0.3 } }) do
				local al = g:CreateAnimation("Alpha")
				al:SetFromAlpha(a[1]) al:SetToAlpha(a[2]) al:SetDuration(a[3] * e[3]) al:SetStartDelay((n == 1 and 0 or n == 2 and 0.15 or 0.7) * e[3])
			end
			t.up = up
		end)
		S.embers[i] = t
	end

	-- the dark behind an open paper: thin in the middle, deep at the edges
	local dark = CreateFrame("Button", nil, page)
	dark:SetAllPoints() dark:SetFrameLevel(at + 16) dark:Hide()
	local all, left, right = K.flat(dark, "BACKGROUND", 1), K.flat(dark, "BACKGROUND", 2), K.flat(dark, "BACKGROUND", 2)
	all:SetAllPoints() K.paint(all, { 0.09, 0.04, 0.016 }, 0.46)
	left:SetPoint("TOPLEFT") left:SetPoint("BOTTOMRIGHT", dark, "BOTTOM") right:SetPoint("TOPLEFT", dark, "TOP") right:SetPoint("BOTTOMRIGHT")
	D.fade(left, "HORIZONTAL", { 0.08, 0.035, 0.016 }, 0.42, { 0.08, 0.035, 0.016 }, 0) D.fade(right, "HORIZONTAL", { 0.08, 0.035, 0.016 }, 0, { 0.08, 0.035, 0.016 }, 0.42)
	D.round(dark, all, NR.book.RADIUS, "right") D.round(dark, right, NR.book.RADIUS, "right")
	S.dark = dark

	-- what moves: the picture book, the light and the embers by themselves, the cloth by one clock, twenty times a second
	local clock = CreateFrame("Frame", nil, light)
	clock:Hide()
	S.t = 0
	local since = 0
	clock:SetScript("OnUpdate", NR.timed(function(_, dt)
		since = since + min(dt or 0.016, 0.1)
		if since < 0.05 then return end
		S.t = (S.t + since * 16 / 6.72) % 16
		since = 0
		S.sway()
	end, "GuildHall cloth"))
	S.clock = clock
	local go = 0
	S.ask = K.alive(light, function(on)
		S.moves, go = on, go + 1
		local mine = go
		for _, g in ipairs(alive) do if on and not (P.day and night[g]) then g:Play() else g:Stop() end end
		clock:SetShown(on and S.near and true or false)
		if on then C_Timer.After(0.05, NR.timed(function() if mine == go then S.flames(true) end end, "GuildHall fire")) else S.flames(false) end
	end)
	S.look(false)
end
function S.sway()
	S.banners[1]:moment(S.t) S.banners[2]:moment((S.t + 6) % 16)
end
function S.flames(leaf)            -- the leafing fire, or its first picture
	local f = S.fire
	f.live:SetAlpha(leaf and 1 or 0) f.still:SetAlpha(leaf and 0 or 1) f.back:SetAlpha(leaf and 0.85 or 0) f.backStill:SetAlpha(leaf and 0 or 0.85)
end
function S.look(day)              -- night or day; the other picture is let go
	P.pic(S.hall, P.ART .. (day and "day" or "hall"))
	S.spine:SetShown(day)
	for _, t in pairs(S.fire) do local k = day and 0.88 or 1 t:SetVertexColor(k, k, k) end
	for _, list in ipairs({ S.banners, S.pennants }) do for _, b in ipairs(list) do b:colour() end end
	S.glow:SetAlpha(day and 0.06 or 0.14) S.warm:SetAlpha(day and 0.12 or 0.25) S.lick:SetAlpha(day and 0.5 or 0.7)
	for _, t in ipairs(S.wicks) do t:SetAlpha(day and 0.05 or 0.17) end
	S.ask()
end
function S.dim(on, now)
	local dark, from, to = S.dark, S.deep, on and 1 or 0
	dark:EnableMouse(on)
	if on then dark:Show() S.frames.light:SetFrameLevel(S.level + 17) end
	P.run(dark, (now or not dark:IsShown()) and 0 or 0.14, function(k)
		S.deep = to + (from - to) * (1 - k) * (1 - k)
		dark:SetAlpha(S.deep)
		local c = 1 - 0.38 * S.deep      -- (the log lies before the dark, so it goes dark by itself)
		S.log:SetVertexColor(c, c, c)
		if S.below then S.below:SetAlpha(1 - S.deep) end
	end, function() if not on then dark:Hide() S.frames.light:SetFrameLevel(S.level + 2) end end)      -- (the fire stays before the dark until that is gone)
end
function S.under(f) S.below = f or false if f then f:SetAlpha(1 - S.deep) end end
-- All of the painting, as large as the page (S.whole gives the book the size for it). Smaller than S.LEAST three notes wouldn't go side by
-- side on the board any more: there the window looks at the middle of the beam and the board instead. Cut, never stretched.
S.LEAST = 0.911
function S.whole(w, h, maxW, maxH, least)      -- a page about as large as this one, in the painting's own shape. nil: too small for all of it
	local function high(wide) return floor(wide * H / W + 0.5) end
	if w <= maxW and h <= maxH and h == high(w) and w / W >= (least or S.LEAST) then return w, h end
	local k = min(max((w + h) / (W + H), least or 0), maxW / W, maxH / H)
	if k < S.LEAST then return nil end
	w = 2 * floor(W * k / 2 + 0.5)
	if w > maxW or high(w) > maxH then w = w - 2 end
	return w, high(w)
end
function S.layout(w, h)
	local k = max(w / W, h / H)
	if k < 1 and min(w / W, h / H) < S.LEAST - 0.005 then k = 1 end
	S.k, S.x, S.y = k, max(0, min(W - w / k, 550 - w / k / 2)), min(27, max(0, H - h / k))
	S.hall:SetTexCoord(S.x / W, (S.x + w / k) / W, S.y / H, (S.y + h / k) / H)
	S.glow:SetTexCoord(S.x / W, (S.x + w / k) / W, S.y / H, (S.y + h / k) / H)
	for t, c in pairs(pinned) do put(t, c) end
	S.near = S.x < 100                -- are the fire and the left banner in the picture, and not half of them? If not, two pennants hang from the beam
	S.banners[1]:shown(S.near) S.banners[2]:shown(S.x + w / k > 985)
	for _, b in ipairs(S.pennants) do b:shown(not S.near) end
	for i, t in ipairs(S.embers) do if t.up then t.up:SetOffset(EMBERS[i][4] * k, 74 * k) end end
	S.warm:SetShown(not S.near)
	S.clock:SetShown(S.moves and S.near and true or false)
	S.sway()
end

-- ---------------------------------------------------------------- papers. kind = { file, across, down, first cell, how many, its w, its h, the file's pixels }
local CLEAR = 22          -- points of clear round every paper, for its shadow
local NOTES, SMALL, SLIPS = P.ART .. "notes", P.ART .. "small", P.ART .. "slips"
local PAPER = {
	note = { NOTES, 3, 3, 0, 6, 172, 190, 1024, 1024 }, hunt = { NOTES, 3, 3, 6, 1, 172, 190, 1024, 1024 }, trace = { NOTES, 3, 3, 7, 2, 172, 190, 1024, 1024 },
	small = { SMALL, 4, 1, 0, 3, 158, 116, 1024, 256 }, smallhunt = { SMALL, 4, 1, 3, 1, 158, 116, 1024, 256 }, slip = { SLIPS, 1, 4, 0, 4, 556, 66, 1024, 512 },
	sheet = { P.ART .. "sheet", 1, 1, 0, 1, 572, 470, 1024, 1024 }, ["sheet-s"] = { P.ART .. "sheet-s", 1, 1, 0, 1, 524, 360, 1024, 512 } }
P.PAPER = {}
for kind, p in pairs(PAPER) do P.PAPER[kind] = { p[6], p[7] } end
function P.paper(parent, kind, index)
	local t = parent:CreateTexture(nil, "BACKGROUND", nil, -6)
	local w, h, mx, my, lean = 0, 0, 0, 0, 0
	function t:lay(to, tall)
		local p = PAPER[kind]
		w, h = to or p[6], tall or p[7]
		mx, my = CLEAR * w / p[6], CLEAR * h / p[7]
		self:ClearAllPoints()
		self:SetPoint("TOPLEFT", parent, "TOPLEFT", -mx, my) self:SetSize(w + 2 * mx, h + 2 * my)
		self:tilt(lean)
	end
	function t:turn(k, n)
		kind = k or kind
		local p = PAPER[kind]
		local i = p[4] + ((n or 1) - 1) % p[5]
		local c, r, u, v = i % p[2], floor(i / p[2]), 0.5 / p[8], 0.5 / p[9]
		P.pic(self, p[1])
		self:SetTexCoord(c / p[2] + u, (c + 1) / p[2] - u, r / p[3] + v, (r + 1) / p[3] - v)
	end
	function t:tilt(degrees) lean = degrees or 0 P.turn(self, math.rad(lean), 0, 0, w + 2 * mx, h + 2 * my) end
	function t:light(k) K.paint(self, { k, k, k }) end
	t:turn(kind, index)
	t:lay()
	return t
end

-- ---------------------------------------------------------------- papers that come, move up and go
-- Never two papers through each other: first one falls (it lies before the rest), then the others close up, then a new one comes
-- down on the free place. One that changes its row goes out here and comes up there. Whatever turns round does so from where it is.
local function set(n, x, y, turn, a)
	n.isX, n.isY, n.turned = x, y, turn
	n:ClearAllPoints()
	n:SetPoint("TOPLEFT", n.over, "TOPLEFT", P.snap(x, n), -P.snap(y, n))
	n.paper:tilt(n.lean + turn)
	n:SetAlpha(a)
end
local function level(n, up) n.high = up or n.high or 1 n:SetFrameLevel((n.over:GetFrameLevel() or 7) + n.high) end      -- leaving under the next page -2, at rest 1, falling 4, coming down 7
local function part(t, from, secs) local k = (t - from) / secs return k > 0.999 and 1 or max(0, k) end
local function ease(k) return 1 - (1 - k) * (1 - k) end
local function back(t, free) local k = part(t, free, 0.24) return 1 - k * k * (3 - 2 * k) end      -- how much of the way up is still to go: slow at first, for what lay there is just going
local function play(n, all, fn, done) P.run(n, all, function(k) fn(k * all) end, done) end      -- as P.run, told the seconds
-- One after another while a view opens. By P.run, so that a second quick turn takes over from the first and nothing goes out again.
function P.enter(f, i)
	local a = P.arriving
	if not a or not P.moving() then return end
	local wait, secs = a[1] + min(8, i - 1) * a[2], a[3]
	play(f, wait + secs, function(t) f:SetAlpha(ease(part(t, wait, secs))) end)
end
local MOVE = {}
function MOVE.enter(c, n, x, y)
	P.run(n, 0, function() set(n, x, y, 0, 1) end)
	P.enter(n, n.nth)
end
function MOVE.land(c, n, x, y, wait)          -- it comes down on the wall like a leaf
	level(n, 7)
	n.lands = true
	play(n, wait + 0.5, function(t)
		local k = part(t, wait, 0.5)
		local e = (1 - k) * (1 - k)
		set(n, x + 12 * e * math.sin(k * 7), y - 34 * e, (c.grid and 5 or 0.8) * e * math.sin(k * 7 + 1), min(1, k * 3))      -- (a long slip tilts less: its words stay level, and its ends must not leave them)
	end, function() c.landed(n) end)
end
function MOVE.slide(c, n, x, y, _, free)
	local ox, oy, turn, a = n.isX, n.isY, n.turned, n:GetAlpha()
	play(n, free + 0.24, function(t)
		local e = back(t, free)
		set(n, x + (ox - x) * e, y + (oy - y) * e, turn * e, 1 - (1 - a) * e)
	end, function() c.landed(n) end)
end
function MOVE.come(c, n, x, y, wait)
	play(n, wait + 0.2, function(t) set(n, x, y, 0, ease(part(t, wait, 0.2))) end)
end
function MOVE.hop(c, n, x, y, wait, free)
	local ox, oy, turn, a = n.isX, n.isY, n.turned, n:GetAlpha()
	play(n, wait + 0.2, function(t)
		if t < free then return set(n, ox, oy, turn, a * (1 - part(t, free - 0.1, 0.1))) end
		n.row = y
		set(n, x, y, 0, ease(part(t, wait, 0.2)))
	end, function() c.landed(n) end)
end
function P.cast(parent, make, grid)
	local c = { up = {}, spare = {}, known = {}, going = {}, live = false, turning = false, land = false, grid = grid or false, free = 0, calm = 0, thud = 0 }      -- free: when the places are empty, calm: when the others have moved up
	local function rest(n) c.going[n] = nil n:Hide() n:EnableMouse(true) c.spare[#c.spare + 1] = n end
	local function go(n, secs, fn)
		c.going[n] = GetTime() + secs + 0.25
		n:EnableMouse(false)
		P.run(n, secs, fn, function() if c.going[n] then rest(n) end end)
	end
	function c.landed(n)
		if not n.lands then return end
		n.lands = false
		level(n, 1)
		if n:IsVisible() and GetTime() - c.thud > 0.05 then c.thud = GetTime() P.sound("pin") end      -- (several at once are one sound)
	end
	function c:lay() for _, n in pairs(self.up) do level(n) end for n in pairs(self.going) do level(n) end end
	function c:along(f, from, to, fn)          -- after finish: something else (a heading) moves up together with the papers. fn(y, how much of the way is gone)
		if not self.live then return P.run(f, 0, function() fn(to, 1) end) end
		local free = max(0, self.free - GetTime())
		play(f, free + 0.24, function(t) local e = back(t, free) fn(to + (from - to) * e, 1 - e) end)
	end
	function c:start(live, turning)
		self.live, self.turning, self.seen = live and P.moving() and not P.arriving, turning and P.moving() or false, {}
		for n, till in pairs(self.going) do if not (self.live or self.turning) or GetTime() > till then rest(n) end end
	end
	function c:get(key)
		self.seen[key] = true
		local n = self.up[key]
		if n then return n, false end
		n = table.remove(self.spare)
		if not n then n = make(parent) n.over = parent end
		local worn, least = {}, 1
		for _, o in pairs(self.up) do worn[o.leaf] = (worn[o.leaf] or 0) + 1 end
		for i = 2, 6 do if (worn[i] or 0) < (worn[least] or 0) then least = i end end
		n.leaf, n.lands, n.todo, self.up[key] = least, false, false, n
		n:Show()
		return n, true
	end
	function c:put(key, n, new, x, y, i)      -- only what it will do: finish sets them all going together
		local moved = new or n.atX ~= x or n.atY ~= y
		n.atX, n.atY, n.nth = x, y, i
		if P.moving() and key == self.land or self.live and moved and (new and not self.known[key] or n.lands and n:GetAlpha() < 0.05) then n.todo = "land"
		elseif P.arriving and P.moving() then n.todo = "enter"
		elseif not self.live and (moved or not P.moving()) then n.todo = "now"      -- (in Calm also what was still on its way)
		elseif not moved then return
		else n.todo = (new or n:GetAlpha() < 0.05) and "come" or grid and n.row ~= y and "hop" or "slide" end      -- (what nobody sees yet comes up in its new place)
	end
	function c:finish(all)
		local now, hop, shift, most = GetTime(), false, false, 0
		for key, n in pairs(self.up) do
			if not self.seen[key] then
				self.up[key] = nil
				local x, y, turn, a, side = n.isX, n.isY, n.turned, n:GetAlpha(), n.leaf % 2 == 0 and 1 or -1
				if self.turning then              -- it stays until the new one is over it, so the wall never goes dark between two pages
					level(n, -2)
					go(n, 0.13, function(k) n:SetAlpha(a * (1 - k * k)) end)
				elseif not self.live then rest(n)
				elseif all[key] then                -- over to the next page
					go(n, 0.1, function(k) set(n, x, y, turn, a * (1 - k)) end)
					self.free = max(self.free, now + 0.1)
				else
					level(n, 4)
					local drop, tip = grid and 60 or 26, grid and 9 or 1.2      -- (a long slip: see MOVE.land)
					go(n, 0.36, function(k) set(n, x + side * 10 * k, y + drop * k * k, turn + side * tip * k, a * (1 - k * k)) end)
					self.free = max(self.free, now + 0.3)
				end
			else
				hop, shift = hop or n.todo == "hop", shift or n.todo == "slide"
				if n.todo == "enter" then most = max(most, n.nth) end
			end
		end
		if hop then self.free = max(self.free, now + 0.1) end
		local free = max(0, self.free - now)
		if shift then self.calm = now + free + 0.2 elseif most > 0 then self.calm = now + P.arriving[1] + min(8, most - 1) * P.arriving[2] + P.arriving[3] end
		local wait = max(free, self.calm - now)
		for _, n in pairs(self.up) do
			local todo = n.todo
			if todo then
				n.todo = false
				if todo ~= "slide" and todo ~= "hop" then n.row, n.lands = n.atY, false level(n, 1) end
				if todo == "now" then P.run(n, 0, function() set(n, n.atX, n.atY, 0, 1) end) else MOVE[todo](self, n, n.atX, n.atY, wait, free) end
			end
		end
		self.known, self.land = all, false
	end
	return c
end
