-- Things.lua: what can be asked for. Turns the short words that travel between guildmates into names, pictures and places
-- (each copy in its own language), finds a thing by its name or a link, knows where it comes from, and what would be fair.
local NR = _G.EmbertraceGuildHost
if not NR then return end
local U, C = NR.guild, NR.comms
local T = {}
U.things = T

function T.item(v)                   -- the item's number, or nil. On an offer: what they would like in return
	if v.kind == "o" then return C.num(v.what:match("%-(%w+)$"), 9999999) end
	return (v.kind == "b" or v.kind == "m") and C.num(v.what, 9999999) or nil
end

-- ---------------------------------------------------------------- what somebody can do: their professions and how far they got
local WORK = {                       -- [the game's number of the skill] = { who they are, picture }; the first nine are main ones
	[171] = { "Alchemist", "Trade_Alchemy" }, [164] = { "Blacksmith", "Trade_BlackSmithing" }, [333] = { "Enchanter", "Trade_Engraving" }, [202] = { "Engineer", "Trade_Engineering" },
	[165] = { "Leatherworker", "Trade_LeatherWorking" }, [197] = { "Tailor", "Trade_Tailoring" }, [182] = { "Herbalist", "Trade_Herbalism" }, [186] = { "Miner", "Trade_Mining" },
	[393] = { "Skinner", "INV_Misc_Pelt_Wolf_01" }, [185] = { "Cook", "INV_Misc_Food_15" }, [129] = { "Medic", "Spell_Holy_SealOfSacrifice" }, [356] = { "Fisher", "Trade_Fishing" } }
local GATHER, SIDE = { [182] = true, [186] = true, [393] = true }, { [185] = true, [129] = true, [356] = true }
-- "4l.64.8c_ax.8c.8c-13v": our two main professions (or what we have beside them), and the item we would like
function T.offer(item)
	local have, list = NR.prof.hasReal() and NR.prof.mine() or {}, {}
	for line, p in pairs(have) do if WORK[line] and (p.rank or 0) > 0 then list[#list + 1] = { line, p.rank, p.max or 300, SIDE[line] and 2 or GATHER[line] and 1 or 0 } end end
	table.sort(list, function(a, b) if a[4] ~= b[4] then return a[4] < b[4] end if a[2] ~= b[2] then return a[2] > b[2] end return a[1] < b[1] end)
	local out = {}
	for i = 1, math.min(2, #list) do out[i] = ("%s.%s.%s"):format(C.b36(list[i][1]), C.b36(list[i][2]), C.b36(list[i][3])) end
	return table.concat(out, "_") .. "-" .. (item and C.b36(item) or "")
end
function T.skills(what)              -- the same, read: { { line, name, rank, max, icon, who }, ... }
	local out = {}
	for line, rank, max in what:match("^[^%-]*"):gmatch("(%w+)%.(%w+)%.(%w+)") do
		line, rank, max = C.num(line, 9999), C.num(rank, 999), C.num(max, 999)
		local w = line and WORK[line]
		if w and rank and max and #out < 2 then out[#out + 1] = { line = line, name = NR.prof.nameOf(line) or line == 129 and "First Aid" or w[1], rank = math.min(rank, max), max = max, icon = "Interface\\Icons\\" .. w[2], who = w[1] } end
	end
	return out
end
function T.have(v)                   -- in the bags, without what an earlier errand for the same thing will take
	local id = T.item(v)
	local n = id and NR.itemCount(id) or 0
	return n > 0 and v.id and U.track and U.track.aside and math.max(0, n - U.track.aside(v.id, id)) or n
end
-- Has the taker got all of it? `own` = their line, when it isn't about this player's bags
function T.full(v, own)
	if v.kind == "o" then return false end
	if not T.item(v) then return U.hunt and v.kind == "k" and U.hunt.won(v.id) or false end
	if own and not U.isMe(own.who) then return own.have >= v.n end
	return T.have(v) >= v.n
end
function T.link(s) return type(s) == "string" and not U.dark(s) and tonumber(s:match("|Hitem:(%d+)")) or nil end      -- from a link in what was typed or clicked

-- ---------------------------------------------------------------- names. The game sends them late: asked for when one is missing, told once when they are here
local function ours(v, kind) if v ~= nil and not U.dark(v) and type(v) == kind and v ~= "" then return v end end      -- a value of the game's we may use
local function english() local l = GetLocale and GetLocale() return l == nil or l:sub(1, 2) == "en" end
local function calm() return not (InCombatLockdown and InCombatLockdown()) end
local function info(id, n) return (select(n, NR.itemInfo(id))) end
local names, asked, coming = {}, {}, false
local function tell()
	if coming then return end
	coming = true
	C_Timer.After(0.2, NR.timed(function() coming = false U.board.told() end, "Things.lua names"))
end
local function game(id)
	if not names[id] then names[id] = ours((NR.itemInfo(id)), "string") or C_Item and C_Item.GetItemNameByID and ours(C_Item.GetItemNameByID(id), "string") end
	return names[id]
end
local function ask(key, fn, id)      -- three times at most, and not in one breath
	local a = asked[key]
	if not fn or a and (a[1] >= 3 or GetTime() - a[2] < 8) then return end
	asked[key] = { (a and a[1] or 0) + 1, GetTime() }
	pcall(fn, id)
end
NR.on("ITEM_DATA_LOAD_RESULT", function(id) if ours(id, "number") and asked[id] and not names[id] and game(id) then tell() end end)
NR.on("QUEST_DATA_LOAD_RESULT", function(id) if ours(id, "number") and asked["q" .. id] then asked["q" .. id] = nil tell() end end)

local ix                             -- the names we know ourselves, made below
function T.name(id)
	if not id then return nil end
	local n = game(id)
	if n then return n end
	ask(id, C_Item and C_Item.RequestLoadItemDataByID, id)
	local F = NR.farm
	return ix and ix.name[id] or F and F.LOOT and F.dropInfo and (F.dropInfo(id) or {}).name or nil
end
local function picture(id)
	local i = NR.prof.icon(id)
	return ours(i, "number") or ours(i, "string") or C_Item and C_Item.GetItemInfoInstant and ours((select(5, C_Item.GetItemInfoInstant(id))), "number") or "Interface\\Icons\\INV_Misc_QuestionMark"
end
-- Nobody can hand it on: it binds to whoever picks it up, or belongs to a quest. nil while the game hasn't said
function T.bound(id)
	local Q, bind = NR.profBook, ours(info(id, 14), "number")
	if bind == 1 or bind == 4 or info(id, 12) == 12 or Q and Q.canBuy and not Q.canBuy(id) then return true end
	return bind and false
end

-- More than one of it. Only words we are sure of, in English: "6 Linen Bags", "5 Elixirs of Agility", but "20 Peacebloom", "40 Runecloth"
local ONE = {}
for w in ([[potion elixir flask draught vial bottle bag pouch pack backpack knapsack satchel sack quiver box lockbox handful bar ingot rod belt girdle sash cloak cape robe gown dress shirt vest tunic jerkin jacket
	kit helm helmet hat hood cap cowl circlet headband mask crown coif turban breastplate chestpiece hauberk cuirass kilt shield buckler axe battleaxe greataxe handaxe mace hammer warhammer sword longsword shortsword broadsword
	greatsword blade dagger dirk stiletto knife spear staff wand bow gun rifle blunderbuss boomstick scope bomb grenade charge rocket firework tube casing frame core battery bolt bandage tourniquet poultice scroll tome book card
	rune totem idol libram orb ring amulet necklace pendant feather fang claw talon tusk horn tooth eye heart egg wing leg tail scale hide pelt shell pearl crystal shard fragment stew pie cake cookie omelet sandwich kabob steak
	sausage chop rib apple mushroom lantern torch key weightstone counterweight spike chain spanner wrench candle snowball lure bauble hook head skull bone liver fin foot sac gland tongue snout arrow buckle trigger figurine mantle poleaxe greatmace smoothie sapphire emerald]]):gmatch("%a+") do ONE[w] = true end
local ODD = { staff = "staves", knife = "knives", tooth = "teeth", foot = "feet" }
function T.many(name, n)
	if not name or (n or 0) <= 1 or not english() then return name end
	local head, rest = name:match("^(.-)( of .+)$")
	head = head or name
	local front, word = head:match("^(.-)(%a+)$")
	local w = word and word:lower()
	if not (w and (ONE[w] or w == "stone" and front:find("%a+ing $"))) then return name end      -- ("Rough Sharpening Stones", but "20 Rough Stone")
	local more = ODD[w] or w:find("[sx]$") and w .. "es" or w:find("[cs]h$") and w .. "es" or w:find("[^aeiou]y$") and w:sub(1, -2) .. "ies" or w .. "s"
	return front .. (word:find("^%u") and more:gsub("^%l", string.upper) or more) .. (rest or "")
end

-- ---------------------------------------------------------------- finding a thing by its name
-- ix: every part and everything made of all eight crafts, herbs and ore: { name = { [id] }, low = { [id] }, key = { [letters] = id }, near = { ["p10"] = { letters } }, make = { [id] = "line:spell line:spell" }, use = { [id] = line } }
-- Letters: small, without gaps, every word cut to its stem, so "Rune Cloth", "linen bags" and "Linen Bag" meet.
local CRAFTS = { 197, 165, 164, 171, 202, 185, 129, 333 }
local function stem(w) return w == "teeth" and "tooth" or (w:gsub("([^su])s$", "%1"):gsub("ie$", "y"):gsub("([xs]h?)e$", "%1"):gsub("che$", "ch"):gsub("[vf]e$", "f"):gsub("ff$", "f")) end
local function letters(s)
	local t = {}
	for w in s:lower():gsub("'", ""):gmatch("[%w\128-\255]+") do t[#t + 1] = stem(w) end
	return table.concat(t)
end
-- What a craft is called and what comes out of it are two names in these. People ask for the thing
local THING = { [8364] = "Mithril Head Trout", [12655] = "Enchanted Thorium Bar", [247786] = "Mote of Magic", [217308] = "Enchanted Sigil: Innovation", [228978] = "Enchanted Sigil: Flowing Waters", [18645] = "Gnomish Alarm-O-Bot",
	[21570] = "Cluster Launcher", [18986] = "Ultrasafe Transporter: Gadgetzan", [252535] = "Skulker's Leather Shoulder", [279981] = "Basic Campfire Kit", [279961] = "Journeyman Campfire Kit", [279974] = "Expert Campfire Kit" }
local function key(k, id)
	if ix.key[k] and ix.key[k] < id then return end
	if not ix.key[k] then
		local b = k:sub(1, 1) .. #k
		ix.near[b] = ix.near[b] or {}
		table.insert(ix.near[b], k)
	end
	ix.key[k] = id
end
local function learn(id, name)
	if not id or not name or ix.name[id] or name == "None" or name:find("DEPRECATED", 1, true) or name:find(" NYI", 1, true) then return end
	local k = letters(name)
	ix.name[id], ix.low[id], ix.stem[id] = name, name:lower(), k
	key(k, id)
end
local function step()                -- one craft more. true when all is in
	if not ix then
		ix = { name = {}, low = {}, stem = {}, key = {}, near = {}, make = {}, use = {}, n = 0 }
		for _, line in ipairs({ 182, 186 }) do
			local plan = NR.gathering.plan(line)
			for _, n in ipairs(plan and plan.nodes or {}) do ix.use[n.item] = line if line == 182 then learn(n.item, n.word) end end
		end
	end
	if ix.n >= #CRAFTS then return true end
	ix.n = ix.n + 1
	local line = CRAFTS[ix.n]
	local plan = NR.prof.plan(line)
	for id, name in pairs(plan and plan.items or {}) do 
		learn(id, name)
		local u = ix.use[id]
		if not u or line == 185 and u ~= 182 and u ~= 186 then ix.use[id] = line end
	end
	for spell, r in pairs(plan and plan.recipes or {}) do
		if r[8] then
			if THING[r[8]] then learn(r[8], THING[r[8]]) key(letters(r[1]), r[8])
			elseif not r[1]:find(":", 1, true) then learn(r[8], r[1]) end
			local at = ix.make[r[8]]
			ix.make[r[8]] = (at and at .. " " or "") .. line .. ":" .. spell
		end
	end
	if ix.n < #CRAFTS then return false end
	for id, line in pairs(ix.use) do      -- the few veins no recipe asks for
		if line == 186 then for _, n in ipairs(NR.gathering.plan(186).nodes) do if n.item == id then learn(id, n.word:gsub("^Rich ", "") .. " Ore") end end end
	end
	return true
end
local function all() if ix and ix.n >= #CRAFTS then return true end if not calm() then return false end repeat until step() return true end
-- The form calls this when it opens: the crafts are read one a moment, so the first letter typed finds them ready
local warming
function T.warm()
	if warming or ix and ix.n >= #CRAFTS then return end
	warming = true
	local function go()
		if not calm() then return C_Timer.After(5, NR.timed(go, "Things.lua warm")) end
		if step() then warming = nil else C_Timer.After(0.05, NR.timed(go, "Things.lua warm")) end
	end
	go()
end
function T.makers(id)                -- who makes it: { { line, spell, r = the recipe }, ... }, the easiest first
	local out = {}
	if not (ix and ix.n >= #CRAFTS) and not calm() then return out end
	for _, line in ipairs(CRAFTS) do     -- (their own tables are enough here: a note's paper needs no list of names)
		local plan = NR.prof.plan(line)
		for spell, r in pairs(plan and plan.recipes or {}) do if r[8] == id then out[#out + 1] = { line = line, spell = spell, r = r } end end
	end
	table.sort(out, function(a, b) if a.r[2] ~= b.r[2] then return a.r[2] < b.r[2] end return a.spell < b.spell end)
	return out
end
local function heavy() local F = NR.farm return F and (F.LOOT or calm() and F.load()) and F.LOOT and F or nil end      -- every item there is, 4 MB: only when nothing else knew
local function wanted(F, id)         -- (not a quest's own thing, it drops for nobody else; nor what the game's makers left lying about)
	local d, name = F.dropInfo(id), F.info(id)
	return not (d and d.src and d.src:find("q%d")) and not (name and (name:find("(NYI)", 1, true) or name:find("(OLD)", 1, true)))
end

-- What the box offers while you type: at most eight, the best first. `quick`: without the heavy folder, for every letter; without it for Enter, or a pause (0.7 ms, 18 when it needs the folder).
function T.find(text, kind, quick)
	local out, seen, link = {}, {}, T.link(text)
	text = (text or ""):lower():match("^%s*(.-)%s*$")
	local function add(id)
		if #out >= 8 or seen[id] or T.bound(id) or kind == "m" and not (ix and ix.make[id]) then return end
		seen[id] = true
		local d = ix and ix.name[id] or NR.farm.LOOT and NR.farm.info(id)
		out[#out + 1] = { id = id, name = game(id) or d or T.name(id) or "?", icon = picture(id), quality = ours(info(id, 3), "number") or 1 }
		if not names[id] then T.name(id) end      -- (asks for it)
	end
	all()
	if link then add(link) return out end
	if #text < 2 then return out end
	local I = C_Item and C_Item.GetItemInfoInstant
	local id = I and ours((I(text)), "number")
	if id then add(id) end
	if ix then
		local k, words, hit, rank = letters(text), {}, {}, {}
		local whole = text:find("^[%w ]+$") and "%f[%w]" .. text .. "%f[%W]"
		for w in text:gmatch("%S+") do words[#words + 1] = w end
		for i, low in pairs(ix.low) do
			local at, by = low:find(text, 1, true), #k > 2 and ix.stem[i]:find(k, 1, true)
			local r = (at == 1 or by == 1) and 0 or (at or by) and 100
			if not r and #words > 1 then r = 200 for _, w in ipairs(words) do if not low:find(w, 1, true) then r = nil break end end end
			if r and (kind ~= "m" or ix.make[i]) then hit[#hit + 1], rank[i] = i, r + #low + ((kind == "m" or ix.use[i]) and 0 or 30) + (whole and not low:find(whole) and 110 or 0) end      -- (what goes into things before what is made, and "bag" the word before "Bagh Nakh")
		end
		table.sort(hit, function(a, b) if rank[a] ~= rank[b] then return rank[a] < rank[b] end return a < b end)
		for _, i in ipairs(hit) do add(i) if #out >= 8 then break end end
	end
	if #out == 0 and not quick and kind ~= "m" and #text > 2 then
		local F = heavy()
		for _, i in ipairs(F and F.find(text, nil, 40) or {}) do if wanted(F, i) then add(i) end end
	end
	return out
end

function T.said(text, id) all() return ix ~= nil and ix.stem[id] == letters(text) end      -- is the text that thing's name and nothing more?

-- ---------------------------------------------------------------- reading what somebody wrote: "can someone bring me 2 stacks of linen cloth please" -> 2589, 40
local COUNT, SKIP, MONEY, PLAIN = {}, {}, {}, {}
local SCROLL = { recipe = true, pattern = true, plans = true, schematic = true, formula = true, manual = true, blueprint = true }
local RIGHT = { engineering = true }      -- (one letter from the start of Engineer's Ink, and yet no slip)
for i, w in ipairs({ "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve" }) do COUNT[w] = i end
for w, n in pairs({ a = 1, an = 1, couple = 2, dozen = 12, fifteen = 15, twenty = 20, thirty = 30, forty = 40, fifty = 50, hundred = 100 }) do COUNT[w] = n end
for w in ("of x the some more extra your good best fresh any pieces piece pcs strips about around like maybe roughly"):gmatch("%S+") do SKIP[w] = true end
for w in ("g gold s silver c copper gp each percent"):gmatch("%S+") do MONEY[w] = true end
for w in ("anvil bleach blight corruption loom persuader salt serenity nightfall blackguard"):gmatch("%S+") do PLAIN[w] = true end      -- things that are also just words: only with a number, or alone
local function slip(a, b, cut, n)       -- one letter wrong, missing or too many, or two swapped, and not in a short word
	local p, s, la, lb = 0, 0, #a, #b
	while p < la and p < lb and a:byte(p + 1) == b:byte(p + 1) do p = p + 1 end
	while s < la - p and s < lb - p and a:byte(la - s) == b:byte(lb - s) do s = s + 1 end
	local most = math.max(la, lb)
	if p + s < most - 1 and not (la == lb and p + s == most - 2 and a:sub(p + 1, p + 2) == b:sub(p + 2, p + 2) .. b:sub(p + 1, p + 1)) then return false end
	for i = 1, n do if p < cut[i][1] then return cut[i][2] >= 5 end end
	return cut[n][2] >= 5
end
-- -> the item, how many (nil: no number in it; never more than a note may ask for), and the number as it was written.
-- On every letter it is fine (a sentence: 0.02 ms, a long one that names nothing: 1 ms). `deep`, once when they leave the box: looks through every item there is (17 ms, 50 the first time).
function T.read(text, deep)
	if type(text) ~= "string" or U.dark(text) then return nil end
	local link = T.link(text)
	all()
	local ix = not SCROLL[text:lower():match("(%a+):%s")] and ix or nil      -- ("Pattern: Linen Bag" is the paper, never the bag)
	if link then text = text:gsub("|c.-|H.-|h%[(.-)%]|h|r", " \1 "):gsub("|H.-|h.-|h", " \1 ") end
	local t = {}
	for w in text:sub(1, 300):lower():gsub("(%d),(%d%d%d)", "%1%2"):gsub("'", ""):gsub("(%d)(%a)", "%1 %2"):gsub("%f[%w]x(%d)", "x %1")
		:gsub("(%d)个", "%1 "):gsub("([\128-\255])(%d)", "%1 %2"):gsub("(%d)([\128-\255])", "%1 %2"):gmatch("[%w\1\128-\255]+") do if #t < 50 then t[#t + 1] = w end end
	local id, from, to, best, grams = link, nil, nil, 0, {}
	for i = 1, #t do
		local k, cut = "", {}
		if t[i] == "\1" then from, to = from or i, to or i end
		for j = i, link and 0 or math.min(#t, i + 6) do
			local s = stem(t[j])
			k = k .. s
			cut[#cut + 1] = { #k, #s }
			local hit = ix and ix.key[k]
			if hit and #k > best and not (PLAIN[k] and #t > 1 and not (t[i + 1] == "x" or t[i - 1] and (tonumber(t[i - 1]) or COUNT[t[i - 1]] or t[i - 1] == "x" or t[i - 2] == "stack"))) then id, from, to, best = hit, i, j, #k end
			grams[#grams + 1] = { k, i, j, #k > 7 and #k < 40 and cut }
		end
	end
	local I = C_Item and C_Item.GetItemInfoInstant
	if not id and I and (deep or not english()) then      -- the game knows the names of its own language, of what it has seen
		for n = 5, 1, -1 do for i = 1, math.min(#t - n + 1, 20) do
			local hit = not id and (n > 1 or #t[i] > 3) and ours((I(table.concat(t, " ", i, i + n - 1))), "number")
			if hit then id, from, to = hit, i, i + n - 1 end
		end end
	end
	local rest = #table.concat(t) - 1      -- (a longer name may hold the words that are left over: "Jade Serpetnblade" is no Jade)
	if ix and not link and (not id or best < rest) then      -- a slip of the finger, when only one thing can be meant
		local sure = id and best or -1
		for _, g in ipairs(grams) do
			for d = -1, g[4] and not ix.key[g[1]] and not RIGHT[g[1]] and #g[1] >= best and #g[1] > sure and 1 or -2 do
				for _, k in ipairs(ix.near[g[1]:sub(1, 1) .. #g[1] + d] or {}) do
					if slip(g[1], k, g[4], g[3] - g[2] + 1) then
						if #g[1] > best then id, from, to, best = ix.key[k], g[2], g[3], #g[1] elseif ix.key[k] ~= id then id = nil end
					end
				end
			end
		end
	end
	local F = deep and not link and (not id or best < rest) and heavy()
	if F then
		local want, held = {}, id and to - from or -1
		for i = 1, #t do for j = i, math.min(#t, i + 6) do
			local k = table.concat(t, "", i, j)
			if j > i or #k > 8 or #t == 1 then
				want[k] = { i, j } if k:find("s$") then want[k:sub(1, -2)] = { i, j } end
				if k:find("es$") then want[k:sub(1, -3)] = { i, j } end
			end
		end end
		local head = {}                  -- (the first letter first: making every one of the names small took 2 MB each time)
		for k in pairs(want) do head[k:byte(1) or 0] = true end
		for i, line in pairs(F.LOOT.items) do
			local _, n = line:find("^%a+|%d+|%d+|")
			local c = n and line:byte(n + 1) or 0
			if head[c >= 65 and c <= 90 and c + 32 or c] then
				local k = line:match("^([^|]*)|", n + 1):lower():gsub("[^%w\128-\255]", "")
				if want[k] and want[k][2] - want[k][1] > held and (#k > best or #k == best and i < id) and wanted(F, i) then id, from, to, best = i, want[k][1], want[k][2], #k end
			end
		end
	end
	if not id or T.bound(id) then return nil end
	-- the number stands before it ("100 runecloth", "2 stacks of"), or behind it ("runecloth x100")
	local n, stack
	local function pile(w) if w == "stack" or w == "stacks" then stack = true return true end end
	local i = (from or 1) - 1
	while t[i] and from - i < 5 and (SKIP[t[i]] or pile(t[i])) do i = i - 1 end
	if t[i] == "couple" or t[i] == "dozen" or t[i] == "hundred" then n = COUNT[t[i]] * (t[i] ~= "couple" and t[i - 1] and (tonumber(t[i - 1]) or COUNT[t[i - 1]]) or 1) else n = t[i] and (tonumber(t[i]) or COUNT[t[i]]) end
	if stack and (t[i] == "half" or n == 1 and t[i - 1] == "half") then n = 0.5 end
	if not n and not stack then
		i = (to or 0) + 1
		while t[i] and i - to < 4 and SKIP[t[i]] do i = i + 1 end
		n = t[i] and tonumber(t[i])
		if n and t[i + 1] then if MONEY[t[i + 1]] then n = nil else pile(t[i + 1]) end end
	end
	if stack then n = (n or 1) * (ours(info(id, 8), "number") or 20) end
	n = n and n >= 1 and math.floor(n) or nil
	return id, n and math.min(n, U.board.MOST), n
end

-- ---------------------------------------------------------------- where it comes from, for the player who reads it. Our own sentences, never a colour in them
local function zoneName(map) return NR.prof.placeName(map) or map == 2521 and "Zephras Isle" or nil end
local function level() return ours(UnitLevel and UnitLevel("player"), "number") or 60 end
local function ways(id)              -- the Professions page knows it best (1.6 MB, once, from an open note)
	if not (NR.profBook and NR.profBook.ways) and not (calm() and NR.pages and NR.pages.load() and NR.profBook and NR.profBook.ways) then return {} end
	local list, wall = NR.profBook.ways(id), nil
	for _, w in ipairs(list) do wall = wall or w.wall end
	if wall then                     -- what stands behind the other side's guards is no way at all: nobody is sent there
		local out = {}
		for _, w in ipairs(list) do if not w.wall then out[#out + 1] = w end end
		list = out[1] and out or { { kind = "walled", wall = wall } }
	end
	if list[1] then return list end
	for _, line in ipairs({ 182, 186 }) do for _, n in ipairs(NR.gathering.plan(line).nodes) do      -- a herb or a vein no recipe asks for
		local z = n.item == id and (NR.gathering.zonesOf(n, NR.gathering.continent((NR.travel.where())) or "K", {})[1] or NR.gathering.zonesOf(n, "K", {})[1] or NR.gathering.zonesOf(n, "E", {})[1])
		if z then return { { kind = "node", line = line, item = id, map = z[1], name = zoneName(z[1]) or "a far place", zone = true } } end
	end end
	return list
end
-- The one way we speak of, and the arrow takes: the first this player can use, not one of pure luck; else simply the first
local function luck(w) return w.kind == "drop" and (w.chance or 0) < 15 or w.kind == "skin" and (w.chance or 0) < 5 or w.few end
-- Can this player do it? (The Professions page asks the same, but only knows once it has been drawn.) false, and what it takes: "Herbalism", or "Mining 65" when they have it and not enough
local function can(w)
	local G, line = NR.gathering, (w.kind == "skin" or w.kind == "hides") and 393 or w.kind == "node" and type(w.line) == "number" and w.line
	if not line then return true end
	local p, need = NR.prof.hasReal() and NR.prof.mine()[line], line == 393 and G.skinNeed(w.low or 1) or line == 182 and NR.prof.HERB_SKILL[w.item] or nil
	if not p then return false, NR.prof.nameOf(line) end
	for _, n in ipairs(not need and G.plan(line).nodes or {}) do if n.item == w.item then need = n.need break end end
	return (p.rank or 0) >= (need or 1), ("%s %d"):format(NR.prof.nameOf(line), need or 1)
end
local function best(id)
	local list = ways(id)
	for _, w in ipairs(list) do if w.kind ~= "make" and not w.away and not luck(w) and can(w) then return w end end
	return list[1]
end
-- A thing people make, that at most lies in somebody's pocket (an alchemist turns water to fire, but fire still comes from fire)
local function crafted(id)
	local m = T.makers(id)[1]
	local w = m and best(id)
	return m ~= nil and (not w or w.kind == "make" or luck(w) or w.kind == "drop" and not m.r[1]:find("^Transmute"))
end
-- The craft it takes: { line, spell, r }, true when this player can make it, and their skill in it (nil: they don't have it)
local function maker(id)
	local have, list = NR.prof.hasReal() and NR.prof.mine() or {}, T.makers(id)
	for _, m in ipairs(list) do if have[m.line] and NR.prof.known(m.line, m.spell) then return m, true, have[m.line].rank or 0 end end
	for _, m in ipairs(list) do if have[m.line] then return m, false, have[m.line].rank or 0 end end
	return list[1]
end
local function crafts(m, n) return math.ceil(n / math.max(1, m.r[11] or 1)) end
-- What is still to get for n of them, bags and bank counted: { { item, count }, ... }. A bolt they can weave themselves counts as its cloth
local function missing(m, n, out, deep)
	out = out or {}
	for _, x in ipairs(n > 0 and m.r[9] or {}) do
		local k = x[2] * crafts(m, n) - math.max(NR.itemCount(x[1]) or 0, NR.itemCountBank(x[1]) or 0)
		local sub, own
		if k > 0 and not deep then sub, own = maker(x[1]) end
		if own and sub.line == m.line then missing(sub, k, out, true)
		elseif k > 0 then
			local at
			for _, o in ipairs(out) do if o[1] == x[1] then at = o end end
			if at then at[2] = at[2] + k else out[#out + 1] = { x[1], k } end
		end
	end
	return out
end
local function lineName(line) return NR.prof.nameOf(line) or line == 129 and "First Aid" or WORK[line] and WORK[line][1] or "the right craft" end
local DO, DOES = { [197] = "sew", [171] = "brew", [185] = "cook", [186] = "smelt" }, { [197] = "sews", [171] = "brews", [185] = "cooks", [186] = "smelts" }
local function verb(line, id, they)      -- (a bar or an essence out of an alchemist's hands is made, not brewed)
	local w = (they and DOES or DO)[line]
	if line == 171 and w and C_Item and C_Item.GetItemInfoInstant then
		local class = select(6, C_Item.GetItemInfoInstant(id))
		if class and class ~= 0 then w = nil end
	end
	return w or they and "makes" or "make"
end
local function made(v, id)
	local m, can, rank = maker(id)
	if not m then return nil end
	local one = v.n == 1
	local who = ("Somebody with %s %s %s."):format(lineName(m.line), verb(m.line, id, true), one and "this" or "these")
	if v.mine or not rank then return who end
	if not can then return who .. (rank < (m.r[2] or 0) and (" It takes %d, and you have %d."):format(m.r[2], rank) or " You haven't learned it yet.") end
	local say, left = ("You can %s %s"):format(verb(m.line, id), one and "this" or "these"), missing(m, (v.n or 1) - T.have(v))
	if T.have(v) >= (v.n or 1) then return say .. "." end
	if #left == 0 then return say .. ", and you have all it takes." end
	local function part(x) return x[2] .. " " .. (T.many(T.name(x[1]), x[2]) or "of something") end
	return say .. ". You still need " .. part(left[1]) .. (#left == 2 and " and " .. part(left[2]) or #left > 2 and " and " .. #left - 1 .. " other things" or "") .. "."
end
local function came(v, w)            -- one way of ours in words
	local k = w.kind
	local at = (w.place or w.map and zoneName(w.map)) and " in " .. (w.place or zoneName(w.map)) or ""
	local more = ""
	if not v.mine then
		local ok, craft = can(w)
		if not ok and craft then more = " You need " .. craft .. " for it."
		elseif (k == "drop" or k == "skin") and w.elite then more = " Better not alone."
		elseif (k == "drop" or k == "skin") and w.hard then more = " They are above your level." end
	end
	if k == "vendor" then return ("Sold by %s %s."):format(w.name, NR.prof.inPlace(w)) .. (w.late and w.when and " " .. w.when .. "." or "")
	elseif k == "node" then return (w.line == 182 and "Grows in " or w.line == 186 and "Mined in " or w.line == "fish" and "Fished in " or w.line == "clam" and "Found in clams in " or "Found in ") .. w.name .. "." .. more
	elseif k == "fish" then return "Fished in " .. w.name .. "."
	elseif w.box then return ("Found in a %s, from %s%s."):format(w.box, w.name, at)
	elseif k == "drop" then return "Drops from " .. w.name .. at .. "." .. more
	elseif k == "skin" then return "Skinned from " .. w.name .. at .. "." .. more
	elseif k == "hides" then return ("Skinned from beasts of level %d to %d."):format(w.low, w.high) .. more
	elseif k == "wide" then return ("Drops from many foes of level %d to %d."):format(w.low, w.high)
	elseif k == "gear" then return ("Comes out of disenchanted gear, item level %d to %d."):format(w.low, w.high)
	elseif k == "quest" then return "From the quest " .. w.title .. "."
	elseif k == "box" then return "Found inside " .. w.name .. "."
	elseif k == "told" then return w.name .. ". " .. w.small .. "."
	elseif k == "walled" then return ("Only in %s, past its guards."):format(w.wall)
	elseif k == "theirs" then return ("Only the %s can buy it."):format(w.side == "A" and "Alliance" or "Horde")
	elseif k == "make" then
		local p = NR.prof.hasReal() and NR.prof.mine()[w.line]
		if p and (p.rank or 0) >= (w.at or 0) and not v.mine then return ("You can %s %s."):format(verb(w.line, T.item(v)), v.n == 1 and "this" or "these") end
		return ("Somebody with %s %s %s."):format(lineName(w.line), verb(w.line, T.item(v), true), v.n == 1 and "this" or "these")
	end
	return nil
end
local RACE = { "Human", "Orc", "Dwarf", "Night Elf", "Undead", "Tauren", "Gnome", "Troll" }
local CLASS = { "Warrior", "Paladin", "Hunter", "Rogue", "Priest", nil, "Shaman", "Mage", "Warlock", nil, "Druid" }
local function named(fn, id, field, own)
	local i = (id or 0) > 0 and C_CreatureInfo and C_CreatureInfo[fn] and C_CreatureInfo[fn](id)
	return type(i) == "table" and ours(i[field], "string") or own[id]
end
local function foe(v) return v.foe or v.what and U.board.foe(v.what) or nil end
local function hunted(v)             -- honest: it is where they were, and when
	local f = foe(v)
	if not f then return nil end
	local race, class = named("GetRaceInfo", f.race, "raceName", RACE), named("GetClassInfo", f.class, "className", CLASS)
	if class and race and english() then class = class:lower() end
	local who = race and class and race .. " " .. class or race or class
	local lv = f.level > 0 and "level " .. f.level or "too high a level to read"
	local at = f.map and f.map > 0 and zoneName(f.map)
	return ("%s player. %s."):format(UnitFactionGroup("player") == "Alliance" and "A Horde" or "An Alliance", who and who .. ", " .. lv or lv:gsub("^%l", string.upper))
		.. (at and (" Last seen in %s, %s."):format(at, U.say.ago(f.at)) or "")
end
local spot                           -- (below: the place of a dungeon, a quest, a zone)
local function place(v)
	if v.kind == "k" then return hunted(v) end
	if v.kind == "h" then return spot(v.what or "", "words") end
	local id = v.kind ~= "o" and T.item(v)
	if not id then return nil end
	local w = v.kind == "b" and best(id)
	if w and w.kind ~= "make" and not crafted(id) then return came(v, w) end
	local s = made(v, id) or w and came(v, w)
	if s then return s end
	local ok, facts = pcall(function() return calm() and NR.tips and NR.tips.facts() end)      -- anything else foes drop or somebody sells: the item tips know a line
	s = ok and facts and facts.from(id)
	return s and s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub(" %([%d%.]+%%%)", ""):gsub(" %(under 1%%%)", ""):gsub("^(Sold by [^,]+), ", "%1 in "):gsub("^(Drops from %u[^,]+), ", "%1 in ") .. "." or nil
end
function T.where(v) local s = place(v) return s and (s:gsub(" in The ", " in the ")) or nil end      -- "The Barrens" alone, "in the Barrens" in a sentence

-- Which stories suit it (U.words.suits). The game's own sort of a thing says what it is: a Philosopher's Stone is nothing for the
-- forge, and jumper cables keep nobody warm. What fits nowhere gets the stories that suit anything.
local WEAR = {}
for w in ("HEAD SHOULDER BODY CHEST ROBE WAIST LEGS FEET WRIST HAND CLOAK"):gmatch("%a+") do WEAR["INVTYPE_" .. w] = true end
function T.kind(v)
	if v.kind == "k" then return "hunt" end
	if v.kind == "h" then return ({ d = "dungeon", q = "quest", p = "place" })[(v.what or ""):sub(1, 1)] or "help" end
	local id = v.kind ~= "o" and T.item(v)
	if not id then return "any" end
	local _, class, sub, slot
	if C_Item and C_Item.GetItemInfoInstant then _, _, _, slot, _, class, sub = C_Item.GetItemInfoInstant(id) end
	class, sub, slot = ours(class, "number"), ours(sub, "number"), ours(slot, "string")
	local name, line, use = (ix and ix.name[id] or T.name(id) or ""):lower(), T.makers(id)[1], ix and ix.use[id]
	line = line and line.line
	local function ends(...) for _, w in ipairs({ ... }) do if name:find(w .. "$") then return true end end end
	local function is(c, s) return not class or class == c and (not s or sub == s) end      -- (a game that says nothing: the name has to do)
	local drink = is(0) and (name:find("potion") or name:find("elixir") or name:find("^flask of") or name:find("draught") or class and sub and sub >= 1 and sub <= 3)
	local raw = name:find("^raw ") or name:find(" raw ")
	local meal = is(0) and (line == 185 or class and sub == 5) and not raw and not ends("kit", "oven")
	if v.kind == "m" then
		if class == 1 or not class and ends("bag", "pouch", "pack", "satchel") then return "bag" end
		if class == 2 and not name:find("satchel") then return "weapon" end      -- (a satchel of bombs is thrown)
		if class == 4 and WEAR[slot or ""] then return "worn" end
		return (drink or meal) and "brew" or "make"
	end
	if class == 2 or class == 4 or class == 9 or SCROLL[name:match("^(%a+):") or ""] then return "any" end      -- gear, and the paper a recipe is on
	for _, l in ipairs({ 182, 186 }) do for _, n in ipairs(NR.gathering.plan(l).nodes) do if n.item == id then return l == 182 and "herb" or "ore" end end end
	return class == 7 and sub == 9 and "herb" or is(7) and (ends("cloth") or name:find("^bolt of")) and "cloth" or is(7) and ends("leather", "hide") and "leather"
		or (is(7, 7) and ends(" bar", " stone") or ends(" ore")) and "ore" or drink and "drink" or class and meal and "meal"
		or (raw or class == 7 and sub == 8 or use == 185 and (class ~= 7 or name:find("spice"))) and "food" or meal and "meal" or "any"
end

-- ---------------------------------------------------------------- a hand: dungeons, quests, places. "d<dungeon>", "q<number>", "p<map>" (base 36), "x"
local ART = { ragefire = 132349, wailingcaverns = 236425, deadmines = 236409, blackfathom = 236403, stockade = 236404, gnomeregan = 236424, razorfenkraul = 236405, razorfendowns = 236400, uldaman = 236401, zulfarrak = 236406,
	maraudon = 236432, sunkentemple = 236434, blackrockdepths = 236410, lowerblackrock = 236429, upperblackrock = 236408, d229 = 236718, moltencore = 236718, blackwinglair = 134154, onyxia = 134153, zulgurub = 236413,
	ruinsofahnqiraj = 236428, templeofahnqiraj = 236407, naxxramas = 236489, sm_graveyard = 134503, sm_library = 134503, sm_armory = 134503, sm_cathedral = 134503, d189 = 134503 }
local LAND = "1411=236756,1412=236809,1413=236717,1416=236711,1417=236712,1418=236716,1419=236720,1420=236849,1421=236830,1422=236851,1423=236760,1424=236779,1425=236780,1426=236755,1427=236815,1428=236734,1429=236761,1430=236741,1431=236757,1432=236808,1433=236814,1434=236844,1435=236845,1436=236852,1437=236853,1439=236739,1440=236713,1441=236848,1442=236831,1443=236742,1444=236764,1445=236758,1446=236846,1447=236714,1448=236763,1449=236850,1451=236829,1452=236854,1453=135748,1454=135744,1455=236805,1456=135750,1457=236740,1458=135751,"
local MAP, NOTE, HAND, DOOR = 134269, 134328, 134149, 136216      -- a map, a paper, somebody looking for company, a dungeon with no picture of its own
local SHORT = { deadmines = "the Deadmines", stockade = "the Stockade", sm_graveyard = "the Scarlet Graveyard", sm_library = "the Scarlet Library", sm_armory = "the Scarlet Armory", sm_cathedral = "the Scarlet Cathedral",
	diremaul_east = "Dire Maul East", diremaul_west = "Dire Maul West", diremaul_north = "Dire Maul North", excavationsite = "the Excavation Site", barrowdeeps = "the Barrow Deeps", d229 = "Blackrock Spire", sunkentemple = "the Sunken Temple", templeofahnqiraj = "Ahn'Qiraj", dalaran = "Dalaran" }
local LONG = { deadmines = "The Deadmines", stockade = "The Stockade" }
local CALLED = "rfc=ragefire wc=wailingcaverns vc=deadmines dm=deadmines sfk=shadowfang bfd=blackfathom stocks=stockade gnomer=gnomeregan rfk=razorfenkraul rfd=razorfendowns sm=d189 zf=zulfarrak mara=maraudon st=sunkentemple brd=blackrockdepths brs=d229 lbrs=lowerblackrock ubrs=upperblackrock scholo=scholomance strat=stratholme mc=moltencore bwl=blackwinglair ony=onyxia zg=zulgurub aq=templeofahnqiraj aq40=templeofahnqiraj aq20=ruinsofahnqiraj naxx=naxxramas "
local halls, hall = nil, {}          -- { { key, name, short, lo, hi, raid, g, w }, ... } by level, and the same by key
local function dungeons()
	if halls then return halls end
	halls = {}
	local function add(gid, g, w, key)
		local d = { key = key, name = LONG[key] or w and w.name or g.name, lo = w and w.lo or g.lo or 60, hi = w and w.hi or g.hi or 60, raid = g.raid, gid = gid, g = g, w = w }
		d.short = SHORT[key] or d.name:gsub(" Chasm$", ""):gsub(" Keep$", ""):gsub(" Deeps$", ""):gsub(" Stronghold$", ""):gsub(" Spire$", ""):gsub("^The ", "the ")
		if not english() then      -- the game's own word for it, where it has one
			local own = not w and GetRealZoneText and ours(GetRealZoneText(gid), "string")
			if own then d.name, d.short = own, own end
		end
		halls[#halls + 1], hall[key] = d, d
	end
	for gid, g in pairs(NR.dungeonGuides or {}) do
		add(gid, g, nil, g.key or "d" .. gid)
		for _, w in ipairs(g.wings or {}) do if w.key then add(gid, g, w, w.key) end end
	end
	table.sort(halls, function(a, b) if a.lo ~= b.lo then return a.lo < b.lo end return a.name < b.name end)
	return halls
end
local function questRow(q) return _G.NakisRoadQuestDB and NakisRoadQuestDB[q] end
local function questName(q)
	local QL = C_QuestLog or {}
	local r = questRow(q)
	local t = QL.GetTitleForQuestID and ours(QL.GetTitleForQuestID(q), "string") or r and ours(r[1], "string") or NR.qdb and NR.qdb.theirs[q]
	if not t then ask("q" .. q, QL.RequestLoadQuestByID, q) end
	return t
end
local function read(what)            -- "d", the dungeon; "q", its number; "p", its map
	local k, rest = (what or ""):match("^([dqp])([%w_]+)$")
	if k == "d" then dungeons() return hall[rest] and k, hall[rest] end
	local n = k and C.num(rest, 9999999)
	return n and k, n
end
function T.helpName(what)            -- "Ragefire Chasm", "Ragefire"
	local k, d = read(what)
	if k == "d" then return d.name, d.short end
	local s = k == "q" and (questName(d) or "A quest") or k == "p" and zoneName(d)
	if s then return s, s == "A quest" and "a quest" or k == "p" and s:gsub("^The ", "the ") or s end
	return "A hand", "A hand"
end
local function helpIcon(what)
	local k, d = read(what)
	return k == "d" and (ART[d.key] or DOOR) or k == "q" and NOTE or k == "p" and (tonumber(LAND:match(d .. "=(%d+),")) or MAP) or HAND
end
local function levels(d) return (d.raid and "Raid, level " or d.lo == d.hi and "Level " or "Levels ") .. (d.lo == d.hi and d.lo or d.lo .. " to " .. d.hi) end
function spot(what, words)           -- the place, or what the note says about it
	local k, d = read(what)
	if k == "d" then
		local side = not d.w and NR.dungeon and NR.dungeon.sideDoor and NR.dungeon.sideDoor(d.g)
		local at = side or d.w and d.w.door or d.g.door or d.g.wings and d.g.wings[1] and d.g.wings[1].door
		at = at and at.map and at.x and at.y and at or nil
		if words then return levels(d) .. "." .. (at and zoneName(at.map) and " The way in is in " .. zoneName(at.map) .. "." or "") end
		return at and { map = at.map, x = at.x, y = at.y, name = d.name, how = "door" } or nil
	elseif k == "q" then
		local q = (NakisRoadQuestDB or calm()) and NR.qdb and NR.qdb.get(d) or nil
		local at = q and (NR.side and NR.side.workAt and NR.side.workAt(d) or q.giver and q.giver.pos)
		if words then return q and (q.level and "A quest for level " .. q.level .. "." or "A quest.") .. (at and zoneName(at[1]) and " It is in " .. zoneName(at[1]) .. "." or "") or nil end
		return at and { map = at[1], x = at[2], y = at[3], name = q.name, how = "quest" } or nil
	elseif k == "p" and not words then
		local m, x, y = NR.gathering.spot(d)
		return { map = m, x = x, y = y, name = zoneName(d) or "there", zone = true, how = "zone" }
	end
	return nil
end
-- What somebody may want a hand with: { what, name, icon, sub }, eight at most. Nothing typed: their own log, and the dungeons of their level
function T.help(text)
	text = (text or ""):lower():match("^%s*(.-)%s*$")
	local list, seen, lv, QL = {}, {}, level(), NR.questLog
	local function add(what, name, sub, rank)
		local low, t = " " .. name:lower():gsub("^the ", ""), text:gsub("^the ", "")
		local at = text == "" and 1 or low:find(" " .. t, 1, true) or rank < 4 and #t > 3 and low:find(t, 1, true)      -- (a quest only by the start of a word)
		local twin = what:sub(1, 1) == "q" and name or what
		if seen[twin] or not (at or rank == 0) then return end
		seen[twin] = true
		list[#list + 1] = { what = what, name = name, icon = helpIcon(what), sub = sub, rank = rank + (at == 1 and 0 or 10) }
	end
	local mine = 0
	for i = 1, QL and QL.GetNumQuestLogEntries and QL.GetNumQuestLogEntries() or 0 do
		local q = QL.GetInfo(i)
		if q and not q.isHeader and not q.isHidden and ours(q.title, "string") and ours(q.questID, "number") and (text ~= "" or mine < 4) then
			mine = mine + 1
			add("q" .. C.b36(q.questID), q.title, "In your log" .. (ours(q.level, "number") and q.level > 0 and ", level " .. q.level or ""), 1)
		end
	end
	local short = text ~= "" and (" " .. CALLED):match(" " .. text:gsub("%p", "%%%0") .. "=(%S+) ")
	for _, d in ipairs(dungeons()) do
		if short and (short == d.key or hall[short] and not hall[short].w and hall[short].g == d.g) then add("d" .. d.key, d.name, levels(d), 0)
		elseif text ~= "" or not d.raid and lv >= d.lo - 2 and lv <= d.hi + 2 then add("d" .. d.key, d.name, levels(d), 2) end
	end
	if #text > 1 then
		for map in ((NR.gatherZones or "") .. ",2521="):gmatch("(%d+)=") do
			map = tonumber(map)
			local name = zoneName(map)
			if name then add("p" .. C.b36(map), name, map >= 1453 and map <= 1458 and "A city" or "A zone", 3) end
		end
		if #text > 2 and (_G.NakisRoadQuestDB or calm()) and NR.qdb then
			for _, q in ipairs(NR.qdb.find(text, 40)) do local r = questRow(q) if r and not NR.qdb.aside(r) then add("q" .. C.b36(q), questName(q) or r[1], "A quest" .. (r[2] and r[2] > 0 and ", level " .. r[2] or ""), 4) end end
		end
	end
	table.sort(list, function(a, b) if a.rank ~= b.rank then return a.rank < b.rank end return a.name < b.name end)
	for i = #list, 8, -1 do if i > 8 or text == "" then list[i] = nil end end
	if text == "" or #list == 0 then list[#list + 1] = { what = "x", name = "A hand", icon = HAND, sub = "Something else. Say it in your own words." } end
	return list
end

-- ---------------------------------------------------------------- where the arrow goes: { map, x, y, name, zone = true (being in the zone is enough), how }, or nil. Asked when the button is pressed
function T.target(v)
	if v.kind == "h" then return spot(v.what or "") end
	if v.kind == "k" then local f = foe(v) return f and (f.map or 0) > 0 and { map = f.map, x = f.x, y = f.y, name = zoneName(f.map) or "there", how = "seen" } or nil end
	local id = v.kind ~= "o" and T.item(v)
	if not id then return nil end
	local function go(item)
		local first = best(item)
		if not (first and first.map and (first.x or first.zone)) then
			first = nil
			for _, w in ipairs(ways(item)) do if w.map and (w.x or w.zone) then first = w break end end
		end
		if not first then return nil end
		if first.x then return { map = first.map, x = first.x, y = first.y, name = first.name, how = first.kind } end
		local m, x, y = NR.gathering.spot(first.map)      -- a herb gets its zone, never a mark on the map
		return { map = m, x = x, y = y, name = first.name, zone = true, how = first.kind }
	end
	local at = v.kind == "b" and not crafted(id) and go(id)
	if at then return at end
	local m, can = maker(id)
	if m then
		for _, x in ipairs(can and missing(m, (v.n or 1) - T.have(v)) or {}) do at = go(x[1]) if at then return at end end
		return nil
	end
	local F = v.kind == "b" and heavy()
	for _, s in ipairs(F and F.sources(id, {}) or {}) do
		local p = s.map and s.ref and s.how ~= "forquest" and F.spotsOf(s.ref, s.map)
		local to = p and p[1] and { map = s.map, x = p[1][1], y = p[1][2], name = s.giver or s.name, how = s.how }
		if to and not (NR.profBook and NR.profBook.walled and NR.profBook.walled(to)) then return to end
	end
	return nil
end

-- ---------------------------------------------------------------- what would be fair: the higher of what it costs and the time it takes, never more than twice what it costs
local function silver(c) c = math.max(100, math.floor(c / 100 + 0.5) * 100) return math.min(U.board.PAY, c >= 10000 and math.floor(c / 500 + 0.5) * 500 or c) end
local function wage(lv) return NR.farm.enough(math.max(1, math.min(60, lv))) end      -- an hour of somebody that level: a guess of ours, 20 silver early on, 3 gold at 60
local function shop(id)              -- copper each to buy, seconds old, or "vendor" when a vendor always has it
	for _, line in ipairs(CRAFTS) do local at = NR.profs[line] and NR.profs[line].vendor and NR.profs[line].vendor[id] if at and at > 0 then return at, "vendor" end end
	local each, _, age = NR.farm.price(id, true)
	local usual = each and NR.farm.usual(id)
	return each and (usual and math.min(each, usual) or each), age      -- (one freak listing counts for nothing)
end
local PER = { [182] = 1.8, [186] = 1.6 }      -- herbs and ore from one plant or vein
local rate
function rate(id)                    -- how many an hour, the level that takes, and what one does for it
	for line, per in pairs(PER) do for _, n in ipairs(NR.gathering.plan(line).nodes) do if n.item == id then
		local z = NR.gathering.zonesOf(n, NR.gathering.continent((NR.travel.where())) or "K", {})[1]
		return math.max(18, math.min(50, 14 + (z and z[2] or 20) / 5)) * per, n.need / 5 + 5, "gather"
	end end end
	for _, s in ipairs(NR.gathering.plan(186).smelts) do      -- a bar: the ore for it
		local ore = s[1] and (s[1][3] or s[1][1])
		if ore and ix and ix.name[id] == s.name:gsub("^Smelt ", "") .. " Bar" and ore ~= id then local r, need = rate(ore) return r, need, "gather" end
	end
	for _, w in ipairs(ways(id)) do if w.kind == "fish" or w.kind == "node" and w.line == "fish" then return 90, 10, "catch" end end
	for _, w in ipairs(ways(id)) do if (w.kind == "drop" or w.kind == "skin") and (w.chance or 0) > 0 and not w.elite then return 80 * w.chance / 100, w.high or 60, "find" end end
end
local function goods(id, n)          -- "They were about 12 silver at the auction house 3 days ago."
	local each, age = shop(id)
	if not each then return nil end
	local c, it = each * n, n == 1 and "It" or "They"
	local about = c < 100 and "less than 1 silver" or "about " .. U.say.money(silver(c))
	if age == "vendor" then return c, ("A vendor sells %s for %s."):format(it == "It" and "it" or "them", about), true end
	local old, when = age and age > NR.farm.OLD, NR.farm.tipAge(age)
	return c, ("%s %s %s at the auction house%s."):format(it, n == 1 and "was" or "were", about, when and " " .. when or " when you last looked"), not old
end
local STUFF = { [197] = { "Cloth", "cloth", "sewing" }, [165] = { "Leather", "leather", "stitching" }, [164] = { "Bar", "metal", "smithing" }, [171] = { "", "herbs", "brewing" }, [185] = { "", "ingredients", "cooking" }, [202] = { "", "parts", "tinkering" }, [129] = { "Cloth", "cloth", "work" } }
local cost
function cost(id, lv, deep)          -- copper for one, and true when every price in it is known
	local each = shop(id)
	if each then return each, true end
	local r, need = rate(id)
	if r and not crafted(id) then return wage(math.min(lv, need)) / r, false end
	local m = deep < 3 and T.makers(id)[1]
	if not m then return math.max(50, (ours(info(id, 11), "number") or NR.farm.vendorOf(id) or 0) * 4), false end      -- (a vendor gives about a quarter)
	local sum, sure = 0, true
	for _, x in ipairs(m.r[9]) do local c, ok = cost(x[1], lv, deep + 1) sum, sure = sum + c * x[2], sure and ok end
	return sum / math.max(1, m.r[11] or 1), sure
end
local function making(id, n, lv)     -- what goes in, and thanks for the work
	local m = maker(id)
	if not m then return nil end
	local sum, blank, top, most = 0, false, nil, 0
	for _, x in ipairs(m.r[9]) do
		local c, ok = cost(x[1], lv, 1)
		c = c * x[2] * crafts(m, n)
		sum, blank = sum + c, blank or not ok
		if c > most then top, most = x[1], c end
	end
	local s, name = STUFF[m.line], ix and ix.name[top] or ""
	local fits = s and (s[1] == "" and (m.line ~= 171 or ix and ix.use[top] == 182) or s[1] ~= "" and name:find(s[1], 1, true) or s[1] == "Cloth" and name:lower():find("cloth"))
	local pay = sum + math.max(100, sum * 0.2, wage(math.min(lv, (m.r[2] or 0) / 5 + 5)) * crafts(m, n) / 120)      -- (half a minute each)
	local word = fits and s[2] or "materials"
	local about = sum < 100 and "less than 1 silver" or "about " .. U.say.money(silver(sum))
	return pay, blank and ("A guess from the %s and the work. Not every part has a price yet."):format(word)
		or ("The %s cost%s %s. The rest is thanks for the %s."):format(word, (word == "cloth" or word == "leather" or word == "metal") and "s" or "", about, s and s[3] or "work"), not blank
end
-- e = { kind, what, n } -> { pay (copper, whole silver), low, high (under and over that it is little, or generous), sure = false: a guess, why = one sentence }
function T.fair(e)
	local lv, n, pay, why, sure = level(), math.max(1, e.n or 1), nil, nil, false
	local id = T.item(e)
	all()
	if e.kind == "k" then
		local f = foe(e)
		pay, why = wage(math.min(lv, f and f.level > 0 and f.level or lv)), "It can take an hour."
	elseif e.kind == "h" then
		local k, d = read(e.what)
		local mins = k == "q" and 20 or k == "p" and 15 or 10
		if k == "d" then
			local run = (NR.pages and (NR.pages.loaded or calm() and NR.pages.load())) and NR.dungeon and NR.dungeon.runMinutes
			mins = d.raid and 150 or d.g.wings and not d.w and 60 or run and run(d.key, d.w or d.g) or 45
		end
		pay = wage(k == "d" and math.min(lv, d.hi) or lv) * mins / 60
		why = mins >= 120 and "It takes most of an evening." or ("It takes about %d minutes."):format(mins)
	elseif id then
		local shelf, seen, fresh = goods(id, n)
		if e.kind == "m" then
			pay, why, sure = making(id, n, lv)
			if pay and shelf and (not sure or pay > shelf * 2) then pay, why, sure = math.min(shelf * 2, math.max(shelf, pay)), seen, fresh end
		end
		if not pay then
			local r, need, how = rate(id)
			local hours = r and n / r
			local time = r and hours * wage(math.min(lv, need))
			if not shelf and crafted(id) then pay, why, sure = making(id, n, lv)
			elseif shelf then pay, why, sure = math.min(shelf * 2, math.max(shelf, time or 0)), seen, fresh
			elseif time then
				local m = math.max(5, math.floor(hours * 12 + 0.5) * 5)
				pay, why = time, ("It takes about %s to %s %s."):format(m > 90 and math.floor(m / 60 + 0.5) .. " hours" or m .. " minutes", how, n == 1 and "it" or "them")
			else
				local sell = ours(info(id, 11), "number") or NR.farm.vendorOf(id)      -- what a vendor gives is the least it is worth
				pay, why = math.max(wage(lv) / 12, (sell or 0) * n * 3), "No price is known for " .. (n == 1 and "it" or "them") .. " yet."
			end
		end
	end
	local least = id and pay and (ours(info(id, 11), "number") or NR.farm.vendorOf(id) or 0) * n or 0
	if least > (pay or 0) then pay, sure, why = least, false, "A vendor gives this much for " .. (n == 1 and "it" or "them") .. "." end      -- (nobody should lose on a favor)
	pay, why = pay or wage(lv) / 4, why or "Pay what you think is right."
	local most = lv < 40 and wage(lv) * (lv < 20 and 2.5 or 5) or U.board.PAY      -- nobody early on has the gold of a 60
	if pay > most then pay, sure, why = most, false, lv >= 40 and "It is worth more, but a note can promise 100 gold at most." or "It is worth more, but that is a lot of gold at your level." .. (n > 1 and " Ask for fewer, or a bit at a time." or "") end
	pay = silver(pay)
	return { pay = pay, low = math.min(pay, silver(pay * 0.75)), high = silver(pay * 1.35), sure = sure, why = why }
end

-- ---------------------------------------------------------------- what a note calls it: T.need under "What to bring", T.title on the board
local function thing(v, id) return T.many(T.name(id), v.n) or "of something" end      -- (its name is on the way: "6 of something")
function T.need(v)
	local id = T.item(v)
	if v.kind == "k" then return v.foe and v.foe.name or "A hunt" end      -- (over: the name is gone)
	if v.kind == "o" then return id and (v.n > 0 and v.n .. " " or "") .. thing(v, id) or nil end
	if v.kind == "h" then return (T.helpName(v.what)) end
	return id and thing(v, id) or "A hand"
end
function T.title(v)
	if v.kind == "k" then return v.foe and v.foe.name:match("^[^%s]+") or "A hunt" end
	if v.kind == "o" then local s = v.skills[1] return s and s.name .. " " .. s.rank or "A pair of hands" end
	if v.kind == "h" then
		local _, s = T.helpName(v.what)
		return s == "A hand" and s or (v.what:sub(1, 1) == "q" and "Help with " or "Help in ") .. s
	end
	return T.item(v) and v.n .. " " .. T.need(v) or "A hand"
end
function T.icon(v)
	if v.kind == "o" and v.skills and v.skills[1] then return v.skills[1].icon end
	if v.kind == "h" then return helpIcon(v.what) end
	if v.kind == "k" then local f = foe(v) return f and ({ 626008, 626003, 626000, 626005, 626004, nil, 626006, 626001, 626007, nil, 625999 })[f.class] or 132349 end
	local id = T.item(v)
	return id and picture(id) or HAND
end
