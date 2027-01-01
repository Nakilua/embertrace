-- The otter under the bobber. It floats on its back and naps with a little fish in its arms, lifts its head when your
-- line goes out and dozes off again, and claps for a kind of thing you never caught before.
-- Asleep it is a strip of pictures the game plays by itself: that costs us nothing. Only while it is awake does the
-- ring's own clock (Ring.lua) turn its pages, a few seconds at a time. Under Calm it lies still.
local NR = _G.EmbertraceFishingHost
if not NR or not NR.kit then return end
local K = NR.kit
local J = NR.fishing.j
local O = { frame = false }
J.otter = O

O.WIDE, O.UNDER = 88, 74               -- its picture (a square, the otter in the middle), and how far its middle lies under the bobber's
O.FEET = 118                           -- the ring's words go under it, this far down
O.BREATH = 3.6                         -- seconds: one breath, the whole strip
-- the other sheet, 8 pictures wide and 8 high: where each of its movements begins (Leap.lua has the last ten)
local LOOK, HALF, SHUT, CLAP = 0, 20, 21, 22
local HIGH, OPENS, CLAPS = 19, 12, 20  -- its head all the way up is picture 19; so many open its arms, and so many are one clap
local UP, HOLD, DOWN = 0.75, 2.1, 1.3  -- it looks up, stays so, and nods off again
local LIDS = { 0.75, HALF, 0.79, SHUT, 0.87, HALF, 0.93, false, 1.55, HALF, 1.65, SHUT, 1.83, HALF, 1.93, false }      -- it blinks while it looks, the second time a sleepy one: from when on, which picture
local NOD, PEEK = 0.3, 0.4             -- in a hurry: down again, and up for a thing that is heavy
local OPEN, BEAT, LAST, BACK = 0.45, 0.72, 1, 0.55      -- it lets go of its fish, claps twice, once more and slower, and takes it back
local FADE = 0.18                      -- its sleep melts into what it wakes to: it may be anywhere in a breath
local floor, max, min, cos, pi = math.floor, math.max, math.min, math.cos, math.pi

local f                                -- made with the ring
local now = { does = "naps", at = 0, from = 0, wait = 0, peeks = false, up = 0, fade = false }      -- up: how far its head is, 0 to 19
O.now = now
local page = false
function O.page(t, i)                  -- picture i of the second sheet on this texture
	local x, y = i % 8 / 8, floor(i / 8) / 8
	t:SetTexCoord(x, x + 0.125, y, y + 0.125)
end
-- Its two sheets. A gift can bring its own set, drawn picture for picture like ours: it sets NR.otterCoat to the path
-- the two names begin with (".../fj-" for fj-otter and fj-otterup).
function O.sheet(parent, name, layer, sub)
	local t = J.art(parent, name, layer, sub)
	if type(NR.otterCoat) == "string" then t:SetTexture(NR.otterCoat .. name) end
	return t
end
local function show(i)
	if i == page then return end
	page = i
	O.page(f.awake, i)
end
local function strip(on)               -- the game plays its sleep, or we show one picture of the other sheet
	f.live = on
	f.asleep:SetAlpha(on and 1 or 0)
	f.awake:SetAlpha(on and 0 or 1)
end
local function float(up)               -- it rides a little higher on the water
	if up == f.up then return end
	f.up = up
	f.awake:SetPoint("CENTER", 0, up)
end
local function cut()                   -- from here on it is our own pictures
	now.fade = false
	if f.breath then f.breath:Stop() end
	strip(false)
end
-- The two change places a frame after its sleep begins, so the whole sheet never shows (as the coal and the hearth do it)
local function under() if now.does == "naps" and f.breath:IsPlaying() then strip(true) end end
local function calls() return f.breath and J.moving() and f:IsVisible() and true or false end
local function wakes()                 -- the same, but the sleep goes on underneath until it has melted away
	if f.live and calls() then f.live, now.fade = false, 0 elseif not now.fade then cut() end
end
local function sm(p) p = max(0, min(1, p)) return p * p * (3 - 2 * p) end
local function melt(dt)
	if not now.fade then return end
	now.fade = now.fade + dt / FADE
	if now.fade >= 1 then return cut() end
	f.awake:SetAlpha(sm(now.fade / 0.6))                   -- it comes in on top, and only then its sleep goes: never see-through
	f.asleep:SetAlpha(1 - sm((now.fade - 0.6) / 0.4))
end
local function naps()
	now.does, now.at, now.up = "naps", 0, 0
	show(LOOK)
	float(0)
	local on = calls()
	cut()
	if on and K.play(f.breath) then C_Timer.After(0, under) end
	if f.rippling == on then return end
	f.rippling = on
	for i, r in ipairs(f.rings) do
		if r.go then
			if on then r.go:Play(false, (i - 1) * O.BREATH / 2) else r.go:Stop() end
		end
	end
end
local function head(k)                 -- 0 it lies, 1 it looks up at the hook
	now.up = floor(k * HIGH + 0.5)
	show(LOOK + now.up)
end

-- Your line went out, or something heavy comes up: it lifts its head -> true when it does
function O.look()
	if not (f and f:IsVisible() and J.moving()) or now.does == "claps" then return false end
	now.does, now.at = "looks", now.up / (HIGH + 1) * UP      -- (from where its head is, if it was awake)
	wakes()
	head(now.up / HIGH)
	return true
end
-- Something new: it claps, once what you caught has come up (after `wait` seconds). For a heavy thing it looks up first
function O.clap(wait, peeks)
	if not (f and f:IsVisible() and J.moving()) then return end
	if now.does == "claps" and now.at > 0 then return end      -- (it is at it: two new things in a row are one joy)
	now.from, now.wait, now.peeks = now.up / HIGH, wait or 0, peeks and true or false
	now.does, now.at = "claps", -now.wait
end
-- Ring.lua's clock, while something moves -> true: it is still awake
function O.step(dt)
	if not f or now.does == "naps" then return false end
	local t = now.at + dt
	now.at = t
	melt(dt)
	if now.does == "looks" then
		if t < UP then head(min(HIGH, floor(t / UP * (HIGH + 1))) / HIGH)
		elseif t < UP + HOLD then
			t = t - UP
			now.up = HIGH
			local lid = false
			for i = 1, #LIDS, 2 do if t >= LIDS[i] then lid = LIDS[i + 1] end end
			show(lid or LOOK + HIGH)
			float(0.6 * (1 - cos(2 * pi * t / HOLD)))
		elseif t < UP + HOLD + DOWN then
			float(0)
			head((HIGH - min(HIGH, floor((t - UP - HOLD) / DOWN * (HIGH + 1)))) / HIGH)
		else naps() return false end
	elseif t < 0 then                    -- not yet: it goes on sleeping, or its head goes down again first
		local since = now.wait + t
		local k = max(now.from * (1 - since / 0.35), now.peeks and min(1, since / PEEK) or 0)
		k = max(0, min(k, -t / NOD))
		if k > 0 or not f.live then
			if f.live then wakes() end
			float(0)
			head(k)
		end
	else
		if f.live then wakes() end
		now.up = 0
		local s, all = t - OPEN, 2 * BEAT + LAST
		if s < 0 then show(CLAP + floor(t / OPEN * OPENS))
		elseif s < all then
			local w = (s - 2 * BEAT) / LAST      -- the last one is slower, and runs down
			local q = w < 0 and s / BEAT % 1 or 1 - (1 - w) ^ 1.15
			show(CLAP + OPENS + min(CLAPS - 1, floor(q * CLAPS)))
		elseif s < all + BACK then show(CLAP + OPENS - 1 - min(OPENS - 1, floor((s - all) / BACK * OPENS)))
		else naps() return false end
	end
	return true
end
function O.rest() if f and now.does ~= "naps" then naps() end end
-- its switch, Calm and the ring's own look were set anew
function O.apply()
	if not f then return false end
	local on = NR.opt("fishOtter") and true or false
	f:SetShown(on)
	if on and (now.does == "naps" or not J.moving()) and (f.breath and f.breath:IsPlaying() or false) ~= calls() then naps() end
	return on
end

function O.make(ring, hub, even, whole)
	f = CreateFrame("Frame", nil, ring)
	O.frame = f
	local side = even(O.WIDE)
	f:SetSize(side, side)
	f:SetPoint("CENTER", hub, "CENTER", 0, -whole(O.UNDER))
	f:SetFrameLevel(ring:GetFrameLevel() + 3)
	-- the rings it makes in the water: the game's own movement, like the bobber's
	f.rings, f.rippling = {}, false
	for i = 1, 2 do
		local t = J.art(f, "coinlit", "BACKGROUND")
		t:SetSize(even(O.WIDE * 1.14), even(O.WIDE * 0.51))
		t:SetPoint("CENTER", whole(1.6), -whole(11.6))
		t:SetVertexColor(0.56, 0.82, 0.82, 1)
		t:SetAlpha(0)
		f.rings[i] = t
		t.go = K.anim(t, function(g)
			g:SetLooping("REPEAT")
			local s, a, b = g:CreateAnimation("Scale"), g:CreateAnimation("Alpha"), g:CreateAnimation("Alpha")
			if s.SetScaleFrom then s:SetScaleFrom(0.62, 0.62) s:SetScaleTo(1, 1) end
			s:SetDuration(O.BREATH)
			a:SetFromAlpha(0) a:SetToAlpha(0.42) a:SetDuration(1.4)
			b:SetFromAlpha(0.42) b:SetToAlpha(0) b:SetStartDelay(1.4) b:SetDuration(O.BREATH - 1.4)
		end)
	end
	f.asleep = O.sheet(f, "otter", "ARTWORK")
	f.asleep:SetAllPoints()
	f.breath = K.anim(f.asleep, function(g)
		g:SetLooping("REPEAT")
		local leaf = g:CreateAnimation("FlipBook")
		leaf:SetFlipBookRows(8) leaf:SetFlipBookColumns(8) leaf:SetFlipBookFrames(64) leaf:SetDuration(O.BREATH)
	end)
	f.awake = O.sheet(f, "otterup", "ARTWORK", 1)
	f.awake:SetSize(side, side)
	f.awake:SetPoint("CENTER")
	f.up = 0
	if f.awake.SetSnapToPixelGrid then f.awake:SetSnapToPixelGrid(false) f.awake:SetTexelSnappingBias(0) end      -- (or it would tick as it floats)
	show(LOOK)
	strip(false)
	if f.breath then f.breath:SetScript("OnStop", function() strip(false) end) end      -- (the game stops it when the ring goes)
	f:SetScript("OnShow", NR.timed(naps))
	f:SetScript("OnHide", NR.timed(naps))
	O.apply()
end
