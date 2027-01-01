-- Embertrace: the small chores.
--   * at a vendor: sells your grey items (a setting), and repairs (a setting, off unless
--     you turn it on) or tells you what a repair would cost here
--   * out in the world: one quiet line on the card when your bags are nearly full or your
--     gear is nearly broken, so the next vendor isn't a surprise
-- Bags are read on the batched bag pass, gear when the game says durability changed.

local _, NR = ...
if NR.twin then return end
local T = {}
NR.town = T

T.FEW_SLOTS = 3       -- warn at this many free slots or fewer
T.WORN = 0.30         -- warn when the most worn piece is at or under this

local CT = C_Container or {}
local slotsIn = CT.GetContainerNumSlots or GetContainerNumSlots
local freeIn = CT.GetContainerNumFreeSlots or GetContainerNumFreeSlots

function T.freeSlots()
	if not freeIn then return end
	local free = 0
	for bag = 0, 4 do
		local n, family = freeIn(bag)
		if (family or 0) == 0 then free = free + (n or 0) end      -- a quiver or a soul bag holds nothing else
	end
	return free
end

-- The most worn piece of gear you have on, 0 to 1.
function T.durability()
	if not GetInventoryItemDurability then return end
	local worst
	for slot = 1, 18 do
		local cur, max = GetInventoryItemDurability(slot)
		if cur and max and max > 0 then
			local f = cur / max
			if not worst or f < worst then worst = f end
		end
	end
	return worst
end

-- Works out the line for the card. Returns true if it changed.
function T.check()
	local parts = {}
	local free = T.freeSlots()
	T.free = free                                -- (what the card's bottom line tells of: Wants.lua)
	if free and free <= T.FEW_SLOTS then
		parts[#parts + 1] = free == 0 and "Bags full" or ("Bags: %d free"):format(free)
	end
	local worn = T.durability()
	T.worn = worn
	if worn and worn <= T.WORN then
		parts[#parts + 1] = ("Gear at %d%%"):format(math.floor(worn * 100 + 0.5))
	end
	local text = #parts > 0 and (table.concat(parts, "  ·  ") .. "  ·  stop at the next vendor") or nil
	if text == T.alert then return false end
	T.alert = text
	return true
end

function T.money(copper)
	copper = math.floor(copper or 0)
	local g, s, c = math.floor(copper / 10000), math.floor(copper % 10000 / 100), copper % 100
	if g > 0 then return ("%dg %ds"):format(g, s) end
	if s > 0 then return ("%ds %dc"):format(s, c) end
	return ("%dc"):format(c)
end

-- Sells every grey item that has a price. Returns how many stacks and for how much. (count: only looks)
function T.sellJunk(count)
	local info, use = CT.GetContainerItemInfo, CT.UseContainerItem or UseContainerItem
	if not (slotsIn and info and use) then return 0, 0 end
	local stacks, total = 0, 0
	for bag = 0, 4 do
		for slot = 1, slotsIn(bag) or 0 do
			local it = info(bag, slot)
			if type(it) == "table" and it.quality == 0 and not it.hasNoValue and not it.isLocked
				and not (NR.keep and NR.keep.why(it.itemID or it.hyperlink)) then   -- never a road item
				local price = it.hyperlink and select(11, NR.itemInfo(it.hyperlink)) or 0
				if price and price > 0 then
					if not count then use(bag, slot) end
					stacks = stacks + 1
					total = total + price * (it.stackCount or 1)
				end
			end
		end
	end
	return stacks, total
end

-- Packing for the road (water, food, ammo, reagents) is NakisEmber_Pack, held from your first seller on, never at
-- login (the memory there is nearly full).
function T.pack()
	if NR.pack then return true end
	NR.fetch("NakisEmber_Pack")
	if NR.pack then NR.pack.start() end
	return NR.pack and true or false
end
NR.on("MERCHANT_SHOW", function()
	if not NR.pack and T.pack() then NR.pack.merchant() end
end)

NR.on("MERCHANT_SHOW", function()
	if IsShiftKeyDown and IsShiftKeyDown() then return end    -- Shift: leave it all to you
	if NR.opt("sellJunk") then
		local stacks, total = T.sellJunk()
		if stacks > 0 then NR.say(("sold %d grey item%s for %s."):format(stacks, stacks == 1 and "" or "s", T.money(total))) end
	elseif not NR.forUs() and not NakisRoadSettings.saidJunk and T.sellJunk(true) > 0 then      -- offered once, at the first seller with greys in your bags
		NakisRoadSettings.saidJunk = true
		NR.say("You have some grey items. Most of those are only good for selling, and I can do that for you at every shop. Just switch on Sell my grey items in Settings, under Tooltips and shopping.")
	end
	if CanMerchantRepair and CanMerchantRepair() and GetRepairAllCost then
		local cost, can = GetRepairAllCost()
		if cost and cost > 0 then
			if NR.opt("autoRepair") and can and RepairAllItems then
				RepairAllItems()
				NR.say(("repaired everything for %s."):format(T.money(cost)))
			else
				NR.say(("Your gear has taken some damage, and a full repair here costs %s."):format(T.money(cost)))
			end
		end
	end
end)

-- only the card says it ("Bags: 3 free"), so a change is a redraw of the card, never a new
-- plan: near-full bags planned the whole route again on every loot (looting hitches)
local function look()
	if T.check() and NR.window and NR.window.draw then NR.window.draw() end
end
NR.onBatch("bags", look)
NR.noisy("UPDATE_INVENTORY_DURABILITY", "gear")
NR.onBatch("gear", look)
NR.on("MERCHANT_CLOSED", look)
NR.on("PLAYER_LOGIN", function() C_Timer.After(2, look) end)
