-- Tips.lua: every tooltip Embertrace shows, or adds a line to, goes through here.
--
-- The game's own boxes (an item, a mob, a chest): one hook for each kind. The features only say
-- what they know (T.provide); this file asks them in a fixed order, words nothing twice, puts one
-- ember on the first line and keeps the rest under it. So the upgrade always comes first, and
-- "Don't sell" and "Best sold to a vendor" can never stand in the same box again.
--
-- Our own boxes (hover a button, a row, a figure): T.box(owner, build). The same inks for the same
-- things everywhere, on the side with room, wrapped, and put away only when the box is ours.
-- `build` is kept while the box is up, so T.refresh() writes it again when what it explains moves
-- on under the pointer (a click, the wheel, the next step).
--
-- How the game fills its box (Blizzard's TooltipDataHandler): it clears, writes its lines, runs the
-- post calls, then shows it. So nothing here calls Show() inside one, and a line for an item box of
-- ours is written inside it too: a box filled again when the item arrives keeps our lines.
local _, NR = ...
if NR.twin then return end
local T = {}
NR.tips = T

-- A tooltip is the game's own dark box under every look, so it has one set of inks.
T.INK = {
	title = { 1, 0.82, 0.18 },        -- the name of the thing
	plain = { 0.96, 0.93, 0.88 },     -- a title that is a sentence
	text = { 0.96, 0.93, 0.88 },
	quiet = { 0.72, 0.68, 0.62 },     -- facts beside the point
	hint = { 0.6, 0.57, 0.52 },       -- what a click does; always last
	good = { 0.4, 0.85, 0.4 },
	bad = { 0.95, 0.45, 0.35 },
	quest = { 1, 0.66, 0.31 },
	friend = { 0.56, 0.77, 0.96 },
}
local INK = T.INK
T.MARK = "|TInterface\\AddOns\\NakisEmber\\Art\\ember-bright:0|t "
T.LONG = 58                          -- letters: a longer line folds (its second half falls back to the edge); a shorter one widens the box
T.INDENT = "    "                  -- under the first letter, past the ember

-- ---------------------------------------------------------------- values the game may hide
-- In a fight or an instance a value can be secret: even `if v` on one is an error, so it is asked about first.
local function secret(v) return issecretvalue and issecretvalue(v) or false end
T.isSecret = secret
function T.read(v) if secret(v) then return nil end return v end
local read = T.read
function T.public(t) if secret(t) or type(t) ~= "table" or (issecrettable and issecrettable(t)) then return nil end return t end
local public = T.public
local function forbidden(tip) return tip.IsForbidden and tip:IsForbidden() and true or false end

-- ---------------------------------------------------------------- our own boxes
local now                             -- { owner, build, anchor, item }: the box of ours that is up
local minded = setmetatable({}, { __mode = "k" })

local function ownerOf(tip)
	if not (tip and tip.GetOwner) then return nil end
	local ok, o = pcall(tip.GetOwner, tip)
	return ok and read(o) or nil
end
function T.owns(owner)
	local tip = rawget(_G, "GameTooltip")
	return owner ~= nil and ownerOf(tip) == owner
end
-- Is a box of ours up? (someone else may have taken the game's tooltip since)
local function ours() return now and T.owns(now.owner) and now or nil end

-- "side" (the default) stands right of the owner, or left when there is no room; "above" over it, or
-- under it (an owner whose words hang below it says how far: owner.under()). Worked out in screen units: the card
-- and the book have scales of their own. A game anchor's name goes through as it is.
local WIDE, TALL = 330, 130
local function num(v) v = read(v) return type(v) == "number" and v or nil end
local function anchorFor(owner, want)
	want = want or "side"
	if want:sub(1, 7) == "ANCHOR_" then
		want = want == "ANCHOR_RIGHT" and "side" or want == "ANCHOR_TOP" and "above" or want
		if want:sub(1, 7) == "ANCHOR_" and want ~= "ANCHOR_BOTTOMRIGHT" then return want end
	end
	local scale = num(owner.GetEffectiveScale and owner:GetEffectiveScale()) or 1
	local base = num(UIParent and UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()) or 1
	if want == "ANCHOR_BOTTOMRIGHT" then
		-- down and right of a row, clear of the rows under it; at the right edge the game would push it back over them
		local left, right, w = num(owner.GetLeft and owner:GetLeft()), num(owner.GetRight and owner:GetRight()), num(UIParent and UIParent.GetWidth and UIParent:GetWidth())
		if left and right and w and w > 0 and right * scale + WIDE * base > w * base and left * scale >= WIDE * base then return "ANCHOR_LEFT" end
		return want
	end
	if want == "above" then
		local top, h = num(owner.GetTop and owner:GetTop()), num(UIParent and UIParent.GetHeight and UIParent:GetHeight())
		if top and h and h > 0 and top * scale + TALL * base > h * base then
			local under = rawget(owner, "under")                        -- (on some buttons that is the line under their words, not an answer)
			return "ANCHOR_BOTTOM", 0, type(under) == "function" and -under() * scale / base or 0      -- (the box counts in its own units)
		end
		return "ANCHOR_TOP"
	end
	local right, w = num(owner.GetRight and owner:GetRight()), num(UIParent and UIParent.GetWidth and UIParent:GetWidth())
	if right and w and w > 0 and right * scale + WIDE * base > w * base then return "ANCHOR_LEFT" end
	return "ANCHOR_RIGHT"
end
T.anchorFor = anchorFor

-- What `build` writes with: b.title("Stop 4"), b.plain("A sentence."), b.line("..", "quiet"),
-- b.pair("Gold", "12g"), b.does("Click", "open this stop"). A nil or empty text writes nothing.
local pen = {}
local function put(text, role, wrap)
	if text == nil or text == "" then return end
	local c = INK[role] or INK.text
	pen.n = pen.n + 1
	if pen.n == 1 and pen.fresh then pen.tip:SetText(text, c[1], c[2], c[3], 1, true)
	else pen.tip:AddLine(text, c[1], c[2], c[3], wrap ~= false) end
end
function pen.title(text) put(text, "title") end
function pen.plain(text) put(text, "plain") end
function pen.line(text, role, wrap) put(text, role, wrap) end
function pen.pair(left, right, role, rightRole)
	if not left then return end
	if pen.n == 0 or not pen.tip.AddDoubleLine then return put(right and (left .. "  " .. right) or left, role) end
	local a, b = INK[role] or INK.text, INK[rightRole or role] or INK.text
	pen.n = pen.n + 1
	pen.tip:AddDoubleLine(left, right or "", a[1], a[2], a[3], b[1], b[2], b[3])
end
function pen.does(how, what)
	if what and not what:find("%. ") then what = what:gsub("%.$", "") end      -- one short act takes no full stop
	put(what and (how .. ": " .. what) or how, "hint")
end
-- Runs `build` on a tooltip; -> how many lines it wrote.
local function write(tip, build, owner, fresh)
	pen.tip, pen.n, pen.fresh = tip, 0, fresh
	build(pen, owner)
	local n = pen.n
	pen.tip = nil
	return n
end
T.pen = write        -- write(tip, build, owner, fresh): for a box someone else owns (the quest card in chat, a MapUtils mark)

local function mind(owner)
	if minded[owner] or not owner.HookScript then return end
	minded[owner] = true
	if owner.IsProtected and owner:IsProtected() then return end      -- a secure button is left as it is: its own OnLeave does it
	pcall(owner.HookScript, owner, "OnHide", function(self) T.hide(self) end)
end

-- Shows a box of ours beside `owner`. build(b, owner) writes it; writing nothing shows nothing. `over`: the frame
-- the pointer is on, when that is not the one the box stands by.
function T.box(owner, build, anchor, over)
	local tip = rawget(_G, "GameTooltip")
	if not (owner and tip and tip.SetOwner) then return end
	tip:SetOwner(owner, anchorFor(owner, anchor))
	now = { owner = owner, build = build, anchor = anchor, over = over }
	mind(owner)
	if write(tip, build, owner, true) == 0 then T.hide(owner) return false end
	tip:Show()
	return true
end

-- An item's box (a link, an id, or { spell = id }), with our lines under the game's; they are written by the item
-- hook below, so the game filling the box again keeps them. For a pooled row, `item` may be a function(owner) that
-- reads what the row holds now, so T.refresh() shows the new item. -> false when there is no item box to show
function T.item(owner, item, build, anchor)
	local tip = rawget(_G, "GameTooltip")
	if not (owner and item and tip and tip.SetOwner) then return end
	local want = item
	if type(want) == "function" then want = want(owner) end
	local kind = type(want)                                        -- (asked of its type: a link may be secret)
	if kind ~= "string" and kind ~= "number" and kind ~= "table" then T.hide(owner) return false end
	tip:SetOwner(owner, anchorFor(owner, anchor))
	now = { owner = owner, build = build, anchor = anchor, item = item }
	mind(owner)
	local ok = pcall(function()
		if kind == "table" then tip:SetSpellByID(want.spell)
		elseif kind == "number" then
			if tip.SetItemByID then tip:SetItemByID(want) else tip:SetHyperlink("item:" .. want) end
		else tip:SetHyperlink(want) end
	end)
	if not ok then T.hide(owner) return false end
	if build and now and not now.drawn then write(tip, build, owner) end
	tip:Show()
	return true
end

-- A box someone else opened (a mark of ours on another addon's map): written over, and shown.
function T.guest(build)
	local tip = rawget(_G, "GameTooltip")
	if tip and write(tip, build, nil, true) > 0 and tip.Show then tip:Show() end
end

-- Puts our box away; anyone else's tooltip is left alone. (an OnLeave hands its frame in: a box that has
-- moved on to the next row stays)
function T.hide(owner)
	local b = ours()
	if b and type(owner) == "table" and b.owner ~= owner then return end
	now = nil
	if b then GameTooltip:Hide() end
end

-- The pointer left (every OnLeave in the book): the box waits a breath before it goes, so crossing the gap between
-- two icons hands it from one to the next. Put away at once, it blinked in every gap.
T.GRACE = 0.1
function T.leave()
	local b = ours()
	if not b then now = nil return end
	if not (C_Timer and C_Timer.After) then return T.hide() end
	C_Timer.After(T.GRACE, function() if now == b then T.hide() end end)
end

-- Is the pointer on a frame, the margin its hit area adds included?
local function under(o)
	if not o.IsMouseOver then return true end
	local l, r, t, b
	if o.GetHitRectInsets then l, r, t, b = o:GetHitRectInsets() end
	return o:IsMouseOver(-(num(t) or 0), num(b) or 0, num(l) or 0, -(num(r) or 0))
end

-- What the box explains has changed (a redraw): written again when the pointer is still on it, else put away.
function T.refresh()
	local b = now
	if not b then return end
	if not ours() then now = nil return end
	local o = b.over or b.owner
	if not (o.IsVisible and o:IsVisible() and under(o)) then return T.hide() end
	if b.item then return T.item(b.owner, b.item, b.build, b.anchor) end
	T.box(b.owner, b.build, b.anchor, b.over)
end

-- ---------------------------------------------------------------- the game's boxes
-- T.provide("item" | "unit" | "object" | "spell", name, order, fn): fn(ctx) -> rows or nil, a row = { text, role }.
-- item ctx: { tip, id, link, data, own (how many you carry), all (with your bank), worn, bound, stock (the vendor's own goods),
--   offered (it lies in front of you: loot, a reward, a trade, the mail), vendor (a vendor's window is open), upgrade, keep }:
--   a provider may set the last two for those after it. unit ctx: { tip, guid, data }; object ctx: name too, guid may be
--   nil; spell ctx: { tip, id }. Every ctx: wrote (lines of ours so far), marked (the ember is in the box already).
local providers = { item = {}, unit = {}, object = {}, spell = {} }
T.providers = providers
function T.provide(kind, name, order, fn)
	local list = providers[kind]
	for i = #list, 1, -1 do if list[i].name == name then table.remove(list, i) end end      -- the same rows given again: the newer ones
	list[#list + 1] = { name = name, order = order, fn = fn }
	table.sort(list, function(a, b) return a.order < b.order end)
end

-- true when the tooltip already says this line (ours or anyone's)
local function plain(t)
	return (t:gsub("|T.-|t", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""):lower())
end
T.plain = plain
function T.says(tip, text)
	local name = tip.GetName and tip:GetName()
	if not name then return false end
	local want = plain(text)
	for i = 2, math.min(tip.NumLines and num(tip:NumLines()) or 0, 30) do
		local fs = _G[name .. "TextLeft" .. i]
		local t = fs and read(fs:GetText())
		if t and plain(t):find(want, 1, true) then return true end
	end
	return false
end

-- Asks each provider in turn and writes what they say; one that fails is noted and the rest go on. -> how many lines
function T.write(kind, ctx)
	local tip, n = ctx.tip, 0
	ctx.wrote = 0
	for _, p in ipairs(providers[kind]) do
		local ok, rows = pcall(p.fn, ctx)
		if not ok then NR.caught(rows) end
		for _, r in ipairs(ok and type(rows) == "table" and rows or {}) do
			if not T.says(tip, r[1]) then
				local c = r.ink or INK[r[2]] or INK.text
				n = n + 1
				tip:AddLine((ctx.marked and T.INDENT or T.MARK) .. r[1], c[1], c[2], c[3], #T.plain(r[1]) > T.LONG)
				ctx.marked, ctx.wrote = true, ctx.wrote + 1
			end
		end
	end
	return n
end

local function carried(id, count)
	if not (id and count) then return 0 end
	local ok, n = pcall(count, id)
	return ok and num(n) or 0
end
-- Everything the item providers ask about, worked out once a hover.
function T.itemCtx(tip, data)
	data = public(data)
	local link, name
	if tip.GetItem then
		local ok, n, l = pcall(tip.GetItem, tip)
		if ok then name, link = read(n), read(l) end
	end
	local id = data and read(data.id)
	if type(id) ~= "number" then id = type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil end
	if not link then link = data and read(data.hyperlink) or id and select(2, NR.itemInfo(id)) or nil end
	if (not name or name == "") and id then name = NR.itemInfo(id) end
	if not id and not link then return nil end
	local c = { tip = tip, data = data, id = id, link = link, name = name, own = carried(id, NR.itemCount) }
	c.all = math.max(c.own, carried(id, NR.itemCountBank))
	local info = public(rawget(tip, "processingInfo") or tip.processingInfo)
	local getter = info and read(info.getterName)
	c.stock = type(getter) == "string" and (getter:find("Merchant") or getter:find("Buyback")) and true or false
	-- in a loot window, a quest's rewards, a letter or a trade it lies in front of you: nobody asks where to get it
	c.offered = type(getter) == "string" and (getter:find("Loot") or getter:find("Quest") or getter:find("Inbox") or getter:find("SendMail")
		or getter:find("TradePlayer") or getter:find("TradeTarget")) and true or false
	local m = rawget(_G, "MerchantFrame")
	c.vendor = m and m.IsShown and m:IsShown() and true or false
	c.worn = NR.gear and NR.gear.wears and link and NR.gear.wears(link) or false
	local soul = rawget(_G, "ITEM_SOULBOUND")
	for _, l in ipairs(data and public(data.lines) or {}) do
		local t = public(l) and read(l.leftText)
		if soul and t == soul then c.bound = true break end
	end
	return c
end

function T.onItem(tip, data)
	local main = tip == rawget(_G, "GameTooltip")
	if not (main or tip == rawget(_G, "ItemRefTooltip")) or forbidden(tip) then return end      -- the compare boxes stay clean
	local ctx = T.itemCtx(tip, data)
	if ctx then T.write("item", ctx) end
	if main and now and now.item and now.build and T.owns(now.owner) then
		now.drawn = true
		write(tip, now.build, now.owner)
	end
end
function T.onUnit(kind, tip, data)
	if tip ~= rawget(_G, "GameTooltip") or forbidden(tip) then return end
	data = public(data)
	local guid = data and read(data.guid)
	if not guid and tip.GetUnit then
		local ok, _, unit = pcall(tip.GetUnit, tip)
		unit = ok and read(unit)
		if unit and UnitGUID then guid = read(UnitGUID(unit)) end
	end
	local name
	if kind == "object" then                      -- (a vein or a herb is known by its name; the game gives not every one a number)
		local l = data and public(data.lines)
		l = l and public(l[1])
		name = l and read(l.leftText)
	end
	if type(guid) ~= "string" then guid = nil end
	if guid or type(name) == "string" then
		T.write(kind, { tip = tip, guid = guid, data = data, name = name })
	end
end
function T.onSpell(tip, data)
	local main = tip == rawget(_G, "GameTooltip")
	if not (main or tip == rawget(_G, "ItemRefTooltip")) or forbidden(tip) then return end
	data = public(data)
	local id = data and read(data.id)
	if type(id) == "number" then T.write("spell", { tip = tip, id = id, data = data }) end
end

local hooked
function T.hook()
	if hooked then return end
	hooked = true
	local P, K = rawget(_G, "TooltipDataProcessor"), Enum and Enum.TooltipDataType
	if P and P.AddTooltipPostCall and K then
		if K.Item then P.AddTooltipPostCall(K.Item, NR.timed(T.onItem, "item tooltip")) end
		if K.Unit then P.AddTooltipPostCall(K.Unit, NR.timed(function(tip, data) T.onUnit("unit", tip, data) end, "quest tooltip")) end
		if K.Object then P.AddTooltipPostCall(K.Object, NR.timed(function(tip, data) T.onUnit("object", tip, data) end, "quest tooltip")) end
		if K.Spell then P.AddTooltipPostCall(K.Spell, NR.timed(T.onSpell, "recipe tooltip")) end
		return "post call"
	end
	for _, name in ipairs({ "GameTooltip", "ItemRefTooltip" }) do
		local tip = rawget(_G, name)
		if tip and tip.HookScript then pcall(tip.HookScript, tip, "OnTooltipSetItem", NR.timed(function(self) T.onItem(self) end, "item tooltip")) end
	end
	return "set item"
end
NR.on("PLAYER_LOGIN", function() T.hook() end)
