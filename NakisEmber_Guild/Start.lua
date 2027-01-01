-- Start.lua: everything is here. Guild.lua calls U.begin() once the folder is in: the game hands over the saved board only after these
-- files have run (just before ADDON_LOADED), so whatever is read while they run is an empty one that is thrown away.
local NR = _G.EmbertraceGuildHost
if not NR then return end
local U = NR.guild
function U.begin()
	U.begin = nil
	for _, k in ipairs({ "board", "words", "people", "things", "hunt", "shelf", "wire", "say", "act", "track", "pay" }) do if not U[k] then return end end      -- (a file is missing: the page says so, and nothing half works)
	U.board.start()
	U.ready = true
end
NR.on("SKILL_LINES_CHANGED", (function()
	local at, due = -300, false
	return function()
		if due then return end
		due = true
		C_Timer.After(math.max(5, 300 - (GetTime() - at)), NR.timed(function() due, at = false, GetTime() if U.ready then U.board.freshen() end end, "Start.lua skills"))
	end
end)())
C_Timer.After(30, NR.timed(U.board.freshen, "Start.lua skills"))
C_Timer.After(45, NR.timed(U.wire.settle, "Start.lua settle"))      -- what another character of ours heard still wants our nod
