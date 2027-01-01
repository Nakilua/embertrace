-- Embertrace: settings, kept for the whole account. /ember config opens their page.

local _, NR = ...
if NR.twin then return end

NR.DEFAULTS = {
	quiet = false,         -- only the step and the arrow (NR.QUIET)
	autoAccept = true,     -- pick up quests that are on the route
	autoTurnIn = true,     -- hand in quests; stops whenever there is a reward to choose
	fadeCombat = true,     -- fade the window in combat instead of covering the fight
	combatAlpha = 0.3,
	lock = false,          -- the window can't be dragged
	compact = false,       -- just the step: no next-step line, no coordinates
	scale = 1.0,
	arrow = true,
	arrowScale = 1.0,      -- the arrow's own size, on top of the card's
	sound = true,          -- a soft chime when a step is done
	motion = true,         -- all movement: the step arriving, bars easing, the book opening, the tick (Kit.lua K.play / K.glide)
	asides = true,         -- the slips above the card: where you left off, a good place to pause, the road so far (Pull.lua)
	replan = true,         -- plan the rest of the zone again from where you are
	skin = "obsidian",     -- the theme everything wears (Theme.lua, Dusk.lua)
	reach = 4,             -- quests this many levels above you wait until you catch up
	pace = "balanced",     -- speed | balanced | all (Completionist): which quests are worth it (Guide.lua)
	sellJunk = true,       -- sell grey items when you open a vendor
	autoRepair = false,    -- repair at vendors without asking (off: it only tells you the cost)
	persona = nil,         -- nil until picked on first load
	announce = "chat",     -- chat | screen | off: where a rare or treasure close by is told (Rares.lua)
	textScale = 1,         -- the words' own size, on top of the card's (Kit.lua K.sizeOf)
	strongInk = false,     -- "Even stronger ink": quiet words drawn nearly as dark as the main ink. The usual ink is already the strong one (Theme.lua)
	shopHints = true,      -- one line when a trainer or recipe seller for your professions is close (Shop.lua)
	nearby = true,         -- the "While you're here" box on the card (Near.lua)
	levelBanner = true,    -- a banner across the screen when you level (Herald.lua)
	arrowColour = "road",  -- road (silver, gold near, green on it) or one colour: moon gold ember jade rose violet (Arrow.lua)
	announceSteps = true,  -- ... each finished goal of a quest too (Herald.lua)
	announceItems = false, -- ... things you loot that start a quest too (Herald.lua)
	announceParty = false, -- "Quest completed: X" in party chat, only when you're in a group (Herald.lua); off until you want it, since a group of strangers may not
	groupNotes = true,     -- notes about your group's quests: picked up, done first, both ready (Group.lua)
	groupHold = true,      -- auto hand-in waits while a groupmate on the same quest isn't done (Group.lua)
	plateMarks = true,     -- the quest mark and count beside a mob's nameplate (Plates.lua)
	questTips = true,      -- quest lines on mob, person and object tooltips (QuestTips.lua)
	tipGather = true,      -- veins, herbs, fish and beasts on tooltips: can you, and is there a point in it (NakisEmber_Tips)
	tipCraft = true,       -- ... what your crafts make of an item, who sells and teaches for them, recipes
	tipFrom = true,        -- ... where an item you don't have comes from, what a boss or a rare can drop
	tipPrice = true,       -- ... "Auction: 9s" and "Vendor: 1s", unless the game or another addon says it
	tipSell = true,        -- ... where an item sells best, and mobs that pay well (Farm.lua)
	ownQuestLines = true,  -- ... in Embertrace's words, in place of the game's own quest lines there
	liveCard = true,       -- the card's level clock and pace tick every second (Splits.lua S.follow, Window.lua W.live)
	cardDelta = true,      -- the card's small ahead/behind figure against your best run (Splits.lua S.liveDelta)
	ghostRun = true,       -- your best run drawn beside you on the Splits page
	itemButton = true,     -- the quest item button: drag it anywhere (Buttons.lua)
	targetList = true,     -- the click-to-target rows beside the quest item button (Targets.lua)
	targetW = 1,           -- the target list's rows, wider or narrower (Targets.lua)
	targetH = 1,           -- ... and taller or shorter
	itemLock = false,      -- keep the quest item button where it is
	flightTimer = true,    -- the flight card while you fly (Flight.lua, FlightCard.lua); on
	upgrades = true,
	markScale = 1.1,       -- every minimap mark and dot, on top of its own size
	mapMarkScale = 0.8,    -- the same for the world map, its own size
	mapAreas = true,       -- where a quest's work is (its mobs and objects) washed and dotted on the maps (Pins.lua)
	mapGivers = true,      -- the game's own ! where a quest open to you is given, from the quest database (Pins.lua)
	onlyOurMarks = true,   -- the game's own quest marks hidden while Embertrace's are on (its questPOI setting; Pins.lua)
	mapLibrary = false,    -- (off: 0.50.41 left Forever World Map with no marks; HBD hides icons off its own map) marks handed to the shared map pin library when one is loaded, so every map draws them steady (Pins.lua)
	dungeonPickups = true, -- the card says what you could pick up inside a dungeon (Dungeon.lua)
	markColour = "role",   -- the work marks on the maps: each role in its own colour, or one colour of your pick
	mapIcons = true,       -- the road's quests marked on the world map and the minimap (Pins.lua)
	smoothShift = false,   -- the game's main bar stops swapping pages on a shapeshift, so the shift hitch goes (Smooth.lua; takes a /reload to undo)
	hideTracker = true,    -- the game's own quest list ("All Objectives") hidden: the card does that job
	upgrades = true,       -- upgrade % on item tooltips and the best quest reward marked (Gear.lua)
	fishRing = false,      -- the ring of icons round the bobber (NakisEmber_Fishing/Ring.lua)
	fishSlip = false,      -- the little fishing journal beside it (Slip.lua)
	fishOtter = true,      -- the otter that naps under that ring (NakisEmber_Fishing/Otter.lua)
	fishSplash = true,     -- the splash louder, music and ambience quiet, while your line is out (Key.lua)
	mapSchools = false,    -- fishing schools on the world map and the minimap (NakisEmber_FishingMap)
	mapWrecks = false,     -- floating wreckage there
	lowSound = true,       -- a soft sound shortly before a lure, food, elixir or flask of yours runs out (Low.lua)

	guildErrands = true,   -- the Guild page: guildmates who have Embertrace see the errands you pin or take, and you see theirs (Guild.lua)

	endgame = true,        -- at 60 the card and the arrow leave the route and show what is left to do (NakisEmber_Sixty)
}

-- Quiet (players' most asked-for declutter, THE LAW as a switch): only the step and the
-- arrow. While it is on these read as below, whatever they are set to; turning it off
-- gives every one of them back as it was.
NR.QUIET = { compact = true, sound = false, lowSound = false, asides = false, nearby = false, shopHints = false, questTips = false,
	tipGather = false, tipCraft = false, tipFrom = false, tipPrice = false, tipSell = false,
	announce = "off", announceSteps = false, announceParty = false, levelBanner = false }
function NR.opt(key)
	-- one switch for both halves of quest handling: on when both are on
	if key == "autoQuests" then return NR.opt("autoAccept") and NR.opt("autoTurnIn") end





	local s = NakisRoadSettings
	if key ~= "quiet" and NR.QUIET[key] ~= nil and NR.opt("quiet") then return NR.QUIET[key] end
	local v = s and s[key]
	if v == nil then return NR.DEFAULTS[key] end
	return v
end

-- A second book for what the guide itself learns: none in the copy for everyone.
function NR.recorded()





	return nil
end
-- Does somebody read what this copy writes down about its own mistakes (a wrong arrow, a quest you couldn't get)?
-- In the copy for everyone nobody does: it writes none of it down, and says where to tell us instead.
function NR.forUs()




	return false
end
NR.TELL = "Tell me on CurseForge, so I can fix it."
-- Two helpers that sell or hide something wait in the copy for everyone until they are asked for (the tour and Settings offer them).
if not NR.forUs() then NR.DEFAULTS.sellJunk, NR.DEFAULTS.hideTracker = false, false end

function NR.setOpt(key, value)







	NakisRoadSettings = NakisRoadSettings or {}
	if key == "autoQuests" then NakisRoadSettings.autoAccept, NakisRoadSettings.autoTurnIn = value, value end
	-- one switch for the card and its item button; one for racing your best run and its figure on the card
	if key == "lock" then NakisRoadSettings.itemLock = value end
	if key == "ghostRun" then NakisRoadSettings.cardDelta = value end
	NakisRoadSettings[key] = value
	if key == "guildErrands" and NR.guild then NR.guild.switched() end
	-- how words look changes every window: restyle them all (that redraws the card too)
	if (key == "strongInk" or key == "textScale") and NR.restyle then NR.restyle() if NR.kit then NR.kit.resnap() end if key == "textScale" and NR.arrow and NR.arrow.place then NR.arrow.place() end return end
	if (key == "motion" or key == "quiet") and NR.kit and NR.kit.breathe then NR.kit.breathe() end
	if key == "flightTimer" and NR.flight then NR.flight.refresh() end
	if (key == "fishRing" or key == "fishSlip" or key == "fishOtter" or key == "motion" or key == "quiet") and NR.fishing then NR.fishing.apply() end
	if (key == "mapSchools" or key == "mapWrecks") and NR.fishing then
		NR.fishing.marks()
		if NR.mapLink then NR.mapLink.tell(key) end
	end
	if (key == "lowSound" or key == "quiet") and NR.low then
		NR.low.apply()
		if key == "lowSound" and NR.opt("lowSound") then NR.low.sample() end      -- (switched on, it lets you hear them)
	end
	if key == "fadeCombat" and NR.window and NR.window.fadeNow then NR.window.fadeNow() end
	-- switched on again: say hello, send our quests and ask for theirs
	if key == "groupNotes" and NR.comms then NR.comms.catchUp() NR.comms.send("R", {}, "ask") end
	if key == "smoothShift" and NR.smooth then NR.smooth.changed(value) end
	if key == "hideTracker" and NR.tracker then NR.tracker.apply() end
	if key == "endgame" and NR.sixty and NR.sixty.check() then NR.sixty.apply() end
	if key == "liveCard" and NR.window and NR.window.paceLine then NR.window.paceLine() NR.window.live() end
	if NR.pins and NR.pins.forgetWork then NR.pins.forgetWork() end     -- a map switch: work out the washes and dots again
	if NR.guide and NR.guide.onChange then NR.guide.onChange() end
end

-- Back to defaults: every setting as it came, and the card, arrow, marks and book at their
-- usual sizes. Where the card and the item button sit, the look, and who rides with you stay.
NR.SIZES = { "scale", "textScale", "arrowScale", "markScale", "mapMarkScale", "bookScale" }
function NR.resetOpts()
	local s = NakisRoadSettings
	if not s then return end
	local pace = NR.guide and NR.guide.pace and NR.guide.pace()
	local smooth = NR.opt("smoothShift")
	for k in pairs(NR.DEFAULTS) do if k ~= "skin" and k ~= "persona" then s[k] = nil end end
	if NR.guide and NR.guide.setPace and NR.guide.pace() ~= pace then   -- the pace went back too: read every road's levels again
		NR.guide.setPace(select(2, NR.guide.pace()))
	end
	for _, k in ipairs(NR.SIZES) do s[k] = nil end
	s.autoQuests = nil
	if NR.restyle then NR.restyle() end
	if smooth and NR.smooth then NR.smooth.changed(false) end
	if NR.tracker then NR.tracker.apply() end
	if NR.sixty and NR.sixty.check() then NR.sixty.apply() end
	if NR.flight then NR.flight.refresh() end
	if NR.fishing then NR.fishing.apply() NR.fishing.marks() end
	if NR.mapLink then NR.mapLink.tell() end
	if NR.low then NR.low.apply() end
	if NR.arrow and NR.arrow.place then NR.arrow.place() end
	if NR.book and NR.book.rescale then NR.book.rescale() end
	if NR.pins and NR.pins.forgetWork then NR.pins.forgetWork() end
	if NR.guide and NR.guide.onChange then NR.guide.onChange() end
end

-- The settings themselves are a page of the road book (Pages.lua).
function NR.config()
	if NR.book then NR.book.toggle("settings") end
end

-- Keybinding names (Bindings.xml)
BINDING_HEADER_NAKISROAD = "Embertrace"
BINDING_NAME_NAKISROAD_NEXT = "Skip to the next step"
BINDING_NAME_NAKISROAD_BACK = "Back one step"
BINDING_NAME_NAKISROAD_CONFIG = "Open settings"
_G["BINDING_NAME_CLICK NakisRoadItemButton:LeftButton"] = "Use the quest item"
_G["BINDING_NAME_CLICK NakisRoadTargetButton:LeftButton"] = "Target the first enemy listed"
_G["BINDING_NAME_CLICK NakisRoadFishButton:LeftButton"] = "Fishing: one key for everything"
BINDING_NAME_NAKISROAD_FISHING = "Fishing journal"
