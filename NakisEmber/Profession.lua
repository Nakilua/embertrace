-- Embertrace: professions inside the route.
-- One line for each craft you have says what to do now: train, learn a recipe, get the mats for the next step, or make them. Bags
-- are read only on the batched pass, and what you know when you open your trade skill window (NakisRoadChar.recipes).

local _, NR = ...
if NR.twin then return end
local P = {}
NR.prof = P

-- The crafts with a plan. The plans are NakisEmber_Trades, loaded the first time one is asked for (P.plan).
NR.profs = {
	[129] = { name = "First Aid" }, [164] = { name = "Blacksmithing" }, [165] = { name = "Leatherworking" }, [171] = { name = "Alchemy" },
	[185] = { name = "Cooking" }, [197] = { name = "Tailoring" }, [202] = { name = "Engineering" }, [333] = { name = "Enchanting" },
}
local askedTrades = false
local function loadTrades()
	if askedTrades then return end
	askedTrades = true
	NR.fetch("NakisEmber_Trades")
end

-- Herbalism: the skill each herb needs before you can pick it.
P.HERB = 182
P.HERB_SKILL = {
	[2447] = 1, [765] = 1, [2449] = 15, [785] = 50, [2450] = 70, [3820] = 85, [2453] = 100,
	[3355] = 115, [3369] = 120, [3356] = 125, [3357] = 150, [3818] = 160, [3821] = 170,
	[3358] = 185, [3819] = 195, [4625] = 205, [8831] = 210, [8836] = 220, [8838] = 230,
	[8839] = 235, [8845] = 245, [8846] = 250, [13464] = 260, [13463] = 270, [13465] = 280,
	[13466] = 285, [13467] = 290, [13468] = 300,
}
local RANKS = { { 1, 75, "Apprentice" }, { 50, 150, "Journeyman" }, { 125, 225, "Expert" }, { 200, 300, "Artisan" } }
P.RANKS = RANKS
-- A profession's name by skill line, crafting or gathering.
function P.nameOf(id)
	local p = (NR.profs and NR.profs[id]) or (NR.gather and NR.gather[id])
	return p and p.name or nil
end

local function realProfessions()
	local out = {}
	if GetProfessions and GetProfessionInfo then
		local ids = { GetProfessions() }
		for i = 1, 6 do  -- (the sixth is First Aid)
			local id = ids[i]
			if id then
				local name, icon, rank, max, _, _, skillLine = GetProfessionInfo(id)
				if skillLine then out[skillLine] = { name = name, rank = rank, max = max, icon = icon } end
			end
		end
	end
	return out
end

-- What you plan to learn stays until its place is taken (learning Cooking made a planned Mining vanish).
local SECOND = { [185] = true, [129] = true, [356] = true }  -- (these sit beside your two main ones)
function P.planned() return NakisRoadChar and NakisRoadChar.planned end
local function mainsOf(list)
	local n = 0
	for id in pairs(list) do if not SECOND[id] then n = n + 1 end end
	return n
end
local function professions()
	local out = realProfessions()
	local mains = mainsOf(out)
	for id in pairs(P.planned() or {}) do
		local name = P.nameOf(id)
		if name and not out[id] and (SECOND[id] or mains < 2) then out[id] = { name = name, rank = 1, max = 75, planned = true } end
	end
	return out
end
P.SECOND, P.mainsOf, P.real, P.professions = SECOND, mainsOf, realProfessions, professions
function P.hasReal() return next(realProfessions()) ~= nil end
-- { [skill line] = { name, rank, max } } of what you have, or while that is nothing what you plan
function P.mine() local out = realProfessions() return next(out) and out or professions() end

-- Every count the lines were built from is remembered: other loot costs nothing.
local watch, watching, watched = {}, {}, 0
local function have(item)
	if not watching[item] then
		watching[item] = true
		watched = watched + 1
		watch[watched] = item
	end
	return NR.itemCount(item)
end
P.have = have

-- bags, and bags plus the bank. `id`: less what another craft of yours has first call on (share).
local held
local function owned(item, id)
	local bags = have(item)
	local got = math.max(bags, NR.itemCountBank(item))
	local kept = id and P.held and P.held[id] or held
	kept = kept and kept[item] or 0
	return math.max(0, bags - kept), math.max(0, got - kept)
end
P.owned = owned

-- Its recipe lies in your bags already ("bag"), in your bank ("bank"), or nil.
function P.recipeHeld(id, spell)
	local p = P.plan(id)
	local item = p and p.recipes[spell] and p.recipes[spell][12]
	if not item then return nil end
	return have(item) > 0 and "bag" or NR.itemCountBank(item) > 0 and "bank" or nil
end

local function bagMark()
	local sum = 0
	for i = 1, watched do
		local item = watch[i]
		sum = (sum * 33 + NR.itemCount(item)) % 2147483647
		sum = (sum * 33 + NR.itemCountBank(item)) % 2147483647
	end
	return sum
end

-- " · nearest in Ratchet": the trainer on your continent who teaches as far as `need` (75, 150, 225, 300)
local function nearestTrainer(line, need)
	local S = NR.shop
	local place = S and S.nearestPlace and line and S.nearestPlace(line, need)
	return place and (" · nearest in " .. place) or ""
end
local function plainOf(text) return (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end

-- The words for a rank you have to go and get.
local function trainLine(name, rank, max, ranks, line)
	ranks = ranks or RANKS
	for _, r in ipairs(ranks) do
		if r[1] <= rank and r[2] > max then
			local t = line and P.teacher(line, rank, max)
			local what = ("%s %d: train %s %s%s"):format(name, rank, r[3], name, nearestTrainer(line, r[2]))
			if t and t.kind ~= "trainer" then
				what = ("%s %d: %s comes from a %s, %s,%s %s %s"):format(name, rank, r[3], t.kind, t.title, t.kind == "book" and " sold by" or "", t.name or "?", P.inPlace(t))
			end
			local level = UnitLevel and UnitLevel("player")
			if t and level and t.level > level then what = what .. (" (from level %d)"):format(t.level) end
			return "|cffffcc00" .. what .. "|r", "train"
		end
	end
end
P.trainLine = trainLine

-- Herbalism only speaks up when capped, or when the next step wants a herb you can't pick.
function P.herbStatus(rank, max, wanted)
	if not rank or rank >= 300 then return end
	if max and rank >= max then return trainLine("Herbalism", rank, max, RANKS, P.HERB) end
	local short
	for item in pairs(wanted or {}) do
		local need = P.HERB_SKILL[item]
		if need and need > rank and (not short or need < short[2]) then short = { item, need } end
	end
	if short then
		local name
		for _, p in pairs(NR.profs or {}) do name = name or (p.items and p.items[short[1]]) end
		name = name or NR.itemInfo(short[1]) or ("item " .. short[1])
		return ("|cffff7f40Herbalism %d: %s needs %d. Pick what you can, or buy it|r"):format(rank, name, short[2]), "herb"
	end
end

local function pairsOf(text, sep)
	local out = {}
	for a, b in text:gmatch("(%d+)" .. sep .. "([%d%.]+)") do out[#out + 1] = { tonumber(a), tonumber(b) } end
	return out
end

-- A recipe: { name, learned at, orange, yellow, green, grey, from a trainer, makes, { { item, n }, ... },
-- where from (as written, P.sources reads it), how many it makes, the recipe's own item }.
-- The materials stay as written until somebody looks.
local LAZY = { __index = function(r, k)
	if k ~= 9 then return nil end
	local mats = pairsOf(r.mats, ":")
	r[9], r.mats = mats, nil
	return mats
end }
function P.parse(text, side)
	local p = { ranks = {}, vendor = {}, weight = {}, items = {}, recipes = {}, steps = {}, npcs = {}, quests = {}, elsewhere = {}, chests = {}, halls = {}, factions = {}, sides = {}, asks = {}, tools = {}, apart = {} }
	side = side or (UnitFactionGroup and UnitFactionGroup("player") or ""):sub(1, 1)
	if side ~= "A" then side = "H" end
	for row in text:gmatch("[^\n]+") do
		local kind, rest = row:match("^(%u)|(.*)$")
		if kind == "C" then
			local spell, name, learned, y, g, gr, makes, many, item, reag, src =
				rest:match("^(%d+)|([^|]*)|(%d+)|(%d+)|(%d+)|(%d+)|(%d+)|(%d+)|(%d+)|([^|]*)|(.*)$")
			if spell then
				makes, learned, item = tonumber(makes), tonumber(learned), tonumber(item)
				p.recipes[tonumber(spell)] = setmetatable({ name, learned, learned, tonumber(y), tonumber(g), tonumber(gr),
					src:sub(1, 1) == "t", makes ~= 0 and makes or nil, nil, src, tonumber(many), item ~= 0 and item or nil, mats = reag }, LAZY)
			end
		elseif kind == "I" then
			local i, name = rest:match("^(%d+)=(.*)$")
			p.items[tonumber(i)] = name
		elseif kind == "D" or kind == "F" then  -- dungeons whose bosses share a recipe; the factions some sellers belong to
			local i, name, who = rest:match("^(%d+)|([^|]*)|?(%a?)$")
			i = tonumber(i)
			if i then (kind == "D" and p.halls or p.factions)[i] = name p.sides[i] = kind == "F" and who ~= "" and who or p.sides[i] end
		elseif kind == "M" then  -- what a quest that teaches a recipe asks you to bring
			local q, items = rest:match("^(%d+)|(.*)$")
			if q then p.asks[tonumber(q)] = pairsOf(items, ":") end
		elseif kind == "T" then  -- a tool, or (item 0) the place to stand at (x: no town has one, never the way to level)
			local item, name, also, how, who = rest:match("^(%d+)|([^|]*)|([^|]*)|([^|]*)|(.*)$")
			if item then
				p.tools[#p.tools + 1] = { tonumber(item), name, item .. "," .. also, "," .. who .. ",", tonumber(how:match("^m(%d+)")) }
				local price = tonumber(how:match("^v(%d+)"))
				if price then p.vendor[tonumber(item)] = price end
				if item == "0" and how == "x" then for spell in who:gmatch("%d+") do p.apart[tonumber(spell)] = name end end
			end
		elseif kind == "N" or kind == "O" then  -- people, and chests
			local i, name, who, map, x, y, inside, spot, when = rest:match("^(%d+)|([^|]*)|(%u)|([^|]*)|([^|]*)|([^|]*)|([^|]*)|?([^|]*)|?(.*)$")
			if i then (kind == "N" and p.npcs or p.chests)[tonumber(i)] = { name, who, tonumber(map), tonumber(x), tonumber(y), inside ~= "" and inside or nil, spot ~= "" and spot or nil, when ~= "" and when or nil } end
		elseif kind == "Q" then
			local i, title, giver, level, who, more = rest:match("^(%d+)|([^|]*)|([^|]*)|([^|]*)|(%u)|?(.*)$")
			if i then
				local from, first, name = more:match("^(%d+)|?(%d*)=?(.*)$")  -- (the level it wants of you, and the quest before it)
				p.quests[tonumber(i)] = { title, tonumber(giver) or giver ~= "" and giver or nil, tonumber(level), who, more == "feast", tonumber(from), tonumber(first), name }
			end
		elseif kind == "S" or kind == side then
			local from, to, spell, crafts = rest:match("^(%d+)|(%d+)|(%d+)|(%d+)$")
			local r = spell and p.recipes[tonumber(spell)]
			if r then
				crafts = tonumber(crafts)
				local mats = {}
				for _, m in ipairs(r[9]) do mats[#mats + 1] = { m[1], m[2] * crafts } end
				local last = p.steps[#p.steps]
				from, spell = tonumber(from), tonumber(spell)
				if last and last[3] == spell and last[2] == from and from % 75 ~= 0 then  -- one recipe goes on: one step
					last[2], last[5] = tonumber(to), last[5] + crafts
					for i, m in ipairs(mats) do last[6][i][2] = last[6][i][2] + m[2] end
				else p.steps[#p.steps + 1] = { from, tonumber(to), spell, r[1], crafts, mats } end
			end
		elseif kind == "K" then
			local to, what, ident, who = rest:match("^(%d+)|(%a)|(%d+)|(.*)$")
			local k = { kind = what == "b" and "book" or "quest", id = tonumber(ident) }
			for n in who:gmatch("%d+") do k[#k + 1] = tonumber(n) end
			p.elsewhere[tonumber(to)] = k
		elseif kind == "R" then
			for a, b, name, lv in rest:gmatch("(%d+),(%d+),([^;,]+),?(%d*)") do
				p.ranks[#p.ranks + 1] = { tonumber(a), tonumber(b), name, tonumber(lv) or 0 }
			end
		elseif kind == "V" then
			for i, price in rest:gmatch("(%d+):?(%d*)") do p.vendor[tonumber(i)] = tonumber(price) or 0 end
		elseif kind == "W" then
			for _, w in ipairs(pairsOf(rest, "=")) do p.weight[w[1]] = w[2] end
		end
	end
	return p
end

function P.plan(id)
	local p = NR.profs and NR.profs[id]
	if p and not p.steps then
		loadTrades()
		local text = p.data or (NR.profData and NR.profData[id])
		if not text then return nil end
		local data = P.parse(text)
		p.data = nil
		if NR.profData then NR.profData[id] = nil end
		for k, v in pairs(data) do p[k] = v end
		for _, t in ipairs(p.tools) do if t[1] > 0 and not p.items[t[1]] then p.items[t[1]] = t[2] end end
	end
	return p
end

-- ---- where things come from
function P.placeName(map)
	local info = map and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(map)
	return info and info.name or NR.gathering and map and NR.gathering.zoneName(map) or nil
end
local function myFaction() return (UnitFactionGroup and UnitFactionGroup("player") or ""):sub(1, 1) end
local function ours(who) return who == nil or who == "B" or who == myFaction() end
-- Somebody you can deal with: not of the other side, and not in its capital.
local THEIRS = { [1453] = "H", [1455] = "H", [1457] = "H", [1454] = "A", [1456] = "A", [1458] = "A" }
local function meets(s) return ours(s.side) and THEIRS[s.map or 0] ~= myFaction() end
P.meets = meets
-- Where someone stands: "in Ratchet", "north of The Crossroads", or "in The Barrens" where the ground has no name.
-- `s` has place (zone, city or dungeon) and spot (what the game writes over the minimap).
function P.inPlace(s, long)
	local at = s.spot
	if not at or at == s.place or s.inside or not long and s.map and s.map >= 1453 and s.map <= 1458 then return "in " .. (s.place or "?") end  -- (a capital goes by its own name)
	return (at:find("^%l") and at or "in " .. at) .. (long and s.place and ", " .. s.place or "")
end
local function yards(map, x, y)
	local T = NR.travel
	if not (T and T.where and T.world and map and x) then return end
	local m, px, py = T.where()
	if not m then return end
	local c1, ax, ay = T.world(m, px, py)
	local c2, bx, by = T.world(map, x, y)
	if c1 and c1 == c2 then return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) end
end
P.yards = yards
-- someone of a plan, as a spot the arrow can lead to
local function spot(plan, npc, chest)
	local n = (chest and plan.chests or plan.npcs)[npc]
	if not n then return end
	return { npc = npc, name = n[1], map = n[3], x = n[4], y = n[5], place = n[6] or P.placeName(n[3]), spot = n[7], inside = n[6], side = n[2], when = n[8] }
end

-- the nearest trainer of a craft who teaches as far as `need`
local function trainer(id, need)
	local t = NR.shop and NR.shop.nearest and NR.shop.nearest(id, need)
	return t and { npc = t[1], name = t[2], map = t[4], x = t[5], y = t[6], place = t[8] or P.placeName(t[4]), inside = t[8], spot = t[9] }
end

-- How far a trainer has to teach for a recipe learned at `at`: as seen in a trainer's window, else by its rank.
local function topFor(at, from)
	local seen = from and from:match("^t%d*:(%d+)")
	return seen and tonumber(seen) or at <= 75 and 75 or at <= 150 and 150 or at <= 225 and 225 or 300
end

-- Somebody not simply there: a holiday's seller, a ghost. (Who walks between two towns is.)
function P.late(s) return s.when and not s.when:find("^Walks") and true or nil end
-- Everywhere your side can have a recipe, the easiest first, each { kind, name, place, map, x, y, ... }: "start", "trainer"
-- (cost; `only` these people), "vendor" (few: it sells out), "quest" (quest, level), "drop" (chance), "dungeon" (names of bosses),
-- "chest", "world" (low, high: mobs of these levels), "unknown". `when`: only there sometimes. out.standing = { faction, how well it must know you }.
local TURNS = { "Goblin engineers", "Gnomish engineers", "Dragonscale leatherworkers", "Elemental leatherworkers", "Tribal leatherworkers", "Armorsmiths", "Weaponsmiths" }
local ORDERED = { "vendor", "trainer" }
local TRADERS = { A = "Azeroth Commerce Authority", H = "Durotar Supply and Logistics" }  -- (2586 and 2587: each side has its own)
local KNOWN = { [3000] = "Friendly", [9000] = "Honored", [21000] = "Revered", [42000] = "Exalted" }
function P.sources(id, r)
	local plan, out = P.plan(id), {}
	local foe, only, theirs = myFaction() == "A" and "H" or "A"
	local few = r[10]:match("^l$") or r[10]:match(";l$")
	for token in r[10]:gmatch("[^;]+") do
		local k, a, b = token:match("^(%l)(%d*):?([%d%.]*)$")
		a, b = tonumber(a), tonumber(b)
		if k == "a" then
			out[#out + 1] = { kind = "start" }
		elseif k == "t" then
			local t = trainer(id, topFor(r[2], r[10])) or {}
			t.kind, t.cost, out[#out + 1] = "trainer", a, t
		elseif k == "v" then
			local s = spot(plan, a)
			if s and meets(s) then s.kind, s.few = "vendor", few and true or nil out[#out + 1] = s
			elseif s then theirs = s.side ~= "B" and s.side or foe end
		elseif k == "q" then
			local q = plan.quests[a]
			if q and ours(q[4]) then
				local s = q[2] and (tonumber(q[2]) and spot(plan, q[2]) or spot(plan, tonumber((tostring(q[2]):match("%d+"))), true)) or {}
				s.kind, s.quest, s.title, s.level, s.feast, s.from, s.after, s.afterName = "quest", a, q[1], q[3], q[5] or nil, q[6], q[7], q[8]
				out[#out + 1] = s
			elseif q then theirs = q[4] end
		elseif k == "d" then
			local s = spot(plan, a)
			if s and s.side ~= "B" and ours(s.side) then theirs = foe  -- (nobody can fight their own)
			elseif s then s.kind, s.chance = "drop", b out[#out + 1] = s end
		elseif k == "s" then
			local s = spot(plan, a)
			if s and meets(s) then s.kind, s.only = "trainer", TURNS[b] out[#out + 1] = s
			elseif s then theirs = s.side ~= "B" and s.side or foe end
		elseif k == "p" then for _, s in ipairs(out) do if s.kind == "trainer" then s.cost = a end end
		elseif k == "i" then
			local names = plan.halls[a]
			if names then
				local one, rest = names:match("^([^/]+)"), select(2, names:gsub("/", ""))
				out[#out + 1] = { kind = "dungeon", names = names:gsub("/", ", ") .. "", first = one, more = rest }
			end
		elseif k == "c" then
			local s = spot(plan, a, true)
			if s then s.kind, s.side = "chest", nil out[#out + 1] = s end
		elseif k == "w" then out[#out + 1] = { kind = "world", low = a, high = b }
		elseif k == "z" then only = TURNS[a]
		elseif k == "r" then
			if a == 2586 or a == 2587 then out.standing = { TRADERS[myFaction()], KNOWN[b] }
			elseif not plan.sides[a] or ours(plan.sides[a]) then out.standing = { plan.factions[a], KNOWN[b] } end
		elseif k == "x" then out[#out + 1] = { kind = "unknown" } end
	end
	-- the least trip goes first (a new smith in Stormwind was sent to Booty Bay)
	local trip = NR.shop and NR.shop.trip
	for _, kind in ipairs(ORDERED) do
		local some, at = {}, {}
		for i, s in ipairs(out) do
			if s.kind == kind then
				some[#some + 1], at[#at + 1] = s, i
				s.far = (trip and trip(s.map, s.x, s.y, s.inside) or yards(s.map, s.x, s.y) or 1e6) + i / 100 + (P.late(s) and 1e7 or 0)
			end
		end
		if #some > 1 then
			table.sort(some, function(a, b) return a.far < b.far end)
			for i, s in ipairs(some) do out[at[i]] = s end
		end
	end
	if #out == 0 and theirs then out[1] = { kind = "theirs", side = theirs } end
	if only then for _, s in ipairs(out) do s.only = s.only or only end end
	return out
end

-- Fishing has no plan here, but its last two ranks are the same kind of errand.
local FISHING_RANKS = {
	[225] = { kind = "book", id = 16083, { name = "Old Man Heming", map = 1434, x = 27.4, y = 77.1, spot = "Booty Bay" } },
	[300] = { kind = "quest", id = 6607, title = "Nat Pagle, Angler Extreme", { name = "Nat Pagle", map = 1445, x = 58.6, y = 60.0 } },
}
local BOOKS = { [16072] = "Expert Cookbook", [16084] = "Expert First Aid - Under Wraps", [16083] = "Expert Fishing - The Bass and You" }
local QUESTS = { [185] = "Clamlette Surprise", [129] = "Triage" }

-- Who can take you to your next rank, or nil: { rank "Expert", to, from, level you must be, kind "trainer" | "book" | "quest",
-- name, place, map, x, y, title of the book or quest }.
function P.teacher(id, rank, max)
	local plan = NR.profs[id] and P.plan(id)
	for _, r in ipairs(plan and plan.ranks or RANKS) do
		if r[2] > (max or 0) then
			local out = { rank = r[3], from = r[1], to = r[2], level = r[4] or 0, ready = (rank or 0) >= r[1], kind = "trainer" }
			local k = plan and plan.elsewhere[r[2]] or id == 356 and FISHING_RANKS[r[2]] or nil
			local at
			if k then
				out.kind, out.item = k.kind, k.kind == "book" and k.id or nil
				out.title = k.title or k.kind == "book" and BOOKS[k.id] or QUESTS[id]
				if k.kind == "quest" then out.level, out.quest = 35, k.id end
				for _, who in ipairs(k) do
					local s = type(who) == "table" and who or spot(plan, who)
					if s and ours(s.side) then at = s break end
				end
			else
				at = trainer(id, r[2])
			end
			for _, k in ipairs(at and { "npc", "name", "map", "x", "y", "place", "spot", "inside" } or {}) do out[k] = at[k] end
			if at then out.place = at.place or P.placeName(at.map) end
			return out
		end
	end
end

-- ---- what you know
local function store(k)
	NakisRoadChar = NakisRoadChar or {}
	k = k or "recipes"
	NakisRoadChar[k] = NakisRoadChar[k] or {}
	return NakisRoadChar[k]
end

-- Spells the scan saw, by profession: { [skill line] = { [spell] = true } }.
function P.knownList(id)
	local all = NakisRoadChar and NakisRoadChar.recipes
	return all and all[id]
end

function P.known(id, spell)
	local list = P.knownList(id)
	if list and list[spell] then return true end
	local plan = NR.profs[id]
	local r = plan and plan.recipes and plan.recipes[spell]
	if r and r[10] == "a" then return true end  -- everyone starts with it
	if C_SpellBook and C_SpellBook.IsSpellKnown or IsPlayerSpell then return NR.knows(spell) end
	return not list  -- no way to tell and no scan yet: assume yes rather than nag
end

-- Which plan a list of recipe names and spells belongs to.
local function matchPlan(spells, names, lineName)
	local best, bestN
	for id, p in pairs(NR.profs or {}) do
		if lineName and p.name == lineName then return id end
	end
	for id in pairs(professions()) do
		local p = NR.profs and NR.profs[id] and P.plan(id)
		if p then
			local n = 0
			for spell in pairs(spells) do if p.recipes[spell] then n = n + 1 end end
			for name in pairs(names) do
				for _, r in pairs(p.recipes) do if r[1] == name then n = n + 1 break end end
			end
			if n > 0 and (not bestN or n > bestN) then best, bestN = id, n end
		end
	end
	return best
end

-- Reads your open trade skill (or craft) window. Only what it says you have not learned is taken back (a filter leaves things out).
local function yes(fn) return fn and fn() or false end
function P.scan()
	local spells, names, lineName, not_ = {}, {}, nil, {}
	local T = C_TradeSkillUI
	if T and (yes(T.IsTradeSkillLinked) or yes(T.IsTradeSkillGuild)) then return end
	local all = T and (T.GetAllRecipeIDs or T.GetFilteredRecipeIDs)
	if all and T.GetRecipeInfo then
		for _, rid in ipairs(all() or {}) do
			local info = T.GetRecipeInfo(rid)
			if info and info.learned ~= false then
				spells[rid] = true
				if info.name then names[info.name] = true end
			elseif info then not_[rid] = true end
		end
		if T.GetBaseProfessionInfo then
			local ok, info = pcall(T.GetBaseProfessionInfo)
			lineName = ok and info and info.professionName or nil
		end
	end
	if lineName == "UNKNOWN" then lineName = nil end
	if not next(spells) and not next(names) then return end
	local id = matchPlan(spells, names, lineName)
	if not id then return end
	local plan = P.plan(id)
	local list = store()[id] or {}
	store()[id] = list
	for spell in pairs(spells) do list[spell] = true end
	for spell in pairs(not_) do list[spell] = nil end
	if next(names) then
		for spell, r in pairs(plan.recipes) do
			if names[r[1]] and not not_[spell] then list[spell] = true end
		end
	end
	return id
end

-- ---- picking a recipe
local function chance(r, s)
	local yellow, grey = r[4], r[6]
	if s < yellow then return 1 end
	if s >= grey or grey <= yellow then return 0 end
	return (grey - s) / (grey - yellow)
end

function P.icon(item)
	if not item then return nil end
	local I = C_Item
	return (I and I.GetItemIconByID and I.GetItemIconByID(item)) or (GetItemIcon and GetItemIcon(item)) or nil
end

-- What one costs, by the prices of the Farming page, or nil.
function P.price(item, ask)
	for _, p in pairs(NR.profs or {}) do  -- a vendor's own price, never what somebody asks for a vial
		local at = p.vendor and p.vendor[item]
		if at and at > 0 then return at end
	end
	local F = NR.farm
	local v = F and F.price and F.price(item, true, ask)
	if v and v > 0 then return v end
end

local function sellValue(item)
	-- (after the auction house's cut; one freak or old listing counts for nothing)
	return NR.farm and NR.farm.worth and (NR.farm.worth(item, NR.farm.mats)) or nil
end

-- Crafts it takes from `rank` to `to`, and a few to spare for bad luck (none while every one gives a point).
function P.crafts(r, rank, to)
	local n, v = 0, 0
	for s = rank, to - 1 do
		local c = math.max(chance(r, s), 0.01)
		n, v = n + 1 / c, v + (1 - c) / (c * c)
	end
	n = math.max(1, math.ceil(n - 1e-9))
	return n, math.ceil(math.min(1.2 * math.sqrt(v), n * 0.35, 5) - 1e-9)
end

-- What only enemies have, and from what level on (a test holds it against ProfParts.lua).
P.FROM = {[2319]=18,[4233]=18,[4305]=26,[4306]=26,[4234]=28,[4236]=28,[4337]=36,[10285]=36,[4304]=38,[8172]=38,[4338]=42,[4339]=42,[7077]=45,[14227]=45,[8170]=48,[12810]=48,[15407]=48,[7078]=51,[14047]=51,[14048]=51,[14256]=51,[7076]=55,[7082]=55,[12803]=55,[12804]=55,[12808]=55}
local function level() return UnitLevel and UnitLevel("player") or 60 end

-- One candidate: what a point costs in gathering and (every price known) in money. No tables: this runs a lot.
-- `blind`: with empty bags. Last: a point with nothing in hand, one bit of gathering in money, whether enemies too high for you
-- have some (each level makes it worse. 180 Runecloth at level 43), how rare the rarest missing part is,
-- and what the rare ones among them cost.
local RARE, DEAREST = 5, 40
local function cost(plan, r, rank, to, blind)
	local crafts, pts = P.crafts(r, rank, to), math.max(1, to - rank)
	local gather, ready, money, lack, all, far, rare, luck = 0, true, 0, false, 0, false, 0, 0
	for _, m in ipairs(r[9]) do
		local item, per = m[1], m[2]
		local need, bags, got = per * crafts, 0, 0
		if not blind then bags, got = owned(item) end
		local each = plan.vendor[item] and 0.15 or (plan.weight and plan.weight[item]) or 1
		all = all + need * each
		if bags < need then ready = false end
		if got < need then
			local over = math.max(0, (P.FROM[item] or 0) - level() - 3)
			local more = (need - got) * each * (1 + over + math.max(0, over - 6) ^ 2)  -- (ten levels above you: as good as never)
			lack, far, gather, rare, luck = true, far or over > 0, gather + more, math.max(rare, each), luck + (each >= RARE and (need - got) * each or 0)
		end
		if money then
			local p = P.price(item, NR.farm and NR.farm.mats)  -- (the card asks this at login: never the whole price book)
			money = p and (money + p * per * crafts) or nil
		end
	end
	local bit = money and money / all
	if money then
		local value = r[8] and sellValue(r[8])
		money = value and (money - value * crafts) or nil
	end
	return crafts, gather / pts, ready, money and money / pts, lack, all / pts, bit, far, rare, luck / pts
end

-- The one that won, with its counters (`to` is `rank`: a single one, to keep). While something is missing the few to spare are on
-- the list too: nobody likes a second trip. (Of a dear one, two.)
local function weigh(plan, spell, r, rank, to)
	local crafts, gather, ready, money, lack, all = cost(plan, r, rank, to)
	local shop = crafts + (lack and math.floor(math.min(select(2, P.crafts(r, rank, to)), math.max(2, 60 * crafts / all / (to - rank)))) or 0)
	local mats = {}
	for _, m in ipairs(r[9]) do
		local item, need = m[1], m[2] * shop
		local bags, got = owned(item)
		mats[#mats + 1] = { item = item, name = plan.items[item] or ("item " .. item), have = math.min(got, need), need = need,
			short = got < need, vendor = plan.vendor[item] and true or nil, bank = math.max(0, math.min(got, need) - bags) }
	end
	return { spell = spell, r = r, to = to, crafts = crafts, spare = shop > crafts, mats = mats, ready = ready, gather = gather, money = money }
end

local function coins(c)
	c = math.floor(math.abs(c) + 0.5)
	local g, s, k = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
	if g > 0 then return ("%dg%02ds"):format(g, s) end
	if s > 0 then return ("%ds%02dc"):format(s, k) end
	return k .. "c"
end

-- What you can only make once a day or less: never the way to level.
local function onCooldown(name)
	return name:find("^Transmute") ~= nil or name == "Mooncloth"
end
P.onCooldown = onCooldown

-- The recipe to work on at `rank` in checkpoint `c`: any you know that is orange or yellow. With prices the cheapest point wins;
-- without, the least gathering, counting your bags. nil when nothing you know fits or it takes far more than learning the plan's
-- own (1,440 feathers). What you are making (`on`, up to `till`) goes on, unless another is a good deal cheaper.
local LAST = 2
local TRIP = { t = 40, s = 40, v = 80, q = 150 }  -- what learning it is worth, as gathering
local G, M = {}, {}  -- (the best by gathering, and by money)
local function best(t, v, less, spell, to, ready)
	v = less and v - less or v
	if not t.v or v < t.v or v == t.v and spell < t.spell then t.v, t.spell, t.to, t.ready = v, spell, to, ready end
end
-- Without prices nobody is sent after silver or gems for what the plan's own recipe does without, and never after an
-- Arcanite Bar, two days' wait each (seven Arcanite keys for five points).
local function offer(plan, spell, rank, to, blind, main, on)
	local _, gather, ready, money, _, all, bit, far, rare, luck = cost(plan, plan.recipes[spell], rank, to, blind)
	if spell ~= main and spell ~= on and not money then
		if rare >= DEAREST then return end
		gather = gather + luck
	end
	local stay = spell == on and 0.3 * all + math.max(0, all - gather) + 2e-6  -- (what you got for it is paid for)
	G.n, G.easy, G.priced = G.n + 1, G.easy or not far, G.priced and money
	best(G, gather, stay or spell == main and gather / 20 + 1e-6, spell, to, ready)
	if money then best(M, money, stay and (ready and 1e6 or bit * stay) or spell == main and math.abs(money) / 20 + 1e-6, spell, to, ready) end
end
local function choose(id, plan, c, rank, on, till, blind)
	local main = c[3]
	local mr = plan.recipes[main]
	-- (the plan's own wins a tie; after that, the lower spell id)
	G.v, M.v, G.n, G.priced, G.easy = nil, nil, 0, true, false
	local worth = math.min(c[2], rank + 10)  -- (another only for ten points, or all that is left)
	local knows = mr and (blind and main == on or P.known(id, main))
	if knows then offer(plan, main, rank, main == on and till or c[2], blind, main, on) end
	local r = on ~= main and plan.recipes[on]
	if r and (blind or P.known(id, on)) and rank < r[5] then offer(plan, on, rank, till or math.min(c[2], r[5]), blind, main, on) end
	-- every other you know: from the scan, else what the game says (First Aid: bandages, never a potion)
	local list = P.knownList(id)
	if G.n == 0 or c[2] - rank > LAST then
		for pass = 1, 2 do
			for spell, r in pairs(plan.recipes) do
				if spell ~= main and spell ~= on and not plan.apart[spell] and not onCooldown(r[1]) and (id ~= 129 or r[1]:find("Bandage", 1, true)) and rank >= r[2] and rank < r[5] and (r[5] - rank > LAST or r[5] >= c[2]) and (r[5] >= worth) == (pass == 1) and (list and list[spell] or not list and P.known(id, spell)) then
					offer(plan, spell, rank, math.min(c[2], r[5]), blind, main, on)
				end
			end
			if G.easy then break end  -- (the short ones only where nothing else will do)
		end
	end
	if G.n == 0 then return end
	local priced = G.priced
	local w = priced and M or G
	local spell, to = w.spell, w.to
	local trip = not knows and mr and mr[2] <= rank and not w.ready and TRIP[mr[10]:sub(1, 1)]
	if trip then  -- (money against money, gathering against gathering)
		local upto = math.min(to, c[2])
		local _, less, _, asks, _, _, bit = cost(plan, mr, rank, c[2], blind)
		local _, takes, _, pays = cost(plan, plan.recipes[spell], rank, upto, blind)
		if priced and asks and pays then takes, less, trip = pays, asks, trip * bit end
		-- (one that dries up before then saves no walk, and one you carry takes none)
		local own = upto < c[2] or P.recipeHeld(id, main) == "bag"
		if not (priced and pays and pays <= 0) and takes > less + (own and 0 or math.abs(less) + trip / (c[2] - rank)) then return end
	end
	return spell, to, priced
end

-- How far the same recipe goes on, for one round of shopping, within the rank you have.
local function reach(id, plan, spell, to, max)
	for _, c in ipairs(plan.steps) do
		if c[1] <= to and c[2] > to and (to % 75 ~= 0 or to < (max or 0)) then
			local s, on = spell, c[2]
			if c[3] ~= spell or c[1] ~= to then s, on = choose(id, plan, c, to, spell, nil, true) end
			if s ~= spell or on <= to then break end
			to = on
		end
	end
	return to
end

local function filled(plan, spell, rank, to) return select(3, cost(plan, plan.recipes[spell], rank, to)) end
-- `making`: the recipe and how far it goes. Below zero you were sent to learn it or make a tool for it, and it stays (over
-- the sea for a recipe, then told to go on with the old one). Returns the pick and why it won, or nil: learn the plan's own.
function P.pick(id, plan, c, rank, max)
	local main, at = c[3], store("making")[id] or 0
	local sent, on, till = at < 0, math.floor(math.abs(at) / 1000), math.abs(at) % 1000
	-- (a point or two left and nothing for it in your bags: on)
	if till <= rank or not plan.recipes[on] or till % 75 ~= 0 and till - rank <= LAST and not filled(plan, on, rank, till) then sent, on, till = nil, nil, nil end
	local spell, to, priced = on, till, nil
	if not (sent and P.known(id, on)) then
		spell, to, priced = choose(id, plan, c, rank, on, till)
		if not spell or sent and on == main and not filled(plan, spell, rank, to) then return end
		if spell ~= on then to, sent = reach(id, plan, spell, to, max), false end
	end
	local best = weigh(plan, spell, plan.recipes[spell], rank, to)
	local why
	priced = priced and best.money
	if spell ~= main then
		local knows, sure = P.known(id, main), rank < best.r[4]
		why = ("%s until %d"):format(sure and "sure points" or "points", best.r[sure and 4 or 5])
		why = not knows and "you know it, " .. why .. ": no trainer trip" or why .. (priced and best.money < 0 and (", earns about %s a point"):format(coins(best.money))
			or priced and ", cheapest you know" or best.gather == 0 and ", all in your bags" or ", less to gather")
	elseif priced and best.money < 0 then
		why = ("earns about %s a point"):format(coins(best.money))
	end
	return best, why, (sent and -1 or 1) * (spell * 1000 + to)  -- (written down by who acts on it: the page asks "what if" too)
end

-- How to get the recipe a step wants.
local HELD = { bag = "you carry the recipe, use it", bank = "the recipe is in your bank" }
local FIND = { drop = 1, world = 1, dungeon = 1, chest = 1 }
function P.learnLine(id, plan, rank, spell)
	local r = plan.recipes[spell]
	local s, held = P.sources(id, r)[1] or {}, P.recipeHeld(id, spell)
	return ("%s %d: "):format(plan.name, rank) .. (held and ("learn %s, %s"):format(r[1], HELD[held])
		or s.kind == "vendor" and ("buy the recipe for %s from %s %s"):format(r[1], s.name, P.inPlace(s, true))
		or s.kind == "quest" and ("%s comes from the quest %s%s"):format(r[1], s.title, s.name and (", " .. s.name .. " " .. P.inPlace(s, true)) or "")
		or FIND[s.kind] and ("the recipe for %s is a rare find: try the auction house"):format(r[1])
		or ("learn %s at your trainer%s"):format(r[1], nearestTrainer(id, topFor(r[2], r[10]))))
end

-- The step to work on. A point or two before its end the next begins (nobody shops for a single point), but not across a new rank.
local function stepFor(id, plan, i, rank, max)
	local c, nx = plan.steps[i], plan.steps[i + 1]
	if not nx or rank < c[1] or c[2] - rank > LAST or c[2] % 75 == 0 and c[2] >= (max or 0) or plan.recipes[nx[3]][2] > rank then return c end
	if nx[3] == c[3] or P.known(id, nx[3]) or not P.known(id, c[3]) then return { c[1], nx[2], nx[3], nx[4], nx[5], nx[6] } end
	return c
end

-- The tools you miss: a line for each, the recipe of the first you make yourself, where to stand.
local function toolFor(plan, spell, rank)
	local mats, recipe, at = {}, nil, nil
	for _, t in ipairs(plan.tools) do
		if t[4] == ",*," or t[4]:find("," .. spell .. ",", 1, true) then
			local bags, got = 0, 0
			for item in t[3]:gmatch("%d+") do local a, b = owned(tonumber(item)) bags, got = bags + a, got + b end
			if t[1] == 0 then at = t[2]
			elseif bags == 0 then
				got = got > 0 and 1 or 0
				local make = got == 0 and t[5] ~= spell and plan.recipes[t[5]]
				if make and make[2] <= rank then recipe = recipe or t[5]
				else mats[#mats + 1] = { item = t[1], name = t[2], have = got, need = 1, short = got == 0, vendor = plan.vendor[t[1]] and true or nil, bank = got, tool = true } end
			end
		end
	end
	return mats, recipe, at
end

-- Is it cheaper bought than made from its parts? One rule for the shopping list, the card and what to learn first.
function P.cheaper(item, r)
	local at, sum = P.price(item), 0
	if not at then return false end
	for _, m in ipairs(r[9]) do
		local each = P.price(m[1])
		if not each then return false end
		sum = sum + each * m[2]
	end
	return at * math.max(1, r[11] or 1) < sum
end
-- A part you would make yourself, still missing, whose recipe a trainer has and nobody has told you to learn ("Make 68
-- Bolt of Mageweave", and no such bolt in the window): its spell, or nil. Not one that comes cheaper bought.
P.SKINNED = { [2319] = true, [4234] = true, [4304] = true, [8170] = true }  -- leather comes off a beast: nobody makes it from scraps by the hundred
local function partToLearn(id, plan, mats, rank, deep)
	for _, m in ipairs(mats) do
		local item, need = m.item or m[1], m.need or m[2]
		local _, got = owned(item)
		if not m.tool and got < need and not plan.vendor[item] and not P.SKINNED[item] then
			local at, known
			for spell, r in pairs(plan.recipes) do
				if r[8] == item and r[2] <= rank and not plan.apart[spell] and not onCooldown(r[1]) then
					if P.known(id, spell) then known = spell
					elseif r[7] and (not at or r[2] < plan.recipes[at][2]) then at = spell end
				end
			end
			local r = plan.recipes[known or at]
			if r and not P.cheaper(item, r) then
				if not known then return at end
				local of = {}
				for k, x in ipairs(deep and {} or r[9]) do of[k] = { x[1], x[2] * math.ceil((need - got) / math.max(1, r[11] or 1)) } end
				local more = partToLearn(id, plan, of, rank, true)
				if more then return more end
			end
		end
	end
end

-- Training goes first where your skill stops, not before: one rule for page and card, crafts and gathering.
function P.trainFirst(rank, max)
	return rank and max and max > 0 and max < 300 and rank >= max or false
end

-- What to say about one profession, or nil: the coloured text, its kind, the same as plain parts.
local function statusOf(id, rank, max, herb)
	if NR.gather and NR.gather[id] and not (NR.profs and NR.profs[id]) then
		if not NR.gathering then return end
		return NR.gathering.status(id, rank, max)
	end
	local plan = P.plan(id)
	if not plan or not rank or rank >= 300 then return end
	if P.trainFirst(rank, max) then
		local text, kind = trainLine(plan.name, rank, max, plan.ranks, id)
		if text then return text, kind, { kind = kind, prof = plan.name, rank = rank, text = plainOf(text) } end
	end
	P.wanted = P.wanted or {}
	for i, c in ipairs(plan.steps) do
		if c[2] > rank then
			c = stepFor(id, plan, i, rank, max)
			local k, why, keep = P.pick(id, plan, c, rank, max)
			local spell = k and k.spell or c[3]
			local r = plan.recipes[spell]
			local tools, rod, at = toolFor(plan, spell, rank)
			local making, needs = store("making"), nil
			if not k then
				needs = rod and not P.known(id, rod) and rod or nil
				rod, k = nil, weigh(plan, spell, r, rank, reach(id, plan, spell, c[2], max))
				if P.knownList(id) then making[id] = -(spell * 1000 + k.to) end
			else making[id] = rod and -math.abs(keep) or keep end
			if rod then  -- one you make yourself, before anything that needs it
				why, spell, r = ("%s needs it"):format(r[1]), rod, plan.recipes[rod]
				tools, k, at = toolFor(plan, rod, rank)
				k = weigh(plan, rod, r, rank, rank)
			end
			for n, tool in ipairs(tools) do table.insert(k.mats, n, tool) k.ready = false end
			local name, upto = r[1], k.to
			local info = { id = id, r = r, prof = plan.name, rank = rank, to = upto, recipe = name, spell = spell, crafts = k.crafts,
				why = why, mats = k.mats, step = c, spare = k.spare, at = at, tool = rod and why }
			if not P.known(id, spell) then
				local plain = P.learnLine(id, plan, rank, spell)
				if not P.knownList(id) and r[7] then plain = plain .. (" (open your %s window once so I can see what you know)"):format(plan.name) end
				info.kind, info.held, info.text, info.needs = "learn", P.recipeHeld(id, spell), plain, needs  -- (needs: and then this rod)
				return "|cffffcc00" .. plain .. "|r", "learn", info
			end
			local part = not k.ready and P.knownList(id) and partToLearn(id, plan, k.mats, rank)
			if part then
				local plain = ("%s, %s needs it"):format(P.learnLine(id, plan, rank, part), name)
				info.kind, info.part, info.held, info.text = "learn", part, P.recipeHeld(id, part), plain
				for _, m in ipairs(k.mats) do if m.short then P.wanted[m.item] = true end end
				return "|cffffcc00" .. plain .. "|r", "learn", info
			end
			local tag = why and (" (" .. why .. ")") or ""
			local span = ("%s %d%s"):format(plan.name, rank, upto > rank and " to " .. upto or "")  -- (one thing to keep: no "1 to 1")
			for _, m in ipairs(k.mats) do if m.short then P.wanted[m.item] = true end end
			if k.ready then
				local plain = ("%s: make %s%d %s now%s"):format(span, k.crafts > upto - rank and "about " or "", k.crafts, name, tag)
				info.kind, info.text = "craft", plain
				return "|cff40c040" .. plain .. "|r", "craft", info
			end
			local parts = {}
			for _, m in ipairs(k.mats) do
				local colour = not m.short and "|cff40c040" or (m.vendor and "|cffaaaaaa" or "|cffffffff")
				if m.short and herb and (P.HERB_SKILL[m.item] or 0) > herb then colour = "|cffff7f40" end
				local bank = m.bank > 0 and (" (%d in bank)"):format(m.bank) or ""
				parts[#parts + 1] = ("%s%s %d/%d%s|r"):format(colour, m.name, m.have, m.need, bank)
			end
			info.kind = "gather"
			local text = ("%s, %s%s: %s"):format(span, name, why and ("|cff9fd0ff" .. tag .. "|r") or "", table.concat(parts, ", "))
			info.text = plainOf(text)
			return text, "gather", info
		end
	end
end

function P.status(id, ...)
	held = P.held and P.held[id]
	local text, kind, info = statusOf(id, ...)
	held = nil
	return text, kind, info
end

-- Two crafts that want the same cloth: first the one you shopped for, whose parts just came (a look at the other page takes nothing
-- back), then the one whose page you had open last, what you have so far for it too (the seven threads bought for the boots
-- went to the tailor, and the page asked for them again), then what is ready, main ones first; the next counts what is left.
-- P.held[skill line] = { [item] = n, by = whose, name = of what }.
local was, looked = {}, nil
function P.look(id)
	if looked == id then return end
	looked = id
	P.update()
end
local function share(all, ids, infos)
	local taken, whose, again, came = {}, {}, {}, nil
	if not all[looked or 0] then looked = nil end
	local open = (infos[looked or 0] or {}).kind == "gather"
	for _, id in ipairs(ids) do
		local kind = infos[id] and infos[id].kind
		if kind == "craft" and was[id] == "gather" and not open and (not came or id == looked or came ~= looked and SECOND[came]) then came = id end
		was[id] = kind
	end
	local first = infos[NakisRoadChar.first or 0]
	if not first or first.kind ~= "craft" then NakisRoadChar.first = came end
	first = NakisRoadChar.first
	for pass = 0, 4 do
		for _, id in ipairs(ids) do
			local i = infos[id]
			local ready = i and i.kind == "craft"
			if i and i.mats and pass == (ready and id == first and 0 or id == looked and 1 or not ready and 4 or SECOND[id] and 3 or 2) then
				local left
				for _, m in ipairs(i.mats) do
					if taken[m.item] and (pass == 4 or NR.itemCount(m.item) - taken[m.item] < m.need) then left = m end
				end
				if left then
					again[id] = { by = whose[left.item], name = left.name }
					for item, n in pairs(taken) do again[id][item] = n end
				elseif ready or id == looked and i.kind == "gather" then
					for _, m in ipairs(i.mats) do
						local n = math.min(m.need, NR.itemCount(m.item))
						if n > 0 then taken[m.item], whose[m.item] = (taken[m.item] or 0) + n, all[id].name end
					end
				end
			end
		end
	end
	P.held = next(again) and again or nil
	return again
end

-- A craft dropped and taken up again begins with what everyone starts with.
local seen = {}
local function takenUp(all)
	local left = store("dropped")
	for id, rank in pairs(seen) do if not all[id] or all[id].planned then left[id], seen[id] = rank, nil end end
	for id, p in pairs(all) do
		if not p.planned then
			if left[id] and p.rank < left[id] and p.max <= 75 and NR.profs[id] then store()[id] = {} end
			left[id], seen[id] = nil, p.rank
		end
	end
end

local mark  -- the watched counts as one number, as of the last full look
function P.update()
	local texts, lines = {}, {}
	local all = professions()
	takenUp(all)
	local herb = all[P.HERB]
	if herb and herb.planned then herb = nil end
	P.wanted, P.held = nil, nil
	for k in pairs(watching) do watching[k] = nil end
	watched = 0
	local ids = {}
	for id, p in pairs(all) do if id ~= P.HERB or p.planned then ids[#ids + 1] = id end end
	table.sort(ids, function(a, b) return tostring(all[a].name) < tostring(all[b].name) end)
	local said, infos = {}, {}
	local function look(id)
		local p = all[id]
		if p.planned then
			local t = P.teacher(id, 1, 0)
			local plain = ("Learn %s%s"):format(p.name, t and t.name and (" from %s %s"):format(t.name, P.inPlace(t)) or " at a trainer")
			said[id], infos[id] = "|cffffcc00" .. plain .. "|r", { kind = "start", prof = p.name, rank = 0, text = plain }
		else
			local _
			said[id], _, infos[id] = P.status(id, p.rank, p.max, herb and herb.rank)
		end
	end
	for _, id in ipairs(ids) do look(id) end
	for id in pairs(share(all, ids, infos)) do look(id) end
	for _, id in ipairs(ids) do
		if said[id] then texts[#texts + 1] = said[id] lines[#lines + 1] = infos[id] end
	end
	if herb then
		local text, kind, info = P.herbStatus(herb.rank, herb.max, P.wanted)
		if not text and NR.gathering then text, kind, info = NR.gathering.status(P.HERB, herb.rank, herb.max) end
		if text then
			texts[#texts + 1] = text
			lines[#lines + 1] = info or { kind = kind, prof = "Herbalism", rank = herb.rank, text = plainOf(text) }
		end
	end
	-- (while a line waits on a recipe, each pass looks again)
	mark = bagMark()
	for _, l in ipairs(lines) do if l.kind == "learn" then mark = nil end end
	P.lines = #lines > 0 and lines or nil
	P.text = #texts > 0 and table.concat(texts, "\n") or nil
	if P.text ~= P.shown then
		P.shown = P.text
		if NR.window and NR.window.draw then NR.window.draw() end
	end
end
P.update = NR.timed(P.update)

-- Every bag pass and redraw comes here: nothing is looked at again unless a count changed.
function P.glance()
	if mark and bagMark() == mark then return false end
	P.update()
	return true
end

NR.onBatch("bags", P.glance)
NR.noisy("SKILL_LINES_CHANGED", "skills")
NR.noisy("LEARNED_SPELL_IN_SKILL_LINE", "skills")
NR.noisy("CHAT_MSG_SKILL", "skills")
NR.noisy("AUCTION_HOUSE_CLOSED", "skills")  -- prices may have moved: weigh the recipes again
local word  -- (the page is drawn again when a craft's own numbers moved, not at a weapon's point)
NR.onBatch("skills", function()
	P.update()
	local now = 0
	for id, p in pairs(realProfessions()) do now = now + id * ((p.rank or 0) * 1000 + (p.max or 0) + 1) end
	if now ~= word then
		word = now
		if P.page then P.page() end
	end
end)
NR.on("PLAYER_LOGIN", function() C_Timer.After(1, P.update) end)

NR.guide.follow(function() P.glance() end)

-- The window is read when it opens or changes (it says so many times in a row: that is one batch). It has no cheap count,
-- so nothing tells a list that stayed the same from a new one.
local function scanned()
	pcall(P.scan)
	P.update()  -- even with no window to read: a recipe just learned changes the pick
end
P.windowRead = scanned  -- for the tests
-- a recipe learned: the game says which
local function learned(spell)
	for id in pairs(realProfessions()) do
		local list, plan = P.knownList(id), NR.profs[id] and P.plan(id)
		if list and plan and plan.recipes[spell] then list[spell] = true end
	end
end
NR.on("NEW_RECIPE_LEARNED", learned)
NR.on("LEARNED_SPELL_IN_SKILL_LINE", learned)
for _, e in ipairs({ "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE", "NEW_RECIPE_LEARNED" }) do
	NR.noisy(e, "tradeskill")
end
NR.onBatch("tradeskill", scanned)

-- A "train" or "learn" line names the nearest trainer: say it again when you cross to another continent.
NR.on("ZONE_CHANGED_NEW_AREA", function()
	for _, l in ipairs(P.lines or {}) do
		if l.kind == "train" or l.kind == "learn" then return P.update() end
	end
end)

-- ---- the card's one line
-- The most useful thing a profession asks of you now, or nil: { kind "train" | "craft" | "learn" | "gather", icon, text, note why or
-- where, urgent when points are being lost, spot and who for the arrow, page to open, tip a line for each other profession }.
local ORDER = { train = 1, craft = 2, learn = 3, gather = 4 }
local function placed(t) return P.inPlace(t) .. (t.inside and ", a dungeon" or "") end
local function who(kind) return (kind == "book" or kind == "vendor") and "the seller" or kind == "quest" and "the quest giver" or "the trainer" end
-- How much of a part goes into the other parts you still make for it (36 wool for the sheep, and 19 for their frames): the page
-- counts it, so the card does.
local function inside(id, mats, item, rank)
	local plan, n = P.plan(id), 0
	for _, m in ipairs(mats) do
		if m.short and not m.tool and not m.vendor and m.item ~= item and not P.SKINNED[m.item] then
			local how
			for spell, r in pairs(plan.recipes) do
				if r[8] == m.item and r[7] and r[2] <= rank and not plan.apart[spell] and (not how or r[2] < how[2]) and not onCooldown(r[1]) then how = r end
			end
			for _, x in ipairs(how and not P.cheaper(m.item, how) and how[9] or {}) do
				if x[1] == item then n = n + x[2] * math.ceil((m.need - m.have) / math.max(1, how[11] or 1)) end
			end
		end
	end
	return n
end
function P.cardLine()
	local best
	local all = professions()
	for id, p in pairs(all) do
		local t = p.planned and P.teacher(id, 1, 0) or P.trainFirst(p.rank, p.max) and P.teacher(id, p.rank, p.max)
		local young = t and not p.planned and t.level > level()
		if t then
			local l = { kind = "train", icon = p.icon, page = id, order = p.planned and 2.6 or young and 3.5 or 0, name = p.name }
			if young then  -- (too young for it: when, and no trip)
				l.text, l.note = ("Train %s %s at level %d"):format(t.rank, p.name, t.level), ("your skill stops at %d until then"):format(p.max)
			else
				l.urgent, l.who = not p.planned or nil, who(t.kind)
				l.text = p.planned and "Learn " .. p.name or (t.kind == "book" and "Get the %s %s book" or t.kind == "quest" and "Do the %s %s quest" or "Train %s %s"):format(t.rank, p.name)
				l.note = t.place and placed(t) or p.planned and "at a trainer" or nil
				l.spot = t.map and { false, t.name, false, t.map, t.x, t.y } or nil
			end
			if not best or l.order < best.order or l.order == best.order and l.name < best.name then best = l end
		end
	end
	for _, l in ipairs(P.lines or {}) do
		local order = l.spell and ORDER[l.kind]
		if order and (not best or order < best.order) then
			local id, r = l.id, l.part and P.plan(l.id).recipes[l.part] or l.r
			if all[id] then
				local name = r[1]:gsub("^Enchant ", "")  -- (as the page says it)
				best = { kind = l.kind, page = id, order = order, name = l.prof, icon = P.icon(r[8]) or all[id].icon }
				if l.kind == "craft" then
					best.text, best.note = ("Make %d %s"):format(l.crafts, name), ("all in your bags%s, %s"):format(l.at and ", stand at " .. l.at or "", l.tool and "to keep" or ("%s %d to %d"):format(l.prof, l.rank, l.to))
				elseif l.kind == "learn" and not P.knownList(id) then
					best.text, best.note = ("Open your %s window"):format(l.prof), "once, so I can see what you know"
				elseif l.kind == "learn" then
					local s = not l.held and P.sources(id, r)[1] or {}
					best.text = "Learn " .. name
					best.note = HELD[l.held or 0] or s.kind == "vendor" and "sold " .. P.inPlace(s) or s.kind == "quest" and s.place and "a quest " .. P.inPlace(s)
						or FIND[s.kind] and "try the auction house" or s.place and "trainer " .. P.inPlace(s) or "at your trainer"
					if s.map and s.x and s.name and not FIND[s.kind] then  -- someone to walk to: the arrow can lead there
						best.spot = { false, s.name, false, s.map, s.x, s.y }
						best.who = who(s.kind)
					end
				else
					local short
					for _, m in ipairs(l.mats or {}) do if m.short and not (short and m.vendor) then short = m end end
					local need, have_ = short and short.need, short and short.have
					local more = short and inside(id, l.mats, short.item, l.rank) or 0
					if more > 0 then need, have_ = need + more, math.min(need + more, select(2, owned(short.item, id))) end
					best.text = short and ("%s %d of %d"):format(short.name, have_, need) .. (short.bank > 0 and (", %d in your bank"):format(short.bank) or "")
						or "Get your materials from the bank"
					best.note = ("for %s, %s"):format(name, l.prof)
				end
			end
		end
	end
	for _, l in ipairs(P.lines or {}) do  -- the ore in your bags (Gathering.lua says it: say, note)
		local order = l.say and all[NR.gathering.MINING] and ORDER[l.kind]
		if order and (not best or order < best.order) then
			best = { kind = l.kind, page = NR.gathering.MINING, order = order, name = l.prof, icon = all[NR.gathering.MINING].icon, text = l.say, note = l.note }
		end
	end
	if not best then return end
	local tip = {}
	for _, l in ipairs(P.lines or {}) do if l.prof ~= P.nameOf(best.page) then tip[#tip + 1] = l.text end end
	best.tip = #tip > 0 and tip or nil
	return best
end
