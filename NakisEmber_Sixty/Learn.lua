-- Embertrace Level 60: what it learns from your own play at 60.
-- Small and bounded, kept with the character, loaded only at 60 with the rest of this folder:
--   coins: what each dungeon you can't count boss by boss paid you, your best of the last three days
--     (a half run pays little, so one day is not what it pays). NakisRoadChar.sixtyCoinsPast[map] = { n, n, n }
--   standing: how fast you gain it, by time played (gathering counts too; a break of more than an
--     hour counts as an hour). NakisRoadChar.sixtyRep[faction] = { a = { secs, points }, m = { secs, points } }
--   "Not now": a goal put aside three times is offered once to come off your list (a button on its
--     page and one line in chat); ticking it again brings it back. NakisRoadChar.sixtyAside[key] = count
local NR = _G.EmbertraceSixtyHost
if not NR then return end
local X = NR.sixty
local L = {}
NR.sixtyLearn = L

L.DAYS = 3
L.GAP = 3600            -- seconds: the most one stretch between two looks counts
L.MIN = 1800            -- seconds played before a pace is said
L.SPAN = 10 * 3600      -- what a pace looks back over, about
L.ASIDE = 3

local function char() return type(NakisRoadChar) == "table" and NakisRoadChar or nil end
local function now() return GetTime and GetTime() or 0 end

-- ---------------------------------------------------------------- coins
-- A day is over (Sixty.lua hands over the old one as the new one starts): keep what each dungeon gave.
function L.dayDone(t)
	local c = char()
	if not (c and type(t) == "table" and type(t.by) == "table") then return end
	local past = type(c.sixtyCoinsPast) == "table" and c.sixtyCoinsPast or {}
	c.sixtyCoinsPast = past
	for map, n in pairs(t.by) do
		if type(map) == "number" and map > 0 and type(n) == "number" and n > 0 then
			local list = type(past[map]) == "table" and past[map] or {}
			past[map] = list
			table.insert(list, 1, n)
			while #list > L.DAYS do table.remove(list) end
		end
	end
end
-- Your best of the last few days in this dungeon, or nil.
function L.coins(map)
	local c = char()
	local list = c and type(c.sixtyCoinsPast) == "table" and c.sixtyCoinsPast[map]
	if type(list) ~= "table" or #list == 0 then return nil end
	local best = 0
	for _, n in ipairs(list) do if n > best then best = n end end
	return best > 0 and best or nil
end

-- ---------------------------------------------------------------- standing
-- Time played on this character, as far as we have watched (saved as it goes).
local last
function L.played()
	local c = char()
	if not c then return 0 end
	local t = now()
	if last then c.sixtyPlayed = (c.sixtyPlayed or 0) + math.max(0, math.min(t - last, L.GAP)) end
	last = t
	return c.sixtyPlayed or 0
end
-- A look at your standing with each faction on your list.
function L.lookRep()
	local c = char()
	local G = NR.guide
	if not (c and X and X.goals and G and G.repWith) then return end
	local secs = L.played()
	local book = type(c.sixtyRep) == "table" and c.sixtyRep or {}
	c.sixtyRep = book
	for _, g in ipairs(X.goals) do
		if g.kind == "rep" and g.faction and X.listed(g) then
			local pts = G.repWith(g.faction)
			if type(pts) == "number" then
				local e = type(book[g.faction]) == "table" and book[g.faction] or nil
				if not e or pts < e.a[2] then
					book[g.faction] = { a = { secs, pts }, m = { secs, pts } }
				elseif secs - e.m[1] >= L.SPAN / 2 then
					-- the oldest look goes, the middle one becomes the oldest: the pace looks back about L.SPAN
					e.a, e.m = e.m, { secs, pts }
				end
				local f = book[g.faction]
				f.b = { secs, pts }
			end
		end
	end
end
-- Hours of play to the standing a goal wants, at your pace, or nil.
function L.repHours(g, s)
	local c = char()
	local e = c and type(c.sixtyRep) == "table" and g and c.sixtyRep[g.faction]
	if not (e and e.b and s and s.have and s.total and s.total > s.have) then return nil end
	local secs, gain = e.b[1] - e.a[1], e.b[2] - e.a[2]
	if secs < L.MIN or gain <= 0 then return nil end
	return (s.total - s.have) / (gain / secs) / 3600
end
function L.repWords(g, s)
	local h = L.repHours(g, s)
	if not h then return nil end
	if h < 1 then return "At your pace, under an hour of play." end
	return ("At your pace, about %d hours of play."):format(math.floor(h + 0.5))
end
NR.on("UPDATE_FACTION", function() if NR.atSixty then L.lookRep() end end)
NR.on("PLAYER_LOGOUT", function() L.played() end)
NR.on("PLAYER_ENTERING_WORLD", function() last = now() end)

-- ---------------------------------------------------------------- "Not now"
-- Counted each time; the third time, one line in chat (once a goal), and its page offers the button.
function L.aside(g)
	local c = char()
	if not (c and g and g.key) then return end
	local book = type(c.sixtyAside) == "table" and c.sixtyAside or {}
	c.sixtyAside = book
	book[g.key] = math.min(9, (book[g.key] or 0) + 1)
	if book[g.key] == L.ASIDE and X.listed(g) and NR.say and not (NR.opt and NR.opt("quiet")) then
		NR.say(("You've skipped %s three times. You can take it off your list on the Level 60 page."):format(X.whole and X.whole(g) or "it"))
	end
end
function L.offerOff(g)
	local c = char()
	return c and type(c.sixtyAside) == "table" and g and (c.sixtyAside[g.key] or 0) >= L.ASIDE and X.listed(g) or false
end
function L.takeOff(g)
	local c = char()
	if c and type(c.sixtyAside) == "table" then c.sixtyAside[g.key] = nil end
	X.list(g, false)
end

-- ---------------------------------------------------------------- for "What I've learned"
function L.summary(out)
	local c = char()
	if not c then return end
	local bestMap, best = nil, 0
	for map, list in pairs(type(c.sixtyCoinsPast) == "table" and c.sixtyCoinsPast or {}) do
		local n = L.coins(map) or 0
		if n > best or (n == best and bestMap and map < bestMap) then bestMap, best = map, n end
	end
	if bestMap then
		local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(bestMap)
		local name = GetRealZoneText and GetRealZoneText(bestMap) or info and info.name
		out[#out + 1] = { name and name ~= "" and ("Coins: your best day lately was %d coins, in %s."):format(best, name) or ("Coins: your best day lately was %d coins."):format(best), "The Level 60 page shows it next to each dungeon." }
	end
	local top, rate, more = nil, 0, 0
	for f, e in pairs(type(c.sixtyRep) == "table" and c.sixtyRep or {}) do
		if e.b and e.b[1] - e.a[1] >= L.MIN and e.b[2] > e.a[2] then
			local name = X.factionName and X.factionName(f) or tostring(f)
			local r = (e.b[2] - e.a[2]) * 3600 / (e.b[1] - e.a[1])
			if top then more = more + 1 end
			if not top or r > rate or (r == rate and name < top) then top, rate = name, r end
		end
	end
	if top then
		local n = math.floor(rate / 10 + 0.5) * 10
		out[#out + 1] = { ("Reputation: about %s an hour with %s%s."):format(NR.big and NR.big(n) or n, top, more > 0 and (", and %d more"):format(more) or ""), "The Level 60 page tells you how many hours you still need." }
	end
end
function L.forget()
	local c = char()
	if c then c.sixtyCoinsPast, c.sixtyRep, c.sixtyAside = nil, nil, nil end
end
