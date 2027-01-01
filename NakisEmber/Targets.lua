-- Embertrace: the target list. Up to three small rows beside the quest item button, each
-- one a mob you may want to target right now; click a row and it is your target:
--
--   a rare            one just seen close by (Rares.lua), on top while it is about
--   a named target    the one mob "Close by" names (Near.lua: a boss, a wanted poster)
--   the step's mobs   what the step you are on asks you to kill, or the one to talk to
-- Each row says who, and how many are still to go ("Kolkar Centaur  3/8").
-- The mark: a mob you target from the list with no living target before it wears a raid mark,
-- so you can find it in a crowd: the moon (the mark every Embertrace line wears) on a quest
-- mob, the star on a rare. Only when you are on your own (a mark is shared with the group),
-- only when it has none yet. The game lets no addon set a mark, only the row's own macro
-- (see `macro` below).
-- These are secure buttons: the game lets no addon change them in a fight, so a change
-- that comes in a fight waits for it to end (the counts still move: words are free).
-- Follows the quest item button's switch. Nothing runs per frame.

local _, NR = ...
if NR.twin then return end
local G = NR.guide
local T = {}
NR.targets = T

T.MAX = 3
T.ROW_H = 28
T.MIN_W, T.MAX_W = 120, 232
T.PAD, T.MARK, T.GAP = 12, 15, 8      -- the panel's side margin, the raid mark, the space after it
T.SIZE_MIN, T.SIZE_MAX = 0.8, 1.6     -- how far Settings may stretch a row's width and height
-- The rows' size as set in Settings (Sizes: "target list width" and "height"), in whole pixels.
function T.size()
	local function of(key)
		local v = tonumber(NR.opt(key)) or 1
		return math.max(T.SIZE_MIN, math.min(T.SIZE_MAX, v))
	end
	local sw, sh = of("targetW"), of("targetH")
	return sw, math.floor(T.ROW_H * sh + 0.5), sh
end
T.MACRO_MAX = 255               -- the most the game takes of a button's macro
T.MOON, T.STAR = 5, 1           -- raid marks: quest mob, rare
local ICON = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_"

local function ql() return NR.questLog end
local function inCombat() return InCombatLockdown and InCombatLockdown() or false end
local rows = {}
local want = {}                 -- what the rows should say: { name, have, need, mark, why, talk }
local pending = false

local function secret(v) return issecretvalue and issecretvalue(v) end

-- ---------------------------------------------------------------- who goes on the list
-- "Kolkar Centaur slain: 3/8", "3/8 Kolkar Centaur slain", "Speak with Verog" -> name, have, need
-- (nil for anything you cannot click on as a creature: an item, an area, an object). A fourth answer: someone to talk to.
-- (Anything else the game counts as "monster" is a thing to do and nobody's name: "Kodos Tamed", "Obtain Instructions from Nazgrel".)
local TALK = { "^[Ss]peak with (.+)$", "^[Tt]alk to (.+)$", "^[Ss]peak to (.+)$", "^[Ll]isten to (.+)$", "^[Rr]eport to (.+)$" }
local REST = { "%s+%(.-%)$", "'s .+$", " about .+$", " and .+$", " in .+$" }      -- ("... Alvarion Windfield's Story (Optional)")
function T.nameOf(o)
	if not (o and type(o.text) == "string") or secret(o.text) or o.finished then return nil end
	if o.type ~= "monster" then return nil end
	local have, need = o.text:match("(%d+)%s*/%s*(%d+)")
	local name = NR.bare(o.text)
	local slain = NR.slain(name)
	local who
	if slain then name = slain
	else
		for _, p in ipairs(TALK) do
			who = name:match(p)
			if who then name = who break end
		end
		if not who then return nil end
		for _, p in ipairs(REST) do name = name:gsub(p, "") end
		if name:find("^%l") then return nil end      -- ("the Innkeeper" is nobody's name)
	end
	if name == "" then return nil end
	return name, tonumber(o.numFulfilled) or tonumber(have), tonumber(o.numRequired) or tonumber(need), who and true or nil
end

local function add(name, have, need, mark, why, talk)
	if not name or #want >= T.MAX then return end
	for _, w in ipairs(want) do if w.name == name then return end end
	want[#want + 1] = { name = name, have = have, need = need, mark = mark, why = why, talk = talk }
end

-- The rows as they should be now: a rare first, then the named target, then the step's mobs.
function T.gather()
	for i = #want, 1, -1 do want[i] = nil end
	local cql = ql()
	local rare = NR.rares and NR.rares.current and NR.rares.current()
	if rare then add(rare.name, nil, nil, T.STAR, "rare") end
	local p = NR.near and NR.near.pick
	if p and p.kind == "target" and p.q and p.part and cql.GetQuestObjectives then
		local o = (cql.GetQuestObjectives(p.q) or {})[p.part]
		local name, have, need, talk = T.nameOf(o)
		add(name, have, need, T.MOON, "named", talk)
	end
	local step = not NR.atSixty and G.current and G.current()
	if step and step.q and step.k == "do" and cql.GetQuestObjectives then
		for _, o in ipairs(cql.GetQuestObjectives(step.q) or {}) do
			local name, have, need, talk = T.nameOf(o)
			add(name, have, need, T.MOON, "step", talk)
		end
		if #want < T.MAX and G.campOverlap then
			for _, co in ipairs(G.campOverlap(step)) do
				if #want >= T.MAX then break end
				if not co.done and co.kind == "monster" then
					local name, have, need, talk = T.nameOf({ text = co.text, type = co.kind, finished = co.done, numFulfilled = co.have, numRequired = co.need })
					add(name, have, need, T.MOON, "camp", talk)
				end
			end
		end
	end
	return want
end

-- ---------------------------------------------------------------- the rows
local function countText(w)
	if w.why == "rare" then return "rare" end
	if w.have and w.need then return w.have .. "/" .. w.need end
	return ""
end

-- One soft panel behind all the rows. A plain frame of its own, so nothing about it is held in a
-- fight; the rows it hangs on are the buttons.
local panel
local function dress()
	if not panel then return end
	local K, skin = NR.kit, NR.skin()
	local w = skin.words
	NR.dusk.body(panel, skin, skin.bg, NR.dusk.mix(skin.bg, skin.accent, skin.light and 0.04 or 0.07))
	for _, r in ipairs(rows) do
		K.ink(r.name, w.who)
		K.ink(r.count, rawget(r, "why") == "rare" and w.who or skin.text)
		NR.dusk.fade(r.lit, "HORIZONTAL", skin.accent, 0.22, skin.accent, 0)
		K.paint(r.rule, skin.line, 0.16)
		K.paint(r.under, skin.text, skin.light and 1 or 0)
	end
end
NR.onSkin(dress)

local function build(i)
	local r = CreateFrame("Button", i == 1 and "NakisRoadTargetButton" or ("NakisRoadTargetButton" .. i), UIParent, "SecureActionButtonTemplate")
	r:SetHeight(T.ROW_H)
	r:SetFrameStrata("MEDIUM")
	r:RegisterForClicks("AnyUp", "AnyDown")
	r:SetAttribute("type", "macro")
	local K = NR.kit
	r.rule = K.flat(r, "ARTWORK")                      -- a hairline to the row above
	r.rule:SetPoint("TOPLEFT", T.PAD + T.MARK + T.GAP, 0) r.rule:SetPoint("TOPRIGHT", -T.PAD, 0)
	K.thin(r.rule, "h", 1)
	r.rule:SetShown(i > 1)
	r.lit = K.flat(r, "HIGHLIGHT")
	r.lit:SetAllPoints()
	r.under = NR.dusk.lamp(r, 28, 28, "BORDER")        -- a light theme: a little dark under the game's pale mark
	r.mark = r:CreateTexture(nil, "ARTWORK")
	r.under:SetPoint("CENTER", r.mark)
	r.mark:SetPoint("LEFT", T.PAD, 0)
	r.name, r.count = K.text(r, "small"), K.text(r, "small", "OVERLAY", "RIGHT")
	r.name:SetPoint("LEFT", r.mark, "RIGHT", T.GAP, 0)
	r.name:SetWordWrap(false)
	r.count:SetPoint("RIGHT", -T.PAD, 0)
	r.name:SetPoint("RIGHT", r.count, "LEFT", -10, 0)
	local function rowBox(b, self)
		local who = rawget(self, "who")
		if not who then return end
		local why = rawget(self, "why")
		b.title("Target " .. who)
		if why == "rare" then
			b.line("A rare, close by. Rares are special enemies you don't meet often, and they drop better things.")
		elseif why == "named" then
			b.line("One of your quests needs this one, and it's close by.")
		elseif why == "camp" then
			b.line("You can work on this quest here too.")
		end
		if rawget(self, "stale") then
			b.line("Done. Clears when combat ends.", "good")
		end
		if rawget(self, "marks") and not (IsInGroup and IsInGroup()) then
			b.line(("Click while you have nobody targeted, and it also gets a %s over its head, so it's easy to spot."):format(rawget(self, "markId") == T.STAR and "star" or "moon"), "quiet")
		end
		if i == 1 then
			local key = GetBindingKey and GetBindingKey("CLICK NakisRoadTargetButton:LeftButton")
			b.line(key and ("Key: " .. key) or "Give it a key: /ember bind target F", "hint")
		end
		local locked = NR.opt("itemLock")
		if inCombat() then
			if pending and not locked then
				b.line("In combat: list updates and moving wait until combat ends.", "hint")
			elseif pending then
				b.line("In combat: list updates wait until combat ends.", "hint")
			elseif not locked then
				b.line("In combat: moving waits until combat ends.", "hint")
			end
		elseif locked then
			b.line("Locked in place. Unlock in Settings to move.", "hint")
		else
			b.line("Hold Shift and drag to move the list.", "hint")
		end
	end
	-- Hold Shift and drag any row: the whole list moves. The rows hang from the
	-- first one, so that is the one that moves; where it lands is kept (targetPos). Never in a
	-- fight, and not while "Lock it in place" is on.
	r:SetMovable(true)
	r:SetClampedToScreen(true)
	NR.buttons.grip(r, function(self)
		if rawget(self, "who") then NR.tips.box(self, rowBox, "ANCHOR_BOTTOMRIGHT") end
	end, function()
		T.moving = true
		rows[1]:StartMoving()
		return true
	end, function() if T.moving then T.drop() end end)      -- (in a fight that waits for its end)
	r:Hide()
	rows[i] = r
	return r
end

-- ---------------------------------------------------------------- what a click does
-- The two marks: hidden buttons of the game's own kind, pressed by a row's macro. They mark your target, if nothing marks it yet.
local BUTTON = { [T.MOON] = "NakisRoadMarkMoon", [T.STAR] = "NakisRoadMarkStar" }
local marker = {}
local function markButton(id)
	if marker[id] then return end
	local b = CreateFrame("Button", BUTTON[id], UIParent, "SecureActionButtonTemplate")
	b:Hide()
	b:RegisterForClicks("LeftButtonUp")
	b:SetAttribute("useOnKeyDown", false)       -- (a "/click" is the button let go of, whatever that setting says)
	b:SetAttribute("type", "raidtarget")
	b:SetAttribute("action", "set-unmarked")
	b:SetAttribute("marker", id)
	marker[id] = b
end

-- A row's macro, and whether it may mark. Nobody of that name in reach: a living target stays yours.
-- A macro cannot ask who your target is, so a mark must never follow a click that may have left the old one in
-- place. With a living target the macro names the mob and stops there. Without one, whoever is your target after
-- that bears this very name. [harm]: someone to talk to gets none, and the game itself refuses one on an enemy player.
local function macro(w)
	local name = w.name:gsub("[\r\n]", " ")
	if not w.talk then
		local text = "/cleartarget [dead]\n/targetexact [exists] " .. name .. "\n/stopmacro [exists]\n/targetexact " .. name
			.. "\n/click [nogroup,harm,nodead] " .. BUTTON[w.mark]
		if #text <= T.MACRO_MAX then markButton(w.mark) return text, true end
	end
	return "/cleartarget [dead]\n/targetexact " .. name, nil
end

-- Lets go of the list and keeps where it landed (never in a fight).
function T.drop()
	if inCombat() then T.stopAfterFight = true return end
	T.moving, T.stopAfterFight = false, nil
	local first = rows[1]
	if not first then return end
	first:StopMovingOrSizing()
	if first.SetUserPlaced then first:SetUserPlaced(false) end     -- our own targetPos places it, not the game's layout cache
	local point, _, rel, x, y = first:GetPoint(1)
	NakisRoadSettings = NakisRoadSettings or {}
	NakisRoadSettings.targetPos = { point or "CENTER", rel or "CENTER", math.floor((x or 0) + 0.5), math.floor((y or 0) + 0.5) }
	T.apply()                -- (its rows hang down or stand up by where it lies now)
end

-- `up`: the rows after the first stand over it, for a list dropped at the foot of the screen (hung down they would
-- all be pushed onto the first one's spot).
local function place(r, i, up)
	if i == 1 and T.moving then return end       -- in your hand: leave it be
	r:ClearAllPoints()
	if i == 1 then
		local item = _G.NakisRoadItemButton
		local pos = NR.opt("targetPos")
		if type(pos) == "table" and pos[1] then       -- where you dragged it (Shift and drag)
			r:SetPoint(pos[1], UIParent, pos[2] or pos[1], pos[3] or 0, pos[4] or 0)
		elseif item then r:SetPoint("TOPLEFT", item, "TOPRIGHT", 12, -4)
		else r:SetPoint("CENTER", UIParent, "CENTER", 60, -180) end
	elseif up then r:SetPoint("BOTTOMLEFT", rows[i - 1], "TOPLEFT", 0, 0)
	else r:SetPoint("TOPLEFT", rows[i - 1], "BOTTOMLEFT", 0, 0) end
end
local function noRoom(n, rowH)      -- for `n` more rows under the first one, and there is over it
	local low, high, h = rows[1]:GetBottom(), rows[1]:GetTop(), UIParent:GetHeight()
	return type(low) == "number" and type(high) == "number" and low < n * rowH and h - high >= n * rowH
end

-- Words only (free in a fight): each row's count as the quest log says now; a row whose
-- mob is no longer wanted dims until the fight ends and it can go.
function T.recount()
	for i = 1, T.MAX do
		local r = rows[i]
		local who = r and rawget(r, "who")
		if who then
			local found
			for _, w in ipairs(want) do if w.name == who then found = w break end end
			if found then r.count:SetText(countText(found)) end
			rawset(r, "stale", not found and true or nil)
			r:SetAlpha((found and 1 or 0.45) * (NR.window and NR.window.there or 1))
		end
	end
end

-- The rows, out of a fight; in one, only the counts, and the rest waits for it to end.
function T.apply()
	T.gather()
	if inCombat() then
		pending = true
		T.recount()
		NR.tips.refresh()
		return
	end
	pending = false
	local on = NR.opt("itemButton") and NR.opt("targetList")      -- its own switch: "Target list"
	if NR.stowed and NR.stowed() then on = false end                -- everything hidden away
	local width = T.MIN_W
	for i = 1, T.MAX do
		local w = on and want[i]
		local r = rows[i] or (w and build(i))
		if r then
			if w then
				r.who, r.markId, r.why, r.stale = w.name, w.mark, w.why, nil
				local text, marks = macro(w)
				r.marks = marks
				r:SetAttribute("macrotext", text)
				r.mark:SetTexture(ICON .. w.mark)
				r.name:SetText(w.name)
				r.count:SetText(countText(w))
				r:SetAlpha(NR.window and NR.window.there or 1)
				local need = T.PAD * 2 + T.MARK + T.GAP + (r.name:GetStringWidth() or 60) + 14 + (r.count:GetStringWidth() or 0)
				width = math.max(width, math.ceil(need))
			else
				r.who, r.markId, r.why, r.stale, r.marks = nil, nil, nil, nil, nil
				r:SetAttribute("macrotext", nil)
				r:Hide()
			end
		end
	end
	local sw, rowH, sh = T.size()
	width = math.floor(math.min(width, T.MAX_W) * sw + 0.5)
	local icon = math.floor(T.MARK * math.min(sh, 1.4) + 0.5)
	local last, up
	for i = 1, T.MAX do
		local r = rows[i]
		if r and rawget(r, "who") then
			r:SetWidth(width)
			r:SetHeight(rowH)
			r.mark:SetSize(icon, icon)
			if i == 2 then up = noRoom(T.MAX - 1, rowH) end      -- (for as many as there can be: a mob more never turns the list over)
			place(r, i, up)
			r:Show()
			last = r
		end
	end
	for i = 1, T.MAX do if rows[i] then rows[i].rule:SetShown(i > 1 and not up or up and rows[i] ~= last or false) end end      -- between two rows, whichever way they stand
	if last and not panel then
		panel = CreateFrame("Frame", "NakisRoadTargetPanel", UIParent)
		panel:SetFrameStrata("LOW")                       -- under the rows, whatever level the game gives them
	end
	if not panel then return end
	panel:SetShown(last ~= nil)
	if last then
		panel:ClearAllPoints()
		panel:SetPoint("TOPLEFT", up and last or rows[1], "TOPLEFT", 0, 4)
		panel:SetPoint("BOTTOMRIGHT", up and rows[1] or last, "BOTTOMRIGHT", 0, -4)
		dress()
	end
	NR.tips.refresh()      -- a row's box, when up, speaks of the row as it is now
end

-- ---------------------------------------------------------------- when it changes
NR.on("PLAYER_REGEN_DISABLED", function() if T.moving then T.drop() end end)      -- just before the lock: let go of it
NR.on("PLAYER_REGEN_ENABLED", function()
	if T.stopAfterFight then T.drop() end
	if pending then T.apply() end
end)
NR.on("PLAYER_ENTERING_WORLD", function() T.apply() end)
NR.onBatch("quests", function() T.apply() end)
-- a kill moves a count: read again a moment later, once, and only while a row shows
local due = false
local recount = NR.timed(function() due = false T.gather() T.recount() end, "target list counts")
NR.on("QUEST_LOG_UPDATE", function()
	if due or not (rows[1] and rawget(rows[1], "who")) then return end
	due = true
	if C_Timer and C_Timer.After then C_Timer.After(0.2, recount) else recount() end
end)

-- "Close by" names a mob, or stops: the list follows
if NR.near and NR.near.update then
	local update, lastId = NR.near.update, nil
	NR.near.update = function(...)
		local r = update(...)
		local p = NR.near.pick
		local id = p and p.kind == "target" and p.id or nil
		if id ~= lastId then lastId = id T.apply() end
		return r
	end
end

-- its switch or its size, changed: the rows at once (out of a fight; in one, after it)
local setOpt = NR.setOpt
NR.setOpt = function(key, value, ...)
	local r = setOpt and setOpt(key, value, ...)
	if key == "itemButton" or key == "targetList" or key == "targetW" or key == "targetH" then T.apply() end
	return r
end
NR.kit.onRefit(function() T.apply() end)
G.follow(function() T.apply() end)
G.count(function() T.apply() end)
