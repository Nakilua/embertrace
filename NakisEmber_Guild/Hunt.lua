-- Hunt.lua: the hunt: did this player just win against the one a guildmate asked for? And who did that to you.
--
-- Two things in the game speak of it. PARTY_KILL gives the numbers of the winner and the loser: that is the witness. The honor
-- line in chat ("Maren dies ...") only has a name and also comes for a kill you merely helped with, so it counts when nothing
-- said that somebody else landed the last blow. The combat log is closed to addons and never asked. Whatever the game keeps
-- secret is left alone: then nothing is said, and the player can still tell the asker by hand ("Tell Edda you won").
local NR = _G.EmbertraceGuildHost
if not NR then return end
local U = NR.guild
local H = {}
U.hunt = H
local dark = U.dark
H.WAIT, H.FRESH = 1.5, 600           -- seconds the honor line waits for a better witness; how lately you must have looked at somebody the line only half names

-- The hunts this player is on: { [the enemy's number] = { [note's id] = their name } }. Track.lua hands it in whenever the board changes.
local after = {}
function H.after(list) after = list or {} end

local function outside() return not (IsInInstance and IsInInstance()) end      -- battlegrounds are a crowd, and names are hidden there
local function told(id) local t = U.own().told return t and t[id] end
-- Did the game itself see this player beat exactly that one? Kept with what was told about the note, so a reload doesn't forget it.
function H.won(id) local t = told(id) return type(t) == "table" and t.won and true or false end
local function win(guid)
	local ids = after[guid]
	if not ids then return end
	local own = U.own()
	own.told = type(own.told) == "table" and own.told or {}
	local new = false
	for id in pairs(ids) do
		if not H.won(id) then
			own.told[id] = type(own.told[id]) == "table" and own.told[id] or {}
			own.told[id].won, new = true, true
			if U.track and U.track.won then U.track.won(id) end
		end
	end
	if new and U.board then U.board.told() end      -- the open note has another button now
end

local other = {}                     -- [number] = when somebody else's last blow was seen
NR.on("PARTY_KILL", function(killer, fallen)
	if not next(after) or fallen == nil or dark(fallen) or not after[fallen] or not outside() then return end
	if killer == nil or dark(killer) then return end      -- we can't tell whose blow it was
	if killer == UnitGUID("player") or UnitGUID("pet") and killer == UnitGUID("pet") then return win(fallen) end
	if type(killer) == "string" and killer:find("^Player%-") then other[fallen] = GetTime() end      -- (a totem or a trap is nobody's name: the honor line decides)
end)

-- The game's own words for it, turned into something to read them with, in any language and any order of its blanks
local function pattern(text)
	if type(text) ~= "string" then return nil end
	local n = 0
	text = text:gsub("%%(%d*)%$?([sd])", function(i, kind) n = n + 1 return (tonumber(i) or n) == 1 and "\1" or kind == "d" and "\2" or "\3" end)
	if not text:find("\1", 1, true) then return nil end
	return "^" .. text:gsub("[%^%$%(%)%.%[%]%*%+%-%?%%]", "%%%0"):gsub("\1", "(.-)"):gsub("\2", "[%%d%%.,]+"):gsub("\3", ".-")
end
local says
local function named(msg)            -- who fell, by the honor line
	says = says or { pattern(COMBATLOG_HONORGAIN) or false, pattern(COMBATLOG_HONORGAIN_NO_RANK) or false }
	for i = 1, 2 do local who = says[i] and msg:match(says[i]) if who and who ~= "" then return who end end
end
local function lately(guid)
	for _, m in ipairs(U.met) do if m.guid == guid then return U.board.now() - (m.at or 0) < H.FRESH end end
	return false
end
NR.on("CHAT_MSG_COMBAT_HONOR_GAIN", function(msg)
	if not next(after) or type(msg) ~= "string" or dark(msg) or not outside() then return end
	local who = named(msg)
	if not who then return end
	local hit, more
	for guid, ids in pairs(after) do
		local _, name = next(ids)
		local same = U.people.same(who, name)
		if same == "yes" then hit, more = guid, false break end
		if same == "maybe" and lately(guid) then hit, more = guid, hit ~= nil end
	end
	if not hit or more then return end      -- (two with that name: we don't guess)
	C_Timer.After(H.WAIT, NR.timed(function() if not (other[hit] and GetTime() - other[hit] < 10) then win(hit) end end, "Hunt.lua honor line"))
end)

-- ---------------------------------------------------------------- who did that to you, for the form
local fell                           -- where and when this player last died
local function spot()
	local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
	local at = map and C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(map, "player")
	local x, y
	if at and at.GetXY then x, y = at:GetXY() end
	if dark(x) or dark(y) then x, y = nil, nil end
	return { map = map, x = (tonumber(x) or 0.5) * 100, y = (tonumber(y) or 0.5) * 100, at = U.board.now() }
end
NR.on("PLAYER_DEAD", function() if outside() then fell = spot() else fell = nil end end)
-- Somebody who hit you from behind was never your target, but the game may still know them by their number.
local function known(guid)
	local I = C_CreatureInfo
	if not (GetPlayerInfoByGUID and I and I.GetRaceInfo and I.GetFactionInfo and I.GetClassInfo and fell) then return nil end
	local ok, _, class, _, race, _, name, _, level = pcall(GetPlayerInfoByGUID, guid)
	if not ok or dark(class) or dark(race) or dark(name) or type(name) ~= "string" or name == "" then return nil end
	local ours, r, c = UnitFactionGroup("player"), nil, nil
	for i = 1, 100 do                -- (Skyborne have a number for each side, so the side is asked first)
		local t = I.GetRaceInfo(i)
		if t and t.clientFileString == race then
			local f = I.GetFactionInfo(i)
			if f and (f.groupTag == "Alliance" or f.groupTag == "Horde") then if f.groupTag == ours then r = nil break end r = r or i end
		end
	end
	if not r then return nil end     -- our own side, or both, or nobody knows: not somebody to hunt
	for i = 1, 13 do local t = I.GetClassInfo(i) if t and t.classFile == class then c = i break end end
	return { guid = guid, name = name, class = c, race = r, level = not dark(level) and tonumber(level) or 0, map = fell.map, x = fell.x, y = fell.y, at = fell.at }
end
-- The enemy players who likely did it, who killed you last in front (killed = true), then whoever you had as a target. Each one is
-- as U.met has them, so it goes straight into B.foeLine. {} when the game says nothing.
function H.dead()
	local out, seen = {}, {}
	local function add(m, killed) if m and not seen[m.guid] and #out < U.MET then seen[m.guid] = true m.killed = killed or nil out[#out + 1] = m end end
	local R = C_DeathRecap
	local ok, list = pcall(fell and R and R.GetRecapEvents or error)
	if ok and type(list) == "table" and not dark(list) then
		for i = 1, #list do
			local e = list[i]
			if type(e) == "table" then
				local guid, name = e.sourceGUID, e.sourceName
				if dark(guid) or type(guid) ~= "string" then guid = nil end
				if dark(name) or type(name) ~= "string" then name = nil end
				local met, twice
				for _, m in ipairs(U.met) do
					if guid and m.guid == guid then met, twice = m, false break end
					if not guid and name and U.people.same(name, m.name) then met, twice = m, met ~= nil end
				end
				if met and not twice then add(met, true) elseif guid and guid:find("^Player%-") then add(known(guid), true) end
			end
		end
	end
	for _, m in ipairs(U.met) do add(m) end
	return out
end
