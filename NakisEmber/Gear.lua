-- Embertrace: is this item better for you? This is the small part that is always here: it knows what you
-- wear and when to ask. The stat weights, the comparing and the quest reward marks are NakisEmber_Gear,
-- loaded the first time a piece of gear is looked at, a quest offers a choice, or the Gear page opens
-- (the memory guard). Asking NR.gear for anything of theirs loads it.

local _, NR = ...
if NR.twin then return end
local U = {}
NR.gear = U

-- The tree we assume before any talent points are spent (the usual levelling one).
U.LEAD = { WARRIOR = 1, PALADIN = 3, HUNTER = 1, ROGUE = 2, PRIEST = 3, SHAMAN = 2, MAGE = 3, WARLOCK = 1, DRUID = 2 }

-- The tree with the most points in it, or nil before any are spent; `group`: which of your two talent sets (Talent.lua).
function U.talentTree(group) return NR.talent.tree(group) end
-- The talent set you play (1 or 2), and how many you have; nil where the game doesn't say.
function U.talentGroup() return NR.talent.group() end

local function worn(slot) return GetInventoryItemLink and GetInventoryItemLink("player", slot) or nil end
-- What makes two links the same thing: the item and its random suffix, not who linked it.
local function itemKey(link)
	local s = link:match("item:([%-%d:]+)")
	if not s then return link end
	local f = {}
	for v in (s .. ":"):gmatch("([^:]*):") do f[#f + 1] = v end
	local key = (f[1] or "") .. ":" .. (f[7] or "")
	for k = 1, tonumber(f[13]) or 0 do key = key .. ":" .. (f[13 + k] or "") end
	return key
end
U.itemKey = itemKey
-- The slot you wear this very item in, or nil.
function U.wears(link)
	if not link then return nil end
	local key = itemKey(link)
	for slot = 1, 19 do
		local w = worn(slot)
		if w and (w == link or itemKey(w) == key) then return slot end
	end
end

-- ---------------------------------------------------------------- gear you own but don't wear
-- The bank can only be read while it is open, so its gear (green or better) is noted then (NakisRoadChar.bankGear); a piece
-- that has left since is dropped by asking the game how many you still own. Read by U.progress and U.compareOff (NakisEmber_Gear).
local function eachIn(from, to, fn)
	local CT = C_Container
	if not (CT and CT.GetContainerItemLink and CT.GetContainerNumSlots) then return end
	for bag = from, to do
		local ok, n = pcall(CT.GetContainerNumSlots, bag)
		for slot = 1, ok and tonumber(n) or 0 do
			local link = CT.GetContainerItemLink(bag, slot)
			if link then fn(link) end
		end
	end
end
function U.eachOwned(fn)
	eachIn(0, 4, fn)
	for _, link in ipairs(NakisRoadChar and NakisRoadChar.bankGear or {}) do
		-- (more of it with the bank than without: taken out since, the bags or what you wear have it already)
		if NR.itemCountBank(link) > NR.itemCount(link) then fn(link) end
	end
end
function U.bankSeen() return NakisRoadChar and NakisRoadChar.bankGear ~= nil or false end
local bankOpen = false
local function noteBank(again)
	if not bankOpen or not NakisRoadChar then return end
	local list, waiting = {}, false
	local function keep(link)
		local name, _, q, lvl, _, _, _, _, loc = NR.itemInfo(link)
		if not name then waiting = true end
		if loc and loc ~= "" and loc:find("^INVTYPE") and loc ~= "INVTYPE_BAG" and q >= 2 and lvl then list[#list + 1] = link:match("|H(item:[^|]+)|h") or link end
	end
	local B = Enum and Enum.BagIndex      -- (the keyring is bag -1 now, and the bank begins past the reagent bag)
	eachIn(B and B.CharacterBankTab_1 or 6, B and B.CharacterBankTab_9 or 14, keep)
	NakisRoadChar.bankGear = list
	if rawget(U, "bankNoted") then U.bankNoted() end
	-- (the game sends an item it has not shown yet a moment later: look again, a few times at most)
	again = tonumber(again) or 0
	if waiting and again < 5 then C_Timer.After(1, function() noteBank(again + 1) end) end
end
NR.on("BANKFRAME_OPENED", function() bankOpen = true C_Timer.After(0.5, function() noteBank() end) end)
NR.on("PLAYERBANKSLOTS_CHANGED", function() noteBank(5) end)
NR.onBatch("bags", function() noteBank(5) end)      -- (what you put in or take out while it is open)
NR.on("BANKFRAME_CLOSED", function() bankOpen = false end)

-- ---------------------------------------------------------------- the rest, when first wanted
local function load()
	setmetatable(U, nil)                       -- asked once; the engine sets its own way to the Gear page
	NR.fetch("NakisEmber_Gear")
	return U.loaded
end
setmetatable(U, { __index = function(_, k) if load() then return U[k] end end })

local function wearable(link)
	local instant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
	if not instant then return true end
	local loc = select(4, instant(link))
	return loc ~= "" and loc ~= "INVTYPE_NON_EQUIP" and loc ~= "INVTYPE_NON_EQUIP_IGNORE" and loc ~= "INVTYPE_BAG"
end
NR.tips.provide("item", "upgrade", 10, function(ctx)
	if not NR.opt("upgrades") or not ctx.link or ctx.worn or not wearable(ctx.link) then return end
	local rows = U.gearRows
	return rows and rows(ctx)
end)

-- A quest window with rewards to choose from: the best one gets a mark (and a word when you hand in).
local function choice(say)
	if not NR.opt("upgrades") then return end
	if not rawget(U, "markRewards") and (GetNumQuestChoices and GetNumQuestChoices() or 0) < 2 then return end
	local markRewards = U.markRewards
	if markRewards then markRewards(say) end
end
NR.on("QUEST_DETAIL", function() choice(false) end)
NR.on("QUEST_COMPLETE", function() choice(true) end)
