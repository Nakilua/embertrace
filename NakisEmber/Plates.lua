-- Embertrace: quest marks on nameplates. A mob one of your quests needs wears a small mark
-- beside its nameplate with the count still to go ("3/8"), so you see it in the fight
-- without looking away.
--   the mark      the same one the map uses for that kind of work (kill, loot, use), from
--                 the same sheet, in the colour picked for the map marks
--   the count     what you have of what the quest asks, read from your quest log
--   gone          once that part of the quest is done, or the quest is
-- Which mob counts for what comes from the same table the tooltips use (QuestTips.lua,
-- built once per change in which quests you carry). Nothing runs per frame: a mark is put on when a
-- nameplate appears, taken off when it goes, and its count is read again only when the
-- quest log changes, a moment later, and only for the plates that wear one.
-- Its own switch is "Quest marks on nameplates".
-- It also follows "Quest lines on tooltips" (questTips), so Quiet turns it off too.
-- While Questie draws its own mark there ours stay away (Pins.lua sees it switched on or off).
-- A nameplate the game keeps to itself (inside instances) is never touched.

local _, NR = ...
if NR.twin then return end
local K = NR.kit
local P = {}
NR.plates = P

P.SIZE = 14             -- the mark, in UI units: the minimap's mark size, off the small sheet
P.RECOUNT = 0.2         -- seconds after a quest log change before the counts are read again
P.FONT_SIZE = 10

local QL = NR.questLog
local worn = {}         -- [unit] = the mark on that unit's plate
local spare = {}        -- marks taken off, to put on the next plate
local listeners = {}    -- fn(unit, plate) when a plate appears (Rares.lua)
local due = false

local function secret(v) return issecretvalue and issecretvalue(v) end
local KIND = { monster = "kill", item = "loot", object = "use" }

-- The npc id behind a unit, or nil (a player, a pet, a hidden guid).
function P.idOf(unit)
	local g = UnitGUID and UnitGUID(unit)
	if not g or secret(g) then return nil end
	local id, kind = NR.questTips.idOf(g)
	if kind ~= "Creature" and kind ~= "Vehicle" then return nil end
	return id
end

-- What a mob still counts for: the first part of a quest in your log it is for that is not
-- done yet -> have, need, mark kind (or nil). Live: read from the quest log every time.
function P.workOn(id)
	local list = id and NR.questTips.workFor(id)
	if not list then return nil end
	for _, w in ipairs(list) do
		local objs = w.q and w.i and QL.GetQuestObjectives and QL.GetQuestObjectives(w.q)
		local o = objs and objs[w.i]
		if o and not o.finished then
			local have, need = tonumber(o.numFulfilled), tonumber(o.numRequired)
			if not (have and need) and type(o.text) == "string" and not secret(o.text) then
				local a, b = o.text:match("(%d+)%s*/%s*(%d+)")
				have, need = tonumber(a), tonumber(b)
			end
			return have, need, KIND[o.type] or "kill"
		end
	end
	return nil
end

local function plateOf(unit)
	local NP = C_NamePlate
	local plate = NP and NP.GetNamePlateForUnit and NP.GetNamePlateForUnit(unit)
	if not plate or (plate.IsForbidden and plate:IsForbidden()) then return nil end
	return plate
end

local function make()
	local m = table.remove(spare)
	if m then return m end
	m = CreateFrame("Frame", nil, UIParent)
	m:SetSize(P.SIZE, P.SIZE)
	m.icon = m:CreateTexture(nil, "ARTWORK")
	m.icon:SetAllPoints()
	m.count = m:CreateFontString(nil, "OVERLAY")
	m.count:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", P.FONT_SIZE, "OUTLINE")
	m.count:SetPoint("LEFT", m, "RIGHT", 1, 0)
	m.count:SetTextColor(0.94, 0.88, 0.73)        -- the cream of the map marks
	m.count:SetShadowColor(0, 0, 0, 1)
	return m
end

local function dress(m, have, need, kind)
	local sheet = NR.pins and NR.pins.sheetFor and NR.pins.sheetFor(kind, true) or K.MARKS_SMALL
	if rawget(m, "kind") ~= kind or rawget(m, "sheet") ~= sheet then
		m.kind, m.sheet = kind, sheet
		local c = K.MARK_COORD[kind] or K.MARK_COORD.kill
		m.icon:SetTexture(m.sheet)
		m.icon:SetVertexColor(1, 1, 1)                -- the sheet's own colours, as on the map
		m.icon:SetTexCoord(c[1], c[2], c[3], c[4])
	end
	-- one to get (a named mob, a single item) needs no count: the mark says it
	m.count:SetText((have and need and need > 1) and (have .. "/" .. need) or "")
end

local function off(unit)
	local m = worn[unit]
	if not m then return end
	worn[unit] = nil
	m:Hide()
	m:ClearAllPoints()
	m:SetParent(UIParent)
	spare[#spare + 1] = m
end
P.off = off

-- Puts the mark on a plate, takes it off, or leaves it as it is.
function P.tag(unit)
	if not (NR.opt("questTips") and NR.opt("plateMarks")) or NR.pins.questie("nameplateEnabled") then off(unit) return end
	local plate = plateOf(unit)
	local have, need, kind
	if plate and not (UnitIsPlayer and UnitIsPlayer(unit)) and not (UnitIsDead and UnitIsDead(unit)) then
		have, need, kind = P.workOn(P.idOf(unit))
	end
	if not kind then off(unit) return end
	local m = worn[unit]
	if not m then
		m = make()
		worn[unit] = m
		m:SetParent(plate)
		m:ClearAllPoints()
		-- to the right of the bar, where the name and the bar leave room on every plate
		local bar = plate.UnitFrame and (plate.UnitFrame.healthBar or plate.UnitFrame.HealthBar)
		if bar and not (bar.IsForbidden and bar:IsForbidden()) then
			m:SetPoint("LEFT", bar, "RIGHT", 3, 0)
		else
			m:SetPoint("LEFT", plate, "RIGHT", 2, 0)
		end
	end
	dress(m, have, need, kind)
	m:Show()
end

function P.forEach(fn)
	local NP = C_NamePlate
	for _, plate in ipairs(NP and NP.GetNamePlates and NP.GetNamePlates() or {}) do
		local unit = plate.namePlateUnitToken or (plate.UnitFrame and plate.UnitFrame.unit)
		if unit then fn(unit, plate) end
	end
end

-- Every plate on screen looked at again (quest log changed, setting flipped).
function P.retag()
	for unit in pairs(worn) do off(unit) end
	P.forEach(P.tag)
end

-- The counts on the plates that wear a mark, read again; nothing else is looked at.
function P.recount()
	due = false
	for unit in pairs(worn) do P.tag(unit) end
end

local recount = NR.timed(P.recount, "nameplate counts")
local function soon()
	if due or not next(worn) then return end       -- nothing wears a mark: a quest change costs nothing here
	due = true
	C_Timer.After(P.RECOUNT, recount)
end
P.soon = soon

function P.onShow(fn) listeners[#listeners + 1] = fn end
function P.worn(unit) return worn[unit] end

NR.on("NAME_PLATE_UNIT_ADDED", function(unit)
	P.tag(unit)
	for i = 1, #listeners do listeners[i](unit) end
end)
NR.on("NAME_PLATE_UNIT_REMOVED", off)
-- in a fight too: the count moves as you kill (the batches wait out combat; this does not)
NR.on("QUEST_LOG_UPDATE", soon)
NR.on("UNIT_QUEST_LOG_CHANGED", function(unit) if unit == "player" then soon() end end)
-- a quest taken or handed in: every plate looked at again (a kill only moves counts, done above)
local seenSet
NR.onBatch("quests", function()
	local s = NR.questSetStamp and NR.questSetStamp()
	if s == seenSet then return end
	seenSet = s
	P.retag()
end)

-- the switch it follows, flipped: every plate on screen at once
local setOpt = NR.setOpt
NR.setOpt = function(key, value, ...)
	local r = setOpt(key, value, ...)
	if key == "questTips" or key == "plateMarks" or key == "quiet" or key == "markColour" then P.retag() end
	return r
end
