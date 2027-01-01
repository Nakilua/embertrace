-- Flight timer. Off by
-- default. While you ride a flight path the card's travel line reads "Landing at
-- Crossroads in 1:12". Times come from your own past flights (each landing is remembered,
-- account-wide), else the routes' NR.travel.flightSecs estimate; with neither, it counts up ("Flying to Crossroads · 0:45").
-- Nothing runs unless the switch is on and you are in the air: one tick a second then.
local _, NR = ...
if NR.twin then return end
local F = {}
NR.flight = F

local from, to, started, ticker, fare

local function short(name) return name and (name:match("^[^,]+") or name) or nil end

-- The flight point you are standing at and the one you clicked, by name, as the taxi map
-- lists them.
local function current()
	if not (NumTaxiNodes and TaxiNodeName and TaxiNodeGetType) then return end
	for i = 1, NumTaxiNodes() do
		if TaxiNodeGetType(i) == "CURRENT" then return TaxiNodeName(i) end
	end
end

local function idOf(name)
	if not (name and NR.flights) then return end
	for id, f in pairs(NR.flights) do if f[5] == name then return id end end
end

-- Down somewhere else than you picked (asked down early, at a flight master on the way): those seconds are no
-- time for that flight, and the planner counts on what is kept here.
F.STRAY = 300      -- yards from the flight master you picked
local function strayed(id)
	local T, f = NR.travel, id and NR.flights[id]
	local here = f and T and T.here and T.here()
	if not here then return false end
	local c, x, y = T.world(here[1], here[2], here[3])
	local fc, fx, fy = T.world(f[1], f[2], f[3])
	if not (c and fc) then return false end
	return c ~= fc or (x - fx) ^ 2 + (y - fy) ^ 2 > F.STRAY ^ 2
end

-- Seconds the flight takes, if anyone knows: your own last time on it first (the real
-- thing), then the routes' estimate (NR.travel.flightSecs, by flight point id).
function F.secs(a, b)
	if not (a and b) then return end
	local saved = NakisRoadSettings and NakisRoadSettings.flightTimes
	if saved and saved[a .. ">" .. b] then return saved[a .. ">" .. b] end
	local T = NR.travel
	local ia, ib = idOf(a), idOf(b)
	if T and T.flightSecs and ia and ib then
		local ok, s = pcall(T.flightSecs, ia, ib)
		if ok and type(s) == "number" and s > 0 then return s end
	end
end

local function clock(s)
	s = math.max(0, math.floor(s + 0.5))
	return ("%d:%02d"):format(math.floor(s / 60), s % 60)
end

-- The card's line while you fly, or nil (not flying, or the switch is off).
function F.line()
	if not (started and to and NR.opt("flightTimer")) then return end
	local gone = GetTime() - started
	local total = F.secs(from, to)
	if total and total - gone > 0 then
		return ("Landing at %s in %s"):format(short(to), clock(total - gone))
	end
	return ("Flying to %s · %s"):format(short(to), clock(gone))
end

-- Who wants to know when a flight starts and lands (the flight card's counters): fn(from, to)
-- and fn(from, to, seconds in the air). Called whether or not the timer line is on.
local startFns, landFns = {}, {}
function F.onStart(fn) startFns[#startFns + 1] = fn end
function F.onLand(fn) landFns[#landFns + 1] = fn end
local function tell(list, ...) for _, fn in ipairs(list) do pcall(fn, ...) end end

-- Where things stand: { from, to, started (GetTime), total (seconds, if known) } or nil on the ground.
function F.state()
	if not started then return nil end
	return { from = from, to = to, started = started, total = F.secs(from, to), fare = fare }
end

local land

local function tick()
	-- landed without the control event (it can be missed on a loading screen): land now
	if started and UnitOnTaxi and not UnitOnTaxi("player") then land() return end
	local line = F.line()
	local W = NR.window
	if line and W and W.flightText then W.flightText(line) end
end

local function stop()
	if ticker then ticker:Cancel() ticker = nil end
end

local function start()
	stop()
	if started and NR.opt("flightTimer") and C_Timer and C_Timer.NewTicker then ticker = C_Timer.NewTicker(1, tick) end
	if NR.window and NR.window.draw then NR.window.draw() end
end

local function takeOff()
	if started or not to then return end
	started = GetTime()
	tell(startFns, from, to)
	start()
end

function land()
	if not started then return end
	local took = GetTime() - started
	if from and to and took > 5 and NakisRoadSettings and not strayed(idOf(to)) then
		NakisRoadSettings.flightTimes = NakisRoadSettings.flightTimes or {}
		NakisRoadSettings.flightTimes[from .. ">" .. to] = math.floor(took + 0.5)
	end
	local a, b, paid = from, to, fare
	from, to, started, fare = nil, nil, nil, nil
	stop()
	tell(landFns, a, b, took, paid)
	if NR.window and NR.window.draw then NR.window.draw() end
end

-- The game sets the taxi flag a moment after it takes control away.
-- Look again a few
-- times, briefly, and only right after a flight was picked.
F.WATCH, F.WATCH_FOR = 0.25, 6
local watching
local function watch(left)
	if started or not to then watching = nil return end
	if UnitOnTaxi and UnitOnTaxi("player") then watching = nil takeOff() return end
	if left <= 0 or not (C_Timer and C_Timer.After) then watching = nil return end
	watching = true
	C_Timer.After(F.WATCH, function() watch(left - F.WATCH) end)
end

-- Where you stand when the flight map opens: by the time the click is seen the map may be shut.
local mapFrom
NR.on("TAXIMAP_OPENED", function() mapFrom = current() end)

-- A flight picked on the taxi map: from where you stand to the point clicked.
function F.picked(a, b, cost)
	from, to, started, fare = a or mapFrom, b, nil, tonumber(cost)
	if not watching then watch(F.WATCH_FOR) end
end
local hooked
function F.hook()
	if hooked or not TakeTaxiNode then return end
	hooked = true
	hooksecurefunc("TakeTaxiNode", function(slot) F.picked(current(), TaxiNodeName and TaxiNodeName(slot), TaxiNodeCost and TaxiNodeCost(slot)) end)
end
F.hook()
NR.on("PLAYER_LOGIN", F.hook)

NR.on("PLAYER_CONTROL_LOST", function()
	if to and not started then
		if UnitOnTaxi and UnitOnTaxi("player") then takeOff() elseif not watching then watch(F.WATCH_FOR) end
	end
end)

NR.on("PLAYER_CONTROL_GAINED", function() land() end)

-- The switch flipped mid-flight: start or stop the tick.
function F.refresh()
	if started then start() else stop() end
end
