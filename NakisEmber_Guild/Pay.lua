-- Pay.lua: the game's own trade, mail and guild bank windows: what stands in them, what we may fill in, and what really happened.
--
-- No press of ours ever moves gold. We point, we put goods in when the player presses our button, we fill in a letter, and the
-- player presses Trade, Send or Withdraw in the game's own window.
-- A window that closes proves nothing: an errand moves on when the game said so AND the purse agrees. Else we ask, in one line.
-- Never here: a write to a field of the game's windows, SetScript on them, or any touch of the trade's gold box. It would break Send and Trade.
--
-- Kept in U.own().plan[id]: how "t"/"m", words (their note for the letter), pays (I pay for the guild bank), out (I took that gold out),
--   goods, gold (how much of it went from hand to hand already, as this player saw it), by (how the gold went), back, again, sum, to
local NR = _G.EmbertraceGuildHost
if not NR then return end
local U = NR.guild
local B, S, T, M = U.board, U.say, U.things, U.people
local P = {}
U.pay = P
local floor, min, max = math.floor, math.min, math.max
local function later(secs, fn, name) C_Timer.After(secs, NR.timed(fn, "Pay.lua " .. name)) end
local function ask(f, ...) if f then return f(...) end end                         -- a call this client may not have
local function num(v) return not U.dark(v) and type(v) == "number" and v or 0 end
local function money() return num(ask(GetMoney)) end
local function up(f) return f and f.IsShown and f:IsShown() and true or false end
local function read(box) local s = box and box.GetText and box:GetText() return not U.dark(s) and s or "" end
local function short(n) return M.short(n) end
local function it(n) return n == 1 and "it" or "them" end
local function pile(most, f, idAt, nAt)                                            -- what lies in a window: { [item] = how many }, slots used
	local t, used = {}, 0
	for i = 1, most do
		local r = { ask(f, i) }
		local id = num(r[idAt])
		if id > 0 then used, t[id] = used + 1, (t[id] or 0) + max(1, num(r[nAt])) end
	end
	return t, used
end

-- ---------------------------------------------------------------- what was chosen, and telling whoever shows the slip
local NONE = {}
local function plans() local o = U.own() if type(o.plan) ~= "table" then o.plan = {} end return o.plan end
local function plan(id) local p = plans()[id] return type(p) == "table" and p or NONE end
local function mem(id) local all = plans() if type(all[id]) ~= "table" then all[id] = {} end return all[id] end
local watch, coming = {}, false
function P.onSlip(fn) watch[#watch + 1] = fn end
local function changed()                                                           -- many things change at once: told once, a moment later
	if coming then return end
	coming = true
	later(0.05, function()
		coming = false
		if not U.page and P.slip() then U.open() end                              -- the paper beside the window is drawn by the page's folder
		for _, fn in ipairs(watch) do fn() end
	end, "slip")
end
function P.plan(id, how, words)
	if not id then return false end
	local p, v = mem(id), B.view(id)
	p.how, p.whom = how, v and v.taker or nil
	if words then P.words(id, words) end
	changed()
	return true
end
function P.words(id, text)                                                         -- the player's own note for the letter
	if text then text = B.clean(text, B.NOTE) mem(id).words = text ~= "" and text or nil changed() end
	return plan(id).words
end
function P.early(v)                                                                -- how many lie in the asker's bags already, and from whom: a letter that was here before the word that somebody took the note
	local p = plan(v.id)
	if p.early and num(p.came) > 0 and not M.same(p.early, v.taker) then return p.came, p.early end
end
local trade, mail, bank                                                            -- the windows, while they are open
local asks, after, note, held = {}, nil, nil, false                                -- questions; "it went through"; one line about what went wrong

-- ---------------------------------------------------------------- one errand, as a window sees it: what still has to change hands, and which way
-- pay: this player hands over the gold (they asked, or they pay for the guild bank). Else they hand over goods and get the gold.
local ON = { taken = true, asked = true, handed = true, due = true }
local function refused(v)                                                          -- "Nothing came", said the asker: what we sent counts for nothing, so it can go out once more. Once for each time they say it
	local p = v.me and v.state == "taken" and v.done == "m" and plans()[v.id]
	local at = type(p) == "table" and B.errand(v.id).stamp
	if at and p.none ~= at then p.none, p.again, p.goods = at, true, nil end
end
local function deal(v, officer, box)                                               -- box: looking into the mailbox, where what was sent still counts
	local p, st, item = plan(v.id), v.state, T.item(v)
	if p.from and v.taker and U.squash(p.from) ~= U.squash(v.taker) then p.goods, p.gold, p.from = nil, nil, nil end
	if p.whom and v.taker and U.squash(p.whom) ~= U.squash(v.taker) then p.how, p.words, p.whom = nil, nil, nil end      -- somebody else has it now: what the last one brought is another story
	refused(v)
	local late = st == "paid" and v.me and not v.got
	if not (ON[st] or late) or not v.taker or officer and not (st == "due" or st == "handed" and item) or not (officer or v.me or v.mine) then return nil end
	local d = { id = v.id, v = v, officer = officer, pay = (officer or v.mine) and true or false, item = item, goods = 0, gold = max(0, v.pay - num(p.gold)), late = late }
	d.other = d.pay and v.taker or v.who
	if item and not officer and not late and st ~= "due" and v.done ~= "b" and (v.done ~= "m" or p.again or box or st == "taken") then d.goods = max(0, v.n - num(p.goods)) end
	if officer and not p.out then d.shy = true end                                 -- the guild bank pays, never their own purse: out of it first
	if v.bank and not officer then
		if d.goods > 0 or v.mine then d.shy = not p.how if not (v.mine and p.how) then d.gold = 0 end else d.anybody = true end      -- (any officer may bring the pay)
	end
	if d.goods == 0 and d.gold == 0 then return nil end
	if d.goods > 0 then
		d.have = NR.itemCount(item)
		d.ready = st == "handed" or (d.pay and (v.have >= v.n or num(p.goods) > 0) or not d.pay and d.have >= d.goods)
	else d.ready = item ~= nil or st ~= "taken" and st ~= "asked" end
	return d
end
local function deals()
	local out, seen = {}, {}
	local function add(id, officer)
		local v = not seen[id] and B.view(id)
		local d = v and deal(v, officer)
		if d then seen[id] = true out[#out + 1] = d end
	end
	for id, p in pairs(plans()) do if type(p) == "table" and p.pays then add(id, true) end end
	for _, id in ipairs(B.list("took")) do add(id) end
	for _, id in ipairs(B.list("asked")) do add(id) end
	return out
end
local function sure(got, want)                                                     -- true: that is them. false: only a first name, and two have it. nil: somebody else
	local s = M.same(got, want)
	if s == "yes" then return true end
	if s == "maybe" then return M.short(want) ~= want end
end
local function title(v) return v.name or v.title end
local function things(d, n) return ("%d %s"):format(n or d.goods, T.need(d.v)) end

-- ---------------------------------------------------------------- it changed hands: what our own note says now
local function question(q) local v = B.view(q.id) q.taker = v and v.taker asks[#asks + 1] = q changed() end
local function over(q) local v = B.view(q.id) return not v or v.state == "down" or v.taker ~= q.taker or v.state == "paid" and v.mine end      -- (answered some other way meanwhile)
local function settled(d, how)                                                     -- the asker: this one is paid
	local ok = B.paid(d.id, how)
	local p = plan(d.id)
	if ok and p.words and not B.note(d.id) then B.thank(d.id, p.words) end
	return ok
end
local tidySoon, look
local function moved(d, goods, gold, how)
	tidySoon()
	if goods + gold <= 0 then return end
	local v, id, p = d.v, d.id, mem(d.id)
	p.goods, p.gold, p.from = num(p.goods) + goods, num(p.gold) + gold, v.taker
	if gold > 0 then p.by = how end
	local all, full, who = goods >= d.goods, gold >= d.gold, short(d.other)
	local function check(text, sub, as) question({ id = id, title = "Is it done?", name = title(v), text = text, sub = sub, yes = "Yes, it is", no = "Not yet", go = function() settled(d, as) end }) end
	if d.officer then if full then B.officer(id, "p") end
	elseif d.pay then
		if not all then if gold > 0 and full then check("You gave " .. S.money(gold), ("%s still owes you %s."):format(who, things(d, d.goods - goods)), how) end
		elseif d.gold > 0 and full or d.gold == 0 and not v.bank then
			if d.goods == 0 and not d.ready then check("You gave " .. S.money(gold), ("Is %s done helping you?"):format(who), how) else settled(d, how) end
		else
			if d.goods > 0 then B.agree(id) end
			if gold > 0 then check("You gave " .. S.money(gold), ("It should be %s. Is it settled anyway?"):format(S.money(d.gold)), "s") end
		end
	elseif all and d.goods > 0 then B.handIn(id, how) end
end
-- A moment after any change on the board: what the plans still hold, and the pay we saw arrive before the asker's game said "paid".
local tidying = false
local function tidy()
	tidying = false
	local all = {}
	for id, p in pairs(plans()) do all[id] = p end
	for id, p in pairs(all) do
		local v = type(p) == "table" and B.view(id)
		if v then refused(v) end
		if v and v.mine and p.early and v.state == "handed" and sure(p.early, v.taker) == true then      -- their letter was here before the word that they took it
			local d, n = deal(v, nil, true), num(p.came)
			p.early, p.came = nil, nil
			if d then moved(d, n, 0, "m") v = B.view(id) end
		end
		local st, gold = v and v.state, v and not (p.from and v.taker and U.squash(p.from) ~= U.squash(v.taker)) and num(p.gold) or 0      -- (what the last taker got pays nobody else)
		if type(p) == "table" and p.pays and p.out and num(p.gold) == 0 and (not v or st == "paid" or st == "down") then p.back = true      -- somebody else was faster: that gold belongs to the guild bank
		elseif not v or st == "down" then plans()[id] = nil
		elseif st == "paid" then
			if v.me and not v.got and v.pay > 0 then if gold >= v.pay then plans()[id] = nil B.gotPaid(id) end else plans()[id] = nil end
		elseif v.me and not v.bank and v.pay > 0 and gold >= v.pay and (st == "due" or st == "handed" and T.item(v) and num(p.goods) >= v.n) then if not v.got then B.gotPaid(id) end      -- the asker's game may have missed it
		elseif v.mine and st == "due" and v.pay > 0 and gold >= v.pay then settled({ id = id }, p.by or "t") end
	end
	if trade and not trade.closed then trade.deals = P.between(trade) end
	if mail and mail.box and mail.box[1] and not mail.wait then look(mail) end     -- (what lies there may be for somebody else now)
	changed()
end
function tidySoon() if not tidying then tidying = true later(0.3, tidy, "plans") end end
B.onChange(function() if trade or mail or bank or next(plans()) then tidySoon() end end)

-- ---------------------------------------------------------------- goods: from the bags into a window, one move, then wait for its answer
-- `left` is always counted from the window, never from our own sum. -> how many; 0 "wait, then again"; nil and why
local function putOne(item, left, drop)
	local C = C_Container
	if not (C and C.GetContainerNumSlots and C.GetContainerItemInfo and C.PickupContainerItem and CursorHasItem and ClearCursor) then return nil, "refused" end
	if CursorHasItem() then return nil, "hand" end                                 -- something of the player's own: leave it
	local best, bb, bs, small, sb, ss, locked, fb, fs, bound
	for b = 0, NUM_BAG_SLOTS or 4 do for s = 1, num(C.GetContainerNumSlots(b)) do
		local i = C.GetContainerItemInfo(b, s)
		if not i then fb, fs = fb or b, fs or s
		elseif i.itemID == item then
			local n = num(i.stackCount)
			if i.isLocked then locked = true
			elseif i.isBound then bound = true
			elseif n <= left and n > (best or 0) then best, bb, bs = n, b, s
			elseif n > left and n < (small or 1e9) then small, sb, ss = n, b, s end
		end
	end end
	if best then
		C.PickupContainerItem(bb, bs)
		if not CursorHasItem() then return nil, "refused" end
		drop()
		if CursorHasItem() then ClearCursor() return nil, "refused" end
		return best
	elseif small then                                                              -- a part of a stack goes to a free place in the bags first
		if not fb then return nil, "bags" end
		ask(C.SplitContainerItem, sb, ss, left)
		if not CursorHasItem() then return nil, "refused" end
		C.PickupContainerItem(fb, fs)
		if CursorHasItem() then ClearCursor() end
		return 0
	end
	if locked then return 0 end
	return nil, bound and "bound" or "none"
end
local STUCK = { hand = "You hold something in your hand. Put it down first.", bags = "Free one place in your bags, so I can split a stack.", bound = "Those are bound to you. They can't go.",
	none = "I can't find them in your bags.", refused = "The game wants your own hand for this. Drag them in yourself.", slow = "That took too long. Press again, or drag them in yourself." }
local drive, oneEach, byHand = nil, false, false
local WAY = {}                                                                     -- per window: open(), left(want), spot(), put(spot)
local function stop(why)
	drive = nil
	if why then note = STUCK[why] if why == "refused" then byHand = true end end
	changed()
end
local function go(click, bags)
	local g = drive
	if not g then return end
	local w = WAY[g.kind]
	if not w.open() then return stop() end
	if g.bags and not bags and not click then return end                           -- a split stack: only the bags can say it is there
	g.bags = nil
	for _, want in ipairs(g) do
		local left = w.left(want)
		if want.below and left > want.below then return end                        -- the window hasn't answered yet
		if left > 0 then
			if g.hold then return stop() end                                       -- (one stack for each press: the last one is in)
			local at, wait = w.spot()
			if not at then if wait then return end return stop() end
			local n, why = putOne(want.item, left, function() w.put(at) end)
			if not n then
				if why == "refused" and not click then oneEach = true return stop() end
				return stop(why)
			end
			g.turn = (g.turn or 0) + 1
			want.below, g.bags, g.hold = n > 0 and left - n or nil, n == 0, oneEach
			local turn = g.turn
			if turn > 60 then return stop("slow") end
			later(2.5, function() if drive == g and g.turn == turn then stop("slow") end end, "goods")
			return changed()
		end
	end
	stop()
end
local function put(kind, list) if drive or byHand or not list[1] then return end note = nil list.kind = kind drive = list go(true) end

-- ---------------------------------------------------------------- trade
local function window()
	local w = {}
	w.gave, w.full = pile(6, GetTradePlayerItemInfo, 8, 3)                         -- the item's number is 8th for ours and 7th for theirs
	w.got, w.theirs = pile(6, GetTradeTargetItemInfo, 7, 3)
	w.out, w.inn = num(ask(GetPlayerTradeMoney)), num(ask(GetTargetTradeMoney))
	return w
end
local function between(t)                                                          -- everything these two have open, what is ready in front
	local out = {}
	for _, d in ipairs(deals()) do
		local ok = sure(t.with, d.other)
		if d.anybody then d.shy, ok = M.mayPay(t.with) ~= true, true end
		if ok ~= nil and not d.late and not (d.officer and d.v.me) then d.loose = not ok out[#out + 1] = d end
	end
	-- the same order on both sides: what is ready, then the oldest note
	local function order() table.sort(out, function(a, b) local x, y = a.ready and not a.shy, b.ready and not b.shy if x ~= y then return x end return a.id < b.id end) end
	order()
	local left = {}                                                                -- two errands for the same thing: what is there is there once
	for _, d in ipairs(out) do if d.goods > 0 then
		local k = d.item .. tostring(d.pay)
		left[k] = left[k] or d.pay and d.v.have or d.have
		if d.ready and d.v.state ~= "handed" and left[k] < d.goods then d.ready = false end
		if d.ready then left[k] = left[k] - d.goods end
	end end
	order()
	return out
end
P.between = between
local function active(t, w)                                                        -- what this trade is about, the gold I owe, the gold they owe
	local on, sum, took, seen = {}, { [true] = 0, [false] = 0 }, {}, {}
	local function add(d)
		on[#on + 1], seen[d], sum[d.pay] = d, true, sum[d.pay] + d.gold
		if d.goods > 0 then local k = d.item .. tostring(d.pay) took[k] = (took[k] or 0) + d.goods end
	end
	for _, d in ipairs(t.deals) do if d.ready and not d.shy then add(d) end end
	for pass = 1, 2 do                                                             -- what wasn't ready, but lies there all the same: first the ones it is enough for
		for _, d in ipairs(t.deals) do if not seen[d] then
			if d.goods > 0 then
				local has = ((d.pay and w.got or w.gave)[d.item] or 0) - (took[d.item .. tostring(d.pay)] or 0)
				if has >= (pass == 1 and d.goods or 1) then add(d) end
			elseif (d.pay and w.out or w.inn) >= sum[d.pay] + d.gold then add(d) end
		end end
	end
	return on, sum[true], sum[false]
end
local function picture(t)                                                          -- the slots may read empty at the end: what counts is what was there at a press of Trade
	local w = window()
	w.on, w.sumOut, w.sumIn = active(t, w)
	w.purse, w.have = money(), {}
	for _, l in ipairs({ w.gave, w.got }) do for id in pairs(l) do w.have[id] = NR.itemCount(id) end end
	return w
end
local function proof(w)                                                            -- what purse and bags say: true, false, or nil when they have nothing to say
	local want, goods = w.inn - w.out, nil
	for id, n in pairs(w.have) do
		local d = (w.got[id] or 0) - (w.gave[id] or 0)
		if d ~= 0 then goods = goods ~= false and NR.itemCount(id) - n == d end
	end
	if want == 0 then return nil, goods end
	return money() - w.purse == want, goods
end
local function afterTrade(t, w)
	local gold = { [true] = w.out, [false] = w.inn }
	if w.sumOut > 0 and w.sumIn > 0 and w.out - w.inn == w.sumOut - w.sumIn then gold[true], gold[false] = w.sumOut, w.sumIn end      -- they owed each other: one side paid the rest
	local rows, thank, ours, else_ = {}, nil, {}, {}
	for _, d in ipairs(w.on) do ours[d.item or 0] = true end
	for pay, l in pairs({ [true] = w.got, [false] = w.gave }) do for id in pairs(l) do else_[pay] = else_[pay] or not ours[id] end end
	for _, d in ipairs(w.on) do
		local list = d.pay and w.got or w.gave
		local n = min(d.goods, d.item and list[d.item] or 0)
		local c = min(d.gold, gold[d.pay])
		if n == 0 and d.goods > 0 and else_[d.pay] then c = 0 end                  -- something else was bought with it
		if n > 0 then list[d.item] = list[d.item] - n end
		gold[d.pay] = gold[d.pay] - c
		moved(d, n, c, "t")
		local who = short(d.pay and d.other or t.with)
		if n > 0 then rows[#rows + 1] = { mark = "done", text = things(d, n), sub = (d.pay and "%s brought %s." or "%s has %s now."):format(who, it(n)) } end
		if n > 0 and n < d.goods then rows[#rows + 1] = { mark = "next", text = things(d, d.goods - n), sub = "Still to come. Trade once more." }
		elseif c >= d.gold and c > 0 then rows[#rows + 1] = { mark = "done", text = "", copper = c, sub = d.pay and who .. " has it." or "It is in your purse. Well done!" }
			if d.pay and not d.officer and B.state(d.id) == "paid" and not B.note(d.id) then thank = d.id end
		elseif n > 0 and d.gold > 0 then rows[#rows + 1] = { mark = "next", text = "", copper = d.gold - c, sub = d.pay and "You still owe that." or who .. " still owes you that." } end
	end
	if #rows > 0 then
		after = { id = thank or w.on[1].id, kind = "trade", title = "That went through", name = #w.on == 1 and title(w.on[1].v) or #w.on .. " errands", rows = { rows[1], rows[2], rows[3], rows[4] },
			buttons = thank and { { ("Write %s a note"):format(short(w.on[1].v.taker)), "note", true }, { "Close", "close" } } or { { "Close", "close" } } }
		local mine = after
		later(thank and 30 or 10, function() if after == mine then after = nil changed() end end, "done")
	end
	changed()
end
local listen
local function settle(t, word)                                                     -- true "Trade complete.", false "Trade canceled.", nil: no word came
	if t.over then return end
	t.over, t.closed = true, true
	if trade == t then trade = nil end
	if drive and drive.kind == "trade" then drive = nil end
	local w = t.pic or t.last
	if not t.pic then word = word and nil end                                      -- (nobody was seen pressing Trade: only the purse and the bags can say it)
	local tries = 0
	local function weigh()                                                         -- the purse is told a little later than the word
		tries = tries + 1
		local gold, goods = proof(w)
		local loose = false
		for _, d in ipairs(w.on) do loose = loose or d.loose end
		if gold == false and tries < 3 or word == nil and goods == false and tries < 3 then return later(1, weigh, "trade") end
		if word and gold ~= false or word == nil and gold ~= false and goods ~= false and (gold or goods) then if not loose then afterTrade(t, w) return listen() end
		elseif not (word or gold or goods) then return listen() end
		question({ id = w.on[1].id, title = "Did that go through?", name = title(w.on[1].v), text = "The trade with " .. (loose and t.with or short(t.with)), sub = "I couldn't tell for sure.", yes = "Yes, it did", no = "No", go = function() afterTrade(t, w) end })
		listen()
	end
	if w and w.on[1] and word ~= false then later(1, weigh, "trade") else listen() end
	changed()
end
WAY.trade = { open = function() return trade ~= nil and not trade.closed end,
	left = function(want) return want.n - (pile(6, GetTradePlayerItemInfo, 8, 3)[want.item] or 0) end,
	spot = function() for i = 1, 6 do if not ask(GetTradePlayerItemInfo, i) then return i end end end,
	put = function(i) ask(ClickTradeButton, i) end }

local function finish(o, rows)                                                     -- one thing to do now, the others after it; the slip has room for four lines
	local now, bad, open = false, false, false
	for _, r in ipairs(rows) do
		if r.mark == "now" then if now or bad then r.mark = "next" end now = true end
		bad, open = bad or r.mark == "bad", open or r.mark ~= "done"
	end
	while #rows > 4 do                                                             -- what is done or comes later gives way
		local cut
		for i = 1, #rows - 1 do if rows[i].mark == "done" then cut = i break end end
		table.remove(rows, cut or #rows - 1)
	end
	o.rows = rows
	return bad, open
end
local function tradeSlip()
	local t = trade
	if not t or t.closed or not t.with then return nil end
	local w, who = window(), short(t.with)
	local on, out, inn = active(t, w)
	local o = { kind = "trade", title = "Trade with " .. who, buttons = {}, foot = note }
	if not on[1] then                                                              -- nothing is ready between the two: say how far it is, and no more
		local d = t.deals[1]
		if not d or d.shy or d.goods == 0 then return nil end
		o.id, o.name = d.id, title(d.v)
		o.rows = { { mark = "next", text = things(d), sub = d.pay and ("%s has %d so far."):format(who, d.v.have) or ("You have %d so far."):format(d.have) } }
		o.foot = "No hurry. Trade when they are all there."
		return o
	end
	o.id, o.name = on[1].id, #on == 1 and title(on[1].v) or #on .. " errands in one trade"
	local rows, lots, at, some, waits = {}, {}, {}, false, false
	for _, d in ipairs(on) do if d.goods > 0 then
		local k = d.item .. tostring(d.pay)
		if not at[k] then at[k] = { d = d, n = 0, item = d.item } lots[#lots + 1] = at[k] end
		at[k].n = at[k].n + d.goods
	end end
	local give = {}
	for _, l in ipairs(lots) do
		local d, n = l.d, l.n
		local has = (d.pay and w.got or w.gave)[l.item] or 0
		local r = { text = things(d, n), item = l.item }
		if has == n then r.mark, r.sub = "done", (d.pay and who or "You") .. " put " .. it(n) .. " in."
		elseif has > n then r.mark, r.sub = "bad", ("It should be %d. This is %d."):format(n, has)
		elseif has > 0 and (d.pay and w.theirs or w.full) >= 6 then some, r.mark, r.sub = true, "done", ("%d of %d for now. The rest in the next trade."):format(has, n)
		elseif has > 0 and not (drive or oneEach and not d.pay) then r.mark, r.sub = "bad", ("It should be %d. This is %d."):format(n, has)
		elseif d.pay then r.mark, r.sub = "now", who .. " puts " .. it(n) .. " in."
		elseif NR.itemCount(l.item) < n then r.mark, r.sub = "bad", ("You have %d with you."):format(NR.itemCount(l.item))
		else r.mark, r.sub = "now", has > 0 and ("%d of %d are in."):format(has, n) or byHand and "Drag " .. it(n) .. " in." or "Put " .. it(n) .. " in." end
		if not d.pay and has < n and NR.itemCount(l.item) >= n then give[#give + 1] = { item = l.item, n = n } end
		rows[#rows + 1], waits = r, waits or r.mark ~= "done"
	end
	local net, mine, post = math.abs(out - inn), out > inn, false
	for _, d in ipairs(on) do post = post or d.pay and not d.officer and d.v.state == "handed" and d.v.done == "m" end
	if out + inn > 0 then
		local typed = mine and w.out - w.inn or w.inn - w.out
		local r = { text = "", copper = net > 0 and net or out }
		if net == 0 then r.mark, r.sub = w.out + w.inn == 0 and "done" or "bad", "You owe each other the same. No gold needed."
		elseif typed == net then r.mark, r.sub = "done", (mine and "You" or who) .. " put it in."
		elseif typed ~= 0 then r.mark, r.sub = "bad", typed < 0 and (mine and ("%s put gold in. But you owe %s."):format(who, S.money(net)) or ("You put gold in. But %s owes you %s."):format(who, S.money(net))) or ("%s put in %s. It should be %s."):format(mine and "You" or who, S.money(typed), S.money(net))
		elseif some then r.mark, r.text, r.sub = "next", mine and "Put in" or "", mine and "With the last trade." or who .. " pays with the last trade."
		elseif mine and money() < net then r.mark, r.text, r.sub = "bad", "Put in", ("You have %s with you."):format(S.money(money()))
		elseif mine and post then r.mark, r.text, r.sub = "next", "Put in", "Their letter isn't here yet. It is safer to wait."
		elseif mine then r.mark, r.text, r.sub = "now", "Put in", out > 0 and inn > 0 and "You owe each other. This evens it out." or waits and "Then it is your turn." or "Your turn. Then press Trade."
		else r.mark, r.sub = "now", who .. " puts it in." end
		rows[#rows + 1] = r
	end
	local last = rows[#rows]
	local bad, open = finish(o, rows)
	if not (bad or open) and t.a ~= 1 then last.sub = last.sub .. " Press Trade." end
	if bad then o.foot = o.foot or "Look again before you press Trade."
	elseif t.a == 1 then o.foot = o.foot or ("Now %s presses Trade."):format(who)
	elseif t.b == 1 then o.foot = o.foot or who .. " has pressed Trade already." end
	if give[1] and not byHand and not drive and w.full < 6 then o.buttons[1] = { oneEach and "Put in the next stack" or #give == 1 and give[1].n == 1 and "Put it in" or "Put them in", "goods", true } end
	t.give = give
	return o
end

-- ---------------------------------------------------------------- letters
local MOST = ATTACHMENTS_MAX_SEND or 12
local function tag(id) return id:sub(3) end                                        -- six letters: which errand it is. It stands in the subject, because looking at the words marks a letter as read
local function noFill() return num((NakisRoadSettings or NONE).guildHandGold) end  -- the game once refused a letter we had filled in: 1 leaves the gold to the player, 2 all of it
local function letters()                                                           -- the ones to write, as this player chose. Who owes and hasn't chosen is asked too
	local out = {}
	for _, d in ipairs(deals()) do
		local p, st = plan(d.id), d.v.state
		local want = d.officer and not d.v.me and (p.out or p.how == "m") or not d.officer and d.pay and d.gold > 0 and (p.how == "m" or not p.how and st == "due" and not d.v.bank) and (d.ready or d.v.done == "m")
			or not d.pay and d.goods > 0 and p.how == "m"
		if want and not mail.skip[d.id] then
			if d.pay then d.owed, d.goods = not d.officer and d.item and st == "handed" and d.v.done == "m" and d.v.n or d.goods, 0 else d.gold = 0 end
			out[#out + 1] = d
		end
	end
	return out
end
local function written()                                                           -- what stands in the game's letter just now
	local g = SendMailMoney or NONE
	local function n(b) return tonumber(read(b)) or 0 end
	local l = { to = read(SendMailNameEditBox), subject = read(SendMailSubjectEditBox), gold = n(g.gold) * 10000 + n(g.silver) * 100 + n(g.copper), body = read(SendMailBodyEditBox) }
	l.items, l.full = pile(MOST, GetSendMailItem, 2, 4)
	l.tag = l.subject:match("^%[(%w+)%]")
	return l
end
local function body(d)
	local v, p = d.v, plan(d.id)
	if p.words then return p.words end
	if d.goods > 0 then return ("Here you go, %s: %s. You asked for %s on the guild's board."):format(short(d.other), things(d), it(d.goods)) end
	if d.officer then return ("This is from the guild bank, for %s. Thank you!"):format(d.item and v.title or "your help") end
	return (d.item and "Thank you for the " .. v.title .. "." or v.kind == "k" and "Thank you for the hunt." or "Thank you for your help.") .. " Here is your pay."
end
local function fill(d)                                                             -- plain boxes, plain words. The subject goes in before the goods do
	local g, free = SendMailMoney or NONE, noFill()
	if free < 2 then
		local function set(b, s) if b and b.SetText and read(b) ~= s then b:SetText(s) end end
		set(SendMailNameEditBox, d.other)
		set(SendMailSubjectEditBox, ("[%s] %s"):format(tag(d.id), B.clean(title(d.v), 40)))
		set(SendMailBodyEditBox, body(d))
		mail.body = read(SendMailBodyEditBox)
		if free < 1 then
			local c = d.gold
			for _, k in ipairs({ { g.gold, floor(c / 10000) }, { g.silver, floor(c / 100) % 100 }, { g.copper, c % 100 } }) do set(k[1], k[2] > 0 and tostring(k[2]) or "") end
		end
		ask(SendMailNameEditBox and SendMailNameEditBox.ClearFocus, SendMailNameEditBox)
	end
	mail.filled = d.id
	if d.goods > 0 then put("mail", { { item = d.item, n = d.goods } }) end
end
WAY.mail = { open = function() return mail ~= nil and up(SendMailFrame) end,
	left = function(want) return want.n - (pile(MOST, GetSendMailItem, 2, 4)[want.item] or 0) end,
	spot = function() for i = 1, MOST do if not ask(HasSendMailItem, i) then return i end end end,
	put = function(i) ask(ClickSendMailItemButton, i) end }

-- What came: letters with our tag from the right person. Anybody can type a tag, so the sender and the sum are read from the game.
local function inbox()
	local list, by = {}, {}
	for _, name in ipairs({ "took", "asked" }) do for _, id in ipairs(B.list(name)) do by[tag(id)] = id end end
	for _, id in ipairs(B.ids()) do if not by[tag(id)] and U.isMe(B.errand(id).who) then by[tag(id)] = id end end      -- (what you asked for once: pay that came back, or goods that come after all)
	for i = 1, next(by) and num(ask(GetInboxNumItems)) or 0 do
		local _, _, from, subject, gold, cod, _, count, _, returned = ask(GetInboxHeaderInfo, i)
		local id = type(subject) == "string" and not U.dark(subject) and by[subject:match("^%[(%w+)%]") or ""]
		local v = id and type(from) == "string" and not U.dark(from) and B.view(id)
		if v then
			local ok = sure(from, v.mine and v.taker or v.who)
			if ok == nil and v.me and v.bank and M.mayPay(from) ~= false then ok = true end
			local stray, early = false, nil                                            -- from a guildmate who hasn't this note any more: nothing is written down, it is only said. early: we never heard that they took it, and nobody else did
			if v.mine and (ok == nil or v.state == "down") and M.member(from) ~= false then
				ok, stray, early = nil, true, v.state == "open" and from or nil
				for _, t in ipairs(B.takers(id)) do if sure(from, t.who) == true then early = nil end end
			end
			local l = { id = id, v = v, from = from, at = i, gold = num(gold), cod = num(cod), back = returned and true or false, loose = ok == false, stray = stray, early = early, goods = 0 }
			if count then l.goods = pile(ATTACHMENTS_MAX_RECEIVE or 16, function(s) return GetInboxItem(i, s) end, 2, 4)[T.item(v) or 0] or 0 end
			if (l.back or stray and l.goods > 0 or ok ~= nil and not (v.mine and v.state == "paid")) and (l.gold > 0 or l.goods > 0) then list[#list + 1] = l end
		end
	end
	return list
end
local function arrived(v, goods, gold, early)
	if early then local p = mem(v.id) p.early, p.came = early, goods return changed() end      -- nobody has the note, as far as we know: kept until we hear of them (tidy)
	local d = deal(v, nil, true)
	if d then moved(d, v.mine and goods or 0, v.me and gold or 0, "m") end
	listen()
end
function look(m)                                                                   -- a letter we saw is gone or empty: did the player take it? The purse and the bags know
	local now, sum = inbox(), {}
	for _, l in ipairs(now) do
		if l.back or not l.stray or l.early then
			local s = sum[l.id] or { v = l.v, goods = 0, gold = 0, early = l.early }
			if s.early == l.early then sum[l.id] = s s.goods, s.gold, s.back, s.loose = s.goods + l.goods, s.gold + l.gold, l.back, l.loose end
		else m.was[l.id] = nil end                                                 -- (it lies there still, and only counts for nobody now)
	end
	m.box = now
	local gone, coins, there = {}, 0, true
	for id, w in pairs(m.was) do
		local s = sum[id] or { goods = 0, gold = 0 }
		local g, c = max(0, w.goods - s.goods), max(0, w.gold - s.gold)
		if g + c > 0 then gone[id], coins = { w, g, c }, coins + c end
		if g > 0 then there = there and NR.itemCount(T.item(w.v)) - w.have >= g end
	end
	if next(gone) then
		local known = there and money() - m.purse >= coins
		if not known and not m.late then                                           -- the purse may be told a moment later
			if not m.wait then m.wait = true later(3, function() if m.wait then m.late = true look(m) end end, "inbox") end
			return changed()
		end
		for id, x in pairs(gone) do
			local w, g, c = x[1], x[2], x[3]
			if w.back then local p = mem(id) p.again, p.goods, p.gold = true, nil, nil                 -- it came back, and the player has it again
			elseif known and not w.loose then arrived(w.v, g, c, w.early)
			else question({ id = id, title = "Did it reach you?", name = title(w.v), text = c > 0 and S.money(c) or ("%d %s"):format(g, T.need(w.v)), sub = "The letter is gone, and I couldn't tell.", yes = "Yes, it did", no = "Not yet", go = function() arrived(w.v, g, c, w.early) end }) end
		end
	end
	m.wait, m.late, m.purse, m.was = nil, nil, money(), sum
	for _, s in pairs(sum) do s.have = T.item(s.v) and NR.itemCount(T.item(s.v)) or 0 end
	changed()
end
local NTH = { "first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth" }
local function comeSlip(list)
	local l = list[1]
	local o = { kind = "mail", id = l.id, title = #list == 1 and "A letter from " .. short(l.from) or #list .. " letters for you", name = title(l.v), buttons = {}, foot = note }
	local rows = {}
	for _, x in ipairs(list) do
		local gold = x.v.me and x.gold > 0
		local r = { mark = "now", text = gold and "" or ("%d %s"):format(x.goods, T.need(x.v)), copper = gold and x.gold or nil }
		local which = x.at == 1 and "It is the top letter" or NTH[x.at] and ("It is the %s letter"):format(NTH[x.at]) or "It is letter " .. x.at
		local d = deal(x.v, nil, true)
		if x.back then r.mark, r.text, r.copper, r.sub = "bad", "Your letter came back", nil, which .. (x.v.mine and x.v.state == "paid" and (". %s never got it. Take it out and send it again."):format(short(x.v.taker)) or ". Take everything out again.")
		elseif x.stray and x.cod == 0 then
			local st, to, who = x.v.state, x.v.taker and short(x.v.taker), short(x.from)
			if x.early then r.sub = ("%s took your note while you were away. Take %s out. You can pay once %s is on."):format(who, it(x.goods), who)
			else r.sub = ("%s. Pay %s by hand, or send %s back."):format(st == "down" and "Your note is down" or st == "paid" and to and to .. " brought you some already" or to and to .. " has the note now" or "Your note is up again", who, it(x.goods)) end
		elseif x.cod > 0 then r.mark, r.sub = "bad", ("%s asks for %s. Leave it, and whisper %s."):format(which, S.money(x.cod), short(x.from))
		elseif gold and d and x.gold < d.gold then r.mark, r.sub = "bad", ("It should be %s. This is %s."):format(S.money(d.gold), S.money(x.gold))
		else r.sub = which .. (#list > 1 and ", from " .. short(x.from) or "") .. ". Take " .. (gold and "it" or it(x.goods)) .. " out." end
		rows[#rows + 1] = r
	end
	finish(o, rows)
	return o
end
local function mailSlip()
	local list = mail.box or {}
	local todo = letters()
	if list[1] and (not up(SendMailFrame) or not todo[1]) then return comeSlip(list) end
	local d, f = todo[1], mail.filled and B.view(mail.filled)
	if f and (f.state == "paid" or f.state == "down") and up(SendMailFrame) and written().tag == tag(f.id) then      -- we filled it in, and meanwhile it was settled
		return { kind = "mail", id = f.id, title = "Don't send this one", name = title(f), buttons = {}, rows = { { mark = "bad", text = f.state == "paid" and "It is paid already" or "The note came down", sub = "Empty the letter, or close the mailbox." } } }
	end
	if not d then return nil end
	local who, gold = short(d.other), d.gold > 0
	local o = { kind = "mail", id = d.id, title = "A letter to " .. who, name = title(d.v), buttons = {}, foot = note or #todo > 1 and ("%d more after this one."):format(#todo - 1) or nil }
	local r = { mark = "next", text = gold and "" or things(d), item = not gold and d.item or nil, copper = gold and d.gold or nil }
	local rows = { r }
	if mail.sent then r.mark, r.sub = "now", "On its way. One moment." finish(o, rows) return o end
	local price = num(ask(GetSendMailPrice))
	if gold and money() < d.gold + price then r.mark, r.sub = "bad", ("You have %s with you."):format(S.money(money()))
	elseif not gold and NR.itemCount(d.item) < d.goods then r.mark, r.sub = "bad", ("You have %d with you."):format(NR.itemCount(d.item)) end
	if r.mark == "bad" then o.buttons = { { "Not now", "later" } } finish(o, rows) return o end
	if not up(SendMailFrame) then
		r.sub = gold and (d.owed and d.owed > 0 and "Nothing came yet. It is safer to wait." or "It goes in that letter.") or (d.goods == 1 and "It goes" or "They go") .. " in that letter."
		table.insert(rows, 1, { mark = "now", text = "Press Send Mail below", sub = "I fill in the letter for you there." })
		o.buttons = { { "Not now", "later" } }
		finish(o, rows)
		return o
	end
	local l, free = written(), noFill()
	local ours, named = l.tag == tag(d.id), sure(l.to, d.other) == true
	local has = l.items[d.item or 0] or 0
	if not ours and (l.full > 0 or l.to ~= "" and not named and not l.tag or free < 2 and (l.body ~= "" and l.body ~= mail.body or l.subject ~= "" and not l.subject:find("%[%w+%] "))) then
		r.sub, o.foot = "In the next letter.", "You have started another letter. Send it or empty it first."
	elseif not ours and free < 2 then
		r.mark, r.sub = "now", gold and "It goes in this letter." or (d.goods == 1 and "It goes" or "They go") .. " in this letter."
		o.buttons = { { "Fill in the letter", "fill", true }, { "Not now", "later" } }
	else
		if not named then table.insert(rows, 1, { mark = l.to == "" and "now" or "bad", text = "To " .. d.other, sub = l.to == "" and "Write the name in." or "That is somebody else's name." }) else table.insert(rows, 1, { mark = "done", text = "To " .. d.other, sub = "The name is right." }) end
		if not ours then rows[1].sub, rows[1].mark = ("Subject: [%s]"):format(tag(d.id)), "now" end
		local open = false
		if gold then
			if l.gold == d.gold then r.mark, r.sub = "done", "It is in the letter."
				if SendMailSendMoneyButton and not SendMailSendMoneyButton:GetChecked() then r.mark, r.sub = "bad", "Click Send Money, or they have to pay it." end
			elseif l.gold == 0 then r.mark, r.text, r.sub = "now", "Type in", free > 0 and "Then press Send." or "The gold is still missing."
			else r.mark, r.sub = "bad", ("It should be %s. This is %s."):format(S.money(d.gold), S.money(l.gold)) end
		elseif l.gold > 0 then r.mark, r.sub = "bad", "There is gold in this letter too. Take it out."
		elseif has == d.goods then r.mark, r.sub = "done", (d.goods == 1 and "It is" or "They are") .. " in the letter."
		elseif has > d.goods then r.mark, r.sub = "bad", ("It should be %d. This is %d."):format(d.goods, has)
		elseif has > 0 and l.full >= MOST then r.mark, r.sub = "done", ("%d of %d. The rest in a second letter."):format(has, d.goods)
		else r.mark, r.sub, open = "now", has > 0 and ("%d of %d are in."):format(has, d.goods) or (byHand and "Drag " or "Put ") .. it(d.goods) .. " in.", true end
		if rows[1].mark == "done" and r.mark == "done" then rows[#rows + 1] = { mark = "now", text = "Press Send", sub = price > 0 and ("Sending costs %s."):format(S.money(price)) or "Then it is on its way." } end
		if open and not byHand and not drive then o.buttons[1] = { oneEach and "Put in the next stack" or "Put " .. it(d.goods) .. " in", "goods", true } end
		mail.give = open and { { item = d.item, n = d.goods } } or nil
	end
	finish(o, rows)
	return o
end
local hooked = {}
local function hookMail()                                                          -- a hook can't be taken off again, so each is set once, and only by somebody who stood at a mailbox with an errand
	if not hooksecurefunc then return end
	local function on(f, what) if f and f.HookScript and not hooked[f] then hooked[f] = true for _, w in ipairs(what) do pcall(f.HookScript, f, w, function() if mail then changed() end end) end end end
	local g = SendMailMoney or NONE
	on(SendMailFrame, { "OnShow", "OnHide" }) on(OpenMailFrame, { "OnShow", "OnHide" }) on(SendMailSendMoneyButton, { "OnClick" })
	for _, b in ipairs({ SendMailNameEditBox or NONE, SendMailSubjectEditBox or NONE, SendMailBodyEditBox or NONE, g.gold or NONE, g.silver or NONE, g.copper or NONE }) do on(b, { "OnTextChanged" }) end
	if hooked.send or not (SendMail and SetSendMailMoney) then return end
	hooked.send = true
	local gold = 0
	hooksecurefunc("SetSendMailMoney", function(c) gold = num(c) end)
	hooksecurefunc("SendMail", NR.timed(function(to, subject)                      -- the game empties its boxes before it tells us, so this is the moment to look
		if not mail or mail.sent then return end
		local l = { to = to, gold = gold, items = pile(MOST, GetSendMailItem, 2, 4) }
		local t = type(subject) == "string" and not U.dark(subject) and subject:match("^%[(%w+)%]")
		for _, d in ipairs(letters()) do if t == tag(d.id) and sure(to, d.other) == true then l.d = d end end
		for _, d in ipairs(l.d and NONE or deals()) do                             -- written by hand, without our tag: the right person and the right things, so it is asked
			if not l.d and not d.late and sure(to, d.other) == true and (not d.officer or plan(d.id).out) then
				if d.pay and d.gold > 0 and gold == d.gold then d.owed, d.goods, l.d, l.ask = d.goods, 0, d, true
				elseif not d.pay and d.goods > 0 and l.items[d.item] then d.gold, l.d, l.ask = 0, d, true end
			end
		end
		if l.d then mail.sent = l changed() end
	end, "Pay.lua letter"))
end
local function sent(l)                                                             -- the game said so: it is on its way
	local d = l.d
	local n, c = min(d.goods, l.items[d.item or 0] or 0), min(d.gold, l.gold)
	if mail then mail.sent = nil end
	if l.ask then
		l.ask = nil
		question({ id = d.id, title = "Was that for this errand?", name = title(d.v), text = "The letter to " .. short(d.other), sub = c > 0 and "You sent " .. S.money(c) .. "." or "You sent " .. things(d, n) .. ".", yes = "Yes, it was", no = "No", go = function() sent(l) end })
		return listen()
	end
	if d.pay then d.goods = d.owed or 0 end
	note = nil
	moved(d, n, c, "m")
	local who, more = short(d.other), mail and letters()[1]
	if n + c > 0 then
		local r = { mark = "done", text = c > 0 and "" or things(d, n), copper = c > 0 and c or nil, sub = "On the way to " .. who .. ". It can take an hour." }
		after = { id = d.id, kind = "mail", title = "Sent", name = title(d.v), rows = { r }, buttons = { { more and "The next letter" or "Close", "close", more and true or nil } } }
		if not d.pay and n < d.goods then after.rows[2] = { mark = "next", text = things(d, d.goods - n), sub = "In a second letter." }
		elseif not d.pay and not d.v.bank then after.rows[2] = { mark = "next", text = "", copper = d.v.pay, sub = who .. " pays when they arrive." } end
		local mine = after
		later(8, function() if after == mine then after = nil changed() end end, "sent")
	end
	listen()
	changed()
end

-- ---------------------------------------------------------------- the guild bank
local function tabs() local t = {} for i = 1, num(ask(GetNumGuildBankTabs)) do local _, _, see, may = ask(GetGuildBankTabInfo, i) if see and may and not bank.full[i] then t[#t + 1] = i end end return t end
local function free(i) for s = 1, 98 do if not ask(GetGuildBankItemInfo, i, s) then return s end end end
local function pick()                                                              -- which part of it: the one the player looks at, when they may put things there
	local list, now = tabs(), num(ask(GetCurrentGuildBankTab))
	local best = list[1]
	for _, i in ipairs(list) do if i == now then best = i end end
	if best ~= bank.tab then bank.tab, bank.ready = best, false if best then ask(QueryGuildBankTab, best) end end
end
local function gold()                                                              -- how much this player may take out today
	if not ask(CanWithdrawGuildBankMoney) then return 0 end
	local limit, have = num(ask(GetGuildBankWithdrawMoney)), num(ask(GetGuildBankMoney))
	return limit < 0 and have or min(limit, have), have
end
local function holds(tab, item)
	local n = 0
	for s = 1, 98 do
		local link = ask(GetGuildBankItemLink, tab, s)
		if type(link) == "string" and not U.dark(link) and tonumber(link:match("item:(%d+)")) == item then local _, c = GetGuildBankItemInfo(tab, s) n = n + max(1, num(c)) end
	end
	return n
end
local function bringing() local out = {} for _, d in ipairs(deals()) do if not d.pay and d.v.bank and d.goods > 0 and plan(d.id).how ~= "m" then out[#out + 1] = d end end return out end
-- It counts as put in when the bags hold less and the guild bank holds more
local function count()
	for _, d in ipairs(bringing()) do
		local b = bank.item[d.item]
		if not b then b = { bag = NR.itemCount(d.item), was = {}, n = 0 } bank.item[d.item] = b end
		local more, now = 0, num(ask(GetCurrentGuildBankTab))
		local function see(t) local n = holds(t, d.item) b.was[t] = b.was[t] or n b[t] = max(0, n - b.was[t]) end
		if bank.ready and bank.tab then see(bank.tab) if now > 0 and now ~= bank.tab then see(now) end end
		for t in pairs(b.was) do more = more + b[t] end
		local n = min(min(b.bag - NR.itemCount(d.item), more) - b.n, d.goods)
		if n > 0 then b.n = b.n + n moved(d, n, 0, "b") if n >= d.goods then bank.done = d end end
	end
end
WAY.bank = { open = function() return bank ~= nil end,
	left = function(want) local v = B.view(want.id) local d = v and deal(v) return d and d.goods or 0 end,
	spot = function()
		if not (bank.ready and bank.tab) then return nil, bank.tab ~= nil end
		local s = free(bank.tab)
		if s then return s end
		bank.full[bank.tab] = true pick()
		return nil, bank.tab ~= nil
	end,
	put = function(s) if ask(CursorHasItem) then ask(PickupGuildBankItem, bank.tab, s) end end }      -- (with an empty hand the same call would take something out)
local function owed()                                                              -- whom this player can pay for the guild bank, the one they chose in front
	local out, ids = {}, {}
	for id, p in pairs(plans()) do if type(p) == "table" and p.pays then ids[#ids + 1] = id end end
	if M.mayPay() then for _, id in ipairs(B.list("owe")) do if not plan(id).pays then ids[#ids + 1] = id end end end
	for _, id in ipairs(ids) do local v = B.view(id) local d = v and deal(v, true) if d and d.gold > 0 and not bank.skip[id] then out[#out + 1] = d end end
	table.sort(out, function(a, b) local x, y = plan(a.id), plan(b.id) if (x.out or false) ~= (y.out or false) then return not x.out end if (x.pays or false) ~= (y.pays or false) then return x.pays or false end return a.id < b.id end)
	return out
end
local function bankSlip()
	local o = { kind = "bank", rows = {}, buttons = {}, foot = note }
	for id, p in pairs(plans()) do if type(p) == "table" and p.back then
		o.id, o.title, o.name = id, "Put it back", "Somebody was faster"
		o.rows = { { mark = "bad", text = "Put in", copper = num(p.sum), sub = ("%s is paid already."):format(p.to and short(p.to) or "That one") } }
		o.buttons = { { "It is back", "back", true } }
		return o
	end end
	local d = bringing()[1]
	if d or bank.done then
		local now = d or bank.done
		o.id, o.title, o.name = now.id, "Into the guild bank", title(now.v)
		if not d then
			o.rows = { { mark = "done", text = things(now, now.v.n), sub = "You put " .. it(now.v.n) .. " in." }, { mark = "next", text = "You are done here", sub = "An officer brings or mails you gold." } }
			return o
		end
		local part, r = num(plan(d.id).goods), { mark = "now", text = things(d) }
		if d.have < d.goods and not drive then r.mark, r.sub = d.v.state == "handed" and "bad" or "next", ("You have %d with you."):format(d.have)
		elseif bank.told and not bank.tab then
			r.mark = "bad"
			r.sub = next(bank.full) and "There is no room left in it." or "You can't put things in this guild bank."
			o.buttons, o.foot = { { "Send a letter instead", "letter", true } }, ("%s gets them, and an officer can still pay you."):format(short(d.v.who))
		elseif not bank.ready then r.sub = "One moment."
		else r.sub = part > 0 and ("%d of %d are in."):format(part, d.v.n) or (byHand and "Drag " or "Put ") .. it(d.goods) .. " in."
			if not byHand and not drive then o.buttons = { { oneEach and "Put in the next stack" or "Put " .. it(d.goods) .. " in", "goods", true } } end end
		o.rows = { r, { mark = "next", text = "Then it can be paid", sub = "By an officer who may take gold out." } }
		return o
	end
	d = owed()[1]
	if not d then return nil end
	local who, p, may, have = d.v.me and "yourself" or short(d.other), plan(d.id), gold()
	o.id, o.title, o.name = d.id, "Pay " .. who, title(d.v)
	if p.out then
		o.rows = { { mark = "done", text = "", copper = d.gold, sub = "You took it out." }, { mark = "now", text = "Bring it to " .. who, sub = "Trade when you meet, or send a letter." } }
		o.buttons = p.how == "m" and { { "Close", "later" } } or { { "Send a letter", "letter", true }, { "I'll trade", "later" } }
		return o
	end
	local r = { mark = "now", text = "Take out", copper = d.gold, sub = "Press Withdraw and type it in." }
	o.buttons = { { "Not now", "later" } }
	if may < d.gold and not bank.coins then r.sub = "One moment."
	elseif may < d.gold then
		r.mark, r.sub = "bad", num(have) < d.gold and "The guild bank doesn't have that much." or may == 0 and "Your rank can't take more out today." or ("You may take out %s today."):format(S.money(may))
	elseif bank.asked and not bank.slow then r.sub = "One moment." end
	o.rows = { r, { mark = "next", text = d.v.me and "Then it is yours" or "Then bring it to " .. who, sub = d.v.me and "You did the work, after all." or "In a trade or a letter." } }
	return o
end
local function tookOut(c)                                                          -- gold came out of the guild bank into this purse: whose is it?
	for _, d in ipairs(owed()) do
		local p = plan(d.id)
		if not p.out and c >= d.gold and (p.pays or c == d.gold) then
			P.payout(d.id)
			p = mem(d.id)
			p.out, c = true, c - d.gold
			if d.v.me then p.gold = d.v.pay B.officer(d.id, "p") end
		end
	end
	changed()
end
local function hookBank()
	if hooked.bank or not (hooksecurefunc and WithdrawGuildBankMoney) then return end
	hooked.bank = true
	hooksecurefunc("WithdrawGuildBankMoney", function(c)
		if not bank then return end
		local a = { num(c), money() }
		bank.asked, bank.slow = a, nil
		later(2, function() if bank and bank.asked == a then bank.slow = true changed() end end, "guild bank")      -- (the game said no: the next try counts)
	end)      -- the player's own Withdraw. Only the purse proves it
end

-- ---------------------------------------------------------------- what went wrong, in words
local WRONG = { ERR_MAIL_TARGET_NOT_FOUND = "The game can't find that name. Look at it again.", ERR_MAIL_REACHED_CAP = "Their mailbox is full.", ERR_NOT_ENOUGH_MONEY = "That is more gold than you have with you.",
	ERR_TRADE_BOUND_ITEM = STUCK.bound, ERR_MAIL_BOUND_ITEM = STUCK.bound, ERR_GUILD_BANK_BOUND_ITEM = STUCK.bound, ERR_MAIL_TARGET_IS_TRIAL = "They play on a trial account and can't get letters.",
	ERR_TRADE_BAG_FULL = "Your bags are full. Make room, then press Trade again.", ERR_TRADE_TARGET_BAG_FULL = "Their bags are full. They have to make room first.", ERR_TRADE_TOO_FAR = "You two are too far apart.",
	ERR_TRADE_MAX_COUNT_EXCEEDED = "Somebody can't carry more of those.", ERR_GUILD_WITHDRAW_LIMIT = "That is more than you may take out today.", ERR_GUILD_NOT_ENOUGH_MONEY = "The guild bank doesn't have that much.",
	ERR_GUILD_BANK_FULL = "There is no room left in it.", ERR_GUILD_PERMISSIONS = "Your rank can't do that.", ERR_TARGET_IS_SELF_FOUND_CANNOT_TRADE = "They are Self-Found and can't trade.",
	ERR_MAIL_RECEPIENT_IS_SELF_FOUND_CANNOT_RECEIVE_MAIL = "They are Self-Found and can't get letters.", ERR_HAS_RESTRICTION = true, ERR_SYSTEM_DISABLED = true, ERR_CLIENT_LOCKED_OUT = true }
local function wrong(kind, text)
	local key = ask(GetGameMessageInfo, kind)
	local w = key and WRONG[key]
	if w == true then held = true                                                  -- perhaps the hold on gold and goods: nobody knows its words yet, so we only say "for now"
	elseif w then note = w
	elseif key and type(text) == "string" and not U.dark(text) and type(NakisEmberGuildDB) == "table" then      -- kept, so the first real one teaches us its words
		local r = type(NakisEmberGuildDB.refused) == "table" and NakisEmberGuildDB.refused or {}
		NakisEmberGuildDB.refused = r
		if not r[key] and #r < 12 then r[key] = true r[#r + 1] = key .. ": " .. text:sub(1, 90) end
	end
	changed()
end

-- ---------------------------------------------------------------- listening: only while one of the three windows is open, or its answer is still to come
local ear, hears = nil, false
local function mailOver(m)                                                         -- the window went away with a letter still unanswered: it may well have gone
	local l = m.sent
	if not l then return end
	later(5, function()
		if m.sent == l then m.sent = nil question({ id = l.d.id, title = "Did that go through?", name = title(l.d.v), text = "The letter to " .. short(l.d.other), sub = "The mailbox closed too soon to tell.", yes = "Yes, it did", no = "No", go = function() sent(l) end }) listen() end
	end, "letter")
end
local lastMail
local EV = {
	TRADE_ACCEPT_UPDATE = function(a, b) if trade then trade.a, trade.b = num(a), num(b) if trade.a == 1 or trade.b == 1 then trade.pic = picture(trade) end end end,
	TRADE_CLOSED = function()                                                      -- comes for a finished trade and a broken one, and may come twice. "Complete" may come before it or after
		local t = trade
		if t and not t.closed then t.closed = true later(3, function() settle(t, nil) end, "trade") end
	end,
	UI_INFO_MESSAGE = function(kind, text)
		local key = ask(GetGameMessageInfo, kind)
		if not trade or U.dark(text) then return end
		if key == "ERR_TRADE_COMPLETE" or text and text == ERR_TRADE_COMPLETE then settle(trade, true)
		elseif key == "ERR_TRADE_CANCELLED" or text and text == ERR_TRADE_CANCELLED then settle(trade, false) end
	end,
	UI_ERROR_MESSAGE = wrong,
	MAIL_INBOX_UPDATE = function() if mail then look(mail) end end,
	MAIL_SEND_SUCCESS = function() local m = mail and mail.sent and mail or lastMail if m and m.sent then local l = m.sent m.sent = nil sent(l) end end,
	MAIL_FAILED = function() local m = mail or lastMail if m and m.sent then m.sent = nil note = note or "It didn't go. Everything is still with you." end end,
	SECURE_TRANSFER_CANCEL = function() if mail then mail.sent = nil end end,
	MAIL_CLOSED = function() if mail then lastMail = mail mail = nil mailOver(lastMail) listen() end end,
	PLAYER_MONEY = function()
		if mail and mail.wait then look(mail) elseif mail and money() < mail.purse then mail.purse = money() end      -- (postage: what comes next is counted from here)
		local a = bank and bank.asked
		if a and money() - a[2] == a[1] then bank.asked, bank.slow = nil, nil tookOut(a[1]) end
	end,
	GUILDBANKBAGSLOTS_CHANGED = function() if bank then bank.told = true pick() if bank.tab then bank.ready = true end count() end end,
	GUILDBANK_UPDATE_TABS = function() if bank then bank.told = true pick() end end,
	GUILDBANKFRAME_CLOSED = function()
		local k = bank
		if not k then return end
		count()
		for _, d in ipairs(bringing()) do                                          -- the bags are lighter, but we didn't see it lie there
			local b = k.item[d.item]
			if b and b.bag - NR.itemCount(d.item) - b.n >= d.goods then
				question({ id = d.id, title = "Did that go through?", name = title(d.v), text = things(d), sub = ("Did you put %s in the guild bank?"):format(it(d.goods)), yes = "Yes, I did", no = "No", go = function() moved(d, d.goods, 0, "b") end })
			end
		end
		bank = nil
		listen()
	end,
	BAG_UPDATE_DELAYED = function() if mail and mail.wait then look(mail) end if bank then count() end go(false, true) end,
	ADDON_ACTION_FORBIDDEN = function(who, fn)                                     -- the game refuses a letter whose gold we typed: from now on the player types it
		if type(who) ~= "string" or type(fn) ~= "string" or not who:find("^NakisEmber") then return end
		if mail and fn:find("SendMail") and not fn:find("Item") then
			NakisRoadSettings = NakisRoadSettings or {}
			NakisRoadSettings.guildHandGold = min(2, noFill() + 1)
			note = "The game wants you to write this one yourself. Close the mailbox and open it again."
		end
	end,
	PLAYER_INTERACTION_MANAGER_FRAME_HIDE = false, GUILDBANK_UPDATE_MONEY = function() if bank then bank.coins = true end end, GUILDBANK_UPDATE_WITHDRAWMONEY = function() end,
	TRADE_PLAYER_ITEM_CHANGED = function() end, TRADE_TARGET_ITEM_CHANGED = function() end, TRADE_MONEY_CHANGED = function() end, PLAYER_TRADE_MONEY = function() end, MAIL_SEND_INFO_UPDATE = function() end }
EV.ADDON_ACTION_BLOCKED = EV.ADDON_ACTION_FORBIDDEN
EV.PLAYER_INTERACTION_MANAGER_FRAME_HIDE = function(kind) if kind == 10 then EV.GUILDBANKFRAME_CLOSED() elseif kind == 17 then EV.MAIL_CLOSED() end end
local ANSWER = { TRADE_PLAYER_ITEM_CHANGED = true, MAIL_SEND_INFO_UPDATE = true, GUILDBANKBAGSLOTS_CHANGED = true }
function listen()
	local want = trade ~= nil or mail ~= nil or bank ~= nil or lastMail and lastMail.sent ~= nil or false
	if want == hears then return end
	hears = want
	if not ear then
		ear = CreateFrame("Frame")
		ear:SetScript("OnEvent", NR.timed(function(_, e, ...)
			EV[e](...)
			if trade and not trade.closed then
				if e ~= "TRADE_ACCEPT_UPDATE" then trade.deals = between(trade) end
				local w = picture(trade)
				if w.on[1] and (next(w.gave) or next(w.got) or w.out + w.inn > 0) then trade.last = w end
			end
			if ANSWER[e] then go(false) end
			changed()
		end, "Pay.lua windows"))
	end
	for e in pairs(EV) do if want then pcall(ear.RegisterEvent, ear, e) else ear:UnregisterEvent(e) end end
	if not want then drive, note, held = nil, nil, false end
end
local function anything() return next(plans()) ~= nil or B.list("took")[1] ~= nil or B.list("asked")[1] ~= nil end
local function opened() after, note, byHand, drive = nil, nil, false, nil listen() changed() end
NR.on("TRADE_SHOW", function()
	if not anything() then return end
	if trade then settle(trade, nil) end
	local a, b = ask(UnitName, "NPC")
	if type(a) ~= "string" or U.dark(a) or U.dark(b) then return end
	trade = { with = type(b) == "string" and b ~= "" and a .. " " .. b or a, a = 0, b = 0 }
	trade.deals = between(trade)
	opened()
end)
local function atMail()
	local back = anything()
	for _, id in ipairs(back and NONE or B.ids()) do back = back or U.isMe(B.errand(id).who) end      -- (pay we sent may have come back, or goods come after all)
	if mail or not back then return end
	mail = { skip = {}, was = {}, purse = money() }
	hookMail()
	opened()
end
NR.on("MAIL_SHOW", atMail)
local function atBank()
	if bank or not (anything() or M.mayPay() and B.list("owe")[1]) then return end
	bank = { skip = {}, full = {}, item = {}, ready = false }
	hookBank()
	pick()
	opened()
end
NR.on("GUILDBANKFRAME_OPENED", atBank)
NR.on("PLAYER_INTERACTION_MANAGER_FRAME_SHOW", function(kind) if kind == 17 then atMail() elseif kind == 10 then atBank() end end)      -- (the game may send one of the two or both)
if next(plans()) then later(3, tidy, "plans") end

-- ---------------------------------------------------------------- the slip: what it says, where it hangs, what its buttons do
-- { id, kind = "trade" / "mail" / "bank", title, name, rows = 1 to 4 of { mark = "done" / "now" / "next" / "bad", text, sub, copper },
--   buttons = 0 to 2 of { label, action, big }, foot (or nil), ask = true for a question }
-- A row with copper is `text`, then the coins: "Put in" 15 silver. `text` may be empty, the sum is never written in it as well.
function P.slip()
	local open = trade and not trade.closed and "trade" or mail and "mail" or bank and "bank" or nil
	local o
	if open == "trade" then o = tradeSlip() if o then after = nil end end
	while asks[1] and over(asks[1]) do table.remove(asks, 1) end
	if not o and asks[1] then
		local q = asks[1]
		return { id = q.id, kind = open or "trade", ask = true, title = q.title, name = q.name, rows = { { mark = "now", text = q.text, sub = q.sub } }, buttons = { { q.yes, "yes", true }, { q.no, "no" } } }
	end
	if not o and after then return after end
	if open == "mail" then o = mailSlip() elseif open == "bank" then o = bankSlip() end
	if o and M.selfFound() then o.rows, o.buttons, o.foot = { { mark = "bad", text = "You are Self-Found", sub = "Trades, letters and the guild bank are closed." } }, {}, nil
	elseif o and held then o.foot = "The game holds this back for now. Try again later." end
	return o
end
-- -> the window to hang on, and how far to the right of it; nil: no room there, or that window is gone
function P.place(width)
	local kind = trade and not trade.closed and "trade" or mail and "mail" or bank and "bank"
	local f = kind == "trade" and TradeFrame or kind == "mail" and MailFrame or kind == "bank" and GuildBankFrame
	if not up(f) then return nil end
	local gap = kind == "bank" and 50 or 8                                         -- (the guild bank's tabs hang over its edge)
	if kind == "mail" and up(OpenMailFrame) then f = OpenMailFrame end
	local right, edge = ask(f.GetRight, f), UIParent and ask(UIParent.GetRight, UIParent)
	if not (right and edge) then return nil end
	local s, u = ask(f.GetEffectiveScale, f) or 1, ask(UIParent.GetEffectiveScale, UIParent) or 1
	if right * s + (gap + (width or 262)) * u > edge * u then return nil end       -- both sides in real pixels
	return f, gap
end
function P.payout(id)                                                              -- an officer pays for the guild bank: out of it, then to whoever earned it
	local v = id and B.view(id)
	if not v then return false end
	local p = mem(id)
	p.pays, p.sum, p.to = true, v.pay, v.taker
	if bank then bank.skip[id] = nil end
	changed()
	return true
end
local DO = {}
function DO.goods(o) if o.kind == "trade" then put("trade", trade.give or {}) elseif o.kind == "mail" then put("mail", mail.give or {}) else local d = bringing()[1] if d then put("bank", { { item = d.item, id = d.id } }) end end end
function DO.fill() local d = letters()[1] if d and up(SendMailFrame) then note = nil fill(d) end end
function DO.later(o) local w = o.kind == "mail" and mail or bank if w then w.skip[o.id] = true end end
function DO.letter(o) P.plan(o.id, "m") if bank and plan(o.id).pays then bank.skip[o.id] = true end if U.track and U.track.mailbox then U.track.mailbox(o.id) end end
function DO.back(o) plans()[o.id] = nil end
function DO.close() after = nil end
function DO.note(o) after = nil if NR.book then NR.book.go("guild", o.id) end if U.page and U.page.show then U.page.show("note", o.id) end end
function DO.yes() local q = table.remove(asks, 1) if q then q.go() end end
function DO.no() table.remove(asks, 1) end
function P.press(action)
	local o = P.slip()
	local f = o and DO[action]
	if not f then return false end
	for _, b in ipairs(o.buttons) do if b[2] == action then f(o) changed() return true end end      -- (only what stands on the slip right now)
	return false
end
