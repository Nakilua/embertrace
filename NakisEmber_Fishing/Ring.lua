-- The ring: the game's own fishing hook on your screen in a thin brass halo, and seven small coins that fan out from behind it when the
-- mouse comes near or your line goes out. The bobber is the fishing button itself (Key.lua): one press, one deed.
-- While your line is out it rides the water, and the halo is lit and empties as the line's time runs.
-- What the game draws by itself (the swipe, the bead, the bobbing, the ripples) costs us nothing. Our own code moves
-- things only for the blink of an eye it takes to fan out or to carry a catch over, and then takes itself off again.
-- Three of the buttons are secure: in a fight nobody may move, show or hide those, nor what they hang on. So all of it
-- hangs on one secure frame the game itself hides in a fight, what you see moving is never the button (only its
-- picture), and whatever a fight kept us from doing is done when it is over.
local NR = _G.EmbertraceFishingHost
if not NR or not NR.kit then return end
local K, F = NR.kit, NR.fishing
local J = F.j
local W, Y = J.know, J.key
local R = { frame = false }
J.ring = R

R.WIDE, R.TALL, R.HUB = 190, 174, 96      -- the frame, and how far under its head the bobber's middle lies
R.HALO, R.DISC, R.BOB = 41, 33, 50        -- the halo's and the coin's radius, the bobber's picture
R.FAR, R.STEP, R.COIN = 72, 35, 42        -- the coins: how far out, degrees from one to the next, their picture
R.OVER = 116                              -- a catch rises clear over the coins
R.LAG, R.DUR = 0.02, 0.12                 -- the fan: one coin after the other, and how long each one takes
R.REST = 3                                -- seconds it stays open when the mouse and the line are gone
R.LEARN = 5                               -- the words under it show by themselves for the first few casts
R.NEAR = 40                               -- yards: a school this close is the one you stand at
local WARM, COOL = { 1, 0.80, 0.44 }, { 0.62, 0.86, 0.86 }

local ring, hub, zone, rim, mover         -- the secure frame, its middle, the ground near it, its rim, the clock
local art = {}                            -- the pictures round the bobber
local coins, flies = {}, {}
local fan = { at = 0, out = false }       -- how far the coins are out, in seconds of the way
local over = { bob = false, rim = false }
local dragging = false
local atan2 = math.atan2 or math.atan
local function fighting() return InCombatLockdown and InCombatLockdown() and true or false end
local function clock() return GetTime and GetTime() or 0 end

local function whole(v)                   -- on a whole pixel of the screen
	local p = K.px(ring)
	return math.floor(v / p + 0.5) * p
end
local function even(v) return whole(v / 2) * 2 end      -- a size whose half is whole too: both its edges fall on one

-- ---------------------------------------------------------------- where the compass points
local WINDS = { [0] = "north", "north east", "east", "south east", "south", "south west", "west", "north west" }
local goal = { kind = false, map = false, x = false, y = false, name = false, yards = false, wind = false, n = 0 }
local function put(kind, map, x, y, name, dx, dy, n)
	goal.kind, goal.map, goal.x, goal.y, goal.name, goal.n = kind, map, x, y, name, n or 0
	goal.yards = math.floor(math.sqrt(dx * dx + dy * dy) / 5 + 0.5) * 5
	goal.wind = WINDS[math.floor(math.deg(atan2(dx, -dy)) / 45 + 0.5) % 8]
end
-- the nearest school or wreck we know of but the one you stand at, else where you caught most, else the nearest water
local function aim()
	goal.kind = false
	local T = NR.travel
	local map, x, y
	if T and T.where then map, x, y = T.where() end
	local z = map and W.zone(map)
	if not (x and z and z.w) then return goal end
	local w, h, best = z.w / 100, z.h / 100, nil
	for _, p in ipairs(W.pools(map)) do
		for _, s in ipairs(p.spots) do
			local dx, dy = (s.x - x) * w, (s.y - y) * h
			local d = dx * dx + dy * dy
			if d > R.NEAR * R.NEAR and (not best or d < best) then
				best = d
				put(p.kind == "wreck" and "wreck" or "school", map, s.x, s.y, p.name, dx, dy)
			end
		end
	end
	if best then return goal end
	for _, s in ipairs(F.spots(map)) do
		if s.n > (best or 0) then best = s.n put("yours", map, s.x, s.y, "Your best spot here", (s.x - x) * w, (s.y - y) * h, s.n) end
	end
	if best then return goal end
	for _, s in ipairs(W.waters(map)) do
		local sx, sy = s.sx or s.x, s.sy or s.y
		local dx, dy = (sx - x) * w, (sy - y) * h
		if not best or dx * dx + dy * dy < best then best = dx * dx + dy * dy put("water", map, sx, sy, s.name, dx, dy) end
	end
	return goal
end
R.aim = aim
local function leading() return goal.kind and J.leading(goal.map, goal.x, goal.y) or false end

-- ---------------------------------------------------------------- the seven
-- lit(): the thing is on, its rim glows. dim(): there is nothing for it to do. tip(b): what it will do now
local have = { rod = false, pole = false, lure = false, lured = false, till = 0 }      -- your tackle, as the key sees it
local function lureOf(id)
	for _, e in ipairs(id and W.lures() or {}) do if e.id == id then return e end end
end
local ABOUT = {
	school = "Schools come and go. It may not be up just now.", wreck = "Wrecks come and go. It may not be up just now.",
	water = "The nearest water I know of.",
}
local COIN = {
	{ key = "gear", secure = "swap", lit = function() return have.rod end, dim = function() return not (have.rod or have.pole) end,
		tip = function(b) b.plain(Y.swapSay()) end },
	{ key = "lure", secure = "lureButton", lit = function() return have.lured end, dim = function() return not (have.lured or have.lure) end,
		tip = function(b)
			local on, best = Y.lure(), Y.bestLure()
			if on then
				b.title(("Your lure lasts %s more"):format(J.count(math.max(1, math.ceil(on.left / 60)), "minute")))
				b.line(("%s. It adds %d to your fishing."):format(W.name(on.id) or "A lure", on.bonus), "quiet")
				if best then b.line(("Put a fresh %s on"):format(W.name(best) or "lure"), "hint") end
			elseif best then
				local e = lureOf(best)
				b.title(("Put a %s on your pole"):format(W.name(best) or "lure"))
				if e and e.bonus then b.line(("It adds %d to your fishing for %s."):format(e.bonus, J.count(e.mins or 10, "minute")), "quiet") end
			else b.plain("No lures in your bags") end
		end },
	{ key = "sound", lit = function() return NR.opt("fishSplash") end,
		press = function() NR.setOpt("fishSplash", not NR.opt("fishSplash")) J.sound("tick") end,
		tip = function(b)
			local on = NR.opt("fishSplash")
			b.title(on and "The splash is loud" or "The splash is as you set it")
			b.line(on and "While your line is out the music goes quiet. Your own sound comes back after." or "It can be loud while your line is out, with the music quiet.", "quiet")
			b.line(on and "Leave my sound alone" or "Make the splash loud", "hint")
		end },
	{ key = "journal", lit = function() return J.book.isOpen() end, press = function() J.book.toggle() end,
		tip = function(b) b.plain(J.book.isOpen() and "Close your fishing journal" or "Open your fishing journal") end },
	{ key = "slip", lit = function() return NR.opt("fishSlip") end, press = function() F.slip(not NR.opt("fishSlip")) end,
		tip = function(b) b.plain(NR.opt("fishSlip") and "Put the little journal away" or "Show the little journal") end },
	{ key = "note", press = function() if NR.fishing.loadPages() and J.note then J.note.write() else J.book.open("notes") end end,
		tip = function(b) b.plain("Write a note about this spot") end },
	{ key = "compass", lit = leading,
		press = function() if not leading() then aim() end if goal.kind then J.lead(goal.map, goal.x, goal.y, goal.name) end end,
		tip = function(b)
			local on = leading()
			if not on then aim() end
			if not goal.kind then return b.plain("I don't know a good place near here yet.") end
			b.title(goal.name)
			if not on then b.line(("%d yards to the %s"):format(goal.yards, goal.wind)) end
			b.line(goal.kind == "yours" and ("You caught something here %s."):format(goal.n == 1 and "once" or goal.n .. " times") or ABOUT[goal.kind], "quiet")
			b.line(on and "Stop leading" or "Take me there", "hint")
		end },
}
R.COINS = COIN

local function paint(c)
	local on, dim = c.lit and c.lit() and true or false, c.dim and c.dim() or false
	local seen = on or c.hot
	c.glow:SetShown(seen and not (c.time and on and not c.hot))
	c.glow:SetVertexColor(WARM[1], WARM[2], WARM[3], on and (c.hot and 1 or 0.7) or 0.4)
	c.i:SetDesaturated(dim)
	c.i:SetVertexColor(1, 1, 1, dim and 0.45 or seen and 1 or 0.9)
end
-- what the key knows of your rod and lure. A lure's rim empties like the halo does, as its minutes run
local function look()
	local g, l = Y.gear(), Y.lure()
	have.rod, have.pole, have.lure = g.on, g.missing == 0, Y.bestLure() or false
	local id, till = l and l.id or false, l and clock() + l.left or 0
	if have.lured == id and math.abs(till - have.till) < 3 then return end
	have.lured, have.till = id, till
	local t = R.lure.time
	if l then
		local e = lureOf(id)
		local long = math.max(l.left, (e and e.mins or 10) * 60)
		t:SetCooldown(till - long, long)
	end
	t:SetShown(l and true or false)
end
local function dress()
	look()
	for _, c in ipairs(coins) do paint(c) end
end

-- ---------------------------------------------------------------- what our own code moves: the fan, and a catch
local TOTAL = (#COIN - 1) * R.LAG + R.DUR
R.TOTAL = TOTAL
local function ease(p) p = p - 1 return 1 + 2.1 * p * p * p + 1.1 * p * p end      -- a hair too far, and back
local function pose()
	for i, c in ipairs(coins) do
		local p = math.max(0, math.min(1, (fan.at - (i - 1) * R.LAG) / R.DUR))
		c.face:SetShown(p > 0)
		if p > 0 then
			local e, s = p < 1 and ease(p) or 1, 0.5 + 0.5 * p
			c.face:SetScale(s)
			c.face:SetPoint("CENTER", hub, "CENTER", c.x * e / s, c.y * e / s)
			c.face:SetAlpha(math.min(1, p * 1.8))
		end
	end
	art.halo:SetAlpha(0.55 + 0.45 * math.min(1, fan.at / TOTAL))
end
-- the buttons lie still where the coins come to rest: they are only there or not, and never touched in a fight
-- (R.apply sets them right after it)
local function hits(on)
	if fighting() then return end
	for _, c in ipairs(coins) do c.hit:SetShown(on) end
end
local function middle(r)                  -- a region's middle, as seen from the bobber's
	local x, y = r:GetCenter()
	local hx, hy = hub:GetCenter()
	if type(x) ~= "number" or type(hx) ~= "number" then return nil end
	local s = (r:GetEffectiveScale() or 1) / (hub:GetEffectiveScale() or 1)
	return x * s - hx, y * s - hy
end
local STAY, GO, MANY = 0.40, 0.40, 3      -- a catch: up out of the water (Leap.lua), seen, and off into the little journal (S.FLIGHT there)
function R.flight(items) return (J.leap.longest(items, MANY)) + STAY + GO end      -- seconds until it lands there
local function flown(f) f.on = false f:Hide() J.leap.settle(f) end
local function fly(f, dt)
	f.at = f.at + dt
	local t, up = f.at, f.up
	if t < 0 then return true end
	if t < up + J.leap.MELT then
		J.leap.rise(f, t)
		if t < up then return true end
	elseif not f.settled then f.settled = true J.leap.settle(f) end
	t = t - up
	local stay = f.stay                   -- (what comes up quicker than the rest of its catch waits for it)
	if t >= stay + GO then flown(f) return false end
	local x, y, seen = f.dx, f.top, 1
	if t > stay then
		local p = (t - stay) / GO
		local e = p * p * (3 - 2 * p)
		if f.tx then                      -- a small bow, like a thing thrown, and gone as it lands
			x, y = f.dx + (f.tx - f.dx) * e, f.top + (f.ty - f.top) * e + 24 * math.sin(math.pi * p)
			seen = p > 0.8 and (1 - p) / 0.2 or 1
		else y, seen = f.top + 10 * e, 1 - e end
	end
	f:Show()
	f:SetPoint("CENTER", hub, "CENTER", x, y)
	f:SetAlpha(seen)
	local turn = math.max(0, math.min(1, (t - stay + STAY * 0.5) / 0.14))      -- the thing gives way to its number
	f.plate:SetAlpha(1 - turn)
	f.n:SetAlpha(turn)
	f.shade:SetAlpha(0.55 - 0.3 * turn)      -- (a number needs less of it, and it goes over paper)
	return true
end
local step = NR.timed(function(_, dt)
	dt = dt or 0.016                      -- (a catch keeps real time, however slow the game runs: the little journal writes it down when it lands)
	local busy = false
	local to = fan.out and TOTAL or 0
	if fan.at ~= to then
		local d = math.min(dt, 0.05)
		fan.at = fan.out and math.min(TOTAL, fan.at + d) or math.max(0, fan.at - d)
		pose()
		busy = fan.at ~= to
	end
	for _, f in ipairs(flies) do if f.on then busy = fly(f, dt) or busy end end
	busy = J.leap.step(dt) or busy
	busy = J.otter.step(dt) or busy
	if not busy then mover:SetScript("OnUpdate", nil) end
end, "fishing ring")
local function run() mover:SetScript("OnUpdate", step) end
local function land()                     -- everything where it was going, at once
	fan.at = fan.out and TOTAL or 0
	pose()
	for _, f in ipairs(flies) do flown(f) end
	J.leap.land()
	J.otter.rest()
	mover:SetScript("OnUpdate", nil)
end

-- ---------------------------------------------------------------- the words under it
local function uses() return tonumber(NakisRoadSettings.fishRingUses) or 0 end
local function words()                    -- -> what to say, and the key to show behind it
	if over.rim and not F.line() then return "Drag to move. Right-click to put it away." end
	if not (over.bob or fan.out and uses() < R.LEARN) then return nil end
	local act, key = Y.next(), Y.keyName()
	if act == "reel" then return key and "Reel in" or Y.say(), key end
	if act == "wait" and not over.bob then      -- (a blink between two deeds: what stood there stays)
		if art.cap.on then return art.cap.said, art.cap.k end
		return nil
	end
	if act == "wait" then return Y.say() end
	local say = Y.say()
	if act == "cast" and say ~= "Cast" then return say end      -- (no rod, no room: a key is no help with that)
	if not key and uses() < R.LEARN then return say .. ". For a key, type /ember bind fish F" end
	return say, key
end
-- The words stand under the ring's middle; at the edge of the screen, or beside the little journal, they give way. With
-- no room between those two they go under the little journal.
local function stand()
	local t = art.cap
	if not (t and t.under) then return end
	local dx, low, half = 0, t.under, (rawget(t, "wide") or 0) / 2 + 6
	local x, y = hub:GetCenter()
	local w = UIParent:GetWidth()
	if type(x) == "number" and type(w) == "number" and w > 0 then
		local lo, hi = half, w - half
		local leaf = J.slip and J.slip.frame
		local mid = leaf and leaf:IsShown() and leaf:GetCenter()
		if mid and leaf:GetBottom() and leaf:GetBottom() < y - t.under + 12 then
			if mid > x then hi = math.min(hi, leaf:GetLeft() - half) else lo = math.max(lo, leaf:GetRight() + half) end
		end
		if lo > hi then lo, hi, low = half, w - half, math.max(low, math.min(y - 12, y - leaf:GetBottom() + 14)) end
		dx = math.max(lo, math.min(hi, x)) - x
	end
	dx = whole(dx)
	local dy = -whole(low)
	if dx == rawget(t, "dx") and dy == rawget(t, "dy") then return end
	t.dx, t.dy = dx, dy
	t:SetPoint("CENTER", hub, "CENTER", dx, dy)
end
function R.words() if ring then stand() end end
local function caption()
	local t = art.cap
	local say, key = words()
	key = key or false
	if say and (t.said ~= say or t.k ~= key) then
		t.said, t.k = say, key
		t.t:SetText(say)
		t.key:SetText(key or "")
		t.tag:SetShown(key and true or false)
		local all = math.ceil(t.t:GetStringWidth() or 0)
		if key then
			local w = even(math.max(18, math.ceil(t.key:GetStringWidth() or 0) + 11))
			t.tag:SetWidth(w)
			all = all + 7 + w
		end
		t.t:SetPoint("LEFT", t, "CENTER", whole(-all / 2), 0)
		t.wide = all
		stand()
		t.shade:SetSize(all * 1.4 + 56, 54)      -- (far wider than the words, so that it has not thinned out under the last of them)
	end
	local on = say and true or false
	if on == t.on then return end
	t.on = on
	if J.moving() then K.fade(t, t:GetAlpha() or (on and 0 or 1), on and 1 or 0, 0.15) else t:SetAlpha(on and 1 or 0) end
end

-- ---------------------------------------------------------------- open and shut
local due, waiting = 0, false
local function near() return over.bob or over.rim or zone:IsMouseOver() and true or false end
local function spread(on)
	if fan.out == on then return end
	fan.out = on
	hits(on)
	if on then dress() end
	if J.moving() and ring:IsVisible() then run() else land() end
	caption()
end
local function unfold() spread(true) end
-- a few seconds after the last reason to be open it folds: one timer, however often that is asked for
local rest
local function linger(secs)
	due = clock() + (secs or R.REST)
	if waiting then return end
	waiting = true
	C_Timer.After(secs or R.REST, rest)
end
rest = NR.timed(function()
	waiting = false
	local left = due - clock()
	if left > 0.05 then linger(left) elseif not near() and not F.line() then spread(false) end
end, "fishing ring")

-- ---------------------------------------------------------------- the line that is out
local function pulse(c, a)                -- a ring of light runs out from the bobber
	if not J.moving() then return end
	art.pulse:SetVertexColor(c[1], c[2], c[3], a)
	art.pulse:SetAlpha(0)                 -- (one and the same see-through in the game: without this it stays lit when the beat is over)
	K.play(art.beat)
end
local function lineOut()
	local from, till = F.line()
	if not from then return end
	local long = math.max(1, till - from)
	K.fade(art.time, 1, 1, 0)             -- (a fade of the last one still going on is over)
	art.time:SetCooldown(from, long)
	art.time:Show()
	art.wake:Show()
	-- a click meant for the water goes there: the rim lets everything through while the line is out
	if rim.SetMouseClickEnabled then rim:SetMouseClickEnabled(false) end
	if not J.moving() then return end
	art.ride:Stop()
	art.ride:Play()
	for i, t in ipairs(art.ripple) do t.go:Stop() t.go:Play(false, (i - 1) * 1.3) end
	art.turn:SetDuration(long)
	art.bead:Show()
	art.run:Stop()
	art.run:Play(false, math.max(0, clock() - from))
end
local function lineIn()
	art.wake:Hide()
	art.bead:Hide()
	art.run:Stop()
	for _, t in ipairs(art.ripple) do t.go:Stop() end
	if art.ride.Finish then art.ride:Finish() else art.ride:Stop() end      -- (it comes to rest, it does not jump there)
	if rim.SetMouseClickEnabled then rim:SetMouseClickEnabled(true) end
	if not art.time:IsShown() then return end
	if J.moving() and ring:IsVisible() then K.fade(art.time, 1, 0, 0.3, function() if not F.line() then art.time:Hide() end end)
	else art.time:Hide() end
end

local function still()                    -- Calm was chosen, maybe in the middle of something: all of it comes to rest where it was going
	land()
	art.ride:Stop() art.beat:Stop() art.run:Stop()
	art.bead:Hide()
	for _, t in ipairs(art.ripple) do t.go:Stop() end
end

local PLATE = { caught = true }
local function newFly()
	local f = CreateFrame("Frame", nil, ring)
	f:SetSize(36, 36)
	f:SetFrameLevel(ring:GetFrameLevel() + 14)
	f.shade = J.art(f, "shadow", "BACKGROUND")
	f.shade:SetPoint("CENTER", 0, -2)
	f.shade:SetSize(62, 62)
	f.shade:SetAlpha(0.55)
	f.plate = J.plate(f, even(36))
	f.plate:EnableMouse(false)
	f.plate:SetPoint("CENTER")
	f.n = J.text(f, "figBig", "paper", "CENTER")
	K.setFont(f.n, f.n:GetFont() or STANDARD_TEXT_FONT, 24)
	f.n:SetShadowColor(0, 0, 0, 0.9)
	f.n:SetPoint("CENTER")
	f.on, f.at = false, 0
	J.leap.make(f, ring)
	f:Hide()
	flies[#flies + 1] = f
	return f
end
local function caught(items)
	if not (ring:IsVisible() and J.moving()) then return end
	pulse(WARM, 1)
	local many, new = math.min(MANY, #items), false
	local longest, first = J.leap.longest(items, MANY)
	J.leap.splash(first)
	for i = 1, many do
		local f
		for _, o in ipairs(flies) do if not o.on then f = o break end end
		f = f or #flies < 6 and newFly()
		if f then
			local id, n = items[i][1], items[i][2]
			local slip, tx, ty = J.slip and J.slip.landing and J.slip.landing(id), nil, nil
			if slip then tx, ty = middle(slip) end
			f.plate:set(id, PLATE)
			local unseen = F.count(id) <= n
			new = new or unseen
			f.n:SetText((unseen and "+%d new" or "+%d"):format(n))
			f.on, f.at, f.dx, f.top = true, -0.12 * (i - 1), (i - (many + 1) / 2) * 44, R.OVER
			f.what = J.leap.kind(id)
			f.up = J.leap.TAKES[f.what]
			f.settled, f.stay = false, STAY + longest - f.up
			f.plate:SetAlpha(1)
			f.n:SetAlpha(0)
			f.shade:SetAlpha(0.55)
			f.tx, f.ty = tx or false, ty or false
		end
	end
	local heavy = first == "chest" or first == "crate"
	for i = MANY + 1, #items do new = new or F.count(items[i][1]) <= items[i][2] end      -- (what does not fly counts too)
	if new then J.otter.clap(longest, heavy) elseif heavy then J.otter.look() end
	run()
end

-- ---------------------------------------------------------------- made once, when first wanted
local function swipe(parent, size, a)     -- the game's own swipe, drawn with a ring of light instead of a shadow
	local t = CreateFrame("Cooldown", nil, parent)
	t.noCooldownCount = true              -- (addons that write numbers on every swipe leave this one alone)
	t:SetSize(size, size)
	t:SetDrawBling(false) t:SetDrawEdge(false) t:SetDrawSwipe(true) t:SetHideCountdownNumbers(true)
	t:SetSwipeTexture(J.ART .. "coinlit", WARM[1], WARM[2], WARM[3], a)
	t:SetSwipeColor(WARM[1], WARM[2], WARM[3], a)
	t:Hide()
	return t
end
local function makeCoin(i, c)
	coins[i] = c
	local a = math.rad(90 + ((#COIN + 1) / 2 - i) * R.STEP)
	c.x, c.y, c.hot = whole(math.cos(a) * R.FAR), whole(math.sin(a) * R.FAR), false
	-- what you see, and moves
	local f, size = CreateFrame("Frame", nil, ring), even(R.COIN)
	c.face = f
	f:SetSize(size, size)
	f:SetFrameLevel(ring:GetFrameLevel() + 2)
	f:SetPoint("CENTER", hub, "CENTER", c.x, c.y)
	c.bg = J.art(f, "coin", "BACKGROUND")
	c.bg:SetAllPoints()
	c.glow = J.art(f, "coinlit", "BORDER")
	c.glow:SetAllPoints()
	c.i = J.art(f, "ring")                -- its own little painting (64 px cells, 4 x 2, in the order they hang)
	local x, y = (i - 1) % 4 / 4, i > 4 and 0.5 or 0
	c.i:SetTexCoord(x, x + 0.25, y, y + 0.5)
	c.i:SetSize(even(29), even(29))
	c.i:SetPoint("CENTER")
	c.time = false
	if c.key == "lure" then
		R.lure = c
		c.time = swipe(f, size, 0.7)
		c.time:SetPoint("CENTER")
	end
	-- what you click, and lies still. (The key's own buttons are only ever listened to: their clicks are its business)
	local b = c.secure and Y[c.secure] or CreateFrame("Button", nil, ring)
	c.hit = b
	local on = c.secure and b.HookScript or b.SetScript
	b:SetParent(ring)
	b:ClearAllPoints()
	b:SetSize(even(38), even(38))
	b:SetPoint("CENTER", hub, "CENTER", c.x, c.y)
	b:SetFrameLevel(ring:GetFrameLevel() + 10)
	local function box() NR.tips.box(b, c.tip, c.x < -4 and "ANCHOR_LEFT" or "ANCHOR_RIGHT") end
	on(b, "OnEnter", function() c.hot = true paint(c) box() end)
	on(b, "OnLeave", function() c.hot = false c.i:SetPoint("CENTER", 0, 0) paint(c) J.tipEnds(b) linger() end)
	on(b, "OnMouseDown", function() c.i:SetPoint("CENTER", 0, -K.px(ring)) end)
	on(b, "OnMouseUp", function() c.i:SetPoint("CENTER", 0, 0) end)
	if c.press then b:SetScript("OnClick", NR.timed(function() c.press() dress() if c.hot then box() end end)) end
	b:Hide()
end

local function place()
	ring:ClearAllPoints()
	local s = NakisRoadSettings.fishRingAt
	if type(s) == "table" and s[1] then ring:SetPoint(s[1], UIParent, s[2] or s[1], s[3] or 0, s[4] or 0)
	else ring:SetPoint("CENTER", UIParent, "CENTER", 250, -70) end
end
local function drop()                     -- let go of. In a fight the ring is held fast: then R.apply does it after
	if not dragging or fighting() then return end
	dragging = false
	ring:StopMovingOrSizing()
	if ring.SetUserPlaced then ring:SetUserPlaced(false) end      -- our own note places it, not the game's
	local p, _, r, x, y = ring:GetPoint(1)
	NakisRoadSettings.fishRingAt = { p or "CENTER", r or p or "CENTER", whole(x or 0), whole(y or 0) }
	place()
	stand()
end

-- the bobber on dark water in its brass rim, the halo, and the light of a line that is out
local function makeBobber()
	local f = CreateFrame("Frame", nil, ring)
	f:SetFrameLevel(ring:GetFrameLevel() + 6)
	f:SetAllPoints(hub)
	local function round(name, r, of, layer, sub)      -- so big that the circle painted in it (`of` its picture wide) has radius r
		local t, s = J.art(f, name, layer, sub), even(r * 2 / of)
		t:SetSize(s, s)
		t:SetPoint("CENTER")
		return t
	end
	art.disc = round("water", R.DISC, 108 / 128, "BACKGROUND")
	art.halo = round("halo", R.HALO, 236 / 256, "BACKGROUND", 1)
	art.pulse = round("coinlit", R.HALO, 106 / 128, "BORDER")
	art.pulse:SetAlpha(0)
	art.beat = K.anim(art.pulse, function(g)
		local s, a = g:CreateAnimation("Scale"), g:CreateAnimation("Alpha")
		if s.SetScaleFrom then s:SetScaleFrom(0.7, 0.7) s:SetScaleTo(1.24, 1.24) end
		s:SetDuration(0.55) s:SetSmoothing("OUT")
		a:SetFromAlpha(0.9) a:SetToAlpha(0) a:SetDuration(0.55) a:SetSmoothing("IN")
	end)
	-- where it lies in the water: a flat ring, and two more that run out from it
	local function flat(w, a)
		local t = J.art(f, "coinlit", "ARTWORK", -1)
		t:SetSize(even(w), even(w * 0.34))
		t:SetPoint("CENTER", 0, -whole(9))
		t:SetVertexColor(COOL[1], COOL[2], COOL[3], 1)
		t:SetAlpha(a)
		return t
	end
	art.wake = flat(48, 0.55)
	art.wake:Hide()
	art.ripple = {}
	for i = 1, 2 do
		local t = flat(64, 0)
		art.ripple[i] = t
		t.go = K.anim(t, function(g)
			g:SetLooping("REPEAT")
			local s, a, b = g:CreateAnimation("Scale"), g:CreateAnimation("Alpha"), g:CreateAnimation("Alpha")
			if s.SetScaleFrom then s:SetScaleFrom(0.6, 0.6) s:SetScaleTo(1, 1) end
			s:SetDuration(2.6)
			a:SetFromAlpha(0) a:SetToAlpha(0.6) a:SetDuration(0.8)
			b:SetFromAlpha(0.6) b:SetToAlpha(0) b:SetStartDelay(0.8) b:SetDuration(1.8)
		end)
	end
	art.bob = J.hook(f, even(R.BOB), "ARTWORK", 1)
	art.bob:SetPoint("CENTER")
	local function nod(looping, moves)    -- turns and lifts, one after the other: { degrees, up, seconds }
		return K.anim(art.bob, function(g)
			if looping then g:SetLooping("REPEAT") end
			for n, m in ipairs(moves) do
				local r = g:CreateAnimation("Rotation")
				r:SetDegrees(m[1]) r:SetDuration(m[3]) r:SetOrder(n) r:SetSmoothing("IN_OUT")
				if m[2] ~= 0 then
					local t = g:CreateAnimation("Translation")
					t:SetOffset(0, m[2]) t:SetDuration(m[3]) t:SetOrder(n) t:SetSmoothing("IN_OUT")
				end
			end
		end)
	end
	art.ride = nod(true, { { 2.5, 1, 0.8 }, { -5, -2, 1.6 }, { 2.5, 1, 0.8 } })
	art.shake = nod(false, { { 11, 0, 0.08 }, { -20, 0, 0.13 }, { 15, 0, 0.12 }, { -6, 0, 0.12 } })      -- no: that one got away
	-- the time your line has left, and the bead at the end of it
	art.time = swipe(ring, even(R.HALO * 2 / (106 / 128)), 1)
	art.time:SetFrameLevel(ring:GetFrameLevel() + 7)
	art.time:SetPoint("CENTER", hub)
	local top = CreateFrame("Frame", nil, ring)
	top:SetFrameLevel(ring:GetFrameLevel() + 8)
	top:SetAllPoints(hub)
	art.bead = J.art(top, "dot", "OVERLAY")
	art.bead:SetBlendMode("ADD")
	art.bead:SetSize(even(16), even(16))
	art.bead:SetPoint("CENTER", hub, "CENTER", 0, whole(R.HALO))
	art.bead:SetVertexColor(1, 0.95, 0.8, 1)
	art.bead:Hide()
	art.run = K.anim(art.bead, function(g)
		local r = g:CreateAnimation("Rotation")
		r:SetOrigin("CENTER", 0, -whole(R.HALO))
		r:SetDegrees(-360) r:SetDuration(30)
		art.turn = r
	end)
end

local function build()
	ring = CreateFrame("Frame", "EmbertraceFishingRing", UIParent, "SecureFrameTemplate")
	R.frame, R.art, R.fan, R.flies = ring, art, fan, flies
	ring:Hide()
	ring:SetSize(even(R.WIDE), even(R.TALL))
	ring:SetFrameStrata("MEDIUM")
	ring:SetFrameLevel(10)
	ring:SetMovable(true)
	ring:SetClampedToScreen(true)
	place()
	hub = CreateFrame("Frame", nil, ring)
	hub:SetSize(2, 2)
	hub:SetPoint("CENTER", ring, "TOP", 0, -whole(R.HUB))
	mover = CreateFrame("Frame", nil, ring)
	R.mover = mover
	-- near it: feels the mouse and lets every click through to the world
	zone = CreateFrame("Frame", nil, ring, "InsecureMouseMotionPropagatorTemplate")
	R.zone = zone
	zone:SetAllPoints()
	zone:SetFrameLevel(ring:GetFrameLevel() + 1)
	zone:EnableMouse(true)
	if zone.SetMouseClickEnabled then zone:SetMouseClickEnabled(false) end
	zone:SetScript("OnEnter", unfold)
	zone:SetScript("OnLeave", function() linger() end)
	makeBobber()
	J.leap.ready(ring, hub)
	J.otter.make(ring, hub, even, whole)

	-- the rim: take hold of it here
	rim = CreateFrame("Button", nil, ring)
	R.rim = rim
	rim:SetFrameLevel(ring:GetFrameLevel() + 4)
	rim:SetSize(even(R.HALO * 2 + 6), even(R.HALO * 2 + 6))
	rim:SetPoint("CENTER", hub)
	rim:RegisterForDrag("LeftButton")
	rim:RegisterForClicks("RightButtonUp")
	rim:SetScript("OnEnter", function() over.rim = true unfold() caption() end)
	rim:SetScript("OnLeave", function() over.rim = false caption() linger() end)
	rim:SetScript("OnDragStart", function()
		if fighting() then return end
		dragging = true
		ring:StartMoving()
	end)
	rim:SetScript("OnDragStop", drop)
	rim:SetScript("OnClick", NR.timed(function(_, b)
		if b ~= "RightButton" then return end
		F.ring(false)
		NR.say("The fishing ring is put away. /ember ring brings it back.")
	end))

	-- the button itself, laid over the bobber: Key.lua's own, and only listened to
	local b = Y.button()
	b:SetParent(ring)
	b:ClearAllPoints()
	b:SetSize(even(58), even(58))
	b:SetPoint("CENTER", hub, "CENTER", 0, 0)
	b:SetFrameLevel(ring:GetFrameLevel() + 11)
	b:HookScript("OnEnter", function() over.bob = true unfold() caption() end)
	b:HookScript("OnLeave", function() over.bob = false art.bob:SetPoint("CENTER", 0, 0) caption() linger() end)
	b:HookScript("OnMouseDown", function() art.bob:SetPoint("CENTER", 0, -2 * K.px(ring)) end)
	b:HookScript("OnMouseUp", function() art.bob:SetPoint("CENTER", 0, 0) end)
	b:Show()
	for i, c in ipairs(COIN) do makeCoin(i, c) end

	-- the words
	local cap = CreateFrame("Frame", nil, ring)
	art.cap = cap
	cap:SetSize(2, 20)
	cap:SetPoint("CENTER", hub, "CENTER", 0, -whole(R.HALO + 21))      -- (under the otter, when it is there: R.apply)
	cap:SetFrameLevel(ring:GetFrameLevel() + 9)
	cap.on, cap.said, cap.k = false, false, false
	cap.shade = J.art(cap, "shadow", "BACKGROUND")
	cap.shade:SetPoint("CENTER")
	cap.shade:SetAlpha(0.62)
	cap.t = J.text(cap, "body", "paper")
	cap.t:SetShadowColor(0, 0, 0, 0.85)
	cap.t:SetWordWrap(false)
	cap.tag = J.art(cap, "tag", "ARTWORK")
	cap.tag:SetHeight(even(18))
	cap.tag:SetPoint("LEFT", cap.t, "RIGHT", 7, 0)
	cap.key = J.text(cap, "small", "ink", "CENTER", "OVERLAY")
	cap.key:SetPoint("CENTER", cap.tag, "CENTER", 0, -K.px(ring))      -- (the face stands a little high in its line)
	cap:SetAlpha(0)

	ring:SetScript("OnHide", NR.timed(function() over.bob, over.rim = false, false land() NR.tips.hide() end))
	ring:SetScript("OnShow", NR.timed(function() if F.line() then lineOut() end end))
	pose()
end

-- ---------------------------------------------------------------- on, off, and out of a fight
local shown = false
-- The switch was moved, everything was hidden or shown, or a fight is over: all of it is set straight. In a fight
-- nothing is, and its end calls here again.
function R.apply(quiet)
	if fighting() then return end
	local on = NR.opt("fishRing") and not (NR.stowed and NR.stowed()) and true or false
	if not ring then
		if not on then return end
		build()
	end
	drop()
	if on ~= shown then
		shown = on
		if on then
			if RegisterStateDriver then RegisterStateDriver(ring, "visibility", "[combat] hide; show") end
			ring:Show()
			if J.moving() then K.fade(ring, 0, 1, 0.2) else ring:SetAlpha(1) end
			if quiet ~= true then unfold() linger(R.REST + 1) end      -- switched on just now: it shows what it has
		else
			if UnregisterStateDriver then UnregisterStateDriver(ring, "visibility") end
			fan.out = false
			land()
			ring:Hide()
		end
	end
	if not on then return end
	if not J.moving() then still() end
	hits(fan.out)
	local under = J.otter.apply() and J.otter.FEET or R.HALO + 21
	art.cap.under = under
	stand()
	if ring.SetClampRectInsets then ring:SetClampRectInsets(0, 0, 0, -whole(math.max(0, under + 12 - (R.TALL - R.HUB)))) end      -- what hangs out of it stays on the screen too
	dress()
	caption()
end
K.onRefit(function() R.apply(true) end)
function R.side()                         -- where there is more room for the little journal
	local x, w = ring and ring:GetCenter(), UIParent:GetWidth()
	return type(x) == "number" and type(w) == "number" and x < w / 2 and "right" or "left"
end

F.listen(function(what, items)
	if not (ring and shown) or fighting() then return end
	if what == "cast" then
		if uses() < R.LEARN then NakisRoadSettings.fishRingUses = uses() + 1 end
		pulse(COOL, 0.8)
		lineOut()
		if J.otter.look() then run() end
		J.leap.kind(0)                    -- (what we know of the fish is fetched now, not in the middle of the first leap)
		unfold()
	elseif what == "in" then lineIn() linger()
	elseif what == "catch" then caught(items) linger()
	elseif what == "away" and J.moving() then K.play(art.shake) end
	caption()
end)
Y.listen(function()
	if not (ring and shown) or fighting() then return end
	dress()
	caption()
	NR.tips.refresh()
end)
-- the last moment before the lock: what is in your hand is put down, and nothing is left half way
NR.on("PLAYER_REGEN_DISABLED", function()
	if not ring then return end
	drop()
	land()
	NR.tips.hide()
end)
NR.on("PLAYER_REGEN_ENABLED", function()
	if ring and shown then
		if not F.line() then lineIn() if not near() then fan.out = false end end
		land()
	end
	R.apply()
end)
if NR.opt("fishRing") then R.apply(true) end
