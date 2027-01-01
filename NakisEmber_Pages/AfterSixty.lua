-- Embertrace Pages (loaded on demand): After 60. The things the routes
-- leave out on purpose because they only matter once you are done leveling, one line each on the Dungeon
-- Guides page: the chain that upgrades your dungeon armour, each city's cloth hand-ins, the Timbermaw
-- totems and the robot on the Tanaris beach. Pick one and it says where you are in it, what is next and
-- who to see, and the arrow can take you there.
-- Side.lua draws the page and asks here only while this view is open; what each quest is comes from the
-- quest database (LoadOnDemand). Nothing runs while it is shut.

local NR = _G.EmbertracePagesHost
if not NR then return end
local S, G = NR.side, NR.guide
local A = {}
NR.after60 = A

local function side() return ((UnitFactionGroup and UnitFactionGroup("player")) or ""):sub(1, 1) end

-- A story's quests that are yours, in order: { { e = entry for the arrow, x = quest record, st = }, ... }
-- st: "done", "log", "open", "level" (you are not high enough) or "pre" (an earlier one is still owed).
-- A spot the arrow can point at. A few people stand on an instance's own id (Bodley, 33), no world map.
local function real(who)
	local p = who and who.pos
	return p and p[1] > 900 and p or nil
end
local entries = {}         -- one entry per quest, kept so the arrow's trip knows it again
function A.steps(s)
	local me, level, out = side(), UnitLevel and UnitLevel("player") or 1, {}
	for _, q in ipairs(s.ids or s[me] or {}) do
		local x = NR.qdb.get(q)
		if x and x.name and (not x.faction or x.faction == "B" or x.faction == me) and NR.qdb.forMe(x.cls, x.races, x.skill) then
			local e = entries[q]
			if not e then
				local g, t = x.giver, x.taker
				local at = real(g)
				e = { q = q, name = x.name, lv = x.level or 0, min = x.min or 1, at = at, zone = at and S.zoneName(at[1]) or nil,
					giver = g and g.kind ~= "item" and g.name or nil, to = t and t.name or nil, toAt = real(t) }
				entries[q] = e
			end
			out[#out + 1] = { e = e, x = x }
		end
	end
	local owed = false           -- an earlier quest of the chain is not handed in yet
	for k, it in ipairs(out) do
		local after = not s.loose and (not s.last or k == #out) and owed
		if S.did(it.e.q) then it.st = "done"
		else
			it.st = S.has(it.e.q) and "log" or (after and "pre") or (it.e.min > level and "level") or "open"
			owed = true
		end
	end
	return out
end

-- What the arrow or your eye should go to: one in your log, else one open to you, else the first left.
local function nextOf(steps)
	for _, want in ipairs({ "log", "open", "level", "pre" }) do
		for _, it in ipairs(steps) do if it.st == want then return it end end
	end
end

-- The page's rows, the way Side.lua's list wants them: { e = { name, zone, min }, st, story }.
function A.list()
	local out = {}
	if not (NR.afterData and NR.qdb and NR.qdb.load()) then return out end
	for _, s in ipairs(NR.afterData) do
		if s.ids or s[side()] then
			local steps = A.steps(s)
			if #steps > 0 then
				local nx = nextOf(steps)
				s.row = s.row or {}
				local e = s.row
				e.q, e.name = nx and nx.e.q or steps[1].e.q, s.name
				e.min = nx and nx.e.min or steps[1].e.min
				e.zone = nx and (nx.e.zone or (s.how and s.how[nx.e.q] and "a rare drop") or (s.place and s.place[nx.e.giver or ""]) or nx.e.giver) or nil
				out[#out + 1] = { e = e, st = nx and nx.st or "done", story = s }
			end
		end
	end
	return out
end

local GLYPH = { done = "done", log = "job", open = "pickup", level = "lock", pre = "lock" }
local TONE = { done = "good", log = "good", open = "next", level = "dim", pre = "dim" }

-- The detail pane for one of them.
function A.detail(it)
	local s = it.story
	local dim = NR.hex(NR.page().dim)
	local steps = A.steps(s)
	local nx, done = nextOf(steps), 0
	local lines = {}
	for _, p in ipairs(steps) do if p.st == "done" then done = done + 1 end end
	if done > 0 then lines[1] = { "done", done == #steps and "All handed in" or ("%d handed in"):format(done), "", "good" } end
	for _, p in ipairs(steps) do
		if p.st ~= "done" then
			local e = p.e
			local place = s.place and s.place[e.giver or ""]
			local from = e.giver and (e.giver .. ((e.zone or place) and (", " .. (e.zone or place)) or "")) or e.zone or ""
			local item = s.cloth and s.cloth[e.q]
			local got = item and NR.itemCount(item)
			local bank = got and got < 60 and NR.itemCountBank(item) - got or 0      -- cloth mostly waits there
			local meta = item and ("%d of 60"):format(math.min(60, got)) .. (bank > 0 and (", %d in your bank"):format(bank) or "") or p.st == "log" and (S.finished(e.q) and "ready to hand in" or "in your log") or from
			lines[#lines + 1] = { GLYPH[p.st], e.name .. (meta ~= "" and ("  " .. dim .. meta .. "|r") or ""), s.cloth and e.min or "", TONE[p.st] }
			if (p == nx or s.loose) and not s.cloth then
				-- the one to do now says what it asks
				local says = { s.how and s.how[e.q] and (s.how[e.q] .. ". Click it in your bags to start the quest.") or nil }
				local task = not s.how and NR.dungeon.task({ task = p.x.text }) or nil
				says[#says + 1] = task
				local z = e.toAt and S.zoneName(e.toAt[1]) or s.place and s.place[e.to]
				if e.to and not NR.dungeon.saysTaker(task, e.to, z) then
					says[#says + 1] = ("Hand it in to %s%s."):format(e.to, z and ((e.toAt and " in " or " ") .. z) or "")
				end
				if #says > 0 then lines[#lines + 1] = { sub = true, rows = 12, table.concat(says, " ") } end
			end
		end
	end
	-- the button: the next thing to do
	local primary
	local e = nx and nx.e
	local leg = nx and nx.st == "log" and S.legOf(e)
	local onIt = e and S.on(e)
	if not nx then primary = { label = "All handed in", off = true }
	elseif onIt then primary = { label = NR.atSixty and "Stop the arrow" or "Back to the route", fn = function() S.back() NR.book.redraw() end }
	elseif leg then primary = { label = leg == "handin" and "Take me to the hand-in" or "Take me to the quest spot", fn = function() S.leadTo(e) NR.book.redraw() end }
	elseif nx.st == "log" then primary = { label = "In your log", off = true }
	elseif nx.st == "level" then primary = { label = ("Opens at level %d"):format(e.min), off = true }
	elseif e.at then primary = { label = "Take me there", tip = "The arrow takes you to the quest giver." .. (NR.atSixty and "" or " Your route goes on when you pick up the quest."), fn = function() S.go({ e }) NR.book.redraw() end }
	elseif s.how then primary = { label = "Starts with a rare drop", off = true }
	else
		local place = s.place and s.place[e.giver or ""]
		primary = { label = place and place:gsub("^%l", string.upper) or "I don't know where yet", off = true }
	end
	local at = e and (leg == "handin" and e.toAt or e.at or e.toAt) or nil
	return {
		at = at and { at[1], at[2], at[3] } or nil, span = 38, title = s.name, sub = "After 60",
		chips = { ({ log = { "In your log", "good" }, open = { "Ready to pick up", "good" } })[nx and nx.st] or { nx and ("At level %d"):format(e.min) or "Handed in", "dim" } },
		tiles = {
			{ ("%d of %d"):format(done, #steps), "handed in" },
			{ tostring(steps[1].e.min), "level you need" },
		},
		body = s.about, head = s.loose and "THE DROPS" or (s.cloth and "THE CLOTH" or "THE STEPS"), lines = lines,
		primary = primary,
	}
end
