-- The haul: what it is all worth. The trip you are on beside what is in your bags and the best use for each of it, the
-- trips behind you and how they paid, and what your crafts make out of fish. Every page of the chapter stands on one
-- grid: four lines of a ledger are as high as three rows with a picture, so the two pages always meet.
-- Nothing is worked out twice: the bags are counted again only after the game said they changed, the old trips are
-- read again only when a new one was written down, and all of it only while the book is open.
local NR = _G.EmbertraceFishingHost
if not NR or not NR.kit then return end
local K, F = NR.kit, NR.fishing
local J = F.j
local B, W = J.book, J.know
local floor, max, min = math.floor, math.max, math.min

local TOP, FOOT, LAST = 72, 468, 512   -- where the rows of a page begin, where they end, the last bit of paper for them
local LINE, ROW = 33, 44
local TRIP_ROWS, BAG_ROWS, LEDGER = 8, 9, 12
local COOK = 185
local LOCKED = { [6354] = true, [6355] = true, [13875] = true, [13918] = true }      -- chests that want a key or a rogue
local FROM = {                         -- where a price comes from, said in the hover
	auction = "At your auction house, after its cut", usual = "The usual price at Forever's auction houses, after their cut", vendor = "What a vendor pays",
}
local WANTED = { quest = "for its quest", contest = "for the contest" }      -- catches somebody asks for
local NEW = { caught = false }
local HAD = { caught = true }          -- (one table for every plate that shows a thing in full)
local MARK = { [185] = "pot", [129] = "pot", [171] = "flask", [356] = "rod" }

local function clear(t) for i = #t, 1, -1 do t[i] = nil end return t end
local function dearest(a, b)
	if a.all ~= b.all then return a.all > b.all end
	if a.n ~= b.n then return a.n > b.n end
	return a.item < b.item
end
local function hourly(t) return (t.secs or 0) > 0 and t.copper * 3600 / t.secs or 0 end
-- the other chapters' pages: a thing's own, a zone's own
local function hasPage(chapter, name)
	local c = B.chapters[chapter]
	for _, s in ipairs(c and c.spreads() or {}) do if s.name == name then return true end end
	return false
end
local OPENS = "Click to open its page"
local function toFish(self) if hasPage("fish", "f" .. self.item) then B.go("fish", "f" .. self.item) end end
local function zoneName(map) local z = W.zone(map) return z and z.name or map and NR.farm and NR.farm.zoneName and NR.farm.zoneName(map) or "Somewhere" end

-- ---------------------------------------------------------------- pieces
local function heading(p, words, line)
	p.title = J.text(p, "title", "ink", "CENTER")
	p.title:SetPoint("TOP", 0, 2)
	p.title:SetText(words or "")
	p.line = J.text(p, "note", "soft", "CENTER")
	p.line:SetPoint("TOP", 0, -34)
	p.line:SetText(line or "")
end
-- what a page looks like while there is nothing for it: one of our prints and a line that says what fills it
local function waiting(p, scene)
	local pic = J.paint(J.art(p, "scene-" .. scene), "ink", 0.8)
	pic:SetSize(p.w, p.w / 2)
	pic:SetPoint("TOP", 0, -96)
	local t = J.text(p, "body", "soft", "CENTER")
	t:SetPoint("TOP", 0, -318)
	t:SetWidth(p.w - 70)
	t:SetSpacing(3)
	p.wait = { pic = pic, t = t }
end
local function wait(p, words)
	p.wait.pic:SetShown(words and true or false)
	p.wait.t:SetText(words or "")
end

-- a page that ends early ends with a print, as in the old books
local function tail(p, scene, y)
	local h = min(floor(p.w / 2), FOOT - y - 8)
	if not p.tail then
		p.tail = J.paint(J.art(p, "scene-" .. scene), "ink", 0.7)
		p.tail:SetPoint("BOTTOM", p, "TOP", 0, -FOOT - 24)
	end
	p.tail:SetShown(h >= 130)
	if h >= 130 then p.tail:SetSize(h * 2, h) end
end

local function madeOf(self) return self.item and "item:" .. self.item end
local madeLines
-- A thing to a line: its picture, its name with one or two figures on the same line, and under it what there is to say.
-- `two`: a second line, and room for a small mark before it. `made`: something a craft makes, not a catch. `big`: the picture's size.
local function thing(p, two, made, big)
	local r = CreateFrame("Button", nil, p)
	local size = big or two and 34 or 28
	r:SetHeight(big and big + 10 or two and ROW or LINE)
	r.item, r.about, r.does, r.press, r.e = false, false, false, false, false
	r.hot = J.wash(r, "soft", 0.1)
	r.hot:Hide()
	r.glow = J.wash(r, "gold", 0.34)
	r.glow:SetAlpha(0)
	r.plate = J.plate(r, size)
	r.plate:EnableMouse(false)
	r.plate:SetPoint("LEFT", 0, 0)
	local x = size + 10
	r.right = J.text(r, "fig", "gold", "RIGHT")
	r.mid = J.text(r, "fig", "ink", "RIGHT")
	r.name = J.text(r, "body")
	r.name:SetWordWrap(false)
	r.sub, r.under, r.mark = false, false, false
	if two then
		r.name:SetPoint("BOTTOMLEFT", r, "LEFT", x, -1)
		r.right:SetPoint("BOTTOMRIGHT", r, "RIGHT", -2, 0)
		r.mid:SetPoint("BOTTOMRIGHT", r, "RIGHT", -84, 0)
		r.under = J.text(r, "small", "faint", "RIGHT")
		r.under:SetPoint("TOPRIGHT", r, "RIGHT", -2, -1)
		r.mark = J.icon(r, "coin", 15, "soft")
		r.mark:SetPoint("TOPLEFT", r, "LEFT", x, -2)
		r.sub = J.text(r, "small", "soft")
		r.sub:SetWordWrap(false)
		r.sub:SetPoint("TOPLEFT", r, "LEFT", x + 20, -1)
		r.sub:SetPoint("RIGHT", r.under, "LEFT", -6, 0)
	else
		r.name:SetPoint("LEFT", x, 0)
		r.right:SetPoint("RIGHT", -2, 0)
		r.mid:SetPoint("RIGHT", -84, 0)
	end
	r.name:SetPoint("RIGHT", r.mid, "LEFT", -8, 0)
	-- the thing itself; `o` as for a plate
	function r:put(id, o, words)
		self.item = id
		self.plate:set(id, o)
		local f = W.fish(id)
		if not W.name(id) then J.want(id) end
		self.name:SetText(words or W.name(id) or "")
		J.ink(self.name, made and "ink" or J.quality(f and f.q))
	end
	-- the second line, its mark first; without one it moves up to the edge
	function r:say(words, mark, ink)
		self.sub:SetText(words or "")
		J.ink(self.sub, ink or "soft")
		self.mark:SetShown(mark and true or false)
		if mark then J.setIcon(self.mark, mark) J.paint(self.mark, ink or "soft") end
		self.sub:SetPoint("TOPLEFT", self, "LEFT", mark and x + 20 or x, -1)
	end
	r:SetScript("OnEnter", function(self)
		self.hot:Show()
		if made then if self.item then NR.tips.item(self, madeOf, madeLines, "ANCHOR_RIGHT") end else J.itemTip(self) end
	end)
	r:SetScript("OnLeave", function(self) self.hot:Hide() J.itemEnds(self) end)
	r:SetScript("OnClick", NR.timed(function(self) if not J.itemClick(self) and self.press then self.press(self) end end))
	return r
end
local function rows(p, n, from, step, ...)
	local t = {}
	for k = 1, n do
		local r = thing(p, ...)
		r:SetPoint("TOPLEFT", 0, -from - (k - 1) * step)
		r:SetPoint("RIGHT")
		t[k] = r
	end
	return t
end
-- the last line of a page: words on the left, what it comes to on the right edge
local function foot(p)
	p.hair = J.line(p, "soft", 0.3)
	p.hair:SetPoint("TOPLEFT", 0, -FOOT - 5)
	p.hair:SetPoint("RIGHT")
	p.sum = J.text(p, "body", "gold", "RIGHT")
	p.sum:SetPoint("BOTTOMRIGHT", p, "TOPRIGHT", -2, -FOOT - 32)
end

-- ---------------------------------------------------------------- a small move, and its end
-- p.step(p, f) with f from 0 to 1, for as long as it takes and not a frame longer
local function rest(p)
	local step = p.step
	if not step then return end
	p.step = false
	p:SetScript("OnUpdate", nil)
	step(p, 1)
end
local tick = NR.timed(function(p, dt)
	if not p.step then p:SetScript("OnUpdate", nil) return end
	p.at = p.at + min(dt or 0.016, 0.05)
	if p.at >= p.secs then return rest(p) end
	local f = 1 - p.at / p.secs
	p.step(p, 1 - f * f * f)
end)
local function move(p, secs, step)
	rest(p)
	if not J.moving() then return step(p, 1) end
	p.at, p.secs, p.step = 0, secs, step
	step(p, 0)
	p:SetScript("OnUpdate", tick)
end

-- ---------------------------------------------------------------- your crafts
local crafts, craftsDue = {}, true     -- { [skill line] = your skill in it }
local function mine()
	if not craftsDue then return crafts end
	craftsDue = false
	for k in pairs(crafts) do crafts[k] = nil end
	local P = NR.prof
	if P and P.hasReal and P.hasReal() then for line, p in pairs(P.mine()) do crafts[line] = p.rank or 0 end end
	return crafts
end
local function knows(r)
	if r.how == "s" then return true end
	local P = NR.prof
	if not (P and P.known) then return false end
	local ok, yes = pcall(P.known, r.skill, r.spell)
	return ok and yes and true or false
end
local function able(r) local s = mine()[r.skill] return s ~= nil and s >= r.opens and knows(r) end
-- does making it still teach you something? The words are the ones the professions page has
local function points(r, skill)
	if skill < r.yellow then return "always", "q5", r.yellow end
	if skill < r.green then return "often", "gold", r.green end
	if skill < r.grey then return "rarely", "green", r.grey end
	return "never", "faint"
end
local function price(id)               -- what a thing costs you that you did not fish up
	local P = NR.prof
	return P and P.price and P.price(id) or W.worth(id) or 0
end

-- ---------------------------------------------------------------- what is in your bags, and what is best done with it
local bag, bagPool, bagDue, bagRev = { sum = 0 }, {}, true, false
local function onQuest(q)
	local on = C_QuestLog and C_QuestLog.IsOnQuest
	if on then return on(q) and true or false end
	return GetQuestLogIndexByID ~= nil and (GetQuestLogIndexByID(q) or 0) > 0
end
local function errand(id)              -- the quest that wants it, or why the road does
	for _, q in ipairs(W.quests and W.quests() or {}) do
		for _, b in ipairs(q.bring) do if b.id == id and onQuest(q.id) then return "for " .. q.name end end
	end
	return NR.keep and NR.keep.why and NR.keep.why(id) or nil
end
local function toCraft()
	B.go("haul", "make")
end
local function advise(e, id, n)
	local f = W.fish(id)
	local raw, from = W.worth(id)
	raw = raw or 0
	e.item, e.n, e.each, e.pieces, e.all = id, n, raw, n, raw * n
	e.press, e.does, e.ink = toFish, OPENS, "soft"
	e.about = from and FROM[from] or false
	local why = errand(id)
	if not why and f.kind == "contest" then why, e.about = WANTED.contest, f.tip or false      -- (its tip is too long for a line)
	elseif not why and WANTED[f.kind] then why = f.tip and f.tip:gsub("%.$", ""):gsub("^For ", "for ") or WANTED[f.kind] end
	if why or f.kind == "coin" then
		e.each, e.all = 0, 0
		e.mark, e.ink = why and "flag" or "journal", why and "ember" or "soft"
		e.say = not why and "Keep it for the wish on it" or why:find("^for ") and "Keep it " .. why or why:find("^starts ") and "Keep it, it " .. why or "Keep it. " .. why
		if f.wish then e.about = f.wish end
		return
	end
	if W.inside(id) then
		e.mark, e.say = "chest", LOCKED[id] and "Locked. A rogue can open it" or "Open it and see"
		e.about = "What lies in one on average."
		return
	end
	-- made into something first, if a craft of yours pays better than the thing itself
	local best, gain
	for _, r in ipairs((W.recipes(id))) do
		if r.makes and n >= r.takes and able(r) then
			local got = (W.worth(r.makes) or 0) * r.n
			for _, w in ipairs(r.with) do got = got - price(w.id) * w.n end
			got = got / r.takes
			if got > raw * 1.1 and got > (gain or 0) then best, gain = r, got end
		end
	end
	if best then
		local to = best.makesName or best.name
		e.mark, e.ink = MARK[best.skill] or "glove", "teal"
		e.say = best.skill == COOK and "Cook it first: " .. to or ("Make %s first"):format(to)
		e.each, e.pieces = W.worth(best.makes) or 0, floor(n / best.takes) * best.n
		e.all = e.each * e.pieces
		local with = ""
		for _, w in ipairs(best.with) do with = with .. (with == "" and "" or " and ") .. (W.name(w.id) or "") end
		e.about = ("As it is, one brings %s.%s"):format(raw > 0 and J.money(raw) or "nothing", with ~= "" and " You also need " .. with .. "." or "")
		e.does, e.press = "Click: what you can make", toCraft
	elseif raw == 0 then e.mark, e.say = "journal", "Nobody pays for it. Keep it if you like it"
	else e.mark, e.say = "coin", from == "vendor" and "Sell it to any vendor" or "Sell it at the auction house" end
end
-- what people lose in the water is only a fisher's business when you fished it up yourself
local function counts(id, kind) return kind ~= "odd" or F.count(id) > 0 end
local function bags()
	local rev = NR.farm and NR.farm.rev or 0
	if not bagDue and bagRev == rev then return bag end
	bagDue, bagRev = false, rev
	clear(bag)
	bag.sum = 0
	local k = 1
	while W.kinds[k] do
		local key = W.kinds[k].key
		for _, id in ipairs(W.album(key)) do
			local n = counts(id, key) and NR.itemCount(id) or 0
			if n > 0 then
				local i = #bag + 1
				local e = bagPool[i] or {}
				bagPool[i], bag[i] = e, e
				advise(e, id, n)
				bag.sum = bag.sum + e.all
			end
		end
		k = k + 1
	end
	table.sort(bag, dearest)
	return bag
end

local function bagBuild(p)
	heading(p, "In your bags", "The best you can do with each")
	waiting(p, 4)
	p.row = rows(p, BAG_ROWS, TOP, ROW, true)
	foot(p)
	p.more = J.link(p, "", function() B.next() end, { icon = "next", size = 13 })
	p.more:SetPoint("BOTTOMLEFT", p, "TOPLEFT", 0, -FOOT - 33)
	p.all = J.text(p, "body", "soft")
	p.all:SetPoint("BOTTOMLEFT", p, "TOPLEFT", 0, -FOOT - 32)
end
local function bagPaint(p, page)
	local list = bags()
	local from = (page - 1) * BAG_ROWS
	for k, r in ipairs(p.row) do
		local e = list[from + k]
		r:SetShown(e ~= nil)
		if e then
			r.e, r.about, r.does, r.press = e, e.about, e.does, e.press
			r:put(e.item, HAD)
			r:say(e.say, e.mark, e.ink)
			r.right:SetText(e.all > 0 and J.money(e.all) or "")
			r.under:SetText(e.pieces > 1 and e.each > 0 and ("%s at %s"):format(NR.big(e.pieces), J.money(e.each)) or NR.big(e.pieces))
		end
	end
	local left = #list - from - BAG_ROWS
	p.line:SetShown(#list > 0)
	wait(p, #list == 0 and "No fish in your bags just now. What you catch turns up here, with the best use for it." or nil)
	p.hair:SetShown(#list > 0)
	p.more:SetShown(left > 0)
	if left > 0 then p.more:set(("%d more on the next page"):format(left)) end
	p.all:SetText(#list > 0 and left <= 0 and "All of it together" or "")
	p.sum:SetText((page == 1 or left <= 0) and bag.sum > 0 and J.money(bag.sum) or "")
end

-- ---------------------------------------------------------------- the trip
local cur, tripPool, tally = {}, {}, {}
local curFor, curN, curRev = false, 0, 0      -- which trip that is, and what was in it when it was last worked out
local function counted(list, id, n)
	local i = #list + 1
	local e = tripPool[i] or {}
	tripPool[i], list[i] = e, e
	local each, from = W.worth(id)
	e.item, e.n, e.each, e.from = id, n, each or 0, from
	e.all = e.each * n
	return e.all
end
-- The one going on, or the last one: { live, t0, secs, casts, n, copper, map, skill0, skill1, [1..] = what was caught }, nil
-- when there never was one.
local function trip()
	local t, s = F.trip(), F.store()
	if t then
		local rev = NR.farm and NR.farm.rev or 0
		cur.live, cur.t0, cur.secs, cur.casts, cur.n, cur.map = true, t.t0, max(0, t.last - t.t0), t.casts or 0, t.n or 0, t.map
		cur.skill0, cur.skill1 = t.skill0, F.skill() or t.skill0
		if curFor == t and curN == cur.n and curRev == rev then return cur end
		curFor, curN, curRev = t, cur.n, rev
		clear(cur)
		cur.copper = 0
		for id, n in pairs(t.items) do cur.copper = cur.copper + counted(cur, id, n) end
		table.sort(cur, dearest)
		return cur
	end
	local last = s.trips[#s.trips]
	if not last then return nil end
	if curFor == last then return cur end
	curFor = last
	clear(cur)
	local o = F.trips()[1]
	cur.live, cur.t0, cur.secs, cur.casts, cur.n, cur.map = false, o.t0, o.secs, o.casts, o.n, o.map
	cur.skill0, cur.skill1, cur.copper = o.skill0, o.skill1, o.copper
	-- what was in it: the journal remembers your last catches one by one
	for k in pairs(tally) do tally[k] = nil end
	for _, c in ipairs(F.recent()) do if c.t >= o.t0 and c.t <= o.t0 + o.secs then tally[c.id] = (tally[c.id] or 0) + c.n end end
	if not next(tally) and o.best then tally[o.best] = o.bestN end
	local sum = 0
	for id, n in pairs(tally) do sum = sum + counted(cur, id, n) end
	cur.copper = max(cur.copper, sum)      -- (written down before a price was known, it says too little)
	table.sort(cur, dearest)
	return cur
end

-- what an hour brings: "98s an hour" reads like seconds, so silver alone is written out
local function pace(copper)
	local silver = math.floor(copper / 100 + 0.5)
	if silver >= 1 and silver < 100 then return silver .. " silver" end
	return J.money(copper)
end
local FIGURES = {
	{ "Time", function(t) return J.span(t.secs) end },
	{ "Casts", function(t) return NR.big(t.casts) end },
	{ "Caught", function(t) return NR.big(t.n) end },
	{ "An hour", function(t) return t.secs >= 180 and pace(hourly(t)) or "soon" end },
	{ "Skill", function(t) local d = (t.skill1 or 0) - (t.skill0 or 0) return d > 0 and "+" .. d or "0" end },
}
local came = {}                        -- caught while the page was open: { [item] = true }, until it has been shown
local function countUp(p, f) p.worth:SetText(J.money(p.was + (p.now - p.was) * f)) end
local function tripBuild(p)
	heading(p)
	waiting(p, 2)
	p.worth = J.text(p, "figBig", "gold", "CENTER")
	p.worth:SetPoint("TOP", 0, -70)
	p.about = J.text(p, "label", "faint", "CENTER")
	p.about:SetPoint("TOP", 0, -109)
	p.fig = {}
	for i, f in ipairs(FIGURES) do
		local c = CreateFrame("Frame", nil, p)
		c:SetSize(floor(p.w / #FIGURES), 40)
		c:SetPoint("TOPLEFT", (i - 1) * floor(p.w / #FIGURES) + 2, -145)
		c.n = J.text(c, "body", "ink", "CENTER")
		c.n:SetPoint("TOP")
		c.t = J.text(c, "label", "faint", "CENTER")
		c.t:SetPoint("TOP", 0, -20)
		c.t:SetText(f[1])
		p.fig[i] = c
	end
	p.row = rows(p, TRIP_ROWS, FOOT - TRIP_ROWS * LINE, LINE)
	p.quiet = J.text(p, "note", "soft", "CENTER")
	p.quiet:SetPoint("TOP", 0, -228)
	foot(p)
	p.rest = J.text(p, "body", "soft")
	p.rest:SetPoint("BOTTOMLEFT", p, "TOPLEFT", 0, -FOOT - 32)
	p.was, p.now, p.t0, p.step = 0, 0, false, false
	p:SetScript("OnHide", rest)
end
local function tripPaint(p)
	local t = trip()
	p.title:SetText((not t or t.live) and "This trip" or "Your last trip")
	p.line:SetText(t and (t.live and zoneName(t.map) or J.when(t.t0) .. ", " .. zoneName(t.map)) or "")
	wait(p, not t and "Nothing yet. Cast a line anywhere and this page fills itself." or nil)
	p.about:SetText(t and "Worth about" or "")
	for i, c in ipairs(p.fig) do
		c:SetShown(t ~= nil)
		if t then c.n:SetText(FIGURES[i][2](t)) end
	end
	local shown, copper, fresh = 0, 0, false
	for k, r in ipairs(p.row) do
		local e = t and t[k]
		r:SetShown(e ~= nil)
		if e then
			r:put(e.item, HAD)
			r.about = e.from and FROM[e.from] or false
			local own = W.fish(e.item)
			r.does, r.press = own and OPENS or false, own and toFish or false
			r.mid:SetText(NR.big(e.n))
			r.right:SetText(e.all > 0 and J.money(e.all) or "")
			shown, copper = shown + e.n, copper + e.all
			if came[e.item] then
				fresh = true
				if J.moving() then K.fade(r.glow, 1, 0, 1.4) end
			end
		end
	end
	tail(p, 2, t and t.n > 0 and FOOT - (TRIP_ROWS - min(TRIP_ROWS, #t)) * LINE or FOOT)
	for k in pairs(came) do came[k] = nil end
	p.quiet:SetText(t and t.n == 0 and "The line is out. Nothing has bitten yet." or "")
	local more = t and t.n - shown or 0
	p.rest:SetText(more > 0 and ("and %s"):format(J.count(more, "more thing")) or "")
	p.hair:SetShown(more > 0)
	p.sum:SetText(more > 0 and t.copper - copper > 0 and J.money(t.copper - copper) or "")
	-- the figure counts up to a new catch, and is simply there any other time
	local now = t and t.copper or 0
	if fresh and p.t0 == t.t0 and now > p.now then
		p.was, p.now = p.now, now
		move(p, 0.7, countUp)
	elseif now ~= p.now or not p.step then
		p.step, p.now = false, now
		p:SetScript("OnUpdate", nil)
		p.worth:SetText(t and J.money(now) or "")
	end
	p.t0 = t and t.t0 or false
end

-- ---------------------------------------------------------------- the trips behind you
local past, pastFor = {}, false
local function ledger()                -- newest first; the one going on is the first of them
	local s = F.store()
	local now = trip()
	local last = s.trips[#s.trips] or ""
	if pastFor ~= last then
		past, pastFor = F.trips(), last
		for _, t in ipairs(past) do if t.best then t.copper = max(t.copper, (W.worth(t.best) or 0) * (t.bestN or 0)) end end
		if past[1] and now and not now.live then past[1].copper = max(past[1].copper, now.copper) end      -- (both pages say the same)
	end
	return now and now.live and now or nil, past
end
local function nth(i)
	local live, list = ledger()
	if live then if i == 1 then return live end i = i - 1 end
	return list[i]
end
local function trips() local live, list = ledger() return #list + (live and 1 or 0) end

-- the line of the ledger and the line in the water are one trip: a hover on either lights both
local made = { ledger = false, chart = false }
local lit = false
local function tripLines(b, self)
	local t = nth(self.i)
	if not t then return end
	b.title((t.live and "Now" or J.when(t.t0)) .. ", " .. zoneName(t.map))
	b.pair("Worth about", J.money(t.copper), "text")
	b.pair("An hour", hourly(t) > 0 and pace(hourly(t)) or "soon", "quiet")
	b.pair("Caught", ("%s in %s"):format(NR.big(t.n), J.count(t.casts, "cast")), "quiet")
	if (t.skill1 or 0) > (t.skill0 or 0) then b.pair("Skill", ("%d to %d"):format(t.skill0, t.skill1), "quiet") end
	local best, n = t.best, t.bestN
	if t.live and t[1] then best, n = t[1].item, t[1].n end
	if best and W.name(best) then b.line(("Paid best: %s %s"):format(NR.big(n), W.name(best)), "quiet") end
	if t.map and hasPage("waters", "z" .. t.map) then b.line("Click to open the page of this zone", "hint") end
end
local toZone = NR.timed(function(self)
	local t = nth(self.i)
	if t and t.map and hasPage("waters", "z" .. t.map) then B.go("waters", "z" .. t.map) end
end)
local light
local function overTrip(self) light(self.i) NR.tips.box(self, tripLines, "ANCHOR_RIGHT") end
local function offTrip(self) light(false) J.tipEnds(self) end

local COLUMNS = { { "date", 0 }, { "zone", 62 }, { "time", 266, true, "Time" }, { "n", 334, true, "Caught" }, { "worth", 402, true, "Worth" } }
local function ledgerBuild(p)
	heading(p)
	waiting(p, 1)
	p.head = {}
	for i, c in ipairs(COLUMNS) do
		if c[4] then
			local t = J.text(p, "label", "faint", "RIGHT")
			t:SetPoint("BOTTOMRIGHT", p, "TOPLEFT", c[2], -TOP + 2)
			t:SetText(c[4])
			p.head[#p.head + 1] = t
		end
	end
	p.row = {}
	for k = 1, LEDGER do
		local r = CreateFrame("Button", nil, p)
		r:SetHeight(LINE)
		r:SetPoint("TOPLEFT", 0, -TOP - (k - 1) * LINE)
		r:SetPoint("RIGHT")
		r.i = k
		r.hot = J.wash(r, "soft", 0.1)
		r.hot:Hide()
		r.hair = J.line(r, "soft", 0.2)
		r.hair:SetPoint("BOTTOMLEFT")
		r.hair:SetPoint("BOTTOMRIGHT")
		for _, c in ipairs(COLUMNS) do
			local t = J.text(r, c[1] == "zone" and "body" or "fig", c[1] == "worth" and "gold" or c[1] == "zone" and "ink" or "soft", c[3] and "RIGHT")
			t:SetPoint(c[3] and "RIGHT" or "LEFT", r, "LEFT", c[2], 0)
			r[c[1]] = t
		end
		r:SetScript("OnEnter", overTrip)
		r:SetScript("OnLeave", offTrip)
		r:SetScript("OnClick", toZone)
		p.row[k] = r
	end
end
local function ledgerPaint(p, page)
	local n = trips()
	local from = (page - 1) * LEDGER
	if page == 1 then made.ledger = p end
	p.title:SetText(page == 1 and "Your trips" or n - from > 0 and "Before that" or "")
	wait(p, n == 0 and "Every trip leaves a line here: where you were, how long, and what it brought." or n - from <= 0 and "Room for the trips to come." or nil)
	for _, t in ipairs(p.head) do t:SetShown(n - from > 0) end
	for k, r in ipairs(p.row) do
		local t = nth(from + k)
		r:SetShown(t ~= nil)
		r.i = from + k
		if t then
			r.date:SetText(t.live and "Now" or J.when(t.t0))
			J.ink(r.date, t.live and "ember" or "soft")
			r.zone:SetText(zoneName(t.map))
			r.time:SetText(J.span(t.secs))
			r.n:SetText(NR.big(t.n))
			r.worth:SetText(J.money(t.copper))
		end
	end
end

-- Each trip a line let down into the water: the more it brought, the deeper it hangs. The oldest on the left.
local WATER, SHORT, LONG, FISH_SIZE = 92, 18, 128, 23
local function hang(c, y)               -- a fish by its mouth; a hook, still out, by its eye
	c.hang:ClearAllPoints()
	if c.live then c.hang:SetPoint("TOPLEFT", c, "TOP", -12, -y + 2)
	else c.hang:SetPoint("LEFT", c, "TOP", -5, -y) end
end
local function drop(p, f)
	for k = 1, p.n do
		local c = p.cast[k]
		-- one after the other, from the left, the way you threw them
		local own = max(0, min(1, f * 1.6 - 0.6 * k / p.n))
		local y = max(2, floor(c.deep * own + 0.5))
		c.cord:SetHeight(y)
		hang(c, y)
	end
end
local records = {}
local function best(k, value, t) if t and value > (records[k] or 0) then records[k], records[k .. "At"] = value, t end end
local RECORDS = {
	{ "Best trip", "trip", J.money }, { "Best hour", "hour", J.money }, { "Most caught in a trip", "most", NR.big },
	{ "Worth of all you caught", "worth", J.money, function(s) return s.began and "since " .. J.when(s.began) or "" end },
	{ "Things caught in all", "all", NR.big, function(s) return "in " .. J.count(s.casts, "cast") end },
}
local sums, sumsAt = 0, false
local function reckon(n)
	for k in pairs(records) do records[k] = nil end
	for i = 1, n do
		local t = nth(i)
		best("trip", t.copper, t)
		if t.secs >= 600 then best("hour", hourly(t), t) end      -- (a lucky first cast is no hour)
		best("most", t.n, t)
	end
	local s = F.store()
	if sumsAt ~= s.n then
		sums, sumsAt = 0, s.n
		F.each(function(id, k) sums = sums + k * (W.worth(id) or 0) end)
	end
	records.worth, records.all = sums, s.n or 0
end

local function chartBuild(p)
	heading(p, "What they brought", "The longer the line, the better the trip")
	waiting(p, 3)
	p.water = J.paint(J.art(p, "stroke"), "teal", 0.75)
	p.water:SetSize(p.w, 6)
	p.water:SetPoint("TOP", 0, -WATER + 3)
	p.cast = {}
	for k = 1, LEDGER do
		local c = CreateFrame("Button", nil, p)
		c.i, c.deep, c.live = k, 0, false
		c.cord = J.line(c, "ink", 0.7, "w")
		c.cord:SetPoint("TOP")
		c.hang = J.icon(c, "catch", FISH_SIZE, "ink")
		c:SetScript("OnEnter", overTrip)
		c:SetScript("OnLeave", offTrip)
		c:SetScript("OnClick", toZone)
		p.cast[k] = c
	end
	p.tag = J.text(p, "small", "ember", "CENTER")
	p.old, p.new = J.text(p, "label", "faint", "CENTER"), J.text(p, "label", "faint", "CENTER")      -- which end is which
	p.old:SetText("Oldest")
	p.new:SetText("Newest")
	p.n, p.step, p.fresh = 0, false, true
	p.h2 = J.text(p, "head")
	p.h2:SetPoint("BOTTOMLEFT", p, "TOPLEFT", 0, -TOP - 7 * LINE + 8)
	p.h2:SetText("Your best")
	p.rec = {}
	for k, d in ipairs(RECORDS) do
		local r = CreateFrame("Frame", nil, p)
		r:SetHeight(LINE)
		r:SetPoint("TOPLEFT", 0, -TOP - (k + 6) * LINE)
		r:SetPoint("RIGHT")
		r.hair = J.line(r, "soft", 0.2)
		r.hair:SetPoint("BOTTOMLEFT")
		r.hair:SetPoint("BOTTOMRIGHT")
		r.t = J.text(r, "body")
		r.t:SetPoint("LEFT")
		r.t:SetText(d[1])
		r.n = J.text(r, "fig", d[3] == J.money and "gold" or "ink", "RIGHT")
		r.n:SetPoint("RIGHT", -2, 0)
		r.when = J.text(r, "small", "faint", "RIGHT")
		r.when:SetPoint("RIGHT", -70, 0)
		p.rec[k] = r
	end
	p:SetScript("OnHide", function(self) rest(self) self.fresh = true end)
end
-- the one the pointer is on, or else the best: in ember, with what it brought written under it
function light(i)
	lit = i
	local p, q = made.ledger, made.chart
	if p then for _, r in ipairs(p.row) do r.hot:SetShown(r.i == i) end end
	if not (q and q.n > 0) then return end
	local on
	for k = 1, q.n do
		local c = q.cast[k]
		local yes = c.i == i or not i and nth(c.i) == records.tripAt
		if yes then on = c end
		J.paint(c.hang, yes and "ember" or "ink", 1)
		J.paint(c.cord, yes and "ember" or "ink", yes and 0.9 or 0.6)
	end
	local t = on and nth(on.i)
	q.tag:SetText(t and J.money(t.copper) or "")
	if t then
		local half = (q.tag:GetStringWidth() or 30) / 2
		q.tag:ClearAllPoints()
		q.tag:SetPoint("TOP", q, "TOPLEFT", floor(max(half, min(q.w - half, on.x + 6)) + 0.5), -WATER - on.deep - 12)
	end
end
local function chartPaint(p)
	local all = trips()
	local n = min(LEDGER, all)
	made.chart = p
	reckon(all)
	p.n = n
	p.line:SetShown(n > 0)
	p.water:SetShown(n > 0)
	p.h2:SetShown(n > 0)
	wait(p, n == 0 and "Your best trip, your best hour and all the rest will stand on this page." or nil)
	local step = n > 0 and min(56, floor(p.w / n)) or 0
	local x0 = floor((p.w - step * (n - 1)) / 2 + 0.5) - 6
	local top = max(1, records.trip or 1)
	for k, c in ipairs(p.cast) do
		c:SetShown(k <= n)
		if k <= n then
			c.i = n - k + 1
			local t = nth(c.i)
			c.x = x0 + (k - 1) * step
			c.deep = floor(SHORT + (LONG - SHORT) * t.copper / top + 0.5)
			c:ClearAllPoints()
			c:SetPoint("TOP", p, "TOPLEFT", c.x, -WATER)
			c:SetSize(step, c.deep + 14)
			-- still out: the hook is all there is to see
			J.setIcon(c.hang, t.live and "line" or "catch")
			c.live = t.live or false
			hang(c, c.deep)
			c.cord:SetHeight(c.deep)
		end
	end
	p.old:SetShown(n > 3) p.new:SetShown(n > 3)
	p.new:SetText(n > 0 and nth(1).live and "Now" or "Newest")
	if n > 3 then
		p.old:SetPoint("BOTTOM", p, "TOPLEFT", max(24, p.cast[1].x), -WATER + 6)
		p.new:SetPoint("BOTTOM", p, "TOPLEFT", min(p.w - 26, p.cast[n].x), -WATER + 6)
	end
	light(lit and lit <= n and lit or false)
	for k, r in ipairs(p.rec) do
		local d = RECORDS[k]
		local v, t = records[d[2]], records[d[2] .. "At"]
		r:SetShown(n > 0)
		r.n:SetText(v and v > 0 and d[3](v) or "")
		r.when:SetText(d[4] and d[4](F.store()) or t and (t.live and "now" or J.when(t.t0)) .. ", " .. zoneName(t.map) or "after ten minutes")
	end
	if p.fresh and n > 0 then move(p, 0.9, drop) end
	p.fresh = false
end

-- ---------------------------------------------------------------- what your crafts make of it
local known                            -- every recipe that takes a catch, once: { r =, need = { { id, n } ... }, have = }
local function recipes()
	if known then return known end
	known = {}
	local had = {}
	local k = 1
	while W.kinds[k] do
		for _, id in ipairs(W.album(W.kinds[k].key)) do
			for _, r in ipairs((W.recipes(id))) do
				if r.makes and not had[r.spell] then
					local e = { r = r, need = { { id, r.takes } }, fish = W.fish(id).kind == "fish" }
					for _, w in ipairs(r.with) do e.need[#e.need + 1] = { w.id, w.n } end
					had[r.spell] = e
					known[#known + 1] = e
				end
			end
		end
		k = k + 1
	end
	return known
end
local function byWorth(a, b) if a.pay ~= b.pay then return a.pay > b.pay end return a.r.spell < b.r.spell end
local function deepFirst(a, b) if a.r.opens ~= b.r.opens then return a.r.opens > b.r.opens end return byWorth(a, b) end
local function soonFirst(a, b) if a.r.opens ~= b.r.opens then return a.r.opens < b.r.opens end return byWorth(a, b) end

local READY, FISH, LEARN, LATER = "With what is in your bags", "When you have the rest", "You can learn these now", "Later on"
local ready, short, learn, later = {}, {}, {}, {}
local pages, craftDue, craftRev, poor = {}, true, false, false
local saidFor, said = false, ""        -- "Cooking 71, Alchemy 60": the ones of yours that use fish
local function page() pages[#pages + 1] = { y = TOP } return pages[#pages] end
local function flow(pg, head, list, most)
	if #list == 0 then return pg end
	local first = true
	for i = 1, min(#list, most or #list) do
		if first or pg.y + ROW > LAST then
			if pg.y + (first and ROW or 0) + ROW > LAST then pg = page() pg.title = pages[1].title end
			pg[#pg + 1] = head
			pg.y = pg.y + (pg.y == TOP and LINE or ROW)      -- (a head further down gets some air over it)
			first = false
		end
		pg[#pg + 1] = list[i]
		pg.y = pg.y + ROW
	end
	return pg
end
local function made_()
	local rev = NR.farm and NR.farm.rev or 0
	if not craftDue and craftRev == rev then return pages end
	craftDue, craftRev, saidFor = false, rev, false
	clear(ready) clear(short) clear(learn) clear(later) clear(pages)
	local have = mine()
	poor = true
	for _, e in ipairs(recipes()) do
		local r = e.r
		local skill = have[r.skill]
		if skill and r.skill ~= 356 then poor = false end
		if skill then
			e.pay = W.worth(r.makes) or 0
			local all = true
			for _, m in ipairs(e.need) do
				m[3] = NR.itemCount(m[1])
				if m[3] < m[2] then all = false end
			end
			local list
			if skill < r.opens then list = r.how ~= "u" and later or nil
			elseif knows(r) then list = all and ready or short
			else list = r.how ~= "u" and learn or nil end
			if list then list[#list + 1] = e end
		end
	end
	if poor then return pages end
	table.sort(ready, byWorth) table.sort(short, deepFirst) table.sort(learn, deepFirst) table.sort(later, soonFirst)
	local pg = page()
	pg.title = "What you can make"
	flow(flow(pg, READY, ready), FISH, short)
	-- one page for what you do not have yet: a few you could learn today, and the next to open
	pg = page()
	pg.title = "What opens next"
	local room = (#learn > 0 and #later > 0) and 8 or 9
	local now = min(#learn, max(room - #later, 4))
	pg = flow(pg, LEARN, learn, now)
	flow(pg, LATER, later, room - now)
	return pages
end

function madeLines(b, self)
	local e = self.e
	local r = e.r
	b.line(("%s, from skill %d"):format(r.craft, r.opens), "quiet")
	for _, m in ipairs(e.need) do
		local have = NR.itemCount(m[1])
		b.pair(W.name(m[1]) or "", ("%s of %d"):format(NR.big(have), m[2]), have >= m[2] and "good" or "quiet")
	end
	if r.n > 1 then b.line(("Makes %d at a time"):format(r.n), "quiet") end
	local skill = mine()[r.skill]
	if skill and skill >= r.opens then
		local word, _, till = points(r, skill)
		b.line(till and ("Teaches you something %s, until %d"):format(word, till) or "There is nothing more to learn from it", "quiet")
	end
	local copper, from = W.worth(r.makes)
	if copper then b.pair("One sells for", J.money(copper), "text") b.line(FROM[from], "quiet") end
	if self.press then b.line(J.leading(r.map, r.x, r.y) and "Click: stop leading" or "Click: take me there", "hint") end
end
-- Only the other side's vendors have it: no way to send you there, the auction house is where such a thing turns up.
local function theirs(r) return r.shut end
local function toTeacher(self) local r = self.e.r J.lead(r.map, r.x, r.y, r.learn:match("^%a+ by (.+)$") or r.name) end
local HAVE, LACK = J.hex("green"), J.hex("ember")
-- "1 Raw Longjaw Mud Snapper, Mild Spices 0/1": what you have enough of only says how many it takes
local function needs(e, most)
	local s, said = "", 0
	for pass = 1, 2 do                                         -- the fish, then what is missing, then what you have
		for i, m in ipairs(e.need) do
			local have = m[3] or 0
			local lack = have < m[2]
			if said < most and (pass == 1) == (i == 1 or lack) then
				said = said + 1
				s = lack and ("%s%s%s %s%d/%d|r"):format(s, said > 1 and ", " or "", W.name(m[1]) or "", LACK, have, m[2])
					or ("%s%s%s%d|r %s"):format(s, said > 1 and ", " or "", HAVE, m[2], W.name(m[1]) or "")
			end
		end
	end
	if #e.need > said then s = ("%s and %d more"):format(s, #e.need - said) end
	return s
end
local function craftRow(r, e, skill)
	local d = e.r
	local new = skill == nil or skill < d.opens or not knows(d)
	r.e, r.press = e, false
	r:put(d.makes, new and NEW or HAD, d.makesName or d.name)
	r.right:SetText(e.pay > 0 and J.money(e.pay) or "")
	r.under:SetText("")
	if not new then
		local word, ink = points(d, skill)
		r.mid:SetText(word)
		J.ink(r.mid, ink)
		for most = min(3, #e.need), 1, -1 do                     -- (as many of the parts as the line holds)
			r:say(needs(e, most))
			if (r.sub:GetStringWidth() or 0) <= r.room then break end
		end
	else
		r.mid:SetText(d.opens)
		J.ink(r.mid, "ink")
		local shut = theirs(d)
		local on = d.map and not shut and J.leading(d.map, d.x, d.y)
		if d.map and not shut then r.press = toTeacher end
		r:say(d.learn, on and "compass" or MARK[d.skill] or "glove", on and "ember" or r.press and "teal" or "soft")
	end
end
local function craftBuild(p)
	heading(p)
	p.row, p.head = rows(p, 9, TOP + LINE, ROW, true, true), {}
	for _, r in ipairs(p.row) do r.room = p.w - 54 end
	for k = 1, 2 do
		p.head[k] = J.text(p, "head")
	end
	p.c1, p.c2 = J.text(p, "label", "faint", "RIGHT"), J.text(p, "label", "faint", "RIGHT")
	p.c1:SetPoint("BOTTOMRIGHT", p, "TOPRIGHT", -84, -TOP - LINE + 8)
	p.c2:SetPoint("BOTTOMRIGHT", p, "TOPRIGHT", -2, -TOP - LINE + 8)
	p.none = J.text(p, "body", "soft", "CENTER")
	p.none:SetPoint("TOP", 0, -200)
	p.none:SetWidth(p.w - 70)
	p.none:SetSpacing(3)
end
local function craftsSaid()
	if saidFor then return said end
	saidFor, said = true, ""
	local done = {}
	for _, e in ipairs(recipes()) do
		local r = e.r
		local skill = mine()[r.skill]
		if skill and r.skill ~= 356 and not done[r.skill] then
			done[r.skill] = true
			said = ("%s%s%s %d"):format(said, said == "" and "" or ", ", r.craft, skill)
		end
	end
	return said
end
local function craftPaint(p, i, side)
	local pg = made_()[(i - 1) * 2 + (side == "left" and 1 or 2)]
	if not pg then return end
	local next_ = pg == pages[#pages]
	p.title:SetText(pg.title)
	p.line:SetText(next_ and "Recipes you do not have yet" or craftsSaid())
	p.c1:SetText(#pg > 0 and (next_ and "At skill" or "Skill up") or "")
	p.c2:SetText(#pg > 0 and "Sells for" or "")
	p.none:SetText(#pg == 0 and (next_ and "You have learned every recipe with fish there is." or "You know no recipe with fish yet. The other page says where to find your first.") or "")
	local y, h, k, have = TOP, 0, 0, mine()
	for _, it in ipairs(pg) do
		if type(it) == "string" then
			h = h + 1
			local t = p.head[h]
			t:SetText(it)
			t:ClearAllPoints()
			y = y + (y == TOP and LINE or ROW)
			t:SetPoint("BOTTOMLEFT", p, "TOPLEFT", 0, -y + 7)
			t:Show()
		else
			k = k + 1
			local r = p.row[k]
			r:ClearAllPoints()
			r:SetPoint("TOPLEFT", 0, -y)
			r:SetPoint("RIGHT")
			r:Show()
			craftRow(r, it, have[it.r.skill])
			y = y + ROW
		end
	end
	tail(p, next_ and 3 or 9, #pg > 0 and y or FOOT)
	for j = h + 1, #p.head do p.head[j]:Hide() end
	for j = k + 1, #p.row do p.row[j]:Hide() end
end

-- no craft that uses fish: which ones do, and the three best things they would make
local function whyBuild(p)
	local pic = J.paint(J.art(p, "scene-9"), "ink", 0.88)
	pic:SetSize(p.w, p.w / 2)
	pic:SetPoint("TOP", 0, 6)
	local t = J.text(p, "title", "ink", "CENTER")
	t:SetPoint("TOP", 0, -206)
	t:SetText("What fish become")
	local rule = J.rule(p, 250)
	rule:SetPoint("TOP", 0, -242)
	local line = J.text(p, "body", "soft", "CENTER")
	line:SetPoint("TOP", 0, -272)
	line:SetWidth(p.w - 40)
	line:SetSpacing(3)
	line:SetText("Cooking turns your catch into meals, and Alchemy presses it into oils and elixirs. You have neither yet.")
	p.who = J.text(p, "small", "soft")
	p.who:SetPoint("TOPLEFT", 0, -441)
	p.who:SetWidth(p.w)
	p.hair = J.line(p, "soft", 0.3)
	p.hair:SetPoint("TOPLEFT", 0, -430)
	p.hair:SetPoint("RIGHT")
	p.go = J.leadLink(p)
	p.go:SetPoint("BOTTOMLEFT", 0, 4)
end
local function whyPaint(p)
	local t = NR.shop and NR.shop.nearest and NR.shop.nearest(COOK, 75)
	p.who:SetText(("Everyone can learn Cooking next to two other crafts.%s"):format(t and (" %s in %s teaches it."):format(t[2], t[8] or zoneName(t[4])) or ""))
	if t then p.go:to(t[4], t[5], t[6], t[2]) else p.go:to() end
end
local three, threeFor = {}, false
local function bestThree()
	local rev = NR.farm and NR.farm.rev or 0
	if threeFor == rev then return three end
	threeFor = rev
	clear(three)
	for _, e in ipairs(recipes()) do
		if e.fish and e.r.skill ~= 356 and e.r.how ~= "u" then
			e.pay = W.worth(e.r.makes) or 0
			three[#three + 1] = e
		end
	end
	table.sort(three, byWorth)
	for i = #three, 4, -1 do three[i] = nil end
	return three
end
local function threeBuild(p)
	heading(p, "The best three", "What cooks and alchemists get the most for")
	p.row = rows(p, 3, TOP + LINE, 2 * LINE, true, true, 48)
	p.c2 = J.text(p, "label", "faint", "RIGHT")
	p.c2:SetPoint("BOTTOMRIGHT", p, "TOPRIGHT", -2, -TOP - LINE + 8)
	p.c2:SetText("Sells for")
end
local function threePaint(p)
	local list = bestThree()
	for k, r in ipairs(p.row) do
		local e = list[k]
		r:SetShown(e ~= nil)
		if e then
			r.e = e
			r:put(e.r.makes, HAD, e.r.makesName or e.r.name)
			r.right:SetText(J.money(e.pay))
			r:say(("%s, from %s"):format(e.r.craft, W.name(e.need[1][1]) or ""), MARK[e.r.skill])
		end
	end
end
local function printBuild(p) waiting(p, 1) wait(p, "Learn another craft and its recipes are written here.") end

-- ---------------------------------------------------------------- the chapter
local spreads, laid = {}, false
local function spreadList()
	local more = max(0, math.ceil(#bags() / BAG_ROWS) - 1)
	local old = max(1, math.ceil(trips() / LEDGER))
	local made = #made_()
	local key = more * 10000 + old * 100 + (poor and 0 or made)
	if laid == key then return spreads end
	laid = key
	clear(spreads)
	local function add(s) spreads[#spreads + 1] = s end
	add({ left = "trip", right = "bag", arg = 1, name = "trip" })
	for i = 2, more + 1, 2 do add({ left = "bag", right = i <= more and "bag" or "gap", arg = i, name = "bags" .. i }) end
	add({ left = "ledger", right = "chart", arg = 1, name = "trips" })
	for i = 2, old, 2 do add({ left = "ledger", right = "ledger", arg = i, name = "trips" .. i }) end
	if poor then add({ left = "why", right = "three", arg = 1, name = "make" })
	else for i = 1, math.ceil(made / 2) do add({ left = "craft", right = i * 2 <= made and "craft" or "gap", arg = i, name = i == 1 and "make" or "make" .. i }) end end
	return spreads
end
-- a sheet that can lie on both sides carries on from the left page to the right one
local function both(paint) return function(p, i, side) paint(p, i > 1 and side == "right" and i + 1 or i) end end

local PARTS = { { "This trip", "trip" }, { "All trips", "trips" }, { "What to make", "make" } }
B.chapter("haul", {
	name = "Trips", icon = "chest", order = 4, tip = "What you caught, what it's worth and what to make of it",
	parts = function() return PARTS end,
	spreads = spreadList,
	sheets = {
		trip = { build = tripBuild, paint = tripPaint },
		bag = { build = bagBuild, paint = both(bagPaint) },
		ledger = { build = ledgerBuild, paint = both(ledgerPaint) },
		chart = { build = chartBuild, paint = chartPaint },
		craft = { build = craftBuild, paint = craftPaint },
		why = { build = whyBuild, paint = whyPaint },
		three = { build = threeBuild, paint = threePaint },
		gap = { build = printBuild, paint = function() end },
	},
	catch = function(items) for _, it in ipairs(items) do came[it[1]] = true end end,
})

-- The game said something moved: marked, and looked at when a page is drawn. With the book shut that is all.
local function moved()
	bagDue, craftDue, craftsDue = true, true, true
	if B.isOpen("haul") then B.redraw() end
end
for _, key in ipairs({ "bags", "skills", "tradeskill", "quests" }) do NR.onBatch(key, moved) end
