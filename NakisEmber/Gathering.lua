-- Embertrace: the gathering professions. They level as you use them, so there is no list of recipes: the card gets one quiet
-- line when it is worth saying (train, smelt, move on, beasts too tough, fish that get away), the Professions page a ladder
-- (G.road), a rung's zones (G.detail) and the one thing to do now (G.doing). Counts per zone, never a spot or a mark. No timer.

local _, NR = ...
if NR.twin then return end
local P = NR.prof
local G = {}
NR.gathering = G

G.MINING, G.HERB, G.SKIN, G.FISH = 186, 182, 393, 356
G.ABOVE, G.OWN_ABOVE = 3, 5     -- levels a zone may begin above you, and on your own side's land
G.ENOUGH = 60        -- spots: with half of them a zone is four times as far to go
G.FEW = 8            -- spots: with fewer, or a tenth of what the best zone near your level has, nobody is sent there
G.FISHING_FOR = 300  -- seconds after your last cast that the card still thinks you are fishing
local FISHING = { [7620] = true, [7731] = true, [7732] = true, [18248] = true }

-- From the skill a node or beast wants: orange, yellow at +25, green at +50, grey from +100; "red" can't be gathered yet.
function G.colour(rank, need)
	if rank < need then return "red" end
	if rank < need + 25 then return "orange" end
	if rank < need + 50 then return "yellow" end
	if rank < need + 100 then return "green" end
	return "grey"
end
local GOOD = { orange = 3, yellow = 3, green = 1, grey = 0, red = 0 }

-- The skill a beast of this level wants before it can be skinned.
function G.skinNeed(level)
	if level <= 10 then return 1 end
	if level <= 20 then return (level - 10) * 10 end
	return level * 5
end
-- The highest level of beast this skill can skin.
function G.skinTop(rank)
	if rank >= 100 then return math.floor(rank / 5) end
	return math.max(10, math.floor(rank / 10) + 10)
end

-- ---- data, read once when asked
local zoneNames, kalimdor
local function zones()
	if not zoneNames then
		zoneNames, kalimdor = {}, {}
		for id, name in (NR.gatherZones or ""):gmatch("(%d+)=([^,]+)") do zoneNames[tonumber(id)] = name end
		for id in (NR.gatherKalimdor or ""):gmatch("%d+") do kalimdor[tonumber(id)] = true end
	end
	return zoneNames, kalimdor
end
function G.known(map) return zones()[map] end          -- our own name for it, or nil
function G.zoneName(map)
	if type(map) ~= "number" then return nil end      -- a farm kept where the game gave no map
	local names = zones()
	if names[map] then return names[map] end
	local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(map)
	return info and info.name or nil
end
-- "K" or "E". Inside a dungeon: where its door is.
function G.continent(map)
	local names, k = zones()
	if map and names[map] then return k[map] and "K" or "E" end
	local T = NR.travel
	if map and T and T.world then
		local c = T.world(map, 50, 50)
		if c == 1 then return "K" elseif c == 0 then return "E" end
	end
	-- (a dungeon has no place in the world)
	local h = NR.shop and T and (not map or map == T.where()) and NR.shop.here()
	if h and h ~= map then return G.continent(h) end
end

local function parseZones(text)
	local out = {}
	for tag, list in (text or ""):gmatch("(%u)=([%d:,]+)") do
		local t = {}
		for map, n in list:gmatch("(%d+):(%d+)") do t[#t + 1] = { tonumber(map), tonumber(n) } end
		out[tag] = t
	end
	return out
end

local plans = {}
function G.plan(id)
	local src = NR.gather and NR.gather[id]
	if not src then return nil end
	if plans[id] then return plans[id] end
	local p = { id = id, name = src.name, nodes = {}, smelts = {}, fish = {} }
	for row in (src.data or ""):gmatch("[^\n]+") do
		local kind, rest = row:match("^(%u)|(.*)$")
		if kind == "N" then
			local need, item, word, z, rare = rest:match("^(%d+)|(%d+)|([^|]+)|([^|]*)|?(.*)$")
			if need then
				p.nodes[#p.nodes + 1] = { need = tonumber(need), item = tonumber(item), word = word, top = tonumber(word), zones = parseZones(z), rare = rare == "r" }
			end
		elseif kind == "M" then
			local spell, name, learned, y, gr, takes = rest:match("^(%d+)|([^|]+)|(%d+)|%d+|(%d+)|%d+|(%d+)|(.+)$")
			if spell then
				local s = { spell = tonumber(spell), name = name, learned = tonumber(learned), yellow = tonumber(y), grey = tonumber(gr) }
				for item, ore, n in takes:gmatch("(%d+)/?(%d*):(%d+)") do s[#s + 1] = { tonumber(item), tonumber(n), tonumber(ore) } end
				p.smelts[#p.smelts + 1] = s
			end
		elseif kind == "F" then
			for map, base in rest:gmatch("(%d+)=(%-?%d+)") do p.fish[tonumber(map)] = tonumber(base) end
		end
	end
	src.data = nil



	plans[id] = p
	return p
end



































-- How far a zone's levels sit above yours, whether it is the other side's land, and whether it is their home (the land says it).
local function mySide() return (UnitFactionGroup and UnitFactionGroup("player") or ""):sub(1, 1) end
local function above(map, level)
	local lo, _, who, home
	if NR.landOf then lo, _, who, home = NR.landOf(map) end
	local foe = who ~= nil and who ~= mySide()
	return math.max(0, (lo or 1) - level - (who and not foe and G.OWN_ABOVE or G.ABOVE)), foe, foe and home
end

-- ---- your own GatherMate2 notes
-- A zone you have worked tells more than our counts. Read only, never copied or shipped.
G.OWN_EVERY = 300    -- seconds
local GM_TYPE = { [186] = "Mining", [182] = "Herb Gathering" }
local own, ownAt = {}, {}
local function gatherMate()
	local stub = LibStub and LibStub("AceAddon-3.0", true)
	local gm = stub and stub:GetAddon("GatherMate2", true)
	if gm and gm.gmdbs and gm.GetNameForNode then return gm end
end
local function nodeForName(plan, name)
	local best
	for _, node in ipairs(plan.nodes) do
		if name == node.word or (name:find(node.word, 1, true) and (not best or #node.word > #best.word)) then best = node end
	end
	return best
end
function G.own(id, now)
	now = now or (GetTime and GetTime()) or 0
	if ownAt[id] and now - ownAt[id] < G.OWN_EVERY then return own[id] end
	-- (a re-count can take a few ms: not in a fight)
	if ownAt[id] and InCombatLockdown and InCombatLockdown() then return own[id] end
	ownAt[id] = now
	local gm, kind, plan = gatherMate(), GM_TYPE[id], G.plan(id)
	local meta = gm and kind and gm.gmdbs[kind]
	if not (meta and plan) then own[id] = nil return nil end
	local out, names = {}, {}
	local stores = { meta.__gm2_base_storage or meta }
	for _, extra in pairs(meta.__gm2_storage_map or {}) do stores[#stores + 1] = extra end
	for _, store in ipairs(stores) do
		for map, nodes in pairs(store) do
			if type(map) == "number" and type(nodes) == "table" then
				for _, nodeID in pairs(nodes) do
					local node = names[nodeID]
					if node == nil then
						local name = gm:GetNameForNode(kind, nodeID)
						node = name and nodeForName(plan, name) or false
						names[nodeID] = node
					end
					if node then
						local t = out[node] or {}
						out[node] = t
						t[map] = (t[map] or 0) + 1
					end
				end
			end
		end
	end
	own[id] = next(out) and out or nil
	return own[id]
end
function G.forgetOwn() for k in pairs(ownAt) do ownAt[k] = nil end end
local function ownOf(node)
	for id in pairs(GM_TYPE) do
		local o = own[id]
		if o and o[node] then return o[node] end
	end
end

-- A node's zones on one continent, most first: { { map, count, mine = your own notes know of more than ours } }.
local zoneBuf = {}
function G.zonesOf(node, cont, out)
	out = out or zoneBuf
	for k = #out, 1, -1 do out[k] = nil end
	local mine = ownOf(node)
	for _, z in ipairs(node.zones[cont or "K"] or {}) do
		local n = mine and mine[z[1]]
		local more = n and n > z[2]
		out[#out + 1] = { z[1], more and n or z[2], more and true or false }
	end
	for map, n in pairs(mine or {}) do
		local seen = false
		for _, z in ipairs(out) do if z[1] == map then seen = true break end end
		if not seen and G.continent(map) == cont then out[#out + 1] = { map, n, true } end
	end
	table.sort(out, function(a, b)
		if a[2] ~= b[2] then return a[2] > b[2] end
		return a[1] < b[1]
	end)
	return out
end

-- Where a friend would send you: { { map, how many, cost } }, best first. Enough and near beat most. After those: zones too high,
-- the other side's land, over the sea; their home never. The Horde has no town in Duskwood, Redridge or the Wetlands.
-- `count`: how many there really are, where the score says how much they are worth.
local function weigh(score, cont, level, here, count)
	local out, S, few = {}, NR.shop, G.FEW
	count = count or score
	for map, n in pairs(count) do
		local over, foe = above(map, level)
		if over <= 5 and not foe and G.continent(map) == cont then few = math.max(few, n / 10) end
	end
	for map, n in pairs(score) do
		local over, foe, home = above(map, level)
		if not home and count[map] >= few then
			local c = ((map ~= here and S and S.trip(map, 50, 50) or 0) + 1500) * math.max(0.6, (G.ENOUGH / n) ^ 2)
			if (map == 1431 or map == 1433 or map == 1437) and mySide() == "H" then c = c * 3 end
			c = math.min(c, 9e6) - n / 1e3 + map / 1e7          -- (never as far as a zone too high; the same way: where there is more)
			out[#out + 1] = { map, n, c + (over > 0 and 1e7 + over * 1e6 or 0) + (foe and 1e8 or 0) + (G.continent(map) ~= cont and 1e9 or 0) }
		end
	end
	table.sort(out, function(a, b) return a[3] < b[3] end)
	return out
end
local function add(score, node, times)
	for _, c in ipairs({ "K", "E" }) do
		for _, z in ipairs(G.zonesOf(node, c)) do score[z[1]] = (score[z[1]] or 0) + z[2] * times end
	end
	return score
end
local function where() return NR.travel and NR.travel.where and (NR.travel.where()) end

-- The first of them for one node, and true when no other zone over there has more.
function G.best(node, cont, level)
	if node.go then return node.go, node.most end        -- (what G.pick chose: below)
	local list = weigh(add({}, node, 1), cont or "K", level or 1, where())
	local best = list[1]
	if not best then return nil end
	for _, z in ipairs(list) do if z[2] > best[2] and G.continent(z[1]) == G.continent(best[1]) then return best[1], false end end
	return best[1], true
end
-- Where the arrow goes in a zone: where your own route first stands in it, else its middle.
function G.spot(map)
	local side = mySide()
	for _, r in pairs(NR.routes or {}) do
		if r.zone == map and (r.faction == side or r.faction == "B" or not r.faction) then
			local x, y = NR.guide.standsAt(r)
			if x then return map, x, y end
		end
	end
	return map, 50, 50
end

local function countIn(node, map)
	local mine = ownOf(node)
	if mine and mine[map] then return mine[map] + 10 end      -- any of yours here: there is some
	for _, list in pairs(node.zones) do
		for _, z in ipairs(list) do if z[1] == map then return z[2] end end
	end
	return 0
end

-- What to gather for points at this skill, and where: { map, n, over = levels too high, from = the level it opens at, good,
-- words, nodes, list, node = for G.best }, or nil. All that gives points counts together, so one zone lasts.
local picks, kept = {}, 0
function G.pick(id, rank, level, map)
	local plan = G.plan(id)
	if not (plan and rank) then return nil end
	local key = table.concat({ id, rank, level, map or 0, ownAt[id] or 0, mySide() }, ":")
	if picks[key] ~= nil then return picks[key] or nil end
	local score, count, live, top = {}, {}, {}, 0
	for k, node in ipairs(plan.nodes) do
		local need = node.need > 1 and node.need or 0
		local good = rank < need + 95 and GOOD[G.colour(rank, need)] or 0
		-- (never beasts you couldn't kill)
		if good > 0 and not node.rare and (node.top or 0) <= math.max(10, level + 5) then
			live[#live + 1] = { node = node, good = good, k = k }
			top = math.max(top, good)
		end
	end
	for _, l in ipairs(live) do
		l.w = l.good == top and 1 or id == G.SKIN and 0.02 or 0.1          -- (green ones hardly count beside better, least of all beasts: there are so many)
		add(score, l.node, l.w)
		add(count, l.node, 1)
	end
	local list, pick = weigh(score, G.continent(map), level, map, count), nil
	local z = list[1]
	if z then
		local over, a, b = above(z[1], level), nil, nil          -- a and b: what there is most of, two names at most
		for _, l in ipairs(live) do
			l.n = add({}, l.node, 1)[z[1]] or 0
			if not a or l.n * l.w > a.n * a.w then a, b = l, a elseif not b or l.n * l.w > b.n * b.w then b = l end
		end
		if b and b.n * b.w < a.n * a.w / 3 then b = nil end
		if b and b.k < a.k then a, b = b, a end
		local n, m, most = a.node, b and b.node, true
		for _, q in ipairs(list) do most = most and q[2] <= z[2] end
		pick = { map = z[1], n = a.n + (b and b.n or 0), over = over, from = level + over, list = list, good = math.max(a.good, b and b.good or 0),
			nodes = { n, m }, words = { n.word, m and m.word },
			node = { item = n.item, need = n.need, word = n.word, zones = n.zones, go = z[1], most = most } }
	end
	if kept > 60 then picks, kept = {}, 0 end
	picks[key], kept = pick or false, kept + 1
	return pick
end

-- The best this zone gives at your skill (3 to 0), or nil where nothing of the kind grows: a city, a dungeon.
local function offers(plan, rank, map)
	local best
	for _, node in ipairs(plan.nodes) do
		local n = countIn(node, map)
		if n > 0 then best = math.max(best or 0, n > 9 and not node.rare and GOOD[G.colour(rank, node.need)] or 0) end
	end
	return best
end

local VERB = { [186] = "mine", [182] = "pick" }
function G.moveOn(id, rank, map, level)
	local plan = G.plan(id)
	if not (plan and map and rank) or rank >= 300 then return end
	local has = offers(plan, rank, map)
	local p = has and G.pick(id, rank, level or 1, map)
	if not p or p.map == map or has >= p.good then return end
	local text = ("%s %d: %s %s in %s%s"):format(plan.name, rank, VERB[id], table.concat(p.words, " or "), G.zoneName(p.map),
		p.over > 0 and (" from about level %d"):format(p.from) or "")
	return text, "where", { kind = "where", prof = plan.name, rank = rank, text = text, node = p.words[1] }
end

-- ---- smelting
local function smeltChance(s, skill)
	if skill < s.yellow then return 1 end
	if skill >= s.grey or s.grey <= s.yellow then return 0 end
	return (s.grey - skill) / (s.grey - s.yellow)
end
G.smeltChance = smeltChance

-- "Mining 52 to 58: smelt 8 Copper Ore now", or a trainer line. Ore you can smelt counts as its bar. say, note: for the card.
function G.smelt(rank, max)
	local plan = G.plan(G.MINING)
	if not (plan and rank) or rank >= 300 then return end
	local s, crafts, raw, skill      -- the smelt with the most points in it, from what you carry
	for k = #plan.smelts, 1, -1 do
		local c = plan.smelts[k]
		if c.learned <= rank and smeltChance(c, rank) > 0 then
			local n, ores = 1e9, false
			for _, m in ipairs(c) do
				local have = P.have(m[1])
				for _, o in ipairs(m[3] and plan.smelts or {}) do
					if o[1][1] == m[3] and P.known(G.MINING, o.spell) then
						local ore = P.have(m[3])
						have, ores = have + ore, ores or ore > 0
					end
				end
				n = math.min(n, math.floor(have / m[2]))
			end
			local to = rank
			for _ = 1, n do to = to + smeltChance(c, math.floor(to)) end
			if n >= 1 and to > (skill or rank) then s, crafts, raw, skill = c, n, ores, to end
		end
	end
	if not s then return end
	local what = s.name:gsub("^Smelt ", "")
	if not s[2] then what = NR.itemInfo and NR.itemInfo(s[1][1]) or what .. " Ore" end
	if not P.known(G.MINING, s.spell) then
		local text = ("Mining %d: learn %s at your trainer to smelt your %s"):format(rank, s.name, s[2] and "copper and tin" or what)
		return text, "learn", { kind = "learn", prof = "Mining", rank = rank, recipe = s.name, text = text,
			say = "Learn " .. s.name, note = "from a mining trainer, you have what it takes" }
	end
	local upto = math.min(max or 300, math.max(rank + 1, math.floor(skill)))
	local text = ("Mining %d to %d: smelt %d %s now"):format(rank, upto, crafts, what)
	return text, "craft", { kind = "craft", prof = "Mining", rank = rank, to = upto, recipe = s.name, spell = s.spell, crafts = crafts, text = text,
		say = ("Smelt %d %s"):format(crafts, what), note = ("%s, Mining %d to %d"):format(s[2] and raw and "at a forge, the ore to bars first" or "at any forge", rank, upto) }
end
local function smeltsNow(rank)
	for _, s in ipairs(G.plan(G.MINING).smelts) do if s.learned <= rank and smeltChance(s, rank) > 0 then return true end end
end

-- ---- skinning and fishing
function G.skinning(rank, level)
	if not (rank and level) or rank >= 300 then return end
	local need = G.skinNeed(level)
	if need <= rank then return end
	local top = G.skinTop(rank)
	local text = ("Skinning %d: skin beasts up to level %d"):format(rank, top)
	return text, "where", { kind = "where", prof = "Skinning", rank = rank, text = text }
end

local lastCast = -1e9
NR.on("UNIT_SPELLCAST_CHANNEL_START", function(unit, _, spell)
	if unit == "player" and FISHING[spell] then
		lastCast = GetTime()
		if P.update then P.update() end
	end
end)
function G.fishing(now) return (now or GetTime()) - lastCast < G.FISHING_FOR end
function G.castForTests(t) lastCast = t end

local function fair(map) local _, foe = above(map, 60) return not foe end

function G.fishWater(rank, map, level)
	local plan = G.plan(G.FISH)
	if not (plan and rank and map) or rank >= 300 then return end
	local base = plan.fish[map]
	if not base or rank >= base + 95 then return end
	local cont = G.continent(map)
	local cands = {}
	for m, b in pairs(plan.fish) do
		if b + 95 <= rank and G.continent(m) == cont and fair(m) then cands[#cands + 1] = { m, b } end
	end
	table.sort(cands, function(a, b)
		local na, nb = above(a[1], level or 1) == 0, above(b[1], level or 1) == 0
		if na ~= nb then return na end
		if a[2] ~= b[2] then return a[2] > b[2] end
		return a[1] < b[1]
	end)
	local text = ("Fishing %d: fish slip away here until %d"):format(rank, base + 95)
	if cands[1] then text = ("Fishing %d: fish slip away here. Try %s"):format(rank, G.zoneName(cands[1][1])) end
	return text, "where", { kind = "where", prof = "Fishing", rank = rank, text = text }
end

function G.fishTrain(rank, max)
	if not (rank and max) or rank < max or rank >= 300 then return end
	local text
	if max >= 225 then
		text = ("Fishing %d: Artisan comes from Nat Pagle's quest in Dustwallow Marsh"):format(rank)
	elseif max >= 150 then
		text = ("Fishing %d: Expert comes from a book, Expert Fishing, sold in Booty Bay"):format(rank)
	end
	if text then return text, "train", { kind = "train", prof = "Fishing", rank = rank, text = text } end
end

-- ---- the card's line
function G.status(id, rank, max, opts)
	if not rank or rank >= 300 then return end
	opts = opts or {}
	local quiet = NR.opt and NR.opt("quiet")
	if id == G.FISH then
		local t, k, i = G.fishTrain(rank, max)
		if t then return t, k, i end
	end
	if max and rank >= max and P.trainLine then
		local name = NR.gather[id] and NR.gather[id].name or "Profession"
		local text = P.trainLine(name, rank, max, P.RANKS, id)
		if text then
			local plain = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
			return text, "train", { kind = "train", prof = name, rank = rank, text = plain }
		end
	end
	if id == G.MINING then
		local t, k, i = G.smelt(rank, max)
		if t then return t, k, i end
	end
	if quiet then return end
	local level = opts.level or (UnitLevel and UnitLevel("player")) or 1
	if id == G.SKIN then return G.skinning(rank, level) end
	local map = opts.map or where()
	if id == G.FISH then
		if not (opts.fishing or G.fishing()) then return end
		return G.fishWater(rank, map, level)
	end
	-- (your GatherMate2 notes are read only when a zone is about to be named)
	if not G.moveOn(id, rank, map, level) then return end
	G.own(id)
	return G.moveOn(id, rank, map, level)
end

-- ---- the page's ladder: rows like a crafting one's
--   { i, from, to, name, state = "done" | "now" | "ahead", gather = true, right, nodes | top | base, pick }
-- A rung of herbs is as long as its first one gives good points; more open on the way. Yours is named after what G.pick chose.
local BEASTS = { { 1, 100, 20 }, { 100, 150, 30 }, { 150, 200, 40 }, { 200, 250, 50 }, { 250, 300, 60 } }
local BANDS = { { -70, "First waters" }, { -20, "Calm waters" }, { 55, "Deeper waters" }, { 130, "Far waters" }, { 205, "High waters" } }
function G.road(id, rank, out)
	out = out or {}
	for k = #out, 1, -1 do out[k] = nil end
	rank = rank or 0
	local rows = {}
	if id == G.SKIN then
		for _, b in ipairs(BEASTS) do
			local low, bands = b[3] > 20 and b[3] - 10 or 0, {}
			for _, node in ipairs(G.plan(id).nodes) do if node.top > low and node.top <= b[3] then bands[#bands + 1] = node end end
			rows[#rows + 1] = { from = b[1], to = b[2], name = (low > 0 and "Beasts of level " .. low .. " to " or "Beasts up to level ") .. b[3], top = b[3], bands = bands }
		end
	elseif id == G.FISH then
		local plan = G.plan(id)
		for k, b in ipairs(BANDS) do
			local from = k == 1 and 1 or (b[1] + 95)
			local to = BANDS[k + 1] and (BANDS[k + 1][1] + 95) or 300
			if from < 300 then
				rows[#rows + 1] = { from = from, to = math.min(300, to), name = b[2], base = b[1], plan = plan }
			end
		end
	else
		local plan = G.plan(id)
		if not plan then return out end
		local main = {}
		for _, node in ipairs(plan.nodes) do
			if not node.rare then
				local last = main[#main]
				if last and (last.need == node.need or id == G.HERB and node.need < last.need + 46) then
					if last.need == node.need then last.words[#last.words + 1] = node.word end
					last.list[#last.list + 1] = node
				else main[#main + 1] = { need = node.need, words = { node.word }, list = { node } } end
			end
		end
		for k, m in ipairs(main) do
			rows[#rows + 1] = { from = m.need, to = main[k + 1] and main[k + 1].need or 300, name = table.concat(m.words, ", "), nodes = m.list }
		end
	end
	local now
	for i, r in ipairs(rows) do
		r.i, r.gather, r.id = i, true, id
		if rank >= r.to and r.to < 300 then r.state = "done"
		elseif not now and rank >= r.from then r.state, now = "now", r
		else r.state = "ahead" end
		out[#out + 1] = r
	end
	if not now then
		for _, r in ipairs(out) do if r.state == "ahead" then r.state = "now" break end end
	end
	if now and id ~= G.FISH then
		G.own(id)
		local p = G.pick(id, rank, UnitLevel and UnitLevel("player") or 1, where())
		now.pick, now.top = p, now.top and G.skinTop(rank)
		if now.top then now.name = ("Beasts up to level %d"):format(now.top)
		elseif p then now.name, now.nodes = table.concat(p.words, ", "), { p.node, p.nodes[2] } end
	end
	for _, r in ipairs(out) do
		if r.state == "done" then r.right = "done"
		elseif r.state == "now" then r.right = "gives points"
		else r.right = ("from %d"):format(r.from) end
	end
	return out
end

-- What it can't be done without, nil when you have it.
local TOOL = { [186] = { "a Mining Pick", 2901, 6206, 259229, 260811 }, [393] = { "a Skinning Knife", 7005, 269716, 260811 } }
local function tool(id)
	local t = TOOL[id]
	for k = 2, t and #t or 0 do if NR.itemCount(t[k]) > 0 then return nil end end
	return t and ("Get %s first, from a trade supplier. "):format(t[1]) or nil
end

-- One rung for the side pane: { map, name, n = how many, mine, near = safe at your level } best first, a tip, colour, continent.
function G.detail(id, row, rank, map, level)
	local cont = G.continent(map) or NR.shop and G.continent((NR.shop.here())) or "K"      -- (inside a dungeon: where its door is)
	local lines, body = {}, nil
	level, rank = level or 1, rank or 0
	local nodes = row.nodes or row.bands
	if nodes then
		G.own(id)
		local pick = row.pick
		if pick then nodes = pick.nodes end
		local score = {}
		for _, node in ipairs(nodes) do add(score, node, 1) end
		local list = pick and pick.list or weigh(score, cont, level, map)
		cont = list[1] and G.continent(list[1][1]) or cont
		for _, z in ipairs(list) do
			if #lines < 4 and score[z[1]] and (#lines == 0 or z[3] < 1e8) and G.continent(z[1]) == cont then
				local own = 0
				for _, node in ipairs(nodes) do own = own + ((ownOf(node) or {})[z[1]] or 0) end
				lines[#lines + 1] = { z[1], G.zoneName(z[1]) or "?", n = score[z[1]], mine = own >= score[z[1]], near = above(z[1], level) == 0 }
			end
		end
		body = tool(id) or ""
		if row.top then body = body .. ("At %d you can skin beasts up to level %d. Skin what you kill as you quest."):format(row.state == "now" and rank or row.to, row.top)
		else
			body = body .. ("Turn on %s: your minimap shows them when you are close."):format(id == G.MINING and "Find Minerals" or "Find Herbs")
			if id == G.MINING and row.state == "now" then body = body .. (smeltsNow(rank) and " Smelting what you mine gives points too." or " Smelting gives no points at your skill.") end
		end
	elseif row.base then
		local plan = row.plan or G.plan(G.FISH)
		local cands = {}
		for m, b in pairs(plan and plan.fish or {}) do
			if b == row.base and G.continent(m) == cont and fair(m) then cands[#cands + 1] = m end
		end
		table.sort(cands, function(a, b)
			local na, nb = above(a, level) == 0, above(b, level) == 0
			if na ~= nb then return na end
			return (G.zoneName(a) or "") < (G.zoneName(b) or "")
		end)
		for k = 1, math.min(4, #cands) do
			lines[#lines + 1] = { cands[k], G.zoneName(cands[k]) or "?", near = above(cands[k], level) == 0 }
		end
		body = ("No fish get away in these waters from skill %d."):format(row.from)
	end
	local colour
	if row.nodes then colour = G.colour(rank, row.from)
	elseif row.top then colour = rank >= row.from and "orange" or "red" end
	return lines, body, colour, cont
end

-- The one thing to do now: head, say, the zone to go to or nil. `after`: the rung that comes next, or nil.
function G.doing(id, row, rank, map, level, after)
	local p = row.pick
	local head = id == G.SKIN and "Skin b" .. row.name:sub(2) or (id == G.MINING and "Mine " or "Pick ") .. row.name
	local say = tool(id) or ""
	if not p then return head, say .. "Nothing you can fight yet gives points. Gain a level or two first." end
	local zone, upto = G.zoneName(p.map) or "?", row.to
	if p.over > 0 then return head, say .. ("Nothing safe gives you points yet. %s will, from about level %d."):format(zone, p.from), p.map end
	say = say .. zone .. (p.map == map and ", right where you are, has " or " has ") .. (p.n >= 30 and "plenty." or "some.")
	if tool(id) then return head, say, p.map end          -- (first things first)
	if id == G.SKIN then return head, say .. (" Every %d points let you skin beasts a level higher."):format(rank < 100 and 10 or 5), p.map end
	for at = rank + 5 - rank % 5, row.to - 1, 5 do          -- (everything opens and ends at fives; as if you were there already)
		if G.pick(id, at, level, p.map).map ~= p.map then upto, after = at, nil break end
	end
	local nxt, new = after and G.pick(id, upto, level, p.map), {}          -- (only what you will really be told then)
	for _, n in pairs(nxt and nxt.over == 0 and nxt.nodes or {}) do if n.need == upto then new[#new + 1] = n.word end end
	return head, ("%s Stay with it until %d%s."):format(say, upto, new[1] and ", then comes " .. table.concat(new, ", ") or ""), p.map
end

NR.on("PLAYER_LEVEL_UP", function()
	local mine = P.mine and P.mine()
	if mine and mine[G.SKIN] and P.update then P.update() end
end)

NR.on("ZONE_CHANGED_NEW_AREA", function()
	local mine = P.mine and P.mine()
	if mine and (mine[G.MINING] or mine[G.HERB] or mine[G.FISH]) and P.update then P.update() end
end)
