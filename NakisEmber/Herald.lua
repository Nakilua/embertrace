-- Embertrace: the herald. Tells your group, in party chat, when you finish a quest or one of its
-- goals or find a thing that starts one, and marks a new level with a banner in the look you wear.
-- Alone it says none of that: not in your chat, not on the screen.
--   announceParty  true | false     the whole of it
--   announceSteps  true | false     ... each goal too
--   announceItems  true | false     ... things that start a quest too
--   announce       "chat" | "screen" | "off"     where a rare close by is told (Rares.lua, H.say)
--   levelBanner    true | false
-- Only finished things are announced: no progress ticks. The lines follow
-- Questie's layout (GPL-3.0; layout only, our own words): one line when a quest is done, and one
-- when a goal of it is ("Plainstrider Beak 8/8 for [quest]"), never one at a hand-in. Every quest
-- name is a link that clicks.
-- Nothing here runs between events; the banner and the line on screen fade by K.fade
-- (never an Alpha animation on a frame: the real client puts child alphas back after one).

local _, NR = ...
if NR.twin then return end
local G = NR.guide
local K = NR.kit
local H = {}
NR.herald = H

H.HOLD, H.BANNER_HOLD = 3, 2.6        -- seconds a line, and the banner, stay before they fade

-- ---------------------------------------------------------------- what to say
H.WORDS = "|cffd9e0f2"               -- moon white, for our own words between the links
local function w(t) return H.WORDS .. t .. "|r" end
H.w = w

-- A quest link that clicks, in the game's own addon link kind (|Haddon:Name:...|h). It opens our
-- own quest card, which knows a quest you handed in or never took; the game's opens an empty box
-- for those. Addon links stay on your own screen: the game won't send them, so party chat gets
-- H.nativeLink. Clicks reach us through EventRegistry's "SetItemRef" (H.click below).
H.PREFIX = "addon:NakisRoad:quest:"
local links = {}
function H.link(q, title)
	if not (q and title) then return title end
	local k = q .. "\0" .. title
	local l = links[k]
	if not l then
		l = ("|cffffff00|H%s%d|h[%s]|h|r"):format(H.PREFIX, q, title)
		links[k] = l
	end
	return l
end
-- The game's own quest link, the one other players can click with or without Embertrace. The 0 is
-- the quest's level: Forever takes a link with 0 and turns one with the real level into plain
-- text, which is why ours never worked in party chat before (Questie's authors tested it in game).
-- The game puts its own colour in, but refuses to send a link that has none.
function H.nativeLink(q, title)
	return ("|cffffff00|Hquest:%d:0|h[%s]|h|r"):format(q, title)
end

local function titleOf(q)
	local QL = C_QuestLog
	local t = QL and QL.GetTitleForQuestID and QL.GetTitleForQuestID(q)
	if t and t ~= "" then return t end
	local route = G.route
	for _, s in ipairs(route and route.steps or {}) do
		if s.q == q then return (NR.window.split(s)) end
	end
	return nil
end
H.titleOf = titleOf

-- ---------------------------------------------------------------- on screen
local strip, banner

-- what a line on the screen stands on: soft dark behind it, and a thin line of light under it
local function stand(f, w, h, under)
	f.dark = NR.dusk.lamp(f, w, h, "BACKGROUND")
	f.dark:SetPoint("CENTER")
	f.ruleL, f.ruleR = K.flat(f, "ARTWORK"), K.flat(f, "ARTWORK")
	f.ruleL:SetPoint("TOPRIGHT", f, "TOP", 0, -under) f.ruleR:SetPoint("TOPLEFT", f, "TOP", 0, -under)
	for _, t in ipairs({ f.ruleL, f.ruleR }) do t:SetWidth(150) K.thin(t, "h", 1) end
end
-- These words sit on the world, so a light theme turns round here: its ink is the shade, its paper the letters.
local function lit(c, skin) return skin.light and NR.dusk.mix(c, skin.bg, 0.7) or c end
local function dress(f, skin)
	local g, a = skin.light and skin.text or skin.ground or skin.bg, lit(skin.accent, skin)
	f.dark:SetVertexColor(g[1], g[2], g[3], 0.75)
	NR.dusk.fade(f.ruleL, "HORIZONTAL", a, 0, a, 0.9)
	NR.dusk.fade(f.ruleR, "HORIZONTAL", a, 0.9, a, 0)
end

local function makeStrip()
	strip = CreateFrame("Frame", "WayfarerHerald", UIParent)
	strip:SetSize(600, 40)
	strip:SetPoint("TOP", UIParent, "TOP", 0, -152)
	strip:SetFrameStrata("HIGH")
	stand(strip, 760, 130, 44)
	strip.text = K.text(strip, "big", "OVERLAY", "CENTER")
	strip.text:SetWordWrap(false)
	strip.ember = strip:CreateTexture(nil, "ARTWORK")
	strip.ember:SetSize(30, 30)
	K.stamp(strip.ember)
	strip.ember:SetPoint("RIGHT", strip.text, "LEFT", -10, 0)
	strip:Hide()
end

-- A line as the screen says it: our words in the heading's own ink, the names in theirs (nothing
-- clicks up there, so a link is just its name).
function H.onScreen(line, skin)
	local ink = skin.light and NR.arrow and NR.arrow.WORLD.words or skin.words
	line = line:gsub("|c%x+|Haddon:NakisRoad:[^|]*|h%[(.-)%]|h|r", NR.hex(ink.quest) .. "%1|r")
	line = line:gsub("|H[^|]*|h%[(.-)%]|h", "%1"):gsub("|cffd9e0f2(.-)|r", "%1")
	return (line:gsub("^(Rare close by: )([^,|]+)", "%1" .. NR.hex(ink.who) .. "%2|r"))
end

-- One line near the top of the screen, the ember beside it. A new line takes the place of the old
-- one rather than stacking.
function H.show(line)
	if not strip then makeStrip() end
	local skin = NR.skin()
	local t = strip.text
	t:SetText(H.onScreen(line, skin))
	local face = K.typeOf("big", skin)
	K.setFont(t, face[1], 26, 1)
	local wide = t:GetStringWidth() or 0
	if wide > 760 then K.setFont(t, face[1], 18, 1) wide = t:GetStringWidth() or 0 end      -- a long quest name: smaller, never off the screen
	t:ClearAllPoints()
	t:SetPoint("CENTER", 20, 0)
	K.ink(t, skin.light and skin.bg or skin.title)
	t:SetShadowColor(0, 0, 0, 0.9)
	strip.dark:SetWidth(math.max(500, wide + 260))
	dress(strip, skin)
	strip.seq = (rawget(strip, "seq") or 0) + 1
	local mine = strip.seq
	strip:Show()
	K.fade(strip, 0, 1, 0.2)
	C_Timer.After(H.HOLD, function()
		if strip.seq ~= mine then return end      -- a newer line is up: it keeps the strip
		K.fade(strip, 1, 0, 0.6, function() if strip.seq == mine then strip:Hide() end end)
	end)
end

-- The moon: every line of ours wears the game's own moon raid mark.
-- In
-- party chat it is {rt5}, which the game turns into the same mark for everyone. If the
-- client can't find the picture, a plain "~" stands in so the line never shows a hole.
H.MOON_FILE = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_5"
local moon
function H.moon()
	if moon then return moon end
	moon = "|T" .. H.MOON_FILE .. ":0|t "
	local probe = UIParent and UIParent.CreateTexture and UIParent:CreateTexture(nil, "BACKGROUND")
	if probe and probe.SetTexture then
		local ok, found = pcall(probe.SetTexture, probe, H.MOON_FILE)
		if ok and found == false then moon = "~ " end
		if probe.Hide then probe:Hide() end
	end
	return moon
end

-- how it will look, for the setting: no real quest is named
function H.sample() H.say(w("Rare close by: ") .. "This is how it will look") end

function H.say(line)
	if not line then return end
	local how = NR.opt("announce")
	if how == "off" then return end
	if how == "chat" then return NR.say(line, true) end      -- ember, then "Embertrace:", then the words
	if how == "screen" then H.show(line) end
end

-- ---------------------------------------------------------------- the level banner
local function makeBanner()
	banner = CreateFrame("Frame", "WayfarerLevelBanner", UIParent)
	banner:SetSize(520, 120)
	banner:SetPoint("CENTER", UIParent, "CENTER", 0, 220)
	banner:SetFrameStrata("HIGH")
	stand(banner, 520, 190, 98)
	banner.over = K.text(banner, "head", "OVERLAY", "CENTER")
	banner.over:SetPoint("TOP", 0, -14)
	banner.num = K.text(banner, "title", "OVERLAY", "CENTER")
	banner.num:SetPoint("TOP", banner.over, "BOTTOM", 0, -2)
	banner:Hide()
end

-- "DING!" set small above the number, the number big in the title face, and the thin
-- line of light under it, as every line on the screen has.
function H.banner(level)
	if not NR.opt("levelBanner") then return end
	if not banner then makeBanner() end
	local skin = NR.skin()
	local face = K.typeOf("title", skin)
	K.setFont(banner.num, face[1], 46, 2)
	banner.num:SetText(level)
	banner.over:SetText(H.moon() .. "DING!")
	K.ink(banner.num, skin.light and skin.bg or skin.title)
	K.ink(banner.over, lit(skin.accent, skin))
	rawset(banner.over, "askShadow", 2) K.resnap()      -- a two pixel shadow, on the pixel grid
	for _, fs in ipairs({ banner.num, banner.over }) do fs:SetShadowColor(0, 0, 0, 0.95) end
	dress(banner, skin)
	banner.seq = (rawget(banner, "seq") or 0) + 1
	local mine = banner.seq
	banner:Show()
	K.fade(banner, 0, 1, 0.35)
	C_Timer.After(H.BANNER_HOLD, function()
		if banner.seq ~= mine then return end
		K.fade(banner, 1, 0, 0.9, function() if banner.seq == mine then banner:Hide() end end)
	end)
end
H.bannerFrame = function() return banner end

-- ---------------------------------------------------------------- events
-- What your group hears, in party chat, signed so they know where it came from.
-- Never in a raid, a battleground or a dungeon group made by the finder.
local function partyOK()
	if not NR.opt("announceParty") then return false end
	if not (IsInGroup and IsInGroup()) or (IsInRaid and IsInRaid()) then return false end
	if IsInGroup(LE_PARTY_CATEGORY_INSTANCE or 2) and not IsInGroup(LE_PARTY_CATEGORY_HOME or 1) then return false end
	return true
end

-- Party chat cannot carry our ember picture (only the game's own raid marks go over the wire),
-- so the orange circle, the nearest thing to an ember, stands in front of "Embertrace:".
H.PARTY_MARK = "{rt2}"
local OURS = "|c%x+|H" .. H.PREFIX .. "(%d+)|h%[(.-)%]|h|r"
local function post(line, ...)
	local CI = C_ChatInfo
	local send = (CI and CI.SendChatMessage) or SendChatMessage
	-- the game shuts chat to addons in some fights: say nothing rather than be blocked
	if not send or (CI and CI.InChatMessagingLockdown and CI.InChatMessagingLockdown()) then return false end
	return (pcall(send, line, ...))
end
function H.tellGroup(line)
	if not (line and partyOK()) then return false end
	-- party chat takes no colour codes but a link's own
	line = H.PARTY_MARK .. " Embertrace: " .. line:gsub("|cffd9e0f2(.-)|r", "%1")
	return post(line:gsub(OURS, H.nativeLink), "PARTY") or post(line:gsub(OURS, "[%2]"), "PARTY")
end

-- Find a group in one click: the card's call mark on an elite's step. One plain line
-- in the looking-for-group channel when you are in one, else the zone's General. Only ever
-- on your click, and not twice within half a minute. -> true when it went out
H.CALL_GAP = 30
local lastCall = 0
local function askChannel()
	if not GetChannelName then return nil end
	local id = GetChannelName("LookingForGroup")
	if type(id) == "number" and id > 0 then return id end
	if not GetChannelList then return nil end
	local list = { GetChannelList() }
	for i = 1, #list - 1, 3 do
		local cid, name = list[i], list[i + 1]
		if type(name) == "string" and name:find("^General") and type(cid) == "number" then return cid end
	end
	return nil
end
function H.callForGroup(q, title)
	title = title or (NR.qdb and NR.qdb.title and NR.qdb.title(q))
	if not (q and title) then return false end
	local t = GetTime and GetTime() or 0
	if t - lastCall < H.CALL_GAP and lastCall > 0 then NR.say("You asked a moment ago. Give it a little time.") return false end
	local id = askChannel()
	if not id then NR.say(NR.english and "No chat channel to ask in. Join General or Looking For Group first."
		or "I can't find the right chat channel yet when the game isn't in English. Ask for a group in chat yourself.") return false end
	if not post("Looking for more: " .. H.nativeLink(q, title), "CHANNEL", nil, id) then return false end
	lastCall = t
	return true
end

function H.toGroup(t, q)
	return t and H.tellGroup("Quest completed: " .. (q and H.link(q, t) or t)) or false
end

-- Are finished goals told in party chat right now? (Group.lua keeps its own note quiet then.)
function H.goals() return NR.opt("announceSteps") and partyOK() or false end

-- Two of you with Embertrace who kill the last boar together finish the same goal in the same
-- second: one of you says it. Copies speak in the order of their whole names, a moment apart, and one
-- that has just heard the very same goal from another keeps still. A few seconds apart they are two
-- pieces of news, and both are told.
H.TURN, H.JUST = 1.2, 2
local heard = {}        -- [line] = when a friend's Embertrace said it
local function sayGoal(line)
	if not line then return end
	line = line:gsub("|cffd9e0f2(.-)|r", "%1")
	local C, turn, at = NR.comms, 0, GetTime()
	local mine = NR.wholeName() or ""      -- (two of you may share a first name: with that alone both would speak at once)
	for _, name in ipairs(C and C.who() or {}) do if name:gsub("%-", " ") < mine then turn = turn + 1 end end
	local function go() if at - (heard[line] or -99) > H.JUST then H.tellGroup(line) end end
	if turn == 0 then go() else C_Timer.After(turn * H.TURN, go) end
end

-- Party chat, as you read it. A line signed by Embertrace, from you or a friend, gets our ember in
-- place of the orange circle, and its quest link opens our card. Pictures can't be sent, so this is
-- drawn on your side, and only those who run Embertrace see it; the others see the circle.
-- Your own line comes back from the game too, and that is the one you read.
local function signed(msg)       -- the mark may already be the game's picture
	local name, rest = msg:match("^{rt2} (%a+): (.+)$")
	if not name then name, rest = msg:match("^|T[^|]*|t (%a+): (.+)$") end
	return (name == "Embertrace" or name == "Emberpath") and rest or nil      -- (Emberpath: our old name, until 0.50.392. A friend may still have that copy)
end
function H.hear(_, _, msg, author, ...)
	if issecretvalue and (issecretvalue(msg) or issecretvalue(author)) then return false end
	local rest = type(msg) == "string" and signed(msg)
	if not rest then return false end
	rest = rest:gsub("|c[^|]*|Hquest:(%d+)[^|]*|h%[(.-)%]|h|r", function(q, t) return H.link(tonumber(q), t) end)
	local guid = select(10, ...)
	local own = type(guid) == "string" and not (issecretvalue and issecretvalue(guid)) and UnitGUID and guid == UnitGUID("player")
	if not own and type(author) == "string" and not (NR.comms and NR.comms.isMe(author)) then
		local t = GetTime()
		for k, at in pairs(heard) do if t - at > 30 then heard[k] = nil end end
		heard[rest] = t
		local q = rest:match("^Quest completed: |c%x+|H" .. H.PREFIX .. "(%d+)")
		if q and NR.group and NR.group.toldUs then NR.group.toldUs(author, tonumber(q)) end
	end
	return false, NR.chatEmber() .. " |cffe8782aEmbertrace|r: " .. rest, author, ...
end
local listen = (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter) or ChatFrame_AddMessageEventFilter
if listen then
	listen("CHAT_MSG_PARTY", H.hear)
	listen("CHAT_MSG_PARTY_LEADER", H.hear)
end

-- Clicking a quest link of ours: a small card, filled from the log and the quest data. Works
-- for a quest in your log (its objectives, how far), one you handed in, or one you have not taken.
function H.card(q, called)
	if not q then return false end
	local tip = ItemRefTooltip
	if not tip then return false end
	local rec = NR.qdb and NR.qdb.get and NR.qdb.get(q)
	local name = titleOf(q) or (rec and rec.name) or called
	if not name then return false end
	if ShowUIPanel and not (InCombatLockdown and InCombatLockdown()) then pcall(ShowUIPanel, tip) end      -- (not ours to call in a fight)
	if not (tip.IsShown and tip:IsShown()) and tip.SetOwner then tip:SetOwner(UIParent, "ANCHOR_PRESERVE") end
	tip:ClearLines()
	NR.tips.pen(tip, function(b)
		b.title(name)
		local lv = rec and rec.level
		if lv and lv > 0 then b.line(("Level %d"):format(lv)) end
		local QL = C_QuestLog
		local inLog = QL and QL.IsOnQuest and QL.IsOnQuest(q)
		if inLog then
			local ready = QL.IsComplete and QL.IsComplete(q)
			b.line(ready and "Ready to hand in" or "In your log", ready and "good" or "quiet")
			for _, o in ipairs(QL.GetQuestObjectives and QL.GetQuestObjectives(q) or {}) do
				local text = NR.tips.read(o.text)
				if text and text ~= "" then b.line(text, NR.tips.read(o.finished) and "good" or "text") end
			end
		else
			local done = QL and QL.IsQuestFlaggedCompleted and QL.IsQuestFlaggedCompleted(q)
			b.line(done and "Completed" or "Not in your log", done and "good" or "quiet")
		end
		if rec and rec.giver and rec.giver.name then b.line((rec.giver.kind == "item" and "Starts from " or "From ") .. rec.giver.name, "quiet") end
	end)
	tip:Show()
	return true
end

-- The click itself. The game tells EventRegistry about every chat link click, handing over the
-- link text; ours is answered here and every other link is left alone, no hook on the game's
-- own click code and nothing taken over. Shift-click pastes the game's own quest link into the
-- chat box, as any quest link would.
function H.click(_, link, text)
	if type(link) ~= "string" or (issecretvalue and issecretvalue(link)) then return end
	local q = tonumber(link:match("^" .. H.PREFIX .. "(%d+)"))
	if not q then return end
	local called = type(text) == "string" and not (issecretvalue and issecretvalue(text)) and text:match("%[(.-)%]|h") or nil
	local paste = (ChatFrameUtil and ChatFrameUtil.InsertLink) or ChatEdit_InsertLink
	if IsModifiedClick and IsModifiedClick("CHATLINK") and paste then
		local t = titleOf(q) or called
		if t then pcall(paste, H.nativeLink(q, t)) end
		return
	end
	H.card(q, called)
end
if EventRegistry and EventRegistry.RegisterCallback then EventRegistry:RegisterCallback("SetItemRef", H.click, H) end

-- The game names the quest that moved (QUEST_WATCH_UPDATE), so only its parts are read; every fourth
-- pass reads them all, in case it named none. Where that event never comes, each pass does.
local moved, named, passes = {}, false, 0
NR.on("QUEST_WATCH_UPDATE", function(q)
	if type(q) ~= "number" then return end
	named, moved[q] = true, 3
	local byRow = C_QuestLog and C_QuestLog.GetQuestIDForLogIndex and C_QuestLog.GetQuestIDForLogIndex(q)      -- some clients give the row, not the quest
	if byRow then moved[byRow] = 3 end
end)

-- One look at the log per batched pass, never per raw event. Two lines come out of it, for your
-- group only, each only after we saw the thing unfinished (no flood at login or /reload):
--   a quest, when all of it is done and it is ready to hand in.
-- It is still in your log then, so its link opens it.
--   a goal of a quest, when it reaches its end, once, with its final count. The last goal says
--   nothing: the quest's own line is there already.
local waiting, readySaid = {}, {}
local parts = {}        -- [quest] = { [part] = 1 seen unfinished | 2 said }
function H.objLine(q, text)
	local t = titleOf(q)
	if not t then return nil end
	text = text:gsub("|4[^;]*;", ""):gsub("\194\160", " ")      -- (the game's own grammar, for its windows only: the chat takes no such code)
	local name, need = text:match("^(.-)%s*:?%s*%d+%s*/%s*(%d+)%s*$")
	if not name then need, name = text:match("^%s*%d+%s*/%s*(%d+)%s+(.+)$") end      -- "8/8 Beak", as some clients put it
	if name and not name:find("%S") then return nil end      -- the game has yet to send the item's name: no line beats "  8/8 for"
	return w((name and name .. " " .. need .. "/" .. need or text .. " done") .. " for ") .. H.link(q, t)
end

local function scanParts(q, objs)
	local mine = parts[q]
	if not mine then mine = {} parts[q] = mine end
	local read, left, new = NR.tips.read, false, nil
	for j, o in ipairs(objs) do
		local fin = read(o.finished)
		if not fin then
			left = true
			if fin == false and mine[j] ~= 2 then mine[j] = 1 end      -- nil: the game hides it for now, so not seen
		elseif mine[j] == 1 then
			mine[j], new = 2, new or {}
			new[#new + 1] = read(o.text)
		end
	end
	if left and new then for _, text in ipairs(new) do if text ~= "" then sayGoal(H.objLine(q, text)) end end end
end

function H.scan()
	local QL = NR.questLog
	if not (QL and QL.GetNumQuestLogEntries and QL.GetInfo and QL.IsComplete) then return end
	local steps = QL.GetQuestObjectives and H.goals()
	if not steps and next(parts) then parts = {} end      -- alone, or switched off: start clean when it comes back
	passes = passes + 1
	local every = not named or passes % 4 == 0
	local inLog, done = {}, nil
	for i = 1, QL.GetNumQuestLogEntries() or 0 do
		local info = QL.GetInfo(i)
		local q = info and not info.isHeader and info.questID
		if q then
			inLog[q] = true
			if not QL.IsComplete(q) then
				waiting[q], readySaid[q] = true, nil
				if steps and (every or moved[q] or not parts[q]) then scanParts(q, QL.GetQuestObjectives(q) or {}) end
			elseif waiting[q] and not readySaid[q] then
				waiting[q], readySaid[q] = nil, true
				for j in pairs(parts[q] or {}) do parts[q][j] = 2 end      -- the last part with it: one lost later must not bring it up
				done = done or {}
				done[#done + 1] = q
			end
		end
	end
	for q, n in pairs(moved) do moved[q] = n > 1 and n - 1 or nil end      -- kept two passes more: the log can lag behind the event
	for _, q in ipairs(done or {}) do H.toGroup(titleOf(q), q) end
	for _, list in ipairs({ waiting, readySaid, parts }) do      -- handed in or dropped
		for q in pairs(list) do if not inLog[q] then list[q] = nil end end
	end
end
NR.onBatch("quests", function() pcall(H.scan) end)
-- someone joined: learn where your goals stand now, so the next one you finish is told
NR.on("GROUP_ROSTER_UPDATE", function() if not next(parts) and H.goals() then pcall(H.scan) end end)

-- once: the quest-item lines go back to their new rest, off (they were on before Dec 7). After
-- this the switch is yours again.
NR.on("PLAYER_LOGIN", function()
	NakisRoadSettings = NakisRoadSettings or {}
	local s = NakisRoadSettings
	-- once, 0.50.397: new players say nothing in party chat until they switch it on. Whoever played before goes on as they were.
	if not s.partyNews2 then
		if s.announceParty == nil and (s.quietChat1 or s.partyNews1 or s.announce) then s.announceParty = true end
		s.partyNews2 = true
	end
	if not s.quietChat1 then s.announceItems, s.quietChat1 = nil, true end
	-- once, 0.50.374: "announce" off used to keep party chat quiet too, and now only means rares. Whoever
	-- had it off goes on saying nothing to others. After this the switch is theirs again.
	if not s.partyNews1 then
		if s.announce == "off" then s.announceParty = false end
		s.partyNews1 = true
	end
end)

NR.on("PLAYER_LEVEL_UP", function(level)
	H.banner(level or ((UnitLevel("player") or 0) + 1))
end)

-- ---------------------------------------------------------------- quest items you pick up
-- A thing that starts a quest (a book, a letter, a torn page) lands in your bags: "X starts a
-- quest: Y", to your group, since a partner can often loot one too. A quest's own items say nothing
-- here: the goal's line has them ("Head of Gazz'uz 1/1 for ..."). Each item is said once a session.
-- Setting: "announceItems". Cost: one prefix check per loot line of yours, the bag look only for
-- items of the game's Quest class, and only once per item.
H.ITEM_WAIT = 0.25          -- seconds after the loot line before the bags are looked at
local QUEST_CLASS = (Enum and Enum.ItemClass and Enum.ItemClass.Questitem) or 12
local told = {}             -- itemID -> true once said this session

local function prefixOf(fmt)
	local p = type(fmt) == "string" and fmt:match("^(.-)%%") or nil
	return p and p ~= "" and p or nil
end
local selfPrefix
local function selfPrefixes()
	if selfPrefix then return selfPrefix end
	selfPrefix = {}
	for _, f in ipairs({ LOOT_ITEM_SELF or "You receive loot: %s.", LOOT_ITEM_PUSHED_SELF or "You receive item: %s.",
	                     LOOT_ITEM_SELF_MULTIPLE, LOOT_ITEM_PUSHED_SELF_MULTIPLE }) do
		local p = prefixOf(f)
		if p then selfPrefix[#selfPrefix + 1] = p end
	end
	return selfPrefix
end
H.selfPrefixes = selfPrefixes

local function classOf(id)
	local f = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
	if f then
		local ok, _, _, _, _, _, cid = pcall(f, id)
		if ok and cid then return cid end
	end
	-- Forever lacks some global item calls: NR.itemInfo goes through C_Item (12th value = class)
	local ok, r = pcall(function() return select(12, NR.itemInfo(id)) end)
	return ok and r or nil
end

-- the quest an item in your bags starts, if it starts one you don't have yet
local function startsQuest(id)
	local CT = C_Container
	if not (CT and CT.GetContainerNumSlots and CT.GetContainerItemID and CT.GetContainerItemQuestInfo) then return nil end
	for bag = 0, (NUM_BAG_SLOTS or 4) do
		for slot = 1, CT.GetContainerNumSlots(bag) or 0 do
			if CT.GetContainerItemID(bag, slot) == id then
				local info = CT.GetContainerItemQuestInfo(bag, slot)
				if info and info.questID and not info.isActive then return info.questID end
				return nil
			end
		end
	end
	return nil
end

local function questName(q)
	local t = titleOf(q)
	if t then return t end
	local D = NR.qdb
	local r = NakisRoadQuestDB and D and D.get(q)       -- only if the db is already loaded
	return r and r.name or nil
end

-- What to say for item `id` called `name`, or nil.
function H.itemLine(id, name)
	local starts = startsQuest(id)
	if not starts then return nil end
	local t = questName(starts)
	return t and (name .. w(" starts a quest: ") .. H.link(starts, t)) or (name .. w(" starts a quest"))
end

function H.onLoot(msg, ...)
	if not NR.opt("announceItems") or not partyOK() then return end
	if type(msg) ~= "string" or (issecretvalue and issecretvalue(msg)) then return end
	local mine = false
	for _, p in ipairs(selfPrefixes()) do
		if msg:sub(1, #p) == p then mine = true break end
	end
	if not mine then return end
	local id = tonumber(msg:match("|Hitem:(%d+)"))
	if not id or told[id] or classOf(id) ~= QUEST_CLASS then return end
	-- the game's own item link, in its quality colour, so it clicks too
	local name = msg:match("|h%[(.-)%]|h") or ("item " .. id)
	local shown = msg:match("(|c[^|]*|Hitem:.-|h|r)") or name
	told[id] = true
	C_Timer.After(H.ITEM_WAIT, function()
		H.tellGroup(H.itemLine(id, shown))
	end)
end
H.forget = function() told = {} end







function H.saveLoot(msg)




















end

NR.on("CHAT_MSG_LOOT", function(...) H.onLoot(...) pcall(H.saveLoot, ...) end)
