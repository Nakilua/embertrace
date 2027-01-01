-- Embertrace Pages (loaded on demand): exactly where to get a thing, for the Professions page.
--   Q.ways(item)     every way to get a part (ProfParts.lua holds them), the best one for you first
--   Q.partWords      the best of them in one line: who, the town or camp, and where on the map
--   Q.partDetail     the pane about one part: every way as a row; a click sends the arrow there
--   Q.sourceRows     the same rows for a recipe: who teaches, sells or drops it
-- A place is named the way the game writes it over the minimap. Herbs and veins get their zone and the names of
-- the spots they grow at, never a mark on the map. Read one line at a time, when you look; nothing is kept at login.

local NR = _G.EmbertracePagesHost
if not NR or not NR.profBook or not NR.profBook.parts then return end
local P, Q, GA = NR.prof, NR.profBook, NR.gathering
local tint = Q.tint

-- ---------------------------------------------------------------- the words for a place
local function cap(s) return (s:gsub("^%l", string.upper)) end
local function plain(c) return ("%.0f"):format(c) end
local function me() return (UnitFactionGroup and UnitFactionGroup("player") or ""):sub(1, 1) end
local function level() return UnitLevel and UnitLevel("player") or 60 end
-- What to know before you set out (a level 5 was sent to Silithus without a word), or nil: a zone that begins more than
-- three levels above you, the other side's land, the sea on the way.
Q.ABOVE = 3
-- `short`: the first of these alone, where the room is small.
local function heed(s, short)
	local lo, hi, who = NR.landOf(s.map)
	local w = {}
	if lo and not s.inside and lo > level() + Q.ABOVE and not (s.kind == "drop" and (s.low or 0) > level() + 2) then w[1] = ("level %d to %d"):format(lo, hi) end
	if who and who ~= me() then w[#w + 1] = who == "A" and "Alliance land" or "Horde land" end
	if s.sea and s.map then w[#w + 1] = "over the sea" end
	return #w > 0 and (short and w[1] or table.concat(w, ", ")) or nil
end
Q.heed = heed
-- The other side's guarded home somebody stands in, or the door of a dungeon (the arrow led a level 18 to the door of
-- Ragefire Chasm, through all of Orgrimmar's guards): its name, or nil. Nobody is ever led there.
local CAPITAL = { [1453] = "A", [1455] = "A", [1457] = "A", [1454] = "H", [1456] = "H", [1458] = "H" }
function Q.walled(s)
	if not (s and s.map and s.x and s.y) then return nil end
	local foe = me() == "A" and "H" or "A"
	if CAPITAL[s.map] == foe then return P.placeName(s.map) or "their capital" end
	local world = NR.travel and NR.travel.world
	for tx, ty, r, name in (";" .. (NR.towns or "")):gmatch(";" .. s.map .. ",([%d.]+),([%d.]+),(%d+)," .. foe .. ",([^;]+)") do
		local c, x, y = world(s.map, s.x, s.y)
		local _, wx, wy = world(s.map, tonumber(tx), tonumber(ty))
		if c and wx and (wx - x) ^ 2 + (wy - y) ^ 2 < tonumber(r) ^ 2 then return name end
	end
	return nil
end
-- Where a recipe comes from, whoever stands behind the other side's walls last.
function Q.sources(id, r)
	local src = P.sources(id, r)
	local out = {}
	for i = #src, 1, -1 do
		src[i].wall = Q.walled(src[i])
		if src[i].wall then table.insert(out, 1, table.remove(src, i)) end
	end
	for _, s in ipairs(out) do src[#src + 1] = s end
	return src
end
-- Can the recipe itself be had at the auction house? Not one that binds to whoever picks it up.
function Q.canBuyRecipe(r)
	local held = NR.profNotes and NR.profNotes.bound or ","
	return r and r[12] and not held:find("," .. r[12] .. ",", 1, true) and true or false
end
-- What `n` of a thing cost at `price` each. Vials, water and spices are sold five at a time: nobody can buy three.
function Q.pay(item, n, price)
	local _, five = (NR.profNotes and NR.profNotes.pack or ""):find("," .. item .. "=", 1, true)
	five = five and tonumber(NR.profNotes.pack:match("^%d+", five + 1))
	return (five and math.ceil(n / five) * five or n) * price
end
-- "The Crossroads, The Barrens", or the zone alone where the ground has no name of its own or the room is short
function Q.placeOf(s, short)
	local at, zone = s.spot, s.place
	local care = zone and heed(s, short)
	if care then zone = ("%s (%s)"):format(zone, care) end
	if s.inside or not at or at == "" or at == s.place or short and zone then return zone end
	return cap(at) .. (zone and ", " .. zone or "")
end
function Q.coordsOf(s) return s.x and s.y and not s.inside and s.map and plain(s.x) .. ", " .. plain(s.y) or nil end
-- both, in ink
function Q.spotWords(s, short)
	local skin, place, at = NR.skin(), Q.placeOf(s, short), Q.coordsOf(s)
	return (place and tint(skin.words.place, place) or "") .. (at and tint(skin.sub, (place and "  " or "") .. at) or "")
end
function Q.percent(c) if c < 0.005 then return "Under 0.01%" end return (c >= 10 and ("%.0f%%") or c >= 1 and ("%.1f%%") or ("%.2f%%")):format(c):gsub("%.0+%%", "%%") .. "" end

-- ---------------------------------------------------------------- the ways to get a part
local function lineOf(kind, key, more)
	local text = more or NR.profParts
	if not text then return end
	local _, b = text:find("\n" .. kind .. "|" .. key .. "|", 1, true)
	return b and text:sub(b + 1, (text:find("\n", b + 1, true) or 0) - 1) or nil
end
local function unit(key)
	local name, side, lo, hi, rank, map, x, y, at, when = (lineOf("U", key) or NR.profNotes and lineOf("U", key, NR.profNotes.way) or ""):match("^([^|]*)|(%u)|(%d+)|(%d+)(%l?)|([^|]*)|([^|]*)|([^|]*)|([^|]*)|?(.*)$")
	if not name then return end
	map = tonumber(map)
	local door = at:match("^@(.*)$") or not map and at or nil          -- a dungeon: the spot on the map is its way in
	return { npc = tonumber(key), name = name, side = side, low = tonumber(lo), high = tonumber(hi), map = map, x = tonumber(x), y = tonumber(y),
		place = door or P.placeName(map), spot = not door and at ~= "" and at or nil, inside = door,
		elite = rank ~= "" and (rank == "r" and "rare" or "elite") or nil, when = when ~= "" and when or nil }
end
-- Tools a vendor sells and ProfParts.lua has no row for (the hammer read "I don't know where yet" beside its price):
-- everybody who sells weak flux has them, but the ones who only deal in ore and metal have no hammer. By name: the numbers
-- in ProfParts.lua are its own. { price, not these, only these, name }.
local FLUX = 2880
local HANDY = { [2901] = { 10, nil, nil, "Mining Pick" },
	[5956] = { 18, ",Karm Ironquill,Kurm Stonehoof,Gorina,Dalaran Miner,Golnir Bouldertoe,Sarah Killian,Brooke Stonebraid,Messana Crestwind,Aedi Thriceforged,Daeann Steelwind,", nil, "Blacksmith Hammer" },
	[7005] = { 10, nil, ",Tharynn Bouden,Amy Davenport,Gina MacGregor,Banalash,Nerrist,Drake Lindgren,Edna Mullby,Drac Roughcut,Abigail Shiel,Zora Guthrek,George Candarte,Rikqiz,Tunkk,Blixrez Goodstitch,Ranik,Kalldan Felmoon,Qia,Masat T'andr,", "Skinning Knife" } }
-- The row of a thing: how ProfParts.lua says it can be had, else what the crafts' own data knows, else a craft that makes it.
local function rowOf(item)
	local row = lineOf("I", item) or NR.profNotes and lineOf("I", item, NR.profNotes.way)
	local t = not row and HANDY[item]
	if t then
		local out = {}
		for u in (lineOf("I", FLUX) or ""):match("^v?([%dl,]*)"):gmatch("%d+") do
			local name = "," .. ((lineOf("U", u) or ""):match("^[^|]*") or "") .. ","
			if not (t[2] and t[2]:find(name, 1, true)) and (not t[3] or t[3]:find(name, 1, true)) then out[#out + 1] = u end
		end
		return #out > 0 and "v" .. table.concat(out, ",") or ""
	end
	if not row then          -- (a rod, a spanner: made by one of the crafts that are read already)
		local at, line
		for id, p in pairs(NR.profs or {}) do
			for _, r in pairs(type(p) == "table" and p.recipes or {}) do if r[8] == item and (not at or r[2] < at) then at, line = r[2], id end end
		end
		return at and ("m%d:%d"):format(line, at) or ""
	end
	return row
end
function Q.priceOf(item) return HANDY[item] and HANDY[item][1] or P.price(item) end          -- (a tool: the seller's price, never the auction house's)
-- True for what a vendor sells for good, at a price we know.
function Q.sold(item)
	if HANDY[item] then return true end
	for _, p in pairs(NR.profs or {}) do if p.vendor and (p.vendor[item] or 0) > 0 then return true end end
	return false
end
local function mine(side) return side == "B" or side == (UnitFactionGroup and UnitFactionGroup("player") or ""):sub(1, 1) end
local function foe(s) return s.side == "B" or not mine(s.side) end          -- nobody can fight their own
local function list(names) return names ~= "" and (names:gsub("/", ", ")) or nil end
-- as many of the names as fit in `most` letters, and never less than one
local function some(names, most)
	while names and #names > most and names:find(", ", 1, true) do names = names:match("^(.*), ") end
	return names
end

-- what comes first: { group, then what is too much for you, then what is over the sea, then the order it was written in }
-- what a thing that lies out in the world takes: a herb, a vein, a school of fish, a clam; the rest is just picked up
local LYING = {}
for line, ids in pairs({ [GA.HERB] = "2452 249274 249399 249424", [GA.MINING] = "1529 2772 2775 2835 2836 2838 3858 7912 9262 10620 12361 12363 12364 12365 12799 12800 19774 249391 249425 249426",
	fish = "6358 6359 6522 13422 21071 21153", clam = "4611 4655 5503 5504" }) do for id in ids:gmatch("%d+") do LYING[tonumber(id)] = line end end
-- stones come out of a vein: the skill of the vein (Mining 1 was told to mine Dense Stone)
local STONE = { [2835] = 1, [2836] = 65, [2838] = 125, [7912] = 175, [12365] = 245 }
-- a gem turns up in a vein once in a hundred: nobody goes out for one, the auction house has it
local GEM = { [774] = "copper", [818] = "copper", [1210] = "tin", [1705] = "tin", [1206] = "silver", [1529] = "iron", [3864] = "gold", [7909] = "truesilver", [7910] = "truesilver",
	[12361] = "rich thorium", [12363] = "rich thorium", [12364] = "rich thorium", [12799] = "rich thorium", [12800] = "thorium" }
Q.GEM, Q.LEAST = GEM, 2          -- a chance under this is no way to get anything
local GROUP = { vendor = 1, node = 2, skin = 3, hides = 3.2, drop = 4, wide = 5, fish = 6, gear = 0.5, make = 8, quest = 9, box = 9, told = 1.5, theirs = 10 }
local kept, keptFor = {}, nil
-- The order: the kind of way; never the other side's home while there is another; what your skill allows
-- before what it doesn't; then how much of an errand it is.
local function before(a, b)
	if a.g ~= b.g then return a.g < b.g end
	if (a.away or false) ~= (b.away or false) then return not a.away end
	if (a.unable or false) ~= (b.unable or false) then return not a.unable end
	if (a.elite == "rare") ~= (b.elite == "rare") then return b.elite == "rare" end          -- (there only now and then)
	if (a.top or false) ~= (b.top or false) then return a.top or false end
	if a.cost ~= b.cost then return a.cost < b.cost end
	return a.n < b.n
end
-- How much of an errand a way is, in yards, so that the walk and the work count alike. Killing for twenty of a part that one in
-- three has is a walk of about 13000 yards; what is above you costs 10000 and 6000 a level more (the lowest first, and
-- a level or two too much rather than the sea); what takes a group far more; a zone with six of something is no place to
-- gather it. The other side's low lands count like a long way round.
local WORK, HARD, OVER, GROUPED, FEW_NODES, FOE = 400000, 10000, 6000, 60000, 150000, 20000
local function errand(w)
	local far, yards = 0, nil
	if w.map then far, yards = NR.shop.trip(w.map, w.x or 50, w.y or 50, w.inside) end
	if w.map or w.inside then w.far, w.sea = yards, not yards and w.map ~= nil end
	if w.inside and not w.map then far = 2e5 end
	local _, _, who, home = NR.landOf(w.map)
	if who and who ~= me() and not home then far = far + FOE end
	if w.kind == "skin" or w.kind == "drop" then
		local over = math.max(0, (w.low or 1) - level() - 2)
		far = far + WORK / math.max(w.chance > 0 and w.chance or w.guess or 50, 0.5) + (over > 0 and HARD + over * OVER or w.hard and GROUPED or 0)
	elseif w.kind == "node" then far = far + FEW_NODES / math.max(1, w.count or 1) + (w.hard and 2 * HARD or 0)
	elseif w.kind == "fish" then far = far + WORK / math.max(w.chance or 5, 1) + (w.hard and HARD or 0) end
	return far
end
-- the sellers stay sorted by how far they are as you ride on; weighed again only when you moved
local function nearer(ways)
	local _, x, y = NR.shop.here()
	local at = ("%.1f:%.1f"):format(x or 0, y or 0)
	if ways.at == at then return ways end
	ways.at = at
	for _, w in ipairs(ways) do if w.kind == "vendor" then w.cost = errand(w) end end
	table.sort(ways, before)
	return ways
end
function Q.ways(item)
	local here = NR.shop.here()          -- (inside a dungeon: its door)
	local key = (here or 0) .. ":" .. level() .. ":" .. me()
	for _, m in ipairs(Q.professions()) do key = key .. ":" .. m.id .. "=" .. ((m.on or not m.choose) and m.rank or 0) end
	if key ~= keptFor then kept, keptFor = {}, key end
	if kept[item] then return kept[item][1] and kept[item][1].kind == "vendor" and nearer(kept[item]) or kept[item] end
	local out = {}
	local row, best = rowOf(item), Q.bestZone(item)
	local function add(w) w.n = #out + 1 out[w.n] = w return w end
	local theirs
	for bit in row:gmatch("[^;]+") do
		local k, rest = bit:sub(1, 1), bit:sub(2)
		if k == "v" then
			for u, few in rest:gmatch("(%d+)(l?)") do
				local s = unit(u)
				if s and s.map and P.meets(s) then
					s.kind, s.few = "vendor", few == "l" or nil
					s.late = P.late(s)
					add(s)
				elseif s and s.map then theirs = mine("A") and "H" or "A" end
			end
		elseif k == "s" or k == "d" or k == "b" then
			local u, c, box = rest:match("^(%d+):([^:]*):?(.*)$")
			local s = unit(u)
			if s and foe(s) then
				s.kind, s.chance = k == "s" and "skin" or "drop", tonumber(c) or 0
				s.box = k == "b" and box or nil
				s.hard = s.low > level() + (s.elite and -12 or 2) or s.inside and true or false          -- (above you, or not to be done alone)
				add(s)
			end
		elseif k == "n" or k == "f" then
			local map, c, spots = rest:match("^(%d+):([^:]*):(.*)$")
			map = tonumber(map)
			local s = add({ kind = k == "n" and "node" or "fish", map = map, name = P.placeName(map) or "A new zone", place = P.placeName(map), spots = list(spots), zone = true })
			s[k == "n" and "count" or "chance"] = tonumber(c)
			s.line = k == "n" and (P.HERB_SKILL[item] and GA.HERB or LYING[item]) or nil
			s.item = item
			local lo, _, who = NR.landOf(map)
			local safe = (lo or 1) <= level() + Q.ABOVE and (not who or who == me())
			s.hard = (lo or 1) > level() + Q.ABOVE
			s.top = map == best and safe and (s.count or 0) >= 20 and P.yards(map, 50, 50) and true or nil          -- (the zone the page names for it, where that is sane)
		elseif k == "w" or k == "e" or k == "z" then
			local lo, hi = rest:match("^(%d+)%-(%d+)$")
			add({ kind = k == "w" and "wide" or k == "z" and "hides" or "gear", low = tonumber(lo), high = tonumber(hi) })
		elseif k == "m" then
			local line, at = rest:match("^(%d+):(%d+)$")
			add({ kind = "make", line = tonumber(line), at = tonumber(at), name = P.nameOf(tonumber(line)) or "a profession" })
		elseif k == "q" then
			local u, title = rest:match("^(%d*):(.*)$")
			local s = u ~= "" and unit(u) or {}
			s.kind, s.giver, s.title = "quest", s.name, title
			add(s)
		elseif k == "c" then add({ kind = "box", name = rest })
		elseif k == "x" then
			local name, small = rest:match("^(.-)/(.*)$")
			add({ kind = "told", name = name, small = small })
		end
	end
	for _, w in ipairs(out) do w.wall = not w.zone and Q.walled(w) or nil end
	-- something only its makers have, or that enemies drop once in a blue moon, is made first
	if #out == 0 and theirs then add({ kind = "theirs", side = theirs }) end
	local sure = false
	local most = 0          -- (a beast whose chance nobody counted: as good as the others)
	for _, w in ipairs(out) do if w.kind == "skin" then most = math.max(most, w.chance) end end
	for _, w in ipairs(out) do if w.kind == "skin" and w.chance == 0 and most > 0 then w.guess = most * 0.8 end end
	local straight, boxed = 0, 0          -- a pearl comes from clams, not from the one troll that carries it
	for _, w in ipairs(out) do if w.kind == "drop" and not w.hard and w.elite ~= "rare" then if w.box then boxed = math.max(boxed, w.chance) else straight = math.max(straight, w.chance) end end end
	for _, w in ipairs(out) do if w.wall then elseif w.kind == "vendor" and not w.few and not w.late or w.kind == "node" or w.kind == "skin" or w.kind == "hides" or w.kind == "fish" and w.chance and w.chance >= 5 or w.kind == "drop" and w.chance >= 5 and not w.elite then sure = true end end
	local grows = false          -- a vendor with a handful of something you gather or skin is no place to stock up
	for _, w in ipairs(out) do if w.kind == "node" or w.kind == "skin" then grows = true end end
	for _, w in ipairs(out) do
		local _, _, who, home = NR.landOf(w.map)
		w.away = w.kind ~= "vendor" and not w.inside and home and who ~= me() or nil
		w.unable = Q.lacks(w) and true or nil
		w.rare = w.kind == "drop" and not w.box and w.chance > 0 and w.chance < Q.LEAST or nil
		w.g = w.wall and 9.6 or w.kind == "make" and (Q.canMake(w) and not grows and 1.7 or not sure and 0) or w.late and 8.5 or w.rare and 7.5 or w.kind == "vendor" and grows and 5.5 or w.few and 3.9 or w.kind == "fish" and (w.chance or 100) >= 5 and 1.5
			or w.kind == "node" and who and who ~= me() and boxed >= straight and boxed > 0 and 3.7      -- (clams on their shore: after who carries the same meat on yours)
			or w.box and boxed >= straight and 3.5 or w.kind == "skin" and w.chance > 0 and w.chance < 5 and 5 or GROUP[w.kind]
		w.cost = errand(w)
	end
	table.sort(out, before)
	kept[item] = out
	return out
end

-- What you have to be able to do for it: skin the beast, pick the herb, mine the vein. True when you can, or when
-- it takes nothing; else false and the craft it takes, with the skill when you have the craft and not enough of it.
local function skillFor(w, line)
	if line == GA.SKIN then return w.low and w.low > 0 and GA.skinNeed(w.low) or 1 end
	if line == GA.HERB and P.HERB_SKILL[w.item] then return P.HERB_SKILL[w.item] end
	if line == GA.FISH then
		local plan = GA.plan(line)
		return math.max(1, plan and plan.fish[w.map] or 1)
	end
	if STONE[w.item] then return STONE[w.item] end
	local need
	local plan = GA.plan(line)
	for _, node in ipairs(plan and plan.nodes or {}) do if node.item == w.item and (not need or node.need < need) then need = node.need end end
	return need or 1
end
-- The craft you lack for a way, with the skill when you have the craft and not enough of it; nil when nothing is lacking.
function Q.lacks(w)
	local line = (w.kind == "skin" or w.kind == "hides") and GA.SKIN or w.kind == "gear" and 333 or (w.kind == "fish" or w.line == "fish") and GA.FISH
		or w.kind == "node" and type(w.line) == "number" and w.line
	if not line then return nil end
	for _, m in ipairs(Q.professions()) do
		if m.id == line and (m.on or not m.choose) then
			local need = line == 333 and 1 or skillFor(w, line)
			return (m.rank or 0) < need and ("%s %d"):format(P.nameOf(line), need) or nil
		end
	end
	return P.nameOf(line) or "a profession"
end
-- Can you go and get it like that, as you are? Else false and what it takes, in words.
function Q.canGet(w)
	if w and w.wall then return false, "a way past the guards" end
	local craft = w and (Q.lacks(w) or Q.tough(w) and (w.low > level() + 2 and "level " .. w.low - 2 or "a group"))
	if craft then return false, craft end
	return true
end
-- something another craft makes, that you can make yourself
local function canMake(w)
	for _, m in ipairs(w and w.kind == "make" and Q.professions() or {}) do if m.id == w.line and m.rank >= w.at then return true end end
	return false
end
Q.canMake = canMake
-- How you get a part, as the kind of thing you do for it: the headings of the shopping list go by these too.
--   vendor, skin, herb, ore, find, kill, clam, fish, house (the auction house: nothing you can do yourself), odd
local HOW = { vendor = "vendor", house = "house", skin = "skin", hides = "skin", drop = "kill", wide = "kill", fish = "fish", gear = "odd", quest = "odd", box = "odd", told = "odd" }
-- True for what turns up so seldom that the auction house is the way: gems, and what the first in the list has once in fifty.
function Q.luck(item, w) return Q.canBuy(item) and (GEM[item] and w.kind ~= "vendor" or w.rare) and true or false end
function Q.wayOf(item)
	local w = Q.ways(item)[1]
	if not w then return "house" end
	if w.wall or Q.lacks(w) or Q.luck(item, w) then return "house", w end
	if w.kind == "node" then return w.line == GA.HERB and "herb" or w.line == GA.MINING and "ore" or w.line or "find", w end
	return w.box and "clam" or HOW[w.kind] or "house", w
end
-- Can other players sell it to you? Not what binds to whoever picks it up.
local bound
function Q.canBuy(item)
	bound = bound or lineOf("B", "bound") or ","
	return not bound:find("," .. item .. ",", 1, true)
end
-- True for what you can go and get yourself and can buy at the auction house as well: the page says both.
function Q.orBuy(item)
	if not Q.canBuy(item) then return false end
	local how, w = Q.wayOf(item)
	if not w or how == "house" then return false end
	return how ~= "vendor" or w.few or w.late or false
end
-- the words for it beside the way: what it costs to buy `n` of them, when a price is known
function Q.buyWords(item, n)
	local at = P.price(item)
	return at and "or buy: " .. Q.coins(Q.pay(item, math.max(1, n or 1), at)) or "or buy it"
end
local WAY = { vendor = "a vendor", skin = "skin beasts", herb = "pick herbs", ore = "mine veins", find = "find it", kill = "kill enemies", clam = "open clams", fish = "fish", house = "auction house" }
local OR = { vendor = "vendor or buy", skin = "skin or buy", herb = "pick or buy", ore = "mine or buy", find = "find or buy", kill = "kill enemies or buy", clam = "clams or buy", fish = "fish or buy" }
local ODD = { gear = "disenchant", quest = "quest", box = "open boxes", told = "find" }
function Q.wayWord(item)
	local how, w = Q.wayOf(item)
	if not Q.canBuy(item) then return w and w.kind == "make" and (canMake(w) and "make it" or "made by players") or "farm only" end
	if canMake(w) then return w.line == GA.MINING and "smelt or buy" or "make or buy" end
	if Q.orBuy(item) then return OR[how] or (ODD[w.kind] or "find") .. " or buy" end
	return WAY[how] or "auction house"
end

-- An enemy you can't do as you are, in words, or nil. (An elite far below you is one like any other.)
function Q.tough(w)
	if not (w.hard and (w.kind == "drop" or w.kind == "skin")) then return nil end
	return w.low > level() + 2 and "Above your level" or "Bring a group"
end
-- Who and where, for a narrow row: the spot goes first, then the name, for small letters nobody can read.
local ROOM = 42
local function letters(s) return #(s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function whoWhere(verb, w, tight)
	local name = verb .. w.name .. "  "
	local words = name .. Q.spotWords(w, tight)
	if not tight or letters(words) <= ROOM then return words end
	local place = tint(NR.skin().words.place, Q.placeOf(w, true) or "")
	return letters(place) > 0 and (letters(name .. place) <= ROOM and name .. place or place) or words
end
-- How to get `n` of a thing you were asked to bring, for any other page (NR.profBook.howToGet): the words this page has for it, how
-- many are still missing (0: you have them), and a button to whoever has it, or nil.
function Q.howToGet(item, n)
	local bags, got = P.owned(item)
	local short = math.max(0, (n or 1) - got)
	if short == 0 then return got > bags and bags < (n or 1) and "Some of it is in your bank" or "You have it", 0, nil end
	local words, w = Q.partWords(item)
	local go = w and not w.zone and Q.canGet(w) and Q.takeMe(w, Q.TO[w.kind] or "Take me there") or nil
	return words, short, go
end
-- The best way in one line, for a row under the part's name; and the way itself. `tight`: the zone without the town.
function Q.partWords(item, tight, few)
	local w, skin = Q.ways(item)[1], NR.skin()
	if not w then
		if Q.sold(item) then return "A vendor in a town sells it", nil end          -- (never "I don't know" beside a vendor's price)
		return Q.canBuy(item) and (P.price(item) and "Auction house" or "Nobody has told me yet. Try the auction house") or "Nobody has told me where yet", nil
	end
	if w.wall then return Q.canBuy(item) and "Auction house" or "Only inside " .. w.wall, w end
	local ink = skin.words.place
	local craft = Q.lacks(w)
	local buy = Q.canBuy(item)
	if Q.luck(item, w) then return GEM[item] and ("Auction house, now and then in %s veins"):format(GEM[item]) or "Auction house, now and then from enemies", w end
	if craft then return (buy and "Auction house, or with %s" or "Only with %s"):format(craft), w end
	local care = w.zone and Q.heed(w, tight)
	care = care and tint(ink, (" (%s)"):format(care)) or ""
	if w.kind == "vendor" and w.late then return w.name .. "  " .. tint(ink, Q.placeOf(w, true) or "") .. tint(skin.sub, "  " .. w.when), w
	elseif w.kind == "vendor" and w.few then return tight and "Only a few, " .. tint(ink, Q.placeOf(w, true) or "") or w.name .. ", a few at a time  " .. Q.spotWords(w), w
	elseif w.kind == "vendor" then return whoWhere("", w, tight), w
	elseif w.kind == "node" then return (w.line == GA.HERB and "Pick it in " or w.line == GA.MINING and "Mine it in " or w.line == "fish" and "Fish in " or w.line == "clam" and "Clams in " or "Found in ") .. tint(ink, w.name) .. care .. (w.spots and care == "" and ": " .. some(w.spots, few or tight and 1 or 99) or ""), w
	elseif w.kind == "fish" then return "Fish in " .. tint(ink, w.name) .. care .. (w.spots and care == "" and ": " .. some(w.spots, few or tight and 1 or 99) or ""), w
	elseif Q.tough(w) then return Q.tough(w) .. (tight and ", " or (": %s, "):format(w.name)) .. tint(ink, tight and w.place or Q.placeOf(w, true) or "far away"), w          -- (the levels stand in the pane)
	elseif w.box then return whoWhere(w.box .. " from ", w, tight), w
	elseif w.kind == "theirs" then return ("Only the %s can buy it"):format(w.side == "A" and "Alliance" or "Horde") .. (P.price(item) and ", or the auction house" or ""), w
	elseif w.kind == "skin" or w.kind == "drop" then return whoWhere(w.kind == "skin" and "Skin " or "Kill ", w, tight), w
	elseif w.kind == "hides" then return ("Skin many beasts, level %d to %d"):format(w.low, w.high), w
	elseif w.kind == "wide" then return ("Many enemies, level %d to %d"):format(w.low, w.high), w
	elseif w.kind == "gear" then return ("Disenchant green gear, item level %d to %d"):format(w.low, w.high), w
	elseif w.kind == "make" then
		if not buy then return canMake(w) and "Make it yourself" or ("Only made with %s"):format(w.name), w end
		if canMake(w) then return w.line == GA.MINING and "Smelt it yourself, or the auction house" or "Make it yourself, or the auction house", w end
		return w.line == GA.MINING and "Auction house, or smelted by a miner" or ("Auction house, or made with %s"):format(w.name), w
	elseif w.kind == "quest" then return "Quest: " .. w.title, w
	elseif w.kind == "told" then return w.name .. ", " .. (w.small:gsub("^%u", string.lower)), w end
	return "Found inside " .. w.name, w
end

-- The same line under a heading that already says how: the beast, the zone or the maker alone.
function Q.underHead(words)
	local rest = words:match("^Auction house, or (.*)$")
	if rest then
		return rest:find("^with ") and "Or get it " .. rest or rest:find(" it yourself$") and "Or " .. rest or cap(rest)
	end
	local now = words:match("^Auction house, (now and then .*)$")
	if now then return cap(now) end
	local own = words:match("^(.* it yourself), or the auction house$")
	if own then return "Or " .. own:sub(1, 1):lower() .. own:sub(2) end
	return words == "Auction house" and "" or words:match("^Skin (%u.*)$") or words:match("^Kill (%u.*)$") or words:match("^Pick it in (.*)$") or words:match("^Mine it in (.*)$") or words
end

-- ---------------------------------------------------------------- rows for the pane
local LEAD = "Click and the arrow takes you there"
local function leads(s, label)
	local b = Q.takeMe(s, label or LEAD)
	return b and b.fn or nil, b and (b.label == label and LEAD or b.label) or nil
end
local function levels(w) return w.low and w.low > 0 and ("Level %s"):format(w.low == w.high and w.low or w.low .. " to " .. w.high) .. (w.elite and " " .. w.elite or "") or nil end
local function wayRow(w)
	local skin = NR.skin()
	local r = { who = true, name = w.name, ink = skin.text, small = "" }
	if w.kind == "vendor" or w.kind == "skin" or w.kind == "drop" then
		local lv = w.when or w.few and "only a few at a time" or w.kind ~= "vendor" and levels(w)
		r.small = tint(skin.words.place, Q.placeOf(w) or "") .. (lv and tint(skin.sub, "  " .. lv) or "") .. (w.box and tint(skin.sub, "  " .. w.box) or "")
		r.less = w.when and { tint(skin.words.place, Q.placeOf(w, true) or "") .. tint(skin.sub, "  " .. w.when), tint(skin.sub, w.when) } or { tint(skin.words.place, Q.placeOf(w) or ""), tint(skin.words.place, Q.placeOf(w, true) or "") }
		r.n, r.nTone = Q.coordsOf(w) or w.inside and "inside" or nil, "soft"
		r.price = w.chance and w.chance > 0 and Q.percent(w.chance) .. (w.kind == "skin" and " chance" or " a kill") or nil
		r.go, r.tip = leads(w)
	elseif w.kind == "node" or w.kind == "fish" then
		local care = Q.heed(w)
		r.name = w.name .. (care and (" (%s)"):format(care) or "")
		r.ink, r.small = skin.words.place, some(w.spots, 46) or "all over"
		r.n, r.nTone = w.count and ("%d spots"):format(w.count) or w.chance and Q.percent(w.chance) or nil, "soft"
		local m, x, y = GA.spot(w.map)
		local b = Q.leadButton(LEAD, m, x, y, w.name, true)
		r.go, r.tip = b and b.fn, b and b.label
	elseif w.kind == "hides" then r.name, r.small = "Skin many beasts", ("Now and then, level %d to %d"):format(w.low, w.high)
	elseif w.kind == "wide" then r.name, r.small = "Many different enemies", ("Now and then, level %d to %d"):format(w.low, w.high)
	elseif w.kind == "gear" then r.name, r.small = "Disenchant green gear", ("Item level %d to %d"):format(w.low, w.high)
	elseif w.kind == "make" then
		r.name, r.small = w.line == GA.MINING and "Smelt it" or "Make it", ("%s, from skill %d"):format(w.name, w.at)
	elseif w.kind == "quest" then
		r.name, r.small = w.title, "Quest" .. (w.giver and " from " .. w.giver or "") .. (Q.placeOf(w) and "  " .. tint(skin.words.place, Q.placeOf(w)) or "")
		r.n, r.go, r.tip = Q.coordsOf(w), leads(w)
	elseif w.kind == "told" then r.name, r.small = w.name, w.small
	elseif w.kind == "theirs" then r.name, r.small = ("Only the %s can buy it"):format(w.side == "A" and "Alliance" or "Horde"), "The auction house may have it"
	else r.name, r.small = w.name, "Found inside" end
	return r
end

-- Who has a recipe, for the head of its pane: at most `most` rows, and how many more there are.
function Q.sourceRows(src, most)
	local skin, rows, left = NR.skin(), {}, 0
	local ink = skin.words.place
	for _, s in ipairs(src) do
		if s.name or s.title or s.kind == "world" or s.kind == "dungeon" then
			if #rows >= most then left = left + 1
			else
				local r = { who = true, name = s.name or s.title or s.first and "Dungeon bosses" or "A rare find", ink = skin.text, n = Q.coordsOf(s) or s.inside and "inside" or nil, nTone = "soft" }
				local place = Q.placeOf(s)
				r.small, r.less = place and tint(ink, place) or "", place and { tint(ink, Q.placeOf(s, true)) } or nil
				if s.kind == "quest" then r.name = s.title r.small = (s.name and "Quest from " .. s.name .. "  " or "") .. r.small end
				if s.kind == "quest" and not s.name then r.small = "I don't know who gives it yet" end
				if s.kind == "world" then r.small = s.low and ("Many enemies, level %d to %d"):format(s.low, s.high) or "Many enemies drop it now and then"
				elseif s.kind == "dungeon" then r.small, r.less = tint(ink, s.names), { tint(ink, s.first) .. (s.more > 0 and ("  and %d more"):format(s.more) or "") }
				elseif s.kind == "trainer" then r.price = (s.cost or 0) > 0 and Q.coins(s.cost) or nil
				elseif s.kind == "drop" then r.price = (s.chance or 0) > 0 and Q.percent(s.chance) .. " a kill" or nil end
				local more = s.when or s.only and "Only for " .. s.only:lower() or s.feast and "Holiday quest" or s.few and "may be sold out"          -- (what stands between you and them)
				if more and s.kind ~= "world" then
					local zone = Q.placeOf(s, true)
					r.less = { (zone and tint(ink, zone) .. "  " or "") .. tint(skin.sub, more), tint(skin.sub, more) }
					r.small = r.small .. "  " .. tint(skin.sub, more)
				end
				r.go, r.tip = leads(s)
				rows[#rows + 1] = r
			end
		end
	end
	return rows, left
end
local HOW = { trainer = "Who teaches it", vendor = "Who sells it", quest = "The quest for it", drop = "Who drops it", world = "Where it comes from", dungeon = "Who drops it", chest = "Where it is" }
function Q.sourceHead(src)
	if src[2] and src[1] and src[2].kind ~= src[1].kind then return "Where to get it" end
	return src[1] and HOW[src[1].kind] or "Where to get it"
end

-- ---------------------------------------------------------------- one part, in the pane
-- Q.part = { item, need, have, back = words for the button that puts it away, seen = where the page stood }
local function stamp() return ("%s:%s"):format(Q.view, tostring(Q.p and Q.p.id)) end
function Q.openPart(item, need, have, back)
	if Q.part and Q.part.item == item then Q.part = nil
	else Q.part = { item = item, need = need, have = have, back = back or "Back", seen = stamp() } end
	NR.tips.hide()
	NR.book.redraw()
end
function Q.partOpen()
	if Q.part and Q.part.seen ~= stamp() then Q.part = nil end
	return Q.part
end
local HEAD = { vendor = "Buy it from a vendor", skin = "Skin these beasts", herb = "Pick it here", ore = "Mine it here", find = "Look for it here", kill = "Kill these enemies", clam = "Kill these for their clams", fish = "Fish here" }
local KINDS = { vendor = "Vendors sell it", node = "Gathered", skin = "Skinned from beasts", drop = "Enemies drop it", wide = "Enemies drop it", fish = "Fished up",
	gear = "From disenchanting", make = "Made by players", hides = "Skinned from beasts", quest = "From a quest", box = "Found inside something", told = "Hard to come by", theirs = "Only the other side sells it" }
function Q.partDetail(part)
	local skin, item = NR.skin(), part.item
	local ways = Q.ways(item)
	local first = ways[1]
	local how = Q.wayOf(item)
	local craft = first and Q.lacks(first)
	local wall = first and first.wall
	local can = not craft and not wall
	local luck, tough = first and Q.luck(item, first), can and first and Q.tough(first)
	local name
	for _, p in pairs(NR.profs) do name = name or p.items and p.items[item] end
	local t = { title = name or NR.itemInfo(item) or HANDY[item] and HANDY[item][4] or "item " .. item, icon = Q.pictureOf(item), scene = first and first.map or NR.travel and NR.travel.where and NR.travel.where() or 0 }
	t.sub = first and (how == "find" and "Found out in the world" or first.box and "Inside: " .. first.box or KINDS[first.kind]) or Q.sold(item) and "Vendors sell it" or "Nobody has told me where yet"
	local bags, got = P.owned(item)
	local short = part.need and math.max(0, part.need - got) or nil
	t.num = short and short > 0 and short or got
	t.a = not (short and short > 0) and (got == bags and "in your bags" or bags == 0 and "in your bank" or "in your bags and bank")
		or got > 0 and ("still to get, you have %d of %d"):format(got, part.need) or "still to get"
	local price, vendor = Q.priceOf(item), Q.sold(item)
	t.b = price and ("%s each %s"):format(Q.coins(price), vendor and (not first or first.kind == "vendor") and "at a vendor" or "at the auction house") or ""
	if not Q.canBuy(item) then t.b = "You can't buy this one"
	elseif not price and Q.orBuy(item) then t.b = "You can also buy it at the auction house"
	elseif price and Q.orBuy(item) and not (vendor and (not first or first.kind == "vendor")) then t.b = "Or " .. t.b end
	local rows = {}
	for _, w in ipairs(ways) do if #rows < (can and 14 or 3) then rows[#rows + 1] = wayRow(w) end end
	if #rows > 0 then
		t.head, t.rows, t.pitch = first.line == "clam" and "Find the clams here" or can and HEAD[how] or "Where to get it", rows, 40
		t.tail = first.kind == "vendor" and (first.far and "nearest first" or nil) or #rows > 1 and (first.zone and "best for your level first" or "best places first") or nil
		t.tailTone = "sub"
	elseif vendor then t.note = "A vendor in a town sells it."
	else t.note = "Nobody has told me yet where this comes from." .. (Q.canBuy(item) and (price and " The auction house has it now and then." or " Try the auction house.") or "") end
	local buy = Q.canBuy(item)
	if not can or luck or tough then          -- the auction house is your way: where it comes from is still there to read
		if buy then t.sub = "Buy it at the auction house" end
		if tough and not luck then          -- (said at the top: a small pane has no room for the note under the rows)
			t.sub = tough == "Above your level" and ("Above your level. Come back at level %d"):format(math.max(first.low - 2, level() + 1)) or "Bring a group"
			t.sub = t.sub .. (buy and ", or buy it" or "")
		end
		if wall then
			t.head, t.note = "Where it comes from", Q.caution(first) .. (buy and "The auction house is your way to it." or "")
		elseif not can then
			t.note = ("Getting it yourself takes %s."):format(craft)
			t.head = first.kind == "skin" and "What it is skinned from" or "Where it comes from"
		elseif luck then t.head, t.note = "Where it turns up", "It turns up too seldom to go out for it."
		elseif tough == "Above your level" then t.note = ("Even the easiest of these are above your level. Come back at level %d%s."):format(math.max(first.low - 2, level() + 1), buy and ", or buy it at the auction house" or "")
		else t.note = "This one takes a group" .. (buy and ", or you buy it at the auction house." or ".") end
		if (name or NR.itemInfo(item)) and buy and NR.auction.takes() then
			t.primary = { label = NR.auction.LABEL, tip = "At the auction house it searches at once. Anywhere else it goes on your list there.",
				fn = function() NR.auction.go(t.title, short and short > 0 and short or nil) end }
		end
	elseif first then
		if first.zone then
			local m, x, y = GA.spot(first.map)
			t.primary = Q.leadButton("Take me to " .. first.name, m, x, y, first.name, true)
		else
			local at = first.spot and first.spot:find("^%u") and first.spot or first.place
			t.primary = Q.takeMe(first, first.kind == "vendor" and Q.TO.vendor or at and "Take me to " .. at or "Take me there")
		end
	end
	if can and not luck and not tough and first and (first.zone or first.kind == "vendor") then          -- (you may go, but know it)
		local lo, hi = NR.landOf(first.map)
		if lo and lo > level() + Q.ABOVE then t.note = ("That zone is level %d to %d, so it is dangerous for you now%s."):format(lo, hi, buy and Q.orBuy(item) and ". You can buy it at the auction house instead" or "") end
	end
	local back = { label = part.back, fn = function() Q.part = nil NR.book.redraw() end }
	t.second = back
	return t
end
