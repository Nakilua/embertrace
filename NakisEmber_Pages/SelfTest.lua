-- Embertrace: /ember selftest. An in-game smoke test.
-- Checks that every game function the addon leans on exists on this client, that each
-- part loaded, and what it sees right now. Prints a short verdict and saves the whole
-- result in NakisRoadPerf.selftest, so it can be read without a screenshot.

local NR = _G.EmbertracePagesHost
if not NR then return end
local T = NR.selftest      -- (its stand-in, Polish.lua beside the core, loads this file when it is first asked for)

-- [name] = { how to find it, "need" (the addon breaks without it) or "nice" (one feature) }
local API = {
	{ "C_Timer.After", "need" }, { "debugprofilestop", "need" },
	{ "C_Map.GetBestMapForUnit", "need" }, { "C_Map.GetPlayerMapPosition", "need" },
	{ "C_Map.GetWorldPosFromMapPos", "need" }, { "GetPlayerFacing", "need" },
	{ "C_QuestLog.IsQuestFlaggedCompleted", "need" }, { "C_QuestLog.IsComplete", "need" },
	{ "C_QuestLog.GetQuestObjectives", "nice" }, { "C_QuestLog.GetLogIndexForQuestID", "nice" },
	{ "C_QuestLog.IsOnQuest", "nice" }, { "GetQuestLogSpecialItemInfo", "nice" },
	{ "UnitRace", "need" }, { "UnitFactionGroup", "need" }, { "UnitLevel", "need" },
	{ "GetQuestID", "nice" }, { "AcceptQuest", "nice" }, { "CompleteQuest", "nice" }, { "GetQuestReward", "nice" },
	{ "GetNumQuestChoices", "nice" }, { "IsQuestCompletable", "nice" },
	{ "C_GossipInfo.GetActiveQuests", "nice" }, { "C_GossipInfo.GetAvailableQuests", "nice" },
	{ "C_TaxiMap.GetAllTaxiNodes", "nice" }, { "GetTaxiMapID", "nice" },
	{ "GetBindLocation", "nice" },
	{ "GetProfessions", "nice" }, { "GetProfessionInfo", "nice" }, { "C_SpellBook.IsSpellKnown", "nice" },
	{ "CreateVector2D", "nice" }, { "hooksecurefunc", "nice" }, { "InCombatLockdown", "need" },
	{ "GetAddOnCPUUsage", "nice" }, { "GetAddOnMemoryUsage", "nice" },
	-- for the upgrade % and group sync work (0.41): what this client offers
	{ "C_Item.GetItemStats", "nice" }, { "GetInventoryItemLink", "nice" },
	{ "C_Item.GetItemInfo", "nice" }, { "GetQuestItemLink", "nice" }, { "GetQuestLogItemLink", "nice" },
	{ "C_ClassTalents.GetActiveConfigID", "nice" }, { "C_Traits.GetGroupCurrencyInfo", "nice" },
	{ "C_QuestLog.GetQuestTimers", "nice" }, { "C_Item.IsEquippedItem", "nice" }, { "C_SkillInfo.GetNumSkillLines", "nice" },
	{ "C_Reputation.GetFactionDataByID", "nice" }, { "C_CurrencyInfo.GetCoinTextureString", "nice" },
	{ "C_ChatInfo.SendAddonMessage", "nice" }, { "C_ChatInfo.RegisterAddonMessagePrefix", "nice" },
	{ "UnitStat", "nice" }, { "GetCombatRatingBonus", "nice" }, { "GetCritChance", "nice" }, { "GetSpellBonusDamage", "nice" },
}

local function lookup(path)
	local v = _G
	for part in path:gmatch("[^%.]+") do
		if type(v) ~= "table" then return nil end
		v = v[part]
	end
	return v
end

function T.run()
	local out, fails, warns = {}, 0, 0
	local function add(name, status, detail)
		out[#out + 1] = { name = name, status = status, detail = detail }
		if status == "fail" then fails = fails + 1 elseif status == "warn" then warns = warns + 1 end
	end

	-- 1. the game functions
	local missing = {}
	for _, a in ipairs(API) do
		if type(lookup(a[1])) ~= "function" then
			add(a[1], a[2] == "need" and "fail" or "warn", "missing on this client")
			missing[#missing + 1] = a[1]
		end
	end
	if #missing == 0 then add("game functions", "pass", #API .. " found") end
	local fight = InCombatLockdown()      -- (the game lets nobody make one in a fight: then it isn't tried)
	local ok = fight or pcall(CreateFrame, "Button", nil, UIParent, "SecureActionButtonTemplate")
	add("secure buttons", ok and "pass" or "fail", fight and "not tried in a fight" or not ok and "SecureActionButtonTemplate missing" or nil)
	local r = NR.minimapRadius()
	add("minimap radius", r and r > 0 and "pass" or "warn", r and string.format("%d yd", r) or "no minimap")
	add("item count", (C_Item and C_Item.GetItemCount or GetItemCount) and "pass" or "warn", "bags and hearthstone")
	add("world map canvas", WorldMapFrame and WorldMapFrame.ScrollContainer and "pass" or "warn", "WorldMapFrame.ScrollContainer")

	-- 1b. what an item's stats look like here: the keys of every equipped item, saved whole
	local getStats = (C_Item and C_Item.GetItemStats) or GetItemStats
	if getStats and GetInventoryItemLink then
		local gear, keys = {}, {}
		for slot = 1, 19 do
			local link = GetInventoryItemLink("player", slot)
			if link then
				local okS, stats = pcall(getStats, link)
				local row = { slot = slot, link = link, stats = {} }
				for k, v in pairs(okS and type(stats) == "table" and stats or {}) do row.stats[k] = v keys[k] = true end
				gear[#gear + 1] = row
			end
		end
		local names = {}
		for k in pairs(keys) do names[#names + 1] = k end
		table.sort(names)
		T.gear = gear
		add("item stats", #names > 0 and "pass" or "warn", #names .. " stat kinds on your gear")
	end
	if NR.gear and NR.gear.unknown then      -- (not without NakisEmber_Gear)
		local u, names = NR.gear.unknown, {}
		for k in pairs(u) do names[#names + 1] = k end
		table.sort(names)
		T.gearUnknown = names
		local _, spec, from = NR.gear.spec()
		add("upgrade %", "pass", ("weights for %s (%s)%s"):format(spec, from, #names > 0 and (", stat keys I don't know: " .. table.concat(names, " ")) or ""))
		-- the picks were gone over for one game version: a newer game wants a fresh look
		local ck, now = NR.gear.CHECKED, GetBuildInfo and select(4, GetBuildInfo())
		if ck then
			local same = not now or tonumber(now) == ck.build
			T.gearChecked = { on = ck.on, build = ck.build, game = now }
			add("gear picks", same and "pass" or "warn", same and ("last gone over %s"):format(ck.on)
				or ("last gone over %s for game version %s; the game is now %s"):format(ck.on, ck.build, tostring(now)))
		end
	end
	if NR.comms then
		local C = NR.comms
		local can = (C_ChatInfo and C_ChatInfo.SendAddonMessage) or SendAddonMessage
		add("group sync", can and "pass" or "warn", can and ("%d Embertrace friends in your group, %d sent, %d dropped"):format(#C.who(), C.sent, C.dropped) or "no addon messages on this client")
	end

	-- 2. our own parts
	for _, part in ipairs({ "guide", "window", "travel", "arrow", "pins", "buttons", "auto", "prof", "splits", "town", "browser", "cleanup" }) do
		add("part: " .. part, NR[part] and "pass" or "fail", (not NR[part]) and "did not load" or nil)
	end
	local routes, flights = 0, 0
	for _ in pairs(NR.routes or {}) do routes = routes + 1 end
	for _ in pairs(NR.flights or {}) do flights = flights + 1 end
	add("route data", routes > 0 and "pass" or "fail", routes .. " routes")
	-- what lies folded (Box.lua): every guide opens again, as long as it was
	local box, short = NR.box, 0
	if box and box.able() then
		for _, r in pairs(NR.routes or {}) do
			if box.isFolded(r) and #(r.steps or {}) ~= NR.guide.figures(r).n then short = short + 1 end
		end
		local odd = box.odd or 0
		add("folded at login", (short > 0 or box.broken) and "fail" or (odd > 0 or box.folded == 0) and "warn" or "pass",
			(short > 0 and short .. " guides didn't open whole, " or "") .. (odd > 0 and odd .. " stayed open, " or "")
			.. ("%d folded in %.0f ms, opened %d times in %.1f ms"):format(box.folded, box.foldMs, box.opened, box.openMs))
	else add("folded at login", "warn", "this game can't fold them, so all guides stay open (about 2 MB more)") end
	add("flight data", flights > 0 and "pass" or "fail", flights .. " flight points")

	-- 3. what it sees right now
	local map = C_Map.GetBestMapForUnit("player")
	local here = NR.travel and NR.travel.here()
	add("where you are", here and "pass" or "warn", here and ("map %d at %.1f, %.1f"):format(here[1], here[2], here[3]) or "no position (instance?)")
	if here then
		local c = NR.travel.world(here[1], here[2], here[3])
		add("world position", c and "pass" or "fail", c and ("continent " .. c) or "map position does not turn into a world position")
	end
	local G = NR.guide
	local step, i, n = G.current()
	add("route here", (G.route or NR.atSixty) and "pass" or "warn", NR.atSixty and not G.route and "none at 60: your list leads here" or G.route and ("%s, step %d of %d"):format(G.route.name, i or 0, n) or ("no route for map " .. tostring(map) .. " yet"))
	if step then add("current step", "pass", step.text) end
	-- what the client says about reputation, the one gate we can't see in the quest log
	local G = NR.guide
	if G and G.repWith then
		local m, g = G.repWith(93), G.repWith(92)
		add("rep reading", (m or g) and "pass" or "warn",
			("Magram %s, Gelkis %s (0 = Neutral)"):format(tostring(m), tostring(g)))
	end
	-- where the game says a quest goes: the fix for hand-in spots our data only guesses
	local QLg = C_QuestLog or {}
	local nlog = QLg.GetNumQuestLogEntries and QLg.GetNumQuestLogEntries() or 0
	local anyQ = QLg.GetInfo and nlog > 0 and (function() for i = 1, nlog do local q = QLg.GetInfo(i) if q and not q.isHeader and q.questID then return q.questID end end end)()
	local api = QLg.GetNextWaypoint and "GetNextWaypoint" or (QLg.GetQuestsOnMap and "GetQuestsOnMap") or nil
	local probe = anyQ and api == "GetNextWaypoint" and select(2, pcall(QLg.GetNextWaypoint, anyQ))
	add("quest waypoint", api and "pass" or "warn", ("%s%s"):format(api or "client has neither GetNextWaypoint nor GetQuestsOnMap", probe and ", answers for a quest in your log" or (anyQ and api and ", no answer for the first quest in your log" or "")))
	-- where the dungeons' doors are: the client's adventure journal, or our own rough table
	if NR.side and NR.side.allDungeons then
		local all, placed = NR.side.allDungeons(), 0
		for _, d in ipairs(all) do if NR.side.entrance(d) then placed = placed + 1 end end
		add("dungeon doors", placed > 0 and "pass" or "warn", ("%d dungeons, %d with a door on the map, %d of those from the client's journal"):format(#all, placed, NR.side.found or 0))
	end
	add("skin", NR.skin and NR.skin() and "pass" or "fail", NR.skin and NR.skin().name)
	add("plan", "pass", G and G.plan and ("planned from where you stood (" .. tostring(G.planWhy) .. ")") or "the route's own order")
	if NR.town then
		local free, worn = NR.town.freeSlots(), NR.town.durability()
		add("bags and gear", (free and worn) and "pass" or "warn",
			("%s free slots, most worn piece %s"):format(tostring(free), worn and (math.floor(worn * 100) .. "%") or "unknown"))
		add("vendor selling", (C_Container and C_Container.GetContainerItemInfo and C_Container.UseContainerItem) and "pass" or "warn", "sell grey items")
	end
	if NR.cleanup then
		local spare, total = NR.cleanup.spare()
		add("quest log", total > 0 and "pass" or "warn", ("%d quests, %d the route doesn't use"):format(total, #spare))
		add("quest drop", (C_QuestLog and C_QuestLog.SetAbandonQuest and C_QuestLog.AbandonQuest) and "pass" or "warn", "drop from the tidy window")
	end
	if NR.splits then
		local rate = NR.splits.rate()
		add("xp rate", "pass", rate and (NR.splits.short(rate) .. " xp/h") or "warming up")
	end
	local gone, n = NakisRoadChar and NakisRoadChar.unoffered, 0
	for _ in pairs(gone or {}) do n = n + 1 end
	add("quests passed over", "pass", n .. " not offered by their giver")
	local known = 0
	for _ in pairs(NakisRoadChar and NakisRoadChar.taxi or {}) do known = known + 1 end
	add("flight paths learned", known > 0 and "pass" or "warn", known > 0 and (known .. " known") or "open a flight master's map once")
	add("hearth spot", NakisRoadChar and NakisRoadChar.bind and "pass" or "warn",
		NakisRoadChar and NakisRoadChar.bind and NakisRoadChar.bind.name or "Set your hearth once so Embertrace knows where it takes you.")
	add("profession line", "pass", NR.prof and NR.prof.text or "no plan for your professions")
	if NR.companion then add("companion", NR.opt("persona") and "pass" or "warn", NR.opt("persona") or "not picked yet") end
	add("errors caught", (NR.errors or 0) == 0 and "pass" or "warn", (NR.errors or 0) .. " since login")
	if UpdateAddOnMemoryUsage and GetAddOnMemoryUsage then
		UpdateAddOnMemoryUsage()
		local kb = GetAddOnMemoryUsage(NR.name)
		add("memory", kb < 30000 and "pass" or "warn", ("%.0f KB"):format(kb))
	end
	add("speed", NR.calls > 0 and "pass" or "warn", ("%.2f ms spent in %d calls since login"):format(NR.spent, NR.calls))

	NakisRoadPerf = NakisRoadPerf or {}
	NakisRoadPerf.selftest = { version = NR.version, when = date and date("%Y-%m-%d %H:%M") or nil,
		build = GetBuildInfo and select(2, GetBuildInfo()) or nil, fails = fails, warns = warns, results = out, gear = T.gear, gearUnknown = T.gearUnknown }
	T.last = NakisRoadPerf.selftest

	NR.say(("Version %s. Self-test %s, %d note%s."):format(NR.version, fails == 0 and "passed" or fails .. " FAILED", warns, warns == 1 and "" or "s")
		.. (NR.forUs() and " Type /reload to save the results." or ""))
	for _, r in ipairs(out) do
		if r.status ~= "pass" then
			NR.say(("  %s %s: %s"):format(r.status == "fail" and "|cffff4040FAIL|r" or "|cffffcc00note|r", r.name, r.detail or ""))
		end
	end
	return fails, warns
end
