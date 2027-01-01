-- Embertrace: questing together, part one. Quest overlap and the hand-in huddle.
-- Built on Comms.lua. Synced by QUEST, never by step: two classes on one road have
-- different steps, but the same quest is the same quest.
--
--   each copy tells the group which quests are in its log and how far along each one is
--   "Q";gen;part;of;<quest>.<progress>...   progress 0-9 (tenths done) or r (ready to hand in)
--   at most 20 quests a message, so a full log is two messages; sent only when it changed
--   "C";gen;part;of;<quest>.<have>.<need>...   the counts behind that, for "Ana 3/8" (since 0.46.2;
--   older copies don't know "C" and just ignore it, so they still get the list above)
--
-- What you get from it:
--   * "Ana picked up X. It's on your road too."     (a quest you're missing that your road wants)
--   * "Ana is done with X. You're at 3/8."          (a shared quest they finished first)
--   * "You're both ready on X. Hand in together."   (the huddle)
--   * auto hand-in waits while a groupmate on the same quest isn't done yet, and says so once;
--     you can still hand in by hand, or hold Shift
--   * on the card and in Embertrace's tooltips: who else is on the quest and how far ("Ana 3/8")
--   * /ember group: who runs Embertrace, what you share, what they have that you don't
-- Nothing runs between events: one look at the log per quest batch, and only in a group.

local _, NR = ...
if NR.twin then return end
local C = NR.comms
local G = NR.guide
local QL = NR.questLog
local P = { peers = {}, release = {} }
NR.group = P

P.CHUNK = 20                -- quests in one message
P.FRESH = 180               -- a groupmate's list counts this long after we last heard them

local function now() return GetTime and GetTime() or 0 end
local function on(key) return NR.opt(key) ~= false end

-- ---------------------------------------------------------------- our own log
-- { [questId] = progress } where progress is 0..9 or "r"
local function progressOf(q)
	if QL.IsComplete and QL.IsComplete(q) then return "r" end
	local objs = QL.GetQuestObjectives and QL.GetQuestObjectives(q)
	local have, need = 0, 0
	for _, o in ipairs(objs or {}) do
		local n = tonumber(o.numRequired) or 0
		if n > 0 then
			have = have + math.min(tonumber(o.numFulfilled) or 0, n)
			need = need + n
		elseif o.finished then
			have, need = have + 1, need + 1
		else
			need = need + 1
		end
	end
	if need == 0 then return 0 end
	return math.min(9, math.floor(have / need * 10))
end
P.progressOf = progressOf

-- { have, need } over all of a quest's counted objectives, or nil when nothing is counted
local function countsOf(q)
	local have, need = 0, 0
	for _, o in ipairs(QL.GetQuestObjectives and QL.GetQuestObjectives(q) or {}) do
		local n = tonumber(o.numRequired) or 0
		if n > 0 then have, need = have + math.min(tonumber(o.numFulfilled) or 0, n), need + n end
	end
	if need == 0 then return nil end
	return have, need
end
P.countsOf = countsOf

function P.mine()
	local out = {}
	if QL.GetNumQuestLogEntries and QL.GetInfo then
		for i = 1, QL.GetNumQuestLogEntries() or 0 do
			local info = QL.GetInfo(i)
			if info and not info.isHeader and not info.isHidden and info.questID then
				out[info.questID] = progressOf(info.questID)
			end
		end
	end
	return out
end

-- "5/8" for the step line: the first unfinished objective, else nothing
local function countOf(q)
	for _, o in ipairs(QL.GetQuestObjectives and QL.GetQuestObjectives(q) or {}) do
		local n = tonumber(o.numRequired) or 0
		if n > 1 and not o.finished then return ("%d/%d"):format(tonumber(o.numFulfilled) or 0, n) end
	end
	return nil
end

local function title(q)
	local t = NR.herald and NR.herald.titleOf(q)
	if t then return t end
	return "quest " .. q
end
P.title = title
-- the quest as chat shows it: a link that opens our card
local function named(q)
	local t = NR.herald and NR.herald.titleOf(q)
	return t and NR.herald.link(q, t) or title(q)
end

local function share(p) return p == "r" and "done" or (p * 10 .. "%") end

-- ---------------------------------------------------------------- saying it
local function tell(line)
	if not on("groupNotes") then return end
	if NR.opt("announce") == "screen" and NR.herald then NR.herald.show(line) end
	NR.say(line, true)
end
P.tell = tell

-- Their own Embertrace says "Quest completed" in party chat. That is the line; ours about the same
-- news waits a moment and stays away when theirs is there.
P.WAIT = 2
local toldAt = {}       -- [quest] = { [name] = when party chat had it from them }
local function plain(name) return (name:gsub("[%s'%-]", ""):lower()) end
function P.toldUs(name, q)
	toldAt[q] = toldAt[q] or {}
	toldAt[q][plain(name)] = now()
end
local function toldAlready(name, q)      -- chat and addon messages may spell a name with or without its surname or realm
	name = plain(name)
	for who, at in pairs(toldAt[q] or {}) do
		if now() - at < 60 and (who:sub(1, #name) == name or name:sub(1, #who) == who) then return true end
	end
	return false
end

-- ---------------------------------------------------------------- sending our list
local gen, lastSent = 0, nil
local mineNow = {}

local function messages(list)
	local ids = {}
	for q in pairs(list) do ids[#ids + 1] = q end
	table.sort(ids)
	gen = gen % 1000 + 1
	local parts = math.max(1, math.ceil(#ids / P.CHUNK))
	local out = {}
	for part = 1, parts do
		local fields = { gen, part, parts }
		for i = (part - 1) * P.CHUNK + 1, math.min(#ids, part * P.CHUNK) do
			local q = ids[i]
			fields[#fields + 1] = C.b36(q) .. "." .. tostring(list[q])
		end
		out[#out + 1] = { "Q", fields, "ql" .. part }
	end
	-- the counts, for the quests that have some and aren't ready
	local counted = {}
	for _, q in ipairs(ids) do
		if list[q] ~= "r" then
			local have, need = countsOf(q)
			if have then counted[#counted + 1] = C.b36(q) .. "." .. C.b36(have) .. "." .. C.b36(need) end
		end
	end
	local cparts = math.max(1, math.ceil(#counted / P.CHUNK))
	for part = 1, cparts do
		local fields = { gen, part, cparts }
		for i = (part - 1) * P.CHUNK + 1, math.min(#counted, part * P.CHUNK) do fields[#fields + 1] = counted[i] end
		out[#out + 1] = { "C", fields, "qc" .. part }
	end
	return out
end
P.messages = messages

local function key(list)
	local ids = {}
	for q, p in pairs(list) do ids[#ids + 1] = q .. "." .. tostring(p) .. (p ~= "r" and ("." .. table.concat({ countsOf(q) }, "/")) or "") end
	table.sort(ids)
	return table.concat(ids, ",")
end

-- ---------------------------------------------------------------- the huddle, our side
local said = {}       -- [what .. questId] = true: each note once per quest
local function once(what, q) local k = what .. q if said[k] then return false end said[k] = true return true end

-- A groupmate counts while they're in the group AND still saying hello (every 60 s, Comms.lua
-- forgets a quiet one after 3 minutes). Their quest list is only sent when it changes, so its
-- own age says nothing. `set` is C.who() as a set, taken once by the caller.
local function mates()
	local set = {}
	for _, n in ipairs(C.who()) do set[n] = true end
	return set
end
local function fresh(p, name, set) return p and p.quests and (set or mates())[name] or false end

-- Our quest went from not-ready to ready: if a groupmate is ready too, it's huddle time.
local function weFinished(q)
	local ready = {}
	local set = mates()
	for name, p in pairs(P.peers) do
		if fresh(p, name, set) and p.quests[q] == "r" then ready[#ready + 1] = name end
	end
	if #ready > 0 and once("both", q) then
		table.sort(ready)
		tell(("You and %s are both ready on %s. Hand in together."):format(table.concat(ready, " and "), named(q)))
	end
end

-- An objective of ours just finished (not the whole quest: "ready" says that): one small
-- "F" message, quest and objective number, so the friend can say "Ana finished: Boar slain".
-- Only where party chat doesn't hear it from us already (Herald.lua): a raid, or "Tell my group" off.
-- Worked out from a look at our log taken once per quest batch, only while grouped.
local objDone = {}      -- [q] = { [i] = true } the objectives seen finished
local function objectivesFinished(list)
	local seen = {}
	local spoken = NR.herald and NR.herald.goals()
	for q, p in pairs(list) do
		if p ~= "r" then
			local fin = {}
			for i, o in ipairs(QL.GetQuestObjectives and QL.GetQuestObjectives(q) or {}) do
				if o.finished then fin[i] = true end
			end
			local was = objDone[q]
			if was then
				for i in pairs(fin) do
					if not was[i] and not spoken then C.send("F", { q, i }, "f" .. q .. "." .. i) end
				end
			end
			seen[q] = fin
		end
	end
	objDone = seen
end

local function look()
	if not C.channel() then mineNow, objDone = {}, {} return end
	local list = P.mine()
	for q, p in pairs(list) do
		if p == "r" and mineNow[q] ~= nil and mineNow[q] ~= "r" then weFinished(q) end
	end
	objectivesFinished(list)
	mineNow = list
	local k = key(list)
	if k == lastSent then return end
	lastSent = k
	for _, m in ipairs(messages(list)) do C.send(m[1], m[2], m[3]) end
end
P.look = look
NR.onBatch("quests", look)
NR.on("QUEST_TURNED_IN", function(q) if q then said["both" .. q], said["hold" .. q], P.release[q], toldAt[q] = nil, nil, nil, nil end end)

C.snapshot(function()
	if not C.channel() then return {} end
	mineNow = P.mine()
	lastSent = key(mineNow)
	return messages(mineNow)
end)

-- ---------------------------------------------------------------- hearing theirs
local function parse(tok)
	local id, pr = tok:match("^([0-9a-z]+)%.([0-9r])$")
	local q = id and C.num(id, 10000000)
	if not q then return nil end
	return q, pr == "r" and "r" or tonumber(pr)
end
P.parse = parse

-- What changed between their old list and their new one, said from where you stand.
local function compare(name, old, new)
	local wanted = NR.auto and NR.auto.wanted
	for q, p in pairs(new) do
		local was = old[q]
		local mine = mineNow[q]
		if was == nil and mine == nil and wanted and wanted(q) and not (QL.IsQuestFlaggedCompleted and QL.IsQuestFlaggedCompleted(q)) then
			if once("pick" .. name, q) then tell(("%s picked up %s. It's on your route too."):format(name, named(q))) end
		elseif p == "r" and was ~= nil and was ~= "r" and mine ~= nil then
			if mine == "r" then
				if once("both", q) then tell(("You and %s are both ready on %s. Hand in together."):format(name, named(q))) end
			elseif once("ahead" .. name, q) then
				C_Timer.After(P.WAIT, function()
					if not C.channel() or toldAlready(name, q) or mineNow[q] == nil or mineNow[q] == "r" then return end
					local c = countOf(q)
					tell(("%s is done with %s.%s"):format(name, named(q), c and (" You're at " .. c .. ".") or ""))
				end)
			end
		end
	end
end

C.on("Q", function(name, f)
	local g, part, of = C.num(f[1], 1000), C.num(f[2], 9), C.num(f[3], 9)
	if not (g and part and of) or part < 1 or part > of then return end
	local p = P.peers[name] or {}
	P.peers[name] = p
	if p.gen ~= g then p.gen, p.parts = g, {} end
	local list = {}
	for i = 4, #f do
		local q, pr = parse(f[i])
		if q then list[q] = pr end
	end
	if #f > 3 and next(list) == nil then return end       -- every entry was garbage: keep what we had
	p.parts[part] = list
	for i = 1, of do if not p.parts[i] then return end end
	local all = {}
	for i = 1, of do for q, pr in pairs(p.parts[i]) do all[q] = pr end end
	local old = p.quests
	p.quests, p.at, p.parts = all, now(), {}
	if old and on("groupNotes") then compare(name, old, all) end
	P.redraw()
end)

-- The counts arrive in their own message; a part set is kept until the whole set is in.
C.on("C", function(name, f)
	local g, part, of = C.num(f[1], 1000), C.num(f[2], 9), C.num(f[3], 9)
	if not (g and part and of) or part < 1 or part > of then return end
	local p = P.peers[name] or {}
	P.peers[name] = p
	if p.cgen ~= g then p.cgen, p.cparts = g, {} end
	local list = {}
	for i = 4, #f do
		local id, h, n = f[i]:match("^([0-9a-z]+)%.([0-9a-z]+)%.([0-9a-z]+)$")
		local q, have, need = C.num(id, 10000000), C.num(h, 10000), C.num(n, 10000)
		if q and have and need and need > 0 then list[q] = { math.min(have, need), need } end
	end
	p.cparts[part] = list
	for i = 1, of do if not p.cparts[i] then return end end
	local all = {}
	for i = 1, of do for q, c in pairs(p.cparts[i]) do all[q] = c end end
	p.counts, p.cparts = all, {}
	P.redraw()
end)

-- Their objective finished, on a quest we are on too: one quiet line, once. The words are
-- ours (our own log, same quest, same objective number), counts taken off.
C.on("F", function(name, f)
	if not on("groupNotes") then return end
	local q, i = C.num(f[1], 10000000), C.num(f[2], 20)
	if not (q and i and i >= 1) or mineNow[q] == nil then return end
	local o = (QL.GetQuestObjectives and QL.GetQuestObjectives(q) or {})[i]
	local text = o and type(o.text) == "string" and NR.bare((o.text:gsub("|4[^;]*;", "")))
	if not once("obj" .. name, q .. "." .. i) then return end
	tell(("%s finished %s%s."):format(name, (text and text ~= "") and text or "an objective", " for " .. named(q)))
end)

-- ---------------------------------------------------------------- who else is on it
-- { { name, "3/8" | "done" | "40%" }, ... } for the groupmates on quest `q`, by name
function P.on(q)
	local out = {}
	if not q or not C.channel() then return out end
	local set = mates()
	for name, p in pairs(P.peers) do
		local pr = fresh(p, name, set) and p.quests[q] or nil
		if pr ~= nil then
			local c = pr ~= "r" and p.counts and p.counts[q]
			-- counts travel apart from the list: a stale one (a quest dropped and taken again) is ignored
			if c and math.abs(math.min(9, math.floor(c[1] / c[2] * 10)) - pr) > 1 then c = nil end
			out[#out + 1] = { name, pr == "r" and "done" or (c and (c[1] .. "/" .. c[2])) or share(pr) }
		end
	end
	table.sort(out, function(a, b) return a[1] < b[1] end)
	return out
end

-- "Ana 3/8, Brakka done" for the card, or nil
function P.line(q)
	local on = P.on(q)
	if #on == 0 then return nil end
	local parts = {}
	for _, e in ipairs(on) do parts[#parts + 1] = e[1] .. " " .. e[2] end
	return table.concat(parts, ", ")
end

-- Lines for a tooltip: "Ana: 3/8" in green when done. `b` is the box being written (Tips.lua);
-- without one, they go on a box someone else has open.
function P.tip(q, b)
	if not b then
		local tip = rawget(_G, "GameTooltip")
		if tip then NR.tips.pen(tip, function(pen) P.tip(q, pen) end) end
		return
	end
	for _, e in ipairs(P.on(q)) do
		if e[2] == "done" then b.line(e[1] .. ": ready to hand in", "good")
		else b.line(e[1] .. ": " .. e[2], "friend") end
	end
end

-- A friend's news about the quest on the card: draw the card again (only then)
local shown
function P.redraw()
	local step = G.current and G.current()
	local q = step and step.q
	local now = q and P.line(q) or nil
	if now ~= shown then
		shown = now
		if G.onChange then G.onChange() end
	end
	if NR.party then NR.party.changed() end      -- the party card, when it is open
end

-- Someone who left (or a group that ended) takes their list with them, so an old one never
-- comes back to life when they join again.
NR.on("GROUP_ROSTER_UPDATE", function()
	local set = mates()
	for name in pairs(P.peers) do if not set[name] then P.peers[name] = nil end end
	P.redraw()
end)

-- ---------------------------------------------------------------- the hold
-- Someone in the group is on this quest and not done yet: auto hand-in waits for them.
-- Returns their name and how far along they are, or nil.
P.RELEASE = 300           -- "Hand in now" on the party card lets one quest go ahead this long
function P.released(q)
	local t = q and P.release[q]
	return t and now() - t < P.RELEASE or false
end

function P.waitingOn(q)
	if not q or not on("groupHold") or not C.channel() or P.released(q) then return nil end
	local set = mates()
	local best, bp
	for name, p in pairs(P.peers) do
		local pr = fresh(p, name, set) and p.quests[q] or nil
		if pr ~= nil and pr ~= "r" and (not best or name < best) then best, bp = name, pr end
	end
	return best, bp
end

function P.hold(q)
	local name, pr = P.waitingOn(q)
	if not name then return false end
	if once("hold", q) then
		tell(("Waiting for %s on %s (%s). Hold Shift to hand it in now, or use the party card."):format(name, named(q), share(pr)))
	end
	return true
end

-- "Hand in now" on the party card: this one quest's hand-in goes ahead (for P.RELEASE seconds,
-- or until it is handed in). If the quest window is already open on it, the hand-in runs now.
function P.letGo(q)
	if not q then return end
	P.release[q] = now()
	if NR.auto and NR.auto.handInNow then NR.auto.handInNow(q) end
	P.redraw()
end

-- ---------------------------------------------------------------- /ember group
function P.report()
	local names = C.who()
	if not C.channel() then NR.say("group: you're not in a group.") return end
	if #names == 0 then
		NR.say("Nobody else in your party has responded yet. Give it a minute. They may not have Embertrace.")
		return
	end
	mineNow = P.mine()
	for _, name in ipairs(names) do
		local p = P.peers[name]
		if not fresh(p, name) then
			NR.say(("group: %s runs Embertrace %s, no quest list yet."):format(name, (C.peers[name] and C.peers[name].version) or "?"))
		else
			local both, theirs, yours = {}, {}, {}
			for q, pr in pairs(p.quests) do
				if mineNow[q] ~= nil then both[#both + 1] = ("%s (you %s, %s %s)"):format(title(q), share(mineNow[q]), name, share(pr))
				else theirs[#theirs + 1] = title(q) .. ((NR.auto and NR.auto.wanted(q)) and " (on your route)" or "") end
			end
			for q in pairs(mineNow) do if p.quests[q] == nil then yours[#yours + 1] = title(q) end end
			table.sort(both) table.sort(theirs) table.sort(yours)
			NR.say(("group: with %s. Shared %d: %s"):format(name, #both, #both > 0 and table.concat(both, "; ") or "none"))
			if #theirs > 0 then NR.say(("  %s has, you don't: %s"):format(name, table.concat(theirs, "; "))) end
			if #yours > 0 then NR.say(("  you have, %s doesn't: %s"):format(name, table.concat(yours, "; "))) end
		end
	end
end

local older = SlashCmdList.NAKISROAD
SlashCmdList.NAKISROAD = function(msg)
	local cmd, arg = (msg or ""):match("^%s*(%S*)%s*(%S*)")
	cmd, arg = (cmd or ""):lower(), (arg or ""):lower()
	if cmd == "group" or cmd == "party" or cmd == "duo" then
		if arg == "off" or arg == "on" then
			NR.setOpt("groupNotes", arg == "on")
			NR.setOpt("groupHold", arg == "on")
			NR.say(("group notes and waiting for friends are %s."):format(arg))
		elseif arg == "nowait" or arg == "wait" then
			NR.setOpt("groupHold", arg == "wait")
			NR.say(("auto hand-in %s for your group."):format(arg == "wait" and "waits" or "no longer waits"))
		else
			P.report()
		end
	elseif older then older(msg) end
end
