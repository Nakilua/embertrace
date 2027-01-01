-- What you could do today.
-- At 60 the card opens on three things at most, each of another kind, in the order your
-- gear says. A click makes one of them the card's goal and sets the arrow; done, or over, the list is back. Every line says
-- what, from whom and where ("Same principle across the board"), so the words for it live here too and X.say asks for them.

local NR = _G.EmbertraceSixtyHost
if not NR then return end
local X, S, G = NR.sixty, NR.side, NR.guide
local L = X.lent      -- what Sixty.lua hands over: its tables and helpers
X.lent = nil
if not L then return end
local goals, byKey, things, has, char, entry, bring, asks = L.goals, L.byKey, L.things, L.has, L.char, L.entry, L.bring, L.asks
local many, pixAsks = NR.sixtyMany or {}, NR.sixtyPix or {}

local BAY = "Booty Bay"
local PIX = { "who", "Pix" }
local STONES = { [12840] = true, [12841] = true, [12843] = true }
X.TRINKETS = { 12846, 13209, 19812 }      -- Argent Dawn Commission, Seal of the Dawn, Rune of the Dawn: undead only drop the stones while one is worn

-- ---------------------------------------------------------------- this week's In Demand
-- One of four, the same for everybody, and the game only says which once you stand before Pix. So the first of your
-- characters to see it tells the others, until the weekly reset.
function X.pixNote(q)
	if not pixAsks[q] then return end
	local now, ends = L.weekEnds()
	local set = NakisRoadSettings
	if not set then return end
	local was = set.sixtyPix
	if was and was.q == q and was.ends > now then return end
	set.sixtyPix = { q = q, ends = ends }
	return true
end
function X.pixWeek()
	local p = NakisRoadSettings and NakisRoadSettings.sixtyPix
	return type(p) == "table" and pixAsks[p.q] and (p.ends or 0) > (L.weekEnds()) and p.q or nil
end
local any      -- the quest before we know which it is
function X.pixEntry()
	local q = X.pixWeek()
	if q then return entry(q) end
	if not any then
		local e = entry(byKey.demand.ids[1])
		any = { q = -3, name = X.whole(byKey.demand), giver = e.giver, at = e.at, zone = e.zone, min = e.min, again = true }
	end
	return any
end
-- Only what Pix offers is heard: one in your log may be from the week before.
NR.on("QUEST_DETAIL", function() if GetQuestID and X.pixNote(GetQuestID()) then X.changed(true) end end)
NR.on("GOSSIP_SHOW", function()
	local C = C_GossipInfo
	local ok, list = pcall(function() return C.GetAvailableQuests() end)
	local new = false
	for _, o in ipairs(ok and type(list) == "table" and list or {}) do if o.questID and X.pixNote(o.questID) then new = true end end
	if new then X.changed(true) end
end)

-- ---------------------------------------------------------------- the words
local function count(n, item)
	local name = X.thing(item)
	if n == 1 then return (name:find("^[AEIOU]") and "an " or "a ") .. name end
	return n .. " " .. (many[item] or name)
end
-- "a Horde Warbringer": there are several of him; "the Felstone Field Cauldron" is no person
local function taker(name)
	return (name:find("^Horde ") and "a " or name:find("^Alliance ") and "an " or name:find("Guard$") and "a " or name:find("Cauldron$") and "the " or "") .. name
end
-- the things a hand-in takes, as pieces: "5 Diemetradon Meat and 5 Pterrordax Meat"
local function listed(h, out)
	if h.what then out[#out + 1] = h.what return out end
	local n = #h.items / 2
	for k = 1, n do
		if k > 1 then out[#out + 1] = k == n and " and " or ", " end
		out[#out + 1] = { "quest", count(h.items[2 * k], h.items[2 * k - 1]) }
	end
	return out
end

-- Worn, in your bags, in your bank, or nowhere we know of.
function X.dawnTrinket()
	local best = 0
	for _, id in ipairs(X.TRINKETS) do
		if NR.wears(id) then return "worn" end
		best = math.max(best, NR.itemCount(id) > 0 and 2 or NR.itemCountBank(id) > 0 and 1 or 0)
	end
	return best == 2 and "bags" or best == 1 and "bank" or nil
end

-- The set tokens a raid still has for you: { the piece, who has it, the token }.
local function tokens(raid)
	local out = {}
	for _, p in ipairs(X.pieces()) do
		local id = p.h.items[1]
		local t = things[id]
		if t and (not raid or t[4] == raid) and not X.hasPiece(p) and NR.itemCountBank(id) == 0 then out[#out + 1] = { p.h.slot, t[3], id, t[4] } end
	end
	return out
end
local function killFor(t, raid)
	local slot, who = t[1], t[2]
	local box = who:find("^Cache")
	local at = raid and { " in ", { "place", raid } } or {}
	local short = who:gsub(" the .+$", ""):gsub("^Tracker ", "")
	local function line(name)
		return { box and "Open the " or "Kill ", { "who", name }, at[1] or "", at[2] or "", (" for your %s token"):format(slot) }
	end
	return { line(who), box and { "Get your ", slot, " token from the ", { "who", "Cache" } } or line(short), { slot:sub(1, 1):upper() .. slot:sub(2) .. " token from ", { "who", box and "the Cache" or short } } }
end

-- The dungeon with the most coins left for you today; never the one your next piece of gear is in.
function X.coinPlace()
	local b = byKey.best and X.listed(byKey.best) and X.gearBest()
	local best
	for _, p in ipairs(X.places()) do
		if #p.left > 0 and not (b and b.dungeon == p.name) and (not best or #p.left > #best.left) then best = p end
	end
	if best then return best end
	for _, p in ipairs(X.places()) do if #p.left > 0 then return p end end
end

-- The best drop to go and get, as the Gear page last found it (it reads the big loot lists, so never at login). A thing you
-- have by now is no goal any more.
function X.foundGear(list)
	local c = NakisRoadChar
	if not c or list.waiting then return end
	local e = list[1]
	c.sixtyBest = e and { id = e.id, name = e.name, boss = e.boss, dungeon = e.at.d.name, d = e.at.d.id } or { none = true }
end
function X.gearBest()
	local b = NakisRoadChar and NakisRoadChar.sixtyBest
	return b and b.id and NR.itemCountBank(b.id) == 0 and b or nil
end

local function where(who, place) return place and not place:find(who, 1, true) and { "place", place } or nil end
local function getFrom(name, who, place, tail)
	local at = where(who, place)
	return { "Get ", { "quest", name }, " from ", { "who", who }, at and " in " or "", at or "", tail or "" }
end

local function rep(g, s)
	local n = s.hand
	if s.dry then return { { "You have done every quest I know for them" } } end
	if n and n.st == "ready" and n.h.items and s.e then
		local e = s.e
		local out = listed(n.h.what and { items = n.h.items } or n.h, { "Take " })
		out[#out + 1] = " to " out[#out + 1] = { "who", taker(e.to or e.giver) }
		local short = { "Take them to ", { "who", taker(e.to or e.giver) } }
		if e.toZone or e.zone then for _, l in ipairs({ out, short }) do l[#l + 1] = " in " l[#l + 1] = { "place", e.toZone or e.zone } end end
		return { out, short }, true
	end
	if n and n.st == "gather" and not n.banked then
		local e = entry(n.q)
		local who = { "who", taker(e.to or e.giver) }
		if STONES[n.h.items[1]] then
			local has_ = X.dawnTrinket()
			local stones = { "quest", "Scourgestones" }
			if has_ == "worn" then return { { "Farm undead in the ", { "place", "Plaguelands" }, " for ", stones } }, true end
			return { { has_ == "bank" and "Get your " or "Wear your ", { "quest", "Argent Dawn Commission" }, has_ == "bank" and " out of your bank, then farm undead for " or ", then farm undead for ", stones } }, true
		end
		if n.short > 1 and n.h.what == "it and its materials" then      -- (you have the book: what is still missing for it)
			local items, k = n.h.items, n.short
			local get = { "Get ", { "quest", count(items[k + 1] - NR.itemCount(items[k]), items[k]) } }
			return { { get[1], get[2], " for your ", { "quest", X.thing(items[1]) } }, get }, true
		end
		local out = { n.h.how and n.h.how .. ", bring " or "Bring ", who }
		if not n.h.how and e.zone then out[#out + 1] = " in " out[#out + 1] = { "place", e.zone } end
		out[#out + 1] = " "
		return { listed(n.h, out), listed(n.h, { "Bring ", who, " " }) }, true
	end
	if g.farm and not s.e then return { { g.farm } }, true end
end

-- What a quest in your log still wants, the first part of it: "Kill Black Dragonspawn 3/15".
local function work(e)
	local words = asks[e.q]
	if type(words) == "string" then return { { (words:gsub("%.$", "")) } }, true end
	local list, first, open = X.left(e.q), nil, 0
	for _, o in ipairs(list) do if not o.done then first, open = first or o, open + 1 end end
	if not first then return nil end
	local out = { first.act and first.act .. " " or "", { first.kind == "who" and "who" or "quest", first.name }, first.count and " " .. first.count or "", open > 1 and (", and %d more"):format(open - 1) or "" }
	local _, spot = S.legOf(e)
	local short = { unpack(out) }
	if spot then out[#out + 1] = " in " out[#out + 1] = { "place", spot[4] or S.zoneName(spot[1]) or "?" } end
	return { out, short }, true
end

-- A goal's next move in full, then shorter for a narrow card: each a list of pieces as X.say makes them. The second answer:
-- it may take two lines. nil: X.say's own words are the ones. `row`: for the list, where a word on the right adds the place.
function X.lines(g, s, row)
	local e = s.e
	if g.kind == "lock" then
		if s.st ~= "go" then return nil end
		local t = tokens(g.name)[1]
		return t and killFor(t) or { { "You have all its set tokens. Go for other loot" }, { "Go for other loot" } }
	elseif g.key == "demand" then
		if s.st == "ready" then return { { "Take all 3 items to ", PIX, " in ", { "place", BAY } }, { "Take all 3 items to ", PIX } } end
		if s.st ~= "go" and s.st ~= "log" then return nil end
		if e and e.q == -3 then return { { "Ask ", PIX, " in ", { "place", BAY }, " for this week's 3 items" }, { "Ask ", PIX, " for this week's items" } } end
		local n = #X.pixOpen(s)
		local what = n == 3 and "these 3 items" or n == 1 and "the last item" or ("the last %d items"):format(n)
		if row then return { { "Bring ", PIX, " " .. what } } end
		if s.st == "go" then return { { "Get the quest from ", PIX, " in ", { "place", BAY } } } end
		return { { "Get " .. what .. " for ", PIX, " in ", { "place", BAY } } }
	elseif g.key == "fish" then
		return s.st ~= "done" and s.st ~= "wait" and { { "Bring ", { "who", "Riggle Bassbait" }, " in ", { "place", BAY }, " ", { "quest", "40 Speckled Tastyfish" } } } or nil, true
	elseif g.kind == "coins" then
		if s.st == "done" then return nil end
		if e then return { { e.q == -1 and "Spend your coins with " or "Bring your first coin to ", PIX, " in ", { "place", BAY } }, { e.q == -1 and "Spend your coins with " or "Bring your first coin to ", PIX } } end
		local p = X.coinPlace()
		if not p then return nil end
		local n = #p.left
		local boss, have = n == 1 and "1 boss" or n .. " bosses", n == 1 and "has a coin" or "have coins"
		if row then return { { boss .. " still " .. have .. " to buy gear with" }, { boss .. " still " .. have .. " for you" } }, true end
		return { { boss .. " in ", { "place", p.name }, " still " .. have .. " for you" } }
	elseif g.kind == "cool" then
		if s.st == "done" then return nil end
		local out = {}
		for _, sp in ipairs(g.spells) do
			if X.knows(sp) and X.wait(sp) == 0 then
				local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(sp) or GetSpellInfo and GetSpellInfo(sp)
				if name then out[#out + 1] = #out > 0 and ", " or "Ready to make: " out[#out + 1] = { "quest", name } end
			end
		end
		return #out > 0 and { out, { out[1], out[2] } } or nil, true
	elseif g.kind == "gear" then
		if s.st == "done" then return nil end
		local b = X.gearBest()
		if b and row then return { { "Get ", { "quest", b.name }, " from ", { "who", b.boss } } }, true end      -- (the dungeon stands on the right)
		if b then return { getFrom(b.name, b.boss, b.dungeon), { "Get ", { "quest", b.name }, " from ", { "who", b.boss } }, { "Get ", { "quest", b.name } } } end
		local miss = X.gearMissing(3)
		if miss then return { { "Still to get: " .. miss } }, true end
		return { { "See your best upgrade on the Gear page" } }, true
	elseif g.kind == "honor" then
		if e then return nil end
		local n = X.honor()
		return { { "Play battlegrounds for Honor" .. (n and n > 0 and ", " .. X.num(n) .. " so far" or "") }, { "Play battlegrounds for Honor" } }
	elseif g.kind == "rep" and s.st ~= "done" then
		local out, two = rep(g, s)
		if out then return out, two end
	elseif g.kind == "set" then
		local n = s.hand
		if s.st == "rep" and n and n.st == "gather" and not n.banked then
			local t = things[n.h.items[n.short]]
			if n.short == 1 then return killFor({ n.h.slot, t[3] }, t[4]), true end
			return { getFrom(t[1], t[3], t[4], " for your " .. n.h.slot), { "Get ", { "quest", t[1] }, " for your " .. n.h.slot } }, true
		elseif s.st == "rep" and not n then
			local t = tokens()[1]
			return t and killFor(t, t[4]) or nil, true
		end
	end
	if not e then return nil end
	local t = s.st == "go" and e.item and NR.itemCountBank(e.itemId) == 0 and things[e.itemId]
	if t and t[3] then return { getFrom(t[1], t[3], t[4]), { "Get ", { "quest", t[1] } } }, true end
	if not row then return nil end
	if s.st == "log" then return work(e) end
	if s.st == "go" and e.giver then
		local see = { "See ", { "who", e.giver } }
		local far = e.zone and { "See ", { "who", e.giver }, " in ", { "place", e.zone } } or see
		local b = bring[e.q]
		if b then return { { "Bring ", { "who", e.giver }, e.zone and " in " or "", e.zone and { "place", e.zone } or "", " ", { "quest", b[2] .. " " .. b[3] } }, { "Bring ", { "who", e.giver }, " ", { "quest", b[2] .. " " .. b[3] } } }, true end
		return { X.say(g, s, {}), { "See ", { "who", e.giver }, " for ", { "quest", e.name } }, far, see }, true
	end
end

-- The items of this week's In Demand you still need. Before the quest is in your log all of them.
function X.pixOpen(s)
	local out = {}
	for _, w in ipairs(pixAsks[s.e and s.e.q or 0] or {}) do if s.st == "go" or NR.itemCount(w[1]) == 0 then out[#out + 1] = w end end
	return out
end
-- What stands under a goal you picked, a row each: { name, kind, under = a second line, who, short, at, count, done }.
function X.pickRows(g, s)
	local out = {}
	local n = s.hand
	if g.key == "demand" and s.e and pixAsks[s.e.q] and (s.st == "go" or s.st == "log") then
		for _, w in ipairs(pixAsks[s.e.q]) do out[#out + 1] = { name = w[2], kind = "quest", who = w[3], short = w[4], at = w[5], done = s.st == "log" and NR.itemCount(w[1]) > 0 } end
	elseif g.kind == "lock" and s.st == "go" then
		for _, t in ipairs(tokens(g.name)) do out[#out + 1] = { name = X.thing(t[3]), kind = "quest", under = t[1] .. ", from " .. (t[2]:find("^Cache") and "the " or "") .. t[2] } end
	elseif n and n.st == "gather" and STONES[n.h.items[1]] then
		local has_ = X.dawnTrinket()
		out[1] = { name = "Argent Dawn Commission", kind = "quest", under = has_ == "bank" and "It's in your bank. Wear it, or no stones drop" or "Wear it, or no stones drop", done = has_ == "worn" }
		for _, x in ipairs(X.hands(g)) do
			local id, want = x.h.items and x.h.items[1], x.h.items and x.h.items[2]
			if id and STONES[id] then out[#out + 1] = { name = many[id] or X.thing(id), kind = "quest", count = ("%d/%d"):format(math.min(NR.itemCount(id), want), want), done = NR.itemCount(id) >= want } end
		end
	elseif n and n.st == "gather" then
		for k = 1, #n.h.items, 2 do
			local id, want = n.h.items[k], n.h.items[k + 1]
			local got, all = NR.itemCount(id), NR.itemCountBank(id)
			out[#out + 1] = { name = want > 1 and many[id] or X.thing(id), kind = "quest", count = ("%d/%d"):format(math.min(got, want), want), done = got >= want, under = got < want and all > got and ("%d in your bank"):format(all - got) or nil }
		end
	end
	return #out > 0 and out or nil
end

-- ---------------------------------------------------------------- the entrance a goal is behind
function X.doorOf(g, s)
	if not g or not s or s.e then return nil end
	local name, id
	if g.kind == "lock" and s.st == "go" then name, id = g.name, g.map
	elseif g.kind == "coins" and s.st ~= "done" then
		local p = X.coinPlace()
		if p then name, id = p.name, p.map end
	elseif g.kind == "gear" and s.st ~= "done" and X.gearBest() then name, id = X.gearBest().dungeon, X.gearBest().d
	elseif g.kind == "set" and s.st == "rep" and (not s.hand or s.hand.short == 1) then
		local t = tokens()[1]
		name = s.hand and things[s.hand.h.items[1]][4] or t and t[4]
	end
	local guide = name and NR.dungeon and NR.dungeon.guide and NR.dungeon.guide(id, name)
	return guide and guide.door and { id = id, name = guide.name } or nil
end

-- ---------------------------------------------------------------- the list
local KIND = { chain = "quest", ride = "quest", epic = "quest", hunt = "quest", weekly = "week", lock = "raid", coins = "gear", gear = "gear", own = "gear", rep = "rep", honor = "rep", set = "ready", cool = "ready" }
local ORDER = { fresh = { "ready", "quest", "gear", "week", "rep", "raid" }, raid = { "ready", "week", "raid", "rep", "quest", "gear" }, full = { "ready", "week", "rep", "raid", "quest", "gear" } }
local WORD = { weekly = "weekly", lock = "weekly", chain = "quest", ride = "riding", epic = "quest", hunt = "secret", rep = "reputation", honor = "Honor", own = "key", cool = "ready", set = "raid set", gear = "upgrade" }
local SIZE = { ["barrow-raid"] = 1, ["hyjal-raid"] = 2, ["ony-raid"] = 3 }      -- the smaller group first
X.MOST = 3

-- Put aside until the day turns.
local function aside()
	local t = NakisRoadChar and NakisRoadChar.sixtyNot
	return t and (t.ends or 0) > (L.dayEnds()) and t or nil
end
function X.notToday(key)
	local t = aside()
	if not t then
		local _, ends = L.dayEnds()
		t = { ends = ends, keys = {} }
		NakisRoadChar.sixtyNot = t
	end
	t.keys[key] = true
	if char().sixtyPin == key then char().sixtyPin = nil end
	X.dropArrow(key)
	if NR.sixtyLearn then NR.sixtyLearn.aside(byKey[key]) end
	X.changed(true)
end
function X.isAside(key)
	local t = aside()
	return t and t.keys[key] or false
end
function X.anyAside() return aside() ~= nil end
function X.againToday() NakisRoadChar.sixtyNot = nil X.changed(true) end

-- Nobody ticked a reputation: the one you have come furthest with is worth a line all the same.
local function furthest()
	local best, far
	for _, g in ipairs(goals) do
		if g.shelf == "rep" and X.applies(g) then
			if X.listed(g) then return nil end
			local s = X.status(g)
			local by = s.st ~= "done" and not s.dry and (s.have or 0) / s.total or 0
			local often = NakisRoadChar.sixtyAside and NakisRoadChar.sixtyAside[g.key] or 0
			if by > (far or 0) and often < 3 and (s.hand or s.e or g.farm) and not (g.key == "ravenholdt" and select(3, UnitClass("player")) ~= 4) then best, far = g, by end
		end
	end
	return best
end

local day, pool = {}, {}
local function word(g, s)
	if X.leading(s, g) then return "on the way" end
	if s.st == "ready" then return "hand in" end
	if g.kind == "coins" then
		local p = not s.e and X.coinPlace()
		return p and p.name or "daily"
	end
	if g.kind == "gear" and X.gearBest() then return X.gearBest().dungeon end
	if g.kind == "rep" then
		local n = s.hand
		if n and n.st == "gather" and n.have > 0 and not n.h.what then return ("%d of %d"):format(n.have, n.need) end
		return s.have and ("%s to %s"):format(X.num(s.total - s.have), X.standName[g.want]) or "reputation"
	end
	return WORD[g.kind] or ""
end
-- What the card offers: { goal, name, lines, two, right, ready, items }, at most X.MOST.
function X.day()
	for k = #day, 1, -1 do day[k] = nil end
	for _, l in pairs(pool) do for k = #l, 1, -1 do l[k] = nil end end
	local c, off = char(), aside()
	local extra = furthest()
	local pinned
	for at, g in ipairs(goals) do
		local kind = KIND[g.kind]
		if kind and (X.listed(g) or g == extra) and X.applies(g) and not has(c.sixtySkip, g.key) and not (off and off.keys[g.key]) then
			local s = X.status(g)
			local none = g.kind == "gear" and NakisRoadChar.sixtyBest and NakisRoadChar.sixtyBest.none and not X.gearMissing()
			if not (s.st == "done" or s.st == "wait" or s.st == "page" or s.dry or none or g.kind == "set" and s.st == "rep" and not s.hand or L.saving(g)) then
				if s.st == "ready" then kind = "ready" elseif g.kind == "set" then kind = "gear" end
				local l = pool[kind]
				if not l then l = {} pool[kind] = l end
				local it = { g = g, s = s, at = X.lean(g) * -1000 + (SIZE[g.key] or 0) * 100 + (g.kind == "own" and -0.6 or g.kind == "coins" and -0.5 or 0) + at / 1000 }
				if c.sixtyPin == g.key then pinned = it else l[#l + 1] = it end
			end
		end
	end
	for _, l in pairs(pool) do table.sort(l, function(a, b) return a.at < b.at end) end
	local seen = {}
	local function add(it)
		local g, s = it.g, it.s
		if #day >= X.MOST or s.e and seen[s.e] then return end      -- (one quest can belong to two goals)
		if s.e then seen[s.e] = true end
		local lines, two = X.lines(g, s, true)
		day[#day + 1] = { goal = g, name = g.name, lines = lines or { X.say(g, s, {}) }, two = two or not lines, right = word(g, s), ready = s.st == "ready", on = X.leading(s, g),
			items = g.key == "demand" and s.st ~= "ready" and X.pixOpen(s) or nil }
	end
	if pinned then add(pinned) end
	local order = ORDER[(X.gearNow() or day).stage] or ORDER.raid
	for round = 1, X.MOST do
		for _, kind in ipairs(order) do
			if pool[kind] and pool[kind][round] then add(pool[kind][round]) end
		end
	end
	return day
end
-- What comes round each week and is behind you: { names }, and whether that is all of it.
function X.weekDone()
	local out, all = {}, true
	for _, g in ipairs(goals) do
		if (g.kind == "weekly" or g.kind == "lock") and X.listed(g) and X.applies(g) then
			local st = X.status(g).st
			if st == "done" then out[#out + 1] = (g.name:gsub("^The ", ""))
			elseif st ~= "wait" and X.lean(g) >= 0 then all = false end
		end
	end
	return out, all
end

-- ---------------------------------------------------------------- the list, or the one you picked
local open = true      -- the list is up: at each login, and whenever nothing is picked
function X.showDay() open = true X.changed(true) end
function X.dayShut() open = false end
function X.dayNow()
	if not open then
		local g = X.along() or char().sixtyPin
		local s = g and byKey[g] and X.status(byKey[g])
		if not s or s.st == "done" or s.dry then open = true end
	end
	return open and X.day()[1] ~= nil
end
function X.take(key)
	local g = byKey[key]
	if not g then return end
	X.pin(key)
	local s = X.status(g)
	if not X.leading(s, g) and (X.canLead(s) or X.doorOf(g, s)) then X.lead(g) end
end
