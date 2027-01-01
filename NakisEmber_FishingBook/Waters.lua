-- The Waters: where you have been and what you caught there. First an index of the zones, those you fished in and
-- those you could; then two pages a zone. On the left its map, with your own spots, your notes and the known schools
-- and wrecks on it, and what you caught there: a click on a fish shows where. On the right its waters, and what bites
-- at the one you picked: its shore is marked on the map across the fold. Schools and wrecks, and the waters that did
-- not fit, have a spread of their own behind it, a list on the left and a close look on the right.
local NR = _G.EmbertraceFishingHost
if not NR or not NR.kit then return end
local K, F = NR.kit, NR.fishing
local J = F.j
local B, W = J.book, J.know
local floor, ceil, max, min = math.floor, math.ceil, math.max, math.min

local TOP = 56                          -- where the lists begin, the same on both pages
local BEEN, GO = 7, 16                  -- zones to a page of the index: 52 and 26 high, so they line up over the fold
local HEAD = 24                         -- the line with the names of the columns, between a title and its list
local FIRST, MORE = 5, 10               -- waters on a zone's own page, and on a page of the rest

-- ---------------------------------------------------------------- where you are, and what you can do
local function skill()
	local s, _, bonus = F.skill()
	return s and s + (bonus or 0) or nil
end
local pages                             -- { [uiMap] = true } the zones that have a page
local function hasPage(map)
	if not pages then
		pages = {}
		for _, m in ipairs(W.zones()) do pages[m] = true end
	end
	return map and pages[map] or false
end
local function here() return C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player") or nil end
local function standing()               -- your map, and where on it (nothing in a dungeon)
	local T = NR.travel
	if T and T.where then return T.where() end
end
local function atWater(map)
	local m, x, y = standing()
	if m == map and x then return (W.at(map, x, y)) end
end
local function theirs(z)                -- the other side's own zone: its guards mind you
	local f = UnitFactionGroup and UnitFactionGroup("player")
	local side = f == "Alliance" and "A" or f == "Horde" and "H" or nil
	return z.side and side and z.side ~= side and z.side ~= "B" and (z.side == "A" and "Alliance" or "Horde") or nil
end
local function barred(w)                -- the other side's town or city: no way is shown into it
	local z = w and W.zone(w.map)
	return z and (w.side ~= "B" and theirs(w) or z.city and theirs(z)) and true or false
end
local function zoneName(map)
	local z = W.zone(map)
	return z and z.name or NR.gathering and NR.gathering.zoneName and NR.gathering.zoneName(map) or "Somewhere"
end

-- what you picked in a zone, kept while you are logged in
local picked = {}
local function pick(map)
	local s = picked[map]
	if not s then s = { water = false, more = false, pool = false, only = false } picked[map] = s end
	return s
end
-- the four switches under the map
local function shown(key)
	local t = NakisRoadSettings and NakisRoadSettings.fishShow
	return not (type(t) == "table" and t[key] == false)
end
local function flip(key)
	NakisRoadSettings = NakisRoadSettings or {}
	if type(NakisRoadSettings.fishShow) ~= "table" then NakisRoadSettings.fishShow = {} end
	local t = NakisRoadSettings.fishShow
	if t[key] == false then t[key] = nil else t[key] = false end
	return t[key] == nil
end

-- ---------------------------------------------------------------- what the log says of a zone
-- Read once and kept until something new is caught.
local logs, logsFor, logsN = {}, nil, -1
local function more(a, b) if a.n ~= b.n then return a.n > b.n end return a.id < b.id end
local function logOf(map)
	local s = F.store()
	if logsFor ~= s or logsN ~= s.n then logs, logsFor, logsN = {}, s, s.n end
	local h = logs[map]
	if h then return h end
	h = { n = 0, last = 0, best = false, spots = F.spots(map), items = {}, of = {}, water = false, pool = false, ofWater = false, ofPool = false }
	for _, p in ipairs(h.spots) do
		p.c = 0
		for _, it in ipairs(p.items) do
			local e = h.of[it[1]]
			if not e then
				e = { id = it[1], n = 0, spots = 0, best = p, most = 0 }
				h.of[it[1]] = e
				h.items[#h.items + 1] = e
			end
			p.c = p.c + it[2]
			e.n, e.spots = e.n + it[2], e.spots + 1
			if it[2] > e.most then e.best, e.most = p, it[2] end
		end
		h.n, h.last = h.n + p.c, max(h.last, p.last)
		if not h.best or p.c > h.best.c then h.best = p end
	end
	table.sort(h.items, more)
	logs[map] = h
	return h
end
-- ... and what each spot was: open water, a school or a wreck, and which water it lies on
local MARK = { w = "catch", s = "school", r = "wreck" }
local function into(t, key, p)            -- and how many of each thing came out of it
	local of = t[key] or {}
	t[key] = of
	for _, it in ipairs(p.items) do of[it[1]] = (of[it[1]] or 0) + it[2] end
end
local function deep(map)
	local h = logOf(map)
	if h.water then return h end
	h.water, h.pool, h.ofWater, h.ofPool = {}, {}, {}, {}
	for _, p in ipairs(h.spots) do
		local kind, pool = W.kindAt(map, p)
		p.mark, p.pool, p.at = MARK[kind] or "catch", pool or false, W.at(map, p.x, p.y) or false
		if p.at then h.water[p.at.key] = (h.water[p.at.key] or 0) + p.c into(h.ofWater, p.at.key, p) end
		if pool then h.pool[pool.key] = (h.pool[pool.key] or 0) + p.c into(h.ofPool, pool.key, p) end
	end
	return h
end
local function countOf(spot, id)
	for _, it in ipairs(spot.items) do if it[1] == id then return it[2] end end
	return 0
end

-- How many waters and pools a zone has, counted off the packed text: taking all of it apart, only to know how many
-- pages the chapter has, would hold 700 KB.
local tallies
local function tally(text)
	local t, id = {}, nil
	local function line(a)
		if text:byte(a) == 35 then id = tonumber(text:match("^%d+", a + 1)) t[id or 0] = 0
		elseif id then t[id] = t[id] + 1 end
	end
	if text ~= "" then line(1) end
	for a in text:gmatch("\n()[^\n]") do line(a) end
	return t
end
local function sizes(map)
	if not tallies then
		local D = J.data or {}
		tallies = { waters = D.waters and tally(D.waters), pools = D.spots and tally(D.spots) }
	end
	return tallies.waters and (tallies.waters[map] or 0) or #W.waters(map), tallies.pools and (tallies.pools[map] or 0) or #W.pools(map)
end

-- places where schools and wrecks come up (the contest's fish are only there on a Sunday: not on the map)
local pooled = {}
local function poolsOf(map)
	local t = pooled[map]
	if t then return t end
	t = { schools = 0, wrecks = 0, places = {} }
	local had = {}
	for _, e in ipairs(W.pools(map)) do
		if not e.contest then
			for _, s in ipairs(e.spots) do
				local q = had[s]
				if not q then
					q = { s = s, x = s.x, y = s.y, school = false, wreck = false, pools = {} }
					had[s] = q
					t.places[#t.places + 1] = q
				end
				q.pools[#q.pools + 1] = e
				local k = e.kind == "wreck" and "wreck" or "school"
				if not q[k] then q[k] = true t[k .. "s"] = t[k .. "s"] + 1 end
			end
		end
	end
	pooled[map] = t
	return t
end

-- the waters of a zone, the ones worth a walk first: big, with a shore to stand on, fished before
local WEIGHT = { huge = 4, large = 3, middling = 2, small = 1 }
local sorted = {}
local function watersOf(map)
	local h, at = deep(map), atWater(map)
	local t = sorted[map]
	if t and t.log == h and t.at == at then return t end
	t = { log = h, at = at, score = {} }
	sorted[map] = t
	for i, w in ipairs(W.waters(map)) do
		t[i] = w
		t.score[w] = (WEIGHT[w.size] or 1) + (w.sx and 2 or 0) + (w.list and 2 or 0) + min(2, (w.seen or 0) / 6) + (h.water[w.key] and 3 or 0)
			- (theirs(w) and 5 or 0) + (w == at and 20 or 0) - i / 100
	end
	table.sort(t, function(a, b) return t.score[a] > t.score[b] end)
	return t
end
local function pickedWater(map)
	local s, list = pick(map), watersOf(map)
	return s.water and W.water(s.water) or list[1]
end

-- ---------------------------------------------------------------- the index
local index = { log = false, n = -1, have = -1, turn = 0, been = {}, go = {} }
local function lists()
	local s, have = F.store(), skill() or 0
	if index.log == s and index.n == s.n and index.have == have then return index end
	index.log, index.n, index.have, index.been, index.go, index.turn = s, s.n, have, {}, {}, index.turn + 1
	local been, go, fished, spots = index.been, index.go, {}, 0
	for map in pairs(F.maps()) do
		local h = logOf(map)
		fished[map] = true
		spots = spots + #h.spots
		local d = { map = map, name = zoneName(map), last = h.last, right = NR.big(h.n), ids = {}, x = h.best and h.best.x, y = h.best and h.best.y,
			sub = ("%s, last on %s"):format(J.count(#h.spots, "spot"), J.when(h.last)), tip = "Open its page" }
		for k = 1, 3 do d.ids[k] = h.items[k] and h.items[k].id end
		if hasPage(map) then d.press = function(w) B.go("waters", "z" .. w.map) end else d.tip, d.x = nil, nil end
		been[#been + 1] = d
	end
	table.sort(been, function(a, b) if a.last ~= b.last then return a.last > b.last end return a.map < b.map end)
	index.spots = spots
	-- the rest: what suits you now, the hardest of them first; what comes later; the other side's; the ones nobody has measured
	local groups = { { "Good for you now" }, { "With more skill" }, { "Across the lines" }, { "New lands" } }
	for _, map in ipairs(W.zones()) do
		if not fished[map] then
			local z = W.zone(map)
			local c = W.chance(z, have)
			local g = not z.base and 4 or theirs(z) and 3 or (c or 0) >= 75 and 1 or 2
			local _, pools = sizes(map)
			local t = groups[g]
			t[#t + 1] = { map = map, name = z.name, safe = z.safe, zone = z, pools = pools > 0 }
		end
	end
	for g, t in ipairs(groups) do
		local label = table.remove(t, 1)
		table.sort(t, function(a, b)
			if a.safe ~= b.safe then if g == 1 then return a.safe > b.safe end return (a.safe or 0) < (b.safe or 0) end
			return a.name < b.name
		end)
		if #t > 0 then
			if #go % GO == GO - 1 then go[#go + 1] = { gap = true } end      -- never a heading alone at the foot of a page
			go[#go + 1] = { label = label }
			for _, d in ipairs(t) do
				if #go % GO == 0 then go[#go + 1] = { label = label } end      -- ... and said again where a page begins
				go[#go + 1] = d
			end
		end
	end
	return index
end

-- a picture where a page would stay half empty: as big as the room between `y` and `foot`, or none
local function picture(p, y, foot)
	local h = min(p.w / 2, foot - y - 14)
	p.pic:SetShown(h >= 130)
	if h < 130 then return end
	p.pic:SetSize(h * 2, h)
	p.pic:ClearAllPoints()
	p.pic:SetPoint("TOP", 0, -floor(y + (foot - y - h) / 2 + 4))
end
local function beenBuild(p)
	p.title = J.text(p, "title", "ink", "CENTER")
	p.title:SetPoint("TOP", 0, 2)
	p.title:SetText("Where you have been")
	p.rule = J.rule(p, 250)
	p.rule:SetPoint("TOP", 0, -33)
	p.row = {}
	for k = 1, BEEN do
		local r = J.waterRow(p, 50)
		r:SetPoint("TOPLEFT", 0, -TOP - HEAD - (k - 1) * 52)
		r:SetPoint("RIGHT")
		p.row[k] = r
	end
	p.n = J.text(p, "label", "faint", "RIGHT")
	p.n:SetPoint("BOTTOMRIGHT", p, "TOPRIGHT", -2, -TOP - 21)
	p.n:SetText("Caught")
	p.of = J.text(p, "label", "faint")
	p.of:SetPoint("BOTTOMLEFT", p, "TOPLEFT", 0, -TOP - 21)
	p.of:SetText("Newest first")
	p.none = J.text(p, "note", "soft", "CENTER")
	p.none:SetPoint("TOP", 0, -78)
	p.none:SetWidth(p.w - 60)
	p.pic = J.paint(J.art(p, "scene-3"), "ink", 0.8)
	p.sum = J.text(p, "small", "faint", "CENTER")
	p.sum:SetPoint("BOTTOM", 0, 0)
end
local function beenPaint(p, arg, side)
	local i, me = lists(), here()
	local from, on = (arg[side] - 1) * BEEN, 0
	for k, r in ipairs(p.row) do
		local d = i.been[from + k]
		r:SetShown(d ~= nil)
		if d then
			on = on + 1
			d.icon = d.map == me and "you" or "wave"
			r:set(d)
			if d.press then J.ink(r.name, r.over and "ember" or "teal") end
		end
	end
	p.none:SetText(#i.been == 0 and "Every zone you cast a line in is written here." or "")
	picture(p, TOP + HEAD + max(1, on) * 52, p.h - 24)
	p.sum:SetText(#i.been > 0 and ("%s caught in %s, on %s"):format(NR.big(F.store().n), J.count(#i.been, "zone"), J.count(i.spots, "spot")) or "")
end

local function goTip(b, r)
	local z = r.zone
	if not z then return end
	b.title(z.name)
	local c = W.chance(z, skill())
	if z.city then b.line("A city", "quiet") elseif z.lo then b.line(("Levels %d to %d"):format(z.lo, z.hi), "quiet") end
	if not z.base then b.line("I don't know what skill it takes yet.", "quiet")
	else
		if c then b.pair("Casts that land, at your skill", ("%d in 100"):format(c)) end
		b.pair("Skill to land every fish", z.safe)
		if z.guess then b.line("My guess, from the zones round it.", "quiet") end
	end
	if r.pools then b.line("Schools and wrecks come up here.") end
	b.does("Click", "Open its page")
end
local function goBuild(p)
	p.title = J.text(p, "title", "ink", "CENTER")
	p.title:SetPoint("TOP", 0, 2)
	p.title:SetText("Where you could go")
	p.rule = J.rule(p, 250)
	p.rule:SetPoint("TOP", 0, -33)
	p.row = {}
	for k = 1, GO do
		local r = CreateFrame("Button", nil, p)
		r:SetHeight(26)
		r:SetPoint("TOPLEFT", 0, -TOP - (k - 1) * 26)
		r:SetPoint("RIGHT")
		r.zone, r.map, r.pools = false, false, false
		r.hot = J.wash(r, "soft", 0.1)
		r.hot:Hide()
		r.label = J.text(r, "label", "faint")
		r.label:SetPoint("BOTTOMLEFT", 0, 5)
		r.over = J.text(r, "label", "faint", "RIGHT")      -- the head of the figures
		r.over:SetPoint("BOTTOMRIGHT", -2, 5)
		r.name = J.text(r, "body", "teal")
		r.name:SetPoint("LEFT", 14, 0)
		r.n = J.text(r, "fig", "ink", "RIGHT")
		r.n:SetPoint("RIGHT", -2, 0)
		r.n:SetWidth(34)
		r.pool = J.icon(r, "school", 20, "faint")
		r.pool:SetPoint("RIGHT", -44, 0)
		-- the dots an old book leads the eye with
		r.dots = J.text(r, "small", "faint", "RIGHT")
		r.dots:SetAlpha(0.55)
		r.dots:SetPoint("RIGHT", -64, -1)
		r:SetScript("OnEnter", function(self)
			if not self.zone then return end
			self.hot:Show() J.ink(self.name, "ember")
			NR.tips.box(self, goTip, "ANCHOR_RIGHT")
		end)
		r:SetScript("OnLeave", function(self) self.hot:Hide() J.ink(self.name, "teal") J.tipEnds(self) end)
		r:SetScript("OnClick", NR.timed(function(self) if self.map then B.go("waters", "z" .. self.map) end end))
		p.row[k] = r
	end
	p.pic = J.paint(J.art(p, "scene-2"), "ink", 0.8)
	p.key = J.icon(p, "school", 20, "soft")                -- what the little fish beside a name mean
	p.key:SetPoint("BOTTOMLEFT", 14, 5)
	p.keyed = J.text(p, "small", "soft")
	p.keyed:SetPoint("LEFT", p.key, "RIGHT", 8, 0)
	p.keyed:SetText("Schools or wrecks come up there")
end
local dot                               -- how wide one of them is with its space
local function dots(r)
	if not dot then
		r.dots:SetText((". "):rep(40) .. ".")
		dot = max(2, (r.dots:GetStringWidth() or 200) / 40.5)
	end
	return (". "):rep(max(0, floor((r:GetWidth() - 64 - 14 - (r.name:GetStringWidth() or 0) - 8) / dot))) .. "."
end
local function goPaint(p, arg, side)
	local i = lists()
	local from, on = (arg[side] - 1) * GO, 0
	for k, r in ipairs(p.row) do
		local d = i.go[from + k]
		r:SetShown(d ~= nil and not d.gap)
		r.zone, r.map, r.pools = d and d.zone or false, d and d.map or false, d and d.pools or false
		if d and not d.gap then
			on = k
			r:EnableMouse(r.map and true or false)
			r.label:SetText(d.label or "")
			r.over:SetText(d.label and k == 1 and "Skill to land every fish" or d.map and not d.safe and "I don't know yet" or "")
			r.over:SetPoint("BOTTOMRIGHT", -2, d.label and 5 or 3.5)
			r.name:SetText(d.map and d.name or "")
			r.n:SetText(d.safe or "")
			r.pool:SetShown(d.pools and true or false)
			r.dots:SetShown(d.safe ~= nil)
			if d.safe then
				d.dots = d.dots or dots(r)
				r.dots:SetText(d.dots)
			end
		end
	end
	picture(p, TOP + on * 26, p.h)
end

-- ---------------------------------------------------------------- hovers
local function minutes(a, b)
	a, b = max(1, floor((a or 0) / 60 + 0.5)), max(1, floor((b or a or 0) / 60 + 0.5))
	return a == b and ("%d min"):format(a) or ("%d to %d min"):format(a, b)
end
local function said(pct)                -- 42%, 2.5%, 0.3%
	if not pct then return "" end
	return ("%g%%"):format(pct >= 10 and floor(pct + 0.5) or max(0.1, floor(pct * 10 + 0.5) / 10))
end
local function leads(b, map, x, y) b.does("Click", J.leading(map, x, y) and "Stop leading" or "Take me there") end
local function holds(e)
	local a, b = e.holds[1], e.holds[2]
	return a and (a == b and tostring(a) or ("%d to %d"):format(a, b or a)) or nil
end
local bag = {}                          -- (the sum over a pin's spots, made when you point at it)
local function ownTip(b, pin)
	local c = pin.c
	local s = c.list[1]
	b.title(s.at and s.at.name or zoneName(c.map))
	b.line(("%s caught%s, last on %s"):format(NR.big(c.n), #c.list > 1 and (" on %d spots"):format(#c.list) or " here", J.when(c.last)), "good")
	if c.mark ~= "catch" then
		b.line(s.pool and s.pool.name or c.mark == "wreck" and "A wreck" or "A school", "quiet")
		local back = s.pool and s.pool.respawn
		local gone = J.now() - c.last
		if back and back[2] and gone < back[2] then
			b.line(gone < (back[1] or 0) and ("Back in %s"):format(minutes(back[1] - gone, back[2] - gone)) or "It could be back by now", "quiet")
		end
	end
	for k in pairs(bag) do bag[k] = nil end
	local ids = {}
	for _, p in ipairs(c.list) do
		for _, it in ipairs(p.items) do
			if not bag[it[1]] then ids[#ids + 1] = it[1] end
			bag[it[1]] = (bag[it[1]] or 0) + it[2]
		end
	end
	table.sort(ids, function(x, y) if bag[x] ~= bag[y] then return bag[x] > bag[y] end return x < y end)
	for k = 1, min(6, #ids) do
		local name = W.name(ids[k])
		if not name then J.want(ids[k]) end
		b.pair(name or "Something", NR.big(bag[ids[k]]))
	end
	if #ids > 6 then b.line(#ids == 7 and "and one more" or ("and %d more kinds"):format(#ids - 6), "quiet") end
	leads(b, c.map, c.x, c.y)
end
local function knownTip(b, pin)
	local c = pin.c
	local one, n = nil, 0
	for k in pairs(bag) do bag[k] = nil end
	for _, q in ipairs(c.list) do
		for _, e in ipairs(q.pools) do
			if not bag[e] then n = n + 1 one = one or e end
			bag[e] = (bag[e] or 0) + 1
		end
	end
	b.title(n == 1 and one.name or "Schools and wrecks")
	if #c.list > 1 then b.line(("%d places close together"):format(#c.list), "quiet") end
	if n == 1 then
		b.pair("Holds", holds(one))
		b.pair("Fished out, it is back after", minutes(one.respawn[1], one.respawn[2]))
		for k = 1, min(4, #one.catch) do b.pair(W.name(one.catch[k].id) or "", said(one.catch[k].pct), "quiet") end
	else
		for _, e in ipairs(W.pools(c.map)) do
			if bag[e] then b.pair(e.name, ("back after %s"):format(minutes(e.respawn[1], e.respawn[2]))) bag[e] = nil end
		end
	end
	leads(b, c.map, c.x, c.y)
end
local function noteTip(b, pin)
	local c = pin.c
	for k, n in ipairs(c.list) do
		if k == 1 then b.title(#c.list > 1 and "Your notes" or "Your note") end
		b.line(("%s  %s"):format(J.when(n.t), n.text))
	end
	leads(b, c.map, c.x, c.y)
end
local function goThere(pin) local c = pin.c J.lead(c.map, c.x, c.y, c.name) end

-- ---------------------------------------------------------------- the map's pins
-- Places too close to tell apart are drawn as one, with the sum. What is yours is set down first and keeps its
-- place, the small gives way to the big, and the known schools and wrecks only fill what room is left.
local function near(list, px, py, r, mark)
	local best, far = nil, r * r
	for i = 1, #list do
		local c = list[i]
		if not mark or c.mark == mark then
			local dx, dy = c.px - px, c.py - py
			local d = dx * dx + dy * dy
			if d < far then best, far = c, d end
		end
	end
	return best
end
local function apart(m, list)
	for _ = 1, 8 do
		local moved
		for i = 2, #list do
			for k = 1, i - 1 do
				local a, c = list[k], list[i]      -- a is the heavier of the two
				local dx, dy = c.px - a.px, c.py - a.py
				local d, need = math.sqrt(dx * dx + dy * dy), (a.size + c.size) * 0.46
				if d < need then
					if d < 0.5 then dx, dy, d = 0.8, 0.6, 1 end
					local by = (need - d) / d
					local give = a.fixed and 1 or 0.8
					c.px, c.py = c.px + dx * by * give, c.py + dy * by * give
					a.px, a.py = a.px - dx * by * (1 - give), a.py - dy * by * (1 - give)
					moved = true
				end
			end
		end
		local w, h = m.chart.ux * 100, m.chart.uy * 100
		for _, c in ipairs(list) do if not c.fixed then c.px, c.py = max(10, min(w - 10, c.px)), max(10, min(h - 10, c.py)) end end
		if not moved then return end
	end
end
local function group(m, map, h, own, schools, wrecks, notes, only, pool, ux, uy)
	-- worked out over the whole zone, not only what is in sight: a mark must not jump while you drag the map past it
	local mine, known = {}, {}
	m.allMine, m.allKnown = mine, known
	local kx, ky = m.chart.ux, m.chart.uy
	local function inside(x, y)
		local px, py = x * kx, y * ky
		if px > 3 and py > 3 and px < kx * 100 - 3 and py < ky * 100 - 3 then return px, py end
	end
	if own then
		local list = {}
		for _, p in ipairs(h.spots) do
			p.w = only and countOf(p, only) or p.c
			if p.w > 0 and (not pool or p.pool == pool) then list[#list + 1] = p end
		end
		table.sort(list, function(a, b) if a.w ~= b.w then return a.w > b.w end return a.last > b.last end)
		for _, p in ipairs(list) do
			local px, py = inside(p.x, p.y)
			if px then
				local c = near(mine, px, py, 17, p.mark)
				if not c then
					c = { map = map, x = p.x, y = p.y, px = px, py = py, mark = p.mark, n = 0, last = 0, list = {}, name = p.at and p.at.name or zoneName(map), tip = ownTip }
					mine[#mine + 1] = c
				end
				c.list[#c.list + 1] = p
				c.n, c.last = c.n + p.w, max(c.last, p.last)
			end
		end
		for _, c in ipairs(mine) do c.size = min(m.small and 20 or 22, floor(6.5 + 1.4 * math.log(1 + c.n)) * 2) end
	end
	if notes then
		for _, n in ipairs(F.notes()) do
			local px, py
			if n.map == map and n.x and n.y then px, py = inside(n.x, n.y) end
			if px then
				local c = near(mine, px, py, 15, "quill")
				if not c then
					c = { map = map, x = n.x, y = n.y, px = px, py = py, mark = "quill", n = 1, size = 18, list = {}, name = "Your note", tip = noteTip }
					mine[#mine + 1] = c
				end
				c.list[#c.list + 1] = n
			end
		end
	end
	if ux then table.insert(mine, 1, { px = ux, py = uy, size = 20, fixed = true }) end      -- where you stand is where you stand
	apart(m, mine)
	if ux then table.remove(mine, 1) end
	local room = pool and 11 or m.small and 12 or 15
	for _, q in ipairs(poolsOf(map).places) do
		local s, w = q.school and schools, q.wreck and wrecks
		if pool or only then
			local fits
			for _, e in ipairs(q.pools) do
				if e == pool then fits = true end
				if only then for _, r in ipairs(e.catch) do if r.id == only and (r.pct or 0) >= 10 then fits = true end end end
			end
			if not fits then s, w = false, false elseif pool then s, w = pool.kind ~= "wreck", pool.kind == "wreck" end
		end
		if s or w then
			local px, py = inside(q.x, q.y)
			if px then
				local c = near(known, px, py, room)
				if not c then
					c = { map = map, x = q.x, y = q.y, px = px, py = py, ax = 0, ay = 0, school = false, wreck = false, mark = false, met = 1, list = {}, name = q.pools[1].name, tip = knownTip }
					known[#known + 1] = c
				end
				c.list[#c.list + 1] = q
				if (q.s.seen or 1) > c.met then c.x, c.y, c.met, c.px, c.py = q.x, q.y, q.s.seen, px, py end      -- it stands on one somebody met
				c.ax, c.ay = c.ax + px, c.ay + py
				c.school, c.wreck = c.school or s, c.wreck or w
			end
		end
	end
	for i = #known, 1, -1 do
		local c = known[i]
		if c.met <= 1 and #c.list > 1 then               -- or else on the one nearest to the middle of them: always a real place
			local mx, my, far = c.ax / #c.list, c.ay / #c.list, nil
			for _, q in ipairs(c.list) do
				local px, py = q.x * kx, q.y * ky
				local d = (px - mx) ^ 2 + (py - my) ^ 2
				if not far or d < far then far, c.x, c.y, c.px, c.py = d, q.x, q.y, px, py end
			end
		end
		local o = near(mine, c.px, c.py, 26)
		if o and (o.px - c.px) ^ 2 + (o.py - c.py) ^ 2 < (o.size / 2 + (m.small and 0 or 2)) ^ 2 then table.remove(known, i) end
	end
	-- where two of them came to stand on each other, the one that was met (or stands for more) keeps the place
	table.sort(known, function(a, b)
		if a.met ~= b.met then return a.met > b.met end
		if #a.list ~= #b.list then return #a.list > #b.list end
		if a.x ~= b.x then return a.x < b.x end
		return a.y < b.y
	end)
	local kept = {}
	for _, c in ipairs(known) do
		local o = near(kept, c.px, c.py, room * 0.9)
		if o then
			for _, q in ipairs(c.list) do o.list[#o.list + 1] = q end
			o.school, o.wreck = o.school or c.school, o.wreck or c.wreck
		else kept[#kept + 1] = c end
	end
	known = kept
	m.allKnown = kept
	-- One place, one mark. Most places have a school one time and a wreck the next: those wear the mark their
	-- neighbour does not, so a coast shows both and no place is drawn twice.
	for i, c in ipairs(known) do
		if c.school and c.wreck then
			local best, far
			for k = 1, i - 1 do
				local o = known[k]
				local d = (o.px - c.px) ^ 2 + (o.py - c.py) ^ 2
				if not far or d < far then best, far = o, d end
			end
			c.mark = best and best.mark == "wreck" and "school" or "wreck"
		else c.mark = c.wreck and "wreck" or "school" end
	end
end

local function sight(m, all, out)        -- those of them in view now, and where
	local ox, oy, n = m.chart.x0 * m.chart.ux, m.chart.y0 * m.chart.uy, 0
	for _, c in ipairs(all) do
		if not c.X then c.X, c.Y = c.px, c.py end
		local px, py = c.X - ox, c.Y - oy
		if px > 3 and py > 3 and px < m.cw - 3 and py < m.ch - 3 then c.px, c.py = px, py n = n + 1 out[n] = c end
	end
	for i = #out, n + 1, -1 do out[i] = nil end
end

local O = { size = 16, ink = "ink", tip = false, fn = goThere, halo = true, top = 0 }
local function set(m, c, mark, size, ink, alpha, top)
	O.size, O.ink, O.tip, O.halo, O.top = size, ink, c.tip, true, top
	local x, y = m.chart:at(c.px, c.py)
	local on = J.leading(c.map, c.x, c.y)
	if on then O.ink, O.halo, O.top, alpha, mark = "ember", true, 30, 1, "compass" O.size = max(18, size) end
	local pin = m:pin(mark, x, y, O)
	pin.c = c
	pin:SetAlpha(alpha)
	pin.halo:SetAlpha(c.size and 1 or 0.6)                  -- (paper round the known ones too: they lie on the map's own names and waves)
	pin:EnableMouse(true)
	if m.pop and top > 0 and J.moving() then
		if not pin.grow then
			pin.grow = K.anim(pin.i, function(g)
				local a = g:CreateAnimation("Scale")
				a:SetDuration(0.18) a:SetSmoothing("OUT")
				if a.SetScaleFrom then a:SetScaleFrom(1.7, 1.7) a:SetScaleTo(1, 1) end
			end) or false
		end
		if pin.grow then K.play(pin.grow) end
	end
end
-- lay(m, map, only, pool): everything on the map `m` shows now. `all`: whatever the switches say
local function lay(m, map, only, pool, all)
	local h = deep(map)
	all = all or m.small and (only or pool) and true        -- (the large map has no switches while it shows one thing only)
	local own, schools, wrecks, notes = all or shown("yours"), all or shown("schools"), all or shown("wrecks"), not pool and not (all and only) and (all or shown("notes"))
	local bits = (own and 1 or 0) + (schools and 2 or 0) + (wrecks and 4 or 0) + (notes and 8 or 0)
	local list = F.notes()
	local late = list[#list]
	local at, x, y = standing()
	local ux, uy
	if at == map and x then
		ux, uy = x * m.chart.ux, y * m.chart.uy
		if not (ux > 0 and uy > 0 and ux < m.chart.ux * 100 and uy < m.chart.uy * 100) then ux, uy = nil, nil end
	end
	local stood = ux and floor(ux / 4) * 1000 + floor(uy / 4) or 0
	if m.wasStood ~= stood or m.wasLog ~= h or m.wasBits ~= bits or m.wasView ~= m.chart.ux or m.wasMap ~= map or m.wasOnly ~= only or m.wasPool ~= pool or m.wasNotes ~= #list or m.wasLate ~= late then
		m.wasLog, m.wasBits, m.wasView, m.wasOnly, m.wasPool, m.wasNotes, m.wasLate, m.wasStood = h, bits, m.chart.ux, only, pool, #list, late, stood
		m.wasMap = map
		group(m, map, h, own, schools, wrecks, notes, only, pool, ux, uy)
	end
	sight(m, m.allMine, m.mine)
	sight(m, m.allKnown, m.known)
	if ux then
		ux, uy = m:at(x, y)
		if not (ux > 0 and uy > 0 and ux < m.cw and uy < m.ch) then ux = nil end
	end
	m:clear()
	for _, c in ipairs(m.known) do
		if pool then set(m, c, c.mark, 18, "ink", 1, 1) else set(m, c, c.mark, m.small and 16 or 15, "ink", 1, 0) end
	end
	for i = #m.mine, 1, -1 do
		local c = m.mine[i]
		set(m, c, c.mark, c.size, "ink", 1, 1 + min(20, #m.mine - i))
	end
	if ux then
		O.size, O.ink, O.tip, O.halo, O.top = 20, "ink", false, true, 40
		local pin = m:pin("you", x, y, O)
		pin.c = false
		pin:SetAlpha(1)
		pin.halo:SetAlpha(1)
		pin:EnableMouse(false)
	end
	m:done()
	m.pop = false
end

-- The shore of a water, marked with little waves in the second ink, and a ring running out over it when it is new.
local function shore(m, w, ring)
	m.waves = m.waves or {}
	local d, n = w and w.dots or nil, 0
	for i = 1, d and #d or 0, 2 do
		local px, py = m:at(d[i], d[i + 1])
		local free = true
		for k = 1, n do
			local t = m.waves[k]
			if (t.px - px) ^ 2 + (t.py - py) ^ 2 < 256 then free = false break end
		end
		if free then
			n = n + 1
			local t = m.waves[n]
			if not t then
				t = J.icon(m.over, "wave", 17, "teal", "ARTWORK", -1)
				m.waves[n] = t
			end
			t.px, t.py = px, py
			t:ClearAllPoints()
			t:SetPoint("CENTER", m.over, "TOPLEFT", floor(px + 0.5), -floor(py + 0.5))
			J.paint(t, "teal", 0.9)
			t:SetShown(px > 8 and py > 8 and px < m.cw - 8 and py < m.ch - 8)
		end
	end
	for k = n + 1, #m.waves do m.waves[k]:Hide() end
	if ring and w then m:ring(w.sx or w.x, w.sy or w.y) end
end
local function rings(m)
	m.rings = {}
	for k = 1, 2 do
		local t = J.paint(J.art(m.over, "coinlit", "ARTWORK", 2), "teal")
		t:SetAlpha(0)                                  -- (seen only while it runs: the second one waits its turn unseen)
		t:SetSize(64, 64)
		t.run = K.anim(t, function(g)
			local a = g:CreateAnimation("Scale")
			a:SetDuration(0.9) a:SetStartDelay((k - 1) * 0.28) a:SetSmoothing("OUT")
			if a.SetScaleFrom then a:SetScaleFrom(0.2, 0.2) a:SetScaleTo(1.15, 1.15) end
			local f = g:CreateAnimation("Alpha")
			f:SetDuration(0.9) f:SetStartDelay((k - 1) * 0.28) f:SetFromAlpha(0.85) f:SetToAlpha(0)
			g:SetScript("OnFinished", function() t:Hide() end)
		end)
		t:Hide()
		m.rings[k] = t
	end
	function m:ring(x, y)
		if not J.moving() then return end
		local px, py = self:at(x, y)
		if px < 0 or py < 0 or px > self.cw or py > self.ch then return end
		for _, t in ipairs(self.rings) do
			t:ClearAllPoints()
			t:SetPoint("CENTER", self.over, "TOPLEFT", floor(px + 0.5), -floor(py + 0.5))
			t:Show()
			if not K.play(t.run) then t:Hide() end
		end
	end
end
-- The kit's map, made to sit on this page: its torn rim shaded like the paper round it (darker to the spine and to the outer
-- edge), so no frame shows.
local OUTER, SPINE, MID = 0.885, 0.82, 1
local function dress(m)
	m.mine, m.known, m.waves, m.pop, m.small, m.water = {}, {}, {}, false, false, false
	m.wasLog, m.wasBits, m.wasView, m.wasOnly, m.wasPool, m.wasNotes, m.wasLate, m.wasStood = false, false, false, false, false, false, false, false
	m.wasMap, m.allMine, m.allKnown = false, {}, {}
	rings(m)
end
local function large(m)                 -- the large map, on what this one shows
	local c = m.chart
	local k = c.span < 99
	B.unfold(m.zone, { x = k and c.x0 + c.span / 2, y = k and c.y0 + c.spanY / 2, span = k and max(40, c.span) or 100, only = m.wasOnly, pool = m.wasPool, water = m.water })
end
-- A small map that unfolds: a click, or the wheel over it (which is the map's then, not the page's)
local function opens(m, fn)
	m:EnableMouse(true)
	m:SetScript("OnEnter", function(self) J.paint(self.open.i, "ember") end)      -- (no box: it would lie over the map that opens, and jump up between two marks)
	m:SetScript("OnLeave", function(self) J.paint(self.open.i, "ink") end)
	m:SetScript("OnMouseUp", NR.timed(function(self, b) if b == "LeftButton" and self:IsMouseOver() then fn(self) end end))
	m:EnableMouseWheel(true)
	m:SetScript("OnMouseWheel", NR.timed(function(self, d) if d > 0 then fn(self) end end))
	m.open = CreateFrame("Frame", nil, m.over)
	m.open:SetSize(26, 26)
	m.open:SetPoint("TOPRIGHT", -8, -8)
	m.open:SetFrameLevel(m.over:GetFrameLevel() + 45)
	m.open.dot = J.art(m.open, "dot", "BACKGROUND")
	m.open.dot:SetPoint("CENTER")
	m.open.dot:SetSize(40, 40)
	m.open.i = J.icon(m.open, "glass", 20, "ink")
	m.open.i:SetPoint("CENTER")
end
local function mapOf(p, y, h)
	local m = J.map(p, p.w, h)
	m:SetPoint("TOP", 0, y)
	local l, r = p.side == "left" and OUTER or SPINE, p.side == "left" and SPINE or OUTER
	local part = m.rim.parts
	local function shade(i, a, b) part[i]:SetGradient("HORIZONTAL", CreateColor(a, a, a, 1), CreateColor(b, b, b, 1)) end
	shade(4, l, l) shade(6, r, r)
	shade(2, MID, MID) shade(8, MID, MID)
	for _, i in ipairs({ 1, 7 }) do shade(i, l, MID) end
	for _, i in ipairs({ 3, 9 }) do shade(i, MID, r) end
	dress(m)
	opens(m, large)
	return m
end

-- ---------------------------------------------------------------- the zone, left: its map and what you caught there
local function howHard(z, n)
	if not z.base then return "Nobody has written down what skill it takes here yet." end
	local c = W.chance(z, skill())
	if not c then return ("Nothing gets away here at %d skill."):format(z.safe) end
	if c >= 100 then return "Nothing gets away from you here." end
	if c <= 0 then      -- (your own catches know better)
		return n > 0 and ("Nothing gets away here at %d skill."):format(z.safe) or ("Nothing bites here below %d skill."):format(z.bite)
	end
	return ("%d casts in 100 land at your skill. At %d all do."):format(c, z.safe)
end
local SHARE = "Places close together share one mark. Come closer on the large map and they part."
local function switch(p, icon, key, ink, word)
	local b = CreateFrame("Button", nil, p)
	b:SetHeight(24)
	b.key, b.ink, b.hot, b.wide = key, ink, false, 0
	b.i = J.icon(b, icon, 18, ink)
	b.i:SetPoint("LEFT", 0, 0)
	b.t = J.text(b, "small", "ink")
	b.t:SetPoint("LEFT", 23, 0)
	b.t:SetText(word)
	b.n = J.text(b, "small", "faint")
	b.n:SetPoint("LEFT", b.t, "RIGHT", 6, 0)
	b.cut = J.line(b, "ink", 0.6)        -- struck out when it is off
	b.cut:SetPoint("LEFT", b.t, "LEFT", -2, -1)
	b.cut:SetPoint("RIGHT", b.t, "RIGHT", 2, -1)
	function b:set(n)
		local on = shown(self.key)
		self.on = on
		self.n:SetText(n)
		self.wide = 29 + ceil((self.t:GetStringWidth() or 30) + (self.n:GetStringWidth() or 8))
		self:SetWidth(self.wide)
		J.paint(self.i, self.hot and "ember" or on and self.ink or "faint", on and 1 or 0.6)
		J.ink(self.t, self.hot and "ember" or on and "ink" or "faint")
		self.cut:SetShown(not on)
	end
	b.count = 0
	b:SetScript("OnEnter", function(self) self.hot = true self:set(self.count) K.tip(self, shown(self.key) and "Hide them on the map" or "Show them on the map", SHARE, "ANCHOR_TOP") end)
	b:SetScript("OnLeave", function(self) self.hot = false self:set(self.count) J.tipEnds(self) end)
	b:SetScript("OnClick", NR.timed(function(self)
		local on = flip(self.key)
		J.sound("tick")
		p.m.pop = on
		B.redraw(true)
		K.tip(self, on and "Hide them on the map" or "Show them on the map", SHARE, "ANCHOR_TOP")
	end))
	return b
end
local function fit(fs, wide)            -- a long name is set smaller, never cut
	local t = J.TYPE.title
	local size = t[2]
	K.setFont(fs, fs.face or t[1], size)
	while size > 15 and (fs:GetStringWidth() or 0) > wide do size = size - 1 K.setFont(fs, fs.face or t[1], size) end
end
local function fitWord(fs, wide)        -- the same for a name that may take two lines: its longest word must fit
	local whole, long = fs:GetText() or "", ""
	for w in whole:gmatch("%S+") do if #w > #long then long = w end end
	fs:SetText(long) fit(fs, wide) fs:SetText(whole)
end
local function switches(p)
	return { switch(p, "catch", "yours", "ink", "Your spots"), switch(p, "school", "schools", "ink", "Schools"),
		switch(p, "wreck", "wrecks", "ink", "Wrecks"), switch(p, "quill", "notes", "ink", "Notes") }
end
local count = { 0, 0, 0, 0 }
local function counts(map)              -- how many places each switch stands for
	local P, notes = poolsOf(map), 0
	for _, n in ipairs(F.notes()) do if n.map == map and n.x then notes = notes + 1 end end
	count[1], count[2], count[3], count[4] = #deep(map).spots, P.schools, P.wrecks, notes
	return count, P
end
J.sea = { lay = lay, dress = dress, switches = switches, counts = counts, fit = fitWord, shore = shore, zoneName = zoneName, opens = opens }      -- (for the large map, Map.lua)
local PLATES = 7
local fresh = false                     -- something was just caught: a ring runs out from it
local function onlyThis(map, id)        -- the map shows where you caught this one, or everything again
	local s = pick(map)
	s.only = s.only ~= id and id or false
	J.sound("tick")
	local m = B.chapters.waters.made.left.map
	if m then m.m.pop = true end
	B.redraw(true)
end
local function mapBuild(p)
	p.all = J.link(p, "All waters", function() B.go("waters", "index") end, { icon = "back", size = 12, role = "label" })
	p.all:SetPoint("TOPLEFT", -4, 35)
	p.title = J.text(p, "title", "ink", "CENTER")
	p.title:SetPoint("TOP", 0, 2)
	p.note = J.text(p, "note", "soft", "CENTER")
	p.note:SetPoint("TOP", 0, -31)
	p.m = mapOf(p, -TOP + 2, 266)
	p.sw = switches(p)
	p.bare = J.text(p, "note", "faint", "CENTER")
	p.bare:SetPoint("TOP", 0, -329)
	p.hair = J.line(p, "soft", 0.3)
	p.hair:SetPoint("TOPLEFT", 0, -354)
	p.hair:SetPoint("RIGHT")
	p.sum = J.text(p, "body")
	p.sum:SetWordWrap(false)
	p.sum:SetPoint("TOPLEFT", 0, -364)
	p.day = J.text(p, "small", "faint", "RIGHT")
	p.day:SetPoint("TOPRIGHT", -2, -365)
	p.sum:SetPoint("RIGHT", p.day, "LEFT", -8, 0)
	p.pl, p.map = {}, false
	for k = 1, PLATES do
		local b = J.plate(p, 48)
		b:SetPoint("TOPLEFT", (k - 1) * 59 + (k > 3 and 1 or 0), -390)
		b.o = { caught = false, n = 0 }
		b.under = J.paint(J.art(b, "stroke"), "ember", 0.9)
		b.under:SetSize(40, 5)
		b.under:SetPoint("TOP", b, "BOTTOM", 0, -1)
		b.under:Hide()
		b.press = function(self) if self.o.caught then onlyThis(p.map, self.item) end end
		p.pl[k] = b
	end
	p.best = J.text(p, "small", "soft")
	p.best:SetWordWrap(false)
	p.best:SetPoint("TOPLEFT", 0, -452)
	p.best:SetPoint("RIGHT")
	p.go = J.leadLink(p)
	p.go:SetPoint("BOTTOMLEFT", 0, 4)
	p.pools = J.link(p, "Schools and wrecks", function(self) B.go("waters", "z" .. p.map .. "b") end, { icon = "school", size = 17 })
	p.pools:SetPoint("BOTTOMRIGHT", 0, 4)
end
-- what bites in a zone and was not caught there yet, for the faint prints: { id, ... }, and how many kinds in all
local kinds = {}
local function kindsOf(map)
	local t = kinds[map]
	if t then return t end
	t = {}
	local had = {}
	for _, water in ipairs({ "fresh", "sea" }) do
		for _, r in ipairs((W.bites(map, water))) do
			if not r.quest and not had[r.id] then had[r.id] = r t[#t + 1] = r end
		end
	end
	table.sort(t, function(a, b) if (a.pct or 0) ~= (b.pct or 0) then return (a.pct or 0) > (b.pct or 0) end return a.id < b.id end)
	kinds[map] = t
	return t
end
local function mapPaint(p, arg)
	local map = arg.map
	local z, h, s = W.zone(map), logOf(map), pick(map)
	if s.only and not h.of[s.only] then s.only = false end
	p.map = map
	p.title:SetText(z.name)
	p.note:SetText(howHard(z, h.n))
	p.m:show(map)
	lay(p.m, map, s.only)
	p.m.water = pickedWater(map) or false
	shore(p.m, pickedWater(map))
	if fresh then
		fresh = false
		local r = F.recent(1)[1]
		if r and r.map == map and r.x then p.m:ring(r.x, r.y) end
	end
	-- the switches: those that have something to show, spread evenly
	local c4, P = counts(map)
	for i, b in ipairs(p.sw) do b.count = c4[i] end
	local wide, on = 0, 0
	for _, b in ipairs(p.sw) do
		b:SetShown(b.count > 0)
		if b.count > 0 then b:set(b.count) wide, on = wide + b.wide, on + 1 end
	end
	p.bare:SetText(on == 0 and "Your spots will be marked on this map." or "")
	local gap = min(38, on > 1 and (p.w - wide) / (on - 1) or 0)
	local x = floor((p.w - wide - gap * (on - 1)) / 2)
	for _, b in ipairs(p.sw) do
		if b.count > 0 then
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", x, -325)
			x = floor(x + b.wide + gap)
		end
	end
	-- what you caught here
	local e = s.only and h.of[s.only]
	if e then p.sum:SetText(("%s %s, on %s"):format(NR.big(e.n), W.name(e.id) or "", J.count(e.spots, "spot")))
	elseif h.n > 0 then p.sum:SetText(("You caught %s here, on %s"):format(NR.big(h.n), J.count(#h.spots, "spot")))
	else p.sum:SetText("You have not fished here yet") end
	p.day:SetText(h.n > 0 and ("Last on %s"):format(J.when(h.last)) or "")
	local could, c = kindsOf(map), 1
	for k, b in ipairs(p.pl) do
		local i = h.items[k]
		local id = i and i.id
		while not id and could[c] do
			if not h.of[could[c].id] then id = could[c].id end
			c = c + 1
		end
		b:SetShown(id ~= nil)
		if id then
			b.o.caught, b.o.n = i ~= nil, i and i.n or 0
			b:set(id, b.o)
			b.about = i and ("%s of them here"):format(NR.big(i.n)) or "It bites here."
			b.does = i and (s.only == id and "Click: Show every spot again" or "Click: Show where on the map") or false
			b.under:SetShown(s.only == id)
			b:SetAlpha((not s.only or s.only == id) and 1 or 0.6)
		end
	end
	local best = e and e.best or h.best
	if best then
		p.best:SetText(("Your best spot%s: %s"):format(e and " for it" or "", best.at and best.at.name or z.name))
		p.go:to(map, best.x, best.y, best.at and best.at.name or z.name)
	else
		p.best:SetText("These bite here. What you catch is written over them.")
		p.go:to()
	end
	p.pools:SetShown(#P.places > 0)
end

-- ---------------------------------------------------------------- what bites, as rows
local TIME = { winter = "In winter", summer = "In summer", day = "By day", night = "At night" }
local function biteRow(p, k, y)
	local r = p.bite[k]
	if not r then
		r = J.itemRow(p, 26, 24)
		r.right:SetWidth(44)
		r.mine = J.text(r, "small", "soft", "RIGHT")
		r.mine:SetPoint("RIGHT", -56, 0)
		p.bite[k] = r
	end
	r:ClearAllPoints()
	r:SetPoint("TOPLEFT", 0, y - (k - 1) * 26)
	r:SetPoint("RIGHT")
	return r
end
-- bites(p, y, rows, list, n, map, of): what an open water or a pool gives, best first. n: the Forever catches it
-- stands on, of: how many of each you had out of this very water
local NONE = {}
local function bites(p, y, rows, list, n, map, of, press)
	of = of or NONE
	local h, on = map and logOf(map) or nil, 0
	for i = 1, #list do
		if on >= rows then break end
		local b = list[i]
		on = on + 1
		local r = biteRow(p, on, y)
		local now, mine = W.now(b.when), of[b.id]
		r:set(b.id, said(b.pct))
		local when = b.quest and "On a quest" or b.when and TIME[b.when] or nil
		r.mine:SetText(when and mine and ("%s, %s caught"):format(when, NR.big(mine)) or when or mine and ("%s caught"):format(NR.big(mine)) or "")
		r.name:SetPoint("RIGHT", r.mine, "LEFT", -8, 0)
		r:SetAlpha(now and 1 or 0.55)
		local when_, many = b.when and W.whenText(b.when) .. "." or nil, n and n > 0 and ("Counted from %s catches."):format(NR.big(n)) or nil
		r.about = when_ and many and when_ .. " " .. many or when_ or many or false
		r.press = press and h and h.of[b.id] and press or false
		r.does = r.press and "Click: Show where on the map" or false
		r:Show()
	end
	for k = on + 1, #p.bite do p.bite[k]:Hide() end
	return on
end

-- ---------------------------------------------------------------- the zone, right: its waters, and what bites
local function three(ids, list)         -- the fish you will mostly see there
	local n = 0
	for i = 1, #list do
		local r = list[i]
		local e = W.fish(r.id)
		if n < 3 and e and e.kind == "fish" and not r.quest and W.now(r.when) then n = n + 1 ids[n] = r.id end
	end
	for k = n + 1, 3 do ids[k] = nil end
end
local function waterTip(b, r)
	local w = r.spot and r.spot.water
	if not w then return end
	b.title(w.name)
	local c, town = W.chance(w, skill()), theirs(w)
	b.line(w.water == "sea" and "Sea water" or "Fresh water", "quiet")
	if town then b.line(("Inside a town of the %s."):format(town), "warn") end
	if c then b.pair("Casts that land, at your skill", ("%d in 100"):format(c)) end
	if w.safe then b.pair("Skill to land every fish", w.safe) if w.guess then b.line("My guess, from the zones round it.", "quiet") end
	else b.line("I don't know what skill it takes yet.", "quiet") end
	b.does("Click", "See what bites here")
end
local ruler                             -- measures a name before its row is set
local function waterRow(p, k, h, y, press)
	local r = J.waterRow(p, h)
	if not ruler then ruler = J.text(p, "body") ruler:Hide() end
	r:SetPoint("TOPLEFT", 0, y)
	r:SetPoint("RIGHT")
	r.d = { ids = {}, press = press, tip = waterTip, water = false }
	r.mark = J.paint(J.art(r, "stroke", "ARTWORK"), "ember", 0.9)      -- the one picked: a stroke of the pen before it
	r.mark:SetSize(20, 5)
	r.mark:SetRotation(math.pi / 2)
	r.mark:SetPoint("CENTER", r, "LEFT", -9, 0)
	r.mark:Hide()
	-- its shore is marked across the fold while the pointer is on it
	r.comes = function(self) local m = B.chapters.waters.made.left.map if m and m:IsVisible() and m.map == self.d.map then shore(m.m, self.d.water) end end
	r.goes = function(self) local m = B.chapters.waters.made.left.map if m and m:IsVisible() and m.map == self.d.map then shore(m.m, pickedWater(m.map)) end end
	p.row[k] = r
	return r
end
local wides = {}
local function nameWide(name)
	if not wides[name] then
		ruler:SetText(name)
		wides[name] = ceil(ruler:GetStringWidth() or 0) + 2
	end
	return wides[name]
end
local function setWater(r, w, h, at, on)
	local d, mine, town = r.d, h.water[w.key], theirs(w)
	local first = w == at and "You are here" or town and ("In a town of the %s"):format(town) or w.water == "sea" and "Sea water" or "Fresh water"
	d.water, d.map, d.name, d.x, d.y, d.chance = w, w.map, w.name, w.sx or w.x, w.sy or w.y, W.chance(w, skill())
	d.sub = mine and ("%s, %s caught"):format(first, NR.big(mine)) or first
	three(d.ids, W.bites(w))
	-- a long name is never cut: it takes the room of a fish or two
	local wide = nameWide(w.name)
	while #d.ids > 0 and wide > r:GetWidth() - 32 - 50 - #d.ids * 33 do d.ids[#d.ids] = nil end
	r:set(d)
	r.mark:SetShown(on)
	J.ink(r.right, d.chance == 0 and "faint" or "ink")
end
local function listBuild(p)
	p.title = J.text(p, "title", "ink", "CENTER")
	p.title:SetPoint("TOP", 0, 2)
	p.title:SetText("Waters")
	p.note = J.text(p, "label", "faint")
	p.note:SetPoint("BOTTOMLEFT", p, "TOPLEFT", 0, -TOP + 1)
	p.row, p.bite, p.map = {}, {}, false
	local function press(d)
		local s = pick(d.map)
		J.sound("tick")
		s.water = d.water.key
		B.redraw(true)
		local m = B.chapters.waters.made.left.map
		if m and m:IsVisible() and m.map == d.map then m.m:ring(d.x, d.y) end
	end
	for k = 1, FIRST do waterRow(p, k, 41, -TOP - (k - 1) * 42, press) end
	p.land = J.text(p, "label", "faint", "RIGHT")
	p.land:SetPoint("BOTTOMRIGHT", p, "TOPRIGHT", -2, -TOP + 1)
	p.land:SetText("Fish you land")
	p.hair = J.line(p, "soft", 0.3)
	p.kick = J.text(p, "label", "faint")
	p.kick:SetText("What bites here")
	p.of = J.text(p, "label", "faint", "RIGHT")
	p.name = J.text(p, "head")
	p.name:SetWordWrap(false)
	p.none = J.text(p, "note", "soft")
	p.none:SetWidth(p.w)
	p.go = J.leadLink(p)
	p.go:SetPoint("BOTTOMLEFT", 0, 4)
	p.more = J.link(p, "", function() B.go("waters", "z" .. p.map .. "c") end, { icon = "next", size = 14 })
	p.more:SetPoint("BOTTOMRIGHT", 0, 4)
	p.press = function(self) onlyThis(p.map, self.item) end
end
local function listPaint(p, arg)
	local map = arg.map
	local h, list, w = deep(map), watersOf(map), pickedWater(map)
	p.map = map
	local on = min(FIRST, #list)
	p.note:SetText(#list == 1 and "One water, and all of it worth a cast" or ("%d waters, pick one to see what bites"):format(#list))
	for k, r in ipairs(p.row) do
		r:SetShown(k <= on)
		if k <= on then setWater(r, list[k], h, list.at, list[k] == w) end
	end
	local y = -TOP - on * 42 - 7
	p.hair:ClearAllPoints()
	p.hair:SetPoint("TOPLEFT", 0, y)
	p.hair:SetPoint("RIGHT")
	p.name:SetPoint("TOPLEFT", 0, y - 10)
	p.name:SetPoint("RIGHT")
	p.name:SetText(w and w.name or "")
	p.kick:SetPoint("TOPLEFT", 0, y - 34)
	local rows = floor((p.h - 34 + y - 53) / 26)
	local what, n = NR, 0
	if w then what, n = W.bites(w) end
	p.of:SetPoint("TOPRIGHT", -2, y - 34)
	local shows = bites(p, y - 53, min(10, rows), what, n, map, w and h.ofWater[w.key], p.press)
	p.kick:SetText(#what > shows and ("What bites here, the first %d of %d"):format(shows, #what) or "What bites here")
	p.of:SetText(shows > 0 and "Chance" or "")
	p.none:SetPoint("TOPLEFT", 0, y - 60)
	p.none:SetText(#what == 0 and "I don't know what bites here yet. Cast a line and you will be the first." or "")
	if barred(w) then p.go:to() else p.go:to(map, w and (w.sx or w.x), w and (w.sy or w.y), w and w.name) end
	p.more:SetShown(#list > on)
	if #list > on then p.more:set(J.count(#list - on, "more water")) end
end

-- ---------------------------------------------------------------- behind it, left: the other waters, or schools and wrecks
local function moreBuild(p)
	p.back = J.link(p, "", function() B.go("waters", "z" .. p.map) end, { icon = "back", size = 12, role = "label" })
	p.back:SetPoint("TOPLEFT", -4, 35)
	p.title = J.text(p, "title", "ink", "CENTER")
	p.title:SetPoint("TOP", 0, 2)
	p.rule = J.rule(p, 250)
	p.rule:SetPoint("TOP", 0, -33)
	p.row, p.map = {}, false
	local function press(d)
		J.sound("tick")
		pick(d.map).more = d.water.key
		B.redraw(true)
	end
	for k = 1, MORE do waterRow(p, k, 42, -TOP - (k - 1) * 43, press) end
end
local function part(arg)                -- the waters this page of the rest shows: from, to
	local n = #watersOf(arg.map)
	local a = FIRST + (arg.part - 1) * MORE + 1
	return a, min(n, a + MORE - 1)
end
local function pickedMore(arg)
	local list, s = watersOf(arg.map), pick(arg.map)
	local a, b = part(arg)
	for i = a, b do if list[i].key == s.more then return list[i] end end
	return list[a]
end
local function morePaint(p, arg)
	local map = arg.map
	local h, list, w = deep(map), watersOf(map), pickedMore(arg)
	local a, b = part(arg)
	p.map = map
	p.back:set(zoneName(map))
	p.title:SetText("More waters")
	for k, r in ipairs(p.row) do
		local e = a + k - 1 <= b and list[a + k - 1] or nil
		r:SetShown(e ~= nil)
		if e then setWater(r, e, h, list.at, e == w) end
	end
end

local function pickedPool(map)
	local list, s = W.pools(map), pick(map)
	for _, e in ipairs(list) do if e.key == s.pool then return e end end
	return list[1]
end
local function poolTip(b, r)
	local e = r.spot and r.spot.pool
	if not e then return end
	b.title(e.name)
	b.pair("Holds", holds(e))
	b.pair("Fished out, it is back after", minutes(e.respawn[1], e.respawn[2]))
	if e.contest then b.line("Only while the fishing contest is on.", "quiet") end
	b.does("Click", "See where, and what it holds")
end
local function poolsBuild(p)
	p.back = J.link(p, "", function() B.go("waters", "z" .. p.map) end, { icon = "back", size = 12, role = "label" })
	p.back:SetPoint("TOPLEFT", -4, 35)
	p.title = J.text(p, "title", "ink", "CENTER")
	p.title:SetPoint("TOP", 0, 2)
	p.title:SetText("Schools and wrecks")
	p.note = J.text(p, "note", "soft", "CENTER")
	p.note:SetPoint("TOP", 0, -31)
	p.note:SetText("Cast right into them. Fished out, they come back.")
	p.row, p.map = {}, false
	local function press(d)
		J.sound("tick")
		pick(d.map).pool = d.pool.key
		local m = B.chapters.waters.made.right.near
		if m then m.m.pop = true end
		B.redraw(true)
	end
	for k = 1, 7 do
		local r = J.waterRow(p, 50)
		r:SetPoint("TOPLEFT", 0, -TOP - HEAD - (k - 1) * 52)
		r:SetPoint("RIGHT")
		r.d = { ids = {}, press = press, tip = poolTip, pool = false }
		r.mark = J.paint(J.art(r, "stroke", "ARTWORK"), "ember", 0.9)
		r.mark:SetSize(20, 5)
		r.mark:SetRotation(math.pi / 2)
		r.mark:SetPoint("CENTER", r, "LEFT", -9, 0)
		p.row[k] = r
	end
	p.n = J.text(p, "label", "faint", "RIGHT")
	p.n:SetPoint("BOTTOMRIGHT", p, "TOPRIGHT", -2, -TOP - 21)
	p.n:SetText("Caught")
	p.of = J.text(p, "label", "faint")
	p.of:SetPoint("BOTTOMLEFT", p, "TOPLEFT", 0, -TOP - 21)
	p.of:SetText("What comes up here")
	p.pic = J.paint(J.art(p, "scene-4"), "ink", 0.8)
end
local function poolsPaint(p, arg)
	local map = arg.map
	local h, list, on = deep(map), W.pools(map), pickedPool(map)
	p.map = map
	p.back:set(zoneName(map))
	for k, r in ipairs(p.row) do
		local e = list[k]
		r:SetShown(e ~= nil)
		if e then
			local d, mine = r.d, h.pool[e.key]
			d.pool, d.map, d.name, d.icon = e, map, e.name, e.kind == "wreck" and "wreck" or "school"
			-- (two wrecks of one name differ in the trunk that lies in them)
			local two = (list[k - 1] and list[k - 1].name == e.name or list[k + 1] and list[k + 1].name == e.name) and e.catch[1]
			d.sub = two and ("%s, %s"):format(J.count(#e.spots, "spot"), W.name(two.id) or "") or ("%s, back after %s"):format(J.count(#e.spots, "spot"), minutes(e.respawn[1], e.respawn[2]))
			d.right = mine and NR.big(mine) or " "
			for i = 1, 3 do d.ids[i] = e.catch[i] and e.catch[i].id end
			r:set(d)
			J.ink(r.name, r.over and "ember" or "teal")
			r.mark:SetShown(e == on)
		end
	end
	picture(p, TOP + HEAD + #list * 52, p.h)
end

-- ---------------------------------------------------------------- behind it, right: a close look at the one picked
local function nearBuild(p)
	p.title = J.text(p, "title", "ink", "CENTER")
	p.title.face = (p.title:GetFont())
	p.title:SetPoint("TOP", 0, 2)
	p.note = J.text(p, "note", "soft", "CENTER")
	p.note:SetPoint("TOP", 0, -31)
	p.m = mapOf(p, -TOP + 2, 230)
	p.kick = J.text(p, "label", "faint")
	p.kick:SetPoint("TOPLEFT", 0, -290)
	p.of = J.text(p, "label", "faint", "RIGHT")
	p.of:SetPoint("TOPRIGHT", -2, -290)
	p.bite, p.seen = {}, false
	p.none = J.text(p, "note", "soft")
	p.none:SetPoint("TOPLEFT", 0, -316)
	p.none:SetWidth(p.w)
	p.go = J.leadLink(p)
	p.go:SetPoint("BOTTOMLEFT", 0, 4)
end
local function nearestSpot(e)           -- the one closest to you, or the one most often met
	local map, x, y = standing()
	local best, how
	for _, s in ipairs(e.spots) do
		local d = map == e.map and x and (s.x - x) ^ 2 + (s.y - y) ^ 2 * 0.44 or -(s.seen or 1)
		if not how or d < how then best, how = s, d end
	end
	return best
end
-- the part of a zone a thing lies in, `room` times as wide as it is, and never so near that the map goes soft
local boxes = {}
local function closer(m, map, b, room)
	m:show(map)
	local z = W.zone(map)
	local tall = z and z.w and z.h / z.w or 0.667
	local span = max(34, min(100, max(b[3] - b[1], (b[4] - b[2]) * tall * m.cw / m.ch) * room))
	m.chart:view(map, (b[1] + b[3]) / 2, (b[2] + b[4]) / 2, span, m.cw, m.ch, 0.95, 0.82, 0.62)
	for _, t in ipairs(m.chart.tiles) do if t.SetDesaturated then t:SetDesaturated(true) end end
end
local function nearPaint(p, arg)
	local map = arg.map
	local list, n, name, x, y, of
	if arg.pools then
		local e = pickedPool(map)
		if not e then return end
		name, list, n = e.name, e.catch, 0
		p.note:SetText(e.contest and "Only while the fishing contest is on." or ("%s. Fished out, back after %s."):format(J.count(#e.spots, "spot"), minutes(e.respawn[1], e.respawn[2])))
		if not boxes[e] then              -- the corner of the map its places lie in
			local l, t, r, b = 100, 100, 0, 0
			for _, s in ipairs(e.spots) do l, t, r, b = min(l, s.x), min(t, s.y), max(r, s.x), max(b, s.y) end
			boxes[e] = { l, t, r, b }
		end
		closer(p.m, map, boxes[e], 1.35)
		shore(p.m, nil)
		lay(p.m, map, nil, e, true)
		p.kick:SetText(holds(e) and ("What it holds, %s catches each"):format(holds(e)) or "What it holds")
		of = deep(map).ofPool[e.key]
		local s = nearestSpot(e)
		if s then x, y = s.x, s.y end
	else
		local w = pickedMore(arg)
		if not w then return end
		local c = W.chance(w, skill())
		name, x, y = w.name, w.sx or w.x, w.sy or w.y
		list, n = W.bites(w)
		p.note:SetText(("%s water%s"):format(w.water == "sea" and "Sea" or "Fresh", not c and "." or c >= 100 and ", nothing gets away." or c > 0 and (", %d casts in 100 land."):format(c) or (", nothing bites below %d skill."):format(w.bite)))
		local m = p.m
		closer(m, map, w.box, 2.2)
		shore(m, w, p.seen and p.seen ~= w and p:IsVisible())
		lay(m, map, nil, nil, true)
		p.seen = w
		p.kick:SetText("What bites here")
		of = deep(map).ofWater[w.key]
	end
	p.title:SetText(name)
	fit(p.title, p.w)
	local shows = bites(p, -312, 6, list, n, map, of)
	p.of:SetText(shows > 0 and "Chance" or "")
	if not arg.pools and #list > shows then p.kick:SetText(("What bites here, the first %d of %d"):format(shows, #list)) end
	p.none:SetText(#list == 0 and "I don't know what bites here yet. Cast a line and you will be the first." or "")
	if not arg.pools and barred(pickedMore(arg)) then p.go:to() else p.go:to(map, x, y, name) end
end

-- ---------------------------------------------------------------- the spreads
-- Laid out anew only while the book is not open here: a first catch must not move the page you are reading.
local LAND = { K = "Kalimdor", E = "Eastern Kingdoms", Z = "Zephras Isle" }
local spreads, laid, hereNow
local function layout()
	local i = lists()
	local t = {}
	local nb, ng = max(1, ceil(#i.been / BEEN)), max(1, ceil(#i.go / GO))
	local b, g = 1, 1
	repeat
		local s = { arg = {} }
		s.name = "index" .. (#t > 0 and #t + 1 or "")
		if b <= nb then s.left, s.arg.left, b = "been", b, b + 1 else s.left, s.arg.left, g = "go", g, g + 1 end
		if g <= ng or b > nb then s.right, s.arg.right, g = "go", g, g + 1 else s.right, s.arg.right, b = "been", b, b + 1 end
		t[#t + 1] = s
	until b > nb and g > ng
	for _, map in ipairs(W.zones()) do
		local z = W.zone(map)
		local waters, pools = sizes(map)
		local head, level = LAND[z.land], z.city and "A city" or z.lo and ("Levels %d to %d"):format(z.lo, z.hi) or nil
		t[#t + 1] = { left = "map", right = "list", arg = { map = map }, name = "z" .. map, also = false, map = map, head = head, headRight = level }
		if pools > 0 then t[#t + 1] = { left = "pools", right = "near", arg = { map = map, pools = true }, name = "z" .. map .. "b", head = "", headRight = z.name } end
		for k = 1, ceil((waters - FIRST) / MORE) do
			t[#t + 1] = { left = "more", right = "near", arg = { map = map, part = k }, name = "z" .. map .. (k == 1 and "c" or "c" .. k), head = "", headRight = z.name }
		end
	end
	return t, i.turn
end
B.chapter("waters", {
	name = "Waters", icon = "wave", order = 2, tip = "Maps of every zone: what bites, and where you caught it",
	parts = function(n, list)
		local t, at, s = { { "All waters", "index" } }, here(), list[n]
		local map = s and s.arg.map
		if at and hasPage(at) then t[2] = { "Where you are", "z" .. at } end
		if map and map ~= at then t[#t + 1] = { W.zone(map).name, "z" .. map } end
		t.on = map and (map == at and 2 or #t) or 1
		return t
	end,
	spreads = function()
		if not spreads or laid ~= lists().turn and not B.isOpen("waters") then spreads, laid, hereNow = layout() end
		-- the zone you are in is found as "here"
		local at = here()
		if at ~= hereNow then
			hereNow = at
			for _, s in ipairs(spreads) do if s.map then s.also = s.map == at and "here" or false end end
		end
		return spreads
	end,
	sheets = {
		been = { build = beenBuild, paint = beenPaint },
		go = { build = goBuild, paint = goPaint },
		map = { build = mapBuild, paint = mapPaint },
		list = { build = listBuild, paint = listPaint },
		more = { build = moreBuild, paint = morePaint },
		pools = { build = poolsBuild, paint = poolsPaint },
		near = { build = nearBuild, paint = nearPaint },
	},
	catch = function() fresh = true end,
})
-- The first time you turn to the waters they open where you stand; after that, where you left them.
B.left = B.left or {}
B.left.waters = B.left.waters or "here"
local open = B.open
function B.open(key, page) return open(key, page or key == "waters" and B.left.waters or nil) end
