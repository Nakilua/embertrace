-- Embertrace Pages (loaded on demand): three of the four parts of the Professions page (ProfBook.lua has the fourth).
--   Your crafts  a dial of all 300 points with you on it, what you are making in its middle, and what is next
--   Shopping     everything still missing for this step, for the next training or all the way, by where you get it
--   Recipes      every recipe of the profession, what colour it is for you, and where to learn it
-- Worked out when you look and when your bags or skill change while you look; never otherwise. The dial's lights
-- come on by the game's own animations: no script runs.

local NR = _G.EmbertracePagesHost
if not NR or not NR.profBook or not NR.profBook.parts then return end
local K, D, B, P, Q, GA = NR.kit, NR.dusk, NR.book, NR.prof, NR.profBook, NR.gathering
local mix, tint, put, putRight = D.mix, Q.tint, Q.put, Q.putRight
local L, R_ = B.INK_L, B.INK_R
local C, S, V = {}, { rows = {}, heads = {} }, { rows = {} }       -- your crafts, shopping, recipes
Q.craft, Q.shop, Q.book = C, S, V
local NIGHT, DAY = { 0.6, 0.52, 0.66 }, { 0.86, 0.76, 0.84 }

local function level() return UnitLevel and UnitLevel("player") or 60 end
local function plural(n, one, many) return ("%d %s"):format(n, n == 1 and one or many or one .. "s") end
local function tile(f) return NR.rewards.tile(f) end
-- money in the words people use: 17g, 3g 20s, 45s
local function coins(c)
	c = math.floor(math.abs(c) + 0.5)
	if c >= 1000 then c = math.floor(c / 100 + 0.5) * 100 end
	local g, v, k = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
	if g >= 20 or g > 0 and v == 0 then return ("%dg"):format(g + (v >= 50 and 1 or 0)) end
	if g > 0 then return ("%dg %ds"):format(g, v) end
	return v > 0 and k > 0 and v < 10 and ("%ds %dc"):format(v, k) or v > 0 and v .. "s" or k .. "c"
end
Q.coins = coins
local function moving() return NR.rewards and NR.rewards.moving() end
-- words on one line, a touch smaller where they would not fit
local function line(fs, words, room, ...) fs:SetText(words or "") Q.fit(fs, room, { ... }) end

-- ---------------------------------------------------------------- what is known about a recipe
local COLOUR = { orange = { 1, 0.5, 0.25 }, yellow = { 1, 0.86, 0.2 }, green = { 0.35, 0.78, 0.35 }, grey = { 0.56, 0.55, 0.53 } }
local function colourOf(r, rank)
	if rank >= 300 then return "grey" end          -- (nothing gives a point at the top)
	if rank < r[4] then return "orange" elseif rank < r[5] then return "yellow" elseif rank < r[6] then return "green" end
	return "grey"
end
Q.colourOf = colourOf
local function hue(skin, key) return K.deepen(COLOUR[key], skin.ground, 4) end
local GOLD = { 0.74, 0.47, 0 }          -- (yellow deepened for paper turns olive, too near the green)
local function dotHue(skin, key) return skin.light and key == "yellow" and GOLD or K.deepen(COLOUR[key], skin.ground, 2.2) end          -- (a dot may keep more of its colour than words)

-- What selling one craft brings over what its parts cost, at the auction house: nil when a price is missing.
local function profit(plan, r)
	local F, item = NR.farm, r[8]
	local value = item and F and F.worth and F.worth(item)
	if not value then return nil end
	local spend = 0
	for _, m in ipairs(r[9]) do
		local at = P.price(m[1])
		if not at then return nil end
		spend = spend + at * m[2]
	end
	return value * math.max(1, r[11] or 1) - spend
end
Q.profit = profit

-- The one thing of yours most worth making: a piece you would wear, else the craft that earns most. Looked up once
-- for a skill and level, and again when you change what you wear or a minute has gone.
local worth, worthKey, worthAt = nil, nil, 0
function Q.worth(p)
	local key = p.id .. ":" .. p.rank .. ":" .. level()
	local now = GetTime and GetTime() or 0
	if key == worthKey and now - worthAt < 60 then return worth end
	local U, plan = NR.gear, p.plan
	local instant = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
	local best, gain, earn, much = nil, 0, nil, 0
	for spell, r in pairs(plan.recipes) do
		local mine = P.known(p.id, spell)
		if r[8] and r[2] <= p.rank and (mine or r[7]) then
			local slot = instant and select(4, instant(r[8]))
			if slot and slot ~= "" and slot ~= "INVTYPE_BAG" and U and U.compare then
				local ok, c = pcall(U.compare, "item:" .. r[8])
				local up = ok and c and not c.later and not c.cannot and (c.delta or 0) > 0 and (c.overall or c.pct or 0) or 0
				if up > gain or up == gain and best and up > 0 and spell < best.spell then best, gain = { kind = "wear", spell = spell, r = r, c = c, known = mine }, up end
			end
			if mine and not P.onCooldown(r[1]) and Q.priced() then
				local m = profit(plan, r)
				if m and m > much then earn, much = { kind = "sell", spell = spell, r = r, money = m, known = true }, m end
			end
		end
	end
	worth, worthKey, worthAt = best or earn, key, now
	return worth
end
NR.on("PLAYER_EQUIPMENT_CHANGED", function() worthKey = nil end)

-- ---------------------------------------------------------------- your crafts: the dial, and the one thing to do
-- where each craft's picture is taken: a forge, a loom, a campfire
local SCENE = { [185] = "campfire", [182] = "gather", [164] = 1427, [202] = 1446, [171] = 1435, [165] = 1444, [333] = 1452, [129] = 1417, [186] = 1418, [393] = 1413, [356] = 1434, [197] = 1440 }
local TICKS, STEP = 60, 5
local SPAN, SINK = 300, 0.87          -- open at the foot: it starts low on the left and ends low on the right
local function around(skill) local a = math.rad((skill / 300 - 0.5) * SPAN) return math.sin(a), math.cos(a) end

local function buildCraft(page)
	local f = CreateFrame("Frame", nil, page)
	C.f = f
	f:SetAllPoints()
	f:SetFrameLevel((page:GetFrameLevel() or 1) + 1)
	C.all = {}                          -- (its picture lies on the page itself, under the title and your professions)
	local function pic(sub, tex, add)
		local t = page:CreateTexture(nil, "BACKGROUND", nil, sub)
		C.all[#C.all + 1] = t
		if tex then t:SetTexture(tex) end
		if add then t:SetBlendMode("ADD") end
		return t
	end
	local glow, lamp = D.ART .. "glow", D.ART .. "lamp"
	C.pic, C.side = pic(-8), pic(-7, D.ART .. "side")
	D.round(page, C.pic, B.RADIUS, "top")
	C.top, C.foot = pic(-6, K.WHITE), pic(-6, K.WHITE)
	C.dark, C.dusk, C.fire = pic(-5, glow), pic(-5, glow), pic(-4, glow, true)
	-- the words at its left
	C.eyebrow, C.num, C.of = K.text(f, "body"), K.text(f, "clock"), K.text(f, "title")
	C.todo, C.say = K.text(f, "big"), K.text(f, "body")          -- the one thing to do now, and a line about it
	for _, k in ipairs({ "eyebrow", "num", "of", "todo" }) do C[k]:SetWordWrap(false) end
	C.act = false
	C.go = K.primary(f, 200, function() if C.act then C.act() end end)
	C.parts = {}
	-- the dial
	C.ticks, C.stops = {}, {}
	for i = 1, TICKS do
		local t = D.mark(f, "gem", 8, "ARTWORK", 1)
		t.skill, t.stop = i * STEP, false
		t.lights = K.arrive(t, 0.22, 0, i * 0.011)
		C.ticks[i] = t
		if t.skill % 75 == 0 then
			t.stop, t.heart = D.mark(f, "goal", 22, "ARTWORK", 2), D.mark(f, "gem", 9, "ARTWORK", 3)
			t.words = K.text(f, "small", "OVERLAY", "CENTER")
			t.words:SetWordWrap(false)
			t.heart:SetPoint("CENTER", t.stop, "CENTER", 0, 0)
			C.stops[#C.stops + 1] = t
		end
	end
	C.mist = pic(-4, glow)          -- behind the figures at its right, where the picture is busiest
	C.halo = f:CreateTexture(nil, "ARTWORK", nil, 4)
	C.halo:SetTexture(glow)
	C.bead = D.mark(f, "bead", 13, "ARTWORK", 5)
	C.halo:SetPoint("CENTER", C.bead, "CENTER", 0, 0)
	C.you = K.text(f, "bold", "OVERLAY", "CENTER")
	C.you:SetWordWrap(false)
	local item = CreateFrame("Button", nil, f)
	C.item = item
	item.what, item.go, item.tip = false, false, false
	item.icon = D.icon(item, 64)
	item.icon:SetPoint("TOP")
	item.n, item.say = K.text(item, "numBig", "OVERLAY", "CENTER"), K.text(item, "small", "OVERLAY", "CENTER")
	item.n:SetPoint("TOP", item.icon, "BOTTOM", 0, -7) item.say:SetPoint("TOP", item.n, "BOTTOM", 0, -1)
	item:SetScript("OnClick", NR.timed(function(self) if self.go then self.go() end end))
	item:SetScript("OnEnter", function(self) if self.what then NR.tips.item(self, function(b) return b.what end, nil, "ANCHOR_RIGHT") elseif self.tip then K.tip(self, self.tip) end end)
	item:SetScript("OnLeave", K.hideTip)
	C.breath = K.anim(C.fire, function(g)
		g:SetLooping("BOUNCE")
		local a = g:CreateAnimation("Alpha")
		a:SetFromAlpha(1) a:SetToAlpha(0.6) a:SetDuration(K.BREATH / 2) a:SetSmoothing("IN_OUT")
	end)
	-- the dock: what comes after that
	C.head = K.text(f, "title")
	C.tiles = {}
	for i = 1, 4 do
		local t = tile(CreateFrame("Button", nil, f))
		t.icon = D.icon(t, 30)
		t.icon:SetPoint("TOPLEFT", 14, -13)
		t.mark = K.glyph(t, "peak", 21, "ARTWORK")
		t.mark:SetPoint("CENTER", t.icon, "CENTER", 0, 0)
		t.label, t.name, t.sub = K.text(t, "small"), K.text(t, "body"), K.text(t, "small")
		for _, k in ipairs({ "label", "name", "sub" }) do t[k]:SetWordWrap(false) end
		t.hot, t.go, t.tip, t.how = false, false, false, false
		t:SetScript("OnClick", NR.timed(function(self) if self.go then self.go() end end))
		t:SetScript("OnEnter", function(self) self.hot = self.go and true or false self:dress(NR.skin(), self.hot and "hot" or self.how) if self.tip then K.tip(self, self.name.full or "", self.tip) end end)
		t:SetScript("OnLeave", function(self) self.hot = false self:dress(NR.skin(), self.how) K.hideTip() end)
		C.tiles[i] = t
	end
	f:SetScript("OnHide", function() if C.breath then C.breath:Stop() end C.lit = nil end)
end

-- The parts of the step you're on, under the words at the left: what it is, how many you have of how many. The ones still
-- missing go first where there is no room for all.
local function partLine(i)
	local r = C.parts[i]
	if r then return r end
	r = CreateFrame("Button", nil, C.f)
	r.part, r.go, r.over = false, false, false
	r.icon = D.icon(r, 16)
	r.icon:SetPoint("LEFT")
	r.name, r.n, r.bank = K.text(r, "small"), K.text(r, "small", "ARTWORK", "RIGHT"), K.text(r, "small")
	for _, k in ipairs({ "name", "n", "bank" }) do r[k]:SetWordWrap(false) end
	r.name:SetPoint("LEFT", 24, 0) r.n:SetPoint("RIGHT") r.bank:SetPoint("LEFT", r, "RIGHT", 12, 0)
	r:SetScript("OnClick", NR.timed(function(self) if self.go then self.go() end end))
	r:SetScript("OnEnter", function(self) K.ink(self.name, NR.skin().lit) if self.part then NR.tips.item(self, function(b) return b.part end, function(b) b.line("Click to see everywhere you can get it", "hint") end, "ANCHOR_RIGHT") else K.tip(self, "Click to see every material.") end end)
	r:SetScript("OnLeave", function(self) K.ink(self.name, self.over or NR.skin().sub) K.hideTip() end)
	C.parts[i] = r
	return r
end
local function fitting(mats, cap)
	if #mats <= cap then return mats, 0 end
	if cap < 2 then return {}, 0 end
	local list = {}
	for _, want in ipairs({ true, false }) do for _, m in ipairs(mats) do if #list < cap - 1 and (m.have < m.need) == want then list[#list + 1] = m end end end
	return list, #mats - #list
end
local function layParts(p, now, list, more, room, tall, skin, under)
	local wide, count, way = 0, 0, 0
	for i, m in ipairs(list) do
		local r = partLine(i)
		local miss = m.have < m.need
		r.part, r.go = m.item, function() Q.toStep(p.id, now.i) Q.part = nil Q.openPart(m.item, m.need, m.have) end
		r.icon:Show() r.icon:SetSize(tall < 20 and 14 or 16, tall < 20 and 14 or 16) r.icon:set(Q.pictureOf(m.item), nil, skin)
		r.name:SetText(m.name) r.n:SetText(("%d/%d"):format(m.have, m.need))
		r.bank:SetText((m.bank or 0) > 0 and ("%d in bank"):format(m.bank) or miss and Q.wayWord(m.item) or "")          -- (how you get it: the first thing to know)
		r.over = skin.words.item
		K.ink(r.name, r.over) K.ink(r.n, miss and skin.text or skin.good) K.ink(r.bank, skin.sub)
		wide, count = math.max(wide, r.name:GetStringWidth() or 0), math.max(count, r.n:GetStringWidth() or 0)
		way = math.max(way, r.bank:GetStringWidth() or 0)
	end
	local names = math.min(math.ceil(wide), room - 24 - 18 - math.ceil(count))
	if way > 0 then          -- the words at the right go where the names would have to shrink for them
		local free = room - 24 - 18 - math.ceil(count) - 12 - math.ceil(way)
		if free < math.min(wide, 96) then for i = 1, #list do C.parts[i].bank:SetText("") end else names = math.min(names, free) end
	end
	if more > 0 then
		local r = partLine(#list + 1)
		r.part, r.go, r.over = false, function() Q.toStep(p.id, now.i) end, skin.sub
		r.icon:Hide() r.name:SetText(("and %d more"):format(more)) r.n:SetText("") r.bank:SetText("")
		K.ink(r.name, r.over)
	end
	for i, r in ipairs(C.parts) do
		local on = i <= #list + (more > 0 and 1 or 0)
		r:SetShown(on)
		if on then
			Q.fit(r.name, names, { "small", "tiny" })
			r:SetSize(24 + names + 18 + math.ceil(count), tall)
			r:ClearAllPoints() r:SetPoint("TOPLEFT", C.f, "TOPLEFT", L, -(under + (i - 1) * tall))
		end
	end
end

-- The one thing to do now, for the words at the left: { head, say, label, go, tone }, and what the training is.
local ENCHANT = "^Enchant "
local function goStep(p, it) return function() Q.toStep(p.id, it and it.i or nil) end end
-- How far a trainer has to teach for a recipe: as somebody saw in a trainer's window, else by its rank (Profession.lua goes by the same).
local function topFor(r)
	local seen = tonumber(r[10]:match("^t%d*:(%d+)") or nil)
	return seen or r[2] <= 75 and 75 or r[2] <= 150 and 150 or r[2] <= 225 and 225 or 300
end
local function pretty(names)
	for i, n in ipairs(names) do names[i] = n:gsub(ENCHANT, "") end
	return table.concat(names, " and ")
end
-- What whoever teaches this one (or gives you your next rank) has for you besides: one walk, not three. Only what this very person
-- has, what you may learn, and what the page would ask you to learn next all the same (it named recipes the trainer
-- didn't teach, and some that were never used). A seller's recipe you can buy long before you can learn it.
-- `spell`: what you are sent there for; nil for a rank.
local function alsoThere(p, spell, s)
	if not (s and s.npc and p.plan and P.knownList(p.id)) or s.kind ~= "trainer" and s.kind ~= "vendor" and s.kind ~= "book" then return "" end
	local sold, out, rank = s.kind ~= "trainer", {}, ""
	local top = 0
	for _, t in ipairs(not sold and NR.profTrainers and NR.profTrainers[p.id] or {}) do if t[1] == s.npc then top = math.max(top, t[7] or 300) end end
	if spell and not sold and p.max < 300 then
		local who = P.teacher(p.id, p.rank, p.max)
		if who and who.kind == "trainer" and who.ready and who.level <= level() and top >= who.to then rank = (" Train %s %s there too."):format(who.rank, p.name) end
	end
	local known, mine = P.knownList(p.id), {}
	local function learned(at) mine[#mine + 1], known[at] = at, true end          -- (as if: taken back below)
	local ok, err = pcall(function()
		if spell and not P.known(p.id, spell) then learned(spell) end
		for _, c in ipairs(p.plan.steps) do
			local at = c[3]
			local r = p.plan.recipes[at]
			local here = r and #out < 2 and c[2] > p.rank and c[1] <= p.rank + (sold and 75 or 50) and at ~= spell and (sold or r[2] <= p.rank)
				and not r[10]:find("z%d") and not P.known(p.id, at) and not P.recipeHeld(p.id, at)
				and (sold and (";" .. r[10] .. ";"):find(";v" .. s.npc .. ";", 1, true) or not sold and (r[10]:find("^t") and topFor(r) <= top or (";" .. r[10]):find(";s" .. s.npc .. ":", 1, true)))
			local asked = false          -- (will the page send you to learn it, at the start of its step or a few points in?)
			for on = 0, here and 6 or -1, 2 do
				local then_ = math.max(p.rank, c[1]) + on
				if then_ < c[2] and not asked then asked = not P.pick(p.id, p.plan, c, then_) end
			end
			if asked then
				known[at] = true
				local used = true          -- (and what you came for is still what you make first)
				for _, o in ipairs(spell and p.plan.steps or {}) do
					if o[3] == spell and o[1] <= p.rank and p.rank < o[2] then local k = P.pick(p.id, p.plan, o, p.rank) used = k and k.spell == spell end
				end
				if used then out[#out + 1], mine[#mine + 1] = r[1], at else known[at] = nil end
			end
		end
	end)
	for _, at in ipairs(mine) do known[at] = nil end
	if not ok then error(err, 0) end
	local names = #out == 0 and "" or (sold and (#out > 1 and " Buy the ones for %s there too." or " Buy the one for %s there too.") or " Learn %s there too."):format(pretty(out))
	return rank .. names, rank, names
end
C.alsoThere = alsoThere
-- the one vendor part of a step that is a tool, in words
local function toolWords(now)
	for _, m in ipairs(now.mats or {}) do
		if m.tool and m.have < m.need then
			local at = P.price(m.item)
			return (" Bring %s%s%s."):format(m.name:find("^[AEIOU]") and "an " or "a ", m.name, at and (", %s at a vendor"):format(coins(at)) or " too")
		end
	end
	return ""
end
-- The pick or the knife you don't carry: who sells it nearest (ProfWhere.lua), or nil.
local BY_HAND = { [GA.MINING] = { 2901, 6206, 259229, 260811 }, [GA.SKIN] = { 7005, 269716, 260811 } }
local function handTool(p)
	local ids = BY_HAND[p.id]
	for _, id in ipairs(ids or {}) do if NR.itemCount(id) > 0 then return nil end end
	local w = ids and Q.ways(ids[1])[1]
	return w and w.kind == "vendor" and w, ids and ids[1]
end
-- What the card says about the ore in your bags ("Smelt 40 Copper Ore", "Learn Smelt Tin"): the page it opens says it too.
function Q.smelt(p)
	if p.id ~= GA.MINING or p.planned then return nil end
	for _, l in ipairs(P.lines or {}) do if l.say and (l.kind == "learn" or l.kind == "craft") and l.prof == P.nameOf(GA.MINING) then return l end end
	return nil
end
local function smeltFirst(p, now)
	local l = Q.smelt(p)
	if not l then return nil end
	local t = { head = l.say, tone = "warm", label = "See this step", go = goStep(p, now) }
	local say = l.note:gsub("^%l", string.upper) .. "."
	local on = (" Then go on to mine %s."):format(now.name)
	if l.kind == "craft" then t.tone, t.say = "good", say .. on return t end
	local need, spell = 1, nil
	for _, s in ipairs(GA.plan(GA.MINING).smelts or {}) do if "Learn " .. s.name == l.say then need, spell = s.learned, s.spell end end
	local w = NR.shop.nearest(GA.MINING, topFor({ "", need, [10] = "t" }))
	local who = w and { kind = "trainer", npc = w[1], name = w[2], map = w[4], x = w[5], y = w[6], place = w[8] or P.placeName(w[4]), inside = w[8], spot = w[9] }
	local b = who and Q.takeMe(who, Q.TO.trainer, function() return P.known(GA.MINING, spell) end)
	t.say = (who and ("%s teaches it %s."):format(who.name, P.inPlace(who, true)) or say) .. " You have what it takes in your bags." .. (who and (Q.caution(who):gsub("^(.-)%s$", " %1")) or "") .. on
	if b then t.label, t.go = b.label, b.fn end
	return t
end
local function todo(p, now, capped, who)
	if p.rank >= 300 then return { head = "You did it", say = "All 300 points are yours." } end
	if capped and capped.start then          -- only planned: nobody can make anything before a trainer has taught them
		who = P.teacher(p.id, 1, 0)
		local b = who and Q.toTrain(p, who)
		local at = who and who.name and ("%s teaches you %s"):format(who.name, P.inPlace(who, true)) or "A trainer in any capital teaches you"
		return { head = "Learn " .. p.name, tone = "warm", say = at .. ". Then come back here for your first step.", label = b and b.label or "See this step", go = b and b.fn or goStep(p, capped) }
	end
	if capped then
		local t = { head = "Train " .. capped.name, tone = "warm" }
		local young = who and who.level > level()
		local at = who and who.place and (who.name and who.kind == "trainer" and "See " .. who.name .. " " or who.kind == "quest" and "It comes from a quest " or who.kind == "book" and "It comes from a book sold " or "It is taught ") .. P.inPlace(who, true)
		if at and who.inside then at = at .. ", a dungeon: bring a group" .. (who.npc == 11073 and " and kill the scorpids in her room" or "") end
		local keep          -- (too young: something worth keeping until then)
		for _, m in ipairs(young and now and now.mats or {}) do if not keep and m.have < m.need and not m.vendor and not m.tool then keep = m.name end end
		local held = Q.bookHeld(who)
		if held then
			t.say = (held == "bag" and "You carry the book for it. Use it" or "The book for it is in your bank. Take it out and use it") .. (young and (" once you are level %d."):format(who.level) or ".") .. (" Your skill stops at %d until then."):format(p.max)
			t.label, t.go = "See this step", goStep(p, capped)
			return t
		end
		if young then
			t.say = ("You can train it at level %d. Until then your skill stops at %d%s."):format(who.level, p.max, keep and ", so save any " .. keep .. " you get" or "")
		else          -- (no parts stand under this one, so there is room for all of it)
			t.say = (at or p.max <= 75 and "Any trainer in a capital has it" or "I can tell you who teaches it once you are outside") .. ". " .. (who and ((not who.inside or Q.walled(who)) and Q.caution(who) or "") .. Q.asks(p, who) or "")
				.. ("Your skill stops at %d until then."):format(p.max) .. (who and alsoThere(p, nil, who) or "")
		end
		local b = who and not young and Q.toTrain(p, who)
		t.label, t.go = b and b.label or "See this step", b and b.fn or goStep(p, capped)
		return t
	end
	if not now then return { head = Q.lost(p) and "Its steps are missing" or "Nothing to do here", say = Q.lost(p) or "", tone = Q.lost(p) and "warm" or nil } end
	if p.gather then
		local t = smeltFirst(p, now)
		if t then return t end
		t = {}
		if p.id == GA.FISH then t.head, t.say = "Go fishing", ("%s give points until %d."):format(now.name, now.to)
		else t.head, t.say = GA.doing(p.id, now, p.rank, Q.here(), UnitLevel and UnitLevel("player") or 1, GA.road(p.id, p.rank)[now.i + 1]) end
		local go = Q.detail(p, now).primary
		if go and go.off then t.label, t.off = "You're in the right place", true
		elseif go then t.label, t.go = p.id == GA.SKIN and "Take me to the beasts" or "Take me there", go.fn
			if go.label == "Back to the route" then t.label = go.label end
		else t.label, t.go = "See where to go", goStep(p, now) end
		local shop, tool = handTool(p)
		if shop then          -- (first things first: who has the pick, and what it costs)
			local sold = ("%s sells it for %s %s. "):format(shop.name, coins(Q.priceOf(tool)),
				P.inPlace(shop, not (shop.spot and shop.place and t.say:find(" " .. shop.place .. ", right where you are", 1, true))))          -- (your own zone: named once)
			t.say = t.say:gsub("^(Get an? .- first), from a trade supplier%. ", function(first) return first .. ". " .. sold end)
			local b = Q.takeMe(shop, Q.TO.vendor, function() return NR.itemCount(tool) > 0 end)
			if b then t.label, t.go, t.off = b.label, b.fn, nil end
		end
		return t
	end
	local part = now.info and now.info.part          -- (a part to make yourself, and you were never shown how)
	local spell = part or now.info and now.info.spell or now.c[3]
	local r = p.plan.recipes[spell]
	local n, about = now.crafts or 0, Q.about(now, p) and "about " or ""
	local short, bank = now.short or 0, 0
	for _, m in ipairs(now.mats or {}) do bank = bank + (m.bank or 0) end
	local piece = (part and r[1] or now.name):gsub(ENCHANT, "")
	if r and not P.known(p.id, spell) then
		if not P.knownList(p.id) then return { head = ("Open your %s window"):format(p.name), say = "Do it once, so I can see which recipes you know.", label = "See this step", go = goStep(p, now) } end
		local s = Q.sources(p.id, r)[1]
		local held = P.recipeHeld(p.id, spell)
		if held then          -- (bought early, or a lucky find: nobody to walk to)
			return { head = "Learn " .. piece, tone = "good", say = Q.heldWords(held, piece) .. (short > 0 and " Then you need:" or " You have the materials for it."), label = "See this step", go = goStep(p, now) }
		end
		local rare = s and (s.kind == "drop" or s.kind == "world" or s.kind == "dungeon" or s.kind == "chest")
		local t = { head = "Learn " .. piece, tone = "warm" }
		local wall = s and Q.walled(s)
		local first = (s and Q.learnAt(s) or "I don't know where yet") .. (rare and (Q.canBuyRecipe(r) and ". It's a rare find: try the auction house first." or ". It's a rare find, and nobody can sell it to you.") or ".") .. (s and s.only and " Only " .. s.only .. " can learn it." or "")
		local wants = s and not rare and (Q.asks(p, s):gsub("%s$", "")) or ""
		local long = s and (Q.before(s) ~= "" or Q.caution(s) ~= "")
		if part then first = first .. (" %s needs it."):format((now.name:gsub(ENCHANT, ""))) end
		local warn = s and (not rare or wall) and (Q.caution(s):gsub("%s$", "")) or ""
		local last = short > 0 and " Then you need:" or " You have the materials for it."
		local _, rankToo, too = alsoThere(p, spell, s)
		local rod = now.info and now.info.needs and p.plan.recipes[now.info.needs]          -- (the rod it takes, and you can't make yet)
		if rod and s and s.kind == "trainer" and rod[7] and topFor(rod) <= topFor(r) then rod = ("Learn %s there too."):format(rod[1]) else rod = "" end
		for _, more in ipairs({ warn, wants, (rankToo or ""):sub(2), rod, (too or ""):sub(2) }) do if more ~= "" and #first + #more + #last < (long and 170 or 130) then first = first .. " " .. more end end
		t.say = first .. last
		local b = s and not rare and Q.toLearn(p, s, spell)
		t.label, t.go = b and b.label or "See where to learn it", b and b.fn or goStep(p, now)
		return t
	end
	local why = now.tool and ("For 1 %s, to keep. %s."):format(piece, (now.tool:gsub(ENCHANT, "")))
		or ("For %s%d %s, to reach %d%s."):format(about, n, piece, now.to, short > 0 and now.info and now.info.spare and ", with a few to spare" or "")
	local then_ = now.tool and "Then make one, to keep." or ("Then make %s%d to reach %d."):format(about, n, now.to)
	local h = P.held and P.held[p.id]
	if short > 0 then
		local more = toolWords(now)
		if h then more = (" %s uses your %s first."):format(h.by, h.name) .. more end
		return { head = "Get your materials first", brief = "Materials for " .. piece, small = then_, say = why .. more, label = "See where to get them", go = function() Q.scope = "step" Q.turn("shop") end }
	elseif bank > 0 then
		return { head = "Get your materials from the bank", small = then_, say = why, tone = "good" }
	end
	local stand = now.info and now.info.at and " at " .. now.info.at or ""
	if now.tool then return { head = "Make 1 now, to keep", say = ("You have it all for the %s. Open your %s window%s. %s."):format(piece, p.name, stand, (now.tool:gsub(ENCHANT, ""))), tone = "good" } end
	return { head = ("Make %s%d now"):format(about, n), say = ("You have it all. Open your %s window%s and make them, to reach %d."):format(p.name, stand, now.to)
		.. (about ~= "" and r and p.rank >= r[4] and " Not every one gives a point." or ""), tone = "good" }
end

-- What comes after that, as tiles in the order it comes: each { icon | glyph, label, name, sub, tone, tip, go }.
local function nextUp(p, road, items)
	local now, after, capped, early
	for _, it in ipairs(items) do
		if it.stop then if it.lit then capped = it end
		elseif it.state == "now" then now = it
		elseif it.tool and not now and it.state == "ahead" then early = early or it          -- (a hammer to buy before the first thing you make)
		elseif it.state == "ahead" and not after then after = it end
	end
	if early and capped and now then after = now else after, early = after or early, nil end
	local out = {}
	local who = p.max < 300 and not p.planned and P.teacher(p.id, p.rank, p.max) or nil
	local train
	if who and not capped then
		local young = who.level > level()
		train = { glyph = who.kind == "quest" and "pickup" or who.kind == "book" and "book" or "peak", label = ("Train before %d"):format(p.max), name = ("%s %s"):format(who.rank, p.name) }
		local where = who.place and ((who.kind == "quest" and "a quest " or who.kind == "book" and "a book " or "") .. P.inPlace(who, true)) or who.kind == "quest" and "from a quest" or who.kind == "book" and "from a book" or "at a trainer"
		if young then train.sub, train.tone = ("Opens at level %d"):format(who.level), "warm"
		else
			local when = who.ready and "Ready now" or ("At skill %d"):format(who.from)
			train.sub, train.tone, train.least = when .. ", " .. where, who.ready and "good" or nil, when
			train.brief = who.place and ("%s, in %s"):format(when, who.place)
		end
		train.tip = (who.kind == "trainer" and ("%s teaches it%s."):format(who.name or "A trainer", who.place and " " .. P.inPlace(who, true) or "")
			or who.kind == "book" and ("Buy the book %s from %s %s."):format(who.title, who.name or "a vendor", P.inPlace(who, true))
			or ("Do the quest %s, from %s %s."):format(who.title, who.name or "?", P.inPlace(who, true)))
			.. (Q.asks(p, who):gsub("^(.-)%s$", "\n%1")) .. ("\nYour skill stops at %d until you have it."):format(p.max)
		if not young then train.tip = train.tip .. (Q.caution(who):gsub("^(.-)%s$", "\n%1")) end
		local b = not young and Q.toTrain(p, who)
		if b then train.tip, train.go = train.tip .. "\n|cffffd9a0" .. b.label .. "|r", b.fn else train.go = function() Q.toStep(p.id, nil) end end
	end
	local function step(it, label)
		if p.gather then
			return { icon = it.nodes and Q.pictureOf(it.nodes[1].item) or Q.icon(p), label = label or "Comes next", name = it.name, sub = label and "" or ("From skill %d"):format(it.from), go = goStep(p, it), tip = "Click to see where." }
		end
		local spell = it.info and it.info.spell or it.c[3]
		local r = p.plan.recipes[spell]
		return { icon = Q.pictureOf(it.buy or r and r[8], spell), item = it.buy or r and r[8], label = label or "Comes next", name = it.name, go = goStep(p, it), tip = "Click to see what it takes.",
			sub = it.buy and "1 to buy, and to keep" or it.tool and "1 to make, and to keep" or label and ("%d to make"):format(it.crafts or 0) or ("From skill %d, %d to make"):format(it.from, it.crafts or 0) }
	end
	C.now = nil
	if now then          -- (what the dial shows)
		C.now = step(now, "First")
		C.now.count, C.now.about = not p.gather and now.crafts or nil, Q.about(now, p)
	end
	if capped then if now then out[1] = step(early or now, early and (early.buy and "Buy it first" or "Make it first") or "Then") end
	elseif train then out[1] = train end
	if after then
		local t = step(after)
		if now and after ~= now and after.name == now.name and not p.gather then t.name = "More " .. t.name:gsub(ENCHANT, "") end
		if out[1] and after.from < p.max and not (who and who.ready) then table.insert(out, 1, t) else out[#out + 1] = t end
	end
	if p.gather and p.rank < 300 then
		local left = 0
		for _, it in ipairs(items) do if it.state ~= "done" and not it.stop then left = left + 1 end end
		out[#out + 1] = { glyph = "steps", label = "All of it", name = "Every step to 300", sub = "Where to go for each", go = function() Q.turn("steps") end, tip = "Click to see them all." }
	elseif p.plan then
		local w = Q.worth(p)
		if w then
			local wear = w.kind == "wear"
			out[#out + 1] = { icon = Q.pictureOf(w.r[8], w.spell), item = w.r[8], label = wear and "An upgrade for you" or "Good to sell", lt = "good", name = w.r[1],
				sub = wear and (w.known and "You can make this" or "Your trainer teaches it") or ("Earns about %s each"):format(coins(w.money)), tone = wear and "soft" or "good",
				go = function() V.pick(p.id, w.spell) end, tip = wear and "Better than what you wear, going by your gear page." or "What it sells for at the auction house, less what its materials cost." }
		end
		if #out < 3 then
			local known, all = 0, 0
			for spell in pairs(p.plan.recipes) do all = all + 1 if P.known(p.id, spell) then known = known + 1 end end
			out[#out + 1] = { glyph = "book", label = "Your recipes", name = ("%d of %d"):format(known, all), sub = known == all and "You know every one" or "See the ones you're missing", go = function() Q.turn("book") end, tip = "Click to see every recipe and where to learn it." }
		end
		if p.rank < 300 then
			local list = S.list(p, "end")
			out[#out + 1] = { glyph = "bag", label = "Shopping to 300", name = S.toGet(list), sub = list.count == 0 and "Nothing left to buy" or S.costWords(list) or "See the whole list", brief = S.costWords(list, true),
				go = function() Q.scope = "end" Q.turn("shop") end, tip = "Everything from here to 300, if you like to buy ahead." }
		end
	end
	return out, now, capped, who
end
C.nextUp = nextUp

local function layDial(p, skin, X, Y, rad, now, capped, low)
	local small = rad < 96
	local reach = now and not capped and math.min(now.to, p.max > 0 and p.max or 300) or p.rank      -- what this step brings you to
	local bx, by = around(p.rank)
	local off = mix(skin.dim, skin.sub, 0.35)
	for _, t in ipairs(C.ticks) do
		local x, y = around(t.skill)
		local lit = p.rank >= t.skill
		local soon = not lit and t.skill <= reach + STEP - 1
		D.shape(t, "gem", small and 6 or rad > 150 and 11 or 8)
		t:ClearAllPoints()
		t:SetPoint("CENTER", C.f, "TOPLEFT", X + x * rad, -(Y - y * rad))
		t:SetShown(not t.stop)
		K.paint(t, lit and mix(skin.deep, skin.accent, 0.35 + 0.65 * t.skill / math.max(STEP, p.rank)) or soon and skin.soft or off, lit and 1 or soon and 0.95 or 0.75)
		if t.stop then
			local at = capped and t.skill == capped.at
			local size = small and 18 or rad > 150 and 26 or 22
			D.shape(t.stop, "goal", size) D.shape(t.heart, "gem", size * 0.4)
			t.stop:ClearAllPoints()
			t.stop:SetPoint("CENTER", C.f, "TOPLEFT", X + x * rad, -(Y - y * rad))
			local c = at and skin.lit or lit and skin.accent or skin.sub
			K.paint(t.stop, c) K.paint(t.heart, c)
			t.words:SetText(t.skill)
			K.ink(t.words, lit and skin.warm or skin.soft)
			t.words:ClearAllPoints()
			t.words:SetPoint(x > 0.3 and "LEFT" or x < -0.3 and "RIGHT" or "BOTTOM", t.stop, "CENTER", x > 0.3 and 17 or x < -0.3 and -17 or 0, math.abs(x) > 0.3 and 0 or 15)
			t.words:SetShown(not low and math.abs(p.rank - t.skill) / 300 * math.rad(SPAN) * rad > (math.abs(x) > 0.3 and 8 or 66))          -- (yours goes first where the two would touch)
		end
	end
	-- you, on it
	local done = p.rank >= 300
	C.bead:ClearAllPoints()
	C.bead:SetPoint("CENTER", C.f, "TOPLEFT", X + bx * rad, -(Y - by * rad))
	K.paint(C.bead, skin.lit)
	C.halo:SetSize(46, 46)
	K.paint(C.halo, skin.accent, 0.95)
	C.you:SetText(done and "You, 300" or p.planned and "Your start" or "You, " .. p.rank)
	K.ink(C.you, skin.title)
	C.you:ClearAllPoints()
	C.you:SetShown(not low)
	local away = 0          -- a stop right beside you keeps its figure: yours makes room
	for _, t in ipairs(C.stops) do
		local apart = math.abs(p.rank - t.skill) / 300 * math.rad(SPAN) * rad
		if apart > 8 and apart < 24 then away = (24 - apart) * ((p.rank < t.skill) == (bx > 0) and 1 or -1) end
	end
	C.you:SetPoint(bx > 0.3 and "LEFT" or bx < -0.3 and "RIGHT" or "BOTTOM", C.bead, "CENTER", bx > 0.3 and 15 or bx < -0.3 and -15 or 0, math.abs(bx) > 0.3 and by * 5 + away or 14)
	-- what you are making, in the middle of it
	local it, t = C.item, C.now
	local size = math.floor(math.max(30, math.min(88, rad * (rad > 84 and 0.56 or 0.46))))
	local named = t and not low and rad >= 60          -- (what it is, wherever there is room to say it)
	it:SetSize(rad * 1.3, size + (named and (rad > 84 and 62 or 46) or low and 0 or 30))
	it:ClearAllPoints()
	it:SetPoint("CENTER", C.f, "TOPLEFT", X, -Y)
	it.icon:SetSize(size, size)
	it.icon:set(t and t.icon or Q.icon(p), mix(skin.warm, skin.ground, 0.35), skin)
	it.what, it.go, it.tip = t and t.item or false, t and t.go or false, t and not t.item and t.name or false
	local words = done and "All 300 points" or t and capped and (capped.start and "Your first step" or "After training") or ""          -- (how many stands at the left)
	it.n:SetText(low and "" or words)
	Q.face(it.n, "bold")
	it.say:ClearAllPoints() it.say:SetPoint("TOP", it.icon, "BOTTOM", 0, words ~= "" and not low and -24 or -8)
	it.say:SetWidth(rad * 1.45) it.say:SetWordWrap(true)
	it.say:SetText(named and t.name or "") Q.face(it.say, rad > 84 and "small" or "tiny")
	K.ink(it.n, skin.title) K.ink(it.say, skin.text)
end

function C.hide() if C.f then C.f:Hide() for _, t in ipairs(C.all) do t:Hide() end end end
function C.draw(page, p, skin, w, h, road, items)
	if not C.f then buildCraft(page) end
	if not p then return C.hide() end
	C.f:Show()
	for _, t in ipairs(C.all) do t:Show() end
	page.note:SetText("Where you are, and what to do next.")
	local bottom = Q.placeCells(page, skin)
	local short = h < 540
	local W = w - 1
	local th = short and 82 or 98
	local dock = h - (short and 128 or 172)
	-- the place it is done in, at dusk
	local tall = dock - 8
	C.pic:ClearAllPoints() C.pic:SetPoint("TOPLEFT", 0, -1) C.pic:SetSize(W, tall)
	local at = SCENE[p.id]
	if type(at) == "string" and not D.places() then at = nil end
	D.view(C.pic, at or (NR.travel and NR.travel.where and NR.travel.where()), W, tall)
	local n = skin.light and DAY or NIGHT
	C.pic:SetVertexColor(n[1], n[2], n[3], skin.light and 0.72 or 1)
	local g = skin.ground
	C.side:ClearAllPoints() C.side:SetPoint("TOPLEFT", 0, -1) C.side:SetSize(W, tall)
	C.side:SetTexCoord(0, skin.light and 0.84 or 1, 0, 0.45)
	K.paint(C.side, g, 1)
	C.top:ClearAllPoints() C.top:SetPoint("TOPLEFT", 0, -1) C.top:SetSize(W, skin.light and 230 or 180)
	D.fade(C.top, "VERTICAL", g, 0, g, skin.light and 1 or 0.88)
	C.foot:ClearAllPoints() C.foot:SetPoint("TOPLEFT", 0, -(tall - 110)) C.foot:SetSize(W, 112)
	D.fade(C.foot, "VERTICAL", g, 1, g, 0)
	-- what is next
	local out, now, capped, who = nextUp(p, road, items)
	-- the dial
	local from, till = bottom + (short and 8 or 22), dock - (short and 14 or 22)
	local low = till - from < 170          -- no room for the figures round it
	local rad = math.floor(math.max(40, math.min(190, (till - from - (low and 12 or 34)) / (1 + SINK), W * 0.17)))
	local X, Y = math.floor(W * 0.72), math.floor((from + till + (low and 0 or 22) + rad * (1 - SINK)) / 2)
	C.dark:ClearAllPoints() C.dark:SetPoint("CENTER", C.f, "TOPLEFT", X, -Y) C.dark:SetSize(rad * (skin.light and 6.4 or 4.6), rad * (skin.light and 6 or 4.2))
	K.paint(C.dark, g, skin.light and 1 or 0.85)
	C.dusk:ClearAllPoints() C.dusk:SetPoint("CENTER", C.f, "TOPLEFT", X, -Y) C.dusk:SetSize(rad * 4.4, rad * 4)          -- (the picture steps back behind the whole of it)
	K.paint(C.dusk, g, skin.light and 0.9 or 0.8)
	C.mist:ClearAllPoints() C.mist:SetPoint("CENTER", C.f, "TOPLEFT", X + rad + 46, -(Y - rad * 0.12)) C.mist:SetSize(250, rad * 2.3)
	K.paint(C.mist, g, skin.light and 1 or 0.6)
	C.mist:SetShown(D.places() and true or false)          -- (nothing to dim where there is no picture)
	C.fire:ClearAllPoints() C.fire:SetPoint("CENTER", C.f, "TOPLEFT", X, -Y) C.fire:SetSize(rad * 2.3, rad * 2.3)
	K.paint(C.fire, skin.accent, skin.light and 0.24 or 0.34)
	layDial(p, skin, X, Y, rad, now, capped, low)
	if moving() and C.breath and not C.breath:IsPlaying() then C.breath:Play() end
	-- it lights up to where you are when you come to it, and for each point you gain while you look
	local was = C.lit and C.lit.id == p.id and C.lit.rank or nil
	if moving() and was ~= p.rank then
		for _, t in ipairs(C.ticks) do if not t.stop and t.skill <= p.rank and t.skill > (was or 0) then t.lights() end end
	end
	C.lit = { id = p.id, rank = p.rank }
	-- the words beside it: where you are, the one thing to do now, and one button for it
	local room = X - rad - (low and 34 or 64) - L
	local rank = p.planned and "" or "Apprentice"
	for _, r in ipairs(not p.planned and (p.plan and p.plan.ranks or P.RANKS) or {}) do if p.max >= r[2] then rank = r[3] end end
	local left, togo = 0, 300 - p.rank
	for _, it in ipairs(items) do if it.state ~= "done" and not it.stop then left = left + 1 end end
	local t = todo(p, now, capped, who)
	C.doing = t
	line(C.eyebrow, short and ("%s  %s"):format(p.name, tint(skin.warm, p.planned and "not learned yet" or p.rank .. " of 300")) or (rank ~= "" and rank .. " " or "") .. p.name .. (togo > 0 and not Q.lost(p) and ", " .. plural(left, "step") .. " left" or ""), room, "body", "small", "tiny")
	C.num:SetShown(not short) C.of:SetShown(not short)
	C.num:SetText(p.planned and 0 or p.rank)
	local figure = till - from > 300 and 66 or 50
	Q.face(C.num, "clock", figure)
	line(C.of, "of 300", 90, "title")
	C.say:SetText(short and t.small or t.say) C.say:SetWidth(room) Q.face(C.say, short and "small" or "body")
	local says = math.ceil(math.max(short and 13 or 15, C.say:GetStringHeight() or 0))
	local bar = t.label and (short and 34 or 44) or 0
	local tall = short and 18 or 20
	local top = (short and 20 or 20 + figure + 10) + (short and 28 or 32)          -- (all that stands over the line about it)
	local mats = not capped and not p.gather and now and now.mats or {}
	local free = till - from - top - bar
	local lineOn = free - says - 8 >= (#mats == 0 and 0 or 2 * tall)          -- (hardly any room: the parts and the button go before the line, which the button then says)
	line(C.todo, not lineOn and t.brief or t.head, room, "big", "pane", "title", "head", "body")
	local base = top + (lineOn and says + 8 or 0)
	local list, others = fitting(mats, math.floor((till - from - base - bar) / tall))
	local lines = #list + (others > 0 and 1 or 0)
	local y = math.floor(math.max(from, (from + till - base - lines * tall - bar) / 2))
	put(C.eyebrow, L, y + 8)
	put(C.num, L - 2, y + 22 + figure / 2)
	C.of:ClearAllPoints() C.of:SetPoint("LEFT", C.num, "RIGHT", 12, -10)
	put(C.todo, L, y + top - (short and 14 or 17))
	C.say:SetShown(lineOn)
	C.say:ClearAllPoints() C.say:SetPoint("TOPLEFT", L, -(y + top + 1))
	K.ink(C.eyebrow, skin.soft) K.ink(C.num, skin.title) K.ink(C.of, skin.soft) K.ink(C.todo, t.tone and skin[t.tone] or skin.title) K.ink(C.say, skin.text)
	layParts(p, now, list, others, room, tall, skin, y + base)
	C.go:SetShown(t.label and true or false)
	C.act = t.go or false
	if t.label then
		C.go:set(t.label, t.off, not lineOn and t.say or nil)
		C.go:SetWidth(math.floor(math.min(room, math.max(180, (C.go.t:GetStringWidth() or 120) + 44))))
		C.go:ClearAllPoints() C.go:SetPoint("TOPLEFT", L, -(y + base + lines * tall + (short and 5 or 12)))
	end
	C.under = dock - (y + base + lines * tall + bar)          -- (the room left under them: never less than none)
	-- the dock
	local full, gap = w - L - R_, 12
	while #out > (W >= 700 and 4 or 3) do table.remove(out, W >= 700 and 4 or 3) end          -- (a small window has room for three: the shopping stays, it has a page of its own to open)
	local tw = math.floor(math.min(420, (full - (#out - 1) * gap) / math.max(1, #out)))
	line(C.head, togo <= 0 and "Still good to have" or "After that", 300, "title")
	put(C.head, L, dock + 12) K.ink(C.head, skin.text)
	for i, t in ipairs(C.tiles) do
		local o = out[i]
		t:SetShown(o and true or false)
		if o then
			t:ClearAllPoints() t:SetPoint("TOPLEFT", L + (i - 1) * (tw + gap), -(dock + 32))
			t:SetSize(tw, th)
			t.how, t.go, t.tip = false, o.go or false, o.tip or false
			t:dress(skin, t.hot and "hot" or t.how)
			t.icon:SetShown(not o.glyph) t.mark:SetShown(o.glyph and true or false)
			local pic = short and 24 or 30
			t.icon:SetSize(pic, pic)
			t.icon:SetPoint("TOPLEFT", 13, short and -9 or -12)
			if o.glyph then K.setGlyph(t.mark, o.glyph) K.paint(t.mark, skin.accent) else t.icon:set(o.icon, nil, skin) end
			local mid = (short and 9 or 12) + pic / 2
			line(t.label, o.label, tw - pic - 34, "small", "tiny") put(t.label, 13 + pic + 10, mid)
			line(t.name, (o.name:gsub("^Enchant ", "")), tw - 26, "body", "small", "tiny") put(t.name, 13, short and 46 or 57)
			-- a long place name says less rather than getting tiny
			local words = o.sub
			t.sub:SetText(words or "") Q.face(t.sub, "small")
			for _, less in ipairs({ o.brief or false, o.least or false }) do
				if less and (t.sub:GetStringWidth() or 0) > tw - 26 then words = less t.sub:SetText(less) end
			end
			line(t.sub, words, tw - 26, "small", "tiny") put(t.sub, 13, short and 66 or 79)
			t.name.full = o.name
			K.ink(t.label, skin[o.lt or "sub"]) K.ink(t.name, skin.text) K.ink(t.sub, skin[o.tone or "sub"])
		end
	end
end
Q.parts.craft = { cells = true, draw = function(...) return C.draw(...) end, show = function(_, on) if not on then C.hide() end end }

-- ---------------------------------------------------------------- shopping
local SCOPES = { { "step", "This step" }, { "rank" }, { "end", "All the way to 300" } }
Q.scope = "step"

-- What a stretch of the route takes, less what you have and what its own steps make: a list of
-- { item, name, need, have, short, kind = "vendor" | "node" | "make" | "other", price each, where, words }, the ones still
-- missing first by kind. `scope`: "step", "rank" (to your next training) or "end". `p` nil: every craft of yours.
local SKINNED = P.SKINNED
local ORDER = { make = 1, vendor = 2, node = 3, other = 4 }
-- Does some craft make it? (Then it is no drop, and there is no farm to send you to.)
local crafted = {}
local function isMade(item)
	if crafted[item] == nil then
		crafted[item] = false
		for id, plan in pairs(NR.profs or {}) do
			local text = plan.data or NR.profData and NR.profData[id]
			if plan.recipes then for _, r in pairs(plan.recipes) do if r[8] == item then crafted[item] = true end end
			elseif text and text:find("|%d+|" .. item .. "|") then crafted[item] = true end
		end
		if SKINNED[item] then crafted[item] = false end
	end
	return crafted[item]
end
-- What there is to get, in few words, and what of it has a price: never a sum that leaves out most of it without saying so.
function S.toGet(list)
	if list.count == 0 then return "You have it all" end
	for _, e in ipairs(list) do if list.count == 1 and e.short > 0 and e.kind ~= "make" then return ("%d %s to get"):format(e.short, e.name) end end
	return plural(list.count, "kind") .. " of materials to get"
end
function S.costWords(list, few)
	if list.cost <= 0 then return nil end
	if list.blank == 0 then return "About " .. coins(list.cost) .. " in all" end
	if list.houseCost == 0 then return "About " .. coins(list.cost) .. " at vendors" .. (few and "" or ", plus the auction house") end
	return "About " .. coins(list.cost) .. (few and " so far" or (", and %d without a price"):format(list.blank))
end
function S.list(p, scope)
	local need, made, seen, name, maker, by = {}, {}, {}, {}, {}, {}          -- (by: your skill when it is first needed)
	local crafts = {}
	local function add(item, n, words, at)
		if not need[item] then need[item], by[item] = 0, at or 0 seen[#seen + 1] = item end
		need[item], name[item] = need[item] + n, words or name[item]
	end
	local quest = {}
	local function hand(m, s)          -- what the quest that teaches it asks you to bring
		for _, part in ipairs(s and s.quest and m.plan.asks[s.quest] or {}) do quest[part[1]] = (quest[part[1]] or 0) + part[2] add(part[1], part[2], m.plan.items[part[1]] or NR.itemInfo(part[1]) or "item " .. part[1]) end
	end
	local tools = {}
	local function take(m)
		local plan = m.plan
		crafts[#crafts + 1] = m
		local stop = scope == "rank" and (m.max < 300 and m.max or 300) or 300
		if stop <= m.rank then stop = 300 end
		for spell, r in pairs(plan.recipes) do          -- what this craft can make of the parts its own recipes ask for
			if r[8] and not SKINNED[r[8]] and not plan.apart[spell] and not P.onCooldown(r[1]) and r[7] and (not maker[r[8]] or r[2] < maker[r[8]][1][2]) then maker[r[8]] = { r, plan, m } end
		end
		for _, row in ipairs(m.road) do
			if row.state ~= "done" and (scope ~= "step" or row.state == "now") and row.from < stop then
				for _, part in ipairs(row.mats or {}) do
					if not (part.tool and tools[part.item]) then add(part.item, part.need, part.name, row.from) end          -- (one hammer does for two crafts)
					if part.tool then tools[part.item] = true end
				end
				local spell = row.info and row.info.spell or row.c[3]
				local r = plan.recipes[spell]
				if r and next(plan.asks) and not P.known(m.id, spell) and not P.recipeHeld(m.id, spell) then hand(m, Q.sources(m.id, r)[1]) end
				if r and r[8] then made[r[8]] = (made[r[8]] or 0) + (row.crafts or 0) * math.max(1, r[11] or 1) end
			end
		end
	end
	for _, m in ipairs(p and { p } or Q.professions()) do
		if m.plan and m.rank < 300 then
			m.road = {}
			local road = Q.roadOf(m)
			local extra = scope ~= "step" and Q.toolRows(m, road) or {}          -- (the rods and spanners on the way)
			for _, row in ipairs(road) do
				for _, it in ipairs(extra[row] or {}) do
					if it.buy then for _, part in ipairs(it.mats) do part.tool = true end end
					m.road[#m.road + 1] = it
				end
				m.road[#m.road + 1] = row
			end
			take(m)
			local t = next(m.plan.asks) and (scope ~= "step" or m.rank >= m.max) and m.max < 300 and P.teacher(m.id, m.rank, m.max)          -- (a rank that comes from a quest)
			if t and t.quest then hand(m, t) end
		end
	end
	if Q.p then Q.roadOf(Q.p) end                      -- (the page's own route back in place)
	local out = { cost = 0, count = 0, blank = 0, crafts = crafts, vendorCost = 0, houseCost = 0 }
	-- (what your own steps make on the way is neither needed nor had)
	local function figures(e, n, got, from) e.all, e.made = n, from e.have = math.min(n, got) e.short = math.max(0, n - got - from) e.need = e.have + e.short end
	local k = 1
	while seen[k] do
		local item = seen[k]
		local _, got = P.owned(item, p and p.id)
		local n = need[item]
		local e = { item = item, name = name[item] }
		e.tool, e.quest = tools[item], quest[item]
		figures(e, n, got, made[item] or 0)
		local vendor
		for _, m in ipairs(crafts) do vendor = vendor or m.plan.vendor[item] end
		local how = maker[item]
		if vendor then e.kind = "vendor"
		elseif how and how[1][2] <= math.max(how[3].rank, by[item]) and not P.cheaper(item, how[1]) then e.kind = "make" e.maker = how
		else
			local zone, words = Q.grownIn(item)
			e.kind, e.where, e.words = zone and "node" or "other", zone, words
			e.crafted = not zone and isMade(item) e.maker = how and how[1][2] <= how[3].rank or nil
		end
		if e.short > 0 then
			out.count = out.count + 1
			if e.kind == "make" then          -- its own parts go on the list too
				out.count = out.count - 1
				local times = math.ceil(e.short / math.max(1, how[1][11] or 1))
				e.times = times
				for _, part in ipairs(how[1][9]) do
					local at = part[1]
					local again = need[at]
					add(at, part[2] * times, how[2].items[at] or ("item " .. at), by[item])
					if again then for i = 1, k do if seen[i] == at then e.again = true end end end
				end
			else
				local price = vendor and vendor > 0 and vendor or P.price(item)          -- (never what somebody asks for a vial at the auction house)
				e.price = price
				if price then
					local pay = Q.pay(item, e.short, price)
					out.cost = out.cost + pay
					local key = e.kind == "vendor" and "vendorCost" or "houseCost"
					out[key] = out[key] + pay
				elseif Q.canBuy(item) then out.blank = out.blank + 1 end
			end
		end
		out[k], k = e, k + 1
	end
	-- a part that came up again after it was read: its figures once more, with everything counted
	for _, e in ipairs(out) do
		if need[e.item] ~= e.all then
			local _, got = P.owned(e.item, p and p.id)
			local was, first = e.short, e.short <= 0
			figures(e, need[e.item], got, made[e.item] or 0)
			if e.kind ~= "make" and e.short > was then
				if first then out.count = out.count + 1 end
				e.price = e.price or P.price(e.item)
				if e.price then
					local pay = Q.pay(e.item, e.short, e.price) - Q.pay(e.item, was, e.price)
					out.cost = out.cost + pay
					local key = e.kind == "vendor" and "vendorCost" or "houseCost"
					out[key] = out[key] + pay
				elseif first and Q.canBuy(e.item) then out.blank = out.blank + 1 end
			end
		end
	end
	table.sort(out, function(a, b)
		if (a.short > 0) ~= (b.short > 0) then return a.short > 0 end
		if a.kind ~= b.kind then return ORDER[a.kind] < ORDER[b.kind] end
		return a.name < b.name
	end)
	-- in the figures the page shows, so they add up
	local function shown(c) return c >= 200000 and math.floor(c / 10000 + 0.5) * 10000 or c >= 100 and math.floor(c / 100 + 0.5) * 100 or c end
	out.cost = shown(out.vendorCost) + shown(out.houseCost)
	S.last = out
	return out
end

local LIST = "Embertrace shopping"      -- what the list is called in Auctionator (NR.auction, Auction.lua)
-- What still has to be bought: not what a vendor sells or what you make yourself.
local function wanted(list)
	local out = {}
	for _, e in ipairs(list) do if e.short > 0 and (e.kind == "node" or e.kind == "other") and Q.canBuy(e.item) then out[#out + 1] = e end end
	return out
end
-- Hands it over, with how many of each. Returns "searched", "kept" or nil when it would not have it.
function S.send(list)
	local rows = wanted(list)
	for i, e in ipairs(rows) do rows[i] = { name = e.name, n = e.short } end
	return NR.auction.send(rows, LIST)
end
function S.say(list)
	NR.say("Shopping list:")
	for _, e in ipairs(list) do
		if e.short > 0 and e.kind ~= "make" then
			NR.say(("  %d %s%s%s"):format(e.short, e.name, e.kind == "vendor" and " (a vendor sells it)" or "", e.price and ", about " .. coins(Q.pay(e.item, e.short, e.price)) or ""))
		end
	end
end

local function turnButton(parent, fn)
	local b = CreateFrame("Button", nil, parent)
	b.on, b.key = false, false
	b.text = K.text(b, "body")
	b.text:SetPoint("LEFT")
	b.text:SetWordWrap(false)
	b.line = K.flat(b, "ARTWORK")
	K.thin(b.line, "h", 2)
	b.line:SetPoint("BOTTOMLEFT") b.line:SetPoint("BOTTOMRIGHT")
	b:SetHeight(26)
	b:SetScript("OnClick", NR.timed(function(self) fn(self.key) end))
	b:SetScript("OnEnter", function(self) K.ink(self.text, NR.skin().title) end)
	b:SetScript("OnLeave", function(self) K.ink(self.text, self.on and NR.skin().title or NR.skin().sub) end)
	function b:put(x, y, words, on, skin, role)
		self.on = on
		self.text:SetText(words)
		Q.face(self.text, role or "body")
		self:SetWidth(math.ceil(self.text:GetStringWidth() or 60))
		self:ClearAllPoints() self:SetPoint("TOPLEFT", x, -y)
		K.ink(self.text, on and skin.title or skin.sub)
		K.paint(self.line, skin.accent, on and 0.95 or 0)
		self:Show()
		return x + self:GetWidth() + 24
	end
	return b
end

local layShop
local function buildShop(page)
	local f = CreateFrame("Frame", nil, page)
	S.f = f
	f:SetAllPoints()
	S.turns = {}
	for i, v in ipairs(SCOPES) do
		S.turns[i] = turnButton(f, function(key) Q.scope = key S.off = 0 B.redraw() end)
		S.turns[i].key = v[1]
	end
	S.both = turnButton(f, function() S.all = not S.all S.off = 0 B.redraw() end)
	S.list_ = CreateFrame("Frame", nil, f)
	if S.list_.SetClipsChildren then S.list_:SetClipsChildren(true) end
	S.scroll = K.scroller(S.list_, 1, function() layShop() end)
	S.scroll:place(4, 8, -1)
	S.veil = CreateFrame("Frame", nil, S.list_)
	S.veil:SetAllPoints()
	S.veil:SetFrameLevel((S.list_:GetFrameLevel() or 1) + 12)
	S.foot = K.flat(S.veil, "OVERLAY")
	S.foot:SetPoint("BOTTOMLEFT") S.foot:SetPoint("BOTTOMRIGHT", -12, 0) S.foot:SetHeight(46)
	S.sum = K.text(f, "body")
	S.sum:SetWordWrap(false)
	-- the same place as on your crafts, a strip of it at the top
	S.pic, S.side, S.dim = page:CreateTexture(nil, "BACKGROUND", nil, -8), page:CreateTexture(nil, "BACKGROUND", nil, -7), page:CreateTexture(nil, "BACKGROUND", nil, -6)
	S.side:SetTexture(D.ART .. "side") S.dim:SetTexture(K.WHITE)
	D.round(page, S.pic, B.RADIUS, "top")
	S.empty = K.text(f, "body")
	local b = tile(CreateFrame("Frame", nil, f))
	S.block = b
	b.act = false
	b.top, b.n, b.word = K.text(b, "body"), K.text(b, "clock"), K.text(b, "body")
	b.lines = {}
	for i = 1, 3 do b.lines[i] = { K.text(b, "small"), K.text(b, "small", "OVERLAY", "RIGHT") } end
	b.rule = K.flat(b, "ARTWORK")
	K.thin(b.rule, "h", 1)
	b.note = K.text(b, "small")
	if b.note.SetSpacing then b.note:SetSpacing(3) end
	b.go = K.primary(b, 200, function() if b.act then b.act() end end)
	b.chat = K.textButton(b, "Write it in my chat", 150, "small", "Just for you: nobody else sees it.", function() S.say(S.last) end)
	b.chat.rest = "soft"
end

-- (what you can do yourself says that you can buy it too; what nobody can sell stands on its own)
local KIND = { make = "Make these", vendor = "Buy from a vendor", skin = "Skin beasts", herb = "Pick these", ore = "Mine these", find = "Find these", kill = "Kill enemies", clam = "Open clams", fish = "Fish for these",
	house = "Buy at the auction house", odd = "Harder to get", only = "You can't buy these", have = "You have these" }
local BOTH = { make = true, skin = true, herb = true, ore = true, find = true, kill = true, clam = true, fish = true, odd = true }
for k in pairs(BOTH) do BOTH[k] = KIND[k] .. ", or buy at the auction house" end
local PLACE = {}
for i, k in ipairs({ "make", "vendor", "skin", "herb", "ore", "kill", "clam", "fish", "find", "only", "house", "odd", "have" }) do PLACE[k] = i end
-- The list as the page shows it: by what you do to get each thing, one heading for each.
function S.lay(list)
	local lines, by = {}, {}
	for i, e in ipairs(list) do if e.need > 0 then          -- (what your own steps make on the way is no line of its own)
		local how = e.short <= 0 and "have" or e.kind == "vendor" and e.kind or not Q.canBuy(e.item) and "only" or e.kind == "make" and e.kind or Q.wayOf(e.item)
		by[#by + 1] = { e = e, how = PLACE[how] and how or "house", i = i }
	end end
	table.sort(by, function(a, b) if a.how ~= b.how then return PLACE[a.how] < PLACE[b.how] end return a.i < b.i end)
	local was
	for _, it in ipairs(by) do
		if it.how ~= was then was = it.how lines[#lines + 1] = { head = BOTH[was] or KIND[was], less = BOTH[was] and KIND[was] .. " or buy" } end
		lines[#lines + 1] = it
	end
	return lines
end
local function shopRow(i)
	local r = S.rows[i]
	if r then return r end
	r = CreateFrame("Button", nil, S.list_)
	S.rows[i] = r
	r.wash = K.flat(r, "BACKGROUND")
	r.wash:SetAllPoints()
	r.icon = D.icon(r, 30)
	r.icon:SetPoint("LEFT", 0, 0)
	r.head, r.name, r.small = K.text(r, "head"), K.text(r, "body"), K.text(r, "small")
	r.n, r.price = K.text(r, "body", "OVERLAY", "RIGHT"), K.text(r, "small", "OVERLAY", "RIGHT")
	for _, k in ipairs({ "head", "name", "small", "n", "price" }) do r[k]:SetWordWrap(false) end
	r.check = K.glyph(r, "check", 14, "ARTWORK")
	r.hot, r.item, r.need, r.have, r.low = false, false, 0, 0, 0
	r:SetScript("OnEnter", function(self) self.hot = true if self.item then NR.tips.item(self, function(b) return b.item end, function(b) b.line("Click to see everywhere you can get it", "hint") end, "ANCHOR_LEFT") end layShop() end)
	r:SetScript("OnLeave", function(self) self.hot = false K.hideTip() layShop() end)
	r:SetScript("OnClick", NR.timed(function(self) if self.item then Q.openPart(self.item, self.need, self.have, "Close") end end))
	return r
end
-- what the row says of a thing a rank's or a recipe's quest asks for, besides where to get it
function S.forQuest(e)
	return e.quest and (e.quest >= e.all and "For the quest" or e.quest .. " for the quest") or nil
end
-- (under "You can't buy these" nothing has said yet how you get it)
function S.under(item, tight) local words = Q.partWords(item, tight) return Q.canBuy(item) and Q.underHead(words) or words end
local ROW, HEAD = 42, 38
function layShop()
	local skin, W = NR.skin(), S.w
	local lines, h, s = S.lines, S.tall, S.scroll
	local sum, fits = 0, 0
	for i = #lines, 1, -1 do sum = sum + (lines[i].head and HEAD or ROW) if sum > h then break end fits = fits + 1 end
	s.visible, s.span = math.max(1, fits), h
	s:set(#lines)
	local y, k = 0, 0
	for i = s.offset + 1, #lines do
		if y >= h then break end
		local it = lines[i]
		k = k + 1
		local r = shopRow(k)
		local e, tall = it.e, it.head and HEAD or ROW
		if it.head and y + 30 > h then k = k - 1 break end          -- (what comes below may peek in at the foot)
		r:ClearAllPoints() r:SetPoint("TOPLEFT", 0, -y) r:SetSize(W, tall)
		r.item, r.need, r.have = e and e.item or false, e and e.need or 0, e and e.have or 0
		local open = e and Q.part and Q.part.item == e.item
		r.head:SetShown(it.head and true or false)
		for _, o in ipairs({ "name", "small", "n", "price", "icon" }) do r[o]:SetShown(e and true or false) end
		r.check:SetShown(e and e.short <= 0 or false)
		r.wash:SetShown(e and (r.hot or open) or false)
		r:EnableMouse(e and true or false)
		if it.head then
			r.head:SetText(it.head) Q.face(r.head, "head")
			local words = it.less and (r.head:GetStringWidth() or 0) > W - 20 and it.less or it.head          -- (little room: fewer words, not smaller ones)
			line(r.head, words, W - 20, "head", "body") put(r.head, 0, k == 1 and 14 or 20) K.ink(r.head, skin.text)
		else
			if r.hot or open then D.fade(r.wash, "HORIZONTAL", skin.accent, open and 0.2 or 0.12, skin.accent, 0) end
			local got = e.short <= 0
			r.icon:set(P.icon(e.item), nil, skin)
			r.icon.pic:SetVertexColor(got and 0.6 or 0.95, got and 0.6 or 0.95, got and 0.6 or 0.95)
			r.n:SetText(got and ("%d"):format(e.need) or ("%d of %d"):format(e.have, e.need))
			local pay = not got and ((e.kind == "make" and Q.canBuy(e.item) or e.kind ~= "vendor" and e.kind ~= "make" and Q.orBuy(e.item)) and Q.buyWords(e.item, e.short) or e.price and coins(Q.pay(e.item, e.short, e.price))) or ""
			putRight(r.n, W - 16, ROW / 2 - (pay ~= "" and 9 or 0)) K.ink(r.n, got and skin.good or skin.text)
			r.price:SetText(pay)
			putRight(r.price, W - 16, ROW / 2 + 9) K.ink(r.price, skin.sub)
			r.check:ClearAllPoints() r.check:SetPoint("RIGHT", r.n, "LEFT", -7, 0) K.paint(r.check, skin.good)
			local room = W - 16 - 42 - math.max(r.n:GetStringWidth() or 0, r.price:GetStringWidth() or 0) - 24
			local small = got and "" or e.kind == "make" and (e.made > 0 and "Make %d extra. Its materials are listed too" or "Make %d. Its materials are listed too"):format(e.short)
				or (W >= 430 and e.kind == "vendor" and e.price and (e.tool and "You keep it  " or coins(e.price) .. " each  ") or "") .. S.under(e.item)
			local quest = not got and S.forQuest(e)
			if quest and e.kind ~= "make" then small = small ~= "" and quest .. "  " .. S.under(e.item) or quest end
			if small ~= "" and e.kind ~= "make" and not got then          -- too long for the row: the town without its zone
				r.small:SetText(small) Q.face(r.small, "small")
				if (r.small:GetStringWidth() or 0) > room then small = (quest and quest .. "  " or "") .. S.under(e.item, true) end
			end
			line(r.name, e.name, room, "body", "small", "tiny") put(r.name, 42, ROW / 2 - (small ~= "" and 9 or 0)) K.ink(r.name, got and skin.sub or skin.words.item)
			line(r.small, small, room, "small", "tiny") put(r.small, 42, ROW / 2 + 9) K.ink(r.small, skin.sub)
		end
		r:Show()
		y = y + tall
		r.low = y
	end
	for i = k + 1, #S.rows do S.rows[i].item = false S.rows[i]:Hide() end
	S.foot:SetShown(s.offset + fits < #lines)
	D.fade(S.foot, "VERTICAL", skin.ground, 1, skin.ground, 0)
end

function S.scenery(on) for _, t in ipairs({ S.pic, S.side, S.dim }) do t:SetShown(on) end end
function S.draw(page, p, skin, w, h)
	if not S.f then buildShop(page) end
	page.note:SetText(Q.scope == "step" and "What this step still needs." or "Everything you still need.")
	S.f:SetShown(p and true or false)
	S.scenery(p and not Q.partOpen() and true or false)          -- (a part's pane brings its own picture)
	if not p then return end
	local bottom = Q.placeCells(page, skin)
	local short, wide = h < 540, w >= 700
	local W, tall, g = w - 1, bottom + 96, skin.ground
	local at = SCENE[p.id]
	if type(at) == "string" and not D.places() then at = nil end
	for _, t in ipairs({ S.pic, S.side, S.dim }) do t:ClearAllPoints() t:SetPoint("TOPLEFT", 0, -1) t:SetSize(W, tall) end
	D.view(S.pic, at or (NR.travel and NR.travel.where and NR.travel.where()), W, tall)
	local n = skin.light and DAY or NIGHT
	S.pic:SetVertexColor(n[1], n[2], n[3], 1)
	S.side:SetTexCoord(0, skin.light and 0.84 or 1, 0, 0.45) K.paint(S.side, g, 1)
	D.fade(S.dim, "VERTICAL", g, 1, g, skin.light and 0.5 or 0.35)
	local y = bottom + (short and 12 or 24)
	local two = 0
	for _, m in ipairs(Q.professions()) do if m.plan and m.rank < 300 then two = two + 1 end end
	local all = S.all and two > 1
	-- how far to shop for
	local x = L
	local nextTo = p.max < 300 and p.max > p.rank and p.max or nil
	for i, v in ipairs(SCOPES) do
		local b = S.turns[i]
		local words = v[2] or nextTo and (all and "To your next training" or ("To your next training, %d"):format(nextTo))
		if v[1] == "rank" and not nextTo then b:Hide() if Q.scope == "rank" then Q.scope = "end" end
		else x = b:put(x, y, wide and words or v[1] == "step" and "This step" or v[1] == "rank" and "To " .. (nextTo or 300) or "To 300", Q.scope == v[1], skin) end
	end
	if two > 1 then
		S.both:put(0, y, all and "Showing all your crafts" or "Show all your crafts together", all, skin, "small")
		if x + S.both:GetWidth() > w - R_ then S.both:put(0, y, all and "All crafts" or "Add my others", all, skin, "small") end
		S.both:ClearAllPoints() S.both:SetPoint("TOPRIGHT", S.f, "TOPLEFT", w - R_, -y)
	else S.both:Hide() end
	local list = S.list(not all and p or nil, Q.scope)
	local lines = S.lay(list)
	S.lines = lines
	local bw = wide and math.floor(math.min(290, (w - L - R_) * 0.36)) or 0
	local top = y + 26 + (short and 8 or 14)
	local footH = wide and 0 or 60
	S.w = w - L - R_ - (wide and bw + 30 or 0)
	S.tall = h - top - (short and 14 or 26) - footH
	S.list_:ClearAllPoints() S.list_:SetPoint("TOPLEFT", L, -top) S.list_:SetSize(S.w, S.tall)
	S.list_:SetShown(#lines > 0)
	S.empty:SetShown(#lines == 0)
	S.empty:SetText(p.plan and (p.rank >= 300 and "You're at 300. There is nothing left to buy." or "Nothing to buy for this one.") or Q.lost(p) or ("%s needs no shopping. It goes up as you use it."):format(p.name))
	put(S.empty, L, top + 14) K.ink(S.empty, skin.soft)
	if S.off then S.scroll.offset, S.off = S.off, nil end
	layShop()
	-- the one you opened stays in view as the list makes room for its pane
	if Q.partOpen() and S.at ~= Q.part then
		local seen, at = false, nil
		for _, r in ipairs(S.rows) do if r:IsShown() and r.item == Q.part.item and (r.low or 0) <= S.tall - 30 then seen = true end end
		for i, l in ipairs(lines) do if l.e and l.e.item == Q.part.item then at = i end end
		if at and not seen then S.scroll.offset = math.max(0, at - 3) layShop() end
	end
	S.at = Q.partOpen() or nil
	-- what it comes to, and the one thing to press
	local b = S.block
	b:ClearAllPoints()
	b.ground:shown(wide) b.rim:shown(wide)
	local buy = wanted(list)
	local v1 = NR.auction.takes()
	local label, off, tip
	if list.count == 0 then label, off = "You have it all", true b.act = false
	elseif v1 and #buy > 0 then label = "Send it to Auctionator" b.act = function()
		local did = S.send(list)
		NR.auction.tell(did, nil, LIST)
		if not did then S.say(list) end
	end
	else label, tip = "Write it in my chat", "Just for you: nobody else sees it." b.act = function() S.say(list) end end
	b:SetShown(#lines > 0)
	for _, o in ipairs({ b.top, b.n, b.word, b.note, b.rule }) do o:SetShown(wide) end
	b.chat:SetShown(wide and v1 and #buy > 0 and list.count > 0 or false)
	for _, l in ipairs(b.lines) do l[1]:SetShown(wide) l[2]:SetShown(wide) end
	b.go:ClearAllPoints()
	S.sum:SetShown(not wide and #lines > 0)
	if not wide then
		S.sum:SetText(list.count == 0 and "" or S.costWords(list, true) or S.toGet(list))
		Q.fit(S.sum, w - L - R_ - 240, { "body", "small", "tiny" })
		put(S.sum, L + 238, h - 48) K.ink(S.sum, skin.soft)
		b:SetPoint("TOPLEFT", L, -(h - 66)) b:SetSize(w - L - R_, 36)      -- (level with the pane's own button)
		b.go:SetPoint("LEFT") b.go:SetWidth(220) b.go:SetHeight(36) b.go:set(label, off, tip)
		return
	end
	b:SetPoint("TOPLEFT", w - R_ - bw, -top)
	b:dress(skin, "warm")
	b.top:SetText(all and "For all your crafts" or "For " .. p.name) put(b.top, 18, 24) K.ink(b.top, skin.soft)
	local one          -- (one thing: how many of it; more: how many kinds)
	for _, e in ipairs(list) do if list.count == 1 and e.short > 0 and e.kind ~= "make" then one = e end end
	b.n:SetText(one and one.short or list.count) Q.face(b.n, "clock", 50) put(b.n, 16, 64) K.ink(b.n, skin.title)
	b.word:SetText(one and one.name .. "\nstill to get" or "kinds of materials\nstill to get") b.word:SetWordWrap(false) Q.fit(b.word, bw - 16 - (b.n:GetStringWidth() or 40) - 30, { "body", "small", "tiny" }) b.word:ClearAllPoints() b.word:SetPoint("LEFT", b.n, "RIGHT", 14, 0) K.ink(b.word, skin.text)
	local at = 108
	b.rule:ClearAllPoints() b.rule:SetPoint("TOPLEFT", 18, -at) b.rule:SetPoint("TOPRIGHT", -18, -at) K.paint(b.rule, skin.line, 0.16)
	local sums = {}
	if list.vendorCost > 0 then sums[#sums + 1] = { "From vendors", coins(list.vendorCost) } end
	if list.houseCost > 0 then sums[#sums + 1] = { "The rest, if you buy it", coins(list.houseCost) } end
	if #sums == 2 then sums[3] = { "All together", coins(list.cost), true } end
	for i, l in ipairs(b.lines) do
		local v = sums[i]
		l[1]:SetText(v and v[1] or "") l[2]:SetText(v and v[2] or "")
		if v then
			at = at + 24
			put(l[1], 18, at - 4) putRight(l[2], bw - 18, at - 4)
			K.ink(l[1], v[3] and skin.text or skin.sub) K.ink(l[2], v[3] and skin.title or skin.soft)
		end
	end
	local note = ""
	if list.count == 0 then note = "Everything for this is in your bags or bank."
	elseif not Q.priced() then note = Q.priceHint()
	elseif list.blank > 0 then note = ("No price seen yet for %s."):format(list.blank == 1 and "one of them" or list.blank .. " of them") end
	local own = 0
	for _, e in ipairs(list) do if e.kind == "make" and e.short > 0 then own = own + 1 end end
	if P.held and p and P.held[p.id] and not all and list.count > 0 then note = Q.shared(p) .. note end
	if own > 0 then note = ("And %d to make yourself."):format(own) .. (note ~= "" and " " or "") .. note end
	if v1 and #buy > 0 and list.count > 0 then note = note .. (note ~= "" and " " or "") .. "At the auction house, the button searches for all of it at once." end
	b.note:SetText(note) b.note:SetWidth(bw - 36)
	b.note:ClearAllPoints() b.note:SetPoint("TOPLEFT", 18, -(at + 16)) K.ink(b.note, skin.sub)
	at = at + 16 + (note ~= "" and (b.note:GetStringHeight() or 18) + 16 or 0)
	b.go:SetPoint("TOPLEFT", 18, -at) b.go:SetWidth(bw - 36) b.go:SetHeight(K.PRIMARY_H) b.go:set(label, off, tip)
	at = at + 44
	if b.chat:IsShown() then b.chat:ClearAllPoints() b.chat:SetPoint("TOP", b, "TOP", 0, -at) if b.chat.style then b.chat:style(skin) end at = at + 30 end
	b:SetSize(bw, at + 4)
end
Q.parts.shop = { cells = true, draw = function(...) S.draw(...) if Q.partOpen() then Q.showPane(Q.partDetail(Q.part)) end end, show = function(_, on) if S.f and not on then S.f:Hide() S.scenery(false) end end }

-- ---------------------------------------------------------------- recipes
local FILTERS = { { "points", "You know", "Known" }, { "learn", "You can learn", "Learn" }, { "all", "All recipes", "All" } }
V.filter, V.query, V.offset = false, "", 0          -- (false: the page opens on what helps most, see V.first)
function V.pick(id, spell) Q.pick(id) V.sel, V.filter, V.query, V.jump = spell, "all", "", true Q.turn("book") end

-- The recipes a filter lets through, by the skill they are learned at.
function V.list(p, filter, query)
	local out = {}
	query = (query or ""):lower()
	for spell, r in pairs(p.plan.recipes) do
		local known, on = P.known(p.id, spell), true
		if query ~= "" then on = r[1]:lower():find(query, 1, true) ~= nil
		elseif filter == "points" then on = known and r[2] <= p.rank
		elseif filter == "learn" then on = not known and r[2] <= p.rank end
		if on then out[#out + 1] = { spell = spell, r = r, known = known } end
	end
	table.sort(out, function(a, b)
		if a.r[2] ~= b.r[2] then
			if filter == "all" or query ~= "" then return a.r[2] < b.r[2] end
			return a.r[2] > b.r[2]                      -- (the newest first where it is about now)
		end
		if a.r[1] ~= b.r[1] then return a.r[1] < b.r[1] end
		return a.spell < b.spell
	end)
	return out
end

-- What to look at first: what you can make while that gives points, what you can learn when it doesn't.
function V.first(p)
	local learn = false
	for spell, r in pairs(p.plan.recipes) do
		if r[2] <= p.rank then
			local known = P.known(p.id, spell)
			if known and p.rank < r[6] then return "points" end
			if not known then learn = true end
		end
	end
	return learn and "learn" or "points"
end

-- What to start with, and why: the training you have run into, or the recipe your next step uses. Then what is good for
-- you besides. Each is a row of its own; the third answer says that your next step needs nothing new.
function V.picks(p, filter, items)
	local learn, first, extra = filter == "learn", nil, nil
	local function row(spell, r, why, short)
		if r and r[2] <= p.rank and P.known(p.id, spell) ~= learn then return { spell = spell, r = r, known = not learn, pick = why, brief = short } end
	end
	local now, capped
	for _, it in ipairs(items or {}) do
		if it.stop then if it.lit then capped = it end elseif it.state == "now" then now = it end
	end
	local set = false
	if capped then
		local t = todo(p, nil, capped, P.teacher(p.id, p.rank, p.max))
		first = { spell = "train", train = capped, r = { t.head, 0, 0, 0, 0, 0, false, nil, {} }, pick = t.say, brief = ("Your skill stops at %d until you do."):format(p.max) }
	elseif now and p.rank < 300 then
		local spell = now.info and now.info.spell or now.c[3]
		local r = p.plan.recipes[spell]
		if r and learn then
			local s, held = Q.sources(p.id, r)[1], P.recipeHeld(p.id, spell)
			first = row(spell, r, held and Q.heldWords(held, r[1]) or "Your next step needs it. " .. (s and Q.learnAt(s) or ""), held and (held == "bag" and "You carry it. Use it" or "It is in your bank") or "Your next step needs it")
			set = P.known(p.id, spell)
		elseif r then first = row(spell, r, "Your next step. " .. V.chance(r, p.rank), "Your next step") end
	end
	local w = Q.worth(p)
	if w and not (first and first.spell == w.spell) then
		extra = row(w.spell, w.r, w.kind == "wear" and "Better than what you wear now" or ("Sells for about %s more than its materials"):format(coins(w.money or 0)))
		if extra then extra.wear = w.kind == "wear" end
	end
	return first, extra, set
end

-- What a recipe still does for your skill, in one short line.
function V.chance(r, rank)
	local key = colourOf(r, rank)
	local function til(n) return math.min(300, n) end
	return key == "orange" and ("A point every time until %d"):format(til(r[4])) or key == "yellow" and ("A point most times until %d"):format(til(r[5]))
		or key == "green" and ("A point now and then until %d"):format(til(r[6])) or "No more points"
end

-- "You know" goes by how well each one still raises your skill, so the headings say what the colours mean.
local GIVES = { { "orange", "A point every time" }, { "yellow", "A point most times" }, { "green", "A point now and then" }, { "grey", "No more points" } }
local function atLimit(p) return (p.max or 0) > 0 and p.max < 300 and p.rank >= p.max end
local function firstLines(p, filter, lines, list)
	local first, extra, set = V.picks(p, filter, V.items)
	local taken = {}
	if filter == "points" and not P.knownList(p.id) then lines[1] = { note = ("Open your %s window once, so I can see what you know."):format(p.name) } end
	if set and #list > 0 then lines[1] = { note = "You have what your next step needs. These are extra." } end
	for _, it in ipairs({ first or false, extra or false }) do
		if it then
			lines[#lines + 1] = { head = it == first and "Start with this" or it.wear and "An upgrade for you" or "Good to sell", top = true }
			lines[#lines + 1], taken[it.spell] = it, true
		end
	end
	return taken
end
function V.make(p, list)
	local lines = {}
	local taken = firstLines(p, "points", lines, list)
	for _, g in ipairs(GIVES) do
		local head = { head = g[2], dot = g[1] }
		for _, it in ipairs(list) do
			if not taken[it.spell] and colourOf(it.r, p.rank) == g[1] then
				if #head == 0 then lines[#lines + 1] = head end
				head[#head + 1], lines[#lines + 1], it.bare = it, it, true
			end
		end
	end
	return lines
end

-- "You can learn" goes by where you have to go: every town with who teaches or sells it there, the nearest first,
-- then what mobs drop, then what nobody can promise you. Who has several stands over them, once.
local ANY = { trainer = { 0, "At a trainer" }, quest = { 2.5e8, "From a quest" } }          -- (inside a dungeon nobody is near)
local LAST = { drop = { 1e8, "Dropped by enemies" }, dungeon = { 1.2e8, "From dungeon bosses" }, chest = { 1.4e8, "Found in chests" }, world = { 2e8, "Rare finds, try the auction house" }, unknown = { 4e8, "I don't know where yet" } }
local HELD = { bag = { -2, "You carry these recipes. Use them" }, bank = { -1, "These recipes are in your bank" } }
function V.group(p, list)
	local groups, order, lines = {}, {}, {}
	local taken = firstLines(p, "learn", lines, list)
	for _, it in ipairs(list) do if not taken[it.spell] then
		it.src = it.src or Q.sources(p.id, it.r)
		local s = it.src[1] or { kind = "unknown" }
		local held = P.recipeHeld(p.id, it.spell)
		if held then it.src, s = { { kind = "held" } }, { kind = held } end
		local last = held and HELD[held] or s.wall and { 2.6e8, "Behind the walls of " .. s.wall } or s.kind == "theirs" and { 3e8, Q.learnAt(s) } or LAST[s.kind] or not Q.placeOf(s) and (ANY[s.kind] or LAST.unknown)
		local words = last and last[2] or Q.placeOf(s)
		local g = groups[words]
		if not g then
			g = { head = words, at = last and last[1] or P.yards(s.map, s.x, s.y) or 1e7, place = not last }
			groups[words], order[#order + 1] = g, g
		end
		if not last then g.at = math.min(g.at, P.yards(s.map, s.x, s.y) or 1e7) end
		it.town = not last
		g[#g + 1] = it
	end end
	for _, g in ipairs(order) do          -- a town that only has recipes with no points left in them is no trip to make first
		local worth = false
		for _, it in ipairs(g) do if p.rank < it.r[6] then worth = true end end
		if g.place and not worth then g.at = g.at + 4e7 end
	end
	table.sort(order, function(a, b)
		if a.at ~= b.at then return a.at < b.at end
		if #a ~= #b then return #a > #b end
		return a.head < b.head
	end)
	for _, g in ipairs(order) do
		lines[#lines + 1] = g
		local whos, by, alone = {}, {}, {}
		for _, it in ipairs(g) do
			local s = it.src[1]
			local key = g.place and (s.kind == "vendor" or s.kind == "trainer") and s.name and s.kind .. s.name .. (Q.coordsOf(s) or "")
			if key then
				local w = by[key]
				if not w then w = { s = s, good = 0 } by[key], whos[#whos + 1] = w, w end
				w[#w + 1] = it
				if p.rank < it.r[6] then w.good = w.good + 1 end
			else alone[#alone + 1] = it end
		end
		for i = #whos, 1, -1 do if #whos[i] == 1 then table.insert(alone, 1, whos[i][1]) table.remove(whos, i) end end
		table.sort(whos, function(a, b) if a.good ~= b.good then return a.good > b.good end if #a ~= #b then return #a > #b end return a.s.name < b.s.name end)
		local function add(list, under)          -- (the ones that still give points go first)
			for _, grey in ipairs({ false, true }) do for _, it in ipairs(list) do if (p.rank >= it.r[6]) == grey then it.under = under lines[#lines + 1] = it end end end
		end
		for _, w in ipairs(whos) do
			lines[#lines + 1] = { who = w.s.name .. (w.s.kind == "vendor" and " sells " or " teaches ") .. (#w == #g and "them" or "these"), at = Q.coordsOf(w.s) or "" }
			add(w, "who")
		end
		if #whos > 0 and #alone > 1 then lines[#lines + 1] = { who = "From others here", at = "" } end
		add(alone, g.place and "town" or "last")
	end
	return lines
end
-- the line under a recipe's name: who has it and where, or what it still does for you
function V.hasMats(r)
	for _, m in ipairs(r[9]) do local _, got = P.owned(m[1]) if got < m[2] then return false end end
	return #r[9] > 0
end
local RIGHT = { trainer = "Trainer", vendor = "Vendor", quest = "Quest", drop = "Drop", world = "Rare drop", dungeon = "Dungeon boss", chest = "Chest" }
function V.words(p, it, tight)
	local skin, r = NR.skin(), it.r
	if it.pick then return it.pick, "" end
	if it.bare then return "", V.hasMats(r) and (tight and "Have it all" or "You have the materials") or "" end
	if not it.under then return "", it.known and (tight and "Known" or "You know it") or "" end
	it.src = it.src or Q.sources(p.id, r)
	local s = it.src[1] or { kind = "unknown" }
	local more = #it.src > 1 and it.src[2].name and #it.src - 1 or 0
	local right = RIGHT[s.kind] or ""
	if s.kind == "drop" and (s.chance or 0) > 0 then right = Q.percent(s.chance) .. " a kill"
	elseif s.kind == "trainer" and (s.cost or 0) > 0 then right = "Trainer, " .. coins(s.cost)
	elseif s.kind == "vendor" and s.few then right = "Vendor, only a few"
	elseif P.late(s) and s.when:find(" only$") then right = s.when
	elseif s.feast then right = "Holiday quest" end
	if it.under == "who" then return "", s.kind == "trainer" and (s.cost or 0) > 0 and coins(s.cost) or right ~= RIGHT[s.kind] and s.kind == "vendor" and s.few and "Only a few" or right ~= RIGHT[s.kind] and right or "" end
	if it.under == "last" and right == RIGHT[s.kind] then right = "" end          -- (the heading has said it)
	if not (s.name or s.title) then return (s.kind == "world" or s.kind == "dungeon" or s.kind == "chest") and Q.learnAt(s) or "", right end
	local who = s.kind == "quest" and s.title or s.name          -- (who gives the quest stands in the pane)
	local at = it.town and Q.coordsOf(s) and tint(skin.sub, "  " .. Q.coordsOf(s)) or "  " .. Q.spotWords(s, tight)
	if tight and P.late(s) then who, right = s.when, RIGHT[s.kind] or "" end          -- (what stands in the way has to fit first)
	return tint(skin.soft, who) .. at .. (more > 0 and not tight and tint(skin.dim, ("  and %d more"):format(more)) or ""), right
end

local layBook
-- What the dots say, in one quiet line over the list; a shorter opening where there is little room.
local KEY = { { "orange", "always" }, { "yellow", "often" }, { "green", "rarely" }, { "grey", "never" } }
local function layKey(y, room, skin)
	local k = V.key
	k:ClearAllPoints() k:SetPoint("TOPLEFT", L, -y) k:SetSize(room, 18)
	Q.face(k.lead, "tiny") K.ink(k.lead, skin.dim)
	local x, wide = 0, 0
	for i, v in ipairs(KEY) do
		local o = k[i]
		o.t:SetText(v[2]) Q.face(o.t, "tiny") K.ink(o.t, skin.sub)
		K.paint(o.dot, dotHue(skin, v[1]))
		wide = wide + 14 + (o.t:GetStringWidth() or 0) + 16
	end
	local lead
	for _, words in ipairs({ "Gives a skill point", "Skill up" }) do
		k.lead:SetText(words)
		lead = (k.lead:GetStringWidth() or 0) + 14
		if lead + wide - 16 <= room then break end
	end
	k.lead:SetShown(lead + wide - 16 <= room)
	if k.lead:IsShown() then x = lead end
	for i = 1, #KEY do
		local o = k[i]
		o.dot:ClearAllPoints() o.dot:SetPoint("CENTER", k, "LEFT", math.floor(x + 4.5), 0)
		o.t:ClearAllPoints() o.t:SetPoint("LEFT", k, "LEFT", math.floor(x + 14.5), 0)
		x = x + 14 + (o.t:GetStringWidth() or 0) + 16
	end
end
local function buildBook(page)
	local f = CreateFrame("Frame", nil, page)
	V.f = f
	f:SetAllPoints()
	V.turns = {}
	for i, v in ipairs(FILTERS) do
		V.turns[i] = turnButton(f, function(key) V.filter, V.sel, V.offset, V.query, V.near = key, nil, 0, "", key == "all" if V.search.SetText then V.search:SetText("") end B.redraw() end)
		V.turns[i].key = v[1]
	end
	local e = CreateFrame("EditBox", nil, f)
	V.search = e
	e:SetHeight(28)
	if e.SetAutoFocus then e:SetAutoFocus(false) end
	if e.SetMaxLetters then e:SetMaxLetters(40) end
	if e.SetTextInsets then e:SetTextInsets(33, 10, 0, 0) end
	e.icon = K.glyph(e, "search", 14)
	e.icon:SetPoint("CENTER", e, "LEFT", 18, 0)
	e.hint = K.text(e, "small")
	e.hint:SetPoint("LEFT", 33, 0)
	e.hint:SetText("Find a recipe")
	e.focused = false
	function e.look(self)
		local skin = NR.skin()
		K.glassPiece(self, "well", "panel", 24, 8, "BACKGROUND", 1):set(nil, 0, 0, 0, skin.light and 0.09 or 0.38)
		local l = self.focused and skin.accent or skin.line
		K.glassPiece(self, "edge", "rim", 24, 8, "BORDER", 1):set(nil, l[1], l[2], l[3], self.focused and 0.7 or 0.1)
		K.paint(self.icon, self.focused and skin.accent or skin.sub)
		if self.SetTextColor then K.ink(self, skin.text) end
		K.ink(self.hint, skin.dim)
		if self.SetFont then local t = K.typeOf("small", skin) K.setFont(self, t[1], t[2]) end
	end
	e:SetScript("OnEscapePressed", function(self) if V.query ~= "" then self:SetText("") V.query, V.offset = "", 0 B.redraw() elseif self.ClearFocus then self:ClearFocus() end end)
	e:SetScript("OnEnterPressed", function(self) if self.ClearFocus then self:ClearFocus() end end)
	e:SetScript("OnTextChanged", function(self, user)
		local words = self.GetText and self:GetText() or ""
		self.hint:SetShown(words == "")
		if user and words ~= V.query then V.query, V.sel, V.offset = words, nil, 0 B.redraw() end
	end)
	e:SetScript("OnEditFocusGained", function(self) self.focused = true self:look() end)
	e:SetScript("OnEditFocusLost", function(self) self.focused = false self:look() end)
	V.box = CreateFrame("Frame", nil, f)
	if V.box.SetClipsChildren then V.box:SetClipsChildren(true) end
	V.scroll = K.scroller(V.box, 1, function() layBook() end)
	V.scroll:place(2, 4, -2)
	V.empty = K.text(f, "body")
	V.key = CreateFrame("Frame", nil, f)
	V.key.lead = K.text(V.key, "tiny")
	V.key.lead:SetPoint("LEFT", 0, 0)
	for i = 1, #KEY do V.key[i] = { dot = D.mark(V.key, "gem", 9, "ARTWORK", 1), t = K.text(V.key, "tiny") } end
	V.veil = CreateFrame("Frame", nil, V.box)
	V.veil:SetAllPoints() V.veil:SetFrameLevel((V.box:GetFrameLevel() or 1) + 12)
	V.foot = K.flat(V.veil, "OVERLAY")
	V.foot:SetPoint("BOTTOMLEFT") V.foot:SetPoint("BOTTOMRIGHT", -12, 0) V.foot:SetHeight(46)
end

local LINE, BARE, TOWN, WHO, NOTE = 46, 31, 46, 28, 34
local function tallOf(it) return it.head and TOWN or it.who and WHO or it.note and NOTE or (it.pick or it.under and it.under ~= "who") and LINE or BARE end
local function bookRow(i)
	local r = V.rows[i]
	if r then return r end
	r = CreateFrame("Button", nil, V.box)
	V.rows[i] = r
	r.wash = K.flat(r, "BACKGROUND")
	r.wash:SetAllPoints()
	r.at = K.text(r, "small", "OVERLAY", "RIGHT")
	r.dot = D.mark(r, "gem", 10, "ARTWORK", 1)
	r.name, r.right, r.small, r.head = K.text(r, "body"), K.text(r, "small", "OVERLAY", "RIGHT"), K.text(r, "small"), K.text(r, "head")
	for _, k in ipairs({ "at", "name", "right", "small", "head" }) do r[k]:SetWordWrap(false) end
	r.hot, r.it, r.room, r.x = false, false, 0, 0
	r:SetScript("OnClick", NR.timed(function(self) if self.it then V.sel, Q.part = self.it.spell, nil B.redraw() end end))
	r:SetScript("OnEnter", function(self) self.hot = true layBook() end)
	r:SetScript("OnLeave", function(self) self.hot = false layBook() end)
	return r
end
function layBook()
	local skin, s, W, p, lines = NR.skin(), V.scroll, V.w, V.p, V.lines
	local sum, fits = 0, 0
	for i = #lines, 1, -1 do sum = sum + tallOf(lines[i]) if sum > V.tall then break end fits = fits + 1 end
	s.visible, s.span = math.max(1, fits), V.tall
	s:set(#lines)
	V.offset = s.offset
	local role = "body"          -- one size for every name in view
	local k, y, slim = 0, 0, W < 460
	for i = s.offset + 1, #lines do
		local it = lines[i]
		local tall = tallOf(it)
		local after = lines[i + 1]
		if y >= V.tall or not it.spell and y + tall + (after and after.who and 14 or 16) > V.tall then break end          -- (a row may peek in at the foot, a lone heading does not)
		k = k + 1
		local r, on = bookRow(k), it.spell and it.spell == (V.showing and V.showing.spell)
		r.it = it.spell and it or false
		r:EnableMouse(it.spell and true or false)
		r:ClearAllPoints() r:SetPoint("TOPLEFT", 0, -y) r:SetSize(W, tall)
		y = y + tall
		r.wash:SetShown(on or it.spell and r.hot or false)
		r.head:SetShown(not it.spell)
		for _, o in ipairs({ "name", "small" }) do r[o]:SetShown(it.spell and true or false) end
		r.right:SetText("")
		r.at:SetShown(it.spell and not (it.under or it.bare or it.pick) or false)          -- (its number only where the list goes by it)
		r.dot:SetShown(it.dot or it.spell and not it.pick and not it.bare and it.r[2] <= p.rank or false)          -- (a dot is about now: nothing to say for what you can't learn yet)
		if it.head then
			local mid = TOWN / 2 + 5
			local X = it.dot and L + 20 or L
			if #it > 0 then r.right:SetText(it.dot and #it or plural(#it, "recipe")) Q.face(r.right, "small") putRight(r.right, W - 16, mid + 1) K.ink(r.right, skin.sub) end
			if it.dot then r.dot:ClearAllPoints() r.dot:SetPoint("CENTER", r, "TOPLEFT", L + 5, -mid) K.paint(r.dot, dotHue(skin, it.dot)) end
			line(r.head, it.head, W - 16 - X - (r.right:GetStringWidth() or 0) - 14, "head", "body", "small") put(r.head, X, mid)
			K.ink(r.head, it.place and skin.words.place or skin.text)
		elseif it.who then
			line(r.head, it.who .. (it.at ~= "" and tint(skin.sub, "  " .. it.at) or ""), W - 16 - L - 40, "small", "tiny") put(r.head, L, WHO / 2 - 2) K.ink(r.head, skin.soft)
		elseif it.note then
			line(r.head, it.note, W - 16 - L, "small", "tiny") put(r.head, L, NOTE / 2 + 2) K.ink(r.head, skin.warm)
		else
			if on or r.hot then D.fade(r.wash, "HORIZONTAL", skin.accent, on and 0.2 or 0.1, skin.accent, 0) end
			local late = it.r[2] > p.rank
			local mid, numbers = tall == LINE and 15 or BARE / 2, r.at:IsShown()
			local X = numbers and L + 56 or it.pick and L or L + 20
			r.at:SetText(it.r[2]) putRight(r.at, L + 26, mid) K.ink(r.at, on and skin.head or skin.sub)
			r.dot:ClearAllPoints() r.dot:SetPoint("CENTER", r, "TOPLEFT", numbers and L + 42 or L + 5, -mid)
			K.paint(r.dot, dotHue(skin, colourOf(it.r, p.rank)))
			local small, right = V.words(p, it, slim)
			line(r.right, W < 330 and not it.bare and "" or right, W * 0.4, "small", "tiny") putRight(r.right, W - 16, mid)
			K.ink(r.right, it.bare and skin.good or skin.sub)
			line(r.small, small, W - 16 - X, "small")
			if it.brief and (r.small:GetStringWidth() or 0) > W - 16 - X then small = it.brief end
			line(r.small, small, W - 16 - X, "small", "tiny") put(r.small, X, 33) K.ink(r.small, it.pick and skin.good or skin.sub)
			r.room = W - 16 - (r.right:GetStringWidth() or 0) - 14 - X
			r.slim, r.x = slim or false, X
			r.name:SetWidth(0) r.name:SetText(it.r[1]) Q.face(r.name, "body")
			if (r.name:GetStringWidth() or 0) > r.room then role = "small" end
			put(r.name, X, small == "" and tall == LINE and tall / 2 or mid)
			K.ink(r.name, (on or r.hot) and skin.text or late and skin.sub or skin.soft)
		end
		r:Show()
	end
	V.foot:SetShown(s.offset + fits < #lines)
	D.fade(V.foot, "VERTICAL", skin.ground, 1, skin.ground, 0)
	for i = 1, k do
		local r = V.rows[i]
		Q.face(r.name, role)
		if r.slim and r.it and (r.name:GetStringWidth() or 0) > r.room then r.right:SetText("") r.room = W - 16 - r.x end          -- (small: the name before the word at its right)
		if (r.name:GetStringWidth() or 0) > r.room then r.name:SetWidth(math.max(20, r.room)) end          -- (the pane has it in full)
	end
	for i = k + 1, #V.rows do V.rows[i].it = false V.rows[i]:Hide() end
end

-- What the pane says about one recipe.
function V.detail(p, it)
	if it.train then return Q.detail(p, it.train) end
	local skin = NR.skin()
	local W, r = skin.words, it.r
	local src = Q.sources(p.id, r)
	local first = src[1] or { kind = "unknown" }
	local held = not it.known and P.recipeHeld(p.id, it.spell) or nil
	local key, late = colourOf(r, p.rank), r[2] > p.rank
	local where = SCENE[p.id]
	if type(where) == "string" and not D.places() then where = nil end
	local t = { title = r[1], icon = Q.pictureOf(r[8], it.spell), scene = where or NR.travel and NR.travel.where and NR.travel.where() or 0 }
	t.sub = ("Skill %d. "):format(r[2]) .. (it.known and tint(skin.good, "You know it") or late and ("You can learn it in %s"):format(plural(r[2] - p.rank, "point")) or held and tint(skin.good, held == "bag" and "You carry the recipe" or "The recipe is in your bank") or first.only and "Only " .. first.only .. " can learn it"
		or src.standing and (src.standing[2] or "") ~= "" and "You must be " .. src.standing[2] .. " first" or first.name and "You can learn it now" or Q.learnAt(first))
	-- what it does for your skill: the four colours the game gives it
	local function c(k, words) return tint(hue(skin, k), words) end
	t.a = late and ("It gives points until %d"):format(math.min(300, r[6])) or c(key, (V.chance(r, p.rank)))
	t.b = not late and key ~= "grey" and atLimit(p) and tint(skin.warm, ("After you train. Your skill stops at %d now"):format(p.max)) or not late and (key == "orange" or key == "yellow") and r[key == "orange" and 4 or 5] < 300 and tint(skin.sub, r[6] <= 300 and ("Then less often, and none from %d"):format(r[6]) or "Then less often") or nil
	local rows, short = {}, 0
	for _, m in ipairs(r[9]) do
		local item, need = m[1], m[2]
		local bags, got = P.owned(item)
		local miss = got < need
		if miss then short = short + 1 end
		local price = P.price(item)
		rows[#rows + 1] = Q.partRow(item, p.plan.items[item] or ("item " .. item), math.min(got, need), need, got > bags and bags < need and got - bags or 0, price and Q.pay(item, math.max(1, need - got), price))
	end
	t.head, t.rows, t.pitch = (r[11] or 1) > 1 and ("Makes %d, and takes"):format(r[11]) or "What it takes", rows, 40
	t.tail, t.tailTone = short == 0 and "You have it all" or plural(short, "kind") .. " to get", short == 0 and "good" or "warm"
	if not it.known and not held then Q.learnFirst(t, src) end
	local sale = Q.canBuyRecipe(r)
	local note = (it.known or held or first.name) and "" or Q.learnLong(first, r[1], W, not sale)
	if held then
		note = late and ("You have the recipe for %s already%s. You can use it at skill %d. "):format(r[1], held == "bank" and ", in your bank" or "", r[2]) or Q.heldWords(held, r[1]) .. " "
		first = { kind = "held", only = first.only }
	end
	if not it.known and first.few then note = note .. "They carry only a few at a time. " end
	if not it.known and first.only then note = note .. ("Only %s can learn it. "):format(first.only) end
	if not it.known then note = note .. Q.asks(p, first) .. Q.caution(first) .. (first.wall and sale and "Try the auction house. " or "") end
	if not it.known and first.when then note = note .. first.when .. ". " end
	if not it.known and first.feast then note = note .. "The quest is only there during its holiday. " end
	if not it.known and src.standing then
		note = note .. (src.standing[1] and src.standing[2] and ("You need to be %s with the %s first. "):format(src.standing[2], (src.standing[1]:gsub("^The ", ""))) or "Their faction has to like you enough first. ")
	end
	local gain = Q.priced() and profit(p.plan, r)
	if gain then note = note .. (gain > 0 and ("Selling one earns about %s after its materials."):format(tint(skin.good, coins(gain))) or ("Selling one loses about %s, so make it for the points."):format(coins(-gain))) end
	t.note = note
	if not it.known and not held then t.primary = Q.toLearn(p, first, it.spell) end
	return t
end

function V.draw(page, p, skin, w, h, _, items)
	if not V.f then buildBook(page) end
	page.note:SetText("Every recipe, and where to learn it.")
	V.f:Show()
	V.p, V.items = p, items
	local bottom = Q.placeCells(page, skin)
	local short = h < 540
	local y = bottom + (short and 14 or 26)
	local plan = p and p.plan
	for _, o in ipairs({ V.box, V.search, V.key }) do o:SetShown(plan and true or false) end
	V.empty:SetShown(not plan) 
	if not plan then
		for _, b in ipairs(V.turns) do b:Hide() end
		V.empty:SetText(p and Q.lost(p) or p and ("%s has no recipes. It goes up as you use it."):format(p.name) or "")
		put(V.empty, L, y + 14) K.ink(V.empty, skin.soft)
		local now, lit          -- (no recipes: the pane keeps to the step you are on)
		for _, i in ipairs(items or {}) do if i.lit then lit = i elseif i.state == "now" then now = i end end
		return Q.showPane(Q.detail(p, lit or now))
	end
	V.search:ClearAllPoints() V.search:SetPoint("TOPLEFT", L, -y) V.search:SetWidth(w - L - R_)
	V.search:look()
	if V.search.GetText and V.search:GetText() ~= V.query and not V.search.focused then V.search:SetText(V.query) end
	V.search.hint:SetShown(V.query == "")
	local filter = V.filter or V.first(p)
	local make = filter == "points" and V.query == ""
	local list = V.list(p, filter, V.query)
	y = y + 36
	local x = L
	local role, total = "body", 0
	for _, v in ipairs(FILTERS) do V.turns[1].text:SetText(v[2]) Q.face(V.turns[1].text, "body") total = total + (V.turns[1].text:GetStringWidth() or 0) + 24 end
	local slim = total > w - L - R_ + 24
	for i, v in ipairs(FILTERS) do x = V.turns[i]:put(x, y, slim and v[3] or v[2], V.query == "" and filter == v[1], skin, role) end
	V.key:SetShown(not make)          -- (there the headings say it)
	if not make then layKey(y + 30, w - L - R_, skin) end
	y = y + (make and 32 or 57)
	V.out, V.w, V.tall = list, w - B.SHEET_R, h - y - 22
	V.lines = make and V.make(p, list) or filter == "learn" and V.query == "" and V.group(p, list) or list
	V.box:ClearAllPoints() V.box:SetPoint("TOPLEFT", 0, -y) V.box:SetSize(V.w, V.tall)
	V.showing = nil
	for i, it in ipairs(V.lines) do if it.spell and it.spell == V.sel then V.showing = it if V.jump then V.offset = math.max(0, i - 4) end end end
	if V.near then                              -- all of them open at your own skill
		for i, it in ipairs(list) do if not V.showing and it.r[2] >= p.rank then V.showing, V.sel, V.offset = it, it.spell, math.max(0, i - 4) end end
	end
	V.jump, V.near = nil, nil
	for _, it in ipairs(V.lines) do if not V.showing and filter == "learn" and it.spell and (it.pick or p.rank < it.r[6]) then V.showing = it end end
	for _, it in ipairs(V.lines) do if not V.showing and it.spell then V.showing = it end end
	V.scroll.offset = V.offset
	layBook()
	-- nothing to list: said under what to start with, if there is room. A note says it alone
	local bare, under = #list == 0, 0
	for _, it in ipairs(V.lines) do under = under + tallOf(it) if it.note then bare = false end end
	if under > 0 and under + 60 > V.tall then bare = false end
	V.empty:SetShown(bare)
	if bare then
		V.empty:SetText(V.query ~= "" and "No recipe by that name." or filter == "learn" and "You know every recipe you can learn right now." or "You don't know any of its recipes yet.")
		V.empty:SetWidth(w - L - R_)
		put(V.empty, L, y + under + (under > 0 and 24 or 14)) K.ink(V.empty, skin.soft)
	end
	Q.showPane(Q.partOpen() and Q.partDetail(Q.part) or V.showing and V.detail(p, V.showing) or { title = p.name, sub = "", scene = 0, plain = true })
end
Q.parts.book = { cells = true, draw = function(...) return V.draw(...) end, show = function(_, on) if V.f and not on then V.f:Hide() end end }
