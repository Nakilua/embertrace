-- Auction.lua: the one way Embertrace talks to Auctionator.
-- Its prices come first everywhere (Farm.lua F.price); what is still to
-- buy goes to its Shopping tab; and at the auction house the card says what your quests still want from
-- there and what in your bags sells for more there than at a vendor (Wants.lua shows both lines).
-- Only its shared functions for other addons are used (Auctionator.API.v1), none of its code, and every
-- call is wrapped: without it, or with one that lacks a function, all of this falls quiet and the
-- rest works as before. Embertrace never buys, bids or posts anything: that stays your own click.

local _, NR = ...
if NR.twin then return end
local H = {}
NR.auction = H

H.ME = "Embertrace"

local function api()
	local v1 = type(Auctionator) == "table" and type(Auctionator.API) == "table" and Auctionator.API.v1
	return type(v1) == "table" and v1 or nil
end
-- One of its functions, called: what it answers, or nil when it has none or it went wrong. `ok` second.
function H.ask(name, ...)
	local v1 = api()
	local f = v1 and v1[name]
	if type(f) ~= "function" then return nil, false end
	local ok, a = pcall(f, H.ME, ...)
	if ok then return a, true end
	return nil, false
end
local ask = H.ask
local function can(name) local v1 = api() return v1 and type(v1[name]) == "function" or false end

function H.on() return api() ~= nil end
-- It can be handed something to look for.
function H.takes() return can("CreateShoppingList") or can("MultiSearchAdvanced") or can("MultiSearchExact") or can("MultiSearch") end

function H.positive(v) return type(v) == "number" and v > 0 and v < 1e10 and v or nil end      -- (a million gold: nobody pays that)
local positive = H.positive
-- What it last saw one go for, and how many seconds ago.
function H.price(id)
	local p = positive((ask("GetAuctionPriceByItemID", id)))
	if not p then return nil end
	local days = ask("GetAuctionAgeByItemID", id)
	return p, type(days) == "number" and days * 86400 or nil
end

-- ---------------------------------------------------------------- the auction house's window
local open = false
function H.open() return open end

-- ---------------------------------------------------------------- handing it a list
-- H.send(rows, list), H.find(name, n) and H.tell(did, what, list): on a click only, so they sit in the farm
-- folder too (FarmHouse.lua puts its own in the place of these).
for _, k in ipairs({ "send", "find", "tell" }) do
	local function first(...)
		if NR.farm and NR.farm.load() and H[k] ~= first then return H[k](...) end
	end
	H[k] = first
end
function H.go(name, n) H.tell(H.find(name, n), name) end
H.LABEL = "Look it up in Auctionator"
-- Worth a "look it up": Auctionator is there and the thing can be sold to other players.
function H.canLook(id)
	if not (id and H.takes()) then return false end
	if select(12, NR.itemInfo(id)) == 12 then return false end      -- a quest item
	local bind = select(14, NR.itemInfo(id))
	return bind ~= 1 and bind ~= 4                                  -- (binds when picked up)
end

-- ---------------------------------------------------------------- at the auction house
-- What the quests in your log still want that is sold here, and what in your bags brings more here than
-- at a vendor. Worked out in the farm folder (FarmHouse.lua), first loaded when the window opens; done
-- once, and again when your bags, quests or the prices move.
local buys, sells, stale, unnamed = { cost = 0 }, { gain = 0 }, true, nil      -- unnamed: { [id] = true }, names the game has yet to send
local function wipe(t) for k in pairs(t) do t[k] = nil end end
local function fresh()
	if not stale then return end
	stale, unnamed = false, nil
	wipe(buys) wipe(sells)
	buys.cost, sells.gain = 0, 0
	if NR.farm and NR.farm.load() and H.work then unnamed = H.work(buys, sells) end
end
function H.buys() if open then fresh() return buys end end
function H.sells() if open then fresh() return sells end end
-- Your quests' list, handed over.
H.QUESTS = "Embertrace quests"
function H.sendQuests()
	local list = H.buys()
	if list and #list > 0 then H.tell(H.send(list, H.QUESTS), nil, H.QUESTS) end      -- (the window closed under the click: nothing)
end

-- ---------------------------------------------------------------- what moves it
local function redraw() if NR.window and NR.window.draw then NR.window.draw() end end
-- (a moment later: by then your quests, bags and crafts have all been read again, whichever came first)
local soon = false
local function moved()
	if not open or soon then return end
	soon = true
	C_Timer.After(0, function()
		soon = false
		if open then stale = true redraw() end
	end)
end
NR.onBatch("bags", moved)
NR.onBatch("quests", moved)
local named = false
NR.on("GET_ITEM_INFO_RECEIVED", function(id, ok)              -- a name we were short of has come
	if not (open and unnamed and unnamed[id]) or ok == false or named then return end
	named = true
	C_Timer.After(1, function() named = false if unnamed then moved() end end)
end)
NR.on("AUCTION_HOUSE_SHOW", function() open, stale = true, true redraw() end)
NR.on("AUCTION_HOUSE_CLOSED", function()
	if not open then return end      -- (the game says it twice)
	open, stale = false, true
	wipe(buys) wipe(sells)
	redraw()
end)
-- Auctionator says when its prices moved (a scan, a search): the pages and the lines follow, once a burst. (Our own "Get prices" too)
local waiting = false
function H.moved()
	waiting = false
	if NR.farm then NR.farm.rev = NR.farm.rev + 1 end
	moved()
	local B = NR.book
	if B and B.isOpen and (B.isOpen("farm") or B.isOpen("profs")) then B.redraw() end
end
NR.on("PLAYER_LOGIN", function()
	ask("RegisterForDBUpdate", function()
		if waiting then return end
		waiting = true
		C_Timer.After(1, H.moved)
	end)
end)
