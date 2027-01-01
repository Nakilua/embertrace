-- Notes: the pages you write yourself. On the left a few ruled lines, a pen, and a pin that keeps the place with the
-- words. On the right, and on as many leaves as it takes, what you wrote before, newest first. What you typed and did
-- not write down yet stays on the lines until you do, over a turned page and a shut book, but not over a logout.
-- The box holds the keyboard only while you write: any click beside it, a turned page or a fight gives it back.
local NR = _G.EmbertraceFishingHost
if not NR or not NR.kit then return end
local K, F = NR.kit, NR.fishing
local J = F.j
local B, W = J.book, J.know

local MOST, NEAR = 240, 40             -- letters to a note, and how few are left when the page begins to say so
local PITCH = 30                       -- the ruled lines are this far apart, the same ones on both pages
local TOP, NIB = 6, 19                 -- where the first line of words starts, and how far under its top the rule runs
local FROM, LINES, DEEP = 9, 5, 17     -- you write from the tenth line on, over five of them; a page has seventeen
local ASK = 4                          -- seconds "Tear it out?" waits for its second click
local floor, max, min = math.floor, math.max, math.min

local function clock() return GetTime and GetTime() or 0 end
local function tenth(v) return v and floor(v * 10 + 0.5) / 10 or false end
local function trim(s) return (s:match("^%s*(.-)%s*$")) end

-- ---------------------------------------------------------------- places
local names = {}
local function placeName(map)
	if not map then return nil end
	local n = names[map]
	if not n then
		local z, G = W.zone(map), NR.gathering
		n = z and z.name or G and G.zoneName and G.zoneName(map) or false
		names[map] = n
	end
	return n or nil
end
local function here()
	local T = NR.travel
	if not (T and T.where) then return false, false, false end
	local map, x, y = T.where()
	-- (inside a cave the game knows the zone and not the spot)
	if not map then map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player") end
	return map or false, tenth(x), tenth(y)
end

-- ---------------------------------------------------------------- what is being written
-- `on`: the place goes with it; `fixed`: a place you were sent with, not where you stand; `note`: the older one you are changing
local pen = { text = "", map = false, x = false, y = false, on = true, fixed = false, note = false }
local kept = { from = 1 }              -- what lay on the lines when you began to change that one, and the pages you came from
local half = setmetatable({}, { __mode = "k" })      -- [note] = its words half changed, when something else came between
local fill = true                      -- the box has to be told: its words were changed here and not by typing
local wants = false                    -- the page is on its way, and the pen goes to it
local page                             -- the writing page, once it is built
local asking, asked, askedAt = false, 0, 0      -- the note that asks "Tear it out?", which asking that was, and when
local dress                            -- paints what changes while you type

local function carry(from, to)
	for k in pairs(pen) do to[k] = from[k] end
	fill = true
end
local function stand() pen.map, pen.x, pen.y = here() end
local function follow() if pen.text == "" and not pen.fixed and not pen.note then stand() end end      -- until you begin, the pin goes where you go
local function drop() if page and page.e.held then page.e:ClearFocus() end end
local function take()
	if InCombatLockdown and InCombatLockdown() then return end      -- your keys are for the fight
	page.e:SetFocus()
	if page.e.SetCursorPosition then page.e:SetCursorPosition(#pen.text) end
end
local function indexOf(n) for i, o in ipairs(F.notes()) do if o == n then return i end end end

-- ---------------------------------------------------------------- the notes, dealt out over the pages
-- Asked for at every draw of any page of the book: worked out again only when a note or the size of the letters changed.
local list, tall, first = {}, {}, {}   -- newest first; how many lines each one takes; the first one of every page
local spreads, stale = {}, true
local ruler, ruled                     -- a line of words nobody sees, to measure with
local pitch, air, sit = PITCH, 0, 0    -- the lines as this screen draws them, what lies between two lines of words, how far smaller letters come down to theirs
local cut = 0                          -- counts every dealing out: a page laid out for an older one is laid out again
local function measure(text)
	if not ruler then
		ruler = J.text(B.win or UIParent, "hand")
		ruler:Hide()
		ruler:SetPoint("TOPLEFT")
		if ruler.SetNonSpaceWrap then ruler:SetNonSpaceWrap(true) end
	end
	ruler:SetWidth(B.TEXT_W)
	ruler:SetSpacing(0)
	ruler:SetText("A")
	local one = max(1, tonumber(ruler:GetStringHeight()) or 0)
	ruler:SetText("A\nA")
	local line = (tonumber(ruler:GetStringHeight()) or 0) - one
	if line < 4 then line = J.TYPE.hand[2] end
	air = pitch - line
	ruler:SetText(text)
	return max(1, floor(((tonumber(ruler:GetStringHeight()) or one) - one) / line + 1.5))      -- how many lines it takes
end
local function span(a, b)
	local from, to = J.when(list[b].t), J.when(list[a].t)
	return from == to and to or from == "" and to or ("%s to %s"):format(from, to)
end
local function deal()
	local _, size = nil, nil
	if ruler then _, size = ruler:GetFont() end
	if not stale and size == ruled then return end
	stale = false
	local px = K.px(B.win or UIParent)
	pitch = floor(PITCH / px + 0.5) * px
	for i = #list, 1, -1 do list[i], tall[i] = nil, nil end
	for i = #first, 1, -1 do first[i] = nil end
	local all = F.notes()
	for i = #all, 1, -1 do
		local n = all[i]
		if type(n) == "table" and type(n.text) == "string" then list[#list + 1] = n end
	end
	-- a line for the day and the place, the words, a line of air
	local y = DEEP
	measure("A")
	for i, n in ipairs(list) do
		tall[i] = 1 + min(DEEP - 1, measure(n.text))
		if y + tall[i] > DEEP then first[#first + 1] = i y = 0 end
		y = y + tall[i] + 1
	end
	if ruler then _, ruled = ruler:GetFont() end
	sit, cut = floor(max(0, J.TYPE.hand[2] - (ruled or J.TYPE.hand[2])) * 0.88 / px + 0.5) * px, cut + 1
	first[#first + 1] = #list + 1      -- where the last page ends
	local pages = max(1, #first - 1)
	for s = 1, max(#spreads, 1 + floor(pages / 2)) do
		if s > 1 + floor(pages / 2) then spreads[s] = nil
		else
			local t = spreads[s] or { left = s == 1 and "write" or "list", right = "list", arg = s, name = s == 1 and "write" or "n" .. s }
			local l, r = s * 2 - 2, s * 2 - 1
			t.head = l > 0 and first[l + 1] and span(first[l], first[l + 1] - 1) or nil
			t.headRight = first[r + 1] and span(first[r], first[r + 1] - 1) or nil
			spreads[s] = t
		end
	end
end
local function spreadOf(n)
	deal()
	for i, o in ipairs(list) do
		if o == n then
			for k = 1, #first - 1 do if i < first[k + 1] then return floor(k / 2) + 1 end end
		end
	end
	return 1
end

-- ---------------------------------------------------------------- writing one down, changing one, tearing one out
local function aside()                 -- away from the older note, back to what lay on the lines before
	if not pen.note then return end
	half[pen.note] = pen.text ~= pen.note.text and pen.text or nil
	carry(kept, pen)
end
local function leave()
	half[pen.note] = nil
	carry(kept, pen)
	drop()
	local s = kept.from
	if s > 1 then B.go("notes", s) else B.redraw(true) end
end
local function save()
	local text = trim(page.e:GetText() or pen.text)
	drop()
	if text == "" then return end
	J.sound("tick")
	local n = pen.note
	local i = n and indexOf(n)
	if i then
		half[n] = nil
		carry(kept, pen)
		F.setNote(i, text)
		local s = spreadOf(n)          -- it lies where it lay: go and see
		if s > 1 then return B.go("notes", s) end
	else
		F.addNote(text, pen.on and pen.map or nil, pen.on and pen.x or nil, pen.on and pen.y or nil)
		pen.text, pen.on, pen.fixed, pen.note, fill = "", true, false, false, true
	end
	B.redraw()
end
local function change(n)
	asking = false
	K.hideTip()
	if pen.note ~= n then
		aside()
		carry(pen, kept)
		pen.text, pen.map, pen.x, pen.y, pen.on, pen.note = half[n] or n.text, n.map or false, n.x or false, n.y or false, true, n
	end
	local _, at = B.where()
	kept.from = at
	wants = true
	B.go("notes", "write")
end
local function tear(r)
	local n = r.note
	if asking ~= n then
		asking, asked, askedAt = n, asked + 1, clock()
		local mine = asked
		K.hideTip()
		J.paint(r.close.i, r.close.rest)
		r:dress()
		if C_Timer and C_Timer.After then
			C_Timer.After(ASK, NR.timed(function()
				if asked ~= mine or asking ~= n then return end
				asking = false
				if r.note == n then r:dress() end
			end, "fishing notes"))
		end
		return
	end
	if clock() - askedAt < 0.35 then return end      -- (a double click is one click)
	asking = false
	r.ask:Hide()
	J.sound("page")
	local function out()
		if pen.note == n then carry(kept, pen) end
		local i = indexOf(n)
		if i then F.dropNote(i) end
	end
	if J.moving() then K.fade(r, 1, 0, 0.2, out) else out() end
end

-- ---------------------------------------------------------------- the ruled lines
-- The words must stand on them whatever the scale: both are set in whole pixels, and again when those change.
local function rule(p, from, n, a)
	if not p.rule then
		p.rule = {}
		for k = 1, n do p.rule[k] = J.line(p, "soft", a) end
	end
	if p.cut == cut then return false end
	p.cut = cut
	local px = K.px(p)
	for k, l in ipairs(p.rule) do
		l:ClearAllPoints()
		l:SetPoint("TOPLEFT", 0, -floor((TOP + NIB) / px + 0.5) * px - (from + k - 1) * pitch)
		l:SetPoint("RIGHT")
	end
	return true
end

-- ---------------------------------------------------------------- the left page: a few lines and a pen
local function typed(p, user)
	local e = p.e
	local text = e:GetText() or ""
	if text == pen.text then return end
	-- no more lines than are ruled: the letter that would start one too many is not taken
	if user and measure(text:find("\n$") and text .. "A" or text) > LINES then
		local at = e.GetCursorPosition and tonumber(e:GetCursorPosition()) or #text
		p.full = true
		e:SetText(pen.text)
		if e.SetCursorPosition then e:SetCursorPosition(max(0, at - (#text - #pen.text))) end
		return dress(p)
	end
	p.full = false
	-- the place is where you stood when you began
	follow()
	pen.text = text
	if user and J.moving() then
		p.dip = not p.dip
		p.quill.i:SetPoint("BOTTOMLEFT", p.dip and 1 or 0, p.dip and 2 or 0)
	end
	dress(p)
end
function dress(p)
	local bare = trim(pen.text) == ""
	p.hint:SetShown(pen.text == "")
	if bare then p.save.hot = false end      -- (switched off under the mouse: nothing tells it the mouse has gone)
	p.save:off(bare)
	local left = MOST - (tonumber(p.e.GetNumLetters and p.e:GetNumLetters()) or #pen.text)
	local over = p.full or left <= 0
	p.left:SetText(over and "The page is full" or left <= NEAR and ("%s left"):format(J.count(left, "letter")) or "")
	J.ink(p.left, over and "ember" or "faint")
	-- the pin
	local name = placeName(pen.map)
	p.pin:SetShown(name ~= nil)
	if not name then return end
	local on = pen.on
	local spot = pen.x and ("%s, %.1f %.1f"):format(name, pen.x, pen.y) or name
	p.pin:set((on and "Pinned to %s" or "Pin it to %s"):format(spot))
	p.pin:off(pen.note and true or false)
	J.paint(p.tack, on and "ember" or "faint", on and 0.9 or 0.7)
end
local function writeBuild(p)
	page = p
	p.pic = J.paint(J.art(p, "scene-5"), "ink", 0.85)
	p.pic:SetSize(p.w, p.w / 2)
	p.pic:SetPoint("TOP", 0, 6)
	p.title = J.text(p, "title", "ink", "CENTER")
	p.title:SetPoint("TOP", 0, -206)
	p.orn = J.rule(p, 250)
	p.orn:SetPoint("TOP", 0, -242)
	p.rule, p.cut = false, false
	p.hint = J.text(p, "hand", "faint")
	p.hint:SetAlpha(0.8)
	p.hint:SetText("Write here, like: the end of the pier is quiet.")
	-- the whole ruled part takes the click: in the game a box may be only as tall as its words
	p.pad = CreateFrame("Button", nil, p)
	p.pad:SetPoint("TOPLEFT", 0, -FROM * PITCH)
	p.pad:SetPoint("RIGHT")
	p.pad:SetHeight(LINES * PITCH + 4)
	p.pad:SetScript("OnClick", NR.timed(function() take() end))
	local e = CreateFrame("EditBox", nil, p)
	p.e, p.full, p.dip = e, false, false
	e.held = false
	if e.SetAutoFocus then e:SetAutoFocus(false) end
	if e.SetMultiLine then e:SetMultiLine(true) end
	if e.SetMaxLetters then e:SetMaxLetters(MOST) end
	K.setFont(e, rawget(p.hint, "askFace"), rawget(p.hint, "askSize"))
	if e.SetShadowColor then e:SetShadowColor(0, 0, 0, 0) end
	if e.SetHighlightColor then e:SetHighlightColor(0.45, 0.325, 0.2, 0.35) end
	J.ink(e, "ink")
	if e.SetJustifyH then e:SetJustifyH("LEFT") end
	if e.SetJustifyV then e:SetJustifyV("TOP") end
	e:SetSize(p.w, LINES * PITCH)
	e:SetFrameLevel(p.pad:GetFrameLevel() + 2)
	-- the pen stands where the next letter goes
	p.quill = CreateFrame("Frame", nil, e)
	p.quill:SetSize(20, 20)
	p.quill:SetPoint("BOTTOMLEFT", e, "TOPLEFT", 0, -NIB)
	p.quill.i = J.icon(p.quill, "quill", 20, "teal")
	p.quill.i:ClearAllPoints()
	p.quill.i:SetPoint("BOTTOMLEFT")
	p.quill:Hide()
	e:SetScript("OnCursorChanged", function(_, x, y)
		p.quill:ClearAllPoints()
		p.quill:SetPoint("BOTTOMLEFT", e, "TOPLEFT", floor(min(x or 0, p.w - 14) + 0.5), floor((y or 0) + 0.5) - NIB + sit)
	end)
	e:SetScript("OnTextChanged", NR.timed(function(_, user) typed(p, user) end))
	e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	e:SetScript("OnEnterPressed", NR.timed(function(self)
		if not (IsShiftKeyDown and IsShiftKeyDown()) then return save() end
		if (self:GetText() or "") == pen.text then self:Insert("\n") end      -- (if the game has not put it in itself)
	end))
	e:SetScript("OnEditFocusGained", NR.timed(function(self)
		if InCombatLockdown and InCombatLockdown() then return self:ClearFocus() end      -- (a click on the box itself)
		self.held = true
		follow() dress(p)
		p.quill:Show()
		pcall(self.RegisterEvent, self, "GLOBAL_MOUSE_DOWN")
	end))
	e:SetScript("OnEditFocusLost", NR.timed(function(self)
		self.held = false
		p.quill:Hide()
		if self.HighlightText then self:HighlightText(0, 0) end
		pcall(self.UnregisterEvent, self, "GLOBAL_MOUSE_DOWN")
	end))
	e:SetScript("OnEvent", function(self)
		if not (p.pad:IsMouseOver() or p.pin:IsMouseOver()) then self:ClearFocus() end
	end)
	p.pin = J.link(p, "", function()
		if pen.on then pen.on = false else
			pen.on = true
			if not pen.fixed then stand() end      -- pinned again: to where you are now
		end
		J.sound("tick")
		dress(p)
	end, { icon = "pin", role = "small", tip = function()
		return pen.on and "The note leads back to this spot. Click to leave the place out." or "Click to keep the place with the note."
	end })
	p.tack = p.pin.mark
	p.pin.mark = false                 -- its colour says pinned or not, never the mouse
	p.pin:SetPoint("LEFT", p, "TOPLEFT", 0, -TOP - (FROM + LINES) * PITCH - 13)
	p.left = J.text(p, "small", "faint", "RIGHT")
	p.left:SetPoint("RIGHT", p, "TOPRIGHT", 0, -TOP - (FROM + LINES) * PITCH - 13)
	p.save = J.link(p, "Write it down", save, { icon = "quill" })
	p.save:SetPoint("BOTTOMLEFT", 0, 4)
	p.back = J.link(p, "Leave it as it was", leave, { role = "small" })
	p.back:SetPoint("BOTTOMRIGHT", 0, 4)
	p:SetScript("OnHide", function()
		drop()
		if trim(pen.text) == "" then pen.fixed = false end
	end)
end
local function writePaint(p)
	deal()
	if rule(p, FROM, LINES, 0.34) then
		p.e:SetPoint("TOPLEFT", 0, -TOP - sit - FROM * pitch)
		p.hint:SetPoint("TOPLEFT", 0, -TOP - sit - FROM * pitch)
		if p.e.SetSpacing then p.e:SetSpacing(air) end
	end
	follow()
	if fill then p.full, fill = false, false p.e:SetText(pen.text) end
	local old = pen.note and true or false
	p.title:SetText(old and "Change a note" or "Write a note")
	p.save:set(old and "Keep the change" or "Write it down")
	p.back:SetShown(old)
	dress(p)
	if wants then
		wants = false
		if p:IsVisible() then take() end      -- (shut again before the leaf was down: nobody waits for a pen)
	end
end

-- ---------------------------------------------------------------- the pages of notes
local function rest(p, quick)          -- every note where it belongs, and what is new comes up out of the paper
	p:SetScript("OnUpdate", nil)
	for i = 1, p.n do
		local r = p.row[i]
		r:SetPoint("TOPLEFT", 0, -r.y)
		if r.fresh then K.fade(r, quick and 1 or 0, 1, quick and 0 or r.fresh) r.fresh = false end
	end
end
-- a note came or went: the others make room first
local function slide(p, dt)
	p.t = p.t + min(dt or 0.016, 0.05)
	local k = min(1, p.t / 0.28)
	if k >= 1 then return rest(p) end
	local back = (1 - k) ^ 3
	for i = 1, p.n do
		local r = p.row[i]
		r:SetPoint("TOPLEFT", 0, -floor(r.y + (r.was - r.y) * back + 0.5))
	end
end
local slideTimed = NR.timed(slide, "fishing notes")

local function hot(r, on)
	if r.hot == on then return end
	r.hot = on
	r:dress()
end
local function makeRow(p)
	local r = CreateFrame("Frame", nil, p)
	r:SetWidth(p.w)
	r.note, r.hot, r.y, r.was, r.fresh, r.cut = false, false, 0, 0, false, false
	r:EnableMouse(true)
	if r.SetMouseClickEnabled then r:SetMouseClickEnabled(false) end      -- (only the hover: the book is still dragged by its page)
	r.day = J.text(r, "small", "faint")
	r.day:SetPoint("LEFT", r, "TOPLEFT", 0, -11)
	r.place = J.link(r, "", function() local n = r.note J.lead(n.map, n.x, n.y, placeName(n.map)) end, { icon = "pin", role = "small", size = 14, tip = function()
		local n = r.note
		return J.leading(n.map, n.x, n.y) and "Stop leading" or "Take me there"
	end })
	r.place:SetPoint("LEFT", r, "TOPLEFT", 58, -11)
	r.words = J.text(r, "hand")
	r.words:SetWidth(p.w)
	if r.words.SetNonSpaceWrap then r.words:SetNonSpaceWrap(true) end
	r.close = J.mark(r, "close", 14, function() tear(r) end, "Tear it out")
	r.close:SetPoint("RIGHT", r, "TOPRIGHT", 7, -11)
	r.quill = J.mark(r, "quill", 16, function() change(r.note) end, "Change it")
	r.quill:SetPoint("RIGHT", r.close, "LEFT", 0, 0)
	r.ask = J.link(r, "Tear it out?", function() tear(r) end, { ink = "ember", role = "small" })
	r.ask:SetPoint("RIGHT", r, "TOPRIGHT", 0, -11)
	function r:dress()
		local ask = asking == self.note
		self.close:SetShown(self.hot and not ask)
		self.quill:SetShown(self.hot and not ask and pen.note ~= self.note)
		self.ask:SetShown(ask)
	end
	r:SetScript("OnEnter", function(self) hot(self, true) end)
	r:SetScript("OnLeave", function(self) hot(self, self:IsMouseOver() and true or false) end)
	for _, b in ipairs({ r.place, r.close, r.quill, r.ask }) do
		b:HookScript("OnEnter", function() hot(r, true) end)
		b:HookScript("OnLeave", function() hot(r, r:IsMouseOver() and true or false) end)
	end
	return r
end
local function listBuild(p)
	p.row, p.at, p.n, p.k, p.t, p.flow = {}, {}, 0, 0, 0, false
	p.rule, p.cut = false, false
	p.none = J.text(p, "hand", "soft")
	p:SetScript("OnHide", function() rest(p, true) end)
end
local function listPaint(p, s, side)
	deal()
	if rule(p, 0, DEEP, 0.2) then p.none:SetPoint("TOPLEFT", 0, -TOP - sit) end
	if s > 1 then drop() end           -- the page you wrote on is going: the keys are yours again before the leaf is down
	local k = s * 2 - (side == "left" and 2 or 1)
	local a, b = first[k], (first[k + 1] or 0) - 1
	if not first[k + 1] then a, b = 1, 0 end
	local flow = p.flow and p.k == k and J.moving()
	p.flow, p.k, p.n = false, k, b - a + 1
	local y, moved = TOP, false
	for i = a, b do
		local n = list[i]
		local r = p.row[i - a + 1]
		if not r then
			r = makeRow(p)
			p.row[i - a + 1] = r
		end
		if r.note ~= n then
			r.note, r.fresh = n, false
			K.fade(r, 1, 1, 0)
			r.hot = r:IsMouseOver() == true
		end
		r:SetHeight(tall[i] * pitch)
		r.y, r.was = y, y
		if flow then
			local was = p.at[n]
			if not was then r:SetAlpha(0) r.fresh = i == 1 and 0.9 or 0.3
			elseif was ~= y then r.was, moved = was, true end
		end
		r.day:SetText(J.when(n.t))
		local name = placeName(n.map)
		r.place:SetShown(name ~= nil)
		if name then
			local on = n.x and J.leading(n.map, n.x, n.y) and true or false
			r.place.ink = on and "ember" or "teal"
			J.setIcon(r.place.mark, on and "compass" or "pin")
			r.place:set(name):off(not n.x)
		end
		if r.cut ~= cut then
			r.cut = cut
			r.words:SetPoint("TOPLEFT", 0, -pitch - sit)
			r.words:SetSpacing(air)
		end
		r.words:SetText(n.text)
		J.ink(r.words, pen.note == n and "faint" or "ink")
		r:dress()
		r:Show()
		y = y + (tall[i] + 1) * pitch
	end
	for i = p.n + 1, #p.row do p.row[i]:Hide() p.row[i].note = false end
	for n in pairs(p.at) do p.at[n] = nil end
	for i = 1, p.n do p.at[p.row[i].note] = p.row[i].y end
	if moved then
		p.t = 0
		slide(p, 0)
		p:SetScript("OnUpdate", slideTimed)
	else rest(p) end
	p.none:SetText(k == 1 and p.n == 0 and "What you write is kept here, with the day and the place." or "")
end

-- ---------------------------------------------------------------- the chapter
B.chapter("notes", {
	name = "Notes", icon = "quill", order = 6, tip = "Your own words, pinned to a spot if you like",
	spreads = function() deal() return spreads end,
	sheets = {
		write = { build = writeBuild, paint = writePaint },
		list = { build = listBuild, paint = listPaint },
	},
})
F.listen(function(what)
	if what ~= "note" then return end
	stale = true
	for _, made in pairs(B.chapters.notes.made) do
		local p = made.list
		if p and p:IsVisible() then p.flow = true end
	end
end)
K.onRemeasure(function() stale = true if B.isOpen("notes") then B.redraw() end end)
NR.on("PLAYER_REGEN_DISABLED", drop)

-- From the ring: the book opens on the writing page with the pen in your hand, and the note is pinned to that place.
J.note = {}
function J.note.write(map, x, y)
	aside()
	pen.on, pen.fixed = true, map and true or false
	if map then pen.map, pen.x, pen.y = map, tenth(x), tenth(y) elseif trim(pen.text) == "" then stand() end
	wants = true
	B.open("notes", "write")
end
