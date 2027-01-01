-- Embertrace beside MapUtils.
-- Two things, both through what MapUtils offers other addons
-- (its MapUtilsAPI, API.md in its folder) and the game's own map pin:
--   1. our quest marks, our shading and our farm spots each get a tick box in its Map Icons
--      menu, and so do fishing schools and wreckage; its "all map icons" eye and its reset count them too. We still draw them.
--   2. click one of its icons (a flight point, a boat, a dungeon door, a marker of your own)
--      and it sets the game's map pin: our arrow leads there, by road and by flight.
-- Without MapUtils none of this runs: nothing is listened for and every mark shows as before.
local _, NR = ...
if NR.twin then return end
local L = {}
NR.mapLink = L

local ART = "Interface\\AddOns\\NakisEmber\\Art\\"
-- (MapUtils keeps your ticks under these ids, so they stay as they were first named)
L.ID = { marks = "EmberpathMarks", shade = "EmberpathShade", farm = "EmberpathFarm", school = "EmberpathSchools", wreck = "EmberpathWreckage" }
L.BOXES = {
	{ "marks", "Embertrace quest marks", "menu-marks" },
	{ "shade", "Embertrace quest shading", "menu-shade" },
	{ "farm", "Embertrace farm spots", "menu-farm" },
	{ "school", "Embertrace fishing schools", "menu-school", "mapSchools" },      -- (these two are switches of ours too:
	{ "wreck", "Embertrace floating wreckage", "menu-wreck", "mapWrecks" },       -- their box moves the switch, for both maps)
}
L.PIN_NAME = "Your map pin"

function L.api()
	local a = _G.MapUtilsAPI
	return type(a) == "table" and type(a.RegisterPinCategory) == "function" and a or nil
end

-- Is this kind of ours ticked in MapUtils' menu for this map? Always yes without MapUtils.
function L.shown(kind, mapID)
	if not L.joined then return true end
	local a = L.api()
	if not (a and a.IsPinCategoryShown) then return true end
	local ok, yes = pcall(a.IsPinCategoryShown, L.ID[kind], mapID)
	return not ok or yes ~= false
end

local function redraw()
	local P = NR.pins
	local p = P and P.provider and P.provider()
	local W = WorldMapFrame
	if p and W and W.IsShown and W:IsShown() then p:RefreshAllData() end
end

-- A box that is a switch of ours as well: ticked there it is on here, and the other way round (L.tell).
local telling = false
local function ticked(b)
	return function()
		if telling then return end
		-- the tick itself, where MapUtils keeps it (its API.md): what it shows also depends on its eye and on the map
		-- that is open, and neither of those is a switch of ours moving
		local t = rawget(_G, "MAUTTAB")
		local on = type(t) == "table" and t["EXT_" .. L.ID[b[1]]]
		if type(on) == "boolean" and on ~= (NR.opt(b[4]) and true or false) then
			telling = true
			NR.setOpt(b[4], on)
			telling = false
		elseif NR.fishing and NR.fishing.map then NR.fishing.map.apply() end
	end
end
function L.tell(key)
	local a = L.joined and not telling and L.api()
	if not (a and a.SetPinCategoryShown) then return end
	telling = true
	for _, b in ipairs(L.BOXES) do
		if b[4] and (key == nil or key == b[4]) then pcall(a.SetPinCategoryShown, L.ID[b[1]], NR.opt(b[4]) and true or false) end
	end
	telling = false
end

function L.join()
	local a = L.api()
	if not a or L.joined then return L.joined == true end
	local all = true
	for _, b in ipairs(L.BOXES) do
		local ok, took = pcall(a.RegisterPinCategory, L.ID[b[1]], {
			label = b[2], icon = ART .. b[3], zoneOnly = true, defaultZone = not b[4], onChange = b[4] and ticked(b) or redraw,
		})
		all = all and ok and took == true
	end
	L.joined = all
	L.tell()
	if all then NR.on("USER_WAYPOINT_UPDATED", L.pinned) end
	return all
end

-- ---- the game's map pin: set by a click on the open map, our arrow leads there
local trip          -- the arrow's side trip this set, while it is still the arrow's
function L.going() return trip ~= nil and NR.arrow ~= nil and NR.arrow.trip == trip end

local function title()
	local tip = GameTooltip
	local line = tip and tip.IsShown and tip:IsShown() and _G.GameTooltipTextLeft1
	local text = line and line.GetText and line:GetText()
	if type(text) == "string" and text ~= "" and #text < 60 then return text end
	return L.PIN_NAME
end

function L.pinned()
	local A = NR.arrow
	if not (A and A.detour and C_Map and C_Map.GetUserWaypoint) then return end
	local p = C_Map.GetUserWaypoint()
	local at = p and p.position
	local x, y
	if at then
		if at.GetXY then x, y = at:GetXY() else x, y = at.x, at.y end
	end
	if not (p and p.uiMapID and x and y) then                -- the pin is gone: our trip goes with it
		if L.going() then A.detour(nil) end
		trip = nil
		return
	end
	-- only a pin you set by hand on the open map: one another addon lays down while you play
	-- (a quest helper's, a guide's) never takes the arrow
	local W = WorldMapFrame
	if not (W and W.IsShown and W:IsShown() and W.IsMouseOver and W:IsMouseOver()) then return end
	local cur = A.trip
	if cur and L.going() and cur[1] == p.uiMapID and math.abs(cur[2] - x * 100) < 0.01 and math.abs(cur[3] - y * 100) < 0.01 then
		return                                               -- the same pin again (MapUtils sets it on every click): the trip goes on, nothing starts over
	end
	A.detour({ p.uiMapID, x * 100, y * 100 }, title())
	trip = A.trip
	if trip then
		trip.arrive = function()                             -- there: the arrow goes back to the guide
			if L.going() then A.detour(nil) end
			trip = nil
		end
	end
end

NR.on("PLAYER_LOGIN", L.join)
