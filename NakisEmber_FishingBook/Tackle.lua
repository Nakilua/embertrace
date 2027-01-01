-- The tackle box. What you fish with, drawn as a rig, and what it adds up to; what is worth getting next; every lure
-- and whatever else helps; the one button that does it all, step by step; and the Sunday contest with the quests about
-- fishing. A piece that lies in your bags counts as yours: most of the time you read this with a sword in your hand.
local NR = _G.EmbertraceFishingHost
if not NR or not NR.kit then return end
local K, F = NR.kit, NR.fishing
local J = F.j
local B, W = J.book, J.know
local floor, max, min, abs = math.floor, math.max, math.min, math.abs

-- ---------------------------------------------------------------- drawing
-- One stroke of the pen through x, y, w, x, y, w ... (right and down from the frame's corner, w how broad there): short
-- pieces laid end to end, two and two sharing their corners, so a line can bend and thin as a drawn one. A light stroke is
-- ink thinned with paper and not see-through: where two pieces meet nothing gets darker.
local thin = {}
local function thinned(ink, a)
	local by = thin[ink]
	if not by then by = {} thin[ink] = by end
	if not by[a] then
		local c, p = J.c(ink), J.c("paper")
		by[a] = CreateColor(p[1] + (c[1] - p[1]) * a, p[2] + (c[2] - p[2]) * a, p[3] + (c[3] - p[3]) * a, 1)
	end
	return by[a]
end
local nx, ny = {}, {}
local function pen(f, at, ink, a, sub, keep)
	local c, n = thinned(ink, a), #at / 3
	local round = n > 3 and abs(at[1] - at[n * 3 - 2]) + abs(at[2] - at[n * 3 - 1]) < 0.1      -- it ends where it began
	for i = 1, n do                                         -- which way is across at each point: between its two pieces
		local b, e = i > 1 and i - 1 or round and n - 1 or 1, i < n and i + 1 or round and 2 or n
		local dx, dy = at[e * 3 - 2] - at[b * 3 - 2], at[e * 3 - 1] - at[b * 3 - 1]
		local d = max(0.001, math.sqrt(dx * dx + dy * dy))
		nx[i], ny[i] = -dy / d, dx / d
	end
	for i = 1, n - 1 do
		local k = i * 3
		local x1, y1, r1, x2, y2, r2 = at[k - 2], at[k - 1], at[k] / 2, at[k + 1], at[k + 2], at[k + 3] / 2
		local d = max(0.001, math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2))
		local ex, ey = (x2 - x1) / d * 0.2, (y2 - y1) / d * 0.2      -- a hair into the next, so no light falls between
		local L, H = max(1, d), max(1, r1 + r2)             -- (at rest it is as long and as thick: the corners only turn it)
		local t = J.art(f, "stroke", "ARTWORK", sub)
		if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false) t:SetTexelSnappingBias(0) end
		t:SetPoint("TOPLEFT", x1, -y1)
		t:SetSize(L, H)
		t:SetTexCoord((i - 1) / (n - 1), i / (n - 1), 0.25, 0.75)
		t:SetVertexOffset(1, -nx[i] * r1, ny[i] * r1)
		t:SetVertexOffset(2, nx[i] * r1, H - ny[i] * r1)
		t:SetVertexOffset(3, x2 + ex - nx[i + 1] * r2 - x1 - L, y1 - y2 - ey + ny[i + 1] * r2)
		t:SetVertexOffset(4, x2 + ex + nx[i + 1] * r2 - x1 - L, y1 - y2 - ey - ny[i + 1] * r2 + H)
		t:SetGradient("HORIZONTAL", c, c)
		if keep then keep[#keep + 1] = t end
	end
end
local function again(kept, ink, a)                          -- the same strokes in another ink
	local c = thinned(ink, a)
	for i = 1, #kept do kept[i]:SetGradient("HORIZONTAL", c, c) end
end
-- the points of a soft bend from one place by a second to a third
local function bend(x0, y0, w0, x1, y1, x2, y2, w2)
	local at = {}
	for i = 0, 12 do
		local t = i / 12
		local u = 1 - t
		at[#at + 1], at[#at + 2], at[#at + 3] = u * u * x0 + 2 * u * t * x1 + t * t * x2, u * u * y0 + 2 * u * t * y1 + t * t * y2, w0 + (w2 - w0) * t + 0.8 * u * t
	end
	return at
end
local function circle(f, x, y, r, w, ink, a, n, keep)
	local at = {}
	n = n or 8
	for i = 0, n do
		local p = i / n * 2 * math.pi
		at[#at + 1], at[#at + 2], at[#at + 3] = x + math.cos(p) * r, y + math.sin(p) * r, w
	end
	pen(f, at, ink, a, 2, keep)
end
local X2, Y2 = 337, 34                                      -- the pole's tip in its picture (make_journal.py, rod): over the third column

-- ---------------------------------------------------------------- what you have
local WEAR = { "head", "hands", "feet" }
local INV = { rod = 16, head = 1, hands = 10, feet = 8 }
local ORDER = { "rod", "line", "lure", "head", "hands", "feet" }
local LINE, GLOVES = 2603, 846                              -- the enchants that stay: the line on the rod, the gloves'
local rig = { gear = 0, bait = 0, other = 0, skill = 0, all = 0 }
for _, k in ipairs(ORDER) do rig[k] = { slot = k, e = false, item = false, bonus = 0, on = false, mins = false, n = 0 } end

local function level() return UnitLevel and UnitLevel("player") or 60 end
local function mine(e)                                      -- not the other side's
	local f = UnitFactionGroup and UnitFactionGroup("player")
	return not e.side or not f or e.side == (f == "Alliance" and "A" or "H")
end
local function can(e, skill) return (e.level or 0) <= level() and (e.req or 0) <= skill end
local function worn(slot)
	local id = GetInventoryItemID and GetInventoryItemID("player", slot)
	local link = id and GetInventoryItemLink and GetInventoryItemLink("player", slot)
	return id or nil, type(link) == "string" and tonumber(link:match("item:%d+:(%d+)")) or nil
end
local function called(id)                                   -- (the book's letters draw a straight quote as a closing one: open it first)
	local s = W.name(id) or ""
	return s:find('"', 1, true) and (s:gsub('"([^"]*)"', "\226\128\156%1\226\128\157")) or s
end
local function find(list, id) for i = 1, #list do if list[i].id == id then return list[i] end end end
local function put(k, e, on, item)
	local s = rig[k]
	s.e, s.on, s.item, s.bonus, s.mins, s.n = e or false, on and true or false, item or e and e.id or false, e and e.bonus or 0, false, 0
	return s
end
local function best(list, slot, skill)                      -- the best of its kind in your bags that you can use
	local top, n = nil, 0
	for i = 1, #list do
		local e = list[i]
		if e.slot == slot and not e.enchant and e.id and can(e, skill) and (not top or (e.bonus or 0) > (top.bonus or 0)) then
			local c = NR.itemCount(e.id)
			if c > 0 then top, n = e, c end
		end
	end
	return top, n
end
local function look()
	local rank, _, bonus = F.skill()
	local skill = rank or 0
	local poles, gear, lures = W.poles(), W.gear(), W.lures()
	local id, stays = worn(INV.rod)
	local e = id and find(poles, id)
	put("rod", e or best(poles, "rod", skill), e ~= nil)
	local lined = e and stays == LINE
	for i = 1, #gear do
		if gear[i].slot == "line" then put("line", (lined or NR.itemCount(gear[i].id) > 0) and gear[i] or nil, lined) end
	end
	for _, k in ipairs(WEAR) do
		id, stays = worn(INV[k])
		if k == "hands" then
			local on
			if stays == GLOVES then for i = 1, #gear do if gear[i].enchant then on = gear[i] end end end
			put(k, on, on ~= nil, on and id)
		else
			local g = id and find(gear, id)
			put(k, g or best(gear, k, skill), g ~= nil)
		end
	end
	local now = rig.rod.on and J.key and J.key.lure and J.key.lure()
	if now then
		local on = find(lures, now.id)
		for i = 1, #lures do                                -- two leave the same mark: the one you carry, else the first
			if lures[i].bonus == now.bonus and (not on or NR.itemCount(on.id) == 0 and NR.itemCount(lures[i].id) > 0) then on = lures[i] end
		end
		local s = put("lure", on, true)
		s.bonus, s.mins, s.n = now.bonus, now.left and max(1, math.ceil(now.left / 60)) or false, on and NR.itemCount(on.id) or 0
	else
		local l, n = best(lures, "lure", skill)
		put("lure", l, false).n = n
	end
	rig.gear, rig.bait = 0, rig.lure.bonus
	local counted = rig.lure.on and rig.lure.bonus or 0     -- of all that, what is on you: the game counts that already
	for _, k in ipairs(ORDER) do
		if k ~= "lure" then
			rig.gear = rig.gear + rig[k].bonus
			if rig[k].on then counted = counted + rig[k].bonus end
		end
	end
	rig.skill, rig.known = skill, rank ~= nil
	rig.other = max(0, (bonus or 0) - counted)                  -- food, a coin, whatever else is on you
	rig.all = skill + rig.gear + rig.bait + rig.other
	return rig
end
J.rig = look                                                -- (the ring and the little journal may ask too)

-- ---------------------------------------------------------------- how a piece is told
local function zoneName(map)
	local z = W.zone(map)
	return z and z.name or NR.gathering and NR.gathering.zoneName and NR.gathering.zoneName(map) or nil
end
local function ended(s) return s:find("[%.!%?]$") and s or s .. "." end      -- (a quest may end in a shout)
-- where it comes from, in a line or two: who sells it, or as many sentences of its note as fit. Kept, and made again
-- when the nearest shop is another.
local said, saidBy = {}, {}
local function from(e)
	local by = e.seller or ""
	if said[e] and saidBy[e] == by then return said[e] end
	local s
	if e.unknown then s = "I don't know yet where it comes from."
	elseif e.seller and e.map then s = ("%s in %s sells it for %s."):format(e.seller, zoneName(e.map) or "town", J.money(e.price))
	else
		for t in ((e.kind == "rod" or e.kind == "gear") and e.note or ""):gmatch("[^%.]+%.?") do
			if s and #s + #t > 100 then break end
			s = (s or "") .. t
		end
		s = s or e.how and ended(e.how) or "I don't know yet where it comes from."
	end
	said[e], saidBy[e] = s, by
	return s
end
-- the same in a few words, for a narrow line
local short, shortBy = {}, {}
local function where(e)
	local by = e.seller or ""
	if short[e] and shortBy[e] == by then return short[e] end
	short[e], shortBy[e] = e.seller and e.map and ("%s at %s, %s"):format(J.money(e.price), e.seller, zoneName(e.map) or "") or e.unknown and "I don't know yet where it comes from" or e.how or "", by
	return short[e]
end
-- what it really asks of you: its own level and skill, the level of the quest that gives it, and for a prize of the
-- contest that its fish bite at all
local asks = {}
local function ask(e)
	local a = asks[e]
	if a then return a end
	a = { level = e.level or 0, req = (e.req or 0) > 1 and e.req or 0, sea = false }
	asks[e] = a
	for _, q in ipairs(W.quests and W.quests() or {}) do
		if e.how == "From the quest " .. q.name then a.level = max(a.level, q.from or 0) end
	end
	local c = W.contest and W.contest()
	local z = c and W.zone(c.map)
	if z and z.base then
		if c.rod == e.id then a.sea = z.base end
		for _, r in ipairs(c.rare) do if r.gives == e.id then a.sea = z.base end end
	end
	return a
end
local function needs(e, skill)                              -- what you lack for it, or nil
	local a = ask(e)
	local l, s = a.level > level(), a.req > skill
	return l and s and ("From level %d, with %d fishing"):format(a.level, a.req) or l and ("From level %d"):format(a.level) or s and ("From %d fishing"):format(a.req)
		or a.sea and rig.all < a.sea and ("The fish for it bite from skill %d"):format(a.sea) or nil
end
local WORN = { rod = true, head = true, feet = true, hands = true }      -- (the plain pole, 6256, adds nothing)
-- the box over a piece: the game's own, and under it what it does for a fisher
local function pieceLines(b, self)
	local e, s = self.e, self.s
	if e then
		if (e.bonus or 0) > 0 then b.pair("Fishing", "+" .. e.bonus, "good", "good") end
		if not e.bonus and not e.use and WORN[e.slot] and e.id ~= 6256 then b.line("I don't know its bonus yet.", "quiet") end
		if e.use then b.pair("Fishing when you use it", "+" .. e.use, "good", "good") end
		if e.mins then b.pair("Lasts", e.mins .. " min", "quiet") end
		if e.level or e.req then b.line(needs(e, rig.skill), "quiet") end
		b.line(e.note, "quiet")
		if not s then b.line(e.unknown and "I don't know yet where it comes from." or e.how and ended(e.how), "quiet") end
	end
	if s and s.e then b.line(s.on and "You have it on." or "It is in your bags.", "quiet") end
	if self.to then b.does("Click", J.leading(e.map, e.x, e.y) and "stop leading" or "take me there") end
end
local function pieceOf(self) return self.item and ("item:" .. self.item) end
local function pieceTip(self)
	if self.e and self.e.enchant and not (self.s and self.s.item) then      -- (its item would be the scroll that teaches it)
		return NR.tips.box(self, function(b) b.title(self.e.name) pieceLines(b, self) end, "ANCHOR_RIGHT")
	end
	if self.item then NR.tips.item(self, pieceOf, pieceLines, "ANCHOR_RIGHT") end
end
local GLOVE = 132952                                        -- an enchant has no picture of its own: a pair of gloves
local function piece(parent, size)                          -- a plate for tackle: it is told as a tool, not as a catch
	local p = J.plate(parent, size)
	p.e, p.s, p.to = false, false, false
	p:SetScript("OnEnter", function(self) self.lit:Show() pieceTip(self) end)
	return p
end
local MOUNT = { caught = true }
local function mount(p, e, s, item, n)
	p.e, p.s = e or false, s or false
	MOUNT.n = n
	p:set(item or e and e.id or nil, MOUNT)
	if e and e.enchant and not (s and s.item) then p.pic:SetTexture(GLOVE) end
	return p
end
local function heading(p, words, line)
	p.title = J.text(p, "title", "ink", "CENTER")
	p.title:SetPoint("TOP", 0, 2)
	p.title:SetText(words)
	if line then
		p.line = J.text(p, "note", "soft", "CENTER")
		p.line:SetPoint("TOP", 0, -36)
		p.line:SetWidth(p.w - 30)
		p.line:SetText(line)
	end
end

-- ---------------------------------------------------------------- the rig
local EMPTY = {
	rod = { "rod", "No pole", "Any fishing shop sells a pole. You can't cast without one." },
	line = { "line", "No line", "A stronger line stays on the pole for good and adds 5." },
	lure = { "lure", "No lure", "A lure makes fewer fish get away. Look at the next page." },
	head = { "hat", "No hat", "There is a hat that adds 5." },
	hands = { "glove", "Plain gloves", "An enchanter can make your gloves add 2." },
	feet = { "boot", "Plain boots", "There is a pair of boots that adds 5." },
}
local meant = {}
local function rigBuild(p)
	heading(p, "What you fish with")
	local f = CreateFrame("Frame", nil, p)
	f:SetPoint("TOPLEFT", 0, -46)
	f:SetSize(p.w, 100)
	p.pole = J.paint(J.art(f, "rod"), "ink", 0.95)
	p.pole:SetPoint("TOPLEFT")
	p.pole:SetSize(400, 100)
	p.drop = J.line(p, "ink", 0.6, "w")                     -- and from its tip the lure hangs down
	p.drop:SetPoint("TOP", f, "TOPLEFT", X2, -Y2)
	p.drop:SetHeight(48)
	local hang = CreateFrame("Frame", nil, p)
	hang:SetPoint("TOP", p, "TOPLEFT", X2, -126)
	hang:SetSize(48, 48)
	local SWING = { { 3, 0.4 }, { -5, 0.7 }, { 3.2, 0.6 }, { -1.2, 0.45 } }      -- degrees, seconds: and it comes to rest where it hung
	local function swing(what, late)
		return K.anim(what, function(g)
			for n, m in ipairs(SWING) do
				local a
				if what == hang then a = g:CreateAnimation("Translation") a:SetOffset(m[1] * 0.84, 0)      -- (that far at the line's end)
				else a = g:CreateAnimation("Rotation") a:SetOrigin("TOP", 0, 0) a:SetDegrees(m[1]) end
				a:SetDuration(m[2]) a:SetOrder(n) a:SetSmoothing("IN_OUT")
				if n == 1 and late then a:SetStartDelay(late) end
			end
		end)
	end
	local a, b, c, d = swing(p.drop, 0.35), swing(hang, 0.35), swing(p.drop), swing(hang)
	function p.sway(late)                                   -- as the page lands, and when you touch it
		if not J.moving() then return end
		if late then K.play(a) K.play(b) else K.play(c) K.play(d) end
	end
	p.slot = {}
	for i, k in ipairs(ORDER) do
		local x, y = 67 + ((i - 1) % 3) * 135, i > 3 and -246 or -126
		local s = { k = k, plate = piece(k == "lure" and hang or p, 48) }
		s.plate:SetPoint("TOP", p, "TOPLEFT", x, y)
		if k == "lure" then s.plate:HookScript("OnEnter", function() p.sway() end) end
		s.none = CreateFrame("Button", nil, k == "lure" and hang or p)
		s.none:SetSize(48, 48)
		s.none:SetPoint("TOP", p, "TOPLEFT", x, y)
		s.none.card = J.art(s.none, "plate", "BORDER")
		s.none.card:SetAllPoints()
		s.none.card:SetAlpha(0.6)
		s.none.i = J.icon(s.none, EMPTY[k][1], 30, "soft")
		s.none.i:SetPoint("CENTER")
		s.none.i:SetAlpha(0.5)
		s.none:SetScript("OnEnter", function(self) self.i:SetAlpha(0.85) K.tip(self, EMPTY[k][3], nil, "ANCHOR_TOP") end)
		s.none:SetScript("OnLeave", function(self) self.i:SetAlpha(0.5) J.tipEnds(self) end)
		s.b = J.text(p, "hand", "ink")
		s.b:SetPoint("LEFT", s.plate, "RIGHT", 6, 0)
		s.t = J.text(p, "small", "ink", "CENTER")
		s.t:SetPoint("TOP", s.plate, "BOTTOM", 0, -5)
		s.t:SetWidth(128)
		s.d = J.text(p, "small", "faint", "CENTER")
		s.d:SetPoint("TOP", s.t, "BOTTOM", 0, -1)
		s.d:SetWidth(128)
		p.slot[i] = s
	end
	p.hair = J.line(p, "soft", 0.3)
	p.hair:SetPoint("TOPLEFT", 0, -362)
	p.hair:SetPoint("RIGHT")
	-- the sum, as you would write it in the margin
	p.sum = {}
	for i = 1, 5 do
		local r = CreateFrame("Frame", nil, p)
		r:SetSize(160, 22)
		r:SetPoint("TOPRIGHT", 0, -370 - (i - 1) * 22)
		r.t = J.text(r, "hand", "soft")
		r.t:SetPoint("LEFT")
		r.n = J.text(r, "hand", "ink", "RIGHT")
		r.n:SetPoint("RIGHT", -2, 0)
		p.sum[i] = r
	end
	p.bar = J.line(p, "ink", 0.7)
	p.bar:SetWidth(160)
	p.mean = J.text(p, "body", "soft")
	p.mean:SetPoint("TOPLEFT", 0, -373)
	p.mean:SetWidth(218)
	p.old = CreateFrame("Frame", nil, p)
	p.old:SetAllPoints(p.mean)
	p.old:EnableMouse(true)
	p.old:SetScript("OnEnter", function(self)
		NR.tips.box(self, function(b)
			b.title("Where you land every fish")
			b.line(meant.names)
		end, "ANCHOR_TOP")
	end)
	p.old:SetScript("OnLeave", J.tipEnds)
	p.save = J.link(p, "Save this as my fishing gear", function()
		local ok, why = false, nil
		if J.key and J.key.saveGear then ok, why = J.key.saveGear() end
		p.told, p.good = ok and "Saved. Your button puts it on for you from now on." or why or "The game would not take it just now.", ok and true or false
		if ok then J.sound("stamp") end
		B.redraw(true)
		C_Timer.After(6, NR.timed(function() p.told = false B.redraw() end, "fishing tackle"))
	end, { icon = "hat", tip = "Your pole, and your fishing hat, boots and gloves" })
	p.save:SetPoint("BOTTOMLEFT", 0, 28)
	p.learn = J.leadLink(p)                                 -- (before you know how: to whoever teaches it)
	p.learn:SetPoint("BOTTOMLEFT", 0, 28)
	p.ring = J.link(p, "Show the ring of buttons", function() F.ring(not NR.opt("fishRing")) B.redraw() end, { icon = "lure" })
	p.ring:SetPoint("BOTTOMLEFT", 0, 2)
	p.otter = J.link(p, "Let the otter swim off", function() NR.setOpt("fishOtter", not NR.opt("fishOtter")) J.sound("tick") B.redraw() end, { icon = "fish" })
	p.otter:SetPoint("LEFT", p.ring, "RIGHT", 22, 0)
	p.told, p.good, p.fresh, p.had = false, false, true, false
	p:SetScript("OnHide", function(self) self.told, self.fresh, self.had = false, true, false end)
end
-- the zones where nothing gets away with that much, and the next one that would be
local function means(all)
	if meant.all == all then return meant.say end
	local n, next, there, names = 0, nil, 0, {}
	for pass = 1, 2 do
		for _, map in ipairs(W.zones()) do
			local z = W.zone(map)
			if z.safe and mine(z) then
				if pass == 2 then if next and z.safe <= next then there = there + 1 end
				elseif z.safe <= all then n = n + 1 names[n] = z.name
				elseif not next or z.safe < next then next = z.safe end
			end
		end
	end
	local s = n == 0 and "At this skill some fish still get away everywhere." or ("At this skill you land every fish in %s."):format(J.count(n, "zone", "zones"))
	if not next and n > 0 then s = "At this skill you land every fish everywhere." end
	if next then s = ("%s At %d it is %s."):format(s, next, n == 0 and J.count(there, "zone", "zones") .. " where none do" or there) end
	meant.all, meant.say, meant.names = all, s, n > 0 and table.concat(names, ", ") .. "." or nil
	return s
end
local function sumRow(r, y, words, n, ink)
	r:SetPoint("TOPRIGHT", 0, y)
	r.t:SetText(words)
	r.n:SetText(n)
	J.ink(r.n, ink or "ink")
	r:Show()
end
local ADDS = { "gear", "bait", "other" }
local function rigPaint(p)
	look()
	for i, k in ipairs(ORDER) do
		local s, r = p.slot[i], rig[k]
		local e = r.e
		s.plate:SetShown(e and true or false)
		s.none:SetShown(not e)
		J.ink(s.t, e and "ink" or "faint")
		if e then
			mount(s.plate, e, r, r.item)
			s.b:SetText(r.bonus > 0 and "+" .. r.bonus or "")
			s.t:SetText(not e.enchant and called(e.id) or r.item and W.name(r.item) or e.name)
			s.d:SetText(k == "lure" and (r.on and (r.mins and r.mins .. " min left" or "On the pole") or r.n .. " in your bags") or r.on and "" or "In your bags")
		else
			s.b:SetText("")
			s.t:SetText(EMPTY[k][2])
			s.d:SetText("")
		end
	end
	-- the sum
	local at, y = 1, -370
	sumRow(p.sum[1], y, "Your skill", rig.skill)
	for _, v in ipairs(ADDS) do
		if rig[v] > 0 or v == "gear" then
			at, y = at + 1, y - 22
			sumRow(p.sum[at], y, v == "gear" and "Your gear" or v == "bait" and "The lure" or "Food and the rest", "+ " .. rig[v])
		end
	end
	p.bar:ClearAllPoints()
	p.bar:SetPoint("TOPRIGHT", 0, y - 24)
	sumRow(p.sum[at + 1], y - 29, "Together", rig.all, "ember")
	if p.had and p.had ~= rig.all and J.moving() then K.fade(p.sum[at + 1], 0, 1, 0.5) end      -- (written anew)
	p.had = rig.all
	for i = at + 2, 5 do p.sum[i]:Hide() end
	p.mean:SetText(p.told or rig.known and means(rig.all) or "You have not learned to fish yet. A trainer shows you how for a few coins.")
	p.save:SetShown(rig.known)
	local who = not rig.known and W.trainer()
	if who then p.learn:to(who.map, who.x, who.y, who.name) else p.learn:Hide() end
	J.ink(p.mean, not p.told and "soft" or p.good and "green" or "ember")
	p.old:SetShown(not p.told and rig.known and meant.names and true or false)      -- (no such water yet: nothing to list)
	p.ring:set(NR.opt("fishRing") and "Put the ring away" or "Show the ring of buttons")
	p.otter:set(NR.opt("fishOtter") and "Let the otter swim off" or "Call the otter back")
	p.otter:SetShown(NR.opt("fishRing") and true or false)      -- (it lives under the ring)
	if p.fresh then p.fresh = false p.sway(true) end
end

-- ---------------------------------------------------------------- better tackle
local list, listFor = {}, nil
local function gain(e) return (e.bonus or 0) - rig[e.slot].bonus end
local function far(e)                                        -- how long until you can have it, counted in levels
	local a = ask(e)
	return max(a.level - level(), (a.req - rig.skill) / 5, a.sea and (a.sea - rig.all) / 5 or 0, 0)
end
local FIRST = 6256                                          -- the pole every fisher starts with: it adds nothing, but there is no casting without one
local function worth(e) return e.id == FIRST and 1000 or gain(e) - far(e) end
local function betterThan(a, b)
	local x, y = worth(a), worth(b)
	if x ~= y then return x > y end
	return a.id < b.id
end
local function better()
	for i = #list, 1, -1 do list[i] = nil end
	for pass = 1, 2 do
		local all = pass == 1 and W.poles() or W.gear()
		for i = 1, #all do
			local e = all[i]
			if not e.unknown and mine(e) and (gain(e) > 0 or e.id == FIRST and not rig.rod.e) and (e.enchant or NR.itemCountBank(e.id) == 0) then list[#list + 1] = e end
		end
	end
	table.sort(list, betterThan)
	return list
end
local ROWS = 5
local function betterBuild(p)
	heading(p, "Better tackle")
	p.adds = J.text(p, "label", "faint", "RIGHT")
	p.adds:SetPoint("BOTTOMRIGHT", p, "TOPRIGHT", -2, -48)
	p.adds:SetText("Adds")
	p.first = J.text(p, "label", "faint")
	p.first:SetPoint("BOTTOMLEFT", p, "TOPLEFT", 0, -48)
	p.first:SetText("Closest to you first")
	p.row = {}
	for i = 1, ROWS do
		local r = CreateFrame("Button", nil, p)
		r:SetHeight(84)
		r:SetPoint("TOPLEFT", 0, -52 - (i - 1) * 92)
		r:SetPoint("RIGHT")
		r.e, r.s, r.item, r.to = false, false, false, false
		r.hot = J.wash(r, "soft", 0.1)
		r.hot:Hide()
		r.plate = piece(r, 48)
		r.plate:SetPoint("TOPLEFT", 0, -2)
		r.plate:EnableMouse(false)
		r.right = J.text(r, "fig", "ink", "RIGHT")
		r.right:SetPoint("TOPRIGHT", -2, -3)
		r.name = J.text(r, "body")
		r.name:SetPoint("TOPLEFT", 60, -2)
		r.name:SetWordWrap(false)
		r.sub = J.text(r, "small", "soft")
		r.sub:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, -2)
		r.sub:SetWidth(p.w - 60 - 50)
		r.need = J.text(r, "small", "faint")
		r.need:SetPoint("TOPLEFT", r.sub, "BOTTOMLEFT", 0, -1)
		r.way = J.text(r, "small", "teal", "RIGHT")
		r.way:SetPoint("RIGHT", r, "RIGHT", -2, 0)
		r.way:SetPoint("TOP", r.need, "TOP")
		r.way:SetText("Take me there")
		r:SetScript("OnEnter", function(self) self.hot:Show() J.ink(self.way, "ember") pieceTip(self) end)
		r:SetScript("OnLeave", function(self) self.hot:Hide() J.ink(self.way, self.lit and "ember" or "teal") J.tipEnds(self) end)
		r:SetScript("OnClick", NR.timed(function(self) if not J.itemClick(self) and self.to then J.lead(self.e.map, self.e.x, self.e.y, self.e.seller or self.e.name) end end))
		r.lit = false
		p.row[i] = r
	end
	p.none = J.text(p, "note", "soft", "CENTER")
	p.none:SetPoint("TOP", 0, -292)
	p.none:SetWidth(p.w - 60)
	p.seal, p.some = false, false
	p:SetScript("OnHide", function(self) self.some = false end)
end
local function betterPaint(p)
	look()
	local l = better()
	for i, r in ipairs(p.row) do
		local e = l[i]
		r:SetShown(e ~= nil)
		if e then
			r.e, r.item, r.to = e, e.id, e.map and e.x and true or false
			mount(r.plate, e)
			r.name:SetText(not e.enchant and called(e.id) or e.name)
			J.ink(r.name, J.quality(e.q))
			r.right:SetText((e.bonus or 0) > 0 and "+" .. e.bonus or "")
			r.sub:SetText(from(e))
			r.need:SetText(needs(e, rig.skill) or "")
			r.lit = r.to and J.leading(e.map, e.x, e.y) or false
			r.way:SetShown(r.to)
			J.ink(r.way, r.lit and "ember" or "teal")
		end
	end
	p.none:SetText(#l == 0 and "You have the best there is.\nNothing in the game fishes better." or "")
	if #l == 0 and not p.seal then
		p.seal = J.seal(p, 124)
		p.seal:SetPoint("TOP", 0, -146)
	end
	if p.seal then if #l == 0 then p.seal:stamp(p.some) else p.seal:Hide() end end
	p.some = #l > 0
end

-- ---------------------------------------------------------------- lures
local TABLE = { "Needs", "Lasts", "Adds" }
local EDGE = { 108, 54, 2 }                                 -- the right edges of the three columns
local function lureRow(p, i)
	local r = CreateFrame("Button", nil, p)
	r:SetHeight(48)
	r:SetPoint("TOPLEFT", 0, -114 - (i - 1) * 50)
	r:SetPoint("RIGHT")
	r.e, r.s, r.item, r.to = false, false, false, false
	r.hot = J.wash(r, "soft", 0.1)
	r.hot:Hide()
	r.plate = piece(r, 42)
	r.plate:SetPoint("LEFT", 0, 0)
	r.plate:EnableMouse(false)
	r.name = J.text(r, "body")
	r.name:SetPoint("BOTTOMLEFT", r, "LEFT", 53, -1)
	r.name:SetWordWrap(false)
	r.sub = J.text(r, "small", "soft")
	r.sub:SetPoint("TOPLEFT", r, "LEFT", 53, -1)
	r.sub:SetWordWrap(false)
	r.fig = {}
	for k = 1, 3 do
		r.fig[k] = J.text(r, "fig", k == 3 and "ink" or "soft", "RIGHT")
		r.fig[k]:SetPoint("BOTTOMRIGHT", r, "RIGHT", -EDGE[k], -1)
	end
	r:SetScript("OnEnter", function(self) self.hot:Show() if self.to then J.ink(self.sub, "ember") end pieceTip(self) end)
	r:SetScript("OnLeave", function(self) self.hot:Hide() J.ink(self.sub, self.to and "teal" or "soft") J.tipEnds(self) end)
	r:SetScript("OnClick", NR.timed(function(self) if not J.itemClick(self) and self.to then J.lead(self.e.map, self.e.x, self.e.y, self.e.seller or self.e.name) end end))
	return r
end
local function luresBuild(p)
	heading(p, "Lures", "A lure adds to your skill for a while, so fewer fish get away. The button takes the strongest one you carry.")
	p.head = {}
	for k = 1, 3 do
		p.head[k] = J.text(p, "label", "faint", "RIGHT")
		p.head[k]:SetPoint("TOPRIGHT", -EDGE[k], -94)
		p.head[k]:SetText(TABLE[k])
	end
	p.row = {}
	for i = 1, 8 do p.row[i] = lureRow(p, i) end
end
local bag = { caught = false, n = 0 }
local function luresPaint(p)
	look()
	local n = 0
	local all = W.lures()
	for i = 1, #all do
		local e = all[i]
		if mine(e) and p.row[n + 1] then
			n = n + 1
			local r = p.row[n]
			local c = NR.itemCount(e.id)
			local on = rig.lure.on and rig.lure.e == e
			r.e, r.s, r.item, r.to = e, false, e.id, e.map and e.x and true or false
			r.plate.e = e
			bag.caught, bag.n = c > 0 or on, c
			r.plate:set(e.id, bag)
			r.name:SetText(called(e.id))
			J.ink(r.name, can(e, rig.skill) and "ink" or "soft")
			r.sub:SetText(on and (rig.lure.mins and ("On your pole, %d min left"):format(rig.lure.mins) or "On your pole") or where(e))
			J.ink(r.sub, on and "green" or r.to and "teal" or "soft")
			r.fig[1]:SetText(e.req or "")
			r.fig[2]:SetText(e.mins and e.mins .. " min" or "")
			r.fig[3]:SetText("+" .. (e.bonus or 0))
			r:Show()
		end
	end
	for i = n + 1, #p.row do p.row[i]:Hide() end
end

-- ---------------------------------------------------------------- whatever else helps
local function extraRow(p)
	local r = CreateFrame("Button", nil, p)
	r:SetHeight(40)
	r.e, r.s, r.item, r.to = false, false, false, false
	r.hot = J.wash(r, "soft", 0.1)
	r.hot:Hide()
	r.plate = piece(r, 38)
	r.plate:SetPoint("LEFT", 0, 0)
	r.plate:EnableMouse(false)
	r.name = J.text(r, "body")
	r.name:SetPoint("BOTTOMLEFT", r, "LEFT", 49, -1)
	r.name:SetWordWrap(false)
	r.sub = J.text(r, "small", "soft")
	r.sub:SetPoint("TOPLEFT", r, "LEFT", 49, -1)
	r.sub:SetWordWrap(false)
	r.fig = J.text(r, "fig", "ink", "RIGHT")
	r.fig:SetPoint("BOTTOMRIGHT", r, "RIGHT", -2, -1)
	r:SetScript("OnEnter", function(self) self.hot:Show() if self.to then J.ink(self.sub, "ember") end pieceTip(self) end)
	r:SetScript("OnLeave", function(self) self.hot:Hide() J.ink(self.sub, self.to and "teal" or "soft") J.tipEnds(self) end)
	r:SetScript("OnClick", NR.timed(function(self) if not J.itemClick(self) and self.to then J.lead(self.e.map, self.e.x, self.e.y, self.e.name) end end))
	return r
end
local function cell(p)                                      -- a plate with its name under it, and what it adds beside it
	local c = { plate = piece(p, 44) }
	c.b = J.text(p, "hand", "ink")
	c.b:SetPoint("LEFT", c.plate, "RIGHT", 6, 0)
	c.t = J.text(p, "small", "ink", "CENTER")
	c.t:SetPoint("TOP", c.plate, "BOTTOM", 0, -4)
	c.t:SetWidth(124)
	c.d = J.text(p, "small", "faint", "CENTER")
	c.d:SetPoint("TOP", c.t, "BOTTOM", 0, -1)
	return c
end
local function cellSet(c, e, k, y, under)
	local n = e and NR.itemCount(e.id) or 0
	c.plate:SetShown(e ~= nil) c.b:SetShown(e ~= nil) c.t:SetShown(e ~= nil) c.d:SetShown(e ~= nil)
	if not e then return end
	c.plate:SetPoint("TOP", c.plate:GetParent(), "TOPLEFT", 67 + (k - 1) % 3 * 135, y)
	c.plate.e = e
	bag.caught, bag.n = under and true or n > 0, n
	c.plate:set(e.id, bag)
	c.b:SetText((e.bonus or 0) > 0 and "+" .. e.bonus or "")
	c.t:SetText(called(e.id))
	J.ink(c.t, can(e, rig.skill) and "ink" or "faint")
	c.d:SetText(under or "")
end
local function extrasBuild(p)
	heading(p, "What else helps")
	for i, w in ipairs({ "Eat before you cast", "Worth having", "At your camp" }) do
		p["h" .. i] = J.text(p, "head")
		p["h" .. i]:SetText(w)
	end
	p.food, p.camp, p.row = {}, {}, {}
	for i = 1, 6 do p.food[i] = cell(p) end
	for i = 1, 3 do p.camp[i] = cell(p) end
	for i = 1, 2 do p.row[i] = extraRow(p) end
end
local function extrasRow(p, n, e, y, sub)
	local r = p.row[n]
	local c = NR.itemCount(e.id)
	r.e, r.s, r.item, r.to = e, false, e.id, e.map and e.x and true or false
	r:SetPoint("TOPLEFT", 0, y)
	r:SetPoint("RIGHT")
	r.plate.e = e
	bag.caught, bag.n = c > 0, c
	r.plate:set(e.id, bag)
	r.name:SetText(called(e.id))
	J.ink(r.name, can(e, rig.skill) and "ink" or "soft")
	r.sub:SetText(sub)
	J.ink(r.sub, r.to and "teal" or "soft")
	r.fig:SetText((e.bonus or 0) > 0 and "+" .. e.bonus or "")
	r:Show()
end
local function extrasPaint(p)
	look()
	local y, n, k = -50, 0, 0
	local all, gear = W.charms(), W.gear()
	p.h1:SetPoint("TOPLEFT", 0, y)
	y = y - 28
	for i = 1, #all do
		if all[i].slot == "food" and mine(all[i]) and n < 6 then
			n = n + 1
			cellSet(p.food[n], all[i], n, y - floor((n - 1) / 3) * 90)
		end
	end
	for i = n + 1, 6 do cellSet(p.food[i]) end
	y = y - math.ceil(n / 3) * 90 - 6
	p.h2:SetPoint("TOPLEFT", 0, y)
	y, n = y - 26, 0
	for i = 1, #gear do
		if gear[i].slot == "line" and n < 1 then n = n + 1 extrasRow(p, n, gear[i], y, "Stays on the pole for good") y = y - 43 end
	end
	for i = 1, #all do
		if all[i].slot == "coin" and mine(all[i]) and n < 2 then n = n + 1 extrasRow(p, n, all[i], y, "For one hard spot, as there is only one") y = y - 43 end
	end
	for i = n + 1, 2 do p.row[i]:Hide() end
	y = y - 10
	p.h3:SetPoint("TOPLEFT", 0, y)
	y = y - 28
	for i = 1, #all do
		local e = all[i]
		if e.slot == "camp" and k < 3 then k = k + 1 cellSet(p.camp[k], e, k, y, e.req and ("From %d fishing"):format(e.req) or "") end
	end
	for i = k + 1, 3 do cellSet(p.camp[i]) end
	p.h3:SetShown(k > 0)
end

-- ---------------------------------------------------------------- the one button
local STEP = {
	{ "gear", "hat", "Put on your gear", "Your pole, and a fishing hat, boots or gloves." },
	{ "lure", "lure", "Put a lure on", "The strongest you carry. None left? It just casts." },
	{ "cast", "rod", "Cast", "Look at the water. The line goes where you face." },
	{ "reel", "catch", "Reel in", "When you see or hear the splash." },
}
local function buttonBuild(p)
	heading(p, "One button", "One key for all of it. Every press does the next thing.")
	local f = CreateFrame("Frame", nil, p)
	f:SetPoint("TOPLEFT", 0, -92)
	f:SetSize(p.w, 340)
	p.step = {}
	for i, w in ipairs(STEP) do
		local y = 32 + (i - 1) * 86
		local s = { ring = {}, key = w[1], on = 0 }
		circle(f, 56, y, 26, 1.8, "ink", 0.8, 22, s.ring)
		s.i = J.icon(f, w[2], 32, "ink", "OVERLAY")
		s.i:SetPoint("CENTER", f, "TOPLEFT", 56, -y)
		s.tick = J.icon(f, "tick", 22, "ember")
		s.tick:SetPoint("RIGHT", f, "TOPRIGHT", 2, -y + 14)
		s.t = J.text(f, "head", "ink")
		s.t:SetPoint("TOPLEFT", 102, -y + 22)
		s.t:SetText(w[3])
		s.d = J.text(f, "small", "soft")
		s.d:SetPoint("TOPLEFT", 102, -y - 3)
		s.d:SetWidth(p.w - 102)
		s.d:SetText(w[4])
		s.n = J.text(f, "label", "ember", "RIGHT")
		s.n:SetPoint("TOPRIGHT", -2, -y + 20)
		s.n:SetText("Next")
		if i < 4 then pen(f, bend(56, y + 31, 1.1, i % 2 == 0 and 58.5 or 53.5, y + 43, 56, y + 55, 1.6), "soft", 0.7) end
		p.step[i] = s
	end
	-- and round again: from the reel back to the cast
	local a, b = 32 + 3 * 86, 32 + 2 * 86
	pen(f, bend(28, a + 4, 1.1, -9, (a + b) / 2 + 6, 27, b + 4, 1.6), "soft", 0.7)
	pen(f, { 18, b + 5, 1.2, 27, b + 4, 1.8 }, "soft", 0.7)
	pen(f, { 27, b + 4, 1.8, 24, b + 12.5, 1.2 }, "soft", 0.7)
	p.hair = J.line(p, "soft", 0.3)
	p.hair:SetPoint("TOPLEFT", 0, -448)
	p.hair:SetPoint("RIGHT")
	p.nextly = J.text(p, "label", "faint", "CENTER")
	p.nextly:SetPoint("TOP", 0, -460)
	p.nextly:SetText("The next press")
	p.say = J.text(p, "hand", "ember", "CENTER")
	p.say:SetPoint("TOP", 0, -481)
	p.say:SetWidth(p.w)
	p.act = false
	p:SetScript("OnHide", function(self) self.act = false end)
end
local function buttonPaint(p)
	look()
	local Y = J.key
	local act = rig.known and Y and Y.next and Y.next() or "wait"      -- (nothing is next before you learned it)
	local moved = p.act and p.act ~= act and J.moving()
	p.act = act
	for i, s in ipairs(p.step) do
		local on = s.key == act
		if s.on ~= on then
			s.on = on
			again(s.ring, on and "ember" or "ink", on and 1 or 0.62)
			J.paint(s.i, on and "ember" or "ink", on and 1 or 0.8)
		end
		s.n:SetShown(on)
		if on and moved then K.fade(s.n, 0, 1, 0.3) end
		s.tick:SetShown(not on and (i == 1 and rig.rod.on or i == 2 and rig.lure.on) or false)
	end
	p.say:SetText(Y and Y.say and Y.say() or "")
end

-- Giving it a key: the page listens for the next one you press. A key that does something else is only taken when you
-- press it a second time, after you were told what it does.
local OWN = "CLICK NakisRoadFishButton:LeftButton"
local MODS = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true, LMETA = true, RMETA = true, UNKNOWN = true }
local MOUSE = { MiddleButton = "BUTTON3" }
local catcher
local asking = { on = false, key = false, say = false, ink = "ember", struck = false }
local function told(words, ink) asking.say, asking.ink = words or false, ink or "ember" B.redraw(true) end
local function stopAsking(words, ink)
	asking.on, asking.key = false, false
	if catcher then catcher:Hide() end
	told(words, ink)
end
local function keyText(key) return GetBindingText and GetBindingText(key) or key end
local function take(key)
	if key == "ESCAPE" then return stopAsking() end
	if MODS[key] then return end
	key = (IsAltKeyDown and IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown and IsControlKeyDown() and "CTRL-" or "") .. (IsShiftKeyDown and IsShiftKeyDown() and "SHIFT-" or "") .. key
	if InCombatLockdown() then return stopAsking("Wait until the fight is over.") end
	local does = GetBindingAction and GetBindingAction(key, true) or ""
	if does ~= "" and does ~= OWN and asking.key ~= key then
		asking.key = key
		local name = GetBindingName and GetBindingName(does) or _G["BINDING_NAME_" .. does] or does
		return told(("%s does something already: %s.\nPress it once more and it fishes instead."):format(keyText(key), name))
	end
	if NR.buttons and NR.buttons.bind and NR.buttons.bind("bind fish " .. key) then
		J.sound("stamp")
		asking.struck = true
		stopAsking(("Done. %s does all of it now."):format(keyText(key)), "green")
	else stopAsking("The game does not take that one. Try another.") end
end
local function listen(p)
	if InCombatLockdown() then return told("Wait until the fight is over.") end
	if not catcher then
		catcher = CreateFrame("Frame", nil, p)
		p.catcher = catcher
		catcher:Hide()
		catcher:SetAllPoints(p)
		catcher:SetFrameLevel(p:GetFrameLevel() + 20)
		catcher:EnableMouse(true)
		catcher:EnableMouseWheel(true)
		catcher:SetScript("OnKeyDown", NR.timed(function(_, key) take(key) end))
		catcher:SetScript("OnMouseWheel", NR.timed(function(_, d) take(d > 0 and "MOUSEWHEELUP" or "MOUSEWHEELDOWN") end))
		catcher:SetScript("OnMouseDown", NR.timed(function(_, b)
			if b == "LeftButton" or b == "RightButton" then return stopAsking() end      -- (a click beside it: never mind)
			take(MOUSE[b] or b:upper())
		end))
		catcher:SetScript("OnHide", function(self) self:EnableKeyboard(false) asking.on, asking.key = false, false end)
	end
	catcher:Show()
	catcher:EnableKeyboard(true)
	if catcher.SetPropagateKeyboardInput then catcher:SetPropagateKeyboardInput(false) end
	asking.on, asking.key = true, false
	told(false)
end
NR.on("PLAYER_REGEN_DISABLED", function() if asking.on then stopAsking("Wait until the fight is over.") end end)

local CANNOT = {
	"The game never tells an addon that a fish bites. You press when you see or hear the splash.",
	"It does nothing by itself. One press, one deed.",
	"It rests in a fight, and is there again after it.",
}
local CAPW, CAPH = 160, 80
local function keyBuild(p)
	heading(p, "Your key")
	local function give() if asking.on then stopAsking() else listen(p) end end
	local f = CreateFrame("Button", nil, p)
	f:SetPoint("TOP", 0, -56)
	f:SetSize(CAPW, CAPH)
	f:SetScript("OnClick", NR.timed(give))
	f:SetScript("OnEnter", function(self) K.tip(self, "Click, and press the key you want", nil, "ANCHOR_TOP") end)
	f:SetScript("OnLeave", J.tipEnds)
	p.press = K.anim(f, function(g)                         -- down and up again, as a key does
		for n, m in ipairs({ { -3, 0.06 }, { 3, 0.2 } }) do
			local t = g:CreateAnimation("Translation")
			t:SetOffset(0, m[1]) t:SetDuration(m[2]) t:SetOrder(n) t:SetSmoothing("OUT")
		end
	end)
	p.key = J.paint(J.art(f, "key"), "ink", 0.9)
	p.key:SetAllPoints()
	p.cap = J.text(f, "title", "ink", "CENTER")
	p.cap:SetPoint("CENTER", f, "TOP", 0, -33)
	p.capSmall = J.text(f, "body", "ink", "CENTER")
	p.capSmall:SetPoint("CENTER", f, "TOP", 0, -33)
	p.state = J.text(p, "note", "soft", "CENTER")
	p.state:SetPoint("TOP", 0, -140)
	p.state:SetWidth(p.w - 20)
	p.give = J.link(p, "Give it a key", give, { icon = "plus" })
	p.give:SetPoint("TOPLEFT", 0, -194)
	p.off = J.link(p, "Take the key off", function()
		if InCombatLockdown() then return told("Wait until the fight is over.") end
		if NR.buttons and NR.buttons.bind then NR.buttons.bind("bind fish") end
		told(false)
	end, { icon = "close", ink = "soft" })
	p.off:SetPoint("TOPRIGHT", 0, -194)
	p.macro = J.link(p, "Make a macro for my action bar", function()
		local ok = J.key and J.key.macro and J.key.macro()
		told(ok and "It hangs on your mouse. Drop it on any place of a bar." or "The game would not make it just now. Your chat says why.", ok and "green" or "ember")
	end, { icon = "note", tip = "The same button, for whoever likes to see it on a bar" })
	p.macro:SetPoint("TOPLEFT", 0, -224)
	p.loud = CreateFrame("Button", nil, p)
	p.loud:SetHeight(30)
	p.loud:SetPoint("TOPLEFT", 0, -266)
	p.loud:SetPoint("RIGHT")
	p.loud.g = J.goal(p.loud)
	p.loud.g:SetAllPoints()
	p.loud:SetScript("OnClick", NR.timed(function() NR.setOpt("fishSplash", not NR.opt("fishSplash")) J.sound("tick") B.redraw(true) end))
	p.loud:SetScript("OnEnter", function(self)
		J.ink(self.g.t, "ember")
		K.tip(self, "The splash gets louder and the music goes quiet while your line is out. Your own settings come back when you stop.",
			"If the game crashed while your line was out and the music is still gone, turn it up again in the game's sound settings.", "ANCHOR_TOP")
	end)
	p.loud:SetScript("OnLeave", function(self) J.ink(self.g.t, "ink") J.tipEnds(self) end)
	p.hair = J.line(p, "soft", 0.3)
	p.hair:SetPoint("TOPLEFT", 0, -318)
	p.hair:SetPoint("RIGHT")
	p.hd = J.text(p, "head")
	p.hd:SetPoint("TOPLEFT", 0, -334)
	p.hd:SetText("What it can't do")
	local last
	for i, w in ipairs(CANNOT) do
		local t = J.text(p, "body", "soft")
		t:SetWidth(p.w)
		if last then t:SetPoint("TOPLEFT", last, "BOTTOMLEFT", 0, -9) else t:SetPoint("TOPLEFT", 0, -364) end
		t:SetText(w)
		last = t
	end
	p:SetScript("OnHide", function() if catcher then catcher:Hide() end asking.on, asking.key, asking.say, asking.struck = false, false, false, false end)      -- (you left: the next key is yours again)
end
local function keyPaint(p)
	local name = J.key and J.key.keyName and J.key.keyName() or nil
	local cap = asking.key and keyText(asking.key) or asking.on and "..." or name or "?"
	p.cap:SetText(cap)
	local fits = (p.cap:GetStringWidth() or 0) <= CAPW - 30
	p.cap:SetShown(fits)
	p.capSmall:SetText(cap)
	p.capSmall:SetShown(not fits)
	J.ink(p.cap, asking.on and "ember" or name and "ink" or "faint")
	J.ink(p.capSmall, asking.on and "ember" or "ink")
	if asking.say then
		p.state:SetText(asking.say)
		J.ink(p.state, asking.ink)
	else
		p.state:SetText(asking.on and "Press the key you want now. Escape leaves it as it is." or name and "This one does it all." or "It has no key yet. Any key will do, or a button of your mouse.")
		J.ink(p.state, asking.on and "ember" or "soft")
	end
	p.give:set(asking.on and "Never mind" or name and "Give it another key" or "Give it a key")
	J.setIcon(p.give.mark, asking.on and "close" or "plus")
	p.off:SetShown(name ~= nil and not asking.on)
	if asking.struck then asking.struck = false if J.moving() then K.play(p.press) end end
	p.loud.g:set("Make the splash louder while my line is out", NR.opt("fishSplash"))
	J.ink(p.loud.g.t, "ink")
end

-- ---------------------------------------------------------------- the contest
local TASTY, WANT = 19807, 40
-- the next Sunday: the day itself counts until the contest is over
local function sunday(c)
	local stamp, t = date or (os and os.date), J.now()
	if not stamp or t <= 0 then return c.day or "Sunday" end
	local ahead = (7 - (tonumber(stamp("%w", t)) or 0)) % 7
	local over = (tonumber((c.starts or ""):match("^%d+")) or 14) + (c.hours or 2)
	if ahead == 0 then
		if (tonumber(stamp("%H", t)) or 0) < over then return "Today" end
		ahead = 7
	end
	return J.when(t + ahead * 86400)
end
local function pairRow(p, i)                                -- a fish at the left, what it buys at the right
	local r = { l = piece(p, 44), r = piece(p, 44) }
	local y = i == 1 and -194 or -292 - (i - 2) * 58
	r.l:SetPoint("TOPLEFT", 0, y)
	r.r:SetPoint("TOPLEFT", 176, y)
	r.lt = J.text(p, "small", "ink")
	r.lt:SetPoint("LEFT", r.l, "RIGHT", 9, 0)
	r.lt:SetWidth(100)
	r.i = J.icon(p, "next", 16, "soft")
	r.i:SetPoint("CENTER", p, "TOPLEFT", 163, y - 22)
	r.rt = J.text(p, "small", "ink")
	r.rt:SetPoint("LEFT", r.r, "RIGHT", 9, 0)
	r.rt:SetWidth(p.w - 176 - 44 - 9 - 30)
	r.b = J.text(p, "fig", "ink", "RIGHT")
	r.b:SetPoint("RIGHT", p, "TOPRIGHT", -2, y - 22)
	return r
end
local function contestBuild(p)
	heading(p, "The Sunday contest")
	p.fig, p.lab = {}, {}
	for i, w in ipairs({ "The next one", "Starts at", "Hours" }) do
		p.fig[i] = J.text(p, "figBig", "ink", "CENTER")
		p.fig[i]:SetPoint("TOP", p, "TOPLEFT", 67 + (i - 1) * 135, -50)
		p.lab[i] = J.text(p, "label", "faint", "CENTER")
		p.lab[i]:SetPoint("TOP", p, "TOPLEFT", 67 + (i - 1) * 135, -90)
		p.lab[i]:SetText(w)
	end
	p.clock = CreateFrame("Frame", nil, p)
	p.clock:SetPoint("TOPLEFT", 0, -46)
	p.clock:SetPoint("BOTTOMRIGHT", p, "TOPRIGHT", 0, -110)
	p.clock:EnableMouse(true)
	p.clock:SetScript("OnEnter", function(self) K.tip(self, "By your realm's clock.", nil, "ANCHOR_TOP") end)
	p.clock:SetScript("OnLeave", J.tipEnds)
	p.how = J.text(p, "body", "soft")
	p.how:SetPoint("TOPLEFT", 0, -118)
	p.how:SetWidth(p.w)
	p.how:SetText("Schools of Tastyfish come up along the whole coast of Stranglethorn. The first to bring 40 of them to Riggle Bassbait in Booty Bay wins.")
	p.rare = J.text(p, "head")
	p.rare:SetPoint("TOPLEFT", 0, -260)
	p.rare:SetText("One rare fish, one gift")
	p.row = {}
	for i = 1, 4 do p.row[i] = pairRow(p, i) end
	p.go = J.leadLink(p)
	p.go:SetPoint("BOTTOMLEFT", 0, 4)
end
local function contestRow(r, fish, gives, first)
	local e = find(W.poles(), gives) or find(W.gear(), gives)
	r.l.item, r.r.e = fish, e or false
	bag.caught, bag.n = nil, F.count(fish)
	r.l:set(fish, bag)
	bag.caught, bag.n = true, 0
	r.r:set(gives, bag)
	r.lt:SetText((first and WANT .. " " or "") .. (W.name(fish) or ""))
	r.rt:SetText(W.name(gives) or "")
	r.b:SetText(e and "+" .. e.bonus or "")
end
local function contestPaint(p)
	look()
	local c = W.contest and W.contest()
	if not c then return end
	p.fig[1]:SetText(sunday(c))
	p.fig[2]:SetText(c.starts)
	p.fig[3]:SetText(c.hours)
	contestRow(p.row[1], TASTY, c.rod, true)
	for i = 2, 4 do
		local r = c.rare[i - 1]
		if r then contestRow(p.row[i], r.fish, r.gives) end
	end
	p.go:to(c.map, c.x, c.y, "Riggle Bassbait")
end

-- ---------------------------------------------------------------- Nat Pagle, and the quests about fishing
local NAT = 6607
local function questGone(id)
	local f = C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted or IsQuestFlaggedCompleted
	return f and f(id) and true or false
end
local function questsBuild(p)
	heading(p, "Nat Pagle's four fish")
	p.line = J.text(p, "note", "soft", "CENTER")
	p.line:SetPoint("TOP", 0, -36)
	p.line:SetWidth(p.w - 20)
	p.fish = {}
	for i = 1, 4 do
		local x = 52 + (i - 1) * 98
		local c = { plate = J.plate(p, 54) }
		c.plate:SetPoint("TOP", p, "TOPLEFT", x, -96)
		c.t = J.text(p, "small", "ink", "CENTER")
		c.t:SetPoint("TOP", c.plate, "BOTTOM", 0, -5)
		c.t:SetWidth(92)
		c.go = J.link(p, "", function(self) if self.map then J.lead(self.map, self.x, self.y, self.place) end end, { role = "small", tip = "Take me there" })
		c.go:SetPoint("TOP", c.plate, "BOTTOM", 0, -42)
		c.go.map = false
		p.fish[i] = c
	end
	p.hd = J.text(p, "head")
	p.hd:SetPoint("TOPLEFT", 0, -252)
	p.hd:SetText("Quests for fishers")
	p.lv = J.text(p, "label", "faint", "RIGHT")
	p.lv:SetPoint("TOPRIGHT", -2, -256)
	p.lv:SetText("Level")
	p.row = {}
	for i = 1, 8 do
		local r = CreateFrame("Button", nil, p)
		r:SetHeight(28)
		r:SetPoint("TOPLEFT", 0, -278 - (i - 1) * 29)
		r:SetPoint("RIGHT")
		r.q = false
		r.hot = J.wash(r, "soft", 0.1)
		r.hot:Hide()
		r.i = J.icon(r, "tick", 18, "ember")
		r.i:SetPoint("LEFT", r, "TOPLEFT", 0, -13)
		r.t = J.text(r, "body", "teal")
		r.t:SetPoint("LEFT", r, "TOPLEFT", 26, -14)
		r.t:SetWordWrap(false)
		r.w = J.text(r, "small", "soft", "RIGHT")
		r.w:SetPoint("RIGHT", r, "TOPRIGHT", -46, -14)
		r.lv = J.text(r, "fig", "soft", "RIGHT")
		r.lv:SetPoint("RIGHT", r, "TOPRIGHT", -2, -14)
		r.s = J.text(r, "small", "soft")
		r.s:SetPoint("TOPLEFT", 26, -22)
		r:SetScript("OnEnter", function(self)
			self.hot:Show()
			J.ink(self.t, "ember")
			NR.tips.box(self, function(b)
				local q = self.q
				b.title(q.name)
				b.line(q.line)
				if q.giver then b.pair("From", q.giver, "quiet") end
				b.does("Click", J.leading(q.map, q.x, q.y) and "stop leading" or "take me there")
			end, "ANCHOR_RIGHT")
		end)
		r:SetScript("OnLeave", function(self) self.hot:Hide() J.ink(self.t, "teal") J.tipEnds(self) end)
		r:SetScript("OnClick", NR.timed(function(self) J.lead(self.q.map, self.q.x, self.q.y, self.q.giver) end))
		p.row[i] = r
	end
end
-- the quests a page has room for: one of each name (the nearest of those that many people give), by level
local shown, shownFor, shownAt = {}, nil, nil
local function questList()
	local all = W.quests and W.quests() or {}
	local map = NR.travel and NR.travel.where and NR.travel.where()
	if shownFor == all and shownAt == map then return shown end
	shownFor, shownAt = all, map
	for i = #shown, 1, -1 do shown[i] = nil end
	local z = map and W.zone(map)
	local by = {}
	local function near(q) local w = W.zone(q.map) return q.map == map and 2 or z and w and w.land == z.land and 1 or 0 end
	for _, q in ipairs(all) do
		if q.kind == "gear" or q.kind == "catch" or q.kind == "camp" or q.id == NAT then
			local had = by[q.name]
			if not had then shown[#shown + 1] = q by[q.name] = #shown
			elseif near(q) > near(shown[had]) then shown[had] = q end
		end
	end
	table.sort(shown, function(a, b) if a.from ~= b.from then return a.from < b.from end return a.id < b.id end)
	return shown
end
local function questsPaint(p)
	local nat
	for _, q in ipairs(W.quests and W.quests() or {}) do if q.id == NAT then nat = q end end
	p.line:SetText(nat and ("Bring him one of each and he teaches you to fish beyond %d. They bite only while you are on his quest."):format(nat.req or 225) or "")
	for i, c in ipairs(p.fish) do
		local b = nat and nat.bring[i]
		c.plate:SetShown(b ~= nil)
		if b then
			c.plate:set(b.id)
			c.t:SetText(W.name(b.id))
			local at = W.where(b.id)[1]
			local w = at and at.water
			c.go.map, c.go.x, c.go.y, c.go.place = w and w.map or false, w and (w.sx or w.x) or false, w and (w.sy or w.y) or false, w and w.name or false
			c.go:set(w and zoneName(w.map) or "")
		end
	end
	local all = questList()
	local roomy = #all <= 5                                 -- few enough: each says in a line what it wants
	for i, r in ipairs(p.row) do
		local q = all[i]
		r:SetShown(q ~= nil)
		if q then
			r:SetHeight(roomy and 44 or 28)
			r:SetPoint("TOPLEFT", 0, -278 - (i - 1) * (roomy and 47 or 29))
			r.s:SetText(roomy and (q.id == NAT and "Bring him the four fish above." or (q.line or ""):match("^[^%.]+%.")) or "")
			if (r.s:GetStringWidth() or 0) > p.w - 28 then r.s:SetText("") end      -- (too long for its line: the box over it says it all)
			local gone, on = questGone(q.id), J.leading(q.map, q.x, q.y)
			r.q = q
			r.t:SetText(q.name)
			r.w:SetText(zoneName(q.map) or "")
			r.lv:SetText(q.from)
			J.setIcon(r.i, gone and "tick" or on and "compass" or "flag")
			J.paint(r.i, (gone or on) and "ember" or "soft")
		end
	end
end

-- ---------------------------------------------------------------- the chapter
-- What you wear, carry and press changed: the open page is drawn again (at most once a frame)
local heard = false
local function hear()
	if heard or not (J.key and J.key.listen) then return end
	heard = true
	J.key.listen(function() if B.isOpen("tackle") then B.redraw() end end)
end
-- ---------------------------------------------------------------- the ring of buttons, and how to use it
-- The same seven, in the order they hang (Ring.lua's own paintings): what each one is for, in one line.
local COINS = {
	{ "Fishing gear", "Puts on your pole and any fishing clothes you have. Click it again for your own gear." },
	{ "Lure", "Puts your best lure on your pole. The button's rim empties as the lure runs out." },
	{ "Splash", "On or off. When it's on, the splash is loud and the music is quiet while your line is out." },
	{ "Journal", "Opens this book, and closes it again." },
	{ "Mini", "A tiny journal beside the ring: what bites here, and what you caught on this trip." },
	{ "Note", "Opens your notes, so you can write about the spot you're standing at." },
	{ "Compass", "The arrow takes you to a school or wreck that may be up, or another good spot. Click again to stop." },
}
local STEPS = {
	"Click the hook. First it puts your fishing gear on, then a lure if you have one, then it casts. One click, one thing.",
	"Hear the splash? Right-click the bobber in the water to reel in. You can also pick a key for it, under One button.",
	"Move your mouse over the hook, and seven small buttons slide out.",
	"Drag its round edge to move it. Right-click the edge to put it away. The link below brings it back.",
	"It hides while you fight, and comes back after.",
}
local FAR, STEP, COIN, DISC, HALO, BOB = 72, 35, 42, 33, 41, 50      -- (drawn to Ring.lua's own measures, which need not be there yet)
local function painted(parent, i, size)      -- one of the seven as it hangs on the ring
	local f = CreateFrame("Frame", nil, parent)
	f:SetSize(size, size)
	f.bg = J.art(f, "coin", "BACKGROUND")
	f.bg:SetAllPoints()
	f.i = J.art(f, "ring")
	local x, y = (i - 1) % 4 / 4, i > 4 and 0.5 or 0
	f.i:SetTexCoord(x, x + 0.25, y, y + 0.5)
	f.i:SetSize(size * 29 / COIN, size * 29 / COIN)
	f.i:SetPoint("CENTER")
	return f
end
local BIG = 1.2
local function ringBuild(p)
	heading(p, "The Ring", "Everything you need to fish, around one little hook on your screen.")
	local hub = CreateFrame("Frame", nil, p)
	hub:SetSize(2, 2)
	hub:SetPoint("CENTER", p, "TOP", 0, -180)
	local function round(name, r, of, sub)
		local t = J.art(hub, name, "BACKGROUND", sub)
		t:SetSize(r * 2 / of * BIG, r * 2 / of * BIG)
		t:SetPoint("CENTER")
	end
	round("water", DISC, 108 / 128, 1)
	round("halo", HALO, 236 / 256, 2)
	J.hook(hub, BOB * BIG, "ARTWORK", 1):SetPoint("CENTER")
	for i = 1, #COINS do
		local a = math.rad(90 + ((#COINS + 1) / 2 - i) * STEP)
		painted(hub, i, COIN * BIG):SetPoint("CENTER", math.cos(a) * FAR * BIG, math.sin(a) * FAR * BIG)
	end
	local y = -252
	for i, w in ipairs(STEPS) do
		local n = J.text(p, "head", "ember")
		n:SetPoint("TOPLEFT", 4, y + 2)
		n:SetText(tostring(i))
		local t = J.text(p, "body", "soft")
		t:SetPoint("TOPLEFT", 28, y)
		t:SetWidth(p.w - 30)
		t:SetText(w)
		y = y - math.ceil(t:GetStringHeight() or 20) - 9
	end
	p.ring = J.link(p, "Show the ring of buttons", function() F.ring(not NR.opt("fishRing")) B.redraw() end, { icon = "line" })
	p.ring:SetPoint("BOTTOMLEFT", 0, 4)
end
local function ringPaint(p) p.ring:set(NR.opt("fishRing") and "Put the ring away" or "Show the ring of buttons") end
local function coinsBuild(p)
	heading(p, "What each button does")
	for i, c in ipairs(COINS) do
		local y = -50 - (i - 1) * 64
		painted(p, i, 46):SetPoint("TOPLEFT", 0, y - 2)
		local n = J.text(p, "head", "ink")
		n:SetPoint("TOPLEFT", 60, y)
		n:SetText(c[1])
		local t = J.text(p, "small", "soft")
		t:SetPoint("TOPLEFT", 60, y - 22)
		t:SetWidth(p.w - 62)
		t:SetText(c[2])
	end
end

local SPREADS = {
	{ left = "rig", right = "better", name = "rig" },
	{ left = "lures", right = "extras", name = "lures" },
	{ left = "button", right = "key", name = "key" },
	{ left = "ring", right = "coins", name = "ring" },
	{ left = "contest", right = "quests", name = "contest" },
}
local PARTS = { { "Your pole", "rig" }, { "Lures", "lures" }, { "One button", "key" }, { "The Ring", "ring" }, { "Contest and quests", "contest" } }
B.chapter("tackle", {
	name = "Tackle", icon = "rod", order = 5, tip = "Your pole, your lures, how the Ring works, and the contest",
	parts = function() return PARTS end,
	spreads = function() hear() return SPREADS end,
	sheets = {
		rig = { build = rigBuild, paint = rigPaint },
		better = { build = betterBuild, paint = betterPaint },
		lures = { build = luresBuild, paint = luresPaint },
		extras = { build = extrasBuild, paint = extrasPaint },
		button = { build = buttonBuild, paint = buttonPaint },
		key = { build = keyBuild, paint = keyPaint },
		ring = { build = ringBuild, paint = ringPaint },
		coins = { build = coinsBuild, paint = function() end },
		contest = { build = contestBuild, paint = contestPaint },
		quests = { build = questsBuild, paint = questsPaint },
	},
})
