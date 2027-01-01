-- Embertrace Pages (loaded on demand): the rare book. A page of the book that lists the rares the
-- game has shown you (Rares.lua writes them down, never a guess from data). The picked one stands large on the
-- map where you last saw it, with its likeness where the game has one, its place and its drops; at the right
-- every rare seen, the latest first. Click one and the arrow points at where you saw it; click it again to give
-- the arrow back.
-- Light: this is loaded and the page built the first time it is opened (NakisEmber/Polish.lua puts
-- it on the rail), the drops are read from the quest database (LoadOnDemand) only then, and
-- nothing runs while the page is shut.

local NR = _G.EmbertracePagesHost
if not NR then return end
local K, D, J = NR.kit, NR.dusk, NR.journey
local RB = {}
NR.rareBook = RB

local ROW_H = 58
local DROPS = 2            -- items named for each rare
local rows, list = nil, {}
local function clock() local t = time or (os and os.time) return t and t() or 0 end

-- "just now", "12 min ago", "2 h ago", "yesterday", "5 days ago"
function RB.ago(secs)
	secs = math.max(0, math.floor(secs or 0))
	if secs < 60 then return "just now" end
	if secs < 3600 then return ("%d min ago"):format(math.floor(secs / 60)) end
	if secs < 86400 then return ("%d h ago"):format(math.floor(secs / 3600)) end
	local days = math.floor(secs / 86400)
	return days == 1 and "yesterday" or ("%d days ago"):format(days)
end

-- What the quest database says each rare drops: { [name] = { { item, pct }, ... } }, best first.
-- Read once for the names in the book, again only when a new name comes in.
local drops, dropsFor = {}, ""
function RB.drops(names)
	local key = table.concat(names, "\1")
	if key == dropsFor then return drops end
	dropsFor, drops = key, {}
	local D = NR.qdb
	if not (D and D.load and D.load() and NakisRoadItemDrops) then return drops end
	local want = {}
	for _, n in ipairs(names) do want[n] = true end
	for item, by in pairs(NakisRoadItemDrops) do
		for _, r in ipairs(by) do
			local who = r[3]
			if who and want[who] then
				local got = drops[who] or {}
				drops[who] = got
				local have
				for _, g in ipairs(got) do if g[1] == item then have = g break end end
				if not have then got[#got + 1] = { item, r[2] or 0 } elseif (r[2] or 0) > have[2] then have[2] = r[2] end
			end
		end
	end
	for _, got in pairs(drops) do table.sort(got, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end) end
	return drops
end

local waiting, asked = false, {}
local function itemName(id)
	local get = GetItemInfo or (C_Item and C_Item.GetItemInfo)     -- Forever has only the second
	local name = get and get(id)
	if type(name) == "string" then return name end
	asked[id] = (asked[id] or 0) + 1
	if asked[id] > 2 then return end           -- an item the game never names: stop asking, no endless redraws
	if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
	if not waiting and C_Timer then            -- the game sends the name a moment later: draw once more then
		waiting = true
		C_Timer.After(1, function() waiting = false if NR.book.isOpen("rares") then NR.book.redraw() end end)
	end
end

-- The first DROPS of them the game already knows the names of: { { id, name }, ... }
local function known(got)
	local out = {}
	for _, g in ipairs(got or {}) do
		local n = itemName(g[1])
		if n then out[#out + 1] = { g[1], n } end
		if #out >= DROPS then break end
	end
	return out
end
-- "Gorefang's Hide and Matted Mane"
function RB.dropText(got)
	local out = known(got)
	return out[1] and out[1][2] .. (out[2] and " and " .. out[2][2] or "") or nil
end

-- The rares in the book, the one seen last on top.
function RB.list()
	local book = NR.rares and NR.rares.book and NR.rares.book() or {}
	local out = {}
	for _, r in ipairs(book) do out[#out + 1] = r end
	table.sort(out, function(a, b) return (a.t or 0) > (b.t or 0) end)
	return out
end

local function mapName(m)
	local info = m and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(m)
	return info and info.name
end

-- The place as the map strip writes it: "Desolace", " 52.0, 61.0"
local function place(r)
	return r.z or mapName(r.m) or "somewhere", (r.x and r.y) and (" %.1f, %.1f"):format(r.x, r.y) or ""
end
-- All of it in one line, for the tooltip: "Desolace 52.0, 61.0, drops Gorefang's Hide"
function RB.where(r, drop, pg)
	local z, at = place(r)
	local text = z .. at
	if drop then
		local c = pg and NR.wordInk and NR.hex(NR.wordInk("item", pg)) or ""
		text = text .. ", drops " .. c .. drop .. (c ~= "" and "|r" or "")
	end
	return text
end

-- Is the arrow on this rare's spot now?
local trip
function RB.leading(r) return trip ~= nil and NR.arrow and NR.arrow.trip == trip and trip.name == r.n end

function RB.lead(r)
	local A = NR.arrow
	if not (A and A.detour and r and r.m and r.x and r.y) then return end
	if RB.leading(r) then A.detour(nil) trip = nil return end
	A.detour({ r.m, r.x, r.y }, r.n)
	trip = A.trip
end

-- ---------------------------------------------------------------- what the page keeps
local picked             -- the name of the one you clicked
local stage, over, side, sideX, mainW, pageW, pageH, mapSpace, short, wide
local mark, tag, you, model
local cam = { x = 0, y = 0, ux = 1, uy = 1 }

-- The one the page is about: the one you picked, else the one the arrow is on, else the last one seen.
local function current()
	for _, r in ipairs(list) do if r.n == picked then return r end end
	for _, r in ipairs(list) do if RB.leading(r) then return r end end
	return list[1]
end
-- Is it close by right now (Rares.lua has it on the target list)?
local function here(r)
	local c = NR.rares and NR.rares.current and NR.rares.current()
	return c ~= nil and c.name == r.n
end

-- ---------------------------------------------------------------- what it drops, with the items' own pictures
local function iconOf(id)
	return (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)) or (GetItemIcon and GetItemIcon(id)) or nil
end
-- One line of up to two items, each with its picture. put(items, x, y, room, right): from x on, or ending at x;
-- a second name that has no room gives way to its picture alone.
local function dropLine(parent, role, size, gap)
	local l = { {}, {} }
	for _, d in ipairs(l) do
		d.i = D.icon(parent, size)
		d.t = K.text(parent, role)
		d.t:SetWordWrap(false)
	end
	function l:put(items, x, y, room, right, c, faint)
		local skin = NR.skin()
		local w, used = {}, -8
		for k = 1, 2 do
			local d, it = self[k], items[k]
			d.i:SetShown(it and true or false) d.t:SetShown(it and true or false)
			if it then
				d.i:set(iconOf(it[1]), c, skin)
				d.i:SetAlpha(faint and 0.85 or 1)
				d.t:SetText(it[2])
				K.ink(d.t, c, faint and 0.85 or 1)
				w[k] = size + gap + math.ceil(d.t:GetStringWidth() or 60)
				if k == 2 then
					if used + 8 + w[2] > room + 4 then d.t:Hide() w[2] = size else self[1].t:SetText(items[1][2] .. ",") end
				end
				used = used + 8 + w[k]
			end
		end
		if right then x = x - math.min(used, room) end
		for k = 1, #w do
			local d = self[k]
			d.i:ClearAllPoints() d.t:ClearAllPoints()
			d.i:SetPoint("LEFT", parent, "TOPLEFT", x, y)
			d.t:SetPoint("LEFT", parent, "TOPLEFT", x + size + gap, y)
			x = x + w[k] + 8
		end
		return used
	end
	return l
end

-- ---------------------------------------------------------------- its likeness
-- The game draws a creature by its number. The rare book keeps none, so the look-up data (loaded on demand) is
-- asked once for the name, and the answer is written beside it. No number, or no likeness in this client: the
-- page is whole without one.
local function creature(r)
	if r.id == nil and NR.lookup and NR.lookup.load and NR.lookup.load() then
		local id = NakisRoadLookup.idx:match("\n" .. r.n:lower():gsub("%p", "%%%0") .. "\tn(%d+)")
		r.id = tonumber(id) or false
	end
	return r.id or nil
end
local function likeness(r, room)
	if model == nil then
		local ok, m = pcall(CreateFrame, "PlayerModel", nil, over)
		model = ok and m and m.SetCreature and m or false
		if model then
			model:SetFrameLevel((over:GetFrameLevel() or 1) + 1)
			model.dark = D.lamp(over, 360, 300, "BACKGROUND", 4)
			model.dark:SetPoint("CENTER", model, "CENTER", 0, -10)
			model.dark:Hide()
			model:EnableMouse(false)
			model:SetAlpha(0)
			model:SetScript("OnModelLoaded", function(self)      -- seen only once the game has it
				if not self.is then return end
				if self.SetFacing then self:SetFacing(0.6) end
				self:SetAlpha(1)
				self.dark:Show()
			end)
			model:SetScript("OnHide", function(self) self.is = false self:SetAlpha(0) self.dark:Hide() end)
			over:HookScript("OnShow", function() if model.is == false and NR.book.isOpen("rares") then NR.book.redraw() end end)      -- (Alt+Z and back)
			model.is = false
		end
	end
	if not model then return end
	local id = room and r and creature(r)
	if not id then model:Hide() return end
	model:Show()
	model:SetSize(260, 230)
	model:SetPoint("BOTTOMRIGHT", over, "BOTTOMRIGHT", 0, 170)
	K.paint(model.dark, NR.skin().ground, 0.8)
	if model.is == id then return end
	model:SetAlpha(0) model.dark:Hide()
	model.is = id
	if not pcall(model.SetCreature, model, id) then model:Hide() end
end

-- ---------------------------------------------------------------- the map it was seen on
-- How much of what is drawn on the map shows at a spot: none under the title, the name or the list.
local function clear(x, y, foot)
	return math.max(0, math.min(1, (x - 8) / 24, (mapSpace - 34 - x) / 34, (y - 92) / 26, (foot - y) / 26))
end
-- The arrow's line from you to it, a soft bow of short strokes.
local way = {}
local function trail(x0, y0, x1, y1, foot, skin)
	local n = 0
	local dx, dy = x1 - x0, y1 - y0
	local d = math.sqrt(dx * dx + dy * dy)
	if x0 and d > 44 and over.CreateLine then
		local cx, cy = (x0 + x1) / 2 + dy * 0.16, (y0 + y1) / 2 - dx * 0.16
		local a, b, px, py = 13 / d, 1 - 19 / d, nil, nil
		local m = math.max(16, math.min(60, math.ceil(d / 14)))
		for i = 0, m do
			local s = a + (b - a) * i / m
			local x = (1 - s) ^ 2 * x0 + 2 * s * (1 - s) * cx + s * s * x1
			local y = (1 - s) ^ 2 * y0 + 2 * s * (1 - s) * cy + s * s * y1
			local see = px and math.min(clear(px, py, foot), clear(x, y, foot)) or 0
			if see > 0.02 then
				for k = 1, 2 do
					n = n + 1
					local l = way[n] or over:CreateLine(nil, "BORDER", nil, k)
					way[n] = l
					l:SetStartPoint("TOPLEFT", over, px, -py)
					l:SetEndPoint("TOPLEFT", over, x, -y)
					l:SetThickness(k == 1 and 8 or 3)
					local c = k == 1 and skin.accent or J.onMap(D.mix(D.mix(skin.deep, skin.accent, 0.6), skin.lit, i / m), skin)
					l:SetColorTexture(c[1], c[2], c[3], (k == 1 and 0.22 or 1) * see)
					l:Show()
				end
			end
			px, py = x, y
		end
	end
	for i = n + 1, #way do way[i]:Hide() end
end

-- Lays the map so that where you saw it stands clear of the words, and draws the mark on it.
local function paintMap(r, skin)
	local h = pageH
	local W, foot = mapSpace - 24, h - (short and 196 or 252)          -- where the name begins
	local at = NR.travel and NR.travel.here and NR.travel.here()
	local zone = r and r.m or not r and at and at[1] or nil
	local x, y = r and r.x, r and r.y
	if not r and at then x, y = at[2], at[3] end
	local mx, my = short and r and W * 0.76 or W * 0.5, math.max(short and 124 or 150, math.min(h * 0.3625, foot - 56))
	local function aim()
		local ux = math.max(W / (x and 0.46 or 1), h * 0.8 * 1.5 / (x and 0.6 or 1)) / 100
		cam.ux, cam.uy = ux, ux * (stage.chart.mh or 668) / (stage.chart.mw or 1002)
		-- the zone fills the page wherever it can: the spot gives way a little, never under the words
		cam.x = math.max(mx - W * 0.16 - (x or 50) * ux, math.min(mx + W * 0.16 - (x or 50) * ux, math.min(0, math.max(stage.w - 100 * ux, mx - (x or 50) * ux))))
		cam.y = math.max(my - 24 - (y or 50) * cam.uy, math.min(my + 24 - (y or 50) * cam.uy, math.min(0, my - (y or 50) * cam.uy)))
	end
	local tall = stage.chart.mh
	aim()
	local light = r and 1.15 or 0.7                      -- (no rare picked: the map rests)
	local mapped = J.lay(stage, cam, zone, skin, light)
	if stage.chart.mh ~= tall then aim() J.lay(stage, cam, zone, skin, light) end
	local on = r and mapped and x and y and true or false
	local X, Y = cam.x + (x or 0) * cam.ux, cam.y + (y or 0) * cam.uy
	local now = r and here(r)
	local c = now and skin.hand or NR.wordInk("who", skin)
	local pale = J.onMap(c, skin)
	for k, t in pairs(mark) do t:SetShown(on and (now and not short or k ~= "far" and k ~= "near")) end
	tag:SetShown(on) tag.back:SetShown(on)
	if on then
		mark.star:ClearAllPoints()
		mark.star:SetPoint("CENTER", over, "TOPLEFT", X, -Y)
		K.paint(mark.glow, c, now and 0.9 or 0.6)
		K.paint(mark.disc, skin.light and { 0.05, 0.06, 0.08 } or skin.hollow, 0.82)
		K.paint(mark.ring, pale)
		K.paint(mark.near, c, 0.55) K.paint(mark.far, c, 0.25)
		K.paint(mark.star, D.mix(pale, { 1, 1, 1 }, 0.5))
		tag:SetPoint("CENTER", mark.star, "CENTER", 0, now and not short and -60 or -28)
		tag:SetText(now and "Here right now" or "You saw it here")
		K.ink(tag, skin.light and (now and skin.hand or skin.text) or now and pale or J.onMap(skin.text, skin))
		K.paint(tag.back, skin.ground, skin.light and 0.95 or 0.66)
		tag.back:SetSize((tag:GetStringWidth() or 90) + (skin.light and 64 or 50), skin.light and 46 or 40)
	end
	-- the arrow is on it: the way there, and you
	local yx, yy
	if on and RB.leading(r) and at and at[1] == r.m then yx, yy = cam.x + at[2] * cam.ux, cam.y + at[3] * cam.uy end
	if yx then trail(yx, yy, X, Y, foot, skin) else for _, l in ipairs(way) do l:Hide() end end
	if not r and at and mapped then yx, yy = X, Y end
	local see = yx and clear(yx, yy, foot) > 0.5 or false
	you:SetShown(see) you.t:SetShown(see)
	if see then
		you:SetPoint("CENTER", over, "TOPLEFT", yx, -yy)
		K.paint(you, skin.light and { 1, 1, 1 } or skin.text)
		K.ink(you.t, J.onMap(skin.text, skin))
		if skin.light then you.t:SetShadowColor(0, 0, 0, 1) end
	end
end

-- ---------------------------------------------------------------- the picked rare
local function levelText(r) return r.l and "Level " .. r.l or "Level not known" end
local function drawHero(page, r, skin)
	local hero = page.hero
	hero:SetShown(r and true or false)
	if not r then return end
	local who, now, on = NR.wordInk("who", skin), here(r), RB.leading(r)
	hero.name:SetText(r.n)
	local f, room = K.typeOf("page", skin), short and stage.w * 0.76 - 90 or mainW
	K.setFont(hero.name, f[1], 40)          -- the page's own face, larger: this is what the page is about
	if short or (hero.name:GetStringWidth() or 0) > room then K.shrink(hero.name, room, { "page", "pane", "title", "body" }) end
	K.ink(hero.name, who)
	hero.st:SetText(levelText(r) .. (r.e and ", elite, " or ", ") .. (now and NR.hex(skin.hand) .. "close by right now|r" or "seen " .. RB.ago(clock() - (r.t or 0))))
	K.ink(hero.st, skin.text)
	local z, at = place(r)
	hero.place:SetText(NR.hex(NR.wordInk("place", skin)) .. z .. "|r" .. at)
	K.ink(hero.place, skin.text)
	local got = known(drops[r.n])
	hero.none:SetShown(#got == 0)
	K.ink(hero.none, skin.sub)
	hero.drops:put(got, mainW, -hero.y2, mainW - 60, true, NR.wordInk("item", skin))
	for _, l in ipairs(hero.line) do K.paint(l, skin.goal, skin.light and 0.3 or 0.14) end
	K.ink(hero.k1, skin.sub) K.ink(hero.k2, skin.sub)
	local b = page.lead
	b.on = on
	local say = on and "The arrow is on it. Your route waits." or now and "It is first on your target list, with a star." or "Rares wander, and often aren't there."
	b:set(on and "Back to the route" or "Take me there", not (r.m and r.x and r.y),
		(on and "The arrow goes back to your route. " or "The arrow points at where you last saw it. ") .. say)
	page.wander:SetText(say)
	page.wander:SetShown(mainW >= 380)          -- else the button's tooltip says it
	K.ink(page.wander, skin.sub)
end

-- ---------------------------------------------------------------- the ones seen before
local function pickRare(r)
	picked = r.n
	RB.lead(r)
	NR.book.redraw()
end
local function paintRow(row, r)
	local skin = NR.skin()
	row.rare = r
	local sel, on = r == current(), RB.leading(r)
	local lit = sel or row.hot
	row.lv:SetText(r.l and (r.l .. (r.e and "+" or "")) or "?")
	K.ink(row.lv, D.mix(skin.soft, skin.sub, 0.4))
	row.name:SetText(r.n)
	K.ink(row.name, NR.wordInk("who", skin))
	row.when:SetText(RB.ago(clock() - (r.t or 0)))
	K.ink(row.when, here(r) and skin.hand or skin.sub)
	local z, at = place(r)
	local spot = NR.wordInk("place", skin)
	row.where:SetText(NR.hex(lit and spot or D.mix(spot, skin.ground, 0.2)) .. z .. "|r" .. at)
	K.ink(row.where, sel and skin.soft or skin.sub)
	local got, item = known(drops[r.n]), NR.wordInk("item", skin)
	if wide then row.drops:put(got, 58, -40, side - 44 - 8 - (row.when:GetStringWidth() or 60), false, item, not lit)
	else
		row.drops:put(got, side + 14, -40, 0, true, item, not lit)      -- no room for names: the pictures alone, at the right
		local x = side + 14
		for k = #got, 1, -1 do
			row.drops[k].t:Hide()
			row.drops[k].i:ClearAllPoints()
			row.drops[k].i:SetPoint("RIGHT", row, "TOPLEFT", x, -40)
			x = x - 22
		end
	end
	row.head:SetShown(lit) row.wash:SetShown(lit)
	local a = on and 0.27 or sel and 0.17 or 0.07
	D.fade(row.head, "HORIZONTAL", skin.accent, on and a or 0, skin.accent, a)
	D.fade(row.wash, "HORIZONTAL", skin.accent, a, skin.accent, 0)
	row.bar:SetShown(on) row.arrow:SetShown(on)
	K.paint(row.bar, skin.accent) K.paint(row.arrow, skin.accent)
end

local function makeRow(row)
	row.rare, row.hot = false, false
	row.head = K.flat(row, "BACKGROUND", 1)
	row.head:SetPoint("TOPLEFT") row.head:SetPoint("BOTTOMLEFT") row.head:SetWidth(26)
	row.wash = K.flat(row, "BACKGROUND", 1)
	row.wash:SetPoint("TOPLEFT", 26, 0) row.wash:SetPoint("BOTTOMRIGHT")
	row.bar = K.flat(row, "ARTWORK")
	row.bar:SetPoint("TOPLEFT") row.bar:SetPoint("BOTTOMLEFT")
	K.thin(row.bar, "w", 2)
	row.arrow = D.mark(row, "arrow", 16, "ARTWORK")
	row.arrow:SetPoint("CENTER", row, "TOPLEFT", 22, -40)
	row.lv = K.text(row, "body")
	row.lv:SetPoint("LEFT", row, "TOPLEFT", 14, -19)
	row.where = K.text(row, "small", "OVERLAY", "RIGHT")
	row.when = K.text(row, "small", "OVERLAY", "RIGHT")
	row.name = K.text(row, "body")
	row.name:SetPoint("LEFT", row, "TOPLEFT", 58, -19)
	row.name:SetWordWrap(false)
	if wide then
		row.where:SetPoint("RIGHT", row, "TOPRIGHT", -14, -19)
		row.when:SetPoint("RIGHT", row, "TOPRIGHT", -14, -40)
		row.name:SetPoint("RIGHT", row.where, "LEFT", -8, 0)
	else
		row.when:SetPoint("RIGHT", row, "TOPRIGHT", -14, -19)
		row.where:SetPoint("LEFT", row, "TOPLEFT", 58, -40)
		row.name:SetPoint("RIGHT", row.when, "LEFT", -8, 0)
	end
	row.drops = dropLine(row, "tiny", 17, 5)
	row:SetScript("OnClick", NR.timed(function(self) if self.rare then pickRare(self.rare) end end))
	row:SetScript("OnEnter", function(self)
		local r = self.rare
		if not r then return end
		self.hot = true
		paintRow(self, r)
		K.tip(self, r.n, RB.where(r, RB.dropText(drops[r.n]), NR.skin()) .. ".\n" .. (RB.leading(r) and "Click to go back to your route."
			or "Click to point the arrow at where you last saw it. Rares wander, and often aren't there."), "ANCHOR_RIGHT")
	end)
	row:SetScript("OnLeave", function(self)
		self.hot = false
		if self.rare then paintRow(self, self.rare) end
		K.hideTip()
	end)
end

-- ---------------------------------------------------------------- the page
local function draw(page)
	local skin = NR.skin()
	list = RB.list()
	local names = {}
	for k, r in ipairs(list) do names[k] = r.n end
	local some = #list > 0
	if some then RB.drops(names) end
	local r = current()
	-- (with nothing to list, the map of where you are has the whole page)
	mapSpace = some and sideX or pageW - 24
	J.size(stage, math.floor(mapSpace - 12), pageH - (short and 100 or 128))          -- the lines and the button stand on the plain page
	stage.veil[4]:SetHeight(short and 110 or 210)
	J.tint(stage, skin, 1 - stage.h / pageH)
	for _, t in ipairs(page.corner) do K.paint(t, skin.ground, 0.75) end
	-- an empty book says so in one short line, with no columns over nothing
	page.note:SetWidth(mapSpace - 48)
	page.note:SetText(some and (sideX > 310 and "The rares you have seen, the latest first." or "The latest seen first.") or "No rares seen yet. Just play, and each one you come across is saved here, with the spot where you saw it.")
	page.seen:SetShown(some) page.say:SetShown(some)
	K.ink(page.seen, skin.title) K.ink(page.say, skin.text, 0.86)
	for _, h in ipairs(page.colHeads) do K.ink(h, skin.dim) h:SetShown(some) end
	page.lead:SetShown(some) if not some then page.wander:Hide() end
	page.lead:style(skin)
	drawHero(page, r, skin)
	paintMap(r, skin)
	likeness(r, not short and mainW >= 400)
	rows:set(list)
end

local function layout(page, w, h)
	local B = NR.book
	side = math.floor(math.max(262, math.min(440, w * 0.388)))
	sideX = w - B.PANE_R - side
	pageW, pageH, short = w, h, h < 500
	mainW = math.floor(math.min(560, sideX - 24 - (w > 700 and 58 or 22)))
	page.seen:SetPoint("LEFT", page, "TOPLEFT", sideX, -44)
	page.say:SetPoint("TOPLEFT", page, "TOPLEFT", sideX, B.NOTE_Y)
	page.say:SetWidth(side)
	local head = short and 106 or 116
	for i, x in ipairs({ 0, 44, side }) do
		local c = page.colHeads[i]
		c:SetPoint(i < 3 and "LEFT" or "RIGHT", page, "TOPLEFT", sideX + x, -head)
	end
	local was = wide
	wide = side >= 320
	if was ~= nil and was ~= wide then          -- the rows are laid the other way: made anew
		for _, row in ipairs(rows.rows) do row:Hide() end
		rows.rows = {}
	end
	rows:ClearAllPoints()
	rows:SetPoint("TOPLEFT", page, "TOPLEFT", sideX - 14, -(head + (short and 16 or 26)))
	local tall = h - head - (short and 16 or 26) - 26
	rows:SetSize(side + 38, tall)
	rows.tall = tall
	-- the picked one, from the foot up
	local hero = page.hero
	hero:SetSize(mainW, 1)
	hero:SetPoint("TOPLEFT", page, "BOTTOMLEFT", 24, short and 180 or 228)
	hero.name:SetPoint("LEFT", hero, "TOPLEFT", -1, 0)
	hero.st:SetPoint("LEFT", hero, "TOPLEFT", 0, short and -26 or -36)
	hero.y1, hero.y2 = short and 57 or 81, short and 89 or 118          -- the middles of the two lines, down from the name's
	for i, l in ipairs(hero.line) do
		l:SetPoint("TOPLEFT", hero, "TOPLEFT", 0, -(hero["y" .. i] - (short and 16 or 19)))
		l:SetWidth(mainW)
	end
	hero.k1:SetPoint("LEFT", hero, "TOPLEFT", 0, -hero.y1) hero.k2:SetPoint("LEFT", hero, "TOPLEFT", 0, -hero.y2)
	hero.place:SetPoint("RIGHT", hero, "TOPLEFT", mainW, -hero.y1) hero.none:SetPoint("RIGHT", hero, "TOPLEFT", mainW, -hero.y2)
	page.say:SetText(side >= 320 and "Click one to point the arrow at where you saw it." or "Click one to point the arrow at it.")
end

local function build(page)
	stage = J.canvas(page)
	over = stage.over
	page.sheet = stage          -- (Polish.lua lays and draws the page once this is here)
	-- the map runs out in a round, not a square: the ground gathers in its corners
	page.corner = {}
	local round = CreateFrame("Frame", nil, stage)
	round:SetAllPoints()
	round:SetFrameLevel(math.max(1, (over:GetFrameLevel() or 2) - 1))
	if round.SetClipsChildren then round:SetClipsChildren(true) end
	for i, at in ipairs({ "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }) do
		page.corner[i] = D.lamp(round, 420, 340)
		page.corner[i]:SetPoint("CENTER", stage, at)
	end
	-- where it was seen
	mark = {}
	local function disc(key, art, size, sub)
		local t = over:CreateTexture(nil, "ARTWORK", nil, sub)
		t:SetTexture(art) t:SetSize(size, size)
		mark[key] = t
	end
	disc("glow", D.ART .. "glow", 100, 1)
	disc("near", K.GLASS .. "ring", 62, 2) disc("far", K.GLASS .. "ring", 94, 2)
	disc("disc", K.GLASS .. "disc", 33, 3) disc("ring", K.GLASS .. "ring", 35, 4)
	mark.star = D.mark(over, "star", 22, "ARTWORK", 5)
	for k, t in pairs(mark) do if k ~= "star" then t:SetPoint("CENTER", mark.star, "CENTER") end end
	tag = K.text(over, "body", "OVERLAY", "CENTER")
	tag.back = D.lamp(over, 150, 42, "ARTWORK", 0)
	tag.back:SetPoint("CENTER", tag, "CENTER")
	you = D.mark(over, "arrow", 21, "ARTWORK", 5)
	you.t = K.text(over, "body", "OVERLAY", "CENTER")
	you.t:SetPoint("CENTER", you, "CENTER", 0, -21)
	you.t:SetText("You")
	-- the picked rare: its name, when, where, what it drops
	local hero = CreateFrame("Frame", nil, over)
	page.hero = hero
	hero:SetFrameLevel((over:GetFrameLevel() or 1) + 3)
	hero.name = K.text(hero, "page")
	hero.name:SetWordWrap(false)
	hero.st = K.text(hero, "body")
	hero.line = { K.flat(hero, "ARTWORK"), K.flat(hero, "ARTWORK") }
	for _, l in ipairs(hero.line) do K.thin(l, "h", 1) end
	hero.k1, hero.k2 = K.text(hero, "body"), K.text(hero, "body")
	hero.k1:SetText("Where") hero.k2:SetText("Drops")
	hero.place = K.text(hero, "body", "OVERLAY", "RIGHT")
	hero.none = K.text(hero, "body", "OVERLAY", "RIGHT")
	hero.none:SetText("not known yet")
	hero.drops = dropLine(hero, "body", 22, 8)
	local b = K.primary(over, 172, function() local r = current() if r then pickRare(r) end end)
	page.lead = b
	b:SetFrameLevel((over:GetFrameLevel() or 1) + 4)
	b:SetHeight(36)
	b:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", 24, 30)
	b.on = false
	local plain = b.style
	function b:style(skin)          -- with the arrow out on it, the button is only its outline
		skin = skin or NR.skin()
		plain(self, skin)
		if not self.on or self.off then return end
		local c = skin.accent
		self.shadow:SetVertexColor(0, 0, 0, 0)
		self.face:set(nil, c[1], c[2], c[3], self.hot and 0.2 or 0.11)
		self.rim:set(nil, c[1], c[2], c[3], 0.6)
		K.ink(self.t, skin.light and skin.deep or skin.lit)
	end
	page.wander = K.text(over, "small")
	page.wander:SetPoint("LEFT", b, "RIGHT", 24, 0)
	-- the ones seen before
	page.seen, page.say = K.text(page, "pane"), K.text(page, "small")
	page.seen:SetText("Seen before")
	page.colHeads = {}
	for i, text in ipairs({ "Level", "Rare, and what it drops", "Last seen" }) do
		page.colHeads[i] = K.text(page, "small", "OVERLAY", i == 3 and "RIGHT" or nil)
		page.colHeads[i]:SetText(text)
	end
	rows = K.list(page, ROW_H, makeRow, paintRow)
	page.list = rows
end

RB.build, RB.layout, RB.draw = build, layout, draw
