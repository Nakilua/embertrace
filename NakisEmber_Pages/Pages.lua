-- Embertrace Pages (loaded on demand): two more pages of the road book (Splits is in SplitsBook.lua).
--   Looks     every look as a swatch you can click
--   Settings  every setting, as switches, grouped by what it touches
-- Loaded and built the first time one is opened (NakisEmber/Polish.lua puts them on the rail; here
-- each takes its own place); laid out again when the book changes size; redrawn only while you
-- look at it. Also /ember shot, which turns every page.

local NR = _G.EmbertracePagesHost
if not NR or not NR.book then return end
local G = NR.guide
local K = NR.kit
local Book = NR.book
local TOP = Book.TOP

-- ---------------------------------------------------------------- settings
do
	-- The groups are words down the left; the open one's switches stand in one column, a breath between the
	-- families; beside them the card as your switches leave it, with what the row under the mouse does in
	-- words below it. On a book too small for the card those words are tooltips.
	local D = NR.dusk
	local LINE, GAP = 32, 13
	local groups, open, query, view = {}, 3, "", {}        -- the groups; the open one (The card); what is typed in the find field; the rows shown
	local focus                                           -- the row the light is on
	local beside = true                                   -- the card and the words have their room
	local lay, say

	-- ---------------------------------------------------------------- the rows
	-- one row: { kind, label, tip, key, frame ... , h = how tall }. Every row belongs to a group.
	local into, host, under           -- (under: the small heading a row stands beneath, for Find a setting)
	local function row(r)
		into[#into + 1] = r
		r.group, r.under = into, under
		return r
	end
	local function group(name, desc)
		into, under = { name = name, desc = desc }, nil
		groups[#groups + 1] = into
	end
	local function gap() row({ kind = "gap", h = GAP }) end
	local function small(text)
		local fs = K.onPage(K.text(host, "small"))
		fs:SetWordWrap(false)
		if text then fs:SetText(text) end
		return fs
	end
	-- a control under the mouse: its row takes the light, and what it does is said
	local function hover(b, r, tip, before)
		b:SetScript("OnEnter", function(self)
			self.hot = true
			if before then before(self) end
			say(r, tip)
			if self.style then self:style() end
			if not beside and (tip or r.tip) then K.tip(self, r.label or r.group.name, tip or r.tip, "ANCHOR_RIGHT") end
		end)
		b:SetScript("OnLeave", function(self) self.hot = false if self.style then self:style() end K.hideTip() end)
	end
	-- after a setting changed: the rows that rest while Calm is on, the card beside
	local function changed(page) if page.repaint then page.repaint() end end

	local function switch(page, label, key, tip)
		local s = K.switch(host, label, key, tip)
		rawset(s, "onPage", true)
		K.onPage(s.t)
		local r = row({ kind = "switch", label = label, tip = tip, key = key, frame = s, h = LINE })
		local ink = s.style
		s.style = function(self, skin)
			ink(self, skin)
			if focus == r then K.ink(self.t, (skin or NR.skin()).head) end
		end
		hover(s, r, tip)
		s:SetScript("OnClick", NR.timed(function(self)
			NR.setOpt(key, not NR.opt(key))
			self:style()
			changed(page)
		end))
		return s
	end
	-- a small label with a row of words, or of colours, to pick from under it
	local function pick(label, c, tips, tip)
		local r = row({ kind = "pick", label = label, tip = tip, frame = c, cap = small(label), h = 60 })
		K.onPage(c)
		for i, b in ipairs(c.cells) do hover(b, r, tips and tips[i] or b.tipText) end
		return r
	end
	local function swatch(label, c, tips)
		local r = row({ kind = "pick", label = label, frame = c, cap = small(label), val = small(), h = 20 + c.rowsHigh + 12 })
		r.val:SetJustifyH("RIGHT")
		for i, b in ipairs(c.cells) do
			hover(b, r, tips(b.key), function(self) r.val:SetText(self.name) end)
			b.style = function() c:refresh() end
			b:SetScript("OnLeave", function(self) self.hot = false r.name() c:refresh() K.hideTip() end)
		end
		-- the picked one's name at the end of its label's line
		function r.name()
			for _, b in ipairs(c.cells) do if b.key == c.now() then r.val:SetText(b.name) r.tip = tips(b.key) end end
		end
		r.name()
		return r
	end
	-- A size: its name, a bar you slide with the usual size in the middle, and the figure. Steps of five in
	-- a hundred. `late`: only taken when you let go (it would move the bar from under your hand).
	local function sizer(page, label, key, lo, hi, tip, after, late, get, set)
		local s = CreateFrame("Slider", nil, host)
		s:SetOrientation("HORIZONTAL")
		s:SetSize(96, 18)
		s:SetHitRectInsets(-6, -6, -4, -4)
		s:SetMinMaxValues(0, 1)
		s:SetThumbTexture(K.WHITE)
		local grab = s:GetThumbTexture()
		if grab then grab:SetSize(12, 18) grab:SetAlpha(0) end
		s.track, s.fill = K.flat(s, "BACKGROUND"), K.flat(s, "BORDER")
		s.track:SetPoint("LEFT") s.track:SetPoint("RIGHT")
		s.track:SetHeight(3) s.fill:SetHeight(3)
		s.fill:SetPoint("LEFT", s.track, "LEFT")
		s.knob = D.mark(s, "gem", 15, "ARTWORK", 2)
		s.knob:SetPoint("CENTER", s.fill, "RIGHT", 0, 0)
		s.thumb = s.knob
		local cap, fig = K.onPage(K.text(s, "body")), K.onPage(K.text(s, "num", "OVERLAY", "RIGHT"))
		cap:SetWordWrap(false)
		cap:SetText(label)
		local r = row({ kind = "size", label = label, tip = tip, key = key, frame = s, cap = cap, fig = fig, h = LINE })
		get = get or function() return NR.opt(key) end
		local function at(v) return v <= 1 and (lo < 1 and (v - lo) / (1 - lo) / 2 or 0.5) or 0.5 + (v - 1) / (hi - 1) / 2 end
		local function show(v)
			fig:SetText(("%d%%"):format(math.floor(v * 100 + 0.5)))
			s.fill:SetWidth(math.max(0.1, (s:GetWidth() or 96) * at(v)))
		end
		local function take(v)
			if math.abs(v - get()) < 0.001 then return end
			if set then set(v) else NR.setOpt(key, v) end
			if after then after() end
			changed(page)
		end
		function s:style(skin)
			skin = skin or NR.skin()
			K.slideLook(self, skin)
			K.ink(cap, focus == r and skin.head or self.hot and skin.text or skin.soft)
			K.ink(fig, skin.sub)
			local v = get()
			rawset(self, "quiet", true)
			self:SetValue(at(v))
			rawset(self, "quiet", nil)
			show(v)
		end
		s:SetScript("OnValueChanged", NR.timed(function(self, p)
			if rawget(self, "quiet") or type(p) ~= "number" then return end
			local v = p <= 0.5 and lo + (1 - lo) * p * 2 or 1 + (hi - 1) * (p - 0.5) * 2
			v = math.max(lo, math.min(hi, math.floor(v * 20 + 0.5) / 20))
			show(v)
			if late then rawset(self, "want", v) else take(v) end
		end))
		s:SetScript("OnMouseUp", NR.timed(function(self)
			local v = rawget(self, "want")
			rawset(self, "want", nil)
			if v then take(v) end
			self:style()
		end))
		-- its name is part of it: the mouse on the words finds the row too
		local hit = CreateFrame("Frame", nil, host)
		hit:EnableMouse(true)
		hover(hit, r) hover(s, r)
		r.hit = hit
		return fig
	end
	local function head(text) row({ kind = "head", cap = small(text), h = 36 }) under = text end
	local function button(page, label, tip, fn)
		local b = K.pill(host, label, 90, tip, fn)
		K.fit(b, 90)
		hover(b, row({ kind = "act", label = label, tip = tip, frame = b, h = 34 }))
		return b
	end

	-- ---------------------------------------------------------------- the light, and what is said
	function say(r, tip)
		local page = Book.pages.settings.frame
		local was = focus
		focus = r
		if was and was ~= r and was.frame and was.frame.style then was.frame:style() end
		local skin = NR.skin()
		page.light:SetShown(r ~= nil and r.y ~= nil)
		if not r then return end
		if r.y then
			page.light:ClearAllPoints()
			page.light:SetPoint("TOPLEFT", host, "TOPLEFT", 2, -r.y)
			page.light:SetSize(page.midW + 12, r.kind == "pick" and r.h - 6 or r.line or r.h)
		end
		page.sayName:SetText(r.label or "")
		page.sayText:SetText(tip or r.said or r.tip or "")
		page.sayText:SetShown(beside) page.sayName:SetShown(beside)
		K.ink(page.sayName, skin.head) K.ink(page.sayText, skin.sub)
		page.still:SetAlpha(r.key == "fadeCombat" and NR.opt("fadeCombat") and skin.fight or 1)      -- as it goes in a fight
	end

	-- ---------------------------------------------------------------- laying it out
	local function shown(r, on)
		for _, k in ipairs({ "frame", "cap", "val", "fig", "hit" }) do if r[k] then r[k]:SetShown(on) end end
	end
	local function hits(r, g, words)
		if r.kind == "gap" or r.kind == "head" then return false end
		local all = ((r.under or "") .. " " .. (r.label or "") .. " " .. (r.tip or "") .. " " .. (r.find or "") .. " " .. g.name):lower()
		return all:find(words, 1, true) ~= nil
	end
	-- the rows on show: the open group's, or every group's that answer what is typed, under their groups' names
	local function gather()
		for i = #view, 1, -1 do view[i] = nil end
		if query == "" then
			for _, r in ipairs(groups[open]) do view[#view + 1] = r end
			return
		end
		local n = 0
		for _, g in ipairs(groups) do
			local first = true
			for _, r in ipairs(g) do
				if hits(r, g, query) then
					if first then view[#view + 1], first = g.over, false end
					view[#view + 1] = r
					n = n + 1
				end
			end
		end
		return n
	end

	function lay(page)
		local w, h = page.lastW, page.lastH
		local skin = NR.skin()
		local found = gather()
		for _, g in ipairs(groups) do
			g.over.cap:Hide()
			for _, r in ipairs(g) do shown(r, false) r.y = nil end
		end
		local g = groups[open]
		page.head:SetText(found and (found > 0 and found .. " found" or "Nothing found") or g.name)
		local rests = false
		if not found and NR.opt("quiet") then for _, r in ipairs(g) do if NR.QUIET[r.key or ""] ~= nil then rests = true end end end
		page.desc:SetText(found and (found > 0 and "In every group." or "Try a shorter word.") or rests and "Calm is on, so some of these are off for now." or g.desc)
		-- a row's height: roomy, and closer when that is what keeps the whole group in view
		local room = page.roomH
		local few, tall = 0, 0
		for _, r in ipairs(view) do
			if r.h == LINE then few = few + 1 else tall = tall + r.h end
		end
		local line = tall + few * LINE <= room and LINE or tall + few * 28 <= room and 28 or 26
		local off, y, stops = rawget(page, "scroll") or 0, 0, page.stops
		for i = #stops, 1, -1 do stops[i] = nil end
		for _, r in ipairs(view) do
			local rh = r.h == LINE and line or r.h
			r.line = rh
			if r.kind ~= "gap" then
				stops[#stops + 1] = y
				local top = y - off
				-- whole, or not at all: no row is cut at the fold
				if top >= -0.5 and top + (r.kind == "head" and rh + line or rh) - 2 <= room + 0.5 then
					shown(r, true)
					r.y = r.kind ~= "head" and top or nil
					local f, x = r.frame, 14
					if r.kind == "switch" then
						f:SetSize(page.midW, rh)
						f:ClearAllPoints() f:SetPoint("TOPLEFT", host, "TOPLEFT", x, -top)
						-- dim while something else keeps it off: Calm, or the switch above it
						f:SetAlpha((NR.opt("quiet") and NR.QUIET[r.key] ~= nil or (r.key == "announceSteps" or r.key == "announceItems") and not NR.opt("announceParty")) and 0.45 or 1)
					elseif r.kind == "size" then
						local barW = math.floor(page.midW * 0.33)
						f:SetSize(barW, 18)
						f:ClearAllPoints() f:SetPoint("LEFT", host, "TOPLEFT", x + page.midW - 57 - barW, -(top + rh / 2))
						r.cap:ClearAllPoints() r.cap:SetPoint("LEFT", host, "TOPLEFT", x, -(top + rh / 2))
						r.fig:ClearAllPoints() r.fig:SetPoint("RIGHT", host, "TOPLEFT", x + page.midW, -(top + rh / 2))
						r.hit:ClearAllPoints() r.hit:SetPoint("TOPLEFT", host, "TOPLEFT", x, -top)
						r.hit:SetSize(page.midW, rh)
						f:SetFrameLevel((r.hit:GetFrameLevel() or 1) + 2)
						f:style(skin)
					elseif r.kind == "pick" then
						r.cap:ClearAllPoints() r.cap:SetPoint("LEFT", host, "TOPLEFT", x, -(top + 12))
						if r.val then r.val:ClearAllPoints() r.val:SetPoint("RIGHT", host, "TOPLEFT", x + page.midW, -(top + 12)) r.name() end
						f:spread(page.midW)
						f:ClearAllPoints() f:SetPoint("TOPLEFT", host, "TOPLEFT", x, -(top + 24))
					elseif r.kind == "act" then
						f:ClearAllPoints() f:SetPoint("LEFT", host, "TOPLEFT", x, -(top + rh / 2))
					else
						r.cap:ClearAllPoints() r.cap:SetPoint("LEFT", host, "TOPLEFT", x, -(top + rh - 14))
					end
				end
			end
			y = y + rh
		end
		-- how far the wheel may roll, to a row's top; a thin thumb says so
		local most = math.max(0, math.ceil(y - room))
		if most > 0 then
			local last
			for _, s in ipairs(stops) do if s >= most then last = s break end end
			most = last or most
		end
		page.scrollMax = most
		if off > most then page.scroll = most return lay(page) end
		page.thumb:SetShown(most > 0)
		if most > 0 then
			local size = math.max(24, room * room / (room + most))
			page.thumb:ClearAllPoints()
			page.thumb:SetPoint("TOPRIGHT", host, "TOPRIGHT", 0, -(room - size) * off / most)
			page.thumb:SetHeight(size)
		end
		-- the light keeps to a row that shows
		if not (focus and focus.y) then
			focus = nil
			for _, r in ipairs(view) do if r.y and (not focus or r.key == "nearby") then focus = r end end
		end
		say(focus)
	end

	local function paintNav(page)
		local skin = NR.skin()
		for i, b in ipairs(page.nav) do
			local on = i == open and query == ""
			local face = K.typeOf(on and "head" or "body", skin)
			rawset(b.t, "role", on and "head" or "body")
			K.setFont(b.t, face[1], face[2])
			K.ink(b.t, (on or b.hot) and skin.text or skin.sub)
			b.wash:SetShown(on or b.hot) b.bar:SetShown(on)
			D.fade(b.wash, "HORIZONTAL", skin.accent, on and 0.2 or 0.08, skin.accent, 0)
			K.paint(b.bar, skin.accent)
		end
	end
	local function goTo(page, i)
		open, page.scroll, focus = i, 0, nil
		if query ~= "" then query = "" page.find:SetText("") end
		page.find:ClearFocus()
		paintNav(page)
		lay(page)
	end

	local function draw(page)
		local skin = NR.skin()
		page.note:SetText("Shared by all your characters.")
		page.note2:SetText("Each has its own card position.")
		for _, o in ipairs({ page.note2, page.desc }) do K.ink(o, skin.sub) end
		K.ink(page.head, skin.text)
		K.field(page.find, skin)
		K.paint(page.find.icon, page.find.focused and skin.accent or skin.sub)
		K.ink(page.find.hint, skin.sub)
		page.find:SetTextColor(skin.text[1], skin.text[2], skin.text[3])
		for _, g in ipairs(groups) do
			K.ink(g.over.cap, skin.title)
			for _, r in ipairs(g) do
				if r.kind == "head" or r.kind == "pick" then K.ink(r.cap, skin.sub) end
				if r.val then K.ink(r.val, skin.soft) end
				if r.frame then if r.frame.refresh then r.frame:refresh() else r.frame:style(skin) end end
			end
		end
		page.version:SetText("Embertrace " .. (NR.version or ""))
		K.paintRail(nil, page.thumb, skin)
		D.fade(page.light.wash, "HORIZONTAL", skin.accent, 0.24, skin.accent, 0)
		K.paint(page.light.bar, skin.accent)
		for _, b in ipairs({ page.tour, page.reset, page.usual }) do b:style(skin) end
		paintNav(page)
		page.pic:shown(beside) page.hush:SetShown(beside) page.still:SetShown(beside) page.sayName:SetShown(beside) page.sayText:SetShown(beside)
		if beside then
			-- the shade is the page's own ground, a hair lighter at its head as the book is (Book.lua)
			local top = skin.ground
			D.fade(page.pic.shade, "VERTICAL", D.mix(top, skin.ground, 0.76), 1, top, 1)
			D.view(page.pic.pic, D.places() and "brackenwall" or C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player"), page.picW, page.picH, false, 0.62, 0.2)
			-- dusk, so the card stands out from it; on a light theme a pale wash of it, as on Splits and Rewards
			if skin.light then page.pic.pic:SetVertexColor(1, 0.96, 0.88, 0.42) elseif D.places() then page.pic.pic:SetVertexColor(0.72, 0.7, 0.68, 1) end
			K.paint(page.hush, top, 0.6)
			page.still:paint(skin.key, page.cardW, page.cardH)
		end
		lay(page)
	end

	local function layout(page, w, h)
		h = h or Book.HEIGHT
		page.lastW, page.lastH = w, h
		if rawget(page, "scroll") == nil then page.scroll = 0 end
		beside = w >= 860 and h >= 520
		local low = h < 520                                    -- a low book: everything a little closer
		local navW = w < 640 and 164 or 200
		local x = Book.INK_L + navW + (w < 640 and 24 or 40)
		local cardW = beside and math.min(360, math.floor(254 + math.max(0, w - 892) * 0.4)) or 0
		page.midW = math.min(420, w - x - (beside and cardW + 34 + 48 or Book.INK_R))
		page.cardW, page.cardH = cardW, h - 222
		-- the groups down the left, the field over them
		page.find:ClearAllPoints()
		page.find:SetPoint("TOPLEFT", Book.INK_L, low and -108 or -126)
		page.find:SetSize(navW, low and 26 or 32)
		local y, foot = low and 142 or 176, low and 30 or 48
		local step = math.max(18, math.min(34, math.floor((h - y - foot - 20 - (low and 4 or 14)) / #groups)))
		for i, b in ipairs(page.nav) do
			b:SetSize(navW + 13, step)
			b:ClearAllPoints()
			b:SetPoint("TOPLEFT", Book.INK_L - 13, -(y + (i - 1) * step + (i == #groups and (low and 4 or 14) or 0)))
			b.bar:SetHeight(math.min(19, step - 4))
			b.wash:SetWidth(navW)
		end
		-- the open group
		page.head:ClearAllPoints() page.head:SetPoint("TOPLEFT", x, -30)
		page.desc:ClearAllPoints() page.desc:SetPoint("TOPLEFT", x, Book.NOTE_Y)
		page.desc:SetWidth(page.midW)
		page.roomH = h - 106 - foot - 20
		host:ClearAllPoints()
		host:SetPoint("TOPLEFT", x - 14, -106)
		host:SetSize(page.midW + 26, page.roomH)
		-- the card and its words, on a picture of the land that melts into the page
		local cx = w - 34 - cardW
		page.picW, page.picH = w - cx + 86, math.floor(h * 0.76)
		page.pic.pic:SetSize(page.picW, page.picH)
		page.still:ClearAllPoints() page.still:SetPoint("TOPLEFT", cx, -48)
		page.sayName:ClearAllPoints() page.sayName:SetPoint("TOPLEFT", cx, -(48 + math.min(page.cardH, math.ceil(cardW * 588 / 356)) + 13))      -- under the card with all its switches on
		page.sayText:SetWidth(cardW)
		-- the foot
		for _, b in ipairs({ page.tour, page.reset, page.usual }) do b:ClearAllPoints() end
		page.tour:SetPoint("LEFT", page, "BOTTOMLEFT", Book.INK_L, foot)
		page.reset:SetPoint("LEFT", page, "BOTTOMLEFT", x, foot)
		page.usual:SetPoint("RIGHT", page, "BOTTOMRIGHT", -34, foot)
	end

	-- quiet words along the foot
	local function quiet(page, side, label, tip, fn)
		local b = K.textButton(page, label, 100, "body", tip, fn)
		b.t:ClearAllPoints()
		b.t:SetPoint(side)
		b.rest = "sub"
		function b:set(text) self.t:SetText(text) self:SetSize(math.ceil(self.t:GetStringWidth() or 80), 22) end
		b:set(label)
		return b
	end

	local function build(page)
		host = CreateFrame("Frame", nil, page)
		page.sheet, page.stops = host, {}
		if host.SetClipsChildren then host:SetClipsChildren(true) end
		host:EnableMouseWheel(true)
		host:SetScript("OnMouseWheel", NR.timed(function(_, delta)
			local most = rawget(page, "scrollMax") or 0
			if most <= 0 then return end
			local off, to = rawget(page, "scroll") or 0, nil
			if delta < 0 then
				for _, s in ipairs(page.stops) do if s > off + 20 then to = s break end end
				to = math.min(to or most, most)
			else
				to = 0
				for _, s in ipairs(page.stops) do if s < off - 20 then to = s end end
			end
			page.scroll = to
			lay(page)
		end))
		page.thumb = K.flat(host, "OVERLAY")
		K.thin(page.thumb, "w", 3)
		page.thumb:Hide()
		page.relayout = function() if page.lastW then lay(page) end end
		-- the light on the row under the mouse
		local light = CreateFrame("Frame", nil, host)
		light.wash, light.bar = K.flat(light, "BACKGROUND"), K.flat(light, "BORDER")
		light.wash:SetAllPoints()
		light.bar:SetPoint("TOPLEFT", 0, -3) light.bar:SetPoint("BOTTOMLEFT", 0, 3)
		K.thin(light.bar, "w", 2)
		page.light = light
		page.pic = D.scene(page, "BACKGROUND", -4, "side", 9, "right")
		page.pic.pic:SetPoint("TOPRIGHT", -1, -1)          -- just inside the book's own fine edge
		page.hush = D.lamp(page, 60, 54, "BACKGROUND", -2)         -- the sky a shade quieter behind the close mark
		page.hush:SetPoint("CENTER", page, "TOPRIGHT", -31, -28)
		page.still = NR.polish.still(page, 356, true)
		page.sayName, page.sayText = K.text(page, "body"), K.text(page, "small")
		page.sayText:SetPoint("TOPLEFT", page.sayName, "BOTTOMLEFT", 0, -5)
		page.sayText:SetJustifyV("TOP")
		if page.sayText.SetSpacing then page.sayText:SetSpacing(2) end
		page.head, page.desc, page.note2 = K.text(page, "pane"), K.text(page, "small"), K.text(page, "small")
		page.head:SetWordWrap(false) page.desc:SetWordWrap(false) page.note2:SetWordWrap(false)
		page.note2:SetPoint("TOPLEFT", page.note, "BOTTOMLEFT", 0, -2)
		-- what you type here is looked for in every group
		local e = CreateFrame("EditBox", nil, page)
		page.find = e
		local face = K.typeOf("body", NR.skin())
		K.setFont(e, face[1], face[2])
		if e.SetAutoFocus then e:SetAutoFocus(false) end
		if e.SetMaxLetters then e:SetMaxLetters(40) end
		if e.SetTextInsets then e:SetTextInsets(25, 4, 0, 0) end
		e.bg, e.under = K.flat(e, "BACKGROUND"), K.flat(e, "BORDER")
		e.bg:SetAllPoints()
		e.under:SetPoint("BOTTOMLEFT") e.under:SetPoint("BOTTOMRIGHT")
		K.thin(e.under, "h", 1)
		e.icon, e.hint = K.glyph(e, "search", 16, "ARTWORK"), K.text(e, "body")
		e.icon:SetPoint("LEFT") e.hint:SetPoint("LEFT", 25, 0)
		e.hint:SetText("Find a setting")
		e:SetScript("OnEscapePressed", function(self) if query ~= "" then self:SetText("") page.look("") else self:ClearFocus() end end)
		e:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
		e:SetScript("OnTextChanged", function(self, user) if user then page.look(self:GetText() or "") end self.hint:SetShown((self:GetText() or "") == "") end)
		local function lit(self, on) self.focused = on K.field(self) K.paint(self.icon, on and NR.skin().accent or NR.skin().sub) end
		e:SetScript("OnEditFocusGained", function(self) lit(self, true) end)
		e:SetScript("OnEditFocusLost", function(self) lit(self, false) end)
		function page.look(text)
			query = (text or ""):lower():match("^%s*(.-)%s*$")
			page.scroll, focus = 0, nil
			paintNav(page)
			lay(page)
		end
		-- a switch here can change what others do: rows that rest, and the card
		function page.repaint()
			if beside then page.still:paint(NR.skin().key, page.cardW, page.cardH) end
			for _, g in ipairs(groups) do for _, r in ipairs(g) do if r.y and r.frame then r.frame:style() end end end
			lay(page)
		end

		-- ---------------------------------------------------------------- 1. How I play
		group("How I play", "How you quest and what Embertrace does.")
		page.pace = K.choice(host, { { "speed", "Speed", "Only quests that pay well for the time they take. I leave out very strong enemies, slow walks and doing the same thing for hours where I can. The fastest way to level 60." },
			{ "balanced", "Balanced", "Most quests, but not the ones that pay little or take hours of the same thing. Quests with very strong enemies stay, marked optional. A good one to start with." },
			{ "all", "Do everything", "Every quest in the zone, for when you want to see it all. Dungeons and professions are the same in all three." } }, nil,
			function() local _, name = G.pace() return name end,
			function(key)
				G.setPace(key)
				NR.say(G.paceSaid())
				Book.redraw()
			end)
		pick("Pace", page.pace, nil, "How many of a zone's quests the route includes. Dungeons and professions are the same in all three.")
		switch(page, "Calm", "quiet", "Too much going on? This leaves just the step and the arrow. Sounds, banners and suggestions rest until you turn it off again.")
		switch(page, "Pick up and hand in for me", "autoQuests", "Talk to someone and I take the quests on your route and hand in the finished ones. Choosing a reward stays up to you. Hold Shift while you talk to do it all yourself.")
		gap()
		switch(page, "Chime when a step is done", "sound", "A short sound as each step finishes.")
		if NR.low and NR.low.READY then
			switch(page, "Chime before a lure or buff ends", "lowSound", "Food, elixirs and weapon oils help you for a while. One soft note says that's about to end, two notes mean your fishing lure.")
		end
		switch(page, "Level-up banner", "levelBanner", "A banner across the screen when you reach a new level.")
		gap()
		page.announce = K.choice(host, { { "off", "Off" }, { "chat", "In chat" }, { "screen", "On screen" } }, nil,
			function() return NR.opt("announce") end,
			function(key) NR.setOpt("announce", key) if key ~= "off" and NR.herald then NR.herald.sample() end Book.redraw() end)
		pick("Tell me about rares", page.announce, { "You aren't told about rares and treasures nearby.", "A line in your chat when a treasure is nearby, or a rare: a special enemy you don't meet often, with better things to find on it.",
			"A line across the screen when a rare or a treasure is nearby." }, "Where Embertrace tells you a rare or a treasure is nearby.")

		-- 2. On the map
		group("On the map", "What you see on your maps.")
		switch(page, "Quests on the maps", "mapIcons", "Shows where your quests take you, on the big map and the little one. Turn it off and all of Embertrace's quest marks are gone from both.")
		switch(page, "Quest givers on the maps", "mapGivers", "A gold ! wherever somebody has a quest for you right now, even if it isn't on your route.")
		switch(page, "Only Embertrace's quest marks", "onlyOurMarks", "Hides the game's own quest marks on the maps, so you don't see everything twice. They stay in dungeons, and with the Forever World Map addon.")
		switch(page, "Fishing schools on the maps", "mapSchools", "Where fish gather, on the world map and the minimap.")
		switch(page, "Floating wreckage on the maps", "mapWrecks", "Where wrecks and debris float, on the world map and the minimap.")
		switch(page, "Show quest enemies", "mapAreas", "Shades the parts of the map where your quests' enemies and things are, so you know where to look.")
		gap()
		-- the colour of the work marks (kill, collect, use, explore, escort, talk)
		local function colours(list) local t = {} for _, c in ipairs(list or {}) do t[#t + 1] = { c[1], c[2], c[3] } end return t end
		page.markColour = K.swatches(host, colours(NR.pins and NR.pins.MARK_PICKS), function() return NR.opt("markColour") end, function(key) NR.setOpt("markColour", key) end, 11)
		page.markColour.now = function() return NR.opt("markColour") end
		swatch("Mark color", page.markColour, function(key) return key == "role" and "Each kind of quest goal has its own color." or "One color for every quest goal. The ! and ? stay gold." end)
		head("Sizes")
		page.mapMarkSize = sizer(page, "World map marks", "mapMarkScale", 0.5, 1.4, "How big the marks are on the world map.", function() if NR.pins and NR.pins.placeOnMap then NR.pins.placeOnMap() end end)
		page.markSize = sizer(page, "Minimap marks", "markScale", 0.8, 1.6, "How big the marks are on the minimap.")

		-- 3. The card
		group("The card", "The box that shows your next step.")
		switch(page, "Lock it in place", "lock", "Keeps the card, the arrow and the item button where you put them, so you can't drag one by accident. Turn it off when you want to move them.")
		switch(page, "Show only the current step", "compact", "Makes the card small: what to do now, without the list of steps after it. The little fold button on your card does the same.")
		switch(page, "See-through in a fight", "fadeCombat", "While you fight, the arrow fades. The card steps back only as far as you can still read it, and both come back after.")
		switch(page, "Animations", "motion", "Soft glows, and new steps slide in. Turn it off if you'd rather have things stand still.")
		gap()
		switch(page, "Level 60 view", "endgame", "Level 60 is the highest level. Once you're there, the card shows what you can do next instead of the leveling steps. Nothing changes before that.")
		switch(page, "Live split timer", "liveCard", "A running clock on the card that shows how long this level has taken you so far. Turn it off if a clock makes you feel rushed.")
		switch(page, "While you're here", "nearby", "Small suggestions on the card, like another quest you can do right where you are, or a dungeon or new zone for your level. Don't want one? Click its small x, or Not this one.")
		switch(page, "Tips along the way", "asides", "A short note above the card now and then, like where you left off last time or when it's a good moment for a break.")
		switch(page, "Flight card", "flightTimer", "While you fly: where you land, how long is left, and two fun facts about your journey.")
		switch(page, "Quest item button", "itemButton", "Some quests need you to use an item from your bags. It shows up as a button you can click, so you don't have to search for it, and goes away when you're done.")
		switch(page, "Target list", "targetList", "A little list of the enemies your quest needs. Click a name to target one that's close by. It needs the quest item button to be on.")
		gap()
		switch(page, "Darker text", "strongInk", "Makes the faint text easier to read, in every theme.")
		head("Sizes")
		-- the arrow's own, and the book's: its corner grip changes its shape, this how big it is drawn
		local function arrowed() if NR.arrow then NR.arrow.place() end end
		page.size = sizer(page, "Card", "scale", 0.5, 2, "How big the whole card is.")
		page.textSize = sizer(page, "Text size", "textScale", K.TEXT_MIN, K.TEXT_MAX, "How big the words are, on the card and in every window. Above 100%, only the card and the words under the arrow get bigger, not the book.", nil, true)
		page.arrowSize = sizer(page, "Arrow", "arrowScale", 0.5, 2, "How big the arrow is. Its words follow Text size.", arrowed)
		page.bookSize = sizer(page, "Book", "bookScale", Book.SCALE_MIN, Book.SCALE_MAX, "How big this window is. Drag its corner to change its shape.", function() Book.rescale() end, true, Book.scale,
			function(v) if NakisRoadSettings then NakisRoadSettings.bookScale = v end end)

		-- 4. The arrow
		group("The arrow", "The pointer that shows the way.")
		switch(page, "Show the arrow", "arrow", "Points at your next stop, with how far it is and how long it takes.")
		gap()
		-- the route's own colours (silver far, gold near, green on it) or one of yours
		page.arrowColour = K.swatches(host, colours(NR.arrow and NR.arrow.COLOURS), function() return NR.opt("arrowColour") end,
			function(key) NR.setOpt("arrowColour", key) if NR.arrow and NR.arrow.recolour then NR.arrow.recolour() end end, 11)
		page.arrowColour.now = function() return NR.opt("arrowColour") end
		swatch("Arrow color", page.arrowColour, function(key) return key == "road" and "Silver when far, gold when near, green when you are on it." or "One color, near or far." end)
		head("Size")
		sizer(page, "Arrow", "arrowScale", 0.5, 2, "How big the arrow is. Its words follow Text size.", arrowed)

		-- 5. Tooltips and shopping
		group("Tooltips and shopping", "Extra help while you hover or shop.")
		head("When you hover over something")
		switch(page, "Quests", "questTips", "What your quests need from an enemy, a person or an item. Dungeons keep the game's own lines.")
		switch(page, "Gathering", "tipGather", "Whether you can skin, mine, pick or fish it, and whether it still gives a skill point.")
		switch(page, "Crafting", "tipCraft", "What your professions make of it, and what a trainer or a seller has for you.")
		switch(page, "Where to get it", "tipFrom", "Where an item you don't have comes from, and what a boss or a rare can drop.")
		switch(page, "Auction and vendor prices", "tipPrice", "What it sells for. Left out when the game or Auctionator already shows it.")
		switch(page, "Where to sell it", "tipSell", "Best at the auction house or a vendor, and enemies that pay well.")
		switch(page, "Upgrades", "upgrades", "How much better an item is for you than what you're wearing, in percent. When a quest lets you choose a reward, the best one gets a mark.")
		head("In the world")
		switch(page, "Quest icons above enemies", "plateMarks", "A small mark beside an enemy your quest needs, with your count, like 3/8. It needs Quests, above, to be on. Turn it off if another addon already shows this.")
		head("At a vendor")
		switch(page, "Shopping hints", "shopHints", "One line on the card when you walk past somebody who can teach you something new for your professions, or sells a recipe you could use.")
		switch(page, "Sell my grey items", "sellJunk", "Items with a grey name are mostly there to be sold. I do that when you talk to a seller, and keep any your route still needs. Hold Shift while you talk and I sell nothing.")
		switch(page, "Repair without asking", "autoRepair", "Your gear wears down as you fight. This pays to fix it whenever you talk to a seller who can. When it's off, I only tell you the cost.")

		-- 6. Dungeons and groups
		group("Dungeons and groups", "Dungeon runs, and playing with friends.")
		switch(page, "Pick up quests inside dungeons", "dungeonPickups", "Some quests start inside a dungeon. The card tells you when you're standing at one, so you don't walk past it.")
		switch(page, "Compare with my best run", "ghostRun", "Shows how you are doing next to your fastest character, on the Splits page and the card.")
		gap()
		switch(page, "Notes about your group's quests", "groupNotes", "You and friends with Embertrace see who picked it up, who finished and when you're both ready. Also shows the party card. When off, your copy tells theirs nothing.")
		switch(page, "Wait for a friend to hand in", "groupHold", "I won't hand in a quest for you while a friend in your group, who has Embertrace too, is still working on it. Hold Shift while you talk to hand it in anyway.")
		gap()

		switch(page, "Errands with my guild", "guildErrands", "Guildmates who have Embertrace see what you pin or take on the Guild page, and you see theirs. Off: nothing is sent.")
		gap()

		switch(page, "Tell my group", "announceParty", "Party chat hears when you finish a quest, with a link anyone can click. Alone, nothing is said.")
		switch(page, "Each quest goal too", "announceSteps", "Party chat also hears each goal you finish, like Plainstrider Beak 8/8.")
		switch(page, "Items that start a quest", "announceItems", "Party chat also hears when you loot something that starts a quest.")
		gap()
		-- the party card's other door, always here (the card's mark only shows with a friend)
		page.party = button(page, "Party card", "Your quests side by side with a friend's. Needs a friend in your group who runs Embertrace too.", function()
			-- alone it can't open: it says why, where you clicked, instead of doing nothing
			if NR.party and not NR.party.isOpen() and not NR.party.wanted() then
				K.tip(page.party, "Nobody in your group runs Embertrace yet.", "The party card opens once someone in your group has it too.")
				return
			end
			if NR.party then NR.party.toggle() end
		end)

		-- 7. Your companion (only where companions are in the build)
		local C = NR.companion
		if C and #C.order > 0 then
			group("Your companion", "Someone to keep you company.")
			local choices = {}
			for _, key in ipairs(C.order) do
				local p = C.personas[key]
				choices[#choices + 1] = { key, p.name, p.blurb }
			end
			page.persona = K.choice(host, choices, nil, function() return NR.opt("persona") end, function(key) NR.setOpt("persona", key) C.say("hello") end)
			pick("Pick a companion", page.persona, nil, "Someone to keep you company.")
			page.chatter = K.choice(host, { { 0, "Never", "Your companion stays silent." }, { 1, "Now and then", "A line every minute or two." },
				{ 2, "Often", "About twice as often." } }, nil, function() return C.chatter() end, function(n) NR.setOpt("chatter", n) end)
			pick("How much they talk", page.chatter, nil, "How often your companion has something to say.")
		end

		-- 8. Advanced: what is rarely changed
		group("Advanced", "Everything else.")
		head("The game's bars")
		switch(page, "Hide the game's quest list", "hideTracker", "The \"All Objectives\" list on the side of the screen, while the card is up. The card shows your route, and every quest you carry is on the Quest log page.")
		switch(page, "Smoother shapeshifts", "smoothShift", "Fixes the small stutter when you change form or stealth, by changing the game's main action bar. Turn it off if a vehicle or quest bar goes missing. Turning it off needs a /reload.")
		head("The target list")
		local T = NR.targets
		local function relist() if T and T.apply then T.apply() end end
		page.targetW = sizer(page, "Width", "targetW", T and T.SIZE_MIN or 0.8, T and T.SIZE_MAX or 1.6, "How wide the target list's rows are.", relist)
		page.targetH = sizer(page, "Height", "targetH", T and T.SIZE_MIN or 0.8, T and T.SIZE_MAX or 1.6, "How tall the target list's rows are.", relist)

















		head("Tools")
		page.test = button(page, "Run the self-test", "Checks that Embertrace works with your game" .. (NR.forUs() and ", and saves the results." or "."), function() if NR.selftest then NR.selftest.run() end end)
		page.macro = button(page, "Item button to a bar", "Want your quest item on a key? Click here, then drop the \"Ember Quest Item\" button on any action bar. It always uses the item your quest needs now.", function()
			if NR.buttons and NR.buttons.makeMacro then NR.buttons.makeMacro() end
		end)
		head("")
		page.version = into[#into].cap

		-- the groups' names down the left, and each one again over what a search finds in it
		page.nav = {}
		for i, g in ipairs(groups) do
			g.over = { kind = "head", cap = K.text(host, "small"), h = 36 }
			g.over.cap:SetText(g.name)
			local b = CreateFrame("Button", nil, page)
			b.wash, b.bar = K.flat(b, "BACKGROUND"), K.flat(b, "ARTWORK")
			b.wash:SetPoint("TOPLEFT") b.wash:SetPoint("BOTTOMLEFT")
			b.bar:SetPoint("LEFT")
			K.thin(b.bar, "w", 2)
			b.t = K.text(b, "body")
			b.t:SetPoint("LEFT", 13, 0)
			b.t:SetWordWrap(false)
			b.t:SetText(g.name)
			b:SetScript("OnClick", NR.timed(function() goTo(page, i) end))
			b:SetScript("OnEnter", function(self) self.hot = true paintNav(page) if not beside then K.tip(self, g.name, g.desc) end end)
			b:SetScript("OnLeave", function(self) self.hot = false paintNav(page) K.hideTip() end)
			page.nav[i] = b
		end
		page.fold = page.nav[#groups]

		page.tour = quiet(page, "LEFT", "Show me around", "A short tour of the card, the arrow and every page of the book.", function() NR.polish.tourAgain() end)
		page.reset = quiet(page, "LEFT", "Bring back skipped steps", "Brings back every step you skipped in this zone.", function() G.reset() end)
		-- every setting as it came: a second tap says yes, so nothing is lost to one slip
		page.usual = quiet(page, "RIGHT", "Back to defaults", "Resets settings and sizes. Your theme and card position stay.", function()
			page.sure = not page.sure or nil
			page.usual:set(page.sure and "Click again to reset" or "Back to defaults")
			if page.sure then return end
			NR.resetOpts()
			Book.redraw()
		end)
	end

	Book.add("settings", { label = "Settings", glyph = "gear", title = "Settings", name = "NakisRoadConfig", build = build, layout = layout, draw = draw, still = true,
		groups = groups, open = function(i) local p = Book.pages.settings.frame if p then goTo(p, i) end end })
end

-- ---------------------------------------------------------------- /ember shot
-- Takes the game's own screenshots of the addon as it really draws: the card first, then
-- each page of the road book, half a second apart. They land in the game's Screenshots
-- folder. It also says (and keeps) what the screen is, so a soft line can be traced to
-- the UI scale it happened at.
local function facts()
	local w, h = 0, 0
	if GetPhysicalScreenSize then w, h = GetPhysicalScreenSize() end
	local scale = UIParent and UIParent.GetEffectiveScale and UIParent:GetEffectiveScale() or 1
	return { w = w, h = h, scale = scale, px = NR.kit.px(UIParent), version = NR.version, at = time and time() or 0 }
end

local function tour(list, i)
	local key = list[i]
	if not key then
		NR.book.close()
		NR.say(("took %d pictures; they are in the game's Screenshots folder."):format(#list))
		if NakisRoadSettings and NR.pins then                       -- what the maps held, for the review
			NakisRoadSettings.shot = NakisRoadSettings.shot or {}
			NakisRoadSettings.shot.onMap, NakisRoadSettings.shot.onMini = NR.pins.onMap, NR.pins.onMini
		end
		return
	end
	local W = WorldMapFrame
	if key == "card" then NR.book.close()
	elseif key == "worldmap" then
		NR.book.close()
		if W and not W:IsShown() and not InCombatLockdown() then
			if ToggleWorldMap then ToggleWorldMap() elseif ShowUIPanel then ShowUIPanel(W) end
		end
	else NR.book.open(key) end
	C_Timer.After(key == "worldmap" and 1 or 0.5, function()          -- the map's pins settle a moment
		pcall(Screenshot)
		C_Timer.After(0.5, function()
			if key == "worldmap" and W and W:IsShown() and HideUIPanel and not InCombatLockdown() then HideUIPanel(W) end
			tour(list, i + 1)
		end)
	end)
end

-- /ember shot [card|map] (NakisEmber/Polish.lua hands it over)
function NR.pages.shot(arg)
	arg = (arg or ""):lower()
	if type(Screenshot) ~= "function" then
		NR.say("this game client does not let an addon take a screenshot. Press Print Screen instead.")
		return
	end
	local f = facts()
	if NakisRoadSettings then NakisRoadSettings.shot = f end
	NR.say(("screen %dx%d, UI scale %.3f, one screen pixel is %.3f units."):format(f.w, f.h, f.scale, f.px))
	local list = { "card" }                        -- the card shot has the minimap in it too
	if arg == "map" then
		list[2] = "worldmap"                        -- /ember shot map: the card and minimap, then the world map
	elseif arg ~= "card" then
		for _, k in ipairs(NR.book.order) do list[#list + 1] = k end
	end
	tour(list, 1)
end
