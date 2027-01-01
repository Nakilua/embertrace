-- Embertrace: class steps. Your class trainer, woven into the road.
-- Nothing here pulls you off the road on its own:
--   * the level a new spell opens: one note on the card, "New at your Mage trainer: Frostbolt
--     (rank 3), Fireball (rank 4)"
--   * walking past a trainer of your class (in a town the road takes you through anyway):
--     the card's foot line says so, "Mage trainer here: 3 new spells · 1g 20s" (what they cost,
--     and what you carry when that is short)
--   * only when spells have waited a while (you passed two trainer levels without one on
--     the way) does the foot line name the nearest trainer, still never a forced detour
-- What a trainer teaches comes from Data/ClassTraining.lua. A spell counts once your level
-- reaches it, you don't know it yet, you know the rank under it (talent ranks too) and your
-- race may learn it. Opening your class trainer's window corrects the data for this
-- character: what the trainer doesn't offer you at your level stops counting.
-- Always on, no switch; Quiet mutes it. Worked out when your spells, level or
-- zone change and on a slow tick (seconds, never per frame).

local _, NR = ...
if NR.twin then return end
local G = NR.guide
local T = {}
NR.train = T

T.NEAR = 90          -- yards: a trainer this close is "here"
T.BEHIND = 4         -- levels: spells waiting this long make the card name the nearest trainer
T.TICK, T.TICK_CITY = 6, 15

local CLASS = { [1] = "Warrior", [2] = "Paladin", [3] = "Hunter", [4] = "Rogue", [5] = "Priest", [7] = "Shaman", [8] = "Mage", [9] = "Warlock", [11] = "Druid" }

local function you()
	local className, _, classId = UnitClass("player")
	local _, _, raceId = UnitRace("player")
	local side = (UnitFactionGroup("player") or ""):sub(1, 1)
	return classId, raceId, side, UnitLevel("player") or 1, className
end

local function knows(spell)
	return spell ~= nil and spell > 0 and NR.knows(spell)
end

-- A talent rank's rank before has no id in our data: the game answers by name for a spell you know.
local function knowsName(name)
	local CS = C_Spell
	if CS and CS.GetSpellInfo then
		local ok, info = pcall(CS.GetSpellInfo, name)
		if ok and info then return true end
	end
	if GetSpellInfo then
		local ok, n = pcall(GetSpellInfo, name)
		return ok and n ~= nil
	end
	return false
end

local function raceMay(mask, race)
	if not mask or mask == 0 or not race then return true end
	return math.floor(mask / 2 ^ (race - 1)) % 2 == 1
end

local function skipped()
	NakisRoadChar = NakisRoadChar or {}
	NakisRoadChar.trainSkip = nil          -- (an older list, with every spell on it that was still to learn)
	NakisRoadChar.notTaught = NakisRoadChar.notTaught or {}
	return NakisRoadChar.notTaught
end

-- What your trainer has for you now: { row, ... } lowest level first. row = data line.
local cache
function T.pending()
	if cache then return cache end
	cache = {}
	local data = NR.trainData and NR.trainData.spells
	local classId, race, _, level = you()
	local rows = data and classId and data[classId]
	if not rows then return cache end
	local skip = skipped()
	for _, r in ipairs(rows) do
		local lv, spell, name, _, _, prev, mask = r[1], r[2], r[3], r[4], r[5], r[6], r[7]
		if lv > level then break end
		if not skip[spell] and raceMay(mask, race) and not knows(spell) then
			local ready = prev == 0 or (prev > 0 and knows(prev)) or (prev < 0 and knowsName(name))
			if ready then cache[#cache + 1] = r end
		end
	end
	return cache
end
function T.forget() cache = nil end

-- "Frostbolt (rank 3), Fireball (rank 4) and 2 more"
function T.names(list, most)
	most = most or 2
	local out = {}
	for k = 1, math.min(#list, most) do
		local r = list[k]
		out[k] = (r[4] or 0) > 0 and ("%s (rank %d)"):format(r[3], r[4]) or r[3]
	end
	local text = table.concat(out, ", ")
	if #list > most then text = text .. (" and %d more"):format(#list - most) end
	return text
end

-- What the trainer asks for these spells: "1g 20s", plus what you carry when it is more than you
-- have ("1g 20s, you have 40s"). Quiet text, only when the data has a price.
function T.coins(copper)
	copper = math.floor(copper or 0)
	local g, sv, c = math.floor(copper / 10000), math.floor(copper % 10000 / 100), copper % 100
	if g > 0 then return sv > 0 and ("%dg %ds"):format(g, sv) or ("%dg"):format(g) end
	if sv > 0 then return c > 0 and ("%ds %dc"):format(sv, c) or ("%ds"):format(sv) end
	return ("%dc"):format(c)
end

-- On the card with the game's own coins, where it has them: "2s" beside "0:11" reads as two seconds. An amount never
-- parts at a line's end. (Little pictures: for the screen only, never for the chat.)
function T.coin(copper) return ((NR.coinText(copper, 12) or T.coins(copper)):gsub(" ", "\194\160")) end

function T.cost(list)
	local total = 0
	for _, r in ipairs(list) do total = total + (tonumber(r[5]) or 0) end
	if total <= 0 then return end
	local text = T.coin(total)
	local have = GetMoney and GetMoney()
	if have and have < total then text = text .. ", you have " .. T.coin(have) end
	return text
end

-- Your side's trainers for your class: { npc, name, side, map, x, y, up to which level }. Those where a character begins teach
-- the first lessons only: two levels on, when the next ones come, you are past them.
function T.trainers()
	local classId, _, side, level = you()
	local all = NR.trainData and NR.trainData.trainers and NR.trainData.trainers[classId] or {}
	local out = {}
	for _, t in ipairs(all) do
		if (t[3] == "B" or t[3] == side) and not (t[7] and level >= t[7] + 2) then out[#out + 1] = t end
	end
	return out
end

local function world(map, x, y)
	if not (NR.travel and NR.travel.world) then return end
	return NR.travel.world(map, x, y)
end

-- The nearest of your trainers on this continent: trainer, yards.
function T.nearest()
	if not (NR.travel and NR.travel.where) then return end
	local map, x, y = NR.travel.where()
	if not map then return end
	local pc, px, py = world(map, x, y)
	if not pc then return end
	local best, bestD
	for _, t in ipairs(T.trainers()) do
		local c, wx, wy = world(t[4], t[5], t[6])
		if c == pc then
			local d = math.sqrt((wx - px) ^ 2 + (wy - py) ^ 2)
			if not bestD or d < bestD then best, bestD = t, d end
		end
	end
	return best, bestD
end

local function mapName(map)
	local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(map)
	return info and info.name
end

-- The card's foot line, or nil.
T.line = nil
local notHere = {}      -- [spell] = true: not in the window of the beginners' trainer you looked at last
function T.check()
	local text
	if not NR.opt("quiet") then
		local list = T.pending()
		local t, d
		if #list > 0 then t, d = T.nearest() end
		if t and t[7] and d <= T.NEAR and next(notHere) then      -- what this beginners' trainer doesn't have, as their window showed
			local has = {}
			for _, r in ipairs(list) do if not notHere[r[2]] then has[#has + 1] = r end end
			list = has
		end
		if #list > 0 then
			local _, _, _, level, className = you()
			local n = #list
			local what = n == 1 and T.names(list, 1) or ("%d new spells"):format(n)
			local price = T.cost(list)
			if t and d and d <= T.NEAR then
				text = ("%s trainer here: %s"):format(className or "Class", what)
				if price then text = text .. " · " .. price end
			elseif list[1][1] <= level - T.BEHIND then
				local where = t and mapName(t[4])
				if NR.atSixty then text = n == 1 and "Learn " .. T.names(list, 1) or ("%d spells to train"):format(n)
				else text = ("%s waiting at your trainer%s"):format(n == 1 and T.names(list, 1) or ("%d new spells"):format(n), where and (" · nearest in " .. where) or "") end
				if price then text = text .. " · " .. price end
			end
		end
	end
	-- riding, once open: only while you stand in the riding trainer's zone (never a nag elsewhere)
	if not text and not NR.opt("quiet") then
		local r = T.ride()
		if r and NR.travel and NR.travel.where and select(1, NR.travel.where()) == r[3] then
			text = "Riding: " .. T.rideWords(r)
		end
		-- and once you ride, your first mount, at its seller's (T.mount)
		local mt = not text and T.mount()
		if mt and NR.travel and NR.travel.where and select(1, NR.travel.where()) == mt[3] then
			text = T.mountWords(mt)
		end
	end
	if text == T.line then return false end
	T.line = text
	return true
end
function T.alert() return T.line end

local function redraw()
	if T.check() and NR.window and NR.window.draw then NR.window.draw() end
end

-- Riding (Forever's own quests, questdb): at 40 "Learning to Ride", at 60 "Swift as the Wind",
-- from your race's riding trainer. { quest, trainer, map, x, y } by race id (the spot is the quest giver's in
-- the quest data: a test holds them together); levels in RIDE_AT.
local RIDE_AT = { 40, 60 }
T.RIDE = {
	[40] = { [1] = { 97170, "Randal Hunter", 1429, 84.2, 65.0 }, [2] = { 97194, "Kildar", 1454, 69.2, 13.2 }, [3] = { 97018, "Ultham Ironhorn", 1426, 63.8, 50.2 },
		[4] = { 97074, "Jartsam", 1457, 38.6, 16.0 }, [5] = { 97203, "Velma Warnam", 1420, 60.0, 52.4 }, [6] = { 97204, "Kar Stormsinger", 1412, 46.7, 61.9 },
		[7] = { 97188, "Binjy Featherwhistle", 1426, 49.2, 48.0 }, [8] = { 97200, "Xar'Ti", 1411, 55.2, 75.4 }, [95] = { 97205, "Genn Fairweather", 2521, 53.8, 81.3 },
		[96] = { 97205, "Genn Fairweather", 2521, 53.8, 81.3 } },
	[60] = { [1] = { 99206, "Randal Hunter", 1429, 84.2, 65.0 }, [2] = { 99204, "Kildar", 1454, 69.0, 13.8 }, [3] = { 99209, "Ultham Ironhorn", 1426, 63.8, 50.2 },
		[4] = { 99205, "Jartsam", 1457, 38.4, 15.8 }, [5] = { 99208, "Velma Warnam", 1420, 60.0, 52.4 }, [6] = { 99202, "Kar Stormsinger", 1412, 46.8, 61.8 },
		[7] = { 99207, "Binjy Featherwhistle", 1426, 49.2, 48.0 }, [8] = { 99201, "Xar'Ti", 1411, 55.2, 75.4 }, [95] = { 99203, "Genn Fairweather", 2521, 53.8, 81.2 },
		[96] = { 99203, "Genn Fairweather", 2521, 53.8, 81.2 } },   -- (the data lists 99203 for one of Zephras's two races only; he trains both at 40 and
}                                                                   --  hands both An Epic Ride, and the stop closes on the riding skill itself, so both get the row)
local RIDE_SPELL = { [40] = 33388, [60] = 33391 }      -- Apprentice and Journeyman Riding
local RIDE_NAME = { [40] = "Learning to Ride", [60] = "Swift as the Wind" }

-- The riding step that is open to you now: { quest, trainer, map, level, title, x, y }, or nil.
function T.ride()
	local _, race, _, level = you()
	for k = #RIDE_AT, 1, -1 do
		local at = RIDE_AT[k]
		local r = level >= at and T.RIDE[at][race or 0]
		if r then
			if (G.handedIn and G.handedIn(r[1])) or knows(RIDE_SPELL[at]) then return nil end
			return { r[1], r[2], r[3], at, RIDE_NAME[at], r[4], r[5] }
		end
	end
end

-- "see Xar'Ti in Durotar"
function T.rideWords(r)
	local where = mapName(r[3])
	return ("see %s%s"):format(r[2], where and (" in " .. where) or "")
end

-- Your first mount is free: once you know Apprentice Riding, your people's mount seller has a quest that lets you pick
-- one (no money, no class asked, and one such quest in all). The sellers, the spots and the choices are those of the
-- quests themselves (questdb); Humans and Tauren can go to more than one seller.
-- { quest, seller, map, x, y, "the choices", their items } by race id, the seller by your riding trainer first.
T.MOUNT = {
	[1] = { { 97045, "Katie Hunter", 1429, 84.0, 65.4, "Pinto Horse, Brown Horse or Chestnut Mare", { 2414, 5656, 5655 } },
		{ 97171, "Unger Statforth", 1437, 8.6, 54.4, "Pinto Horse, Brown Horse, Chestnut Mare or Black Stallion", { 2414, 5656, 5655, 2411 } },
		{ 98166, "Gregor MacVince", 1445, 65.2, 51.4, "Pinto Horse, Brown Horse or Chestnut Mare", { 2414, 5656, 5655 } },
		{ 99326, "Merideth Carlson", 1424, 52.2, 55.4, "Pinto Horse, Brown Horse or Chestnut Mare", { 2414, 5656, 5655 } } },
	[2] = { { 96994, "Ogunaro Wolfrunner", 1454, 69.2, 12.6, "Brown, Dire, Timber or Black Wolf", { 5668, 5665, 1132, 1041 } } },
	[3] = { { 97017, "Veron Amberstill", 1426, 63.4, 50.6, "White, Brown or Gray Ram", { 5873, 5872, 5864 } } },
	[4] = { { 95511, "Lelanai", 1457, 38.4, 15.6, "Striped or Spotted Frostsaber, Striped Nightsaber or Striped Dawnsaber", { 8631, 8632, 8629, 274706 } } },
	[5] = { { 96997, "Zachariah Post", 1420, 59.8, 52.6, "Red, Brown, Blue or Black Skeletal Horse", { 13331, 13333, 13332, 276063 } } },
	[6] = { { 96982, "Harb Clawhoof", 1412, 46.6, 61.9, "Grey, Brown or White Kodo", { 15277, 15290, 275993 } },
		{ 97446, "Tylana Clawhoof", 1442, 46.1, 59.9, "Grey, Brown, White or Lavender Kodo", { 15277, 15290, 275993 } } },      -- (the lavender one's item is in no list)
	[7] = { { 97046, "Milli Featherwhistle", 1426, 49.2, 48.0, "Unpainted, Green, Blue or Red Mechanostrider", { 13322, 13321, 8595, 8563 } } },
	[8] = { { 96989, "Zjolnir", 1411, 55.2, 75.6, "Emerald, Turquoise or Violet Raptor", { 8588, 8591, 8592 } } },
	[95] = { { 96996, "Genn Fairweather", 2521, 53.8, 81.3, "Empyrean, Stormy or Umber Galestrider", { 269681, 269683, 274930 } } },
}
T.MOUNT[96] = T.MOUNT[95]

-- Is the mount this item teaches yours: in your bags, in the bank, or learned?
local function ownMount(item)
	if NR.itemCountBank(item) > 0 then return true end
	local MJ = C_MountJournal
	local id = MJ and MJ.GetMountFromItem and MJ.GetMountInfoByID and MJ.GetMountFromItem(item)
	return id and select(11, MJ.GetMountInfoByID(id)) or false      -- collected
end

-- The sellers who have a free mount for you now: rows of T.MOUNT, or nil. A paladin's or warlock's own mount, one
-- borrowed or one from elsewhere doesn't count: the quest still gives you yours.
function T.mounts()
	local _, race, _, level = you()
	local rows = level >= RIDE_AT[1] and T.MOUNT[race or 0]
	if not rows then return nil end
	local r = T.RIDE[40][race]
	if not (knows(RIDE_SPELL[40]) or knows(RIDE_SPELL[60]) or (G.handedIn and r and G.handedIn(r[1]))) then return nil end
	for _, m in ipairs(rows) do
		if G.handedIn and G.handedIn(m[1]) then return nil end
		for _, i in ipairs(m[7]) do if ownMount(i) then return nil end end
	end
	return rows
end

-- The one on the map you are on, else the first: { quest, seller, map, x, y, choices, items }, or nil.
function T.mount()
	local rows = T.mounts()
	if not rows then return nil end
	local here = rows[2] and NR.travel and NR.travel.where and NR.travel.where()
	for _, m in ipairs(rows) do if m[3] == here then return m end end
	return rows[1]
end

-- "Your first mount is free: see Katie Hunter"
function T.mountWords(m) return "Your first mount is free: see " .. m[2] end

-- What the ding says: the spells this very level brings, their price and where to learn them,
-- then riding when this level opens it. Nil when the level brings nothing.
function T.dingText(level, noSpells)
	local parts = {}
	local fresh = {}
	if not noSpells then for _, r in ipairs(T.pending()) do if r[1] == level then fresh[#fresh + 1] = r end end end
	if #fresh > 0 then
		local price = T.cost(fresh)
		local t, d = T.nearest()
		local where = t and not (d and d <= T.NEAR) and mapName(t[4])
		-- names only (ranks wait for the trainer), each kept whole so a line never breaks inside one,
		-- and the place joins with a comma: a wrap never leaves a " · " hanging at a line's end
		local names = {}
		for k = 1, math.min(#fresh, 2) do names[k] = fresh[k][3]:gsub(" ", "\194\160") end
		local list = table.concat(names, ", ") .. (#fresh > 2 and (" and %d more"):format(#fresh - 2) or "")
		parts[#parts + 1] = ("New spells: %s%s%s"):format(list,
			price and (" · " .. price) or "", where and (", in\194\160" .. where:gsub(" ", "\194\160")) or "")
	end
	local r = T.ride()
	if r and r[4] == level then parts[#parts + 1] = "Riding: " .. T.rideWords(r) end
	if #parts == 0 then return nil end
	return table.concat(parts, "\n")
end

-- The level a new spell opens: one note, only for what this very level brings. The talent hint
-- (Talent.lua) comes a beat later and joins this note rather than taking its place.
T.ding = nil
NR.on("PLAYER_LEVEL_UP", function(level)
	T.forget()
	T.ding = nil
	if NR.opt("quiet") then return end
	level = tonumber(level)
	if not level then return end
	C_Timer.After(1, function()
		-- the level-up card (LevelCard.lua) is up with these spells: the note leaves them to it
		local LC = NR.levelCard
		local text = T.dingText(level, LC and LC.shown() and LC.current and LC.current.level == level)
		if text then
			G.note(text)
			T.ding = { text = text, at = G.whyAt }
		end
		redraw()
	end)
end)

NR.on("SPELLS_CHANGED", T.forget)      -- often enough to leave the drawing to the tick
local soon      -- (new talents come as many spells at once: one look for all of them)
NR.on("LEARNED_SPELL_IN_SKILL_LINE", function()
	T.forget()
	if soon then return end
	soon = true
	C_Timer.After(0.1, function() soon = nil redraw() end)
end)
NR.on("ZONE_CHANGED_NEW_AREA", function() redraw() end)

-- Your own class trainer's window: whatever it doesn't offer you at your level stops counting
-- for this character (a spell Forever moved, renamed or gave another id).
local function isMyTrainer()
	if IsTradeskillTrainer and IsTradeskillTrainer() then return false end
	local _, _, _, _, className = you()
	local T2 = C_TooltipInfo
	if not (className and T2 and T2.GetUnit) then return false end
	local ok, data = pcall(T2.GetUnit, "npc")
	if not (ok and data and data.lines) then return false end
	for i = 2, math.min(#data.lines, 3) do
		local t = data.lines[i] and data.lines[i].leftText
		if t and t:find(className .. " Trainer", 1, true) then return true end
	end
	return false
end

-- Is this a trainer where characters begin? They leave out lessons even of the levels they teach.
local function beginners(classId)
	local guid = UnitGUID and UnitGUID("npc")
	local id = type(guid) == "string" and not (issecretvalue and issecretvalue(guid)) and tonumber((guid:match("%-(%d+)%-%x+$")))
	for _, t in ipairs(id and classId and NR.trainData.trainers and NR.trainData.trainers[classId] or {}) do
		if t[1] == id then return t[7] ~= nil end
	end
	return false
end

function T.readWindow()
	if not (GetNumTrainerServices and GetTrainerServiceInfo and isMyTrainer()) then return end
	local n = GetNumTrainerServices() or 0
	if n == 0 then return end
	local offered, unsure, whole = {}, {}, true
	for i = 1, n do
		local name, kind, _, _, rank = GetTrainerServiceInfo(i)
		-- (one you can't take yet, for want of a stance or a skill, is taught here all the same)
		if name and kind ~= "header" then
			local r0 = type(rank) == "string" and tonumber(rank:match("(%d+)"))
			local r = r0 or 0
			offered[name .. "#" .. r] = true
			if not r0 then unsure[name] = true end      -- (its rank may come later too: it could be any of them)
		elseif not name then whole = false end      -- its name is still on the way from the server
	end
	-- a list the player has narrowed down says nothing about what is missing from it
	for _, f in ipairs({ "available", "unavailable" }) do
		if GetTrainerServiceTypeFilter and not GetTrainerServiceTypeFilter(f) then whole = false end
	end
	local function here(r)      -- a spell of one rank only: some windows say "Rank 1", some say nothing
		local rank = r[4] or 0
		return offered[r[3] .. "#" .. rank] or rank < 2 and offered[r[3] .. "#" .. 1 - rank]
	end
	local skip = skipped()
	-- one an earlier trainer didn't have, and this one does, counts again
	local data, classId = NR.trainData and NR.trainData.spells, (you())
	local upTo = 0      -- the highest lesson of ours in this window: a beginners' trainer says nothing about the later ones
	for _, r in ipairs(data and classId and data[classId] or {}) do
		if here(r) then
			skip[r[2]] = nil
			upTo = math.max(upTo, r[1])
		end
	end
	T.forget()
	if whole then
		local first = beginners(data and classId)
		if first then notHere = {} end
		for _, r in ipairs(T.pending()) do
			if not here(r) and not unsure[r[3]] then
				if first then notHere[r[2]] = true elseif r[1] <= upTo then skip[r[2]] = true end
			end
		end
		T.forget()
	end
	redraw()
end
local function readSoon() C_Timer.After(0.3, T.readWindow) end
NR.on("TRAINER_SHOW", readSoon)
NR.on("TRAINER_UPDATE", readSoon)
NR.on("TRAINER_SERVICE_INFO_NAME_UPDATE", readSoon)
NR.on("TRAINER_CLOSED", function() T.forget() redraw() end)

local tick
tick = NR.timed(function()
	C_Timer.After(NR.city and T.TICK_CITY or T.TICK, tick)
	if not NR.opt("quiet") then redraw() elseif T.line then T.line = nil if NR.window and NR.window.draw then NR.window.draw() end end
end, "Class steps")

NR.on("PLAYER_ENTERING_WORLD", function()
	T.forget()
	if T.started then return end
	T.started = true
	C_Timer.After(T.TICK, tick)
end)

T.CLASS = CLASS

-- Light at load: only your class's trainer table is ever read, and your class
-- never changes, so drop the other classes' spells and trainers. Unknown class: keep it all.
function T.trim(classId)
	local data = NR.trainData
	if not (data and classId) then return false end
	if data.spells then data.spells = { [classId] = data.spells[classId] } end
	if data.trainers then data.trainers = { [classId] = data.trainers[classId] } end
	T.forget()
	return true
end

if not NakisRoadKeepAllData and UnitClass then
	local _, _, classId = UnitClass("player")
	T.trim(classId)
end
