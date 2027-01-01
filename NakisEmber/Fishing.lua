-- Embertrace: the fishing journal's log. Always loaded and nearly nothing: it writes down what you catch, where you
-- stood and which way you faced, and it loads the journal itself (three folders, see below) when that is wanted. While you
-- are not fishing it does nothing: one event of your own casts, one question at a loot window ("is this a fishing
-- one?"), and the messages about lost fish are only listened to while a line is out.
-- Kept in NakisRoadChar.fishing, short strings and not tables.

local _, NR = ...
if NR.twin then return end
local F = {}
NR.fishing = F

F.SPELL = { [7620] = true, [7731] = true, [7732] = true, [18248] = true }      -- the four that throw a line
F.MACRO, F.BUTTON = "Ember Fishing", "CLICK NakisRoadFishButton:LeftButton"
F.NEAR = 12                                            -- yards: a catch this close to a spot joins it
F.ZONE, F.ALL = 120, 900                               -- spots kept: in one zone, in all
F.TRIPS, F.NOTES, F.LOG = 40, 200, 60
F.REST = 900                                           -- seconds after the last cast a trip is over
F.LATE = 3                                             -- ... and "your fish got away" may still come after the line is in
local floor, SPELL = math.floor, F.SPELL
local function clock() return GetTime and GetTime() or 0 end
local function now() return (GetServerTime and GetServerTime()) or (time and time()) or 0 end
local function dark(v) return issecretvalue and issecretvalue(v) or false end      -- the game keeps it from addons just now
local function later(secs, fn) if C_Timer and C_Timer.After then C_Timer.After(secs, NR.timed(fn, "Fishing.lua later")) end end

-- ---------------------------------------------------------------- the saved table, and who is told
local good                                             -- the one looked over already
-- A damaged file: what can't be read is let go, so one bad line never costs you the next catch.
local function readable(list, shape)
	local out = {}
	for i = 1, #list do
		if type(list[i]) == "string" and list[i]:find(shape) then out[#out + 1] = list[i] end
	end
	return out
end
local function sift(t)
	for id, s in pairs(t.items) do
		if type(id) ~= "number" or type(s) ~= "string" or not s:find("^%d+,") then t.items[id] = nil end
	end
	for map, list in pairs(t.at) do
		t.at[map] = type(map) == "number" and type(list) == "table" and readable(list, "^%-?%d+,%-?%d+,") or nil
	end
	for id, when in pairs(t.stamps) do if type(when) ~= "number" then t.stamps[id] = nil end end
	t.log, t.trips = readable(t.log, "^%d+,%d+,%d+,"), readable(t.trips, "^%-?%d+,%-?%d+,%d+,%d+,%d+,")
	t.began = tonumber(t.began)
	local whole, at = {}, {}                                       -- your notes: one that is damaged keeps its words, and loses only what can't be read
	for i, n in pairs(t.notes) do if type(i) == "number" and type(n) == "table" and type(n.text) == "string" then at[#at + 1] = i end end
	table.sort(at)
	for k = 1, #at do
		local n = t.notes[at[k]]
		n.t, n.map, n.x, n.y = tonumber(n.t), tonumber(n.map), tonumber(n.x), tonumber(n.y)
		if not (n.map and n.x and n.y) then n.x, n.y = nil, nil end
		whole[k] = n
	end
	t.notes = whole
	local p = t.trip
	if type(p) ~= "table" or type(p.items) ~= "table" or not (tonumber(p.t0) and tonumber(p.last)) then t.trip = nil return end
	p.t0, p.last, p.n, p.casts = tonumber(p.t0), tonumber(p.last), tonumber(p.n) or 0, tonumber(p.casts) or 0
	for id, n in pairs(p.items) do if type(id) ~= "number" or type(n) ~= "number" then p.items[id] = nil end end
end
function F.store()
	if type(NakisRoadChar) ~= "table" then NakisRoadChar = {} end
	local t = NakisRoadChar.fishing
	if t ~= nil and t == good then return t end
	if type(t) ~= "table" then t = {} NakisRoadChar.fishing = t end
	t.v = t.v or 1
	for k in ("items at trips notes stamps log"):gmatch("%a+") do if type(t[k]) ~= "table" then t[k] = {} end end
	for k in ("casts n away early"):gmatch("%a+") do t[k] = tonumber(t[k]) or 0 end
	sift(t)
	good = t
	return t
end
local heard = {}
function F.listen(fn) heard[#heard + 1] = fn end
local function tell(...)
	for i = 1, #heard do
		local ok, err = pcall(heard[i], ...)           -- one broken listener never stops the rest
		if not ok then NR.caught(err) end
	end
end

-- ---------------------------------------------------------------- your skill
function F.skill()
	if not (GetProfessions and GetProfessionInfo) then return nil end
	local _, _, _, i = GetProfessions()
	if not i then return nil end
	local _, _, rank, max, _, _, _, bonus = GetProfessionInfo(i)
	return rank, max, bonus or 0
end

-- ---------------------------------------------------------------- items
-- "count,firstTime,firstMap,x10,y10,lastTime"
function F.count(id)
	local s = F.store().items[id]
	return s and tonumber(s:match("^%d+")) or 0
end
function F.first(id)
	local s = F.store().items[id]
	if not s then return nil end
	local _, t, map, x, y = strsplit(",", s)
	x, y = tonumber(x), tonumber(y)
	return { t = tonumber(t), map = tonumber(map), x = x and x / 10, y = y and y / 10 }
end
function F.last(id)
	local s = F.store().items[id]
	return s and tonumber(s:match("(%d+)$")) or nil
end
function F.each(fn)
	for id, s in pairs(F.store().items) do fn(id, tonumber(s:match("^%d+")) or 0) end
end
local function tally(t, id, n, map, x, y, at)
	local had, rest = (t.items[id] or ""):match("^(%d+)(,.*,)%d+$")
	if had then t.items[id] = ("%d%s%d"):format(tonumber(had) + n, rest, at)
	else t.items[id] = ("%d,%d,%s,%s,%s,%d"):format(n, at, map or "", x or "", y or "", at) end
end

-- ---------------------------------------------------------------- spots
-- "x10,y10,face,kind,windows,lastTime,id:n id:n": where you stood, the way you faced (0 north, on by tens of degrees)
local function where()
	local T, map, x, y = NR.travel, nil, nil, nil
	if T and T.where then map, x, y = T.where() end
	if not map then return C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player") or nil end      -- in a dungeon: no spot to name
	local f = GetPlayerFacing and GetPlayerFacing()
	f = type(f) == "number" and not dark(f) and floor(math.deg(f) / 10 + 0.5) % 36 or ""
	return map, floor(x * 10 + 0.5), floor(y * 10 + 0.5), f
end
local function apart(map, x, y, sx, sy)                -- yards between two places of one map, each in tenths of a percent
	local W = NR.travel and NR.travel.world
	if W then
		local a, ax, ay = W(map, x / 10, y / 10)
		local b, bx, by = W(map, sx / 10, sy / 10)
		if a and b then return math.sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) end
	end
	return math.sqrt((x - sx) ^ 2 + (y - sy) ^ 2) * 4      -- a map the game can't measure: a tenth is about four yards
end
-- the spot to let go: the fewest catches, and of those the oldest
local function drop(at, only)
	local fromList, k, few, old
	for map, list in pairs(at) do
		if only == nil or only == map then
			for i = 1, #list do
				local n, last = list[i]:match("^[^,]*,[^,]*,[^,]*,[^,]*,(%d+),(%d+)")
				n, last = tonumber(n) or 0, tonumber(last) or 0
				if not few or n < few or (n == few and last < old) then fromList, k, few, old = list, i, n, last end
			end
		end
	end
	if fromList then table.remove(fromList, k) end
end
-- (a school and the open water beside it are two spots, or every later catch would count as one from the school)
local function mark(t, map, x, y, face, kind, things, stamp)
	local list = t.at[map]
	if type(list) ~= "table" then list = {} t.at[map] = list end
	local best, near
	for i = 1, #list do
		local sx, sy, k = list[i]:match("^(%-?%d+),(%-?%d+),[^,]*,([^,]*)")
		sx, sy = tonumber(sx), tonumber(sy)
		if sx and k == (kind or "w") and math.abs(sx - x) < 30 and math.abs(sy - y) < 30 then
			local d = apart(map, x, y, sx, sy)
			if d <= F.NEAR and (not near or d < near) then best, near = i, d end
		end
	end
	local what, n = "", 0
	if best then
		local sx, sy, f, _, w, _, had = strsplit(",", list[best])
		x, y, n, what = sx, sy, tonumber(w) or 0, had or ""
		if face == "" then face = f end
	else
		if #list >= F.ZONE then drop(t.at, map) end
		local all = 0
		for _, l in pairs(t.at) do all = all + #l end
		if all >= F.ALL then drop(t.at) end
		best = #list + 1
	end
	for _, it in ipairs(things) do
		local old = (" " .. what):match(" " .. it[1] .. ":(%d+)")
		if old then what = (" " .. what):gsub(" " .. it[1] .. ":%d+", (" %d:%d"):format(it[1], tonumber(old) + it[2]), 1):sub(2)
		else what = ("%s%s%d:%d"):format(what, what == "" and "" or " ", it[1], it[2]) end
	end
	list[best] = ("%s,%s,%s,%s,%d,%d,%s"):format(x, y, face, kind or "w", n + 1, stamp, what)
	for m, l in pairs(t.at) do if #l == 0 then t.at[m] = nil end end      -- (a zone whose last spot was let go)
end
function F.spots(map)
	local out = {}
	for _, s in ipairs(map and F.store().at[map] or out) do
		local x, y, face, kind, n, last, what = strsplit(",", s)
		local e = { x = (tonumber(x) or 0) / 10, y = (tonumber(y) or 0) / 10, face = tonumber(face), kind = kind, n = tonumber(n) or 0, last = tonumber(last) or 0, items = {} }
		for id, k in (what or ""):gmatch("(%d+):(%d+)") do e.items[#e.items + 1] = { tonumber(id), tonumber(k) } end
		out[#out + 1] = e
	end
	table.sort(out, function(a, b) return a.last > b.last end)
	return out
end
function F.maps()
	local out = {}
	for map, list in pairs(F.store().at) do
		local n = 0
		for i = 1, #list do n = n + (tonumber(list[i]:match("^[^,]*,[^,]*,[^,]*,[^,]*,(%d+)")) or 0) end
		if n > 0 then out[map] = n end
	end
	return out
end

-- ---------------------------------------------------------------- trips
-- One runs from the first cast until F.REST after the last. No clock watches it: it is closed when somebody asks, or by the next cast.
local function told() tell("trip") end
local function settle()
	local t = F.store()
	local p = t.trip
	if not p or now() - p.last <= F.REST then return p end
	t.trip = nil
	if (tonumber(p.n) or 0) > 0 then                   -- (one that caught nothing leaves no line)
		local copper, best, most, bestN = 0, nil, -1, 0
		local W = F.j and F.j.know                      -- the journal knows a usual price where the auction house has none
		local worth = W and (F.factsLoaded or rawget(W, "worth") or F.loadFacts()) and W.worth or NR.farm and NR.farm.worth
		for id, n in pairs(p.items) do
			local c = (worth and worth(id) or 0) * n
			copper = copper + c
			if c > most or (c == most and n > bestN) then best, most, bestN = id, c, n end
		end
		local list, skill0 = t.trips, tonumber(p.skill0) or 0
		list[#list + 1] = ("%d,%d,%d,%d,%d,%s,%d,%d,%s,%d"):format(p.t0, p.last - p.t0, p.casts or 0, p.n, floor(copper), p.map or "", skill0, F.skill() or skill0, best or "", bestN)
		while #list > F.TRIPS do table.remove(list, 1) end
	end
	later(0, told)                                     -- (after whoever asked is done)
end
function F.trip() return settle() end
function F.trips()
	settle()
	local out, list = {}, F.store().trips
	for i = #list, 1, -1 do
		local t0, secs, casts, n, copper, map, s0, s1, best, bestN = strsplit(",", list[i])
		out[#out + 1] = { t0 = tonumber(t0), secs = tonumber(secs), casts = tonumber(casts), n = tonumber(n), copper = tonumber(copper), map = tonumber(map),
			skill0 = tonumber(s0), skill1 = tonumber(s1), best = tonumber(best), bestN = tonumber(bestN) }
	end
	return out
end
function F.recent(k)
	local out, list = {}, F.store().log
	for i = #list, math.max(1, #list - (k or F.LOG) + 1), -1 do
		local t, id, n, map, x, y = strsplit(",", list[i])
		x, y = tonumber(x), tonumber(y)
		out[#out + 1] = { t = tonumber(t), id = tonumber(id), n = tonumber(n), map = tonumber(map), x = x and x / 10, y = y and y / 10 }
	end
	return out
end

-- ---------------------------------------------------------------- notes
function F.notes() return F.store().notes end
local function clean(text)
	text = type(text) == "string" and text:match("^%s*(.-)%s*$") or ""
	return text ~= "" and text or nil
end
function F.addNote(text, map, x, y)
	local list = F.notes()
	text = clean(text)
	if not text then return nil end
	list[#list + 1] = { t = now(), text = text, map = map, x = x, y = y }
	while #list > F.NOTES do table.remove(list, 1) end
	tell("note")
	return #list
end
function F.setNote(i, text)
	local n = F.notes()[i]
	text = clean(text)
	if not (n and text) then return false end
	n.text = text
	tell("note")
	return true
end
function F.dropNote(i)
	if not F.notes()[i] then return false end
	table.remove(F.notes(), i)
	tell("note")
	return true
end

-- ---------------------------------------------------------------- the line
local ear = CreateFrame("Frame")
F.ear = ear
local from, till                                       -- the line that is out, or nil
local ended, known, kind = -1e9, nil, nil              -- when the last one came in; your skill at the cast; what a tooltip named
local map, x, y, face                                  -- where that line was thrown
local got, lost, bobber = false, false, nil            -- this line's window is written; its fish got away; the bobber last read
function F.line()
	if from and clock() <= till + 1 then return from, till end
end
-- The name in the game's tooltip: read at the cast and at the catch, never hooked. "s" a school, "r" a wreck or debris.
local function named()
	if not (GameTooltip and GameTooltip.IsShown and GameTooltip:IsShown()) then return nil end
	local fs = GameTooltipTextLeft1
	local s = fs and fs.GetText and fs:GetText()
	if type(s) ~= "string" or dark(s) then return nil end
	if s:find("School") or s:find("Swarm") then return "s" end
	if s:find("Wreckage") or s:find("Debris") then return "r" end
end
local function listenFor(on, ...)
	for i = 1, select("#", ...) do
		local e = select(i, ...)
		if not on then ear:UnregisterEvent(e)
		elseif e:find("^UNIT") and ear.RegisterUnitEvent then ear:RegisterUnitEvent(e, "player")
		else ear:RegisterEvent(e) end
	end
end
local function hush()                                  -- the line has been in for a while: back to hearing nothing
	if not from and clock() - ended >= F.LATE - 0.1 then listenFor(false, "UI_INFO_MESSAGE", "UI_ERROR_MESSAGE") end
end
local function out()
	local at, t = now(), nil
	settle()
	t = F.store()
	local s, e
	if UnitChannelInfo then _, _, _, s, e = UnitChannelInfo("player") end
	from, till = clock(), clock() + 30
	if type(s) == "number" and type(e) == "number" and not dark(s) and not dark(e) then from, till = s / 1000, e / 1000 end
	got, lost = false, false
	map, x, y, face = where()
	kind = named()
	known = F.skill()
	t.began = t.began or at
	t.casts = t.casts + 1
	local p = t.trip
	if not p then
		p = { t0 = at, casts = 0, n = 0, map = map, skill0 = known, items = {} }
		t.trip = p
		later(0, told)
	end
	p.last, p.casts = at, (p.casts or 0) + 1
	listenFor(true, "UNIT_SPELLCAST_CHANNEL_STOP", "UI_INFO_MESSAGE", "UI_ERROR_MESSAGE")
	tell("cast")
end
local function came()
	from, till, ended = nil, nil, clock()
	listenFor(false, "UNIT_SPELLCAST_CHANNEL_STOP")
	later(F.LATE, hush)
	tell("in")
end
local function word(text)
	if lost or type(text) ~= "string" or dark(text) then return end
	local what = text == ERR_FISH_ESCAPED and "away" or text == ERR_FISH_NOT_HOOKED and "early"
	if not what then return end
	lost = true
	local t = F.store()
	t[what] = t[what] + 1
	tell(what)
end
ear:SetScript("OnEvent", NR.timed(function(_, event, a, b, c)
	if event == "UNIT_SPELLCAST_CHANNEL_START" then
		if a == "player" and not dark(c) and SPELL[c] then out() end
	elseif event == "UNIT_SPELLCAST_CHANNEL_STOP" then
		if a == "player" and from and not dark(c) and SPELL[c] then came() end
	else word(b) end
end, "Fishing.lua"))
listenFor(true, "UNIT_SPELLCAST_CHANNEL_START")

-- ---------------------------------------------------------------- the catch
local function read()
	local things = {}
	for slot = 1, GetNumLootItems and GetNumLootItems() or 0 do
		local link = GetLootSlotLink and GetLootSlotLink(slot)
		local id = type(link) == "string" and not dark(link) and tonumber(link:match("item:(%d+)"))      -- (coins have no link)
		if id then
			local _, n
			if GetLootSlotInfo then _, _, n = GetLootSlotInfo(slot) end
			n = type(n) == "number" and not dark(n) and n > 0 and n or 1
			local had
			for _, it in ipairs(things) do if it[1] == id then had = it break end end
			if had then had[2] = had[2] + n else things[#things + 1] = { id, n } end
		end
	end
	return things
end
NR.on("LOOT_READY", function()
	if not (IsFishingLoot and IsFishingLoot()) then return end
	-- it can come twice for one window: a second one needs a new line, or another bobber (a cast nobody told us of)
	local ok, guid = pcall(GetLootSourceInfo, 1)
	if not ok or type(guid) ~= "string" or dark(guid) then guid = nil end
	if got and (not guid or guid == bobber) then return end
	local things = read()
	if #things == 0 then return end
	got, bobber = true, guid
	if not map then map, x, y, face = where() end
	local at, t = now(), F.store()
	local total = 0
	for _, it in ipairs(things) do
		total = total + it[2]
		tally(t, it[1], it[2], map, x, y, at)
		t.log[#t.log + 1] = ("%d,%d,%d,%s,%s,%s"):format(at, it[1], it[2], map or "", x or "", y or "")
	end
	while #t.log > F.LOG do table.remove(t.log, 1) end
	t.began, t.n = t.began or at, t.n + total
	if map and x then mark(t, map, x, y, face, named() or kind, things, at) end
	local p = t.trip
	if p then
		p.n, p.last = (p.n or 0) + total, at
		for _, it in ipairs(things) do p.items[it[1]] = (p.items[it[1]] or 0) + it[2] end
	end
	tell("catch", things)
end)
-- Told only while you fish: any other time the next cast looks at your skill afresh.
NR.on("SKILL_LINES_CHANGED", function()
	if not from and clock() - ended > 60 then return end
	local rank, was = F.skill(), known
	known = rank or known
	if rank and was and rank > was then tell("skill", rank, was) end
end)

-- ---------------------------------------------------------------- the journal itself, loaded when it is wanted
-- Three folders: NakisEmber_Fishing is the key, the ring and the little journal; NakisEmber_FishingFacts is what it knows,
-- in once you hold a pole, cast or ask; NakisEmber_FishingBook is the pages. The ring alone never loads the pages.
local tried = {}
local function fetch(folder, flag)
	if F[flag] then return true end
	if not tried[folder] then
		tried[folder] = true
		NR.fetch(folder, "EmbertraceFishingHost")
		if F[flag] then return true end
	end
	F.missing = folder
	return false
end
function F.load() return fetch("NakisEmber_Fishing", "loaded") end
function F.loadFacts() return F.load() and fetch("NakisEmber_FishingFacts", "factsLoaded") end
function F.loadPages() return F.loadFacts() and fetch("NakisEmber_FishingBook", "pagesLoaded") end
function F.why()
	local folder = F.missing or "NakisEmber_Fishing"
	return NR.gone(folder) or folder .. " didn't load. Put that folder in AddOns again, then start the game again."
end
local function wanted(pages)                           -- loaded, or said why not
	if pages and F.loadPages() or not pages and F.load() then return true end
	NR.say(F.why())
	return false
end
function F.open(chapter, page)
	if not wanted(true) then return false end
	F.j.book.open(chapter, page)
	return true
end
function F.toggle()
	local B = F.j and F.j.book
	if B and B.isOpen and B.isOpen() then B.close() return false end
	return F.open()
end
NakisRoad_FishingJournal = F.toggle                    -- (Bindings.xml)
-- The ring and the little journal look at their switch again: the switch moved, or everything was hidden or shown.
function F.apply()
	if not F.loaded then return end
	for _, k in ipairs({ "ring", "slip" }) do
		local part = F.j and F.j[k]
		if type(part) == "table" and part.apply then part.apply() end
	end
end
-- Schools and wreckage on the game's own maps (NakisEmber_FishingMap, loaded with the first of its two switches), and the
-- same two switches where the game keeps its own: the minimap's tracking menu and the world map's filters.
F.ON_MAPS = { { "mapSchools", "Fishing schools" }, { "mapWrecks", "Floating wreckage" } }
function F.marks()
	if (NR.opt("mapSchools") or NR.opt("mapWrecks")) and not fetch("NakisEmber_FishingMap", "mapLoaded") then return false end
	if F.map then F.map.apply() end
	return true
end
local function isOn(key) return NR.opt(key) and true or false end
local function flip(key)
	NR.setOpt(key, not NR.opt(key))
	if NR.opt(key) and not F.mapLoaded then NR.say(F.why()) end
end
function F.menu(_, root)
	if root.CreateDivider then root:CreateDivider() end
	root:CreateTitle("Embertrace")
	for _, m in ipairs(F.ON_MAPS) do root:CreateCheckbox(m[2], isOn, flip, m[1]) end
end
NR.on("PLAYER_LOGIN", function()
	local menu = rawget(_G, "Menu")
	if type(menu) == "table" and menu.ModifyMenu then
		for _, tag in ipairs({ "MENU_MINIMAP_TRACKING", "MENU_WORLD_MAP_TRACKING" }) do pcall(menu.ModifyMenu, tag, F.menu) end
	end
	later(3, F.marks)
end)
local function switch(key, on)
	if on == nil then on = not NR.opt(key) end
	on = on and true or false
	if on and not wanted() then return false end
	NR.setOpt(key, on)                                 -- (Settings.lua calls F.apply)
	return on
end
function F.ring(on) return switch("fishRing", on) end
function F.slip(on) return switch("fishSlip", on) end

-- What Key.lua borrows while a line is out, and what it sets them to. Your own values are written down at every
-- clean goodbye: a crash saves nothing, so a login that finds ours still standing has Key.lua put yours back. Only
-- the login looks: later on, a sound you turned down yourself is yours.
F.SOFT = { SoftTargetInteract = 3, SoftTargetInteractRangeIsHard = 0, SoftTargetInteractRange = 15 }
F.LOUD = { Sound_EnableSFX = 1, Sound_SFXVolume = 1, Sound_MusicVolume = 0, Sound_AmbienceVolume = 0, Sound_DialogVolume = 0 }
function F.home(want)                                  -- the sound is the whole computer's, the rest this character's
	if want == F.SOFT then F.store() return NakisRoadChar end
	return type(NakisRoadSettings) == "table" and NakisRoadSettings or {}
end
local function cvar(k) return GetCVar and GetCVar(k) end
function F.left(want)                                  -- true: every one reads ours, and your own note says otherwise
	local own, moved = F.home(want).fishOwn, false
	if type(own) ~= "table" then return false end
	for k, v in pairs(want) do
		local n = tonumber(cvar(k)) or -1
		if n ~= v and not (k == "SoftTargetInteractRange" and n > v) then return false end      -- (yours reached further: never touched)
		if own[k] and tonumber(own[k]) ~= n then moved = true end
	end
	return moved
end
NR.on("PLAYER_LOGIN", function()
	F.crashed = F.left(F.SOFT) or F.left(F.LOUD)
	F.lent = F.home(F.SOFT).fishLent or F.home(F.LOUD).fishLent
end)
NR.on("PLAYER_LOGOUT", function()
	local Y = F.j and F.j.key
	if Y and Y.giveBack then Y.giveBack() end
	for _, want in ipairs({ F.SOFT, F.LOUD }) do
		local home = F.home(want)
		if not (home.fishLent or F.crashed) then       -- (still ours: you left in a fight, or before a crash was mended)
			home.fishOwn = {}
			for k in pairs(want) do home.fishOwn[k] = cvar(k) end
		end
	end
end)

-- Loaded a few seconds after the world is there, only for who uses it: the ring or the little journal is on, the
-- fishing button has a key or its macro, or something borrowed was never given back. Never in a fight.
function F.used()
	if NR.opt("fishRing") or NR.opt("fishSlip") or F.lent or F.crashed then return true end
	if GetBindingKey and GetBindingKey(F.BUTTON) then return true end
	local i = GetMacroIndexByName and GetMacroIndexByName(F.MACRO)
	return type(i) == "number" and i > 0
end
local due, waits = false, false
local function look()
	due = false
	if F.loaded or tried.NakisEmber_Fishing or not F.used() then return end
	waits = InCombatLockdown() and true or false
	if not waits then F.load() end
end
local function soon()
	if due or F.loaded or tried.NakisEmber_Fishing then return end
	due = true
	later(4, look)
end
NR.on("PLAYER_ENTERING_WORLD", soon)
NR.on("UPDATE_BINDINGS", soon)                         -- a key given just now
NR.on("PLAYER_REGEN_ENABLED", function() if waits then waits = false soon() end end)

-- ---------------------------------------------------------------- a page of the road book, and typed
-- The journal is the book's Fishing page: its leather and its turning leaves lie where any other page would.
-- Its pages are loaded the first time that page is shown.
local page = { label = "Fishing", title = "Fishing", glyph = "boat", still = true }
function page.build(p)
	if F.loadPages() then return F.j.book.build(p, page) end
	p.note:SetWordWrap(true)
	p.note:SetText(F.why())
end
function page.opened(p) if F.pagesLoaded then F.j.book.shown(p) end end
function page.layout(p, w, h) if F.pagesLoaded then F.j.book.lay(p, w, h) end end
if NR.book and NR.book.add then NR.book.add("fishing", page) end
local older = SlashCmdList.NAKISROAD
SlashCmdList.NAKISROAD = function(msg)
	local cmd = ((msg or ""):match("^%s*(%S*)") or ""):lower()
	if cmd == "fish" or cmd == "fishing" then F.open()
	elseif cmd == "ring" then
		if F.ring() then NR.say("The fishing ring is on your screen. /ember ring puts it away.")
		elseif F.loaded then NR.say("The fishing ring is put away. /ember ring brings it back.") end
	elseif older then older(msg) end
end
