-- Embertrace: the game's own quest list ("All Objectives") steps aside, because the card does that job.
-- One switch in Settings, and `/ember tracker`
-- flips it. We only hide the frame and keep it hidden when the game shows it again; we never take it apart,
-- so switching off (or a /reload with the switch off) brings it back exactly as it was. It is also back whenever
-- the card isn't there to do its job: hidden, or at 60. Whoever touched it last has the say: a list another addon hid,
-- before us or after, is not ours to show; one it shows again is ours to hide, and to give back. Nothing runs
-- per frame: a hook on its Show and Hide, and a tiny re-hide a moment later, never in a fight (its quest item
-- buttons are protected, so the game would refuse and blame us).

local _, NR = ...
if NR.twin then return end
local T = {}
NR.tracker = T

local hooked, hid = false, false      -- hid: it is away, and we were the last to put it away

local function frame()
	local f = _G.ObjectiveTrackerFrame
	if type(f) == "table" and f.Hide and f.Show and f.IsShown then return f end
end

function T.wanted()
	return NR.opt("hideTracker") and not NR.atSixty and not (NakisRoadChar and NakisRoadChar.hidden) and true or false
end
-- Hide it, or bring it back if we were the ones who hid it. Waits for the end of a fight.
function T.apply()
	local f = frame()
	if not f then return end
	if InCombatLockdown and InCombatLockdown() then T.later = true return end
	T.later, T.was = nil, T.wanted()
	if T.was then
		if f:IsShown() then pcall(f.Hide, f) hid = true end
	elseif hid then
		hid = false
		pcall(f.Show, f)
	end
end

-- the card came or went (Window.lua W.draw asks each time it draws)
function T.follow() if T.was ~= nil and T.was ~= T.wanted() and not T.later then T.apply() end end

local function touched()      -- shown or hidden, by the game, another addon or us (we say so right after)
	hid = false
	if T.wanted() and C_Timer and C_Timer.After then C_Timer.After(0, T.apply) end
end

local function hook()
	local f = frame()
	if not f or hooked then return end
	hooked = true
	for _, m in ipairs({ "Show", "Hide", "SetShown" }) do
		if hooksecurefunc and f[m] then hooksecurefunc(f, m, touched) end
	end
end

function T.start()
	hook()
	T.apply()
end
NR.on("PLAYER_ENTERING_WORLD", T.start)
NR.on("PLAYER_REGEN_ENABLED", function() if T.later then T.apply() end end)

-- /ember tracker: flip it, and say so.
function T.toggle()
	NR.setOpt("hideTracker", not NR.opt("hideTracker"))
	local f = frame()
	NR.say(NR.opt("hideTracker") and "The game's quest list is hidden. /ember tracker brings it back."
		or f and not f:IsShown() and "The game's quest list isn't hidden from here any more." or "The game's quest list is back.")
end
