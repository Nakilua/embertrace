-- Embertrace Farming (loaded on demand): what the "Worth farming" page works out. The goods it
-- lists, an item's price line read back, the usual price and the change, and what is worth your
-- time now. Loaded the first time the page opens (NakisEmber/FarmBook.lua), never at login.

local NR = _G.EmbertraceFarmHost
if not NR or not NR.farm then return end
local F = NR.farm
local now = F.now
local function tbl(t) return type(t) == "table" and t or nil end
local function here()
	local h = NR.travel and NR.travel.here and NR.travel.here()
	if h then return h[1], h[2], h[3] end
end

-- ---------------------------------------------------------------- the goods
-- What the page lists: every herb and ore the gathering files know, and the cloth, leather
-- and elements that drop from foes. Names are the game's own once it has sent them; these
-- stand in until then.
local DROPS = {
	{ "cloth", 2589, "Linen Cloth", 5 }, { "cloth", 2592, "Wool Cloth", 15 }, { "cloth", 4306, "Silk Cloth", 25 },
	{ "cloth", 4338, "Mageweave Cloth", 35 }, { "cloth", 14047, "Runecloth", 48 }, { "cloth", 14256, "Felcloth", 50 },
	{ "leather", 2318, "Light Leather", 10 }, { "leather", 2319, "Medium Leather", 20 }, { "leather", 4234, "Heavy Leather", 30 },
	{ "leather", 4304, "Thick Leather", 40 }, { "leather", 8170, "Rugged Leather", 50 },
	{ "element", 7067, "Elemental Earth", 40 }, { "element", 7068, "Elemental Fire", 40 }, { "element", 7069, "Elemental Air", 40 },
	{ "element", 7070, "Elemental Water", 40 }, { "element", 7076, "Essence of Earth", 50 }, { "element", 7077, "Essence of Fire", 50 },
	{ "element", 7078, "Essence of Air", 50 }, { "element", 7080, "Essence of Water", 50 }, { "element", 12803, "Living Essence", 55 },
	{ "element", 12808, "Essence of Undeath", 55 },
}
F.KINDS = { herb = "Herb", ore = "Ore", cloth = "Cloth", leather = "Leather", element = "Element", gear = "Gear", other = "Loot" }

-- Every item foes drop that you can sell, and the foes that stand in numbers (FarmDrops.lua,
-- built from pfQuest's drop chances). Kept as short lines; each is read the first time it is asked.
local items, foes = {}, {}
local function pairsOf(list, out, mark)
	for a, b in (list or ""):gmatch((mark or "") .. "(%d+):([%d.]+)") do out[#out + 1] = { tonumber(a), tonumber(b) } end
	return out
end
-- { kind, quality, level, name, from = { { foe, chance a kill (percent) } } }
function F.dropInfo(id)
	local d = items[id]
	if d ~= nil then return d or nil end
	local line = F.LOOT and F.LOOT.items[id]
	if not line then items[id] = false return nil end
	local kind, q, lvl, name, from = line:match("^(%a+)|(%d+)|(%d+)|([^|]*)|(.*)$")
	if name == "" then name = nil end          -- the data lacks it: the game's own name is used
	d = { kind = kind, quality = tonumber(q), level = tonumber(lvl), name = name, from = pairsOf(from, {}, "F"), src = from }
	items[id] = d
	return d
end

-- What a vendor pays for an item, from the game's own item list: 0 when vendors don't buy it, nil when not known.
function F.sellOf(id)
	local sell = F.LOOT and F.LOOT.sell
	local line = sell and sell[math.floor(id / 100)]
	return line and tonumber(line:match("," .. id % 100 .. "=(%d+)")) or nil
end

-- Where an item comes from, best first (route/farm_sources.py): { how = "drop" | "skin" | "pick" | "node" |
-- "vendor" | "world" | "skins", name, zone (its name), map (uiMap, to show), spawns, low, high, rank, chance (a
-- kill, a node), count (how many kinds of foe, for "world" and "skins"), farm (foes that stand in numbers) }.
-- Read only for the item you look at: foes in numbers first, then single foes, nodes and chests, skinning
-- and pockets (a known place first, best chance first), the many-foes summaries, and vendors last.
local HOW = { u = "drop", s = "skin", p = "pick", o = "node", v = "vendor", W = "world", S = "skins", M = "made",
	Q = "quest", G = "given", q = "forquest", h = "fish", C = "inside", D = "disenchant", E = "mail", X = "spell",
	R = "pvp", N = "starter", Z = "none", I = "area" }
-- a quest that wants it first; then the drops by where they stand (spotOrder); then the rest
local ORDER = { q = 0, W = 4, S = 5, Q = 6, G = 6, h = 7, I = 7, C = 7, M = 8, D = 8, X = 8, R = 8, v = 9, E = 9, N = 9, Z = 10 }
local SKILLS = { [164] = "Blacksmithing", [165] = "Leatherworking", [171] = "Alchemy", [197] = "Tailoring", [202] = "Engineering",
	[333] = "Enchanting", [185] = "Cooking", [186] = "Mining", [129] = "First Aid", [40] = "Poisons" }
-- out in the world among plain foes first, then elites and rares out in the world, then inside
-- dungeons and raids (or nowhere known): one rule a player can see in the list
local function spotOrder(s)
	if not s.map then return 3 end
	if (s.rank or 0) > 0 then return 2 end
	return 1
end
local function placeOf(z)
	local map = tonumber(z)
	if map then return F.zoneName(map), map end
	if z and z ~= "" then return z, nil end
end
-- within each group the better chance first
local function bySpot(a, b)
	if a.at ~= b.at then return a.at < b.at end
	if (a.chance or 0) ~= (b.chance or 0) then return (a.chance or 0) > (b.chance or 0) end
	return a.n < b.n
end
function F.sources(id, out)
	out = out or {}
	for k = #out, 1, -1 do out[k] = nil end
	local d = F.dropInfo(id)
	if not d or not d.src then return out end
	local L = F.LOOT
	local farmed = {}
	local quest = d.src:find("q%d")       -- wanted by a quest: it drops only while you are on it
	for how, a, b in d.src:gmatch("([FusopvWSMQGqhCDEXRNZI])([%d%-]+):?([%d.]*)") do
		local s = { how = HOW[how] or "drop", chance = tonumber(b), at = ORDER[how], n = #out }
		if how == "F" then
			local m = F.foe(tonumber(a))
			if m then
				s.name, s.map, s.zone, s.spawns, s.low, s.high, s.farm = m.name, m.map, F.zoneName(m.map), m.count, m.low, m.high, true
				s.ref, s.npc = "f" .. m.id, m.id
				farmed[m.id] = true
				out[#out + 1] = s
			end
		elseif how == "M" then
			s.name, s.need, s.chance = SKILLS[tonumber(a)] or "a profession", tonumber(b), nil
			out[#out + 1] = s
		elseif how == "W" or how == "S" then
			local lo, hi = a:match("^(%d+)%-(%d+)$")
			s.low, s.high, s.count = tonumber(lo), tonumber(hi), tonumber(b)
			s.chance = nil
			out[#out + 1] = s
		elseif how == "Q" or how == "G" or how == "q" then
			local line = L.quests and L.quests[tonumber(a)]
			if line then
				local title, lvl, giver = line:match("^([^|]*)|(%-?%d+)|(.*)$")
				s.name, s.level, s.chance = title, tonumber(lvl), nil
				local kind, gid = (giver or ""):match("^([no])(%d+)$")
				local gl = gid and (kind == "n" and L.units or L.objects)[tonumber(gid)]
				if gl then
					local gname, z = gl:match("^([^|]*)|([^|]*)")
					s.giver, s.ref = gname, kind .. gid
					s.zone, s.map = placeOf(z)
				end
				out[#out + 1] = s
			end
		elseif how == "h" or how == "I" then
			local line = L.places and L.places[tonumber(a)]
			if line then
				local name, map = line:match("^([^|]*)|(%d*)$")
				s.map = tonumber(map)
				s.zone = (name ~= "" and name) or (s.map and F.zoneName(s.map)) or nil
				s.name = s.zone
				if s.zone then out[#out + 1] = s end
			end
		elseif how == "C" then
			local box = F.LOOT.items[tonumber(a)]
			s.name = box and box:match("^%a+|%d+|%d+|([^|]+)|") or NR.itemInfo(tonumber(a)) or ("item " .. a)
			s.box = tonumber(a)
			out[#out + 1] = s
		elseif how == "D" then
			local lo, hi = a:match("^(%d+)%-(%d+)$")
			s.low, s.high, s.chance = tonumber(lo), tonumber(hi), nil
			out[#out + 1] = s
		elseif how == "X" then
			s.name, s.chance = L.spells and L.spells[tonumber(a)] or "a spell", nil
			out[#out + 1] = s
		elseif how == "R" or how == "E" or how == "N" or how == "Z" then
			s.rank, s.chance = how == "R" and tonumber(a) or nil, nil
			out[#out + 1] = s
		elseif how == "o" then
			local line = L.objects and L.objects[tonumber(a)]
			if line then
				local name, z, n = line:match("^([^|]*)|([^|]*)|(%d+)$")
				s.name, s.spawns, s.ref = name, tonumber(n), "o" .. a
				s.zone, s.map = placeOf(z)
				out[#out + 1] = s
			end
		elseif not (how == "u" and farmed[tonumber(a)]) then          -- a foe in numbers says it already
			local line = L.units and L.units[tonumber(a)]
			if line then
				local name, z, n, lo, hi, rank = line:match("^([^|]*)|([^|]*)|(%d+)|(%d+)|(%d+)|(%d+)$")
				s.name, s.spawns, s.low, s.high, s.rank = name, tonumber(n), tonumber(lo), tonumber(hi), tonumber(rank)
				s.ref, s.npc = "n" .. a, tonumber(a)
				s.zone, s.map = placeOf(z)
				if how == "v" then s.chance = nil end
				out[#out + 1] = s
			end
		end
	end
	for _, s in ipairs(out) do
		s.at = s.at or spotOrder(s)
		s.quest = quest and (s.how == "drop" or s.how == "node" or s.how == "pick") or nil
	end
	-- your own kills lean the chance a kill (Farm.lua F.learn): s.base is the loot tables', s.tries yours
	for _, s in ipairs(out) do
		if s.npc and (s.how == "drop") and not s.quest and F.learned then
			local c, t = F.learned(s.npc, id, s.chance)
			if t > 0 then s.base, s.chance, s.tries = s.chance, c, t end
		end
	end
	table.sort(out, bySpot)
	return out
end

-- Where one source stands on a map: { {x, y}, ... } in map units (0-100), read the first time asked.
local DIGITS = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz()"
local BYTE = {}
for i = 1, #DIGITS do BYTE[DIGITS:byte(i)] = i - 1 end
local spotCache = {}
function F.spotsOf(ref, map)
	local key = ref .. "@" .. tostring(map)
	local got = spotCache[key]
	if got ~= nil then return got or nil end
	spotCache[key] = false
	local s = F.LOOT and F.LOOT.spots and F.LOOT.spots[map]
	if not s then return nil end
	local k = ref .. ":"
	local a
	if s:sub(1, #k) == k then a = #k + 1 else
		local j = s:find("|" .. k, 1, true)
		a = j and j + #k + 1
	end
	if not a then return nil end
	local b = (s:find("|", a, true) or (#s + 1)) - 1
	local list = {}
	for i = a, b - 3, 4 do
		local c1, c2, c3, c4 = s:byte(i, i + 3)
		list[#list + 1] = { (BYTE[c1] * 64 + BYTE[c2]) / 10, (BYTE[c3] * 64 + BYTE[c4]) / 10 }
	end
	spotCache[key] = list
	return list
end

local show
-- Show where to farm an item on the world map: every source of it on that map, shaded where it
-- stands, with a dot on each spot (Pins.lua draws them like a quest's work). The map's own
-- close lets it go.
function F.mapIt(id, map)
	if not (id and map) then return false end
	local refs = {}
	local e = F.entry(id)
	local gathered = e and e.node                       -- herbs and ore: never their nodes on the map
	for _, s in ipairs(F.sources(id, {})) do
		if s.map == map and s.ref and #refs < 6 and not (gathered and s.how == "node") and F.spotsOf(s.ref, map) then
			local rate = s.chance and ((s.chance >= 10 and ("%d%%"):format(math.floor(s.chance + 0.5)) or ("%.1f%%"):format(s.chance))) or nil
			local nm = s.name or ""
			local chest = nm:find("Chest") or nm:find("Box") or nm:find("Crate") or nm:find("Coffer") or nm:find("Trunk")
			local how = s.how == "node" and (chest and "a chest" or "a node") or s.how == "skin" and "a skin"
				or s.how == "pick" and "a pickpocket" or s.how == "vendor" and "sold here" or "a kill"
			local text
			if s.giver then                              -- a quest: the one who gives it stands here
				text = s.giver .. ": gives " .. s.name
			else
				text = s.name .. (rate and (": " .. rate .. " " .. how) or (s.how == "vendor" and ": sells it" or ""))
					.. (s.quest and ", only while on the quest" or "")
			end
			refs[#refs + 1] = { ref = s.ref, how = s.giver and "vendor" or s.how, name = s.giver or s.name, text = text }
		end
	end
	return show(map, F.name(id), refs, id)
end
-- the same for a foe that stands in numbers (the foe's own page)
function F.mapFoe(m)
	if not (m and m.map and F.spotsOf("f" .. m.id, m.map)) then return false end
	return show(m.map, m.name, { { ref = "f" .. m.id, how = "drop", name = m.name, text = ("%s, level %s"):format(m.name,
		m.low == m.high and m.low or (m.low .. "-" .. m.high)) } })
end
show = function(map, title, refs, id)
	if #refs == 0 then return false end
	if InCombatLockdown and InCombatLockdown() then return false end      -- the world map is not ours to open or turn in a fight: our own map does
	F.target = { map = map, item = id, title = title, refs = refs }
	if NR.pins and NR.pins.forgetWork then NR.pins.forgetWork() end
	local W = rawget(_G, "WorldMapFrame")
	if W then
		if not W:IsShown() then
			if ToggleWorldMap then pcall(ToggleWorldMap) elseif ShowUIPanel then pcall(ShowUIPanel, W) end
		end
		if W.SetMapID then pcall(W.SetMapID, W, map) end
		if not F.mapHooked and W.HookScript then
			F.mapHooked = true
			W:HookScript("OnHide", function()
				if F.target then F.target = nil if NR.pins and NR.pins.forgetWork then NR.pins.forgetWork() end end
			end)
		end
	end
	local pr = NR.pins and NR.pins.provider and NR.pins.provider()
	if pr and pr.RefreshAllData then pcall(pr.RefreshAllData, pr) end
	return true
end
-- { id, name, map, count, low, high, drops = { { item, chance a kill (percent) } },
--   grey (copper a kill in grey loot, at a vendor), respawn (seconds), seen (a new Forever foe: players
--   saw it in `count` places; how many stand there is not known) }
function F.foe(key)
	local d = foes[key]
	if d ~= nil then return d or nil end
	local line = F.LOOT and F.LOOT.foes[key]
	if not line then foes[key] = false return nil end
	local name, map, n, lo, hi, drops = line:match("^([^|]*)|(%d+)|(%d+)|(%d+)|(%d+)|(.*)$")
	d = { id = key, name = name, map = tonumber(map), count = tonumber(n), low = tonumber(lo), high = tonumber(hi), drops = pairsOf(drops, {}),
		grey = tonumber(drops:match("G(%d+)")) or 0, respawn = tonumber(drops:match("R(%d+)")) or 300,
		seen = drops:find("S1", 1, true) ~= nil, bodies = tonumber(drops:match("B(%d+)")) or 0 }
	foes[key] = d
	return d
end

local catalog, byId
local TRADE = { cloth = true, leather = true, element = true, herb = true, ore = true }
-- One item foes drop, from the head of its line: what the lists need, nothing more.
local function lootEntry(id)
	local line = F.LOOT.items[id]
	local kind, q, lvl, name = line:match("^(%a+)|(%d+)|(%d+)|([^|]*)|")
	lvl = tonumber(lvl)
	if name == "" then name = nil end
	return { id = id, kind = kind, name = name, level = lvl > 0 and lvl or nil, quality = tonumber(q), drop = true, farm = line:find("|F%d") ~= nil }
end
-- { { id, kind, name, need (skill, gathered goods), level (about where it drops), node, prof } }
function F.catalog()
	if catalog then return catalog end
	catalog, byId = {}, {}
	local function add(e)
		if byId[e.id] then return end
		byId[e.id] = e
		catalog[#catalog + 1] = e
	end
	local G = NR.gathering
	for _, prof in ipairs({ 182, 186 }) do
		local plan = G and G.plan and G.plan(prof)
		for _, node in ipairs(plan and plan.nodes or {}) do
			if node.item and node.need then
				add({ id = node.item, kind = prof == 182 and "herb" or "ore", need = node.need, node = node, prof = prof,
					name = prof == 186 and (node.word:gsub("^Rich ", "") .. " Ore") or node.word })
			end
		end
	end
	for _, d in ipairs(DROPS) do add({ id = d[2], kind = d[1], name = d[3], level = d[4] }) end
	-- then the trade goods foes drop, and anything foes that stand in numbers drop, in id order so the
	-- list reads the same every time. The rest of the game's items (gear and odds and ends, thousands)
	-- stay unread until you search for one or the auction house has a price for it.
	if F.LOOT then
		local ids = {}
		for id, line in pairs(F.LOOT.items) do
			local k = line:match("^(%a+)|")
			if TRADE[k] or line:find("|F%d") then ids[#ids + 1] = id end
		end
		table.sort(ids)
		for _, id in ipairs(ids) do add(lootEntry(id)) end
	end
	-- what you looted on your own farms joins in, so the page knows it too
	for id in pairs(F.store().seen) do
		if not byId[id] then add({ id = id, kind = "other", name = "item " .. id }) end
	end
	return catalog
end
-- Any item at all: the listed goods first, then any item foes drop (read the first time it is asked).
local more = {}
function F.entry(id)
	F.catalog()
	local e = byId[id] or more[id]
	if e == nil and F.LOOT and F.LOOT.items[id] then e = lootEntry(id) more[id] = e end
	return e or nil
end
F.lootEntry = lootEntry
function F.forgetCatalog() catalog, byId, more = nil, nil, {} end

-- Search: every item the drop data knows whose name holds the words, plus the listed goods (herbs,
-- ore) that only the gathering files name. Best match first: names that start with it, then shorter names.
function F.find(text, out, limit)
	out = out or {}
	for k = #out, 1, -1 do out[k] = nil end
	text = (text or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
	if text == "" then return out end
	local pat = text:gsub("%p", "%%%0"):gsub("%a", function(c) return "[" .. c .. c:upper() .. "]" end)
	local seen = {}
	for id, line in pairs(F.LOOT and F.LOOT.items or {}) do
		if line:find("^%a+|%d+|%d+|[^|]*" .. pat) then out[#out + 1] = id seen[id] = true end
	end
	for _, e in ipairs(F.catalog()) do
		if not seen[e.id] and e.name and e.name:lower():find(text, 1, true) then out[#out + 1] = e.id end
	end
	local function score(id)
		local name = (F.entry(id) or {}).name or ""
		return (name:lower():find(text, 1, true) == 1 and 0 or 1000) + #name
	end
	local sc = {}
	for _, id in ipairs(out) do sc[id] = score(id) end
	table.sort(out, function(a, b) if sc[a] ~= sc[b] then return sc[a] < sc[b] end return a < b end)
	for k = #out, (limit or 200) + 1, -1 do out[k] = nil end
	return out
end

-- Items the page doesn't list on its own (gear, odds and ends) that an auction house addon has a
-- price for: they join the Items table. Worked out at most once a minute.
local extra, extraAt = {}, -999
function F.pricedMore()
	local t = GetTime and GetTime() or 0
	if t - extraAt < 60 and extraAt >= 0 then return extra end
	extraAt = t
	for k = #extra, 1, -1 do extra[k] = nil end
	F.catalog()
	for id in pairs(F.LOOT and F.LOOT.items or {}) do
		if not byId[id] and F.price(id, true) then extra[#extra + 1] = id end
	end
	table.sort(extra)
	return extra
end

-- Never the whole list at once (that was ~1,260 "does not exist" item lookups a minute after login): the
-- game's item lookup asks the server for any item it hasn't got, so a lookup over the whole list
-- asked for thousands. Now an item the game has not got is only asked for when its row is on
-- screen (F.info), and one the game says does not exist is never asked for again.
local dead = {}
function F.dead(id)
	if dead[id] then return true end
	local f = C_Item and C_Item.DoesItemExistByID
	if f then
		local ok, there = pcall(f, id)
		if ok and there == false then dead[id] = true return true end
	end
	return false
end
-- -> true / false when the client can say whether it holds the item, nil when it can't
local function cached(id)
	local f = C_Item and C_Item.IsItemDataCachedByID
	if not f then return nil end
	local ok, c = pcall(f, id)
	if ok then return c and true or false end
end

-- The name to sort by: the game's own when it already has it, else ours. Asks the game for nothing.
function F.name(id)
	local e = F.entry(id)
	local has = cached(id)
	local name = has and NR.itemInfo(id) or nil
	if not (name or e and e.name) and has ~= false then name = NR.itemInfo(id) end      -- no name in our data
	return name or (e and e.name) or ("item " .. id)
end

-- The game's own name, picture and quality, once it has them (asked for when not: one row on screen).
function F.info(id)
	local e = F.entry(id)
	local name, quality, icon
	if not F.dead(id) then
		local _
		name, _, quality, _, _, _, _, _, _, icon = NR.itemInfo(id)
		if not name and C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
	end
	if not icon then
		local f = (C_Item and C_Item.GetItemIconByID) or GetItemIcon
		if f then local ok, i = pcall(f, id) if ok then icon = i end end
	end
	return name or (e and e.name) or ("item " .. id), icon or "Interface\\Icons\\INV_Misc_QuestionMark", quality or (e and e.quality) or 1
end

-- An item's prices over time, oldest first: { { t = seconds, p = copper, q = listed or nil, day = true for a
-- day's low from DaylightRecipes } }. Read only for the item you look at.
local hist = {}
function F.history(id, out)
	out = out or hist
	for k = #out, 1, -1 do out[k] = nil end
	local cut = now() - F.DAYS * 86400
	local hours = {}
	for t, p, q in (F.store().h[id] or ""):gmatch("(%w+)%.(%w+)%.(%w*);") do
		local at = tonumber(t, 36) * 3600
		if at >= cut then
			out[#out + 1] = { t = at, p = tonumber(p, 36), q = q ~= "" and tonumber(q, 36) or nil }
			hours[math.floor(at / 86400)] = true
		end
	end
	local api = tbl(DaylightRecipes) and tbl(DaylightRecipes.API)
	if api and type(api.History) == "function" then
		local ok, days = pcall(api.History, id)
		for _, d in ipairs(ok and tbl(days) or {}) do
			if type(d) == "table" and type(d.day) == "number" and type(d.low) == "number" and d.low > 0 then
				local at = d.day * 86400 + 43200
				if at >= cut and not hours[d.day] then out[#out + 1] = { t = at, p = d.low, q = d.qty, day = true } end
			end
		end
	end
	table.sort(out, function(a, b) return a.t < b.t end)
	return out
end

-- The usual price (the middle of the last 14 days' dots), the lowest and highest, and the
-- change since the visit before the last, as a fraction (+0.12 is 12% up). nil where unknown.
local sorted = {}
function F.stats(id, pts)
	pts = pts or F.history(id)
	local from = now() - 14 * 86400
	for k = #sorted, 1, -1 do sorted[k] = nil end
	local lo, hi
	for _, d in ipairs(pts) do
		if d.t >= from then sorted[#sorted + 1] = d.p end
		lo = (not lo or d.p < lo) and d.p or lo
		hi = (not hi or d.p > hi) and d.p or hi
	end
	table.sort(sorted)
	local usual
	if #sorted >= 3 then
		local m = (#sorted + 1) / 2
		usual = math.floor((sorted[math.floor(m)] + sorted[math.ceil(m)]) / 2)
	end
	local change
	local n = #pts
	if n >= 2 and pts[n - 1].p > 0 then change = (pts[n].p - pts[n - 1].p) / pts[n - 1].p end
	return usual, lo, hi, change
end

-- ---------------------------------------------------------------- what to farm
-- A gathering round's pace. Before you have farmed: more nodes in a zone, a quicker loop, and
-- about 1.8 herbs or 1.6 ore a node. Once you have (8 nodes or more on your farms), your own pace
-- takes over: how much faster or slower than that you really went, and what a node really gave
-- you, carried over to every zone by how many nodes it has.
local PER_NODE = { herb = 1.8, ore = 1.6 }
local function model(count) return math.max(18, math.min(50, 14 + count / 5)) end
F.model = model

-- The most of one kind (herb or ore) a zone has: how packed it is.
local function densest(kind, map)
	local most = 0
	for _, e in ipairs(F.catalog()) do
		if e.kind == kind and e.node then
			for _, list in pairs(e.node.zones) do
				for _, z in ipairs(list) do if z[1] == map and z[2] > most then most = z[2] end end
			end
		end
	end
	return most
end

-- Your pace for a kind: how your nodes an hour compare with the plain guess (1 = the same), and
-- what a node gives you. nil until you have gathered enough on your farms.
-- `map`: the third answer says whether you have gathered this kind in that zone yourself.
function F.pace(kind, map)
	local nodes, items, expect = 0, 0, 0
	for key, z in pairs(F.paces()) do
		local k, map = key:match("^(%a+):(%d+)$")
		if k == kind and type(z) == "table" and (z[3] or 0) > 0 then
			nodes, items = nodes + z[1], items + z[2]
			expect = expect + model(densest(kind, tonumber(map))) * z[3] / 3600
		end
	end
	if nodes < 8 or expect <= 0 then return nil end
	return math.max(0.3, math.min(3, nodes / expect)), items / nodes, F.paces()[kind .. ":" .. tostring(map)] ~= nil
end

-- About how much gold an hour of gathering one thing brings in a zone with `count` of it, and
-- how that was worked out: "pace" (your own farms in zone `map`), "other" (your farms in other
-- zones) or "guess".
function F.guessHour(e, count, map)
	if not (e and PER_NODE[e.kind] and count and count > 0) then return nil end
	local worth = F.worth(e.id)
	if not worth then return nil end
	local factor, per, here = F.pace(e.kind, map)
	local how = factor and (here and "pace" or "other") or "guess"
	return math.floor(model(count) * (factor or 1) * (per or PER_NODE[e.kind]) * worth), how
end

-- Foes: how many you loot an hour. Before you have farmed foes, a steady 80 (a pull, the kill and
-- the looting, about 45 seconds), fewer for foes above your level; after 20 looted on your farms,
-- your own.
F.KILLS = 80
-- Over every zone, or (with `map`) in that zone alone; nil under 20 foes looted there.
function F.killPace(map)
	local kills, secs = 0, 0
	for key, z in pairs(F.paces()) do
		if key:find("^mob:") and type(z) == "table" and (not map or key == "mob:" .. map) then
			local k, got = z[1] or 0, z[2] or 0
			-- left out: a count that cannot fit its loot (none noted: kept before every body was counted)
			if got > 0 and got <= k * 6 then kills, secs = kills + k, secs + (z[3] or 0) end
		end
	end
	if kills < 20 or secs <= 0 then return nil end
	return kills * 3600 / secs
end
-- Kills an hour at one foe: your speed, and never more than come back there (each after its
-- respawn time). Also how it was worked out ("pace": measured in its zone; "other": your speed from
-- other zones; "guess"), and whether there being so few is what holds it.
function F.foeKills(m, level)
	level = level or (UnitLevel and UnitLevel("player")) or 60
	local here = F.killPace(m.map)
	local pace = here or F.killPace()
	local mine = pace or F.KILLS / (1 + 0.15 * math.max(0, (m.low + m.high) / 2 - level))
	local there = m.count * 3600 / m.respawn
	return math.max(1, math.floor(math.min(mine, there) + 0.5)), here and "pace" or pace and "other" or "guess", there < mine
end

F.THIN = 20      -- fewer up for sale than this: not something to count on selling
F.SELL = 30      -- of one thing an hour: what to count on selling when nothing says how many are up
-- the chance a kill of one of a foe's drops, leaning on your own kills
function F.dropChance(m, d) return (F.learned(m.id, d[1], d[2])) end

-- Nothing says how many are up for sale: does it look like a thing people buy all day? Not gear, a green, a
-- recipe, or an odd thing asked for at a hundred times what a vendor gives.
local function sellsOften(id, w, vend)
	local kind, q, name = (F.LOOT and F.LOOT.items[id] or ""):match("^(%a+)|(%d+)|%d+|([^|]*)")
	if not kind or TRADE[kind] then return true end
	return kind ~= "gear" and tonumber(q) < 2 and not name:find("^%a+: ") and (vend <= 0 or w < vend * 100)
end
-- What a kill of this foe is worth to count on, at `kills` an hour: grey loot and vendor goods, and
-- the auction price of what sells steadily, no more of one thing than can sell (coin is not
-- counted). A rare drop, or one the auction house barely has, counts at a vendor's price.
-- -> copper a kill, the drop that brings most, a rare one worth naming apart, grey loot brings most.
-- `out` (a table) is filled with what each drop brings a kill.
function F.foeWorth(m, kills, out)
	kills = kills or F.KILLS
	local sum, top, topV, rare, rareW = m.grey, nil, 0, nil, 0
	for _, d in ipairs(m.drops) do
		local id, c = d[1], F.dropChance(m, d)
		local w, from = F.worth(id)
		local n, v = kills * c / 100, 0                  -- how many of it an hour, and what they bring
		if w and from == "vendor" then v = n * w
		elseif w then
			local listed, vend = F.listed(id), F.vendorOf(id) or 0
			if n >= 1 and (listed and listed >= F.THIN or not listed and c >= 3 and sellsOften(id, w, vend)) then
				local sold = math.min(n, listed and listed / 4 or F.SELL)
				v = sold * w + (n - sold) * vend
			else
				v = n * vend
				if c < 10 and w - vend > rareW then rare, rareW = id, w - vend end
			end
		end
		v = v / kills
		if out then out[id] = v end
		sum = sum + v
		if v > topV then top, topV = id, v end
	end
	if rareW < math.max(2000, sum * kills / 4) then rare = nil end     -- not worth a mention
	return sum, top, rare, m.grey > topV
end
-- About how much gold an hour farming a foe brings in: -> the hour, "pace" or "guess", copper a kill,
-- the best drop, a rare one, kills an hour, held back by how few there are, grey loot brings most.
function F.foeHour(m, level)
	local kills, how, few = F.foeKills(m, level)
	local each, top, rare, grey = F.foeWorth(m, kills)
	return math.floor(each * kills), how, each, top, rare, kills, few, grey
end

-- One of your farms priced again today (the day's asking price is not kept for ever): what it came
-- to without a lucky find, its main goods, and the find. A find is one or two of a thing that made a
-- quarter of it or more: it counts at a vendor's price.
function F.farmValue(f)
	local top = f.top or {}
	local all, priced = (f.c or 0) + (f.o or 0), #top == 0
	for k = 1, #top, 2 do
		local w = F.worth(top[k])
		priced = priced or w ~= nil
		all = all + (w or 0) * top[k + 1]
	end
	if not priced then return f.v, nil, top[1] end         -- nothing can be priced now: as it was
	if not f.o then                                        -- kept before the rest was noted: what is left of its total,
		local odd = false                                     -- unless a find in it can't be priced now (it would come back as the rest)
		for k = 1, #top, 2 do
			local _, from = F.worth(top[k])
			odd = odd or top[k + 1] <= 2 and (from == nil or from == "vendor")
		end
		if not odd then all = math.max(all, f.v) end
	end
	local steady, lucky, main, mainV = all, nil, nil, -1
	for k = 1, #top, 2 do
		local id, n = top[k], top[k + 1]
		local w, from = F.worth(id)
		local v = (w or 0) * n
		if w and from ~= "vendor" and n <= 2 and v >= all / 4 then
			local vend = (F.vendorOf(id) or 0) * n
			steady, lucky, v = steady - v + vend, lucky or id, vend
		end
		if v > mainV then main, mainV = id, v end
	end
	return steady, lucky, main
end

-- Your best farm of an item: the gold an hour of the farm where it earned most, and that farm.
function F.yours(id)
	local best, at
	for _, f in ipairs(F.store().j) do
		for k = 1, #(f.top or {}), 2 do
			if f.top[k] == id and f.s and f.s > 0 then
				local hour = math.floor(f.v * 3600 / f.s)
				if not best or hour > best then best, at = hour, f end
			end
		end
	end
	return best, at
end

-- The skill you have in a profession (0 when you don't have it).
local function skill(prof)
	local P = NR.prof
	local all = P and P.professions and P.professions() or {}
	return all[prof] and all[prof].rank or 0
end
F.skill = skill

-- What is worth your time now, best first:
--   { kind = "farm", f = your latest farm of those goods there, hour (all of them, without lucky finds), lucky }
--   { kind = "gather", e, hour, map, count }       herbs and ore you can gather, at their best zone near you
--   { kind = "foe", m, hour, how, id, lucky, grey } foes around your level worth farming (id: their best drop)
--   { kind = "drop", e, worth }                     cloth, leather and elements worth looking out for
local picks = {}
F.ranked = {}              -- [farm] = its pick, for the pane
local function byHour(a, b) if a.hour ~= b.hour then return a.hour > b.hour end return a.m.id < b.m.id end
-- each side's home zones: a low level of the other side is not sent there
local HOME = { Alliance = "1426,1429,1431,1432,1433,1436,1437,1438,1439,", Horde = "1411,1412,1413,1420,1421," }
-- The usual level of a zone: the middle one of the foes that stand there in numbers (nil: none known).
local zoneLevel
local function levelOf(map)
	if not zoneLevel then
		local by = {}
		for key in pairs(F.LOOT and F.LOOT.foes or {}) do
			local m = F.foe(key)
			if m then
				local z = by[m.map] or { n = 0 }
				by[m.map] = z
				z[#z + 1], z.n = { (m.low + m.high) / 2, m.count }, z.n + m.count
			end
		end
		zoneLevel = {}
		for z, list in pairs(by) do
			table.sort(list, function(a, b) return a[1] < b[1] end)
			local at = 0
			for _, e in ipairs(list) do
				at = at + e[2]
				if at * 2 >= list.n then zoneLevel[z] = e[1] break end
			end
		end
	end
	return zoneLevel[map]
end
F.zoneLevel = levelOf
-- Silver, gold and truesilver stand now and then where tin, iron or mithril does: a find on those rounds, no round
local ALTERNATE = { [2775] = true, [2776] = true, [7911] = true }
function F.picks(level)
	for k = #picks, 1, -1 do picks[k] = nil end
	for k in pairs(F.ranked) do F.ranked[k] = nil end
	level = level or (UnitLevel and UnitLevel("player")) or 60
	-- your farms: every visit for the same goods in the same zone, taken together
	local seen = {}
	for _, f in ipairs(F.store().j) do
		if f.s and f.s > 0 then
			local v, lucky, main = F.farmValue(f)
			local key = (f.m or 0) .. ":" .. (main or 0)
			local it = seen[key]
			if not it then
				it = { kind = "farm", f = f, id = main, lucky = lucky, v = 0, s = 0, n = 0 }
				seen[key] = it
				picks[#picks + 1] = it
			end
			it.v, it.s, it.n = it.v + v, it.s + f.s, it.n + 1
			it.hour = math.floor(it.v * 3600 / it.s)
			F.ranked[f] = it
		end
	end
	local side = level < 30 and UnitFactionGroup and UnitFactionGroup("player")
	local enemy = side == "Horde" and HOME.Alliance or side == "Alliance" and HOME.Horde or ""
	local function theirs(map) return enemy:find(map .. ",", 1, true) ~= nil end
	local G = NR.gathering
	local mine = G and G.continent and here() and G.continent((here()))
	local cont = mine or "K"
	for _, e in ipairs(F.catalog()) do
		if e.prof and e.need <= skill(e.prof) and not ALTERNATE[e.id]
			and not (e.node and e.node.rare and e.kind == "herb") then      -- Black Lotus: luck, not a round
			local best                                                            -- the zone on your side of the sea with the most
			for _, z in ipairs(G.zonesOf(e.node, cont == "E" and "E" or "K", {})) do
				if not theirs(z[1]) and (levelOf(z[1]) or 0) <= level + 5 then best = z break end
			end
			local hour, how
			if best then hour, how = F.guessHour(e, best[2], best[1]) end
			if hour then picks[#picks + 1] = { kind = "gather", e = e, hour = hour, how = how, map = best[1], count = best[2], id = e.id } end
		end
	end
	-- foes around your level that stand in numbers, best few: your continent first
	local near, far = {}, {}
	local function fits(m) return m and m.high >= level - 5 and m.low <= level + 1 and not theirs(m.map) end
	for key in pairs(F.LOOT and F.LOOT.foes or {}) do
		local m = F.foe(key)
		if fits(m) then
			local hour, how, _, top, lucky, _, _, grey = F.foeHour(m, level)
			local id = top or (m.drops[1] and m.drops[1][1])
			if hour > 0 and id then
				local list = (not mine or G.continent(m.map) == mine) and near or far
				list[#list + 1] = { kind = "foe", m = m, hour = hour, how = how, id = id, lucky = lucky, grey = grey }
			end
		end
	end
	table.sort(near, byHour)
	table.sort(far, byHour)
	for k = 1, F.FOES or 8 do
		local it = near[k] or far[k - #near]
		if it then picks[#picks + 1] = it end
	end
	-- and the drops around your level that sell best
	local dropList = {}
	for _, e in ipairs(F.catalog()) do
		local farmable = not e.drop or e.farm                    -- drops from foes that stand in numbers
		if not e.prof and farmable and (e.level or 60) <= level + 3 and (e.level or 0) >= level - 22 then
			local w, from = F.worth(e.id)
			local here_, listed = not e.drop, F.listed(e.id)      -- a drop: one of the foes it farms from suits you
			for _, d in ipairs(e.drop and w and F.dropInfo(e.id).from or {}) do here_ = here_ or fits(F.foe(d[1])) end
			if w and from ~= "vendor" and here_ and not (listed and listed < F.THIN) then dropList[#dropList + 1] = { kind = "drop", e = e, worth = w, id = e.id } end
		end
	end
	table.sort(dropList, function(a, b) if a.worth ~= b.worth then return a.worth > b.worth end return a.id < b.id end)
	for k = 1, math.min(F.DROPS_SHOWN or 8, #dropList) do picks[#picks + 1] = dropList[k] end
	table.sort(picks, function(a, b)
		local RANK = { farm = 0, gather = 1, foe = 2, drop = 3 }
		local ra, rb = RANK[a.kind], RANK[b.kind]
		if ra ~= rb then return ra < rb end
		local va, vb = a.hour or a.worth or 0, b.hour or b.worth or 0
		if va ~= vb then return va > vb end
		return (a.id or 0) < (b.id or 0)
	end)
	return picks
end

-- The card's farm line and the strip's gold, on hover (moved here from Farm.lua: nothing at login).
function F.footTipFull()
	local _, _, _, r = F.current()
	if not r then
		local all, perHour, secs, t = F.gold()
		if not (all and all > 0) then return nil end
		local lines = {}
		if perHour then lines[#lines + 1] = ("About %s an hour"):format(F.coins(F.round(perHour))) end
		if t.coin > 0 then lines[#lines + 1] = ("%s in coin from foes"):format(F.coins(t.coin)) end
		if t.loot > 0 then lines[#lines + 1] = ("%s in loot, at its price"):format(F.coins(t.loot)) end
		if t.quest > 0 then lines[#lines + 1] = ("%s from quest rewards"):format(F.coins(t.quest)) end
		if type(t.items) == "table" then                  -- the best of what you picked up
			local best = {}
			for id, n in pairs(t.items) do best[#best + 1] = { id, n, n * (F.worth(id) or 0) } end
			table.sort(best, function(a, b) return a[3] > b[3] end)
			for k = 1, math.min(3, #best) do
				lines[#lines + 1] = ("  %d %s, about %s"):format(best[k][2], NR.itemInfo(best[k][1]) or "of something", F.coins(best[k][3]))
			end
		end
		lines[#lines + 1] = ("Over %d min of play; breaks left out."):format(math.floor(secs / 60 + 0.5))
		lines[#lines + 1] = "Loot is counted at its price, before you sell it."
		return lines
	end
	local lines, top = {}, {}
	for id, n in pairs(r.items) do top[#top + 1] = { id, n, n * (F.worth(id) or 0) } end
	table.sort(top, function(a, b) return a[3] > b[3] end)
	for k = 1, math.min(3, #top) do
		local where = F.VERDICT[F.verdict(top[k][1]) or ""]
		lines[#lines + 1] = ("%d %s, about %s%s"):format(top[k][2], NR.itemInfo(top[k][1]) or "of something", F.coins(top[k][3]), where and (" (" .. where .. ")") or "")
	end
	if r.coins > 0 then lines[#lines + 1] = ("%s in coin"):format(F.coins(r.coins)) end
	lines[#lines + 1] = "An estimate: loot at its price."
	return lines
end

-- Closing the auction house: a dot on each good's line from the freshest price there is.
local tidied = false
function F.tidy()
	tidied = true
	local s = F.store()
	local hour = math.floor(now() / 3600)
	for id, line in pairs(s.h) do
		local last = type(line) == "string" and line:match("(%w+)%.%w+%.%w*;$")
		if not last or hour - (tonumber(last, 36) or 0) >= F.DAYS * 24 then s.h[id] = nil end
	end
	for id, o in pairs(s.own) do
		if type(o) ~= "table" or now() - (o[3] or 0) >= F.DAYS * 86400 then s.own[id] = nil end
	end
	-- looted-anything lists from before only kept farms counted: start the list again
	local n = 0
	for _ in pairs(s.seen) do n = n + 1 end
	if n > 200 and not s.seenKept then s.seen = {} F.forgetGoods() end
	s.seenKept = true
end
function F.visitFull()
	if not tidied then F.tidy() end
	local function dot(id)
		local p, _, age = F.price(id, true)
		if p and (age == nil or age < 86400) then F.note(id, p, F.listed(id)) end
	end
	local goods = F.goods()
	for id in pairs(goods) do dot(id) end
	for s in F.FOE_GOODS:gmatch("%d+") do
		local id = tonumber(s)
		if not goods[id] then dot(id) end
	end
	if F.changed then F.changed() end
end
