-- The way on foot.
--
--
--
-- Ground.lua knows, for every square round you, which way is the quickest to the place. This file turns that
-- into what the arrow points at: the farthest spot on that way you can run to in a straight line, looked at
-- afresh on every look, so it slides along the way as you do, round the hill, over the bridge, through the
-- pass and into the cave. Once nothing stands between you and the place, the arrow points at the place itself.
--
-- Steady: the spot in hand is kept while it is still as good as the new one, so two ways of the same length
-- never take turns, and the arrow turns at a corner once.

local _, NR = ...
if NR.twin then return end
local R = {}
NR.roads = R

R.DIRECT = 150         -- yards: nearer than this, with nothing in between, the place itself is pointed at
R.HERE = 12            -- yards: this near it is always the place itself...
R.ON = 20              -- ...and once you have stood there puzzled, only on the very floor of the place, a square or so away
R.ROUND = 70           -- ...unless the way there costs more than this (some 45 yards): up the stairs, round to the door
R.LET = 1.5            -- seconds something must stand in between before the way takes the arrow back
R.REACHED = 10         -- yards: the spot in hand counts as reached
R.CLOSE = 3            -- yards: ...and this near it is behind you
R.MIDDLE = 1.5           -- yards: ...and this near the middle of a square is reached
R.NEVER = 24           -- yards run while sent to the middle of your own square (never more than six away), and still not there: nobody can stand on it
R.CALM, R.NEAR = 1, 16 -- seconds between two turns right about for spots nearer than this many yards
R.ROUNDS, R.FAR, R.HOLD = 15, 22, 8      -- four of them in so many seconds on one spot: a spot of the way this far off is shown, this long
R.TIGHT = 20              -- seconds it isn't, once you ran into what stands before it
R.TURN = 30            -- degrees: a new spot in about the same direction is taken at once
R.SLACK = 26           -- cost units: a spot in another direction is taken only when the one in hand is this much worse (about 17 yards)
R.SLIP = 2             -- yards over the edge of a square that change nothing, when the way doesn't go there
R.EVERY = 0.4          -- seconds between looks along the way while you stay in one square
R.WAIT = 2.5           -- seconds the dart keeps its old heading while the way to a new place is worked out (one turn, not two)
R.ABOARD = 20          -- yards round a lift you have come to: still at it
R.PORTAL = 60          -- yards from one end to the other: a portal, no lift
R.RIDE = 3             -- seconds at it, and you may have gone up (or down) with it
R.IDLE = 60            -- seconds nobody has asked for a way (the arrow is off, a long flight, a dungeon): its working room is given back
R.OFF = 5              -- squares: how far from ground you can stand on you may be (on a rock, a fence, a boat's edge)
R.FLYING = 22          -- yards a second: faster than this you are not on the ground (the fastest mount runs about 14)...
R.LEAP = 60            -- ...once it has gone on for this many yards: a Blink or a Charge is over sooner

R.PUZZLED = 6          -- seconds right at the place out of a fight, with nothing come of it: if another floor is as likely, you stand on that one
R.PATIENT = 15         -- ...so long when the arrow led you here: then this floor is the likelier one
R.SHOWN = 6            -- ...and after so long of not going the way it then shows, it was right the first time

R.PUSH = 1             -- seconds of running the way the arrow points...
R.GAIN = 0.3           -- ...with less than this share of the ground covered: you push at something the map doesn't know
R.SLIDE = 0.78         -- ...or less than this and off to one side: you slide along it (slower but straight on is only a slope, or a bad line)
R.STILL = 5            -- seconds of running the arrow's way without coming a square nearer: the way on from here is not what the map says
R.DOOR = 10             -- yards: what you run into farther than this before the door it leads you to is not that door
R.AGAIN = 40           -- seconds that is remembered
R.ROAM = 8             -- yards: who runs about within so many of one spot in a house, and not its way, looks for the way on
R.OWN = 12             -- yards gone on end another way than the arrow's: you have something else in mind, and how near you were counts from where you turn back
R.TRUST = 45           -- seconds the map is trusted again, whatever you run into, once the walls learned here had shut you in
R.CONE = 60            -- degrees either side of the arrow that count as running its way
R.WITHOUT = 1800       -- seconds a place is led to without the maps of houses, once following them has come to nothing (the net, below); and on, for as long as it stays the one you are after

local sqrt, huge, floor = math.sqrt, math.huge, math.floor
local lead            -- { c, x, y, under, t0, out = the table the arrow holds, S = where you stood, ... }
local maps             -- Inside.lua, while it is put aside (see the net, below)
local nets = {}        -- [place] = until when that one is led to without it
local told = false     -- the place last asked about is one the ground leads to
local news = false     -- the way came whole, or let go, since the arrow last asked

local used, watch = 0, false      -- when the arrow last asked; a look at that is due

local function now() return GetTime and GetTime() or 0 end
-- About once a minute while there is a way in hand, and not at all once it is let go.
local function idle()
	local left = R.IDLE - (now() - used)
	if left > 0 then return C_Timer.After(left, idle) end
	watch = false
	R.forget()
end
local function dist(ax, ay, bx, by) return sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) end
-- Under a roof? Ironforge and Undercity lie whole under ground, though the client says "outdoors" in them (you may ride there).
local DEEP = { [1455] = true, [1458] = true }
local function indoors()
	if NR.doors and NR.doors.indoors and NR.doors.indoors() then return true end
	local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	return DEEP[map or 0] or false
end

if NR.ground then NR.ground.whenReady(function() news = true end) end

-- Where you stand in window F, or the nearest square with a way on (you are on a rock, in a tree's roots).
local function standing(P, F, x, y)
	local E = NR.ground
	local a = E.stand(F, x, y, P.S, indoors())
	if a and F.D[a] < huge then P.fl, P.flF = a, F.id return a end
	local cx, cy = E.cellOf(F.L, x, y)
	local z = P.fl and P.flF == F.id and E.high(F, P.fl)               -- (how high the last square lay that you stood on)
	local best, low
	for r = 1, R.OFF do
		for dx = -r, r do
			for dy = -r, r do
				if math.max(dx, -dx, dy, -dy) == r then
					local i = E.near(F, cx + dx, cy + dy, z)
					if i and F.D[i] < huge then
						local sx, sy = E.spotOf(F, i)
						local d = F.D[i] + dist(x, y, sx, sy) * 3
						if not low or d < low then best, low = i, d end
					end
				end
			end
		end
		if best then return best, true, a ~= nil end
	end
	return nil, true, a ~= nil
end

-- Is the place itself in plain reach from where you stand (nothing in between)?
local function plain(P, F, a, x, y)
	local E = NR.ground
	local d = dist(x, y, P.x, P.y)
	if F.Q and F.Q.gn > 0 then return F.D[a] == 0 and d <= R.HERE end      -- (in a house: in by its door first)
	local goal = F.goal
	if d <= R.HERE and (not goal or F.D[a] <= (P.fine and R.ON or R.ROUND)) then return true end      -- (else it stands on the floor above, or behind the wall)
	if d > R.DIRECT or not goal then return false end
	local gx, gy = E.spotOf(F, goal)
	local off = dist(gx, gy, P.x, P.y)
	if off > 3 * F.L.cs then return false end                                                  -- (nobody can stand at the place itself: the way leads to where one can)
	if off < F.L.cs then gx, gy = P.x, P.y end
	local ok, cost, last = E.clear(F, a, x, y, gx, gy)
	if ok and last ~= goal then                                                               -- (right over it or under it: another floor of its very square, and there is a way to go yet)
		local sx, sy = E.spotOf(F, last)
		local mx, my = E.spotOf(F, goal)
		if sx == mx and sy == my then return false end
	end
	return ok and (last == goal or F.D[last] <= (P.fine and R.ON or 40)) and cost <= F.D[a] * 1.1 + 24 or false
end

-- How fast your legs go, and which way you face (the game hides both at times: 0, and nil)
local function legs()
	local v = GetUnitSpeed and GetUnitSpeed("player") or 0
	if type(v) ~= "number" or (issecretvalue and issecretvalue(v)) then v = 0 end
	local f = GetPlayerFacing and GetPlayerFacing()
	if type(f) ~= "number" or (issecretvalue and issecretvalue(f)) then f = nil end
	return v, f
end
R.legs = legs

-- Do you run where the arrow points and get nowhere, or slide off sideways? A fence, a closed gate, a rock the walking maps
-- never had: then that side of the square is shut for a while and the way is worked out afresh round it (or you are on
-- another floor than thought, and the way from that one is taken). -> true and the way to what you run into: what your
-- steps should have made less what they did make. (Strafing covers the ground, only not ahead: that is no wall.)
local function pushed(P, x, y)
	local t = now()
	local dt, ox, oy = t - (P.ft or t), P.fx, P.fy
	if ox and dt < 0.03 then return false end               -- (looked at twice in one frame)
	P.ft, P.fx, P.fy = t, x, y
	local v, f = legs()                                     -- (hidden: no wall is learned then)
	if P.mid and ox and v > 2 and dt < 0.7 then P.midr = (P.midr or 0) + v * dt end
	local ax, ay = P.tx, P.ty
	if P.direct then ax, ay = P.x, P.y end
	if ox and ax and f and v > 2 and dt > 0 and dt < 0.7 and not (IsSwimming and IsSwimming()) and not (IsFalling and IsFalling()) then
		local ux, uy = math.cos(f), math.sin(f)                -- (0 is north, the way x grows; a quarter turn is west, the way y grows)
		local d, fight = dist(x, y, ax, ay), InCombatLockdown and InCombatLockdown()      -- (who fights runs to and fro, and is no nearer for other reasons)
		if d > (P.mid and P.lone and 0.8 or 2) and (ax - x) * ux + (ay - y) * uy > math.cos(math.rad(R.CONE)) * d then
			local mx, my = x - ox, y - oy
			P.ownx = nil
			P.for_, P.ran, P.made, P.still = P.for_ + dt, P.ran + v * dt, P.made + sqrt(mx * mx + my * my), P.still + (fight and 0 or dt)
			P.ex, P.ey = P.ex + ux * v * dt - mx, P.ey + uy * v * dt - my
			if P.for_ < R.PUSH then return false end
			local ran, made, ex, ey = P.ran, P.made, P.ex, P.ey
			P.ran, P.made, P.for_, P.ex, P.ey = 0, 0, 0, 0, 0
			d = sqrt(ex * ex + ey * ey)
			if d < 1 or made >= R.SLIDE * ran then return false end
			ex, ey = ex / d, ey / d
			if made < R.GAIN * ran or ex * ux + ey * uy < 0.94 then return true, ex, ey end
			return false
		end
		-- (gone off to do something else: held against how near you once were, the whole way back was "no nearer", and after five
		-- seconds of it a door or a step you had just come by was taken for shut)
		if not P.ownx then P.ownx, P.owny = ox, oy
		elseif dist(x, y, P.ownx, P.owny) > R.OWN then P.ownx, P.owny, P.low, P.still = x, y, huge, 0 end
		-- Running, but not its way, and never more than a few yards from here, in a house or at one: you look for the way on and
		-- find none. That is no nearer either, and counts half. (Who has something else in mind gets away from here; who fights
		-- runs about, too, and out on the land one goes round a rock just so)
		if not P.qx or dist(x, y, P.qx, P.qy) > R.ROAM then P.qx, P.qy, P.qi = x, y, nil end
		P.qi = P.qi or P.S.i
		if P.qi and not fight then P.still = P.still + dt / 2 end
	end
	P.ran, P.made, P.for_, P.ex, P.ey = 0, 0, 0, 0, 0
	return false
end
R.pushed = pushed
-- At a lift the arrow leads over it to where you get off, and on from there. That holds below and above, and which of the
-- two you are at shows by the side you walk off: the game never says. -> the spot to show, and "lift" or "portal"; nil: not at one
local function atLift(P, F, x, y)
	local E, b = NR.ground, P.board
	local by = P.by and P.byF == F.id and P.by
	if b and (dist(x, y, b.fx, b.fy) > R.ABOARD or b.off and not by) then b = nil end
	if not b and by then
		local lx, ly = E.spotOf(F, by)
		if dist(x, y, lx, ly) <= R.CLOSE + 1 then
			local ox, oy, cx, cy, level, h = E.across(F, by)
			if ox then
				b = { t = now(), x = ox, y = oy, fx = lx, fy = ly, cx = cx, cy = cy, level = level, kind = dist(ox, oy, lx, ly) > R.PORTAL and "portal" or "lift" }
				if h then
					local _, nx, ny = E.ahead(F, h, ox, oy)
					b.nx, b.ny, b.up = nx, ny, E.over(F, by, h)
				end
			end
		end
	end
	P.board, P.S.ride = b, nil
	if not b then return nil end
	if b.kind == "portal" then return b.fx, b.fy, b.kind end
	if now() - b.t >= R.RIDE then P.S.ride = b end                   -- (E.stand: you may be at the other end by now)
	if NR.inside then                                                -- (the exact lift, and every stop of it)
		local nx, ny, up = NR.inside.upon(F, b.fx, b.fy, x, y)
		if nx then
			b.off, b.up = false, up
			return nx, ny, b.kind
		end
		NR.inside.bound(b.x, b.y)
	end
	b.off = b.off or dist(x, y, b.x, b.y) < R.CLOSE + 1
	if b.off and b.nx then return b.nx, b.ny, b.kind end
	return b.x, b.y, b.kind
end
-- Did you come through the air (a flight path, a portal)? What you were over is not where you walked: read as walked, the
-- ground put you on the floor under Orgrimmar's flight tower and sent you 1,000 yards back to The Drag. Then
-- what was thought about floors and walls is dropped, and where you come down is looked at afresh.
local function flew(P, x, y)
	local t, taxi, was = now(), UnitOnTaxi and UnitOnTaxi("player") or false, P.air
	if not taxi and P.vt and t - P.vt < 0.3 then return was end
	local d = P.vt and dist(x, y, P.vx, P.vy) or 0
	local fast = P.vt ~= nil and t > P.vt and d > R.FLYING * (t - P.vt)
	P.leapt = fast and (P.leapt or 0) + d or 0           -- (a Blink or a Charge is fast too, and over in a moment)
	P.air = taxi or fast and P.leapt > R.LEAP
	P.vx, P.vy, P.vt = x, y, t
	return P.air or was, was and not P.air      -- (-> in the air or just down; just down: once)
end

-- One look: where to point from (x, y). -> world x, y of the spot, the yards of the way past it, "lift" or "portal" when
-- you are at one; or nil when the place itself is to be pointed at (or there is no telling).
local function seek(P, x, y, again)
	local E, I = NR.ground, NR.inside
	if I and not P.placed then P.placed = I.place(P) end              -- (where the one you are after really stands)
	if I and not again then                                           -- (in a house or a cave, and on which floor of it: Inside.lua)
		I.track(P.c, x, y, P.S)
		if P.stay then I.stayed(P, x, y) end
	end
	local W = E.to(P.c, P.x, P.y, P.under, x, y, P.S)
	if not W or W.state ~= "ready" then
		P.known = W and W.state or "none"
		if not P.anew then P.anew, P.t0 = true, now() end               -- (worked out anew, for whatever reason: R.holding() counts from here)
		return nil
	end
	P.known, P.anew = "ready", nil
	local air, down = flew(P, x, y)
	if air then
		for k in pairs(P.S) do P.S[k] = nil end
		if I then I.lose() end
		P.on, P.fx, P.ft, P.tx, P.care, P.scraped, P.still, P.ran, P.made, P.for_, P.ex, P.ey = nil, nil, nil, nil, nil, nil, 0, 0, 0, 0, 0, 0
		if down then                -- (and the way was worked out for somebody up there: once more, from here)
			E.again()
			P.known = "work"
			return nil
		end
	end
	local F = W.field
	if I and not again then P.round = I.rounds(P, x, y) or P.round end
	local inn = P.S.i ~= nil
	if inn ~= (P.inn or false) then                                   -- (in by a door, or out: what was in hand belongs to the other side of it)
		P.inn = inn
		P.chance = inn and P.tx and not P.key and not P.lift            -- (the way passes by here, it does not go in: I.look)
		P.chx, P.chy, P.chl, P.chk = P.tx, P.ty, P.rest, P.a and P.ak
		P.tx, P.direct, P.a, P.on, P.care, P.mid, P.board, P.hi, P.mids, P.key = nil, false, nil, nil, nil, nil, nil, nil, nil, nil
		-- (to and fro over one sill is no nearer: only who got away from here starts anew)
		if not P.qx or dist(x, y, P.qx, P.qy) > R.ROAM then P.still = 0 end
		P.low, P.bar, P.rise = huge, 0, nil
	end
	if inn then
		local sx, sy, yd, kind = I.look(P, F, x, y)
		if sx == false then return seek(P, x, y, true) end
		return sx, sy, yd, kind
	end
	local a, off, own = standing(P, F, x, y)
	local rx, ry, step = x, y, false
	if off and F.Q then                                                -- (on the step of a door: led from the spot before it)
		local b, bx, by = I.step(F, P.S, x, y)
		if b then a, x, y, off, own, step = b, bx, by, false, false, true end
	end
	-- (what you ran into shut you in, or the way ends right here because of it: it was no wall)
	local ends = a and not off and F.N[a] == 0 and a ~= F.goal and F.D[a] > 60 and #E.walls() > 0 and not (F.Q and F.Q.by[a]) and not select(2, E.yards(F, a))
	if (own or ends) and #E.walls() > 0 and not E.busy() and E.forgive(F, x, y) then
		P.tx, P.direct, P.trust = nil, false, now() + R.TRUST
		E.again()
		P.known = "work"
		return nil
	end
	if not a then
		if not E.busy() then P.lost = true end
		return nil
	end
	P.lost = false
	local t = now()
	if a ~= P.on and F.id == P.onF and P.on and not off then E.passed(F, P.on, a) end
	P.on, P.onF = not off and a or nil, F.id      -- (the number, not the window itself: windows are used again, and its squares are others then)
	-- does the way climb or drop? (off the ground, on a rock or a fence, there is no telling)
	if a ~= P.ra or F.id ~= P.rf or t - P.rt >= R.EVERY then P.ra, P.rf, P.rt, P.rise = a, F.id, t, not off and E.slope(F, a, P.S) or nil end
	local since = P.still
	local stuck, ux, uy = pushed(P, rx, ry)
	-- To and fro on one spot is no nearer either: what the way costs from here has to come down as you run it. If it doesn't,
	-- you are on another floor than thought, or the next step of the way is not there.
	if P.board then stuck, P.still = false, 0 end                    -- (waiting for the lift, or going with it)
	if F.id ~= P.sf or F.D[a] <= P.low - 12 then
		if F.id ~= P.sf or P.low < huge then P.still = 0 end           -- (huge: nothing to hold it against yet)
		P.sf, P.low = F.id, F.D[a]
	end
	local twice = P.round == "again"
	if P.round and (P.tx or not twice) then P.round, P.still = nil, R.STILL end      -- (just out by a door, and nothing in hand yet that could be shut: at the next look)
	if t < (P.wide or 0) then                                       -- (the spot shown then may well stand behind a wall)
		if stuck then                                               -- (you ran right at it: no use showing it any longer)
			P.wide, P.tight, P.tx = nil, t + R.TIGHT, nil
			if not E.doubt(F, P.S, ux, uy, off) then E.doubt(F, P.S, ux, uy, off) end
			a, off = standing(P, F, x, y)
			if not a then return nil end
		end
		stuck, P.still = false, math.min(P.still, since)
	end
	-- the middle of your own square can't be stood on (a ledge, a trunk): that is no wall in the way, on from where you are. (Only
	-- where the square has one floor. Where it has several you may be on another one than thought, and that is looked into first)
	if P.mid and P.tx and not off and (P.lone and (stuck or P.still >= R.STILL) or (P.midr or 0) > R.NEVER) then
		P.nomid, P.mid, P.tx, stuck, P.still = E.key(F, a), nil, nil, false, 0
	end
	-- up against a wall the map has: nothing new, only a corner cut too fine. Square by square round it, then (once)
	if stuck and ux and not off and P.scraped ~= E.key(F, a) and E.known(F, a, x, y, ux, uy) then
		P.care = E.key(F, a)
		stuck, P.scraped, P.tx = false, P.care, nil
	end
	local still = P.still >= R.STILL
	if still then P.still = 0 end
	if (stuck or still) and I and not twice and I.doubt(P.S, P.ct and t - P.ct < R.AGAIN, ux, uy) then                    -- (you are in that house after all, or on another floor of it)
		P.tx, P.direct = nil, false
		return seek(P, rx, ry, true)
	end
	-- (that door doesn't open, or there is no getting to it. What you run into a good way before it is something else: that first)
	local door = P.key and F.Q and P.key
	local shut = (stuck or still) and door and (not P.kx or dist(rx, ry, P.kx, P.ky) < R.DOOR)
	if (stuck or still) and not shut then
		if E.doubt(F, P.S, ux, uy, off) then
			P.tx, P.direct, P.bar, P.still = nil, false, t + 6, 0
			a, off = standing(P, F, x, y)
			if not a then return nil end
			-- (another floor: how near you were counts from there. Held against what the wrong one said, five seconds of
			-- running the right way were "no nearer" too, and the arrow sent you to and fro for good: Orgrimmar)
			P.low = F.D[a]
		elseif off then
			P.tx = nil
		elseif P.mid and P.tx then                                   -- (not on another floor: then it is the middle of this square)
			P.nomid, P.mid, P.tx = E.key(F, a), nil, nil
		elseif t >= (P.trust or 0) and (stuck and E.wall(F, a, x, y, ux, uy) or not stuck and E.noStep(F, a)) then
			P.tx, P.direct, P.bar, P.t0 = nil, false, t + 6, t
			E.again()
			P.known = "work"
			return nil
		else shut = door end                                            -- (nothing left to learn right here: not by that door, then, far as it is)
	end
	if shut then
		I.shut(door)
		P.tx, P.key, P.direct, P.t0 = nil, nil, false, t
		E.again()
		P.known = "work"
		return nil
	end
	-- right above or below it (you logged in up there, or fell, or came over the roof): nothing you did tells the floors apart,
	-- the way was taken to be done, and the arrow stood still over the place for good (three places of 24)
	if P.direct and dist(x, y, P.x, P.y) <= R.HERE and not P.board then
		P.here = (P.here or 0) + (InCombatLockdown and InCombatLockdown() and 0 or math.min(t - (P.hereAt or t), 1))
		P.hereAt = t
		if P.here >= (P.led and R.PATIENT or R.PUZZLED) and (P.moved or 0) < (P.led and 1 or 2) and not E.busy() then
			P.here = 0
			local was = P.S.level
			if I and not P.settled and I.vain(nil, was) then P.known, P.stay = "work", { x, y, t + R.SHOWN, -1, 0, was - 8192 } return nil end       -- (it can be on another floor, too: that one next)
			-- (a stair away all along, and known to be: now it leads up there. Else you are on the other floor)
			if F.D[a] > R.ON and not P.fine or E.other(F, P.S) then
				P.moved = (P.moved or 0) + 1
				P.fine = true
				if P.led then P.back = { x, y, t + R.SHOWN, was } end
				P.tx, P.direct, P.bar, P.still = nil, false, t + 6, 0
				a, off = standing(P, F, x, y)
				if not a then return nil end
			end
		end
	else
		P.hereAt, P.here = nil, 0
		if dist(x, y, P.x, P.y) > R.HERE * 2 then P.led = true end       -- (you come from somewhere: straight at it counts too)
	end
	-- it led you here, then showed another floor, and you stayed (reading, trading, away from the keys): this floor after all,
	-- and it doesn't ask again (it pointed away for as long as you stood there)
	local b = P.back
	if b then
		if dist(x, y, b[1], b[2]) > 3 then P.back = nil
		elseif t >= b[3] then
			P.back, P.fine, P.moved, P.here = nil, nil, 2, 0
			if P.S.odds and P.S.odds[b[4]] then P.S.level = b[4] E.settled(P.S) end
			P.tx, P.direct, P.bar, P.still = nil, false, 0, 0
			a, off = standing(P, F, x, y)
			if not a then return nil end
		end
	end
	-- the place itself, once it is in plain reach; and it stays that for a moment when a tree comes between
	if a ~= P.pa or F.id ~= P.pf or t - (P.pt or -9) >= R.EVERY or dist(x, y, P.x, P.y) <= R.HERE then
		P.pa, P.pf, P.pt = a, F.id, t
		if P.board then P.direct = false                               -- (waiting at the edge up there, the place in plain sight below)
		elseif t >= (P.bar or 0) and plain(P, F, a, x, y) then P.seen, P.direct = t, true
		elseif P.direct and t - (P.seen or -9) > R.LET then P.direct = false end
	end
	if P.direct then P.tx, P.gx = nil, nil return nil end
	-- the spot in hand
	local d = P.tx and dist(x, y, P.tx, P.ty) or 0
	-- over the edge by a step, onto a square the way doesn't take: the spot in hand still holds (or it would swing back and forth there)
	local was = P.a and (F.id == P.f and P.a or E.find(F, P.ak))                   -- (the same square in a new window)
	local slip = d >= R.REACHED and was and a ~= was and F.D[a] > F.D[was] and E.outside(F, was, x, y) < R.SLIP
	-- slid off along the wall all the same: this corner is taken square by square
	if slip then P.slid = P.ak
	elseif P.slid then
		if F.N[a] ~= 0 and E.key(F, F.N[a]) == P.slid then P.care = P.slid end
		P.slid = nil
	end
	local care = P.care and (E.key(F, a) == P.care or F.N[a] ~= 0 and E.key(F, F.N[a]) == P.care)
	if not care then P.care = nil end
	local wide = t < (P.wide or 0) and P.tx and d >= R.REACHED
	local mid = P.mid and P.tx and a == P.a and F.id == P.f and d > R.MIDDLE          -- (sent to the middle of this square: all the way, then on)
	if not slip and not wide and not mid and (not P.tx or a ~= P.a or F.id ~= P.f or d < R.REACHED or t - P.t >= R.EVERY) then
		P.a, P.ak, P.f, P.t = a, E.key(F, a), F.id, t
		P.wide = nil
		local u, nx, ny, _, middle = E.ahead(F, a, x, y, care and 1 or nil)
		if not nx or middle and P.nomid == P.ak then nx, ny = E.spotOf(F, u) middle = false end
		-- it goes on through a door: in by it, and round the first corner behind it
		local door, past = F.Q and F.N[u] == 0 and F.Q.by[u], nil
		P.key = nil
		if door then
			local up
			nx, ny, past, up = I.through(P, F, door, rx, ry)
			middle = false
			if dist(rx, ry, nx, ny) < R.NEAR then P.rise = up end
		end
		local keep = false
		if care then keep = false
		elseif P.tx and d < R.REACHED and d > R.CLOSE and not off then      -- (not back from it to one before it, for a corner barely touched)
			local ok, _, last = E.clear(F, a, x, y, P.tx, P.ty, true)
			keep = ok and F.D[last] < F.D[u]
		elseif P.tx and d >= R.REACHED then
			local dot = (nx - x) * (P.tx - x) + (ny - y) * (P.ty - y)
			local turned = dot < math.cos(math.rad(R.TURN)) * dist(x, y, nx, ny) * d
			if turned and not off then
				local ok, cost, last = E.clear(F, a, x, y, P.tx, P.ty, true)
				keep = ok and cost + F.D[last] <= F.D[a] + R.SLACK
			end
		end
		if P.tx and not keep and not care and (nx - x) * (P.tx - x) + (ny - y) * (P.ty - y) < 0 then
			-- a turn right about for a spot a few steps off (a winding stair): one of those a second is plenty
			-- (and when it goes on like that, the arrow shows where the stair comes out for a while, and holds still)
			if t - (P.about or -9) < R.CALM and dist(x, y, nx, ny) < R.NEAR and d > R.CLOSE then keep = true
			else
				P.about = t
				if not P.ox or t - P.ot > R.ROUNDS or dist(x, y, P.ox, P.oy) > R.NEAR then P.ox, P.oy, P.ot, P.abouts = x, y, t, 0 end
				P.abouts = P.abouts + 1
				if P.abouts >= 4 and t >= (P.tight or 0) then
					P.ox, P.wide = nil, t + R.HOLD
					u, nx, ny = E.past(F, a, x, y, R.FAR)
					middle = false
				end
			end
		end
		if not keep then
			if middle and P.midq ~= P.ak then P.midq, P.midr, P.lone = P.ak, 0, not E.several(F, a) end      -- (round the trunk and over the edge of the square and back is one try)
			P.tx, P.ty, P.mid, P.led = nx, ny, middle, true
			local yd, lift = E.yards(F, u)
			P.rest = past or yd
			if F.Q and u == a and not (lift or door) and a ~= F.goal and (F.seed[a] or F.past[a]) then E.dead(F.seed[a] or -E.key(F, a)) end
			local lx, ly
			if lift then lx, ly = E.spotOf(F, lift) end
			P.lift = false
			if lift and dist(nx, ny, lx, ly) < 4 then
				local ox, oy = E.across(F, lift)
				P.lift = ox and (dist(ox, oy, lx, ly) > R.PORTAL and "portal" or "lift") or false
			end
			P.by, P.byF = lift, F.id
		end
	end
	local ox, oy, kind = atLift(P, F, x, y)
	if ox then
		if kind == "lift" and not P.board.off then P.rise = P.board.up end
		return ox, oy, P.rest, kind
	end
	if step and not P.key then
		local sx, sy = I.turn(rx, ry, x, y, P.tx, P.ty)
		return sx, sy, P.rest + dist(sx, sy, P.tx, P.ty), dist(x, y, P.tx, P.ty) < R.REACHED and P.lift or false
	end
	return P.tx, P.ty, P.rest, dist(x, y, P.tx, P.ty) < R.REACHED and P.lift or false
end

-- Whom you are after there: a name, or a step of the guide. (Upstairs and downstairs may be one spot of the map.)
local function whom(w)
	if type(w) ~= "table" then return w end
	if w.k == "do" then return w.q and "q" .. w.q end
	return w.text and (w.text:match("^Accept .+ from (.+)$") or w.text:match("^Turn in .+ to (.+)$"))
end

-- The net. The maps of houses, caves and cities are ours, and somewhere one will be wrong: a door that is none, a floor taken for
-- another. Whoever runs the arrow's way over the same ground and gets no nearer (I.vainly) is led to this one place without those
-- maps for a while, the way it was before there were any. Should that come nowhere either, it is with them again.
local function aside(yes)
	if yes == (maps ~= nil) or yes and not NR.inside then return false end
	NR.ground.drop()                                                 -- (all it has in hand was made with them, or without)
	if yes then maps, NR.inside = NR.inside, false else NR.inside, maps = maps, nil end
	return true
end
local function keyOf(P) return ("%d:%.0f:%.0f"):format(P.c, P.ax, P.ay) end
-- A place to lead to, from the beginning: Q = where and for whom, and the tables that stay. The how-manieth try it is.
local function begin(Q, try)
	local P = { c = Q.c, x = Q.ax, y = Q.ay, ax = Q.ax, ay = Q.ay, from = Q.from, who = whom(Q.from), asked = Q.asked, under = Q.under, out = Q.out, at = Q.at, S = Q.S,
		t0 = now(), ran = 0, made = 0, for_ = 0, ex = 0, ey = 0, still = 0, low = huge, try = try, been = {}, vain = 0, least = huge }
	if aside((nets[keyOf(P)] or 0) > now()) then P.S = {} end         -- (where you stand was told by them, too)
	return P
end
local function look(P, x, y)
	local sx, sy, yd, kind = seek(P, x, y)
	local I = maps or NR.inside
	if not (I and I.vainly(P, x, y, sx, sy, yd, kind)) then return sx, sy, yd, kind end
	nets[keyOf(P)] = not maps and now() + R.WITHOUT or nil
	P.S = {}
	lead = begin(P, P.try + 1)
	lead.known = "work"
	NR.ground.to(P.c, P.ax, P.ay, P.under, x, y, lead.S)
	return nil
end

-- The way to tgt = { map, x, y } (map percent) from where you stand, or nil when the arrow should point at the
-- place itself: nothing in between, no way known, another continent, in the air, or the way still being worked
-- out (R.holding() then says the dart keeps its heading a moment). `under` = the place is known to lie inside.
-- -> { map, x, y (the place), via = true, road = true, live = true, rest = yards past the spot led to }: one table
-- for as long as the way lasts; R.steer gives the spot itself on every look.
-- With nil comes why: "here" (nothing in between: straight at it), "work" (still being worked out), or nothing at
-- all (the ground can't say: another source may).
function R.lead(tgt, under, who)
	local E, T = NR.ground, NR.travel
	told = false
	if not (E and tgt and tgt[1] and tgt[2] and T and T.where) then return nil end
	local map, mx, my = T.where()
	if not map then return nil end
	local pc, px, py = T.world(map, mx, my)
	local tc, tx, ty = T.world(tgt[1], tgt[2], tgt[3])
	if not (pc and tc and pc == tc) or not E.has(tc) then return nil end
	if UnitOnTaxi and UnitOnTaxi("player") then return nil end
	local P, other = lead, false
	if P and P.from ~= who and P.c == tc and dist(P.ax, P.ay, tx, ty) < 0.6 then      -- (the same spot: for somebody else, who stands elsewhere?)
		local x, y, w = P.x, P.y, P.who
		P.from, P.who = who, whom(who)
		if w ~= P.who and P.placed then
			NR.inside.place(P)
			other = P.x ~= x or P.y ~= y
			if other then NR.ground.stop() end
		end
	end
	if not (P and P.c == tc and dist(P.ax, P.ay, tx, ty) < 0.6 and P.asked == (under and true or false)) or other then
		if T.apart and T.apart({ map, mx, my }, tgt) then R.reset() return nil end
		P = begin({ c = tc, ax = tx, ay = ty, from = who, asked = under and true or false, S = P and P.c == tc and P.S or {},
			-- (in a city under a mountain the nearer floor is meant: nobody asks for the snow on top)
			under = DEEP[tgt[1]] and "any" or under and true or NR.ways and NR.ways.under and NR.ways.under(tc, tx, ty) or false,
			out = { tgt[1], tgt[2], tgt[3], via = true, road = true, live = true, rest = 0 },
			at = { tgt[1], tgt[2], tgt[3], live = true, spot = true } }, 1)              -- (the place itself, where it isn't quite where the map says)
		lead = P
		if not watch and C_Timer and C_Timer.After then watch = true C_Timer.After(R.IDLE, idle) end
	end
	news, used, told = false, now(), true
	local x, _, yd = look(P, px, py)
	P = lead                                                         -- (the net may just have begun it anew)
	P.now = nil
	if not x then
		if P.known ~= "ready" or P.lost then return nil, R.holding() and "work" or nil end
		if dist(P.gx or P.x, P.gx and P.gy or P.y, P.ax, P.ay) < 0.7 then return nil, "here" end
		P.now = P.at
		P.at.name = type(who) == "string" and who or tgt.name           -- (the arrow asks with this one next: still for the same one there)
		return P.at
	end
	P.out.rest = yd
	return P.out
end

-- The spot to point at now, for the lead in hand: world x, y, yards past it, "lift" or "portal" at one. nil: the arrow asks anew.
function R.steer(c, x, y)
	local P = lead
	if not (P and P.c == c) then return nil end
	used = now()
	local sx, sy, yd, lift = look(P, x, y)
	if not sx then
		if P.now and P.direct and P.known == "ready" and not P.lost then return P.gx or P.x, P.gx and P.gy or P.y, 0, false end
		news = true
		return nil
	end
	if P.now then news = true end                                    -- (it was right before you, and is not any more)
	P.out.rest = yd
	return sx, sy, yd, lift
end

-- How steeply the way in hand climbs just ahead (yards up a yard, less than nothing: it drops); nil when there is no telling.
function R.rise() return told and lead and lead.known == "ready" and not lead.lost and lead.rise or nil end

-- How many yards under the surface the place in hand lies, or nil: it doesn't, that is not known, there is no way in hand, or
-- you are dead. Looked up once a place (Dive.lua, NR.dives), and once more when that file only comes afterwards.
function R.dive()
	local P, ask = lead, NR.dives
	if not (told and P and ask) or UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") then return nil end
	if P.sea ~= ask then P.sea, P.deep = ask, ask(P.c, P.ax, P.ay) or false end
	return P.deep or nil
end

-- From the arrow's every check: true when the answer has just changed kind (the way is ready, or has let go), so the
-- arrow asks again at once instead of at its next once-a-second look.
function R.tick()
	if news then news = false return true end
	-- the place itself is pointed at: still look now and then whether something has come between
	local P = lead
	if P and not (UnitOnTaxi and UnitOnTaxi("player")) then      -- (up there nothing is looked at, and a long flight gives the room back)
		used = now()
		-- (the arrow didn't ask for a while, say a book lies open over it: you are followed all the same)
		if NR.inside and P.known == "ready" and used - NR.inside.when() > 0.25 then
			local T = NR.travel
			local map, mx, my = T.where()
			if map then
				local c, x, y = T.world(map, mx, my)
				if c == P.c then NR.inside.track(c, x, y, P.S) end
			end
		end
	end
	if P and P.direct and P.known == "ready" and now() - (P.pt or 0) >= R.EVERY then
		local T = NR.travel
		local map, mx, my = T.where()
		if map then
			local c, x, y = T.world(map, mx, my)
			if c == P.c then look(P, x, y) return not P.direct end
		end
	end
	return false
end

-- Something came of being here (the person talks to you, the quest's count goes up): this is the right floor.
-- `q` = the quest it was about: only the step's own says anything (somebody else may well talk to you upstairs).
function R.arrived(q)
	local P, T = lead, NR.travel
	if not (P and P.known == "ready" and P.direct) then return end
	local step = NR.guide and NR.guide.current and NR.guide.current()
	if not (q and step and step.q == q) then return end
	local map, mx, my = T.where()
	if not map then return end
	local c, x, y = T.world(map, mx, my)
	if c == P.c and dist(x, y, P.gx or P.x, P.gx and P.gy or P.y) <= R.HERE * 2 then
		NR.ground.settled(P.S)
		if NR.inside then NR.inside.settled() end
		P.here, P.settled = 0, true
	end
end

local function talk() if lead and GetQuestID then R.arrived(GetQuestID()) end end
for _, e in ipairs({ "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE" }) do NR.on(e, talk) end
NR.on("QUEST_WATCH_UPDATE", function(q)      -- the quest, or on some clients its row in the log (Herald.lua)
	if not (lead and type(q) == "number") then return end
	R.arrived(q)
	R.arrived(C_QuestLog and C_QuestLog.GetQuestIDForLogIndex and C_QuestLog.GetQuestIDForLogIndex(q))
end)
NR.on("PLAYER_LOGOUT", function() if NakisRoadChar then NakisRoadChar.floor = lead and (NR.inside and NR.inside.keep() or NR.ground.keep(lead.c, lead.S)) or nil end end)

function R.peek() return lead end        -- the lead in hand (for the tests)
function R.planning() local W = NR.ground and NR.ground.walk() return W ~= nil and W.state == "work" end
-- The way to a new place is being worked out, and not for long yet: the dart keeps its old heading, so it turns
-- once, to the way, and not twice (to the straight line first).
function R.holding() return lead ~= nil and lead.known == "work" and R.planning() and now() - lead.t0 < R.WAIT end
-- Can the ground say how to get to the place in hand from here? (Then no other way in is needed.)
function R.sure() return lead ~= nil and lead.known == "ready" and not lead.lost end
function R.reset() lead, news = nil, false if NR.ground then NR.ground.stop() aside(false) end end
function R.forget() R.reset() if NR.ground then NR.ground.drop() end end
