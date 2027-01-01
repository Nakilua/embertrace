-- Embertrace: the pull. What is close ahead, a good place to stop, where you left off and
-- what a sitting came to.
--   * the thread: a quest that is part of a chain shows how far along it you are, and
--     names the ending once it is close (never when the ending is only a guess)
--   * a slip of paper above the card, for three things, each said once:
--       "Where we left off"       when you log in
--       "A good place for a break"   after a long sitting, when a town stop is a few steps on
--       "The road so far"         when you sit down in an inn after a good stretch
--   * a gold split: beating your own best time for a level
-- The rules: it never asks you to stay. No streaks, no counting days away, no cliffhanger
-- at a stopping point, nothing random. One switch (Settings, "Notes along the way") turns
-- the slips off. Nothing here runs per frame; the slip's one timer is its own goodbye.

local _, NR = ...
if NR.twin then return end
local G = NR.guide
local P = {}
NR.pull = P

local clock = time or (os and os.time) or function() return 0 end
local function now() return GetTime and GetTime() or 0 end

-- ---------------------------------------------------------------- the thread
P.MIN_CHAIN = 3       -- chains this long or longer get a thread
P.NEAR = 3            -- the ending is named when it is this many quests away or fewer

local chains, chainsFor, chainsPace = {}, nil, nil

-- The quest's pickup step, when it is on this route and your pace keeps it.
local function onRoad(q)
	local a = G.about(q)
	if not a or G.paceCut(q) or G.classCut(a) then return nil end      -- (nor promises another class's quest)
	return a
end

-- How many quests follow q down its longest road, and which follower leads there.
local function depth(q, seen, memo)
	local m = memo[q]
	if m then return m[1], m[2] end
	local a = onRoad(q)
	local best, via = 0, nil
	if a and a.after then
		seen[q] = true
		for _, n in ipairs(a.after) do
			if not seen[n] and onRoad(n) then
				local d = 1 + depth(n, seen, memo)
				if d > best then best, via = d, n end
			end
		end
		seen[q] = nil
	end
	memo[q] = { best, via }
	return best, via
end

-- The chain a quest belongs to on this route: { list = { quest ids, first to last },
-- at = where this quest stands in it, last = the ending's pickup step, sure = the ending
-- is confirmed }. nil for a quest that stands alone or in a short chain.
function P.chain(q)
	local route = G.route
	if not (route and q and G.about) then return nil end
	local _, pace = G.pace()
	if chainsFor ~= route or chainsPace ~= pace then chains, chainsFor, chainsPace = {}, route, pace end
	local c = chains[q]
	if c == nil then
		c = false
		if G.about(q) then
			local list, seen, at = { q }, { [q] = true }, q
			while #list < 40 do                      -- back to where it starts
				local a, prev = G.about(at), nil
				for _, p in ipairs(a and a.pre or {}) do
					if not seen[p] and G.about(p) then prev = p break end
				end
				if not prev then break end
				table.insert(list, 1, prev)
				seen[prev], at = true, prev
			end
			local mine = #list
			local memo = {}
			at = q
			while #list < 60 do                      -- and on to where it ends
				local _, via = depth(at, seen, memo)
				if not via then break end
				list[#list + 1] = via
				seen[via], at = true, via
			end
			if #list >= P.MIN_CHAIN then
				local last = G.about(list[#list])
				c = { list = list, at = mine, last = last, sure = not last.guess, name = G.titleOf(last) }
				-- "The Corrupter, 2 of 5": quests that share one name already say where they stand
				if G.about(q).part and c.name == G.titleOf(G.about(q)) then c = false end
			end
		end
		chains[q] = c
	end
	return c or nil
end

-- What the card writes beside the thread, and whether that is news worth an accent.
function P.threadText(c)
	local left = #c.list - c.at
	if left == 0 then return "the end of this chain", true end
	if left <= P.NEAR then
		return ("%d more to %s"):format(left, c.sure and c.name or "the end of this chain"), true, ("%d more in this chain"):format(left)
	end
	-- "chain", said out: a bare "10 of 21" beside a bar read as the guide's steps
	-- (the short of it rides along third, for a card too narrow for the words)
	return ("chain %d of %d"):format(c.at, #c.list), false, ("%d of %d"):format(c.at, #c.list)
end

-- ---------------------------------------------------------------- the sitting
-- What this sitting has come to so far. Counted from events that fire anyway.
local sitting = { start = 0, steps = 0, handins = 0, levels = 0, moments = {} }
P.sitting = sitting

local WEIGHT = { gold = 3, chain = 2, zone = 2, level = 1 }
function P.moment(kind, text)
	local m = sitting.moments
	m[#m + 1] = { kind = kind, text = text, weight = WEIGHT[kind] or 1 }
end

-- The best thing that happened: the heaviest moment, the latest among equals.
function P.best()
	local best
	for _, m in ipairs(sitting.moments) do
		if not best or m.weight >= best.weight then best = m end
	end
	return best and best.text or nil
end

local function plural(n, one, many) return ("%d %s"):format(n, n == 1 and one or many) end

local function span(secs)
	local mins = math.floor(secs / 60 + 0.5)
	if mins < 60 then return plural(math.max(1, mins), "minute", "minutes") end
	local h, m = math.floor(mins / 60), mins % 60
	return plural(h, "hour", "hours") .. (m > 0 and (" " .. plural(m, "minute", "minutes")) or "")
end
P.span = span

-- One plain sentence: "14 steps, 3 hand-ins and 1 level in 42 minutes." nil when
-- nothing has happened yet.
function P.sentence()
	local parts = {}
	if sitting.steps > 0 then parts[#parts + 1] = plural(sitting.steps, "step", "steps") end
	if sitting.handins > 0 then parts[#parts + 1] = plural(sitting.handins, "hand-in", "hand-ins") end
	if sitting.levels > 0 then parts[#parts + 1] = plural(sitting.levels, "level", "levels") end
	if #parts == 0 then return nil end
	local text = parts[1]
	if #parts == 2 then text = parts[1] .. " and " .. parts[2]
	elseif #parts == 3 then text = parts[1] .. ", " .. parts[2] .. " and " .. parts[3] end
	return ("%s in %s."):format(text, span(now() - sitting.start))
end

-- ---------------------------------------------------------------- the small windows
-- The slip here, the party card, Look up, Nearest, the quick menu, the level-up card, the welcome
-- and the tips are one family: a soft body, the place you are in as a strip along the top that
-- melts into it, the title over the strip, rows of one height, one margin all round.
--   S.head(f, close, fn)     once: the strip, the title and (with fn) the x
--   S.paint(f, w, h, o)      each draw: o.map the place (else where you are), o.gold the title in gold,
--                            o.whole the whole view and not its strip, o.fy how far down to look,
--                            o.side and o.melt how strong the shade at the left, how tall the one below
--   S.under(f)               how far down the first line under the title starts
local S = { PAD = 16, TOP = 15, ROW = 28, STRIP = 66 }
NR.small = S

function S.head(f, close, fn)
	local K, D = NR.kit, NR.dusk
	f.pic = f:CreateTexture(nil, "BACKGROUND", nil, 1)
	f.pic:SetPoint("TOPLEFT")
	f.side = K.flat(f, "BACKGROUND", 2)                 -- a shade from the left, so the title reads
	f.side:SetPoint("TOPLEFT")
	f.melt = K.flat(f, "BACKGROUND", 3)                 -- and the ground coming up from below
	f.melt:SetPoint("BOTTOMLEFT", f.pic) f.melt:SetPoint("BOTTOMRIGHT", f.pic)
	D.round(f, f.pic, 10, "top")
	D.round(f, f.side, 10, "top")
	f.title = K.text(f, "title")
	f.title:SetPoint("TOPLEFT", S.PAD, -S.TOP)
	f.title:SetWordWrap(false)
	if fn then
		f.close = K.iconButton(f, "close", 14, close, fn)
		f.close.rest = "text"
	end
end

function S.paint(f, w, h, o)
	local K, D, skin = NR.kit, NR.dusk, NR.skin()
	h = h or S.STRIP
	K.frame(f, skin)
	local light, bg, framed = skin.light, skin.bg, skin.kind ~= "pln"
	-- leather and plate: the picture itself runs out, there is no plain ground to melt it into
	if framed and not rawget(f, "bare") then
		local bare = f:CreateTexture(nil, "BACKGROUND", nil, 1)
		bare:SetPoint("TOPLEFT", f.pic)
		D.cut(f, bare, "melt-head")
		D.round(f, bare, 10, "top")
		rawset(f, "bare", bare)
	end
	f.pic:SetShown(not framed)
	if rawget(f, "bare") then f.bare:SetShown(framed) end
	f.pic:SetSize(w, h)
	local pic = framed and f.bare or f.pic
	pic:SetSize(w, framed and math.floor(h * 1.12) or h)
	local map = o and o.map or (C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")) or nil
	local own = D.own(pic, skin.base, w, h, 0.62, 0.6)
	if not own then D.view(pic, map, w, h, not (o and o.whole), 0.5, o and o.fy or 0.3) end
	if own then          -- (as dark as its maker drew it)
	elseif light then pic:SetVertexColor(1, 0.97, 0.9, 1) elseif framed then pic:SetVertexColor(0.72, 0.72, 0.72, 1) end
	f.side:SetSize(light and w or w * 0.8, h)
	D.fade(f.side, "HORIZONTAL", bg, light and (o and o.whole and 0.4 or 1) or o and o.side or 0.72, bg, 0)
	f.melt:SetShown(not framed) f.side:SetShown(not framed)
	f.melt:SetHeight(math.floor(h * (o and o.melt or 0.62)))
	local tall = f:GetHeight() or 0                      -- (the window's ground darkens toward its foot: melt into it as it is there)
	local at = D.mix(bg, skin.bg2, tall > h and math.min(1, h / tall) or 0)
	D.fade(f.melt, "VERTICAL", at, 1, at, 0)
	K.ink(f.title, o and o.gold and skin.title or skin.text)
	if rawget(f, "close") then
		f.close:ClearAllPoints()
		f.close:SetPoint("CENTER", f, "TOPRIGHT", -S.PAD - 5, -math.floor(S.TOP + K.lineH(f.title) / 2 + 0.5))
		f.close:style(skin)
	end
	return skin
end

function S.under(f) return S.TOP + math.ceil(NR.kit.lineH(f.title)) end

-- How much of the screen is free over the card, clear of its tabs, and how much under it, in the card's own units.
S.GAP = 8
function S.free(win)
	local gap = S.GAP + ((NR.tabs and NR.tabs.rise) and NR.tabs.rise() or 0)
	local top, bottom, h = win.GetTop and win:GetTop(), win.GetBottom and win:GetBottom(), UIParent and UIParent.GetHeight and UIParent:GetHeight()
	if type(top) ~= "number" or type(bottom) ~= "number" or type(h) ~= "number" or h <= 0 then return math.huge, 0, gap end
	local k = (UIParent.GetEffectiveScale and UIParent:GetEffectiveScale() or 1) / (win.GetEffectiveScale and win:GetEffectiveScale() or 1)
	return h * k - top - gap, bottom - S.GAP, gap
end
-- Hung at the card, as wide as it is: over it, clear of its tabs, or under it. `by`: how much more it leaves free.
function S.hang(f, win, up, by)
	local _, _, gap = S.free(win)
	by = by or 0
	f:ClearAllPoints()
	if f.SetClampedToScreen then f:SetClampedToScreen(true) end
	if up then
		f:SetPoint("BOTTOMLEFT", win, "TOPLEFT", 0, gap + by)
		f:SetPoint("BOTTOMRIGHT", win, "TOPRIGHT", 0, gap + by)
	else
		f:SetPoint("TOPLEFT", win, "BOTTOMLEFT", 0, -S.GAP - by)
		f:SetPoint("TOPRIGHT", win, "BOTTOMRIGHT", 0, -S.GAP - by)
	end
end

-- What S.above has put at the card: { f, win, h = how tall, rank, up = over the card, by = how far past what else is there,
-- redo = looks at its own size again }. By rank, each keeps clear of the ones before it: your party's card (it stays for an
-- evening), then 1 Look up, 2 a slip or the level-up card, 3 the companion's line.
local stood = {}
S.LOOK, S.SLIP, S.LINE = 1, 2, 3
local function tall(f) local h = f and f.GetHeight and f:GetHeight() return type(h) == "number" and h or 0 end
-- Your party's open card: how much it takes, and whether over the card.
local function partyAt(f)
	local Y, p = NR.party, _G.NakisRoadParty
	if p and p ~= f and Y and Y.isOpen and Y.isOpen() then return tall(p) + S.GAP, Y.above == true end
	return 0, true
end
-- How much of that side is taken by what goes before `at` (with `alone`, your party's card left out), in the card's units.
local function taken(at, up, alone)
	local far, partyUp = partyAt(at[1])
	if alone or partyUp ~= up then far = 0 end
	for _, o in ipairs(stood) do
		if o[2] and o.rank < at.rank and o.up == up and o[1]:IsShown() then
			far = math.max(far, o.by + o.h * o.k + (o.rank == S.SLIP and 18 or S.GAP))
		end
	end
	return far
end
-- `stay`: it is open already and keeps its side as long as there is room for it (what you look at mustn't hop about
-- because the next step is a line longer).
local function put(at, stay)
	local f, win, was = at[1], at[2], at.up
	local over, under, gap = S.free(win)
	local mine, its = f.GetEffectiveScale and f:GetEffectiveScale() or 1, win.GetEffectiveScale and win:GetEffectiveScale() or 1
	local k = type(mine) == "number" and type(its) == "number" and its > 0 and mine / its or 1      -- (Look up and the companion's line don't grow with the card)
	local h = (at.h or 0) * k
	local first = not stay or was ~= false      -- the side asked first: over the card, or the one it is on
	local list = NR.party and NR.party.toList and NR.party.toList(win) or math.huge      -- (the rows of your target list are for clicking)
	local up, by
	for pass = 1, 3 do      -- clear of everything; on the target list; and as if your party's card weren't there
		for side = 1, 2 do
			local way = (side == 1) == first
			local t = taken(at, way, pass == 3)
			if up == nil and h + t <= (way and over or pass == 1 and math.min(under, list - S.GAP) or under) then up, by = way, t end
		end
		if up ~= nil then at.fits = pass == 1 break end
		if pass == 2 and h <= over + gap and taken(at, true) == 0 and taken(at, false) > 0 then up, by = true, 0 at.fits = false break end      -- (rather on the card's tabs than on your party's card)
	end
	if up == nil then      -- no room for it at all: where there is clearly more, else over the card
		if first then up = not (under > over + 40) else up = over > under + 40 end
		by, at.fits = at.rank == S.LINE and taken(at, up, true) or 0, false
	end
	at.up, at.by, at.k, at.h = up, by, k, at.h or 0
	S.hang(f, win, up, by / k)
	return up ~= was
end
-- Above the card, as wide as it is and clear of its tabs: where a slip, the level-up card, Look up and the companion's
-- line go. `h` is how tall it is: on a small screen the card starts so high that nothing fits over it, and then it goes
-- under the card (at 1920 x 1080 a new player saw only the foot of their first level-up card).
-- `rank`: S.SLIP when left out. Returns whether it is over the card, and whether there is room for all of it.
function S.above(f, win, h, rank, stay, redo)
	local at
	for _, a in ipairs(stood) do if a[1] == f then at = a end end
	if not at then
		at = { f }
		stood[#stood + 1] = at
		if f.HookScript then      -- (a gift may have something hanging there: S.below)
			f:HookScript("OnShow", function() NR.kit.breathe() end)
			f:HookScript("OnHide", function() S.again() NR.kit.breathe() end)      -- (and what had made room for it comes back)
		end
	end
	at[2], at.h, at.rank, at.redo = win, h, rank or S.SLIP, redo
	if put(at, stay) and f:IsShown() then NR.kit.breathe() end
	return at.up, at.fits
end
-- Not at the card any more.
function S.loose(f) for i = #stood, 1, -1 do if stood[i][1] == f then stood[i][2] = nil end end end
-- The card was moved or has another size, or your party's card or Look up came, went or grew: what stands there finds its place again.
function S.again()
	local other
	for rank = 1, S.LINE do
		for _, at in ipairs(stood) do
			if at.rank == rank and at[2] and at[1]:IsShown() and at[2]:IsShown() then
				local was = at.up
				if at.redo then at.redo() else put(at, true) end
				other = other or at.up ~= was
			end
		end
	end
	if other then NR.kit.breathe() end
end
-- Does something hang under the card now?
function S.below()
	local party, up = partyAt()
	if party > 0 and not up then return true end
	for _, at in ipairs(stood) do if at[2] and at.up == false and at[1]:IsShown() then return true end end
	return false
end
NR.window.onMoved(S.again)
NR.kit.onRefit(S.again)

-- ---------------------------------------------------------------- the slip
P.SHOW = 14           -- seconds a slip stays, unless you click it away sooner
local slip, shown = nil, 0

local function build()
	local K, win = NR.kit, NakisRoadWindow
	slip = CreateFrame("Button", "NakisRoadSlip", win)
	slip:SetFrameLevel((win.GetFrameLevel and win:GetFrameLevel() or 1) + 60)      -- (over your party's card, where there is no room beside it)
	S.head(slip)
	slip.title:SetPoint("RIGHT", -S.PAD, 0)
	slip.body = K.text(slip, "small")
	slip.body:SetPoint("TOPLEFT", slip.title, "BOTTOMLEFT", 0, -8)
	slip.body:SetPoint("RIGHT", -S.PAD, 0)
	slip.tail = K.text(slip, "note")
	slip.tail:SetPoint("TOPLEFT", slip.body, "BOTTOMLEFT", 0, -6)
	slip.tail:SetPoint("RIGHT", -S.PAD, 0)
	slip.arrive = K.arrive(slip, 0.3, 6, nil, true)
	slip:SetScript("OnClick", function(self) self:Hide() end)
	slip:SetScript("OnEnter", function(self) K.tip(self, "Click to put this away", "Settings has a switch for these notes.") end)
	slip:SetScript("OnLeave", K.hideTip)
	slip:Hide()
end

-- Is a slip up, and how tall? The companion's plate stands clear of it.
function P.slipHeight()
	if slip and slip:IsShown() then return (slip:GetHeight() or 0) + 18 end
	return 0
end

-- Shows a slip above the card. In chat instead when the card is hidden. Returns true if
-- it was said at all. `secs` keeps a short note up for less than the usual time.
function P.slip(title, body, tail, secs)
	if not NR.opt("asides") then return false end
	local win = NakisRoadWindow
	P.last = { title = title, body = body, tail = tail }
	if not (win and win:IsShown()) then
		NR.say(("%s: %s%s"):format(title, body, tail and (" " .. tail) or ""))
		return true
	end
	if not slip then build() end
	local K = NR.kit
	slip.title:SetText(title)
	slip.body:SetText(body)
	slip.tail:SetText(tail or "")
	S.above(slip, win)                                      -- (as wide as the card before its words are measured)
	local skin = S.paint(slip, win:GetWidth() or 300)
	K.ink(slip.body, skin.soft)
	K.ink(slip.tail, skin.sub)
	local h = S.under(slip) + 8 + (slip.body:GetStringHeight() or 14) + S.PAD
	if tail and tail ~= "" then h = h + (slip.tail:GetStringHeight() or 14) + 6 end
	slip:SetHeight(math.ceil(h))
	S.above(slip, win, math.ceil(h))
	local plate = NR.companion and NR.companion.plate
	if plate then plate:Hide() end                           -- one voice at a time
	slip:Show()
	slip.arrive()
	shown = shown + 1
	local mine = shown
	C_Timer.After(secs or P.SHOW, function() if shown == mine and slip then slip:Hide() end end)
	return true
end

NR.onSkin(function() if slip then slip:Hide() end end)

-- ---------------------------------------------------------------- where we left off
P.AWAY = 600          -- a /reload or a quick relog is not "coming back": say nothing

-- What the next thing to do is, in the card's own words.
local function nextUp()
	local step = not NR.atSixty and G.current()
	if not step then return nil end
	local W = NR.window
	if W and W.said and NakisRoadWindow and NakisRoadWindow:IsShown() then return W.said end   -- what the card says right now
	if W and W.headline then return W.headline(step) end
	return step.text
end

function P.remember()
	local c = NakisRoadChar
	if not c then return end
	local route = G.route
	c.stopped = route and { zone = route.name, at = clock(), sitting = P.sentence() } or nil
end

function P.welcome()
	local c = NakisRoadChar
	local left = c and c.stopped
	if not (left and G.route) or NR.atSixty then return false end
	if clock() - (left.at or 0) < P.AWAY then return false end
	c.stopped = nil                                         -- said once
	local n = #G.route.steps
	local done = math.max(0, n - (G.left or n))
	local body = ("%s, %d of %d steps done."):format(G.route.name, done, n)
	local up = nextUp()
	if up then body = body .. " Next: " .. up .. "." end
	local rested, max = GetXPExhaustion and GetXPExhaustion() or 0, UnitXPMax and UnitXPMax("player") or 0
	if rested and max > 0 and rested >= max * 0.5 then body = body .. " You are well rested, so this level will go fast." end
	return P.slip("Where you left off", body, left.sitting and ("Last time: " .. left.sitting) or nil)
end

-- ---------------------------------------------------------------- a good place to pause
P.REST_AFTER = 45 * 60     -- only after this long a sitting
P.REST_AGAIN = 60 * 60     -- and at most this often
P.REST_LOOK = 5            -- steps ahead it looks
P.REST_HUB = 2             -- hand-ins that make a stop worth calling a stopping point
local cuedAt

function P.restCue()
	local route = G.route
	if not (route and NR.opt("asides") and NR.browser) or NR.atSixty then return false end
	local t = now()
	if t - sitting.start < P.REST_AFTER or (cuedAt and t - cuedAt < P.REST_AGAIN) then return false end
	local here = NR.browser.stopOf(G.index)
	for k, j in ipairs(G.upcoming(P.REST_LOOK)) do
		local stop = NR.browser.stopOf(j)
		if stop and stop ~= here and stop.met then
			local hand = 0
			for _, i in ipairs(stop.steps) do
				local s = route.steps[i]
				if s.k == "turnin" and not G.stepDone(s) and not NakisRoadChar.skipped[i] and not G.blocked(s) then hand = hand + 1 end
			end
			if hand >= P.REST_HUB then
				cuedAt = t
				return P.slip("A good place for a break",
					("%s is %s away, and %s there."):format(NR.browser.stopName(stop), plural(k, "step", "steps"), plural(hand, "quest hands in", "quests hand in")),
					P.sentence() and ("So far: " .. P.sentence()) or nil)
			end
		end
	end
	return false
end

-- ---------------------------------------------------------------- the road so far
P.RECAP_AFTER = 20 * 60    -- a sitting this long ...
P.RECAP_STEPS = 5          -- ... with this much done is worth a line when you sit down
local recapAt

function P.recap(asked)
	local text = P.sentence()
	if not text then
		if asked then NR.say("nothing to show yet. You only just started playing.") end
		return false
	end
	local best = P.best()
	if asked then
		NR.say("the route so far: " .. text .. (best and (" " .. best) or ""))
		if not (NakisRoadWindow and NakisRoadWindow:IsShown() and NR.opt("asides")) then return true end
	end
	recapAt = now()
	return P.slip("The route so far", text, best)
end

NR.on("PLAYER_UPDATE_RESTING", function()
	if not (IsResting and IsResting()) then return end
	local t = now()
	if t - sitting.start < P.RECAP_AFTER or sitting.steps < P.RECAP_STEPS then return end
	if recapAt and t - recapAt < P.RECAP_AFTER then return end
	P.recap()
end)

-- ---------------------------------------------------------------- gold
-- Called by Splits when a level beats your best for it. `saved` is by how many seconds.
function P.gold(level, secs, saved)
	local S = NR.splits
	P.moment("gold", ("Level %d in %s: a new best, by %s!"):format(level, S.clock(secs), S.clock(saved)))
	if NR.window and NR.window.gold then NR.window.gold() end
end

-- ---------------------------------------------------------------- listening
NR.on("PLAYER_LOGIN", function()
	sitting.start = now()
	-- the guide picks its route and plans on login; say where we are once that has settled
	C_Timer.After(4, function() P.welcome() end)
end)
NR.on("PLAYER_LOGOUT", P.remember)

NR.on("QUEST_TURNED_IN", function(q)
	sitting.handins = sitting.handins + 1
	local c = q and P.chain(q)
	if c and c.list[#c.list] == q then P.moment("chain", ("You finished the %s chain, %d quests long."):format(c.name, #c.list)) end
end)

NR.on("PLAYER_LEVEL_UP", function(level)
	sitting.levels = sitting.levels + 1
	P.moment("level", ("You reached level %d."):format(level or (UnitLevel("player") or 0)))
end)

local lastStep, lastRoute, finished
G.follow(function()
	local step = G.current()
	if step ~= lastStep then
		if lastStep and G.route == lastRoute and G.stepDone(lastStep) then
			sitting.steps = sitting.steps + 1
			P.restCue()
		end
		lastStep, lastRoute = step, G.route
	end
	local _, i, n = G.current()
	if G.route and n > 0 and i > n and finished ~= G.route then
		finished = G.route
		P.moment("zone", ("You finished %s."):format(G.route.name))
	end
end)

local older = SlashCmdList.NAKISROAD
SlashCmdList.NAKISROAD = function(msg)
	local cmd = ((msg or ""):match("^%s*(%S*)") or ""):lower()
	if cmd == "recap" or cmd == "sofar" then P.recap(true)
	elseif older then older(msg) end
end
