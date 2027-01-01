-- Embertrace: quest lines on the game's own tooltips.
--
-- Hover a mob, a person or an object and, under the game's own lines:
--   a mob your quest needs:        Into the Wild, then 3/8 Boar slain   (and "drops 40%")
--   a person to hand a quest in:   Hand in: Into the Wild
--   a person with a quest for you: Quest: Into the Wild                (only quests open to you)
-- What is needed comes from your quest log; who drops or is what comes from the spawn data
-- (GPL, NakisEmber_Spawns) and who gives and takes from the quest database (GPL,
-- NakisEmber_QuestDB). The lookup tables are built once per quest-log change, never per hover,
-- and a line the game already shows is not said twice.
local _, NR = ...
if NR.twin then return end
local T = {}
NR.questTips = T

local QL = NR.questLog
local byNpc, byObj, takers = nil, nil, nil      -- [id] = { lines }, built on first hover after a change
local byItem = nil                               -- [item name, lower case] = quest titles it is for

local function secret(v) return issecretvalue and issecretvalue(v) end
local function public(t) return type(t) == "table" and not secret(t) and not (issecrettable and issecrettable(t)) end
local partyOf = setmetatable({}, { __mode = "k" })      -- tooltip data -> the game's party rows by quest title (see gather)

-- The inks. A tooltip is the game's own dark box under every theme, so these are the light four:
-- names in their own colour, figures bright, the rest quiet.
local QUEST, WHO, ITEM, TEXT, QUIET = { 1, 0.66, 0.31 }, { 0.56, 0.77, 0.96 }, { 0.78, 0.66, 0.94 }, { 0.96, 0.93, 0.88 }, { 0.72, 0.68, 0.62 }
local PCT = "|cffb8ad9e"
local function ink(c, t) return NR.hex(c) .. t .. "|r" end
local function put(tip, t, c) tip:AddLine(t, c[1], c[2], c[3]) end

-- "Creature-0-1-2-3-4-<id>-<spawn>" -> id
function T.idOf(guid)
	if type(guid) ~= "string" or secret(guid) then return end
	local kind, id = guid:match("^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")
	if not kind then return end
	return tonumber(id), kind
end

local function add(t, id, line)
	if not id then return end
	t[id] = t[id] or {}
	local l = t[id]
	for _, x in ipairs(l) do
		if x == line or (x.q and x.q == line.q and x.i == line.i) or (x.hand and x.hand == line.hand) then return end
	end
	l[#l + 1] = line
end

local function build()
	byNpc, byObj, takers, byItem = {}, {}, {}, {}
	if not (QL.GetNumQuestLogEntries and QL.GetInfo) then return end
	for k = 1, QL.GetNumQuestLogEntries() or 0 do
		local info = QL.GetInfo(k)
		local q = info and not info.isHeader and not info.isHidden and info.questID
		if q then
			local title = info.title or (QL.GetTitleForQuestID and QL.GetTitleForQuestID(q)) or "your quest"
			-- who takes it: the database's taker, said only once the quest is ready (read at hover)
			local r = NR.qdb and NakisRoadQuestDB and NR.qdb.get(q)
			if r and r.taker and r.taker.id then
				add(r.taker.kind == "object" and byObj or takers, r.taker.id, { hand = q, title = title })
			end
			-- an item a quest asks for ("Kodo Bone: 3/10"), or the one it hands you to use: which quest it is for
			if QL.GetQuestObjectives then
				for _, o in ipairs(QL.GetQuestObjectives(q) or {}) do
					local t = o.type == "item" and type(o.text) == "string" and not secret(o.text) and o.text
					local name = t and NR.goalItem(t)
					if name and name ~= "" then add(byItem, name:lower(), title) end
				end
			end
			local li = GetQuestLogSpecialItemInfo and QL.GetLogIndexForQuestID and QL.GetLogIndexForQuestID(q)
			local link = li and GetQuestLogSpecialItemInfo(li)
			local used = type(link) == "string" and link:match("%[(.-)%]")
			if used then add(byItem, used:lower(), title) end
			-- who or what each objective is about; its count and whether it is done are read at hover
			if NR.spawnRefs and QL.GetQuestObjectives then
				for i in ipairs(QL.GetQuestObjectives(q) or {}) do
					for _, ref in ipairs(NR.spawnRefs(q, i)) do
						local w = { q = q, i = i, rate = ref.rate, title = title, npc = ref.kind == "npc" and ref.id or nil }
						if ref.kind == "npc" then add(byNpc, ref.id, w)
						elseif ref.kind == "object" then add(byObj, ref.id, w) end
					end
				end
			end
		end
	end
end
T.build = build

function T.forget() byNpc, byObj, takers, byItem = nil, nil, nil, nil end
-- After a quest batch: only a change in WHICH quests you carry needs new tables. A kill that
-- moves a count changes nothing here, the count is read when you hover (fight hitches).
local builtFor
local function maybeForget()
	local s = NR.questSetStamp and NR.questSetStamp()
	if s ~= builtFor then builtFor = s T.forget() end
end

-- What a mob counts for (the nameplate marks, Plates.lua): { { q, i, rate, title }, ... } for
-- each part of a quest in your log it is about, or nil. The same table the tooltips use, built
-- once per change in which quests you carry; counts and done are read live by the caller.
function T.workFor(id)
	if not id then return nil end
	if not byNpc then build() end
	return byNpc[id]
end

-- quests this person gives that are open to you now, from the map's giver list
local function offers(id)
	local P = NR.pins
	local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	local list = P and P.giversOn and P.giversOn(map)
	if not list then return end
	local out
	for _, e in ipairs(list) do
		if e.npc == id then out = out or {} out[#out + 1] = "Quest: " .. (e.title or "a quest") end
	end
	return out
end

-- Words as plain text for comparing: colour codes off, spaces evened out, lower case.
local function plain(t)
	return (t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""):lower())
end
T.plain = plain

-- true when the tooltip already says this objective (the game writes quest lines itself,
-- often with the count coloured apart from the name: "|cff..1/12|r Red Burlap Bandana")
local function has(tip, text)
	local name = tip.GetName and tip:GetName()
	if not (name and text) or secret(text) then return false end
	local want = plain(text)
	local figure = want:match("%d+%s*/%s*%d+")
	local bare = figure and plain((want:gsub("%d+%s*/%s*%d+", ""):gsub(":", ""))) or nil
	for i = 2, math.min(tip:NumLines() or 0, 30) do
		local fs = _G[name .. "TextLeft" .. i]
		local t = fs and fs:GetText()
		if t and not secret(t) then
			local got = plain(t)
			if got:find(want, 1, true) then return true end
			if figure and bare ~= "" and got:find(figure, 1, true) and got:find(bare, 1, true) then return true end
		end
	end
	return false
end

-- Which of your quests an item is for:
-- one quiet line, "For Gathering the Cure", under the game's own lines.
function T.itemLines(name)
	if type(name) ~= "string" or secret(name) then return {} end
	if not byNpc then build() end
	return byItem[name:lower()] or {}
end

-- Which kind of quest: in your log or on the route, one you could take now, or one that opens soon.
local function words(title, e)
	if e and e.again then return "the repeatable quest " .. title end
	if e and not e.mine and not e.route then return (e.now and "a quest you can take: " or "a quest to come: ") .. title end
	return title:find("'s errand$") and title or "the quest " .. title      -- (a guildmate's: Keep.lua)
end
-- What an item's box says about your quests (Tips.lua writes them), one block from both what the route
-- still wants (Keep.lua) and the quest database:
--   "Keep 15 for the quest X (Y)"     you hold it: 15 is what the quest asks, Y who takes them
--   "Needed: 15 for the quest X (Y)"  you hold none
--   "... for a quest you can take: X"  not in your log yet; "a quest to come": after one more quest or level
--   "Repeatable quest: X, 20 each time (Y)"  only for a thing that has no other use
--   "Keep: starts the quest X"         "Starts the quest X"
-- Always with the word quest, so its name is never taken for anything else.
-- Two at most. ctx.keep: it must not be sold ("Don't sell" in red goes above them at a vendor).
-- What your crafts want (ctx.craft) has its own line under these (T.craftRows).
function T.itemRows(ctx)
	local id = ctx.id
	local all = ctx.all or ctx.own or 0                      -- bags and bank
	local hold = not ctx.stock and all > 0
	local why = NR.keep and id and NR.keep.why(id)      -- what the route wants: said whatever else is off
	local whyQ = why and NR.keep.quest(id)
	local db = {}
	if NR.opt("questTips") and id and NR.qdb and NR.qdb.itemFor then
		local ok, l = pcall(NR.qdb.itemFor, id)
		if ok and type(l) == "table" then db = l end
	end
	-- a thing half the world trades (cloth, thread, vials, food) is only for the quests you carry; what is left to take
	-- counts for a thing of its own, and not when its quest has gone grey for you
	local class = NR.itemInfo and select(12, NR.itemInfo(id or 0))
	local common = class == 0 or class == 5 or class == 7
	for i = #db, 1, -1 do
		local e = db[i]
		if not e.mine and e.q ~= whyQ and (common or e.grey) then table.remove(db, i) end
	end
	local starts = why and why:match("^starts (.+)$")
	local name = starts or why and (why:match("^for (.+)$") or why)
	local first
	for _, e in ipairs(db) do if whyQ and e.q == whyQ or e.name == name then first = e break end end
	-- how many your own quests ask for between them (nil: one of them doesn't say)
	local ask, guard = why and not first and math.huge or 0, why ~= nil
	for _, e in ipairs(db) do
		if e == first or e.mine or e.soon then
			ask = ask + (e.role == "need" and e.count or 1)
			guard = true
		end
	end
	local spare = guard and all > ask
	local rows, done, short = {}, {}, false
	local function add(title, role, e, wanted)
		if done[title] or #rows >= 2 then return end
		done[title] = true
		local text
		if role == "start" then
			text = (hold and "Keep: starts " or "Starts ") .. "the quest " .. title
		elseif role == "need" and wanted and e and all >= e.count and ctx.stock then
			return                                                -- a vendor's own, and you have enough already
		elseif role == "need" and wanted and hold and spare and e then
			text = ("Keep %d for %s"):format(e.count, words(title, e))
		else
			-- how many stands before the name, so it is never read as part of it
			text = hold and wanted and "Keep" or "Needed"
			if role ~= "use" and e and e.count > 1 then text = ("%s%s %d"):format(text, text == "Needed" and ":" or "", e.count) end
			text = text .. " for " .. words(title, e)
			if role == "use" then text = text .. ": use it"
			elseif e and e.to then text = ("%s (%s)"):format(text, e.to) end
		end
		if role == "need" and wanted and e and all < e.count then short = true end
		rows[#rows + 1] = { text, "quest" }
	end
	ctx.craft = why == "for your next crafts" or nil
	if why and not ctx.craft then
		if first then name, first.route = first.name, true
		elseif whyQ and NR.opt("questTips") and NR.qdb and NR.qdb.get then      -- the quest's own name, not a step's cut one
			local q = NR.qdb.get(whyQ)
			name = q and q.name or name
		end
		add(name, starts and "start" or first and first.role or "need", first, true)
	end
	for _, e in ipairs(db) do if e ~= first and not e.again then add(e.name, e.role, e, e.mine or e.soon) end end
	for _, e in ipairs(db) do if e ~= first and e.again and e.mine then add(e.name, e.role, e, true) end end
	if #rows == 0 and NR.opt("questTips") and ctx.name then
		for _, title in ipairs(T.itemLines(ctx.name)) do add(title, "need", nil, true) guard, spare = true, false end
	end
	-- a hand-in for reputation or a small reward, again and again: worth a word only for a thing made for it (a
	-- Scourgestone), never for cloth or vials half the world asks for
	local e = db[1]
	if #rows == 0 and hold and not why and e and e.again and not e.mine and e.role == "need" and T.onlyForQuests(id) then
		return { { ("Repeatable quest: %s, %d each time%s"):format(e.name, e.count, e.to and " (" .. e.to .. ")" or ""), "quiet" } }
	end
	if #rows == 0 and not ctx.craft then return end
	ctx.quested = #rows > 0 or nil
	ctx.keep, ctx.short = guard and not spare or nil, short or nil
	if ctx.keep and ctx.vendor and not ctx.stock and (ctx.own or 0) > 0 then
		table.insert(rows, 1, { "Don't sell", "bad" })
	end
	return rows
end
-- a quest item, or a trinket no craft takes
function T.onlyForQuests(id)
	if not NR.itemInfo then return false end
	local class = select(12, NR.itemInfo(id))
	return class == 12 or class == 15
end
-- ... what your crafts want next: said whatever else is off, like the route's own; with what it makes when the
-- tooltip folder knows (S.itemCraft, just before this)
function T.craftRows(ctx)
	if ctx.craft and not ctx.craftSaid then return { { T.keeps(ctx) .. " for your next crafts", "text" } } end
end
function T.keeps(ctx) return not ctx.stock and (ctx.all or 0) > 0 and "Keep" or "Needed" end
-- ... and, while you are short of it, where it drops
function T.dropRows(ctx)
	if not (ctx.short and NR.opt("questTips") and NR.qdb and NR.qdb.dropLine) then return end
	local ok, line = pcall(NR.qdb.dropLine, ctx.id)
	if ok and line then ctx.dropSaid = true return { { line, "quiet" } } end
end
NR.tips.provide("item", "quest", 20, T.itemRows)
NR.tips.provide("item", "crafts", 28, T.craftRows)
NR.tips.provide("item", "drops", 30, T.dropRows)

-- Puts the drop chance right after the item on the game's own quest line ("0/1 Aged Gorilla Sinew
-- (2%)"), small and dim like the percentages other addons print beside leather. True when it did.
function T.tag(tip, text, rate)
	local name = tip.GetName and tip:GetName()
	if not (name and text and rate) or secret(text) then return false end
	local want = plain(text)
	local figure = want:match("%d+%s*/%s*%d+")
	local bare = figure and plain((want:gsub("%d+%s*/%s*%d+", ""):gsub(":", ""))) or nil
	local pct = (PCT .. "(%s)|r"):format(NR.rates and NR.rates.pct(rate) or (math.max(1, math.floor(rate + 0.5)) .. "%"))
	for i = 2, math.min(tip:NumLines() or 0, 30) do
		local fs = _G[name .. "TextLeft" .. i]
		local t = fs and fs:GetText()
		if t and not secret(t) then
			local got = plain(t)
			if got:find(want, 1, true) or (figure and bare ~= "" and got:find(figure, 1, true) and got:find(bare, 1, true)) then
				if not fs.SetText then return false end
				-- a chance written a moment ago (the tooltip redrawn as it moved) is replaced, never doubled
				local bare = t:gsub(" |cff%x%x%x%x%x%x%([%d%.]+%%%)|r$", "")
				if bare .. " " .. pct ~= t then fs:SetText(bare .. " " .. pct) end
				return true
			end
		end
	end
	return false
end

-- One work line, read from the log now: { "Boar slain: 3/8, Title (drops 40%)", false, text, q },
-- or nil when that objective is done or the quest is ready.
local function workLine(w)
	if QL.IsComplete and QL.IsComplete(w.q) then return nil end
	local o = QL.GetQuestObjectives and (QL.GetQuestObjectives(w.q) or {})[w.i]
	if not o or o.finished or not o.text or o.text == "" then return nil end
	local line = o.text .. ", " .. w.title
	-- the chance learns from your own kills (Rates.lua); the database's is where it starts
	local rate = NR.rates and w.npc and NR.rates.rate(w.npc, w.q, w.i, w.rate) or w.rate
	local words = rate and (NR.rates and NR.rates.pct(rate) or (math.floor(rate + 0.5) .. "%"))
	if rate then line = ("%s (drops %s)"):format(line, words) end
	-- for the tooltip's own block: the count first, then what ("9/10 Gray Bear Tongue"), and under it, quietly,
	-- how often it drops
	local what, count = o.text:match("^(.-):%s*(%d+%s*/%s*%d+)$")
	local tint = o.type == "item" and ITEM or o.type == "monster" and WHO
	local detail = what and (count:gsub("%s", "") .. " " .. (tint and ink(tint, what) or what)) or o.text
	local quiet = rate and rate >= 0.1 and "Drops " .. words or nil
	-- so the learning can be seen: how many bodies you opened for it and how many held it
	local tries, finds = 0, 0
	if NR.rates and w.npc and NR.rates.mine then tries, finds = NR.rates.mine(w.npc, w.q, w.i) end
	if tries and tries > 0 and rate then
		local mine = ("you got %d in %d tries"):format(finds, tries)
		line, quiet = line .. ", " .. mine, (quiet and quiet .. ", " or "") .. mine
	end
	return { line, false, o.text, w.q, w.title, detail, rate, quiet }
end

function T.linesFor(id, kind)
	if not byNpc then build() end
	local out = {}
	local src = kind == "GameObject" and byObj or byNpc
	for _, w in ipairs(src[id] or {}) do
		if w.hand then
			if QL.IsComplete and QL.IsComplete(w.hand) then out[#out + 1] = { "Hand in: " .. w.title, true, nil, w.hand } end
		else
			local l = workLine(w)
			if l then out[#out + 1] = l end
		end
	end
	if kind ~= "GameObject" then
		for _, w in ipairs(takers[id] or {}) do
			if QL.IsComplete and QL.IsComplete(w.hand) then out[#out + 1] = { "Hand in: " .. w.title, true, nil, w.hand } end
		end
		for _, s in ipairs(offers(id) or {}) do out[#out + 1] = { s, true } end
	end
	return out
end

-- The ember, small, in front of a quest's name on a tooltip: these lines are Embertrace's.
T.MARK = "|TInterface\\AddOns\\NakisEmber\\Art\\ember-bright:0|t "
T.INDENT = "    "       -- the detail sits under the name's first letter, past the ember
-- true when this tooltip already holds that exact line of ours
function T.wrote(tip, line)
	local name = tip.GetName and tip:GetName()
	if not name then return false end
	for i = 2, math.min(tip:NumLines() or 0, 30) do
		local fs = _G[name .. "TextLeft" .. i]
		local t = fs and fs:GetText()
		if t and not secret(t) and t == line then return true end
	end
	return false
end

function T.decorate(tip, guid, data)
	if not NR.opt("questTips") then return end
	local id, kind = T.idOf(guid)
	if not id then return end
	local lines = T.linesFor(id, kind)
	if #lines == 0 then return end
	local shown = 0
	local marked                                  -- the ember is in the box
	local titled                                  -- the quest whose name was just written
	for _, l in ipairs(lines) do
		if shown >= 4 then break end
		if l[5] then
			-- the quest's name, then the count and what, and the ember in front so you
			-- know the lines are Embertrace's. Never written twice, and not at all while Questie's
			-- tooltips are on: it says the same, and often only after us.
			local head = T.MARK .. l[5]
			if titled ~= l[5] and T.wrote(tip, head) then
				-- our own block is already here: never written twice
			elseif titled ~= l[5] and l[3] and has(tip, l[3]) then
				-- the game's own block is here and says it already (a dungeon, Questie's tooltips, or
				-- a party, where it lists everyone's count): ours is no second copy of it. Only what
				-- the game cannot tell you is added: how often the thing drops.
				local tagged = l[7] and l[7] >= 1 and T.tag(tip, l[3], l[7])
				local drops = l[7] and l[7] >= 1 and not tagged and T.MARK .. ("Drops %d%%"):format(math.floor(l[7] + 0.5))
				if drops and not T.wrote(tip, drops) then
					shown = shown + 1
					put(tip, drops, QUIET)
				end
			elseif not T.questieTips() then
				shown = shown + 1
				if titled ~= l[5] then put(tip, head, QUEST) titled, marked = l[5], true end
				put(tip, T.INDENT .. l[6], TEXT)
				if l[8] then put(tip, T.INDENT .. l[8], QUIET) end
				local rows = public(data) and partyOf[data] and partyOf[data][plain(l[5])]
				if rows then
					-- each groupmate and how far, as the game itself reports it
					for _, r in ipairs(rows) do
						local c = r[2] or WHO
						tip:AddLine(T.INDENT .. r[1] .. (r[3] and ("  " .. r[3]) or ""), c[1], c[2], c[3])
					end
				else
					local mates = l[4] and NR.group and NR.group.line(l[4])
					if mates then put(tip, T.INDENT .. mates, WHO) end
				end
			end
		elseif not (l[3] and has(tip, l[3])) and not (T.questieTips() and NR.pins.questie("showQuestsInNpcTooltip")) then
			-- (Questie names who gives and takes a quest too)
			shown = shown + 1
			if l[2] then put(tip, (marked and T.INDENT or T.MARK) .. l[1], QUEST) marked = true      -- hand in / a quest for you
			else put(tip, l[1], TEXT) end
			-- a friend on the same quest, how far ("Ana 3/8"), under it in a person's blue
			local mates = l[4] and NR.group and NR.group.line(l[4])
			if mates then put(tip, T.INDENT .. mates, WHO) end
		end
	end
	return shown
end      -- (no Show() here: the game shows the box itself once its hooks have run)
-- a mob's, a person's or an object's box (Tips.lua hooks them)
local function questsOn(ctx)
	local n = T.decorate(ctx.tip, ctx.guid, ctx.data) or 0
	if n > 0 then ctx.marked, ctx.wrote = true, n end              -- the ember is there: what follows stands under it
end
NR.tips.provide("unit", "quest", 10, questsOn)
-- Someone in your group who has Embertrace too: the title they wear ("Ashwen the Wayfarer"). Only while you are grouped (Comms.lua).
local TITLE = { 1, 0.81, 0.6 }          -- the ember's own pale gold: ours, not the game's
NR.tips.provide("unit", "title", 5, function(ctx)
	local C = NR.comms
	if NR.opt("quiet") or not (C and UnitGUID and ctx.guid and ctx.guid:find("^Player%-")) then return end
	for name, p in pairs(C.peers) do
		if p.title then
			local ok, same = pcall(function() return UnitGUID(name) == ctx.guid end)
			if ok and same and C.channel() then return { { name:gsub("%-.*$", "") .. " " .. p.title, "text", ink = TITLE } } end
		end
	end
end)
NR.tips.provide("object", "quest", 10, questsOn)

-- The game's own quest lines on a mob or an object (QuestTitle, QuestObjective, QuestPlayer
-- in the tooltip's data) are skipped before they are drawn when Embertrace will say the same
-- in its own words. The same official hook Questie uses for this (GPL,
-- Questie/Modules/Tooltips/Tooltip.lua): a line pre-call that returns true. Never touched:
-- data the game keeps secret, anything in an instance, a quest
-- Embertrace has no line for, and any tooltip while Questie's own tooltips are on.
local decided = setmetatable({}, { __mode = "k" })     -- tooltip data -> skip its quest lines?
local LT = Enum and Enum.TooltipDataLineType
local function questieTips() return NR.pins.questie("enableTooltips") end
T.questieTips = questieTips

-- an objective without its count, its colon or the game's leading dash: a party member's
-- "- 3/8 Boar slain" is the same objective as our "Boar slain: 2/8"
local function bare(t)
	return plain((t:gsub("%d+%s*/%s*%d+", ""):gsub(":", ""):gsub("^%s*%-%s*", "")))
end

-- The game's own party rows on a tooltip, by quest title: { { name, color, count }, ... }. Read
-- before the game's lines are hidden, so each groupmate's count, taken from the game itself (not
-- only from friends who run Embertrace), can be written under our block. Your own row is left out: by your
-- whole name or your first name, and once a quest, since a groupmate may have that first name too.
local function gather(data)
	local out, cur, last, own = {}, nil, nil, false
	local me, whole = UnitName and UnitName("player"), NR.wholeName()
	for _, line in ipairs(data.lines) do
		if not public(line) then return out end
		local t, text = line.type, line.leftText
		if secret(t) or secret(text) then return out end
		if LT and t == LT.QuestTitle and type(text) == "string" then
			cur, last, own = plain(text), nil, false
		elseif LT and t == LT.QuestPlayer and cur and type(text) == "string" then
			local name = (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("^%s+", ""):gsub("%s+$", ""))
			last = nil
			if not own and (name == me or name == whole) then own = true
			elseif name ~= "" then
				local c = line.leftColor
				last = { name, public(c) and { c.r, c.g, c.b } or nil, nil }
				out[cur] = out[cur] or {}
				out[cur][#out[cur] + 1] = last
			end
		elseif LT and t == LT.QuestObjective and last and type(text) == "string" and not last[3] then
			last[3] = text:match("%d+%s*/%s*%d+") or text
		end
	end
	return out
end

function T.skipNative(tip, data)
	if not (NR.opt("questTips") and NR.opt("ownQuestLines")) then return false end
	if tip ~= GameTooltip or (tip.IsForbidden and tip:IsForbidden()) then return false end
	if not public(data) or not public(data.lines) then return false end
	local was = decided[data]
	if was ~= nil then return was end
	if partyOf[data] == nil then partyOf[data] = gather(data) end
	local skip = false
	local kind = data.type
	local TT = Enum.TooltipDataType
	if not secret(kind) and (kind == TT.Unit or kind == TT.Object) and not (IsInInstance and IsInInstance()) and not questieTips() then
		local id, k = T.idOf(data.guid)
		local mine = {}
		if id then for _, l in ipairs(T.linesFor(id, k)) do if l[3] then mine[bare(l[3])] = true end end end
		skip = next(mine) ~= nil
		for _, line in ipairs(data.lines) do
			if not public(line) then skip = false break end
			local t = line.type
			if secret(t) then skip = false break end
			--
			if LT and t == LT.QuestObjective then
				local text = line.leftText
				if secret(text) or type(text) ~= "string" or not mine[bare(text)] then skip = false break end
			end
		end
	end
	decided[data] = skip
	return skip
end

NR.on("PLAYER_LOGIN", function()
	local TDP = TooltipDataProcessor
	if not (TDP and TDP.AddLinePreCall and LT) then return end
	for _, name in ipairs({ "QuestTitle", "QuestObjective", "QuestPlayer" }) do
		if LT[name] then
			TDP.AddLinePreCall(LT[name], function(tip)
				local info = tip and tip.processingInfo
				local ok, skip = pcall(T.skipNative, tip, public(info) and info.tooltipData)
				return ok and skip or nil
			end)
		end
	end
end)

NR.onBatch("quests", maybeForget)
NR.on("PLAYER_LEVEL_UP", T.forget)
NR.on("ZONE_CHANGED_NEW_AREA", T.forget)
