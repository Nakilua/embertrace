-- Pin.lua: the form. Five kinds of note, each with as little to do as it can have: a name, and the rest stands there already.
-- P.sheets.pin. What is half written stays, each kind its own, until it is pinned or you log out. Nothing here is told to anybody before "Pin it up".
--   U.page.show("pin")                 opens it where you left it
--   P.pin.open(kind, item, n)          opens it on a kind ("b" "m" "h" "k" "o"), with a thing in it if you like
--   P.pin.take(link) -> taken?         what a shift-click or a drop does: puts that thing (or quest) in
local NR = _G.EmbertraceGuildHost
if not NR or not NR.guild or not NR.guild.hall then return end
local U, K, C = NR.guild, NR.kit, NR.comms
local P = U.hall
local B, S, T, W = U.board, U.say, U.things, U.words
local M = {}
P.pin = M
local floor, max, min = math.floor, math.max, math.min
local KINDS = { { "b", "Bring me", "sprout" }, { "m", "Make me", "hammer" }, { "h", "Help me", "hand" }, { "k", "Hunt", "swords" }, { "o", "Offer", "talk" } }
local LABEL = { b = "Bring me", m = "Make me", h = "Help with", k = "Hunt", o = "I can" }
local WHEN = { b = "You pay when it arrives.", m = "You pay when it arrives. Whoever makes it brings the mats.", h = "You pay when the help is done.", k = "You pay when you say the fight was won." }
local LEFT = 88                      -- where the boxes begin; their names stand before it

local s, g, list                     -- the form, its measures, the list under a box
local draft, kind = {}, "b"          -- [kind] = what is half written
local function cur()
	local d = draft[kind]
	if not d then d = { kind = kind, n = kind == "b" and 20 or kind == "m" and 1 or 0, pay = 0, from = "o", text = "", own = "" } draft[kind] = d end
	return d
end
local function may(k)                -- a Self-Found can't be handed anything, and nobody is hunted on Hardcore
	if k == "k" then return not U.people.hardcore() end
	return not ((k == "b" or k == "m") and U.people.selfFound())
end
local function favors(d) return d.kind == "h" or d.kind == "k" end
local function blank(t) return not t or not t:find("%S") end
local function whole(n, low) return max(low or 100, min(B.PAY, floor(n / 100 + 0.5) * 100)) end
local function hint(t) if U.hint then U.hint(t) end end
local function open() return s and U.page.paper == "pin" and s:IsVisible() end      -- (a form that is just leaving can still be seen, but takes nothing more)

-- ---------------------------------------------------------------- what the form says so far, the way a note would have it
local function form(d)
	local v = { kind = d.kind, n = d.n, mine = true, pay = d.pay }
	if d.kind == "b" or d.kind == "m" then v.what = d.item and C.b36(d.item)
	elseif d.kind == "h" then v.what = d.what or "x"
	elseif d.kind == "k" and d.foe then v.what, v.foe = B.foeLine(d.foe), d.foe end
	return v.what and v or nil
end
local function price(d)              -- the fair price stands there until you touch it, then yours moves along in the same mood
	local v = form(d)
	if not v or U.people.selfFound() then
		d.f, d.key = nil, nil
		if U.people.selfFound() then d.pay = 0 elseif not d.touched then d.pay = 0 end
		return
	end
	local key = v.what .. "/" .. (favors(d) and 0 or d.n)
	if key ~= d.key then
		d.key, d.f = key, T.fair(v)
		if not d.touched then d.pay = d.f.pay elseif d.mood then d.pay = d.pay > 0 and whole(d.f.pay * d.mood) or 0 end
	end
	if d.touched and not d.mood then d.mood = d.pay / max(1, d.f.pay) end
	if not favors(d) then d.pay = whole(d.pay) end
end
local function purse() local ok, n = pcall(GetMoney or error) return ok and not U.dark(n) and type(n) == "number" and n or nil end
local function why(d)                -- how it stands with the price: a few words, then the reason
	if U.people.selfFound() then return "Just a favor.", "You are Self-Found, so no gold changes hands." end
	if d.pay == 0 and favors(d) then return "Just a favor.", "Nobody is paid for it." end
	local f = d.f
	if not f or d.kind == "h" and not d.what and blank(d.own) then return "", d.kind == "h" and "Say what it is first, then you see a fair price." or "Pick something first, then you see a fair price." end
	local about, a, b = S.money(f.pay), nil, nil
	if d.pay < f.low then a, b = "A bit low.", ("Around %s %s."):format(about, f.sure and "is fair" or "seems right")
	elseif d.pay > f.high then a, b = "Generous.", ("Around %s %s, but it is your gold."):format(about, f.sure and "is fair" or "seems right")
	elseif f.sure then a, b = S.money(d.pay) .. " is fair.", f.why
	else a, b = about .. " seems right.", f.why end
	if d.from == "g" then b = b:gsub(", but it is your gold", "") end
	local gold = purse()
	if d.from == "o" and gold and gold < d.pay then b = "That is more than you carry just now. You only pay once it is done." end
	return a, b
end
local function tells(d)              -- the stories that suit it, the one it has, and where that stands
	local v = form(d)
	local sort = v and T.kind(v)
	local suits = sort and W.suits(sort) or {}
	if sort ~= d.sort and not d.chose then d.story = nil end      -- (another thing, so a story of its own, unless they picked this one)
	d.sort = sort
	for i, n in ipairs(suits) do if n == d.story then return suits, v, i end end
	local up = {}
	for _, id in ipairs(B.list("board")) do local e = B.errand(id) if e then up[C.num(e.story, 9999) or 0] = true end end
	local at = 1
	for i, n in ipairs(suits) do if not up[n] then at = i break end end      -- (one that isn't on the wall already)
	d.story = suits[at]
	return suits, v, at
end
local function written(d)            -- are the words their own? A hand with no name needs saying what for
	if d.kind == "k" then return false end
	return d.words == "own" or d.kind == "o" or d.kind == "h" and not d.words and not d.what
end
local function missing(d)            -- why it can't go up yet, or nil
	local ok, no = B.mayPin()
	if not ok then return S.WHY[no] or S.WHY.refused, true end
	if d.kind == "b" or d.kind == "m" then
		if d.item then return nil end
		if d.cant then return "Nobody can make that. Ask for it under Bring me." end
		return blank(d.text) and "Say what you need first." or "There is nothing by that name. Pick something from the list, or shift-click it."
	elseif d.kind == "h" and not d.what then
		if not blank(d.text) then return "Pick one from the list, or empty the box and say it in your own words." end
		return written(d) and blank(d.own) and "Say what you need a hand with." or nil
	elseif d.kind == "k" and not d.foe then return #M.met() == 0 and S.WHY.nofoe or "Pick who it was."
	elseif d.kind == "k" and B.peace(d.foe) then return S.peace(d.foe.name, B.peace(d.foe)), true
	elseif d.kind == "o" and blank(d.own) and #T.skills(T.offer()) == 0 then return "Say what you can do." end
end

-- ---------------------------------------------------------------- putting something in
local paint
local function single(id) local n = select(8, NR.itemInfo(id)) return not U.dark(n) and type(n) == "number" and n < 2 end      -- (a sword: nobody wants twenty)
local function setItem(d, id, n)
	d.item, d.cant = id, false
	if n then d.n, d.counted = max(1, min(B.MOST, n)), true
	elseif not d.counted then
		d.n = d.kind == "b" and not single(id) and 20 or 1
	end
end
local function makes(d, id) return d.kind ~= "m" or T.makers(id)[1] ~= nil end
local function bare(t) return (t:gsub("^%s*%d+%s*[xX]?%s+", ""):gsub("%s+[xX]?%s*%d+%s*$", ""):gsub("^[Ss]tacks?%s+", ""):gsub("^of%s+", "")) end
local function counted(t)            -- the number beside the name, when they pick the name from the list
	local n = tonumber(t:match("^%s*(%d+)[%sxX]") or t:match("%s[xX]?%s*(%d+)%s*$"))
	return n and n >= 1 and n * (t:lower():find("%d%s+stack") and 20 or 1) or nil
end
local function choose(r)             -- a line of the list was pressed
	local d = cur()
	if d.kind == "h" then
		d.what = r.what ~= "x" and r.what or nil
		d.text = d.what and r.name or ""
		if not d.what and d.words == "story" then d.words = nil end
	elseif d.kind == "k" then d.foe = r.foe
	else
		setItem(d, r.id, r.n or d.text:lower() ~= (r.name or ""):lower() and counted(d.text) or nil)      -- ("Snowmaster 9000" is one Snowmaster)
		d.text = r.name
	end
	list:shut()
	s.what:letGo()
	P.sound("tap")
	paint()
end
local function finds(d, quick)
	local out, id, n = {}, d.item, nil
	if id then
		n = select(2, T.read(d.text))
		out[1] = { id = id, n = n, name = T.name(id) or "?", icon = T.icon(form(d)) }
	end
	for _, r in ipairs(T.find(bare(d.text), d.kind, quick)) do if r.id ~= id and #out < 8 then out[#out + 1] = r end end
	return out
end
local function surer(d)              -- the box says more than the name we took: is all of it the name of something else?
	if d.kind ~= "b" and d.kind ~= "m" or not d.item or T.link(d.text) or T.said(bare(d.text), d.item) then return end
	local id, n = T.read(d.text, true)
	if id and id ~= d.item and makes(d, id) then setItem(d, id, n) return true end
end
local pause = 0
local function typed(text)
	local d = cur()
	d.text, pause = text, pause + 1
	if d.kind == "h" then
		d.what = nil
		list:fill(s.what, T.help(text), not blank(text))
		return paint()
	end
	local id, n = T.read(text)
	d.item, d.cant = nil, false
	if id and makes(d, id) then setItem(d, id, n) else d.cant = id ~= nil end
	local rows = blank(text) and {} or finds(d, true)
	list:fill(s.what, rows, true)
	if (#rows == 0 or d.item and not T.said(bare(text), d.item)) and #text > 2 then      -- they stopped typing and nothing was found: now the long look
		local mine = pause
		C_Timer.After(0.5, NR.timed(function()
			if mine ~= pause or cur() ~= d or P.typing ~= s.what.e then return end
			if surer(d) then paint() end
			list:fill(s.what, finds(d), true)
		end, "GuildHall pin"))
	end
	paint()
end
local function left()                -- they are done with the box: make sense of what stands in it
	if list:IsShown() and list:IsMouseOver() then return end      -- (on their way to a line of the list)
	local d = cur()
	pause = pause + 1
	list:shut()
	if d.kind == "h" then
		if not d.what and not blank(d.text) then
			local r = T.help(d.text)
			if #r == 1 and r[1].what ~= "x" then d.what, d.text = r[1].what, r[1].name
			elseif #r == 1 and blank(d.own) then d.own, d.text, d.words = B.clean(d.text), "", "own" end      -- (nothing we know: then those are their words)
		end
	elseif d.item and open() then surer(d)
	elseif d.kind ~= "k" and d.kind ~= "o" and not d.item and not blank(d.text) and open() then
		local id, n = T.read(d.text, true)
		if id and makes(d, id) then setItem(d, id, n)
		else
			d.cant = id ~= nil
			local r = T.find(bare(d.text), d.kind)
			if #r == 1 then setItem(d, r[1].id, counted(d.text)) end
		end
	end
	paint()
end
-- "I can make runecloth bags" is what they have to give, not what they would like. (English only: for the rest the line says what it is, and has its cross.)
local GIVE, WISH = { "make", "craft", "sell", "trade you", "wts", "spare", "giv" }, { "need", "want", "like", "looking", "bring", " for %d" }
local function gives(text, id)       -- (the last of these words before the thing decides)
	local t, name, at = text:lower(), (T.name(id) or ""):lower(), nil
	while name ~= "" and t:find(name, (at or 0) + 1, true) do at = t:find(name, (at or 0) + 1, true) end
	t = t:sub(1, (at or #t + 1) - 1)
	local function last(words) local at = 0 for _, w in ipairs(words) do for p in t:gmatch("()" .. w) do at = math.max(at, p) end end return at end
	return last(GIVE) > last(WISH)
end
local function said(text, deep)      -- an offer: is there a thing in their words?
	local d = cur()
	d.own = text
	if not d.picked then
		local id, n = T.read(text, deep)
		if id and (d.nope and d.nope[id] or gives(text, id) and not T.link(text)) then id = nil end
		d.item, d.n = id, id and n or 0
	end
	paint()
end
function M.met()
	local ok, l = pcall(U.hunt and U.hunt.dead or error)
	return ok and type(l) == "table" and l or U.met or {}
end
local function enemies()
	local out = {}
	for _, m in ipairs(M.met()) do
		local v = { kind = "k", foe = m }
		local about = (T.where(v) or ""):gsub("^[^%.]+%. ", "")
		out[#out + 1] = { foe = m, name = m.name, icon = T.icon(v), sub = about }
	end
	return out
end
local function go(k)
	if k == kind then return end
	s.what:letGo() s.own:letGo() s.offer:letGo()
	list:shut()
	kind = k
	P.sound("tap")
	paint()
	if k == "k" and not cur().foe and #M.met() > 1 then list:fill(s.who, enemies()) end
end

-- ---------------------------------------------------------------- a thing handed over: shift-click in the bags or in chat, or dropped here
function M.take(link)
	if not open() or type(link) ~= "string" or U.dark(link) then return false end
	local d = cur()
	local q = d.kind == "h" and tonumber(link:match("|Hquest:(%d+)"))
	if q then
		d.what = "q" .. C.b36(q)
		d.text = T.helpName(d.what)
	else
		local id = T.link(link)
		if not id or favors(d) then return false end
		if T.bound(id) then hint("That one can't be handed to anybody else.") return true end
		if not makes(d, id) then hint("Nobody can make that. Ask for it under Bring me.") return true end
		if d.kind == "o" then d.item, d.picked, d.n = id, true, d.n > 0 and d.n or d.many or 0
		else setItem(d, id, blank(d.text) and nil or not d.item and counted(d.text) or nil) d.text = T.name(id) or "" end
	end
	list:shut()
	s.what:letGo()
	P.sound("tap")
	paint()
	return true
end
local let = -1                       -- when a box of ours last lost the keyboard: an open chat line takes it before we hear of the click
local function insert(link)
	if not open() then return end
	local CF = ChatFrameUtil or {}
	local get = CF.GetActiveWindow or ChatEdit_GetActiveWindow
	local ok, chat = pcall(get or error)
	if ok and chat and not P.typing and GetTime() - let > 0.1 then return end      -- (they are writing in chat, and it is meant for there)
	if M.take(link) then
		C_Timer.After(0, NR.timed(function() if StackSplitFrame and StackSplitFrame:IsShown() then StackSplitFrame:Hide() end end, "GuildHall pin"))
	end
end
local function drop()
	if not GetCursorInfo then return end
	local what, id, link = GetCursorInfo()
	if what ~= "item" or U.dark(id) then return end
	if M.take(type(link) == "string" and link or "|Hitem:" .. tostring(id) .. "|h") and ClearCursor then ClearCursor() end
end

-- ---------------------------------------------------------------- the button
local lock = 0
local function pin()
	local d = cur()
	if GetTime() < lock or missing(d) then return end
	lock = GetTime() + 0.5
	s.what:letGo() s.own:letGo() s.offer:letGo() s.num:typed() s.pay:typed()
	local v, own = form(d), written(d)
	local e = d.kind == "o" and { kind = "o", item = d.item, n = d.item and d.n or 0 }
		or { kind = d.kind, what = v.what, n = favors(d) and 0 or d.n, pay = d.pay, from = d.pay > 0 and d.from or "o", story = not own and d.story or nil }
	local heard = (U.mark() or {}).mate
	local id, no = B.pin(e, own and not blank(d.own) and d.own or nil)
	if not id then hint(S.WHY[no] or S.WHY.refused) return end
	draft[d.kind] = nil
	local still = not P.moving()
	if still then P.sound("pin") end
	U.page.show(nil, still)               -- (one press, one sound)
	P.landing = id                        -- (Notes.lua lets it flutter down onto the board, and its landing is what you hear)
	U.page.turn("board")
	hint(e.from ~= "g" and (heard and "Pinned. Guildmates with Embertrace see it once you are both on." or "Pinned. Open it to tell guild chat.") or U.people.mayPay() and "Pinned. It waits under Guild bank for your seal." or "Pinned. It waits for an officer to say yes.")
end

-- ---------------------------------------------------------------- building it
local function choice(label, fn, size)      -- words with the red line under the chosen one
	local b = CreateFrame("Button", nil, s)
	b.t = P.word(b, "paper", size, "ink2")
	b.t:SetText(label)
	b.line = K.flat(b, "ARTWORK")
	b.line:SetPoint("BOTTOMLEFT") b.line:SetPoint("BOTTOMRIGHT")
	K.thin(b.line, "h", 2) K.paint(b.line, P.C.rustb)
	b.on, b.hot = false, false
	function b:look()
		local c = self.on and "ink" or self.hot and "rustb" or "ink2"
		P.ink(self.t, c)
		if self.i then K.paint(self.i, P.C[c]) end
		self.line:SetShown(self.on)
	end
	function b:set(on) self.on = on and true or false self:look() end
	b:SetScript("OnClick", NR.timed(fn, "GuildHall pin"))
	b:SetScript("OnEnter", function(self) self.hot = true self:look() end)
	b:SetScript("OnLeave", function(self) self.hot = false self:look() end)
	return b
end
local function buildList()
	list = CreateFrame("Frame", nil, s)
	list:SetFrameLevel((s:GetFrameLevel() or 1) + 12)
	list:EnableMouse(true) list:Hide()
	P.plate(list, 6):set({ 0.89, 0.785, 0.59 }, 1, "edge", 0.9)
	list.rows, list.line, list.sel = {}, {}, 0
	for i = 1, 8 do
		local b = CreateFrame("Button", nil, list)
		b.back = K.flat(b, "BACKGROUND") b.back:SetAllPoints() K.paint(b.back, P.C.rustb, 0.16) b.back:Hide()
		b.pic = P.icon(b, 22) b.pic:SetPoint("LEFT", 2, 0)      -- (under the picture and the words of the box it hangs from)
		b.a, b.b = P.word(b, "paper", 16.5, "ink"), P.word(b, "paper-it", 14, "ink2")
		b.a:SetWordWrap(false) b.b:SetWordWrap(false)
		b:SetScript("OnClick", NR.timed(function() if list.rows[i] then choose(list.rows[i]) end end, "GuildHall pin"))
		b:SetScript("OnEnter", NR.timed(function() list:pick(i) end, "GuildHall pin"))
		list.line[i] = b
	end
	function list:pick(i) self.sel = i for n, b in ipairs(self.line) do b.back:SetShown(n == i) end end
	function list:shut() self:Hide() end
	function list:fill(under, rows, first)      -- first: Enter takes the first line
		self.rows = rows
		if #rows == 0 then return self:shut() end
		local two = under == s.who
		local w, h = under:GetWidth(), two and 40 or g.tight and 24 or 27
		for i, b in ipairs(self.line) do
			local r = rows[i]
			b:SetShown(r ~= nil)
			if r then
				b:SetPoint("TOPLEFT", 4, -4 - (i - 1) * h) b:SetSize(w - 8, h)
				b.pic:set(r.icon, r.quality)
				b.a:SetText(r.what == "x" and "Just a hand" or r.name or "?") b.b:SetText(r.sub or "")
				b.a:ClearAllPoints() b.b:ClearAllPoints()
				if two then b.a:SetPoint("TOPLEFT", 33, -2) b.b:SetPoint("BOTTOMLEFT", 33, 3) b.a:SetWidth(w - 47) b.b:SetWidth(w - 47) P.fit(b.b, w - 51, 11)
				else
					local side = r.sub and P.wide(b.b) + 14 or 0
					b.a:SetPoint("LEFT", 34, 0) b.a:SetWidth(max(60, w - 52 - side)) P.fit(b.a, w - 54 - side, 12)
					b.b:SetWidth(max(1, side)) b.b:SetPoint("RIGHT", -2, 0)
				end
			end
		end
		self:pick(first and 1 or 0)
		self:ClearAllPoints()
		self:SetPoint("TOPLEFT", under, "BOTTOMLEFT", 0, -2) self:SetSize(w, min(8, #rows) * h + 8)
		self:Show()
	end
	list:SetScript("OnShow", function(self) pcall(self.RegisterEvent, self, "GLOBAL_MOUSE_DOWN") end)
	list:SetScript("OnHide", function(self) pcall(self.UnregisterEvent, self, "GLOBAL_MOUSE_DOWN") end)
	list:SetScript("OnEvent", NR.timed(function(self) if not self:IsMouseOver() and not s.what:IsMouseOver() and not s.who:IsMouseOver() then self:shut() end end, "GuildHall pin"))
end
local function nextBox(from)         -- Enter and Tab: on to the next box, or out of the last
	local to = from == s.what and s.own:IsShown() and s.own
	if to then to:focus() else from:letGo() end
end
local function onKeys(f)
	local e = f.e
	e:SetScript("OnTabPressed", NR.timed(function() if f == s.own and s.what:IsShown() then s.what:focus() else nextBox(f) end end, "GuildHall pin"))
	e:SetScript("OnEnterPressed", NR.timed(function()
		if f == s.what then
			local d = cur()
			if not list:IsShown() and d.kind ~= "h" and not d.item and not blank(d.text) then
				local rows = finds(d)
				list:fill(f, rows, true)
				if #rows > 1 then return end
			end
			if list.sel == 1 and surer(d) then list:fill(f, finds(d), true) end
			local r = list:IsShown() and list.rows[list.sel]
			if r then choose(r) end
		end
		nextBox(f)
	end, "GuildHall pin"))
	e:HookScript("OnEditFocusLost", NR.timed(function() let = GetTime() end, "GuildHall pin"))
end
local function build(frame)
	s = frame
	s.head = P.word(s, "paper", 30, "ink")
	s.head:SetPoint("TOPLEFT") s.head:SetText("Pin an errand")
	s.kinds = {}
	for i, k in ipairs(KINDS) do
		local b = choice(k[2], function() go(k[1]) end, 17)
		b.i = K.glyph(b, k[3], 17) b.i:SetPoint("LEFT", 0, 0)
		b.t:SetPoint("LEFT", 23, 0)
		b.which = k[1]
		b:SetSize(P.wide(b.t) + 24, 31)
		s.kinds[i] = b
	end
	local function label() return P.word(s, "paper", 18, "ink") end
	s.l1, s.l2, s.l3, s.l4, s.l5 = label(), label(), label(), label(), label()
	s.l5:SetText("I'd like")
	s.l2:SetText("I'll pay") s.l3:SetText("From")
	s.num = P.stepper(s, { lo = 1, hi = B.MOST, w = 92 }, function(v, typed)
		local d = cur()
		if not typed and d.n == 1 and v % 5 == 1 and s.num.step == 5 then v = v - 1 end      -- (1, 5, 10: not 1, 6, 11)
		d.n, d.counted = v, true
		paint()
	end)
	s.what = P.box(s, { most = 100, size = 17, warn = 0, typed = typed })
	local e = s.what.e
	if e.SetAltArrowKeyMode then e:SetAltArrowKeyMode(false) end
	e:SetScript("OnArrowPressed", NR.timed(function(_, key)
		if list:IsShown() and (key == "UP" or key == "DOWN") then list:pick((list.sel - 1 + (key == "UP" and -1 or 1)) % min(8, #list.rows) + 1) end
	end, "GuildHall pin"))
	onKeys(s.what)
	e:HookScript("OnEditFocusLost", NR.timed(left, "GuildHall pin"))
	e:HookScript("OnEditFocusGained", NR.timed(function(self)
		if P.typing ~= self then return end
		if self.HighlightText then self:HighlightText() end      -- (typing over it starts anew)
		if kind == "h" and not cur().what then list:fill(s.what, T.help(cur().text), not blank(cur().text)) end
		paint()
	end, "GuildHall pin"))
	s.pic = P.icon(s.what, 24) s.pic:SetPoint("LEFT", 6, 0)
	s.gh = P.word(s.what, "paper-it", 14.5, "ink2", "RIGHT") s.gh:SetPoint("RIGHT", -10, 0) P.ink(s.gh, "ink2", 0.85)
	-- a hunt: nothing to type, only somebody to point at
	local who = CreateFrame("Button", nil, s)
	P.plate(who, 6):set("field", 0.42, "edge", 0.65)
	who.pic = P.icon(who, 24) who.pic:SetPoint("LEFT", 6, 0)
	who.a, who.b = P.word(who, "paper", 17, "ink"), P.word(who, "paper-it", 14.5, "ink2", "RIGHT")
	who.a:SetPoint("LEFT", 37, 0)
	who.i = K.glyph(who, "unfold", 13) who.i:SetPoint("RIGHT", -10, 0) K.paint(who.i, P.C.rustb)
	who.b:SetPoint("RIGHT", who.i, "LEFT", -8, 0)
	who:SetScript("OnClick", NR.timed(function(self) if list:IsShown() then list:shut() else P.sound("tap") list:fill(self, enemies()) end end, "GuildHall pin"))
	s.who = who
	s.pay = P.stepper(s, { coins = true, lo = 100, hi = B.PAY, step = 100, w = 118, look = function() paint() end }, function(v)
		local d = cur()
		d.pay, d.touched, d.mood = v, true, nil
		paint()
	end)
	s.free = P.word(s.pay, "paper", 17, "ink") s.free:SetPoint("LEFT", 10, 0) s.free:SetText("nothing")
	s.tip, s.when, s.note = P.word(s, "paper-it", 15.5, "ink2"), P.word(s, "paper-it", 15.5, "ink2"), P.word(s, "paper-it", 15.5, "ink2")
	s.purse = choice("my own purse", function() cur().from = "o" P.sound("tap") paint() end, 17.5)
	s.bank = choice("the guild bank", function() cur().from = "g" P.sound("tap") paint() end, 17.5)
	for _, b in ipairs({ s.purse, s.bank }) do b.t:SetPoint("LEFT", 0, 0) b:SetSize(P.wide(b.t) + 1, 28) end
	s.gift = P.link(s, function()
		local d = cur()
		if d.pay > 0 then d.pay, d.touched, d.mood = 0, true, 0 else d.touched, d.mood, d.key = false, nil, nil end
		paint()
	end)
	-- the words
	s.tale = CreateFrame("Frame", nil, s)
	P.plate(s.tale, 6):set("field", 0.42, "edge", 0.65)
	s.tale.a, s.tale.b = P.word(s.tale, "paper", 18, "ink"), P.word(s.tale, "paper", 16.5, "ink")
	s.own = P.area(s, { most = B.WORDS, typed = function(t) cur().own = t paint() end })
	s.offer = P.area(s, { most = B.SAY, hint = "Say what you can make, or what you need for it.", typed = said })
	onKeys(s.own) onKeys(s.offer)
	s.offer.e:HookScript("OnEditFocusLost", NR.timed(function() if kind == "o" and open() then said(s.offer:get(), true) end end, "GuildHall pin"))
	s.other = P.link(s, function()
		local d = cur()
		if written(d) then d.words = "story" else local suits, _, at = tells(d) if #suits > 0 then d.story, d.chose = suits[at % #suits + 1], true end end
		s.own:letGo()
		paint()
	end)
	s.mine = P.link(s, function() cur().words = "own" paint() s.own:focus() end)
	-- an offer: what they are good at, and the thing in their words
	s.can = {}
	for i = 1, 2 do
		local c = CreateFrame("Frame", nil, s)
		c.pic = P.icon(c, 28) c.pic:SetPoint("LEFT")
		c.a, c.b, c.c = P.word(c, "paper", 18, "ink"), P.word(c, "paper", 18, "rust"), P.word(c, "paper-it", 14.5, "ink2")
		c.a:SetPoint("LEFT", 39, 0) c.b:SetPoint("LEFT", c.a, "RIGHT", 9, 0) c.c:SetPoint("LEFT", c.b, "RIGHT", 6, 0)
		s.can[i] = c
	end
	local got = CreateFrame("Frame", nil, s)
	got.pic = P.icon(got, 28) got.pic:SetPoint("LEFT")
	got.a = P.word(got, "paper", 18, "ink") got.a:SetPoint("LEFT", 39, 0) got.a:SetWordWrap(false)
	got.x = CreateFrame("Button", nil, got)
	got.x:SetSize(24, 24) got.x:SetPoint("LEFT", got.a, "RIGHT", 4, 0)
	got.x.i = K.glyph(got.x, "close", 11) got.x.i:SetPoint("CENTER") K.paint(got.x.i, P.C.ink2)
	got.x:SetScript("OnEnter", NR.timed(function(self) K.paint(self.i, P.C.hot) K.tip(self, "No, that's not it.") end, "GuildHall pin"))
	got.x:SetScript("OnLeave", NR.timed(function(self) K.paint(self.i, P.C.ink2) NR.tips.leave() end, "GuildHall pin"))
	got.x:SetScript("OnClick", NR.timed(function()
		local d = cur()
		if d.item then d.nope = d.nope or {} d.nope[d.item] = true end
		d.many, d.item, d.picked, d.n = d.n, nil, false, 0
		NR.tips.leave()
		P.sound("tap")
		paint()
	end, "GuildHall pin"))
	s.got = got
	s.up = P.button(s, pin, { big = true, sound = false })
	s.no = P.ghost(s, function() U.page.show(nil) end, { sound = false })
	s.no:SetPoint("LEFT", s.up, "RIGHT", 12, 0)
	s.foot = P.word(s, "paper-it", 14.5, "ink2", "RIGHT") s.foot:SetPoint("RIGHT", s, "BOTTOMRIGHT", 0, 22)
	buildList()
	for _, f in ipairs({ s.what, s.what.e, s.offer, s.offer.e }) do
		f:SetScript("OnReceiveDrag", NR.timed(drop, "GuildHall pin"))
		f:HookScript("OnMouseUp", NR.timed(drop, "GuildHall pin"))
	end
	if hooksecurefunc and ChatFrameUtil and ChatFrameUtil.InsertLink then hooksecurefunc(ChatFrameUtil, "InsertLink", NR.timed(insert, "GuildHall pin")) end
end

-- ---------------------------------------------------------------- drawing it, from the top down: every line stands under the one before
local function at(f, x, y) f:ClearAllPoints() f:SetPoint("TOPLEFT", s, "TOPLEFT", P.snap(x, s), -P.snap(y, s)) end
local function put(box, text) if P.typing ~= box.e and box:get() ~= text then box:put(text) end end
local function lay(box, w, h, size) local k = w .. "/" .. h .. "/" .. size if box.laid ~= k then box.laid = k box:lay(w, h, size) return true end end      -- (not under somebody's fingers)
local function tall(fs) return fs:GetStringHeight() or 18 end
local function show(on, ...) for i = 1, select("#", ...) do (select(i, ...)):SetShown(on) end end
local function name(fs, y, h) at(fs, 0, y + (h - tall(fs)) / 2) fs:SetShown(true) end
local function rust(a, b) return a == "" and b or "|cff4e1404" .. a .. "|r " .. b end      -- (the few words in front in the paper's red)

local function drawWhat(d, y, h, w)
	local item = d.kind == "b" or d.kind == "m"
	show(item, s.num) show(d.kind ~= "k", s.what) show(d.kind == "k", s.who)
	s.l1:SetText(LABEL[d.kind]) name(s.l1, y, h)
	if d.kind == "k" then
		at(s.who, LEFT, y) s.who:SetSize(w, h)
		local f = d.foe
		s.who.pic:SetShown(f ~= nil)
		s.who.a:SetText(f and f.name or "Who was it?") s.who.a:SetPoint("LEFT", f and 37 or 10, 0)
		local v = f and { kind = "k", foe = f }
		if v then s.who.pic:set(T.icon(v)) end
		s.who.b:SetText(v and ((T.where(v) or ""):match("^[^%.]+%. ([^%.]+)%.") or "") or "")
		P.fit(s.who.a, w - 75 - P.wide(s.who.b), 12)
		return y + h
	end
	local x = LEFT
	if item then
		s.num:limits(1, B.MOST, d.kind == "b" and not (d.item and single(d.item)) and 5 or 1) s.num:set(d.n, true)
		at(s.num, x, y) s.num:SetHeight(h)
		x = x + 102
	end
	local v, wide = form(d), w - (x - LEFT)
	local known = item and d.item or d.kind == "h" and d.what
	local typing = P.typing == s.what.e
	at(s.what, x, y) 
	local in_ = known and 38 or 9
	s.pic:SetShown(known and true or false)
	if known then s.pic:set(T.icon(v)) s.pic:about(d.item or nil) end
	s.what:say(item and "Type a name, or shift-click it" or "A dungeon, a quest or a place")
	s.gh:SetText(known and not typing and (item and "type, or shift-click" or "") or not known and d.kind == "h" and not typing and "or something else" or "")
	if known and not typing then d.text = T.need(v) or d.text end      -- (names come late, and "Linen Bag" turns into "Linen Bags")
	put(s.what, d.text)
	local e, side = s.what.e, s.gh:GetText() ~= "" and P.wide(s.gh) + 16 or 9
	s.gh:SetShown(side > 9 and P.wide(s.what.hint) * (known and 0 or 1) + side < wide - in_ and (not known or #d.text * 7.6 + side < wide - in_))
	if not s.gh:IsShown() then side = 9 end
	if lay(s.what, wide, h, 17) or s.what.room ~= in_ + side then
		s.what.room = in_ + side
		e:ClearAllPoints() e:SetPoint("LEFT", in_, 0) e:SetSize(max(40, wide - in_ - side), h)
	end
	P.fit(s.what.hint, wide - 18, 12)
	return y + h
end
local function drawPay(d, y, h, w)
	local none = U.people.selfFound()
	name(s.l2, y, h)
	show(true, s.pay, s.tip)
	s.pay:limits(favors(d) and 0 or 100, B.PAY, d.pay >= 100000 and 5000 or d.pay >= 10000 and 500 or 100) s.pay:set(d.pay, true)
	s.pay:SetAlpha((d.f or d.touched or s.pay.typing) and not none and 1 or 0.45)
	s.pay:use(not none)
	s.free:SetShown(d.pay == 0 and not s.pay.typing and favors(d) and (none or d.f ~= nil))
	s.pay.n:SetShown(d.pay > 0)
	at(s.pay, LEFT, y) s.pay:SetHeight(h)
	s.tip:SetWidth(w - 130)
	s.tip:SetText(rust(why(d)))
	local size = 15.5
	repeat P.size(s.tip, size) size = size - 0.5 until tall(s.tip) <= h + (g.tight and 8 or 14) or size < 12.5
	at(s.tip, LEFT + 130, y + (h - tall(s.tip)) / 2)      -- (two lines stand out a little over and under the box: what is below never moves for them)
	y = y + max(h, tall(s.tip) - (g.tight and 8 or 14)) + (g.tight and 5 or 11)
	-- whose gold it is
	local gift = favors(d) and not none
	local free = favors(d) and d.pay == 0 and d.f ~= nil
	show(not none and not free, s.purse, s.bank, s.when, s.l3)
	s.gift:SetShown(gift and d.f ~= nil)
	if none then return y - (g.tight and 5 or 11) end
	if gift then
		s.gift:set(not free and "Ask it as a favor" or "I'd rather pay for it")
		if not free then s.gift:ClearAllPoints() s.gift:SetPoint("RIGHT", s, "TOPRIGHT", 0, -y - 14) else at(s.gift, LEFT, y + 2) end
	end
	if free then return y + 22 end
	name(s.l3, y, 28)
	at(s.purse, LEFT, y) at(s.bank, LEFT + s.purse:GetWidth() + 20, y)
	s.purse:set(d.from == "o") s.bank:set(d.from == "g")
	s.when:SetText(d.from == "o" and WHEN[d.kind] or U.people.mayPay() and "You may say yes to it yourself." or "An officer has to say yes first.")
	local x = LEFT + s.purse:GetWidth() + s.bank:GetWidth() + 34
	s.when:SetWidth(0)
	if g.tight and not gift and P.wide(s.when) <= g.sw - x then at(s.when, x, y + (28 - tall(s.when)) / 2) return y + 28 end
	at(s.when, LEFT, y + (g.tight and 29 or 32))
	return y + (g.tight and 29 or 32) + tall(s.when)
end
local function drawStory(d, y, bottom, w)
	local own = written(d)
	s.l4:SetText(own and "My words" or "Story") name(s.l4, y, g.tight and 28 or 34)
	show(own, s.own) show(not own, s.tale)
	local suits, v = tells(d)
	local under, room = g.tight and 18 or 20, bottom - y
	local high
	if own then
		high = min(room - under - 4, g.tight and 44 or 58)
		at(s.own, LEFT, y) lay(s.own, w, high, g.tight and 15.5 or 16.5)
		s.own:say(d.kind == "h" and not d.what and "Say what you need a hand with." or "Say why, or leave it blank.")
		put(s.own, d.own)
	else
		local t = s.tale
		local name_, say
		if v and d.story then name_, say = W.story(d.story, T.title(v), T.need(v), v) end
		t.a:SetText(name_ or "") t.b:SetText(say or d.kind == "k" and "A story comes with it." or "A story comes with it. Or you write your own.")
		P.ink(t.b, say and "ink" or "ink2")
		t.a:SetWidth(w - 24) t.b:SetWidth(w - 24)
		at(t, LEFT, y)
		local top, size, most = g.tight and 3 or 7, g.tight and 15.5 or 16.5, room - under - 4
		P.size(t.a, g.tight and 17 or 18)
		repeat P.size(t.b, size) high = 2 * top + (name_ and tall(t.a) + 1 or 0) + tall(t.b) size = size - 0.5 until high <= most or size < 12
		high = max(g.tight and 44 or 58, high)
		t:SetSize(w, high)
		t.a:SetPoint("TOPLEFT", 12, -top) t.b:SetPoint("TOPLEFT", 12, -top - (name_ and tall(t.a) + 1 or 0))
	end
	y = y + high + 4
	show(v ~= nil and #suits > 0, s.other) show(v ~= nil and not own and d.kind ~= "k", s.mine)
	s.other:set(own and "Pick a story for me" or "Another story") at(s.other, LEFT, y)
	s.mine:set("Write my own") at(s.mine, LEFT + s.other:GetWidth() + 20, y)
	s.own.left:ClearAllPoints() s.own.left:SetPoint("TOPRIGHT", s, "TOPRIGHT", 0, -y)
	s.note:SetShown(d.kind == "k")
	if d.kind == "k" then
		P.size(s.note, 15.5) s.note:SetWidth(0) s.note:SetText("Hunts only have ready-made stories, so nobody gets insulted.")
		P.fit(s.note, w - s.other:GetWidth() - 14, 12)
		s.note:ClearAllPoints() s.note:SetPoint("TOPRIGHT", s, "TOPRIGHT", 0, -y - 1)
	end
end
local function drawOffer(d, y, w)
	local can = T.skills(T.offer())
	local h, gap = g.tight and 30 or 34, g.tight and 6 or 13
	s.l1:SetText(LABEL.o) name(s.l1, y, h)
	for i, c in ipairs(s.can) do
		local k = can[i]
		c:SetShown(k ~= nil)
		if k then
			at(c, LEFT, y) c:SetSize(w, h)
			c.pic:set(k.icon) c.a:SetText(k.name) c.b:SetText(k.rank) c.c:SetText("of " .. k.max)
			y = y + h
		end
	end
	P.size(s.note, 15.5) P.fit(s.note, 999) s.note:Show() s.note:SetWidth(w)
	s.note:SetText(#can > 0 and "Your points here stay up to date." or "You have no profession yet. Your own words are all it takes.")
	at(s.note, LEFT, #can > 0 and y + 2 or y + 8)
	y = y + (#can > 0 and 2 or 8) + tall(s.note) + gap
	s.l4:SetText("My words") name(s.l4, y, 34)
	local high = g.tight and 46 or 58
	at(s.offer, LEFT, y) lay(s.offer, w, high, g.tight and 15.5 or 16.5) s.offer:Show()
	put(s.offer, d.own)
	y = y + high + 4
	s.offer.left:ClearAllPoints() s.offer.left:SetPoint("TOPRIGHT", s, "TOPRIGHT", 0, -y)
	s.got:SetShown(d.item ~= nil)
	if d.item then name(s.l5, y + (g.tight and 4 or 8), 30) end
	s.when:SetShown(d.item == nil)
	if d.item then
		local v = { kind = "o", what = "-" .. C.b36(d.item), n = d.n, skills = {} }
		at(s.got, LEFT, y + (g.tight and 4 or 8)) s.got:SetSize(w, 30)
		s.got.pic:set(T.icon(v)) s.got.pic:about(d.item)
		s.got.a:SetText(T.need(v) or "") P.fit(s.got.a, w - 39 - 130, 12)
	else
		s.when:SetWidth(w - 110)
		s.when:SetText(d.nope and "Shift-click the right one, or leave it at your words." or "You can also name what you'd like for it.")
		at(s.when, LEFT, y)
	end
end
function paint()
	if not s or not g then return end
	if not may(kind) then for _, k in ipairs(KINDS) do if may(k[1]) then kind = k[1] break end end end
	local d = cur()
	local tight, w, foot = g.tight, g.sw - LEFT, g.tight and 40 or 44
	P.size(s.head, tight and 24 or 30)
	local sum, n = 0, 0
	for _, b in ipairs(s.kinds) do b:SetShown(may(b.which)) if may(b.which) then sum, n = sum + b:GetWidth(), n + 1 end end
	local x, y, gap = 0, tight and 29 or 42, min(24, (g.sw - sum) / max(1, n - 1))
	for _, b in ipairs(s.kinds) do if may(b.which) then at(b, x, y) b:set(b.which == kind) x = x + b:GetWidth() + gap end end
	y = y + 31 + (tight and 5 or 13)
	local paid = d.kind ~= "o" and (d.kind ~= "k" or #M.met() > 0)
	show(s.num.typing and (d.kind == "b" or d.kind == "m"), s.num) show(s.pay.typing and paid, s.pay)      -- (somebody is typing in it: it stays)
	show(false, s.l1, s.l2, s.l3, s.l4, s.l5, s.who, s.tip, s.purse, s.bank, s.when, s.gift, s.tale, s.other, s.mine, s.note, s.got, s.can[1], s.can[2])
	show(d.kind == "o", s.offer)          -- (a box that is hidden, even for a moment, loses the keyboard)
	if d.kind == "o" or d.kind == "k" then show(false, s.what, s.own) end
	local bottom = g.sh - foot - (tight and 6 or 10)
	if d.kind == "k" then                -- somebody met: which of them? One alone needs no asking
		local met, still = M.met(), false
		for _, m in ipairs(met) do if d.foe and m.guid == d.foe.guid then still, d.foe = true, m end end
		if not still then d.foe = #met == 1 and met[1] or nil end
	end
	if d.kind == "o" then drawOffer(d, y, w)
	elseif d.kind == "k" and #M.met() == 0 then
		P.size(s.note, 18) P.fit(s.note, 999) s.note:Show() s.note:SetWidth(g.sw - 40)
		s.note:SetText("Click an enemy player when you see one. Only somebody you really met can be hunted.")
		at(s.note, 0, y + 8)
	else
		local h, skip = tight and 30 or 34, tight and 5 or 12
		price(d)
		y = drawWhat(d, y, h, w) + skip
		y = drawPay(d, y, h, w) + skip
		drawStory(d, y, bottom, w)
	end
	local no, shut = missing(d)
	s.up:ClearAllPoints() s.up:SetPoint("LEFT", s, "BOTTOMLEFT", 0, foot / 2)
	s.up:set("Pin it up", no ~= nil, no) s.no:set("Not now")
	s.foot:SetWidth(g.sw - s.up:GetWidth() - s.no:GetWidth() - 26)
	s.foot:SetText(shut and (no:gsub("%. ", ".\n", 1)) or "Only guildmates with Embertrace see it.\nIt comes down after 7 days, or when you say.")
end

P.sheets.pin = { build = build, layout = function(_, now) g = now if list then list:shut() end end,
	draw = function(f)
		if not f:IsVisible() then T.warm() for _, d in pairs(draft) do d.key = nil end end      -- (freshly opened: prices may have changed)
		paint()
	end,
	closed = function() s.what:letGo() s.own:letGo() s.offer:letGo() list:shut() end }
function M.open(k, item, n)
	if k and may(k) then kind = k end
	if item and (kind == "b" or kind == "m") and makes(cur(), item) then setItem(cur(), item, n) end
	return U.page.show("pin")
end
