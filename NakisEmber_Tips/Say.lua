-- Say.lua: what Embertrace tells you on the game's own boxes, beside your quests and your upgrades. Tips.lua
-- writes it, TipFacts.lua (in the main folder) asks for it, each kind behind its own switch.
--
-- One rule for an item: when you have it, what it is for; when you don't, where to get it. One line a subject, two at
-- the most, and nothing at all when there is nothing useful to say.
local NR = _G.EmbertraceTipsHost
if not NR then return end
local S = {}
NR.tipSay = S
local FACTS = NR.tipFacts
local T, P, G = NR.tips, NR.prof, NR.gathering
local read = T.read
local SKIN, HERB, MINE, FISH = 393, 182, 186, 356
S.NAMES = { [129] = "First Aid", [164] = "Blacksmithing", [165] = "Leatherworking", [171] = "Alchemy", [185] = "Cooking",
	[186] = "Mining", [197] = "Tailoring", [202] = "Engineering", [333] = "Enchanting", [182] = "Herbalism", [393] = "Skinning", [356] = "Fishing" }
local NAMES = S.NAMES

-- ---------------------------------------------------------------- the facts, one line at a time
local function find(text, id)
	if not text then return nil end
	local key = "\n" .. id .. "="
	local _, e = text:find(key, 1, true)
	if not e then return nil end
	return text:sub(e + 1, (text:find("\n", e, true) or 0) - 1)
end
function S.ways(id) return find(FACTS.items[math.floor(id / 500)], id) end
local function row(name, id) return find(FACTS[name][math.floor(id / 2000)], id) end
S.row = row
local function person(id)
	local s = row("people", id)
	if not s then return nil end
	local name, side, map, x, y, place = s:match("^([^|]*)|(%u)|(%d*)|([%d.]*)|([%d.]*)|(.*)$")
	return { name = name, side = side, map = tonumber(map), x = tonumber(x), y = tonumber(y), place = place }
end
S.person = person
local hides
local function skinnable(id)
	if not hides then
		hides = {}
		local at = 0
		for step in FACTS.hides:gmatch("%d+") do at = at + tonumber(step) hides[at] = true end
		FACTS.hides = nil
	end
	return hides[id] or false
end
S.skinnable = skinnable

local function mySide() return (UnitFactionGroup and UnitFactionGroup("player") or ""):sub(1, 1) end
local function myMap() return C_Map and C_Map.GetBestMapForUnit and read(C_Map.GetBestMapForUnit("player")) or nil end
local function levels(a, b) return a == b and "level " .. a or ("level %s to %s"):format(a, b) end
local function chance(p)
	p = tonumber(p)
	if not p or p <= 0 then return "" end
	return p < 1 and " (under 1%)" or p >= 99.5 and "" or (" (%d%%)"):format(math.floor(p + 0.5))
end
-- in a town, a zone or a dungeon; "north of X" already says how it stands
local function at(place) return place and place ~= "" and ", " .. place or "" end

-- ---------------------------------------------------------------- your professions
local function mine()
	local out = {}
	for line, p in pairs(P.mine() or {}) do if not p.planned and type(p.rank) == "number" then out[line] = p end end
	return out
end
-- A recipe or a node, at your skill: "Always a skill point until 100", or nil when it gives none.
-- 300 is as far as a skill goes: nothing is promised past it.
local function points(rank, yellow, green, grey)
	if rank >= 300 then return end
	yellow, green, grey = math.min(yellow, 300), math.min(green, 300), math.min(grey, 300)
	if rank < yellow then return "Always a skill point until " .. yellow end
	if rank < green then return "Often a skill point until " .. green end
	if rank < grey then return "Rarely a skill point, none from " .. grey end
end
S.points = points
local function low(t) return (t:gsub("^%u", string.lower)) end
local function gathers(rank, need)
	if need <= 1 then need = 0 end                                      -- (the first ones go grey at 100 sharp)
	return points(rank, need + 25, need + 50, need + 100)
end
-- at the top of your rank nothing gives a point until a trainer takes you further
local function capped(p) return p.max and p.rank >= p.max and p.max < 300 end

local function takes(r, key)
	if r.mats then return (";" .. r.mats):find(key, 1, true) and true or false end
	local id = tonumber(key:match("%d+"))
	for _, m in ipairs(r[9] or {}) do if m[1] == id then return true end end
	return false
end
-- How hard a recipe still pushes your skill: 3 always, 2 often, 1 rarely, 0 not
local function push(r, rank) return rank < r[4] and 3 or rank < r[5] and 2 or rank < r[6] and 1 or 0 end

-- What your crafts make of an item -> rows, at most two (one a profession, the one it does most for first).
function S.craftsOf(id, have)
	local found, seen = {}, false
	local key = ";" .. id .. ":"
	for line, p in pairs(have) do
		local plan = P.plan(line)
		local best, bestN, count, old, later, soon = nil, 0, 0, nil, nil, nil
		local olds, soons = 0, 0
		for spell, r in pairs(plan and plan.recipes or {}) do
			if takes(r, key) then
				seen = true
				if P.known(line, spell) then
					local n = push(r, p.rank)
					if n > 0 then
						count = count + 1
						if n > bestN or n == bestN and (r[2] > best[2] or r[2] == best[2] and r[1] < best[1]) then best, bestN = r, n end
					else
						olds = olds + 1
						if not old or r[2] > old[2] or r[2] == old[2] and r[1] < old[1] then old = r end
					end
				elseif r[10] ~= "x" and r[2] > p.rank then
					if not later or r[2] < later[2] or r[2] == later[2] and r[1] < later[1] then later = r end
				elseif r[10] ~= "x" and push(r, p.rank) > 0 then
					soons = soons + 1
					if not soon or r[2] > soon[2] or r[2] == soon[2] and r[1] < soon[1] then soon = r end
				end
			end
		end
		local name, text, role, worth, tail = NAMES[line], nil, "quiet", 0, nil
		if best then
			text, role, worth = ("%s: %s%s"):format(name, best[1], count > 1 and (" and %d more"):format(count - 1) or ""), "text", 5 + bestN
		elseif soon then
			text, worth = ("%s: %s"):format(name, soon[1]), 3
			local rest = (soons > 1 and (" and %d more"):format(soons - 1) or "") .. ", not learned yet"
			if soons > 1 and #text + #rest > T.LONG then tail = rest:sub(2) else text = text .. rest end      -- (a long name: the rest on a line under it)
		elseif later then text, worth = ("%s: %s, from skill %d"):format(name, later[1], later[2]), 2
		elseif old then text, worth = ("%s: %s%s, no more skill points"):format(name, old[1], olds > 1 and (" and %d more"):format(olds - 1) or ""), 1 end
		if text then found[#found + 1] = { text, role, worth = worth, name = name, tail = tail, make = best and best[1] } end
	end
	table.sort(found, function(a, b) if a.worth ~= b.worth then return a.worth > b.worth end return a.name < b.name end)
	for i = #found, 3, -1 do found[i] = nil end
	return found, seen
end

-- Which of your recipes makes this item, or is taught by it: r, line, spell
local function recipeBy(field, id, have)
	for line in pairs(have) do
		local plan = P.plan(line)
		local got, gotSpell
		for spell, r in pairs(plan and plan.recipes or {}) do
			-- (two recipes for one thing: the one you know, else the easier)
			if r[field] == id and (not got or P.known(line, spell) and not P.known(line, gotSpell)
				or P.known(line, spell) == P.known(line, gotSpell) and (r[2] < got[2] or r[2] == got[2] and spell < gotSpell)) then got, gotSpell = r, spell end
		end
		if got then return got, line, gotSpell end
	end
end

local function teaches(r, line, spell, p)
	if P.known(line, spell) then return nil end                                -- (the game says "Already known")
	if r[2] > p.rank then
		return { ("You can learn this in %d %s"):format(r[2] - p.rank, r[2] - p.rank == 1 and "skill point" or "skill points"), "text" }
	end
	local t = points(p.rank, r[4], r[5], r[6])
	if t then return { "You can learn this now: " .. low(t), "good" } end
	return { "You can learn it, but it gives no skill points", "quiet" }
end

-- An item's box: what it is for, for a crafter.
function S.itemCraft(ctx)
	local id = ctx.id
	if not id then return end
	local have = mine()
	local r, line, spell = recipeBy(12, id, have)
	if r then
		local t = teaches(r, line, spell, have[line])
		return t and { t }
	end
	local rows = {}
	r, line, spell = recipeBy(8, id, have)
	if r and P.known(line, spell) then
		local p = have[line]
		local t = not capped(p) and points(p.rank, r[4], r[5], r[6])
		if t then rows[1] = { "You can make this: " .. low(t), "text" }
		elseif (ctx.all or 0) == 0 then rows[1] = { "You can make this with " .. NAMES[line], "quiet" } end      -- (then it is where to get one)
		ctx.makes = true
	end
	local used, seen = S.craftsOf(id, have)
	for _, u in ipairs(used) do ctx.yours = ctx.yours or u.worth >= 2 end      -- (your own craft takes it: only the extras are for sale)
	-- wanted for your next crafts: said with what it makes, one line a profession (it takes the place of T.craftRows)
	for _, u in ipairs(used) do
		if not ctx.craft then
			rows[#rows + 1] = u
			if u.tail then rows[#rows + 1] = { u.tail, u[2] } end
		elseif u.make then
			rows[#rows + 1] = { ("%s for %s: %s"):format(NR.questTips.keeps(ctx), u.name, u.make), "text" }
			ctx.craftSaid = true
		end
	end
	-- somebody else's craft takes it: said only when you hold it, so you know it is worth keeping or selling
	if #rows == 0 and not seen and not ctx.craft and not ctx.quested and (ctx.all or 0) > 0 and not ctx.stock then
		local names = {}
		for l in (row("uses", id) or ""):gmatch("%d+") do
			l = tonumber(l)
			if not have[l] then names[#names + 1] = NAMES[l] end
		end
		if #names > 0 then
			table.sort(names)
			local n = #names
			rows[1] = { "Others use it: " .. (n == 1 and names[1] or n == 2 and names[1] .. " and " .. names[2] or n == 3 and table.concat(names, ", ") or ("%s, %s and %d more"):format(names[1], names[2], n - 2)), "quiet" }
		end
	end
	return rows
end

-- ---------------------------------------------------------------- where an item comes from
local WAY = {}
-- the nearest of the sellers your side can deal with: on your map, then on your continent, then anywhere
function WAY.v(s)
	local best, bestD
	local here = myMap()
	for n in s:gmatch("%d+") do
		local p = person(tonumber(n))
		if p and P.meets(p) then
			local d = P.yards(p.map, p.x, p.y) or p.map and p.map == here and 0 or 1e6
			if not best or d < bestD then best, bestD = p, d end
		end
	end
	return best and ("Sold by %s%s"):format(best.name, at(best.place))
end
function WAY.V(s) return WAY.v(FACTS.sellers[tonumber(s)] or "") end
function WAY.g(s, item)
	local line, need, k, e = s:match("^(%d+):(%d+):(%d*):(%d*)$")
	line, need = tonumber(line), tonumber(need)
	if not line then return end
	-- where you would look: on your continent and near your level first (the Professions page's own choice)
	local cont, plan = G.continent(myMap()), G.plan(line)
	local node
	for _, n in ipairs(plan and plan.nodes or {}) do if n.item == item and (not node or n.need < node.need) then node = n end end
	local lv = UnitLevel and UnitLevel("player") or 1
	local map = node and (G.best(node, cont or "K", lv) or G.best(node, cont == "E" and "K" or "E", lv)) or tonumber(cont == "E" and e ~= "" and e or k ~= "" and k or e)
	local p = mine()[line]
	local words = ("%s with %s%s"):format(line == MINE and "Mined" or "Picked", NAMES[line], need > 1 and " " .. need or "")
	local where = map and G.zoneName(map)
	if p and p.rank < need then words = words .. (" (you have %d)"):format(p.rank) end
	return words .. (where and ", most in " .. where or "")
end
function WAY.S(s) local a, b = s:match("(%d+)%-(%d+)") return a and "Skinned from beasts, " .. levels(a, b) end
function WAY.W(s) local a, b = s:match("(%d+)%-(%d+)") return a and "Drops from enemies, " .. levels(a, b) end
function WAY.D(s) local a, b = s:match("(%d+)%-(%d+)") return a and "From disenchanting, " .. levels(a, b) end
local function mob(how) return function(s)
	local n, c = s:match("^(%d+):?([%d.]*)$")
	local p = n and person(tonumber(n))
	if p and p.name == "Foes inside" then return ("Drops in %s%s"):format(p.place, chance(c)) end      -- (the whole dungeon's)
	if p and (p.side == "A" or p.side == "H") and p.side == mySide() then return end                    -- (nobody fights their own)
	return p and ("%s %s%s%s"):format(how, p.name, chance(c), at(p.map and P.placeName(p.map) or p.place))      -- (a mob by its zone, a seller by the town)
end end
WAY.u, WAY.s = mob("Drops from"), mob("Skinned from")
local function quest(how) return function(s)
	local id = tonumber(s:match(":(%d+)$"))
	local D = NR.qdb
	local q = id and D and D.get(id)
	if not (q and q.name and D.forMe(q.cls, q.races, q.skill)) or NR.guide and NR.guide.handedIn and NR.guide.handedIn(id) then return end
	local on = C_QuestLog and C_QuestLog.IsOnQuest and C_QuestLog.IsOnQuest(id)
	local map = q.giver and q.giver.pos and q.giver.pos[1] or q.zone
	return how .. q.name .. (on and ", in your log" or at(map and P.placeName(map)))
end end
WAY.Q, WAY.G = quest("Quest reward: "), quest("From the quest ")
function WAY.h(s) local n = s:match("^(.*):[%d.]*$") return n and "Fished in " .. n end
function WAY.M(s)
	local line, n = s:match("^(%d+):(%d+)$")
	local name = NAMES[tonumber(line)]
	return name and "Made with " .. name .. (n ~= "0" and " " .. n or "")
end
function WAY.o(s)
	local n, place, c = s:match("^([^:]*):(.*):([%d.]*)$")
	return n and ("Found in %s%s%s"):format(n, chance(c), at(place))
end
function WAY.C(s) local n, c = s:match("^(.*):([%d.]*)$") return n and ("Found in %s%s"):format(n, chance(c)) end
function WAY.I(s) return "Found in " .. s end
-- (the tables count four ranks before the first one: 18 there is rank 14, High Warlord)
function WAY.R(s) return "PvP reward, rank " .. math.max(1, tonumber(s) - 4) end
S.WAY = WAY

function S.from(id)
	local ways, side = S.ways(id), mySide()
	for t in (ways or ""):gmatch("[^;]+") do
		local how, rest = t:sub(1, 1), t:sub(2)
		if not ((how == "Q" or how == "G") and rest:sub(1, 1) ~= "B" and rest:sub(1, 1) ~= side) then
			local line = WAY[how] and WAY[how](rest, id)
			if line then return line, how end
		end
	end
end
-- Said while you own none, or are still short; not for a thing that lies in front of you (a loot window, a reward, a trade)
function S.itemFrom(ctx)
	if not ctx.id or ctx.stock or ctx.offered or ctx.worn or ctx.dropSaid or ctx.makes then return end
	if (ctx.all or 0) > 0 and not (ctx.short or ctx.craft) then return end
	local line, how = S.from(ctx.id)
	if not line then return end
	-- a mat somebody else can sell you (the Professions pages say it in the same words); what a vendor sells is bought there
	if how ~= "v" and how ~= "V" then
		local _, _, _, _, _, _, _, _, _, _, _, class, _, bind = NR.itemInfo(ctx.id)
		if class == 7 and (bind or 0) == 0 then
			local F = NR.farm
			local price = not F.othersPrice() and F.price(ctx.id, true)
			line = line .. (type(price) == "number" and price > 0 and ", or buy: " .. F.coinsT(price) or ", or buy it")
		end
	end
	ctx.fromSaid = true
	return { { line, "quiet" } }
end

-- ---------------------------------------------------------------- a mob or a person
local function whoIs(ctx)
	local id, kind = NR.questTips.idOf(ctx.guid)
	return kind == "Creature" and id or nil
end
local function token(ctx)
	for _, u in ipairs({ "mouseover", "target" }) do
		if UnitGUID and read(UnitGUID(u)) == ctx.guid then return u end
	end
end
-- Skinning it: can you, and is there a point in it.
function S.unitGather(ctx)
	local id = whoIs(ctx)
	local p = id and mine()[SKIN]
	if not p or not skinnable(id) then return end
	local u = token(ctx)
	local lv = u and UnitLevel and read(UnitLevel(u))
	if type(lv) ~= "number" or lv < 1 then return end
	local need = G.skinNeed(lv)
	if p.rank < need then return { { ("Skinning needs %d, you have %d"):format(need, p.rank), "bad" } } end
	if capped(p) or p.rank >= 300 then return end
	local t = gathers(p.rank, need)
	return t and { { "Skinning: " .. low(t), "quiet" } }
end

-- What this seller or trainer has for your crafts, or your class; and the mats this mob drops for your next crafts.
function S.unitCraft(ctx)
	local id = whoIs(ctx)
	if not id then return end
	local rows, have = {}, mine()
	local function add(text, role) if #rows < 2 then rows[#rows + 1] = { text, role or "text" } end end
	for line, p in pairs(have) do
		for _, t in ipairs(NR.shop and NR.shop.trainersOf(line) or {}) do
			if t[1] == id then
				local up = P.teacher(line, p.rank, p.max)
				if up and up.kind == "trainer" and up.ready and (t[7] or 300) >= up.to and (UnitLevel("player") or 1) >= up.level then
					add(("Can make you %s %s"):format(up.rank == "Apprentice" and "an" or up.rank == "Journeyman" and "a" or "an", up.rank) .. (" in %s"):format(NAMES[line]), "good")
				end
				local n, one = 0, nil
				local plan = P.plan(line)
				for spell, r in pairs(plan and plan.recipes or {}) do
					local top = r[10] and tonumber(r[10]:match("^t%d*:(%d+)"))
					if r[7] and r[2] <= p.rank and (top or r[2]) <= (t[7] or 300) and not P.known(line, spell) then
						n = n + 1
						one = r[1]
					end
				end
				if n == 1 then add("You can learn " .. one)
				elseif n > 1 then add(("%d recipes you can learn now"):format(n)) end
				break
			end
		end
	end
	if NR.train and NR.train.pending then
		for _, t in ipairs(NR.train.trainers()) do
			if t[1] == id then
				local list = NR.train.pending()
				if #list > 0 then add((#list == 1 and "You can learn " .. NR.train.names(list, 1) or #list .. " new spells for you"), "good") end
				break
			end
		end
	end
	-- a seller: a recipe of yours, then what your next crafts are short of
	local key = ";v" .. id .. ";"
	for line, p in pairs(have) do
		local plan = P.plan(line)
		local n, one = 0, nil
		for spell, r in pairs(plan and plan.recipes or {}) do
			if r[10] and (";" .. r[10] .. ";"):find(key, 1, true) and r[2] <= p.rank and push(r, p.rank) > 0 and not P.known(line, spell) then n, one = n + 1, r[1] end
		end
		if n > 0 then add(n == 1 and ("Sells a new recipe: %s"):format(one) or ("Sells %d new %s recipes"):format(n, NAMES[line])) end
	end
	local sold, drop = {}, {}
	local loot = row("drops", id)
	for item in pairs(P.wanted or {}) do
		local ways = S.ways(item) or ""
		local list = ways:match("^v([%d,]+)") or FACTS.sellers[tonumber(ways:match("^V(%d+)") or 0)]
		local name = list and ("," .. list .. ","):find("," .. id .. ",", 1, true) and NR.itemInfo(item)
		if name then sold[#sold + 1] = name end
		local c = loot and loot:match("[|,]" .. item .. ":([%d.]+)")
		name = c and NR.itemInfo(item)
		if name then drop[#drop + 1] = { name, tonumber(c) } end
	end
	if #sold > 0 then
		table.sort(sold)
		add(("Sells %s%s, for your next crafts"):format(sold[1], #sold == 2 and " and " .. sold[2] or #sold > 2 and (" and %d more"):format(#sold - 1) or ""))
	end
	if #drop > 0 then
		table.sort(drop, function(a, b) if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
		add(("Drops %s%s, for your next crafts"):format(drop[1][1], chance(drop[1][2])))
	end
	return rows
end

-- A boss or a rare: the good things it is known for, in the colour of each.
function S.unitFrom(ctx)
	local id = whoIs(ctx)
	local s = id and row("loot", id)
	if not s then return end
	local rows = {}
	for item, q, c, name in s:gmatch("(%d+):(%d+):([%d.]+):([^;]+)") do
		local col = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[tonumber(q)]
		name = NR.itemInfo(tonumber(item)) or name
		rows[#rows + 1] = { ("%s %s%s"):format(#rows == 0 and "Can drop" or "or", col and NR.hex({ col.r, col.g, col.b }) .. name .. "|r" or name, chance(c)), "quiet" }
	end
	local more = s:match(";%+(%d+)$")
	if more then rows[#rows][1] = rows[#rows][1] .. (" and %s more"):format(more) end
	return rows
end

-- Coin: only for a mob that pays clearly more than others of its level, and only when nothing else was worth saying.
S.GOOD = 0.3                 -- copper a kill, times the level twice: about one mob in five
function S.unitSell(ctx)
	if (ctx.wrote or 0) > 0 then return end
	local id = whoIs(ctx)
	local s = id and row("drops", id)
	local u = s and token(ctx)
	local lv = u and read(UnitLevel(u))
	if type(lv) ~= "number" or lv < 1 then return end
	local coins, F = tonumber(s:match("^(%d+)")) or 0, NR.farm
	for item, c in s:gmatch("[|,](%d+):([%d.]+)") do coins = coins + (F.worth(tonumber(item)) or 0) * tonumber(c) / 100 end
	if coins < S.GOOD * lv * lv or coins < 20 then return end
	return { { ("Good for coin: about %s a kill"):format(F.coinsT(coins)), "quiet" } }
end

-- ---------------------------------------------------------------- what a vendor pays
-- On every item, and never twice. The game writes its own "Sell Price" on some boxes and not on others:
-- it hands its lines along, so that one is known for sure. Another addon (Auctionator, DaylightUI) may write one too,
-- before us or after us, and only the finished box shows it. So with one we know of on we first look at a few finished
-- boxes and stay quiet; when none says what a vendor pays we do. And we go on looking, whoever is on.
S.LOOKS = 3
local theirs, clean, looking = nil, 0, false      -- theirs: nil = not known yet, true = another addon says it, false = none does
local function side(tip, which, i)
	local fs = _G[(tip:GetName() or "?") .. "Text" .. which .. i]
	local t = fs and (not fs.IsShown or fs:IsShown()) and read(fs:GetText())
	return type(t) == "string" and t or ""
end
-- Does a line that is not ours say what a vendor pays?
local function said(tip, v, n)
	if not (tip.GetName and tip:GetName() and tip.NumLines) then return false end
	if (tonumber(read(rawget(tip, "shownMoneyFrames"))) or 0) > 0 then return true end      -- (an amount in a frame of its own: a price)
	local word = type(SELL_PRICE) == "string" and SELL_PRICE:lower() or "sell price"
	local each, all = T.plain(NR.farm.coinsT(v)), T.plain(NR.farm.coinsT(v * n))
	for i = 2, math.min(read(tip:NumLines()) or 0, 40) do
		local left, right = side(tip, "Left", i), side(tip, "Right", i)
		if left:sub(1, #T.MARK) ~= T.MARK and left:sub(1, #T.INDENT) ~= T.INDENT then
			local both = left .. " " .. right
			local p = T.plain(both)
			if p:find("%d") and p:find(word, 1, true) then return true end
			if p:find("vendor", 1, true) and (both:find("%d.-|[TA]") or p:find("%d ?[gsc]%f[%A]")) then return true end      -- (an amount, not "Vendor: Bob (45, 60)")
			-- (in another language: the same money, drawn with coins)
			if both:find("|[TA]") and (T.plain(right) == each or T.plain(right) == all) then return true end
		end
	end
	return false
end
local function others()
	return type(Auctionator) == "table" or type(DaylightUI) == "table" or type(TSM_API) == "table" or type(LeaPlusDB) == "table"
end
local function lookAfter(tip, id, v, n)
	if looking or theirs then return end
	looking = true
	C_Timer.After(0, function()
		looking = false
		if not (tip.IsShown and tip:IsShown()) then return end
		local ok, _, link = pcall(tip.GetItem, tip)
		link = ok and read(link)
		if type(link) ~= "string" or tonumber(link:match("item:(%d+)")) ~= id then return end      -- (another box by now)
		if said(tip, v, n) then theirs = true return end
		clean = clean + 1
		if clean >= S.LOOKS then theirs = false end
	end)
end
function S.itemVendor(ctx)
	if not ctx.id then return end
	local F = NR.farm
	local v = F.vendorOf(ctx.id)
	if not v then return end
	local kind = Enum and Enum.TooltipDataLineType and Enum.TooltipDataLineType.SellPrice
	for _, l in ipairs(kind and ctx.data and T.public(ctx.data.lines) or {}) do
		if T.public(l) and read(l.type) == kind then return end
	end
	local n = math.max(1, ctx.own or 0)
	lookAfter(ctx.tip, ctx.id, v, n)
	if theirs or theirs == nil and others() or said(ctx.tip, v, n) then return end
	local where, ah = F.verdict(ctx.id)
	return { { F.tipMoney("Vendor", v, n), where == "vendor" and ah and not F.othersPrice() and "text" or "quiet" } }
end

-- ---------------------------------------------------------------- a vein, a herb, a school of fish
local function nodeOf(name)
	for _, line in ipairs({ MINE, HERB }) do
		local plan, best = G.plan(line), nil
		for _, n in ipairs(plan and plan.nodes or {}) do
			local hit
			if line == MINE then hit = name:find(n.word, 1, true) and (name:find("Vein", 1, true) or name:find("Deposit", 1, true))
			else hit = name == n.word or name == NR.itemInfo(n.item) end           -- (a herb is called what you pick, in any language)
			if hit and (not best or #n.word > #best.word) then best = n end
		end
		if best then return best, line end
	end
end
S.nodeOf = nodeOf
local WATER = { "School", "Swarm", "Patch", "Wreckage", "Debris", "Pool" }
function S.objectGather(ctx)
	local name = ctx.name
	if type(name) ~= "string" then return end
	local have = mine()
	local node, line = nodeOf(name)
	if node then
		local p = have[line]
		if not p then return end
		if p.rank < node.need then return { { ("%s needs %d, you have %d"):format(NAMES[line], node.need, p.rank), "bad" } } end
		local t = not capped(p) and p.rank < 300 and gathers(p.rank, node.need)
		return t and { { ("%s: %s"):format(NAMES[line], low(t)), "quiet" } }
	end
	local p = have[FISH]
	if not p then return end
	for _, w in ipairs(WATER) do
		if name:find(w, 1, true) then
			local plan = G.plan(FISH)
			local base = plan and plan.fish[myMap() or 0]
			if base and p.rank < base + 95 then return { { ("Some fish get away until Fishing %d, you have %d"):format(base + 95, p.rank), "quiet" } } end
			return
		end
	end
end
function S.objectCraft(ctx)
	local node = type(ctx.name) == "string" and nodeOf(ctx.name)
	if not node then return end
	local rows = S.craftsOf(node.item, mine())
	if rows[1] and rows[1].worth >= 5 then return { { rows[1][1], "quiet" } } end
end

-- ---------------------------------------------------------------- a recipe
function S.spellCraft(ctx)
	local have = mine()
	for line, p in pairs(have) do
		local plan = P.plan(line)
		local r = plan and plan.recipes and plan.recipes[ctx.id]
		if r then
			if not P.known(line, ctx.id) then
				local t = teaches(r, line, ctx.id, p)
				return t and { t }
			end
			local t = not capped(p) and points(p.rank, r[4], r[5], r[6])
			return { { t or capped(p) and "No skill points until you train further" or "No more skill points", "quiet" } }
		end
	end
end
