-- TipFacts.lua: the tooltip lines about gathering, crafts, where things come from and what sells. What they say and all
-- they know is NakisEmber_Tips, loaded the first time you hover something, so it costs nothing until then. Here is only
-- who asks for what, in which order, behind which switch.
local _, NR = ...
if NR.twin then return end
local tried
local function say()
	if NR.tipSay or tried then return NR.tipSay end
	if InCombatLockdown and InCombatLockdown() then return nil end       -- read it when the fight is over
	tried = true
	NR.fetch("NakisEmber_Tips")
	return NR.tipSay
end
NR.tips.facts = say
for _, p in ipairs({
	{ "item", "craft", 25, "tipCraft", "itemCraft" },
	{ "item", "from", 35, "tipFrom", "itemFrom" },
	{ "item", "vendor", 45, "tipPrice", "itemVendor" },
	{ "unit", "gather", 20, "tipGather", "unitGather" },
	{ "unit", "craft", 30, "tipCraft", "unitCraft" },
	{ "unit", "from", 40, "tipFrom", "unitFrom" },
	{ "unit", "sell", 50, "tipSell", "unitSell" },
	{ "object", "gather", 20, "tipGather", "objectGather" },
	{ "object", "craft", 30, "tipCraft", "objectCraft" },
	{ "spell", "craft", 10, "tipCraft", "spellCraft" },
}) do
	local key, fn = p[4], p[5]
	NR.tips.provide(p[1], p[2], p[3], function(ctx)
		if not NR.opt(key) then return end
		local s = say()
		return s and s[fn](ctx)
	end)
end
