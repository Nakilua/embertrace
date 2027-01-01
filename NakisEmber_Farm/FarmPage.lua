-- Embertrace Farming (loaded on demand): the book's "Worth farming" page. Three tabs:
--   * For you now: your own best farms (gold an hour, as they went), then the herbs and ore your
--     skill can gather at the zone with the most of them (a rough hour, said as a guess), the foes
--     that stand in numbers, then the cloth, leather and elements worth keeping an eye out for.
--   * Items: every farm good in a table you can sort: its price, the change since the visit
--     before, and a small line of the last 30 days. Its search finds any item in the game.
--   * Your farms: every farm you kept, as a chart and a list.
-- Beside the list is what you picked: a farm with its spot on the map, a foe where it stands, or an
-- item with where it comes from and its price at your visits. The pane scrolls when it is short.
-- Loaded and built the first time the page opens (NakisEmber/FarmBook.lua registers the page);
-- drawn when it opens and when prices or your farms change while you look. Nothing runs while it
-- is closed; the chart's hover runs only under the mouse.

local NR = _G.EmbertraceFarmHost
if not NR or not NR.farm then return end
local K, B, D, F = NR.kit, NR.book, NR.dusk, NR.farm
local FB = {}
NR.farmBook = FB
local floor, max, min, ceil = math.floor, math.max, math.min, math.ceil

local tab = "now"          -- "now" | "items" | "farms"
local kind = "all"         -- the Items tab's filter
local sortBy = "each"      -- "each" | "change" | "name"
local range = 30           -- days the chart shows: 7 | 30
local picked               -- { id = item } or { farm = a journal farm } or { foe = one }
local query = ""           -- the Items tab's search words
local pageW, pageH = 892, 640
local listW, paneX, paneW = 456, 526, 332     -- the list's words, where the pane's words start, how wide they run
local list, drawer, chart, farmChart, sky
local asked = false        -- names the game hadn't sent yet: one redraw a second later
local askedFor = {}       -- [item] = times asked: a few, then let it be

local function skinNow() return NR.skin() end
-- Words set a little larger or smaller than their role (the big figure, a quiet row): only when it changed.
local function size(fs, role, by)
	local t = K.typeOf(role, NR.skin())
	if rawget(fs, "askSize") ~= t[2] + by or rawget(fs, "askFace") ~= t[1] then K.setFont(fs, t[1], t[2] + by) end
end

-- ---------------------------------------------------------------- money
-- Money with the game's coin colours on its letters: "1g 20s", the g gold and the s silver.
local COIN = { g = { 1, 0.82, 0.2 }, s = { 0.78, 0.8, 0.84 }, c = { 0.85, 0.55, 0.3 } }
local COIN_LIGHT = { g = { 0.55, 0.38, 0.02 }, s = { 0.36, 0.36, 0.4 }, c = { 0.55, 0.3, 0.12 } }
local function coin(u) return (NR.skin().light and COIN_LIGHT or COIN)[u] end
-- a sum in two parts at most: figure, letter, figure, letter
local function parts(c, short)
	c = floor(math.abs(c or 0) + 0.5)
	local g, s, k = floor(c / 10000), floor(c / 100) % 100, c % 100
	if g > 0 then return g, "g", g < 100 and s > 0 and s or nil, "s" end
	if s > 0 then return s, "s", not short and k > 0 and k or nil, "c" end
	return k, "c"
end
-- FB.money(copper, ink for the figures, true for no copper beside silver)
function FB.money(c, ink, short)
	local a, u, b, v = parts(c, short)
	local pre, post = ink and NR.hex(ink) or "", ink and "|r" or ""
	local t = pre .. a .. post .. NR.hex(coin(u)) .. u .. "|r"
	return b and (t .. "  " .. pre .. b .. post .. NR.hex(coin(v)) .. v .. "|r") or t
end
local money = FB.money
local function plainMoney(c)
	local a, u, b, v = parts(c)
	return b and (a .. u .. " " .. b .. v) or (a .. u)
end

-- A gold an hour is a rough figure: past 10g it is said in whole gold.
local function hourly(c) return c and c >= 100000 and floor(c / 10000 + 0.5) * 10000 or c end
FB.hourly = hourly

-- A sum in big letters, its g and s small beside the figures, all standing on one line.
-- f:lay(copper, how big, x, how far down that line is, ink, the most room) says how wide it came out.
local function figure(parent)
	local f = { t = {} }
	function f:lay(c, big, x, base, ink, plain)
		local file = K.typeOf("page", NR.skin())[1]
		local a, u, b, v = parts(c)
		if plain then u, b = nil, nil end
		local from = x
		for i = 1, 4 do
			local word = i == 1 and a or i == 2 and u or i == 3 and b or i == 4 and b and v or nil
			local t = self.t[i]
			if word and not t then t = K.text(parent, "page") t:SetWordWrap(false) self.t[i] = t end
			if t then t:SetShown(word ~= nil) end
			if word then
				local tall = i % 2 == 1 and big or floor(big * 0.56 + 0.5)
				if rawget(t, "askSize") ~= tall or rawget(t, "askFace") ~= file then K.setFont(t, file, tall) end
				t:SetText(word)
				K.ink(t, i % 2 == 1 and ink or coin(word))
				if i == 3 then x = x + ceil(big * 0.28) elseif i > 1 then x = x + ceil(big * 0.03) end
				t:ClearAllPoints()
				t:SetPoint("BOTTOMLEFT", parent, "TOPLEFT", x, -base - floor(tall * 0.263 + 0.5))
				x = x + ceil(t:GetStringWidth() or 0)
			end
		end
		return x - from
	end
	function f:shown(on) for _, t in pairs(self.t) do if not on then t:Hide() end end end
	return f
end

-- ---------------------------------------------------------------- where things come from, in words
-- A drop's chance a kill, short: "23%", "6.7%", "0.5%".
local function chance(c) return c >= 10 and (floor(c + 0.5) .. "%") or (("%.1f%%"):format(c)) end
-- Where one comes from, in words:
-- the drawer's left and right words, and the row's one short line.
local RANKS = { [1] = " (elite)", [2] = " (rare elite)", [3] = " (boss)", [4] = " (rare)" }
local function levels(lo, hi) return lo == hi and ("level " .. lo) or ("level " .. lo .. "-" .. hi) end
local CHEST = { "Chest", "Box", "Crate", "Coffer", "Trunk", "Strongbox", "Cache", "Footlocker", "Barrel" }
local function isChest(name)
	for _, w in ipairs(CHEST) do if (name or ""):find(w, 1, true) then return true end end
	return false
end
-- returns: the words before the name, the name (cut first when short of room), its rank, ", place", the chance
-- with what it is per ("16% a kill", "100% a skin", "8% a chest"), the row's tail after the name (one pattern
-- everywhere), and which name colour it wears
local PER = { drop = " a kill", skin = " a skin", pick = " a pickpocket", fish = " a catch", inside = " each" }
local OTHER = { mail = "Holiday mail gift", starter = "Gear a new character starts with",
	none = "I don't know how to get this one" }
local function sourceParts(s)
	local name = s.name or "?"
	local at = s.zone and (", " .. s.zone) or ""
	if s.how == "vendor" then return "Sold by ", name, "", at, "", at, "who" end
	if s.how == "made" then return "Made with ", name .. (s.need and s.need > 1 and (" " .. s.need) or ""), "", "", "", "" end
	if s.how == "quest" or s.how == "given" or s.how == "forquest" then
		local lead = s.how == "quest" and "Reward from " or s.how == "given" and "Given by the quest " or "Quest item for "
		if s.zone and name:find(s.zone, 1, true) then at = "" end      -- "Patrolling Westfall" says where already
		return lead, name, "", at, s.how == "forquest" and "" or "once", at, "quest"
	end
	if s.how == "area" then return "Drops in ", name, "", "", "", "", "place" end
	if s.how == "fish" then return "Fished in ", name, "", "", s.chance and (chance(s.chance) .. PER.fish) or "", "", "place" end
	if s.how == "inside" then return "Found in ", name, "", "", s.chance and (chance(s.chance) .. PER.inside) or "", "", "item" end
	if s.how == "disenchant" then
		local lv = ", item level " .. ((s.low == s.high) and tostring(s.low) or ((s.low or 0) .. "-" .. (s.high or 0)))
		return "", "Disenchanted from gear", "", lv, "", lv
	end
	if s.how == "spell" then return "Made with the spell ", name, "", "", "", "" end
	if s.how == "pvp" then return "", ("PvP reward, rank %d"):format(max(1, (s.rank or 0) - 4)), "", "", "", "" end
	if OTHER[s.how] then return "", OTHER[s.how], "", "", "", "" end
	if s.how == "world" or s.how == "skins" then
		local lv = ", " .. levels(s.low or 0, s.high or 0)
		return "", ("%s %d kinds of enemies"):format(s.how == "world" and "Dropped by" or "Skinned from", s.count or 0), "", lv, "", lv
	end
	local per = s.quest and " on the quest" or PER[s.how] or (isChest(name) and " a chest" or " a node")
	-- the row: who and where; the chance waits in the pane
	return "", name, (RANKS[s.rank or 0] or ""), at, s.chance and (chance(s.chance) .. per) or "", at, PER[s.how] and "who" or nil
end
-- left words, right words, the row's short line
function FB.sourceWords(s)
	local lead, name, rank, at, right, tail = sourceParts(s)
	return lead .. name .. rank .. at, right, lead .. name .. tail
end
-- Fit "lead + name + tail" into a text's width: the name is shortened, the place and chance stay whole.
-- `ink` (a colour's code) tints the name.
local function fitWho(fs, lead, name, tail, room, ink)
	local a, z = lead .. (ink or ""), (ink and "|r" or "") .. tail
	fs:SetText(a .. name .. z)
	if not room or room <= 0 or (fs:GetStringWidth() or 0) <= room then return end
	local n = #name
	while n > 6 do
		n = n - 2
		fs:SetText(a .. name:sub(1, n):gsub("[%s%p]+$", "") .. "..." .. z)
		if (fs:GetStringWidth() or 0) <= room then return end
	end
end
FB.fitWho = fitWho
-- Words in a box this wide, on as many lines as they need.
-- Returns how much taller they stand than one line.
local function wrapIn(fs, room)
	fs:SetWidth(room)
	local over = (fs:GetStringWidth() or 0) > room or (fs:GetText() or ""):find("\n", 1, true) ~= nil
	fs:SetWordWrap(over)
	return over and max(0, ceil((fs:GetStringHeight() or 0) - K.lineH(fs))) or 0
end
-- The row's line under the name: where it comes from. Herbs and ore: the skill and the zone with the
-- most on your side of the sea. Returns it whole, then its parts for fitWho.
local srcBuf, zoneBuf = {}, {}
local function side()
	local G, h = NR.gathering, NR.travel and NR.travel.here and NR.travel.here()
	return h and G and G.continent and G.continent(h[1]) == "E" and "E" or "K"
end
local function sourceLine(e, id)
	local G = NR.gathering
	if e and e.node and G and G.zonesOf then
		for k = #zoneBuf, 1, -1 do zoneBuf[k] = nil end
		local best = G.zonesOf(e.node, side(), zoneBuf)[1]
		return ("%s %d%s"):format(e.kind == "herb" and "Herbalism" or "Mining", e.need or 1, best and (", most in " .. (F.zoneName(best[1]) or "?")) or "")
	end
	local first = F.sources(id, srcBuf)[1]
	if first and (first.how == "quest" or first.how == "forquest" or first.how == "given") then
		local who = first.how == "quest" and "Quest reward" or first.how == "given" and "From a quest" or "Quest item"
		local tail = first.zone and (", " .. first.zone) or ""
		return who .. tail, "", who, tail
	end
	if first then
		local lead, name, _, _, _, tail = sourceParts(first)
		return lead .. name .. tail, lead, name, tail
	end
	return (F.KINDS[e and e.kind or "other"] or "Loot") .. ", no known source"
end
FB.sourceLine = sourceLine
local function ago(secs)
	if not secs then return nil end
	if secs < 3600 then return "just now" end
	if secs < 86400 then local h = floor(secs / 3600) return h == 1 and "an hour ago" or (h .. " hours ago") end
	local d = floor(secs / 86400)
	return d == 1 and "a day ago" or (d .. " days ago")
end
FB.ago = ago
local function pct(change)
	if not change then return nil end
	local v = floor(math.abs(change) * 100 + 0.5)
	if v == 0 then return "same" end
	return (change > 0 and "+" or "−") .. v .. "%"
end
local function day(t) return date and date("%b %d", t):gsub(" 0", " ") or "" end
local function mins(s) return floor((s or 0) / 60 + 0.5) end
local function dir(change, skin) return change and change > 0.005 and skin.good or change and change < -0.005 and skin.bad or skin.dim end

-- An item's name in its own colour: the game's for a good one (made to read on this ground), else the item ink.
local qInk, qSkin = {}, nil
local function itemInk(q)
	local skin = NR.skin()
	if qSkin ~= skin then qSkin = skin for k in pairs(qInk) do qInk[k] = nil end end
	local c = q and q >= 2 and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
	if not c then return skin.words.item end
	if not qInk[q] then qInk[q] = K.deepen(D.mix({ c.r, c.g, c.b }, skin.light and skin.text or skin.head, 0.25), skin.ground, 5) end
	return qInk[q], c
end

-- ---------------------------------------------------------------- light
-- The warm light behind the thing that matters (the picked row, the farm going on): an ellipse whose
-- left side fades out before it reaches the rail. w:lay(left end, its middle, half its width, down, tall)
local function wash(owner, sub)
	local w = {}
	for i = 1, 2 do
		w[i] = owner:CreateTexture(nil, "BACKGROUND", nil, sub or 1)
		w[i]:SetTexture(D.ART .. "lamp")
	end
	function w:lay(x0, cx, rx, y, h)
		local function u(x) return max(0, min(1, 0.5 + (x - cx) / (2 * rx))) end
		local x1 = x0 + 26
		self[1]:ClearAllPoints() self[2]:ClearAllPoints()
		self[1]:SetPoint("TOPLEFT", owner, "TOPLEFT", x0, y) self[1]:SetSize(26, h)
		self[2]:SetPoint("TOPLEFT", owner, "TOPLEFT", x1, y) self[2]:SetSize(max(1, cx + rx - x1), h)
		self[1]:SetTexCoord(u(x0), u(x1), 0.08, 0.92)
		self[2]:SetTexCoord(u(x1), 1, 0.08, 0.92)
	end
	function w:tint(c, a)
		D.fade(self[1], "HORIZONTAL", c, 0, c, a)
		K.paint(self[2], c, a)
	end
	function w:shown(on) self[1]:SetShown(on) self[2]:SetShown(on) end
	return w
end

local function hair(parent, layer, axis)
	local t = K.flat(parent, layer or "ARTWORK")
	K.thin(t, axis or "h", 1)
	return t
end

-- ---------------------------------------------------------------- the charts
-- The line in the route's fire over a fading light, on one bright floor with its days under it, two or
-- three quiet rules with their figures at the right, small embers for the points, the point that matters
-- ringed, and a few words where they tell something (the highest, the lowest, the hour of the farm you
-- picked). Made once (its pieces pooled), drawn on demand.
local SLICE = 3                -- the light under the line is drawn as slices this wide
local INSET = 10               -- points stand this far in from the ends
local RIGHT, HEADROOM, FOOT, UNDER = 46, 27, 20, 27      -- the figures' column; room over the line, under the floor, under the lowest point
local function makeChart(parent)
	local c = CreateFrame("Frame", nil, parent)
	c.pts = {}
	c.grid, c.gridText, c.tickText, c.slices, c.lines, c.glows, c.wide, c.dots, c.dashes, c.tags = {}, {}, {}, {}, {}, {}, {}, {}, {}, {}
	for i = 1, 3 do
		c.grid[i], c.gridText[i] = hair(c, "BORDER"), K.text(c, "tiny", "OVERLAY", "RIGHT")
		c.tickText[i] = K.text(c, "tiny", "OVERLAY", i == 1 and "LEFT" or i == 2 and "CENTER" or "RIGHT")
	end
	c.tags[1], c.tags[2] = K.text(c, "tiny"), K.text(c, "tiny")
	c.base = hair(c, "BORDER")
	c.usualText = K.text(c, "tiny")
	c.empty = K.text(c, "small", "OVERLAY", "CENTER")
	c.empty:SetWordWrap(true)
	c.lastFill = K.glyph(c, "dot", 15, "OVERLAY", 1)
	c.last = K.glyph(c, "ring", 17, "OVERLAY", 2)
	-- under the mouse: a hairline down the chart, the point ringed, and what it was
	c.vline = hair(c, "OVERLAY", "w")
	c.hdot = K.glyph(c, "ring", 14, "OVERLAY", 4)
	c.tip = CreateFrame("Frame", nil, c)
	c.tip:SetFrameLevel((c:GetFrameLevel() or 1) + 6)
	c.tip:SetSize(120, 44)
	c.tip.a = K.text(c.tip, "tiny")
	c.tip.a:SetPoint("LEFT", c.tip, "TOPLEFT", 10, -14)
	c.tip.b = K.text(c.tip, "num")
	c.tip.b:SetPoint("LEFT", c.tip, "TOPLEFT", 10, -31)
	c.vline:Hide() c.hdot:Hide() c.tip:Hide()
	c.hot = false
	c:EnableMouse(true)
	c:SetScript("OnEnter", function(self) self:SetScript("OnUpdate", FB.hover) end)
	c:SetScript("OnLeave", function(self) self:SetScript("OnUpdate", nil) self.hot = false FB.hoverAt(nil, self) end)
	c:SetScript("OnMouseUp", function(self)             -- on Your farms: a click on a farm's point picks it
		local d = self.hot and self.pts[self.hot]
		if d and d.f then picked = { farm = d.f } B.redraw() end
	end)
	return c
end

local function piece(pool, k, make)
	local t = pool[k]
	if not t then t = make() pool[k] = t end
	t:Show()
	return t
end
local function rest(pool, from) for k = from, #pool do pool[k]:Hide() end end

-- One chart, `w` by `h`. s = {
--   pts = { { x, v, a = tip's first line, b = its figure } } in order, x in the chart's own units
--   x0, x1   the units at the first and last points' places        zero  the scale starts at nothing
--   ticks = { words at the left end, { x, words } or words for the middle, words at the right end }
--   usual    a value dashed across, said "usual" (with its figure, usualSay)
--   mark     the point ringed (default the last)        tags = { { point, words, under = true } }
--   empty    words when there are no points }
local STEPS = { 5, 3, 2, 1 }
function FB.series(c, w, h, s)
	local skin = skinNow()
	local acc, line = skin.accent, skin.line
	local pts = c.pts
	for k = #pts, 1, -1 do pts[k] = nil end
	for _, d in ipairs(s.pts) do pts[#pts + 1] = d end
	local n = #pts
	local pw, ph = max(40, w - RIGHT), max(30, h - HEADROOM - FOOT)
	c:SetSize(w, h)
	c.pw, c.ph, c.foot = pw, ph, FOOT
	-- the scale: the values shown and the usual one, with room for words over and under
	local lo, hi
	for _, d in ipairs(pts) do lo = min(lo or d.v, d.v) hi = max(hi or d.v, d.v) end
	if s.usual and lo then lo, hi = min(lo, s.usual), max(hi, s.usual) end
	if s.zero and lo then lo = 0 end
	if lo and hi - lo < max(1, hi * 0.08) then local m = (lo + hi) / 2 lo, hi = s.zero and 0 or m * 0.94, max(1, m * 1.06) end
	local span, under = max(1e-9, (s.x1 or 1) - (s.x0 or 0)), s.zero and 0 or min(UNDER, floor(ph * 0.45))
	local function X(x) return floor((x - s.x0) / span * (pw - INSET * 2) + INSET + 0.5) end
	local function Y(v) return floor((v - lo) / (hi - lo) * (ph - under) + 0.5) + FOOT + under end
	-- quiet rules at round sums, as many as three, their figures at the right
	local ng = 0
	if lo then
		local from = lo - (hi - lo) * max(0, under - 10) / max(1, ph - under)       -- a rule never lies on the floor
		local step
		for p = 7, 0, -1 do
			for _, m in ipairs(STEPS) do
				local st = m * 10 ^ p
				if floor(hi / st) - max(0, floor(from / st)) >= 2 then step = st break end
			end
			if step then break end
		end
		step = step or max(1, hi - lo)
		local v = max(0, floor(from / step)) * step
		while ng < 3 and v + step <= hi do
			v, ng = v + step, ng + 1
			local g, gt, y = c.grid[ng], c.gridText[ng], Y(v)
			g:ClearAllPoints()
			g:SetPoint("BOTTOMLEFT", 0, y) g:SetWidth(pw)
			K.paint(g, line, 0.07)
			gt:ClearAllPoints()
			gt:SetPoint("RIGHT", c, "BOTTOMLEFT", w, y)
			gt:SetText(plainMoney(v))
			K.ink(gt, skin.dim)
			g:Show() gt:Show()
		end
	end
	for i = ng + 1, 3 do c.grid[i]:Hide() c.gridText[i]:Hide() end
	-- the floor, and its words below: at its two ends and in the middle
	c.base:ClearAllPoints()
	c.base:SetPoint("BOTTOMLEFT", 0, FOOT) c.base:SetWidth(pw)
	K.paint(c.base, line, 0.32)
	for i, t in ipairs(c.tickText) do
		local tk = s.ticks and s.ticks[i]
		local mid = type(tk) == "table"
		t:SetText(mid and tk[2] or tk or "")
		K.ink(t, skin.dim)
		t:ClearAllPoints()
		t:SetPoint(i == 1 and "LEFT" or i == 3 and "RIGHT" or "CENTER", c, "BOTTOMLEFT", i == 1 and 0 or i == 3 and pw or mid and X(tk[1]) or floor(pw / 2), FOOT - 13)
	end
	c.empty:SetShown(n == 0)
	if n == 0 then
		c.empty:ClearAllPoints()
		c.empty:SetPoint("CENTER", c, "BOTTOMLEFT", floor(w / 2), FOOT + floor(ph / 2))
		c.empty:SetWidth(w - 20)
		c.empty:SetText(s.empty or "")
		K.ink(c.empty, skin.sub)
		for _, pool in ipairs({ c.slices, c.lines, c.glows, c.wide, c.dots, c.dashes, c.tags }) do rest(pool, 1) end
		c.last:Hide() c.lastFill:Hide() c.usualText:Hide()
		return
	end
	for _, d in ipairs(pts) do d.px, d.py = X(d.x), Y(d.v) end
	-- the light under the line: thin slices, each fading down to nothing, fainter toward the left
	local k, j, x0, xN = 0, 1, pts[1].px, pts[n].px
	local peak = Y(hi) - FOOT
	for x = x0, n >= 2 and xN - 1 or x0 - 1, SLICE do
		while j < n - 1 and pts[j + 1].px <= x do j = j + 1 end
		local a, b = pts[j], pts[j + 1]
		local f = b.px > a.px and (x + SLICE / 2 - a.px) / (b.px - a.px) or 0
		local y = a.py + (b.py - a.py) * max(0, min(1, f)) - FOOT
		k = k + 1
		local sl = piece(c.slices, k, function() return K.flat(c, "BACKGROUND", 2) end)
		sl:ClearAllPoints()
		sl:SetPoint("BOTTOMLEFT", x, FOOT + 1)
		sl:SetSize(min(SLICE, xN - x), max(1, y - 1))
		D.fade(sl, "VERTICAL", acc, 0, acc, 0.3 * min(1, 0.12 + (x - x0) / max(1, xN - x0)) * y / max(1, peak))
	end
	rest(c.slices, k + 1)
	-- the line, fine, over a soft wider glow of the same colour
	local fire = D.mix(acc, skin.warm, 0.45)
	local function stretch(pool, i, a, b, thick, layer, col, al)
		local l = piece(pool, i, function() return c:CreateLine(nil, layer) end)
		l:SetStartPoint("BOTTOMLEFT", c, a.px, a.py)
		l:SetEndPoint("BOTTOMLEFT", c, b.px, b.py)
		l:SetThickness(thick)
		l:SetColorTexture(col[1], col[2], col[3], al)
	end
	for i = 1, n - 1 do
		local a, b = pts[i], pts[i + 1]
		stretch(c.wide, i, a, b, 10, "BACKGROUND", acc, 0.06)
		stretch(c.glows, i, a, b, 5, "BORDER", acc, 0.16)
		stretch(c.lines, i, a, b, 1.8, "ARTWORK", fire, 1)
	end
	for _, pool in ipairs({ c.lines, c.glows, c.wide }) do rest(pool, n) end
	-- an ember for each point (a fainter one where the point is only a day's low), smaller when there are many
	for i, d in ipairs(pts) do
		local dot = piece(c.dots, i, function() return K.glyph(c, "dot", 7, "OVERLAY", 3) end)
		dot:SetSize(n > 24 and 4 or 7, n > 24 and 4 or 7)
		dot:ClearAllPoints()
		dot:SetPoint("CENTER", c, "BOTTOMLEFT", d.px, d.py)
		K.paint(dot, skin.warm, d.faint and 0.55 or 1)
	end
	rest(c.dots, n + 1)
	-- the point that matters, ringed
	local m = pts[s.mark or n] or pts[n]
	c.mark = m
	for _, t in ipairs({ c.lastFill, c.last }) do
		t:ClearAllPoints()
		t:SetPoint("CENTER", c, "BOTTOMLEFT", m.px, m.py)
		t:Show()
	end
	K.paint(c.lastFill, skin.ground, 1) K.paint(c.last, skin.warm, 1)
	-- the chart's own words: by a point, over it or under it, and "usual" at an end of its line, each in the
	-- first of its places where neither the line of prices nor the other words are
	local function lineAt(x)
		for i = 1, n - 1 do
			local a, b = pts[i], pts[i + 1]
			if x >= a.px and x <= b.px then return b.px > a.px and (a.py + (b.py - a.py) * (x - a.px) / (b.px - a.px)) or a.py end
		end
	end
	local put = {}
	local function set(t, ...)
		local tw = ceil(t:GetStringWidth() or 30)
		local x, y
		for i = 1, select("#", ...), 2 do
			local tx, ty = select(i, ...)
			tx = floor(max(0, min(pw - tw, tx < 0 and pw - tw or tx - (t == c.usualText and 0 or tw / 2))) + 0.5)
			local free = ty + 8 <= FOOT + ph + HEADROOM and ty - 8 >= FOOT
			for px = tx - 3, tx + tw + 3, 3 do local ly = free and lineAt(px) if ly and math.abs(ly - ty) < 11 then free = false end end
			for _, o in ipairs(put) do if tx < o[2] + 4 and tx + tw > o[1] - 4 and math.abs(ty - o[3]) < 15 then free = false end end
			if free or not x then x, y = tx, ty end
			if free then break end
		end
		put[#put + 1] = { x, x + tw, y }
		t:ClearAllPoints()
		t:SetPoint("LEFT", c, "BOTTOMLEFT", x, y)
	end
	for i, t in ipairs(c.tags) do
		local tag = s.tags and s.tags[i]
		t:SetShown(tag ~= nil)
		if tag then
			local d, way = pts[tag[1]], tag.under and -17 or 17
			t:SetText(tag[2])
			K.ink(t, skin.dim)
			set(t, d.px, d.py + way, d.px, d.py - way)
		end
	end
	-- the usual, dashed across
	local dn = 0
	c.usualText:SetShown(s.usual and true or false)
	if s.usual then
		local uy = Y(s.usual)
		for x = 0, pw - 5, 9 do
			dn = dn + 1
			local t = piece(c.dashes, dn, function() return hair(c, "BORDER") end)
			t:ClearAllPoints()
			t:SetPoint("BOTTOMLEFT", x, uy)
			t:SetWidth(5)
			K.paint(t, skin.sub, 0.5)
		end
		c.usualText:SetText(s.usualSay or "usual")
		K.ink(c.usualText, skin.dim)
		set(c.usualText, 2, uy + 10, 2, uy - 11, -1, uy + 10, -1, uy - 11)
	end
	rest(c.dashes, dn + 1)
	K.paint(c.vline, skin.sub, 0.45)
	K.paint(c.hdot, skin.text, 1)
	K.glassPiece(c.tip, "body", "panel", 24, 8, "BACKGROUND", 1):set(nil, skin.bg[1], skin.bg[2], skin.bg[3], 0.97)
	K.glassPiece(c.tip, "edge", "rim", 24, 8, "BORDER", 1):set(nil, line[1], line[2], line[3], 0.22)
	K.ink(c.tip.a, skin.sub) K.ink(c.tip.b, skin.text)
end

-- An item's prices at your visits over the last `range` days, `usual` dashed across, the newest ringed,
-- the highest and the lowest said.
function FB.plot(c, pts, usual, w, h)
	local skin = skinNow()
	local t1 = F.now()
	local t0 = t1 - range * 86400
	local use, hi, lo = {}, nil, nil
	for _, d in ipairs(pts) do
		if d.t >= t0 then
			local n = #use + 1
			use[n] = { x = d.t, v = d.p, faint = d.day, a = day(d.t) .. ", " .. (d.day and "that day's lowest" or ago(t1 - d.t) or ""),
				b = money(d.p) .. (d.q and (", " .. NR.hex(skin.dim) .. d.q .. " up|r") or "") }
			if not hi or d.p >= use[hi].v then hi = n end
			if not lo or d.p < use[lo].v then lo = n end
		end
	end
	local n = #use
	local tags
	if n >= 2 and use[hi].v > use[lo].v then
		tags = { { hi, "highest " .. money(use[hi].v, skin.soft) }, { lo, "lowest " .. money(use[lo].v, skin.soft), under = true } }
	elseif n >= 1 then tags = { { n, money(use[n].v, skin.soft) } } end
	FB.series(c, w, h, { pts = use, x0 = t0, x1 = t1, ticks = { day(t0), day(t1 - range * 43200), "today" }, usual = usual,
		usualSay = usual and ("usual " .. money(usual, skin.soft)), tags = tags,
		empty = #pts > 0 and ("Nothing in the last %d days. Visit the auction house to add a price."):format(range)
			or "No prices yet. Each auction house visit adds one here." })
end

-- Your farms, oldest to newest (the last `FARMS_SHOWN`): gold an hour each. The farm you picked
-- is ringed with its hour.
FB.FARMS_SHOWN = 20
function FB.plotFarms(c, sel, w, h)
	local j, skin = F.store().j, skinNow()
	local use = {}
	for k = min(#j, FB.FARMS_SHOWN), 1, -1 do
		local f = j[k]
		if f.s and f.s > 0 then
			local hour = floor(f.v * 3600 / f.s)
			use[#use + 1] = { x = #use + 1, v = hour, f = f, a = (F.zoneName(f.m) or "Your farm") .. ", " .. day(f.t), b = "about " .. money(hourly(hour)) .. " an hour" }
		end
	end
	local n = #use
	local mark, sorted = n, {}
	for i, d in ipairs(use) do
		if d.f == sel then mark = i end
		sorted[#sorted + 1] = d.v
	end
	table.sort(sorted)
	local mid = floor((n + 1) / 2)
	FB.series(c, w, h, { pts = use, x0 = 1, x1 = max(2, n), zero = true, usual = n >= 3 and sorted[mid] or nil,
		ticks = n > 0 and { day(use[1].f.t), n >= 3 and { mid, day(use[mid].f.t) } or "", n >= 2 and day(use[n].f.t) or "" } or nil, mark = mark,
		tags = n > 0 and { { mark, money(hourly(use[mark].v), skin.text) .. NR.hex(skin.text) .. " an hour|r" } } or nil })
end

-- The point nearest `i` under the mouse on chart `c` (the drawer's when left out), or nil to clear.
function FB.hoverAt(i, c)
	c = c or chart
	if not c then return end
	local d = i and c.pts[i]
	local on = d and true or false
	c.vline:SetShown(on) c.hdot:SetShown(on) c.tip:SetShown(on)
	for _, t in ipairs(c.tags) do t:SetAlpha(on and 0 or 1) end      -- the tip says the point under the mouse; the chart's own words step aside
	if not d then return end
	c.vline:ClearAllPoints()
	c.vline:SetPoint("BOTTOMLEFT", d.px, c.foot) c.vline:SetHeight(c.ph)
	c.hdot:ClearAllPoints()
	c.hdot:SetPoint("CENTER", c, "BOTTOMLEFT", d.px, d.py)
	c.tip.a:SetText(d.a or "")
	c.tip.b:SetText(d.b or "")
	local tw = ceil(max(c.tip.a:GetStringWidth() or 80, c.tip.b:GetStringWidth() or 80)) + 20
	c.tip:SetWidth(tw)
	c.tip:ClearAllPoints()
	local left = d.px + 10 + tw <= c.pw + RIGHT
	c.tip:SetPoint(left and "TOPLEFT" or "TOPRIGHT", c, "TOPLEFT", left and (d.px + 10) or (d.px - 10), 0)
end
function FB.hover(c)
	if not (GetCursorPosition and c:GetLeft()) or #c.pts == 0 then return end
	local x = GetCursorPosition() / (c:GetEffectiveScale() or 1) - c:GetLeft()
	local best, bd
	for i, d in ipairs(c.pts) do
		local dist = math.abs(d.px - x)
		if not bd or dist < bd then best, bd = i, dist end
	end
	if best ~= c.hot then c.hot = best FB.hoverAt(best, c) end
end

-- A small line of the last 30 days for a row: up to eight points, its end dot telling up or down
-- since the visit before.
local spark = {}
local SPARK_W, SPARK_H = 42, 18
local function sparkline(r, id, change)
	local pts = F.history(id, spark)
	local t0 = F.now() - 30 * 86400
	local use = {}
	for _, d in ipairs(pts) do if d.t >= t0 then use[#use + 1] = d end end
	local n = #use
	if n > 8 then
		local pick = {}
		for k = 1, 8 do pick[k] = use[floor(1 + (k - 1) * (n - 1) / 7 + 0.5)] end
		use, n = pick, 8
	end
	local skin = skinNow()
	for k = max(1, n), #r.lines do r.lines[k]:Hide() end
	r.sdot:SetShown(n > 0)
	if n == 0 then return end
	local lo, hi = use[1].p, use[1].p
	for _, d in ipairs(use) do lo, hi = min(lo, d.p), max(hi, d.p) end
	if hi - lo < 1 then lo, hi = lo - 1, hi + 1 end
	local function at(k) return n == 1 and SPARK_W - 3 or floor((k - 1) / (n - 1) * (SPARK_W - 4) + 1.5), floor((use[k].p - lo) / (hi - lo) * (SPARK_H - 4) + 2.5) end
	for k = 1, n - 1 do
		local l = r.lines[k]
		if not l then l = r.spark:CreateLine(nil, "ARTWORK") r.lines[k] = l end
		local ax, ay = at(k)
		local bx, by = at(k + 1)
		l:SetStartPoint("BOTTOMLEFT", r.spark, ax, ay)
		l:SetEndPoint("BOTTOMLEFT", r.spark, bx, by)
		l:SetThickness(1.4)
		l:SetColorTexture(skin.sub[1], skin.sub[2], skin.sub[3], 1)
		l:Show()
	end
	local ex, ey = at(n)
	r.sdot:ClearAllPoints()
	r.sdot:SetPoint("CENTER", r.spark, "BOTTOMLEFT", ex, ey)
	K.paint(r.sdot, dir(change, skin))      -- the same way as the change beside it
end

-- ---------------------------------------------------------------- the list
local ICON, NAME_X = 32, 46               -- a row's icon, and where its words start
local NARROW = 440
local function colSpark() return listW < NARROW and 0 or 54 end      -- a narrow list has no room for the 30 days' line: the pane draws it
-- and there the change stands under the price, so the names keep the room
local function colChange() return listW < NARROW and 0 or 54 end
local COL_EACH = 74                        -- the Items table's price column (the change and the 30 days are as wide as each other)

-- A coloured edge round an icon, and a little of its light: the picked row's, or a rarer item's own colour.
local function ringed(ic, c, skin)
	local halo = rawget(ic, "halo")
	if not c and not halo then return end
	if not halo then
		halo = ic:CreateTexture(nil, "BACKGROUND", nil, 1)
		halo:SetTexture(D.ART .. "glow")
		halo:SetPoint("TOPLEFT", -15, 15) halo:SetPoint("BOTTOMRIGHT", 15, -15)
		rawset(ic, "halo", halo)
	end
	local on, by = c and true or false, c and 1.5 or 0
	halo:SetShown(on)
	local edge = K.glassPiece(ic, "edge", "panel", 24, 6, "BACKGROUND", 2)
	edge:shown(on)
	ic.pic:ClearAllPoints()
	ic.pic:SetPoint("TOPLEFT", by, -by) ic.pic:SetPoint("BOTTOMRIGHT", -by, by)
	if on then edge:set(nil, c[1], c[2], c[3], 1) K.paint(halo, c, skin.light and 0.3 or 0.42) end
end
local function makeRow(r)
	r.ic = D.icon(r, ICON)
	r.ic:SetPoint("CENTER", r, "LEFT", 16, 0)
	r.name = K.text(r, "body")
	r.name:SetWordWrap(false)
	r.sub = K.text(r, "note")
	r.sub:SetWordWrap(false)
	r.each = K.text(r, "body", "OVERLAY", "RIGHT")
	r.each:SetWordWrap(false)
	r.headText = K.text(r, "head")
	r.headText:SetPoint("LEFT", r, "BOTTOMLEFT", 0, 16)
	r.headSub = K.text(r, "note", "OVERLAY", "RIGHT")
	r.headSub:SetPoint("RIGHT", r, "BOTTOMRIGHT", 0, 13)
	r:SetScript("OnClick", NR.timed(function(self)
		local it = self.item
		if not it or it.head then return end
		picked = it.f and { farm = it.f } or (it.m and { foe = it.m } or { id = it.id })
		B.redraw()
	end))
	r:SetScript("OnEnter", function(self) FB.hoverRow(self) end)
	r:SetScript("OnLeave", function(self)
		self.hot = false
		FB.rowLight(self)
		NR.tips.leave()
	end)
end
-- The picked row's light, and a fainter one under the mouse.
function FB.rowLight(r)
	local it = r.item
	local on, hot = it and not it.head and r.on == true, it and not it.head and r.hot == true
	local w = rawget(r, "wash")
	if not (on or hot) then if w then w:shown(false) end return end
	if not w then w = wash(r) rawset(r, "wash", w) end
	local skin, h, wide = skinNow(), r:GetHeight() or 40, r:GetWidth() or 0
	if wide <= 0 then wide = listW end
	w:lay(-22, wide * 0.1, wide * 0.8, -1, h - 2)
	w:tint(on and skin.accent or skin.line, on and (skin.light and 0.34 or 0.27) or 0.06)
	w:shown(true)
end
-- The mouse over a row: it lights, and an item's row shows the game's own tooltip for it (with
-- whatever price lines Auctionator adds to it).
local function itemTip(owner, id)
	NR.tips.item(owner, id, nil, "ANCHOR_RIGHT")      -- (a function for a pooled row: what it holds now)
end
local function lineItem(hit) return rawget(hit, "id") end
-- the item a row of the list holds, or nil for a heading, a farm or a foe
local function rowItem(r)
	local it = r.item
	return it and not it.head and not it.f and not it.m and it.id or nil
end
function FB.hoverRow(self)
	self.hot = true
	local it = self.item
	if not it or it.head then return end
	FB.rowLight(self)
	if not it.f and not it.m then itemTip(self, rowItem) end
end

local function isPicked(it)
	if not picked then return false end
	if picked.farm then return it.f == picked.farm end
	if picked.foe then return it.m == picked.foe end
	return not it.f and not it.m and it.id == picked.id
end
-- the inks of the quieter groups, mixed once a theme
local tones, toneSkin = {}, nil
local function tone(skin)
	if toneSkin ~= skin then toneSkin, tones.head, tones.sub = skin, D.mix(skin.soft, skin.sub, 0.3), D.mix(skin.sub, skin.dim, 0.4) end
	return tones
end
local QUIET = { foe = true, drop = true }       -- the groups under the first two are set a step quieter
-- how tall a row is: a group's heading (less when it is the first in sight), the best of them, the rest
local function rowH(it, first)
	if it.head then return first and 27 or 42 end
	return tab == "items" and 41 or it.top and 50 or 40
end

local function paintRow(r, it)
	local skin = skinNow()
	local head = it.head ~= nil
	r.ic:SetShown(not head) r.name:SetShown(not head) r.sub:SetShown(not head) r.each:SetShown(not head)
	r.headText:SetShown(head) r.headSub:SetShown(head)
	local table_ = tab == "items" and not head
	if table_ and not rawget(r, "spark") then          -- the Items table's own columns, made when it is first shown
		r.change = K.text(r, "num", "OVERLAY", "RIGHT")
		local s = CreateFrame("Frame", nil, r)
		s:SetSize(SPARK_W, SPARK_H)
		s:SetPoint("RIGHT", 0, 0)
		r.sdot = K.glyph(s, "dot", 6, "OVERLAY")
		r.lines = {}
		r.spark = s
	end
	if rawget(r, "spark") then
		r.spark:SetShown(table_ and colSpark() > 0) r.change:SetShown(table_)
	end
	r.on = not head and isPicked(it)
	if head then
		r.headText:SetText(it.head)
		size(r.headText, "head", it.quiet and -2 or -1)
		K.ink(r.headText, it.quiet and tone(skin).head or skin.text)
		r.headSub:SetText(it.say or "")
		-- the smallest book: the short of it, and nothing where even that would lie over the heading
		local room = listW - (r.headText:GetStringWidth() or 0) - 10
		if (r.headSub:GetStringWidth() or 0) > room then r.headSub:SetText(((it.say or ""):gsub("^[^,]+, ", ""))) end
		if (r.headSub:GetStringWidth() or 0) > room then r.headSub:SetText("") end
		K.ink(r.headSub, skin.sub)
		return 0
	end
	local top, quiet = it.top and not table_, QUIET[it.kind] and not table_ and not r.on
	local name, icon, quality = F.info(it.id or 0)
	-- an item the game hasn't sent: ask again in a second, but only a few times (some ids in the
	-- drop lists don't exist on Forever, and asking forever redrew the page every second)
	local id = it.id or 0
	if not F.dead(id) and not NR.itemInfo(id) and not asked and (askedFor[id] or 0) < 5 then
		askedFor[id] = (askedFor[id] or 0) + 1
		asked = true
		-- only the rows are painted again (they read the name live): the list of some 15,000 items
		-- is not worked out again for it, unless
		-- it is sorted by name
		if C_Timer then C_Timer.After(1, function()
			asked = false
			if sortBy == "name" then F.rev = F.rev + 1 end
			if B.isOpen("farm") then B.redraw() end
		end) end
	end
	local ink, q = itemInk(quality)
	if it.f then name, ink = F.zoneName(it.f.m) or "Your farm", skin.words.place end
	if it.m then name, ink = it.m.name, skin.words.who end
	r.ic:SetSize(table_ and 30 or ICON, table_ and 30 or ICON)
	r.ic:ClearAllPoints()
	r.ic:SetPoint("LEFT", 0, table_ and 0.5 or 0)           -- a whole pixel in a row of odd height
	r.ic:set(icon, q and not r.on and ink or nil, skin)
	ringed(r.ic, r.on and skin.accent or q and ink or nil, skin)
	r.ic:SetAlpha(quiet and 0.92 or 1)
	size(r.name, "body", top and 3.5 or quiet and 0 or 1)
	size(r.each, "body", top and 6.5 or quiet and 0 or table_ and 0.5 or 1.5)
	size(r.sub, "note", top and 0.5 or 0)
	r.name:ClearAllPoints() r.sub:ClearAllPoints() r.each:ClearAllPoints()
	r.name:SetText(name)
	K.ink(r.name, ink)
	K.ink(r.sub, quiet and tone(skin).sub or skin.sub)
	K.ink(r.each, quiet and skin.soft or skin.text)
	local line, extra
	if table_ then
		line = sourceLine(F.entry(it.id), it.id)
		if it.price then
			r.each:SetText(money(it.price))
			if it.from == "vendor" then K.ink(r.each, skin.sub) end
		else
			r.each:SetText("—")                  -- no price yet: the pane says how to get one
			K.ink(r.each, skin.dim)
		end
		r.change:SetText(it.single and "new" or (pct(it.change) or ""))
		K.ink(r.change, dir(it.change, skin))
		sparkline(r, it.id, it.change)
	elseif it.kind == "farm" then
		local most = it.id and (F.info(it.id)) or nil
		local many = (it.n or 1) > 1 and it.n              -- several visits taken together, or this one farm
		line = ("%s%d min%s"):format(many and (many .. " visits, ") or day(it.f.t) .. (date and ", " or ""), mins(many and it.s or it.f.s), most and (", mostly " .. most) or "")
		extra = it.lucky and (", plus a lucky " .. (F.info(it.lucky)))
		r.each:SetText(money(hourly(it.hour)))
	elseif it.kind == "gather" then
		line = ("%s, most in %s%s"):format(it.e.kind == "herb" and "Herbalism" or "Mining", F.zoneName(it.map) or "your zones", it.say or "")
		r.each:SetText(money(hourly(it.hour)))
	elseif it.kind == "foe" then
		line = ("Level %s, %s%s, mostly %s%s"):format(it.m.low == it.m.high and it.m.low or (it.m.low .. "-" .. it.m.high),
			it.m.seen and "" or (it.m.count .. " of them in "), F.zoneName(it.m.map) or "?", it.grey and "grey items" or F.name(it.id), it.say or "")
		extra = it.lucky and (", plus a small chance of " .. (F.info(it.lucky)))
		r.each:SetText(money(hourly(it.hour)))
	else
		line = sourceLine(it.e, it.id)
		r.each:SetText(money(it.worth))
	end
	-- the name and the line under it stop short of the figures, and take a second line where they need one
	local figW = ceil(r.each:GetStringWidth() or 0)
	local under = table_ and colChange() == 0          -- a narrow table: the change stands under the price
	local right = table_ and not under and colChange() + colSpark() + max(COL_EACH - 16, figW) or figW
	local room = max(60, listW - NAME_X - right - 12)
	local subRoom = under and max(60, listW - NAME_X - ceil(r.change:GetStringWidth() or 0) - 12) or room
	r.sub:SetText((line:gsub(" in the game's tables$", "")))
	if extra then                               -- a rare one is named only when the line has room for it
		r.sub:SetText(line .. extra)
		if (r.sub:GetStringWidth() or 0) > subRoom then r.sub:SetText(line) end
	end
	local nameY, subY = table_ and 8 or top and 8 or 7, table_ and -10 or top and -12 or -11
	local moreName, moreSub = wrapIn(r.name, room), wrapIn(r.sub, subRoom)
	r.name:SetPoint("LEFT", r, "LEFT", NAME_X, nameY + floor(moreSub / 2))
	r.sub:SetPoint("LEFT", r, "LEFT", NAME_X, subY - floor(moreName / 2))
	r.each:SetPoint("RIGHT", table_ and -(colChange() + colSpark()) or 0, under and nameY + floor((moreSub + moreName) / 2) or table_ and -1 or 0)
	if table_ then
		r.change:ClearAllPoints()
		r.change:SetPoint("RIGHT", -colSpark(), under and subY + floor((moreSub + moreName) / 2) or -1)
	end
	local more = moreName + moreSub
	return more > 0 and more + 4 or 0           -- (a row of three lines breathes a little, so it never runs into the next)
end

-- The list: rows of their own heights under one another, cut at its foot where they fade into the
-- ground. The wheel moves it three rows at a time.
local HEM = 56                     -- how much of its foot fades out while there is more below
local function makeList(page)
	local f = CreateFrame("Frame", nil, page)
	if f.SetClipsChildren then f:SetClipsChildren(true) end
	f.rows, f.items, f.offset, f.tall, f.last, f.probe = {}, {}, 0, 0, 0, false
	f.over = CreateFrame("Frame", nil, f)
	f.over:SetAllPoints()
	f.over:SetFrameLevel((f:GetFrameLevel() or 1) + 8)
	f.hem = K.flat(f.over, "OVERLAY")
	f.hem:SetPoint("BOTTOMLEFT") f.hem:SetPoint("BOTTOMRIGHT")
	f.hem:SetHeight(HEM)
	f.rail, f.thumb = K.flat(f.over, "OVERLAY", 1), K.flat(f.over, "OVERLAY", 2)
	K.thin(f.rail, "w", 2) K.thin(f.thumb, "w", 3)
	f.rail:SetPoint("TOPRIGHT", -3, -2) f.rail:SetPoint("BOTTOMRIGHT", -3, 20)
	-- how tall a row stands with its words on as many lines as they need. One not in sight yet is measured on a
	-- row nobody sees, once for each width and look
	local function rowAt(i)
		local r = f.probe
		if not r then
			r = CreateFrame("Button", nil, f)
			r.hot, r.on = false, false
			makeRow(r)
			r:Hide()
			f.probe = r
		end
		local it = f.items[i]
		if it.head then return rowH(it, i == 1) end
		local key = listW .. NR.skin().key .. K.sizeOf(100)
		if it.wide ~= key then it.wide, it.more = key, paintRow(r, it) end
		return rowH(it) + it.more
	end
	function f:draw()
		local n, tall, skin = #self.items, self.tall, skinNow()
		-- how far down it can go: the last rows clear of the fading foot
		local room, last = tall - 22, n
		while last > 0 do
			room = room - rowAt(last)
			if room < 0 then break end
			last = last - 1
		end
		self.last = last
		self.offset = max(0, min(self.offset, last))
		local y, k, shown = 0, 0, 0
		for i = self.offset + 1, n do
			if y >= tall then break end
			local it, r = self.items[i], nil
			k = k + 1
			r = self.rows[k]
			if not r then
				r = CreateFrame("Button", nil, self)
				r.hot, r.on = false, false
				makeRow(r)
				self.rows[k] = r
			end
			r:ClearAllPoints()
			r:SetPoint("TOPLEFT", B.INK_L, -y)
			r.item, r.index = it, i
			it.more = paintRow(r, it)
			local h = rowH(it, k == 1) + it.more
			r:SetSize(listW, h)
			FB.rowLight(r)
			r:Show()
			y = y + h
			if y <= tall then shown = shown + 1 end
		end
		for i = k + 1, #self.rows do self.rows[i].item = false self.rows[i]:Hide() end
		D.fade(self.hem, "VERTICAL", skin.ground, 1, skin.ground, 0)
		self.hem:SetShown(self.offset < last)
		self.rail:SetShown(last > 0) self.thumb:SetShown(last > 0)
		if last > 0 then
			local track = tall - 22
			local size_ = max(16, floor(track * min(0.9, shown / n)))
			K.paintRail(self.rail, self.thumb, skin)
			self.thumb:ClearAllPoints()
			self.thumb:SetPoint("TOPRIGHT", -2, -2 - floor((track - size_) * self.offset / last))
			self.thumb:SetHeight(size_)
		end
	end
	f:EnableMouseWheel(true)
	f:SetScript("OnMouseWheel", NR.timed(function(self, delta)
		local was = self.offset
		self.offset = max(0, min(self.offset - delta * 3, self.last))
		if self.offset ~= was then self:draw() NR.tips.refresh() end      -- (the row under the pointer is another one now)
	end))
	return f
end

-- The rows for the tab showing.
local items = {}
local FILTERS = { { "all", "All" }, { "herb", "Herbs" }, { "ore", "Ore" }, { "cloth", "Cloth" }, { "leather", "Leather" }, { "element", "Elements" },
	{ "gear", "Gear" }, { "other", "Other" } }
local HEADS = { farm = "Your best farms", gather = "What you can gather", foe = "Enemies worth farming", drop = "Worth grabbing when you see it" }
local SAY = { farm = "an hour, yours", drop = "each, after the cut", pace = "an hour, your pace", guess = "an hour, a guess" }
-- The rows are worked out once and kept until prices, farms, the level or the list you are on
-- change (or half a minute passes): a click on a row redraws the page and used to work out every
-- foe's drops and every price again.
local rowsKey, rowsAt = nil, -99
local found = {}
local function itemRows()
	local clock = GetTime and GetTime() or 0
	local key = table.concat({ tab, kind, sortBy, F.rev or 0, UnitLevel and UnitLevel("player") or 0, query }, "|")
	if key == rowsKey and clock - rowsAt < 30 and #items > 0 then return items end
	rowsKey, rowsAt = key, clock
	for k = #items, 1, -1 do items[k] = nil end
	if tab == "now" then
		local group, head
		for i, it in ipairs(F.picks()) do
			if it.kind ~= group then
				group, head = it.kind, { head = HEADS[it.kind], quiet = QUIET[it.kind], say = SAY[it.kind] or SAY[it.how] or SAY.guess, how = it.how }
				items[#items + 1] = head
			elseif (it.how == "pace") ~= (head.how == "pace") then head.say, head.mixed = "an hour", true end
			it.top = i == 1
			items[#items + 1] = it
		end
		-- a group part your pace, part a guess: each row says which it is
		for _, it in ipairs(items) do
			if it.head then head = it elseif head.mixed then it.say = it.how == "pace" and ", your pace" or ", a guess" end
		end
		return items
	end
	if tab == "farms" then
		for _, f in ipairs(F.store().j) do
			if f.s and f.s > 0 then items[#items + 1] = { kind = "farm", f = f, hour = floor(f.v * 3600 / f.s), id = f.top and f.top[1] } end
		end
		return items
	end
	local buf = {}
	local function add(id)
		local e = F.entry(id)
		if kind ~= "all" and (e and e.kind or "other") ~= kind then return end
		local price, from = F.price(id)
		local pts = F.history(id, buf)
		local _, _, _, change = F.stats(id, pts)
		items[#items + 1] = { id = id, price = price, from = from, change = change, single = #pts == 1, name = sortBy == "name" and F.name(id) or nil }
	end
	if query ~= "" then
		-- a search: any item in the game the drop data knows, by name
		for _, id in ipairs(F.find(query, found)) do add(id) end
	else
		-- the farm goods, then anything else an auction house addon has a price for
		for _, e in ipairs(F.catalog()) do add(e.id) end
		for _, id in ipairs(F.pricedMore()) do add(id) end
	end
	if query ~= "" and sortBy == "each" then return items end      -- a search keeps its best match on top
	table.sort(items, function(a, b)
		if (a.price ~= nil) ~= (b.price ~= nil) then return a.price ~= nil end
		if sortBy == "name" then return a.name < b.name end
		if sortBy == "change" and (a.change or -9) ~= (b.change or -9) then return (a.change or -9) > (b.change or -9) end
		if (a.price or 0) ~= (b.price or 0) then return (a.price or 0) > (b.price or 0) end
		return a.id < b.id
	end)
	return items
end
FB.rows = itemRows

-- ---------------------------------------------------------------- the picture over the pane
-- A farm's own spot on the game's map, a foe's country at dusk with the foe in it, or a strip of the
-- place an item comes from. It lies on the window itself, under every word, and melts into the ground.
-- The window's own ground `y` down from its top: it darkens a little toward the foot, and a picture that
-- melts into it must melt into the shade that lies there, or its edge shows
-- (its top as the book mixes it, Book.lua style()).
local WHITE = { 1, 1, 1 }
local function groundAt(skin, y)
	local top = skin.ground
	return D.mix(top, skin.ground, max(0, min(1, y / max(1, pageH))))
end
local function makeSky(page)
	local s = CreateFrame("Frame", nil, page)
	local at = max(0, (page:GetFrameLevel() or 1) - 1)
	s:SetFrameLevel(at)
	s:SetPoint("TOPRIGHT", -1, -1) s:SetSize(1, 1)          -- inside the fine light round the window
	s.map = K.chart(s)
	-- it does not clip: the game drew a clipping frame here under the window's own ground, so the
	-- farm's map was black. Its tiles are cut to size instead.
	rawset(s.map, "crop", true)
	if s.map.SetClipsChildren then s.map:SetClipsChildren(false) end
	s.map:SetFrameLevel(at) s.map.over:SetFrameLevel(at)
	s.map:SetPoint("TOPRIGHT")
	D.clip(s.map, B.RADIUS)
	-- not in the map's own frame, which cuts what is in it at its edge: the shade lies a little past that
	local veil = CreateFrame("Frame", nil, s)
	veil:SetFrameLevel(at)
	veil:SetAllPoints(s.map)
	s.melt = veil:CreateTexture(nil, "BORDER", nil, 5)
	s.melt:SetTexture(D.ART .. "side")
	s.melt:SetPoint("TOPLEFT", s.map, -4, 0) s.melt:SetPoint("BOTTOMRIGHT", s.map, 0, -1)
	s.spot = D.now(veil)
	s.scene = D.scene(s, "BACKGROUND", 1, "side", B.RADIUS, "right")
	s.scene.pic:SetPoint("TOPRIGHT")
	-- behind an item's name and the close mark the picture is darker
	s.dark = K.flat(s, "BACKGROUND", 3)
	s.dark:SetPoint("TOPLEFT", s.scene.pic) s.dark:SetPoint("BOTTOMLEFT", s.scene.pic)
	return s
end
local model                     -- the foe itself, made for the first foe you pick (false: this client has no such frame)
-- which: "farm" (f, a kept farm), "foe" or "item" (map, a uiMapID); nil for none
local function drawSky(which, map, f, headY)
	local s, skin = sky, skinNow()
	local farm = which == "farm" and f and f.m
	local onMap = false
	if farm then
		local w, h = paneW + 34 + min(146, floor(listW * 0.32)), headY + 44
		s.map:SetSize(w, h)
		-- the spot stands a little over the middle, clear of the name
		onMap = s.map:view(f.m, f.x or 50, (f.y or 50) + 11 * h / w, f.x and 48 or 100, w, h, 1, 1, 1) and s.map.used > 0
		if onMap then
			D.fade(s.melt, "VERTICAL", groundAt(skin, h), 1, groundAt(skin, 0), 1)
			s.spot:shown(f.x and f.y)
			if f.x and f.y then
				local px, py = s.map:pt(f.x, f.y)
				s.spot.gem:ClearAllPoints()
				s.spot.gem:SetPoint("CENTER", s.map, "TOPLEFT", floor(px + 0.5), -floor(py + 0.5))
				s.spot:set("take", skin)
			end
		end
	end
	s.map:SetShown(onMap) s.melt:SetShown(onMap)
	if not onMap then s.spot:shown(false) end
	local place = not onMap and (farm or which ~= "farm" and map) or nil
	s.scene:shown(place) s.dark:SetShown(place and which ~= "farm")
	if place then
		local w = which == "item" and min(paneW + 34, 300) or paneW + 34 + 60
		local h = which == "item" and 150 or which == "foe" and floor(headY * 3.1) or headY + 60
		s.scene:turn(place, function(pic)
			pic:ClearAllPoints() pic:SetPoint("TOPRIGHT")
			pic:SetSize(w, h)
			D.view(pic, place, w, h)
			if skin.light then pic:SetVertexColor(1, 0.97, 0.9, 1) end
			s.dark:ClearAllPoints()
			s.dark:SetPoint("TOPLEFT", pic) s.dark:SetPoint("BOTTOMLEFT", pic)
		end)
		D.fade(s.scene.shade, "VERTICAL", groundAt(skin, h), 1, groundAt(skin, 0), 1)
		s.dark:SetWidth(floor(w * (which == "foe" and 0.95 or 0.9)))
		local g = groundAt(skin, h / 2)
		D.fade(s.dark, "HORIZONTAL", g, 0.9, g, 0)
	end
	-- the foe itself, standing there (the game draws it once it knows the creature)
	local m = model
	if which == "foe" and f and f.id and m == nil then
		local ok, made = pcall(CreateFrame, "PlayerModel", nil, drawer)
		m = ok and made and made.SetCreature and made or false
		model = m
	end
	if m then
		local on = which == "foe" and f and f.id and true or false
		m:SetShown(on)
		if on then
			-- in the picture, above the name: its legs reached over the words below
			local h = headY
			m:SetSize(floor(h * 1.1), h)
			m:ClearAllPoints()
			m:SetPoint("TOPRIGHT", drawer, "TOPRIGHT", -36, -2)
			m:SetFrameLevel(max(0, (drawer:GetFrameLevel() or 1) - 1))
			if rawget(m, "shows") ~= f.id then
				rawset(m, "shows", f.id)
				pcall(m.SetCreature, m, f.id)
				if m.SetFacing then pcall(m.SetFacing, m, -0.35) end
			end
		end
	end
end

-- ---------------------------------------------------------------- the pane
local WHERE_MAX = 6          -- 10 when there is no price to show
local function lineOf(d, i)
	local l = d.lines[i]
	if not l then
		local c = d.body
		l = { a = K.text(c, "body"), b = K.text(c, "small", "OVERLAY", "RIGHT"), trough = K.flat(c, "BACKGROUND"), bar = K.flat(c, "BORDER"), hit = CreateFrame("Frame", nil, c) }
		l.a:SetWordWrap(false) l.b:SetWordWrap(false)
		l.trough:SetHeight(3)
		l.bar:SetPoint("TOPLEFT", l.trough) l.bar:SetPoint("BOTTOMLEFT", l.trough)
		l.hit:EnableMouse(true)
		l.hit:SetScript("OnEnter", function(self) itemTip(self, lineItem) end)
		l.hit:SetScript("OnLeave", K.hideTip)
		d.lines[i] = l
	end
	return l
end
local function makeDrawer(page)
	local d = CreateFrame("Frame", nil, page)
	d.ic = D.icon(d, 44)
	d.ic:SetPoint("TOPLEFT", 0, -35)
	d.ic:EnableMouse(true)
	d.ic:SetScript("OnEnter", function(self) itemTip(self, function() return rawget(d, "tipId") end) end)
	d.ic:SetScript("OnLeave", K.hideTip)
	d.name = K.text(d, "page")
	d.name:SetWordWrap(false)
	d.sub = K.text(d, "small")
	d.sub:SetWordWrap(false)
	-- what is under the name, in a window of its own that the wheel moves when it is taller than its room
	d.view = CreateFrame("Frame", nil, d)
	if d.view.SetClipsChildren then d.view:SetClipsChildren(true) end
	local c = CreateFrame("Frame", nil, d.view)
	c:SetPoint("TOPLEFT", 6, 0)
	c:SetSize(300, 300)
	d.body, d.off, d.over = c, 0, 0
	local above = CreateFrame("Frame", nil, d.view)
	above:SetAllPoints()
	above:SetFrameLevel((c:GetFrameLevel() or 1) + 9)
	d.hem = K.flat(above, "OVERLAY")
	d.hem:SetPoint("BOTTOMLEFT", d.view) d.hem:SetPoint("BOTTOMRIGHT", d.view)
	d.hem:SetHeight(30)
	d.thumb = K.flat(d, "OVERLAY")
	K.thin(d.thumb, "w", 2)
	d:EnableMouseWheel(true)
	d:SetScript("OnMouseWheel", NR.timed(function(self, delta)
		local was = self.off
		self.off = max(0, min(self.off - delta * 48, self.over))
		if self.off ~= was then FB.scrolled() NR.tips.refresh() end
	end))
	d.big = figure(c)
	d.per = K.text(c, "body")
	d.say = {}
	for i = 1, 3 do d.say[i] = K.text(c, "small") end
	d.change = K.text(c, "small", "OVERLAY", "RIGHT")
	d.age, d.up = K.text(c, "note"), K.text(c, "note", "OVERLAY", "RIGHT")
	for _, t in ipairs({ d.change, d.age, d.up }) do t:SetWordWrap(false) end
	d.ranges = {}
	for i, days in ipairs({ 7, 30 }) do
		local b = K.textButton(c, days == 7 and "7 days" or "30 days", 50, "note", nil, function() range = days B.redraw() end)
		b.days = days
		b:SetHeight(22)
		b.under = K.flat(b, "ARTWORK")
		K.thin(b.under, "h", 1.5)
		b.under:SetPoint("BOTTOMLEFT") b.under:SetPoint("BOTTOMRIGHT")
		d.ranges[i] = b
	end
	chart = makeChart(c)
	d.head, d.head2 = K.text(c, "head"), K.text(c, "head")
	d.lines = {}
	d.explain = K.text(c, "tiny")
	d.explain:SetWordWrap(false)
	d.note = K.text(c, "small")
	d.note:SetWordWrap(true)
	d.go = K.primary(d, 200, function() if d.goFn then d.goFn() end end)
	d.go:SetHeight(36)
	d.go:SetPoint("BOTTOMLEFT", 0, 30)
	d.look = K.textButton(d, NR.auction.LABEL, 200, "small", nil, function(self) if self.what then NR.auction.go(self.what) end end)
	d.look.what = false
	d.look:SetPoint("BOTTOMLEFT", 0, 16)
	d.where = K.text(d, "small")
	d.where:SetPoint("LEFT", d.go, "RIGHT", 14, 0)
	d.where:SetWordWrap(false)
	return d
end
-- the pane's words where the wheel has them
function FB.scrolled()
	local d, skin = drawer, skinNow()
	local tall = d.view:GetHeight() or 0
	d.body:ClearAllPoints()
	d.body:SetPoint("TOPLEFT", 6, d.off)
	d.hem:SetShown(d.off < d.over)
	d.thumb:SetShown(d.over > 0)
	if d.over > 0 then
		D.fade(d.hem, "VERTICAL", skin.ground, 1, skin.ground, 0)
		local size_ = max(16, floor(tall * tall / (tall + d.over)))
		d.thumb:SetHeight(size_)
		d.thumb:ClearAllPoints()
		d.thumb:SetPoint("TOPRIGHT", d.view, "TOPRIGHT", -20, -floor((tall - size_) * d.off / d.over))
		K.paintRail(nil, d.thumb, skin)
	end
end

-- Where an item comes from: { { left words, right words, map, zone } }, best first, up to six: for
-- herbs and ore the zones with the most on your side of the sea, then every source the drop data has
-- (foes with their chance a kill, chests and nodes, skinning, pockets, many-foe summaries, vendors).
local whereBuf = {}
local function whereFrom(e, id, most)
	local out = {}
	local G = NR.gathering
	if e and e.node and G and G.zonesOf then
		for _, z in ipairs(G.zonesOf(e.node, side(), {})) do
			if #out >= 4 then break end
			local zone = F.zoneName(z[1])
			out[#out + 1] = { "", zone or "?", "", ("%d %s"):format(z[2], e.kind == "herb" and "to pick" or "veins"), "place", map = z[1], zone = zone }
		end
	end
	local all = F.sources(id, whereBuf)
	local placed = 0
	for _, src in ipairs(all) do if src.zone or src.how == "world" or src.how == "skins" then placed = placed + 1 end end
	for _, src in ipairs(all) do
		if #out >= (most or WHERE_MAX) then break end
		local keep = not (e and e.node and src.how == "node")           -- its nodes are the zones above
			and (src.zone or placed < 3 or src.how ~= "drop")            -- a foe with no known place, only when little else
		if keep then
			local lead, name, rank, at, right, _, ink = sourceParts(src)
			out[#out + 1] = { lead, name .. rank, at, right, ink, map = src.map, zone = src.zone, at = src.at, how = src.how, chance = src.chance }
		end
	end
	return out
end

-- The button at the foot, and beside it where that is (in the button itself, or left to its tip, when narrow).
local function goTo(d, label, zone, fn)
	local skin = skinNow()
	d.goFn = fn
	d.go:set(label, false, zone and (label .. " in " .. zone))
	d.go:Show()
	local w = ceil(d.go.t:GetStringWidth() or 120) + (zone and 38 or 44)
	d.go:SetWidth(min(paneW, w))
	d.where:SetText(zone and ("in " .. NR.hex(skin.words.place) .. zone .. "|r") or "")
	K.ink(d.where, skin.sub)
	d.where:SetShown(zone and w + 14 + ceil(d.where:GetStringWidth() or 0) <= paneW or false)
end
local function lead(f)
	local A = NR.arrow
	if A and A.detour and f and f.m and f.x and f.y then A.detour({ f.m, f.x, f.y }, "your farm") end
end
local function showZone(map)
	if NR.journey and NR.journey.lookAt then NR.journey.lookAt(map, 50, 50) end
end

-- the very big figure with "an hour, roughly" beside it, as big as fits; and the quiet lines under it
local BIG = { 62, 54, 46, 38, 30 }
local function hourOf(d, copper, says)
	local skin = skinNow()
	d.per:SetText("an hour,\nroughly")
	local beside = ceil(d.per:GetStringWidth() or 54) + 14
	local w
	for _, big in ipairs(BIG) do
		w = d.big:lay(hourly(copper), big, 0, 56, skin.text)
		if w + beside <= paneW then break end
	end
	d.per:ClearAllPoints()
	d.per:SetPoint("LEFT", d.body, "TOPLEFT", w + 14, -39)
	K.ink(d.per, skin.soft)
	d.per:Show()
	for i, t in ipairs(d.say) do
		t:SetShown(says[i] ~= nil)
		if says[i] then
			t:SetText(says[i])
			t:ClearAllPoints()
			t:SetPoint("LEFT", d.body, "TOPLEFT", 0, -90 - (i - 1) * 20)
			K.ink(t, skin.sub)
		end
	end
	return -(80 + #says * 20)
end
local function heading(t, words, y)
	t:ClearAllPoints()
	t:SetPoint("LEFT", drawer.body, "TOPLEFT", 0, y - 13)
	t:SetText(words)
	K.ink(t, skinNow().text)
	t:Show()
end
-- one of the lines with a bar under it: what, its worth, its share of the whole
local function barLine(d, i, y, what, worth, share, id)
	local l, skin = lineOf(d, i), skinNow()
	l.b:SetText((worth:gsub("  ", " ")))
	l.a:SetText(what)
	l.a:ClearAllPoints()
	local more = wrapIn(l.a, max(60, paneW - ceil(l.b:GetStringWidth() or 0) - 8))
	l.a:SetPoint("LEFT", d.body, "TOPLEFT", 0, y - 12 - more / 2)
	l.b:ClearAllPoints() l.b:SetPoint("RIGHT", d.body, "TOPLEFT", paneW, y - 12)
	K.ink(l.a, skin.soft) K.ink(l.b, skin.sub)
	y = y - more
	l.trough:ClearAllPoints()
	l.trough:SetPoint("TOPLEFT", 0, y - 26) l.trough:SetWidth(paneW)
	K.paint(l.trough, skin.line, 0.09)
	l.bar:SetWidth(max(2, floor(paneW * min(1, share) + 0.5)))
	D.fade(l.bar, "HORIZONTAL", skin.deep, 1, skin.accent, 1)
	l.hit:ClearAllPoints()
	l.hit:SetPoint("TOPLEFT", 0, y + more) l.hit:SetSize(paneW, 30 + more)
	rawset(l.hit, "id", id)
	l.a:Show() l.b:Show() l.trough:Show() l.bar:SetShown(share > 0) l.hit:Show()
	return y - 36
end
local function named(id)
	local name, _, q = F.info(id)
	return NR.hex((itemInk(q))) .. name .. "|r"
end

local function drawDrawer(d, h)
	local skin = skinNow()
	local c = d.body
	for _, l in ipairs(d.lines) do l.a:Hide() l.b:Hide() l.bar:Hide() l.trough:Hide() l.hit:Hide() end
	for _, t in ipairs({ d.per, d.say[1], d.say[2], d.say[3], d.change, d.age, d.up, d.head, d.head2, d.explain, d.note, d.go, d.where, d.look, chart, d.ranges[1], d.ranges[2] }) do t:Hide() end
	d.bigAt = false
	d.big:shown(false)
	local f, m, id = picked and picked.farm, picked and picked.foe, picked and picked.id
	-- a different thing picked: from its top. Its words are simply there: blanked and faded in, they flashed
	local key = f or m or id or false
	if key ~= rawget(d, "key") then
		rawset(d, "key", key)
		d.off = 0
	end
	-- the name, over the foot of its picture; an item's stands higher, beside its icon
	local headY = floor(max(56, min(170, h * 0.1875)))
	local tall = f or m
	local ny, x = tall and headY + 18 or 45, id and 58 or 0
	d.ic:SetShown(id and true or false)
	d.name:ClearAllPoints() d.sub:ClearAllPoints()
	d.name:SetPoint("LEFT", d, "TOPLEFT", x, -ny)
	d.sub:SetPoint("LEFT", d, "TOPLEFT", x, -(ny + (tall and 29 or 26)))
	local top = tall and headY + 64 or 98
	local y
	local function name(t, sub, ink, short)          -- `short`: the same line said shorter, for a pane it is too long for
		d.name:SetText(t) d.sub:SetText(sub)
		if short and (d.sub:GetStringWidth() or 0) > paneW - x then d.sub:SetText(short) end
		if tall then K.shrink(d.name, paneW - x, { "page", "big", "pane", "title", "head", "body" }) else K.shrink(d.name, paneW - x - 22, { "big", "pane", "title", "head", "body" }) end
		d.name:SetWidth(paneW - x) d.sub:SetWidth(paneW - x)
		K.ink(d.name, ink) K.ink(d.sub, skin.soft)
	end
	if f then
		-- one of your farms: how it went, and back to where it started
		name(F.zoneName(f.m) or "Your farm", ("Your farm, %s%s%d min"):format(day(f.t), date and ", " or "", mins(f.s)), skin.words.place)
		drawSky("farm", nil, f, headY)
		local r = tab == "now" and F.ranked[f]          -- "For you now": the hour its row says
		y = hourOf(d, r and r.hour or floor(f.v * 3600 / max(1, f.s)), {
			r and r.n > 1 and ("%s over %d visits, %d min."):format(money(r.v, nil, true), r.n, mins(r.s))
				or ("%s in all, %s of it in coins."):format(money(r and r.v or f.v, nil, true), money(f.c or 0, nil, true)), "An estimate: loot at its price." })
		if r and r.lucky then fitWho(d.say[2], "Lucky ", (F.info(r.lucky)), " isn't counted in the hourly gold.", paneW) end
		if f.top and f.top[1] then
			y = y - 22
			heading(d.head, "What it brought in", y)
			y = y - 32
			for k = 1, #f.top, 2 do
				local all = (F.worth(f.top[k]) or 0) * f.top[k + 1]
				y = barLine(d, (k + 1) / 2, y, f.top[k + 1] .. " " .. named(f.top[k]), all > 0 and ("about " .. money(all, nil, true)) or "", all / max(1, f.v), f.top[k])
			end
		end
		if f.m and f.x then goTo(d, "Take me back there", nil, function() lead(f) end) end
	elseif m then
		-- a foe worth farming: what a body is worth, what it drops, and where they stand
		local hour, how, each, _, rare, kills, few = F.foeHour(m)
		local zone = F.zoneName(m.map)
		name(m.name, ("Level %s, %s %s%s|r"):format(m.low == m.high and m.low or (m.low .. "-" .. m.high), m.seen and "seen by players in" or ("about " .. m.count .. " of them in"), NR.hex(skin.words.place), zone or "?"), skin.words.who,
			("Level %s, %s%s|r"):format(m.low == m.high and m.low or (m.low .. "-" .. m.high), NR.hex(skin.words.place), zone or "?"))
		drawSky("foe", m.map, m, headY)
		y = hourOf(d, hour, { money(each) .. (rare and " a kill, coins not counted," or " a kill,"),
			("at %d kills an hour (%s)."):format(kills, few and "all that respawn" or how == "pace" and "your pace in this zone"
				or how == "other" and "a guess from your other farms" or "a guess"),
			rare and "" or "Coins they carry come on top." }) - 38
		if (d.say[2]:GetStringWidth() or 0) > paneW then      -- the smallest book: the short of it
			d.say[2]:SetText(("at %d kills an hour (%s)."):format(kills, few and "all there are" or how == "pace" and "your pace" or "a guess"))
		end
		if rare then fitWho(d.say[3], "Plus a small chance of ", (F.info(rare)), ".", paneW) end
		heading(d.head, "What it drops that sells", y)
		y = y - 32
		local rows, worth = {}, {}
		F.foeWorth(m, kills, worth)
		for _, dr in ipairs(m.drops) do rows[#rows + 1] = { dr[1], F.dropChance(m, dr), worth[dr[1]] or 0 } end
		if m.grey > 0 then rows[#rows + 1] = { false, 0, m.grey } end
		table.sort(rows, function(a, b) if a[3] ~= b[3] then return a[3] > b[3] end return (a[1] or 0) < (b[1] or 0) end)
		for k, row in ipairs(rows) do
			local what = row[1] and ("%s  %s%s|r"):format(named(row[1]), NR.hex(skin.sub), chance(row[2])) or "Grey items, sold to a shop"
			y = barLine(d, k, y, what, row[3] > 0 and (money(row[3]) .. " a kill") or "", row[3] / max(1, each), row[1] or nil)
		end
		goTo(d, "Show where they are", zone or "the zone", function() if not F.mapFoe(m) then showZone(m.map) end end)
	elseif id then
		local e = F.entry(id)
		local title, icon, quality = F.info(id)
		local ink, q = itemInk(quality)
		d.ic:set(icon, q and ink or nil, skin)
		ringed(d.ic, q and ink or nil, skin)
		rawset(d, "tipId", id)
		local need = e and e.need and ((e.kind == "herb" and "Herbalism " or "Mining ") .. e.need) or nil
		name(title, (F.KINDS[e and e.kind or "other"] or "Loot") .. (need and (", needs " .. need) or ""), ink, need)
		-- where it comes from first: that is what farming is about; the price follows
		local price, from, age = F.price(id)
		local wf = whereFrom(e, id, price and WHERE_MAX or 10)
		heading(d.head2, e and e.node and "Where it grows on your side of the sea" or "Where it comes from", 0)
		size(d.head2, "head", -1.5)
		if (d.head2:GetStringWidth() or 0) > paneW then d.head2:SetText("Where it grows") end
		y = -28
		local step = #wf > 4 and 21 or 23
		for k, row in ipairs(wf) do
			local l = lineOf(d, k)
			l.b:SetText(row[4])
			local rightW = ceil(l.b:GetStringWidth() or 0)
			local room = paneW - rightW - (rightW > 0 and 10 or 0)
			local ink = row[5] and NR.hex(skin.words[row[5]]) or ""
			local who = row[1] .. ink .. row[2] .. (ink ~= "" and "|r" or "")
			l.a:SetText(who .. row[3])
			local place = row[3]:match("^(.-), [^,]+$")          -- not on one line: who and what they are, and under it the place
			if (l.a:GetStringWidth() or 0) > room and place then l.a:SetText(who .. place .. "\n" .. row[3]:sub(#place + 3)) end
			l.a:ClearAllPoints() l.b:ClearAllPoints()
			local more = wrapIn(l.a, room)
			l.a:SetPoint("LEFT", c, "TOPLEFT", 0, y - 11.5 - more / 2)
			l.b:SetPoint("RIGHT", c, "TOPLEFT", paneW, y - 11.5)
			K.ink(l.a, skin.sub) K.ink(l.b, skin.soft)
			l.a:Show() l.b:Show()
			y = y - step - (more > 0 and more + 4 or 0)
		end
		if #wf == 0 then
			d.explain:SetText("I don't know where this one comes from yet.")
		else
			--
			local chances, forQuest = false, false
			for _, src in ipairs(whereBuf) do forQuest = forQuest or src.how == "forquest" or src.quest end
			for _, row in ipairs(wf) do chances = chances or row.chance ~= nil end
			d.explain:SetText(chances and forQuest and "Only drops while you have the quest." or "")
		end
		if (d.explain:GetText() or "") ~= "" then
			local more = wrapIn(d.explain, paneW)
			d.explain:ClearAllPoints() d.explain:SetPoint("LEFT", c, "TOPLEFT", 0, y - 12 - more / 2)
			y = y - more
			K.ink(d.explain, skin.dim) d.explain:Show()
			y = y - 21
		end
		local spot
		for _, row in ipairs(wf) do
			if row.map then
				spot = row.map
				local giver = row.how == "quest" or row.how == "given" or (row.how == "forquest" and not wf[2])
				goTo(d, giver and "Show who gives the quest" or "Show where to farm it", row.zone or "the zone", function() if not F.mapIt(id, spot) then showZone(spot) end end)
				break
			end
		end
		drawSky("item", spot)
		-- then its price
		y = y - 19
		if not price then
			-- nothing to chart yet: one quiet line, and the room goes to the sources above
			local no = F.sellOf(id) == 0 and "Vendors don't buy this one." or nil
			d.note:SetText(no and wf[1] and wf[1].how == "forquest" and no      -- (a quest's own thing: nobody sells it either)
				or (no and no .. "\n" or "") .. (F.hasSource() and (NR.auction.on() and "No price yet. Auctionator learns it when it scans the auction house." or "No price yet. Open the auction house once to get it.")
				or "No price yet. Click \"Get prices\" at the auction house."))
			d.note:ClearAllPoints() d.note:SetPoint("TOPLEFT", 0, y) d.note:SetWidth(paneW)
			K.ink(d.note, skin.sub) d.note:Show()
			y = y - ceil(d.note:GetStringHeight() or 18)
		else
			local pts = F.history(id)
			local usual, _, _, change = F.stats(id, pts)
			local w = d.big:lay(price, 44, -1, 40 - y, skin.text)
			d.per:ClearAllPoints() d.per:SetPoint("LEFT", c, "TOPLEFT", w + 8, y - 33)
			d.bigAt = -y
			d.per:SetText("each") K.ink(d.per, skin.soft) d.per:Show()
			if change then
				local p = pct(change)
				d.change:SetText(p .. " since your last visit")
				d.change:ClearAllPoints() d.change:SetPoint("RIGHT", c, "TOPLEFT", paneW, y - 30)
				K.ink(d.change, dir(change, skin))
				if w + 50 + ceil(d.change:GetStringWidth() or 0) > paneW then d.change:SetText(p) end
				d.change:Show()
			end
			local listed, seen = F.listed(id), ago(age)
			d.up:SetText(listed and (NR.hex(skin.soft) .. listed .. "|r up for sale") or "up for sale: not seen")
			d.up:ClearAllPoints() d.up:SetPoint("RIGHT", c, "TOPLEFT", paneW, y - 61)
			d.age:SetText(("From %s%s"):format(from == "your visit" and "your own visit" or from == "vendor" and "a vendor" or from, seen and (", seen " .. seen) or ""))
			d.age:ClearAllPoints() d.age:SetPoint("LEFT", c, "TOPLEFT", 0, y - 61)
			K.ink(d.up, skin.sub) K.ink(d.age, skin.sub)
			d.up:Show() d.age:Show()
			if ceil(d.age:GetStringWidth() or 0) + ceil(d.up:GetStringWidth() or 0) + 12 > paneW then      -- a narrow pane: one under the other
				d.up:ClearAllPoints() d.up:SetPoint("LEFT", c, "TOPLEFT", 0, y - 79)
				y = y - 18
			end
			y = y - 89
			-- the chart, its range at the right of its heading, as tall as the room left allows
			heading(d.head, "Price at your visits", y)
			size(d.head, "head", -1.5)
			local bx = paneW
			for i = #d.ranges, 1, -1 do
				local b = d.ranges[i]
				b:SetWidth(ceil(b.t:GetStringWidth() or 40))
				b:ClearAllPoints()
				b:SetPoint("TOPRIGHT", c, "TOPLEFT", bx, y - 1)
				bx = bx - (b:GetWidth() or 50) - 16
				b.rest = range == b.days and "text" or "sub"
				K.ink(b.t, skin[b.rest])
				K.paint(b.under, skin.accent, range == b.days and 1 or 0)
				b:Show()
			end
			if (d.head:GetStringWidth() or 0) > bx then d.head:SetText("Price") end
			y = y - 30
			-- sell it, or vendor it: where it fetches more, after the auction house's cut
			local where, ah, vend = F.verdict(id)
			local said = 0
			if where then
				d.note:SetText(where == "auction"
					and (("Best sold at the auction house: %s after the cut.%s"):format(money(ah), vend > 0 and ("\nA vendor gives " .. money(vend) .. ".") or ""))
					or ("Best sold to a vendor: %s.%s"):format(money(vend), ah and ("\nThe auction house gives " .. money(ah) .. " after the cut.") or ""))
				d.note:SetWidth(paneW)
				K.ink(d.note, skin.sub) d.note:Show()
				said = ceil(d.note:GetStringHeight() or 36) + 17
			end
			local ch = floor(max(100, min(200, h - 98 - 80 + y - said)))
			chart:ClearAllPoints()
			chart:SetPoint("TOPLEFT", c, "TOPLEFT", 0, y)
			chart:Show()
			FB.plot(chart, pts, usual, paneW, ch)
			y = y - ch
			if where then
				d.note:ClearAllPoints() d.note:SetPoint("TOPLEFT", 0, y - 17)
				y = y - said
			end
		end
	else
		-- nothing picked, nothing to pick: what to do first
		name("Worth farming", "Prices from your own auction house visits", skin.head, "Prices from your own visits")
		drawSky()
		d.note:SetText(F.hasSource() and "The auction house is where players sell things to each other. You'll find one in the big cities. Visit it once and I'll learn the prices. Then click an item here to see how its price changes."
			or "The auction house is where players sell things to each other. You'll find one in the big cities. Open it and click Get prices, and I'll know what things sell for.")
		d.note:ClearAllPoints() d.note:SetPoint("TOPLEFT", 0, 0) d.note:SetWidth(paneW)
		K.ink(d.note, skin.sub) d.note:Show()
		y = -ceil(d.note:GetStringHeight() or 36)
	end
	if not id then size(d.head, "head", 0) end
	-- the thing itself, looked for in Auctionator
	if id and NR.auction.canLook(id) then
		d.look.what = (F.info(id))
		d.look:SetWidth(ceil(d.look.t:GetStringWidth() or 180))
		d.look.rest = "sub"
		K.ink(d.look.t, skin.sub)
		d.look:Show()
	end
	-- the window those words are read through, and how far it can go
	local under = d.look:IsShown() and 16 or 0
	d.go:ClearAllPoints() d.go:SetPoint("BOTTOMLEFT", 0, 30 + under)
	local foot = d.go:IsShown() and 78 + under or under > 0 and 46 or 14
	local room = max(40, h - top - foot)
	if d.bigAt and room > d.bigAt and room < d.bigAt + 56 then room = max(40, d.bigAt) end      -- (never the big price sliced through)
	d.view:ClearAllPoints()
	d.view:SetPoint("TOPLEFT", -6, -top)
	d.view:SetSize(paneW + 6 + 34, room)
	c:SetSize(paneW, max(1, -y))
	d.over = max(0, ceil(-y - room))
	if d.over < 6 then d.over = 0 end
	d.off = min(d.off, d.over)
	FB.scrolled()
end

-- ---------------------------------------------------------------- the page
-- The line that says how the farm going on is doing, and the way to start or stop one.
local waiting = false
local function drawRun(page)
	local skin, tm = skinNow(), page.timer
	local on = tab ~= "items"
	local timing = F.timing()
	local secs, value = F.current()
	local going = on and secs and true or false
	page.run:SetShown(on) tm:SetShown(on)
	page.dot:SetShown(going) page.glow:shown(going)
	if not on then return end
	page.run:ClearAllPoints()
	page.run:SetPoint("LEFT", page, "TOPLEFT", B.INK_L + (going and 18 or 0), -145)
	page.run:SetText(not going and "No farm running." or ("Your farm so far: %s in %s%d min|r"):format(money(value, skin.soft, true), NR.hex(skin.soft), mins(secs)))
	K.ink(page.run, going and skin.sub or skin.dim)
	tm.t:SetText(timing and "Stop the farm" or "Start a farm")
	if going and 18 + (page.run:GetStringWidth() or 0) + 14 + (tm.t:GetStringWidth() or 0) > listW then
		page.run:SetText((page.run:GetText() or ""):gsub("^Your farm so far", "So far"))
	elseif not going and not (F.pace("herb") or F.pace("ore") or F.killPace()) then      -- nothing learned yet: what one farm gives
		page.run:SetText("No farm running. Start one and I'll count what you earn.")
		if (page.run:GetStringWidth() or 0) + 14 + (tm.t:GetStringWidth() or 0) > listW then page.run:SetText("Farm once and it learns your pace.") end
		if (page.run:GetStringWidth() or 0) + 14 + (tm.t:GetStringWidth() or 0) > listW then page.run:SetText("No farm running.") end      -- the smallest book
	end
	K.paint(page.dot, skin.accent)
	page.glow:lay(B.INK_L - 34, B.INK_L + 4, 170, -127, 36)
	page.glow:tint(skin.accent, 0.26)
	tm:SetWidth(ceil(tm.t:GetStringWidth() or 70))
	tm:ClearAllPoints()
	tm:SetPoint("RIGHT", page, "TOPLEFT", B.INK_L + listW, -145)
	tm.rest = timing and "text" or "sub"
	K.ink(tm.t, skin[tm.rest])
	K.paint(tm.under, skin.accent, timing and 1 or 0)
	tm.tipText = timing and "Stop and save it to your farms. Quests and breaks don't end it."
		or "Click this before you go out collecting. I'll count what you earn until you click Stop the farm, and save it under Your farms. Quests and breaks don't end it."
	-- while you look, the minutes stay true: this line alone is written again, twice a minute
	if going and not waiting and C_Timer then
		waiting = true
		C_Timer.After(30, function()
			waiting = false
			if B.isOpen("farm") then drawRun(page) end
		end)
	end
end

-- One quiet line under the title: as many whole sentences as fit, or the first part of the first.
local function note(page, text)
	local n = page.note
	n:SetWidth(listW + 20)
	n:SetText(text)
	local keep = text
	while (n:GetStringWidth() or 0) > listW + 6 do
		local cut
		for at in keep:gmatch("()[%.:,]%s") do cut = at end
		if not cut or cut < 2 then return end
		keep = keep:sub(1, cut - 1)
		n:SetText(keep .. ".")
	end
end

-- the figures over the farms' chart: how many, what they came to, and the best hour
local function drawFigures(page, all)
	local skin = skinNow()
	local sum, best = 0, 0
	for _, it in ipairs(all) do sum = sum + it.f.v best = max(best, it.hour) end
	local x, gap = B.INK_L, max(14, min(34, floor(listW * 0.075)))
	for i, t in ipairs(page.figs) do
		local w = t.f:lay(i == 1 and #all or i == 2 and sum or hourly(best), listW < 330 and 21 or 27, x, 198, skin.soft, i == 1)
		t.k:SetText(i == 1 and (#all == 1 and "saved farm" or "saved farms") or i == 2 and "in all" or listW < 330 and "best hour" or "an hour at your best")
		t.k:ClearAllPoints()
		t.k:SetPoint("LEFT", page, "TOPLEFT", x, -213)
		K.ink(t.k, skin.sub)
		x = x + max(w, ceil(t.k:GetStringWidth() or 40)) + gap
	end
end

local function draw(page)
	local skin = skinNow()
	local right = B.INK_L + listW                 -- where the list's words end
	page.tabs:refresh()
	local table_ = tab == "items"
	-- the search, at the right of the tabs; on a narrow page under them
	local sb, down = page.search, 0
	sb:SetShown(table_) sb.icon:SetShown(table_)
	page.tabs:lay(listW)
	if table_ then
		local beside = listW - (page.tabs:GetWidth() or 200) - 24 >= 110
		down = beside and 0 or 38
		sb:SetWidth(beside and min(172, listW - page.tabs:GetWidth() - 24) or listW)
		sb:ClearAllPoints()
		sb:SetPoint("RIGHT", page, "TOPLEFT", right, -112 - down)
		sb.look(sb)
		if sb.GetText and sb:GetText() ~= query and not sb.focused then sb:SetText(query) end
		sb.hint:SetShown(query == "")
	end
	-- the kinds, on as many lines as they need
	local x, y, gap = B.INK_L, 147 + down, 18
	for _, b in ipairs(page.filters) do
		local w = ceil(b.t:GetStringWidth() or 30)
		if x + w > right + 2 then x, y = B.INK_L, y + 22 end
		b:SetWidth(w)
		b:ClearAllPoints()
		b:SetPoint("LEFT", page, "TOPLEFT", x, -y)
		x = x + w + gap
		b:SetShown(table_)
		b.rest = b.key == kind and "warm" or "sub"
		K.ink(b.t, skin[b.rest])
	end
	-- the column names over the Items table; clicking one sorts by it
	for key, h in pairs(page.heads) do
		local on = sortBy == key
		h:SetShown(table_ and (key ~= "spark" or colSpark() > 0))
		h:SetWidth(ceil(h.t:GetStringWidth() or 40))
		h:ClearAllPoints()
		if key == "name" then h:SetPoint("LEFT", page, "TOPLEFT", B.INK_L, -(y + 28))
		else h:SetPoint("RIGHT", page, "TOPLEFT", right - (key == "each" and colChange() + colSpark() or key == "change" and (colChange() > 0 and colSpark() or 52) or 0), -(y + 28)) end
		h.rest = on and "text" or "dim"
		K.ink(h.t, skin[h.rest])
		if h.mark then h.mark:SetShown(on) K.paint(h.mark, skin.text) end
	end
	drawRun(page)
	local learned = F.pace("herb") or F.pace("ore") or F.killPace()
	note(page, table_ and (query ~= "" and "Items by that name, best match first. Esc clears it."
			or "Where things drop, how often, and what they sell for. Search any item by name.")
		or tab == "farms" and "Your saved farms: gold an hour, what you got, and how to get back there."
		or (learned and "Rough gold an hour. Your own farms come first, the rest is a guess from your pace."
		or "About how much gold each makes in an hour. These are guesses until you farm once."))
	local all = itemRows()
	if not picked or (picked.id and not F.entry(picked.id)) then
		for _, it in ipairs(all) do if not it.head then picked = it.f and { farm = it.f } or (it.m and { foe = it.m } or { id = it.id }) break end end
	end
	local top = table_ and y + 38 or 170
	-- Your farms: how they went, as three figures and a chart over the list (the farm you picked ringed)
	local farms = tab == "farms" and #all > 0
	farmChart:SetShown(farms) page.latest:SetShown(farms) page.latestSay:SetShown(farms)
	for _, t in ipairs(page.figs) do t.k:SetShown(farms) if not farms then t.f:shown(false) end end
	if farms then
		drawFigures(page, all)
		local ch = floor(max(92, min(200, pageH * 0.234)))
		farmChart:ClearAllPoints()
		farmChart:SetPoint("TOPLEFT", page, "TOPLEFT", B.INK_L, -229)
		FB.plotFarms(farmChart, picked and picked.farm, listW, ch)
		top = 229 + ch + 10
		page.latest:ClearAllPoints() page.latestSay:ClearAllPoints()
		page.latest:SetPoint("LEFT", page, "TOPLEFT", B.INK_L, -(top + 11))
		page.latestSay:SetPoint("RIGHT", page, "TOPLEFT", right, -(top + 13))
		size(page.latest, "head", -1)
		K.ink(page.latest, skin.text) K.ink(page.latestSay, skin.sub)
		top = top + 26
	end
	list:ClearAllPoints()
	list:SetPoint("TOPLEFT", 0, -top)
	list:SetSize(right + 18, max(40, pageH - top - 1))
	list.tall, list.items = max(40, pageH - top - 1), all
	list:draw()
	page.empty:SetShown(#all == 0)
	if #all == 0 then
		page.empty:ClearAllPoints()
		page.empty:SetPoint("TOPLEFT", page, "TOPLEFT", B.INK_L, -(top + 10))
		page.empty:SetWidth(listW)
		page.empty:SetText(tab == "now" and "Nothing here yet, and that's fine early on. Learn Herbalism or Mining, and the plants or ore worth collecting for you show up here. Or fight enemies in one area for a while, and I'll learn what pays for you."
			or tab == "farms" and "No saved farms yet. Click Start a farm before you go out collecting, and Stop the farm when you're done. After two minutes or more I save what you earned and where, so you can go back to the good spots."
			or (query ~= "" and "No item by that name." or "Nothing to show."))
		K.ink(page.empty, skin.sub)
	end
	drawer:ClearAllPoints()
	drawer:SetPoint("TOPLEFT", page, "TOPLEFT", paneX, 0)
	drawer:SetSize(pageW - paneX, pageH)
	drawDrawer(drawer, pageH)
end

-- The room, shared out: the list's words, a gap, the pane's words.
local function layout(_, w, h)
	pageW, pageH = w, h
	local gap = floor(max(24, min(56, w * 0.052)))
	local room = w - B.INK_L - B.PANE_R - gap
	paneW = floor(max(210, min(440, room * 0.4215)))
	listW = room - paneW
	paneX = B.INK_L + listW + gap
end

local function build(page)
	page.tabs = K.choice(page, { { "now", "For you now", "What is worth farming, best first." }, { "items", "Items", "Everything worth farming, and its price." },
		{ "farms", "Your farms", "Your saved farms, and how they went." } },
		22, function() return tab end, function(v) tab = v picked = nil if list then list.offset = 0 end B.redraw() end)
	page.tabs:SetPoint("TOPLEFT", B.INK_L, -100)
	page.filters = {}
	for i, fl in ipairs(FILTERS) do
		local b = K.textButton(page, fl[2], 40, "small", nil, function() kind = fl[1] picked = nil list.offset = 0 B.redraw() end)
		b.key = fl[1]
		b:SetHeight(22)
		page.filters[i] = b
	end
	page.heads = {}
	for key, word in pairs({ name = "Item", each = "Each", change = "Change", spark = "30 days" }) do
		local h = K.textButton(page, word, 50, "tiny", key ~= "spark" and "Sort by this." or nil, function()
			if key ~= "spark" then sortBy = key B.redraw() end
		end)
		h:SetHeight(20)
		h.mark = false
		if key ~= "spark" then
			h.mark = K.glyph(h, "unfold", 10, "OVERLAY")
			h.mark:SetPoint(key == "name" and "LEFT" or "RIGHT", h, key == "name" and "RIGHT" or "LEFT", key == "name" and 5 or -4, 0)
		end
		page.heads[key] = h
	end
	-- a farm you time yourself: Start, play as long as you like, Stop
	page.glow = wash(page)
	page.dot = K.glyph(page, "dot", 8, "ARTWORK")
	page.dot:SetPoint("CENTER", page, "TOPLEFT", B.INK_L + 4, -145)
	page.run = K.text(page, "small")
	page.run:SetWordWrap(false)
	page.timer = K.textButton(page, "Start a farm", 90, "small", nil, function()
		if F.timing() then F.finish() else F.start() end
	end)
	page.timer:SetHeight(22)
	page.timer.under = K.flat(page.timer, "ARTWORK")
	K.thin(page.timer.under, "h", 1.5)
	page.timer.under:SetPoint("BOTTOMLEFT", 0, -1) page.timer.under:SetPoint("BOTTOMRIGHT", 0, -1)
	-- the Items tab's search: any item in the game by name
	local e = CreateFrame("EditBox", nil, page)
	page.search = e
	e:SetHeight(30)
	if e.SetAutoFocus then e:SetAutoFocus(false) end
	if e.SetMaxLetters then e:SetMaxLetters(40) end
	if e.SetTextInsets then e:SetTextInsets(33, 10, 0, 0) end
	e.icon = K.glyph(e, "search", 14)
	e.icon:SetPoint("CENTER", e, "LEFT", 18, 0)
	e.hint = K.text(e, "small")
	e.hint:SetPoint("LEFT", 33, 0) e.hint:SetPoint("RIGHT", -4, 0)
	e.hint:SetWordWrap(false)
	e.hint:SetText("Find any item")
	e.focused = false
	-- a well sunk in the ground, its foot lit while you type
	local function look(self)
		local skin = skinNow()
		K.glassPiece(self, "well", "panel", 24, 8, "BACKGROUND", 1):set(nil, 0, 0, 0, skin.light and 0.09 or 0.38)
		local l = self.focused and skin.accent or skin.line
		K.glassPiece(self, "edge", "rim", 24, 8, "BORDER", 1):set(nil, l[1], l[2], l[3], self.focused and 0.7 or 0.1)
		K.paint(self.icon, self.focused and skin.accent or skin.sub)
		if self.SetTextColor then K.ink(self, skin.text) end
		K.ink(self.hint, skin.dim)
		if self.SetFont then local t = K.typeOf("small", skin) K.setFont(self, t[1], t[2]) end
	end
	e.look = look
	e:SetScript("OnEscapePressed", function(self)
		if query ~= "" then self:SetText("") FB.search("") elseif self.ClearFocus then self:ClearFocus() end
	end)
	e:SetScript("OnEnterPressed", function(self) if self.ClearFocus then self:ClearFocus() end end)
	e:SetScript("OnTextChanged", function(self, user)
		local txt = (self.GetText and self:GetText()) or ""
		self.hint:SetShown(txt == "")
		if user and txt ~= query then FB.search(txt) end
	end)
	e:SetScript("OnEditFocusGained", function(self) self.focused = true look(self) end)
	e:SetScript("OnEditFocusLost", function(self) self.focused = false look(self) end)
	e:Hide()
	page.empty = K.text(page, "small")
	page.empty:SetWordWrap(true)
	page.figs = {}
	for i = 1, 3 do page.figs[i] = { f = figure(page), k = K.text(page, "small") } end
	page.latest, page.latestSay = K.text(page, "head"), K.text(page, "note", "OVERLAY", "RIGHT")
	page.latest:SetText("Latest first") page.latestSay:SetText("an hour")
	list = makeList(page)
	farmChart = makeChart(page)
	farmChart:Hide()
	sky = makeSky(page)
	drawer = makeDrawer(page)
	page.note:ClearAllPoints()
	page.note:SetPoint("TOPLEFT", B.PAD, B.NOTE_Y)
	-- another theme while you look: everything is drawn again in its colours
	NR.onSkin(function() if B.isOpen("farm") then B.redraw() end end)
	layout(page, pageW, pageH)
end

F.page = { build = build, layout = layout, draw = draw,
	opened = function() if list then list.offset = 0 end if model then rawset(model, "shows", nil) end end,
	-- another page hands you one item
	focus = function(_, id) if F.entry(id) then tab, picked = "items", { id = id } end end }

function FB.pick(it) picked = it end
-- Search the Items tab (the box, or a picture scene)
function FB.search(text)
	query = text or ""
	picked = nil
	if list then list.offset = 0 end
	if B.isOpen("farm") then B.redraw() end
end
function FB.tab(t) tab = t picked = nil if list then list.offset = 0 end end
function FB.range(d) range = d end
function FB.farmChart() return farmChart end
function FB.drawer() return drawer end
