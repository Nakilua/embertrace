-- Embertrace Pages (loaded on demand): the travel stamps, the second half of the Rewards page.
-- One ink stamp for every zone your character has set foot in (Embers.lua writes them down). Every
-- zone of your own route is on the page from the start, faint until you go there, so it reads as
-- places still to see. Hand in quests in a zone and its stamp earns a wax seal: bronze, silver,
-- gold. Looks only. Nothing runs while the page is shut.

local NR = _G.EmbertracePagesHost
if not NR or not NR.embers then return end
local K, D, E, Book = NR.kit, NR.dusk, NR.embers, NR.book
local ST = {}
NR.stamps = ST

local SHEET = K.ART .. "stamps"
-- The emblems, in the order they lie on the sheet (tools/make_stamps.py NAMES): 64px, eight across, under the ring and seal.
local CELL = {}
do
	local i = 0
	for word in ([[sun totem grave gust pine peak leaf needles mill snow banner skull paw reeds mesa shroom oak hourglass
		feather anvil shell portal track volcano deadtree sword candle snowpeak scarab moon shield mug wheat dam
		lighthouse bridge web fish river crystal tower acorn axe]]):gmatch("%a+") do CELL[word] = i i = i + 1 end
end
-- Four quiet inks, so a page of them sits together.
local INK = {
	clay = { 0.86, 0.55, 0.4 }, sage = { 0.62, 0.73, 0.52 }, slate = { 0.6, 0.71, 0.82 }, sand = { 0.84, 0.72, 0.5 },
}
-- Each zone its own emblem. A place not named here (a city, a new zone) gets the towers.
local ZONES = {
	durotar = "sun clay", mulgore = "totem sage", tirisfalglades = "grave slate", zephrasisle = "gust slate",
	silverpineforest = "pine slate", stonetalonmountains = "peak sage", ashenvale = "leaf sage", thousandneedles = "needles clay",
	hillsbradfoothills = "bridge sage", alteracmountains = "snow slate", arathihighlands = "banner sand", desolace = "skull sand",
	thebarrens = "wheat sand", stranglethornvale = "paw sage", dustwallowmarsh = "reeds sage", badlands = "mesa clay",
	swampofsorrows = "shroom sage", feralas = "oak sage", tanaris = "hourglass sand", thehinterlands = "feather sage",
	searinggorge = "anvil clay", azshara = "shell sand", blastedlands = "portal clay", ungorocrater = "track sage",
	burningsteppes = "volcano clay", felwood = "deadtree slate", westernplaguelands = "sword sand",
	easternplaguelands = "candle sand", winterspring = "snowpeak slate", silithus = "scarab clay", mounthyjal = "moon slate",
	elwynnforest = "shield sage", dunmorogh = "mug slate", teldrassil = "acorn slate", westfall = "mill sand",
	lochmodan = "dam slate", darkshore = "lighthouse slate", redridgemountains = "axe clay", duskwood = "web slate",
	wetlands = "fish sage", riverglades = "river slate", shendralas = "crystal slate",
}
local function key(name) return (name:lower():gsub("[^a-z]", "")) end
local function look(name)
	local z = ZONES[key(name)]
	local mark, ink = (z or "tower sand"):match("^(%a+) (%a+)$")
	return CELL[mark], INK[ink]
end

-- The zones you had already done quests in before stamps began are stamped too, with what you handed in
-- there as far as the guide's own list goes, and no level (nobody noted it). Worked out once for each
-- character, the first time the page opens.
function ST.past()
	local QL, got = C_QuestLog, E.stamps()
	if NakisRoadChar.stampsPast or not (QL and QL.IsQuestFlaggedCompleted and next(NR.routes or {})) then return end
	NakisRoadChar.stampsPast = true
	local seen, n = {}, {}
	for _, r in pairs(NR.routes) do
		if r.name and ZONES[key(r.name)] then
			for q in NR.guide.questsOf(r):gmatch("(%d+)d?t;") do          -- (every quest handed in in the guide's own zone)
				local once = r.name .. q          -- (some can be handed in in either of two zones: each counts it)
				if not seen[once] and QL.IsQuestFlaggedCompleted(tonumber(q)) then
					seen[once] = true
					n[r.name] = (n[r.name] or 0) + 1
				end
			end
		end
	end
	for name, q in pairs(n) do
		got[name] = got[name] or { q = 0 }
		got[name].q = math.max(got[name].q or 0, q)       -- (some of them it may have counted itself)
	end
end

-- Your zones in the order you would walk them (the lowest step of each route), then anywhere
-- else you have been (the cities). -> { { name, lv, got } ... }, how many of them are stamped
function ST.list()
	local got, at, out = E.stamps(), {}, {}
	for _, r in pairs(NR.routes or {}) do
		if r.name and ZONES[key(r.name)] then          -- (a side guide is not a place)
			local k = key(r.name)
			local lv = NR.guide.figures(r).first or 60
			if not at[k] then
				at[k] = { name = r.name, lv = lv }
				out[#out + 1] = at[k]
			elseif lv < at[k].lv then at[k].lv = lv end
		end
	end
	table.sort(out, function(a, b) if a.lv ~= b.lv then return a.lv < b.lv end return a.name < b.name end)
	local extra = {}
	for name, s in pairs(got) do
		local z = at[key(name)]
		if z then z.got = s else extra[#extra + 1] = { name = name, lv = s.l or 1, got = s } end
	end
	table.sort(extra, function(a, b) return (a.got.t or 0) < (b.got.t or 0) end)
	for _, z in ipairs(extra) do out[#out + 1] = z end
	local n = 0
	for _, z in ipairs(out) do if z.got then n = n + 1 end end
	return out, n
end

-- The seal a count of hand-ins has earned (1 to 3, or nil), and the next one's count.
function ST.seal(q)
	local have, after
	for i, s in ipairs(E.SEALS) do
		if (q or 0) >= s[1] then have = i else after = s break end
	end
	return have, after
end
local SEAL_INK = { { 0.66, 0.38, 0.22 }, { 0.78, 0.82, 0.88 }, { 0.93, 0.76, 0.36 } }

local CW, CH, RING = 128, 106, 68       -- a stamp's room (at least), and its ring
local cells = {}

local function cut(t, n)          -- emblem n
	local col, row = n % 8, math.floor(n / 8)
	t:SetTexCoord(col / 8, (col + 1) / 8, 0.25 + row / 8, 0.25 + (row + 1) / 8)
end

local function tip(self)
	local z = self.zone
	if not z then return end
	if not z.got then return K.tip(self, z.name, "Not visited yet. Go there to get its stamp.") end
	local have, after = ST.seal(z.got.q)
	local n = z.got.q or 0
	local came = z.got.l and ("First visited at level %d, %s."):format(z.got.l, (date and date("%b %d", z.got.t or 0)) or "")
		or "You were here before Embertrace had stamps."
	local lines = came .. ("\n%d quest%s handed in there."):format(n, n == 1 and "" or "s")
	if have then lines = lines .. "\n" .. E.SEALS[have][2] .. "." end
	if after then lines = lines .. ("\n%d of %d for the %s."):format(n, after[1], after[2]:lower()) end
	K.tip(self, z.name, lines)
end

local function cell(host, i)
	local c = cells[i]
	if c then return c end
	c = CreateFrame("Button", nil, host)
	c:SetSize(CW, CH)
	c.ring = c:CreateTexture(nil, "ARTWORK")
	c.ring:SetTexture(SHEET)
	c.ring:SetTexCoord(0, 0.25, 0, 0.25)
	c.ring:SetSize(RING, RING)
	c.ring:SetPoint("TOP", 0, -4)
	c.mark = c:CreateTexture(nil, "ARTWORK", nil, 1)
	c.mark:SetTexture(SHEET)
	c.mark:SetSize(36, 36)
	c.mark:SetPoint("CENTER", c.ring, "CENTER")
	c.seal = c:CreateTexture(nil, "ARTWORK", nil, 3)
	c.seal:SetTexture(SHEET)
	c.seal:SetTexCoord(0.25, 0.5, 0, 0.25)
	c.seal:SetSize(26, 26)
	c.seal:SetPoint("CENTER", c.ring, "CENTER", 25, -23)
	c.name = K.text(c, "small", "OVERLAY", "CENTER")
	c.name:SetPoint("TOP", c.ring, "BOTTOM", 0, -4)
	c.name:SetWidth(CW + 10)
	c.name:SetWordWrap(false)
	c.sub = K.text(c, "note", "OVERLAY", "CENTER")
	c.sub:SetPoint("TOP", c.name, "BOTTOM", 0, -1)
	c:SetScript("OnEnter", tip)
	c:SetScript("OnLeave", function() K.hideTip() end)
	cells[i] = c
	return c
end

local function paint(c, z, skin)
	c.zone = z
	local mark, ink = look(z.name)
	local v = skin.light and 0.55 or 1                 -- on pale paper the ink goes darker
	cut(c.mark, mark)
	-- each stamp is pressed a little askew, the same way every time
	local h = 0
	for b = 1, #z.name do h = (h * 31 + z.name:byte(b)) % 997 end
	local turn = (h % 25 - 12) / 100
	c.ring:SetRotation(turn) c.mark:SetRotation(turn)
	local s = z.got
	if s then
		c.ring:SetVertexColor(ink[1] * v, ink[2] * v, ink[3] * v, 0.95)
		c.mark:SetVertexColor(ink[1] * v, ink[2] * v, ink[3] * v, 1)
		K.ink(c.name, skin.title)
		K.ink(c.sub, skin.sub)
		c.sub:SetText(s.l and "first at level " .. s.l or "visited before")
	else
		local g = skin.dim
		c.ring:SetVertexColor(g[1], g[2], g[3], skin.light and 0.5 or 0.62)
		c.mark:SetVertexColor(g[1], g[2], g[3], skin.light and 0.42 or 0.56)
		K.ink(c.name, skin.dim)
		c.sub:SetText("")
	end
	c.name:SetText(z.name)
	local have = s and ST.seal(s.q)
	c.seal:SetShown(have and true or false)
	if have then local m = SEAL_INK[have] c.seal:SetVertexColor(m[1], m[2], m[3], 1) end
end

local function draw(page, pageW, pageH)
	local f, skin = page.stamps, NR.skin()
	local list, n = ST.list()
	local L = Book.INK_L
	local W = pageW - L - Book.PANE_R
	local cols = math.max(3, math.floor(W / CW))
	local gap = math.floor((W - cols * CW) / math.max(1, cols - 1))
	f.count:SetText(("%d of %d zones stamped"):format(n, #list))
	K.ink(f.count, skin.soft)
	f.foot:SetText("Hand in quests in a zone for its wax seal: bronze at 10, silver at 25, gold at 50.")
	K.ink(f.foot, skin.sub)
	local view = pageH - Book.TOP - 62
	local rows = math.ceil(#list / cols)
	local shown = math.max(1, math.floor(view / CH))
	local tall = math.min(150, math.floor(view / shown))          -- (spread down the page, never looser than this)
	local most = math.max(0, rows - shown)
	f.row = math.max(0, math.min(most, rawget(f, "row") or 0))
	f.most = most
	local first = f.row * cols
	local used = 0
	for k = 1, math.min(#list - first, shown * cols) do
		local c = cell(f, k)
		local col, row = (k - 1) % cols, math.floor((k - 1) / cols)
		c:ClearAllPoints()
		c:SetPoint("TOPLEFT", f, "TOPLEFT", L + col * (CW + gap), -(28 + row * tall))
		paint(c, list[first + k], skin)
		c:Show()
		used = k
	end
	for k = used + 1, #cells do cells[k]:Hide() end
	f.more:SetText(most == 0 and "" or f.row < most and "Scroll for more" or "Scroll back up")
	K.ink(f.more, skin.sub)
end

function ST.show(page, pageW, pageH)
	local f = rawget(page, "stamps")
	ST.past()
	if not f then
		f = CreateFrame("Frame", nil, page)
		page.stamps = f
		f:SetPoint("TOPLEFT", 0, -Book.TOP)
		f:SetPoint("BOTTOMRIGHT", 0, 0)
		f.count = K.text(f, "title")
		f.count:SetPoint("TOPLEFT", Book.INK_L, 0)
		f.foot = K.text(f, "note")
		f.foot:SetPoint("BOTTOMLEFT", Book.INK_L, 12)
		f.more = K.text(f, "note", "OVERLAY", "RIGHT")
		f.more:SetPoint("TOPRIGHT", -Book.PANE_R, -5)          -- level with the count: in the smallest book the foot has no room for both
		f:EnableMouseWheel(true)
		f:SetScript("OnMouseWheel", NR.timed(function(self, delta)
			self.row = (rawget(self, "row") or 0) - delta
			Book.redraw()
		end))
	end
	f:Show()
	draw(page, pageW, pageH)
end
ST.cells = cells
