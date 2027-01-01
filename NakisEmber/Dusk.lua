-- Embertrace: the look since 0.50.290.
-- The place you are in lies at dusk behind
-- the zone's name, the XP bar is its horizon, and the route falls from it as one glowing line.
-- Here: its colours, worked out from whichever theme you wear. NR.skin() hands them out, so every
-- window asks for its colours as it always has. The shapes are in DuskKit.lua.

local _, NR = ...
if NR.twin then return end
local D = {}
NR.dusk = D

local function h(s, a) return { tonumber(s:sub(1, 2), 16) / 255, tonumber(s:sub(3, 4), 16) / 255, tonumber(s:sub(5, 6), 16) / 255, a } end
local BLACK, WHITE = { 0, 0, 0 }, { 1, 1, 1 }
local function mix(a, b, t, al) return { a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t, al } end
D.hex, D.mix = h, mix

-- What each colour is for. Obsidian wears them as they were drawn; every other theme makes its own.
--   text  the step to do, figures      soft   words to read           sub  quiet words      dim  hints, counts
--   accent, deep  the route's fire      warm   small lit marks         lit  the brightest    far  the route still to walk
--   bg, bg2  the card, top and foot     hollow an open mark's heart    sign a mark drawn on a lit one
--   line  the light on edges and rules, always faint
local function obsidian()
	return {
		text = h "fff3e4", soft = h "ede3d6", sub = h "bfb2a5", dim = h "978a7e", title = h "ffcf98", head = h "ffd9ae",
		accent = h "f5943d", deep = h "9e3d12", warm = h "ffc27a", lit = h "ffd9a0", far = h "6b503b", walk = h "c25a1e", goal = h "b39c82",
		bg = h("14100d", 1), bg2 = h "0c0907", ground = h "0d0a08", hollow = h "120d0a", sign = h "1c0d04", line = h "ffe2c0",
		xp = h "a560c0", xpLit = h "d69aeb", xpBead = h "fbeaff", restInk = h "d9b6ea", restFill = h("8a56a0", 0.4),
		good = h "5fcf80", bad = h "f09a8a", hand = h "4fbf74", handLit = h "7fe3a0", doneFill = h "1d3a26", doneTick = h "a9efbf", goalDone = h "a9c9b0",
		btn = h "b34a18", btn2 = h "8a3410", btnInk = h "ffe9cf",
		words = { quest = h "ffa850", who = h "8fc4f5", item = h "c8a8f0", place = h "ffcf98" },
	}
end

-- The paper each bound theme writes its step on, as one flat colour, to mix inks toward.
local PAPER = { journal = h "c6b491", nightbound = h "bbc0c2", warbound = h "bcaa88", wildwood = h "c1bb98", blossom = h "ceb9b3" }

-- A theme's own colours in the same parts. `pg` is its paper's inks, for the step on a bound theme.
local function made(s, pg)
	local lt = (pg or s.light) and true or false
	local bg = { s.bg[1], s.bg[2], s.bg[3], 1 }
	local B = pg and (PAPER[s.key] or h "c6b491") or ((s.key == "frost" or s.forged) and s.tint and mix(bg, s.tint, 0.25)) or bg
	B[4] = 1
	local p = pg or s
	local A, T, X = p.accent, p.text, s.xp
	local function up(c, t) return lt and mix(c, BLACK, t * 0.25) or mix(c, WHITE, t) end
	local good, bad = lt and p.good or mix(p.good, WHITE, 0.12), lt and p.bad or mix(p.bad, WHITE, 0.3)
	local btn = s.buttonOn or (s.light and s.accent) or mix(s.accent, BLACK, 0.45)
	local ground = s.key == "glass" and h "05090b" or s.light and h "c3ae84" or (s.page or s.forged) and mix(bg, BLACK, 0.25) or bg
	return {
		text = T, soft = mix(T, p.sub, 0.35), sub = mix(p.sub, B, lt and 0.04 or 0.14), dim = mix(p.dim, B, lt and 0.06 or 0.2),
		title = p.title or A, head = p.title or A,
		accent = A, deep = mix(A, lt and B or BLACK, 0.38), warm = up(A, 0.3), lit = up(A, 0.6), far = mix(A, B, 0.55), walk = mix(A, lt and B or BLACK, 0.38), goal = up(A, 0.3),
		bg = B, bg2 = mix(B, BLACK, lt and 0.05 or 0.3), ground = ground, hollow = lt and mix(B, WHITE, 0.2) or mix(B, BLACK, 0.35),
		sign = lt and h "fff6e4" or h "140a04", line = lt and h "3a2410" or mix(A, WHITE, 0.7),
		xp = X, xpLit = mix(X, WHITE, 0.3), xpBead = lt and mix(X, BLACK, 0.4) or mix(X, WHITE, 0.85), restInk = lt and mix(X, BLACK, 0.35) or mix(X, WHITE, 0.55),
		restFill = s.rested and { s.rested[1], s.rested[2], s.rested[3], 0.4 } or mix(X, BLACK, 0.2, 0.4),
		good = good, bad = bad, hand = lt and h "2f7a44" or h "4fbf74", handLit = lt and h "2f8a4c" or h "7fe3a0",
		doneFill = lt and h "d8e2b8" or h "1d3a26", doneTick = lt and h "1d5a30" or h "a9efbf", goalDone = lt and p.sub or h "a9c9b0",
		btn = btn, btn2 = mix(btn, BLACK, 0.22), btnInk = s.buttonText or h "fffaf0",
		words = { quest = NR.wordInk("quest", p), who = NR.wordInk("who", p), item = NR.wordInk("item", p), place = NR.wordInk("place", p) },
	}
end

-- ---------------------------------------------------------------- words you can read
-- Every ink of every theme, ours or somebody else's, is made here to stand out from what it is written on.
-- Measured as WCAG does: 4.5 to 1 is the least for words. They get more
-- than that, because the coming rows are written a little fainter and the whole card lets the world through in a fight.
--   D.clear(ink, ground, least)   the ink itself where it reads, else the same hue a little lighter (darker on a pale ground)
D.READ, D.DARK, D.HIDE, D.PALE, D.UP = 4.5, 6.6, 5.7, 4.75, 6      -- the least anywhere; then what the words get on a dark card, on leather, on paper, on the picture
D.FAR = 0.92                                -- the faintest a coming row's words get (on paper they stay whole)
D.FIGHT, D.FIGHT_PAPER = 0.88, 0.98         -- how much of the card stays in a fight, at the least; paper needs nearly all of itself, or its gold would have to go as dark as its ink
local MILK = h "fffaf2"                    -- as light as an ink gets: never a hard white. (Darker, it goes toward black, which keeps its hue, and stops long before.)
function D.clear(c, ground, least)
	local con = NR.kit.contrast
	local now = con(c, ground)
	if now >= least then return c end
	-- to the side it is on already, unless nothing there could be read
	local to = con(c, BLACK) > con(ground, BLACK) and MILK or BLACK
	if con(to, ground) < D.READ then to = to == MILK and BLACK or MILK end
	-- lighter: its own hue at full strength first, so gold stays gold, and only then toward milk
	local top = math.max(c[1], c[2], c[3], 0.01)
	local full = to == MILK and { c[1] / top, c[2] / top, c[3] / top }
	local function at(t)
		if not full then return mix(c, to, t, c[4]) end
		return t < 0.5 and mix(c, full, t * 2, c[4]) or mix(full, MILK, t * 2 - 1, c[4])
	end
	local lo, hi = 0, 1          -- no further than it has to go
	for _ = 1, 9 do
		local t = (lo + hi) / 2
		if con(at(t), ground) >= least then hi = t else lo = t end
	end
	return at(hi)
end
-- The worst spot of what the words lie on: paper where it is stained darkest, a dark card a little lighter than its
-- colour. Measured on the pictures themselves; test_readable.py measures them again. `faint`: the quiet words, which never stand in the step's glow.
local STAIN = { journal = h "c1b08e", nightbound = h "b6bcc0", warbound = h "b6a380", wildwood = h "bdb890", blossom = h "ccb5ae", parchment = h "c8b590" }
local function worst(c, key, paper, faint)
	if c.light or paper then return STAIN[key] or mix(c.bg, BLACK, 0.16) end
	local through = 1 - (c.base.bg[4] or 1)      -- (a see-through look has snow behind it on a bad day; leather and plate shine)
	return mix(c.bg, WHITE, math.max(math.min(through, 0.3) * 0.8, c.kind == "tex" and 0.2 or c.kind == "met" and 0.13 or faint and 0.05 or 0.1))
end
-- the letters after a sum of money, in the coins' own colours
local COIN = { g = { { 1, 0.82, 0.2 }, { 0.55, 0.38, 0.02 } }, s = { { 0.78, 0.8, 0.84 }, { 0.44, 0.41, 0.37 } }, c = { { 0.85, 0.55, 0.3 }, { 0.55, 0.3, 0.12 } } }
local function coins(c, ground, least)
	local o = {}
	for k, v in pairs(COIN) do o[k] = NR.hex(D.clear(v[c.light and 2 or 1], ground, least)) end
	return o
end
-- the words of a theme, by what they are for; `warm` and `accent` also colour marks, so their word inks are kept apart
local INKS = { "text", "soft", "title", "head", "good", "bad", "goalDone", "warn", "travel", "next" }
local function readable(c, key, paper, strong)
	local g = worst(c, key, paper)
	local least = (c.light or paper) and D.PALE or c.kind == "tex" and D.HIDE or D.DARK
	for _, k in ipairs(INKS) do if c[k] then c[k] = D.clear(c[k], g, least) end end
	local f = worst(c, key, paper, true)
	c.sub, c.dim = D.clear(c.sub, f, least), D.clear(c.dim, f, least)
	local w = {}
	for k, v in pairs(c.words) do w[k] = D.clear(v, g, least) end
	c.words = w
	c.coins = coins(c, g, least)
	if strong then c.sub, c.dim = mix(c.sub, c.text, 0.5), mix(c.dim, c.text, 0.45) end      -- "Darker text": the faint words go half-way to the main ink
	return c
end
-- On the picture at the card's head (Window.lua layScene shades it just enough for these): the place's name, the per cent,
-- "rested", the session's gold and the little buttons.
D.SKY, D.SKY_MARKS = { 0.27, 0.27, 0.27 }, 0.58          -- the lightest that shade leaves under them (a pale theme: a little darker than its paper)

-- The faces: Marcellus for names of places and the step to do, Embertrace Sans for everything else.
local FONTS = "Interface\\AddOns\\NakisEmber\\Fonts\\"
local M, A, B = FONTS .. "marcellus.ttf", FONTS .. "dusk.ttf", FONTS .. "dusk-b.ttf"
D.TYPE = {
	title = { M, 20 }, head = { M, 19 }, big = { M, 26 }, page = { M, 30 }, pane = { M, 23 }, clock = { A, 37 },
	body = { A, 15.5 }, small = { A, 14.5 }, tiny = { A, 13.5 }, note = { A, 14 }, line = { A, 14 }, tab = { A, 13.5 }, door = { A, 13.5 }, rail = { A, 15.5 },
	step = { M, 20 }, zone = { M, 19 }, status = { A, 14 },
	num = { A, 14.5 }, numSmall = { A, 13.5 }, numBig = { A, 20 }, yards = { A, 17.5 }, level = { A, 21 }, levelSet = { A, 21 }, bold = { B, 14.5 }, press = { B, 15 },
	world = { A, 14 }, worldBig = { A, 17.5 },      -- under the arrow: the card's own face, a little glass behind it
}

-- A bound theme's card is printed: its zone and its step in the old book face.
local PRINTED = setmetatable({ step = { FONTS .. "fell.ttf", 20.5 }, zone = { FONTS .. "fell-sc.ttf", 21 } }, { __index = D.TYPE })

-- How a theme's card is built: "tex" bound in leather with a paper step, "met" forged plate, "pln" plain.
function D.kind(base) return base.mat and (base.page and "tex" or base.forged and "met") or "pln" end

-- The rest of what a theme may be asked for, in terms of the parts above.
local function whole(c, base, kind)
	c.dusk, c.glass, c.base, c.kind, c.key, c.name, c.blurb = true, true, base, kind, base.key, base.name, base.blurb
	c.light = base.light or nil
	c.type = kind == "tex" and PRINTED or D.TYPE
	c.next, c.panel = c.soft, { c.accent[1], c.accent[2], c.accent[3], 0.1 }
	c.travel, c.warn, c.done, c.doing, c.rested, c.ember = c.words.who, c.warm, c.hand, c.accent, c.restFill, c.accent
	c.trough = { c.line[1], c.line[2], c.line[3], base.light and 0.2 or 0.14 }
	c.barText, c.button, c.buttonOn, c.buttonText, c.border = c.text, c.btn2, c.btn, c.btnInk, c.line
	c.edge = "none"
	-- the fine line round a plain theme's card: its own border, or its accent darkened
	c.rimInk = base.key ~= "obsidian" and (base.border or (base.edge == "box" and base.accent) or mix(base.accent, BLACK, base.key == "glass" and 0.55 or 0.4)) or nil
	return c
end

local EMBER = getmetatable(NR.skins.obsidian).__index       -- whatever is left out is Ember's, as on every theme
local MT = { __index = EMBER }
local seen = setmetatable({}, { __mode = "k" })
function D.skin(base)
	local v = seen[base]
	local strong = NR.opt("strongInk") and true or false
	-- a theme that shifts with the country is written into (Theme.lua NR.biome): made again when it was
	if v and v.accentOf == base.accent and v.strong == strong then return v end
	local s = NR.inked(base)
	local kind = D.kind(base)
	local c = base.key == "obsidian" and obsidian() or made(s)
	whole(c, base, kind)
	c.accentOf, c.strong = base.accent, strong
	c.fight = (c.light or kind == "tex") and D.FIGHT_PAPER or D.FIGHT
	readable(c, base.key, false, strong)
	local sky, up = D.SKY, D.UP
	if c.light then sky, up = mix(c.bg, BLACK, 0.16), D.PALE end
	local shade = (c.bg[1] + c.bg[2] + c.bg[3]) / 3      -- what is breathed over the picture: the card's own colour, never a light one under these light inks
	c.shade = (c.light or shade <= 0.2) and c.bg or { c.bg[1] * 0.1 / shade, c.bg[2] * 0.1 / shade, c.bg[3] * 0.1 / shade }      -- (as dark as our own looks are)
	c.sky = { name = D.clear(c.title, sky, up), soft = D.clear(c.soft, sky, up), rest = D.clear(c.restInk, sky, up), coins = coins(c, sky, up) }
	if kind == "tex" then
		local pg = whole(made(s, s.page), base, kind)
		pg.light, pg.paper = true, true
		readable(pg, base.key, true, strong)
		c.sheet = setmetatable(pg, MT)
	end
	seen[base] = setmetatable(c, MT)
	return c
end

-- The inks the card's step is written in: a bound theme's paper, else the theme itself.
function D.page() local s = NR.skin() return s.sheet or s end
