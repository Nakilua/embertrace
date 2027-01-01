-- Blessings.lua: a switch-on tracker for buffs that vanish early. `/ember blessings` turns it
-- on, or says how it is doing when it is already on; `/ember blessings off` stops it (off by
-- default, so it costs nothing until you want it). While on, every blessing
-- that leaves you before its time is said in chat, with how early, where, and what was going on.
-- The last 20 are kept in NakisRoadChar.blessLog for a closer look.
local _, NR = ...
if NR.twin then return end
local B = {}
NR.blessings = B

local f = CreateFrame("Frame")
local held = {}         -- [blessing name] = { ends = expiration time, since = GetTime() first seen }
local lastCast          -- { name, at } of your own last spell
local reads = { ok = 0, hidden = 0, lastOk = nil, hiddenSince = nil }   -- how the looking is going, for /ember blessings

-- This client keeps the combat log from addons (touching it is blocked), so we watch your own
-- buffs instead: we can't name who took a blessing, but we see the moment it goes early.

local function context()
	local bits = {}
	if UnitAffectingCombat and UnitAffectingCombat("player") then bits[#bits + 1] = "in combat" end
	if IsMounted and IsMounted() then bits[#bits + 1] = "mounted" end
	if UnitOnTaxi and UnitOnTaxi("player") then bits[#bits + 1] = "flying" end
	if UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") then bits[#bits + 1] = "dead" end
	if lastCast and GetTime() - lastCast.at < 3 then bits[#bits + 1] = "just cast " .. lastCast.name end
	return table.concat(bits, ", ")
end

local function remember(entry)
	NakisRoadChar = NakisRoadChar or {}
	local log = NakisRoadChar.blessLog or {}
	NakisRoadChar.blessLog = log
	log[#log + 1] = entry
	while #log > 20 do table.remove(log, 1) end
end

local function isBlessing(name)
	return type(name) == "string" and name:find("Blessing") ~= nil
end

-- What the last look saw besides the blessings themselves: every buff's name, how many
-- there were, and who cast each blessing. A blessing that goes early is usually pushed out
-- by something, and these are the clues to what.
local seen = { all = {}, n = 0, by = {} }
local before = {}       -- every buff's name at the look before this one

local function casterOf(a)
	local unit = a and a.sourceUnit
	if type(unit) ~= "string" then return nil end
	if UnitIsUnit and UnitIsUnit(unit, "player") then return "you" end
	return UnitName and UnitName(unit) or nil
end

-- Your blessings right now: { [name] = expiration time (0 = no timer) }.
function B.current()
	local out = {}
	local all, by, n = {}, {}, 0
	local get = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
	for i = 1, 40 do
		local name, expires
		if get then
			local a = get("player", i, "HELPFUL")
			if not a then break end
			name, expires = a.name, a.expirationTime
			local okC, who = pcall(casterOf, a)
			if okC and who and type(name) == "string" then by[name] = who end
		elseif UnitBuff then
			local n, _, _, _, _, e = UnitBuff("player", i)
			if not n then break end
			name, expires = n, e
		else break end
		if type(name) == "string" then all[name] = true end
		n = n + 1
		local ok, yes = pcall(isBlessing, name)
		if ok and yes then
			local okT, t = pcall(function() return (expires or 0) + 0 end)
			out[name] = okT and t or 0
		end
	end
	seen.all, seen.n = all, n
	for k, v in pairs(by) do seen.by[k] = v end     -- kept after the blessing is gone, to say whose it was
	return out
end

-- What the look that lost a blessing can add: whose it was, what arrived in the same
-- moment (the usual culprit: one buff pushing another out), how full your buffs were,
-- and whether you were in a group.
local function clues(name)
	local bits = {}
	local who = seen.by[name]
	if who then bits[#bits + 1] = who == "you" and "your own cast" or ("cast by " .. who) end
	local came = {}
	for other in pairs(seen.all) do if not before[other] then came[#came + 1] = other end end
	table.sort(came)
	if #came > 0 then bits[#bits + 1] = "as " .. table.concat(came, ", ", 1, math.min(#came, 3)) .. " arrived" end
	bits[#bits + 1] = ("%d buffs on you"):format(seen.n)
	local grouped = IsInGroup and IsInGroup()
	bits[#bits + 1] = grouped and (IsInRaid and IsInRaid() and "in a raid" or "in a party") or "not grouped"
	return table.concat(bits, ", ")
end

function B.check(now)
	now = now or GetTime()
	local ok, cur = pcall(B.current)
	if not ok then                       -- the client hid aura details (in combat, say): look again later
		reads.hidden = reads.hidden + 1
		reads.hiddenSince = reads.hiddenSince or now
		return
	end
	reads.ok, reads.lastOk = reads.ok + 1, now
	local wasHidden = reads.hiddenSince
	reads.hiddenSince = nil
	for name, ends in pairs(cur) do
		local h = held[name]
		if not h then held[name] = { ends = ends, since = now }
		else h.ends = ends end           -- recast or refreshed
	end
	for name, h in pairs(held) do
		if not cur[name] then
			held[name] = nil
			local early = h.ends and h.ends > 0 and (h.ends - now) or nil
			if early == nil or early > 5 then
				local ctx = context()
				local okC, more = pcall(clues, name)
				if okC and more ~= "" then ctx = ctx .. (ctx ~= "" and ", " or "") .. more end
				if wasHidden then ctx = ctx .. (ctx ~= "" and ", " or "") .. "while the game hid your buffs" end
				local zone = GetRealZoneText and GetRealZoneText() or "?"
				local left = early and ("%d min early"):format(math.floor(early / 60 + 0.5)) or "early"
				NR.say(("|cffff7f40%s gone|r %s, %s%s."):format(name, left, zone, ctx ~= "" and (", " .. ctx) or ""))
				remember({ t = time and time() or 0, spell = name, early = early and math.floor(early) or nil, zone = zone, ctx = ctx })
			end
			seen.by[name] = nil
		end
	end
	before = seen.all
end

f:SetScript("OnEvent", function(_, event, ...)
	if event == "UNIT_AURA" then
		if ... == "player" then B.check() end
	elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
		local unit, _, spellID = ...
		if unit == "player" then
			local name = GetSpellInfo and GetSpellInfo(spellID) or (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spellID))
			lastCast = { name = name or tostring(spellID), at = GetTime() }
		end
	end
end)

function B.set(on)
	NakisRoadChar = NakisRoadChar or {}
	NakisRoadChar.watchBless = on or nil
	held = {}
	if on then
		-- yours only: the game then never calls us for party, raid, target or nameplate auras
		if f.RegisterUnitEvent then
			f:RegisterUnitEvent("UNIT_AURA", "player")
			f:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
		else
			f:RegisterEvent("UNIT_AURA")
			f:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
		end
		pcall(B.check)
	else
		f:UnregisterAllEvents()
	end
end

NR.on("PLAYER_LOGIN", function()
	if NakisRoadChar and NakisRoadChar.watchBless and NR.english then
		B.set(true)
		NR.say("still watching your blessings (/ember blessings for how it's going).")
	end
end)

-- What the watch can say about itself: on or off, what it sees on you now, whether the
-- game is letting it look, and the last few that left early.
function B.status()
	local on = NakisRoadChar and NakisRoadChar.watchBless
	local lines = {}
	if not on then
		lines[1] = "not watching your blessings. /ember blessings turns it on."
		return lines
	end
	local names = {}
	for name in pairs(held) do names[#names + 1] = name end
	table.sort(names)
	lines[1] = ("watching %d blessing%s on you%s."):format(#names, #names == 1 and "" or "s", #names > 0 and (": " .. table.concat(names, ", ")) or "")
	if reads.hiddenSince then
		lines[#lines + 1] = ("the game has hidden your buffs for %ds. It does that in combat, so I'll check again after."):format(math.floor(GetTime() - reads.hiddenSince))
	elseif reads.ok == 0 then
		lines[#lines + 1] = "I haven't been able to read your buffs yet."
	end
	local log = NakisRoadChar.blessLog or {}
	if #log == 0 then
		lines[#lines + 1] = "none has dropped early so far."
	else
		for k = #log, math.max(1, #log - 2), -1 do
			local e = log[k]
			lines[#lines + 1] = ("  %s, %s, %s%s"):format(e.spell or "?", e.early and ("%d min early"):format(math.floor(e.early / 60 + 0.5)) or "early",
				e.zone or "?", (e.ctx and e.ctx ~= "") and (", " .. e.ctx) or "")
		end
	end
	lines[#lines + 1] = "/ember blessings off stops it."
	return lines
end

local older = SlashCmdList.NAKISROAD
SlashCmdList.NAKISROAD = function(msg)
	local cmd, arg = (msg or ""):match("^%s*(%S*)%s*(%S*)")
	cmd, arg = (cmd or ""):lower(), (arg or ""):lower()
	if (cmd == "blessings" or cmd == "buffs") and not NR.english then          -- (it knows a blessing by its English name)
		B.set(false)
		NR.say("I can only watch blessings in an English game for now.")
	elseif cmd == "blessings" or cmd == "buffs" then
		local on = NakisRoadChar and NakisRoadChar.watchBless
		if arg == "off" then
			B.set(false)
			NR.say("stopped watching blessings.")
		elseif not on or arg == "on" then
			-- typing it again used to switch it off without a word you'd notice: now it only reports
			if not on then B.set(true) end
			NR.say("watching your blessings. If one drops early, I'll tell you when and what you were doing.")
			for _, l in ipairs(B.status()) do if l:sub(1, 8) ~= "watching" then NR.say(l) end end
		else
			for _, l in ipairs(B.status()) do NR.say(l) end
		end
	elseif older then older(msg) end
end
