-- Embertrace: the arrow. Points straight at the current step and says how far.
-- Across zones too: it points by world position, so it works from the next zone over.
-- It is the one thing that has to move while you move, so it gets a slow timer of its
-- own (ten looks a second, four in a city) that only runs while there is somewhere to
-- point. No step with a place, window hidden, or another zone: the timer stops.
-- Turning is smooth: between looks the dart glides to where
-- it should be, frame by frame, and the glide switches itself off once it is there,
-- so running straight costs nothing. It points down only once you are on it: within a
-- few yards of a person (a giver, a hand-in, a flight master), and for work spread over
-- an area ("kill 8 boars") it says you are in the area instead of pointing at the ground.
-- The dart is a solid thing seen from behind and above: it turns, and its nose lifts or dips where the
-- way ahead climbs or drops (Roads.lua R.rise). Where the ground can't say, it lies level.

local _, NR = ...
if NR.twin then return end
local G = NR.guide
local A = {}
NR.arrow = A

A.TICK, A.TICK_CITY, A.NEAR = 0.1, 0.25, 12   -- seconds, seconds, yards (a spot)
A.NEAR_NPC, A.AREA = 6, 40                     -- yards: on a person; inside an area of work
A.GLIDE, A.FOLLOW, A.NOD = 9, 40, 7             -- how fast it catches up (higher: snappier): with where the way goes, with you turning, with the climb
A.STEEP, A.LEVEL = 0.12, 0.05                   -- yards up a yard: from there on the dart tilts; under that it lies level again
A.SURE = 1                                      -- seconds it has to stay so before the nose moves: a hump is no hill
A.TILT, A.TILT_LEAST, A.EDGE = 0.6, 0.3, 0.24   -- radians: the most and the least it tilts (twice what the ground does, so it can be seen)
A.HOLD, A.HOLD_MIN = 0.25, 2                    -- once inside a ring, you are out of it only past the ring plus this share, or this many yards (the larger): standing at the edge never flips the arrow
A.WET = 120                                      -- yards: from there on it says a place lies under water; a quarter more (A.HOLD) and you have left it, and are told anew
A.AGAIN, A.SAID, A.GULP = 10, 20, 2              -- seconds: so long it stays with what it said of that; back up from below, so long until it says "dive" again (and out of sight so long, it has forgotten that you were there), and until the small sign alone is there again
A.SIZE, A.CLOSE = 56, 60                         -- pixels; yards where it turns gold
A.PUFF = 1.15                                    -- seconds the embers rise as you arrive (tools/make_puff.py SECONDS)
A.STEPS = 64                                     -- the ring round it fills as you walk, in 64ths of the way
A.OUT = 24                                       -- how far its ring stands out past that
A.BESIDE = 60                                    -- its gap from the card, left where you never moved it: room for its words (was 24 before it talked)

local HERE = { 0.37, 0.81, 0.5 }                 -- green once you are standing on it
-- One colour of your own the whole way (Settings "Arrow colour"). The light round
-- it and the ring still say when you are close.
A.COLOURS = {
	{ "road",   "Route" },
	{ "moon",   "Moon",   { 0.78, 0.84, 1 } },
	{ "snow",   "Snow",   { 0.96, 0.96, 0.94 } },
	{ "ice",    "Ice",    { 0.62, 0.9, 1 } },
	{ "sky",    "Sky",    { 0.38, 0.65, 1 } },
	{ "teal",   "Teal",   { 0.2, 0.82, 0.8 } },
	{ "jade",   "Jade",   { 0.3, 0.9, 0.55 } },
	{ "lime",   "Lime",   { 0.72, 0.92, 0.3 } },
	{ "gold",   "Gold",   { 1, 0.8, 0.2 } },
	{ "amber",  "Amber",  { 1, 0.64, 0.2 } },
	{ "ember",  "Ember",  { 1, 0.5, 0.12 } },
	{ "coral",  "Coral",  { 1, 0.42, 0.38 } },
	{ "rose",   "Rose",   { 1, 0.5, 0.7 } },
	{ "violet", "Violet", { 0.7, 0.5, 1 } },
	{ "lilac",  "Lilac",  { 0.83, 0.72, 1 } },
	{ "ink",    "Ink",    { 0.2, 0.22, 0.3 } },
}
local fixed = {}
for _, c in ipairs(A.COLOURS) do if c[3] then fixed[c[1]] = c[3] end end
-- With no colour of your own picked: pale copper far off, warming to the look's own fire as you
-- close in, green on it.
local COPPER = { 0.93, 0.68, 0.46 }
local ASH = COPPER
local EMBER = { 0.96, 0.58, 0.24 }
-- A dart from the Embers shelf, when one is worn: its own picture in place of the plain dart, and
-- its two colours (far off, close in) for the ring and the light round it.
local worn, wornFar, wornNear = nil, nil, nil
function A.colour(yards)
	local own = fixed[NR.opt("arrowColour")]
	if own then return own[1], own[2], own[3] end
	if wornFar then
		if yards <= A.NEAR then return HERE[1], HERE[2], HERE[3] end
		if yards <= A.CLOSE then return wornNear[1], wornNear[2], wornNear[3] end
		if yards >= A.CLOSE * 4 then return wornFar[1], wornFar[2], wornFar[3] end
		local t = (yards - A.CLOSE) / (A.CLOSE * 3)
		return wornNear[1] + (wornFar[1] - wornNear[1]) * t, wornNear[2] + (wornFar[2] - wornNear[2]) * t, wornNear[3] + (wornFar[3] - wornNear[3]) * t
	end
	if yards <= A.NEAR then return HERE[1], HERE[2], HERE[3] end
	if yards <= A.CLOSE then return EMBER[1], EMBER[2], EMBER[3] end
	if yards >= A.CLOSE * 4 then return ASH[1], ASH[2], ASH[3] end
	local t = (yards - A.CLOSE) / (A.CLOSE * 3)
	return EMBER[1] + (ASH[1] - EMBER[1]) * t, EMBER[2] + (ASH[2] - EMBER[2]) * t, EMBER[3] + (ASH[3] - EMBER[3]) * t
end

-- How much of the walk to this target is behind you, 0 to 1, from where you were when
-- the arrow first pointed at it.
function A.progress(yards, start)
	if not start or start <= A.NEAR then return 1 end
	return math.max(0, math.min(1, 1 - (yards - A.NEAR) / (start - A.NEAR)))
end

-- Pure sums, kept apart so they can be checked without a game.
-- World coordinates: x grows north, y grows west. Facing: 0 is north, turning left grows.
function A.bearing(px, py, tx, ty, facing)
	local a = math.atan2 and math.atan2(ty - py, tx - px) or math.atan(ty - py, tx - px)
	a = (a - (facing or 0)) % (2 * math.pi)
	return a, math.sqrt((tx - px) ^ 2 + (ty - py) ^ 2)
end

-- The arrow talks: under the yards, the task in a few words and the time left.
-- The time is on foot at the pace the route already knows (Travel.lua T.speed: your mount, your
-- class's speed, how fast you really go). "2:40" for a walk; for a long trip, a flight or the way
-- into the next zone, the whole of it in minutes ("12 min").
A.WORDS = 28                         -- the yards under it, clear of the outer ring
A.TALK_W, A.TALK_PAD = 180, 12       -- the task line's widest, and its clear space from the card and the screen's edge
function A.clock(secs, long)
	if type(secs) ~= "number" or secs ~= secs or secs < 0 or secs == math.huge then return nil end
	if long or secs >= 3600 then
		local m = math.max(1, math.floor(secs / 60 + 0.5))
		if m >= 60 then return ("%dh %02dm"):format(math.floor(m / 60), m % 60) end
		return ("%d min"):format(m)
	end
	local s = math.floor(secs + 0.5)
	return ("%d:%02d"):format(math.floor(s / 60), s % 60)
end

-- Seconds left to the goal from `yards` away, and whether that is a long trip.
-- extra: yards from where the arrow points now (a door, the zone's gate) on to the goal.
local pace      -- your speed on foot, read when the arrow is aimed and about once a second, never per look
-- map: the zone of a straight-line aim, whose roads wind (T.onFoot); nil when the yards already run along the road
function A.left(yards, extra, map)
	local T = NR.travel
	local plan = T and T.plan
	if plan and type(plan.secs) == "number" and (plan.kind == "fly" or plan.kind == "away" or plan.kind == "cast") then
		return plan.secs, true
	end
	if A.cross then return nil end                                  -- a boat with no plan: no honest figure
	local speed = pace or (T and T.speed and T.speed()) or 7
	if not (speed and speed > 0 and yards) then return nil end
	local y = yards + (extra or 0)
	if map and T.onFoot then y = T.onFoot(map, y) end
	return y / speed, A.into ~= nil
end

-- The light inks: these words sit on the world, not on a page.
local WORLD = { text = { 1, 1, 1 }, words = { quest = { 1, 0.66, 0.31 }, who = { 0.56, 0.77, 0.96 }, item = { 0.78, 0.66, 0.94 }, place = { 1, 0.81, 0.6 } } }
local TIME_SEP = "   |cffece5d6"              -- "340 yd   2:40", the time a shade softer than the yards
A.WORLD = WORLD
-- The task, plain and tinted: "Hand in Bodyguard for Hire", the quest's name in its own orange.
-- A short form too (the name alone), for when the whole line has no room.
function A.words(step)
	local W = NR.window
	if A.trip and not A.first then return A.trip.name, A.trip.name end
	if step and W and W.headline and W.split then
		local quest = W.split(step)
		local head = W.headline(step)
		if not head or head == "" then return nil end
		local tint = W.tintHead and W.tintHead(head, step, quest, WORLD) or head
		local short = nil
		if quest and quest ~= "" and quest ~= head and (step.k == "accept" or step.k == "turnin") then
			short = W.word and W.word("quest", quest, WORLD) or quest
		end
		return head, tint, short
	end
	local plan = NR.travel and NR.travel.plan
	local to = plan and plan.kind == "walk" and plan.text and plan.text:match("^Head to (.+)$")
	if to then return plan.text, "Head to " .. (W and W.word and W.word("place", to, WORLD) or to), W and W.word and W.word("place", to, WORLD) end
	local c = not step and NR.road and NR.road.rest and not NR.road.next() and NR.road.rest()      -- the zone is done: the foes to fight meanwhile
	if c then return "Kill " .. c.name, "Kill " .. (W and W.word and W.word("who", c.name, WORLD) or c.name) end
	return nil
end


local frame, label, sub, dial, mark
local talk, settle                      -- the task line under the yards; the soft settle on arrival
local talkFull, talkShort, talkFits     -- the task's words, whole and short, and whether a line of it fits here
local landed                            -- the target the arrow last settled on (one settle and one tick each)
local extraYd, extraOf                  -- yards from a door or gate on to the goal, and the target they were measured for
local lamp, halo, ring                  -- the pool of light the dart floats over, the light round it all, the whole ring
local parts, shade, U                   -- the dart: four layers for its sides under two wings; its shadow; one unit of the drawing
local cr, cg, cb = 1, 1, 1              -- the dart's colour
local tiltNow, tiltWant, tiltGo, going = 0, 0, 0, nil      -- how far its nose is up: drawn, wanted, how fast it moves; 1 up, -1 down, nil level
local rise                              -- the small sign beside the yards that says the same
local dive, diving, dived, fade         -- the small sign that a place lies under water; whether it is wanted; how it comes and goes (A.ebbs: since when it is going)
local aside, signed = 0, nil            -- how far right of the ring's middle the words stand, so that they and the sign before them are centred as one; the sign's size then
local gem, rim                          -- on the spot itself: the route's lit diamond in the dart's place
local shut                              -- one more 64th, for the last gap
local arcs = {}                         -- a half, a quarter ... a 64th of the ring: laid end to end they are the way walked
local haloStep, tone, lampFire = -1, nil, nil      -- how far up the light round it is (0..16); far, close or here; the colour the light under it has
local lit = -1                -- how many 64ths of the ring are lit now
local running, target = false, nil
local pending = false         -- a tick is already waiting on the timer: never start a second loop
local after                   -- where the road goes once this step is done: a mark on the rim points there
local markNow, markGo, markDir = nil, 0, nil     -- the mark: the bearing it is drawn at (nil: nowhere), how fast that goes, its place's true one
local gliding = false         -- the dart's glide is running
local dragging = false        -- true only while a left-button drag is actually moving the arrow
local kind = "spot"           -- what the target is: "npc", "area" or "spot"
local dartNow, worldDir             -- radians: the dart as drawn, turned left from straight up; the target's bearing from north
local dirNow, dirGo, faceNow, faceGo = 0, 0, 0, 0     -- the two it is drawn from, each eased by itself: that bearing and the way you face, and how fast they go
local way, wayWas, wayAt, wayFor = 0, 0, 0, 0      -- how fast that bearing itself goes round as you run past; the look before; when that was; for how long it holds
local turning = false               -- you hold the button that turns you: the glide stays awake, so the first move is as smooth as the rest
local posed, posedTilt              -- the dart as it was last drawn

-- A new colour picked: the next look paints the dart and the ring in it.
function A.recolour() lit = -1 end

-- How much smaller than full size the arrow is drawn. Its words do not shrink with it (Kit.lua snap).
function A.lean() return math.max(0.3, math.min(1, NR.opt("arrowScale") or 1)) end

-- The edges of the screen keep clear of its ring and of the words under it, `foot` tall. Two rows of them from the
-- start, and more once more is said (A.backWords); it doesn't sink back until it is placed again, so it never hops.
function A.hold(foot)
	A.foot = foot
	if frame.SetClampRectInsets then frame:SetClampRectInsets(-A.OUT, A.OUT, A.OUT, -(A.WORDS + foot)) end
end

-- Where the arrow sits: where you dragged it (kept per character), else left of the window.
function A.place()
	if not frame then return end
	frame:SetScale(NR.opt("arrowScale") or 1)
	if A.fit then A.fit() end
	A.hold(40 / A.lean())
	if NR.kit and NR.kit.resnap then
		NR.kit.resnap()
		if NR.kit.remeasure then NR.kit.remeasure() end       -- the scale moved the pixel grid under its words
	end
	frame:ClearAllPoints()
	local at = NakisRoadChar and NakisRoadChar.arrow
	if at and UIParent then
		local s = frame:GetEffectiveScale() or 1
		if s == 0 then s = 1 end
		local us = UIParent:GetEffectiveScale() or 1
		frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", at[1] * us / s, at[2] * us / s)
	elseif NakisRoadWindow then
		frame:SetPoint("RIGHT", NakisRoadWindow, "LEFT", A.SIZE / 2 - (A.SIZE / 2 + A.BESIDE) / A.lean(), 0)      -- (a small arrow stands as far off, or its words would lose their room)
	elseif UIParent then
		frame:SetPoint("CENTER", UIParent, "CENTER")
	end
	if A.sayTask then A.recheck() end
end

-- The dart, in the drawing's units: x to its right, y to its nose, z up. A piece is a picture laid on a tilted plane:
-- { its picture, from x, to x, z for each x, z for each y, z, half its height }. Every corner is put where the eye would see it, so any
-- picture that points up becomes a dart, the kindled ones too.
local atan2 = math.atan2 or math.atan
local SF, CF, EYE, H = 0.848, 0.53, 300, 30     -- the eye looks down at 58 degrees, from that far; half a piece's height
local SIZE, FLOOR = 0.95, -8                    -- its size in the ring; where its shadow lies
local WING, RIDGE, ROOF = 0.439, -0.162, 4.22   -- the two wings fall away from the ridge between them
local ch, sh, cp, sp, lift, size, eye = 1, 0, 1, 0, 0, SIZE, EYE
local function corner(t, i, hx, hy, x, y, z)
	y, z = y * cp - z * sp, y * sp + z * cp + lift
	x, y = x * ch - y * sh, x * sh + y * ch
	local k = size * eye / (eye + size * (y * CF - z * SF))
	t:SetVertexOffset(i, (x * k - hx) * U, ((y * SF + z * CF) * k - hy) * U)
end
local function lay(p)
	local t, x0, x1, a, b, c = p[1], p[2], p[3], p[4], p[5], p[6]
	local w, h = (x1 - x0) / 2, p[7]
	corner(t, 1, -w, h, x0, h, a * x0 + b * h + c)
	corner(t, 2, -w, -h, x0, -h, a * x0 - b * h + c)
	corner(t, 3, w, h, x1, h, a * x1 + b * h + c)
	corner(t, 4, w, -h, x1, -h, a * x1 - b * h + c)
end
-- Each wing by the light that falls on it, from above, over your left shoulder. (How much of the dart shows goes with
-- its colour, in one breath: this client may keep both in one place, and the later of two would win.)
local faded = 1
local function paint()
	for i, p in ipairs(parts) do
		local g = worn and 0.08 + 0.025 * i or 0.32 + 0.035 * i          -- its sides, darker toward the floor
		if i > 4 then
			local x, y = -p[4], -RIDGE
			y, x = x * sh + (y * cp - sp) * ch, x * ch - (y * cp - sp) * sh
			local l = math.max(0, -0.5 * x - 0.05 * y + 0.86 * (cp - RIDGE * sp)) / 1.104
			g = worn and math.min(1, 0.5 + 0.6 * l) or 0.86 + 0.4 * l ^ 1.5
		end
		p[1]:SetVertexColor(math.min(1, cr * g), math.min(1, cg * g), math.min(1, cb * g), i > 4 and faded or faded == 1 and 1 or 0)
	end
end
-- `a` is where it has to point on the screen, turned left from straight up. A thing seen at a slant looks turned when it is
-- not, and more so with its nose up or down, so it is turned back by that much; its shadow always lies on the line itself.
-- The nose leaves its shadow where the way climbs, the tail does where it drops.
local function pose(a, tilt)
	local s, c, drawn = math.sin(a), math.cos(a), tilt
	local most = A.TILT - A.EDGE * math.max(0, tilt > 0 and -c or c, tilt < 0 and 0.8 * math.abs(s) or 0)       -- (past this its far wing would turn its edge to the eye)
	tilt = math.max(-most, math.min(most, tilt))
	size = worn and SIZE * 0.92 or SIZE             -- (the kindled ones are drawn longer)
	local line = atan2(SF * s, c)
	ch, sh, cp, sp, lift, eye = math.cos(line), math.sin(line), 1, 0, 0, 1e6      -- (seen from very far its picture is not bent: the game draws each in two halves)
	lay(shade)
	eye = EYE
	cp, sp = math.cos(tilt), math.sin(tilt)
	line = line + math.asin(math.max(-1, math.min(1, s * sp / cp * CF / math.sqrt(c * c + SF * SF * s * s))))
	ch, sh, lift = math.cos(line), math.sin(line), 1.5 + (sp > 0 and 13 or -19 - 22 * math.min(0, c)) * sp      -- (and it stays about the ring's middle)
	for _, p in ipairs(parts) do lay(p) end
	paint()
	posed, posedTilt = a, drawn
end
-- The light under it comes and goes like slow breath, four seconds a round, played by the game itself. It holds still
-- with "Let things move" off, in Quiet, while the dart rests and while there is no dart.
local breath, dim, alive, glow
local onSpot = nil
local function breathe()
	local on = faded == 1 and not onSpot and NR.opt("motion") and not NR.opt("quiet") or false
	local g = (worn and 0.55 or 0.46) * faded        -- (a kindled dart can be dark: more light behind it)
	if on == alive and g == glow then return end
	alive, glow = on, g
	if breath then breath:Stop() end
	lamp:SetAlpha(g)
	if on and breath then dim:SetFromAlpha(g) dim:SetToAlpha(g * 0.68) breath:Play() end
end
local function fadeDart(a)
	if a ~= faded then
		faded = a
		paint()
		shade[1]:SetAlpha(a * 0.8)
	end
	breathe()
end
-- On the spot there is no way left to point: the dart gives way to the route's own diamond.
local function spot(on)
	if on == onSpot then return end
	onSpot = on
	for _, p in ipairs(parts) do p[1]:SetShown(not on) end
	lamp:SetShown(not on) shade[1]:SetShown(not on)
	gem:SetShown(on) rim:SetShown(on)
	breathe()
end
-- The ring lit from the top, clockwise, `n` of its 64 parts: the longest pieces first, each turned to
-- where the last one ended. All six leave the last 64th open; `shut` closes it.
local function fill(n, c)
	local whole, from = n >= A.STEPS, 0
	for k, t in ipairs(arcs) do
		local part = A.STEPS / 2 ^ k
		local on = n - from >= part
		if on then
			t:SetRotation(-from / A.STEPS * 2 * math.pi)
			t:SetVertexColor(c[1], c[2], c[3], 1)
			from = from + part
		end
		t:SetShown(on)
	end
	shut:SetShown(whole)                    -- the last 64th, on arrival: the ring closes
	if whole then shut:SetVertexColor(c[1], c[2], c[3], 1) end
end

-- What the arrow is leading to, for hover: written from where it points now.
local function arrowBox(b)
	local step = A.step
	if A.trip and not A.first then
		b.title(A.trip.name or "Detour")
		b.line(NR.atSixty and "A small detour." or "A small detour. Your route waits for you.")
	elseif step then
		b.plain(step.text or "Current step")
		if step.woven then b.line("Ready hand-in from your quest log.", "quest") end
		if A.first then b.line(("It's right beside you, so it comes first. Then on to %s."):format(A.trip and A.trip.name or "your side trip")) end
	else
		b.title("The arrow")
	end
	if A.cross then
		b.line("Via " .. A.cross, "quiet")
		if A.by then b.line(("Talk to them and choose \"%s\": it takes you %s."):format(A.by.quest, A.by.way), "quest") end
		local first = A.by and A.by.first
		if first and not G.handedIn(first[1]) then b.line(first[2], "quest") end
	elseif A.via and (A.into or not (target and target.road)) then      -- (a bend in the road is no entrance)
		b.line(A.into and ("Via " .. A.into) or "Leading to the entrance.", "quiet")
	end
	if NR.opt("lock") then
		b.line("Locked in place. Unlock in Settings to move.", "hint")
	else
		b.line("Drag to move. Right-click to snap back beside the card.", "hint")
	end
end

local function build()
	frame = CreateFrame("Frame", "NakisRoadArrow", NakisRoadWindow)
	frame:SetSize(A.SIZE, A.SIZE)
	A.place()
	-- drag it anywhere; right-click puts it back beside the window
	frame:SetMovable(true)
	frame:SetClampedToScreen(true)
	frame:EnableMouse(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", function(self)
		if NR.opt("lock") then return end
		dragging = true
		self:StartMoving()
	end)
	frame:SetScript("OnDragStop", function(self)
		if not dragging then return end
		dragging = false
		self:StopMovingOrSizing()
		local x, y = self:GetCenter()
		if x and y and NakisRoadChar and UIParent then
			local s = self:GetEffectiveScale() or 1
			local us = UIParent:GetEffectiveScale() or 1
			if us == 0 then us = 1 end
			NakisRoadChar.arrow = { x * s / us, y * s / us }
		end
		A.place()
	end)
	frame:SetScript("OnMouseUp", function(_, button)
		if button == "RightButton" and not NR.opt("lock") and NakisRoadChar then
			NakisRoadChar.arrow = nil
			A.place()
		end
	end)
	frame:SetScript("OnEnter", function(self) NR.tips.box(self, arrowBox, "ANCHOR_TOP") end)
	-- (its box under it, at the top of the screen, begins below its words)
	function frame.under()
		local low = talk and talk:IsShown() and talk or sub and sub:IsShown() and sub or label
		local a, b = frame:GetBottom(), low and low:GetBottom()
		return type(a) == "number" and type(b) == "number" and math.max(0, a - b) + 4 or 0
	end
	frame:SetScript("OnLeave", function(self) NR.tips.hide(self) end)
	local K = NR.kit
	-- The arrow of the dusk drawings, drawn on a field 120 units across and laid at 112/120:
	-- smoky glass, a ring that fills as you walk, a ring of 32 equal lines outside it that holds
	-- still, and a copper dart with a lit wing. Its art is tools/make_arrow.py.
	local D = NR.dusk
	U = A.SIZE * 2 / 120
	local twice = {}                                -- the pieces drawn once for a big arrow, once for a small one
	local function art(name, field, layer, level)
		local t = frame:CreateTexture(nil, layer, nil, level)
		t:SetTexture(K.ART .. "arrow-" .. name)
		if name ~= "ground" and name ~= "lamp" and name ~= "shade" and name ~= "wing" then twice[t] = name end
		t:SetSize(field * U, field * U)
		t:SetPoint("CENTER")
		return t
	end
	halo = frame:CreateTexture(nil, "BACKGROUND", nil, -1)       -- comes up as you close in
	halo:SetTexture(D.ART .. "glow")
	halo:SetPoint("CENTER")
	halo:SetSize(190 * U, 190 * U)
	local ground = art("ground", 116, "BACKGROUND", 1)
	ground:SetVertexColor(0.05, 0.04, 0.03, 1)
	dial = art("dial", 114, "ARTWORK", 0)
	ring = art("ring", 86, "ARTWORK", 0)
	for k = 1, 6 do arcs[k] = art("arc" .. k, 86, "ARTWORK", 1) end
	shut = art("arc6", 86, "ARTWORK", 1)
	shut:SetRotation(2 * math.pi / A.STEPS)
	shut:Hide()
	ring:SetVertexColor(1, 0.89, 0.75, 0.2)
	local function piece(name, level, x0, x1, a, b, c, l, r, h)
		local t = art(name, 2 * H, level < 8 and "ARTWORK" or "OVERLAY", level < 8 and level or level - 16)
		if l then t:SetTexCoord(l, r, 0, 1) end
		t:SetSize((x1 - x0) * U, 2 * (h or H) * U)
		if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false) t:SetTexelSnappingBias(0) end
		return { t, x0, x1, a, b, c, h or H }
	end
	lamp = art("lamp", 90, "ARTWORK", 1)
	shade = piece("shade", 2, -40, 40, 0, 0, FLOOR, nil, nil, 40)
	shade[1]:SetVertexColor(0, 0, 0)
	shade[1]:SetAlpha(0.8)
	breath = K.anim(lamp, function(g)
		g:SetLooping("BOUNCE")
		dim = g:CreateAnimation("Alpha")
		dim:SetDuration(K.BREATH / 2) dim:SetSmoothing("IN_OUT")
		local sc = g:CreateAnimation("Scale")
		sc:SetScaleFrom(1, 1) sc:SetScaleTo(0.93, 0.93) sc:SetDuration(K.BREATH / 2) sc:SetSmoothing("IN_OUT")
	end)
	frame:HookScript("OnHide", function() alive = nil if breath then breath:Stop() end A.ebbed(true) end)      -- (nothing runs while it is off the screen)
	parts = {}
	for i = 1, 4 do parts[i] = piece("wing", 2 + i, -H, H, 0, 0, -5 + i) end
	-- (the wing under goes on a hair past the ridge, or a pixel of the dark below could show between the two)
	parts[5], parts[6] = piece("wing", 7, -H, 0.3, WING, RIDGE, ROOF, 0, 0.505), piece("wing", 8, 0, H, -WING, RIDGE, ROOF, 0.5, 1)
	gem = D.mark(frame, "gem", 34 * U, "ARTWORK", 3)
	gem:SetPoint("CENTER")
	rim = D.mark(frame, "rim", 40 * U, "ARTWORK", 4)
	rim:SetPoint("CENTER")
	rim:SetVertexColor(1, 0.95, 0.86, 0.95)
	-- where the road goes after this step: a small pale diamond riding the ring
	mark = art("next", 16, "OVERLAY", 0)
	if mark.SetSnapToPixelGrid then mark:SetSnapToPixelGrid(false) mark:SetTexelSnappingBias(0) end      -- (it glides round the ring)
	mark:Hide()
	-- A small arrow wears the pictures drawn for its size ("-s"), or its fine lines would break up:
	-- the game only blends the nearest points when it shrinks one.
	local small, dressed = false, nil
	function A.fit()
		local size = U / K.px(frame)             -- screen pixels to one unit of the drawing
		-- the kindled darts have the finest lines of all: theirs is worn a good deal longer, or they glitter as they turn
		local own = worn and worn .. (size < 1.4 and "-s" or "") or K.ART .. "arrow-wing" .. (size < 1.05 and "-s" or "")
		if own ~= dressed then
			dressed = own
			for _, p in ipairs(parts) do p[1]:SetTexture(own) end
		end
		if (size < 1.05) == small then return end
		small = not small
		for t, name in pairs(twice) do t:SetTexture(K.ART .. "arrow-" .. name .. (small and "-s" or "")) end
	end
	K.onRefit(function() if not dragging then A.place() end end)
	NR.on("UI_SCALE_CHANGED", function() A.fit() end)
	NR.on("DISPLAY_SIZE_CHANGED", function() A.fit() end)
	function A.style(skin)
		skin = skin or (NR.skin and NR.skin())
		if not skin then return end
		lit, haloStep, tone = -1, -1, nil               -- the next look paints everything again
		-- the look's own fire, light enough to be seen on the dark glass (a pale page's ink is not)
		local c = skin.accent
		local k = math.max(1, 0.95 / math.max(c[1], c[2], c[3], 0.1))
		if skin.light then c = { c[1] * k, c[2] * k, c[3] * k } end
		local light = 0.3 * c[1] + 0.59 * c[2] + 0.11 * c[3]
		EMBER = light < 0.5 and D.mix(c, { 1, 0.95, 0.88 }, (0.5 - light) / (0.95 - light)) or c
		ASH = D.mix(COPPER, EMBER, 0.3)              -- a breath of the look's fire even far off: dart and ring are one thing
		local n = D.mix(EMBER, { 1, 0.95, 0.88 }, 0.45)
		dial:SetVertexColor(n[1], n[2], n[3], 0.78)
		local look = NR.embers and NR.embers.worn("arrow")
		worn = look and (look.art or K.ART .. "ember-dart-" .. look.key) or nil                  -- the dart you kindled, in its own colours
		wornFar, wornNear = look and look.far or nil, look and look.near or nil
		if NR.embers then NR.embers.dress(frame, look, U) end
		A.fit()
		cr, cg, cb = 1, 1, 1
		if posed then pose(posed, posedTilt) else paint() end
		local was = onSpot
		onSpot = nil
		spot(was or false)
		-- these words lie on the world: the bar behind them and a thin shadow hold them, on a pale look too
		for _, t in ipairs({ label or false, sub or false, talk or false }) do if t then t:SetShadowColor(0, 0, 0, 0.8) end end
	end
	label = K.text(frame, "worldBig", "OVERLAY", "CENTER")
	-- a soft bar of the same smoky glass behind the words, so they read on snow and sand (A.backWords fits it)
	local smoke = frame:CreateTexture(nil, "BACKGROUND", nil, 0)
	smoke:SetTexture(K.ART .. "arrow-words")
	smoke:SetVertexColor(0.05, 0.04, 0.03, 0.7)
	A.smoke = smoke
	label:SetPoint("TOP", frame, "BOTTOM", 0, -A.WORDS)
	label:SetTextColor(1, 1, 1)
	sub = K.text(frame, "world", "OVERLAY", "CENTER")
	sub:SetPoint("TOP", label, "BOTTOM", 0, -2)
	sub:SetTextColor(1, 0.92, 0.7)
	sub:Hide()
	frame.sub = sub
	-- the task, small and soft under the yards; one line, never wider than A.TALK_W
	talk = K.text(frame, "world", "OVERLAY", "CENTER")
	talk:SetPoint("TOP", label, "BOTTOM", 0, -3)
	talk:SetTextColor(1, 0.98, 0.94)
	if talk.SetWordWrap then talk:SetWordWrap(false) end
	talk:Hide()
	frame.label, frame.talk = label, talk
	rise = frame:CreateTexture(nil, "OVERLAY")
	rise:SetTexture(K.ART .. "arrow-rise")
	frame.rise = rise
	rise:Hide()
	for _, t in ipairs({ label, sub, talk }) do rawset(t, "onWorld", A.lean) rawset(t, "least", t == label and 18 or nil) K.snap(t) end
	A.style()
	NR.onSkin(A.style)
	-- and off the top of the ring, where it closes, a few embers come loose, rise and go out: 64 small pictures
	-- (tools/make_puff.py) the game itself leafs through, once, in just over a second. Loaded only when you first come close.
	local puff = frame:CreateTexture(nil, "OVERLAY", nil, 2)
	puff:SetSize(112 * U, 56 * U)
	puff:SetPoint("BOTTOM", frame, "CENTER", 0, 45 * U)
	puff:SetAlpha(0)            -- unseen at rest. No SetTexCoord here: the pages may be cut out of whatever part of the sheet is set
	local ready, leaf, seen
	local rise = K.anim(puff, function(g)
		leaf, seen = g:CreateAnimation("FlipBook"), g:CreateAnimation("Alpha")
		leaf:SetFlipBookRows(8) leaf:SetFlipBookColumns(8) leaf:SetFlipBookFrames(64) leaf:SetDuration(A.PUFF)
		seen:SetFromAlpha(1) seen:SetToAlpha(1) seen:SetDuration(A.PUFF)
	end)
	frame.puff = puff
	function A.kindle(go)
		if NR.opt("quiet") or not NR.opt("motion") then return end
		local look = NR.embers and NR.embers.worn("arrive")          -- or what a worn arrival brings (Embers.lua): as many pictures, in its own time
		local key = look and look.key or ""
		if ready ~= key then
			if rise then rise:Stop() leaf:SetDuration(look and look.secs or A.PUFF) seen:SetDuration(look and look.secs or A.PUFF) end
			ready = key
			puff:SetTexture(K.ART .. (look and "ember-arrive-" .. key or "arrow-puff"))
		end
		if go then K.play(rise) end
	end
	-- arriving: the whole arrow drops the last hair into place (motion off: it just is)
	settle = K.anim(frame, function(g)
		local sc = g:CreateAnimation("Scale")
		sc:SetScaleFrom(1.07, 1.07) sc:SetScaleTo(1, 1) sc:SetDuration(0.4) sc:SetSmoothing("OUT")
	end)
end

-- How wide the task line may be where the arrow sits now, in the arrow's own units: centred under
-- it, clear of the card, the open route book and the screen's edges. Worked out when the arrow is
-- aimed or moved, the card dragged or the book opened or closed (A.recheck), never per look.
local freeL, freeR                       -- how far the words may reach left and right of its middle before the screen, the card or the open book ends them
function A.room(tall)      -- tall: how far down the words go (two rows when left out)
	local room, lean = A.TALK_W / A.lean(), A.lean()
	freeL, freeR = nil, nil
	if not (frame and frame.GetCenter) then return room end
	local cx, cy = frame:GetCenter()
	local s = frame:GetEffectiveScale()
	if type(cx) ~= "number" or type(cy) ~= "number" or type(s) ~= "number" or s <= 0 then return room end
	cx, cy = cx * s, cy * s                                        -- screen units from here on
	local function clear(gap) room = math.min(room, 2 * (gap / s - A.TALK_PAD)) end
	if UIParent and UIParent.GetWidth then
		local w, us = UIParent:GetWidth(), UIParent:GetEffectiveScale()
		if type(w) == "number" and type(us) == "number" and w > 0 then
			freeL, freeR = cx / s, (w * us - cx) / s
			clear(cx) clear(w * us - cx)
		end
	end
	local book = NR.book and NR.book.isOpen and NR.book.isOpen() and NakisRoadBook
	for _, win in ipairs({ NakisRoadWindow or false, book or false }) do
		if win and win:IsShown() and win.GetLeft then
			local ws = win:GetEffectiveScale()
			local l, r, b, t = win:GetLeft(), win:GetRight(), win:GetBottom(), win:GetTop()
			if type(l) == "number" and type(r) == "number" and type(b) == "number" and type(t) == "number" and type(ws) == "number" then
				l, r, b, t = l * ws, r * ws, b * ws, t * ws
				local hi, lo = cy - (A.SIZE / 2 + A.WORDS - 1) * s, cy - (A.SIZE / 2 + A.WORDS + (tall or 40) / lean) * s     -- the rows the words take
				if lo < t and hi > b then
					if cx <= l then freeR = math.min(freeR or 1e9, (l - cx) / s) elseif cx >= r then freeL = math.min(freeL or 1e9, (cx - r) / s) end
					if cx <= l then clear(l - cx) elseif cx >= r then clear(cx - r) else room = 0 end
				end
			end
		end
	end
	return math.max(0, room)
end

-- A line for the open world: its name a shade lighter than on the card, to read on the bar behind it.
local function lighter(hex) return ("%02x"):format(math.floor(tonumber(hex, 16) * 0.65 + 255 * 0.35 + 0.5)) end
local function onWorld(t)
	return t and (t:gsub("|cff(%x%x)(%x%x)(%x%x)", function(r, g, b) return "|cff" .. lighter(r) .. lighter(g) .. lighter(b) end))
end

-- `n` units as a whole number of screen pixels; and so how big the small signs are, and as much bigger as
-- the figures beside them are with a bigger Text size.
local function whole(n) local px = NR.kit.px(frame) return math.floor(n / px + 0.5) * px end
local function signSize()
	local K, k = NR.kit, 1 / A.lean()
	local least, plain = (rawget(label, "least") or 0) * K.px(label), K.typeOf("worldBig", NR.skin())[2]
	return whole(11 * k * math.max(1, math.max(K.sizeOf(rawget(label, "askSize") or plain) * k, least) / math.max(plain * k, least)))      -- (Kit.lua, snap)
end
-- Puts the task's words on their line: the whole line if it fits, else the name alone, else
-- nothing (on a narrow screen the task gives way before the yards ever do).
local beside, said, wraps = 180, ""      -- the big words: their room, what they say, how wide if they wrap
-- The yards stay whole; what follows ("to the zeppelin to Grom'gol") wraps where the card begins.
local function sayBig(text)
	said = text
	local first = text:match("^(.-)\n") or not text:find("^[%d%.,k]+ yd") and ""
	label:SetWidth(0)
	if first then
		label:SetText(first)
		local w = label:GetStringWidth()
		w = math.max(beside, type(w) == "number" and math.ceil(w) + 1 or 0)
		label:SetText(text)
		wraps = label:GetStringWidth()
		wraps = type(wraps) == "number" and wraps > w and w or nil
		label:SetWidth(w)
	else label:SetText(text) wraps = nil end
end
local function sayTask()
	if not talk then return end
	local wide = A.room(62)
	if wide < 60 then wide = A.TALK_W / A.lean() end      -- (on the card itself)
	if wide ~= beside then beside = wide sayBig(said) end
	talkFits = false
	local room = A.room()
	A.wide, A.narrow = room, nil
	if not talkFull then talk:SetText("") return end
	-- the whole line at its own size, or at the smallest that still reads well; only then the name alone
	-- (and before it says nothing at all, the whole line as small as the world's words go)
	for try = 1, 5 do
		local tight = try == 5 and 2 or try % 2 == 0
		if rawget(talk, "tight") ~= tight then rawset(talk, "tight", tight) NR.kit.snap(talk) end
		talk:SetText((try < 3 or try == 5) and talkFull or talkShort or talkFull)
		local width = talk:GetStringWidth()
		if type(width) ~= "number" or width <= room then talkFits = true break end
	end
	if not talkFits then talk:SetText("") end
end
A.sayTask, A.sayBig = sayTask, sayBig
-- Shown only while it stays a second line: not under a two-line label (a tip, "to the entrance"),
-- not under "ready hand-in", not in the air.
local oneLine = true
-- The words step aside where the open book, the card or the screen's edge would cut the yards.
-- Counted in steps, so they never twitch as they tick down.
local stepped, signRight = 0, false
local function hang()                    -- the small sign for up or down, beside the words
	local off = whole(2.4 / A.lean())
	rise:ClearAllPoints()
	if signRight then rise:SetPoint("LEFT", label, "RIGHT", off, 0) else rise:SetPoint("RIGHT", label, "LEFT", -off, 0) end
end
local function stepAside(words)
	local half, dx = words / 2 + 5 / A.lean(), 0
	local l, r = freeL or half, freeR or half
	if l + r > 2 * half then dx = l < half and half - l or r < half and r - half or 0 end
	local px = NR.kit.px(frame)
	dx = math.floor(dx / px + 0.5) * px
	if dx ~= stepped then stepped = dx label:SetPoint("TOP", frame, "BOTTOM", dx + aside, -A.WORDS) end
	-- (no room left of them for the small sign: it goes to their right, or they would hop with every climb)
	local right = l + dx - half < 5 + 11 / A.lean() and r - dx > l + dx
	if right ~= signRight then signRight = right hang() end
end
-- The bar behind the words, as wide as the wider of the two lines and as tall as what is said. It is set when
-- the line changes, not as the yards tick down.
function A.backWords()
	local under = talk:IsShown() and talk or sub:IsShown() and sub or nil
	local function wide(t) local w = t and t:GetStringWidth() return type(w) == "number" and w or 0 end
	local function tall(t) local h = t and t:GetStringHeight() return type(h) == "number" and h or 0 end
	local k = 1 / A.lean()
	-- (the yards are often the wider line at a big Text size: counted in steps of 12, so the bar never twitches as they tick down)
	local function steps(more) return math.ceil(((wraps or wide(label)) + more) / (12 * k)) * 12 * k end
	local big = steps(2 * (A.lone and signSize() + 4 * k or rise:IsShown() and signSize() or aside) + 4 * k)
	local w, h = math.max(100 * k, wide(under) + 7 * k, big), tall(label) + (under and tall(under) + 3 or 0)
	stepAside(math.max(steps(2 * aside + 4 * k), wide(under)))
	if A.foot and h > A.foot then A.hold(h) end
	-- (the picture's bar is solid for 98 of its 128 across and 36 of its 64 tall; the rest is its soft edge)
	A.smoke:SetSize(w * 128 / 98, (h * 1.2 - (under and 6 or 2) * k) * 64 / 36)
	A.smoke:ClearAllPoints()
	A.smoke:SetPoint("CENTER", label, "TOP", -aside, -h / 2 - (under and 1 or 0) * k)
end
-- The place lies under water: a small sign of its own in the other one's place, level water with the way down under it.
-- Made the first time it is wanted. It comes softly and goes a little faster, by the game's own animation; in Quiet, or
-- with things not moving, it simply is there, and gone. While it goes, it and the words beside it stay exactly as they are;
-- what is to be said next comes when it is gone (A.ebbed), so nothing jumps. (`now`: the arrow leads somewhere else from
-- this look on; then nothing of the old place stays, not even for that moment.)
function A.water(on, now)
	if on == diving and not (now and A.ebbs) then return false end
	diving, A.ebbs = on, nil
	if not dive then
		if not on then return true end
		signed = nil
		dive = frame:CreateTexture(nil, "OVERLAY")
		dive:SetTexture(NR.kit.ART .. "arrow-dive")
		dived = NR.kit.anim(dive, function(g)
			fade = g:CreateAnimation("Alpha")
			if g.SetToFinalAlpha then g:SetToFinalAlpha(true) end
			g:SetScript("OnFinished", function() A.ebbed() end)
		end)
	end
	if dived then dived:Stop() end
	dive:SetAlpha(1)
	if on then dive:Show() end
	if dived and not (now and not on) and dive:IsVisible() and not NR.opt("quiet") then
		fade:SetFromAlpha(on and 0 or 1) fade:SetToAlpha(on and 1 or 0) fade:SetDuration(on and 0.6 or 0.25)
		A.ebbs = NR.kit.play(dived) and not on and GetTime() or nil
	end
	return true
end
-- The small sign comes and goes with the nose: as much of it shows as the nose is up, or down.
local signUp
local function sign()
	local up = tiltNow > 0
	if up ~= signUp then signUp = up rise:SetTexCoord(0, 1, up and 0 or 1, up and 1 or 0) end
	rise:SetAlpha(math.min(1, math.abs(tiltNow) / A.TILT_LEAST))
end
function A.showTalk()
	if not talk then return end
	local flying = NR.window and NR.window.flying
	talk:SetShown((talkFits and oneLine and not flying and not (sub and sub:IsShown())) and true or false)
	-- the way down into the water, or up or down, in small, before the words
	local z, k = signSize(), 1 / A.lean()
	if dive then dive:SetSize(z, z) dive:SetShown(oneLine and (diving or A.ebbs) and true or false) end
	local on = not (diving or A.ebbs) and (going or tiltNow ~= 0) and oneLine and type(A.saidYd) == "number" or false
	rise:SetShown(on)
	if on then rise:SetSize(z, z) sign() end
	-- the sign and what it says are one, and that one is centred under the ring (the figures are all as wide: it never moves as
	-- the yards tick). A sign beside the usual words (up, down, or the small one alone after a dive) only hangs there: they
	-- stay in the middle, so no hill and no breath of air ever moves them.
	local by = oneLine and not A.lone and (diving or A.ebbs) and whole((z + 4 * k) / 2) or 0
	if by ~= aside or z ~= signed then
		aside, signed = by, z
		label:SetPoint("TOP", frame, "BOTTOM", stepped + by, -A.WORDS)
		sub:SetPoint("TOP", label, "BOTTOM", -by, -2)
		talk:SetPoint("TOP", label, "BOTTOM", -by, -3)
		hang()
		if dive then dive:SetPoint("RIGHT", label, "LEFT", -whole(4 * k), -whole(z / 14)) end      -- (its tip stands on the figures' line)
	end
	A.backWords()
end
-- What the line must stay clear of moved: the card dragged, the book opened or closed. It looks
-- at its room again then, so it never hangs on which happened first.
-- An arrow the open book covers, words and all, goes dark altogether: on the author's laptop three lines of its ring looked out over the fishing
-- journal's edge like a slip of the pen.
function A.veil()
	if not (frame and frame.GetLeft) then return end
	local book = NR.book and NR.book.isOpen and NR.book.isOpen() and NakisRoadBook
	local under = false
	if book and book.GetLeft and book:IsVisible() then
		local s, bs = frame:GetEffectiveScale(), book:GetEffectiveScale()
		local l, r, b, t = frame:GetLeft(), frame:GetRight(), frame:GetBottom(), frame:GetTop()
		local bl, br, bb, bt = book:GetLeft(), book:GetRight(), book:GetBottom(), book:GetTop()
		for _, w in ipairs({ label, sub, talk }) do local low = w:IsShown() and w:GetBottom() if b and low then b = math.min(b, low) end end
		if l and r and b and t and bl and br and bb and bt then
			local give = (r - l) * s * 0.08
			under = l * s >= bl * bs - give and r * s <= br * bs + give and b * s >= bb * bs - give and t * s <= bt * bs + give
		end
	end
	if under ~= (A.behind or false) then A.behind = under frame:SetAlpha(under and 0 or NR.window and NR.window.faded or 1) end
end
function A.recheck() sayTask() A.showTalk() A.veil() end
if NR.book then
	for _, k in ipairs({ "open", "close" }) do
		local was = NR.book[k]
		if was then NR.book[k] = function(...) was(...) A.recheck() end end
	end
end

-- The shortest way round from a to b, in radians (-pi..pi).
function A.turnBy(a, b)
	return (b - a + math.pi) % (2 * math.pi) - math.pi
end

-- A spring just stiff enough never to swing past what it is drawn to: it sets off softly and comes to rest softly, at any
-- frame rate. Gives where it is now, how fast it goes, and whether it is there.
local function ease(now, go, want, k, dt)
	local off, less = now - want, math.exp(-k * dt)
	local on = (go + k * off) * dt
	now, go = want + (off + on) * less, (go - k * on) * less
	if math.abs(now - want) < 0.0005 and math.abs(go) < 0.01 then return want, 0, true end
	return now, go, false
end
local function markPlace()
	local a, rr = markNow - faceNow, 41 * U         -- on the ring
	mark:SetPoint("CENTER", frame, "CENTER", -math.sin(a) * rr, math.cos(a) * rr)
end

-- The glide: eases the dart (and the mark on the ring) toward where it should be, then stops itself. We look where the
-- target is ten times a second; in between, its bearing goes on turning as fast as it did, so running past a thing is
-- one smooth sweep and not ten small ones.
local function glide(self, dt)
	dt = dt or 0.016
	local facing, t = GetPlayerFacing and GetPlayerFacing() or A.facing or 0, GetTime()
	local since = t - wayAt
	if A.down or since > wayFor * 1.5 then way = 0 end      -- (no newer look: it holds)
	local want = A.down and math.pi + facing or worldDir + way * since
	local there, front, level, home
	-- (eased toward a mark that moves: it goes along with it, so it does not trail behind)
	dirNow = dirNow + way * dt
	dirNow, dirGo, there = ease(dirNow, dirGo - way, dirNow + A.turnBy(dirNow, want), A.GLIDE, dt)
	dirGo = dirGo + way
	faceNow, faceGo, front = ease(faceNow, faceGo, faceNow + A.turnBy(faceNow, facing), A.FOLLOW, dt)
	tiltNow, tiltGo, level = ease(tiltNow, tiltGo, tiltWant, A.NOD, dt)
	if markNow then
		markNow, markGo, home = ease(markNow, markGo, markNow + A.turnBy(markNow, markDir), A.GLIDE, dt)
		markPlace()
	end
	if there and front and level and home ~= false and not turning and math.abs(way) < 0.01 then
		self:SetScript("OnUpdate", nil)
		gliding = false
	end
	dartNow = (dirNow - faceNow) % (2 * math.pi)
	if rise:IsShown() then if tiltNow == 0 and not going then A.showTalk() else sign() end end
	if dartNow ~= posed or tiltNow ~= posedTilt then pose(dartNow, tiltNow) end
end
A.glide = glide
-- what the dart is drawn at now, in radians turned left from straight up (the tests look)
function A.drawn(tilt) return tilt and tiltNow or not tilt and dartNow end

-- How far the nose goes up or down for a way that climbs `r` yards a yard (nil: no telling, so it lies level). A slope has
-- to be plain before it shows, nearly gone before it doesn't any more, and either for a second: the dart never nods.
local asked
function A.tilt(r)
	r = r or 0
	local s, was = math.abs(r), going
	local to = s >= (was and r * was > 0 and A.LEVEL or A.STEEP) and (r > 0 and 1 or -1) or nil
	if to == was then
		asked = nil
	else
		asked = asked or GetTime()
		if dartNow and GetTime() - asked < A.SURE then return false end
		going, asked = to, nil
	end
	tiltWant = to and to * math.max(A.TILT_LEAST, math.min(A.TILT, 2 * math.atan(s))) or 0
	return to ~= was
end

local function off(a, b) return math.abs(A.turnBy(a, b)) > 0.003 end
local function steer(facing)
	local want = A.down and math.pi + facing or worldDir
	if dartNow == nil then
		dirNow, faceNow, dartNow, tiltNow = want, facing, (want - facing) % (2 * math.pi), tiltWant
		pose(dartNow, tiltNow)
		return
	end
	if gliding then return end
	if not (off(dirNow, want) or off(faceNow, facing) or math.abs(tiltWant - tiltNow) > 0.003 or markNow and off(markNow, markDir)) then return end
	gliding = true
	frame:SetScript("OnUpdate", glide)
end
-- You begin to turn (the right mouse button): it turns with you from the first frame on, not from the next look.
NR.on("PLAYER_STARTED_TURNING", function()
	turning = true
	if not (running and dartNow and worldDir) or gliding then return end
	gliding = true
	frame:SetScript("OnUpdate", glide)
end)
NR.on("PLAYER_STOPPED_TURNING", function() turning = false end)

-- One look. Returns false when there is nothing to point at from here.
-- The target's world spot is worked out once per target; only yours changes each look.
local aimed, tc, tx, ty
-- Which rings you are inside now. A ring is entered at its radius and left only a little past
-- it (A.HOLD), so a yard of drift, a step back or a lag spike at the edge of "here" can no
-- longer turn the dart from the ground to the way ahead and back, ten times a second.
-- A few fixed keys, so this makes nothing per look; every new target starts outside all of them.
local held = { here = false, close = false, reach = false, area = false, wet = false, rest = false }
local function within(key, yards, enter)
	local on = yards <= enter or (held[key] and yards <= enter + math.max(A.HOLD_MIN, enter * A.HOLD))
	held[key] = on
	return on
end
-- Some places lie under water (NR.roads.dive: how deep, nil when that is not known). Coming near, "then dive" stands in the
-- place of the time left; right over it, once you swim, the arrow says "dive" and points straight down (from a dock or a
-- boat, "under water"); and while your head is under you have understood: the usual words, and no sign. Up for air, the
-- small sign alone comes back beside them, and the words only once you have stayed up for A.SAID seconds. A place that is
-- known to lie there counts at once, the rest after a second; each is dropped only when it has not been so for a while,
-- so no wave and no breath of air turns the words.
A.UNDER, A.THEN = "under water", "then dive"
local deep, swims, below, sunkNow = { on = false, at = false }, { on = false, at = false }, { on = false, at = false }, { on = false, at = false }
local head = false      -- your head is under: the game's breath bar runs down (it fills again, or is gone, once you are up)
local told = false      -- since when "dive" stands there: who can breathe water has no such bar, and after A.SAID seconds of it has understood as well
local function steady(s, now, first, again)
	if now == s.on then s.at = false return now end
	local t = GetTime()
	s.at = s.at or t
	if t - s.at >= (now and (first or A.SURE) or again or A.AGAIN) then s.on, s.at = now, false end
	return s.on
end
local function swimming() return not IsSwimming or IsSwimming() and true or false end
function A.dry()                      -- a new place, or far from this one: nothing is known of it yet, you were never there, and you are as you are
	held.rest = false
	deep.on, deep.at, swims.on, swims.at, below.on, below.at, sunkNow.on, sunkNow.at = false, false, swimming(), false, head, false, head, false
	told = false
end
-- From every look. Does the place lie under water, are you right over it (`there`) and swimming, have you been below just
-- now, is your head under? (The dead need no air.) Nobody looked for a while, the arrow was off: who knows how far you went.
function A.sea(near, there)
	local yd, t = NR.roads and NR.roads.dive, GetTime()
	if t - (A.seen or t) > A.SAID then A.dry() end
	A.seen = t
	if not near or A.cross or NR.window and NR.window.flying or UnitIsDeadOrGhost and UnitIsDeadOrGhost("player") then A.dry() return false, false, false, false end
	local known = yd and yd() and true or false
	local sunk = steady(deep, known, 0)
	if not (known or sunk) then return false, false, false, false end
	local under, swim, hid = steady(below, head, nil, A.SAID), steady(swims, swimming()), steady(sunkNow, head, nil, A.GULP)
	local over = sunk and there and (swim or under)
	if under then told = false elseif over then told = told or t end
	return sunk, over, sunk and (under or told and t - told > A.SAID) or false, sunk and hid
end
local function breathes(what, _, _, scale)
	if issecretvalue and (issecretvalue(what) or issecretvalue(scale)) then return end      -- (the game keeps it to itself)
	if what == "BREATH" then head = not (type(scale) == "number" and scale > 0) end
end
NR.on("MIRROR_TIMER_START", breathes)
NR.on("MIRROR_TIMER_STOP", function(what) if not (issecretvalue and issecretvalue(what)) and what == "BREATH" then head = false end end)
NR.on("PLAYER_ENTERING_WORLD", function()      -- (logged in, or loaded anew, while below)
	head = false
	for i = 1, GetMirrorTimerInfo and 3 or 0 do breathes(GetMirrorTimerInfo(i)) end
end)
local startGoal   -- the place the ring (A.start) was measured for: a bend of the road is no place of its own
local function sameSpot(a, b)
	return a == b or (a ~= nil and b ~= nil and a[1] == b[1] and math.abs(a[2] - b[2]) < 0.05 and math.abs(a[3] - b[3]) < 0.05)
end
local shown   -- what the label says now, so an unchanged distance makes no new string
local shownFig  -- the time left as last shown: whole seconds, or minus whole minutes for a long trip

function A.look()
	local t = target
	if not t then return false end
	local T = NR.travel
	if not (T and T.world) then return false end
	local pc, wx, wy
	if NR.pins and NR.pins.gameSpot then pc, wx, wy = NR.pins.gameSpot() end
	if not wx then
		if not T.where then return false end
		local map, mx, my = T.where()
		if not map then return false end
		pc, wx, wy = T.world(map, mx, my)
	end
	-- Along a road the aim is the next bend, but the walk, the colours and the rings are about the whole way to
	-- the place: the next bend of the same walk starts nothing over (the ring never empties, the gold never
	-- blinks on, at each bend).
	local goal, fresh = t.road and A.base or t, false
	if aimed ~= t then
		aimed, tc, tx, ty = t, T.world(t[1], t[2], t[3])
		if not sameSpot(startGoal, goal) then
			A.start = nil
			for k in pairs(held) do held[k] = false end     -- a new place: you are outside every ring of it
			A.dry()
			fresh = true
		end
	end
	startGoal = goal
	A.wc, A.wx, A.wy = pc, wx, wy
	if A.aboard and wx then
		if aimed ~= t then aimed, tc, tx, ty = t, T.world(t[1], t[2], t[3]) end
		return A.riding()
	end
	if not (wx and tx) or pc ~= tc then return false end   -- another continent: nothing to point at
	-- on foot over ground we know (Roads.lua): the spot to run to is looked at afresh on every look
	local lift = false
	if t.live then
		local sx, sy, rest, up = NR.roads.steer(pc, wx, wy)
		if sx then tx, ty, t.rest, lift = sx, sy, rest, up end
	end
	if NR.pins and NR.pins.minimap then NR.pins.minimap(wx, wy, tx, ty) end
	local facing = GetPlayerFacing and GetPlayerFacing() or A.facing or 0      -- (the client may keep it back for a moment: the last one then, never north)
	A.facing = facing
	local angle, yards = A.bearing(wx, wy, tx, ty, facing)
	A.angle, A.yards = angle, yards
	local gyards = yards + (t.road and t.rest or 0)                -- the whole way to the place, along the road when it leads
	if not A.start or gyards > A.start then A.start = gyards end   -- walked away first: the ring measures from there
	-- the two colour rings keep their hold too: a step either side of 12 or 60 yards leaves the colour be
	local isHere, isClose = within("here", gyards, A.NEAR), within("close", gyards, A.CLOSE)
	local side = isHere and A.trip and sameSpot(goal, A.trip) and A.trip      -- (at its own place, not at the flight master or the pier on the way)
	if side and side.arrive then                           -- a side trip that ends where it leads (a map pin)
		local done = side.arrive
		side.arrive = nil
		if C_Timer and C_Timer.After then C_Timer.After(0, done) else done() end
	end
	local r, g, b = A.colour(isHere and math.min(gyards, A.NEAR) or isClose and math.min(gyards, A.CLOSE) or gyards)
	if not worn and (r ~= cr or g ~= cg or b ~= cb) then cr, cg, cb = r, g, b paint() end        -- (a kindled dart keeps its own colours)
	-- only a new 64th of the ring, or crossing into close or here, touches the rest
	local n = math.floor(A.progress(gyards, A.start) * A.STEPS + 0.5)
	local now = isHere and "here" or isClose and "close" or "far"
	local fire = now == "here" and HERE or fixed[NR.opt("arrowColour")] or wornNear or EMBER
	if n ~= lit or now ~= tone then
		lit, A.near, tone = n, isClose, now
		if now ~= "far" then A.kindle() end                    -- close by: its embers are laid ready
		fill(n, fire)
		if fire ~= lampFire then lampFire = fire lamp:SetVertexColor(fire[1], fire[2], fire[3]) if glow and not alive then lamp:SetAlpha(glow) end end
		gem:SetVertexColor(fire[1], fire[2], fire[3], 1)
		haloStep = -1
	end
	-- the light round the glass comes up as you close in, in sixteen steps from 240 yards
	local step = math.floor(math.max(0, math.min(1, (A.CLOSE * 4 - gyards) / (A.CLOSE * 4 - A.NEAR))) * 16 + 0.5)
	if step ~= haloStep then
		haloStep = step
		halo:SetVertexColor(fire[1], fire[2], fire[3], step / 16 * 0.8)
	end
	-- while the road to a new place is being planned the dart keeps its old heading in the world (it turns
	-- once, to the road, not twice, to the straight line first)
	local hold = dartNow ~= nil and worldDir ~= nil and NR.roads and NR.roads.holding and NR.roads.holding() or false
	if hold then
		way, wayWas = 0, 0
	else
		local dir, now = (angle + facing) % (2 * math.pi), GetTime()
		local gap, turn = now - wayAt, worldDir and A.turnBy(worldDir, dir) or 0
		if gap > 0.03 then
			-- only as fast as both of the last two looks say: a jump to another place is no turning
			turn = gap < 0.5 and turn / gap or 0
			way = turn * wayWas > 0 and (math.abs(turn) < math.abs(wayWas) and turn or wayWas) or 0
			wayWas, wayAt, wayFor = turn, now, gap
		elseif math.abs(turn) > 0.01 then
			way, wayWas = 0, 0
		end
		worldDir = dir
	end
	local at = nil
	if after then
		if rawget(after, "w") == nil then
			local c, ax, ay = T.world(after[1], after[2], after[3])
			rawset(after, "w", (c == pc and ax) and { ax, ay } or false)
		end
		local w = rawget(after, "w")
		if w then at = A.bearing(wx, wy, w[1], w[2], facing) end
	end
	if isHere then at = nil end              -- on the spot there is one diamond, not two
	markDir = at and at + facing
	if at and not markNow then
		if dartNow == nil then faceNow = facing end
		markNow, markGo = markDir, 0
		markPlace()
		mark:Show()
	elseif not at and markNow then
		markNow = nil
		mark:Hide()
	end
	local say
	local near = kind == "npc" and A.NEAR_NPC or A.NEAR
	-- (one of several places it can be, Rounds.lua: a spot to look at, not an area to be in)
	local inArea = kind == "area" and not (A.own and NR.round and NR.round.count and NR.round.count()) and within("area", yards, A.AREA)
	if kind ~= "area" then held.area = false end
	local onIt = false
	if t.road then held.reach = false else onIt = within("reach", yards, near) end     -- (a bend of the road is a corner on the way, never "here")
	-- does the place lie under water, and are you right over it, swimming or already below? In an area it leads on until you
	-- have been down there, right on the spot: a head under water on the way is no arrival. From then on it rests there, for
	-- good (pointing down near the middle), so coming up for air changes the words and never the dart. (Until you go right away.)
	local sunk, over, under, hid = A.sea((t.road or not A.via) and within("wet", gyards, A.WET), onIt)
	if sunk and under and onIt then held.rest = true end
	if sunk and not held.rest then inArea = false end
	-- does the way ahead climb or drop? (while it is worked out anew the dart stays as it is)
	local turned = false
	if not (NR.roads and NR.roads.planning and NR.roads.planning()) then
		turned = A.tilt(over and -1 or not inArea and not onIt and not (NR.window and NR.window.flying) and NR.roads and NR.roads.rise and NR.roads.rise() or nil)
	end
	if inArea then
		-- in the middle of the work: no ground to point at; the dart stays on the area's
		-- middle, quiet, and the label says so
		fadeDart(sunk and 0.5 or 0.35)      -- (against dark water a little more of it)
		A.down = over
		spot(false)
		steer(facing)
		say = "in the area"
	elseif onIt then
		fadeDart(1)
		A.down = true
		spot(not over)           -- (under water there is a way left, straight down: the dart stays and shows it)
		steer(facing)            -- pointing down: you are on it
		say = A.by and "talk to " .. A.by.name or T.plan and T.plan.kind == "fly" and "fly" or "here"
	else
		fadeDart(1)
		A.down = false
		spot(false)
		steer(facing)
		say = math.floor(gyards + 0.5)                                -- along the road: the whole way there, not to the next bend
	end
	-- arriving (the first time for this target, and only after a real walk to it): a soft settle
	-- and a small tick. Quiet: neither; motion or sound off: that half stays still. (Over water it waits until you dive.)
	local reach = kind == "area" and A.AREA or near
	if type(say) ~= "number" and (under or not sunk) and landed ~= t and not A.via and not A.cross and (A.start or 0) > reach + 20 and not (NR.window and NR.window.flying) then
		landed = t
		A.landings = (A.landings or 0) + 1
		if settle and not NR.opt("quiet") and NR.kit.play then
			NR.kit.play(settle)
			A.kindle(true)
		end
		if NR.opt("sound") and PlaySound then PlaySound(SOUNDKIT and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or 856, "SFX") end
	end
	if sunk and not under and type(say) ~= "number" then say = over and "dive" or A.UNDER end
	if lift and type(say) == "number" then say = lift == "portal" and "take the portal" or "take the lift" end
	-- on a flight path the yards mean nothing: the card has the landing and the time
	if NR.window and NR.window.flying then say = "in the air" end
	-- a real travel choice: the yards line says what it saves, for a few seconds (not when you are close)
	local tip = type(say) == "number" and say >= 50 and NR.travel and NR.travel.tipNow and NR.travel.tipNow()
	if tip then say = tip end
	if A.water(sunk and not hid and not tip and not (lift and type(say) ~= "number"), fresh) then turned = true end
	if A.ebbs and GetTime() - A.ebbs > 1 then A.ebbs, shown = nil, nil end      -- (the game never said it was gone)
	if not A.ebbs and (sunk and under) ~= A.lone then A.lone, turned = sunk and under, true end      -- (you have been told: what sign there is stands alone)
	local floor = not sunk and NR.doors and yards <= 80 and not A.via and NR.doors.floor(A.step)   -- up or down, once you are inside
		or say == "here" and NR.inside and NR.inside.other() or nil                                -- (nobody knows which floor it is on: here, or above you)
	local key = floor and (tostring(say) .. floor) or say
	local spot = NR.round and A.own and NR.round.count()
	if spot then key = tostring(key) .. "@" .. spot end
	-- the time left, beside the yards: it changes the words only when its shown figure does
	-- (a number compared each look; the words are made only when it moves)
	local secs, long, fig = nil, nil, nil
	if type(say) == "number" then
		if extraOf ~= t then
			extraOf, extraYd = t, nil
			local base = A.base
			if t.road then
				extraYd = nil                     -- already in the yards: they run along the road to the place
			elseif base and base ~= t then
				local bc, bx, by = T.world(base[1], base[2], base[3])
				if bc and bc == tc and bx then extraYd = math.sqrt((tx - bx) ^ 2 + (ty - by) ^ 2) end
			end
		end
		secs, long = A.left(yards + (t.road and t.rest or 0), extraYd, not t.road and t[1] or nil)
		if type(secs) == "number" and secs >= 0 and secs < math.huge then
			if long or secs >= 3600 then fig = -math.max(1, math.floor(secs / 60 + 0.5)) else fig = math.floor(secs + 0.5) end
		end
	end
	local wet = sunk and not under and type(say) == "number"
	if sunk then fig = wet and A.THEN or nil end                  -- (how long a swim takes is not known)
	A.saidYd, A.saidSecs = type(say) == "number" and say or nil, secs      -- the card's step says the same figures (Window.lua W.howFar)
	if not A.ebbs and (key ~= shown or fig ~= shownFig) then
		shown, shownFig = key, fig
		local clock = wet and A.THEN or fig and A.clock(secs, long)
		local text = type(say) == "number" and ((A.cross and ("%d yd to " .. (A.by and "" or "the ") .. A.crossWords()) or A.via and not t.road and (A.into and ("%d yd to " .. A.into:gsub("%%", "%%%%")) or "%d yd to the entrance") or kind == "area" and not sunk and not (A.step and A.step.gap) and "%d yd to the area" or "%d yd"):gsub("%%d", A.yardWords(say), 1)) or say
		-- one of several places it can be (Rounds.lua): say which, so the arrow moving on is no surprise
		local at, of = nil, nil
		if NR.round and A.own and not A.via and not A.cross then at, of = NR.round.count() end
		if at and type(say) == "number" then text, floor = ("%s yd, spot %d of %d"):format(A.yardWords(say), at, of), nil end   -- (one thing after the yards, never two)
		text = floor and (text .. ", " .. floor) or text
		-- the yards on their own line, what follows under them: the words stay as narrow as the
		-- arrow's own ring, so a card sitting close never cuts them
		if type(say) == "number" then text = text:gsub("^([%d%.,k]+ yd),? ", "%1\n", 1) end
		local two = wet and text:gsub("\n.*", "") .. "\n" .. TIME_SEP:match("|c.+") .. A.THEN .. "|r"
		if clock then text = text:gsub("^([%d%.,k]+ yd)", "%1" .. TIME_SEP .. clock .. "|r", 1) end
		if not (wet and A.narrow) then sayBig(text) end
		if wet then            -- no room for that much and the sign beside it: the words go on a line of their own, and stay there
			local w = not A.narrow and (wraps or label:GetStringWidth())
			if type(w) == "number" and w + signSize() + 4 / A.lean() > (A.wide or 999) then A.narrow = true end
			if A.narrow then text = two sayBig(two) end
		end
		oneLine = not text:find("\n", 1, true)
		A.showTalk()
	elseif turned then A.showTalk() end
	return true
end

-- Aboard a boat or a zeppelin you stand still and the world goes by: from then on the pier behind you is no place to point
-- at. The dart rests, faint, toward the landing, and the label says where you are, until you walk ashore.
local ride = { n = 0 }
function A.carried()
	if not A.cross and not A.aboard then ride.x = nil return false end
	local t, v = GetTime and GetTime() or 0, NR.speed()
	local dt = t - (ride.t or -9)
	local yards = ride.x and ride.c == A.wc and A.wx and math.sqrt((A.wx - ride.x) ^ 2 + (A.wy - ride.y) ^ 2)
	ride.c, ride.x, ride.y, ride.t = A.wc, A.wx, A.wy, t
	if not yards or dt > 3 or UnitOnTaxi and UnitOnTaxi("player") then ride.n = 0 return false end
	if not v then ride.n = 0 return false end       -- speed hidden: standing and walking can't be told apart; aboard stays aboard
	if v < 0.5 and yards > 2 * dt then                       -- standing, and moving all the same
		ride.n = math.min(ride.n + 1, 2)
		if ride.n == 2 and not A.aboard and A.ride and A.ride.land then
			A.aboard = { land = A.ride.land, cross = A.cross, name = A.ride.kind or "boat" }
			return true
		end
	else
		ride.n = 0
		if A.aboard and v > 2 and math.abs(yards - v * dt) < 0.35 * v * dt then A.aboard = nil return true end      -- on your own feet, and the ground holds still
	end
	return false
end
function A.riding()
	fadeDart(0.35)
	A.down, A.saidYd = false, nil
	spot(false)
	local gone = A.water(false)
	A.ebbs, A.lone = nil, false
	if A.tilt() or gone then A.showTalk() end
	local say = "on the " .. A.aboard.name
	if shown ~= say then shown, shownFig = say, nil sayBig(say) oneLine = true A.showTalk() end
	if tx and tc == A.wc then
		local facing = GetPlayerFacing and GetPlayerFacing() or A.facing or 0
		A.facing = facing
		A.angle, A.yards = A.bearing(A.wx, A.wy, tx, ty, facing)
		worldDir, way = (A.angle + facing) % (2 * math.pi), 0
		steer(facing)
	end
	return true
end

-- The small sign is gone: now the words, and all of it back to the middle, in one. (`off`: the arrow itself went, and takes
-- sign and words with it: when it is back, both are asked for afresh.)
function A.ebbed(off)
	if off then
		diving, A.ebbs, shown = false, nil, nil
		if dived then dived:Stop() end
		if dive then dive:SetShown(false) end
		return
	end
	if not A.ebbs then return end
	A.ebbs, shown = nil, nil
	if running then A.look() end
	A.showTalk()
end

local tick
A.CHECK = 1            -- seconds between looks at whether the arrow still leads to the right place
A.MARKS = 5            -- seconds from the first look at the game's marks on a new step to the second
-- The yards under the arrow; from a thousand on as the card says them ("1,040").
function A.yardWords(n)
	if n >= 1000 and NR.window and NR.window.yardWords then return (NR.window.yardWords(n):gsub(" yd$", "")) end
	return tostring(n)
end
A.BLIND = 2            -- seconds between looks while there is nothing to go by (no position: a loading screen, a map changing over)
-- Out of sight until there is a position again: a slow look for it, and nothing at all once we know there is no way to point
-- from here (another continent: crossing over, or a new zone, aims again).
local function blind()
	frame:Hide()
	running = false
	if NR.pins and NR.pins.hideMinimap then NR.pins.hideMinimap() end
	if A.blind or NR.travel.where() then return end
	local mine, n = {}, 0
	A.blind = mine
	local function try()
		if A.blind ~= mine or running or not target then return end
		local T = NR.travel
		local map, mx, my = T.where()
		if map then
			A.blind = nil
			if T.world(map, mx, my) == T.world(target[1], target[2], target[3]) then A.aim() end
			return
		end
		n = n + 1
		C_Timer.After(n < 15 and A.BLIND or 10, try)
	end
	if C_Timer and C_Timer.After then C_Timer.After(A.BLIND, try) end
end
local function later(s)
	if not pending and C_Timer and C_Timer.After then pending = true C_Timer.After(s, tick) end
end
tick = NR.timed(function()
	pending = false
	if not running then return end
	-- the next look first, so one error never stops the looks
	later(NR.city and A.TICK_CITY or A.TICK)
	if not frame:IsShown() then running = false if NR.pins then NR.pins.hideMinimap() end return end
	if not A.look() then blind() return end
	-- about once a second: does the arrow still lead to the right place, the right way?
	A.checks = (A.checks or 0) + 1
	local t = GetTime and GetTime() or A.checks * A.TICK
	local due = t - (A.checked or -9) >= A.CHECK - 0.001
	local news = NR.roads and NR.roads.tick and NR.roads.tick()       -- the way is worked out, or has let go: look again
	if due then
		A.checked = t
		if NR.travel and NR.travel.speed then pace = NR.travel.speed() end
		if (A.leg or A.ride) and NR.travel and NR.travel.watchLeg and NR.travel.watchLeg() then return end      -- went on past the flight master
		if A.carried() then A.aim() return end
		if A.trip and A.beside(A.step) ~= A.first then A.aim() return end      -- (beside the guide's next one now, or past it)
		if A.byFor and NR.travel.sender(A.byFor) ~= A.by then A.aim() return end      -- (you have been sent up, or down: on from there)
		-- the game moves its marks without a word (a finished quest's, a moment after the last kill): the first
		-- seconds of a step they are asked for again, and the waypoint you are walking to for as long as you do
		if A.own then
			local step = G.current()
			local marks = A.marksAt and t >= A.marksAt
			if marks then A.marksAt = not A.marksTwice and t + A.MARKS or nil A.marksTwice = true end
			if G.moved and G.moved(step, marks) then A.aim() return end
			local p = G.posOf(step)
			if p and A.atM and (p[1] ~= A.atM or math.abs(p[2] - A.atX) > 0.5 or math.abs(p[3] - A.atY) > 0.5) then A.aim() return end
		end
	end
	if (due or news) and not A.aboard then
		local ent = A.wayTo(A.own and not A.cross and G.current() or nil, A.base or target)
		-- (you are there, and only where exactly is known better: that is no way in any more. Taken for one, it said "1 yd" to you
		-- for as long as you stood before the one you came for)
		local spot = ent and ent.spot and ent or nil
		local want = ent ~= nil and not spot
		-- the way in moves on as you do: aim again whenever the spot it gives is not the one we point at
		local moved = want and A.via and target and (ent[1] ~= target[1] or math.abs(ent[2] - target[2]) > 0.2 or math.abs(ent[3] - target[3]) > 0.2)
		-- (the way is only being worked out anew: what was said of it stands for that moment. It said how far the place is through the
		-- walls, "321 yd", "193 yd", "321 yd", each time you had run into something)
		if not ent and A.via and target.road and NR.roads.holding() then return end
		if want ~= (A.via and true or false) or moved or not want and spot ~= (target and target.spot and target or nil) then A.aim() end
	end
end)

-- Called when the step changes, and when you cross into another zone.
-- A side trip: the arrow leaves the road for a spot you picked (a class quest's giver, a
-- dungeon's quest) until whoever set it calls it off. A.detour() with nothing ends it.
local detour
-- (A trip it gave out before goes on as the same one.)
function A.detour(pos, name, body)      -- body: your own, as a ghost: a walk and nothing else
	-- ended with a dungeon's tab open: back to the step on its card, not to the zone guide behind it
	if not pos and detour and NR.dungeon and NR.dungeon.takeBack and NR.dungeon.takeBack() then return end
	detour = pos and (pos.name and pos or { pos[1], pos[2], pos[3], name = name, body = body or nil }) or nil
	A.trip = detour
	A.aim()
	if NR.guide.onChange then NR.guide.onChange() end
end

-- The way in:
-- when the game's own next waypoint for a quest in your log is a spot well short of the
-- objective we point at, that spot is the mouth of the cave, the door of the tower or the
-- foot of the stairs, and the arrow leads there first. Once you are standing on it the
-- arrow turns to the objective itself. Only for a quest you hold (the game answers for no
-- other), and only while that spot is nearer to you than the objective is.
A.VIA_GAP, A.VIA_DONE = 45, 15       -- yards: how far short of the objective it must be; close enough to be through it
local function yardsBetween(c1, x1, y1, c2, x2, y2)
	if not (c1 and c2 and c1 == c2 and x1 and x2) then return nil end
	return math.sqrt((x1 - x2) ^ 2 + (y1 - y2) ^ 2)
end
-- Somebody to talk to for the guide, right beside you, comes before a side trip that is far off; the trip stays on and has the
-- arrow again as soon as that is done, or you have walked away.
-- Only for a spot you clicked: your body, a dungeon's own
-- steps and a quest's giver (S.elsewhere says which) always lead. Gives the step back, or nil.
A.BESIDE, A.BESIDE_KEEP = 80, 140         -- yards: it takes the arrow within the first, and has it until you are past the second
A.TRIP_FAR, A.TRIP_KEEP = 600, 450        -- the trip's end: at least so far off (or over the sea), and the same for letting go
function A.beside(step)
	local S, T = NR.side, NR.travel
	if not detour or detour.body or NR.atSixty or not step or step.k ~= "turnin" and step.k ~= "accept" then return nil end
	if not (S and S.elsewhere and S.elsewhere() == detour) or UnitOnTaxi and UnitOnTaxi("player") then return nil end
	if step.k == "turnin" and step.q and not (C_QuestLog and C_QuestLog.IsComplete and C_QuestLog.IsComplete(step.q) or IsQuestComplete and IsQuestComplete(step.q)) then return nil end      -- (nothing to hand in yet)
	local p = G.posOf and G.posOf(step)
	local map, mx, my = T.where()
	if not (p and map) then return nil end
	local c, x, y = T.world(map, mx, my)
	local had = A.first == step
	local near = yardsBetween(c, x, y, T.world(p[1], p[2], p[3]))
	if not near or near > (had and A.BESIDE_KEEP or A.BESIDE) then return nil end
	local off = yardsBetween(c, x, y, T.world(detour[1], detour[2], detour[3]))
	if off and off < (had and A.TRIP_KEEP or A.TRIP_FAR) then return nil end
	return step
end
-- The ride's name under the yards. On a side trip it says whom the ride is for, so nobody takes it for the guide's way.
--
function A.crossWords()
	local who = A.trip and A.trip.name
	if who and not A.by and A.ride and A.ride.kind and #who <= 24 then return A.ride.kind .. " for " .. who:gsub("%%", "%%%%") end
	return A.cross
end
-- The one chain for every place the arrow leads to: a step, a side trip, a flight master, a pier.
function A.wayTo(step, tgt)
	if not tgt then return nil end
	-- on foot over ground we know: the real way, whatever lies between (Roads.lua, Ground.lua)
	local road, why
	if NR.roads then road, why = NR.roads.lead(tgt, nil, step or tgt.name) end
	if road then return road end
	if why then return nil end          -- nothing in between, or still being worked out (the dart holds meanwhile): no other source knows better
	-- in another zone: the gate between the two comes before any door over there
	local gate = NR.travel and NR.travel.gate and NR.travel.gate(tgt)
	if gate then return gate end
	if not (step and step.q and (step.k == "do" or step.k == "turnin" or step.k == "accept")) then return nil end
	local ent = A.gameEntrance(step, tgt)
	if ent then return ent end
	local door = NR.doors and NR.doors.lead(step, tgt, A.VIA_DONE)      -- a door you walked through before
	if door then return door end
	local walk = NR.spf and NR.spf.lead(step, tgt, A.VIA_DONE)           -- Shortest Path Forever's walk, when installed
	if walk then return walk end
	return NR.ways and NR.ways.lead(step, tgt, A.VIA_DONE) or nil        -- the baked way in of a place under cover
end
A.entrance = A.wayTo
-- The game's own waypoint for a quest in your log, when it is a way in and not the place. Passed once is passed: it is
-- not led back to for A.PASSED seconds, so standing just beyond it the arrow never turns round.
A.PASSED = 240
local passed = {}
function A.gameEntrance(step, tgt)
	if step.k == "accept" then return nil end
	local QL = C_QuestLog
	if not (QL and QL.GetNextWaypoint and QL.IsOnQuest and QL.IsOnQuest(step.q)) then return nil end
	if not (NR.travel and NR.travel.where and NR.travel.world) then return nil end
	local map, mx, my = NR.travel.where()
	if not map then return nil end
	local ok, m, x, y = pcall(QL.GetNextWaypoint, step.q)      -- (the waypoint only: the quest's own mark on the map is the middle of the work, no way in)
	if not (ok and m == map and x and y) then return nil end
	x, y = math.floor(x * 1000 + 0.5) / 10, math.floor(y * 1000 + 0.5) / 10
	local pc, px, py = NR.travel.world(map, mx, my)
	local wc, wx, wy = NR.travel.world(m, x, y)
	local tc, tx, ty = NR.travel.world(tgt[1], tgt[2], tgt[3])
	local gap = yardsBetween(wc, wx, wy, tc, tx, ty)
	local toW, toT = yardsBetween(pc, px, py, wc, wx, wy), yardsBetween(pc, px, py, tc, tx, ty)
	if not (gap and toW and toT) or gap <= A.VIA_GAP then return nil end
	local t = GetTime and GetTime() or 0
	if passed.q ~= step.q or passed.m ~= m or passed.x ~= x or passed.y ~= y then passed.q, passed.m, passed.x, passed.y, passed.t = step.q, m, x, y, nil end
	if toW <= A.VIA_DONE then passed.t = t return nil end
	if toW >= toT or passed.t and t - passed.t < A.PASSED then return nil end
	return { m, x, y, via = true }
end

-- the place the arrow means to reach: under a lead to a door or a bend, the thing behind it
function A.goal() return A.far or A.base or target end

function A.aim()
	local step, plan = G.current and G.current(), NR.travel and NR.travel.plan
	A.first = A.beside(step)
	local detour = not A.first and detour or nil      -- (somebody right beside you first: for this look there is no trip,
	if A.first then plan = nil end                    -- and the way worked out is the trip's)
	kind = "spot"
	--
	--
	if detour and not (plan and plan.leg) then
		target = detour                    -- (the plan is for the trip: a flight master first when it says fly)
		kind = "npc"
	elseif NR.atSixty and not detour then
		target = nil                       -- at 60 the arrow goes only where you asked it to
	else
		local n = not step and NR.road and NR.road.next and NR.road.next()
		target = (plan and plan.leg) or (step and G.posOf and G.posOf(step)) or (n and n.entry) or nil
		if not (target or step) and NR.road and NR.road.rest then local c = NR.road.rest() target = c and c.pos end
		if plan and plan.leg then kind = "npc"
		elseif step and (step.k == "accept" or step.k == "turnin") then kind = "npc"
		elseif step and (step.k == "do" or step.gap) then kind = "area" end
	end
	if step ~= A.step then A.marksAt, A.marksTwice = (GetTime and GetTime() or 0) + 2, nil end
	A.via, A.base, A.step = nil, nil, step
	A.own = step ~= nil and not detour and not (plan and plan.leg) and target ~= nil   -- pointing at the step's own place (not a flight master, a detour, the next road)
	A.atM = nil
	if A.own then A.atM, A.atX, A.atY = target[1], target[2], target[3] end      -- where the guide said it is, before rounds and ways in
	A.into = nil
	A.leg = plan and plan.leg and true or nil
	A.cross, shown = nil, nil
	-- on another continent (or a long walk that a ride saves): the boat, zeppelin or tram on your side first, and its landing
	-- once you are aboard
	A.ride, A.far, A.by, A.byFor = nil, nil, nil, nil              -- (far: the place itself, while the arrow leads to the ride there)
	if not target or detour and detour.body then A.aboard = nil end
	if A.aboard then
		A.far = target
		target, kind, A.cross = A.aboard.land, "spot", A.aboard.cross
	elseif target and NR.travel and NR.travel.crossing and not (detour and detour.body) then
		local c = NR.travel.crossing(target)
		if not c and plan and plan.kind == "away" and not plan.leg and plan.cross and plan.cross.row and plan.cross.row.same then c = plan.cross end
		if c then A.far, target, kind, A.cross, A.ride = target, c, "spot", c.name, c end
	end
	-- up on a mountain nobody can climb, or down from it: whoever sends you there first
	if target and not A.aboard and not (detour and detour.body) and NR.travel and NR.travel.sender then
		local s = NR.travel.sender(target)
		A.byFor = target
		if s then A.far, target, kind, A.cross, A.ride, A.by = A.far or target, s, "npc", s.name, nil, s end
	end
	if target and not A.aboard then
		local ent = A.wayTo(A.own and not A.cross and step or nil, target)
		if ent and ent.spot then target = ent                -- (you are there: only where exactly is known better)
		elseif ent then A.base, target, A.via, kind, A.into = target, ent, true, "spot", ent.gate and ent.into or nil end
	end
	A.kind = kind
	-- the first coming step that happens somewhere else
	after = nil
	if target and G.upcoming and G.route and G.route.steps and G.posOf then
		for _, j in ipairs(G.upcoming(4)) do
			local p = G.posOf(G.route.steps[j])
			if p and (p[1] ~= target[1] or math.abs(p[2] - target[2]) > 0.004 or math.abs(p[3] - target[3]) > 0.004) then
				after = { p[1], p[2], p[3] }
				break
			end
		end
	end
	A.pin(target)
	if not target or not NR.opt("arrow") or not NakisRoadWindow or not NakisRoadWindow:IsShown() then
		running = false
		if sub then sub:Hide() end
		if frame then frame:Hide() end
		return
	end
	if not frame then build() end
	if sub then
		if step and step.woven and not detour then
			sub:SetText("ready hand-in")
			sub:Show()
		else
			sub:Hide()
		end
	end
	extraOf = nil
	pace = NR.travel and NR.travel.speed and NR.travel.speed() or nil
	local _
	_, talkFull, talkShort = A.words(step)
	talkFull, talkShort = onWorld(talkFull), onWorld(talkShort)
	frame:Show()
	sayTask()
	A.showTalk()
	A.blind = nil
	if A.look() then
		if not running then
			running = true
			-- stopped and started again inside one tick: the waiting tick carries on, no second loop
			later(A.TICK)
		end
	else
		blind()
	end
	NR.tips.refresh()      -- the arrow's box, when it is up, names what the arrow leads to now
end

-- The game's own map pin on the step: the game's marker, and any addon that
-- follows the pin (BetterMaps' red route), lead where the card does. Set only when the
-- spot changes; a pin you placed yourself is left alone, and only our own pin is ever cleared.
local ours                   -- "map:x:y" of the pin we set, while it is still there
local function pinKey(m, x, y) return ("%d:%.3f:%.3f"):format(m, x, y) end
local function pinNow()
	local p = C_Map and C_Map.GetUserWaypoint and C_Map.GetUserWaypoint()
	if not p or not p.uiMapID or not p.position then return nil end
	return pinKey(p.uiMapID, p.position.x, p.position.y)
end
function A.pin(t)
	-- The game's map pin no longer follows the step.
	-- A pin an older build left behind is cleared once; one you placed yourself is never touched.
	if not (C_Map and C_Map.ClearUserWaypoint) then return end
	if ours == nil and NakisRoadChar then ours = NakisRoadChar.gamePin end
	if not ours then return end
	if pinNow() == ours then C_Map.ClearUserWaypoint() end
	ours = nil
	if NakisRoadChar then NakisRoadChar.gamePin = nil end
end

G.follow(function() A.aim() end)
NR.on("ZONE_CHANGED_NEW_AREA", A.aim)
NR.on("PLAYER_ENTERING_WORLD", A.aim)
