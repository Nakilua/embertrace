-- Embertrace: something of yours is about to run out.
-- Two soft wooden notes (tools/make_sounds.py): one a minute before a food, elixir, flask or scroll of
-- yours ends, two, low then high, half a minute before the lure on your pole does, and sooner for what is short anyway.
--   * Your own spells never sound: only what came out of something you used up (Data/Consumes.lua), and the oil, stone
--     or lure on what you hold.
--   * Once for each, never again for the same one, and things that end together sound once together (as the lure, if it is one of them).
--   * Calm silences it, and so does its own switch in Settings.
-- Nothing runs in between: the game says when a buff of yours changes, and one timer waits for the next end. In a fight
-- the game may hide your buffs from addons, so what was seen before it counts, and a look is taken after it.
local _, NR = ...
if NR.twin then return end
local L = {}
NR.low = L

L.READY = true          -- false holds the whole thing back, switch and all
local function on() return L.READY and NR.opt("lowSound") end
L.SOUND = "Interface\\AddOns\\NakisEmber\\Sounds\\%s.ogg"     -- buff, lure
L.LURE = 30             -- seconds before the end
L.LONG = 60             -- ... of what lasts ten minutes or more
L.SHORT = 20            -- ... of what lasts less
L.TOGETHER = 20         -- what is due this close to another sounds with it
local HANDS = { 16, 17 }

local soon, was = {}, {}      -- [what] = { ends = , at = when to say so, lure = true for the one on your pole }
local said = {}         -- [what] = the end that was said, or came too late to say
local mine = {}         -- [the game's number for a buff] = true: the ones worth a look when they change
local waits, turn, rest = false, 0, 0        -- when the timer goes off, which one it is, and not before then
local looking, blind = false, false
local function now() return GetTime and GetTime() or 0 end
local function secret(v) return issecretvalue and issecretvalue(v) or false end
local function fighting() return InCombatLockdown and InCombatLockdown() and true or false end
local function known(id) return id and not secret(id) and NR.CONSUMES:find(" " .. id .. " ", 1, true) and true or false end

local function mark(what, ends, lead, t, lure)
	if said[what] and math.abs(said[what] - ends) < 3 then return end
	said[what] = nil
	local w = was[what]
	if ends - lead <= t and not (w and math.abs(w.ends - ends) < 3) then said[what] = ends return end      -- seen for the first time when it is nearly over (a reload): let it be
	soon[what] = { ends = ends, at = ends - lead, lure = lure }
end
local function buffs(t)
	local get = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
	if not get then return end
	for i = 1, 60 do
		local a = get("player", i, "HELPFUL")
		if not a then return end
		if secret(a.spellId) or secret(a.expirationTime) or secret(a.duration) then error("hidden") end
		if known(a.spellId) and (a.expirationTime or 0) > 0 then
			if a.auraInstanceID then mine[a.auraInstanceID] = true end
			mark(a.spellId, a.expirationTime, (a.duration or 0) >= 600 and L.LONG or L.SHORT, t)
		end
	end
end
local function pole()
	local id = GetInventoryItemID and GetInventoryItemID("player", 16)
	if not id or not (C_Item and C_Item.GetItemInfoInstant) then return false end
	local _, _, _, _, _, class, sub = C_Item.GetItemInfoInstant(id)
	return class == 2 and sub == 20
end
local function hands(t)
	-- a shaman's weapons are blessed by spells, and those are not what this is about
	local shaman = UnitClass and select(2, UnitClass("player")) == "SHAMAN"
	local rod = pole()
	local function one(slot, id, left)
		left = (tonumber(left) or 0) / 1000
		if left <= 0 or slot == 16 and shaman and not rod or slot == 17 and shaman then return end
		mark("hand" .. slot, t + left, slot == 16 and rod and L.LURE or L.LONG, t, slot == 16 and rod or nil)
	end
	local read = C_Item and C_Item.GetWeaponEnchantInfo
	if read then
		local W = Enum and Enum.WeaponSlot
		for i, slot in ipairs(HANDS) do
			local w = W and (i == 1 and W.MainHand or i == 2 and W.OffHand) or i - 1
			for _, e in ipairs(read(w) or {}) do if e.hasEnchant then one(slot, e.enchantID, e.timeLeft) end end
		end
	elseif GetWeaponEnchantInfo then
		local a, al, _, ai, b, bl, _, bi = GetWeaponEnchantInfo()
		if a then one(16, ai, al) end
		if b then one(17, bi, bl) end
	end
end

local ring
local function wait()                   -- one timer, for the first of them. One that is already set to go off by then will do
	local first
	for _, s in pairs(soon) do if not first or s.at < first then first = s.at end end
	if not (first and C_Timer and C_Timer.After) then return end
	first = math.max(first, rest)
	if waits and waits <= first then return end
	turn, waits = turn + 1, first
	local this = turn
	C_Timer.After(math.max(0.05, first - now()), function() if this == turn then waits = false ring() end end)
end
function L.sample()                     -- both of them, one after the other
	if not L.READY then return end
	L.play()
	if C_Timer and C_Timer.After then C_Timer.After(2, function() if on() then L.play(true) end end) end
end
-- A look at what is on you. false: the game would not say
function L.look()
	if not on() then turn, waits, soon = turn + 1, false, {} return true end
	local t = now()
	was, soon, mine = soon, {}, {}
	blind = not pcall(buffs, t)          -- (hidden just now: what was seen before stands. Your hands are never hidden)
	if blind then for what, s in pairs(was) do if type(what) == "number" and s.ends > t then soon[what] = s end end end
	hands(t)
	for what, ends in pairs(said) do if ends < t then said[what] = nil end end
	wait()
	return not blind
end
function L.play(lure)
	if not PlaySoundFile then return end
	-- on the voices' volume: while you fish the splash may be turned up, and this must stay as soft as it is
	local voices = not GetCVar or GetCVar("Sound_EnableDialog") ~= "0"
	PlaySoundFile(L.SOUND:format(lure and "lure" or "buff"), voices and "Dialog" or "SFX")
end
ring = NR.timed(function()
	if not on() then return end
	if not fighting() or not blind then L.look() end      -- is it still there, and was it not renewed?
	local t, due = now(), false
	for _, s in pairs(soon) do if s.at <= t + 0.5 then due = math.max(due or 0, s.ends) end end
	if due and UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") then rest = t + 10      -- not now. Back on your feet with time left, you hear it
	elseif due then
		local lure = false
		for what, s in pairs(soon) do
			if s.at <= t + L.TOGETHER or s.ends <= due + L.TOGETHER then said[what], soon[what], lure = s.ends, nil, lure or s.lure end
		end
		L.play(lure)
	end
	wait()
end, "running low")

local function later(secs)              -- many changes in one go are one look
	if looking or not (C_Timer and C_Timer.After) then return end
	looking = true
	C_Timer.After(secs or 1, NR.timed(function()
		looking = false
		if fighting() then blind = true else L.look() end
	end, "running low"))
end
local f = CreateFrame("Frame")
L.frame = f
f:SetScript("OnEvent", NR.timed(function(_, e, _, info)
	if fighting() then blind = true return end
	if e == "UNIT_AURA" and type(info) == "table" and not secret(info.isFullUpdate) and not info.isFullUpdate then
		local ours = false
		for _, a in ipairs(info.addedAuras or {}) do ours = ours or known(a.spellId) end
		for _, id in ipairs(info.updatedAuraInstanceIDs or {}) do ours = ours or mine[id] end
		for _, id in ipairs(info.removedAuraInstanceIDs or {}) do ours = ours or mine[id] end
		if not ours then return end
	end
	later()
end, "running low"))
-- on or off, as the switch says
function L.apply()
	f:UnregisterAllEvents()
	if not on() then return L.look() end
	for _, e in ipairs({ "UNIT_AURA", "UNIT_INVENTORY_CHANGED" }) do pcall(f.RegisterUnitEvent, f, e, "player") end
	later()
end
NR.on("PLAYER_ENTERING_WORLD", L.apply)
NR.on("WEAPON_ENCHANT_CHANGED", function() if on() then later() end end)
NR.on("PLAYER_REGEN_ENABLED", function() if blind and on() then later() end end)
