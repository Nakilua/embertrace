-- Embertrace: the small courtesies that are always there, and the stand-ins for the pages.
--   * hide everything: the card, its arrow and party card, the item button and the target list
--     go away together and come back together (minimap button, quick menu, a key)
--   * the minimap button: click hides or shows everything, right-click opens the quick menu
--   * typed: /ember news, welcome, tips, hideall, button, nearest
--   * what's new, the welcome and the first tips: said when one is due (once per account, a new
--     character, a new account), and only then are the pages loaded to show it
--   * the level-up card, the rare book's page, Nearest and the world map strip: each loads the
--     pages the first time it is wanted (a level that brings spells, the page opened, a right-click
--     on the card's title, the map opened). A vendor's repairs and a rare you meet are still
--     written down without them (here and in Rares.lua).
-- The pages are NakisEmber_Pages, loaded on demand (NR.pages.load, Core.lua). Nothing runs per
-- frame (the minimap button follows the pointer only while you drag it).

local _, NR = ...
if NR.twin then return end
local G = NR.guide
local K = NR.kit
local PG = NR.pages
local P = {}
NR.polish = P

-- What's new: the releases that have a note, newest first. Their lines are in NakisEmber_Pages/Polish.lua.
P.NEWS_V = {




}
-- First tips: the things that get one, the first time each shows (NakisEmber_Pages/Polish.lua P.TIPS).
P.TIP_KEYS = { "arrow", "steps", "offer", "dungeon" }
P.WAIT = 8          -- seconds after logging in before anything is shown

local function num(v)
	local a, b, c = tostring(v or ""):match("(%d+)%.(%d+)%.(%d+)")
	if not a then return 0 end
	return tonumber(a) * 1000000 + tonumber(b) * 1000 + tonumber(c)
end
P.num = num

-- Calm enough to show something: not in a fight, not in a dungeon or a battleground.
function P.calm()
	if InCombatLockdown and InCombatLockdown() then return false end
	if UnitAffectingCombat and UnitAffectingCombat("player") then return false end
	if IsInInstance and IsInInstance() then return false end
	return true
end

-- The newest release this copy has reached that you have not seen yet, or nil.
function P.unseen()
	local s = NakisRoadSettings
	if not s then return nil end
	local seen, have = num(s.newsSeen), num(NR.version)
	for _, v in ipairs(P.NEWS_V) do
		if num(v) > seen and num(v) <= have then return v end
	end
end
-- Any first tip still to come.
function P.tipsLeft()
	local t = NakisRoadSettings and NakisRoadSettings.tips
	if type(t) ~= "table" or t.off then return false end
	for _, k in ipairs(P.TIP_KEYS) do if not t[k] then return true end end
	return false
end
-- Whether one of the tips still to come has its thing on screen (the pages' P.TIPS look closer).
P.LOOK = 5
function P.tipDue()
	local t = NakisRoadSettings and NakisRoadSettings.tips
	if type(t) ~= "table" or t.off then return false end
	if not t.arrow or not t.steps then return true end
	local kind = NR.near and NR.near.pick and NR.near.pick.kind
	if not kind then return false end
	if kind == "dungeon" then return not t.dungeon end
	return not t.offer and kind ~= "ask" and kind ~= "why" and NR.window and NR.window.OFFER and NR.window.OFFER[kind] and true or false
end
local askDue = function() return false end





-- A gift not yet unwrapped (Embers.lua NakisRoad_RegisterGift): its note, once.
function P.gift()
	local had = NakisRoadSettings and NakisRoadSettings.gifts
	for key, g in pairs(type(had) == "table" and NR.embers and NR.embers.gifts or {}) do if had[key] == "next" then return g end end
end
local function waiting()
	return (NakisRoadChar and NakisRoadChar.welcome) or P.gift() or P.unseen() or askDue() or P.tipsLeft()
end

-- ---------------------------------------------------------------- what shows when
-- The welcome first (a new character), then a gift, then what's new, a friend's question, then the tips (the pages' P.check).
-- Only when one is due, and it is calm, are the pages loaded.
local checkStand
checkStand = function()
	if not (P.calm() and waiting()) then return false end
	if not ((NakisRoadChar and NakisRoadChar.welcome) or P.gift() or P.unseen() or askDue() or P.tipDue()) then
		-- only a tip for something not on the card now: a small look now and then, and the pages
		-- (900 KB) stay unloaded until it is there
		if not P.looks then
			P.looks = true
			C_Timer.After(P.LOOK, function() P.looks = nil if not PG.loaded then P.check() end end)
		end
		return false
	end
	if PG.load() and P.check ~= checkStand then return P.check() end
	return false
end
P.check = checkStand
local due = 0
function P.later(secs)
	due = due + 1
	local mine = due
	C_Timer.After(secs or P.WAIT, function() if mine == due then P.check() end end)
end

-- A new account sees the welcome and the tips, not news of a release it never had; a new
-- character (no saved card yet) gets the welcome, until one of yours has seen it to the end or skipped it. Read before anything else makes them.
NR.on("ADDON_LOADED", function(name)
	if name ~= NR.name or P.read then return end
	P.read = true
	if NakisRoadSettings == nil then
		NakisRoadSettings = { newsSeen = P.NEWS_V[1], tips = {} }
	end
	if NakisRoadChar == nil then
		local at = NakisRoadSettings.place      -- where your last character had the card and the arrow
		at = type(at) == "table" and at or {}
		NakisRoadChar = { welcome = not NakisRoadSettings.toured or nil, from = 0, window = at.window, width = at.width, rows = at.rows, arrow = at.arrow }
	end
end)
NR.on("PLAYER_LOGOUT", function()
	local c = NakisRoadChar
	if c and (c.window or c.width or c.rows or c.arrow) then NakisRoadSettings.place = { window = c.window, width = c.width, rows = c.rows, arrow = c.arrow } end
end)
NR.on("PLAYER_LOGIN", function()
	if NakisRoadChar.from == 0 then NakisRoadChar.from = UnitLevel("player") end      -- the level you met it at (Window.lua W.paceChip)
	if not NakisRoadSettings.saidEnglish and not NR.english then
		NakisRoadSettings.saidEnglish = true
		C_Timer.After(P.WAIT, function() NR.say("I only speak English for now, so quests have their English names here. The arrow leads you to the right place all the same.") end)
	end



	P.later(P.WAIT)
end)
NR.on("PLAYER_ENTERING_WORLD", function()
	if P.read and waiting() then P.later(P.WAIT) end         -- out of a dungeon: shown again
end)
NR.on("PLAYER_REGEN_ENABLED", function() if waiting() then P.later(3) end end)

-- ---------------------------------------------------------------- hide everything
-- The card (and with it the arrow and the party card), the quest item button and the target
-- list, away together. Kept per character, through a reload; showing the card any other way
-- brings everything back.
function P.stowed()
	local c = NakisRoadChar
	if not (c and c.stowed) then return false end
	if not c.hidden then c.stowed = nil return false end    -- the card came back some other way: so did everything
	return true
end
NR.stowed = P.stowed

function P.hideAll(on)
	local c = NakisRoadChar
	if not c then return false end
	if on == nil then on = not c.hidden end      -- (whatever hid the card, its x too: the next click brings it all back)
	c.stowed = on or nil
	c.hidden = on and true or false
	if on and NR.pins and NR.pins.forget then NR.pins.forget() end
	if P.hideTip then P.hideTip() end                              -- a first tip, when the pages are there
	if G.onChange then G.onChange() end
	if NR.buttons and NR.buttons.apply then NR.buttons.apply() end    -- waits out a fight by itself
	if NR.fishing then NR.fishing.apply() end                         -- the fishing ring and its little journal
	if NR.book and NR.book.isOpen and NR.book.isOpen() and NR.book.redraw then NR.book.redraw() end
	return true
end
function NakisRoad_HideAll() P.hideAll() end
BINDING_NAME_NAKISROAD_HIDEALL = "Hide or show everything"

-- ---------------------------------------------------------------- the quick menu
-- Its list is in the pages (P.menuList): the first right-click loads them.
local menuStand
menuStand = function(owner)
	if PG.load() and P.menu ~= menuStand then return P.menu(owner) end
	NR.config()
end
P.menu = menuStand

-- ---------------------------------------------------------------- the minimap button
-- The game's own round button on the minimap's rim, the ember in it. Click: hide or show
-- everything. Right-click: the quick menu (the route book is in it). Drag it round the rim.
P.MINI_AT = 200     -- degrees round the rim, where it starts
local mini
local atan2 = math.atan2 or math.atan
function P.placeButton()
	if not (mini and Minimap) or mini:GetParent() ~= Minimap then return end      -- (another addon collected it: it lies where that one put it)
	local a = math.rad((NakisRoadSettings and NakisRoadSettings.miniAt) or P.MINI_AT)
	local r = ((Minimap.GetWidth and Minimap:GetWidth()) or 140) / 2 + 10
	-- (round or square, as the addon that shaped it says)
	local _, x, y = NR.pins.fit(math.cos(a) * 9999, math.sin(a) * 9999, r + NR.pins.EDGE)
	mini:ClearAllPoints()
	mini:SetPoint("CENTER", Minimap, "CENTER", x, y)
end
local function follow()
	local mx, my = Minimap:GetCenter()
	local x, y = GetCursorPosition()
	local s = Minimap:GetEffectiveScale() or 1
	if not (mx and x) or mini:GetParent() ~= Minimap then return end
	NakisRoadSettings.miniAt = math.floor(math.deg(atan2(y / s - my, x / s - mx)) + 0.5) % 360
	P.placeButton()
end
function P.button()
	if mini or not (Minimap and CreateFrame) then return mini end
	mini = CreateFrame("Button", "NakisRoadMinimapButton", Minimap)
	mini:SetSize(31, 31)
	mini:SetFrameStrata("MEDIUM")
	mini:SetFrameLevel(((Minimap.GetFrameLevel and Minimap:GetFrameLevel()) or 1) + 8)
	mini:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	mini:RegisterForDrag("LeftButton")
	mini.back = mini:CreateTexture(nil, "BACKGROUND")
	mini.back:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
	mini.back:SetSize(20, 20)
	mini.back:SetPoint("TOPLEFT", 7, -5)
	mini.icon = mini:CreateTexture(nil, "ARTWORK")
	NR.kit.stamp(mini.icon)
	mini.icon:SetSize(17, 17)
	mini.icon:SetPoint("TOPLEFT", 7, -6)
	mini.ring = mini:CreateTexture(nil, "OVERLAY")
	mini.ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
	mini.ring:SetSize(53, 53)
	mini.ring:SetPoint("TOPLEFT")
	if mini.SetHighlightTexture then mini:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight") end
	mini:SetScript("OnClick", NR.timed(function(self, button)
		NR.tips.hide(self)
		if button == "RightButton" then P.menu(self) else P.hideAll() end
	end))
	mini:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", follow) end)
	mini:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
	local function miniBox(b)
		b.title("Embertrace")
		b.does("Click", ("%s everything"):format(NakisRoadChar.hidden and "show" or "hide"))
		b.does("Right-click", "the book, nearest and more")
	end
	mini:SetScript("OnEnter", function(self) NR.tips.box(self, miniBox, "ANCHOR_LEFT") end)
	mini:SetScript("OnLeave", K.hideTip)
	P.placeButton()
	-- another addon makes the minimap bigger or square, now or later: the button stays on its rim
	if Minimap.HookScript then Minimap:HookScript("OnSizeChanged", P.placeButton) end
	if hooksecurefunc and Minimap.SetMaskTexture then hooksecurefunc(Minimap, "SetMaskTexture", P.placeButton) end
	if NakisRoadSettings and NakisRoadSettings.miniOff then mini:Hide() end
	return mini
end
-- /ember button takes it off the minimap, or puts it back (no switch in Settings for it).
function P.toggleButton()
	NakisRoadSettings.miniOff = (not NakisRoadSettings.miniOff) or nil
	local b = P.button()
	if b then b:SetShown(not NakisRoadSettings.miniOff) end
	NR.say(NakisRoadSettings.miniOff and "the minimap button is put away. /ember button brings it back."
		or "the minimap button is back.")
end
NR.on("PLAYER_LOGIN", function() P.button() end)

-- ---------------------------------------------------------------- the level-up card
-- A level that brings new spells gets its card (NakisEmber_Pages/LevelCard.lua): loaded then.
NR.on("PLAYER_LEVEL_UP", function(level)
	C_Timer.After(0.9, function()                -- just before Train.lua's note, which then leaves the spells to the card
		level = tonumber(level)
		local T = NR.train
		if not (level and T and T.pending) then return end
		if T.forget then T.forget() end
		for _, r in ipairs(T.pending()) do
			if r[1] == level then
				if PG.load() and NR.levelCard then NR.levelCard.ding(level) end
				return
			end
		end
	end)
end)

-- ---------------------------------------------------------------- Journey, Professions, Gear, Rewards, Splits, Themes and Settings
-- Seven pages of the road book drawn by the pages (NakisEmber_Pages: Journey.lua, ProfBook.lua, GearPage.lua, Rewards.lua, Pages.lua): on the rail from the
-- start, loaded the first time one opens, when each takes its own place in the book.
local function onRail(key, spec)
	spec.build = function(p)
		local real = PG.load() and NR.book.pages[key]
		if real and real ~= spec then
			real.frame = p
			if real.build then real.build(p) end
		else rawset(p, "bad", "files") end
	end
	spec.opened = function(p)
		local real = NR.book.pages[key]
		if real ~= spec and real.opened then real.opened(p) end
	end
	NR.book.add(key, spec)
end
local J = { toggle = function() NR.book.toggle("journey") end }
NR.journey = J
PG.forward(J, "stops walk what hint leg strength canvas size tint lay onMap art lead read pick isPicked hover")
-- "Accept X from Gurda" / "Turn in X to Gurda" -> "Gurda"; otherwise the quest's name. And which of
-- the four kinds of name it is, for its colour.
function J.nameOf(step)
	local t = step.text or ""
	local who = t:match("^Accept .+ from (.+)$") or t:match("^Turn in .+ to (.+)$")
	if who then return who, "who" end
	return (t:match("^Accept (.+)$") or t:match("^Turn in (.+)$") or t:match("^(.-): ") or t), "quest"
end
function J.lookAt(m, x, y)      -- the Journey page on one spot of one map
	if not (m and x and y) then return NR.book.open("journey") end
	NR.book.go("journey", m, x, y)
end
onRail("journey", { label = "Journey", glyph = "pin", title = "The journey", name = "NakisRoadJourney" })
NR.profBook = { toggle = function() NR.book.toggle("profs") end }
PG.forward(NR.profBook, "icon blurb mine road about dress detail big picking")
onRail("profs", { label = "Professions", glyph = "anvil", title = "Professions", name = "WayfarerProfessions", detail = true })
onRail("gear", { label = "Gear", glyph = "gem", title = "Gear and upgrades", name = "WayfarerGear", still = true, folder = "NakisEmber_Gear" })
onRail("embers", { label = "Rewards", glyph = "ember", title = "Rewards", name = "NakisRoadEmbers", still = true })
onRail("splits", { label = "Splits", glyph = "clock", title = "Level splits", name = "NakisRoadSplits", still = true })
onRail("looks", { label = "Themes", glyph = "dot", title = "Themes", name = "NakisRoadLooks", still = true })
onRail("settings", { label = "Settings", glyph = "gear", title = "Settings", name = "NakisRoadConfig", still = true })

-- ---------------------------------------------------------------- the rare book's page
-- On the book's rail; its drawing is in the pages (NakisEmber_Pages/RareBook.lua), loaded as it
-- opens. Rares.lua writes the rares down without it.
NR.book.add("rares", { label = "Rares", glyph = "elite", title = "Rares", name = "NakisRoadRareBook", still = true,
	build = function(p) local s = PG.load() and NR.rareBook if s then s.build(p) else rawset(p, "bad", "files") end end,
	layout = function(p, w, h) local s = NR.rareBook if s and p.sheet then s.layout(p, w, h) end end,
	draw = function(p) local s = NR.rareBook if s and p.sheet then s.draw(p) end end })

-- ---------------------------------------------------------------- Nearest
-- Right-click the card's title (or the quick menu's "Nearest...", or /ember nearest) and the pages'
-- Nearest.lua lists the nearest repair, vendor, trainer, mailbox, inn and flight master. Here only
-- what is learned without it: whether a vendor repairs, when you open their window.
local S = {}
NR.nearest = S
S.LEARN_MAX = 300     -- vendors remembered (whether they repair, and where)

local function side() return ((UnitFactionGroup and UnitFactionGroup("player")) or ""):sub(1, 1) end

-- Remembered vendors: NakisRoadSettings.mend[npc id] = "1,map,x,y,side,name" (repairs) or "0,..." (does not);
-- side is the side of whoever stood there, so one character's vendors are never offered to the other side
local function learned()
	if type(NakisRoadSettings) ~= "table" then return nil end
	NakisRoadSettings.mend = NakisRoadSettings.mend or {}
	return NakisRoadSettings.mend
end

local function npcId(unit)
	local guid = UnitGUID and UnitGUID(unit)
	if type(guid) ~= "string" then return nil end
	local kind, _, _, _, _, id = strsplit("-", guid)
	if kind ~= "Creature" then return nil end
	return tonumber(id)
end

-- At a vendor: does this one repair? Kept with where they stand, so a vendor the shipped list
-- lacks (one of Forever's own) is found next time too.
function S.learnVendor()
	local id = npcId("npc")
	local list = learned()
	if not (id and list and NR.travel and NR.travel.where) then return end
	local map, x, y = NR.travel.where()
	if not map then return end
	local can = CanMerchantRepair and CanMerchantRepair() and 1 or 0
	if list[id] == nil then
		local n = 0
		for _ in pairs(list) do n = n + 1 end
		if n >= S.LEARN_MAX then return end
	end
	local name = ((UnitName and UnitName("npc")) or "Vendor"):gsub(",", " ")
	list[id] = ("%d,%d,%.1f,%.1f,%s,%s"):format(can, map, x, y, side() ~= "" and side() or "B", name)
end
S.learned = learned
NR.on("MERCHANT_SHOW", function() S.learnVendor() end)
PG.forward(S, "menu goKind nearLine list find go stop going sayAll")

-- ---------------------------------------------------------------- the world map strip
-- The thin line along the bottom of the world map (NakisEmber_Pages/MapStrip.lua): the map's first
-- showing loads it. Joins the map at login, or by hand for a map made later.
local M = {}
NR.mapstrip = M
local function mapShown() if PG.load() and M.shown then M.shown() end end
function M.attach()
	local W = rawget(_G, "WorldMapFrame")
	if not (W and W.HookScript) or rawget(M, "attached") then return end
	M.attached = true
	W:HookScript("OnShow", NR.timed and NR.timed(mapShown, "map strip") or mapShown)
	if W.IsShown and W:IsShown() then mapShown() end
end
NR.on("PLAYER_LOGIN", M.attach)

-- ---------------------------------------------------------------- a page's first hello
-- The book turned to a page: on a new account each says once what it is for (NakisEmber_Pages/Tour.lua).
local turnTo = NR.book.open
function NR.book.open(key)
	turnTo(key)
	key = NR.book.current()
	local t = NakisRoadSettings and NakisRoadSettings.tips
	if key and (P.page or type(t) == "table" and not (t.off or t["p:" .. key])) and PG.load() and P.opened then P.opened(key) end
end

-- ---------------------------------------------------------------- typed
local older = SlashCmdList.NAKISROAD
SlashCmdList.NAKISROAD = function(msg)
	local cmd, arg = (msg or ""):match("^%s*(%S*)%s*(%S*)")
	cmd = (cmd or ""):lower()
	if cmd == "news" or cmd == "new" then if PG.need() then P.whatsNew() end
	elseif (cmd == "welcome" or cmd == "tour") then if PG.need() then P.tourAgain() end
	elseif cmd == "tips" then
		NakisRoadSettings.tips = {}
		if not PG.need() then return end
		P.tipsAgain()
		NR.say("tips are back: one at a time, as each thing first shows.")
	elseif cmd == "hideall" or cmd == "away" then P.hideAll()
	elseif cmd == "button" or cmd == "minimap" then P.toggleButton()
	elseif cmd == "nearest" then if PG.need() then S.sayAll() end



	elseif cmd == "shot" or cmd == "shots" or cmd == "screenshot" or cmd == "snapshot" then if PG.need() then PG.shot(arg) end
	elseif older then older(msg) end
end

-- ---------------------------------------------------------------- two helpers hardly anyone asks for
NR.selftest = {}
PG.forward(NR.selftest, "run")
NR.hitch = {}
PG.forward(NR.hitch, "slash frame cause report start stop")
local before = SlashCmdList.NAKISROAD
SlashCmdList.NAKISROAD = function(msg)
	local cmd, arg = (msg or ""):lower():match("^%s*(%S*)%s*(%S*)")
	if (cmd == "hitch" or cmd == "selftest" or cmd == "test" or cmd == "arrow" or arg == "arrow" and (cmd == "show" or cmd == "hide")) and not PG.need() then return end
	if cmd == "hitch" then return NR.hitch.slash(arg) end
	if before then return before(msg) end
end
