-- Embertrace: skins. A skin is colours and a few shape choices, or (with `mat`) whole
-- materials: its own textures, frame, typefaces and page inks. Every frame asks
-- NR.skin() when it is styled, and is restyled once when the skin changes. Nothing here
-- runs while you play.
--
-- Other addons can add their own:  NakisRoad_RegisterSkin({ key = "mine", name = "Mine", ... })
-- Anything a skin leaves out falls back to Ember.

local _, NR = ...
if NR.twin then return end

local EMBER = {
	key = "ember", name = "Ember",
	blurb = "Dark and warm, with an orange edge.",
	bg = { 0.05, 0.045, 0.04, 0.88 },       -- the card
	panel = { 1, 0.62, 0.1, 0.10 },         -- the box around the step to do now
	accent = { 1, 0.62, 0.1 },              -- titles, the edge, the route bar
	text = { 1, 1, 1 },                     -- the step to do
	sub = { 0.75, 0.75, 0.75 },             -- who and where
	dim = { 0.5, 0.5, 0.5 },                -- counts, hints
	next = { 0.9, 0.9, 0.9 },               -- the steps after it
	travel = { 0.5, 0.83, 1 },
	xp = { 0.55, 0.25, 0.85 }, rested = { 0.25, 0.5, 1, 0.35 },
	doing = { 0.85, 0.55, 0.1 }, done = { 0.25, 0.75, 0.3 },
	good = { 0.3, 0.85, 0.35 }, warn = { 1, 0.75, 0.2 }, bad = { 1, 0.35, 0.3 },
	trough = { 1, 1, 1, 0.08 },             -- the empty part of a bar
	barText = { 1, 1, 1 },                  -- words written across a bar
	edge = "left",                          -- left | top | box | none | frame (thin dark frame, `rim` line on top) | game (the client's tooltip border)
	-- title = window names and headings, if not the accent; rim, border = the frame's colours;
	-- head = a strip behind titles; button, buttonOn, buttonText = filled buttons; check = ticked boxes
	-- bar = a texture path for the filled part of every bar; left out, bars are flat
}

NR.skins = { ember = EMBER }
NR.skinOrder = { "ember" }

function NakisRoad_RegisterSkin(s)
	if type(s) ~= "table" or type(s.key) ~= "string" then return end
	local listed = false
	for _, k in ipairs(NR.skinOrder) do if k == s.key then listed = true end end
	if not listed then NR.skinOrder[#NR.skinOrder + 1] = s.key end
	NR.skins[s.key] = setmetatable(s, { __index = EMBER })   -- EMBER here is the flat table above, whatever Ember itself becomes
	if type(s.page) == "table" then setmetatable(s.page, { __index = s }) end   -- a page ink left out is the skin's own
end

-- The inks for words written on a page (the step to do, the book's right-hand pane).
-- A skin without paper writes there in its usual colours.
function NR.page()
	local s = NR.skin()
	return s.page or s
end

NakisRoad_RegisterSkin({
	key = "daylight", name = "Daylight",
	blurb = "Near-black, a thin white line, nothing glowing.",
	bg = { 0.07, 0.07, 0.08, 0.94 }, panel = { 1, 1, 1, 0.05 },
	accent = { 0.92, 0.92, 0.95 }, sub = { 0.66, 0.68, 0.72 }, dim = { 0.45, 0.46, 0.5 },
	travel = { 0.55, 0.75, 1 }, xp = { 0.45, 0.55, 0.95 },
	doing = { 0.55, 0.65, 0.95 }, done = { 0.4, 0.8, 0.55 },
	edge = "top",
})

NakisRoad_RegisterSkin({
	key = "parchment", name = "Parchment",
	blurb = "Tan paper, dark text.",
	bg = { 0.86, 0.78, 0.62, 0.96 }, panel = { 0.35, 0.2, 0.05, 0.12 },
	accent = { 0.5, 0.12, 0.08 }, text = { 0.16, 0.1, 0.05 }, sub = { 0.32, 0.24, 0.15 },
	dim = { 0.45, 0.37, 0.27 }, next = { 0.25, 0.18, 0.1 }, travel = { 0.1, 0.25, 0.5 },
	xp = { 0.5, 0.32, 0.62 }, rested = { 0.15, 0.3, 0.7, 0.3 },
	doing = { 0.88, 0.62, 0.28 }, done = { 0.24, 0.5, 0.22 }, barText = { 0.12, 0.08, 0.04 },
	good = { 0.10, 0.38, 0.10 }, warn = { 0.53, 0.25, 0 }, bad = { 0.65, 0.1, 0.08 },
	gold = { 0.55, 0.38, 0.02 },     -- the shared gold is 1.2 to 1 on this tan: a deep amber for the splits' gold, the streak and the level flash
	trough = { 0, 0, 0, 0.12 }, edge = "box", light = true,
})

NakisRoad_RegisterSkin({
	key = "glass", name = "Glass",
	blurb = "See-through, almost invisible.",
	bg = { 0, 0, 0, 0.32 }, panel = { 0.3, 0.9, 1, 0.07 },
	accent = { 0.4, 0.9, 1 }, sub = { 0.85, 0.9, 0.92 }, dim = { 0.65, 0.7, 0.72 },
	travel = { 0.75, 0.9, 1 }, xp = { 0.4, 0.6, 1 },
	doing = { 0.3, 0.75, 0.95 }, done = { 0.35, 0.9, 0.6 },
	edge = "none",
})

NakisRoad_RegisterSkin({
	key = "contrast", name = "High contrast",
	blurb = "Black, white and yellow.",
	bg = { 0, 0, 0, 1 }, panel = { 1, 1, 1, 0.12 },
	accent = { 1, 0.9, 0 }, sub = { 1, 1, 1 }, dim = { 0.8, 0.8, 0.8 }, next = { 1, 1, 1 },
	travel = { 0.4, 0.9, 1 }, xp = { 0.3, 0.6, 1 }, rested = { 1, 1, 1, 0.35 },
	doing = { 1, 0.6, 0 }, done = { 0, 0.9, 0.2 }, trough = { 1, 1, 1, 0.2 },
	edge = "box",
})

NakisRoad_RegisterSkin({
	key = "horde", name = "Horde",
	blurb = "Blood red and iron black, for Orgrimmar's walls.",
	bg = { 0.07, 0.02, 0.02, 0.92 }, panel = { 0.8, 0.1, 0.08, 0.12 },
	accent = { 0.96, 0.29, 0.22 }, sub = { 0.82, 0.74, 0.7 }, dim = { 0.55, 0.45, 0.42 },
	travel = { 1, 0.7, 0.35 }, xp = { 0.6, 0.15, 0.2 }, rested = { 1, 0.55, 0.2, 0.3 },
	doing = { 0.86, 0.3, 0.12 }, done = { 0.55, 0.75, 0.25 },
	edge = "left",
})

NakisRoad_RegisterSkin({
	key = "sakura", name = "Sakura",
	blurb = "Cherry blossom pink on plum night, soft and bright.",
	bg = { 0.12, 0.06, 0.1, 0.9 }, panel = { 1, 0.55, 0.75, 0.1 },
	accent = { 1, 0.6, 0.78 }, sub = { 0.92, 0.82, 0.88 }, dim = { 0.62, 0.5, 0.58 },
	travel = { 0.7, 0.82, 1 }, xp = { 0.85, 0.45, 0.75 }, rested = { 0.6, 0.75, 1, 0.3 },
	doing = { 1, 0.55, 0.72 }, done = { 0.55, 0.88, 0.62 },
	edge = "top",
})

NakisRoad_RegisterSkin({
	key = "jade", name = "Jade Dragon",
	blurb = "Deep jade and old gold, like a temple dragon at dusk.",
	bg = { 0.02, 0.08, 0.06, 0.9 }, panel = { 0.2, 0.8, 0.55, 0.1 },
	accent = { 0.95, 0.78, 0.3 }, sub = { 0.72, 0.86, 0.78 }, dim = { 0.45, 0.58, 0.5 },
	travel = { 0.6, 0.9, 0.95 }, xp = { 0.2, 0.7, 0.5 }, rested = { 0.95, 0.8, 0.3, 0.3 },
	doing = { 0.25, 0.8, 0.55 }, done = { 0.95, 0.8, 0.3 },
	edge = "box",
})

NakisRoad_RegisterSkin({
	key = "midnight", name = "Midnight",
	blurb = "Indigo sky and moonlight silver, easy after dark.",
	bg = { 0.03, 0.04, 0.1, 0.9 }, panel = { 0.5, 0.55, 1, 0.08 },
	accent = { 0.65, 0.7, 1 }, sub = { 0.78, 0.8, 0.9 }, dim = { 0.48, 0.5, 0.62 },
	travel = { 0.6, 0.85, 1 }, xp = { 0.5, 0.4, 0.95 }, rested = { 0.4, 0.7, 1, 0.3 },
	doing = { 0.55, 0.6, 1 }, done = { 0.45, 0.85, 0.75 },
	edge = "left",
})

NakisRoad_RegisterSkin({
	key = "frost", name = "Frost",
	blurb = "Pale ice and cold blue light from Winterspring.",
	bg = { 0.06, 0.1, 0.14, 0.86 }, panel = { 0.6, 0.9, 1, 0.1 },
	accent = { 0.7, 0.92, 1 }, sub = { 0.85, 0.93, 0.97 }, dim = { 0.55, 0.65, 0.72 },
	travel = { 0.85, 0.95, 1 }, xp = { 0.4, 0.7, 0.95 }, rested = { 0.9, 0.95, 1, 0.3 },
	doing = { 0.45, 0.8, 1 }, done = { 0.6, 0.95, 0.8 }, bad = { 1, 0.44, 0.40 },
	edge = "top",
})

-- Forever's own windows (its options, its quest log, its talent sheet): near-black
-- panels inside one thin gold line, a darker strip for the title, gold headings over
-- white words, gold ticks, and the game's deep red buttons with gold lettering.
NakisRoad_RegisterSkin({
	key = "forever", name = "Forever",
	blurb = "Gold line, red buttons.",
	bg = { 0.055, 0.055, 0.065, 0.93 }, panel = { 1, 1, 1, 0.045 },
	accent = { 1, 0.82, 0.1 }, title = { 1, 0.82, 0.1 }, border = { 0.62, 0.48, 0.16 },
	head = { 0, 0, 0, 0.5 },                 -- the strip behind a window's title
	button = { 0.46, 0.05, 0.04 }, buttonOn = { 0.74, 0.1, 0.07 }, buttonText = { 1, 0.82, 0.1 },
	check = true,                            -- yes-or-no settings as ticked boxes, not sliding switches
	sub = { 0.82, 0.8, 0.76 }, dim = { 0.55, 0.53, 0.5 }, next = { 0.92, 0.91, 0.88 },
	travel = { 0.45, 0.78, 1 }, xp = { 0.5, 0.28, 0.82 }, rested = { 0.25, 0.5, 1, 0.4 },
	doing = { 0.86, 0.68, 0.05 }, done = { 0.08, 0.72, 0.22 },
	good = { 0.34, 0.8, 0.44 }, warn = { 1, 0.82, 0.1 }, bad = { 1, 0.3, 0.3 },
	trough = { 1, 1, 1, 0.07 },
	edge = "frame",
})

-- Forever's build in other tones.
-- Each keeps Forever's shape (one fine
-- line, a dark title strip, ticked boxes, filled buttons) and changes only its inks: the
-- ground, the line, the headings and the buttons. Words stay near-white on near-black, so
-- every one reads the same at a glance.
local function tone(key, name, blurb, t)
	local s = {}
	for k, v in pairs(NR.skins.forever) do s[k] = v end
	s.key, s.name, s.blurb = key, name, blurb
	for k, v in pairs(t) do s[k] = v end
	s.title = s.title or s.accent
	s.buttonText = s.buttonText or s.title
	s.warn = t.warn or s.title
	-- a finished bar and the xp bar are calmer here than Forever's own full green and violet
	s.done = t.done or { 0.3, 0.66, 0.42 }
	s.xp = t.xp or { 0.46, 0.32, 0.74 }
	-- Ember Glass: these looks are rounded and layered (Kit.lua K.glass). Forever
	-- itself keeps the game's own square frame.
	if t.glass == nil then s.glass = true end
	NakisRoad_RegisterSkin(s)
end

tone("foreverdusk", "Forever Dusk", "Like Forever, with dark orange text.", {
	accent = { 0.93, 0.5, 0.12 }, title = { 0.93, 0.5, 0.12 }, buttonText = { 0.98, 0.6, 0.2 },
	doing = { 0.86, 0.45, 0.1 }, warn = { 0.96, 0.56, 0.16 },
	button = { 0.3, 0.14, 0.05 }, buttonOn = { 0.56, 0.26, 0.08 },   -- dusk-brown, not the game's red beside orange words
})
tone("obsidian", "Obsidian", "Warm black glass, an ember line.", {
	bg = { 0.045, 0.034, 0.028, 0.95 }, panel = { 1, 0.55, 0.2, 0.045 },
	accent = { 0.96, 0.58, 0.24 }, title = { 1, 0.72, 0.42 }, border = { 0.5, 0.27, 0.12 },
	head = { 0.02, 0.01, 0.005, 0.6 },
	button = { 0.32, 0.11, 0.04 }, buttonOn = { 0.62, 0.24, 0.07 }, buttonText = { 1, 0.82, 0.6 },
	sub = { 0.84, 0.78, 0.72 }, dim = { 0.56, 0.5, 0.45 }, next = { 0.93, 0.89, 0.84 },
	doing = { 0.92, 0.5, 0.16 }, rested = { 0.9, 0.5, 0.2, 0.35 }, xp = { 0.62, 0.3, 0.7 },
})
tone("ashen", "Ashen", "Cold graphite, a pewter line.", {
	bg = { 0.06, 0.062, 0.066, 0.94 }, panel = { 1, 1, 1, 0.04 },
	accent = { 0.8, 0.82, 0.86 }, title = { 0.9, 0.91, 0.94 }, border = { 0.42, 0.44, 0.48 },
	button = { 0.2, 0.21, 0.24 }, buttonOn = { 0.36, 0.38, 0.43 }, buttonText = { 0.95, 0.96, 1 },
	doing = { 0.6, 0.68, 0.82 }, warn = { 1, 0.8, 0.3 },
})
tone("bloodstone", "Bloodstone", "Black-red stone, a garnet line.", {
	bg = { 0.06, 0.025, 0.027, 0.94 }, panel = { 1, 0.2, 0.2, 0.045 },
	accent = { 0.9, 0.3, 0.28 }, title = { 0.98, 0.7, 0.6 }, border = { 0.5, 0.14, 0.13 },
	button = { 0.36, 0.05, 0.05 }, buttonOn = { 0.62, 0.1, 0.09 }, buttonText = { 1, 0.84, 0.76 },
	sub = { 0.84, 0.77, 0.75 }, dim = { 0.56, 0.48, 0.47 },
	doing = { 0.86, 0.32, 0.22 }, warn = { 1, 0.78, 0.3 },
})
tone("tidewater", "Tidewater", "Deep sea blue, a gilt line.", {
	bg = { 0.028, 0.045, 0.07, 0.94 }, panel = { 0.4, 0.7, 1, 0.045 },
	accent = { 0.95, 0.8, 0.36 }, title = { 0.97, 0.84, 0.46 }, border = { 0.24, 0.38, 0.55 },
	button = { 0.07, 0.17, 0.32 }, buttonOn = { 0.13, 0.3, 0.55 }, buttonText = { 0.97, 0.86, 0.5 },
	sub = { 0.77, 0.81, 0.87 }, dim = { 0.48, 0.53, 0.6 },
	doing = { 0.4, 0.66, 0.95 },
})
tone("verdant", "Verdant", "Forest black, a jade line.", {
	bg = { 0.03, 0.055, 0.042, 0.94 }, panel = { 0.4, 1, 0.6, 0.04 },
	accent = { 0.42, 0.82, 0.58 }, title = { 0.9, 0.82, 0.48 }, border = { 0.2, 0.42, 0.3 },
	button = { 0.07, 0.24, 0.15 }, buttonOn = { 0.12, 0.42, 0.26 }, buttonText = { 0.94, 0.86, 0.56 },
	sub = { 0.78, 0.85, 0.8 }, dim = { 0.48, 0.57, 0.51 },
	doing = { 0.36, 0.76, 0.5 }, done = { 0.9, 0.8, 0.4 }, warn = { 1, 0.8, 0.3 },
})
tone("voidstone", "Voidstone", "Night violet, a pale lilac line.", {
	bg = { 0.045, 0.032, 0.068, 0.94 }, panel = { 0.7, 0.5, 1, 0.045 },
	accent = { 0.74, 0.6, 1 }, title = { 0.86, 0.78, 1 }, border = { 0.36, 0.26, 0.54 },
	button = { 0.2, 0.1, 0.34 }, buttonOn = { 0.36, 0.2, 0.58 }, buttonText = { 0.92, 0.86, 1 },
	sub = { 0.8, 0.77, 0.87 }, dim = { 0.52, 0.48, 0.6 },
	doing = { 0.62, 0.48, 0.95 }, warn = { 1, 0.8, 0.35 },
})
tone("sandstone", "Sandstone", "Desert dusk, a bronze line.", {
	bg = { 0.07, 0.055, 0.04, 0.94 }, panel = { 1, 0.8, 0.5, 0.045 },
	accent = { 0.86, 0.66, 0.38 }, title = { 0.95, 0.8, 0.55 }, border = { 0.48, 0.36, 0.2 },
	button = { 0.3, 0.19, 0.08 }, buttonOn = { 0.52, 0.34, 0.14 }, buttonText = { 1, 0.9, 0.7 },
	sub = { 0.84, 0.8, 0.73 }, dim = { 0.57, 0.52, 0.44 },
	doing = { 0.85, 0.62, 0.3 }, warn = { 1, 0.8, 0.3 },
})
tone("moonwell", "Moonwell", "Night-elf teal, a silver moon line.", {
	bg = { 0.025, 0.05, 0.058, 0.94 }, panel = { 0.5, 0.9, 0.95, 0.045 },
	accent = { 0.62, 0.86, 0.88 }, title = { 0.8, 0.94, 0.95 }, border = { 0.28, 0.46, 0.5 },
	button = { 0.06, 0.2, 0.23 }, buttonOn = { 0.12, 0.36, 0.4 }, buttonText = { 0.86, 0.97, 0.97 },
	sub = { 0.76, 0.85, 0.86 }, dim = { 0.46, 0.56, 0.58 },
	doing = { 0.42, 0.78, 0.82 }, warn = { 1, 0.82, 0.4 },
})
tone("rosewood", "Rosewood", "Dusky plum-brown, a rose copper line.", {
	bg = { 0.058, 0.036, 0.04, 0.94 }, panel = { 1, 0.6, 0.55, 0.045 },
	accent = { 0.88, 0.58, 0.52 }, title = { 0.96, 0.78, 0.7 }, border = { 0.48, 0.28, 0.27 },
	button = { 0.28, 0.12, 0.13 }, buttonOn = { 0.5, 0.24, 0.24 }, buttonText = { 1, 0.88, 0.8 },
	sub = { 0.86, 0.79, 0.77 }, dim = { 0.57, 0.5, 0.48 },
	doing = { 0.84, 0.52, 0.42 }, warn = { 1, 0.8, 0.35 },
})

-- The Wayfarer's Journal: not colours but materials. Windows are bound in dark tooled
-- leather with brass edging and stitched seams; what you are doing now is written on a
-- page of parchment set into the cover, under a wax seal. Art\mat-*.tga, all our own.
NakisRoad_RegisterSkin({
	key = "journal", name = "Journal",
	blurb = "Dark leather, brass, parchment.",
	mat = "mat",
	bg = { 0.09, 0.066, 0.047, 1 }, panel = { 0, 0, 0, 0 },
	accent = { 0.91, 0.47, 0.165 }, title = { 0.92, 0.78, 0.52 },
	text = { 0.953, 0.902, 0.784 }, sub = { 0.80, 0.72, 0.58 }, dim = { 0.60, 0.52, 0.40 }, next = { 0.90, 0.84, 0.71 },
	travel = { 0.60, 0.80, 0.86 },
	xp = { 0.50, 0.33, 0.62 }, rested = { 0.36, 0.52, 0.72, 0.45 },
	doing = { 0.86, 0.50, 0.16 }, done = { 0.42, 0.60, 0.26 },
	good = { 0.60, 0.80, 0.36 }, warn = { 0.96, 0.74, 0.30 }, bad = { 0.92, 0.36, 0.26 },
	trough = { 0, 0, 0, 0.5 }, barText = { 1, 0.96, 0.86 },
	bar = "Interface\\AddOns\\NakisEmber\\Art\\mat-bar",
	button = { 0.52, 0.30, 0.12 }, buttonOn = { 0.91, 0.47, 0.165 }, buttonText = { 1, 0.95, 0.82 },
	type = {   -- the Fell types (Fonts\\OFL.txt): a book face for what is written, small capitals for names
		title = { "Interface\\AddOns\\NakisEmber\\Fonts\\fell.ttf", 18 },
		head = { "Interface\\AddOns\\NakisEmber\\Fonts\\fell-sc.ttf", 15 },
		note = { "Interface\\AddOns\\NakisEmber\\Fonts\\fell-it.ttf", 13 },
	},
	page = {
		barText = { 0.15, 0.09, 0.04 }, doing = { 0.90, 0.58, 0.24 }, done = { 0.56, 0.70, 0.34 },
		text = { 0.17, 0.10, 0.05 }, sub = { 0.36, 0.25, 0.14 }, dim = { 0.47, 0.37, 0.25 }, next = { 0.24, 0.16, 0.09 },
		accent = { 0.62, 0.16, 0.08 }, title = { 0.45, 0.12, 0.06 }, travel = { 0.14, 0.30, 0.44 },
		good = { 0.16, 0.38, 0.10 }, warn = { 0.54, 0.25, 0.01 }, bad = { 0.66, 0.10, 0.07 },
		gold = { 0.48, 0.31, 0.01 },
	},
	-- the cover takes on the country you are travelling: its accent and a breath of colour in the leather
	biome = {
		dust = { accent = { 0.85, 0.63, 0.29 }, tint = { 1, 0.97, 0.90 } },
		blight = { accent = { 0.66, 0.72, 0.42 }, tint = { 0.92, 0.98, 0.88 } },
		jungle = { accent = { 0.50, 0.74, 0.38 }, tint = { 0.90, 1, 0.90 } },
		ash = { accent = { 0.89, 0.36, 0.18 }, tint = { 1, 0.90, 0.86 } },
		frost = { accent = { 0.66, 0.80, 0.86 }, tint = { 0.88, 0.94, 1 } },
		highland = { accent = { 0.79, 0.69, 0.45 }, tint = { 0.97, 1, 0.93 } },
	},
	edge = "none",
})

-- The Journal's sisters: the same book bound in other hides and metals. Each has its own
-- pictures (tools/make_materials.py --look=<prefix>) and its own inks; everything a sister
-- doesn't name, it takes from the Journal. They keep their own colours in every country.
local function sister(over)
	local base = NR.skins.journal
	local s = {}
	for k, v in pairs(base) do s[k] = v end
	for k, v in pairs(over) do s[k] = v end
	local pg = {}
	for k, v in pairs(base.page) do pg[k] = v end
	for k, v in pairs(over.page or {}) do pg[k] = v end
	s.page, s.biome = pg, false
	NakisRoad_RegisterSkin(s)
end

sister({
	key = "nightbound", name = "Nightbound", mat = "night",
	blurb = "Midnight leather, silver, pale vellum.",
	bg = { 0.045, 0.06, 0.10, 1 },
	accent = { 0.56, 0.74, 0.95 }, title = { 0.84, 0.89, 0.95 },
	text = { 0.90, 0.93, 0.97 }, sub = { 0.68, 0.74, 0.82 }, dim = { 0.48, 0.54, 0.63 }, next = { 0.82, 0.87, 0.93 },
	travel = { 0.62, 0.84, 0.92 },
	xp = { 0.42, 0.36, 0.78 }, rested = { 0.40, 0.62, 0.86, 0.45 },
	doing = { 0.36, 0.58, 0.90 }, done = { 0.36, 0.66, 0.50 },
	good = { 0.50, 0.82, 0.62 }, warn = { 0.96, 0.78, 0.40 }, bad = { 0.94, 0.42, 0.40 },
	barText = { 0.95, 0.97, 1 },
	button = { 0.16, 0.24, 0.40 }, buttonOn = { 0.36, 0.56, 0.90 }, buttonText = { 0.94, 0.97, 1 },
	metal = { 0.80, 0.85, 0.90 }, sealInk = { 0.02, 0.04, 0.20 }, sealLip = { 0.6, 0.76, 1 },
	page = {
		barText = { 0.08, 0.10, 0.14 }, doing = { 0.42, 0.62, 0.90 }, done = { 0.44, 0.68, 0.52 },
		text = { 0.09, 0.11, 0.16 }, sub = { 0.26, 0.31, 0.38 }, dim = { 0.40, 0.45, 0.52 }, next = { 0.16, 0.19, 0.25 },
		accent = { 0.10, 0.24, 0.62 }, title = { 0.08, 0.18, 0.48 }, travel = { 0.12, 0.34, 0.50 },
		good = { 0.10, 0.40, 0.24 }, warn = { 0.55, 0.29, 0.02 }, bad = { 0.66, 0.12, 0.12 }, gold = { 0.48, 0.33, 0.02 },
	},
})

sister({
	key = "warbound", name = "Warbound", mat = "war",
	blurb = "Oxblood, black iron, bone.",
	bg = { 0.085, 0.035, 0.03, 1 },
	accent = { 0.94, 0.42, 0.16 }, title = { 0.90, 0.82, 0.70 },
	text = { 0.95, 0.90, 0.82 }, sub = { 0.80, 0.70, 0.62 }, dim = { 0.60, 0.48, 0.42 }, next = { 0.90, 0.82, 0.74 },
	xp = { 0.56, 0.30, 0.60 }, rested = { 0.40, 0.52, 0.70, 0.45 },
	doing = { 0.88, 0.40, 0.14 }, done = { 0.46, 0.60, 0.26 },
	button = { 0.42, 0.12, 0.09 }, buttonOn = { 0.86, 0.30, 0.12 }, buttonText = { 1, 0.94, 0.86 },
	metal = { 0.72, 0.70, 0.66 }, sealInk = { 0, 0, 0 }, sealLip = { 1, 0.5, 0.4 },
	page = {
		doing = { 0.86, 0.44, 0.20 }, accent = { 0.56, 0.10, 0.06 }, title = { 0.40, 0.08, 0.05 },
		good = { 0.14, 0.35, 0.09 }, warn = { 0.50, 0.23, 0.01 }, bad = { 0.60, 0.08, 0.05 }, gold = { 0.45, 0.29, 0.01 },
	},
})

sister({
	key = "wildwood", name = "Wildwood", mat = "wild",
	blurb = "Forest hide, bronze, cream.",
	bg = { 0.04, 0.07, 0.05, 1 },
	accent = { 0.84, 0.66, 0.30 }, title = { 0.90, 0.78, 0.56 },
	text = { 0.92, 0.93, 0.84 }, sub = { 0.72, 0.76, 0.62 }, dim = { 0.50, 0.56, 0.44 }, next = { 0.84, 0.87, 0.74 },
	xp = { 0.46, 0.36, 0.66 }, rested = { 0.38, 0.56, 0.70, 0.45 },
	doing = { 0.84, 0.60, 0.20 }, done = { 0.46, 0.68, 0.32 },
	button = { 0.16, 0.30, 0.18 }, buttonOn = { 0.78, 0.56, 0.20 }, buttonText = { 0.98, 0.96, 0.86 },
	metal = { 0.86, 0.62, 0.38 }, sealInk = { 0.28, 0.14, 0 }, sealLip = { 1, 0.92, 0.6 },
	page = {
		barText = { 0.11, 0.12, 0.05 }, doing = { 0.84, 0.62, 0.22 }, done = { 0.50, 0.68, 0.34 },
		text = { 0.12, 0.13, 0.06 }, sub = { 0.30, 0.31, 0.16 }, dim = { 0.42, 0.43, 0.27 }, next = { 0.19, 0.20, 0.10 },
		accent = { 0.48, 0.29, 0.03 }, title = { 0.16, 0.32, 0.12 },
		good = { 0.13, 0.38, 0.10 }, warn = { 0.54, 0.26, 0.01 }, gold = { 0.46, 0.30, 0.01 },
	},
})

sister({
	key = "blossom", name = "Blossom", mat = "bloss",
	blurb = "Plum leather, rose gold, blush washi.",
	bg = { 0.085, 0.045, 0.07, 1 },
	accent = { 0.96, 0.62, 0.74 }, title = { 0.96, 0.80, 0.76 },
	text = { 0.97, 0.91, 0.92 }, sub = { 0.82, 0.70, 0.74 }, dim = { 0.62, 0.50, 0.56 }, next = { 0.92, 0.84, 0.86 },
	xp = { 0.62, 0.36, 0.70 }, rested = { 0.50, 0.56, 0.80, 0.45 },
	doing = { 0.92, 0.52, 0.62 }, done = { 0.56, 0.68, 0.42 },
	button = { 0.36, 0.14, 0.28 }, buttonOn = { 0.88, 0.46, 0.62 }, buttonText = { 1, 0.95, 0.96 },
	metal = { 0.92, 0.70, 0.64 }, sealInk = { 0.24, 0.02, 0.10 }, sealLip = { 1, 0.75, 0.85 },
	page = {
		barText = { 0.15, 0.07, 0.09 }, doing = { 0.90, 0.54, 0.64 }, done = { 0.58, 0.70, 0.44 },
		text = { 0.16, 0.08, 0.10 }, sub = { 0.38, 0.24, 0.28 }, dim = { 0.50, 0.38, 0.42 }, next = { 0.24, 0.13, 0.16 },
		accent = { 0.66, 0.14, 0.34 }, title = { 0.50, 0.10, 0.28 },
		good = { 0.16, 0.39, 0.10 }, warn = { 0.56, 0.27, 0.01 }, gold = { 0.49, 0.32, 0.02 },
	},
})

-- The metals: Ember and the looks that were flat colour before 0.43.0, now forged. One set
-- of bare-metal pictures (Art\iron-*, tools/make_materials.py --look=iron) serves them all:
-- a hammered plate the look tints with `tint`, and a riveted frame, studs, rims and rules
-- it tints with `alloy`. The step to do sits in a well sunk into the plate, under a stone
-- set in a beaded collar (`stone`); figures and cards sit in wells of their own. Each keeps
-- the colours it always had for its words and bars.
local function forge(key, over)
	local base = NR.skins[key]
	local s = {}
	for k, v in pairs(base) do s[k] = v end
	s.mat, s.forged, s.well, s.cover, s.edge = "iron", true, true, "plate", "none"
	s.bg = { base.bg[1], base.bg[2], base.bg[3], 1 }
	s.panel = { 0, 0, 0, 0 }
	s.trough = { 0, 0, 0, 0.5 }
	s.bar = "Interface\\AddOns\\NakisEmber\\Art\\mat-bar"
	s.biome = false
	for k, v in pairs(over) do s[k] = v end
	s.metal = s.metal or s.alloy
	NR.skins[key] = nil                       -- registered again below, in the same place in the order
	NakisRoad_RegisterSkin(s)
end

forge("ember", {
	blurb = "Charred iron, warm copper.",
	tint = { 0.31, 0.26, 0.22 }, alloy = { 0.96, 0.74, 0.54 },
	title = { 1, 0.74, 0.34 },
	button = { 0.40, 0.21, 0.08 }, buttonOn = { 0.92, 0.50, 0.08 }, buttonText = { 1, 0.95, 0.86 },
	stone = { 1, 0.50, 0.12 }, sealInk = { 0.22, 0.06, 0 }, sealLip = { 1, 0.86, 0.6 },
})
forge("daylight", {
	blurb = "Brushed steel, bright and plain.",
	tint = { 0.25, 0.25, 0.27 }, alloy = { 0.90, 0.92, 0.96 },
	button = { 0.24, 0.25, 0.29 }, buttonOn = { 0.62, 0.66, 0.76 }, buttonText = { 1, 1, 1 },
	stone = { 0.80, 0.84, 0.94 }, sealInk = { 0.05, 0.06, 0.10 }, sealLip = { 1, 1, 1 },
})
forge("horde", {
	blurb = "Blood-red plate, black iron rivets.",
	tint = { 0.36, 0.10, 0.09 }, alloy = { 0.60, 0.56, 0.54 },
	title = { 0.96, 0.80, 0.66 },
	button = { 0.42, 0.08, 0.06 }, buttonOn = { 0.84, 0.16, 0.10 }, buttonText = { 1, 0.92, 0.86 },
	stone = { 0.95, 0.14, 0.10 }, sealInk = { 0.14, 0, 0 }, sealLip = { 1, 0.6, 0.5 },
})
forge("sakura", {
	blurb = "Plum plate, rose gold, blossom pink.",
	tint = { 0.36, 0.19, 0.31 }, alloy = { 1, 0.78, 0.74 },
	button = { 0.38, 0.16, 0.30 }, buttonOn = { 0.90, 0.46, 0.64 }, buttonText = { 1, 0.95, 0.97 },
	stone = { 1, 0.56, 0.76 }, sealInk = { 0.24, 0.03, 0.12 }, sealLip = { 1, 0.86, 0.92 },
})
forge("jade", {
	blurb = "Jade plate bound in old gold.",
	tint = { 0.09, 0.30, 0.22 }, alloy = { 1, 0.84, 0.46 },
	button = { 0.08, 0.30, 0.22 }, buttonOn = { 0.80, 0.62, 0.18 }, buttonText = { 1, 0.96, 0.84 },
	stone = { 0.24, 0.86, 0.58 }, sealInk = { 0, 0.14, 0.08 }, sealLip = { 0.8, 1, 0.9 },
})
forge("midnight", {
	blurb = "Indigo plate, moonlit silver.",
	tint = { 0.13, 0.16, 0.37 }, alloy = { 0.80, 0.85, 1 },
	button = { 0.14, 0.17, 0.40 }, buttonOn = { 0.46, 0.52, 0.94 }, buttonText = { 0.95, 0.96, 1 },
	stone = { 0.56, 0.62, 1 }, sealInk = { 0.03, 0.04, 0.20 }, sealLip = { 0.86, 0.9, 1 },
})
forge("frost", {
	blurb = "Cold blue steel, rimed with frost.",
	tint = { 0.27, 0.40, 0.50 }, alloy = { 0.86, 0.95, 1 },
	button = { 0.16, 0.32, 0.44 }, buttonOn = { 0.42, 0.74, 0.94 }, buttonText = { 0.96, 1, 1 },
	stone = { 0.62, 0.90, 1 }, sealInk = { 0.03, 0.14, 0.22 }, sealLip = { 1, 1, 1 },
})

-- Which country a zone is, by its map: a skin with a `biome` table shifts with it.
NR.BIOME = {
	[1411] = "dust", [1413] = "dust", [1441] = "dust", [1443] = "dust", [1446] = "dust", [1451] = "dust", [1418] = "dust",
	[1420] = "blight", [1421] = "blight", [1422] = "blight", [1423] = "blight", [1448] = "blight",
	[1434] = "jungle", [1435] = "jungle", [1444] = "jungle", [1445] = "jungle", [1449] = "jungle", [1440] = "jungle",
	[1427] = "ash", [1428] = "ash", [1419] = "ash",
	[1452] = "frost", [1447] = "frost", [1416] = "frost",
	[1417] = "highland", [1424] = "highland", [1425] = "highland", [1412] = "highland", [1442] = "highland",
	-- the Alliance side of the world
	[1436] = "dust", [1431] = "blight", [1426] = "frost",
	[1437] = "jungle", [1438] = "jungle", [1439] = "jungle",
	[1429] = "highland", [1432] = "highland", [1433] = "highland",
}

function NR.baseSkin()
	return NR.skins[NR.opt("skin") or "obsidian"] or NR.skins.obsidian
end

-- Stronger ink is how every look is drawn now:
-- every look keeps its colours, but the quiet words (who and where, counts,
-- hints) are drawn most of the way to the main text colour, on the card and on paper.
-- "Even stronger ink" (Settings, for tired eyes and bright rooms) goes nearly
-- all the way. A view over the look, not a copy: a biome shift or a new look shows through
-- it at once. Each mixed colour is made once per source colour and strength, so NR.hex and
-- the redraws see the same table every time.
local function toward(cache, a, b, t)
	if not (a and b) then return a end
	local m = cache[a]
	if m and m.b == b then return m.c end
	local c = { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t, a[4] }
	cache[a] = { b = b, c = c }
	return c
end
NR.STRONG = { sub = 0.6, dim = 0.55 }
NR.STRONGER = { sub = 0.85, dim = 0.8 }
local function strengthOf(strengths)
	local mixed = setmetatable({}, { __mode = "k" })
	local views = setmetatable({}, { __mode = "k" })
	local function inks(src, k)
		local t = strengths[k]
		if t then return toward(mixed, src[k], src.text, t) end
	end
	return function(base)
		local v = views[base]
		if v then return v end
		local pageView
		v = setmetatable({}, { __index = function(_, k)
			if k == "page" then
				local pg = base.page
				if not pg then return nil end
				if not pageView or pageView.of ~= pg then
					local of = pg
					pageView = setmetatable({ of = of }, { __index = function(_, j) return inks(of, j) or of[j] end })
				end
				return pageView
			end
			return inks(base, k) or base[k]
		end, __newindex = base })
		views[base] = v
		return v
	end
end
local usualView, strongerView = strengthOf(NR.STRONG), strengthOf(NR.STRONGER)

-- A theme in its stronger inks: what Dusk.lua makes the look everything wears from.
function NR.inked(base)
	if NR.opt("strongInk") then return strongerView(base) end
	return usualView(base)
end
function NR.skin() return NR.dusk.skin(NR.baseSkin()) end


-- "|cffrrggbb" for a skin colour, for text that mixes colours on one line
local hexOf = setmetatable({}, { __mode = "k" })   -- worked out once per colour: the card asks on every redraw
function NR.hex(c)
	local h = hexOf[c]
	if not h then
		local f = math.floor
		h = ("|cff%02x%02x%02x"):format(f(c[1] * 255 + 0.5), f(c[2] * 255 + 0.5), f(c[3] * 255 + 0.5))
		hexOf[c] = h
	end
	return h
end

-- A colour that will be read on a page. On light paper (a page whose ink is dark) a light
-- colour is drawn in the page's own title ink instead, so nothing bright sits on
-- parchment.
-- On dark pages every colour passes as it is.
local function lum(c) return 0.2126 * c[1] + 0.7152 * c[2] + 0.0722 * c[3] end
NR.LIGHT_INK = 0.5          -- brighter than this does not belong on light paper
function NR.onPaper(c, pg)
	if not (c and pg and pg.text) then return c end
	if lum(pg.text) >= 0.35 then return c end            -- a dark page: light words are right
	if lum(c) <= NR.LIGHT_INK then return c end
	return pg.title or pg.text
end

-- Words coloured by what they are: a quest's name in
-- quest gold, a person or a mob in blue, an item in violet, a place in peach. Only the name takes
-- the colour; the verbs keep the line's own ink. Dark pages get light tints, paper gets deep inks
-- (nothing bright on parchment). Where the page's own accent is already a gold, quests wear it, so
-- one card never holds two golds.
local WORD_DARK = { quest = { 1, 0.84, 0.46 }, who = { 0.6, 0.8, 1 }, item = { 0.8, 0.71, 1 }, place = { 0.97, 0.71, 0.54 } }
local WORD_PAPER = { quest = { 0.44, 0.26, 0.02 }, who = { 0.1, 0.27, 0.52 }, item = { 0.37, 0.18, 0.53 }, place = { 0.53, 0.25, 0.09 } }
local wordOf = setmetatable({}, { __mode = "k" })
local function goldish(c)
	if not c then return false end
	local hi, lo = math.max(c[1], c[2], c[3]), math.min(c[1], c[2], c[3])
	return c[1] >= c[2] and c[2] > c[3] and hi - lo > 0.35 and c[2] / c[1] > 0.6
end
function NR.wordInk(kind, pg)
	pg = pg or NR.skin()
	local own = rawget(pg, "words")            -- the new look's own four (Dusk.lua)
	if own then return own[kind] or pg.text end
	local mine = wordOf[pg]
	if not mine then
		local paper = pg.text and lum(pg.text) < 0.35
		mine = {}
		for k, c in pairs(paper and WORD_PAPER or WORD_DARK) do mine[k] = c end
		if goldish(pg.accent) and (not paper or lum(pg.accent) <= NR.LIGHT_INK) then mine.quest = pg.accent end
		wordOf[pg] = mine
	end
	return mine[kind] or pg.text
end

-- Things that want restyling when the skin changes register here.
local stylers = {}
function NR.onSkin(fn) stylers[#stylers + 1] = fn end

-- Re-styles every window in the look as it is now (a look picked, stronger ink, text size).
function NR.restyle()
	for _, fn in ipairs(stylers) do fn(NR.skin()) end
	if NR.guide and NR.guide.onChange then NR.guide.onChange() end
end

function NR.setSkin(key)
	if not NR.skins[key] then return false end
	NR.setOpt("skin", key)
	NR.restyle()
	return true
end

-- Shifts a skin that has biomes to the country of `zone` (a uiMapID). Free unless the
-- zone's country or the skin has changed since the last call.
local biomeNow, biomeSkin, biomeBase = nil, nil, {}
function NR.biome(zone)
	local skin = NR.baseSkin()                -- the look itself: a shift is written into it, not into the ink view
	local name = skin.biome and NR.BIOME[zone or 0] or nil
	if name == biomeNow and skin == biomeSkin then return end
	if not skin.biome then biomeNow, biomeSkin = name, skin return end
	local base = biomeBase[skin]
	if not base then
		base = { accent = skin.accent, tint = rawget(skin, "tint") or false, buttonOn = skin.buttonOn }
		biomeBase[skin] = base
	end
	local b = name and skin.biome[name]
	skin.accent = b and b.accent or base.accent
	skin.tint = b and b.tint or (base.tint or nil)
	skin.buttonOn = b and { b.accent[1] * 0.92, b.accent[2] * 0.88, b.accent[3] * 0.85 } or base.buttonOn
	biomeNow, biomeSkin = name, skin
	for _, fn in ipairs(stylers) do fn(NR.skin()) end
end

-- Obsidian became the house look in 0.50.290, with everything redrawn: whoever was here before is
-- moved onto it once, and told where the others are.
NR.on("PLAYER_LOGIN", function()
	local s = NakisRoadSettings
	if s and not s.duskOffered then
		s.duskOffered = true
		if s.skin and s.skin ~= "obsidian" then
			s.skin = nil
			for _, fn in ipairs(stylers) do fn(NR.skin()) end
			if NR.say then NR.say("a whole new look. Your other themes are redrawn too: they are on the Themes page.") end
		end
	end
end)

function NR.nextSkin()
	local now = NR.skin().key
	for i, key in ipairs(NR.skinOrder) do
		if key == now then
			local nxt = NR.skinOrder[i % #NR.skinOrder + 1]
			NR.setSkin(nxt)
			return NR.skins[nxt]
		end
	end
end
