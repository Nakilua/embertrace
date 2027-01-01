-- Embertrace: embers. A small, soft reward for simply playing.
--
--   Your fire   the first thing you earn each day you play feeds it one stage: Coal, Warm,
--               Glowing, Catching, Burning, Bright, then Blazing, where it stays. Days need not
--               be in a row; a day away just waits. Nothing cools, nothing resets.
--   Embers      one for a day played (three on every seventh), one for a level, one for each of
--               three small weekly things done. They are kept for every character on the account.
--   The shelf   looks of seven kinds: the arrow, the card's corners, a pet asleep on the card, the trail
--               down it, what lifts off the arrow as you arrive, the fire's own colour, and titles. Ten
--               embers each, you pick which, yours for good; a few titles are earned by what you do
--               instead. Looks only: nothing here makes you faster or stronger.
--
-- The rules (the Hinomichi Code): diamond is the road, an ember is a reward; never a chore,
-- nothing expires, no dailies; Quiet keeps it silent. Nothing here runs per frame: it listens
-- for events the game sends anyway, and the page draws only while it is open.

local _, NR = ...
if NR.twin then return end
local K = NR.kit
local E = {}
NR.embers = E

E.COST = 10            -- embers for one look
E.DAY, E.SEVENTH, E.LEVEL, E.SMALL = 1, 3, 1, 1
E.STAGES = { "Coal", "Warm", "Glowing", "Catching", "Burning", "Bright", "Blazing" }

-- ---------------------------------------------------------------- the shelf
-- Each look is real: it changes one thing you see, and only that.
--   arrow   the dart, and the arrow's two colours: far off, and close in (green on the spot stays green)
--   card    what sits on two of the card's corners, and the light of its rim
--   pet     who sleeps on the card's top right corner: its colour, and how far it lies in over the card (NakisEmber_Pets)
--   trail   the line's colour, and what grows along it (D.garland), with its tint on a pale theme
--           (+: it is all one piece, from its head to its tail; ~: lanterns float up beside it)
--   arrive  what lifts off the arrow as you arrive, and for how long (seconds)
--   fire    the colour of your fire, and of the Embertrace ember
--   title   a title after your name, at the foot of the road book
-- Kept as plain words and read one line at a time: only the few you wear are ever made here. In each kind they go
-- by their sets, always in this order: ember, frost, night, wild, blossom, lantern, dragon. A look's key is its own
-- in the whole list, for that is how it is kept. What is said about them is the page's (Rewards.lua).
E.KINDS = { "arrow", "card", "pet", "trail", "arrive", "fire", "title" }
E.DATA = [[

arrow cinder a86b57 ff801f
arrow frost c7d6e6 73ccff
arrow dusk a89ecc bd85ff
arrow feather b8ad9c f2c785
arrow petal d6b3bf ff8cb8
arrow lantern b89e78 ffbd47
arrow dragon b87866 ff6640
card coal ff5724
card hoar 85d1ff
card moon 9ec7ff
card ivy 8cd175
card bloom ff9ec2
card brass f5d680
card hoard ff7338
pet chick ff9438 91
pet fox 94ccff 79
pet cat a8a3ff 84
pet owlet c9c26b 87
pet bunny ffa8c9 86
pet panda ff8a45 78
pet leaf 5fcf98 78
trail spark ffbd66
trail rime 9ed6ff c6d6ef
trail stars b8a6ff a79be0
trail moss 8fd680
trail petals ff9ebd ffc9da
trail lamps ffad47 ~
trail scales 80dbb3 f4dfe2 +
arrive works 1.8
arrive snow 1.75
arrive comets 1.8
arrive flies 1.85
arrive bower 1.85
arrive skylamps 1.95
arrive drake 1.85
fire ghost dbebff
fire ice 4099ff
fire violet 9e5cff
fire fey 6bdb80
fire rose ff6bad
fire sun ffb833
fire heart f53826
title kindled the Kindled
title steady the Steady
title wayfarer the Wayfarer
title dragonheart the Dragonhearted
title far the Far-Travelled
title world the Worldwalker
title ever the Ever-Burning
]]
-- Titles no ember buys: what they ask for, and how much of it.
E.DEEDS = { far = { "stamps", 10 }, world = { "stamps", 25 }, ever = { "days", 30 } }
-- The titles that come with a gift, so that you can read a friend's. Knowing the words gives nobody the title.
E.HEARD = { firstlight = "the First Light", flamekeeper = "Keeper of the Flame" }
-- What a title key a friend's copy sent means here, or nil: only words this copy knows are ever shown.
function E.titleOf(key)
	if type(key) ~= "string" or not key:match("^%l+$") then return nil end
	local l = E.BY[key]
	return l and l.kind == "title" and l.name or E.HEARD[key]
end
local function ink(h)
	h = tonumber(h, 16)
	return { math.floor(h / 65536) / 255, math.floor(h / 256) % 256 / 255, h % 256 / 255 }
end
E.BY = setmetatable({}, { __index = function(t, key)
	local kind, rest = E.DATA:match("\n(%l+) " .. tostring(key) .. " ([^\n]+)")
	if not kind then return nil end
	local l = { key = key, kind = kind }
	if kind == "arrow" then
		local far, near = rest:match("(%x+) (%x+)")
		l.far, l.near = ink(far), ink(near)
	elseif kind == "arrive" then l.secs = tonumber(rest)
	elseif kind == "title" then l.name = rest
	else
		l.c = ink(rest:sub(1, 6))
		local pale = rest:match(" (%x%x%x%x%x%x)%f[^%x]")
		l.whole, l.float, l.pale = rest:sub(-1) == "+" or nil, rest:sub(-1) == "~" or nil, pale and ink(pale) or nil
		if kind == "pet" then l.n, l.at = tonumber(rest:match("%d+$")), select(2, E.DATA:match("^(.-)\npet " .. key .. " "):gsub("\npet ", "")) + 1 end          -- (its place on the sheet of stills)
	end
	rawset(t, key, l)
	return l
end })

-- ---------------------------------------------------------------- gifts
-- An addon of its own can bring looks for whoever has its folder:
--   NakisRoad_RegisterGift({ key = "mine", looks = { ... }, have = { "moon" }, embers = 50, wear = { "mine" }, skin = "mine", thanks = { ... } })
-- looks: as E.BY holds them: key, kind ("arrow", "card", "pet", "fire" or "title"), name, tip; far and near, or c (a fire's may hold
--        `heart`, its hot core, and `mark`, its own small ember: K.stamp); and `art`, its picture's
--        path (a title's is the line under your name; a pet's is its breath, with <art>-still beside it, and `n`: NakisEmber_Pets). dress(frame, NR, z, new) and undress(frame) may add what moves: on the
--        frame over your card (z: one unit of the card), or on the arrow's (z: one unit of its drawing). See K.alive.
-- have: looks of ours that come with it, yours as long as its folder is there and after.
-- embers, wear, skin, thanks: once, the first time; NakisRoadSettings.gifts[key] remembers that, through every update
--        ("next": its note is still to come; true from the moment it is on your screen).
-- coat: its own pictures of the fishing otter, the path both begin with (NakisEmber_Fishing Otter.lua).
-- hearth: who lies by the big fire on the Rewards page: build(page, pic, NR) returns it (NakisEmber_Pages Rewards.lua).
-- thanks: { title, body, hint }: a note after the welcome (P.thanks). E.gifts[key] holds the gift itself.
E.GIFTS, E.gifts = {}, {}
function NakisRoad_RegisterGift(g)
	if type(g) ~= "table" or type(g.key) ~= "string" or E.gifts[g.key] then return end
	E.gifts[g.key] = g
	for _, l in ipairs(g.looks or {}) do
		if not E.BY[l.key] then          -- (two gifts may bring the same title: it stands on the shelf once)
			l.gift = true
			E.BY[l.key], E.GIFTS[#E.GIFTS + 1] = l, l
		end
	end
	NR.otterCoat, E.hearth = g.coat or NR.otterCoat, g.hearth or E.hearth
	NR.on("PLAYER_LOGIN", function()
		local s = E.store()
		for _, l in ipairs(g.looks or {}) do
			s.owned[l.key] = true
			for kind, key in pairs(s.wear) do          -- (worn as what it was in an older copy of the gift: it stays worn)
				if key == l.key and kind ~= l.kind and E.BY[key] == l then
					s.wear[kind], s.wear[l.kind] = nil, s.wear[l.kind] or key
					NR.restyle()
					break
				end
			end
		end
		for _, key in ipairs(g.have or {}) do s.owned[key] = true end
		if type(NakisRoadSettings.gifts) ~= "table" then NakisRoadSettings.gifts = {} end
		-- ("new", until 0.50.409: the note came back after every fight and login until its button was pressed. It was seen.)
		if NakisRoadSettings.gifts[g.key] == "new" then NakisRoadSettings.gifts[g.key] = true end
		if NakisRoadSettings.gifts[g.key] then return end
		NakisRoadSettings.gifts[g.key] = true
		s.have, s.total = s.have + (g.embers or 0), s.total + (g.embers or 0)
		for _, key in ipairs(g.wear or {}) do s.wear[E.BY[key].kind] = key end
		if g.thanks then NakisRoadSettings.gifts[g.key] = "next" end          -- (its note is still to come)
		if g.skin then NR.setSkin(g.skin) else NR.restyle() end
	end)
end
-- Puts a look's moving parts on its frame, and takes the last one's off.
function E.dress(frame, look, z)
	local was = rawget(frame, "wornLook")
	rawset(frame, "wornLook", look or false)
	if was and was ~= look and was.undress then was.undress(frame) end
	if look and look.dress then look.dress(frame, NR, z, was ~= look) end
end

-- A card look that moves can be missing after a loading screen until it is taken off and put on (the baby dragon,
-- Dec 31). So once the world is up, it is taken off and put on for you.
E.AGAIN = 2          -- seconds after a loading screen
NR.on("PLAYER_ENTERING_WORLD", function()
	C_Timer.After(E.AGAIN, function()
		local look, pet = E.worn("card"), E.worn("pet")
		if not (look and look.dress or pet) then return end
		local over = NakisRoadWindow and rawget(NakisRoadWindow, "emberOver")
		if over then E.dress(over, nil) E.pet(over, NakisRoadWindow, nil) end
		NR.restyle()
	end)
end)

-- ---------------------------------------------------------------- small things
-- Three at a time, from what you already do. Each one done gives an ember; next week brings a
-- fresh one in its place. One not done just carries on: there is no deadline.
E.SMALLS = {
	quests = { need = 20, say = "Hand in %d quests" },
	steps = { need = 30, say = "Finish %d route steps" },
	places = { need = 5, say = "Visit %d places" },
	skill = { need = 10, say = "Raise your skills by %d" },
}
E.SMALL_ORDER = { "quests", "steps", "places", "skill" }

-- ---------------------------------------------------------------- the ledger
-- Kept for the whole account: an alt starts with your fire as it is.
local function store()
	NakisRoadSettings = NakisRoadSettings or {}
	local s = NakisRoadSettings.embers
	if type(s) ~= "table" then
		s = { have = 0, total = 0, days = 0, owned = {}, wear = {} }
		NakisRoadSettings.embers = s
	end
	s.have, s.total, s.days = tonumber(s.have) or 0, tonumber(s.total) or 0, tonumber(s.days) or 0
	s.owned = type(s.owned) == "table" and s.owned or {}
	s.wear = type(s.wear) == "table" and s.wear or {}
	return s
end
E.store = store

-- Today, as a whole number of days, by your own clock (a new day starts at your midnight).
local dayAt, dayIs
function E.day()
	local t = time and time() or 0
	if dayIs and dayAt and t >= dayAt and t - dayAt < 60 then return dayIs end     -- asked on every bit of experience: worked out once a minute
	dayAt = t
	local d = date and date("*t", t)
	if type(d) == "table" and time then
		dayIs = math.floor(time({ year = d.year, month = d.month, day = d.day, hour = 12 }) / 86400)
		return dayIs
	end
	dayIs = math.floor(t / 86400)
	return dayIs
end
-- The week a day falls in, Monday to Sunday (day 0 was a Thursday).
function E.week(day) return math.floor(((day or E.day()) + 3) / 7) end

-- How far the fire has grown: 0 before your first day, then 1 to 7, and it stays at 7.
function E.stage() return math.min(7, store().days) end
function E.stageName(n) n = n or E.stage() return E.STAGES[math.max(1, n)] end

local listeners = {}
function E.onChange(fn) listeners[#listeners + 1] = fn end
local function changed(why, gain)
	for i = 1, #listeners do listeners[i](why, gain) end
	if NR.book and NR.book.isOpen and NR.book.isOpen("embers") then NR.book.redraw() end
end

local function give(n, why)
	local s = store()
	s.have, s.total = s.have + n, s.total + n
	changed(why, n)
end
E.give = give

-- The first thing you earn on a day you play feeds the fire (a quest, some experience, a level).
-- What the game says while you log in is not counted: only what you do once you are in.
local ready = false
function E.settle(on) ready = on end
function E.played()
	if not ready then return false end
	local s, today = store(), E.day()
	if s.day and today <= s.day then return false end        -- once a day; a clock turned back earns nothing
	s.day = today
	s.days = s.days + 1
	local n = (s.days % 7 == 0) and E.SEVENTH or E.DAY
	give(n, "day")
	E.kindled(s.days, n)
	E.earn(false, (s.days == 1 and E.FIRST_SECS or E.NOTE_SECS) + 1)          -- (after the note about the day itself)
	return true
end

-- ---------------------------------------------------------------- the small things, kept
local counters = {}      -- what each kind reads now, for kinds counted against where they started

-- All your skills added up, or nil while the game has none to show. Its list leaves out what is under a heading you
-- folded in, so each skill keeps the rank it last had, and one that turns up later brings nothing with it: unfolding
-- a heading is not raising a skill. A craft's own parts (they have a parent) and the class's (7) are left alone.
local CLASS = 7
local ranks, late = {}, 0
local function skillSum()
	local K = C_SkillInfo
	if not (K and K.GetNumSkillLines and K.GetSkillLineInfo) then return nil end
	local first = next(ranks) == nil
	for i = 1, K.GetNumSkillLines() or 0 do
		local s = K.GetSkillLineInfo(i)
		if s and not s.isHeader and (s.maxRank or 0) > 1 and (s.parentSkillLineID or 0) == 0 and s.skillLineCategoryID ~= CLASS and s.skillID then
			local rank = s.rank or 0
			if not (first or ranks[s.skillID]) then late = late + rank end
			ranks[s.skillID] = rank
		end
	end
	if next(ranks) == nil then return nil end
	local sum = -late
	for _, rank in pairs(ranks) do sum = sum + rank end
	return sum
end
counters.skill = skillSum

-- Fills the three slots: a slot done in an earlier week gets a fresh thing, an empty slot gets one.
function E.smalls()
	local s = store()
	s.goals = type(s.goals) == "table" and s.goals or {}
	local week = E.week()
	local used, stale = {}, {}
	for i = 1, 3 do
		local g = s.goals[i]
		if type(g) == "table" and E.SMALLS[g.k] and not (g.done and g.week ~= week) and not (NR.atSixty and g.k == "steps" and not g.done) then
			used[g.k] = true
		else
			if type(g) == "table" and g.k then stale[g.k] = true end
			s.goals[i] = nil
		end
	end
	for i = 1, 3 do
		if not s.goals[i] then
			local pick
			for _, k in ipairs(E.SMALL_ORDER) do          -- a different thing from the one just finished, when there is one
				if not used[k] and not stale[k] and not (NR.atSixty and k == "steps") then pick = k break end
			end
			if not pick then
				for _, k in ipairs(E.SMALL_ORDER) do if not used[k] and not (NR.atSixty and k == "steps") then pick = k break end end
			end
			if pick then
				used[pick] = true
				s.goals[i] = E.take(pick)
			end
		end
	end
	return s.goals
end

function E.fresh(k)
	local g = { k = k, got = 0, week = E.week() }
	if counters[k] then g.from = counters[k]() end
	if k == "places" then g.seen = {} end
	return g
end

-- A thing counted against where it started (skills) starts again from what this character reads
-- now, less what it has already counted: the ledger is shared, the skills are each character's own.
function E.rebase(g)
	local f = g and not g.done and counters[g.k]
	local now = f and f()
	if now then g.from = now - (g.got or 0) end
end

-- A small thing set aside by a swap waits with its count; picking it again takes it back up.
function E.take(k)
	local s = store()
	s.parked = type(s.parked) == "table" and s.parked or {}
	local g = s.parked[k]
	s.parked[k] = nil
	if type(g) ~= "table" or g.done or g.k ~= k then return E.fresh(k) end
	E.rebase(g)
	return g
end

-- Swaps a small thing you don't fancy for the one not showing. It keeps its count while it waits.
function E.swap(i)
	local goals = E.smalls()
	local g = goals[i]
	if not g or g.done then return false end
	local showing = {}
	for _, o in ipairs(goals) do showing[o.k] = true end
	for _, k in ipairs(E.SMALL_ORDER) do
		if not showing[k] then
			local s = store()
			s.parked = type(s.parked) == "table" and s.parked or {}
			s.parked[g.k] = g
			goals[i] = E.take(k)
			changed("swap")
			return true
		end
	end
	return false
end

-- How far along a small thing is: got, need.
function E.progress(g)
	local need = E.SMALLS[g.k].need
	if g.done then return need, need end
	return math.min(need, g.got or 0), need
end

local function bump(k, by, place)
	local s = store()
	if not s.goals then E.smalls() end
	for _, g in ipairs(s.goals) do
		if g.k == k and not g.done then
			if k == "places" then
				if place and place ~= "" and not g.seen[place] then
					g.seen[place] = true
					g.got = (g.got or 0) + 1
				else
					return
				end
			elseif by then
				g.got = (g.got or 0) + by
			end
			if g.got >= E.SMALLS[k].need then
				g.done, g.week, g.seen = true, E.week(), nil
				give(E.SMALL, "small")
			elseif NR.book and NR.book.isOpen and NR.book.isOpen("embers") then
				NR.book.redraw()
			end
		end
	end
end
E.bump = bump

-- ---------------------------------------------------------------- the shelf, kept
function E.owns(key) return store().owned[key] and true or false end
function E.worn(kind)          -- (a look worn as another kind is a damaged save: none)
	local k = store().wear[kind]
	local l = k and E.BY[k]
	return l and l.kind == kind and l or nil
end

-- Kindles a look for ten embers. You choose which; you never lose it.
function E.kindle(key)
	local look, s = E.BY[key], store()
	if not look or s.owned[key] or E.DEEDS[key] then return false end
	if s.have < E.COST then return false end
	s.have = s.have - E.COST
	s.owned[key] = true
	E.wear(key)
	return true
end

local wornHooks = {}
function E.onWear(fn) wornHooks[#wornHooks + 1] = fn end

-- Wears a look you own, or takes it off again when it is already on.
function E.wear(key)
	local look, s = E.BY[key], store()
	if not look or not s.owned[key] then return false end
	if s.wear[look.kind] == key then s.wear[look.kind] = nil else s.wear[look.kind] = key end
	for i = 1, #wornHooks do wornHooks[i](look.kind) end
	changed("wear")
	return true
end

-- How far along a title is that is earned: have, need.
function E.deed(key)
	local d, n = E.DEEDS[key], 0
	if not d then return nil end
	if d[1] == "days" then n = store().days else for _ in pairs(E.stamps()) do n = n + 1 end end
	return math.min(n, d[2]), d[2]
end
-- Gives the titles whose deed is done. `hush`: say nothing of it (the page is open and shows it).
function E.earn(hush, wait)
	local owned = store().owned
	for key in pairs(E.DEEDS) do
		if not owned[key] then
			local n, need = E.deed(key)
			if n >= need then
				owned[key] = true
				local function say() if NR.pull and NR.pull.slip then NR.pull.slip("A title earned", E.BY[key].name, "find it on the Rewards page, under Looks", E.NOTE_SECS) end end
				if not hush and not NR.opt("quiet") then if wait then C_Timer.After(wait, say) else say() end end
			end
		end
	end
end

-- The colour a worn look gives one thing, or `default` when none is worn.
function E.tint(kind, default)
	local l = E.worn(kind)
	return l and l.c or default
end

-- The arrow's pair, when a dart is worn: far, near.
function E.dart()
	local l = E.worn("arrow")
	if l then return l.far, l.near end
end

-- "Ashwen the Kindled", when a title is worn.
function E.title()
	local l = E.worn("title")
	if not l then return nil end
	local name = UnitName and UnitName("player") or nil
	return name and (name .. " " .. l.name) or l.name
end

-- ---------------------------------------------------------------- kindled today
-- A short note above the card, the way the road's other notes come (Pull.lua): said once a day,
-- gone by itself. "Notes along the way" and Quiet both keep it away.
E.NOTE_SECS = 6
E.FIRST_SECS = 10      -- the very first one says what an ember is: longer to read
function E.kindled(days, n)
	if not (NR.pull and NR.pull.slip) then return end
	if days == 1 then return NR.pull.slip("Your first ember", "Embers are little rewards you earn just by playing. Spend them on new looks, on the Rewards page in the book.", nil, E.FIRST_SECS) end
	local stage = math.min(7, days)
	local body
	if days == 7 then body = "Blazing now. It stays that way."
	elseif days % 7 == 0 then body = "Seven more days played. Still Blazing."
	elseif days > 7 then body = "Still Blazing."
	else body = ("%s now. Day %d of 7."):format(E.STAGES[stage], days) end
	NR.pull.slip("Your fire", body, n == 1 and "+1 ember" or ("+" .. n .. " embers"), E.NOTE_SECS)
end

-- ---------------------------------------------------------------- listening
NR.on("PLAYER_XP_UPDATE", function() E.played() end)
NR.on("QUEST_TURNED_IN", function()
	E.played()
	bump("quests", 1)
	E.stampHere(1)
end)
NR.on("PLAYER_LEVEL_UP", function()
	E.played()
	give(E.LEVEL, "level")
end)
-- ---------------------------------------------------------------- travel stamps
-- One ink stamp for each zone this character has set foot in, with the level you first came and the
-- quests you have handed in there since. Looks only, never expires. The page is the pages' Stamps.lua.
E.SEALS = { { 10, "Bronze seal" }, { 25, "Silver seal" }, { 50, "Gold seal" } }
function E.stamps()
	NakisRoadChar = NakisRoadChar or {}
	NakisRoadChar.stamps = type(NakisRoadChar.stamps) == "table" and NakisRoadChar.stamps or {}
	return NakisRoadChar.stamps
end
-- The zone you stand in, by its English name in every language: the stamps are kept and drawn by it.
local function zoneHere()
	local map = not NR.english and NR.gathering and C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	while map and map > 0 do
		if map == 2521 then return "Zephras Isle" end          -- (nothing to gather there: not in that list)
		local name = NR.gathering.known(map)
		if name then return name end
		local info = C_Map.GetMapInfo and C_Map.GetMapInfo(map)          -- a cave or a town: the map it lies in
		map = info and info.parentMapID
	end
	return GetRealZoneText and GetRealZoneText() or ""
end
-- Stamps the zone you stand in, if it is new (never inside a dungeon). `quests` adds hand-ins.
function E.stampHere(quests, hush)
	if not ready then return end
	if IsInInstance and IsInInstance() then return end
	if UnitOnTaxi and UnitOnTaxi("player") then return end          -- flown over is not set foot in
	local zone = zoneHere()
	if zone == "" then return end
	local all = E.stamps()
	local s = all[zone]
	if not s then
		s = { l = UnitLevel and UnitLevel("player") or 1, t = time and time() or 0, q = 0 }
		all[zone] = s
		if not hush and NR.pull and NR.pull.slip then NR.pull.slip("A new stamp", zone, "first at level " .. s.l, E.NOTE_SECS) end
		E.earn(hush, E.NOTE_SECS + 1)
	end
	if quests then s.q = (s.q or 0) + quests end
	if NR.book and NR.book.isOpen and NR.book.isOpen("embers") then NR.book.redraw() end
end

local function place()
	if not ready then return end           -- where you log in is not somewhere you passed through
	local sub = GetSubZoneText and GetSubZoneText() or ""
	if sub == "" then sub = GetRealZoneText and GetRealZoneText() or "" end
	bump("places", nil, sub)
end
NR.on("ZONE_CHANGED", place)
NR.on("ZONE_CHANGED_NEW_AREA", function() place() E.stampHere() end)
-- a flight's zones came by in the air; the one you land in counts once you are down
NR.on("PLAYER_CONTROL_GAINED", function() C_Timer.After(1, function() E.stampHere() end) end)
NR.onBatch("skills", function()          -- (the crafts' own batch: a second name for the same event took it from them)
	if not ready then return end           -- what the game says while you log in is not you raising a skill
	local s = store()
	for _, g in ipairs(s.goals or {}) do
		if g.k == "skill" and not g.done then
			local now = skillSum()
			if now then
				if not g.from or now < g.from then g.from = now - (g.got or 0) end          -- a skill unlearned: what you had counted stays counted
				local gain = now - g.from
				if gain > (g.got or 0) then bump("skill", gain - (g.got or 0)) end
			end
		end
	end
end)
E.SETTLE = 10           -- seconds after login before anything counts
NR.on("PLAYER_LOGIN", function()
	store()
	E.smalls()
	C_Timer.After(E.SETTLE, function()
		for _, g in ipairs(store().goals or {}) do E.rebase(g) end
		E.settle(true)
		E.stampHere(nil, true)          -- (where you stand is somewhere you have been: no note for it)
	end)
	if NR.guide then        -- a step of the road done counts toward "Finish route steps" (Pull.lua counts them)
		local G, seen = NR.guide, nil
		G.follow(function()
			local n = NR.pull and NR.pull.sitting and NR.pull.sitting.steps
			if n then
				if seen and n > seen then bump("steps", n - seen) end
				seen = n
			end
		end)
	end
end)

local older = SlashCmdList.NAKISROAD
SlashCmdList.NAKISROAD = function(msg)
	local cmd = ((msg or ""):match("^%s*(%S*)") or ""):lower()
	if cmd == "embers" then
		if NR.book then NR.book.open("embers") end
	elseif older then older(msg) end
end

-- ---------------------------------------------------------------- what a worn look changes
-- A window's body (DuskKit's D.body) in a card look's colour: its fine rim, and a breath of that light behind it (more
-- of it round a bound or forged theme, whose own frame lies on the rim).
function E.rim(g, skin, c)
	local plain = skin.kind == "pln"
	if plain then g.rim:set(nil, c[1], c[2], c[3], 0.75) end
	g.shadow:set(nil, c[1] * 0.8, c[2] * 0.8, c[3] * 0.8, plain and 0.5 or 0.75)
end
-- What a card look sets on two corners of a card (Art/ember-card-<key>, 256 by 128: the top right piece, then the
-- bottom left one, each 64 by 64 of the card's units, 44 by 40 of them over the card). `over` is the frame that holds
-- them, `card` what they sit on, `z` one unit of it on the screen. `look` nil: none. A pet has the top right to itself.
function E.corners(over, card, look, z, pet)
	local two = rawget(over, "corners")
	if not two then
		if not look then return end
		two = { over:CreateTexture(nil, "OVERLAY", nil, 6), over:CreateTexture(nil, "OVERLAY", nil, 6) }
		rawset(over, "corners", two)
	end
	for i = 1, 2 do
		local t = two[i]
		t:SetShown(look and not (pet and i == 1) and true or false)
		if look then
			t:SetTexture(look.art or K.ART .. "ember-card-" .. look.key)
			t:SetTexCoord((i - 1) / 2, i / 2, 0, 1)
			t:SetSize(64 * z, 64 * z)
			t:ClearAllPoints()
			if i == 1 then t:SetPoint("TOPRIGHT", card, "TOPRIGHT", 20 * z, 24 * z) else t:SetPoint("BOTTOMLEFT", card, "BOTTOMLEFT", -20 * z, -24 * z) end
		end
	end
end
-- A pet on a card's corner (NakisEmber_Pets, loaded with the first one): true when it lies there. `held`: it holds still.
-- Without that folder the corner is as it was.
local asked
function E.pets()          -- are there any? Asks for their folder once
	if not (E.petOn or asked) then asked = true NR.fetch("NakisEmber_Pets") end
	return E.petOn ~= nil
end
function E.pet(over, card, pet, z, held)
	if not (pet and E.pets() or E.petOn) then return false end
	E.petOn(over, card, pet, z, held)
	return pet and true or false
end
-- The card itself in a worn card look: its corners, and its rim (a glass look's fine rim, or a framed look's line).
local function rimCard(skin)
	local win = NakisRoadWindow
	if not win then return end
	local look, pet = E.worn("card"), E.worn("pet")
	local c = look and look.c
	local over = rawget(win, "emberOver")
	if (look or pet) and not over then
		over = CreateFrame("Frame", nil, win)
		over:SetAllPoints()
		rawset(win, "emberOver", over)
	end
	if over then
		over:SetFrameLevel((win:GetFrameLevel() or 1) + 14)          -- over the card and its tabs; it feels no mouse
		local z = NR.window.unit and NR.window.unit() or 1
		E.corners(over, win, look, z, E.pet(over, win, pet, z))
		E.dress(over, look, z)
	end
	local g = rawget(win, "glass")
	if g and K.glassy(skin) then
		if c then E.rim(g, skin, c) end         -- K.glass laid the look's own just before
		return
	end
	local f = rawget(win, "thin")
	if c and f and skin.edge == "frame" then for i = 1, 4 do K.paint(f[i], c) end end
end

-- "Ashwen the Kindled", at the foot of the road book's rail, over the version.
local function bookTitle(skin)
	local book = NakisRoadBook
	if not book then return end
	local t = rawget(book, "emberTitle")
	if not t then
		t = K.text(book, "tiny")
		t:SetWordWrap(false)
		rawset(book, "emberTitle", t)
	end
	local text = E.title()
	t:SetText(text or "")
	local slim = NR.book.RAIL and NR.book.RAIL < NR.book.RAIL_FULL
	K.ink(t, slim and skin.dim or (skin.sub or skin.dim))        -- up by the cross it whispers
	-- on a slim rail there is no room under the icons: the title sits small at the top, left of the close cross
	t:ClearAllPoints()
	if slim then
		t:SetPoint("RIGHT", book.close or book, book.close and "LEFT" or "TOPRIGHT", -6, book.close and 0 or -18)
		t:SetJustifyH("RIGHT")
	else
		t:SetPoint("BOTTOMLEFT", 22, 35)
		t:SetPoint("RIGHT", book, "LEFT", (NR.book.RAIL or 150) - 12, 0)
		t:SetJustifyH("LEFT")
	end
	local B, headed = NR.book, false
	for _, key in ipairs({ "embers", "splits" }) do if B.isOpen(key) and B.pages[key].frame then headed = rawget(B.pages[key].frame, "pageWord") end end
	t:SetShown(text ~= nil and not headed and not (slim and (B.isOpen("embers") or B.isOpen("splits") or B.isOpen("journey") or B.isOpen("farm") or B.isOpen("guild"))))        -- (said at the head of the page; and beside a slim rail these five have their own words up there)
end
E.bookTitle = bookTitle

NR.onSkin(function(skin) rimCard(skin) bookTitle(skin) K.fire(E.tint("fire")) end)
do      -- the book is built the first time it opens, and its rail goes slim on a narrow book: set the title then too
	local B = NR.book
	local open, place = B.open, B.placeRail
	B.open = function(...) open(...) bookTitle(NR.skin()) end
	B.placeRail = function(...) place(...) bookTitle(NR.skin()) end
end
E.onWear(function(kind)
	if kind == "title" and NR.comms then NR.comms.hello() end          -- (in a group: your friends' copies hear of it)
	if kind == "arrow" and NR.arrow then
		if NR.arrow.style then NR.arrow.style() end
		if NR.arrow.recolour then NR.arrow.recolour() end
	elseif kind == "arrive" then          -- (the arrow asks as it next comes close)
	elseif kind == "fire" then K.fire(E.tint("fire"))
	elseif NR.restyle then
		NR.restyle()
	end
end)

-- The page itself (your fire, the fitting room, the stamps) is the pages' Rewards.lua and Stamps.lua, loaded as it
-- opens; its place on the rail is kept by Polish.lua.
