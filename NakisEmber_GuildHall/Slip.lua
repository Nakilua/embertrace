-- Slip.lua: the small paper beside the game's trade, mail and guild bank windows. Every word on it, and what its buttons do, comes
-- from U.pay (Pay.lua). Here is only how it looks, where it hangs, and how it comes and goes. The book needn't be open for it, and
-- nothing of the hall is built for it: this file makes one paper, the first time there is something to say.
--   P.slip.look()        look again at what U.pay.slip() says (called by itself, through U.pay.onSlip)
--   P.slip.frame         the paper, once there is one.   P.slip.away: put away with its cross, until the next window opens
-- It belongs to UIParent and only ever stands beside a window of the game: nothing is written on those, so Trade and Send stay whole.
local NR = _G.EmbertraceGuildHost
if not NR or not NR.guild or not NR.guild.hall then return end
local U, K = NR.guild, NR.kit
local P = U.hall
local B, T, C = U.board, U.things, P.C
local G = { away = false, frame = false }
P.slip = G
local min, max, abs, floor = math.min, math.max, math.abs, math.floor
local snap = P.snap

-- two shapes: as drawn, and a smaller one for where there is little room.  wide, left, right, top, foot; the name, the head, a line, the words under it, a button
local FULL = { wide = 262, left = 24, right = 15, top = 28, foot = 22, name = 15, head = 22, line = 18.5, sub = 14.5, press = 34, pic = 25, gap = 11 }
local SLIM = { wide = 212, left = 17, right = 11, top = 23, foot = 17, name = 14, head = 19, line = 17, sub = 14, press = 30, pic = 22, gap = 8 }
local GREEN, RED = { 0.247, 0.42, 0.165 }, { 0.45, 0.05, 0.03 }
local LEAST, REACH = 150, 180          -- never lower than this; and how far it may be dragged from its place
local s                                -- the paper
local here                             -- where it hangs: { region, its corner, x, y }
local base = { 0, 0 }                  -- its own place there, before any dragging: left and top, in UIParent's units
local last                             -- where it was seen last, for words that come after the window has closed
local off = {}                         -- [kind] = { x, y }: how far it was dragged, until you log out
local size = FULL

local function num(v) return type(v) == "number" and not U.dark(v) and v or nil end
local function ask(f, m) local fn = f and f[m] return fn and num(fn(f)) or nil end
local function edge(f)                  -- a frame's left, top, right, bottom in UIParent's units, or nil
	local k = (ask(f, "GetEffectiveScale") or 1) / (ask(UIParent, "GetEffectiveScale") or 1)
	local l, t, r, b = ask(f, "GetLeft"), ask(f, "GetTop"), ask(f, "GetRight"), ask(f, "GetBottom")
	if l and t and r and b then return l * k, t * k, r * k, b * k end
end
local function screen() return ask(UIParent, "GetRight") or 1366, ask(UIParent, "GetTop") or 768 end

-- ---------------------------------------------------------------- where it hangs
local function windows(kind)            -- the game's windows of this kind that are up
	local o = {}
	for _, name in ipairs(kind == "trade" and { "TradeFrame" } or kind == "mail" and { "MailFrame", "OpenMailFrame" } or { "GuildBankFrame" }) do
		local f = _G[name]
		if f and f.IsShown and f:IsShown() then o[#o + 1] = f end
	end
	return o
end
local function lies(l, t, w, h, kind)   -- how much of those windows a paper there would cover; their last lines, where the buttons are, count most
	local n = 0
	for _, f in ipairs(windows(kind)) do
		local a, b, c, d = edge(f)
		if a then
			local x = max(0, min(l + w, c) - max(l, a))
			n = n + x * max(0, min(t, b) - max(t - h, d)) + 20 * x * max(0, min(t, d + 80) - max(t - h, d - 30))
		end
	end
	return n
end
local function corner(kind, w, h)       -- no room beside it: the upper right corner, or whichever covers least
	local W, H = screen()
	local best, l, t
	for _, c in ipairs({ { W - w - 8, H - 116 }, { W - w - 8, h + 60 }, { 8, H - 116 }, { 8, h + 60 }, { W - w - 8, H - 8 }, { 8, H - 8 } }) do
		local n = lies(c[1], c[2], w, h, kind)
		if not best or n < best then best, l, t = n, c[1], c[2] end
	end
	return l, t
end
local function pin(slide)               -- slide: still coming out from behind the window
	if s.held or not here then return end
	s.slide = slide or s.slide
	s:ClearAllPoints()
	if not pcall(s.SetPoint, s, "TOPLEFT", here[1], here[2], here[3] - s.slide, here[4]) then      -- (a window the game won't let us hang on: the same spot on the screen)
		here = { UIParent, "BOTTOMLEFT", base[1], base[2] }
		s:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", base[1], base[2])
	end
	if s.slide ~= 0 then return end
	local l, t = ask(s, "GetLeft"), ask(s, "GetTop")                            -- (at rest on a whole screen pixel: the game's window may stand on half a one)
	if l and t then
		local point, to, corner, x, y = s:GetPoint()
		if point then pcall(s.SetPoint, s, point, to, corner, x + snap(l, s) - l, y + snap(t, s) - t) end
	end
end
local function beside(kind)             -- -> which shape there is room for, the window, how far from it
	for _, z in ipairs({ FULL, SLIM }) do
		local f, dx = U.pay.place(z.wide)
		if f then return z, f, dx end
	end
	return (windows(kind)[1] or not last) and SLIM or size, nil
end
local function hear(on) pcall(on and s.RegisterEvent or s.UnregisterEvent, s, "GLOBAL_MOUSE_UP") end      -- only while there is a window that could be moved
local function place(f, dx)
	if s.held then return end
	hear(windows(s.about)[1] ~= nil)
	local kind, w, h = s.about, size.wide, s.tall
	local W, H = screen()
	local d = off[kind] or { 0, 0 }
	local x, y = d[1], d[2]
	local l, t, r
	if f then l, t, r = edge(f) end
	if l then
		base[1], base[2] = r + dx, t
		if t - h < 8 then y = max(y, 8 - (t - h)) end                          -- (a low window: its foot stays on the screen)
		x, y = max(-base[1], min(x, W - w - base[1])), min(y, H - t)
		here = { f, "TOPRIGHT", dx + x, y }                                       -- (it hangs on the window, so it goes along wherever that goes)
	elseif windows(kind)[1] or not last then
		base[1], base[2] = corner(kind, w, h)
		here = { UIParent, "BOTTOMLEFT", max(0, min(W - w, base[1] + x)), max(h, min(H, base[2] + y)) }
	else here = { UIParent, "BOTTOMLEFT", max(0, min(W - w, last[1])), max(h, min(H, last[2])) } base[1], base[2] = last[1] - x, last[2] - y end
	pin()
	last = here[1] == UIParent and { here[3], here[4] } or { base[1] + x, base[2] + y }
end
local function again()                  -- the window may have moved, or grown, or there is more room now
	if not s or not s:IsShown() or s.going or s.held then return end
	local z, f, dx = beside(s.about)
	if z ~= size then return G.look() end
	place(f, dx)
end
local function dropped()                -- let go of: a little aside is fine, over the game's window it goes back
	if not s.held then return end
	s.held = false
	s:StopMovingOrSizing()
	s:SetClampedToScreen(false)
	local l, t = edge(s)
	if l then
		local x, y = max(-REACH, min(REACH, l - base[1])), max(-REACH, min(REACH, t - base[2]))
		if lies(base[1] + x, base[2] + y, size.wide, s.tall, s.about) <= lies(base[1], base[2], size.wide, s.tall, s.about) then
			off[s.about] = { x, y }
			if not windows(s.about)[1] then last = { base[1] + x, base[2] + y } end
		end
	end
	again()
end

-- ---------------------------------------------------------------- the paper
local KIND = { note = "notes", hunt = "notes", small = "small", smallhunt = "small" }
local function sheet(kind, index)       -- its picture is its own business: the hall lets all of its pictures go when the book closes
	if s.sheet == kind .. index then return end
	s.sheet = kind .. index
	s.paper:turn(kind, index)
	P.pic(s.paper, nil)
	s.paper:SetTexture(P.ART .. KIND[kind])
end
local function light() s.paper:light(NR.skin().light and 1 or 0.95) end
local function mark(d)                  -- which slip it is: a press only counts for the one that was read
	return d and table.concat({ d.id or "", d.kind or "", d.title or "", d.name or "", d.rows[1] and d.rows[1].text or "" }, "|") or ""
end
local rest = 0
local function press(b)
	if s.going or GetTime() < rest then return end
	rest = GetTime() + 0.35                                                    -- (a double click never answers the next question too)
	if mark(U.pay.slip()) ~= s.says or not U.pay.press(b.act) then G.look() end
end
local function line(i)                  -- one row: its mark, the words, the coins, the words under it, its picture
	local r = CreateFrame("Frame", nil, s)
	r.gem = P.mark(r, 12, "next")
	r.tick, r.cross = K.glyph(r, "check", 21), K.glyph(r, "close", 14)
	K.paint(r.tick, GREEN) K.paint(r.cross, RED)
	r.t, r.sub = P.word(r, "paper", FULL.line, "ink"), P.word(r, "paper-it", FULL.sub, "ink2")
	r.coins, r.pic = P.coins(r, FULL.line, "ink"), P.icon(r, FULL.pic)
	r.was = false
	s.row[i] = r
	return r
end
local function build()
	s = CreateFrame("Frame", nil, UIParent)
	G.frame = s
	s:Hide()
	s:SetFrameStrata("HIGH")
	s:SetSize(FULL.wide, 200)
	s:EnableMouse(true) s:SetMovable(true) s:RegisterForDrag("LeftButton")
	s.row, s.slide, s.tall, s.lies, s.going, s.held, s.sheet, s.says, s.about = {}, 0, 200, 200, false, false, false, "", "trade"
	s.paper = P.paper(s, "note", 2)
	s.name0, s.head = P.word(s, "paper-it", FULL.name, "ink2"), P.word(s, "paper", FULL.head, "ink")
	s.foot = P.word(s, "paper-it", FULL.sub, "ink2")
	s.big = P.button(s, press, { h = FULL.press })
	s.plain = { P.ghost(s, press, { h = FULL.press }), P.ghost(s, press, { h = FULL.press }) }
	local x = CreateFrame("Button", nil, s)
	x:SetSize(26, 26)
	x.i = K.glyph(x, "close", 11) x.i:SetPoint("CENTER") K.paint(x.i, C.ink2)
	x:SetScript("OnEnter", NR.timed(function(self) K.paint(self.i, C.hot) K.tip(self, "Put this away. It comes back with the next window.") end, "GuildHall slip"))
	x:SetScript("OnLeave", NR.timed(function(self) K.paint(self.i, C.ink2) NR.tips.leave() end, "GuildHall slip"))
	x:SetScript("OnClick", NR.timed(function() G.away = true P.sound("tap") G.look() end, "GuildHall slip"))
	s.x = x
	s.grow = CreateFrame("Frame", nil, s)
	s:SetScript("OnDragStart", NR.timed(function(self)
		if self.going then return end
		self.held = true
		self:SetClampedToScreen(true)
		self:StartMoving()
	end, "GuildHall slip"))
	s:SetScript("OnDragStop", NR.timed(dropped, "GuildHall slip"))
	s:SetScript("OnHide", NR.timed(function() dropped() end, "GuildHall slip"))
	s:SetScript("OnEvent", NR.timed(function() C_Timer.After(0, NR.timed(again, "GuildHall slip")) end, "GuildHall slip"))      -- the mouse was let go: perhaps it moved the game's window
end

-- ---------------------------------------------------------------- what stands on it
local function thing(d, r)              -- the item a line is about, so its picture can stand there. The line itself has only words
	if r.item then return r.item, B.view(d.id) end
	local name = not r.copper and type(r.text) == "string" and r.text:match("^%d+ (.+)$")
	if not name then return nil end
	local function fits(id)
		local v = id and B.view(id)
		local item = v and T.item(v)
		if item and T.need(v) == name then return item, v end
	end
	local item, v = fits(d.id)
	for _, list in ipairs(item and {} or { "took", "asked" }) do
		for _, id in ipairs(B.list(list)) do if not item then item, v = fits(id) end end
	end
	return item, v
end
local function quality(item) local f = C_Item and C_Item.GetItemQualityByID return f and num(f(item)) or nil end
local function set(fs, big, words, x, y, w)      -- words at x, y (down), wrapped at w -> how tall they are
	P.size(fs, big)
	fs:ClearAllPoints()
	fs:SetPoint("TOPLEFT", s, "TOPLEFT", snap(x, s), -snap(y, s))
	fs:SetWidth(w)
	fs:SetText(words)
	fs:Show()
	return max(big, fs:GetStringHeight() or 0)
end
local function draw(d)
	local z = size
	local w, x, y = z.wide - z.left - z.right, z.left, z.top
	local fresh = s.says ~= "" and s.of == d.id and s.topic == d.title      -- the same slip as before: what just came right may show it
	s.of, s.topic, s.says, s.about = d.id, d.title, mark(d), d.kind
	-- its name, and what it is about
	s.name0:SetShown(d.name ~= nil and d.name ~= "")
	if s.name0:IsShown() then y = y + set(s.name0, z.name, d.name, x, y, w - 8) + 1 end
	s.head:SetWidth(0)
	P.size(s.head, z.head) s.head:SetText(d.title or "")
	P.fit(s.head, w, z.head - 5)
	s.head:ClearAllPoints() s.head:SetPoint("TOPLEFT", s, "TOPLEFT", snap(x, s), -snap(y, s)) s.head:SetWidth(w)
	y = y + (s.head:GetStringHeight() or z.head) + z.gap
	-- the lines
	local in0 = x + (z == FULL and 27 or 23)
	for i = 1, max(#d.rows, #s.row) do
		local r, l = s.row[i] or line(i), d.rows[i]
		r:SetShown(l ~= nil)
		if l then
			local item, v = thing(d, l)
			local all = z.left + w - in0                                         -- (the picture stands beside the first line, the small words have the whole width)
			local room = all - (item and z.pic + 8 or 0)
			r:SetAllPoints(s)
			local k, mid = l.mark, y + z.line * 0.62
			r.gem:shown(k == "now" or k == "next")
			if k == "now" or k == "next" then r.gem:set(k) r.gem:at("CENTER", s, "TOPLEFT", snap(x + 8, s), -snap(mid, s)) end
			for t, on in pairs({ [r.tick] = k == "done", [r.cross] = k == "bad" }) do
				t:SetShown(on) t:ClearAllPoints() t:SetPoint("CENTER", s, "TOPLEFT", snap(x + 8, s), -snap(mid, s))
			end
			if k == "done" and fresh and r.was and r.was ~= "done" then K.fade(r.tick, 0, 1, P.moving() and 0.3 or 0) end
			r.was = k
			local tall, words = 0, l.text or ""
			r.t:SetShown(words ~= "")
			P.ink(r.t, k == "next" and "ink2" or "ink")
			if words ~= "" then tall = set(r.t, z.line, words, in0, y, room) end
			r.coins:SetShown(l.copper ~= nil)
			if l.copper then
				local wide = r.coins:set(l.copper)
				local after = words ~= "" and P.wide(r.t) + 6 or 0
				if after + wide > room then after = 0 else tall = 0 end          -- (beside the words, or under them)
				r.coins:ClearAllPoints()
				r.coins:SetPoint("TOPLEFT", s, "TOPLEFT", snap(in0 + after, s), -snap(y + tall, s))
				tall = tall + z.line * 1.2
			end
			r.sub:SetShown(l.sub ~= nil and l.sub ~= "")
			if r.sub:IsShown() then
				P.ink(r.sub, "ink2")
				local under = l.sub
				if k == "bad" then
					P.ink(r.sub, RED)
					P.size(r.sub, z.sub) r.sub:SetText(under)
					if P.wide(r.sub) > all then under = under:gsub("%. ", ".\n", 1) end      -- (what it should be on one line, what it is on the next)
				end
				tall = tall + set(r.sub, z.sub, under, in0, y + tall, all)
			end
			r.pic:SetShown(item ~= nil)
			if item then
				r.pic:SetSize(z.pic, z.pic)
				r.pic:set(v.icon or T.icon(v), quality(item)) r.pic:about(item)
				r.pic:ClearAllPoints() r.pic:SetPoint("TOPRIGHT", s, "TOPLEFT", snap(z.left + w - 4, s), -snap(y - 3, s))
			end
			y = y + tall + z.gap
		else r.was = false end
	end
	-- what we can help with
	local used, at, low = 0, x, false
	s.big:Hide() s.plain[1]:Hide() s.plain[2]:Hide()
	for _, b in ipairs(d.buttons or {}) do
		local p
		if b[3] and not s.big:IsShown() then p = s.big else used = used + 1 p = s.plain[used] end
		if p then
			p.act = b[2]
			P.size(p.t, z == FULL and 15 or 14)
			p.pad = z == FULL and (b[3] and 18 or 12) or b[3] and 13 or 9
			p.fix = false
			p:set(b[1])
			if at > x and at + p:GetWidth() > x + w + 6 then y, at = y + z.press + 6, x end
			p:ClearAllPoints() p:SetPoint("TOPLEFT", s, "TOPLEFT", snap(at, s), -snap(y, s))
			p:Show()
			at, low = at + p:GetWidth() + 8, true
		end
	end
	if low then y = y + z.press + z.gap end
	s.foot:SetShown(d.foot ~= nil and d.foot ~= "")
	if s.foot:IsShown() then y = y + set(s.foot, z.sub, d.foot, x, y, w) + z.gap end
	return snap(max(LEAST, y - z.gap + z.foot), s)
end
local function paper(d, tall, new)      -- the sheet under it, as high as its lines. A square one, or a flat one, so it is never pulled far out of shape
	local v = d.id and B.view(d.id)
	local hunt, n = v and v.kind == "k", 0
	for i = 1, #(d.id or "") do n = n + d.id:byte(i) end
	local flat = tall < size.wide * 0.86
	if flat then sheet(hunt and "smallhunt" or "small", n % 3 + 1) else sheet(hunt and "hunt" or "note", n % 6 + 1) end
	light()
	local from, wide = s.lies, size.wide
	s.tall = tall
	s:SetSize(wide, tall)
	s.x:ClearAllPoints() s.x:SetPoint("TOPRIGHT", s, "TOPRIGHT", hunt and -4 or -3, hunt and -16 or -4)
	local function lay(k) s.lies = from + (tall - from) * k s.paper:lay(wide, s.lies) end
	if new or abs(tall - from) < 2 then from = tall lay(1) else P.run(s.grow, 0.16, function(k) lay(1 - (1 - k) * (1 - k)) end) end
end

-- ---------------------------------------------------------------- coming and going
local function leave()
	if not s or not s:IsShown() or s.going then return end
	dropped()
	s.going = true
	NR.tips.leave()
	hear(false)
	if last and here and here[1] ~= UIParent then here = { UIParent, "BOTTOMLEFT", last[1], last[2] } pin() end      -- (its window is going: it lets go of it first)
	K.fade(s, s:GetAlpha() or 1, 0, P.moving() and 0.13 or 0, function()
		if not s.going then return end
		s.going = false
		s:Hide()
		s.says, s.sheet = "", false
		s.paper:SetTexture(nil)
	end)
end
function G.look()
	local d = not G.away and U.pay.slip() or nil
	if not d or not d.rows then return leave() end
	if not s then build() end
	local new = not s:IsShown() or s.going
	local z, f, dx = beside(d.kind)
	size = z
	if new then s.says, s.slide = "", 0 end
	local tall = draw(d)
	paper(d, tall, new)
	place(f, dx)
	if not new then return end
	local from = s.going and s:IsShown() and s:GetAlpha() or 0                  -- (it was leaving: it turns round from where it is, without a second hello)
	s.going = false
	s:Show()
	K.fade(s, from, 1, P.moving() and 0.18 or 0)
	if from == 0 then
		P.sound("page")
		P.run(s, 0.22, function(k) pin(16 * (1 - k) * (1 - k)) end)
	end
	C_Timer.After(0.6, NR.timed(again, "GuildHall slip"))                       -- (other addons put the game's windows in their own place a moment later)
end
local function fresh() G.away = false end
NR.on("TRADE_SHOW", fresh) NR.on("MAIL_SHOW", fresh) NR.on("GUILDBANKFRAME_OPENED", fresh)
NR.on("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", function(kind) if kind == 10 or kind == 17 then fresh() end end)
NR.onSkin(function() if s and s:IsShown() and not s.going then G.look() end end)
K.onRemeasure(function() if s and s:IsShown() and not s.going then G.look() end end)
U.pay.onSlip(G.look)
C_Timer.After(0, NR.timed(G.look, "GuildHall slip"))      -- this file may have been fetched for the very slip that waits
