-- Embertrace Pages (loaded on demand): a thin line along the bottom of the world map, in the theme you wear:
--   Durotar (1 to 10)   52.3, 41.8
-- the zone the map shows, the levels the route spends there (coloured as the game colours a
-- quest of that level for you), and where you stand when the map shows your zone. Pressed into
-- the bottom-left corner of the map, away from where other map addons put their coordinates
-- (the bottom middle, the title bar).
-- Cost: nothing until the map first opens (NakisEmber/Polish.lua hooks the map and loads this then;
-- one small frame, kept). It looks five times a
-- second only while the map is open (its frame's own update, which the game stops when the map
-- shuts) and touches its words only when they change. Hide everything hides it as well.

local NR = _G.EmbertracePagesHost
if not NR or not NR.mapstrip then return end
local M = NR.mapstrip

M.EVERY = 0.2          -- seconds between looks while the map is open
M.H = 26               -- the strip's height
M.PAD = 16             -- room before the words
M.FADE = 90            -- the band runs on past the words this far, fading out
M.GAP = "     "        -- between the zone and where you stand

local strip, wait = nil, 0
local lastMap, lastName, lastRange, lastWords

local function mapName(map)
	local info = map and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(map)
	return info and info.name or nil
end

-- The levels the route spends in this zone, over every route of your side that walks it: lo, hi.
function M.levels(map)
	local R = NR.road
	if not (map and NR.routes) then return nil end
	local me = ((UnitFactionGroup and UnitFactionGroup("player")) or ""):sub(1, 1)
	local lo, hi
	for _, r in pairs(NR.routes) do
		if type(r) == "table" and r.zone == map and not r.special and (r.faction == me or r.faction == "B")
			and NR.guide and NR.guide.figures then
			local f = NR.guide.figures(r)
			local a, b = f.low, f.top                         -- first step to last, the figures the Guides page gives
			if a and b then
				lo = lo and math.min(lo, a) or a
				hi = hi and math.max(hi, b) or b
			end
		end
	end
	return lo, hi
end

-- "1-10", or "12" when the zone is all one level
function M.range(lo, hi)
	if not lo then return nil end
	if lo == hi then return tostring(lo) end
	return ("%d to %d"):format(lo, hi)      -- as the dungeon pages write it
end

-- How the game would colour it for you: the level nearest yours inside the range, as a quest's.
local function rangeHex(lo, hi)
	local level = (UnitLevel and UnitLevel("player")) or 1
	local at = math.max(lo, math.min(hi, level))
	local c = GetQuestDifficultyColor and GetQuestDifficultyColor(at)
	local skin = NR.skin()
	if type(c) == "table" and c.r then return NR.hex(NR.kit.deepen({ c.r, c.g, c.b }, skin.ground, 4.5)) end
	return NR.hex(skin.sub)
end

-- The plain words: "Durotar (1 to 10)     52.3, 41.8". x, y nil when you are not on this map.
function M.words(name, lo, hi, x, y)
	if not name then return nil end
	local out = name
	local r = M.range(lo, hi)
	if r then out = out .. " (" .. r .. ")" end
	if x and y then out = out .. (M.GAP .. "%.1f, %.1f"):format(x, y) end
	return out
end

-- The same, coloured: the name as places are, the levels as a quest of them, the place in the words' own ink.
local function painted(name, lo, hi, x, y)
	local out = name
	local r = M.range(lo, hi)
	if r then out = out .. (" %s(%s)|r"):format(rangeHex(lo, hi), r) end
	if x and y then out = out .. ("%s%s%.1f, %.1f|r"):format(M.GAP, NR.hex(NR.skin().text), x, y) end
	return out
end

-- One look: what the map shows, and where you are on it. Words touched only when they change.
function M.look()
	local W = rawget(_G, "WorldMapFrame")
	if not (strip and W) then return end
	if NR.stowed and NR.stowed() then        -- everything hidden: the band too (it keeps looking, so it comes back with the rest)
		if lastWords ~= false then lastWords = false strip.text:SetText("") strip:SetAlpha(0) end
		return
	end
	local shown = W.GetMapID and W:GetMapID()
	if shown ~= lastMap then
		lastMap = shown
		lastName = mapName(shown)
		local lo, hi = M.levels(shown)
		lastRange = lo and { lo, hi } or false
	end
	if not lastName then   -- a map with no name: the band goes quiet (never hidden, or its looks would stop)
		if lastWords then lastWords = nil strip.text:SetText("") strip:SetAlpha(0) end
		return
	end
	local x, y
	if NR.travel and NR.travel.where then
		local m, mx, my = NR.travel.where()
		if m and m == shown and mx then x, y = math.floor(mx * 10 + 0.5) / 10, math.floor(my * 10 + 0.5) / 10 end
	end
	local lo, hi = nil, nil
	if lastRange then lo, hi = lastRange[1], lastRange[2] end
	local words = painted(lastName, lo, hi, x, y)
	if words == lastWords then return end
	lastWords = words
	strip.text:SetText(words)
	strip:SetWidth(M.PAD * 2 + (strip.text:GetStringWidth() or 100) + M.FADE)
	strip:SetAlpha(1)
end

local function onUpdate(_, elapsed)
	wait = wait - (elapsed or 0)
	if wait > 0 then return end
	wait = M.EVERY
	M.look()
end

local function build(W)
	local host = W.ScrollContainer or W
	strip = CreateFrame("Frame", nil, host)
	strip:SetHeight(M.H)
	strip:SetPoint("BOTTOMLEFT", host, "BOTTOMLEFT", 0, 0)
	if strip.SetFrameLevel and host.GetFrameLevel then strip:SetFrameLevel((host:GetFrameLevel() or 0) + 2900) end   -- above the map's pins
	if strip.EnableMouse then strip:EnableMouse(false) end                                                         -- clicks go through to the map
	local K = NR.kit
	strip.bg, strip.fade, strip.line = K.flat(strip, "BACKGROUND"), K.flat(strip, "BACKGROUND"), K.flat(strip, "BORDER")
	strip.bg:SetPoint("TOPLEFT") strip.bg:SetPoint("BOTTOMRIGHT", -M.FADE, 0)
	strip.fade:SetPoint("TOPLEFT", strip.bg, "TOPRIGHT") strip.fade:SetPoint("BOTTOMRIGHT")
	strip.line:SetPoint("TOPLEFT") strip.line:SetPoint("TOPRIGHT")
	K.thin(strip.line, "h", 1)
	strip.text = K.text(strip, "body")
	strip.text:SetPoint("LEFT", strip, "LEFT", M.PAD, 0)
	strip.text:SetWordWrap(false)
	local function dress(skin)
		K.paint(strip.bg, skin.ground, 0.88)
		NR.dusk.fade(strip.fade, "HORIZONTAL", skin.ground, 0.88, skin.ground, 0)
		NR.dusk.rule(strip.line, skin, 0.3)
		K.ink(strip.text, skin.words.place)
		lastWords = nil                       -- its inks are in the words: said again at the next look
	end
	dress(NR.skin())
	NR.onSkin(dress)
	strip:SetScript("OnUpdate", onUpdate)
	M.frame = strip
end

-- The map opened: made the first time, then a fresh look at once.
function M.shown()
	local W = rawget(_G, "WorldMapFrame")
	if not W then return end
	if not strip then build(W) end
	lastMap, lastWords, wait = nil, nil, M.EVERY
	M.look()
end

-- another pace moves the levels: read them again at the next look
function M.forget() lastMap = nil end

