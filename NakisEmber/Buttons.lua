-- Embertrace: one-click buttons for the current step.
--   * Item: uses a quest item: the current step's, else the first quest in your log that
--     has one.
-- Shift and drag it where you like (Settings can lock it); it stays there.
--     `/ember itemmacro` makes a "Ember Quest Item" macro to put on an action bar once: it
--     clicks this button, so the slot always uses whatever item is current, and its icon
--     follows the item. There is a key binding for it too.
--   * Target: the target list beside it (Targets.lua): the step's mobs, a named one close
--     by, a rare.
-- These are secure buttons, which the game will not let addons change, move or create in
-- combat, so a change that comes in combat waits for combat to end. An addon may not put
-- anything on an action bar for you: that one drag is yours. Nothing here runs per frame.

local _, NR = ...
if NR.twin then return end
local G = NR.guide
local B = {}
NR.buttons = B

local QL = NR.questLog
local item

B.SIZE = 48
B.MACRO = "Ember Quest Item"
B.OLD_MACRO = "Ding Quest Item"      -- its name before 0.50.87: found under it, the macro is renamed where it sits
-- "/click" says which edge it is: the game acts on one of the two lines (its key-down setting says which), never on both
local CLICK = "/click NakisRoadItemButton LeftButton 1\n/click NakisRoadItemButton LeftButton 0"
local function macroIndex()
	local idx = GetMacroIndexByName(B.MACRO)
	if (not idx or idx == 0) then idx = GetMacroIndexByName(B.OLD_MACRO) end
	return idx
end

local function savePos(f)
	local point, _, rel, x, y = f:GetPoint(1)
	NakisRoadSettings = NakisRoadSettings or {}
	NakisRoadSettings.itemPos = { point or "CENTER", rel or "CENTER", math.floor((x or 0) + 0.5), math.floor((y or 0) + 0.5) }
end

function B.place()
	if not item or InCombatLockdown() then return end
	item:ClearAllPoints()
	local pos = NR.opt("itemPos")
	if type(pos) == "table" and pos[1] then
		item:SetPoint(pos[1], UIParent, pos[2] or pos[1], pos[3] or 0, pos[4] or 0)
	else
		item:SetPoint("CENTER", UIParent, "CENTER", 0, -180)      -- above the action bars, out of the way
	end
end

function B.dress()
	if not item then return end
	local K, l = NR.kit, NR.skin().line
	item.shade:set(K.GLASS .. "shadow", 0, 0, 0, 0.6)
	item.rim:set(K.GLASS .. "tilerim", l[1], l[2], l[3], 0.5)
end
NR.onSkin(B.dress)

-- What hovering the button says: the item's own box with our lines under it (kept when the game fills it again),
-- or, with nothing to use yet, what the button is for.
local function itemLines(b, self)
	if self.link then
		if self.starts then b.does("Click", self.for_ and ("start " .. self.for_) or "start its quest")
		elseif self.for_ then b.line("For " .. self.for_, "good") end
	else
		b.title("Quest item")
		b.line("When a quest gives you something to use, it shows up here. Simply click it to use it.")
	end
	if not NR.opt("itemLock") then b.line("Hold Shift and drag to move it. Lock it in Settings.", "hint") end
	-- the key it answers to, or where to give it one (Key Bindings, AddOns, Embertrace)
	local key = GetBindingKey and GetBindingKey("CLICK NakisRoadItemButton:LeftButton")
	b.line(key and ("Key: " .. key) or "Give it a key: /ember bind item G", "hint")
end
local function linkOf(self) return self.link end
local function hoverItem(self)
	if not NR.tips.item(self, linkOf, itemLines, "ANCHOR_RIGHT") then NR.tips.box(self, itemLines, "ANCHOR_RIGHT") end
end

local function drop()
	if not (item and item.moving) then return end
	item.moving = false
	item:StopMovingOrSizing()
	savePos(item)
	if NR.targets and NR.targets.apply then NR.targets.apply() end      -- (its rows hang from here until you move them: down or up, as there is room)
end
NR.on("PLAYER_REGEN_DISABLED", drop)      -- comes just before the lock: the last chance to let go

-- Hold Shift and drag, the one way to move a protected button of ours (the target list's rows too). While Shift is down a
-- plain frame lies over the button under the pointer and takes the press: it uses nothing and targets nothing, whichever
-- edge the game acts on, in a fight as well. (An empty "shift-type1" on the button would silence a key with Shift in it.)
-- `lift` says whether it came loose; `drop` lets go of it.
local under      -- asks again when Shift goes down or up, while the pointer is on one of them
NR.on("MODIFIER_STATE_CHANGED", function() if under then under() end end)
function B.grip(b, hover, lift, drop)
	local c = CreateFrame("Frame", nil, b)
	b.grip = c
	c:SetAllPoints()
	c:EnableMouse(true)
	c:RegisterForDrag("LeftButton")
	c:Hide()
	local held = false
	local function lay()
		local on = b:IsVisible() and b:IsMouseOver()
		if on then under = lay elseif under == lay then under = nil end
		c:SetShown(held or on and IsShiftKeyDown() or false)
	end
	local function stop()
		if held then held = false drop() end
		lay()
	end
	local function enter() lay() hover(b) end
	local function leave() lay() NR.tips.hide(b) end
	for _, f in ipairs({ b, c }) do f:SetScript("OnEnter", enter) f:SetScript("OnLeave", leave) end
	c:SetScript("OnDragStart", function() held = not NR.opt("itemLock") and not InCombatLockdown() and lift() end)
	c:SetScript("OnDragStop", stop)
	c:SetScript("OnHide", stop)      -- (its button went away in your hand)
end

local function build()
	item = CreateFrame("Button", "NakisRoadItemButton", UIParent, "SecureActionButtonTemplate")
	item:SetSize(B.SIZE, B.SIZE)
	item:SetFrameStrata("MEDIUM")
	item:SetClampedToScreen(true)
	item:SetMovable(true)
	item:RegisterForClicks("AnyUp", "AnyDown")
	item:SetAttribute("type", "item")
	-- the item's own icon, its corners soft, a fine line round it and a little shade under it
	local K, D = NR.kit, NR.dusk
	item.shade = K.slice(item, 128, 48, 28, "BACKGROUND", -8, true):place(10, nil, 0, -3)
	item.icon = item:CreateTexture(nil, "ARTWORK")
	item.icon:SetAllPoints()
	item.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	item.lit = item:CreateTexture(nil, "HIGHLIGHT")
	item.lit:SetAllPoints()
	item.lit:SetColorTexture(1, 1, 1, 0.15)
	for _, t in ipairs({ item.icon, item.lit }) do D.cut(item, t, "cut-all") end
	item.rim = K.slice(item, 64, 16, 8, "OVERLAY", 1, true):place(0)
	B.dress()
	B.grip(item, hoverItem, function()
		item.moving = true
		item:StartMoving()
		return true
	end, drop)
	item:Hide()
	B.place()
end

-- The quest item for a quest in your log, as a link, or nil. (An item that starts a quest
-- comes from the route's own `use` field instead.)
function B.questItem(q)
	if not q or not GetQuestLogSpecialItemInfo then return end
	local index = QL.GetLogIndexForQuestID and QL.GetLogIndexForQuestID(q)
		or (GetQuestLogIndexByID and GetQuestLogIndexByID(q))
	if not index or index == 0 then return end
	local link, icon = GetQuestLogSpecialItemInfo(index)
	return link, icon
end

-- The first creature still to kill for the step's quest, by name, or nil.
-- The game's objective text is "3/10 Kodo Bonecrusher slain"; the name is the middle.
function B.creature(q)
	if not q or not QL.GetQuestObjectives then return end
	for _, o in ipairs(QL.GetQuestObjectives(q) or {}) do
		if o.type == "monster" and not o.finished and o.text then
			local name = NR.bare(o.text)
			name = NR.slain(name) or name
			if name ~= "" then return name end
		end
	end
end

-- The quest item to offer now: only the step you are on, and only while it asks for the
-- item.
-- A hand-in needs no item; a pickup offers the item that starts the quest.
-- With nothing for the step, it offers a thing you looted that starts a quest:
-- one click takes the quest. Never on a hand-in.
-- -> link, icon, quest title (or nil), true when the item starts that quest
function B.pick(step)
	local link, icon, title, starts = B.stepItem(step)
	if link then return link, icon, title, starts end
	if step and step.k ~= "turnin" then return B.starter() end
end

-- Things in your bags that start a quest: { { item, quest }, ... }. Looked at when your bags change;
-- what an item starts never changes, so the game is asked once per kind of item.
local starts, found = {}, {}
local function findStarters()
	for k = #found, 1, -1 do found[k] = nil end
	local CT = C_Container
	if not (CT and CT.GetContainerNumSlots and CT.GetContainerItemID and CT.GetContainerItemQuestInfo) then return end
	for bag = 0, (NUM_BAG_SLOTS or 4) do
		for slot = 1, CT.GetContainerNumSlots(bag) or 0 do
			local id = CT.GetContainerItemID(bag, slot)
			if id then
				local q = starts[id]
				if q == nil then
					local info = CT.GetContainerItemQuestInfo(bag, slot)
					-- "starts nothing" is only believed once the game knows the item
					local known = not (C_Item and C_Item.IsItemDataCachedByID) or C_Item.IsItemDataCachedByID(id)
					if info and (info.questID or known) then
						q = info.questID or false
						starts[id] = q
					end
				end
				if q and not G.handedIn(q) then
					found[#found + 1] = { id, q }
					if G.inLog(q) then G.fromLoot(q, true) end      -- you have it already: its hand-in joins the route
				end
			end
		end
	end
end
B.findStarters = findStarters
-- You took a quest one of those things starts: its hand-in joins the route (Guide.lua G.fromLoot). Only
-- once you took it, so a thing you throw away instead leaves nothing behind in your saved file.
NR.on("QUEST_ACCEPTED", function(a, b)
	local took = b or a
	findStarters()                 -- a thing the game had not told us about yet when it came into your bags
	for _, q in pairs(starts) do
		if q and q == took then G.fromLoot(q, true) return end
	end
end)

-- Can you take this quest now? Only what we know for sure says no: you have it, did it or set it
-- aside, it is one to hand in over and over, or it is not for your level, class, race or side.
local function canStart(q)
	if G.handedIn(q) or G.inLog(q) then return false end
	if G.questSkipped(q) then return false end
	local r = NR.qdb and NR.qdb.get and NR.qdb.get(q)
	if not r then return true end
	if r.flags and (r.flags.repeatable or r.flags.daily) then return false end
	if r.min and r.min > (UnitLevel("player") or 1) then return false end
	if r.pre and #r.pre > 0 then
		local led = false
		for _, p in ipairs(r.pre) do led = led or G.handedIn(p) end
		if not led then return false end
	end
	local side = (UnitFactionGroup("player") or ""):sub(1, 1)
	if (r.faction == "A" or r.faction == "H") and side ~= "" and r.faction ~= side then return false end
	return not NR.qdb.forMe or NR.qdb.forMe(r.cls, r.races, r.skill)
end

function B.starter()
	for _, f in ipairs(found) do
		if canStart(f[2]) and (not NR.itemCount or (NR.itemCount(f[1]) or 0) > 0) then
			local icon = (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(f[1])) or (GetItemIcon and GetItemIcon(f[1]))
			local r = NR.qdb and NR.qdb.get and NR.qdb.get(f[2])
			return "item:" .. f[1], icon, r and r.name or nil, true
		end
	end
end

function B.stepItem(step)
	if not (step and step.q) then return end
	if step.k == "do" then
		local link, icon = B.questItem(step.q)
		if link and (step.open or not (G.stepDone and G.stepDone(step))) then return link, icon, (QL.GetTitleForQuestID and QL.GetTitleForQuestID(step.q)) end
	elseif step.k == "accept" and step.use and (NR.itemCount(step.use) or 0) > 0 then
		-- the item that starts the quest is in your bags: one click uses it
		local icon = (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(step.use)) or (GetItemIcon and GetItemIcon(step.use))
		return "item:" .. step.use, icon, step.title, step.title and true or nil
	end
end

-- At 60 the goal on your card is the step: its quest in your log, or the thing in your bags that starts it. A thing
-- that starts any other quest shows there as well, but on a hand-in nothing does.
local goal = {}
local function goalStep()
	if not (NR.sixty and NR.sixty.next) then return nil end
	local _, s = NR.sixty.next()
	local e = s and s.e
	goal.k, goal.q, goal.use, goal.title, goal.open = "goal", nil, nil, nil, nil
	if e then
		goal.q, goal.title = e.q, e.name
		if s.st == "log" then goal.k, goal.open = "do", true
		elseif s.st == "ready" then goal.k = "turnin"
		elseif s.st == "go" and e.itemId then goal.k, goal.use = "accept", e.itemId end
	end
	return goal
end

-- Points the action-bar macro's icon at the current item (out of combat only). A macro from an older version gets
-- today's words at the first look after login; one with words of your own in it is yours, and left as it is.
local shown = false
local function macroIcon(link, asked)
	if shown == link or not (GetMacroIndexByName and EditMacro) then return end
	local idx = macroIndex()
	if not idx or idx == 0 then return end
	shown = link
	local body = GetMacroBody and GetMacroBody(idx) or ""
	if body:gsub("^#showtooltip[ item:%d]*", ""):gsub("/click NakisRoadItemButton[^\n]*", ""):find("%S")
		and not (asked and not body:find("NakisRoadItemButton", 1, true)) then return end
	local id = link and link:match("item:(%d+)")
	id = (id and "#showtooltip item:" .. id or "#showtooltip") .. "\n" .. CLICK
	if id ~= body then EditMacro(idx, B.MACRO, "INV_MISC_QUESTIONMARK", id) end
end

-- /ember itemmacro: makes (or finds) the macro and puts it on your cursor for one drag to a bar.
function B.makeMacro()
	if InCombatLockdown() then NR.say("not in combat: try again when the fight is over.") return end
	if not (GetMacroIndexByName and CreateMacro) then NR.say("this client won't let addons make macros.") return end
	local idx = macroIndex()
	if not idx or idx == 0 then
		local ok, made = pcall(CreateMacro, B.MACRO, "INV_MISC_QUESTIONMARK", "#showtooltip\n" .. CLICK, true)
		if not ok or not made then NR.say("your character macros are full: free one slot and try again.") return end
		idx = made
	end
	shown = false
	macroIcon(item and item.link, true)
	if PickupMacro then PickupMacro(B.MACRO) end
	NR.say("drop the \"" .. B.MACRO .. "\" macro on any action bar slot. It always uses your current quest item.")
end

local function apply()
	if InCombatLockdown() then return end
	if not NR.opt("itemButton") or (NR.stowed and NR.stowed()) then      -- off, or everything hidden away
		if item then item:Hide() end
		return
	end
	if not item then build() end
	local step
	if NR.atSixty then step = goalStep() else step = G.current and G.current() or nil end
	local link, icon, title, starting = B.pick(step)
	item.link, item.for_, item.starts = link, title, starting or false
	-- the button's quest moved on under the pointer: its box is written again
	if item.IsMouseOver and item:IsMouseOver() and NR.tips.owns(item) then hoverItem(item) end
	if link then
		item:SetAttribute("item", link)
		item.icon:SetTexture(icon)
		item.icon:SetAlpha(1)
		item:Show()
	else
		item:SetAttribute("item", nil)
		item:Hide()
	end
	macroIcon(link)
	if NR.targets and NR.targets.apply then NR.targets.apply() end   -- the target list beside it, in step
end
B.apply = apply

NR.on("PLAYER_REGEN_ENABLED", apply)      -- always: the next pull may come before the next batch
NR.on("PLAYER_ENTERING_WORLD", function() findStarters() apply() end)
NR.onBatch("quests", function() apply() end)
NR.on("BAG_UPDATE_DELAYED", function() findStarters() apply() end)

local olderItem = SlashCmdList.NAKISROAD
SlashCmdList.NAKISROAD = function(msg)
	local cmd = ((msg or ""):match("^%s*(%S*)") or ""):lower()
	if cmd == "itemmacro" or cmd == "macro" then B.makeMacro() return end
	if cmd == "itembutton" then
		if InCombatLockdown() then NR.say("not in combat.") return end
		if NakisRoadSettings then NakisRoadSettings.itemPos = nil NakisRoadSettings.targetPos = nil end
		B.place()
		if NR.targets and NR.targets.apply then NR.targets.apply() end
		NR.say("the quest item button and the target list are back in the middle.")
		return
	end
	if cmd == "bind" then B.bind(msg) return end
	if olderItem then olderItem(msg) end
end

-- "/ember bind target F", "/ember bind item G" and "/ember bind fish F": a key for the first row of the target list,
-- for the quest item button or for everything about fishing (NakisEmber_Fishing/Key.lua), set here because the game's
-- Key Bindings window does not always list an addon's rows. "/ember bind target" with no key takes the
-- key off.
B.BIND = { target = { "NakisRoadTargetButton", "the target list" }, item = { "NakisRoadItemButton", "the quest item" },
	fish = { "NakisRoadFishButton", "fishing" } }
function B.bind(msg)
	local what, key = (msg or ""):match("^%s*%S+%s+(%S+)%s*(%S*)")
	local b = what and B.BIND[what:lower()]
	if not b then
		NR.say("Try /ember bind target F, /ember bind item G or /ember bind fish F. Leave out the key to clear the binding.")
		return false
	end
	if InCombatLockdown() then NR.say("not in combat.") return false end
	local click = "CLICK " .. b[1] .. ":LeftButton"
	local old = { GetBindingKey(click) }
	if key == "" then
		for _, k in ipairs(old) do SetBinding(k) end
		NR.say(("%s has no key now."):format(b[2]))
	else
		key = key:upper()
		local function bind(k)
			if SetBindingClick then return SetBindingClick(k, b[1], "LeftButton") end
			return SetBinding(k, click)
		end
		for _, k in ipairs(old) do if k ~= key then SetBinding(k) end end
		if not bind(key) then
			for _, k in ipairs(old) do bind(k) end     -- the old key stays
			NR.say(("\"%s\" is not a key the game knows. Try F, SHIFT-F or BUTTON4."):format(key))
			return false
		end
		NR.say(("%s is on %s."):format(b[2], key))
	end
	local set = GetCurrentBindingSet and GetCurrentBindingSet()
	if SaveBindings and set then pcall(SaveBindings, set) end
	return true
end

G.follow(function() apply() end)
