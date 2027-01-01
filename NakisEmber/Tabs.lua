-- Embertrace: tabs on the card.
--
--   The first tab is always the Route, as ever. A small "+" opens a list of guides
--   (dungeons and raids with a guide of their own); picking one adds a tab for it. Only the tab
--   you are on drives the card, the arrow and the maps; the others wait where you left them.
--   Walking into a guided dungeon opens its tab by itself, and walking out closes it again.
-- Kept per character (NakisRoadChar.tabs, NakisRoadChar.tab). With only the Road open the row is
-- one quiet "+"; nothing else about the card changes.

local _, NR = ...
if NR.twin then return end
local K = NR.kit
local T = {}
NR.tabs = T

T.MAX = 6                     -- most tabs at once
T.ROWS = 9                    -- rows the guide list shows before it scrolls

-- ---------------------------------------------------------------- the list
local function state()
	NakisRoadChar = NakisRoadChar or {}
	local c = NakisRoadChar
	local list = c.tabs
	if type(list) ~= "table" or not list[1] or list[1].k ~= "road" then
		list = { { k = "road" } }
		c.tabs, c.tab = list, 1
	end
	if type(c.tab) ~= "number" or c.tab < 1 or c.tab > #list then c.tab = 1 end
	return c, list
end

function T.list() local _, list = state() return list end
function T.index() local c = state() return c.tab end
function T.active() local c, list = state() return list[c.tab] end

local function guideKeyOf(g)
	for key, v in pairs(NR.dungeonGuides or {}) do if v == g then return key end end
end

-- The dungeon the open tab is for: { g = its guide, d = its entry in the Dungeon Guides list or a
-- stand-in, tab = the tab }, or nil on the Road.
function T.dungeon()
	local tab = T.active()
	if not (tab and tab.k == "dungeon") then return nil end
	local g = NR.dungeonGuides and NR.dungeonGuides[tab.gid]
	if not g then return nil end
	local d
	if NR.side and NR.side.allDungeons then
		for _, e in ipairs(NR.side.allDungeons()) do
			local hit = NR.dungeon and NR.dungeon.guide(e.id, e.name)
			if hit == g then d = e break end
		end
	end
	return { g = g, d = d or { id = g.journal, name = g.name, open = {}, later = {} }, tab = tab }
end

-- The zone guide the open tab holds (its route's key), or nil. While one is open the guide stays
-- on that route wherever you stand; back on the Road tab the zone you are in decides, as ever.
function T.zone()
	local tab = T.active()
	if tab and tab.k == "zone" and NR.routes and NR.routes[tab.gid] then return tab.gid end
end

-- Tells the guide when the open tab's hold on a zone guide changed.
local function sync()
	local z = T.zone() or false
	if z ~= T.held then
		T.held = z
		local turned = NR.sixty.check()
		if NR.guide and NR.guide.choose and NakisRoadChar then NR.guide.choose() end
		if turned then NR.sixty.apply() end
	end
end

function T.find(k, gid)
	for i, tab in ipairs(T.list()) do
		if tab.k == k and tab.gid == gid then return i end
	end
end

local function redraw()
	if NR.window and NR.window.draw then NR.window.draw() end
	if NR.dungeon and NR.dungeon.aim then NR.dungeon.aim() end
	if NR.book and NR.book.isOpen and NR.book.isOpen("dungeons") then NR.book.redraw() end
end

-- The arrow's side trip to a dungeon's door belongs to its tab: it starts when you open one you
-- are not inside, and ends when you leave it.
local function leaving(tab)
	if tab and tab.k == "dungeon" and NR.dungeon and NR.dungeon.leave then
		NR.dungeon.leave(tab.name, tab.gid)        -- its trip to the givers, or to the door
	elseif tab and tab.k == "dungeon" and NR.side and NR.side.door == tab.name then
		NR.side.door = nil
		if NR.side.go then NR.side.go(nil) end
		if NR.arrow and NR.arrow.detour then NR.arrow.detour(nil) end
	end
end

local function arriving(tab)
	if not (tab and tab.k == "dungeon") then return end
	local t = T.dungeon()
	if t and NR.dungeon and NR.dungeon.sortAgain then NR.dungeon.sortAgain(t.g) end        -- opened from where you stand now: the nearest first
	local here = NR.dungeon and NR.dungeon.here and NR.dungeon.here()
	if t and here ~= t.g and NR.dungeon and NR.dungeon.setOff then NR.dungeon.setOff(t)     -- its givers first, then the door
	elseif t and here ~= t.g and NR.side and NR.side.toDoor then NR.side.toDoor(t.d) end
end

function T.select(i)
	local c, list = state()
	if not list[i] or c.tab == i then return end
	leaving(list[c.tab])
	c.tab = i
	sync()                 -- (first: what turns over between the level 60 list and a guide would end the trip arriving starts)
	arriving(list[i])
	T.shut()
	redraw()
end

-- Adds a tab for a guide (and goes to it); one already open is just selected.
local function add(k, gid, name, auto)
	local c, list = state()
	local at = T.find(k, gid)
	if not at then
		if #list >= T.MAX then
			NR.say(("%d tabs is the most. Close one first."):format(T.MAX))
			return
		end
		if #list >= T.room() then
			NR.say("No room for another tab on a card this narrow. Close one, or drag the card wider.")
			return
		end
		list[#list + 1] = { k = k, gid = gid, name = name, auto = auto or nil }
		at = #list
	end
	T.select(at)
	T.shut()
end

-- The card's width, as it is set (the same number the card sizes itself by).
function T.cardWidth(win)
	return NR.window and NR.window.width and NR.window.width() or (win and win:GetWidth()) or 300
end

-- How many tabs the card has room for, each folded to its mark if need be.
function T.room()
	local win, B = _G.NakisRoadWindow, T.B
	if not win then return T.MAX end
	return math.max(2, math.min(T.MAX, math.floor((T.cardWidth(win) - B.FIRST - B.PLUS - B.END) / (B.SMALL + B.GAP))))
end

-- A dungeon's guide in a tab of its own.
function T.open(gid, auto)
	local g = NR.dungeonGuides and NR.dungeonGuides[gid]
	if g then add("dungeon", gid, g.name, auto) end
end

-- A zone's guide in a tab of its own: while it is the open tab, the card, the arrow and the marks
-- all follow that zone's road, wherever you are standing.
function T.openZone(key)
	local r = NR.routes and NR.routes[key]
	if r then add("zone", key, r.name or key) end
end

function T.close(i)
	local c, list = state()
	local tab = list[i]
	if not tab or tab.k == "road" then return end
	if c.tab == i then leaving(tab) end
	if tab.k == "dungeon" and NR.dungeon and NR.dungeon.newTrip then NR.dungeon.newTrip(tab.gid) end      -- its steps count from the start next time
	table.remove(list, i)
	local back = T.back      -- (where walking out takes you: the tabs behind the closed one moved up)
	if back then T.back = back > i and back - 1 or back < i and back or nil end
	if c.tab == i then
		-- you stand in a dungeon and only had a look at another guide: its own tab again (it went to the route)
		local here = NR.dungeon and NR.dungeon.here and NR.dungeon.here()
		local own = here and T.find("dungeon", guideKeyOf(here))
		c.tab = own or math.min(T.back or 1, #list)
		if not own then T.back = nil end
	elseif c.tab > i then c.tab = c.tab - 1 end
	if c.tab < 1 then c.tab = 1 end
	sync()
	arriving(list[c.tab])
	redraw()
end

-- Walking into a guided dungeon: its tab opens and comes to the front (and the card goes back
-- to where it was when you walk out). Walking out closes a tab that opened this way.
function T.enter(gid)
	local c, list = state()
	if not (gid and NR.dungeonGuides and NR.dungeonGuides[gid]) then return end
	local at = T.find("dungeon", gid)
	if at and c.tab == at then return end
	T.back = c.tab
	if not at then
		if #list > T.MAX then return end      -- (one over the most: the dungeon you stand in always has its guide, and its tab goes when you leave)
		list[#list + 1] = { k = "dungeon", gid = gid, name = NR.dungeonGuides[gid].name, auto = true }
		at = #list
	end
	leaving(list[c.tab])
	c.tab = at
	T.shut()
	sync()
end

function T.leave(gid)
	local c, list = state()
	local at = T.find("dungeon", gid)
	if not at then return end
	local tab, D = list[at], NR.dungeon
	-- quests you finished in there are handed in out in the world: the tab stays (one that opened by
	-- itself closes after the last hand-in), and the arrow carries on with them
	tab.toured = D and D.owed and D.owed(gid) or nil      -- (the run is behind you: its hand-ins are the last leg, Dungeon.lua D.setOff)
	-- in the middle of the run (to sell, to mend your gear): the way back in is the step. A tab that opened by itself
	-- stays for that only when something is ready to hand in as well
	tab.half = D and not tab.toured and D.stand(gid) == "half" or nil
	local own = tab.auto or tab.owed
	if tab.toured or own and tab.half and D.ready(gid) then
		if own then tab.auto, tab.owed = nil, true end
		if c.tab == at then
			T.back = nil
			D.orderAgain(NR.dungeonGuides[gid])      -- the nearest first, from where you come out
			D.setOff(T.dungeon())
		end
		redraw()
	elseif own then
		if c.tab == at then leaving(tab) end      -- (a ghost's way back to the door ends with it, or the arrow stayed on it: Dec 31)
		if D and D.newTrip then D.newTrip(gid) end
		table.remove(list, at)
		if c.tab == at then c.tab = math.min(T.back or 1, #list) elseif c.tab > at then c.tab = c.tab - 1 end
		T.back = nil
		if c.tab < 1 then c.tab = 1 end
		sync()
		arriving(list[c.tab])
	end
end

-- The last hand-in of a dungeon whose tab stayed open for them is done: the tab closes.
function T.finished(g)
	local gid = guideKeyOf(g)
	local at = gid and T.find("dungeon", gid)
	local _, list = state()
	if at and list[at].owed then T.close(at) end
end

-- ---------------------------------------------------------------- the row
local bar, picker
local pool = {}
local scroll = 0

local function guideList()
	local out = {}
	if not (NR.side and NR.side.allDungeons) then return out end
	for _, d in ipairs(NR.side.allDungeons()) do
		local g = NR.dungeon and NR.dungeon.guide(d.id, d.name)
		local gid = g and guideKeyOf(g)
		if gid then out[#out + 1] = { gid = gid, name = d.name, lo = d.lo, hi = d.hi, raid = d.raid } end
	end
	return out
end
T.guides = guideList

-- What the + list offers: every zone guide your character can run, then every dungeon guide.
local function offer()
	local out = {}
	local zones = NR.picker and NR.picker.list and NR.picker.list() or {}
	if #zones > 0 then out[#out + 1] = { head = "Zones" } end
	for _, z in ipairs(zones) do out[#out + 1] = { k = "zone", gid = z.key, name = z.name, lo = z.lo, hi = z.hi } end
	local dungeons = guideList()
	if #dungeons > 0 then out[#out + 1] = { head = "Dungeons" } end
	for _, d in ipairs(dungeons) do out[#out + 1] = { k = "dungeon", gid = d.gid, name = d.name, lo = d.lo, hi = d.hi } end
	return out
end
T.offer = offer

function T.shut()
	if picker then picker:Hide() end
end

local function paintPicker()
	if not (picker and picker:IsShown()) then return end
	local skin = NR.skin()
	local list = offer()
	local most = math.max(0, #list - T.ROWS)
	scroll = math.max(0, math.min(most, scroll))
	NR.dusk.body(picker, skin)
	K.ink(picker.head, skin.title)
	for i = 1, T.ROWS do
		local row = picker.rows[i]
		local e = list[i + scroll]
		if e and e.head then
			row.gid, row.kind = nil, nil
			row.t:SetText(e.head)
			row.lv:SetText("")
			K.ink(row.t, skin.dim)
			row:Show()
		elseif e then
			local open = T.find(e.k, e.gid)
			row.gid, row.kind = e.gid, e.k
			row.t:SetText(e.name)
			row.lv:SetText(e.lo and e.lo > 0 and (e.lo == e.hi and tostring(e.lo) or (e.lo .. " to " .. e.hi)) or "")
			K.ink(row.t, open and skin.accent or skin.soft)
			K.ink(row.lv, skin.dim)
			row:Show()
		else
			row.gid, row.kind = nil, nil
			row:Hide()
		end
	end
	picker.none:SetShown(#list == 0)
end

local function buildPicker(win)
	local ROW = 22
	picker = CreateFrame("Frame", "NakisRoadTabPicker", win)
	picker:SetFrameStrata("DIALOG")
	picker:SetFrameLevel((win:GetFrameLevel() or 1) + 40)      -- over every part of the card it hangs on
	picker:EnableMouse(true)
	picker:SetClampedToScreen(true)      -- (it is wider than a narrow card, and that may stand at the very edge)
	picker:SetSize(264, 42 + T.ROWS * ROW + 12)
	picker.head = K.text(picker, "head")
	picker.head:SetPoint("LEFT", picker, "TOPLEFT", 16, -22)
	picker.head:SetText("Open a guide")
	picker.none = K.text(picker, "small")
	picker.none:SetPoint("TOPLEFT", 16, -44)
	picker.none:SetText("No guides found.")
	picker.rows = {}
	for i = 1, T.ROWS do
		local row = CreateFrame("Button", nil, picker)
		row:SetHeight(ROW)
		row:SetPoint("TOPLEFT", 6, -(40 + (i - 1) * ROW))
		row:SetPoint("RIGHT", -6, 0)
		row.t = K.text(row, "small")
		row.t:SetPoint("LEFT", 10, 0)
		row.t:SetPoint("RIGHT", -70, 0)
		row.t:SetWordWrap(false)
		row.lv = K.text(row, "numSmall", "OVERLAY", "RIGHT")
		row.lv:SetPoint("RIGHT", -10, 0)
		row:SetScript("OnEnter", function(self) if self.gid then NR.dusk.lit(self, NR.skin(), true) end end)
		row:SetScript("OnLeave", function(self) NR.dusk.lit(self, NR.skin(), false) end)
		row:SetScript("OnClick", NR.timed(function(self) if not self.gid then return end
			if self.kind == "zone" then T.openZone(self.gid) else T.open(self.gid) end
		end))
		picker.rows[i] = row
	end
	picker:EnableMouseWheel(true)
	picker:SetScript("OnMouseWheel", function(_, delta) scroll = scroll - delta paintPicker() end)
	picker:Hide()
end

function T.togglePicker()
	local win = _G.NakisRoadWindow
	if not win then return end
	if not picker then buildPicker(win) end
	if picker:IsShown() then picker:Hide() return end
	picker:ClearAllPoints()
	picker:SetPoint("TOPLEFT", win, "TOPLEFT", 8, -4)
	scroll = 0
	picker:Show()
	paintPicker()
end

-- ---------------------------------------------------------------- how a tab looks
-- A tab stands on the card's top edge, its upper corners round, in the card's own ground: the open one
-- as dark as the card with a fine light along its top and a small lit diamond, the others see-through
-- behind it. Alone, the row is one small "+".
-- H: how high a tab is; FIRST: where the row starts; GAP: between two; SMALL: folded to its mark; SHORT: the
-- least that still shows a name; PLUS: the + at the end; END: clear of the card's corner
local B = { H = 25, FIRST = 28, GAP = 3, SMALL = 26, SHORT = 74, PLUS = 26, END = 14, R = 9 }
T.B = B
-- a slice without its lower edge: the sides run straight down into the card
local function top3(s)
	local p, host = s.parts, s.host
	for i = 7, 9 do p[i]:Hide() end
	p[4]:SetPoint("BOTTOMRIGHT", host, "BOTTOMLEFT", s.size, 0)
	p[6]:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", 0, 0)
	if p[5] then p[5]:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", -s.size, 0) end
	return s
end
local function newTab(i)
	local b = CreateFrame("Button", nil, bar)
	b:SetHeight(B.H)
	b.fill = K.slice(b, 64, 24, B.R, "BACKGROUND", 0, true):place(0)
	b.rim = K.slice(b, 64, 24, B.R, "BORDER", 0):place(0)
	b.fill.host, b.rim.host = b, b
	b.t = K.text(b, "tab")
	b.t:SetWordWrap(false)
	b.gem = NR.dusk.mark(b, "gem", 10, "OVERLAY", 1)
	b.halo = b:CreateTexture(nil, "ARTWORK")
	b.halo:SetTexture(NR.dusk.ART .. "glow")
	b.halo:SetSize(22, 22)
	b.halo:SetPoint("CENTER", b.gem, "CENTER", 0, 0)
	b.icon = K.glyph(b, "road", 12, "OVERLAY")
	b.icon:SetPoint("CENTER", 0, 0)
	b.x = K.iconButton(b, "close", 10, "Close this guide", function() T.close(b.index) end)
	b.x:SetSize(16, 20)
	b.x:SetPoint("CENTER", b, "RIGHT", -14, 0)
	b:SetScript("OnClick", NR.timed(function(_, button)
		if not b.index then return end
		if button == "RightButton" then T.close(b.index) else T.select(b.index) end
	end))
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	-- a waiting tab warms under the pointer, so it reads as something to press
	b:HookScript("OnEnter", function()
		rawset(b, "hot", true)
		if NakisRoadWindow then T.draw(NakisRoadWindow) end
		local tab = b.index and T.list()[b.index]
		if tab then K.tip(b, tab.k == "road" and (NR.sixty.view() and "What is left to do at 60" or "The Route: follows the zone you are in") or (tab.name or "Guide"), tab.k ~= "road" and "Right-click to close it." or nil) end
	end)
	b:HookScript("OnLeave", function() rawset(b, "hot", nil) if NakisRoadWindow then T.draw(NakisRoadWindow) end NR.tips.hide(b) end)
	pool[i] = b
	return b
end
-- Puts a tab `x` along the card's edge, `w` wide, `h` high.
local function shape(b, win, skin, x, w, h, open)
	b:ClearAllPoints()
	b:SetPoint("BOTTOMLEFT", win, "TOPLEFT", x, 0)
	b:SetSize(w, h)
	local c, l = open and skin.bg or skin.bg2, skin.rimInk or skin.line
	b.fill:set(K.GLASS .. "panel", c[1], c[2], c[3], open and 0.96 or rawget(b, "hot") and 0.86 or 0.7)
	b.rim:set(K.GLASS .. "rim", l[1], l[2], l[3], open and (skin.rimInk and 0.8 or 0.24) or 0.1)
	top3(b.fill) top3(b.rim)
end

-- How far the row stands above the card's own top edge: what sits over the card (a companion's
-- line, a slip of paper) keeps clear of it.
function T.rise() return B.H + 2 end

local function nameOf(tab) return tab.k == "road" and (NR.sixty.view() and "Level 60" or "Route") or (tab.name or "Guide") end
local function wordsOf(b) return (b.t.GetUnboundedStringWidth and b.t:GetUnboundedStringWidth()) or b.t:GetStringWidth() or 40 end
local MARK = { road = "road", zone = "pin", dungeon = "swords" }
-- Lays the row along the card's top edge. Called by the card each time it draws.
function T.draw(win)
	if not win then return end
	if not bar then
		bar = CreateFrame("Frame", "NakisRoadTabs", win)
		bar:SetPoint("TOPLEFT", win, "TOPLEFT", 0, 0)
		bar:SetSize(10, 10)
		if win.SetClampRectInsets then win:SetClampRectInsets(0, 0, T.rise(), 0) end      -- the row stays on the screen with the card
		bar.plus = newTab(0)
		pool[0] = nil
		local plus = bar.plus
		plus:SetScript("OnMouseUp", nil)
		plus:SetScript("OnClick", NR.timed(function() T.togglePicker() end))
		plus:SetScript("OnEnter", function(self) rawset(self, "hot", true) T.draw(win) K.tip(self, "Open a zone or dungeon guide in a new tab") end)
		plus:SetScript("OnLeave", function(self) rawset(self, "hot", nil) T.draw(win) NR.tips.hide(self) end)
		plus.x:Hide() plus.t:Hide() plus.gem:Hide() plus.halo:Hide()
		K.setGlyph(plus.icon, "plus")
	end
	local skin = NR.skin()
	local list, active = T.list(), T.index()
	local x = B.FIRST
	local lone = #list == 1                           -- only the Route: just a small + tab
	-- the row never runs past the card's corner: waiting tabs give way first, down to their mark
	-- alone, and only then does the open one lose any of its name
	local wide = {}
	if not lone then
		local total = 0
		for i, tab in ipairs(list) do
			local b = pool[i] or newTab(i)
			b.t:SetText(nameOf(tab))
			local words = math.min(150, wordsOf(b))
			wide[i] = math.floor(words + (i == active and (tab.k ~= "road" and 48 or 33) or 21) + 0.5)
			total = total + wide[i] + B.GAP
		end
		local over = total + B.PLUS - (T.cardWidth(win) - x - B.END)
		-- too many for the card: waiting tabs keep their names as long as they can, shortened from
		-- the widest down; only when even short names will not fit do they fold to their mark alone
		for _, least in ipairs({ B.SHORT, B.SMALL }) do
			while over > 0 do
				local pick
				for i = 1, #list do
					if i ~= active and wide[i] > least and (not pick or wide[i] > wide[pick]) then pick = i end
				end
				if not pick then break end
				local cut = least == B.SMALL and (wide[pick] - B.SMALL) or math.min(over, wide[pick] - least, 6)
				wide[pick] = wide[pick] - cut
				over = over - cut
			end
		end
		if over > 0 then                                  -- then the open one gives up letters, and at the last its name
			local cut = math.min(over, wide[active] - B.SMALL)
			wide[active] = wide[active] - cut
			if wide[active] < 60 then wide[active] = B.SMALL end
		end
	end
	T.wide = wide                                      -- how wide each tab came out (the tests look)
	for i = 1, math.max(#pool, #list) do
		local tab, b = list[i], pool[i] or newTab(i)
		if tab and not lone then
			b.index = i
			local open, hot, w = i == active, rawget(b, "hot"), wide[i]
			shape(b, win, skin, x, w, B.H, open)
			x = x + w + B.GAP
			local bare = w < 50                           -- too small for words: its mark alone
			local close = open and tab.k ~= "road" and not bare      -- (a right click closes a waiting one)
			local c = open and skin.title or hot and skin.text or skin.sub
			b.t:SetText(nameOf(tab))
			b.t:ClearAllPoints()
			b.t:SetPoint("LEFT", open and 23 or 10.5, 0)
			b.t:SetPoint("RIGHT", close and -24 or -8, 0)
			b.t:SetShown(not bare)
			K.ink(b.t, c)
			b.gem:ClearAllPoints()
			b.gem:SetPoint("CENTER", b, "LEFT", 13, 0)
			b.gem:SetShown(open and not bare) b.halo:SetShown(open and not bare and not skin.light)
			K.paint(b.gem, skin.warm) K.paint(b.halo, skin.accent, 0.85)
			K.setGlyph(b.icon, MARK[tab.k] or "road")
			b.icon:SetShown(bare)
			K.paint(b.icon, c)
			b.x.rest = "sub"
			b.x:style(skin)
			b.x:SetShown(close)
			b:Show()
		else
			b.index = nil
			b:Hide()
		end
	end
	local plus, fits = bar.plus, true
	if lone then
		plus.fill:shown(true) plus.rim:shown(true)      -- (a second tab, now closed, had put them away)
		shape(plus, win, skin, 22, 28, 20, false)
		T.right = 50
	else
		plus:ClearAllPoints()
		plus:SetPoint("BOTTOMLEFT", win, "TOPLEFT", x, 0)
		plus:SetSize(B.PLUS, B.H)
		plus.fill:shown(false) plus.rim:shown(false)
		fits = x + B.PLUS <= T.cardWidth(win) - 4     -- (a narrow card full of tabs has no room for one more)
		T.right = fits and x + B.PLUS or x - B.GAP    -- where the row ends (the tests look)
	end
	K.paint(plus.icon, rawget(plus, "hot") and skin.title or skin.sub)
	plus:SetShown(fits and not (lone and NR.opt("quiet")))         -- Quiet: only the step
	bar:Show()
	if picker then paintPicker() end
end

function T.forget() scroll = 0 end

-- Walking in or out of a guided dungeon is handled by Dungeon.lua, which calls enter and leave.
NR.on("PLAYER_LOGIN", function()
	state()
	-- a tab for a guide this build no longer has is dropped
	local c, list = state()
	for i = #list, 2, -1 do
		local t = list[i]
		local ok = (t.k == "dungeon" and NR.dungeonGuides and NR.dungeonGuides[t.gid]) or (t.k == "zone" and NR.routes and (NR.routes[t.gid] or not next(NR.routes)))
		if not ok then table.remove(list, i) end
	end
	if c.tab > #list or list[c.tab].k == "zone" and not T.zone() then c.tab = 1 end      -- (its folder is off: the first tab, not an empty card)
	T.held = T.zone() or false
	NR.sixty.check()
end)
