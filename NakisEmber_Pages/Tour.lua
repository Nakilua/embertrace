-- Embertrace Pages (loaded on demand): the tour, for somebody who has never seen Embertrace, or WoW.
--   * on your screen: the card, what its marks mean, the arrow, the maps, the ember, three questions
--   * the book, if you want it: every page opens, and says in a line or two what it is for
--   * a page's hello: who didn't take the tour through the book gets those same lines the first time
--     they open that page, once for each page (new accounts only: NakisRoadSettings.tips["p:" .. page])
-- Written on
-- the small note (Polish.lua P.paper). The note stands still while you go through it: its foot, and so the
-- button under your mouse, never moves within a part. Nothing runs per frame.
-- A page added to the book needs its lines in P.HELLO (a test asks for them).

local NR = _G.EmbertracePagesHost
if not NR or not (NR.polish and NR.polish.paper) then return end
local G, K, D, S, B = NR.guide, NR.kit, NR.dusk, NR.small, NR.book
local P = NR.polish
local paper = P.paper
local floor, max, min = math.floor, math.max, math.min

-- ---------------------------------------------------------------- what a stop can carry
-- A few rows of a mark and what it says.
local ROW = 24
local function legend(rows, draw)
	local c = CreateFrame("Frame", nil, paper.frame())
	c.rows = {}
	for i, r in ipairs(rows) do
		local t = K.text(c, "body")
		t:SetPoint("TOPLEFT", 28, -((i - 1) * ROW + 3))
		t:SetWordWrap(false)
		t:SetText(r[2])
		c.rows[i] = { mark = draw(c, r[1]), words = t, key = r[1] }
		c.rows[i].mark:SetPoint("CENTER", c, "TOPLEFT", 9, -((i - 1) * ROW + 3 + floor(K.lineH(t) / 2 + 0.5)))
	end
	c:SetHeight(#rows * ROW)
	function c:spread(w) self:SetWidth(w) end
	function c:style(skin)
		skin = skin or NR.skin()
		for _, r in ipairs(self.rows) do
			K.ink(r.words, skin.text)
			if r.mark.glyph then K.paint(r.mark, skin.soft) else D.stop(r.mark, r.key, skin, 18) end
		end
	end
	return c
end
local LOOKS = { { "journal", "Journal" }, { "forever", "Forever" }, { "parchment", "Parchment" }, { "obsidian", "Obsidian" }, { "glass", "Glass" } }
local PACE_SAYS = { speed = "Speed takes only the quick quests. That's the fastest way to level 60.",
	balanced = "Balanced takes most quests, but leaves out the slow ones. It's a good one to start with.",
	all = "Do everything takes every quest a zone has. It's slower, but you get to see it all." }
local MAKE = {
	marks = function()
		return legend({ { "pick", "Talk to someone and take a quest" }, { "fight", "Fight something" }, { "take", "Find or use something" }, { "go", "Go to a person or a place" }, { "hand", "Hand it in and get your reward" } },
			function(c, k) return D.mark(c, k, 18) end)
	end,
	buttons = function()
		return legend({ { "guides", "Open the book, with all its pages" }, { "steps", NR.atSixty and "See your level 60 page" or "See every step of this zone" }, { "fold", "Make the card small, or big again" }, { "sliders", "Change your settings" }, { "close", "Hide it, until you click the ember" } },
			function(c, k) return K.glyph(c, k, 15) end)
	end,
	pace = function()
		return K.choice(paper.frame(), { { "speed", "Speed" }, { "balanced", "Balanced" }, { "all", "Do everything" } }, 90,
			function() return select(2, G.pace()) end, function(v) G.setPace(v) local f = paper.frame() if f.redo then f.redo() end end)
	end,
	auto = function()
		local c = CreateFrame("Frame", nil, paper.frame())
		c:SetHeight(NR.atSixty and 50 or 78)
		c.quests, c.greys = K.switch(c, "Pick up and hand in for me", "autoQuests", "You talk to the person, and I take the quest or hand it in. Hold Shift while you talk to do it yourself.", "body"),
			K.switch(c, "Sell my grey items", "sellJunk", "Items with a grey name are junk that enemies drop. They're only good for a few coins, so I sell them when you visit a shop.", "body")
		c.list = K.switch(c, "Hide the game's quest list", "hideTracker", "The game keeps its own list of quests at the side of your screen. Your card already tells you what to do, so you can hide that list.", "body")
		for i, s in ipairs({ c.quests, c.greys, c.list }) do s:SetPoint("TOPLEFT", 0, (1 - i) * 28) end
		c.list:SetShown(not NR.atSixty)      -- (at 60 the game's list stays: Tracker.lua)
		function c:spread(w) self:SetWidth(w) self.quests:SetWidth(w) self.greys:SetWidth(w) self.list:SetWidth(w) end
		function c:style(skin) self.quests:style(skin) self.greys:style(skin) self.list:style(skin) end
		return c
	end,
	look = function()
		local list = {}
		for _, l in ipairs(LOOKS) do if NR.skins[l[1]] then list[#list + 1] = l end end
		return K.choice(paper.frame(), list, 60, function() return NR.opt("skin") end, function(v) NR.setSkin(v) end)
	end,
}
local function control(key)
	if not key then return nil end
	P.controls[key] = P.controls[key] or MAKE[key]()
	return P.controls[key]
end

-- ---------------------------------------------------------------- the stops
local function seen(f) return f and ((f.IsVisible and f:IsVisible()) or (f.IsShown and f:IsShown())) and f or nil end
local function parts() return NR.window and NR.window.parts end
local function hellos()      -- will the pages still say hello by themselves?
	local t = NakisRoadSettings and NakisRoadSettings.tips
	return type(t) == "table" and not t.off
end
-- title, body; say: a quieter line under it (words, or what gives them); ctl: one of MAKE; at: the thing the light
-- goes round (a second one: from the first to it), round and pad for a round thing, out: how far from a square one (5); tip: the first tip it makes needless.
P.TOUR = {
	{ hero = true, title = "Welcome to Embertrace", body = function() return NR.atSixty and "New here? Perfect. Embertrace is your guide through the world of Warcraft, and it has plenty for you at level 60." or "New here? Perfect. Embertrace is your guide to level 60. It tells you what to do next and shows you the way." end,
		say = "Let me show you around, it only takes a couple of minutes. Rather play right away? Click Skip." },
	{ title = "New to the game?", upTo = 9, body = "Walk with the W, A, S and D keys, and jump with the space bar. Hold the right mouse button and move the mouse to look around.",
		say = "Right-click a person to talk, or an enemy to fight. Press 1, 2 or 3 to use your skills and spells. If you die, don't worry. It happens to everybody, and you just walk back to your body." },
	{ title = "Your card", body = function() return NR.atSixty and "This card shows what you could do today. See something you like? Click its line to start, and I'll take you through it."
			or "So how does it work? This card tells you what to do, one step at a time. The big line is your step right now. When it's done, the next one comes up by itself." end,
		say = function() return not NR.atSixty and "The top bar is your experience, or XP. Quests and fights fill it, and when it's full you go up a level. The one under it shows how far you are in this zone. You don't need the smaller lines yet." or nil end, out = 1, at = function() return seen(NakisRoadWindow) end },
	{ title = "What the marks mean", body = "Most of the time you do quests: small jobs people give you, with a reward at the end. Someone with a ! over their head has one for you, and with a ? you can hand it in.", ctl = "marks", out = 1,
		say = "Does your card say Pick up? The name after it is a quest, and right under it you see who has it.",
		at = function() local p = parts() return p and seen(p.now.box) end },
	{ title = "The arrow", upTo = 59, body = "The arrow points to your next step, so you don't have to search for it. Under it you see how far it is and how long it takes you.",
		say = "It can be wrong here and there, like on a steep slope. Then just look for a path around. Is it in your way? Drag it anywhere you like.",
		round = true, pad = 30, tip = "arrow", at = function() return seen(_G.NakisRoadArrow) end },
	{ title = "What comes next", upTo = 59, body = "These are the steps after this one. They tick off by themselves as you play. You don't have to do anything here.",
		say = "Don't want to do one of them? Simply right-click it to skip it. The < on your card brings it back.", tip = "steps", out = 1, at = function() local p = parts() local a, b = p and seen(p.rows[1])
			for _, row in ipairs(a and p.rows or {}) do b = seen(row) or b end
			return a, b end },
	{ title = "Shall I help with quests?", body = "I can take some of the clicking off your hands. Switch on what you like.", ctl = "auto",
		say = "With the first one on, you only talk to people and I do the rest. You still choose your reward. Point at a switch to read more about it." },
	{ title = "How many quests?", upTo = 59, body = "Every zone has more quests than you need. Rush it or take your time, it's up to you.", ctl = "pace",
		say = function() return PACE_SAYS[select(2, G.pace())] .. " Dungeons and professions are the same in all three. You can pick another one in Settings any time you like." end },
	{ title = "The little buttons", body = "You don't have to remember these. Point at one with your mouse and it tells you what it does.", ctl = "buttons",
		at = function() local b = parts() b = b and b.head.buttons return b and seen(b[#b]), b and seen(b[1]) end },
	{ title = "Your maps", body = "The same marks are on the minimap, the little map in the corner, and on the big map too.",
		say = "Press M to open the big one. Click a mark on it, and the arrow takes you there.", round = true, pad = 14, at = function() return seen(_G.Minimap) end },
	{ title = "The ember button", body = "See the glowing ember by the minimap? Click it when you want your screen to yourself, and click it again to bring everything back.",
		say = "Need to sell something or rest for a while? Right-click it and choose Nearest shop or inn.", round = true, at = function() return seen(_G.NakisRoadMinimapButton) end },
	{ title = "Pick a look", body = "Make it yours! Click a look to try it, and watch your card change with it.", ctl = "look", say = "There are many more on the Themes page." },
	{ hero = "campfire", title = "You're ready to play", body = function() return "That's all you need to start. " .. (NR.atSixty and "Pick something on your card" or "Follow the arrow, do what the big line says,") .. " and enjoy the journey." end,
		say = function() return "There's so much more in the book: dungeons, professions, gear. " .. (hellos() and "Each page tells you what it's for when you first open it." or "Click the little book on your card to open it.") end,
		go = "Show me the book", skip = "Play now", play = true },
}
-- A gift that dressed the card has picked the look already, and nobody learns to walk at level 40 (upTo: the last level a stop is for).
do
	local g, level = P.gift(), UnitLevel and UnitLevel("player") or 1
	if not NR.atSixty then level = min(level, 59) end      -- (at 60 with the leveling card it all still stands there)
	for i = #P.TOUR, 1, -1 do
		local st = P.TOUR[i]
		if g and g.skin and st.ctl == "look" or st.upTo and level > st.upTo then table.remove(P.TOUR, i) end
	end
end
-- Each page of the book: what it is, why you'd want it, what to do now.
P.HELLO = {
	steps = { title = "Steps", body = "This is everything to do in your zone, from the first step to the last. A zone is one part of the world, like the one you're in now.",
		say = function() return NR.atSixty and "You don't need it at level 60. But if you're curious about a step, click it to read more about it." or "You don't need this page to play, your card always shows the next step. But if you'd like to look ahead, click a step to read more about it." end },
	journey = { title = "Journey", body = "Here's your way through the zone, drawn on the map. You see where to go next, in which order, and how long it takes.", say = "Zoom with the mouse wheel, and drag the map to move it." },
	guides = { title = "Guides", body = "Every zone has its own guide, and I follow the zone you're in. So you don't have to choose anything here.",
		say = "Would you like to go somewhere else? Click a zone to see what it's like. The best ones for your level are at the top.",
		sixty = { "Every zone has its own guide, and at 60 you can still open any of them. That's nice for quests you never got to.", "It opens in its own tab on your card, and your level 60 list stays in the first one." } },
	dungeons = { title = "Dungeon Guides", body = "A dungeon is a harder place with strong enemies and better rewards, made for a group of five. Here you see which ones fit you, and how to get through them.",
		say = function() return (UnitLevel("player") or 1) < 13 and "The first ones open around level 13. Until then, there's no hurry at all." or "Open one and click Take me to the entrance. Then your card takes you to the door and guides you inside, too." end },
	log = { title = "Quest log", body = "These are all the quests you're carrying right now, even the ones you picked up by yourself.", say = "Forgot what one was about? Click it to read what you have to do." },
	gear = { title = "Gear", body = "Gear is what you wear and fight with. The better it is, the stronger you are, so this page looks for better things and tells you where to get them.",
		say = function() return (UnitLevel("player") or 1) < 13 and "It starts around level 13. Until then, just point at an item in your bags and I'll tell you if it's an upgrade." or "Point at an item in your bags and I'll tell you if it's an upgrade. You can leave the sliders alone." end },
	profs = { title = "Professions", body = "Professions are side jobs, like picking herbs, brewing potions or making armor. You can have two, and this page takes you through them step by step.",
		say = "They're a nice way to make your own things and some gold. Cooking, First Aid and Fishing are extra, so you can have all three of those too." },
	fishing = { title = "Fishing", body = "This is your fishing journal. It keeps every fish you catch, and shows you where to find the rest.",
		say = "Never fished? It takes you to a trainer first. After that, click a place under \"Where to fish now\"." },
	farm = { title = "Farming", body = "Farming is collecting things to sell, like leather or herbs. Here you see what's worth it, where to go, and about how much gold it makes an hour.",
		say = "You'll want some gold for new skills, for bags, and for something to ride later on. 100 copper is 1 silver, and 100 silver is 1 gold." },
	rares = { title = "Rares", body = "Rares are special enemies you don't meet often, and they drop better things. The last 30 you run into are saved here.", say = "There's nothing you have to do here. It fills up by itself as you play." },

	guild = { title = "Guild", body = "A guild is a group of players who help each other. This is its notice board: ask for herbs, a bag or a helping hand, or help somebody out and get paid for it.",
		say = "Every guildmate who has Embertrace can join in." },

	splits = { title = "Splits", body = function() return "Splits are your level times: how long each level took you, where your time went, and " .. (NR.atSixty and "how long it took you to reach 60." or "when you'll hit 60.") end, say = "It's one of the best features in here, if you ask me. You only race yourself, so there's no pressure." },
	embers = { title = "Rewards", body = "Embers are little rewards you earn just by playing. Spend them here on new looks for your card and arrow.", say = "They're only for looks, and they never expire. So save up, or treat yourself right away." },
	looks = { title = "Themes", body = "Here you change how everything looks. Click one to try it.",
		say = function() return "You can switch as often as you like." .. (NR.polish.sample and NR.polish.sample() and " The card on the right is only an example." or "") end },
	settings = { title = "Settings", body = "Would you like it bigger, calmer or simpler? You can change all of that here. Point at a switch to read what it does.",
		say = "Just try things out, you can't break anything. Back to defaults puts every switch back." },
	sixty = { title = "Level 60", body = "You made it! There are no more levels to gain, but there's so much more to do, and this page has it all: raids, gear, gold and more.", say = "Tick what you'd like to do and your card shows it. Do it in any order, and take your time." },
}
P.END = { hero = "sunset", title = "That's everything", body = function() return "You don't have to remember any of it. " .. (NR.atSixty and "Your card is" or "Your card and the arrow are") .. " there for you the whole way." end,
	say = "Want to see this again? You'll find it in Settings, under Show me around. Have fun out there!", go = "Let's play" }

-- All of it in a row: your screen, the book's pages in their own order, the goodbye. { stop, which of, how many, page }
local function stops()
	local all, pages = {}, {}
	for i, st in ipairs(P.TOUR) do all[i] = { st, i, #P.TOUR } end
	for _, key in ipairs(B.order) do if P.HELLO[key] then pages[#pages + 1] = key end end
	for _, key in ipairs(pages) do all[#all + 1] = { P.HELLO[key], nil, nil, key } end      -- (no count: the light goes down the tabs)
	all[#all + 1] = { P.END }
	return all
end
P.stops = stops

-- ---------------------------------------------------------------- the light round what a stop is about
local ring
local function build()
	ring = CreateFrame("Frame", nil, UIParent)
	ring:SetFrameStrata("DIALOG")
	ring:SetFrameLevel(1)      -- (the note lies over it)
	ring.rim = K.slice(ring, 64, 24, 12, "OVERLAY", 1):place(0)
	ring.halo = K.slice(ring, 64, 24, 14, "ARTWORK", 1):place(2)
	ring.o = ring:CreateTexture(nil, "OVERLAY")
	ring.o:SetTexture(K.ART .. "ring-soft")
	ring.o:SetAllPoints()
	ring:Hide()
end
-- `a` alone, or from `a` to `b`. Calm draws none.
local function light(a, b, round, pad, out, fresh)
	if not a or NR.opt("quiet") then if ring then ring:Hide() end return end
	if not ring then build() end
	local skin = NR.skin()
	local c = skin.title      -- (the one ink every look keeps bright on the card, the leather and the book alike)
	ring:ClearAllPoints()
	ring.halo:shown(not round) ring.rim:shown(not round) ring.o:SetShown(round and true or false)
	if round then
		local k = ((a.GetEffectiveScale and a:GetEffectiveScale()) or 1) / ((UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()) or 1)
		local d = floor(max(a:GetWidth() or 0, a:GetHeight() or 0) * k + (pad or 12) + 0.5)
		ring:SetPoint("CENTER", a, "CENTER", 0, 0)
		ring:SetSize(d, d)
		K.paint(ring.o, c, 0.9)
	else
		out = out or 5
		ring:SetPoint("TOPLEFT", a, "TOPLEFT", -out, out)
		ring:SetPoint("BOTTOMRIGHT", b or a, "BOTTOMRIGHT", out, -out)
		ring.halo:set(K.GLASS .. "rim", c[1], c[2], c[3], 0.35)
		ring.rim:set(K.GLASS .. "rim", c[1], c[2], c[3], 1)
	end
	ring.round = round and true or false
	ring:Show()
	if fresh then K.fade(ring, 0, 1, 0.35) end      -- (with Animations off it is simply there)
end
function P.hideRing() light(nil) end
function P.ringShown() return ring and ring:IsShown() and true or false end

-- ---------------------------------------------------------------- where the note stands
P.TALL = 384      -- the tallest stop: the room is looked for once, for that one, and the note keeps its foot there
local function footAt(f, x, foot)
	local px = K.px(f)
	f:ClearAllPoints()
	f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", floor(x / px + 0.5) * px, floor((foot + (f:GetHeight() or 200)) / px + 0.5) * px)
end
local function byCard(f)
	local x, y = P.spot(P.W, P.TALL)
	if not x then return P.place(f) end
	footAt(f, x, y - P.TALL)
end
-- Beside the book, near its tabs, or at its other side; with no room there, under a book that leaves it room (the fishing
-- journal on a laptop), or on the page's own foot, right of the tabs.
local function byBook(f)
	local book = P.rect(_G.NakisRoadBook)
	if not book then return byCard(f) end
	local sw = (UIParent.GetWidth and UIParent:GetWidth()) or 1024
	local gap, foot = 16, max(book[4], book[3] - P.TALL - 40)
	local x = book[1] - gap - P.W
	if x < P.EDGE then
		local clear, low = P.clear(P.W, P.TALL)
		local page = B.pages[B.current() or ""]
		local past = book[2] + (page and page.out or 0) * (book[2] - book[1]) / max(1, B.WIDTH) + gap      -- (the fishing journal's tabs stand out of it)
		for _, top in ipairs({ foot + P.TALL, low and low - gap - 1 }) do      -- (or lower, under the arrow)
			if clear(past, top) then return footAt(f, past, top - P.TALL) end
		end
		local k = (book[2] - book[1]) / max(1, B.WIDTH)
		-- (as wide as the tabs ever are, so it stands the same on a page that folds them small)
		x, foot = min(book[1] + B.RAIL_FULL * k + 20, sw - P.EDGE - P.W), book[4] + 66      -- (over a page's bottom row of buttons)
		-- (a little lower on the screen's foot than it would like, or a bit over the rim of leather: never on the writing)
		local h = f:GetHeight() or 200
		local top, rim = max(book[4] - 12, P.EDGE + h), page and page.rim and page.rim() * k - 2 or -4
		if top <= book[4] + rim and P.clear(P.W, h)(x, top) then foot = top - h end
	end
	footAt(f, x, foot)
end

-- Over a page as dark as itself the note wears a clearer edge.
local function edge(f)
	local skin, g = NR.skin(), rawget(f, "glass")
	if skin.kind == "pln" and g and g.rim then g.rim:set(nil, skin.title[1], skin.title[2], skin.title[3], 0.45) end
end

-- ---------------------------------------------------------------- going through it
local turning = false      -- the tour itself is turning the page
local hello                -- the page saying its hello now
local function told(key)
	local t = NakisRoadSettings and NakisRoadSettings.tips
	if type(t) == "table" then t[key] = true end
end
local function said(v) if type(v) == "function" then return v() end return v end
local function ease(f, ctl)      -- the new words come up softly; the note itself stands still
	if NR.opt("quiet") then return end
	for _, r in ipairs({ f.title, f.body, f.hint, ctl }) do K.fade(r, 0.2, 1, 0.22) end
end

-- How often the tour may come back by itself (after a fight, a login) while you press nothing of it. Counted in the
-- tenths of the stop you are at (welcome = 2.1: back once), so a login doesn't start the count again.
P.BACK = 3
local function done()
	if NakisRoadChar then NakisRoadChar.welcome = nil end
	if NakisRoadSettings then NakisRoadSettings.toured = true end      -- (your next character isn't asked again)
	P.page = nil
	local f = paper.frame()
	f.redo = nil
	f:Hide()
	P.later(4)
end

function P.welcome(n)
	n = n or 1
	local all = stops()
	local it = all[n]
	if not it then return done() end
	local st, key = it[1], it[4]
	local fresh = P.page ~= n or not paper.up()
	hello = nil
	P.hideTip()
	P.page = n
	if NakisRoadChar then NakisRoadChar.welcome = n end      -- (a reload comes back here)
	local inBook = key or n == #all
	turning = true
	if key then
		if not B.isOpen(key) then B.peek(key) end      -- only looked in on: the book still opens where it was
		told("p:" .. key)
	elseif not inBook and B.isOpen() then B.close() end
	turning = false
	if st.tip then told(st.tip) end
	if st.ctl == "auto" then NakisRoadSettings.saidJunk = true end      -- (offered here: the first seller needn't ask again)
	local f = paper.frame()
	f.redo = function() P.welcome(n) end
	local ctl = control(st.ctl)
	local playFirst = st.play and hellos()      -- each page will say hello by itself: playing is the big button
	local place = byCard
	if inBook then place = byBook end
	paper.lay({ title = st.title, step = not inBook and not st.hero and ("%d of %d"):format(it[2], it[3]) or nil, body = said(st.body), ctl = ctl, hint = said(st.say),
		hero = st.hero, go = playFirst and st.skip or st.go or "Next", back = n > 1, place = place })
	paper.word(playFirst and st.go or st.skip or "Skip")
	f.skip:SetShown(n < #all)
	local function on() return P.welcome(n + 1) end
	f.onGo = playFirst and done or n < #all and on or function()
		done()
		B.close()
	end
	f.onBack = function() P.welcome(n - 1) end
	f.onSkip = playFirst and on or done
	if inBook then edge(f) end
	paper.open(f)
	if fresh then ease(f, ctl) end
	local a, b
	if key then a = seen(B.tab(key)) elseif st.at then a, b = st.at() end
	light(a, b, st.round, st.pad, st.out or key and 0, fresh)
	return true
end
-- After a fight or a reload: where you were. The book isn't opened again by itself. You never press anything: then you'd
-- rather play, and it stops asking.
function P.resume()
	local at = NakisRoadChar and tonumber(NakisRoadChar.welcome)
	local n = math.floor(at or 1)
	local back = at and math.floor((at - n) * 10 + 0.5) + 1 or 0
	if back > P.BACK then
		done()
		NR.say("I'll leave you to it. Type /ember tour whenever you want the look around.")
		return false
	end
	if n > #P.TOUR and not B.isOpen() then n = #P.TOUR end
	local up = P.welcome(n)
	if NakisRoadChar and NakisRoadChar.welcome then NakisRoadChar.welcome = n + back / 10 end
	return up
end
-- From Settings: from the start, with the card there to be shown.
function P.tourAgain()
	B.close()
	if NakisRoadChar and NakisRoadChar.hidden then
		NakisRoadChar.hidden = false
		if G.onChange then G.onChange() end
	end
	return P.welcome(1)
end

-- ---------------------------------------------------------------- a page's hello
local function helloDone(off)
	if hello then told("p:" .. hello) end
	if off then told("off") end
	hello = nil
	local f = paper.frame()
	f.redo = nil
	f:Hide()
	P.later(4)
end
function P.sayHello(key)
	local st = P.HELLO[key]
	if not st then return false end
	P.hideTip()
	hello = key
	local f = paper.frame()
	f.redo = function() P.sayHello(key) end
	local at60 = NR.sixty.view() and st.sixty
	paper.lay({ title = st.title, body = at60 and at60[1] or said(st.body), hint = at60 and at60[2] or said(st.say), go = "Got it", place = byBook })
	paper.word("No more tips")
	edge(f)
	f.skip:Show()
	f.onGo, f.onSkip = function() helloDone() end, function() helloDone(true) end
	paper.open(f)
	light(nil)
	return true
end

local hooked
local function watchBook()
	if hooked or not _G.NakisRoadBook then return end
	hooked = true
	_G.NakisRoadBook:HookScript("OnHide", function() P.shutBook() end)
end

-- The book turned to a page (NakisEmber/Polish.lua): the tour goes along with you, or the page says hello.
function P.opened(key)
	watchBook()
	if turning then return end
	if paper.up() and P.page and P.page <= #P.TOUR then      -- you opened the book by yourself: the tour waits where it was until you close it
		local f = paper.frame()
		P.page, f.redo = nil, nil
		light(nil)
		f:Hide()
		return P.later(4)
	end
	if paper.up() and P.page then
		for i, it in ipairs(stops()) do if it[4] == key then return P.welcome(i) end end
		return
	end
	if hello and hello ~= key then if paper.up() then helloDone() else hello = nil end end      -- (a fight put it away: it wasn't read)
	local t = NakisRoadSettings and NakisRoadSettings.tips
	if NakisRoadChar and NakisRoadChar.welcome or not hellos() or t["p:" .. key] then return end
	C_Timer.After(0.3, function()      -- once the page itself has come up
		if B.isOpen(key) and P.calm() and not paper.up() and hellos() and not NakisRoadSettings.tips["p:" .. key] then P.sayHello(key) end
	end)
end
-- The book was closed: a page's hello goes with it, and so does the tour through it.
function P.shutBook()
	if turning then return end
	if hello then if paper.up() then helloDone() else hello = nil end return end
	if P.page and P.page > #P.TOUR then done() end
end
