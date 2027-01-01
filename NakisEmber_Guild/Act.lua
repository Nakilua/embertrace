-- Act.lua: what every button of an errand does. The words on them are in Say.lua, the rules in Board.lua, the game's own
-- windows in Pay.lua and Slip.lua. One press never moves gold: that is always the player's own hand in the game's window.
local NR = _G.EmbertraceGuildHost
if not NR then return end
local U = NR.guild
local B, S = U.board, U.say
local A = {}
U.act = A
local function hint(t) if t then if U.hint then U.hint(t) else NR.say(t) end end end      -- one quiet line: under the board while the page is open, else in chat
A.hint = hint
local function short(n) return U.people.short(n) end

-- A press: runs it, and says in one line what it did or why it can't. A second press right after counts for nothing.
local lock = 0
local ONCE = { seal = true, refuse = true, payout = true, down = true, take = true, done = true, tell = true, agree = true, arrived = true, notyet = true, own = true, keep = true }
function A.run(action, id, ...)
	local f = A[action]
	if not f then return false end
	if ONCE[action] then if GetTime() < lock then return false end lock = GetTime() + 0.45 end
	local ok, why = f(id, ...)
	if ok == false then hint(S.WHY[why] or why) return false end
	if type(why) == "string" then hint(why) end
	return true
end

function A.take(id)
	local ok, why = B.take(id)
	if not ok then return false, why end
	local v = B.view(id)
	return true, v and (v.kind == "k" and "You are on the hunt." or "Good. You find it under Yours.")
end
local sure
function A.back(id)
	local p = (U.own().plan or {})[id]
	if type(p) == "table" and (tonumber(p.gold) or 0) > 0 and not (sure == id and GetTime() < A.sureTill) then
		sure, A.sureTill = id, GetTime() + 6
		return true, "You have gold for this already. Give it back first, then press again."
	end
	sure = nil
	if U.track then U.track.stop(id) end
	local ok, why = B.putBack(id)
	local f = ok and (U.own().told or {})[id]
	if type(f) == "table" then f.on = nil end      -- (we left by ourselves: whoever takes it now was not "a moment faster")
	return ok, ok and (B.state(id) == "down" and "Put back. Its days were over, so it came down." or "Back on the board. No hard feelings.") or why
end
function A.there(id) return U.track and U.track.lead(id) or false, not U.track and "The arrow isn't here just now." or nil end
function A.vault(id) return U.track and U.track.vault(id) or false end
function A.tell(id) local v = B.view(id) if not v then return false, "gone" end return B.handIn(id, "t"), U.people.on(v.who) == false and short(v.who) .. " isn't on just now." or short(v.who) .. " knows. Meet, trade, and you are done." end
function A.done(id)
	local v = B.view(id)
	if not v then return false, "gone" end
	return B.handIn(id, v.kind == "k" and U.hunt and U.hunt.won(id) and "k" or "s"), short(v.who) .. " only has to say yes now."
end
-- a letter with what they asked for, or with the pay: we get it ready, the mailbox slip fills it in, the player presses Send
function A.letter(id)
	if U.pay then U.pay.plan(id, "m") end
	if U.track then U.track.mailbox(id) end
	return true, "Go to a mailbox. The letter is filled in for you there, and you press Send."
end
function A.agree(id)
	local v = B.view(id)
	local ok, why = B.agree(id)
	if ok and v and v.pay > 0 and not v.bank and U.page then U.page.show("pay", id) end
	return ok, why
end
function A.notyet(id) local v = B.view(id) local ok, why = B.notYet(id) return ok, ok and v and short(v.taker) .. (v.done == "m" and " hears that nothing came." or " hears that it isn't done yet.") or why end
function A.arrived(id) local ok, why = B.agree(id) if ok and U.page then U.page.show("pay", id) end return ok, why end
function A.pay(id) if U.page then U.page.show("pay", id) end return true end
function A.note(id) if U.page then U.page.show("note", id) end return true end
function A.close() if U.page then U.page.show(nil) end return true end
-- somebody is on it already: ask once more, in the same place
function A.down(id)
	local v = B.view(id)
	if v and v.taker and not (sure == id and GetTime() < A.sureTill) then
		sure, A.sureTill = id, GetTime() + 6
		return true, short(v.taker) .. " is on it already. Press again to take it down anyway."
	end
	sure = nil
	local ok, why = B.takeDown(id)
	if ok and U.page then U.page.show(nil) end
	return ok, ok and "Taken down." or why
end
function A.keep(id) local ok, why = B.keep(id) return ok, ok and "Another seven days." or why end
function A.own(id) local ok, why = B.payMyself(id) return ok, ok and "It is on the board. You pay when it is done." or why end
function A.hide(id) B.hide(id) return true, "Hidden for you. Everybody else still sees it." end      -- (the note stays open: one more press and it is back)
function A.unhide(id) B.hide(id, false) return true, "Back on the board for you." end
function A.showall() B.hidden(true) return true, "They are all back on the board for you." end
function A.seal(id) local v = B.view(id) local ok, why = B.officer(id, "y") return ok, ok and v and ("Sealed. %s note is on the board now."):format(v.mine and "Your" or short(v.who) .. "'s") or why end
function A.refuse(id) local v = B.view(id) local ok, why = B.officer(id, "n") return ok, ok and v and short(v.who) .. " is told kindly, and can still pay it themselves." or why end
-- the guild bank can't pay anybody: an officer takes the gold out, then trades or mails it. The slips do both parts with them
function A.payout(id)
	if not U.people.mayPay() then return false, "rank" end
	if U.pay then U.pay.payout(id) end
	if U.track then U.track.vault(id) end
	local v = B.view(id)
	return true, v and ("Take %s out of the guild bank, then trade or mail it to %s. A small paper beside the window tells you how."):format(S.money(v.pay), short(v.taker)) or nil
end
function A.got(id) local ok, why = B.gotPaid(id) return ok, ok and "Well done. That one is finished." or why end
function A.notgot(id) local v = B.view(id) A.whisper(id) return true, v and "Ask " .. short(S.whom(v)) .. "." .. ((v.how == "m" or v.how == "b") and " A letter can take an hour." or " Your whisper is ready.") or nil end
function A.whisper(id)
	local v = B.view(id)
	local to = v and S.whom(v)
	local f = ChatFrameUtil and ChatFrameUtil.SendTell or ChatFrame_SendTell
	if not (to and f) then return false, "refused" end
	return (pcall(f, to))
end
-- one line in guild chat, for everybody without Embertrace. Only ever on this press, and not twice within a minute.
local told = 0
function A.chat(id)
	local v, CI = B.view(id), C_ChatInfo or {}
	if not v then return false, "gone" end
	if GetTime() - told < 60 and told > 0 then return false, "One line a minute is enough. The guild has read it." end
	local send = CI.SendChatMessage or SendChatMessage
	if not send or CI.InChatMessagingLockdown and CI.InChatMessagingLockdown() then return false, "The game keeps chat shut just now. Try again after the fight." end
	if v.kind == "o" then
		local can = {}
		for i, s in ipairs(v.skills) do can[i] = s.name .. " " .. s.rank end
		local words = (#can > 0 and "I have " .. table.concat(can, " and ") .. ". " or "I can lend a hand. ") .. (v.say or "")
		if #words > 250 then words = words:sub(1, 250):gsub("[\192-\255][\128-\191]*$", "") end      -- (never half a letter)
		local ok = pcall(send, words, "GUILD")
		if not ok then return false, "refused" end
		told = GetTime()
		return true, "Said in guild chat."
	end
	local _, link = NR.itemInfo((v.kind == "b" or v.kind == "m") and U.things.item(v) or 0)
	local what = v.kind == "h" and (v.what == "x" and "a hand" or (v.title:gsub("^H", "h"))) or v.kind == "k" and "somebody for a hunt" or v.n .. " " .. (link or v.need)
	if not pcall(send, ("I need %s. %s for it%s."):format(what, v.pay == 0 and "My thanks" or S.money(v.pay), v.bank and ", from the guild bank" or ""), "GUILD") then return false, "refused" end
	told = GetTime()
	return true, "Said in guild chat."
end
