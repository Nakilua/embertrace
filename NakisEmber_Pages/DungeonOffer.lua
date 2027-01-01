-- Embertrace Pages (loaded on demand): the dungeon offer worked out (Dungeon.lua keeps only whether a
-- dungeon could be asked about now, and loads this the first time one could). What a run pays: one run
-- of its mobs (DungeonRun.lua, forever-db's spawns and levels; in a big one only those along its route)
-- at your level by the game's mob XP rule, your share in a group of five, plus what its quests you can
-- still do pay (Data/DungeonXP.lua). How long: your own last run there once we have seen one, else its
-- bosses and mobs. Always "about", rounded. Worked out when your level, your quests or your zone change,
-- never per frame; nothing is built until the box shows it.
-- Also each dungeon quest's pay and reward items, written out on the dungeon's page in the book.

local NR = _G.EmbertracePagesHost
if not NR or not NR.dungeon then return end
local D = NR.dungeon
local big = NR.big
local ofWing, listed = D.ofWing, D.listed
local answered, earning, fieldAsked, doorOf, openToYou = D.answered, D.earning, D.fieldAsked, D.doorOf, D.openToYou
local function isDone(q)
	local QL = C_QuestLog
	return QL and QL.IsComplete and QL.IsComplete(q) or false
end
-- the wing a Do it was for, per character (Dungeon.lua D.focusOf reads it)
local function focused()
	NakisRoadChar = NakisRoadChar or {}
	NakisRoadChar.dungeonWing = NakisRoadChar.dungeonWing or {}
	return NakisRoadChar.dungeonWing
end

D.PARTY = 5
D.PARTY_BONUS = { 1, 1, 1.166, 1.3, 1.4 }     -- the game's group XP bonus by party size

-- The level of a mob that gives you nothing (grey), and the mob XP rule of the classic game.
function D.grey(me)
	if me <= 5 then return 0 end
	if me <= 39 then return me - math.floor(me / 10) - 5 end
	if me <= 59 then return me - math.floor(me / 5) - 1 end
	return me - 9
end
local function zeroDiff(me)
	if me <= 7 then return 5 elseif me <= 9 then return 6 elseif me <= 11 then return 7
	elseif me <= 15 then return 8 elseif me <= 19 then return 9 elseif me <= 29 then return 11
	elseif me <= 39 then return 12 elseif me <= 44 then return 13 elseif me <= 49 then return 14
	elseif me <= 54 then return 15 elseif me <= 59 then return 16 end
	return 17
end
-- One kill, alone: (5 x your level + 45), more for a mob above you (5% a level, four at most), less
-- below, nothing once it is grey; an elite gives twice that.
function D.mobXP(me, mob, elite)
	if mob <= D.grey(me) then return 0 end
	local base = me * 5 + 45
	local x
	if mob >= me then x = base * (1 + 0.05 * math.min(mob - me, 4))
	else x = base * (1 - (me - mob) / zeroDiff(me)) end
	if elite then x = x * 2 end
	return math.max(0, math.floor(x))
end

-- The mobs of a dungeon (or a wing of one): { { lo, hi, count, elite }, ... }, or nil.
function D.mobs(key)
	local s = NR.dungeonMobs and key and NR.dungeonMobs[key]
	if not s then return nil end
	local out = {}
	for lo, hi, n, e in s:gmatch("(%d+)%.(%d+)%.(%d+)%.(%d)") do
		out[#out + 1] = { tonumber(lo), tonumber(hi), tonumber(n), e == "1" }
	end
	return out
end

-- Your share of one clear's mob XP at `level`, in a group of five (each mob's level the middle of
-- its spread). nil when the data has no mobs for it.
local clearCache = {}
function D.clearXP(key, level)
	local ck = (key or "") .. ":" .. level
	if clearCache[ck] ~= nil then return clearCache[ck] or nil end
	local mobs = D.mobs(key)
	if not mobs then clearCache[ck] = false return nil end
	local sum = 0
	for _, m in ipairs(mobs) do
		local each, k = 0, 0
		for l = m[1], m[2] do each, k = each + D.mobXP(level, l, m[4]), k + 1 end
		sum = sum + each / k * m[3]
	end
	local share = math.floor(sum * D.PARTY_BONUS[D.PARTY] / D.PARTY + 0.5)
	clearCache[ck] = share
	return share
end

-- "9,800": rounded to a hundred (to ten under a thousand), so it reads as the guess it is.
function D.round(n)
	n = n or 0
	if n >= 1000 then return big(math.floor(n / 100 + 0.5) * 100) end
	return big(math.floor(n / 10 + 0.5) * 10)
end

-- How much of a level `xp` is, in words: "a third of a level". nil when the game can't say.
local SHARES = {
	{ 0.075, "under a tenth of a level" }, { 0.15, "a tenth of a level" }, { 0.22, "a fifth of a level" },
	{ 0.29, "a quarter of a level" }, { 0.42, "a third of a level" }, { 0.58, "half a level" },
	{ 0.71, "two thirds of a level" }, { 0.88, "three quarters of a level" }, { 1.15, "a whole level" },
}
function D.levelShare(xp, max)
	max = max or (UnitXPMax and UnitXPMax("player"))
	if not (xp and xp > 0 and max and max > 0) then return nil end
	local r = xp / max
	for _, s in ipairs(SHARES) do if r < s[1] then return s[2] end end
	local n = math.floor(r * 2 + 0.5) / 2
	if n == 1 then return "a level" end
	return (n == math.floor(n) and ("%d levels") or ("%.1f levels")):format(n)
end

-- The same, said only up to a level and a half: every next level takes more than this one, so "about 6 levels" for a
-- quest at level 1 is not true.
local function share(xp)
	local max = UnitXPMax and UnitXPMax("player") or 0
	return max > 0 and xp <= max * 1.5 and D.levelShare(xp) or nil
end

-- What a quest pays you, at your level: forever-db's reward with the game's cut for a quest far below you.
function D.questPays(e, level)
	local xp = e and D.xp(e.q)
	if not xp or xp <= 0 then return nil end
	return math.floor(xp * D.questShare(level, (e.lv or 0) > 0 and e.lv or level) + 0.5)
end

-- The quests of dungeon entry `d` you can still do on a run through wing `w` of guide `g`, what they
-- pay you together, and how many of them pay a figure nobody knows yet (Forever's own dungeons: their
-- quests are counted, never their pay made up). In a dungeon of wings, a quest counts for the wing its
-- work (or its start) is in: the same rule that picks what Do it walks you to (D.route).
function D.runQuests(g, w, d, level)
	local list, sum, unknown = {}, 0, 0
	local skip = NakisRoadChar and NakisRoadChar.dungeonSkip or {}
	-- (as the card counts them: not one that starts in another dungeon, has no known giver or was skipped)
	local function open(e) return (e.at or e.src and not e.srcIn) and not skip[e.q] end
	for _, o in ipairs(d and d.open or {}) do
		local e = o.e
		if (not g.wings or ofWing(w, e)) and D.counts(o) and (o.log or open(e)) and not (o.log and isDone(e.q)) then
			local xp = D.questPays(e, level)
			list[#list + 1] = e
			if xp then sum = sum + xp else unknown = unknown + 1 end
		end
	end
	return list, sum, unknown
end

-- Where a dungeon's (or a wing's) door is in the world: continent, x, y; nil when the client can't say.
local function placeOf(g, w)
	local T, door = NR.travel, doorOf(g, w)
	if not (T and T.world and door and door.map) then return nil end
	return T.world(door.map, door.x or 50, door.y or 50)
end
function D.continentOf(g, w) return (placeOf(g, w)) end

-- How many mobs one run of it fights (DungeonRun.lua), or nil when nobody knows.
function D.mobCount(key)
	local s = NR.dungeonMobs and key and NR.dungeonMobs[key]
	if not s then return nil end
	local n = 0
	for c in s:gmatch("%d+%.%d+%.(%d+)%.%d") do n = n + tonumber(c) end
	return n
end
-- A big one counts only the mobs along its route ("route"), or every mob where its floors can't be
-- tied to the world ("whole": a full clear); questdb/tools/build_dungeon_run.py says which.
function D.fullClear(key) return NR.dungeonClear and key and NR.dungeonClear[key] == "whole" or false end

-- How long one run takes, in minutes rounded to five: your own last run there when we have seen one
-- (true as the second answer), else a few minutes to get going, two a boss and one for every five of
-- its mobs (a pull of three or so a minute, with a group of five); where nobody knows its mobs, five
-- a boss.
D.RUN_BASE, D.RUN_BOSS, D.RUN_MOB, D.RUN_BOSS_BARE = 5, 2, 0.2, 5
local function fives(m) return math.max(5, math.floor(m / 5 + 0.5) * 5) end
function D.runMinutes(key, w)
	local learned = NakisRoadChar and NakisRoadChar.dungeonTime and NakisRoadChar.dungeonTime[key]
	if learned and learned > 0 then return fives(learned / 60), true end
	local bosses = 0
	for _, st in ipairs(w and D.way(w) or {}) do if D.fights(st) then bosses = bosses + 1 end end
	local n = D.mobCount(key)
	if n then return fives(D.RUN_BASE + bosses * D.RUN_BOSS + n * D.RUN_MOB), false end
	return fives(D.RUN_BASE + bosses * D.RUN_BOSS_BARE), false
end

-- Every dungeon (or wing) that fits your level, best first: { key, gid, g, w, d, name, mobs, quests,
-- questXP, unknown, total, rank, map }. Best is: on your continent, your level near the middle of its
-- range, its door near you (a thousand yards weigh as much as a level, D.YARDS), and paying more (up to
-- a level's worth, the same as a level nearer the middle). Kept until your level, quests or zone change.
D.YARDS = 1000
local listAt, listMemo = nil, nil
local function candidates(level)
	local stamp = level .. ":" .. D.offerSeq()
	if listAt == stamp then return listMemo end
	local list = {}
	local myC, myX, myY
	local T = NR.travel
	if T and T.where and T.world then
		local m, x, y = T.where()
		if m then myC, myX, myY = T.world(m, x, y) end
	end
	local xpMax = UnitXPMax and UnitXPMax("player") or 0
	for gid, g in pairs(NR.dungeonGuides or {}) do
		local d = not g.raid and openToYou(g) and (D.entryOf(g) or { id = g.journal, name = g.name, open = {}, later = {} })
		for _, w in ipairs(d and (g.wings or { g }) or {}) do
			local key = w.key or g.key
			local lo, hi = w.lo or g.lo, w.hi or g.hi
			if key and lo and hi and D.fits(level, lo, hi) == "now" then
				local mobs = D.clearXP(key, level)
				local quests, qxp, unknown = D.runQuests(g, w, d, level)
				local total = (mobs or 0) + qxp
				-- a dungeon nobody knows the mobs of (Forever's own) still asks, with what is known
				if total > 0 or #quests > 0 or not mobs then
					local c, x, y = placeOf(g, w)
					local away = (myC and c and c ~= myC) and 100 or 0
					local yards = (myC and c == myC and x and myX) and math.sqrt((x - myX) ^ 2 + (y - myY) ^ 2) or 0
					local pays = xpMax > 0 and math.min(total / xpMax, 1) or 0
					local door = doorOf(g, w)
					list[#list + 1] = { key = key, gid = gid, g = g, w = w, d = d, name = w.name or g.name, mobs = mobs,
						quests = quests, questXP = qxp, unknown = unknown, total = total, map = door and door.map,
						rank = away + math.abs(level - (lo + hi) / 2) + yards / D.YARDS - pays + lo / 1000 }
				end
			end
		end
	end
	table.sort(list, function(a, b) if a.rank ~= b.rank then return a.rank < b.rank end return a.key < b.key end)
	listAt, listMemo = stamp, list
	return list
end

-- The dungeon the offer would name for your level now (whether or not it is a calm moment), and each
-- fitting dungeon's rank, by guide: for the Dungeon Guides page, so its "For your level" list leads
-- with the same one (Side.lua).
function D.rankAll()
	local level = UnitLevel and UnitLevel("player") or 1
	local asked, by, first = answered(), {}, nil
	for _, c in ipairs(candidates(level)) do
		if not by[c.g] then by[c.g] = c.rank end
		if not first and not asked[c.key] and earning() then first = c end
	end
	return by, first and first.g or nil
end

local function plural(n, one) return n == 1 and ("1 " .. one) or ("%d %ss"):format(n, one) end

-- What the box and the card say, and what Do it will walk: filled in for the one dungeon asked about.
local function finish(o)
	local wing = o.g.wings and o.w or nil
	o.wing = wing ~= nil
	local R = D.route({ g = o.g, d = o.d, wing = wing })
	local n = 0
	for _, st in ipairs(R.pick) do if st.kind ~= "work" then n = n + 1 end end
	o.pickups = n
	-- (what is not worth its way is not on the trip, so its XP is not either)
	local off = {}
	for _, a in ipairs(R.also) do off[a.st.q] = true end
	for k = #o.quests, 1, -1 do
		local e = o.quests[k]
		if off[e.q] then o.total = o.total - (D.questPays(e, UnitLevel and UnitLevel("player") or 1) or 0) table.remove(o.quests, k) end
	end
	o.minutes, o.learned = D.runMinutes(o.key, o.w)
	o.full = o.mobs and D.fullClear(o.key) or false
	local name = wing and (o.name:gsub(": ", ", ", 1)) or o.name       -- a wing: "Scarlet Monastery, Graveyard"
	if o.total > 0 then
		o.words = o.mobs and ((o.full and "about %s XP a full clear" or "about %s XP a run"):format(D.round(o.total)))
			or ("about %s XP from quests"):format(D.round(o.total))
		o.line = ("%s  ·  about %d min  ·  %s XP%s"):format(name, o.minutes, D.round(o.total), o.full and " a full clear" or "")
	else
		local q = #o.quests
		o.words = q > 0 and (plural(q, "quest") .. ", XP not known yet") or "XP not known yet"
		o.line = ("%s  ·  about %d min%s"):format(name, o.minutes, q > 0 and ("  ·  " .. plural(q, "quest")) or "")
	end
end

-- The dungeon to ask about now, or nil: Dungeon.lua's D.offer has found it a calm moment `m` (nil
-- while you rest) and a dungeon that could be asked about.
local offerMemo, offerAt = nil, nil
function D.pick(m)
	local level = UnitLevel and UnitLevel("player") or 1
	local stamp = level .. ":" .. D.offerSeq() .. ":" .. (m and m.id or "rest")
	if offerAt == stamp then return offerMemo or nil end
	offerAt, offerMemo = stamp, false
	local asked = answered()
	local zone
	if m and m.zone then
		zone = NR.travel and NR.travel.where and NR.travel.where()
		if not zone then return nil end
	end
	local best
	-- (walking out of one is no moment to ask about it; half an hour later it may ask again)
	local r = m and NakisRoadChar.dungeonRun
	local ran = r and (not r.left or (time and time() or 0) - r.left <= D.FRESH) and r.id
	for _, c in ipairs(candidates(level)) do
		if not asked[c.key] and (not zone or c.map == zone) and c.gid ~= ran then best = c break end
	end
	if best and m then
		local was = fieldAsked()[best.key]
		if was and was ~= m.id then return nil end             -- it had its moment out here: never twice
		best.moment = m.id
	else
		if best then best.moment = nil end
	end
	if best then
		finish(best)
		offerMemo = best
	end
	return best
end

-- The dungeon to name where quests run dry (Road.lua R.thin): the best one for your level that you did not
-- turn down, one you ran before included.
function D.thin()
	if not earning() then return nil end
	local level, asked = UnitLevel and UnitLevel("player") or 1, answered()
	for _, c in ipairs(candidates(level)) do
		if asked[c.key] ~= "no" then
			if not c.words then finish(c) end
			return c
		end
	end
end

-- The hover's words for an offer: what Do it does (just what it will walk), then where the figures come from.
function D.offerTip(o)
	if not o then return nil end
	local more = {}
	local this = o.wing and "this wing" or "this dungeon"
	if o.minutes then
		more[#more + 1] = o.learned and ("About %d min, going by your last run here."):format(o.minutes)
			or ("About %d min for one run, a guess from its bosses%s."):format(o.minutes, o.mobs and " and enemies" or "")
	end
	if o.mobs and o.mobs > 0 then
		more[#more + 1] = ("Your share is about %s XP from its enemies in a group of five (%s)."):format(D.round(o.mobs),
			o.full and "a full clear" or NR.dungeonClear and NR.dungeonClear[o.key] == "route" and "only the ones on your way" or "one clear")
	elseif not o.mobs then
		more[#more + 1] = "I don't know yet how much XP its enemies give."
	end
	local n = #(o.quests or {})
	if n > 0 then
		local names = {}
		for k = 1, math.min(3, n) do names[k] = o.quests[k].name end
		local which = ("%s you can still do: %s"):format(plural(n, "quest"),
			n > 3 and (table.concat(names, ", ") .. (" and %d more"):format(n - 3)) or listed(names))
		if (o.unknown or 0) >= n then more[#more + 1] = which .. ". I don't know their XP yet."
		else
			more[#more + 1] = ("About %s XP from %s."):format(D.round(o.questXP), which)
			if (o.unknown or 0) > 0 then more[#more + 1] = ("I don't know the XP of %s of them yet."):format(o.unknown, o.unknown == 1 and "s" or "") end
		end
	end
	local part = share(o.total)
	if part then more[#more + 1] = ("That is about %s."):format(part) end
	o.keepTip = ("Embertrace won't suggest %s again on this character. You can still start it from Dungeon Guides."):format(this)
	more[#more + 1] = ("Not this one: Embertrace won't suggest %s again. You can still start it from Dungeon Guides."):format(this)
	local pick = o.pickups or 0
	return pick > 0 and ("Take me there: pick up %s first, run the dungeon, then hand in."):format(pick == 1 and "its quest" or ("its %d quests"):format(pick))
		or "Take me there: the arrow leads to its entrance.", table.concat(more, "\n")
end

-- Do it: the dungeon's tab opens and walks you to its givers (a wing's own, for a wing), then the door;
-- the hand-ins come after the run. On a card with no room for a tab, the same pickups go on the arrow as
-- a side trip instead.
function D.takeOffer(o)
	o = o or D.offer()
	if not o then return false end
	answered()[o.key] = "yes"
	D.forgetOffer()
	if o.g.wings and o.g.name then focused()[o.g.name] = o.w.key end
	local T = NR.tabs
	if T and T.open then T.open(o.gid) end
	local t = T and T.dungeon and T.dungeon()
	if not (t and t.g == o.g) and NR.side and NR.side.go then
		local go = {}
		for _, st in ipairs(D.route({ g = o.g, d = o.d, wing = o.g.wings and o.w or nil }).pick) do
			if st.kind ~= "work" then go[#go + 1] = st.e or { q = st.q, name = st.name, giver = st.giver, zone = st.zone, at = st.at } end
		end
		if #go > 0 then NR.side.go(go) elseif NR.side.toDoor then NR.side.toDoor(o.d) end
	end
	if NR.window and NR.window.draw then NR.window.draw() end
	return true
end

-- Keep questing: never asked about again on this character (that wing, for a wing).
function D.keepQuesting(o)
	o = o or D.offer()
	if not o then return false end
	answered()[o.key] = "no"
	D.forgetOffer()
	return true
end

-- ---------------------------------------------------------------- a quest's rewards, written out
-- Each dungeon quest's reward items by id (DungeonRun.lua, forever-db): the ones you choose
-- between, and the ones you always get. Two lists, or nil.
function D.rewards(q)
	local all = NR.dungeonRewards
	if not (all and q) then return nil end
	local _, _, c, g = all:find("," .. q .. ":([%d%.]*);([%d%.]*),", 1)
	if not c then return nil end
	local choice, given = {}, {}
	for id in c:gmatch("%d+") do choice[#choice + 1] = tonumber(id) end
	for id in g:gmatch("%d+") do given[#given + 1] = tonumber(id) end
	return choice, given
end

-- An item's picture, or nil: asked of the game only as the page draws its line (nothing kept).
function D.itemIcon(id)
	local icon = GetItemIcon and GetItemIcon(id)
	if not icon and C_Item and C_Item.GetItemIconByID then icon = C_Item.GetItemIconByID(id) end
	if not icon then
		local f = GetItemInfoInstant or (C_Item and C_Item.GetItemInfoInstant)
		if f then icon = select(5, f(id)) end
	end
	if icon == 0 or icon == "" then return nil end
	return icon
end

-- Names the game has not sent yet: asked for, then looked for on a clock a few times while the page is
-- open. (Asking for item data answers with ITEM_DATA_LOAD_RESULT, not GET_ITEM_INFO_RECEIVED, so
-- neither is counted on; both only bring a late one in.)
local wanted, due = {}, false       -- [item] = how often it has been looked for
local TRIES = 8
local function nameOf(id)
	local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
	return name or NR.itemInfo(id)
end
local function ask(id)
	if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
end
local look
local function wait(seconds)        -- one clock for the lot, however many are due
	if due then return end
	due = true
	C_Timer.After(seconds, look)
end
function look()
	due = false
	if not (NR.book and NR.book.isOpen and NR.book.isOpen("dungeons")) then wanted = {} return end
	local came, next_ = false, nil
	for id, n in pairs(wanted) do
		if nameOf(id) then wanted[id], came = nil, true
		elseif n < TRIES then
			wanted[id] = n + 1
			ask(id)
			next_ = math.min(next_ or TRIES, n + 1)
		end
	end
	if came then NR.book.redraw() end      -- once for all that came together
	if next_ then wait(0.3 * next_) end
end
local function arrived(id) if wanted[id] then wait(0.2) end end
NR.on("ITEM_DATA_LOAD_RESULT", arrived)
NR.on("GET_ITEM_INFO_RECEIVED", arrived)

-- An item as words for the page: a small picture of it (as tall as the words, its frame trimmed the way
-- the game's own lists show one), then its name in the item ink (the colour every item name wears).
-- Until the name comes it reads "...": we ship none without loading the farm's big list for it.
function D.itemWords(id)
	local name = nameOf(id)
	if name then wanted[id] = nil
	else
		ask(id)
		if not wanted[id] then wanted[id] = 0 wait(0.3) end
		name = "..."
	end
	local pg = NR.page and NR.page() or NR.skin()
	local icon = D.itemIcon(id)
	return (icon and ("|T%s:0:0:0:0:64:64:5:59:5:59|t "):format(icon) or "")
		.. (NR.wordInk and (NR.hex(NR.wordInk("item", pg)) .. name .. "|r") or name)
end

-- "Pays 2,100 XP, about a third of a level. Choose one: Grizzled Boots or Steel-clasped Bracers."
function D.payLine(e, level)
	local out = {}
	local xp = D.earning() and D.questPays(e, level)
	if xp then
		local part = level >= (e.min or 0) and share(xp) or nil      -- (your bar now says nothing of the bar you will have then)
		out[#out + 1] = ("Pays %s XP%s."):format(big(xp), part and (", about " .. part) or "")
	end
	local choice, given = D.rewards(e.q)
	if choice and #choice > 0 then
		local t = {}
		for k, id in ipairs(choice) do t[k] = D.itemWords(id) end
		out[#out + 1] = (#t == 1 and "Reward: %s." or "Choose one: %s."):format(#t == 1 and t[1] or (table.concat(t, ", ", 1, #t - 1) .. " or " .. t[#t]))
	end
	if given and #given > 0 then
		local t = {}
		for k, id in ipairs(given) do t[k] = D.itemWords(id) end
		out[#out + 1] = ((choice and #choice > 0) and "You also get %s." or "You get %s."):format(listed(t))
	end
	if #out == 0 then return nil end
	return table.concat(out, " ")
end

-- ---------------------------------------------------------------- its page in the book (Side.lua)
-- A door among the other side's guards: what its page says at the top, or nil.
function NR.side.theirDoor(at)
	local _, _, who, home = NR.landOf(at and not at.guess and at[1])
	if not home or who == (UnitFactionGroup("player") or ""):sub(1, 1) or D.here() then return nil end
	local place, city = NR.side.zoneName(at[1]) or "their city", at[1] >= 1453 and at[1] <= 1458
	return NR.hex(NR.skin().warn) .. (city and ("Its door is inside %s. The guards there attack you."):format(place)
		or ("Its door is in %s, %s land. Keep away from their guards."):format(place, who == "A" and "Alliance" or "Horde")) .. "|r"
end

-- ---------------------------------------------------------------- a dungeon's picture
-- The game's own loading painting of each, by its file: the journal's number, then the file's.
local ART = { [226] = 131862, [227] = 131823, [228] = 131824, [229] = 131825, [230] = 131835, [231] = 131841, [232] = 131850, [233] = 131864, [234] = 131865,
	[236] = 131871, [237] = 131872, [238] = 131870, [239] = 4566644, [240] = 131882, [241] = 131885, [246] = 633152, [63] = 131833, [64] = 131869,
	[2959] = 7963775, [2970] = 7963741, [2974] = 7963784, [2994] = 7963734, [2998] = 7963777, [2999] = 7963782, [3001] = 7963783, [3039] = 7963780, [3065] = 7963781,
	[309] = 131886, [316] = 131852, [409] = 131851, [469] = 131827, [509] = 131818, [531] = 131819, [533] = 131854, [760] = 131863 }
-- Paints it on `t`, filling w x h, warmed a little to the hour; `k` is how brightly.
function NR.side.art(t, d, w, h, k)
	if d.id == 316 and NR.dusk.places() and NR.dusk.view(t, "scarlet", w, h, false, 0.6, 0.3) then t:SetVertexColor(k, k, k, 1) return end
	local file = ART[d.id] or (d.raid and 131863 or 131838)
	-- a painting is 4 by 3 kept in a square file, a newer one 16 by 9; the game's own frame lies above and below
	local wide = file > 4000000
	local x0, x1, y0, y1, shape = 0.02, 0.98, 0.236, 0.79, 4 / 3
	if wide then x0, x1, y0, y1, shape = 0.03, file == 4566644 and 0.9 or 0.97, 0.17, 0.82, 16 / 9 end
	t:SetTexture(file)
	local ph = math.min(y1 - y0, (x1 - x0) * shape * h / w)
	local pw, cx, cy = ph * w / h / shape, (x0 + x1) / 2, y0 + (y1 - y0 - ph) * 0.4
	t:SetTexCoord(cx - pw / 2, cx + pw / 2, cy, cy + ph)
	t:SetVertexColor(k, k * 0.92, k * 0.85, 1)
end
