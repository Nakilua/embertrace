-- Board.lua: the notice board. What is kept, what counts, and what each of us may do. No pictures and no talking here.
--
-- The one rule behind it: every line has ONE writer and says the whole of what that writer has to say. The asker writes the
-- errand, a taker their own part, an officer their own word. So a line that is lost, doubled or late does no harm: the next
-- one, or the next hello, puts it right, and every copy that holds the same lines sees the same board.
--
-- Kept in NakisEmberGuildDB.g[guild]: part[key] = "<hand>|<who>|<stamp>;<rest>"
--   "<id>:E"         the asker's     kind;what;count;pay;from;story;ends;state;taker;how
--   "<id>:T:<name>"  a taker's       since;state;have;how
--   "<id>:S:<name>"  an officer's    y yes, n no, p paid out, d taken down
-- hand 1: heard from its writer. 2: passed on by somebody else, so it gives way when the writer speaks.
-- id: 6 letters of time and 2 made from the asker's name, so nobody can write on another's note by mistake.
--   kind  b bring, m make, h help, k hunt, o an offer ("line.points.most_line.points.most-item")
--   from  o own purse, g guild bank
--   asker's state   o open, t taken, r "not yet" (handed in too early), a agreed: it is done, pay is due, p paid, x down
--   taker's state   t took it, g getting there, h done, b put back, k the pay arrived
--   how             t trade, m letter, b guild bank, s said so, k the game saw the fight, n nothing to pay
local NR = _G.EmbertraceGuildHost
if not NR then return end
local U, C = NR.guild, NR.comms
local B = {}
U.board = B
local squash, b36, num = U.squash, C.b36, C.num
B.DAY = 86400
B.LAPSE, B.LONG, B.KEEP = 3 * B.DAY, 30 * B.DAY, 14 * B.DAY      -- quiet days until a note is free again; the longest a debt stands; how long the done ones stay
B.TAKEN = 5
B.PEACE = 3 * B.DAY                  -- somebody we hunted is left alone by us this long
B.OPEN, B.ALL, B.DONE, B.TAKERS, B.WORDS, B.BYTES, B.NOTE, B.MOST = 5, 60, 40, 8, 60, 220, 120, 200
B.SAY = 90                           -- letters on an offer
B.PAY = 1000000                      -- the most a note may promise: 100 gold
local function now() return (GetServerTime and GetServerTime()) or (time and time()) or 0 end
B.now = now
local function crumb(s) local h = 7 for i = 1, #s do h = (h * 31 + s:byte(i)) % 1000000007 end return h end
local function split(s) local t = {} for f in (s .. ";"):gmatch("([^;]*);") do t[#t + 1] = f end return t end
local function tag(name) return ("%2s"):format(b36(crumb(squash(name)) % 1296)):gsub(" ", "0") end
B.split = split

-- ---------------------------------------------------------------- opening the book of it
local db, part = nil, {}
local at = {}                        -- [id] = { its keys }
local parsed, asking = {}, {}        -- [id] = the note as read, and its takers: kept until one of its lines changes, so a full board isn't read over and over
local heard = {}                     -- [key] = true: said by its writer while we were listening. Nobody else can know better
local since = now()                  -- nor what we ourselves said after this: nobody plays one character in two places
local function index()
	at, parsed, asking = {}, {}, {}
	for k in pairs(part) do local id = k:match("^%w+") at[id] = at[id] or {} table.insert(at[id], k) end
end
function B.start()
	local _, g = U.mark()
	if type(NakisEmberGuildDB) ~= "table" then NakisEmberGuildDB = { v = 1 } end
	local all = NakisEmberGuildDB
	if type(all.g) ~= "table" then all.g = {} end
	db, part, heard = nil, {}, {}
	if g then
		U.greet()
		db = all.g[g]
		if type(db) ~= "table" then db = {} all.g[g] = db end
		for _, k in ipairs({ "part", "words", "notes" }) do if type(db[k]) ~= "table" then db[k] = {} end end
		part = db.part
		for k, v in pairs(part) do if type(k) ~= "string" or type(v) ~= "string" or not k:find("^%w%w%w%w%w%w%w%w:") or not v:find("^[12]|[^|]+|%w+;") then part[k] = nil end end
		for _, t in ipairs({ db.words, db.notes }) do for k, v in pairs(t) do if type(k) ~= "string" or type(v) ~= "string" then t[k] = nil end end end
		db.at = now()
		if type(db.peace) ~= "table" then db.peace = nil else for k, t in pairs(db.peace) do if type(k) ~= "number" or type(t) ~= "number" then db.peace[k] = nil end end end
		for k, t in pairs(all.g) do if type(t) ~= "table" or k ~= g and (tonumber(t.at) or 0) < now() - 60 * B.DAY then all.g[k] = nil end end      -- (a guild you left two months ago)
	end
	index()
	B.prune()
end
function B.there() if not db and U.mark() then B.start() end return db ~= nil end
function B.saved() return db end
local function read(key)
	local h, who, stamp, rest = (part[key] or ""):match("^(%d)|([^|]*)|(%w+);(.*)$")
	if h then return tonumber(h), who, num(stamp, 4e9), rest end
end
B.read = read
local function key(kind, id, who) return kind == "E" and id .. ":E" or id .. ":" .. kind .. ":" .. squash(who) end

-- ---------------------------------------------------------------- the lines in words
-- A hunt names somebody of the other side: "guid.class.race.level.map.x.y.seen.Name Surname", numbers in base 36, places in tenths
function B.foe(what)
	local guid, class, race, level, map, x, y, seen, name = what:match("^(Player%-%w+%-%w+)%.(%w+)%.(%w+)%.(%w+)%.(%w+)%.(%w+)%.(%w+)%.(%w+)%.([^%.]+)$")
	if not guid or #name > 48 then return nil end
	return { guid = guid, class = num(class, 40), race = num(race, 200), level = num(level, 100) or 0, map = num(map, 20000), x = (num(x, 1000) or 500) / 10, y = (num(y, 1000) or 500) / 10, at = num(seen, 4e9) or 0, name = name }
end
function B.foeLine(m)
	local function t(v) return b36(math.floor(v * 10 + 0.5)) end
	return table.concat({ m.guid, b36(m.class or 0), b36(m.race or 0), b36(math.max(0, m.level or 0)), b36(m.map or 0), t(m.x), t(m.y), b36(m.at), (m.name:gsub("[%.;|]", "")) }, ".")
end
function B.errand(id)                -- (shared by everybody who asks: read it, never write into it)
	local e = parsed[id]
	if e then return e end
	local hand, who, stamp, rest = read(id .. ":E")
	if not hand then return nil end
	local f = split(rest)
	e = { id = id, hand = hand, who = who, stamp = stamp, born = num(id:sub(1, 6), 4e9) or stamp, kind = f[1], what = f[2], n = num(f[3]) or 0, pay = num(f[4]) or 0, from = f[5],
		story = f[6], ends = (num(f[7]) or 0) * 3600, state = f[8], taker = f[9] ~= "" and f[9] or nil, how = f[10] ~= "" and f[10] or nil }
	parsed[id] = e
	return e
end
function B.takers(id)                -- the takers' lines, the first who asked in front (shared too)
	local out = asking[id]
	if out then return out end
	out = {}
	for _, k in ipairs(at[id] or {}) do
		if k:sub(10, 10) == "T" then
			local hand, who, stamp, rest = read(k)
			local f = split(rest)
			out[#out + 1] = { hand = hand, who = who, stamp = stamp, since = num(f[1], 4e9) or stamp, state = f[2], have = num(f[3]) or 0, how = f[4] ~= "" and f[4] or nil }
		end
	end
	table.sort(out, function(a, b) if a.since ~= b.since then return a.since < b.since end return squash(a.who) < squash(b.who) end)
	asking[id] = out
	return out
end
function B.taker(id, who) for _, t in ipairs(B.takers(id)) do if squash(t.who) == squash(who) then return t end end end
function B.mine(id) for _, t in ipairs(B.takers(id)) do if U.isMe(t.who) then return t end end end      -- our own part in it, if any
-- The officers' last word: verdict, who, sure. "p" and "d" stand over a later yes or no. Somebody who may not say it isn't heard;
-- when the game can't tell us who may, `sure` is false and the page says who said it instead of showing wax.
function B.seal(id)
	local best, v, name, sure
	for _, k in ipairs(at[id] or {}) do
		if k:sub(10, 10) == "S" then
			local _, who, stamp, rest = read(k)
			local w = rest:sub(1, 1)
			local may
			if w == "d" then may = U.people.mayTidy(who) else may = U.people.mayPay(who) end
			if may ~= false then
				local rank = stamp + ((w == "p" or w == "d") and 1e10 or 0)
				if not best or rank > best or rank == best and who < name then best, v, name, sure = rank, w, who, may == true end
			end
		end
	end
	return v, name, sure
end
local function live(t) return t.state ~= "b" and (t.state == "h" or t.state == "k" or now() - t.stamp < B.LAPSE) end

-- What the board shows: state, errand, who has it, their line
--   "waits"  for an officer's yes        "no"      an officer said no: the asker can pay it instead
--   "open"   anybody can take it         "asked"   taken, the asker's copy hasn't nodded yet
--   "taken"  somebody is on it           "handed"  they say it is done
--   "due"    the asker agrees: pay       "paid"    "down"
function B.state(id)
	local e = B.errand(id)
	if not e then return nil end
	local v = B.seal(id)
	local t = e.taker and B.taker(id, e.taker) or nil
	local bank = e.from == "g"
	if e.state == "x" or v == "d" then return "down", e, e.taker, t end
	if e.state == "p" then return "paid", e, e.taker, t end
	if e.state == "a" then
		if bank and v == "p" then return "paid", e, e.taker, t end
		if e.stamp < now() - B.LONG then return "down", e, e.taker, t end
		return "due", e, e.taker, t
	end
	if e.taker and t and live(t) then
		if t.state == "h" or t.state == "k" then
			if not (e.state == "r" and t.stamp <= e.stamp) then
				if t.stamp < now() - B.LONG then return "down", e, t.who, t end
				if bank and v == "p" and (e.kind == "b" or e.kind == "m") then return "paid", e, t.who, t end
				return "handed", e, t.who, t
			elseif e.kind ~= "k" and now() - e.stamp < B.LAPSE then return "taken", e, t.who, t end      -- "not yet", said the asker: three quiet days from then on. A hunt is anybody's again
		else return "taken", e, t.who, t end
	end
	if e.taker and not t and (e.state == "t" or e.state == "r") and now() - e.stamp < B.LAPSE then return "taken", e, e.taker end      -- (their own line is still on its way to us)
	local over = e.ends < now()
	if bank and v ~= "y" and v ~= "p" then return over and "down" or v == "n" and "no" or "waits", e end
	for _, c in ipairs(B.takers(id)) do
		if live(c) and not (c.stamp <= e.stamp and (e.state == "r" or c.state == "h" and e.state == "t")) then
			-- handed in while the asker was away: that counts, and it outlives the note's seven days
			if c.state == "h" or c.state == "k" then
				if c.stamp >= now() - B.LONG then return bank and v == "p" and (e.kind == "b" or e.kind == "m") and "paid" or "handed", e, c.who, c end
			-- a hunt is anybody's until one of them won; everything else belongs to the first who asked
			elseif e.kind ~= "k" then return "asked", e, c.who, c end
		end
	end
	return over and "down" or bank and v == "p" and "waits" or "open", e
end
B.KINDS = { b = true, m = true, h = true, k = true, o = true }

-- ---------------------------------------------------------------- one note, whole: everything a page, a slip or the card wants to know
function B.view(id)
	local st, e, who, t = B.state(id)
	if not st or not B.KINDS[e.kind] then return nil end      -- (a newer Embertrace asks for something this one can't draw: kept, not shown)
	local v, by, sure = B.seal(id)
	local own = B.mine(id)
	local W, T = U.words, U.things
	local o = { id = id, kind = e.kind, state = st, who = e.who, mine = U.isMe(e.who), pay = e.pay, bank = e.from == "g", n = e.n, what = e.what, second = e.hand == 2, how = e.how,
		born = e.born, ends = e.ends, days = math.max(1, math.ceil((e.ends - now() - 3600) / B.DAY)), foe = e.kind == "k" and B.foe(e.what) or nil,
		taker = who, me = own ~= nil and live(own) and (who ~= nil and U.isMe(who) or who == nil and e.kind == "k") or false, asking = st == "asked",
		have = t and t.have or 0, done = t and (t.state == "h" or t.state == "k") and t.how or nil, got = t and t.state == "k" or false, late = st == "handed" and t ~= nil and t.how == "m" and math.max(t.stamp, e.born) < now() - B.DAY,
		sealed = v == "y" or v == "p", sealer = by, sure = sure, note = db.notes[id], hidden = (U.own().hide or {})[id] or false }
	if e.kind == "o" then o.skills = T.skills(e.what) end
	if e.kind == "k" then o.hunters = {} for _, c in ipairs(B.takers(id)) do if live(c) then o.hunters[#o.hunters + 1] = c.who end end end
	if st == "paid" and not o.how then o.how = "b" end
	o.fresh = not o.mine and not o.me and e.born > (U.own().look or math.huge)      -- (the first time you come in, everything is new: so nothing is)
	o.title, o.need, o.icon = T.title(o), T.need(o), T.icon(o)
	if e.story == "w" then
		o.own, o.say = true, db.words[id]
		o.quote = o.say
	else o.name, o.say, o.quote = W.story(num(e.story, 9999) or 0, o.title, o.need, o) end
	return o
end

-- ---------------------------------------------------------------- the lists. Each gives ids, the ones that want you in front
local function ids() local t = {} for id in pairs(at) do if part[id .. ":E"] then t[#t + 1] = id end end return t end
B.ids = ids
local function sorted(t, rank) table.sort(t, function(a, b) local x, y = rank[a], rank[b] if x ~= y then return x > y end return a > b end) return t end
local ON = { open = true, asked = true, taken = true, handed = true, due = true, waits = true, no = true }
function B.list(name)
	local out, rank = {}, {}
	local hidden = U.own().hide or {}
	for _, id in ipairs(ids()) do
		local st, e, who, t = B.state(id)
		local mine, me = U.isMe(e.who), who and U.isMe(who)
		local r
		if not B.KINDS[e.kind] or not st then r = nil
		elseif name == "board" then      -- everything that is up and that you can see: first what is free, then what somebody has
			if ON[st] and not (hidden[id] and not mine and not me) and not ((st == "waits" or st == "no") and not mine) then r = (st == "open" and 2 or 1) * 1e10 + e.born end
		elseif name == "took" then       -- what you took on: first what you can hand in
			local own = B.mine(id)
			if not mine and own and live(own) and (me and (st ~= "paid" or own.state ~= "k" and e.how ~= "n") and st ~= "down" or e.kind == "k" and st == "open") then
				r = ((st == "due" or st == "paid") and 3 or U.things.full(e, own) and st ~= "handed" and 2 or 1) * 1e10 + own.since
			end
		elseif name == "asked" then      -- what you asked for: first what wants you
			if mine and ON[st] then r = ((st == "handed" or st == "due" or st == "no") and 2 or 1) * 1e10 + e.born end
		elseif name == "wait" then       -- for an officer: who wants a yes
			if st == "waits" then r = e.born end
		elseif name == "owe" then        -- for an officer: whom the guild bank owes
			if e.from == "g" and (st == "due" or st == "handed" and (e.kind == "b" or e.kind == "m")) then r = t and t.stamp or e.stamp end
		elseif name == "done" then
			if st == "paid" then r = math.max(e.stamp, t and t.stamp or 0) end
		end
		if r then out[#out + 1] = id rank[id] = r end
	end
	return sorted(out, rank)
end
function B.names()                   -- everybody a note speaks of
	local out, seen = {}, {}
	for _, v in pairs(part) do local who = v:match("^%d|([^|]*)|") if who and not seen[who] then seen[who] = true out[#out + 1] = who end end
	return out
end
function B.waiting()                 -- the numbers on the tabs: yours, the guild bank's
	local a, b = 0, 0
	for _, id in ipairs(B.list("took")) do local st, e = B.state(id) if st == "paid" or st == "taken" and U.things.full(e, B.mine(id)) then a = a + 1 end end
	for _, id in ipairs(B.list("asked")) do local st, e = B.state(id) if st == "handed" and e.from == "o" or st == "handed" and (e.kind == "h" or e.kind == "k") or st == "due" and e.from == "o" or st == "no" then a = a + 1 end end
	if U.people.mayPay() then b = #B.list("wait") + #B.list("owe") end
	return a, b
end

-- ---------------------------------------------------------------- the fingerprint: the same on every copy that holds the same lines, first-hand or not
local function plain(k, v) return crumb(k .. "=" .. v:match("^%d|[^|]*|(%w+)")) end
function B.print() local s = 0 for k, v in pairs(part) do s = (s + plain(k, v)) % 1000000007 end return b36(s) end
function B.sums() local out = {} for k, v in pairs(part) do local id = k:sub(1, 8) out[id] = ((out[id] or 0) + plain(k, v)) % 46656 end return out end
function B.keys(id) return at[id] or {} end
function B.words(id) return db and db.words[id] end
function B.note(id) return db and db.notes[id] end

local function drop(id)
	for _, k in ipairs(at[id] or {}) do part[k] = nil end
	at[id], parsed[id], asking[id] = nil, nil, nil
	db.words[id], db.notes[id] = nil, nil
	local own = U.own()
	if own.hide then own.hide[id] = nil end
	if own.told then own.told[id] = nil end
end
function B.prune()                   -- what is over long enough; the ones that are done stay two weeks, forty at most
	if not db then return end
	local done = {}
	for id in pairs(at) do
		local st, e, _, t = B.state(id)
		if not st then drop(id)
		elseif st == "down" and math.max(e.ends, 0) + B.DAY < now() then drop(id)
		elseif st == "paid" then
			local when = e.state == "p" and e.stamp or math.max(e.stamp, t and t.stamp or 0)      -- (the same day everywhere: B.put counts from it too)
			if when + B.KEEP < now() then drop(id) else done[#done + 1] = { id, when } end
		end
	end
	table.sort(done, function(a, b) return a[2] > b[2] end)
	for i = B.DONE + 1, #done do drop(done[i][1]) end
	for id in pairs(db.won or {}) do if not at[id] and (num(id:sub(1, 6), 4e9) or 0) < now() - 60 * B.DAY then db.won[id] = nil end end      -- (counted is counted, also when a guildmate sends it again)
	for _, list in ipairs({ db.words, db.notes }) do for id in pairs(list) do if not at[id] then list[id] = nil end end end
	for k, won in pairs(db.peace or {}) do if won + B.PEACE <= now() then db.peace[k] = nil end end
	local own = U.own()                  -- (a note may have gone while another of your characters was on: this one's marks go with it)
	for _, list in pairs({ own.hide, own.told }) do if next(at) then for id in pairs(list) do if not at[id] then list[id] = nil end end end end
	local b = U.mark()
	if b then b.fp = B.print() end
end

-- ---------------------------------------------------------------- taking a line in
local LAST = { a = 1, p = 2, x = 2 }      -- these never go back, so they win over an open one, whichever is newer
local GOOD = { E = "^%l;[^;|%c]+;%w*;%w+;[og];%w+;%w+;[otrapx];[^;|%c]*;%w*", T = "^%w+;[tghbk];%w*;%w*", S = "^[ynpd]" }
local WHAT = { b = "^%w+$", m = "^%w+$", h = "^[dqpx][%w_]*$", o = "^[%w%._]*%-%w*$" }
local THEIRS = { Horde = { [1] = true, [3] = true, [4] = true, [7] = true }, Alliance = { [2] = true, [5] = true, [6] = true, [8] = true } }      -- races only the other side has; Skyborne stand on both
local function sound(f)              -- does the asker's line say something that can be?
	local kind, what = f[1], f[2]
	if #what > 130 or (num(f[4]) or -1) < 0 or (num(f[4]) or 0) > B.PAY or #(f[9] or "") > 60 then return false end
	if WHAT[kind] then return what:find(WHAT[kind]) ~= nil and (kind == "o" and num(f[4]) == 0 and f[5] == "o" and (num(f[3]) or 0) <= B.MOST or kind == "h" or kind ~= "o" and (num(f[3]) or 0) >= 1 and (num(f[3]) or 0) <= B.MOST) end
	if kind == "k" then
		if what == "0" then return f[8] == "p" or f[8] == "x" end      -- (over: the name is gone)
		local m, side = B.foe(what), UnitFactionGroup and UnitFactionGroup("player")
		return m ~= nil and not (THEIRS[side == "Horde" and "Alliance" or "Horde"] or {})[m.race]
	end
	return true                          -- a kind this copy doesn't know: kept as it is
end
function B.put(kind, id, who, stamp, rest, hand)
	local st = num(stamp, 4e9)
	if not db or not (st and GOOD[kind] and rest:find(GOOD[kind])) or st > now() + 300 or not id:find("^%w%w%w%w%w%w%w%w$") or #who > 60 or who:find("[|;%c]") then return false end
	local k = key(kind, id, who)
	local ends = false                                                   -- this line ends what the older one left open
	local h, by, old, was = read(k)
	if hand == 2 and (heard[k] or st > since and U.isMe(who)) or h and squash(by) ~= squash(who) and not (h == 2 and hand == 1) then return false end
	if kind == "E" then
		if id:sub(7) ~= tag(who) then return false end                   -- somebody else's note
		local f = split(rest)
		if not sound(f) or (num(f[7]) or 0) * 3600 > now() + 8 * B.DAY then return false end
		if h then
			local o = split(was)
			ends = (LAST[f[8]] or 0) > (LAST[o[8]] or 0)
			if h == 1 or hand == 2 then                                  -- what was agreed stays agreed, and what is over stays over
				local same = f[2] == o[2] and f[3] == o[3] and f[4] == o[4] and f[5] == o[5]
				if (o[8] == "p" or o[8] == "x") and (f[8] ~= o[8] or not same and f[1] ~= "k") then return false end
				if (o[8] == "t" or o[8] == "r" or o[8] == "a") and not same and f[8] ~= "x" and not (f[1] == "k" and f[8] == "p") then return false end
				if o[8] == "a" and f[8] ~= "a" and f[8] ~= "p" then return false end
			end
		else
			local open, all, theirs = 0, 0, 0
			if f[8] == "p" and st + B.KEEP < now() or (num(f[7]) or 0) * 3600 + B.LONG < now() then return false end      -- long over
			for q in pairs(at) do
				local e = B.errand(q)
				if e and squash(e.who) == squash(who) then theirs = theirs + 1 end
				if e and e.state ~= "p" and e.state ~= "x" and e.ends + B.DAY > now() then
					all = all + 1
					if squash(e.who) == squash(who) and e.ends > now() then open = open + 1 end
				end
			end
			if theirs >= 40 then return false end                        -- (nobody asks for that much in two weeks)
			if f[8] ~= "p" and f[8] ~= "x" and (all >= B.ALL or open >= B.OPEN) then return false end
		end
	else
		if not part[id .. ":E"] then return false end                    -- (its note is missing: the next hello mends that)
		if kind == "T" and (squash(who) == squash(B.errand(id).who) or B.errand(id).kind == "o") then return false end      -- nobody does their own errand, and nobody takes an offer
		if not h and kind == "T" and #B.takers(id) >= B.TAKERS then return false end
		if not h and kind == "S" and #at[id] >= B.TAKERS + 8 then return false end
	end
	if h and not (ends or hand == 1 and h == 2 or st > old or st == old and (hand < h or hand == h and rest > was)) then return false end
	part[k] = ("%d|%s|%s;%s"):format(hand, who, stamp, rest)
	parsed[id], asking[id] = nil, nil
	if not h then at[id] = at[id] or {} table.insert(at[id], k) end
	if hand == 1 then heard[k] = true end
	if not U.isMe(who) then (U.mark() or {}).mate = true end      -- (somebody else here has Embertrace)
	return true
end
function B.putWords(id, who, words, thanks)       -- the asker's own words: why they ask, or what they say at the end
	local e = db and B.errand(id)
	if not e or squash(e.who) ~= squash(who) then return false end
	local s = B.clean(words, thanks and B.NOTE or e.kind == "o" and B.SAY or B.WORDS)
	if s == "" then return false end
	if thanks then if e.state ~= "p" and e.from ~= "g" then return false end db.notes[id] = s else db.words[id] = s end
	return true
end
function B.clean(s, most)            -- what somebody typed: so many letters, no codes, no empty ends
	s = (s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|c%a+%d*:", ""):gsub("|H.-|h(.-)|h", "%1"):gsub("|[TtAaKk].-|[tak]", ""):gsub("|[rn]", " "):gsub("[|%c\127]", ""):gsub("%s+", " "):match("^%s*(.-)%s*$")
	local n, i = 0, 1
	while i <= #s and n < (most or B.WORDS) do
		local c = s:byte(i)
		local len = c < 128 and 1 or c < 224 and 2 or c < 240 and 3 or 4
		if i + len - 1 > B.BYTES or i + len - 1 > #s then break end
		i, n = i + len, n + 1
	end
	return s:sub(1, i - 1)
end

-- ---------------------------------------------------------------- telling whoever shows it
local watch = {}
function B.onChange(fn) watch[#watch + 1] = fn end
function B.told() for _, fn in ipairs(watch) do fn() end end
function B.changed()
	local b = U.mark()
	if b then b.fp, b.at = B.print(), now() end
	local on = false
	for id in pairs(at) do
		local st, e = B.state(id)
		local own = B.mine(id)
		if st and ON[st] and (U.isMe(e.who) or own and live(own)) or st == "paid" and own and live(own) and own.state ~= "k" and e.pay > 0 and e.how ~= "n" then on = true break end      -- (paid, and still in the post)
	end
	U.own().on = on or nil
	U.shelf.count()
	B.told()
end
function B.changedGuild() B.start() B.told() end

-- ---------------------------------------------------------------- what a player does. true, or false and why (the words are in Say.lua)
-- a line of our own: kept, and told to the guild. The stamp only ever goes up.
local function write(kind, id, rest)
	local me = U.people.me()
	local _, _, old = read(key(kind, id, me))
	local st = b36(math.max((old or 0) + 1, now()))
	if not B.put(kind, id, me, st, rest, 1) then return false, "refused" end
	U.wire.tell(("%d;%s;%s;%s;%s"):format(U.PROTO, kind, id, st, rest), nil, kind .. id)
	B.changed()
	return true
end
-- Three days of peace: who we had hunted can't be asked for again by us before that, guildmates may. A number made from theirs is all we keep, never who it was.
function B.peace(foe)                -- how many seconds are left of it, or nil
	local won = foe and db and db.peace and db.peace[crumb(foe.guid)]
	local left = won and won + B.PEACE - now()
	return left and left > 0 and left or nil
end
local function peace(e, st, t)       -- our hunt is won: from the moment the winner told us
	local foe = e.kind == "k" and st ~= "due" and st ~= "paid" and B.foe(e.what)
	if not foe then return end
	db.peace = db.peace or {}
	db.peace[crumb(foe.guid)] = t and (t.state == "h" or t.state == "k") and math.min(t.stamp, now()) or now()
end
local function line(e, state, taker, how, what)
	return table.concat({ e.kind, what or e.what, b36(e.n or 0), b36(e.pay), e.from, e.story, b36(math.ceil(e.ends / 3600)), state, taker or "", how or "" }, ";")
end
local function asker(id, ...)        -- our own note in one of these states
	local st, e, who, t = B.state(id)
	if not st or not U.isMe(e.who) then return nil end
	for i = 1, select("#", ...) do if st == select(i, ...) then return e, st, who, t end end
end
function B.owing()                   -- the first of ours that is done and not paid. What came by letter counts a day after it was sent, also when we never said it came
	for _, id in ipairs(B.list("asked")) do
		local st, e, who, t = B.state(id)
		if e.from == "o" and (st == "due" or st == "handed" and t and t.how == "m" and math.max(t.stamp, e.born) < now() - B.DAY) then return id, who end
	end
end
function B.mayPin()
	if not db then return false, "noguild" end
	if U.people.trial() then return false, "trial" end
	if B.owing() then return false, "owing" end
	local open, all = 0, 0
	for _, id in ipairs(ids()) do
		local st, e = B.state(id)
		if ON[st] then all = all + 1 if U.isMe(e.who) then open = open + 1 end end
	end
	if open >= B.OPEN then return false, "five" end
	if all >= B.ALL then return false, "full" end
	return true
end
local last = 0
-- e = { kind, what, n, pay (copper), from = "o"/"g", story = number }, words = their own, or nil -> id, or nil and why
function B.pin(e, words)
	local ok, why = B.mayPin()
	if not ok then return nil, why end
	if U.people.selfFound() and (e.kind == "b" or e.kind == "m" or (e.pay or 0) > 0) then return nil, "selffound" end
	if e.kind == "k" then
		if U.people.hardcore() then return nil, "hardcore" end
		if B.peace(B.foe(e.what)) then return nil, "again" end
		words = nil                                                       -- the words of a hunt come from us, so nobody gets insulted
		for _, id in ipairs(ids()) do
			local st, o = B.state(id)
			if ON[st] and o.kind == "k" then
				if U.isMe(o.who) then return nil, "onehunt" end
				local a, b = B.foe(o.what), B.foe(e.what)
				if a and b and a.guid == b.guid then return nil, "hunted" end
			end
		end
	end
	if e.kind == "o" then e.what, e.pay, e.from = U.things.offer(e.item), 0, "o" end      -- our professions, as the game tells them just now
	last = math.max(last + 1, now())
	local id = b36(last) .. tag(U.people.me())
	words = words and B.clean(words, e.kind == "o" and B.SAY)
	e.ends, e.story, e.n = now() + 7 * B.DAY, words and words ~= "" and "w" or e.story and b36(e.story) or "0", e.n or 0
	ok, why = write("E", id, line(e, "o"))
	if not ok then return nil, why end
	if e.story == "w" then db.words[id] = words U.wire.words(id) end
	B.told()
	return id
end
function B.mayTake(id)
	local st, e = B.state(id)
	if st ~= "open" then return false, "gone" end
	if U.isMe(e.who) then return false, "yours" end
	if e.kind == "o" then return false, "offer" end
	if not U.people.member(e.who) and U.people.member(U.people.me()) then return false, "left" end
	if U.people.trial() then return false, "trial" end
	if U.people.selfFound() and (e.pay > 0 or e.kind == "b" or e.kind == "m") then return false, "selffound" end
	if e.kind == "k" and U.people.hardcore() then return false, "hardcore" end
	if not B.mine(id) and #B.takers(id) >= B.TAKERS then return false, "many" end
	if #B.list("took") >= B.TAKEN then return false, "enough" end
	return true
end
function B.take(id)
	local ok, why = B.mayTake(id)
	if not ok then return false, why end
	return write("T", id, b36(now()) .. ";t;0;")
end
local function step(id, state, have, how)      -- our own part, one step on
	local t = B.mine(id)
	if not t then return false, "gone" end
	return write("T", id, table.concat({ b36(t.since), state, b36(math.max(0, have or t.have)), how or "" }, ";"))
end
function B.progress(id, have) local t = B.mine(id) if t and t.state ~= "h" and t.state ~= "k" and t.have ~= have then return step(id, "g", have) end end
function B.handIn(id, how) return step(id, "h", nil, how) end
function B.putBack(id) return step(id, "b", 0) end
function B.gotPaid(id) return step(id, "k", nil, (B.mine(id) or {}).how) end
-- the asker
function B.agree(id, how)            -- "yes, it is done": now it only needs paying. Nothing to pay: that was all
	local e, st, who, t = asker(id, "handed", "taken")
	if not e then return false, "gone" end
	peace(e, st, t)
	if e.pay == 0 then return write("E", id, line(e, "p", who, "n", e.kind == "k" and "0")) end
	return write("E", id, line(e, "a", who, how))
end
function B.notYet(id) local e, st, who, t = asker(id, "handed") if not e then return false, "gone" end if t and t.how == "k" then peace(e, st, t) end return write("E", id, line(e, "r", who)) end
function B.paid(id, how)             -- how: t trade, m letter, b the guild bank
	local e, st, who, t = asker(id, "handed", "due", "taken", "paid")
	if not e then return false, "gone" end
	peace(e, st, t)
	return write("E", id, line(e, "p", who, how, e.kind == "k" and "0"))
end
function B.takeDown(id)
	local e, st, who = asker(id, "open", "asked", "taken", "waits", "no")
	if e then return write("E", id, line(e, "x", who, nil, e.kind == "k" and "0")) end
	st = B.state(id)
	if U.people.mayTidy() and st and st ~= "paid" and st ~= "down" then return write("S", id, "d") end
	return false, "gone"
end
local function free(id) for _, t in ipairs(B.takers(id)) do if t.state == "h" then return "r" end end return "o" end      -- anybody's again; what the asker refused stays refused
function B.keep(id)                  -- another week on the board, for a note nobody has yet
	local e = asker(id, "open")
	if not e then return false, "gone" end
	parsed[id] = nil                     -- (we write into it: the next one who asks reads it afresh)
	e.ends = now() + 7 * B.DAY
	return write("E", id, line(e, free(id)))
end
function B.freshen()                 -- our skills went up: so do the points on what we offer
	if not db then return end
	for _, id in ipairs(ids()) do
		local e = asker(id, "open")
		if e and e.kind == "o" then
			local what = U.things.offer(num(e.what:match("%-(%w+)$"), 9999999))
			if what ~= e.what and what:sub(1, 1) ~= "-" then write("E", id, line(e, "o", nil, nil, what)) end
		end
	end
end
function B.payMyself(id)             -- the guild bank won't: the asker pays, while nobody has it
	local e = asker(id, "waits", "no")
	if not e then return false, "gone" end
	parsed[id] = nil
	e.from = "o"
	return write("E", id, line(e, "o"))
end
function B.thank(id, words)          -- a note at the end, in their own words
	local e = B.errand(id)
	if not e or not U.isMe(e.who) or not B.putWords(id, e.who, words, true) then return false end
	U.wire.words(id, nil, true)
	B.told()
	return true
end
-- an officer
function B.officer(id, verdict)      -- y yes, n not this time, p paid out
	if not U.people.mayPay() then return false, "rank" end
	return write("S", id, verdict)
end
function B.hide(id, on) local o = U.own() o.hide = o.hide or {} o.hide[id] = on ~= false or nil B.told() return true end      -- on == false: seen again
function B.hidden(off)               -- how many notes you hid that would be up now. off: all of them are seen again
	local o, n = U.own(), 0
	for id in pairs(o.hide or {}) do
		local st, e, who = B.state(id)
		if st and ON[st] and st ~= "waits" and st ~= "no" and not U.isMe(e.who) and not (who and U.isMe(who)) then n = n + 1 end
	end
	if off then o.hide = nil B.told() end
	return n
end
function B.looked() U.own().look = now() end

-- The asker's copy decides, a moment after the last line came, so that lines that travelled together are weighed together.
function B.settle()
	for _, id in ipairs(ids()) do
		local e = B.errand(id)
		if e and U.isMe(e.who) and e.state ~= "p" and e.state ~= "x" then
			local st, _, who, t = B.state(id)
			if st == "down" and e.kind == "k" and B.seal(id) == "d" then write("E", id, line(e, "x", nil, nil, "0"))      -- (an officer took it down: the name goes)
			elseif st == "asked" or st == "handed" and not e.taker then write("E", id, line(e, "t", who))
			elseif (st == "handed" or st == "due") and e.from == "o" and t and t.state == "k" then write("E", id, line(e, "p", who, t.how, e.kind == "k" and "0"))      -- they say themselves that they have their pay
			elseif st == "open" and e.taker then write("E", id, line(e, free(id)))
			elseif st == "paid" then write("E", id, line(e, "p", who, "b", e.kind == "k" and "0")) end
		end
		-- somebody was a moment faster: our own asking comes down by itself
		local own, _, _, has = B.mine(id), B.state(id)
		if own and (own.state == "t" or own.state == "g") and e and has and not U.isMe(has) and (e.state == "t" or e.state == "a" or e.state == "p") then B.putBack(id) end
	end
end
