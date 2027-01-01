-- Wire.lua: how errands travel. Only guildmates who have Embertrace hear any of it, and only while they are on: the first
-- one who is on tells a newcomer what they missed. Nothing here ever moves gold or proves that it moved.
--   1;E;id;stamp;...   the asker's line         1;T;id;stamp;...   a taker's          1;S;id;stamp;...  an officer's
--   1;W;id;words       why they ask, in their own words      1;Y;id;words   their note at the end      (both as logged messages)
--   1;H;print;number;version   hello            1;O;whom          "I'll tell them"
--   1;I;part;of;...    what I hold (whispered)  1;N;ids            "send me these"    1;Q;id            "say that one again yourself"
--   1;R;kind;writer;id;stamp;...   somebody else's line, passed on
local NR = _G.EmbertraceGuildHost
if not NR then return end
local U, C = NR.guild, NR.comms
local B = U.board
local X = {}
U.wire = X
local b36, num = C.b36, C.num
X.BURST, X.REFILL = 5, 1.5           -- five at once, then one every second and a half: half of what the game allows

-- ---------------------------------------------------------------- the queue: the newest line about a thing takes the older one's place
local queue, order, tokens, filled, pumping = {}, {}, X.BURST, nil, false
local pump
function pump()
	local t = GetTime()
	filled = filled or t
	local add = math.floor((t - filled) / X.REFILL)
	if add > 0 then tokens, filled = math.min(X.BURST, tokens + add), filled + add * X.REFILL end
	if tokens >= X.BURST then filled = t end
	while tokens > 0 and order[1] do
		local q = queue[order[1]]
		local r = U.send(q[1], q[2], q[3])
		if r == "wait" then break end
		queue[table.remove(order, 1)] = nil
		if r == "gone" then for i = #order, 1, -1 do if queue[order[i]][2] == q[2] then queue[table.remove(order, i)] = nil end end end      -- they logged off: the rest can stay here
		tokens = tokens - 1
	end
	if order[1] and not pumping then pumping = true C_Timer.After(X.REFILL, NR.timed(function() pumping = false pump() end, "Wire.lua queue")) end
end
function X.tell(line, to, slot, logged)
	slot = (to or "") .. "/" .. (slot or line)
	if not queue[slot] then          -- what everybody should hear goes before what one of us catches up on
		local i = to and #order + 1 or 1
		while not to and order[i] and not queue[order[i]][2] do i = i + 1 end
		table.insert(order, i, slot)
	end
	queue[slot] = { line, to, logged }
	pump()
end
function X.left() return #order end
function X.words(id, to, thanks)     -- our own words, and only ever our own: whoever types them is who the game writes down
	local e, words = B.errand(id), thanks and B.note(id) or not thanks and B.words(id)
	if e and words and U.isMe(e.who) then X.tell(("%d;%s;%s;%s"):format(U.PROTO, thanks and "Y" or "W", id, words), to, (thanks and "Y" or "W") .. id, true) end
end
local function pass(k, to)           -- one line, to one guildmate; ours in our own name
	local _, who, stamp, rest = B.read(k)
	if not who then return end
	local id, kind = k:sub(1, 8), k:sub(10, 10)
	if U.isMe(who) then return X.tell(("%d;%s;%s;%s;%s"):format(U.PROTO, kind, id, b36(stamp), rest), to, k) end
	local line = ("%d;R;%s;%s;%s;%s;%s"):format(U.PROTO, kind, who, id, b36(stamp), rest)
	if #line <= 255 then X.tell(line, to, k) end
end
local function whole(id, to)
	pass(id .. ":E", to)
	for _, k in ipairs(B.keys(id)) do if k:sub(10, 10) ~= "E" then pass(k, to) end end
	X.words(id, to) X.words(id, to, true)
end

-- ---------------------------------------------------------------- catching up
local function three(h) return (("%3s"):format(b36(h)):gsub(" ", "0")) end
function X.offer(to) B.prune() X.tell(("%d;O;%s"):format(U.PROTO, to)) end
function X.index(to)                 -- what we hold: id and three letters each, 20 a line
	local list = {}
	for id, h in pairs(B.sums()) do list[#list + 1] = id .. three(h) end
	table.sort(list)
	local parts = math.max(1, math.ceil(#list / 20))
	for i = 1, parts do X.tell(("%d;I;%d;%d;%s"):format(U.PROTO, i, parts, table.concat(list, "", (i - 1) * 20 + 1, math.min(#list, i * 20))), to, "I" .. i) end
end
local got, again = {}, false
-- Whoever said they would tell us may be gone a moment later: then we ask once more, once.
local patience
function patience()
	local from = got.from
	C_Timer.After(20, NR.timed(function()
		if got.from ~= from or got.whole or again then return end
		if got.heard and GetTime() - got.heard < 15 then return patience() end      -- (it is still coming)
		again = true got = {} U.hello()
	end, "Wire.lua patience"))
end
local HEAR = {}
function HEAR.O(_, from)
	if got.from and GetTime() - got.at < 20 then return end
	got = { from = from, at = GetTime() }
	B.prune()
	X.index(from)
	patience()
end
function HEAR.I(f, from)
	if got.from ~= from or f[1] == "1" or not got.theirs then got = { from = from, at = GetTime(), theirs = {} } end
	for id, h in (f[3] or ""):gmatch("(%w%w%w%w%w%w%w%w)(%w%w%w)") do got.theirs[id] = h end
	if f[1] ~= f[2] then return end
	got.whole = true
	local want, ours = {}, B.sums()
	for id, h in pairs(ours) do if got.theirs[id] ~= three(h) then whole(id, from) end end
	for id, h in pairs(got.theirs) do if not ours[id] or three(ours[id]) ~= h then want[#want + 1] = id end end
	table.sort(want)
	for i = 1, #want, 25 do X.tell(("%d;N;%s"):format(U.PROTO, table.concat(want, "", i, math.min(#want, i + 24))), from) end
	X.ours()
end
function HEAR.N(f, from) got.whole = true for id in (f[1] or ""):gmatch("%w%w%w%w%w%w%w%w") do whole(id, from) end X.ours() end
function HEAR.Q(f, from) local e = B.errand(f[1] or "") if e and U.isMe(e.who) then whole(e.id, from) end end
-- Our own notes, said once more in our own voice after we caught up (never before, or an old computer speaks stale news).
local said = false
function X.ours()
	if said then return end
	said = true
	C_Timer.After(12, NR.timed(function()
		for _, id in ipairs(B.list("asked")) do pass(id .. ":E") X.words(id) end
	end, "Wire.lua ours"))
end
local asked = {}
function X.ask(id)                   -- the page opened a note that came second hand, or whose words are missing: its writer, please
	local e = B.errand(id)
	if e and not U.isMe(e.who) and asked[id] ~= true and U.people.on(e.who) then asked[id] = true X.tell(("%d;Q;%s"):format(U.PROTO, id), e.who) end
end

-- ---------------------------------------------------------------- hearing
local settling = false
local settleSoon
function settleSoon()
	if settling then return end
	settling = true
	C_Timer.After(2, NR.timed(function()
		settling = false
		if got.heard and GetTime() - got.heard < 5 then return settleSoon() end      -- (still catching up: what we hold may be old)
		B.settle()
	end, "Wire.lua settle"))
end
X.settle = settleSoon
function X.hear(msg, from)
	from = Ambiguate and Ambiguate(from, "guild") or from
	if not B.there() or not U.people.member(from) then return end
	local kind, rest = msg:match("^%w+;(%u);?(.*)$")
	if kind == "W" or kind == "Y" then
		local id, words = rest:match("^(%w+);(.+)$")
		if id and B.putWords(id, from, words, kind == "Y") then B.told() end
		return
	end
	local ok
	if got.from == from then got.heard = GetTime() end
	if kind == "E" or kind == "T" or kind == "S" then
		local id, stamp, body = rest:match("^(%w+);(%w+);(.*)$")
		ok = id and B.put(kind, id, from, stamp, body, 1)
	elseif kind == "R" then
		local k, who, id, stamp, body = rest:match("^(%u);([^;]+);(%w+);(%w+);(.*)$")
		ok = k and B.put(k, id, who, stamp, body, 2)
	elseif HEAR[kind] then return HEAR[kind](B.split(rest), from)
	end                                                  -- (a kind this copy doesn't know: nothing)
	if ok then B.changed() settleSoon() end
end
