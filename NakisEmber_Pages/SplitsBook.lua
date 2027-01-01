-- Embertrace Pages (loaded on demand): the Splits page, in three parts you turn between.
--
--   The climb    level 1 to the cap as one line of time played, up a mountain; how this level is going, in one
--                sentence; and where its time went
--   Every level  each level against your best, and where the time of the one you pick went (SplitsLists.lua)
--   Zones        how fast you were in each zone, against your own usual (SplitsLists.lua)
-- Built the first time the page is opened; only the part you look at is drawn; nothing runs while it is closed.

local NR = _G.EmbertracePagesHost
if not NR or not NR.book or not NR.splits then return end
local K, D, S, Book = NR.kit, NR.dusk, NR.splits, NR.book
local X = { view = "climb", live = {} }          -- what the three parts share
NR.splitsBook = X
local live = X.live                              -- what the live beat needs from the last full draw
local WHITE, PALE, GOLD = { 1, 1, 1 }, { 1, 0.97, 0.9 }, D.hex "ffd24a"

-- ---------------------------------------------------------------- words and figures
local function showIf(o, yes) if yes then o:Show() else o:Hide() end end
local function clamp(v, a, b) return math.max(a, math.min(b, v)) end
local function plural(n, word) return ("%d %s%s"):format(n, word, n == 1 and "" or "s") end
X.clamp, X.plural = clamp, plural
local function mins(m)
	if not m then return "..." end
	return S.long(math.floor(m + 0.5) * 60)
end
local function hourly(rate) return rate and NR.big(math.floor(rate / 100 + 0.5) * 100) or "..." end
-- A stretch of time said plainly: "32s", "4m 12s", "1h 02m".
local function span(secs)
	secs = math.floor(secs)
	if secs < 60 then return secs .. "s" end
	return S.clock(secs)
end
-- One of the six piles, short: "0m", "40s", "24m", "1h 20m".
local function short(secs)
	if secs < 1 then return "0m" end
	if secs < 60 then return math.floor(secs) .. "s" end
	return S.long(secs)
end
X.span, X.short, X.hourly, X.mins = span, short, hourly, mins

-- Words set at a size of their own (a change of look sets every word back to its role's).
local function sized(fs, size)
	if rawget(fs, "askSize") ~= size then K.setFont(fs, K.typeOf(rawget(fs, "role"), NR.skin())[1], size) end
end
local function role(fs, name) rawset(fs, "role", name) sized(fs, K.typeOf(name, NR.skin())[2]) return fs end
X.sized, X.role = sized, role
local function say(fs, words) if (fs:GetText() or "") ~= words then fs:SetText(words) end end
X.say = say
-- words on one line, a step smaller where they would not fit
function X.fit(fs, room, ...)
	K.shrink(fs, room, { ... })
	local w = fs:GetStringWidth() or 0
	if w > room and room > 0 then K.setFont(fs, (fs:GetFont()), math.max(9, math.floor((rawget(fs, "askSize") or 12) * room / w * 10) / 10)) end
end
-- a place on the page that says more when you point at it
function X.spot(parent)
	local f = CreateFrame("Frame", nil, parent)
	f.explain = K.stat(f).explain
	return f
end

-- ---------------------------------------------------------------- where the time went
-- The six things a second can be (Splits.lua S.KINDS), in their own colours everywhere on the page.
X.SOON = 120               -- a level under way shows where its time goes from here on (seconds)
X.NAMES = { "Fighting", "On the move", "In town", "Flying", "Standing still", "Dead" }
X.WORDS = { "fighting", "on the move", "in town", "flying", "standing still", "dead" }
local DARK = { D.hex "d9793a", D.hex "dfc08c", D.hex "649c94", D.hex "8597c6", D.hex "786f66", D.hex "ab473e" }
local LIGHT = { D.hex "a94a12", D.hex "80601f", D.hex "2a665d", D.hex "41528c", D.hex "6f675e", D.hex "7c1f1a" }
function X.hue(k) return (NR.skin().light and LIGHT or DARK)[k] end

-- One bar of it all, and what each colour stands for under it. s:place(x, y, w, cols, step): the bar's top left
-- (y units down `parent`), the names in `cols` columns under it, `step` from row to row. s:set(piles): six counts
-- of seconds; written only where a figure changed, so the live beat may ask every second.
function X.strip(parent)
	local s = { bars = {}, dots = {}, v = {}, k = {}, had = {}, wide = {}, w = 1, cols = 6, step = 24 }
	s.trough = K.flat(parent, "BORDER")
	s.trough:SetHeight(8)
	for i = 1, 6 do
		s.bars[i], s.dots[i] = K.flat(parent, "ARTWORK"), K.flat(parent, "ARTWORK")
		s.bars[i]:SetHeight(8) s.dots[i]:SetSize(8, 8)
		s.v[i], s.k[i] = K.text(parent, "press"), K.text(parent, "body")
		s.k[i]:SetText(X.WORDS[i])
		s.v[i]:SetPoint("LEFT", s.dots[i], "RIGHT", 6, 0)
		s.k[i]:SetPoint("LEFT", s.v[i], "RIGHT", 4, 0)
	end
	local function seat(i, x, row)
		s.dots[i]:ClearAllPoints()
		s.dots[i]:SetPoint("LEFT", parent, "TOPLEFT", x, -(s.y + 28 + row * s.step - (s.step < 24 and 4 or 0)))
	end
	-- the names in even columns; where one line of six is too narrow for that, one after the other
	local function seats()
		local col, all, widest = s.w / s.cols, 0, 0
		for _, words in ipairs({ "body", "small" }) do
			all, widest = 0, 0
			for i = 1, 6 do
				role(s.k[i], words) role(s.v[i], words == "body" and "press" or "bold")
				local w = 18 + (s.v[i]:GetStringWidth() or 0) + (s.k[i]:GetStringWidth() or 0)
				s.wide[i], all, widest = w, all + w, math.max(widest, w)
			end
			if s.cols == 6 and all + 60 <= s.w or widest + 8 <= col then break end
		end
		local gap, x = (s.w - all) / 5, s.x
		for i = 1, 6 do
			if s.cols == 6 and widest + 8 > col then
				seat(i, x, 0)
				x = x + s.wide[i] + gap
			else seat(i, s.x + (i - 1) % s.cols * col, math.floor((i - 1) / s.cols)) end
		end
	end
	function s:place(x, y, w, cols, step)
		self.x, self.y, self.w, self.cols, self.step = x, y, w, cols, step or 24
		self.trough:ClearAllPoints()
		self.trough:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
		self.trough:SetWidth(w)
		self.stale = true
	end
	function s:set(piles)
		local moved = self.stale
		for i = 1, 6 do
			local v = math.floor(piles[i] or 0)
			local said = v < 60 and v or math.floor(v / 60) * 60
			if self.had[i] ~= said then
				self.had[i], moved = said, true
				self.v[i]:SetText(short(said))
			end
		end
		if not moved then return end
		self.stale = nil
		local all, n = 0, 0
		for i = 1, 6 do if (piles[i] or 0) >= 1 then all, n = all + piles[i], n + 1 end end
		local x, room = 0, self.w - 2 * math.max(0, n - 1)
		for i = 1, 6 do
			local b, on = self.bars[i], (piles[i] or 0) >= 1
			if on then
				local wide = math.max(2, room * piles[i] / all)
				b:ClearAllPoints()
				b:SetPoint("TOPLEFT", self.trough, "TOPLEFT", x, 0)
				b:SetWidth(math.min(wide, math.max(1, self.w - x)))
				x = x + wide + 2
			end
			showIf(b, on and not self.off)
		end
		self.any = n > 0
		seats()
		self:ink()
	end
	function s:ink()
		local skin = NR.skin()
		K.paint(self.trough, skin.line, 0.1)
		for i = 1, 6 do
			local c, some = X.hue(i), (self.had[i] or 0) > 0
			K.paint(self.bars[i], c) K.paint(self.dots[i], c, some and 1 or 0.45)
			K.ink(self.v[i], some and skin.text or skin.dim) K.ink(self.k[i], some and skin.sub or skin.dim)
		end
	end
	function s:shown(on)
		self.off = not on
		self.trough:SetShown(on and true or false)
		for i = 1, 6 do
			self.bars[i]:SetShown(on and (self.had[i] or 0) > 0 and true or false)
			for _, o in ipairs({ self.dots[i], self.v[i], self.k[i] }) do o:SetShown(on and true or false) end
		end
	end
	return s
end

-- ---------------------------------------------------------------- your usual
-- A level's own size: the seconds S.yard gives it. Only ever used as a ratio against your own times, so it
-- says how much longer level 30 is than level 29, never how fast anyone should be.
local function size(L) return (S.CURVE[L] or S.CURVE[#S.CURVE]) / S.yard(L) * 3600 end
X.USUAL, X.FROM, X.FAR = 5, 3, 12          -- the five levels nearest it, three at least, none further off than twelve
local function counted(sp)                 -- a finished level whose piles hold (nearly) all of its time
	local how, all = sp and sp.how, 0
	if not how then return false end
	for k = 1, 6 do all = all + (how[k] or 0) end
	return all >= sp.secs * 0.9 and all > 0
end
X.counted = counted
-- The finished levels nearest to L, L itself left out, in order; `piles`: only those whose time was counted. A list
-- used again on every call.
local near = {}
function X.near(L, piles)
	for k = #near, 1, -1 do near[k] = nil end
	local splits = NakisRoadChar and NakisRoadChar.splits or {}
	for d = 1, X.FAR do
		for side = -1, 1, 2 do
			local sp = splits[L + side * d + 1]
			if #near < X.USUAL and sp and sp.whole and sp.secs > 0 and (not piles or counted(sp)) then near[#near + 1] = L + side * d end
		end
	end
	table.sort(near)
	return near
end
-- What level L usually takes you, in seconds: your nearest levels, fitted to its size. nil until there are three.
function X.usual(L)
	local list, took, big = X.near(L, true), 0, 0        -- (the ones its six piles are made from, wherever there are enough)
	if #list < X.FROM then list = X.near(L) end
	if #list < X.FROM then return nil end
	for _, n in ipairs(list) do took, big = took + NakisRoadChar.splits[n + 1].secs, big + size(n) end
	return took / big * size(L)
end
-- The same for each of the six piles, into `out`; the levels it was made from, or nil.
function X.usualPiles(L, out)
	local list, big = X.near(L, true), 0
	if #list < X.FROM then return nil end
	for k = 1, 6 do out[k] = 0 end
	for _, n in ipairs(list) do
		big = big + size(n)
		local how = NakisRoadChar.splits[n + 1].how
		for k = 1, 6 do out[k] = out[k] + how[k] end
	end
	for k = 1, 6 do out[k] = out[k] / big * size(L) end
	return list
end
-- "26, 27 and 28"
function X.join(list)
	if #list < 2 then return tostring(list[1] or "") end
	return table.concat(list, ", ", 1, #list - 1) .. " and " .. list[#list]
end

-- The fastest finish still possible from here, in seconds still to play: every level from
-- this one at the faster of your best for it (any character) and your pace now (`ahead`,
-- S.forecast). nil at the cap, or with no best to go on. `each`, if given, is filled with
-- what is still to play when each level ahead is reached ([L]: level L done).
-- Of the level you are on, only what is left counts. `ahead` already holds what is left of
-- it at your pace, so only your best has the time you have played taken off (0.50.117: it
-- used to come off the pace's figure too, and the finish it promised could not be reached);
-- and once you are past your best it says nothing more about what is left, so your pace does.
function S.bestFromHere(ahead, each)
	local level = UnitLevel and UnitLevel("player") or 1
	if level >= S.CAP then return nil end
	local bests = NakisRoadSettings and NakisRoadSettings.bestSplits or {}
	local sum, any = 0, false
	for L = level, S.CAP - 1 do
		local b = bests[L + 1]
		local pace = ahead and ahead[L] or nil
		local t
		if L == level then
			local rest = b and (b - S.onLevel()) or nil
			if rest and rest > 0 then t = pace and math.min(rest, pace) or rest
			else t = pace or (b and 0) or nil end
		else
			t = (b and pace) and math.min(b, pace) or b or pace     -- the faster of your best and your pace
		end
		if not t then return nil end
		if b then any = true end
		sum = sum + t
		if each then each[L] = sum end
	end
	return any and sum or nil
end

-- Your levels with the most to win back against your best (any character): up to `n`
-- level numbers (the level you were on), slowest gap first, each at least `least` seconds.
function S.winBack(n, least)
	local c = NakisRoadChar
	local bests = NakisRoadSettings and NakisRoadSettings.bestSplits or {}
	local gaps = {}
	for lv, sp in pairs(c and c.splits or {}) do
		local b = bests[lv]
		if sp.whole and b and sp.secs - b >= (least or 60) then gaps[#gaps + 1] = { lv - 1, sp.secs - b } end
	end
	table.sort(gaps, function(a, b) return a[2] > b[2] end)
	local out = {}
	for i = 1, math.min(n or 3, #gaps) do out[i] = gaps[i][1] end
	table.sort(out)
	return out
end

-- Your first character has only itself to beat, and every level would be its own best: its levels are set
-- against its own usual instead, until another character has a time for any of them.
local function alone(c, bests)
	for lv, sp in pairs(c.splits or {}) do
		if sp.gold or sp.whole and bests[lv] and bests[lv] < sp.secs then return false end
	end
	for key, r in pairs(NakisRoadSettings and NakisRoadSettings.runs or {}) do
		if key ~= S.runKey() and next(r.s or {}) then return false end
	end
	return true
end

-- A new best that still is one (another character may have been faster since).
function X.gold(sp, best) return sp.gold and not (best and best < sp.secs) and true or false end

-- How a finished level went: its words, their ink, its mark (gold: a new best, good: your best or faster than
-- your usual, false: slower), and by how much (seconds, less than none when faster). In words, not signs.
--
local function verdict(sp, best, L)
	local skin = NR.skin()
	if not sp.whole then return "part timed", skin.sub end
	if live.alone then
		local usual = X.usual(L)
		if not usual then return "first time", skin.sub end
		local by = math.floor(sp.secs - usual + 0.5)
		if math.abs(by) < math.max(30, usual * 0.02) then return "as usual", skin.sub, false, 0 end
		return span(math.abs(by)) .. (by < 0 and " faster" or " slower"), by < 0 and skin.good or skin.sub, by < 0 and "good", by
	end
	if X.gold(sp, best) then return span(sp.gold) .. " faster", live.gold, "gold", -sp.gold end
	if best and sp.secs < best then return span(best - sp.secs) .. " faster", skin.good, "good", sp.secs - best end
	if best and sp.secs == best then return "your best", skin.good, "good", 0 end
	if best then return span(sp.secs - best) .. " slower", skin.sub, false, sp.secs - best end      -- behind your best is no warning
	return "first time", skin.sub
end
X.verdict = verdict

-- The mark for it. Shape says it as well as colour (for eyes that tell gold from green badly): a diamond for a
-- new best, a full dot for a good one, a ring for the rest; the level you are on is the look's own dot.
function X.mark(t, tone)
	if tone == "gold" then
		t.glyph = nil
		D.shape(t, "gem", 13)
		return K.paint(t, live.gem)
	elseif tone == "good" or tone == "now" then
		t.glyph = nil
		D.shape(t, "bead", 9)
		return K.paint(t, tone == "good" and NR.skin().good or NR.skin().accent)
	end
	t:SetSize(10, 10)
	K.setGlyph(t, "ring")
	K.paint(t, NR.skin().sub)
end

-- ---------------------------------------------------------------- what every part draws from
-- Read once at the start of each draw.
X.levels = {}                -- the levels reached with a split, newest first
local function newestFirst(a, b) return a > b end
local function read()
	local skin = NR.skin()
	if live.skin ~= skin or live.accent ~= skin.accent then
		live.skin, live.accent = skin, skin.accent
		live.plain = D.mix(skin.sub, skin.text, 0.5)
		-- gold for small words, and for marks, lines and large words, which may stay brighter on a light look
		live.gold = skin.light and K.deepen(skin.base and skin.base.gold or GOLD, skin.ground, 5.5) or GOLD
		live.gem = skin.light and K.deepen(skin.base and skin.base.gold or GOLD, skin.ground, 3.2) or GOLD
	end
	local c, bests = NakisRoadChar or {}, NakisRoadSettings and NakisRoadSettings.bestSplits or {}
	live.c, live.bests, live.level = c, bests, UnitLevel("player") or 1
	live.alone = alone(c, bests)
	local levels = X.levels
	for k = #levels, 1, -1 do levels[k] = nil end
	for lv in pairs(c.splits or {}) do levels[#levels + 1] = lv end
	table.sort(levels, newestFirst)
	-- new bests in a row, counted back from the level you last finished
	local n = 0
	for lv = live.level, 2, -1 do
		local sp = c.splits and c.splits[lv]
		if sp and X.gold(sp, bests[lv]) then n = n + 1 else break end
	end
	live.streak = n
	return c, bests, live.level, skin
end

-- ---------------------------------------------------------------- the climb
--  Behind you the line glows, with a mark on every level: a gold
-- diamond for a new best, a green dot where the time is still your best, a small light for the rest. You are the
-- lit diamond. Ahead it runs on at your own pace, a dash a level, with the time to the next tens beside it and a
-- fine dotted gold line under it for the fastest finish still possible. How long a level took is how steep the
-- line is there, and the mouse on it says the rest.
local climb = {}
do
	local segs, halos, embers, hearts, hits, bestDots = {}, {}, {}, {}, {}, {}
	local moving = {}          -- the few things that move while the page is open: you breathe, sparks rise, the summit glints
	local marks, axis = {}, {}
	local ahead, guess = {}, true
	-- the climb as last drawn: its size (`room`: what is kept clear right of the summit), the seconds played
	-- when each level was reached (cum[i]: i levels gained), what each level took, which were watched, and
	-- the best finish from here
	local R = { w = 600, h = 200, room = 48, top = 3600, cum = { [0] = 0 }, secs = {}, known = {}, sure = {}, best = {} }
	local EDGE = 20            -- the opening's frame reaches this far past the climb, so no glow is cut at the summit
	local FOOT = 16            -- and this far under its foot, so the first marks and their light are whole
	local PIC_X, PIC_Y = 937, 104.5      -- where the summit stands in the picture of the mountain (1024 x 450)
	local flagBoxes = {}       -- where the flags of this draw stand, so no two share a place
	local spent, sums = {}, {}

	local function frac()      -- how far through this level, 0 to 1
		local xp, max = UnitXP and UnitXP("player") or 0, UnitXPMax and UnitXPMax("player") or 0
		if not max or max <= 0 then return 0 end
		return math.max(0, math.min(1, (xp or 0) / max))
	end

	-- A place on the climb, from its bottom left: `i` levels gained (0 at level 1), `secs` played.
	local function gx(i) return i / (S.CAP - 1) * (R.w - R.room) end
	local function gy(secs) return math.min(R.h, secs / R.top * R.h) end
	-- the middle of level L's own stretch, where its mark is
	local function middle(L) return gx(L - 0.5), (gy(R.cum[L - 1] or 0) + gy(R.cum[L] or 0)) / 2 end

	-- A piece that moves (a glow that breathes, a spark, a flare). In the game a texture has one
	-- alpha: paint writes it, SetAlpha writes it, and an Alpha animation takes hold of it while
	-- it plays. So such a piece is coloured first and given its resting alpha after (for one
	-- seen only while it moves, none), its animation is written in the alphas it should show,
	-- and it is left alone until the look changes its colour: a repaint mid-animation would pop.
	local function tint(tex, ink, rest)
		if tex.inkR == ink[1] and tex.inkG == ink[2] and tex.inkB == ink[3] then return end
		tex.inkR, tex.inkG, tex.inkB = ink[1], ink[2], ink[3]
		K.paint(tex, ink, 1)
		tex:SetAlpha(rest)
	end

	-- ------------------------------------------------------------ how this level is going
	-- One thing to know, then a sentence, then the bar toward the time to beat: headline, its ink, sentence, the time
	-- the bar runs to (or nil), what that time is, and its ink. Said again whenever it would read differently.
	local function reading(level, onLevel, skin)
		local c, bests = live.c, live.bests
		if level >= S.CAP then
			local n, most = 0, 0
			for _, lv in ipairs(X.levels) do
				local sp = c.splits[lv]
				if sp.whole then
					most = most + 1
					if select(3, verdict(sp, bests[lv], lv - 1)) then n = n + 1 end
				end
			end
			return "You made it to the top!", live.gem, most == 0 and "" or live.alone and ("%s timed on the way."):format(plural(most, "level"))
				or ("%d of %s are your best time on any character."):format(n, plural(most, "timed level"))
		end
		local toNext = S.toLevel()
		local about = toNext and ("About %s to level %d."):format(mins(toNext), level + 1) or "Do a few quests and I'll guess when you reach your next level."
		local best = bests[level + 1]
		if not c.levelWhole then
			return ("On the way to level %d"):format(level + 1), skin.head, about .. (" I missed the start of level %d, so it won't count as a best time."):format(level)
		end
		local all = toNext and onLevel + toNext * 60
		if not best then
			local usual = X.usual(level)
			if not usual then return ("Your first time at level %d"):format(level), skin.head, about .. " This will be the time to beat." end
			local head, ink = "Your first time at level " .. level, skin.head
			if all and all < usual * 0.97 then head, ink = "Quicker than your usual", skin.good
			elseif all and all > usual * 1.03 then head = "Slower than your usual"
			elseif all then head = "Right at your usual pace" end
			return head, ink, about .. " This will be the time to beat.", usual, ("your usual, about %s"):format(S.long(usual)), skin.soft
		end
		local words, left = "your best, " .. S.clock(best), best - onLevel
		if left <= 0 then
			return span(-left) .. " past your best", skin.head, about .. (level + 1 < S.CAP and " Then on to beating the next one." or " Then you're at the top!"), best, words, live.gold
		end
		local room = short(left)
		if not all then return room .. " left to beat your best", live.gem, about, best, words, live.gold end
		return all < best and "On course for a new best" or "Running behind your best", all < best and live.gem or skin.head,
			("%s You have %s to beat your best."):format(about, room), best, words, live.gold
	end
	local function paintNow(page, level, onLevel)
		local skin = NR.skin()
		local head, ink, words, goal, goalWords, goalInk = reading(level, onLevel, skin)
		live.saidAt, live.goal = onLevel, goal or false
		say(page.headline, head) K.ink(page.headline, ink)
		say(page.sentence, words or "") K.ink(page.sentence, skin.soft)
		X.fit(page.sentence, page.nowW, "body", "small", "tiny")
		local bar = goal and not live.noBar and true or false
		page.goal:SetShown(bar)
		if live.rateY then                     -- (with no bar over it the pace moves up)
			page.rate:ClearAllPoints()
			page.rate:SetPoint("LEFT", page, "TOPLEFT", Book.INK_L, -(live.rateY - (bar and 0 or 22)))
		end
		if goal then
			local part = clamp(onLevel / goal, 0, 1)
			K.paint(page.goalTrough, skin.line, 0.14)
			page.goalFill:SetWidth(math.max(0.1, (page.goalW - 2) * part))
			D.fade(page.goalFill, "HORIZONTAL", skin.deep, 1, skin.accent, 1)
			if goalInk == live.gold then D.plain(page.goalGem) D.shape(page.goalGem, "gem", 14) K.paint(page.goalGem, live.gem)
			else D.hollow(page.goalGem, skin, 14) K.paint(page.goalGem, skin.goal, 1) end
			say(page.goalText, goalWords) K.ink(page.goalText, goalInk)
		end
		local rate = level < S.CAP and S.rate()
		say(page.rate.v, rate and hourly(rate) or "")
		say(page.rate.k, level >= S.CAP and "" or rate and "XP an hour" or "XP an hour shows after a few minutes of questing")
		page.rate.k:SetPoint("LEFT", page.rate.v, "RIGHT", rate and 5 or 0, 0)
		K.ink(page.rate.v, skin.text) K.ink(page.rate.k, skin.sub)
		page.rate:SetWidth(math.max(1, (page.rate.v:GetStringWidth() or 0) + 5 + (page.rate.k:GetStringWidth() or 0)))
		-- where all of it stands, as the climb sees it: words on it keep clear
		local right = math.max(page.clock:GetWidth() or 0, page.headline:GetStringWidth() or 0, page.sentence:GetStringWidth() or 0,
			page.goal:IsShown() and page.goalW + 14 + (page.goalText:GetStringWidth() or 0) or 0)
		live.figR = live.over and right or nil
	end
	-- the time on this level, large; at the top, how long it all took
	local function paintClock(page, level, onLevel)
		local t = page.clock
		local all = level >= S.CAP and R.sure[S.CAP - 1] and R.cum[S.CAP - 1]
		local top = level >= S.CAP
		say(t.v, all and S.long(all) or top and "Level " .. level or S.clock(onLevel))
		say(t.k, all and "played, level 1 to " .. S.CAP or top and "" or "on level " .. level)
		local w = math.ceil((t.v:GetStringWidth() or 0) + 14 + (t.k:GetStringWidth() or 0))
		if math.abs(w - (t:GetWidth() or 0)) > 1 then t:SetWidth(w) end
	end

	-- the foot: where the time of this level went (at the top: of every level that was counted)
	local function paintSpent(page, level)
		if level >= S.CAP then
			for k = 1, 6 do spent[k] = 0 end
			for _, lv in ipairs(X.levels) do
				local how = live.c.splits[lv].how
				if how then for k = 1, 6 do spent[k] = spent[k] + how[k] end end
			end
		else S.nowSpent(spent) end
		local all = 0
		for k = 1, 6 do all = all + spent[k] end
		page.spent:set(spent)
		-- its first two minutes say nothing about a level: words then, not a bar of one colour
		local few = all < (level >= S.CAP and 1 or X.SOON)
		if few ~= live.few then
			live.few = few
			page.spent:shown(not few)
			page.soon:SetShown(few)
		end
		return all
	end

	-- ------------------------------------------------------------ the mouse on it
	-- The ring on the climb, round the mark of level L, with a hairline down to the foot and the
	-- level's number there (the foot names every tenth itself).
	local function pinTo(page, L)
		local skin = NR.skin()
		local x, y = middle(L)
		if L == live.level and live.x then x, y = live.x, live.y end
		page.pin:ClearAllPoints()
		page.pin:SetPoint("CENTER", page.ridge, "BOTTOMLEFT", x, y)
		page.pinLine:SetHeight(math.max(1, y - 9))
		K.paint(page.pinLine, skin.text, 0.25)
		showIf(page.pinLine, y > 12)
		local by = L % 10
		page.pinNum:SetText((by <= 2 or by >= 8 or L < 5) and "" or L)      -- beside a tenth, or Level 1, there is no room for it
		K.ink(page.pinNum, skin.text)
		page.pin:Show()
	end

	-- What the mouse is told about level L: what it took (or will), against your best and the run you race, and when
	-- you got (or get) there.
	local function tell(owner, L, over)
		NR.tips.box(owner, function(b)
			local c, bests, level = live.c, live.bests, live.level
			b.title("Level " .. L)
			local sp = L < level and c.splits and c.splits[L + 1]
			if sp then b.line(("It took %s, %s."):format(S.clock(sp.secs), (verdict(sp, bests[L + 1], L))))
			elseif L < level then b.line("From before Embertrace kept time.")
			elseif L == level then
				-- (the same guess as the sentence beside the time; while that is not known, none)
				local on, toNext = S.onLevel(), S.toLevel()
				b.line(toNext and ("%s so far, about %s in all."):format(S.clock(on), S.long(on + toNext * 60)) or ("%s so far."):format(S.clock(on)))
			else b.line((guess and "About %s at a steady questing pace." or "About %s at your pace."):format(S.long(R.secs[L] or 0))) end
			local best = bests[L + 1]
			if best and not (sp and sp.secs == best) then b.line(("Your best on any character: %s."):format(S.clock(best)), "quiet") end
			local g = live.g
			if g and g.s and g.s[L + 1] then b.line(("Your run on %s: %s."):format(g.name, S.clock(g.s[L + 1])), "quiet") end
			if L < level then
				if R.sure[L] then b.line(("Done at %s played."):format(S.long(R.cum[L])), "quiet") end
				if sp then b.line("Click to see where its time went.", "hint") end
			elseif L > level and not guess then
				local next1 = L == level + 1 and S.toLevel()
				local till = next1 and next1 * 60 or R.cum[L - 1] - (R.cum[level - 1] or 0) - (live.onLevel or 0)
				b.line(("You reach it in about %s%s."):format(mins(math.max(0, till) / 60),
					(level <= 1 or R.sure[level - 1]) and (", at %s played"):format(S.long(R.cum[L - 1])) or ""), "quiet")
			end
		end, "ANCHOR_TOP", over)
	end
	local function hitEnter(self)
		if not climb.page then return end
		pinTo(climb.page, self.level)
		tell(climb.page.pin, self.level, self)      -- by the ring, while the pointer is on the column
	end
	local function hitLeave()
		K.hideTip()
		if climb.page then climb.page.pin:Hide() end
	end
	local function hitClick(self)
		if live.c and live.c.splits and live.c.splits[self.level + 1] and self.level < live.level then X.pickLevel(self.level) end
	end

	-- ------------------------------------------------------------ the line
	-- Seconds level L (to L + 1) took: what the route saw; where it was not watching, your best
	-- for it on any character, or a steady questing pace, so the line still has a shape there.
	local function took(c, bests, L)
		local sp = c.splits and c.splits[L + 1]
		if sp and sp.secs then return sp.secs, true end
		if bests[L + 1] then return bests[L + 1], false end
		return size(L), false
	end
	local function setLine(l, x0, y0, x1, y1, page)
		l:SetStartPoint("BOTTOMLEFT", page.ridge, x0, y0)
		l:SetEndPoint("BOTTOMLEFT", page.ridge, x1, y1)
	end
	-- the lit line's colour at `k` of the way to you: embers at its foot, brightest where you stand
	local function litInk(l, k)
		local s = NR.skin()
		local a, b, t = s.deep, s.accent, k / 0.55
		if t > 1 then a, b, t = s.accent, s.lit, (k - 0.55) / 0.45 end
		l:SetColorTexture(a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t, 1)
	end

	-- Where your words go, `w` wide and `h` tall, with you at x, y: on the left of you where they
	-- fit (over the line you climbed), stepping aside for the summit's words and the figures; else on
	-- the right, lifted clear of the dashes; never higher than the climb itself, where the page's own words
	-- stand. The last value says they would stand on other words there.
	local function onFigures(ax, ay, h) return live.figR and ax < live.figR + 10 and ay + h > live.figY - 1 or false end
	local function seat(x, y, w, h)
		local cb, top = live.capBox, R.h - h
		local ax, ay = x - 15 - w, math.min(y + 6, top)
		if cb and x - 15 > cb[1] - 16 and ay + h > cb[2] - 2 then ax = cb[1] - 16 - w end
		if ax > 4 and not onFigures(ax, ay, h) then return true, ax + w, ay, false end
		local slot = (R.w - R.room) / (S.CAP - 1)
		ax = x + 8
		local far = math.min(S.CAP - 1, math.floor((ax + w) / slot) + 1)       -- the line where your words end
		ay = math.max(y + 16, gy(R.cum[far] or 0) + 8)
		return false, ax, ay, ay > top + 2 or ax + w > R.w or onFigures(ax, ay, h) or (cb and ax + w > cb[1] - 8 and ay + h > cb[2] - 2) and true or false
	end

	-- Words that stand on the picture keep a soft shade of the page's own ground behind them, so they read on the bright sky too.
	local function veil(t, x0, x1, y0, y1, on)
		on = on and D.places() and true or false
		t:SetShown(on)
		if not on then return end
		t:ClearAllPoints()
		t:SetPoint("CENTER", climb.page.ridge, "BOTTOMLEFT", (x0 + x1) / 2, (y0 + y1) / 2)
		t:SetSize((x1 - x0) * 1.6 + 40, (y1 - y0) * 2 + 34)
		K.paint(t, NR.skin().ground, 0.62)
	end

	-- You on the climb: the lit diamond, the lit line up to it and the dash on from it, and
	-- your words beside it. Moved by the live beat as the level fills; nothing else is touched.
	local MORE = 16            -- the little arrow after the race, that says you may pick whom you race
	local function placeYou(page, level, f, onLevel)
		local skin = NR.skin()
		local atCap = level >= S.CAP
		local i = atCap and (S.CAP - 1) or (level - 1 + f)
		local t = atCap and (R.cum[S.CAP - 1] or 0) or math.min((R.cum[level - 1] or 0) + onLevel, R.cum[level] or 0)
		local x, y = gx(i), gy(t)
		live.frac, live.placedAt, live.x, live.y = f, onLevel, x, y
		page.you:ClearAllPoints()
		page.you:SetPoint("CENTER", page.ridge, "BOTTOMLEFT", x, y)
		if page.nowLit then
			if atCap then
				page.nowLit:Hide() page.nowDash:Hide()
			else
				local x0, y0 = gx(level - 1), gy(R.cum[level - 1] or 0)
				local x1, y1 = gx(level), gy(R.cum[level] or 0)
				setLine(page.nowLit, x0, y0, x, y, page)
				litInk(page.nowLit, 1)
				showIf(page.nowLit, x - x0 > 0.5)
				setLine(page.nowDash, x + (x1 - x) * 0.3, y + (y1 - y) * 0.3, x1, y1, page)
				page.nowDash:SetColorTexture(skin.text[1], skin.text[2], skin.text[3], 0.85)
				showIf(page.nowDash, x1 - x > 14)
			end
		end
		-- your words. On your left, over the line you climbed, the race is said in full. On your
		-- right it stands among the flags, so it is said shorter ("12m 30s behind"), and where
		-- even that would stand on the summit's words your level stands alone.
		local youW = page.youText:GetStringWidth() or 0
		local form, words = "long", live.raceLong or ""
		local raced, w, h, leftSide, ax, ay, clash
		while true do
			raced = words ~= ""
			say(page.race, words)
			w = math.max(youW, raced and (page.race:GetStringWidth() or 0) + MORE or 0)
			h = raced and 44 or 24
			leftSide, ax, ay, clash = seat(x, y, w, h)
			if not raced then break end
			if form == "long" and not leftSide then form, words = "short", live.raceShort or ""
			elseif clash then form, words = "none", ""
			else break end
		end
		live.raceForm = form
		local bare = clash and not raced         -- not even your level has room: the lit diamond says it alone
		local from, side = leftSide and "BOTTOMRIGHT" or "BOTTOMLEFT", leftSide and "RIGHT" or "LEFT"
		page.youText:ClearAllPoints() page.race:ClearAllPoints()
		page.youText:SetJustifyH(side) page.race:SetJustifyH(side)
		page.youText:SetPoint(from, page.ridge, "BOTTOMLEFT", ax, raced and ay + 20 or ay)
		if raced then
			page.race:SetPoint(from, page.ridge, "BOTTOMLEFT", leftSide and ax - MORE or ax, ay)
			page.pick:ClearAllPoints()
			page.pick:SetPoint("TOPLEFT", page.race, "TOPLEFT", -4, 3)
			page.pick:SetPoint("BOTTOMRIGHT", page.race, "BOTTOMRIGHT", MORE + 2, -3)
		end
		page.race:SetShown(raced) page.pick:SetShown(raced)
		page.youText:SetShown(not atCap and not bare)
		-- where they stand: the flags keep clear of them, and of you (live.x, live.y)
		local box = live.box or {}
		live.box = box
		if leftSide then box[1], box[2] = ax - w, ax else box[1], box[2] = ax, ax + w end
		box[3], box[4] = ay, ay + (bare and 0 or h)
		veil(page.youVeil, box[1], box[2], box[3], box[4], not atCap and not bare)
	end

	-- Ahead or behind the run you race, said beside you on the climb; pressed, it asks whom you want to race.
	local function raceWords(page, level)
		local skin = NR.skin()
		local d, g = S.liveDelta()
		if not (NR.opt("ghostRun") and g and level < S.CAP) then d, g = nil, nil end
		live.d, live.g = d or false, g or false
		-- said in full, and shorter for where the full sentence has no room (placeYou picks)
		local long, small, ink = "", "", skin.soft
		if g and not d then
			long, small = ("Racing your run on %s"):format(g.name), "Racing " .. g.name
		elseif g and d <= 0 then
			long, small, ink = ("%s ahead of your run on %s"):format(S.clock(-d), g.name), S.clock(-d) .. " ahead", skin.good
		elseif g then
			long, small = ("%s behind your run on %s"):format(S.clock(d), g.name), S.clock(d) .. " behind"
		elseif level < S.CAP and #S.racers() > 0 then
			long, small, ink = "Race one of your characters", "Race someone", skin.sub
		end
		live.raceLong, live.raceShort = long, small
		say(page.race, live.raceForm == "short" and small or (live.raceForm == "none" and "" or long))
		K.ink(page.race, ink) K.paint(page.pick.mark, skin.sub)
	end
	-- Whom to race: every character that has the level you are on and all you have done, fastest first.
	local function race(key)
		NR.setOpt("ghostRun", key and true or false)
		if key and NakisRoadChar then NakisRoadChar.raceRun = key end
		if NR.window and NR.window.draw then NR.window.draw() end
		Book.redraw()
	end
	local function pickRace(owner)
		local on, now, onLevel = NR.opt("ghostRun"), S.ghost(), S.onLevel()
		local out, list, names = {}, S.racers(), {}
		for i, g in ipairs(list) do
			names[g.name] = (names[g.name] or 0) + 1
			if i > 10 and now and g.key == now.key then list[10] = g end      -- (the one you race is always on it)
		end
		for i = 1, math.min(10, #list) do
			local g = list[i]
			local d = g.delta + (live.c.levelWhole ~= false and math.max(0, onLevel - g.cur) or 0)
			out[i] = { names[g.name] > 1 and g.key or g.name, far = (g.shared > 0 or d > 0) and ("%s %s"):format(S.clock(math.abs(d)), d <= 0 and "ahead" or "behind") or "",
				picked = on and now and now.key == g.key, fn = function() race(g.key) end }
		end
		out[#out + 1] = { "No one", picked = not on, fn = function() race(nil) end }
		NR.tips.hide()
		NR.polish.list(owner, { title = "Race your run on", rows = out })
	end

	-- Whether a box on the climb is free of your words, the summit's words, the figures, and the first
	-- `n` flags placed in this draw.
	local function freeFor(x0, x1, y0, y1, n)
		local box, cb, yx, yy = live.box, live.capBox, live.x, live.y
		if box and x0 < box[2] + 8 and x1 > box[1] - 8 and y0 < box[4] + 4 and y1 > box[3] - 4 then return false end
		if yx and x0 < yx + 13 and x1 > yx - 13 and y0 < yy + 13 and y1 > yy - 13 then return false end      -- you, and your light's heart
		if cb and x1 > cb[1] - 8 and y1 > cb[2] - 4 then return false end
		if live.figR and x0 < live.figR + 10 and y1 > live.figY - 6 then return false end
		for i = 1, n do
			local b = flagBoxes[i]
			if x0 < b[2] + 8 and x1 > b[1] - 8 and y0 < b[4] + 4 and y1 > b[3] - 4 then return false end
		end
		return true
	end

	-- The mountain. Its summit is laid under yours, whatever the page's size; it comes up
	-- out of the ground from the left and sinks into it at the foot.
	local function paintSky(page, skin)
		local pics, on = page.sky, D.places()
		for i = 1, 4 do pics[i]:SetShown(on and true or false) end
		if not on then return end
		local w = live.w
		local capX, capY, foot = Book.INK_L + gx(S.CAP - 1), live.ground - gy(R.cum[S.CAP - 1] or 0), live.ground + 46
		local k = math.max(capY / PIC_Y, (live.ground - capY) / 315)
		local left, top = capX - PIC_X * k, capY - PIC_Y * k
		foot = math.min(foot, top + 450 * k)
		local x0, x1 = math.max(left, live.over and w * 0.2 or 1), w * (live.over and 0.58 or 0.74)
		for i = 1, 2 do
			local a, b = i == 1 and x0 or x1, i == 1 and x1 or w - 1      -- (the window's rim stays free)
			local t = pics[i]
			D.view(t, "peak", b - a, foot)
			t:SetTexCoord((a - left) / k / 1024, math.min(1, (b - left) / k / 1024), (1 - top) / k / 512, (foot - top) / k / 512)
			t:ClearAllPoints()
			t:SetPoint("TOPLEFT", a, -1)
			t:SetSize(b - a, foot - 1)
		end
		local wash, a = skin.light and PALE or WHITE, skin.light and 0.42 or 1      -- (on a pale page it is only a wash of itself)
		D.fade(pics[1], "HORIZONTAL", wash, 0, wash, a)
		D.fade(pics[2], "HORIZONTAL", wash, a, wash, a)
		pics[3]:ClearAllPoints()
		pics[3]:SetPoint("TOPLEFT", x0, -(live.ground - 60))
		pics[3]:SetSize(w - x0 - 1, foot - live.ground + 60)
		D.fade(pics[3], "VERTICAL", skin.ground, 1, skin.ground, 0)
		-- the sky a shade darker at its top, so the words up there read
		pics[4]:ClearAllPoints()
		pics[4]:SetPoint("TOPLEFT", x0, -1)
		pics[4]:SetSize(w - x0 - 1, 118)
		D.fade(pics[4], "VERTICAL", skin.ground, 0, skin.ground, skin.light and 0.5 or 0.72)
	end

	-- What the marks and the lines are, on one line under the climb: only what is on it. Where that line is
	-- too short the lines ahead go first (the mouse on them still says what they are).
	local keyOn = {}
	local function paintKey(page, tones, atCap)
		local skin = NR.skin()
		keyOn.gold, keyOn.good, keyOn.slow, keyOn.pace, keyOn.best = tones.gold, tones.good, tones.slow, not atCap, R.bestSaid
		local all, n
		for short = 0, 1 do
			all, n = 0, 0
			for _, it in ipairs(page.key) do
				it.text:SetText(it.kind == "good" and live.alone and "faster than your usual" or it.kind == "slow" and (live.alone and "as usual or slower" or short == 1 and "slower")
					or it.kind == "pace" and guess and "at a steady pace" or it.words)
				it.wide = it.mark + 7 + math.ceil(it.text:GetStringWidth() or 0)
				if keyOn[it.kind] then all, n = all + it.wide, n + 1 end
			end
			if all + (n - 1) * 14 <= R.w then break end
		end
		for k = #page.key, 1, -1 do
			local it = page.key[k]
			if keyOn[it.kind] and all + (n - 1) * 14 > R.w then keyOn[it.kind], all, n = false, all - it.wide, n - 1 end
		end
		local x, gap = 0, clamp((R.w - all) / math.max(1, n - 1), 14, 26)
		for _, it in ipairs(page.key) do
			local yes = keyOn[it.kind] and live.keyY and true or false
			it:SetShown(yes)
			if yes then
				it:ClearAllPoints()
				it:SetPoint("LEFT", page.climb, "TOPLEFT", Book.INK_L + x, -live.keyY)
				it:SetSize(it.wide, 22)
				x = x + it.wide + gap
				K.ink(it.text, skin.sub)
				for _, t in ipairs(it.bits) do
					K.paint(t, (it.kind == "gold" or it.kind == "best") and live.gem or it.kind == "good" and skin.good or it.kind == "slow" and live.plain or skin.text, it.kind == "pace" and 0.85 or 1)
				end
			end
		end
	end

	local function paintRidge(page, c, bests, level, onLevel)
		local skin = NR.skin()
		local gold, gem = live.gold, live.gem
		local CAP = S.CAP
		local atCap = level >= CAP
		-- the climb in seconds played
		local cum, sum, sure = R.cum, 0, true
		cum[0] = 0
		for L = 1, CAP - 1 do
			local v, seen
			if L < level then
				v, seen = took(c, bests, L)
				-- the time played when a level was reached is known while every level before it was
				-- timed. Level 1 counts as timed with any split at all: the route keeps the first split
				-- of every character as partial (Splits.lua), and there it is minutes short at most
				local sp = c.splits and c.splits[L + 1]
				if not (sp and (sp.whole or L == 1)) then sure = false end
			elseif L == level then v, seen = onLevel + (ahead[L] or 0), true
			else v, seen = ahead[L] or 0, true end
			sum = sum + v
			R.secs[L], R.known[L], R.sure[L], cum[L] = v, seen, sure, sum
		end
		live.onLevel = onLevel
		-- the fastest finish still possible: each level ahead at the faster of your best and your pace
		-- (R.best: still to play when each level ahead is reached, then made into time played)
		local guessing = guess and not atCap       -- your pace is not known yet: the dashes are a shape, not a promise
		local bp = (not atCap) and S.bestFromHere(guessing and {} or ahead, R.best) or nil
		local left = cum[CAP - 1] - (cum[level - 1] or 0) - onLevel            -- still to play, at your pace
		-- (the same to the hour: nothing to add; and a low page has no room to say what the second line is)
		R.bestSaid = bp and not live.tight and (guessing or S.long(bp) ~= S.long(left)) and true or false
		if bp then
			local t = (cum[level - 1] or 0) + onLevel
			for L = level, CAP - 1 do R.best[L] = t + (R.best[L] or 0) end
		end
		-- room over the summit for its words; a low page writes them beside its star
		local squat = live.squat
		local under = squat and 0 or 16                            -- from the star up to the words
		local need = under + 26 + (R.bestSaid and 20 or 0)
		R.top = math.max(3600, sum) * R.h / math.max(40, R.h - math.min(need, R.h * 0.45))
		local slot = (R.w - R.room) / (CAP - 1)

		-- a line a level: lit behind you, with its light around it; a dash ahead
		local a, tx = skin.accent, skin.text
		for L = 1, CAP - 1 do
			local l, halo = segs[L], halos[L]
			local x0, y0, x1, y1 = gx(L - 1), gy(cum[L - 1]), gx(L), gy(cum[L])
			local lit = L < level and R.known[L]
			if halo then
				if lit then
					halo:ClearAllPoints()
					halo:SetPoint("CENTER", page.ridge, "BOTTOMLEFT", (x0 + x1) / 2, (y0 + y1) / 2)
					halo:SetSize(math.max(30, slot * 2.4), 30)
					K.paint(halo, a, (skin.light and 0.14 or 0.2) + 0.12 * L / level)
				end
				showIf(halo, lit)
			end
			if not l then                              -- (a client without lines: the marks alone)
			elseif L < level then
				setLine(l, x0, y0, x1, y1, page)
				if lit then
					litInk(l, L / level)
					l:SetThickness(3)
				else                                   -- before the route was watching
					l:SetColorTexture(skin.dim[1], skin.dim[2], skin.dim[3], 0.6)
					l:SetThickness(1)
				end
				l:Show()
			elseif L == level then
				l:Hide()                               -- drawn in two parts, where you stand (placeYou)
			else
				setLine(l, x0 + (x1 - x0) * 0.24, y0 + (y1 - y0) * 0.24, x1 - (x1 - x0) * 0.24, y1 - (y1 - y0) * 0.24, page)
				l:SetColorTexture(tx[1], tx[2], tx[3], guess and 0.45 or 0.85)
				l:SetThickness(1.8)
				l:Show()
			end
		end
		-- a mark in the middle of each level you finished; an open ring at every ten to come, and the star of the summit
		local f = atCap and 0 or frac()
		local meX = gx(level - 1 + f)
		local tones = live.tones or {}
		live.tones = tones
		tones.gold, tones.good, tones.slow = false, false, false
		for L = 1, CAP - 1 do
			local e = embers[L]
			if L < level then
				local sp = c.splits and c.splits[L + 1]
				local tone
				if sp then tone = select(3, verdict(sp, bests[L + 1], L)) end
				tones.gold, tones.good, tones.slow = tones.gold or tone == "gold", tones.good or tone == "good", tones.slow or tone == false
				D.plain(e)
				D.shape(e, tone == "gold" and "gem" or "bead", tone == "gold" and 10 or tone and 7 or sp and 4 or 3.6)
				K.paint(e, tone == "gold" and gem or tone and skin.good or sp and live.plain or skin.dim, (tone or sp) and 1 or 0.7)
				e:ClearAllPoints()
				e:SetPoint("CENTER", page.ridge, "BOTTOMLEFT", middle(L))
				showIf(e, not live.tight)              -- (a low page has no room to say what each mark is: the line alone, and the mouse on it)
			else e:Hide() end
		end
		for i, r in ipairs(hearts) do
			local n = i * 10
			local on = n > level and gx(n - 1) - meX > 14
			if on then
				r.rim:ClearAllPoints()
				r.rim:SetPoint("CENTER", page.ridge, "BOTTOMLEFT", gx(n - 1), gy(cum[n - 1]))
				K.paint(r.rim, skin.goal, 1) K.paint(r.fill, skin.ground, 1)
			end
			showIf(r.rim, on) showIf(r.fill, on)
		end
		local star = page.star
		star:ClearAllPoints()
		star:SetPoint("CENTER", page.ridge, "BOTTOMLEFT", gx(CAP - 1), gy(cum[CAP - 1]))
		D.shape(star, "star", squat and 34 or 54)
		K.paint(star, skin.light and skin.accent or skin.text, 1)
		page.capGlow:ClearAllPoints()
		page.capGlow:SetPoint("CENTER", star, "CENTER")
		page.capGlow:SetSize(squat and 70 or 120, squat and 70 or 120)
		tint(page.capGlow, skin.light and skin.accent or skin.lit, skin.light and 0.2 or 0.6)
		local run = live.streak or 0
		for i, tw in ipairs(page.twinkles) do
			local e = embers[level - i]
			if run >= 2 and i <= run and e and not live.tight then
				tw:ClearAllPoints()
				tw:SetPoint("CENTER", e, "CENTER")
				tint(tw, gem, 0)
				if not tw:IsShown() then
					tw:Show()
					if tw.anim and not page.fresh and page.ridge:IsVisible() then K.play(tw.anim) end      -- a run that began while you watch
				end
			elseif tw:IsShown() then
				tw:Hide()
				if tw.anim then pcall(tw.anim.Stop, tw.anim) end
			end
		end
		-- the best finish: a fine dotted gold line, two dots a level, seen from where it leaves your own
		local used = 0
		if R.bestSaid then
			for L = level + 1, CAP - 1 do
				local a0, b0 = gy(R.best[L - 1] or cum[L - 1]), gy(R.best[L])
				local gap = gy(cum[L]) - b0
				if gap > 1.5 and (L < CAP - 1 or gap > (squat and 19 or 29)) then      -- (the last of it only where it ends clear of the star)
					for half = 1, 2 do
						used = used + 1
						local d = bestDots[used]
						if not d then
							d = D.mark(page.lights, "bead", 4, "BORDER")
							bestDots[used] = d
						end
						d:ClearAllPoints()
						d:SetPoint("CENTER", page.ridge, "BOTTOMLEFT", gx(L - 1 + half / 2), a0 + (b0 - a0) * half / 2)
						K.paint(d, gem, math.min(0.75, gap / 8))
						d:Show()
					end
				end
			end
		end
		for k = used + 1, #bestDots do bestDots[k]:Hide() end
		local ends = R.bestSaid and gy(cum[CAP - 1]) - gy(R.best[CAP - 1]) > (squat and 19 or 29)
		if ends then
			page.bestEnd:ClearAllPoints()
			page.bestEnd:SetPoint("CENTER", page.ridge, "BOTTOMLEFT", gx(CAP - 1), gy(R.best[CAP - 1]))
			K.paint(page.bestEnd, gem)
		end
		showIf(page.bestEnd, ends)
		-- the mouse finds a level by the line itself: over it, or anywhere under it
		for L = 1, CAP - 1 do
			local h = hits[L]
			h:ClearAllPoints()
			h:SetPoint("BOTTOMLEFT", page.ridge, "BOTTOMLEFT", gx(L - 1), -4)
			h:SetSize(slot, gy(cum[L]) + 20)
		end
		K.paint(page.ridgeBase, skin.line, 0.26)
		-- the summit's words first; yours step aside for them
		local capX, capY = gx(CAP - 1), gy(cum[CAP - 1])
		do
			local m, b = marks[#marks - 1], marks[#marks]
			local x = capX - (squat and 20 or 24)
			m.k:ClearAllPoints() b.k:ClearAllPoints()
			m.k:SetText(atCap and ("You, level %d"):format(CAP) or guessing and ("Level %d"):format(CAP) or ("Level %d in %s of play"):format(CAP, S.long(left)))
			if x - (m.k:GetStringWidth() or 0) < (live.tight and gx(level) or 0) + 8 then m.k:SetText((m.k:GetText() or ""):gsub(" of play$", "")) end
			b.k:SetText(bp and "Best possible in " .. S.long(bp) or "")
			local base = capY + under + (R.bestSaid and 19 or 0)
			m.k:SetPoint("BOTTOMRIGHT", page.ridge, "BOTTOMLEFT", x, base)
			-- under them, in gold: the fastest finish still possible
			b.k:SetPoint("BOTTOMRIGHT", page.ridge, "BOTTOMLEFT", x, capY + under - 2)
			K.ink(m.k, skin.text) K.ink(b.k, gold)
			m.k:Show() m.v:Hide() b.k:SetShown(R.bestSaid) m.stem:Hide()
			local w = math.max(m.k:GetStringWidth() or 0, R.bestSaid and (b.k:GetStringWidth() or 0) or 0)
			local cb = live.capBox or {}
			live.capBox = cb
			cb[1], cb[2] = x - w, capY + under - 6
			veil(page.capVeil, x - w, x, capY + under - 2, base + 24, true)
		end
		-- you
		tint(page.youGlow, skin.accent, 0.9)
		K.paint(page.youDot, skin.warm, 1)
		K.paint(page.youCore, skin.text, 1)
		K.paint(page.pinRing, skin.text, 0.95)
		page.youText:SetText(atCap and "" or ("You, level %d"):format(level))
		K.ink(page.youText, skin.text)
		raceWords(page, level)
		placeYou(page, level, f, onLevel)
		-- every ten: behind you, when you got there (under the foot); ahead, a flag with when you will
		local toNext = S.toLevel()
		local flags = 0
		for _, m in ipairs(marks) do
			local t = m.level
			if t and t < CAP then
				local x, y = gx(t - 1), gy(cum[t - 1])
				m.stem:ClearAllPoints()
				m.stem:SetPoint("BOTTOM", page.ridge, "BOTTOMLEFT", x, 0)
				m.stem:SetHeight(math.max(1, y - 2))
				K.paint(m.stem, skin.line, 0.16)
				m.stem:Show()
				local said, side = not guessing, nil
				if t > level then
					m.k:ClearAllPoints() m.v:ClearAllPoints()
					m.k:SetText(("Level %d"):format(t))
					m.v:SetText(said and ("in " .. ((t == level + 1 and toNext) and mins(toNext) or S.long(cum[t - 1] - cum[level - 1] - onLevel))) or "")
					K.ink(m.k, skin.soft) K.ink(m.v, skin.text)
					-- A flag stands where nothing else is written: under the line, beside its own stem; low on the
					-- climb there is no room there, so it goes over the line, toward you or on the far side, lifted
					-- clear of the dashes; and with no room there either it is left out (the mouse on the line still
					-- says it).
					local w = math.max(m.k:GetStringWidth() or 0, said and (m.v:GetStringWidth() or 0) or 0)
					local tall = said and 36 or 18
					local by = (R.bestSaid and math.min(y, gy(R.best[t - 1] or cum[t - 1]) + 6) or y) - 12 - tall
					if by >= 5 and x + 12 + w <= R.w and freeFor(x + 4, x + 12 + w, by, by + tall, flags) then
						side = "UNDER"
					else
						by = y + 14
						if x - 5 - w > 0 and freeFor(x - 5 - w, x + 2, y + 5, by + tall, flags) then
							side = "RIGHT"                 -- its words end at the stem
						elseif x + 5 + w <= R.w then
							local far = math.min(CAP - 1, math.floor((x + 5 + w) / slot) + 1)
							by = math.max(y + 14, gy(cum[far] or 0) + 8)
							if freeFor(x - 2, x + 5 + w, y + 5, by + tall, flags) then side = "LEFT" end
						end
					end
					if side then
						local right = side == "RIGHT"
						local ax = right and (x - 6) or (x + (side == "UNDER" and 12 or 6))
						local foot, head = right and "BOTTOMRIGHT" or "BOTTOMLEFT", right and "TOPRIGHT" or "TOPLEFT"
						m.k:SetJustifyH(right and "RIGHT" or "LEFT") m.v:SetJustifyH(right and "RIGHT" or "LEFT")
						if said then
							m.v:SetPoint(foot, page.ridge, "BOTTOMLEFT", ax, by)
							m.k:SetPoint(foot, m.v, head, 0, 0)
						else
							m.k:SetPoint(foot, page.ridge, "BOTTOMLEFT", ax, by)
						end
						if side ~= "UNDER" then m.stem:SetHeight(by + tall - 4) end
						flags = flags + 1
						local fb = flagBoxes[flags]
						if not fb then fb = {} flagBoxes[flags] = fb end
						if right then fb[1], fb[2] = ax - w, x + 2 else fb[1], fb[2] = x - 2, ax + w end
						fb[3], fb[4] = by, by + tall
					end
				end
				showIf(m.k, side) showIf(m.v, side and said)
				local fb = side and flagBoxes[flags]
				if fb then veil(m.veil, fb[1], fb[2], fb[3], fb[4], true) else m.veil:Hide() end
				if m.under then
					m.under:ClearAllPoints()
					m.under:SetPoint("TOP", page.ridge, "BOTTOMLEFT", x, -24)
					local when = t <= level and R.sure[t - 1] and not live.tight and S.long(cum[t - 1]) or ""
					m.under:SetText(when ~= "" and when .. " played" or "")
					if (m.under:GetStringWidth() or 0) + 8 > slot * 10 then m.under:SetText(when) end
					K.ink(m.under, skin.sub)
				end
			end
		end
		for i, t in ipairs(axis) do
			t:ClearAllPoints()
			t:SetPoint("TOP", page.ridge, "BOTTOMLEFT", gx(i * 10 - 1), -6)
			K.ink(t, i * 10 <= level and skin.soft or skin.sub)
		end
		K.ink(page.axisOne, skin.soft)
		paintKey(page, tones, atCap)
		paintSky(page, skin)
	end

	-- ------------------------------------------------------------ the live beat
	-- Once a second while the climb is open: the time on this
	-- level, what it says about it, where its time went, and where you stand. A level-up takes a full draw instead.
	function climb.tick(page)
		local level, onLevel = live.level, S.onLevel()
		paintClock(page, level, onLevel)
		if level >= S.CAP then return end
		paintSpent(page, level)
		local left = live.goal and live.goal - onLevel
		if onLevel - (live.saidAt or 0) >= 5 or onLevel < (live.saidAt or 0) or left and left < 61 and left > -61 then paintNow(page, level, onLevel) end
		local f = frac()
		if math.abs(f - (live.frac or 0)) > 0.003 or onLevel - (live.placedAt or 0) >= 30 then placeYou(page, level, f, onLevel) end
		local d = S.liveDelta()
		if live.g and (d or false) ~= live.d then raceWords(page, level) placeYou(page, level, f, onLevel) end
	end

	-- Opening it: the climb draws itself in from level 1 (one frame widening, nothing laid
	-- again), then its words settle. With motion off, or on a client that cannot cut a frame's
	-- pieces to its edge, it is simply there.
	local function land(page)
		page.wipe:SetScript("OnUpdate", nil)
		page.wipe:SetWidth(R.w + EDGE)
	end
	local function reveal(page)
		local wipe = page.wipe
		if not (NR.opt("motion") and wipe.SetClipsChildren and wipe:IsVisible()) then
			land(page)
			page.over:SetAlpha(1)
			return
		end
		local at, dur, worded = 0, 0.75, false
		local turn = (page.turn or 0) + 1      -- an older opening's safety net leaves a newer opening alone
		page.turn = turn
		wipe:SetWidth(1)
		page.over:SetAlpha(0)
		wipe:SetScript("OnUpdate", function(self, dt)
			at = at + (dt or 0.016)
			local k = math.min(1, at / dur)
			self:SetWidth(math.max(1, (R.w + EDGE) * (1 - (1 - k) * (1 - k))))       -- quick at first, settling
			if not worded and k >= 0.5 then worded = true K.fade(page.over, 0, 1, 0.35) end
			if k >= 1 then land(page) end
		end)
		if C_Timer and C_Timer.After then      -- and if nothing ticks, it still lands
			C_Timer.After(dur + 0.6, function()
				if page.turn ~= turn then return end
				if wipe:GetScript("OnUpdate") then land(page) end
				if not K.fadingNow(page.over) then page.over:SetAlpha(1) end
			end)
		end
	end
	local function wake(page)
		for _, m in ipairs(moving) do
			if m.of:IsShown() then K.play(m.g) end       -- a ripple with no run of bests to pass along stays still
		end
		reveal(page)
	end
	local function rest(page)
		for _, m in ipairs(moving) do pcall(m.g.Stop, m.g) end
		page.turn = (page.turn or 0) + 1
		land(page)
		page.over:SetAlpha(1)
		page.pin:Hide()
	end

	function climb.draw(page, c, bests, level, skin)
		climb.page = page
		local onLevel = S.onLevel()
		local eff, hours = S.efficiency()
		local soon, _, far = S.forecast()      -- (a bare _ would be everyone's: the game then blames us for its own buttons)
		ahead, guess = soon, far
		-- the level you are on goes by the same guess as the sentence about it
		local toNext = level < S.CAP and S.toLevel()
		if toNext then ahead[level] = toNext * 60 end
		page.note:SetText(level >= S.CAP and "The steeper the line, the longer the level took." or "The steeper the line, the longer a level takes.")
		K.ink(page.clock.v, skin.text) K.ink(page.clock.k, skin.soft)
		paintNow(page, level, onLevel)
		paintRidge(page, c, bests, level, onLevel)
		paintClock(page, level, onLevel)
		-- where the time went
		page.spentHead:SetText(level >= S.CAP and ("Where your time went on the way to %d"):format(S.CAP) or ("Where your time went on level %d"):format(level))
		X.fit(page.spentHead, live.headRoom, "title", "head", "body")
		K.ink(page.spentHead, skin.text)
		page.spent.stale, live.few = true, nil
		local all = paintSpent(page, level)
		-- a level begun before Embertrace counted: the bar holds less than the clock says
		local late = level < S.CAP and onLevel - all > 60
		page.soon:SetText(level >= S.CAP and "These levels are from before Embertrace counted where the time goes." or late and "Counting from now on. This fills in as you play." or "This fills in as you play.")
		page.spentNote:SetText(late and not live.few and "(only since the update)" or "")
		K.ink(page.spentNote, skin.sub) K.ink(page.soon, skin.sub)
		page.spentNote:SetShown((page.spentHead:GetStringWidth() or 0) + 10 + (page.spentNote:GetStringWidth() or 0) <= live.headRoom)
		-- what each figure means, and what to do about it
		page.clock:explain(level >= S.CAP and "The whole way" or "On this level", level >= S.CAP and "All your time played on the way up. Breaks and AFK time don't count."
			or "Time played since you reached this level. Breaks and AFK time don't count, flights do.")
		page.now:explain("How this level is going", level >= S.CAP and "" or "The time to your next level goes by your last 15 minutes. Handing in several quests at once cuts it down fast.")
		page.now:SetShown(level < S.CAP)
		page.rate:explain("Your pace right now", "Your XP per hour, going by the last 15 minutes. It goes up while you quest and drops while you shop or travel.")
		page.key[4]:explain("The way ahead", eff and ("How long it takes at the pace you've kept over %s with Embertrace, the latest levels counting most."):format(S.long((hours or 0) * 3600))
			or "Until you've quested for half an hour, the line ahead shows a typical pace.")
		page.key[5]:explain("Best possible", "The fastest you could still get to " .. S.CAP .. ": each level from here at your best time for it on any character, or at your pace now where that is quicker.")
		-- the summit glints in the look's gold; a level finished while you watch flares once
		tint(page.flare, live.gem, 0)
		for _, sp in ipairs(page.sparks) do tint(sp, skin.lit, 0) end
		local was = climb.was
		climb.was = level
		if was and level == was + 1 and embers[was] and page.ridge:IsVisible() then
			page.flare:ClearAllPoints()
			page.flare:SetPoint("CENTER", embers[was], "CENTER")
			K.play(page.flareAnim)
		end
		if page.fresh then
			page.fresh = nil
			wake(page)
		end
	end

	function climb.layout(page, w, h, under)
		local L = Book.INK_L
		local all = w - L - Book.PANE_R
		-- a low page sets the time small, so the climb keeps its height; a narrow one puts the climb under it
		local low, slim = h < 560, all < 700
		local brief = h < 620 or slim and h < 700
		live.w, live.h, live.over = w, h, not slim or brief and all >= 600
		live.tight, live.brief = low, brief    -- tight: the foot of the climb names the tens and no more
		live.squat = low or slim
		R.room = slim and 28 or 48
		-- from the foot up: where the time went, its heading, what the marks are, the tens; what is left is the climb's
		local rowsN = all >= 760 and 1 or all >= 450 and 2 or 3
		local step = low and 20 or 24
		local stripY = h - (low and 44 or 82) - (rowsN - 1) * step
		local headY = stripY - (low and 18 or 25)
		live.keyY = not low and headY - 39 or nil
		local ground = low and headY - 42 or live.keyY - 64
		live.ground = ground
		page.spent:place(L, stripY, all, 6 / rowsN, step)
		page.spentHead:ClearAllPoints()
		page.spentHead:SetPoint("LEFT", page, "TOPLEFT", L, -headY)
		page.learned:ClearAllPoints()
		page.learned:SetPoint("RIGHT", page, "TOPRIGHT", -Book.PANE_R, -headY)
		live.headRoom = all - (page.learned:GetWidth() or 0) - 16
		-- the time and what it says, from the top
		local y = brief and (under and 92 or 64) or 100       -- (a low page gives the line under its title to the time)
		local t = page.clock
		sized(t.v, brief and 30 or 54)
		role(t.k, brief and "small" or "yards")
		t:SetHeight(brief and 30 or 56)
		t.k:ClearAllPoints()
		t.k:SetPoint("BOTTOMLEFT", t.v, "BOTTOMRIGHT", brief and 9 or 14, brief and 3 or 8)
		t:ClearAllPoints()
		t:SetPoint("TOPLEFT", page, "TOPLEFT", L, -y)
		role(page.headline, "title")
		if not brief then sized(page.headline, 22) end
		page.headline:ClearAllPoints()
		page.headline:SetPoint("LEFT", page, "TOPLEFT", L, -(y + (brief and 48 or 80)))
		page.sentence:ClearAllPoints()
		page.sentence:SetPoint("LEFT", page, "TOPLEFT", L, -(y + (brief and 69 or 106)))
		page.nowW = live.over and math.floor(all * 0.56) or all
		page.goalW = math.min(330, math.floor(all * 0.6))
		page.goal:ClearAllPoints()
		page.goal:SetPoint("LEFT", page, "TOPLEFT", L, -(y + 130))
		page.goal:SetSize(page.goalW, 14)
		live.noBar = brief
		page.rate:ClearAllPoints()
		live.rateY = not brief and y + 154 or nil
		if brief then page.rate:SetPoint("BOTTOMLEFT", t, "BOTTOMRIGHT", 22, 2) end
		page.rate:SetHeight(20)
		page.now:ClearAllPoints()
		page.now:SetPoint("TOPLEFT", page, "TOPLEFT", L, -(y + (brief and 37 or 66)))
		page.now:SetSize(page.goalW, brief and 42 or 76)
		local foot = y + (brief and 81 or 166)
		live.figY = ground - foot
		local top = live.over and 54 or foot + 6
		R.w, R.h = all, math.max(60, ground - top)
		page.ridge:ClearAllPoints()
		page.ridge:SetPoint("BOTTOMLEFT", page, "TOPLEFT", L, -ground)
		page.ridge:SetSize(all, R.h)
		page.wipe:SetHeight(R.h + EDGE + FOOT)
		if not page.wipe:GetScript("OnUpdate") then page.wipe:SetWidth(all + EDGE) end      -- mid-opening, its width is the opening's to set
	end

	function climb.build(page, host)
		page.sky = {}                          -- the mountain in two strips (the left one fades in), the shade at its foot, and the one over it
		for i = 1, 4 do page.sky[i] = i < 3 and page:CreateTexture(nil, "BACKGROUND", nil, -6) or K.flat(page, "BACKGROUND", i == 3 and -5 or -4) end
		D.round(page, page.sky[2], 10, "right")      -- (just inside the window's own corner)
		D.round(page, page.sky[4], 10, "right")
		-- how this level is going
		page.clock = K.stat(host)
		role(page.clock.v, "clock") role(page.clock.k, "yards")
		page.clock.v:ClearAllPoints() page.clock.k:ClearAllPoints()
		page.clock.v:SetPoint("TOPLEFT")
		page.headline, page.sentence = K.text(host, "title"), K.text(host, "body")
		page.headline:SetWordWrap(false) page.sentence:SetWordWrap(false)
		local goal = CreateFrame("Frame", nil, host)
		page.goal = goal
		page.goalTrough, page.goalFill = K.flat(goal, "BACKGROUND"), K.flat(goal, "BORDER")
		page.goalTrough:SetPoint("LEFT") page.goalTrough:SetPoint("RIGHT", -2, 0)
		page.goalFill:SetPoint("LEFT")
		page.goalTrough:SetHeight(4) page.goalFill:SetHeight(4)
		page.goalGem = D.mark(goal, "gem", 14)
		page.goalGem:SetPoint("CENTER", goal, "RIGHT", 0, 0)
		page.goalText = K.text(goal, "body")
		page.goalText:SetPoint("LEFT", goal, "RIGHT", 14, 0)
		page.rate = K.stat(host)
		role(page.rate.v, "press") role(page.rate.k, "body")
		page.rate.v:ClearAllPoints() page.rate.k:ClearAllPoints()
		page.rate.v:SetPoint("LEFT")
		page.now = X.spot(host)
		-- the climb
		local ridge = CreateFrame("Frame", nil, host)
		page.ridge = ridge
		page.ridgeBase = K.flat(ridge, "ARTWORK")
		page.ridgeBase:SetPoint("BOTTOMLEFT", 0, 1) page.ridgeBase:SetPoint("BOTTOMRIGHT", 0, 1)
		K.thin(page.ridgeBase, "h", 1)
		local wipe = CreateFrame("Frame", nil, ridge)        -- what the opening uncovers, left to right: the line, its light, the marks
		wipe:SetPoint("BOTTOMLEFT", 0, -FOOT)
		if wipe.SetClipsChildren then wipe:SetClipsChildren(true) end
		page.wipe = wipe
		local lights = CreateFrame("Frame", nil, wipe)       -- the marks lie over the line
		lights:SetAllPoints()
		lights:SetFrameLevel((wipe:GetFrameLevel() or 1) + 1)
		page.lights = lights
		local over = CreateFrame("Frame", nil, ridge)        -- words, flags, you and the mouse lie over it all
		over:SetAllPoints()
		over:SetFrameLevel((ridge:GetFrameLevel() or 1) + 4)
		page.over = over
		local function line(thick)               -- made the way the Journey makes its lines
			local l = wipe:CreateLine(nil, "BORDER")
			l:SetDrawLayer("BORDER", 1)
			l:SetThickness(thick)
			l:Hide()
			return l
		end
		local function glow(parent, px, layer, sub)
			local t = parent:CreateTexture(nil, layer, nil, sub)
			t:SetTexture(D.ART .. "glow")
			t:SetSize(px, px)
			return t
		end
		for L = 1, S.CAP - 1 do
			if wipe.CreateLine then segs[L] = line(3) end
			halos[L] = glow(wipe, 30, "BACKGROUND")
			halos[L]:Hide()
			embers[L] = D.mark(lights, "bead", 6)
			embers[L]:Hide()
			local hit = CreateFrame("Frame", nil, over)
			hit.level = L
			hit:EnableMouse(true)
			hit:SetScript("OnEnter", hitEnter)
			hit:SetScript("OnLeave", hitLeave)
			hit:SetScript("OnMouseUp", NR.timed(hitClick))
			hits[L] = hit
		end
		for i = 1, math.floor((S.CAP - 1) / 10) do
			local r = { rim = D.mark(lights, "bead", 10, "ARTWORK", 1), fill = D.mark(lights, "bead", 7, "ARTWORK", 2) }
			r.fill:SetPoint("CENTER", r.rim, "CENTER")
			hearts[i] = r
		end
		page.star, page.bestEnd = D.mark(lights, "star", 54), D.mark(lights, "bead", 8)
		if wipe.CreateLine then page.nowLit, page.nowDash = line(3), line(1.8) end
		page.axisOne = K.text(host, "body")
		page.axisOne:SetPoint("TOPLEFT", ridge, "BOTTOMLEFT", 0, -6)
		page.axisOne:SetText("Level 1")
		for i = 1, math.floor(S.CAP / 10) do
			axis[i] = K.text(host, "body", "OVERLAY", "CENTER")
			axis[i]:SetText(i * 10)
		end
		-- every ten and the cap, then the best finish: the words that stand on the climb
		local function words(kind, kindV, t)
			local m = { level = t, k = K.text(over, kind, "OVERLAY", "RIGHT"), v = K.text(over, kindV, "OVERLAY", "RIGHT") }
			marks[#marks + 1] = m
			if not t then return end
			m.stem = K.flat(ridge, "BORDER")
			K.thin(m.stem, "w", 1)
			if t < S.CAP then m.under, m.veil = K.text(host, "small", "OVERLAY", "CENTER"), glow(ridge, 40, "BACKGROUND") end
		end
		for t = 10, S.CAP - 1, 10 do words("body", "press", t) end
		words("head", "body", S.CAP)
		words("press", "press")
		page.marks, page.hits, page.axis, page.embers = marks, hits, axis, embers
		local you = CreateFrame("Frame", nil, over)
		you:SetSize(12, 12)
		page.you = you
		page.youGlow = glow(you, 62, "BACKGROUND")
		page.youGlow:SetPoint("CENTER")
		page.youDot = D.mark(you, "gem", 19, "ARTWORK", 1)
		page.youDot:SetPoint("CENTER")
		page.youCore = D.mark(you, "rim", 19, "ARTWORK", 2)
		page.youCore:SetPoint("CENTER")
		-- What moves while the page is open, all of it the game's own animations (no code runs per
		-- frame): your light breathes, three sparks rise from it, the summit glints. They play only
		-- while the page is shown, and not at all with motion off. Each is written in the alphas
		-- it should show, from the one it rests at (see tint).
		local function moves(piece, recipe)
			local g = K.anim(piece, recipe)
			if g then
				moving[#moving + 1] = { g = g, of = piece }
				piece.anim = g
			end
		end
		moves(page.youGlow, function(g)
			g:SetLooping("BOUNCE")
			local a = g:CreateAnimation("Alpha")
			a:SetFromAlpha(0.9) a:SetToAlpha(0.5)
			a:SetDuration(1.8)
			a:SetSmoothing("IN_OUT")
		end)
		page.sparks = {}
		for i, at in ipairs({ { -5, 0 }, { 4, 0.8 }, { 0, 1.7 } }) do
			local sp = D.mark(you, "bead", 4, "OVERLAY", 2)
			sp:SetPoint("CENTER", at[1] * 0.4, 3)
			sp:SetAlpha(0)                            -- seen only while it rises
			page.sparks[i] = sp
			moves(sp, function(g)
				g:SetLooping("REPEAT")
				local up = g:CreateAnimation("Translation")
				up:SetOffset(at[1], 26)
				up:SetDuration(2.2) up:SetStartDelay(at[2])
				up:SetSmoothing("OUT")
				local a = g:CreateAnimation("Alpha")
				a:SetFromAlpha(0.85) a:SetToAlpha(0)
				a:SetDuration(2.2) a:SetStartDelay(at[2])
			end)
		end
		-- the summit glints, slowly
		page.capGlow = glow(lights, 120, "BACKGROUND")
		moves(page.capGlow, function(g)
			g:SetLooping("BOUNCE")
			local a = g:CreateAnimation("Alpha")
			a:SetFromAlpha(0.6) a:SetToAlpha(0.3)
			a:SetDuration(2.6)
			a:SetSmoothing("IN_OUT")
		end)
		-- a run of new bests is alive: a ripple of gold passes along its marks, toward you
		page.twinkles = {}
		for i = 1, 3 do
			local tw = glow(lights, 26, "BORDER")
			tw:SetAlpha(0)                            -- seen only while it passes
			tw:Hide()
			page.twinkles[i] = tw
			moves(tw, function(g)
				g:SetLooping("REPEAT")
				local up = g:CreateAnimation("Alpha")
				up:SetOrder(1)
				up:SetFromAlpha(0) up:SetToAlpha(0.9)
				up:SetDuration(0.5) up:SetStartDelay((3 - i) * 0.35)
				up:SetSmoothing("OUT")
				local down = g:CreateAnimation("Alpha")
				down:SetOrder(2)
				down:SetFromAlpha(0.9) down:SetToAlpha(0)
				down:SetDuration(1.1) down:SetEndDelay(1.6 + (i - 1) * 0.35)
				down:SetSmoothing("IN")
			end)
		end
		-- a level finished while you watch: its mark flares once
		page.flare = glow(over, 34, "OVERLAY")
		page.flare:SetAlpha(0)
		page.flareAnim = K.anim(page.flare, function(g)
			local sc = g:CreateAnimation("Scale")
			if sc.SetScaleFrom then sc:SetScaleFrom(0.4, 0.4) sc:SetScaleTo(2.6, 2.6) else sc:SetFromScale(0.4, 0.4) sc:SetToScale(2.6, 2.6) end
			sc:SetDuration(0.9)
			sc:SetSmoothing("OUT")
			local a = g:CreateAnimation("Alpha")
			a:SetFromAlpha(1) a:SetToAlpha(0)
			a:SetDuration(0.9)
		end)
		page.youVeil, page.capVeil = glow(ridge, 40, "BACKGROUND"), glow(ridge, 40, "BACKGROUND")
		page.youText = K.text(over, "head", "OVERLAY", "RIGHT")
		page.race = K.text(over, "body", "OVERLAY", "RIGHT")
		-- the race is a button: whom to race
		local pick = CreateFrame("Button", nil, over)
		page.pick = pick
		pick:SetFrameLevel((over:GetFrameLevel() or 1) + 2)
		pick.mark = K.glyph(pick, "unfold", 13, "ARTWORK")
		pick.mark:SetPoint("CENTER", pick, "RIGHT", -8, -1)
		pick:SetScript("OnEnter", function(self) K.paint(self.mark, NR.skin().accent) K.tip(self, "Race another character", "Click to pick whose times you race. The card shows it too.", "ANCHOR_TOP") end)
		pick:SetScript("OnLeave", function(self) K.paint(self.mark, NR.skin().sub) K.hideTip() end)
		pick:SetScript("OnClick", NR.timed(pickRace))
		local pin = CreateFrame("Frame", nil, over)           -- the ring on the mark the mouse is asking about
		pin:SetSize(18, 18)
		pin:Hide()
		page.pin = pin
		page.pinRing = K.glyph(pin, "ring", 18, "OVERLAY")
		page.pinRing:SetPoint("CENTER")
		page.pinLine = K.flat(pin, "ARTWORK")
		page.pinLine:SetPoint("TOP", pin, "CENTER", 0, -9)
		K.thin(page.pinLine, "w", 1)
		page.pinNum = K.text(pin, "body", "OVERLAY", "CENTER")
		page.pinNum:SetPoint("TOP", page.pinLine, "BOTTOM", 0, -6)
		-- what the marks and lines are
		page.key = {}
		for i, it in ipairs({ { "gold", "new best", 12 }, { "good", "your best", 8 }, { "slow", "slower than your best", 5 }, { "pace", "at your pace", 26 }, { "best", "best possible", 21 } }) do
			local f = X.spot(host)
			f.kind, f.words, f.mark = it[1], it[2], it[3]
			f.bits = {}
			if f.kind == "pace" then
				for j = 0, 2 do f.bits[j + 1] = K.flat(f, "ARTWORK") f.bits[j + 1]:SetSize(6, 2) f.bits[j + 1]:SetPoint("LEFT", j * 10, 0) end
			elseif f.kind == "best" then
				for j = 0, 3 do f.bits[j + 1] = D.mark(f, "bead", 4) f.bits[j + 1]:SetPoint("LEFT", j * 6, 0) end
			else
				f.bits[1] = D.mark(f, f.kind == "gold" and "gem" or "bead", f.mark)
				f.bits[1]:SetPoint("LEFT")
			end
			f.text = K.text(f, "body")
			f.text:SetPoint("LEFT", f.mark + 7, 0)
			page.key[i] = f
		end
		-- where this level's time went
		page.spentHead, page.spentNote, page.soon = K.text(host, "title"), K.text(host, "small"), K.text(host, "body")
		page.spentNote:SetPoint("LEFT", page.spentHead, "RIGHT", 10, -1)
		page.spentHead:SetWordWrap(false)
		page.spent = X.strip(host)
		page.soon:SetPoint("LEFT", page.spent.trough, "LEFT", 0, -4)
		-- What I've learned (Learn.lua): its hover lists it, a click and a second click forget it
		local function sure(b, on)
			b.sure = on and true or nil
			b.t:SetText(on and "Click again to forget it all" or "Learned from your play")
			b:SetWidth(math.ceil(b.t:GetStringWidth() or 100))
		end
		page.learned = K.textButton(host, "Learned from your play", 100, "small", nil, function(b)
			local t = GetTime and GetTime() or 0
			if not b.sure then
				sure(b, true)
				b.armed = t
				if C_Timer and C_Timer.After then C_Timer.After(4, function() sure(b, false) end) end
				return
			end
			if t - (b.armed or 0) < 0.5 then return end      -- (a double click is not a yes)
			sure(b, false)
			NR.learn.forgetAll()
			NR.say("All forgotten for this character. Embertrace starts learning again from here.")
		end)
		page.learned:SetScript("OnEnter", function(b)
			K.ink(b.t, NR.skin().accent)
			local lines = NR.learn and NR.learn.summary() or {}
			NR.tips.box(b, function(t)
				t.title("Learned from your play")
				if #lines == 0 then t.line("Nothing yet. Embertrace learns from how you play.", "quiet") end
				for _, l in ipairs(lines) do t.line(l[1], "text") end
				t.line(" ")
				t.line(#lines > 0 and "These only nudge the guide a little. Click to forget them all on this character." or "These only nudge the guide a little.", "hint")
			end, "ANCHOR_TOP")
		end)
		page.learned.rest = "sub"                               -- (the same ink as the names of the marks)
		sure(page.learned, false)
		-- the first opening wakes it from draw (a new frame is never told it was shown); after that, each showing does
		page.fresh = true
		ridge:SetScript("OnShow", function() if not page.fresh then wake(page) end end)
		ridge:SetScript("OnHide", function() rest(page) end)
	end
end

-- ---------------------------------------------------------------- the page: three parts, and turning between them
X.parts = { climb = climb }                       -- [part] = { build(page, host), layout(page, w, h, under), draw(page, c, bests, level, skin), tick(page) or nil }
X.VIEWS = { { "climb", "The climb" }, { "levels", "Every level" }, { "zones", "Zones" } }

-- What you turn to comes up softly, as on Professions; the climb draws itself in instead.
local soft = {}
function X.turn(view)
	local other = view ~= X.view
	X.view = view
	NR.tips.hide()
	Book.redraw()
	local f = X.page and X.page[view]
	if other and f and view ~= "climb" and NR.rewards and NR.rewards.moving() then
		soft[f] = soft[f] or K.arrive(f, 0.18, 4, nil, true)
		soft[f]()
	end
end

local function tick(page)
	if not Book.isOpen("splits") then return false end
	-- a new level, a new look (or its colours shifted with the country): draw it all
	if (UnitLevel("player") or 1) ~= live.level or NR.skin() ~= live.skin or NR.skin().accent ~= live.accent then Book.redraw() return end
	local part = X.parts[X.view]
	if not part or part.bad or not part.tick then return false end      -- nothing on it runs with the clock
	part.tick(page)
end

local function draw(page)
	local c, bests, level, skin = read()
	X.page = page
	local under = page.tabs:paint(skin, X.view)
	page.note:SetShown(not under and not (X.view == "climb" and live.brief))
	local part = X.parts[X.view]
	for key, its in pairs(X.parts) do showIf(page[key], key == X.view and not its.bad) end
	if X.view ~= "climb" then for _, t in ipairs(page.sky or {}) do t:Hide() end end
	-- a part that can't be shown says so under the tabs, and the others go on
	local fine = part and not part.bad and (NR.try(part.draw, page, c, bests, level, skin) or part.drawn)
	if fine then part.drawn = true else page.note:Hide() if part then page[X.view]:Hide() end end
	Book.sorry(page, not fine and (part and "part" or "files") or nil)
	page.beat = page.beat or function() return tick(page) end
	if fine and part.tick then S.follow("splits", page.beat) end
end

local function layout(page, w, h)
	local under = page.tabs:place(w, "Level splits")
	for _, part in pairs(X.parts) do
		if part.bad ~= "build" then part.bad = not NR.try(part.layout, page, w, h, under) and "layout" or nil end
	end
end

local function build(page)
	page.tabs = K.tabs(page, X.VIEWS, X.turn)
	for key, part in pairs(X.parts) do
		local host = CreateFrame("Frame", nil, page)
		host:SetAllPoints()
		host:SetFrameLevel((page:GetFrameLevel() or 1) + 1)
		host:Hide()
		page[key] = host
		if not NR.try(part.build, page, host) then part.bad = "build" end
	end
end

-- still: the page shows nothing of the guide, so a guide change leaves it alone (the XP batch,
-- a level-up and the live beat redraw it; the beat also sees a new look)
Book.add("splits", { label = "Splits", glyph = "clock", title = "Level splits", name = "NakisRoadSplits", build = build, layout = layout, draw = draw, still = true })
