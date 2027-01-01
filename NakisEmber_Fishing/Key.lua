-- The one button: every press does one thing, whichever comes next. Your fishing gear, a lure, the cast, and while the
-- line is out the same key is the game's own Interact key, which reels in. The game allows no more than that: it never
-- tells an addon of a bite, and nothing here ever acts without a press.
-- The ring (Ring.lua) dresses and places the buttons. PreClick, PostClick and OnHide are ours: the rest is the ring's.
-- In a fight nothing is touched: keys, buttons and settings go back just before it and are taken up again after.
local NR = _G.EmbertraceFishingHost
if not NR or not NR.kit then return end
local F = NR.fishing
local J = F.j or {}
F.j = J
local Y = {}
J.key = Y

local MAIN, OFF, HEAD, FEET, HANDS = 16, 17, 1, 8, 10
local SET = "Fishing"                                    -- the equipment set it looks for, and saves
local RANKS = { 18248, 7732, 7731, 7620 }                -- the four that throw the line, best first (all are called "Fishing")
local LURES = {                                          -- best first: item, what it adds, the fishing it asks, minutes
	{ 6533, 100, 100, 5 }, { 6532, 75, 100, 10 }, { 7307, 75, 100, 10 }, { 291005, 60, 50, 5 },
	{ 6530, 50, 50, 10 }, { 6811, 50, 50, 10 }, { 6529, 25, 0, 10 }, { 268880, 25, 0, 10 },
}
local LURED = { [266] = LURES[1], [265] = LURES[2], [8773] = LURES[4], [264] = LURES[5], [263] = LURES[7] }      -- by what a lure leaves on the pole
local POLES = {                                          -- what each adds, the fishing and the level it asks
	[19970] = { 35, 300, 0 }, [19022] = { 25, 100, 0 }, [6367] = { 20, 100, 25 }, [6366] = { 15, 50, 15 },
	[285094] = { 14, 50, 20 },                           -- (nobody has said what this one adds)
	[6365] = { 5, 10, 5 }, [12225] = { 3, 1, 0 }, [6256] = { 0, 0, 0 },
}
local CLOTHES = { [19972] = { 5, 1, 0, HEAD }, [7996] = { 5, 1, 15, HEAD }, [259846] = { 1, 1, 0, HEAD }, [19969] = { 5, 1, 0, FEET } }
local GLOVES = "item:%d+:846%f[%D]"                      -- gloves an enchanter made for fishing (+2)
local RANGE = "SoftTargetInteractRange"
local CE = C_EquipmentSet

local btn                                                -- the button itself, once it can be made
local fight, late, owed = false, false, false            -- in a fight; the buttons wait for its end; something to give back does
local line, far = false, false                           -- a line is out; the key could not reach the bobber
local busy, waitTill = false, 0                          -- a lure is going on; a press is still taking effect
local trying, skip = nil, {}                             -- the lure last pressed; how often one would not go on (twice: let it be)
local loot = false                                       -- your catch is still in its window
local dud = 0                                            -- presses for the gear that brought no pole
local castAt, heard, byName = nil, false, false          -- a cast by number the game never answered: by name next time
local turned, wantTurn, pressedAt = nil, false, nil      -- the keys that are Interact now; one waits to be let go; since when one is down
local through, clickAt = false, nil                      -- clicks fall through the button; when one did
local awake, lastUse, napping = false, 0, false          -- you are fishing, or were within the last minute

local function clock() return GetTime() end
local function onDown() return GetCVar("ActionButtonUseKeyDown") == "1" end      -- the edge the game acts on
local function after(secs, fn) C_Timer.After(secs, fn) end

-- ---------------------------------------------------------------- who is told
local ears, telling = {}, false
local tellAll = NR.timed(function()
	telling = false
	for i = 1, #ears do
		local ok, err = pcall(ears[i])
		if not ok then NR.caught(err) end
	end
end, "Key.lua tell")
function Y.listen(fn) ears[#ears + 1] = fn end
local function changed()                                 -- once a frame, however much changed in it
	if telling or #ears == 0 then return end
	telling = true
	after(0, tellAll)
end
local function hold(secs)                                -- the key rests a moment, and who listens hears when it is over
	waitTill = clock() + secs
	after(secs + 0.1, changed)
end

-- ---------------------------------------------------------------- your gear
local function idOf(link) return link and tonumber(link:match("item:(%d+)")) end
local function worn(slot) return GetInventoryItemLink("player", slot) end
local function isPole(id)
	if not id then return false end
	if POLES[id] then return true end
	local _, _, _, _, _, class, sub = C_Item.GetItemInfoInstant(id)
	return class == 2 and sub == 20
end
local function poleInHand() return isPole(idOf(worn(MAIN))) end
-- what a thing adds to your fishing in that slot, if you can wear it: nil for anything that isn't fishing gear
local function adds(link, slot, rank, level)
	local id = idOf(link)
	if not id then return nil end
	if slot == HANDS then return link:find(GLOVES) and 2 or nil end
	local row
	if slot == MAIN then row = POLES[id] or isPole(id) and POLES[6256]
	else row = CLOTHES[id] row = row and row[4] == slot and row end
	if row and (not rank or (rank >= row[2] and level >= row[3])) then return row[1] end
end
local function fishy(link, slot) return adds(link, slot) ~= nil end
local WEAR = { MAIN, HEAD, FEET, HANDS }
local best, stale = {}, true                             -- [slot] = the best in your bags, looked for when asked after a change
local function lookBags()
	stale = false
	for _, slot in ipairs(WEAR) do best[slot] = nil end
	local CT = C_Container
	if not (CT and CT.GetContainerNumSlots and CT.GetContainerItemLink) then return end
	local rank, level, top = F.skill() or 0, UnitLevel("player") or 1, {}
	for bag = 0, NUM_BAG_SLOTS or 4 do
		for i = 1, CT.GetContainerNumSlots(bag) or 0 do
			local link = CT.GetContainerItemLink(bag, i)
			if link then
				for _, slot in ipairs(WEAR) do
					local n = adds(link, slot, rank, level)
					if n and n > (top[slot] or -1) then top[slot], best[slot] = n, link end
				end
			end
		end
	end
end
local function inBags(slot)
	if stale then lookBags() end
	return best[slot]
end
local function setId()                                   -- (0 is a real one)
	if CE and CE.GetEquipmentSetID then return CE.GetEquipmentSetID(SET) end
end
function Y.gear()
	local id = setId()
	if id then
		local _, _, _, _, _, _, _, lost = CE.GetEquipmentSetInfo(id)
		return { on = poleInHand(), set = SET, missing = lost or 0 }
	end
	local on = poleInHand()
	return { on = on, missing = (on or inBags(MAIN)) and 0 or 1 }
end
local function canWear()
	if dud >= 2 then return false end                    -- (two presses brought no pole: full bags, or it lies in the bank)
	local id = setId()
	if id then
		local _, _, _, _, _, _, _, lost = CE.GetEquipmentSetInfo(id)
		if (lost or 0) == 0 then return true end
	end
	return inBags(MAIN) ~= nil
end
-- the macro that puts it on: your own "Fishing" set, or the best of what is in your bags
local function onText()
	local id = setId()
	if id then
		local _, _, _, _, _, _, _, lost = CE.GetEquipmentSetInfo(id)
		if (lost or 0) == 0 then return "/equipset " .. SET end
	end
	local text
	for _, slot in ipairs(WEAR) do
		local link = inBags(slot)
		if link and (slot == MAIN or (adds(link, slot) or 0) > (adds(worn(slot), slot) or 0)) then
			text = (text and text .. "\n" or "") .. ("/equipslot %d item:%d"):format(slot, idOf(link))
		end
	end
	return text
end

-- What you wore before is written down slot by slot as fishing gear takes its place (F.store().before), so it finds
-- its way back after a /reload too. `had`: what each slot held when last looked at.
local had, onTill, offAt = {}, 0, nil
local function before(make)
	local t = F.store()
	if make and type(t.before) ~= "table" then t.before = {} end
	return type(t.before) == "table" and t.before or nil
end
local function forget(slot)
	local t = before()
	if not t then return end
	t[slot] = nil
	if not next(t) then F.store().before = nil end
end
local function slotChanged(slot)
	local old, new = had[slot], worn(slot)
	had[slot] = new
	if old == new then return end
	if slot == OFF and not new then                      -- a pole takes both hands: which of the two is told first?
		if poleInHand() or clock() < onTill then if old then before(true)[OFF] = old end
		else offAt = { old, clock() } end
		return
	end
	local swap = fishy(new, slot) or (clock() < onTill and slot ~= OFF)
	if swap and old and not fishy(old, slot) then before(true)[slot] = old
	elseif not fishy(new, slot) then forget(slot) end    -- your own is back, or you put on something else
	if slot == MAIN and fishy(new, slot) and offAt and offAt[1] and clock() - offAt[2] < 1 then before(true)[OFF] = offAt[1] end
	if slot == MAIN then offAt = nil end
end
local HOME = { MAIN, OFF, HEAD, FEET, HANDS, 2, 3, 5, 6, 7, 9, 11, 12, 13, 14, 15, 18, 19, 4 }      -- main hand first, then the off hand
local function backText()
	local t, text = before(), nil
	if not t then return nil end
	for _, slot in ipairs(HOME) do
		local id = idOf(type(t[slot]) == "string" and t[slot] or nil)
		if id and (C_Item.GetItemCount(id) or 0) > 0 and idOf(worn(slot)) ~= id then
			local more = (text and text .. "\n" or "") .. ("/equipslot %d item:%d"):format(slot, id)
			if #more > 250 then break end                -- (the rest at the next press)
			text = more
		end
	end
	return text
end

-- Saves what you wear as the "Fishing" set: the pole, and hat, boots and gloves only when they are fishing ones, so
-- new armour never makes the set old. false and why, in plain words, when it can't.
function Y.saveGear()
	if fight or InCombatLockdown() then return false, "Wait until the fight is over." end
	if not (CE and CE.CreateEquipmentSet and CE.SaveEquipmentSet) or (CE.CanUseEquipmentSets and not CE.CanUseEquipmentSets()) then
		return false, "The game will not let this character keep equipment sets."
	end
	if not poleInHand() then return false, "Put your fishing pole in your hand first." end
	local id = setId()
	if not id and CE.GetNumEquipmentSets and CE.GetNumEquipmentSets() >= (MAX_EQUIPMENT_SETS_PER_PLAYER or 10) then
		return false, "You have as many equipment sets as the game allows. Delete one first."
	end
	if CE.ClearIgnoredSlotsForSave then CE.ClearIgnoredSlotsForSave() end
	for slot = 1, 19 do
		if CE.IgnoreSlotForSave and slot ~= MAIN and not fishy(worn(slot), slot) then CE.IgnoreSlotForSave(slot) end
	end
	if id then CE.SaveEquipmentSet(id)
	else CE.CreateEquipmentSet(SET, GetInventoryItemTexture and GetInventoryItemTexture("player", MAIN) or 132932) end
	if CE.ClearIgnoredSlotsForSave then CE.ClearIgnoredSlotsForSave() end
	changed()
	return true
end

-- ---------------------------------------------------------------- the lure
local function enchant()                                 -- the lure on the pole, and its seconds
	local read = C_Item.GetWeaponEnchantInfo
	if read then
		for _, e in ipairs(read(Enum and Enum.WeaponSlot and Enum.WeaponSlot.MainHand or 0) or {}) do
			if e.hasEnchant and LURED[e.enchantID] then return e.enchantID, e.timeLeft end
		end
	elseif GetWeaponEnchantInfo then
		local on, left, _, id = GetWeaponEnchantInfo()
		if on and LURED[id] then return id, left end
	end
end
function Y.lure()
	local id, left = enchant()
	if not id then return nil end
	local l = LURED[id]
	left = (tonumber(left) or 0) / 1000                  -- (it reads 0 at the first moment)
	return { id = l[1], bonus = l[2], left = left > 0 and left or l[4] * 60 }
end
local function pickLure(passing)
	local rank = F.skill()
	if not rank then return end                          -- (never learned: a lure would only be refused)
	for i = 1, #LURES do
		local l = LURES[i]
		if rank >= l[3] and not (passing and (skip[l[1]] or 0) >= 2) and (C_Item.GetItemCount(l[1]) or 0) > 0 then return l[1] end
	end
end
function Y.bestLure() return pickLure(false) end

-- ---------------------------------------------------------------- what the next press does, and the words for it
local function looting() return loot and GetNumLootItems and (GetNumLootItems() or 0) > 0 end
local function refused()
	-- on a flight or dead nothing can be put on: that says nothing about the lure
	if not (UnitOnTaxi and UnitOnTaxi("player") or UnitIsDeadOrGhost and UnitIsDeadOrGhost("player")) then skip[trying] = (skip[trying] or 0) + 1 end
	trying = nil
end
function Y.next()
	if fight or InCombatLockdown() then return "wait" end
	if line then return far and "cast" or "reel" end
	if busy or clock() < waitTill or looting() then return "wait" end
	if not poleInHand() then return canWear() and "gear" or "cast" end
	if not enchant() and pickLure(true) then return "lure" end
	return "cast"
end
local PAGES = { MULTIACTIONBAR1BUTTON = 6, MULTIACTIONBAR2BUTTON = 5, MULTIACTIONBAR3BUTTON = 3, MULTIACTIONBAR4BUTTON = 4,
	MULTIACTIONBAR5BUTTON = 13, MULTIACTIONBAR6BUTTON = 14, MULTIACTIONBAR7BUTTON = 15 }
local function mainPage()                                -- the page ACTIONBUTTON1 to 12 show now, as the game's own bar works it out
	local A = C_ActionBar or {}
	local function ask(name) local fn = A[name] or _G[name] return fn and fn() end
	if ask("HasVehicleActionBar") then return ask("GetVehicleBarIndex") end
	if ask("HasOverrideActionBar") then return ask("GetOverrideBarIndex") end
	if ask("HasTempShapeshiftActionBar") then return ask("GetTempShapeshiftBarIndex") end
	local page = ask("GetActionBarPage") or 1
	if page == 1 and ask("HasBonusActionBar") then return ask("GetBonusBarIndex") end
	return page
end
-- every key that presses the button: its own, and those of a bar slot that holds its macro
local function keys()
	local out = { GetBindingKey(F.BUTTON) }
	local idx = GetMacroIndexByName and GetMacroIndexByName(F.MACRO) or 0
	if not GetActionInfo or idx == 0 then return out end
	local textOf = C_ActionBar and C_ActionBar.GetActionText or GetActionText
	local function bar(prefix, page)
		for i = 1, page and 12 or 0 do
			local slot = (page - 1) * 12 + i
			local kind, id = GetActionInfo(slot)
			if kind == "macro" and (id == idx or (textOf and textOf(slot) == F.MACRO)) then
				for _, key in ipairs({ GetBindingKey(prefix .. i) }) do out[#out + 1] = key end
			end
		end
	end
	bar("ACTIONBUTTON", mainPage())
	for prefix, page in pairs(PAGES) do bar(prefix, page) end
	return out
end
function Y.keyName()
	local key = keys()[1]
	return key and (GetBindingText and GetBindingText(key) or key) or nil
end
function Y.canClickReel()                                -- true: it works here. nil: nobody has tried. false: it does not
	if not onDown() then return false end
	return NakisRoadSettings.fishClickReel
end
local function words()
	local act = Y.next()
	if act == "reel" then
		if Y.canClickReel() then return "Reel in" end
		local key = Y.keyName()
		return key and ("Press %s to reel in, or right-click the bobber."):format(key) or "Right-click the bobber to reel in."
	elseif act == "wait" then
		if fight or InCombatLockdown() then return "Resting until the fight is over" end
		return looting() and "Take your catch first" or "One moment"
	elseif act == "gear" then return "Put on your fishing gear"
	elseif act == "lure" then return "Put a lure on your pole" end
	if not F.skill() then return "Learn Fishing from a trainer first" end
	if not poleInHand() then return dud >= 2 and "Your gear won't go on. Make room in your bags." or "You need a fishing pole" end
	return "Cast"
end
function Y.say() return words(), Y.keyName() end         -- the words for the next press, and the key

-- ---------------------------------------------------------------- settings, borrowed and given back
local function lend(want)
	local home = F.home(want)
	for name, v in pairs(want) do
		local now = GetCVar(name)
		local n = tonumber(now)
		if n and n ~= v and not (name == RANGE and n > v) and not (home.fishLent and home.fishLent[name]) then
			home.fishLent = home.fishLent or {}
			home.fishLent[name] = now                    -- written down before it is touched
			SetCVar(name, tostring(v))
		end
	end
end
local function handBack(want, old)
	for name, v in pairs(type(old) == "table" and old or {}) do
		if want[name] and tonumber(GetCVar(name)) == want[name] then SetCVar(name, tostring(v)) end      -- moved since? then it is yours
	end
end
function Y.giveBack()
	if InCombatLockdown() then owed = true return false end
	for _, want in ipairs({ F.SOFT, F.LOUD }) do
		local home = F.home(want)
		handBack(want, home.fishLent)
		home.fishLent = nil
	end
	return true
end
local function borrow()
	if fight or InCombatLockdown() then return end
	lend(F.SOFT)                                         -- the Interact key finds the bobber
	if NR.opt("fishSplash") then lend(F.LOUD) end        -- the splash is an effect: it louder, the rest quiet
end
local function mend()                                    -- a crash, or a goodbye in the middle of a fight
	if InCombatLockdown() then owed = true return end
	local crashed = F.crashed
	F.crashed = false
	for _, want in ipairs({ F.SOFT, F.LOUD }) do
		if F.home(want).fishLent then handBack(want, F.home(want).fishLent) F.home(want).fishLent = nil
		elseif crashed and F.left(want) then handBack(want, F.home(want).fishOwn) end
	end
end

-- ---------------------------------------------------------------- the keys, while the line is out
local owner, glass = CreateFrame("Frame"), CreateFrame("Frame")      -- who holds the keys; who holds the left mouse button
local MOUSE = { "LeftButton", "RightButton", "MiddleButton" }
local function isHeld(key)
	local last = key:match("([^-]+)$") or "-"
	local n = tonumber(last:match("^BUTTON(%d+)$"))
	local ok, down
	if n then ok, down = pcall(IsMouseButtonDown, MOUSE[n] or "Button" .. n)
	else ok, down = pcall(IsKeyDown, last) end
	return ok and down or false
end
local function anyHeld(list)
	for i = 1, #list do if isHeld(list[i]) then return true end end
	return false
end
local watch
-- While the line is out the key is the game's Interact key, and yours again after. Never while it is held down: one press, one deed.
local function point()
	wantTurn = false
	if InCombatLockdown() then if turned then owed = true end return end
	local want = Y.next() == "reel"
	if want ~= (turned ~= nil) then
		local list = turned or keys()
		if anyHeld(list) then wantTurn = true
		elseif want then
			for i = 1, #list do SetOverrideBinding(owner, true, list[i], "INTERACTTARGET") end
			turned = list
		else
			ClearOverrideBindings(owner)
			turned = nil
		end
	end
	owner:SetScript("OnUpdate", (line or wantTurn) and watch or nil)
end

-- ---------------------------------------------------------------- reeling in by a click on the button (nobody has shown that it works)
-- The click falls through to the world, where the left mouse button is Interact for that moment. It tries itself out: a
-- click that brings the line in proves it, two that don't and it is never tried again. Only while the pointer is on it,
-- and with whatever else of the ring lies under the pointer let go of the mouse too.
local under = {}
local function letGo(on)
	if not on then
		for i = #under, 1, -1 do under[i]:SetMouseClickEnabled(true) under[i] = nil end
		return
	end
	local ring = btn:GetParent()
	local list = ring and ring ~= UIParent and { ring, ring:GetChildren() } or {}
	list[#list + 1] = btn
	for _, f in ipairs(list) do
		if f == btn or (f:IsVisible() and f:IsMouseClickEnabled() and f:IsMouseOver()) then
			under[#under + 1] = f
			f:SetMouseClickEnabled(false)
		end
	end
end
local function mayFall()
	return line and not far and not fight and not InCombatLockdown() and btn and btn:IsVisible() and btn:IsMouseOver()
		and onDown() and NakisRoadSettings.fishClickReel ~= false
end
local function shut(now)                                 -- your left click is yours again
	if through then
		if InCombatLockdown() then owed = true
		elseif not now and isHeld("BUTTON1") then return
		else
			through = false
			ClearOverrideBindings(glass)
			letGo(false)
		end
	end
	glass:UnregisterEvent("GLOBAL_MOUSE_DOWN")
	glass:SetScript("OnUpdate", nil)
end
local hover = NR.timed(function()
	if not mayFall() then return shut() end
	if not through and not isHeld("BUTTON1") then
		through = true
		letGo(true)
		SetOverrideBinding(glass, true, "BUTTON1", "INTERACTTARGET")
		glass:RegisterEvent("GLOBAL_MOUSE_DOWN")
	end
end, "Key.lua pointer")
local judge = NR.timed(function()
	if not clickAt then return end                       -- (the line came in: counted there)
	clickAt = nil
	local s = NakisRoadSettings
	if not line or s.fishClickReel then return end
	s.fishClickMiss = (tonumber(s.fishClickMiss) or 0) + 1
	if s.fishClickMiss >= 2 then s.fishClickReel = false shut() changed() end
end, "Key.lua click")
glass:SetScript("OnEvent", NR.timed(function(_, _, mouse)
	if mouse ~= "LeftButton" or not (through and line) or clickAt then return end
	clickAt = clock()
	after(0.6, judge)
end, "Key.lua click"))

-- ---------------------------------------------------------------- the line
local ear = CreateFrame("Frame")
local FISHING = { "UNIT_SPELLCAST_SENT", "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED", "EQUIPMENT_SWAP_FINISHED", "LOOT_CLOSED" }
local nap
local function stir()                                    -- you are fishing: listen, until a minute after the last line
	lastUse = clock()
	if not awake then
		awake = true
		for _, e in ipairs(FISHING) do
			if e:find("^UNIT") then ear:RegisterUnitEvent(e, "player") else ear:RegisterEvent(e) end
		end
	end
	if not napping then napping = true after(60, nap) end
end
nap = NR.timed(function()
	napping = false
	local left = lastUse + 60 - clock()
	if line or left > 0.1 then napping = true after(line and 30 or left, nap) return end
	awake, busy, loot, trying, skip, dud, castAt = false, false, false, nil, {}, 0, nil
	for _, e in ipairs(FISHING) do ear:UnregisterEvent(e) end
	Y.giveBack()
	changed()
end, "Key.lua nap")
local function cameIn()
	if clickAt and clock() - clickAt < 0.7 then          -- a click on the button did it
		NakisRoadSettings.fishClickReel, NakisRoadSettings.fishClickMiss = true, nil
	end
	line, far, pressedAt, clickAt = false, false, nil, nil
	shut()
	point()
	stir()
	changed()
end
watch = NR.timed(function()                              -- only while a line is out, or a key is waited for
	if line and not F.line() then return cameIn() end    -- (its end was never told)
	if wantTurn then point() end
	if mayFall() and not through then glass:SetScript("OnUpdate", hover) end      -- the pointer is on the button: that one looks from here on
	if not (line and turned) or far then return end
	if not pressedAt and anyHeld(turned) then pressedAt = clock() end
	if pressedAt and clock() - pressedAt > 0.7 then      -- pressed, and the line is still out: the bobber is out of reach
		far = true
		point()
		changed()
	end
end, "Key.lua line")
local function wentOut()
	line, far, pressedAt, clickAt = true, false, nil, nil
	castAt, busy, loot, waitTill, trying = nil, false, false, 0, nil
	stir()
	borrow()
	point()
	changed()
end
F.listen(function(what)
	if what == "cast" then wentOut()
	elseif what == "in" then cameIn()
	elseif what == "catch" then loot = true changed()
	elseif what == "skill" then skip, stale = {}, true changed() end
end)

-- ---------------------------------------------------------------- the three buttons
local function dress(b, kind, what, slot)                -- never in a fight. Nothing of the last deed stays on it
	b:SetAttribute("type", nil)
	b:SetAttribute("target-slot", slot)
	if not kind then return end
	b:SetAttribute(kind == "macro" and "macrotext" or kind, what)
	b:SetAttribute("type", kind)
end
local function castSpell()
	local known = C_SpellBook and C_SpellBook.IsSpellKnown or IsSpellKnown
	if not byName then
		for _, id in ipairs(RANKS) do if known and known(id) then return id end end
		local _, max = F.skill()                         -- (none reads as known: go by how far your skill can climb)
		if max then return RANKS[max > 225 and 1 or max > 150 and 2 or max > 75 and 3 or 4] end
	end
	return C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(RANKS[4]) or RANKS[4]
end
local function wearIt(b)
	local text = onText()
	if not text then return false end
	stir()
	onTill, dud = clock() + 5, dud + 1
	hold(2)
	dress(b, "macro", text)
	return true
end
local function lureIt(b, id)
	stir()
	trying = id
	hold(1.5)
	dress(b, "item", "item:" .. id, MAIN)
end
local function pressed(b)
	if trying and not busy and clock() >= waitTill and not enchant() then      -- tried just now and it did not take: leave that one alone
		refused()
	end
	local act = Y.next()
	if act == "gear" then wearIt(b)
	elseif act == "lure" then lureIt(b, pickLure(true))
	elseif act == "cast" then
		stir()
		if poleInHand() and F.skill() then borrow() end      -- (with no line to come, your sound stays as it is)
		if castAt and not heard and clock() - castAt > 0.5 then byName = true end
		castAt, heard = clock(), false
		dress(b, "spell", castSpell())
	else dress(b) end                                    -- resting, or the line is out: the button itself does nothing
end
local function swapped(b)
	if poleInHand() then
		local text = backText()
		if text then stir() onTill = 0 return dress(b, "macro", text) end
		NR.say("I don't know what you wore before you went fishing. Put it on yourself this once.")
	elseif not wearIt(b) then NR.say("You carry no fishing pole.") end
end
local function lured(b)
	local id = pickLure(false)
	if not poleInHand() then NR.say("Put your fishing pole in your hand first.")
	elseif id then lureIt(b, id)
	else NR.say("You carry no lure that your fishing is high enough for.") end
end
function Y.swapSay()                                     -- the words for the second button
	if fight or InCombatLockdown() then return "Resting until the fight is over" end
	if poleInHand() then return backText() and "Put your own gear back on" or "Your fishing gear is on" end
	return onText() and "Put on your fishing gear" or "You carry no fishing pole"
end

local function make(name, press)
	local b = CreateFrame("Button", name, UIParent, "SecureActionButtonTemplate")
	b:Hide()                                             -- (a key presses it all the same)
	b:RegisterForClicks("LeftButtonDown", "LeftButtonUp")      -- both, so a change of that setting needs nothing from us
	b:SetScript("PreClick", NR.timed(function(self, _, down)
		if InCombatLockdown() or (down and true or false) ~= onDown() then return end
		dress(self)
		press(self)
	end, "Key.lua press"))
	b:SetScript("PostClick", NR.timed(function(self)
		if InCombatLockdown() then return end
		dress(self)
		changed()
	end, "Key.lua press"))
	return b
end
function Y.button()
	if btn then return btn end
	if InCombatLockdown() then late = true return nil end
	btn = make("NakisRoadFishButton", pressed)
	Y.swap, Y.lureButton = make("NakisRoadFishGear", swapped), make("NakisRoadFishLure", lured)
	btn:SetScript("OnHide", function() shut(true) end)
	return btn
end

-- "/click" says which edge it is: one of the two lines is the one the game acts on, the other does nothing.
Y.MACRO = "/click NakisRoadFishButton LeftButton 1\n/click NakisRoadFishButton LeftButton 0"
function Y.macro()
	if fight or InCombatLockdown() then NR.say("not in combat: try again when the fight is over.") return false end
	if not (GetMacroIndexByName and CreateMacro) then NR.say("this client won't let addons make macros.") return false end
	local idx = GetMacroIndexByName(F.MACRO)
	if not idx or idx == 0 then
		local ok, made = pcall(CreateMacro, F.MACRO, 136245, Y.MACRO, true)
		if not ok or not made then NR.say("your character macros are full: free one slot and try again.") return false end
	elseif GetMacroBody and EditMacro and not (GetMacroBody(idx) or ""):find("NakisRoadFishButton", 1, true) then
		EditMacro(idx, nil, nil, Y.MACRO)
	end
	if PickupMacro then PickupMacro(F.MACRO) end
	NR.say("drop the \"" .. F.MACRO .. "\" macro on any action bar slot. Its key does everything about fishing.")
	changed()
	return true
end

-- ---------------------------------------------------------------- what the game tells us
local on = {}
function on.PLAYER_REGEN_DISABLED()                      -- comes just before the lock: the last chance to let go
	fight = true
	if InCombatLockdown() then owed = true               -- too late: it all waits for the end of the fight
	else
		if turned then ClearOverrideBindings(owner) turned = nil end
		shut(true)
		if awake and btn then dress(btn) dress(Y.swap) dress(Y.lureButton) end
		if F.home(F.SOFT).fishLent or F.home(F.LOUD).fishLent then Y.giveBack() end
	end
	owner:SetScript("OnUpdate", nil)
	changed()
end
function on.PLAYER_REGEN_ENABLED()
	fight = false
	if late then late = false Y.button() end
	if line and not F.line() then line, far = false, false end
	if owed then
		owed = false
		if btn then dress(btn) dress(Y.swap) dress(Y.lureButton) end
		shut(true)
		if F.crashed then mend() elseif not line then Y.giveBack() end
	end
	if line then borrow() end
	if line or turned then point() end
	changed()
end
function on.PLAYER_EQUIPMENT_CHANGED(slot)
	if not slot or slot > 19 then return end             -- (a bag)
	stale, dud = true, 0
	slotChanged(slot)
	if slot == MAIN then
		waitTill = 0
		if awake and not line and not poleInHand() then Y.giveBack() end      -- the pole is put away: so are we
	end
	changed()
end
function on.WEAPON_ENCHANT_CHANGED()
	if enchant() then busy, waitTill, trying = false, 0, nil end
	changed()
end
function on.EQUIPMENT_SETS_CHANGED() dud = 0 changed() end
function on.UPDATE_BINDINGS() if not turned then changed() end end
function on.EQUIPMENT_SWAP_FINISHED() waitTill = 0 changed() end
function on.LOOT_CLOSED() loot = false changed() end
function on.UNIT_SPELLCAST_SENT() heard = true end
function on.UNIT_SPELLCAST_START() if trying then busy = true changed() end end
function on.UNIT_SPELLCAST_STOP()
	if not busy then return end
	busy = false
	hold(1)                                              -- a lure shows a moment after its cast ends
	changed()
end
function on.UNIT_SPELLCAST_INTERRUPTED() if trying then busy, waitTill, trying = false, 0, nil changed() end end      -- you moved: the same one again
function on.UNIT_SPELLCAST_FAILED()
	heard = true
	if trying and not busy and not line then refused() waitTill = 0 changed() end
end
ear:SetScript("OnEvent", NR.timed(function(_, event, ...) on[event](...) end, "Key.lua"))
for _, e in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_EQUIPMENT_CHANGED", "WEAPON_ENCHANT_CHANGED", "EQUIPMENT_SETS_CHANGED", "UPDATE_BINDINGS" }) do
	pcall(ear.RegisterEvent, ear, e)
end
NR.onBatch("bags", function()
	stale, dud = true, 0
	local B = J.book
	if awake or (btn and btn:IsVisible()) or (B and B.isOpen and B.isOpen()) then changed() end
end)

-- ---------------------------------------------------------------- loaded
fight = InCombatLockdown() and true or false
for slot = 1, 19 do had[slot] = worn(slot) end
if before() and not poleInHand() then                    -- you changed while we were not there: only what still sits under fishing gear is kept
	local t = before()
	for slot in pairs(t) do if not fishy(had[slot], slot) then t[slot] = nil end end
	if not next(t) then F.store().before = nil end
end
mend()
Y.button()
if F.line() then wentOut() end
