-- Embertrace: rare alerts. When a rare mob shows up close by, Embertrace says so once, with a
-- soft ping, and puts it at the top of the target list with the star, so one click finds it.
-- A treasure the game marks on
-- the minimap is said too, once.
-- Seen, not guessed: a rare counts only when the game shows it to you (its nameplate comes
-- up, you mouse over it or target it, or the game puts its mark on the minimap). A spawn
-- spot from the data never pings, because a rare is so often not up.
-- Only what is worth it: not one far below your level, not one someone else has tagged,
-- not a dead one, never inside a dungeon (the dungeon guide names those). Once per rare
-- for a good while; it leaves the list a minute after you last saw it.
-- Follows "While you're here" (nearby), so Quiet silences it; the ping follows the sound
-- switch and the line the announce setting. Nothing runs per frame.
-- The rare book: every rare the game showed you is written down, quietly, for
-- the whole account: its name, level, where and when you last saw it (RareBook.lua reads it on
-- its page). Kept small: the newest R.BOOK rares, the oldest let go. Written even in Quiet, but
-- never inside a dungeon.

local _, NR = ...
if NR.twin then return end
local R = NR.rares or {}
NR.rares = R

R.KEEP = 60             -- seconds a rare stays on the list after you last saw it
R.AGAIN = 900           -- seconds before the same rare is said again
R.BELOW = 6             -- levels: a rare this far below you is not worth the ping
local said = {}         -- [name] = when it was said
local seen              -- { name, level, guid, at }: the rare on the list
local expiry = false

local function secret(v) return issecretvalue and issecretvalue(v) end
local function now() return GetTime and GetTime() or 0 end

local function inside()
	if not IsInInstance then return false end
	local _, kind = IsInInstance()
	return kind == "party" or kind == "raid"
end

local function on() return NR.opt("nearby") and not inside() end

-- Is this unit a rare worth naming? -> name, level
function R.worth(unit)
	if not (UnitExists and UnitExists(unit)) then return nil end
	if (UnitIsPlayer and UnitIsPlayer(unit)) or (UnitIsDead and UnitIsDead(unit)) then return nil end
	local c = UnitClassification and UnitClassification(unit)
	if secret(c) or (c ~= "rare" and c ~= "rareelite") then return nil end
	if UnitIsTapDenied and UnitIsTapDenied(unit) then return nil end
	local name = UnitName and UnitName(unit)
	if not name or secret(name) then return nil end
	local lv = UnitLevel and UnitLevel(unit)
	if secret(lv) then lv = nil end
	local mine = UnitLevel and UnitLevel("player") or 0
	if lv and lv > 0 and lv < mine - R.BELOW then return nil end
	return name, lv
end

local function ping()
	if NR.opt("sound") and PlaySound then PlaySound(SOUNDKIT and SOUNDKIT.MAP_PING or 3175, "SFX") end
end

-- "Rare close by: Gorefang, level 23"
function R.line(name, lv)
	local w = NR.herald and NR.herald.w or function(t) return t end
	local level = (lv and lv > 0) and (", level " .. lv) or ""
	return w("Rare close by: ") .. name .. w(level)
end

local function refreshList()
	if NR.targets and NR.targets.apply then NR.targets.apply() end
end

local check
check = function()
	expiry = false
	if seen and now() - seen.at >= R.KEEP then
		seen = nil
		refreshList()
	elseif seen then
		expiry = true
		C_Timer.After(R.KEEP - (now() - seen.at) + 0.1, check)
	end
end

-- ---------------------------------------------------------------- the rare book
R.BOOK = 30             -- rares the book keeps; the one seen longest ago goes first
local function clock() local t = time or (os and os.time) return t and t() or 0 end

-- The book itself, kept for the whole account: { { n = name, l = level, e = elite, z = zone,
-- m = map, x, y = where you stood, t = when (time()) }, ... }
function R.book()
	local s = NakisRoadSettings
	if not s then return nil end
	if type(s.rareBook) ~= "table" then s.rareBook = {} end
	return s.rareBook
end

-- Writes a rare down (or freshens it): where you stand and when. lv, elite and id (the creature's number) may be nil.
function R.keep(name, lv, elite, id)
	if inside() or type(name) ~= "string" or name == "" then return end
	local book = R.book()
	if not book then return end
	local e
	for _, r in ipairs(book) do if r.n == name then e = r break end end
	if not e then
		e = { n = name, t = clock() }
		book[#book + 1] = e
		while #book > R.BOOK do
			local old = 1
			for k, r in ipairs(book) do if (r.t or 0) < (book[old].t or 0) then old = k end end
			table.remove(book, old)
		end
	end
	if lv and lv > 0 then e.l = lv end
	if elite ~= nil then e.e = elite or nil end
	if id then e.id = id end
	e.t = clock()
	local map, x, y
	if NR.travel and NR.travel.where then map, x, y = NR.travel.where() end
	if map then e.m, e.x, e.y = map, x and math.floor(x * 10 + 0.5) / 10, y and math.floor(y * 10 + 0.5) / 10 end
	local z = GetRealZoneText and GetRealZoneText()
	if type(z) == "string" and z ~= "" and not secret(z) then e.z = z end
	if NR.book and NR.book.isOpen and NR.book.isOpen("rares") then NR.book.redraw() end
end

-- Any living rare the game shows you goes in the book, worth a ping or not.
function R.note(unit)
	if not (UnitExists and UnitExists(unit)) then return end
	if (UnitIsPlayer and UnitIsPlayer(unit)) or (UnitIsDead and UnitIsDead(unit)) then return end
	local c = UnitClassification and UnitClassification(unit)
	if secret(c) or (c ~= "rare" and c ~= "rareelite") then return end
	local name = UnitName and UnitName(unit)
	if not name or secret(name) then return end
	local lv = UnitLevel and UnitLevel(unit)
	if secret(lv) then lv = nil end
	local guid = UnitGUID and UnitGUID(unit)
	if secret(guid) then guid = nil end
	R.keep(name, lv, c == "rareelite", guid and tonumber(guid:match("%-(%d+)%-%x+$")))
end

-- A unit the game just showed you.
function R.look(unit)
	R.note(unit)
	if not on() then return end
	local name, lv = R.worth(unit)
	if not name then
		-- the one on the list, dead now (you got it, or someone did): off the list
		if seen and UnitIsDead and UnitIsDead(unit) and UnitName and UnitName(unit) == seen.name then
			seen = nil
			refreshList()
		end
		return
	end
	local fresh = not (seen and seen.name == name)
	seen = { name = name, level = lv, at = now() }
	if fresh then
		if not (said[name] and now() - said[name] < R.AGAIN) then
			said[name] = now()
			ping()
			if NR.herald and NR.herald.say then NR.herald.say(R.line(name, lv)) end
		end
		refreshList()
	end
	if not expiry then
		expiry = true
		C_Timer.After(R.KEEP + 0.1, check)
	end
end

-- The rare on the list now, or nil.
function R.current()
	if seen and on() and now() - seen.at < R.KEEP then return seen end
	return nil
end

-- The minimap's own mark (where this client has one): a rare, or a treasure, said once.
function R.vignette(id)
	local V = C_VignetteInfo
	local info = V and V.GetVignetteInfo and id and V.GetVignetteInfo(id)
	if type(info) ~= "table" or secret(info.name) or secret(info.atlasName) then return end
	local name, atlas = info.name, info.atlasName or ""
	if type(name) ~= "string" or name == "" then return end
	local kill, loot = atlas:find("Kill"), atlas:find("Loot") or atlas:find("Treasure")
	if not (kill or loot) then return end
	if kill then R.keep(name) end
	if not on() then return end
	if said[name] and now() - said[name] < R.AGAIN then return end
	said[name] = now()
	ping()
	if NR.companion and kill then NR.companion.say("rare", 0.6) end      -- the companion notices too
	local w = NR.herald and NR.herald.w or function(t) return t end
	if NR.herald and NR.herald.say then
		NR.herald.say(kill and (w("Rare close by: ") .. name) or (w("Treasure close by: ") .. name))
	end
end

if NR.plates and NR.plates.onShow then NR.plates.onShow(R.look) end
NR.on("PLAYER_TARGET_CHANGED", function() R.look("target") end)
NR.on("UPDATE_MOUSEOVER_UNIT", function() R.look("mouseover") end)
NR.on("VIGNETTE_MINIMAP_UPDATED", function(id, onMinimap) if onMinimap then R.vignette(id) end end)
