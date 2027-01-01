-- Embertrace Pages (loaded on demand): the Gear page of the book. The scoring, the weights and the
-- tooltips are Gear.lua's, there from login; here is the best thing to go and get, and the page itself.

local NR = _G.EmbertracePagesHost
if not NR or not NR.kit then return end
local U = NR.gear
local own = U.own
if not own then return end      -- (NakisEmber_Gear is switched off or missing: the book says so)
local worn, level, class, tooltipLines, SLOTS, WEAPON_LOC, SHARED = own.worn, own.level, own.class, own.tooltipLines, own.SLOTS, own.WEAPON_LOC, own.SHARED

-- ---------------------------------------------------------------- the Gear page
-- What the page counts with: which stats it lists, how far each one's bar reaches, how a weight is written.

-- The stats this class's page lists: every one with a weight in any of its specs, the
-- five main ones and armor, and any you have set yourself.
function U.pageStats(cls)
	cls = cls or class()
	local set, want = U.SPECS[cls] or U.SPECS.WARRIOR, { str = true, agi = true, sta = true, int = true, spi = true, armor = true }
	for i = 1, #set do
		for k, v in pairs(set[i] and set[i].w or {}) do if v > 0 then want[k] = true end end
		local mine = NakisRoadSettings and NakisRoadSettings.gearWeights and NakisRoadSettings.gearWeights[cls .. ":" .. i]
		for k, v in pairs(mine or {}) do if v > 0 then want[k] = true end end
	end
	local out = {}
	for _, st in ipairs(U.STATS) do if want[st[1]] then out[#out + 1] = st[1] end end
	return out
end

-- How far a stat's bar reaches: three times the biggest default this class gives it,
-- rounded up to a tidy figure, never under 2.
function U.span(stat, cls)
	local set, most = U.SPECS[cls or class()] or U.SPECS.WARRIOR, 0
	for i = 1, #set do most = math.max(most, set[i] and set[i].w[stat] or 0) end
	-- armor's tiny weights get a bar of their own scale, so a nudge isn't ten times ours
	if most > 0 and most < 0.3 then
		for _, nice in ipairs({ 0.01, 0.02, 0.05, 0.1, 0.2, 0.3, 0.6, 1 }) do if most * 3 <= nice then return nice end end
	end
	local top = math.max(2, most * 3)
	for _, nice in ipairs({ 2, 3, 5, 10, 20, 30, 50, 100 }) do if top <= nice then return nice end end
	return math.ceil(top / 100) * 100
end

-- A weight written short: 0.05, 0.6, 14.
function U.fmt(v)
	if v >= 10 then return ("%d"):format(math.floor(v + 0.5)) end
	if v > 0 and v < 0.1 then return (("%.3f"):format(v):gsub("0+$", "")) end
	local t = ("%.2f"):format(v):gsub("0+$", ""):gsub("%.$", "")
	return t
end

-- ---------------------------------------------------------------- the best thing to go and get
-- What the bosses of the dungeons for your level drop (the loot tables of NakisEmber_Farm, loaded the
-- first time this page opens), each judged by U.compare like any other item. Kept: what you can wear
-- now, better than yours, that at least one kill in twenty gives, that you do not own and have not
-- passed on ("Not for me", NakisRoadChar.gearSkip). The item's numbers are the game's own.
U.CHANCE, U.MOST = 5, 160
local pool, poolAt, found
local instant = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
-- Something your class wears, from what the game knows without asking its server for the item.
local function wearable(id)
	if not instant then return true end
	local ok, _, _, _, loc, _, cid, sub = pcall(instant, id)
	if not (ok and loc and loc ~= "" and cid) then return true end
	return SLOTS[loc] ~= nil and U.fits(loc, cid, sub)
end
local function drops()
	local lv = level()
	if pool and poolAt == lv then return pool end
	local F, S, Dn = NR.farm, NR.side, NR.dungeon
	if not (F and S and Dn and F.load and F.load() and F.LOOT) then return nil end
	local who, inside, npc, list = {}, {}, {}, {}
	local function place(name) return (name:lower():gsub("^the ", "")) end
	for _, d in ipairs(S.allDungeons()) do
		if d.fit == "now" and not d.raid then
			local g = Dn.guide(d.id, d.name)
			local at = { d = d, g = g }
			-- every foe the loot tables place in this dungeon (the new ones have no guide yet) ...
			inside[place(d.name)] = at
			-- ... and the bosses its guide names (a wing still too high for you left out)
			for _, w in ipairs(g and (g.wings or { g }) or {}) do
				if (w.lo or 0) <= lv + 2 then
					for _, st in ipairs(w.stops or {}) do if st.name then who[st.name] = at end end
				else inside[place(d.name)] = nil end
			end
		end
	end
	if next(who) or next(inside) then
		for id, line in pairs(F.LOOT.units) do
			local name, zone = line:match("^([^|]*)|([^|]*)")
			local at = name and (who[name] or zone ~= "" and inside[place(zone)])
			if at then npc[id] = { name, at } end
		end
		for id, line in pairs(F.LOOT.items) do
			local q, lvl = line:match("^gear|([2-5])|(%d+)|")
			lvl = tonumber(lvl)
			local e
			-- (the level there is that of who drops it: whether you can wear it yet, U.compare says)
			if lvl and wearable(id) then
				for u, p in line:gmatch("u(%d+):([%d.]+)") do
					local boss = npc[tonumber(u)]
					p = tonumber(p) or 0
					if boss and p >= U.CHANCE and not (e and e.p >= p) then e = { id = id, lvl = lvl, rare = tonumber(q), p = p, boss = boss[1], at = boss[2] } end
				end
			end
			list[#list + 1] = e
		end
	end
	-- the game is asked for each of these once, so never for more than a screenful of dungeons
	table.sort(list, function(a, b)
		if a.rare ~= b.rare then return a.rare > b.rare end
		if a.lvl ~= b.lvl then return a.lvl > b.lvl end
		return a.id < b.id
	end)
	for k = #list, U.MOST + 1, -1 do list[k] = nil end
	pool, poolAt = list, lv
	return list
end

-- The upgrades to be had, the biggest gain first: { id, link, name, q (quality), c (U.compare), boss, p (its
-- chance a kill), at = { d (Side's dungeon), g (its guide) } }. `waiting`: the game has yet to send some.
-- nil when there are no loot tables to look in.
function U.found()
	local i = U.spec()
	local lv = level()
	if found and found.spec == i and found.level == lv then return found end
	local list = drops()
	if not list then return nil end
	local skip = NakisRoadChar and NakisRoadChar.gearSkip or {}
	found = { spec = i, level = lv }
	for _, e in ipairs(list) do
		local name, link, q, _, _, _, _, _, loc = NR.itemInfo(e.id)
		if not link then found.waiting = true
		elseif SLOTS[loc] and not skip[e.id] and NR.itemCount(e.id) == 0 then
			local c, why = U.compare(link, i)
			if why == "blind" then found.blind = true
			elseif not c then found.waiting = true
			elseif not c.cannot and not c.later and c.delta > 0 and not c.torn then
				e.name, e.link, e.q, e.loc, e.c = name, link, q, loc, c
				found[#found + 1] = e
			end
		end
	end
	table.sort(found, function(a, b) if a.c.delta ~= b.c.delta then return a.c.delta > b.c.delta end return a.id < b.id end)
	if NR.sixty and NR.sixty.foundGear then NR.sixty.foundGear(found) end      -- (at 60 the card names the first one)
	return found
end
local changed = U.changed
function U.changed() found = nil changed() end
function U.skip(id)      -- "Not for me"; nothing said: every one you passed on comes back
	NakisRoadChar = NakisRoadChar or {}
	local s = NakisRoadChar.gearSkip
	if id then s = s or {} s[id] = true else s = nil end
	NakisRoadChar.gearSkip = s
	U.changed()
end

-- What an upgrade is better for: the stat it gains you most by, as a word ("damage", "crit").
function U.why(e, i)
	local s, best, most = U.stats(e.link) or {}, nil, 0
	local a = not e.c.empty and U.stats(e.c.was or worn(e.c.slot))
	local b = e.loc == "INVTYPE_2HWEAPON" and U.stats(worn(17))
	-- (one school's damage is spell damage here, as far as the spec casts that school)
	local function has(t, k) return t and (t[k] or 0) + (k == "spd" and U.schoolDamage(t, i) or 0) or 0 end
	local function weigh(k)
		local w = U.weight(k, i)
		if w == 0 and SHARED[k] then w = U.weight(SHARED[k], i) end
		local gain = (has(s, k) - has(a, k) - has(b, k)) * w
		if gain > most or (gain == most and best and k < best) then best, most = k, gain end
	end
	for k in pairs(s) do if not k:find("^spd:") and k ~= "spd" then weigh(k) end end
	weigh("spd")
	if not best then return nil end
	return (best == "dps" or best == "rdps") and "damage" or (U.LABEL[best] or best):gsub(" %(1%%%)", ""):lower()
end

-- An item in a few words: a weapon by the damage written on it, the rest by its score.
local function gist(link, score)
	for _, t in ipairs(tooltipLines(link) or {}) do
		local a, b = t:match("^([%d,.]+) %- ([%d,.]+)")
		if a then return ("%s to %s damage"):format(a, b) end
	end
	return ("scores %s"):format(U.fmt(score))
end

if NR.book then
	local K, D, Book = NR.kit, NR.dusk, NR.book
	-- The four stats that matter most to each spec, the first one most: the plain sliders. Where each rests at
	-- our own number (REST); left of there it counts for less than we say, right of there for more.
	local FOUR = {
		WARRIOR = "dps crit hit exp,dps crit hit exp,sta def dodge armor", PALADIN = "heal mp5 int scrit,sta def dodge armor,dps str crit hit",
		HUNTER = "rdps agi crit hit,rdps agi crit hit,rdps agi crit hit", ROGUE = "dps agi crit hit,dps agi hit crit,dps agi crit hit",
		PRIEST = "heal int mp5 spi,heal spi int mp5,sp shit spi int", SHAMAN = "sp shit scrit int,dps str crit hit,heal mp5 int scrit",
		MAGE = "sp shit scrit int,sp shit scrit int,sp shit scrit int", WARLOCK = "sp shit sta int,sp sta shit int,sp shit scrit sta",
		DRUID = "sp shit scrit int,agi str dps crit,heal int spi mp5,sta armor agi dodge",
	}
	U.FOUR = FOUR
	local REST = { 0.885, 0.654, 0.423, 0.231 }
	local PLAIN = { dps = "Weapon damage", rdps = "Ranged damage", crit = "Critical strike", scrit = "Critical strike", hit = "Hit chance", shit = "Hit chance", dodge = "Dodge chance" }
	local function said(p) return p < 0.02 and "not at all" or p < 0.33 and "a little" or p < 0.56 and "some" or p < 0.8 and "a lot" or "most" end
	local MAXROWS = 24
	local P, rows, four, also = {}, {}, {}, {}
	local W, H = 892, 640
	local all, look, tries = false, nil, 0      -- every stat showing; the item you clicked; times the game was asked again

	-- ------------------------------------------------ a stat's slider
	-- Both kinds slide from 0 to 1; a row says what that is worth. r.rest: a plain one, where it rests.
	local function partOf(r, v)
		if not r.rest then return v / r.top end
		if v <= r.def then return r.rest * v / r.def end
		return r.rest + (1 - r.rest) * (v - r.def) / math.max(1e-9, r.top - r.def)
	end
	local function worthOf(r, p)
		if not r.rest then return p * r.top end
		if p <= r.rest then return r.def * p / r.rest end
		return r.def + (r.top - r.def) * (p - r.rest) / (1 - r.rest)
	end
	-- the lit part, the diamond you hold and the word or number beside it
	local function show(r, p, v)
		local skin, s = NR.skin(), r.bar
		local fire, none = r.fire or r.held, v <= 0
		s.fill:SetWidth(math.max(0.1, r.barW * p))
		s.fill:SetShown(p > 0.004)
		s.knob:SetPoint("CENTER", s.track, "LEFT", r.barW * p, 0)
		K.paint(s.track, skin.line, 0.13)
		D.fade(s.fill, "HORIZONTAL", fire and skin.deep or skin.far, 1, fire and skin.accent or D.mix(skin.goal, skin.warm, 0.3), 1)
		D.shape(s.knob, none and not skin.light and "open" or "gem", (r.rest and 17 or 15) + ((fire and r.rest or r.hot) and 3 or 0))
		K.paint(s.knob, none and (skin.light and D.mix(skin.dim, skin.ground, 0.5) or skin.dim) or fire and skin.lit or D.mix(skin.text, skin.goal, 0.35))
		K.paint(s.lamp, skin.accent, fire and not none and (skin.light and 0.35 or 0.7) or 0)
		K.ink(r.name, none and skin.dim or skin.soft)
		if r.word then
			r.word:SetText(said(p))
			K.ink(r.word, fire and skin.title or skin.sub)
		else
			if not r.box:HasFocus() then r.box:SetText(U.fmt(v)) end
			local c = none and skin.dim or fire and skin.title or skin.text
			r.box:SetTextColor(c[1], c[2], c[3], 1)
			local l = rawget(r.box, "focused") and skin.accent or skin.line
			r.face:set(nil, skin.line[1], skin.line[2], skin.line[3], 0.05)
			r.rim:set(nil, l[1], l[2], l[3], l == skin.accent and 0.9 or r.hot and 0.35 or 0.14)
		end
	end
	local function hover(r, on)
		r.hot = on
		if r.value then show(r, partOf(r, r.pending or r.value), r.pending or r.value) end
		if not on or not r.stat then K.hideTip() return end
		NR.tips.box(r.f, function(b)
			b.title(r.name:GetText())
			if math.abs(r.def - r.value) > 1e-9 then b.line(("I suggest %s, yours is %s"):format(U.fmt(r.def), U.fmt(r.value)))
			else b.line(("I suggest %s"):format(U.fmt(r.def))) end
			b.line("Higher means it matters more", "quiet")
			b.does(r.rest and "Slide the bar to change your picks" or "Slide the bar, or type a number and press Enter")
		end, "ANCHOR_RIGHT")
	end
	local function row(parent, plain)
		local r = { f = CreateFrame("Frame", nil, parent) }
		r.name = K.text(r.f, plain and "body" or "small")
		r.name:SetPoint("LEFT")
		r.name:SetWordWrap(false)
		local s = CreateFrame("Slider", nil, r.f)
		r.bar = s
		s:SetOrientation("HORIZONTAL")
		s:SetHeight(22)
		-- the game's own thumb is the hand's hold, unseen: half of it reaches past either end of the groove
		s.track = K.flat(s, "BACKGROUND")
		s.track:SetPoint("LEFT", 7, 0) s.track:SetPoint("RIGHT", -7, 0)
		K.thin(s.track, "h", 3)
		s.fill = K.flat(s, "BORDER")
		s.fill:SetPoint("LEFT", s.track, "LEFT")
		K.thin(s.fill, "h", 3)
		s.lamp = s:CreateTexture(nil, "ARTWORK", nil, 1)
		s.lamp:SetTexture(D.ART .. "glow")
		s.lamp:SetSize(38, 38)
		s.knob = D.mark(s, "gem", 15, "ARTWORK", 2)
		s.lamp:SetPoint("CENTER", s.knob, "CENTER", 0, 0)
		s:SetThumbTexture(K.WHITE)
		local th = s:GetThumbTexture()
		if th and th.SetSize then th:SetSize(14, 22) th:SetAlpha(0) end
		s:SetMinMaxValues(0, 1)
		s:SetValueStep(0.01)
		if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end
		s:SetScript("OnValueChanged", function(_, p)
			if r.busy or not r.stat then return end
			p = math.floor(p * 100 + 0.5) / 100
			if r.rest and math.abs(p - r.rest) < 0.012 then p = r.rest end      -- our number holds it a moment
			r.pending, r.held = r.rest and p == r.rest and r.def or tonumber(("%.4g"):format(worthOf(r, p))), true
			show(r, p, r.pending)
		end)
		-- the weight is kept when you let go, so a drag is one change, not a hundred
		s:SetScript("OnMouseUp", NR.timed(function()
			local v = r.pending
			r.pending, r.held = nil, nil
			if v then U.setWeight(r.stat, v) end
		end))
		s:SetScript("OnEnter", function() hover(r, true) end)
		s:SetScript("OnLeave", function() hover(r) end)
		r.f:EnableMouse(true)
		r.f:SetScript("OnEnter", function() hover(r, true) end)
		r.f:SetScript("OnLeave", function() hover(r) end)
		if plain then
			r.word = K.text(r.f, "small", "OVERLAY", "RIGHT")
			r.word:SetPoint("RIGHT")
			r.word:SetWordWrap(false)
			return r
		end
		local e = CreateFrame("EditBox", nil, r.f)
		r.box = e
		e:SetAutoFocus(false)
		local t = K.typeOf("num", NR.skin())
		K.setFont(e, t[1], t[2])
		e:SetJustifyH("CENTER")
		e:SetMaxLetters(6)
		e:SetPoint("RIGHT")
		r.face = K.capsule(e, 11, "BACKGROUND", 1):set(K.ART .. "dusk-btn")
		r.rim = K.capsule(e, 11, "BACKGROUND", 2):set(K.ART .. "dusk-btnline")
		local function typed() return tonumber(((e:GetText() or ""):gsub(",", "."))) end
		e:SetScript("OnEnterPressed", NR.timed(function(self) self:ClearFocus() end))
		e:SetScript("OnEscapePressed", function(self) rawset(self, "back", true) self:ClearFocus() end)
		-- Enter and clicking away both keep a number you typed; Escape and anything else go back
		e:SetScript("OnEditFocusLost", NR.timed(function(self)
			self.focused = false
			self:HighlightText(0, 0)
			local v = not rawget(self, "back") and self:GetText() ~= rawget(self, "was") and typed()      -- (looked at, not typed in: left alone)
			rawset(self, "back", nil)
			if v and r.stat and math.abs(v - U.weight(r.stat)) > 1e-9 then U.setWeight(r.stat, v) else Book.redraw() end
		end))
		e:SetScript("OnEditFocusGained", function(self)
			self:HighlightText()
			self.focused = true
			if r.value then show(r, partOf(r, r.value), r.value) end
			rawset(self, "was", self:GetText())
		end)
		return r
	end
	-- one stat on one row, `w` wide: its name, the slider, and `tail` for the word or the box
	local function fill(r, stat, i, cls, parent, x, y, w, h, nameW, tail)
		r.stat, r.value, r.def = stat, U.weight(stat, i, cls), U.default(stat, i, cls)
		r.top = math.max(U.span(stat, cls), r.value)
		r.name:SetText(r.rest and PLAIN[stat] or U.LABEL[stat] or stat)
		r.name:SetWidth(nameW)
		K.shrink(r.name, nameW, r.rest and { "body", "small", "tiny" } or { "small", "tiny" })
		r.f:SetSize(w, h)
		r.f:ClearAllPoints()
		r.f:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
		r.barW = math.max(20, w - nameW - tail - 28)
		r.bar:ClearAllPoints()
		r.bar:SetPoint("LEFT", nameW + 7, 0)
		r.bar:SetWidth(r.barW + 14)
		if r.box then r.box:SetSize(tail, math.min(24, h - 2)) end
		r.busy = true
		r.bar:SetValue(partOf(r, r.value))
		r.busy = false
		r.f:Show()
	end

	-- ------------------------------------------------ the item in the round
	-- Only what you hold has a shape of its own (the rest is worn on a body): it stands before its place once
	-- the game has loaded it, and until then, or on a client that cannot, there is just the place.
	local function load(m)
		if not m.want then return end
		m:SetAlpha(0)
		pcall(m.SetItem, m, m.want)
	end
	local function stand(e)
		local want = e and (WEAPON_LOC[e.loc] or e.loc == "INVTYPE_SHIELD" or e.loc == "INVTYPE_HOLDABLE") and e.id or nil
		local m = P.model
		if want and m == nil then
			local ok
			ok, m = pcall(CreateFrame, "PlayerModel", nil, P.a)
			m = ok and m and m.SetItem and m or false
			P.model = m
			if m then
				m:EnableMouse(false)
				m:SetScript("OnShow", load)
				pcall(m.SetScript, m, "OnModelLoaded", function(self)
					if not self.want then return end
					-- the wardrobe's own way of looking at it, where the game has one
					local T = C_TransmogCollection
					if T and T.GetItemInfo and T.GetAppearanceCameraID and Model_ApplyUICamera then
						pcall(function()
							local cam = T.GetAppearanceCameraID((T.GetItemInfo(self.want)))
							if cam and cam ~= 0 then Model_ApplyUICamera(self, cam) end
						end)
					end
					K.fade(self, 0, 1, 0.25)
				end)
			end
		end
		if not m then return end
		local new = m.want ~= want
		m.want = want
		if not want then m:Hide() elseif not m:IsShown() then m:Show() elseif new then load(m) end
	end

	-- ------------------------------------------------ the place behind it
	-- Its picture, melting into the ground on the left, the right and at its foot. `p`: how far across it
	-- comes up (in two steps), and from where it goes again. The window's own lit edge stays over it.
	local function scene(e, x, w, h, p, a)
		local s, at = P.scene, e and NR.side.entrance(e.at.d)
		local g = e and e.at.g
		local map = g and (D.places() and g.wings and (g.wings[1].key or ""):find("^sm_") and "scarlet" or at and at[1]) or nil
		s.pic:SetShown(map and true or false)
		for _, v in ipairs(s) do v:SetShown(map and true or false) end
		if not map then return end
		local skin = NR.skin()
		-- the ground as it is up there (Book.lua style: a hair lighter at the head)
		local function ground() return skin.ground end
		local c, c2 = ground(0.85), ground(1 - h / H)
		s.pic:SetSize(w, h)
		s.pic:SetPoint("TOPLEFT", x, -1)
		D.view(s.pic, map, w, h, nil, 0.19, 0)
		s.pic:SetAlpha(skin.light and a * 0.8 or a)
		local function shade(i, from, to, a1, a2)
			local t = s[i]
			t:ClearAllPoints()
			t:SetPoint("TOPLEFT", x + math.floor(from * w + 0.5), -1)
			t:SetSize(math.floor(to * w + 0.5) - math.floor(from * w + 0.5), h)
			D.fade(t, "HORIZONTAL", c, a1, c, a2)
		end
		local mid = skin.light and 0.8 or 0.6
		shade(1, 0, p[1], 1, mid) shade(2, p[1], p[2], mid, 0)
		-- the Monastery's moon may stand near the edge; the zones, often bright there, go sooner and slower
		local p3, p4 = map == "scarlet" and p[3] or p[3] - 0.12, map == "scarlet" and p[4] or p[4] + 0.05
		shade(3, p3, p4, 0, 0.7) shade(4, p4, 1, 0.7, 1)
		s[5]:ClearAllPoints()
		s[5]:SetPoint("TOPLEFT", x, -math.floor(h * 0.45))
		s[5]:SetSize(w, h - math.floor(h * 0.45) + 1)
		D.fade(s[5], "VERTICAL", c2, 1, c2, 0)
	end

	-- ------------------------------------------------ an item
	-- its name in its quality's colour, moved in its own hue until it reads on this ground
	local function tone(q)
		local c = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
		local skin = NR.skin()
		if not c or not c.r then return skin.words.item end
		return K.deepen({ c.r, c.g, c.b }, skin.ground, skin.light and 4.5 or 8), { c.r, c.g, c.b }
	end
	local function figure(c)      -- "+18%"; an empty slot has nothing to be measured against but the whole of you
		local v = c.pct or c.overall
		if not v then return "Better" end
		return (v < 1 and "+%.1f%%" or "+%.0f%%"):format(v)
	end
	local function dropLine(t, o)
		local e = o.e
		if e then t.line(("%s drops it in %s, about %s%% of the time."):format(e.boss, e.at.d.name, U.fmt(e.p)), "quiet") end
	end
	local function linkOf(o) return o.e and o.e.link end      -- (the rows are pooled: a redraw asks again)
	local function itemTip(b)
		local e = b.e
		if not e then return end
		if not NR.tips.item(b, linkOf, dropLine, "ANCHOR_RIGHT") then
			NR.tips.box(b, function(t, o) t.title(o.e and o.e.name) dropLine(t, o) end, "ANCHOR_RIGHT")
		end
	end
	local function button(parent, fn)
		local b = CreateFrame("Button", nil, parent)
		b:SetScript("OnEnter", function(self) rawset(self, "hot", true) itemTip(self) end)
		b:SetScript("OnLeave", function(self) rawset(self, "hot", nil) K.hideTip() end)
		b:SetScript("OnClick", NR.timed(function(self)
			local e = self.e
			if not e then return end
			if IsModifiedClick and IsModifiedClick() and HandleModifiedItemClick then HandleModifiedItemClick(e.link) elseif fn then fn(e) end
		end))
		return b
	end

	-- ------------------------------------------------ building
	local function build(page)
		P.page = page
		local function sheet(up)
			local f = CreateFrame("Frame", nil, page)
			f:SetAllPoints()
			f:SetFrameLevel((page:GetFrameLevel() or 1) + up)
			return f
		end
		local function text(parent, role, justify)
			local t = K.text(parent, role, nil, justify)
			t:SetWordWrap(false)
			return t
		end
		-- the place and the light on the item lie on the page itself, under everything
		P.scene = { pic = page:CreateTexture(nil, "BACKGROUND", nil, 1) }
		for i = 1, 5 do P.scene[i] = K.flat(page, "BACKGROUND", 2) end
		P.lamp = D.lamp(page, 170, 190, "BORDER")
		-- P.a: the answer and what matters to you. P.over: its words, over the item in the round. P.z: every stat.
		P.a, P.over, P.z = sheet(1), sheet(6), sheet(1)
		-- the item: on either view
		P.item = button(page)
		P.item:SetFrameLevel((page:GetFrameLevel() or 1) + 7)
		P.icon = D.icon(P.item, 58)
		P.icon:SetPoint("TOPLEFT")
		P.name, P.from = text(P.item, "page"), text(P.item, "small")
		P.pct = text(P.item, "page")
		P.why = K.text(P.item, "yards")
		-- against yours
		P.new, P.newN, P.old, P.oldN = text(P.over, "yards"), text(P.over, "yards", "RIGHT"), text(P.over, "yards"), text(P.over, "yards", "RIGHT")
		P.bar = CreateFrame("Frame", nil, P.over)
		P.bar.trough, P.bar.was, P.bar.gain = K.flat(P.bar, "BACKGROUND"), K.flat(P.bar, "BORDER"), K.flat(P.bar, "BORDER")
		P.bar.cut, P.bar.notch = K.flat(P.bar, "ARTWORK", 1), K.flat(P.bar, "ARTWORK", 2)
		P.bar:SetHeight(5)
		P.bar.trough:SetAllPoints()
		P.bar.was:SetPoint("TOPLEFT") P.bar.was:SetPoint("BOTTOMLEFT")
		P.bar.gain:SetPoint("TOPLEFT", P.bar.was, "TOPRIGHT") P.bar.gain:SetPoint("BOTTOMLEFT", P.bar.was, "BOTTOMRIGHT")
		K.thin(P.bar.notch, "w", 2) K.thin(P.bar.cut, "w", 6)
		P.bar.notch:SetHeight(13) P.bar.cut:SetHeight(13)
		P.bar.notch:SetPoint("CENTER", P.bar.was, "RIGHT") P.bar.cut:SetPoint("CENTER", P.bar.was, "RIGHT")
		P.total, P.follow = text(page, "small"), text(page, "small")
		P.go = K.primary(P.over, 172, function()
			local S, e = NR.side, P.item.e
			if not e then return end
			if S.door == e.at.d.name then S.back() else S.toDoor(e.at.d) end
			Book.redraw()
		end)
		P.pass = K.textButton(P.over, "Not for me", 70, "small", "Hides it and shows the next best thing.", function()
			if P.item.e then look = nil U.skip(P.item.e.id) end
		end)
		P.pass.rest = "sub"
		-- what matters to you
		P.head, P.note = text(P.a, "pane"), text(P.a, "small")
		P.head:SetText("What matters to you")
		P.note:SetText("Slide one to change your picks.")
		for k = 1, 4 do four[k] = row(P.a, true) four[k].rest = REST[k] end
		P.alsoHead = text(P.a, "head")
		for k = 1, 6 do
			local b = button(P.a, function(e) look = e.id Book.redraw() end)
			b:SetHeight(32)
			b.icon = D.icon(b, 24)
			b.icon:SetPoint("LEFT")
			b.name, b.slot, b.pct = text(b, "body"), text(b, "small"), text(b, "body", "RIGHT")
			b.name:SetPoint("LEFT", 34, 0)
			b.pct:SetPoint("RIGHT")
			also[k] = b
		end
		P.reset = K.textButton(P.a, "Reset", 34, "small", nil, function() if U.changedCount() > 0 then U.reset() end end)
		-- every stat
		P.worth = text(P.z, "head")
		P.worth:SetText("What each stat is worth")
		for k = 1, MAXROWS do rows[k] = row(P.z) end
		P.scroll = K.scroller(P.z, 1, function() Book.redraw() end)
		P.ours = K.pill(P.z, "Back to the usual numbers", 172, nil, function() if U.changedCount() > 0 then U.reset() end end)
		local t = K.typeOf("press", NR.skin())
		K.setFont(P.ours.t, t[1], t[2])
		P.aside = K.text(P.z, "small")
		-- on both: whose weights, the switch, and the words that turn one view into the other
		local set = U.SPECS[class()] or U.SPECS.WARRIOR
		local choices = { { 0, "From talents", "Uses the talent tree with the most points." } }
		-- a set with a short name wears it here (its full name is on the line below and on tooltips), and two
		-- jobs of one tree sit side by side
		for _, k in ipairs(set.order or { 1, 2, 3 }) do choices[#choices + 1] = { k, set[k].short or set[k].name, set[k].short and set[k].name or nil } end
		P.spec = K.choice(page, choices, 18,
			function() return (NakisRoadChar and tonumber(NakisRoadChar.gearSpec)) or 0 end,
			function(key) U.setSpec(key ~= 0 and key or nil) end)
		P.on = K.switch(page, "Upgrade % on items", "upgrades", "Point at an item and it tells you how much better it is for you than what you're wearing. When a quest lets you choose a reward, the best one gets a mark.")
		P.fold = K.textButton(page, "", 10, "small", nil, function() U.showAll(not all) end)
		P.fold.rest = "sub"
		P.again = K.textButton(P.z, "Show what you passed on", 10, "small", nil, function() U.skip() end)
		P.again.rest = "title"
	end

	-- every stat with its number, or only the four that matter most
	function U.showAll(on)
		all = on and true or false
		if P.scroll then P.scroll.offset = 0 end
		Book.redraw()
	end

	-- ------------------------------------------------ drawing
	local function put(t, point, x, y, w)      -- `point` of it at (x, y) from the page's upper left; `w` its width
		t:ClearAllPoints()
		t:SetPoint(point, P.page, "TOPLEFT", x, -y)
		if w then t:SetWidth(w) end
	end
	local function long(t, w, roles)      -- fitted to `w` by its size; true when even the smallest is too long
		t:SetWidth(0)
		K.shrink(t, w, roles)
		return (t:GetStringWidth() or 0) > w + 1
	end
	local function link(b, x, y, right)      -- words you can click, as wide as they are, centred on y
		local w = math.ceil(b.t:GetStringWidth() or 40)
		b:SetWidth(w)
		b:style(NR.skin())
		put(b, right and "RIGHT" or "LEFT", x, y)
		return w
	end
	-- the specs on one line, or on two where they do not fit; returns how many lines
	local function lay(x, y, w)
		local cells, need = P.spec.cells, 0
		cells[1].t:SetText("From talents")
		for _, c in ipairs(cells) do need = need + math.ceil(c.t:GetStringWidth() or 40) end
		if need + 8 * (#cells - 1) > w then
			cells[1].t:SetText("Auto")
			need = 0
			for _, c in ipairs(cells) do need = need + math.ceil(c.t:GetStringWidth() or 40) end
		end
		put(P.spec, "LEFT", x, y)
		P.spec:lay(w)
		P.spec:refresh()
		if need + 6 * (#cells - 1) <= w then return 1 end
		local at, line = 0, 0
		for _, c in ipairs(cells) do
			local cw = math.ceil(c.t:GetStringWidth() or 40)
			if at > 0 and at + cw > w then at, line = 0, line + 1 end
			c:ClearAllPoints()
			c:SetPoint("LEFT", at, -line * 24)
			at = at + cw + 14
		end
		return line + 1
	end

	local function draw(page)
		local skin, cls = NR.skin(), class()
		local i, name, from = U.spec()
		local list = U.found()
		-- an item the game has yet to send: ask again shortly, a few times, while you look
		if list and list.waiting and tries < 6 then
			tries = tries + 1
			C_Timer.After(0.5, function() if Book.isOpen("gear") then found = nil Book.redraw() end end)
		end
		local e = list and list[1]
		for _, it in ipairs(list or {}) do if it.id == look then e = it end end
		local seeking = not e and list and list.waiting and tries < 6
		local wide = not (e or seeking) or all      -- every stat: asked for, or there is nothing to go and get
		local none = list and not e and not seeking      -- nothing to go and get
		local passed = NakisRoadChar and NakisRoadChar.gearSkip
		P.item.e = e
		P.a:SetShown(not wide) P.over:SetShown(not wide and e ~= nil) P.z:SetShown(wide)

		-- what grows with the book: at(least, usual, share of what is over)
		local small, over = math.max(0, math.min(1, (H - 380) / 260)), math.max(0, H - 640)
		local function at(a, b, k) return math.floor(a + (b - a) * small + over * (k or 0) + 0.5) end
		local L, R = Book.INK_L, W - Book.PANE_R
		local full = R - L
		local foot, bh = at(14, 30), at(30, 36)
		local fy = H - foot - bh / 2      -- the middle of the bottom line
		local strip = e and wide and H >= 560
		P.total:SetText((function() local t = U.total() return t > 0 and ("Your gear scores %s."):format(t < 10 and U.fmt(t) or NR.big(t)) or "" end)())
		P.follow:SetText((from == "talents" and "Picked from your talents: %s." or from == "guess" and "No talents yet: %s for now." or "Picked by hand: %s."):format(name))
		K.ink(P.follow, skin.sub)
		page.note:SetText(seeking and "Looking for drops at your level." or none and (UnitLevel("player") or 1) < 13 and "From around level 13, I'll show you better gear from dungeons here. Until then, point at an item in your bags to see if it's an upgrade."
			or (none or e and not wide) and list.blind and "I can't read every item in your language yet, so a better one may be missing here."
			or none and "Nothing that drops in dungeons for your level beats what you wear."
			or wide and "See which stats matter most for your gear score." or "The best upgrade you can get right now.")
		P.on:style(skin)
		P.lamp:SetShown(e and (strip or not wide) and true or false)
		P.item:SetShown(e and (strip or not wide) and true or false)

		local mw, sw = math.floor(full * 0.5156 + 0.5), math.floor(full * 0.4245 + 0.5)
		local cw = math.floor((full - math.min(44, full * 0.053)) / 2)      -- every stat: a column's width
		local sx, cx = R - sw, R - cw
		if e and (strip or not wide) then
			-- the item, who drops it and where, how much better
			local c, ts = e.c, wide and 44 or at(44, 58)
			local ty = wide and 102 or at(96, 129, 0.05)
			local ink, rim = tone(e.q)
			local deep = not wide and W > 700 and H > 480      -- room for the item in the round
			put(P.item, "TOPLEFT", L, ty)
			P.item:SetSize(wide and cw or mw, ts)
			P.icon:SetSize(ts, ts)
			P.icon:set(select(10, NR.itemInfo(e.id)), rim, skin)
			P.lamp:SetPoint("CENTER", P.item, "LEFT", ts * 0.75, 0)
			K.paint(P.lamp, skin.warm, skin.light and 0.3 or 0.16)
			local tx, room = L + ts + (wide and 15 or 17), (wide and cw or mw) - ts - 17
			P.name:SetText(e.name)
			K.shrink(P.name, room, wide and { "pane", "title", "head", "body" } or { "page", "big", "pane", "title", "head", "body" })
			K.ink(P.name, ink)
			P.from:SetText(("%s drops it in %s"):format(e.boss, e.at.d.name))
			-- two names too long for the line: a comma between them, else two small lines
			local says = P.from:GetText()
			P.from:SetWordWrap(false)
			local two = long(P.from, room, { "small" })
			if two then
				P.from:SetText(e.boss .. ", " .. e.at.d.name)
				two = long(P.from, room, { "small", "tiny" })
				if two then P.from:SetText(says) P.from:SetWordWrap(true) end
			end
			K.ink(P.from, skin.soft)
			put(P.name, "LEFT", tx, ty + ts * (two and 0.15 or 0.25), room)
			put(P.from, "LEFT", tx, ty + ts * (two and 0.74 or 0.77), room)
			-- the answer
			local x, y = wide and cx or L, wide and ty + 22 or at(178, 301, 0.25)
			P.pct:SetText(figure(c))
			local big = wide and 40 or at(48, 72)
			K.setFont(P.pct, K.typeOf("page", skin)[1], big)
			local pw = math.ceil(P.pct:GetStringWidth() or 100)
			K.ink(P.pct, skin.good)
			put(P.pct, "LEFT", x - big * 0.04, y)
			local why = U.why(e, i)
			P.why:SetText(c.empty and ("better for you,\nyour %s slot is empty"):format(U.SLOT_NAME[c.slot] or "")
				or c.plain and ("more %s\nthan yours"):format(c.plain)
				or c.pair and ("better than yours,\nwith your %s"):format(c.pair)
				or "better than yours" .. (why and (",\nmostly for its " .. why) or ""))
			local t = K.typeOf((wide or small < 0.6) and "small" or "yards", skin)
			K.setFont(P.why, t[1], t[2])
			K.ink(P.why, skin.soft)
			local gap = wide and 14 or at(12, 18)
			put(P.why, "LEFT", x + pw + gap, y, math.max(60, (wide and cw or mw) - pw - gap))
			if (P.why:GetStringHeight() or 0) > K.lineH(P.why) * 2.6 then
				P.why:SetText(c.empty and ("your %s\nis empty"):format(U.SLOT_NAME[c.slot] or "") or c.pair and "better, with\none you own" or why and "better, for\nits " .. why or "better")
			end
			if not wide then
				-- against what you wear
				y = at(218, 392, 0.4)
				local olds = c.vs or not c.empty and "what you wear"
				local r1, r2, step = y + at(9, 11), y + at(42, 61), y + at(24, 34)
				P.new:SetText(e.name) P.newN:SetText(gist(e.link, c.new))
				P.old:SetText(olds and olds .. ", yours" or "Nothing there yet")
				P.oldN:SetText(olds and gist(c.was or worn(c.slot), c.old or 0) or "")
				for k, t2 in ipairs({ P.new, P.newN, P.old, P.oldN }) do K.ink(t2, k < 3 and skin.soft or skin.sub) end
				put(P.newN, "RIGHT", L + mw, r1) put(P.oldN, "RIGHT", L + mw, r2)
				for k = 1, 2 do
					local left, right = k == 1 and P.new or P.old, k == 1 and P.newN or P.oldN
					local room2 = mw - math.ceil(right:GetStringWidth() or 0) - 14
					if long(left, room2, { "yards", "body", "small", "tiny" }) then
						left:SetText(k == 1 and "This one" or "Yours")
						K.shrink(left, room2, { "yards" })
					end
					put(left, "LEFT", L, k == 1 and r1 or r2, room2)
				end
				-- the thin bar: yours to the notch, what you gain in green
				local b = P.bar
				put(b, "LEFT", L, step, mw)
				local share = c.empty and 0 or c.pct and 1 / (1 + c.pct / 100) or c.new > 0 and math.max(0, math.min(1, c.old / c.new)) or 0
				local was = math.floor(mw * 0.92 * share + 0.5)
				b.was:SetWidth(math.max(0.1, was))
				b.gain:SetWidth(math.max(1, math.floor(mw * 0.92 + 0.5) - was))
				K.paint(b.trough, skin.line, 0.09)
				D.fade(b.was, "HORIZONTAL", D.mix(skin.dim, skin.ground, 0.35), 1, D.mix(skin.dim, skin.goal, 0.6), 1)
				D.fade(b.gain, "HORIZONTAL", skin.good, 1, D.mix(skin.good, { 1, 1, 1 }, skin.light and 0.1 or 0.3), 1)
				K.paint(b.cut, skin.ground) K.paint(b.notch, skin.soft)
				b.was:SetShown(was > 0) b.cut:SetShown(was > 0) b.notch:SetShown(was > 0)
				-- the two things to do about it
				local S, g = NR.side, e.at.g
				local door, inside = S.entrance(e.at.d), g ~= nil and NR.dungeon.here() == g
				if inside then P.go:set("You are inside", true, "The card shows the next stop.")
				elseif S.door == e.at.d.name then P.go:set("Back to the route", false)
				elseif door and not door.guess then P.go:set("Take me there", false, ("The arrow leaves the route for the entrance to %s."):format(e.at.d.name))
				else P.go:set("Take me there", true, "I don't know where its entrance is yet.") end
				P.go:SetSize(math.min(172, mw - 90), bh)
				put(P.go, "LEFT", L, fy)
				P.go:style(skin)
				link(P.pass, L + mw, fy, true)
			end
			stand(deep and e or nil)
			if P.model then
				P.model:ClearAllPoints()
				P.model:SetPoint("TOPRIGHT", page, "TOPLEFT", L + mw + 16, -10)
				P.model:SetSize(150, at(170, 294))
			end
		else stand(nil) end
		if not wide then scene(e, L + math.floor(mw * 0.23), math.floor(mw * 0.863), at(150, 234, 0.1), { 0.24, 0.52, 0.66, 0.83 }, 0.68)
		else
			local w = math.min(486, math.floor(W * 0.55))
			scene(strip and e or nil, W - w - 13, w, 184, { 0.17, 0.34, 0.74, 0.87 }, 0.56)
		end

		local set = U.pageStats(cls)
		P.on.t:SetText(wide and "Upgrade % on items" or sw < 240 and "Show on every item" or "Show this on every item")
		local n = U.changedCount(i)
		local tip = n == 0 and "You haven't changed any number, so there's nothing to put back." or ("Puts back the %d numbers you changed."):format(n)
		if not wide then
			-- what matters to you
			put(P.total, "LEFT", L, at(284, 502, 0.5), mw)
			put(P.follow, "LEFT", L, at(304, 524, 0.5), mw)
			K.ink(P.total, skin.soft)
			K.ink(P.head, skin.text) K.ink(P.note, skin.sub)
			put(P.head, "TOPLEFT", sx, 30, W - 46 - sx)
			K.shrink(P.head, W - 46 - sx, { "pane", "title", "head" })
			put(P.note, "TOPLEFT", sx, 66, sw)
			local lines = lay(sx, at(102, 121, 0.02), sw)
			local top, pitch = at(118, 160, 0.06) + (lines - 1) * 22, at(28, 44, 0.03)
			if lines > 1 then pitch = pitch - 3 end
			local keys, most, k = (FOUR[cls] or FOUR.WARRIOR), nil, 0
			for _ = 2, i do keys = keys:match(",(.*)$") or keys end
			-- the names as wide as the widest of them, so the four bars start as one
			local nameW = math.min(110, sw * 0.5)
			for stat in keys:match("^[^,]*"):gmatch("%S+") do
				k = k + 1
				four[k].name:SetWidth(0)
				four[k].name:SetText(PLAIN[stat] or U.LABEL[stat])
				nameW = math.max(nameW, math.ceil(four[k].name:GetStringWidth() or 0) + 2)
			end
			k = 0
			for stat in keys:match("^[^,]*"):gmatch("%S+") do
				k = k + 1
				local r = four[k]
				fill(r, stat, i, cls, page, sx, top + (k - 1) * pitch, sw, pitch, nameW, 56)
				r.p = partOf(r, r.value)
				if not most or r.p > most.p then most = r end
			end
			for _, r in ipairs(four) do r.fire = r == most and r.p >= 0.02 show(r, r.p, r.value) end
			local y = top + 4 * pitch + at(10, 18)
			P.fold:Show()
			P.fold.t:SetText(("Show %d more that hardly matter"):format(math.max(0, #set - 4)))
			link(P.fold, sx, y)
			-- what else its boss drops that beats yours
			local got, ay = 0, math.max(y + 18, at(250, 428, 0.4))
			local fits = math.min(#also, math.floor((fy - bh / 2 - 8 - ay - 30) / 32))
			if fits >= 1 and e then
				local more = {}
				for _, it in ipairs(list) do if it ~= e and it.boss == e.boss then more[#more + 1] = it end end
				table.sort(more, function(a, b) return (a.c.pct or 1e6) > (b.c.pct or 1e6) end)
				for _, it in ipairs(more) do
					if got < fits then
						got = got + 1
						local b, ink, rim = also[got], tone(it.q)
						b.e = it
						put(b, "TOPLEFT", sx, ay + 30 + (got - 1) * 32, sw)
						b.icon:set(select(10, NR.itemInfo(it.id)), rim, skin)
						b.pct:SetText(figure(it.c))
						b.slot:SetText(U.SLOT_NAME[it.c.slot] or "")
						K.ink(b.name, ink) K.ink(b.slot, skin.sub) K.ink(b.pct, skin.good)
						local slotX = sw - 110
						b.slot:SetPoint("LEFT", slotX, 0)
						b.slot:SetShown(sw >= 300)
						b.name:SetText(it.name)
						local nw = (sw >= 300 and slotX or sw - 46) - 42
						b.name:SetWidth(nw)
						K.shrink(b.name, nw, { "body", "small", "tiny" })
						b:Show()
					end
				end
			end
			for j = got + 1, #also do also[j]:Hide() end
			P.alsoHead:SetShown(got > 0)
			if got > 0 then
				P.alsoHead:SetText(e.boss .. " also drops")
				K.ink(P.alsoHead, skin.text)
				K.shrink(P.alsoHead, sw, { "head", "body" })
				put(P.alsoHead, "TOPLEFT", sx, ay, sw)
			end
			P.reset.tipText = tip
			P.reset.rest = n > 0 and "sub" or "dim"
			local rw = link(P.reset, R, fy, true)
			put(P.on, "LEFT", sx, fy, sw - rw - 8)
			return
		end

		-- every stat: two columns, a name, a bar you slide and a box you type a number in
		local y = strip and 68 or 0
		local lines = lay(L, 116 + y, cw)
		if lines > 1 then y = y + 20 end
		put(P.follow, "LEFT", L, 144 + y, cw)
		put(P.on, "LEFT", cx, 116 + y, cw)
		put(P.total, "LEFT", cx, 144 + y, cw)
		K.ink(P.total, skin.sub)
		y = y + 166
		P.worth:SetShown(H >= 440)
		if H >= 440 then
			K.ink(P.worth, skin.text)
			put(P.worth, "TOPLEFT", L, y, cw)
			y = y + 34
		end
		P.fold.t:SetText("Show only the four that matter most")
		-- after the stats: back to the four, and what you passed on brought back
		local ends, cells = { { P.fold, e }, { P.again, passed and list } }, #set
		for _, v in ipairs(ends) do if v[2] then cells = cells + 1 v[3] = cells end end
		local half = math.ceil(cells / 2)
		local room = fy - bh / 2 - 12 - y
		local pitch = math.max(24, math.min(32, math.floor(room / half)))
		local vis = math.max(1, math.min(half, math.floor(room / pitch)))
		P.scroll.visible = vis
		P.scroll.span = H
		P.scroll:place(y + 4, H - y - vis * pitch + 4, -(Book.PANE_R - 16))
		P.scroll:set(half)
		local off = P.scroll.offset
		local nameW = math.floor(math.min(140, math.max(cw * 0.45, cw - 112)))
		for k = 1, MAXROWS do
			local r, stat = rows[k], set[k]
			local line = (k - 1) % half - off
			if stat and line >= 0 and line < vis then
				fill(r, stat, i, cls, page, k <= half and L or cx, y + line * pitch, cw, pitch, nameW, 50)
				r.fire = math.abs(r.value - r.def) > 1e-9      -- a weight you changed burns
				show(r, partOf(r, r.value), r.value)
			else r.stat = nil r.f:Hide() end
		end
		for _, v in ipairs(ends) do
			local line = v[3] and (v[3] - 1) % half - off
			local on = line and line >= 0 and line < vis
			v[1]:SetShown(on or false)
			if on then link(v[1], cx, y + (line + 0.5) * pitch) end
		end
		P.ours.t:SetText(n == 0 and "Back to the usual numbers" or ("Back to the usual numbers (%d)"):format(n))
		P.ours.tipText = tip
		local ow = math.max(math.min(172, cw), math.ceil(P.ours.t:GetStringWidth() or 130) + 26)
		P.ours:SetSize(ow, bh)
		put(P.ours, "LEFT", L, fy)
		P.ours:style(skin)
		-- the whole aside where it fits in two lines beside the button, a shorter one where it doesn't, else none
		local ax = math.max(L + ow + 16, L + math.min(226, full * 0.27))
		put(P.aside, "LEFT", ax, fy, R - ax)
		local two = K.lineH(P.aside) * 2.4
		P.aside:SetText("You don't have to touch these. They're what your gear gives you, like Strength, and they're already set for leveling. Slide one up if it matters more to you, or down to 0 to leave it out.")
		if (P.aside:GetStringHeight() or 0) > two then P.aside:SetText("These numbers are a good start for leveling.") end
		P.aside:SetShown((P.aside:GetStringHeight() or 0) <= two)
		K.ink(P.aside, skin.sub)
	end

	-- what you wear moved while you look: once, when the change is whole
	local due
	NR.on("PLAYER_EQUIPMENT_CHANGED", function()
		found = nil
		if due or not Book.isOpen("gear") then return end
		due = true
		C_Timer.After(0.1, function() due = nil if Book.isOpen("gear") then Book.redraw() end end)
	end)

	Book.add("gear", { label = "Gear", glyph = "gem", title = "Gear and upgrades", name = "WayfarerGear", build = build, draw = draw, still = true,
		layout = function(_, w, h) W, H = w, h end,
		opened = function() found, look, tries = nil, nil, 0 end })
end
