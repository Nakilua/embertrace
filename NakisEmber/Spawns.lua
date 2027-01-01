-- Where a quest objective's work is: the mobs to kill, the mobs an item drops off, the
-- objects to click, as spots on the map. The data lives in the LoadOnDemand addon
-- NakisEmber_Spawns (made by questdb/tools/build_spawns.py, GPL v3, pfQuest and forever-db
-- spawn data credited in its THIRD_PARTY.md). Nothing loads until something asks; then only
-- the quest table is read and the one map asked about is unpacked, never the others.
local _, NR = ...
if NR.twin then return end

local DIGITS = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz()"
local val = {}
for i = 1, #DIGITS do val[DIGITS:sub(i, i)] = i - 1 end

local tried, ok = false, false
local function load()
	if NakisRoadSpawns then return true end
	if tried then return ok end
	tried = true
	ok = NR.fetch("NakisEmber_Spawns") and NakisRoadSpawns ~= nil
	return ok
end

local function split(s, sep)
	local out, i = {}, 1
	while true do
		local j = s:find(sep, i, true)
		if not j then out[#out + 1] = s:sub(i) break end
		out[#out + 1] = s:sub(i, j - 1)
		i = j + 1
	end
	return out
end

-- [map] = { [ref] = { {x, y}, ... } or false }: only the mobs and objects asked about are
-- unpacked, never a whole map, and the lot is let go when you change zone (a whole
-- map was unpacked and kept for every map ever asked about, a slow climb of a few MB a session).
local maps = {}
local BYTE = {}
for i = 1, #DIGITS do BYTE[DIGITS:byte(i)] = i - 1 end
local function points(m, ref)
	local here = maps[m]
	if not here then here = {} maps[m] = here end
	local list = here[ref]
	if list ~= nil then return list or nil end
	here[ref] = false
	local s = NakisRoadSpawns.m[m]
	if not s then return nil end
	local key = ref .. ":"
	local a
	if s:sub(1, #key) == key then a = #key + 1
	else
		local j = s:find("|" .. key, 1, true)
		a = j and j + #key + 1
	end
	if not a then return nil end
	local b = (s:find("|", a, true) or (#s + 1)) - 1
	list = {}
	local byte = string.byte
	for i = a, b - 3, 4 do
		local c1, c2, c3, c4 = byte(s, i, i + 3)
		list[#list + 1] = { (BYTE[c1] * 64 + BYTE[c2]) / 10, (BYTE[c3] * 64 + BYTE[c4]) / 10 }
	end
	here[ref] = list
	return list
end
local answers
function NR.forgetSpawns()
	for k in pairs(maps) do maps[k] = nil end
	for k in pairs(answers) do answers[k] = nil end
end
if NR.on then NR.on("ZONE_CHANGED_NEW_AREA", NR.forgetSpawns) end

-- Near spots become one area: { x, y, r, n } (centre, radius in map units, how many spots).
local CLUSTER = 7
local WIDE = 4                       -- radius (map units) of the patch a single "around here" spot becomes
local areaOf = setmetatable({}, { __mode = "k" })   -- [pts] = its areas, worked out once and kept as long as the spots are
local function areas(pts)
	if areaOf[pts] then return areaOf[pts] end
	local out = {}
	for _, p in ipairs(pts) do
		local hit
		for _, a in ipairs(out) do
			if (a.x - p[1]) ^ 2 + (a.y - p[2]) ^ 2 <= CLUSTER * CLUSTER then hit = a break end
		end
		if hit then
			hit.sx, hit.sy, hit.n = hit.sx + p[1], hit.sy + p[2], hit.n + 1
			hit.x, hit.y = hit.sx / hit.n, hit.sy / hit.n
		else
			out[#out + 1] = { x = p[1], y = p[2], sx = p[1], sy = p[2], n = 1, r = 0 }
		end
	end
	for _, a in ipairs(out) do
		for _, p in ipairs(pts) do
			if (a.x - p[1]) ^ 2 + (a.y - p[2]) ^ 2 <= CLUSTER * CLUSTER then
				local d = ((a.x - p[1]) ^ 2 + (a.y - p[2]) ^ 2) ^ 0.5
				if d > a.r then a.r = d end
			end
		end
		a.sx, a.sy = nil, nil
	end
	areaOf[pts] = out
	return out
end
NR.spawnAreas = areas

local KIND = { n = "npc", o = "object", a = "area" }
local quests = {}   -- quest id -> its parsed objectives

local function objectives(id)
	if quests[id] then return quests[id] end
	local list = {}
	quests[id] = list
	local s = NakisRoadSpawns.q[id]
	if not s then return list end
	for n, obj in ipairs(split(s, ";")) do
		local refs, ms = obj:match("^(.-)/(.*)$")
		local o = { refs = {}, maps = {} }
		if refs and refs ~= "" then
			for _, r in ipairs(split(refs, ",")) do
				local ref, rate = r:match("^([^@]+)@?(%d*)$")
				if ref then o.refs[#o.refs + 1] = { ref = ref, kind = KIND[ref:sub(1, 1)],
					id = tonumber(ref:match("^%a(%d+)")), rate = tonumber(rate) } end
			end
			for _, m in ipairs(split(ms, ",")) do o.maps[#o.maps + 1] = tonumber(m) end
		end
		list[n] = o
	end
	return list
end

-- NR.spawnsFor(questId, objectiveIndex [, map]) -> {
--   { map = uiMap, kind = "npc" | "object" | "area", id = npc/object id (nil for area),
--     rate = drop chance in % when the objective is an item that drops off it, else nil,
--     pts = { {x, y}, ... } in 0-100 map units, areas = { {x, y, r, n}, ... },
--     wide = true when it is one "around here" spot, to draw as a patch with no dot },
--   ... }
-- Objective index is 1-based in the order the quest lists them (the order the card shows).
-- Pass `map` to get only the entries on that map, which is all a map overlay needs.
-- Returns {} when nothing is known; never errors.
-- The answer is kept (until you change zone, with the spots it holds) and the same table is handed
-- back next time: callers read it and never change it.
answers = {}                         -- [map or 0][quest][objective] = the list
local NONE = {}
function NR.spawnsFor(questId, index, map)
	questId = tonumber(questId)
	if not questId or not load() then return {} end
	index = tonumber(index) or 1
	local byQ = answers[map or 0]
	if not byQ then byQ = {} answers[map or 0] = byQ end
	local byI = byQ[questId]
	if not byI then byI = {} byQ[questId] = byI end
	if byI[index] then return byI[index] end
	local o = objectives(questId)[index]
	if not o then byI[index] = NONE return NONE end
	local out = {}
	byI[index] = out
	for _, m in ipairs(o.maps) do
		if not map or map == m then
			for _, r in ipairs(o.refs) do
				local pts = points(m, r.ref)
				if pts and #pts > 0 then
					local ar = areas(pts)
					-- one spot that is only "around here" (the objective's own area, no mob or object
					-- to stand on) is drawn as a patch of ground, never as a lone dot that claims more
					if r.kind == "area" and #pts == 1 then
						ar[1].r, ar[1].wide = WIDE, true
					end
					out[#out + 1] = { map = m, kind = r.kind, id = r.kind ~= "area" and r.id or nil,
					                  rate = r.rate, pts = pts, areas = ar, wide = ar[1] and ar[1].wide or nil }
				end
			end
		end
	end
	return out
end

-- NR.spawnMaps(questId, index) -> the uiMaps this objective's work is on (cheap: loads no map).
function NR.spawnMaps(questId, index)
	questId = tonumber(questId)
	if not questId or not load() then return {} end
	local o = objectives(questId)[tonumber(index) or 1]
	return o and o.maps or {}
end

-- NR.spawnRefs(questId, index) -> { {kind = "npc"|"object"|"area", id, rate}, ... }: who or
-- what an objective is about, without unpacking any map (for tooltips).
function NR.spawnRefs(questId, index)
	questId = tonumber(questId)
	if not questId or not load() then return {} end
	local o = objectives(questId)[tonumber(index) or 1]
	return o and o.refs or {}
end
