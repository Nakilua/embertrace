-- Notes.lua: the board. One paper for each errand that is up: who needs what, their one line, where it stands and what it pays.
-- The words must always fit: they wrap, then go down a size, and what still finds no room is in the box beside the mouse.
-- P.landing = id, set by the form just before it turns to the board: the note that was pinned comes down where you see it.
-- And two things the lists (Lists.lua) use as well:
--   P.pager(f, turn) -> p          p:set(page, of) p:at(x, y, w): "1 of 2" with its arrows, nothing for one page. turn(by) also for the mouse wheel.
--                                  It stands in f.foot, a frame of its own for all that stands under a list
--   P.write(fs, words, size, width) -> its height, whether every word fits the width
local NR = _G.EmbertraceGuildHost
if not NR or not NR.guild or not NR.guild.hall then return end
local U, K = NR.guild, NR.kit
local P = U.hall
local B, S, C = U.board, U.say, P.C
local floor, max, min = math.floor, math.max, math.min

-- ---------------------------------------------------------------- words in a room of their own
function P.write(fs, words, size, width)
	local long = ""
	for w in words:gmatch("%S+") do if #w > #long then long = w end end
	P.size(fs, size)
	fs:SetWidth(0) fs:SetText(long)
	local ok = P.wide(fs) <= width or long:find("[\227-\244]") ~= nil      -- (letters that may break anywhere)
	fs:SetWidth(width) fs:SetText(words)
	return fs:GetStringHeight() or size * 1.2, ok
end
local write = P.write
function P.lines(parent, face, size, ink, justify)      -- words that may take several lines, from the top
	local fs = P.word(parent, face, size, ink, justify)
	if fs.SetNonSpaceWrap then fs:SetNonSpaceWrap(true) end
	fs:SetJustifyV("TOP")
	return fs
end

-- ---------------------------------------------------------------- pages
function P.pager(parent, turn)
	parent.foot = CreateFrame("Frame", nil, parent)
	parent.foot:SetAllPoints()
	local p = CreateFrame("Frame", nil, parent.foot)
	p.now, p.of = 1, 1
	p.t = P.word(p, "plain", 15, "soft", "CENTER")
	p.t:SetPoint("CENTER")
	local function go(by) if U.page.paper or p.now + by < 1 or p.now + by > p.of then return end NR.tips.leave() P.sound("page") turn(by) end
	local function arrow(sign, by)
		local b = CreateFrame("Button", nil, p)
		b:SetSize(34, 26) b:SetPoint("CENTER", by * 45, 0)
		b.t = P.word(b, "plain", 22, "title", "CENTER")
		b.t:SetText(sign) b.t:SetPoint("CENTER", 0, 1)
		b:SetScript("OnClick", NR.timed(function() go(by) end, "GuildHall pages"))
		b:SetScript("OnEnter", function(self) P.ink(self.t, "accent", self.dim) end)
		b:SetScript("OnLeave", function(self) P.ink(self.t, "title", self.dim) end)
		return b
	end
	p.less, p.more = arrow("‹", -1), arrow("›", 1)
	parent:EnableMouseWheel(true)
	parent:SetScript("OnMouseWheel", NR.timed(function(_, d) go(d > 0 and -1 or 1) end, "GuildHall pages"))
	function p:set(now, of)
		self.now, self.of = now, of
		self:SetShown(of > 1)
		self.t:SetText(now .. " of " .. of)
		self.less.dim, self.more.dim = now > 1 and 1 or 0.3, now < of and 1 or 0.3
		P.ink(self.less.t, "title", self.less.dim) P.ink(self.more.t, "title", self.more.dim)
	end
	function p:at(x, y, w) self:ClearAllPoints() self:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y) self:SetSize(w, 21) end
	return p
end
function P.flip(f, by)                -- another page: the papers come one after another, as when the list opens, over the old ones. What stays stands still
	f.leafed = max(1, (f.leafed or 1) + by)
	if P.moving() then P.arriving = { 0, 0.012, 0.1 } end
	f.stale, f.turning = true, P.moving()
	P.boards[f.list].draw(f, U.page.g)
	P.arriving, f.turning = false, false
end

-- ---------------------------------------------------------------- one note
local UP = 0.88                      -- how far the paper's hand stands above its line, for each point of its size
local LEAN = { -0.7, 0.5, -0.35, 0.8, -0.55, 0.4 }
local function tag(parent)            -- "New", or "Yours": a small word in the corner, in the same ink as the rest
	local t = P.word(parent, "paper-sc", 13.5, "stamp", "RIGHT")
	function t:say(words, ink, left)
		self:SetShown(words ~= nil)
		if not words then return end
		P.ink(self, ink)
		self:SetText(words)
		self:ClearAllPoints()
		self:SetPoint(left and "TOPLEFT" or "TOPRIGHT", left and 13 or -13, -8)
	end
	return t
end
local function lift(n, on)
	local b, from = n.body, n.up or 0
	P.run(b, 0.1, function(k)
		n.up = from + ((on and 1 or 0) - from) * k
		local y = P.snap(2.5, b) * n.up
		b:SetPoint("TOPLEFT", 0, y) b:SetPoint("BOTTOMRIGHT", 0, y)
		n.paper:light(min(1, n.glow + 0.09 * n.up))
	end)
end
local function whole(b, n)            -- everything on it, for the box beside the mouse
	local v = B.view(n.key)
	if not v then return end
	b.title(S.wants(v) .. (v.kind == "o" and "" or " " .. (v.kind == "k" and v.need or v.title)))
	for _, s in ipairs(v.skills or {}) do b.line(s.name .. " " .. s.rank) end
	if v.quote then b.plain("“" .. v.quote .. "”") end
	if v.kind == "o" and v.need then b.line("Needs " .. v.need) end
	local st = S.status(v)
	if st then b.line(st, "quiet") end
	b.does("Click", "read the note")
end
local function make(parent)
	local n = CreateFrame("Button", nil, parent)
	local b = CreateFrame("Frame", nil, n)
	n.body, n.key, n.lean, n.glow, n.up, n.more, n.was, n.skill = b, false, 0, 1, 0, false, false, {}
	b:SetPoint("TOPLEFT") b:SetPoint("BOTTOMRIGHT")
	n.paper = P.paper(b, "note", 1)
	n.icon = P.icon(b, 34)
	n.who, n.ti, n.side = P.lines(b, "paper-it", 14.5, "ink2"), P.lines(b, "paper", 17, "ink"), P.lines(b, "paper-it", 14.5, "ink2")
	n.q, n.st = P.lines(b, "paper-it", 15, "ink2"), P.lines(b, "paper-it", 14.5, "ink2")
	n.gem = P.mark(b, 8, "done")
	n.rule = P.rule(b)
	n.pays, n.coins = P.word(b, "paper", 14.5, "ink2"), P.coins(b, 19)
	n.thing, n.want = P.icon(b, 18), P.lines(b, "paper", 16, "ink")
	n.seals = {}
	n.tag = tag(b)
	n:SetScript("OnClick", NR.timed(function(self) if self.key then NR.tips.leave() U.page.show("errand", self.key) end end, "GuildHall note"))
	n:SetScript("OnEnter", NR.timed(function(self) lift(self, true) if self.more then NR.tips.box(self, whole) end end, "GuildHall note"))
	n:SetScript("OnLeave", NR.timed(function(self) lift(self, false) NR.tips.leave() end, "GuildHall note"))
	return n
end
local function word(fs, words, size, width)      -- as large as its longest word allows
	local tall, ok = write(fs, words, size, width)
	local small = size
	while not ok and small > 11 do small = small - 0.5 tall, ok = write(fs, words, small, width) end
	if ok then return tall end
	P.size(fs, min(size, 13))              -- longer than the paper is wide even so: broken where the line ends, as a pen would
	local out = {}
	for w in words:gmatch("%S+") do
		local part = ""
		for letter in w:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
			fs:SetWidth(0) fs:SetText(part .. letter .. "-")
			if P.wide(fs) > width and part ~= "" then out[#out + 1], part = part .. "-", "" end
			part = part .. letter
		end
		out[#out + 1] = part
	end
	return (write(fs, table.concat(out, " "), min(size, 13), width))
end
local function oneLine(fs, words, size, width)      -- a little smaller, if that keeps it on one line
	local small, all = size
	fs:SetWidth(0) P.size(fs, size) fs:SetText(words)
	all = P.wide(fs)
	while all > width and small > size * 0.88 do small = small - 0.5 P.size(fs, small) all = P.wide(fs) end
	return all <= width and small or size
end
local function at(fs, x, y) fs:ClearAllPoints() fs:SetPoint("TOPLEFT", x, -y) end
-- head words, quote, status: tried in these sizes until all of it is on the paper. Without the quote at last: that is in the box then
local BIG = { { 17, 15 }, { 16, 14.5 }, { 15.5, 14 }, { 15, 13.5 }, { 14.5, 13 }, { 14, 12.5 }, { 14, 12 }, { 17 }, { 16 }, { 15 }, { 14 }, { 13 }, { 12 }, { 11 } }
local LITTLE = { { 16 }, { 15 }, { 14 }, { 13 }, { 12 }, { 11 }, { 10 } }
local function skills(n, v, on, size, x, y, room)      -- "Leatherworking 220" over "Skinning 300", each with its picture
	local tight = size < 15
	local pic, ok = tight and 16 or 21, true
	for i = 1, 2 do
		local s, r = on and v.skills[i], n.skill[i]
		if s and not r then r = { P.icon(n.body, 21), P.word(n.body, "paper", 16, "ink") } n.skill[i] = r end
		if r then r[1]:SetShown(s and true or false) r[2]:SetShown(s and true or false) end
		if s then r[2]:SetText(s.name .. " " .. s.rank) end
	end
	if not on then return y, true end
	size = min(16.5, size) + 0.5
	repeat                                -- both in one size
		size, ok = size - 0.5, true
		for i = 1, #v.skills do P.size(n.skill[i][2], size) ok = ok and P.wide(n.skill[i][2]) <= room - pic - 7 end
	until ok or size <= 11
	for i, s in ipairs(v.skills) do
		local r = n.skill[i]
		r[1]:set(s.icon) r[1]:SetSize(pic, pic)
		at(r[1], x, y)
		r[2]:SetPoint("LEFT", r[1], "RIGHT", 7, 0)
		y = y + (tight and 18 or 24)
	end
	return y - 2, ok
end
local function write_(n, v, w, h, small)
	local b, hunt, offer = n.body, v.kind == "k", v.kind == "o"
	local k, two = w / (small and 158 or 172), offer and #v.skills > 1
	local left, right = small and 12 or 14, small and 10 or 12
	-- from the foot up: what it pays or needs, the line, where it stands
	local bank = v.bank and v.state ~= "waits" and v.state ~= "no"
	local foot, need = h - (small and 31 or 36), offer and v.need or nil
	local line, wax = true, 54
	n.coins:SetShown(not offer and v.pay > 0) n.pays:SetShown(not offer or need ~= nil)
	n.thing:SetShown(need ~= nil) n.want:SetShown(need ~= nil)
	P.size(n.pays, 14.5)
	if need then
		n.pays:SetText("Needs")
		local x, tall, ok
		for i, size in ipairs({ 16, 15, 14, 13, 14, 13, 12, 11, 10 }) do      -- on one line beside its picture; else on two, which take the whole width
			P.size(n.pays, min(14.5, size))
			x = i < 5 and left + P.wide(n.pays) + 5 or left
			if i == 5 then n.pays:Hide() end
			tall, ok = write(n.want, i < 5 and need or "Needs " .. need, size, w - right - x - 22)
			if ok and tall < size * (i < 5 and 1.7 or 2.7) then break end
		end
		foot = foot - max(0, tall - 22)
		n.thing:set(n.pic) n.thing:ClearAllPoints() n.thing:SetPoint("TOPLEFT", x, -foot - 1)
		local function y(fs) return foot + 3 + (14.5 - fs.size0) * UP end      -- (both words stand on the line "Pays" stands on beside them, whatever their size)
		at(n.pays, left, y(n.pays)) at(n.want, x + 22, n.pays:IsShown() and y(n.want) or foot + max(0, (21 - tall) / 2))
	elseif offer then line, foot = false, h - 12
	elseif v.pay > 0 then
		local cw, pw = n.coins:set(v.pay), 0
		for _, o in ipairs(v.state == "no" and { { "", 54 } } or v.bank and { { "Bank pays", 72 }, { "Bank pays", 54 }, { "Bank", 54 }, { "", 54 } } or v.mine and { { "You pay" }, { "Pays" }, { "" } } or { { "Pays" }, { "" } }) do      -- the wax never lies on the coins
			if not (small and o[2] == 72) then
				n.pays:SetText(o[1])
				pw, wax = P.wide(n.pays), o[2]
				if left + (pw > 0 and pw + 7 or 0) + cw <= w - (bank and o[2] - 15 or right) then break end
			end
		end
		at(n.pays, left, foot + 3) at(n.coins, left + (pw > 0 and pw + 7 or 0), foot)
	else n.pays:SetText("Just a favor") at(n.pays, left, foot + 3) end
	local rule = foot - 5
	n.rule:SetShown(line)
	n.rule:ClearAllPoints() n.rule:SetPoint("TOPLEFT", left, -P.snap(rule, n)) n.rule:SetPoint("TOPRIGHT", -right, -P.snap(rule, n))
	local floor_, st = line and rule - 2 or foot, S.status(v)
	local bare = floor_
	n.st:SetShown(st ~= nil) n.gem:shown(st ~= nil)
	if st then
		local tall, ok = write(n.st, st, 14.5, w - left - right - 14)
		if tall > 20 or not ok then for _, size in ipairs({ 14, 13.5, 13, 12.5, 12, 11.5 }) do tall, ok = write(n.st, st, size, w - left - right - 14) if ok and tall < 20 or not small and size == 13 then break end end end
		floor_ = floor_ - tall
		at(n.st, left + 14, floor_) n.gem:at("CENTER", b, "TOPLEFT", left + 4, -floor_ - 9)
		floor_ = floor_ - 2
	end
	-- from the top down: who, what, their line
	local top, pic = (small and (two and 10 or 21) or two and 18 or 27) * k, small and 30 or 34
	local tx = two and left or left + pic + (small and 7 or 8)
	n.icon:SetShown(not two) n.ti:SetShown(not two)
	n.icon:set(v.icon) n.icon:SetSize(pic, pic) at(n.icon, left, top + 1)
	local side = hunt and n.of
	n.side:SetShown(side and true or false)
	local quote = v.quote or offer and not v.own and U.words.OWN.blank
	quote = quote and "“" .. quote .. "”"
	n.more = small and quote and true or false
	local sizes = small and LITTLE or BIG
	for i, size in ipairs(sizes) do
		if i == #sizes and small and not two then top = 19 * k at(n.icon, left, top + 1) end      -- (the longest names need the last bit of air over them too)
		local room = w - tx - (i > #sizes - 3 and 5 or right)      -- (all end where the line under them ends. Only a word that fits no other way may go nearer to the edge)
		local big, q = size[1], quote and size[2]
		local ok, hw = true, word(n.who, S.wants(v), min(14.5, big), room - (two and small and v.fresh and 40 or 0))      -- (beside "New")
		at(n.who, tx, top)
		local y = top + hw
		if two then
			local fine
			y, fine = skills(n, v, true, small and min(big, 14) or big, left, y + 2, w - left - right)
			ok = fine
		else
			local ht = word(n.ti, v.title, oneLine(n.ti, v.title, big, room), room)
			at(n.ti, tx, y)
			y = y + ht
			if side then at(n.side, tx, y) y = y + word(n.side, side, min(14.5, big), room) end
			y = max(y, top + pic + 2)
		end
		if q then
			local hq = word(n.q, quote, q, w - left - right)
			local usual = two and y + 9 or 89 * h / 190
			local qy = max(usual, y + (side and 10 or 6))
			if qy + hq > floor_ then qy = y + 4 end
			y = qy + hq
			at(n.q, left, qy)
		end
		n.q:SetShown(q and true or false)
		if quote and not q then n.more = true end
		n.fits = ok and y <= floor_ + 1
		if n.fits then break end
		if i == #sizes then      -- (the longest names on the smallest paper: where it stands is in the box then)
			n.fits, n.more = ok and y <= bare + 2, true
			n.st:Hide() n.gem:shown(false)
		end
	end
	if not two then skills(n, v, false, 16) end
	-- the wax, and the scrap on the corner
	if bank and not n.seals[wax] then
		n.seals[wax] = P.seal(b, wax)
		n.seals[wax]:SetPoint("BOTTOMRIGHT", 9, wax == 54 and -12 or -14)
	end
	for size, seal in pairs(n.seals) do seal:SetShown(bank and size == wax) end
	n.tag:say(v.mine and "Yours" or v.fresh and "New" or nil, v.mine and "ink2" or "stamp", hunt)
	P.ink(n.who, v.mine and "rust" or "ink2")
end
local function fill(n, id, v, w, h, small)
	local hunt = v.kind == "k"
	n.key = id
	n.glow = (v.state ~= "open" and not v.mine and not v.me) and 0.83 or P.day and 1 or 0.95
	if hunt then local ok, side = pcall(UnitFactionGroup, "player") n.of = ok and (side == "Horde" and "of the Alliance" or side == "Alliance" and "of the Horde") or nil end
	local item = v.kind == "o" and v.need and U.things.item(v)
	n.pic = item and U.things.icon({ kind = "b", what = NR.comms.b36(item) }) or nil
	n.lean = LEAN[n.leaf] * (small and 0.7 or 1)
	local worn = { v.state, S.wants(v), v.title, tostring(v.icon), v.quote or "", S.status(v) or "", v.pay, tostring(v.bank), tostring(v.fresh), v.need or "", tostring(n.pic), n.leaf, w, h, K.px(n), n.of or "" }
	for _, s in ipairs(v.skills or {}) do worn[#worn + 1] = s.name .. s.rank end
	worn = table.concat(worn, "|")
	if worn ~= n.was then
		n.was = worn
		n:SetSize(w, h)
		n.paper:turn(small and (hunt and "smallhunt" or "small") or hunt and "hunt" or "note", n.leaf)
		n.paper:lay(w, h)
		write_(n, v, w, h, small)
	end
	n.paper:light(min(1, n.glow + 0.09 * n.up))
end

-- ---------------------------------------------------------------- the board
local OLD = { { 0.033, 0.03, 168, 186 }, { 0.665, 0.52, 168, 182 }, { 0.382, 0.54, 120, 150 } }      -- where papers hung before: across, down, how large where there is room
local M = {}
P.boards.board = M
function M.build(f)
	f.list, f.leafed, f.stale = "board", 1, true
	f.cast = P.cast(f, make, true)
	f.pages = P.pager(f, function(by) P.flip(f, by) end)
	f.news = CreateFrame("Frame", nil, f.foot)
	f.heard = P.word(f.news, "plain", 15, "heard")
	local function all(b) if b.on then U.act.run("showall") end end
	f.hid = P.link(f.foot, all, { face = "plain", size = 15, ink = "heard" })
	f.hid.on = false f.hid:Hide()
	f.none = CreateFrame("Frame", nil, f)
	f.none.on = false f.none:Hide()
	f.none.hid = P.link(f.none, all, { face = "plain", size = 17, ink = "title" })
	f.none.hid.on = false
	f.none.a, f.none.b = P.word(f.none, "head", 24, "title", "CENTER"), P.lines(f.none, "plain", 17, "soft", "CENTER")
	f.none.a:SetPoint("TOP") f.none.b:SetPoint("TOP", f.none.a, "BOTTOM", 0, -6) f.none.hid:SetPoint("TOP", f.none.b, "BOTTOM", 0, -12)
	f.old = {}
	for i, o in ipairs(OLD) do
		local t = CreateFrame("Frame", nil, f.none)
		t.paper = P.paper(t, "trace", i)
		f.old[i] = t
	end
end
function M.layout(f, g)
	local small = g.small and not (g.bw >= 2 * 172 + 12 and g.bh >= 2 * 190 + 7)      -- (a narrow, high book has room for the large ones)
	f.small = small
	local pw, ph, gx, gy = small and 158 or 172, small and 116 or 190, small and 8 or 12, small and 8 or 7
	local thin = not small and P.scene.k < 1 and 0.95 or 1      -- (a hall drawn smaller: a little narrower, and there are still three)
	local cols, rows = max(1, floor((g.bw + gx) / (pw * thin + gx))), max(1, floor((g.bh + gy) / (ph * 0.95 + gy)))
	-- what is left over makes them all a little larger, and higher rather than wider only a little
	local kw = max(thin, min(small and 1.12 or 1.25, (g.bw - (cols - 1) * 14) / cols / pw))
	local kh = max(0.95, min(kw * 1.12, (g.bh - 3 - (rows - 1) * (small and 8 or 12)) / rows / ph))
	local w, h = floor(pw * kw), floor(ph * kh)
	f.cols, f.rows, f.nw, f.nh = cols, rows, w, h
	f.dx = cols > 1 and P.snap((g.bw - w) / (cols - 1), f) or 0      -- (whole pixels: all columns lie equally far apart)
	f.dy = P.snap(h + (rows > 1 and min(small and 12 or 16, (g.bh - 3 - h * rows) / (rows - 1)) or 0), f)
	f.pages:at(g.x, g.fy, g.bw)
	f.news:ClearAllPoints() f.news:SetPoint("TOPLEFT", f, "TOPLEFT", g.x, -g.fy) f.news:SetSize(200, 21)
	f.heard:ClearAllPoints() f.heard:SetPoint("LEFT", f.news, "LEFT", 0, 0)
	f.hid:ClearAllPoints() f.hid:SetPoint("RIGHT", f, "TOPLEFT", g.x + g.bw - (g.small and 8 or 0), -g.fy - 10.5)      -- (at the other end of the line: there it has room beside the page number in every window)
	f.none.y = g.bh * (small and 0.27 or 0.31)
	f.none:ClearAllPoints() f.none:SetPoint("TOPLEFT", f, "TOPLEFT", g.x, -g.y - f.none.y) f.none:SetSize(g.bw, 60)
	f.stale = true
end
-- Nobody's note is up. Why, what you can do now, and where papers hung before: pale wood over the words and under them, never behind them.
local function bareWall(f, g, hid)
	local none, alone = f.none, not (U.mark() or {}).mate      -- (alone: no guildmate with Embertrace was ever heard)
	none.a:SetText(hid > 0 and "Nothing left to see" or "Nothing pinned yet")
	none.b:SetText(hid == 1 and "One note is pinned here, and you hid it." or hid > 1 and hid .. " notes are pinned here, and you hid all of them."
		or "Ask for something you need, or offer what you can make. " .. (alone and "Nobody else here has Embertrace yet. You can still pin a note and tell guild chat about it." or "Guildmates with Embertrace see it, and you only pay when it is done."))
	local w = g.bw - 40
	none.b:SetWidth(w)
	local tall = none.b:GetStringHeight()
	while w > 260 do none.b:SetWidth(w - 20) if none.b:GetStringHeight() ~= tall then break end w = w - 20 end      -- (lines of about the same length, never one word alone under them)
	none.b:SetWidth(w)
	none.hid:SetShown(hid > 0) none.hid.on = hid > 0
	none.hid:set(hid == 1 and "Show it again" or "Show them again")
	local foot = none.y + (none.a:GetStringHeight() or 29) + 6 + (none.b:GetStringHeight() or 41) + (hid > 0 and 34 or 0) + 14
	for i, o in ipairs(OLD) do
		local y = i == 1 and g.bh * o[2] or max(g.bh * o[2], foot)
		local h = min(o[4], (i == 1 and none.y - 8 or g.bh) - y)
		local w, t = o[3] * (h < 150 and 0.88 or 1), f.old[i]
		t:SetShown(not f.small and h >= 84)
		t:SetAlpha(P.day and 1 or 0.66)
		t:SetSize(w, h) t.paper:lay(w, h)
		t:SetPoint("TOPLEFT", f, "TOPLEFT", g.x + g.bw * o[1], -g.y - y)
	end
	return alone
end
local function soft(o, on, secs)      -- comes and goes softly
	if o.on == on then return end
	o.on = on
	local from = o:IsShown() and o:GetAlpha() or 0
	if on then o:Show() end
	K.fade(o, from, on and 1 or 0, secs, not on and function() o:Hide() end or nil)
end
local function told(f)                -- "Last heard 5 minutes ago" grows old while you look
	f.heard:SetText(f.alone and "" or S.heard())
	if f.asked then return end
	f.asked = true
	C_Timer.After(30, NR.timed(function() f.asked = false if f:IsVisible() then told(f) end end, "GuildHall heard"))
end
function M.draw(f, g)
	local ids, all = B.list("board"), {}
	local per = f.cols * f.rows
	local of, land, turning = max(1, math.ceil(#ids / per)), P.landing, f.turning
	P.landing = false
	for i, id in ipairs(land and ids or {}) do      -- just pinned: over to its page, and it comes down there
		local page = math.ceil(i / per)
		if id == land and page ~= f.leafed then
			f.leafed, f.stale = page, true
			if P.moving() and not P.arriving then P.arriving, turning = { 0, 0.012, 0.1 }, f:IsShown() end
		end
	end
	f.leafed = min(f.leafed, of)
	local c, first = f.cast, (f.leafed - 1) * per
	c:start(not f.stale, turning)
	c.land, f.stale = land, false
	for _, id in ipairs(ids) do all[id] = true end
	for i = 1, min(per, #ids - first) do
		local id = ids[first + i]
		local v = B.view(id)
		if v then
			local n, new = c:get(id)
			fill(n, id, v, f.nw, f.nh, f.small)
			c:put(id, n, new, g.x + (i - 1) % f.cols * f.dx, g.y + floor((i - 1) / f.cols) * f.dy, i)
		end
	end
	c:finish(all)
	f.pages:set(f.leafed, of)
	local bare, hid = #ids == 0, B.hidden()
	f.alone = bare and bareWall(f, g, hid)
	soft(f.none, bare, c.live and (bare and 0.3 or 0.14) or 0)      -- (the last one has just come down, or the first one comes)
	if hid > 0 and not bare then f.hid:set(hid == 1 and "1 hidden. Show it" or hid .. " hidden. Show them") end
	soft(f.hid, hid > 0 and not bare, c.live and 0.15 or 0)
	told(f)
	if not turning then P.enter(f.none, 1) P.enter(f.news, 3) P.enter(f.pages, 3) P.enter(f.hid, 3) end      -- (after the first papers, not before them)
	if P.mantel then P.mantel.draw(g) end
end
function M.hide(f) f.leafed, f.stale = 1, true f.cast:start(false) end
