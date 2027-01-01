-- The whole quest database (every WoW: Forever quest questdb knows, live or set aside), in
-- the LoadOnDemand addon NakisEmber_QuestDB. Routes carry what they need; this is for any
-- other quest: one in your log that no route walks, a chain's earlier part, a lookup.
-- It loads the first time something asks, so it costs nothing until then. GPL v3 data.
local _, NR = ...
if NR.twin then return end
local D = {}
NR.qdb = D

-- The other side's quests are let go as soon as the data is in (about 1 MB of it): no page, mark or tooltip of yours
-- shows one. Their names stay, for Look up. One that is in your log all the same is kept, whatever the data says.
D.theirs = {}      -- [quest] = its name
function D.trim(side)
	if NakisRoadKeepAllData or side ~= "A" and side ~= "H" then return end
	local other, onQuest = side == "A" and "H" or "A", C_QuestLog and C_QuestLog.IsOnQuest
	local open, also, theirs = NakisRoadQuestOpen or {}, NakisRoadQuestAlso or {}, D.theirs
	for id, r in pairs(NakisRoadQuestDB) do
		if r[4] == other and not (onQuest and onQuest(id)) then
			if r[1] ~= "" and not D.aside(r) then theirs[id] = r[1] end
			NakisRoadQuestDB[id], open[id], also[id] = nil, nil, nil
		end
	end
end
-- set aside: never handed out in this game
function D.aside(r)
	for _, f in ipairs(r[10] or {}) do if f:find("set_aside", 1, true) then return true end end
	return false
end

local tried, ok = false, false
function D.load()
	if NakisRoadQuestDB then return true end
	if tried then return ok end
	tried = true
	ok = NR.fetch("NakisEmber_QuestDB") and NakisRoadQuestDB ~= nil
	if ok then D.trim((UnitFactionGroup and UnitFactionGroup("player") or ""):sub(1, 1)) end
	-- a tooltip worked out before now knew of nobody who takes your quests: made again on the next hover
	if ok and C_Timer then C_Timer.After(0, function()
		if NR.questTips then NR.questTips.forget() end
		if NR.pins and NR.pins.indexSoon then NR.pins.indexSoon() end
	end) end
	return ok
end

-- Loading the data is one ~1.8 MB read; done inside the first tooltip it was a visible stall.
-- So it is read once, a while after you enter the world, when you are out of a fight; a hover
-- before then still loads it on the spot, as before.
NR.on("PLAYER_ENTERING_WORLD", function()
	if tried or NakisRoadQuestDB or not C_Timer then return end
	local function go(left)
		if tried or NakisRoadQuestDB then return end
		if InCombatLockdown and InCombatLockdown() and left > 0 then
			return C_Timer.After(15, function() go(left - 1) end)
		end
		D.load()
	end
	C_Timer.After(45, function() go(8) end)
end)

local KIND = { n = "npc", o = "object", i = "item" }
local function who(t)
	if not t then return nil end
	return { kind = KIND[t[1]], id = t[2], name = t[3] ~= "" and t[3] or nil,
	         pos = t[4] and { t[4], t[5], t[6] } or nil }
end

-- Is a quest open to who you are?
-- What another class or race does is not shown to you, and nothing you could do goes missing.
-- It goes by the quest's class, race and profession limits, from the raw row's fields 11 to 13 (or
-- D.get's cls / races / skill). A quest is passed over only when the data clearly says it is
-- for something you are not; whenever there is doubt it stays:
--   class   your class id is not in its list (the list is the game's own class restriction)
--   race    your race is a classic race (1 to 8) and the list names only races we know (a list
--           with any other id, Forever's own race groups, always stays)
--   skill   it needs one of the twelve professions the game lists, you have real professions
--           (a character with none yet keeps them all) and not that one. Specialisation
--           skill lines (armorsmith, gnomish engineering and the like) never hide anything.
local function among(list, v)
	for _, x in ipairs(list) do if x == v then return true end end
	return false
end
local TRADE = { [164] = true, [165] = true, [171] = true, [182] = true, [185] = true, [186] = true,
	[197] = true, [202] = true, [333] = true, [356] = true, [393] = true, [129] = true }
local function classicRaces(list)
	for _, r in ipairs(list) do if r < 1 or r > 8 then return false end end
	return true
end
function D.forMe(cls, races, skill)
	if cls then
		local _, _, mine = UnitClass("player")
		if mine and not among(cls, mine) then return false end
	end
	if races and classicRaces(races) then
		local _, _, race = UnitRace("player")
		if race and race >= 1 and race <= 8 and not among(races, race) then return false end
	end
	if skill and TRADE[skill] and NR.prof and NR.prof.hasReal and NR.prof.hasReal() then
		local have = NR.prof.mine and NR.prof.mine()
		if have and not have[skill] then return false end
	end
	return true
end

-- What else a quest waits for, from NakisRoadQuestOpen (Open.lua in the database addon). Its lead-up
-- quests are in the row itself (field 9). One short string a quest, read only when a map asks:
--   n2      any two of the lead-up quests are enough (not all of them)
--   x5,6    you take one of these: once 5 or 6 is yours, this one is gone
--   f5,6    it only leads to 5 or 6: once you have or did one, its giver has nothing for you
--   m470,0     only while a faction likes you less than this: the way back for the unwelcome
--   r92,3000   standing with a faction      s165,90   skill in a profession
--   iUldaman   its giver is inside that dungeon, and its spot is the door
local function part(id, letter)
	local s = NakisRoadQuestOpen and NakisRoadQuestOpen[id]
	if not s then return nil end
	for k, v in s:gmatch("(%a)([^;]*)") do if k == letter then return v end end
	return nil                              -- said out loud: tonumber() of nothing at all is an error
end
local function onLog(q) local QL = C_QuestLog return QL and QL.IsOnQuest and QL.IsOnQuest(q) or false end
local function didIt(q)
	if NR.side and NR.side.didPre and NR.side.didPre(q) then return true end
	local QL = C_QuestLog
	return QL and QL.IsQuestFlaggedCompleted and QL.IsQuestFlaggedCompleted(q) or false
end
local function anyYours(list)
	for s in (list or ""):gmatch("%d+") do
		local x = tonumber(s)
		if onLog(x) or didIt(x) then return true end
	end
	return false
end
-- Would its giver offer it to you now, as far as what you did, chose, earned and learned goes?
-- (Level, side, class and race are asked apart.) What the game won't say never hides anything. `soon`: a lead-up you
-- are on, or could take now, counts as done.
function D.ready(id, soon)
	local r = NakisRoadQuestDB and NakisRoadQuestDB[id]
	if not r then return false end
	if r[9] then
		local need, done = tonumber(part(id, "n")) or #r[9], 0
		for _, p in ipairs(r[9]) do if didIt(p) or soon and (onLog(p) or D.ready(p)) then done = done + 1 end end
		if done < need then return false end
	end
	if not (NakisRoadQuestOpen and NakisRoadQuestOpen[id]) then return true end
	if anyYours(part(id, "x")) or anyYours(part(id, "f")) then return false end
	local fac, pts = (part(id, "r") or ""):match("^(%d+),(%-?%d+)$")
	if fac and NR.guide and NR.guide.repWith then
		local have = NR.guide.repWith(tonumber(fac))
		if have and have < tonumber(pts) then return false end
	end
	-- (never met counts as Neutral)
	fac, pts = (part(id, "m") or ""):match("^(%d+),(%-?%d+)$")
	if fac and NR.guide and NR.guide.repWith and (NR.guide.repWith(tonumber(fac)) or 0) >= tonumber(pts) then return false end
	local line, lvl = (part(id, "s") or ""):match("^(%d+),(%d+)$")
	line = tonumber(line)
	if line and TRADE[line] and NR.prof and NR.prof.mine then
		local mine = NR.prof.mine()
		local p = mine and mine[line]
		if p and p.rank and p.rank < tonumber(lvl) then return false end
	end
	return true
end
-- the dungeon its giver is in, when its spot is only the door
function D.inside(id) return part(id, "i") end

-- Where else it is handed out or handed in, for your side (a trainer in every city, a second
-- poster): NakisRoadQuestAlso[id] = "g~A~n~5480~Ilsa Corbin~1453~80.4~59.8|..." (g giver, t taker;
-- A, H or B for both sides). -> { { "n" | "o", id, name, map, x, y }, ... }, like the row's own field 6.
local NOWHERE = {}
function D.also(id, use)
	local s = NakisRoadQuestAlso and NakisRoadQuestAlso[id]
	if not s then return NOWHERE end
	local side = (UnitFactionGroup and UnitFactionGroup("player") or ""):sub(1, 1)
	local out = {}
	for u, f, k, i, name, m, x, y in s:gmatch("(%a)~(%a)~(%a)~(%d+)~([^~|]*)~(%d+)~([%d.]+)~([%d.]+)") do
		if u == use and (f == "B" or f == side) then
			out[#out + 1] = { k, tonumber(i), name, tonumber(m), tonumber(x), tonumber(y) }
		end
	end
	return out
end

-- D.get(id) -> { id, name, level, min, faction, zone, giver, taker, text, pre, flags, cls, races, skill } or nil
local cache = {}
function D.get(id)
	id = tonumber(id)
	if not id or not D.load() then return nil end
	if cache[id] then return cache[id] end
	local r = NakisRoadQuestDB[id]
	if not r then return nil end
	local flags = {}
	for _, f in ipairs(r[10] or {}) do flags[f] = true end
	local q = { id = id, name = r[1] ~= "" and r[1] or nil, level = r[2] > 0 and r[2] or nil,
	            min = r[3] > 0 and r[3] or nil, faction = r[4] ~= "" and r[4] or nil,
	            zone = r[5] > 0 and r[5] or nil, giver = who(r[6]), taker = who(r[7]),
	            text = r[8] ~= "" and r[8] or nil, pre = r[9] or nil, flags = flags,
	            cls = r[11] or nil, races = r[12] or nil, skill = r[13] or nil }








	cache[id] = q
	return q
end

-- D.itemUses(item) -> { { q = quest id, role = "need" | "use" | "start", count = n } }.
-- From NakisRoadQuestItems (Items.lua in
-- the database addon), unpacked once per item.
local ROLE = { n = "need", u = "use", s = "start" }
local itemCache = {}
function D.itemUses(item)
	item = tonumber(item)
	if not item or not D.load() or not NakisRoadQuestItems then return {} end
	if itemCache[item] then return itemCache[item] end
	local out = {}
	for q, r, n in (NakisRoadQuestItems[item] or ""):gmatch("(%d+),(%a),(%d+)") do
		out[#out + 1] = { q = tonumber(q), role = ROLE[r], count = tonumber(n) }
	end
	itemCache[item] = out
	return out
end

-- D.itemFor(item, every) -> up to 3 of { q, name, role = "need" | "use" | "start", count, to, mine, soon, now, again }: the
-- quests an item is for that matter to you. Those in your log first (`mine`); then those about your level that you could
-- take now (`now`) or after one more quest (`soon` for both). Not one you can't get (the other side's, another class's, a
-- standing you don't have or are long past, a holiday's, one the servers keep shut), and not one to hand in again and
-- again. Of those only what you could
-- hand in now, as `again`, and only after the rest. `every`: whatever your side could ever do (a lookup you typed).
D.SOON = 3      -- how many levels ahead of you still counts as soon
D.GREY = 9      -- ... and how many behind you a quest is hardly worth the ride (`grey`)
local function shut(q)
	for f in pairs(q.flags) do
		if f == "closed" or f == "event" or f == "vanilla_only" or f == "not_in_client" or f:find("set_aside", 1, true) then return true end
	end
	return false
end
function D.itemFor(item, every)
	local out, soon, later = {}, {}, {}
	local QL = C_QuestLog
	local G = NR.guide
	local side = (UnitFactionGroup and UnitFactionGroup("player") or ""):sub(1, 1)
	local level = UnitLevel and UnitLevel("player") or 60
	for _, u in ipairs(D.itemUses(item)) do
		local q = D.get(u.q)
		local mine = q and QL and QL.IsOnQuest and QL.IsOnQuest(u.q) and true or false
		if q and q.name and (mine or D.forMe(q.cls, q.races, q.skill) and (every or not shut(q)) and not (G and G.handedIn and G.handedIn(u.q))) then
			local theirs = not mine and (side == "A" and q.faction == "H" or side == "H" and q.faction == "A")
			if not theirs and not (mine and u.role == "start") then      -- taken already: it starts nothing now
				local again = (q.flags.repeatable or q.flags.daily) and true or nil
				local near = not mine and (q.min or 1) <= level + D.SOON and (again and D.ready(u.q) or not again and D.ready(u.q, true))
				local now = near and (q.min or 1) <= level and D.ready(u.q) or nil
				local list = mine and out or near and not again and soon or (every or now) and later or nil
				if list then
					list[#list + 1] = { q = u.q, name = q.name, role = u.role, count = u.count or 1, to = q.taker and q.taker.name, mine = mine,
						soon = near and not again or nil, now = now, again = again, grey = (q.level or 60) < level - D.GREY or nil }
				end
			end
		end
	end
	for _, e in ipairs(soon) do out[#out + 1] = e end
	for _, e in ipairs(later) do out[#out + 1] = e end
	for i = #out, 4, -1 do out[i] = nil end
	return out
end

-- D.itemLines(item) -> the same as plain lines (/ember quest), and where it drops:
--   "For Verog the Dervish: bring 1 to Regthar Deathgate"
--   "For Aquementas: use it"            (the quest gave it to you)
--   "Starts a quest: The Ruins of Stromgarde"
function D.itemLines(item)
	local lines = {}
	for _, e in ipairs(D.itemFor(item, true)) do
		if e.role == "need" then
			lines[#lines + 1] = ("For %s: bring %d%s"):format(e.name, e.count, e.to and (" to " .. e.to) or "")
		elseif e.role == "use" then
			lines[#lines + 1] = ("For %s: use it"):format(e.name)
		else
			lines[#lines + 1] = ("Starts a quest: %s"):format(e.name)
		end
	end
	if #lines > 0 then
		local d = D.dropLine(item)
		if d then lines[#lines + 1] = d end
	end
	return lines
end

-- D.dropLine(item[, map]) -> "Drops from Harvest Reaper (about 38%) and Harvest Watcher (about 35%)"
-- for a quest item, the best two droppers on the map you are on.
-- From NakisRoadItemDrops (Drops.lua in the database addon). Asked when
-- a tooltip or the step box is drawn, never per frame. Nil when nothing on this map drops it with a
-- known chance (a vendor item or a made one stays silent).
local function about(p)
	if p >= 99.5 then return "always" end
	if p < 1 then return "under 1%" end
	return ("about %d%%"):format(math.floor(p + 0.5))
end
D.about = about
function D.dropLine(item, map)
	item = tonumber(item)
	if not item or not D.load() or not NakisRoadItemDrops then return nil end
	local lists = { NakisRoadItemDrops[item] }



	if #lists == 0 then return nil end
	map = map or (C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player"))
	local got, named = {}, {}
	-- two at most, the likeliest first; a chance of -1 is not known
	for _, list in ipairs(lists) do
		for _, r in ipairs(list) do
			if #got < 2 and r[1] == map and not named[r[3]] then
				named[r[3]] = true
				got[#got + 1] = r[2] >= 0 and ("%s (%s)"):format(r[3], about(r[2])) or r[3]
			end
		end
	end
	if #got == 0 then return nil end
	return "Drops from " .. table.concat(got, " and ")
end

-- D.find("name") -> the ids whose name matches (any case), at most `max` (default 10)
function D.find(text, max)
	if not text or text == "" or not D.load() then return {} end
	text, max = text:lower(), max or 10
	local out = {}
	for id, r in pairs(NakisRoadQuestDB) do
		if r[1] ~= "" and r[1]:lower():find(text, 1, true) then
			out[#out + 1] = id
		end
	end
	table.sort(out)
	for i = max + 1, #out do out[i] = nil end
	return out
end
-- The same among the other side's: { { id, name }, ... }
function D.findTheirs(text, max)
	local out = {}
	text = (text or ""):lower()
	if text == "" then return out end
	for id, name in pairs(D.theirs) do if name:lower():find(text, 1, true) then out[#out + 1] = { id, name } end end
	table.sort(out, function(a, b) return a[1] < b[1] end)
	for i = (max or 10) + 1, #out do out[i] = nil end
	return out
end

-- "Hunting in Stranglethorn (31, from 28), Roon Wildmane -> Hemet Nesingwary (Stranglethorn Vale 35.7, 10.8)"
function D.describe(q)
	if not q then return nil end
	local function spot(w)
		if not (w and w.pos) then return "" end
		local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(w.pos[1])
		return (" (%s%.1f, %.1f)"):format(info and info.name and (info.name .. " ") or "", w.pos[2], w.pos[3])
	end
	local lv = q.level and ((" (%d%s)"):format(q.level, q.min and (", from " .. q.min) or "")) or ""
	local from = q.giver and (q.giver.name or q.giver.kind) or "?"
	local to = q.taker and ((q.taker.name or q.taker.kind) .. spot(q.taker)) or "?"
	return ("%s%s, %s -> %s"):format(q.name or ("quest " .. q.id), lv, from, to)
end
