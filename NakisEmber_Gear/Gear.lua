-- Embertrace: is this item better for you? Every item's tooltip says by how much it beats
-- (or loses to) what you wear in that slot, by your spec's stat weights; a quest with
-- rewards to choose from marks the best pick. The weights live on the Gear page of the
-- road book: a slider and a typed box for every stat, per spec.
--
-- The default weights are what a point of each stat is worth next to the class's main stat.
-- The level 60 figures lean on the wowsims team's Forever simulator (MIT, credited in
-- THIRD_PARTY) with our own judgement where it has nothing or where tanks and healers
-- want something else; below 60 they are worked out from the game's own tables (see
-- "while levelling"). Tune them to taste on the Gear page.
-- U.CHECKED says when they were last gone over and for which game version.
--
-- This is NakisEmber_Gear, loaded by NakisEmber/Gear.lua the first time you look at a piece of gear, a
-- quest offers a choice, or the Gear page opens. A tooltip asks for one score, the stats of every item
-- are read once and kept, and what you wear is summed again only when it changes.

local NR = _G.EmbertraceGearHost
if not NR or not NR.gear then return end
local U = NR.gear

-- ---------------------------------------------------------------- the stats
-- Our names for the stats, in the order the Gear page lists them.
U.STATS = {
	{ "str", "Strength" }, { "agi", "Agility" }, { "sta", "Stamina" }, { "int", "Intellect" }, { "spi", "Spirit" },
	{ "ap", "Attack power" }, { "rap", "Ranged attack power" }, { "fap", "Attack power in form" },
	{ "sp", "Spell power" }, { "spd", "Spell damage" }, { "heal", "Healing" },
	{ "crit", "Crit (1%)" }, { "hit", "Hit (1%)" }, { "scrit", "Spell crit (1%)" }, { "shit", "Spell hit (1%)" },
	{ "exp", "Expertise" }, { "haste", "Haste" }, { "mp5", "Mana every 5 sec" },
	{ "def", "Defense" }, { "dodge", "Dodge (1%)" }, { "parry", "Parry (1%)" }, { "block", "Block (1%)" }, { "bv", "Block value" },
	{ "armor", "Armor" }, { "dps", "Weapon DPS" }, { "rdps", "Ranged weapon DPS" },
}
U.LABEL = {}
for _, s in ipairs(U.STATS) do U.LABEL[s[1]] = s[2] end

-- The game's stat keys (GetItemStats) to ours. A key this table lacks is kept by its own
-- name in U.unknown, so the self-test can show what this client calls it.
local KEYS = {
	ITEM_MOD_STRENGTH_SHORT = "str", ITEM_MOD_AGILITY_SHORT = "agi", ITEM_MOD_STAMINA_SHORT = "sta",
	ITEM_MOD_INTELLECT_SHORT = "int", ITEM_MOD_SPIRIT_SHORT = "spi",
	ITEM_MOD_ATTACK_POWER_SHORT = "ap", ITEM_MOD_RANGED_ATTACK_POWER_SHORT = "rap",
	-- (what this client calls a druid's "in Cat, Bear and Dire Bear forms only")
	ITEM_MOD_FERAL_ATTACK_POWER_SHORT = "fap", ITEM_MOD_MELEE_ATTACK_POWER_SHORT = "fap",
	ITEM_MOD_ARCANE_DAMAGE_DONE_SHORT = "spd:Arcane", ITEM_MOD_FIRE_DAMAGE_DONE_SHORT = "spd:Fire",
	ITEM_MOD_FROST_DAMAGE_DONE_SHORT = "spd:Frost", ITEM_MOD_HOLY_DAMAGE_DONE_SHORT = "spd:Holy",
	ITEM_MOD_NATURE_DAMAGE_DONE_SHORT = "spd:Nature", ITEM_MOD_SHADOW_DAMAGE_DONE_SHORT = "spd:Shadow",
	ITEM_MOD_SPELL_POWER_SHORT = "sp", ITEM_MOD_SPELL_DAMAGE_DONE_SHORT = "spd", ITEM_MOD_SPELL_HEALING_DONE_SHORT = "heal",
	ITEM_MOD_CRIT_RATING_SHORT = "crit", ITEM_MOD_CRIT_MELEE_RATING_SHORT = "crit", ITEM_MOD_CRIT_RANGED_RATING_SHORT = "rcrit",
	ITEM_MOD_CRIT_SPELL_RATING_SHORT = "scrit",
	ITEM_MOD_HIT_RATING_SHORT = "hit", ITEM_MOD_HIT_MELEE_RATING_SHORT = "hit", ITEM_MOD_HIT_RANGED_RATING_SHORT = "rhit",
	ITEM_MOD_HIT_SPELL_RATING_SHORT = "shit",
	ITEM_MOD_HASTE_RATING_SHORT = "haste", ITEM_MOD_HASTE_MELEE_RATING_SHORT = "haste", ITEM_MOD_HASTE_SPELL_RATING_SHORT = "haste",
	ITEM_MOD_EXPERTISE_RATING_SHORT = "exp",
	ITEM_MOD_MANA_REGENERATION_SHORT = "mp5", ITEM_MOD_POWER_REGEN0_SHORT = "mp5",
	ITEM_MOD_DEFENSE_SKILL_RATING_SHORT = "def", ITEM_MOD_DODGE_RATING_SHORT = "dodge", ITEM_MOD_PARRY_RATING_SHORT = "parry",
	ITEM_MOD_BLOCK_RATING_SHORT = "block", ITEM_MOD_BLOCK_VALUE_SHORT = "bv",
	RESISTANCE0_NAME = "armor", ITEM_MOD_DAMAGE_PER_SECOND_SHORT = "dps",
}
U.KEYS = KEYS
-- Known keys that are no part of "is it better": resistances and trade skills. The others
-- here do something real that no weight can price, so the item says so.
local QUIET = { "RESIST", "FISHING", "MINING", "HERBALISM", "SKINNING", "COOKING" }
local UNPRICED = { "_VS_", "PENETRATION", "HEALTH_REGEN", "PHYSICAL_DAMAGE", "SWORDS", "MACES", "AXES", "DAGGERS",
	"POLEARMS", "BOWS", "GUNS", "FIST", "_HEALTH_SHORT", "_MANA_SHORT" }
local function among(k, list) for _, p in ipairs(list) do if k:find(p) then return true end end end
-- Forever's gear carries these as points, not percents: this many points make 1%. Read
-- off real items in the game (14 crit = "by 1.0%", 10 hit = "by 1.0%", 9 hit =
-- "by 0.9%", 18 dodge = "by 1.5%"), the same at level 37 and 63. Expertise and haste go
-- by the published 10; parry and block had no item with a line to read yet: best guesses.
-- Our weights stay "per 1%", so the points are turned to percents as an item is read.
local PER = { crit = 14, scrit = 14, hit = 10, shit = 10, exp = 10, haste = 10, dodge = 12, parry = 15, block = 5, rhit = 10, rcrit = 14 }
U.PER = PER
-- Stats the game keeps out of its stat table ("Equip: ..." lines on the older items):
-- read from the tooltip's words, and only when the stat table didn't already have them.
local LINES = {
	{ "healing done by up to (%d+) and damage done by up to %d+", "heal" },
	{ "damage and healing done by magical spells and effects by up to (%d+)", "sp" },
	{ "healing done by spells and effects by up to (%d+)", "heal" },
	{ "damage done by (%a+) spells and effects by up to (%d+)", "school" },   -- one school only: see SCHOOLS
	{ "critical strike with spells by ([%d.]+)%%", "scrit" },
	{ "chance to hit with spells by ([%d.]+)%%", "shit" },
	{ "[Cc]ritical [Ss]trike with [Mm]elee and [Rr]anged attacks by ([%d.]+)%%", "crit" },
	{ "chance to hit with ranged weapons by ([%d.]+)%%", "rhit" },          -- a hunter's hit, nobody else's
	{ "critical strike by ([%d.]+)%%", "crit" },
	{ "chance to hit by ([%d.]+)%%", "hit" },
	{ "[Rr]estores (%d+) mana per 5 sec", "mp5" },
	{ "%+(%d+) [Rr]anged [Aa]ttack [Pp]ower", "rap" },
	{ "%+(%d+) [Aa]ttack [Pp]ower in Cat", "fap" },
	{ "%+(%d+) [Aa]ttack [Pp]ower", "ap" },
	{ "Increased Defense %+(%d+)", "def" },
	{ "[Dd]odge an attack by ([%d.]+)%%", "dodge" },
	{ "[Pp]arry an attack by ([%d.]+)%%", "parry" },
	{ "block attacks with a shield by ([%d.]+)%%", "block" },
	{ "block value of your shield by (%d+)", "bv" },
}
U.LINES = LINES
-- "Use:" lines simple enough to price: what you get, for how long, out of its cooldown.
local USES = {
	{ "[Aa]ttack [Pp]ower by (%d+)", "ap" },
	{ "damage and healing done by magical spells and effects by up to (%d+)", "sp" },
	{ "healing done by magical spells and effects by up to (%d+)", "heal" },
	{ "[Ss]trength by (%d+)", "str" }, { "[Aa]gility by (%d+)", "agi" }, { "[Ii]ntellect by (%d+)", "int" },
	{ "[Ss]pirit by (%d+)", "spi" }, { "[Ss]tamina by (%d+)", "sta" }, { "attack speed by (%d+)%%", "haste" },
}

-- ---------------------------------------------------------------- our default weights
-- Per class, the three talent trees in the game's order. `lead` is the tree we assume
-- before any talent points are spent (the usual levelling one). Every number is a point
-- of that stat against one point of the class's main stat; 1% crit or hit is one point.
local W = function(t) return t end
-- When every number below was last gone over, the game version it was for, and the
-- fingerprint tools/gear_check.py makes of them: change a number and that tool (and its
-- test) asks for a fresh look and a new stamp.
U.CHECKED = { on = "2026-12-26", build = 16001, mark = "cbe45b81bb" }
U.SPECS = {
	WARRIOR = { lead = 1,
		{ name = "Arms", w = W{ str = 1, agi = 0.8, sta = 0.1, ap = 0.45, crit = 15, hit = 22, exp = 8, haste = 6, armor = 0.005, dps = 7.5, rdps = 0.3 } },
		{ name = "Fury", w = W{ str = 1, agi = 0.75, sta = 0.1, ap = 0.45, crit = 13.5, hit = 12, exp = 11, haste = 9, armor = 0.005, dps = 6, rdps = 0.3 } },
		{ name = "Protection", w = W{ sta = 1, str = 0.55, agi = 0.6, ap = 0.25, crit = 5, hit = 7, exp = 9, haste = 2, def = 0.8, dodge = 10, parry = 10, block = 3, bv = 0.6, armor = 0.08, dps = 1.4, rdps = 0.2 } },
	},
	PALADIN = { lead = 3,
		{ name = "Holy", w = W{ heal = 1, sp = 1, int = 0.75, spi = 0.1, sta = 0.1, mp5 = 1.5, scrit = 8, haste = 3, armor = 0.002 } },
		{ name = "Protection", w = W{ sta = 1, str = 0.45, agi = 0.5, int = 0.3, sp = 0.55, spd = 0.55, crit = 6, hit = 8, exp = 9, haste = 3, def = 0.8, dodge = 10, parry = 10, block = 3, bv = 0.4, armor = 0.08, dps = 1.2 } },
		{ name = "Retribution", w = W{ str = 1, agi = 0.7, sta = 0.1, int = 0.4, ap = 0.42, sp = 0.65, spd = 0.65, crit = 14, hit = 20, exp = 14, haste = 7.5, armor = 0.005, dps = 6 } },
	},
	HUNTER = { lead = 1,
		-- haste on your gear speeds the pet up too; Survival plays without one at 60, so it stays lower there
		{ name = "Beast Mastery", w = W{ agi = 1, int = 0.45, sta = 0.1, spi = 0.05, ap = 0.4, rap = 0.4, crit = 12, hit = 13, haste = 8.5, mp5 = 0.6, rdps = 4.5, dps = 0.3, armor = 0.002 } },
		{ name = "Marksmanship", w = W{ agi = 1, int = 0.45, sta = 0.1, ap = 0.4, rap = 0.4, crit = 13, hit = 13, haste = 8.5, mp5 = 0.6, rdps = 5, dps = 0.3, armor = 0.002 } },
		{ name = "Survival", w = W{ agi = 1.1, str = 0.2, int = 0.45, sta = 0.15, ap = 0.4, rap = 0.4, crit = 13, hit = 15, exp = 4, haste = 7, mp5 = 0.6, rdps = 3.5, dps = 1.5, armor = 0.002 } },
	},
	ROGUE = { lead = 2,
		{ name = "Assassination", w = W{ agi = 1, str = 0.55, sta = 0.1, ap = 0.5, crit = 14, hit = 14, exp = 13, haste = 9.5, dps = 4.5, rdps = 0.3, armor = 0.002 } },
		{ name = "Combat", w = W{ agi = 1, str = 0.55, sta = 0.1, ap = 0.5, crit = 12, hit = 12.5, exp = 13, haste = 9, dps = 5.5, rdps = 0.3, armor = 0.002 } },
		{ name = "Subtlety", w = W{ agi = 1, str = 0.55, sta = 0.15, ap = 0.5, crit = 12, hit = 11, exp = 12.5, haste = 7.5, dps = 5.4, rdps = 0.3, armor = 0.002 } },
	},
	PRIEST = { lead = 3,
		{ name = "Discipline", w = W{ heal = 1, sp = 1, int = 0.5, spi = 0.3, sta = 0.1, mp5 = 1, scrit = 7, haste = 3, rdps = 0.5 } },
		{ name = "Holy", w = W{ heal = 1, sp = 1, int = 0.45, spi = 0.45, sta = 0.1, mp5 = 1, scrit = 6, haste = 4, rdps = 0.5 } },
		-- Forever's damage over time can crit, so a shadow priest's crit counts in full
		{ name = "Shadow", w = W{ spd = 1, sp = 1, int = 0.3, spi = 0.25, sta = 0.15, scrit = 12, shit = 12, mp5 = 0.4, rdps = 0.5 } },
	},
	SHAMAN = { lead = 2,
		{ name = "Elemental", w = W{ spd = 1, sp = 1, int = 0.3, sta = 0.1, scrit = 9, shit = 12, haste = 10, mp5 = 0.6, armor = 0.002 } },
		-- Forever's enhancement turns intellect into attack power and uses spell damage
		{ name = "Enhancement", w = W{ str = 1, agi = 0.7, sta = 0.1, int = 0.9, spi = 0.1, ap = 0.45, sp = 0.6, spd = 0.6, crit = 18, hit = 24, exp = 16, haste = 11, armor = 0.005, dps = 6.5 } },
		{ name = "Restoration", w = W{ heal = 1, sp = 1, int = 0.5, spi = 0.2, sta = 0.1, mp5 = 1.2, scrit = 7, haste = 4, armor = 0.002 } },
	},
	MAGE = { lead = 3,
		{ name = "Arcane", w = W{ spd = 1, sp = 1, int = 0.75, spi = 0.4, sta = 0.15, scrit = 10, shit = 17, haste = 8, mp5 = 0.6, rdps = 0.5 } },
		{ name = "Fire", w = W{ spd = 1, sp = 1, int = 0.55, spi = 0.2, sta = 0.15, scrit = 13, shit = 18, haste = 7, mp5 = 0.55, rdps = 0.5 } },
		{ name = "Frost", w = W{ spd = 1, sp = 1, int = 0.5, spi = 0.3, sta = 0.15, scrit = 10, shit = 15, haste = 10, mp5 = 0.8, rdps = 0.5 } },
	},
	WARLOCK = { lead = 1,
		{ name = "Affliction", w = W{ spd = 1, sp = 1, sta = 0.2, int = 0.35, spi = 0.1, scrit = 10, shit = 10, haste = 4, mp5 = 0.3, rdps = 0.5 } },
		{ name = "Demonology", w = W{ spd = 1, sp = 1, sta = 0.25, int = 0.3, spi = 0.1, scrit = 9, shit = 13, haste = 4, mp5 = 0.3, rdps = 0.5 } },
		{ name = "Destruction", w = W{ spd = 1, sp = 1, sta = 0.2, int = 0.3, spi = 0.05, scrit = 10, shit = 13, haste = 7, mp5 = 0.3, rdps = 0.5 } },
	},
	DRUID = { lead = 2, order = { 1, 2, 4, 3 },      -- on the Gear page the bear sits beside the cat
		{ name = "Balance", w = W{ spd = 1, sp = 1, int = 0.3, spi = 0.1, sta = 0.1, scrit = 10, shit = 12, haste = 10, mp5 = 0.2 } },
		-- Forever, not the 2004 game: a form's claws hit by the weapon's DPS, so it counts;
		-- agility gives a cat attack power and crit, and a bear dodge, crit and a little
		-- armor (bear form does not multiply that armor, only the armor printed on items).
		-- Feral is two jobs with one tree, so it has two sets: the cat here, the bear as a
		-- fourth set below. `pair` is the other one, and an item's tooltip says both.
		{ name = "Feral DPS", short = "DPS", pair = 4, w = W{ agi = 1, str = 0.9, sta = 0.15, int = 0.07, ap = 0.37, fap = 0.37, crit = 11, hit = 8.5, exp = 8, haste = 3, armor = 0.005, dps = 3.2 } },
		{ name = "Restoration", w = W{ heal = 1, sp = 1, int = 0.5, spi = 0.45, sta = 0.1, mp5 = 1.2, scrit = 6, haste = 4 } },
		-- the bear: staying alive first (bear form multiplies the armor on items, so armor
		-- is worth far more than to anyone else), then threat
		{ name = "Feral Tank", short = "Tank", pair = 2, w = W{ sta = 1, agi = 0.6, str = 0.4, ap = 0.2, fap = 0.2, crit = 5, hit = 7, exp = 8, def = 0.9, dodge = 8, armor = 0.18, dps = 2.6 } },
	},
}

-- The schools each spec casts, for "damage done by Fire spells" and the like.
local function set(...) local t = {} for _, k in ipairs({ ... }) do t[k] = true end return t end
local SCHOOLS = {
	MAGE = { set("Arcane", "Frost", "Fire"), set("Fire"), set("Frost") },
	WARLOCK = { set("Shadow"), set("Shadow", "Fire"), set("Shadow", "Fire") },
	PRIEST = { set("Holy"), set("Holy"), set("Shadow") },
	DRUID = { set("Nature", "Arcane"), set(), set("Nature") },
	SHAMAN = { set("Nature", "Fire", "Frost"), set("Nature", "Fire", "Frost"), set("Nature") },
	PALADIN = { set("Holy"), set("Holy"), set("Holy") },
}
U.SCHOOLS = SCHOOLS

-- ---------------------------------------------------------------- while levelling
-- (levelling numbers: gear_check.py fingerprints them with the picks)
-- 1% of anything is worth little while your whole hit is small: how much of its level 60
-- worth a percent stat has, at levels 1, 10, 20 ... 60.
U.CURVE = { 0.04, 0.06, 0.15, 0.25, 0.37, 0.6, 1 }
-- The game's own tables: agility for 1% crit, and intellect for 1% spell crit, same levels.
U.AGI_CRIT = {
	WARRIOR = { 4, 5.2, 7.8, 10.4, 13.2, 16.4, 20 }, PALADIN = { 4.7, 5.8, 8.1, 10.7, 13.5, 16.5, 19.8 },
	HUNTER = { 4.6, 6.8, 15.2, 24, 33, 42.7, 52.9 }, ROGUE = { 2.3, 3.5, 8.1, 13, 18, 23.4, 29 },
	SHAMAN = { 6.1, 7.3, 9.4, 11.5, 13.9, 16.7, 19.7 }, DRUID = { 4.9, 6.3, 8.8, 11.2, 13.9, 16.8, 20 },
}
U.INT_CRIT = {
	PALADIN = { 13.3, 16.7, 24, 31.9, 40.7, 50, 59.9 }, PRIEST = { 5.2, 7.9, 17.2, 26.9, 37.2, 48.1, 59.5 },
	SHAMAN = { 7.8, 10.4, 19.3, 28.2, 38.2, 48.1, 59.2 }, MAGE = { 5.2, 7.5, 16.9, 27.3, 36.2, 47.4, 59.5 },
	WARLOCK = { 6.7, 9.4, 18.5, 28.2, 38.2, 49, 60.6 }, DRUID = { 6.9, 10, 19, 28.4, 38.5, 48.8, 59.9 },
}
-- Stamina and spirit keep you out of the graveyard and off the drink while you level:
-- never under these up to level 30, easing to the level 60 pick after.
U.LOW_STA = { WARLOCK = 0.4, other = 0.3 }
U.LOW_SPI = { PRIEST = 0.5, MAGE = 0.35, WARLOCK = 0.25, DRUID = 0.2, SHAMAN = 0.2, PALADIN = 0.15 }
-- (end levelling numbers)

-- ---------------------------------------------------------------- who you are
local function class() return (UnitClass and select(2, UnitClass("player"))) or "WARRIOR" end
local function level() return UnitLevel and UnitLevel("player") or 1 end

-- The spec the weights are for: picked on the Gear page, else your talents, else the
-- usual levelling tree. Returns its index, its name, and where it came from.
local specCache
function U.spec()
	if specCache then return specCache[1], specCache[2], specCache[3] end
	local set = U.SPECS[class()] or U.SPECS.WARRIOR
	local picked = NakisRoadChar and tonumber(NakisRoadChar.gearSpec)
	local i, from = picked, "picked"
	if not (i and set[i]) then
		i, from = U.talentTree(), "talents"
		if not (i and set[i]) then i, from = set.lead or 1, "guess" end
	end
	-- a guess is not kept: the talents may simply not have reached us yet
	if from ~= "guess" then specCache = { i, set[i].name, from } end
	return i, set[i].name, from
end

-- The other job of a spec that has two (feral cat <-> feral bear), or nil.
function U.other(i)
	local set = U.SPECS[class()] or U.SPECS.WARRIOR
	local o = set[i or U.spec()] and set[i or U.spec()].pair
	return o and set[o] and o or nil
end

function U.setSpec(i)
	NakisRoadChar = NakisRoadChar or {}
	NakisRoadChar.gearSpec = i
	if NR.talent then NR.talent.forget() end      -- (before your first point, the card names a talent of the tree picked here)
	U.changed()
end

-- ---------------------------------------------------------------- the weights
local PERCENT = { crit = true, scrit = true, hit = true, shit = true, exp = true, haste = true, dodge = true, parry = true, block = true }
local function along(t, lvl)       -- a table of levels 1, 10, 20 ... 60, straight between them
	if lvl >= 60 then return t[7] end
	if lvl < 10 then return t[1] + (t[2] - t[1]) * math.max(0, lvl - 1) / 9 end
	local i = math.floor(lvl / 10) + 1
	return t[i] + (t[i + 1] - t[i]) * (lvl % 10) / 10
end

-- Our pick of one stat at a level. `w` is the spec's level 60 set.
local function atLevel(stat, w, cls, lvl)
	local v = w[stat] or 0
	if lvl >= 60 then return v end
	if PERCENT[stat] then return v * along(U.CURVE, lvl) end
	-- agility and intellect: their crit part is worked out again from the game's tables
	local per, crit = nil, nil
	if stat == "agi" then per, crit = U.AGI_CRIT[cls], w.crit
	elseif stat == "int" then per, crit = U.INT_CRIT[cls], w.scrit end
	if v > 0 and per and crit then
		local part = math.min(v, crit / per[7])
		return v - part + part * per[7] * along(U.CURVE, lvl) / along(per, lvl)
	end
	local low = (stat == "sta" and v > 0 and (U.LOW_STA[cls] or U.LOW_STA.other)) or (stat == "spi" and U.LOW_SPI[cls]) or 0
	if v >= low then return v end
	return lvl <= 30 and low or v + (low - v) * (60 - lvl) / 30
end

local defaults = {}
function U.default(stat, i, cls, lvl)
	cls, lvl = cls or class(), math.max(1, math.min(60, lvl or level()))
	i = i or U.spec()
	local set = U.SPECS[cls] or U.SPECS.WARRIOR
	if not set[i] then return 0 end
	local key = cls .. i .. ":" .. lvl
	local c = defaults[key]
	if not c then c = {} defaults[key] = c end
	local v = c[stat]
	if not v then
		v = math.floor(atLevel(stat, set[i].w, cls, lvl) * 1000 + 0.5) / 1000
		c[stat] = v
	end
	return v
end

local function savedFor(cls, i)
	NakisRoadSettings = NakisRoadSettings or {}
	local all = NakisRoadSettings.gearWeights or {}
	NakisRoadSettings.gearWeights = all
	local key = cls .. ":" .. i
	all[key] = all[key] or {}
	return all[key]
end

-- One weight: yours where you set one, ours (for your level) where you didn't.
function U.weight(stat, i, cls)
	cls = cls or class()
	i = i or U.spec()
	local all = NakisRoadSettings and NakisRoadSettings.gearWeights
	local mine = all and all[cls .. ":" .. i]
	if mine and mine[stat] ~= nil then return mine[stat] end
	return U.default(stat, i, cls)
end

function U.setWeight(stat, v, i)
	i = i or U.spec()
	v = tonumber(v)
	local mine = savedFor(class(), i)
	if not v or math.abs(v - U.default(stat, i)) < 1e-9 then mine[stat] = nil
	else mine[stat] = math.max(0, math.min(U.MAX_WEIGHT, v)) end
	U.changed()
end
U.MAX_WEIGHT = 999

function U.reset(i)
	i = i or U.spec()
	local all = NakisRoadSettings and NakisRoadSettings.gearWeights
	if all then all[class() .. ":" .. i] = nil end
	U.changed()
end

-- Weights you changed for this spec, counted.
function U.changedCount(i)
	local all = NakisRoadSettings and NakisRoadSettings.gearWeights
	local mine = all and all[class() .. ":" .. (i or U.spec())]
	local n = 0
	for _ in pairs(mine or {}) do n = n + 1 end
	return n
end

-- ---------------------------------------------------------------- an item's stats
local statCache, unknown = {}, {}
U.unknown = unknown
local RANGED = { INVTYPE_RANGED = true, INVTYPE_RANGEDRIGHT = true, INVTYPE_THROWN = true }

local function itemInfo(link)
	local _, _, _, _, req, _, _, _, loc, _, sell, cid, sub
	_, _, _, _, req, _, _, _, loc, _, sell, cid, sub = NR.itemInfo(link)
	if (not loc or loc == "" or not cid) and C_Item and C_Item.GetItemInfoInstant then
		local _, _, _, l2, _, c2, s2 = C_Item.GetItemInfoInstant(link)
		loc, cid, sub = loc ~= "" and loc or l2, cid or c2, sub or s2
	elseif (not loc or loc == "" or not cid) and GetItemInfoInstant then
		local _, _, _, l2, _, c2, s2 = GetItemInfoInstant(link)
		loc, cid, sub = loc ~= "" and loc or l2, cid or c2, sub or s2
	end
	return loc, tonumber(req) or 0, cid, sub, tonumber(sell) or 0
end
U.info = itemInfo

local EQUIP = ITEM_SPELL_TRIGGER_ONEQUIP or "Equip:"
local USE, PROC = ITEM_SPELL_TRIGGER_ONUSE or "Use:", ITEM_SPELL_TRIGGER_ONPROC or "Chance on hit:"
local CLASSES = (ITEM_CLASSES_ALLOWED or "Classes: %s"):gsub("%%s", "(.+)")
local function tooltipLines(link)
	local T = C_TooltipInfo
	if not (T and T.GetHyperlink) then return nil end
	local ok, data = pcall(T.GetHyperlink, link)
	if not (ok and data and data.lines) then return nil end
	local out, hidden = {}, false
	for _, l in ipairs(data.lines) do
		local t = l.leftText
		if NR.tips.isSecret(t) then hidden = true elseif t then out[#out + 1] = t end
	end
	return out, hidden
end
U.tooltipLines = tooltipLines

-- What a "Use:" is worth all the time: its bonus, for as much of its cooldown as it lasts.
local function useLine(text, s)
	if text:find("against") or text:find("your pet") then return false end
	local t = text:gsub("|4(%a+):%a+;", "%1")
	local lasts = tonumber(t:match("for (%d+) sec")) or tonumber(t:match("[Ll]asts (%d+) sec"))
	local cd = t:match("%(([^()]*)Cooldown%)")
	local every = cd and (tonumber(cd:match("(%d+) Min")) or 0) * 60 + (tonumber(cd:match("(%d+) Sec")) or 0) or 0
	if not lasts or every <= 0 then return false end
	for _, p in ipairs(USES) do
		local a = t:match(p[1])
		if a then s[p[2]] = (s[p[2]] or 0) + tonumber(a) * math.min(1, lasts / every) return true end
	end
	return false
end

-- One "Equip:" line: added when the stat table left it out. false: a thing no weight prices.
local function equipLine(text, s, told)
	-- "+20 Attack Power when fighting Undead" is no use most of the time: not counted
	if text:find("when fighting") or text:find(" against ") then return false end
	for _, p in ipairs(LINES) do
		local a, b = text:match(p[1])
		if a then
			local key = p[2] == "school" and "spd:" .. a or p[2]
			-- (one line for both spell damage and healing may sit in the table as the two)
			local had = told[key] or (key == "sp" and (told.spd or told.heal))
			if not had then s[key] = (s[key] or 0) + tonumber(p[2] == "school" and b or a) end
			return true
		end
	end
	return false
end

-- The stats an item shows as plain numbers; every other one has an "Equip:" line of its own.
local PLAIN = set("str", "agi", "sta", "int", "spi", "armor", "dps", "rdps", "bv")
-- Our stats of an item, read once and kept: { str = 7, sta = 5, ... }, or nil when the
-- game hasn't sent the item yet. Beside the stats: s.extra (it does something we can't
-- price), s.classes (the only classes that may wear it, as the game writes them), s.blind (the game
-- isn't in English and one of its lines says something the stat table doesn't: what it is worth, we can't tell).
function U.stats(link)
	if not link then return nil end
	local c = statCache[link]
	if c then return c end
	local get = (C_Item and C_Item.GetItemStats) or GetItemStats
	if not get then return nil end
	local ok, raw = pcall(get, link)
	if not ok or type(raw) ~= "table" then return nil end
	local loc = itemInfo(link)
	-- not here yet (the game sends an item's details a moment after it is first seen): ask again next time
	if not loc or not NR.itemInfo(link) then return nil end
	local s, extra, classes, lines = {}, false, nil, 0      -- lines: how many "Equip:" lines the stat table answers for
	for k, v in pairs(raw) do
		if NR.tips.read(v) == nil then return nil end      -- the game hides it for now: no guess on half its stats
		local ours = KEYS[k]
		if ours then s[ours] = (s[ours] or 0) + (tonumber(v) or 0)
		elseif type(v) == "number" and not k:find("^EMPTY_SOCKET") and not among(k, QUIET) then
			if among(k, UNPRICED) then extra = true else unknown[k] = true end
			lines = lines + 1
		end
	end
	for k, per in pairs(PER) do if s[k] then s[k] = s[k] / per end end
	if RANGED[loc] and s.dps then s.rdps, s.dps = s.dps, nil end
	local told = {}
	for k in pairs(s) do
		told[k] = true
		-- (one line can fill two of ours: then it counts once)
		if not PLAIN[k] and not (k == "spd" and s.sp or k == "heal" and (s.sp or s.spd) or k == "scrit" and s.crit or k == "shit" and s.hit) then lines = lines + 1 end
	end
	local texts, hidden = tooltipLines(link)
	if hidden then return nil end      -- (a line kept from us may hold a stat: the same, no guess, and read again next time)
	-- its words still on their way: use what there is now, and read it again next time
	local waiting = C_TooltipInfo and C_TooltipInfo.GetHyperlink and (not texts or (RETRIEVING_ITEM_INFO and texts[1] == RETRIEVING_ITEM_INFO))
	local unread, blind = 0, false
	for _, text in ipairs(texts or {}) do
		if text:sub(1, #EQUIP) == EQUIP then
			if not NR.english then unread = unread + 1 elseif not equipLine(text, s, told) then extra = true end
		elseif text:sub(1, #USE) == USE then
			if not NR.english then blind = true elseif not useLine(text, s) then extra = true end
		elseif text:sub(1, #PROC) == PROC then extra = true
		else classes = classes or text:match(CLASSES) end
	end
	if unread > lines then blind = true end
	-- hit and crit with ranged weapons only: a hunter's own, and no use to anyone else
	for k, v in pairs({ hit = s.rhit or false, crit = s.rcrit or false }) do
		if v then
			s["r" .. k] = nil
			if class() == "HUNTER" then s[k] = (s[k] or 0) + v end
		end
	end
	-- the stats alone go in the table (it is summed); what else we learned sits behind it
	setmetatable(s, { __index = { extra = extra, classes = classes, blind = blind } })
	if not waiting then statCache[link] = s end
	return s
end

-- (both ways: a melee spec reads spell crit and hit as its own too)
local SHARED = { crit = "scrit", hit = "shit", scrit = "crit", shit = "hit" }
-- Damage for one school counts as spell damage, for the schools your spec casts. A spell is of one school
-- only, so an item with two of them gives a cast the better one, never both added up.
function U.schoolDamage(s, i)
	local want, best = (SCHOOLS[class()] or {})[i or U.spec()], 0
	for school in pairs(want or {}) do best = math.max(best, s["spd:" .. school] or 0) end
	return best
end
U.OFF_HAND = 0.3      -- what a weapon's damage is worth in your off hand (it swings for half)
local function worth(s, i, off)
	local sum = U.schoolDamage(s, i) * U.weight("spd", i)
	for k, v in pairs(s) do
		if not k:find("^spd:") then
			local w = U.weight(k, i)
			-- Forever has one crit and one hit for swings and spells alike: a caster
			-- reads plain crit and hit as the spell kind, and a fighter the spell kind as its own
			if w == 0 and SHARED[k] then w = U.weight(SHARED[k], i) end
			if off and k == "dps" then w = w * U.OFF_HAND end
			sum = sum + v * w
		end
	end
	return sum
end
function U.score(link, i, off)
	local s = U.stats(link)
	return s and worth(s, i or U.spec(), off) or nil
end

-- ---------------------------------------------------------------- set bonuses
-- What a set gives at how many pieces (Sets.lua, the client's own tables): a list of { n, s (its stats),
-- other (it does something no weight prices) }. The game says which set an item belongs to.
local setCache = {}
local function bonuses(set)
	local c = setCache[set]
	if c then return c end
	c = {}
	for n, what in (((U.SETS or ""):match("\n" .. set .. "|([^\n]*)") or "") .. ";"):gmatch("(%d+):([^;]*);") do
		local b = { n = tonumber(n), s = {}, other = what:find("?", 1, true) and true or false }
		for k, v in what:gmatch("([%a%d:]+)=([%d.]+)") do b.s[k] = tonumber(v) end
		c[#c + 1] = b
	end
	setCache[set] = c
	return c
end
local function setOf(link)
	local set = link and NR.tips.read((select(16, NR.itemInfo(link))))
	return type(set) == "number" and set > 0 and set or nil
end
U.setOf = setOf
-- How many different pieces of each set you wear: { [set] = pieces }.
-- Read once and kept until what you wear changes: the Gear page weighs many items in a row.
local piecesCache
-- While an item is weighed for your second spec, `wearing` is the best you own for that one: { [slot] = link }.
local wearing
local function worn(slot)
	if wearing then return wearing[slot] end
	return GetInventoryItemLink and GetInventoryItemLink("player", slot) or nil
end
local function piecesWorn()
	local kept = wearing and wearing.pieces or not wearing and piecesCache
	if kept then return kept end
	local n, had, missing = {}, {}, false
	for slot = 1, 18 do
		local l = worn(slot)
		if l and not NR.itemInfo(l) then missing = true end      -- not sent yet: count again next time
		local set, id = setOf(l), l and l:match("item:(%d+)") or l
		if set and not had[id] then had[id] = true n[set] = (n[set] or 0) + 1 end
	end
	if wearing then wearing.pieces = n elseif not missing then piecesCache = n end
	return n
end
-- Going from the pieces you wear to those with `lost` off and `link` on: what the bonuses you gain and lose are
-- worth, and the biggest one each way that has no price (its number of pieces).
local function setChange(i, link, lost, mate)
	local have, delta = piecesWorn(), {}
	local function count(l, by) local set = setOf(l) if set then delta[set] = (delta[set] or 0) + by end end
	count(link, 1)
	if mate then count(mate, 1) end
	for _, l in pairs(lost) do count(l, -1) end
	local gain, loss, gives, ends = 0, 0, nil, nil
	for set, by in pairs(delta) do
		local was = have[set] or 0
		local now = was + by
		for _, b in ipairs(bonuses(set)) do
			if was >= b.n and now < b.n then
				loss = loss + worth(b.s, i)
				if b.other then ends = math.max(ends or 0, b.n) end
			elseif now >= b.n and was < b.n then
				gain = gain + worth(b.s, i)
				if b.other then gives = math.max(gives or 0, b.n) end
			end
		end
	end
	return gain, loss, gives, ends
end
-- A bonus with no price is taken to be worth at most this much of all you wear: a gain past it is an upgrade
-- all the same, a smaller one leaves the choice to you.
U.SET_WORTH = 0.05

-- ---------------------------------------------------------------- can you use it
-- Weapon kinds (the game's weapon subclass numbers) each class can learn.
local WEAPONS = {
	WARRIOR = { 0, 1, 2, 3, 4, 5, 6, 7, 8, 10, 13, 15, 16, 18 },
	PALADIN = { 0, 1, 4, 5, 6, 7, 8 },
	HUNTER = { 0, 1, 2, 3, 6, 7, 8, 10, 13, 15, 16, 18 },
	ROGUE = { 0, 2, 3, 4, 7, 13, 15, 16, 18 },
	PRIEST = { 4, 10, 15, 19 },
	SHAMAN = { 0, 4, 10, 13, 15 },
	MAGE = { 7, 10, 15, 19 },
	WARLOCK = { 7, 10, 15, 19 },
	DRUID = { 4, 5, 6, 10, 13, 15 },
}
local CAN = {}
for cls, list in pairs(WEAPONS) do
	CAN[cls] = {}
	for _, n in ipairs(list) do CAN[cls][n] = true end
end
-- The heaviest armour each class wears (1 cloth, 2 leather, 3 mail, 4 plate), and the
-- level it moves up a kind.
local ARMOR = { WARRIOR = { 3, 4 }, PALADIN = { 3, 4 }, HUNTER = { 2, 3 }, SHAMAN = { 2, 3 }, ROGUE = { 2 }, DRUID = { 2 }, PRIEST = { 1 }, MAGE = { 1 }, WARLOCK = { 1 } }
local SHIELD = { WARRIOR = true, PALADIN = true, SHAMAN = true }
local RELIC = { PALADIN = 7, DRUID = 8, SHAMAN = 9 }    -- libram, idol, totem
local TWO_HANDS = { WARRIOR = 20, ROGUE = 10, HUNTER = 20 }   -- dual wield, from this level
-- A shaman swings a two-handed axe or mace only once taught: the game is asked (the skill spells).
local TAUGHT = { SHAMAN = { [1] = 197, [5] = 199 } }

function U.canUse(link, cls, lvl)
	local mine = not cls or cls == class()
	cls, lvl = cls or class(), lvl or level()
	local loc, _, cid, sub = itemInfo(link)
	if not U.fits(loc, cid, sub, cls, lvl) then return false end
	-- "Classes: Druid" on the item itself
	local s = mine and UnitClass and U.stats(link)
	local only = s and s.classes
	if only and not only:find((UnitClass("player")) or "", 1, true) then
		-- (the game names a woman's class her way in some languages, and an item may name it the other)
		local men, women = LOCALIZED_CLASS_NAMES_MALE, LOCALIZED_CLASS_NAMES_FEMALE
		men, women = men and men[cls], women and women[cls]
		if not (men and only:find(men, 1, true) or women and only:find(women, 1, true)) then return false end
	end
	return true
end
-- The same from its kind alone (slot, class, subclass), which the game knows without being asked for the item.
function U.fits(loc, cid, sub, cls, lvl)
	cls, lvl = cls or class(), lvl or level()
	if cid == 2 and sub and CAN[cls] and not CAN[cls][sub] and sub ~= 14 and sub ~= 20 then
		local spell = TAUGHT[cls] and TAUGHT[cls][sub]
		if not NR.knows(spell) then return false end
	end
	if cid == 2 and sub == 6 and cls == "DRUID" and lvl < 20 then return false end
	-- an off-hand-only weapon needs dual wield
	if loc == "INVTYPE_WEAPONOFFHAND" and not (TWO_HANDS[cls] and lvl >= TWO_HANDS[cls]) then return false end
	if cid == 4 and sub then
		if sub >= 1 and sub <= 4 and loc ~= "INVTYPE_CLOAK" then
			local a = ARMOR[cls] or { 4 }
			local top = (a[2] and lvl >= 40) and a[2] or a[1]
			if sub > top then return false end
		elseif sub == 6 and not SHIELD[cls] then return false
		elseif sub >= 7 and sub <= 9 and RELIC[cls] ~= sub then return false end
	end
	return true
end

-- ---------------------------------------------------------------- against what you wear
local SLOTS = {
	INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 },
	INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 }, INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 },
	INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = { 15 },
	INVTYPE_WEAPON = { 16, 17 }, INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 },
	INVTYPE_WEAPONOFFHAND = { 17 }, INVTYPE_SHIELD = { 17 }, INVTYPE_HOLDABLE = { 17 },
	INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 }, INVTYPE_RELIC = { 18 },
}
U.SLOTS = SLOTS
U.SLOT_NAME = { "head", "neck", "shoulders", nil, "chest", "waist", "legs", "feet", "wrists", "hands",
	"ring", "ring", "trinket", "trinket", "back", "main hand", "off hand", "ranged" }

-- Is the off hand holding a weapon (not a shield or a held item)? Empty counts as a weapon
-- hand for those who dual wield.
local function offIsWeapon()
	local oh = worn(17)
	if not oh then return true end
	local l = itemInfo(oh)
	return l == "INVTYPE_WEAPON" or l == "INVTYPE_WEAPONOFFHAND"
end
local function wornIs2H()
	local mh = worn(16)
	return mh and itemInfo(mh) == "INVTYPE_2HWEAPON"
end

local totalCache, stage, outfits, offCache
local function isOneHand(loc) return loc == "INVTYPE_WEAPON" or loc == "INVTYPE_WEAPONOFFHAND" end
local function isWeapon(link) return link and isOneHand((itemInfo(link))) or false end
-- Everything you wear, by your weights.
function U.total(i)
	i = i or U.spec()
	if wearing then if wearing.total then return wearing.total end
	elseif totalCache and totalCache[i] then return totalCache[i] end
	local t, missing = 0, false
	for slot = 1, 18 do
		local l = worn(slot)
		if l then
			local sc = U.score(l, i, slot == 17 and isWeapon(l))
			if sc then t = t + sc else missing = true end
		end
	end
	for set, n in pairs(piecesWorn()) do
		for _, b in ipairs(bonuses(set)) do if n >= b.n then t = t + worth(b.s, i) end end
	end
	if wearing then wearing.total = not missing and t or nil
	elseif not missing then totalCache = totalCache or {} totalCache[i] = t end      -- a piece not sent yet: sum again next time
	return t, missing
end

local function nameOf(link) return (link and link:match("%[(.-)%]")) or (link and NR.itemInfo(link)) or "it" end

-- Hit past the most that can ever miss is worth little (a dual wielder's plain swings miss
-- more, so theirs is worth a little longer). Takes it off the new item's and the old's score.
U.HIT_CAP = { melee = { 5, 8 }, spell = { 4, 17 } }      -- while levelling, at 60
local hitSeen = {}      -- the last hit the game told us, by kind: in a fight it hides the number
local function overCap(r, i, cls, new, olds, dual)
	local spell = U.weight("shit", i) > 0
	local w = U.weight(spell and "shit" or "hit", i)
	if w <= 0 then return end
	local function hit(l) local s = l and U.stats(l) return s and (s.hit or 0) + (s.shit or 0) or 0 end
	local mine, out = hit(new), 0
	for _, l in pairs(olds) do out = out + hit(l) end
	if mine <= 0 and out <= 0 then return end
	local have = 0
	for slot = 1, 18 do have = have + hit(worn(slot)) end
	local ask = spell and GetSpellHitModifier or not spell and GetHitModifier
	if ask and not wearing then
		local ok, v = pcall(ask)
		v = ok and NR.tips.read(v)
		if type(v) == "number" then hitSeen[ask] = v end
		have = math.max(have, hitSeen[ask] or 0)
	end
	local room = math.max(0, U.HIT_CAP[spell and "spell" or "melee"][level() >= 60 and 2 or 1] - math.max(0, have - out))
	local lost = 1 - (dual and not spell and 0.5 or 0.2)
	local function spare(x) return math.max(0, x - room) * lost * w end
	r.new, r.old = r.new - spare(mine), r.old - spare(out)
end

-- The best you own to go in the other hand beside a one-hander or an off hand: its link, and what the two are worth
-- together. (A staff beats either half alone; only the two together can beat the staff.)
local outfit
local function mateFor(link, loc, i, dual)
	local set = outfit(i)
	if not set or set.blind then return nil end
	local key, best, sum = U.itemKey(link), nil, nil
	local function try(list, own, off)          -- own: what the item itself is worth in its hand; off: the mate goes in the off hand
		local mine = false
		for _, p in ipairs(own and list or {}) do
			if not mine and U.itemKey(p.link) == key then mine = true          -- (the item itself, in your bags)
			elseif not off or p.loc ~= "INVTYPE_WEAPONMAINHAND" then
				local s = off and isOneHand(p.loc) and U.score(p.link, i, true) or p.score
				if s and (not sum or own + s > sum) then best, sum = p.link, own + s end
			end
		end
	end
	local held = loc == "INVTYPE_SHIELD" or loc == "INVTYPE_HOLDABLE"
	if held or loc == "INVTYPE_WEAPONOFFHAND" then try(set.mains, U.score(link, i, not held))
	else
		try(set.offs, U.score(link, i), true)
		if dual then
			try(set.mains, U.score(link, i), true)
			if loc == "INVTYPE_WEAPON" then try(set.mains, U.score(link, i, true)) end
		end
	end
	return best, sum
end

-- How an item compares with what you wear: { new, old, delta, pct, overall, vs, slot, was (the piece you
-- lose, when it is not the one in that slot), empty, later, extra, ends / gives (a set bonus with no price
-- you would lose or gain, by its number of pieces), pair (the name of what you own for the other hand, when the
-- two together beat your two-hander), torn (better by its stats, but not by enough to say it
-- makes up for the bonus it ends) }
-- or nil when it is nothing to compare (nil, "wait": the game hasn't sent something yet; nil, "blind": one of them has
-- a line we can't read in the game's language).
-- `i` is the spec to judge by (yours when left out).
function U.compare(link, i)
	if not link then return nil end
	i = i or U.spec()
	local loc, req = itemInfo(link)
	local slots = loc and SLOTS[loc]
	if not slots then
		if loc == nil or not NR.itemInfo(link) then return nil, "wait" end
		return nil
	end
	if not U.canUse(link) then return { cannot = true } end
	if wearing then
		local key = U.itemKey(link)
		for slot = 1, 18 do if wearing[slot] and U.itemKey(wearing[slot]) == key then return { mine = true } end end
	elseif U.wears(link) then return nil end      -- what you wear says nothing
	local stats = U.stats(link)
	if not stats then return nil, "wait" end
	if stats.blind then return nil, "blind" end
	local cls = class()
	local dual = TWO_HANDS[cls] and level() >= TWO_HANDS[cls] and true or false
	local r = { later = req > level() and req or nil, extra = stats.extra }
	-- what you wear, scored; a piece the game hasn't sent yet stops the whole comparison
	local gap, blind = false, false
	local function ws(l, off)
		if not l then return 0 end
		local sc = U.score(l, i, off)
		if not sc then gap = true return 0 end
		if U.stats(l).blind then blind = true end
		return sc
	end
	local olds
	local function against(slot, new, old, lost, vs, empty)
		r.slot, r.new, r.old, r.vs, r.empty, olds = slot, new, old, vs, empty, lost
	end
	local mh, oh = worn(16), worn(17)
	if loc == "INVTYPE_2HWEAPON" then
		-- a two-hander takes both hands: against the pair you hold
		local vs = mh and nameOf(mh)
		if mh and oh then vs = vs .. " and " .. nameOf(oh) end
		against(16, ws(link), ws(mh) + ws(oh, isWeapon(oh)), { mh, oh }, vs, not (mh or oh))
	elseif loc == "INVTYPE_WEAPON" and dual and not wornIs2H() and (not oh or isWeapon(oh)) then
		-- either hand: the off hand, the main hand, or the main hand with yours moved over
		if not mh then against(16, ws(link), 0, {}, nil, true)
		else
			against(17, ws(link, true), ws(oh, true), { oh }, oh and nameOf(oh), not oh)
			local function better(new, old, slot, lost, vs)
				if new - old > r.new - r.old then against(slot, new, old, lost, vs, false) end
			end
			better(ws(link), ws(mh), 16, { mh }, nameOf(mh))
			if oh and itemInfo(mh) == "INVTYPE_WEAPON" then
				better(ws(link) + ws(mh, true), ws(mh) + ws(oh, true), 16, { oh }, nameOf(oh))
				if r.slot == 16 and olds[1] == oh then r.was = oh end      -- the piece you lose is not the one in that slot
			end
		end
	elseif loc == "INVTYPE_WEAPON" then
		-- one hand free for it: no dual wield yet, a shield or held item in the off hand, or a two-hander
		against(16, ws(link), ws(mh), { mh }, mh and nameOf(mh), not mh)
	elseif slots[2] then
		-- two slots it fits: an empty one first, else the weaker of the two
		local a, b = worn(slots[1]), worn(slots[2])
		if not a or not b then against((not a) and slots[1] or slots[2], ws(link), 0, {}, nil, true)
		else
			local sa, sb = ws(a), ws(b)
			-- (the weaker one as far as your sets go too)
			local function kept(l)
				local _, loss, _, ends = setChange(i, nil, { l })
				return loss + (ends and U.SET_WORTH * U.total(i) or 0)
			end
			if sa + kept(a) <= sb + kept(b) then against(slots[1], ws(link), sa, { a }, nameOf(a)) else against(slots[2], ws(link), sb, { b }, nameOf(b)) end
		end
	else
		local slot = slots[1]
		-- an off hand while you hold a two-hander: the two-hander has to go
		if slot == 17 and wornIs2H() then slot = 16 end
		local w = worn(slot)
		against(slot, ws(link, loc == "INVTYPE_WEAPONOFFHAND"), ws(w, slot == 17 and isWeapon(w)), { w }, w and nameOf(w), not w)
	end
	if gap then return nil, "wait" end
	if blind then return nil, "blind" end
	local mate
	if r.slot == 16 and loc ~= "INVTYPE_2HWEAPON" and wornIs2H() then
		local with, sum = mateFor(link, loc, i, dual)
		if with and sum > r.old * (1 + U.SAME / 100) and sum > r.new then mate, r.new, r.pair = with, sum, nameOf(with) end
	end
	-- a weapon in each hand once you wear it: more of your swings miss (a hunter's hit is for the bow)
	local both = cls ~= "HUNTER" and loc ~= "INVTYPE_2HWEAPON" and loc ~= "INVTYPE_SHIELD" and loc ~= "INVTYPE_HOLDABLE"
		and (isWeapon(oh) or r.slot == 17)
	overCap(r, i, cls, link, olds, both)
	local gain, loss
	gain, loss, r.gives, r.ends = setChange(i, link, olds, mate)
	r.new, r.old = r.new + gain, r.old + loss
	r.delta = r.new - r.old
	-- Plain gear (a grey robe, a white staff) has nothing your weights count, so both sides
	-- score nothing. Early on that is all you wear: compare the armour, or the weapon's damage.
	if r.old < U.FLOOR and math.abs(r.delta) < 1e-6 then
		local key = U.plainKey(loc)
		local nv = U.plain(link, key)
		local ov = 0
		for _, l in pairs(olds) do ov = ov + U.plain(l, key) end
		if nv > 0 or ov > 0 then
			r.plain = key == "armor" and "armour" or "weapon damage"
			r.delta = (nv - ov) * 0.001        -- a real stat upgrade always ranks above a plain one
			if ov > 0 then r.pct = (nv - ov) / ov * 100 end
			return r
		end
	end
	-- against next to nothing (a plain white helm) a percentage only shouts: the overall figure says it
	if r.old >= U.FLOOR then r.pct = r.delta / r.old * 100 end
	local total, missing = U.total(i)
	if not NR.english then
		for slot = 1, 18 do local s = U.stats(worn(slot)) if s and s.blind then missing = true end end      -- (a share of a sum with a hole in it)
	end
	if total > 0 and not missing then r.overall = r.delta / total * 100 end
	r.torn = r.ends and r.delta > 0 and r.delta < U.SET_WORTH * total or nil
	return r
end

local WEAPON_LOC = { INVTYPE_WEAPON = true, INVTYPE_2HWEAPON = true, INVTYPE_WEAPONMAINHAND = true,
	INVTYPE_WEAPONOFFHAND = true, INVTYPE_RANGED = true, INVTYPE_RANGEDRIGHT = true, INVTYPE_THROWN = true }
function U.plainKey(loc) return WEAPON_LOC[loc] and "dps" or "armor" end
-- An item's armour, or its weapon damage per second (melee or ranged), by its stats.
function U.plain(link, key)
	local s = link and U.stats(link)
	if not s then return 0 end
	if key == "dps" then return (s.dps or 0) + (s.rdps or 0) end
	return s.armor or 0
end

U.SAME = 0.5    -- within half a percent either way: about the same
U.FLOOR = 1     -- what you wear scores under this: no percentage against it

local function pc(v)
	v = math.abs(v)
	return (v < 1 and "%.1f%%" or "%.0f%%"):format(v)
end

-- The tooltip line, and its ink ("good", "quiet" or "bad").
function U.line(c, i)
	if not c or c.cannot or c.mine then return nil end
	local _, spec = U.spec()
	if i then spec = ((U.SPECS[class()] or U.SPECS.WARRIOR)[i] or {}).name or spec end
	spec = (" (%s)"):format(spec)
	local at = c.later and (", at level %d"):format(c.later) or ""
	local all = c.overall and c.overall > 0 and (", +%s overall"):format(pc(c.overall)) or ""
	local vs = c.vs or "yours"
	local up = "Upgrade"
	if c.pair then all, up = "", ("Upgrade with your %s"):format(c.pair) end
	if c.plain then
		-- plain gear: the number is its armour or damage, said so, whatever your spec
		if c.empty then return ("Fills your empty %s slot%s"):format(U.SLOT_NAME[c.slot] or "", at), "good" end
		if not c.pct then return ("More %s than %s%s"):format(c.plain, vs, at), "good" end
		if math.abs(c.pct) < U.SAME then return ("About the same %s as %s"):format(c.plain, vs), "quiet" end
		if c.pct > 0 then return ("+%s %s over %s%s"):format(pc(c.pct), c.plain, vs, at), "good" end
		return ("%s less %s than %s"):format(pc(c.pct), c.plain, vs), "bad"
	end
	if c.empty then
		if c.new <= 0 then return nil end
		return ("Fills your empty %s slot%s%s"):format(U.SLOT_NAME[c.slot] or "", at, spec), "good"
	end
	if not c.pct then
		if c.delta <= 0 then return nil end
		return ("%s: better than %s%s%s%s"):format(up, c.vs or "what you wear", all, at, spec), "good"
	end
	-- a set bonus no weight can price is at stake: said, and the choice is yours
	if c.torn then return ("%s better than %s, but ends a set bonus%s"):format(pc(c.pct), vs, spec), "quiet" end
	if c.ends and c.pct > 0 then all, spec = "", ", but ends a set bonus" .. spec end
	if c.gives and not c.ends and c.pct < U.SAME then
		if c.pct > -U.SAME then return ("About the same as %s, and gives a set bonus%s"):format(vs, spec), "quiet" end
		return ("%s worse than %s, but gives a set bonus%s"):format(pc(c.pct), vs, spec), "quiet"
	end
	if math.abs(c.pct) < U.SAME then return ("About the same as %s%s"):format(vs, spec), "quiet" end
	if c.pct >= 100 then return ("%s: more than twice as good as %s%s%s%s"):format(up, vs, all, at, spec), "good" end
	if c.pct > 0 then return ("%s: +%s over %s%s%s%s"):format(up, pc(c.pct), vs, all, at, spec), "good" end
	if c.pct <= -90 then return ("Much worse than %s%s"):format(vs, spec), "bad" end
	return ("%s worse than %s%s"):format(pc(c.pct), vs, spec), "bad"
end

local COLOR = { good = { 0.35, 0.9, 0.4 }, quiet = { 0.7, 0.7, 0.7 }, bad = { 0.95, 0.45, 0.35 } }
U.COLOR = COLOR

function U.changed()
	totalCache, specCache, stage, piecesCache, outfits, offCache = nil, nil, nil, nil, nil, nil
	if NR.book and NR.book.redraw then NR.book.redraw() end
end

-- ---------------------------------------------------------------- your second spec (dual spec)
-- The other spec you can switch to, by its talents: its number in U.SPECS, or nil. When you picked that one on the
-- Gear page yourself, the one you play is the other. Seen once, it is kept (NakisRoadChar.trees): a client that only
-- tells of the set you play still knows both after you switched.
function U.offSpec()
	if offCache ~= nil then return offCache or nil end
	local i, group, count = U.spec(), U.talentGroup()
	local now, off, told = U.talentTree(), nil, nil
	if group and NakisRoadChar and (count or 2) > 1 then
		local seen = NakisRoadChar.trees or {}
		NakisRoadChar.trees = seen
		seen[group] = now or seen[group]
		if count then off, told = U.talentTree(3 - group) end
		if told then seen[3 - group] = off else off = seen[3 - group] end
		local function same(t) return t == i or t == U.other(i) end
		if off and same(off) then off = now end
		if off and same(off) then off = nil end
	end
	if now then offCache = off or false end
	return off
end

-- The best you own for a spec, piece by piece: worn, in your bags, or in the bank as you last saw it. What you wear now
-- is dressed for the spec you play, so the other one is measured against this. nil while the game still sends some of it.
function outfit(i)
	if outfits and outfits[i] then return outfits[i] end
	local by, seen, waiting, unread = {}, {}, false, false
	local function look(link)
		local key = U.itemKey(link)
		local n = (seen[key] or 0) + 1
		seen[key] = n
		if n > 2 then return end
		if not NR.itemInfo(link) then waiting = true return end
		local loc, req = itemInfo(link)
		if not (loc and SLOTS[loc]) or n > 1 and not SLOTS[loc][2] or req > level() or not U.canUse(link) then return end
		local score = U.score(link, i)
		if not score then waiting = true return end
		if U.stats(link).blind then unread = true end
		local at = loc == "INVTYPE_2HWEAPON" and "two" or SLOTS[loc][1]
		by[at] = by[at] or {}
		table.insert(by[at], { link = link, loc = loc, score = score })
	end
	for slot = 1, 18 do local l = slot ~= 4 and worn(slot) if l then look(l) end end
	U.eachOwned(look)
	if waiting then return nil end
	for _, list in pairs(by) do table.sort(list, function(a, b) if a.score ~= b.score then return a.score > b.score end return a.link < b.link end) end
	local function top(at, n) return by[at] and by[at][n or 1] end
	local out = { mains = by[16], offs = by[17], blind = unread }
	for slot = 1, 18 do
		local p = (slot == 12 or slot == 14) and top(slot - 1, 2) or top(slot)
		out[slot] = p and p.link
	end
	local cls, one, two, off = class(), top(16), top("two"), top(17)
	local offWorth = off and (isOneHand(off.loc) and U.score(off.link, i, true) or off.score) or 0
	if TWO_HANDS[cls] and level() >= TWO_HANDS[cls] then
		for _, p in ipairs(by[16] or {}) do
			if p ~= one and p.loc == "INVTYPE_WEAPON" then
				local s = U.score(p.link, i, true)
				if not off or s > offWorth then off, offWorth = p, s end
				break
			end
		end
	end
	if two and two.score > (one and one.score or 0) + offWorth then out[16], out[17] = two.link, nil
	else out[17] = off and off.link end
	outfits = outfits or {}
	outfits[i] = out
	return out
end

-- U.compare for your second spec: against the best you own for it. { mine = true }: this is that best piece.
function U.compareOff(link, i)
	local set = outfit(i)
	if not set then return nil, "wait" end
	if set.blind then return nil, "blind" end
	wearing = set
	local ok, c, why = pcall(U.compare, link, i)
	wearing = nil
	if not ok then error(c, 0) end
	return c, why
end

-- ---------------------------------------------------------------- tooltips
-- What an item's box says about it as gear: first of our lines (NakisEmber/Gear.lua asks, Tips.lua writes them).
function U.gearRows(ctx)
	local i, out = U.spec(), {}
	local c = U.compare(ctx.link, i)
	if not c or c.cannot then return end
	local text, tone = U.line(c, i)
	if text then out[#out + 1] = { text, tone } end
	ctx.upgrade = tone == "good" or c.torn or c.gives and true or nil      -- (the lines after this one don't say to sell an upgrade)
	-- a spec with two jobs (feral: cat and bear) says the other one too
	local other = U.other(i)
	if other then
		local d = U.compare(ctx.link, other)
		text, tone = U.line(d, other)
		if text then out[#out + 1] = { text, tone } end
		if tone == "good" or d and (d.torn or d.gives) then ctx.upgrade = true end
	end
	-- your second spec: an upgrade for it, or its best piece so far (a worse one needs no line)
	local off = U.offSpec()
	if off then
		local d = U.compareOff(ctx.link, off)
		if d and d.mine then
			out[#out + 1] = { ("Your best for %s"):format((U.SPECS[class()] or U.SPECS.WARRIOR)[off].name), "quiet" }
			ctx.upgrade = true
		else
			if d then d.overall = nil end      -- (the short line: "+25% over Owl 2 (Balance)")
			text, tone = U.line(d, off)
			if text and tone ~= "bad" then out[#out + 1] = { text, tone } end
			if tone == "good" or d and (d.torn or d.gives) then ctx.upgrade = true end
		end
	end
	if c.extra and out[1] then out[#out + 1] = { "Its effect isn't counted", "quiet" } end
	return out
end

-- ---------------------------------------------------------------- how far along your gear is (level 60)
-- U.progress() answers for everything you own: worn, in your bags, and in the bank as you last saw it.
--   { stage = "fresh" (dungeon gear first) | "raid" (ready to raid) | "full" (raid gear nearly everywhere),
--     slots = how many are looked at, ready = those good enough to raid in, top = those with raid gear,
--     missing = { slot names not ready yet }, bank = you have opened it (so it is counted), waiting = the game has
--     yet to send some items: ask again in a moment }
-- Each slot goes by the best piece you own for your spec (U.score). The bars were laid against the wowsims team's
-- sets for Forever (39 of them): every raid set reads "full", every pre-raid set "raid" (but one healer's,
-- with five pieces under item level 55), and none of those "full".
U.READY = { q = 3, lvl = 55 }      -- a blue of item level 55: dungeon, crafted, quest and bought gear alike
U.TOP = { q = 4, lvl = 65 }        -- an epic of item level 65
U.ENOUGH = 0.75                    -- of your slots
local LOOKED = { 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18 }
local function reaches(p, bar) return p and p.q >= bar.q and p.lvl >= bar.lvl end
function U.progress()
	if stage then return stage end
	local i, waiting, best, seen = U.spec(), false, {}, {}
	local function look(link, mine)
		local key = link:match("item:([%-%d:]+)") or link
		if seen[key] and not mine then return end
		seen[key] = true
		local name, _, q, lvl = NR.itemInfo(link)
		if not name then waiting = true return end
		local loc = itemInfo(link)
		local slots = loc and SLOTS[loc]
		if not slots then return end
		local p = { q = tonumber(q) or 0, lvl = tonumber(lvl) or 0, loc = loc }
		-- (what you don't wear only matters when it is good enough to change the answer)
		if not mine and not (reaches(p, U.READY) and U.canUse(link)) then return end
		p.score = U.score(link, i)
		if not p.score then waiting = true return end
		local at = slots[1]
		if loc == "INVTYPE_WEAPON" or loc == "INVTYPE_WEAPONMAINHAND" then at = 16 end
		if loc == "INVTYPE_2HWEAPON" then at = "two" end
		best[at] = best[at] or {}
		table.insert(best[at], p)
	end
	for _, slot in ipairs(LOOKED) do local l = worn(slot) if l then look(l, true) end end
	U.eachOwned(function(link) look(link, false) end)
	for _, list in pairs(best) do
		table.sort(list, function(a, b) if a.score ~= b.score then return a.score > b.score end return a.lvl > b.lvl end)
	end
	local function top(at, n) return best[at] and best[at][n or 1] end
	local r = { slots = 0, ready = 0, top = 0, missing = {}, bank = U.bankSeen() }
	local function count(slot, p)
		r.slots = r.slots + 1
		if reaches(p, U.READY) then r.ready = r.ready + 1 else r.missing[#r.missing + 1] = U.SLOT_NAME[slot] end
		if reaches(p, U.TOP) then r.top = r.top + 1 end
	end
	for _, slot in ipairs(LOOKED) do
		if slot == 12 or slot == 14 then count(slot, top(slot - 1, 2))
		elseif slot < 16 then count(slot, top(slot)) end
	end
	-- the hands: a two-hander fills both, a second one-hander is an off hand for those who dual wield
	local cls = class()
	local one, two = top(16), top("two")
	local off = top(17)
	if TWO_HANDS[cls] and best[16] and best[16][2] and best[16][2].loc == "INVTYPE_WEAPON" and not (off and off.score > best[16][2].score) then off = best[16][2] end
	if two and two.score > (one and one.score or 0) + (off and off.score or 0) * (off and isOneHand(off.loc) and U.OFF_HAND or 1) then count(16, two)
	else count(16, one) count(17, off) end
	if not RELIC[cls] then count(18, top(18)) end      -- a libram, idol or totem says little about your gear
	r.stage = r.top >= r.slots * U.ENOUGH and "full" or r.ready >= r.slots * U.ENOUGH and "raid" or "fresh"
	r.waiting = waiting or nil
	if not waiting then stage = r end
	return r
end

-- ---------------------------------------------------------------- quest rewards
-- The best of a quest's rewards to choose from: the biggest gain by your weights, or,
-- when none of them is an upgrade, the one that sells for most. Never chosen for you.
-- One you can't wear for more than U.SOON levels yet only wins when nothing else is an upgrade; the
-- last answer is the level a picked one asks for, when you are not there yet.
U.SOON = 3
function U.bestReward()
	local n = GetNumQuestChoices and GetNumQuestChoices() or 0
	if n < 2 or not GetQuestItemLink then return nil end
	local best, bestGain, bestPct, bestEmpty, bestLater, bestFar, sellBest, sellMost, waiting, unread
	for i = 1, n do
		local link = GetQuestItemLink("choice", i)
		if not link then waiting = true
		else
			local c, why = U.compare(link)
			if not NR.itemInfo(link) then waiting = true end      -- its price is on its way too
			if c and not c.cannot and c.delta and c.delta > 0 and not c.torn and (not c.pct or c.pct >= U.SAME) then
				local far = c.later and c.later > level() + U.SOON or false
				if not best or bestFar and not far or far == bestFar and c.delta > bestGain then
					best, bestGain, bestPct, bestEmpty, bestLater, bestFar = i, c.delta, c.pct, c.empty, c.later, far
				end
			elseif why == "wait" then waiting = true
			elseif why == "blind" then unread = true end
			local _, _, _, _, sell = itemInfo(link)
			local count = GetQuestItemInfo and select(3, GetQuestItemInfo("choice", i)) or 1
			sell = sell * (tonumber(NR.tips.read(count)) or 1)
			if sell > 0 and (not sellMost or sell > sellMost) then sellBest, sellMost = i, sell end
		end
	end
	if unread then return nil, nil, nil, waiting end      -- (one of them may well be the best: no word at all)
	if best then return best, "upgrade", bestPct, waiting, bestEmpty, bestLater end
	if sellBest then return sellBest, "sell", sellMost, waiting end
	return nil, nil, nil, waiting
end

local function coins(c)
	local g, s, k = math.floor(c / 10000), math.floor(c / 100) % 100, c % 100
	if g > 0 then return ("%dg %ds"):format(g, s) end
	if s > 0 then return ("%ds %dc"):format(s, k) end
	return ("%dc"):format(k)
end
U.coins = coins

local function rewardButton(i)
	local f = QuestInfoRewardsFrame
	local b = f and f.RewardButtons and f.RewardButtons[i]
	return b or _G["QuestInfoRewardsFrameQuestInfoItem" .. i] or _G["QuestInfoItem" .. i]
end

local mark
local function showMark(i, tone, word)
	local b = i and rewardButton(i)
	if not b then if mark then mark:Hide() end return end
	if not mark then
		local K = NR.kit
		mark = CreateFrame("Frame", nil, b)
		mark.edge = {}
		for k = 1, 4 do mark.edge[k] = mark:CreateTexture(nil, "OVERLAY") mark.edge[k]:SetTexture(K and K.WHITE or "Interface\\Buttons\\WHITE8x8") end
		mark.edge[1]:SetPoint("TOPLEFT") mark.edge[1]:SetPoint("TOPRIGHT") K.thin(mark.edge[1], "h", 2)
		mark.edge[2]:SetPoint("BOTTOMLEFT") mark.edge[2]:SetPoint("BOTTOMRIGHT") K.thin(mark.edge[2], "h", 2)
		mark.edge[3]:SetPoint("TOPLEFT") mark.edge[3]:SetPoint("BOTTOMLEFT") K.thin(mark.edge[3], "w", 2)
		mark.edge[4]:SetPoint("TOPRIGHT") mark.edge[4]:SetPoint("BOTTOMRIGHT") K.thin(mark.edge[4], "w", 2)
		mark.tag = mark:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		mark.tag:SetPoint("BOTTOMRIGHT", -4, 3)
	end
	mark:SetParent(b)
	mark:ClearAllPoints()
	mark:SetAllPoints(b)
	mark:SetFrameLevel((b.GetFrameLevel and b:GetFrameLevel() or 1) + 5)
	local col = COLOR[tone or "good"]
	for k = 1, 4 do mark.edge[k]:SetVertexColor(col[1], col[2], col[3], 0.95) end
	mark.tag:SetText(word or "")
	mark.tag:SetTextColor(col[1], col[2], col[3])
	mark:Show()
end

U.picked = nil      -- the reward marked now: { i, why, value }
-- A quest's rewards can arrive a moment after its window opens: look again a few times,
-- then mark and speak once. A new quest window (or closing it) ends any looking still due.
local round = 0
function U.markRewards(say, tries, mine)
	if not NR.opt("upgrades") then return end
	if mine and mine ~= round then return end
	if not mine then round = round + 1 mine = round end
	tries = tries or 0
	local i, why, v, waiting, empty, later = U.bestReward()
	if waiting and tries < 4 then
		C_Timer.After(0.4, function() U.markRewards(say, tries + 1, mine) end)
		return
	end
	U.picked = i and { i = i, why = why, value = v } or nil
	showMark(i, why == "upgrade" and "good" or "quiet", why == "upgrade" and (later and ("best at %d"):format(later) or "best for you") or "sells best")
	U.mark = mark
	if say and i and GetQuestItemLink then
		local name = nameOf(GetQuestItemLink("choice", i))
		if why == "upgrade" then
			NR.say((v and ("take %s: +%s for you."):format(name, pc(v))
				or (empty and ("take %s: it fills an empty slot."):format(name))
				or ("take %s: better than what you wear."):format(name))
				.. (later and (" You can wear it at level %d."):format(later) or ""))
		else
			NR.say(("No upgrades here. %s sells for the most (%s)."):format(name, coins(v)))
		end
	end
end

local function clear() round = round + 1 U.picked = nil if mark then mark:Hide() end end

NR.on("QUEST_FINISHED", clear)
NR.on("PLAYER_EQUIPMENT_CHANGED", function() totalCache, stage, piecesCache, outfits = nil, nil, nil, nil end)
function U.bankNoted() stage, outfits = nil, nil end
NR.on("BAG_UPDATE_DELAYED", U.bankNoted)
for _, e in ipairs(NR.talent.EVENTS) do
	NR.on(e, function() totalCache, specCache, stage, piecesCache, outfits, offCache = nil, nil, nil, nil, nil, nil end)
end
NR.on("PLAYER_LEVEL_UP", function() totalCache, specCache, stage, outfits = nil, nil, nil, nil end)

-- ---------------------------------------------------------------- the Gear page
-- Drawn by the pages (NakisEmber_Pages/GearPage.lua), loaded the first time it opens; what it borrows from here:
U.own = { worn = worn, level = level, class = class, tooltipLines = tooltipLines, SLOTS = SLOTS, WEAPON_LOC = WEAPON_LOC, SHARED = SHARED }
NR.pages.forward(U, "pageStats span fmt found skip why")

-- Only your class's numbers are kept after login (the page and the picks never ask for another's).
function U.trim(cls)
	if not (cls and U.SPECS[cls]) then return false end
	for _, t in ipairs({ U.SPECS, SCHOOLS, U.AGI_CRIT, U.INT_CRIT }) do
		for k in pairs(t) do if k ~= cls then t[k] = nil end end
	end
	return true
end
if not NakisRoadKeepAllData and UnitClass then U.trim((select(2, UnitClass("player")))) end
U.loaded = true
