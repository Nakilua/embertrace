-- Say.lua: everything a note, a slip or a list says about an errand, and which buttons it has. All of it in one place, so
-- the board, the open note, the lists and the slip beside the game's windows never tell you two different things.
-- It gets a note whole (U.board.view) and never asks the game for anything but the time.
local NR = _G.EmbertraceGuildHost
if not NR then return end
local U = NR.guild
local S = {}
U.say = S
local function short(n) return U.people.short(n) end
local function hand(v) return v.kind == "h" or v.kind == "k" end      -- help and hunts: nothing changes hands but the pay

function S.money(c)                  -- "1 gold 20 silver": in a sentence. Beside a note it is drawn with coins
	local g, s, k = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
	local t = {}
	if g > 0 then t[#t + 1] = g .. " gold" end
	if s > 0 then t[#t + 1] = s .. " silver" end
	if k > 0 or #t == 0 then t[#t + 1] = k .. " copper" end
	return table.concat(t, " ")
end
function S.ago(at)                   -- "just now", "5 minutes ago", "2 hours ago", "3 days ago"
	local d = math.max(0, U.board.now() - (at or 0))
	if d < 90 then return "just now" end
	local n, w = math.floor(d / 60 + 0.5), "minute"
	if d >= 5400 then n, w = math.floor(d / 3600 + 0.5), "hour" end
	if d >= 129600 then n, w = math.floor(d / 86400 + 0.5), "day" end
	return ("%d %s%s ago"):format(n, w, n == 1 and "" or "s")
end
function S.heard()                   -- under the board: never "live", because it isn't
	local b = U.mark()
	return not (b and b.mate) and "No guildmate with Embertrace yet" or b.at and "Board updated " .. S.ago(b.at) or "No news yet"
end
local function them(v) return v.n == 1 and "it" or "them" end
local function days(n) return n == 1 and "1 day" or n .. " days" end

-- The line over the title: "Mira needs", "You hunt"
function S.wants(v)
	if v.kind == "k" then return "Wanted by " .. (v.mine and "you" or short(v.who)) end
	local verb = v.kind == "o" and "offer" or "need"
	return v.mine and "You " .. verb or short(v.who) .. " " .. verb .. "s"
end
-- Whom a whisper about this note goes to: who brings it, who asked for it, or the officer who said that the guild bank pays
function S.whom(v)
	local st = v.state
	if v.mine then return v.taker or v.who end
	if v.me then return (v.bank and (st == "due" or st == "handed" and not hand(v)) or st == "paid" and v.how == "b") and v.sealer and not U.isMe(v.sealer) and U.people.member(v.sealer) and v.sealer or v.who end
	return v.bank and U.people.mayPay() and (st == "due" or st == "handed" and not hand(v)) and v.taker or v.who
end
-- Where it stands, in a few words, or nil while it is simply free
function S.status(v)
	local st, a, b = v.state, short(v.who), v.taker and short(v.taker)
	if st == "paid" then return v.how == "n" and "Done" or v.me and not v.got and "Paid, says " .. (v.how == "b" and (v.sealer and short(v.sealer) or "an officer") or a) or "Paid" end
	if st == "waits" then return "Waits for an officer" end
	if st == "no" then return "The guild bank won't pay this one" end
	if st == "due" then return v.me and (v.bank and "The guild bank owes you" or a .. " owes you") or v.mine and not v.bank and "You owe " .. b or b .. " gets paid next" end
	if st == "handed" then
		if v.me then
			if v.done == "b" then return "Waits for an officer" elseif v.done == "m" then return "Your letter is on its way" elseif hand(v) then return "Waits for " .. a end
			return U.people.on(v.who) == false and a .. " will know once you are both on" or a .. " knows you have " .. them(v)
		end
		if v.done == "b" then return b .. " brought " .. them(v) elseif v.done == "m" then return b .. " sent " .. them(v)
		elseif v.kind == "k" then return b .. " won the fight" elseif v.kind == "h" then return b .. " says it is done" end
		return b .. " has " .. them(v)
	end
	if v.me then
		if hand(v) then return v.kind == "k" and "You are on the hunt" or "You are on it" end
		return U.things.full(v) and (v.n == 1 and "You have it" or "You have them all") or ("You are on it, %d of %d"):format(U.things.have(v), v.n)
	end
	if v.kind == "k" and st == "open" then
		local n = #(v.hunters or {})
		if n == 0 then return nil end
		return n == 1 and short(v.hunters[1]) .. " is on the hunt" or n .. " are on the hunt"
	end
	if b then return b .. " took it on" end
end

-- ---------------------------------------------------------------- the way of an errand, four steps: { long, short, "done" / "now" / "next" }
function S.steps(v)
	if v.mine or v.kind == "o" or v.state == "waits" or v.state == "no" then return nil end      -- (nobody can take it before an officer said yes)
	local a = short(v.who)
	local s = {
		{ v.kind == "k" and "Take the hunt" or "Take it on", "Take it" },
		{ v.kind == "k" and "Win the fight" or v.kind == "h" and "Go and help" or (v.kind == "m" and "Make " or "Gather ") .. v.n, v.kind == "k" and "Win" or v.kind == "h" and "Help" or v.kind == "m" and "Make" or "Gather" },
		hand(v) and { "Tell " .. a, "Tell" } or { "Hand it in", "Hand in" },
		{ v.pay == 0 and "Done" or "Get paid", v.pay == 0 and "Done" or "Paid" } }
	local at = 0
	if v.state == "paid" then at = (v.me and not v.got and v.how ~= "n") and 3 or 4
	elseif v.state == "due" then at = 3
	elseif v.state == "handed" then at = (v.done == "b" or hand(v)) and 3 or 2
	elseif v.me then at = (not hand(v) and U.things.full(v)) and 2 or 1
	elseif v.taker then at = 1 end
	for i, t in ipairs(s) do t[3] = i <= at and "done" or i == at + 1 and "now" or "next" end
	return s
end

-- ---------------------------------------------------------------- one note, opened: every word on it
-- { top, name, say, what, where, count, bar, cost, who, how, foot, foot2, held, thanks, buttons = { { label, action, big }, ... } }
-- An offer: what somebody can do, and what they would like. Their professions come from their own game.
local function hide(v) return v.hidden and { "Show it again", "unhide" } or { "Hide this note", "hide" } end
local function offer(v)
	local a, t, who = short(v.who), { buttons = {} }, {}
	for i, s in ipairs(v.skills) do who[i] = s.who end
	t.top = v.mine and "You offer the guild a hand" or a .. " offers a hand"
	t.name = #who > 0 and table.concat(who, " and ") or U.words.OWN.offer
	t.say = v.say or v.own and (v.mine or U.people.on(v.who)) and "" or v.own and ("%s wrote something here. You can read it when %s is on."):format(a, a) or U.words.OWN.blank
	t.what, t.skills = v.mine and "What you can do" or "What " .. a .. " can do", v.skills
	t.cost = v.mine and "What you would like" or "What " .. a .. " would like"
	local have = v.need and not v.mine and U.things.have(v)
	t.count = have and (have == 0 and "You have none" or "You have " .. have) or nil
	t.who = v.need or v.own and (v.mine and "Nothing you named" or "Ask " .. a) or "Nothing in return"
	t.how = v.mine and (v.need and "Guildmates whisper you, or bring it by." or "Guildmates whisper you.") or v.need and ("Whisper %s first, then trade when you meet."):format(a) or ("Whisper %s, and see what comes of it."):format(a)
	t.foot = v.mine and #v.skills > 0 and "Your points here stay up to date." or nil
	t.foot2 = "Comes down in " .. days(v.days) .. "."
	local B = t.buttons
	if v.state ~= "open" then B[1] = { "Back to the board", "close" }
	elseif v.mine then
		if v.days <= 3 then B[1] = { "Keep it up", "keep", true } end
		B[#B + 1] = { "Take it down", "down" } B[#B + 1] = { "Tell guild chat", "chat" }
	else B[1], B[2] = { "Whisper " .. a, "whisper", true }, hide(v) end
	return t
end
function S.sheet(v)
	if v.kind == "o" then return offer(v) end
	local a, b, st, t = short(v.who), v.taker and short(v.taker), v.state, {}
	local full, bank, pays = U.things.full(v), v.bank, S.money(v.pay)
	local free = v.pay == 0
	local others = b ~= nil and not v.me and not v.mine      -- somebody who only reads along, or an officer who is about to pay
	local asks = bank and (st == "waits" or st == "no")      -- (an officer reads it first)
	t.top = v.mine and (asks and "You ask the guild bank" or "You ask the guild") or asks and a .. " asks the guild bank" or v.kind == "k" and a .. " asks for a hunt" or a .. " asks the guild"
	t.name = v.name or v.own and (v.mine and U.words.OWN.mine or U.words.OWN.name) or v.title
	t.say = v.say or v.own and (U.people.on(v.who) and "" or ("%s wrote something here. You can read it when %s is on."):format(a, a)) or U.words.OWN.none
	t.what = v.kind == "k" and (v.foe and "Who" or "What it was") or v.kind == "h" and (v.what == "x" and "What it takes" or v.what:sub(1, 1) == "q" and "Which quest" or "Where") or v.mine and "What you need" or v.kind == "m" and "What to make" or "What to bring"
	t.cost = v.mine and (st == "paid" and "What it cost" or "What it costs") or others and "What " .. b .. (st == "paid" and " got" or " gets") or st == "paid" and (v.got or v.how == "n") and "What you got" or "What you get"
	t.steps = S.steps(v)
	if (st == "waits" or st == "no") and not v.mine and U.people.mayPay() then t.cost = "What the guild bank would pay" end
	if v.me and v.kind ~= "h" and v.kind ~= "k" and st == "taken" then
		local n = math.min(v.n, U.things.have(v))
		t.count, t.bar = ("%d of %d"):format(n, v.n), { n, v.n }
	elseif not v.mine and not hand(v) and st == "open" then
		local n = U.things.have(v)
		t.count = n == 0 and "You have none" or "You have " .. n
	elseif v.mine and not hand(v) and st == "taken" and v.have > 0 then t.count, t.bar = ("%d of %d"):format(math.min(v.have, v.n), v.n), { math.min(v.have, v.n), v.n } end

	-- who pays, and how it goes
	if st == "paid" then t.who = v.how == "n" and (v.mine and "Nothing. It was a favor." or "Thanks. It was a favor.") or v.how == "b" and (v.me and (v.got and "The guild bank paid you" or "An officer says it is paid") or v.mine and "The guild bank paid" or "The guild bank paid " .. (b or ""))
			or v.mine and "You paid " .. (b or "") or v.me and a .. (v.got and " paid you" or " says it is paid") or a .. " paid " .. (b or "")
	elseif free then t.who = v.mine and "Just a favor" or "Thanks, and nothing else"
	elseif asks and not v.mine and U.people.mayPay() then t.who = "From the guild bank"
	elseif bank and st == "no" then t.who = "The guild bank won't pay"
	elseif bank then t.who = (v.mine or not b and st ~= "open") and "The guild bank pays" or "The guild bank pays " .. (others and b or "you")
	else t.who = v.mine and "You pay" or a .. " pays " .. (others and b or "you") end
	local where = v.me and U.people.zone(v.who)
	if st == "paid" then t.how = v.how == "t" and "In one trade." or v.how == "m" and (v.got and "By letter." or "By letter. It can take an hour.") or v.how == "b" and "An officer handed it over." or v.how == "s" and "Settled between the two of you." or "No gold changed hands."
	elseif st == "waits" then t.how = not v.mine and U.people.mayPay() and "Only if you say yes, and only once it is done. No gold moves now." or "An officer has to say yes first."
	elseif st == "no" then t.how = v.mine and (v.sealer and short(v.sealer) or "An officer") .. " said not this time. You can still pay it yourself." or "An officer said not this time."
	elseif free then t.how = v.mine and "Say yes when it is done." or others and a .. " says yes when it is done." or st == "handed" and a .. " only has to say yes now." or v.kind == "k" and ("Win the fight and tell %s."):format(a) or ("Tell %s when it is done."):format(a)
	elseif st == "due" then
		if v.mine then t.how = bank and "You said yes. Now an officer can pay " .. b .. "." or "It is done. Meet and trade, or send a letter."
		elseif v.me then t.how = bank and a .. " said yes. Now an officer can pay you." or a .. " said yes. It comes in a trade or a letter."
		else t.how = bank and U.people.mayPay() and "It is done. Take the gold out, then trade or mail it." or "It is done. Only the pay is left." end
	elseif st == "handed" then
		if v.mine then
			if v.done == "b" then t.how = b .. " put " .. them(v) .. " in the guild bank. Now an officer can pay."
			elseif v.done == "m" then t.how = b .. " sent " .. them(v) .. " first. Look in your mailbox" .. (bank and ". An officer pays." or ", then pay.")
			elseif v.kind == "k" then t.how = v.done == "k" and b .. "'s game saw the fight being won." or b .. " says the fight was won."
			elseif v.kind == "h" then t.how = b .. " says it is done. Is it?"
			else t.how = b .. " has " .. (v.n == 1 and "it" or "them all") .. ". Swap it in one trade when you meet." end
		elseif v.me then
			if v.done == "b" then t.how = (v.n == 1 and "It is" or "They are") .. " in the guild bank. Now an officer can pay you."
			elseif v.done == "m" then t.how = "You sent " .. them(v) .. " first. " .. (bank and "An officer" or a) .. " pays when " .. (v.n == 1 and "it arrives." or "they arrive.")
			elseif hand(v) then t.how = ("%s only has to say yes now. Then %s pays you."):format(a, bank and "an officer" or a)
			else t.how = (where and a .. " is in " .. where .. " now. " or "") .. "Meet and trade, or send a letter." end
		else t.how = bank and not hand(v) and U.people.mayPay() and b .. (v.done == "b" and " put " .. them(v) .. " in." or " sent " .. them(v) .. " to " .. a .. ".") .. " Take the gold out, then pay " .. b .. "." or "Nearly done." end
	elseif v.mine then
		if bank then t.how = hand(v) and ("An officer pays once you say it is %s."):format(v.kind == "k" and "won" or "done") or "An officer pays once it is in the guild bank." .. (v.kind == "m" and " Whoever makes it brings the mats." or "")
		else t.how = v.kind == "k" and "Only when you say the fight was won." or v.kind == "h" and "Only when the help is done." or "When it arrives." .. (v.kind == "m" and " Whoever makes it brings the mats." or "") end
	elseif others then
		if hand(v) then t.how = ("Once %s, %s pays."):format(v.kind == "k" and "the fight is won" or "it is done", bank and "an officer" or a)
		else t.how = bank and "An officer pays once it is in the guild bank." or "The two of them meet and trade, or send letters." end
	elseif hand(v) then t.how = (v.kind == "k" and "Win the fight and tell %s. Then %s pays you." or "Tell %s when it is done. Then %s pays you."):format(a, bank and "an officer" or a)
	elseif bank then t.how = v.kind == "m" and "You bring the mats. What you make goes in the guild bank, then your gold comes in a trade or a letter." or (v.me and "" or "An officer said yes. ") .. ("Put %s in the guild bank, and your gold comes in a trade or a letter."):format(them(v))
	elseif v.me and full then t.how = (where and a .. " is in " .. where .. " now. " or "") .. "Meet and trade, or send a letter."
	else t.how = v.kind == "m" and "You bring the mats. Meet and trade, or mail what you made first and get paid after." or ("Meet and trade, or mail %s first and get paid after."):format(them(v)) end

	-- the small words at the bottom
	if st == "open" then
		t.foot = v.mine and (v.kind == "k" and #(v.hunters or {}) > 0 and "The hunt is on." or "Nobody has it yet.") or v.kind == "k" and (free and "Anybody can join." or "The first to win gets paid.") or "You can put the note back any time."
		t.foot2 = "Comes down in " .. days(v.days) .. "."
	elseif st == "asked" and v.me then t.foot = U.people.on(v.who) == false and a .. " isn't on. It is yours once you are both on, unless somebody took it first." or "One moment.\n" .. a .. " is just hearing about it."
	elseif st == "taken" and v.me then t.foot = "After three quiet days,\nsomebody else can take it."      -- (over the buttons it is one line)
	elseif st == "handed" and v.me and v.done == "m" and not bank then t.foot = ("After a day, %s can't pin anything new until you are paid."):format(a)
	elseif st == "handed" and v.mine and v.done == "m" then t.foot = v.late and "It was sent more than a day ago." or "A letter can take an hour."
	elseif st == "handed" and v.mine and not hand(v) and v.done == "t" then t.foot = "Trade, and this note marks itself as paid."
	elseif st == "waits" then t.foot = "Comes down in " .. days(v.days) .. "." end
	if v.second and v.mine then t.foot = "Your other computer pinned this. Look at the price before you pay."
	elseif v.sealed and v.sure == false and st ~= "paid" then t.foot = short(v.sealer) .. " says the guild bank pays." end

	-- the buttons: at most three, the one to press first in front
	local B = {}
	local function add(label, action, big) B[#B + 1] = { label, action, big } end
	local officer, back = v.bank and U.people.mayPay(), { "Put the note back", "back" }      -- (back, hide: a small link at the right)
	if v.mine then
		if st == "open" then if v.days <= 3 then add("Keep it up", "keep", true) end add("Take it down", "down") add("Tell guild chat", "chat")
		elseif st == "waits" then add("Pay it myself", "own") add("Take it down", "down") if officer then table.insert(B, 1, { "Say yes", "seal", true }) end
		elseif st == "no" then add("Pay it myself", "own", true) add("Take it down", "down")
		elseif st == "asked" or st == "taken" then add("Whisper " .. b, "whisper", true) add("Take it down", "down")
		elseif st == "handed" then
			if hand(v) then add(v.kind == "k" and "Yes, the fight is won" or "Yes, it is done", "agree", true) add("Not yet", "notyet")
			elseif bank then t.held = "Waits for an officer" if officer then add("Pay " .. b, "payout", true) else add("Pay it myself", "pay") end add("Whisper " .. b, "whisper")
			elseif v.done == "m" then add(v.n == 1 and "I got it" or "I got them", "arrived", true) add("Whisper " .. b, "whisper") if v.late then add("Nothing came", "notyet") end
			else add("Pay " .. b, "pay", true) add("Whisper " .. b, "whisper") end
		elseif st == "due" then
			if bank then t.held = "Waits for an officer" if officer then add("Pay " .. b, "payout", true) else add("Pay it myself", "pay") end else add("Pay " .. b, "pay", true) end
			add("Whisper " .. b, "whisper")
		elseif st == "paid" then if v.note then t.thanks = v.note else add(("Write %s a note"):format(b), "note") end add("Back to the board", "close") end
	elseif v.me then
		if st == "handed" then
			t.held = v.done == "b" and "Waits for an officer" or v.done == "m" and "Your letter is on its way" or hand(v) and "Waits for " .. a or S.status(v)
			local goods = not hand(v) and v.done == "t"
			if goods then add("Send a letter", "letter") end
			add("Whisper " .. short(S.whom(v)), "whisper")
			if goods then B[#B + 1] = back end
		elseif st == "due" then t.held = bank and "Waits for an officer" or a .. " owes you " .. pays add("Whisper " .. short(S.whom(v)), "whisper")
		elseif st == "paid" then
			t.thanks = v.note
			if v.got or v.how == "n" then add("Back to the board", "close") else t.held = "Did it reach you?" add("Yes, thank you", "got", true) add("Not yet", "notgot") end
		else
			local lead = U.track and U.track.leading(v.id)
			local go = lead and (NR.atSixty and "Stop the arrow" or "Back to the route") or "Take me there"
			if v.kind == "k" and U.hunt and U.hunt.won(v.id) then add("Tell " .. a .. " you won", "done", true) add("Whisper " .. a, "whisper")
			elseif hand(v) then add(go, "there", true) add(v.kind == "k" and "Tell " .. a .. " you won" or "Tell " .. a .. " it is done", "done") add("Whisper " .. a, "whisper") B[#B + 1] = back
			elseif not full then add(go, "there", true) add("Whisper " .. a, "whisper") B[#B + 1] = back
			elseif bank then add(lead and go or "Go to the guild bank", "vault", true) add("Whisper " .. a, "whisper") B[#B + 1] = back
			else add("Tell " .. a .. " you have " .. them(v), "tell", true) add("Send a letter", "letter") B[#B + 1] = back end
		end
	else
		if st == "open" then
			local ok, why = U.board.mayTake(v.id)
			if ok then add(v.kind == "k" and "Take the hunt" or "Take it on", "take", true) else t.held = S.WHY[why] end
			add("Whisper " .. a, "whisper")
			B[#B + 1] = hide(v)
		elseif (st == "waits" or st == "no") and officer then add("Say yes", "seal", true) if st == "waits" then add("Not this time", "refuse") end add("Whisper " .. a, "whisper")
		elseif (st == "due" or st == "handed" and not hand(v)) and officer then add("Pay " .. b, "payout", true) add("Whisper " .. b, "whisper")
		elseif st == "paid" then t.thanks = v.note add("Back to the board", "close")
		else t.held = S.status(v) add("Whisper " .. a, "whisper") end
	end
	t.buttons = B
	return t
end

-- One line in a list: { title, who, sub, count, bar, pay, stamp, icon, button = { label, action, big }, no = { label, action } }
-- `button` "open" opens the note. list: "took", "asked", "wait", "owe", "done"
function S.row(v, list)
	local a, b, st = short(v.who), v.taker and short(v.taker), v.state
	local r = { title = v.title, icon = v.icon, sub = S.status(v), pay = v.pay > 0 and v.pay or nil }
	if v.pay == 0 and v.kind ~= "o" then r.free = "A favor" end
	if list == "took" then
		r.who = "for " .. a
		local full = U.things.full(v)
		if (st == "taken" or st == "asked") and not hand(v) then
			local n = math.min(v.n, U.things.have(v))
			r.bar, r.count, r.sub, r.pay = { n, v.n }, ("%d of %d"):format(n, v.n), nil, nil
		end
		if st == "paid" then r.button = { "Did it come?", "open", true }
		elseif st == "handed" or st == "due" then r.button = { "Whisper " .. short(S.whom(v)), "whisper" }
		elseif full then r.button = { hand(v) and "Tell " .. a or "Hand it in", "open", true }
		else r.button = { "Take me there", "there" } end
	elseif list == "asked" then
		if v.kind == "o" then r.who, r.sub, r.button = "you offer", ("Comes down in %s."):format(days(v.days)), { "Take it down", "down" } return r end
		if st == "taken" and v.have > 0 and not hand(v) then r.who, r.sub, r.pay = b .. " is on it", nil, nil r.bar, r.count = { math.min(v.have, v.n), v.n }, ("%d of %d"):format(math.min(v.have, v.n), v.n) end
		if st == "open" then r.sub = r.sub or ("Nobody yet. Comes down in %s."):format(days(v.days)) end
		if st == "handed" and not (v.bank and not hand(v)) then r.button = { hand(v) and "Is it done?" or v.done == "m" and (v.n == 1 and "Did it come?" or "Did they come?") or "Pay " .. b, "open", true }
		elseif st == "due" and not v.bank then r.button = { "Pay " .. b, "pay", true }
		elseif st == "no" then r.button = { "Pay it myself", "open", true }
		elseif b then r.button = { "Whisper " .. b, "whisper" }
		else r.button = { "Take it down", "down" } end
	elseif list == "wait" then r.who, r.sub, r.button, r.no = v.mine and "for you" or "for " .. a, v.quote or v.say, { "Say yes", "seal", true }, { "Not this time", "refuse" }
	elseif list == "owe" then r.who, r.sub, r.button = (hand(v) and "by " or "from ") .. (v.me and "you" or b), st == "due" and a .. " said yes" or (v.me and "You" or b) .. (v.done == "b" and " put " .. them(v) .. " in the guild bank" or " sent " .. them(v) .. " to " .. a), { v.me and "Pay yourself" or "Pay " .. b, "payout", true }
	elseif list == "done" then
		r.who = ("%s for %s"):format(v.me and "You" or b or "Somebody", v.mine and "you" or a)
		r.sub = v.note or v.how == "t" and "Paid in one trade." or v.how == "m" and "Paid by letter." or v.how == "b" and "Paid by the guild bank." or v.how == "n" and "A favor between friends." or "Paid."
		r.said, r.stamp = v.note ~= nil, v.how ~= "n" and "Paid" or "Done"
	end
	return r
end

function S.peace(name, left)          -- who we had hunted has three days of peace from us
	local d = math.ceil(left / 86400)
	return ("%s was hunted already. Let them be for %s."):format(short(name), d <= 1 and "one more day" or d .. " more days")
end

-- Why something can't be done just now. Whole sentences, for the note and the line under the board.
S.WHY = {
	noguild = "You are not in a guild just now.", trial = "Trial accounts can't send messages, so you can only read along.",
	owing = "Somebody is still waiting for their pay. Settle that first, then pin the next one.", five = "You have five notes up. Take one down, or wait for one to be done.",
	full = "The board is full. Something has to come down first.", hardcore = "No hunts on Hardcore. It would be the end of somebody.",
	onehunt = "You already ask for one hunt. One at a time.", again = "They were hunted already. Let them be for three days.", hunted = "Somebody in the guild asks for the same hunt already.",
	left = "Whoever asked for this has left the guild.",
	gone = "Somebody was faster, or it came down.", yours = "That is your own note.", enough = "You have your hands full. Finish one first.",
	selffound = "You are Self-Found, so nobody can trade with you. Favors are fine.", rank = "Only somebody who may take gold out of the guild bank can do that.",
	many = "Eight guildmates signed up for this one already.", offer = "That is an offer. Whisper them instead.", refused = "That didn't work. Look at the note again.", nofoe = "Click an enemy player first. Only somebody you really met can be hunted.",
}
