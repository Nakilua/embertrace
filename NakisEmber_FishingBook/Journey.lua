-- The Journey: the way from your first cast to 300, twelve stretches of 25 points in four parts. On the left the
-- part you are in: its picture, its three stretches, who teaches you next. On the right the stretch itself: how far
-- along you are, where to fish now, a few things to do. When a stretch is done its page is stamped and the book turns
-- to the next one by itself (the next time you open it, if it was shut).
local NR = _G.EmbertraceFishingHost
if not NR or not NR.kit then return end
local K, F = NR.kit, NR.fishing
local J = F.j
local B, W = J.book, J.know
local LAST = 12

-- ---------------------------------------------------------------- where you are
local function skill() local s, max, bonus = F.skill() return s or 0, max or 0, bonus or 0 end
local function stretchNow() return math.max(1, math.min(LAST, math.floor(skill() / 25) + 1)) end
local function done(i) return skill() >= i * 25 end
-- the page the ribbon lies on: it stays on a finished stretch until that one was stamped before your eyes
local function standing()
	local s = F.store()
	local p = tonumber(s.page) or 0
	if p < 1 or p > LAST then
		p = stretchNow()
		s.page = p
		-- begun with some skill already: what lies behind you was done before the book was
		s.stamps = s.stamps or {}
	end
	if p > stretchNow() then p = stretchNow() s.page = p end
	return p
end

local GOAL = {
	skill = function(g) local s = skill() return s >= g.to, ("%d of %d"):format(math.min(s, g.to), g.to) end,
	catch = function(g) local n = F.count(g.id) return n >= g.n, ("%s of %d"):format(NR.big(math.min(n, g.n)), g.n) end,
	zone = function(g)
		local n = 0
		for _ in pairs(F.maps()) do n = n + 1 end
		return n >= g.n, ("%d of %d"):format(math.min(n, g.n), g.n)
	end,
}
-- how many of your catches came from wrecks and schools: worked out once for every new catch
local pooled, pooledAt
local function pools()
	local s = F.store()
	if pooled and pooledAt == s.n then return pooled end
	pooled, pooledAt = { wreck = 0, school = 0 }, s.n
	for map in pairs(F.maps()) do
		for _, p in ipairs(F.spots(map)) do
			local kind = W.kindAt(map, p)
			if kind == "r" then pooled.wreck = pooled.wreck + p.n elseif kind == "s" then pooled.school = pooled.school + p.n end
		end
	end
	return pooled
end
GOAL.wreck = function(g) local n = pools().wreck return n >= g.n, ("%d of %d"):format(math.min(n, g.n), g.n) end
GOAL.school = function(g) local n = pools().school return n >= g.n, ("%d of %d"):format(math.min(n, g.n), g.n) end
GOAL.kinds = function(g)
	local n = 0
	F.each(function() n = n + 1 end)
	return n >= g.n, ("%d of %d"):format(math.min(n, g.n), g.n)
end
J.goalState = function(g) local f = GOAL[g.kind] if f then return f(g) end return false, "" end

local function range(i) return ("%d to %d"):format(math.max(1, (i - 1) * 25), i * 25) end

-- ---------------------------------------------------------------- the first page
local sums, sumsAt
local function totals()
	local s = F.store()
	if sums and sumsAt == s.n then return sums end
	sums, sumsAt = { kinds = 0, worth = 0, zones = 0 }, s.n
	F.each(function(id, n)
		if W.fish(id) then sums.kinds = sums.kinds + 1 end      -- (the album's own count: a stray thing is no kind of fish)
		sums.worth = sums.worth + n * (W.worth(id) or 0)
	end)
	for _ in pairs(F.maps()) do sums.zones = sums.zones + 1 end
	return sums
end

local FIGURES = {
	{ "Caught", function(s) return NR.big(s.n or 0) end },
	{ "Casts", function(s) return NR.big(s.casts or 0) end },
	{ "Kinds", function(_, t) return NR.big(t.kinds) end },
	{ "Zones fished", function(_, t) return NR.big(t.zones) end },
	{ "Got away", function(s) return NR.big(s.away or 0) end },
	{ "Worth about", function(_, t) return J.money(t.worth) end },
}
local function figuresBuild(p)
	p.fig = {}
	for i, f in ipairs(FIGURES) do
		local c, r = (i - 1) % 3, math.floor((i - 1) / 3)
		local x = (c - 1) * 130
		local n = J.text(p, "figBig", "ink", "CENTER")
		K.setFont(n, n.face or J.TYPE.figBig[1], 27)
		n:SetPoint("TOP", x, -366 - r * 68)
		local t = J.text(p, "label", "faint", "CENTER")
		t:SetPoint("TOP", x, -398 - r * 68)
		t:SetText(f[1])
		p.fig[i] = n
	end
end

local function plateBuild(p)
	-- whose book it is, on the inside of the cover
	p.pic = J.paint(J.art(p, "scene-7"), "ink", 0.85)
	p.pic:SetSize(p.w, p.w / 2)
	p.pic:SetPoint("TOP", 0, -14)
	p.of = J.text(p, "note", "soft", "CENTER")
	p.of:SetPoint("TOP", 0, -232)
	p.of:SetText("This journal belongs to")
	p.name = J.text(p, "title", "ink", "CENTER")
	p.name:SetPoint("TOP", 0, -252)
	p.rule = J.rule(p, 250)
	p.rule:SetPoint("TOP", 0, -289)
	p.since = J.text(p, "body", "soft", "CENTER")
	p.since:SetPoint("TOP", 0, -313)
	figuresBuild(p)
end
local function platePaint(p)
	p.name:SetText(UnitName and UnitName("player") or "")
	local s = F.store()
	p.since:SetText((s.n or 0) > 0 and ("Begun on %s"):format(J.when(s.began)) or "Nothing is written here yet")
	local t = totals()
	for i, f in ipairs(FIGURES) do p.fig[i]:SetText(f[2](s, t)) end
end
-- what is in the book: every chapter with what it is for, in the order of the tabs. A click turns there.
local SAYS = {
	journey = function() local s = skill() return s > 0 and ("Skill %d"):format(s) or "" end,
	waters = function(_, t) return t.zones > 0 and J.count(t.zones, "zone") .. " fished" or "" end,
	fish = function() local n, all = J.album() return ("%d of %d caught"):format(n, all) end,
	haul = function(_, t) return t.worth > 0 and J.money(t.worth) or "" end,
	notes = function() local n = #F.notes() return n > 0 and J.count(n, "note") or "" end,
}
local FIRST = { journey = "today", waters = "here" }
local LINE = 57
local function entry(p, key, i)
	local c = B.chapters[key]
	local r = CreateFrame("Button", nil, p)
	r:SetHeight(LINE - 6)
	r:SetPoint("TOPLEFT", 0, -104 - (i - 1) * LINE)
	r:SetPoint("RIGHT")
	r.key = key
	r.hot = J.wash(r, "soft", 0.1)
	r.hot:Hide()
	r.i = J.icon(r, c.icon, 24, "teal")
	r.i:SetPoint("LEFT", 6, 0)
	r.t = J.text(r, "head", "teal")
	r.t:SetPoint("BOTTOMLEFT", r, "LEFT", 44, -1)
	r.t:SetText(c.name)
	r.d = J.text(r, "small", "faint", "RIGHT")
	r.d:SetPoint("BOTTOMRIGHT", r, "RIGHT", -4, 1)
	r.s = J.text(r, "small", "soft")
	r.s:SetPoint("TOPLEFT", r, "LEFT", 44, -3)
	r.s:SetText(c.tip)
	r:SetScript("OnEnter", function(self) self.hot:Show() J.ink(self.t, "ember") J.paint(self.i, "ember") end)
	local function rest(self) self.hot:Hide() J.ink(self.t, "teal") J.paint(self.i, "teal") end
	r:SetScript("OnLeave", rest)
	r:SetScript("OnHide", rest)
	r:SetScript("OnClick", NR.timed(function(self) B.go(self.key, FIRST[self.key] or 1) end))
	return r
end
local function titleBuild(p)
	p.title = J.text(p, "title", "ink", "CENTER")
	p.title:SetPoint("TOP", 0, 2)
	p.title:SetText("Fishing Journal")
	p.rule = J.rule(p, 280)
	p.rule:SetPoint("TOP", 0, -35)
	p.line = J.text(p, "note", "soft", "CENTER")
	p.line:SetPoint("TOP", 0, -57)
	p.line:SetWidth(p.w - 40)
	p.row = {}
	for _, key in ipairs(B.order) do if key ~= "contents" then p.row[#p.row + 1] = entry(p, key, #p.row + 1) end end
	p.beside = J.link(p, "How the Ring and Mini help you while you fish", function() B.go("tackle", "ring") end, { icon = "line", size = 15, role = "small" })
	p.beside:SetPoint("TOP", 0, -451)
	p.today = J.link(p, "Where to fish right now", function() B.go("journey", "today") end, { icon = "next", size = 15 })
	p.today:SetPoint("BOTTOM", 0, 8)
end
local function titlePaint(p)
	local s, t = F.store(), totals()
	p.line:SetText((s.n or 0) > 0 and "Every fish, every wreck and every quiet shore, written down as you go."
		or "Cast a line anywhere. What you catch, and where you stood, is written down for you.")
	J.even(p.line, p.w - 40)
	for _, r in ipairs(p.row) do local f = SAYS[r.key] r.d:SetText(f and f(s, t) or "") end
end

-- ---------------------------------------------------------------- the left page: the part you are in
local function partBuild(p)
	p.pic = J.paint(J.art(p, "scene-1"), "ink", 0.88)
	p.pic:SetSize(p.w, p.w / 2)
	p.pic:SetPoint("TOP", 0, 6)
	p.name = J.text(p, "title", "ink", "CENTER")
	p.name:SetPoint("TOP", 0, -206)
	p.rule = J.rule(p, 250)
	p.rule:SetPoint("TOP", 0, -242)
	p.line = J.text(p, "note", "soft", "CENTER")
	p.line:SetPoint("TOP", 0, -268)
	p.line:SetWidth(p.w - 30)
	p.row = {}
	for k = 1, 3 do
		local r = CreateFrame("Button", nil, p)
		r:SetHeight(32)
		r:SetPoint("TOPLEFT", 0, -324 - (k - 1) * 32)
		r:SetPoint("RIGHT")
		r.hot = J.wash(r, "soft", 0.1)
		r.hot:Hide()
		r.i = J.icon(r, "tick", 22, "ember")
		r.i:SetPoint("LEFT", 0, 1)
		r.me = J.hook(r, 22)
		r.me:SetPoint("CENTER", r.i, "CENTER")
		r.n = J.text(r, "fig", "soft")
		r.n:SetPoint("LEFT", 32, 0)
		r.t = J.text(r, "body", "teal")
		r.t:SetPoint("LEFT", 112, 0)
		r.d = J.text(r, "small", "faint", "RIGHT")
		r.d:SetPoint("RIGHT", -2, 0)
		r.to = false
		r:SetScript("OnEnter", function(self) self.hot:Show() J.ink(self.t, "ember") end)
		r:SetScript("OnLeave", function(self) self.hot:Hide() J.ink(self.t, "teal") end)
		r:SetScript("OnClick", NR.timed(function(self) B.go("journey", "s" .. self.to) end))
		p.row[k] = r
	end
	p.hair = J.line(p, "soft", 0.3)
	p.hair:SetPoint("TOPLEFT", 0, -430)
	p.hair:SetPoint("RIGHT")
	p.learn = J.text(p, "small", "soft")
	p.learn:SetPoint("TOPLEFT", 0, -441)
	p.learn:SetWidth(p.w)
	p.go = J.leadLink(p)
	p.go:SetPoint("BOTTOMLEFT", 0, 4)
	p.who = J.text(p, "small", "faint")      -- who waits there: the nearest one
	p.who:SetPoint("LEFT", p.go, "RIGHT", 12, 0)
end
local function partPaint(p, rank)
	local R = W.ranks[rank]
	p.pic:SetTexture(J.ART .. "scene-" .. rank)
	p.name:SetText(R.title or R.name)
	p.line:SetText(R.line or "")
	J.even(p.line, p.w - 30)
	local stamps, on = F.store().stamps or {}, standing()
	for k, r in ipairs(p.row) do
		local i = (rank - 1) * 3 + k
		local s = W.stretch(i)
		r.to = i
		r.n:SetText(range(i))
		r.t:SetText(s.title)
		local fin = done(i) and i ~= on
		r.i:SetShown(fin)
		r.me:SetShown(i == on)
		r.d:SetText(fin and (stamps[i] and J.when(stamps[i]) or "Done") or i == on and "You are here" or "")
	end
	-- who teaches what comes next, or the last word
	local t = W.teacher and W.teacher(rank, skill())
	p.learn:SetText(t and t.say or "")
	p.hair:SetShown(t ~= nil)
	if t and t.map then p.go:to(t.map, t.x, t.y, t.name) else p.go:to() end
	local z = t and t.map and t.name and W.zone(t.map)
	p.who:SetText(z and ("%s, %s"):format(t.name, z.name) or "")
end

-- ---------------------------------------------------------------- the right page: the stretch
local function stretchBuild(p)
	p.name = J.text(p, "title", "ink", "CENTER")
	p.name:SetPoint("TOP", 0, 2)
	p.line = J.text(p, "body", "soft", "CENTER")
	p.line:SetPoint("TOP", 0, -42)
	p.line:SetWidth(p.w - 10)
	p.g = J.gauge(p, p.w)
	p.g:SetPoint("TOPLEFT", 0, -102)
	p.casts = J.text(p, "small", "faint", "CENTER")
	p.casts:SetPoint("TOP", 0, -122)
	p.h1 = J.text(p, "head")
	p.h1:SetPoint("TOPLEFT", 0, -164)
	p.land = J.text(p, "label", "faint", "RIGHT")
	p.land:SetPoint("TOPRIGHT", -2, -168)
	p.land:SetText("Fish you land")
	p.w1 = {}
	for k = 1, 3 do
		local r = J.waterRow(p, 46)
		r:SetPoint("TOPLEFT", 0, -190 - (k - 1) * 47)
		r:SetPoint("RIGHT")
		p.w1[k] = r
	end
	p.ruler = J.text(p, "small")      -- never seen: how long a water's second line is
	p.ruler:Hide()
	p.none = J.text(p, "note", "soft")
	p.none:SetPoint("TOPLEFT", 0, -198)
	p.none:SetWidth(p.w)
	p.h2 = J.text(p, "head")
	p.h2:SetPoint("TOPLEFT", 0, -350)
	p.h2:SetText("Things to do")
	p.goal = {}
	for k = 1, 4 do
		local g = J.goal(p)
		g:SetPoint("TOPLEFT", 0, -378 - (k - 1) * 33)
		g:SetPoint("RIGHT")
		p.goal[k] = g
	end
	p.seal = J.seal(p, 118)      -- stamped where the counts stood: they are over
	p.seal:SetPoint("BOTTOMRIGHT", 6, 8)
	p.i = false
end
local rowsFor = {}      -- [k] = what a water row shows, kept so a redraw makes nothing new
local function stretchPaint(p, i)
	local s = W.stretch(i)
	local st = F.store()
	local have, _, bonus = skill()
	local now, fin = standing(), done(i)
	p.i = i
	p.name:SetText(s.title)
	p.line:SetText(s.line or "")
	J.even(p.line, p.w - 10)
	local from, to = math.max(1, (i - 1) * 25), i * 25
	p.g:set(have, from, to, { from, to })
	p.g.you:SetShown(have >= from - 1 and not (fin and i ~= now))
	local left = W.casts(math.max(from, math.min(have, to)), to)
	p.casts:SetText(fin and (st.stamps and st.stamps[i] and ("Finished on %s"):format(J.when(st.stamps[i])) or "Finished")
		or have < 1 and i == 1 and "It begins when you learn Fishing" or have < from and ("You get here at %d"):format(from) or ("About %s more"):format(J.count(left, "catch", "catches")))
	-- the waters: for the skill you have, or the one you will have by then
	p.h1:SetText((i == now or i == stretchNow()) and "Where to fish now" or fin and "Good waters for this" or "Where you will fish")
	local best = W.best((i == stretchNow() and have or from) + bonus, 3)
	for k, r in ipairs(p.w1) do
		local w = best[k]
		r:SetShown(w ~= nil)
		if w then
			local d = rowsFor[k] or { ids = {} }
			rowsFor[k] = d
			d.map, d.name, d.chance, d.sub = w.water.map, w.water.name, w.chance, W.zone(w.water.map).name .. (w.why and ". " .. w.why or "")
			d.x, d.y = w.water.sx or w.water.x, w.water.sy or w.water.y
			for n = 1, 3 do d.ids[n] = w.ids and w.ids[n] or nil end
			-- the second line is never cut: it takes the room of a fish or two
			p.ruler:SetText(d.sub)
			local wide = math.ceil(p.ruler:GetStringWidth() or 0) + 2
			while #d.ids > 0 and wide > r:GetWidth() - 32 - 50 - #d.ids * 33 do d.ids[#d.ids] = nil end
			r:set(d)
		end
	end
	p.land:SetShown(#best > 0)
	p.none:SetText(#best == 0 and "I don't know a good water for this yet." or "")
	for k, g in ipairs(p.goal) do
		local w = s.goals[k]
		g:SetShown(w ~= nil)
		if w then
			local ok, sub = J.goalState(w)
			g:set(w.text, ok, (have < from or fin and i ~= now) and "" or sub)
		end
	end
	p.seal:SetShown(fin and (st.stamps and st.stamps[i] or i < now) and true or false)
end

-- ---------------------------------------------------------------- the page turns itself
local busy = false
local function sealOf(i)
	for _, side in ipairs({ "left", "right" }) do
		local p = B.chapters.journey.made[side].stretch
		if p and p.i == i and p:IsShown() then return p.seal end
	end
end
local function onward()
	local s = F.store()
	local was, now = standing(), stretchNow()
	local over = was < now or was == LAST and done(LAST) and not (s.stamps and s.stamps[LAST])
	if busy or not over then return end
	if not B.isOpen("journey") then return end
	s.stamps = s.stamps or {}
	for i = was, math.min(LAST, now - (done(LAST) and 0 or 1)) do s.stamps[i] = s.stamps[i] or J.now() end
	local _, n = B.where()
	local list = B.chapters.journey.spreads()
	if not (list[n] and list[n].arg == was) then s.page = now return B.redraw() end      -- you are reading another page: it is stamped all the same
	busy = true
	B.redraw(true)
	local seal = sealOf(was)
	if seal then seal:stamp(true) end
	C_Timer.After(1.3, NR.timed(function()
		busy = false
		s.page = now
		if was == now or not B.isOpen("journey") then return end
		local _, at = B.where()
		if at == n then B.go("journey", "s" .. now) end
	end, "fishing page"))
end
F.listen(function(what) if what == "skill" and C_Timer then C_Timer.After(0.3, NR.timed(onward, "fishing page")) end end)

local CONTENTS = { { left = "plate", right = "title", name = "title", bare = true } }
B.chapter("contents", {
	name = "Contents", icon = "journal", order = 0, tip = "Everything in this journal, one line each",
	spreads = function() return CONTENTS end,
	sheets = { plate = { build = plateBuild, paint = platePaint }, title = { build = titleBuild, paint = titlePaint } },
})

local spreads
B.chapter("journey", {
	name = "Journey", icon = "flag", order = 1, tip = "Where to fish right now, and your way to 300",
	spreads = function()
		if not spreads then
			spreads = {}
			for i = 1, LAST do
				local rank = math.ceil(i / 3)
				spreads[i] = { left = "part", right = "stretch", arg = i, name = "s" .. i, also = false, head = W.ranks[rank].name, headRight = "Fishing " .. range(i) }
			end
		end
		local at = standing()
		for i = 1, LAST do spreads[i].also = i == at and "today" or false end
		return spreads
	end,
	parts = function(n)
		local t = { { "Today", "today" } }
		for rank = 1, 4 do t[rank + 1] = { W.ranks[rank].name, "s" .. (rank * 3 - 2) } end
		t.on = n == standing() and 1 or math.ceil(n / 3) + 1
		return t
	end,
	sheets = {
		part = { build = partBuild, paint = function(p, i) partPaint(p, math.ceil(i / 3)) end },
		stretch = { build = stretchBuild, paint = stretchPaint },
	},
	opened = onward,
})
