-- People.lua: guildmates. Who is who (Forever's names have a surname, and the game doesn't spell them the same way
-- everywhere), who is on, and who may let the guild bank pay. The guild's list is only read while the page is open.
local NR = _G.EmbertraceGuildHost
if not NR then return end
local U = NR.guild
local M = { known = {} }            -- [squashed name] = { on = true/false, rank = 1 (guild master) and up, zone }, only of people on the board
U.people = M
local squash, dark = U.squash, U.dark

function M.me()
	local first, last = UnitName("player")
	return last and last ~= "" and first .. " " .. last or first or "?"
end
-- "yes", "maybe" (one side has only the first name), or nil
function M.same(a, b)
	if not (a and b) or dark(a) or dark(b) then return nil end
	if squash(a) == squash(b) then return "yes" end
	local fa, fb = a:match("^[^%s%-]+"), b:match("^[^%s%-]+")
	if fa and fb and squash(fa) == squash(fb) and (fa == a or fb == b) then return "maybe" end
end
-- What a note calls somebody: the first name. Two on the board with the same one: both in full.
function M.short(name)
	local first = name and name:match("^[^%s%-]+") or name or "Somebody"
	for _, who in ipairs(U.board.names()) do
		if who:match("^[^%s%-]+") == first and squash(who) ~= squash(name) then return name end
	end
	return first
end
function M.member(name)
	local f = C_GuildInfo and C_GuildInfo.MemberExistsByName
	if not f then return true end
	return f(name) and true or false
end
function M.on(name)                 -- true: on now; false: not; nil: we can't tell
	if U.isMe(name) then return true end
	local at, k = U.heard[squash(name)], M.known[squash(name)]
	if at and GetTime() - at < 600 then return true end
	if k then return k.on end
end

-- ---------------------------------------------------------------- the guild's list, once when the page opens and then at most every ten seconds
local asked, read, swept, ids = nil, nil, nil, {}
function M.look()
	if C_GuildInfo and C_GuildInfo.GuildRoster and (not asked or GetTime() - asked > 10) then asked = GetTime() pcall(C_GuildInfo.GuildRoster) end
end
-- The real game keeps its guild list in the club (its own guild window reads it there). The old call stands behind it.
-- club(want): the people asked for, by their ids once we have those, so a guild of 800 isn't leafed through every time.
local HERE = { [1] = true, [4] = true, [5] = true }      -- Enum.ClubMemberPresence: online, away, busy (2 is the phone app: not in the game)
local function club(want)
	local guild = C_Club.GetGuildClubId()
	if not guild then return end
	local new, left = {}, false
	local function note(id)
		local m = C_Club.GetMemberInfo(guild, id)
		local name = m and m.name
		if not name or dark(name) then return end
		local k = squash(Ambiguate and Ambiguate(name, "guild") or name)
		if not want[k] then return end
		ids[k] = id
		local at, zone = m.presence, m.zone
		if dark(at) or dark(m.guildRankOrder) then return end
		new[k] = { on = HERE[at] or false, rank = m.guildRankOrder or 10, zone = zone and not dark(zone) and zone ~= "" and zone or nil }
	end
	for k in pairs(want) do
		if ids[k] then note(ids[k]) end
		if not new[k] then left = true end
	end
	if left and not (swept and GetTime() - swept < 60) then      -- somebody new on the board, or somebody who left: the whole list, at most once a minute
		swept = GetTime()
		for _, id in ipairs(C_Club.GetClubMembers(guild) or {}) do note(id) end
	end
	return new
end
local function roster(want)
	local n = GetNumGuildMembers() or 0
	if n == 0 then return end
	local new = {}
	for i = 1, n do
		local name, _, rank, _, _, zone, _, _, on = GetGuildRosterInfo(i)
		if name and not dark(name) then
			local k = squash(Ambiguate and Ambiguate(name, "guild") or name)
			if want[k] then new[k] = { on = on and true or false, rank = (rank or 9) + 1, zone = not dark(zone) and zone ~= "" and zone or nil } end
		end
	end
	return new
end
function M.read()
	local new = C_Club and C_Club.GetMemberInfo and C_Club.GetClubMembers and C_Club.GetGuildClubId and true
	local old = GetNumGuildMembers and GetGuildRosterInfo and true
	if not (new or old) or read and GetTime() - read < 10 then return false end
	local want = {}
	for _, who in ipairs(U.board.names()) do want[squash(who)] = true end
	if not next(want) then return false end
	local ok, got = pcall(new and club or roster, want)
	if not (ok and got) and new and old then ok, got = pcall(roster, want) end
	if not (ok and got) then return false end
	read = GetTime()
	M.known = got
	return true
end
NR.on("GUILD_ROSTER_UPDATE", function() if U.page and NR.book.isOpen("guild") and M.read() then U.board.told() end end)

-- ---------------------------------------------------------------- rights: true, false, or nil when the game doesn't say
local GOLD, OFFICER = 16, 4         -- places in the game's own list of what a rank may do: take gold out, write in officer chat
local function flag(name, n)
	local k = M.known[squash(name)]
	if not k then return nil end
	if k.rank == 1 then return true end
	local f = C_GuildInfo and C_GuildInfo.GuildControlGetRankFlags
	local ok, t = pcall(f or error, k.rank)
	if ok and type(t) == "table" and t[n] ~= nil then return t[n] and true or false end
end
function M.mayPay(name)             -- may this person take gold out of the guild bank?
	if not name or U.isMe(name) then
		if IsGuildLeader and IsGuildLeader() then return true end
		return CanWithdrawGuildBankMoney and CanWithdrawGuildBankMoney() and true or false
	end
	return flag(name, GOLD)
end
function M.mayTidy(name)            -- may this person take somebody else's note down?
	if not name or U.isMe(name) then
		return (IsGuildLeader and IsGuildLeader() or C_GuildInfo and C_GuildInfo.IsGuildOfficer and C_GuildInfo.IsGuildOfficer()) and true or false
	end
	local a, b = flag(name, OFFICER), flag(name, GOLD)
	if a or b then return true end
	if a == nil and b == nil then return nil end
	return false
end
function M.selfFound() local ok, v = pcall(C_PlayerInfo and C_PlayerInfo.IsSelfFoundActive or error) return ok and v and true or false end      -- can't trade, post letters or use the bank
function M.hardcore() local ok, v = pcall(C_GameRules and C_GameRules.IsHardcoreActive or error) return ok and v and true or false end
function M.trial() local ok, v = pcall(IsTrialAccount or error) return ok and v and true or false end                                             -- can't send messages
function M.zone(name)               -- where the guild's list last saw them, while they are on
	local k = name and M.known[squash(name)]
	return k and k.on and k.zone or nil
end
