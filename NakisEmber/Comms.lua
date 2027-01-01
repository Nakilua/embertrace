-- Embertrace: how copies of Embertrace in one group talk to each other. Nothing you see; the
-- group features stand on it.
--
--   one prefix, WAYF, on the group's own channel (party, raid or instance)
--   one line per message, never over 250 bytes:   <proto>;<type>;<seq>;<field>;<field>...
--   numbers in base 36, short tokens only; never anything that gets run
--   our own speed limit under the game's: 5 at once, one more every 2 seconds, and only
--   the newest state of a thing waits in the queue (a step that changed twice goes once)
--   each sender numbers what it sends; a gap, a stranger, or a reload asks for one
--   snapshot, which is how a late joiner catches up too
--
--   C.on(type, fn(sender, fields, peer))     hear one kind of message
--   C.send(type, fields, key)                say something (key: newest-wins slot in the queue)
--   C.snapshot(fn() -> { {type, fields}, ... })   what we say when someone asks to catch up
--   C.peers[name] = { version, proto, seen, seq }  who in the group runs Embertrace

local _, NR = ...
if NR.twin then return end
local C = { peers = {}, handlers = {}, snaps = {}, hellos = {} }
NR.comms = C

C.PREFIX, C.PROTO = "WAYF", 1     -- (from the addon's first name, Wayfarer: copies only hear each other while it stays the same)
C.MAX = 250                       -- bytes in one message (the game takes 255)
C.BURST, C.REFILL = 5, 2          -- our bucket: 5 at once, one more every 2 seconds
C.HEARTBEAT, C.STALE = 60, 180    -- say hello this often while grouped; forget a quiet peer after this
C.FIELDS = 24                     -- never take more fields than this from anyone
C.PEERS = 40                      -- nor keep more peers than this

local function now() return GetTime and GetTime() or 0 end
local function ci() return C_ChatInfo or {} end

-- ---------------------------------------------------------------- numbers and words
local DIGITS = "0123456789abcdefghijklmnopqrstuvwxyz"
function C.b36(n)
	n = math.floor(tonumber(n) or 0)
	if n < 0 then return "-" .. C.b36(-n) end
	if n < 36 then return DIGITS:sub(n + 1, n + 1) end
	local out = ""
	while n > 0 do
		local d = n % 36
		out = DIGITS:sub(d + 1, d + 1) .. out
		n = math.floor(n / 36)
	end
	return out
end
-- A base-36 field back to a number, or nil; and never past `hi` (default a billion).
function C.num(s, hi)
	if type(s) ~= "string" or #s == 0 or #s > 8 or not s:match("^%-?[0-9a-z]+$") then return nil end
	-- the sign read apart: the game's Lua reads "-2s" in base 36 as a huge number, not -100
	local neg = s:sub(1, 1) == "-"
	local v = tonumber(neg and s:sub(2) or s, 36)
	if not v then return nil end
	if neg then v = -v end
	if math.abs(v) > (hi or 1e9) then return nil end
	return v
end
-- A short word as a field: no separators, no escape codes, no more than `n` letters.
function C.word(s, n)
	s = tostring(s or ""):gsub("[;|\n\r%c]", "")
	return s:sub(1, n or 24)
end

-- ---------------------------------------------------------------- where the group is
local function channel()
	if IsInRaid and IsInRaid() then
		if IsInGroup and IsInGroup(LE_PARTY_CATEGORY_INSTANCE or 2) and not IsInGroup(LE_PARTY_CATEGORY_HOME or 1) then return "INSTANCE_CHAT" end
		return "RAID"
	end
	if IsInGroup and IsInGroup() then
		if IsInGroup(LE_PARTY_CATEGORY_INSTANCE or 2) and not IsInGroup(LE_PARTY_CATEGORY_HOME or 1) then return "INSTANCE_CHAT" end
		return "PARTY"
	end
end
C.channel = channel
-- Where we may speak: nowhere while "Notes about your group's quests" is off. Hearing goes on.
local function open() return NR.opt("groupNotes") ~= false and channel() end

local function me()
	if not UnitName then return nil end
	return UnitName("player")                 -- Forever: the first name alone, then perhaps the surname
end
-- Is this sender us? The party channel hands our own messages back to us, and Ambiguate does
-- not always take our realm off.
-- So the name is read apart from any realm, the realm compared loosely.
local function squash(s) return (s or ""):gsub("[%s%-']", ""):lower() end
local mineToo = {}         -- [squashed name] = true: other ways the game has written us as a sender
local function isMe(sender)
	local mine, last = me()
	if not (mine and sender) then return false end
	if mineToo[squash(sender)] then return true end
	-- our own news came back as a friend's. Forever signs a message with first name and
	-- surname, while UnitName gives us the first name: read the surname wherever the game has it.
	if last and last ~= "" and squash(sender) == squash(mine .. last) then return true end
	local N = NameUtil
	local ok, full = pcall(N and N.GetUnmodifiedUnitFullName or error, "player")
	if ok and type(full) == "string" and full ~= "" and squash(sender) == squash(full) then return true end
	local base, realm = sender:match("^([^%-%s]+)[%-%s]*(.*)$")
	-- Forever names can carry a surname, which the realm split above cuts
	-- off: the whole sender squashed is us, or us with our realm after
	local whole, sm = squash(sender), squash(mine)
	if whole == sm then return true end
	if not base or base ~= mine then
		local here = (GetNormalizedRealmName and GetNormalizedRealmName()) or (GetRealmName and GetRealmName())
		return here ~= nil and whole == sm .. squash(here)
	end
	if realm == "" then return true end
	local here = (GetNormalizedRealmName and GetNormalizedRealmName()) or (GetRealmName and GetRealmName())
	return not here or squash(here) == squash(realm)
end
C.isMe = isMe
-- And where no call tells: the party channel hands our own hello back to us. It carries a number made
-- up this session, so whoever signed it is us, and a friend with our first name never is.
local token
local function isEcho(line, sender)
	if not (token and sender and line:match("^%w+;H;%w+;[^;]*;[^;]*;(%w+)") == token) then return false end
	mineToo[squash(sender)] = true
	for name in pairs(C.peers) do if isMe(name) then C.peers[name] = nil end end
	return true
end
local function short(name)
	if not name then return nil end
	if Ambiguate then return Ambiguate(name, "none") end
	return (name:gsub("%-.*$", ""))
end
local function inGroup(name)
	if UnitInParty and UnitInParty(name) then return true end
	if UnitInRaid and UnitInRaid(name) then return true end
	return false
end

-- ---------------------------------------------------------------- sending
local queue, order = {}, {}      -- [key] = line; order = keys, oldest first
local tokens, filled = C.BURST, nil
local seq = 0
local pumping = false
C.sent, C.dropped = 0, 0

local function refill()
	local t = now()
	if not filled then filled = t end
	local add = math.floor((t - filled) / C.REFILL)
	if add > 0 then
		tokens = math.min(C.BURST, tokens + add)
		filled = filled + add * C.REFILL
	end
	if tokens >= C.BURST then filled = t end
end

local SENT_OK = { [0] = true }    -- Enum.SendAddonMessageResult.Success; nil / true from older clients
local function raw(line, ch)
	local send = ci().SendAddonMessage or SendAddonMessage
	if not send then return "none" end
	local ok, r = pcall(send, C.PREFIX, line, ch)
	if not ok then return "error" end
	if r == nil or r == true or SENT_OK[r] then return "ok" end
	if r == 3 then return "throttled" end           -- AddonMessageThrottle: dropped by the game
	if r == 11 then return "locked" end             -- AddOnMessageLockdown (an encounter, Midnight rules)
	return "refused"
end

local pump
local function later(secs)
	if pumping then return end
	pumping = true
	C_Timer.After(secs, function() pumping = false pump() end)
end

pump = function()
	if #order == 0 then return end
	local ch = open()
	if not ch then
		for k in pairs(queue) do queue[k] = nil end
		for i = #order, 1, -1 do order[i] = nil end
		return
	end
	if ci().InChatMessagingLockdown and ci().InChatMessagingLockdown() then return later(10) end
	refill()
	while tokens > 0 and #order > 0 do
		local key = order[1]
		local q = queue[key]
		-- numbered as it leaves, so a message the queue replaced never shows up as a gap
		local line = q[1] .. ";" .. C.b36(seq + 1) .. q[2]
		local r = raw(line, ch)
		if r == "throttled" or r == "locked" then return later(r == "locked" and 10 or 3) end
		table.remove(order, 1)
		queue[key] = nil
		tokens = tokens - 1
		seq = seq + 1
		if r == "ok" then C.sent = C.sent + 1 else C.dropped = C.dropped + 1 end
	end
	if #order > 0 then later(C.REFILL) end
end
C.pump = pump

-- Says `kind` with `fields` (numbers go out in base 36). `key` names a slot in the queue:
-- a newer message with the same key replaces one still waiting. Returns false when there is
-- no group to say it to, or the line would be too long.
function C.send(kind, fields, key)
	if not open() then return false end
	local head = C.b36(C.PROTO) .. ";" .. C.word(kind, 2)
	local parts = {}
	for _, f in ipairs(fields or {}) do
		parts[#parts + 1] = ";" .. (type(f) == "number" and C.b36(f) or C.word(f))
	end
	local body = table.concat(parts)
	if #head + 7 + #body > C.MAX then return false end      -- room for a number up to 36^6
	C.n = (C.n or 0) + 1
	key = key or (kind .. ":" .. C.n)
	if not queue[key] then order[#order + 1] = key end
	queue[key] = { head, body }
	pump()
	return true
end

-- ---------------------------------------------------------------- hearing
function C.on(kind, fn) C.handlers[kind] = fn end
-- Hear every hello (after its fields are kept on the peer): fn(sender, peer)
function C.onHello(fn) C.hellos[#C.hellos + 1] = fn end
function C.snapshot(fn) C.snaps[#C.snaps + 1] = fn end

local told = false
local function peerOf(name)
	local p = C.peers[name]
	if p then return p end
	local n = 0
	for _ in pairs(C.peers) do n = n + 1 end
	if n >= C.PEERS then return nil end
	p = { seen = now(), seq = nil }
	C.peers[name] = p
	return p
end

-- One message from the wire. Everything about it is checked before anything is believed.
function C.hear(prefix, msg, ch, sender)
	if prefix ~= C.PREFIX or type(msg) ~= "string" or #msg > 255 then return end
	if isMe(sender) or isEcho(msg, sender) then return end
	local name = short(sender)
	if not name or name == me() or isMe(name) then return end
	if not inGroup(name) then return end
	local f, n = {}, 0
	for part in (msg .. ";"):gmatch("([^;]*);") do
		n = n + 1
		if n > C.FIELDS + 3 then return end
		f[n] = part
	end
	local proto, kind, s = C.num(f[1], 1000), f[2], C.num(f[3])
	if not (proto and kind and s) or not kind:match("^%a%a?$") then return end
	if proto ~= C.PROTO then
		if proto > C.PROTO and not told then
			told = true
			NR.say(("%s has a newer version of Embertrace. Update yours, and you two can see each other's quests again."):format(name))
		end
		return
	end
	local p = peerOf(name)
	if not p then return end
	local gap = p.seq and s > p.seq + 1
	local stranger = p.seq == nil
	p.seq, p.seen = s, now()
	local fields = {}
	for i = 4, n do fields[#fields + 1] = f[i] end
	if kind == "H" then
		p.proto, p.version = proto, C.word(fields[1], 12)
		p.level = C.num(fields[2], 100) or p.level          -- 0.50.166: older copies send no level
		p.title = NR.embers and NR.embers.titleOf(fields[4]) or nil          -- the title they wear (a key; the words are ours)
	elseif kind == "R" then
		C.catchUp()
	end
	local fn = C.handlers[kind]
	if fn then
		local ok, err = pcall(fn, name, fields, p)
		if not ok then C.lastError = err end
	end
	if kind == "H" then
		for _, h in ipairs(C.hellos) do
			local ok, err = pcall(h, name, p)
			if not ok then C.lastError = err end
		end
	end
	-- missed something, or never heard from them before: ask once for the whole picture
	if (gap or stranger) and kind ~= "R" and kind ~= "S" then C.send("R", {}, "ask") end
end

-- ---------------------------------------------------------------- hellos
-- Every hello goes through here: our version, our level (0.50.166, for the party card) and the key of the title we wear.
-- Never twice in C.HELLO_GAP seconds: one more is sent when the gap is up, so the last level
-- said is never an old one.
C.HELLO_GAP = 10
local lastHello, trailing, myLevel = nil, false, nil
function C.hello()
	if not open() then return false end
	local t = now()
	if lastHello and t - lastHello < C.HELLO_GAP then
		if not trailing then
			trailing = true
			C_Timer.After(C.HELLO_GAP - (t - lastHello), function() trailing = false C.hello() end)
		end
		return true
	end
	lastHello = t
	local lvl = math.max(myLevel or 0, UnitLevel and UnitLevel("player") or 0)
	token = token or C.b36(math.random(36 ^ 4, 36 ^ 5))
	local worn = NR.embers and NR.embers.worn("title")
	return C.send("H", { NR.version or "?", lvl, token, worn and worn.key or nil }, "hello")
end

-- Someone asked to catch up: say everything the snapshot providers have to say.
function C.catchUp()
	C.hello()
	for _, fn in ipairs(C.snaps) do
		local ok, list = pcall(fn)
		if ok and type(list) == "table" then
			for _, m in ipairs(list) do C.send(m[1], m[2], m[3]) end
		end
	end
end

-- Who in the group runs Embertrace right now (forgets the quiet ones).
function C.who()
	local out, t = {}, now()
	for name, p in pairs(C.peers) do
		if t - p.seen > C.STALE or not inGroup(name) then C.peers[name] = nil
		else out[#out + 1] = name end
	end
	table.sort(out)
	return out
end

local beating = false
local function beat()
	if not channel() then beating = false return end
	C.hello()
	C_Timer.After(C.HEARTBEAT, beat)
end

local function grouped()
	C.who()
	if channel() and not beating then
		beating = true
		C.hello()                   -- joining: tell them we're here (first: it tells us how the game signs us)
		C.send("R", {}, "ask")      -- and ask what they have
		C_Timer.After(C.HEARTBEAT, beat)
	end
end

if ci().RegisterAddonMessagePrefix then pcall(ci().RegisterAddonMessagePrefix, C.PREFIX)
elseif RegisterAddonMessagePrefix then pcall(RegisterAddonMessagePrefix, C.PREFIX) end
NR.on("CHAT_MSG_ADDON", C.hear)
NR.on("GROUP_ROSTER_UPDATE", grouped)
NR.on("PLAYER_ENTERING_WORLD", grouped)
NR.on("PLAYER_LEVEL_UP", function(level)
	myLevel = tonumber(level) or myLevel       -- the event knows the new level before UnitLevel does
	C.hello()
end)
