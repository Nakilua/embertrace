-- Embertrace: "Smoother shapeshifts". Off unless you switch it on (Settings, under Advanced).
--
-- The little hitch on every shapeshift, stance or stealth is the game's own main action bar swapping
-- its page: 50 to 69 ms by /ember hitch, with no addon busy in it. That it goes away when two parts of the game
-- stop listening to its events was found by the addon BarStutter Removal, with thanks (THIRD_PARTY.md). This
-- quiets the same two parts in a way of its own:
--   1. the game's bar controller stops listening, so the main bar stays on the page you are on;
--   2. the game's 105 gamepad action buttons stop listening (they repaint on every form change too).
-- The buttons are found among all the game's frames, and there can be many tens of thousands of those. So
-- this looks in slices (a few hundred frames a tick, so no freeze), says nothing when it works,
-- and says one line, once, when it cannot. Only frames that share the gamepad buttons' own event handler AND
-- have a "Gamepad" name are touched. A /reload brings everything back, and switching it off needs one.
-- Nothing runs unless the switch is on: no events, no frame, no work.

local ADDON, NR = ...
if NR.twin then return end
local S = {}
NR.smooth = S

S.SLICE = 250        -- frames looked at in one tick while searching
S.CAP = 400000       -- never look at more than this many in all (a stop, not a limit that bites)
S.WAIT = 2           -- seconds after entering the world before it starts: the game's bar frames are made by then
S.ANCHOR = "GamepadMainActionBarFramePageUnitTopCenteredAnchorTopBarActionButton1"
S.PAGING = { "UPDATE_SHAPESHIFT_FORM", "UPDATE_BONUS_ACTIONBAR", "UNIT_DISPLAYPOWER", "UPDATE_SHAPESHIFT_USABLE" }

local st = { phase = "idle", controller = nil, gamepad = 0, scanned = 0, told = false }
S.state = st
local found, handler, cursor = {}, nil, nil

local function secret(v) return issecretvalue and issecretvalue(v) or false end

local function safe(f)
	if type(f) ~= "table" or secret(f) or not f.GetScript or not f.UnregisterAllEvents then return false end
	if f.IsForbidden then
		local ok, forbidden = pcall(f.IsForbidden, f)
		if not ok or forbidden then return false end
	end
	return true
end

local function tell(why)
	st.why = why
	if st.told then return end
	st.told = true
	NR.say("Smoother shapeshifts could not finish (" .. why .. "), so it is off for this session. The game's bars are untouched.")
end

-- 1. the bar controller
local function controller()
	local f = _G.ActionBarController
	if not safe(f) then return false, "the game's bar controller was not found" end
	local listening = false
	for _, e in ipairs(S.PAGING) do
		local ok, yes = pcall(f.IsEventRegistered, f, e)
		if ok and yes then listening = true end
	end
	if not listening then st.controller = "quiet" return true end       -- already not listening: nothing to do
	local ok, err = pcall(f.UnregisterAllEvents, f)
	if not ok then return false, "the bar controller refused: " .. tostring(err):sub(1, 60) end
	st.controller = true
	return true
end

-- 2. the gamepad buttons: found in slices, then switched off together
local function finish()
	local n = 0
	for i = 1, #found do
		local ok = pcall(found[i].UnregisterAllEvents, found[i])
		if ok then n = n + 1 end
		found[i] = nil
	end
	st.gamepad, st.phase, handler, cursor = n, "done", nil, nil
end

local function look()
	if st.phase ~= "scan" then return end
	local f = cursor
	for _ = 1, S.SLICE do
		local ok, nextFrame = pcall(EnumerateFrames, f)
		if not ok then tell("the game stopped listing its frames") st.phase = "failed" return end
		f = nextFrame
		if not f then break end
		st.scanned = st.scanned + 1
		if safe(f) then
			local okh, h = pcall(f.GetScript, f, "OnEvent")
			if okh and h == handler and not secret(h) then
				local okn, name = pcall(f.GetName, f)
				if okn and type(name) == "string" and name:find("Gamepad", 1, true) then found[#found + 1] = f end
			end
		end
	end
	cursor = f
	if not f then return finish() end
	if st.scanned >= S.CAP then
		for i = 1, #found do found[i] = nil end
		st.phase = "failed"
		return tell("the search for the gamepad buttons went on too long")
	end
	C_Timer.After(0, look)
end

local function scan()
	local anchor = _G[S.ANCHOR]
	if not safe(anchor) then st.phase = "done" return end              -- this client has none of them: nothing more to do
	local ok, h = pcall(anchor.GetScript, anchor, "OnEvent")
	if not ok or type(h) ~= "function" or secret(h) then st.phase = "done" return end
	handler, cursor, st.scanned, st.phase = h, nil, 0, "scan"
	C_Timer.After(0, look)
end

local waiting
function S.start()
	if st.phase ~= "idle" or not NR.opt("smoothShift") then return end
	if InCombatLockdown and InCombatLockdown() then      -- never in a fight: after it
		if not waiting then
			waiting = true
			NR.on("PLAYER_REGEN_ENABLED", function() waiting = false S.start() end)
		end
		return
	end
	st.phase = "work"
	local ok, why = controller()
	if not ok then st.phase = "failed" return tell(why) end
	scan()
end

-- the switch in Settings
function S.changed(on)
	if on then S.start() return end
	if st.controller or st.gamepad > 0 or st.phase == "scan" then
		NR.say("Smoother shapeshifts: off after your next /reload.")
	end
end

NR.on("PLAYER_ENTERING_WORLD", function()
	if st.phase ~= "idle" or not NR.opt("smoothShift") then return end
	C_Timer.After(S.WAIT, S.start)
end)

function S.report()
	if not NR.opt("smoothShift") then NR.say("Smoother shapeshifts is off (Settings, under Advanced).") return end
	local c = st.controller == "quiet" and "already quiet" or (st.controller and "stopped" or "not stopped")
	NR.say(("Smoother shapeshifts is on. Bar controller: %s. Gamepad buttons stopped: %d (%s)%s."):format(
		c, st.gamepad, st.phase, st.why and (", " .. st.why) or ""))
	NR.say("A /reload brings everything back as the game had it.")
end

local older = SlashCmdList.NAKISROAD
SlashCmdList.NAKISROAD = function(msg)
	local cmd = ((msg or ""):match("^%s*(%S*)") or ""):lower()
	if cmd == "smooth" then S.report() return end
	if older then return older(msg) end
end
