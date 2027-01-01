-- Embertrace: the road's quests on the world map and the minimap.
--   ! where a quest of the road waits to be picked up (and you may take it now)
--   ? where a finished quest is handed in
--   the game's own icon for what a quest's work is: a white sword to kill, a chest to
--     collect, a shield to escort, spectacles to use or reach
--   the game's own yellow (or blue, for repeatables) ! where a quest you could take now
--     is given, from the quest database; only quests open to you, never a crowd
-- Also, like a quest addon would:
--   every quest in your log the road doesn't walk: its hand-in or its work, where the game
--     says (or the quest database's taker), and
--   a pickup your pace leaves out, small and pale, so you can still choose it.
-- The step you are on sits a little larger. Hover a mark for what it is; click one and the
-- arrow takes you there (click it again, or the step's own mark, to go back to the road).
-- Every mark is the game's own art:
-- the quest ! and ?, the repeatable blue ones, and the game's kill / loot / event
-- icons for work. Each role tries its names in order and keeps the first this client has.
--
-- Cost: the list of marks is worked out only when the road changes. The world map places
-- them when it opens or turns a page; the minimap looks every fifth of a second for only
-- the marks near you (a fresh short list every two seconds), and not at all while hidden.

local _, NR = ...
if NR.twin then return end
local G = NR.guide
local K = NR.kit
local P = {}
NR.pins = P

-- One size table for every mark, world map and minimap.
-- The step you are on leads; the road's other marks, your
-- log's, the pace's leftovers and the quests you could take step down from it, so the eye
-- lands on what matters first. Sizes are on-screen units: world map pins keep them however
-- far you zoom.
-- Questie's way, small and the same: every mark one size, nothing huge and nothing
-- tiny. The step you are on is the same size too (it wore a bigger one and read as a second
-- size); it keeps its soft glow instead.
P.SIZE = {
	map  = { now = 14, road = 14, log = 14, pace = 14, give = 14, dot = 14 },
	mini = { now = 10, road = 10, log = 10, pace = 10, give = 10, dot = 10 },
}
-- Two sizes: Settings "world map
-- marks" (mapMarkScale, 0.8) for the big map, "minimap marks" (markScale, 1.1) for the small one
local function grow(small)
	if small == false then return NR.opt("mapMarkScale") or 1 end
	return NR.opt("markScale") or 1
end
P.grow = grow
P.HALO = 1.5                          -- the step you are on sits in a soft glow this much wider
P.BED, P.BED_ALPHA = 1.35, 0          -- the minimap marks' dark bed: how much wider than the mark, how dark
P.MINI_SOFT = 0.85                    -- quests you could take and the pace's leftovers, on the minimap
P.MERGE_N = 0.016                     -- marks closer than this share one spot (a share of the map's width)
P.MAX = 250                           -- never more marks than this for one road
P.MINI_MAX = 30                       -- nor more than this on the minimap at once
P.TICK, P.TICK_CITY = 0.2, 0.5        -- seconds between minimap looks (where you are, what's near)
P.TRUST_YARDS = 3                     -- the game's own position this close to the map's: marks follow it every frame
P.NEAR_EVERY = 2                      -- seconds between fresh short lists for the minimap

-- The game's own art, by role. Each role lists names in order: an atlas ("a:Name") or a
-- texture file ("f:path"); the first this client has wins, and it is looked up once.
local GOSSIP = "Interface\\GossipFrame\\"
local ICONS = {
	-- Embertrace's own small marks (Art/marks.tga, tools/make_marks.py): flat, outlined, one size.
	-- A small blue sword to fight, small cream marks for the rest.
	accept   = { "m:accept" },
	turnin   = { "m:turnin" },
	repeats  = { "m:repeats" },
	kill     = { "m:kill" },
	escort   = { "m:escort" },
	loot     = { "m:loot" },
	use      = { "m:use" },
	reach    = { "m:reach" },
	talk     = { "m:talk" },
}
local ROLE = { accept = "accept", turnin = "turnin", give = "accept", door = "reach", fight = "kill", stop = "reach" }
-- the tint each of Embertrace's own work marks wears (only where the game's icon is missing):
-- red to fight, blue to use, green to go
local TINT = { swords = { 0.95, 0.42, 0.32 }, hand = { 0.50, 0.78, 1 }, flag = { 0.60, 0.90, 0.50 },
	job = { 0.92, 0.88, 0.78 } }
-- what a quest's next objective is, as a role (the game's objective types)
local DO_ROLE = { monster = "kill", item = "loot", object = "use", event = "reach", reputation = "reach",
	progressbar = "reach", player = "kill" }
P.GIVER_MAX, P.GIVER_SIZE = 60, 14    -- most givers shown on one map, and their size

local function hasAtlas(name)
	local T = C_Texture
	if not (name and T and T.GetAtlasInfo) then return false end
	local ok, info = pcall(T.GetAtlasInfo, name)
	return ok and info ~= nil
end

local list, dirty = {}, true          -- { kind, q, i, pos, title, who, c, x, y, now }
P.list = list

-- ---------------------------------------------------------------- what to mark
local QL = NR.questLog
local function inLog(q)
	if QL.IsOnQuest then return QL.IsOnQuest(q) end
	return QL.GetLogIndexForQuestID and QL.GetLogIndexForQuestID(q) ~= nil or false
end
local function finished(q)
	if QL.IsComplete then return QL.IsComplete(q) end
	return IsQuestComplete and IsQuestComplete(q) or false
end

-- Holding Alt with the world map open clears our marks, dots and washes, so the bare map shows.
-- No switch, nothing on the minimap; letting go
-- brings everything back. The game's own key state, read when the marks are drawn.
function P.peeking()
	local W = rawget(_G, "WorldMapFrame")
	if not (IsAltKeyDown and IsAltKeyDown()) then return false end
	return W ~= nil and W.IsShown ~= nil and W:IsShown() and true or false
end

local OWN_KIND = { pickup = "accept", chain = "accept", work = "do", handin = "turnin" }      -- a dungeon step's kind, as a mark's
function P.gather()
	dirty = false
	for k = #list, 1, -1 do list[k] = nil end
	local route = G.route
	if not (route and NakisRoadChar) or NakisRoadChar.hidden or not NR.opt("mapIcons") then return list end
	local _, cur = G.current()
	local seen = {}
	-- a dungeon's tab is open: its own steps, numbered as its card counts them; the zone's stay as plain marks
	local own = NR.dungeon and NR.dungeon.marks and NR.dungeon.marks()
	for _, st in ipairs(own or {}) do
		local kind = OWN_KIND[st.kind] or st.fight and "fight" or st.kind
		if not (st.kind == "handin" and not st.ready) then
			if st.q then seen[st.q], seen[kind .. st.q] = true, true end
			P.add({ kind = kind, q = st.q, dg = st.n, rare = st.rare, pos = { st.pos[1], st.pos[2], st.pos[3] }, title = st.name, who = st.who, now = st.now })
		end
	end
	for i, s in ipairs(NR.atSixty and {} or route.steps) do      -- at 60 no route marks, only your log's
		if #list >= P.MAX then break end
		local q, kind = s.q, s.k
		if q and (ROLE[kind] or kind == "do") and (i == cur or G.todo(i)) then
			local want
			if kind == "accept" then want = not s.use and not inLog(q) and (i == cur or G.pickupReady(s))
			elseif kind == "turnin" then want = inLog(q) and finished(q) or G.inHand(q)
			else want = (inLog(q) or G.handOf(q)) and not finished(q) end
			local key = kind .. q
			if want then seen[q] = true end
			if want and not seen[key] then
				local pos = (i == cur or kind ~= "accept") and G.posOf(s) or s.pos
				if pos and pos[1] then
					seen[key] = true
					local title, who = NR.window.split(s)
					P.add({ kind = kind, q = q, i = i, pos = pos, title = title, who = who, now = i == cur and not own, zone = own and i == cur or nil, work = s.work })
				end
			end
		elseif q and kind == "accept" and not seen[q] and not inLog(q) and not NakisRoadChar.skipped[i]
			and not G.stepDone(s) and G.paceCut(q) and G.pickupReady(s) and not G.levelClosed(q) then
			-- left out by your pace (not a quest from another zone riding along: those wait for your log)
			local a = G.about(q)
			if a and (a.pace or 0) <= 3 and s.pos and s.pos[1] then
				seen[q] = true
				local title, who = NR.window.split(s)
				P.add({ kind = kind, q = q, i = i, pos = s.pos, title = title, who = who, extra = "pace" })
			end
		end
	end
	P.gatherLog(seen)
	return list
end

function P.add(e)
	if #list >= P.MAX then return end
	if NR.travel then e.c, e.x, e.y = NR.travel.world(e.pos[1], e.pos[2], e.pos[3]) end
	list[#list + 1] = e
end

-- Where a quest's work is, from the spawn data: the middle of the biggest cluster of its
-- first unfinished objective. -> { map, x, y }, or nil. `inside`: see S.workAt.
local function workSpot(q, inside)
	if not NR.spawnsFor then return nil end
	for idx, o in ipairs(QL.GetQuestObjectives and QL.GetQuestObjectives(q) or {}) do
		if not o.finished then
			if inside and inside[idx] then return inside[idx] end
			local best, on
			for _, s in ipairs(NR.spawnsFor(q, idx)) do
				for _, a in ipairs(s.areas or {}) do
					if not best or (a.n or 1) > (best.n or 1) then best, on = a, s.map end
				end
			end
			if best then return { on, math.floor(best.x * 10 + 0.5) / 10, math.floor(best.y * 10 + 0.5) / 10 } end
		end
	end
end
P.workSpot = workSpot

-- Is `pos` on one of the maps this quest's unfinished work is on? (true when nothing is known)
local function onWorkMap(q, pos)
	if not NR.spawnMaps then return true end
	local any = false
	for idx, o in ipairs(QL.GetQuestObjectives and QL.GetQuestObjectives(q) or {}) do
		if not o.finished then
			for _, m in ipairs(NR.spawnMaps(q, idx)) do
				any = true
				if m == pos[1] then return true end
			end
		end
	end
	return not any
end

-- Quests in your log that the road doesn't walk (picked up off the road, another zone's,
-- a pace's leftovers): the game's own spot for what's next, else the database's taker.
-- The game's spot is its next waypoint, and for a place on another map that is the way
-- there (a zone line), not the place: a hand-in then takes the database's taker (seen in
-- game), and work takes the middle of its biggest cluster, so no mark sits on a border.
-- Your class's quest entry for `q` (NR.side.classQuests: your class only, worked out once).
local function classEntry(q)
	local S = NR.side
	for _, c in ipairs(S and S.classQuests and S.classQuests() or {}) do
		if c.e.q == q then return c.e end
	end
end

function P.gatherLog(seen)
	if not (QL.GetNumQuestLogEntries and QL.GetInfo) then return end
	local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	for k = 1, QL.GetNumQuestLogEntries() or 0 do
		local info = QL.GetInfo(k)
		local q = info and not info.isHeader and not info.isHidden and info.questID
		if q and not seen[q] then
			seen[q] = true
			local done = finished(q)
			local pos = G.clientSpot and G.clientSpot(q, map, done)
			if done and NakisRoadQuestDB and NR.qdb then                 -- only when the db is loaded already
				local r = NR.qdb.get(q)
				local t = r and r.taker
				if t and t.pos and t.pos[1] and (not pos or pos[1] ~= t.pos[1]) then
					-- taken in more places than one: the one on the map the game names, or yours, first
					local best, want = { t.pos[1], t.pos[2], t.pos[3] }, pos and pos[1] or map
					for _, o in ipairs(best[1] ~= want and NR.qdb.also and NR.qdb.also(q, "t") or {}) do
						if o[4] == want then best = pos or { o[4], o[5], o[6] } break end
					end
					pos = best
				end
			elseif not done and (not pos or not onWorkMap(q, pos)) then
				-- the game had no spot for it: where its work is
				pos = workSpot(q) or pos
			end
			if done and not pos then
				-- a class quest off the road: its taker, from the class data that is loaded anyway
				local e = classEntry(q)
				if e and e.toAt then pos = { e.toAt[1], e.toAt[2], e.toAt[3] } end
			end
			if pos and pos[1] then
				P.add({ kind = done and "turnin" or "do", q = q, pos = pos, title = info.title or (QL.GetTitleForQuestID and QL.GetTitleForQuestID(q)),
				        extra = "log" })
			end
		end
	end
end

local function fresh()
	if dirty then P.gather() end
	return list
end

-- ---------------------------------------------------------------- one mark
-- The role for a "do" mark: what the quest's next unfinished objective asks for.
-- What kind of work each objective is, as the quest data tags it (kill,
-- collect, escort, use, go; trophies off mobs count as kill), as a role here.
local WORK_ROLE = { kill = "kill", collect = "loot", escort = "escort", use = "use", go = "reach" }
local function tagsOf(q)
	local k = NakisRoadSpawns and NakisRoadSpawns.k and NakisRoadSpawns.k[q]
	if type(k) ~= "string" then return nil end
	local out = {}
	for w in k:gmatch("[^;]+") do out[#out + 1] = w end
	return out
end
P.WORK_ROLE = WORK_ROLE

local function doRole(e)
	if e.pic then return e.pic end
	local role = WORK_ROLE[e.work or ""] or "reach"
	local objs = e.q and QL.GetQuestObjectives and QL.GetQuestObjectives(e.q)
	local tags = e.q and tagsOf(e.q)
	if e.work == "escort" then objs = nil end            -- an escort is an escort, whatever its counter says
	for n, o in ipairs(objs or {}) do
		if not o.finished then role = WORK_ROLE[tags and tags[n] or ""] or WORK_ROLE[e.work or ""] or DO_ROLE[o.type] or "reach" break end
	end
	e.pic = role
	return role
end
P.pictureFor = doRole              -- for the tests

local picked = {}
local function resolve(role)
	local got = picked[role]
	if got ~= nil then return got or nil end
	for _, name in ipairs(ICONS[role] or {}) do
		local kind, what = name:sub(1, 1), name:sub(3)
		if kind == "m" and K.MARK_COORD and K.MARK_COORD[what] then picked[role] = { mark = what } return picked[role] end
		if kind == "a" and hasAtlas(what) then picked[role] = { atlas = what } return picked[role] end
		if kind == "f" then picked[role] = { file = what } return picked[role] end
		if kind == "g" then picked[role] = { glyph = what } return picked[role] end
		-- "i:<fileID>": one of the game's own spell and item icons (the ones the macro picker
		-- shows), its square frame trimmed so only the picture is left
		if kind == "i" and tonumber(what) then picked[role] = { file = tonumber(what), icon = true } return picked[role] end
		if kind == "n" then picked[role] = { file = "Interface\\Icons\\" .. what, icon = true } return picked[role] end
	end
	picked[role] = false
end
P.resolve = resolve

-- The marks are painted like the game's own icons (tools/make_marks.py). Each work mark has
-- an accent (the blade, the bag, the lens...) in its role's colour, or in one colour you pick
-- (Advanced > Maps, "markColour"): every choice is its own pre-painted sheet. The "!" and "?"
-- are the same on all of them: a quest you can take stays gold.
P.MARK_PICKS = {
	{ "role", "By role" }, { "cream", "Cream", { 0.94, 0.88, 0.73 } }, { "gold", "Gold", { 0.94, 0.75, 0.27 } },
	{ "sky", "Sky", { 0.41, 0.66, 0.96 } }, { "green", "Green", { 0.38, 0.75, 0.43 } },
	{ "rose", "Rose", { 0.94, 0.47, 0.55 } }, { "white", "White", { 0.93, 0.94, 0.96 } },
}
local WORK = { kill = true, loot = true, use = true, reach = true, escort = true, talk = true }
local PICK = {}
for _, p in ipairs(P.MARK_PICKS) do PICK[p[1]] = true end
-- the sheet a mark is on: by role, or the picked colour's; the small one for the minimap
local function sheetFor(role, small)
	local pick = WORK[role] and NR.opt("markColour")
	local base = K.MARKS .. ((pick and pick ~= "role" and PICK[pick]) and ("-" .. pick) or "")
	return small and (base .. "-s") or base
end
P.sheetFor = sheetFor

-- Puts the game's own icon for `role` on a texture.
local function dress(t, role, small)
	local icon = resolve(role)
	if not icon then t:Hide() return end
	t:Show()
	local c = icon.glyph and TINT[icon.glyph]
	if c then t:SetVertexColor(c[1], c[2], c[3]) else t:SetVertexColor(1, 1, 1) end
	small = small and true or false
	local sheet = icon.mark and sheetFor(role, small)
	if t.role == role and t.pickedIcon == icon and t.pickedSheet == sheet then return end
	t.role, t.pickedIcon, t.pickedSheet = role, icon, sheet
	t.glyph = nil
	if icon.mark then
		local c = K.MARK_COORD[icon.mark]
		t:SetTexture(sheet)
		t:SetTexCoord(c[1], c[2], c[3], c[4])
	elseif icon.atlas then t:SetTexCoord(0, 1, 0, 1) t:SetAtlas(icon.atlas)
	elseif icon.glyph then K.setGlyph(t, icon.glyph)       -- our own light mark, never the game's heavy grey "?"
	elseif icon.icon then t:SetTexture(icon.file) t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	else t:SetTexture(icon.file) t:SetTexCoord(0, 1, 0, 1) end
end

-- Which size a mark takes: the step you are on, the road, your log, the pace's, a giver.
local function tier(e)
	if e.now then return "now" end
	if e.kind == "give" then return "give" end
	if e.extra == "pace" then return "pace" end
	if e.extra == "log" then return "log" end
	return "road"
end
P.tier = tier

-- the number on the step you are on: the same number the card says ("Step 12 of 80")
P.NUM_SIZE = { map = 11, mini = 11 }
P.NUM_AT = { "BOTTOM", "TOP", 0, 2 }     -- centred just above the mark: clear of the icon and of the marks beside it
function P.stepNumber()
	local W, route = NR.window, G.route
	if not (route and W and W.stepNow) then return nil end
	return W.stepNow(route)
end

local addNumber
-- The number on the step you are on. ONE rule, for every mark on every map: it sits on the mark of the
-- step the card is on (G.index), and says what the card says (W.stepNow). Marks are painted when the map
-- draws, so every change of step and every card draw runs P.syncNumbers over the marks that are alive:
-- the map can never keep an old number.
local numbered = setmetatable({}, { __mode = "k" })
function P.numberFor(e)
	if not e then return nil end
	if e.dg then return e.dg end                         -- a dungeon's guide: every stop wears its own number
	if NR.window and NR.window.dungeonStop then return nil end      -- its tab is open: the zone's number waits
	local i = e.i
	if i then
		if i ~= G.index then return nil end
	elseif not e.now then
		return nil
	end
	return P.stepNumber()
end

-- A pin the map hands out again may have been the current mark: whatever it becomes, its number goes.
function P.hideNumber(f)
	local num = rawget(f, "num")
	if num then num:Hide() end
	local bg = rawget(f, "numBg")
	if bg then bg:Hide() end
	numbered[f] = nil
end

function P.setNumber(f, e, small)
	local n = P.numberFor(e)
	if small and e and e.dg and not e.now then n = nil end      -- the minimap: only the one you are on
	numbered[f] = small and true or false
	if n and not rawget(f, "num") then addNumber(f) end
	local num = rawget(f, "num")
	if not num then return end
	if n then
		num:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", P.NUM_SIZE[small and "mini" or "map"], "OUTLINE")
		num:SetText(n)
		num:SetAlpha(e.dg and not e.now and 0.7 or 1)      -- the stops ahead in a dungeon's guide stand back a little
		num:Show()
	else num:Hide() end
	local bg = rawget(f, "numBg")
	if bg then bg:SetShown(n and true or false) end
end

function P.syncNumbers()
	for f, small in pairs(numbered) do
		local e = rawget(f, "e")
		if e then P.setNumber(f, e, small) end
	end
end

local function paint(f, e, small)
	local size = P.SIZE[small and "mini" or "map"][tier(e)] * grow(small and true or false)
	f:SetSize(size, size)
	local halo = rawget(f, "halo")
	if halo then
		halo:SetShown(e.now and true or false)
		if e.now then halo:SetSize(size * P.HALO, size * P.HALO) end
	end
	local role
	if e.kind == "do" then role = doRole(e)
	elseif e.kind == "give" and e.rep then role = "repeats"
	else role = ROLE[e.kind] end
	local bed = rawget(f, "bed")
	if bed then
		bed:SetShown(small and true or false)
		if small then bed:SetSize(size * P.BED, size * P.BED) end
	end
	dress(f.tex, role, small)
	local soft = e.extra == "pace" or e.kind == "give"
	f.tex:SetAlpha(soft and (small and P.MINI_SOFT or 0.8) or 1)
	P.setNumber(f, e, small)
	f.e = e
end

P.paintForTest = function(f, e, small) return paint(f, e, small) end

-- "Bring Sharptalon's Claw to Senani Thunderheart at Splintertree Post, Ashenvale." -> one
-- short line in the database's own words. The game's text codes are read ($N your name, $g his
-- or her, $B a line break), a bare counter ("0/10 Kobold slain") is left to the live objectives,
-- and a text too long to say whole is cut at a sentence end or not shown at all.
P.HOW_MAX = 140
function P.howTo(q)
	local D = q and NR.qdb
	local r = D and D.get and D.get(q)
	local t = r and type(r.text) == "string" and r.text
	if not t then return nil end
	local me = UnitName and UnitName("player") or "you"
	local female = UnitSex and UnitSex("player") == 3
	t = t:gsub("%$[Bb]", " "):gsub("%$[Nn]", me):gsub("%$[Cc]", (UnitClass and UnitClass("player")) or "")
		:gsub("%$[Rr]", (UnitRace and UnitRace("player")) or ""):gsub("%$[Gg]%s*([^:;]*):([^;]*);", function(m, f) return female and f or m end)
		:gsub("%$%a", ""):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
	if t == "" or t:match("^%d+%s*/%s*%d+") then return nil end
	if #t > P.HOW_MAX then
		t = t:sub(1, P.HOW_MAX):match("^(.*[%.!?])%s")
		if not t or #t < 20 then return nil end
	end
	return t
end

-- "the Temple of Atal'Hakkar": the dungeon this pickup's giver stands in, its mark being only at the door
-- (a hand-in's taker is somebody else, so nothing is said there)
local function insideOf(e)
	if e.kind ~= "give" and e.kind ~= "accept" then return nil end
	local name = e.inside or e.q and NR.qdb and NR.qdb.inside and NR.qdb.inside(e.q)
	return name and (name:gsub("^The ", "the ")) or nil
end

-- What a mark's box says, written with a box's pen (Tips.lua).
function P.markLines(b, e, more)
	b.title(e.title or "Quest")
	local what = (e.kind == "accept" or e.kind == "give") and "Pick up" or e.kind == "turnin" and "Hand in" or e.kind == "door" and "The way in" or e.kind == "fight" and "Fight" or e.kind == "stop" and "On the way" or "Still to do"
	b.line(e.who and (what .. ": " .. e.who) or what)
	if e.dg and not e.now then b.line(("Step %d of this dungeon's guide"):format(e.dg), "quiet") end
	if e.rare then b.line("A rare, may not be up", "quiet") end
	local inside = insideOf(e)
	if inside then b.line("Inside " .. inside, "quiet") end      -- who, then where: read at a glance
	-- what the quest asks, in a few quiet words,
	-- from the quest database's own line
	b.line(P.howTo(e.q), "quiet")                       -- quiet: the quest's own words, apart from the notes
	if e.kind == "give" and e.level then
		b.line(("Level %d%s"):format(e.level, e.rep and ", repeatable" or ""), "quiet")
	end
	if e.kind == "do" and e.q and QL.GetQuestObjectives then
		for _, o in ipairs(QL.GetQuestObjectives(e.q) or {}) do
			local text = NR.tips.read(o.text)
			if text and text ~= "" then
				b.line("  " .. text, NR.tips.read(o.finished) and "quiet" or "text")
			end
		end
	end
	if e.now then b.line("The step you are on", "good") end
	if e.extra == "pace" then b.line("Your pace leaves this one out. Still yours to take.", "quiet") end
	if e.extra == "log" then b.line("In your log, not on this route", "quiet") end
	if e.q and NR.group then NR.group.tip(e.q, b) end
	for _, o in ipairs(more or e.more or {}) do
		local w2 = (o.kind == "accept" or o.kind == "give") and "Pick up" or o.kind == "turnin" and "Hand in" or "Still to do"
		local within = insideOf(o)
		b.line(("%s: %s%s"):format(w2, o.title or "Quest", within and within ~= inside and (", inside " .. within) or ""))
	end
	b.does("Click", "the arrow takes you here")
end
-- the same, on a box that is already somebody's: a mark of ours on another addon's map (PinsForever.lua)
function P.markTip(e, more)
	NR.tips.guest(function(b) P.markLines(b, e, more) end)
end
local function markBox(b, self)
	local e = self.e
	if e then P.markLines(b, e, self.more) end
end
local function onEnter(self)
	if not self.e then return end
	NR.tips.box(self, markBox, "ANCHOR_RIGHT")
end
local function onLeave(self) NR.tips.hide(self) end
-- A mark's or a dot's picture as a file and its corners, for a map that draws from those
-- (PinsForever.lua). -> role, file, { l, r, t, b }
function P.iconOf(role)
	local icon = role and resolve(role)
	if not (icon and icon.mark and K.MARK_COORD) then return nil end
	return sheetFor(role, false), K.MARK_COORD[icon.mark]
end
function P.roleOf(e)
	if e.kind == "do" then return doRole(e) end
	if e.kind == "give" and e.rep then return "repeats" end
	return ROLE[e.kind]
end

-- Click a mark: the arrow goes there; click the same one again: back to the road.
function P.go(e)
	if not (e and NR.arrow and NR.arrow.detour) then return end
	local trip = NR.arrow.trip
	-- a dungeon's guide: its own step, or the same mark again, puts the arrow back on its trip
	if e.dg and (e.now or trip and trip.dg == e.dg) then
		local t = NR.tabs and NR.tabs.dungeon and NR.tabs.dungeon()
		if t and NR.dungeon.here() == t.g then NR.dungeon.aim() elseif t then NR.dungeon.setOff(t, true) end
		return
	end
	-- the zone guide's own step, clicked with a dungeon's tab open: back to the route
	if (e.now or e.zone) and NR.dungeon and NR.dungeon.toRoute and NR.dungeon.toRoute() then return end
	if e.rare then      -- a rare in a dungeon: there and back, no quest to know it by
		local t = NR.tabs and NR.tabs.dungeon and NR.tabs.dungeon()
		if not (trip and trip.name == e.title) then NR.arrow.detour({ e.pos[1], e.pos[2], e.pos[3] }, e.title)
		elseif t and NR.dungeon.here() == t.g then NR.dungeon.aim() elseif t then NR.dungeon.setOff(t, true) else NR.arrow.detour(nil) end
		return
	end
	if e.now or (trip and trip.q == e.q and trip.kind == e.kind) then NR.arrow.detour(nil) return end
	if not e.dg and NR.guide and NR.guide.saveFix then NR.guide.saveFix("pin", e.pos) end     -- a detour by hand: saved so the road learns
	NR.arrow.detour({ e.pos[1], e.pos[2], e.pos[3] }, e.title)
	local t = NR.arrow.trip
	if t then
		t.q, t.kind, t.dg, t.mark = e.q, e.kind, e.dg, true
		if e.i then t.i, t.route = e.i, NR.guide and NR.guide.route end
	end
end

-- A trip a mark set ends by itself once what it marked is over.
-- A dungeon's trips are the dungeon's own to end.
local function markTrip(q)
	local t = NR.arrow and NR.arrow.trip
	if t and t.mark and t.q and not t.dg and (not q or t.q == q) then return t end
end
function P.tripOver(q) if q and markTrip(q) then NR.arrow.detour(nil) end end      -- handed in, dropped or skipped
NR.on("QUEST_TURNED_IN", function(q) P.tripOver(q) end)
NR.on("QUEST_REMOVED", function(q) P.tripOver(q) end)
NR.on("QUEST_ACCEPTED", function(a, b)
	local t = markTrip(b or a)
	if t and (t.kind == "give" or t.kind == "accept") then NR.arrow.detour(nil) end
end)
NR.onBatch("quests", function()       -- its work done: the mark under the arrow has nothing left
	local t = markTrip()
	if not (t and t.kind == "do") then return end
	local G = NR.guide
	local step = t.i and G and G.route == t.route and t.route and t.route.steps[t.i]
	if finished(t.q) or step and G.stepDone(step) then NR.arrow.detour(nil) end
end)

-- A soft gold glow under the step you are on (our own glow glyph, tinted).
local function addHalo(f)
	f.halo = f:CreateTexture(nil, "BACKGROUND")
	f.halo:SetPoint("CENTER")
	K.setGlyph(f.halo, "glow")
	f.halo:SetVertexColor(1, 0.82, 0.35, 0.55)
	f.halo:Hide()
	-- a soft dark bed under each minimap mark: bright ground (sand, snow, roads) washed the
	-- small icons out; the bed lifts them without a frame or outline
	f.bed = f:CreateTexture(nil, "BACKGROUND", nil, -1)
	f.bed:SetPoint("CENTER")
	K.setGlyph(f.bed, "glow")
	f.bed:SetVertexColor(0, 0, 0, P.BED_ALPHA)
	f.bed:Hide()
end

addNumber = function(f)
	-- the step you are on carries its number at the spot:
	-- small, gold with a dark edge, tucked on the mark's lower right
	f.num = f:CreateFontString(nil, "OVERLAY")
	f.num:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", P.NUM_SIZE.map, "OUTLINE")
	f.num:SetTextColor(1, 0.86, 0.4)
	f.num:SetShadowOffset(1, -1)
	f.num:SetShadowColor(0, 0, 0, 0.9)
	f.num:SetPoint(P.NUM_AT[1], f, P.NUM_AT[2], P.NUM_AT[3], P.NUM_AT[4])
	-- a small dark tab under it, so gold reads on snow, sand and the minimap's light ground
	f.numBg = f:CreateTexture(nil, "OVERLAY", nil, -1)
	f.numBg:SetColorTexture(0, 0, 0, 0.6)
	f.numBg:SetPoint("TOPLEFT", f.num, "TOPLEFT", -2, 1)
	f.numBg:SetPoint("BOTTOMRIGHT", f.num, "BOTTOMRIGHT", 2, -1)
	f.numBg:Hide()
	f.num:Hide()
end

local function make(parent, level)
	local f = CreateFrame("Button", nil, parent)
	f:SetFrameLevel(level or 10)
	f.tex = f:CreateTexture(nil, "ARTWORK")
	f.tex:SetAllPoints()
	addHalo(f)
	f:SetScript("OnEnter", onEnter)
	f:SetScript("OnLeave", onLeave)
	f:SetScript("OnClick", NR.timed(function(self) P.go(self.e) end))
	addNumber(f)
	f:Hide()
	return f
end
P.makeForTest = make

-- ---------------------------------------------------------------- quest givers
-- From the quest database (GPL data, loaded the first time the map asks): the givers of
-- quests you could take right now. Open to you: not done, not in your log, your level
-- is at least its minimum and it isn't long grey, your faction, and the quests it follows
-- are done. Never a crowd: the nearest in level win, at most GIVER_MAX to a map, and a
-- pile on one spot shares a mark.
local indexed = false                 -- all of them are in it
local byMap                           -- [uiMap] = { quest id, ... }: givers our data puts on that map
local givers = {}                     -- [uiMap] = the marks open to you now; cleared by P.forget
-- What the game's own "!" pins said on the maps you looked at this session (P.readOffers):
-- [uiMap] = { [quest] = { x, y, title } }. The game knows who offers you a quest right now
-- and where they stand, so its word leads ours: its spot moves our mark, and a quest it
-- offers that our data lacks gets a mark all the same.
local offers = {}
P.OFFER_FAR = 1.5                     -- map units: past this the game's spot for a giver replaces ours
P.OFFERS_KEEP = 400                   -- the game's spots kept between sessions (NakisRoadSettings.offers)

-- Only the quest ids, map by map: the rows themselves stay in the quest database and are
-- read from there when a map asks, so the index holds a few KB, not a second copy of every
-- giver (the copy was 2 to 5 MB, the "growth" /ember mem saw after the map first opened).
local NOBODY = {}
local indexAt                         -- the quest a build in slices has come to
local function on(m, id)
	local l = byMap[m]
	if not l then l = {} byMap[m] = l end
	if l[#l] ~= id then l[#l + 1] = id end           -- once a map, however many stand there
end
-- `slice`: only until this frame has had enough of us. true: it is through
local function buildIndex(slice)
	if not byMap then byMap, indexAt = {}, nil end
	if not (NR.qdb and NR.qdb.load()) or not NakisRoadQuestDB then return true end
	local n = 0
	for id, r in next, NakisRoadQuestDB, indexAt do
		local g = r[6]
		if g and (g[1] == "n" or g[1] == "o") and g[4] and g[5] then
			local skip = false
			for _, f in ipairs(r[10] or NOBODY) do
				if f == "event" or f == "closed" or f == "not_in_client" or f:find("^set_aside") then skip = true break end
			end
			if not skip then
				on(g[4], id)
				-- the same quest from somebody else, somewhere else (a trainer in every city)
				for _, o in ipairs(NakisRoadQuestAlso and NakisRoadQuestAlso[id] and NR.qdb.also and NR.qdb.also(id, "g") or NOBODY) do on(o[4], id) end
			end
		end
		n = n + 1
		if slice and n % 100 == 0 and NR.over() then indexAt = id return false end
	end
	indexed, indexAt = true, nil
	return true
end
local buildAll = NR.timed(function() buildIndex() end, "quest giver index")
-- Made a little in each frame once the quest data is in memory, so the first person you point at never waits for it.
local slice
slice = NR.timed(function()
	if indexed or InCombatLockdown() then return end      -- (in a fight: left to whoever asks first)
	NR.over()
	if not buildIndex(true) then C_Timer.After(0, slice) end
end, "quest giver index")
function P.indexSoon() if C_Timer then C_Timer.After(0, slice) end end

-- Everybody who hands a quest out on this map, the row's own first (each like its field 6).
local function giversAt(q, map)
	local r = NakisRoadQuestDB and NakisRoadQuestDB[q]
	local g, out = r and r[6], {}
	if g and g[4] == map and (g[1] == "n" or g[1] == "o") then out[1] = g end
	if NakisRoadQuestAlso and NakisRoadQuestAlso[q] and NR.qdb.also then
		for _, o in ipairs(NR.qdb.also(q, "g")) do if o[4] == map then out[#out + 1] = o end end
	end
	return out
end
-- Where our data puts a quest's giver, if on this map: x, y (nil when elsewhere or unknown).
-- Given a spot, the one of them nearest to it.
local function giverAt(q, map, nx, ny)
	local best, bd
	for _, g in ipairs(giversAt(q, map)) do
		local d = nx and (g[5] - nx) ^ 2 + (g[6] - ny) ^ 2 or 0
		if not bd or d < bd then best, bd = g, d end
	end
	if best then return best[5], best[6], best end
end
P.giverAt = giverAt

local function repeats(flags)
	for _, f in ipairs(flags or {}) do if f == "repeatable" or f == "daily" then return true end end
	return false
end

local function flagged(q)
	return QL.IsQuestFlaggedCompleted and QL.IsQuestFlaggedCompleted(q)
end

local pick, have, known, extra = {}, {}, {}, {}   -- reused on every ask: nothing left behind
local function clear(t) for k in pairs(t) do t[k] = nil end end
local sortLvl, sortLive
local function byNear(a, b)
	local ga, gb = sortLive and sortLive[a] and 0 or 1, sortLive and sortLive[b] and 0 or 1
	if ga ~= gb then return ga < gb end           -- what the game offers now never loses its place
	local ra, rb = NakisRoadQuestDB and NakisRoadQuestDB[a], NakisRoadQuestDB and NakisRoadQuestDB[b]
	local da = math.abs((not extra[a] and ra and ra[2] or sortLvl) - sortLvl)
	local db = math.abs((not extra[b] and rb and rb[2] or sortLvl) - sortLvl)
	if da ~= db then return da < db end
	return a < b
end

function P.placeGiver(out, e, map)
	if not e then return end
	if NR.travel then e.c, e.x, e.y = NR.travel.world(map, e.pos[2], e.pos[3]) end
	out[#out + 1] = e
end

function P.giversOn(map)
	-- at 60 no "you could take this" marks: the game's own stay on the map instead (gameMarksWanted)
	if NR.atSixty or not (map and NR.opt("mapIcons") and NR.opt("mapGivers")) then return nil end
	local out = givers[map]
	if out then return out end
	if not indexed then buildAll() end
	out = {}
	givers[map] = out
	local rows = byMap and byMap[map]
	if not rows and not offers[map] then return out end
	local lvl = UnitLevel and UnitLevel("player") or 1
	local fac = UnitFactionGroup and UnitFactionGroup("player")
	fac = fac == "Alliance" and "A" or fac == "Horde" and "H" or ""
	clear(have) clear(known) clear(extra)
	for k = #pick, 1, -1 do pick[k] = nil end
	for _, e in ipairs(fresh()) do if e.q then have[e.q] = true end end
	local live = offers[map]                         -- what the game itself offers here, where it was seen
	local kept = NakisRoadSettings and NakisRoadSettings.offers
	local Q = NakisRoadQuestDB
	for _, id in ipairs(rows or {}) do
		known[id] = true
		local r = Q[id]
		local ok = r and not have[id] and not inLog(id) and not flagged(id)
			and (not (r[11] or r[12] or r[13]) or NR.qdb.forMe(r[11] or nil, r[12] or nil, r[13] or nil))   -- another class's, race's or trade's: never
		if ok and not (live and live[id]) then        -- the game offering it settles the rest
			ok = (r[4] == "" or r[4] == fac or fac == "") and (r[3] or 0) <= lvl and (r[2] or 0) >= lvl - 7
			if ok and NR.qdb.ready then ok = NR.qdb.ready(id)
			elseif ok and r[9] then
				for _, p in ipairs(r[9]) do if not flagged(p) then ok = false break end end
			end
		end
		if ok then pick[#pick + 1] = id end
	end
	for q in pairs(live or {}) do                     -- offered by the game, unknown to our data
		if not known[q] and not have[q] and not inLog(q) and not flagged(q) then
			pick[#pick + 1] = q
			extra[q] = true
		end
	end
	sortLvl, sortLive = lvl, live
	table.sort(pick, byNear)
	sortLive = nil
	for k = 1, math.min(#pick, P.GIVER_MAX) do
		local id = pick[k]
		local g = live and live[id]
		local e
		if extra[id] then
			e = { kind = "give", q = id, pos = { map, g[1], g[2] },
			      title = g[3] or (QL.GetTitleForQuestID and QL.GetTitleForQuestID(id)) or "Quest", extra = "give" }
		else
			local r = Q[id]
			local all = giversAt(id, map)
			-- the game's own spot, seen now or kept from before: one mark, there
			local old = not g and kept and kept[id]
			local gx, gy
			if g then gx, gy = g[1], g[2] elseif old and old[1] == map then gx, gy = old[2], old[3] end
			if gx and #all > 1 then
				local _, _, near = giverAt(id, map, gx, gy)
				all = { near }
			end
			for n, who in ipairs(all) do
				e = { kind = "give", q = id, pos = { map, gx or who[5], gy or who[6] }, title = r[1], who = who[3] ~= "" and who[3] or nil,
				      level = r[2], rep = repeats(r[10]), extra = "give", npc = who[1] == "n" and who[2] or nil,
				      inside = NR.qdb.inside and NR.qdb.inside(id) or nil, spot = n > 1 and n or nil }
				if n < #all then P.placeGiver(out, e, map) end
			end
		end
		P.placeGiver(out, e, map)
	end
	clear(have) clear(known) clear(extra)
	for k = #pick, 1, -1 do pick[k] = nil end
	return out
end

-- ---------------------------------------------------------------- where the work is
--  For every quest in your log with work
-- left, each unfinished objective's spawns from NR.spawnsFor (Spawns.lua, data loads on
-- first ask): a soft wash over each cluster, and a small dot on each spot you can hover.
-- Red: mobs to kill. Gold: mobs that drop what you need (the drop chance is in the
-- tooltip). Blue: things to click. Green: a place to go. Worked out once per map and quest
-- log change; the map places them when it opens, the minimap shows the nearest dots.
-- Dots for every quest in your log, or with "Dots for every
-- quest" off only the step you're on, fewer and smaller; the soft wash stays either way.
P.AREA_ALPHA, P.DOT_SIZE, P.DOT_MAX, P.AREA_MAX = 0.16, 14, 36, 30
P.STEP_DOT_SIZE, P.STEP_DOT_MAX = 14, 12
P.SPOT_MAX = 600                      -- every spot kept for the minimap, which shows the nearest
P.MINI_DOTS = 14
P.MINI_GIVERS = 8                     -- quest givers on the minimap at once
-- One mark to a person on the minimap.
-- The game's minimap draws its own "!" over everyone who offers you a quest and "?" over everyone you hand
-- one in to, as the engine, bigger than ours, and no switch or frame of an addon reaches it (looked up in
-- the game: no addon draws quest art there, questPOI is off, the tracking list has no such entry and turning its
-- quest entries off changed nothing). The world map's are pins Embertrace can hide and stand in for; the
-- minimap's are not. So on the minimap Embertrace steps aside for picking up and handing in: those are the
-- game's, and Embertrace keeps the marks only it knows (the work, where to go) and the step you are on while it
-- is off the minimap's face, waiting on the rim to say which way.
P.MINI_GAME_MARKS = true
local GAME_ON_MINI = { accept = true, turnin = true, give = true }
function P.gameOwnsMini(e)
	return P.MINI_GAME_MARKS and GAME_ON_MINI[e.kind] or false
end
P.DOT_GAP = 1.3                       -- map units (0-100): world map dots never closer than this to each other
P.TOUCH = 0.8                         -- two marks nearer than this share of their size would sit on each other
local DOT_ROLE = { kill = "kill", drop = "loot", object = "use", area = "reach" }
function P.dotRole(tone) return DOT_ROLE[tone] or "reach" end
local TONE = { kill = { 0.95, 0.35, 0.25 }, drop = { 1, 0.78, 0.2 }, object = { 0.45, 0.75, 1 }, area = { 0.55, 0.9, 0.45 },
               farm = { 1, 0.8, 0.32 } }   -- the farm spot: one soft gold, whatever drops it
P.TONE = TONE
-- the farm spot is all the farm view shows, so its gold sits a little deeper than a quest's shade
-- (gold on the map's tan reads faint at a quest's depth)
P.TONE_DEPTH = { farm = 1.4 }
local work = {}                       -- [map] = { areas = {...}, dots = {...} }, cleared on a quest change

local function toneOf(entry)
	if entry.kind == "object" then return "object" end
	if entry.kind == "area" then return "area" end
	return entry.rate and "drop" or "kill"
end

-- Every spot of every unfinished objective of every quest in your log, on map `m`.
-- The shade is for the world map alone, and it is the costly part (every spot splats a soft
-- patch over a grid): 13 to 24 ms of the slowest calls were the minimap's
-- look working it out again after every kill, with the map shut. So each objective's sources
-- wait in w.shadeSrc, and w.shade / w.shadeAt are worked out the first time the map reads them.
local SHADE_KEYS = { shade = true, shadeAt = true }
local lazyShade = { __index = function(w, k)
	if not SHADE_KEYS[k] then return nil end
	local src = rawget(w, "shadeSrc")
	if not src then return nil end
	w.shadeSrc = nil
	for i = rawget(w, "shadeI") or 1, #src, 3 do P.shadeAdd(w, src[i], src[i + 1], src[i + 2]) end
	P.shadeDone(w)
	return rawget(w, k)
end }

-- On the world map the shade
-- is worked out a few sources a frame, never more than SLICE_MS in one, and the map draws it
-- once it is ready. Marks and dots are on at once. -> true when w's shade is ready now
P.SLICE_MS = 3
local slicing, sliceQueued = nil, false   -- one slice a frame, whatever asked for it
local function sliceShade()
	sliceQueued = false
	local s = slicing
	if not s then return end
	local w, m = s.w, s.m
	local src = rawget(w, "shadeSrc")
	if not src or work[m] ~= w then slicing = nil return end
	local clock = debugprofilestop
	local t0 = clock and clock() or 0
	local i = rawget(w, "shadeI") or 1
	while i <= #src do
		P.shadeAdd(w, src[i], src[i + 1], src[i + 2])
		i = i + 3
		if clock and clock() - t0 > P.SLICE_MS then break end
	end
	w.shadeI = i
	if i <= #src then
		sliceQueued = true
		C_Timer.After(0, sliceShade)
		return
	end
	w.shadeSrc, w.shadeI = nil, nil
	slicing = nil
	local Wm = rawget(_G, "WorldMapFrame")
	C_Timer.After(0, function()               -- the cells, and the map drawn with them, on a frame of their own
		if rawget(w, "shadeSrc") == nil and rawget(w, "shade") == nil and work[m] == w then P.shadeDone(w) end
		if Wm and Wm.IsShown and Wm:IsShown() and Wm.GetMapID and Wm:GetMapID() == m and P.provider() then P.provider():RefreshAllData() end
	end)
end
sliceShade = NR.timed(sliceShade, "map shade")
P.shadeTest = { work = work, lazy = lazyShade }   -- for the tests
function P.shadeReady(w, m)
	if not (w and rawget(w, "shadeSrc")) then return true end
	if not (C_Timer and C_Timer.After) then return true end
	if not (slicing and slicing.w == w) then slicing = { w = w, m = m } end
	if not sliceQueued then
		sliceQueued = true
		C_Timer.After(0, sliceShade)
	end
	return false
end

function P.workOn(m)
	if not m then return nil end
	local w = work[m]
	if w then return w end
	w = { areas = {}, dots = {}, spots = {} }
	work[m] = w
	local T = NR.farm and NR.farm.target
	if T and T.map == m then return P.farmWork(w, m, T) end
	if not (NR.opt("mapIcons") and NR.opt("mapAreas") and NR.spawnsFor and QL.GetNumQuestLogEntries and QL.GetInfo) then return w end
	w.shadeSrc = {}
	setmetatable(w, lazyShade)
	local step = G.current and G.current()
	local all = true                   -- every quest in your log, always
	local mine = step and step.q
	local most = all and P.DOT_MAX or P.STEP_DOT_MAX
	local gap = P.DOT_GAP * P.DOT_GAP
	local per = {}                                   -- each quest's spots, in order: shared out fairly below
	for k = 1, QL.GetNumQuestLogEntries() or 0 do
		local info = QL.GetInfo(k)
		local q = info and not info.isHeader and info.questID
		if q and not finished(q) then
			local objs = QL.GetQuestObjectives and QL.GetQuestObjectives(q) or {}
			local tags = tagsOf(q)
			for idx, o in ipairs(objs) do
				if not o.finished then
					for _, s in ipairs(NR.spawnsFor(q, idx, m)) do
						local tone = toneOf(s)
						-- the dot wears what the objective is (its own tag: a trophy off a mob is a
						-- kill, a thing picked up off the ground is collecting), the same picture as
						-- the quest's mark; what the spot is (mob, drop, object, place) is the fallback
						local about = { q = q, idx = idx, title = info.title, text = o.text, tone = tone, rate = s.rate, npc = s.kind == "npc" and s.id or nil,
						                role = WORK_ROLE[tags and tags[idx] or ""] }
						local src = w.shadeSrc
						src[#src + 1], src[#src + 2], src[#src + 3] = about, tone, s      -- the wash is worked out when the map asks (above)
						for _, a in ipairs(s.areas or {}) do
							if #w.areas < P.AREA_MAX and ((a.n or 1) > 1 or a.wide) then
								w.areas[#w.areas + 1] = { x = a.x, y = a.y, r = math.max(2, a.r or 0), tone = tone, about = about }
							end
						end
						for _, pt in ipairs((all or q == mine) and not s.wide and s.pts or {}) do
							if #w.spots >= P.SPOT_MAX then break end
							local d = { x = pt[1], y = pt[2], about = about }
							if NR.travel then d.c, d.wx, d.wy = NR.travel.world(m, pt[1], pt[2]) end
							w.spots[#w.spots + 1] = d
							local mineList = per[q]
							if not mineList then mineList = {} per[q] = mineList per[#per + 1] = mineList end
							mineList[#mineList + 1] = d
						end
					end
				end
			end
		end
	end
	-- the world map's dots: every quest gets its turn, so a quest's spots never come and go
	-- because another quest's objective finished (they used to fill up first come, first served)
	-- and no dot on top of another: a spot closer than a dot's width to one already taken
	-- (two mobs side by side, two objectives off the same mob) is passed over for the next
	local at, live = {}, #per
	while #w.dots < most and live > 0 do
		live = 0
		for k, l in ipairs(per) do
			local i = (at[k] or 0) + 1
			while l[i] do
				local d, clear = l[i], true
				for _, o in ipairs(w.dots) do
					if (o.x - d.x) ^ 2 + (o.y - d.y) ^ 2 < gap then clear = false break end
				end
				if clear then break end
				i = i + 1
			end
			at[k] = i
			if l[i] then
				live = live + 1
				if #w.dots < most then w.dots[#w.dots + 1] = l[i] end
			end
		end
	end
	return w
end

-- Where to farm an item (the Farming page's map button, NR.farm.mapIt): while it is up, the map
-- shows only that item's sources, shaded and dotted like a quest's work, and its close lets it go.
local FARM_TONE = { drop = "drop", skin = "kill", pick = "kill", node = "object", vendor = "area" }
function P.farmWork(w, m, T)
	if not NR.opt("mapIcons") then return w end
	w.shadeSrc = {}
	setmetatable(w, lazyShade)
	local spotsOf = NR.farm.spotsOf
	local per = {}
	for k, r in ipairs(T.refs or {}) do
		local pts = spotsOf and spotsOf(r.ref, m)
		if pts and #pts > 0 then
			local tone = FARM_TONE[r.how] or "drop"
			local about = { q = "farm", idx = k, title = T.title, text = r.text, tone = tone }
			-- the shade only where several stand together; a lone spawn is a dot, not a place to go
			local packed = {}
			for i, p in ipairs(pts) do
				local near = 0
				for j, q in ipairs(pts) do
					if i ~= j and (p[1] - q[1]) ^ 2 + (p[2] - q[2]) ^ 2 <= 49 then near = near + 1 end
				end
				if near >= 2 then packed[#packed + 1] = p end                    -- three or more together
			end
			local s = { pts = packed, areas = {} }      -- no stand-in patches: only real camps are shaded
			-- one soft gold wash for "farm here"; the dots keep what each source is
			local src = w.shadeSrc
			src[#src + 1], src[#src + 2], src[#src + 3] = about, "farm", s
			for _, a in ipairs(s.areas) do
				if #w.areas < P.AREA_MAX and (a.n or 1) > 1 then
					w.areas[#w.areas + 1] = { x = a.x, y = a.y, r = math.max(2, a.r or 0), tone = tone, about = about }
				end
			end
			local mine = {}
			per[#per + 1] = mine
			for _, pt in ipairs(pts) do
				if #w.spots >= P.SPOT_MAX then break end
				local d = { x = pt[1], y = pt[2], about = about }
				if NR.travel then d.c, d.wx, d.wy = NR.travel.world(m, pt[1], pt[2]) end
				w.spots[#w.spots + 1] = d
				mine[#mine + 1] = d
			end
			-- farthest first: when dots run short, every camp of it still gets some
			for n = 2, #mine do
				local bi, bd = n, -1
				for i = n, #mine do
					local near = math.huge
					for j = 1, n - 1 do
						local dd = (mine[i].x - mine[j].x) ^ 2 + (mine[i].y - mine[j].y) ^ 2
						if dd < near then near = dd end
					end
					if near > bd then bi, bd = i, near end
				end
				mine[n], mine[bi] = mine[bi], mine[n]
			end
		end
	end
	-- dots: each source takes its turn, so a chest with few spots is not crowded out by a foe with many,
	-- and no dot sits on another
	local gap, at, live = P.DOT_GAP * P.DOT_GAP, {}, #per
	while #w.dots < P.DOT_MAX and live > 0 do
		live = 0
		for k, l in ipairs(per) do
			local i = (at[k] or 0) + 1
			while l[i] do
				local d, clear = l[i], true
				for _, o in ipairs(w.dots) do
					if (o.x - d.x) ^ 2 + (o.y - d.y) ^ 2 < gap then clear = false break end
				end
				if clear then break end
				i = i + 1
			end
			at[k] = i
			if l[i] and #w.dots < P.DOT_MAX then live = live + 1 w.dots[#w.dots + 1] = l[i] end
		end
	end
	return w
end

-- The zone a map belongs to: caves, building floors and other small maps carry no spawns
-- or givers of their own, so the minimap looks them up on the zone they sit in (stepping
-- into a cave used to empty the minimap).
local zoneCache = {}
function P.zoneOf(m)
	if not m then return nil end
	local z = zoneCache[m]
	if z ~= nil then return z or m end
	z = m
	local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(m)
	local hops = 0
	while info and info.mapType and info.mapType > 3 and info.parentMapID and info.parentMapID > 0 and hops < 4 do
		z = info.parentMapID
		info = C_Map.GetMapInfo(z)
		hops = hops + 1
	end
	zoneCache[m] = z
	return z
end

-- What a spot or a shade is for, the same words on every map: the quest, then what's left of it
-- ("Zhevra Hooves 3/8", the game's own counter as it stands), then the drop chance when there is one,
-- and other quests whose shade lies on the same place.
function P.workWords(text)
	if not text or text == "" then return nil end
	local name, have, need = text:match("^(.-):%s*(%d+)%s*/%s*(%d+)%s*$")
	if name then return ("%s %s/%s"):format(name, have, need) end
	return text
end
-- the objective's words as the quest log has them now (the work is kept while only counts move)
local function liveText(a)
	local objs = a.q and a.idx and QL.GetQuestObjectives and QL.GetQuestObjectives(a.q)
	local o = type(objs) == "table" and objs[a.idx]
	return o and o.text or a.text
end
function P.workLines(b, a, others)
	b.title(a.title or "Quest")
	b.line(P.workWords(liveText(a)))
	-- the chance learns from your own kills (Rates.lua)
	local rate = NR.rates and a.npc and NR.rates.rate(a.npc, a.q, a.idx, a.rate) or a.rate
	if rate then b.line(("Drops it about %s of the time"):format(NR.rates and NR.rates.pct(rate) or (math.floor(rate + 0.5) .. "%")), "quiet") end
	local shown = 0
	for _, o in ipairs(others or {}) do
		if o ~= a and shown < 3 then
			shown = shown + 1
			b.line(" ")
			b.title(o.title or "Quest")
			b.line(P.workWords(liveText(o)))
		end
	end
end
-- on a box that is already somebody's (a dot of ours on another addon's map)
function P.workTip(a, others)
	NR.tips.guest(function(b) P.workLines(b, a, others) end)
end
local function dotBox(b, self)
	if self.about then P.workLines(b, self.about) end
end
function P.dotEnter(self)
	if not self.about then return end
	NR.tips.box(self, dotBox, "ANCHOR_RIGHT")
end

-- Where a quest's work is, shaded.
-- One soft shade for each
-- objective, shaped by where its spots really are: every spot adds a little to a coarse grid
-- over the map, and each cell that gathered enough is drawn as one wide soft square whose falloff
-- sums flat with its neighbours'. So the middle is even, the rim fades out, and there is no line
-- anywhere. Pointing at a shade names its quest, deepens it, and the others step back.
P.SHADE_GX, P.SHADE_GY = 48, 32                      -- the grid: square cells on a 3 by 2 map
P.SHADE_REACH = 1.9                                  -- how far one spot spreads, in cells
P.SHADE_LO, P.SHADE_HI = 0.25, 2.0                   -- what a cell must gather to show, and to be full
P.SHADE_ALPHA = 0.22                                 -- a touch lighter at rest
P.SHADE_LIT, P.SHADE_DIM = 1.5, 0.5                  -- under the pointer, and the rest meanwhile
P.SHADE_MAX, P.SHADE_PTS = 700, 120                  -- cells on one map; spots read from one source
P.SHADE_IN = 0.3                                     -- a cell this full answers the pointer
-- Beasts that roam the whole zone (zhevra, raptors, plainstriders) washed
-- half the map red. An objective's shade keeps at most this many cells, its thickest, so it
-- shows where they gather; the swords and dots still show every spot.
P.SHADE_WIDE = 80                                    -- (7 quests x 80 stay under SHADE_MAX)
P.SHADE_EACH = 24                                    -- the least any objective keeps when many share the map
P.SHADE_ROAM = 0.3                                   -- a share of the map: wider than this and even = roams everywhere
-- A tight camp
-- of many spots gathered enough to shade ground five cells (a tenth of the map) past its last
-- mob, and even a lone spot shaded three cells round. Each cell now also knows how far it is
-- from the nearest real spot: full shade within SHADE_NEAR cells of one, none past SHADE_FAR.
P.SHADE_NEAR, P.SHADE_FAR = 0.9, 1.7
local function splat(f, near, gx, gy, reach, weight, size)
	local GX, GY = P.SHADE_GX, P.SHADE_GY
	local span = math.ceil(reach * 2.6)
	local i0, j0 = math.floor(gx), math.floor(gy)
	local k = 1 / (2 * reach * reach)
	for j = math.max(0, j0 - span), math.min(GY - 1, j0 + span) do
		local dy = j + 0.5 - gy
		for i = math.max(0, i0 - span), math.min(GX - 1, i0 + span) do
			local dx = i + 0.5 - gx
			local at = j * GX + i
			local d2 = dx * dx + dy * dy
			f[at] = (f[at] or 0) + weight * math.exp(-d2 * k)
			local d = math.sqrt(d2) - (size or 0)        -- a rough area: measured from its own edge
			if d < (near[at] or 99) then near[at] = d end
		end
	end
end
-- one source of an objective's work (a mob, a thing) joins its objective's shade
function P.shadeAdd(w, about, tone, s)
	w.fields = w.fields or {}
	local key = about.q .. ":" .. about.idx
	local e = w.fields[key]
	if not e then
		e = { about = about, tone = tone, f = {}, near = {} }
		w.fields[key] = e
		w.fields[#w.fields + 1] = e
	end
	local GX, GY = P.SHADE_GX, P.SHADE_GY
	local pts = not s.wide and s.pts or {}
	if #pts > 0 then
		local stride = math.max(1, math.ceil(#pts / P.SHADE_PTS))
		for n = 1, #pts, stride do
			splat(e.f, e.near, pts[n][1] / 100 * GX, pts[n][2] / 100 * GY, P.SHADE_REACH, 1)
		end
	else
		-- no spots of its own (a creature that roams the whole place): its rough areas stand in
		for _, a in ipairs(s.areas or {}) do
			if (a.n or 1) > 1 or a.wide then
				splat(e.f, e.near, a.x / 100 * GX, a.y / 100 * GY, math.max(P.SHADE_REACH, (a.r or 0) / 100 * GX * 0.6), 1.6, (a.r or 0) / 100 * GX)
			end
		end
	end
end
-- the fields become cells to draw, and a table of which shade answers at each cell
function P.shadeDone(w)
	local lo, hi = P.SHADE_LO, P.SHADE_HI
	w.shade, w.shadeAt, w.shadeAll = {}, {}, {}
	local best = {}
	-- Each objective gets a fair share of the cells:
	-- they used to fill first come, first served, so with a full quest log the last quests in it
	-- had no shade at all.
	local budget = math.min(P.SHADE_WIDE, math.max(P.SHADE_EACH, math.floor(P.SHADE_MAX / math.max(1, #(w.fields or {})))))
	local whole = P.SHADE_GX * P.SHADE_GY
	for _, e in ipairs(w.fields or {}) do
		local c = TONE[e.tone] or TONE.kill
		-- a lone spawn (one named mob, one chest) never gathers enough to reach full depth and was
		-- a faint smudge you could hardly see: its own heart is full depth, its rim fades the same
		local top = 0
		for _, v in pairs(e.f) do if v > top then top = v end end
		local hi1 = top < hi and math.max(lo + 0.35, top * 0.85) or hi
		local cells = {}
		local nearIn, nearOut, near = P.SHADE_NEAR, P.SHADE_FAR, e.near or {}
		for at, v in pairs(e.f) do
			-- only ground close to a real spot: full within nearIn cells, fading to none at nearOut
			local d = near[at] or 0
			local edge = d <= nearIn and 1 or d >= nearOut and 0 or 1 - (d - nearIn) / (nearOut - nearIn)
			edge = edge * edge * (3 - 2 * edge)
			if edge > 0 then
				local t = (v - lo) / (hi1 - lo)
				t = t <= 0 and 0 or t >= 1 and 1 or t * t * (3 - 2 * t)
				if t > 0.04 then cells[#cells + 1] = { at = at, v = v, t = t, edge = edge } end
			end
		end
		-- a wide one keeps only its thickest cells (ties broken by place, so every look agrees).
		-- Its depth is measured again from the thinnest kept cell, which fades to nothing, up to
		-- full depth part way to its thickest, so it has a soft rim and a full heart like any other.
		if #cells > budget then
			local spread = #cells
			table.sort(cells, function(a, b) if a.v ~= b.v then return a.v > b.v end return a.at < b.at end)
			for n = #cells, budget + 1, -1 do cells[n] = nil end
			local lo2, top2 = cells[#cells].v, cells[1].v
			local hi2 = lo2 + (top2 - lo2) * 0.6
			local kept = {}
			-- evenly spread over the whole place (no camp stands out): no shade, the swords say it.
			-- Only when it really covers much of the map: a big camp has a flat heart too, and its
			-- shade used to vanish for that.
			if spread > whole * P.SHADE_ROAM and top2 - lo2 < (hi - lo) * 0.25 then cells, hi2 = {}, nil end
			if hi2 and hi2 <= lo2 then hi2 = lo2 + 0.01 end
			for _, cell in ipairs(hi2 and cells or {}) do
				local t = (cell.v - lo2) / (hi2 - lo2)
				t = t <= 0 and 0 or t >= 1 and 1 or t * t * (3 - 2 * t)
				if t > 0.04 then cell.t = t kept[#kept + 1] = cell end
			end
			cells = kept
		end
		for _, cell in ipairs(cells) do
			if #w.shade >= P.SHADE_MAX then break end
			local at, t = cell.at, cell.t * (cell.edge or 1)
			if t > 0.04 then
			w.shade[#w.shade + 1] = { at = at, t = t, c = c, about = e.about, deep = P.TONE_DEPTH[e.tone] }
			if t >= P.SHADE_IN then
				if t > (best[at] or 0) then best[at], w.shadeAt[at] = t, e.about end
				local all = w.shadeAll[at]
				if not all then all = {} w.shadeAll[at] = all end
				all[#all + 1] = e.about
			end
			end
		end
	end
	-- where several shades lie on one place they share it: each draws its part, so five
	-- quests over one hill read like one shade, not five times as red.
	-- The one under the pointer still lights up in full (shadeInk).
	-- Where their depths add up past one full shade, each is scaled back by that sum, which
	-- fades as smoothly as the shades do, so no cell edge shows. A small shade on its own is
	-- as before; a wide one is already trimmed above.
	-- (the sum is averaged over a cell and those of its eight neighbours that hold shade, so the
	-- share has no grain, and a shared edge is not left deeper than the middle)
	local GX, sum = P.SHADE_GX, {}
	for _, c in ipairs(w.shade) do sum[c.at] = (sum[c.at] or 0) + c.t end
	for _, c in ipairs(w.shade) do
		local i, s, n = c.at % GX, 0, 0
		for dj = -1, 1 do for di = -1, 1 do
			local v = i + di >= 0 and i + di < GX and sum[c.at + dj * GX + di]
			if v then s, n = s + v, n + 1 end
		end end
		c.share = 1 / math.max(1, s / n)
	end
	w.fields = nil
end
-- which quest's shade lies under a place on the map (x, y from 0 to 1), and every quest whose does
function P.shadeUnder(w, x, y)
	if not (w and w.shadeAt and x and y and x >= 0 and x < 1 and y >= 0 and y < 1) then return nil end
	local at = math.floor(y * P.SHADE_GY) * P.SHADE_GX + math.floor(x * P.SHADE_GX)
	return w.shadeAt[at], w.shadeAll and w.shadeAll[at]
end
local function shadeInk(f)
	local lit = f.lit
	for n = 1, f.used or 0 do
		local tex = f.cells[n]
		local k = not lit and (tex.share or 1) or tex.about == lit and P.SHADE_LIT or P.SHADE_DIM * (tex.share or 1)
		tex:SetVertexColor(tex.c[1], tex.c[2], tex.c[3], math.min(1, P.SHADE_ALPHA * tex.t * k * (tex.deep or 1)))
	end
end
function P.shadeLight(f, about)
	if f.lit == about then return end
	f.lit = about
	shadeInk(f)
end
-- the pointer: no mouse of our own (the map stays the map's to click and drag), just a look at
-- where it is a few times a second. A mark's or a dot's own tooltip is left alone.
P.SHADE_EVERY = 0.08
P.SHADE_REST = 0.45                                  -- the pointer rests this long on a patch before its box shows
function P.shadeHover(f, elapsed)
	f.wait = (f.wait or 0) + (elapsed or 0)
	if f.wait < P.SHADE_EVERY then return end
	f.wait = 0
	local about, all
	local ours = NR.tips.owns(f)
	local busy = GameTooltip.IsShown and GameTooltip:IsShown() and not ours
	if not busy and f.work then
		if f.pointAt then
			local x, y = f.pointAt(f)           -- a map of another addon's says where the pointer is (PinsForever.lua)
			about, all = P.shadeUnder(f.work, x, y)
		elseif (not f.IsMouseOver or f:IsMouseOver()) and GetCursorPosition then
			local x, y = GetCursorPosition()
			local sc = f.GetEffectiveScale and f:GetEffectiveScale() or 1
			local l, b, wd, h = f:GetLeft(), f:GetBottom(), f:GetWidth(), f:GetHeight()
			if l and b and wd and h and wd > 0 and h > 0 and sc > 0 then
				about, all = P.shadeUnder(f.work, (x / sc - l) / wd, 1 - (y / sc - b) / h)
			end
		end
	end
	-- A box that shows the whole time is a bit much. The patch still lights at
	-- once; its box waits until the pointer has rested on that patch for a moment, so sweeping
	-- the pointer across the map shows no boxes at all.
	if about ~= f.told then
		f.told, f.rest, f.tipped = about, 0, false
		P.shadeLight(f, about)
		if ours then NR.tips.hide(f) end
		return
	end
	if not about or f.tipped then return end
	f.rest = (f.rest or 0) + P.SHADE_EVERY
	if f.rest < P.SHADE_REST then return end
	f.tipped = true
	NR.tips.box(f, function(b) P.workLines(b, about, all) end, "ANCHOR_CURSOR")
end
-- the map closed with the pointer on a quest's shade and its tooltip stayed on
-- screen. A hidden frame gets no OnUpdate, so the look above never saw the pointer go. Closing
-- the map hides this frame too, so put the tooltip away then and start fresh next time.
function P.shadeGone(f)
	NR.tips.hide(f)
	f.told, f.wait, f.rest, f.tipped = nil, 0, 0, false
	if f.lit then P.shadeLight(f, nil) end
end
-- dress a frame that covers the whole map (w by h) with a map's shade
function P.shadeDress(f, work, w, h)
	f.cells = rawget(f, "cells") or {}
	f.work, f.lit, f.told = work, nil, nil
	local GX, GY = P.SHADE_GX, P.SHADE_GY
	local cw, ch = w / GX, h / GY
	local list = work and work.shade or {}
	for n, cell in ipairs(list) do
		local tex = f.cells[n]
		if not tex then
			tex = f:CreateTexture(nil, "BACKGROUND")
			tex:SetTexture(K.GLASS .. "shade")
			f.cells[n] = tex
		end
		local i, j = cell.at % GX, math.floor(cell.at / GX)
		tex.t, tex.c, tex.about, tex.share, tex.deep = cell.t, cell.c, cell.about, cell.share, cell.deep
		-- twice its cell, so its falloff meets its neighbours'. The art (tools/make_glass.py,
		-- shade_piece) is shaped so that veils laid over each other come out even: no grid.
		tex:SetSize(cw * 2, ch * 2)
		tex:ClearAllPoints()
		tex:SetPoint("CENTER", f, "TOPLEFT", (i + 0.5) * cw, -(j + 0.5) * ch)
		tex:Show()
	end
	for n = #list + 1, #f.cells do f.cells[n]:Hide() end
	f.used = #list
	shadeInk(f)
	if f.SetScript and not rawget(f, "hovering") then
		f.hovering = true
		f:SetScript("OnUpdate", P.shadeHover)
		f:SetScript("OnHide", P.shadeGone)
	end
	return #list
end

function P.makeDot(parent, level, mouse)
	local f = CreateFrame("Frame", nil, parent)
	f:SetFrameLevel(level)
	f.tex = f:CreateTexture(nil, "ARTWORK")
	f.tex:SetAllPoints()
	if mouse then
		f:EnableMouse(true)
		f:SetScript("OnEnter", P.dotEnter)
		f:SetScript("OnLeave", onLeave)
	elseif f.EnableMouse then
		f:EnableMouse(false)
	end
	f:Hide()
	return f
end

-- A spot of a quest's work: the game's icon for what it asks, quieter than a mark.
function P.dressDot(f, about, small)
	P.hideNumber(f)
	dress(f.tex, about.role or DOT_ROLE[about.tone] or "reach", small)
	f.tex:SetAlpha(small and 1 or 0.95)          -- fainter, they read dim and soft
	f.about = about
	local size = P.SIZE[small and "mini" or "map"].dot
	-- (one size for every dot: the step-only setting is gone)
	size = size * grow(small and true or false)
	f:SetSize(size, size)
end

-- ---------------------------------------------------------------- world map
-- The marks join the world map as the map's own pins (a data provider, the way the big
-- quest and gathering addons do it): the map lays them out, keeps them the same size on
-- screen however far you zoom, puts them on its own layers so nothing fights another
-- addon's pins, and an addon that redraws Blizzard's map (Forever World Map copies what
-- other addons mark) sees them as pins. A client without that falls back to plain frames
-- on the map's canvas, placed the same way.
P.TEMPLATE, P.WASH_TEMPLATE = "NakisRoadMapPinTemplate", "NakisRoadMapWashTemplate"
-- the map's layers, tried in order: the first the client knows wins
P.LAYERS = {
	wash = { "PIN_FRAME_LEVEL_MAP_HIGHLIGHT", "PIN_FRAME_LEVEL_AREA_POI" },
	dot  = { "PIN_FRAME_LEVEL_VIGNETTE", "PIN_FRAME_LEVEL_AREA_POI" },
	mark = { "PIN_FRAME_LEVEL_ACTIVE_QUEST", "PIN_FRAME_LEVEL_SUPER_TRACKED_QUEST", "PIN_FRAME_LEVEL_AREA_POI" },
}

-- What goes on map `shown`, in order, with marks that would sit on one another merged (the
-- first keeps the spot, the rest ride along in its tooltip). -> { { e = mark, x, y } } (0-1)
-- Where a world spot falls on map m (0-100), or nil when it's off that map.
local wvec
function P.onMapOf(m, c, wx, wy)
	if not (C_Map and C_Map.GetMapPosFromWorldPos and CreateVector2D) then return nil end
	wvec = wvec or CreateVector2D(0, 0)
	wvec.x, wvec.y = wx, wy
	local ok, _, pos = pcall(C_Map.GetMapPosFromWorldPos, c, wvec, m)
	if not (ok and pos) then return nil end
	local x, y = pos.x, pos.y
	if pos.GetXY then x, y = pos:GetXY() end
	if not x or x < 0 or x > 1 or y < 0 or y > 1 then return nil end
	return x * 100, y * 100
end

-- How close two marks may sit on a map before they share one spot, as a share of its
-- width: never closer than most of a mark's own width at the map's widest view (zoomed in
-- they only move apart), so no mark ever sits on another. `map` is the map frame showing
-- them; without one (or a client that won't say how wide it is) the plain P.MERGE_N.
-- Zoomed in, the marks keep their size on screen but the map grows under them, so the share is
-- worked out from how wide the map is drawn now (its canvas times its zoom), not the window.
-- zoomed in on Shen'dar Village the world map showed 3 "!" where the minimap showed
-- 8: the share was the zoomed-out one, so givers far apart on screen still stacked into one mark.
function P.mergeShare(map)
	local share = P.MERGE_N
	local sc = map and rawget(map, "ScrollContainer")
	local ok, w = pcall(function() return sc:GetWidth() end)
	if ok and type(w) == "number" and w > 0 then
		local drawn = w
		local okC, cw = pcall(function() return sc.Child:GetWidth() * sc:GetCanvasScale() end)
		if okC and type(cw) == "number" and cw > w then drawn = cw end
		share = math.max(share * w / drawn, P.SIZE.map.road * grow(false) * P.TOUCH / drawn)
	end
	return share
end

function P.marksFor(shown, share)
	local order = {}
	local zone = P.zoneOf(shown)
	for _, e in ipairs(fresh()) do
		if e.pos[1] == shown then
			e.mx, e.my = e.pos[2], e.pos[3]
			order[#order + 1] = e
		elseif e.c and zone and P.zoneOf(e.pos[1]) == zone then
			-- the same zone drawn on another of its maps (a cave's, a city floor's, the zone's own
			-- when the mark sits in a cave): placed through the world, so it doesn't vanish
			local x, y = P.onMapOf(shown, e.c, e.x, e.y)
			if x then e.mx, e.my = x, y order[#order + 1] = e end
		end
	end
	-- (Questie shows who gives a quest: ours step back, the route's own marks stay)
	for _, e in ipairs(not P.questieMap() and P.giversOn(shown) or {}) do order[#order + 1] = e end
	local rank = function(e) return e.now and 0 or e.dg and 0.5 or (e.extra == "log" and 2) or (e.extra == "pace" and 3) or (e.extra == "give" and 4) or 1 end
	table.sort(order, function(a, b)
		local ra, rb = rank(a), rank(b)
		if ra ~= rb then return ra < rb end
		return (a.dg or a.i or 9999) < (b.dg or b.i or 9999)
	end)
	share = share or P.MERGE_N
	local placed, gap = {}, share * share
	for _, e in ipairs(order) do
		e.more = nil
		if e.kind == "give" then e.pic = nil end
		local x, y = (e.mx or e.pos[2]) / 100, (e.my or e.pos[3]) / 100
		local host
		for _, p in ipairs(placed) do
			if (p.x - x) ^ 2 + (p.y - y) ^ 2 < gap then host = p break end
		end
		if host then
			host.e.more = host.e.more or {}
			host.e.more[#host.e.more + 1] = e
		else
			placed[#placed + 1] = { x = x, y = y, e = e }
		end
	end
	P.merged = #order - #placed
	return placed
end

-- The work dots for a map, less any that sit under a mark: a giver whose quest's work is
-- at their own feet showed a small orange dot on the big gold "!".
-- The mark already says where to go; the dot only crowded it.
P.DOT_CLEAR_MAP = 0.02                -- a share of the map's width
local clearDots = {}
function P.dotsClear(dots, placed, share)
	for k = #clearDots, 1, -1 do clearDots[k] = nil end
	local gap = math.max(P.DOT_CLEAR_MAP, share or 0)
	gap = gap * gap
	for _, d in ipairs(dots or {}) do
		local x, y, under = d.x / 100, d.y / 100, false
		for _, p in ipairs(placed) do
			if (p.x - x) ^ 2 + (p.y - y) ^ 2 < gap then under = true break end
		end
		if not under then clearDots[#clearDots + 1] = d end
	end
	return clearDots
end

-- ---- the map's own pins
local layerOf = {}                    -- [use] = the layer this client has, worked out once
local function layer(map, use)
	if layerOf[use] ~= nil then return layerOf[use] or nil end
	local mgr = map.GetPinFrameLevelsManager and map:GetPinFrameLevelsManager()
	layerOf[use] = false
	for _, name in ipairs(P.LAYERS[use]) do
		local ok, lvl = pcall(function() return mgr:GetValidFrameLevel(name) end)
		if ok and type(lvl) == "number" then layerOf[use] = name break end
	end
	return layerOf[use] or nil
end

NakisRoadMapPinMixin = {}             -- filled in at login, over the map's own pin mixin
NakisRoadMapWashMixin = {}
local PinMixin, WashMixin = NakisRoadMapPinMixin, NakisRoadMapWashMixin

function PinMixin:OnLoad()
	if not rawget(self, "tex") then
		self.tex = self:CreateTexture(nil, "ARTWORK")
		self.tex:SetAllPoints()
	end
	if not rawget(self, "halo") then addHalo(self) end
	if self.SetScalingLimits then self:SetScalingLimits(1, 1, 1) end     -- the same size on screen at every zoom
	self:EnableMouse(true)
	-- No OnEnter/OnLeave/OnMouseUp scripts of our own: the map wires a pin's mouse to its
	-- OnMouseEnter, OnMouseLeave and OnMouseClickAction itself, and asserts that a new pin
	-- has no OnEnter or OnLeave of its own.
	-- That assert stopped the map before it showed and placed the new
	-- pin, so a fresh mark stayed hidden until the next redraw: marks that came and went.
end

function PinMixin:OnMouseEnter()
	if self.e then onEnter(self) elseif self.about then P.dotEnter(self) end
end
function PinMixin:OnMouseLeave() NR.tips.hide(self) end
local lastClick = -1
PinMixin.OnMouseUp = NR.timed(function(self, button, inside)
	if inside == false then return end           -- pressed here and let go elsewhere: no click
	if not ((button == nil or button == "LeftButton") and self.e) then return end
	local t = GetTime and GetTime() or 0
	if t == lastClick then return end            -- one click, however many ways the map passes it on
	lastClick = t
	P.go(self.e)
end)
PinMixin.OnMouseClickAction = PinMixin.OnMouseUp

-- kind: "mark" (a mark: e) or "dot" (a spot of a quest's work: about)
function PinMixin:OnAcquired(kind, x, y, what)
	if not rawget(self, "tex") then self:OnLoad() end
	self.e, self.about = nil, nil
	if kind == "mark" then
		paint(self, what, false)
	else
		if rawget(self, "halo") then self.halo:Hide() end
		P.dressDot(self, what)
	end
	local use = layer(self:GetMap(), kind == "mark" and "mark" or "dot")
	if use and self.UseFrameLevelType then self:UseFrameLevelType(use, kind == "mark" and (what.now and 2 or 1) or nil) end
	self:SetPosition(x, y)
end

function WashMixin:OnLoad()
	self:EnableMouse(false)
end

-- the shade: one pin over the whole map, so it grows and shrinks with the map, as places do
function WashMixin:OnAcquired(work)
	local map = self:GetMap()
	local w, h = map:DenormalizeHorizontalSize(1), map:DenormalizeVerticalSize(1)
	self:SetSize(w, h)
	P.shadeDress(self, work, w, h)
	local use = layer(map, "wash")
	if use and self.UseFrameLevelType then self:UseFrameLevelType(use) end
	self:SetPosition(0.5, 0.5)
end

local NONE = {}
local provider
function P.provider() return provider end

local function refresh(self)
	local map = self:GetMap()
	map:RemoveAllPinsByTemplate(P.TEMPLATE)
	map:RemoveAllPinsByTemplate(P.WASH_TEMPLATE)
	local shown = map:GetMapID()
	local n = 0
	if shown and NR.opt("mapIcons") and not P.peeking() then
		local wk = P.workOn(shown)
		-- Forever World Map copies what lies on Blizzard's map while it is hidden; when our shade
		-- is drawn on that map directly (PinsForever.lua) there is nothing here for it to copy
		local copyOnly = P.foreverDraws and P.foreverDraws() and not (map.IsShown and map:IsShown())
		-- beside MapUtils each kind of ours has a tick box in its Map Icons menu (MapUtilsLink.lua)
		local link, T = NR.mapLink, NR.farm and NR.farm.target
		local spotsOn = not link or link.shown(T and T.map == shown and "farm" or "shade", shown)
		local marksOn = not link or link.shown("marks", shown)
		local ready = wk and P.shadeReady(wk, shown)
		if ready and not copyOnly and spotsOn and wk.shade and #wk.shade > 0 then map:AcquirePin(P.WASH_TEMPLATE, wk) end
		P.washes, P.dots = ready and wk.shade and #wk.shade or 0, wk and #wk.dots or 0
		if P.library() then
			P.want(shown)                    -- the library draws them (P.publish): this map's zone joins its list
		else
			local share = P.mergeShare(map)
			P.drawnShare = share
			local placed = P.marksFor(shown, share)
			local dots = P.dotsClear(wk and wk.dots, placed, share)
			-- marks and dots handed to Forever World Map directly (PinsForever.lua): nothing of
			-- them here for it to copy a second time while this map is hidden
			local theirs = P.foreverMarks and P.foreverMarks() and not (map.IsShown and map:IsShown())
			if not spotsOn then dots = NONE end
			if not marksOn then placed = NONE end
			for _, d in ipairs(theirs and NONE or dots) do map:AcquirePin(P.TEMPLATE, "dot", d.x / 100, d.y / 100, d.about) end
			for _, pl in ipairs(theirs and NONE or placed) do
				map:AcquirePin(P.TEMPLATE, "mark", pl.x, pl.y, pl.e)
				n = n + 1
			end
			P.dots = #dots
			if P.auditDue(shown, #placed, #dots) then P.audit(map, shown, placed, dots, share) end
		end
	end
	if P.hideOffers then
		P.hideOffers(map)
		P.settleSoon()
	end
	P.onMap = n
end

-- Fills the mixins from the map's own and adds the provider. -> true when the map takes pins.
function P.joinMap()
	local W = WorldMapFrame
	if provider or not (W and W.AddDataProvider and W.AcquirePin and MapCanvasDataProviderMixin and MapCanvasPinMixin and CreateFromMixins and Mixin) then
		return provider ~= nil
	end
	local mine = {}
	for k, v in pairs(PinMixin) do mine[k] = v end
	Mixin(PinMixin, MapCanvasPinMixin, mine)
	local wash = {}
	for k, v in pairs(WashMixin) do wash[k] = v end
	Mixin(WashMixin, MapCanvasPinMixin, wash)
	-- the map sets mouse pass-through on each pin it makes, and in a fight the game stops that on an
	-- addon's pin (the "blocked from an action" box). Left alone in a fight, as ever otherwise.
	for _, name in ipairs({ "SetPassThroughButtons", "SetPropagateMouseClicks" }) do
		local function calm(self, ...)
			if InCombatLockdown and InCombatLockdown() then return end
			local mt = getmetatable(self)
			local real = mt and type(mt.__index) == "table" and mt.__index[name]
			if real then return real(self, ...) end
		end
		PinMixin[name], WashMixin[name] = calm, calm
	end
	provider = CreateFromMixins(MapCanvasDataProviderMixin)
	provider.RefreshAllData = NR.timed(refresh, "map marks")
	-- zooming changes which marks share a spot: draw again once the share moved a fifth or more
	function provider:OnCanvasScaleChanged()
		local map = self:GetMap()
		if not (map and NR.opt("mapIcons")) then return end
		local s, was = P.mergeShare(map), P.drawnShare
		if not was or math.abs(s - was) > was * 0.2 then self:RefreshAllData() end
	end
	function provider:RemoveAllData()
		local map = self:GetMap()
		map:RemoveAllPinsByTemplate(P.TEMPLATE)
		map:RemoveAllPinsByTemplate(P.WASH_TEMPLATE)
	end
	W:AddDataProvider(provider)
	return true
end

-- ---- the fallback: plain frames on the canvas
local mapPool, washPool, dotPool = {}, {}, {}
local function placeByHand()
	local W = WorldMapFrame
	if not (W and W:IsShown() and W.ScrollContainer and W.ScrollContainer.Child) then return end
	local canvas = W.ScrollContainer.Child
	local shown = W.GetMapID and W:GetMapID()
	local w, h = canvas:GetSize()
	local zoom = 1 / math.max(0.2, canvas:GetScale() or 1)      -- the same size however far you zoom
	local peek = P.peeking()
	local wk = not peek and P.workOn(shown) or { areas = {}, dots = {}, shade = {} }
	local sh = washPool[1]
	if not sh then
		sh = CreateFrame("Frame", nil, canvas)
		sh:SetFrameLevel(1990)
		if sh.EnableMouse then sh:EnableMouse(false) end
		sh:SetAllPoints(canvas)
		washPool[1] = sh
	end
	P.shadeDress(sh, wk, w, h)
	sh:Show()
	local share = P.mergeShare(W)
	local placed = not peek and P.marksFor(shown, share) or {}
	local dots = P.dotsClear(wk.dots, placed, share)
	for i, d in ipairs(dots) do
		local f = dotPool[i]
		if not f then f = P.makeDot(canvas, 1995, true) dotPool[i] = f end
		P.dressDot(f, d.about)
		f:SetScale(zoom)
		f:ClearAllPoints()
		f:SetPoint("CENTER", canvas, "TOPLEFT", (w * d.x / 100) / zoom, -(h * d.y / 100) / zoom)
		f:Show()
	end
	for i = #dots + 1, #dotPool do dotPool[i]:Hide() end
	P.washes, P.dots = wk.shade and #wk.shade or 0, #dots
	local n = 0
	for _, pl in ipairs(placed) do
		n = n + 1
		local f = mapPool[n]
		if not f then f = make(canvas, 2000) mapPool[n] = f end
		paint(f, pl.e, false)
		f:ClearAllPoints()
		f:SetPoint("CENTER", canvas, "TOPLEFT", (w * pl.x) / zoom, -(h * pl.y) / zoom)
		f:SetScale(zoom)
		f:SetFrameLevel(pl.e.now and 2010 or 2000)
		f:Show()
	end
	for k = n + 1, #mapPool do mapPool[k]:Hide() end
	P.onMap = n
	if P.auditDue(shown, #placed, #dots) then P.audit(W, shown, placed, dots, share) end
	if P.hideOffers then P.hideOffers(W) P.settleSoon() end
end

-- ---- the shared map pin library
-- Our marks popped in and out and swam while you dragged Forever World Map.
-- That map can't see a provider's pins directly: it copies them off Blizzard's hidden map,
-- again after every quest change and every ten seconds, and every copy is a pop. What it
-- (and Blizzard's map, and every map addon) reads directly is the shared map pin library,
-- HereBeDragons-Pins-2.0: each icon handed to it with its place, drawn where it belongs
-- however the map moves. So when a copy of the library is loaded (GatherMate2, HandyNotes,
-- TomTom... carry one), the marks and dots go to it, once per change, never per frame. The
-- soft washes stay the map's own pins: they grow and shrink with the map, as places do.
-- Each icon keeps its frame for as long as its mark lives, so a map that reads the list
-- sees the same icon in the same place, not a new one.
P.PUBLISH_WAIT = 0.1                  -- changes come in bursts: the list is made once after them
local libIcons, libSeen = {}, {}      -- [key] = frame, for as long as its mark lives
local wanted = {}                     -- [map] = true: maps whose marks the list carries besides yours
local publishing = false

function P.library()
	if not NR.opt("mapLibrary") then return nil end
	local LS = rawget(_G, "LibStub")
	if type(LS) ~= "table" and type(LS) ~= "function" then return nil end
	local ok, lib = pcall(LS, "HereBeDragons-Pins-2.0", true)
	return ok and type(lib) == "table" and lib.AddWorldMapIconMap and lib.RemoveWorldMapIcon and lib or nil
end

local spare = { [true] = {}, [false] = {} }      -- icons whose mark ended, for the next one: the game never lets a frame go
local function icon(key, dot)
	local f = libIcons[key]
	if not f then
		f = table.remove(spare[dot and true or false]) or dot and P.makeDot(UIParent, 1, true) or make(UIParent, 1)
		libIcons[key] = f
	end
	libSeen[key] = f
	return f
end

-- Hands every mark and dot of your zone, your marks' zones and the maps you looked at to the
-- library. -> how many icons
function P.publish()
	local H = P.library()
	if not H then return 0 end
	for k in pairs(libSeen) do libSeen[k] = nil end
	local n = 0
	if NR.opt("mapIcons") and not P.peeking() then
		local order, zones = {}, {}
		local function add(z) if z and not zones[z] then zones[z] = true order[#order + 1] = z end end
		add(NR.travel and NR.travel.where())
		for _, e in ipairs(fresh()) do add(e.pos[1]) end
		for z in pairs(wanted) do add(z) end
		local frameLevel = "PIN_FRAME_LEVEL_ACTIVE_QUEST"
		for _, z in ipairs(order) do
			local wk = P.workOn(z)
			local placed = P.marksFor(z)
			for _, d in ipairs(P.dotsClear(wk and wk.dots, placed)) do
				local f = icon(("d%d:%.2f:%.2f"):format(z, d.x, d.y), true)
				P.dressDot(f, d.about)
				H:AddWorldMapIconMap(P, f, z, d.x / 100, d.y / 100, 0, "PIN_FRAME_LEVEL_VIGNETTE")
				n = n + 1
			end
			for _, pl in ipairs(placed) do
				local e = pl.e
				local f = icon(("m%d:%s:%s:%s"):format(z, e.kind or "", tostring(e.q or e.npc or e.id or ""), tostring(e.i or e.spot or "")))
				paint(f, e, false)
				H:AddWorldMapIconMap(P, f, z, pl.x, pl.y, 0, frameLevel)
				n = n + 1
			end
		end
	end
	for key, f in pairs(libIcons) do                -- marks that ended leave the list
		if not libSeen[key] then
			H:RemoveWorldMapIcon(P, f)
			f:Hide()
			libIcons[key] = nil
			table.insert(spare[key:sub(1, 1) == "d"], f)
		end
	end
	P.published = n
	return n
end

local publish = NR.timed(function() publishing = false P.publish() end, "map marks")
function P.publishSoon()
	if publishing or not P.library() then return end
	publishing = true
	if C_Timer and C_Timer.After then C_Timer.After(P.PUBLISH_WAIT, publish) else publish() end
end

-- A map you look at (another zone, a cave) joins the list, so its givers show there too.
function P.want(m)
	if not m or wanted[m] then return end
	wanted[m] = true
	P.publishSoon()
end

-- Off: every icon leaves the library (the switch, or no library any more).
function P.unpublish()
	local LS = rawget(_G, "LibStub")
	local ok, H = pcall(LS or error, "HereBeDragons-Pins-2.0", true)
	for key, f in pairs(libIcons) do
		if ok and H and H.RemoveWorldMapIcon then H:RemoveWorldMapIcon(P, f) end
		f:Hide()
		libIcons[key] = nil
	end
	P.published = 0
end

-- ---- only Embertrace's quest marks
-- The game's own quest marks (Blizzard's map, Forever World Map's copies of them, the
-- minimap's) all follow one setting of the game's: Quest Objectives (the questPOI CVar).
-- While Embertrace's marks are on it is turned off, and what it was is kept, so the switch, or
-- Embertrace's marks going off, puts it back exactly. Embertrace steps aside (the game's marks come
-- back) in dungeons and raids, where it draws nothing, and while Questie's own map icons
-- are on. Only a setting changes: no frame of the game's is touched, nothing is blocked in
-- a fight.
-- Questie's options, all of them asked here: does Questie run, with `key` on? One it doesn't have by that name counts as
-- on; without Questie, with it switched off, or while its book isn't open yet, nothing is.
function P.questie(key)
	local Q = rawget(_G, "Questie")
	local db = type(Q) == "table" and rawget(Q, "db")
	local prof = type(db) == "table" and rawget(db, "profile")
	return type(prof) == "table" and next(prof) ~= nil and prof.enabled ~= false and prof[key] ~= false
end
function P.questieMap() return P.questie("enableMapIcons") and P.questie("enableAvailable") end
function P.gameMarksWanted()
	if NakisRoadChar and NakisRoadChar.hidden then return true end      -- the card is closed and our marks with it: somebody's have to show
	if NR.atSixty or not (NR.opt("mapIcons") and NR.opt("onlyOurMarks")) then return true end
	if IsInInstance and IsInInstance() then return true end
	if P.questieMap() then return true end
	if P.foreverWorldMap() then return true end
	return false
end
-- Forever World Map draws only the game's quest objectives:
-- with it loaded the game's marks stay, so its map is never blank.
function P.foreverWorldMap()
	local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or rawget(_G, "IsAddOnLoaded")
	return loaded and loaded("ForeverWorldMap") and true or false
end
local syncQuestPOI
function P.syncGameMarks()
	syncQuestPOI()
	-- the minimap's own quest icons: only when an older version turned some off and they need putting back
	-- (this ran on every map refresh, i.e. after every kill; the list itself is read once after arriving)
	local s = NakisRoadSettings
	if P.syncMiniTracking and s and type(s.miniTrackWas) == "table" then pcall(P.syncMiniTracking) end
end
function syncQuestPOI()
	local get = (C_CVar and C_CVar.GetCVar) or GetCVar
	local set = (C_CVar and C_CVar.SetCVar) or SetCVar
	local c = NakisRoadChar                            -- (each character has its own way of setting it)
	if not (get and set and c) or InCombatLockdown() then return end
	local cur, old = get("questPOI"), NakisRoadSettings.questPOIWas
	if cur == nil then return end
	if old and not c.poiTook then                      -- older versions kept one for all characters: each takes it once
		c.poiTook = true
		if cur == "0" then c.questPOIWas = c.questPOIWas or old end
	end
	if not P.gameMarksWanted() then
		if cur ~= "0" then
			c.questPOIWas = cur
			pcall(set, "questPOI", "0")
		end
	elseif c.questPOIWas then
		if cur == "0" then pcall(set, "questPOI", c.questPOIWas) end
		c.questPOIWas = nil
	end
end
NR.on("PLAYER_REGEN_ENABLED", P.syncGameMarks)      -- what changed in a fight waited for the end of it

-- As you leave, the setting goes back to what it was and is borrowed again at the next login: whoever switches Embertrace
-- off or deletes it still has the game's own quest marks. (What it was stays remembered, for a day the game crashes instead.)
NR.on("PLAYER_LOGOUT", function()
	local get = (C_CVar and C_CVar.GetCVar) or GetCVar
	local set = (C_CVar and C_CVar.SetCVar) or SetCVar
	local was = NakisRoadChar and NakisRoadChar.questPOIWas
	if was and get and set and get("questPOI") == "0" then pcall(set, "questPOI", was) end
end)

-- ---- the game's own "!" for quests you could take
-- On this client the world map draws its own "!" on every quest it offers you (the quest
-- offer pins), and no setting of the game's turns them off: with Embertrace's givers on, each
-- giver wore two marks. While Embertrace's marks stand in for the game's (the same switch as
-- above, and "Quest givers on the maps" on), the game's "!" pins are read, then hidden:
-- what they say (which quest, where) goes onto Embertrace's own mark, so nothing the game knew
-- is lost. Only Hide and Show on the map's own pins, never in a way that blocks a click:
-- a hidden pin takes no mouse. A client without these pins does nothing here.
P.OFFER_TEMPLATE = "QuestOfferPinTemplate"
local hidPins = setmetatable({}, { __mode = "k" })
local function standIn()
	return NR.opt("mapGivers") and not P.gameMarksWanted()
end
P.standIn = standIn

local function eachOffer(W, fn)
	if not (W and W.EnumeratePinsByTemplate) then return false end
	return pcall(function()
		for pin in W:EnumeratePinsByTemplate(P.OFFER_TEMPLATE) do
			local q = rawget(pin, "questID")
			local x, y
			if pin.GetPosition then x, y = pin:GetPosition() end
			fn(pin, type(q) == "number" and q or nil, type(x) == "number" and x or nil, type(y) == "number" and y or nil)
		end
	end)
end

-- Hides the game's offer pins Embertrace can read (so it can stand in for them), or brings back
-- the ones it hid when it steps aside. -> how many are hidden now
function P.hideOffers(W)
	local take, n = standIn(), 0
	eachOffer(W, function(pin, q, x, y)
		if take and q and x and y then
			if pin:IsShown() then pin:Hide() end
			hidPins[pin] = true
			n = n + 1
		elseif hidPins[pin] then
			hidPins[pin] = nil
			pin:Show()
		end
	end)
	P.offersHidden = n
	return n
end

-- Reads the game's offer pins on map `shown` into `offers`. -> true when what they say changed
function P.readOffers(W, shown)
	if not shown then return false end
	local was, got, seen = offers[shown], nil, 0
	if standIn() then
		got = {}
		local ok = eachOffer(W, function(pin, q, x, y)
			seen = seen + 1
			if q and x and y and x >= 0 and x <= 1 and y >= 0 and y <= 1 then
				local name = rawget(pin, "questName")
				got[q] = { math.floor(x * 1000 + 0.5) / 10, math.floor(y * 1000 + 0.5) / 10, type(name) == "string" and name or nil }
			end
		end)
		if not ok or (seen == 0 and not was) then got = was end       -- a client without them: nothing to say
	end
	offers[shown] = got
	P.offersSeen = seen
	local changed = (was == nil) ~= (got == nil)
	if was and got and was ~= got then
		for q, g in pairs(got) do
			local o = was[q]
			if not o or o[1] ~= g[1] or o[2] ~= g[2] then changed = true break end
		end
		for q in pairs(was) do if not got[q] then changed = true break end end
	end
	-- where the game put a giver our data has somewhere else (or nowhere) is kept, so the mark
	-- is right the next time before the map was ever opened, and the data can be mended
	if got and NakisRoadSettings then
		local book = NakisRoadSettings.offers or {}
		NakisRoadSettings.offers = book
		local n = 0
		for _ in pairs(book) do n = n + 1 end
		if not NakisRoadQuestDB and NR.qdb then NR.qdb.load() end
		for q, g in pairs(got) do
			local x, y = giverAt(q, shown, g[1], g[2])
			local far = not x or (x - g[1]) ^ 2 + (y - g[2]) ^ 2 > P.OFFER_FAR * P.OFFER_FAR
			if far then
				if not book[q] and n >= P.OFFERS_KEEP then book[next(book)] = nil n = n - 1 end      -- full: an old one makes room
				if not book[q] then n = n + 1 end
				book[q] = { shown, g[1], g[2] }
			elseif not far then
				book[q] = nil
			end
		end
	end
	return changed
end

-- One frame after the map drew: by then the game's own pins are down too. Read them, and if
-- they say something new, draw Embertrace's once more with it.
local settling = false
local function settle()
	settling = false
	local W = WorldMapFrame
	if not (W and W.IsShown and W:IsShown()) then return end
	local shown = W.GetMapID and W:GetMapID()
	if P.readOffers(W, shown) then
		givers[shown] = nil
		if P.staleMini then P.staleMini() end
		P.placeOnMap()
	end
	P.hideOffers(W)
	if P.auditGame then P.auditGame(W, shown) end
end
settle = NR.timed(settle, "map marks")
function P.settleSoon()
	if settling then return end
	settling = true
	if C_Timer and C_Timer.After then C_Timer.After(0, settle) else settle() end
end

-- Puts the marks on the map now (when it is open): the map's own way, or by hand.
function P.placeOnMap()
	if P.fwm and P.fwm.marks then P.fwm.marks() end      -- Forever World Map gets them directly (PinsForever.lua)
	if provider then
		local W = WorldMapFrame
		if W and W:IsShown() then provider:RefreshAllData() end
		return
	end
	placeByHand()
end

-- Alt down or up with the map open (or just closed while held): draw again, once per change.
local peekWas = false
NR.on("MODIFIER_STATE_CHANGED", NR.timed(function(key)
	if key ~= "LALT" and key ~= "RALT" then return end
	local W = rawget(_G, "WorldMapFrame")
	local open = W ~= nil and W.IsShown ~= nil and W:IsShown()
	if not (open or peekWas) then return end         -- the map is shut and nothing is cleared: nothing to do
	peekWas = P.peeking()
	P.placeOnMap()
	if P.library() then P.publish() end
end, "map marks"))

NR.on("PLAYER_LOGIN", function()
	local W = WorldMapFrame
	if not W then return end
	-- the game's "!" pins hide the moment the map lays one down (no flash before Embertrace's look)
	local M = rawget(_G, "QuestOfferPinMixin")
	if type(M) == "table" and type(M.OnAcquired) == "function" and hooksecurefunc then
		pcall(hooksecurefunc, M, "OnAcquired", function(pin)
			if standIn() and type(rawget(pin, "questID")) == "number" and pin.Hide then
				pin:Hide()
				hidPins[pin] = true
				P.settleSoon()
			end
		end)
	end
	if P.joinMap() then return end
	W:HookScript("OnShow", P.placeOnMap)
	if W.OnMapChanged then hooksecurefunc(W, "OnMapChanged", P.placeOnMap) end
	-- zooming changes the canvas scale and eases over a few frames: place again once per frame while it moves
	local queued = false
	local function soon()
		if queued then return end
		queued = true
		C_Timer.After(0, function() queued = false placeByHand() end)
	end
	if W.OnCanvasScaleChanged then hooksecurefunc(W, "OnCanvasScaleChanged", soon) end
	local sc = W.ScrollContainer
	if sc and sc.HookScript then
		sc:HookScript("OnMouseWheel", function() soon() C_Timer.After(0.3, placeByHand) end)
	end
end)

-- ---------------------------------------------------------------- minimap
local miniPool, near, nearAt = {}, {}, -100
local markAt = {}                     -- where this look put each minimap mark (x1, y1, x2, y2, ...)
P.DOT_CLEAR = 8                       -- units: no work dot this close to a mark on the minimap
local miniDots = {}
local keptGivers, keptDots = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
P.MINI_MERGE = 4                      -- yards: marks closer than this on the minimap share one spot
P.KEEP = 0.5                          -- a mark already on the minimap counts as this much nearer (squared: ~0.7 the distance)
local nearDots, nearDotsAt = {}, nil
-- made once, used every look: a fresh table or sorter each time was garbage every two seconds
local pickGivers, NONE = {}, {}
local function byR(a, b) return a.r < b.r end
local function now() return GetTime and GetTime() or 0 end

-- The minimap's shape, as minimap addons report it (GetMinimapShape, the convention every
-- square-minimap addon follows): which of its four corners are round. A square minimap keeps
-- marks out to its corners; a round one to its rim.
local ROUND = { TL = 1, TR = 1, BL = 1, BR = 1 }
P.SHAPES = {
	ROUND = ROUND, SQUARE = {},
	["CORNER-TOPLEFT"] = { TL = 1 }, ["CORNER-TOPRIGHT"] = { TR = 1 },
	["CORNER-BOTTOMLEFT"] = { BL = 1 }, ["CORNER-BOTTOMRIGHT"] = { BR = 1 },
	["SIDE-LEFT"] = { TL = 1, BL = 1 }, ["SIDE-RIGHT"] = { TR = 1, BR = 1 },
	["SIDE-TOP"] = { TL = 1, TR = 1 }, ["SIDE-BOTTOM"] = { BL = 1, BR = 1 },
	["TRICORNER-TOPLEFT"] = { TL = 1, TR = 1, BL = 1 }, ["TRICORNER-TOPRIGHT"] = { TL = 1, TR = 1, BR = 1 },
	["TRICORNER-BOTTOMLEFT"] = { TL = 1, BL = 1, BR = 1 }, ["TRICORNER-BOTTOMRIGHT"] = { TR = 1, BL = 1, BR = 1 },
}
P.EDGE = 6                            -- marks stay this far inside the minimap's edge
P.DOT_EDGE, P.DOT_EDGE_IN = 6, 16     -- and the small dots this much more (indoors, clear of the zone's words)
P.RIM_ALPHA = 0.85                    -- and only a touch fainter (0.6 read as switched off)
P.RIM_SCALE = 0.8                     -- the step you are on, waiting on the edge, a little smaller

-- Is (x, y), units from the minimap's middle (y up), inside it? And where on its edge
-- does a mark that isn't wait? -> inside, edgeX, edgeY
function P.fit(x, y, half)
	local shape = P.SHAPES[GetMinimapShape and GetMinimapShape() or "ROUND"] or ROUND
	local corner = (y >= 0 and "T" or "B") .. (x >= 0 and "R" or "L")
	local r = half - P.EDGE
	if shape[corner] then
		local d = math.sqrt(x * x + y * y)
		if d <= r then return true, x, y end
		return false, x / d * r, y / d * r
	end
	if math.abs(x) <= r and math.abs(y) <= r then return true, x, y end
	local k = r / math.max(math.abs(x), math.abs(y))
	return false, x * k, y * k
end

-- Places the marks near you. wx, wy: where you stand in world yards.
local still = {}                      -- where the last look placed everything from
local nearR                           -- the minimap's reach when the short list was last made
local auditedAt                       -- the short list the minimap's self-check last looked at
local dotAt = {}                      -- where this look put each minimap dot (x1, y1, x2, y2, ...)
function P.minimapAt(wc, wx, wy)
	if not Minimap then return end
	local radius = NR.minimapRadius()
	local getCVar0 = (C_CVar and C_CVar.GetCVar) or GetCVar
	local facing = (getCVar0 and getCVar0("rotateMinimap") == "1") and (GetPlayerFacing and GetPlayerFacing() or 0) or 0
	if not dirty and still.c == wc and still.x == wx and still.y == wy and still.r == radius and still.f == facing
		and still.g == grow() and now() - nearAt <= P.NEAR_EVERY then
		P.stillSkips = (P.stillSkips or 0) + 1
		return
	end
	still.c, still.x, still.y, still.r, still.f, still.g = wc, wx, wy, radius, facing, grow()
	if not radius or radius <= 0 then
		for _, f in ipairs(miniPool) do f:Hide() end
		for _, f in ipairs(miniDots) do f:Hide() end
		return
	end
	local px = (Minimap:GetWidth() or 140) / 2
	local scale = px / radius
	-- a fresh short list now and then: the marks within three minimap widths (and at once
	-- when you zoom the minimap: what shares a spot depends on how far it sees)
	if now() - nearAt > P.NEAR_EVERY or dirty or nearR ~= radius then
		nearAt, nearR = now(), radius
		for k = #near, 1, -1 do near[k] = nil end
		local reach = (radius * 3) ^ 2
		for _, e in ipairs(fresh()) do
			if e.c == wc and e.x and ((e.x - wx) ^ 2 + (e.y - wy) ^ 2 <= reach or e.now) and (e.now or not P.gameOwnsMini(e)) then
				if e.now then table.insert(near, 1, e) else near[#near + 1] = e end   -- the step you are on always makes the cut
			end
		end
		-- the quests you could take, only those inside the minimap itself and never a crowd
		local map = P.zoneOf(NR.travel and NR.travel.where())
		-- nearest first, a little past the rim, so they slide in from the edge, not pop in
		-- one already showing keeps its place until it is well behind a newcomer (P.KEEP), so
		-- two givers at nearly the same distance don't trade places every look as you walk
		local pick, inside = pickGivers, (radius * 1.5) ^ 2
		for k = #pick, 1, -1 do pick[k] = nil end
		for _, e in ipairs(P.MINI_GAME_MARKS and NONE or P.giversOn(map) or NONE) do
			if e.c == wc and e.x then
				local r = (e.x - wx) ^ 2 + (e.y - wy) ^ 2
				if r <= inside then e.r = keptGivers[e] and r * P.KEEP or r pick[#pick + 1] = e end
			end
		end
		table.sort(pick, byR)
		for k in pairs(keptGivers) do keptGivers[k] = nil end
		for k = 1, math.min(#pick, P.MINI_GIVERS) do near[#near + 1] = pick[k] keptGivers[pick[k]] = true end
		for k = #pick, 1, -1 do pick[k] = nil end          -- hold no givers between looks
		-- one mark to a spot: a person with two
		-- quests, or your step and another quest of the same person, shared one spot as two
		-- marks. The first (your step, then the road, then the nearest giver) keeps it; the
		-- rest ride along in its tooltip, as on the world map.
		-- "One spot" is most of a mark's own width on the minimap as it is zoomed now (never
		-- under P.MINI_MERGE yards): two people a few steps apart drew two marks half on top
		-- of each other when the minimap was zoomed out.
		local gap = math.max(P.MINI_MERGE, P.SIZE.mini.road * grow() * P.TOUCH / scale)
		gap = gap * gap
		local k = 1
		for _, e in ipairs(near) do e.miniMore = nil end
		while k <= #near do
			local e, host = near[k], nil
			for j = 1, k - 1 do
				local h = near[j]
				if h.x and e.x and (h.x - e.x) ^ 2 + (h.y - e.y) ^ 2 < gap then host = h break end
			end
			if host then
				host.miniMore = host.miniMore or {}
				host.miniMore[#host.miniMore + 1] = e
				table.remove(near, k)
			else
				k = k + 1
			end
		end
	end
	local getCVar = (C_CVar and C_CVar.GetCVar) or GetCVar
	local rotate = getCVar and getCVar("rotateMinimap") == "1"
	local f0 = rotate and -(GetPlayerFacing and GetPlayerFacing() or 0) or 0
	local cf, sf = math.cos(f0), math.sin(f0)
	local n = 0
	for _, e in ipairs(near) do
		if n >= P.MINI_MAX then break end
		local east, north = -(e.y - wy), e.x - wx
		if rotate then east, north = east * cf - north * sf, east * sf + north * cf end
		local x, y = east * scale, north * scale
		local inside, ex, ey = P.fit(x, y, px)
		if (inside or e.now) and not (inside and P.gameOwnsMini(e)) then
			n = n + 1
			local f = miniPool[n]
			-- level: just over the map, under the buttons other addons put round it
			if not f then f = make(Minimap, (Minimap:GetFrameLevel() or 1) + 5) miniPool[n] = f end
			if f.e ~= e or f.wasNow ~= e.now then
				paint(f, e, true) f.wasNow = e.now
				f:SetFrameLevel((Minimap:GetFrameLevel() or 1) + (e.now and 6 or 5))   -- the step you are on, and its number, over its neighbours
			end
			f.more = e.miniMore or NONE
			if not inside then x, y = ex, ey end                -- the step you are on waits on the edge
			local s = inside and 1 or P.RIM_SCALE                 -- smaller and fainter there, as a hint
			f:SetAlpha(inside and 1 or P.RIM_ALPHA)
			if f.SetScale then f:SetScale(s) end
			f:ClearAllPoints()
			f:SetPoint("CENTER", Minimap, "CENTER", x / s, y / s)
			f:Show()
			if e.now then P.miniX, P.miniY = x, y end
			markAt[2 * n - 1], markAt[2 * n] = x, y
		end
	end
	for k = n + 1, #miniPool do miniPool[k]:Hide() end
	P.onMini = n
	-- the nearest spots of your quests' work, small and under the marks: every spot of the
	-- zone, nearest first, the short list made again with the marks' (so none blink in and out)
	if nearDotsAt ~= nearAt then
		nearDotsAt = nearAt
		for k = #nearDots, 1, -1 do nearDots[k] = nil end
		local wk = P.workOn(P.zoneOf(NR.travel and NR.travel.where()))
		local reach = (radius * 3) ^ 2
		for _, d in ipairs(wk and wk.spots or NONE) do
			if d.c == wc and d.wx then
				local r = (d.wx - wx) ^ 2 + (d.wy - wy) ^ 2
				if r <= reach then d.r = keptDots[d] and r * P.KEEP or r nearDots[#nearDots + 1] = d end
			end
		end
		table.sort(nearDots, byR)
		for k in pairs(keptDots) do keptDots[k] = nil end
		for k = 1, math.min(#nearDots, P.MINI_DOTS) do keptDots[nearDots[k]] = true end
	end
	local used = 0
	-- indoors the map is small and the zone's words sit on its rim:
	-- fewer dots, and all of them kept further in from the edge
	local inside = IsIndoors and IsIndoors()
	local most = inside and math.floor(P.MINI_DOTS / 2) or P.MINI_DOTS
	local room = px - (inside and P.DOT_EDGE_IN or P.DOT_EDGE)
	-- how near a dot may sit to a mark, and to another dot, before it reads as one smudge
	local g = grow()
	local clear = math.max(P.DOT_CLEAR, (P.SIZE.mini.road + P.SIZE.mini.dot) / 2 * g * P.TOUCH)
	local apart = P.SIZE.mini.dot * g * P.TOUCH
	clear, apart = clear * clear, apart * apart
	for _, d in ipairs(nearDots) do
		if used >= most then break end
		if d.c == wc and d.wx then
			local east, north = -(d.wy - wy), d.wx - wx
			if rotate then east, north = east * cf - north * sf, east * sf + north * cf end
			local x, y = east * scale, north * scale
			local underMark = false                          -- a dot under a mark reads as a second icon: the mark says it
			for m = 1, n do
				local mx, my = markAt[2 * m - 1], markAt[2 * m]
				if (mx - x) ^ 2 + (my - y) ^ 2 < clear then underMark = true break end
			end
			for m = 1, underMark and 0 or used do          -- nor on top of a dot already down
				local dx, dy = dotAt[2 * m - 1], dotAt[2 * m]
				if (dx - x) ^ 2 + (dy - y) ^ 2 < apart then underMark = true break end
			end
			if not underMark and P.fit(x, y, room) then
				used = used + 1
				dotAt[2 * used - 1], dotAt[2 * used] = x, y
				local f = miniDots[used]
				if not f then f = P.makeDot(Minimap, (Minimap:GetFrameLevel() or 1) + 4, true) miniDots[used] = f end
				if f.about ~= d.about or f.grown ~= g then P.dressDot(f, d.about, true) f.grown = g end
				f:ClearAllPoints()
				f:SetPoint("CENTER", Minimap, "CENTER", x, y)
				f:Show()
			end
		end
	end
	for k = used + 1, #miniDots do miniDots[k]:Hide() end
	P.onMiniDots = used
	if P.auditMini and auditedAt ~= nearAt then
		auditedAt = nearAt                               -- once per short list, not per frame
		P.auditMini(n, used, markAt, dotAt)
	end
end

-- Smooth marks: the minimap glides every frame, so the
-- marks must too, or they step behind it five times a second. The look below still runs on a
-- timer (where you are on the map, what is near); between looks a frame watcher reads the
-- game's own position (UnitPosition: numbers, no table made) and places the marks again only
-- when you moved or turned. Standing still costs one compare a frame. It follows only once a
-- look has seen the game's position agree with the map's to a few yards (P.trusted), so a
-- client that keeps it another way just keeps the timer.
local follow = CreateFrame and CreateFrame("Frame") or nil
local lookC, lookInst
P.trusted = false
local function stopFollowing()
	P.trusted = false
	if follow then follow:Hide() end
end
local function hideMini()
	for _, f in ipairs(miniPool) do f:Hide() end
	for _, f in ipairs(miniDots) do f:Hide() end
	still.c = nil
	stopFollowing()
end
function P.followFrame()
	if not (P.trusted and UnitPosition) then return end
	if dirty and NR.later("minimap") then return end      -- (the marks are to be found again: in a frame that has room for it)
	local a, b, _, inst = UnitPosition("player")
	if not a or inst ~= lookInst then return end
	P.minimapAt(lookC, a, b)
	P.followed = (P.followed or 0) + 1
end
-- Your world spot straight from the game (numbers, no table), once a look has trusted it.
-- The arrow asks this ten times a second instead of the map calls, which make tables.
function P.gameSpot()
	if not (P.trusted and UnitPosition) then return end
	local a, b, _, inst = UnitPosition("player")
	if a and inst == lookInst then return lookC, a, b end
end
if follow then
	follow:Hide()
	follow:SetScript("OnUpdate", NR.timed(P.followFrame, "minimap marks"))
end

local tick
local questieOn, platesOn = false, false
tick = NR.timed(function()
	C_Timer.After(NR.city and P.TICK_CITY or P.TICK, tick)
	-- Questie's map icons switched on or off while you play: our givers step back or return at once
	if P.questieMap() ~= questieOn then questieOn = not questieOn P.forget(true, true) end
	if P.questie("nameplateEnabled") ~= platesOn then platesOn = not platesOn NR.plates.retag() end      -- ... and its marks on nameplates
	if not NR.opt("mapIcons") or not (Minimap and Minimap:IsVisible()) then return hideMini() end
	local map, mx, my = NR.travel.where()
	local wc, wx, wy
	if map then wc, wx, wy = NR.travel.world(map, mx, my) end
	if not wx then return hideMini() end                -- no place given (dungeons): nothing lingers
	local a, b, _, inst
	if UnitPosition then a, b, _, inst = UnitPosition("player") end
	if a and b and math.abs(a - wx) + math.abs(b - wy) <= P.TRUST_YARDS then
		lookC, lookInst, P.trusted = wc, inst, true
		if follow then follow:Show() end
		P.minimapAt(wc, a, b)                             -- the same clock the frames use, so no step back
	else
		stopFollowing()
		P.minimapAt(wc, wx, wy)
	end
end, "minimap marks")
P.minimapTick = function() return tick() end

NR.on("PLAYER_ENTERING_WORLD", function()
	P.syncGameMarks()                                   -- in and out of dungeons
	if P.settle then P.settle() end
	P.publishSoon()
	if P.started then return end
	P.started = true
	C_Timer.After(1, tick)
end)

-- The arrow used to place the one minimap pin itself; the marks now look after themselves.
function P.minimap() end
function P.hideMinimap() end

function P.staleMini() nearAt = -100 end

-- The quest givers open to you hang on WHICH quests you carry and your level, never on a count:
-- a kill keeps them (fight hitches: every kill worked out the map's givers again).
local giversFor
local function giversKey()
	return (NR.questSetStamp and NR.questSetStamp() or 0) .. ":" .. (UnitLevel and UnitLevel("player") or 0)
end
-- keepWork: only the step moved (a step done, a detour, a mark clicked). Where each quest's
-- work lies on a map comes from the quest log alone, so the washes and dots worked out for it
-- stand; only the marks are drawn again. Working them all out again on every step was most of
-- the map's garbage and its 13 to 24 ms hiccup when a mark was clicked.
-- keepGivers: a quests batch or a step: the givers stand while the quests you carry and your
-- level are the same.
function P.forget(keepWork, keepGivers)
	dirty = true
	if keepWork ~= true then P.forgetWork() end
	local key = giversKey()
	if keepGivers ~= true or key ~= giversFor then
		giversFor = key
		for k in pairs(givers) do givers[k] = nil end
	end
	nearAt = -100
	P.placeOnMap()
	if P.library() then P.publishSoon() elseif next(libIcons) then P.unpublish() end
	P.syncGameMarks()
end
function P.forgetWork() for k in pairs(work) do work[k] = nil end end

-- Every kill counted on a
-- quest threw all the work away, washes and spots, to be worked out again. They change only
-- when a quest joins or leaves, or an objective or a quest is finished: kept otherwise (the
-- tooltips read the counts live, P.workTip).
local workShape, shapeBuf, EMPTY = nil, {}, {}
local function workKey()
	local n = 0
	for k = 1, QL.GetNumQuestLogEntries and QL.GetNumQuestLogEntries() or 0 do
		local info = QL.GetInfo and QL.GetInfo(k)
		local q = info and not info.isHeader and info.questID
		if q then
			n = n + 1 shapeBuf[n] = q
			n = n + 1 shapeBuf[n] = finished(q) and "c" or "o"
			for _, o in ipairs(QL.GetQuestObjectives and QL.GetQuestObjectives(q) or EMPTY) do
				n = n + 1 shapeBuf[n] = o.finished and "1" or "0"
			end
		end
	end
	for k = #shapeBuf, n + 1, -1 do shapeBuf[k] = nil end
	return table.concat(shapeBuf, ",", 1, n)
end
NR.onBatch("quests", function()
	local key = workKey()
	P.forget(key == workShape, true)
	workShape = key
end)
NR.on("ZONE_CHANGED_NEW_AREA", function() P.forget() end)
NR.on("PLAYER_LEVEL_UP", function() P.forget() end)
G.follow(function()
	P.syncNumbers()
	P.forget(true, true)
end)

-- ---------------------------------------------------------------- the marks check themselves
-- Every time the maps are drawn the marks are checked against the game as it is that moment,
-- and the tally is kept (NakisRoadPerf.pins, numbers and quest ids only), so "are the marks
-- right" can be answered from the file without a screenshot:
--   noPicture  a mark or dot whose kind found no picture
--   overlaps   two of Embertrace's marks or dots drawn on top of each other
--   stale      a mark for something that is no longer true: a pickup for a quest you have
--              or did, a hand-in for a quest that isn't finished, work for a finished one
--   game       the game's own quest marks still showing while Embertrace's stand in for them
-- /ember pins prints it. A new version starts a fresh tally.
P.AUDIT_NOTES = 12
local function tally()
	NakisRoadPerf = NakisRoadPerf or {}
	local a = NakisRoadPerf.pins
	if type(a) ~= "table" or a.version ~= NR.version then
		a = { version = NR.version, looks = 0, marks = 0, dots = 0, noPicture = 0, overlaps = 0, stale = 0,
		      mini = { looks = 0, marks = 0, dots = 0, overlaps = 0 }, game = {}, givers = {}, notes = {} }
		NakisRoadPerf.pins = a
	end
	return a
end
P.tally = tally
local function jot(a, text)
	for _, t in ipairs(a.notes) do if t == text then return end end
	if #a.notes < P.AUDIT_NOTES then a.notes[#a.notes + 1] = text end
end

local function staleMark(e)
	local q = e.q
	if not q then return false end
	if e.kind == "accept" or e.kind == "give" then return inLog(q) or (QL.IsQuestFlaggedCompleted and QL.IsQuestFlaggedCompleted(q)) or false end
	if e.kind == "turnin" then return not (inLog(q) and finished(q)) end
	return not inLog(q) or finished(q)
end
P.staleMark = staleMark

local function roleOf(e)
	if e.kind == "do" then return doRole(e) end
	if e.kind == "give" and e.rep then return "repeats" end
	return ROLE[e.kind]
end

-- It compares every mark with every other, so not on each draw: a map as it was looked at a minute ago is left alone.
P.AUDIT_EVERY = 60
local dueMap, dueN, dueAt
function P.auditDue(shown, marks, dots)
	local n, t = marks * 10000 + dots, GetTime()
	if dueMap == shown and dueN == n and t - dueAt < P.AUDIT_EVERY then return false end
	dueMap, dueN, dueAt = shown, n, t
	return true
end
-- placed: { {x, y (0-1), e}, ... }, dots: { {x, y (0-100), about}, ... }, as just drawn on `shown`
function P.audit(map, shown, placed, dots, share)
	local a = tally()
	a.looks = a.looks + 1
	a.when = date and date("%Y-%m-%d %H:%M") or nil
	a.marks, a.dots = a.marks + #placed, a.dots + #(dots or {})
	local sc = map and rawget(map, "ScrollContainer")
	local ok, w = pcall(function() return sc:GetWidth() end)
	w = ok and type(w) == "number" and w > 0 and w or nil
	local g = grow(false)
	local function wide(size) return w and size * g * P.TOUCH / w or 0 end
	local dotSize = P.SIZE.map.dot
	for k, pl in ipairs(placed) do
		local e = pl.e
		if not resolve(roleOf(e) or "") then a.noPicture = a.noPicture + 1 jot(a, ("no picture: %s quest %s"):format(tostring(e.kind), tostring(e.q))) end
		if staleMark(e) then a.stale = a.stale + 1 jot(a, ("stale %s: quest %s on map %s"):format(tostring(e.kind), tostring(e.q), tostring(shown))) end
		for _, o in ipairs(e.more or {}) do
			if staleMark(o) then a.stale = a.stale + 1 jot(a, ("stale %s: quest %s on map %s"):format(tostring(o.kind), tostring(o.q), tostring(shown))) end
		end
		local mine = P.SIZE.map[tier(e)]
		for j = k + 1, #placed do
			local o = placed[j]
			local near = wide((mine + P.SIZE.map[tier(o.e)]) / 2)
			if (pl.x - o.x) ^ 2 + (pl.y - o.y) ^ 2 < near * near then
				a.overlaps = a.overlaps + 1
				jot(a, ("overlap on map %s: %s %s and %s %s"):format(tostring(shown), tostring(e.kind), tostring(e.q), tostring(o.e.kind), tostring(o.e.q)))
			end
		end
		for _, d in ipairs(dots or {}) do
			local near = wide((mine + dotSize) / 2)
			if (pl.x - d.x / 100) ^ 2 + (pl.y - d.y / 100) ^ 2 < near * near then
				a.overlaps = a.overlaps + 1
				jot(a, ("dot under a mark on map %s: quest %s under %s %s"):format(tostring(shown), tostring(d.about and d.about.q), tostring(e.kind), tostring(e.q)))
			end
		end
	end
	local near = wide(dotSize)
	for k, d in ipairs(dots or {}) do
		local ab = d.about or {}
		if not resolve(ab.role or DOT_ROLE[ab.tone] or "reach") then a.noPicture = a.noPicture + 1 end
		local objs = ab.q and QL.GetQuestObjectives and QL.GetQuestObjectives(ab.q)
		local o = objs and ab.idx and objs[ab.idx]
		if ab.q and (not inLog(ab.q) or finished(ab.q) or (o and o.finished)) then
			a.stale = a.stale + 1
			jot(a, ("stale dot: quest %s objective %s on map %s"):format(tostring(ab.q), tostring(ab.idx), tostring(shown)))
		end
		for j = k + 1, #dots do
			local o2 = dots[j]
			if ((d.x - o2.x) / 100) ^ 2 + ((d.y - o2.y) / 100) ^ 2 < near * near then
				a.overlaps = a.overlaps + 1
				jot(a, ("two dots on one spot on map %s: quests %s and %s"):format(tostring(shown), tostring(ab.q), tostring(o2.about and o2.about.q)))
			end
		end
	end
	return a
end

-- The game's own quest marks on the map while Embertrace's stand in for them: how many of each
-- kind were still showing at the worst look, and how Embertrace's givers compare with the game's.
P.GAME_TEMPLATES = { "QuestPinTemplate", "QuestBlobPinTemplate", "QuestOfferPinTemplate" }
function P.auditGame(W, shown)
	if not (W and W.EnumeratePinsByTemplate) or P.gameMarksWanted() then return end
	local a = tally()
	for _, t in ipairs(P.GAME_TEMPLATES) do
		local n = 0
		pcall(function()
			for pin in W:EnumeratePinsByTemplate(t) do
				if pin.IsShown and pin:IsShown() and (not pin.GetAlpha or pin:GetAlpha() > 0) then n = n + 1 end
			end
		end)
		-- the game keeps one blob canvas on every map; it paints only the quest you point at in
		-- its quest list, so one alone is not a mark showing
		if t == "QuestBlobPinTemplate" then n = math.max(0, n - 1) end
		if n > (a.game[t] or 0) then a.game[t] = n end
		if n > 0 then jot(a, ("the game's %s still showing on map %s: %d"):format(t, tostring(shown), n)) end
	end
	local live = shown and offers[shown]
	if live then
		local gv, both, onlyGame, onlyOurs, moved = a.givers, 0, 0, 0, 0
		if not NakisRoadQuestDB and NR.qdb then NR.qdb.load() end
		for q, g in pairs(live) do
			local x, y = giverAt(q, shown, g[1], g[2])
			if x then
				both = both + 1
				if (x - g[1]) ^ 2 + (y - g[2]) ^ 2 > P.OFFER_FAR * P.OFFER_FAR then moved = moved + 1 end
			else
				onlyGame = onlyGame + 1
			end
		end
		for _, e in ipairs(givers[shown] or {}) do if not live[e.q] then onlyOurs = onlyOurs + 1 end end
		gv[shown] = { both = both, game = onlyGame, ours = onlyOurs, moved = moved }
	end
end

-- The minimap, as the last look placed it: marks and dots drawn on top of each other.
function P.auditMini(n, used, markAt, dotAt)
	local a = tally().mini
	a.looks, a.marks, a.dots = a.looks + 1, a.marks + n, a.dots + used
	local g = grow()
	local mm = (P.SIZE.mini.give * g * P.TOUCH) ^ 2             -- the smallest marks: anything nearer truly overlaps
	local md = ((P.SIZE.mini.give + P.SIZE.mini.dot) / 2 * g * P.TOUCH) ^ 2
	local dd = (P.SIZE.mini.dot * g * P.TOUCH) ^ 2
	local hits = 0
	for i = 1, n do
		local x, y = markAt[2 * i - 1], markAt[2 * i]
		for j = i + 1, n do
			if (x - markAt[2 * j - 1]) ^ 2 + (y - markAt[2 * j]) ^ 2 < mm then hits = hits + 1 end
		end
		for j = 1, used do
			if (x - dotAt[2 * j - 1]) ^ 2 + (y - dotAt[2 * j]) ^ 2 < md then hits = hits + 1 end
		end
	end
	for i = 1, used do
		for j = i + 1, used do
			if (dotAt[2 * i - 1] - dotAt[2 * j - 1]) ^ 2 + (dotAt[2 * i] - dotAt[2 * j]) ^ 2 < dd then hits = hits + 1 end
		end
	end
	a.overlaps = a.overlaps + hits
	P.miniOverlaps = hits
	return hits
end

-- /ember pins: what the maps should be showing right now, and why anything isn't.
function P.report()
	local out = {}
	local function say(t) out[#out + 1] = t end
	if not NR.opt("mapIcons") then say("map marks are off (Settings, Quests on the maps)") end
	local map, mx, my = NR.travel and NR.travel.where()
	local zone = P.zoneOf(map)
	say(("you are on map %s%s"):format(tostring(map), zone ~= map and (" (zone " .. tostring(zone) .. ")") or ""))
	if not map then say("the game gives no position here, so the minimap marks hide") end
	local marks = fresh()
	local kinds = {}
	for _, e in ipairs(marks) do
		local k = e.now and "now" or e.extra or e.kind
		kinds[k] = (kinds[k] or 0) + 1
	end
	local parts = {}
	for k, n in pairs(kinds) do parts[#parts + 1] = k .. " " .. n end
	table.sort(parts)
	say(("route marks: %d (%s)"):format(#marks, #parts > 0 and table.concat(parts, ", ") or "none"))
	local cur
	if G.current then cur = select(2, G.current()) end
	local step = G.route and cur and G.route.steps[cur]
	local nowMark
	for _, e in ipairs(marks) do if e.now then nowMark = e end end
	if step and not nowMark then
		say(step.q and ("your step has no mark: %s"):format(not (step.pos and step.pos[1]) and "no spot known for it"
			or "it isn't a pickup, hand-in or quest work, or that part is done") or "your step is not a quest, so it has no mark")
	end
	local wk = P.workOn(zone)
	say(("work spots on this zone: %d (world map shows %d, minimap the %d nearest)"):format(wk and #wk.spots or 0, wk and #wk.dots or 0, P.MINI_DOTS))
	if not NR.opt("mapAreas") then say("work dots are off (Settings, Where the work is)") end
	local gv = P.giversOn(zone)
	say(("quests you could take here: %d%s"):format(gv and #gv or 0, NR.opt("mapGivers") and "" or " (off in Settings)"))
	say(("on the minimap now: %d marks, %d dots; on the world map last time: %d marks (%d merged into others)")
		:format(P.onMini or 0, P.onMiniDots or 0, P.onMap or 0, P.merged or 0))
	say(("size: world map %.2fx, minimap %.2fx (Settings, Sizes)"):format(grow(false), grow(true)))
	local a = NakisRoadPerf and NakisRoadPerf.pins
	if type(a) == "table" and a.version == NR.version then
		say(("checked %d map looks and %d minimap looks: %d on top of each other (minimap %d), %d stale, %d without a picture")
			:format(a.looks or 0, a.mini and a.mini.looks or 0, a.overlaps or 0, a.mini and a.mini.overlaps or 0, a.stale or 0, a.noPicture or 0))
		local left = {}
		for t, n in pairs(a.game or {}) do if n > 0 then left[#left + 1] = ("%s %d"):format(t, n) end end
		table.sort(left)
		say(#left > 0 and ("the game's own quest marks still showing: " .. table.concat(left, ", ")) or "none of the game's own quest marks were showing")
		for _, t in ipairs(a.notes or {}) do say("  " .. t) end
	end
	return out
end

-- /ember who: what is drawn on the minimap, frame by frame: its name, the picture it wears (a file or an atlas
-- name; an addon's folder shows in the path) and whether it is one of Embertrace's own marks. A second
-- pair of "?" marks on the minimap that no switch of ours turned off; this says whose they are, without guessing.
local function safe(f, ...)
	local ok, a, b, c = pcall(f, ...)
	if ok then return a, b, c end
end

local function scanMinimap()
	if not Minimap then return nil end
	local out, seen, mine = {}, {}, 0
	local function pic(r)
		local at = r.GetAtlas and safe(r.GetAtlas, r)
		if type(at) == "string" and at ~= "" then return "atlas " .. at end
		local t = r.GetTexture and safe(r.GetTexture, r)
		if t ~= nil and t ~= "" then return tostring(t) end
	end
	local function nameOf(f)
		return (f.GetName and safe(f.GetName, f)) or (f.GetDebugName and safe(f.GetDebugName, f)) or "(no name)"
	end
	local function walk(f, depth)
		if seen[f] or #out >= 60 then return end
		seen[f] = true
		local isMine = type(f) == "table" and (type(rawget(f, "e")) == "table" or type(rawget(f, "about")) == "table")
		for _, r in ipairs({ safe(f.GetRegions, f) }) do
			if safe(r.IsShown, r) and safe(r.GetObjectType, r) == "Texture" then
				local w, h = safe(r.GetSize, r)
				local p = pic(r)
				if p and type(w) == "number" and type(h) == "number" and w > 0 and w <= 48 and h <= 48 and not p:find("Minimap\\", 1, true) then
					if isMine then mine = mine + 1 end
					out[#out + 1] = ("  %s%s  %dx%d  %s"):format(isMine and "[Embertrace] " or "", nameOf(f), w, h, p)
				end
			end
		end
		if depth < 3 then
			for _, c in ipairs({ safe(f.GetChildren, f) }) do walk(c, depth + 1) end
		end
	end
	walk(Minimap, 0)
	return out, mine
end

-- ---- the game's own quest "?" on the minimap
-- Not an addon's: every enabled addon was read, and none puts a quest picture on the minimap. The
-- game's minimap draws icons of its own (nodes, party members, "quest spots": DaylightUI's icon scale resizes
-- them), as the engine, so no frame of ours can see them, and the questPOI setting above does not reach them.
-- The one switch the game gives for what its minimap draws is the tracking list (the magnifier). While Embertrace's
-- marks stand in for the game's, every tracking entry named for quests is turned off and remembered, and turned
-- back on when Embertrace steps aside or the switch goes off, as questPOI is. What the list held, and what small
-- pictures the minimap's frames held, is kept in NakisRoadPerf.native, so a doubled mark can be read from the
-- file whatever this guess did.
local function trackingList()
	local M = rawget(_G, "C_Minimap")
	if type(M) ~= "table" or type(M.GetNumTrackingTypes) ~= "function" or type(M.GetTrackingInfo) ~= "function" then return nil end
	local n = safe(M.GetNumTrackingTypes)
	if type(n) ~= "number" then return nil end
	local list = {}
	for i = 1, math.min(n, 60) do
		local info = safe(M.GetTrackingInfo, i)
		if type(info) == "table" then
			list[#list + 1] = { i = i, name = tostring(info.name or ""), active = info.active and true or false,
				type = info.type, sub = info.subType, spell = info.spellID }
		end
	end
	return list, M
end

local function isQuestEntry(t)
	return t.name:lower():find("quest", 1, true) ~= nil
end

function P.syncMiniTracking()
	local list, M = trackingList()
	if not (list and NakisRoadSettings and type(M.SetTracking) == "function") then return end
	local s = NakisRoadSettings
	-- 0.50.73 turned the quest entries off while Embertrace stood in; in the game that changed nothing (the game's
	-- minimap "!" and "?" are not on that list), so now it only puts back what it turned off, and reads the list.
	local stands = false
	local off = {}
	if stands then
		for _, t in ipairs(list) do
			if t.active and isQuestEntry(t) and pcall(M.SetTracking, t.i, false) then
				s.miniTrackWas = s.miniTrackWas or {}
				s.miniTrackWas[t.name] = true
				t.active = false
				off[#off + 1] = t.name
			end
		end
	elseif type(s.miniTrackWas) == "table" then
		for _, t in ipairs(list) do
			if s.miniTrackWas[t.name] and not t.active and pcall(M.SetTracking, t.i, true) then t.active = true end
		end
		s.miniTrackWas = nil
	end










	return off
end

-- once the minimap has settled after arriving: keep what small pictures its frames hold (as /ember who shows them)
local function keepPictures()










end
function P.settle()
	if not C_Timer then return end
	C_Timer.After(3, function() safe(P.syncMiniTracking) end)     -- the client fills its tracking list late
	C_Timer.After(8, function() safe(keepPictures) end)
	C_Timer.After(45, function() safe(keepPictures) end)      -- and once the marks are surely down
end

function P.who()
	if not Minimap then NR.say("no minimap to look at") return end
	local out, mine = scanMinimap()
	NR.say(("what is drawn on the minimap (small pictures only; %d are Embertrace's own marks):"):format(mine))
	for _, line in ipairs(out) do print(line) end
	if #out == 0 then print("  nothing small is showing") end
	local list = trackingList()
	if list then
		local on = {}
		for _, t in ipairs(list) do if t.active then on[#on + 1] = t.name end end
		print("  the minimap's tracking is on for: " .. (#on > 0 and table.concat(on, ", ") or "nothing"))
	end
	print("  the game's own quest icons on the minimap are drawn by the game, so no frame can show them here.")
end

local olderIcons = SlashCmdList.NAKISROAD
SlashCmdList.NAKISROAD = function(msg)
	local cmd = ((msg or ""):match("^%s*(%S*)") or ""):lower()
	if cmd == "who" then P.who() return end
	if cmd == "pins" or cmd == "marks" then
		NR.say("map marks:")
		for _, line in ipairs(P.report()) do print("  " .. line) end
		return
	end
	if olderIcons then olderIcons(msg) end
end
