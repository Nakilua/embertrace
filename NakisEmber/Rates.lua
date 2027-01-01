-- Embertrace: drop chances that learn from your own loot.
--
-- The database's chance is where every quest item starts. Each foe you (or your group) kill
-- while you still need its quest item is one try; each time that item is in its loot is one
-- find. The chance shown leans more on your own tries the more of them there are:
--     (finds + base x 10) / (tries + 10)
-- so ten tries count as much as the database, a hundred count ten times as much. An item the
-- game always gives (99.5% and up) stays as it is. Kept per account, small: tries and finds
-- for each foe and objective, the oldest let go past 3000.
-- Nothing runs per frame. The combat log is only listened to while a quest item is open in your
-- log, on a frame of its own; the loot window is looked at when it opens.

local _, NR = ...
if NR.twin then return end
local R = {}
NR.rates = R

R.WEIGHT = 5         -- tries the database's chance is worth (it moves from the first few bodies)
R.KEEP = 3000        -- foe-and-objective rows kept
R.ALWAYS = 99.5      -- the game always gives it: never learned

local function store()
	NakisRoadSettings = NakisRoadSettings or {}
	local s = NakisRoadSettings.rates
	if type(s) ~= "table" then s = { n = 0 } NakisRoadSettings.rates = s end
	return s
end
R.store = store

local function npcOf(guid)
	if type(guid) ~= "string" or (issecretvalue and issecretvalue(guid)) then return nil end
	local kind, id = guid:match("^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)")
	if kind == "Creature" then return tonumber(id) end
	return nil
end
R.npcOf = npcOf

local function key(npc, q, i) return npc .. "|" .. q .. ":" .. i end

local function row(k, make)
	local s = store()
	local r = s[k]
	if not r and make then
		r = { 0, 0, 0 }                      -- tries, finds, last touched (server time)
		s[k] = r
		s.n = (s.n or 0) + 1
		if s.n > R.KEEP then R.trim() end
	end
	return r
end

-- past the cap: the least recently touched tenth goes
function R.trim()
	local s, list = store(), {}
	for k, r in pairs(s) do if type(r) == "table" then list[#list + 1] = { k, r[3] or 0 } end end
	table.sort(list, function(a, b) return a[2] < b[2] end)
	for k = 1, math.floor(#list / 10) + 1 do if list[k] then s[list[k][1]] = nil end end
	local n = 0
	for _, r in pairs(s) do if type(r) == "table" then n = n + 1 end end
	s.n = n
end

local now = function() return (GetServerTime and GetServerTime()) or (time and time()) or 0 end
local QL = NR.questLog

-- The quest item objectives a foe is about that you still need: { { q, i, name }, ... }
local function wanted(npc, out)
	local T = NR.questTips
	local list = T and T.workFor and T.workFor(npc)
	for k = #out, 1, -1 do out[k] = nil end
	if not list then return out end
	for _, w in ipairs(list) do
		local o = QL.GetQuestObjectives and (QL.GetQuestObjectives(w.q) or {})[w.i]
		if o and (w.rate or o.type == "item") then           -- a drop, not a kill
			if not o.finished and type(o.text) == "string" and not (issecretvalue and issecretvalue(o.text)) then
				out[#out + 1] = { w.q, w.i, NR.goalItem(o.text):lower() }
			end
		end
	end
	return out
end
R.wanted = wanted

-- The loot window: a body you open is one try for each quest item it was about, and one find for
-- each of them it holds. (The combat log used to tell us about kills; the game now refuses an
-- addon that asks for it, so the body you open is the only sign, and a body is counted once.)
local done, nDone = {}, 0
local POOL = "*"                          -- every foe for one objective together
function R.looted()
	if not (GetNumLootItems and GetLootSourceInfo and GetLootSlotInfo) then return end
	local n = GetNumLootItems() or 0
	local seen
	for slot = 1, n do
		-- a slot can hold one item from several bodies (looting many at once): every body counts
		local src = { pcall(GetLootSourceInfo, slot) }
		local ok2, _, name = pcall(GetLootSlotInfo, slot)
		name = ok2 and type(name) == "string" and not (issecretvalue and issecretvalue(name)) and name:lower() or nil
		for k = 2, #src, 2 do
			local guid = src[1] and src[k]
			if type(guid) == "string" and not (issecretvalue and issecretvalue(guid)) and not done[guid] then
				local npc = npcOf(guid)
				local p = seen and seen[guid]
				if npc and not p then
					local list = wanted(npc, {})
					if #list > 0 then
						seen = seen or {}
						p = { npc, list, held = {} }
						seen[guid] = p
					end
				end
				if p and name then p.held[name] = true end
			end
		end
	end
	local t = now()
	for guid, p in pairs(seen or {}) do
		for _, w in ipairs(p[2]) do
			local found = p.held[w[3]]
			for _, who in ipairs({ p[1], POOL }) do
				local r = row(key(who, w[1], w[2]), true)
				r[1], r[3] = r[1] + 1, t
				if found then r[2] = r[2] + 1 end
			end
		end
		done[guid] = true
		nDone = nDone + 1
		if nDone > 200 then done, nDone = {}, 0 end
	end
end

-- A body with nothing on it (Farm.lua F.bodyCheck): one try with no find for each quest item
-- this foe was about that you still need.
function R.emptyBody(guid)
	local npc = npcOf(guid)
	if not npc or done[guid] then return end
	local t = now()
	for _, w in ipairs(wanted(npc, {})) do
		for _, who in ipairs({ npc, POOL }) do
			local r = row(key(who, w[1], w[2]), true)
			r[1], r[3] = r[1] + 1, t
		end
	end
	done[guid] = true
	nDone = nDone + 1
	if nDone > 200 then done, nDone = {}, 0 end
end

-- This foe's own tries once there are a few, else every foe's for that objective together, so the
-- chance moves whichever of them you kill.
local function rowFor(npc, q, i)
	if not (npc and q and i) then return nil end
	local r = row(key(npc, q, i))
	if r and r[1] >= 5 then return r end
	local all = row(key(POOL, q, i))
	if all and all[1] > (r and r[1] or 0) then return all end
	return r
end

-- The chance to show for a foe and objective, from the database's `base` (a percent, or nil).
-- Nil when there is nothing to say yet.
function R.rate(npc, q, i, base)
	if base and base >= R.ALWAYS then return base end
	local r = rowFor(npc, q, i)
	if not r or r[1] == 0 then return base end
	if base then return (r[2] + base / 100 * R.WEIGHT) * 100 / (r[1] + R.WEIGHT) end
	if r[1] < 5 then return nil end                      -- nothing to lean on: say it after a few tries
	return r[2] * 100 / r[1]
end
-- yours alone, for a tooltip's "from your N kills": tries, finds
function R.mine(npc, q, i)
	local r = rowFor(npc, q, i)
	if not r then return 0, 0 end
	return r[1], r[2]
end

-- A chance in words, the farm page's way: whole under 10% would round 0.6% up to 1% and keep it
-- there, so it never seemed to move: "40%", "2.4%", "0.6%".
function R.pct(rate)
	if not rate then return nil end
	if rate >= 9.95 then return ("%d%%"):format(math.floor(rate + 0.5)) end
	return (("%.1f"):format(math.max(0.1, rate)):gsub("%.0$", "")) .. "%"
end
function R.listening() return false end
NR.on("LOOT_OPENED", function() R.looted() end)
