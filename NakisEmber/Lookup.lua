-- Embertrace: Look up. "Where does this come from?" Type a name (an item, a mob, a person, a
-- quest, or what someone is: "flight master", "innkeeper") and a slip above the card says
-- where it is or what drops it; click one and the arrow takes you there, while the road
-- waits.
--   /ember find <words>    look it up (just /ember find opens the slip to type in)
--   alt-click an item     in your bags or a link in chat: looks that item up
--   shift-click an item   while you type in the slip: puts its name in
-- What it knows: every person, mob and object with a known spot, and the quest items with
-- who drops them, from the LoadOnDemand addon NakisEmber_Lookup (made by
-- questdb/tools/build_lookup.py, GPL v3, sources credited in its THIRD_PARTY.md); quests
-- from the quest database addon. Nothing of it loads until the first look-up.
-- One search per Enter, or a moment after you stop typing; never per frame.

local _, NR = ...
if NR.twin then return end
local K, S = NR.kit, NR.small
local L = {}
NR.lookup = L

L.MAX, L.LEAST = 5, 3  -- results shown (six made the slip as tall as the card), and on a small screen at least
L.FIND = 80             -- names looked at before the best are picked
L.WAIT = 0.35           -- seconds after the last key before it searches
L.WIDTH = 300
-- the mark before each result: the same ones the maps and nameplates wear
local MARK = { mob = "kill", person = "talk", o = "use", i = "loot", q = "accept" }
local RANK = { ["1"] = "elite", ["2"] = "rare elite", ["3"] = "boss", ["4"] = "rare" }
local SIDE = { A = "Alliance", H = "Horde" }

local tried, ok = false, false
function L.load()
	if NakisRoadLookup then return true end
	if tried then return ok end
	tried = true
	ok = NR.fetch("NakisEmber_Lookup") and NakisRoadLookup ~= nil
	return ok
end

local function myMap() return C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player") end
local zoneNames = {}
local function zoneName(m)
	if not m then return nil end
	if zoneNames[m] == nil then
		local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(m)
		zoneNames[m] = info and info.name or false
	end
	return zoneNames[m] or nil
end

local function split(s, sep)
	local out, i = {}, 1
	while true do
		local j = s:find(sep, i, true)
		if not j then out[#out + 1] = s:sub(i) break end
		out[#out + 1] = s:sub(i, j - 1)
		i = j + 1
	end
	return out
end

-- "1429,48.1,43.0;1411,50,50" -> the spot on the map you stand on, else the first: { map, x, y }
local function spotOf(s)
	local here, first = myMap(), nil
	for m, x, y in (s or ""):gmatch("(%d+),([%d%.]+),([%d%.]+)") do
		local p = { tonumber(m), tonumber(x), tonumber(y) }
		if p[1] == here then return p, true end
		first = first or p
	end
	return first, false
end

local function npc(id)
	local r = NakisRoadLookup.n[id]
	if not r then return nil end
	local f = split(r, "\t")
	return { name = f[1], level = f[2], rank = f[3], side = f[4], title = f[5], spots = f[6] }
end
local function object(id)
	local r = NakisRoadLookup.o[id]
	if not r then return nil end
	local f = split(r, "\t")
	return { name = f[1], spots = f[2] }
end
L.npc, L.object = npc, object

-- ---------------------------------------------------------------- one result
-- { kind, id, name, sub, pos, here, score }
local function npcResult(id)
	local n = npc(id)
	if not n then return nil end
	local pos, here = spotOf(n.spots)
	local bits = {}
	if n.title ~= "" then bits[#bits + 1] = n.title end
	local lv = n.level ~= "" and ("level " .. n.level) or nil
	local rank = RANK[n.rank]
	if lv or rank then bits[#bits + 1] = (lv and rank) and (lv .. " " .. rank) or (lv or rank) end
	local mine = (UnitFactionGroup and UnitFactionGroup("player") or ""):sub(1, 1)
	local other = (n.side == "A" or n.side == "H") and mine ~= "" and n.side ~= mine
	if other then bits[#bits + 1] = SIDE[n.side] end
	bits[#bits + 1] = pos and zoneName(pos[1]) or nil
	-- a person (a title, or your own side's) or a mob to fight
	local person = n.title ~= "" or (n.side ~= "" and not other and RANK[n.rank] == nil)
	return { kind = "n", id = id, name = n.name, sub = table.concat(bits, ", "), pos = pos, here = here, other = other, mark = person and "person" or "mob" }
end

local function objectResult(id)
	local o = object(id)
	if not o then return nil end
	local pos, here = spotOf(o.spots)
	return { kind = "o", id = id, name = o.name, sub = pos and zoneName(pos[1]) or "", pos = pos, here = here }
end

local function about(p) return NR.qdb and NR.qdb.about and NR.qdb.about(p) or (p .. "%") end

-- An item: who drops it or sells it, the likeliest first, the one on your map if there is one.
function L.itemResult(id)
	local r = NakisRoadLookup.i[id]
	if not r then return nil end
	local f = split(r, "\t")
	local best
	for kind, sid, rate in (f[2] or ""):gmatch("(%a)(%d+)@?(%d*)") do
		sid = tonumber(sid)
		local who = (kind == "o") and object(sid) or npc(sid)
		if who then
			local pos, here = spotOf(who.spots)
			local verb = kind == "v" and "Sold by" or (kind == "o" and "From" or "Drops from")
			local cand = { who = who.name, verb = verb, rate = tonumber(rate), pos = pos, here = here }
			if not best or (here and not best.here) then best = cand end
			if here then break end
		end
	end
	if not best then return nil end
	local sub = ("%s %s%s"):format(best.verb, best.who, best.rate and best.rate < 100 and (" (" .. about(best.rate) .. ")") or "")
	local zone = best.pos and zoneName(best.pos[1])
	if zone then sub = sub .. ", " .. zone end
	return { kind = "i", id = id, name = f[1], sub = sub, pos = best.pos, here = best.here, to = best.who }
end

-- A quest: where to go for it now. In your log and done: who takes it. In your log: where its
-- work is. Not taken: who gives it.
function L.questResult(id)
	local D = NR.qdb
	local q = D and D.get and D.get(id)
	if not (q and q.name) then return nil end
	if q.flags then for f in pairs(q.flags) do if f:find("set_aside", 1, true) then return nil end end end
	if D.forMe and not D.forMe(q.cls, q.races, q.skill) then return nil end
	local QL = C_QuestLog or {}
	local inLog = QL.IsOnQuest and QL.IsOnQuest(id)
	local done = inLog and QL.IsComplete and QL.IsComplete(id)
	local mine = (UnitFactionGroup and UnitFactionGroup("player") or ""):sub(1, 1)
	local other = (q.faction == "A" or q.faction == "H") and mine ~= "" and q.faction ~= mine
	local over = not inLog and not (q.flags and q.flags.repeatable) and NR.guide and NR.guide.handedIn and NR.guide.handedIn(id)
	if other and not inLog then return L.theirQuest(id, q.name, q.faction) end
	local pos, sub
	if over then sub = "you've done it"          -- (its giver has nothing for you any more: no arrow)
	elseif done and q.taker then
		pos, sub = q.taker.pos, "hand in to " .. (q.taker.name or "the NPC who takes it")
	elseif inLog then
		sub = "in your quest log"
		for i = 1, 6 do
			local list = NR.spawnsFor and NR.spawnsFor(id, i) or {}
			local a = list[1] and list[1].areas and list[1].areas[1]
			if a then pos = { list[1].map, a.x, a.y } break end
		end
	elseif q.giver then
		local item = q.giver.kind == "item"
		pos, sub = q.giver.pos, (item and "starts from " or "given by ") .. (q.giver.name or (item and "an item" or "the quest giver"))
	end
	sub = (q.level and ("Quest, level %d"):format(q.level) or "Quest") .. (sub and ", " .. sub or "")
	return { kind = "q", id = id, name = q.name, sub = sub, pos = pos, here = pos and pos[1] == myMap() or false, over = over and true or nil }
end
-- One only the other side can take: said, and no arrow to somebody who has nothing for you.
function L.theirQuest(id, name, side)
	return { kind = "q", id = id, name = name, sub = ("Quest, %s only"):format(SIDE[side] or "the other side"), other = true }
end

-- ---------------------------------------------------------------- the search
local function score(name, text)
	local n = name:lower()
	if n == text then return 0 end
	if n:sub(1, #text) == text then return 1 end
	local at = n:find(text, 1, true)
	if at and n:sub(at - 1, at - 1):match("[%s%-']") then return 2 end
	return 3
end

-- L.search("kodo horn") -> up to L.MAX results, best first. Item links ("item:1234") look up
-- that item straight away.
function L.search(text)
	local out = {}
	if not L.load() then return out, "missing" end
	text = (text or ""):gsub("^%s+", ""):gsub("%s+$", "")
	local item = tonumber(text:match("item:(%d+)"))
	if item then
		local r = L.itemResult(item)
		if r then r.score = 0 out[1] = r end
		text = text:match("%[(.-)%]") or ""
	end
	text = text:lower()
	if #text < 2 then return out end
	local idx, seen, init = NakisRoadLookup.idx, {}, 1
	for _, r in ipairs(out) do seen[r.kind .. r.id] = true end
	local found = 0
	while found < L.FIND do
		local s = idx:find(text, init, true)
		if not s then break end
		local a = s
		while a > 1 and idx:byte(a - 1) ~= 10 do a = a - 1 end
		local e = idx:find("\n", s, true) or (#idx + 1)
		local tab = idx:find("\t", a, true)
		init = e
		if tab and s < tab then                       -- in the name, not in the id after it
			local kind, id = idx:sub(tab + 1, e - 1):match("^(%a)(%d+)$")
			id = tonumber(id)
			if kind and not seen[kind .. id] then
				seen[kind .. id] = true
				found = found + 1
				local r = (kind == "n" and npcResult(id)) or (kind == "o" and objectResult(id)) or (kind == "i" and L.itemResult(id)) or nil
				if r then
					r.score = score(idx:sub(a, tab - 1), text)
					if r.score > 0 and r.name:lower() ~= idx:sub(a, tab - 1) then r.score = r.score + 0.5 end   -- found by what they are, not who
					out[#out + 1] = r
				end
			end
		end
	end
	if NR.qdb and NR.qdb.find and NR.qdb.load and NR.qdb.load() then
		for _, id in ipairs(NR.qdb.find(text, 20)) do
			local r = L.questResult(id)
			if r then r.score = score(r.name, text) out[#out + 1] = r end
		end
		local mine = (UnitFactionGroup and UnitFactionGroup("player") or ""):sub(1, 1)
		for _, t in ipairs(NR.qdb.findTheirs(text, 10)) do
			local r = L.theirQuest(t[1], t[2], mine == "A" and "H" or "A")
			r.score = score(r.name, text)
			out[#out + 1] = r
		end
	end
	-- the best words first; then what is on your map, then your own side, then nearer to A
	table.sort(out, function(a, b)
		if a.score ~= b.score then return a.score < b.score end
		if (a.here and true or false) ~= (b.here and true or false) then return a.here and true or false end
		if (a.other and true or false) ~= (b.other and true or false) then return not a.other end
		if (a.pos and true or false) ~= (b.pos and true or false) then return a.pos and true or false end
		return a.name < b.name
	end)
	-- one of each name and place (a mob listed twice in the data, the same spot)
	local keep, names, more = {}, {}, 0
	for _, r in ipairs(out) do
		local k = r.name .. "|" .. (r.pos and r.pos[1] or 0) .. "|" .. r.kind
		if not names[k] then
			names[k] = true
			if #keep < L.MAX then keep[#keep + 1] = r else more = more + 1 end
		end
	end
	return keep, nil, more
end

-- ---------------------------------------------------------------- guide me there
local trip          -- the arrow detour Look up set, while it is still the arrow's
function L.going(r)
	local A = NR.arrow
	if not (trip and A and A.trip == trip) then return false end
	return r == nil or (trip.lookKind == r.kind and trip.lookId == r.id)
end

function L.go(r)
	local A = NR.arrow
	if not (A and A.detour) then return end
	if L.going(r) then
		A.detour(nil)
		trip = nil
	elseif r and r.pos then
		A.detour({ r.pos[1], r.pos[2], r.pos[3] }, r.to or r.name)
		trip = A.trip
		if trip then trip.lookKind, trip.lookId = r.kind, r.id end
		if not (NakisRoadWindow and NakisRoadWindow:IsShown()) then NR.say("the arrow shows with the card. /ember show brings it back.") end
	end
	if L.draw then L.draw() end
end

-- ---------------------------------------------------------------- the slip
local slip, rows, results, typed = nil, {}, {}, false

local function rowFor(i)
	local r = rows[i]
	if r then return r end
	r = CreateFrame("Button", nil, slip)
	r.mark = r:CreateTexture(nil, "ARTWORK")
	r.mark:SetSize(12, 12)
	r.name, r.sub, r.go = K.text(r, "body"), K.text(r, "tiny"), K.text(r, "small", "OVERLAY", "RIGHT")
	r.name:SetPoint("TOPLEFT", S.PAD + 20, -5)
	r.name:SetPoint("RIGHT", r.go, "LEFT", -8, 0)
	r.name:SetWordWrap(false)
	r.sub:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, -2)
	r.sub:SetPoint("RIGHT", r, "RIGHT", -S.PAD, 0)
	r.sub:SetWordWrap(false)
	r.mark:SetPoint("LEFT", r, "TOPLEFT", S.PAD, -5 - math.floor(K.lineH(r.name) / 2 + 0.5))      -- on the name's line
	r.go:SetPoint("TOPRIGHT", -S.PAD, -5)
	r:SetScript("OnClick", NR.timed(function(self) local res = rawget(self, "res") if res then L.go(res) end end, "look up"))
	r:SetScript("OnEnter", function(self)
		NR.dusk.lit(self, NR.skin(), rawget(self, "on"), true)
		local res = rawget(self, "res")
		if not res then return end
		if res.over then K.tip(self, res.name, "You've handed this one in already.")
		elseif res.kind == "q" and res.other then K.tip(self, res.name, "Only the other faction can take this one.")
		elseif not res.pos then K.tip(self, res.name, "I don't know where this one is.")
		else K.tip(self, res.name, L.going(res) and "Click to point the arrow back to your route" or "Click to point the arrow there without losing your place.") end
	end)
	r:SetScript("OnLeave", function(self) NR.dusk.lit(self, NR.skin(), rawget(self, "on"), false) K.hideTip() end)
	rows[i] = r
	return r
end

local function build()
	slip = CreateFrame("Frame", "NakisRoadLookupSlip", UIParent)
	slip:SetFrameStrata("DIALOG")
	slip:SetWidth(L.WIDTH)
	slip:EnableMouse(true)
	S.head(slip, "Close", function() L.close() end)
	slip.title:SetText("Look up")
	local e = CreateFrame("EditBox", "NakisRoadLookupBox", slip)
	slip.box = e
	e:SetHeight(24)
	e:SetPoint("TOPLEFT", S.PAD, -S.under(slip) - 4)
	e:SetPoint("RIGHT", slip, "RIGHT", -S.PAD, 0)
	e:SetAutoFocus(false)
	e:SetMaxLetters(60)
	local t = K.typeOf("body", NR.skin())
	K.setFont(e, t[1], t[2])
	e:SetTextInsets(0, 0, 0, 0)
	e.bg = K.flat(e, "BACKGROUND")
	e.bg:SetAllPoints()
	e.under = K.flat(e, "BORDER")
	e.under:SetPoint("BOTTOMLEFT") e.under:SetPoint("BOTTOMRIGHT")
	K.thin(e.under, "h", 1)
	e.hint = K.text(e, "body")
	e.hint:SetPoint("LEFT")
	e.hint:SetText("An item, an enemy, a person or a quest")
	e:SetScript("OnEscapePressed", function() L.close() end)
	e:SetScript("OnEnterPressed", function(self) typed = false L.run(self:GetText()) end)
	e:SetScript("OnTextChanged", function(self, user)
		self.hint:SetShown((self:GetText() or "") == "")
		if not user then return end
		typed = (typed or 0) + 1
		local mine = typed
		C_Timer.After(L.WAIT, function() if typed == mine then typed = false L.run(self:GetText()) end end)
	end)
	slip.note = K.text(slip, "note")
	slip.note:SetWordWrap(true)
	slip:Hide()
end

local function tallRow(r) return math.ceil(5 + K.lineH(r.name) + 2 + K.lineH(r.sub) + 6) end
function L.draw()
	if not (slip and slip:IsShown()) then return end
	local W = slip:GetWidth() or L.WIDTH
	local skin = S.paint(slip, W)
	local e = slip.box
	e.focused = true                                  -- the slip opens with the pointer in its box
	K.field(e, skin)
	K.ink(e, skin.text)
	K.ink(e.hint, skin.sub)
	local y = S.under(slip) + 4 + 24 + 8
	for i = 1, L.MAX do
		local r, res = rows[i], i <= (L.rows or L.MAX) and results[i] or nil
		if res then
			r = rowFor(i)
			r.res = res
			r:ClearAllPoints()
			r:SetPoint("TOPLEFT", slip, "TOPLEFT", 0, -y)
			r:SetPoint("RIGHT", slip, "RIGHT")
			local rowH = tallRow(r)
			r:SetHeight(rowH)
			local mk = MARK[res.mark or res.kind] or "use"
			local c = K.MARK_COORD[mk]
			r.mark:SetTexture(NR.pins and NR.pins.sheetFor and NR.pins.sheetFor(mk, true) or K.MARKS_SMALL)
			r.mark:SetTexCoord(c[1], c[2], c[3], c[4])
			r.mark:SetVertexColor(1, 1, 1)
			r.name:SetText(res.name)
			r.sub:SetText(res.sub or "")
			local on = L.going(res)
			r.go:SetText(on and "arrow on it" or "")
			local ink = skin.words
			K.ink(r.name, res.kind == "q" and ink.quest or res.kind == "i" and ink.item or res.kind == "n" and ink.who or skin.text)
			K.ink(r.sub, skin.sub)
			K.ink(r.go, skin.accent)
			r.on = on
			NR.dusk.lit(r, skin, on, false, W)
			r:Show()
			y = y + rowH
		elseif r then
			r.res = nil
			r:Hide()
		end
	end
	slip.note:ClearAllPoints()
	slip.note:SetPoint("TOPLEFT", slip, "TOPLEFT", S.PAD, -(y + 3))
	slip.note:SetPoint("RIGHT", slip, "RIGHT", -S.PAD, 0)
	slip.note:SetText(rawget(slip, "noteText") or "")
	K.ink(slip.note, skin.sub)
	local nt = rawget(slip, "noteText")
	local noteH = (nt and nt ~= "") and ((slip.note:GetStringHeight() or 11) + 8) or 0
	local tall = math.ceil(y + noteH + 8)
	slip:SetHeight(tall)
end

-- Its side of the card, once, as it opens: by the tallest it can get (every row and the line under them), so the box you
-- type in never moves away. A small screen with no room for five results on either side shows fewer.
local again
local function stand(rows, stay)
	local rest = S.under(slip) + 36 + math.ceil(K.lineH(slip.note)) + 16
	local _, fits = S.above(slip, NakisRoadWindow, rest + rows * tallRow(rowFor(1)), S.LOOK, stay, again)
	return fits
end
local function place(stay)
	local win = NakisRoadWindow
	L.rows = L.MAX
	if win and win:IsShown() then
		while not stand(L.rows, stay) and L.rows > L.LEAST do L.rows = L.rows - 1 end
	else
		S.loose(slip)
		slip:ClearAllPoints()
		slip:SetWidth(L.WIDTH)
		slip:SetPoint("TOP", UIParent, "TOP", 0, -140)
	end
end

-- The line under the results, by how many of them show.
local found, why, unseen = false, nil, 0
local function tell()
	local more = unseen + math.max(0, #results - (L.rows or L.MAX))
	if more > 0 then slip.noteText = ("%d more, keep typing"):format(more)
	elseif why == "missing" then slip.noteText = NR.gone("NakisEmber_Lookup") or "Look up needs its data folder, NakisEmber_Lookup, in your AddOns."
	elseif #results == 0 and found then slip.noteText = "Nothing by that name. Try fewer letters."
	elseif #results == 0 then slip.noteText = "Alt-click any item to look it up."
	else slip.noteText = nil end
	L.draw()
end
-- The card was dragged or grew, your party's card came: it stays where it is as long as it has room there, and only then
-- looks for another place, with fewer rows if need be.
function again()
	if stand(L.rows or L.MAX, true) then return end
	local rows = L.rows
	place(true)
	if L.rows ~= rows then tell() end
end

function L.run(text)
	results, why, unseen = L.search(text)
	unseen = unseen or 0
	found = #((text or ""):gsub("%s", "")) >= 2
	tell()
end

function L.open(text)
	if not slip then build() end
	place()
	slip:Show()
	S.again()      -- (a slip that is up moves out of its way)
	local e = slip.box
	e:SetText(text or "")
	e.hint:SetShown((text or "") == "")
	if text and text ~= "" then L.run(text) else results = {} L.run("") e:SetFocus() end
end

function L.close()
	if not slip then return end
	slip.box:ClearFocus()
	slip:Hide()
	-- put away, the arrow goes back to the road;
	-- only a trip Look up set is ended, never a dungeon's or a class quest's
	if L.going() then
		trip = nil
		NR.arrow.detour(nil)
	end
end

-- shift-click an item while typing in the slip: its name goes in, and it is looked up
local function insert(link)
	if not (slip and slip:IsShown() and slip.box:HasFocus()) or type(link) ~= "string" then return end
	if not link:find("item:", 1, true) then return end
	slip.box:SetText(link:match("%[(.-)%]") or "")
	L.run(link)
end

-- alt-click an item in your bags or a link in chat; not in a fight, and not where another addon may use the
-- same click: at the auction house, a seller, the mailbox, the bank, in a trade
local function busy()
	if InCombatLockdown() then return true end
	for w in ("AuctionHouse Auction Merchant Mail Trade Bank GuildBank"):gmatch("%a+") do
		local f = _G[w .. "Frame"]
		if f and f:IsShown() then return true end
	end
	-- the same asked of the game, for an addon that draws these windows its own way
	local M, T = C_PlayerInteractionManager, Enum and Enum.PlayerInteractionType
	if not (M and M.IsInteractingWithNpcOfType and T) then return false end
	for w in ("Auctioneer Merchant MailInfo TradePartner Banker GuildBanker"):gmatch("%a+") do
		if T[w] and M.IsInteractingWithNpcOfType(T[w]) then return true end
	end
	return false
end
local function altClick(link)
	if type(link) ~= "string" or not link:find("item:", 1, true) then return end
	if not (IsAltKeyDown and IsAltKeyDown()) or (IsShiftKeyDown and IsShiftKeyDown()) or (IsControlKeyDown and IsControlKeyDown()) or busy() then return end
	L.open(link)
	if slip then slip.box:SetText(link:match("%[(.-)%]") or "") end
end

NR.on("PLAYER_LOGIN", function()
	if hooksecurefunc then
		-- (the game's newer name for it first; the old one may be gone, or only pass the link on)
		local U = ChatFrameUtil
		if U and U.InsertLink then hooksecurefunc(U, "InsertLink", NR.timed(insert, "look up"))
		elseif ChatEdit_InsertLink then hooksecurefunc("ChatEdit_InsertLink", NR.timed(insert, "look up")) end
		if HandleModifiedItemClick then hooksecurefunc("HandleModifiedItemClick", NR.timed(altClick, "look up")) end
	end
end)
NR.onSkin(function() if slip and slip:IsShown() then L.draw() end end)

local older = SlashCmdList.NAKISROAD
SlashCmdList.NAKISROAD = function(msg)
	local cmd, rest = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
	cmd = (cmd or ""):lower()
	if cmd == "find" or cmd == "lookup" or cmd == "look" then L.open(rest) return end
	if older then older(msg) end
end
