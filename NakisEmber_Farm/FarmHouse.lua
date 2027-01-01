-- Embertrace Farming (loaded on demand): handing Auctionator a list, and what to do at the auction house.
-- The card's two lines while its window is open (Wants.lua) and every "look it up" come here through
-- NR.auction (NakisEmber/Auction.lua); nothing here runs before one of them is wanted.

local NR = _G.EmbertraceFarmHost
if not (NR and NR.farm and NR.auction) then return end
local H = NR.auction
local ask, positive = H.ask, H.positive
H.LIST = "Embertrace"
H.SELL = 100                 -- copper: under this much more than a vendor pays, a stack is not worth the walk

-- ---------------------------------------------------------------- handing it a list
-- rows: { { name = , n = how many are still to buy } }
local function term(name, n)
	local t = ask("ConvertToSearchString", { searchString = name, isExact = true, quantity = n and n > 0 and n or nil })
	return type(t) == "string" and t or name
end
local function search(rows)
	local terms, names = {}, {}
	for i, r in ipairs(rows) do
		terms[i] = { searchString = r.name, isExact = true, quantity = r.n and r.n > 0 and r.n or nil }
		names[i] = r.name
	end
	for _, how in ipairs({ "MultiSearchAdvanced", "MultiSearchExact", "MultiSearch" }) do
		if select(2, ask(how, how == "MultiSearchAdvanced" and terms or names)) then return true end
	end
end
-- Hands them over: searched at once with the auction house open, else kept there as a shopping list
-- called `list` (it takes the place of the last one of that name). Returns "searched", "kept", or nil when it would not have them.
function H.send(rows, list)
	if #rows == 0 or not H.on() then return nil end
	local terms = {}
	for i, r in ipairs(rows) do terms[i] = term(r.name, r.n) end
	-- (with the window open a kept list is searched too, so it is one or the other: never two searches at once)
	if H.open() and search(rows) then return "searched" end
	return select(2, ask("CreateShoppingList", list or H.LIST, terms)) and "kept" or nil
end

-- One thing: looked for at once, or put on our list in Auctionator beside what is there already.
function H.find(name, n)
	if type(name) ~= "string" or not H.on() then return nil end
	if H.open() and search({ { name = name, n = n } }) then return "searched" end
	local terms = {}
	local there = ask("GetShoppingListItems", H.LIST)
	for _, t in ipairs(type(there) == "table" and there or {}) do
		local was = type(t) == "string" and ask("ConvertFromSearchString", t)
		was = type(was) == "table" and type(was.searchString) == "string" and was.searchString or t
		if type(t) == "string" and was:gsub('^"(.*)"$', "%1") ~= name then terms[#terms + 1] = t end
	end
	terms[#terms + 1] = term(name, n)
	return select(2, ask("CreateShoppingList", H.LIST, terms)) and "kept" or nil
end
-- What became of it, in the chat. `what`: "Silk Cloth", or nil for a whole list.
function H.tell(did, what, list)
	NR.say(did == "searched" and ("Auctionator is looking for %s."):format(what or "your list")
		or did == "kept" and ("%s in Auctionator now, under Shopping: %s."):format(what and what .. " is" or "Your list is", list or H.LIST)
		or ("Auctionator didn't take %s."):format(what or "the list"))
end

-- ---------------------------------------------------------------- at the auction house
-- What the quests in your log still want that is sold here: { name, n, cost }, worked out once and
-- again when your bags, quests or the prices move. Only what has an auction price is told: a thing
-- that can't be sold never has one.
local QL = NR.questLog
local buys, sells, asked, unnamed          -- asked: what your log wants brought, bought here or not
local function each(fn)
	local top = QL.GetNumQuestLogEntries and QL.GetNumQuestLogEntries() or 0
	for i = 1, top do
		local info = QL.GetInfo and QL.GetInfo(i)
		if type(info) == "table" and info.questID and not info.isHeader then fn(info.questID) end
	end
end
-- (a vendor has it: nobody buys that here. The tooltips' own facts know every seller)
local function stocked(id)
	for _, p in pairs(NR.profs or {}) do if p.vendor and p.vendor[id] then return true end end
	local T = NR.tips and NR.tips.facts and NR.tips.facts()
	if not (T and T.from) then return end
	local _, how = T.from(id)
	return how == "v" or how == "V"
end
local function wanted(q)
	local K, F = NR.keep, NR.farm
	local ids = K and K.bringsOf(q)
	local objs = ids and QL.GetQuestObjectives and QL.GetQuestObjectives(q)
	for _, id in ipairs(objs and ids or {}) do
		local name = NR.itemInfo(id)
		asked[id] = true
		if not name then unnamed = unnamed or {} unnamed[id] = true end
		local one = name and F.price(id, true)
		if one and stocked(id) then one = nil end
		for _, o in ipairs(one and objs or {}) do
			local text = NR.tips.read(o.text)
			-- ("3/10 Silk Cloth": the whole name, so Silk Cloth is never read out of Bolt of Silk Cloth)
			local what = type(text) == "string" and NR.goalItem(text)
			if what == name then
				local b = buys[id]
				if not b then
					b = { id = id, name = name, one = one, all = 0, got = NR.itemCountBank(id) }
					buys[id], buys[#buys + 1] = b, b
				end
				b.all, b.got = b.all + (o.numRequired or 1), math.max(b.got, o.numFulfilled or 0)
			end
		end
	end
end
-- Two quests that want the same thing count it each for itself: here it is all they want, less all you
-- have (your bank too).
local function sum()
	for k = #buys, 1, -1 do
		local b = buys[k]
		b.n = b.all - b.got
		b.cost = b.n * b.one
		if b.n > 0 then buys.cost = buys.cost + b.cost else buys[b.id] = nil table.remove(buys, k) end
	end
end
-- (what its box calls an upgrade for you, or your second spec's best, is never told to be sold)
local function upgrade(id, link)
	local U = NR.gear
	local loc = select(9, NR.itemInfo(id))
	if not (U and link and loc and loc ~= "" and loc ~= "INVTYPE_BAG" and NR.opt("upgrades") and U.gearRows) then return end
	local ctx = { link = link, id = id }
	pcall(U.gearRows, ctx)
	return ctx.upgrade
end
local function bags()
	local C, F, K = C_Container, NR.farm, NR.keep
	if not (C and C.GetContainerItemInfo and C.GetContainerNumSlots) then return end
	for bag = 0, 4 do
		for slot = 1, C.GetContainerNumSlots(bag) or 0 do
			local ok, it = pcall(C.GetContainerItemInfo, bag, slot)
			local id = ok and type(it) == "table" and not it.isBound and it.itemID
			if id and not asked[id] and not (K and K.why(id)) then
				local where, ah, vend = F.verdict(id)
				if where == "auction" then
					local exact = positive((ask("GetAuctionPriceByItemLink", it.hyperlink)))      -- ("of the Bear" has a price of its own)
					if exact then ah = math.min(ah, math.floor(exact * (1 - F.CUT))) end
					local n = it.stackCount or 1
					local gain = (ah - (vend or 0)) * n
					if gain >= H.SELL and not upgrade(id, it.hyperlink) then
						local s = sells[id]
						if not s then
							s = { id = id, name = it.itemName or NR.itemInfo(id) or "Something", n = 0, worth = 0 }
							sells[id], sells[#sells + 1] = s, s
						end
						s.n, s.worth = s.n + n, s.worth + ah * n
						sells.gain = sells.gain + gain
					end
				end
			end
		end
	end
	table.sort(sells, function(a, b) if a.worth ~= b.worth then return a.worth > b.worth end return a.id < b.id end)
end
-- Fills both lists; returns the items whose name was still missing ({ [id] = true }), or nil.
function H.work(b, s)
	buys, sells, asked, unnamed = b, s, {}, nil
	each(wanted) sum() bags()
	return unnamed
end
