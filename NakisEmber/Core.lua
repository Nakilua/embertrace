-- Embertrace: engine core.
-- The rule this file exists to keep: do almost nothing per frame.
--   * No OnUpdate here. Work happens when the game says something changed.
--   * Noisy events (bags, quest log) only set a flag. One batched pass, a few times a
--     second at most, does the work, and nothing runs when no flag is set.
--   * Every entry point into our code is timed, so /ember perf can report what we cost.

local ADDON, NR = ...
NR.name = ADDON
NR.version = "0.50.410"
-- Is the game in English? In any other language its words are none of ours: what needs reading stays quiet there.
NR.english = (GetLocale and GetLocale() or "en"):find("^en") ~= nil

-- Our folders were called NakisRoad until 0.50.393. A whole old copy beside this one would run everything twice, so
-- this one steps back and says so. (The small folder that only hands over old saves carries a mark in its .toc.)
do
	local A = C_AddOns
	if A and A.IsAddOnLoaded and A.GetAddOnMetadata and A.IsAddOnLoaded("NakisRoad") and not A.GetAddOnMetadata("NakisRoad", "X-Saves-Only") then NR.twin = true end
end
if NR.twin then
	local f = CreateFrame("Frame")
	f:RegisterEvent("PLAYER_LOGIN")
	f:SetScript("OnEvent", function()
		C_Timer.After(6, function()
			print("|cffd9a45bEmbertrace|r: an older copy is still in your AddOns folder (NakisRoad), so the new one is waiting. Nothing is lost. Close WoW, delete every folder that starts with NakisRoad, then put all the folders from your new file in.")
		end)
	end)
	return
end

-- Is this addon in your AddOns folder at all? A file that only helps beside another addon asks this first and stops
-- there without it, so its code is let go again. True when the game can't say.
function NR.around(name)
	local ask = C_AddOns and C_AddOns.DoesAddOnExist
	return not ask or ask(name) and true or false
end

local clock = debugprofilestop

-- Client gaps the selftest found on Forever: the old globals moved into C_ tables.
function NR.itemCount(item)
	local f = (C_Item and C_Item.GetItemCount) or GetItemCount
	return f and f(item) or 0
end
-- With what the bank holds (the game remembers it after a visit). Bags alone when the client
-- has no bank count.
function NR.itemCountBank(item)
	local f = (C_Item and C_Item.GetItemCount) or GetItemCount
	if not f then return 0 end
	local ok, n = pcall(f, item, true)
	return ok and tonumber(n) or f(item) or 0
end
function NR.itemCooldown(item)
	local f = (C_Container and C_Container.GetItemCooldown) or (C_Item and C_Item.GetItemCooldown) or GetItemCooldown
	if not f then return nil end
	return f(item)
end
-- Is this spell, recipe or ability yours? The two old names only live on in the game's own helper file, which a setting
-- can switch off.
function NR.knows(spell)
	if not spell then return false end
	local B = C_SpellBook
	if B and B.IsSpellKnown then
		return B.IsSpellKnown(spell) or (B.IsSpellInSpellBook and B.IsSpellInSpellBook(spell, 0, false)) or false  -- (0: your own book, and no spell a later one took the place of)
	end
	return (IsPlayerSpell and IsPlayerSpell(spell)) or (IsSpellKnown and IsSpellKnown(spell)) or false
end
-- Do you wear this item (its number or its name)?
function NR.wears(item)
	local f = (C_Item and C_Item.IsEquippedItem) or IsEquippedItem
	return item and f and f(item) or false
end
-- Copper as the game writes money, with its own little coins ("60s" can read as seconds). Nil when it has no such call.
function NR.coinText(copper, size)
	local f = (C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString) or GetCoinTextureString
	return f and copper and f(copper, size) or nil
end
-- Your whole name: two characters in Forever can share a first name, never first name and surname.
function NR.wholeName()
	if not UnitName then return nil end
	local first, last = UnitName("player")
	return first and last and last ~= "" and first .. " " .. last or first
end

-- Patterns that read one of the game's own sentences back, in any language. `fmt` is the game's text ("%s dies, you
-- gain %d experience.", "%1$s stirbt, Ihr bekommt %2$d Erfahrung."); each pattern captures only its value number `want`.
-- `last`: read no further than the values up to that one. `loose`: it may stand anywhere in a line. Some texts hold
-- their grammar inside ("|1a;b;" and "|4one:few:many;", where the game picks a form): a line may still have it as
-- written or hold the form picked, so there is a pattern for each. An empty list when there is no text or it can't be read.
local NUMBER = "%d[%d%., '\194\160\226\128\175]*"      -- (1,234 and 1.234, and the narrow spaces some languages put there)
local function safe(s) return (s:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")) end
function NR.readBack(fmt, want, last, loose)
	local out = { loose and "" or "^" }
	if type(fmt) ~= "string" then return {} end
	local function add(...)
		local was = out
		out = {}
		for _, head in ipairs(was) do for i = 1, select("#", ...) do out[#out + 1] = head .. (select(i, ...)) end end
	end
	local at, n, left = 1, 0, last
	while at <= #fmt do
		local rest = fmt:sub(at)
		local plain = rest:match("^[^%%|]+")
		local all, slot, kind = rest:match("^(%%(%d*)%$?([sd]))")
		local code, forms = rest:match("^(|4([^;]*);)")
		if not code then code, forms = rest:match("^(|1([^;]*;[^;]*);)") end
		if plain then
			add(safe(plain))
			at = at + #plain
			if left == 0 then return out end
		elseif all then
			n = n + 1
			local value = kind == "d" and NUMBER or ".-"
			add((tonumber(slot) or n) == want and "(" .. value .. ")" or value)
			at = at + #all
			if left and (tonumber(slot) or n) <= last then
				left = left - 1
				if left == 0 and kind == "d" then return out end      -- (words end where the text goes on: read that bit too)
			end
		elseif code then
			local each = { safe(code) }
			for form in forms:gmatch("[^:;]+") do each[#each + 1] = safe(form) end
			add(unpack(each))
			at = at + #code
		elseif rest:sub(1, 2) == "%%" then add("%%") at = at + 2
		elseif rest:sub(1, 1) == "|" then add("|") at = at + 1
		else return {} end
	end
	if not loose then add("$") end
	return out
end

-- "Kobold Vermin slain" -> "Kobold Vermin"; nil when the words don't speak of a kill. In another language the game's own
-- pattern says how it words one ("%s getötet: %d/%d"). Where it has no word for it (Spanish, Portuguese), we can't tell.
function NR.bare(text)      -- a goal without its count: "Kobold Vermin slain: 3/8" -> "Kobold Vermin slain"
	return (text:gsub("\194\160", " "):gsub("%s*:?%s*%d+%s*/%s*%d+%s*:?%s*", " "):gsub("^%s+", ""):gsub("%s+$", ""))
end
local slainAs
function NR.slain(name)
	local who = name:match("^(.-)%s+slain$") or name:match("^(.-)%s+killed$")
	if who then return who end
	if not slainAs then
		local fmt = type(QUEST_MONSTERS_KILLED) == "string" and NR.bare((QUEST_MONSTERS_KILLED:gsub("%%%d?%$?d", "1"))) or ""
		slainAs = fmt:gsub("%%1?%$?s", ""):find("%S") and NR.readBack(fmt, 1) or {}
	end
	for _, pat in ipairs(slainAs) do
		who = name:match(pat)
		if who and who ~= "" then return who end
	end
end
-- The thing a goal asks for, without its count: "Kodo Bone: 3/10" and "3/10 Kodo Bone" -> "Kodo Bone".
function NR.goalItem(text)
	text = text:gsub("\194\160", " ")      -- (French puts a space that isn't one before its colon)
	return ((text:match("^(.-)%s*:%s*%d+%s*/%s*%d+") or text:match("^%d+%s*/%s*%d+%s+(.+)$") or text):gsub("%s+$", ""))
end

-- Forever has no global GetItemInfo (selftest, 0.43.0): it lives in C_Item now.
function NR.itemInfo(item)
	local f = (C_Item and C_Item.GetItemInfo) or GetItemInfo
	if not f or item == nil then return nil end
	return f(item)
end
-- Minimap yards across, by zoom level. Forever has no Minimap:GetViewRadius.
local OUT = { [0] = 466.67, 400, 333.33, 266.67, 200, 133.33 }
local IN  = { [0] = 300, 240, 180, 120, 80, 50 }
function NR.minimapRadius()
	if not Minimap then return nil end
	if C_Minimap and C_Minimap.GetViewRadius then
		local ok, r = pcall(C_Minimap.GetViewRadius)
		if ok and type(r) == "number" and r > 0 then return r end
	end
	if Minimap.GetViewRadius then return Minimap:GetViewRadius() end
	local z = Minimap.GetZoom and Minimap:GetZoom() or 0
	local t = (IsIndoors and IsIndoors()) and IN or OUT
	return (t[z] or t[0]) / 2
end
-- Lua's random without reseeding: Forever leaves math.randomseed nil.
function NR.random(n)
	if fastrandom then return fastrandom(1, n) end
	return math.random(n)
end
NR.spent = 0      -- ms spent inside our code since load
NR.calls = 0

-- Errors: caught, kept, and said once, so a bug never floods your chat or your frames.
-- They are saved with the speed runs (NakisRoadPerf.errors) for whoever fixes them.
NR.errors = 0
local told = {}
local function caught(err, co)      -- co: the coroutine it happened in, when it did in one (work done in slices)
	NR.errors = NR.errors + 1
	local msg = tostring(err)
	NakisRoadPerf = NakisRoadPerf or {}
	local list = NakisRoadPerf.errors or {}
	NakisRoadPerf.errors = list
	-- one that comes back is counted, not written again: a loud one would take every place from the rest
	local again
	for i = 1, #list do
		if list[i].msg == msg and list[i].version == NR.version then again = list[i] break end
	end
	if again then again.times = (again.times or 1) + 1
	elseif #list < 25 then
		list[#list + 1] = { version = NR.version, msg = msg,
			stack = debugstack and (co and debugstack(co, 1, 8, 0) or debugstack(2, 8, 0)) or nil, when = date and date("%Y-%m-%d %H:%M") or nil }
	end
	if not told[msg] then
		told[msg] = true
		NR.say((NR.forUs and NR.forUs() and "something went wrong, so I skipped it and saved it to be fixed: " or "Something went wrong, so I skipped it. You can just keep playing. Please tell me on CurseForge what it says here: ") .. msg)
	end
end
NR.caught = caught
-- Runs fn: its error is caught and kept with the place it happened in (`timed` only knows who called). true: it went well.
function NR.try(fn, a, b, c, d, e)
	return (xpcall(function() fn(a, b, c, d, e) end, function(err) caught(err) end))
end

-- Wrap a function so its run time is counted and its errors caught. Used for every
-- handler we register.
-- The slowest single call since /ember perf started, and where it was made: the file and
-- line that registered it ("Guide.lua:801"), found once when it was registered, never
-- while it runs. A frame's worst can be one heavy handler; this names it.
NR.slowest = { ms = 0 }
local function origin(level)
	local s = debugstack and debugstack(level, 1, 0)
	-- "Interface/AddOns/NakisEmber/Guide.lua:801: in ..." or '[string "@Interface/.../Guide.lua"]:801: in ...'
	local file, line = (s or ""):match('([%w_]+%.lua)"?%]?:(%d+)')
	return file and (file .. ":" .. line) or "?"
end
NR.origin = origin
local function slow(dt, what)
	local w = NR.slowest
	if dt > w.ms then w.ms, w.what = dt, what end
end
NR.noteSlow = slow

-- What each handler makes in memory, only while /ember perf is measuring (NR.memBy is
-- nil the rest of the time, so normal play pays nothing). A fall during a call is the
-- game's collector stepping in, not something we freed: it counts as nothing.
local gcCount = collectgarbage
local function made(by, kb)
	if kb > 0 and by then NR.memBy[by] = (NR.memBy[by] or 0) + kb end
end

-- "14,200": one way to write a big number everywhere (the escort and elite banners, the dungeon
-- line, the hand-ins): the game's own separators where it has them, the same commas where it doesn't.
function NR.big(n)
	n = math.floor((tonumber(n) or 0) + 0.5)
	if BreakUpLargeNumbers then return BreakUpLargeNumbers(n) end
	local s, k = tostring(n), 1
	while k > 0 do s, k = s:gsub("^(-?%d+)(%d%d%d)", "%1,%2") end
	return s
end

local inside = 0      -- how many of ours are running, one in the other: only the outermost adds to NR.spent, or its time counts twice
function NR.timed(fn, name)
	local from = false                    -- false: a wrapper whose own handlers are timed one by one
	if name ~= false then from = name or origin(3) end
	return function(...)
		local m = NR.memBy and from ~= false and gcCount("count")
		local t = clock()
		inside = inside + 1
		local ok, err = pcall(fn, ...)
		inside = inside - 1
		local dt = clock() - t
		if inside == 0 then NR.spent = NR.spent + dt end
		NR.calls = NR.calls + 1
		if from ~= false then slow(dt, from) end
		if m then made(from, gcCount("count") - m) end
		if not ok then caught(err) end
	end
end

-- ---------------------------------------------------------------- our other folders
-- NR.fetch loads one of them and keeps the game's reason when it won't ("DISABLED", "MISSING"); NR.gone(folder) says it to
-- the player in one sentence, nil when all is well or nobody asked for it yet. While it loads, the folder finds us under a
-- global named after it (EmbertracePagesHost), or under `host`.
local gone = {}
function NR.fetch(folder, host)
	host = host or "Embertrace" .. folder:match("[^_]+$") .. "Host"
	local was = _G[host]
	_G[host] = NR
	local ok, there, why = pcall((C_AddOns and C_AddOns.LoadAddOn) or LoadAddOn, folder)
	_G[host] = was
	gone[folder] = ok and not there and why and tostring(why) or nil
	return ok
end
function NR.gone(folder)
	local why = gone[folder]
	if not why then return nil end
	if why:find("MISSING") then return ("The game can't find the %s folder. Check that it's in AddOns, then close the game all the way and start it again."):format(folder) end
	local ok, _, title = pcall((C_AddOns and C_AddOns.GetAddOnInfo) or GetAddOnInfo, folder)
	title = ok and title or folder
	if why:find("DISABLED") then return title .. " is switched off. Tick it in the game's AddOns list, then type /reload." end
	return ("%s didn't load (%s). Put every NakisEmber folder in AddOns again, then start the game again."):format(title, why)
end

-- ---------------------------------------------------------------- the pages, loaded when first wanted
-- The welcome, What's new and tips, the level-up card, the rare book, Nearest, the world map strip
-- and the dungeon offer's figures live in NakisEmber_Pages (load on demand), so none of them is held
-- until it is first wanted. Their stand-ins here load them and hand over. true when they are there.
local PG = {}
NR.pages = PG
local tried, there = false, false
function PG.load()
	if NR.pages.loaded then return true end
	if tried then return there end
	tried = true
	NR.fetch("NakisEmber_Pages")
	there = NR.pages.loaded and true or false
	return there
end
function PG.need()      -- the same for something you asked for: without them it says why
	if PG.load() then return true end
	NR.say(NR.gone("NakisEmber_Pages") or "Embertrace Pages didn't load. Close the game all the way and start it again.")
end
-- The functions `names` of table t come with the pages: asking t for one loads them first.
function PG.forward(t, names)
	local want = {}
	for name in names:gmatch("%S+") do want[name] = true end
	setmetatable(t, { __index = function(_, k)
		if want[k] and PG.load() then return rawget(t, k) end
	end })
end

-- ---------------------------------------------------------------- level 60
-- At 60 the card, the arrow and the maps leave the route and show what is left to do. NR.atSixty
-- is the one flag every part asks; NakisEmber_Sixty is loaded only when it is true, so nobody else holds it.
local SX = {}
NR.sixty = SX
function SX.cap() return (GetMaxPlayerLevel and GetMaxPlayerLevel()) or 60 end
function SX.view() return NR.atSixty or SX.guide or false end      -- the level 60 view is on, whichever of its tabs is open
local asked
function SX.load()
	if SX.loaded or asked then return SX.loaded or false end
	asked = true
	NR.fetch("NakisEmber_Sixty")
	local why = NR.gone("NakisEmber_Sixty")
	if why then C_Timer.After(5, function() NR.say(why) end) end
	return SX.loaded or false
end
-- A zone's guide open in its own tab is levelled at 60 too, for as long as it is the open tab (the other tab is the list):
-- SX.guide says so, and NR.atSixty is off meanwhile. (Read off the saved tab: asking NR.tabs would read every guide.)
-- `level`: the new one on the ding, where UnitLevel still says the old. -> true when the flag changed
function SX.check(level)
	level = level or (UnitLevel and UnitLevel("player")) or 1
	local c, on = NakisRoadChar, level >= SX.cap() and NR.opt("endgame") ~= false
	local tab = on and c and type(c.tabs) == "table" and c.tabs[c.tab or 1]
	on = on and SX.load()
	SX.guide = on and tab and tab.k == "zone" or false
	on = on and not SX.guide
	if on == (NR.atSixty or false) then return false end
	NR.atSixty = on
	return true
end
-- The flag changed: everything that looks different at 60 is drawn again.
function SX.apply()
	if NR.side and NR.side.back then NR.side.back() end      -- (a trip belongs to the side it started on)
	if not NR.atSixty and NR.guide and NR.guide.choose and not NR.guide.route then NR.guide.choose() end      -- (the guides were never read: now they are)
	if NR.travel and NR.travel.update then NR.travel.update() end
	if NR.guide and NR.guide.onChange then NR.guide.onChange() end      -- the card, arrow, buttons, box and book
	if NR.pins then NR.pins.forget() NR.pins.syncGameMarks() end
end

-- Your running speed, or nil while the game hides it from addons (a "secret" number: comparing it is an error).
function NR.speed()
	local v = GetUnitSpeed and GetUnitSpeed("player") or 0
	if type(v) ~= "number" or (issecretvalue and issecretvalue(v)) then return nil end
	return v
end

NR.EMBER_ICON = "|TInterface\\AddOns\\NakisEmber\\Art\\ember-bright:0|t"      -- our ember, as big as the line's text
-- the ember in chat, a quarter bigger than the letters: at their own size its flame is hard to see
function NR.chatEmber()
	local f = DEFAULT_CHAT_FRAME
	local ok, _, size = pcall(f.GetFont, f)
	return (NR.EMBER_ICON:gsub(":0|t", ":" .. (ok and type(size) == "number" and math.floor(size * 1.25 + 0.5) or 0) .. "|t"))
end
-- A name that ends in its own mark takes no full stop after it ("Skipped Princess Must Die!").
function NR.stop(msg) return (msg:gsub("([?!])%.%f[^.]", "%1")) end
function NR.say(msg, icon)
	local word = SLASH_NAKISROAD1
	if word and word ~= "/ember" and not msg:find("answers /ember", 1, true) then msg = msg:gsub("/ember%f[^%w]", word) end      -- (another addon has /ember: say the word that works)
	DEFAULT_CHAT_FRAME:AddMessage((icon and NR.chatEmber() .. " " or "") .. "|cffe8782aEmbertrace|r: " .. NR.stop(msg))
end

-- ---------------------------------------------------------------- the quest log, read once
-- The game builds a new table for every quest and every goal each time it is asked, and after a kill some ten parts of
-- ours ask the same things. NR.questLog is C_QuestLog with those two answers remembered: until the next quest event, and
-- never longer than NR.LOG_LIFE seconds. Everything else goes straight to the game. Never write in what it hands out.
NR.LOG_LIFE = NakisRoadLogLife or 5      -- (the tests move their made-up log without an event: 0, nothing remembered)
local GQL = C_QuestLog or {}
local infoOf, goalsOf, readAt = {}, {}, nil
function NR.dropLog()
	if not readAt then return end
	readAt = nil
	for k in pairs(infoOf) do infoOf[k] = nil end
	for k in pairs(goalsOf) do goalsOf[k] = nil end
end
local function remember(kept, name)
	return GQL[name] and function(id)
		local t = GetTime and GetTime()
		if not readAt or not t or t - readAt >= NR.LOG_LIFE then NR.dropLog() readAt = t or 0 end
		local v = kept[id]
		if v == nil and id then
			v = GQL[name](id)
			if NR.goalWords and kept == goalsOf and v then NR.nameGoals(id, v) end
			kept[id] = v
		end
		return v
	end
end
-- In a game in another language the log's words are none of ours. Data/GoalWords.lua knows what each line is called in English:
-- it gets that as `en`, if the list is as long, each of the same kind and asks for as many. One that differs: no names at all.
function NR.nameGoals(q, goals)
	local words = NR.goalWords[q]
	if type(words) == "string" then
		local list = {}
		for kind, need, name in words:gmatch("(%a)(%d+) ([^;]+)") do list[#list + 1] = { kind, tonumber(need), name } end
		NR.goalWords[q], words = list, list
	end
	if not words or #words ~= #goals then return end
	for i, w in ipairs(words) do
		local o = goals[i]
		local kind, need = NR.tips.read(o.type), NR.tips.read(o.numRequired)
		if w[1] ~= "o" and kind and kind:sub(1, 1) ~= w[1] or w[2] > 0 and need and need ~= w[2] then return end
	end
	for i, w in ipairs(words) do goals[i].en = w[3] ~= "?" and w[3] or nil end
end
NR.questLog = setmetatable({ GetInfo = remember(infoOf, "GetInfo"), GetQuestObjectives = remember(goalsOf, "GetQuestObjectives") }, { __index = GQL })

-- ---------------------------------------------------------------- a little in each frame
-- A kill, a hand-in or a pickup used to run all that follows from it in one frame, and that frame came late: a hitch.
-- Now a list of jobs runs until NR.BUDGET ms of this frame are gone, and the rest goes on in the next, in the same order.
NR.BUDGET = 1.5
local frameAt, began
local function over(most)      -- (the game's clock stands still within a frame; the first to ask in a frame starts the count)
	local t = GetTime and GetTime()
	if not t or t ~= frameAt then frameAt, began = t, clock() return false end
	return clock() - began >= (most or NR.BUDGET)
end
NR.over = over
-- A job that is asked to wait, waits NR.PATIENCE frames at most and then runs, however full the frame is: nothing waits for ever.
-- NR.later(who): true when this frame is full and `who` (any name) still has patience.
NR.PATIENCE = 4
local waited = {}
local function later(who)
	local n = waited[who] or 0
	if not over() or n >= NR.PATIENCE then waited[who] = 0 return false end
	waited[who] = n + 1
	return true
end
NR.later = later
local from = setmetatable({}, { __mode = "k" })   -- [handler] = where it was registered, for NR.slowest
local function run(fn, ...)
	local m = NR.memBy and gcCount("count")
	local t = clock()
	local ok, err = pcall(fn, ...)   -- one broken handler never stops the rest
	slow(clock() - t, from[fn])
	if m then made(from[fn], gcCount("count") - m) end
	if not ok then caught(err) end
end
-- -> go, add. go() runs the jobs in order; asked again before they are through, it starts over (each reads things as they
-- are, so the last round is the one that counts). add(fn, first, big): one more, at the end or in front of all; a big one (the
-- card: 3 ms in the game) gets a frame to itself when others before it have used some of this one.
NR.SOME = 0.3      -- ms: that much is some
function NR.chain(name)
	local jobs, at, round, waiting = {}, nil, 0, false
	local large = {}
	local go, on
	local function wait() if not waiting then waiting = true C_Timer.After(0, on) end end
	local function through()
		local mine = round
		while at do
			local fn = jobs[at]
			if not fn then at = nil return end
			at = at + 1
			if large[fn] then over() end      -- (its own time counts too, when it is the first of this frame)
			run(fn)
			if mine ~= round then return end      -- (a job asked for a new round, and that one is run or on its way)
			if jobs[at] and over(large[jobs[at]] and NR.SOME) then return wait() end
		end
	end
	on = NR.timed(function()
		waiting = false
		if at and later(go) then return wait() end
		through()
	end, false)
	function go()
		round, at = round + 1, 1
		if over() then wait() else through() end
	end
	return go, function(fn, first, big)
		large[fn] = big or nil
		table.insert(jobs, first and 1 or #jobs + 1, fn)
		from[fn] = name .. " in " .. origin(3)
	end
end

-- ---------------------------------------------------------------- events
local frame = CreateFrame("Frame")
local handlers = {}   -- [event] = { fn, ... }      run as soon as the event fires
local dirtyKey = {}   -- [event] = key              noisy events: just mark the key
local dirty = {}      -- [key] = true               what the next batch has to look at
local batch = {}      -- [key] = { fn, ... }
local keys = {}       -- those keys, in the order they were first asked for
local anyDirty = false
local marks = {}                      -- [key] = how often it was marked: one already looked at in a fight is not looked at again

function NR.on(event, fn)
	if not handlers[event] then
		handlers[event] = {}
		pcall(frame.RegisterEvent, frame, event) -- an event this client lacks is not an error
	end
	local list = handlers[event]
	list[#list + 1] = fn
	from[fn] = event .. " in " .. origin(3)
end

-- A noisy event marks `key`; functions given to NR.onBatch(key) run in the next batch.
-- `when` (optional) is asked with the event's own values: only a yes marks the batch.
local dirtyWhen = {}
function NR.noisy(event, key, when)
	if not dirtyKey[event] then pcall(frame.RegisterEvent, frame, event) end
	dirtyKey[event] = key
	dirtyWhen[event] = when
end

function NR.onBatch(key, fn)
	if not batch[key] then batch[key] = {} keys[#keys + 1] = key end
	local list = batch[key]
	list[#list + 1] = fn
	from[fn] = key .. " batch in " .. origin(3)
end

frame:SetScript("OnEvent", NR.timed(function(_, event, ...)
	if event:find("QUEST", 1, true) then NR.dropLog() over() end
	local key = dirtyKey[event]
	local when = key and dirtyWhen[event]
	if key and (not when or when(...)) then
		dirty[key] = true
		anyDirty = true
		marks[key] = (marks[key] or 0) + 1
	end
	local list = handlers[event]
	if list then
		for i = 1, #list do run(list[i], ...) end
	end
end, false))

-- The batched pass. Slower in a capital: nothing a guide shows needs to be fresher there.
NR.BATCH = 0.25
NR.BATCH_CITY = 1.0
NR.city = false
NR.batches = 0

local at, nth = nil, 1      -- the key and the handler a batch is at, while one runs (over a few frames when it is a long one)
local work
work = NR.timed(function()
	if InCombatLockdown() then      -- a fight began half way: the rest waits like any other batch
		if nth > 1 then dirty[keys[at]] = true end
		anyDirty, at = true, nil
		return
	end
	if later(work) then return C_Timer.After(0, work) end
	while keys[at] do
		local key = keys[at]
		if nth == 1 and not dirty[key] then
			at = at + 1
		else
			if nth == 1 then dirty[key] = nil end      -- (marked again while its handlers run: the next batch looks once more)
			local fn = batch[key][nth]
			if fn then
				nth = nth + 1
				run(fn)
				if over() then return C_Timer.After(0, work) end
			else
				at, nth = at + 1, 1
			end
		end
	end
	at = nil
	NR.batches = NR.batches + 1
end, false)

-- In a fight the batches wait, all but one light look: NR.inFight(key, fn) runs fn when `key` was marked,
-- at most once a second, and leaves the mark standing, so the whole batch still runs after the fight.
NR.FIGHT = 1
local fight, foughtAt = {}, 0
function NR.inFight(key, fn) fight[key] = fn from[fn] = key .. " in a fight" end
local seenMarks = {}
local lookInFight = NR.timed(function()
	for key, fn in pairs(fight) do
		if dirty[key] and marks[key] ~= seenMarks[key] then
			seenMarks[key] = marks[key]
			local ok, err = pcall(fn)
			if not ok then caught(err) end
		end
	end
end, false)

local function flush()
	C_Timer.After(NR.city and NR.BATCH_CITY or NR.BATCH, flush)   -- first, so nothing can stop it
	if not anyDirty or at then return end
	if not InCombatLockdown() then anyDirty, at, nth = false, 1, 1 work() return end
	local t = GetTime and GetTime() or 0
	if t - foughtAt >= NR.FIGHT then foughtAt = t lookInFight() end
end

-- ---------------------------------------------------------------- city mode
local CAPITALS = { [1453] = true, [1454] = true, [1455] = true, [1456] = true, [1457] = true, [1458] = true }

local function checkCity()
	local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	NR.map = map
	NR.city = (map and CAPITALS[map]) or false
end

-- What we kept can come back spoiled (a file mended by hand, a crash halfway): one wrong value broke page after page.
-- Before anything else of ours reads it, each value has to be what it should be. If not it goes, its default comes back
-- and everything beside it stays. A table that is none is nil, not {}: a new character is known by it.
-- In a shape: "number" = that or gone, 0 = that or 0, ["*"] = every other entry, list = close the gap, need = all of these
-- (but for "number?" and maybe) or the whole thing goes, all = one bad entry takes the rest, fill = put there when it is missing.
-- What goes is never just gone: the first 20 lie in the same file under `spoiled` (where it stood, what stood there), and it is said once.
local KEPT, heal
local way, spoiled, mended, copied, lost = {}, {}, 0, nil, nil
local function keep(k, v)
	if (way[1] or k) == "left" then return end      -- (older versions kept something else there)
	mended = mended + 1
	if #spoiled < 20 then way[#way + 1] = tostring(k) spoiled[#spoiled + 1] = { table.concat(way, "."), v } way[#way] = nil end
end
do
	local nums, some, at = { ["*"] = "number" }, { list = true, ["*"] = "number" }, { need = true, "string", "string", "number", "number" }
	local two = { need = true, "number", "number" }
	local goal = { got = "number", week = "number", from = "number", seen = { fill = true } }
	local paid = { ["*"] = { secs = 0, xp = 0 } }
	local run = { need = true, id = "number", killed = "table", gain = "number", lv0 = "number?", t0 = "number?", left = "number?", gaveUp = "number?", last = "number?",
		aside = "table?", at = "table?", brought = "table?", met = "table?", spoke = "table?", won = "table?", wing = "string?", asked = "string?", fell = "boolean?" }
	local spent = { ["*"] = "number", 0, 0, 0, 0, 0, 0, q = 0, d = 0, xp = 0, steady = 0 }
	KEPT = {
		NakisRoadSettings = {
			bestSplits = nums, flightTimes = nums, mend = { ["*"] = "string" }, runs = { ["*"] = { name = "string", whole = "string", was = "string", s = { fill = true, ["*"] = "number" } } },
			embers = { day = "number", goals = { ["*"] = goal }, parked = { ["*"] = goal } },
			rareBook = { list = true, ["*"] = { need = true, n = "string", l = "number?", z = "string?", m = "number?", x = "number?", y = "number?", t = "number?" } },
			farm = { own = { ["*"] = { need = true, "number", "number?", "number?" } }, h = { ["*"] = "string" }, j = { list = true, ["*"] = { need = true, s = "number", v = "number",
				t = "number?", m = "number?", x = "number?", y = "number?", c = "number?", o = "number?", top = { maybe = true, all = true, ["*"] = "number" } } } },
			qlevel = nums, shopSpots = { list = true, ["*"] = { need = true, k = "string", name = "string", map = "number", x = "number", y = "number" } },
			itemPos = at, targetPos = at, fishRingAt = at, fishSlipAt = at, bookAt = two, fishBook = two, guildBook = two,
			guilds = { ["*"] = { fp = "string", at = "number", mate = "boolean" } },      -- (the guild errands: Guild.lua)
			table = "blocked cantGet fishOwn fishShow fixes gearWeights gifts inside miniTrackWas noticed offers rates shot sixtyPix spots tips",
			number = "miniAt guildHandGold", string = "bookPage",
		},
		NakisRoadChar = {
			splits = { ["*"] = { need = true, secs = "number", gold = "number?", how = { maybe = true, 0, 0, 0, 0, 0, 0, ["*"] = "number", z = "string", z2 = "string" } } },
			tally = { 0, 0, 0, 0, 0, 0, q = 0, d = 0, z = { fill = true, ["*"] = "number" } }, zoneTime = { ["*"] = spent },
			pace = paid, zonePay = paid, zonePayFrom = paid, stamps = { ["*"] = { q = "number", l = "number", t = "number" } },
			stepSecs = some, stepKinds = { ["*"] = some }, dungeonTime = nums, skips = { ["*"] = "table" }, recipes = { ["*"] = "table" }, partAt = { ["*"] = "table" },
			wants = { ["*"] = { need = true, all = true, "number", "number", got = "boolean?", ["*"] = "number" } }, tabs = { list = true, ["*"] = { need = true, k = "string" } },
			farmPace = { ["*"] = { need = true, "number", "number", "number?" } }, gold = { active = 0, items = nums, ["*"] = "number" }, left = { ["*"] = "boolean" }, stopped = { at = "number", sitting = "string", zone = "string" },
			handNo = { need = true, n = "number", at = "number" }, sideTrip = { all = true, lead = "table", at = "table", door = "string" },
			trip = { dayQuests = 0, dayLevels = 0, bigXP = "number", zones = "table", routes = "table", mobs = "table", last = "table", deaths = "number" }, own = { m = "boolean", ["*"] = "number" },
			dungeonRun = run, dungeonRunBefore = run, dungeonTrip = { ["*"] = { need = true, k = "table", wings = "table?", kept = "table?" } }, making = nums,
			sixtyCoins = { need = true, ends = "number", n = "number", by = nums }, sixtyCoinsPast = { ["*"] = some }, sixtyAside = nums, sixtyWeek = nums,
			sixtyRep = { ["*"] = { need = true, a = two, m = two, b = two } }, sixtyNot = { need = true, ends = "number", keys = "table" },
			sixtyGear = { need = true, slots = "number", ready = "number", top = "number", stage = "string" }, sixtyDoor = { need = true, key = "string" },
			sixtySkip = { list = true, ["*"] = "string" }, window = at, arrow = two, pack = nums, packSeen = nums, bind = { name = "string", pos = { need = true, "number", "number", "number" } },
			guild = { on = "boolean", look = "number", hide = { ["*"] = "boolean" }, told = { ["*"] = "table" }, plan = { ["*"] = "table" } },      -- (the guild errands: what this character was told, and how it pays)
			table = "asked bankGear bindSaid blessLog dungeonAsked dungeonField dungeonSkip dungeonWant dungeonWing farmRun fishOwn fishing floor gearSkip handTrip learnSkip learnSkipped leftBatches looted notTaught odd packOut planned sixtyBest sixtyHunt sixtyList skipLog skipped taxi trainSkip trees unoffered",
			number = "width rows paceAsked paceShown levelClock levelAt tab lowKept sixtyPlayed dungeonSide", string = "route pick raceRun questPOIWas",
			boolean = "hidden mine watchBless mounted learnAsks ownAsked levelWhole stowed",
		},
		NakisRoadPerf = { errors = { list = true, ["*"] = { need = true, msg = "string", version = "string?", times = "number?" } }, table = "hitches runs mem pins native selftest", number = "hitchCount" },
	}
	local RULE = { need = true, all = true, maybe = true, list = true, fill = true, ["*"] = true }
	function heal(t, like, top)
		local n = like.list and #t
		for k, v in pairs(t) do
			local w = like[k]
			if w == nil or RULE[k] then w = like["*"] end
			if w ~= nil then
				local ok = type(v) == (type(w) == "string" and w:match("%a+") or type(w))
				if ok and type(w) == "table" then way[#way + 1] = tostring(k) ok = heal(v, w) way[#way] = nil end
				if not ok then
					if like.all then return nil end
					keep(k, v)
					t[k] = nil
				end
			end
		end
		for k, w in pairs(like) do
			if not (top or RULE[k] or t[k] ~= nil) then
				if like.need then if not (type(w) == "table" and w.maybe or type(w) == "string" and w:find("?", 1, true)) then return nil end
				elseif w == 0 then t[k] = 0
				elseif type(w) == "table" and w.fill then t[k] = {} end
			end
		end
		if n then
			local at = 0
			for i = 1, n do local v = t[i] t[i] = nil if v ~= nil then at = at + 1 t[at] = v end end
		end
		return t
	end
end
NR.on("ADDON_LOADED", function(name)
	if name ~= NR.name or not KEPT then return end
	for k, like in pairs(KEPT) do
		for _, kind in ipairs({ "table", "number", "string", "boolean" }) do
			local words = like[kind] or ""
			like[kind] = nil
			for w in words:gmatch("%a+") do like[w] = kind end
		end
		if k == "NakisRoadSettings" then for w, v in pairs(NR.DEFAULTS) do like[w] = type(v) end end
		local t, before, yours = _G[k], mended, k ~= "NakisRoadPerf"      -- (what we measured is nothing you earned: no word about that)
		if type(t) == "table" then
			-- (where you stopped lay under `left` until 0.50.400, among the quests you left out)
			local was = k == "NakisRoadChar" and t.stopped == nil and type(t.left) == "table" and t.left
			if was and type(was.at) == "number" then t.stopped, was.at, was.zone, was.sitting = { at = was.at, zone = was.zone, sitting = was.sitting } end
			spoiled = yours and type(t.spoiled) == "table" and t.spoiled or {}
			heal(t, like, true)
			t.spoiled = yours and spoiled[1] and spoiled or nil
			copied = copied or t.spoiled ~= nil
		elseif t ~= nil then mended, _G[k] = mended + 1, nil end
		if not yours then mended = before end
	end
	KEPT = nil      -- once a login
	-- A file the game itself can't read comes as if there had never been one.
	lost = NakisRoadChar == nil and "char" or NakisRoadSettings == nil and NakisRoadChar.from and "all" or nil
end)

-- Said once, never swept under the rug: a part that was damaged, or (first, for it is the one to act on) a whole file that is gone (your runs know this character, or this
-- character has been here before). The game writes the file anew when you log out and moves the one it finds to .bak, over the older one there.
local function sayLost()
	local run = lost == "char" and NakisRoadSettings and NakisRoadSettings.runs and NakisRoadSettings.runs[UnitGUID and UnitGUID("player") or ""]
	local words = (lost == "all" or run and next(run.s)) and ("I can't read what I saved for %s, so that starts over. If that's news to you, save a copy of NakisEmber.lua.bak from your WTF folder before you log out: it can bring it back.")
			:format(lost == "all" and "your whole account, like settings and rewards" or "this character")
		or mended > 0 and "Part of what I saved for you came back damaged, so that part starts over. The rest is all here" .. (copied and ", and I kept a copy of the damaged part." or ".")
	if words then C_Timer.After(6, function() NR.say(words) end) end
end

NR.on("PLAYER_ENTERING_WORLD", checkCity)
NR.on("ZONE_CHANGED_NEW_AREA", checkCity)

-- The events a guide has to hear, and which flood in a city. Nothing listens to the
-- batches yet; they are registered so the meter measures the real event load.
-- When the game stops one of our actions ("blocked from an action only available to the Blizzard UI")
-- it tells us which call, but only in an event. Keep it, say it once, so it can be fixed from the name.
local function blocked(addon, fn)
	if type(addon) ~= "string" or not addon:find("^NakisEmber") then return end   -- any of our folders
	local s = type(NakisRoadSettings) == "table" and NakisRoadSettings
	if s then
		s.blocked = type(s.blocked) == "table" and s.blocked or {}
		if #s.blocked >= 20 then table.remove(s.blocked, 1) end      -- the newest are the ones worth reading
		s.blocked[#s.blocked + 1] = tostring(addon) .. ": " .. tostring(fn):sub(1, 60) .. " at " .. tostring(date and date("%m-%d %H:%M") or "?")
	end
	-- a trade, a letter or the guild bank the player has to do by hand after all: the paper beside that window says so (NakisEmber_Guild/Pay.lua)
	local call = tostring(fn)
	if call:find("Trade") or call:find("Mail") or call:find("GuildBank") or call:find("ContainerItem") then return end
	-- the one thing of ours that reaches into the game's own bars: if the game blocks anything, it goes off
	if s and s.smoothShift then
		s.smoothShift = false
		NR.say("Smoother shapeshifts is switched off, since the game blocked an action. A /reload puts the bars back to normal.")
	end
	if not NR.blockedSaid then
		NR.blockedSaid = true
		NR.say(("The game stopped one of Embertrace's actions (%s). " .. (NR.forUs() and "It's saved so it can be fixed." or NR.TELL)):format(tostring(fn):sub(1, 60)))
	end
end
NR.on("ADDON_ACTION_BLOCKED", blocked)
NR.on("ADDON_ACTION_FORBIDDEN", blocked)
NR.blocked = blocked

NR.noisy("BAG_UPDATE", "bags")
NR.noisy("QUEST_LOG_UPDATE", "quests")
-- yours only: a groupmate's kill moves their log, not yours (QUEST_LOG_UPDATE brings your own)
NR.noisy("UNIT_QUEST_LOG_CHANGED", "quests", function(unit) return unit == "player" end)
NR.noisy("PLAYER_LEVEL_UP", "level")

-- Which quests are in your log, as one number that moves only when that list changes (a quest
-- taken, handed in, abandoned). A kill that moves a counter fires the same quest-log events as
-- a new quest, so what depends only on WHICH quests you carry (quest givers on the map, who a
-- tooltip names) asks this instead of rebuilding after every kill.
-- Worked out first in each quest batch, so every listener after it sees it fresh.
local setKey, setStamp = nil, 0
function NR.questSetStamp() return setStamp end
local function readQuestSet()
	local QL = NR.questLog
	if not (QL.GetNumQuestLogEntries and QL.GetInfo) then return end
	local ids, n = {}, 0
	for k = 1, QL.GetNumQuestLogEntries() or 0 do
		local info = QL.GetInfo(k)
		local q = info and not info.isHeader and info.questID
		if q and q > 0 then n = n + 1 ids[n] = q end
	end
	table.sort(ids)
	local key = table.concat(ids, ",")
	if key ~= setKey then setKey, setStamp = key, setStamp + 1 end
	return key
end
NR.readQuestSet = readQuestSet
NR.onBatch("quests", readQuestSet)

NR.on("PLAYER_LEVEL_UP", function(level)
	if level and level >= NR.sixty.cap() and NR.opt("endgame") ~= false and NR.tabs and NR.tabs.zone() then NR.tabs.select(1) end      -- (60: the list comes to the front)
	if NR.sixty.check(level) then C_Timer.After(0.5, NR.sixty.apply) end
end)

NR.on("PLAYER_LOGIN", function()
	sayLost()
	NR.sixty.check()
	-- errors from older versions are fixed or stale: keep only this version's
	local list = NakisRoadPerf and NakisRoadPerf.errors
	if list then
		for i = #list, 1, -1 do
			if list[i].version ~= NR.version then table.remove(list, i) end
		end
	end
	checkCity()
	C_Timer.After(NR.BATCH, flush)
end)
