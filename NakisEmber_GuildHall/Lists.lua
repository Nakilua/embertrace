-- Lists.lua: Yours, the guild bank's, and what is done: long slips of paper under headings on the wood, each with one button.
-- What a slip says is S.row(v, list). At the end the shelf over the fire: P.mantel.draw(g), called by every list and by the board.
local NR = _G.EmbertraceGuildHost
if not NR or not NR.guild or not NR.guild.hall then return end
local U, K, D = NR.guild, NR.kit, NR.dusk
local P = U.hall
local B, S, C = U.board, U.say, P.C
local floor, max, min = math.floor, math.max, math.min
local write = P.write

-- { heading, which list, what stands there when it is empty, a line at the right of the heading (words, or a function giving them) }
local LISTS = {
	yours = { { "You took on", "took", "Nothing yet. Pick a note from the board." }, { "You asked for", "asked", "Nothing yet. Pin what you need, and somebody may bring it." } },
	bank = { { "Waiting for a yes", "wait", "Nothing waits for you.", "Say yes, and an officer pays from the guild bank once it is done." }, { "The guild bank owes", "owe", "Everybody is paid.", "Take it out, then trade or mail it." } },
	done = { { "Done lately", "done", "Nothing yet. What you all get done is kept here for two weeks.", function() return U.shelf and U.shelf.line() end } } }

-- ---------------------------------------------------------------- one slip
local function go(n, what)
	if not n.key then return end
	NR.tips.leave()
	if what == "open" then U.page.show("errand", n.id_) else return U.act.run(what, n.id_) end
end
-- The seal comes down on the slip, and the slip stays a moment so that you see it. In Calm it is simply done.
local function press(n)
	local f = n.over
	if f.hold then return end
	if not go(n, "seal") or not P.moving() then return end
	f.hold, n.was = GetTime() + 0.95, false
	local wax = n.wax or P.seal(n.body, 58)
	n.wax = wax
	wax:SetPoint("CENTER", n.press, "CENTER", 0, 0) wax:Show()
	n.press:Hide() n.no:Hide()
	P.run(wax, 0.16, function(k) wax:SetPoint("CENTER", n.press, "CENTER", 0, 26 * (1 - k * k)) wax:SetAlpha(min(1, k * 2)) end, function()
		P.sound("stamp")
		P.run(n.body, 0.18, function(k) local d = -2.5 * math.sin(k * math.pi) n.body:SetPoint("TOPLEFT", 0, d) n.body:SetPoint("BOTTOMRIGHT", 0, d) end)
	end)
	C_Timer.After(0.9, NR.timed(function() f.hold = nil U.page.soon() end, "GuildHall seal"))
end
local function glow(n, on) n.paper:light(min(1, (P.day and 1 or 0.95) + (on and 0.05 or 0))) end
local function make(parent)
	local n = CreateFrame("Button", nil, parent)
	local b = CreateFrame("Frame", nil, n)
	n.body, n.key, n.id_, n.lean, n.was, n.act, n.stamped = b, false, false, 0, false, false, false
	b:SetPoint("TOPLEFT") b:SetPoint("BOTTOMRIGHT")
	n.paper = P.paper(b, "slip", 1)
	n.icon = P.icon(b, 38)
	n.ti, n.who, n.sub, n.count = P.lines(b, "paper", 17, "ink"), P.lines(b, "paper-it", 14.5, "ink2"), P.lines(b, "paper-it", 14.5, "ink2"), P.word(b, "paper", 17, "ink", "RIGHT")
	n.bar, n.coins, n.free = P.bar(b, 150), P.coins(b, 19), P.word(b, "paper-it", 15.5, "ink2", "RIGHT")
	local function run() if n.act == "seal" then press(n) else go(n, n.act) end end
	n.big, n.small_ = P.button(b, run, { h = 31, size = 14.5 }), P.ghost(b, run, { h = 31, size = 14.5 })
	n.press = n.big
	n.no = P.link(b, function() go(n, "refuse") end, { size = 14.5 })
	n.stamp = P.stamp(b, 17)
	n:SetScript("OnClick", NR.timed(function(self) if not (self.wax and self.wax:IsShown()) then go(self, "open") end end, "GuildHall slip"))      -- (not while its seal falls)
	n:SetScript("OnEnter", NR.timed(function(self) glow(self, true) end, "GuildHall slip"))
	n:SetScript("OnLeave", NR.timed(function(self) glow(self, false) end, "GuildHall slip"))
	return n
end
local function at(o, x, y) o:ClearAllPoints() o:SetPoint("TOPLEFT", x, -y) end
-- -> how high it has to be. A slip grows with long words, it never cuts them
local function fill(n, id, r, w, small, new)
	local worn = { r.title, r.who or "", r.sub or "", r.count or "", r.bar and r.bar[1] / max(1, r.bar[2]) or "", r.pay or "", r.free or "", r.stamp or "", tostring(r.said), tostring(r.icon), r.button and r.button[1] or "", r.button and r.button[2] or "", tostring(r.no ~= nil), n.leaf, w, tostring(small), K.px(n) }
	worn = table.concat(worn, "|")
	n.id_ = id
	glow(n, false)
	if worn == n.was and n.key then return n.tall end
	n.was = worn
	local left, right, pic = small and 13 or 17, small and 12 or 16, small and 34 or 38
	-- from the right: the button or the stamp, the pay or the count
	local x, mids = w - right, {}
	n.act = r.button and r.button[2] or false
	n.press = r.button and r.button[3] and n.big or n.small_
	n.big:Hide() n.small_:Hide() n.stamp:Hide()
	if n.wax then n.wax:Hide() end
	if r.stamp then
		n.stamp:Show()
		local sw = n.stamp:set(r.stamp, new)
		n.stamp:ClearAllPoints() n.stamp:SetPoint("CENTER", n.body, "RIGHT", -right - 40, 0)
		x = x - max(80, sw) - 14
	elseif r.button then
		local b, least = n.press, small and 110 or 118
		b.t:SetText(r.button[1])
		P.size(b.t, 14.5)
		b.fix = max(least, min(172, P.snap(P.wide(b.t) + 24, b)))
		b:set(r.button[1])
		b:ClearAllPoints() b:SetPoint("RIGHT", n.body, "RIGHT", -right, 0)
		b:Show()
		x = x - b.fix - 12
	end
	n.count:SetShown(r.count ~= nil) n.free:SetShown(r.free ~= nil) n.coins:SetShown(r.pay ~= nil)
	if r.pay then local cw = n.coins:set(r.pay) mids[1], x = { n.coins, x - cw }, x - cw - 12 end
	for _, o in ipairs({ { n.count, r.count }, { n.free, r.free } }) do
		if o[2] then o[1]:SetText(o[2]) local cw = P.wide(o[1]) mids[#mids + 1], x = { o[1], x - cw }, x - cw - 12 end
	end
	-- the middle: what, for whom, and how it goes
	local tx = left + pic + (small and 10 or 12)
	local room = x - tx
	local function line(fs, words, size, least)      -- one line if it can be, else two
		local h, ok
		while true do
			h, ok = write(fs, words, size, room)
			if ok and h < size * 1.7 or size <= least then break end
			size = size - 0.5
		end
		return h
	end
	local rows, who = {}, r.who
	n.who:SetShown(who ~= nil)
	local h1 = line(n.ti, r.title, 17, 13)
	rows[1] = { n.ti, h1 }
	if who then
		P.size(n.who, 14.5) n.who:SetWidth(0) n.who:SetText(who)
		local ww = P.wide(n.who)
		n.beside = P.wide(n.ti) + 7 + ww <= room and h1 < 26 and P.wide(n.ti) + 7 or false
		if n.beside then n.who:SetWidth(ww + 2) else rows[2] = { n.who, (line(n.who, who, 14.5, 13)) } end
	end
	n.bar:SetShown(r.bar ~= nil) n.sub:SetShown(r.sub ~= nil and not r.bar)
	n.no:SetShown(r.no ~= nil)
	local below
	if r.bar then n.bar:lay(min(150, room)) n.bar:set(r.bar[1], r.bar[2]) rows[#rows + 1] = { n.bar, 12, 5 }
	elseif r.sub then
		local words = (r.said or r.no) and "“" .. r.sub .. "”" or r.sub
		local h = line(n.sub, words, 14.5, 13.5)
		rows[#rows + 1] = { n.sub, h }
		if r.no then
			n.no:set(r.no[1])
			local sw = P.wide(n.sub)
			below = h > 24 or sw + 14 + n.no:GetWidth() > room
			if not below then n.no:ClearAllPoints() n.no:SetPoint("LEFT", n.sub, "TOPLEFT", sw + 14, -h / 2) end
		end
	elseif r.no then n.no:set(r.no[1]) below = true end
	if below then
		local ww = who and P.wide(n.who) + (n.beside or 0) + 14
		if ww and ww + n.no:GetWidth() <= room then n.no:ClearAllPoints() n.no:SetPoint("LEFT", n.who, "TOPLEFT", P.wide(n.who) + 14, -9) else rows[#rows + 1] = { n.no, 20 } end
	end
	local all = 0
	for _, o in ipairs(rows) do all = all + o[2] end
	local tall = max(small and 48 or 60, floor(all + (small and 13 or 18) + (#rows > 2 and 5 or 0)))
	local y = (tall - all) / 2 - 0.5
	for _, o in ipairs(rows) do at(o[1], tx, P.snap(y + (o[3] or 0), n)) y = y + o[2] end
	if n.beside then at(n.who, tx + n.beside, P.snap((tall - all) / 2 - 0.5 + 2, n)) end
	at(n.icon, left, P.snap((tall - pic) / 2, n))
	n.icon:SetSize(pic, pic) n.icon:set(r.icon)
	for _, o in ipairs(mids) do o[1]:ClearAllPoints() o[1]:SetPoint("LEFT", n.body, "LEFT", o[2], 0) end
	n:SetSize(w, tall)
	n.paper:turn("slip", n.leaf) n.paper:lay(w, tall)
	n.tall = tall
	return tall
end

-- ---------------------------------------------------------------- a list
local function heading(f, i)
	local h = f.heads[i]
	if h then return h end
	local top = CreateFrame("Frame", nil, f.wood)      -- (it moves up with the slips, and all its words with it)
	local low = CreateFrame("Frame", nil, top)
	h = { P.word(top, "head", 19, "title"), P.word(top, "plain", 15, "soft", "RIGHT"), P.coins(top, 18, "title"), P.lines(low, "plain", 16, "soft"), top = top, low = low, y = false, bare = false }
	top:SetSize(1, 1) low:SetSize(1, 1)
	f.heads[i] = h
	return h
end
-- The headings of the next page are others, on a second wood of their own, so that the old ones can go out under them.
local function leafOver(f)
	local old, a = f.wood, f.wood:GetAlpha()
	f.wood, f.heads, f.past.wood, f.past.heads = f.past.wood, f.past.heads, old, f.heads
	f.wood:Show()
	P.run(old, 0.1, function(k) old:SetAlpha(a * (1 - k * k)) end, function() old:Hide() end)
end
local function draw(f, g)
	if f.hold and GetTime() < f.hold then return end
	f.hold = nil
	local small, parts, all, c = g.small, LISTS[f.list], {}, f.cast
	if f.turning and not f.twice then leafOver(f) elseif f.stale and not f.turning then f.past.wood:Hide() end
	c:start(not f.stale, f.turning)
	f.stale = false
	-- Every slip is measured before it is laid: long words make it higher, and then fewer fit on a page.
	local pages, y, shown, gap = { {} }, 0, {}, small and 4 or 6
	local function flow(o, need) if y > 0 and y + need > g.bh then pages[#pages + 1], y = {}, 0 end o.y = y table.insert(pages[#pages], o) end
	local headH, slip = small and 28 or 32, small and 48 or 60
	for s, part in ipairs(parts) do
		local ids = B.list(part[2])
		if y > 0 then y = y + (small and 3 or 10) end
		flow({ head = s, ids = ids }, headH + slip)
		y = y + headH
		if #ids == 0 then flow({ none = s }, 24) y = y + (small and 26 or 32) end
		for _, id in ipairs(ids) do
			local key = part[2] .. id
			all[key] = true
			local tall = f.high[key] or slip      -- (as high as it was the last time; put right below)
			if y + tall > g.bh and y > headH then pages[#pages + 1], y = {}, 0 flow({ head = s, ids = ids, on = true }, 0) y = headH end
			flow({ key = key, id = id, list = part[2] }, 0)
			y = y + tall + gap
		end
	end
	f.leafed = min(max(1, f.leafed), #pages)
	local again, i = false, 0
	for _, o in ipairs(pages[f.leafed]) do
		if o.head then
			local part, h = parts[o.head], heading(f, o.head)
			local side, sum = part[4], 0
			if type(side) == "function" then side = side() elseif #o.ids == 0 then side = nil end
			if part[2] == "owe" then for _, id in ipairs(o.ids) do local v = B.view(id) sum = sum + (v and v.pay or 0) end end
			h[1]:SetText(part[1])
			h[1]:ClearAllPoints() h[1]:SetPoint("LEFT", h.top, "TOPLEFT", 0, -(small and 11 or 12))
			h[3]:SetShown(sum > 0)
			local used = P.wide(h[1])
			if sum > 0 then used = used + 9 + h[3]:set(sum) h[3]:SetPoint("LEFT", h[1], "RIGHT", 9, 0) end
			if not side and c.live and (h[2]:GetText() or "") ~= "" then K.fade(h[2], h[2]:GetAlpha(), 0, 0.14, function() h[2]:SetText("") end)      -- (it leaves as softly as the slip under it)
			else K.fade(h[2], 1, 1, 0) h[2]:SetText(side or "") end
			P.size(h[2], small and 14.5 or 15) P.fit(h[2], g.bw - used - 16, 11)
			h[2]:ClearAllPoints() h[2]:SetPoint("RIGHT", h.top, "TOPLEFT", g.bw, -(small and 12 or 13))
			shown[h[1]], shown[h] = true, o.y
		elseif o.none then
			local h = heading(f, o.none)
			h[4]:SetText(parts[o.none][3]) h[4]:SetWidth(g.bw)
			h.low:ClearAllPoints() h.low:SetPoint("TOPLEFT", h.top, "TOPLEFT", 0, -headH) h[4]:SetPoint("TOPLEFT")
			shown[h[4]], shown[h] = true, o.y - headH
		else
			local v = B.view(o.id)
			if v then
				i = i + 1
				local n, new = c:get(o.key)
				if new then n.key, n.was = false, false end
				local tall = fill(n, o.id, S.row(v, o.list), g.bw, small, new and c.live and not c.known[o.key])
				n.key = o.key
				if tall ~= (f.high[o.key] or slip) then f.high[o.key], again = tall, true end
				c:put(o.key, n, new, g.x, g.y + o.y, i)
			end
		end
	end
	c:finish(all)
	for _, h in pairs(f.heads) do
		local here, bare, y = shown[h[1]] or false, shown[h[4]] or false, shown[h]
		h[1]:SetShown(here) h[2]:SetShown(here)
		if bare then h.low:Show() elseif not c.live then h.low:Hide() elseif h.bare then K.fade(h.low, h.low:GetAlpha(), 0, 0.14, function() h.low:Hide() end) end
		if not here then h[3]:Hide() end
		if y and (y ~= h.y or not c.live) then c:along(h.top, h.y and h.now or y, y, function(at) h.now = at h.top:SetPoint("TOPLEFT", f, "TOPLEFT", g.x, -P.snap(g.y + at, h.top)) end) end
		if bare and not h.bare then K.fade(h.low, 0, 0, 0) c:along(h.low, 0, 1, function(k) h.low:SetAlpha(k) end) end      -- (it stands there once the last slip is gone)
		h.y, h.bare = y or false, bare
	end
	P.enter(f.wood, 1)
	if not f.turning then P.enter(f.pages, 3) end
	if again and not f.twice then f.twice = true f.stale = not c.live draw(f, g) f.twice = false return end      -- one of them is higher than thought: once more, with the room it needs
	f.pages:set(f.leafed, #pages)
	if P.mantel then P.mantel.draw(g) end
end
for name in pairs(LISTS) do
	P.boards[name] = { draw = draw,
		build = function(f)
			f.list, f.leafed, f.stale, f.heads, f.high, f.past = name, 1, true, {}, {}, { heads = {} }
			f.wood, f.past.wood = CreateFrame("Frame", nil, f), CreateFrame("Frame", nil, f)
			f.wood:SetAllPoints() f.past.wood:SetAllPoints() f.past.wood:Hide()
			f.cast = P.cast(f, make)
			f.pages = P.pager(f, function(by) P.flip(f, by) end)
		end,
		layout = function(f, g) f.stale, f.hold, f.high = true, nil, {} f.pages:at(g.x, g.fy, g.bw) end,
		hide = function(f) f.leafed, f.stale, f.hold = 1, true, nil f.cast:start(false) end }
end

-- ---------------------------------------------------------------- the shelf over the fire
-- Where each trophy lies on gh-trophies (its pixels) and in the hall (the painting's units), which stands before which, and its shadow the
-- same way. Made by tools/guildhall3d/trophies-sheet.py. By day every cell lies 256 lower on the sheet.
local PLACE = {
	bell = { 345, 2, 48, 60, 44, 311, 24, 30, 2, { 2, 186, 58, 29, 27, 312, 58, 29 } },
	arrow = { 239, 130, 102, 40, 200, 213, 51, 20, 1, { 126, 130, 57, 46, 194, 203, 57, 46 } },
	mug = { 76, 130, 48, 50, 68, 316, 24, 25, 2, { 62, 186, 54, 27, 54, 314, 54, 27 } },
	silver = { 395, 2, 44, 58, 88, 312, 22, 29, 1, { 118, 186, 55, 23, 71, 318, 55, 23 } },
	helm = { 2, 130, 72, 54, 102, 314, 36, 27, 3, { 399, 130, 62, 32, 92, 309, 62, 32 } },
	gold = { 281, 2, 62, 76, 133, 303, 31, 38, 1, { 343, 130, 54, 34, 118, 307, 54, 34 } },
	axes = { 2, 2, 176, 126, 888, 306, 88, 63, 1, { 180, 2, 99, 79, 878, 301, 99, 79 } },
	egg = { 441, 2, 50, 56, 150.5, 313, 25, 28, 4, { 185, 130, 52, 42, 137.5, 299, 52, 42 } },
}
local M, SHEET = { up = {} }, 512
P.mantel = M
local function cell(t, c) local d = P.day and 256 or 0 t:SetTexCoord(c[1] / SHEET, (c[1] + c[3]) / SHEET, (c[2] + d) / SHEET, (c[2] + d + c[4]) / SHEET) end
local function stand(key)
	local c, wall = PLACE[key], P.scene.layer("wall")
	local t = CreateFrame("Frame", nil, wall)
	t.shade, t.pic, t.about = P.pic(wall:CreateTexture(nil, "OVERLAY", nil, 1), P.ART .. "trophies"), P.pic(wall:CreateTexture(nil, "OVERLAY", nil, 1 + c[9]), P.ART .. "trophies"), false
	P.scene.at(t.shade, c[10][5], c[10][6], c[10][7], c[10][8]) P.scene.at(t.pic, c[5], c[6], c[7], c[8]) P.scene.at(t, c[5], c[6], c[7], c[8])
	t:SetFrameLevel((wall:GetFrameLevel() or 3) + c[9])
	t:EnableMouse(true)
	t:SetScript("OnEnter", NR.timed(function(self)
		local a = self.about
		if not a then return end
		NR.tips.box(self, function(b)
			b.title(a.name) b.plain(a.line)
			if a.who then b.line(a.who .. (a.at and ", " .. S.ago(a.at) or "") .. ".", "quiet") end
			if M.soon then b.line(M.soon, "hint") end
		end)
	end, "GuildHall shelf"))
	t:SetScript("OnLeave", NR.timed(function() NR.tips.leave() end, "GuildHall shelf"))
	return t
end
local function glint(t, key)          -- a new one catches the light, once
	local c = PLACE[key]
	local g = P.pic(P.scene.layer("front"):CreateTexture(nil, "OVERLAY"), D.ART .. "glow")
	g:SetBlendMode("ADD") g:SetVertexColor(1, 0.82, 0.45)
	local r = max(c[7], c[8]) * 2.4
	P.scene.at(g, c[5] + c[7] / 2 - r / 2, c[6] + c[8] / 2 - r / 2, r, r)
	P.run(t, 1.4, function(k) g:SetAlpha(0.85 * math.sin(k * math.pi)) end, function() g:Hide() P.pic(g, nil) end)
end
function M.draw(g)
	if not U.shelf then return end
	local up, soon = U.shelf.up()
	M.soon = soon
	local s, on = P.scene, {}
	local far = s.x + g.w / s.k
	for _, a in ipairs(up) do
		local c = PLACE[a.key]
		if c and s.near and c[5] >= s.x and c[5] + c[7] <= far then      -- (a smaller window doesn't show the fire, so nothing is made for it)
			on[a.key] = true
			local t, first = M.up[a.key], false
			if not t then t, first = stand(a.key), true M.up[a.key] = t end
			t.about = a
			cell(t.pic, c) cell(t.shade, c[10])
			if first and P.moving() and (a.at or 0) > (U.own().look or 0) then glint(t, a.key) end
		end
	end
	for key, t in pairs(M.up) do local is = on[key] or false t:SetShown(is) t.pic:SetShown(is) t.shade:SetShown(is) end
end
