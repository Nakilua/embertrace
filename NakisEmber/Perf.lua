-- Embertrace: /ember perf, the built-in meter.
--   /ember perf              measure for 60 seconds
--   /ember perf 30           measure for 30 seconds
--   /ember perf 60 Polestar  also measure every addon whose name starts with "Polestar"
--   /ember perf last         show the last result again
--   /ember mem               what we hold once the game has tidied up (a full clean first),
--   /ember mem Polestar      ours and every "Polestar..." addon, side by side, same spot
-- It reports the game's frame times (average, worst, how many frames ran long), what
-- our own code cost per frame, and our memory. Measuring another addon needs the game's
-- script profiling: /console scriptProfile 1, then /reload. Profiling slows the game a
-- little for every addon, so compare runs made with it on, and turn it off after.
-- Results are kept in NakisRoadPerf (zone, numbers, client build; no names) so they can
-- be read back from the saved file.

local ADDON, NR = ...
if NR.twin then return end
local clock = debugprofilestop

local MAX_SAMPLES = 20000
local MEM_EVERY = 10      -- seconds between looks at our memory while measuring
local samples = {}        -- frame times in ms, reused between runs
local run                 -- the measurement in progress
local meter = CreateFrame("Frame")
meter:Hide()

local numAddOns = (C_AddOns and C_AddOns.GetNumAddOns) or GetNumAddOns
local addOnInfo = (C_AddOns and C_AddOns.GetAddOnInfo) or GetAddOnInfo

local function profiling()
	return GetCVar and GetCVar("scriptProfile") == "1" and UpdateAddOnCPUUsage and GetAddOnCPUUsage
end

local function memoryKB()
	if not (UpdateAddOnMemoryUsage and GetAddOnMemoryUsage) then return nil end
	UpdateAddOnMemoryUsage()
	return GetAddOnMemoryUsage(ADDON)
end

-- total CPU ms so far for every addon whose name starts with `prefix`
local function cpuOf(prefix)
	if not profiling() or not numAddOns then return nil end
	UpdateAddOnCPUUsage()
	local total, count = 0, 0
	local want = prefix:lower()
	for i = 1, numAddOns() do
		local name = addOnInfo(i)
		if name and name:lower():sub(1, #want) == want then
			total = total + (GetAddOnCPUUsage(name) or 0)
			count = count + 1
		end
	end
	return total, count
end

local function round(v, places)
	local m = 10 ^ (places or 2)
	return math.floor(v * m + 0.5) / m
end

local function show(r)
	NR.say(("perf, %ds in %s%s: %d frames, %.1f fps."):format(r.seconds, r.zone or "?", r.city and " (city mode)" or "", r.frames, r.fps))
	NR.say(("  game frame: avg %.2f ms, 99%% under %.2f ms, worst %.2f ms, %d over 33 ms."):format(r.frame_avg, r.frame_p99, r.frame_worst, r.frames_over_33))
	NR.say(("  my code: avg %.4f ms per frame, worst frame %.3f ms, %d calls."):format(r.ours_avg, r.ours_worst, r.ours_calls))
	if r.slowest_in then NR.say(("  slowest single call: %.3f ms, %s."):format(r.slowest_ms, r.slowest_in)) end
	if r.memory_kb then
		NR.say(("  my memory: %.0f KB, making %.1f KB per minute%s."):format(r.memory_kb, math.max(0, r.memory_growth_kb_min),
			r.memory_cleared and " (the game tidied up during the run; only what I made is counted)" or ""))
	end
	if r.sheet_hits then
		NR.say(("  where-you-are asks served without the map: %d; maps that fell back to the game: %d."):format(r.sheet_hits, r.sheet_misses or 0))
	end
	if r.memory_top then
		NR.say("  most memory made by: " .. r.memory_top .. ".")
	end
	if r.other then
		if r.other_avg then
			NR.say(("  %s (%d addons): avg %.4f ms per frame. Ours by the same measure: %.4f ms."):format(r.other, r.other_addons, r.other_avg, r.ours_cpu_avg or 0))
		else
			NR.say(("  %s: not measured. Type /console scriptProfile 1, then /reload, and run it again."):format(r.other))
		end
	end
end

local function finish()
	meter:Hide()
	local r, n = run, run.n
	run = nil
	if n < 2 then NR.say("perf: too few frames to measure.") return end
	local sum, worst, over = 0, 0, 0
	for i = 1, n do
		local v = samples[i]
		sum = sum + v
		if v > worst then worst = v end
		if v > 33 then over = over + 1 end
	end
	for i = n + 1, #samples do samples[i] = nil end
	table.sort(samples)
	local wall = (clock() - r.t0) / 1000
	local result = {
		seconds = round(wall, 0), frames = n, fps = round(n / wall, 1),
		frame_avg = round(sum / n), frame_p99 = round(samples[math.max(1, math.floor(n * 0.99))]),
		frame_worst = round(worst), frames_over_33 = over,
		ours_avg = round((NR.spent - r.spent0) / n, 4), ours_worst = round(r.oursWorst, 3),
		ours_calls = NR.calls - r.calls0,
		slowest_ms = round(NR.slowest.ms, 3), slowest_in = NR.slowest.what,
		zone = GetRealZoneText and GetRealZoneText() or nil, map = NR.map, city = NR.city or false,
		version = NR.version, build = select(2, GetBuildInfo()), profiling = profiling() and true or false,
		at = date and date("%Y-%m-%d %H:%M") or nil,
	}
	local mem = memoryKB()
	if mem and r.mem0 then
		-- What we made, not where we ended: the game's garbage collector can land mid-run and
		-- make the end lower than the start. So add up only the rises between looks; a fall
		-- is the collector clearing, and says nothing about how much we made.
		if mem > r.memLast then r.memMade = r.memMade + (mem - r.memLast) end
		result.memory_kb = round(mem, 0)
		result.memory_growth_kb_min = round(r.memMade / wall * 60, 1)
		result.memory_cleared = r.memCleared or nil
		if NR.travel then result.sheet_hits, result.sheet_misses = (NR.travel.sheetHits or 0) - (r.sheet0 or 0), NR.travel.sheetMisses or 0 end
	end
	-- the five handlers that made the most, in KB per minute
	local by = NR.memBy
	NR.memBy = nil
	if by then
		local list = {}
		for what, kb in pairs(by) do list[#list + 1] = { what = what, kb = kb } end
		table.sort(list, function(a, b) return a.kb > b.kb end)
		local parts = {}
		for i = 1, math.min(5, #list) do
			parts[i] = ("%s %.0f KB/min"):format(list[i].what, list[i].kb / wall * 60)
		end
		if #parts > 0 then result.memory_top = table.concat(parts, "; ") end
	end
	if r.other then
		result.other = r.other
		local cpu, count = cpuOf(r.other)
		if cpu and r.otherCpu0 then
			result.other_addons = count
			result.other_avg = round((cpu - r.otherCpu0) / n, 4)
			local mine = cpuOf(ADDON)
			if mine and r.myCpu0 then result.ours_cpu_avg = round((mine - r.myCpu0) / n, 4) end
		end
	end
	NakisRoadPerf = NakisRoadPerf or {}
	NakisRoadPerf.runs = NakisRoadPerf.runs or {}
	local runs = NakisRoadPerf.runs
	runs[#runs + 1] = result
	while #runs > 50 do table.remove(runs, 1) end
	show(result)
	NR.profilingOff()
end

-- The runs ask for the game's script timing, and nothing ever
-- turned it off again: it stayed on in your settings and slowed every addon. Each run now
-- turns it off as it ends and says so (the game drops it at the next /reload).
function NR.profilingOff()
	if not (GetCVar and GetCVar("scriptProfile") == "1") then return false end
	local set = (C_CVar and C_CVar.SetCVar) or SetCVar
	if not (set and pcall(set, "scriptProfile", "0")) then return false end
	NR.say("  Script timing is now off again (it slows every addon a little). It stops at your next /reload.")
	return true
end

-- The only OnUpdate in the addon, and it exists only while a measurement runs. Its own
-- cost is kept out of "our code", since it is not there in normal play.
meter:SetScript("OnUpdate", function(_, elapsed)
	local r = run
	if not r then meter:Hide() return end
	local spent = NR.spent
	local mine = spent - r.lastSpent
	r.lastSpent = spent
	if r.n == 0 then
		r.n = -1 -- skip the first frame: it carries the cost of starting the run
		return
	elseif r.n < 0 then
		r.n = 0
		mine = 0
	end
	if mine > r.oursWorst then r.oursWorst = mine end
	if r.memSkip then
		r.memSkip = nil      -- the frame after a memory look carries its cost: not the game's own
		return
	end
	if r.mem0 and clock() - r.memAt >= MEM_EVERY * 1000 then
		local mem = memoryKB()
		if mem then
			if mem >= r.memLast then r.memMade = r.memMade + (mem - r.memLast) else r.memCleared = true end
			r.memLast = mem
		end
		r.memAt = clock()
		r.memSkip = true
	end
	if r.n < MAX_SAMPLES then
		r.n = r.n + 1
		samples[r.n] = elapsed * 1000
	end
	if clock() - r.t0 >= r.length * 1000 then finish() end
end)

local function start(seconds, other)
	if run then NR.say("perf: already measuring.") return end
	seconds = math.max(5, math.min(seconds or 60, 300))
	run = { sheet0 = NR.travel and NR.travel.sheetHits or 0, length = seconds, other = other, n = 0, oursWorst = 0,
		t0 = clock(), spent0 = NR.spent, lastSpent = NR.spent, calls0 = NR.calls, mem0 = memoryKB() }
	run.memLast, run.memMade, run.memAt = run.mem0, 0, run.t0
	NR.slowest.ms, NR.slowest.what = 0, nil
	NR.memBy = {}
	if other then
		run.otherCpu0 = cpuOf(other)
		run.myCpu0 = cpuOf(ADDON)
	end
	NR.say(("perf: measuring for %d seconds%s. Stand where you want it measured."):format(seconds, other and (" against " .. other) or ""))
	meter:Show()
end

-- /ember mem: memory held, the fair way. GetAddOnMemoryUsage counts garbage that hasn't been
-- swept yet, so a plain look swings by megabytes from one second to the next. Here the game
-- does a full clean first, then every addon is read on the same breath: ours (the three parts)
-- and, if named, another addon family, so the numbers can be put side by side.
local function heldBy(prefix)
	local count_ = (C_AddOns and C_AddOns.GetNumAddOns) or GetNumAddOns
	local info = (C_AddOns and C_AddOns.GetAddOnInfo) or GetAddOnInfo
	if not (count_ and info) then return 0, 0, {} end
	local want, total, count, parts = prefix:lower(), 0, 0, {}
	for i = 1, count_() do
		local name = info(i)
		if name and name:lower():sub(1, #want) == want then
			local kb = GetAddOnMemoryUsage(name) or 0
			if kb > 0 then
				total, count = total + kb, count + 1
				parts[#parts + 1] = { name = name, kb = kb }
			end
		end
	end
	table.sort(parts, function(a, b) return a.kb > b.kb end)
	return total, count, parts
end

local function memory(other)
	if not (UpdateAddOnMemoryUsage and GetAddOnMemoryUsage) then NR.say("mem: the game doesn't say.") return end
	local t0 = clock()
	collectgarbage("collect")
	UpdateAddOnMemoryUsage()
	local _, _, parts = heldBy(ADDON)
	-- the parts Embertrace is made of; any other folder that goes by our name is
	-- named apart
	local SHIPPED = { NakisEmber = true, NakisEmber_QuestDB = true, NakisEmber_Spawns = true, NakisEmber_Lookup = true, NakisEmber_Farm = true,
		NakisEmber_Pages = true, NakisEmber_Gear = true, NakisEmber_Sixty = true, NakisEmber_Trades = true, NakisEmber_Tips = true, NakisEmber_Prices = true, NakisEmber_Fishing = true, NakisEmber_FishingFacts = true, NakisEmber_FishingBook = true, NakisEmber_Guild = true, NakisEmber_GuildHall = true, NakisEmber_GroundEast = true, NakisEmber_GroundWest = true, NakisEmber_Inside = true, NakisEmber_InsideEast = true, NakisEmber_InsideWest = true, NakisEmber_Pack = true, NakisEmber_Pets = true }
	local ours, extra = 0, {}
	for _, p in ipairs(parts) do
		if SHIPPED[p.name] then ours = ours + p.kb else extra[#extra + 1] = ("%s %.0f KB"):format(p.name, p.kb) end
	end
	local result = { kind = "mem", kb = round(ours, 0), extra = #extra > 0 and table.concat(extra, ", ") or nil, zone = GetRealZoneText and GetRealZoneText() or nil,
		version = NR.version, build = select(2, GetBuildInfo()), at = date and date("%Y-%m-%d %H:%M") or nil,
		clean_ms = round(clock() - t0, 1), parts = {} }
	for _, p in ipairs(parts) do
		if SHIPPED[p.name] then result.parts[#result.parts + 1] = ("%s %.0f KB"):format(p.name, p.kb) end
	end
	if other then
		local kb, count = heldBy(other)
		result.other, result.other_kb, result.other_addons = other, kb and round(kb, 0), count
	end
	NakisRoadPerf = NakisRoadPerf or {}
	NakisRoadPerf.mem = NakisRoadPerf.mem or {}
	local list = NakisRoadPerf.mem
	list[#list + 1] = result
	while #list > 50 do table.remove(list, 1) end
	NR.say(("memory held after a full clean, in %s: %.1f MB (%s)."):format(result.zone or "?", result.kb / 1024, table.concat(result.parts, ", ")))
	if result.extra then NR.say("  not counted (not in the build others get): " .. result.extra .. ".") end
	if other then
		if result.other_addons and result.other_addons > 0 then
			NR.say(("  %s (%d addons) on the same breath: %.1f MB."):format(other, result.other_addons, result.other_kb / 1024))
		else
			NR.say(("  %s: no addon by that name is loaded."):format(other))
		end
	end
	NR.say("  (the clean itself can hitch the game for a moment; that's the measuring, not Embertrace.)")
	return result
end
NR.perfMemory = memory

SLASH_NAKISROAD1, SLASH_NAKISROAD2, SLASH_NAKISROAD3 = "/ember", "/embertrace", "/road"   -- (/road: its name until 0.50.366, still answered)
-- Other Forever addons have an ember in their name too, and some of them answer /ember. A word that some other addon already
-- answers is left to it, so nobody gets the wrong window by chance; /ember gone means a line that says what to type.
-- Looked at once, a frame after login (many addons only take their words during it), before anything is typed.
local function words()
	local taken, free, was = {}, {}, { "/ember", "/embertrace", "/road" }
	for name in pairs(SlashCmdList) do
		if name ~= "NAKISROAD" and type(name) == "string" then
			local i = 1
			local w = _G["SLASH_" .. name .. i]
			while type(w) == "string" do
				taken[w:lower()] = true
				i = i + 1
				w = _G["SLASH_" .. name .. i]
			end
		end
	end
	for _, w in ipairs(was) do if not taken[w] then free[#free + 1] = w end end
	if #free == 0 or #free == #was then return end
	for i = 1, #was do _G["SLASH_NAKISROAD" .. i] = free[i] end
	if free[1] ~= "/ember" and NakisRoadSettings and NakisRoadSettings.wordTold ~= free[1] then
		NakisRoadSettings.wordTold = free[1]
		C_Timer.After(8, function() NR.say(("Another addon already answers /ember. For this one, type %s."):format(free[1])) end)
	end
end
NR.on("PLAYER_LOGIN", function() C_Timer.After(0, words) end)
SlashCmdList.NAKISROAD = function(msg)
	local cmd, a, b = strsplit(" ", msg or "")
	cmd = (cmd or ""):lower()
	if cmd == "perf" then
		if (a or ""):lower() == "last" then
			local runs = NakisRoadPerf and NakisRoadPerf.runs
			if runs and #runs > 0 then show(runs[#runs]) else NR.say("perf: nothing measured yet.") end
			return
		end
		local seconds = tonumber(a)
		start(seconds, seconds and b or a)
	elseif cmd == "mem" then
		memory(a ~= "" and a or nil)
	elseif cmd == "tracker" and NR.tracker then
		NR.tracker.toggle()
	else
		NR.say(("I don't know \"%s\". /ember help lists what you can type."):format(cmd))
	end
end
