-- Embertrace: pick a guide by hand. Every route that fits your faction, by level, with
-- the one you are on lit. Picking one points the arrow at its first step from wherever
-- you are; it holds until you reach that zone, then the zone you stand in decides again.
-- /ember guide opens it, /ember guide stv picks by name, /ember guide auto lets go.

local _, NR = ...
if NR.twin then return end
local G = NR.guide
local P = {}
NR.picker = P

local K, D, B = NR.kit, NR.dusk, NR.book
local floor, max, min = math.floor, math.max, math.min
local ROW_H = 24
local rows

-- { key, name, lo, hi } for the routes your faction can run, lowest level first.
function P.list()
	local side = (UnitFactionGroup("player") or ""):sub(1, 1)
	local _, race = UnitRace("player")
	race = (race or ""):lower()
	local out = {}
	for key, r in pairs(NR.routes) do
		if (r.faction == side or r.faction == "B" or side == "") and (not r.race or r.race == race) then
			local f = G.figures(r)
			out[#out + 1] = { key = key, name = r.name or key, lo = f.low or 0, hi = f.top or 0 }
		end
	end
	table.sort(out, function(a, b) if a.lo ~= b.lo then return a.lo < b.lo end return a.name < b.name end)
	return out
end

-- Picks route `key`, or with nil goes back to following your zone.
function P.set(key)
	local c = NakisRoadChar
	if key and not NR.routes[key] then return false end
	-- at 60 a guide gets a tab of its own beside your list, and the list is one click away
	if NR.sixty.view() then
		local T = NR.tabs
		if key then T.openZone(key) else T.select(1) end
		if (T.zone() or nil) ~= key then return false end      -- (no room for a tab: it said so)
		NR.say(key and ("Now following %s. The arrow points to the first step. Your level 60 list is the first tab on the card."):format(NR.routes[key].name or key) or "Back to your level 60 list.")
		if P.draw then P.draw() end
		return true
	end
	-- "Follow my zone" goes back to the guide you were on before, while it still suits you, as if you had never picked
	if not c.pick then c.before = c.route
	elseif not key then c.route = NR.road.suits(c.before, true) and c.before or nil end
	c.pick = key
	G.choose(true)
	if key then
		local r = NR.routes[key]
		NR.say(("Now following %s. The arrow points to the first step. Type /ember guide auto to follow your zone again."):format(r.name or key))
	else
		local r = NR.routes[c.route or ""]
		NR.say("Following your current zone again." .. (r and not P.there() and (" No guide here suits you, so you're on %s."):format(r.name) or ""))
	end
	if P.draw then P.draw() end
	return true
end

-- "stv", "stranglethorn", "desolace-horde": the route whose key or name starts with it,
-- or whose initials match (STV).
local ALIAS = { stv = "stranglethorn", ["1k"] = "thousand", tn = "thousand", hf = "hillsbrad", sos = "swamp", dwm = "dustwallow" }

function P.find(word)
	word = (word or ""):lower():gsub("[^%w]", "")
	word = ALIAS[word] or word
	if word == "" then return nil end
	for _, e in ipairs(P.list()) do
		local name = e.name:lower()
		local initials = name:gsub("(%w)%w*", "%1"):gsub("[^%w]", "")
		if e.key:lower():gsub("[^%w]", ""):sub(1, #word) == word
			or name:gsub("[^%w]", ""):sub(1, #word) == word
			or initials == word then
			return e.key
		end
	end
end

-- Which zone to pick: the
-- zones that pay best for your time now, the one you are in among them, best first. Each is
-- an entry of NR.road.zones with `first` on the top one. Empty when nothing is weighed yet.
P.TOP = 3
local function top60() return (UnitLevel("player") or 1) >= NR.sixty.cap() end
-- the guide on your card: none while it shows your level 60 list
local function current() return not NR.atSixty and NakisRoadChar.route or nil end
local fig = NR.big
-- the guide you are on is not always the land you stand in: a city has none, nor has another race's first valley
function P.there()
	local r = NR.routes and NR.routes[NakisRoadChar.route or ""]
	local map = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	return not (r and map) or r.zone == map
end
function P.best()
	local out, here = {}, nil
	if top60() then return out end      -- (no XP to weigh them by: the list below has them all)
	-- (copies: the road keeps its own balanced order, and nothing is written into it)
	for i, z in ipairs(NR.road and NR.road.zones and NR.road.zones(P.TOP) or {}) do
		local copy = { key = z.key, name = z.name, lo = z.lo, hi = z.hi, hour = z.hour, rate = z.rate, owed = z.owed, hand = z.hand, mins = z.mins, ready = z.ready, fit = z.fit, here = z.here, code = z.code, why = z.why, at = i }
		if z.here then here = copy else out[#out + 1] = copy end
	end
	if #out == 0 then return {} end
	-- keep Road.lua's balanced ranking for candidate zones; slot `here` ahead of any zone it outpays
	if here then
		local pos = #out + 1
		if (here.rate or 0) > 0 then
			for i, z in ipairs(out) do
				if here.rate > (z.rate or 0) then pos = i break end
			end
		end
		table.insert(out, pos, here)
	end
	out[1].first = true
	return out
end
function P.owes(z) return ("%d to hand in"):format(z.hand or 1) end
-- "about 31,000 XP an hour, 3 min there" (short: "31,000 XP an hour")
function P.pays(z, short)
	local bits = {}
	if z.hour then bits[#bits + 1] = short and (fig(z.hour) .. " XP an hour") or ("about %s XP an hour"):format(fig(z.hour)) end
	if z.here then bits[#bits + 1] = P.there() and (short and "here" or "you are here") or "you are on it"
	elseif z.mins and not short then bits[#bits + 1] = ("%d min there"):format(z.mins) end
	if #bits == 0 then return z.owed and P.owes(z) or "XP rate unknown" end
	return table.concat(bits, ", ")
end
-- the one chip that says where a guide stands for you now: { words, tone }
local function standing(z, first, lv, e, among)
	if not z then return (lv > e.hi + 1) and { "Below your level", "dim" } or (lv < e.lo - 2) and { "Above your level", "warn" } or { "Fits your level", "good" } end
	if z.here and z.fit == "low" then return { "Mostly below your level", "dim" } end
	if z.here and z.fit == "high" and not first then return { "Above your level", "warn" } end
	if first then return { "A good pick now", "good" } end
	if z.here then return { "Fits your level", "good" } end
	if z.code == "best" then return { "Best next zone", "dim" } end
	-- one of the best never carries a warning: among them, what sets it back is said plainly
	if among then return { z.code == "trip" and z.why or NR.road.WHY.less, "dim" } end
	return { z.why, z.code == "high" and "warn" or "dim" }
end

-- Plain-words breakdown for the detail pane: level fit, travel time, quests already in your
-- log, and XP/hr estimate. Uses Book.show's `lines` format so it fits and scrolls cleanly.
local function whyLines(z, e, lv, first)
	local lines = {}
	local ready, hand = 0, 0
	if NR.road and NR.road.ready then ready, hand = NR.road.ready(e.key) end
	if hand > 0 then lines[1] = { "handin", ("%d to hand in"):format(hand), "", "hand" } end
	if ready > 0 then lines[#lines + 1] = { "page", ("%d in your log"):format(ready), "", "dim" } end
	local fitCode = (z and z.fit) or (lv < e.lo and "high" or (lv > e.hi and "low" or "fit"))
	if fitCode == "fit" then
		lines[#lines + 1] = { "check", "Fits your level", "", "good" }
	elseif fitCode == "high" and first then      -- the best one never carries a warning (see standing)
		lines[#lines + 1] = { "dot", "A little above your level", "", "dim" }
	elseif fitCode == "high" then
		lines[#lines + 1] = { "warn", "Above your level", "", "warn" }
	else
		lines[#lines + 1] = { "dot", "Mostly below your level", "", "dim" }
	end
	if z and z.here then
		if P.there() then lines[#lines + 1] = { "pin", "Travel: here", "", "good" } end
	elseif z and z.mins then
		lines[#lines + 1] = { "journey", ("%d min to get there"):format(z.mins), "", "dim" }
	end
	if z and z.hour then
		lines[#lines + 1] = { "peak", ("about %s XP an hour"):format(fig(z.hour)), "", first and "accent" or "dim" }
	elseif z and (z.code == "done" or z.code == "shut" or z.code == "guess" and not top60()) and z.why then
		lines[#lines + 1] = { "dot", z.why, "", "dim" }
	end
	return lines
end

-- What the detail pane says about a guide (or about "follow my zone").
local looking   -- the key you clicked, or "auto"; the guide you are on until you click one
local function detail(e, lv)
	local c = NakisRoadChar
	if (not e or e.auto) and NR.sixty.view() then
		return {
			auto = true, paint = P.paint, scene = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player") or 0,
			title = "Level 60 list", sub = "What is left to do at the highest level.",
			chips = { NR.atSixty and { "On now", "good" } or nil },
			body = "Start any guide and it opens in a tab of its own on your card. Your list stays in the first tab.",
			primary = NR.atSixty and { label = "Your card shows it", off = true, lit = true } or { label = "Back to the list", fn = function() P.set(nil) end },
		}
	end
	if not e or e.auto then
		local on = NR.routes[c.route or ""]
		return {
			auto = true, paint = P.paint, scene = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player") or on and on.zone or 0,
			title = "Follow my zone", sub = "Open the guide for your current zone automatically.",
			chips = { not c.pick and { "On now", "good" } or nil },
			body = "Walk into a zone and its guide opens by itself. Once you've finished it, I'll show you where to go next and how to get there." .. (function()
				local z                      -- the same zone the list above puts first
				for _, b in ipairs(P.best()) do if not b.here then z = b break end end
				if not z then return "" end
				return ("\n\nNext up, %s%s."):format(z.name, z.hour and (": " .. P.pays(z)) or "")
			end)(),
			primary = c.pick and { label = "Follow my zone", fn = function() P.set(nil) end } or { label = "Already following your zone", off = true, lit = true },
		}
	end
	local r = NR.routes[e.key]
	local quests, seen, total = 0, {}, 0
	for _, st in ipairs(r.steps) do
		if st.q and not seen[st.q] then seen[st.q] = true quests = quests + 1 end
		if st.q and (st.k == "accept" or st.k == "turnin") then total = total + 1 end
	end
	local entry = NR.road and NR.road.entry(r)
	local on = current() == e.key
	-- the guide on your card counts as the Steps page does: what your pace leaves out is not left to do
	local mine = on and NR.guide.route == r and NR.guide.left or nil
	local left = mine or NR.road and NR.road.left(e.key) or 0
	local z = NR.road and NR.road.zone and NR.road.zone(e.key)
	local first, among = false, false
	for _, b in ipairs(P.best()) do if b.key == e.key then first, among = b.first or false, true end end
	local fit = standing(not top60() and z, first, lv, e, among)
	-- the two figures the choice turns on, where we can put a number on them
	local third, fourth = { tostring(#r.steps), "steps" }, { tostring(quests), "quests" }
	if z and (z.hour or z.owed or top60()) then
		if z.hour then third = { fig(z.hour), "XP an hour", first and "accent" or nil }
		elseif z.owed then third = { tostring(z.hand or 1), "to hand in", first and "accent" or nil } end
		if z.here then if P.there() then fourth = { "here", "travel", "good" } end
		elseif z.mins then fourth = { z.mins .. " min", "to get there" } end
	end
	local lines = not r.special and whyLines(z, e, lv, first) or nil
	local function map() if NR.journey and NR.journey.lookAt then NR.journey.lookAt(entry[1], entry[2], entry[3]) end end
	return {
		paint = P.paint, scene = r.zone or entry and entry[1] or 0,
		at = entry and { entry[1], entry[2], entry[3] } or nil, span = 70, map = r.zone, title = r.name or e.key,
		heroTip = "Open the zone on the Journey map, at this guide's first step.",
		sub = r.special and "Quest chain guide" or "Zone guide",
		chips = { fit, on and { "You are on it", "accent" } or nil },
		tiles = {
			{ e.lo == e.hi and tostring(e.lo) or (e.lo .. " to " .. e.hi), "levels" },
			{ tostring(left), "steps left" },
			third,
			fourth,
		},
		progress = mine and NR.window.roadDone(r) / math.max(1, #r.steps) or total > 0 and (total - left) / total or 0,
		head = lines and #lines > 0 and "Why this zone" or nil,
		lines = lines and #lines > 0 and lines or nil,
		body = on and "This is the guide on your card now." or (r.special and "Follow the arrow to the first quest. This guide stays open until you hand in the last one." or NR.sixty.view() and "It opens in a tab of its own on your card, and stays until you close it."
			or "Follow the arrow to the first step. Once you reach the zone, the guide switches back to automatic."),
		primary = on and { label = "Current guide", off = true, lit = true } or { label = "Start this guide", fn = function() P.set(e.key) end },
		second = entry and { label = "See it on the map", tip = "Open the zone on the Journey map, at this guide's first step.", fn = map } or nil,
	}
end

-- ---------------------------------------------------------------- the pane's own writing
-- A page that writes its pane itself hands the book s.paint: the shell (Book.lua B.show) draws the
-- picture, the name and the buttons, and s.paint(d, s, pen) writes the rest. The dungeons do too (Side.lua).

-- P.pen(frame): words and marks from a pool, laid where they are told from the frame's top left. What a
-- redraw no longer asks for is put away.
--   pen:start() ... pen:stop()
--   pen:words(role, text, ink, x, y, w, side, lines)   the middle of the first line at y; side "RIGHT" ends at x
--   pen:glyph(name, size, ink, x, y, alpha)            pen:stop_(kind, size, x, y): one of the route's marks
--   pen:flat(layer)                                    pen:hit(x, y, w, h, tip, more, fn)
local function makeWords(f, role)
	local t = K.text(f, role == "figure" and "numBig" or role)
	if role == "figure" then K.setFont(t, K.typeOf("numBig", NR.skin())[1], 23) end
	return t
end
local function makeGlyph(f, _, size) return K.glyph(f, "dot", size, "ARTWORK", 2) end
local function makeStop(f, _, size) return D.mark(f, "pick2", size, "ARTWORK", 2) end
local function makeFlat(f, layer) return K.flat(f, layer) end
local function makeHit(f)
	local h = CreateFrame("Button", nil, f)
	h:SetScript("OnEnter", function(self) if self.tip then K.tip(self, self.tip, self.more, "ANCHOR_LEFT") end end)
	h:SetScript("OnLeave", K.hideTip)
	h:SetScript("OnClick", NR.timed(function(self) if self.fn then self.fn() end end))
	return h
end
function P.pen(f)
	local pen, pool, used = {}, {}, {}
	local function take(kind, make, a, b)
		local l = pool[kind]
		if not l then l = {} pool[kind] = l end
		local n = (used[kind] or 0) + 1
		used[kind] = n
		local t = l[n]
		if not t then t = make(f, a, b) l[n] = t end
		t:ClearAllPoints()
		t:Show()
		return t
	end
	pen.take, pen.frame, pen.pool = take, f, pool
	function pen:start() for k in pairs(used) do used[k] = 0 end end
	function pen:stop() for k, l in pairs(pool) do for i = used[k] + 1, #l do l[i]:Hide() end end end
	function pen:words(role, text, c, x, y, w, side, lines)
		local t = take(role, makeWords, role)
		t:SetJustifyH(side or "LEFT")
		t:SetWordWrap((lines or 1) > 1)
		if t.SetMaxLines then t:SetMaxLines(lines or 1) end
		t:SetWidth(w or 0)
		t:SetAlpha(1)
		t:SetPoint(side == "RIGHT" and "TOPRIGHT" or side == "CENTER" and "TOP" or "TOPLEFT", f, "TOPLEFT", x, floor(K.lineH(t) / 2 + 0.5) - y)
		t:SetText(text or "")
		K.ink(t, c)
		return t
	end
	function pen:glyph(name, size, c, x, y, a)
		local t = take("glyph" .. size, makeGlyph, nil, size)
		K.setGlyph(t, name)
		K.paint(t, c, a)
		t:SetPoint("CENTER", f, "TOPLEFT", x, -y)
		return t
	end
	function pen:mark(kind, size, x, y, a)
		local t = take("mark" .. size, makeStop, nil, size)
		D.stop(t, kind, NR.skin(), size)
		t:SetAlpha(a or 1)
		t:SetPoint("CENTER", f, "TOPLEFT", x, -y)
		return t
	end
	function pen:flat(layer) return take(layer, makeFlat, layer) end
	function pen:hit(x, y, w, h, tip, more, fn)
		local t = take("hit", makeHit)
		t.tip, t.more, t.fn = tip or false, more, fn or false
		t:SetPoint("TOPLEFT", f, "TOPLEFT", x, -y)
		t:SetSize(w, h)
		return t
	end
	return pen
end

local shell, own, last = {}, nil, {}
local under = B.show
function B.show(s)
	local d = NakisRoadDetail
	local fn = s and s.paint
	if own then own:SetShown(fn and true or false) end
	if not (fn and d) then last.s = nil return under(s) end
	if not own then
		own = CreateFrame("Frame", nil, d)
		own:SetAllPoints()
		own:SetFrameLevel((d.over:GetFrameLevel() or 1) + 1)
		own.pen, own.sheet, own.bar = P.pen(own), false, false
	end
	-- (the rail asks for the pane again on every hover: the same thing at the same size stands as it is)
	local skin, off = NR.skin(), B.shown == s and d.off or 0
	if last.s == s and last.skin == skin and last.off == off and last.w == B.WIDTH and last.h == B.HEIGHT then return end
	last.s, last.skin, last.off, last.w, last.h = s, skin, off, B.WIDTH, B.HEIGHT
	d:SetWidth(B.DETAIL)
	for _, k in ipairs({ "title", "short", "scene", "sceneX", "sceneY", "at", "second" }) do shell[k] = s[k] end
	-- (a second button that has shorter words for a narrow pane wears them there)
	if s.second and s.second.short and B.DETAIL < 460 then
		shell.quiet = shell.quiet or {}
		shell.quiet.label, shell.quiet.tip, shell.second = s.second.short, s.second.tip, shell.quiet
	end
	-- a button there is nothing to press on is written as words (P.foot)
	shell.sub, shell.primary = " ", s.primary and not s.primary.off and s.primary or nil
	shell.hero = s.hero or P.hero()
	under(shell)
	B.shown = s
	-- the picture melts into the window's own ground, which is a hair lighter at its head
	d.scene:tint(P.ground(skin, 0.8))
	-- what only one kind of pane has (the dungeons' scroll sheet, a guide's bar) goes away first: its own writing shows it again
	if own.sheet then own.sheet:Hide() end
	if own.bar then own.bar:Hide() end
	own.pen:start()
	fn(d, s, own.pen)
	own.pen:stop()
end
-- The room of the pane: its width of words, its height, and how roomy it is (0 on the shortest book, 1 from 600 up).
function P.room()
	local h = B.HEIGHT
	return B.DETAIL - B.PANE_L - B.PANE_R, h, min(1, max(0, (h - 420) / 180))
end
-- The window's own ground, `k` of the way up from its foot (Book.lua lays it a hair lighter at its head).
function P.ground(skin) return skin.ground end
-- How tall its picture is: a short book keeps less of it, so the words under it have the room.
function P.hero()
	local _, _, t = P.room()
	return floor(86 + (B.HERO - 86) * t + 0.5)
end
-- Where a dead button would be: what it says, with the ring of the guide you are on when it is that.
function P.foot(s, pen, skin)
	local p = s.primary
	if not (p and p.off) then return end
	local lit, y = p.lit and P.room() > 240, B.HEIGHT - 48
	if lit then P.ring(pen, skin, B.PANE_L + 7, y) end
	pen:words("body", p.label, p.lit and skin.accent or skin.dim, B.PANE_L + (lit and 24 or 0), y)
end
-- a ring with its dot: the guide you are on
function P.ring(pen, skin, x, y)
	pen:glyph("ring", 16, skin.accent, x, y)
	pen:glyph("dot", 7, skin.accent, x, y)
end
-- The name over the foot of the picture: as big as it can be on one line, its middle at y.
function P.name(d, y, size, w)
	local f, fs = K.typeOf("page", NR.skin()), d.title
	K.setFont(fs, f[1], floor(f[2] * size / 30 + 0.5))
	if (fs:GetStringWidth() or 0) > w then K.shrink(fs, w, { "page", "big", "pane", "title", "head" }) end
	-- still too long: two lines, up over the picture, so the words under it keep their room
	local two = (fs:GetUnboundedStringWidth() or 0) > w
	fs:SetWordWrap(two)
	if two then y = y - 10 end
	fs:ClearAllPoints()
	fs:SetPoint("LEFT", d, "TOPLEFT", B.PANE_L, -y)
	fs:SetPoint("RIGHT", d, "TOPRIGHT", -B.PANE_R, -y)
end

local bar
local TONE = { good = "check", warn = "warn", accent = "ring" }
-- A guide's pane: what it is and how it stands, four big figures, how far you are, and why (or why not).
function P.paint(d, s, pen)
	local skin = NR.skin()
	local cw, h, t = P.room()
	local x0, R = B.PANE_L, B.PANE_L + cw
	local function L(a, b) return floor(a + (b - a) * t + 0.5) end
	local y = P.hero() - 10
	P.name(d, y, L(26, 34), cw)
	-- the kind of guide, and at the right how it stands for you
	y = y + L(25, 32)
	local sub = pen:words("small", s.sub, skin.sub, x0, y, s.auto and cw or nil, nil, s.auto and 2 or 1)
	local x, list = R, {}
	for i = 1, 2 do local c = s.chips[i] if c then list[#list + 1] = c end end
	local free = cw - (sub:GetStringWidth() or 0) - 14
	local want, marks, gap = 0, 20, 18
	for _, c in ipairs(list) do
		local w = pen:words("small", c[1], skin.text, 0, 0)
		c.w = math.ceil(w:GetStringWidth() or 60)
		want = want + c.w
		c.t = w
	end
	for _, c in ipairs(list) do if TONE[c[2]] then want = want + marks end end
	if want > cw then want, marks = want - 20 * #list, 0 end       -- too narrow for their marks: the words alone
	if #list > 1 then gap = min(18, max(6, cw - want)) want = want + gap end
	-- no room beside it: on a line of their own, from the left
	local below = want > free or s.auto
	if below and #list > 0 then
		y = y + (s.auto and math.ceil(sub:GetStringHeight() or 14) + 6 or 21)
		x = x0 + want
	end
	for i = #list, 1, -1 do
		local c = list[i]
		local tone = K.deepen(skin[c[2]] or skin.sub, skin.ground, 4.5)
		c.t:ClearAllPoints()
		c.t:SetPoint("LEFT", d, "TOPLEFT", x - c.w, -y)
		K.ink(c.t, tone)
		x = x - c.w
		local g = marks > 0 and TONE[c[2]]
		if g == "ring" then P.ring(pen, skin, x - 13, y) elseif g then pen:glyph(g, 14, tone, x - 13, y) end
		x = x - (g and marks or 0) - gap
	end
	-- the figures: what it pays first, where that is known
	local n = s.tiles and #s.tiles or 0
	if n > 0 then
		local order = s.tiles[3][2] ~= "steps" and { 3, 1, 2, 4 } or { 1, 2, 3, 4 }
		local across = cw < 300 and 2 or 4
		local step = across == 2 and floor(cw / 2) or min(92, floor((cw - 70) / 3))
		if cw > 420 then step = floor((cw - 40) / 4) end
		y = y + L(25, 45)
		for i, k in ipairs(order) do
			local it = s.tiles[k]
			local col, row = (i - 1) % across, floor((i - 1) / across)
			local tx, ty = x0 + col * step, y + row * L(43, 54)
			pen:words(cw < 300 and "numBig" or "figure", it[1], K.deepen(skin[it[3] or "text"] or skin.text, skin.ground, 4.5), tx, ty)
			pen:words("small", it[2], skin.sub, tx, ty + L(19, 25))
		end
		y = y + (across == 2 and L(43, 54) or 0) + L(19, 25)
	end
	if not bar then bar = D.bar(own, 3) own.bar = bar end
	bar:SetShown((s.progress or 0) > 0)
	if s.progress then
		y = y + L(18, 28)
		bar:ClearAllPoints()
		bar:SetPoint("LEFT", d, "TOPLEFT", x0, -y)
		bar:SetWidth(cw)
		bar:set(s.progress, skin)
	end
	-- why: the wheel moves it on a pane too short for all of it
	local foot = h - 30 - ((s.primary or s.second) and K.PRIMARY_H + L(4, 18) or 0)
	if s.lines then
		y = y + L(23, 40)
		pen:words("head", s.head, skin.text, x0, y, cw)
		y = y + L(24, 33)
		local step = L(22, 26)
		local fit = max(1, floor((foot - y + 9) / step) + 0)
		local off = max(0, min(d.off or 0, #s.lines - fit))
		d.off = off
		rawset(d, "more", off + fit < #s.lines or nil)
		for i = off + 1, min(#s.lines, off + fit) do
			local l = s.lines[i]
			local top = i == 1 and l[1] == "handin"
			pen:glyph(l[1], 16, skin[l[4]] or skin.dim, x0 + 8, y, top and 1 or 0.85)
			pen:words(top and "body" or "small", l[2], top and skin.text or skin.sub, x0 + 28, y, cw - 28)
			y = y + step
		end
		if #s.lines > fit then
			local tall = fit * step
			local th = pen:flat("ARTWORK")
			th:SetSize(3, tall * fit / #s.lines)
			th:SetPoint("TOP", own, "TOPLEFT", R + 12, -(y - tall - step / 2 + tall * off / #s.lines))
			K.paint(th, skin.warm, 0.4)
		end
		y = y - step
	end
	if s.body then
		y = y + L(26, 45)
		local b = pen:words("small", s.body, skin.sub, x0, y, min(cw, 420), nil, 9)
		-- a quiet aside: where it would run under the button, it is left out
		if y - 8 + (b:GetStringHeight() or 0) > foot then b:Hide() end
	end
	P.foot(s, pen, skin)
end

-- ---------------------------------------------------------------- the page
local lit           -- the one row lit for it: the row you clicked, of the two a best zone has
local lookTop       -- true: you clicked it among the best; false: in the list by level; nil: nothing clicked yet
local W, X1, XW, COLS = 430, 182, 194, true     -- the words' width; where the levels' axis starts, and how wide it is
local page_, axis
P.tops = {}         -- the rows of the best zones

-- The picked row: the route's light washing in from the page's edge and away to the right.
local function wash(r, skin, on, hot)
	local a = on and (skin.light and 0.24 or 0.19) or hot and 0.07 or 0
	D.fade(r.w1, "HORIZONTAL", skin.accent, 0, skin.accent, a)
	D.fade(r.w2, "HORIZONTAL", skin.accent, a, skin.accent, 0)
	r.w1:SetShown(a > 0) r.w2:SetShown(a > 0)
end
-- P.washing(row, isOn): gives a row that light, for as long as isOn(row) or the mouse is on it; row:wash() paints it.
function P.washing(r, isOn)
	r.hot = false
	r.w1, r.w2 = K.flat(r, "BACKGROUND"), K.flat(r, "BACKGROUND")
	r.w1:SetPoint("TOPLEFT") r.w1:SetPoint("BOTTOMRIGHT", r, "BOTTOMLEFT", B.PAD, 0)
	r.w2:SetPoint("TOPLEFT", B.PAD, 0) r.w2:SetPoint("BOTTOMRIGHT")
	function r:wash() wash(self, NR.skin(), isOn(self), self.hot) end
	r:SetScript("OnEnter", function(self) self.hot = true self:wash() end)
	r:SetScript("OnLeave", function(self) self.hot = false self:wash() end)
end
local function isLit(r) return r.item == lit end
local function rowOf(r)
	r.key = false
	P.washing(r, isLit)
	r.text = K.text(r, "body")
	r.text:SetPoint("LEFT", B.PAD, 0)
	r.text:SetWordWrap(false)
	r.lv = K.text(r, "small", "OVERLAY", "RIGHT")
	r.lv:SetWordWrap(false)
	r:SetScript("OnClick", NR.timed(function(self)
		looking = self.key
		lookTop = self.item and self.item.top and true or false
		B.redraw()
	end))
end

-- One of the zones that pay best for your time now.
local function paintTop(r, e, y, tall)
	local skin, z = NR.skin(), e.top
	r.item, r.key = e, e.key
	r:SetPoint("TOPLEFT", 0, -y)
	r:SetSize(W + B.PAD + 6, tall)
	local c = z.first and skin.accent or skin.text
	local far = z.here and (P.there() and "you are here" or "you are on it") or z.mins and z.mins .. " min" or ""
	r.text:SetWidth(COLS and W - 190 or W - 76)
	r.text:SetText((COLS or not z.here) and e.name or e.name .. NR.hex(skin.dim) .. (P.there() and "  here|r" or "  you are on it|r"))
	if (r.text:GetStringWidth() or 0) > (r.text:GetWidth() or 1e9) then r.text:SetText(e.name) end      -- (the name before the word beside it)
	r.lv:ClearAllPoints()
	r.lv:SetPoint("RIGHT", r, "LEFT", B.PAD + W - (COLS and 104 or 0), 0)
	r.lv:SetText(z.hour and fig(z.hour) or z.owed and P.owes(z) or not (z.here or z.mins) and P.pays(z) or "")
	r.far:SetPoint("RIGHT", r, "LEFT", B.PAD + W, 0)
	r.far:SetText(COLS and far or "")
	K.ink(r.text, c)
	K.ink(r.lv, z.first and c or skin.sub) K.ink(r.far, z.first and c or skin.sub)
	r.glow:SetShown(z.first and true or false) r.gem:SetShown(z.first and true or false)
	K.paint(r.glow, skin.accent, skin.light and 0.5 or 0.8) K.paint(r.gem, skin.light and skin.accent or skin.lit)
	r:wash()
	r:Show()
end
local function makeTop(i)
	local r = CreateFrame("Button", nil, page_)
	rowOf(r)
	r.far = K.text(r, "small", "OVERLAY", "RIGHT")
	-- the best of them all is the next place to go: the route's diamond, lit
	r.glow = r:CreateTexture(nil, "ARTWORK", nil, 1)
	r.glow:SetTexture(D.ART .. "glow")
	r.glow:SetSize(32, 32)
	r.gem = D.mark(r, "gem", 14, "ARTWORK", 2)
	r.gem:SetPoint("CENTER", r, "LEFT", 12, 0)
	r.glow:SetPoint("CENTER", r.gem, "CENTER")
	P.tops[i] = r
	return r
end

local function at(lv) return XW * (min(60, max(1, lv)) - 1) / 59 end
-- One guide by its levels: a bar on the axis, dim where it does not fit you, burning brighter past your level.
local function paintRow(r, e)
	local skin, lv = NR.skin(), UnitLevel("player") or 0
	r.key = e.key
	local on = current() == e.key
	local fits = lv >= e.lo - 2 and lv <= e.hi + 1
	r.text:SetWidth(XW > 0 and X1 - B.PAD - 6 or W - 66)
	r.text:SetText(e.name)
	K.ink(r.text, on and skin.title or fits and skin.text or skin.dim)
	r.lv:ClearAllPoints()
	r.lv:SetPoint("RIGHT", r, "LEFT", B.PAD + W, 0)
	r.lv:SetText(e.lo == e.hi and tostring(e.lo) or (e.lo .. " to " .. e.hi))
	K.ink(r.lv, fits and skin.sub or skin.dim)
	local show = XW > 0
	r.track:SetShown(show)
	for i = 1, 4 do r.bar[i]:SetShown(show) end
	if show then
		r.track:SetPoint("LEFT", r, "LEFT", X1, 0)
		r.track:SetWidth(XW)
		K.paint(r.track, skin.line, skin.light and 0.16 or 0.08)
		-- its two round ends and, between them, the stretch behind you and the one ahead
		local a, b = floor(X1 + at(e.lo) + 0.5), floor(X1 + at(e.hi) + 0.5)
		b = max(b, a + 6)
		local mid = max(a + 3, min(b - 3, floor(X1 + at(lv) + 0.5)))
		local c1, c2, c3, c4 = skin.dim, skin.dim, skin.dim, skin.dim
		local k = skin.light and 0.45 or 0.6
		if fits then
			c1, c2, c3, c4, k = D.mix(skin.deep, skin.accent, 0.15), D.mix(skin.deep, skin.accent, 0.6), skin.accent, D.mix(skin.accent, skin.warm, skin.light and 0 or 0.7), e.hi < lv and 0.7 or 1
		end
		local t = r.bar
		t[1]:SetPoint("LEFT", r, "LEFT", a, 0) K.paint(t[1], lv <= e.lo and c3 or c1, k)
		t[2]:SetPoint("LEFT", r, "LEFT", a + 3, 0) t[2]:SetWidth(max(0.1, mid - a - 3))
		t[3]:SetPoint("LEFT", r, "LEFT", mid, 0) t[3]:SetWidth(max(0.1, b - 3 - mid))
		t[4]:SetPoint("LEFT", r, "LEFT", b - 3, 0) K.paint(t[4], lv >= e.hi and c2 or c4, k)
		D.fade(t[2], "HORIZONTAL", c1, k, c2, k) D.fade(t[3], "HORIZONTAL", c3, k, c4, k)
		t[2]:SetShown(mid > a + 3) t[3]:SetShown(mid < b - 3)
	end
	if on then          -- the guide you are on: a ring where you stand on it
		axis.knob:Show()
		axis.knob:ClearAllPoints()
		axis.knob:SetPoint("CENTER", r, "LEFT", show and floor(X1 + at(lv) + 0.5) or 12, 0)
	end
	r:wash()
end
local function makeRow(r)
	rowOf(r)
	r.track = K.flat(r, "BACKGROUND", 2)
	K.thin(r.track, "h", 1)
	r.bar = {}
	for i = 1, 4 do
		local t = r:CreateTexture(nil, "BORDER")
		t:SetTexture((i == 1 or i == 4) and D.ART .. "barflat" or K.WHITE)
		t:SetSize(3, 6)
		r.bar[i] = t
	end
	r.bar[1]:SetTexCoord(0, 0.125, 0, 1) r.bar[4]:SetTexCoord(0.875, 1, 0, 1)
end

-- "You are level 33": a line of light down through every bar, and the axis' own figures.
local function paintAxis()
	local skin, lv = NR.skin(), UnitLevel("player") or 0
	local x, tall = floor(X1 + at(lv) + 0.5), rows.tall
	axis.you:SetText(("You are level %d"):format(lv))
	K.ink(axis.you, skin.light and skin.head or skin.text)
	for i, t in ipairs(axis.nums) do
		local v = i == 1 and 1 or (i - 1) * 10
		t:SetPoint("CENTER", page_, "TOPLEFT", X1 + floor(at(v) + 0.5), -axis.y)
		K.ink(t, skin.dim)
		-- a figure your own line would cross steps aside for it
		t:SetShown(XW >= 150 and math.abs(at(v) - at(lv)) > 9)
	end
	axis.you:ClearAllPoints()
	axis.you:SetShown(XW > 0)
	local half = math.ceil((axis.you:GetStringWidth() or 100) / 2)
	axis.you:SetPoint("CENTER", page_, "TOPLEFT", min(x, B.PAD + W - half), -axis.yy)
	local top, foot = axis.yy + 11, axis.top + min(tall, #rows.items * ROW_H) + 2
	-- a bright core and the glow round it, each fading in at its head and out at its foot
	local ends = min(44, floor((foot - top) / 4))
	for i, t in ipairs(axis.line) do
		local part, core = (i - 1) % 3, i < 4
		t:SetShown(XW > 0)
		t:SetPoint("TOP", page_, "TOPLEFT", x, -(part == 0 and top or part == 1 and top + ends or foot - ends))
		t:SetHeight(part == 1 and max(1, foot - top - 2 * ends) or ends)
		local c, k = core and skin.lit or skin.accent, core and 1 or skin.light and 0.3 or 0.42
		if core and skin.light then c = skin.accent end
		D.fade(t, "VERTICAL", c, part == 2 and 0 or k, c, part == 0 and (core and 0.5 or 0) or k)
	end
	K.paint(axis.edge, skin.lit) K.paint(axis.heart, skin.deep) K.paint(axis.glow, skin.accent, skin.light and 0.4 or 0.75)
end

-- The switch at the top: on while the guide follows the zone you stand in.
local function paintAuto(b, skin)
	skin = skin or NR.skin()
	local on, hot_ = not NR.sixty.guide and (NR.atSixty or not NakisRoadChar.pick), b.hot
	D.fade(b.track, "HORIZONTAL", on and skin.deep or skin.line, on and 0.1 or 0.04, on and skin.btn or skin.line, on and 0.95 or 0.04)
	K.paint(b.edge, on and skin.accent or skin.sub, on and (hot_ and 0.8 or 0.55) or hot_ and 0.65 or 0.4)
	K.paint(b.knob, on and skin.lit or skin.dim)
	K.paint(b.lamp, skin.accent, on and 0.55 or 0)
	b.knob:ClearAllPoints()
	b.knob:SetPoint("CENTER", b.track, on and "RIGHT" or "LEFT", on and -8 or 8, 0)
	K.ink(b.t, (hot_ or lit == P.AUTO) and skin.text or skin.soft)
end

local items, bests = {}, {}
local function place(page, n)
	local h = B.HEIGHT
	local t = min(1, max(0, (h - 420) / 180))
	local function L(a, b) return floor(a + (b - a) * t + 0.5) end
	local y, skin = L(100, 104), NR.skin()
	page.best:SetShown(n > 0) page.c1:SetShown(n > 0) page.c2:SetShown(n > 0 and COLS)
	if n > 0 then
		page.best:SetPoint("LEFT", page, "TOPLEFT", B.PAD, -(y + 14))
		page.c1:SetPoint("RIGHT", page, "TOPLEFT", B.PAD + W - (COLS and 104 or 0), -(y + 16))
		page.c2:SetPoint("RIGHT", page, "TOPLEFT", B.PAD + W, -(y + 16))
		y = y + L(26, 31)
		local tall = L(24, 28)
		for i = 1, n do paintTop(P.tops[i] or makeTop(i), bests[i], y, tall) y = y + tall end
		y = y + L(8, 15)
	end
	for i = n + 1, #P.tops do P.tops[i].item = false P.tops[i]:Hide() end
	page.every:SetPoint("LEFT", page, "TOPLEFT", B.PAD, -(y + 14))
	-- your level is written over the line where the heading leaves the room, else on the line under it
	local clear = X1 + at(UnitLevel("player") or 1) - 62 > B.PAD + (page.every:GetStringWidth() or 170) + 8
	axis.yy = y + (clear and 16 or 38)
	axis.y = y + (clear and L(40, 45) or 60)
	axis.top = XW > 0 and y + (clear and L(52, 59) or (XW >= 150 and 74 or 52)) or y + 30
	K.ink(page.best, skin.text) K.ink(page.every, skin.text)
	K.ink(page.c1, skin.dim) K.ink(page.c2, skin.dim)
	rows:ClearAllPoints()
	rows:SetPoint("TOPLEFT", 0, -axis.top)
	rows:SetWidth(W + B.PAD + 18)
	rows.tall = max(ROW_H, floor((h - axis.top - L(12, 28)) / ROW_H) * ROW_H)
	rows:SetHeight(rows.tall)
end

local function draw(page)
	page.skin = NR.skin()
	local list = P.list()
	local c = NakisRoadChar
	page.note:SetText(NR.atSixty and "Your card shows your level 60 list. Click a guide to look at it."
		or NR.sixty.guide and "This guide has its own tab on your card. Your level 60 list is the first tab."
		or c.pick and "You picked this guide. It switches back to automatic when you reach the zone."
		or P.there() and "Following the zone you're in. Click a guide to look at it."
		or c.route and NR.routes[c.route] and ("No guide of this zone suits you, so you're on %s. Click a guide to look at it."):format(NR.routes[c.route].name)
		or "Click a guide to look at it.")
	local shown = P.AUTO
	local want = looking or current()
	for k = #items, 1, -1 do items[k] = nil end
	-- which zone to pick: the ones that pay best for your time now, above the whole list
	local best = P.best()
	for k = #bests, #best + 1, -1 do bests[k] = nil end
	for k, z in ipairs(best) do bests[k] = { key = z.key, name = z.name, lo = z.lo, hi = z.hi, top = z } end
	for _, e in ipairs(list) do
		items[#items + 1] = e
		if e.key == want then shown = e end
	end
	lit = shown
	if lookTop ~= false and shown.key then      -- its row among the best, unless you clicked it in the list
		for _, e in ipairs(bests) do if e.key == shown.key then lit = e break end end
	end
	B.show(detail(shown, UnitLevel("player") or 0))
	place(page, #bests)
	paintAuto(page.auto)
	if P.wantSee then              -- just opened: the guide you are on is in view
		P.wantSee = nil
		rows.offset = NR.atSixty and max(0, #items - rows:visible()) or 0      -- (at 60 the ones at your level)
		for k, e in ipairs(items) do if e.key == current() then rows.offset = max(0, k - rows:visible() + 1) end end
	end
	rows:set(items)
	paintAxis()
end
P.AUTO = { auto = true }

local function build(page)
	if not next(NR.routes) and NR.gone("NakisEmber_Routes") then rawset(page, "bad", "files") return end      -- (no guides: the book says why)
	page_ = page
	rows = K.list(page, ROW_H, makeRow, paintRow)
	P.rows = rows
	local list = rows.draw
	function rows:draw() axis.knob:Hide() list(self) end
	page.best = K.text(page, "head")
	page.best:SetText("Good for you now")
	page.every = K.text(page, "head")
	page.every:SetText("Every guide, by level")
	page.c1 = K.text(page, "tiny", "OVERLAY", "RIGHT")
	page.c2 = K.text(page, "tiny", "OVERLAY", "RIGHT")
	page.c2:SetText("to get there")
	-- "Follow my zone", as the switches in Settings are drawn; it says more in the pane
	local b = K.switch(page, "Follow my zone", "", "Open the guide for your current zone automatically.")
	page.auto = b
	P.auto = b
	b.item, b.style = P.AUTO, paintAuto
	b:SetScript("OnClick", NR.timed(function()
		looking, lookTop = "auto", nil
		if NR.sixty.guide or NakisRoadChar.pick and not NR.atSixty then P.set(nil) else B.redraw() end
	end))
	b.t:ClearAllPoints() b.track:ClearAllPoints()
	b.track:SetPoint("RIGHT")
	b.t:SetPoint("RIGHT", b.track, "LEFT", -10, 0)
	-- over the rows: the line at your level, and the ring on the guide you are on
	axis = CreateFrame("Frame", nil, page)
	axis:SetAllPoints()
	axis:SetFrameLevel((rows:GetFrameLevel() or 1) + 6)
	axis.you = K.text(axis, "bold")
	axis.nums, axis.line = {}, {}
	for i = 1, 7 do
		axis.nums[i] = K.text(axis, "tiny", "OVERLAY", "CENTER")
		axis.nums[i]:SetText(i == 1 and "1" or tostring((i - 1) * 10))
	end
	for i = 1, 6 do
		local t = K.flat(axis, i < 4 and "BORDER" or "BACKGROUND")
		if i < 4 then K.thin(t, "w", 2) else
			t:SetTexture(D.ART .. "glow")
			t:SetTexCoord(0, 1, 0.5, 0.501)
			t:SetWidth(56)
		end
		axis.line[i] = t
	end
	local k = CreateFrame("Frame", nil, axis)
	k:SetSize(14, 14)
	axis.knob = k
	axis.glow = k:CreateTexture(nil, "BACKGROUND")
	axis.glow:SetTexture(D.ART .. "glow")
	axis.glow:SetSize(38, 38)
	axis.edge, axis.heart = D.mark(k, "bead", 15, "ARTWORK", 1), D.mark(k, "bead", 9, "ARTWORK", 2)
	for _, t in ipairs({ axis.glow, axis.edge, axis.heart }) do t:SetPoint("CENTER") end
end

local function layout(page, w)
	W = w - B.INK_L - B.INK_R
	COLS = W >= 380
	local name = 158 + floor(max(0, W - 430) * 0.15)
	X1 = B.PAD + name
	XW = W - name - (COLS and 78 or 62)
	if XW < 44 then XW = 0 end
	page.c1:SetText(COLS and "about XP an hour" or "XP an hour")
	page.auto.t:SetText(NR.sixty.view() and "Level 60 list" or "Follow my zone")
	page.auto.tipText = not NR.sixty.view() and "I open the guide for the zone you're in, or the best one for your level if you've outgrown it. Pick a guide yourself and I follow that one instead." or nil
	page.auto:SetSize(math.ceil(page.auto.t:GetStringWidth() or 100) + 42, 22)
	page.auto:SetPoint("RIGHT", page, "TOPLEFT", B.PAD + W, -46)
end

B.add("guides", { folder = "NakisEmber_Routes", label = "Guides", glyph = "guides", title = "Guides", name = "NakisRoadPicker", build = build, draw = draw, detail = true, layout = layout,
	style = function(p, skin) if p.skin ~= skin and B.isOpen("guides") then B.redraw() end end,
	opened = function() looking, lookTop = nil, nil P.wantSee = true end })
function P.toggle() NR.book.toggle("guides") end
function P.draw() NR.book.redraw() end

-- /ember guide [name | auto]
local older = SlashCmdList.NAKISROAD
SlashCmdList.NAKISROAD = function(msg)
	local cmd, rest = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
	cmd = (cmd or ""):lower()
	if cmd == "guide" or cmd == "guides" or cmd == "route" or cmd == "zone" then
		rest = (rest or ""):lower()
		if rest == "" then P.toggle()
		elseif rest == "auto" or rest == "off" then P.set(nil)
		else
			local key = P.find(rest)
			if key then P.set(key) else NR.say("no guide called " .. rest .. ". /ember guide lists them.") end
		end
	elseif older then older(msg) end
end
