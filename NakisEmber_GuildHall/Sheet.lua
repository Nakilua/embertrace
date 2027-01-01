-- Sheet.lua: the open papers people read and press: one errand or offer ("errand"), how to pay it ("pay"), a note at the end ("note").
-- Every word of an errand and every button comes from U.say.sheet(v). Here they only get their places:
--   from the top   who asks, its name, the story, what is wanted, what it pays
--   from the foot  the buttons, always starting at the same spot; the small words at their right; what it waits for; the four diamonds
-- What is missing leaves no hole. What is too much first takes the gaps, then one size of letters, and only then the upper part scrolls.
-- A press is answered by the same paper: the diamonds keep their spot from "Take it on" to "Paid", what has to move glides, what is new comes softly.
-- A press within 0.2 s after the paper opened, or 0.4 s after its buttons changed, counts for nothing and makes no sound: it was meant
-- for what stood there before.
local NR = _G.EmbertraceGuildHost
if not NR or not NR.guild or not NR.guild.hall then return end
local U, K, D = NR.guild, NR.kit, NR.dusk
local P, B, S, T, M = U.hall, U.board, U.say, U.things, U.people
local C = P.C
local max, min = math.max, math.min
local STILL, OPENED = 0.4, 0.2
local function short(n) return M.short(n) end

-- ---------------------------------------------------------------- small things all three use
local BIG = { h1 = 30, say = 17.5, i = 15.5, j = 18.5, h2 = 17.5, coin = 25, foot = 14.5, ic = 46, gap = 15, lead = 8, under = 7, act = 44, side = 13, rail = 100, line = 6 }
local LOW = { h1 = 24, say = 16, i = 15, j = 17, h2 = 17.5, coin = 20, foot = 14.5, ic = 38, gap = 9, lead = 3, under = 4, act = 40, side = 11, rail = 84, line = 1 }
-- rail: how high over the foot the diamonds stand. Under them fit the buttons and one line over those: what nearly every state needs
local GAPS = { [0] = 1, 0.78, 0.55, 0.4, 0.9, 0.5 }
local function sizes(g, tighter)          -- tighter: 0 as drawn, 1 to 3 smaller gaps, 4 and 5 smaller letters
	local z, k = {}, GAPS[tighter]
	for name, n in pairs(g.tight and LOW or BIG) do z[name] = n end
	z.gap, z.lead, z.under = z.gap * k, z.lead * k, z.under * k
	if tighter > 3 then z.h1, z.say, z.i, z.j, z.h2, z.foot, z.ic = z.h1 - 4, z.say - 1.5, z.i - 1.5, z.j - 1.5, z.h2 - 1.5, z.foot - 1, z.ic - 6 end
	return z
end
local function lay(fs, size, x, y, w)     -- words at x, y (down), as wide as w -> how tall they are
	P.size(fs, size)
	fs:ClearAllPoints()
	fs:SetPoint("TOPLEFT", fs:GetParent(), "TOPLEFT", P.snap(x, fs), -P.snap(y, fs))
	fs:SetWidth(max(1, w))
	return fs:GetStringHeight() or size
end
local function one(fs, size, x, y, w, least)      -- the same, but on one line if any size down to `least` allows it
	P.size(fs, size)
	P.fit(fs, w, least)
	fs:ClearAllPoints()
	fs:SetPoint("TOPLEFT", fs:GetParent(), "TOPLEFT", P.snap(x, fs), -P.snap(y, fs))
	fs:SetWidth(max(1, w))
	return fs:GetStringHeight() or size
end
local function put(fs, s) local on = s ~= nil and s ~= "" fs:SetShown(on) if on then fs:SetText(s) end return on end
local function hint(t) if t and U.hint then U.hint(t) end end
local function can(st, still) if GetTime() < st.lock then return false end st.press = GetTime() if not still then P.sound("tap") end return true end      -- (still: the paper's own sound is the answer)
local function open(st, id)               -- -> true when this paper has just been laid here
	if st.on == id then return false end
	for k in pairs(st) do st[k] = nil end
	st.on, st.lock, st.press = id, GetTime() + OPENED, -9
	return true
end
local function changed(st, sig)           -- did the buttons change? -> true, and was it somebody else's doing?
	local was = st.sig
	st.sig = sig
	if was == nil or was == sig then return false end
	st.lock = GetTime() + STILL
	return GetTime() - st.press > 0.6
end
local function leave(what, id, line)      -- this paper has nothing more to say: back to the errand itself, once the drawing is over
	C_Timer.After(0, NR.timed(function()
		if U.page.paper == what and U.page.id == id then U.page.show("errand", id) hint(line) end
	end, "GuildHall sheet"))
end
local function row(s, list, z, g, link)   -- buttons side by side from the left, on the paper's last line -> how wide they are together
	local x
	for try = link and link > 0 and -2 or 0, 8 do      -- (first with room for the small link behind them. A long name: less air in them, then smaller words)
		local close = try == -1 or try > 0
		x = 0
		for i, b in ipairs(list) do
			b.pad = (b.main and (g.tight and 20 or 28) or g.tight and 10 or 14) * (close and 0.6 or 1)
			P.size(b.t, (b.main and 16 or 15) - max(0, try - 1) * 0.5)
			b.t:SetWidth(0)
			b:set(b.says)
			b:ClearAllPoints()
			b:SetPoint("LEFT", s, "BOTTOMLEFT", P.snap(x, b), z.act / 2)
			x = x + b:GetWidth() + (i < #list and (close and 7 or g.tight and 9 or 12) or 0)
		end
		if x <= g.sw - (try < 0 and link or 0) then return x end
	end
	local most, over = g.sw, x              -- a name longer than any: the longest ones are cut, and say it all under the mouse
	while over > g.sw do
		most, over = most - 2, 7 * (#list - 1)
		for _, b in ipairs(list) do over = over + min(most, b:GetWidth()) end
	end
	x = 0
	for i, b in ipairs(list) do
		if b:GetWidth() > most then
			b.about = b.says
			b.t:SetWordWrap(false) b.t:SetWidth(most - 2 * b.pad) b:SetWidth(most)
		end
		b:SetPoint("LEFT", s, "BOTTOMLEFT", P.snap(x, b), z.act / 2)
		x = x + b:GetWidth() + (i < #list and 7 or 0)
	end
	return x
end
local function deed(v)                    -- "Corin brought 20 Peacebloom"
	local b = v.taker and short(v.taker) or "Somebody"
	return v.kind == "k" and b .. " won the fight" or v.kind == "h" and b .. " helped you" or b .. (v.done == "m" and " sent " or v.state == "handed" and v.done ~= "b" and " has " or v.kind == "m" and " made " or " brought ") .. v.title
end

-- The guild's emblem, faint in the paper's upper right corner like the head of a letter. The game's file is its right half, the left one
-- is that seen in a mirror. The tallest of the game's emblems fills its file from 0.187 to 0.867, the widest is 0.78 of it: so much always has room.
local function letterhead(s)
	local a, b = s:CreateTexture(nil, "BACKGROUND"), s:CreateTexture(nil, "BACKGROUND")
	b:SetPoint("TOPRIGHT", a, "TOPLEFT")
	a:SetTexCoord(0, 1, 0, 1) b:SetTexCoord(1, 0, 0, 1)
	local c = { a, b, free = true }
	s.crest = c
	function c:look()
		local file = P.banner.info().emblem
		for _, t in ipairs(self) do
			t:SetShown(file ~= nil and self.free)
			if file then P.pic(t, file) t:SetVertexColor(C.ink[1], C.ink[2], C.ink[3]) t:SetAlpha(0.14) end
		end
	end
	-- Called once the words have their places. y: where the first whole line starts, the emblem ends over it. taken: wax or a stamp has the
	-- corner, or the words scroll. The others: the lines that may reach into it
	function c:lay(g, y, taken, ...)
		local x, foot = g.tight and -84 or -106, y + (g.tight and 16 or 33) + 3      -- (from the paper's own corner)
		local tall = min(g.tight and 96 or 140, (foot - 2) / 0.68)
		a:ClearAllPoints() a:SetPoint("TOPLEFT", s.paper, "TOPRIGHT", P.snap(x, a), P.snap(0.867 * tall - foot, a))
		a:SetSize(tall / 2, tall) b:SetSize(tall / 2, tall)
		self.free = not taken
		local from = s.paper:GetWidth() + x - tall * 0.39 - (g.tight and 30 or 44) - 6
		for i = 1, select("#", ...) do if P.wide((select(i, ...))) > from then self.free = false end end
		self:look()
	end
	P.banner.follow(s, function() c:look() end)
	c:look()
end

-- ---------------------------------------------------------------- what moves. All of it once, and nothing in Calm (P.run then jumps to the end)
local function grow(bar, from, to, of)
	P.run(bar, 0.35, function(k) bar:set(from + (to - from) * (1 - (1 - k) * (1 - k)), of) end)
end
local function light(trail, from, upto)   -- the diamonds after `from` up to where you are now, one after another. The ones before stay lit
	local n = upto - from
	P.run(trail, 0.12 * n, function(k)
		for i, step in ipairs(trail.step) do
			local a = i <= from and 1 or i <= upto and 0.15 + 0.85 * max(0, min(1, k * n - (i - from) + 1)) or 1
			step[1].top:SetAlpha(a) step[1].back:SetAlpha(a)
		end
	end)
end
local function shine(coins)               -- a glint that walks over the coins
	if not P.moving() then return end
	local t = rawget(coins, "glint")
	if not t then
		t = coins:CreateTexture(nil, "OVERLAY")
		t:SetTexture(D.ART .. "lamp") t:SetBlendMode("ADD") t:SetVertexColor(1, 0.9, 0.6)
		coins.glint = t
	end
	local h, w = coins:GetHeight(), coins:GetWidth()
	t:SetSize(h, h)
	local rang = false
	P.run(coins, 0.95, function(k)          -- the stamp first, one beat, then the coins
		k = max(0, k * 0.95 - 0.4) / 0.55
		if k > 0 and not rang then rang = true P.sound("coins") end
		t:SetPoint("CENTER", coins, "LEFT", w * k, 0)
		t:SetAlpha(0.75 * math.sin(math.pi * k))
	end, function() t:SetAlpha(0) end)
end

-- One answer to one press. pieces: everything on the note that may find another place or other words, { o = it }, and: words = what carries
-- its letters, sides = it may also move sideways and change its width (a button), calm = other letters in it are no news (a number that counts)
local function pieces(s, list)
	local all = { moves = CreateFrame("Frame", nil, s) }
	function all:add(o, more) more = more or {} more.o, more.words = o, more.words or o.GetText and o or false self[#self + 1] = more end
	for _, o in ipairs(list) do all:add(o) end
	local function step(k)
		k = (1 - k) * (1 - k)
		for _, p in ipairs(all) do
			if p.go then
				local o = p.o
				o:SetPoint(p.at, p.to, p.corner, p.x + p.dx * k, p.y + p.dy * k)
				if p.sides then o:SetWidth(p.w + p.dw * k) end
				p.soft:SetAlpha(1 + (p.from - 1) * k)
			end
		end
	end
	function all:before()                   -- where they are just now, also in the middle of a move
		for _, p in ipairs(self) do
			local o, _ = p.o
			p.was = o:IsShown()
			p.said = p.words and p.words:GetText() or nil
			p.a, p.b, p.w0 = o:GetAlpha() or 1, p.sides and p.words:GetAlpha() or 1, p.sides and o:GetWidth() or 0
			_, _, _, p.x0, p.y0 = o:GetPoint(1)
		end
	end
	function all:after(first)
		local any = false
		for _, p in ipairs(self) do
			local o = p.o
			p.go = false
			if p.sides then p.words:SetAlpha(1) end
			o:SetAlpha(1)
			if o:IsShown() and not first then
				local other = p.words and not p.calm and p.words:GetText() ~= p.said
				p.at, p.to, p.corner, p.x, p.y = o:GetPoint(1)
				-- new words on the same line go along with the lines around them. A button that would cross half the paper is simply a new one
				local stays = p.was and p.y0 and (p.sides and math.abs(p.x0 - p.x) < 40 or not p.sides and (not other or math.abs(p.y0 - p.y) < 20))
				p.w = p.sides and o:GetWidth() or 0
				p.dx, p.dy, p.dw = stays and p.sides and p.x0 - p.x or 0, stays and p.y0 - p.y or 0, stays and p.sides and p.w0 - p.w or 0
				p.soft = p.sides and stays and p.words or o      -- (a button that stays keeps its ground, only its words are new)
				p.from = (other or not p.was or p.sides and not stays) and 0 or p.soft == o and p.a or p.b
				p.go = p.from < 1 or p.dx ~= 0 or p.dw ~= 0 or math.abs(p.dy) > 0.01
				any = any or p.go
			end
		end
		P.run(self.moves, any and 0.16 or 0, step)
	end
	return all
end

-- ================================================================ one errand
local errand = { seen = {} }          -- seen: the stamps this player has watched coming down
P.sheets.errand = errand
local function press(s, action)
	if not s.st.on or not can(s.st, action == "close" or action == "down") then return end      -- (it came down between press and release)
	U.act.run(action, s.st.on)
	if action == "down" and U.page.paper then P.sound("tap") end      -- (it only asks once more)
end
function errand.build(s)
	s.st = {}
	letterhead(s)
	-- the upper part, in a frame that can scroll when it truly must
	local v = CreateFrame("Frame", nil, s)
	local f = CreateFrame("Frame", nil, v)
	s.view, s.f = v, f
	f:SetSize(1, 1)
	v:SetScript("OnMouseWheel", NR.timed(function(_, d) errand.scroll(s, s.st.roll - d * 36) end, "GuildHall sheet"))
	v.thumb = K.flat(v, "OVERLAY")
	K.paint(v.thumb, C.edge, 0.6)
	v.thumb:SetWidth(3)
	s.top, s.title, s.say = P.word(f, "paper-it", 15.5, "ink2"), P.word(f, "paper", 30), P.word(f, "paper", 17.5)
	s.h1, s.h2 = P.word(f, "paper-sc", 17.5, "rust"), P.word(f, "paper-sc", 17.5, "rust")
	s.icon = P.icon(f, 46)
	s.what, s.where, s.bar = P.word(f, "paper", 18.5), P.word(f, "paper-it", 15.5, "ink2"), P.bar(f, 190)
	s.count, s.none = P.word(f, "paper", 18.5, "ink", "RIGHT"), P.word(f, "paper-it", 15.5, "ink2", "RIGHT")
	s.skill = {}
	for i = 1, 2 do s.skill[i] = { P.icon(f, 38), P.word(f, "paper", 18.5), P.bar(f, 190), P.word(f, "paper", 18.5, "ink", "RIGHT") } end
	s.coins, s.gift = P.coins(f, 25), P.icon(f, 46)
	s.who, s.how = P.word(f, "paper", 18.5), P.word(f, "paper-it", 15.5, "ink2")
	-- the lower part
	s.trail = P.trail(s)
	s.held, s.gem = P.word(s, "paper", 18.5), P.mark(s, 11, "done")
	s.foot = P.word(s, "paper-it", 14.5, "ink2", "RIGHT")
	s.thanks, s.from = P.word(s, "paper-it", 17, "ink", "RIGHT"), P.word(s, "paper-it", 14.5, "ink2", "RIGHT")
	s.col = {}
	s.hide = P.link(s, function(b) press(s, b.does) end, { size = 14.5, sound = false })
	s.main = P.button(s, function(b) press(s, b.does) end, { big = true, sound = false })
	s.main.main = true
	s.side = {}
	for i = 1, 3 do s.side[i] = P.ghost(s, function(b) press(s, b.does) end, { sound = false }) s.side[i].main = false end
	s.soft = pieces(s, { s.top, s.title, s.say, s.h1, s.h2, s.icon, s.what, s.where, s.bar, s.coins, s.gift, s.who, s.how, s.trail, s.held, s.gem.top, s.foot, s.thanks, s.from })
	s.soft:add(s.count, { calm = true }) s.soft:add(s.none, { calm = true }) s.soft:add(s.hide, { words = s.hide.t })
	for _, b in ipairs({ s.main, s.side[1], s.side[2], s.side[3] }) do s.soft:add(b, { words = b.t, sides = true }) end
	-- what hangs on the paper itself
	s.seals = { [false] = P.seal(s, 96), [true] = P.seal(s, 56) }
	s.stamp = P.stamp(s, 25)
	for _, h in ipairs({ s.seals[false], s.seals[true], s.stamp }) do h:SetFrameLevel((s:GetFrameLevel() or 2) + 6) end
	for _, h in pairs(s.seals) do
		h:EnableMouse(true)
		h:SetScript("OnEnter", NR.timed(function(self) K.tip(self, "An officer said yes. The guild bank pays.") end, "GuildHall sheet"))
		h:SetScript("OnLeave", NR.timed(function() NR.tips.leave() end, "GuildHall sheet"))
	end
	s.seals[false]:SetPoint("TOPRIGHT", s.paper, "TOPRIGHT", -40, -2) s.seals[true]:SetPoint("TOPRIGHT", s.paper, "TOPRIGHT", -46, -1)
end
function errand.layout(s, g)
	if s.sw ~= g.sw then s.sw, s.st.gaps, s.st.thanks, s.anew = g.sw, nil, nil, true end      -- (another size of paper: everything simply stands there)
	s.g = g
end
function errand.scroll(s, to)
	local st = s.st
	st.roll = max(0, min(st.over or 0, to))
	s.f:SetPoint("TOPLEFT", s.view, "TOPLEFT", 8, st.roll - 4)
	local tall = s.view:GetHeight()
	s.view.thumb:SetShown((st.over or 0) > 0)
	if (st.over or 0) > 0 then
		local part = tall / (tall + st.over)
		s.view.thumb:SetHeight(tall * part)
		s.view.thumb:SetPoint("TOPRIGHT", 0, -(tall - tall * part) * st.roll / st.over)
	end
end

-- the lower part, from the foot up -> how much of the paper it takes
local function lower(s, g, z, t)
	local w, link = g.sw, s.hide:IsShown() and s.hide:GetWidth() or 0
	local wide = row(s, s.row, z, g, link > 0 and link + 16 or 0)
	local x = wide > 0 and wide + 16 or 0
	local room, held = w - x, t.held
	local up = link > room and link + 16 or 0      -- (no room for the link behind the buttons: it stands over them, at the right)
	if link > room then link = 0 elseif link > 0 then link = 20 end
	-- at the right of the buttons: the small words, the thank-you, the small link. Words that would make a tall thin column go over the buttons
	local foot, tall = t.small, 0
	if foot then P.size(s.foot, z.foot) s.foot:SetText(foot) end
	local beside = foot and (lay(s.foot, z.foot, x, 0, max(1, room)) + link <= 60 and room >= 110 or P.wide(s.foot) <= room)
	local col = s.col
	for i = #col, 1, -1 do col[i] = nil end
	if t.thanks then
		s.st.thanks = min(room, s.st.thanks or room)      -- (it doesn't break its lines anew when the buttons beside it change)
		col[1], col[2] = s.thanks, s.from
	end
	if beside then col[#col + 1] = s.foot end
	for _, fs in ipairs(col) do
		local own = fs ~= s.foot and s.st.thanks or room
		fs.high = lay(fs, fs == s.thanks and z.say - 0.5 or z.foot, w - own, 0, own)
		fs:SetJustifyH("RIGHT")
		tall = tall + fs.high
	end
	tall = tall + link
	local y = g.sh - (tall < z.act and (z.act + tall) / 2 or tall)
	for _, fs in ipairs(col) do fs:SetPoint("TOPLEFT", fs:GetParent(), "TOPLEFT", select(4, fs:GetPoint(1)), -P.snap(y, fs)) y = y + fs.high end
	if link > 0 then s.hide:ClearAllPoints() s.hide:SetPoint("TOPRIGHT", s, "TOPRIGHT", 0, -P.snap(y, s)) end
	-- over the buttons: what it all waits for, or words that found no room beside them
	local base = z.act
	local function over(fs, size, x0)
		local h = lay(fs, size, x0, 0, w - x0 - up)
		if tall > base and x0 + P.wide(fs) > x - 10 then base = tall end      -- (the thank-you beside it may be taller than the buttons)
		base = base + h + z.line
		lay(fs, size, x0, g.sh - base, w - x0 - up)
		if up > 0 then s.hide:ClearAllPoints() s.hide:SetPoint("TOPRIGHT", s, "TOPRIGHT", 0, -P.snap(g.sh - base + (h - 20) / 2, s)) up = 0 end
	end
	if held then
		over(s.held, z.j, 20)
		s.gem:at("CENTER", s, "TOPLEFT", P.snap(5, s), -P.snap(g.sh - base + z.j * 0.62, s))      -- (in one column with the diamonds over it)
	end
	if foot and not beside then
		s.foot:SetText((foot:gsub("\n", " ")))
		s.foot:SetJustifyH("LEFT")
		over(s.foot, z.foot, 0)
	elseif up > 0 then base = base + 23 s.hide:ClearAllPoints() s.hide:SetPoint("TOPRIGHT", s, "TOPRIGHT", 0, -P.snap(g.sh - base, s)) end
	base = max(base + 2, tall + (t.thanks and 6 or 2))
	if t.steps then
		base = max(z.rail, base + 20)
		local half = K.px(s) / 2             -- (its lines run through its middle: that has to fall on a whole pixel)
		s.trail:ClearAllPoints()
		s.trail:SetPoint("TOPLEFT", s, "TOPLEFT", 0, -P.snap(g.sh - base + 10 - half, s) + 10 - half)
		s.trail:set(t.steps, w)
	end
	return base
end
-- a picture with words beside it: name, a line under it, a bar; and a number at the right -> how tall
local function thing(z, y, w, icon, name, sub, bar, right, ic)
	ic = ic or z.ic
	local x, room = 0, w
	if icon then icon:SetSize(ic, ic) x = ic + z.side end
	if right then P.size(right, right == bar and z.i or right.base) right:SetWidth(0) room = room - P.wide(right) - 14 end
	local h = one(name, z.j, x, y, room - x, 14)
	local under = sub and lay(sub, z.i, x, y, room - x) or 0
	local all = h + under + (bar and 13 or 0)
	local tall = max(icon and ic or 0, all)
	local at = y + (tall - all) / 2
	one(name, z.j, x, at, room - x, 14)
	if sub then lay(sub, z.i, x, at + h, room - x) end
	if bar then bar:ClearAllPoints() bar:SetPoint("TOPLEFT", P.snap(x, bar), -P.snap(at + h + under + 6, bar)) end
	if icon then icon:ClearAllPoints() icon:SetPoint("TOPLEFT", 0, -P.snap(y + (tall - ic) / 2, icon)) end
	if right then right:ClearAllPoints() right:SetPoint("RIGHT", right:GetParent(), "TOPLEFT", w, -P.snap(y + tall / 2, right)) end
	return tall
end
-- the upper part, from the top down -> how tall it is
local function upper(s, g, z, v, t)
	local w, x = g.sw, 0
	if v.pay > 0 then                     -- coins and picture share one column, so the words under them stand in one line
		x = max(z.ic + z.side, s.coins:GetWidth() + 9)
		if x < z.ic + z.side + 12 then z.side = x - z.ic end
	end
	local y = lay(s.top, z.i, 0, 0, w * 0.75)
	y = y + one(s.title, z.h1, 0, y, t.clear, z.h1 - 8)
	t.line = y + z.lead
	if s.say:IsShown() then y = y + z.lead + lay(s.say, z.say, 0, y + z.lead, w) end
	if s.h1:IsShown() then y = y + z.gap + lay(s.h1, z.h2, 0, y + z.gap, w) + z.under end
	if t.skills then
		local ic = z.ic - 8
		for i in ipairs(t.skills) do
			local k = s.skill[i]
			y = y + (i > 1 and z.under or 0)
			y = y + thing(z, y, w, k[1], k[2], nil, k[3], k[4], ic)
		end
	else
		local right = s.count:IsShown() and s.count or s.none:IsShown() and s.none or nil
		y = y + thing(z, y, w, s.icon, s.what, s.where:IsShown() and s.where or nil, s.bar:IsShown() and s.bar or nil, right)
	end
	y = y + z.gap + lay(s.h2, z.h2, 0, y + z.gap, w) + z.under
	if v.kind == "o" then return y + thing(z, y, w, s.gift:IsShown() and s.gift or nil, s.who, s.how, nil, s.none:IsShown() and s.none or nil, z.ic - 8) end
	if v.pay > 0 then s.coins:ClearAllPoints() s.coins:SetPoint("TOPLEFT", 0, -P.snap(y - 3, s)) end
	y = y + one(s.who, z.j, x, y, w - x, 14)
	return y + lay(s.how, z.i, x, y, w - x)
end

local function where(v)                   -- where it is found, while that still helps anybody
	if v.kind ~= "k" and v.kind ~= "h" and v.mine or v.state == "handed" or v.state == "due" or v.state == "paid" or v.me and v.kind ~= "h" and v.kind ~= "k" and T.full(v) then return nil end
	local ok, s = pcall(T.where, v)
	if not ok or type(s) ~= "string" or U.dark(s) then return nil end
	if v.kind == "k" then                 -- who it is on one line; where they WERE on the next
		local who, seen = s:match("^(.-) (Last seen .+)$")
		if seen then return who .. "\n" .. seen .. " They may have moved on." end
	end
	return s
end
local function news(v, was, full)         -- what somebody else just did, in one line, or nil
	local st, a, b = v.state, short(v.who), v.taker and short(v.taker) or "Somebody"
	if st == was then return full and v.me and (v.kind == "k" and "You won the fight." or v.n == 1 and "You have it now." or "You have them all now.") or nil end
	if st == "open" then return (was == "waits" or was == "no") and (v.bank and "An officer said yes. The gold comes from the guild bank." or a .. " pays it out of their own purse now.") or "It is free again." end
	if st == "asked" or st == "taken" then
		if was == "handed" then local no = (v.kind == "h" or v.kind == "k") and "it isn't done yet." or "nothing came yet." return v.me and a .. " says " .. no or no:gsub("^%l", string.upper) .. "" end
		return was ~= "asked" and not v.me and b .. " took it on." or nil
	end
	if st == "due" then return v.mine and "It is done. Now it only needs paying." or a .. " said yes." end
	if st == "paid" and v.me and not v.got and v.how ~= "n" then return nil end      -- (the paper itself asks whether it came)
	if st == "paid" then return v.how == "n" and (v.mine and "That is done." or a .. " said yes, and thanks " .. (v.me and "you." or b .. ".")) or v.me and (v.bank and "The guild bank" or a) .. " paid you." or "That is paid." end
	local s = not (v.me and v.done == "t") and S.status(v)      -- (they pressed it themselves, or are in the middle of the trade)
	return s and s .. "." or nil
end
local function quality(item)
	local f = C_Item and C_Item.GetItemQualityByID
	local q = item and f and f(item)
	return not U.dark(q) and q or nil
end

function errand.draw(s, id)
	local v = id and B.view(id)
	if not v then return end
	local g, st, t = s.g, s.st, S.sheet(v)
	local first = open(st, id) or s.anew
	s.anew = false
	s.soft:before()
	local offer, paid = v.kind == "o", v.state == "paid"
	if offer and #(t.skills or {}) == 0 then t.skills = {} end
	-- words
	put(s.top, t.top) put(s.title, t.name) put(s.say, t.say)
	put(s.h1, not (offer and #t.skills == 0) and t.what or nil)
	put(s.h2, t.cost)
	put(s.who, t.who) put(s.how, t.how)
	put(s.what, not offer and (v.kind == "k" or v.kind == "h") and v.need or not offer and v.title or nil)
	put(s.where, not offer and where(v) or nil)
	put(s.count, t.bar and t.count or nil) put(s.none, not t.bar and t.count or nil)
	s.count.base, s.none.base = g.tight and LOW.j or BIG.j, g.tight and LOW.i or BIG.i
	local item = T.item(v)
	s.icon:SetShown(not offer) s.gift:SetShown(offer and item ~= nil)
	if not offer then s.icon:set(v.icon, quality(item)) s.icon:about(item)
	elseif item then s.gift:set(T.icon({ kind = "b", what = v.what:match("%-(%w+)$") }), quality(item)) s.gift:about(item) end
	for i, k in ipairs(s.skill) do
		local x = offer and t.skills[i]
		for _, part in ipairs(k) do part:SetShown(x and true or false) end
		if x then
			k[1]:set(x.icon) k[2]:SetText(x.name) k[4]:SetText(("%d of %d"):format(x.rank, x.max)) k[4].base = s.count.base
			local was = st["skill" .. i]
			if was ~= x.rank then grow(k[3], was or 0, x.rank, x.max) st["skill" .. i] = x.rank end
		end
	end
	s.bar:SetShown(t.bar ~= nil)
	if t.bar and st.n ~= t.bar[1] then grow(s.bar, st.n or 0, t.bar[1], t.bar[2]) st.n = t.bar[1] end
	s.coins:SetShown(not offer and v.pay > 0)
	-- buttons: the same few, in the order Say.lua gives them. Hiding a note, showing it again and putting it back is only a small link at the side
	s.row = {}
	local n, sig = 0, {}
	s.main:Hide() s.hide:Hide()
	for _, b in ipairs(s.side) do b:Hide() end
	for i, o in ipairs(t.buttons) do
		sig[i] = o[1]
		if o[2] == "hide" or o[2] == "unhide" or o[2] == "back" then s.hide.does = o[2] s.hide:set(o[1]) s.hide:Show()
		else
			local b = o[3] and not s.main:IsShown() and s.main
			if not b then n = n + 1 b = s.side[n] end
			b.says, b.does = o[1], o[2]
			b:Show()
			s.row[#s.row + 1] = b
		end
	end
	t.small = t.foot and (t.foot .. (t.foot2 and "\n" .. t.foot2 or "")) or t.foot2
	put(s.foot, t.small) put(s.held, t.held) s.gem:shown(t.held ~= nil)
	put(s.thanks, t.thanks and "“" .. t.thanks .. "”" or nil) put(s.from, t.thanks and short(v.who) or nil)
	s.trail:SetShown(t.steps ~= nil)
	-- wax and stamp. Wax only when we know that this officer may say so: else the small words tell who said it
	local wax = v.bank and v.sealed and v.sure ~= false and v.state ~= "no"
	for low, seal in pairs(s.seals) do seal:SetShown(wax and low == (g.tight and true or false) or false) end
	if wax and st.wax == false and P.moving() then      -- pressed on just now
		local seal = s.seals[g.tight and true or false]
		K.fade(seal, 0, 1, 0.15)
		P.sound("stamp")
	end
	st.wax = wax and true or false
	local asks = paid and v.me and not v.got and v.how ~= "n"      -- it still asks whether the pay came: the stamp waits for that yes
	local word = paid and not asks and (v.how == "n" and "Done" or "Paid") or nil
	s.stamp:SetShown(word ~= nil)
	local clear = s.paper:GetWidth() - (g.tight and 58 or 86)
	if wax then clear = clear - (g.tight and 80 or 104) end
	if word then
		if st.word ~= word then
			local e = B.errand(id)
			s.stamp:set(word, not first or e and B.now() - e.stamp < 120 and not errand.seen[id])
			errand.seen[id] = true
		end
		s.stamp:ClearAllPoints()
		s.stamp:SetPoint("TOPRIGHT", s.paper, "TOPRIGHT", wax and (g.tight and -108 or -144) or g.tight and -52 or -74, wax and (g.tight and -16 or -26) or g.tight and -18 or -36)
		clear = s.paper:GetWidth() + select(4, s.stamp:GetPoint()) - s.stamp:GetWidth() - (g.tight and 30 or 44) - 14
	end
	st.word, t.clear = word, clear
	-- places
	local tall, base
	for tighter = st.gaps or 0, #GAPS do        -- (never wider again while it is open, or every line would move)
		local z = sizes(g, tighter)
		st.gaps = tighter
		P.size(s.title, z.h1)
		if v.pay > 0 then if st.coin ~= z.coin then st.coin = z.coin errand.coin(s, z.coin) end s.coins:set(v.pay) end
		base = lower(s, g, z, t)
		tall = upper(s, g, z, v, t)
		if tall <= g.sh - base - ((tighter > 1 or g.tight) and 4 or 14) then break end      -- (the gaps give way for some air over the diamonds, the letters only when they must)
	end
	st.over = max(0, tall - (g.sh - base - 4))
	if st.over < 3 then st.over = 0 end      -- (a hair too much only takes of that air)
	s.crest:lay(g, t.line, wax or word or st.over > 0, s.top, s.title)
	s.view:ClearAllPoints()
	s.view:SetPoint("TOPLEFT", -8, 4) s.view:SetSize(g.sw + 16, g.sh - base)
	if s.view.SetClipsChildren then s.view:SetClipsChildren(st.over > 0) end
	s.view:EnableMouseWheel(st.over > 0)
	errand.scroll(s, st.roll or 0)
	-- what just happened
	local at = 0
	for i, step in ipairs(t.steps or {}) do if step[3] ~= "next" then at = i end end
	local full = v.me and T.full(v)
	if not first then
		if st.at and at > st.at then light(s.trail, st.at, at) end
		if paid and v.me and v.got and st.got == false and v.how ~= "n" then shine(s.coins) end      -- (once they said that it came)
	end
	if changed(st, table.concat(sig, "|")) then hint(news(v, st.state, full and not st.full)) end
	st.at, st.state, st.full, st.got = at, v.state, full, v.got and true or false
	s.soft:after(first)
end
function errand.coin(s, size)             -- (coins have one size for life: the small window gets its own)
	s.purse = s.purse or { [BIG.coin] = s.coins }
	s.coins:Hide()
	if not s.purse[size] then s.purse[size] = P.coins(s.f, size) s.soft:add(s.purse[size]) end
	s.coins = s.purse[size]
	s.coins:Show()
end
function errand.closed(s) s.st.on = nil end

-- ================================================================ how to pay
local pay = {}
P.sheets.pay = pay
local function way(s, first)              -- one way to pay: the whole strip is the button, and it leads on
	local b = CreateFrame("Button", nil, s)
	b.ground = P.plate(b, 7)
	b.t, b.sub = P.word(b, "paper", 20), P.word(b, "paper-it", 15.5, "ink2")
	b.tag = P.word(b, "paper-sc", 16, "rust", "RIGHT")
	b.tag:SetPoint("TOPRIGHT", -36, -11)
	b.go = P.word(b, "plain", 22, "ink2", "CENTER")
	b.go:SetText("›") b.go:SetPoint("RIGHT", -14, 1)
	local function look(hot) b.ground:set("field", hot and 0.62 or first and 0.42 or 0.24, (hot or first) and "rustb" or "edge", hot and 1 or first and 0.8 or 0.55) P.ink(b.go, hot and "rustb" or "ink2") end
	b:SetScript("OnEnter", NR.timed(function() look(true) end, "GuildHall sheet"))
	b:SetScript("OnLeave", NR.timed(function() look(false) end, "GuildHall sheet"))
	b:SetScript("OnHide", NR.timed(function() look(false) end, "GuildHall sheet"))
	b:SetScript("OnClick", NR.timed(function(self) if can(s.st) then self.fn() end end, "GuildHall sheet"))
	look(false)
	return b
end
function pay.build(s)
	s.st = {}
	letterhead(s)
	s.top, s.title = P.word(s, "paper-it", 15.5, "ink2"), P.word(s, "paper", 30)
	s.purse = { [false] = P.coins(s, 25), [true] = P.coins(s, 20) }
	s.whatfor = P.word(s, "paper-it", 15.5, "ink2")
	s.trade, s.letter = way(s, true), way(s, false)
	s.trade.t:SetText("Meet and trade") s.trade.tag:SetText("The safe way")
	s.letter.t:SetText("By letter")
	s.trade.fn = function()
		local id = s.st.on
		local v = B.view(id)
		if U.pay then U.pay.plan(id, "t") end
		U.page.show("errand", id)
		if v and v.taker then hint(("Meet %s and open a trade. A small paper beside the window tells you what to put in."):format(short(v.taker))) end
	end
	s.letter.fn = function() U.page.show("note", s.st.on) end
	s.no = P.ghost(s, function() if can(s.st) then U.page.show("errand", s.st.on) end end, { sound = false })
	s.no.main, s.no.says = false, "Not now"
	s.settled = P.link(s, function() pay.settle(s) end, { sound = false })
end
function pay.settle(s)                    -- it can't be taken back, so it is asked once more, in the same place
	local st = s.st
	if not can(st) then return end
	if not st.sure or GetTime() > st.sure then
		st.sure, st.lock = GetTime() + 8, GetTime() + STILL
		pay.draw(s, st.on)
		C_Timer.After(8.1, NR.timed(function() if st.on and U.page.paper == "pay" and st.sure and GetTime() > st.sure then st.sure = nil pay.draw(s, st.on) end end, "GuildHall sheet"))
		return
	end
	local id = st.on
	local ok, why = B.paid(id, "s")
	if ok then U.page.show("note", id) else hint(S.WHY[why] or why) end
end
function pay.layout(s, g) s.g = g end
function pay.draw(s, id)
	local v = id and B.view(id)
	if not v then return end
	local g, st = s.g, s.st
	open(st, id)
	local b = v.taker and short(v.taker) or "them"
	if not (v.mine and v.taker and v.pay > 0 and (v.state == "handed" or v.state == "due")) then leave("pay", id, v.state == "paid" and "That is paid." or nil) end
	local z = sizes(g, 0)
	local w, gap = g.sw, g.tight and 7 or 10
	s.top:SetText(deed(v)) s.title:SetText(("How will you pay %s?"):format(b))
	local y = lay(s.top, z.i, 0, 0, w * 0.8)
	y = y + one(s.title, z.h1, 0, y, w, 20) + z.lead
	s.crest:lay(g, y, false, s.top, s.title)
	for low, c in pairs(s.purse) do c:SetShown(low == (g.tight and true or false)) end
	local c = s.purse[g.tight and true or false]
	c:set(v.pay)
	c:ClearAllPoints() c:SetPoint("TOPLEFT", 0, -P.snap(y, c))
	s.whatfor:SetText(v.kind == "k" and "for the fight" or v.kind == "h" and "for the help" or "for " .. v.title)
	lay(s.whatfor, z.i, c:GetWidth() + 12, y + z.coin * 0.62 - z.i * 0.6, w - c:GetWidth() - 12)
	y = y + z.coin * 1.2 + z.gap * 0.9
	local on, zone = M.on(v.taker), M.zone(v.taker)
	local at = zone and ("%s is in %s now."):format(b, zone) or on and b .. " is on now." or on == false and b .. " isn't on just now." or nil
	local swap = v.state == "handed" and v.done == "t"      -- both still have to give something: only then is one way safer than the other
	s.trade.tag:SetShown(swap)
	s.trade.sub:SetText((swap and "You both see everything before you press Trade." or ("Open a trade with %s and put in %s."):format(b, S.money(v.pay))) .. (at and "\n" .. at or ""))
	s.letter.sub:SetText(swap and ("%s hasn't given you anything yet. You would pay first."):format(b) or "You send it from a mailbox. It takes about an hour.")
	for _, f in ipairs({ s.trade, s.letter }) do
		local pad = g.tight and 7 or 11
		local h = pad + lay(f.t, z.j + 1.5, 14, pad, w - 180)
		h = h + lay(f.sub, z.i, 14, h, w - 50) + pad
		f:SetSize(w, h)
		f:ClearAllPoints() f:SetPoint("TOPLEFT", 0, -P.snap(y, f))
		y = y + h + gap
	end
	row(s, { s.no }, z, g)
	s.settled:set(st.sure and ("Press again if %s has it all."):format(b) or "I already paid")
	s.settled:ClearAllPoints() s.settled:SetPoint("RIGHT", s, "BOTTOMRIGHT", 0, z.act / 2)
end
function pay.closed(s) s.st.on, s.st.sure = nil, nil end

-- ================================================================ a note at the end: their own words, or none
local note = {}
P.sheets.note = note
local drafts = {}                         -- [id] = what was typed and not sent yet
function note.build(s)
	s.st = {}
	letterhead(s)
	s.top, s.title, s.say = P.word(s, "paper-it", 15.5, "ink2"), P.word(s, "paper", 30), P.word(s, "paper", 17.5)
	s.area = P.area(s, { most = B.NOTE, hint = "Write what you like, or leave it blank.", size = 18, warn = 40, typed = function(t) if s.st.on then drafts[s.st.on] = t end end })
	s.main = P.button(s, function() if can(s.st, true) then note.send(s) if U.page.paper then P.sound("tap") end end end, { big = true, sound = false })      -- (with no words it only closes)
	s.other = P.ghost(s, function() if can(s.st) then U.page.show("pay", s.st.on) end end, { sound = false })
	s.main.main, s.other.main, s.other.says = true, false, "Pay another way"
	s.stamp = P.stamp(s, 25)              -- it came down on the errand itself: here it only closes the page
end
function note.layout(s, g) s.g = g end
function note.send(s)
	local id = s.st.on
	local v = B.view(id)
	if not v then return end
	local words = B.clean(s.area:get(), B.NOTE)
	s.area:letGo()
	drafts[id] = nil
	if v.state ~= "paid" then             -- it goes along with the gold
		if U.pay then U.pay.plan(id, "m", words) end
		U.page.show("errand", id)
		return U.act.run("letter", id)
	end
	if words == "" then return U.page.show(nil) end
	if B.thank(id, words) then U.page.show("errand", id) else drafts[id] = words hint(S.WHY.refused) end
end
function note.draw(s, id)
	local v = id and B.view(id)
	if not v then return end
	for k in pairs(drafts) do local st = B.state(k) if not st or st == "down" then drafts[k] = nil end end      -- (gone: so are the words)
	local g, st, z = s.g, s.st, sizes(s.g, 0)
	local letter = v.state == "handed" or v.state == "due"
	if not (v.mine and v.taker and not v.note and (letter and v.pay > 0 or v.state == "paid")) then leave("note", id) end
	if open(st, id) then s.area:put(drafts[id] or letter and U.pay and U.pay.words(id) or "") end
	local b = v.taker and short(v.taker) or "them"
	s.top:SetText(deed(v)) s.title:SetText(("Want to write %s a note?"):format(b))
	s.say:SetText(letter and ("What you write goes along with your %s. %s and the guild can read it here too. At the mailbox you only press Send."):format(S.money(v.pay), b)
		or (v.how == "n" and "" or v.how == "b" and "The guild bank paid " .. S.money(v.pay) .. ". " or "You paid " .. S.money(v.pay) .. ". ") .. ("%s and the guild can read what you write."):format(b))
	local w = g.sw
	local y = lay(s.top, z.i, 0, 0, w * 0.8)
	y = y + one(s.title, z.h1, 0, y, w, 20) + z.lead
	s.crest:lay(g, y, false, s.top, s.title)
	y = y + lay(s.say, z.say, 0, y, w) + (g.tight and 10 or 16)
	s.area:lay(w, g.tight and 116 or 170, g.tight and 16.5 or 18)
	s.area:ClearAllPoints() s.area:SetPoint("TOPLEFT", 0, -P.snap(y, s))
	s.area.left:ClearAllPoints() s.area.left:SetPoint("TOPRIGHT", s.area, "BOTTOMRIGHT", -2, -4)
	s.main.says = letter and "Take me to a mailbox" or "Done"
	s.other:SetShown(letter) s.stamp:SetShown(not letter)
	if not letter then s.stamp:set(v.how == "n" and "Done" or "Paid") s.stamp:ClearAllPoints() s.stamp:SetPoint("RIGHT", s, "BOTTOMRIGHT", -4, z.act / 2) end
	row(s, letter and { s.main, s.other } or { s.main }, z, g)
	if changed(st, s.main.says) then hint("That is paid. Your words are still here.") end
end
function note.closed(s) s.st.on = nil end
