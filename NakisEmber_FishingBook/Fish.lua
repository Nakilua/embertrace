-- Fish: a collector's album, and a page for every catch. The album goes by the sections of W.kinds, five plates to a
-- row: a faded print until you catch it, full colour from then on. A plate opens that catch's own page: its portrait,
-- when and where you had it, where it bites and what is made of it. Some 180 spreads share the same few sheets, so
-- nothing is made for a single fish, and the list of spreads is built once.
local NR = _G.EmbertraceFishingHost
if not NR or not NR.kit then return end
local K, F = NR.kit, NR.fishing
local J = F.j
local B, W = J.book, J.know
local floor, ceil, max, min = math.floor, math.ceil, math.max, math.min

J.TYPE.mount = J.TYPE.mount or { J.TYPE.small[1], 13 }      -- the name under a plate
local PLATE, COL, ROW = 62, 85, 104                         -- a plate, and from one to the next: across, down
local LINE = 58                                             -- one row where the catches stand in a list
local ENGLISH = (GetLocale and GetLocale() or "enUS"):sub(1, 2) == "en"

local spreads                                               -- (further down: the list, and which spread a catch lies on)
local home, own = {}, {}

-- ---------------------------------------------------------------- names
local function nameOf(id)
	local s = W.name(id)
	if not s then J.want(id) end
	return s or "Something"
end
-- short enough for under a plate: "Raw" is said by all of them, on a page of coins so is "Copper Coin", and what is
-- in a flask can be seen
local function short(id)
	local s = nameOf(id)
	if not ENGLISH then return s end
	return (s:gsub("^Raw ", ""):gsub("^Recipe: ", ""):gsub("'s? %a+ Coin$", ""):gsub("^(%d+ Pound) ", "%1\n"):gsub("^(%a+) (%a+) Potion$", "%1\n%2"))
end
local function quality(id) local f = W.fish(id) return f and f.q or 1 end
local function openPage(self) if self.item and own[self.item] then B.go("fish", own[self.item]) end end

-- ---------------------------------------------------------------- what you have so far: counted once for every new catch
local sums, sumsAt = { kinds = 0, all = 0, of = {}, newest = false, rarest = false, stray = {} }, nil
-- how seldom one bites anywhere, in percent
local function seldom(id)
	local best
	for _, r in ipairs(W.where(id)) do if r.pct and (not best or r.pct > best) then best = r.pct end end
	return best or (quality(id) > 1 and 5 or 30)
end
local function tally()
	local s = F.store()
	if sumsAt == s.n and sums.items == s.items then return sums end
	sumsAt, sums.items = s.n, s.items
	sums.kinds, sums.all, sums.newest, sums.rarest = 0, 0, false, false
	for i = #sums.stray, 1, -1 do sums.stray[i] = nil end
	for _, k in ipairs(W.kinds) do sums.of[k.key] = 0 sums.all = sums.all + #W.album(k.key) end
	local late, rare, worth = -1, nil, 0
	for id, line in pairs(s.items) do
		local f = W.fish(id)
		if f then
			sums.kinds = sums.kinds + 1
			sums.of[f.kind] = (sums.of[f.kind] or 0) + 1
			local t = tonumber(line:match("^%d+,(%d+)")) or 0
			if t > late or t == late and id < sums.newest then late, sums.newest = t, id end
			local r, c = seldom(id), W.worth(id) or 0
			if f.kind ~= "odd" and quality(id) > 0 and (not rare or r < rare or r == rare and (c > worth or c == worth and id < sums.rarest)) then rare, worth, sums.rarest = r, c, id end
		else sums.stray[#sums.stray + 1] = id end
	end
	table.sort(sums.stray)
	sums.late = late
	return sums
end

-- ---------------------------------------------------------------- a new catch shines
-- The light runs over the plate once. The first of its kind comes up out of its faded print into colour with it.
local fresh = {}                                            -- [id] = "first" or "more": caught just now, not shown yet
local lights = {}
local SHINE, FIRST = 1.0, 1.7                               -- seconds
local function dark(s)
	s:SetScript("OnUpdate", nil)
	s.busy = false
	if s.first and s.plate.item == s.item then s.plate.pic:SetVertexColor(1, 1, 1, 1) end
	s:Hide()
end
local function shining(s, dt)
	s.at = s.at + min(dt or 0.016, 0.05)
	local p = s.at / s.dur
	if p >= 1 or s.plate.item ~= s.item or not s.plate:IsVisible() then return dark(s) end
	s.glow:SetAlpha(0.95 * math.sin(math.pi * p ^ 0.6))
	-- the light: a soft band from left to right, gone at both ends
	local w = s.w
	local q = max(0, min(1, (p - 0.08) / 0.62))
	local e = q * q * (3 - 2 * q)
	s.a:SetPoint("TOPLEFT", s, "TOPLEFT", floor(e * (w - 2 * s.half)), 0)
	local a = 0.75 * math.sin(math.pi * q)
	s.a:SetAlpha(a) s.b:SetAlpha(a)
	if s.first then
		local c = max(0, min(1, (p - 0.1) / 0.6))
		c = c * c * (3 - 2 * c)
		s.plate.pic:SetVertexColor(1, 1, 1, c)
		s.old:SetVertexColor(0.62, 0.5, 0.35, 0.55 * (1 - c))
	end
end
local function newLight()
	local s = CreateFrame("Frame", nil, B.win)
	s.old = s:CreateTexture(nil, "ARTWORK")
	s.old:SetAllPoints()
	s.old:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	s.old:SetDesaturated(true)
	s.glow = J.art(s, "platelit", "OVERLAY")
	s.glow:SetBlendMode("ADD")
	s.a, s.b = K.flat(s, "OVERLAY"), K.flat(s, "OVERLAY")
	local none, full = CreateColor(1, 0.93, 0.72, 0), CreateColor(1, 0.93, 0.72, 0.8)
	s.a:SetGradient("HORIZONTAL", none, full)
	s.b:SetGradient("HORIZONTAL", full, none)
	s.a:SetBlendMode("ADD") s.b:SetBlendMode("ADD")
	s.b:SetPoint("TOPLEFT", s.a, "TOPRIGHT")
	s.busy, s.at, s.dur, s.first, s.item, s.plate = false, 0, 1, false, false, false
	s:Hide()
	lights[#lights + 1] = s
	return s
end
local function shine(plate, first)
	if not J.moving() then return end
	local s
	for _, l in ipairs(lights) do if l.busy and l.plate == plate then s = l break end end
	if not s then for _, l in ipairs(lights) do if not l.busy then s = l break end end end
	s = s or newLight()
	s:SetParent(plate)
	s:SetFrameLevel(plate:GetFrameLevel() + 2)
	s:ClearAllPoints()
	s:SetAllPoints(plate.pic)
	local size = plate.size
	s.w = size * 0.73
	s.half = floor(s.w * 0.28)
	s.a:SetSize(s.half, s.w) s.b:SetSize(s.half, s.w)
	s.glow:ClearAllPoints()
	s.glow:SetPoint("CENTER", plate, "CENTER")
	s.glow:SetSize(size + 6, size + 6)
	s.busy, s.at, s.dur, s.first, s.item, s.plate = true, 0, first and FIRST or SHINE, first and true or false, plate.item, plate
	s.old:SetShown(s.first)
	if s.first then s.old:SetTexture(W.icon(plate.item)) end
	s:Show()
	shining(s, 0)
	s:SetScript("OnUpdate", NR.timed(shining))
end
-- after a plate was set: is this the one that just came out of the water?
local function maybe(plate) local how = plate.item and fresh[plate.item] if how then shine(plate, how == "first") end end
local function caught(items)
	for id in pairs(fresh) do fresh[id] = nil end
	local first = false
	for _, it in ipairs(items or {}) do
		local id, n = it[1], it[2] or 1
		fresh[id] = F.count(id) <= n and "first" or "more"
		first = first or fresh[id] == "first"
	end
	if first then J.sound("stamp") end
end

-- ---------------------------------------------------------------- the album: heads
local function headBuild(p)
	local h = {}
	h.t = J.text(p, "title", "ink", "CENTER")
	h.rule = J.rule(p, 250)
	h.line = J.text(p, "note", "soft", "CENTER")
	h.line:SetWidth(p.w)
	return h
end
-- `y`: how far down it begins; nil puts it away
local function headSet(h, kind, y)
	h.t:SetShown(kind and true or false) h.rule:SetShown(kind and true or false) h.line:SetShown(kind and true or false)
	if not kind then return end
	h.t:SetPoint("TOP", 0, -y)
	h.rule:SetPoint("TOP", 0, -y - 36)
	h.line:SetPoint("TOP", 0, -y - 60)
	h.t:SetText(kind.title)
	h.line:SetText(kind.blurb or "")
end

-- the first page of all begins with a picture, and across from it stands what you have so far
local function bestBuild(p, x)
	local b = {}
	b.p = J.plate(p, 54)
	b.p.size = 54
	b.p:SetPoint("TOPLEFT", x, -112)
	b.p.press, b.p.does = openPage, "Click to open its page"
	b.of = J.text(p, "label", "faint")
	b.of:SetPoint("TOPLEFT", x + 64, -114)
	b.t = J.text(p, "small")
	b.t:SetPoint("TOPLEFT", x + 64, -132)
	b.t:SetWidth(130)
	b.t:SetMaxLines(2)
	return b
end
local function bestSet(b, id, words)
	b.p:SetShown(id and true or false) b.of:SetShown(id and true or false) b.t:SetShown(id and true or false)
	if not id then return end
	b.p:set(id)
	b.of:SetText(words)
	b.t:SetText(short(id))
	J.ink(b.t, J.quality(quality(id)))
end
local function sumBuild(p)
	local s = {}
	s.n = J.text(p, "figBig", "ink", "CENTER")
	s.n:SetPoint("TOP", 0, -10)
	s.of = J.text(p, "label", "faint", "CENTER")
	s.of:SetPoint("TOP", 0, -52)
	s.how = J.text(p, "note", "soft", "CENTER")
	s.how:SetPoint("TOP", 0, -77)
	s.how:SetText("The grey ones still wait for you. Click any to see where it bites.")
	s.a, s.b = bestBuild(p, 4), bestBuild(p, 210)
	s.none = J.text(p, "note", "soft", "CENTER")
	s.none:SetPoint("TOP", 0, -92)
	s.none:SetWidth(p.w - 60)
	s.none:SetText("Every plate here waits for its first catch. Whatever takes your hook comes up in colour.")
	return s
end
local function sumSet(s, on)
	s.n:SetShown(on) s.of:SetShown(on)
	local t = on and tally()
	s.none:SetShown(on and t.kinds == 0)
	s.how:SetShown(on and t.kinds > 0)
	bestSet(s.a, t and t.rarest or nil, "Your rarest")
	bestSet(s.b, t and t.newest or nil, "Your newest")
	if not on then return end
	s.n:SetText(t.kinds > 0 and NR.big(t.kinds) or "None yet")
	s.of:SetText(("of %d kinds caught"):format(t.all))
	if t.newest then maybe(s.b.p) end
end

-- ---------------------------------------------------------------- the album: five plates to a row
-- A name in two lines at most, with air to its neighbours.
local WIDTHS = { COL - 11, COL - 2, COL + 14 }              -- (only a name with two long words may reach under its neighbours)
local function label(fs, s)
	fs:SetMaxLines(0)
	fs:SetText(s)
	for i = 1, #WIDTHS do
		fs:SetWidth(WIDTHS[i])
		if (fs:GetStringHeight() or 0) <= 2.6 * K.lineH(fs) then break end
	end
	fs:SetMaxLines(2)
end
local O = {}                                                -- (one table for every J.plate:set)
local function mount(p, i)
	local c = J.plate(p, PLATE)
	c.size, c.press, c.does = PLATE, openPage, "Click to open its page"
	c.name = J.text(p, "mount", "ink", "CENTER")
	c.name:SetPoint("TOP", c, "BOTTOM", 0, -4)
	c.said, c.from = false, false
	c.name:SetSpacing(-1)
	p.cell[i] = c
	return c
end
local function shelfBuild(p)
	p.cell = {}
	p.head = headBuild(p)
	p.pic = J.paint(J.art(p, "scene-6"), "ink", 0.8)
	p.pic:Hide()
	if p.side == "right" then p.sum = sumBuild(p) else p.sum = false end
end
local function picture(p, pic, y, w, a)
	p.pic:SetShown(pic and true or false)
	if not pic then return end
	p.pic:SetTexture(J.ART .. pic)
	p.pic:SetSize(w, w / 2)
	p.pic:SetPoint("TOP", 0, -y)
	J.paint(p.pic, "ink", a)
end
local function shelfPaint(p, arg, side)
	local s = arg[side]
	headSet(p.head, s.kind, s.pic == "head" and 118 or 0)
	if p.sum then sumSet(p.sum, s.sum and true or false) end
	if s.pic == "head" then picture(p, "scene-6", -6, 240, 0.85)
	elseif s.pic then picture(p, s.pic, p.h - 200, 380, 0.5)
	else picture(p, nil) end
	local ids = s.ids
	for i = 1, #ids do
		local c = p.cell[i] or mount(p, i)
		local id, col, row = ids[i], (i - 1) % 5, floor((i - 1) / 5)
		local n = F.count(id)
		O.caught, O.n = n > 0, n
		if c.from ~= s.top then c.from = s.top c:SetPoint("TOPLEFT", col * COL + 1, -(s.top + row) * ROW) end
		c:set(id, O)
		local f = W.fish(id)
		c.about = f and f.tip or false
		if c.said ~= id then label(c.name, short(id)) c.said = W.name(id) and id or false end
		J.ink(c.name, n > 0 and J.quality(quality(id)) or "soft")
		c:Show() c.name:Show()
		maybe(c)
	end
	for i = #ids + 1, #p.cell do p.cell[i]:Hide() p.cell[i].name:Hide() end
	if side == "right" then for id in pairs(fresh) do fresh[id] = nil end end
end

-- ---------------------------------------------------------------- the album: a list, for the sections with a story to each
local function insideSaid(id)
	local t = W.inside(id)
	if not t or not t[1] then return nil end
	local a, b = t[1].name or "Something", t[2] and t[2].name
	if ENGLISH then a, b = a:gsub("^Raw ", ""), b and b:gsub("^Raw ", "") end
	return b and ((#t > 2 or t.more) and "%s, %s and more" or "%s or %s"):format(a, b) or a
end
local function strayed(id)
	local first = F.first(id)
	local z = first and W.zone(first.map)
	return first and (z and ("First on %s in %s"):format(J.when(first.t), z.name) or "First on " .. J.when(first.t))
end
local function storyRow(p, i)
	local r = CreateFrame("Button", nil, p)
	r:SetHeight(LINE)
	r.hot = J.wash(r, "soft", 0.1)
	r.hot:Hide()
	r.plate = J.plate(r, 50)
	r.plate.size = 50
	r.plate:EnableMouse(false)
	r.plate:SetPoint("LEFT", 2, 0)
	r.t = J.text(r, "body")
	r.t:SetWordWrap(false)
	r.s = J.text(r, "small", "soft")
	r.s:SetMaxLines(2)
	r.s:SetSpacing(-1)
	r.item, r.about, r.does = false, false, "Click to open its page"
	r:SetScript("OnEnter", function(self) self.hot:Show() J.itemTip(self) end)
	r:SetScript("OnLeave", function(self) self.hot:Hide() J.itemEnds(self) end)
	r:SetScript("OnClick", NR.timed(function(self) if not J.itemClick(self) then openPage(self) end end))
	p.cell[i] = r
	return r
end
local function rollBuild(p)
	p.cell = {}
	p.head = headBuild(p)
	p.pic = J.paint(J.art(p, "scene-3"), "ink", 0.7)
	p.pic:Hide()
	p.last = J.text(p, "note", "soft", "CENTER")
	p.last:SetWidth(p.w - 80)
	p.last:Hide()
end
local function rollPaint(p, arg, side)
	local s = arg[side]
	headSet(p.head, s.kind, 0)
	picture(p, s.pic, 120, 380, 0.7)
	p.last:SetShown(s.last and true or false)
	if s.last then p.last:SetPoint("TOP", 0, -330) p.last:SetText(s.last) end
	local ids = s.ids
	for i = 1, #ids do
		local r = p.cell[i] or storyRow(p, i)
		local id = ids[i]
		local n = F.count(id)
		O.caught, O.n = n > 0, n
		r.item = id
		r:SetPoint("TOPLEFT", 0, -(s.top + i - 1) * LINE)
		r:SetPoint("RIGHT")
		r.plate:set(id, O)
		local f = W.fish(id)
		r.t:SetText(nameOf(id))
		J.ink(r.t, n > 0 and J.quality(quality(id)) or "soft")
		local said = insideSaid(id) or f and f.tip or not f and n > 0 and strayed(id) or ""
		r.s:SetText(said)
		J.ink(r.s, n > 0 and "soft" or "faint")
		-- one line under the name or two: the whole stands in the middle of the row
		local two = (r.s:GetStringWidth() or 0) > p.w - 66
		r.t:ClearAllPoints() r.s:ClearAllPoints()
		r.t:SetPoint("TOPLEFT", 64, said == "" and -19 or two and -2 or -10)
		r.t:SetPoint("RIGHT", -2, 0)
		r.s:SetPoint("TOPLEFT", 64, two and -20 or -29)
		r.s:SetWidth(p.w - 66)
		r:Show()
		maybe(r.plate)
	end
	for i = #ids + 1, #p.cell do p.cell[i]:Hide() end
	if side == "right" then for id in pairs(fresh) do fresh[id] = nil end end
end

-- ---------------------------------------------------------------- one catch: where you had it
-- The zones you caught it in, most first, each with its places. Read from the log's own lines: only those that name it.
local mine = { id = false, n = -1, list = {}, all = 0 }
local pinTip, pinGo
local function byMost(a, b) if a.n ~= b.n then return a.n > b.n end return (a.last or 0) > (b.last or 0) end
local function places(id)
	local s = F.store()
	if mine.id == id and mine.n == s.n and mine.at == s.at then return mine end
	mine.id, mine.n, mine.at, mine.all, mine.list = id, s.n, s.at, 0, {}
	local a, b = "," .. id .. ":", " " .. id .. ":"
	for map, lines in pairs(s.at) do
		local z
		for i = 1, #lines do
			local l = lines[i]
			local _, e = l:find(a, 1, true)
			if not e then _, e = l:find(b, 1, true) end
			if e then
				local x, y, _, _, _, last = strsplit(",", l)
				local n = tonumber(l:match("^%d+", e + 1)) or 0
				z = z or { map = map, n = 0, last = 0, spots = {} }
				z.n = z.n + n
				z.last = max(z.last, tonumber(last) or 0)
				z.spots[#z.spots + 1] = { x = (tonumber(x) or 0) / 10, y = (tonumber(y) or 0) / 10, n = n, last = tonumber(last) or 0 }
			end
		end
		if z then
			table.sort(z.spots, byMost)
			mine.list[#mine.list + 1] = z
			mine.all = mine.all + z.n
		end
	end
	table.sort(mine.list, byMost)
	return mine
end

-- ---------------------------------------------------------------- one catch: where it bites
local bite = { id = false, skill = -1, rows = {}, n = 0, more = 0 }
local function rodSkill() local s, _, bonus = F.skill() return max(1, (s or 0) + (bonus or 0)) end
local function poolSpot(p)                                  -- the place it comes up at that players met it at most
	local best
	for _, s in ipairs(p.spots) do if not best or s.seen > best.seen then best = s end end
	return best
end
local function byScore(a, b) if a.score ~= b.score then return a.score > b.score end return a.rank < b.rank end
local pool = {}                                             -- (rows, kept and used again)
local function waters(id, most)
	local skill, at0 = rodSkill(), C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player") or false
	local f = W.fish(id)
	local now = W.now(f and f.when)
	if bite.id == id and bite.skill == skill and bite.at == at0 and bite.now == now then return bite end
	bite.id, bite.skill, bite.at, bite.now = id, skill, at0, now
	local land = at0 and W.zone(at0) and W.zone(at0).land
	local all, rows = W.where(id), bite.rows
	for i = #rows, 1, -1 do rows[i] = nil end
	for i, r in ipairs(all) do
		local d = pool[i] or {}
		pool[i] = d
		local w, p = r.water, r.pool
		d.r, d.map, d.pct, d.rank = r, r.map, r.pct, i
		local z = W.zone(r.map)
		local from = max(w and w.bite or z and z.bite or 1, z and z.cast or 1)      -- the skill anything there takes your hook at
		d.chance = skill < from and 0 or W.chance(w or r.map, skill)
		d.name = w and w.name or p.name
		d.icon = w and "wave" or p.kind == "wreck" and "wreck" or "school"
		local at = w and (w.sx and w or nil) or p and poolSpot(p)
		if w then d.x, d.y = w.sx or w.x, w.sy or w.y else d.x, d.y = at and at.x, at and at.y end
		-- never the way into the other side's city or town
		if r.shut and (z.city or w and w.side) then d.x, d.y = nil, nil end
		d.sub = (z and z.name or "") .. (skill < from and ". Bites from " .. from .. " on" or r.shut and (w and w.side and (w.side == "A" and ". Alliance town" or ". Horde town") or z.side == "A" and ". Alliance land" or ". Horde land") or r.quest and ". Only on its quest" or p and p.contest and ". Only on Sundays" or not W.now(r.when) and ". Not biting now" or "")
		-- your side's first, then what lands in your bags soonest, and of two alike the nearer
		d.score = (r.pct or 1) * max(1, d.chance or 50) * (r.shut and 0.001 or 1) * (W.now(r.when) and 1 or 0.3) * (r.map == at0 and 1.4 or land and z.land ~= land and 0.7 or 1)
		rows[i] = d
	end
	table.sort(rows, byScore)
	-- one line to a zone and a name: the best of them
	local n = 0
	for i = 1, #rows do
		local d, had = rows[i], false
		for k = 1, n do if rows[k].map == d.map and rows[k].name == d.name then had = true break end end
		if not had then n = n + 1 rows[n], rows[i] = d, n < i and rows[n] or d end
	end
	bite.more = max(0, n - most)
	bite.n = min(n, most)
	return bite
end
local function waterTip(b, self)
	local d = self.spot
	if not d then return end
	local z = W.zone(d.map)
	b.title(d.name)
	b.line(z and z.name, "quiet")
	if d.pct then b.pair("Of what bites there", ("%s in 100"):format(d.pct < 1 and "less than 1" or d.pct), "quiet") end
	if d.chance then b.pair("You land", ("%d in 100"):format(d.chance), "quiet") end
	if d.r.when then b.line(W.whenText(d.r.when), "quiet") end
	if d.x then b.line(J.leading(d.map, d.x, d.y) and "Click: stop leading" or "Click: take me there", "hint") end
end

-- ---------------------------------------------------------------- one catch: its line, when nobody wrote one
local LOCKED = { [6354] = true, [6355] = true, [13875] = true, [13918] = true }
local SAID = {
	record = "One to show around before you sell it.",
	wreck = "Went down with a ship and is still shut.",
	full = "It swallowed something before it met you.",
	odd = "Somebody lost it, and the water kept it.",
	quest = "Bites only while you are on its quest.",
	contest = "Bites only while the contest is on.",
}
local function about(id, f)
	if not f then return "On no list, and you pulled it up all the same." end
	if f.wish then return f.wish end
	if f.tip then return f.tip end
	if LOCKED[id] then return "Locked. A rogue can open it for you." end
	if f.kind == "odd" and f.q == 0 then return "The water had no more use for it." end
	if SAID[f.kind] then return SAID[f.kind] end
	if f.pool and not f.water then return "Look for its schools. It never bites in open water." end
	if f.pool then return "Bites in open water, and far better in its schools." end
	return f.raw and "You can eat it raw, but it does you more good cooked." or "Bites in open water."
end
local NOTHING = {
	record = "Nothing is made of it. A vendor pays well for one this big.",
	coin = "Nothing is made of it. It is one for the collection.",
	quest = "It is for its quest and nothing else.",
	contest = "Nothing is made of it. It is all about the prize.",
}

-- ---------------------------------------------------------------- one catch, the left page: its portrait
-- The kit lays a strip of plain paper round a map. The page is darker toward its outside edge and the strip would
-- show there: the ragged edge is cut to begin where the print does, so nothing lies on the page but the map.
local function ragged(m)
	local e = m.rim
	if not (e and e.parts and m.edge) then return end
	local a, c = 8 / 256, 64 / 256
	local U = { a, c, 1 - c, 1 - a }
	for i, t in pairs(e.parts) do
		local col, row = (i - 1) % 3 + 1, floor((i - 1) / 3) + 1
		t:SetTexCoord(U[col], U[col + 1], U[row], U[row + 1])
	end
	m.edge:ClearAllPoints()
	m.edge:SetAllPoints(m.chart)
	e.size = 30
	e:place(0)
end
local FIGS = 6
local function portraitBuild(p)
	p.plate = J.plate(p, 104)
	p.plate.size = 104
	p.plate:SetPoint("TOP", 0, -16)
	p.name = J.text(p, "title", "ink", "CENTER")
	p.name:SetPoint("TOP", 0, -144)
	p.name:SetWordWrap(false)
	p.big = 0
	p.rule = J.rule(p, 250)
	p.rule:SetPoint("TOP", 0, -180)
	p.line = J.text(p, "note", "soft", "CENTER")
	p.line:SetPoint("TOP", 0, -205)
	p.line:SetWidth(p.w - 24)
	p.m = J.map(p, 238, 164)
	p.m:SetPoint("TOPLEFT", -6, -276)
	p.m.shore = {}
	ragged(p.m)
	J.sea.opens(p.m, function() if p.m.zone then B.unfold(p.m.zone, { only = p.item, water = p.m.water }) end end)
	p.m.water = false
	p.fig = {}
	for i = 1, FIGS do
		local g = {}
		g.t = J.text(p, "label", "faint")
		g.n = J.text(p, "body", "ink", "RIGHT")
		g.s = J.text(p, "small", "faint", "RIGHT")
		p.fig[i] = g
	end
	-- which zone the map shows: yours one after the other, when you had it in more than one
	p.zone = J.text(p, "small", "soft")
	p.zone:SetPoint("TOPLEFT", 2, -444)
	p.which = 1
	p.prev = J.mark(p, "back", 13, function() p.which = p.which - 1 p.turn() end, "The zone before")
	p.next = J.mark(p, "next", 13, function() p.which = p.which + 1 p.turn() end, "The next zone")
	p.next:SetPoint("TOPRIGHT", p, "TOPLEFT", 232, -442)
	p.prev:SetPoint("RIGHT", p.next, "LEFT", 2, 0)
	p.go = J.leadLink(p, "small")
	p.go:SetPoint("TOPLEFT", 0, -464)
	p.album = J.link(p, "Back to the album", function() B.go("fish", p.item and home[p.item] or 1) end, { icon = "back", size = 14, role = "small" })
	p.album:SetPoint("BOTTOMLEFT", 0, -6)
	p.item, p.drawn = false, false
	p.turn = function() p.drawn = false B.redraw(true) end
end
pinTip = function(b, self)
	local s = self.spot
	if not s then return end
	b.title(("You caught %s here"):format(NR.big(s.many)))
	b.line("Last on " .. J.when(s.last), "quiet")
	b.line(J.leading(self.map, s.x, s.y) and "Click: stop leading" or "Click: take me there", "hint")
end
pinGo = function(self) if self.spot then J.lead(self.map, self.spot.x, self.spot.y, self.place) end end
local P = { size = 16, ink = "ink", tip = false, fn = false, halo = true }      -- (one table for every pin)
-- places that lie on top of each other on so small a map are one mark
local function ownPins(m, z, name)
	local over = 11
	for i, s in ipairs(z.spots) do
		local x, y = m:at(s.x, s.y)
		s.px, s.py, s.many, s.under = x, y, s.n, false
		for k = 1, i - 1 do
			local o = z.spots[k]
			if not o.under and math.abs(o.px - x) < over and math.abs(o.py - y) < over then
				o.many, s.under = o.many + s.n, true
				o.last = max(o.last, s.last)
				break
			end
		end
	end
	P.ink, P.tip, P.fn, P.halo = "ink", pinTip, pinGo, true
	for _, s in ipairs(z.spots) do
		if not s.under then
			P.size = s.many * 3 >= z.n and 20 or 15
			local pin = m:pin("catch", s.x, s.y, P)
			if pin then pin.spot, pin.map, pin.place = s, z.map, name end
		end
	end
end
-- never caught: the best water for it, its shore drawn in small dots, or the places its schools come up
local function waterPins(m, d)
	local w, p = d.r.water, d.r.pool
	P.fn, P.halo = pinGo, true
	local n = 0
	if w then
		local dots = w.dots or {}
		for i = 1, min(#dots, 160), 2 do
			local x, y = m:at(dots[i], dots[i + 1])
			local crowd = false
			for k = 1, n do if math.abs(m.shore[k].x - x) < 5 and math.abs(m.shore[k].y - y) < 5 then crowd = true break end end
			if not crowd and x > 8 and y > 8 and x < m.cw - 8 and y < m.ch - 8 then
				n = n + 1
				local t = m.shore[n]
				if not t then
					t = J.paint(J.art(m.edge, "dot", "ARTWORK", 2), "ink", 0.9)
					t:SetSize(8, 8)
					m.shore[n] = t
				end
				t.x, t.y = x, y
				t:ClearAllPoints()
				t:SetPoint("CENTER", m.over, "TOPLEFT", floor(x + 0.5), -floor(y + 0.5))
				t:Show()
			end
		end
		P.size, P.ink, P.tip = 20, "ink", d.name
		local pin = m:pin("wave", d.x, d.y, P)
		if pin then pin.spot, pin.map, pin.place = d, d.map, d.name end
	elseif p then
		P.size, P.ink, P.tip = 15, "ink", d.name
		for i = 1, #p.spots do
			local s = p.spots[i]
			local x, y = m:at(s.x, s.y)
			local crowd = false
			for k = 1, m.used do local o = m.pins[k] if math.abs(o.px - x) < 12 and math.abs(o.py - y) < 12 then crowd = true break end end
			local pin = not crowd and m:pin(d.icon, s.x, s.y, P)
			if pin then pin.spot, pin.map, pin.place, pin.px, pin.py = s, d.map, d.name, x, y end
		end
	end
	return n
end
local function figure(p, i, label, value, sub)
	local g = p.fig[i]
	g.t:SetText(label) g.n:SetText(value) g.s:SetText(sub or "")
	return i + 1
end
local function fitName(p, s)
	p.name:SetText(s)
	-- the longest of them (a king's coin) are set a size smaller
	local file = J.TYPE.title[1]
	for _, size in ipairs({ 27, 23, 20, 17 }) do
		if p.big ~= size then
			p.big = size
			if p.latin == nil then p.latin = p.name:GetFont() end
			K.setFont(p.name, file, size)
		end
		if (p.name:GetStringWidth() or 0) <= p.w then break end
	end
end
local function portraitPaint(p, id)
	local f = W.fish(id)
	local n = F.count(id)
	local where = places(id)
	local zones = where.list
	if p.item ~= id then p.item, p.which, p.drawn = id, 1, false end
	if p.which > #zones then p.which = 1 elseif p.which < 1 then p.which = max(1, #zones) end
	O.caught, O.n = n > 0, 0
	p.plate:set(id, O)
	maybe(p.plate)
	local name = nameOf(id)
	if p.said ~= name then p.said = name fitName(p, name) end
	J.ink(p.name, J.quality(f and f.q))
	p.line:SetText(about(id, f))
	J.even(p.line, p.w - 24)

	-- the map: where you had the most of it, or the best water for it
	local z, d = zones[p.which], nil
	if not z then
		local b = waters(id, 5)
		for i = 1, b.n do if b.rows[i].x then d = b.rows[i] break end end
	end
	local map = z and z.map or d and d.map or nil
	local zone = map and W.zone(map)
	local called = zone and zone.name or map and NR.gathering and NR.gathering.zoneName and NR.gathering.zoneName(map) or ""
	p.m:SetShown(map and true or false)
	local key = map and ("%s:%d:%s:%s"):format(id, map, where.n, z and "m" or d.name) or false
	if map and p.drawn ~= key then
		p.drawn = key
		-- as near as its places allow: the whole of a zone on so small a map is a blur
		local x1, x2, y1, y2 = 100, 0, 100, 0
		local function take(x, y) x1, x2, y1, y2 = min(x1, x), max(x2, x), min(y1, y), max(y2, y) end
		if z then for _, s in ipairs(z.spots) do take(s.x, s.y) end
		else
			local w, pool = d.r.water, d.r.pool
			take(d.x, d.y)
			if w then for k = 1, #(w.dots or {}) - 1, 2 do take(w.dots[k], w.dots[k + 1]) end
			elseif pool then for _, s in ipairs(pool.spots) do take(s.x, s.y) end end
		end
		p.m:show(map, (x1 + x2) / 2, (y1 + y2) / 2, min(100, max(50, max(x2 - x1, y2 - y1) * 1.3)))
		p.m:clear()
		local shore = 0
		p.m.water = not z and d and d.r.water or false
		if z then ownPins(p.m, z, nameOf(id)) else shore = waterPins(p.m, d) end
		for i = shore + 1, #p.m.shore do p.m.shore[i]:Hide() end
		p.m:done()
	end
	p.zone:SetText(z and (#zones > 1 and ("%s of %s in %s"):format(NR.big(z.n), NR.big(where.all), called) or ("All of them in %s"):format(called))
		or d and ("Best in %s"):format(called) or "")
	p.prev:SetShown(#zones > 1) p.next:SetShown(#zones > 1)
	if z then p.go:to(z.map, z.spots[1].x, z.spots[1].y, called) elseif d then p.go:to(d.map, d.x, d.y, d.name) else p.go:to() end

	-- the figures: beside the map, or in the middle when there is none
	local i = figure(p, 1, "Caught", n > 0 and NR.big(n) or "Not yet")
	if n > 0 then
		local first = F.first(id)
		local at = first and first.map and W.zone(first.map)
		i = figure(p, i, "First", first and J.when(first.t) or "", at and at.name)
		i = figure(p, i, "Last", J.when(F.last(id)))
	end
	if f and f.when then i = figure(p, i, "Bites now", W.now(f.when) and "Yes" or "No") end
	local copper = W.worth(id)
	if copper and copper > 0 then
		i = figure(p, i, n > 0 and "Worth one" or "Worth", J.money(copper))
		if n > 1 then i = figure(p, i, "Worth all", J.money(copper * n)) end
	end
	local left, right, y = map and 250 or 110, map and p.w or p.w - 110, -284
	for k = 1, FIGS do
		local g = p.fig[k]
		local on = k < i
		g.t:SetShown(on) g.n:SetShown(on) g.s:SetShown(on)
		if on then
			g.t:SetPoint("TOPLEFT", left, y - 1)
			g.n:SetPoint("TOPRIGHT", p, "TOPLEFT", right, y)
			g.s:SetPoint("TOPRIGHT", p, "TOPLEFT", right, y - 18)
			y = y - (g.s:GetText() ~= "" and g.s:GetText() and 44 or 28)
		end
	end
end

-- ---------------------------------------------------------------- one catch, the right page: where it bites, what it makes
local function recipeTip(b, self)
	local r = self.r
	if not r then return end
	local names = nameOf(self.of)
	b.pair("Takes", r.takes > 1 and ("%d %s"):format(r.takes, names) or names, "quiet")
	for _, w in ipairs(r.with) do b.pair(" ", ("%d %s"):format(w.n, w.name or "Something"), "quiet") end
	if r.craft then b.pair(r.craft, ("%d"):format(r.opens or 1), "quiet") end
	b.line(r.learn, "quiet")
	if self.st > 1 and r.map and r.x then b.line(J.leading(r.map, r.x, r.y) and "Click: stop leading" or "Click: take me there", "hint") end
end
local function madeRow(p, i)
	local r = CreateFrame("Button", nil, p)
	r:SetHeight(44)
	r.hot = J.wash(r, "soft", 0.1)
	r.hot:Hide()
	r.plate = J.plate(r, 36)
	r.plate:EnableMouse(false)
	r.plate:SetPoint("LEFT", 0, 0)
	r.right = J.text(r, "fig", "ink", "RIGHT")
	r.right:SetPoint("RIGHT", -2, 0)
	r.t = J.text(r, "body")
	r.t:SetWordWrap(false)
	r.t:SetPoint("BOTTOMLEFT", r, "LEFT", 46, -1)
	r.t:SetPoint("RIGHT", r.right, "LEFT", -8, 0)
	r.s = J.text(r, "small", "soft")
	r.s:SetWordWrap(false)
	r.s:SetPoint("TOPLEFT", r, "LEFT", 46, -1)
	r.s:SetPoint("RIGHT", r.right, "LEFT", -8, 0)
	r.r, r.item, r.of, r.st = false, false, false, 1
	r:SetScript("OnEnter", function(self)
		self.hot:Show()
		if self.item then NR.tips.item(self, "item:" .. self.item, recipeTip, "ANCHOR_RIGHT") else NR.tips.box(self, recipeTip, "ANCHOR_RIGHT") end
	end)
	r:SetScript("OnLeave", function(self) self.hot:Hide() J.tipEnds(self) end)
	r:SetScript("OnClick", NR.timed(function(self)
		local m = self.r
		if not J.itemClick(self) and m and self.st > 1 and m.map and m.x then J.lead(m.map, m.x, m.y, m.name) end
	end))
	p.made[i] = r
	return r
end
local function bitesBuild(p)
	p.h1 = J.text(p, "head")
	p.h1:SetPoint("TOPLEFT", 0, 0)
	p.h1:SetText("Where it bites")
	p.c1 = J.text(p, "label", "faint", "RIGHT")
	p.c1:SetPoint("TOPRIGHT", -78, -4)
	p.c1:SetText("Bites")
	p.c2 = J.text(p, "label", "faint", "RIGHT")
	p.c2:SetPoint("TOPRIGHT", -2, -4)
	p.c2:SetText("You land")
	p.row = {}
	for i = 1, 5 do
		local r = J.waterRow(p, 46)
		r:SetPoint("TOPLEFT", 0, -26 - (i - 1) * 47)
		r:SetPoint("RIGHT")
		r.share = J.text(r, "fig", "ink", "RIGHT")
		r.share:SetPoint("RIGHT", -78, 0)
		r.d = { tip = waterTip, ids = {} }
		p.row[i] = r
	end
	p.none = J.text(p, "note", "soft")
	p.none:SetPoint("TOPLEFT", 0, -32)
	p.none:SetWidth(p.w)
	p.h2 = J.text(p, "head")
	p.sells = J.text(p, "label", "faint", "RIGHT")
	p.made, p.held = {}, {}
	p.kind = J.text(p, "note", "soft")
	p.kind:SetWidth(p.w)
	p.rest = J.text(p, "small", "faint")
	p.pic = J.paint(J.art(p, "scene-6"), "ink", 0.5)
	p.pic:SetPoint("BOTTOM", 0, 6)
	p.item = false
end
local SCENE = { wreck = "scene-4", record = "scene-2", full = "scene-2", coin = "scene-2", contest = "scene-3" }
local function percent(v) return not v and "" or v < 1 and "<1%" or ("%d%%"):format(floor(v + 0.5)) end

-- your rank in a craft, nil when you have not got it
local function rankIn(line)
	if line == 356 then return (F.skill()) end
	if not (GetProfessions and GetProfessionInfo) then return nil end
	for i = 1, 6 do                          -- (First Aid is the sixth)
		local at = select(i, GetProfessions())
		if at then
			local _, _, rank, _, _, _, l = GetProfessionInfo(at)
			if l == line then return rank or 0 end
		end
	end
end
-- 1 you can make it now, 2 you could learn it now, 3 later, 4 somebody else's craft
local function stateOf(r)
	local rank = rankIn(r.skill)
	if not rank then return 4 end
	if rank < (r.opens or 1) then return 3 end
	return (r.how == "s" or NR.prof and NR.prof.known and NR.prof.known(r.skill, r.spell)) and 1 or r.how == "u" and 3 or 2
end
local order, state = {}, {}
local function byState(a, b)
	if state[a] ~= state[b] then return state[a] < state[b] end
	if a.opens ~= b.opens then return (a.opens or 0) < (b.opens or 0) end
	return (a.spell or 0) < (b.spell or 0)
end
local INKS = { "ink", "ink", "soft", "faint" }
local function part(w, counted) return (w.n > 1 or counted) and ("%d %s"):format(w.n, w.name or "Something") or w.name or "Something" end
local function madeSaid(r, st, fs, room)
	local first = st == 1 and (r.skill == 185 and "You can cook this now" or "You can make this now")
		or st == 2 and ("%s %d. You can learn it now"):format(r.craft or "", r.opens or 1)
		or st == 3 and ("Opens at %s %d"):format(r.craft or "", r.opens or 1) or ("%s %d"):format(r.craft or "", r.opens or 1)
	local n = #r.with
	if r.how == "u" and st ~= 1 then fs:SetText(("%s %d. Nobody teaches it yet"):format(r.craft or "", r.opens or 1)) return end
	if n == 0 and r.takes == 1 then fs:SetText(first) return end
	local lead = r.takes == 1 and "With " or n == 0 and "Takes " .. r.takes or ("Takes %d and "):format(r.takes)
	-- named when there is room for it, else only how many: the hover has them all
	if n < 3 then
		local a, b = r.with[1], r.with[2]
		fs:SetText(("%s. %s%s%s"):format(first, lead, a and part(a, r.takes > 1) or "", b and " and " .. part(b, r.takes > 1) or ""))
		if (fs:GetStringWidth() or 0) <= room then return end
	end
	fs:SetText(("%s. %s%s"):format(first, lead, n == 1 and "one other thing" or n .. " other things"))
	if (fs:GetStringWidth() or 0) > room then fs:SetText(first) end
end
local function bitesPaint(p, id)
	p.item = id
	local f = W.fish(id)
	local box = W.inside(id)
	if box and not box[1] then box = nil end
	local list, all = W.recipes(id)
	local b = waters(id, 5)
	for i, r in ipairs(p.row) do
		local w = i <= b.n and b.rows[i] or nil
		r:SetShown(w ~= nil)
		if w then
			local d = r.d
			d.map, d.x, d.y, d.name, d.sub, d.icon, d.chance, d.pct, d.r = w.map, w.x, w.y, w.name, w.sub, w.icon, w.chance, w.pct, w.r
			r:set(d)
			r.share:SetText(percent(w.pct))
			r.name:SetPoint("RIGHT", r, "RIGHT", -114, 0)
			r.sub:SetPoint("RIGHT", r, "RIGHT", -114, 0)
		end
	end
	p.c1:SetShown(b.n > 0) p.c2:SetShown(b.n > 0)
	p.none:SetText(b.n > 0 and "" or f and f.fountain and "In the fountain of Dalaran, and nowhere else." or "I don't know where this one bites yet.")

	-- under the waters: what is made of it, or what lies in it
	local y = -26 - max(1, b.n) * 47 - 24
	p.h2:SetPoint("TOPLEFT", 0, y)
	p.sells:SetPoint("TOPRIGHT", -2, y - 4)
	y = y - 28
	local rows, held, rest = 0, 0, ""
	if box then
		p.h2:SetText("What can be in it")
		p.sells:SetText(box.worth and box.worth > 0 and "About " .. J.money(box.worth) or "")
		held = min(#box, floor((p.h - 18 + y) / 31))
		for i = 1, held do
			local r = p.held[i]
			if not r then
				r = J.itemRow(p, 30, 26)
				r:SetPoint("RIGHT")
				p.held[i] = r
			end
			local e = box[i]
			O.caught, O.n = true, 0
			r:SetPoint("TOPLEFT", 0, y - (i - 1) * 31)
			r:set(e.id, e.pct and percent(e.pct) or e.seen and J.count(e.seen, "time") or "", nil, O)
			r:Show()
		end
		local more = #box - held + (box.more or 0)
		rest = more > 0 and ("And %s more now and then"):format(J.count(more, "thing")) or ""
		y = y - held * 31
	elseif #list > 0 then
		p.h2:SetText("What it makes")
		p.sells:SetText("Sells for")
		for i = #order, 1, -1 do order[i] = nil end
		for i, r in ipairs(list) do order[i] = r state[r] = stateOf(r) end
		table.sort(order, byState)
		local yours = 0
		for _, r in ipairs(order) do if state[r] < 4 then yours = yours + 1 end end
		rows = min(#order, max(yours, 5), floor((p.h + y) / 46))
		if rows < all then rows = min(rows, floor((p.h - 18 + y) / 46)) end
		for i = 1, rows do
			local r = p.made[i] or madeRow(p, i)
			local m = order[i]
			local st = state[m]
			r.r, r.item, r.of, r.st = m, m.makes or false, id, st
			r:SetPoint("TOPLEFT", 0, y - (i - 1) * 46)
			r:SetPoint("RIGHT")
			O.caught, O.n = true, m.n
			r.plate:set(m.makes, O)
			r.plate:SetAlpha(st == 4 and 0.62 or 1)
			r.t:SetText((m.n > 1 and m.n .. " " or "") .. (m.makesName or m.name))
			J.ink(r.t, INKS[st])
			local copper = m.makes and W.worth(m.makes)
			r.right:SetText(copper and J.money(copper * m.n) or "")
			J.ink(r.right, INKS[st])
			madeSaid(m, st, r.s, p.w - 60 - ceil(r.right:GetStringWidth() or 0))
			J.ink(r.s, st == 1 and "green" or st == 4 and "faint" or "soft")
			r:Show()
		end
		rest = all > rows and ("And %d more"):format(all - rows) or ""
		y = y - rows * 46
	else
		p.h2:SetText("What it is good for")
		p.sells:SetText("")
	end
	p.kind:SetText(rows + held > 0 and "" or f and (NOTHING[f.kind] or f.q == 0 and "Nothing is made of it. A vendor takes it off your hands.") or "Nothing I know of is made of it.")
	p.kind:SetPoint("TOPLEFT", 0, y - 4)
	p.rest:SetText(rest)
	p.rest:SetPoint("TOPLEFT", 0, y - 4)
	-- a page that ends early ends with a picture, as in the old books
	local free = p.h + y - (rest ~= "" and 20 or 0) - (rows + held == 0 and 40 or 0)
	local pic = free > 205 and (f and SCENE[f.kind] or b.n > 0 and b.rows[1].r.water and b.rows[1].r.water.water == "sea" and "scene-3" or "scene-2") or nil
	p.pic:SetShown(pic ~= nil)
	if pic then
		p.pic:SetTexture(J.ART .. pic)
		local wide = free > 250 and 380 or 330
		p.pic:SetSize(wide, wide / 2)
	end
	for i = rows + 1, #p.made do p.made[i]:Hide() end
	for i = held + 1, #p.held do p.held[i]:Hide() end
	for k in pairs(fresh) do fresh[k] = nil end
end

-- ---------------------------------------------------------------- the spreads
-- What stands on which page. A page of plates holds five rows, a page of a list eight; the head of a section is as
-- high as one row of plates (two of the list), so the rows of the two pages always lie in one line.
local MORE = { key = "more", title = "Also from the water", blurb = "On no list, and you pulled them up all the same." }
local TAIL = { wreck = "scene-8", odd = "scene-2", more = "scene-3" }
local heads, strays = {}, 0                                 -- the album's spreads, whose count stands at their head
local function cut(ids, a, b) local t = {} for i = a, min(b, #ids) do t[#t + 1] = ids[i] end return t end
local function lay(kind, sheet, arg)
	local n = 1
	for _, s in ipairs(heads) do if s.kind == kind then n = n + 1 end end
	local s = { left = sheet, right = sheet, arg = arg, name = "k" .. kind.key .. (n > 1 and n or ""), kind = kind, head = "The album", headRight = "" }
	spreads[#spreads + 1], heads[#heads + 1] = s, s
	for _, side in ipairs({ "left", "right" }) do for _, id in ipairs(arg[side].ids) do home[id] = s.name end end
	return s
end
local function layShelf(kind, ids, first)
	local at, n = 1, #ids
	while at <= n do
		local begins = at == 1
		local top = begins and (first and 2 or 1) or 0        -- rows the head takes, on the first spread on both pages
		local roomL, roomR = 5 - top, 5 - (begins and first and 2 or 0)
		local rows = ceil((n - at + 1) / 5)
		local l = min(roomL, max(ceil(rows / 2), rows - roomR))
		local r = min(roomR, rows - l)
		lay(kind, "shelf", {
			left = { kind = begins and kind or false, ids = cut(ids, at, at + l * 5 - 1), top = top, pic = begins and first and "head" or false },
			right = { kind = false, ids = cut(ids, at + l * 5, at + (l + r) * 5 - 1), top = begins and first and 2 or 0, sum = begins and first, pic = r <= 2 and TAIL[kind.key] or false },
		})
		at = at + (l + r) * 5
	end
end
local function build()
	spreads, heads, home, own = {}, {}, {}, {}
	local t = tally()
	strays = #t.stray
	local kinds, waits = {}, nil
	for i, k in ipairs(W.kinds) do kinds[i] = k end
	if strays > 0 then kinds[#kinds + 1] = MORE end
	local function ids(k) return k == MORE and cut(t.stray, 1, strays) or W.album(k.key) end
	local i = 1
	while i <= #kinds do
		local k, a = kinds[i], ids(kinds[i])
		local nextOne = kinds[i + 1]
		if #a > 15 or i == 1 then layShelf(k, a, i == 1)
		elseif #a > 0 then
			-- few, and each with something to say: a list. Two short sections share a spread
			local b = nextOne and ids(nextOne)
			if #a <= 7 and b and #b > 0 and #b <= 7 then
				local s = lay(k, "roll", { left = { kind = k, ids = a, top = 2 }, right = { kind = nextOne, ids = b, top = 2 } })
				s.also = "k" .. nextOne.key
				s.two = nextOne
				i = i + 1
			else
				local r = cut(a, 8, 15)
				lay(k, "roll", { left = { kind = k, ids = cut(a, 1, 7), top = 2 }, right = { kind = false, ids = r, top = 0,
					pic = #r == 0 and (TAIL[k.key] or "scene-6") or false, last = #r == 0 and "There is always something else down there." or false } })
			end
		end
		i = i + 1
	end
	local function page(id, k, at)
		own[id] = "f" .. id
		spreads[#spreads + 1] = { left = "portrait", right = "bites", arg = id, name = own[id], head = k.title, headRight = "No. " .. at }
	end
	for _, k in ipairs(kinds) do for n, id in ipairs(ids(k)) do page(id, k, n) end end
end
local headsAt
local function countOf(k, t) return k == MORE and J.count(strays, "kind") or ("%d of %d caught"):format(t.of[k.key] or 0, #W.album(k.key)) end
-- the sections by short names; a fish's own page belongs to the section it stands in
local SHORT = { wreck = "Chests", record = "Records", full = "Clams", odd = "Odd", coin = "Coins", quest = "Quests", contest = "Contest", more = "More" }
local function parts(n, list)
	local t, on = {}, 1
	local function add(k, s) t[#t + 1] = { SHORT[k.key] or k.title, s.name } if list[n].kind == k or list[n].head == k.title then on = #t end end
	for _, s in ipairs(heads) do
		if not t[#t] or s.kind.title ~= t.last then add(s.kind, s) t.last = s.kind.title end
		if s.two then add(s.two, s) t.last = s.two.title end
	end
	t.on = on
	return t
end
-- how far in its section a spread lies, and how long that is: the album's spreads count by themselves, and so do the fish's own pages
local function within(n, list)
	local s = list[n]
	local function same(o) return o and o.kind == s.kind and (o.kind or o.head == s.head) end
	local a, b = n, n
	while same(list[a - 1]) do a = a - 1 end
	while same(list[b + 1]) do b = b + 1 end
	return n - a + 1, b - a + 1
end
J.album = function() local t = tally() return t.kinds, t.all end
B.chapter("fish", {
	name = "Fish", icon = "catch", order = 3, tip = "Everything you can catch, and where it bites",
	parts = parts, within = within,
	spreads = function()
		local t = tally()
		-- (a stray new to the album gets its page the next time the book is opened here: pages never move under your eyes)
		if not spreads or #t.stray ~= strays and not B.isOpen("fish") then build() headsAt = nil end
		if headsAt ~= sumsAt then
			headsAt = sumsAt
			for _, s in ipairs(heads) do
				s.headRight = countOf(s.two or s.kind, t)
				if s.two then s.head = countOf(s.kind, t) end
			end
		end
		return spreads
	end,
	sheets = {
		shelf = { build = shelfBuild, paint = shelfPaint },
		roll = { build = rollBuild, paint = rollPaint },
		portrait = { build = portraitBuild, paint = portraitPaint },
		bites = { build = bitesBuild, paint = bitesPaint },
	},
	catch = caught,
})
