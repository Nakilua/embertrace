-- Embertrace: your talents, and the talent hint. On a level that gives you a talent point, one quiet line says
-- which talent is next: "Talent point: Improved Frostbolt". It is the next open talent in the
-- tree you have the most points in (before you have spent any, the one picked on the Gear page, else the usual
-- levelling tree of NR.gear). Nothing to set up: no switch, Quiet mutes it.
--   * the level that brings a point: a note on the card, once
--   * while the point stays unspent: the card's foot line says it again, quietly
-- Read from the game only when a point arrives or is spent, never per frame.
-- Open means: the game would let you put a point there now. Lowest row first, left to right.
--
-- The game keeps a class's three trees as three groups of talents in one big tree, under a config: one
-- config for each of your talent sets.

local _, NR = ...
if NR.twin then return end
local G = NR.guide
local T = {}
NR.talent = T

-- When your talents may have changed, or reach us (the game may not have them yet as you log in).
T.EVENTS = { "CHARACTER_POINTS_CHANGED", "PLAYER_TALENT_UPDATE", "ACTIVE_TALENT_GROUP_CHANGED", "ACTIVE_COMBAT_CONFIG_CHANGED",
	"TRAIT_CONFIG_CREATED", "TRAIT_CONFIG_UPDATED", "TRAIT_CONFIG_LIST_UPDATED", "PLAYER_ENTERING_WORLD" }

-- One talent of each tree, by its spell, in the order of our own lists (U.SPECS in NakisEmber_Gear): a tree is known by
-- what stands in it, in any language, and two can't be mixed up.
local KNOWN_BY = {
	WARRIOR = { 12294, 23881, 12809 },      -- Mortal Strike, Bloodthirst, Concussion Blow
	PALADIN = { 1310911, 20925, 20066 },    -- Light's Vigil, Holy Shield, Repentance
	HUNTER = { 19574, 19503, 19306 },       -- Bestial Wrath, Scatter Shot, Counterattack
	ROGUE = { 14177, 13750, 14185 },        -- Cold Blood, Adrenaline Rush, Preparation
	PRIEST = { 10060, 20711, 15473 },       -- Power Infusion, Spirit of Redemption, Shadowform
	SHAMAN = { 16166, 17364, 16190 },       -- Lightning Mastery, Stormstrike, Mana Tide Totem
	MAGE = { 12042, 11129, 11426 },         -- Arcane Power, Combustion, Ice Barrier
	WARLOCK = { 18265, 19028, 1293817 },    -- Siphon Life, Soul Link, Conflagrate
	DRUID = { 24858, 17007, 18562 },        -- Moonkin Form, Leader of the Pack, Swiftmend
}
local CHOICE = 2         -- a talent where you take one of two (Enum.TraitNodeType.Selection)

local function try(fn, ...)
	if not fn then return end
	local r = { pcall(fn, ...) }
	if r[1] then return unpack(r, 2) end
end
local function ask(name, ...) return try(C_Traits and C_Traits[name], ...) end
local function has(list, v)
	for _, x in ipairs(list or {}) do if x == v then return true end end
end

-- The talent set you play (1 or 2), and how many you have; nil where the game doesn't say.
function T.group()
	local C = C_SpecializationInfo
	local now = try(C and C.GetActiveSpecGroup)
	local count = try(GetNumSpecGroups)
	return tonumber(now), tonumber(count)
end

-- A set's config. The game's "active" one is only ever the set you play, so it never answers for the other.
local function config(group, mine)
	local S, C = C_SpecializationInfo, C_ClassTalents
	return group and try(S and S.GetCombatConfigIDForSpecGroup, group) or group == mine and try(C and C.GetActiveConfigID) or nil
end

local function definition(cfg, entry)
	local e = ask("GetEntryInfo", cfg, entry)
	return e and e.definitionID and ask("GetDefinitionInfo", e.definitionID)
end

-- The three trees' group ids, in our order.
local places = {}
local function inOrder(cfg, tree, shown)
	if places[tree] then return places[tree] end
	local sign, at, n = KNOWN_BY[select(2, UnitClass("player"))] or {}, {}, 0
	for _, node in ipairs(ask("GetTreeNodes", tree) or {}) do
		if n == 3 then break end
		local info = ask("GetNodeInfo", cfg, node)
		for _, entry in ipairs(info and info.entryIDs or {}) do
			local d = definition(cfg, entry)
			for i = 1, 3 do
				if d and d.spellID == sign[i] and not at[i] then
					for _, s in ipairs(shown) do
						if has(info.groupIDs, s.groupID) then at[i] = s.groupID n = n + 1 break end
					end
				end
			end
		end
	end
	if n == 3 and at[1] ~= at[2] and at[1] ~= at[3] and at[2] ~= at[3] then places[tree] = at return at end
	-- not all found: the game shows them left to right in the order of our lists
	if #shown ~= 3 then return nil end
	local list = { shown[1], shown[2], shown[3] }
	table.sort(list, function(a, b)
		if a.orderIndex ~= b.orderIndex then return (a.orderIndex or 0) < (b.orderIndex or 0) end
		return a.groupID < b.groupID
	end)
	return { list[1].groupID, list[2].groupID, list[3].groupID }
end

-- A talent set as the game has it: { config, tree, { group, spent }, { group, spent }, { group, spent } }; the one you
-- play when left out. nil while the game has nothing to tell.
local sets = {}
local function read(group)
	local mine = T.group()
	group = group or mine
	local key = group or 0
	if sets[key] then return sets[key] end
	local cfg = config(group, mine)
	local info = cfg and ask("GetConfigInfo", cfg)
	local tree = info and info.treeIDs and info.treeIDs[1]
	local shown = tree and ask("GetGroupDisplayInfoByTreeID", tree)
	local ids = shown and inOrder(cfg, tree, shown)
	local points = ids and ask("GetGroupCurrencyInfo", cfg, ids)
	if not points then return nil end
	local set = { config = cfg, tree = tree }
	for i, id in ipairs(ids) do
		set[i] = { group = id, spent = 0 }
		for _, p in ipairs(points) do
			local c = p.traitNodeGroupID == id and p.currencyInfos and p.currencyInfos[1]
			if c then set[i].spent = tonumber(c.spent) or 0 end
		end
	end
	sets[key] = set
	return set
end

-- The tree with the most points in it, or nil before any are spent, and whether the game could say. `group`: which
-- of your two talent sets (dual spec); the one you play when left out.
function T.tree(group)
	local set = read(group)
	local best, most = nil, 0
	for i, t in ipairs(set or {}) do
		if t.spent > most then best, most = i, t.spent end
	end
	return best, set ~= nil
end

-- Points you have not spent. nil when the client cannot say.
function T.unspent()
	local set = read()
	local c = set and ask("GetTreeCurrencyInfo", set.config, set.tree, true)      -- (true: a point is spent once you press Apply)
	local n = c and c[1] and tonumber(c[1].quantity)
	if n then return n end
	local C = C_ClassTalents
	local any, class, spec = try(C and C.HasUnspentTalentPoints)
	if any == nil then return nil end
	return any and math.max(1, tonumber(class) or 0, tonumber(spec) or 0) or 0
end

-- Which tree: the one with the most points, else the one picked on the Gear page, else the levelling one.
local function tree()
	local i = T.tree() or NakisRoadChar and tonumber(NakisRoadChar.gearSpec)
	if i == 4 then i = 2 end      -- (the bear: the same tree as the cat)
	local g = NR.gear
	return i or g and g.LEAD and g.LEAD[select(2, UnitClass("player"))] or 1
end

-- A talent's name, in the game's own language.
local function nameOf(cfg, info)
	local function one(entry)
		local d = definition(cfg, entry)
		if not d then return nil end
		if d.overrideName and d.overrideName ~= "" then return d.overrideName end
		local name = d.spellID and try(C_Spell and C_Spell.GetSpellName or GetSpellInfo, d.spellID)
		return name ~= "" and name or nil
	end
	local now = info.type ~= CHOICE and info.nextEntry or info.activeEntry
	if now then return one(now.entryID) end
	local ids = info.entryIDs or {}
	local a, b = ids[1] and one(ids[1]), info.type == CHOICE and ids[2] and one(ids[2])
	return a and b and a .. " or " .. b or a
end

-- The next open talent of a tree: its name, or nil.
function T.next(tab)
	local set = read()
	local mine = set and set[tab or tree()]
	if not mine then return end
	local best
	for _, node in ipairs(ask("GetTreeNodes", set.tree) or {}) do
		local n = ask("GetNodeInfo", set.config, node)
		if n and n.canPurchaseRank and n.isVisible and (n.ranksPurchased or 0) < (n.maxRanks or 0) and has(n.groupIDs, mine.group)
			and (not best or n.posY < best.posY or (n.posY == best.posY and n.posX < best.posX)) then
			best = n
		end
	end
	return best and nameOf(set.config, best)
end

local cache
function T.line()
	if cache ~= nil then return cache or nil end
	cache = false
	local pts = T.unspent()      -- (none below level 10; a legacy talent can bring the first ones sooner)
	if not pts or pts < 1 then return nil end
	local name = T.next()
	if name then cache = "Talent point: " .. name end
	return cache or nil
end
function T.forget() cache, sets = nil, {} end

-- The card's foot line (nil when Quiet or nothing waits).
function T.alert()
	if NR.opt("quiet") then return nil end
	return T.line()
end

local function redraw() if NR.window and NR.window.draw then NR.window.draw() end end

NR.on("PLAYER_LEVEL_UP", function()
	T.forget()
	C_Timer.After(1.5, function()                    -- the game takes a moment to hand out the point
		T.forget()
		local line = not NR.opt("quiet") and T.line()
		if line then
			-- the ding's spells note is still up: the talent joins it, never takes its place
			local d = NR.train and NR.train.ding
			if d and G.why == d.text and G.whyAt == d.at then line = d.text .. "\n" .. line end
			G.note(line)
		end
		redraw()
	end)
end)
-- Several of these come at once (logging in, changing your talent set): the card is drawn once for all of them.
local due = false
local function soon()
	T.forget()
	if due then return end
	due = true
	C_Timer.After(0, function() due = false redraw() end)
end
for _, e in ipairs(T.EVENTS) do NR.on(e, soon) end
NR.on("TRAIT_TREE_CURRENCY_INFO_UPDATED", T.forget)      -- (the point itself can come after the level)
