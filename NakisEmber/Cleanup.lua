-- Embertrace: the quest log, and tidying it. What you carry in three groups: ready to hand in and on the
-- route, both hanging on the route's line, and what no route in this addon uses, so you can make room.
-- Nothing is dropped unless you click Drop and then click it again: the first click only arms it.
-- The quest you click is read on the pane beside the list.
-- A page of the road book. The log is read when you open the page and when it changes
-- while you are looking at it.

local _, NR = ...
if NR.twin then return end
local G = NR.guide
local C = {}
NR.cleanup = C

local K, D, S = NR.kit, NR.dusk, NR.browser
local armed
local QL = NR.questLog

-- The route a quest is on, if any of ours touches it.
local needed = {}
local function isNeeded(q)
	local on = needed[q]
	if on == nil then
		on = false
		for _, route in pairs(NR.routes or {}) do if G.onGuide(route, q) then on = route break end end
		needed[q] = on
	end
	return on
end

-- The quests in your log: { id, title, level, index }, and how many the log holds.
function C.log()
	local out = {}
	if QL.GetNumQuestLogEntries and QL.GetInfo then
		local n = QL.GetNumQuestLogEntries()
		for i = 1, n do
			local info = QL.GetInfo(i)
			if info and not info.isHeader and not info.isHidden and info.questID then
				out[#out + 1] = { id = info.questID, title = info.title or ("Quest " .. info.questID), level = info.level, index = i }
			end
		end
	elseif GetNumQuestLogEntries and GetQuestLogTitle then
		for i = 1, GetNumQuestLogEntries() do
			local title, level, _, isHeader, _, _, _, id = GetQuestLogTitle(i)
			if title and not isHeader and id then out[#out + 1] = { id = id, title = title, level = level, index = i } end
		end
	end
	return out
end

-- The ones no route needs.
function C.spare()
	local all, out = C.log(), {}
	for _, q in ipairs(all) do
		if not isNeeded(q.id) then out[#out + 1] = q end
	end
	return out, #all
end

-- Drops one quest. True if the client let us.
function C.drop(q)
	if QL.SetSelectedQuest and QL.SetAbandonQuest and QL.AbandonQuest then
		QL.SetSelectedQuest(q.id)
		QL.SetAbandonQuest()
		QL.AbandonQuest()
		return true
	elseif SelectQuestLogEntry and SetAbandonQuest and AbandonQuest then
		SelectQuestLogEntry(q.index)
		SetAbandonQuest()
		AbandonQuest()
		return true
	end
	return false
end

-- A click on Drop. The first one on a quest only arms it; the second one drops it.
-- Returns "armed", "dropped" or "refused".
function C.click(q)
	local result
	if armed ~= q.id then
		armed = q.id
		result = "armed"
	else
		armed = nil
		if C.drop(q) then
			NR.say(("dropped %s."):format(q.title))
			result = "dropped"
		else
			NR.say("Open your quest log to abandon this quest. The game won't let addons do it.")
			result = "refused"
		end
	end
	if C.draw then C.draw() end
	return result
end

-- The quests of your log: those no route needs first, then the rest, lowest level first.
function C.ledger()
	local out, spareN = {}, 0
	local all = C.log()
	for _, q in ipairs(all) do
		if NR.sixty.view() then      -- no route to speak of: only one far below you that no goal is made of
			q.spare = not NR.sixty.wants(q.id) and (q.level or 0) > 0 and q.level <= 50 or false
		else q.spare = not isNeeded(q.id) end
		if q.spare then spareN = spareN + 1 end
		out[#out + 1] = q
	end
	table.sort(out, function(a, b)
		if a.spare ~= b.spare then return a.spare end
		if (a.level or 0) ~= (b.level or 0) then return (a.level or 0) < (b.level or 0) end
		return a.title < b.title
	end)
	return out, spareN
end

-- ---------------------------------------------------------------- what the page knows of a quest
-- Done, with nothing left but the hand-in.
local function ready(q)
	if QL.IsComplete then return QL.IsComplete(q) and true or false end
	return IsQuestComplete and IsQuestComplete(q) and true or false
end

-- The dungeon a quest is for: a reason to keep it, though no route walks it.
local keeps = {}
local function keepFor(q)
	if keeps[q] == nil then
		keeps[q] = false
		for _, d in pairs(NR.sideData and NR.sideData.dungeon or {}) do
			for _, e in ipairs(d.quests or {}) do if e.q == q then keeps[q] = d.name end end
		end
	end
	return keeps[q]
end

local function low(q)
	return q.level and q.level > 0 and G.lowStep and G.lowStep(G.about and G.about(q.id) or { ql = q.level }, UnitLevel("player") or 1)
end

-- The step a quest is at: the next one on the route you walk (and its number and place there), else the one
-- of another zone's route that fits how far you are with it. And that route.
local nextStep, place = {}, {}         -- [quest] = the number of its next step on your route, and where that comes
local function plan()
	for k in pairs(nextStep) do nextStep[k] = nil end
	for k in pairs(place) do place[k] = nil end
	if not G.route then return end
	for k, i in ipairs(S.fill()) do
		local q = G.route.steps[i].q
		if i == G.index then place.here = k end
		if q and not nextStep[q] and G.todo(i) then nextStep[q], place[q] = i, k end
	end
end
local function stepOf(q, kind)
	if NR.sixty.view() then return nil end
	local i = nextStep[q]
	if i and not kind then return G.route.steps[i], i, G.route end
	local route = needed[q]
	if i or not route then route = G.route end
	local best
	for _, s in ipairs(route and route.steps or {}) do
		if s.q == q and (s.k == kind or not kind and (ready(q) and s.k == "turnin" or not ready(q) and s.k == "do" or not best)) then best = s end
	end
	return best, nil, route
end

local function zoneName(m)
	local z = m and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(m)
	return z and z.name
end

-- ---------------------------------------------------------------- the list
local rows, picked
local fontOf = S.fontOf
local list = {}           -- what the page lists: { head } rows and { quest } rows, in order
local HEADS = { ready = "Ready to hand in", route = "On the route", off = "Not on the route" }
local SIXTY_HEADS = { route = "In your log", off = "Far below your level" }
local LINE, WORDS = 24, 48     -- in the list: where the route runs, and where the words start (10 and 34 past the ink)

local function tall(v, before)
	if v.head then return 27, before and (v.head == "off" and 17 or 14) or 0 end
	if v.quest.spare then return 42, before and before.quest and 9 or 0 end
	return 29, 0
end

local function paintRow(r, v)
	local skin, W = NR.skin(), NR.window
	local q = v.quest
	local wide = (rows:GetWidth() or 454) > 370
	r.quest = q or false
	r.drop:Hide() r.sub:Hide() r.icon:Hide()
	r.text:ClearAllPoints()
	r.lv:SetText("") r.tag:SetText("")
	if v.head then
		r.hang = false
		fontOf(r.text, "head") fontOf(r.tag, "small")
		r.text:SetPoint("TOPLEFT", WORDS, 0)
		r.text:SetPoint("RIGHT", r.tag, "LEFT", -8, 0)
		r.text:SetText(NR.sixty.view() and SIXTY_HEADS[v.head] or HEADS[v.head])
		K.ink(r.text, skin.head)
		r.tag:SetWidth(wide and 80 or 52)
		r.tag:SetPoint("RIGHT", -14, 0)
		if v.head ~= "off" then r.tag:SetText(wide and "in the guide" or "in guide") K.ink(r.tag, D.mix(skin.good, skin.sub, 0.35)) end
		D.lit(r, skin, false, false)
		return
	end
	local on = q.id == picked
	fontOf(r.text, on and "bold" or "body")
	r.text:SetText(q.title)
	r.lv:SetText(q.level and q.level > 0 and (wide and "level " or "") .. q.level or "")
	r.lv:SetWidth(wide and 60 or 24)
	r.lv:SetPoint("RIGHT", wide and -76 or -70, 0)
	r.text:SetPoint("RIGHT", r.lv, "LEFT", -8, 0)
	K.ink(r.lv, on and skin.sub or skin.dim)
	if q.spare then
		local hot, keep = armed == q.id, keepFor(q.id)
		r.hang = false
		r.text:SetPoint("TOPLEFT", WORDS, -1)
		K.ink(r.text, on and skin.words.quest or D.mix(skin.words.quest, skin.sub, 0.35))
		local n = S.count(q.id)
		r.sub:SetText(q.ready and "Ready to hand in" or keep and (n and n .. ", keep it for " or "Keep it for ") .. W.word("place", keep, skin)
			or low(q) and "Low level for you now" or n or "No route uses it")
		K.ink(r.sub, q.ready and skin.good or skin.sub)
		r.sub:Show()
		r.drop.t:SetText(hot and "Sure?" or "Drop")
		r.drop.tone = hot and "bad" or keep and "sub" or "accent"
		r.drop:style(skin)
		r.drop:Show()
		D.lit(r, skin, on, r.hot)
		return
	end
	r.text:SetPoint("LEFT", WORDS, 0)
	K.ink(r.text, on and D.mix(skin.words.quest, skin.lit, skin.light and 0 or 0.4) or skin.words.quest)
	local s = q.step
	local kind = q.ready and "hand" or s and s.k == "do" and D.kindOf(s, s.work == "kill" and "Kill") or "take"
	if on then r.now, r.gap = kind, 0 else
		r.icon.glyph = nil
		S.stop(r.icon, kind, skin)
		r.icon:Show()
	end
	fontOf(r.tag, q.ready and "bold" or "num")
	r.tag:SetWidth(52)
	r.tag:SetPoint("RIGHT", -14, 0)
	r.tag:SetText(q.ready and "ready" or S.count(q.id) or "")
	K.ink(r.tag, q.ready and skin.good or skin.text)
	D.lit(r, skin, false, r.hot)
end

local TIP = "Click once to confirm, then again to abandon this quest."
local function makeRow(r)
	r.quest = false
	r.icon = r:CreateTexture(nil, "ARTWORK", nil, 1)
	r.icon:SetPoint("CENTER", r, "LEFT", LINE, 0)
	r.drop = K.pill(r, "Drop", 50, TIP, function() if r.quest then C.click(r.quest) end end)
	r.drop:SetHeight(26)
	r.drop:SetPoint("RIGHT", -14, 0)
	r.tag = K.text(r, "num", "OVERLAY", "RIGHT")
	r.lv = K.text(r, "small", "OVERLAY", "RIGHT")
	r.text = K.text(r, "body")
	r.text:SetWordWrap(false)
	r.sub = K.text(r, "small")
	r.sub:SetPoint("BOTTOMLEFT", WORDS, 1)
	r.sub:SetPoint("RIGHT", r.lv, "LEFT", -8, 0)
	r.sub:SetWordWrap(false)
	r:SetScript("OnClick", NR.timed(function(self)       -- read it on the pane; the pane has the way to its step
		if not self.quest then return end
		picked = self.quest.id
		NR.book.redraw()
	end))
	r:SetScript("OnEnter", function(self)
		local q = self.quest
		if not q then return end
		self.hot = true
		paintRow(self, self.item)
		K.tip(self, q.title, q.id ~= picked and "Click to see it beside the list." or nil, "ANCHOR_RIGHT")
	end)
	r:SetScript("OnLeave", function(self)
		self.hot = false
		K.hideTip()
		if self.quest and self:IsShown() then paintRow(self, self.item) end
	end)
end

-- ---------------------------------------------------------------- the pane
-- What it stands at, what it asks, and under that its figures, a hairline over each.
local function paneWear(d, s, w)
	local skin, bk = NR.skin(), NR.book
	local pad, right, hero = bk.PANE_L, bk.PANE_R, s.hero
	local cw, floor_ = bk.DETAIL - pad - right, bk.HEIGHT - 82
	if K.shrink(d.title, cw, { "page", "pane" }) == "page" then d.title:SetPoint("TOPLEFT", pad, -(hero - 3))
	elseif (d.title:GetStringWidth() or 0) > cw then S.twoLines(d, hero, cw) end
	if (d.sub:GetStringWidth() or 0) > cw then d.sub:SetText(s.short) end
	local y = hero + 78
	fontOf(w.far, "yards")
	w.far:ClearAllPoints()
	w.far:SetPoint("TOPLEFT", pad, -y)
	w.far:SetText(s.state)
	K.ink(w.far, skin[s.tone])
	w.far:Show()
	y = y + 27
	-- the figures keep to the foot of the words; a short pane drops the last of them, then the words
	local n = math.min(#s.rows, math.max(0, math.floor((floor_ - y) / 36)))
	local room = floor_ - y - n * 36 - 14
	w.text:ClearAllPoints()
	w.text:SetPoint("TOPLEFT", pad, -y)
	w.text:SetWidth(cw)
	w.text:SetText(s.words)
	K.ink(w.text, skin.text)
	local fit = math.min(4, math.floor(room / 21))
	if fit > 0 and s.words ~= "" then
		if w.text.SetMaxLines then w.text:SetMaxLines(fit) end
		w.text:Show()
		y = math.max(y + math.ceil(w.text:GetStringHeight() or 20) + 14, math.min(hero + 189, floor_ - n * 36))
	end
	for i = 1, n do
		local it, r = s.rows[i], w.rows[i]
		if not r then
			r = { k = K.text(d, "body"), v = K.text(d, "body", "OVERLAY", "RIGHT"), rule = K.flat(d, "ARTWORK") }
			K.thin(r.rule, "h", 1)
			r.k:SetWordWrap(false) r.v:SetWordWrap(false)
			w.rows[i] = r
		end
		for _, o in pairs(r) do o:ClearAllPoints() o:Show() end
		r.rule:SetPoint("TOPLEFT", pad, -y) r.rule:SetPoint("RIGHT", -right, 0)
		K.paint(r.rule, skin.line, 0.08)
		r.v:SetPoint("RIGHT", d, "TOPRIGHT", -right, -(y + 18))
		r.k:SetPoint("LEFT", d, "TOPLEFT", pad, -(y + 18))
		r.k:SetPoint("RIGHT", r.v, "LEFT", -12, 0)
		r.k:SetText(it[1]) r.v:SetText(it[2])
		if it[4] and (r.v:GetStringWidth() or 0) + (r.k:GetStringWidth() or 0) + 12 > cw then r.v:SetText(it[4]) end
		K.ink(r.k, skin.sub) K.ink(r.v, skin[it[3] or "text"])
		y = y + 36
	end
	K.ink(d.second.t, s.hot and skin.bad or skin.sub)
end

local function detail(q)
	local W, skin = NR.window, NR.skin()
	local s, i, route = q.step, nextStep[q.id], q.route
	local rec = NakisRoadQuestDB and NR.qdb and NR.qdb.get(q.id) or nil      -- (what it knows, once it is loaded: never loaded for this)
	local function name(kind, r, pat)
		local at = stepOf(q.id, kind)
		return r and r.name or at and at.text and at.text:match(pat), at and at.pos or r and r.pos
	end
	local taker, to = name("turnin", rec and rec.taker, "^.+ to (.+)$")
	local giver, from = name("accept", rec and rec.giver, "^.+ from (.+)$")
	local p = G.posOf(s or { q = q.id, k = q.ready and "turnin" or "do", guess = true }) or q.ready and to or nil
	local who, at, sub = taker, to, "for "
	if not q.ready and giver then who, at, sub = giver, from, "from " end
	local zone = at and zoneName(at[1])
	local short = who and sub .. W.word("who", who, skin) or "A quest in your log"
	sub = short .. (who and zone and " in " .. W.word("place", zone, skin) or "")
	-- its state, and what to know about it
	local out = { title = q.title, sub = sub, short = short, hero = NR.book.HERO - 20, wear = paneWear, rows = {} }
	local said, keep = {}, q.spare and keepFor(q.id)
	if q.ready then
		out.state, out.tone = "Ready to hand in", "good"
		said[1] = "You have everything it needs." .. (taker and " Take it to " .. W.word("who", taker, skin) .. "." or "")
	else
		out.state, out.tone = "On the route", "accent"
		if keep then out.state, out.tone = "Keep it for " .. keep, "title"
		elseif q.spare then out.state, out.tone = low(q) and "Low level for you now" or "Not on the route", "sub" end
		if rec and rec.text then said[1] = rec.text end
	end
	if i then
		local n = (place[q.id] or 0) - (place.here or 0)
		said[#said + 1] = i == G.index and "It is your next stop." or n > 0 and ("It is %d step%s away."):format(n, n == 1 and "" or "s") or nil
	elseif route and not q.spare then said[#said + 1] = ("It is on the %s route."):format(W.word("place", route.name or "next", skin))
	elseif q.spare then said[#said + 1] = keep and "No route uses it, but the dungeon does." or (NR.sixty.view() and "It is far below your level." or "No route uses it.") .. " Abandon it to free a slot in your log." end
	out.words = table.concat(said, " ")
	-- its figures
	local objs = QL.GetQuestObjectives and QL.GetQuestObjectives(q.id) or {}
	for k, o in ipairs(objs) do
		if k > 3 then break end
		local _, what, figure = W.verb(o.text or "", o.type)
		if what ~= "" then
			out.rows[#out.rows + 1] = { (o.type == "item" or o.type == "monster") and W.word(o.type == "item" and "item" or "who", what, skin) or what,
				figure or (o.finished and "done" or ""), o.finished and "good" or "text" }
		end
	end
	if p then
		local z, spot = zoneName(p[1]), ("%.1f, %.1f"):format(p[2], p[3])
		out.rows[#out.rows + 1] = { "Where", (z and W.word("place", z, skin) .. "  " or "") .. spot, nil, spot }
		out.heroClick = function() NR.journey.lookAt(p[1], p[2], p[3]) end
	end
	local worth = S.worth(q.id)
	if worth then out.rows[#out.rows + 1] = { "Worth", worth } end
	if q.level and q.level > 0 then out.rows[#out.rows + 1] = { "Quest level", q.level } end
	out.scene = p and p[1] or at and at[1] or G.route and G.route.zone
	-- the way there; and the way to its step, or out of your log
	out.primary = S.leadButton(s or { q = q.id, k = q.ready and "turnin" or "do", title = q.title }, p, i ~= nil and i == G.index)
	if q.spare then
		out.hot = armed == q.id
		out.second = { label = out.hot and "Sure? Click to abandon it" or "Abandon it", tip = TIP, fn = function() C.click(q) end }
	elseif i then out.second = { label = "Read its step", tip = "Opens this quest on the Steps page.", fn = function() NR.book.go("steps", i) end } end
	return out
end

-- ---------------------------------------------------------------- the page
local LABELS = { "quests in your log", "in the guide", "not in the guide", "slots free" }
local BRIEF = { "carried", "in guide", "not in it", "free" }          -- a narrow page
local AT = { 0, 122, 228, 352 }
local function draw(page)
	local skin = NR.skin()
	local quests, nSpare = C.ledger()
	local total = #quests
	local cap = G.logCap()
	page.note:SetText(nSpare == 0 and total >= cap and ("Your log is full. The lowest quest in it is %s, level %d."):format(quests[1].title, quests[1].level or 0)
		or total == 0 and "You're not carrying any quests yet."
		or nSpare == 0 and "The guide uses every quest in your log. Nothing to clean up."
		or (nSpare == 1 and "1 quest in your log isn't in the guide. Do it if you like, or click Drop twice to abandon it." or ("%d quests in your log aren't in the guide. Do them if you like, or click Drop twice to abandon one."):format(nSpare)))
	page.f1:SetText(total)
	page.f2:SetText(total - nSpare)
	page.f3:SetText(nSpare)
	page.f4:SetText(math.max(0, cap - total))
	page.of:SetText("of " .. cap)
	K.ink(page.of, skin.sub)
	local full = total >= cap and skin.bad or total >= cap - 3 and skin.warn or nil      -- it is the cap that hurts
	local face = K.typeOf("numBig", skin)[1]
	for i, f in ipairs(page.figures) do
		K.setFont(f, face, 29)
		K.ink(f, i == 4 and full or i == 1 and skin.title or skin.text)      -- not in the guide is a count, not a warning: what to drop is yours to judge
		K.ink(page.labels[i], skin.sub)
	end
	-- how full the log is: a dash for every quest it can hold, on whole pixels
	local wide = page.ink
	for i = 1, math.max(cap, #page.dashes) do
		local t = page.dashes[i]
		if not t then t = K.flat(page.fill, "ARTWORK") page.dashes[i] = t end
		t:SetShown(i <= cap)
		if i <= cap then
			local a, b = math.floor((i - 1) * (wide + 4) / cap + 0.5), math.floor(i * (wide + 4) / cap + 0.5) - 4
			t:ClearAllPoints()
			t:SetPoint("TOPLEFT", a, 0) t:SetPoint("BOTTOMRIGHT", page.fill, "BOTTOMLEFT", b, 0)
			if i <= total - nSpare then
				local c = full or skin.accent
				D.fade(t, "VERTICAL", D.mix(c, skin.ground, 0.12), 1, D.mix(c, skin.lit, 0.3), 1)
			else D.fade(t, "VERTICAL", i <= total and skin.sub or skin.line, i <= total and 0.85 or 0.11, i <= total and skin.sub or skin.line, i <= total and 0.85 or 0.11) end
		end
	end
	page.empty:SetText(total == 0 and "Your quest log is empty. " .. (NR.atSixty and "" or "Look for somebody with a ! over their head and talk to them. ") .. "Every quest you accept shows up here." or "")
	K.ink(page.empty, skin.dim)
	-- the groups: what can be handed in, what the route walks, both in the order you come to them; then the spare ones
	plan()
	local group = { ready = {}, route = {}, off = {} }
	for _, q in ipairs(quests) do
		q.ready = ready(q.id)
		if not q.spare then q.step, q.no, q.route = stepOf(q.id) end
		local g = group[q.spare and "off" or q.ready and "ready" or "route"]
		q.nth = (place[q.id] or 1e4) * 100 + #g
		g[#g + 1] = q
	end
	local cur = G.route and G.index and G.route.steps[G.index]
	local show, here
	for k = #list, 1, -1 do list[k] = nil end
	rows.last = false
	for _, key in ipairs({ "ready", "route", "off" }) do
		local g = group[key]
		if key ~= "off" then table.sort(g, function(a, b) return a.nth < b.nth end) end
		if #g > 0 then list[#list + 1] = { head = key } end
		for _, q in ipairs(g) do
			list[#list + 1] = { quest = q }
			if q.id == picked then show = q end
			if cur and cur.q == q.id then here = q end
		end
		if key ~= "off" and #g > 0 then rows.last = #list end
	end
	show = show or here or list[2] and list[2].quest
	picked = show and show.id
	local lit
	for k, v in ipairs(list) do if v.quest and v.quest == show and not show.spare then lit = k end end
	NR.book.show(show and detail(show) or { title = "Nothing picked", sub = "Pick up a quest to read about it here.", scene = G.route and G.route.zone })
	rows:set(list, lit)
end

local function layout(page, w, h)
	local B = NR.book
	local ink = w - B.INK_L - B.INK_R
	page.ink = ink
	local brief = ink < 400
	for i, f in ipairs(page.figures) do
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", B.INK_L + (brief and math.floor((i - 1) * ink / 4) or math.floor(AT[i] * ink / 430)), -(B.TOP + 1))
		page.labels[i]:SetText((brief and BRIEF or LABELS)[i])
	end
	local top = B.TOP + 86
	rows.top = top
	rows:ClearAllPoints()
	rows:SetPoint("TOPLEFT", B.SHEET_L, -top)
	rows.tall = h - top - 26
	rows:SetSize(w - B.SHEET_L - B.SHEET_R, rows.tall)
end

local function build(page)
	local B = NR.book
	page.figures, page.labels, page.dashes = {}, {}, {}
	for i = 1, 4 do
		local f, l = K.text(page, "numBig"), K.text(page, "small")
		l:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, 3)
		page["f" .. i], page.figures[i], page.labels[i] = f, f, l
	end
	page.of = K.text(page, "body")
	page.of:SetPoint("BOTTOMLEFT", page.f1, "BOTTOMRIGHT", 6, 4)
	page.fill = CreateFrame("Frame", nil, page)
	page.fill:SetHeight(4)
	page.fill:SetPoint("TOPLEFT", B.INK_L, -(B.TOP + 61))
	page.fill:SetPoint("RIGHT", -B.INK_R, 0)
	page.empty = K.text(page, "small")
	page.empty:SetPoint("TOPLEFT", B.INK_L, -(B.TOP + 86))
	page.empty:SetPoint("RIGHT", -B.INK_R, 0)
	rows = S.hung(page, makeRow, paintRow, tall, LINE)
	page.sheet = rows
end

NR.book.add("log", { label = "Quest log", glyph = "scroll", title = "Quest log", name = "NakisRoadCleanup", detail = true,
	build = build, layout = layout, draw = draw, opened = function() armed, picked = nil, nil end })

function C.toggle() NR.book.toggle("log") end
function C.draw() NR.book.redraw() end
