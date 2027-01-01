-- The large map: a click on any map of the Waters (or the wheel over it) unfolds the zone over both pages. The wheel comes
-- closer to what is under the pointer, a drag moves it, and the marks keep one small size, so places that shared a mark
-- come apart. Beside it stand the switches and what the marks mean. It belongs to the page it was opened from: turn the
-- page, pick a tab or shut the book, and it is folded away, and its pictures let go.
local NR = _G.EmbertraceFishingHost
if not NR or not NR.kit then return end
local K, F = NR.kit, NR.fishing
local J = F.j
local B, W, S = J.book, J.know, J.sea
local max, min, floor = math.max, math.min, math.floor

local WIDE, TALL, LEFT, HEAD = 750, 504, 42, 56            -- (6 of it to each side are its rim: 738 by 492, a zone) the map on the sheet: two pages, 996 by 624
local SIDE, COL = LEFT + WIDE + 18, 142                     -- the column beside it
local STEP, NEAREST = 1.3, 33                               -- one notch of the wheel; the least of a zone it shows, in percent (nearer, the game's map is a blur)
local FADE = 0.16                                           -- seconds it takes to come and to go
local sheet, paint
local at = { map = false, cx = 50, cy = 50, span = 100, only = false, pool = false, water = false }

local function view()
	local m, c = sheet.m, sheet.m.chart
	local had = m.none:IsShown()
	local ok = c:view(at.map, at.cx, at.cy, at.span, m.cw, m.ch, 0.95, 0.82, 0.62)
	for _, t in ipairs(c.tiles) do if t.SetDesaturated then t:SetDesaturated(true) end end
	at.cx, at.cy, at.span = c.x0 + c.span / 2, c.y0 + c.spanY / 2, c.span      -- what the chart made of it: it never leaves the zone
	if had == ok then m.none:SetShown(not ok) end
	S.lay(m, at.map, at.only, at.pool or nil)
	S.shore(m, at.water or nil)
	local y, one = sheet.keyY, at.only or at.pool             -- one thing only: no switches, so its marks are named here
	local has = { catch = #m.mine > 0, school = false, wreck = false }
	for _, k in ipairs(m.known) do has[k.mark] = true end
	for _, k in ipairs(sheet.keys) do
		local on = one and has[k.mark] or false
		k:SetShown(on) k.t:SetShown(on)
		if on then k:SetPoint("TOPLEFT", SIDE, y) y = y - 28 end
	end
	sheet.all:SetShown(at.span < 99)
	sheet.how:SetShown(at.span >= 99)
end
local function pointer()                                    -- where the mouse is on the map, in the map's own units
	local x, y = GetCursorPosition()
	local c = sheet.m.chart
	local s = c:GetEffectiveScale()
	return x / s - (c:GetLeft() or 0), (c:GetTop() or 0) - y / s
end
local function zoom(d)
	if not sheet.open then return end
	local c = sheet.m.chart
	local span = max(NEAREST, min(100, d > 0 and at.span / STEP or at.span * STEP))
	if span == at.span then return end
	local px, py = pointer()
	px, py = max(0, min(sheet.m.cw, px)), max(0, min(sheet.m.ch, py))
	local x, y = c:at(px, py)                                 -- what lies under the mouse stays under it
	local k = span / at.span
	at.cx, at.cy, at.span = x + (at.cx - x) * k, y + (at.cy - y) * k, span
	NR.tips.hide()
	view()
end
local function drop() if sheet.drag then sheet.drag = false sheet.m:SetScript("OnUpdate", nil) end end
local function dragging()
	if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then return drop() end
	local px, py = pointer()
	local dx, dy = px - sheet.px, py - sheet.py
	if dx * dx + dy * dy < 1 then return end
	sheet.px, sheet.py = px, py
	at.cx, at.cy = at.cx - dx / sheet.m.chart.ux, at.cy - dy / sheet.m.chart.uy
	view()
end

local function build()
	local win = B.win
	local s = CreateFrame("Frame", nil, win)
	sheet = s
	s:SetPoint("CENTER")
	s:SetSize(B.PW * 2, B.PH)
	s:SetFrameLevel(win:GetFrameLevel() + 100)                -- (over the pages, every mark on their maps, and the ribbon)
	s:EnableMouse(true)
	s:EnableMouseWheel(true)
	s:SetScript("OnMouseWheel", NR.timed(function(_, d) zoom(d) end))      -- (no page turns under an open map)
	for i = 1, 2 do
		local t = J.art(s, "page", "BACKGROUND")
		t:SetSize(B.PW, B.PH)
		t:SetPoint(i == 1 and "LEFT" or "RIGHT")
		if i == 1 then t:SetTexCoord(1, 0, 0, 1) end
	end
	s.drag, s.px, s.py, s.bare = false, 0, 0, false
	local m = J.map(s, WIDE, TALL)
	s.m = m
	m:SetPoint("TOPLEFT", LEFT, -HEAD)
	S.dress(m)
	m.small = true
	-- (its torn rim in the shade of the paper round it, or a pale frame shows)
	for i, c in ipairs({ { 0.93, 0.98 }, { 0.98, 0.98 }, { 0.98, 1 }, { 0.955, 0.955 }, false, { 1, 1 }, { 0.89, 0.96 }, { 0.96, 0.96 }, { 0.96, 0.98 } }) do
		if c then m.rim.parts[i]:SetGradient("HORIZONTAL", CreateColor(c[1], c[1], c[1], 1), CreateColor(c[2], c[2], c[2], 1)) end
	end
	m:EnableMouse(true)
	m:SetScript("OnMouseDown", NR.timed(function(self, b)
		if b ~= "LeftButton" then return end
		s.px, s.py = pointer()
		s.drag = true
		NR.tips.hide()
		self:SetScript("OnUpdate", NR.timed(dragging))
	end))
	m:SetScript("OnMouseUp", drop)
	-- the fold of the paper runs through the map too
	local fold = CreateFrame("Frame", nil, m)
	fold:SetFrameLevel(m.edge:GetFrameLevel() + 1)
	fold:SetPoint("TOP", s, "TOP", 0, -HEAD) fold:SetPoint("BOTTOM", s, "TOP", 0, -HEAD - TALL)
	fold:SetWidth(120)
	for i = 1, 2 do
		local t = K.flat(fold, "ARTWORK")
		t:SetPoint(i == 1 and "TOPLEFT" or "TOPRIGHT")
		t:SetPoint(i == 1 and "BOTTOMRIGHT" or "BOTTOMLEFT", fold, "BOTTOM")
		local none, dark = CreateColor(0.12, 0.07, 0.03, 0), CreateColor(0.12, 0.07, 0.03, 0.34)
		t:SetGradient("HORIZONTAL", i == 1 and none or dark, i == 1 and dark or none)
	end
	-- the column
	s.title = J.text(s, "title")
	s.title:SetPoint("TOPLEFT", SIDE, -HEAD - 6)
	s.title.face = (s.title:GetFont())
	s.title:SetWidth(COL)
	s.what = J.text(s, "note", "soft")
	s.what:SetPoint("TOPLEFT", s.title, "BOTTOMLEFT", 0, -6)
	s.what:SetWidth(COL)
	s.sw = S.switches(s)
	s.keys, s.keyY = {}, 0
	for i, k in ipairs({ { "catch", "ink", "Caught by you" }, { "school", "ink", "Schools" }, { "wreck", "ink", "Wrecks" } }) do
		local t = J.icon(s, k[1], 18, k[2])
		t.mark = k[1]
		t.t = J.text(s, "body")
		t.t:SetPoint("LEFT", t, "RIGHT", 6, 0)
		t.t:SetText(k[3])
		s.keys[i] = t
	end
	s.back = J.link(s, "Fold it away", function() B.unmap() end, { icon = "back", size = 14 })
	s.back:SetPoint("BOTTOMLEFT", s, "TOPLEFT", SIDE, -HEAD - TALL + 6)
	s.how = J.text(s, "note", "faint")
	s.how:SetPoint("BOTTOMLEFT", s.back, "TOPLEFT", 0, 14)
	s.how:SetWidth(COL)
	s.how:SetText("Scroll to come closer. Drag to look around. Click a mark and the arrow takes you there.")
	s.all = J.link(s, "The whole zone", function() at.cx, at.cy, at.span = 50, 50, 100 view() end, { icon = "compass", size = 16 })
	s.all:SetPoint("BOTTOMLEFT", s.back, "TOPLEFT", 0, 14)
	s.open = false                                           -- (never the game's Scale on a sheet: it grows every piece of the map round its own middle, and the page shines through the joints)
	s:SetScript("OnHide", function(self)
		drop()
		for _, t in ipairs(self.m.chart.tiles) do t:SetTexture(nil) end      -- the zone's pictures go back to the game
		self.m.chart:forget()
		self.bare = true
	end)
	s:SetScript("OnShow", function(self) if self.bare then self.bare = false paint() end end)      -- (Alt-Z hides and shows everything)
	s:Hide()
end
function paint()
	local s, z = sheet, W.zone(at.map)
	s.title:SetText(z and z.name or S.zoneName(at.map) or "")
	S.fit(s.title, COL - 6)
	s.what:SetText(at.pool and at.pool.name or at.only and (W.name(at.only) or "") or "")
	local y = -HEAD - 6 - (s.title:GetStringHeight() or 24) - 6 - ((at.pool or at.only) and (s.what:GetStringHeight() or 16) + 6 or 0) - 14
	local counts = S.counts(at.map)
	for i, b in ipairs(s.sw) do
		b.count = counts[i]
		b:SetShown(counts[i] > 0 and not (at.pool or at.only))
		if b:IsShown() then
			b:set(counts[i])
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", SIDE, y)
			y = y - 28
		end
	end
	s.keyY = y
	view()
end

-- B.unfold(map, { x =, y =, span =, only = item, pool = pool }): the large map, over the open pages
function B.unfold(map, o)
	if not (map and B.isOpen()) or B.turning() then return end
	if not sheet then build() end
	at.map, at.only, at.pool = map, o and o.only or false, o and o.pool or false
	at.cx, at.cy, at.span = o and o.x or 50, o and o.y or 50, o and o.span or 100
	at.water = o and o.water or false
	NR.tips.hide()
	local new, from = not sheet.open, sheet:IsShown() and sheet:GetAlpha() or 0
	sheet.open = true
	if new then
		sheet.bare = false
		sheet:SetAlpha(J.moving() and from or 1)
		sheet:Show()
		J.sound("page")
	end
	paint()
	if new then K.fade(sheet, from, 1, J.moving() and FADE or 0) end      -- (once every piece of it lies there)
end
function B.unmap(quiet)
	if not (sheet and (sheet.open or quiet and sheet:IsShown())) then return end
	NR.tips.hide()
	sheet.open = false
	drop()
	K.fade(sheet, sheet:GetAlpha(), 0, not quiet and J.moving() and FADE or 0, function() if not sheet.open then sheet:Hide() end end)
	if not quiet then J.sound("page") end
	return true
end
function B.mapped() return sheet and sheet.open and sheet:IsShown() and at or nil end
function B.remap() if B.mapped() then paint() end end
