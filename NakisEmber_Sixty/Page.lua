-- The Level 60 page: every goal by shelf, what is done, and the next move of the one you pick. The tick at a
-- row's end puts it on your list, which is all the card follows.
-- Sixty.lua says where you stand; the pane on the right is the dungeon pages' own (Side.lua).

local NR = _G.EmbertraceSixtyHost
if not NR then return end
local X, S = NR.sixty, NR.side
if not (X and X.status) then return end

local K, D, B = NR.kit, NR.dusk, NR.book
local ROW_H = 26

local SHELVES = { { "today", "Today" }, { "week", "This week" }, { "start", "Start here" }, { "keys", "Keys" }, { "raids", "Raids" },
	{ "gear", "Gear" }, { "rep", "Reputations" }, { "city", "Cities" }, { "pvp", "PvP" }, { "more", "More" } }
local SHELF = {}
for _, s in ipairs(SHELVES) do SHELF[s[1]] = s[2] end
-- The shelves in the order your gear asks for (Sixty.lua: X.gearNow), and what a heading says that went down for it.
local ORDERS = { fresh = "today week start gear keys raids rep city pvp more", raid = "today week start raids gear rep city pvp keys more",
	full = "today week start rep city pvp raids gear keys more" }
local BELOW = { fresh = "after dungeon gear", raid = "you can skip these", full = "you can skip these" }
for k, line in pairs(ORDERS) do
	local list = {}
	for key in line:gmatch("%S+") do list[#list + 1] = { key, SHELF[key] } end
	ORDERS[k] = list
end

local rows, picked, cardKey, seek          -- picked: a goal's key; cardKey: the one your card shows; seek: bring the picked one into view
local items, rowItems = {}, {}

local COUNTED = { gear = true, mounts = true, legacy = true, honor = true }      -- a sum, with no mark of its own
-- How a goal stands, in a word or two: the words, the mark, the tone.
local function state(g, s)
	if g.kind == "page" then return "", nil, "sub" end
	if g.kind == "coins" or g.kind == "cool" or COUNTED[g.kind] and s.st ~= "done" then return X.rowWords(g, s), g.kind == "cool" and s.st ~= "done" and "take" or nil, s.st == "done" and "dim" or "sub" end
	if s.st == "done" then
		return g.kind == "weekly" and "done this week" or g.kind == "lock" and "done this week" or g.kind == "rep" and X.standName[g.want] or "done", "done", "dim"
	end
	if g.kind == "rep" or g.kind == "set" then return X.rowWords(g, s), s.st == "ready" and "hand" or s.hand and s.hand.st == "gather" and s.hand.have > 0 and "take" or nil, s.st == "ready" and "good" or "sub" end
	if g.kind == "lock" then return s.st == "wait" and "needs amulet" or "", nil, s.st == "wait" and "dim" or "sub" end
	if s.st == "wait" then return X.rowWords(g, s), nil, "dim" end
	if g.kind == "ride" then
		local w = X.rowWords(g, s)
		return w == "learn it" and "to do" or w, w == "learn it" and X.listed(g) and "pick" or nil, w == "learn it" and "accent" or "sub"
	end
	if s.total and s.total > 1 and s.have > 0 then return ("%d of %d"):format(s.have, s.total), s.st == "ready" and "hand" or "take", "sub" end
	if s.st == "ready" then return "hand in", "hand", "good" end
	if s.st == "log" then return "in your log", "take", "good" end
	if g.kind == "own" then return "to do", nil, "accent" end      -- (nobody hands it out: the open mark, as on the card)
	return g.kind == "weekly" and "pick up" or "to do", X.listed(g) and "pick" or nil, g.kind == "weekly" and "sub" or "accent"
end

-- What a quest asks, under its line: in its own words, then its parts while it is in your log, the done ones ticked.
local function askLines(q, lines)
	local ask = X.ask(q, true)
	if ask then lines[#lines + 1] = { sub = true, rows = 12, ask } end
	if not S.has(q) or S.finished(q) then return end
	local list = X.left(q)
	for _, o in ipairs(list) do if not o.done then lines[#lines + 1] = { sub = true, goal = o.count or "", o.name, act = o.act, kind = o.kind } end end
	for _, o in ipairs(list) do if o.done then lines[#lines + 1] = { sub = true, goal = "", o.name, done = true } end end
end

-- A reputation's hand-ins, what you can do now first: what each asks for, what your bags hold of it, what it pays.
local ORDER = { ready = 1, log = 2, take = 3, gather = 4, start = 5, later = 6 }
local FROM = { [0] = "Neutral", [3000] = "Friendly", [9000] = "Honored", [21000] = "Revered" }
local function handLines(g, s, lines)
	local list = X.hands(g)
	-- not open to you yet: the quest that opens it comes first
	if s.hand and s.hand.st == "start" and s.e then
		local e = s.e
		lines[1] = { s.st == "log" and "job" or "pickup", e.name .. ("  " .. NR.hex(NR.page().dim) .. (s.st == "log" and "in your log" or s.st == "wait" and ("from level %d"):format(e.min)
			or e.giver and "from " .. e.giver .. (e.zone and ", " .. e.zone or "") or "opens the hand-ins") .. "|r"), "", "next" }
	end
	for i, n in ipairs(list) do n.at = i end
	table.sort(list, function(a, b)
		if ORDER[a.st] ~= ORDER[b.st] then return ORDER[a.st] < ORDER[b.st] end
		return a.at < b.at
	end)
	local dim = NR.hex(NR.page().dim)
	local spoken = {}      -- what a hand-in above would take: your bags are not promised twice
	for _, n in ipairs(list) do
		local bring, twice, bank = {}, false, 0      -- (bank: what lies there of what your bags are short of)
		for k = 1, #(n.h.items or {}), 2 do
			local id, want = n.h.items[k], n.h.items[k + 1]
			if n.st == "ready" then
				spoken[id] = (spoken[id] or 0) + want
				twice = twice or spoken[id] > NR.itemCount(id)
			end
			local got = NR.itemCount(id)
			bring[#bring + 1] = ("%d of %d %s"):format(math.min(want, got), want, X.thing(id))
			if n.st == "gather" and got < want then bank = bank + NR.itemCountBank(id) - got end
		end
		local q = X.entry(n.q)
		-- one thing to bring, and the hand-in is named after it: it is not said twice
		if #bring == 1 and q and q.name:find(X.thing(n.h.items[1]), 1, true) then bring[1] = bring[1]:sub(1, -#X.thing(n.h.items[1]) - 1) .. "in your bags" end
		if bank > 0 then bring[#bring] = bring[#bring] .. ", " .. bank .. " in your bank" end
		local meta = n.st == "ready" and (twice and "or bring them here instead" or "all in your bags") or n.st == "log" and "in your log" or n.st == "start" and "after " .. X.entry(n.gate).name
			or n.st == "later" and "needs " .. (FROM[n.h.lo] or "a higher reputation") or table.concat(bring, ", ")
		if meta == "" then meta = nil end
		local mine = s.hand == n and n.st ~= "start" and n.st ~= "later"
		lines[#lines + 1] = { n.st == "ready" and "handin" or (n.st == "log" or n.st == "gather") and "job" or n.st == "take" and "pickup" or "lock",
			(q and q.name or "?") .. (meta and ("  " .. dim .. meta .. "|r") or ""), n.h.pays and "+" .. n.h.pays or "", mine and "next" or n.st == "ready" and not twice and "good" or (n.st == "start" or n.st == "later") and "dim" or "sub" }
		if n.st == "log" then askLines(n.q, lines) end
	end
end

local BUY = "you can buy it now"
-- The dungeons and the bosses in them that still owe you a coin today, then what the coins buy your class.
local function coinLines(lines)
	local dim = NR.hex(NR.page().dim)
	local here = GetInstanceInfo and select(8, GetInstanceInfo())
	local today = X.today()
	local blind = {}
	for _, p in ipairs(X.places()) do
		local got = p.total == 0 and today and today.by[p.map]
		local learned = p.total == 0 and not got and NR.sixtyLearn and NR.sixtyLearn.coins(p.map)
		if p.total == 0 and not got and not learned then blind[#blind + 1] = p.name end
		if learned then
			lines[#lines + 1] = { "dot", p.name .. "  " .. dim .. "your best day lately|r", "+" .. learned, "dim" }
		elseif p.total > 0 or got then
			local meta = p.total > 0 and here == p.map and #p.left > 0 and table.concat(p.left, ", ") or nil
			lines[#lines + 1] = { p.total > 0 and #p.left == 0 and "done" or "dot", p.name .. (meta and ("  " .. dim .. meta .. "|r") or ""),
				p.total > 0 and (#p.left == 0 and "done" or #p.left .. " left") or "+" .. got, p.total > 0 and #p.left == 0 and "good" or here == p.map and "next" or "dim" }
		end
	end
	if #blind > 1 then lines[#lines + 1] = { "dot", table.concat(blind, ", ", 1, #blind - 1) .. " and " .. blind[#blind] .. "  " .. dim .. "these give coins too, but I can't count them|r", "", "dim" } end
	-- what beats yours first, and what does not under a heading of its own
	local purse, wares = X.purse(), X.wares()
	local rest = false
	if #wares > 0 and wares[1][3] < 3 then lines[#lines + 1] = { head = "WHAT YOU CAN BUY" } end
	for _, w in ipairs(wares) do
		if w[3] >= 3 and not rest then rest = true lines[#lines + 1] = { head = "NO BETTER THAN YOURS" } end
		local yes = purse and w[2] <= purse and w[3] < 3
		local meta = w[4] and yes and w[4] .. ", " .. BUY or w[4] or yes and BUY
		lines[#lines + 1] = { "dot", w[1] .. (meta and "  " .. dim .. meta .. "|r" or ""), tostring(w[2]), yes and "good" or w[3] == 1 and "sub" or "dim" }
	end
end

-- Things that are yours or not yet: { name, how, yours }.
local function ownLines(list, lines)
	local dim = NR.hex(NR.page().dim)
	for _, m in ipairs(list) do lines[#lines + 1] = { m[3] and "done" or "dot", m[1] .. (m[3] and "" or "  " .. dim .. m[2] .. "|r"), m[3] and "yours" or "", m[3] and "good" or "sub" } end
end

-- Your raid set. The game's own picture and box say what each piece is; the one you go for (or are nearest to) opens
-- to what it takes, and a click goes for another.
local function setLines(s, lines)
	local dim = "  " .. NR.hex(NR.page().dim)
	local aim = X.aimed()
	local shown, done = aim, nil
	for at, p in ipairs(X.pieces()) do if not aim and s.hand and s.hand.h == p.h then shown = at end end
	for at, p in ipairs(X.pieces()) do
		if not shown and not X.hasPiece(p) then shown = at end
		local items, mine, slot = p.h.items, X.hasPiece(p), p.h.slot
		local token, held, short, lacks, banked = NR.itemCountBank(items[1]) > 0, S.has(p.h.q[1]), 0, nil, false
		for k = 1, #items, 2 do
			if NR.itemCountBank(items[k]) > 0 then banked = banked or NR.itemCount(items[k]) == 0
			elseif k > 1 then short, lacks = short + 1, items[k] end
		end
		local whole = token and short == 0
		local ready = whole and not banked
		if ready and not mine then done = done or slot end
		local how = mine and "yours" or held and "in your log" or ready and "ready to trade in" or whole and "all there, some of it in your bank" or token and "needs " .. (short == 1 and X.thing(lacks) or short .. " more things") or shown == at and "needs " .. short + 1 .. " things" or "token from " .. X.from(items[1])
		local id, name = X.made(p)
		local others
		if not mine and id and #p.own > 1 then
			for _, o in ipairs(p.own) do
				local n = o ~= id and NR.itemInfo(o)
				if n then others = (others and others .. " or " or "Or choose ") .. n end
			end
		end
		local open = at == shown
		lines[#lines + 1] = { mine and "done" or ready and "handin" or (token or held) and "job" or "dot", (name or p[1]) .. dim .. (name and slot .. ", " or "") .. how .. "|r", "",
			mine and "good" or open and s.hand and "next" or ready and "good" or "sub", item = id or items[1], say = others,
			more = not mine and (at == aim and "go for the nearest one" or "go for this one") or nil, fn = not mine and function() X.aim(at) end or nil }
		if open then
			for k = 1, #items, 2 do
				local it = items[k]
				local got = NR.itemCountBank(it) > 0
				local by, there = X.from(it)
				local farm = not got and X.farmed(it)
				lines[#lines + 1] = { X.thing(it), (k == 1 and "raid token, " or "") .. (got and (NR.itemCount(it) > 0 and "in your bags" or "in your bank") or "from " .. by .. " in " .. there), sub = true, item = it, got = got,
					more = farm and "see where it drops" or nil, fn = farm and function() B.go("farm", it) end or nil }
			end
		end
	end
	local going = aim and X.pieces()[aim].h.slot
	local on = going and going ~= done and "You're going for the " .. going .. ". "
	return (on or done) and (on or "") .. (done and ("Your %s %s ready.%s"):format(done, done:find("s$") and "are" or "is", on and "" or " Trade with Loren Ravenlock.") or "") or nil
end

-- The secret's steps: how many are behind you, the one you are on with all there is to say of it, and the rest by name.
local function huntLines(s, lines)
	local list, done = X.hunt()
	local aim = NakisRoadChar.sixtyStep == s.step
	if s.have > 0 then lines[1] = { "done", s.have == 1 and "One step done" or s.have .. " steps done", "", "good" } end
	for k, p in ipairs(list) do
		local open = k == s.step
		local fn = function() X.huntAim(k) end
		if open then
			lines[#lines + 1] = { "pickup", p[1] .. (s.e.zone and "  " .. NR.hex(NR.page().dim) .. s.e.zone .. "|r" or ""), "", "next",
				item = p[2] ~= "Talk to " and #p.items < 4 and p.items[1] or nil,
				more = aim and "go in order again" or nil, tip = aim and p[1] or nil, tipMore = "Click to go in order again.", fn = aim and fn or nil }
			lines[#lines + 1] = { X.hint(s), sub = true }
			if X.early(s) then lines[#lines + 1] = { X.early(s), sub = true } end
		elseif not done[k] then
			lines[#lines + 1] = { "dot", p[1], "", "dim", tip = p[1], tipMore = "Click to go for this one.", fn = fn }
		end
	end
	local prize = list[#list]
	return { prize[1], "an epic main hand sword, and a wisp pet", item = prize.items[1] }
end

-- What Honor buys that beats yours, cheapest first; the rest is only counted, in words.
local BUYS = 10
local function honorLines(lines)
	local dim = NR.hex(NR.page().dim)
	local list, unsure, rest = X.armsWorth()
	for k = 1, math.min(#list, BUYS) do
		local w = list[k]
		local yes = X.canBuy(w)
		local got = NR.itemCount(w[3])
		local bank = got < w[4] and NR.itemCountBank(w[3]) - got or 0
		local why = yes and BUY or ("%d of %d %s marks"):format(math.min(w[4], got), w[4], NR.sixtyHonor.marks[w[3]]) .. (bank > 0 and (" (%d in your bank)"):format(bank) or "")
		lines[#lines + 1] = { "dot", (NR.itemInfo(w[1]) or "?") .. ("  %s%s, %s|r"):format(dim, w[5]:gsub(" than yours", ""), why), X.num(w[2]), yes and "good" or "sub" }
	end
	local more = ""
	local function count(n, one, many) if n > 0 then more = more .. (more == "" and "\n" or " ") .. (n == 1 and one or many):format(n) end end
	if #list == 0 and unsure == 0 then return "\nNothing they sell is better than what you wear." end
	count(#list - BUYS, "One more is better than yours.", "%d more are better than yours.")
	count(unsure, "One I can't compare with yours yet.", "%d I can't compare with yours yet.")
	count(rest, "One other is no better than yours.", "The other %d are no better than yours.")
	return more
end

local function hours(left)
	return left >= 86400 and ("%d d %d h"):format(math.floor(left / 86400), math.floor(left % 86400 / 3600)) or left >= 3600 and ("%d h"):format(math.ceil(left / 3600)) or ("%d min"):format(math.ceil(left / 60))
end
local function coolLines(g, lines)
	for _, sp in ipairs(g.spells) do
		if X.knows(sp) then
			local left = X.wait(sp)
			local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(sp) or GetSpellInfo and GetSpellInfo(sp) or "?"
			lines[#lines + 1] = { left == 0 and "check" or "dot", name, left == 0 and "ready" or hours(left), left == 0 and "good" or "sub" }
		end
	end
end

local HEADS = { coins = "COINS LEFT TODAY", cool = "WHAT YOU CAN MAKE", set = "THE PIECES", hunt = "THE STEPS", mounts = "THE MOUNTS", legacy = "THE CHALLENGES", honor = "BETTER THAN YOURS" }
local ROWS = { page = true, lock = true, cool = true, mounts = true, legacy = true }      -- nothing here for the card to lead you through
local LOOSE = { coins = true, cool = true, set = true, mounts = true, legacy = true, honor = true }      -- side by side, not one after the other
-- The detail pane for one goal.
local function detail(g)
	if not g then return nil end
	local s = X.status(g)
	local words, mark, tone = state(g, s)
	local lines = {}
	if s.st ~= "done" and (g.kind == "chain" or s.step) and s.total > 1 then words, tone = (g.each and "%d of %d done" or "%d of %d steps done"):format(s.have, s.total), s.have > 0 and "good" or "sub"
	elseif s.st ~= "done" and g.kind == "rep" then
		words, tone = s.have and ("%s of %s to %s"):format(X.num(math.max(0, s.have)), X.num(s.total), X.standName[g.want]) or "not met yet", "sub"
	elseif g.kind == "coins" then
		local purse = X.purse()
		words = purse and (purse == 1 and "1 coin" or purse .. " coins") or ""
	elseif g.kind == "gear" and s.have and s.st ~= "done" then
		words = X.plain(X.say(g, s, {}))
	elseif (g.kind == "mounts" or g.kind == "legacy") and s.have > 0 then tone = "good"      -- (green as soon as some of it is yours, as everywhere)
	elseif g.kind == "honor" then
		local n = X.honor()
		words = n and X.num(n) .. " Honor" or ""
	elseif g.kind == "set" and s.st ~= "done" then
		words, tone = ("%d of %d pieces"):format(s.have, s.total), s.have > 0 and "good" or "sub"
	end
	local side = ((UnitFactionGroup and UnitFactionGroup("player")) or ""):sub(1, 1)
	local at
	if s.e then at = s.st == "ready" and s.e.toAt or s.e.at end
	-- a reputation you earn with quests lists them too: what you can do now, and how many wait behind that
	local quests = g.kind == "rep" and s.e ~= nil and not s.hand and (g.steps or g[side]) ~= nil
	if g.kind == "chain" or quests then
		local dim = NR.hex(NR.page().dim)
		local ids, past, begins = X.steps(g)
		-- what is behind you is one line, so what to do now stands at the top
		local behind, waiting = s.have, 0
		if quests then behind = 0 for k in ipairs(ids) do if past[k] then behind = behind + 1 end end end
		local folds = s.st ~= "done" and behind > 0
		-- two quests of one name after each other: which of them it is
		local parts, part = {}, {}
		for _, q in ipairs(ids) do local r = X.entry(q) if r then parts[r.name] = (parts[r.name] or 0) + 1 end end
		if folds then lines[1] = { "done", (g.each or quests) and behind .. " done" or behind == 1 and "One step done" or behind .. " steps done", "", "good" } end
		for k, q in ipairs(ids) do
			local r = X.entry(q)
			if r then part[r.name] = (part[r.name] or 0) + 1 end
			if r and not (folds and past[k]) then
				local done, held = past[k], S.has(q)
				local short, whose = nil, nil
				if not done and not held then short, whose = X.standing(q) end
				local next_ = s.e and s.e.q == q and s.st ~= "done" and not short
				local meta = not done and (held and (S.finished(q) and "ready to hand in" or "in your log") or short and "needs " .. short .. " with " .. X.factionName(whose) or r.giver and ("from " .. r.giver) or r.item and "from an item") or nil
				local open = g.each and not g.parts or g.parts and (begins[k] or begins[k] == nil and past[k - 1])      -- it waits for no other step
				if quests and not (held or next_ or open) then waiting = waiting + 1
				else lines[#lines + 1] = { apart = g.parts and not g.each and not quests and k > 1 and begins[k] == true, done and "done" or held and "job" or (next_ or open and not short) and "pickup" or "lock",
					r.name .. (parts[r.name] > 1 and ", part " .. part[r.name] or "") .. (meta and ("  " .. dim .. meta .. "|r") or ""), "", done and "good" or next_ and "next" or held and "good" or open and not short and "sub" or "dim" } end
				if not done and (held or next_) then askLines(q, lines) end
			end
		end
		if waiting > 0 then lines[#lines + 1] = { "lock", waiting .. " more after these", "", "dim" } end
	end
	local asked = (g.kind == "weekly" or g.kind == "lock") and X.pickRows(g, s)
	for _, o in ipairs(asked or {}) do
		lines[#lines + 1] = { o.done and "done" or "dot", o.name .. "  " .. NR.hex(NR.page().dim) .. (o.who and "from " .. o.who .. " in " .. o.at or o.under) .. "|r", "", o.done and "good" or "sub" }
	end
	local rest, call, prize = "", nil, nil
	local head = (g.each or quests) and "THE QUESTS" or asked and (g.kind == "lock" and "YOUR TOKENS" or "WHAT PIX WANTS") or g.kind == "chain" and "THE STEPS" or g.kind == "rep" and "WHAT TO HAND IN" or HEADS[g.kind]
	if quests then rest = ""
	elseif g.kind == "rep" and s.st ~= "done" then handLines(g, s, lines)
	elseif g.kind == "set" and s.st ~= "done" then
		call = setLines(s, lines)
	elseif g.kind == "hunt" and s.st ~= "done" then prize = huntLines(s, lines)
	elseif g.kind == "mounts" then ownLines(X.mounts(), lines)
	elseif g.kind == "legacy" then
		for _, l in ipairs(X.legacy() or {}) do
			local all = l[2] == l[3]
			lines[#lines + 1] = { all and "done" or "dot", l[1], l[3] == 1 and all and "done" or ("%d of %d"):format(l[2], l[3]), all and "good" or "sub" }
		end
	elseif g.kind == "honor" then
		if not X.shopping then X.shopping = true X.look() end      -- (its things are weighed only for who looks)
		rest = honorLines(lines)
	elseif g.kind == "coins" then coinLines(lines)
	elseif g.kind == "cool" then coolLines(g, lines) end
	-- a goal without steps to list says its next move first, as the card does
	local body = g.about .. rest
	if (s.e or g.kind == "lock" and s.st == "go") and (#lines == 0 or asked) and s.st ~= "done" then body = X.plain(X.say(g, s, {})) .. ".\n" .. body end
	if g.kind ~= "chain" and g.kind ~= "rep" and not asked and s.st == "log" and s.e then askLines(s.e.q, lines) end
	local more = g.kind == "rep" and s.st ~= "done" and X.handsLeft(s)
	if more and more <= 60 then body = body .. (more == 1 and "\nOne more hand-in to %s." or "\nAbout " .. more .. " more hand-ins to %s."):format(X.standName[g.want]) end
	local pace = g.kind == "rep" and s.st ~= "done" and NR.sixtyLearn and NR.sixtyLearn.repWords(g, s)
	if pace then body = body .. "\n" .. pace end
	if g.kind == "coins" and X.purse() then
		local first = X.least()
		local short = first and first - X.purse()
		if short and short > 0 then body = body .. (X.better() and "\n%d more and you can buy something better than yours." or "\n%d more and you can buy your first piece."):format(short) end
	end
	local hint = g.kind ~= "set" and not s.step and X.hint(s)      -- (its rows say it)
	if hint then body = body .. "\n" .. hint end
	local why = X.why(g)
	if why then body = body .. "\n" .. why end
	if words == "to do" then words = "" end
	local primary
	if g.page then
		primary = { label = g.kind == "own" and "Open the guide" or "Open", fn = function() B.go(g.page, g.focus) end }
	elseif X.leading(s, g) then
		primary = { label = "Stop the arrow", fn = function() X.stop() end }
	elseif X.canLead(s) then
		primary = { label = g.kind == "coins" and "Take me to Pix" or "Take me there", tip = "The arrow goes from stop to stop until you stop it.", fn = function() X.lead(g) end }
	elseif g.kind == "coins" and not s.e then
		primary = { label = "Pick a dungeon", tip = "See what is in each one.", fn = function() B.go("dungeons") end }
	elseif X.dropOf(s.hand) then
		local item = X.dropOf(s.hand)
		primary = { label = "Where it drops", tip = X.thing(item), fn = function() B.go("farm", item) end }
	end
	local second
	if not ROWS[g.kind] and s.st ~= "done" and s.st ~= "wait" and cardKey ~= g.key then
		second = { label = "Do this next", tip = X.listed(g) and "Your card shows it first." or "It goes on your list and your card shows it first.", fn = function() X.pin(g.key) end }
	end
	-- short of something other players sell: Auctionator looks for as many as you still need
	local item, short, called = X.short(s)
	if not second and s.st ~= "wait" and item and NR.auction.canLook(item) and NR.farm.price(item, true) then
		second = { label = #called <= 22 and "Look up " .. called or NR.auction.LABEL, tip = ("%d %s to get, in Auctionator."):format(short, called), fn = function() NR.auction.go(called, short) end }
	end
	-- put aside three times: the quiet link offers to take it off your list (Learn.lua)
	if NR.sixtyLearn and NR.sixtyLearn.offerOff(g) then
		second = { label = "Take it off my list", tip = "You've skipped it three times. Tick it again here to bring it back.", fn = function() NR.sixtyLearn.takeOff(g) end }
	end
	return {
		title = X.whole(g), short = g.name, sub = SHELF[g.shelf],
		chips = words ~= "" and { { words, tone == "accent" and "title" or tone } } or nil,
		lines = lines, head = #lines > 0 and head or nil, headSay = (g.kind == "set" or s.step) and "click to choose" or nil, rightW = g.kind == "coins" and 44 or nil, flush = true, loose = LOOSE[g.kind] or g.each, reveal = g.kind == "set" and X.aimed() or s.step and (s.have > 0 or s.step > 1) and s.step or nil, intro = body, prize = prize, call = call, plain = true,
		at = at and { at[1], at[2], at[3] } or nil, span = 38, noMap = true,
		scene = not at and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player") or nil,
		primary = primary, second = second, paint = S.paint,
	}
end

-- The tick at a row's end: on your list, or an open ring. A heading's stands for all beneath it, with a dash in its
-- ring for some. What is done shows its tick only under the mouse: at rest a tick means one thing, still to do.
local function paintTick(b, how, skin)
	b.how = how or false
	b:SetShown(how ~= nil)
	if not how then return end
	local ring = how ~= "all"
	K.setGlyph(b.mark, ring and "ring" or "check")
	b.mark:SetSize(ring and 11 or 13, ring and 11 or 13)
	K.paint(b.mark, ring and skin.sub or skin.accent)
	b.mark:SetAlpha(b.hot and 1 or b.quiet and 0 or ring and 0.75 or 1)
	b.some:SetShown(how == "some")
	K.paint(b.some, skin.accent)
	b.mark:SetPoint("CENTER", b, "RIGHT", -14, b.lift)
end
local function tickTip(b)
	local shelf = b:GetParent().it and b:GetParent().it.shelf
	if b.how == "all" then K.tip(b, shelf and "All of these are on your list" or "On your list", "Click to take " .. (shelf and "them" or "it") .. " off.")
	elseif b.how == "some" then K.tip(b, "Some of these are on your list", "Click to add the rest.")
	else K.tip(b, shelf and "Put all of these on your list" or "Put it on your list", "Your card only shows what you tick.") end
end

local function tight(r)
	local room = (r:GetWidth() or 0) - 48 - 8 - 30 - (r.right:GetStringWidth() or 0)
	return room > 0 and ((r.text.GetUnboundedStringWidth and r.text:GetUnboundedStringWidth()) or r.text:GetStringWidth() or 0) > room
end
local function paintRow(r, it)
	local skin = NR.skin()
	r.it = it
	local g = it.goal
	r.tick.quiet = g == nil and it.done or g ~= nil and X.canList(g) and X.status(g).st == "done"
	r.tick.lift = g and 1 or 0      -- a row's words stand a hair higher than its middle, a heading's do not
	r.door:SetShown(g ~= nil and g.kind == "page")
	K.paint(r.door, skin.dim)
	if g then paintTick(r.tick, X.canList(g) and (X.listed(g) and "all" or "none") or nil, skin)
	else paintTick(r.tick, X.shelfListed(it.shelf), skin) end
	r.on = g ~= nil and g.key == picked
	r:wash()
	if not g then
		r.icon:Hide()
		r.right:SetText(it.below or "")
		K.ink(r.right, skin.dim)
		r.text:SetText("")
		r.head:SetText(it.head)
		K.ink(r.head, skin.head)
		return
	end
	r.head:SetText("")
	local s = X.status(g)
	local words, mark, tone = state(g, s)
	local open = not mark and s.st ~= "done" and X.listed(g)      -- on your list: the open mark the card gives it
	r.icon:SetShown(mark ~= nil or open)
	if open then D.stop(r.icon, "go", skin, 14) r.icon:SetAlpha(0.7) end
	if mark then D.stop(r.icon, mark, skin, 14) r.icon:SetAlpha(s.st == "done" and 0.6 or mark == "pick" and g.key ~= cardKey and 0.55 or 1) end
	r.text:SetText(g.name)
	K.ink(r.text, s.st == "done" and skin.sub or skin.text)
	-- only what sets a row apart is said: that your card shows it, how far along it is, what it waits for
	if g.key == cardKey and (words == "to do" or words == "pick up") then words, tone = "up next", "accent" elseif words == "to do" then words = "" end
	r.right:SetText(words)
	-- the whole name where the row has the room, else its short one; and if that is tight too, fewer words beside it
	if g.full then r.text:SetText(g.full) if tight(r) then r.text:SetText(g.name) end end
	if words:find("^needs ") and tight(r) then r.right:SetText((words:gsub("^needs ", "at "))) end
	K.ink(r.right, tone == "good" and skin.good or tone == "accent" and skin.accent or tone == "dim" and skin.dim or skin.sub)
end

local function makeRow(r)
	r.it, r.on = false, false
	local t = CreateFrame("Button", nil, r)
	t:SetPoint("TOPRIGHT") t:SetPoint("BOTTOMRIGHT")
	t:SetWidth(30)
	t.how, t.hot, t.quiet, t.lift = false, false, false, 0
	t.some = K.glyph(t, "minus", 7, "ARTWORK", 1)
	t.some:SetPoint("CENTER", t, "RIGHT", -14, 0)
	t.mark = K.glyph(t, "check", 13)
	t.mark:SetPoint("CENTER", t, "RIGHT", -14, 0)
	t:SetScript("OnClick", NR.timed(function(self)
		local it = self:GetParent().it
		if not it then return end
		if it.goal then X.list(it.goal, self.how ~= "all") else X.listShelf(it.shelf, self.how ~= "all") end
		B.redraw()
		if self.hot then tickTip(self) end
	end))
	t:SetScript("OnEnter", function(self) self.hot = true paintTick(self, self.how or nil, NR.skin()) tickTip(self) end)
	t:SetScript("OnLeave", function(self) self.hot = false paintTick(self, self.how or nil, NR.skin()) K.hideTip() end)
	r.tick = t
	r.door = K.glyph(r, "next", 11)      -- a row that opens another page
	r.door:SetPoint("CENTER", r, "RIGHT", -14, 1)
	NR.picker.washing(r, function(self) return self.on end)
	r:SetScript("OnClick", NR.timed(function(self)
		local g = self.it and self.it.goal
		if g then picked = g.key B.redraw() end
	end))
	r.icon = D.mark(r, "pick2", 14)
	r.icon:SetPoint("CENTER", r, "LEFT", 31, 1)
	r.head = K.text(r, "small")
	r.head:SetPoint("LEFT", B.PAD, -1)
	r.head:SetWordWrap(false)
	r.right = K.text(r, "small", "OVERLAY", "RIGHT")
	r.right:SetPoint("RIGHT", -30, 0)
	r.right:SetWordWrap(false)
	r.text = K.text(r, "body")
	r.text:SetPoint("LEFT", 48, 0)
	r.text:SetPoint("RIGHT", r.right, "LEFT", -8, 0)
	r.text:SetWordWrap(false)
end

local function draw(page)
	local n = 0
	local first
	local now = X.gearNow()
	now = now and now.stage
	for _, shelf in ipairs(ORDERS[now] or SHELVES) do
		local head, up = false, false      -- up: something on it your gear has not moved down
		for by = 1, -1, -1 do
			for _, g in ipairs(X.goals) do
				if g.shelf == shelf[1] and X.lean(g) == by and X.applies(g) then
					if not head then
						n = n + 1
						head = rowItems["_" .. shelf[1]] or { head = shelf[2], shelf = shelf[1] }
						rowItems["_" .. shelf[1]] = head
						items[n] = head
						head.done = true
					end
					if X.canList(g) and X.status(g).st ~= "done" then
						head.done = false
						up = up or by >= 0
					end
					n = n + 1
					local it = rowItems[g.key] or { goal = g }
					rowItems[g.key] = it
					items[n] = it
					first = first or g.key
				end
			end
		end
		if head then head.below = not up and not head.done and shelf[1] ~= "today" and BELOW[now] or false end
	end
	for k = #items, n + 1, -1 do items[k] = nil end
	local keep = picked and X.byKey[picked]
	if not (keep and X.applies(keep)) then
		local c = X.card()
		picked = c.key or first
	end
	cardKey = X.card().key
	local done, total = X.count()
	page.note:SetText("Tick what you want on your card." .. (total > 0 and (" %d of %d on your list done."):format(done, total) or ""))
	B.show(detail(X.byKey[picked]))
	rows.items = items
	if seek then
		for k, it in ipairs(items) do
			if it.goal and it.goal.key == picked then
				rows:see(k)
				if items[k - 1].shelf then rows:see(k - 1) end      -- its heading with it
			end
		end
		seek = false
	end
	rows:draw()
end

local function layout(page, w, h)
	local W = w - B.INK_L - B.INK_R
	local top = math.min(1, math.max(0, (h - 420) / 180)) * 16 + 90
	rows:ClearAllPoints()
	rows:SetPoint("TOPLEFT", 0, -math.floor(top + 0.5))
	rows.tall = math.max(ROW_H, math.floor((h - top - 14) / ROW_H) * ROW_H)
	rows:SetSize(W + B.PAD + 18, rows.tall)
end

local function build(page)
	rows = K.list(page, ROW_H, makeRow, paintRow)
end

B.add("sixty", { label = "Level 60", glyph = "peak", title = "Level 60", name = "EmbertraceSixty", build = build, layout = layout, draw = draw, detail = true,
	opened = function() X.look() X.refit() end,
	style = function(p, skin) if p.skin ~= skin and B.isOpen("sixty") then p.skin = skin B.redraw() end end,
	focus = function(_, key) if X.byKey[key] then picked, seek = key, true end end })
