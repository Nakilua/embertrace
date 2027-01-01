-- Embertrace Pages (loaded on demand): the Professions page of the road book. The card's foot says what each of
-- your professions wants next; this page is the whole of it, in four parts to turn between:
--   Your crafts  where you stand and what is next (ProfCraft.lua)
--   Every step   the route to 300, here
--   Shopping     what is still missing, and where to get it (ProfCraft.lua)
--   Recipes      every recipe and where to learn it (ProfCraft.lua)
-- Every step is:
--   * your professions across the top, each with its picture, a thin bar and its skill
--   * the route to 300 for the one you pick: every checkpoint hangs on the route's line with the
--     recipe it uses and how many to make; what is behind you is quiet, yours is big and lit, with
--     you as a bead on the line, and the training stops between them stand out
--   * beside it, the checkpoint you click: how many to make, each part with what you have and need,
--     and what the missing ones cost at the auction house, when an auction addon that shares its
--     prices is loaded (Auctionator). Without one, the counts are all still there.
-- It never marks where to gather. Worked out when the page opens and when your bags, your
-- skill or what you know change while you are looking; never otherwise.

local NR = _G.EmbertracePagesHost
if not NR or not NR.kit then return end
local K = NR.kit
local B = NR.book
local P = NR.prof
local D = NR.dusk
local Q = NR.profBook

local INK, mix = B.INK_L, D.mix
local STRIP_Y = B.TOP + 4         -- your professions start here
local cells, mine, road = {}, {}, {}
local spec                        -- this page as the book knows it (at the foot)
local big = false                 -- no route to show: your professions are the page
local pageW, pageH = 500, 400

-- Each profession's own picture (the game's icons, the same on every client) and a few
-- quiet words on what it makes. A real profession brings its icon from the game; these
-- stand in for the ones you are only planning.
local ART = {
	[171] = { "Trade_Alchemy", "Potions and elixirs" },
	[164] = { "Trade_BlackSmithing", "Metal armor, blades" },
	[333] = { "Trade_Engraving", "Magic for your gear" },
	[202] = { "Trade_Engineering", "Bombs and gadgets" },
	[165] = { "Trade_LeatherWorking", "Leather armor" },
	[197] = { "Trade_Tailoring", "Cloth and bags" },
	[185] = { "INV_Misc_Food_15", "Meals for the trip" },
	[129] = { "Spell_Holy_SealOfSacrifice", "Bandages" },
	[182] = { "Spell_Nature_NatureTouchGrow", "Herbs for potions" },
	[186] = { "Trade_Mining", "Ore, stone and gems" },
	[393] = { "INV_Misc_Pelt_Wolf_01", "Hides and leather" },
	[356] = { "Trade_Fishing", "Fish for the pot" },
}
-- what each main one is happiest beside (the right pane, while you choose)
local PAIR = {
	[171] = "Herbalism", [164] = "Mining", [202] = "Mining", [165] = "Skinning",
	[197] = "Cloth from enemies", [333] = "Tailoring",
	[182] = "Alchemy", [186] = "Blacksmithing", [393] = "Leatherworking", [356] = "Cooking", [185] = "Fishing",
}
local GA = NR.gathering
local function gathers(id) return GA and NR.gather and NR.gather[id] and not (NR.profs and NR.profs[id]) and true or false end
local SIDE = P.SECOND or { [185] = true, [129] = true, [356] = true }      -- Cooking, First Aid and Fishing sit beside your two
-- A craft whose steps and recipes are in a folder that isn't there: the sentence that says what to do about it.
function Q.lost(p) return not p.plan and NR.profs[p.id] and NR.gone("NakisEmber_Trades") or nil end
function Q.icon(p)
	if p.icon then return p.icon end
	local a = ART[p.id]
	return "Interface\\Icons\\" .. (a and a[1] or "INV_Misc_QuestionMark")
end
function Q.blurb(p) local a = ART[p.id] return a and a[2] or "" end
local picked          -- the skill line showing
local sel             -- the checkpoint you clicked (its number in the plan); nil: the one you are on
local herbRank
local list, pane

local function priced() return NR.farm.hasSource() or next(NR.farm.store().own) ~= nil or NR.farm.store().book == true end

-- The professions that have a plan, by name: what the page offers to pick from.
function P.choices()
	local ids = {}
	for id in pairs(NR.profs or {}) do ids[#ids + 1] = id end
	for id in pairs(NR.gather or {}) do if not (NR.profs and NR.profs[id]) then ids[#ids + 1] = id end end
	table.sort(ids, function(a, b) return P.nameOf(a) < P.nameOf(b) end)
	return ids
end
local stale = true          -- your skills changed since the list of yours was made, or it never was
NR.on("SKILL_LINES_CHANGED", function() stale = true end)
-- Picks or drops one. Two main professions at a time, like the game, the ones you have counted; false and "two" when full.
function P.choose(id)
	if not P.nameOf(id) then return false end
	NakisRoadChar = NakisRoadChar or {}
	local w, real = NakisRoadChar.planned or {}, P.real()
	NakisRoadChar.planned = w
	for k in pairs(real) do w[k] = nil end          -- (learned: no longer a plan)
	if w[id] then w[id] = nil
	elseif not P.SECOND[id] and P.mainsOf(w) + P.mainsOf(real) >= 2 then return false, "two"
	else w[id] = true end
	stale = true
	P.update()
	return true
end

-- Your professions, the ones with a plan first: { id, name, rank, max, plan }.
function Q.mine()
	stale = false
	for k = #mine, 1, -1 do mine[k] = nil end
	local real = P.real()
	Q.picking = Q.adding or not next(real)
	if Q.picking then
		-- none yet, or a place still free: every profession with a plan, to pick the ones you mean to learn
		local want = P.planned() or {}
		for _, id in ipairs(P.choices()) do if not real[id] then
			local on = want[id] and true or false
			mine[#mine + 1] = { planned = on, id = id, name = P.nameOf(id), rank = on and 1 or 0, max = 75, choose = true, on = on,
				plan = on and NR.profs[id] and P.plan(id) or nil, gather = gathers(id) }
		end end
		table.sort(mine, function(a, b)
			if (SIDE[a.id] or false) ~= (SIDE[b.id] or false) then return not SIDE[a.id] end
			return a.name < b.name
		end)
		herbRank = nil
		return mine
	end
	local all = P.professions()
	for id, p in pairs(all) do
		mine[#mine + 1] = { id = id, planned = p.planned, name = p.name or "Profession", rank = p.rank or 0, max = p.max or 0,
			plan = NR.profs and NR.profs[id] and P.plan(id) or nil, gather = gathers(id) }
	end
	table.sort(mine, function(a, b)
		if (a.plan ~= nil) ~= (b.plan ~= nil) then return a.plan ~= nil end
		if a.gather ~= b.gather then return a.gather end
		if a.name ~= b.name then return tostring(a.name) < tostring(b.name) end
		return a.id < b.id
	end)
	herbRank = all[P.HERB] and not all[P.HERB].planned and all[P.HERB].rank or nil
	if Q.canAdd() then mine[#mine + 1] = { id = "add", add = true, name = "Add a craft", icon = "Interface\\Icons\\INV_Misc_QuestionMark", rank = 0, max = 0 } end
	return mine
end
-- A main place is still free: choose for it (with Cooking learned there was no way to choose any more).
function Q.canAdd() return P.hasReal() and P.mainsOf(P.professions()) < 2 end
function Q.add(on) Q.adding, Q.pickNote = on ~= false or nil, nil Q.wantNow = true NR.tips.hide() B.redraw() end

-- What a checkpoint takes: { item, name, have, need, short, vendor } for each part, the money
-- the missing ones cost (nil when a price is not known), and how many parts are short.
local function partsOf(p, row)
	local mats = {}
	if row.info and row.info.mats then
		for _, m in ipairs(row.info.mats) do
			mats[#mats + 1] = { item = m.item, name = m.name, have = m.have, need = m.need, short = m.short, vendor = m.vendor, bank = m.bank, tool = m.tool }
		end
	else
		for _, m in ipairs(row.c[6] or {}) do
			local item, need = m[1], m[2]
			local bags, got = P.owned(item, p.id)
			mats[#mats + 1] = { item = item, name = p.plan.items[item] or ("item " .. item), have = math.min(got, need), need = need,
				short = got < need, vendor = p.plan.vendor[item] or nil, bank = math.max(0, math.min(got, need) - math.min(bags, need)) }
		end
	end
	local cost, short = 0, 0
	for _, m in ipairs(mats) do
		if m.short then
			short = short + 1
			local price = P.price(m.item)
			cost = (cost and price) and (cost + Q.pay(m.item, m.need - m.have, price)) or nil
		end
	end
	return mats, cost, short
end

-- Two stretches of one recipe in a row read as one: b goes into a.
local function join(a, b, id)
	local by = {}
	for _, m in ipairs(a.mats or {}) do by[m.item] = m end
	a.to, a.crafts = b.to, (a.crafts or 0) + (b.crafts or 0)
	if not a.mats then return end
	a.cost, a.short = 0, 0
	for _, n in ipairs(b.mats) do local m = by[n.item] if m then m.need = m.need + n.need end end
	for _, m in ipairs(a.mats) do
		local bags, got = P.owned(m.item, id)
		m.have, m.short, m.bank = math.min(got, m.need), got < m.need, math.max(0, math.min(got, m.need) - math.min(bags, m.need))
		if m.short then
			local price = P.price(m.item)
			a.short, a.cost = a.short + 1, a.cost and price and a.cost + Q.pay(m.item, m.need - m.have, price) or nil
		end
	end
end
local function spellOf(row) return row.info and row.info.spell or row.c[3] end

-- What is still to get, in few words: pieces where it is one thing, kinds where there are more ("1 thing to get" stood beside 0/62).
function Q.toGet(mats)
	local n, one, bank = 0, nil, false
	for _, m in ipairs(mats or {}) do
		if m.have < m.need then n, one = n + 1, m end
		if (m.bank or 0) > 0 then bank = true end
	end
	if n == 0 then return bank and "Some is at the bank" or "You have it all", bank and "soft" or "good" end
	return n == 1 and ("%d to get"):format(one.need - one.have) or ("%d kinds to get"):format(n), "warm", one
end
-- How prices get here: the same words wherever they are missing.
function Q.priceHint()
	return (NR.auction.on() and "Look through the auction house once" or "Click \"Get prices\" at the auction house") .. ", and I'll show what each material costs."
end

-- What is left of a step from this skill on.
local function restOf(p, c, from)
	local r = p.plan.recipes[c[3]]
	local n, mats = P.crafts(r, from, c[2]), {}
	for k, m in ipairs(r[9]) do mats[k] = { m[1], m[2] * n } end
	return { from, c[2], c[3], c[4], n, mats }
end

-- The route to 300 for one profession: a row for every checkpoint of its plan.
--   { i, from, to, name, crafts, state = "done" | "now" | "ahead", kind, info, mats, cost, short }
-- The one you are on takes the recipe the card picked for you, which may not be the plan's own.
function Q.road(p)
	for k = #road, 1, -1 do road[k] = nil end
	if p and p.gather then return GA.road(p.id, p.rank, road) end
	if not (p and p.plan) then return road end
	local now, near, rest
	for i, c in ipairs(p.plan.steps) do
		-- what you make now may end before or after its own step does: the next one begins where it ends
		local r = near and p.plan.recipes[c[3]]
		local gone = near and c[2] <= near
		if r and not gone and c[1] ~= near and r[2] <= near then c = restOf(p, c, near) end
		if r and not gone then near = nil end
		local row = { i = i, from = c[1], to = c[2], name = c[4], crafts = c[5], c = c }
		if p.rank >= c[2] then row.state = "done"
		elseif not now then
			row.state, now = "now", row
			local _, kind, info = P.status(p.id, p.rank, p.max, herbRank)
			row.kind, row.info = kind, info
			local s = info and info.step or p.rank > c[1] and restOf(p, c, p.rank)          -- (what is left from your skill on: at 299 one point, not the step's 35)
			if s then row.c, row.to, row.name, row.crafts = s, s[2], s[4], s[5] end
			if info and info.crafts then row.name, row.crafts, row.to, row.tool = info.recipe, info.crafts, info.to, info.tool end
			near = row.to
			rest = near < c[2] and p.plan.recipes[c[3]][2] <= near and restOf(p, c, near) or nil
		else
			row.state = "ahead"
		end
		if row.state ~= "done" then row.mats, row.cost, row.short = partsOf(p, row) end
		local last = road[#road]
		if last and last.to == row.from and row.from % 75 ~= 0 and spellOf(last) == spellOf(row) and (last.state == "done") == (row.state == "done") then join(last, row, p.id)
		elseif not gone then road[#road + 1] = row end
		if rest then          -- the recipe you know dries up before this step is done: the plan's own takes over
			local more = { i = i + 0.5, from = near, to = rest[2], name = rest[4], crafts = rest[5], c = rest, state = "ahead" }
			more.mats, more.cost, more.short = partsOf(p, more)
			road[#road + 1] = more
			near, rest = rest[2], nil
		end
	end
	return road
end

-- What it costs to buy every missing part from here to 300 (the Shopping part's own sum), or nil when a price is unknown.
local function costToEnd(p)
	if not (priced() and p and p.plan) then return nil end
	local list = Q.shop.list(p, "end")
	return list.blank == 0 and list.cost or nil
end

-- ---------------------------------------------------------------- small helpers
local function face(fs, role, size)
	local t = K.typeOf(role, NR.skin())
	K.setFont(fs, t[1], size or t[2])
end
-- words that must stay whole on one line: smaller role by role, then a touch smaller still
local function fit(fs, room, roles)
	K.shrink(fs, room, roles)
	local w = fs:GetStringWidth() or 0
	if w > room and room > 0 then
		local file, size = fs:GetFont()
		if not (file and size) then return end
		size = math.floor(size * room / w * 10) / 10
		for _ = 1, 4 do                                   -- (the game draws whole pixels only, so one size down may still be too wide)
			K.setFont(fs, file, math.max(8, size))
			if size <= 8 or (fs:GetStringWidth() or 0) <= room then return end
			size = size - 0.5
		end
	end
end
local function tint(c, words) return NR.hex(c) .. words .. "|r" end
local function put(fs, x, y) fs:ClearAllPoints() fs:SetPoint("LEFT", fs:GetParent(), "TOPLEFT", x, -y) end
local function putRight(fs, x, y) fs:ClearAllPoints() fs:SetPoint("RIGHT", fs:GetParent(), "TOPLEFT", x, -y) end

-- The arrow leaves the route for a trainer or a zone, until you are there or call it off.
local trip
-- (the card's craft line can have begun the same trip: one walk to one person, and either place ends it)
local function leading(name, map, x, y)
	local t = NR.arrow and NR.arrow.trip
	if not t or t.name ~= name then return false end
	return t == trip or t[1] == map and math.abs((t[2] or 0) - (x or 0)) < 0.5 and math.abs((t[3] or 0) - (y or 0)) < 0.5
end
local function ended(any)
	if NR.arrow and NR.arrow.trip and (any == true or NR.arrow.trip == trip) then NR.arrow.detour(nil) end
	trip = nil
	if B.isOpen("profs") then B.redraw() end
end
local function lead(map, x, y, name, zone, who, done)
	local A, S = NR.arrow, NR.side
	if not (A and A.detour) then return end
	if leading(name, map, x, y) then return ended(true) end
	if S and S.go then S.go(nil, true) S.door, S.lead = nil, nil end
	A.detour({ map, x, y }, name)
	trip = A.trip
	if trip then trip.zone, trip.npc, trip.kill, trip.done, trip.trains = zone and map or nil, who and who.npc, who and who.kind == "drop", done, who and who.trains end
	NR.say(("Follow the arrow to %s. Your route is paused."):format(name))
	B.redraw()
end
-- { label, fn } for a button that sends the arrow there, or takes it back
local function leadButton(label, map, x, y, name, zone, who, done)
	if not (NR.arrow and NR.arrow.detour) then return nil end
	if leading(name, map, x, y) then return { label = "Back to the route", fn = function() ended(true) end } end
	return { label = label, tip = "The arrow leaves your route until you are there.", fn = function() lead(map, x, y, name, zone, who, done) end }
end
-- someone P.teacher or P.sources named, as a button. `done`: true once you have what you went for. Nobody is led into the other side's
-- guarded home.
local function takeMe(s, label, done)
	if Q.walled(s) then return nil end
	return s and s.map and s.x and leadButton(label, s.map, s.x, s.y, s.name or s.place or "there", nil, s, done) or nil
end
Q.takeMe = takeMe
local TO = { trainer = "Take me to the trainer", vendor = "Take me to the seller", quest = "Take me to the quest", book = "Take me to the seller" }
Q.TO = TO
NR.on("ZONE_CHANGED_NEW_AREA", function() if trip and trip.zone and C_Map.GetBestMapForUnit("player") == trip.zone then ended() end end)
-- The next rank, and a recipe. No trip to somebody who would send you home again.
local function toTrain(p, who)
	if not who or Q.bookHeld(who) or who.level > (UnitLevel and UnitLevel("player") or 60) or not p.planned and p.rank < who.from then return nil end
	-- (on the way to one already: another may be nearer by now, it is the same errand)
	if trip and trip.trains == p.id and NR.arrow and NR.arrow.trip == trip then return { label = "Back to the route", fn = function() ended(true) end } end
	return takeMe(setmetatable({ trains = p.id }, { __index = who }), TO[who.kind], function() local r = P.real()[p.id] return r and r.max >= who.to or not r and not P.professions()[p.id] end)
end
local function toLearn(p, s, spell, label)
	return takeMe(s, label or TO[s.kind] or "Take me there", function() return not P.professions()[p.id] or P.known(p.id, spell) end)
end
Q.toTrain, Q.toLearn = toTrain, toLearn
-- Their own window opened, whatever kind it is: you are there (only a trainer's window ended a trip, and any trainer's did).
local function met(unit)
	if not trip or trip.zone then return end
	local guid = UnitGUID and UnitGUID(unit)
	if type(guid) ~= "string" or issecretvalue and issecretvalue(guid) then guid = nil end
	local id = guid and tonumber(guid:match("%-(%d+)%-%x+$"))
	if id and trip.npc then if id == trip.npc then ended() end return end
	if UnitName and UnitName(unit) == trip.name or unit == "npc" and (P.yards(trip[1], trip[2], trip[3]) or 99) < 12 then ended() end
end
for _, e in ipairs({ "TRAINER_SHOW", "MERCHANT_SHOW", "GOSSIP_SHOW", "QUEST_GREETING", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE" }) do NR.on(e, function() met("npc") end) end
NR.on("PLAYER_TARGET_CHANGED", function() if trip and trip.kill then met("target") end end)
-- A recipe or a rank's book you have already: "bag", "bank" or nil, and the words for it (with the book in the bag
-- the page sent you back to its far seller).
function Q.bookHeld(who)
	local item = who and who.kind == "book" and who.item
	if not item then return nil end
	return NR.itemCount(item) > 0 and "bag" or NR.itemCountBank(item) > 0 and "bank" or nil
end
function Q.heldWords(where, what)
	return where == "bag" and ("You carry the recipe for %s. Use it."):format(what) or ("You have the recipe for %s. It is in your bank. Take it out and use it."):format(what)
end
-- What stands between you and somebody: the other side's guards, the inside of a dungeon, or a land too high for you. In a
-- sentence, or "".
function Q.caution(s)
	local wall = Q.walled(s)
	if wall then return s.inside and ("Its door is inside %s, and the guards there would attack you. "):format(wall) or ("That is inside %s, and the guards there would attack you. "):format(wall) end
	if s.inside then return s.npc == 11073 and "Bring a group and kill the scorpids in her room, then she comes. " or "That is inside a dungeon, so bring a group. " end
	local low = s.map and NR.landOf and NR.landOf(s.map)
	return low and low > (UnitLevel and UnitLevel("player") or 60) + 3 and ("Careful, that land starts at level %d. "):format(low) or ""
end

-- where you are; inside a dungeon where its door is (in Uldaman the iron was said to be in Kalimdor)
function Q.here()
	if NR.shop and NR.shop.here then return (NR.shop.here()) end
	return NR.travel and NR.travel.where and (NR.travel.where())
end
-- Which zone on your continent has the most of what a rung asks for, kept until you or your level move on.
local most, truly, mostKey = {}, {}, nil      -- truly: no other zone there has more
local function mostIn(node)
	local map, level = Q.here(), UnitLevel and UnitLevel("player") or 1
	local cont = GA.continent(map) or "K"
	local key = cont .. level .. ":" .. (map or 0)
	if key ~= mostKey then mostKey = key for k in pairs(most) do most[k] = nil end end
	if most[node] == nil then
		local best, top = GA.best(node, cont, level)
		most[node], truly[node] = best or false, top
	end
	return most[node] or nil, truly[node] and "most in " or "look in "
end
-- the zone the page would send you to for a herb or vein (ProfWhere.lua puts it first), or nil
function Q.bestZone(item) local _, _, map = Q.grownIn(item) return map end
local nodeOf = {}          -- the herb or vein an item comes from
local function grownIn(item)
	if nodeOf[item] == nil then
		nodeOf[item] = false
		for _, id in ipairs({ GA.HERB, GA.MINING }) do
			local plan = GA.plan(id)
			for _, node in ipairs(plan and plan.nodes or {}) do if node.item == item then nodeOf[item] = node end end
		end
	end
	local map, words
	if nodeOf[item] then map, words = mostIn(nodeOf[item]) end
	return map and GA.zoneName(map), words, map
end

-- ---------------------------------------------------------------- the training stops
-- What stands between two ranks: { stop, at = the skill it caps, need = the skill it opens at, name, max, state }.
local items, stops = {}, {}
local start = { stop = true, start = true, i = "s1", at = 0, need = 0, max = 75 }          -- a craft you only plan: learn it
local past = { fold = 0 }          -- the row that stands for every step you have done
local function plural(n, word) return ("%d %s"):format(n, n == 1 and word or word .. "s") end
local function an(word) return (word:find("^[AEIOU]") and "an " or "a ") .. word end
local function stopWords(p, s, lit)
	local t = P.teacher(p.id, s.start and 1 or s.at, s.at)
	if t and t.place then
		local at = P.inPlace(t, true) .. (t.inside and ", a dungeon" or "")
		if t.kind == "book" then return "from a book sold " .. at end
		if t.kind == "quest" then return "from a quest " .. at end
		return lit and t.name and "with " .. t.name .. " " .. at or at
	end
	return ("at %s trainer"):format(an(p.name))
end
-- The tools the steps ahead want and you don't have: rods, a spanner, a hammer (they came as a surprise in the middle of the
-- way). One row each, just before the first step that needs it. { i, from, to, name, crafts = 1, tool = who needs it,
-- buy = the item when a vendor has it, c, mats, cost, short }, by the number of the step it stands before.
function Q.toolRows(p, steps)
	local out, n = {}, 0
	if not (p and p.plan and #p.plan.tools > 0) then return out, 0 end
	local seen = {}
	local function mark(ids) for id in ids:gmatch("%d+") do seen[tonumber(id)] = true end end
	for _, t in ipairs(p.plan.tools) do
		for id in t[3]:gmatch("%d+") do local _, got = P.owned(tonumber(id)) if got > 0 then seen[t[1]] = true end end
	end
	for _, row in ipairs(steps) do
		if row.state ~= "done" and not row.stop then
			local spell = spellOf(row)
			for _, t in ipairs(p.plan.tools) do if t[5] == spell then seen[t[1]] = true end end          -- (this step makes it)
			for _, m in ipairs(row.mats or {}) do if m.tool then seen[m.item] = true end end
			for _, t in ipairs(p.plan.tools) do
				if t[1] > 0 and not seen[t[1]] and t[4]:find("," .. spell .. ",", 1, true) then
					seen[t[1]] = true
					local r = t[5] and p.plan.recipes[t[5]]
					if r or p.plan.vendor[t[1]] then
						local parts = {}
						for k, m in ipairs(r and r[9] or { { t[1], 1 } }) do parts[k] = { m[1], m[2] } end
						local need = p.plan.recipes[spell]
						local it = { i = row.i - 0.1 + n / 1000, from = row.from, to = row.from, name = r and r[1] or t[2], crafts = 1, state = "ahead", tool = ("%s needs it"):format(need and need[1] or row.name),
							item = t[1], buy = not r and t[1] or nil, c = { row.from, row.from, r and t[5] or nil, r and r[1] or t[2], 1, parts } }
						it.first = row.state == "now" or nil      -- (it stands over the lit step: without a word it looked passed)
						it.mats, it.cost, it.short = partsOf(p, it)
						out[row], n = out[row] or {}, n + 1
						table.insert(out[row], it)
					end
				end
			end
			-- (a better one that is made on the way does for the ones below it)
			for _, t in ipairs(p.plan.tools) do if seen[t[1]] then for _, u in ipairs(p.plan.tools) do if u ~= t and u[1] > 0 and u[3]:find("%f[%d]" .. t[1] .. "%f[%D]") then seen[u[1]] = true end end end end
		end
	end
	return out, n
end
-- The checkpoints with the training stops between them, and which one is lit.
local function thread(p)
	for k = #items, 1, -1 do items[k] = nil end
	if not p or #road == 0 then return end
	local ranks = p.plan and p.plan.ranks
	if not ranks or #ranks == 0 then ranks = P.RANKS end
	local capped = not p.planned and P.trainFirst(p.rank, p.max)
	local r = 2
	if p.planned then          -- not learned yet: that comes before anything you could make
		capped = start
		start.name, start.state = p.name, "now"
		items[1] = start
	end
	local function stop()
		local s = stops[r] or { stop = true }
		stops[r] = s
		s.i, s.at, s.need, s.max, s.name = "s" .. r, ranks[r - 1][2], ranks[r][1], ranks[r][2], ranks[r][3] .. " " .. p.name
		s.state = p.max >= s.max and "done" or capped == true and "now" or "ahead"          -- (gear can lift your limit past the rank's own)
		if s.state == "now" then capped = s end
		items[#items + 1] = s
		r = r + 1
	end
	local tools = Q.toolRows(p, road)
	for _, row in ipairs(road) do
		while ranks[r] and (row.from >= ranks[r - 1][2] or row.state ~= "done" and p.max >= ranks[r][2]) do stop() end      -- one you have trained never stands ahead of you
		for _, t in ipairs(tools[row] or {}) do items[#items + 1] = t end
		items[#items + 1] = row
	end
	while ranks[r] do stop() end
	for _, it in ipairs(items) do
		if type(capped) == "table" then it.lit = it == capped else it.lit = it.state == "now" end
	end
	return type(capped) == "table" and capped or nil
end

-- ---------------------------------------------------------------- your professions, across the top
local function paintCell(c, p, skin)
	c.p = p
	local on, planned = p.id == picked, p.choose and p.on
	local lit = on or c.hot or not p.choose or planned
	c.icon:set(Q.icon(p), on and skin.accent or planned and skin.good or nil, skin)
	local v = (on or c.hot) and 1 or lit and 0.86 or 0.74
	c.icon.pic:SetVertexColor(v, v, v)
	c.glow:SetShown(on)
	K.paint(c.glow, skin.accent, skin.light and 0.3 or 0.42)
	c.name:SetText(p.name)
	fit(c.name, c.room, c.size > 40 and { "head", "body", "small", "tiny" } or c.size > 30 and { "body", "small", "tiny" } or { "small", "tiny" })
	K.ink(c.name, on and skin.head or c.hot and skin.text or lit and mix(skin.sub, skin.soft, 0.5) or skin.sub)
	c.bar:SetShown(not p.choose and not p.planned and not p.add and c.words)
	if p.add or p.planned and not p.choose then
		c.state:SetText(p.add and "One place is free" or "Not learned yet")
		K.ink(c.state, p.add and skin.sub or skin.warm)
	elseif p.choose then
		local blurb = big and c.size > 34 and not c.hot
		c.state:SetText(planned and "Planned" or blurb and Q.blurb(p) or "Click to plan")
		K.ink(c.state, planned and skin.good or skin.dim)
	else
		c.state:SetText(("%d / %d"):format(p.rank, p.max))
		K.ink(c.state, on and skin.soft or skin.sub)
		local from, to = skin.deep, skin.accent
		if p.rank >= p.max and p.rank < 300 then to = skin.warm K.ink(c.state, skin.warm)          -- full: the figure is lit, there is training to do
		elseif not on then from, to = mix(from, skin.ground, 0.3), mix(to, skin.ground, 0.32) end
		c.bar:set(p.max > 0 and p.rank / p.max or 0, skin, from, to)
		if not on then c.bar.bead:Hide() end
	end
	fit(c.state, c.room, { c.size > 30 and "small" or "tiny", "tiny" })
end

local function makeCell(page)
	local c = CreateFrame("Button", nil, page)
	c.p, c.hot, c.words, c.size, c.room = false, false, true, 46, 100
	c.glow = c:CreateTexture(nil, "BACKGROUND")
	c.glow:SetTexture(D.ART .. "glow")
	c.icon = D.icon(c, 46)
	c.icon:SetPoint("TOPLEFT")
	c.glow:SetPoint("CENTER", c.icon, "CENTER", 0, 0)
	c.name = K.text(c, "head")
	c.name:SetWordWrap(false)
	c.state = K.text(c, "small")
	c.state:SetWordWrap(false)
	c.bar = D.bar(c, 3)
	c:SetScript("OnClick", NR.timed(function(self)
		if self.p and self.p.choose then
			local ok, why = P.choose(self.p.id)
			Q.pickNote = (not ok and why == "two") and "Two main professions at a time. Click one to drop it." or nil
			picked, sel = (ok and not self.p.on) and self.p.id or nil, nil
			if Q.adding and picked then Q.adding, Q.view = nil, "craft" end
			Q.wantNow = true
			B.redraw()
		elseif self.p and self.p.add then Q.add()
		elseif self.p then
			picked, sel = self.p.id, nil
			Q.wantNow = true
			B.redraw()
		end
	end))
	c:SetScript("OnEnter", function(self)
		self.hot = true
		if not self.p then return end
		paintCell(self, self.p, NR.skin())
		if self.p.choose and (not self.words or not (big and self.size > 34)) then
			K.tip(self, self.p.name, Q.blurb(self.p) .. ". " .. (self.p.on and "Planned: click to drop it." or "Click to plan it, and I'll show you who teaches it."))
		elseif self.p.add or self.p.planned and not self.words then K.tip(self, self.p.name, self.p.add and "You can have two main professions. Choose the other one here." or "Not learned yet")
		elseif not self.p.choose and not self.words then K.tip(self, self.p.name, ("%d of %d"):format(self.p.rank, self.p.max)) end
	end)
	c:SetScript("OnLeave", function(self) self.hot = false K.hideTip() if self.p then paintCell(self, self.p, NR.skin()) end end)
	return c
end

-- One cell: its picture `size` big at (x, y), `w` wide in all; words = false leaves only the picture.
local function putCell(page, i, x, y, w, size, words, skin)
	local c = cells[i]
	if not c then c = makeCell(page) cells[i] = c end
	c.size, c.words = size, words
	local pic = not words or w >= 84          -- too narrow for both: the words stay
	local tx = pic and math.floor(size * 1.12 + 7.5) or 0
	c.room = math.max(20, w - tx)
	c:ClearAllPoints()
	c:SetPoint("TOPLEFT", x, -y)
	c:SetSize(w, size)
	c.icon:SetShown(pic)
	c.icon:SetSize(size, size)
	c.glow:SetSize(size * 2.1, size * 2.1)
	local lone = mine[i].choose and size < 27      -- one line is all there is room for: the hint keeps the rest
	c.name:SetShown(words) c.state:SetShown(words and not lone)
	put(c.name, tx, size * (lone and 0.5 or 0.26))
	local y2 = math.floor(size * 0.78 + 0.5)
	c.bar:ClearAllPoints()
	if mine[i].choose or mine[i].add or mine[i].planned or c.room < 104 then
		put(c.state, tx, y2)                  -- the bar takes a line of its own under the figure, or there is none
		c.bar:SetPoint("TOPLEFT", tx, -(size + 3))
		c.bar:SetWidth(c.room)
	else
		putRight(c.state, w, y2)
		c.bar:SetPoint("LEFT", c, "TOPLEFT", tx, -y2)
		c.bar:SetWidth(c.room - (size > 40 and 70 or 62))
	end
	paintCell(c, mine[i], skin)
	c:Show()
end

local ROOMY = 380
-- `size` pictures in `cols` columns for the ones that sit beside your two (or the ones that do not); returns how far down it got.
local function putRows(page, side, y, cols, gap, size, pitch, words, skin, widest)
	local w = math.min(widest or 240, math.floor((pageW - INK - B.INK_R - (cols - 1) * gap) / cols))
	local n = 0
	for i, m in ipairs(mine) do
		if side == nil or (SIDE[m.id] or false) == side then
			putCell(page, i, INK + (n % cols) * (w + gap), y + math.floor(n / cols) * pitch, w, size, words, skin)
			n = n + 1
		end
	end
	return n > 0 and y + (math.ceil(n / cols) - 1) * pitch + size or y, n
end
local function placeCells(page, skin)
	local room, n = pageW - INK - B.INK_R, #mine
	local roomy = room >= ROOMY
	for i = n + 1, #cells do cells[i].p = false cells[i]:Hide() end
	page.head2:Hide() page.chosen:Hide()
	if Q.picking and big then
		-- choosing: your two main ones to pick from, and under them the three that sit beside
		local cols = room >= 640 and 3 or 2
		local rows = math.ceil((n - 3) / cols) + math.ceil(3 / cols)
		local pitch = math.max(24, math.min(56, math.floor((pageH - STRIP_Y - 100) / rows)))
		local size = math.min(42, pitch - 8)
		page.head:SetText(Q.adding and "Choose one more of these" or "Choose up to two of these")
		put(page.head, INK, STRIP_Y + 9)
		local y = putRows(page, false, STRIP_Y + 32, cols, 20, size, pitch, true, skin, 300)
		page.head2:SetText("Anyone can learn these too")
		put(page.head2, INK, y + 30)
		K.ink(page.head2, skin.text)
		page.head2:Show()
		return putRows(page, true, y + 53, cols, 20, size, pitch, true, skin, 300)
	elseif Q.picking then
		if roomy and pageH >= 520 then
			return putRows(page, nil, STRIP_Y, math.min(6, math.floor((room + 14) / 142)), 14, 28, 40, true, skin)
		end
		local cols = math.floor((room + 8) / 38)
		return putRows(page, nil, STRIP_Y, cols, 8, 30, 38, false, skin, 30)
	end
	if not spec.detail and n * 138 - 26 <= room then              -- the whole width: all of them on one line
		local w = math.min(186, math.floor((room - (n - 1) * 26) / n))
		local at = 0
		for side = 0, 1 do
			for i, m in ipairs(mine) do
				if (SIDE[m.id] and 1 or 0) == side then
					putCell(page, i, INK + at * (w + 26), STRIP_Y, w, 40, true, skin)
					at = at + 1
				end
			end
		end
		return STRIP_Y + 40
	elseif Q.view ~= "steps" and (not spec.detail or pageH < 540) and n > 2 then      -- no room for their names: the hint has them
		local at = 0
		for side = 0, 1 do
			for i, m in ipairs(mine) do
				if (SIDE[m.id] and 1 or 0) == side then
					putCell(page, i, INK + at * 42, STRIP_Y, 32, 32, false, skin)
					at = at + 1
					if m.id == picked then page.chosen.name = m.name page.chosen:SetText(("%s  %s"):format(tint(skin.title, m.name), tint(skin.soft, m.planned and "Not learned yet" or ("%d / %d"):format(m.rank, m.max)))) end
				end
			end
		end
		page.chosen:SetShown(Q.view ~= "craft")
		put(page.chosen, INK + n * 42 + 6, STRIP_Y + 16)
		local free = room - n * 42 - 6
		if (page.chosen:GetStringWidth() or 0) > free then page.chosen:SetText(tint(skin.title, page.chosen.name)) end
		fit(page.chosen, free, { "body", "small", "tiny" })
		return STRIP_Y + 32
	end
	local low = roomy and 0 or 8          -- the bars hang a little lower on a narrow page
	if n <= 2 then return putRows(page, nil, STRIP_Y, 2, roomy and 26 or 14, roomy and 46 or 38, 60, true, skin) + low end
	local y, k = putRows(page, false, STRIP_Y, 2, roomy and 26 or 14, roomy and 46 or 38, 60, true, skin)
	if k > 0 then y = y + 18 + low / 2 end
	return putRows(page, true, y, 3, roomy and 18 or 10, roomy and 34 or 28, 48, true, skin) + 6
end

-- ---------------------------------------------------------------- the route
local FOOT = 22                   -- the last row stands this clear of the window's edge
local geo = { line = 111, name = 136, right = 454, tight = false }
local function lay() end
local function done(skin) return mix(skin.dim, skin.sub, 0.35) end

local function makeRow()
	local r = CreateFrame("Button", nil, list)
	r.it, r.hot = false, false
	r.wash = K.flat(r, "BACKGROUND")
	r.wash:SetPoint("TOPRIGHT") r.wash:SetPoint("BOTTOMRIGHT")
	D.round(r, r.wash, 7, "right")
	r.line = K.flat(r, "BORDER")
	K.thin(r.line, "w", 2)
	r.halo = r:CreateTexture(nil, "BORDER", nil, 2)
	r.halo:SetTexture(D.ART .. "glow")
	r.halo:SetSize(38, 38)
	r.hole = D.mark(r, "gem", 12, "ARTWORK", 1)            -- the line stops at a mark's edge
	r.mark = D.mark(r, "goal", 16, "ARTWORK", 2)
	r.heart = D.mark(r, "gem", 7, "ARTWORK", 3)
	for _, t in ipairs({ r.halo, r.mark, r.heart }) do t:SetPoint("CENTER", r.hole, "CENTER", 0, 0) end
	r.range = K.text(r, "small")
	r.text = K.text(r, "body")
	r.right = K.text(r, "small", "OVERLAY", "RIGHT")
	r.sub = K.text(r, "small")
	r.sub:SetWordWrap(true)
	r:SetScript("OnClick", NR.timed(function(self)
		if self.it and self.it.fold then
			Q.past = not Q.past
			Q.wantNow = true
			return B.redraw()
		end
		if self.it then sel, Q.part = self.it.i, nil B.redraw() end
	end))
	r:SetScript("OnEnter", function(self) self.hot = true lay() end)
	r:SetScript("OnLeave", function(self) self.hot = false lay() end)
	return r
end

-- How much taller than `lines` lines these small words stand in this much room: they are never cut.
local function over(words, room, lines)
	local t = list.probe
	face(t, "small")
	t:SetWordWrap(true)
	t:SetWidth(room)
	t:SetText(words)
	local tall = math.ceil((t:GetStringHeight() or 0) - lines * K.lineH(t))
	t:SetWidth(0)
	t:SetWordWrap(false)
	return math.max(0, tall)
end

-- What a row says at its right and under its name, and how tall that makes it.
local ONE, TWO, NOW, STOP = 28, 46, 80, 58
local function word(it, p, skin)
	local st, lit = it.state, it.lit
	it.sub, it.role, it.two = nil, "body", false
	if it.fold then
		it.words, it.say, it.ink, it.h = plural(it.fold, "step") .. " done", Q.past and "hide them" or "show them", skin.sub, ONE
		return
	end
	local room = geo.right - geo.name
	if it.start then
		it.words, it.say, it.ink, it.h = "Learn " .. it.name, "", skin.warm, NOW
		it.sub = "You haven't learned it yet. " .. stopWords(p, it, true):gsub("^%l", string.upper)
		it.h = NOW + over(it.sub, room, 2)
		return
	end
	if it.stop then
		it.words = (st ~= "done" and "Train " or "") .. it.name
		it.say, it.ink = st == "done" and "trained" or lit and "" or ("by skill %d"):format(it.at), st == "done" and mix(skin.dim, skin.good, 0.35) or skin.dim
		if lit then
			local t = P.teacher(p.id, it.at, it.at)
			local young = t and t.level > (UnitLevel and UnitLevel("player") or 60)
			it.sub = ("You are at %d of %d%s"):format(p.rank, p.max, (young and (". From level %d, "):format(t.level) or t and t.kind ~= "trainer" and ". It comes " or ". Train ") .. stopWords(p, it, true))
		elseif st ~= "done" then it.sub = ("From skill %d, %s"):format(it.need, stopWords(p, it)) end
		if geo.tight and not lit then it.say = st == "done" and "done" or "" end
		it.h = lit and NOW or st == "done" and ONE or STOP
		if it.sub then it.h = it.h + over(it.sub, room, lit and 2 or 1) end
		return
	end
	it.words = it.name
	local count
	if st == "done" then it.say, it.ink = "done", mix(skin.dim, skin.good, 0.35)
	elseif it.gather then
		local node = it.nodes and it.nodes[1]
		local map, words
		if node then map, words = mostIn(node) end
		local zone = map and GA.zoneName(map)
		it.say, it.ink = lit and "gives points" or zone or it.right, lit and skin.good or mix(skin.dim, skin.sub, 0.4)
		if lit then it.sub = zone and words:gsub("^%l", string.upper) .. tint(skin.words.place, zone) or (it.to - p.rank == 1 and "1 point to go" or ("%d points to go"):format(math.max(0, it.to - p.rank)))
		elseif geo.tight then it.sub, it.say = it.say, "" end          -- (a narrow page: where it grows stands under its name)
	elseif (it.short or 0) == 0 then it.say, it.ink = "you have it all", skin.good
	elseif it.cost and priced() then it.say, it.ink = Q.coins(it.cost), lit and skin.warm or skin.sub
	else
		it.say = geo.tight and it.short .. (it.short == 1 and " kind" or " kinds") or (Q.toGet(it.mats))
		it.ink = lit and skin.warm or mix(skin.dim, skin.sub, 0.4)
	end
	if not it.gather then
		local n = it.crafts or "?"
		if it.tool then it.sub = (it.buy and "1 to buy%s, and to keep" or "1 to make%s, and to keep"):format(it.first and " first" or "")
		elseif lit then it.sub = (Q.about(it, p) and "about " or "") .. n .. " to make" else count = "x" .. n end
	end
	it.h = lit and NOW + (it.sub and over(it.sub, room, 2) or 0) or it.sub and TWO + 4 or ONE
	-- the name first: how many to make goes where there is no room for both, and a name longer than its line takes two
	local probe = list.probe
	probe:SetText(it.say or "")
	face(probe, "small")
	room = room - (probe:GetStringWidth() or 0) - 12
	it.room = room
	if lit then return end
	probe:SetText(it.words)
	for _, role in ipairs(geo.tight and { "body", "small", "tiny" } or { "body", "small" }) do
		it.role = role
		face(probe, role)
		if (probe:GetStringWidth() or 0) <= room then break end
	end
	if (probe:GetStringWidth() or 0) > room then it.two, it.h, it.role = true, TWO, geo.tight and "tiny" or "body" end
	if count then
		local both = it.words .. "  " .. tint(st == "done" and skin.dim or mix(skin.dim, skin.sub, 0.2), count)
		probe:SetText(both)
		if it.two or (probe:GetStringWidth() or 0) <= room then it.words = both end
	end
end
-- yellow and green points are chances, not sure things: a count that leans on them is "about"
function Q.about(it, p)
	return it.crafts and it.to and it.from and it.crafts > it.to - math.max(it.from, p.rank) and it.state ~= "done"
		or it.state == "done" and it.crafts and it.crafts > it.to - it.from or false
end

-- Yours: the wash of light, the lit diamond, the line burning down to you, and you on it.
local function lightNow(it, y, first, last, skin, open)      -- (open: the row above is still to do, a tool to make first)
	local n = list.now
	local x, cy = geo.line, y + 25
	n.left:ClearAllPoints() n.right:ClearAllPoints()
	n.left:SetPoint("RIGHT", list, "TOPLEFT", x, -cy) n.left:SetSize(x - 4, 168)
	n.right:SetPoint("LEFT", list, "TOPLEFT", x, -cy) n.right:SetSize(math.min(270, geo.right - x), 168)
	local a = skin.light and 0.16 or 0.2
	K.paint(n.left, skin.accent, a) K.paint(n.right, skin.accent, a)
	n.stop.gem:ClearAllPoints()
	n.stop.gem:SetPoint("CENTER", list, "TOPLEFT", x, -cy)
	n.stop:set("go", skin)
	local to = 0
	if not it.stop and it.to > it.from then
		local part = math.max(0, math.min(1, (Q.rank - it.from) / (it.to - it.from)))
		to = math.floor(math.max(24, math.min(47, 53 * part)) + 0.5)       -- its words clear the range above and the row below
		n.you:SetText(("You, %d"):format(Q.rank))
		put(n.you, INK, cy + to)
		K.ink(n.you, skin.warm)
		n.bead:ClearAllPoints()
		n.bead:SetPoint("CENTER", list, "TOPLEFT", x, -(cy + to))
		K.paint(n.bead, skin.lit)
		K.paint(n.halo, skin.accent, skin.light and 0.5 or 0.9)
	end
	local quiet, foot = mix(skin.dim, skin.ground, 0.62), y + it.h
	local at = { y, cy - 13, cy - 3, cy + to, cy + to + 6, foot }
	local above = open and skin.far or quiet
	local col = { above, above, skin.accent, skin.accent, skin.far, skin.far }
	for i, t in ipairs(n.parts) do
		local p1, p2 = at[i], at[i + 1]
		local on = p2 > p1 and not (first and i < 3) and not (last and i > 3)
		if on then
			t:ClearAllPoints()
			t:SetPoint("TOP", list, "TOPLEFT", x, -p1)
			t:SetHeight(p2 - p1)
			D.fade(t, "VERTICAL", col[i + 1], 1, col[i], 1)
		end
		t:SetShown(on)
	end
	n.shown = true
	n.stop:shown(true)
	n.left:Show() n.right:Show()
	local me = to > 0
	n.you:SetShown(me) n.bead:SetShown(me) n.halo:SetShown(me)
end

local showing        -- the row in the pane
local function paintRow(r, it, y, k, n, skin)
	r.it = it
	local st, lit, stop = it.state, it.lit, it.stop
	local past, x = st == "done", geo.line
	local on = it == showing and not lit
	r:ClearAllPoints()
	r:SetPoint("TOPLEFT", 0, -y)
	r:SetSize(pageW - B.SHEET_R, it.h)
	local cy = lit and 25 or stop and not past and 19 or 14
	-- the line through it
	r.line:SetShown(not lit)
	if not lit then
		r.line:ClearAllPoints()
		r.line:SetPoint("TOP", r, "TOPLEFT", x, k == 1 and -cy or 0)
		r.line:SetPoint("BOTTOM", r, "BOTTOMLEFT", x, k == n and it.h - cy or 0)
		K.paint(r.line, past and mix(skin.dim, skin.ground, 0.62) or skin.far)
	end
	-- its stop
	r.hole:ClearAllPoints()
	r.hole:SetPoint("CENTER", r, "TOPLEFT", x, -cy)
	r.hole:SetShown(not lit)
	r.mark:SetShown(not lit and (stop or not past) and true or false)
	r.heart:SetShown(not lit and stop and true or false)
	r.halo:SetShown(on)
	if on then K.paint(r.halo, skin.accent, 0.45) end
	if not lit then
		local size = stop and (past and 20 or 25) or 16
		local ink = on and skin.warm or stop and (past and mix(skin.dim, skin.ground, 0.25) or skin.title) or mix(skin.dim, skin.sub, 0.45)
		D.shape(r.hole, "gem", (stop or not past) and size - 2 or 11)
		K.paint(r.hole, (stop or not past) and skin.ground or on and skin.warm or mix(skin.dim, skin.ground, 0.5))
		D.shape(r.mark, "goal", size)
		K.paint(r.mark, ink)
		r.heart:SetSize(past and 6 or 8, past and 6 or 8)
		K.paint(r.heart, ink)
	end
	-- its words
	local hot = r.hot and not lit
	local down = (stop or lit) and 2 or 0
	r.range:SetText((it.fold or it.start or it.tool) and "" or stop and tostring(it.at) or (geo.tight and "%d-%d" or "%d to %d"):format(lit and math.max(it.from, Q.rank or 0) or it.from, it.to))
	face(r.range, geo.tight and "tiny" or "small")
	put(r.range, INK, cy + down)
	K.ink(r.range, (lit or on) and skin.head or past and skin.dim or skin.sub)
	r.right:SetText(it.say)
	face(r.right, geo.tight and "tiny" or "small")
	putRight(r.right, geo.right, cy + down)
	K.ink(r.right, it.ink)
	r.text:SetWordWrap(it.two)
	r.text:SetText(it.words)
	r.text:SetWidth(it.two and it.room or 0)
	if stop or lit then
		if past then face(r.text, "head", 16.5) else face(r.text, lit and "title" or "head") end
		local room = geo.right - geo.name - (r.right:GetStringWidth() or 0) - 12
		if (r.text:GetStringWidth() or 0) > room then      -- (the step you are on never wears the smallest letters: "Enchant" goes first, the pane says it whole)
			r.text:SetText((it.words:gsub("^Enchant ", "")))
			fit(r.text, room, { "head", "body", "small" })
		end
	else face(r.text, it.role) end
	put(r.text, geo.name, it.two and it.h / 2 or cy)
	K.ink(r.text, lit and skin.text or (on or hot) and skin.text or past and done(skin) or stop and skin.title or mix(skin.sub, skin.soft, 0.6))
	r.sub:SetShown(it.sub and true or false)
	if it.sub then
		r.sub:SetText(it.sub)
		r.sub:ClearAllPoints()
		r.sub:SetPoint("TOPLEFT", geo.name, -(cy + (lit and 14 or 13)))
		r.sub:SetWidth(geo.right - geo.name)
		K.ink(r.sub, lit and skin.sub or mix(skin.dim, skin.sub, 0.45))
	end
	r.wash:SetShown(on or hot)
	if on or hot then
		r.wash:SetWidth(math.min(350, geo.right - geo.name))
		D.fade(r.wash, "HORIZONTAL", skin.accent, 0, skin.accent, on and 0.16 or 0.07)
	end
	r:Show()
end

function lay()
	local skin, n, h = NR.skin(), #items, list.tall
	local sum, fits = 0, 0
	for i = n, 1, -1 do
		sum = sum + items[i].h
		if sum > h - FOOT then break end
		fits = fits + 1
	end
	local sc, now = list.scroll, list.now
	sc.visible, sc.span = math.max(1, fits), h
	sc:set(n)
	now.stop:shown(false)
	for _, t in ipairs(now.all) do t:Hide() end
	local y, k = 0, 0
	for i = sc.offset + 1, n do
		if y >= h then break end
		local it = items[i]
		k = k + 1
		local r = list.rows[k]
		if not r then r = makeRow() list.rows[k] = r end
		paintRow(r, it, y, i, n, skin)
		if it.lit then lightNow(it, y, i == 1, i == n, skin, items[i - 1] and items[i - 1].tool and true) end
		y = y + it.h
	end
	for i = k + 1, #list.rows do list.rows[i].it, list.rows[i].hot = false, false list.rows[i]:Hide() end
	-- it melts into the window where there is more above or below
	local above, below = sc.offset > 0, y > h - FOOT + 1 and sc.offset + fits < n
	local top = skin.ground
	list.top:SetShown(above) list.foot:SetShown(below) list.sill:SetShown(below)
	D.fade(list.top, "VERTICAL", top, 0, top, 1)
	D.fade(list.foot, "VERTICAL", skin.ground, 1, skin.ground, 0)
	K.paint(list.sill, skin.ground, 1)
end

local function makeList(page)
	list = CreateFrame("Frame", nil, page)
	if list.SetClipsChildren then list:SetClipsChildren(true) end
	list.rows, list.tall = {}, 100
	list.probe = K.text(list, "body")
	list.probe:SetPoint("BOTTOMLEFT", list, "TOPLEFT", 0, 40)
	list.probe:SetAlpha(0)
	local veil = CreateFrame("Frame", nil, list)
	veil:SetAllPoints()
	veil:SetFrameLevel((list:GetFrameLevel() or 1) + 12)
	list.top, list.foot, list.sill = K.flat(veil, "OVERLAY"), K.flat(veil, "OVERLAY"), K.flat(veil, "OVERLAY")
	list.top:SetPoint("TOPLEFT") list.top:SetPoint("TOPRIGHT") list.top:SetHeight(26)
	list.sill:SetPoint("BOTTOMLEFT", 0, 0) list.sill:SetPoint("BOTTOMRIGHT", 0, 0) list.sill:SetHeight(12)
	list.foot:SetPoint("BOTTOMLEFT", 0, 12) list.foot:SetPoint("BOTTOMRIGHT", 0, 12) list.foot:SetHeight(62)
	list.scroll = K.scroller(list, 1, function() lay() end)
	list.scroll:place(8, 34, -2)
	-- the lit one's own pieces, under every row's words
	local n = { parts = {} }
	n.left, n.right = D.lamp(list, 100, 168, "BACKGROUND"), D.lamp(list, 270, 168, "BACKGROUND")
	n.left:SetTexCoord(0, 0.5, 0, 1) n.right:SetTexCoord(0.5, 1, 0, 1)
	n.stop = D.now(list, 24)
	n.halo = list:CreateTexture(nil, "BORDER", nil, 5)
	n.halo:SetTexture(D.ART .. "glow")
	n.halo:SetSize(30, 30)
	n.bead = D.mark(list, "bead", 9, "ARTWORK", 3)
	n.halo:SetPoint("CENTER", n.bead, "CENTER", 0, 0)
	n.you = K.text(list, "small")
	n.all = { n.left, n.right, n.halo, n.bead, n.you }
	for i = 1, 5 do
		local t = K.flat(list, "BORDER", 3)
		K.thin(t, "w", 2)
		n.parts[i] = t
		n.all[#n.all + 1] = t
	end
	list.now = n
	return list
end

-- ---------------------------------------------------------------- the pane
local function pictureOf(item, spell)
	local I = C_Item
	local t = item and ((I and I.GetItemIconByID and I.GetItemIconByID(item)) or (GetItemIcon and GetItemIcon(item)))
	if not t and spell then
		t = C_Spell and C_Spell.GetSpellTexture and C_Spell.GetSpellTexture(spell) or (GetSpellTexture and GetSpellTexture(spell))
	end
	return t or nil
end
local function skillLine(p) return p.planned and "You haven't learned it yet" or ("Your skill is %d of %d"):format(p.rank, p.max) end

-- What the pane beside the list says about one checkpoint: title, sub, scene; icon; num with its two lines a and b;
-- head and tail over rows of { mark, tone, pic, item, name, ink, small, price, n, nTone, part }; note; also; primary, second.
local function detail(p, row)
	local here = NR.travel and NR.travel.where and NR.travel.where() or nil
	local skin = NR.skin()
	local W = skin.words
	if not p then
		if not Q.picking then
			return { scene = here or 0, title = "No professions yet",
				sub = "Learn one from a profession trainer in any capital.",
				note = "Learn a crafting profession to see how to reach 300, what you'll need and what you already have." }
		end
		local lines, slim = {}, B.DETAIL - B.PANE_L - B.PANE_R < 240
		for _, m in ipairs(mine) do
			local with = PAIR[m.id]
			if with then lines[#lines + 1] = { "dot", m.name, slim and with:match("^%a+") or with, "dim", "sub" } end
		end
		return { plain = true, scene = here or 0, title = "Choose your crafts", primary = Q.adding and { label = "Back to your crafts", fn = function() Q.add(false) end } or nil,
			sub = slim and "Two main ones, and three beside" or "Two main ones, plus Cooking, First Aid and Fishing",
			head = "Goes well with", lines = lines, rightW = slim and 78 or 150 }
	end
	if not row and p.gather and p.rank < 300 then      -- (nothing picked yet: the rung you are on, not "Finished" at skill 1)
		for _, r in ipairs(Q.road(p)) do if r.state == "now" then row = r end end
	end
	local t = { scene = here or 0, title = row and row.name or p.name }
	if not p.plan and not p.gather then
		t.sub, t.num, t.a = Q.lost(p) and "Its steps are missing" or "No plan for this one", p.rank, ("of %d, your skill"):format(p.max)
		t.note = p.id == P.HERB and "Pick herbs to level Herbalism. The card warns you if a recipe needs an herb you can't gather yet."
			or not Q.lost(p) and "A gathering or side profession: it levels as you use it, so there is nothing to plan." or nil
		return t
	end
	if not row or p.rank >= 300 and row.state ~= "done" then
		t.sub, t.num, t.a, t.note = "Finished", p.rank, "is your skill", "You did it. At 300 there is nothing left to plan."
		return t
	end
	local function tone(words, c) return ". " .. tint(c, words) end
	if row.stop then
		-- a training stop
		local who = row.state ~= "done" and P.teacher(p.id, row.start and 1 or row.at, row.at) or nil
		local level = UnitLevel and UnitLevel("player") or 60
		t.title = (row.start and "Learn " or row.state == "done" and "" or "Train ") .. row.name
		t.sub = row.start and "Before anything else" or ("%s, at skill %d"):format(p.name, row.at) .. (row.state == "done" and tone("Done", skin.dim) or "")
		t.b = skillLine(p)
		if row.state == "done" then t.a = "You have trained this one"
		elseif row.start then t.a, t.aTone = "A trainer teaches it", "good"
		elseif p.rank < row.need then
			t.num = row.need - p.rank
			t.a = (t.num == 1 and "point" or "points") .. " until you can train it"
		else t.a = "You can train it now" t.aTone = "good" end
		if row.state ~= "done" then
			local how = ""
			if who and who.kind == "book" then
				how = ("%s comes from a book: %s. "):format(who.rank, who.title)
			elseif who and who.kind == "quest" then
				how = ("%s comes from a quest: %s. "):format(who.rank, who.title)
			end
			if who and who.name then
				how = how .. Q.asks(p, who) .. Q.caution(who)
				t.head, t.pitch = who.kind == "book" and "Who sells it" or who.kind == "quest" and "Who gives the quest" or "The nearest trainer", 40
				t.rows = Q.sourceRows({ { kind = "vendor", name = who.name, place = who.place, spot = who.spot, inside = who.inside, map = who.map, x = who.x, y = who.y } }, 1)
			end
			local young = who and who.level > level
			if young then how = how .. tint(skin.warm, ("You have to be level %d for it. "):format(who.level)) end
			t.note = how .. (row.start and "Talk to them and learn it. Then your steps begin here." or ("Your skill stops at %d until you have it. Then it can reach %d."):format(row.at, row.max))
			if young and p.rank >= row.need then t.a, t.aTone = ("Opens at level %d"):format(who.level), "warm" end
			t.primary = toTrain(p, who)
			local held = Q.bookHeld(who)
			if held then          -- (nobody to walk to)
				t.head, t.rows = nil, nil
				t.a, t.aTone = held == "bag" and "You carry the book" or "The book is in your bank", "good"
				t.note = (held == "bag" and "Use it from your bags" or "Take it out of your bank and use it") .. (young and (" once you are level %d. "):format(who.level) or p.rank < row.need and (" once your skill is %d. "):format(row.need) or ". ")
					.. ("Your skill stops at %d until then."):format(row.at)
			end
		end
		return t
	end
	if row.buy then          -- a tool a vendor sells: the same pane as from the shopping list
		t = Q.partDetail({ item = row.buy, need = 1, have = 0 })
		t.second, t.note = nil, (t.note and t.note .. " " or "") .. row.tool .. "."
		return t
	end
	t.sub = row.tool and (row.state == "now" and p.name .. ", to keep" or ("%s, at skill %d"):format(p.name, row.from))          -- (one thing to make: no "skill 1 to 1")
		or ("%s, skill %d to %d"):format(p.name, row.state == "now" and math.max(row.from, p.rank) or row.from, row.to)
	if p.gather then
		local level = UnitLevel and UnitLevel("player") or 1
		local lines, body, colour, cont = GA.detail(p.id, row, p.rank, Q.here(), level)
		local capped = p.max < 300 and p.rank >= p.max
		t.b, t.note = skillLine(p), body
		local smelt = row.state == "now" and Q.smelt(p)
		if smelt then t.note = ("%s first: %s. "):format(smelt.say, smelt.note) .. t.note end
		if row.state == "done" then t.sub, t.a = t.sub .. tone("Done", skin.dim), "You are past this one"
		elseif row.state == "ahead" or colour == "red" then
			t.sub = t.sub .. (colour == "red" and row.state ~= "ahead" and tone(("Needs skill %d"):format(row.from), skin.warm) or tone("Coming up", skin.dim))
			t.num = row.from - p.rank
			t.a = (t.num == 1 and "point" or "points") .. " until " .. (p.id == GA.HERB and "you can pick it" or p.id == GA.MINING and "you can mine it"
				or p.id == GA.SKIN and "you can skin them" or "no fish get away here")
		else
			t.sub = t.sub .. (capped and tone("Train the next rank first", skin.warm) or tone("Gives points now", skin.good))
			t.num = math.max(0, row.to - p.rank)
			local nextOne = road[row.i + 1]
			t.a = (t.num == 1 and "point" or "points") .. " until " .. (nextOne and (row.nodes and nextOne.name or nextOne.name:sub(1, 1):lower() .. nextOne.name:sub(2)) or "300")
		end
		local rows, top = {}, 1
		for _, l in ipairs(lines) do top = math.max(top, l.n or 0) end
		for _, l in ipairs(lines) do
			rows[#rows + 1] = { mark = "ring", eye = l.near, tone = l.near and "good" or "dim", name = l[2], ink = l.near and W.place or done(skin),
				small = (l.word or "") .. (l.word and l.near and ", " or "") .. (l.near and "safe for you" or ""), smallInk = l.near and mix(skin.sub, skin.good, 0.6) or skin.dim,
				n = l.n and (l.n .. (l.mine and " yours" or "")) or nil, part = l.n and l.n / top or nil, near = l.near }
		end
		if #rows > 0 then
			t.rows, t.pitch = rows, 30
			t.head = row.base and "Waters on your side of the sea" or "Most of it in " .. (cont == "E" and "the Eastern Kingdoms" or "Kalimdor")
			t.tail, t.tailTone = not row.base and "spots" or nil, "sub"
		end
		local node = row.nodes and row.nodes[1]
		local pick = row.pick          -- (a zone too high for you gets no button: the words say from which level)
		local best = pick and pick.over == 0 and pick.map or not pick and node and mostIn(node) or row.base and lines[1] and lines[1][1]
		if best and row.state ~= "done" then
			local name, m, x, y = GA.zoneName(best), GA.spot(best)
			t.primary = best == here and { label = ("You are in %s"):format(name), off = true, tip = "This is the zone to look around in." }
				or name and leadButton("Take me to " .. name, m, x, y, name, true) or nil
		end
		-- the picture: a herb on its hill where the zone pictures are installed, else the zone with the most of it
		t.scene = best or here or 0
		if p.id == GA.HERB and D.places() then t.scene = "gather"
		elseif node then t.icon = pictureOf(node.item) end
		-- a recipe of yours that waits for this very herb or ore
		for _, m in ipairs(mine) do
			local _, kind, info = nil, nil, nil
			if m.plan and node and not t.also then _, kind, info = P.status(m.id, m.rank, m.max, herbRank) end
			for _, part in ipairs(info and info.mats or {}) do
				for _, nd in ipairs(row.nodes) do
					if part.item == nd.item and part.short then
						t.also = ("%s for your %s"):format(tint(skin.soft, ("%d %s"):format(part.need - part.have, part.name)), tint(W.item, info.recipe or m.name))
					end
				end
			end
		end
		return t
	end
	local kind = row.state == "now" and row.kind or nil
	local r = p.plan.recipes[row.info and row.info.spell or row.c[3]]
	t.icon = pictureOf(r and r[8], row.info and row.info.spell or row.c[3])
	t.num = row.crafts or "?"
	local short, buy = row.short or 0, row.state ~= "done" and priced() and row.cost and (row.short or 0) > 0
	t.a = row.tool and "to make, and to keep" or "to make" .. (buy and (", about %s to buy"):format(Q.coins(row.cost))
		or row.state == "done" and ", and it is done" or row.state == "ahead" and (", once you reach %d"):format(row.from) or (B.DETAIL - B.PANE_L - B.PANE_R < 240 and ", up to %d" or ", and you reach %d"):format(row.to))
	local spell = row.info and row.info.spell or row.c[3]
	local src = r and not P.known(p.id, spell) and Q.sources(p.id, r) or nil        -- (still to learn: where it is taught or sold)
	local from, held = src and src[1], src and P.recipeHeld(p.id, spell)
	t.b = kind == "train" and "Train the next rank first" or held and (held == "bag" and "You carry its recipe" or "Its recipe is in your bank") or from and Q.learnAt(from) or skillLine(p)
	t.bTone = (kind == "train" or kind == "learn") and "warm" or "sub"
	if row.state == "done" then
		t.sub = t.sub .. tone("Done", skin.dim)
		return t
	end
	if row.state == "ahead" then t.sub = t.sub .. tone("Coming up", skin.dim) end
	local rows, blank = {}, false
	for _, m in ipairs(row.mats or {}) do
		local price = m.short and P.price(m.item)
		if m.short and not price then blank = true end
		rows[#rows + 1] = Q.partRow(m.item, m.name, m.have, m.need, m.bank or 0, price and Q.pay(m.item, math.max(1, m.need - m.have), price))
	end
	-- the rod a recipe you are about to learn takes: made first, so it stands first
	for _, tool in ipairs(row.info and row.info.needs and row.state == "now" and p.plan.tools or {}) do
		if tool[5] == row.info.needs then
			local it = Q.partRow(tool[1], tool[2], 0, 1, 0)
			it.small, it.less, it.orBuy, it.price = "you make it first", nil, nil, nil
			it.hint = "Click to see what it takes"
			local spell = tool[5]
			it.go = function() for _, x in ipairs(items) do if x.tool and x.c[3] == spell then return Q.toStep(p.id, x.i) end end Q.openPart(tool[1], 1, 0) end
			table.insert(rows, 1, it)
			break
		end
	end
	t.head, t.rows, t.pitch = "What it takes", rows, 40
	t.tail, t.tailTone = Q.toGet(row.mats)
	if from and kind ~= "train" and not held then Q.learnFirst(t, src) end
	-- why, what stops you, and where the prices come from
	local note = ""
	if kind == "train" then
		local who = P.teacher(p.id, p.rank, p.max)
		note = ("%s. It can't go higher until you train %s%s. "):format(skillLine(p), who and who.rank .. " " .. p.name or "the next rank",
			who and who.place and " " .. P.inPlace(who, true) or "") .. (who and Q.asks(p, who) .. Q.caution(who) or "")
		if who and who.level > (UnitLevel and UnitLevel("player") or 60) then note = note .. ("You have to be level %d for it. "):format(who.level) end
		t.second, t.spare = toTrain(p, who), true
	elseif held then note = Q.heldWords(held, row.name) .. " "
	elseif from then
		note = (from.name and "" or Q.learnLong(from, row.name, W, not Q.canBuyRecipe(r))) .. (kind == "learn" and not P.knownList(p.id) and ("Open your %s window once so I can see what you know. "):format(p.name) or "") .. Q.caution(from) .. Q.asks(p, from)
		t.second = toLearn(p, from, row.info and row.info.spell or row.c[3])
	end
	if row.state == "now" and row.info and row.info.why then note = note .. "Why this one: " .. row.info.why:gsub("sure points until", "a point every time until") .. ". " end
	if row.tool and row.state == "ahead" then note = note .. row.tool .. ". " end
	local i = row.state == "now" and row.info or {}
	if i.at then note = note .. ("Stand at %s to make it. "):format(i.at) end
	if short > 0 and i.spare then note = note .. "A few to spare are counted in. " end
	if short > 0 and P.held and P.held[p.id] then note = note .. Q.shared(p) end
	if not priced() then note = note .. tint(skin.dim, Q.priceHint())
	elseif blank then note = note .. tint(skin.dim, "No price seen yet for some of it.") end
	t.note = note
	t.primary = short > 0 and { label = "See the shopping list", tip = "Everything still missing, and where to get it.", fn = function() Q.scope = row.state == "now" and "step" or "end" Q.turn("shop") end }
		or t.tailTone == "soft" and { label = "Get it from the bank", off = true, tip = "You own all of it, and some lies at the bank. Take it out before you start." }
		or { label = "Ready to make", off = true, tip = "You've got all the materials. Open your profession window to start crafting." }
	return t
end

-- One part's row: what it is, where to get it, how many you have; a click lists every place that has it.
-- (a holiday vendor's price is his own: it never stands behind "or buy")
function Q.partRow(item, name, have, need, bank, price)
	local skin, miss = NR.skin(), have < need
	local words, w = "", nil
	if miss and bank <= 0 then words, w = Q.partWords(item) end
	local lead = w and Q.canGet(w) and not w.box and (w.kind == "skin" and "Skin " or w.kind == "drop" and "Kill ") or ""
	return { pic = Q.pictureOf(item) or false, item = item, name = name, ink = skin.words.item,
		small = bank > 0 and ("%d in bank"):format(bank) or miss and words or "", 
		less = w and w.map and w.name and not w.zone and Q.canGet(w) and { lead .. w.name .. "  " .. Q.spotWords(w, true), lead .. w.name .. "  " .. tint(skin.words.place, Q.placeOf(w, true) or ""), lead ~= "" and (w.kind == "skin" and "Skin in " or "Kill enemies in ") .. tint(skin.words.place, Q.placeOf(w, true) or "") or Q.spotWords(w, true) }
			or miss and bank <= 0 and w and w.spots and Q.canGet(w) and { (Q.partWords(item, false, 2)), (Q.partWords(item, false, 1)) } or nil, price = miss and price and Q.canBuy(item) and Q.coins(price) or nil, orBuy = miss and bank <= 0 and Q.orBuy(item) and not (price and w.kind == "vendor") and (price and "or buy: " .. Q.coins(price) or "or buy it") or nil,
		n = ("%d/%d"):format(have, need), nTone = miss and "soft" or "good",
		go = function() Q.openPart(item, need, have) end, hint = "Click to see everywhere you can get it" }
end
-- A recipe you still have to learn: who has it goes over what it takes.
function Q.learnFirst(t, src)
	local rows, left = Q.sourceRows(src, 2)
	if #rows == 0 then return end
	local parts = t.rows or {}
	local s, skin = src[1], NR.skin()
	if #parts > 0 and s.name and s.place then
		local at = Q.placeOf(s)
		t.brief = { head = t.head, rows = parts, tail = t.tail, tailTone = t.tailTone, sub = s.name .. "  " .. tint(skin.words.place, at) .. (Q.coordsOf(s) and "  " .. Q.coordsOf(s) or "") }
	end
	rows[#rows + 1] = { title = t.head, tail = t.tail, tailTone = t.tailTone }
	for _, r in ipairs(parts) do rows[#rows + 1] = r end
	t.head, t.rows, t.tail, t.tailTone = Q.sourceHead(src), rows, left > 0 and ("and %d more"):format(left) or nil, "sub"
end

-- Another craft of yours has first call on something this step wants.
function Q.shared(p)
	local h = P.held and P.held[p.id]
	return h and ("%s uses your %s first. "):format(h.by, h.name) or ""
end
-- What a quest that teaches you wants you to bring, and nothing for one that asks for nothing.
function Q.asks(p, s)
	local plan, out = NR.profs[p.id], {}
	for _, m in ipairs(s and s.kind == "quest" and plan and plan.asks and plan.asks[s.quest] or {}) do
		out[#out + 1] = ("%d %s"):format(m[2], plan.items[m[1]] or NR.itemInfo(m[1]) or "item " .. m[1])
	end
	return Q.before(s) .. (#out > 0 and ("The quest asks for %s. "):format((table.concat(out, ", "):gsub(", ([^,]+)$", " and %1"))) or "")
end
-- What the quest giver wants first: your level, another quest (smiths of 40 stood before somebody with nothing to say).
function Q.before(s)
	if not (s and s.kind == "quest") then return "" end
	local low = s.from and s.from > (UnitLevel and UnitLevel("player") or 60) and ("from level %d"):format(s.from)
	local after = s.after and not NR.side.did(s.after) and ("after the quest %s"):format(s.afterName)
	return (low or after) and ("You get it %s. "):format(low and after and low .. ", " .. after or low or after) or ""
end

-- Where a recipe is learned, in a few words, and in a sentence.
local ONLY = { A = "Only the Alliance can get this", H = "Only the Horde can get this" }
function Q.learnAt(s)
	local k = s.kind
	if k == "start" then return "You start with it" end
	if k == "theirs" then return ONLY[s.side] or "Only the other side can get this" end
	if k == "trainer" then return s.place and "Learn it " .. P.inPlace(s, true) or "At a trainer" end
	if k == "vendor" then return s.place and "Sold " .. P.inPlace(s, true) or "A vendor sells it" end
	if k == "quest" then return s.place and "A quest " .. P.inPlace(s, true) or "From a quest" end
	if k == "drop" then return s.place and "Drops " .. P.inPlace(s, true) or "A rare drop" end
	if k == "world" then return s.low and ("Enemies level %d to %d drop it"):format(s.low, s.high) or "A rare drop" end
	if k == "dungeon" then return "Bosses in " .. s.first .. (s.more > 0 and (" and %d more"):format(s.more) or "") end
	if k == "chest" then return s.place and "In a chest " .. P.inPlace(s, true) or "In a chest" end
	return "I don't know where yet"
end
function Q.learnLong(s, name, W, bound)          -- bound: it binds to whoever picks it up
	local at = s.place and " " .. P.inPlace(s, true) or ""
	local k = s.kind
	if k == "trainer" then
		return s.name and ("%s teaches you %s%s%s. "):format(s.name, name, at, (s.cost or 0) > 0 and " for " .. Q.coins(s.cost) or "") or ("A trainer teaches you %s. "):format(name)
	elseif k == "vendor" then return ("%s sells the recipe%s. "):format(s.name, at)
	elseif k == "quest" then return ("You get the recipe from the quest %s%s. "):format(tint(W.item, s.title), s.name and ", from " .. s.name .. at or "")
	elseif k == "drop" then return ("%s%s drops the recipe. "):format(s.name, at)
	elseif k == "dungeon" then return ("The bosses in %s drop the recipe. "):format((s.names:gsub(", ([^,]+)$", " and %1")))
	elseif k == "chest" then return ("The recipe is in %s%s. "):format(tint(W.item, s.name), at)
	elseif k == "world" then return "Many enemies drop the recipe now and then. " .. (bound and "Nobody can sell it to you. " or "The auction house is the best place to look. ")
	elseif k == "start" then return "You know this one from the start. "
	elseif k == "theirs" then return Q.learnAt(s) .. ". " .. (bound and "" or "The auction house may have it. ") end
	return "I don't know where this recipe comes from yet. "
end

local function rowItem(r) return rawget(r, "item") end      -- what the row holds now (the rows are pooled)
local function paneRow(i)
	local r = pane.rows[i]
	if r then return r end
	r = CreateFrame("Frame", nil, pane)
	r.mark = K.glyph(r, "check", 16, "ARTWORK")
	r.mark:SetPoint("CENTER", r, "LEFT", 8, 0)
	r.eye = K.glyph(r, "dot", 5, "ARTWORK", 1)
	r.eye:SetPoint("CENTER", r.mark, "CENTER", 0, 0)
	r.name, r.small = K.text(r, "body"), K.text(r, "small")
	r.price, r.n = K.text(r, "small", "OVERLAY", "RIGHT"), K.text(r, "body", "OVERLAY", "RIGHT")
	for _, fs in ipairs({ r.name, r.small, r.price, r.n }) do fs:SetWordWrap(false) end
	r.go, r.tip, r.hot = false, false, false
	r.wash = K.flat(r, "BACKGROUND")
	r.wash:SetPoint("TOPLEFT", -6, 0) r.wash:SetPoint("BOTTOMRIGHT", 6, 0)
	r.wash:Hide()
	r:SetScript("OnEnter", function(self)
		if self.go then D.fade(self.wash, "HORIZONTAL", NR.skin().accent, 0.14, NR.skin().accent, 0) self.wash:Show() end
		if rowItem(self) then NR.tips.item(self, rowItem, function(b, o) if o.tip then b.line(o.tip, "hint") end end, "ANCHOR_LEFT")
		elseif self.tip then K.tip(self, self.name:GetText() or "", self.tip, "ANCHOR_LEFT") end
	end)
	r:SetScript("OnLeave", function(self) self.wash:Hide() K.hideTip() end)
	r:SetScript("OnMouseUp", NR.timed(function(self) if self.go then self.go() end end))
	pane.rows[i] = r
	return r
end

local function makePane(d)
	pane = CreateFrame("Frame", nil, d)
	pane:SetAllPoints()
	pane:SetFrameLevel((d.over:GetFrameLevel() or 1) + 1)
	pane.rows, pane.off, pane.t = {}, 0, false
	pane.icon = D.icon(pane, 50)
	pane.num, pane.a, pane.b = K.text(pane, "clock"), K.text(pane, "body"), K.text(pane, "small")
	pane.head, pane.tail = K.text(pane, "head"), K.text(pane, "small", "OVERLAY", "RIGHT")
	pane.note, pane.head2, pane.also = K.text(pane, "small"), K.text(pane, "head"), K.text(pane, "small")
	pane.more = K.text(pane, "small")
	for _, k in ipairs({ "num", "head", "tail", "head2", "more" }) do pane[k]:SetWordWrap(false) end
	if pane.note.SetSpacing then pane.note:SetSpacing(3) end
	-- more rows than fit: the wheel brings up the rest
	pane:EnableMouseWheel(true)
	pane:SetScript("OnMouseWheel", NR.timed(function(self, delta)
		if delta < 0 and not rawget(self, "rest") then return end
		self.off = math.max(0, self.off - delta * B.WHEEL)
		Q.dress()
		NR.tips.refresh()      -- the row under the pointer is another one now
	end))
end

-- Lays the pane's own pieces over the shell's: its picture, its two lines and its buttons are drawn by B.show.
function Q.dress()
	local t, d = pane and pane.t, NakisRoadDetail
	if not (t and d) then if pane then pane:Hide() end return end
	pane:SetShown(not t.plain)
	if t.plain then return end
	local skin = NR.skin()
	local x, h = B.PANE_L, B.HEIGHT
	local cw = B.DETAIL - x - B.PANE_R
	local tight = h < 540 or cw < 270
	local T = t.T
	local ic = t.icon and cw >= 200
	if ic and tight then                               -- the name in full comes before its picture
		d.title:SetWidth(0)
		face(d.title, "head")
		ic = (d.title:GetStringWidth() or 0) <= cw - 62
	end
	pane.icon:SetShown(ic and true or false)
	if ic then
		pane.icon:set(t.icon, mix(skin.warm, skin.ground, 0.45), skin)
		pane.icon.pic:SetVertexColor(0.94, 0.94, 0.94)
		pane.icon:SetSize(tight and 40 or 50, tight and 40 or 50)
		pane.icon:ClearAllPoints()
		pane.icon:SetPoint("TOPRIGHT", -B.PANE_R, -(T + 3))
	end
	d.title:ClearAllPoints()
	d.title:SetPoint("LEFT", d, "TOPLEFT", x, -(T + 18))
	d.title:SetPoint("RIGHT", d, "TOPRIGHT", -B.PANE_R - (ic and 62 or 0), -(T + 18))
	fit(d.title, cw - (ic and 62 or 0), { "page", "big", "pane", "title", "head" })
	K.ink(d.title, skin.text)
	d.sub:ClearAllPoints()
	d.sub:SetPoint("LEFT", d, "TOPLEFT", x, -(T + 49))
	fit(d.sub, cw - (ic and 62 or 0), { "small", "tiny" })
	if t.scene == "gather" then
		-- the herb stands at the right of its picture, clear of the words
		local w, tall = d.scene.pic:GetWidth() or 1, d.scene.pic:GetHeight() or 1
		local ph = math.min(343, 1017 * tall / w)
		local pw = ph * w / tall
		d.scene.pic:SetTexCoord((1017 - pw) / 1024, 1017 / 1024, 0, ph / 512)
	end
	-- the one figure that matters, and what it means
	local y, size = T + (tight and 64 or 72), tight and 44 or 62
	local num = t.num and tostring(t.num)
	pane.num:SetShown(num and true or false)
	local tx = x
	if num then
		pane.num:SetText(num)
		face(pane.num, "clock", size)
		K.ink(pane.num, skin.title)
		tx = x - 2 + math.max(tight and 22 or 34, math.ceil(pane.num:GetStringWidth() or 30)) + (tight and 14 or 18)
	end
	pane.a:SetText(t.a or "") pane.b:SetText(t.b or "")
	K.ink(pane.a, skin[t.aTone or "soft"]) K.ink(pane.b, skin[t.bTone or "sub"])
	pane.a:SetWidth(0)
	face(pane.a, "body")
	if tight and (pane.a:GetStringWidth() or 0) > x + cw - tx then face(pane.a, "small") end
	pane.a:SetWidth(x + cw - tx) pane.b:SetWidth(x + cw - tx)
	local ha, hb = pane.a:GetStringHeight() or 18, t.b and (pane.b:GetStringHeight() or 17) or 0
	local tall = math.max(num and size - 4 or 0, ha + (t.b and hb + 3 or 0))
	if num then put(pane.num, x - 2, y + tall / 2) end
	pane.a:ClearAllPoints() pane.b:ClearAllPoints()
	pane.a:SetPoint("TOPLEFT", tx, -(y + (tall - ha - (t.b and hb + 3 or 0)) / 2))
	pane.b:SetPoint("TOPLEFT", pane.a, "BOTTOMLEFT", 0, -3)
	y = y + tall + (tight and 12 or t.pitch == 30 and 22 or 31)
	-- the rows, under their heading
	local floor_ = h - (t.primary and (d.second:IsShown() and t.second and 92 or 80) or t.second and 80 or 26)
	local brief = h < 540 and t.brief or t                 -- (a small window: who has it stands in the line under the title)
	local rows = brief.rows
	if brief ~= t then d.sub:SetText(brief.sub) fit(d.sub, cw - (ic and 62 or 0), { "small", "tiny" }) end
	local n, shown = rows and #rows or 0, 0
	pane.head:SetShown(n > 0) pane.tail:SetShown(n > 0 and brief.tail and true or false)
	pane.rest = false
	if n > 0 then
		pane.tail:SetText(brief.tail or "")
		K.ink(pane.tail, skin[brief.tailTone or "sub"])
		pane.head:SetText(brief.head)
		fit(pane.head, cw - (brief.tail and (pane.tail:GetStringWidth() or 0) + 12 or 0), { "head", "body", "small" })
		K.ink(pane.head, skin.text)
		put(pane.head, x, y + 13)
		putRight(pane.tail, x + cw, y + ((select(2, pane.head:GetFont()) or 17) < 16 and 13 or 15))      -- (on one line with the heading, whatever its size)
		y = y + (tight and 28 or 34)
		local pitch = math.max(26, math.min(t.pitch, math.floor((floor_ - y) / n)))
		local figures = 0
		for i = 1, n do                                   -- the figures' column is as wide as the widest of them
			local r = paneRow(i)
			face(r.n, "body")
			r.n:SetText(rows[i].n or "")
			figures = math.max(figures, r.n:GetStringWidth() or 0)
		end
		local bar = not tight and rows[1].part and 52 or 0       -- the bars are alike in every row, or not there at all
		for i = 1, bar > 0 and n or 0 do
			local r, it = paneRow(i), rows[i]
			face(r.name, "body") face(r.small, "small")
			r.name:SetText(it.name) r.small:SetText(it.small)
			bar = math.min(bar, cw - math.max(figures, 26) - 50 - (r.name:GetStringWidth() or 0) - (it.small ~= "" and 9 + (r.small:GetStringWidth() or 0) or 0))
		end
		if bar < 26 then bar = 0 end
		pane.off = math.max(0, math.min(pane.off, n - 1))
		local at = pane.off
		for i = 1, n do
			local r, it = paneRow(i), rows[at + i]
			local pic = it and it.pic ~= nil
			if not it then break end
			local nx = (it.who or it.title) and 0 or pic and (it.mark and 65 or 38) or 28
			-- what it takes to say it all on one line; else the small words go under the name
			face(r.name, "body") face(r.small, "small")
			r.name:SetText(it.name or it.title) r.small:SetText(it.small or "") r.price:SetText(it.orBuy or it.price or "") r.n:SetText(it.n or "")
			if it.title then r.name:SetText(it.title) r.n:SetText("") end
			local col = figures > 0 and math.max(figures, it.price and 38 or 26) or 0
			local small, right = it.small or "", cw - col - (col > 0 and 10 or 0)
			local lone = nx + (r.name:GetStringWidth() or 0)
			local pays = (it.orBuy or it.price) and (r.price:GetStringWidth() or 0) + 14 or 0
			if pays > 0 and lone > right - pays then       -- no room beside the name: the price goes under it
				small, pays = it.orBuy and small .. "  " .. it.orBuy or it.price .. (small ~= "" and ", " .. small or ""), 0
				r.small:SetText(small) r.price:SetText("")
			end
			right = right - pays
			local wide = lone + (small ~= "" and 9 + (r.small:GetStringWidth() or 0) or 0)
			local two = wide > lone and (it.who or it.go or wide > right) and true or false
			local tallRow = it.title and 36 or two and math.max(pitch, 40) or pitch
			if y + tallRow > floor_ + 1 or (i < n - at and shown > 0 and y + tallRow + 20 > floor_ and y + tallRow * (n - at - i + 1) > floor_ + 1) then
				pane.rest = n - at - shown
				break
			end
			r:ClearAllPoints()
			r:SetPoint("TOPLEFT", x, -y)
			r:SetSize(cw, tallRow)
			r.item, r.go, r.tip = it.item, it.go or false, it.tip or it.hint or false
			r:EnableMouse((it.item or it.go) and true or false)
			if not r.go then r.wash:Hide() end
			r.mark:SetShown(it.mark and true or false)
			if it.mark then K.setGlyph(r.mark, it.mark) K.paint(r.mark, skin[it.tone]) end
			r.eye:SetShown(it.eye and true or false)
			K.paint(r.eye, skin[it.tone or "sub"])
			if pic then
				if not rawget(r, "icon") then r.icon = D.icon(r, 26) end
				r.icon:SetPoint("LEFT", it.mark and 28 or 0, 0)
				r.icon:set(it.pic or nil, nil, skin)
			end
			if rawget(r, "icon") then r.icon:SetShown(pic) end
			fit(r.name, right - nx, it.title and { "head", "body", "small" } or { "body", "small", "tiny" })
			put(r.name, nx, tallRow / 2 - (two and 9 or it.title and -3 or 0))
			r.small:ClearAllPoints()
			for _, words in ipairs(two and it.less or {}) do                    -- a narrow pane: fewer words, not smaller ones
				if (r.small:GetStringWidth() or 0) <= cw - nx then break end
				r.small:SetText((it.price and not it.orBuy and small:sub(1, #it.price) == it.price and it.price .. ", " or "") .. words .. (it.orBuy and small:sub(-#it.orBuy) == it.orBuy and "  " .. it.orBuy or ""))
			end
			if two then put(r.small, nx, tallRow / 2 + 9) fit(r.small, cw - nx, { "small", "tiny" })
			else face(r.small, "small") r.small:SetPoint("LEFT", r.name, "RIGHT", 9, -0.5) end
			K.ink(r.name, it.title and skin.text or it.ink) K.ink(r.small, it.smallInk or skin.sub)
			if it.title and it.tail then r.n:SetText(it.tail) end
			face(r.n, it.title and "small" or "body")
			local level = tallRow / 2 - (two and not it.title and bar == 0 and 9 or 0)          -- on the name's own line: the words under it get the whole width
			putRight(r.n, cw, it.title and tallRow / 2 + 4 or level)
			K.ink(r.n, skin[it.title and it.tailTone or it.nTone or "soft"])
			putRight(r.price, cw - col - 10, level)
			K.ink(r.price, skin.sub)
			if bar > 0 and not rawget(r, "bar") then r.bar = D.bar(r, 3) end
			if rawget(r, "bar") then
				r.bar:SetShown(bar > 0)
				if bar > 0 then
					r.bar:ClearAllPoints()
					r.bar:SetPoint("RIGHT", r, "RIGHT", -(math.max(col, 26) + 12), 0)
					r.bar:SetWidth(bar)
					r.bar:set(it.part, skin, it.near and mix(skin.title, skin.ground, 0.45) or mix(skin.dim, skin.ground, 0.2), it.near and skin.title or mix(skin.dim, skin.ground, 0.2))
					r.bar.bead:Hide()
				end
			end
			r:Show()
			shown = shown + 1
			y = y + tallRow
		end
	end
	for i = shown + 1, #pane.rows do pane.rows[i]:Hide() end
	pane.more:SetShown(pane.rest and true or false)
	if pane.rest then
		pane.more:SetText(shown > 0 and ("and %d more. Scroll down"):format(pane.rest) or ("%d of them. Scroll down"):format(pane.rest))
		put(pane.more, x, y + (y + 28 <= floor_ and 14 or 9))
		K.ink(pane.more, skin.dim)
		y = y + 20
	end
	-- the quiet words under them, where there is room for all of them
	local function under(fs, words, gap)
		local on = words and words ~= "" and not pane.rest
		if on then
			fs:SetText(words)
			fs:SetWidth(cw)
			K.ink(fs, skin.sub)
			local tallOne = fs:GetStringHeight() or 18
			on = y + gap + tallOne <= floor_ + 2
			if on then
				fs:ClearAllPoints()
				fs:SetPoint("TOPLEFT", x, -(y + gap))
				y = y + gap + tallOne
			end
		end
		fs:SetShown(on and true or false)
		return on
	end
	local was = y
	if t.also and y + 60 <= floor_ then
		if under(pane.note, t.note, 8) and y + 58 > floor_ then pane.note:Hide() y = was end      -- what you also need it for comes before an aside
		pane.head2:SetText("You also need it")
		K.ink(pane.head2, skin.text)
		put(pane.head2, x, y + 28)
		y = y + 41
		pane.head2:SetShown(under(pane.also, t.also, 0))
	else
		pane.head2:Hide() pane.also:Hide()
		under(pane.note, t.note, n > 0 and 10 or 0)
	end
end

-- anything else shown in the book's pane puts these pieces away
local under = B.show
function B.show(s)
	if pane then pane:Hide() end
	under(s)
end

local function show(t)
	local was = pane and pane.t
	if NakisRoadDetail and not pane then makePane(NakisRoadDetail) end
	if not pane then return B.show(t) end
	if not (was and was.title == t.title) then pane.off = 0 end
	pane.t = t
	t.T = math.floor(math.max(96, math.min(230, 160 + (B.HEIGHT - 640) * 0.25)))
	if t.plain then B.show(t)
	else
		if B.HEIGHT < 440 and t.spare then t.second = nil end        -- the training stop itself has it
		B.show({ title = t.title, sub = t.sub, scene = t.scene, hero = t.T + 22, primary = t.primary, second = t.second })
	end
	Q.dress()
end
Q.detail = detail

-- ---------------------------------------------------------------- the four parts, and turning between them
Q.VIEWS = { { "craft", "Your crafts" }, { "steps", "Every step", pane = true }, { "shop", "Shopping" }, { "book", "Recipes", pane = true } }
Q.view = "craft"
local function viewNow() if Q.picking then return Q.VIEWS[2] end for _, v in ipairs(Q.VIEWS) do if v[1] == Q.view then return v end end end
-- the pane is there for the two parts that use it, and gives its room to the other two
local function fitPane()
	local want = viewNow().pane or Q.partOpen() and true or false
	if spec.detail == want then return end
	spec.detail = want
	if NakisRoadDetail then NakisRoadDetail:SetShown(want) end
	if not want then
		B.shown = nil
		if pane then pane:Hide() end
	end
	B.layout()
end
-- What you turn to comes up softly, as the pane at the right does; it stands still at once with motion off or Calm on.
local settle = {}
function Q.settle()
	local f = Q.view == "craft" and Q.craft.f or Q.view == "shop" and Q.shop.f or Q.view == "book" and Q.book.f or list
	if not f or not (NR.rewards and NR.rewards.moving()) then return end
	settle[f] = settle[f] or K.arrive(f, 0.18, 4, nil, true)
	settle[f]()
end
function Q.turn(view)
	local other = view ~= Q.view
	Q.view, sel, Q.part, Q.adding = view, nil, nil, nil
	Q.wantNow = true
	NR.tips.hide()
	B.redraw()
	if other then Q.settle() end
end
-- one step of a profession, on the part that lists them all
function Q.toStep(id, i) picked = id Q.turn("steps") sel = i B.redraw() end
function Q.pick(id) picked, sel, Q.part, Q.adding = id, nil, nil, nil end

local function makeTabs(page)
	page.tabs = {}
	page.top = CreateFrame("Frame", nil, page)
	page.veil = K.flat(page.top, "BACKGROUND")          -- over the pane's picture, so the words on it can be read
	D.round(page.top, page.veil, B.RADIUS, "right")
	for i, v in ipairs(Q.VIEWS) do
		local b = CreateFrame("Button", nil, page.top)
		b.view = v[1]
		b.text = K.text(b, "title", "OVERLAY", "CENTER")
		b.text:SetPoint("CENTER")
		b.text:SetText(v[2])
		b.line = K.flat(b, "ARTWORK")
		K.thin(b.line, "h", 2)
		b.line:SetPoint("BOTTOMLEFT", 6, 0) b.line:SetPoint("BOTTOMRIGHT", -6, 0)
		b:SetScript("OnClick", NR.timed(function(self) Q.turn(self.view) end))
		b:SetScript("OnEnter", function(self) K.ink(self.text, NR.skin().title) end)
		b:SetScript("OnLeave", function(self) K.ink(self.text, Q.view == self.view and NR.skin().title or NR.skin().soft) end)
		page.tabs[i] = b
	end
end
-- Level with the title, left of the close cross; under it where the book is too narrow for both.
local function placeTabs(page, skin)
	local top = page.top
	top:SetShown(not Q.picking)
	if Q.picking then return false end
	if NakisRoadDetail then top:SetFrameLevel((NakisRoadDetail:GetFrameLevel() or 1) + 4) end
	page.veil:SetShown(spec.detail)
	if spec.detail then
		page.veil:ClearAllPoints()
		page.veil:SetPoint("TOPLEFT", page, "TOPRIGHT", 0, -1)
		page.veil:SetSize(B.DETAIL - 1, 92)
		D.fade(page.veil, "VERTICAL", skin.ground, 0, skin.ground, 0.94)
	end
	local all = B.WIDTH - B.RAIL
	local free = all - INK - (page.title:GetStringWidth() or 160) - 30 - B.PANE_R - 34
	local gap, wide = 24, 0
	for _, role in ipairs({ "title", "body", "small" }) do
		wide = 0
		for _, b in ipairs(page.tabs) do face(b.text, role) wide = wide + math.ceil(b.text:GetStringWidth() or 60) + gap + 4 end
		if wide <= free then break end
		gap = 14
	end
	local under = wide > free
	local x = under and INK - gap / 2 or all - B.PANE_R - 34 - wide
	top:ClearAllPoints()
	top:SetPoint("TOPLEFT", page, "TOPLEFT", x, under and -58 or -17)
	top:SetSize(wide, 30)
	local at = 0
	for _, b in ipairs(page.tabs) do
		local on = b.view == Q.view
		b:SetSize(math.ceil(b.text:GetStringWidth() or 60) + gap, 30)
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", at, 0)
		at = at + b:GetWidth() + 4
		K.ink(b.text, on and skin.title or skin.soft)
		K.paint(b.line, skin.accent, on and 0.95 or 0)
	end
	return under
end

-- ---------------------------------------------------------------- the page
local function draw(page)
	local skin = NR.skin()
	page.worn = skin
	Q.mine()
	local p
	for _, m in ipairs(mine) do if m.id == picked and (m.on or not m.choose) then p = m end end
	if Q.picking then
		for _, m in ipairs(mine) do if not p and m.on and not Q.adding then p = m end end     -- first chosen
	else
		p = p or mine[1]
	end
	picked = p and p.id or nil
	Q.p = p
	fitPane()
	local view = viewNow()[1]
	page.note:SetShown(not placeTabs(page, skin))
	if p and not p.planned then P.look(p.id) end          -- (whose parts you are after)
	Q.road(p)
	big = #road == 0
	Q.big, Q.rank = big, p and p.rank or 0
	thread(p)
	Q.p = p
	for key, v in pairs(Q.parts) do v.show(page, key == view) end
	if Q.parts[view] then
		for _, k in ipairs({ "head", "head2", "count", "quiet" }) do page[k]:Hide() end
		list:Hide()
		if not Q.parts[view].cells then for _, c in ipairs(cells) do c:Hide() end end
		return Q.parts[view].draw(page, p, skin, pageW, pageH, road, items)
	end
	local bottom = placeCells(page, skin)
	-- which checkpoint the pane reads: the one you clicked, else the one you are on
	showing = nil
	local nowAt, left, first = nil, 0, nil
	for k, it in ipairs(items) do
		if it.state == "now" and not it.stop then showing = showing or it end
		if it.lit then nowAt, first = k, it.stop and it or nil end
		if it.state ~= "done" and not it.stop then left = left + 1 end
	end
	local mineNow = showing
	showing = first or showing          -- (a rank or the craft itself to learn first: read that, not what comes after)
	for _, it in ipairs(items) do if sel and it.i == sel then showing = it end end
	if Q.picking then
		page.note:SetText(Q.pickNote or (p and "Planned until you learn them. Click one again to drop it."
			or Q.adding and "Click the one you'd like to learn, and I'll show you who teaches it." or "Click one you'd like to learn, and I'll show you who teaches it. You can still change your mind."))
	elseif not p then page.note:SetText("You have no professions yet.")
	elseif p.gather then page.note:SetText(("%s levels as you use it. Click a step to see more. Yours is lit."):format(p.name))
	elseif not p.plan then page.note:SetText(Q.lost(p) and "" or ("%s levels as you use it."):format(p.name))
	elseif #road > 0 and not mineNow then page.note:SetText(("%s is at the top of its route."):format(p.name))
	else page.note:SetText("Click a step to see what it takes. Yours is lit.") end
	-- with no route to show: one quiet line under your professions
	page.quiet:SetShown(big and not Q.picking)
	if big and not Q.picking then
		page.quiet:SetText(p and Q.lost(p) or p and ("%s levels up as you use it. Pick a crafting profession for a step-by-step guide."):format(p.name) or "")
		page.quiet:SetPoint("TOPLEFT", INK, -(bottom + 24))
		K.ink(page.quiet, skin.sub)
	end
	K.ink(page.head, skin.text)
	page.head:SetShown(not big or Q.picking)
	page.count:SetShown(not big)
	list:SetShown(not big)
	if not big then
		-- what you have done is one quiet row, until you want to see it
		local gone = 0
		for _, it in ipairs(items) do if it.state ~= "done" then break end gone = gone + 1 end
		if gone > 1 then
			if showing and showing.state == "done" then Q.past = true end
			local n = 0
			for i = 1, gone do if not items[i].stop then n = n + 1 end end
			past.fold, past.state = n, "done"
			if not Q.past then for _ = 1, gone do table.remove(items, 1) end nowAt = nowAt and nowAt - gone end
			table.insert(items, 1, past)
			nowAt = nowAt and nowAt + 1
		end
		-- the route's heading, and how much of it is left
		local room = pageW - INK - B.INK_R
		local y = bottom + (pageH < 540 and 26 or 38)
		page.head:SetText(Q.picking and p.name .. " to 300" or "The route to 300")          -- (only icons above it when you choose in a small book)
		put(page.head, INK, y - 1)
		local total = costToEnd(p)
		local words = left == 0 and "all done" or ("%d step%s left"):format(left, left == 1 and "" or "s")
		page.count:SetText(total and total > 0 and ("%s, about %s to buy it all"):format(words, Q.coins(total)) or words)
		local free = room - (page.head:GetStringWidth() or 0) - 14
		if total and total > 0 and (page.count:GetStringWidth() or 0) > free then page.count:SetText(("%d left, about %s in all"):format(left, Q.coins(total))) end
		fit(page.count, free, { "small", "tiny" })
		putRight(page.count, pageW - B.INK_R, y + 1)
		K.ink(page.count, skin.sub)
		geo.tight = room < 340
		geo.line, geo.name = INK + (geo.tight and 61 or 87), INK + (geo.tight and 78 or 112)
		geo.right = pageW - B.INK_R
		list:ClearAllPoints()
		list:SetPoint("TOPLEFT", 0, -(y + 16))
		list.tall = math.max(ONE, pageH - y - 18)        -- clear of the window's own edge
		list:SetSize(pageW - B.SHEET_R, list.tall)
		for _, it in ipairs(items) do word(it, p, skin) end
		if Q.wantNow then              -- just opened, or another profession picked: the checkpoint you are on is in view
			Q.wantNow = nil
			list.scroll.offset = nowAt and math.max(0, nowAt - (list.tall < 260 and 1 or list.tall < 330 and 2 or 4)) or 0
		end
		lay()
	end
	show(Q.partOpen() and Q.partDetail(Q.part) or detail(p, showing))
end

local function layout(_, w, h)
	pageW, pageH = w, h
end

local function build(page)
	Q.sheet = page
	page.head, page.head2 = K.text(page, "head"), K.text(page, "head")
	page.count = K.text(page, "small", "OVERLAY", "RIGHT")
	for _, k in ipairs({ "head", "head2", "count" }) do page[k]:SetWordWrap(false) end
	page.chosen = K.text(page, "body")
	page.chosen.name = false
	page.chosen:SetWordWrap(false)
	page.quiet = K.text(page, "small")
	page.quiet:SetWordWrap(true)
	page.quiet:SetPoint("RIGHT", -B.INK_R, 0)
	page.list = makeList(page)
	makeTabs(page)
	page:HookScript("OnHide", function() if pane then pane:Hide() end end)
	page:HookScript("OnShow", function() if pane and B.isOpen("profs") then B.redraw() end end)      -- (the whole interface hidden and back: Alt+Z)
end

Q.parts = {}          -- ProfCraft.lua: { draw(page, p, skin, w, h, road, items), show(page, on), cells }
-- what the other parts are made with
Q.partsOf, Q.fit, Q.face, Q.put, Q.putRight, Q.tint = partsOf, fit, face, put, putRight, tint
Q.mostIn, Q.grownIn, Q.pictureOf, Q.leadButton, Q.priced, Q.placeCells, Q.showPane = mostIn, grownIn, pictureOf, leadButton, priced, placeCells, show
Q.cells, Q.items, Q.showing = cells, items, function() return showing end          -- (for the tests)
Q.gathers, Q.roadOf = gathers, function(p) return Q.road(p) end
function Q.professions() return stale and Q.mine() or mine end      -- (asked by others too, before the page was ever open)

spec = { label = "Professions", glyph = "anvil", title = "Professions", name = "WayfarerProfessions", build = build, layout = layout, draw = draw, detail = true,
	-- the shell wrote its half of the pane again (another tab lit up, another theme): ours goes back over it
	style = function(page, skin)
		if not B.isOpen("profs") then return end
		if rawget(page, "worn") and page.worn ~= skin then draw(page) else Q.dress() end
	end,
	opened = function() sel, Q.part, Q.past, Q.adding = nil, nil, false, nil Q.wantNow = true end,
	-- another page (or the card) hands you one profession by name
	focus = function(_, name)
		for _, m in ipairs(Q.mine()) do
			if m.name == name or m.id == name then
				picked, sel = m.id, nil
				Q.wantNow = true
			end
		end
	end }
B.add("profs", spec)


-- Bags, skill and what you know move the page while you look at it (batched, like the card's line).
local function changed()
	if trip and trip.done and trip.done() then return ended() end
	if B.isOpen("profs") then B.redraw() end
end
P.page = changed
NR.onBatch("bags", changed)
NR.onBatch("skills", changed)
NR.onBatch("tradeskill", changed)
