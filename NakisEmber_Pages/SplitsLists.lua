-- Embertrace Pages (loaded on demand): the two lists of the Splits page (SplitsBook.lua holds the page itself).
--   Every level  each level against your best; the one you pick says where its time went, against your usual
--   Zones        what each zone paid you an hour, and how fast that is for its levels, against your own usual

local NR = _G.EmbertracePagesHost
local X = NR and NR.splitsBook
if not X then return end
local K, D, S, Book = NR.kit, NR.dusk, NR.splits, NR.book
local live, say, clamp = X.live, X.say, X.clamp
local LIST_TOP = 17                -- from the middle of the column names to the first row
local PANE = 700                   -- a page this wide has the details beside the list, a narrower one under it
local REACH = Book.INK_L - Book.SHEET_L      -- a lit row reaches this far out to the left of its words, as on every list

local PRESS, PLAIN, SMALLER = { "press" }, { "body" }, { "body", "small" }      -- a zone's name in its row, largest first

local function text(parent, kind, right)
	local fs = K.text(parent, kind, "OVERLAY", right and "RIGHT" or nil)
	fs:SetWordWrap(false)
	return fs
end
-- the middle of a line of words at x, y down the page (`right`: x is where it ends)
local function at(fs, page, x, y, right)
	fs:ClearAllPoints()
	fs:SetPoint(right and "RIGHT" or "LEFT", page.host, "TOPLEFT", x, -y)
end
local function rowButton(parent, click)
	local r = CreateFrame("Button", nil, parent)
	r.it, r.hot = false, false
	r:SetScript("OnEnter", function(self) self.hot = true self:light() end)
	r:SetScript("OnLeave", function(self) self.hot = false self:light() end)
	r:SetScript("OnClick", NR.timed(function(self) if self.it then click(self.it) end end))
	return r
end
-- a bar with a middle: faster runs left of it, slower right of it
local function middleBar(r)
	r.trough = K.flat(r, "BORDER")
	K.thin(r.trough, "h", 4)
	r.part = K.flat(r, "ARTWORK")
	K.thin(r.part, "h", 4)
	r.mid = K.flat(r, "ARTWORK", 1)
	r.mid:SetPoint("CENTER", r.trough, "CENTER")
	r.mid:SetHeight(12)
	K.thin(r.mid, "w", 1)
end
local function lean(r, w, by, most, ink)
	r.part:ClearAllPoints()
	r.part:SetPoint(by < 0 and "RIGHT" or "LEFT", r.trough, "CENTER")
	r.part:SetWidth(math.max(2, w * 0.485 * math.min(1, math.abs(by) / most)))
	K.paint(r.part, ink)
	r.part:SetShown(by ~= 0 and w > 0)
	r.mid:SetShown(w > 0)
	K.paint(r.mid, NR.skin().sub, 0.9)
end
-- facts: a name on the left, what it is on the right, one under the other
local function facts(host, n)
	local f = { k = {}, v = {}, rule = K.flat(host, "ARTWORK") }
	K.thin(f.rule, "h", 1)
	for i = 1, n do f.k[i], f.v[i] = text(host, "body"), text(host, "body", true) end
	-- put(list): { { name, what }, ... } from `y` down, as many as stand above `foot`
	function f:put(page, list, x, right, y, step, foot)
		local skin, any = NR.skin(), false
		for i = 1, n do
			local it = list[i]
			local on = it and y + (i - 1) * step <= foot
			self.k[i]:SetShown(on and true or false) self.v[i]:SetShown(on and true or false)
			if on then
				any = true
				self.k[i]:SetText(it[1]) self.v[i]:SetText(it[2])
				at(self.k[i], page, x, y + (i - 1) * step) at(self.v[i], page, right, y + (i - 1) * step, true)
				K.ink(self.k[i], skin.sub) K.ink(self.v[i], skin.text)
			end
		end
		self.rule:ClearAllPoints()
		self.rule:SetPoint("TOPLEFT", page.host, "TOPLEFT", x, -(y - 23))
		self.rule:SetWidth(math.max(1, right - x))
		K.paint(self.rule, skin.line, 0.16)
		self.rule:SetShown(any)
	end
	return f
end
-- the fine line over the details, where they stand under the list
local function divide(line, page, on, x, right, y)
	line:SetShown(on)
	if not on then return end
	line:ClearAllPoints()
	line:SetPoint("TOPLEFT", page.host, "TOPLEFT", x, -y)
	line:SetWidth(math.max(1, right - x))
	K.paint(line, NR.skin().line, 0.16)
end

-- ---------------------------------------------------------------- every level
local levels = {}
do
	local G = {}                       -- the page's measures (layout)
	local items, rows, scroll = {}, {}, nil
	local spent, usual = {}, {}
	local page
	local COLS = { time = 76, words = 158 }

	-- the level still running: how long is left to beat your best for it, then how far past it you are
	local function running(onLevel)
		local skin, best = NR.skin(), live.bests[live.level + 1]
		if live.alone or not (live.c.levelWhole and best) then return "right now", skin.accent end
		local left = best - onLevel
		if left <= 0 then return X.span(-left) .. " over", skin.sub end
		return X.short(left) .. " left to beat it", live.gold
	end
	local function runBar(r, onLevel)
		local best = live.alone and X.usual(live.level) or live.bests[live.level + 1] or X.usual(live.level)
		local part = best and best > 0 and math.min(1, onLevel / best) or 0
		r.part:SetWidth(math.max(1, G.bar * part))
		r.part:SetShown(part > 0 and G.bar > 0)
	end
	local function paintRow(r, it)
		local skin = NR.skin()
		r.lv:SetText(it.L)
		r.trough:SetShown(G.bar > 0)
		K.paint(r.trough, skin.line, 0.09)
		if it.now then
			local on = S.onLevel()
			local words, ink = running(on)
			say(r.words, words) say(r.time, S.clock(on))
			K.ink(r.words, ink) K.ink(r.lv, skin.accent)
			X.mark(r.dot, "now")
			r.part:ClearAllPoints()
			r.part:SetPoint("LEFT", r.trough, "LEFT")
			D.fade(r.part, "HORIZONTAL", skin.deep, 1, skin.accent, 1)
			runBar(r, on)
			r.mid:Hide()
		else
			local words, ink, tone, by = X.verdict(it.sp, live.bests[it.L + 1], it.L)
			say(r.words, words) say(r.time, S.clock(it.sp.secs))
			K.ink(r.words, ink) K.ink(r.lv, skin.text)
			X.mark(r.dot, tone)
			lean(r, G.bar, by or 0, live.most, tone == "gold" and live.gem or tone and skin.good or live.plain)
		end
		K.ink(r.time, skin.text)
		r:light()
	end
	local function makeRow()
		local r = rowButton(page.list, function(it) X.pickLevel(it.L) end)
		function r:light() D.lit(self, NR.skin(), self.it and self.it.L == live.picked, self.hot, G.listW + REACH + 2) end
		r.dot = D.mark(r, "bead", 9)
		r.dot:SetPoint("CENTER", r, "LEFT", REACH + 5, 0)
		r.lv = K.text(r, "bold")
		r.lv:SetPoint("LEFT", REACH + 24, 0)
		middleBar(r)
		r.trough:SetPoint("LEFT", REACH + 62, 0)
		r.words, r.time = text(r, "body", true), text(r, "body", true)
		return r
	end
	local function paintRows()
		local n = 0
		for k = 1, math.max(G.fit, #rows) do
			local r, it = rows[k], k <= G.fit and items[scroll.offset + k] or nil
			if it and not r then r = makeRow() rows[k] = r end
			if r then
				r.it = it or false
				if it then
					n = k
					r:ClearAllPoints()
					r:SetPoint("TOPLEFT", page.list, "TOPLEFT", -REACH, -(k - 1) * G.rowH)
					r:SetSize(G.listW + REACH + 2, G.rowH)
					r.trough:SetWidth(math.max(1, G.bar))
					r.time:SetPoint("RIGHT", r, "LEFT", REACH + G.listW, 0)
					r.words:SetPoint("RIGHT", r, "LEFT", REACH + G.listW - COLS.time, 0)
					paintRow(r, it)
				end
				r:SetShown(it and true or false)
			end
		end
		return n
	end

	-- ------------------------------------------------------------ the one you picked
	-- One thing to say about it: the pile that stands out most against your usual. A slow level is told by what took
	-- longer, a quick one by what took less.
	local MIN = 120                    -- less than two minutes, or four parts in a hundred, is no difference
	local function headline(piles, usualHas, secs, now, slow)
		local most, up, least, down, all = 0, nil, 0, nil, 0
		for k = 1, 6 do
			all = all + piles[k]
			if usualHas then
				local d = piles[k] - usual[k]
				if d > most then most, up = d, k elseif d < least then least, down = d, k end
			end
		end
		if usualHas then
			local line = math.max(MIN, secs * 0.04)
			if now then return up and most >= line and ("Already more time %s than usual"):format(X.WORDS[up]) or "Nothing stands out yet", most >= line and up end
			local over = 0
			for k = 1, 6 do over = over + piles[k] - usual[k] end
			if up and most >= line and (slow or over > -line) then return ("More time %s than usual"):format(X.WORDS[up]), up end
			if down and -least >= line then return ("Less time %s than usual"):format(X.WORDS[down]), down end
			if up and most >= line then return ("More time %s than usual"):format(X.WORDS[up]), up end
			return "Much like your usual"
		end
		if now then return "Where your time is going" end
		for k = 1, 6 do if piles[k] >= all * 0.4 then return "Mostly " .. X.WORDS[k] end end
		return "A bit of everything"
	end

	local function bestOf(L)                -- whose your best for level L is
		local best = live.bests[L + 1]
		if not best then return nil end
		local sp = live.c.splits and live.c.splits[L + 1]
		if sp and sp.whole and sp.secs == best then return nil end      -- (this one: its words over the bars say so)
		for key, r in pairs(NakisRoadSettings.runs or {}) do
			if key ~= S.runKey() and r.s and r.s[L + 1] == best then return ("%s on %s"):format(S.clock(best), r.name or key) end
		end
		return S.clock(best)
	end

	local lines = {}
	local function paintPane()
		local skin, L = NR.skin(), live.picked
		local it
		for _, i in ipairs(items) do if i.L == L then it = i end end
		page.detail:SetShown(it and true or false)
		if not it then return end
		local now = it.now
		local sp = it.sp
		local secs = now and S.onLevel() or sp.secs
		if now then live.paintedAt = secs end
		local how = now and S.nowSpent(spent) or sp.how
		local all = 0
		for k = 1, 6 do all = all + (how and how[k] or 0) end
		local whole = now and secs - all <= 60 or not now and X.counted(sp)
		if all < (now and X.SOON or 1) then how = nil end      -- (its first two minutes say nothing about a level)
		divide(page.line, page, not G.beside, G.x, G.right, G.lineY)
		page.pTitle:SetText("Level " .. L)
		K.ink(page.pTitle, skin.title)
		say(page.pTime, S.clock(secs))
		K.ink(page.pTime, skin.text)
		local words, ink, tone, by = nil, skin.soft, nil, nil
		if now then words = "so far"
		else
			words, ink, tone, by = X.verdict(sp, live.bests[L + 1], L)
			if tone ~= "gold" and tone ~= "good" then ink = skin.soft end
			if words:find("faster$") or words:find("slower$") then words = words .. (live.alone and " than your usual" or tone == "gold" and " than your old best" or " than your best") end
		end
		page.pWords:SetText(words)
		K.ink(page.pWords, ink)
		X.sized(page.pTime, G.beside and not G.tight and 40 or G.beside and 28 or 20)
		X.fit(page.pWords, G.right - G.x - (page.pTime:GetStringWidth() or 0) - (G.beside and 12 or 24) - (G.beside and 0 or page.pTitle:GetStringWidth() or 0), "body", "small", "tiny")
		-- what stands out
		local list = whole and X.usualPiles(L, usual)
		local head, big
		if not how then head = now and "This fills in as you play." or "This level is from before Embertrace counted where the time goes."
		elseif not whole then head = now and "Counted since the update" or "Counted from partway through"
		else head, big = headline(how, list, secs, now, by and by > 0) end
		page.pHead:SetText(head)
		local plain = not how
		X.role(page.pHead, plain and "body" or G.beside and "title" or "head")
		page.pHead:SetWordWrap(plain)
		page.pHead:SetWidth(G.right - G.x)
		if not plain then X.fit(page.pHead, G.right - G.x, G.beside and "title" or "head", "head", "body") end
		K.ink(page.pHead, plain and skin.sub or skin.text)
		-- the six piles: bars with your usual marked on them beside the list, one strip under it
		page.strip:shown(how and not G.beside)
		if how and not G.beside then page.strip:set(how) page.strip:shown(true) end
		local top = 1
		for k = 1, 6 do top = math.max(top, how and how[k] or 0, list and usual[k] or 0) end
		live.top = top
		for k = 1, 6 do
			local b = page.piles[k]
			local on = how and G.beside and true or false
			for _, o in ipairs({ b.k, b.v, b.trough }) do o:SetShown(on) end
			b.fill:SetShown(on and how[k] >= 1) b.tick:SetShown(on and list and true or false)
			if on then
				b.v:SetText(X.short(how[k]))
				b.fill:SetWidth(math.max(2, G.pileW * how[k] / top))
				K.ink(b.k, big == k and skin.text or skin.soft) K.ink(b.v, skin.text)
				K.paint(b.trough, skin.line, 0.09) K.paint(b.fill, X.hue(k))
				if list then
					b.tick:ClearAllPoints()
					b.tick:SetPoint("CENTER", b.trough, "LEFT", math.min(G.pileW - 1, math.max(1, G.pileW * usual[k] / top)), 0)
					K.paint(b.tick, skin.text)
				end
			end
		end
		local key = page.usual
		key:SetShown(how and G.beside and list and true or false)
		if list then
			K.paint(key.tick, skin.text) K.ink(key.t, skin.sub)
			key.t:SetText(now and "your usual for a whole level" or "your usual")
			key:SetWidth(12 + (key.t:GetStringWidth() or 0))
			key:explain("Your usual", ("What a level this size takes you, going by your levels %s."):format(X.join(list)))
		end
		-- and the rest of it
		for i = #lines, 1, -1 do lines[i] = nil end
		if G.beside then
			local z, z2, q, d = how and how.z, how and how.z2, how and how.q, how and how.d
			if now then
				local a = live.c.tally or {}
				q, d = a.q, a.d
				z, z2 = nil, nil
			end
			if z then
				local both = z2 and z .. ", " .. z2 or z
				page.facts.v[1]:SetText(both)
				if z2 and (page.facts.v[1]:GetStringWidth() or 0) > G.right - G.x - 60 then
					lines[1], lines[2] = { "Where", z }, { "", z2 }
				else lines[1] = { "Where", both } end
			end
			if how then lines[#lines + 1] = { "Quests handed in", tostring(q or 0) } lines[#lines + 1] = { "Deaths", tostring(d or 0) } end
			local who = not live.alone and bestOf(L)
			if who then lines[#lines + 1] = { "Your best", who } end
			local use = live.alone and not now and X.usual(L)
			if use then lines[#lines + 1] = { "Your usual", "about " .. X.mins(use / 60) } end
		end
		local y = plain and G.headY - 12 + (page.pHead:GetStringHeight() or 20) + 42 or (list and G.keyY or G.keyY - G.step) + (G.tight and 34 or 51)
		page.facts:put(page, lines, G.x, G.right, y, G.tight and 20 or 24, G.foot)
	end

	-- the marks, and what they stand for; then all of it added up
	local function paintFoot(n)
		local skin = NR.skin()
		local y = G.rowsY + n * G.rowH
		local x = Book.INK_L
		for i, it in ipairs(page.key) do
			it.dot:SetShown(G.keys) it.t:SetShown(G.keys)
			if G.keys then
				it.t:SetText(live.alone and (i == 2 and "faster than your usual" or i == 3 and "as usual or slower") or it.words)
				local on = page.seen[i]            -- only the marks that are on the list
				it.dot:SetShown(on) it.t:SetShown(on)
				if on then
					it.dot:ClearAllPoints()
					it.dot:SetPoint("CENTER", page.host, "TOPLEFT", x + 5, -(y + 18))
					X.mark(it.dot, i == 1 and "gold" or i == 2 and "good" or nil)
					at(it.t, page, x + 17, y + 18)
					K.ink(it.t, skin.sub)
					x = x + 17 + (it.t:GetStringWidth() or 0) + 26
				end
			end
		end
		local t = page.totals
		t:SetShown(G.sum)
		if not G.sum then return end
		local all, timed, behind, atBest = 0, 0, 0, 0
		for _, it in ipairs(items) do
			if not it.now then
				all = all + it.sp.secs
				if it.sp.whole then
					timed = timed + 1
					local best = live.bests[it.L + 1]
					if best and it.sp.secs > best then behind = behind + it.sp.secs - best end
					atBest = atBest + math.min(best or it.sp.secs, it.sp.secs)
				end
			end
		end
		local hex = NR.hex(skin.text)
		local words = timed == 0 and (items[1] and items[1].now and "Every level you finish is added here." or "") or ("%s%d|r level%s timed, %s%s|r in all."):format(hex, timed, timed == 1 and "" or "s", hex, S.long(all))
		if timed > 0 and not live.alone then
			words = words .. (behind >= 60 and (" %s%s|r behind your best times on any character."):format(hex, S.long(behind)) or behind == 0 and " Every one is your best time on any character." or "")
		end
		t.t:SetText(words)
		K.ink(t.t, skin.sub)
		X.fit(t.t, G.listW, "body", "small", "tiny")
		t:ClearAllPoints()
		t:SetPoint("LEFT", page.host, "TOPLEFT", Book.INK_L, -(y + (x > Book.INK_L and 46 or 18)))
		t:SetSize(math.max(1, t.t:GetStringWidth() or 0), 22)
		local far = S.winBack(3, 60)
		if live.alone or behind < 60 then t:explain(nil)
		else
			t:explain("All your levels", ("At your best time for every one, they would have taken %s.%s%s"):format(S.long(atBest),
				#far > 0 and (" You lost the most on level%s %s."):format(#far > 1 and "s" or "", X.join(far)) or "",
				(live.streak or 0) >= 2 and ("\n\n%d new bests in a row!"):format(live.streak) or ""))
		end
	end

	function X.pickLevel(L)
		X.picked = L
		X.seek = true
		if X.view ~= "levels" then X.turn("levels") else Book.redraw() end
	end

	function levels.draw(p, c, bests, level, skin)
		for k = #items, 1, -1 do items[k] = nil end
		if level < S.CAP then items[1] = { L = level, now = true } end
		live.most = 120
		local seen = page.seen
		seen[1], seen[2], seen[3] = false, false, false
		for _, lv in ipairs(X.levels) do
			if lv <= level then
				local it = { L = lv - 1, sp = c.splits[lv] }
				items[#items + 1] = it
				local _, _, tone, by = X.verdict(it.sp, bests[lv], it.L)
				live.most = math.max(live.most, math.abs(by or 0))
				if tone == "gold" then seen[1] = true elseif tone == "good" then seen[2] = true elseif tone == false then seen[3] = true end
			end
		end
		page.note:SetText(#items > 1 and "Click a level to see where its time went." or "How long each level takes you.")
		-- the one you picked, while it is still on the list; else the last one you finished
		local picked
		for i, it in ipairs(items) do if it.L == X.picked then picked = i end end
		picked = picked or items[1] and items[1].now and #items > 1 and 2 or 1
		live.picked = items[picked] and items[picked].L
		scroll.visible = G.fit
		if X.seek and (picked <= scroll.offset or picked > scroll.offset + G.fit) then scroll.offset = picked - math.ceil(G.fit / 2) end
		X.seek = nil
		scroll:set(#items)
		page.empty:SetShown(#items == 0)
		K.ink(page.empty, skin.sub)
		for i, h in ipairs({ page.hLevel, page.hWords, page.hTime }) do K.ink(h, skin.sub) h:SetShown(#items > 0) end
		page.hWords:SetText(live.alone and "Against your usual" or "Against your best")
		paintFoot(paintRows())
		paintPane()
	end
	function levels.tick()
		local on = S.onLevel()
		for _, r in ipairs(rows) do
			if r.it and r.it.now then
				local words, ink = running(on)
				say(r.words, words) say(r.time, S.clock(on))
				K.ink(r.words, ink)
				runBar(r, on)
			end
		end
		-- its details: the clock every second, all the rest of them (words, bars, marks) every fifth
		if live.picked ~= live.level then return end
		if math.floor(on) % 5 == 0 or on - (live.paintedAt or -9) >= 5 then paintPane() else say(page.pTime, S.clock(on)) end
	end

	function levels.layout(p, w, h, under)
		local all, low = w - Book.INK_L - Book.PANE_R, h < 560
		G.beside, G.tight, G.low = all >= PANE, h < 600, low
		local headY = under and 108 or low and 104 or 117
		G.rowH = low and 26 or 30
		G.rowsY = headY + LIST_TOP
		local paneW = clamp(math.floor(all * 0.367), 290, 420)
		G.listW = G.beside and all - paneW - 48 or all - 16
		G.sum, G.keys = h >= 430, not low
		local under2 = G.beside and 0 or (h >= 560 and 164 or 128)           -- the details under a narrow list
		local foot = (G.keys and 62 or G.sum and 34 or 6) + 18 + under2
		G.fit = math.max(3, math.floor((h - foot - G.rowsY) / G.rowH))
		G.bar = clamp(G.listW - 62 - COLS.time - COLS.words - 8, 0, 300)
		if G.bar < 40 then G.bar = 0 end
		at(page.hLevel, page, Book.INK_L + 24, headY)
		at(page.hWords, page, Book.INK_L + G.listW - COLS.time, headY, true)
		at(page.hTime, page, Book.INK_L + G.listW, headY, true)
		at(page.empty, page, Book.INK_L, headY)
		page.list:ClearAllPoints()
		page.list:SetPoint("TOPLEFT", page.host, "TOPLEFT", Book.INK_L, -G.rowsY)
		page.list:SetSize(G.listW, G.fit * G.rowH)
		scroll.span = G.fit * G.rowH
		scroll:place(4, 4, G.beside and 15 or 14)
		-- the details
		G.right = w - Book.PANE_R
		G.x = G.beside and G.right - paneW or Book.INK_L
		G.foot = h - 24
		G.lineY = h - under2 - 16
		if G.beside then
			local t = G.tight
			G.step = t and 22 or 31
			at(page.pTitle, page, G.x, headY)
			X.role(page.pTitle, "pane")
			page.pTime:ClearAllPoints()
			page.pTime:SetPoint("BOTTOMLEFT", page.host, "TOPLEFT", G.x, -(headY + (t and 48 or 66)))
			page.pWords:ClearAllPoints()
			page.pWords:SetPoint("BOTTOMLEFT", page.pTime, "BOTTOMRIGHT", 12, t and 4 or 8)
			G.headY = headY + (t and 66 or 97)
			local barsY = G.headY + (t and 28 or 38)
			G.pileW = paneW - 106 - 62
			for k = 1, 6 do
				local b, y = page.piles[k], barsY + (k - 1) * G.step
				at(b.k, page, G.x, y) at(b.v, page, G.right, y, true)
				b.trough:ClearAllPoints()
				b.trough:SetPoint("LEFT", page.host, "TOPLEFT", G.x + 106, -y)
				b.trough:SetWidth(G.pileW)
			end
			G.keyY = barsY + 5 * G.step + (t and 24 or 33)
			page.usual:ClearAllPoints()
			page.usual:SetPoint("LEFT", page.host, "TOPLEFT", G.x + 106, -G.keyY)
		else
			local top = h - under2 - 8
			at(page.pTitle, page, G.x, top + 12)
			X.role(page.pTitle, "title")
			page.pTime:ClearAllPoints()
			page.pTime:SetPoint("LEFT", page.pTitle, "RIGHT", 14, 0)
			page.pWords:ClearAllPoints()
			page.pWords:SetPoint("LEFT", page.pTime, "RIGHT", 10, 0)
			local roomy = under2 > 140
			G.headY, G.keyY, G.step = top + (roomy and 42 or 38), h, 0
			page.strip:place(G.x, top + (roomy and 66 or 56), all, all >= 450 and 3 or 2, 22)
		end
		page.pHead:ClearAllPoints()
		page.pHead:SetPoint("TOPLEFT", page.host, "TOPLEFT", G.x, -(G.headY - 12))
	end

	function levels.build(p, host)
		page = setmetatable({}, { __index = p })       -- its own pieces, never a frame itself: what stands on the page stands on page.host
		page.host = host
		page.hLevel, page.hWords, page.hTime = text(host, "body"), text(host, "body", true), text(host, "body", true)
		page.hLevel:SetText("Level") page.hTime:SetText("Time")
		page.empty = text(host, "body")
		page.empty:SetText("Embertrace wasn't there for any of your levels.")
		page.list = CreateFrame("Frame", nil, host)
		scroll = K.scroller(page.list, 10, function() Book.redraw() end)
		page.key, page.seen = {}, {}
		for i, words in ipairs({ "new best", "your best", "slower than your best" }) do
			page.key[i] = { words = words, dot = D.mark(host, "bead", 9), t = text(host, "body") }
		end
		page.totals = X.spot(host)
		page.totals.t = text(page.totals, "body")
		page.totals.t:SetPoint("LEFT")
		local d = CreateFrame("Frame", nil, host)
		d:SetAllPoints()
		page.detail = d
		page.line = K.flat(d, "ARTWORK")
		K.thin(page.line, "h", 1)
		page.pTitle, page.pTime, page.pWords = text(d, "pane"), text(d, "clock"), text(d, "body")
		page.pHead = K.text(d, "title")
		page.pHead:SetJustifyV("TOP")
		page.piles = {}
		for k = 1, 6 do
			local b = { k = text(d, "body"), v = text(d, "body", true), trough = K.flat(d, "BORDER"), fill = K.flat(d, "ARTWORK"), tick = K.flat(d, "ARTWORK", 2) }
			b.k:SetText(X.NAMES[k])
			b.trough:SetHeight(6) b.fill:SetHeight(6)
			b.fill:SetPoint("LEFT", b.trough, "LEFT")
			b.tick:SetSize(2, 14)
			page.piles[k] = b
		end
		local u = X.spot(d)
		u:SetHeight(20)
		u.tick, u.t = K.flat(u, "ARTWORK"), text(u, "body")
		u.tick:SetSize(2, 14)
		u.tick:SetPoint("LEFT") u.t:SetPoint("LEFT", 10, 0)
		page.usual = u
		page.strip = X.strip(d)
		page.facts = facts(d, 5)
		rawset(p, "every", page)
		levels.rows, levels.scroll, levels.G = rows, scroll, G
	end
end

-- ---------------------------------------------------------------- zones
-- A zone is on the list after half an hour in it; a town never is (you shop there, you don't level). Its speed is
-- its XP an hour against what your own pace, taken over all the zones here, would have given at its levels: so a
-- late zone, which pays more an hour to everyone, is not simply the best one.
local zones = {}
do
	local G = {}
	local items, rows, scroll = {}, {}, nil
	local page
	local TOWN = 0.7

	-- the map of a zone by its name: asked of the game once
	local maps
	local function mapOf(name)
		if not maps then
			maps = {}
			local info = C_Map and C_Map.GetMapInfo
			for _, ids in ipairs({ { 1411, 1458 }, { 2482, 2482 }, { 2521, 2521 }, { 2548, 2548 }, { 2652, 2652 } }) do
				for id = ids[1], ids[2] do
					local ok, i = pcall(info or error, id)
					if ok and i and i.name then maps[i.name] = maps[i.name] or id end
				end
			end
		end
		return maps[name]
	end

	local function byLevel(a, b)
		if (a.hi or 0) ~= (b.hi or 0) then return (a.hi or 0) > (b.hi or 0) end
		if (a.lo or 0) ~= (b.lo or 0) then return (a.lo or 0) > (b.lo or 0) end
		if a.secs ~= b.secs then return a.secs > b.secs end
		return a.name < b.name
	end
	-- every zone with half an hour or more in it, the highest first: { name, secs, hour, lo, hi, by = how much faster
	-- than your usual (0.1: a tenth), z = its own counts or nil }
	function X.zones()
		local c = NakisRoadChar or {}
		local out, at1 = {}, {}
		local steady, spentAll = 0, 0
		for name, z in pairs(c.zoneTime or {}) do
			local secs = 0
			for k = 1, 6 do secs = secs + (z[k] or 0) end
			if secs >= S.ZONE_MIN and (z.xp or 0) > 0 and (z[3] or 0) < secs * TOWN then
				local it = { name = name, secs = secs, hour = z.xp / secs * 3600, lo = z.lo, hi = z.hi, z = z }
				out[#out + 1], at1[name] = it, it
				steady, spentAll = steady + (z.steady or 0), spentAll + secs
			end
		end
		local n = #out
		for _, it in ipairs(out) do
			if n > 1 and steady > 0 and it.z.steady then it.by = (it.z.steady / it.secs) / (steady / spentAll) - 1 end
		end
		-- from before the counting: what each guide's zone paid, where that is the longer record
		for key, z in pairs(c.zonePay or {}) do
			local route = NR.routes[key]
			local info = route and not route.special and route.zone and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(route.zone)
			local name = info and info.name or route and not route.special and route.name
			if name and z.secs >= S.ZONE_MIN and z.xp > 0 then
				local it = at1[name]
				if not it then
					it = { name = name, secs = 0 }
					out[#out + 1], at1[name] = it, it
				end
				if z.secs > it.secs then it.counted, it.secs, it.hour, it.longer = it.counted or it.secs, z.secs, z.xp / z.secs * 3600, true end
			end
		end
		table.sort(out, byLevel)
		return out
	end

	local function percent(by) return math.floor(math.abs(by) * 100 + 0.5) end
	local function speed(it)
		local skin = NR.skin()
		if not it.by then return "", skin.sub, 0 end
		local p = percent(it.by)
		if p == 0 then return "even", skin.sub, 0 end
		return p .. (it.by > 0 and "% faster" or "% slower"), it.by > 0 and skin.good or skin.sub, it.by > 0 and -p or p
	end
	local function paintRow(r, it)
		local skin = NR.skin()
		local on = it.name == live.zone
		r.name:SetWidth(G.nameW)
		r.name:SetText(it.name)
		-- a dungeon's long name is said without its "The", then smaller, before it would ever be cut
		local _, whole = K.shrink(r.name, G.nameW, on and PRESS or PLAIN)
		if not whole then
			r.name:SetText((it.name:gsub("^The ", "")))
			local _, fits = K.shrink(r.name, G.nameW, SMALLER)
			whole = fits
			local face, size = r.name:GetFont()
			while not whole and size and size > 9 do
				size = size - 0.5
				K.setFont(r.name, face, size)
				whole = (r.name:GetUnboundedStringWidth() or 0) <= G.nameW
			end
		end
		r.lv:SetText(not it.lo and "" or it.lo == (it.hi or it.lo) and tostring(it.lo) or ("%d to %d"):format(it.lo, it.hi))
		r.time:SetText(S.long(it.secs))
		r.hour:SetText(X.hourly(it.hour))
		local words, ink, by = speed(it)
		r.speed:SetText(words)
		K.ink(r.name, skin.text) K.ink(r.lv, skin.sub) K.ink(r.time, skin.soft) K.ink(r.hour, skin.text) K.ink(r.speed, ink)
		r.lv:SetShown(G.lv)
		r.trough:SetShown(G.full and it.by and true or false)
		K.paint(r.trough, skin.line, 0.09)
		lean(r, G.full and it.by and 48 or 0, by, live.mostBy, by < 0 and skin.good or live.plain)
		r:light()
	end
	local function makeRow()
		local r = rowButton(page.list, function(it) X.zone = it.name Book.redraw() end)
		function r:light() D.lit(self, NR.skin(), self.it and self.it.name == live.zone, self.hot, G.listW + REACH + 2) end
		r.name, r.lv, r.time = text(r, "body"), text(r, "body"), text(r, "body")
		r.hour, r.speed = text(r, "body", true), text(r, "body", true)
		r.name:SetPoint("LEFT", REACH, 0)
		middleBar(r)
		r.trough:SetWidth(48)
		return r
	end
	local function paintRows()
		local n = 0
		for k = 1, math.max(G.fit, #rows) do
			local r, it = rows[k], k <= G.fit and items[scroll.offset + k] or nil
			if it and not r then r = makeRow() rows[k] = r end
			if r then
				r.it = it or false
				if it then
					n = k
					r:ClearAllPoints()
					r:SetPoint("TOPLEFT", page.list, "TOPLEFT", -REACH, -(k - 1) * G.rowH)
					r:SetSize(G.listW + REACH + 2, G.rowH)
					r.lv:SetPoint("LEFT", REACH + G.levels, 0)
					r.time:SetPoint("LEFT", REACH + G.time, 0)
					r.hour:SetPoint("RIGHT", r, "LEFT", REACH + G.hour, 0)
					r.trough:SetPoint("LEFT", REACH + G.hour + 16, 0)
					r.speed:SetPoint("RIGHT", r, "LEFT", REACH + G.listW, 0)
					paintRow(r, it)
				end
				r:SetShown(it and true or false)
			end
		end
		return n
	end

	local piles, lines = {}, {}
	local function paintPane()
		local skin, it = NR.skin(), nil
		local fast, slow
		for _, i in ipairs(items) do
			if i.name == live.zone then it = i end
			if i.by then
				if not fast or i.by > fast.by then fast = i end
				if not slow or i.by < slow.by then slow = i end
			end
		end
		page.detail:SetShown(it and true or false)
		if not it then return end
		-- its picture, its name on it; or the name alone where there is none (a dungeon) or no room
		local map = mapOf(it.name)
		local pic = map and G.picH > 0
		page.pic:SetShown(pic and true or false)
		divide(page.line, page, not G.beside and not pic, G.x, G.right, G.lineY)
		if pic then
			D.view(page.view, map, G.right - G.x, G.picH)
			D.fade(page.shade, "VERTICAL", skin.light and { 0.05, 0.04, 0.03 } or skin.ground, 0.88, skin.ground, 0)
			K.cut(page.over, "cut", skin, 8, "all", skin.ground)
			page.rim:set(K.GLASS .. "tilerim", skin.line[1], skin.line[2], skin.line[3], 0.35)
		end
		page.pName:SetText(it.name)
		K.ink(page.pName, pic and { 1, 0.98, 0.94 } or skin.title)
		page.pName:ClearAllPoints()
		if pic then page.pName:SetPoint("BOTTOMLEFT", page.pic, "BOTTOMLEFT", 16, 12)
		else page.pName:SetPoint("LEFT", page.host, "TOPLEFT", G.x, -G.nameY) end
		X.fit(page.pName, G.right - G.x - (pic and 32 or 0), "pane", "title", "head")
		-- how it went
		local p, head = it.by and percent(it.by) or 0, nil
		if not it.z then head = "Timed before Embertrace counted where the time goes."
		elseif not it.by then head = "One more zone and I can compare."
		elseif it == fast and p > 0 then head = "Your fastest zone so far"
		elseif it == slow and p > 0 then head = "Your slowest zone so far"
		elseif p < 2 then head = "Right at your usual pace"
		else head = ("%d%% %s than your usual"):format(p, it.by > 0 and "faster" or "slower") end
		local plain = not (it.z and it.by)
		page.pHead:SetText(head)
		X.role(page.pHead, plain and "body" or G.beside and "title" or "head")
		page.pHead:SetWordWrap(plain)
		page.pHead:SetWidth(G.right - G.x)
		if not plain then X.fit(page.pHead, G.right - G.x, G.beside and "title" or "head", "head", "body") end
		K.ink(page.pHead, plain and skin.sub or skin.text)
		local y = pic and G.top + G.picH + 30 or G.nameY + (G.beside and 32 or G.roomy and 30 or 26)
		page.pHead:ClearAllPoints()
		page.pHead:SetPoint("TOPLEFT", page.host, "TOPLEFT", G.x, -(y - 12))
		-- its older record is longer than what was counted: the six figures under it are not all of it, and it says so
		-- (beside a list as a line of its own under them, under one next to how it went)
		page.since:SetText(it.longer and not plain and not G.beside and "(only since the update)" or "")
		page.since:SetShown((page.pHead:GetStringWidth() or 0) + 10 + (page.since:GetStringWidth() or 0) <= G.right - G.x)
		page.since:ClearAllPoints()
		page.since:SetPoint("LEFT", page.pHead, "LEFT", (page.pHead:GetStringWidth() or 0) + 10, -1)
		K.ink(page.since, skin.sub)
		if plain then y = y + math.max(0, (page.pHead:GetStringHeight() or 0) - 24) end       -- (a second line)
		for k = 1, 6 do piles[k] = it.z and it.z[k] or 0 end
		local cols = G.beside and 2 or (G.right - G.x) >= 450 and 3 or 2
		page.strip:place(G.x, y + (G.beside and 28 or G.roomy and 24 or 18), G.right - G.x, cols, G.beside and 24 or 22)
		page.strip:set(piles)
		page.strip:shown(it.z and true or false)
		for i = #lines, 1, -1 do lines[i] = nil end
		if it.z and G.beside then lines[1], lines[2] = { "Quests handed in", tostring(it.z.q or 0) }, { "Deaths", tostring(it.z.d or 0) } end
		if it.longer and #lines > 0 then lines[3] = { "Counted since the update", X.short(it.counted) } end
		page.facts:put(page, lines, G.x, G.right, y + 28 + 28 + 2 * 24 + 53, 24, G.foot)
	end

	-- under a narrow list the details follow it, with the zone's picture over them where the page is long enough
	local function below(shown)
		local w = G.right - G.x
		local top = G.rowsY + shown * G.rowH + (G.say and 46 or 6)
		local spare = G.h - G.under2 - top - 24
		G.picH = spare >= 110 and math.min(spare, math.floor(w * 0.5)) or 0
		if G.picH > 0 then
			G.top = top
			page.pic:ClearAllPoints()
			page.pic:SetPoint("TOPLEFT", page.host, "TOPLEFT", G.x, -G.top)
			page.pic:SetSize(w, G.picH)
			page.shade:SetHeight(math.floor(G.picH * 0.5))
		end
		local y = math.min(G.h - G.under2, top + 24)
		G.lineY, G.nameY = y - 16, y + 4
	end

	function zones.draw(p, c, bests, level, skin)
		items = X.zones()
		page.note:SetText(#items > 0 and "Click a zone to see how it went for you." or "How each zone went for you.")
		zones.items = items
		local n = #items
		live.mostBy = 10
		for _, it in ipairs(items) do live.mostBy = math.max(live.mostBy, it.by and percent(it.by) or 0) end
		-- the one you picked, the one you stand in, or the first
		local here, picked, stand = GetRealZoneText and GetRealZoneText(), nil, nil
		for i, it in ipairs(items) do
			if it.name == X.zone then picked = i end
			if it.name == here then stand = i end
		end
		picked = picked or stand or 1
		live.zone = items[picked] and items[picked].name
		G.rowH = clamp(math.floor((G.h - G.rowsY - G.footH) / math.max(1, n)), G.low and 26 or 30, (G.low or not G.beside) and 34 or 44)
		G.fit = math.max(3, math.floor((G.h - G.rowsY - G.footH) / G.rowH))
		page.list:SetSize(G.listW, G.fit * G.rowH)
		scroll.visible, scroll.span = G.fit, G.fit * G.rowH
		scroll:set(n)
		for _, h in ipairs({ page.hName, page.hLv, page.hTime, page.hHour, page.hSpeed }) do h:SetShown(n > 0) K.ink(h, skin.sub) end
		local compared, known
		live.counted = 0
		for _, it in ipairs(items) do compared, known, live.counted = compared or it.by, known or it.lo, live.counted + (it.z and 1 or 0) end
		page.hLv:SetShown(known and G.lv and true or false) page.hSpeed:SetShown(compared and true or false)
		local shown = paintRows()
		page.words:SetShown(n == 0 or G.say)
		page.words:SetText(n == 0 and "Play in a zone for half an hour, and it shows up here with how it went for you." or compared and "Your speed compares each zone with your usual XP an hour at its levels."
			or live.counted == 0 and "Your speed shows here after another half hour in two zones." or "Half an hour in one more zone and your speed shows here.")
		K.ink(page.words, skin.sub)
		page.words:SetWidth(G.listW)
		page.words:ClearAllPoints()
		page.words:SetPoint("TOPLEFT", page.host, "TOPLEFT", Book.INK_L, -(n == 0 and G.rowsY - LIST_TOP - 8 or G.rowsY + shown * G.rowH + 16))
		if not G.beside then below(shown) end
		page.speedTip:ClearAllPoints()
		page.speedTip:SetPoint("CENTER", page.hSpeed, "CENTER")
		page.speedTip:SetSize((page.hSpeed:GetStringWidth() or 60) + 8, 22)
		page.speedTip:SetShown(compared and true or false)
		paintPane()
	end

	function zones.layout(p, w, h, under)
		local all, low = w - Book.INK_L - Book.PANE_R, h < 560
		G.beside, G.low, G.h = all >= PANE, low, h
		local headY = under and 108 or low and 104 or 117
		G.rowsY = headY + LIST_TOP
		local paneW = clamp(math.floor(all * 0.367), 290, 420)
		G.listW = G.beside and all - paneW - 30 or all - 16
		-- a narrower list gives up its bars first, then the levels
		G.full, G.lv = G.listW >= 490, G.listW >= 430
		if G.lv then G.nameW, G.levels, G.time, G.hour = 150, 154, 222, G.listW - (G.full and 156 or 96)
		else G.nameW, G.levels, G.time, G.hour = G.listW - 238, 0, G.listW - 232, G.listW - 88 end
		G.say = not low or G.beside
		local under2 = G.beside and 0 or (h >= 560 and 164 or 128)
		G.footH, G.under2 = (G.say and 62 or 6) + under2 + 12, under2
		at(page.hName, page, Book.INK_L, headY)
		at(page.hLv, page, Book.INK_L + G.levels, headY)
		at(page.hTime, page, Book.INK_L + G.time, headY)
		at(page.hHour, page, Book.INK_L + G.hour, headY, true)
		at(page.hSpeed, page, Book.INK_L + G.listW, headY, true)
		page.list:ClearAllPoints()
		page.list:SetPoint("TOPLEFT", page.host, "TOPLEFT", Book.INK_L, -G.rowsY)
		scroll:place(4, 4, G.beside and 15 or 14)
		G.right = w - Book.PANE_R
		G.x = G.beside and G.right - paneW or Book.INK_L
		G.foot = h - 24
		G.top, G.nameY = headY - 6, headY      -- (under a narrow list: below(), as each is drawn)
		G.roomy = under2 > 140
		G.picH = G.beside and math.min(math.floor(paneW * 0.627), h - G.top - 270) or 0
		if G.picH < 80 then G.picH = 0 end
		if G.picH > 0 then
			page.pic:ClearAllPoints()
			page.pic:SetPoint("TOPLEFT", page.host, "TOPLEFT", G.x, -G.top)
			page.pic:SetSize(paneW, G.picH)
			page.shade:SetHeight(math.floor(G.picH * 0.5))
		end
	end

	function zones.build(p, host)
		page = setmetatable({}, { __index = p })
		page.host = host
		page.hName, page.hLv, page.hTime, page.hHour, page.hSpeed = text(host, "body"), text(host, "body"), text(host, "body"), text(host, "body", true), text(host, "body", true)
		page.hName:SetText("Zone") page.hLv:SetText("Levels") page.hTime:SetText("Time") page.hHour:SetText("XP an hour") page.hSpeed:SetText("Your speed")
		page.list = CreateFrame("Frame", nil, host)
		scroll = K.scroller(page.list, 8, function() Book.redraw() end)
		page.words = K.text(host, "body")
		page.speedTip = X.spot(host)
		page.speedTip:explain("Your speed", "Higher levels give more XP an hour to everyone. So each zone is set against what your own pace usually gives at its levels, not against the other zones' XP.")
		local d = CreateFrame("Frame", nil, host)
		d:SetAllPoints()
		page.detail = d
		page.line = K.flat(d, "ARTWORK")
		K.thin(page.line, "h", 1)
		local pic = CreateFrame("Frame", nil, d)
		page.pic = pic
		page.view = pic:CreateTexture(nil, "BORDER")
		page.view:SetAllPoints()
		page.shade = K.flat(pic, "BORDER", 2)
		page.shade:SetPoint("BOTTOMLEFT") page.shade:SetPoint("BOTTOMRIGHT")
		local over = CreateFrame("Frame", nil, pic)            -- over it: its soft corners, its fine line
		over:SetAllPoints()
		over:SetFrameLevel((pic:GetFrameLevel() or 1) + 1)
		page.over = over
		page.rim = K.slice(over, 64, 16, 8, "OVERLAY", 1, true):place(0)
		local top = CreateFrame("Frame", nil, d)
		top:SetAllPoints()
		top:SetFrameLevel((pic:GetFrameLevel() or 1) + 3)
		page.pName = text(top, "pane")
		page.pHead, page.since = K.text(d, "title"), text(d, "small")
		page.pHead:SetJustifyV("TOP")
		page.strip = X.strip(d)
		page.facts = facts(d, 3)
		rawset(p, "lands", page)
		zones.rows, zones.scroll, zones.G = rows, scroll, G
	end
end

X.parts.levels, X.parts.zones = levels, zones
