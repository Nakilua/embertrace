-- Prices.lua: our own prices from the auction house, for people without Auctionator.
--
-- One small button on the auction house's window, "Get prices". On your click, and only then, the game
-- is asked for its whole list (C_AuctionHouse.ReplicateItems, made for this; it answers about once every 15
-- minutes for an account). The list is read a few rows a frame, and the lowest price for one of each
-- thing is kept. Nothing is searched, bought, bid on or posted, and with Auctionator on there is no button.
--
-- The prices live in this folder's own saved file, so they cost nothing at login. A price is looked up in
-- text, never unpacked: 64 short pages a realm and side, item % 64 says which, each entry
-- "id.copper.listed.minute;" in base 36.
local NR = _G.EmbertracePricesHost
if not NR then return end
local F = NR.farm
local P = { WAIT = 15 * 60, ANSWER = 45, KEEP = 30 * 86400, PAGES = 64, MS = 4, ROWS = 400, AHEAD = 50 }
F.scan = P

local b36, floor = F.b36, math.floor
local function now() return (GetServerTime and GetServerTime()) or (time and time()) or 0 end
local function saved()
	if type(NakisRoadPrices) ~= "table" then NakisRoadPrices = {} end
	return NakisRoadPrices
end

-- ---------------------------------------------------------------- the book of prices
-- A realm's two sides have an auction house each. (The goblins' own, in Booty Bay, Gadgetzan and Everlook, is a third
-- with few things in it: its prices would only mislead, so there is no button there and nothing is kept.)
local GOBLINS = { [1434] = true, [1446] = true, [1452] = true }
function P.goblins()
	local ok, map = pcall(function() return C_Map.GetBestMapForUnit("player") end)
	return ok and GOBLINS[NR.tips.read(map) or 0] or false
end
local mine
local function book()
	if mine then return mine end
	local who = F.house()
	local key = who or "?-?"
	local all = saved()
	local b = all[key]
	if type(b) ~= "table" then b = {} end
	if type(b.p) ~= "table" then b.p = {} end
	if who then all[key], mine = b, b end          -- (asked before the game knows who you are: nothing is written down)
	return b
end
local fresh = {}                          -- [id] = { copper, listed, when }: seen while you browse, written down when the window closes
local function entry(id, copper, listed, at)
	return id .. "." .. b36(copper) .. "." .. b36(listed or 0) .. "." .. b36(floor(at / 60)) .. ";"
end

-- What one last went for here, how many were up, and how many seconds ago that was.
function F.seen(id)
	local n = fresh[id]
	if n then return n[1], n[2], math.max(0, now() - n[3]) end
	return F.readPrice(book().p[id % P.PAGES], id)
end

-- One page written again: what it held, less what is newly seen and what is too old to be worth keeping.
local function write(page, new)
	local out, oldest = { "" }, floor((now() - P.KEEP) / 60)
	for id, rest, m in (type(page) == "string" and page or ""):gmatch("(%d+)(%.%w+%.%w+%.(%w+));") do
		if not new[tonumber(id)] and (tonumber(m, 36) or 0) > oldest then out[#out + 1] = id .. rest .. ";" end
	end
	for id, n in pairs(new) do out[#out + 1] = entry(id, n[1], n[2], n[3]) end
	return #out > 1 and ";" .. table.concat(out) or nil
end

-- What your crafts take and make, copied into the settings (F.mats): the card picks a craft by its price at login,
-- long before this folder is wanted.
local function pocket()
	local who = F.house()
	if not who then return end
	local new, prof = {}, NR.prof
	local function want(id, plan)
		if not id or plan.vendor and plan.vendor[id] then return end
		local c, l, age = F.seen(id)
		if not c then return end
		local k = id % 16
		new[k] = new[k] or {}
		new[k][id] = { c, l, now() - age }
	end
	for line, p in pairs(prof and prof.professions() or {}) do
		local plan = prof.plan(line)
		for _, r in pairs(plan and plan.recipes or {}) do
			if r[6] > p.rank and r[2] <= p.rank + P.AHEAD then      -- (what still gives points, now or soon: it is held from login on)
				want(r[8], plan)
				local mats = rawget(r, "mats")
				if mats then for id in mats:gmatch("(%d+):") do want(tonumber(id), plan) end
				else for _, m in ipairs(r[9] or {}) do want(m[1], plan) end end
			end
		end
	end
	local s = F.store()
	local old = type(s.mats) == "table" and s.mats.who == who and s.mats or {}
	s.mats = { who = who }
	for k = 0, 15 do s.mats[k] = write(old[k], new[k] or {}) end      -- (another character's crafts here stay)
end

-- A price the game's own window showed while you browsed. (Farm.lua keeps the farm goods itself)
function F.glimpse(id, copper, listed)
	if P.goblins() then return end
	fresh[id] = { copper, listed, now() }
end
local function keepFresh()
	if not next(fresh) then return end
	local by = {}
	for id, n in pairs(fresh) do
		local k = id % P.PAGES
		by[k] = by[k] or {}
		by[k][id] = n
	end
	local p = book().p
	for k, new in pairs(by) do p[k] = write(p[k], new) end
	fresh = {}
	pocket()
	F.store().book = true
end
P.keepFresh = keepFresh

-- ---------------------------------------------------------------- reading the list
local AH = C_AuctionHouse
-- P.state: nil | "asking" | "reading" | "saving"; P.said: how the last one ended, for the line beside the button
local reader = CreateFrame("Frame")
reader:Hide()
local at, rows, found, turn = 0, 0, nil, 0
local draw, count                          -- the button's line; its wait, counted down

function P.can() return AH and type(AH.ReplicateItems) == "function" and type(AH.GetNumReplicateItems) == "function"
	and type(AH.GetReplicateItemInfo) == "function" and not NR.auction.on() end
-- How many seconds until the game would answer again.
function P.left()
	local asked = saved().asked
	if type(asked) ~= "number" then return 0 end
	local gone = now() - asked
	return gone >= 0 and gone < P.WAIT and P.WAIT - gone or 0
end

local function finish(said)
	P.state, P.said, P.late, found = nil, said, said == "no", nil
	reader:Hide()
	if not P.late then reader:UnregisterEvent("REPLICATE_ITEM_LIST_UPDATE") end      -- (a slow answer is still welcome while you stand there)
	count()
end
local function total()
	local ok, n = pcall(AH.GetNumReplicateItems)
	return ok and type(n) == "number" and n or 0
end

-- One row: what one of it costs. A row with only a bid on it has no price.
local function take(i)
	local ok, _, _, count, _, _, _, _, _, _, buyout, _, _, _, _, _, _, id = pcall(AH.GetReplicateItemInfo, i)
	local read = NR.tips.read
	id, buyout, count = read(id), read(buyout), read(count)
	if not ok or type(id) ~= "number" or id <= 0 or type(buyout) ~= "number" or buyout <= 0 then return end
	count = type(count) == "number" and count > 0 and count or 1
	local each = math.max(1, floor(buyout / count))
	local page = found[id % P.PAGES]
	if not page then page = {} found[id % P.PAGES] = page end
	local n = page[id]
	if not n then
		page[id] = { each, count, P.when }
		P.things = P.things + 1
	else
		if each < n[1] then n[1] = each end
		n[2] = n[2] + count
	end
end

local clock = debugprofilestop or function() return 0 end
local function step()
	local t0 = clock()
	if P.state == "reading" then
		for n = 1, P.ROWS do
			if at >= rows then break end
			take(at)
			at = at + 1
			if n % 20 == 0 and clock() - t0 >= P.MS then break end
		end
		P.read, P.of = at, rows
		if at >= rows then
			if P.things == 0 then return finish("none") end
			P.state, turn = "saving", 0
			P.pages = {}
		end
	elseif P.state == "saving" then
		local old = book().p
		for _ = 1, 4 do
			if turn < P.PAGES then
				P.pages[turn] = write(old[turn], found[turn] or {})
				turn = turn + 1
			end
		end
		if turn >= P.PAGES then                     -- all of it at once: half a book is never left behind
			local b = book()
			b.p, b.t, P.pages = P.pages, P.when, nil
			fresh = {}
			F.store().book = true
			pocket()
			finish("done")
			if NR.auction.moved then NR.auction.moved() end
			return
		end
	end
	draw()
end
reader:SetScript("OnUpdate", step)

reader:SetScript("OnEvent", function(_, event)
	if event ~= "REPLICATE_ITEM_LIST_UPDATE" then return end
	if P.state == "asking" or P.late then
		rows, at = total(), 0
		if rows == 0 then return end                 -- (it may say so before the list is there; the wait below ends it)
		P.state, P.things, P.when, P.late, found = "reading", 0, now(), false, {}
		P.read, P.of = 0, rows
		saved().asked = now()
		reader:Show()
		draw()
	elseif P.state == "reading" then
		rows = math.max(rows, total())               -- more of it has come
	end
end)

local try = 0
function P.go()
	if P.state or not P.can() or not NR.auction.open() or P.left() > 0 then return false end
	try = try + 1
	local this = try
	P.state, P.said, P.late = "asking", nil, false
	reader:RegisterEvent("REPLICATE_ITEM_LIST_UPDATE")
	draw()
	if not pcall(AH.ReplicateItems) then finish("no") return false end
	C_Timer.After(P.ANSWER, function() if this == try and P.state == "asking" then finish("no") end end)
	return true
end
-- The window closed. A list half read says too high a price for some things, so it is dropped; one that is read
-- through is still written down.
function P.stop()
	if P.state == "asking" or P.state == "reading" then finish("cut") elseif P.late then finish(nil) end
	keepFresh()
end

-- ---------------------------------------------------------------- the button
local function big(n) return (tostring(n):reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")) end
local function mins(s) return math.max(1, math.ceil(s / 60)) end
local function ago(s)
	if s < 90 then return "just now" end
	if s < 3600 then return mins(s) .. " min ago" end
	if s < 86400 then local h = floor(s / 3600) return h == 1 and "an hour ago" or h .. " hours ago" end
	local d = floor(s / 86400)
	return d == 1 and "a day ago" or d .. " days ago"
end
-- The one line beside the button.
function P.line()
	local left = P.left()
	local again = left > 0 and ("Again in %d min."):format(mins(left)) or nil
	if P.state == "asking" then return "Asking for the list..." end
	if P.state == "reading" then return ("Reading %s of %s"):format(big(P.read), big(P.of)) end
	if P.state == "saving" then return "Saving..." end
	if P.said == "done" then return ("%s prices saved."):format(big(P.things)) .. (again and " " .. again or "") end
	if P.said == "no" then return "No answer. Try again in a few minutes." end
	if P.said == "none" then return "Nothing for sale right now." end
	if P.said == "cut" then return "Stopped early, nothing saved." .. (again and " " .. again or "") end
	local t = book().t
	local age = type(t) == "number" and "Prices from " .. ago(math.max(0, now() - t)) or nil
	if again then return age and age .. ". " .. again or again end
	return age or "Reads what everything costs here"
end

local b
function draw()
	if not (b and b:IsShown()) then return end
	b:SetEnabled(not P.state and P.left() == 0)
	b.say:SetText(P.line())
end

local function make(host)
	-- it belongs to the list you browse: on one item's own page the game's Buyout button stands in this corner
	local list = host.BrowseResultsFrame
	b = CreateFrame("Button", nil, type(list) == "table" and list or host, "UIPanelButtonTemplate")
	b:SetSize(96, 22)
	b:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", -8, 4)
	b:SetText("Get prices")
	if b.SetMotionScriptsWhileDisabled then b:SetMotionScriptsWhileDisabled(true) end
	b.say = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	b.say:SetPoint("RIGHT", b, "LEFT", -8, 0)
	b.say:SetJustifyH("RIGHT")
	b:SetScript("OnClick", function() P.go() end)
	b:SetScript("OnEnter", function(self)
		NR.tips.box(self, function(t)
			t.title("Get prices")
			t.line("Embertrace reads what everything costs here, so its tooltips and pages can tell you.")
			t.line("It only looks. It never buys or sells.")
			t.line("Works once every 15 minutes.", "hint")
		end, "above")
	end)
	b:SetScript("OnLeave", function() NR.tips.leave() end)
	P.button = b
end
-- The wait counts down only while the button is on screen.
local ticking = false
function count()
	draw()
	if ticking or not (b and b:IsShown() and NR.auction.open()) or P.left() == 0 then return end
	ticking = true
	C_Timer.After(20, function() ticking = false count() end)
end
function P.show()
	local host = rawget(_G, "AuctionHouseFrame")
	if not (host and P.can()) or P.goblins() then if b then b:Hide() end return end
	if not b then make(host) end
	b:Show()
	if not P.state and P.said ~= "cut" then P.said = nil end
	count()
end

NR.on("AUCTION_HOUSE_CLOSED", P.stop)
NR.on("PLAYER_LOGOUT", keepFresh)
