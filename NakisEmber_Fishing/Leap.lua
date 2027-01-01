-- What you caught comes up out of the bobber's water. A fish leaps, turns over and dives into the place where its
-- picture will be. A chest or a crate heaves up slowly and runs with water. Everything else only plops out.
-- It goes by what the thing is, and never says where it came from. From its picture on it is as it always was (Ring.lua).
local NR = _G.EmbertraceFishingHost
if not NR or not NR.kit then return end
local J = NR.fishing.j
local W, O = J.know, J.otter
local L = {}
J.leap = L

L.TAKES = { fish = 0.72, chest = 1.1, crate = 1.1, plop = 0.42 }      -- seconds until its picture stands there
L.MELT = 0.07                          -- and so long after that the last of the thing itself is gone
L.OVER = 116                           -- how high over the bobber that is (R.OVER)
local MELTS, PULL = 0.18, 210          -- how long the one gives way to the other; how fast a drop falls back
local BENDS, HEAVY = 54, { chest = 61, crate = 62 }      -- its pictures on the otter's sheet: seven of the fish, bent this way and that
local function bit(t, x, y, x2, y2) t:SetTexCoord((896 + x) / 1024, (896 + x2) / 1024, (896 + y) / 1024, (896 + y2) / 1024) end      -- a corner of its last picture: the water
local sin, cos, floor, max, min, pi, rnd = math.sin, math.cos, math.floor, math.max, math.min, math.pi, math.random
local function sm(p) if p <= 0 then return 0 elseif p >= 1 then return 1 end return p * p * (3 - 2 * p) end

-- What a thing is, for its way up. (Lobsters, squids and two gadgets stand among the fish, a mudskunk among the odd things)
local SWIMS = { fish = true, record = true, contest = true, quest = true }
local OTHER = { [19975] = "fish", [6717] = "plop", [6718] = "plop" }
function L.kind(id)
	local e = W.fish(id)
	if not e then return "plop" end
	if OTHER[id] then return OTHER[id] end
	local n = e.name or ""
	if SWIMS[e.kind] then return (n:find("Lobster") or n:find("Squid")) and "plop" or "fish" end
	if e.kind == "full" then return n:find("^Bloated") and "fish" or "plop" end
	if e.kind == "wreck" then return n:find("Crate") and "crate" or (n:find("Chest") or n:find("Trunk")) and "chest" or "plop" end
	return "plop"
end

local TOP, RISES = 0.66, 32             -- the top of the leap: that far through it, and so high over its picture's place
-- where it is t seconds after it left the water: -> to the side, up, how big, turned by (degrees)
local function fish(t)
	local p = t / L.TAKES.fish
	local y
	if p < TOP then local q = 1 - p / TOP y = -14 + (L.OVER + RISES + 14) * (1 - q * q) else local q = (p - TOP) / (1 - TOP) y = L.OVER + RISES * (1 - q * q) end
	return 24 * sin(pi * p) * (1 - 0.1 * p), y, (0.5 + 0.5 * sm(p / 0.35)) * 0.94 * (1 - 0.34 * sm((p - 0.72) / 0.28)), -90 - 212 * sm((p - 0.04) / 0.88)
end
local function heavy(t)
	local p = max(0, (t - 0.12) / 0.98)
	local r = p / 0.78
	return 0, r < 1 and -14 + (L.OVER + 20) * sm(r) or L.OVER + 6 - 6 * sm((p - 0.78) / 0.22),
		0.72 + 0.28 * sm(p / 0.6), 8 * sin(max(0, t - 0.12) * 9) * max(0, 1 - p) ^ 0.8
end

-- ---------------------------------------------------------------- the splash: one for a catch, however much is in it
local wet = { on = false, at = 0, from = 0, big = 1, crown = false, rings = {}, drops = {} }
L.wet = wet
local hub
local function drop(n, born, x, y, vx, vy, r)
	local d = wet.drops[n]
	if not d then return end
	d.born, d.x, d.y, d.vx, d.vy, d.r, d.a = born, x, y, vx, vy, r, 0.5 + 0.35 * rnd()
end
function L.splash(kind)
	local big = HEAVY[kind]
	wet.on, wet.at, wet.from, wet.big = true, 0, big and 0.06 or 0, big and 1.1 or kind == "fish" and 1 or 0.62
	for _, d in ipairs(wet.drops) do d.born = false end
	local up, wide = kind == "plop" and 96 or 165, big and 66 or kind == "fish" and 58 or 30
	local many = big and 7 or kind == "fish" and 6 or 3
	for i = 1, many do
		local a = (i % 2 * 2 - 1) * (0.15 + 0.85 * rnd())
		drop(i, wet.from + 0.11 * rnd(), a * 20, -6, a * wide, up * (0.45 + 0.55 * rnd()) * (1 - 0.35 * math.abs(a)), 0.9 + 1.7 * rnd())
	end
	if kind == "fish" then                 -- flung off its tail as it turns over
		for i = 0, 3 do
			local t = 0.14 + i * 0.08
			local x, y, s, turn = fish(t)
			turn = turn / 180 * pi
			drop(many + 1 + i, t, x + 20 * s * cos(turn), y + 20 * s * sin(turn), 92 * rnd() - 46, 10 + 60 * rnd(), 0.9 + 1.2 * rnd())
		end
	elseif big then                        -- it runs with water all the way up
		for i = 0, 6 do
			local t = 0.36 + i * 0.06
			local x, y, s = heavy(t)
			drop(many + 1 + i, t, x + 40 * rnd() - 20, y - 15 * s, 12 * rnd() - 6, -18 * rnd(), 0.9 + 1.5 * rnd())
		end
	end
	wet.frame:Show()
end
local function dry()
	wet.on = false
	if wet.frame then wet.frame:Hide() end
end
-- Ring.lua's clock -> true: there is water in the air
function L.step(dt)
	if not wet.on then return false end
	local t, big = wet.at + dt, wet.big
	wet.at = t
	for i, r in ipairs(wet.rings) do
		local p = (t - wet.from - (i - 1) * 0.13) / 0.7
		if p > 0 and p < 1 then
			local w = (14 + 24 * p) * big * 2 / 0.83
			r:SetSize(w, w * 0.34)
			r:SetAlpha(0.58 * (1 - p) ^ 1.3)
		else r:SetAlpha(0) end
	end
	local c, p = wet.crown, (t - wet.from) / 0.4
	if p > 0 and p < 1 then
		local h = p < 0.26 and sm(p / 0.26) or (1 - sm((p - 0.26) / 0.74)) ^ 1.3      -- (up at once, and it falls in on itself)
		local w = (34 + 22 * p) * big * 0.74
		c:SetSize(w, max(2, (8 + 36 * h) * big * 0.74))
		c:SetPoint("BOTTOM", hub, "CENTER", 0, -9 - w * 0.14)
		c:SetAlpha(0.72 * (1 - sm((p - 0.45) / 0.55)))
	else c:SetAlpha(0) end
	local busy = t < wet.from + 0.85
	for _, d in ipairs(wet.drops) do
		local s = d.born and t - d.born or -1
		local a = s > 0 and d.a * (1 - sm((s - 0.16) / 0.3)) or 0
		if a > 0 then
			local v = math.abs(d.vy - 2 * PULL * s)
			d.t:SetSize(d.r * 2.2, d.r * 2.2 * (1.15 + min(0.9, v / 200)))
			d.t:SetPoint("CENTER", hub, "CENTER", d.x + d.vx * s, d.y + d.vy * s - PULL * s * s)
		end
		d.t:SetAlpha(a)
		if d.born and s < 0.46 then busy = true end
	end
	if not busy then dry() end
	return busy
end

-- ---------------------------------------------------------------- one thing on its way up
-- f: one of the ring's flies (Ring.lua): f.plate is its picture, f.what what it is, f.up how long it takes, f.dx how far to the side
function L.make(f, ring)
	local o = CreateFrame("Frame", nil, ring)
	o:SetSize(2, 2)
	o:SetFrameLevel(f:GetFrameLevel() + 3)      -- (over its picture: it melts away on top of it)
	o:Hide()
	o.t = O.sheet(o, "otterup", "ARTWORK", 1)
	o.t:SetPoint("CENTER")
	o.runs = {}                          -- the water that runs off a heavy thing
	for i = 1, 3 do
		o.runs[i] = O.sheet(o, "otterup", "ARTWORK", 0)
		bit(o.runs[i], 104, 72, 120, 120)
	end
	f.thing = o
end
-- the first few things of a catch: -> how long the slowest takes, and what makes the splash
function L.longest(items, many)
	local t, what = 0, "plop"
	for i = 1, min(many, #items) do
		local k = L.kind(items[i][1])
		if L.TAKES[k] > t then t, what = L.TAKES[k], k end
	end
	return t, what
end
local RUN = { -15, 1, -1, 1.3, 13, 0.85 }
function L.rise(f, t)
	local o, what, up = f.thing, f.what, f.up
	local z = (t - up + MELTS - L.MELT) / MELTS      -- 0 the thing itself, 1 its picture
	if what == "plop" then                 -- nothing of its own: its picture hops out and settles
		local p, y = t / up, nil
		if p >= 1 then return end
		if p < 0.8 then local q = 1 - p / 0.8 y = -10 + (L.OVER + 18) * (1 - q * q) else y = L.OVER + 8 - 8 * sm((p - 0.8) / 0.2) end
		f:SetPoint("CENTER", hub, "CENTER", f.dx * sm(p), y)
		f.plate:SetScale(0.6 + 0.4 * sm(p * 2))
		f:SetAlpha(min(1, p * 5))
		f:Show()
		return
	end
	if t < up then                         -- its picture, waiting where the thing will come to rest
		f:SetShown(z > 0)
		f:SetPoint("CENTER", hub, "CENTER", f.dx, L.OVER)
		f.plate:SetScale(0.8 + 0.2 * sm(z * 1.5))
		f:SetAlpha(sm(z * 1.5))
	end
	if z >= 1 then return o:Hide() end
	local big = HEAVY[what]
	local x, y, s, turn = (big and heavy or fish)(min(t, up))
	local seen = (big and sm((t - 0.12) / 0.12) or min(1, t / 0.06)) * (1 - sm(z * 1.15 - 0.15))
	local cell, side = big or BENDS + floor((sin(t * 26) * (1 - t / up * 0.3) + 1) * 3 + 0.5), (big and 62 or 66) * s * (1 - 0.3 * sm(z))
	o:SetPoint("CENTER", hub, "CENTER", x * (1 - sm(z)) + f.dx * sm(t / up), y)
	if o.cell ~= cell then o.cell = cell O.page(o.t, cell) end
	o.t:SetSize(side, side)
	o.t:SetRotation(turn / 180 * pi)
	o.t:SetAlpha(seen)
	for i, r in ipairs(o.runs) do
		local sp = RUN[i * 2]
		local long = big and t > 0.3 and (5 + 9 * math.abs(sin(t * 7 * sp + i - 1))) * sm((t - 0.3) / 0.1) * (1 - sm((t - up + 0.2) / 0.14)) or 0
		if long > 0.5 then
			r:SetSize(1.8, long)
			r:SetPoint("TOP", o, "CENTER", RUN[i * 2 - 1] * s, -14 * s)
			r:SetAlpha(0.7)
		else r:SetAlpha(0) end
	end
	o:Show()
end
function L.settle(f)                       -- up, or called off: only its picture is left, as big as it is
	f.thing:Hide()
	f.plate:SetScale(1)
end
function L.land() dry() end

function L.ready(ring, at)                 -- made with the ring
	hub = at
	local w = CreateFrame("Frame", nil, ring)
	wet.frame = w
	w:SetSize(2, 2)
	w:SetPoint("CENTER", hub)
	w:SetFrameLevel(ring:GetFrameLevel() + 20)      -- (in front of what comes up: it comes out of it)
	w:Hide()
	for i = 1, 2 do
		local r = J.art(w, "coinlit", "BACKGROUND")
		r:SetPoint("CENTER", hub, "CENTER", 0, -9)
		r:SetVertexColor(0.78, 0.94, 0.96, 1)
		wet.rings[i] = r
	end
	wet.crown = O.sheet(w, "otterup", "ARTWORK")
	bit(wet.crown, 0, 0, 80, 67)
	for i = 1, 14 do
		local t = O.sheet(w, "otterup", "OVERLAY")
		bit(t, 64, 96, 96, 128)
		wet.drops[i] = { t = t, born = false, x = 0, y = 0, vx = 0, vy = 0, r = 1, a = 1 }
	end
end
