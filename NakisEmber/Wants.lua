-- Wants.lua: the line at the bottom of the card. One thing at a time, in one voice: what to do, then a
-- short why ("Hand in 10 quests, 12,400 XP").
-- It said up to five things in one row, in five ways, and an alert hid the
-- rest without a word. Now everything that can want you is written here, in one place and one shape;
-- the card (Window.lua drawFoot) shows the first, how many more wait, and a list of them on a click.
--
-- A want: { kind, rank, icon, text, note, hot, act, does, tip }
--   text  what to do, short enough for a narrow card      note  the why or where: goes first when room is short
--   whole its note is never left out, it takes a second row
--   act   what a click does, `does` says it               tip   writes what the hover adds (worked out on hover only)
-- Each kind fills a table of its own over and over, so a redraw leaves next to nothing behind.
--
-- The order, first to last: what can't wait (bags full, gear breaking), where the arrow is off to, bags
-- and gear getting there, a profession standing still, what is right here in town, then what can wait.

local _, NR = ...
if NR.twin then return end
local G = NR.guide
local A = {}
NR.wants = A

A.ELSEWHERE = 4            -- finished quests waiting far off before the line says so (G.WAIT_MIN)
A.FOLDED60 = 30            -- a card folded at 60 says only what ranks this high: what can't wait
A.WORST = 0.10             -- gear this worn can't wait

local function plain(t) return (t:gsub("%s*·%s*", ", "):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
-- (Nearest is one of the pages: without them a click says why, and the hover too)
local function go(how, ...) if NR.nearest and NR.pages.need() then NR.nearest[how](...) end end
local function walk(kind) return function() go("goKind", kind) end end
local function near(b, kind)
	local said = NR.nearest and NR.nearest.nearLine
	if NR.nearest then b.line(said and said(kind) or NR.gone("NakisEmber_Pages"), "quiet") end
end
local function many(n, one, more) return n == 1 and one or more:format(n) end
local function hereMap()
	local m = NR.travel and NR.travel.where and NR.travel.where()
	return m or NR.map or C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player") or nil
end

-- Each kind: fill(w) says its text, note and rank and returns true, or nothing when it wants nothing.
local kinds, wants = {}, {}
local function want(kind, icon, fill, act, does, tip)
	local w = { kind = kind }
	wants[#wants + 1] = w
	kinds[#kinds + 1] = function()
		w.rank, w.text, w.note, w.hot, w.whole = nil, nil, nil, nil, nil
		w.icon, w.act, w.does, w.tip = icon, act, does, tip
		return fill(w) and w or nil
	end
end

-- ---------------------------------------------------------------- bags and gear
local lowGear, lowBags
want("bags", "warn", function(w)
	local T = NR.town
	if not (T and T.alert) then return end
	local free, worn = T.free, T.worn
	lowBags, lowGear = free and free <= T.FEW_SLOTS, worn and worn <= T.WORN
	local bags = lowBags and (free == 0 and "bags full" or many(free, "1 bag slot left", "%d bag slots left")) or nil
	local gear = lowGear and ("gear at %d%%"):format(math.floor(worn * 100 + 0.5)) or nil
	w.hot = lowBags and free == 0 or lowGear and worn <= A.WORST or false
	w.text = lowBags and lowGear and "Sell and repair" or (lowGear and "Repair " or "Sell ") .. (w.hot and "now" or "soon")
	w.note = bags and gear and (free == 0 and bags or gear) or bags or gear      -- (both: the hover says the other)
	w.rank = w.hot and 10 or 30
	return true
end, function() go("goKind", lowGear and "repair" or "vendor", "vendor") end, "point the arrow at the nearest one", function(b)
	if lowBags and lowGear then
		local T = NR.town
		b.line(T.free == 0 and ("Your most worn piece is at %d%%."):format(math.floor(T.worn * 100 + 0.5)) or many(T.free, "1 bag slot left.", "%d bag slots left."))
	end
	if lowGear then b.line("Your gear wears out as you fight, and at 0% it stops helping you. Some shops repair it for a little money.") end
	if lowBags then b.line("Any shop buys the things you don't need. Grey items are a good start.") end
	near(b, lowGear and "repair" or "vendor")
end)

-- ---------------------------------------------------------------- where the arrow is off to, and a class quest here
-- Side.lua says it whole ("Arrow to Grazle in Felwood", "Side trip: Willix, from Aggem in The Barrens"): here
-- it is told as a thing and a place.
want("trip", "walk", function(w)
	if NR.side and A.crafting() then return end      -- (the craft's line tells it)
	local t, why = nil, nil
	if NR.side then t, why = NR.side.alert() end
	if not t then return end
	local S, W = NR.side, NR.window
	if W.sixty and W.sixty.leading then return end                     -- (the goal above already says where the arrow goes)
	local dg = W.dungeonStop                                           -- a dungeon's tab already shows that pickup as its step
	if dg and dg.pickup and dg.name and t:find(dg.name, 1, true) then return end
	local a, b = t, why
	if not b then a, b = t:match("^(.-), (from .+)$") end
	if not a then a, b = t:match("^(Arrow to .-) (in .-)$") end
	if not a then a, b = t:match("^(Side trip: hand in .-) (to .+)$") end
	w.text, w.note = a or t, b
	if t:find(" quest here: ", 1, true) then
		w.icon, w.rank, w.act, w.does = "pickup", 50, nil, nil
	else
		w.rank, w.whole = 20, S.elsewhere() ~= nil
		if w.whole then w.does = NR.atSixty and "stop the arrow" or w.does
		elseif not (S.queue[1] or S.door or S.lead) then w.act, w.does = nil, nil      -- (a dungeon's own hand-in ends with its tab)
		elseif NR.atSixty then w.does = "stop the arrow" end
	end
	return true
end, function() NR.side.stop() end, "back to your route")

-- ---------------------------------------------------------------- professions
-- Profession.lua answers for itself (NR.prof.cardLine: text, note, urgent, page, tip); before it can,
-- its lines are read here: something to make now, a rank or a recipe to learn.
local NEEDS = { craft = 1, train = 2, learn = 2 }
local page, teacher                -- the skill line it is about; its nearest trainer on your continent, when that is what it takes
local function lineOf(name)
	for _, set in ipairs({ NR.profs or {}, NR.gather or {} }) do
		for id, p in pairs(set) do if p.name == name then return id end end
	end
end
-- (as the craft page's own button does, so the page knows of it)
local function toTeacher()
	local Q = teacher and NR.pages.load() and NR.profBook
	local go = Q and Q.takeMe({ name = teacher[2], map = teacher[4], x = teacher[5], y = teacher[6], trains = page })
	if go then go.fn() end
end
-- The arrow's trip and the crafts' line, when it is that line it goes for. (Remembered: another trainer may be the
-- nearest by now, and the line then names him.)
local craftTrip, craftText, craftWhere
function A.crafting()
	local t = NR.side.elsewhere()
	local l = t and NR.prof and NR.prof.cardLine and NR.prof.cardLine()
	if not l then return nil end
	local s = l.spot
	if s and s[4] == t[1] and s[5] == t[2] and s[6] == t[3] then craftTrip, craftText, craftWhere = t, l.text, (" " .. (l.note or "")):match(" in .+") end
	return craftTrip == t and craftText == l.text and t or nil
end
local function sendTo(w, line)     -- a rank to train: a click leads there, like the class trainer's
	teacher = line and NR.shop and NR.shop.nearest and NR.shop.nearest(line) or nil
	if teacher then w.act, w.does = toTeacher, "point the arrow at the trainer" end
end
want("prof", "flask", function(w)
	local P = NR.prof
	if not P then return end
	page, teacher = nil, nil
	if P.cardLine then
		local l = P.cardLine()
		if not l then return end
		w.text, w.note, w.icon, page = l.text, l.note, l.icon or w.icon, l.page
		w.rank = l.urgent and 35 or 75
		if l.spot then teacher = l.spot w.act, w.does = toTeacher, "point the arrow at " .. l.who end          -- (a trainer, a book's seller or a quest giver)
		local t = NR.side and A.crafting()
		if t then           -- on the way: said first, and a click ends it
			teacher = l.spot and { false, t.name }
			w.icon, w.rank, w.whole, w.note = "walk", 20, true, t.name .. (craftWhere or "")
			w.act, w.does = NR.side.stop, "back to your route"
		end
		return true
	end
	local best
	for _, l in ipairs(P.lines or {}) do
		if l.text and NEEDS[l.kind] and (not best or NEEDS[l.kind] < NEEDS[best.kind]) then best = l end
	end
	if not best then return end
	local t = plain(best.text:gsub("%s*%b()", "")):gsub(", nearest in .*$", ""):gsub(" at your trainer$", ""):gsub(" now$", "")
	local name, rest = t:match("^(%a[%a ]-) %d[%d to]*: (.+)$")
	w.text = rest and rest:sub(1, 1):upper() .. rest:sub(2) or t
	w.note = name and not w.text:find(name, 1, true) and name or nil
	if best.kind ~= "craft" then
		page = lineOf(best.prof)
		sendTo(w, page)
		local place = teacher and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(teacher[4])
		if place and place.name then w.note = "in " .. place.name end
	end
	w.rank = best.kind == "train" and 35 or 75
	return true
end, function() if NR.book then if page then NR.book.go("profs", page) else NR.book.open("profs") end end end, "open Professions", function(b)
	local l = NR.prof.cardLine and NR.prof.cardLine()
	if teacher then b.line(("%s: %s"):format(l and l.who == "the seller" and "Sold by" or l and l.who == "the quest giver" and "Quest giver" or "Nearest trainer", teacher[2]), "quiet") end
	if l and l.tip then for _, t in ipairs(l.tip) do b.line(t) end return end
	if l then return end
	-- the counts of a craft, and what the other professions want
	local all = #(NR.prof.lines or {}) > (teacher and 1 or 0) and NR.window.profText(NR.skin(), true)
	for t in (all or ""):gmatch("[^\n]+") do b.line((t:gsub("%s*·%s*", ", "))) end
end)

-- ---------------------------------------------------------------- finished quests
-- In a city whatever is finished; elsewhere four or more, or some a short flight away (Trip.lua H.byFlight).
-- While the card's own box asks about them the line leaves them to it.
want("handin", "handin", function(w)
	local p = NR.near and NR.near.pick
	if p and (p.kind == "trip" or p.kind == "tour") then return end
	local n, xp = G.waiting()
	w.hop = nil
	if not n or n == 0 then return end
	local hop = not NR.atSixty and NR.trip and NR.trip.byFlight and NR.trip.byFlight()
	if NR.city or not hop then
		if not NR.city and (NR.atSixty or n < A.ELSEWHERE) then return end
		w.text = many(n, "Hand in 1 quest", "Hand in %d quests")
		w.note = (xp or 0) > 0 and NR.big(xp) .. " XP" or nil
		w.rank = NR.city and 40 or 65
	else
		w.text = ("Hand in %d in %s"):format(hop.n, hop.place)
		w.note = ("%d min %s"):format(hop.mins, hop.flight and "flight" or "away")
		w.act, w.does, w.rank, w.hop = hop.go, "hand them in", 65, hop
	end
	return true
end, function() if G.handInAll then G.handInAll() end end, "hand them in, nearest first", function(b)
	local _, _, titles = G.waiting(true)
	local hop = NR.wants.get("handin").hop
	if hop then                                                        -- (the names would be of all of them, not of that place's)
		if (hop.xp or 0) > 0 then b.line(NR.big(hop.xp) .. " XP") end
		if #titles > hop.n then b.line(("%d finished quests in your log."):format(#titles), "quiet") end
		return
	end
	for k, t in ipairs(titles or {}) do
		if k > 8 then b.line(("and %d more"):format(#titles - 8), "quiet") break end
		b.line(t)
	end
end)

-- ---------------------------------------------------------------- at the auction house (Auction.lua)
-- With its window open: what your quests still want from there, and what sells for more there than at a vendor.
local function lots(b, list, worth)
	for k, r in ipairs(list) do
		if k > 8 then b.line(("and %d more"):format(#list - 8), "quiet") break end
		b.line(("%d %s, about %s"):format(r.n, r.name, NR.farm.coins(r[worth])))
	end
end
want("auction", "coin", function(w)
	local H = NR.auction
	local list = H and H.buys()
	if not list or #list == 0 then return end
	w.text = #list == 1 and ("Buy %d %s"):format(list[1].n, list[1].name) or ("Buy %d quest materials"):format(#list)
	w.note, w.rank = "about " .. NR.farm.coins(list.cost), 25
	if not H.takes() then w.act, w.does = nil, nil end
	return true
end, function() NR.auction.sendQuests() end, "look them up in Auctionator", function(b)
	b.line("Your quests still want these, and they're sold here.")
	lots(b, NR.auction.buys(), "cost")
end)
want("sell", "coin", function(w)
	local H = NR.auction
	local list = H and H.sells()
	if not list or #list == 0 then return end
	w.text = #list == 1 and list[1].name .. " sells best here" or ("%d things sell best here"):format(#list)
	w.note, w.rank = NR.farm.coins(list.gain) .. " more than a vendor pays", 26
	return true
end, nil, nil, function(b)
	b.line("What each brings here, after the auction house's cut.")
	lots(b, NR.auction.sells(), "worth")
end)

-- ---------------------------------------------------------------- the trainer, riding, your first mount
want("train", "book", function(w)
	local T = NR.train
	local list = T and T.pending and T.pending()
	if type(list) ~= "table" or #list == 0 then return end
	local said = T.alert()                                             -- a trainer beside you, or spells far behind (Train.lua)
	local here = said and said:find(" trainer here: ", 1, true)
	if not (here or NR.city or said and not said:find("^Riding: ") and not said:find("^Your first mount ")) then return end
	w.text = #list == 1 and "Learn " .. T.names(list, 1):gsub("%s*%b()", "") or ("Train %d spells"):format(#list)
	local c = T.cost and T.cost(list)
	w.note = c and c:gsub(", you have.*$", "") or nil
	w.rank = (here or NR.city) and 41 or 70
	return true
end, walk("trainer"), "point the arrow at your trainer", function(b)
	local T = NR.train
	local list = T.pending()
	if #list > 0 then b.line(T.names(list, 4)) b.line("A trainer of your class teaches you these for a little money.") end
	b.line(T.cost(list), "quiet")
	near(b, "trainer")
end)
want("riding", "wing", function(w)
	local r = NR.train and NR.train.ride and NR.train.ride()
	if not r or r[3] ~= hereMap() then return end
	w.text, w.note, w.rank = "Learn to ride", "see " .. r[2], 42
	return true
end, walk("riding"), "point the arrow at the riding trainer", function(b) near(b, "riding") end)
want("mount", "wing", function(w)
	local T = NR.train
	local m = T and T.mount and T.mount()
	if not m or m[3] ~= hereMap() then return end
	w.text, w.note, w.rank, w.whole = "Your first mount is free", "see " .. m[2], 43, true
	return true
end, walk("mount"), "point the arrow at the seller", function(b)
	local m = NR.train.mount()
	if m then b.line(m[6]) end
	near(b, "mount")
end)

-- ---------------------------------------------------------------- in a town: its flight path, a better inn
local function inTown() return NR.city or IsResting and IsResting() or false end
local paths = {}
local master                       -- the first of them, for a click: not one you have already met
local function byName(a, b) return a < b end
want("flight", "road", function(w)
	local T, map = NR.travel, inTown() and hereMap()
	if not (map and NR.flights and T and T.flightNew) then return end
	for k = #paths, 1, -1 do paths[k] = nil end
	master = nil
	for id, f in pairs(NR.flights) do
		if type(f) == "table" and f[1] == map and T.flightNew(id) then
			paths[#paths + 1] = type(f[5]) == "string" and f[5]:match("^[^,]+") or "one more"
			if not master or id < master then master = id end
		end
	end
	if #paths == 0 then return end
	table.sort(paths, byName)
	local f = NR.flights[master]
	w.sure = T.mapSeen(T.world(f[1], f[2], f[3]))
	w.text = w.sure and many(#paths, "Learn the flight path", "Learn %d flight paths") or "Visit the flight master"
	w.note, w.rank = #paths == 1 and paths[1] or nil, 44
	return true
end, function()
	local f = master and NR.flights[master]
	if f then go("go", { kind = "flight", name = f[5]:match("^[^,]+"), pos = { f[1], f[2], f[3] } }) end
end, "point the arrow at the flight master", function(b)
	b.line(NR.FLY)
	if not NR.wants.get("flight").sure then b.line("Talk to the flight master once and I'll know all your flight paths on this continent.") end
	if #paths > 1 then b.line(table.concat(paths, ", ")) end
end)
want("inn", "hearth", function(w)
	local T, map = NR.travel, inTown() and hereMap()
	local offer = map and T and T.bindOffer and T.bindOffer(map)
	if not offer then return end
	w.text, w.note, w.rank = "Set your hearthstone here", offer.name .. "'s inn", 45
	w.saves, w.at = math.max(1, offer.mins), offer.inn
	return true
end, function()
	local w = NR.wants.get("inn")
	if w.at then go("go", { kind = "inn", name = w.at[5] and w.at[5]:gsub("^Innkeeper ", "") or nil, pos = { w.at[1], w.at[2], w.at[3] } }) end
end, "point the arrow at the innkeeper", function(b) b.line("The hearthstone in your bags takes you back to one inn. Talk to the innkeeper here to make it this one.") b.line(("About %d min closer to your next stops."):format(NR.wants.get("inn").saves or 1)) end)

-- ---------------------------------------------------------------- water, food, ammo (NakisEmber_Pack)
local packKey
want("pack", "warn", function(w)
	if not (NR.pack and not NR.atSixty) then return end
	local text, note, key = NR.pack.alert()
	if not text then return end
	w.text, w.note, w.rank, packKey = text, note, 40, key
	-- an innkeeper sells food and drink; for the rest we don't know who stands nearest, so no arrow
	if key ~= "food" and key ~= "drink" then w.act, w.does = nil, nil end
	return true
end, function()
	if packKey == "food" or packKey == "drink" then go("goKind", "inn") end
end, "point the arrow at an innkeeper", function(b)
	b.line((packKey == "food" or packKey == "drink") and "Innkeepers sell it." or "Buy more at a seller who has it.", "quiet")
end)

-- ---------------------------------------------------------------- the next zone, a talent point
want("zone", "guides", function(w)
	local t = not NR.atSixty and NR.road and NR.road.alert()
	if not t then return end
	local a, b = t:match("^(.-), (.+)$")
	w.text, w.note, w.rank = a or t, b, 55
	return true
end, function() if NR.book then NR.book.open("guides") end end, "open Guides", function(b) b.line("You have outgrown this zone.") end)
want("talent", "star", function(w)
	local T = NR.talent
	local t = T and T.alert()
	if not t then return end
	local n = T.unspent and T.unspent() or 1
	w.text = many(n, "Spend a talent point", "Spend %d talent points")
	w.note, w.rank = t:match("^Talent point: (.+)$"), 60
	return true
end, nil, nil, function(b) b.line("Talents make your character stronger. Press N to open them, unless you changed that key, and click one to learn it.") end)


-- ---------------------------------------------------------------- an errand for a guildmate (NakisEmber_Guild, Track.lua)
want("errand", "bag", function(w)
	local l = NR.guild and NR.guild.cardLine()
	if not l then return end
	w.text, w.note, w.icon, w.rank, w.errand = l.text, l.note, l.icon or "bag", l.rank, l.id
	return true
end, function()
	local w = A.get("errand")
	if NR.book and w and w.errand then NR.book.go("guild", w.errand) end
end, "read the note", function(b) if NR.guild.track.tip then NR.guild.track.tip(b) end end)


-- ---------------------------------------------------------------- how the farm goes: the lowest
want("farm", "coin", function(w)
	local F = NR.farm
	local t = F and F.footLine and F.footLine()
	if not t then return end
	if t:find("^Bags full") then
		if NR.town and NR.town.alert then return end                   -- (bags lead the line then: said once)
		t = t:gsub("%s*·%s*/ember nearest", "")
	elseif t:find("^This session") and NR.window.goldOnHead and not select(2, F.sessionShort()) then return end      -- (up by the zone's name)
	local a, b = t:match("^(.-)%s*·%s*(.+)$")
	w.text, w.note, w.rank, w.coins = a or t, b, 90, true
	return true
end, nil, nil, function(b)
	for _, t in ipairs(NR.farm.footTip and NR.farm.footTip() or {}) do b.line(t) end
end)

-- ---------------------------------------------------------------- the list
local list = {}
local function first(a, b) return a.rank < b.rank end
-- Everything that wants you now, first things first. The same table each time: read it, don't keep it.
function A.list()
	for k = #list, 1, -1 do list[k] = nil end
	if NR.opt("quiet") then return list end                            -- Quiet: not a word
	local tight = NR.atSixty and NR.opt("compact")
	for i = 1, #kinds do
		local w = kinds[i]()
		if w and w.text and not (tight and w.rank > A.FOLDED60) then list[#list + 1] = w end
	end
	table.sort(list, first)
	return list
end
function A.get(kind) for _, w in ipairs(wants) do if w.kind == kind then return w end end end

-- "Hand in 10 quests, 12,400 XP": one sentence; `tint` colours the why.
function A.say(w, tint)
	if not w.note then return w.text end
	local gap = (w.note:find("^in ") or w.note:find("^to ") or w.note:find("^for ")) and " " or ", "
	return w.text .. (tint and gap .. tint .. w.note .. "|r" or gap .. w.note)
end

-- The hover: the whole sentence, what there is to add, and what a click does.
function A.box(b, w)
	b.title(plain(A.say(w)))
	if w.tip then w.tip(b) end
	if w.act then b.does("Click", w.does) end
end

-- "+2": the rest, a row each, and a click on a row does it.
function A.menu(owner)
	local rows = {}
	for i, w in ipairs(A.list()) do
		if i > 1 then rows[#rows + 1] = { plain(w.text), icon = w.icon, note = w.note and plain(w.note) or nil, fn = w.act } end
	end
	if #rows > 0 and NR.pages.need() then return NR.polish.list(owner, { title = "Also waiting", rows = rows }) end
end
