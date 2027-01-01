-- Track.lua: the errands you took on, while you play: the line on the card, the count, the arrow, and news about them.
--
-- The card asks for its line on every draw, so the line stands ready in a table and is only written again when something moved:
-- the board (a moment after its last change), the bags (one count for each errand you have), the arrow, or a town.
-- News is worked out from how each note stands, not from what came over the wire: what you know already is written down with
-- your character (U.own().told[id]), so nothing is told twice, and ten changes at once become one sentence.
local NR = _G.EmbertraceGuildHost
if not NR then return end
local U = NR.guild
local B, S, T, H = U.board, U.say, U.things, U.hunt
local K = {}
U.track = K
K.EVERY, K.THERE = 20, 40                                      -- seconds between two counts told to the asker; yards: close enough to be there
K.CALM, K.LONGEST, K.APART, K.WAITS = 4, 60, 20, 3 * B.DAY      -- news: seconds without a change, the longest that waits, between two tellings; a debt this old is mentioned
local function short(n) return U.people.short(n) end
local function later(secs, fn, name) C_Timer.After(secs, NR.timed(fn, "Track.lua " .. name)) end
local function inTown() return NR.city or IsResting and IsResting() or false end
local function inside() return IsInInstance and IsInInstance() and true or false end

-- ---------------------------------------------------------------- how a thing is called
local function name(v, n) return T.many(T.name(T.item(v)), n) or T.need(v) end
local function things(v, n) return ("%d %s"):format(n or v.n, name(v, n or v.n)) end
local function where(v)              -- the place of a favor or a hunt, in a few words, or nil
	if v.foe then
		return (v.foe.map or 0) > 0 and NR.prof.placeName(v.foe.map) or nil
	end
	return v.kind == "h" and v.what ~= "x" and select(2, T.helpName(v.what)) or nil
end
local function v1(v) return v.n == 1 end
local function what(v)               -- what a note is about, in the middle of a sentence
	if v.kind == "k" then return v.foe and "the hunt for " .. v.foe.name:match("^%S+") or "the hunt" end
	if v.kind == "h" then local at = where(v) return at and (v.what:sub(1, 1) == "q" and "a hand with " or "a hand in ") .. at or "a hand" end
	return things(v)
end

-- ---------------------------------------------------------------- the errands that can want you, read again when the board moved
local jobs = {}                      -- { id, v, item, n, have, full, own = the count the asker knows, since }
local card = {}                      -- the line: { text, note, icon, rank, id }, the same table each time
local trip                           -- where the arrow goes for us: the arrow's own table, with .errand and .box
function K.leading(id) return trip ~= nil and NR.arrow ~= nil and NR.arrow.trip == trip and (id == nil or trip.errand == id) end

local function herb(id)
	local f = C_Item and C_Item.GetItemInfoInstant
	if not f then return false end
	local _, _, _, _, _, class, sub = f(id)
	return class == 7 and sub == 9
end
local function words(j)              -- one errand as a line. The why is a part of its own, because a narrow card leaves it out
	local v, a, b = j.v, short(j.v.who), j.v.taker and short(j.v.taker)
	local town = inTown()
	j.note, j.rank = nil, 62
	if v.mine then
		if v.state == "due" then j.text, j.icon, j.rank = ("Pay %s %s"):format(b, S.money(v.pay)), "coin", 39
		elseif v.kind == "h" or v.kind == "k" then j.text, j.note, j.icon = v.kind == "k" and b .. " won the fight" or b .. " says it is done", "have a look", "flag"
		elseif v.done == "m" then j.text, j.note, j.icon = ("Look for %s"):format(things(v)), "in your mail", "handin"
		else j.text, j.icon = ("Get %s from %s"):format(things(v), b), "hand" end
		if town then j.rank = 39 end
	elseif v.state == "paid" then j.text, j.icon = ("Look for %s from %s"):format(S.money(v.pay), v.how == "b" and "the guild bank" or a), "coin"
	elseif v.kind == "k" then
		if H.won(v.id) then j.text, j.icon, j.rank = ("%s is down. Tell %s"):format(T.title(v), a), "flag", 39
		else local at = where(v) j.text, j.note, j.icon = "Find " .. T.title(v), at and "in " .. at or "for " .. a, "flag" end
	elseif v.kind == "h" then 
		local at, quest = where(v), v.what:sub(1, 1) == "q"
		j.text, j.note, j.icon = "Help " .. a .. (at and quest and " with " .. at or ""), at and not quest and "in " .. at or nil, "people"
	elseif j.full then
		if v.bank then j.text, j.note = "Put " .. things(v), "in the guild bank" else j.text, j.note = "Take " .. things(v), "to " .. a end
		j.icon = "handin"
		if town then j.rank = 39 end
	else
		local left = v.n - j.have
		local verb = v.kind == "m" and "Make" or herb(j.item) and "Pick" or "Get"
		j.text = ("%s %d %s%s"):format(verb, left, j.have > 0 and "more " or "", name(v, left))
		j.note, j.icon = "for " .. a, verb == "Pick" and "sprout" or "bag"
	end
	if K.leading(v.id) then j.rank = 21 end
	return j
end
local function before(a, b)          -- which one wants you more: the arrow's, what is ready, then what is nearest to done
	if a.rank ~= b.rank then return a.rank < b.rank end
	if (a.full or false) ~= (b.full or false) then return a.full end
	local x, y = a.item and a.have / a.n or 0, b.item and b.have / b.n or 0
	if x ~= y then return x > y end
	if a.since ~= b.since then return a.since < b.since end
	return a.id < b.id
end
-- Writes the line again. -> true when it says something else than the card shows
local seen = {}
local function arrange()
	local best
	for _, j in ipairs(jobs) do words(j) if not best or before(j, best) then best = j end end
	card.on = K.leading()
	card.text, card.note, card.icon, card.rank, card.id = best and best.text, best and best.note, best and best.icon, best and best.rank, best and best.id
	return seen.text ~= card.text or seen.note ~= card.note or seen.rank ~= card.rank or seen.id ~= card.id
end
function K.line()
	if not card.text then return nil end
	if card.on ~= K.leading() then arrange() end      -- (somebody else took the arrow: only noticed here)
	return card
end
local function show()
	for _, k in ipairs({ "text", "note", "rank", "id" }) do seen[k] = card[k] end
	if NR.window and NR.window.draw then NR.window.draw() end
	if U.page and NR.book.isOpen("guild") then NR.book.redraw() end
end

-- ---------------------------------------------------------------- the count
local push, flush                    -- (the news, below)
local pending = false
local function tellCount(j)          -- to the asker: at once when it is all there, else now and then
	local n = math.min(j.have, j.n)
	if n == j.own then return end
	local wait = n < j.n and j.at and j.at + K.EVERY - GetTime() or 0
	if wait <= 0 then
		j.own, j.at = n, GetTime()
		K.sent[j.id] = j.at
		B.progress(j.id, n)
	elseif not pending then pending = true later(wait + 0.1, function() pending = false K.count() end, "count") end
end
K.sent = {}                          -- [id] = when the asker last heard a count from us
local function happy(j)
	local own = U.own()
	if NR.opt("quiet") then return end
	own.told = type(own.told) == "table" and own.told or {}
	local f = own.told[j.id] or {}
	own.told[j.id] = f
	if f.all then return end
	f.all = true
	push((v1(j.v) and "You have %s for %s. %s" or "That is all %s for %s. %s"):format(things(j.v), short(j.v.who), j.v.bank and "Put it in the guild bank." or "Meet and trade, or send a letter."))
	flush()
end
-- Two errands for the same thing share one pair of bags: what is promised first is set aside first. -> how many errands want you
function K.count(quietly)
	local spent, moved = {}, false
	for _, j in ipairs(jobs) do
		if j.item then
			local all = tonumber(NR.itemCount(j.item)) or 0
			local have = math.max(0, all - (spent[j.item] or 0))
			spent[j.item] = (spent[j.item] or 0) + j.n
			if have ~= j.have then j.have, moved = have, true end
			local full = have >= j.n
			if full ~= j.full then j.full, moved = full, true end
		end
	end
	local m = K.leading() and trip.box == "thing" and not InCombatLockdown() and B.view(trip.errand)
	if m and m.kind == "m" and not T.target(m) then K.stop() end      -- (all it is made of is there)
	if moved then
		for _, j in ipairs(jobs) do if j.full and K.leading(j.id) and trip.box == "thing" then K.stop(j.id) end end
		if arrange() and not quietly then show() end
	end
	for i = #jobs, 1, -1 do
		local j = jobs[i]
		if j and j.item and j.v.state ~= "handed" then
			if j.full then happy(j) end
			tellCount(j)
		end
	end
	return #jobs
end
function K.aside(id, item)            -- how many of it are promised to errands that come before this one
	local n = 0
	for _, j in ipairs(jobs) do
		if j.id == id then return n end
		if j.item == item then n = n + j.n end
	end
	return 0                              -- (not one of ours: then it is simply what lies in the bags)
end
function K.keeps(add)                 -- what the errands we have still want from the bags: not to be sold (Keep.lua)
	for _, j in ipairs(jobs) do if j.item then add(j.item, "for " .. short(j.v.who) .. "'s errand") end end
end
NR.onBatch("bags", function() if jobs[1] then K.count() end end)

-- ---------------------------------------------------------------- reading the board
local MINE = { taken = true, asked = true, open = true, handed = true }
local function needed(v)             -- does the arrow still have something to do for this note?
	if not v then return false end
	if trip.box == "mail" or trip.box == "vault" then return v.state ~= "paid" and v.state ~= "down" and (v.me or v.mine or U.people.mayPay()) end
	return v.me and (v.state == "taken" or v.state == "asked" or v.state == "open") and not (v.kind == "k" and H.won(v.id))
end
local function read()
	jobs = {}
	local hunts = {}
	local function add(v, since)
		local j = { id = v.id, v = v, n = math.max(1, v.n), have = 0, since = since or 0, at = K.sent[v.id] }
		if v.me and (v.kind == "b" or v.kind == "m") and v.state ~= "paid" then
			j.item, j.own = T.item(v), v.have
		end
		jobs[#jobs + 1] = j
	end
	for _, id in ipairs(B.list("took")) do
		local v, own = B.view(id), B.mine(id)
		if v and v.me then
			if MINE[v.state] and (v.state ~= "handed" or v.done == "t" and (v.kind == "b" or v.kind == "m")) or v.state == "paid" and not v.got and v.how ~= "n" then add(v, own and own.since) end
			if v.foe and (v.state == "open" or v.state == "taken" or v.state == "asked") then hunts[v.foe.guid] = hunts[v.foe.guid] or {} hunts[v.foe.guid][id] = v.foe.name end
		end
	end
	table.sort(jobs, function(a, b) local x, y = a.v.state == "handed", b.v.state == "handed" if x ~= y then return x end if a.since ~= b.since then return a.since < b.since end return a.id < b.id end)
	for _, id in ipairs(B.list("asked")) do
		local v = B.view(id)
		if v and not v.bank and v.taker and (v.state == "due" or v.state == "handed") then add(v, v.born) end
	end
	H.after(hunts)
	if NR.keep and NR.keep.forget then NR.keep.forget() end
	if trip and not K.leading() then trip = nil end      -- (somebody else has the arrow now)
	if trip and not needed(B.view(trip.errand)) then K.stop() end
	K.count(true)
	if arrange() then show() end
end
local reading, news = false, nil
local function readSoon(secs)
	if reading then return end
	reading = true
	later(secs or 0.3, function() reading = false read() end, "board")
end
B.onChange(function() readSoon() news() end)
local function moved() if jobs[1] then later(0.5, function() if arrange() then show() end end, "town") end end
NR.on("PLAYER_UPDATE_RESTING", moved)

function K.tip(b)                    -- the hover of that line
	local v = card.id and B.view(card.id)
	if not v then return end
	local j
	for _, x in ipairs(jobs) do if x.id == card.id then j = x end end
	if j and j.item then b.pair(T.need(v), ("%d of %d"):format(math.min(j.have, j.n), j.n)) end
	b.pair(v.mine and "You pay" or "You get", v.pay > 0 and S.money(v.pay) or "Just a favor")
	if v.foe and v.me then b.pair("Last seen", S.ago(v.foe.at)) end
	local how = S.sheet(v).how
	if how and how ~= "" then b.plain(how) end
	if #jobs > 1 then b.line(#jobs == 2 and "One more errand is open." or ("%d more errands are open."):format(#jobs - 1), "quiet") end
end

-- ---------------------------------------------------------------- the arrow
local function hint(t) if U.act then U.act.hint(t) else NR.say(t) end return false end
function K.stop(id)
	local mine = K.leading(id)
	if id == nil or not trip or trip.errand == id then trip = nil end
	if mine then NR.arrow.detour(nil) if arrange() then show() end end
end
-- pos = { map, x, y }, zone: any spot in that zone is good enough. box: "thing", "help", "hunt", "mail" or "vault"
local function send(id, box, pos, name, zone, more, hush)
	local A, Side = NR.arrow, NR.side
	if not (A and A.detour and pos and pos[1] and pos[2] and pos[3]) then return hint("The arrow isn't here just now.") end
	if Side and Side.go then Side.go(nil, true) Side.door, Side.lead = nil, nil end      -- a quest or dungeon trip lets go first
	A.detour({ pos[1], pos[2], pos[3] }, name)
	trip = A.trip
	if not trip then return hint("The arrow isn't here just now.") end
	trip.errand, trip.box, trip.zone = id, box, zone and pos[1] or nil
	if not hush then
		local t = NR.atSixty and "Follow the arrow to %s." or "Follow the arrow to %s. Your route is paused."
		if NakisRoadWindow and not NakisRoadWindow:IsShown() then more = "The arrow shows with the card, and /ember show brings that back." end
		hint(t:format(name) .. (more and " " .. more or ""))
	end
	B.told()
	return true
end
local INSIDE = "The arrow can't help in here. Step outside first."
function K.lead(id)                  -- "Take me there", and the same press again: back to the route
	if K.leading(id) then K.stop(id) B.told() return true end
	local v = B.view(id)
	if not v then return hint(S.WHY.gone) end
	if inside() then return hint(INSIDE) end
	local to = T.target(v)
	if not (to and to.map and to.x and to.y) then
		return hint(v.kind == "h" and ("%s didn't say where. A whisper will tell."):format(short(v.who)) or v.kind == "k" and "Nobody wrote down where that was. A whisper will tell."
			or v.kind == "m" and "You make this one yourself, and I don't know of anything to fetch for it." or ("I don't know a place for %s."):format(T.need(v)))
	end
	local at, more = to.name or T.need(v), nil
	if v.kind == "k" then at, more = "where " .. T.title(v) .. " was last seen", "That was " .. S.ago(v.foe and v.foe.at) .. "." end
	if to.zone and C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player") == to.map then return hint(("You are in the right place already: %s. Look around."):format(at)) end
	return send(id, v.kind == "k" and "hunt" or v.kind == "h" and "help" or "thing", { to.map, to.x, to.y }, at, to.zone, more)
end
local function nearest(id, kind, box, name, none, hush)
	if inside() then if not hush then hint(INSIDE) end return false end
	local e = NR.nearest and NR.nearest.find(kind)
	if not e then if not hush then hint(none) end return false end
	return send(id, box, e.pos, name, false, nil, hush)
end
function K.vault(id)                 -- the nearest guild bank. Only for the one who brings it does a second press call it off
	local v = B.view(id)
	if v and K.leading(id) and v.me and (v.state == "taken" or v.state == "asked") then K.stop(id) B.told() return true end
	if K.leading(id) and trip.box == "vault" then return true end
	return nearest(id, "vault", "vault", "a guild bank", "I know of no guild bank on this side of the sea. The big cities have one.")
end
function K.mailbox(id)               -- the nearest mailbox, without a word: Act.lua says what to do there
	if MailFrame and MailFrame:IsShown() or K.leading(id) and trip.box == "mail" then return true end
	return nearest(id, "mail", "mail", "a mailbox", nil, true)
end
local function there(box) return function() if K.leading() and trip.box == box then K.stop() B.told() end end end
NR.on("MAIL_SHOW", there("mail"))
NR.on("GUILDBANKFRAME_OPENED", there("vault"))
NR.on("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", function(kind) if kind == 10 then there("vault")() end end)      -- (10: the guild bank's window)
NR.on("MERCHANT_SHOW", function()    -- the vendor we were going to, not one on the way
	if not (K.leading() and trip.box == "thing" and not trip.zone and NR.travel and NR.travel.where) then return end
	local map, mx, my = NR.travel.where()
	if not map then return end
	local c, x, y = NR.travel.world(map, mx, my)
	local d, tx, ty = NR.travel.world(trip[1], trip[2], trip[3])
	if c and c == d and (tx - x) ^ 2 + (ty - y) ^ 2 <= K.THERE * K.THERE then K.stop() B.told() end
end)
NR.on("ZONE_CHANGED_NEW_AREA", function()
	if K.leading() and trip.zone and C_Map.GetBestMapForUnit("player") == trip.zone then K.stop() B.told() end
	moved()
end)
NR.on("PLAYER_ENTERING_WORLD", function() if K.leading() and inside() then K.stop() end moved() end)

-- ---------------------------------------------------------------- news
-- One pass over the board: for each note that has to do with this player, what they don't know yet. f = what they were told
-- of that note: t who took it, f all of it is there, h handed in, y/n the officer, d a debt that waits, p paid, w their note,
-- x down, on we were on it, a the asker hadn't heard yet, l our letter went unanswered, hi we handed it in, all the happy line, won (Hunt.lua), o/oo/od for officers.
local out = {}
function push(t) out[#out + 1] = t end
local function old(e) return e.stamp < B.now() - K.WAITS end
local function asker(v, e, f)
	local b, st, w, bank = v.taker and short(v.taker), v.state, what(v), v.bank and v.sealer and not U.isMe(v.sealer) and short(v.sealer) or nil
	local thing = v.kind == "b" or v.kind == "m"
	if bank and v.sealed and not f.y and (st == "open" or st == "taken" or st == "asked") then f.y, f.n = true, nil push(("%s said yes. The guild bank pays for %s."):format(bank, w)) end
	if st == "no" and not f.n then f.n, f.y = true, nil if bank then push(("The guild bank won't pay for %s this time. You can still pay it yourself."):format(w)) end
	elseif st == "waits" then f.n, f.y = nil, nil
	elseif st == "open" and v.kind == "k" then
		for _, who in ipairs(v.hunters or {}) do
			local k = "t" .. U.squash(who)
			if not f[k] then f[k] = true push(("%s is on %s."):format(short(who), w)) end
		end
	elseif st == "open" then
		if f.t then push(("Your note is free again: %s."):format(w)) end
		f.t, f.f, f.h = nil, nil, nil
	elseif st == "taken" then
		f.h = nil
		local who = U.squash(v.taker)
		local new = f.t ~= who and v.kind ~= "k"
		if new then f.t, f.f = who, nil end
		if thing and v.have >= v.n and not f.f then f.f = true push((v1(v) and "%s has %s for you." or "%s has all %s for you."):format(b, w))
		elseif new then
			local n, from = U.pay.early(v)
			push(("%s took it on: %s."):format(b, w) .. (n and (" You already have %d from %s. Tell %s, or take the note down."):format(n, short(from), b) or ""))
		end
	elseif st == "handed" and not f.h then
		local knew = f.f
		f.h, f.f, f.t = true, true, U.squash(v.taker)
		if v.done == "m" then push(("%s sent you %s. A letter can take an hour."):format(b, w))
		elseif v.done == "b" then push(("%s put %s in the guild bank. Now an officer can pay."):format(b, w))
		elseif v.kind == "k" then push(("%s won %s. Have a look at your note."):format(b, w))
		elseif v.kind == "h" then push(("%s says it is done: %s. Have a look at your note."):format(b, w))
		elseif not knew then push((v1(v) and "%s has %s for you. Meet and trade." or "%s has all %s for you. Meet and trade."):format(b, w)) end
	elseif st == "due" and not v.bank and old(e) and not f.d then f.d = true push(("%s has waited three days for %s. Time to settle it."):format(b, S.money(v.pay)))
	elseif st == "paid" and v.how == "b" and not f.p then f.p = true push(("The guild bank paid %s for %s."):format(b, w))
	elseif st == "down" and not f.x then
		f.x = true
		local verdict, by = B.seal(v.id)
		if verdict == "d" then if not U.isMe(by) then push(("%s took your note down: %s."):format(short(by), w)) end
		elseif e.state ~= "x" and e.state ~= "a" and not v.taker then push(("Your note came down, its days are over: %s."):format(w)) end
	end
end
local function taker(v, e, f, own)
	local a, st, w = short(v.who), v.state, what(v)
	if st == "down" then
		local verdict, by = B.seal(v.id)
		if f.on and own and own.state ~= "b" then push(("%s took a note down that you were on: %s."):format(verdict == "d" and short(by) or a, w)) end
		f.on, f.hi, f.a = nil, nil, nil
	elseif v.me then
		f.on = true
		if st == "asked" then if U.people.on(v.who) == false then f.a = true end
		elseif st == "taken" or st == "open" then
			if f.hi and e.state == "r" then push(((v.kind == "h" or v.kind == "k") and "%s says it isn't done yet: %s." or "%s says nothing came yet: %s."):format(a, w))
			elseif f.a then push(("%s has heard of it now. It is yours: %s."):format(a, w)) end
			f.hi, f.a = nil, nil
		elseif st == "handed" then
			f.hi = true
			if v.done == "m" and not v.bank and own and old(own) and not f.l then f.l = true push(("Your letter to %s went out three days ago, with no word back. A friendly whisper may help."):format(a)) end
		elseif st == "due" then
			local first = not f.y
			f.y = true
			if old(e) and not f.d then f.d = true push(v.bank and ("The guild bank has owed you %s for three days."):format(S.money(v.pay)) or ("%s has owed you %s for three days. A friendly whisper may help."):format(a, S.money(v.pay)))
			elseif first then push(v.bank and ("%s said yes. Now an officer can pay you %s."):format(a, S.money(v.pay)) or ("%s said yes. %s comes in a trade or a letter."):format(a, S.money(v.pay))) end
		elseif st == "paid" then
			local note = v.note and not f.w and v.note
			if note then f.w = true end
			if not f.p then
				f.p = true
				local t = v.how == "n" and ("%s said yes, and thanks you"):format(a) or v.how == "b" and ("An officer says the guild bank paid you %s"):format(S.money(v.pay)) or ("%s says you got your %s"):format(a, S.money(v.pay))
				push(t .. (note and (v.how == "b" and ". %s wrote: %s" or ", and wrote: %s"):format(v.how == "b" and a or note, note) or "."))
			elseif note then push(("%s wrote you a note: %s"):format(a, note)) end
		end
	elseif f.on then
		if v.taker and not U.isMe(v.taker) then push(v.kind == "k" and ("%s won %s. Yours is over."):format(short(v.taker), w) or ("%s was a moment faster: %s for %s."):format(short(v.taker), w, a)
				.. (own and own.state == "h" and own.how == "m" and (" Your letter still counts. Ask %s to pay you, or to send it back."):format(a) or ""))
		elseif st == "open" and own and own.state ~= "b" then push(("Three quiet days, and it is free again: %s for %s."):format(w, a)) end
		f.on, f.hi, f.a, f.all, f.won = nil, nil, nil, nil, nil
	end
end
local function officer(v, e, f)
	if v.state == "waits" then
		if not f.o then f.o = true push(("%s asks the guild bank for %s: %s."):format(short(v.who), S.money(v.pay), what(v))) end
	elseif not v.me and v.taker and (v.state == "due" or v.state == "handed" and (v.kind == "b" or v.kind == "m")) then
		local b = short(v.taker)
		if v.state == "due" and old(e) then if not f.od then f.od, f.oo = true, true push(("The guild bank has owed %s %s for three days."):format(b, S.money(v.pay))) end
		elseif not f.oo then f.oo = true push(("The guild bank owes %s %s for %s."):format(b, S.money(v.pay), what(v))) end
	end
end
local COUNT = { "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Ten", "Eleven", "Twelve" }
local saidAt = -99
function flush()                     -- in a fight it waits for the end of it
	if not out[1] or InCombatLockdown() or NR.opt("quiet") then return end
	if #out > 2 then NR.say(("%s things happened on the guild's board. Have a look."):format(COUNT[#out] or #out))
	else for _, t in ipairs(out) do NR.say(t) end end
	out, saidAt = {}, GetTime()
end
local blank = {}                     -- [id] = how often its item still had no name: the game sends those a moment later
local function scan()
	if not B.there() then return end
	local own = U.own()
	own.told = type(own.told) == "table" and own.told or {}
	local pays, again = U.people.mayPay(), false
	for _, id in ipairs(B.ids()) do
		local e, mine = B.errand(id), B.mine(id)
		local me = U.isMe(e.who)
		if e.kind ~= "o" and (me or mine or own.told[id] or pays and e.from == "g") then
			local v, f = B.view(id), own.told[id]
			if type(f) ~= "table" then f = {} end
			local item = v and v.kind ~= "k" and T.item(v)
			if item and not T.name(item) and (blank[id] or 0) < 3 then blank[id], again = (blank[id] or 0) + 1, true
			elseif v then
				if me then asker(v, e, f) else taker(v, e, f, mine) if pays and v.bank then officer(v, e, f) end end
				own.told[id] = next(f) and f or nil
			end
		end
	end
	flush()
	return again
end
local changed, first, looking = 0, nil, false
local function look()
	looking = false
	local t = GetTime()
	if t - changed < K.CALM and t - first < K.LONGEST or t - saidAt < K.APART then looking = true return later(2, look, "news") end
	if InCombatLockdown() or NR.opt("quiet") then return end      -- (after the fight, or once Quiet is over: nothing is lost, the board keeps it)
	first = nil
	if scan() then news() end
end
function news()
	changed = GetTime()
	first = first or changed
	if not looking then looking = true later(K.CALM, look, "news") end
end
NR.on("PLAYER_REGEN_ENABLED", function() if first or out[1] then later(3, function() flush() if first then news() end end, "after a fight") end end)
function K.won(id)                   -- Hunt.lua: the game saw it
	local v = B.view(id)
	if not v then return end
	if not NR.opt("quiet") then push(("%s is down. Tell %s."):format(T.title(v), short(v.who))) later(0.5, flush, "hunt") end
	readSoon()
end
function U.shelf.news(t)             -- a new trophy: told with the rest of the news
	local name = t and (t.name or t[4])      -- (Shelf.lua keeps them as { key, n, of, name, line })
	if name then push(("The guild earned a trophy: %s. It stands over the fire on the Guild page."):format((name:gsub("^%u", string.lower)))) news() end
end
readSoon(1)
saidAt = GetTime() - K.APART + 8      -- (just loaded: the others may still be telling us what we missed)
news()
