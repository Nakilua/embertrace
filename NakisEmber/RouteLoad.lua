-- RouteLoad.lua: the leveling guides live in NakisEmber_Routes, about 2.5 MB once read. While you level they
-- are read as you log in, as ever, and folded at once but for the one you follow (Guide.lua G.fold). At 60 with the
-- level 60 view on, nothing needs them until you open a guide or a page that shows them, so they stay on the disk
-- until NR.routes is first asked for.
-- What only looks around by itself asks NR.routesNow() instead: what is there, never a load.

local _, NR = ...
if NR.twin then return end

function NR.routesNow() return rawget(NR, "routes") end
function NR.loadRoutes(login)
	local there = rawget(NR, "routes")
	if there then return there end
	NR.routes = {}
	NR.fetch("NakisEmber_Routes")
	if NR.trimRoutes then NR.trimRoutes() end
	local G = NR.guide
	if login and G and G.fold then G.fold() end
	if G and G.paceNow and G.applyPace then G.applyPace() end
	if not login and G and G.fold then G.fold(true) end
	if not next(NR.routes) and C_Timer and not NakisRoadKeepAllData then      -- the folder is missing or switched off: say so, once
		C_Timer.After(5, function() if NR.say then NR.say(NR.gone("NakisEmber_Routes") or "the guides didn't load. Check that the NakisEmber_Routes folder is in your AddOns and switched on.") end end)
	end
	return NR.routes
end
setmetatable(NR, { __index = function(_, k) if k == "routes" then return NR.loadRoutes() end end })

NR.on("ADDON_LOADED", function(name)
	if name ~= NR.name then return end
	-- (a level the game doesn't know yet counts as leveling: the guides are read, as they always were)
	if ((UnitLevel and UnitLevel("player")) or 0) < NR.sixty.cap() or NR.opt("endgame") == false then NR.loadRoutes(true) end
end)
