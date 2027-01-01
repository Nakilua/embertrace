-- Embertrace: the guild's notice board, the part that is always here, and nearly nothing. It listens for news of errands,
-- says hello once after login, remembers the last enemy players you met, and keeps the page's place in the book.
-- What an errand is and how it is paid lives in NakisEmber_Guild, the painted page in NakisEmber_GuildHall: both load
-- only when there is a reason to (docs/guild-hall.md).

local _, NR = ...
if NR.twin then return end
local C = NR.comms
local U = { hush = {}, heard = {}, met = {}, sent = 0 }
NR.guild = U
U.PREFIX, U.PROTO, U.TRAY, U.MET = "EMBERG", 1, 12, 5
local function CI() return C_ChatInfo or {} end
local function dark(v) return issecretvalue and issecretvalue(v) or false end      -- the game keeps it from addons just now
local function later(secs, fn, name) C_Timer.After(secs, NR.timed(fn, name)) end
local function squash(s) return (s or ""):gsub("[%s%-']", ""):lower() end
U.squash, U.dark = squash, dark
local tray = {}

-- ---------------------------------------------------------------- which guild, and the little that is held from login on
function U.key()                 -- the guild we are in, as a name for what is saved; nil: none, or the game has not said yet
	if not (IsInGuild and IsInGuild()) then return nil end
	local ok, id = pcall(C_Club and C_Club.GetGuildClubId or error)
	return ok and id and tostring(id) or nil
end
function U.mark()                -- { fp = the board's fingerprint, at = when it last heard news }, key
	local g = NR.opt("guildErrands") and U.key()
	if not g then return nil end
	NakisRoadSettings = NakisRoadSettings or {}
	local s = NakisRoadSettings
	if type(s.guilds) ~= "table" then s.guilds = {} end
	if type(s.guilds[g]) ~= "table" then s.guilds[g] = { fp = "0" } end
	return s.guilds[g], g
end
function U.own()                 -- this character's own: { on = has an errand open, hide = { [id] }, look = when the board was last read, told = { [id] } }
	NakisRoadChar = NakisRoadChar or {}
	local c = NakisRoadChar
	if type(c.guild) ~= "table" then c.guild = {} end
	return c.guild
end

-- ---------------------------------------------------------------- talking
-- -> "ok", "wait" (locked or too fast: try again), "gone" (nobody there), "no"
function U.send(line, to, logged)
	if not NR.opt("guildErrands") then return "no" end
	local ci = CI()
	if ci.InChatMessagingLockdown and ci.InChatMessagingLockdown() then return "wait" end
	local send = logged and ci.SendAddonMessageLogged or ci.SendAddonMessage
	if not send or #line > 255 then return "no" end
	local ok, r = pcall(send, U.PREFIX, line, to and "WHISPER" or "GUILD", to)
	if not ok then return "no" end
	if r == nil or r == true or r == 0 then U.sent = U.sent + 1 return "ok" end
	return (r == 3 or r == 8 or r == 11) and "wait" or r == 12 and "gone" or "no"
end

local mine, token = {}, nil      -- the ways the game has signed us, and the number our hello carries this session
function U.isMe(name)
	if name == nil then return false end
	local n, first, last = squash(name), UnitName("player")
	if mine[n] then return true end
	-- Comms.lua lets a first name alone be us. With both surnames known, another one is a guildmate who shares our first name.
	if type(name) == "string" and first and last and last ~= "" and name:find("^%S+%s+%S") and n:sub(1, #squash(first .. last)) ~= squash(first .. last) then return false end
	return C.isMe(name) or false
end
local greeted, spoke             -- the guild our hello went to, and when
function U.hello()
	local b, g = U.mark()
	greeted = g or "none"
	if not b then return end
	spoke = GetTime()
	token = token or C.b36(math.random(36 ^ 4, 36 ^ 5))
	if U.send(("%d;H;%s;%s;%s"):format(U.PROTO, b.fp, token, NR.version or "?")) == "wait" then later(30, U.hello, "Guild.lua hello") end
end
local waits, tries = false, 0
function U.greet()               -- one hello for each guild we come to, as soon as the game says which it is
	if waits then return end
	waits = true
	later((15 + math.random(10)) * 2 ^ tries, function()
		waits = false
		local _, g = U.mark()
		if not g then
			greeted = nil
			if tries < 5 and IsInGuild and IsInGuild() and NR.opt("guildErrands") then tries = tries + 1 U.greet() end      -- (not said yet: asked again, less and less often)
			return
		end
		tries = 0
		if g == greeted then return end
		if U.ready then U.board.changedGuild() end
		U.hello()
	end, "Guild.lua hello")
end
function U.switched()            -- "Errands with my guild" went on or off (Settings.lua)
	if U.ready then U.board.changedGuild() end
	U.hello()
end

-- ---------------------------------------------------------------- the two folders
local BOTH = "EmbertraceGuildHost"
local tried, hall = false, false
function U.load()                -- the errands. true when they are there
	if U.ready then return true end
	if tried then return false end
	tried = true
	NR.fetch("NakisEmber_Guild", BOTH)
	if U.begin then U.begin() end
	return U.ready and true or false
end
function U.open()                -- the painted page, and the errands with it
	if U.page then return true end
	if hall or not U.load() then return false end
	hall = true
	NR.fetch("NakisEmber_GuildHall", BOTH)
	return U.page and true or false
end

-- ---------------------------------------------------------------- listening
local coming = false
local function soon()            -- news for the board: loaded a little later, and never in a fight
	if coming then return end
	coming = true
	later(5, function()
		coming = false
		if InCombatLockdown() then return soon() end
		local t = tray
		tray = {}
		if U.load() then for _, m in ipairs(t) do U.wire.hear(m[1], m[2]) end end
	end, "Guild.lua news")
end
function U.hear(prefix, msg, ch, sender)
	if prefix ~= U.PREFIX or (ch ~= "GUILD" and ch ~= "WHISPER") or type(msg) ~= "string" or type(sender) ~= "string" or dark(msg) or dark(sender) or #msg > 255 then return end
	local b = U.mark()
	if not b then return end
	local proto, kind, rest = msg:match("^(%w+);(%u);?(.*)$")
	proto = kind and C.num(proto, 1000)
	if not proto then return end
	if proto ~= U.PROTO then U.newer = proto > U.PROTO or U.newer return end      -- (a newer language: the page says so once)
	local who = squash(sender)
	if kind == "H" then
		local fp, tok = rest:match("^(%w+);(%w+)")
		-- our own hello coming back tells how the game signs us; only for our own first name, or a copy that repeats our number would become "us"
		local first = squash((UnitName("player")))
		if tok and tok == token and first ~= "" and who:sub(1, #first) == first then mine[who] = true return end
		if not fp or U.isMe(sender) then return end
		U.heard[who], b.mate = GetTime(), true      -- (b.mate: somebody in this guild has Embertrace too)
		if fp == b.fp then return end
		U.hush[who] = nil
		return later(math.random() * 8 + ((not spoke or GetTime() - spoke < 40) and 10 or 0), function()      -- (only just here ourselves: whoever was on before us knows more)
			if not U.hush[who] and not InCombatLockdown() and U.load() then U.wire.offer(sender) end
		end, "Guild.lua answer")
	end
	if U.isMe(sender) then return end
	U.heard[who], b.mate = GetTime(), true
	if kind == "O" then U.hush[squash(rest)] = true if not U.isMe(rest) then return end end
	if U.ready then return U.wire.hear(msg, sender) end
	if #tray < U.TRAY then tray[#tray + 1] = { msg, sender } else b.fp = "0" end      -- (too much to hold: the next hello asks for all of it)
	soon()
end

-- ---------------------------------------------------------------- the enemy players you met: only those can be hunted, never a typed name
-- { guid, name, class (its number), race (its number), level, map, x, y, at }, the newest first; kept until you log out
function U.meet(unit)
	unit = unit or "target"
	if not (UnitIsPlayer and UnitIsPlayer(unit)) or not U.mark() or (IsInInstance and IsInInstance()) then return nil end
	local side, ours, guid, name, last = UnitFactionGroup(unit), UnitFactionGroup("player"), UnitGUID(unit), UnitName(unit)
	if dark(side) or dark(guid) or dark(name) or not guid or not name then return nil end
	if not ((side == "Alliance" or side == "Horde") and (ours == "Alliance" or ours == "Horde") and side ~= ours) then return nil end
	if type(last) == "string" and not dark(last) and last ~= "" then name = name .. " " .. last end
	local _, _, class = UnitClass(unit)
	local _, _, race = UnitRace(unit)
	local map = C_Map.GetBestMapForUnit("player")
	local at = map and C_Map.GetPlayerMapPosition(map, "player")
	local x, y = 50, 50
	if at and at.GetXY then x, y = at:GetXY() x, y = (x or 0.5) * 100, (y or 0.5) * 100 end
	local m = { guid = guid, name = name, class = class, race = race, level = UnitLevel(unit) or 0, map = map, x = x, y = y, at = (GetServerTime and GetServerTime()) or (time and time()) or 0 }
	if dark(m.class) or dark(m.race) or dark(m.level) then return nil end
	for i = #U.met, 1, -1 do if U.met[i].guid == guid then table.remove(U.met, i) end end
	table.insert(U.met, 1, m)
	U.met[U.MET + 1] = nil
	return m
end

-- ---------------------------------------------------------------- the page's place in the book
local page = { label = "Guild", title = "Guild", still = true }
function page.build(p)
	if U.open() then return U.page.build(p, page) end
	p.note:SetWordWrap(true)
	p.note:SetText(NR.gone("NakisEmber_Guild") or NR.gone("NakisEmber_GuildHall") or "The Guild page didn't load. Put every NakisEmber folder in AddOns again, then start the game again.")
end
for _, k in ipairs({ "layout", "opened", "style", "draw", "focus" }) do
	page[k] = function(...) if U.page and U.page[k] then return U.page[k](...) end end
end
NR.book.add("guild", page)
function U.cardLine() return U.ready and U.track and U.track.line() or nil end      -- (Wants.lua asks on every draw of the card)

if CI().RegisterAddonMessagePrefix then pcall(CI().RegisterAddonMessagePrefix, U.PREFIX) end
NR.on("CHAT_MSG_ADDON", U.hear)
NR.on("CHAT_MSG_ADDON_LOGGED", U.hear)
NR.on("PLAYER_TARGET_CHANGED", function() U.meet() end)
NR.on("PLAYER_GUILD_UPDATE", function(unit) if unit ~= "player" then return end if U.ready then U.board.changedGuild() end tries = 0 U.greet() end)
NR.on("PLAYER_LOGIN", function()
	U.greet()
	local function errands()
		if U.ready or not ((U.own().on or type(U.own().plan) == "table" and next(U.own().plan)) and U.mark()) then return end
		if InCombatLockdown() then return later(10, errands, "Guild.lua errands") end
		U.load()
	end
	later(20, errands, "Guild.lua errands")
end)
