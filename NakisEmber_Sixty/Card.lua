-- The guide card at 60: the head, the goal and this week's rows, drawn with the card's own hands. They stand here
-- and not in the card (Window.lua) so that a character still leveling holds none of it. The card shows the next
-- thing a level 60 has left to do, with the week's errands and raids under it where the coming stops were.

local NR = _G.EmbertraceSixtyHost
if not NR then return end
local X, W, K = NR.sixty, NR.window, NR.kit
local e = {}      -- what the card lends for the drawing: its parts, sizes and helpers, as they are now (W.lend)

-- there is no experience to show: the line of your goals stands where its bar was
local Y60 = setmetatable({ route = 66, status = 75, body = 95 }, { __index = W.YRoad })
X.Y60 = Y60

local function hereMap() return C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player") or nil end

function X.head()
	W.lend(e)
	local skin = NR.skin()
	local quiet = NR.opt("quiet") and true or false
	local dg = W.dungeonStop and NR.tabs and NR.tabs.dungeon()
	local map = hereMap()
	e.layScene(skin, dg and e.D.places() and tostring(dg.g.name):find("^Scarlet Mon") and "scarlet" or map or 1453)
	local info = map and C_Map.GetMapInfo and C_Map.GetMapInfo(map)
	e.head.zone:SetText(dg and dg.g.name or GetRealZoneText and GetRealZoneText() or info and info.name or "Azeroth")
	W.headGold(skin)
	if W.Y ~= Y60 then W.Y = Y60 e.layHead() end
	e.head.level:SetText(UnitLevel("player") or 60)
	e.ink(e.head.level, skin.text)
	e.head.xp:Hide() e.head.xp.over:Hide()
	e.layName(skin, "", false)
	-- the line is how far along the main goals you are
	local done, total = NR.sixty.count()
	K.glide(e.head.route, total > 0 and done / total or X.anyListed() and 1 or 0)
	e.head.route.reach()
	for _, t in ipairs(e.head.ticks) do t:Hide() t.core:Hide() end
	local y, lh = W.statusY(), e.u(19)
	local own = dg and W.dungeonStop
	if own then K.glide(e.head.route, own.done and own.i == own.n and 1 or (own.i - 1) / math.max(1, own.n)) end      -- a dungeon's guide: its own steps
	e.head.count:SetText(own and ("Step %d of %d"):format(own.i, own.n) or total > 0 and (done > 0 and ("%d of %d on your list done"):format(done, total) or ("%d on your list"):format(total)) or "Your list is empty")
	e.line(e.head.count, e.win, e.TEXT_X, y, lh, e.PAD)
	e.head.count:SetWidth(e.CARD - e.TEXT_X - e.PAD)
	e.head.chip:SetText("") e.head.eta:SetText("")
	for _, o in ipairs(W.headParts) do o:SetAlpha(quiet and 0 or 1) end
	e.head.over:EnableMouse(false)
	e.head.buttons[4].tipText = "See your whole level 60 list"
	K.setGlyph(e.head.buttons[3].icon, NR.opt("compact") and "unfold" or "fold")
	e.head.buttons[3].tipText = NR.opt("compact") and "Show the rest of your list" or "Show only the next goal"
end

-- What is left of the quest in your log, the way a leveling step lists it: a small diamond and the live count for
-- each part, and one quiet line for the ones behind you.
local OPEN = 4
local function whatsLeft(list, y, pg)
	local bars, n, done = W.parts.bars, 0, nil
	local compact = NR.opt("compact")
	for _, o in ipairs(list) do
		if o.done then
			done = done or {}
			done[#done + 1] = o.name
		elseif n < OPEN then
			if n == 0 then y = y + e.u(4) end
			n = n + 1
			local name = o.kind and W.word(o.kind, o.name, pg) or o.name
			if o.who and not compact then      -- whose it is and in which dungeon, on a line of its own
				local b = bars[n]
				local from
				for _, who in ipairs({ o.who, o.short }) do
					from = W.word("who", who, pg) .. ", " .. W.word("place", o.at, pg)
					b.text:SetText(from)
					if e.wide(b.text) <= e.CARD - e.TEXT_X - e.PAD - 21 then break end
				end
				name = name .. "\n" .. from
			elseif o.under and not compact then name = name .. "\n" .. NR.hex(pg.sub or pg.dim) .. o.under .. "|r" end
			y = W.goalLine(bars[n], { text = o.act and o.act .. " " .. name or name, count = o.count, whole = true }, y, pg)
		end
	end
	if done and n > 0 and not compact then
		local b = bars[n + 1]
		y = W.goalLine(b, { text = list.named and table.concat(done, ", ") or ("%d done"):format(#done), done = true }, y, pg)
		rawset(b, "doneList", done)
		b:EnableMouse(true)
	end
	return y
end

function X.draw(c, y, pg)
	W.lend(e)
	local mark = y + e.u(23) / 2
	W.said, W.flying = nil, nil
	local flying = NR.flight and NR.flight.line()
	W.flying = flying and true or nil
	local at
	if flying then y, at = W.drawFlight(y, pg) else W.drawFlight(nil) end
	if at then mark = y + e.u(23) / 2 end
	local listed = X.day()[1] ~= nil
	if c.day then      -- what you could do today stands below, as the stops
		e.now.title:SetText(c.title)
		y = e.heading(y, e.wide(e.now.title) <= e.CARD - e.TEXT_X - e.PAD and c.title or "Ideas for today", "")
		local back = X.anyAside() or X.setAside() > 0
		if back then e.now.buttons[2].tipText = "Bring back what you put aside" end
		local marks = e.layMarks(back and { e.now.buttons[2] } or {}, y + e.u(1) + e.u(19) / 2)
		e.partyHere()
		y = e.beneath(y, not NR.opt("compact") and c.say[1] or nil, marks)
		if e.now.sixtyGo then e.now.sixtyGo:Hide() e.now.sixtyBack:Hide() end
		return y + e.u(2), "go", mark, at
	end
	y = e.heading(y, c.title, c.count)
	local words = {}
	for i, p in ipairs(c.say) do
		local t = type(p) == "table" and p[2]
		-- a name stays on one line, unless it is as long as a narrow card's line
		if t and p[1] ~= "quest" and #t < 24 then t = t:gsub(" ", "\194\160") end
		words[i] = t and W.word(p[1], t, pg) or p == " in " and " in\194\160" or p
	end
	local list = {}
	if not c.allDone and not listed then list[1] = e.now.buttons[1] e.now.buttons[1].tipText = "Not now: show the next goal" end
	if not listed and NR.sixty.setAside() > 0 then list[#list + 1] = e.now.buttons[2] e.now.buttons[2].tipText = "Bring back what you skipped" end
	e.partyHere()
	y = e.beneath(y, table.concat(words), e.layMarks(list, y + e.u(1) + e.u(19) / 2))
	-- what the goal is for: in the button's tooltip, and written out only where there is no button. What you
	-- must know to find somebody (a ghost, a hidden giver) is always written out.
	local lead = c.canLead or c.leading or c.empty or c.earn or c.drop ~= nil
	-- Of a quest in your log: what to do, in a sentence where the parts alone don't say it, then the parts.
	local ask, parts, open = nil, nil, false
	if c.quest then ask, parts = X.todo(c.status, c.say) end
	local rows = c.goal and X.pickRows(c.goal, c.status)
	if rows then ask, parts, rows.named = nil, rows, true end
	for _, o in ipairs(parts or {}) do if not o.done then open = true break end end
	local note = c.hint or ask or not lead and not open and c.note
	if note and (ask and not open or not NR.opt("compact") and not NR.opt("quiet")) then
		local why = e.now.why
		local function write(most)
			if why.SetMaxLines then why:SetMaxLines(most) end
			why:SetText(note)
			return e.para(why, e.now.box, e.TEXT_X, y + e.u(4), e.u(18), e.PAD)
		end
		e.ink(why, ask and pg.soft or pg.sub)
		why:Show()
		-- what a goal is for: as many whole sentences as three lines hold (its page has them all)
		if note == c.note and not c.hint then
			write(0)
			while why.GetNumLines and (why:GetNumLines() or 0) > 3 and note:find("%. .") do note = note:match("^(.+%.) .") write(0) end
		end
		y = write(c.early and 7 or (c.hint or ask) and 5 or 3)
	end
	if parts then y = whatsLeft(parts, y, pg) end
	local plan = not flying and c.leading and NR.travel and NR.travel.plan or nil
	if plan and plan.text then y = e.layWay(y, pg, e.TRAVEL_GLYPH[plan.kind] or "travel", W.tidy(plan.text)) end
	if not e.now.sixtyGo then
		e.now.sixtyGo = K.primary(e.now.box, 120, function()
			local s = W.sixty
			if s and s.empty then NR.book.open("sixty") return end
			if not s or not s.goal then return end
			if s.focus then NR.book.go(s.earn, s.focus) return end
			if s.earn then NR.book.open(s.earn) return end
			if s.drop and not s.canLead and not s.leading then NR.book.go("farm", s.drop) return end
			if s.leading then NR.sixty.stop() else NR.sixty.lead(s.goal) end
		end)
		e.now.sixtyGo:SetHeight(30)
		e.now.sixtyBack = W.textButton(e.now.box, "Back to the list", 13, nil, "Back to what you could do today", function() X.showDay() end)
	end
	local go, back = e.now.sixtyGo, e.now.sixtyBack
	back:SetShown(listed)
	back:ClearAllPoints()
	back.t:SetText("Back to the list")
	if lead then
		y = y + e.u(9)
		go:ClearAllPoints()
		go:SetPoint("TOPLEFT", e.now.box, "TOPLEFT", e.TEXT_X, -y)
		go:set(c.empty and "Pick what to do" or c.earn == "gear" and "What to get" or c.focus and "Open the guide" or c.earn and "Pick a dungeon" or c.leading and "Stop the arrow" or c.canLead and "Take me there" or "Where it drops", false, c.empty and "Open the Level 60 page" or c.earn == "gear" and "Open the Gear page" or c.earn and "Open the dungeon guides" or c.drop and not c.canLead and X.thing(c.drop) or c.leading and "The arrow goes from stop to stop until you stop it" or c.note)
		go:style()
		go:SetWidth(math.ceil(e.wide(go.t)) + 36)
		go:Show()
		if e.wide(back.t) > e.CARD - e.TEXT_X - e.PAD - go:GetWidth() - e.u(14) then back.t:SetText("Back") end
		back:SetPoint("LEFT", go, "RIGHT", e.u(14), 0)
		y = y + 30
	else
		go:Hide()
		if listed then
			back:SetPoint("TOPLEFT", e.now.box, "TOPLEFT", e.TEXT_X, -(y + e.u(6)))
			y = y + e.u(6) + e.whole(back:GetHeight())
		end
	end
	back:SetWidth(math.ceil(e.wide(back.t)))
	return y + e.u(8), c.glyph, mark, at
end

-- Pieces with their colours: { kind, words } or plain words.
local function painted(parts, pg)
	local t = {}
	for i, p in ipairs(parts) do      -- (a person or a place stays on one line)
		local w = type(p) == "table" and p[2]
		if w and p[1] ~= "quest" and #w < 24 then w = w:gsub(" ", "\194\160") end
		t[i] = w and W.word(p[1], w, pg) or p
	end
	return table.concat(t)
end
local function place(r, y, tall, one)
	r:ClearAllPoints()
	r:SetPoint("TOPLEFT", e.win, "TOPLEFT", 0, -y)
	r:SetSize(e.CARD, tall)
	r.icon:ClearAllPoints()
	r.icon:SetPoint("CENTER", r, "TOPLEFT", e.LX, -e.whole(one / 2))
	r:Show()
end
X.nodes = {}      -- where the row's marks are, for the trail (Window.lua)
-- The rows are the card's own coming stops; what 60 adds to one is made the first time.
local function ready(r)
	if rawget(r, "sixty") then return end
	rawset(r, "sixty", true)
	rawset(r, "why", K.text(r, "small"))
	r.why:SetWordWrap(true)
	rawset(r, "things", {})
	r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	r:HookScript("OnClick", function(self, button)
		if not (NR.atSixty and (self.goal or self.whole)) then return end
		if rawget(self, "day") and self.goal then
			if button == "RightButton" then X.notToday(self.goal.key) else X.take(self.goal.key) end
		elseif button == "LeftButton" then NR.book.go("sixty", self.goal and self.goal.key) end
	end)
	r:HookScript("OnEnter", function(self)
		if not (NR.atSixty and (self.goal or self.whole)) then return end
		if self.goal then self.hover:Show() end
		local day = rawget(self, "day") and self.goal
		K.tip(self, self.goal and X.whole(self.goal) or "Your list", day and self.goal.about .. "\nClick to start. Right-click: not today." or self.goal and "Click to see it on the Level 60 page." or "Click to pick what goes on it.")
	end)
end
local function clear(r)
	r.step, r.index, r.goal, r.whole = false, false, false, false
	if rawget(r, "why") then
		rawset(r, "day", false)
		r.why:Hide()
		for _, f in ipairs(r.things) do f[1]:Hide() f[2]:Hide() end
	end
end

-- The card turns back to a route: its rows, and the space under them, are the steps' own again.
function X.leave()
	if not e then return end
	for _, r in ipairs(e.nextRows) do clear(r) end
	if e.now.sixtyGo then e.now.sixtyGo:Hide() e.now.sixtyBack:Hide() end
end

-- The things a goal asks for, one to a line under its words, each with its dungeon on the right where all have the room;
-- else the dungeons end the sentence. -> how tall the words and they are
local function layThings(r, items, y, tall, room, skin)
	local lh, wide = e.whole(e.u(18)), 0
	for k, w in ipairs(items) do
		local f = r.things[k]
		if not f then f = { K.text(r, "small"), K.text(r, "small") } f[2]:SetJustifyH("RIGHT") r.things[k] = f end
		f[1]:SetText(W.word("quest", w[2], skin))
		e.ink(f[2], skin.dim)
	end
	for _, name in ipairs({ 5, 6 }) do      -- (the dungeon, and for short)
		wide = 0
		for k, w in ipairs(items) do
			r.things[k][2]:SetText(w[name])
			wide = math.max(wide, e.wide(r.things[k][1]) + e.wide(r.things[k][2]) + 12)
		end
		if wide <= room then break end
	end
	if wide > room then
		local seen, names = {}, {}
		for _, w in ipairs(items) do if not seen[w[5]] then seen[w[5]] = true names[#names + 1] = W.word("place", w[5], skin) end end
		local last = table.remove(names)
		r.why:SetText(r.why:GetText() .. " from " .. (names[1] and table.concat(names, ", ") .. " and " or "") .. last)
		tall = e.whole(e.para(r.why, r, e.TEXT_X, y, e.u(17), e.PAD) - y)
	end
	for k in ipairs(items) do
		local f = r.things[k]
		e.line(f[1], r, e.TEXT_X, y + tall, lh, e.PAD)
		f[1]:Show()
		f[2]:ClearAllPoints()
		f[2]:SetPoint("RIGHT", r, "TOPRIGHT", -e.PAD, -(y + tall + lh / 2))
		f[2]:SetShown(wide <= room)
		tall = tall + lh
	end
	return tall
end

-- What you could do today, each with its one line; with one of them picked, the names of the others. Beneath, ticked,
-- what this week has behind it.
local function dayRows(top, last, mine)
	local skin = NR.skin()
	local way = e.route(skin)
	local folded = NR.opt("compact")
	local list = {}
	if mine and not folded then list[1] = false end      -- (the heading)
	if not (mine and folded) then for _, it in ipairs(X.day()) do if it.goal ~= mine then list[#list + 1] = it end end end
	if #list == 1 and not list[1] then list[1] = nil end
	local brief = folded or mine ~= nil
	local one, gap = e.whole(e.u(20)), e.whole(e.u(brief and 3 or 9))
	local gem = 2 * math.floor(e.stopSize(16 * math.max(0.8, e.S)) / 2)
	local room = e.CARD - e.TEXT_X - e.PAD
	local y, shown = top + e.u(4), 0
	local week, whole = X.weekDone()
	local ticks = not folded and week[1]
	for slot, r in ipairs(e.nextRows) do
		clear(r)
		local it = list[slot]
		if it ~= nil or ticks and slot == #list + 1 then ready(r) end
		if it == false then
			r.icon:SetAlpha(0) r.far:SetText("")
			r.text:SetText("Also today")
			e.ink(r.text, skin.dim)
			r.text:SetAlpha(1)
			e.line(r.text, r, e.TEXT_X, 0, one, e.PAD)
			place(r, y, one, one)
			y, shown = y + one + gap, shown + 1
		elseif it then
			r.goal = it.goal
			rawset(r, "day", true)
			r.text:SetText(it.name)
			e.ink(r.text, mine and skin.soft or skin.text)
			r.far:SetText(it.right)
			e.ink(r.far, it.ready and skin.good or skin.dim)
			r.text:SetAlpha(1) r.far:SetAlpha(1)
			r.far:ClearAllPoints()
			r.far:SetPoint("RIGHT", r, "TOPRIGHT", -e.PAD, -one / 2)
			e.D.stop(r.icon, it.ready and "hand" or "go", way, gem)
			r.icon:SetAlpha(1)
			e.line(r.text, r, e.TEXT_X, 0, one, e.PAD + math.ceil(e.wide(r.far)) + 6)
			local tall = 0
			if not brief then
				e.ink(r.why, skin.sub)
				r.why:Show()
				for _, l in ipairs(it.lines) do      -- the fullest words that keep to their room
					r.why:SetText(painted(l, skin))
					if e.wide(r.why) <= room * (it.two and 1.85 or 1) then break end
				end
				tall = e.whole(e.para(r.why, r, e.TEXT_X, one, e.u(17), e.PAD) - one)
				if it.items then tall = layThings(r, it.items, one, tall, room, skin) end
			end
			place(r, y, one + tall, one)
			last = y + e.whole(one / 2)
			X.nodes[#X.nodes + 1] = last
			y, shown = y + one + tall + gap, shown + 1
		elseif ticks and slot == #list + 1 then
			e.D.stop(r.icon, "done", way, gem)
			r.icon:SetAlpha(1) r.far:SetText("")
			e.ink(r.text, skin.dim)
			r.text:SetAlpha(1)
			local names = table.concat(week, ", ")
			for _, w in ipairs(whole and { "All done for this week" } or { "Done this week: " .. names, "Done: " .. names, #week .. " done this week" }) do
				r.text:SetText(w)
				if e.wide(r.text) <= room then break end
			end
			e.line(r.text, r, e.TEXT_X, 0, one, e.PAD)
			if mine and shown > 0 then y = y + e.whole(e.u(6)) end
			place(r, y, one, one)
			y, shown = y + one, shown + 1
		else r:Hide() end
	end
	return y, last, shown
end

-- The rest of your list: what comes round again, one quiet row each. A click opens it on its page. -> like drawNext
function X.weekRows(top, last)
	W.lend(e)
	for k = #X.nodes, 1, -1 do X.nodes[k] = nil end
	local c = W.sixty
	if c and (c.day or c.goal and X.day()[1]) and not W.dungeonStop then return dayRows(top, last, c.goal) end
	local row = e.whole(e.rowH())
	local skin = NR.skin()
	local way = e.route(skin)
	local list = not NR.opt("compact") and not W.dungeonStop and NR.sixty.rows() or nil
	local n = list and math.min(#list, 5, e.MAX_ROWS - 1) or 0
	local gem = e.stopSize(16 * math.max(0.8, e.S))
	if n > 0 then top = top + e.u(4) end
	local shown = 0
	for slot, r in ipairs(e.nextRows) do
		clear(r)
		local it = slot <= n + 1 and n > 0 and list[slot - 1] or nil
		r.goal = it and it.goal or false
		r.whole = slot == 1 and n > 0      -- the heading: it opens the page itself
		if n > 0 then ready(r) end
		if slot <= n + 1 and n > 0 then
			local x = e.TEXT_X
			if slot == 1 then
				r.text:SetText("Your list")
				e.ink(r.text, skin.dim)
				r.far:SetText(#list > n and ("%d more"):format(#list - n) or "")
				e.ink(r.far, skin.sub)
				r.icon:SetAlpha(0)
			else
				e.D.stop(r.icon, it.ready and "hand" or "go", way, gem)
				r.icon:SetAlpha(1)
				r.text:SetText(it.name)
				e.ink(r.text, skin.soft)
				r.far:SetText(it.right)
				e.ink(r.far, it.ready and skin.good or skin.dim)
			end
			r.text:SetAlpha(1) r.far:SetAlpha(1)
			local far = r.far:GetText() or ""
			e.line(r.text, r, x, 0, row, far == "" and e.PAD or e.PAD + math.ceil(e.wide(r.far)) + 6)
			local y = top + (slot - 1) * row
			r:ClearAllPoints()
			r:SetPoint("TOPLEFT", e.win, "TOPLEFT", 0, -y)
			r:SetSize(e.CARD, row)
			r.icon:ClearAllPoints()
			r.icon:SetPoint("CENTER", r, "TOPLEFT", e.LX, -e.whole(row / 2))
			r:Show()
			if slot > 1 then last = y + e.whole(row / 2) X.nodes[#X.nodes + 1] = last end
			shown = shown + 1
		else
			r:Hide()
		end
	end
	return top + shown * row, last, shown
end
