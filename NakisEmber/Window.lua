-- Embertrace: the guide card, the route falling out of the place you are in.
--   header   the real place behind its name, your level and XP (rested shown), then the zone's own
--            line with a diamond wherever the route expects a level, the step you are on, your clock
--   route    one glowing line down the left with a stop for each step: the one you just left, the
--            one to do now (big: the goal and its count, who and where, how far, the other goals,
--            how to get there, and one quiet "why" (two lines at most) when the guide did something on its
--            own), then the stops coming up with how far each is; right-click one to skip
--   foot     one quiet line when something wants you (bags, a trainer, a craft ready,
--            hand-ins waiting), the rest in its tooltip, and the doors to the route book
-- It redraws only when something it shows has changed. Every piece is built once and
-- reused. Colours and shapes are Dusk.lua's and DuskKit.lua's, set again only when the theme changes.

local _, NR = ...
if NR.twin then return end
local G = NR.guide
local K = NR.kit
local D = NR.dusk
local W = {}
NR.window = W
-- What stands at the card, or keeps clear of it, looks again once it was dragged, resized or brought back. With `grew` it
-- stands where it stood and is only taller, shorter or of another size.
local movers = {}
function W.onMoved(fn) movers[#movers + 1] = fn end
local function moved(grew) for i = 1, #movers do movers[i](grew) end end

local WIDTH, NEXT_ROWS, BARS, GOALS = 300, 4, 7, 4      -- GOALS: how many open goals the card lists under the headline
-- the grip in the bottom-right corner: drag sideways for width, up or down for how many
-- coming steps are listed; both saved per character
local MIN_W, MAX_W, MAX_ROWS = 220, 960, 16
local LINE_X, TEXT_X, PAD = 18, 38, 16  -- the route's middle, where words start, and where everything ends in from the right
local BTN = 23                          -- the small marks stand this far apart
local function width() return math.max(MIN_W, math.min(MAX_W, (NakisRoadChar and NakisRoadChar.width) or WIDTH)) end
W.width = width
local function rowsWanted() return math.max(0, math.min(MAX_ROWS, (NakisRoadChar and NakisRoadChar.rows) or NEXT_ROWS)) end

local win, head, now, foot, nextRows, bars, links = nil, {}, {}, {}, {}, {}, {}
local pace = {}
W.parts = { head = head, now = now, foot = foot, rows = nextRows, bars = bars, links = links }   -- for the layout tests
local flat, paint, ink = K.flat, K.paint, K.ink

-- ---------------------------------------------------------------- measures
-- Every height is asked for as it is on the drawing, times the text size in Settings, and lands on
-- whole screen pixels: nothing sits between two rows of them at any scale.
local S, PX, LX, CARD = 1, 1, LINE_X, WIDTH     -- the text size, a pixel, the route's middle (on a pixel's middle), the card's width
local function u(n) return math.floor(n * S / PX + 0.5) * PX end
local function whole(n) return math.floor(n / PX + 0.5) * PX end
-- a size in whole pixels, odd or even as `like` is, so the one can sit truly on the other's middle
local function alike(n, like)
	local a, b = math.max(1, math.floor(n / PX + 0.5)), math.floor(like / PX + 0.5)
	if (a - b) % 2 ~= 0 then a = a + (n / PX > a and 1 or a > 1 and -1 or 1) end
	return a * PX
end
local function measure()
	S, PX, W.wideAt = K.sizeOf(100) / 100, K.px(win), width()
	CARD = whole(W.wideAt)
	local line = math.max(1, math.floor(2 / PX + 0.5))
	W.linePx = line * PX
	LX = (math.floor(LINE_X / PX) + (line % 2 == 1 and 0.5 or 0)) * PX
end
local function stopSize(n) return alike(n, W.linePx or PX) end
-- a coming row follows the text size in Settings
local function rowH() return math.floor(22 * K.sizeOf(100) / 100 + 0.5) end
W.rowH = rowH

-- how wide the words are, not how wide the game cut them
local function wide(fs) return (fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth()) or fs:GetStringWidth() or 0 end
-- One line of words on the middle of its row: `y` down `host`, `lh` high, from x to `right` in from its edge.
local function line(fs, host, x, y, lh, right)
	fs:ClearAllPoints()
	fs:SetWordWrap(false)
	fs:SetWidth(math.max(10, CARD - x - right))
	fs:SetPoint("LEFT", host, "TOPLEFT", x, -(y + lh / 2))
	return y + lh
end
-- Words that may take two lines or more, each `lh` high. Returns how far down they end.
local function para(fs, host, x, y, lh, right)
	local one = K.lineH(fs)
	fs:ClearAllPoints()
	fs:SetWordWrap(true)
	fs:SetWidth(math.max(10, CARD - x - right))
	fs:SetSpacing(math.max(0, lh - one))
	fs:SetPoint("TOPLEFT", host, "TOPLEFT", x, -(y + whole((lh - one) / 2)))
	return y + whole(math.max(lh, (fs:GetStringHeight() or one) + lh - one))
end

-- Kept for the side windows, which were written against the first card.
function W.textButton(parent, label, size, _, tipText, fn)
	return K.textButton(parent, label, size, "small", tipText, fn)
end

-- "Accept X from Y" -> "X", "from Y"; "Quest: thing" -> "Quest", "thing"
-- An objective as the game words it ("Kolkar Centaur slain: 3/8", "0/5 Carved Totem")
-- turned into what to do: a verb when the words or the type give one, the bare name, and
-- the count on its own.
function W.verb(text, kind)
	text = text or ""
	local figure = text:match("(%d+%s*/%s*%d+)")
	local name = NR.bare(text)
	local slain = NR.slain(name)
	if slain then return "Kill", slain, figure end
	-- (the game counts more than kills as "monster": "Speak with Illaya", "Kodos Tamed". Only its own word for a kill makes one.)
	if kind == "item" then return "Collect", name, figure end
	return nil, name, figure
end

-- The line for the step behind you: "Picked up Fresh Meat", "Handed in Fresh Meat", and for the work "Fresh Meat: done"
-- once all of it is; until then what was done of it. A name that ends in its own mark keeps it and loses the colon
-- ("Claim Rackmore's Treasure! done"). short: where that would be cut, never longer than the last of these.
function W.doneLine(step, short)
	local name, what = W.split(step)
	name = name or ""
	if step.k == "accept" then return (short and "Took " or "Picked up ") .. name end
	if step.k == "turnin" and not short then return "Handed in " .. name end
	if step.k == "do" and step.q and what and not G.handedIn(step.q) and NR.questLog.IsComplete and not NR.questLog.IsComplete(step.q) then
		name = select(2, W.verb(short and what:match("^[^,]+") or what)):gsub("^%l", string.upper)      -- (short: the first of its parts)
	end
	return name .. (name:find("[!?.]$") and " done" or ": done")
end

function W.split(step)
	local t = step.text or ""
	if step.gap then          -- nothing is open until a level: who to fight until then (Road.lua R.camp), for the note you are at
		local c = step == G.current() and NR.road and NR.road.camp and NR.road.camp(step)
		if not c then return ("No quests until %d"):format(step.gap), nil end      -- (short: it is the headline, on one line in every look)
		return ("New quests open at level %d"):format(step.gap), "Kill " .. c.name
	end
	if step.use then   -- a quest that starts from an item: say which, and what drops it
		local quest, item = t:match("^Accept (.-): kill ") or t:match("^Accept (.+)$"), step.thing or "the item that starts it"
		if quest then
			if not step.drop or (NR.itemCount(step.use) or 0) > 0 then return quest, "use " .. item .. " from your bags" end
			return quest, ("%s %s for %s"):format(step.loot and "loot" or "kill", (step.drop or {})[1] or "what drops", item)
		end
	end
	local quest, who = t:match("^Accept (.+) from (.+)$")
	if quest then return quest, (step.obj and "click " or "from ") .. who end
	quest = t:match("^Accept (.+)$")
	if quest then return quest, step.obj and "click it, right here" or "pick up" end
	quest, who = t:match("^Turn in (.+) to (.+)$")
	if quest then return quest, "hand in to " .. who end
	quest = t:match("^Turn in (.+)$")
	if quest then return quest, "hand in" end
	quest, who = G.halves(step)
	if quest then return quest, who end
	return t, nil
end

-- A name in the colour of what it is (Theme.lua NR.wordInk): quests gold, people and mobs blue,
-- items violet, places peach. Only the name is tinted; the words around it keep the line's ink.
function W.word(kind, text, pg)
	if not (text and text ~= "") then return text or "" end
	return NR.hex(NR.wordInk(kind, pg)) .. text .. "|r"
end
-- The tail of a step's line, its name tinted: "from Cork Gizelton", "hand in to Smeed",
-- "kill Raptors for Head", "use Sealed Letter from your bags", "Kolkar Centaur slain: 0/8".
local WHO_LEADS = {
	{ "^(from )(.+)$", "who" }, { "^(hand in to )(.+)$", "who" }, { "^(to )(.+)$", "who" },
	{ "^(click )(.+)$", "who" }, { "^(go to )(.+)$", "place" }, { "^(fly to )(.+)$", "place" },
}
function W.tintWho(who, pg)
	if not (who and who ~= "") then return who end
	local a, b = who:match("^(use )(.-) from your bags$")
	if a then return a .. W.word("item", b, pg) .. " from your bags" end
	local verb, mob, item = who:match("^(%a+) (.-) for (.+)$")
	if verb == "kill" or verb == "loot" then return verb .. " " .. W.word("who", mob, pg) .. " for " .. W.word("item", item, pg) end
	for _, l in ipairs(WHO_LEADS) do
		local lead, name = who:match(l[1])
		if lead and name ~= "it, right here" and name ~= "your log" and not name:find("|", 1, true) then return lead .. W.word(l[2], name, pg) end
	end
	local act, name = W.verb(who)
	if act == "Kill" and name ~= "" then
		local at = who:find(name, 1, true)
		if at then return who:sub(1, at - 1) .. W.word("who", name, pg) .. who:sub(at + #name) end
	end
	return who
end

-- The step as a thing to do, in a few words and without the live counts: what the slips
-- above the card say when they name it.
function W.headline(step)
	local quest, who = W.split(step)
	if step.k == "accept" then return "Pick up " .. quest end
	if step.k == "turnin" then return "Hand in " .. quest end
	if who then
		local act, name = W.verb(who)
		if name ~= "" then return (((act and act .. " " or "") .. name):gsub("^%l", string.upper)) end
	end
	return quest
end

-- The trail picked on the Rewards shelf colours the route: the theme's own inks, with its fire changed.
-- A green trail leaves the diamonds gold: a green one says hand in, or done.
local GOLD = { 1, 0.74, 0.4 }
function W.routeIn(skin, t)
	local B, L = skin.bg, { 1, 1, 1 }
	local own = t[2] > t[1] + 0.1 and t[2] > t[3] + 0.1 and W.routeIn(skin, GOLD) or nil
	if skin.light then          -- on a pale card a pale trail would be lost: deeper, and its colour fuller, so gold is not brown
		t = K.deepen(t, B, 2.6)
		local g, c = 0.3 * t[1] + 0.59 * t[2] + 0.11 * t[3], {}
		for i = 1, 3 do c[i] = math.max(0, math.min(1, g + (t[i] - g) * 1.6)) end
		t, L = c, c
	end
	return setmetatable({ accent = t, warm = D.mix(t, L, 0.3), lit = D.mix(t, L, 0.55), far = D.mix(t, B, 0.55), walk = D.mix(t, B, 0.3), deep = D.mix(t, B, 0.4), own = own }, { __index = skin })
end
local trailOf, trailTint, trailSkin
local function route(skin)
	local t = NR.embers and NR.embers.tint("trail")
	if not t then return skin end
	if trailOf ~= skin or trailTint ~= t then
		trailOf, trailTint, trailSkin = skin, t, W.routeIn(skin, t)
	end
	return trailSkin
end
W.route = route
function W.unit() return S end          -- one of the drawing's units, on the card as it stands

-- A capsule's fill, from one colour to another along it.
local function tone(cap, c1, c2, a)
	local p = cap.parts
	p[1]:SetVertexColor(c1[1], c1[2], c1[3], a or 1)
	D.fade(p[2], "HORIZONTAL", c1, a or 1, c2, a or 1)
	p[3]:SetVertexColor(c2[1], c2[2], c2[3], a or 1)
end

-- Where the header's pieces lie, in the drawing's own units; run when the theme, the text size or the
-- screen's scale changes. Everything is sized in whole pixels: a bead is odd where its bar is.
W.Y = { strip = 18.5, zone = 47.5, level = 67, xp = 65, route = 81, status = 88, body = 108, quiet = 80 }
W.YRoad = W.Y      -- (at 60 the head has places of its own: NakisEmber_Sixty/Card.lua)
local function layHead()
	if not (win and head.xp) then return end
	measure()
	local Y, met = W.Y, NR.skin().kind ~= "pln"
	local strip, inset = u(Y.strip + (met and 2 or 0)), met and 4 or 0
	head.stripY = strip
	head.mark:ClearAllPoints()
	head.mark:SetPoint("CENTER", win, "TOPLEFT", LINE_X + (met and 3 or 0), -strip)
	for k, b in ipairs(head.buttons) do
		b:ClearAllPoints()
		b:SetPoint("CENTER", win, "TOPRIGHT", -(19.5 + inset) - (k - 1) * BTN, -strip)
	end
	head.level:ClearAllPoints()
	head.level:SetPoint("CENTER", win, "TOPLEFT", LINE_X, -u(Y.level))
	local x, h = head.xp, whole(5 * math.max(1, S))
	x:ClearAllPoints()
	x:SetPoint("TOPLEFT", win, "TOPLEFT", TEXT_X, -u(Y.xp))
	x:SetPoint("TOPRIGHT", win, "TOPRIGHT", -PAD, -u(Y.xp))
	x:SetHeight(h)
	x.ends = h * 30 / 16
	x.trough:ends(x.ends)
	x.bead:SetSize(alike(8, h), alike(8, h))
	local r, rh = head.route, whole(2)
	r:ClearAllPoints()
	r:SetPoint("TOPLEFT", win, "TOPLEFT", TEXT_X, -u(Y.route))
	r:SetPoint("TOPRIGHT", win, "TOPRIGHT", -PAD, -u(Y.route))
	r:SetHeight(rh)
	local gem = alike(10, rh)
	local heart = gem - 2 * PX              -- an edge one pixel wide
	for _, t in ipairs(head.ticks) do t:SetSize(gem, gem) t.core:SetSize(heart, heart) end
	head.routeKnob:SetSize(alike(8, rh), alike(8, rh))
	x.reach() r.reach()
end
W.layHead = layHead

-- Sets every colour that doesn't change from draw to draw.
function W.style(skin)
	if (W.faded or 1) < 1 then W.fadeNow() end      -- (another look in the middle of a fight: it may need more of itself)
	if not win then return end
	skin = skin or NR.skin()
	local pg, way = D.page(), route(skin)
	local framed = skin.kind ~= "pln"
	D.card(win, skin)
	layHead()
	-- the picture of the place: melted by a shade into the card's ground, or by a mask onto leather and plate
	local s = win.scene
	W.sceneOf = nil                          -- (and fitted afresh at the next draw)
	-- the step to do lies on a sheet of paper, or in a well sunk in the plate, where the theme has one
	now.ground:SetShown(framed)
	if framed then K.sheet(now.ground, skin.base) end
	now.plate:SetShown(skin.key == "contrast")
	-- header
	ink(head.zone, skin.sky.name) ink(head.level, skin.text)
	ink(head.count, skin.sub) ink(head.eta, skin.soft) ink(head.pct, skin.sky.soft)
	local x = head.xp
	local night = skin.light and skin.trough or { D.mix(skin.xp, { 0, 0, 0 }, 0.84), 0.8 }
	if skin.light then x.trough:set(nil, night[1], night[2], night[3], night[4]) else x.trough:set(nil, night[1][1], night[1][2], night[1][3], night[2]) end
	x.rest:set(nil, skin.restFill[1], skin.restFill[2], skin.restFill[3], skin.restFill[4] or 0.4)
	tone(x.fill, skin.xpLit, skin.xp)
	paint(x.bead, skin.xpBead) paint(x.halo, skin.xpLit, skin.light and 0 or 0.7)
	local r = head.route
	paint(r.trough, skin.line, 0.17)
	D.fade(r.fill, "HORIZONTAL", way.deep, 1, way.accent, 1)
	paint(head.routeKnob, way.lit) paint(head.routeGlow, way.accent, skin.light and 0 or 0.8)
	W.markInks = { edge = D.mix(skin.line, skin.accent, 0.35), heart = skin.hollow, lit = (way.own or way).warm }
	-- the step to do
	now.lamp:SetShown(skin.kind == "pln" and skin.key ~= "contrast" and not skin.light)
	paint(now.lamp, way.accent, 0.23)
	ink(now.title, pg.text) ink(now.sub, pg.soft) ink(now.count, pg.words.quest)
	ink(now.yards, pg.text) ink(now.walk, pg.sub)
	ink(now.why, pg.sub) ink(now.after, pg.sub) ink(now.campHead, pg.dim)
	ink(now.travel, pg.soft) paint(now.travelIcon, pg.warm) paint(now.branch, pg.warm, 0.33)
	for _, l in ipairs(now.legs) do ink(l, pg.sub) end
	for _, fs in ipairs(now.words) do fs:SetShadowColor(0, 0, 0, pg.light and 0 or 0.7) end
	for _, b in ipairs(now.marks) do b:style(skin) end
	-- the stop behind you, the ones to come, the foot
	ink(now.prev, skin.sub)
	for _, w in ipairs(nextRows) do ink(w.far, skin.dim) paint(w.hover, skin.accent, 0.1) end
	D.rule(foot.rule, skin, 0.17)
	W.wantInk()
	paint(win.grip.icon, skin.soft, 0.5)
	W.flyFor = nil                           -- the flight's inks are set again at its next draw
end
NR.onSkin(W.style)

-- Anything on the card that listens to the mouse still lets you drag the card by it.
local function drags(f)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", function() if not NR.opt("lock") then win:StartMoving() end end)
	f:SetScript("OnDragStop", function() win:GetScript("OnDragStop")(win) end)
	return f
end
-- Words on the step to do: they may lie on paper, so W.style sees to their shadow.
local function word(parent, role, justify)
	local fs = K.text(parent, role, "OVERLAY", justify)
	fs:SetWordWrap(false)
	now.words[#now.words + 1] = fs
	return fs
end
local function mark(parent, glyph, tipText, fn)
	local b = K.iconButton(parent, glyph, 15, tipText, fn)
	b.sheet, b.rest = true, "soft"
	b:SetSize(20, 20)
	if parent == now.box then rawset(b, "by", win) end      -- its words stand over the card, never on the step you are reading
	now.marks[#now.marks + 1] = b
	return b
end

-- What the XP bar is worth, in words: the figures the header has no room for.
local function xpBox(b)
	local xp, max = UnitXP and UnitXP("player") or 0, math.max(1, UnitXPMax and UnitXPMax("player") or 1)
	local rested = GetXPExhaustion and GetXPExhaustion() or 0
	local lv = UnitLevel("player") or 1
	if lv >= ((NR.splits and NR.splits.CAP) or 60) then      -- there is no level after it
		b.title(("Level %d"):format(lv))
		b.line("You are at the top level!")
		return
	end
	b.title(("Level %d, %d%% of the way to %d"):format(lv, math.floor(xp / max * 100), lv + 1))
	b.line(("%s of %s experience (XP)"):format(NR.big(xp), NR.big(max)))
	local SP = NR.splits
	local rate, mins = SP and SP.rate and SP.rate(), SP and SP.toLevel and SP.toLevel()
	if rate and mins then
		b.line(("%s XP an hour, level %d in about %s"):format(SP.short(rate), lv + 1, mins >= 90 and ("%.1f hours"):format(mins / 60) or ("%d min"):format(math.max(1, math.floor(mins + 0.5)))))
	end
	if rested and rested > 0 then b.line(("You're rested. Enemies give double XP for the next %s XP. You rest in inns and cities, also while you're logged out."):format(NR.big(rested)), "quiet") end
end
function W.xpTip(owner) NR.tips.box(owner, xpBox, "ANCHOR_TOP") end

local function build()
	win = CreateFrame("Frame", "NakisRoadWindow", UIParent)
	rawset(win, "textScaled", true)   -- its words follow the text size in Settings (K.text)
	win:SetSize(width(), 150)
	win:SetPoint("CENTER", UIParent, "CENTER", 360, 120)
	win:SetClampedToScreen(true)
	win:SetMovable(true)
	win:EnableMouse(true)
	win:RegisterForDrag("LeftButton")
	-- back on screen (the interface shown again after Alt+Z): the live numbers start again
	if win.HookScript then win:HookScript("OnShow", function() if W.live then W.live() end moved() end) end
	win:SetScript("OnDragStart", function(self) if not NR.opt("lock") then self:StartMoving() end end)
	win:SetScript("OnDragStop", NR.timed(function(self)
		self:StopMovingOrSizing()
		local point, _, rel, x, y = self:GetPoint()
		NakisRoadChar.window = { point, rel, x, y }
		if NR.arrow and NR.arrow.recheck then NR.arrow.recheck() end      -- the arrow's words stay clear of where the card now is
		moved()
	end))
	local saved = NakisRoadChar.window
	if saved then
		win:ClearAllPoints()
		win:SetPoint(saved[1], UIParent, saved[2], saved[3], saved[4])
	end
	local lv = win:GetFrameLevel() or 1
	now.words, now.marks = {}, {}


	-- resize grip
	local grip = CreateFrame("Button", "NakisRoadGrip", win)
	win.grip = grip
	grip:SetSize(14, 14)
	grip:SetPoint("BOTTOMRIGHT", -1, 1)
	grip.icon = K.glyph(grip, "grip", 12, "ARTWORK")
	grip.icon:SetPoint("CENTER")
	grip:SetScript("OnMouseDown", function(self)
		if NR.opt("lock") or not GetCursorPosition then return end
		local x, y = GetCursorPosition()
		local scale = win:GetEffectiveScale() or 1
		-- pin the top-left corner while you drag, so the window grows down under the cursor
		-- instead of out from its middle
		local left, top = win:GetLeft(), win:GetTop()
		if left and top then
			win:ClearAllPoints()
			win:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
			NakisRoadChar.window = { "TOPLEFT", "BOTTOMLEFT", left, top }
		end
		self.from = { x / scale, y / scale, width(), NR.opt("compact") and 0 or rowsWanted() }
		self:SetScript("OnUpdate", function()
			local cx, cy = GetCursorPosition()
			cx, cy = cx / scale, cy / scale
			local f = self.from
			if not f then return end
			NakisRoadChar.width = math.floor(math.max(MIN_W, math.min(MAX_W, f[3] + cx - f[1])) + 0.5)
			local rows = math.max(0, math.min(MAX_ROWS, f[4] + math.floor((f[2] - cy) / rowH() + 0.5)))
			NakisRoadChar.rows = rows
			-- pulling it longer brings the coming steps back if the card was compact
			if rows > 0 and NR.opt("compact") then NR.setOpt("compact", false) end
			win:SetWidth(NakisRoadChar.width)
			W.draw()
		end)
	end)
	grip:SetScript("OnMouseUp", function(self)
		local was = rawget(self, "from")
		self:SetScript("OnUpdate", nil)
		self.from = nil
		if was then moved() end
	end)
	grip:SetScript("OnEnter", function(self)
		K.tip(self, "Drag sideways to resize. Drag up or down to change how many steps you see.", "Right-click: back to the usual size.", "ANCHOR_RIGHT")
	end)
	grip:SetScript("OnLeave", K.hideTip)
	grip:RegisterForClicks("RightButtonUp")
	grip:SetScript("OnClick", function()
		NakisRoadChar.width, NakisRoadChar.rows = nil, nil
		win:SetWidth(width())
		W.draw()
		moved()
	end)

	-- the place you are in, across the card's head, its upper corners cut to the card's
	win.scene = D.scene(win, "BACKGROUND", -4, "veil", 10, "top")
	win.scene.pic:SetPoint("TOPLEFT") win.scene.pic:SetPoint("TOPRIGHT")

	local function steps()          -- the icon and the word below; a dungeon on the card: its own page, not the zone's steps
		local dg = W.dungeonStop and NR.tabs and NR.tabs.dungeon()
		if NR.book then NR.book.peek(dg and "dungeons" or NR.atSixty and "sixty" or "steps", dg and dg.d.id) end
	end
	-- header, first row: the ember, this hour's gold, and the card's own controls
	head.mark = K.ember(win, 25, "ARTWORK", true)      -- still, and alive while you point at it
	head.buttons = {
		K.iconButton(win, "close", 14.5, "Hide the card. The ember by the minimap brings it back.", function()
			NakisRoadChar.hidden = true
			W.draw()
			if NR.pins then NR.pins.forget() end
			if NakisRoadSettings.saidHide then return end      -- the first time ever: where it went
			NakisRoadSettings.saidHide = true
			NR.say(NakisRoadSettings.miniOff and "Card hidden. Type /ember show to bring it back." or "Card hidden. Click the ember by the minimap to bring it back.")
		end),
		K.iconButton(win, "sliders", 14.5, "Settings. Right-click for a short menu with the most useful switches", function(self, button)
			if button == "RightButton" and NR.polish then NR.polish.menu(self) elseif NR.book then NR.book.peek("settings") end
		end),
		K.iconButton(win, "fold", 14.5, "Make the card small, with only your current step", function() NR.setOpt("compact", not NR.opt("compact")) end),
		K.iconButton(win, "steps", 14.5, "See every step of this guide", steps),
		K.iconButton(win, "guides", 14.5, "Open or close the book. Dungeons, professions, gear and everything else is in there.", function() if NR.book then NR.book.toggle() end end),
	}
	head.buttons[2]:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	for _, b in ipairs(head.buttons) do
		b.rest = "soft"
		b.halo = b:CreateTexture(nil, "HIGHLIGHT")      -- a soft light under the pointer: the game itself shows and hides this layer
		b.halo:SetTexture(D.ART .. "glow")
		b.halo:SetPoint("CENTER") b.halo:SetSize(30, 30)
		local plain = b.style
		function b:style(skin)
			plain(self, skin)
			local c = (skin or NR.skin()).accent
			self.halo:SetVertexColor(c[1], c[2], c[3], 0.5)
		end
		b:style(NR.skin())
	end
	-- right-click the title strip: the nearest repair, vendor, trainer, mailbox, inn and flight master (Nearest.lua)
	win:SetScript("OnMouseUp", function(self, button)
		if button ~= "RightButton" or not (NR.nearest and NR.nearest.menu and GetCursorPosition) then return end
		local _, cy = GetCursorPosition()
		local top, s = self:GetTop(), self:GetEffectiveScale()
		if cy and top and s and s > 0 and top - cy / s <= u(W.Y.xp) then NR.nearest.menu(self) end
	end)

	-- second row: the place's name, and how far through the level you are
	head.zone = K.text(win, "zone")
	head.zone:SetWordWrap(false)
	head.pct = K.text(win, "numSmall", "OVERLAY", "RIGHT")
	head.pct:SetWordWrap(false)

	-- the XP: a slim capsule, rested a ghost of it running on past the bead
	head.level = K.text(win, "level", "OVERLAY", "CENTER")
	local x = CreateFrame("StatusBar", nil, win)      -- (it only holds the figure, so it can ease along: the capsules are the bar)
	head.xp = x
	x:SetStatusBarTexture(K.WHITE) x:SetStatusBarColor(0, 0, 0, 0)
	x:SetMinMaxValues(0, 1) x:SetValue(0)
	x:SetHeight(5)
	local BAR = K.ART .. "dusk-bar"
	x.trough = K.capsule(x, 9, "BACKGROUND", 1):set(BAR)
	x.restHold = CreateFrame("Frame", nil, x)
	x.hold = CreateFrame("Frame", nil, x)
	for k, h in ipairs({ x.restHold, x.hold }) do
		h:SetPoint("TOPLEFT") h:SetPoint("BOTTOMLEFT")
		h:SetFrameLevel(lv + 1 + k)
	end
	x.rest = K.capsule(x.restHold, 9, "ARTWORK", 0):set(BAR)
	x.fill = K.capsule(x.hold, 9, "ARTWORK", 1):set(BAR)
	x.over = CreateFrame("Frame", nil, win)             -- the bead and its light, over the bar's end
	x.over:SetAllPoints(x)
	x.over:SetFrameLevel(lv + 4)
	x.bead = D.mark(x.over, "bead", 8, "OVERLAY", 2)
	x.halo = x.over:CreateTexture(nil, "OVERLAY", nil, 1)
	x.halo:SetTexture(D.ART .. "glow")
	x.halo:SetSize(26, 26)
	x.halo:SetPoint("CENTER", x.bead, "CENTER", 0, 0)
	-- the capsule follows the value as it glides
	function x.reach(v)
		local w = x:GetWidth() or 0
		local n = math.max(0, math.min(1, v or x:GetValue() or 0))
		local at = whole(w * n)
		local e = x.ends or 9
		x.hold:SetWidth(math.max(PX, at))
		x.fill:ends(math.min(e, at / 2))
		x.hold:SetShown(at > PX)
		local r = math.min(1, n + (rawget(x, "restFrac") or 0))
		x.restHold:SetWidth(math.max(PX, whole(w * r)))
		x.rest:ends(math.min(e, w * r / 2))
		x.restHold:SetShown(r > n + 0.004)
		x.bead:ClearAllPoints()
		x.bead:SetPoint("CENTER", x, "LEFT", at, 0)
	end
	x:SetScript("OnValueChanged", function(_, v) x.reach(v) end)
	x:SetScript("OnSizeChanged", function() x.reach() end)
	-- a gold split: a sheen crosses the bar once (W.gold)
	x.sheenHold = CreateFrame("Frame", nil, x)
	x.sheenHold:SetAllPoints(x)
	x.sheenHold:SetFrameLevel(lv + 4)
	if x.sheenHold.SetClipsChildren then pcall(x.sheenHold.SetClipsChildren, x.sheenHold, true) end
	x.sheen = x.sheenHold:CreateTexture(nil, "OVERLAY")
	x.sheen:SetTexture(D.ART .. "glow")
	x.sheen:SetSize(64, 64)
	x.sheen:SetPoint("CENTER", x, "LEFT", 0, 0)
	x.sheen:SetVertexColor(1, 0.84, 0.36)
	x.sheen:SetAlpha(0)
	if x.sheen.SetBlendMode then x.sheen:SetBlendMode("ADD") end
	x.sweep = K.anim(x.sheen, function(g)
		if g.SetToFinalAlpha then g:SetToFinalAlpha(true) end
		local go = g:CreateAnimation("Translation")
		go:SetDuration(0.9)
		go:SetSmoothing("IN_OUT")
		x.sweepGo = go
		local up = g:CreateAnimation("Alpha")
		up:SetFromAlpha(0) up:SetToAlpha(0.9) up:SetDuration(0.2)
		local down = g:CreateAnimation("Alpha")
		down:SetFromAlpha(0.9) down:SetToAlpha(0) down:SetStartDelay(0.5) down:SetDuration(0.4)
	end)
	x.hit = drags(CreateFrame("Frame", nil, win))
	x.hit:SetPoint("TOPLEFT", x, "TOPLEFT", -TEXT_X + 4, 6) x.hit:SetPoint("BOTTOMRIGHT", x, "BOTTOMRIGHT", 0, -4)
	x.hit:EnableMouse(true)
	x.hit:SetScript("OnEnter", function(self) W.xpTip(self) end)
	x.hit:SetScript("OnLeave", K.hideTip)

	-- the zone's own line: a small diamond where the route expects each new level, a bead where you are
	local r = CreateFrame("StatusBar", nil, win)
	head.route = r
	r:SetStatusBarTexture(K.WHITE) r:SetStatusBarColor(0, 0, 0, 0)
	r:SetMinMaxValues(0, 1) r:SetValue(0)
	r:SetHeight(2)
	r.trough = flat(r, "BACKGROUND")
	r.trough:SetAllPoints()
	r.fill = flat(r, "ARTWORK")
	r.fill:SetPoint("TOPLEFT") r.fill:SetPoint("BOTTOMLEFT")
	head.tickFrame = CreateFrame("Frame", nil, win)
	head.tickFrame:SetAllPoints(win)
	head.tickFrame:SetFrameLevel(lv + 3)
	head.ticks = {}
	for i = 1, 6 do
		local t = head.tickFrame:CreateTexture(nil, "OVERLAY", nil, 2)       -- the diamond's edge
		D.shape(t, "ring", 10)
		t.core = head.tickFrame:CreateTexture(nil, "OVERLAY", nil, 1)     -- and its heart
		D.shape(t.core, "gem", 8)
		t.core:SetPoint("CENTER", t, "CENTER", 0, 0)
		t:Hide() t.core:Hide()
		head.ticks[i] = t
	end
	head.routeKnob = D.mark(head.tickFrame, "bead", 8, "OVERLAY", 4)
	head.routeGlow = head.tickFrame:CreateTexture(nil, "OVERLAY", nil, 3)
	head.routeGlow:SetTexture(D.ART .. "glow")
	head.routeGlow:SetSize(24, 24)
	head.routeGlow:SetPoint("CENTER", head.routeKnob, "CENTER", 0, 0)
	function r.reach(v)
		local at = whole((r:GetWidth() or 0) * math.max(0, math.min(1, v or r:GetValue() or 0)))
		r.fill:SetWidth(math.max(PX, at))
		r.fill:SetShown(at >= PX)
		head.routeKnob:ClearAllPoints()
		head.routeKnob:SetPoint("CENTER", r, "LEFT", at, 0)
	end
	r:SetScript("OnValueChanged", function(_, v) r.reach(v) end)
	r:SetScript("OnSizeChanged", function() r.reach() end)
	head.over = drags(CreateFrame("Frame", nil, win))     -- a taller target than a 2 px line
	head.over:SetPoint("TOPLEFT", r, "TOPLEFT", 0, 5)
	head.over:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", 0, -5)
	head.over:EnableMouse(true)
	head.over:SetScript("OnEnter", function(self) W.routeTip(self) end)
	head.over:SetScript("OnLeave", K.hideTip)
	-- last row: the step you are on, your level against the route's, your clock
	head.count = K.text(win, "status")
	head.chip = K.text(win, "status")
	head.eta = K.text(win, "status", "OVERLAY", "RIGHT")
	for _, fs in ipairs({ head.count, head.chip, head.eta }) do fs:SetWordWrap(false) end
	W.headParts = { r, head.tickFrame, head.count, head.chip, head.eta }      -- what Quiet puts away
	K.onRemeasure(layHead)

	-- the route itself: one line, and the light behind the step to do
	now.ground = CreateFrame("Frame", nil, win)
	now.ground:SetFrameLevel(lv + 1)
	now.plate = flat(win, "BORDER", 0)
	now.plate:SetVertexColor(0.12, 0.12, 0.12, 1)
	win.way = CreateFrame("Frame", nil, win)
	win.way:SetAllPoints()
	win.way:SetFrameLevel(lv + 2)
	now.lamp = D.lamp(win.way, 141, 92, "BORDER", 1)         -- its left part lies off the card: only what is on it is drawn
	now.lamp:SetTexCoord(109 / 250, 1, 0, 1)
	links.route = D.route(win.way, "BORDER", 3)
	links.grown, links.nodes = D.garland(win.way), {}          -- what a worn trail grows along it (Embers.lua)

	-- the stop you just left, on a frame above the line
	local back = CreateFrame("Frame", nil, win)
	links.back = back
	back:SetAllPoints()
	back:SetFrameLevel(lv + 3)
	now.prevNode = back:CreateTexture(nil, "ARTWORK")
	now.prev = K.text(back, "note")
	now.prev:SetWordWrap(false)

	-- the step to do now
	now.box = drags(CreateFrame("Frame", nil, win))
	now.box:SetFrameLevel(lv + 3)
	now.box:EnableMouse(true)
	local function stepBox(b)
		if W.dungeonStop then return NR.dungeon.stepTip(b, W.dungeonStop) end      -- a dungeon's step, not the zone's
		local s = G.current()
		if not s then return end
		W.needsLines(b, s)
		b.line(W.whyFull, "quiet")     -- the quiet line, whole
	end
	now.box:SetScript("OnEnter", function(self) NR.tips.box(self, stepBox, "ANCHOR_LEFT") end)
	now.box:SetScript("OnLeave", K.hideTip)
	now.node = D.now(now.box)
	now.node.lamp:ClearAllPoints()
	now.node.lamp:SetPoint("LEFT", now.node.gem, "CENTER", -LINE_X, 0)      -- (its light stops at the card's edge)
	now.node.lamp:SetSize(LINE_X + 25, 50)
	now.node.lamp:SetTexCoord((25 - LINE_X) / 50, 1, 0, 1)
	now.next = now.box:CreateTexture(nil, "ARTWORK")          -- in the air, or with a zone done: the step waits as a quiet stop
	now.next:Hide()
	now.title = word(now.box, "step")
	now.count = word(now.box, "numBig", "RIGHT")
	now.sub = word(now.box, "small")
	now.yards = word(now.box, "yards")
	now.walk = word(now.box, "small")
	now.why = word(now.box, "note")
	now.after = word(now.box, "small")
	-- the thread: how far along its chain a quest is (Pull.lua works out the chain)
	now.thread = { line = flat(now.box, "ARTWORK"), fill = flat(now.box, "ARTWORK", 1), here = D.mark(now.box, "ring", 11, "ARTWORK", 3),
		dot = D.mark(now.box, "bead", 5, "ARTWORK", 4), finish = D.mark(now.box, "open", 10, "ARTWORK", 3), text = word(now.box, "tiny") }
	K.thin(now.thread.line, "h", 1) K.thin(now.thread.fill, "h", 1.5)
	now.campHead = word(now.box, "tiny")
	now.campHead:Hide()
	local function campBox(b, self)
		local done = rawget(self, "doneList")
		if done then             -- the folded "2 done" line: what they were
			b.title("Done")
			for _, t in ipairs(done) do b.line(t, "good") end
			return
		end
		local info = rawget(self, "campInfo")
		if not info then return end
		b.title(info.title or "Same spot")
		local line = info.shared and "These enemies count for both quests."
			or ("Same spot (%d yd). Finish this one before you head out."):format(math.max(10, math.floor((info.dist or 0) / 10 + 0.5) * 10))
		b.line(line)
		if info.kind == "item" and not info.done then
			b.line(W.dropHint(info.q, info.objIndex, info.have, info.need), "quiet")
		end
	end
	local function campBarEnter(self) NR.tips.box(self, campBox, "ANCHOR_RIGHT") end
	local function campBarLeave(self) NR.tips.hide(self) end
	-- the goals: a small open diamond, the words, the live count; a done one is ticked
	for i = 1, BARS do
		local b = CreateFrame("Frame", nil, now.box)
		b.mark = D.mark(b, "goal", 9, "ARTWORK")
		b.text = word(b, "small")
		b.right = word(b, "num", "RIGHT")
		b:EnableMouse(false)
		b:SetScript("OnEnter", campBarEnter)
		b:SetScript("OnLeave", campBarLeave)
		b:Hide()
		bars[i] = b
	end
	now.travelIcon = K.glyph(now.box, "travel", 14, "ARTWORK")
	now.travel = word(now.box, "small")
	now.travelHit = CreateFrame("Frame", nil, now.box)
	now.travelHit:EnableMouse(true)
	local function travelBox(b)
		local T = NR.travel
		local lines = T and T.tipLines and T.tipLines(T.plan)
		if not (lines and #lines > 1) then return end
		b.plain(lines[1])
		for k = 2, #lines do b.line(lines[k]) end
	end
	now.travelHit:SetScript("OnEnter", function(self) NR.tips.box(self, travelBox, "ANCHOR_RIGHT") end)
	now.travelHit:SetScript("OnLeave", function(self) NR.tips.hide(self) end)
	now.travelHit:Hide()
	-- the way there, leg by leg, beside a fine line down from the travel mark
	now.branch = flat(now.box, "ARTWORK")
	K.thin(now.branch, "w", 1)
	now.branch:Hide()
	now.legs = {}
	for i = 1, 4 do now.legs[i] = word(now.box, "small") end      -- three legs and one aside
	-- "While you're here" (Near.lua): a small lit inset, its name and how far above, the thing to do
	-- under it; click it for the arrow, the x to wave it off
	local near = drags(CreateFrame("Button", nil, now.box))
	now.near = near
	near.bg = flat(near, "BACKGROUND")
	near.bg:SetAllPoints()
	near.edge = flat(near, "BORDER")
	near.edge:SetPoint("TOPLEFT") near.edge:SetPoint("BOTTOMLEFT")
	K.thin(near.edge, "w", 2)
	near.label = word(near, "small")
	near.far = word(near, "small", "RIGHT")
	near.text = word(near, "small")
	near.close = mark(near, "close", "Not now. You won't see this one again until you next log in.", function() if NR.near then NR.near.wave() end end)
	near.close.rest = "sub"
	near.close.icon:SetSize(11, 11)
	near:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	near:SetScript("OnClick", NR.timed(function(self, button)
		local p = NR.near and NR.near.pick
		if button == "RightButton" and p and p.kind == "zone" then W.zoneMenu(self) return end
		if p and (p.kind == "ask" or p.kind == "why" or p.kind == "dungeon" or p.kind == "trip") then return end      -- their own two words answer them, never a stray click on the box
		if NR.near then NR.near.go() end
	end))
	-- (written from the live pick, so a redraw under the pointer never leaves it speaking of the last one)
	local function nearBox(b)
		local p = NR.near and NR.near.pick
		if p and p.kind == "zone" and p.zone then
			local z = p.zone
			b.line(W.zoneList(), "quiet")
			b.does("Click", ("open the %s guide."):format(z.route.name))
			b.does("Right-click", "pick another zone.")
			return
		end
		if p and p.kind == "pace" then
			b.line(("To switch back to %s, change Pace in Settings. This affects all characters."):format(p.was or "Balanced"), "quiet")
			b.does("Click", "switch to Speed. You only get the quick quests then, so you level faster.")
			return
		end
		if p and p.kind == "mine" then
			b.line("Right now you only see the quests you already carry, nearest first. You can also type /ember mine to switch.", "quiet")
			b.does("Click", "show the whole route, including new quests.")
			return
		end
		if p and p.kind == "own" then
			b.does("Click", "see only the quests in your log, nearest first. No new ones to pick up.")
			b.line("The whole route comes back when they are done, or when you click again.", "hint")
			return
		end
		if p and p.kind == "dungeon" then
			local text, more = NR.dungeon.offerTip(p.dungeon)
			b.plain(text)
			b.line(more, "quiet")
			return
		end
		if p and (p.kind == "trip" or p.kind == "tour") then
			local text, more = NR.near.tip(p)
			b.plain(text)
			b.line(more, "quiet")
			return
		end
		if p and p.kind == "why" then
			local text, more = NR.near.tip(p)
			b.plain(text)
			b.line(more, "quiet")
			return
		end
		if p and p.kind == "ask" then
			b.title(p.what == "elite" and "Elite quest: do it or skip it" or "Escort quest: do it or skip it")
			b.line(p.what == "elite" and ("%s is elite. That means much stronger than a normal enemy. Bring a friend or two, or skip it and come back later."):format(p.elite or "Its target")
				or "You walk along with somebody and keep them alive. It's slow, and if they die you have to start over.")
			return
		end
		if p and p.kind == "low" then
			local _, list = G.lowOffer()
			local saves = G.lowSaves and G.lowSaves()
			local more = saves and ("You've outgrown this part, so it gives less experience now. Skipping saves about %d min."):format(saves) or nil
			b.line(more, "quiet")
			if p.one then b.does("Click", "skip this quest. The < on the card brings it back.") return end
			-- each name once (the parts of a chain share theirs); "more" counts the quests not named
			local names, seen, named = {}, {}, 0
			for _, s in ipairs(list or {}) do
				local name = G.titleOf(s)
				if seen[name] then named = named + 1
				elseif #names < 6 then
					seen[name], named = true, named + 1
					names[#names + 1] = name
				end
			end
			for _, name in ipairs(names) do b.line(name) end
			if list and #list > named then b.line(("and %d more"):format(#list - named), "quiet") end
			b.does("Click", "skip these quests. The < on the card brings them back.")
			return
		end
		if p and p.kind == "flight" then b.line(NR.FLY) end
		b.line(p and select(2, NR.near.tip(p)), "quiet")
		b.does("Click", NR.near and NR.near.going() and "point the arrow back to your route" or "point the arrow there without losing your place.")
	end
	near:SetScript("OnEnter", function(self) NR.tips.box(self, nearBox, "ANCHOR_TOP") end)
	near:SetScript("OnLeave", K.hideTip)
	near:Hide()
	now.buttons = {
		mark(now.box, "next", "Skip this step. The < beside it brings it back.", function() W.skipStep() end),
		mark(now.box, "back", "Bring back what you last skipped", function() W.unskipStep() end),
		-- players' loudest ask: a guide sending them to a quest they can't get. One click sets it
		-- aside, and what follows from it (routes lane's G.cantGet)
		mark(now.box, "skipped", "Can't do this one? Click to skip it" .. (NR.forUs() and ", then say why." or ".") .. "\nRight-click if only the arrow is wrong.",
			function(_, button)
				if button == "RightButton" then if G.arrowOff then G.arrowOff() end
				elseif G.cantGet then G.cantGet() end
			end),
	}
	now.buttons[3]:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	-- the people mark: one more small button in the row, only while a friend's copy has said
	-- hello. It opens and puts away the party card (Party.lua).
	now.party = mark(now.box, "people", "Click to compare quests with your party.", function()
		if NR.party then NR.party.toggle() end
	end)
	now.party:Hide()
	-- the call mark: only on an elite's step. One click asks in chat for a group for this
	-- quest; it never posts by itself (Herald.lua's H.callForGroup)
	now.call = mark(now.box, "talk", "Ask in chat for a group for this quest.\nPosts one line when you click, never by itself.", function()
		local s = G.current and G.current()
		if s and s.q and NR.herald and NR.herald.callForGroup then NR.herald.callForGroup(s.q, G.titleOf and G.titleOf(s) or nil) end
	end)
	now.call:Hide()
	-- a new step is written in: its words rise into place, the figure a beat behind
	now.arrive = { K.arrive(now.title, 0.18, 6), K.arrive(now.sub, 0.18, 6, 0.03), K.arrive(now.count, 0.18, 6, 0.05) }

	-- the "done" moment: a big tick lands on the stop you just left and settles into it, its row warms
	-- like a struck match with the figure that finished it, and a bright bead runs down the route to the
	-- next stop, whose light swells once
	now.stamp = D.mark(back, "done2", 30, "OVERLAY")
	now.stamp:Hide()
	now.landing = K.anim(now.stamp, function(g)
		local sc = g:CreateAnimation("Scale")
		sc:SetScaleFrom(2.2, 2.2)
		sc:SetScaleTo(1, 1)
		sc:SetDuration(0.35)
		sc:SetSmoothing("OUT")
		local fade = g:CreateAnimation("Alpha")
		fade:SetFromAlpha(1)
		fade:SetToAlpha(0)
		fade:SetStartDelay(0.35)
		fade:SetDuration(0.45)
		g:SetScript("OnFinished", function() now.stamp:Hide() end)
	end)
	local hot = CreateFrame("Frame", nil, win)
	now.hot = hot
	hot:SetAllPoints()
	hot:SetFrameLevel(lv + 2)
	hot.flare = D.lamp(hot, LINE_X + 240, 28, "ARTWORK")
	hot.flare:SetTexCoord((240 - LINE_X) / 480, 1, 0, 1)
	hot.count = K.text(hot, "numBig", "OVERLAY", "RIGHT")
	hot.count:SetWordWrap(false)
	hot:Hide()
	hot.cool = K.anim(hot, function(g)
		local fade = g:CreateAnimation("Alpha")
		fade:SetFromAlpha(1) fade:SetToAlpha(0) fade:SetStartDelay(2.2) fade:SetDuration(1.4)
		g:SetScript("OnFinished", function() hot:Hide() ink(now.prev, NR.skin().sub) end)
	end)
	now.swell = K.anim(now.node.lamp, function(g)
		local up = g:CreateAnimation("Alpha")
		up:SetFromAlpha(0.3)
		up:SetToAlpha(1)
		up:SetStartDelay(0.5)       -- the bead reaches the stop first
		up:SetDuration(0.25)
		up:SetOrder(1)
		local down = g:CreateAnimation("Alpha")
		down:SetFromAlpha(1)
		down:SetToAlpha(0.8)
		down:SetDuration(0.6)
		down:SetOrder(2)
	end)
	links.bead = D.mark(back, "bead", 9, "OVERLAY", 2)
	links.bead:Hide()
	links.run = K.anim(links.bead, function(g)
		local go = g:CreateAnimation("Translation")
		go:SetStartDelay(0.2)
		go:SetDuration(0.4)
		go:SetSmoothing("OUT")
		links.go = go
		local fade = g:CreateAnimation("Alpha")
		fade:SetFromAlpha(1)
		fade:SetToAlpha(0)
		fade:SetStartDelay(0.5)
		fade:SetDuration(0.25)
		g:SetScript("OnFinished", function() links.bead:Hide() end)
	end)

	-- the stops after it
	local function stopBox(b, self)
		local s = self.step
		if not s then return end
		W.needsLines(b, s)
		if s.guess then b.line("Nobody has checked this step in the game yet, so the spot may be a little off.", "quest") end
		local lost = s.k == "accept" and s.q and G.dependants(s.q) or {}
		if #lost > 0 then
			b.line(("Skipping it also skips %d quest%s that come%s after it:"):format(#lost, #lost == 1 and "" or "s", #lost == 1 and "s" or ""), "bad")
			local names, own = G.namesOf(lost, s)
			if own then b.line("  " .. own) end
			local shown = math.min(#names, own and 4 or 5)
			for k = 1, shown do b.line("  " .. names[k]) end
			if #names > shown then b.line(("  and %d more"):format(#names - shown)) end
		end
		b.does("Right-click", "skip it. The < on the card brings it back.")
	end
	for i = 1, MAX_ROWS do
		local r = drags(CreateFrame("Button", nil, win))
		r:SetFrameLevel(lv + 3)
		r:RegisterForClicks("RightButtonUp")
		r.hover = flat(r, "BACKGROUND")
		r.hover:SetPoint("TOPLEFT", TEXT_X - 6, 0)
		r.hover:SetPoint("BOTTOMRIGHT", -PAD + 6, 0)
		r.hover:Hide()
		r.icon = r:CreateTexture(nil, "ARTWORK")
		r.far = K.text(r, "num", "OVERLAY", "RIGHT")
		r.far:SetWordWrap(false)
		r.far:SetPoint("RIGHT", -PAD, 0)
		r.text = K.text(r, "small")
		r.text:SetWordWrap(false)
		r:SetScript("OnClick", NR.timed(function(self, button) if self.index and button ~= "LeftButton" then G.skip(self.index) end end))
		r:SetScript("OnEnter", function(self)
			if not self.step then return end
			self.hover:Show()
			NR.tips.box(self, stopBox, "ANCHOR_LEFT")
		end)
		r:SetScript("OnLeave", function(self) self.hover:Hide() NR.tips.hide(self) end)
		nextRows[i] = r
	end

	-- the foot: one line that wants you, and the doors to the route book
	foot.rule = flat(win, "BORDER")
	K.thin(foot.rule, "h", 1)
	-- one line: a mark, what to do, the short why in a quieter ink, and "+2" for what waits behind it (Wants.lua)
	foot.wantIcon = K.glyph(win, "handin", 15, "ARTWORK")
	foot.want = K.text(win, "small")
	foot.want:SetWordWrap(false)
	foot.way = K.text(win, "small")
	foot.way:SetWordWrap(false)
	foot.way:Hide()
	foot.more = K.text(win, "small", nil, "RIGHT")
	foot.more:SetWordWrap(false)
	foot.wantHit, foot.moreHit = CreateFrame("Frame", nil, win), CreateFrame("Frame", nil, win)
	local function restBox(b)
		b.title("Also waiting")
		for i, w in ipairs(NR.wants.list()) do if i > 1 then b.line(W.tidy(NR.wants.say(w))) end end
		b.does("Click", "pick one")
	end
	for hit, box in pairs({ [foot.wantHit] = function(b) local w = foot.now if w then NR.wants.box(b, w) end end, [foot.moreHit] = restBox }) do
		hit:EnableMouse(true)
		if hit == foot.wantHit then drags(hit) end
		hit:SetScript("OnEnter", function(self) self.hot = true W.wantInk() NR.tips.box(self, box, "ANCHOR_TOP") end)
		hit:SetScript("OnLeave", function(self) self.hot = false W.wantInk() NR.tips.hide(self) end)
	end
	foot.wantHit:SetScript("OnMouseUp", NR.timed(function(self, button)
		local w = foot.now
		if button == "RightButton" or not (w and w.act) then return end
		NR.tips.hide(self)
		w.act()
		W.draw()
	end))
	foot.moreHit:SetScript("OnMouseUp", NR.timed(function(self) NR.tips.hide(self) NR.wants.menu(self) end))
	for _, k in ipairs({ "want", "wantIcon", "wantHit", "more", "moreHit" }) do foot[k]:Hide() end
	function W.door(label, page, tipText)
		local b = K.textButton(win, label, 40, "door", tipText, type(page) == "function" and page or function() if NR.book then NR.book.toggle(page) end end)
		b.rest = "sub"
		b:style(NR.skin())
		return b
	end
	local door = W.door
	foot.buttons = {
		door("Steps", steps, "See every step of this guide"),
		door("Journey", "journey", "See your next stops on a map"),
		door("Log", "log", "The quests you carry, and which you can drop"),
		door("Splits", "splits", "How long each level took you. Just for fun."),
		door("Guides", "guides", "Pick another zone's guide"),
		door("Themes", "looks", "Change the card's theme"),
	}
	W.style()
end


-- Seconds per step from your own recent pace, to say how long the rest of the zone takes.
W.STEP_MOST = 600
local function trackPace()
	local left = G.left   -- steps still to do: falls by one each time you finish one
	local passed = G.passedOn      -- ... or when you skip or leave some, which says nothing of your pace
	G.passedOn = nil
	if left == pace.lastLeft then return end
	local now = GetTime()
	if left and pace.lastLeft and left < pace.lastLeft and pace.at and not passed then
		-- what the step took, a break counted as ten minutes at most; the last twelve, kept with the character
		NakisRoadChar = NakisRoadChar or {}
		local t = NakisRoadChar.stepSecs
		if type(t) ~= "table" then t = {} NakisRoadChar.stepSecs = t end
		local secs = math.floor(math.min(now - pace.at, W.STEP_MOST) + 0.5)
		t[#t + 1] = secs
		if #t > 12 then table.remove(t, 1) end
		-- and by the kind of step it was (a pick-up, the work, a hand-in): the last twelve of each
		local k = pace.kind or "other"
		local by = type(NakisRoadChar.stepKinds) == "table" and NakisRoadChar.stepKinds or {}
		NakisRoadChar.stepKinds = by
		local list = type(by[k]) == "table" and by[k] or {}
		by[k] = list
		list[#list + 1] = secs
		if #list > 12 then table.remove(list, 1) end
	end
	local st = G.route and G.index and G.route.steps[G.index]
	pace.lastLeft, pace.at, pace.kind = left, now, st and st.k or nil
end

-- What a route's danger mark says: a short word for the card, the whole line for its tooltip.
-- An elite step already says "Elite, optional", so its own elite mark adds nothing.
local DANGER_WORD = { town = "guarded town", elite = "elite near", level = "tough enemies" }
function W.danger(step)
	local d = step and step.danger
	if type(d) ~= "table" or (d.kind == "elite" and step.elite) then return end
	return DANGER_WORD[d.kind] or "careful", d.text
end

-- A step's box: what it asks of you, ticked as you go. Written with a box's pen (Tips.lua).
function W.needsLines(b, step)
	local n = G.needs and G.needs(step)
	if not n then b.plain(step.text) else
		if n.title then b.title(n.title) else b.plain(step.text) end
		for _, l in ipairs(n.lines) do
			if l.done then b.line("+ " .. l.text, "good")
			else b.line((#n.lines > 1 and "- " or "") .. l.text) end
		end
	end
	if step.q and NR.group then NR.group.tip(step.q, b) end
	-- the spot on the map, for /way and friends: on the card it only read as noise
	local sp = G.posOf and G.posOf(step)
	local _, risk = W.danger(step)
	b.line(risk, "bad")
	if sp then b.line(("On the map at %.1f, %.1f"):format(sp[2], sp[3]), "quiet") end
end

-- Minutes for `left` steps at your own pace: each kind of step still to do at what that kind took
-- you lately (three of a kind or more), the rest at your pace over every step.
local function mean(t) local sum = 0 for k = 1, #t do sum = sum + t[k] end return sum / #t end
function W.eta(left)
	local t = NakisRoadChar and NakisRoadChar.stepSecs
	if type(t) ~= "table" or #t < 4 or left <= 0 then return end
	local all = mean(t)
	local by, kinds = NakisRoadChar.stepKinds, G.leftKinds
	local secs, n = 0, 0
	if type(by) == "table" and type(kinds) == "table" then
		for k, c in pairs(kinds) do
			local list = by[k]
			secs, n = secs + c * (type(list) == "table" and #list >= 3 and mean(list) or all), n + c
		end
	end
	if n <= 0 then return math.floor(left * all / 60 + 0.5) end
	return math.floor(secs * left / n / 60 + 0.5)
end

-- Your level against the level the road expects at this step: "2 levels ahead", "on pace",
-- "1 level behind". Returns the text and which skin colour it takes.
function W.paceChip(level, step)
	local want = step and step.lv
	if not want or level >= NR.sixty.cap() then return "", "dim" end
	local d = level - want
	local function lv(n) return n == 1 and "1 level" or ("%d levels"):format(n) end
	if d >= 1 then return lv(d) .. " ahead", "good" end
	if d == 0 then return "on pace", "dim" end
	if (NakisRoadChar and NakisRoadChar.from or 0) >= level then return "", "dim" end      -- just installed: not a word of it until your next level
	return lv(-d) .. " behind", "warn"          -- (a hint, never a telling-off: the hover says what it means)
end

-- Where along the zone the road expects each new level: { { level, fraction, step } ... },
-- worked out once per route.
-- How far along the road you are, in the road's own order: the steps before the one you are
-- on. The level lines sit on this same scale, so the gold bar and the lines can be read
-- against each other. (Steps your pace leaves out, or that you already did, are before you
-- in the road, so they count as behind you.)
function W.roadDone(route)
	local n = route and #route.steps or 0
	if n == 0 then return 0 end
	if G.left == 0 or not G.base or G.base > n then return n end
	local rank = route.rank and route.rank[G.base] or G.base
	return math.min(n, math.max(0, rank - 1))
end

-- The number of the step you are on, in the road's order: the step itself, not the plan's next
-- one (they differ when the road takes a hand-in that is right beside you first), so the card, the
-- Steps page and the number on the map mark always name the same step.
function W.stepNow(route)
	local n = route and #route.steps or 0
	if n == 0 then return 0 end
	local i = G.index
	if not i or i > n or G.left == 0 then return math.min(W.roadDone(route) + 1, n) end
	return math.max(1, math.min(n, route.rank and route.rank[i] or i))
end

local marksFor, marksApplied, marks
function W.levelMarks(route)
	-- worked out once per route and pace: a pace walks its own order, with its own levels
	if marksFor == route and marksApplied == route.applied then return marks end
	marksFor, marksApplied, marks = route, route.applied, {}
	local order = route.seq
	local n, last = order and #order or #route.steps, nil
	for k = 1, n do
		local i = order and order[k] or k
		local s = route.steps[i]
		if s.lv then
			if last and s.lv > last and #marks < 6 then marks[#marks + 1] = { s.lv, (k - 1) / n, i } end
			last = math.max(last or s.lv, s.lv)
		end
	end
	return marks
end

local function routeBox(b)
	if not G.route then return end
	local n = #G.route.steps
	local done = W.roadDone(G.route)
	local dg = W.dungeonStop and NR.tabs and NR.tabs.dungeon()
	if dg then                                   -- a dungeon's tab: its own steps, not the zone's
		b.title(dg.g.name)
		b.line(("%d of %d steps done"):format(W.dungeonStop.done and W.dungeonStop.i == W.dungeonStop.n and W.dungeonStop.n or math.max(0, W.dungeonStop.i - 1), W.dungeonStop.n))
		return
	end
	b.title(("%s: %d of %d steps"):format(G.route.name, math.min(done, n), n))
	local eta = W.eta(n - done)
	if eta then b.line(("About %d min left here at your pace"):format(math.max(1, eta))) end
	local level = UnitLevel("player") or 1
	local step = G.current()
	if step and step.lv and level < step.lv then
		b.line(" ")
		b.line(("The route expects about level %d here. Fight a few extra enemies on the way and you'll catch up."):format(step.lv))
	elseif not NakisRoadChar.mine then              -- what the card's own word means
		local word = W.paceChip(level, G.route.steps[G.base or G.index or 1])
		local says = word == "on pace" and "On pace means your level is just right for this step." or word:find("ahead") and "Ahead means you're a higher level than this step needs, so it should be easy."
		if says then b.line(" ") b.line(says) end
	end
	local head                                   -- the levels still ahead on this route, one short line each
	for _, m in ipairs(W.levelMarks(G.route)) do
		if m[1] > level then
			if not head then head = true b.line(" ") b.line("Where you'll likely level up:", "quiet") end
			b.line(("Level %d, about %d%% of the way in"):format(m[1], math.floor(m[2] * 100 + 0.5)))
		end
	end
end
function W.routeTip(owner) NR.tips.box(owner, routeBox, "ANCHOR_TOP") end

local function hexInk(col, text)
	return ("|cff%02x%02x%02x%s|r"):format(math.floor(col[1] * 255 + 0.5), math.floor(col[2] * 255 + 0.5), math.floor(col[3] * 255 + 0.5), text)
end

-- The right-hand end of the step row: how fast you are levelling. With live numbers on
--  it leads with this level's running clock and the whole line is written
-- again every second by the live beat; off, it changes only when your XP does. On a
-- narrow card it says less, then nothing, before it would run into the words on the left.
W.TOWN_AHEAD = "Heads up: the straight way runs through %s, %s town."
W.COMMISSION = "Wear your Argent Dawn Commission to get Scourgestones."
local function splitNow(SP, sk)
	local race = ""
	if SP.liveDelta and NR.opt("cardDelta") then
		local d = SP.liveDelta()
		if d then race = hexInk((d <= 0 and sk.good or sk.bad) or sk.sub, SP.delta(d)) end
	end
	local clock = (NR.opt("liveCard") and (UnitLevel("player") or 1) < SP.CAP) and hexInk(sk.soft, SP.timer(SP.onLevel())) or ""
	-- the clock and the race are one readout ("20:53 +0:35"), so they share a tighter gap
	return (clock ~= "" and race ~= "") and (clock .. " " .. race) or (clock ~= "" and clock or race), race, clock
end
-- The status row's right-hand end: this level's running clock and, against your best run, one small
-- figure, green ahead, red behind. A wide card adds how fast you are levelling (the XP bar's hover
-- always says it); a narrow one says less, then nothing, before it would run into the words on the left.
function W.paceLine()
	W.paceTail = nil
	local SP = NR.splits
	if not (SP and head.eta) or NR.atSixty then return end
	local room = head.etaRoom or 0
	local sk = NR.skin()
	local rate, mins = SP.rate(), SP.toLevel()
	local long, short = "", ""
	if rate and mins then
		short = hexInk(sk.sub, ("%s to %d"):format(mins >= 90 and ("%.1fh"):format(mins / 60) or ("%dm"):format(math.max(1, math.floor(mins + 0.5))), (UnitLevel("player") or 1) + 1))
		long = hexInk(sk.sub, ("%s xp/h"):format(SP.short(rate))) .. "   " .. short
	end
	local split, race, clock = splitNow(SP, sk)
	local function fits(t)
		head.eta:SetText(t)
		if wide(head.eta) > room then return false end
		-- what follows the split readout, kept for the beats in between (W.paceBeat)
		W.paceTail = split ~= "" and t:sub(1, #split) == split and t:sub(#split + 1) or nil
		W.paceRoom, W.paceAt = room, GetTime()
		return true
	end
	local function join(a, b) return a ~= "" and b ~= "" and (a .. "   " .. b) or a .. b end
	-- longest first, each built only if the one before did not fit
	if fits(join(split, long)) or fits(join(split, short)) or fits(split) or fits(race) or fits(clock) then return end
	head.eta:SetText("")
end
-- The live beat, once a second: only the split readout moves, so the rest of the row is kept
-- from the last full pass (the whole row rebuilt each second, ~600 KB a minute).
-- Every 15 seconds, or when the room or the width changes, the whole row again.
W.PACE_FULL = 15
function W.paceBeat()
	local SP, tail = NR.splits, W.paceTail
	if SP and tail and head.eta and W.paceRoom == (head.etaRoom or 0) and GetTime() - (W.paceAt or 0) < W.PACE_FULL then
		local split = splitNow(SP, NR.skin())
		if split ~= "" then
			head.eta:SetText(split .. tail)
			if wide(head.eta) <= W.paceRoom then return end
		end
	end
	W.paceLine()
end

-- The session's gold on the strip (see head.gold): shown only when the zone's whole name still fits.
local function goldBox(b)
	local F = NR.farm
	local line = F and F.footLine and F.footLine()
	if not line then return end
	b.title(W.tidy(line))
	for _, l in ipairs(F.footTip and F.footTip() or {}) do b.line(l) end
end
local function goldTip(self) NR.tips.box(self, goldBox, "ANCHOR_BOTTOM") end
-- This session's gold an hour, on the first row beside the ember:
-- "9g 12s an hour", then "9g 12s/h"; the total before there is an hour.
function W.headGold(skin)
	local F = NR.farm
	local total, hour
	if not NR.opt("quiet") and F and F.sessionShort then total, hour = F.sessionShort() end
	W.goldOnHead = total and true or false
	if not head.gold then
		if not total then return end
		head.gold = K.text(win, "numSmall")
		head.gold:SetWordWrap(false)
		head.goldHit = CreateFrame("Frame", nil, win)
		head.goldHit:EnableMouse(true)
		head.goldHit:SetAllPoints(head.gold)
		head.goldHit:SetScript("OnEnter", goldTip)
		head.goldHit:SetScript("OnLeave", K.hideTip)
	end
	head.gold:SetShown(total ~= nil) head.goldHit:SetShown(total ~= nil)
	if W.hazes.gold then W.hazes.gold:SetShown(total ~= nil) end
	if not total then return end
	skin = skin or NR.skin()
	ink(head.gold, skin.sky.soft)
	local room = CARD - TEXT_X - 19.5 - (#head.buttons - 1) * BTN - 16
	head.gold:ClearAllPoints()
	head.gold:SetPoint("LEFT", win, "TOPLEFT", TEXT_X, -(head.stripY or 18))
	head.gold:SetWidth(math.max(10, room))
	for _, t in ipairs({ hour and hour:gsub("/h$", " an hour") or total, hour or total, (hour or total):gsub(" ?%d+[sc]", "") }) do
		head.gold:SetText(W.coinInk(t, skin, skin.sky.coins))
		if wide(head.gold) <= room then break end
	end
	W.goldHaze(skin)
end

-- The place's name has a row of its own with the level's per cent; a long one on a narrow card drops
-- the word "rested" first, then sits a size smaller.
local ZONE_SIZES = { 1, 0.9, 0.82, 0.74 }
local function layName(skin, pct, rested)
	local y = u(W.Y.zone)
	local x = TEXT_X - 1
	head.pct:ClearAllPoints()
	head.pct:SetPoint("RIGHT", win, "TOPRIGHT", -PAD, -(y + u(1)))
	head.zone:ClearAllPoints()
	head.zone:SetPoint("LEFT", win, "TOPLEFT", x, -y)
	head.zone:SetWidth(0)
	local t = K.typeOf("zone", skin)
	local whole = rested and (pct .. " " .. NR.hex(skin.sky.rest) .. "rested|r") or pct
	for k = 1, #ZONE_SIZES + 1 do
		head.pct:SetText(k == 1 and whole or pct)
		K.setFont(head.zone, t[1], K.sizeOf(t[2] * (ZONE_SIZES[k - 1] or 1)))
		if x + wide(head.zone) + 8 + wide(head.pct) + PAD <= CARD then break end
	end
	head.zone:SetWidth(math.max(10, CARD - x - PAD - wide(head.pct) - 8))
end

-- The picture behind the name: the place itself, or the dungeon you are in.
local function layScene(skin, map)
	local key = tostring(map) .. "@" .. CARD .. skin.key
	if W.sceneOf == key then return end
	W.sceneOf = key
	local s, framed = win.scene, skin.kind ~= "pln"
	local bare, h = framed or skin.key == "glass", 96
	s:shown(not bare)
	if bare and not s.bare then      -- leather, plate and glass: the picture runs out into the material itself
		s.bare = win:CreateTexture(nil, "BACKGROUND", nil, -4)
		D.cut(win, s.bare, "melt-head")
		D.round(win, s.bare, 10, "top")
	end
	if s.bare then s.bare:SetShown(bare) end
	local pic = bare and s.bare or s.pic
	local e = framed and 4 or PX               -- a hair inside the card's edge
	pic:ClearAllPoints()
	pic:SetPoint("TOPLEFT", e, -e) pic:SetPoint("TOPRIGHT", -e, -e)
	pic:SetHeight(h)
	local own = D.own(pic, skin.base, CARD - (framed and 8 or 0), h, 0.5, 0)
	if not own then D.view(pic, map, CARD - (framed and 8 or 0), h, type(map) == "number", 0.5, 0, bare and 0.62) end      -- (bare: no shade to melt it there, and the name must read on it)
	local veil = s.veil
	if skin.light and not bare and not veil then       -- a pale theme writes in dark ink: paper lies over the picture, thicker at the name
		veil = flat(win, "BACKGROUND", -3)
		veil:SetAllPoints(s.pic)
		D.round(win, veil, 10, "top")
		s.veil = veil
	end
	if veil then
		veil:SetShown(skin.light and not bare)
		D.fade(veil, "VERTICAL", skin.bg, 0.72, skin.bg, 0.34)
	end
	W.haze(skin, map, own, bare and 0.62 or 1, e)
end
-- The words up there lie on a picture: the card's own colour is breathed over it, soft at its edges, behind the name's
-- line, behind the little buttons and behind the session's gold, and only as far as this place's picture is too light for
-- them (too dark, for dark ink). The open sky keeps its glow. The buttons are marks, not words: they ask for less.
local hazes = {}
W.hazes = hazes
local ROUND = { icons = "top", gold = "left" }
local function breathe(k, skin, a, x0, x1, v0, v1)
	local t = hazes[k]
	if not t then
		if a <= 0 then return end
		t = win:CreateTexture(nil, "BACKGROUND", nil, -2)
		t:SetTexture(K.ART .. "arrow-words")
		if ROUND[k] then D.round(win, t, 10, ROUND[k]) end
		hazes[k] = t
	end
	-- a soft cloud, cut: full in its middle, gone at its edges
	t:SetTexCoord(x0, x1, v0, v1 or 1)
	t:SetVertexColor(skin.shade[1], skin.shade[2], skin.shade[3], a)
	t:SetShown(a > 0)
	t:ClearAllPoints()
	return t
end
function W.haze(skin, map, own, shade, e)
	local most, marks = D.SKY[1], D.SKY_MARKS
	local strip, name = D.light(map, type(map) == "number")
	if skin.shade ~= skin.bg then strip, name = 1, 1 end      -- a pale card that never said it is one: the picture runs out into it
	local ground = (skin.shade[1] + skin.shade[2] + skin.shade[3]) / 3
	local function need(b, limit) return b <= limit and 0 or (b - limit) / (b - math.min(ground, limit - 0.05)) end
	strip = strip * shade
	local a, g, n = need(strip, marks), need(strip, most - 0.05), need(name, most)      -- (the coins' letters are the smallest up there)
	if own then a, g, n = 0, 0, 0 elseif skin.light then a, g, n = 0.35, 0.65, 0.6 end
	local y = whole(u(W.Y.zone))
	local t = breathe("icons", skin, a, 0, 0.3, 0)
	if t then
		t:SetPoint("TOPRIGHT", -e, -e)      -- a long way in from the left, and gone again at the card's top: no patch in the sky
		t:SetSize(200, 42)
	end
	for i = 1, 2 do      -- above the letters it is gone soon, below them it runs out with the picture
		t = breathe("name" .. i, skin, n, 0.47, 0.53, i == 1 and 0 or 0.5, i == 1 and 0.5 or 1)
		if t then
			local from, to = i == 1 and y - whole(u(28)) or y, i == 1 and y or y + whole(u(33))
			t:SetPoint("TOPLEFT", e, -from) t:SetPoint("TOPRIGHT", -e, -from)
			t:SetHeight(to - from)
		end
	end
	hazes.a, hazes.e = g, e
end

-- the same behind the gold, as wide as its words (W.headGold)
function W.goldHaze(skin)
	local t = breathe("gold", skin, hazes.a or 0, 0.5, 1, 0.35)
	if not t then return end
	t:SetPoint("TOPLEFT", hazes.e, -hazes.e)
	t:SetSize(math.min(CARD - 2 * hazes.e, (TEXT_X + wide(head.gold)) * 1.5), 68)
end

local function drawHeader(i, n)
	local skin = NR.skin()
	local quiet = NR.opt("quiet") and true or false
	local dg = W.dungeonStop and NR.tabs and NR.tabs.dungeon()
	layScene(skin, dg and D.places() and tostring(dg.g.name):find("^Scarlet Mon") and "scarlet" or G.route.zone)
	head.zone:SetText(dg and dg.g.name or G.route.name)
	W.headGold(skin)
	local level = UnitLevel("player") or 1
	local own = dg and W.dungeonStop                                -- a dungeon's guide counts its own steps, on its own line
	local chip, colour = "", "dim"
	if not own and not NakisRoadChar.mine then chip, colour = W.paceChip(level, G.route.steps[G.base or i or 1]) end      -- (ahead or behind is said of a zone's route)
	head.level:SetText(level)
	local gold = W.goldUntil and GetTime() < W.goldUntil
	if not gold then W.goldUntil = nil end
	ink(head.level, gold and (skin.gold or W.GOLD) or skin.text)
	local xp, max = UnitXP and UnitXP("player") or 0, UnitXPMax and UnitXPMax("player") or 1
	max = math.max(max, 1)
	local rested = GetXPExhaustion and GetXPExhaustion() or 0
	rawset(head.xp, "restFrac", math.min(rested or 0, max - xp) / max)
	K.glide(head.xp, xp / max)
	head.xp.reach()
	local top = level >= ((NR.splits and NR.splits.CAP) or 60)      -- (nothing left to fill: no per cent of it)
	local bar = not NR.sixty.guide head.xp:SetShown(bar) head.xp.over:SetShown(bar)
	layName(skin, top and "" or ("%d%%"):format(math.floor(xp / max * 100)), not top and rested and rested > 0)
	-- the route's line, and a diamond where it expects each new level
	local done = W.roadDone(G.route)
	local here = n > 0 and done / n or 0
	if own then here = own.done and own.i == own.n and 1 or (own.i - 1) / math.max(1, own.n) end
	K.glide(head.route, here)
	head.route.reach()
	local w = CARD - TEXT_X - PAD
	local list = W.levelMarks(G.route)
	local inks = W.markInks or {}
	local size = head.ticks[1]:GetWidth() or 6
	local mid = (math.floor(size / PX + 0.5) % 2 == 1) and 0.5 or 0
	local lastX
	for k, t in ipairs(head.ticks) do
		local m = not own and list[k] or nil
		-- on a whole screen pixel, so a diamond's edges fall on pixel lines
		local at = m and (math.floor(m[2] * w / PX) + mid) * PX
		-- two levels a hair apart on the route read as one mark, not a stutter of two; and a mark
		-- the bead sits on is left out, so no sliver of it peeks from under the bead's edge
		if at and math.abs(at - here * w) >= size + 2 and not (lastX and at - lastX < size + 4) then
			lastX = at
			t:ClearAllPoints()
			t:SetPoint("CENTER", head.route, "LEFT", at, 0)
			local passed = m[2] <= here            -- a level the route has passed is lit; one ahead is open
			paint(t, passed and inks.lit or inks.edge)
			paint(t.core, passed and inks.lit or inks.heart, 1)
			t:Show() t.core:Show()
		else
			t:Hide() t.core:Hide()
		end
	end
	-- the status row
	local y, lh = W.statusY(), u(19)
	head.count:SetText(("Step %d of %d"):format(own and own.i or W.stepNow(G.route), own and own.n or n))     -- the step you are on, as the Steps page says it
	if NR.pins and NR.pins.syncNumbers then NR.pins.syncNumbers() end        -- and the marks on the maps say the same
	head.chip:SetText(chip)
	ink(head.chip, skin[colour])
	local full = CARD - TEXT_X - PAD
	local c, gap = math.ceil(wide(head.count)), CARD < 280 and 8 or 10
	local p = chip ~= "" and math.ceil(wide(head.chip)) or 0
	line(head.count, win, TEXT_X, y, lh, PAD) head.count:SetWidth(math.min(full, c + 1))
	line(head.chip, win, TEXT_X + c + gap, y, lh, PAD) head.chip:SetWidth(math.max(1, math.min(full - c - gap, p + 1)))
	head.eta:ClearAllPoints()
	head.eta:SetPoint("RIGHT", win, "TOPRIGHT", -PAD, -(y + lh / 2))
	head.etaRoom = full - c - (p > 0 and gap + p or 0) - gap
	W.paceLine()
	for _, o in ipairs(W.headParts) do o:SetAlpha(quiet and 0 or 1) end     -- Quiet: the route's line and the status row step aside
	head.over:EnableMouse(not quiet)
	K.setGlyph(head.buttons[3].icon, NR.opt("compact") and "unfold" or "fold")
	-- Enemy town ahead: the guide knows when the straight way to this step crosses a town
	-- of the other side. One quiet note, once per step; a heads-up only, the route stays as it is.
	if G.enemyTown and G.note then
		local town, side = G.enemyTown()
		if town then
			G.note(W.TOWN_AHEAD:format(town, side == "A" and "an Alliance" or "a Horde"))
			if G.enemyTownSaid then G.enemyTownSaid() end
		end
	end
	if G.commission and G.note and G.commission() then
		G.note(W.COMMISSION)
		G.commissionSaid()
	end
	head.buttons[3].tipText = NR.opt("compact") and "Make the card big again, with the steps that come next" or "Make the card small, with only your current step"
end


local TRAVEL_GLYPH = { fly = "wing", hearth = "hearth", away = "travel" }
local rowsNow = {}   -- reused: the counters of the step to do

-- Lines other files hand us join their facts with a dot; the card says them as a sentence would.
function W.tidy(t) return t and (t:gsub("%s*·%s*", ", ")) end

-- The thread under a quest's name: a short length of line, lit as far as you are along its chain, a
-- ring where you are, an open diamond at its end, and the figure said out. Returns how far down it ends.
function W.drawThread(step, y, pg)
	local th = now.thread
	local c = step and step.q and not NR.opt("compact") and NR.pull and NR.pull.chain(step.q)
	for _, t in pairs(th) do t:SetShown(c and true or false) end
	if not c then th.text:SetText("") return y end
	local lh = u(18)
	local cy = y + u(2) + lh / 2
	local n, at = #c.list, c.at
	local x0, w = TEXT_X + 4, 112
	-- a narrow card: the line gives way to the words, down to 72; past that the bare figures
	local text, news, short = NR.pull.threadText(c)
	th.text:SetText(text)
	local room = CARD - x0 - 14 - PAD
	if short and wide(th.text) > room - 72 then th.text:SetText(short) end
	if short and news and wide(th.text) > room - 72 then th.text:SetText(short:match("^%d+ more")) end      -- the narrowest card
	w = whole(math.min(w, math.max(72, room - wide(th.text))))
	local here = whole(n > 1 and (at - 1) / (n - 1) * w or 0)
	local function at_(t, x) t:ClearAllPoints() t:SetPoint("CENTER", now.box, "TOPLEFT", x0 + x, -cy) end
	th.line:ClearAllPoints() th.line:SetPoint("LEFT", now.box, "TOPLEFT", x0, -cy) th.line:SetWidth(w)
	paint(th.line, pg.sub, 0.55)
	th.fill:ClearAllPoints() th.fill:SetPoint("LEFT", now.box, "TOPLEFT", x0, -cy) th.fill:SetWidth(math.max(PX, here))
	paint(th.fill, pg.accent)
	th.fill:SetShown(at > 1)
	at_(th.finish, w) paint(th.finish, (news or at == n) and pg.warm or pg.goal)
	at_(th.here, here) paint(th.here, pg.warm)
	at_(th.dot, here) paint(th.dot, pg.lit)
	th.here:SetShown(at < n) th.dot:SetShown(at < n)
	th.text:ClearAllPoints()
	th.text:SetPoint("LEFT", now.box, "TOPLEFT", x0 + w + 14, -cy)
	th.text:SetWidth(math.max(10, room - w + 2))
	ink(th.text, news and pg.accent or pg.sub)
	return y + u(2) + lh
end

-- The items a quest asks you to bring, from the quest data: { id, ... }. The game's own objectives give words
-- and counts only, never which item it is.
local askedOf, askedIds
local function asked(q)
	if askedOf == q then return askedIds end
	local out, key = {}, q .. ",n,"
	for id, v in pairs(NakisRoadQuestItems or {}) do
		local a = v:find(key, 1, true)
		while a and a > 1 and v:byte(a - 1) ~= 59 do a = v:find(key, a + 1, true) end      -- 59: the ";" between two quests
		if a then out[#out + 1] = id end
	end
	askedOf, askedIds = q, out
	return out
end

-- Which of them objective `o` means: by its name, or the only one there is. -> id, or nil and whether the
-- game still owes us a name (it was asked for just now)
local function itemOf(o, ids, only)
	if only and #ids == 1 then return ids[1] end
	local owed = false
	for _, id in ipairs(ids) do
		local name = (C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)) or (GetItemInfo and GetItemInfo(id))
		if name and type(o.text) == "string" and o.text:find(name, 1, true) then return id end
		owed = owed or not name
	end
	return nil, owed
end

local dropKey, dropText
function W.dropFor(q)
	local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	local D = NR.qdb
	-- (NakisRoadQuestItems: the quest data is read a while after login; a line on the card never hurries it)
	if not (D and D.dropLine and NakisRoadQuestItems and NR.questLog.GetQuestObjectives) then return nil end
	local objs, items, all = NR.questLog.GetQuestObjectives(q) or {}, 0, 0
	for _, o in ipairs(objs) do
		if o.type == "item" then
			all = all + 1
			if not o.finished then items = items + 1 end
		end
	end
	-- an item finished: the line is worked out again, so its name drops off at once
	local key = tostring(q) .. ":" .. tostring(map) .. ":" .. items
	if key == dropKey then return dropText end
	dropKey, dropText = key, nil
	local ids = items > 0 and asked(q) or {}
	for _, o in ipairs(objs) do
		local id, owed
		if o.type == "item" and not o.finished then id, owed = itemOf(o, ids, all == 1) end
		if owed then dropKey = nil end               -- looked at again on the next draw
		if id then
			local ok, line = pcall(D.dropLine, id, map)
			if ok and line then
				-- two things to gather: say which one this is for
				local name = items > 1 and type(o.text) == "string" and (o.text:match("^(.-):%s*%d") or o.text:match("^%d+%s*/%s*%d+%s+(.+)$"))
				dropText = name and (name .. ": " .. line:gsub("^Drops", "drops")) or line
				break
			end
		end
	end
	return dropText
end

-- A second, softer voice after the line's own words: in brackets, one block that wraps whole, the line's ink
-- pushed 2.5 times toward the dim one (never past what paper can read).
function W.soft(under, text)
	local pg = NR.page()
	local s, d = pg.sub or pg.dim, pg.dim or pg.sub
	local function mix(i) return math.max(0, math.min(1, s[i] + (d[i] - s[i]) * 2.5)) end
	text = NR.hex({ mix(1), mix(2), mix(3) }) .. ("(" .. text .. ")"):gsub(" ", "\194\160") .. "|r"
	return under ~= "" and (under .. "   " .. text) or text
end

-- What you already carry of what this quest asks you to bring, said at its pickup: "you hold 3 Boar Meat".
function W.holding(q)
	local ids = q and NR.keep and NR.keep.bringsOf and NR.keep.bringsOf(q)
	if not ids then return nil end
	local bits = {}
	for _, id in ipairs(ids) do
		local have = NR.itemCount(id)
		local name = have > 0 and ((C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)) or (GetItemInfo and GetItemInfo(id)))
		if name then bits[#bits + 1] = have .. " " .. name end
		if #bits == 2 then break end
	end
	return #bits > 0 and ("you hold " .. table.concat(bits, " and ")) or nil
end

local hintRefs, hintHave, hintNeed, hintText, hintShort
function W.dropHint(q, objIndex, have, need)
	have = have or 0
	if not (q and objIndex and need and need > have) then return nil end
	local refs = NR.spawnRefs and NR.spawnRefs(q, objIndex)
	if not (refs and #refs > 0) then return nil end
	if refs == hintRefs and have == hintHave and need == hintNeed then return hintText, hintShort end
	local best = 0
	for i = 1, #refs do
		local r = refs[i] and refs[i].rate
		if type(r) == "number" and r > best then best = r end
	end
	local out, short = nil, nil
	-- "about 12 more kills": the drop chance turned into a plain guess. Nothing when
	-- the chance is unknown, and nothing when it always drops (then the count is the whole story).
	if best > 0 and best < 100 then
		local est = (need - have) / (best / 100)
		est = est >= 30 and math.floor(est / 5 + 0.5) * 5 or math.max(1, math.floor(est + 0.5))      -- a round number, never a false exact one
		short = ("about %d more kill%s"):format(est, est == 1 and "" or "s")
		out = ("%d%% drop, %s"):format(math.floor(best + 0.5), short)
	end
	hintRefs, hintHave, hintNeed, hintText, hintShort = refs, have, need, out, short
	return out, short
end

-- The headline with its name tinted: "Pick up <quest>", "Kill <mob>", "Collect <item>".
function W.tintHead(head, step, quest, pg)
	local verb = step.k == "accept" and "Pick up " or step.k == "turnin" and "Hand in " or nil
	if verb and head == verb .. quest then return verb .. W.word("quest", quest, pg) end
	local act, rest = head:match("^(Kill) (.+)$")
	if not act then act, rest = head:match("^(Collect) (.+)$") end
	if act and not rest:find("|", 1, true) then return act .. " " .. W.word(act == "Kill" and "who" or "item", rest, pg) end
	return head
end

-- One goal on the card at `y` down the step: a small open diamond (ticked when done), the words, the
-- live count at the right. g = { text, count, done, fold ("2 done"), mine (the one this spot is for) }.
-- Returns how far down it ends.
function W.goalLine(b, g, y, pg)
	local lh = u(20)
	b:ClearAllPoints()
	b:SetPoint("TOPLEFT", now.box, "TOPLEFT", TEXT_X, -y)
	b:SetSize(CARD - TEXT_X - PAD, lh)
	b.right:SetText(g.count or "")
	b.right:ClearAllPoints()
	b.right:SetPoint("RIGHT", b, "TOPRIGHT", 0, -lh / 2)
	b.text:SetText(g.text)
	b.text:ClearAllPoints()
	b.text:SetPoint("LEFT", b, "TOPLEFT", 21, -lh / 2)
	local beside = TEXT_X + PAD + (g.count and wide(b.right) + 8 or 0)
	b.text:SetWidth(math.max(10, CARD - 21 - beside))
	b.text:SetWordWrap(g.whole or false)
	local tall = lh
	if g.whole and b.text:GetStringHeight() > K.lineH(b.text) * 1.5 then      -- a long name goes on beneath itself, the count stays by its first line
		tall = para(b.text, b, 21, u(1), u(18), beside) + u(1)
		b:SetHeight(tall)
	end
	D.shape(b.mark, g.done and "tick" or "goal", g.done and 16 or 15)
	b.mark:ClearAllPoints()
	b.mark:SetPoint("CENTER", b, "TOPLEFT", 6, -lh / 2)
	paint(b.mark, g.done and pg.good or g.mine and pg.accent or pg.goal)
	ink(b.text, g.done and pg.goalDone or pg.soft)
	ink(b.right, g.done and pg.goalDone or pg.soft)
	b:Show()
	return y + tall
end
-- The quiet line under it: the quest's name, or who to see.
function W.tintUnder(under, step, quest, pg)
	if step.gap then return under and under ~= "" and under or "Fight anything near your level" end
	if not (under and under ~= "") then return under end
	if quest and under:sub(1, #quest) == quest then return W.word("quest", quest, pg) .. under:sub(#quest + 1) end
	local first, rest = under:match("^(.-)(  .*)$")
	first = first or under
	return W.tintWho(first, pg) .. (rest or "")
end

-- How far the step is and how long that takes on foot: the arrow's own figures while it points at it,
-- else straight across with the zone's winding (Travel.lua). nil when there is no telling.
function W.howFar(step)
	local A = NR.arrow
	if A and A.own and A.step == step and A.saidYd and NR.opt("arrow") then return A.saidYd, A.saidSecs end
	local T = NR.travel
	local here, p = T and T.here and T.here(), step and G.posOf and G.posOf(step)
	if not (here and p) then return nil end
	local c, x, y = T.world(p[1], p[2], p[3])
	local hc, hx, hy = T.world(here[1], here[2], here[3])
	if not (x and hx) or c ~= hc then return nil end
	local d = math.sqrt((x - hx) ^ 2 + (y - hy) ^ 2)
	return d, T.onFoot(p[1], d) / T.speed()
end
local function yardWords(d)
	if d >= 10000 then return ("%.1fk yd"):format(d / 1000) end
	if d >= 1000 then return NR.big(math.floor(d / 5 + 0.5) * 5) .. " yd" end
	return ("%d yd"):format(d < 100 and math.floor(d + 0.5) or math.floor(d / 5 + 0.5) * 5)      -- (as the arrow counts it)
end
W.yardWords = yardWords
-- What beats walking there, in a word: the plan's own legs name it.
local RIDES = { { "eppelin", "zeppelin" }, { "[Bb]oat", "boat" }, { "[Tt]ram", "tram" }, { "[Ff]ly", "air" }, { "earth", "hearthstone" } }
local function rideOf(plan)
	if plan.kind == "fly" then return "air" elseif plan.kind == "hearth" then return "hearthstone" elseif plan.kind == "cast" then return "teleport" end
	for _, words in ipairs({ plan.legs and plan.legs[1] or "", plan.text or "" }) do
		for _, r in ipairs(RIDES) do if words:find(r[1]) then return r[2] end end
	end
end
-- The way there as the plan has it, for this step's own place only. With a side trip on, the plan is the trip's: under the step it read
-- as if the quest sent you there. The
-- trip's way stands under the trip's own line, at the foot.
local function wayOf(step)
	local T, trip = NR.travel, NR.arrow and NR.arrow.trip
	if trip then
		local p = step and G.posOf and G.posOf(step)
		if not (p and p[1] == trip[1] and p[2] == trip[2] and p[3] == trip[3]) then return nil end
	end
	return T
end
local farOf, farRoom = nil, 0
-- Sets the two figures of the distance row; false when there is nothing to say.
local function farWords(step, room)
	local d, secs = W.howFar(step)
	farOf, farRoom = d and step or nil, room
	if not d then return false end
	now.yards:SetText(yardWords(d))
	local T = wayOf(step)
	local plan = T and T.plan
	local ride = plan and plan.kind ~= "walk" and rideOf(plan)
	local clock = secs and secs < 36000 and NR.arrow and NR.arrow.clock and NR.arrow.clock(secs) or nil
	local left = room - wide(now.yards) - 9
	now.walk:SetText("")
	for _, t in ipairs(ride and { "faster by " .. ride, "by " .. ride } or clock and { clock .. " on foot", clock } or {}) do
		now.walk:SetText(t)
		if wide(now.walk) <= left then break end
		now.walk:SetText("")
	end
	return true
end
-- once a second, while the card shows: you walked, so the figures moved
function W.farBeat()
	if farOf and now.yards:IsShown() then farWords(farOf, farRoom) end
end

-- The small marks at the right of a row whose middle is `y` down the step: `list` from the right.
-- Returns how far in from the card's edge the words beside them must stop.
local function layMarks(list, y)
	for _, b in ipairs(now.buttons) do b:Hide() end
	now.party:Hide() now.call:Hide()
	for k, b in ipairs(list) do
		b:ClearAllPoints()
		b:SetPoint("CENTER", now.box, "TOPRIGHT", -(21 + (k - 1) * BTN), -y)
		b:Show()
	end
	return #list > 0 and 21 + (#list - 1) * BTN + 14 or PAD
end
-- The people mark shows while a friend's copy has said hello; its card goes with it.
local function partyHere()
	local Y = NR.party
	local has = Y and Y.wanted()
	if Y and Y.open and not has then Y.close() end         -- its switch went off, or the friend left
	return has
end

-- The headline and its figure at `y`: the words wrap as they need, the figure stands on their first line.
local function heading(y, text, count, right)
	local lh = u(23)
	right = right or PAD
	now.count:SetText(count or "")
	local cw = (count and count ~= "") and math.ceil(wide(now.count)) + 10 or 0
	now.count:ClearAllPoints()
	now.count:SetPoint("RIGHT", now.box, "TOPRIGHT", -right, -(y + lh / 2))
	now.title:SetText(text)
	return para(now.title, now.box, TEXT_X, y, lh, right + cw)
end
local function beneath(y, text, right)
	now.sub:SetText(text or "")
	if not text or text == "" then now.sub:Hide() return y end
	now.sub:Show()
	return para(now.sub, now.box, TEXT_X, y + u(1), u(19), right or PAD)
end

-- The way there: its mark, its words, and with more than one leg each of them beside a fine line.
local function hideWay()
	now.travelIcon:Hide() now.travel:SetText("") now.travel:Hide() now.branch:Hide()
	for _, l in ipairs(now.legs) do l:Hide() end
	now.travelHit:Hide()
end
local function layWay(y, pg, glyph, text, legs, one)
	y = y + u(4)
	local lh, x = u(20), TEXT_X + 21
	K.setGlyph(now.travelIcon, glyph)
	now.travelIcon:ClearAllPoints()
	now.travelIcon:SetPoint("CENTER", now.box, "TOPLEFT", TEXT_X + 7, -(y + lh / 2))
	now.travelIcon:Show()
	now.travel:Show()
	local top = y
	if type(text) == "table" then          -- the longest of these that keeps to one line
		line(now.travel, now.box, x, y, lh, PAD)
		for _, t in ipairs(text) do
			now.travel:SetText(t)
			if wide(now.travel) <= CARD - x - PAD then break end
		end
		y = y + lh
	else
		now.travel:SetText(text)
		if one then y = line(now.travel, now.box, x, y, lh, PAD) else y = para(now.travel, now.box, x, y, lh, PAD) end
	end
	local from = y
	for i, fs in ipairs(now.legs) do
		local l = legs and legs[i]
		fs:SetShown(l and true or false)
		if l then
			-- an aside ("(the pier may be a little off)") is no leg: the quietest ink
			fs:SetText(l:sub(1, 1) == "(" and (NR.hex(pg.dim) .. l .. "|r") or l)
			y = line(fs, now.box, x, y, lh, PAD)
		end
	end
	now.branch:SetShown(legs and true or false)
	if legs then
		now.branch:ClearAllPoints()
		now.branch:SetPoint("TOP", now.box, "TOPLEFT", TEXT_X + 7, -(from + u(2)))
		now.branch:SetHeight(math.max(PX, y - from - u(7)))
	end
	now.travelHit:ClearAllPoints()
	now.travelHit:SetPoint("TOPLEFT", now.box, "TOPLEFT", TEXT_X, -top)
	now.travelHit:SetPoint("BOTTOMRIGHT", now.box, "TOPRIGHT", -PAD, -y)
	now.travelHit:Show()
	return y
end

-- What the step box must not carry over from the last kind of step it showed.
local function clear()
	for _, b in ipairs(bars) do rawset(b, "campInfo", nil) rawset(b, "doneList", nil) b:EnableMouse(false) b:Hide() end
	now.campHead:Hide()
	now.yards:Hide() now.walk:Hide()
	farOf = nil
	hideWay()
	now.why:SetText("") now.why:Hide()
	now.after:SetText("") now.after:Hide()
	now.next:Hide()
	W.whyFull = nil
	W.zoneOver(false)
end

-- Skip and back, for the buttons, the keys and /ember next alike: the step on the card is the one that moves (a
-- dungeon's own while its tab is on the card, never the zone's behind it: Dec 31).
function W.skipStep()
	if W.sixty then NR.sixty.notNow()
	elseif W.dungeonStop then if W.dungeonStop.skip then NR.dungeon.skip() end
	else G.skip() end
end
function W.unskipStep()
	if W.sixty then NR.sixty.bringBack()
	elseif W.dungeonStop then if W.dungeonStop.back then NR.dungeon.unskip() end
	else G.back() end
end

local DG_KIND = { pickup = "pick", handin = "hand", done = "done", job = "take", elite = "fight" }
-- In a guided dungeon the card is only its next stop: the route waits outside.
local function drawStop(dg, y, pg)
	local boss = dg.stop and NR.dungeon.fights(dg.stop)      -- (one you may skip is a fight as well)
	local kind = dg.done and not dg.undone and "done" or DG_KIND[dg.glyph or ""] or boss and "fight" or "go"
	local flying = NR.flight and NR.flight.line()
	W.flying = flying and true or nil
	W.said = nil
	local at
	if flying then y, at = W.drawFlight(y, pg) else W.drawFlight(nil) end
	local mark = y + u(23) / 2
	local take = dg.pickup and dg.text:find("^Pick it up from ") and true or false      -- said as every other pickup is: "Pick up" and its name, then "from" whom
	y = heading(y, (boss and W.word("who", dg.name, pg)) or (dg.pickup and (take and "Pick up " or "") .. W.word("quest", dg.name, pg)) or dg.name)      -- (the row above says which step it is)
	-- one bright line for what to do now; what follows sits under it, quieter
	local text = dg.unsure and (dg.text:gsub("%.$", "") .. ". Nobody's checked this spot yet, so the pin may be off.") or (dg.text:gsub("%.$", ""))
	if dg.quest and text:find(dg.quest, 1, true) then
		local a, b = text:find(dg.quest, 1, true)
		text = text:sub(1, a - 1) .. W.word("quest", dg.quest, pg) .. text:sub(b + 1)
	end
	local lead, who, where = text:match("^(%u[%l ]- from )(.-)( in .+)$")
	if not lead then lead, who, where = text:match("^(%u[%l ]- to )(.-)( in .+)$") end
	if lead and not who:find("|", 1, true) then text = lead .. W.word("who", who, pg) .. where:gsub("^( in )(.+)$", function(a, b) return a .. W.word("place", b, pg) end) end
	if take then text = text:gsub("^Pick it up ", "") end
	local list = {}                    -- a pickup or hand-in on a dungeon's tab can be skipped, and brought back
	if dg.skip then list[1] = now.buttons[1] end
	if dg.back then list[#list + 1] = now.buttons[2] end
	partyHere()
	y = beneath(y, text, layMarks(list, y + u(1) + u(19) / 2))
	-- how to get to the giver, in the route's own words;
	-- in the air the flight says it instead
	local plan = not flying and NR.travel and NR.travel.plan or nil
	if plan and plan.text then
		local savedMin = (not NR.opt("compact") and plan.saved and plan.saved >= 60) and math.floor(plan.saved / 60 + 0.5) or nil
		-- one line, whatever the card's width: the whole way with what it saves, else the way, else the way
		-- without its minutes (the full words are in the tooltip). "saves" rides inside the minutes.
		local t = W.tidy(plan.text)
		local whole_ = t
		if savedMin then
			local inside = (t:gsub("%)$", (", saves %d min)"):format(savedMin)))
			whole_ = inside ~= t and inside or (t .. (", saves %d min"):format(savedMin))
		end
		local bare = (t:gsub(" %(about %d+ min%)$", ""))
		-- the narrowest card: the first thing to do. A flight and then a zeppelin names the flight
		--
		local least = bare:match("^(Fly to .-), then ") or bare:gsub("^Fly .- to ", "Fly to ")
		y = layWay(y, pg, TRAVEL_GLYPH[plan.kind] or "travel", { whole_, t, bare, least })
	end
	local after
	for _, l in ipairs(dg.more or {}) do if l then after = after and (after .. "\n" .. l) or l end end
	if after then
		if now.why.SetMaxLines then now.why:SetMaxLines(0) end
		now.why:SetText((W.tidy(after):gsub(", About ", ", about "))) now.why:Show()
		ink(now.why, pg.sub)
		y = para(now.why, now.box, TEXT_X, y + u(3), u(18), PAD)
	end
	return y, kind, mark, at
end

-- ---------------------------------------------------------------- a zone finished
-- The next zone's picture lies behind its name; one button leads you there, the words beside it open
-- the list. Built the first time a zone is finished.
function W.zoneOver(on)
	local z = now.over
	if not z then
		if not on then return end
		z = { lead = word(now.box, "tiny"), name = word(now.box, "title"), xp = word(now.box, "note") }
		now.over = z
		z.pic = win.way:CreateTexture(nil, "BACKGROUND")
		D.cut(win.way, z.pic, "melt-next")
		z.go = K.primary(now.box, 120, function()
			local n = NR.road and NR.road.next()
			if n and NR.road.takeZone then NR.road.takeZone(n) W.draw() end
		end)
		z.go:SetHeight(30)
		z.pick = CreateFrame("Button", nil, now.box)
		z.pick.t = word(z.pick, "small")
		z.pick.t:SetPoint("LEFT")
		z.pick.t:SetText("Pick another")
		z.pick:SetScript("OnClick", NR.timed(function(self) W.zoneMenu(self) end))
		z.pick:SetScript("OnEnter", function(self) ink(self.t, D.page().text) K.tip(self, "Pick another zone", W.zoneList()) end)
		z.pick:SetScript("OnLeave", function(self) ink(self.t, D.page().title) K.hideTip() end)
	end
	for _, t in pairs(z) do t:SetShown(on) end
	return z
end
-- "31 quests in 3 h 12 min": what you handed in on this route, and your time on it once it adds up
local function zoneSum()
	local n = 0
	for _, s in ipairs(G.route.steps) do if s.k == "turnin" and s.q and G.handedIn(s.q) then n = n + 1 end end
	if n == 0 then return nil end
	local c = NakisRoadChar
	local pay = c and c.zonePay and c.route and c.zonePay[c.route]
	local m = pay and math.floor((pay.secs or 0) / 60) or 0
	local t = m >= 60 and ("%d h %d min"):format(math.floor(m / 60), m % 60) or m >= 10 and ("%d min"):format(m) or nil
	return ("%d quest%s"):format(n, n == 1 and "" or "s") .. (t and " in " .. t or " done")
end
local function drawDone(y, pg)
	local mark, top = y + u(23) / 2, y
	W.said, W.flying = nil, nil
	W.drawFlight(nil)
	partyHere() layMarks({}, 0)
	y = heading(y, G.route.name .. " is done", "")
	local n = NR.road and NR.road.next()
	local sum = zoneSum()
	if not n and NR.road and NR.road.looking then      -- (a fifth of a second: the next zone is being weighed)
		return beneath(y, (sum and sum:gsub(" done$", " finished") .. ". " or "") .. "Nice work!"), "take", mark
	end
	if not n then
		local camp, run = NR.road and NR.road.rest and NR.road.rest(), not NR.sixty.guide and NR.dungeon and NR.dungeon.thin and NR.dungeon.thin()
		local until_ = camp and run and ("\nKill %s\nor run %s."):format(W.word("who", camp.name, pg), run.name)
			or camp and ("\nKill %s for XP."):format(W.word("who", camp.name, pg)) or run and ("\nRun %s for XP."):format(run.name) or ""
		y = beneath(y, (sum and sum:gsub(" done$", " finished") .. ". " or "") .. (NR.sixty.guide and "Nice work!\nClose this tab for your level 60 list." or "Nice work!\nNo other zone fits yet." .. until_))
		local plan = camp and NR.travel and NR.travel.plan
		if plan and plan.text then
			y = layWay(y + u(4), pg, TRAVEL_GLYPH[plan.kind] or "travel", W.tidy(plan.text), nil)
			ink(now.travel, pg.travel) paint(now.travelIcon, pg.travel)
		end
		return y, "take", mark
	end
	y = beneath(y, sum)
	local z = W.zoneOver(true)
	ink(z.lead, pg.dim) ink(z.name, pg.head) ink(z.xp, pg.sub) ink(z.pick.t, pg.title)
	z.lead:SetText(("Best next, for level %d"):format(UnitLevel("player") or 1))
	y = line(z.lead, now.box, TEXT_X, y + u(9), u(18), PAD)
	local t = K.typeOf("title", NR.skin())
	K.setFont(z.name, t[1], K.sizeOf(18))
	z.name:SetText(n.route.name)
	y = line(z.name, now.box, TEXT_X, y, u(23), PAD)
	local plan = NR.travel and NR.travel.plan
	if plan and plan.text then
		y = layWay(y - u(2), pg, TRAVEL_GLYPH[plan.kind] or "travel", W.tidy(plan.text), nil)
		ink(now.travel, pg.travel) paint(now.travelIcon, pg.travel)
	end
	local hour = NR.road.hour(n)
	local xp = hour and ("About %s XP an hour there"):format(NR.big(hour))
	local lv = n.lo == n.hi and ("Level %d"):format(n.lo) or ("Levels %d to %d"):format(n.lo, n.hi)
	z.xp:SetText(xp or ("%s, %d steps left"):format(lv, n.left))
	y = line(z.xp, now.box, TEXT_X + (plan and plan.text and 21 or 0), y, u(20), PAD)
	y = y + u(9)
	z.go:ClearAllPoints()
	z.go:SetPoint("TOPLEFT", now.box, "TOPLEFT", TEXT_X, -y)
	z.go:set("Take me there", false, ("Follow the %s guide from here"):format(n.route.name))
	local tight = TEXT_X + wide(z.go.t) + 36 + 20 + wide(z.pick.t) + PAD > CARD
	z.go:SetWidth(math.ceil(wide(z.go.t)) + (tight and 24 or 36))
	z.pick:ClearAllPoints()
	z.pick:SetPoint("LEFT", z.go, "RIGHT", tight and 13 or 20, 0)
	z.pick:SetSize(math.ceil(wide(z.pick.t)) + 2, 20)
	local skin = NR.skin()
	z.pic:SetShown(not skin.light and skin.kind ~= "tex")
	z.pic:ClearAllPoints()
	z.pic:SetPoint("TOPRIGHT", now.box, "TOPRIGHT", -1, -(top + u(20)))
	z.pic:SetSize(CARD - 2, 172)
	D.view(z.pic, n.route.zone, CARD - 2, 172, false, 0.86, 0.4)
	return y + 30 + u(8), "take", mark
end

-- At 60 (NR.atSixty) the card is drawn by NakisEmber_Sixty/Card.lua, with what this hands over.
-- the status row's top: small words keep clear of the bar's marks
function W.statusY() return u(W.Y.status) + math.floor((1 + math.max(0, 1 - S) * 2) / PX + 0.5) * PX end
function W.lend(e)
	e.CARD, e.D, e.LX, e.MAX_ROWS, e.PAD, e.S, e.TEXT_X = CARD, D, LX, MAX_ROWS, PAD, S, TEXT_X
	e.TRAVEL_GLYPH, e.beneath, e.head, e.heading, e.ink, e.layHead, e.layMarks = TRAVEL_GLYPH, beneath, head, heading, ink, layHead, layMarks
	e.layName, e.layScene, e.layWay, e.line, e.nextRows, e.now, e.para = layName, layScene, layWay, line, nextRows, now, para
	e.partyHere, e.rowH, e.stopSize, e.u, e.route, e.whole, e.wide = partyHere, rowH, stopSize, u, route, whole, wide
	e.win = win
end

local function drawStep(step, y, pg)
	local compact = NR.opt("compact")
	local quest, who = W.split(step)
	local unfinished = G.unfinished and G.unfinished(step)
	local flying = NR.flight and NR.flight.line()      -- in the air: when you land, in place of how to go
	W.flying = flying and true or nil
	local at
	if flying then y, at = W.drawFlight(y, pg) else W.drawFlight(nil) end
	local mark = y + u(23) / 2
	-- one row per counter: the route's own (items to bring, rep goals) first, then the game's
	local rows = rowsNow
	for k = #rows, 1, -1 do rows[k] = nil end
	local own = G.counters and G.counters(step)
	for _, c in ipairs(own or {}) do rows[#rows + 1] = c end
	-- a place without a name of its own (a spot to set something down): the one objective this spot is
	-- for leads, and nothing here is a kill, whatever the game files the credit under
	local mine = step.k == "do" and G.partOf and G.partOf(step)
	local objs = (step.k == "do" or unfinished) and step.q and NR.questLog.GetQuestObjectives and NR.questLog.GetQuestObjectives(step.q)
	for n, o in ipairs(objs or {}) do
		-- a step with its own counters shows only those, not the quest's other objectives
		if o.numRequired and o.numRequired > 0 and not own then
			local act, name = W.verb(o.text, o.type)
			if step.work == "use" and act == "Kill" and not (o.text or ""):find("slain") then act = nil end
			rows[#rows + 1] = { have = o.numFulfilled or 0, need = o.numRequired, done = o.finished,
				text = name ~= "" and name or ("%d/%d"):format(o.numFulfilled or 0, o.numRequired),
				act = act, name = name, count = ("%d/%d"):format(o.numFulfilled or 0, o.numRequired), mine = n == mine or nil,
				objIndex = n, kind = o.type }
		end
	end
	-- the headline is the thing to do, not the quest's name: the quest sits small beneath it
	local head, count, under = nil, "", who or ""
	local lead                                -- the goal the headline names, with its count
	if step.k == "accept" then
		head = "Pick up " .. quest
		local held = W.holding(step.q)
		if held then under = W.soft(under, held) end
	elseif step.k == "turnin" then
		head, under = "Hand in " .. quest, (who or ""):gsub("^hand in ?", "")
		if step.woven then under = under ~= "" and (under .. "  from your log") or "ready in your log" end
	else
		local open
		for _, r in ipairs(rows) do if r.mine and not r.done and r.name and r.name ~= "" then open = r end end
		if not open then for _, r in ipairs(rows) do if not r.done and r.name and r.name ~= "" then open = r break end end end
		if open then
			lead = open
			head, count, under = (open.act and open.act .. " " or "") .. open.name, open.count, quest
			local thing = open.mine and open.name:match("^(.-)%s+placed$")        -- a spot to set something down: what to do, not the game's tally
			if thing then head = "Place the " .. thing end
		elseif who then
			local act, name, figure = W.verb(who)
			if name ~= "" then head, count, under = (act and act .. " " or "") .. name, figure or "", quest end
		end
		if step.k == "do" and step.q then
			local idx, have, need
			if open and open.kind == "item" and not open.done and open.objIndex then
				idx, have, need = open.objIndex, open.have, open.need
			elseif objs then
				for n, o in ipairs(objs) do
					if o.type == "item" and not o.finished and o.numRequired and o.numRequired > (o.numFulfilled or 0) then
						idx, have, need = n, o.numFulfilled or 0, o.numRequired
						break
					end
				end
			end
			local hint = nil
			if idx then local _chance; _chance, hint = W.dropHint(step.q, idx, have, need) end      -- the card's line stays short: the chance itself lives in the bar's tooltip
			if hint then under = W.soft(under, hint) end
		end
	end
	head = (head or quest):gsub("^%l", string.upper)   -- a route's own words ("get 3 ...") still start the line big
	W.said = head                             -- the headline in plain words, for whoever wants to repeat it
	W.act = lead and lead.act or step.work == "kill" and "Kill" or nil
	head = W.tintHead(head, step, quest, pg)
	under = W.tintUnder(under, step, quest, pg)
	local part = step.q and G.part and G.part(step.q)
	-- an elite the banner below asks about says so once: there ("Elite ahead"), with its own "Do it with a group"
	local pick = NR.near and NR.near.pick
	local asked = step.elite and pick and pick.kind == "ask" and pick.what == "elite"
	-- the small marks at the right: skip, bring back, can't get, the party, a call for help
	local list = { now.buttons[1], now.buttons[2] }
	if step.q and G.cantGet then list[3] = now.buttons[3] end
	if partyHere() then list[#list + 1] = now.party end
	-- an elite's quest you have not finished: the call mark (never in a raid)
	if step.elite and step.q and (step.k == "accept" or step.k == "do") and G.callTime(step) and not asked and not (IsInRaid and IsInRaid()) then list[#list + 1] = now.call end
	local top, onTitle = y, flying and count == ""
	y = heading(y, unfinished and (NR.hex(pg.warn) .. "Finish first:|r " .. head) or head, count, onTitle and 21 + (#list - 1) * BTN + 14 or PAD)
	if onTitle then layMarks(list, top + (y - top) / 2) end
	-- under it: the quest or who to see, then what is worth knowing before you go
	local gap = under ~= "" and "  " or ""
	local tail = ""
	local function add(col, t) tail = tail .. (tail == "" and gap or "  ") .. NR.hex(col) .. t .. "|r" end
	if step.elite and not asked then add(pg.bad, "Elite,\194\160optional") end
	if step.guess then add(pg.warn, "best guess") end
	local risk = W.danger(step)                -- a quiet word, the whole warning in the tooltip
	if risk then add(D.mix(pg.bad, pg.sub, 0.5), (risk:gsub(" ", "\194\160"))) end      -- the warning's own red, half-way to the quiet ink: seen, never shouted; two words that never part
	local left = step.q and NR.keep and NR.keep.timeLeft(step.q)
	if left then add(left < 120 and pg.warn or pg.accent, NR.keep.clock(left) .. " left") end
	-- who else in the group is on this quest, and how far (Group.lua): "Ana 3/8"
	local mates = step.q and NR.group and NR.group.line(step.q)
	if mates then add(pg.good, mates) end
	-- "part 1 of 4" never wraps a lone figure onto a row: shorter ("1/4"), then left out
	local parts = { "" }
	if part then parts = { gap .. NR.hex(pg.dim) .. ("part %d of %d|r"):format(part[1], part[2]), gap .. NR.hex(pg.dim) .. ("%d/%d|r"):format(part[1], part[2]), "" } end
	local d = not flying and farWords(step, CARD - TEXT_X - (21 + (#list - 1) * BTN + 14))
	local subRight = not (d or onTitle) and 21 + (#list - 1) * BTN + 14 or PAD
	local text
	for _, p in ipairs(parts) do
		text = under .. p .. tail
		now.sub:SetText(text)
		if wide(now.sub) <= CARD - TEXT_X - subRight then break end
	end
	if not (d or onTitle) then layMarks(list, y + u(1) + u(19) / 2) end
	local before = y
	y = beneath(y, text, subRight)
	if y == before and not (d or onTitle) then y = y + u(21) end
	-- how far, how long, and the marks
	if d then
		local lh = u(21)
		y = y + u(2)
		line(now.yards, now.box, TEXT_X, y, lh, PAD) now.yards:SetWidth(math.ceil(wide(now.yards)) + 1)
		line(now.walk, now.box, TEXT_X + math.ceil(wide(now.yards)) + 9, y, lh, layMarks(list, y + lh / 2))
		now.yards:Show() now.walk:Show()
		y = y + lh
	end
	-- one quiet why, two lines at most; cut short, the whole of it is in the step's tooltip (hover the step).
	-- It stays for the step it explains, then goes.
	local open = #rows == 0
	for _, r in ipairs(rows) do if not r.done then open = true break end end
	local why = not compact and G.why or nil
	-- a target that only shows up once called:
	-- what to do first, while the work is still open
	local first = step.k == "accept" and not compact and G.logFull() and "Your quest log is full. Abandon a quest you don't need, then you can take this one."
		or not why and step.first and step.k == "do" and not compact and open and step.first or nil
	-- where a collect step's item drops, and how often: worked
	-- out once per step and map, never per frame, and only while something is still to gather
	if not (why or first) and step.k == "do" and step.q and not compact and open and #rows > 0 then why = W.dropFor(step.q) end
	W.whyFull = not flying and (first or why) or nil      -- (in the air the flight has its own two lines)
	if W.whyFull then
		now.why:SetText(W.tidy(W.whyFull))
		ink(now.why, first and pg.title or pg.sub)
		now.why:Show()
		if now.why.SetMaxLines then now.why:SetMaxLines(2) end      -- the whole sentence where it can, never a third line
		y = para(now.why, now.box, TEXT_X, y + u(2), u(18), PAD)
	end
	y = W.drawThread(step, y, pg)
	-- the goals under the headline: the one it names already shows its count, so the others are
	-- listed, each with a small diamond and its live count; the finished ones fold into one quiet
	-- "2 done" line (hover it for which). Folded card: just the open ones.
	local nRows, nDone, doneList = 0, 0, rawget(now, "doneList") or {}
	rawset(now, "doneList", doneList)
	for k = #doneList, 1, -1 do doneList[k] = nil end
	local function goal(g)
		if nRows == 0 then y = y + u(4) end
		nRows = nRows + 1
		y = W.goalLine(bars[nRows], g, y, pg)
		return bars[nRows]
	end
	for _, o in ipairs(rows) do
		if o.done then
			nDone = nDone + 1
			doneList[nDone] = o.name ~= "" and o.name or o.text
		elseif o ~= lead and nRows < GOALS then
			local kind = (o.act == "Kill" and "who") or (o.kind == "item" and "item") or nil
			local name = (o.name and o.name ~= "") and o.name or nil
			goal({ text = name and (kind and W.word(kind, name, pg) or name) or o.text, count = o.count, mine = o.mine and #rows > 1 or nil })
		end
	end
	if nDone > 0 and (nRows > 0 or lead) and not compact and nRows < BARS then
		local b = goal({ text = ("%d done"):format(nDone), done = true })
		rawset(b, "doneList", doneList)
		b:EnableMouse(true)
	end
	local camp = (step.k == "do" and not compact and G.campOverlap) and G.campOverlap(step) or nil
	local nCamp = camp and math.min(#camp, BARS - nRows) or 0
	if nCamp > 0 then
		now.campHead:SetText("Also nearby")
		now.campHead:Show()
		y = line(now.campHead, now.box, TEXT_X, y + u(4), u(18), PAD)
		nRows = math.max(nRows, 1) == nRows and nRows or 0
		for j = 1, nCamp do
			local b, co = bars[nRows + j], camp[j]
			local have, need = co.have or 0, math.max(1, co.need or 1)
			rawset(b, "campInfo", co)
			b:EnableMouse(true)
			local act, cname = W.verb(co.text, co.kind)
			local kind = (act == "Kill" and "who") or (co.kind == "item" and "item") or nil
			local words = (cname and cname ~= "") and cname or ("%d/%d"):format(have, need)
			y = W.goalLine(b, { text = kind and not co.done and W.word(kind, words, pg) or words, count = ("%d/%d"):format(have, need), done = co.done }, y, pg)
		end
	end
	-- how to get there
	local T = wayOf(step)
	local plan = not flying and T and T.plan or nil
	local hs = not plan and not flying and not compact and T and T.hearthSoon
	local hh = not plan and not flying and not hs and not compact and T and T.hearthHold
	if plan and plan.text then
		local glyph, legs = TRAVEL_GLYPH[plan.kind] or "travel", plan.legs
		local savedMin = (not compact and plan.saved and plan.saved >= 60) and math.floor(plan.saved / 60 + 0.5) or nil
		if legs and compact then
			-- a short card: the legs folded into one line, and only their names on a narrow one
			local words = {}
			for _, l in ipairs(legs) do
				if l:sub(1, 1) ~= "(" then words[#words + 1] = (l:match("^(%a+)") or l):lower() end      -- (an aside is not a leg)
			end
			words[1] = words[1]:gsub("^%l", string.upper)
			local all = table.concat(words, ", ")
			y = layWay(y, pg, glyph, { ("%s, about %d min"):format(all, plan.mins), ("%s, %d min"):format(all, plan.mins) })
		elseif legs then
			y = layWay(y, pg, glyph, savedMin and ("About %d min there (saves %d min)"):format(plan.mins, savedMin) or ("About %d min there"):format(plan.mins), legs, true)
		else
			-- what it saves rides inside the minutes, as on a dungeon's card: a lone dot read as a comma
			local t = W.tidy(plan.text)
			local inside = savedMin and (t:gsub("%)$", (", saves %d min)"):format(savedMin))) or t
			y = layWay(y, pg, glyph, (savedMin and inside == t) and ("%s (saves %d min)"):format(t, savedMin) or inside)
		end
	elseif hs then
		local rem = hs.readyAt and math.max(0, hs.readyAt - (GetTime and GetTime() or 0)) or (hs.left or 0)
		local rs = math.max(0, math.floor(rem + 0.5))
		local clock = ("%d:%02d"):format(math.floor(rs / 60), rs % 60)
		y = layWay(y, pg, "hearth", (hs.save and hs.save >= 60)
			and ("Hearth to %s in %s (saves %d min)"):format(hs.bind, clock, math.floor(hs.save / 60 + 0.5))
			or ("Hearth to %s in %s"):format(hs.bind, clock))
	elseif hh then
		y = layWay(y, pg, "hearth", ("Hearth later for %s (saves about %d min)"):format(hh.title, math.max(1, math.floor((hh.save or 0) / 60 + 0.5))))
	end
	if flying then W.drawNear(nil, pg) else y = W.drawNear(y, pg) end
	-- folded, the coming rows are gone: one quiet line says what comes after this
	local after = compact and not NR.opt("quiet") and G.route and G.upcoming and G.route.steps[G.upcoming(1)[1] or 0]
	if after then
		now.after:SetText("Then " .. W.stepWords(after, pg))
		if wide(now.after) > CARD - TEXT_X - PAD then now.after:SetText("Then " .. W.word("quest", (W.split(after)), pg)) end
		now.after:Show()
		y = line(now.after, now.box, TEXT_X, y + u(4), u(20), PAD)
	end
	return y, D.kindOf(step, unfinished and "Kill" or W.act), mark, at
end

-- The step to do, whatever it is: what to say about it comes from drawStep, drawStop or drawDone; the
-- box it stands in, its mark and the light behind it are the same for all of them. Returns how far down
-- the card it ends and where its mark is.
local function drawNow(step, top)
	local skin, pg = NR.skin(), D.page()
	local framed = skin.kind ~= "pln"
	clear()
	now.box:ClearAllPoints()
	now.box:SetPoint("TOPLEFT", win, "TOPLEFT", 0, -top)
	now.box:SetWidth(CARD)
	local dg = W.dungeonStop
	local y = framed and u(13) or u(7)
	local kind, mark, at
	local sixty = not dg and W.sixty
	if now.sixtyGo and not sixty then now.sixtyGo:Hide() end
	if dg or not step then W.drawThread(nil, y, pg) W.drawNear(nil, pg) end
	if sixty then
		y, kind, mark, at = NR.sixty.draw(sixty, y, pg)
	elseif dg then y, kind, mark, at = drawStop(dg, y, pg)
	elseif step then y, kind, mark, at = drawStep(step, y, pg)
	else y, kind, mark = drawDone(y, pg) end
	W.nowKind = kind
	local h = y + (framed and u(14) or u(2))
	now.box:SetHeight(h)
	-- in the air the lit mark is the flight's; the step you land for waits under it as a quiet stop
	local lit = at or mark
	now.node:set(at and "fly" or kind, route(pg), 25 * math.min(1, math.max(0.8, S)))
	now.node.gem:ClearAllPoints()
	now.node.gem:SetPoint("CENTER", now.box, "TOPLEFT", LX, -lit)
	now.node.lamp:SetShown(not framed or not skin.light)
	now.next:SetShown(at and true or false)
	if at then
		D.stop(now.next, kind, route(pg), stopSize(16 * math.min(1, math.max(0.8, S))))
		now.next:ClearAllPoints()
		now.next:SetPoint("CENTER", now.box, "TOPLEFT", LX, -mark)
	end
	now.lamp:ClearAllPoints()
	now.lamp:SetPoint("LEFT", win, "TOPLEFT", 0, -(top + lit + u(6)))
	if framed then
		now.ground:ClearAllPoints()
		now.ground:SetPoint("TOPLEFT", win, "TOPLEFT", 9, -(top + u(5)))
		now.ground:SetPoint("BOTTOMRIGHT", win, "TOPRIGHT", -9, -(top + h - u(6)))
	end
	now.plate:ClearAllPoints()
	now.plate:SetPoint("TOPLEFT", win, "TOPLEFT", 1, -top)
	now.plate:SetPoint("BOTTOMRIGHT", win, "TOPRIGHT", -1, -(top + h))
	return top + h, top + lit, at and top + mark or nil
end

-- The zones that fit you now, for the zone offer's hover and its right-click list:
-- "Thousand Needles  ·  likely 14,000 XP an hour  ·  6 min there" and its why
local function zoneRow(z)
	local n = NR.big
	local bits = { z.name }
	if z.hour then bits[#bits + 1] = (z.here and "about %s XP an hour" or "likely %s XP an hour"):format(n(z.hour)) end
	if z.here then bits[#bits + 1] = NR.picker and NR.picker.there and not NR.picker.there() and "you are on it" or "you are here"
	elseif z.mins then bits[#bits + 1] = ("%d min there"):format(math.max(1, z.mins)) end
	return table.concat(bits, ", ")
end
W.zoneRow = zoneRow
function W.zoneList()
	local list = NR.road and NR.road.zones and NR.road.zones(3) or {}
	local out = {}
	for _, z in ipairs(list) do
		out[#out + 1] = zoneRow(z)
		if z.why and z.why ~= "" then out[#out + 1] = "   " .. z.why end
	end
	return #out > 0 and table.concat(out, "\n") or nil
end
function W.zoneMenu(owner)
	local list = NR.road and NR.road.zones and NR.road.zones(3) or {}
	if #list == 0 or not (MenuUtil and MenuUtil.CreateContextMenu) then return end
	MenuUtil.CreateContextMenu(owner, function(_, root)
		root:CreateTitle("Pick a zone")
		for _, z in ipairs(list) do
			root:CreateButton(zoneRow(z), function()
				if z.here then if NR.road.keepZone then NR.road.keepZone() end
				elseif NR.road.takeZone and NR.routes and NR.routes[z.key] then z.route = NR.routes[z.key] NR.road.takeZone(z) end
				if NR.near then NR.near.update() end
			end)
		end
	end)
end

-- A dungeon offer's one line, as the escort's: its name in the accent, then how long and what it
-- pays in the soft ink ("Razorfen Kraul, about 40 min, 24,800 XP"). `drop` 1 leaves the time
-- out, 2 the XP too: a narrow card keeps the name whole.
function W.dungeonLabel(p, drop)
	local o = p.dungeon
	local text = o.line or ((o.name or "") .. "  ·  " .. (o.words or p.text or ""))
	local name, rest = nil, {}
	for seg in (text:gsub("%s*·%s*", "\31")):gmatch("[^\31]+") do
		if not name then name = o.wing and (seg:gsub(": ", ", ", 1)) or seg     -- a wing: "Scarlet Monastery, Graveyard"
		elseif not ((drop or 0) >= 1 and seg:find(" min") or (drop or 0) >= 2 and seg:find("XP")) then rest[#rest + 1] = seg end
	end
	if #rest == 0 then return name or "" end
	return ("%s%s, %s|r"):format(name, NR.hex(p.pg.soft), table.concat(rest, ", "))
end
-- What the "While you're here" box says on its first line.
local ASKS = {      -- what it is, then what a click does
	low = "Below your level", pace = "Your pace", zone = "Next zone", mine = "Just your quests", own = "Just your quests?",
}
local DOES = { pace = "click for Speed", zone = "click to go", mine = "click for the whole route", own = "Click for yes" }
local function nearLabel(p)
	p.pg = p.pg or D.page()              -- (a new pick, written before the card is drawn again)
	local soft = NR.hex(p.pg.soft)
	if ASKS[p.kind] then
		return ("%s%s%s %s|r"):format(ASKS[p.kind], soft, p.kind == "own" and "" or ",", DOES[p.kind] or p.one and "click to skip it" or "click to skip them")
	elseif p.kind == "why" then          -- the quest you just skipped, by name
		return ("%sSkipped|r %s%s%s Why?|r"):format(soft, W.word("quest", p.text or "it", p.pg), soft, (p.text or ""):find("[?!]$") and "" or ".")
	elseif p.kind == "ask" then          -- an escort or an elite at the pickup: your call, before the walk
		return ("%s%s, %s|r"):format(p.what == "elite" and "Elite ahead" or "Escort ahead", soft, W.tidy(p.text or ""))
	elseif p.kind == "dungeon" then      -- a dungeon at your level: the escort's one line, its name and what a run costs and pays
		return W.dungeonLabel(p, 0)
	elseif p.kind == "trip" then         -- finished quests waiting elsewhere, before a guide you just started
		return NR.trip.ask(p.trip)
	elseif p.kind == "tour" then         -- on that trip (its x stops it)
		return ("Handing in quests%s, %d to go|r"):format(soft, p.one or 1)
	end
	-- (a named target is noticed from further out than "here": it is close by). How far stands on its
	-- own at the right, beside the x (W.nearFar).
	return ("%s%s"):format(p.kind == "target" and "Close by" or "While you're here", NR.near.going() and ", arrow on it" or "")
end

-- ---------------------------------------------------------------- the flight
-- In the air: the sky you fly under, where from and where to, the arc
-- between them with a bead where you are, the time left large under it, and two facts that change, the
-- rows five seconds apart (FlightCard.lua). With no known time the arc is all ahead of you and the clock
-- counts up. A short card (Quiet, or folded) keeps one fact. Built on your first flight; the tick moves
-- the bead and sets words, nothing is laid out again in the air.
local FLY_BEAT = 5                          -- row 1 changes fact at 10 s, 20 s ...; row 2 at 15 s, 25 s ... (never at 5 s)
local ARC, DOTS = 16, 38                    -- the flown line's pieces, the dots ahead
local function clockOf(s) s = math.max(0, math.floor(s + 0.5)) return ("%d:%02d"):format(math.floor(s / 60), s % 60) end
-- the time to show and how far along you are (nil: no known time, so no ember and no flown line)
function W.flightTime()
	local st = NR.flight and NR.flight.state and NR.flight.state()
	if not (st and st.started) then return nil end
	local gone = GetTime() - st.started
	if not st.total then return clockOf(gone), nil, true end
	local left = st.total - gone
	if left <= -30 then return clockOf(gone), 1, true end    -- well past the estimate: count what you have flown
	if left <= 0 then return "landing", 1 end
	return clockOf(left), math.min(1, math.max(0, gone / st.total))
end
local function short(name) return name and (name:match("^[^,]+") or name) or "" end
-- the clock's words and the small note beside it
local function flyWords(words, counting)
	if counting then return words or "", "counting up" end
	if words == "landing" then return "0:00", "landing" end
	return words or "", "to landing"
end
-- the arc: a rise and a long glide, in the drawing's own 246 by 62
local CURVE = { { 4, 52 }, { 50, 2 }, { 140, -10 }, { 216, 16 } }
local function onArc(k, w)
	local a, b, c, d = (1 - k) ^ 3, 3 * k * (1 - k) ^ 2, 3 * k * k * (1 - k), k ^ 3
	local x = a * CURVE[1][1] + b * CURVE[2][1] + c * CURVE[3][1] + d * CURVE[4][1]
	return x * w / 246, a * CURVE[1][2] + b * CURVE[2][2] + c * CURVE[3][2] + d * CURVE[4][2]
end
local function flyParts()
	local f = now.fly
	if f then return f end
	f = { runs = {}, dots = {}, facts = {}, marks = {} }
	now.fly = f
	f.sky = win.way:CreateTexture(nil, "BACKGROUND")
	D.cut(win.way, f.sky, "melt-fly")
	f.sky:Hide()
	f.haze = win.way:CreateTexture(nil, "BACKGROUND", nil, 1)      -- a soft shade in the card's colour, behind the time and what it counts
	f.haze:SetTexture(K.ART .. "arrow-words")
	local a = CreateFrame("Frame", nil, now.box)
	f.arc = a
	f.home = D.mark(a, "gem", 9, "ARTWORK", 3)
	f.land = D.mark(a, "ring", 12, "ARTWORK", 3)
	D.shape(f.land, "open", 13)
	for i = 1, ARC do
		if a.CreateLine then      -- the line and the light it throws, as the Journey draws its route
			local l, glow = a:CreateLine(nil, "ARTWORK", nil, 1), a:CreateLine(nil, "BORDER", nil, 1)
			l:SetTexture(K.WHITE) l:SetThickness(3)
			glow:SetTexture(K.WHITE) glow:SetThickness(6)
			l.glow = glow
			f.runs[i] = l
		end
	end
	for i = 1, DOTS do f.dots[i] = D.mark(a, "bead", 2.8, "ARTWORK") end
	f.halo = a:CreateTexture(nil, "ARTWORK", nil, 4)
	f.halo:SetTexture(D.ART .. "glow")
	f.halo:SetSize(30, 30)
	f.bead = D.mark(a, "bead", 9, "OVERLAY", 1)
	f.halo:SetPoint("CENTER", f.bead, "CENTER", 0, 0)
	f.from, f.to = word(now.box, "note"), word(now.box, "step")
	f.time, f.note = word(now.box, "clock"), word(now.box, "body")
	for i = 1, 2 do
		f.marks[i] = flat(now.box, "ARTWORK")
		f.facts[i] = word(now.box, "small")
	end
	return f
end
local function flyHide(f)
	for _, t in ipairs({ f.sky, f.haze, f.arc, f.from, f.to, f.time, f.note }) do t:Hide() end
	for i = 1, 2 do f.facts[i]:Hide() f.marks[i]:Hide() end
end
-- The bead, the lit line behind it and the dots ahead, from how far along you are (nil: no known time).
local function flyPlace(f, frac)
	local w, way = f.width or 246, f.way
	local k0 = frac or 0
	local px, py = onArc(0, w)
	for i, l in ipairs(f.runs) do
		local k = i / ARC
		local on = (i - 1) / ARC < k0      -- (the last piece ends at the bead)
		l:SetShown(on) l.glow:SetShown(on)
		if on then
			local x, y = onArc(math.min(k, k0), w)
			local d = i > 1 and 0.35 / math.max(0.35, math.sqrt((x - px) ^ 2 + (y - py) ^ 2)) or 0      -- a hair of overlap: no gap between two pieces
			l:SetStartPoint("TOPLEFT", f.arc, px - (x - px) * d, (y - py) * d - py)
			l:SetEndPoint("TOPLEFT", f.arc, x, -y)
			l.glow:SetStartPoint("TOPLEFT", f.arc, px, -py)
			l.glow:SetEndPoint("TOPLEFT", f.arc, x, -y)
			local c = D.mix(way.deep, way.lit, math.min(1, i / ARC / math.max(k0, 0.01)))
			l:SetVertexColor(c[1], c[2], c[3], 1)
			l.glow:SetVertexColor(c[1], c[2], c[3], 0.28)
			px, py = x, y
		end
	end
	for i, t in ipairs(f.dots) do
		local k = (i - 0.5) / DOTS
		t:SetShown(k > k0 + (frac and 0.025 or 0) and k < 0.965)
	end
	f.bead:ClearAllPoints()
	local x, y = onArc(k0, w)
	f.bead:SetPoint("CENTER", f.arc, "TOPLEFT", x, -y)
	f.bead:SetShown(frac ~= nil) f.halo:SetShown(frac ~= nil)
end
-- Lays the flight out at `y` down the step and returns how far down it ends and where its mark is;
-- W.drawFlight(nil) hides it.
function W.drawFlight(y, pg)
	if y == nil then
		W.flyTick = nil
		if now.fly then flyHide(now.fly) end
		return
	end
	local f = flyParts()
	local skin = NR.skin()
	local st = NR.flight.state and NR.flight.state() or {}
	local compact = NR.opt("compact")
	f.way = route(pg)
	-- the sky
	local open = skin.kind == "pln" and not skin.light and skin.key ~= "contrast"
	local h = compact and 156 or 176
	f.sky:SetShown(open)
	if open then
		f.sky:ClearAllPoints()
		f.sky:SetPoint("TOPLEFT", now.box, "TOPLEFT", 1, -(y + 20)) f.sky:SetPoint("TOPRIGHT", now.box, "TOPRIGHT", -1, -(y + 20))
		f.sky:SetHeight(h)
		f.sky:SetAlpha(0.86)
		local map
		for _, n in pairs(st.to and NR.flights or {}) do if n[5] == st.to then map = D.landOf(n[1]) break end end
		D.view(f.sky, D.places() and (map == 1412 or map == 1434) and "fly-" .. map or map or G.route.zone, CARD - 2, h, false, 0.6, 0.4)
	end
	-- where from, where to
	local from = short(st.from)
	local mark = y + u(18) / 2
	f.from:SetShown(from ~= "")
	if from ~= "" then
		f.from:SetText("From " .. from)
		ink(f.from, pg.sub)
		y = line(f.from, now.box, TEXT_X, y, u(18), PAD)
	else mark = y + u(23) / 2 end
	f.to:SetText("Fly to " .. NR.hex(pg.title) .. short(st.to) .. "|r")
	ink(f.to, pg.text)
	f.to:Show()
	y = para(f.to, now.box, TEXT_X, y, u(24), PAD)
	-- the arc
	local w = CARD - TEXT_X - PAD
	f.width = w
	f.arc:ClearAllPoints()
	f.arc:SetPoint("TOPLEFT", now.box, "TOPLEFT", TEXT_X, -(y + 2))
	f.arc:SetSize(w, 62)
	f.arc:Show()
	paint(f.home, D.mix(f.way.accent, f.way.bg, 0.55))
	paint(f.land, pg.text)
	paint(f.halo, f.way.accent, skin.light and 0.4 or 0.85)
	paint(f.bead, f.way.lit)
	local hx, hy = onArc(0, w)
	f.home:ClearAllPoints() f.home:SetPoint("CENTER", f.arc, "TOPLEFT", hx, -hy)
	hx, hy = onArc(1, w)
	f.land:ClearAllPoints() f.land:SetPoint("CENTER", f.arc, "TOPLEFT", hx, -hy)
	for i, t in ipairs(f.dots) do
		local x, yy = onArc((i - 0.5) / DOTS, w)
		t:ClearAllPoints()
		t:SetPoint("CENTER", f.arc, "TOPLEFT", x, -yy)
		paint(t, pg.light and pg.sub or pg.btnInk or pg.text, 0.62)
	end
	local words, frac, counting = W.flightTime()
	f.counting = counting and true or false
	flyPlace(f, frac)
	y = y + 64
	-- the time, large, and what it counts beside it
	local clock, note = flyWords(words, counting)
	f.time:SetText(clock)
	ink(f.time, pg.text)
	line(f.time, now.box, TEXT_X, y, u(38), PAD)
	f.time:SetWidth(0)
	f.note:SetText(note)
	ink(f.note, pg.soft)
	f.note:SetWidth(0)
	f.note:ClearAllPoints()
	f.note:SetPoint("BOTTOMLEFT", f.time, "BOTTOMRIGHT", 8, whole((K.lineH(f.time) - K.lineH(f.note)) * 0.24))
	f.haze:SetShown(open)
	f.haze:SetVertexColor(skin.shade[1], skin.shade[2], skin.shade[3], 0.75)
	f.haze:ClearAllPoints()
	f.haze:SetPoint("TOPLEFT", f.time, "TOPLEFT", -24, 8) f.haze:SetPoint("BOTTOMRIGHT", f.note, "BOTTOMRIGHT", 30, -16)
	f.time:Show() f.note:Show()
	y = y + u(38) + (compact and u(4) or u(10))
	-- the facts: two, or one on a short card: the news of a first flight on this route, else about you
	local lines = NR.flightCard and NR.flightCard.lines or {}
	if compact then lines = { (counting and "Timer running. No previous time yet.") or (lines[2] == "First time on this route!" and lines[2]) or lines[1] } end
	for i = 1, 2 do
		local t, m = f.facts[i], f.marks[i]
		t:SetShown(lines[i] and true or false) m:SetShown(lines[i] and true or false)
		if lines[i] then
			t:SetText(lines[i])
			ink(t, pg.soft)
			t:SetAlpha(1)
			local lh = u(21)
			m:ClearAllPoints()
			m:SetPoint("LEFT", now.box, "TOPLEFT", TEXT_X, -(y + lh / 2))
			m:SetSize(whole(2), whole(10))
			paint(m, pg.accent)
			y = line(t, now.box, TEXT_X + 12, y, lh, PAD)
		end
	end
	return y + u(12), mark
end
-- The flight timer's tick: the time and the bead move, and the facts change on a beat (row 1 at
-- 10 s, 20 s ..., row 2 at 15 s, 25 s ...), each with a short fade. A short card keeps one fact and holds still.
function W.flightText()
	local f = now.fly
	if not (W.flying and f and f.time:IsShown()) then return end
	local compact = NR.opt("compact")
	W.flyTick = (W.flyTick or 0) + 1
	local words, frac, counting = W.flightTime()
	local clock, note = flyWords(words, counting)
	f.time:SetText(clock)
	f.note:SetText(note)
	flyPlace(f, frac)
	if (counting and true or false) ~= f.counting then       -- the estimate ran out: say it counts up now
		f.counting = counting and true or false
		if compact and f.facts[1]:IsShown() then f.facts[1]:SetText(counting and "Timer running. No previous time yet." or (NR.flightCard and NR.flightCard.lines[1]) or "") end
	end
	if compact or not NR.flightCard then return end
	local at = W.flyTick % (FLY_BEAT * 2)
	local row = (at == 0 and 1) or (at == FLY_BEAT and W.flyTick > FLY_BEAT and 2) or nil
	row = row and NR.flightCard.step(row)
	if row then
		local t = f.facts[row]
		t:SetText(NR.flightCard.lines[row])
		K.fade(t, 0, 1, 0.35)
	end
end

-- ---------------------------------------------------------------- "While you're here"
-- The box's offers that are a question, not a place: no distance, the x answers "no"
W.OFFER = { why = true, low = true, pace = true, zone = true, ask = true, mine = true, own = true, dungeon = true, trip = true, tour = true }
-- An escort or an elite before the walk: one small banner, two plain choices. Skip it, or keep it
-- (an elite's "keep" asks in chat for a group, as the call mark does). Built the first time one shows.
local function askChoices(near)
	local c = rawget(near, "choices")
	if c then return c end
	c = {}
	local function choice(fn)
		local b = CreateFrame("Button", nil, near)
		b.t = word(b, "bold")
		b.t:SetPoint("LEFT")
		b:SetHeight(19)
		b:SetScript("OnClick", NR.timed(function()
			K.hideTip()
			if rawget(b, "why") then
				-- a double click on "It's a bug" must not land on one of the four words that take its place
				local t = GetTime()
				if t < (c.wait or 0) then return end
				if b.why == "bug" then c.wait = t + 0.5 end
				NR.learn.answer(b.why) if NR.near then NR.near.update() end return end
			fn(b)
		end))
		b:SetScript("OnEnter", function(self) ink(self.t, D.page().text) if self.tipText then K.tip(win, self.tipText, self.tipMore, nil, self) end end)
		b:SetScript("OnLeave", function(self) ink(self.t, D.page().title) K.hideTip() end)
		return b
	end
	c.skip = choice(function() if NR.near then NR.near.go() end end)
	c.skip.tipText = "Skip this quest. The < on the card brings it back."
	c.keep = choice(function(self)
		local s = G.route and G.index and G.route.steps[G.index]
		if self.group and s and s.q and NR.herald and NR.herald.callForGroup then
			NR.herald.callForGroup(s.q, G.titleOf and G.titleOf(s) or nil)
		end
		if NR.near then NR.near.wave() end          -- kept: never asked about this one again
	end)
	c.third = choice(function() end)
	c.third:Hide()
	c.new = choice      -- (a fourth word, made the first time something was wrong)
	rawset(near, "choices", c)
	rawset(near, "yes", c.skip) rawset(near, "no", c.keep)      -- a dungeon's "Take me there" and "Not this one" are the same two
	return c
end
W.askChoices = askChoices
-- After a skip: whose was it? The three answers go to Learn.lua L.answer.
local WHY = {
	{ "bug", "It's a bug", "Something was wrong with the quest or the guide.\n" .. (NR.forUs() and "Saved so it can be fixed." or NR.TELL) },
	{ "mine", "Not for me", "Your choice. Skip a few of the same kind and the guide shows fewer of them." },
	{ "later", "Not now", "Too hard, no group, no time. The guide learns nothing from it." },
}
-- ...and when something was wrong, what: Learn.lua L.WRONG.
local WRONG = {
	{ "notHere", "Not available", "It isn't here, or you can't get it." },
	{ "questBug", "Quest bug", "The quest itself is broken in the game." },
	{ "wrongSpot", "Wrong location", "The guide led you to the wrong place." },
	{ "done", "Already done", "You did this before, and the guide still sent you." },
}
-- -> how many rows the words take
local function layChoices(near, p, pg, room, down)
	local c = askChoices(near)
	local row = { c.skip, c.keep, p.kind == "why" and c.third or nil }
	if p.kind == "why" then
		c.keep.group = nil
		local words = p.wrong and WRONG or WHY
		if p.wrong then
			c.fourth = c.fourth or c.new(function() end)
			row[4] = c.fourth
		end
		for i, b in ipairs(row) do
			b.t:SetText(words[i][2])
			b.tipText, b.tipMore, b.why = words[i][3], nil, words[i][1]
		end
	elseif p.kind == "trip" then
		-- under the places: hand them in first, or straight into the zone
		local yes, no = NR.trip.answers()
		c.keep.group = nil
		c.skip.t:SetText(yes)
		c.keep.t:SetText(no)
		if wide(c.skip.t) + 24 + wide(c.keep.t) > room then c.keep.t:SetText("Not now") end
		c.skip.tipText, c.skip.tipMore = NR.trip.tip(p.trip)
		c.keep.tipText, c.keep.tipMore = p.trip.quick and NR.trip.NO_HOP or NR.trip.NO, nil
	elseif p.kind == "dungeon" then
		-- under its line: Take me there (its hover has the figures), or Not this one (asked once per dungeon)
		c.keep.group = nil
		c.skip.t:SetText("Take me there")
		c.keep.t:SetText("Not this one")
		c.skip.tipText, c.skip.tipMore = nil, nil
		if NR.dungeon and NR.dungeon.offerTip then c.skip.tipText, c.skip.tipMore = NR.dungeon.offerTip(p.dungeon) end
		c.keep.tipMore = nil
		c.keep.tipText = p.dungeon.keepTip or "Embertrace won't suggest this dungeon again on this character. You can still start it from Dungeon Guides."
	else
		local group = p.what == "elite" and NR.herald and NR.herald.callForGroup and not (IsInRaid and IsInRaid())
		local far = group and not G.callTime(G.route and G.index and G.route.steps[G.index])
		if far then group = nil end
		c.keep.group = group and true or nil
		c.skip.t:SetText("Skip it")
		c.skip.tipText, c.skip.tipMore, c.keep.tipMore = "Skip this quest. The < on the card brings it back.", nil, nil
		c.keep.t:SetText(group and "Do it with a group" or "Keep it")
		c.keep.tipText = group and "Keep the quest and ask in chat for a group.\nPosts one line when you click, never by itself." or far and "Keep this quest. You can ask for a group once you're close to picking it up." or "Keep this quest and don't ask again."
		if group and wide(c.skip.t) + 24 + wide(c.keep.t) > room then c.keep.t:SetText("Find a group") end
	end
	local x, gap, rows = 12, 24, 1
	local col = p.kind == "why" and p.wrong and 0 or nil      -- four words: two columns that line up, whatever the card's width
	if col then
		local two = 0
		for i = 1, #row, 2 do col, two = math.max(col, math.ceil(wide(row[i].t)) + 2), math.max(two, math.ceil(wide(row[i + 1].t)) + 2) end
		gap = math.min(gap, room + 13 - col - two)      -- a narrow card: closer together before they pass its margin,
		if gap < 8 then col = nil end                   -- and one under the other when two don't fit
	elseif p.kind == "why" then      -- three words at a large text size: closer together before they touch the edge
		local over = 12 + wide(c.skip.t) + wide(c.keep.t) + wide(c.third.t) + 6 + 2 * gap - (room + 12)
		if over > 0 then gap = math.max(8, gap - math.ceil(over / 2)) end
	end
	local under = p.kind == "why" and p.wrong and not col
	for i, b in ipairs(row) do
		if p.kind ~= "why" then b.why = nil end
		ink(b.t, pg.title)
		b:SetSize(math.ceil(wide(b.t)) + 2, u(19))
		if under and i > 1 then x, rows, down = 12, rows + 1, down + u(19)
		elseif col and i > 1 then
			if i % 2 == 0 then x = 12 + col + gap else x, rows, down = 12, rows + 1, down + u(19) end
		end
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", near, "TOPLEFT", x, -down)
		b:Show()
		x = x + b:GetWidth() + gap
	end
	-- a new question comes in softly, once: the words never swap under your eyes
	if p.kind == "why" and c.asked ~= p.q then
		for _, b in ipairs(row) do K.fade(b, 0, 1, 0.25) end
	end
	c.asked = p.q
	return rows
end
-- A line about something near, its names tinted: "Kill <mob>, 1 to go", "Hand in <quest> to <who>".
local function nearText(t, pg)
	local a, rest, tail = t:match("^(Kill )([^,]+)(.*)$")
	if a then
		local who, q = rest:match("^(.-) for (.+)$")
		if who then return a .. W.word("who", who, pg) .. " for " .. W.word("quest", q, pg) .. tail end
		return a .. W.word("who", rest, pg) .. tail
	end
	a, rest, tail = t:match("^(Hand in )(.-)( to .+)$")
	if a then return a .. W.word("quest", rest, pg) .. " to " .. W.word("who", tail:sub(5), pg) end
	a, rest = t:match("^(Work on )(.+)$")
	if not a then a, rest = t:match("^(Pick up )(.+)$") end
	if a then return a .. W.word("quest", rest, pg) end
	return t
end
-- The box at `y` down the step; returns how far down the step ends with it.
function W.drawNear(y, pg)
	local near, p = now.near, NR.near and NR.near.pick
	local ch = near and rawget(near, "choices")
	if ch then ch.skip:Hide() ch.keep:Hide() ch.third:Hide() if ch.fourth then ch.fourth:Hide() end end
	if not (near and p and y) then
		if near then near:Hide() near.label:Hide() near.text:Hide() near.far:Hide() end
		return y
	end
	p.pg = pg
	local ask = p.kind == "ask"
	local trip = p.kind == "trip"
	local why = p.kind == "why"                     -- its three words, and the x to say nothing
	local two = ask or trip or why or p.kind == "dungeon"  -- answered by its own two words, never the x (one line; a trip's places on a second)
	local offer = W.OFFER[p.kind]
	local lh, x = u(19), TEXT_X + 12
	local top = y + u(6)
	local right = 6 + (two and not why and 8 or 25)             -- in from the card's edge: clear of the x
	-- a place has its distance on its own, at the right beside the x; a question has none
	near.far:SetText((not offer and p.d) and NR.near.far(p.d) or "")
	near.far:SetShown(not offer)
	near.label:SetText(nearLabel(p))
	local room = CARD - x - right
	-- a narrow card: the name alone, whole, not the action cut in half (hovering says the rest)
	if offer then
		local function over() return wide(near.label) > room end
		if ask and over() and p.text and p.text:find("  ·  ", 1, true) then        -- the elite's name goes first: the tooltip says it
			near.label:SetText(nearLabel({ kind = "ask", what = p.what, pg = pg, text = p.text:match("^.-  ·  (.+)$") }))
		end
		if p.kind == "dungeon" and over() then near.label:SetText(W.dungeonLabel(p, 1)) end      -- the time goes first, then the XP
		if over() then
			near.label:SetText(why and NR.hex(pg.soft) .. "You skipped one. Why?|r" or p.kind == "low" and "Below your level" or p.kind == "zone" and "Next zone?"
				or ask and (p.what == "elite" and "Elite ahead" or "Escort ahead")
				or p.kind == "mine" and "Just your quests" or p.kind == "own" and "Just your quests?"
				or p.kind == "tour" and ("%d to hand in"):format(p.one or 1)
				or trip and ("%d finished quests"):format(p.trip.n)
				or p.kind == "dungeon" and W.dungeonLabel(p, 2) or "Speed pace?")
		end
	end
	y = top + u(4)
	near.far:ClearAllPoints()
	near.far:SetPoint("RIGHT", near, "TOPRIGHT", -25, -(u(4) + lh / 2))
	near.close:ClearAllPoints()
	near.close:SetPoint("CENTER", near, "TOPRIGHT", -13, -(u(4) + lh / 2))
	line(near.label, now.box, x, y, lh, right + (offer and 0 or math.ceil(wide(near.far)) + 8))
	y = y + lh
	if trip then
		-- where they wait, as many names as the line holds; then what it costs and pays
		local words
		for k = p.trip.quick and 0 or #p.trip.places, 1, -1 do
			words = NR.trip.where(p.trip, k)
			near.text:SetText(words)
			if wide(near.text) <= CARD - x - 12 then break end
		end
		local gives = NR.trip.gives(p.trip)
		if p.trip.quick then near.text:SetText(gives)      -- (its one place is in the question)
		elseif gives then near.text:SetText(words .. "\n" .. gives) end
	else near.text:SetText(two and "" or nearText(W.tidy(p.text or ""), pg)) end
	near.text:SetShown(trip or not two)
	if trip or not two then y = para(near.text, now.box, x, y, lh, 12) end
	if trip then y = y + u(3) end                    -- a breath between the facts and the two answers
	if two then y = y + lh * layChoices(near, p, pg, room, y - top) end
	D.fade(near.bg, "HORIZONTAL", pg.accent, pg.light and 0.07 or 0.19, pg.accent, 0)      -- (only a breath on paper: its words need the paper pale)
	paint(near.edge, pg.warm)
	ink(near.label, pg.words.quest) ink(near.text, pg.text) ink(near.far, pg.sub)
	near.close:style(NR.skin())
	near.close:SetShown(not two or why)                  -- the box's own two words answer it
	near.close.tipText = why and "Leave it unanswered. The guide learns nothing from it." or p.kind == "low" and ((p.one and "Keep it" or "Keep them") .. ". I won't ask again until your next level.")
		or p.kind == "pace" and "Keep this pace. Ask again in five levels."
		or p.kind == "zone" and "Stay here. Ask again next level."
		or p.kind == "mine" and "Back to the whole route"
		or p.kind == "own" and "Show the whole route and don't ask again."
		or p.kind == "tour" and "Stop here and go back to your route."
		or "Not now. You won't see this one again until you next log in."
	y = y + u(5)
	near:ClearAllPoints()
	near:SetPoint("TOPLEFT", now.box, "TOPLEFT", TEXT_X, -top)
	near:SetSize(CARD - TEXT_X - (NR.skin().kind == "pln" and 6 or 11), y - top)
	near:Show() near.label:Show()
	if p.kind == "dungeon" and NakisRoadWindow and NakisRoadWindow:IsShown() and NR.dungeon.shown then NR.dungeon.shown(p.dungeon) end   -- seen: out in the field, its one time
	return y + u(1)
end
-- The same box, a new distance: only its small line changes.
function W.nearFar()
	local near, p = now.near, NR.near and NR.near.pick
	if near and p and not W.OFFER[p.kind] and near:IsShown() then
		near.label:SetText(nearLabel(p))
		near.far:SetText(p.d and NR.near.far(p.d) or "")
	end
end
local function yards(step, hc, hx, hy)
	local p = G.posOf(step)
	if not (p and hx and NR.travel) then return "" end
	local c, x, y = NR.travel.world(p[1], p[2], p[3])
	if c ~= hc or not x then return "" end
	local d = math.sqrt((x - hx) ^ 2 + (y - hy) ^ 2)
	if d >= 1000 then return ("%.1fk yd"):format(d / 1000) end
	return ("%d yd"):format(math.floor(d / 10 + 0.5) * 10)
end

-- A coming step in one line: the quest in the row's colour, who or what after it in the
-- quiet one. The glyph already says pick up, do or hand in, so the verb is left out.
local rowTexts, rowSkin = setmetatable({}, { __mode = "k" }), nil   -- a row's words, kept per step until the skin changes
function W.rowText(s, skin, short)
	if rowSkin ~= skin then
		rowSkin = skin
		for k in pairs(rowTexts) do rowTexts[k] = nil end
	end
	local text = not short and rowTexts[s]
	if text and not s.use then return text end      -- a drop that starts a quest changes its words once looted
	local quest, who = W.split(s)
	if short then who = short end
	if s.k == "note" then
		quest, who = W.tidy(s.text or quest), nil      -- a note is one sentence, in one ink: "...until level 41: quest nearby" is not a quest and its giver
		if s.gap then quest = ("Level %d: more quests open"):format(s.gap) end      -- the card's line is one line wide
	end
	text = s.k == "note" and quest or W.word("quest", quest, skin)
	if who then text = text .. " " .. NR.hex(skin.sub) .. W.tintWho(who, skin) .. "|r" end
	if s.elite then text = text .. "  " .. NR.hex(skin.bad) .. "Elite|r" end
	if not short then rowTexts[s] = text end
	return text
end

-- What a coming row says when the row above it is the same quest: just what to do,
-- the quest's name already stands above it.
function W.rowTail(s, skin, short)
	local quest, who = W.split(s)
	who = short or who
	if not who then return quest end
	who = W.tintWho(who, skin)
	if s.elite then who = who .. "  " .. NR.hex(skin.bad) .. "Elite|r" end
	return who
end

-- An objective row the card would cut names its target alone: "Escort Gizelton
-- Caravan", not "Escort Gizelton Caravan past Kolkar Centaur ...". Only a "past ..." or "to ..." tail
-- goes, and only where two words or more are left; nil when there is nothing to drop.
local OBJECTIVE = { ["do"] = true, escort = true, kill = true, collect = true, loot = true, use = true }
function W.target(s)
	if not (type(s) == "table" and OBJECTIVE[s.k]) then return nil end
	local _, what = W.split(s)
	local short = what and (what:match("^(.-) past .+$") or what:match("^(.-) to .+$"))
	return short and short:find(" ") and short or nil
end
local function cut(fs)
	if fs.IsTruncated and fs:IsTruncated() then return true end
	local w = fs:GetWidth() or 0
	return w > 0 and ((fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth()) or fs:GetStringWidth() or 0) > w + 0.5
end

-- A row under a heading that names a person does not name them again: "hand in to Smeed" under
-- "Smeed Scrabblescrew" is "hand in", "from Cork" under "Cork Gizelton" is "pick up" (without it
-- these were the lines that ran out of room and ended in "...")
function W.underHead(text, name)
	if not (text and name and name ~= "") then return text end
	for _, shown in ipairs({ name, W.word("who", name, NR.skin()) }) do      -- plain, or tinted as a person
		local at, to = text:find("hand in to " .. shown, 1, true)
		if at then return text:sub(1, at - 1) .. "hand in" .. text:sub(to + 1) end
		at, to = text:find("from " .. shown, 1, true)
		if at then return text:sub(1, at - 1) .. "pick up" .. text:sub(to + 1) end
	end
	return text
end

-- Words of a coming step as the rows say them: its mark already says pick up or hand in, so
-- "hand in to Smeed" is "to Smeed".
local function rowWords(text) return (text:gsub("hand in to ", "to ", 1)) end
function W.stepWords(s, pg)
	local quest, who = W.split(s)
	if s.gap then return NR.hex(pg.sub) .. ("level %d: more quests open|r"):format(s.gap) end
	if s.k == "note" then return W.tidy(s.text or quest) end
	return W.word("quest", quest, pg) .. (who and " " .. NR.hex(pg.sub) .. rowWords(W.tintWho(who, pg)) .. "|r" or "")
end

-- The stops coming up. Where the route moves on to a new place, one row names it (a person in their
-- blue, a quest in its gold, with the way to it), and the steps there follow, a little further in; a
-- quest named on the row above is not named again. Each row a little quieter than the one above it.
-- Returns how far down the card they end, and where the last mark is.
local function drawNext(top, last)
	if NR.atSixty then return NR.sixty.weekRows(top, last) end
	local row = whole(rowH())
	local skin = NR.skin()
	local way = route(skin)
	local list, slots, shown = nil, 0, 0
	if not NR.opt("compact") and not W.dungeonStop then      -- in a guided dungeon: only the next stop
		slots = rowsWanted()
		list = G.upcoming(slots)
	end
	local n = list and #list or 0
	local hc, hx, hy
	local here = n > 0 and NR.travel and NR.travel.here()
	if here then hc, hx, hy = NR.travel.world(here[1], here[2], here[3]) end
	local stopOf = NR.browser and NR.browser.stopOf
	local atStop = stopOf and stopOf(G.index)
	local wait = NakisRoadChar.handTrip and 0.55 or 1      -- on a hand-in trip the guide's own stops are for after it (their marks step back, their words stay easy to read)
	local headName, lastQuest             -- the first coming row always names its quest
	local inStop                          -- the place whose name stands on this card
	local k = 1
	if n > 0 then top = top + u(4) end
	local gem = stopSize(16 * math.max(0.8, S))
	for slot, r in ipairs(nextRows) do
		local j = list and list[k]
		local note = j and G.route.steps[j].gap      -- (nothing until a level: no place's)
		local stop = j and not note and stopOf and stopOf(j) or nil
		-- a new place: name it, unless this is the last slot (a heading with nothing under it)
		local isHead = j and stop and stop ~= atStop and slot < slots
		if j and slot <= slots then
			local s = G.route.steps[j]
			local fade = (1 - (slot - 1) * (0.24 / math.max(1, slots - 1))) * wait
			local x, tail, same = TEXT_X, false, false
			if isHead then
				atStop, inStop = stop, stop
				r.step, r.index = nil, nil
				D.stop(r.icon, "go", way, gem)
				headName = NR.browser.stopName(stop)
				-- "Work on <quest>" names the quest: the row under it need not say it again
				lastQuest = headName and headName:match("^Work on (.+)$") or nil
				r.text:SetText(lastQuest and "Work on " .. W.word("quest", lastQuest, skin) or W.word("who", headName, skin))
				ink(r.text, skin.soft)
				r.far:SetText(yards(s, hc, hx, hy))
			else
				r.step, r.index = s, j
				local act = s.k == "do" and (W.verb((select(2, W.split(s))) or "")) or nil
				D.stop(r.icon, s.k == "note" and "note" or D.kindOf(s, act or s.work == "kill" and "Kill"), way, gem)
				local under = stop and stop == inStop
				local quest = (W.split(s))
				same = lastQuest and quest == lastQuest
				tail = under or same
				if tail then x = 50 end
				r.text:SetText(rowWords(W.underHead(same and W.rowTail(s, skin) or W.rowText(s, skin), under and headName or nil)))
				ink(r.text, skin.soft)
				r.far:SetText(under and "" or yards(s, hc, hx, hy))
				lastQuest = quest
				k = k + 1
			end
			-- no distance on this row: its column folds away and the words run to the margin
			local far = r.far:GetText() or ""
			line(r.text, r, x, 0, row, far == "" and PAD or PAD + math.ceil(wide(r.far)) + 6)
			if isHead and lastQuest and cut(r.text) then r.text:SetText(W.word("quest", lastQuest, skin)) end
			local st = rawget(r, "step")
			local short = st and W.target(st)
			if short and cut(r.text) then
				r.text:SetText(rowWords(W.underHead(same and W.rowTail(st, skin, short) or W.rowText(st, skin, short), headName)))
			end
			-- still too long: what to do without the who ("Pick up X"), then the quest alone: hovering the row says the rest
			if st and st.k ~= "note" and not same then
				local name = W.split(st)
				if cut(r.text) then r.text:SetText(W.tintHead(W.headline(st), st, name, skin)) end
				if cut(r.text) then r.text:SetText(W.word("quest", name, skin)) end
			end
			local said = math.max(fade, skin.light and 1 or D.FAR)
			r.text:SetAlpha(said) r.far:SetAlpha(said) r.icon:SetAlpha(math.max(0.8 * wait, fade))
			local y = top + (slot - 1) * row
			r:ClearAllPoints()
			r:SetPoint("TOPLEFT", win, "TOPLEFT", 0, -y)
			r:SetSize(CARD, row)
			r.icon:ClearAllPoints()
			r.icon:SetPoint("CENTER", r, "TOPLEFT", LX, -whole(row / 2))
			r:Show()
			last = y + whole(row / 2)
			shown = shown + 1
		else
			r.step, r.index = nil, nil
			r:Hide()
		end
	end
	return top + shown * row, last, shown
end

-- What your professions want next, in the skin's own colours: counters you have go
-- green, ones a vendor sells go quiet, herbs you can't pick yet take the warning colour.
-- Falls back to the profession's ready-made line when it gives no parts.
-- The card shows only the most pressing line (something to craft now, then a trainer
-- or recipe to get, then mats to gather) and, as a second answer, how many more wait;
-- `full` gives them all, one to a line, for the tooltip.
local profParts = {}
local URGENT = { craft = 1, train = 2, learn = 2, gather = 3, herb = 4, where = 5 }
function W.profText(skin, full)
	local P = NR.prof
	if not P or not P.text then return nil end
	if not P.lines then return P.text end
	local out = profParts
	for k = #out, 1, -1 do out[k] = nil end
	out.ranks = {}
	for _, l in ipairs(P.lines) do
		if l.kind == "gather" and l.mats and l.text then
			local lead = l.text:match("^(.-:)%s") or l.text
			local parts = ""
			for i, m in ipairs(l.mats) do
				local c = (not m.short and skin.good) or (m.vendor and skin.dim) or skin.text
				local bank = (m.bank or 0) > 0 and (" (%d in bank)"):format(m.bank) or ""     -- the same words as the page and the plain line
				parts = parts .. (i > 1 and ", " or " ") .. NR.hex(c) .. ("%s %d/%d%s"):format(m.name or "?", m.have or 0, m.need or 0, bank) .. "|r"
			end
			out[#out + 1] = lead .. parts
		elseif l.text and l.kind == "craft" and not full then
			-- on the card, quiet words and one green "now": "Alchemy: make 8 Troll's Blood Elixir now"
			-- (the skill range waits in the tooltip; a whole green line was the loudest thing on the card)
			local words = l.text:gsub("%s*%b()", ""):gsub("^(.-) %d+ to %d+:", "%1:"):gsub(" now$", "")
			out[#out + 1] = NR.hex(skin.sub) .. words .. "|r " .. NR.hex(skin.good) .. "now|r"
		elseif l.text then
			local c = (l.kind == "craft" and skin.good) or ((l.kind == "train" or l.kind == "learn" or l.kind == "herb") and skin.warn) or skin.sub
			out[#out + 1] = NR.hex(c) .. l.text .. "|r"
		end
		out.ranks[#out] = URGENT[l.kind] or 9
	end
	if #out == 0 then return P.text end
	if full or #out == 1 then
		if full and #out > 1 then
			-- the tooltip too, most pressing first; the same professions keep their order
			local at = {}
			for k = 1, #out do at[k] = k end
			table.sort(at, function(a, b)
				if out.ranks[a] ~= out.ranks[b] then return out.ranks[a] < out.ranks[b] end
				return a < b
			end)
			local sorted = {}
			for k, i in ipairs(at) do sorted[k] = out[i] end
			return (table.concat(sorted, "\n"))
		end
		return (table.concat(out, "\n"))
	end
	local best = 1
	for k = 2, #out do if out.ranks[k] < out.ranks[best] then best = k end end
	-- the asides in brackets ("you know it, yellow till 220") wait in the tooltip
	-- how many more wait goes back as a number: the card sets it as a tally of its own
	local line = out[best]:gsub("%s*%b()", "")
	return line, #out - 1
end

-- "10g 50s" with the g, s and c in the coins' own colours (darker inks on a paper look), as
-- the farming page writes money
function W.coinInk(text, skin, coins)
	coins = coins or (skin or NR.skin()).coins
	return (text:gsub("(%d)([gsc])%f[%W]", function(d, u) return d .. coins[u] .. u .. "|r" end))
end
-- The bottom line's inks: what to do, the why quieter; what can't wait has its mark in the warning's colour;
-- under the pointer a line that does something lights up.
function W.wantInk()
	local w, skin = foot.now, NR.skin()
	if not w then return end
	ink(foot.want, foot.wantHit.hot and w.act and skin.text or skin.soft)
	ink(foot.more, foot.moreHit.hot and skin.text or skin.dim)
	paint(foot.wantIcon, w.hot and skin.bad or skin.warm)
end
-- The side trip's way in one line, the longest first: "Hearth to Gadgetzan, boat to Riverglades, on foot, 7 min". nil on foot all the way.
function W.wayWords()
	local plan = NR.travel and NR.travel.plan
	if W.flying or not (plan and plan.text and NR.arrow and NR.arrow.trip) then return nil end
	if not plan.legs then
		local t = W.tidy(plan.text)
		local bare = t:gsub(" %(about %d+ min%)$", ""):gsub("^.-: (%l)", string.upper):gsub("^Fly .- to ", "Fly to ")
		return { t, (t:gsub(" %(about (%d+ min)%)$", ", %1")), bare }
	end
	local long, short = {}, {}
	for _, l in ipairs(plan.legs) do
		if l:sub(1, 1) ~= "(" then      -- (an aside is not a leg)
			local foot_ = l:match("^On foot") and "on foot"
			long[#long + 1] = foot_ or #long > 0 and l:gsub("^%u", string.lower) or l
			short[#short + 1] = foot_ or l:match("^(%a+)"):lower()
		end
	end
	short[1] = short[1]:gsub("^%l", string.upper)
	local a, b = table.concat(long, ", "), table.concat(short, ", ")
	return { ("%s, %d min"):format(a, plan.mins), ("%s, about %d min"):format(b, plan.mins), ("%s, %d min"):format(b, plan.mins) }
end
local doorList = {}
local function drawFoot(y)
	local compact, skin = NR.opt("compact"), NR.skin()
	local list = NR.wants.list()
	local w = list[1]
	foot.now = w
	for _, k in ipairs({ "want", "wantIcon", "wantHit" }) do foot[k]:SetShown(w and true or false) end
	foot.more:Hide() foot.moreHit:Hide() foot.way:Hide()
	-- the line under the step or the stops, then the one thing that wants you
	foot.rule:SetShown((w or not compact) and true or false)
	if w or not compact then
		y = y + u(5)
		foot.rule:ClearAllPoints()
		foot.rule:SetPoint("TOPLEFT", win, "TOPLEFT", TEXT_X, -y)
		foot.rule:SetPoint("TOPRIGHT", win, "TOPRIGHT", -PAD, -y)
		y = y + u(6)
	end
	if w then
		local fs, lh, right = foot.want, u(21), PAD
		local rest = #list - 1                        -- how many more wait: whole, at the right margin
		local full = w.coins and W.coinInk(NR.wants.say(w), skin) or NR.wants.say(w, NR.hex(skin.sub))
		local fit
		-- "+2 more" becomes "+2" first, then the why goes; what to do is never cut, it takes a second row instead
		for k = 1, w.whole and 2 or 4 do
			fs:SetText(W.tidy(k <= 2 and full or w.coins and W.coinInk(w.text, skin) or w.text))
			if rest > 0 then
				foot.more:SetText((k % 2 == 1 and "+%d more" or "+%d"):format(rest))
				right = PAD + math.ceil(wide(foot.more)) + 8
			end
			fit = wide(fs) <= CARD - TEXT_X - right
			if fit then break end
		end
		if rest > 0 then
			foot.more:ClearAllPoints()
			foot.more:SetPoint("RIGHT", win, "TOPRIGHT", -PAD, -(y + lh / 2))
			foot.more:Show()
			foot.moreHit:ClearAllPoints()
			foot.moreHit:SetPoint("TOPLEFT", win, "TOPRIGHT", -right + 2, -y)
			foot.moreHit:SetPoint("BOTTOMRIGHT", win, "TOPRIGHT", -PAD + 6, -(y + lh))
			foot.moreHit:Show()
		end
		K.setGlyph(foot.wantIcon, w.icon)
		foot.wantIcon:ClearAllPoints()
		foot.wantIcon:SetPoint("CENTER", win, "TOPLEFT", LINE_X, -(y + lh / 2))
		foot.wantHit:ClearAllPoints()
		foot.wantHit:SetPoint("TOPLEFT", win, "TOPLEFT", LINE_X - 8, -y)
		y = fit and line(fs, win, TEXT_X, y, lh, right) or para(fs, win, TEXT_X, y, lh, right)
		foot.wantHit:SetPoint("BOTTOMRIGHT", win, "TOPRIGHT", -right, -y)
		-- a side trip: the way there, in one line under its name
		local t = w.kind == "trip" and w.act and W.wayWords() or nil
		for _, words in ipairs(t or {}) do
			foot.way:SetText(words)
			if wide(foot.way) <= CARD - TEXT_X - PAD then
				ink(foot.way, skin.sub)
				foot.way:Show()
				y = line(foot.way, win, TEXT_X, y, u(20), PAD) + (compact and 0 or u(5))      -- (nearer to its trip than to the page names)
				break
			end
		end
		if w.act then foot.wantHit:RegisterForDrag() else foot.wantHit:RegisterForDrag("LeftButton") end      -- (a line that is clicked is no handle: the drag would end in a click)
		W.wantInk()
	end
	-- every door, spread across the foot. A tight card sets them a size smaller first; only then does
	-- Steps go (the list mark in the header opens it), then whatever won't fit.
	list = doorList
	local sum, room = 0, CARD - TEXT_X - (CARD < 280 and 17 or 26)
	local t = K.typeOf("door", skin)
	local doors = foot.buttons
	if NR.atSixty then
		if not foot.sixty then      -- (made the first time: a leveling character never holds them)
			foot.sixty = { W.door("Level 60", "sixty", "Everything left to do at 60"), W.door("Gear", "gear", "What to wear and what to chase"),
				W.door("Farm", "farm", "Where things drop and what sells"), foot.buttons[3], foot.buttons[6] }
		end
		doors = foot.sixty
		for _, b in ipairs(foot.buttons) do b:Hide() end
	elseif foot.sixty then
		for _, b in ipairs(foot.sixty) do b:Hide() end
	end
	for _, size in ipairs({ 13.5, 12.8, 12.2, 11.6 }) do
		for k = #list, 1, -1 do list[k] = nil end
		sum = 0
		for _, b in ipairs(doors) do
			b:Hide()
			K.setFont(b.t, t[1], K.sizeOf(size))
			-- a door is exactly as wide as its word: the row then starts on the words' column and the gaps between words are equal
			b:SetSize(math.max(1, math.ceil(wide(b.t))), u(19))
			if not compact then list[#list + 1] = b sum = sum + b:GetWidth() end
		end
		if sum + 7 * (#list - 1) <= room then break end
	end
	while #list > 1 and sum + 4 * (#list - 1) > room do sum = sum - table.remove(list, 1):GetWidth() end
	local gap = #list > 1 and math.min(16, (room - sum) / (#list - 1)) or 0
	local x = TEXT_X
	for _, b in ipairs(list) do
		b:ClearAllPoints()
		b:SetPoint("TOPLEFT", win, "TOPLEFT", whole(x), -y)
		b:Show()
		x = x + b:GetWidth() + gap
	end
	if #list > 0 then y = y + u(19) end
	return y + u((#list > 0 and 9 or 6) + (skin.kind ~= "pln" and 7 or 0))
end

-- A step just finished: its row warms like a struck match with the figure that finished it, the tick
-- lands on its mark, and a bead runs down the line to the next stop, whose light swells once.
function W.land(from, to, tally)
	local skin, hot = NR.skin(), now.hot
	local way = route(skin)
	now.stamp:ClearAllPoints()
	now.stamp:SetPoint("CENTER", now.prevNode, "CENTER")
	D.stop(now.stamp, "done", skin, 30)
	if now.landing then now.stamp:Show() now.landing:Stop() now.landing:Play() end
	if now.swell then now.swell:Stop() now.swell:Play() end
	hot.flare:ClearAllPoints()
	hot.flare:SetPoint("LEFT", win, "TOPLEFT", 0, -from)
	paint(hot.flare, way.warm, skin.light and 0.45 or 0.75)
	local done = tally and tally:match("^%d+/(%d+)$")
	hot.count:SetText(done and done .. "/" .. done or "")
	hot.count:ClearAllPoints()
	hot.count:SetPoint("RIGHT", win, "TOPRIGHT", -PAD, -from)
	ink(hot.count, way.lit)
	ink(now.prev, skin.text)
	hot:Show()
	K.play(hot.cool)
	if links.run and links.go then
		links.bead:ClearAllPoints()
		links.bead:SetPoint("CENTER", win, "TOPLEFT", LX, -from)
		paint(links.bead, way.lit)
		links.go:SetOffset(0, from - to)
		links.bead:Show()
		links.run:Stop() links.run:Play()
	end
end

function W.draw()
	local atSixty = NR.atSixty
	if NR.tracker then NR.tracker.follow() end
	if (not G.route and not atSixty) or NakisRoadChar.hidden then
		if win then win:Hide() end
		return
	end
	if not win then build() end
	if W.wideAt ~= width() then layHead() end
	if W.wasSixty and not atSixty then      -- the level 60 view was switched off: the leveling card gets its own words back
		head.buttons[4].tipText = "See every step of this guide"
		now.buttons[1].tipText, now.buttons[2].tipText = "Skip this step. The < beside it brings it back.", "Bring back what you last skipped"
		W.Y = W.YRoad
		head.xp:Show() head.xp.over:Show()
		if NR.sixty.leave then NR.sixty.leave() end
		layHead()
	end
	W.wasSixty = atSixty
	-- a skin that shifts with the country does it here; free when nothing changed
	if atSixty then NR.biome(C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player") or 1453) else NR.biome(G.route.zone) end
	local step, i, n
	if not atSixty then step, i, n = G.current() end
	W.dungeonStop = NR.dungeon and NR.dungeon.cardStop() or nil
	-- the maps mark the open guide's steps: another tab, or another step of the dungeon's, and they are drawn again
	local at = W.dungeonStop and ("%s %d %d"):format(W.dungeonStop.name, W.dungeonStop.i, W.dungeonStop.n) or nil
	if at ~= W.dungeonAt then
		W.dungeonAt = at
		if at then W.arriving = true end
		if NR.pins and NR.pins.forget then NR.pins.forget(true, true) end
	end
	W.sixty = atSixty and not W.dungeonStop and NR.sixty.card() or nil
	if atSixty then
		W.prev, W.landing, W.lastStep, W.lastLeft = nil, nil, nil, nil
		if (W.sixty and W.sixty.key) ~= W.lastGoal then W.lastGoal = W.sixty and W.sixty.key W.arriving = true end
	else
		trackPace()
	end
	if not atSixty and step ~= W.lastStep then
		local forward = (W.lastLeft and G.left and G.left < W.lastLeft)
			or (W.lastStep and W.lastStep.woven and W.lastStep.q and G.handedIn(W.lastStep.q))
		-- a quest you skipped as low was not done: no tick above the card, no chime
		if forward and W.lastStep and W.lastStep.q and G.isLeft(W.lastStep.q) then forward = false end
		if forward and G.lastSkip and G.route and G.route.steps[G.lastSkip] == W.lastStep and NakisRoadChar.skipped[G.lastSkip] then forward = false end
		-- moving forward on its own (not your first look, not a back) earns the chime
		if forward and NR.opt("sound") and PlaySound then
			PlaySound(SOUNDKIT and SOUNDKIT.UI_QUEST_ROLLING_FORWARD_01 or 2316, "SFX")
		end
		-- the stop you just left stays on the line above, ticked
		W.prev = forward and W.lastStep or nil
		-- a "why" explains the step it arrived with; one step on, it is old news
		if G.why and G.whyAt == W.whySeen then G.why = nil end
		W.whySeen = G.why and G.whyAt or nil
		W.lastStep = step
		W.arriving = true
		W.landing = forward and NR.opt("motion") and not NR.opt("quiet") and true or nil
	end
	if not atSixty then W.lastLeft = G.left end
	if atSixty then NR.sixty.head() else drawHeader(i, n) end
	local skin = NR.skin()
	local quiet = NR.opt("quiet") and true or false      -- Quiet: the route's line and the status row step aside
	local y = u(quiet and W.Y.quiet or W.Y.body)
	-- the stop you just left stays on the line above, ticked
	-- (dead, the way back to your body stands there until you live: nothing else matters now)
	local dead, brief
	if NR.near then dead, brief = NR.near.dead() end
	head.buttons[1].tipText = "Hide the card. " .. ((NakisRoadSettings or {}).miniOff and "/ember show brings it back." or "The ember by the minimap brings it back.")
	local prev = dead or W.prev and not NR.opt("compact") and not W.dungeonStop and W.prev or nil      -- (the zone's last step is no part of a dungeon's guide)
	now.prev:SetShown(prev and true or false) now.prevNode:SetShown(prev and true or false)
	if dead or W.dead then W.dead = dead ink(now.prev, dead and skin.text or skin.sub) end
	local from
	if prev then
		from = y + u(11)
		for k = 1, 2 do
			now.prev:SetText(dead and (k == 2 and brief or dead) or W.doneLine(prev, k == 2))
			line(now.prev, win, TEXT_X, y + u(1), u(20), PAD)
			if not cut(now.prev) then break end
		end
		D.stop(now.prevNode, dead and "go" or "done", skin, stopSize(16 * math.min(1, math.max(0.8, S))))
		now.prevNode:ClearAllPoints()
		now.prevNode:SetPoint("CENTER", win, "TOPLEFT", LX, -from)
		y = y + u(21)
	end
	local tally = now.count:GetText()                    -- the figure that was just finished
	local h, mark, wait = drawNow(step, y)
	local foot_, last, rows = drawNext(h, wait or mark)
	if rows == 0 then last = atSixty and mark or h - u(6) end      -- nothing after it: the line runs to the foot of the step (at 60 it ends on its mark)
	local trail, at = NR.embers and NR.embers.worn("trail"), links.nodes
	links.route:lay(route(skin), LX, from or quiet and mark or u(W.Y.level) + u(15), last, mark, rows == 0 and not atSixty, D.under(trail))
	if trail then          -- the diamonds it lies between, from the one just left to the last
		for i = #at, 1, -1 do at[i] = nil end
		local function node(y, half) at[#at + 1] = y at[#at + 1] = half end
		if from then node(from, u(8)) end
		node(mark, u(12.5))
		if atSixty then for _, y in ipairs(NR.sixty.nodes) do node(y, u(8)) end      -- (its rows are not all as tall)
		else for i = rows, 1, -1 do node(last - (i - 1) * whole(rowH()), u(8)) end end
		if rows == 0 and last > mark then node(last, 0) end
	end
	links.grown:lay(trail, skin.light, LX, at, S)
	if W.landing then W.landing = nil if from then W.land(from, mark, tally) end
	elseif not prev then now.hot:Hide() end
	if W.arriving then
		W.arriving = nil
		for _, go in ipairs(now.arrive) do go() end
	end
	win:SetWidth(CARD)
	local tall = drawFoot(foot_)
	win:SetHeight(tall)
	-- the shade that melts the picture ends in the card's own ground, as dark as it is down there
	local c = D.mix(skin.bg, skin.bg2, math.min(1, 84 / math.max(1, tall - 24)))
	win.scene.shade:SetVertexColor(c[1], c[2], c[3], skin.key == "glass" and 0.6 or 1)
	if not InCombatLockdown() then
		local sc = NR.opt("scale")
		win:SetScale(sc)
		-- a new scale moves the pixel grid under the words: set them on it again
		if rawget(win, "snapScale") ~= sc then
			rawset(win, "snapScale", sc)
			K.resnap() K.remeasure()
			if not W.again then W.again = true W.draw() W.again = nil return end
		end
	end
	win:Show()
	if NR.tabs then NR.tabs.draw(win) end
	local sc = win:GetScale()
	if tall ~= rawget(win, "was") or sc ~= rawget(win, "wasScale") then
		rawset(win, "was", tall) rawset(win, "wasScale", sc)
		if NR.arrow and NR.arrow.veil then NR.arrow.veil() end      -- (it hangs at the card: it may have come out from behind the book, or gone there)
		if not rawget(win.grip, "from") then moved(true) end      -- (while you pull its corner: once you let go)
	end
	W.live()
	NR.tips.refresh()      -- a box under the pointer says what the card says now
end
W.draw = NR.timed(W.draw)
NR.kit.onRefit(function() if win then W.draw() end end)

-- Live numbers on the card: the pace line and the distance again every second while the card is on screen
-- and the switch is on. Off screen (hidden, folded away with the interface, switch off)
-- the follower drops out at its next beat and the beat stops when nothing else follows.
local function liveBeat()
	if not (win and win:IsVisible() and G.route and NR.opt("liveCard")) or NR.atSixty then return false end
	W.farBeat()
	if (UnitLevel("player") or 1) < ((NR.splits and NR.splits.CAP) or 60) then W.paceBeat() elseif not farOf then return false end
end
function W.live()
	local S = NR.splits
	if S and S.follow and win and win:IsVisible() and G.route and NR.opt("liveCard") and not NR.atSixty then S.follow("card", liveBeat) end
end

-- In a fight the card fades out of the way (alpha is allowed in combat; hiding is not,
-- once secure buttons hang off it): the arrow nearly all of it, the card only as far as its words can still be read
-- over whatever lies behind them (NR.skin().fight, Dusk.lua).
local function fade(alpha)
	W.faded = alpha
	local said = alpha < 1 and math.max(alpha, NR.skin().fight) or 1      -- what has words to read: the card and the target list
	W.there = said
	if win then win:SetAlpha(said) end
	for _, name in ipairs({ "NakisRoadTargetPanel", "NakisRoadTargetButton", "NakisRoadTargetButton2", "NakisRoadTargetButton3", "NakisRoadArrow" }) do
		local f = _G[name]
		if f then f:SetAlpha(name ~= "NakisRoadArrow" and said or NR.arrow.behind and 0 or alpha) end
	end
end
NR.on("PLAYER_REGEN_DISABLED", function() if NR.opt("fadeCombat") then fade(NR.opt("combatAlpha")) end end)
NR.on("PLAYER_REGEN_ENABLED", function() fade(1) end)
-- the switch in Settings takes effect at once, mid-fight too
function W.fadeNow()
	local fighting = UnitAffectingCombat and UnitAffectingCombat("player")
	fade(fighting and NR.opt("fadeCombat") and NR.opt("combatAlpha") or 1)
end

-- XP changes redraw just the header, on the batched pass.
NR.noisy("PLAYER_XP_UPDATE", "xp")
NR.noisy("UPDATE_EXHAUSTION", "xp")
NR.onBatch("xp", function()
	if NR.splits then NR.splits.sample() end
	if win and win:IsShown() and G.route and not NR.atSixty then
		local _, i, n = G.current()
		drawHeader(i, n)
	end
end)

-- When you level, the card's fine edge lights in the theme's colour and settles back over two seconds.
-- It runs only for those two seconds (a helper frame that hides itself), never with motion off, and a
-- gold split burns gold instead.
local ember
function W.ember(col)
	local skin = NR.skin()
	if not (win and win:IsShown()) or not NR.opt("motion") or NR.opt("quiet") then return false end
	local bound = skin.kind ~= "pln"                 -- (a bound look has its forged frame in place of the fine rim)
	local g = rawget(win, bound and "bind" or "glass")
	if not g then return false end
	col = col or skin.accent
	if not ember then
		ember = CreateFrame("Frame")
		ember:Hide()
		ember:SetScript("OnUpdate", function(self, dt)
			self.t = self.t + dt
			local k = self.t / W.EMBER_FOR
			if k >= 1 then
				self:Hide()
				W.style()                        -- the edge goes back to the look's own
				return
			end
			local a = (k < 0.15) and (k / 0.15) or (1 - (k - 0.15) / 0.85)
			local c = self.col
			local m = self.metal
			if not m then rawget(win, "glass").rim:set(nil, c[1], c[2], c[3], 0.09 + 0.8 * a) return end
			a = 0.85 * a
			rawget(win, "bind").edge:set(nil, m[1] + (c[1] - m[1]) * a, m[2] + (c[2] - m[2]) * a, m[3] + (c[3] - m[3]) * a, 1)
		end)
	end
	ember.t, ember.col, ember.metal = 0, col, bound and K.alloy(skin.base) or false
	ember:Show()
	return true
end
W.EMBER_FOR = 2
NR.on("PLAYER_LEVEL_UP", function() if C_Timer then C_Timer.After(0.1, function() W.ember(W.goldUntil and W.GOLD or nil) end) end end)

-- A gold split: you beat your own best time for a level. A sheen crosses the XP bar once
-- and the level's figure stays gold for a while. Quiet on purpose; the chat line says the rest.
W.GOLD = { 1, 0.84, 0.36 }
W.GOLD_FOR = 45
function W.gold()
	W.goldUntil = GetTime() + W.GOLD_FOR
	if not (win and win:IsShown() and G.route) then return end
	local x = head.xp
	if x.sweep and x.sweepGo then
		x.sweepGo:SetOffset(x:GetWidth() or 200, 0)
		K.play(x.sweep)
	end
	local _, i, n = G.current()
	drawHeader(i, n)
	C_Timer.After(W.GOLD_FOR + 0.5, function()
		if win and win:IsShown() and G.route then local _, j, m = G.current() drawHeader(j, m) end
	end)
end

G.follow(function() W.draw() end, false, true)
G.count(function() W.draw() end, false, true)
