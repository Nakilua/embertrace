-- Embertrace: /ember hitch, the hitch catcher.
--   /ember hitch        start catching for 15 minutes; play as you always do
--   /ember hitch show   what it caught, and who was busy when it happened
--   /ember hitch off    stop (it stops by itself too)
-- A hitch is one frame much longer than the ones round it. For each one this writes down how
-- long it was, which addons were busy in it (the game's own addon profiler: it needs no
-- /console scriptProfile), how much of it was ours, what happened just before (a shapeshift, a
-- cast, a fight ending), and whether the garbage collector ran. Then it says which of four
-- things held the game up: an addon's code, our code, the garbage collector, or the game itself
-- (drawing, loading, the graphics driver), which no addon can change.
-- Nothing runs unless asked: while it is off the frame is hidden and nothing is registered.

local NR = _G.EmbertracePagesHost
if not NR then return end
local ADDON = NR.name
local H = NR.hitch         -- (its stand-in, Polish.lua beside the core, loads this file when it is first asked for)

H.LIMIT = 25           -- ms: a frame this long is felt at 100 fps and up
H.SKIP = 2000          -- ms: longer is a loading screen or the game in the background, not a hitch
H.MINUTES = 15         -- it stops by itself
H.KEEP = 40            -- hitches kept in the saved file (the worst ones, not the first ones)
H.RATIO = 1.8          -- a hitch is also this many times the recent usual frame, so a steady 30 fps stretch is not a hitch
H.GC_DROP = 1500       -- KB: memory falling this much in one frame is the collector running
H.SHARE = 0.4          -- the addons together must hold this much of a frame to be blamed for it
H.BUSY = 5             -- ms: and the busiest one at least this much
H.WINDOW = 1.0         -- seconds: what happened this long before a hitch is named with it

local RING = 8
local ringName, ringTime, ringAt = {}, {}, 0
local f = CreateFrame("Frame")
f:Hide()
H.frame = f

local on, stopAt, lastSpent, lastKB, warm, skipped, startedAt, usual
local names = {}           -- the addons to ask about
local topName, topMs = {}, {}

local EVENTS = { "UPDATE_SHAPESHIFT_FORM", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_TARGET_CHANGED",
	"SPELLS_CHANGED", "QUEST_LOG_UPDATE", "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD" }
local UNIT_EVENTS = { "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_MODEL_CHANGED" }

local function round(v, places)
	local m = 10 ^ (places or 1)
	return math.floor(v * m + 0.5) / m
end

local function metrics()
	local P = C_AddOnProfiler
	local E = Enum and Enum.AddOnProfilerMetric
	local last = E and E.LastTime
	if P and P.GetAddOnMetric and last then return P, last end
end

local function loaded(name)
	local fn = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
	return fn and fn(name)
end

local function collect()
	for k = #names, 1, -1 do names[k] = nil end
	local count = (C_AddOns and C_AddOns.GetNumAddOns) or GetNumAddOns
	local info = (C_AddOns and C_AddOns.GetAddOnInfo) or GetAddOnInfo
	if not (count and info) then return end
	for i = 1, count() do
		local name = info(i)
		if name and loaded(name) then names[#names + 1] = name end
	end
end

f:SetScript("OnEvent", function(_, event)
	local now = GetTime()
	if ringName[ringAt] == event and now - ringTime[ringAt] < 0.2 then      -- a flood of one event is one line
		ringTime[ringAt] = now
		return
	end
	ringAt = ringAt % RING + 1
	ringName[ringAt], ringTime[ringAt] = event, now
end)

-- what happened just before, newest first: "UPDATE_SHAPESHIFT_FORM 0.1s, PLAYER_REGEN_ENABLED 0.6s"
local function justBefore(now)
	local out
	for k = 0, RING - 1 do
		local at = (ringAt - k - 1) % RING + 1
		local name, t = ringName[at], ringTime[at]
		if not name or now - t > H.WINDOW then break end
		out = (out and out .. ", " or "") .. ("%s %.1fs"):format(name, now - t)
		if k >= 3 then break end
	end
	return out
end

local function record(ms, mine, dropKB)
	local rec = { at = date and date("%H:%M:%S") or nil, ms = round(ms), ours = round(mine, 2),
		combat = InCombatLockdown and InCombatLockdown() or nil,
		form = GetShapeshiftForm and GetShapeshiftForm() or nil,
		before = justBefore(GetTime()) }
	if dropKB and dropKB >= H.GC_DROP then rec.gc = round(dropKB, 0) end
	local P, last = metrics()
	if P then
		for k = 1, 3 do topName[k], topMs[k] = nil, 0 end
		local all = P.GetOverallMetric and P.GetOverallMetric(last)
		local sum = 0
		for i = 1, #names do
			local v = P.GetAddOnMetric(names[i], last) or 0
			sum = sum + v
			if v > topMs[3] then
				local k = 3
				while k > 1 and v > topMs[k - 1] do topName[k], topMs[k] = topName[k - 1], topMs[k - 1] k = k - 1 end
				topName[k], topMs[k] = names[i], v
			end
		end
		rec.all = round(all or sum)
		local parts
		for k = 1, 3 do
			if topName[k] and topMs[k] >= 0.5 then parts = (parts and parts .. ", " or "") .. ("%s %.1f"):format(topName[k], topMs[k]) end
		end
		rec.top = parts
		rec.busiest, rec.busiestMs = topName[1], round(topMs[1])
	end
	NakisRoadPerf = NakisRoadPerf or {}
	NakisRoadPerf.hitches = NakisRoadPerf.hitches or {}
	local list = NakisRoadPerf.hitches
	list[#list + 1] = rec
	NakisRoadPerf.hitchCount = (NakisRoadPerf.hitchCount or 0) + 1
	while #list > H.KEEP do      -- keep the worst, so a long smooth-ish stretch cannot push the real spikes out
		local low = 1
		for i = 2, #list do if list[i].ms < list[low].ms then low = i end end
		table.remove(list, low)
	end
end

function H.stop(why)
	if not on then return end
	on = false
	f:Hide()
	f:UnregisterAllEvents()
	H.report()
	if why == "time" then NR.say("hitch: done watching. /ember hitch starts it again.") end
end

f:SetScript("OnUpdate", function(_, elapsed)
	if not on then f:Hide() return end
	local ms = (elapsed or 0) * 1000
	local spent, kb = NR.spent or 0, collectgarbage("count")
	local mine, drop = spent - (lastSpent or spent), (lastKB or kb) - kb
	lastSpent, lastKB = spent, kb
	if warm > 0 then warm = warm - 1 return end         -- the first frames carry the cost of starting
	if ms >= H.SKIP then skipped = (skipped or 0) + 1 return end
	local base = usual or ms
	usual = base + (math.min(ms, base * 1.5) - base) * 0.1       -- slow to follow a spike, quick enough to follow a new steady rate
	if ms >= H.LIMIT and ms >= base * H.RATIO then
		local ok, err = pcall(record, ms, mine, drop)
		if not ok then      -- the game's profiler said no: stop, once, instead of an error on every frame
			on = false
			f:Hide()
			f:UnregisterAllEvents()
			NR.say("hitch: stopped, the game's profiler gave an error (" .. tostring(err):sub(1, 120) .. "). " .. (NR.forUs() and "Please send me this line." or NR.TELL))
			return
		end
	end
	if GetTime() >= stopAt then H.stop("time") end
end)

function H.start()
	if on then NR.say("hitch: already watching. /ember hitch show tells you what it found.") return end
	NakisRoadPerf = NakisRoadPerf or {}
	NakisRoadPerf.hitches = {}
	NakisRoadPerf.hitchCount = 0
	collect()
	for k = 1, RING do ringName[k], ringTime[k] = nil, nil end
	ringAt, on, skipped, warm, usual = 0, true, 0, 3, nil
	lastSpent, lastKB = NR.spent or 0, collectgarbage("count")
	startedAt = GetTime()
	stopAt = startedAt + H.MINUTES * 60
	for _, e in ipairs(EVENTS) do pcall(f.RegisterEvent, f, e) end
	for _, e in ipairs(UNIT_EVENTS) do
		if f.RegisterUnitEvent then pcall(f.RegisterUnitEvent, f, e, "player") else pcall(f.RegisterEvent, f, e) end
	end
	f:Show()
	NR.say(("hitch: watching for %d minutes. Play as usual, and after a few stutters type /ember hitch show."):format(H.MINUTES))
	if not metrics() then NR.say("  (the game can't tell me which addon was busy, only what happened just before.)") end
	if NR.profilingOff then NR.profilingOff() end          -- script timing slows every addon: off again (it says so)
end

-- Which of the four held a hitch up.
function H.cause(rec)
	if rec.busiest and rec.all and rec.all >= rec.ms * H.SHARE and (rec.busiestMs or 0) >= H.BUSY then
		return rec.busiest == ADDON and "Embertrace" or rec.busiest
	end
	if rec.ours >= rec.ms * H.SHARE and rec.ours >= H.BUSY then return "Embertrace" end
	if rec.gc then return "memory clean-up" end
	if rec.all then return "the game itself" end
	return "unknown"
end

local function tally(list, key)
	local by, order = {}, {}
	for _, rec in ipairs(list) do
		local k = key(rec)
		if k then
			local e = by[k]
			if not e then e = { name = k, n = 0, lo = math.huge, hi = 0 } by[k] = e order[#order + 1] = e end
			e.n = e.n + 1
			if rec.ms < e.lo then e.lo = rec.ms end
			if rec.ms > e.hi then e.hi = rec.ms end
		end
	end
	table.sort(order, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.name < b.name end)
	return order
end

function H.report()
	local list = NakisRoadPerf and NakisRoadPerf.hitches or {}
	local mins = startedAt and (GetTime() - startedAt) / 60 or 0
	local span = mins >= 1 and (" in %.0f minutes"):format(mins) or " in under a minute"
	if #list == 0 then
		NR.say(("hitch: no stutters over %d ms%s."):format(H.LIMIT, startedAt and span or ""))
		if on then NR.say("  still watching. Wait for a stutter, then /ember hitch show.") end
		return
	end
	local worst = 0
	for _, rec in ipairs(list) do if rec.ms > worst then worst = rec.ms end end
	local total = NakisRoadPerf.hitchCount or #list
	NR.say(("hitch: %d slow frames (over %d ms)%s, the worst %.0f ms.%s"):format(total, H.LIMIT, startedAt and span or "", worst,
		total > #list and (" Showing the worst %d."):format(#list) or ""))
	NR.say("  what slowed the game down:")
	local legend
	for k, e in ipairs(tally(list, H.cause)) do
		if k > 5 then break end
		NR.say(("    %s: %d time%s, %.0f to %.0f ms"):format(e.name, e.n, e.n == 1 and "" or "s", e.lo, e.hi))
		if e.name == "the game itself" then legend = "  \"the game itself\" means no addon was busy: it was drawing, loading or waiting on your graphics card."
		elseif e.name == "memory clean-up" then legend = "  \"memory clean-up\" is the game clearing out what your addons no longer use. Fewer busy addons means fewer of these." end
	end
	if legend then NR.say(legend) end
	local first = tally(list, function(rec) return rec.before and rec.before:match("^(%S+)") end)
	if #first > 0 then
		local parts = {}
		for k, e in ipairs(first) do
			if k > 4 then break end
			parts[#parts + 1] = ("%s x%d"):format(e.name, e.n)
		end
		NR.say("  what happened just before: " .. table.concat(parts, ", ") .. ".")
	end
	local gcs = 0
	for _, rec in ipairs(list) do if rec.gc then gcs = gcs + 1 end end
	if gcs > 0 then NR.say(("  the game was cleaning up memory in %d of them."):format(gcs)) end
	local fights = 0
	for _, rec in ipairs(list) do if rec.combat then fights = fights + 1 end end
	NR.say(("  %d of them in a fight, %d out of one. The details are saved when you /reload."):format(fights, #list - fights))
	if on then NR.say("  still watching.") end
end

function H.slash(arg)
	if arg == "show" or arg == "last" then H.report()
	elseif arg == "off" or arg == "stop" then
		if on then H.stop() else NR.say("hitch: not watching.") end
	else H.start() end
end
