-- Embertrace: packing for the road. What you carry to keep going (water, food, ammo, class reagents), said once it
-- runs low, and filled up again at a seller with one click of yours.
--   * Nothing to set up. It goes by your habits: only what you have carried yourself, and "your usual" is the most
--     you have carried of it (between a floor and a ceiling, so a windfall doesn't count).
--   * A mage who can conjure water or food is never told to buy it.
--   * Nothing is ever bought by itself. The price is on the button before you click it.
--   * Held from your first seller on (never at login), then read on the game's own bag pass. Nothing runs in between. No pop-up, no nudge to go
--     to town: one quiet line at the card's foot, and the list.
local NR = _G.EmbertracePackHost
if not NR then return end
local P = {}
NR.pack = P
P.loaded = true

P.FROM = 6             -- below this level nobody needs telling
P.LOW = 0.25           -- at or under this share of your usual, it is running low
P.TOPUP = 0.75         -- under this share, a seller's list offers to fill it
-- floor and ceiling of "your usual"
P.RANGE = { food = { 10, 40 }, drink = { 10, 40 }, ammo = { 400, 1000 }, reagent = { 1, 20 } }
-- what only a class's spells use up, and whose. Tracked once you have carried one, and offered only where it is sold
P.REAGENTS = { [17030] = "SHAMAN", [17057] = "SHAMAN", [17058] = "SHAMAN",                      -- ankh, scales, oil
	[17031] = "MAGE", [17032] = "MAGE", [17020] = "MAGE", [17056] = "MAGE PRIEST",               -- runes, powder, feather
	[17028] = "PRIEST", [17029] = "PRIEST", [21177] = "PALADIN", [17033] = "PALADIN",            -- candles, symbols
	[5140] = "ROGUE", [5530] = "ROGUE",                                                          -- powders
	[17021] = "DRUID", [17026] = "DRUID", [17034] = "DRUID", [17035] = "DRUID", [17036] = "DRUID",
	[17037] = "DRUID", [17038] = "DRUID" }                                                       -- berries, root, seeds
local CONJURE = { drink = 5504, food = 587 }
local SPELL = { food = 433, drink = 430 }          -- the game's "Food" and "Drink", in your own language

local CT = C_Container or {}
local function level() return UnitLevel and UnitLevel("player") or 1 end

local names = {}
local function spellName(id)
	if names[id] == nil then
		names[id] = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(id)
			or GetSpellInfo and GetSpellInfo(id) or false
	end
	return names[id]
end

local kinds = {}       -- [item] = "food" | "drink" | "reagent" | false
-- What an item is to this list. nil: the game has not told us about it yet (asked again next look).
function P.kindOf(id)
	local k = kinds[id]
	if k ~= nil then return k end
	local whose = P.REAGENTS[id]
	if whose then
		local class = UnitClass and select(2, UnitClass("player"))
		kinds[id] = class and whose:find(class, 1, true) and "reagent" or false
		return kinds[id]
	end
	local instant = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
	if not instant then return nil end
	local _, _, _, _, _, class, sub = instant(id)
	if class == nil then return nil end
	if class ~= 0 or sub ~= 5 then kinds[id] = false return false end
	local use = C_Item and C_Item.GetItemSpell or GetItemSpell
	local spell = use and use(id)
	if not spell then return nil end
	k = spell == spellName(SPELL.drink) and "drink" or spell == spellName(SPELL.food) and "food" or false
	kinds[id] = k
	return k
end

local function usable(id)
	local need = select(5, NR.itemInfo(id))
	return not need or need <= level()
end

local function wanted(kind)
	if kind == "drink" and UnitPowerMax and (UnitPowerMax("player", 0) or 0) <= 0 then return false end
	local spell = CONJURE[kind]
	return not NR.knows(spell)
end

local SHOOTS = { [2] = 2, [3] = 3, [18] = 2 }      -- bow, gun, crossbow: the kind of ammo each takes
-- Your ammo and how many. When the last one is shot the game empties the slot: the one you used last then stands
-- at none, as long as a weapon that takes it is in your hands.
local function ammo()
	local id = GetInventoryItemID and GetInventoryItemID("player", 0)
	local c = NakisRoadChar
	if id then
		if c then c.packAmmo = id end
		return id
	end
	local last = c and c.packAmmo
	local instant = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
	local gun = GetInventoryItemID and GetInventoryItemID("player", 18)
	if not (last and gun and instant) then return nil end
	local class, sub = select(6, instant(gun))
	if class ~= 2 or SHOOTS[sub] ~= select(7, instant(last)) then return nil end
	return last
end

-- [key] = how many you carry now. key: "food", "drink", "ammo", or a reagent's item number
function P.carried()
	local have = {}
	local slots, info = CT.GetContainerNumSlots or GetContainerNumSlots, CT.GetContainerItemInfo
	local itemID = CT.GetContainerItemID or GetContainerItemID
	local instant = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
	local mine = ammo()
	local arrows = mine and instant and select(7, instant(mine))     -- every arrow (or bullet) you carry counts
	if mine then have.ammo = 0 end
	if slots and info then
		for bag = 0, 4 do
			for slot = 1, slots(bag) or 0 do
				-- (the bare number first: a table of details is asked only for what is on the list)
				local id = itemID and itemID(bag, slot) or not itemID and (info(bag, slot) or {}).itemID
				if id then
					local key = P.kindOf(id)
					if key == "reagent" then key = id
					elseif key and not usable(id) then key = nil
					elseif not key and arrows then
						local _, _, _, _, _, class, sub = instant(id)
						if class == 6 and sub == arrows then key = "ammo" end
					end
					if key then
						local it = info(bag, slot)
						have[key] = (have[key] or 0) + (it and it.stackCount or 1)
					end
				end
			end
		end
	end
	return have
end

local function range(key) return P.RANGE[type(key) == "number" and "reagent" or key] end

-- Looks at your bags and keeps your habits. Returns what you carry.
function P.look()
	local c = NakisRoadChar
	local have = P.carried()
	P.have = have
	if not c then return have end
	c.pack = c.pack or {}
	c.packSeen = c.packSeen or {}
	for key, n in pairs(have) do
		if n > 0 then
			c.packSeen[key] = math.max(c.packSeen[key] or 0, n)
			local r = range(key)
			c.pack[key] = math.max(c.pack[key] or r[1], math.min(n, r[2]))
		end
	end
	return have
end

-- Every kind you carry by habit, with how it stands: { key, have, usual, low }
function P.standing()
	local out, c = {}, NakisRoadChar
	if level() < P.FROM or not (c and c.pack) then return out end
	local have = P.have or P.look()
	for key, usual in pairs(c.pack) do
		local mine = key ~= "ammo" or ammo() ~= nil
		if mine and wanted(key) then
			local n = have[key] or 0
			out[#out + 1] = { key = key, have = n, usual = usual, low = n <= usual * P.LOW }
		end
	end
	local order = { ammo = 1, drink = 2, food = 3 }
	table.sort(out, function(a, b)
		local x, y = order[a.key] or 4, order[b.key] or 4
		if x ~= y then return x < y end
		return tostring(a.key) < tostring(b.key)
	end)
	return out
end

function P.label(key)
	if key == "drink" then return "Water" end
	if key == "food" then return "Food" end
	if key == "ammo" then
		local id = ammo()
		local instant = C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant
		local sub = id and instant and select(7, instant(id))
		return sub == 2 and "Arrows" or sub == 3 and "Bullets" or "Ammo"
	end
	return NR.itemInfo(key) or "Reagents"
end

-- The running-low words for the card: the first thing low, how many are left, and how many others.
function P.alert()
	local first, others = nil, 0
	for _, s in ipairs(P.standing()) do
		if s.low then
			if first then others = others + 1 else first = s end
		end
	end
	if not first then return nil end
	local note = first.have == 0 and "none left" or ("%d left"):format(first.have)
	if others > 0 then note = ("%s, and %d more"):format(note, others) end
	return P.label(first.key) .. " running low", note, first.key
end

-- The card says the running-low words: drawn again whenever they change, whoever looked.
local told = ""
local function tell()
	local text, note = P.alert()
	local words = text and text .. note or ""
	if words ~= told then
		told = words
		if NR.window and NR.window.draw then NR.window.draw() end
	end
end

-- ---------------------------------------------------------------- the seller
local function goods(i)
	local f = C_MerchantFrame and C_MerchantFrame.GetItemInfo
	if f then
		local t = f(i)
		if not t then return nil end
		return t.name, t.texture, t.price, t.stackCount, t.numAvailable, t.isUsable ~= false, t.hasExtendedCost
	end
	if not GetMerchantItemInfo then return nil end
	local name, texture, price, batch, left, _, canUse, extended = GetMerchantItemInfo(i)
	return name, texture, price, batch, left, canUse ~= false, extended
end

local function itemAt(i)
	if GetMerchantItemID then return GetMerchantItemID(i) end
	local link = GetMerchantItemLink and GetMerchantItemLink(i)
	return link and tonumber(link:match("item:(%d+)"))
end

local function room()
	local free = NR.town and NR.town.freeSlots and NR.town.freeSlots()
	return free or 99
end

local function quiver()
	local free = CT.GetContainerNumFreeSlots or GetContainerNumFreeSlots
	for bag = 1, 4 do
		if free then
			local n, family = free(bag)
			if (family or 0) ~= 0 and (n or 0) > 0 then return true end
		end
	end
	return false
end

-- What this seller can fill, in the order it is listed: each { key, id, index, name, icon, have, usual, amount,
-- cost, per (the seller's batch), most (the most in one buy), why ("money" | "bags" when nothing can be bought) }
function P.offers()
	local out = {}
	if level() < P.FROM or not GetMerchantNumItems then return out end
	P.look()
	tell()
	local short = {}
	for _, s in ipairs(P.standing()) do
		if s.have < s.usual * P.TOPUP then short[s.key] = s end
	end
	if not next(short) then return out end
	local ammoId = ammo()
	local ammoSub = ammoId and select(7, (C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant)(ammoId))
	local best = {}
	for i = 1, GetMerchantNumItems() or 0 do
		local id = itemAt(i)
		local name, icon, price, batch, left, canUse, extended = goods(i)
		if id and name and price and price > 0 and canUse and not extended and left ~= 0 and usable(id) then
			local key = P.kindOf(id)
			if key == "reagent" then key = id end
			if ammoSub then
				local _, _, _, _, _, class, sub = (C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant)(id)
				if class == 6 and sub == ammoSub then key = "ammo" end
			end
			local s = key and short[key]
			if s then
				local need = select(5, NR.itemInfo(id)) or 0
				local was = best[key]
				if not was or need > was.need or need == was.need and price / math.max(1, batch or 1) < was.price / was.per then
					best[key] = { key = key, id = id, index = i, name = name, icon = icon, price = price,
						per = math.max(1, batch or 1), left = left, need = need, have = s.have, usual = s.usual }
				end
			end
		end
	end
	local money, free = GetMoney and GetMoney() or 0, room()
	for _, s in ipairs(P.standing()) do
		local o = best[s.key]
		if o then
			o.most = math.max(o.per, GetMerchantItemMaxStack and GetMerchantItemMaxStack(o.index) or o.per)
			local batches = math.ceil((o.usual - o.have) / o.per)
			if o.left and o.left > 0 then batches = math.min(batches, o.left) end
			local afford = math.floor(money / o.price)
			if afford < batches then batches, o.why = afford, "money" end
			if o.key ~= "ammo" or not quiver() then
				local fit = math.floor(free * o.most / o.per)
				if fit < batches then batches, o.why = fit, "bags" end
				free = free - math.ceil(math.max(0, batches) * o.per / o.most)
			end
			o.amount = math.max(0, batches) * o.per
			o.cost = math.max(0, batches) * o.price
			money = money - o.cost
			if o.amount > 0 then o.why = nil end
			out[#out + 1] = o
		end
	end
	return out
end

P.WAIT = 5             -- seconds a buy is waited for before the list offers that thing again
local function now() return GetTime and GetTime() or 0 end
-- Still on its way to your bags?
function P.coming(key)
	local a = P.asked and P.asked[key]
	if a and now() - a.at > P.WAIT then P.asked[key], a = nil, nil end
	return a ~= nil
end

-- how many of exactly this item are in your bags
local function count(id)
	local slots, itemID = CT.GetContainerNumSlots or GetContainerNumSlots, CT.GetContainerItemID or GetContainerItemID
	local info, n = CT.GetContainerItemInfo, 0
	for bag = 0, 4 do
		for slot = 1, slots and info and slots(bag) or 0 do
			if not itemID or itemID(bag, slot) == id then
				local it = info(bag, slot)
				if it and it.itemID == id then n = n + (it.stackCount or 1) end
			end
		end
	end
	return n
end
-- a seller that refused: the line comes back once the wait is over
local function lookAgain()
	if C_Timer and C_Timer.After then
		C_Timer.After(P.WAIT + 0.1, function() if P.shelf then P.shelf.refresh() end end)
	end
end
local mineNow = false
if hooksecurefunc and BuyMerchantItem then
	-- a buy of your own while ours is on its way: what arrives can no longer be told apart, so nothing is judged
	hooksecurefunc("BuyMerchantItem", function() if not mineNow then P.asked = {} end end)
end
local function send(a, n)
	local step = math.max(a.per, math.floor(a.most / a.per) * a.per)
	a.sent = a.sent + n
	while n > 0 do
		mineNow = true
		BuyMerchantItem(a.index, math.min(n, step))
		mineNow = false
		n = n - step
	end
end

-- One buy, asked for by your click. One batch goes first; the rest only once your bags show that batch arrived as
-- expected (so a game that counts a buy differently can cost one batch too much, never the whole line).
-- Returns how many were asked for.
function P.buy(o)
	if P.off or not BuyMerchantItem or not o or o.amount <= 0 or P.coming(o.key) then return 0 end
	-- worked out again now: your bags or purse may have changed since the list was drawn
	local fresh
	for _, f in ipairs(P.offers()) do if f.key == o.key then fresh = f end end
	if not fresh or fresh.id ~= o.id or fresh.amount <= 0 then return 0 end
	local amount = math.min(o.amount, fresh.amount)
	if (GetMoney and GetMoney() or 0) < math.ceil(amount / fresh.per) * fresh.price then return 0 end
	P.asked = P.asked or {}
	local a = { before = count(fresh.id), amount = amount, per = fresh.per, most = fresh.most,
		index = fresh.index, id = fresh.id, sent = 0, at = now() }
	P.asked[o.key] = a
	send(a, math.min(a.per, amount))
	lookAgain()
	return amount
end

-- After a buy, the bags are checked against what was asked. Far more than that means this game counts a buy
-- differently than expected: no more buying from here until you log in again, and it says so.
local function check()
	for key, a in pairs(P.asked or {}) do
		local got = count(a.id) - a.before                 -- (that very item: loot of another food is not ours)
		if now() - a.at > P.WAIT then
			P.asked[key] = nil                           -- (too old to tell a buy from loot)
		elseif got >= a.sent then
			-- a game that counts a buy in batches would send a batch for every single thing asked for
			if a.per > 1 and got > a.sent + a.per then
				P.asked[key], P.off = nil, true
				NR.say("that bought more than the list said. The list is switched off until you log in again. A seller takes things back for a short while.")
			elseif a.sent < a.amount and MerchantFrame and MerchantFrame:IsShown() and itemAt(a.index) == a.id then
				a.at = now()
				send(a, a.amount - a.sent)
				lookAgain()
			else
				P.asked[key] = nil
			end
		end
	end
end

-- ---------------------------------------------------------------- listening
local function looked()
	P.look()
	check()
	if P.shelf then P.shelf.refresh() end
	tell()
end
NR.onBatch("bags", looked)
NR.on("MERCHANT_SHOW", function() P.merchant() end)
NR.on("MERCHANT_CLOSED", function() if P.shelf then P.shelf.hide() end end)
function P.merchant()
	if P.shelf then P.shelf.open() end
end
NR.on("PLAYER_MONEY", function() if P.shelf then P.shelf.refresh() end end)
-- A habit fades. At each new session (the first seller after logging in), "your usual" moves a fifth of the way
-- toward the most you carried last time, never below the floor. What you haven't carried at all for five of them
-- is forgotten, until you carry it again.
P.FORGET = 5
local function fade()
	local c = NakisRoadChar
	if not (c and c.pack and c.packSeen) then return end
	c.packOut = c.packOut or {}
	for key, usual in pairs(c.pack) do
		local most = c.packSeen[key] or 0
		if most > 0 then
			c.packOut[key] = nil
			if most < usual then c.pack[key] = math.max(range(key)[1], math.ceil(usual - (usual - most) * 0.2)) end
		else
			c.packOut[key] = (c.packOut[key] or 0) + 1
			if c.packOut[key] >= P.FORGET then c.pack[key], c.packOut[key] = nil, nil end
		end
	end
	c.packSeen = {}
end
function P.start()
	fade()
	looked()
end
