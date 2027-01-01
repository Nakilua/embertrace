-- Embertrace: the party card. A small card under the road card (one of the small windows, Pull.lua) with your quests side by side
-- with a friend's.
--
--   * opened by the people mark among the card's small buttons (there only while a friend's
--     copy of Embertrace has said hello) or the "Party card" button in Settings; the same mark
--     or its x puts it away. It never opens by itself.
--   * the friend's name and level, then at most four quests: yours beside theirs ("you 3/8",
--     "3/8"), "Share" on a road quest only you have, "+N more"
--   * "<quest>: waiting for Ana" with "Hand in now", when your hand-in waits for a friend
--
-- Cost: nothing is made until it is first opened. Closed, nothing here runs. Open, it is
-- painted again only when a message or your own quest log changed something; never per frame,
-- no timers. Rows keep their places while it is open.

local _, NR = ...
if NR.twin then return end
local C, P, G = NR.comms, NR.group, NR.guide
local QL = NR.questLog
local Y = { open = false, sent = {} }
NR.party = Y

Y.ROWS = 4                -- quest rows at most; the rest is "+N more"
Y.LEAST = 2               -- and at least, where the card leaves it little room on the screen
Y.CUT = 6                 -- letters of a name over a column, two friends shown
Y.COL = 34                -- a friend's column is never narrower than this
Y.GAP = 11                -- between two columns
Y.SHARE_W = 40            -- the Share button's target is at least this wide ...
Y.SHARE_H = 22            -- ... and this tall

local function now() return GetTime and GetTime() or 0 end
local function on() return NR.opt("groupNotes") ~= false end

-- ---------------------------------------------------------------- who
-- The friends whose copy said hello lately, by name. Empty when the switch is off or solo.
function Y.friends()
	if not (on() and C.channel()) then return {} end
	return C.who()
end

-- Does the card's people mark show? Asked on every draw of the card: one short look.
function Y.wanted()
	return #Y.friends() > 0
end

local function level(name)
	local p = C.peers[name]
	return p and p.level or nil
end

-- ---------------------------------------------------------------- what it shows
-- Where on the road a quest is handed in (its first step there), for the order of the rows.
local function roadOrder()
	local at = {}
	for i, s in ipairs(G.route and G.route.steps or {}) do
		if s.q and (at[s.q] == nil or s.k == "turnin") then at[s.q] = i end
	end
	return at
end

-- A friend's progress on q as the card writes it: "3/8", "done", "40%", or nil if they lack it
local function theirs(name, q)
	for _, e in ipairs(P.on(q)) do
		if e[1] == name then return e[2] end
	end
	return nil
end

-- A quest's name; one the game hasn't loaded yet is asked for, and the card is painted again
-- when it arrives (QUEST_DATA_LOAD_RESULT).
local asked = {}
local function title(q)
	local t = P.title(q)
	if t == "quest " .. q and QL.RequestLoadQuestByID and not asked[q] then
		asked[q] = true
		pcall(QL.RequestLoadQuestByID, q)
	end
	return t
end

local function yours(q, pr)
	if pr == "r" then return "done" end
	local have, need = P.countsOf(q)
	if have then return have .. "/" .. need end
	return (pr or 0) * 10 .. "%"
end

-- The quests worth a row: ones a friend has too, and road quests only you have (to share).
-- Returns the set { [q] = kind } and the quest you wait on (with the friend), if any.
local function gather(friends)
	local mine = P.mine()
	local wanted = NR.auto and NR.auto.wanted
	local set, waitQ, waitName = {}, nil, nil
	for q, pr in pairs(mine) do
		local any = false
		for _, n in ipairs(friends) do
			local p = P.peers[n]
			if p and p.quests and p.quests[q] ~= nil then any = true break end
		end
		if pr == "r" and any and not waitQ then
			local who = P.waitingOn(q)
			if who then waitQ, waitName = q, who end
		end
		if any then set[q] = "both"
		elseif pr ~= "r" and wanted and wanted(q) then set[q] = "share" end
	end
	if waitQ then set[waitQ] = nil end                  -- the wait line says it already
	return set, mine, waitQ, waitName
end

-- The rows' order: what wants doing first (a quest someone is ready to hand in), then the
-- road's order, then the ones to share. Worked out when the card opens and when the set of
-- quests changes; a row already shown keeps its place.
local order, orderSet = {}, ""
local function setKey(set)
	local ids = {}
	for q in pairs(set) do ids[#ids + 1] = q end
	table.sort(ids)
	return table.concat(ids, ",")
end
local function rank(set, mine, friends)
	local at = roadOrder()
	local list = {}
	for q, kind in pairs(set) do
		local ready = mine[q] == "r"
		for _, n in ipairs(friends) do if theirs(n, q) == "done" then ready = true end end
		list[#list + 1] = { q = q, w = (kind == "share" and 2 or (ready and 0 or 1)), at = at[q] or 1e6 }
	end
	table.sort(list, function(a, b)
		if a.w ~= b.w then return a.w < b.w end
		if a.at ~= b.at then return a.at < b.at end
		return a.q < b.q
	end)
	local out = {}
	for i, e in ipairs(list) do out[i] = e.q end
	return out
end

local function sorted(set, mine, friends, fresh)
	local key = setKey(set)
	if fresh or key ~= orderSet then
		local keep = {}
		if not fresh then for _, q in ipairs(order) do if set[q] then keep[#keep + 1] = q end end end
		local placed = {}
		for _, q in ipairs(keep) do placed[q] = true end
		for _, q in ipairs(rank(set, mine, friends)) do
			if not placed[q] then keep[#keep + 1] = q end
		end
		order, orderSet = keep, key
	end
	return order
end

-- ---------------------------------------------------------------- sharing
-- Why "Share" can't work right now, in plain words, or nil. Only what we know for sure.
function Y.cantShare(q)
	if not C.channel() then return "You're not in a group." end
	if InCombatLockdown and InCombatLockdown() then return "You can't share during a fight." end
	if IsInInstance and IsInInstance() then return "You can't share inside a dungeon." end
	if QL.IsPushableQuest then
		local ok, yes = pcall(QL.IsPushableQuest, q)
		if ok and yes == false then return "This quest can't be shared." end
	end
	return nil
end

-- Shares q through the game's own share: select it, share it, put the selection back. An
-- error never shows. True if the game took it.
function Y.share(q)
	if Y.cantShare(q) or not QuestLogPushQuest then return false end
	local ok = false
	if QL.SetSelectedQuest then
		local old = QL.GetSelectedQuest and QL.GetSelectedQuest() or 0
		ok = pcall(function() QL.SetSelectedQuest(q) QuestLogPushQuest(QL.GetLogIndexForQuestID and QL.GetLogIndexForQuestID(q)) end)
		pcall(QL.SetSelectedQuest, old or 0)
	elseif SelectQuestLogEntry and GetQuestLogIndexByID then
		local old = GetQuestLogSelection and GetQuestLogSelection() or 0
		local i = GetQuestLogIndexByID(q)
		if i and i > 0 then ok = pcall(function() SelectQuestLogEntry(i) QuestLogPushQuest() end) end
		pcall(SelectQuestLogEntry, old or 0)
	end
	if ok then Y.sent[q] = true end
	return ok
end

-- ---------------------------------------------------------------- the frame
local f
local K

-- The two things you can click: a small outlined button that warms under the mouse, faint while it can't.
local function word(parent, label, fn)
	local b = K.pill(parent, label, 40, nil, fn)
	b:SetHeight(Y.SHARE_H)
	rawset(b.t, "role", "tiny")
	b:SetScript("OnEnter", function(self) self.hot = true self:ink() if self.tip then self.tip(self) end end)
	b:SetScript("OnLeave", function(self) self.hot = false self:ink() K.hideTip() end)
	function b:ink()
		self.tone = self.off and "dim" or "accent"
		self:style(NR.skin())
		local t = K.typeOf("tiny", NR.skin())
		K.setFont(self.t, t[1], K.sizeOf(t[2]))
		self.t:ClearAllPoints() self.t:SetPoint("CENTER", 0, -1)      -- (the small words ride high in their line)
		self:SetWidth(math.max(Y.SHARE_W, math.ceil((self.t:GetStringWidth() or 30) + 16)))
	end
	return b
end

local function cell(parent, right)
	local c = K.text(parent, "small", "OVERLAY", right and "RIGHT" or "LEFT")
	c:SetWordWrap(false)
	return c
end

local function makeRow()
	local r = CreateFrame("Button", nil, f)
	r.quest, r.you, r.note = cell(r), cell(r, true), cell(r, true)
	r.cells = { cell(r, true), cell(r, true) }
	r.share = word(r, "Share", function(self) Y.shareRow(self:GetParent()) end)
	r.share.tip = function(self)
		local q = self:GetParent().q
		local why = q and Y.cantShare(q)
		local may = ("%s may already have done it."):format(Y.whoText or "Your friend")
		if why then K.tip(self, why, may) else K.tip(self, "Share this quest with your group.", may) end
	end
	r:SetScript("OnEnter", function(self) Y.rowTip(self) end)
	r:SetScript("OnLeave", K.hideTip)
	return r
end

local function build()
	K = NR.kit
	local win = NakisRoadWindow
	f = CreateFrame("Frame", "NakisRoadParty", win)
	for _, k in ipairs({ "OnShow", "OnHide" }) do f:SetScript(k, function() NR.small.again() NR.kit.breathe() end) end          -- (a gift may have something hanging where this card comes)
	f:SetFrameLevel((win.GetFrameLevel and win:GetFrameLevel() or 1) + 40)
	f:EnableMouse(true)
	NR.small.head(f, "Close the party card", function() Y.close() end)
	f.title:SetText("Party")
	-- the header: the friend's name and level, or (two friends) a name over each column
	f.head = CreateFrame("Button", nil, f)
	f.head:SetScript("OnEnter", function(self) Y.headTip(self) end)
	f.head:SetScript("OnLeave", K.hideTip)
	f.who, f.lvl = cell(f.head), cell(f.head)
	f.heads = { cell(f.head, true), cell(f.head, true), cell(f.head, true) }
	f.rows = {}
	for i = 1, Y.ROWS do f.rows[i] = makeRow() end
	f.more = K.text(f, "note")
	f.empty = K.text(f, "small")
	f.empty:SetWordWrap(true)
	f.empty:SetText("No shared quests yet. Quests you both have show here.")
	f.wait = CreateFrame("Button", nil, f)
	f.wait:SetScript("OnEnter", function(self) Y.rowTip(self) end)
	f.wait:SetScript("OnLeave", K.hideTip)
	f.wait.quest, f.wait.tail = cell(f.wait), cell(f.wait)
	f.wait.go = word(f, "Hand in now", function()
		local q = f.wait.q
		if q and P.letGo then P.letGo(q) end
	end)
	f.wait.go.tip = function(self)
		K.tip(self, ("Hand this one in now, without waiting for %s."):format(f.wait.friend or "your friend"),
			"Only this quest. It still waits for the others.")
	end
	f:Hide()
end

-- ---------------------------------------------------------------- tips
function Y.rowTip(r)
	local q = r.q
	if not q then return end
	local lines = {}
	local pr = P.mine()[q]
	if pr ~= nil then lines[#lines + 1] = "You: " .. (pr == "r" and "ready to hand in" or yours(q, pr)) end
	for _, n in ipairs(Y.shown or {}) do
		local t = theirs(n, q)
		lines[#lines + 1] = n .. ": " .. (t == "done" and "ready to hand in" or t or "doesn't have it")
	end
	if r.share and r.share:IsShown() and not r.share.off then lines[#lines + 1] = "You can share it." end
	K.tip(r, title(q), #lines > 0 and table.concat(lines, "\n") or nil, "ANCHOR_LEFT")
end

function Y.headTip(self)
	local lines = {}
	for _, n in ipairs(Y.friends()) do
		local l = level(n)
		lines[#lines + 1] = l and ("%s, level %d"):format(n, l) or n
	end
	if #lines == 0 then return end
	K.tip(self, "Your party", table.concat(lines, "\n"), "ANCHOR_LEFT")
end

-- ---------------------------------------------------------------- painting
local function cut(name, n)
	if #name <= n then return name end
	while n > 0 and (name:byte(n + 1) or 0) >= 128 and name:byte(n + 1) < 192 do n = n - 1 end      -- (never half a letter: Jörg)
	return name:sub(1, n)                    -- six plain letters: dots would take half the column
end

-- Rows and columns are laid out in whole screen pixels at the card's own scale.
local function snapUp(v, px) return math.ceil(v / px - 0.001) * px end

-- How far under the card your target list begins, in the card's units, where it lies right under it: nil when it stands
-- anywhere else. (Its place counts while it is empty too, or what hangs there would change sides with every step that has
-- nothing to target.)
function Y.toList(win)
	local list = _G.NakisRoadTargetPanel
	if not (list and list.GetLeft and NR.opt("itemButton") and NR.opt("targetList")) then return nil end
	local l, r, t, b = list:GetLeft(), list:GetRight(), list:GetTop(), list:GetBottom()
	local wl, wr, wb = win:GetLeft(), win:GetRight(), win:GetBottom()
	if not (l and r and t and b and wl and wr and wb) then return nil end
	local k = list:GetEffectiveScale() / win:GetEffectiveScale()
	l, r, t, b = l * k, r * k, t * k, b * k
	if math.min(r, wr) - math.max(l, wl) > (r - l) / 2 and b < wb - NR.small.GAP then return wb - t end
end
-- Over or under the road's card. Chosen once, as it opens or after you dragged that one, and by the tallest it can get
-- (`most`): it stays open for an evening and mustn't hop about with each quest that comes and goes.
local gapNow, most, anew = 8, {}, false
local function good(up, h, gap)
	local win = NakisRoadWindow
	local over = NR.small.free(win)
	if up then return h <= over end
	local list = Y.toList(win)
	return (win:GetBottom() or 0) - gap - h >= 0 and not (list and list < gap + h)
end
local function side(h, gap)
	local win = NakisRoadWindow
	if not (win.GetBottom and win:GetBottom()) then return false end
	local new = anew or not f:IsShown()
	if not new and good(Y.above, h, gap) then return Y.above end
	local first = new and 1 or 3
	for i = first, 3 do      -- (the fullest it gets, that without the button's own line, and what it is now)
		local tall = i < 3 and most[i] and math.max(most[i], h) or h
		if good(false, tall, gap) then return false elseif good(true, tall, gap) then return true end
	end
	local over, under = NR.small.free(win), win:GetBottom() - gap      -- no room on either: over your target list, or where there is more
	if h <= under then return false end
	return over > under + (new and 0 or Y.above and -120 or 120)      -- (open already, it goes only for a good deal more)
end
-- How many quests it lists: all its rows, or as many as fit where it stands, or on the other side of the card. On a screen
-- with room for none of it, the fewest. `need(rows)`: how tall it is with so many.
local trimmed = false
local function rowsFor(need, gap)
	trimmed = false
	local win = NakisRoadWindow
	if not (win.GetBottom and win:GetBottom()) then return Y.ROWS end
	local stays = f:IsShown() and not anew
	for pass = stays and 1 or 2, 2 do
		for rows = Y.ROWS, Y.LEAST, -1 do
			trimmed = rows < Y.ROWS
			local h = need(rows)
			if good(Y.above == true, h, gap) or pass == 2 and good(Y.above ~= true, h, gap) then return rows end
		end
	end
	return Y.LEAST
end
local function place(h, gap)
	local win, was, tall = NakisRoadWindow, Y.above, f:GetHeight()
	gapNow = gap
	Y.above = side(h, gap)
	if Y.above then NR.small.hang(f, win, true)      -- clear of the row of tabs
	else
		f:ClearAllPoints()
		f:SetClampedToScreen(true)
		f:SetPoint("TOPLEFT", win, "BOTTOMLEFT", 0, -gap)
		f:SetPoint("TOPRIGHT", win, "BOTTOMRIGHT", 0, -gap)
	end
	f:SetHeight(h)
	if f:IsShown() and (Y.above ~= was or h ~= tall) then NR.small.again() end      -- (a slip or Look up keeps clear of it)
	if Y.above ~= was then NR.kit.breathe() end      -- (a gift may have something hanging there)
end

-- Paints the card from what we know now. `fresh` works the row order out again.
function Y.paint(fresh)
	if not (f and Y.open) then return end
	local px = K.px(f)
	local W = NakisRoadWindow:GetWidth() or 300
	local skin = NR.small.paint(f, W)
	local names = skin.words
	local L, R = NR.small.PAD, W - NR.small.PAD

	local friends = Y.friends()
	local shown = {}
	for i = 1, math.min(2, #friends) do shown[i] = friends[i] end
	Y.shown = shown
	Y.whoText = #shown > 0 and table.concat(shown, " or ") or nil
	local two = #shown == 2
	local set, mine, waitQ, waitName = gather(shown)
	local list = sorted(set, mine, shown, fresh)
	for q in pairs(Y.sent) do if not set[q] or set[q] == "both" then Y.sent[q] = nil end end

	local lineH = K.lineH(f.rows[1].quest)
	local rowH = snapUp(math.max(NR.small.ROW, lineH + 8), px)
	local y = snapUp(NR.small.under(f) + 3, px)

	-- the columns: each friend's measured from its widest cell, right to left from the edge
	local cellsOf, youOf = {}, {}
	for i, q in ipairs(list) do
		if i > Y.ROWS then break end      -- (the columns are as wide as all its rows want them, however many there is room for)
		youOf[i] = yours(q, mine[q])              -- "you" and the names sit over the columns
		cellsOf[i] = {}
		for k, n in ipairs(shown) do cellsOf[i][k] = theirs(n, q) or "" end
	end
	local share = f.rows[1].share
	share:ink()
	local probe = f.rows[1].cells[1]
	local cw = {}
	for k = 1, #shown do
		local widest = Y.COL
		for i in ipairs(cellsOf) do
			probe:SetText(cellsOf[i][k])
			widest = math.max(widest, cellsOf[i][k] == "" and share:GetWidth() or probe:GetStringWidth() or 0)
		end
		f.heads[k + 1]:SetText(cut(shown[k], Y.CUT))
		widest = math.max(widest, f.heads[k + 1]:GetStringWidth() or 0)
		cw[k] = snapUp(widest, px)
	end
	local colRight, x = {}, R
	for k = #shown, 1, -1 do colRight[k] = x x = x - cw[k] - snapUp(Y.GAP, px) end
	local probeYou = f.rows[1].you
	local youW = 0
	for i in ipairs(youOf) do probeYou:SetText(youOf[i]) youW = math.max(youW, probeYou:GetStringWidth() or 0) end
	if #shown > 0 then f.heads[1]:SetText("you") youW = math.max(youW, f.heads[1]:GetStringWidth() or 0) end
	youW = snapUp(youW, px)
	local youRight = x
	local nameRight = youRight - youW - snapUp(8, px)

	-- the header: "Ana  level 24", or a name over each column
	f.head:ClearAllPoints()
	f.head:SetPoint("TOPLEFT", f, "TOPLEFT", L, -y)
	f.head:SetPoint("RIGHT", f, "LEFT", R, 0)
	local headH = snapUp(lineH + 2, px)
	f.head:SetHeight(headH)
	for k = 1, 3 do f.heads[k]:Hide() end
	if #shown > 0 then
		f.heads[1]:ClearAllPoints()
		f.heads[1]:SetPoint("RIGHT", f, "TOPLEFT", youRight, -(y + headH / 2))      -- on the name line's middle
		K.ink(f.heads[1], skin.sub)
		f.heads[1]:Show()
		for k = 1, (two and 2 or 0) do       -- one friend: named once, on the left; "you" alone says whose column is whose
			local h = f.heads[k + 1]
			h:ClearAllPoints()
			h:SetPoint("RIGHT", f, "TOPLEFT", colRight[k], -(y + headH / 2))
			K.ink(h, names.who)
			h:Show()
		end
	end
	if #shown == 1 then
		local n = shown[1]
		f.who:SetText(n)
		f.who:ClearAllPoints()
		f.who:SetPoint("LEFT", f.head, "LEFT", 0, 0)
		K.ink(f.who, names.who)
		local l = level(n)
		f.lvl:SetText(l and ("level %d"):format(l) or "")
		f.lvl:ClearAllPoints()
		f.lvl:SetPoint("LEFT", f.who, "RIGHT", snapUp(10, px), 0)
		K.ink(f.lvl, skin.sub)
		f.who:Show() f.lvl:Show()
	else
		f.who:Hide() f.lvl:Hide()
	end
	f.head:Show()
	y = y + headH + snapUp(2, px)

	most[2] = y + Y.ROWS * rowH + snapUp(K.lineH(f.more) + 6, px) + snapUp(6, px) + rowH + 11      -- every row, "+2 more" and the one that waits
	most[1] = most[2] + rowH
	-- the wait's words first: how much room they leave its button says how many lines it takes
	local w = f.wait
	local go, goW, tailW = w.go, 0, 0
	if waitQ then
		go:ink()
		w.tail:SetText(": waiting for " .. NR.hex(names.who) .. waitName .. "|r")
		goW, tailW = go:GetWidth() or 60, w.tail:GetStringWidth() or 90
	end
	local room = (R - L) - tailW - goW - 12
	local own = room < 90                       -- too tight: the button takes its own line
	local top, moreH = y, snapUp(K.lineH(f.more) + 6, px)
	local rows = rowsFor(function(n)
		local wait = waitQ and (own and 2 or 1) * rowH + (#list > 0 and snapUp(6, px) or 0) or 0
		return snapUp(top + math.min(#list, n) * rowH + (#list > n and moreH or 0) + wait + 11, px)
	end, snapUp(8, px))

	-- the quest rows
	for i, r in ipairs(f.rows) do
		local q = i <= rows and list[i]
		if q then
			r.q = q
			r:ClearAllPoints()
			r:SetPoint("TOPLEFT", f, "TOPLEFT", L, -y)
			r:SetPoint("RIGHT", f, "LEFT", R, 0)
			r:SetHeight(rowH)
			local mid = -rowH / 2
			r.quest:SetText(title(q))
			K.ink(r.quest, names.quest)
			r.you:SetText(youOf[i])
			K.ink(r.you, youOf[i] == "done" and skin.good or skin.text)
			r.you:ClearAllPoints()
			r.you:SetPoint("RIGHT", r, "TOPLEFT", youRight - L, mid)
			r.share:Hide()
			r.note:Hide()
			local shareAt
			for k = 1, 2 do
				local c = r.cells[k]
				local t = cellsOf[i][k]
				if k <= #shown and t ~= "" then
					c:SetText(t)
					K.ink(c, t == "done" and skin.good or skin.sub)
					c:ClearAllPoints()
					c:SetPoint("RIGHT", r, "TOPLEFT", colRight[k] - L, mid)
					c:Show()
				else
					c:Hide()
					if k <= #shown and not shareAt and NR.auto and NR.auto.wanted and NR.auto.wanted(q) and mine[q] ~= "r" then shareAt = k
					elseif k <= #shown then                  -- nothing there: a quiet dash holds the column
						c:SetText("-")
						K.ink(c, skin.dim)
						c:ClearAllPoints()
						c:SetPoint("RIGHT", r, "TOPLEFT", colRight[k] - L, mid)
						c:Show()
					end
				end
			end
			local nameR = nameRight
			if Y.sent[q] then
				r.note:SetText("Sent to your group")
				K.ink(r.note, skin.sub)
				r.note:ClearAllPoints()
				r.note:SetPoint("RIGHT", r, "TOPLEFT", R - L, mid)
				r.note:Show()
				r.you:Hide()
				for k = 1, 2 do r.cells[k]:Hide() end
				nameR = math.min(nameR, R - (r.note:GetStringWidth() or 90) - 8)
			else
				r.you:Show()
				if shareAt then
					local b = r.share
					b.off = Y.cantShare(q) and true or false
					b:ClearAllPoints()
					b:SetPoint("RIGHT", r, "TOPLEFT", colRight[shareAt] - L, mid)
					b:ink()
					b:Show()
				end
			end
			r.quest:ClearAllPoints()
			r.quest:SetPoint("LEFT", r, "TOPLEFT", 0, mid)
			r.quest:SetWidth(math.max(20, nameR - L))
			r:Show()
			y = y + rowH
		else
			r.q = nil
			r:Hide()
		end
	end

	-- "+2 more", or (nothing at all) a word on what will show
	local extra = #list - rows
	if extra > 0 then
		f.more:SetText(("+%d more"):format(extra))
		K.ink(f.more, skin.sub)
		f.more:ClearAllPoints()
		f.more:SetPoint("TOPLEFT", f, "TOPLEFT", L, -(y + snapUp(3, px)))
		f.more:Show()
		y = y + snapUp(K.lineH(f.more) + 6, px)
	else
		f.more:Hide()
	end
	if #list == 0 and not waitQ then
		f.empty:ClearAllPoints()
		f.empty:SetPoint("TOPLEFT", f, "TOPLEFT", L, -(y + snapUp(4, px)))
		f.empty:SetWidth(R - L)
		K.ink(f.empty, skin.soft)
		f.empty:Show()
		y = y + snapUp((f.empty:GetStringHeight() or lineH) + 8, px)
	else
		f.empty:Hide()
	end

	-- the wait: the quest's name gives way first; "waiting for Ana" and "Hand in now" keep their width
	if waitQ then
		if #list > 0 then y = y + snapUp(6, px) end
		w.q, w.friend = waitQ, waitName
		w.quest:SetText(title(waitQ))
		K.ink(w.quest, names.quest)
		K.ink(w.tail, skin.sub)
		w:ClearAllPoints()
		w:SetPoint("TOPLEFT", f, "TOPLEFT", L, -y)
		w:SetPoint("RIGHT", f, "LEFT", R, 0)
		w:SetHeight(rowH)
		local mid = -rowH / 2
		w.quest:ClearAllPoints()
		w.quest:SetPoint("LEFT", w, "TOPLEFT", 0, mid)
		local nameW = math.max(20, own and ((R - L) - tailW) or room)
		w.quest:SetWidth(math.min(nameW, (w.quest:GetStringWidth() or nameW) + 1))
		w.tail:ClearAllPoints()
		w.tail:SetPoint("LEFT", w.quest, "RIGHT", 0, 0)
		y = y + rowH
		go:ClearAllPoints()
		if own then
			go:SetPoint("RIGHT", f, "TOPLEFT", R, -(y + rowH / 2))
			y = y + rowH
		else
			go:SetPoint("RIGHT", f, "TOPLEFT", R, -(y - rowH / 2))
		end
		w:Show() go:Show()
	else
		w.q = nil
		w:Hide() w.go:Hide()
	end

	place(snapUp(y + 11, px), snapUp(8, px))
	f:Show()
end

-- ---------------------------------------------------------------- open and close
function Y.isOpen() return Y.open and f and f:IsShown() or false end

function Y.openCard()
	if not Y.wanted() then return false end
	if not f then build() end
	Y.open = true
	Y.paint(true)
	return true
end

function Y.close()
	Y.open = false
	if f then f:Hide() end
	if NR.kit then NR.kit.hideTip() end
end

function Y.toggle()
	if Y.isOpen() then Y.close() else Y.openCard() end
end

-- Share from a row: says so on the row when the game took it.
function Y.shareRow(r)
	local q = r and r.q
	if not q then return end
	if Y.share(q) then Y.paint() end
end

-- Something about the group changed (a message, a friend left, our log): paint again, once.
-- With no friend left the card goes away with its mark.
local hadFriends = false
function Y.changed(fresh)
	local has = Y.wanted()
	if has ~= hadFriends then
		hadFriends = has
		if not has then Y.close() end
		if G.onChange then G.onChange() end           -- the card's people mark comes and goes
	end
	if Y.open and has then Y.paint(fresh) end
end

NR.onBatch("quests", function() if Y.open then Y.paint() end end)
NR.on("GROUP_ROSTER_UPDATE", function()
	-- a friend joining or leaving starts the order over; a group that ended takes the card with it
	if Y.open and not Y.wanted() then Y.close() end
	Y.changed(true)
end)
NR.on("QUEST_DATA_LOAD_RESULT", function() if Y.open then Y.paint() end end)
NR.on("PLAYER_REGEN_DISABLED", function() if Y.open then Y.paint() end end)    -- Share dims in a fight
NR.on("PLAYER_REGEN_ENABLED", function() if Y.open then Y.paint() end end)
NR.onSkin(function() if Y.open then Y.paint() end end)
NR.window.onMoved(function(grew)
	if not (Y.open and f) then return end
	if grew and not trimmed and good(Y.above, f:GetHeight(), gapNow) then return place(f:GetHeight(), gapNow) end
	if grew then return Y.paint() end      -- (it may list more now, or has to do with fewer)
	anew = true
	Y.paint()
	anew = false
end)
if NR.kit and NR.kit.onRemeasure then NR.kit.onRemeasure(function() if Y.open then Y.paint() end end) end
C.onHello(function() Y.changed() end)
